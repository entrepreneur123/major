extends Enemy
## 앵앵이 — a mosquito that has drunk too much, with a bendy straw for a nose. Comes in swarms, dies of a slap.
## Loop: flies restless loops round the hero, curl on curl and never straight → stops dead in the air, folds
## its straw straight at him (WINDUP; a short lane of LANE x LANE_W px) → shoots down the lane → the straw is
## stuck in the floor and folded up like an accordion: it hangs there head down for STUCK_TIME → plops out,
## and needs a while before it stings again.
## Beat it: when one of them stops, step sideways out of its short lane; slap it while it is stuck.
## From heat 4 on the needle more and more often points to where a hero who is running will be when it comes (Enemy.mark), and
## its loops run ahead of him.
## It hangs in the air (z = HOVER) as long as it can think: stunned or struck it drops, and climbs again.

const LANE := 130.0
const LANE_W := 26.0
const WINDUP := 0.62
const DART_TIME := 0.13
const DART_EARLY := 0.09         # the dart leaves this long before the lane fires: the needle arrives with the blow
const DART_STOP := 16.0          # the needle sticks in the floor this far before the end of its lane
const STUCK_TIME := 0.9
const FREE_TIME := 0.3
const COOLDOWN := 1.5            # x Tune.tempo; a swarm takes turns anyway
const RING := 104.0              # its loops run round him at about this distance ...
const RING_SWING := 20.0         # ... in and out by this much
const CURL := 30.0               # and every loop has small loops on it: radius ...
const CURL_RATE := 5.2           # ... and pace (rad/s)
const HOVER := 24.0
const LOW := 3.0                 # how high it hangs while it aims: down in its lane

var rest_until: float = 0.0      # it does not ask for its turn before this
var _tele: Telegraph = null
var _v: Vector2 = Vector2.ZERO
var _way: float = 1.0            # which way round him
var _turn_at: float = 0.0
var _dir: Vector2 = Vector2.RIGHT
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _ph: float = 0.0


func setup() -> void:
	radius = 14.0
	body_h = 54.0
	_ph = float(seed_id % 628) * 0.01
	_way = 1.0 if seed_id % 2 == 0 else -1.0
	rest_until = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 11) * 0.12


func tick(dt: float) -> void:
	super.tick(dt)
	# a body in the air holds its height by itself, also at its post; whoever is struck or stunned drops
	if dead or state == &"spawn" or arrival == &"drop" or stagger_t > 0.0 or stun_t > 0.0:
		return
	var h := HOVER + sin(G.t * 3.7 + _ph) * 4.0
	match state:
		&"aim", &"dart":
			h = LOW
		&"stuck":
			h = 0.0
	if state == &"dart" or state == &"stuck":
		z = minf(z, maxf(h, z - 600.0 * dt))
	else:
		z += (h - z) * (1.0 - exp(-11.0 * dt))
	vz = 0.0


func on_march(_dt: float, _px: float) -> void:
	pass                             # it flies in: no hop


func think(dt: float) -> void:
	match state:
		&"idle":
			_loops(dt)
			var at := mark(wind_of(WINDUP)) - position
			if G.t >= rest_until and at.length() <= LANE - 14.0:
				_dir = at.normalized() if at.length() > 2.0 else Vector2(facing, 0.0)
				if want_token():
					_tele = warn_strip(position, _dir, LANE, LANE_W, WINDUP, dmg, {"then": _fired, "knock": 22.0})
					_v = Vector2.ZERO
					facing = 1 if _dir.x >= 0.0 else -1
					set_state(&"aim")
		&"aim":
			if _tele == null or _tele.cancelled:
				_stand_down()
			elif _tele.dur - _tele.t <= DART_EARLY:
				_from = position
				_to = Mx.clamp_to_rect(position + _dir * (LANE - DART_STOP), Cfg.ARENA, Cfg.ARENA_PAD)
				Sfx.play(&"thrust", 0.3, 1.7)
				set_state(&"dart")
		&"dart":
			if _tele != null and _tele.cancelled:
				_stand_down()
				return
			position = _from.lerp(_to, minf(st / DART_TIME, 1.0))
			if st >= DART_TIME and _tele == null:
				z = 0.0
				G.fx.foe_dust(position, 2, 60.0)
				pop_squash(1.3, 0.7)
				rest_until = G.t + STUCK_TIME + tempo(COOLDOWN) + float(seed_id % 7) * 0.1      # (now: a blow may free it early)
				set_state(&"stuck")
		&"stuck":
			if st >= STUCK_TIME:
				Sfx.play(&"mark_pop", 0.22, 1.5)
				pop_squash(0.72, 1.4)
				set_state(&"free")
		&"free":
			position = Mx.clamp_to_rect(position - _dir * 90.0 * dt, Cfg.ARENA, Cfg.ARENA_PAD)
			if st >= FREE_TIME:
				_v = -_dir * 120.0
				set_state(&"idle")


