extends Enemy
## 빠꾸도치 (porcupine) — a porcupine that attacks backwards, like a lorry in a lane: it beeps, and it looks over its shoulder.
##
## Loop: trots about, some way off the hero, its quills combed flat
##   BRISTLE 0.7 s: it turns its back on him; the quills stand up and go red, a circle round it fills. When it is full they are stiff (and
##           whoever still stands there has them in him),
##   AIM     0.45 s, and LURK more when he is not going to come within SPAN: with small steps it turns its rump to where the hero will be;
##           beep, and beep again when it does not turn any more: LOCK seconds before it goes, LOCK_NEAR if he stands right behind it,
##   BACK    0.62 s: straight back, 235 px/s, no steering. AIM and BACK BURSTS times in a row. As long as the quills stand, whoever touches
##           them is hurt, once every World.THORN_GAP seconds,
##   FLAT    1.3 s: the quills fall, it lies on its belly with its tongue out. The moment to hit it.
## Before all that it trots to where he has to come by. So it does not follow him like the drum does: it cuts straight across his way, stops, and does it again from there.
##
## Tests: src/test/snag_check.gd (what touching costs), motion_check, resume_check.

const RING := 175.0
const START_R := 330.0           # from further off it does not begin
const BRISTLE := 0.7
const AIM := 0.45
const LOCK := 0.12               # s before it goes: from then on it does not turn any more
const LOCK_NEAR := 0.55          # ... when he is so near that he could not get out of its way in that time
const BACK := 0.62
const PACE := 235.0              # px/s (never as fast as the hero)
const BURSTS := 3
const FLAT := 1.3
const COOLDOWN := 2.4            # x Tune.tempo
const QUILL_R := 32.0            # what pricks: a circle round its rump
const WARN_R := 42.0             # ... and the circle in which it is seen coming
const SPAN := 150.0              # px: so far a burst reaches, quills and all
const LURK := 0.8                # s it goes on turning after the aim when he will not be within SPAN, before it goes all the same
const WAIT_MAX := 0.5            # s it goes on aiming when he could not get away even then, before it lets this burst go

var _cd_until: float = 0.0
var _dir: Vector2 = Vector2.LEFT     # where its rump points
var _n: int = 0                      # bursts done
var _lock: float = -1.0              # when (of this aim) it stopped turning (-1: it turns)
var _hold: float = LOCK              # and how long it stands like that


func setup() -> void:
	radius = 25.0
	body_h = 64.0
	poise = true
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.4 + float(seed_id % 9) * 0.14


func thorny() -> bool:
	return state in [&"bristle", &"aim", &"back"]


func tick(dt: float) -> void:
	super.tick(dt)
	_heat()


## The quills are up as long as it aims and runs.
func _heat() -> void:
	thorn_v = Vector2.ZERO
	if not dead and (state == &"aim" or state == &"back"):
		thorn_r = QUILL_R * draw_scale
		thorn_at = Vector2(_dir.x * float(facing), _dir.y) * 8.0
		if state == &"back":
			thorn_v = _dir * _pace()
		elif _lock >= 0.0:
			thorn_v = _dir * PACE              # (it is going to: nobody else shuts him in now)
	else:
		thorn_r = 0.0
		thorn_at = Vector2.ZERO


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			if G.t >= _cd_until and dist_to_player() < START_R and world.room_for_thorn() and want_token():
				_dir = to_player().normalized() if dist_to_player() > 2.0 else Vector2(facing, 0.0)
				face_to(-_dir.x * 100.0)
				_n = 0
				_warn()
				set_state(&"bristle")
				Sfx.play(&"sheathe", 0.55, 1.5)
				return
			if G.t >= _cd_until - 0.8 and on_the_run():
				intent = &"close"                      # (who runs is waited for where he comes by)
				walk_to(way_in(SPAN * 0.6), dt)
			else:
				intent = &"flank" if surround(dt, RING + float(seed_id % 4) * 8.0, 0.9) > 0.0 else &"wait"
		&"aim":
			if _lock < 0.0:
				var v := world.hero_met(position, maxf(AIM - st, LOCK), PACE) - position
				if v.length() > 4.0:
					_dir = Mx.dir(rotate_toward(_dir.angle(), v.angle(), 11.0 * dt))
				face_to(-_dir.x * 100.0)
				if st >= AIM - LOCK and (v.length() < SPAN or st >= AIM - LOCK + LURK):
					if _room(LOCK) or _room(LOCK_NEAR):
						_lock = st
						Sfx.play(&"bomber_beep", 0.4, 0.8)
					elif st >= AIM - LOCK + LURK + WAIT_MAX:
						_next()
			elif st >= _lock + _hold:
				_go()
		&"back":
			var before := position
			go(_dir * _pace(), dt)
			if st >= BACK or st > 0.2 and before.distance_to(position) < 0.4:        # (or it stands against the wall)
				_next()
		&"flat":
			if st >= FLAT:
				set_state(&"idle")


