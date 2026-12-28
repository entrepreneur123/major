extends Enemy
## 닭둘기 — a city pigeon grown round on chips. Flying is not what it is for any more, and it takes it out on you.
## Loop: struts about at RING px with its head going back and forth, pecks at the floor, does not look at him →
## squats with its wings up while THREE circles in a row light up on its line, the middle one on him (FIRST) →
## takes off, flies over him and lets one dropping fall on each; they go off one after another, GAP s apart, in the
## order it flies → lands on his other side and is done for: beak open, chest heaving, wings on the floor (PANT).
## Beat it: step sideways out of the row (never along it), then walk to where it comes down and hit it while it pants.
## It can be hit in the air too: it drops like a stone and the rest of the row goes out.
## From heat 4 on the row lies more and more often across the way of a hero who is running: its middle one goes off as he comes there
## (Enemy.mark).

const RING := 178.0              # where it struts
const RANGE_MIN := 118.0         # it needs a run-up ...
const RANGE_MAX := 255.0         # ... and it is not going to fly far
const HIT_R := 34.0
const SPACE := 62.0              # from one circle to the next
const FIRST := 0.95              # the first circle goes off this long after they all light up ...
const GAP := 0.2                 # ... and the others this much later each
const TAKE_OFF := 0.36
const FALL := 0.26               # how long a dropping falls
const LAND_IN := 0.42            # from over the last circle down to the floor ...
const LAND_AT := 92.0            # ... this far behind it
const HIGH := 72.0               # how high it flies
const PANT := 1.25
const COOLDOWN := 2.3            # x Tune.tempo
const STRIDE := 11.0             # one step of its short legs; the head goes forward with every second one

var rest_until: float = 0.0      # it does not ask for its turn before this
var _rings: Array[Telegraph] = []  # the three circles ...
var _drops: Array = []           # ... and what falls on each: one thing. Struck away, its circle goes too
var _away := false              # (it was the last circle that went like that: the bird flies on)
var _last: Telegraph = null      # the last circle of the row that is running
var _dir: Vector2 = Vector2.RIGHT
var _mid: Vector2 = Vector2.ZERO
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _slow: float = 1.0           # the warnings run at this pace (a swift one is quicker), and it flies by them
var _fell: int = 0               # how many droppings it has let go
var _way: float = 1.0
var _next: float = 0.0           # walks until then, or pecks until then
var _pecks: bool = false


func setup() -> void:
	radius = 24.0
	body_h = 60.0
	_way = 1.0 if seed_id % 2 == 0 else -1.0
	rest_until = G.t + spawn_delay + SPAWN_TIME + 0.9 + float(seed_id % 11) * 0.1


func tick(dt: float) -> void:
	super.tick(dt)
	var over := 30 if z > 30.0 and not dead else 0           # it flies over the other enemies' heads (never over the hero)
	if z_index != over:
		z_index = over


func think(dt: float) -> void:
	match state:
		&"idle":
			if z > 0.0:
				return                   # it was hit in the air: down first
			if G.t >= rest_until and _lay() and want_token():
				_start()
				return
			_stroll(dt, dist_to_player())
		&"squat", &"fly":
			if _last == null or (_last.cancelled and not _away):
				_stand_down()
				return
			if state == &"squat":
				if st >= TAKE_OFF * _slow:
					_from = position
					Sfx.play(&"enemy_leap", 0.35, 1.25)
					G.fx.foe_dust(position, 5)
					set_state(&"fly")
			else:
				_fly()
		&"pant":
			if st >= PANT:
				pop_squash(0.9, 1.12)
				_next = 0.0
				_pecks = true
				set_state(&"idle")


