extends Enemy
## 바람개비 (pinwheel) — "from gap to gap". A paper pinwheel hopping on its stick, a small face where the pin should be.
## Tests: STEP TWICE: out of the first cross, and not into the second.
##
## Loop: hops to a place in line with the hero (his row or his column), its wheel idling
##   BLOW 1   0.8 s: the wheel runs up, a CROSS of lanes (+) through itself fills: 230 px each way, 46 wide,
##   BLOW 2   0.7 s: the moment the first one blows the same cross turned by 45 degrees (x) begins to fill,
##   LOOSE    1.1 s: the wheel has flown off its axle. A bare stick with a face looks up after it until it comes down again.
##            This is when you hit it.
## Both crosses belong to one attack: they are described together (plan, plan_rest), and the second is asked for again when its
## time comes (World.fair_strip), because by then somebody else may have put something in the gap.

const ARM := 230.0
const LANE_W := 46.0
const FIRST := 0.8
const SECOND := 0.7
const RING := 128.0              # how far from the hero it likes to stand
const RANGE := 205.0             # with the hero further away than this a blow would be wasted
const IN_LINE := 38.0            # px off his row or his column that still count as in line
const IMPATIENT := 1.8           # after this long in range it blows from wherever it stands
const HOP_TIME := 0.34
const HOP_PAUSE := 0.13
const HOP_H := 24.0
const STRIDE := 0.6              # seconds of walking one hop is worth
const KNOCK := 52.0
const LOOSE := 1.1
const FLY_H := 104.0             # how high its wheel goes
const COOLDOWN := 1.3            # x Tune.tempo
const ASK := 0.15                # refused by the law: it asks again after this long ...
const ASKS := 4                  # ... this often, then the second cross stays away

var rest_until: float = 0.0      # its wheel is off until then (it survives a flinch)
var _next_at: float = 0.0
var _hop_from: Vector2 = Vector2.ZERO
var _hop_to: Vector2 = Vector2.ZERO
var _teles: Array[Telegraph] = []
var _turn: int = 0               # the cross of its plans: 0 = both, +  first · 1 = only the x is left
var _asked: int = 0
var _wait_t: float = 0.0
var _spin: float = 2.0           # how fast the wheel turns (rad / s), and how far it has
var _ang: float = 0.0
var _pause: float = 0.13


func setup() -> void:
	radius = 19.0
	body_h = 66.0
	poise = true
	_pause = HOP_PAUSE + float(seed_id % 7) * 0.02
	_ang = float(seed_id % 63) * 0.1


func tick(dt: float) -> void:
	super.tick(dt)
	# (it turns whatever else happens to it; only the speed follows what it does)
	var want := 2.4
	if state == &"blow":
		want = 26.0
	elif state == &"hop":
		want = 5.0
	elif G.t < rest_until:
		want = 9.0
	if stun_t > 0.0 or stagger_t > 0.0:
		want = 0.8
	_spin = move_toward(_spin, want, (34.0 if want > _spin else 22.0) * dt)
	_ang = fposmod(_ang + _spin * dt, TAU)


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_idle(dt)
		&"hop":
			intent = &"lane"
			var u := clampf(st / HOP_TIME, 0.0, 1.0)
			position = _hop_from.lerp(_hop_to, u)
			z = sin(u * PI) * HOP_H
			vz = 0.0
			separate(dt, 58.0)
			if u >= 1.0:
				z = 0.0
				pop_squash(1.14, 0.86)
				set_state(&"idle")
		&"blow":
			face_player()
			if _teles.is_empty() or _teles[0].cancelled:
				_stop()              # the hero died, or something took the warning away under it
		&"ask":
			if st >= ASK * float(_asked):
				_second()
		&"loose":
			if G.t >= rest_until:
				Sfx.play(&"sheathe", 0.4, 1.5)
				pop_squash(1.2, 0.8)
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	if G.t < rest_until:
		set_state(&"loose")          # a flinch must not end the moment you worked for
		return
	face_player()
	if world.player.dead:
		return
	var v := to_player()
	var d := v.length()
	var near := d <= RANGE
	_wait_t = _wait_t + dt if near else 0.0
	var line := minf(absf(v.x), absf(v.y)) <= IN_LINE
	if near and G.t >= _next_at and (line or _wait_t >= IMPATIENT) and not _other_blows():
		_turn = 0
		if want_token():
			_first()
			return
	if st < _pause:
		return
	var to := _place()
	var way := to - position
	if way.length() < 20.0:
		# on its place: it rocks on its stick there and asks again
		intent = &"lane"
		squash = Vector2(1.0 + 0.05 * sin(G.t * 8.0), 1.0 - 0.05 * sin(G.t * 8.0))
		return
	_hop_from = position
	_hop_to = Mx.clamp_to_rect(position + way.limit_length(move_speed() * STRIDE), Cfg.ARENA, Cfg.ARENA_PAD + 8.0)
	set_state(&"hop")


