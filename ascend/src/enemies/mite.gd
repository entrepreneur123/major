extends Enemy
## 막내 — "the youngest", what the 세쌍둥이 burst into: tiny, fast fodder (flinches on every hit, no poise).
## Never in a wave plan (EnemyDB min_stage 99): only splitter.gd spawns it, through launch().
## Gives no heal orbs (sets Enemy.no_orbs — see the spine patch; without the patch the flag is
## simply ignored).
##
## Loop: swarm round the hero → with an attack token: dart in → bite (BITE_WINDUP warning circle
## BITE_R on ITSELF) → hop back HOP_BACK px → short rest → repeat.
## It darts to where it can head him off (Enemy.way_in) and bites in time for him to run into it (Enemy.mark).
## Without a turn each takes its own place in a tight ring round him (Enemy.surround; from round 4 drawn
## toward his back) instead of all running the same way round.
## Thrown state (right after the split): flies in an arc for the given air time and cannot be hit
## until it lands.

const BITE_R := 26.0
const BITE_WINDUP := 0.45
const BITE_KNOCK := 20.0
const BITE_RANGE := 16.0         # darts until it is this close (well inside BITE_R)
const DART_FROM := 150.0         # asks for an attack token inside this distance
const DART_MAX := 1.3            # gives the token back if it cannot reach the hero in this time
const HOP_BACK := 60.0
const HOP_TIME := 0.24
const HOP_H := 18.0
const REST := 0.45
const SWARM_RING := 70.0
const THROW_H := 46.0

var _tele: Telegraph = null
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _air: float = 0.35


func setup() -> void:
	radius = 10.0
	body_h = 18.0
	body_col = Pal.ENEMY
	set(&"no_orbs", true)


## Called by the splitter right after spawn_enemy(): skip the spawn puddle and fly from `from` to
## `to` in `air_time` seconds, untargetable until the landing.
func launch(from: Vector2, to: Vector2, air_time: float) -> void:
	_from = from
	_to = to
	_air = maxf(air_time, 0.05)
	position = from
	spawn_delay = 0.0
	targetable = false
	set_state(&"thrown")


func think(dt: float) -> void:
	match state:
		&"thrown":
			var u := clampf(st / _air, 0.0, 1.0)
			position = _from.lerp(_to, u)
			z = sin(u * PI) * THROW_H + 0.6
			vz = 0.0
			if u >= 1.0:
				_land()
		&"idle":
			var d := dist_to_player()
			if d <= DART_FROM and want_token():
				set_state(&"dart")
			elif d > SWARM_RING + 24.0:
				walk_to(way_in(BITE_R), dt)
				intent = &"close"
			elif surround(dt, SWARM_RING, 0.9, smart()) > 0.0:
				intent = &"flank"
		&"dart":
			walk_to(way_in(BITE_RANGE * 0.5), dt)
			if position.distance_to(mark(wind_of(BITE_WINDUP))) <= BITE_RANGE:
				_tele = warn_circle(position, BITE_R, BITE_WINDUP, dmg, {"follow": self, "then": _bit, "knock": BITE_KNOCK})
				set_state(&"windup")
			elif st >= DART_MAX:
				# the hero outran it: hand the token back and try again later
				release_token()
				no_token_until = G.t + 0.5
				set_state(&"idle")
		&"windup":
			if _tele == null or _tele.cancelled:
				_tele = null
				release_token()
				set_state(&"idle")
			else:
				face_player()
		&"hop":
			var u2 := clampf(st / HOP_TIME, 0.0, 1.0)
			position = _from.lerp(_to, Mx.ease(Mx.E.OUT_QUAD, u2))
			z = sin(u2 * PI) * HOP_H
			vz = 0.0
			if u2 >= 1.0:
				z = 0.0
				set_state(&"rest")
		&"rest":
			if st >= REST:
				set_state(&"idle")