## Restless: always toward a point a little further round him, with a curl on top. Blocked by a wall it turns round.
func _loops(dt: float) -> void:
	var pp := world.hero_at(RING_LEAD * cut())
	var v := position - pp
	var d := v.length()
	if d < 1.0:
		v = Vector2.RIGHT.rotated(_ph)
		d = 1.0
	if G.t >= _turn_at:
		_turn_at = G.t + G.rng.randf_range(1.4, 3.0)
		if G.rng.randf() < 0.5:
			_way = -_way
	var ring := RING + RING_SWING * sin(G.t * 1.3 + _ph)
	var far := clampf((d - ring) / 160.0, 0.0, 1.0)
	var goal := pp + (v / d).rotated(_way * lerpf(0.9, 0.35, far)) * lerpf(ring, d - 70.0, far)
	goal += Vector2.RIGHT.rotated(G.t * CURL_RATE * _way + _ph) * CURL
	var inside := Mx.clamp_to_rect(goal, Cfg.ARENA, Cfg.ARENA_PAD)
	if inside.distance_squared_to(goal) > 900.0 and inside.distance_squared_to(position) < 1600.0:
		_way = -_way
		_turn_at = G.t + 1.0
	var sp := move_speed()
	_v = _v.lerp(((inside - position) * 4.0).limit_length(sp), 1.0 - exp(-7.0 * dt))
	position += _v * dt
	separate(dt, 34.0)
	intent = &"close" if d > RING + 60.0 else &"flank"
	face_player()


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = _dir
	c.length = LANE
	c.width = LANE_W
	c.dur = WINDUP * windup_mul()
	return true


func _fired(_landed: bool) -> void:
	_tele = null
	release_token()


func _stand_down() -> void:
	_tele = null
	release_token()
	set_state(&"idle")


func on_flinch() -> void:
	_tele = null
	_v = Vector2.ZERO


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		_tele = null
		_v = Vector2.ZERO


# ======== LOOK ========
# All belly, two dots for eyes, a striped straw that folds. Its wings hold up the belly, and the belly does what it likes: it swings after
# every curl, and the straw swings after the belly (_belly, _straw).
#   idle    reels round him; every few seconds a hiccup lifts all of it
#   aim     stops: the belly swings on, the straw springs straight; then it is drawn back like an arrow, further and further, trembling
#   dart    one long drop with a straw in front
#   stuck   runs up on its own straw, bounces, hangs there limp. A tug. A better one. Two quick ones. And then with all it has
#   free    head over heels out of the hole, its nose whipping after it
#   struck  spins away with the blow · stunned it lies on its back, legs in the air, and has the hiccups

static var A_BODY := Brush.art(&"foes", &"gnat")
static var A_NOSE := Brush.art(&"foes", &"gnat_nose")
static var A_STUCK := Brush.art(&"foes", &"gnat_stuck")
static var A_WING := Brush.art(&"foes", &"gnat_wing")
const HANG := Vector2(0.0, -28.0)           # the middle of the body when its legs touch the floor
const FACE := Vector2(8.6, -7.4)            # where the straw goes in (px of the body)
const LAIN := Vector2(0.0, -13.0)           # its middle when it lies on its back
# its tugs at the straw: from, to (s of `stuck`), how hard; the last one is the one that does it
const TUGS: Array[Vector3] = [Vector3(0.25, 0.34, 0.35), Vector3(0.44, 0.56, 0.6), Vector3(0.61, 0.66, 0.5), Vector3(0.7, 1.2, 1.0)]