## The nearest place in line with the hero (left, right, above, below, near or a step further out) that is in the court and
## that nobody has taken.
func _place() -> Vector2:
	var pp := world.player.position
	var best := position
	var cost := INF
	for i in 8:
		var at := pp + Mx.dir(float(i % 4) * PI * 0.5) * (RING if i < 4 else RING + 62.0)
		if not world.in_court(at, Cfg.ARENA_PAD + 6.0) or at.y < minf(head_line(), pp.y):
			continue
		var c := at.distance_to(position) + (30.0 if i >= 4 else 0.0)
		for o: Enemy in world.enemies:
			if o == self or o.dead:
				continue
			var there := o.position.distance_squared_to(at)
			if there < 64.0 * 64.0 and there < at.distance_squared_to(position):
				c += 500.0           # somebody else is nearer to it
		if c < cost:
			cost = c
			best = at
	return best


## Two crosses on top of each other cannot be read: while another one near here blows it waits.
func _other_blows() -> bool:
	for o: Enemy in world.enemies:
		if o != self and o.kind == kind and not o.dead and (o.state == &"blow" or o.state == &"ask") \
				and o.position.distance_squared_to(position) < 420.0 * 420.0:
			return true
	return false


func _first() -> void:
	_wait_t = 0.0
	_cross(0.0, FIRST)
	Sfx.play(&"charger_rush", 0.3, 1.5)


## Four lanes out of its own middle, `turn` rad round (the paint runs outwards, the way the wind will).
func _cross(turn: float, windup: float) -> void:
	_teles.clear()
	for i in 4:
		_teles.append(warn_strip(position, Mx.dir(turn + float(i) * PI * 0.5), ARM, LANE_W, windup, dmg, {"on_fire": _gust, "silent": i > 0}))
	set_state(&"blow")


## One lane of the cross goes off. The wind throws him sideways, out of the lane.
func _gust(t: Telegraph) -> void:
	if dead:
		return
	var p := world.player
	if t.contains(p.position, Cfg.PLAYER_RADIUS):
		var side := t.dir.orthogonal()
		if (p.position - position).dot(side) < 0.0:
			side = -side
		var out := (p.position - position).normalized() if p.position.distance_to(position) > 2.0 else side
		world.hurt_player(dmg, p.position - (side + out * 0.4).normalized() * 30.0, KNOCK)
	G.fx.play_line(A_GUST, position, position + t.dir * ARM, LANE_W * 1.5, 0.17, {"under": true, "col": Kit.GREY_L})
	_teles.erase(t)
	if _teles.is_empty() and state == &"blow":
		_blown()


func _blown() -> void:
	Sfx.play(&"swing_heavy", 0.6, 1.25 if _turn == 0 else 1.0)
	pop_squash(1.24, 0.78)
	G.fx.dust(position, 4)
	if _turn == 0:
		_turn = 1
		_asked = 0
		_second()
	else:
		_fly_off()


## Is the hero's way still open with the second cross on the ground as well? (plan_rest() adds its other three lanes.)
func _second() -> void:
	if world.fair_strip(position, Mx.dir(PI * 0.25), ARM, LANE_W, SECOND * windup_mul(), self):
		_cross(PI * 0.25, SECOND)
		return
	_asked += 1
	if _asked > ASKS:
		_fly_off()
	elif state != &"ask":
		set_state(&"ask")


func _fly_off() -> void:
	release_token()
	_turn = 0
	rest_until = G.t + LOOSE
	_next_at = rest_until + tempo(COOLDOWN)
	set_state(&"loose")
	Sfx.play(&"enemy_leap", 0.5, 1.5)


func _stop() -> void:
	_teles.clear()
	_turn = 0
	release_token()
	_next_at = G.t + 0.6
	set_state(&"idle")


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	_lane(c, 0.0, FIRST)
	return true


## The other lanes of the + and, one wind-up later, those of the x. When the + has blown: only what is left.
func plan_rest(also: Array[Telegraph]) -> void:
	for i in range(1 if _turn == 0 else 5, 8):
		var t := Telegraph.new()
		t.owner = self
		_lane(t, PI * 0.5 * float(i % 4) + (PI * 0.25 if i >= 4 else 0.0), FIRST if i < 4 else (FIRST + SECOND if _turn == 0 else SECOND))
		also.append(t)