## Not looking at him: some steps along its ring, then something on the floor is more interesting.
func _stroll(dt: float, d: float) -> void:
	if G.t >= _next:
		_pecks = not _pecks and d < RANGE_MAX
		_next = G.t + (0.75 if _pecks else G.rng.randf_range(0.9, 1.9))
		if not _pecks and G.rng.randf() < 0.35:
			_way = -_way
	if _pecks and d > RANGE_MIN - 20.0:
		intent = &"peck"
		separate(dt, 58.0)
		return
	_pecks = false
	intent = &"flank" if d < RANGE_MAX else &"close"
	var pp := world.hero_at(RING_LEAD * cut())
	var v := position - pp
	v = v.normalized() if v.length_squared() > 1.0 else Vector2.RIGHT
	var turn := 0.5 if d < RANGE_MAX else 0.15
	var goal := pp + v.rotated(_way * turn) * RING
	var inside := Mx.clamp_to_rect(goal, Cfg.ARENA, Cfg.ARENA_PAD + 6.0)
	if inside.distance_squared_to(goal) > 1600.0:
		_way = -_way                     # the wall: the other way round
		inside = Mx.clamp_to_rect(pp + v.rotated(_way * 1.1) * RING, Cfg.ARENA, Cfg.ARENA_PAD + 6.0)
	walk_to(inside, dt, 0.8 if d < RANGE_MAX else 1.1)
	separate(dt, 58.0)


## Where the row would lie now. false: there is no room for it from here.
func _lay() -> bool:
	_mid = mark((FIRST + GAP) * windup_mul())
	var v := _mid - position
	var d := v.length()
	if d < RANGE_MIN or d > RANGE_MAX:
		return false
	_dir = v / d
	# all three on the court: a hero at the wall gets the last one, not the middle one
	var end := _mid + _dir * SPACE
	var over := end - Mx.clamp_to_rect(end, Cfg.ARENA, 8.0)
	if over != Vector2.ZERO:
		_mid -= _dir * minf(over.length() / maxf(absf(_dir.x) if absf(over.x) > absf(over.y) else absf(_dir.y), 0.3), SPACE)
	return (_mid - position).dot(_dir) > SPACE + 6.0


func _spot(i: int) -> Vector2:
	return _mid + _dir * (SPACE * float(i - 1))


func _start() -> void:
	_rings.clear()
	_drops.clear()
	_away = false
	for i in 3:
		_last = warn_circle(_spot(i), HIT_R, FIRST + GAP * float(i), dmg, {"then": _splat.bind(i), "knock": 26.0, "silent": i > 0})
		_rings.append(_last)
	_slow = _last.dur / (FIRST + GAP * 2.0)
	_fell = 0
	_to = Mx.clamp_to_rect(_spot(2) + _dir * LAND_AT, Cfg.ARENA, Cfg.ARENA_PAD)
	facing = 1 if _dir.x >= 0.0 else -1
	set_state(&"squat")


## Everything by the clock of the warnings: over circle i just FALL seconds before it goes off.
func _fly() -> void:
	_watch_drops()
	var t := _last.t / _slow if not _last.fired and not _away else st / _slow + TAKE_OFF
	var over0 := FIRST - FALL
	var over2 := over0 + GAP * 2.0
	if t < over0:
		var u := clampf((t - TAKE_OFF) / (over0 - TAKE_OFF), 0.0, 1.0)
		position = _from.lerp(_spot(0), pow(u, 1.25))
		z = HIGH * (1.0 - (1.0 - u) * (1.0 - u))
	elif t < over2:
		position = _spot(0).lerp(_spot(2), (t - over0) / (GAP * 2.0))
		z = HIGH + 3.0 * sin(st * 44.0)
	else:
		var u := clampf((t - over2) / LAND_IN, 0.0, 1.0)
		position = _spot(2).lerp(_to, 1.0 - (1.0 - u) * (1.0 - u))
		z = HIGH * (1.0 - u * u)
	vz = 0.0
	while _fell < 3 and t >= over0 + GAP * float(_fell):
		_let_go(_fell)
		_fell += 1
	if t >= over2 + LAND_IN:
		_last = null
		z = 0.0
		release_token()
		rest_until = G.t + PANT + tempo(COOLDOWN) + float(seed_id % 7) * 0.12
		pop_squash(1.35, 0.66)
		G.fx.foe_dust(position, 6)
		Sfx.play(&"jump_land", 0.4)
		set_state(&"pant")


## The picture of a dropping on its way down; what hurts is the circle it falls into.
func _let_go(i: int) -> void:
	var pr := world.shoot({"team": 1, "pos": position, "radius": 7.0, "amount": 0.0,
		"lob": {"to": _spot(i), "dur": FALL * _slow, "h": 1.0}, "draw_fn": _drop_draw})
	_drops.append(pr)
	Sfx.play(&"mark_pop", 0.22, 0.8 - 0.06 * float(i))