var _belly: Vector2 = Vector2.ZERO          # how far it has swung, and how fast
var _straw: Vector2 = Vector2.ZERO          # the same of its straw
var _over: float = 0.0                      # 0 upright … 1 on its back
var _drawn_t: float = -9.0


func draw_body() -> void:
	Kit.begin(self)
	var gap := Kit.t - _drawn_t
	_drawn_t = Kit.t
	var fresh := preview or gap > 0.25 or gap < 0.0
	var dt := 0.0 if fresh else minf(gap, 0.034)
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var base := HANG
	if preview:
		base.y -= 10.0 + 3.0 * sin(Kit.t * 3.7)
	if acting and state == &"stuck":
		_draw_stuck()
		return
	var rot := 0.0
	var pose := 0
	var act := Vector2.ONE
	var dance := Vector2.ZERO
	var beat := int(Kit.t * 21.0 + Kit.phase * 3.0)
	var fold := 0.0                          # how far its wings are laid back
	var hic := _hiccup()
	if not preview and dying_t < 0.0:
		_over = move_toward(_over, 1.0 if stun_t > 0.0 and z < 8.0 else 0.0, dt * 6.0)
	if acting:
		match state:
			&"idle":
				_belly = _swing(_belly, clampf(_v.x * face_w() / 330.0, -0.42, 0.55), 120.0, 4.6, dt)
				rot = clampf(_belly.x, -0.7, 0.8)
				base.y -= 7.0 * hic
				act = Kit.stretch(0.2 * hic) * Kit.breathe(0.03, 7.0)
			&"aim":
				var u := clampf(st / (WINDUP - DART_EARLY), 0.0, 1.0)
				var pull := smoothstep(0.12, 0.95, u)
				pose = 1
				rot = _nose() + 0.42 * Kit.spring(st, 4.6, 10.0) * smoothstep(0.0, 0.05, st)
				base = HANG.lerp(Vector2(0.0, -13.0), smoothstep(0.0, 0.14, st))
				act = Vector2(1.0 - 0.17 * pull, 1.0 + 0.13 * pull)
				dance = Vector2(-13.0 * pull, 1.7 * sin(st * 85.0) * pull * pull).rotated(_nose())
				fold = -0.55 * pull
				_belly = Vector2.ZERO
			&"dart":
				pose = 2
				rot = _nose()
				base = Vector2(0.0, -12.0)
				var u := clampf(st / DART_TIME, 0.0, 1.0)
				act = Vector2(1.28 - 0.16 * u, 0.8 + 0.1 * u)
				fold = 0.2
			&"free":
				# (it stood on its head)
				rot = -2.1 * exp(-st * 9.0) + 0.45 * sin(minf(st * 16.0, TAU)) * exp(-st * 5.0)
				base.y += 9.0 * exp(-st * 12.0)
				act = Kit.stretch(0.26 * Kit.spring(st, 4.0, 9.0))
				_belly = Vector2(rot, 0.0)
	elif not preview and dying_t < 0.0:
		var s := G.t - _flinch_at
		if stagger_t > 0.0:
			var way := 1.0 if hurt_dir.x * Kit.side >= 0.0 else -1.0
			rot = way * 1.7 * exp(-s * 4.0) * cos(s * 8.0)
			_belly = Vector2(rot, 0.0)
			beat = 0
			fold = 0.5
		else:
			_belly = _swing(_belly, 0.0, 120.0, 6.0, dt)
			rot = _belly.x * (1.0 - _over)
			beat = 0 if fposmod(Kit.t * 1.1 + Kit.phase, 1.0) < 0.72 else int(Kit.t * 24.0)
	if _over > 0.0 and pose == 0:
		# on its back, rocking a little; the wings under it buzz in vain
		var o := smoothstep(0.0, 1.0, _over)
		rot = lerpf(rot, 2.75 + 0.12 * sin(Kit.t * 2.9 + Kit.phase) + 0.3 * hic, o)
		base = base.lerp(LAIN - Vector2(0.0, 6.0 * hic), o)
		act = act.lerp(Kit.breathe(0.05, 3.4) * Kit.stretch(-0.1 + 0.2 * hic), o)
	var root := Vector2(-4.5, -9.0) if pose == 0 else Vector2(-4.0, -7.5)
	var lift := fold + (0.15 if pose == 0 else (0.0 if pose == 1 else -0.25))
	# the far wing, the straw, the body, the near wing
	_wing(base + dance + (root + Vector2(3.0, 0.0)).rotated(rot), rot + 0.75 + lift, beat + 1, 1.0)
	if pose == 0:
		# it hangs, whichever way the face is turned; only on its back it lies across it
		var hang := rot * 0.35 + 0.9 * hic if _over < 0.5 else rot - 0.5
		_straw = Vector2(rot, 0.0) if fresh else _swing(_straw, hang, 170.0, 5.0, dt)
		var s := Kit.sq * act
		Kit.free = true
		Kit.prop(self, A_NOSE, 0, 0, base + dance + Vector2(FACE.x * s.x, FACE.y * s.y).rotated(rot), Vector2.from_angle(clampf(_straw.x, rot - 1.1, rot + 1.1)))
		Kit.free = false
	else:
		_straw = Vector2(rot, 0.0)
	Kit.pic(self, A_BODY, pose, Kit.boil(2, 6.0), base + dance, act, 0.0, rot)
	_wing(Kit.on(root.x, root.y), rot + lift, beat, 1.0)
	Kit.eyes_on(self, 7.4, -9.2 if pose == 0 else -3.6, 6.4, 4.4, Kit.Eye.WIDE if hic > 0.0 else Kit.Eye.BALL)


