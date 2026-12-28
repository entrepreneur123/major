extends Enemy
## 바람개비 (pinwheel) — "from gap to gap". A paper pinwheel hopping on its stick, a small face where the pin should be.
## Tests: STEP TWICE: out of the first cross, and not into the second.
##
## Loop: hops to a place in line with the hero (his row or his column; for one who runs, those of the place he is running to,
##   Enemy.mark), its wheel idling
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
	var v := mark(wind_of(FIRST)) - position
	var near := v.length() <= RANGE
	_wait_t = _wait_t + dt if near else maxf(_wait_t - dt, 0.0)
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
	if way.length() < (20.0 if near else 3.0):      # (a place a step further out is only just in reach: all the way, then)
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
	var pp := world.hero_at(RING_LEAD * cut())
	var best := position
	var cost := INF
	for i in 8:
		var at := pp + Mx.dir(float(i % 4) * PI * 0.5) * (RING if i < 4 else RING + 62.0)
		var asked := at
		at = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD + 6.0)      # (a hero in a corner stands nearer to the walls than it may)
		if at.distance_squared_to(asked) > 12.0 * 12.0 or at.y < minf(head_line(), pp.y):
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
	G.fx.play_line(A_GUST, position, position + t.dir * ARM, LANE_W * 1.5, 0.17, {"under": true, "col": Kit.GREY_L, "mode": Brush.FOE})
	_teles.erase(t)
	if _teles.is_empty() and state == &"blow":
		_blown()


func _blown() -> void:
	Sfx.play(&"swing_heavy", 0.6, 1.25 if _turn == 0 else 1.0)
	pop_squash(1.24, 0.78)
	G.fx.foe_dust(position, 4)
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
# a blur, two drawings in turns. Loose, it is a thing of its own.
# It is a weight on the end of a springy rod, and moves like one: hub, height and wheel are each on a spring (Man.Lag).
#   hops      down first, then off the ground with its head in front; the foot swings through under it, and the head nods on after it
#   blow      + it winds its wheel back, draws in gulps of air and stretches up and back with them, fuller and fuller; then it is all mouth
#             x the other way: it is pressed down, screwed round and leaning over ...
#   loose     ... and that throws the wheel off. The bare rod whips; it looks after it, runs under it with its head, up on its toe, clack

static var A_WHEEL := Brush.art(&"foes", &"pinwheel")
static var A_FACE := Brush.art(&"foes", &"pinwheel_face")
static var A_GUST := Brush.art(&"foes", &"pinwheel_gust")
const HUB := -41.0
const SIZE := 0.92
const BLUR := 13.0               # rad / s: from here on nobody sees a vane any more
const UP := 0.36                 # the loose wheel: this share of its time it goes up, ...
const GULPS := 3                 # it draws breath so often
const BLOWN := 0.15              # seconds its mouth stays open after a cross

var _l_x := Man.Lag.new(3.3, 0.2)        # how far the hub hangs forward, px
var _l_y := Man.Lag.new(4.6, 0.26)       # ... and down
var _l_turn := Man.Lag.new(2.4, 0.3)     # the wheel, ahead of or behind its own turning
var _l_face := Man.Lag.new(7.0, 0.3)     # how big its face is
var _was: Vector2
var _went: float = 0.0           # px / s its foot goes sideways
var _air: bool = false
var _hit_seen: float = -9.0
var _puffed: int = -1


