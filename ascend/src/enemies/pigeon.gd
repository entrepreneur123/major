extends Enemy
## 닭둘기 — a city pigeon grown round on chips. Flying is not what it is for any more, and it takes it out on you.
## Loop: struts about at RING px with its head going back and forth, pecks at the floor, does not look at him →
## squats with its wings up while THREE circles in a row light up on its line, the middle one on him (FIRST) →
## takes off, flies over him and lets one dropping fall on each; they go off one after another, GAP s apart, in the
## order it flies → lands on his other side and is done for: beak open, chest heaving, wings on the floor (PANT).
## Beat it: step sideways out of the row (never along it), then walk to where it comes down and hit it while it pants.
## It can be hit in the air too: it drops like a stone and the rest of the row goes out.
## From round 4 the row lies a little ahead of a hero who is walking (at most LEAD_MAX px).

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
const LEAD := 0.45
const LEAD_MAX := 56.0
const STRIDE := 11.0             # one step of its short legs; the head goes forward with every second one

var rest_until: float = 0.0      # it does not ask for its turn before this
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
	var over := 30 if z > 30.0 and not dead else 0           # it flies over everybody's head
	if z_index != over:
		z_index = over


func think(dt: float) -> void:
	match state:
		&"idle":
			if z > 0.0:
				return                   # it was hit in the air: down first
			var d := dist_to_player()
			if G.t >= rest_until and d >= RANGE_MIN and d <= RANGE_MAX and _lay() and want_token():
				_start()
				return
			_stroll(dt, d)
		&"squat", &"fly":
			if _last == null or _last.cancelled:
				_stand_down()
				return
			if state == &"squat":
				if st >= TAKE_OFF * _slow:
					_from = position
					Sfx.play(&"enemy_leap", 0.35, 1.25)
					G.fx.dust(position, 5)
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
	var pp := world.player.position
	var v := position - pp
	v = v / d if d > 1.0 else Vector2.RIGHT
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
	var p := world.player
	_mid = p.position + (p.vel * (FIRST * LEAD * smart())).limit_length(LEAD_MAX)
	var v := _mid - position
	if v.length_squared() < 100.0:
		return false
	_dir = v.normalized()
	# all three on the court: a hero at the wall gets the last one, not the middle one
	var end := _mid + _dir * SPACE
	var over := end - Mx.clamp_to_rect(end, Cfg.ARENA, 8.0)
	if over != Vector2.ZERO:
		_mid -= _dir * minf(over.length() / maxf(absf(_dir.x) if absf(over.x) > absf(over.y) else absf(_dir.y), 0.3), SPACE)
	return (_mid - position).dot(_dir) > SPACE + 6.0


func _spot(i: int) -> Vector2:
	return _mid + _dir * (SPACE * float(i - 1))


func _start() -> void:
	for i in 3:
		_last = warn_circle(_spot(i), HIT_R, FIRST + GAP * float(i), dmg, {"then": _splat.bind(i), "knock": 26.0, "silent": i > 0})
	_slow = _last.dur / (FIRST + GAP * 2.0)
	_fell = 0
	_to = Mx.clamp_to_rect(_spot(2) + _dir * LAND_AT, Cfg.ARENA, Cfg.ARENA_PAD)
	facing = 1 if _dir.x >= 0.0 else -1
	set_state(&"squat")


## Everything by the clock of the warnings: over circle i just FALL seconds before it goes off.
func _fly() -> void:
	var t := _last.t / _slow if not _last.fired else st / _slow + TAKE_OFF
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
		G.fx.dust(position, 6)
		Sfx.play(&"jump_land", 0.4)
		set_state(&"pant")


## The picture of a dropping on its way down; what hurts is the circle it falls into.
func _let_go(i: int) -> void:
	if not _drop_look.is_valid():
		_drop_look = _drop_draw
	var pr := world.shoot({"team": 1, "pos": position, "radius": 7.0, "amount": 0.0,
		"lob": {"to": _spot(i), "dur": FALL * _slow, "h": 1.0}, "draw_fn": _drop_look})
	pr.z_index = 29
	Sfx.play(&"mark_pop", 0.22, 0.8 - 0.06 * float(i))


func _splat(_landed: bool, i: int) -> void:
	Sfx.play(&"hit_light", 0.28, 0.75)
	G.fx.play(A_MESS, _spot(i), Vector2.RIGHT if i != 1 else Vector2.LEFT, 50.0, 1.1, {"ground": true, "from": 1, "col": Kit.shade})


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
# A ball of a chest with a pea of a head on it, and half shut eyes: it has seen everything.
#   idle     the head is thrown forward, stays where it is while the body walks up to it, is thrown forward again;
#            or it pecks: down, down, up, chews
#   squat    flat on the floor, wings up, it gathers itself
#   fly      wings beat fast for how little they do, the body bobs under them; it lands with its tail down
#   pant     head back, beak open, the chest pumps, both wings on the floor