## The bite circle, where the dart will have taken it.
func plan(c: Telegraph) -> bool:
	c.dur = wind_of(BITE_WINDUP) + minf(dist_to_player() / maxf(move_speed(), 1.0), DART_MAX)
	c.pos = mark(c.dur)
	c.r = BITE_R
	return true


func _land() -> void:
	z = 0.0
	vz = 0.0
	position = _to
	targetable = true
	no_token_until = G.t + 0.5
	set_state(&"idle")
	_fx_land()


## The bite circle fired (hit or miss): spring back out of reach.
func _bit(landed: bool) -> void:
	_tele = null
	release_token()
	var away := position - world.player.position
	if away.length() < 1.0:
		away = Vector2(-facing, 0.0)
	_from = position
	_to = Mx.clamp_to_rect(position + away.normalized() * HOP_BACK, Cfg.ARENA, Cfg.ARENA_PAD)
	set_state(&"hop")
	Sfx.play(&"enemy_swing", 0.35, 1.9)
	_fx_bite(landed)


func on_flinch() -> void:
	_tele = null
	z = 0.0
	vz = 0.0


func stun(sec: float) -> void:
	if state == &"thrown" and sec > 0.0:
		_to = position              # a stun must never leave it hanging in the air, untargetable:
		_land()                     # it drops where it is
	super.stun(sec)
	if state != &"windup":
		_tele = null


# ======== LOOK ========
# Everything below is presentation. Figure space: origin at the feet, +x = facing, y down.
# The youngest of the triplets (tools/fx/foes/f_mite.py): late as ever, out of breath, one tooth. He runs on two legs that are too short
# for it, the one curl on his head flying after him (_follow), and now and then he falls over his own feet and catches himself.
#   ring      he cannot wait: up and down on the spot, then he has no breath left for it
#   dart      nose down, curl flat, as fast as his legs go
#   windup    all brakes; his head goes back and his mouth open, red, further and further, up on his toes
#   bite      the whole of him snaps forward into it - and his own snap throws him over backwards
#   rest      his tongue out, he pants, quick and then slower
#   thrown    head over heels, but he comes down on his feet

static var A_BODY := Brush.art(&"foes", &"mite")          # 0 running, 1 about to bite, 2 has bitten, 3 out of breath
static var A_CURL := Brush.art(&"foes", &"mite_curl")
static var TOP := PackedVector2Array([Vector2(-2.7, -21.4), Vector2(-3.4, -24.0), Vector2(-2.4, -18.6), Vector2(-2.7, -20.8)])      # per drawing: where his curl grows ...
static var EYES := PackedVector2Array([Vector2(3.2, -14.8), Vector2(0.9, -19.0), Vector2(2.4, -14.4), Vector2(2.4, -15.2)])         # ... and his eyes are
const SNAP := 0.06               # seconds his teeth stay where he bit, before he is seen to fly off

var _seen: float = -1.0
var _c: float = 0.0              # his curl: radians it is blown back ...
var _cv: float = 0.0
var _by: float = 0.0             # ... and how high his body was at the last drawing: every step throws it


## A thrown mite touches down and becomes hittable.
func _fx_land() -> void:
	pop_squash(1.45, 0.6)
	G.fx.foe_dust(position, 2, 70.0)


## The strike frame of the bite: a small snap on its own circle.
func _fx_bite(landed: bool) -> void:
	pop_squash(1.24, 0.84)
	G.fx.star(position + Vector2(0.0, -8.0), 30.0 if landed else 22.0, 5, Pal.DANGER, 0.1)
	G.fx.ring(position, 8.0, BITE_R, 0.12, Pal.ENEMY, 3.0, 1.0)


