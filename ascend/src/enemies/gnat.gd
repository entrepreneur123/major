extends Enemy
## 앵앵이 — a mosquito that has drunk too much, with a bendy straw for a nose. Comes in swarms, dies of a slap.
## Loop: flies restless loops round the hero, curl on curl and never straight → stops dead in the air, folds
## its straw straight at him (WINDUP; a short lane of LANE x LANE_W px) → shoots down the lane → the straw is
## stuck in the floor and folded up like an accordion: it hangs there head down for STUCK_TIME → plops out,
## and needs a while before it stings again.
## Beat it: when one of them stops, step sideways out of its short lane; slap it while it is stuck.
## From round 4 the needle points a little ahead of a hero who is walking (at most LEAD_MAX px).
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
const LEAD := 0.5
const LEAD_MAX := 36.0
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
			if G.t >= rest_until and dist_to_player() <= LANE - 14.0:
				_dir = _aim()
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
				G.fx.dust(position, 2, 60.0)
				pop_squash(1.3, 0.7)
				rest_until = G.t + STUCK_TIME + FREE_TIME
				set_state(&"stuck")
		&"stuck":
			if st >= STUCK_TIME:
				rest_until = G.t + tempo(COOLDOWN) + float(seed_id % 7) * 0.1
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
	var pp := world.player.position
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


func _aim() -> Vector2:
	var p := world.player
	var at := p.position + (p.vel * (WINDUP * LEAD * smart())).limit_length(LEAD_MAX)
	var v := at - position
	return v.normalized() if v.length_squared() > 4.0 else Vector2(facing, 0.0)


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
# All belly, two goggle eyes, a striped straw that folds.
#   idle    hangs under its wings and leans into its loops, the straw dangling
#   aim     the straw snaps straight, the belly draws in and back, and it trembles
#   dart    one long drop with a straw in front
#   stuck   head down on its folded straw, legs in the air; it tugs, twice, three times
#   free    out with a plop, wringing its nose

static var A_BODY := Brush.art(&"foes", &"gnat")
static var A_STUCK := Brush.art(&"foes", &"gnat_stuck")
static var A_WING := Brush.art(&"foes", &"gnat_wing")
const HANG := Vector2(0.0, -28.0)           # the middle of the body when its legs touch the floor


func draw_body() -> void:
	Kit.begin(self)
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var base := HANG
	if preview:
		base.y -= 10.0 + 3.0 * sin(Kit.t * 3.7)
	if acting and state == &"stuck":
		# three tugs, each a little stronger; between them it hangs
		var u := st / STUCK_TIME
		var tug := maxf(0.0, sin(u * TAU * 3.0)) * (0.4 + 0.6 * u)
		var sway := sin(st * 13.0) * 0.1
		var beat := int(Kit.t * 20.0) if tug > 0.05 else 0
		_wing(Vector2(1.0 + 45.0 * sway, -44.0), 0.7 + 0.12 * sway, beat, -1.0)
		Kit.pic(self, A_STUCK, int(st * 9.0) % 2, 0, Vector2.ZERO, Kit.stretch(0.16 * tug - 0.05), sway, 0.0)
		_wing(Kit.on(-9.0, -45.0), -0.7 + 0.12 * sway, beat, 1.0)
		Kit.eyes_on(self, -4.0, -24.4, 7.4, 4.2, Kit.Eye.WIDE, Kit.OUCH if tug > 0.05 else Kit.SHUT)
		return
	var rot := 0.0
	var pose := 0
	var act := Kit.breathe(0.05, 7.0)
	var dance := Vector2.ZERO
	if acting:
		match state:
			&"idle":
				rot = clampf(_v.x * face_w() / 420.0, -0.35, 0.5)
			&"aim":
				var w := clampf(st / WINDUP, 0.0, 1.0)
				pose = 1
				rot = _nose() * smoothstep(0.0, 0.1, st)
				base = HANG.lerp(Vector2(0.0, -13.0), smoothstep(0.0, 0.12, st))
				act = Kit.stretch(-0.16 * smoothstep(0.1, 0.8, w))
				# drawn back like an arrow, and trembling
				dance = Vector2(-7.0 * smoothstep(0.05, 0.6, w) + sin(st * 80.0) * 1.3 * smoothstep(0.4, 1.0, w), 0.0).rotated(rot)
			&"dart":
				pose = 2
				rot = _nose()
				base = Vector2(0.0, -12.0)
				act = Vector2(1.12, 0.9)
			&"free":
				rot = -0.5 * Kit.spring(st, 5.0, 7.0)
	elif stagger_t > 0.0 and dying_t < 0.0:
		rot = Kit.recoil(self, 0.5) * -1.4
	var beat := int(Kit.t * 21.0 + Kit.phase * 3.0)
	if stun_t > 0.0 and not preview:
		beat = 0
	var root := Vector2(-4.5, -9.0) if pose == 0 else Vector2(-4.0, -7.5)
	var lift := 0.15 if pose == 0 else (0.0 if pose == 1 else -0.25)
	# the far wing, the body, the near wing
	_wing(base + dance + (root + Vector2(3.0, 0.0)).rotated(rot), rot + 0.75 + lift, beat + 1, 1.0)
	Kit.pic(self, A_BODY, pose, Kit.boil(2, 6.0), base + dance, act, 0.0, rot)
	_wing(Kit.on(root.x, root.y), rot + lift, beat, 1.0)
	Kit.eyes_on(self, 8.0, -9.2 if pose == 0 else -3.6, 7.6, 4.4, Kit.Eye.BALL)


## side -1: it grows to the right.
func _wing(at: Vector2, ang: float, beat: int, side: float) -> void:
	Kit.free = true                      # (its three drawings beat it by themselves)
	Kit.prop(self, A_WING, posmod(beat, 3), 0, at, Vector2(side, 0.0).rotated(ang), 1.0, side < 0.0)
	Kit.free = false


## Which way its nose points, turned in figure space.
func _nose() -> float:
	return atan2(_dir.y, maxf(absf(_dir.x), 0.02))