## Could he walk out of its way if it went `hold` seconds from now? (Asked as if it ran already, from so much further back.)
func _room(hold: float) -> bool:
	var at := thorn_at
	_hold = hold
	thorn_v = _dir * PACE
	thorn_at -= Vector2(_dir.x * float(facing), _dir.y) * (PACE * hold / draw_scale)
	var ok := world.fair_at(world.player.position)
	thorn_at = at
	thorn_v = Vector2.ZERO
	return ok


func _pace() -> float:
	return PACE * smoothstep(0.0, 0.12, st) * (1.0 - 0.8 * smoothstep(BACK - 0.14, BACK, st))


func plan(c: Telegraph) -> bool:
	c.pos = position
	c.r = WARN_R * draw_scale
	c.dur = BRISTLE * windup_mul()
	return true


func _warn() -> void:
	warn_circle(position, WARN_R * draw_scale, BRISTLE, dmg, {"knock": World.THORN_KNOCK, "then": _stiff})


## The quills stand: they stay red until it lies down.
func _stiff(_landed: bool) -> void:
	release_token()
	armor_until = maxf(armor_until, G.t + (AIM + LURK + LOCK_NEAR + BACK) * float(BURSTS) + WAIT_MAX)
	_aim()


func _aim() -> void:
	set_state(&"aim")
	_lock = -1.0
	Sfx.play(&"bomber_beep", 0.4, 0.8)


func _go() -> void:
	set_state(&"back")
	pop_squash(1.14, 0.88)
	Sfx.play(&"dash", 0.35, 0.7)
	G.fx.foe_dust(position - _dir * 22.0, 3, 90.0, -_dir)


func _next() -> void:
	_n += 1
	if _n < BURSTS and not world.player.dead:
		_aim()
		return
	armor_until = minf(armor_until, G.t)
	_cd_until = G.t + FLAT + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
	set_state(&"flat")
	pop_squash(1.2, 0.8)
	Sfx.play(&"sheathe", 0.35, 0.7)


func on_break(was: StringName) -> void:
	if was in [&"bristle", &"aim", &"back"]:
		_cd_until = maxf(_cd_until, again_at(COOLDOWN))


func on_touched() -> void:
	pop_squash(1.1, 0.92)
	G.fx.ink_burst(thorn_spot() + Vector2(0.0, -24.0), 5, Pal.DANGER, 200.0, 5.0, 0.25)


# ======== LOOK ========
# Two drawings: the body, and behind it the quills, which are three drawings of their own (flat, half up, standing) and the only thing on
# it that goes red. Four short legs that trip along under it.
#   idle     nose first; the quills rattle a little with every step
#   bristle  it turns its back, shakes from the tail upwards, and up they go: too far, and back
#   aim      it looks over its shoulder and shuffles round, leaning to where it will go
#   back     the rump goes first and low, the nose comes after
#   flat     down on the belly, legs away, the quills drop, and it pants