func _watch_drops() -> void:
	for i in range(_drops.size() - 1, -1, -1):
		var c := _rings[i]
		if c.fired or c.cancelled or c.dur - c.t <= 0.1:
			continue
		var pr: Variant = _drops[i]
		if not is_instance_valid(pr) or (pr as Projectile).dead or (pr as Projectile).team != 1:
			c.cancel()
			_away = _away or c == _last


func _splat(_landed: bool, i: int) -> void:
	Sfx.play(&"hit_light", 0.28, 0.75)
	G.fx.play(A_MESS, _spot(i), Vector2.RIGHT if i != 1 else Vector2.LEFT, 50.0, 1.1, {"ground": true, "from": 1, "col": Kit.shade, "mode": Brush.FOE})


func plan(c: Telegraph) -> bool:
	c.pos = _spot(0)
	c.r = HIT_R
	c.dur = FIRST * windup_mul()
	return true


func plan_rest(also: Array[Telegraph]) -> void:
	for i in range(1, 3):
		var c := Telegraph.new()
		c.owner = self
		c.pos = _spot(i)
		c.r = HIT_R
		c.dur = (FIRST + GAP * float(i)) * windup_mul()
		also.append(c)


func _stand_down() -> void:
	_last = null
	release_token()
	set_state(&"idle")


func on_flinch() -> void:
	_last = null


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		_last = null


# ======== LOOK ========
# A ball of a chest with a pea of a head on it, and half shut eyes: it has seen everything. The head has a will of its own (_neck).
#   idle     the head is thrown forward and stays there, over one spot of the floor, while the body walks up to it; and again.
#            Or it pecks: takes aim, down, down, up, chews, swallows. Standing it looks here and there, in jerks
#   squat    lower and lower, its wings come up, its rump wiggles; and up on its toes
#   fly      two fast wings and a heavy body: every stroke lifts it, and it drops back. Before each dropping it squeezes, after it it is lighter.
#            It comes down with its tail first, braking with all it has
#   pant     in, slowly, chest out, head back; and all of it out at once. Slower each time; at last it shakes itself
#   struck   rolls back like the ball it is · stunned its head goes round

static var A_WALK := Brush.art(&"foes", &"pigeon")
static var A_HEAD := Brush.art(&"foes", &"pigeon_head")
static var A_FRONT := Brush.art(&"foes", &"pigeon_front")
static var A_PECK := Brush.art(&"foes", &"pigeon_peck")
static var A_FLY := Brush.art(&"foes", &"pigeon_fly")
static var A_WING := Brush.art(&"foes", &"pigeon_wing")
static var A_PANT := Brush.art(&"foes", &"pigeon_pant")
static var A_MESS := Brush.art(&"foes", &"pigeon_mess")
const NOD := 30.0                # px of floor from one throw of its head to the next ...
const THROW := 0.24              # ... and this part of it is the throw; for the rest the head stands still over the floor
const REACH := 12.5              # px between the head drawn in and thrown out (the four drawings)
const SQUEEZE := 0.08            # s before a dropping it draws itself together

var _neck: float = 0.0           # 0 head drawn in … 1 thrown forward
var _drawn_t: float = -9.0