## The curl goes after his head: `back` = where the wind lays it, `y` = how high his body is.
func _follow(dt: float, back: float, y: float) -> void:
	if dt <= 0.0:
		return
	_cv = clampf(_cv + (y - _by) * 1.1, -16.0, 16.0)
	_by = y
	var h := dt * 0.5
	for i in 2:
		_cv += ((back - _c) * 330.0 - _cv * 9.0) * h
		_c = clampf(_c + _cv * h, -1.1, 1.7)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var dt := clampf(G.t - _seen, 0.0, 0.05)
	if G.t - _seen > 0.3 or G.t < _seen:
		dt = 0.0
		_c = 0.0
		_cv = 0.0
	_seen = G.t
	var pose := 0
	var act := Kit.breathe(0.05, 6.0)
	var lean := Kit.recoil(self, 0.5)
	var rot := 0.0
	var base := Vector2(0.0, -4.5)
	var wind := clampf(mo.vel.x * float(facing) * 0.0036, -0.7, 0.75) if live else 0.0
	var eye := Kit.AUTO
	var size := 3.6
	var legs := 0                         # 0 on the floor, 1 in the air: they hang from him, wherever he is turned
	var kick := 0.0
	var run := live and stun_t <= 0.0 and stagger_t <= 0.0 and (state == &"idle" or state == &"dart")
	var go := mo.gait if run else 0.0
	if live and stun_t > 0.0:
		# sat down where he was, tongue out, his head going round
		pose = 3
		var a := Kit.t * 5.0 + Kit.phase * 6.0
		act = Kit.crouch(1.0, 0.14)
		base = Vector2(1.6 * sin(a), -2.4)
		lean += 0.16 * sin(a)
		rot = 0.09 * cos(a)
		wind = 0.5 * cos(a)
	elif live and stagger_t <= 0.0:
		match state:
			&"thrown":
				# once round, twice if it is far: fast off the hand, slower toward the floor, where his feet are down again
				var u := clampf(st / _air, 0.0, 1.0)
				var way := 1.0 if (_to.x - _from.x) * float(facing) >= 0.0 else -1.0
				rot = way * TAU * (1.0 if _air < 0.3 else 2.0) * (1.0 - pow(1.0 - u, 1.55))
				act = Kit.stretch(0.16 * (1.0 - u))
				legs = 1
				kick = sin(st * 34.0)
				wind = 0.9 * way
			&"dart":
				rot = 0.24 * smoothstep(0.0, 0.08, st)
				act = Kit.stretch(-0.1)
				eye = Kit.ANGRY
				wind += 0.35
			&"windup":
				var f := clampf(st / wind_of(BITE_WINDUP), 0.0, 1.0)
				var stop := Kit.spring(f, 1.6, 9.0) * smoothstep(0.0, 0.08, f)          # he runs up against his own feet ...
				var up := Mx.ease(Mx.E.OUT_BACK, (f - 0.12) / 0.5)                      # ... goes back, and opens ...
				var full := smoothstep(0.55, 1.0, f)                                    # ... and opens
				pose = 1 if f > 0.14 else 0
				act = Kit.stretch(-0.14 * stop + 0.12 * up + 0.12 * full)
				rot = 0.2 * stop - 0.2 * up - 0.12 * full
				base += Vector2(-3.0 * up - 2.0 * full + sin(st * 90.0) * 0.8 * full, -2.6 * up - 1.6 * full)
				wind = 0.4 * up
				size = 3.4
			&"hop":
				var u := clampf(st / HOP_TIME, 0.0, 1.0)
				pose = 2 if st < 0.13 else 0
				legs = 1
				if st < SNAP:
					# (the logic has him on his way already: his teeth are still in it)
					base += Vector2((_from.x - position.x) * float(facing), _from.y - position.y + z) / draw_scale + Vector2(7.0, 0.5)
					rot = 0.2
					act = Kit.stretch(-0.14)
					eye = Kit.SHUT
					legs = 0
				else:
					rot = -0.62 * sin(clampf((u - 0.2) / 0.8, 0.0, 1.0) * PI)
					act = Kit.stretch(0.1 * (1.0 - u))
					kick = sin(st * 40.0) * 0.7 + 0.5
					wind = -0.7
			&"rest":
				pose = 3
				var tired := smoothstep(0.0, REST, st)
				var breath := sin(st * lerpf(34.0, 25.0, tired))
				act = Kit.stretch(-0.04 + 0.085 * breath)
				rot = 0.07 + 0.05 * breath
				lean += 0.06
				if st > 0.08 and st < 0.26:
					eye = Kit.SHUT
			_:
				var clock := Kit.t + Kit.phase * 13.0
				if go > 0.6:
					# over his own feet, and up again
					var c := fposmod(clock, 4.6 + Kit.phase * 0.6)
					if c < 0.42:
						var trip := sin(c / 0.42 * PI)
						rot = 0.62 * trip * (1.0 if c < 0.21 else trip)
						base += Vector2(4.0 * trip, 2.6 * trip)
						act = Kit.stretch(-0.12 * trip)
				else:
					# on his place: he hops up and down, and then he has to breathe
					var c := fposmod(clock, 1.9)
					if c < 0.75:
						var j := absf(sin(c / 0.75 * PI * 3.0))
						base.y -= 5.0 * j
						act = Kit.stretch(0.16 * j - 0.1)
					else:
						pose = 3
						var breath := sin((c - 0.75) * 23.0)
						act = Kit.stretch(-0.03 + 0.06 * breath)
						rot = 0.05 * breath
	elif live:
		# struck: bowled over, nearly
		rot = 0.5 * hurt_dir.x * float(facing) * clampf(stagger_t / 0.18, 0.0, 1.0)
	# his legs: on the floor, as fast as it takes; in the air they thrash
	if legs == 0:
		var hip := 8.5 if base.y < -5.5 else 8.0
		Kit.walk(self, 2, hip, 9.0, 24.0 - 8.0 * absf(mo.dir.y) if live else 24.0, 5.0, 3.0, 1.0)
	else:
		var mid := base + Vector2(0.0, -8.0)
		for i in 2:
			var sd := -1.0 if i == 0 else 1.0
			var hip := mid + Vector2(4.2 * sd, 5.0).rotated(rot)
			var foot := mid + Vector2(5.4 * sd + 5.0 * kick * sd, 13.5 - 2.5 * maxf(0.0, kick * sd)).rotated(rot)
			Kit.leg(self, hip, foot, 0.0, 1.0)
	if live and legs == 0:
		var s := Kit.gait(3.4, 0.13)
		base.y -= s.x
		rot += s.y * (0.5 + 0.5 * go)
	# (he is turned about his middle, not about his feet)
	if rot != 0.0:
		var up := Vector2(0.0, -9.0)
		base += up - up.rotated(rot)
	# (a ball does not get thin when it turns round: it blinks, and looks the other way)
	var fw := absf(face_w())
	if live and fw < 0.99:
		act.x *= maxf(0.72 / fw, 1.0)
		if fw < 0.6 and eye == Kit.AUTO and not Kit.hurt:
			eye = Kit.SHUT
		Kit.free = true
	Kit.pic(self, A_BODY, pose, 0, base, act, lean, rot, Pal.DANGER if pose == 1 else Kit.shade)
	Kit.free = false
	_follow(dt, wind, base.y)
	# the curl
	var r := TOP[pose]
	var at := Kit.on(r.x, r.y)
	var turn := rot - _c
	Kit.free = true                      # (it has a spring of its own)
	Kit.prop(self, A_CURL, 0, 0, at, Vector2.from_angle(turn - _cv * 0.02))
	Kit.free = false
	Kit.eyes_on(self, EYES[pose].x, EYES[pose].y, 7.2, size, Kit.Eye.BALL, eye)
	if go > 0.5 and not Kit.hurt:
		# a drop of sweat, left behind
		var u := fposmod(Kit.t * 1.9 + Kit.phase, 1.0)
		if u < 0.6:
			var p := Vector2(-17.0 - 14.0 * u, -24.0 - 8.0 * u + 26.0 * u * u)
			Ink.taper(self, p, p + Vector2(4.5, -2.0), 3.6, 1.0, Kit.line)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_air"]
const KEPT_T: Array[StringName] = []          # moments
const KEPT_P: Array[StringName] = [&"_from", &"_to"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