## Up and down again between a and b (0 outside).
static func _bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / (b - a), 0.0, 1.0) * PI)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var dt := Kit.mo._dt if Kit.mo != null else 0.0
	var acting := live and stagger_t <= 0.0 and stun_t <= 0.0
	var off := live and G.t < rest_until
	# ---- what the ground does to the weight up there
	if live and dt > 0.0:
		var vx := clampf((position.x - _was.x) / dt, -400.0, 400.0) if _was != Vector2.ZERO else 0.0
		if stagger_t <= 0.0:
			_l_x.v -= (vx - _went) * Kit.side * 0.75       # (shoved, its head goes first, not its foot)
		_went = vx
		if _air and z <= 0.0:
			_l_y.v += 170.0                      # down again: it nods, and the wheel is jerked on
			_l_turn.v += 5.0
		elif not _air and z > 0.0:
			_l_y.v += 60.0
		_air = z > 0.0
	_was = position
	if hurt_until != _hit_seen:
		_hit_seen = hurt_until
		_l_x.v += 330.0 * hurt_dir.x * float(facing)
		_l_turn.v -= 9.0
	var g := Kit.breathe(0.02, 3.0)
	var x := 1.6 * sin(G.t * 1.9 + Kit.phase)
	var y := 0.0
	var turn := 0.0
	var foot := Vector2.ZERO
	var tilt := 0.0                          # the foot's
	var f := 0
	var grow := 1.0
	var shake := 0.0
	var eye := Kit.AUTO
	if acting and state == &"hop":
		var u := clampf(st / HOP_TIME, 0.0, 1.0)
		var way := clampf((_hop_to.x - _hop_from.x) / 40.0, -1.0, 1.0) * Kit.side
		x = way * lerpf(11.0, -3.0, u)
		y = lerpf(-4.0, 3.0, u)
		foot.x = way * lerpf(-7.0, 8.0, smoothstep(0.1, 0.85, u)) * _bump(u, -0.25, 1.12)
		foot.y = -3.0 * _bump(u, 0.05, 0.9)      # (it pulls its foot up under it)
		tilt = way * lerpf(0.5, -0.4, u) * _bump(u, 0.0, 1.0)
	elif acting and state == &"blow":
		var sec := maxf((FIRST if _turn == 0 else SECOND) * windup_mul(), 0.45)
		var w := clampf(st / sec, 0.0, 1.0)
		if _turn == 1 and st < BLOWN:
			f = 3
			eye = Kit.OUCH
			x = 15.0
			y = 5.0
			grow = 1.12
			_puffed = -1
		else:
			f = 1
			# gulp by gulp: a dip, and up fuller than before
			var n := mini(int(w * float(GULPS) / 0.8), GULPS)
			var part := clampf(w * float(GULPS) / 0.8 - float(n), 0.0, 1.0) if n < GULPS else 1.0
			var full := (float(n) + smoothstep(0.35, 0.8, part)) / float(GULPS) if n < GULPS else 1.0
			grow = 0.96 + 0.34 * full
			shake = 2.2 * w * w * (1.0 - smoothstep(0.93, 0.97, w))
			if n != _puffed:
				_puffed = n
				_l_face.v += 1.6
			if _turn == 0:
				x = -11.0 * full + 5.0 * _bump(part, 0.0, 0.5) * (1.0 - full)
				y = -5.5 * full + 4.0 * _bump(part, 0.0, 0.5)
				turn = -1.1 * (1.0 - smoothstep(0.1, 0.3, w))
			else:
				x = 9.0 + 5.0 * full
				y = 5.0 + 6.0 * full
				turn = -0.5 * full
				tilt = 0.18 * full
	elif acting and state == &"ask":
		f = 1
		grow = 1.15
	elif off:
		# bare
		f = 2
		eye = Kit.CALM
	elif acting and state == &"idle" and not world.player.dead:
		if st < _pause and st > _pause - 0.1:
			y = 7.0                              # down before it goes up
			x = -2.0
		elif st > 0.9:
			# on its place: now and then it gives its own wheel a puff, and watches
			var every := 1.7 + 0.2 * float(seed_id % 5)
			var h := fposmod(G.t + Kit.phase * 4.0, every)
			if h < 0.3:
				f = 1
				grow = 1.0 + 0.16 * _bump(h, 0.0, 0.3)
				x = -5.0
			elif h < 0.42:
				f = 3
				x = 6.0
				if h - dt < 0.3:
					_l_turn.v += 13.0
			elif h < 0.95:
				Kit.look = Vector2(cos(_ang), sin(_ang))
				tilt = 0.0
	var at := Vector2.ZERO
	var u := 0.0
	if off:
		u = clampf(1.0 - (rest_until - G.t) / LOOSE, 0.0, 1.0)
		at = _flight(u)
		if st < BLOWN and state == &"loose":
			f = 3
			eye = Kit.OUCH
			y = -9.0
			x = -4.0
		elif acting:
			# where is it? it goes under it with its head, and stretches for it at the end
			var near := smoothstep(0.5, 0.86, u)
			x = lerpf(-5.0, clampf(at.x, -12.0, 12.0), near)
			y = lerpf(5.0, -6.0, near) - 3.0 * _bump(u, 0.12, 0.45)
			Kit.look = (Vector2(at.x - _l_x.x, at.y + 6.0)).normalized()
			shake = 0.7 * near
	if stun_t > 0.0 and live:
		# its head goes round, and the wheel rocks to and fro on its heavy side
		var w := G.t * 5.2 + Kit.phase
		f = 2
		x = 12.0 * cos(w)
		y = 5.0 + 3.0 * sin(w)
		turn = 0.7 * sin(G.t * 3.1 + Kit.phase)
	elif live and stagger_t > 0.0 and not off:
		f = 2
	# ---- what comes late
	x = _l_x.to(x, dt)
	y = _l_y.to(y, dt)
	turn = _l_turn.to(turn, dt)
	grow = _l_face.to(grow, dt)
	var s := Kit.sq * g
	var hub := Vector2((foot.x + x) * s.x + sin(st * 68.0) * shake, HUB * s.y + y + minf(x * x * 0.011, 6.0))
	var up := Mx.dir(tilt)
	# the rod stands upright in its foot and bends on the way up
	Kit.curve(self, foot, foot + Vector2(-up.y, up.x) * (HUB * 0.62) + Vector2(-x * 0.12, 0.0), hub)
	Kit.stroke(self, foot - up * 3.4, foot + up * 3.4, Kit.lw * 1.15)
	Kit.free = true                      # (the wheel turns on by itself: nothing to smooth)
	if off:
		_loose_wheel(hub, at, u)
	else:
		_draw_wheel(hub, turn)
	Kit.free = false
	Kit.pic(self, A_FACE, f, Kit.boil(2), hub, Vector2(SIZE, SIZE) * grow / Kit.sq, 0.0, clampf(x * 0.012, -0.25, 0.25))
	Kit.eyes_on(self, 2.4, -2.6 if f != 3 else -4.4, 8.4, 3.4, Kit.Eye.WIDE if f == 2 else Kit.Eye.BALL, eye)