static var A_WALK := Brush.art(&"foes", &"pigeon")
static var A_PECK := Brush.art(&"foes", &"pigeon_peck")
static var A_FLY := Brush.art(&"foes", &"pigeon_fly")
static var A_PANT := Brush.art(&"foes", &"pigeon_pant")
static var A_MESS := Brush.art(&"foes", &"pigeon_mess")
static var _drop_look: Callable = Callable()


func draw_body() -> void:
	Kit.begin(self)
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	if acting:
		match state:
			&"squat":
				var u := clampf(st / (TAKE_OFF * _slow), 0.0, 1.0)
				# down, down ... and up on its toes at the very end
				var act := Kit.crouch(u / 0.7, 0.2) if u < 0.8 else Kit.stretch(0.22 * (u - 0.8) / 0.2)
				Kit.pic(self, A_FLY, 0, 0, Vector2(sin(st * 60.0) * 1.2 * u, 0.0), act)
				_eye(17.0, -40.0)
				return
			&"fly":
				_draw_flight()
				return
			&"pant":
				var puff := sin(st * 11.5)
				var k := 1.0 - 0.35 * clampf(st / PANT, 0.0, 1.0)
				_legs()
				Kit.pic(self, A_PANT, 0, 0, Vector2(0.0, -1.0), Vector2(1.0 + 0.12 * puff * k, 1.0 + 0.06 * puff * k), -0.06 * puff * k)
				_eye(0.0, -52.0, Kit.SHUT if st < PANT * 0.75 else Kit.AUTO)
				return
			&"idle":
				if z > 6.0:
					Kit.pic(self, A_FLY, 1, 0, Vector2.ZERO, Kit.stretch(0.1), 0.0, 0.5)
					_eye(24.5, -40.0, Kit.OUCH)
					return
				if _pecks and intent == &"peck":
					_draw_peck(fposmod(_next - G.t, 0.75))
					return
	# standing or walking
	_legs()
	# (walking: the head goes forward with one foot and waits for the body with the other)
	var nod := fposmod(Kit.t * 1.1 + Kit.phase, 2.0) - 0.8
	var fwd := mo.air[1] > 0.0 if mo.gait > 0.12 and mo.air.size() > 1 else nod > 0.0 and nod < 0.45
	var g := Kit.gait(1.8, 0.05)
	Kit.pic(self, A_WALK, 1 if fwd else 0, Kit.boil(2), Vector2(0.0, -g.x), Kit.breathe(0.025), Kit.recoil(self, 0.35), g.y)
	if fwd:
		_eye(16.0, -51.0)
	else:
		_eye(3.5, -52.5)


## Two quick ones into the floor, then the head comes up and it chews.
func _draw_peck(left: float) -> void:
	var u := 0.75 - left
	_legs()
	if (u > 0.08 and u < 0.2) or (u > 0.3 and u < 0.42):
		Kit.pic(self, A_PECK, 0, 0, Vector2(0.0, -4.0))
		_eye(33.0, -19.5)
	else:
		Kit.pic(self, A_WALK, 1, 0, Vector2.ZERO, Kit.stretch(0.04 * sin(u * 50.0) if u > 0.42 else -0.05))
		_eye(16.0, -51.0)


func _draw_flight() -> void:
	var up := int(st * 17.0) % 2 == 0
	var rot := -0.3 * clampf(1.0 - st / 0.3, 0.0, 1.0)
	var landing := z < HIGH - 5.0 and st > (FIRST - FALL - TAKE_OFF) * _slow
	if landing:
		rot = -0.45 * (1.0 - z / HIGH)
	Kit.pic(self, A_FLY, 1 if up else 2, 0, Vector2(0.0, 2.5 if up else -2.5), Kit.stretch(-0.05 if up else 0.06), 0.0, rot)
	_eye(24.5, -40.5, Kit.OUCH if landing else Kit.AUTO)


func _eye(x: float, y: float, mood: int = Kit.AUTO) -> void:
	Kit.eyes_on(self, x, y, 0.0, 4.6, Kit.Eye.SLEEPY, mood)


func _legs() -> void:
	Kit.walk(self, 2, 11.0, 12.0, STRIDE, 4.5, 5.5, -1.0)


static func _drop_draw(pr: Projectile) -> void:
	var u := clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
	Brush.put(pr, A_MESS, 0, 0, Vector2(0.0, -(HIGH + 4.0) * (1.0 - u * u) - 6.0), Vector2.RIGHT, 50.0, Kit.shade, Brush.PLAIN)