func draw_body() -> void:
	Kit.begin(self)
	var dt := clampf(Kit.t - _drawn_t, 0.0, 0.1)
	_drawn_t = Kit.t
	if not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0:
		match state:
			&"squat":
				_draw_squat()
				return
			&"fly":
				_draw_flight()
				return
			&"pant":
				_draw_pant()
				return
			&"idle":
				if z > 6.0:
					_draw_tumble()
					return
				if _pecks and intent == &"peck":
					_draw_peck(0.75 - fposmod(_next - G.t, 0.75), dt)
					return
	elif z > 6.0 and dying_t < 0.0 and not preview:
		_draw_tumble()
		return
	var base := Vector2.ZERO
	var act := Vector2.ONE
	var rot := 0.0
	var mood := Kit.AUTO
	var to := 0.35
	var quick := 14.0
	if preview:
		act = Kit.breathe(0.025)
	elif dying_t >= 0.0:
		pass
	elif stagger_t > 0.0:
		rot = _roll(0.5)
		base.x = 4.0 * signf(rot) * exp(-(G.t - _flinch_at) * 9.0)
		act = Kit.stretch(-0.14 * exp(-(G.t - _flinch_at) * 12.0))
		to = 0.0
		quick = 40.0
	elif stun_t > 0.0:
		# the head goes round on a body that has sat down
		var w := Kit.t * 3.9 + Kit.phase
		to = 0.5 + 0.6 * sin(w)
		base = Vector2(1.5 * cos(w), 3.0)
		rot = 0.12 * cos(w)
		act = Kit.stretch(-0.07 + 0.03 * sin(w * 2.0))
		quick = 30.0
	else:
		var g := Kit.gait(2.2, 0.06)
		base.y = -g.x
		rot = g.y + _roll(0.3)
		if mo.gait > 0.12:
			var u := fposmod(mo.px / NOD + Kit.phase, 1.0)
			to = -0.1 + 1.2 * (smoothstep(0.0, THROW, u) if u < THROW else 1.0 - (u - THROW) / (1.0 - THROW))
			# (walking up or down the picture there is less to see of it)
			to = lerpf(0.45, to, clampf(absf(mo.dir.x) * 1.4, 0.7, 1.0))
			rot += 0.05 * (to - 0.5)
			quick = 110.0
		else:
			# one jerk, and it stares; now and then it puffs itself up and lets it settle
			var n := int(Kit.t * 1.5 + Kit.phase * 5.0)
			to = float((n * 29 + seed_id * 7) % 4) * 0.33
			var puff := fposmod(Kit.t * 0.19 + Kit.phase, 1.0) / 0.19
			act = Kit.breathe(0.025)
			if puff < 0.5:
				act *= 1.0 + 0.09 * sin(puff / 0.5 * PI)
				rot += 0.07 * sin(puff * 70.0) * sin(puff / 0.5 * PI)
				to = 0.0
	_neck = lerpf(_neck, to, 1.0 - exp(-quick * dt)) if not preview else 0.3
	_legs()
	if not preview and dying_t < 0.0 and absf(mo.face) < 0.6 and stagger_t <= 0.0:
		_draw_front(base, act)
		return
	_stand(base, act, rot, mood)


## Body and head: the four drawings of the head and a bit of a push between them, so that it glides.
func _stand(base: Vector2, act: Vector2, rot: float, mood: int = Kit.AUTO) -> void:
	Kit.pic(self, A_WALK, 0, Kit.boil(2), base, act, 0.0, rot)
	var f := clampf(_neck, -0.1, 1.1) * 3.0
	var i := clampi(roundi(f), 0, 3)
	Kit.free = true
	Kit.pic(self, A_HEAD, i, 0, base + Vector2((f - float(i)) * REACH / 3.0, 0.0), act, 0.0, rot)
	Kit.free = false
	_eye(3.5 + REACH / 3.0 * float(i), -52.5 + 0.5 * float(i), mood)


## Half way round: its front in full width, for the few frames that it is that.
func _draw_front(base: Vector2, act: Vector2) -> void:
	draw_set_transform(draw_at, 0.0, Vector2(draw_scale if mo.face >= 0.0 else -draw_scale, draw_scale))
	Kit.free = true
	Kit.pic(self, A_FRONT, 0, 0, base, act)
	Kit.free = false
	Kit.eyes_on(self, 0.0, -53.0, 11.5, 3.9, Kit.Eye.SLEEPY)


## The way it rolls when it was struck.
func _roll(most: float) -> float:
	var s := G.t - _flinch_at
	if s > 0.9 or s < 0.0:
		return 0.0
	return most * (1.0 if hurt_dir.x * Kit.side >= 0.0 else -1.0) * exp(-s * 5.0) * cos(s * 10.5)


## It draws its head back, twice into the floor with all of its body behind it, comes up, chews, and swallows.
func _draw_peck(u: float, dt: float) -> void:
	_legs()
	var hit := u - (0.08 if u < 0.25 else 0.3)
	if hit >= 0.0 and hit < 0.12:
		var way := smoothstep(-0.01, 0.045, hit)
		var dent := 0.1 * smoothstep(0.02, 0.07, hit) * exp(-maxf(hit - 0.06, 0.0) * 18.0)
		Kit.pic(self, A_PECK, 0, 0, Vector2(0.0, -4.0), Vector2(1.0 + dent * 0.6, 1.0 - dent), 0.0, 0.05 * way)
		_eye(33.0, -19.5, Kit.SHUT if way > 0.9 else Kit.AUTO)
		_neck = 1.0
		return
	var act := Vector2.ONE
	var rot := 0.0
	var to := 0.1
	if u < 0.08:
		act = Kit.crouch(u / 0.08, 0.08)
		rot = -0.1 * u / 0.08
	elif u < 0.3:
		rot = 0.13
		to = 0.8
	elif u < 0.62:
		# (chews)
		rot = -0.08 * Kit.spring(u - 0.42, 4.0, 9.0)
		to = 0.62 + 0.3 * sin(u * 62.0)
	else:
		# ... and down it goes
		act = Kit.stretch(0.09 * sin((u - 0.62) / 0.13 * PI))
		to = 0.0
	_neck = lerpf(_neck, to, 1.0 - exp(-48.0 * dt))
	_stand(Vector2.ZERO, act, rot, Kit.SHUT if u > 0.62 else Kit.AUTO)