## The loose wheel, as far from the hub as it is at `u` of its time: thrown up, it hangs, and comes down like a leaf, from side to side.
func _flight(u: float) -> Vector2:
	if u < UP:
		var a := 1.0 - u / UP
		return Vector2(10.0 * (1.0 - a * a), -FLY_H * (1.0 - a * a * a))
	var d := (u - UP) / (1.0 - UP)
	return Vector2(10.0 * cos(d * TAU * 1.25) * (1.0 - d * d) + 14.0 * sin(d * TAU * 1.25) * (1.0 - d * d), -FLY_H * (1.0 - lerpf(d * d, d, 0.35)))


func _draw_wheel(hub: Vector2, turn: float) -> void:
	if _spin >= BLUR:
		Kit.prop(self, A_WHEEL, 4 + int(G.t * 24.0) % 2, 0, hub, Vector2.RIGHT, SIZE)
		return
	var a := fposmod((_ang + turn) if facing > 0 else -(_ang + turn), TAU)          # (it turns the same way whichever way it looks)
	var q := int(a / (PI * 0.125)) % 4
	var rest := fposmod(a, PI * 0.5) - float(q) * PI * 0.125
	Kit.prop(self, A_WHEEL, q, 0, hub, Mx.dir(rest), SIZE)


## ... and in the air: it lies over to the side it slips to, and is seen thin and wide as it turns over.
func _loose_wheel(hub: Vector2, at: Vector2, u: float) -> void:
	var d := maxf(u - UP, 0.0) / (1.0 - UP)
	var a := fposmod(_ang if facing > 0 else -_ang, TAU)
	var q := int(a / (PI * 0.125)) % 4
	var rest := fposmod(a, PI * 0.5) - float(q) * PI * 0.125
	var lie := 0.55 * cos(d * TAU * 1.25) * (1.0 - d) * minf(u * 6.0, 1.0)
	var thin := lerpf(1.0, 0.42 + 0.3 * absf(sin(u * 11.0)), _bump(u, 0.02, 0.98))
	var r := Kit.PIC * SIZE
	# (turned in its own plane first, then laid over)
	var e := Mx.dir(rest)
	var ax := Vector2(e.x, e.y * thin).rotated(lie) * r
	var ay := Vector2(-e.y, e.x * thin).rotated(lie) * r
	Brush.stamp(self, A_WHEEL, q, 0, hub + at, ax, ay, Kit.line if Kit.solid else Kit.shade, Brush.FLAT if Kit.solid else Brush.FOE)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_turn", &"_asked", &"_wait_t", &"_ang", &"_spin", &"_pause"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at"]          # moments
const KEPT_P: Array[StringName] = [&"_hop_from", &"_hop_to"]          # places
const KEPT_W: Array[StringName] = [&"_teles"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)


## Between its two crosses it owes the second one.
func mid_attack() -> bool:
	return super.mid_attack() or state == &"blow" or state == &"ask"