## Head down on its folded straw. Its nose is fast, the rest of it goes on.
func _draw_stuck() -> void:
	var tug := 0.0
	for t in TUGS:
		if st >= t.x and st < t.y:
			tug = t.z * smoothstep(t.x, t.x + 0.05, st) * (1.0 - smoothstep(t.y - 0.03, t.y, st))
			tug *= 1.0 + 0.16 * sin(st * 90.0)
	var over := 0.55 * exp(-st * 5.5) * sin(minf(st * 15.0, 5.0 * PI))
	var limp := 0.12 * sin(st * 7.0 + Kit.phase) * smoothstep(0.1, 0.25, st) * (1.0 - minf(tug, 1.0))
	var rot := over + limp - 0.12 * tug
	var act := Kit.stretch(0.3 * tug - 0.3 * Kit.spring(st, 4.4, 9.0) - 0.05)
	var beat := int(Kit.t * 24.0) if tug > 0.05 else 0
	_wing(Vector2(1.0, -44.0 * act.y).rotated(rot), 0.7 + rot, beat, -1.0)
	Kit.pic(self, A_STUCK, int(st * 24.0) % 2 if tug > 0.05 else int(st * 5.0) % 2, 0, Vector2.ZERO, act, 0.0, rot)
	_wing(Kit.on(-9.0, -45.0), -0.7 + rot, beat, 1.0)
	Kit.eyes_on(self, -4.0, -24.4, 6.4, 4.2, Kit.Eye.BALL, Kit.OUCH if tug > 0.05 or st < 0.12 else (Kit.SHUT if st < 0.24 else Kit.CALM))
	_belly = Vector2.ZERO
	_straw = Vector2.ZERO


## 0 … 1 … 0: it has the hiccups. Each of them has its own clock.
func _hiccup() -> float:
	if preview:
		return 0.0
	var every := 2.6 + 0.35 * float(seed_id % 7)
	var u := fposmod(Kit.t + Kit.phase * every, every)
	return sin(u / 0.17 * PI) if u < 0.17 else 0.0


## A thing on a spring: x where it is, y how fast; pulled to `to`.
static func _swing(s: Vector2, to: float, k: float, c: float, dt: float) -> Vector2:
	var v := s.y + ((to - s.x) * k - s.y * c) * dt
	return Vector2(s.x + v * dt, v)


## side -1: it grows to the right.
func _wing(at: Vector2, ang: float, beat: int, side: float) -> void:
	Kit.free = true                      # (its three drawings beat it by themselves)
	Kit.prop(self, A_WING, posmod(beat, 3), 0, at, Vector2(side, 0.0).rotated(ang), 1.0, side < 0.0)
	Kit.free = false


## Which way its nose points, turned in figure space.
func _nose() -> float:
	return atan2(_dir.y, maxf(absf(_dir.x), 0.02))


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_way", &"_ph", &"_dir", &"_v"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_turn_at"]          # moments
const KEPT_P: Array[StringName] = [&"_from", &"_to"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