func _draw_squat() -> void:
	var u := clampf(st / (TAKE_OFF * _slow), 0.0, 1.0)
	var down := Mx.ease(Mx.E.OUT_QUAD, clampf(u / 0.72, 0.0, 1.0))
	var up := smoothstep(0.72, 1.0, u)
	var wag := sin(pow(u, 1.5) * 15.0) * smoothstep(0.15, 0.4, u) * (1.0 - up)
	var act := Kit.stretch(-0.24 * down * (1.0 - up) + 0.26 * up)
	_bird(0, Vector2(2.4 * wag - 2.0 * down * (1.0 - up), 0.0), act, 0.06 * wag - 0.3 * up, lerpf(0.25, 0.85, down) + 0.3 * up, lerpf(0.2, 0.7, smoothstep(0.1, 0.8, u)) + 0.4 * up, Kit.ANGRY if u > 0.75 else Kit.AUTO)
	_neck = 0.6


func _draw_flight() -> void:
	var t := (_last.t / _slow) if _last != null and not _last.fired and not _away else st / _slow + TAKE_OFF
	var over0 := FIRST - FALL
	var over2 := over0 + GAP * 2.0
	var climb := 1.0 - clampf((t - TAKE_OFF) / (over0 - TAKE_OFF), 0.0, 1.0)
	var land := clampf((t - over2) / LAND_IN, 0.0, 1.0)
	# hard at first, harder when it brakes
	var beats := st * 7.8 + 1.4 * (1.0 - exp(-st * 7.0)) + 2.0 * land * land
	var near := _beat(beats)
	var rot := -0.42 * climb * climb - 0.66 * smoothstep(0.05, 0.6, land) + 0.5 * smoothstep(0.75, 1.0, land) + 0.05
	# (the stroke lifts it, and it hangs there until it sinks again)
	var base := Vector2(0.0, 2.3 * sin((fposmod(beats, 1.0) - 0.12) * TAU) * smoothstep(0.0, 0.12, st))
	var k := 0.04 * near + 0.18 * exp(-st * 16.0)
	for i in 3:
		var s := t - (over0 + GAP * float(i))
		if s > -SQUEEZE and s <= 0.0:
			k = -0.15 * smoothstep(-SQUEEZE, 0.0, s)
		elif s > 0.0 and s < 0.13:
			k = lerpf(-0.15, 0.17, smoothstep(0.0, 0.055, s)) * (1.0 - smoothstep(0.055, 0.13, s))
			base.y -= 4.0 * sin(s / 0.13 * PI)
	var mood := Kit.AUTO
	if land > 0.0:
		mood = Kit.OUCH
	elif k < -0.08:
		mood = Kit.SHUT
	_bird(1, base, Kit.stretch(k), rot, near, _beat(beats - 0.08), mood)


## 1 the wing is up … -0.85 down. Down is quick, up takes its time.
static func _beat(x: float) -> float:
	var u := fposmod(x, 1.0)
	return lerpf(1.0, -0.85, smoothstep(0.0, 0.36, u)) if u < 0.36 else lerpf(-0.85, 1.0, smoothstep(0.36, 1.0, u))


## Hit in the air: over and over, all of it loose.
func _draw_tumble() -> void:
	var s := maxf(G.t - _flinch_at, 0.0)
	var way := 1.0 if hurt_dir.x * Kit.side >= 0.0 else -1.0
	_bird(1, Vector2.ZERO, Kit.stretch(0.08), way * (0.4 + 2.2 * minf(s, 0.4)), 0.75 + 0.25 * sin(Kit.t * 40.0), 0.7 - 0.25 * sin(Kit.t * 40.0), Kit.OUCH)


