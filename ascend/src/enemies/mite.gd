extends Enemy
## 막내 — "the youngest", what the 세쌍둥이 burst into: tiny, fast fodder (flinches on every hit, no poise).
## Never in a wave plan (EnemyDB min_stage 99): only splitter.gd spawns it, through launch().
## Gives no heal orbs (sets Enemy.no_orbs — see the spine patch; without the patch the flag is
## simply ignored).
##
## Loop: swarm round the hero → with an attack token: dart in → bite (BITE_WINDUP warning circle
## BITE_R on ITSELF) → hop back HOP_BACK px → short rest → repeat.
## Without a turn each takes its own place in a tight ring round him (Enemy.surround; from round 4 drawn
## toward his back) instead of all running the same way round.
## Thrown state (right after the split): flies in an arc for the given air time and cannot be hit
## until it lands.

const BITE_R := 26.0
const BITE_WINDUP := 0.45
const BITE_KNOCK := 20.0
const BITE_RANGE := 16.0         # darts until it is this close (well inside BITE_R)
const DART_FROM := 150.0         # asks for an attack token inside this distance
const DART_MAX := 0.8            # gives the token back if it cannot reach the hero in this time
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
var _wob: float = 0.0


func setup() -> void:
	radius = 10.0
	body_h = 18.0
	body_col = Pal.ENEMY
	_wob = float(seed_id % 628) / 100.0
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
				walk_to(world.player.position, dt)
				intent = &"close"
			elif surround(dt, SWARM_RING, 0.9, smart()) > 0.0:
				intent = &"flank"
		&"dart":
			var left := walk_to(world.player.position, dt)
			if left <= BITE_RANGE:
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
	_anim(dt)


## The bite circle, where the dart will have taken it.
func plan(c: Telegraph) -> bool:
	c.pos = world.player.position
	c.r = BITE_R
	c.dur = BITE_WINDUP + minf(dist_to_player() / maxf(move_speed(), 1.0), DART_MAX)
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
# The youngest of the triplets (tools/fx/foes/f_mite.py): late as ever, out of breath, one tooth. Two short legs go like mad under
# him, a drop of sweat flies off behind; when he bites, his whole mouth opens, red.

static var A_BODY := Brush.art(&"foes", &"mite")          # 0 running, 1 biting

## Per-frame squash & stretch for the moves.
func _anim(_dt: float) -> void:
	match state:
		&"thrown":
			squash = Vector2(0.8, 1.25)
		&"dart":
			squash = Vector2(1.25, 0.8)
		&"windup":
			# rears up while the circle fills
			var f := clampf(st / BITE_WINDUP, 0.0, 1.0)
			squash = Vector2(1.0 - 0.22 * f, 1.0 + 0.4 * f)
		&"hop":
			squash = Vector2(0.85, 1.2)


## A thrown mite touches down and becomes hittable.
func _fx_land() -> void:
	pop_squash(1.45, 0.6)
	G.fx.dust(position, 2, 70.0)


## The strike frame of the bite: a small snap on its own circle.
func _fx_bite(landed: bool) -> void:
	pop_squash(1.5, 0.6)
	G.fx.star(position + Vector2(0.0, -8.0), 30.0 if landed else 22.0, 5, Pal.DANGER, 0.1)
	G.fx.ring(position, 8.0, BITE_R, 0.12, Pal.DARK, 3.0, 1.0)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var biting := live and state == &"windup"
	var air := live and (state == &"thrown" or state == &"hop")
	var run := live and (state == &"idle" or state == &"dart") and stun_t <= 0.0
	var beat := G.t * (30.0 if state == &"dart" else 21.0) + _wob
	var bob := absf(sin(beat)) * 2.2 if run else 0.0
	var lean := Kit.recoil(self, 0.35)
	var rot := 0.0
	if live and state == &"dart":
		lean += 0.22                                   # nose down into the dash
	elif biting:
		lean -= 0.2 * clampf(st / BITE_WINDUP, 0.0, 1.0)   # rears back before the snap
	elif live and state == &"thrown":
		rot = st * 15.0                                # head over heels
	# legs: a blur of running, kicking in the air, planted for the bite
	var mid := Vector2(0.0, -12.0)
	for i in 2:
		var ph := beat + (PI if i == 1 else 0.0)
		var hip := Vector2(-4.0 + 8.5 * float(i), -8.0 - bob)
		var foot := Vector2(hip.x + sin(ph) * 7.0, -maxf(0.0, cos(ph)) * 4.0) if run or air else Vector2(hip.x * 1.5, 0.0)
		if rot != 0.0:
			hip = mid + (hip - mid).rotated(rot)
			foot = mid + (foot - mid).rotated(rot)
		Kit.leg(self, hip, foot, 3.0 if rot == 0.0 else 0.0, 1.0)
	var base := Vector2(0.0, -4.5 - bob)
	if rot != 0.0:
		base = mid + (base - mid).rotated(rot)
	Kit.pic(self, A_BODY, 1 if biting else 0, 0, base, Kit.breathe(0.05, 6.0), lean, rot, Pal.DANGER if biting else Kit.shade)
	if biting:
		Kit.eyes_on(self, 0.9, -19.0, 7.0, 3.4)
	else:
		Kit.eyes_on(self, 3.2, -14.8, 7.2, 3.6, Kit.Eye.WIDE)
	if run and not Kit.hurt:
		# a drop of sweat, left behind
		var u := fposmod(Kit.t * 1.9 + Kit.phase, 1.0)
		if u < 0.6:
			var p := Vector2(-17.0 - 14.0 * u, -24.0 - 8.0 * u + 26.0 * u * u)
			Ink.taper(self, p, p + Vector2(4.5, -2.0), 3.6, 1.0, Kit.line)