func _lane(t: Telegraph, a: float, sec: float) -> void:
	t.shape = Telegraph.Shape.STRIP
	t.dir = Mx.dir(a)
	t.pos = position
	t.length = ARM
	t.width = LANE_W
	t.dur = sec * windup_mul()


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		_drop()


func on_flinch() -> void:
	_drop()


func _drop() -> void:
	_teles.clear()
	_turn = 0
	_next_at = maxf(_next_at, G.t + 0.3)


# ======== LOOK ========
# Three pictures (tools/fx/foes/f_pinwheel.py): the wheel, the face on its pin, and the wind. The stick is one bent line of the
# game's. The wheel has four drawings a quarter vane apart, so its heavy side stays below however far it has turned; run up it is
# a blur, two drawings in turns. Loose, it is a thing of its own: it goes up, turns over slowly and comes down on the pin.

static var A_WHEEL := Brush.art(&"foes", &"pinwheel")
static var A_FACE := Brush.art(&"foes", &"pinwheel_face")
static var A_GUST := Brush.art(&"foes", &"pinwheel_gust")
const HUB := -41.0
const SIZE := 0.92
const BLUR := 13.0               # rad / s: from here on nobody sees a vane any more


func draw_body() -> void:
	Kit.begin(self)
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var off := not preview and dying_t < 0.0 and G.t < rest_until
	var act := Kit.breathe(0.03, 4.0)
	var bend := Kit.recoil(self, 0.5) * 30.0 + 2.2 * sin(G.t * 2.6 + Kit.phase)      # how far the hub hangs forward
	var f := 0
	var eye := Kit.AUTO
	var lift := 0.0
	if acting and state == &"hop":
		var u := clampf(st / HOP_TIME, 0.0, 1.0)
		var way := signf(_hop_to.x - _hop_from.x) * facing if absf(_hop_to.x - _hop_from.x) > 8.0 else 0.0
		bend = way * lerpf(-9.0, 9.0, u)
		act = Kit.hop(u, 0.24)
	elif acting and state == &"blow":
		# it draws breath: up on its toe, leaning back, shaking harder and harder
		var sec := (FIRST if _turn == 0 else SECOND) * windup_mul()
		var w := clampf(st / maxf(sec, 0.45), 0.0, 1.0)
		f = 1
		bend = -7.0 * Mx.ease(Mx.E.OUT_QUAD, w) + sin(st * 66.0) * 1.8 * w
		act = Kit.stretch(0.08 * w)
	elif off:
		# bare: the stick sags, and the face goes to and fro under its wheel
		f = 2
		bend = 7.0 + 5.0 * sin(G.t * 6.0)
		act = Kit.stretch(-0.08)
		eye = Kit.CALM
	elif acting and state == &"ask":
		f = 1
	if stun_t > 0.0:
		f = 2
	var s := Kit.sq * act
	var hub := Vector2(bend * s.x, HUB * s.y - lift)
	Kit.curve(self, Vector2(0.0, 0.0), Vector2(-bend * 0.35, HUB * 0.55 * s.y), hub)
	Kit.stroke(self, Vector2(-3.2, 0.0), Vector2(3.6, 0.0), Kit.lw * 1.15)
	Kit.free = true                      # (the wheel turns on by itself: nothing to smooth)
	_draw_wheel(hub, _loft() if off else 0.0, off)
	Kit.free = false
	Kit.pic(self, A_FACE, f, Kit.boil(2), hub, Vector2(SIZE, SIZE) / Kit.sq)
	Kit.eyes_on(self, 2.4, -2.6, 8.4, 3.4, Kit.Eye.WIDE if f == 2 else Kit.Eye.BALL, eye)


## How high the loose wheel is right now.
func _loft() -> float:
	var u := clampf(1.0 - (rest_until - G.t) / LOOSE, 0.0, 1.0)
	return 4.0 * FLY_H * u * (1.0 - u)


func _draw_wheel(hub: Vector2, up: float, loose: bool) -> void:
	var at := hub + Vector2(sin(G.t * 5.0) * minf(up, 14.0) if loose else 0.0, -up)
	if _spin >= BLUR and not loose:
		Kit.prop(self, A_WHEEL, 4 + int(G.t * 24.0) % 2, 0, at, Vector2.RIGHT, SIZE)
		return
	var a := _ang if facing > 0 else TAU - _ang          # (it turns the same way whichever way it looks)
	var q := int(a / (PI * 0.125)) % 4
	var rest := fposmod(a, PI * 0.5) - float(q) * PI * 0.125
	Kit.prop(self, A_WHEEL, q, 0, at, Mx.dir(rest), SIZE)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_wait_t", &"_ang", &"_spin"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)


## Between its two crosses it owes the second one.
func mid_attack() -> bool:
	return super.mid_attack() or state == &"blow" or state == &"ask"