static var A_BODY := Brush.art(&"foes", &"porcupine")
static var A_QUILLS := Brush.art(&"foes", &"porcupine_quills")
const LEG := 8.0
const HEAD_AT: PackedVector2Array = [Vector2(18.5, -27.0), Vector2(-5.0, -36.6), Vector2(19.0, -15.6)]      # its eyes, in the three drawings

var _wag := Man.Lag.new(5.2, 0.2)       # the quills are late when the body goes, and go on when it stops


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var act := state if live else &"idle"
	var up := 0                  # which drawing of the quills
	var pose := 0
	var heat := 0.0
	var hold := 0.0              # how far it leans the way its rump points
	var rot := 0.0
	var base := Vector2.ZERO
	var sq2 := Kit.breathe(0.02, 2.8)
	var full := 1.0              # how big the quills are (they spring up)
	var shake := 0.0
	match act:
		&"bristle":
			var u := clampf(st / wind_of(BRISTLE), 0.0, 1.0)
			pose = 1 if u > 0.12 else 0
			up = 0 if u < 0.22 else (1 if u < 0.45 else 2)
			full = 0.86 + 0.14 * (1.0 + 0.5 * Kit.spring(st - 0.45 * wind_of(BRISTLE), 5.0, 9.0)) if up == 2 else 1.0
			heat = smoothstep(0.15, 0.7, u)
			shake = 1.0 - 0.6 * u
			sq2 = Kit.stretch(0.08 * smoothstep(0.2, 0.6, u))
		&"aim":
			var u := clampf(st / AIM, 0.0, 1.0)
			pose = 1
			up = 2
			heat = 1.0
			hold = -0.12 * smoothstep(0.4, 1.0, u)             # (it leans away from where it goes: it takes a run)
			sq2 = Kit.crouch(smoothstep(0.55, 1.0, u), 0.12)
			shake = 0.25 if _lock < 0.0 else 0.6
		&"back":
			pose = 1
			up = 2
			heat = 1.0
			hold = 0.2
			sq2 = Kit.stretch(-0.06)
			base.y -= 1.5 * absf(sin(st * 26.0))
		&"flat":
			var pant := sin(st * 13.0)
			pose = 2
			up = 1 if st < 0.08 else 0
			heat = 1.0 - smoothstep(0.0, 0.2, st)
			sq2 = Vector2(1.0 + 0.02 * pant, 1.0 - 0.06 * pant)
	if act != &"flat":
		Kit.walk(self, 4, LEG, 34.0, 11.0, 4.0, 4.0, 1.0)
		var g := Kit.gait(2.0, 0.035)
		base.y -= g.x
		rot = g.y
	var lean := Kit.recoil(self, 0.3) - hold
	if live and stun_t > 0.0:
		rot += 0.08 * sin(G.t * 6.0)
	var dt := 0.0 if Kit.mo == null else Kit.mo._dt
	var vx := 0.0 if Kit.mo == null else Kit.mo.vel.x * Kit.side
	var wag := _wag.to(-vx * 0.0012, dt) + 0.05 * shake * sin((G.rt if preview else G.t) * 66.0)
	var turn := rot + wag
	# the quills turn about the middle of the back, not about its feet
	var root := Vector2(-6.0, -22.0)
	Kit.pic(self, A_QUILLS, up, Kit.boil(2, 3.0), base + root - root.rotated(turn) + root.rotated(turn) * (1.0 - full), sq2 * full, lean, turn, Kit.shade.lerp(Pal.DANGER, heat))
	Kit.pic(self, A_BODY, pose, Kit.boil(2, 3.0), base, sq2, lean, rot)
	var at := HEAD_AT[pose]
	Kit.eyes_on(self, at.x, at.y, 6.6 if pose == 1 else 0.0, 3.0, Kit.Eye.BALL, Kit.SHUT if pose == 2 and sin(st * 13.0) > -0.2 else Kit.AUTO)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_dir", &"_n", &"_lock", &"_hold"]
const KEPT_T: Array[StringName] = [&"_cd_until", &"armor_until"]            # (moments)


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T)
	_heat()