## Its body in one of the two drawings without wings (0 squat, 1 flight) with both of its wings on it; `near`, `far`: 1 up … -1 down.
func _bird(f: int, base: Vector2, act: Vector2, rot: float, near: float, far: float, mood: int) -> void:
	var s := Kit.sq * act
	var a := Vector2(-3.5, -23.0) if f == 1 else Vector2(-8.0, -18.5)
	var b := Vector2(7.0, -30.0) if f == 1 else Vector2(5.5, -30.0)
	var k := 0.92 if f == 1 else 0.8
	Kit.free = true                      # (they beat; nothing is to smooth that)
	_wing(base + Vector2(b.x * s.x, b.y * s.y).rotated(rot), rot + 0.6, k * 0.9, far, Pal.LIGHT)
	Kit.free = false
	Kit.pic(self, A_FLY, f, 0, base, act, 0.0, rot)
	var at := Kit.on(a.x, a.y)
	if f == 1:
		_eye(24.5, -40.5, mood)
	else:
		_eye(17.0, -40.0, mood)
	Kit.free = true
	_wing(at, rot + (0.1 if f == 1 else -0.5), k, near)
	Kit.free = false


func _wing(at: Vector2, rot: float, k: float, beat: float, col: Color = Color(0, 0, 0, 0)) -> void:
	# seen from the edge it is never nothing
	var y := beat if absf(beat) > 0.16 else (0.16 if beat >= 0.0 else -0.16)
	Kit.pic(self, A_WING, 0, 0, at, Vector2(k * (1.12 - 0.12 * absf(beat)), k * y), 0.0, rot, col)


func _draw_pant() -> void:
	_legs()
	var left := PANT - st
	if left < 0.2:
		# enough: it shakes itself from the rump up
		var w := sin(st * 52.0) * sin(clampf(left / 0.2, 0.0, 1.0) * PI)
		_neck = 0.0
		_stand(Vector2(1.5 * w, 0.0), Vector2(1.06, 1.03), 0.13 * w, Kit.SHUT)
		return
	var breath := 4.9 * st - 1.25 * st * st + 0.62
	var u := fposmod(breath, 1.0)
	var k := 1.0 - 0.45 * clampf(st / PANT, 0.0, 1.0)
	if u < 0.6:
		var fill := smoothstep(0.0, 0.6, u)
		Kit.pic(self, A_PANT, 0, 0, Vector2(0.0, -1.0), Vector2(0.95 + 0.13 * fill * k, 0.93 + 0.12 * fill * k), 0.0, -0.09 * fill * k)
		_eye(0.0, -52.0, Kit.SHUT if st < PANT * 0.7 else Kit.AUTO)
	else:
		var out := (u - 0.6) / 0.4
		Kit.pic(self, A_PANT, 1, 0, Vector2(0.0, -1.0), Kit.stretch(0.07 * k - 0.17 * k * smoothstep(0.0, 0.5, out) + 0.04 * out), 0.0, 0.05 * k * smoothstep(0.0, 0.5, out))
		_eye(6.5, -44.0, Kit.OUCH if st < PANT * 0.7 else Kit.AUTO)


func _eye(x: float, y: float, mood: int = Kit.AUTO) -> void:
	Kit.eyes_on(self, x, y, 0.0, 4.6, Kit.Eye.SLEEPY, mood)


func _legs() -> void:
	Kit.walk(self, 2, 11.0, 12.0, STRIDE, 4.5, 5.5, -1.0)


static func _drop_draw(pr: Projectile) -> void:
	var u := clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
	Brush.put(pr, A_MESS, 0, 0, Vector2(0.0, -(HIGH + 4.0) * (1.0 - u * u) - 6.0), Vector2.RIGHT, 50.0, Kit.shade, Brush.FOE)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_way", &"_pecks", &"_away", &"_dir", &"_slow", &"_fell"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next"]          # moments
const KEPT_P: Array[StringName] = [&"_mid", &"_from", &"_to"]          # places
const KEPT_W: Array[StringName] = [&"_rings", &"_drops", &"_last"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)


## Its three circles are one attack.
func mid_attack() -> bool:
	return super.mid_attack() or state == &"squat" or state == &"fly"
