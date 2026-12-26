extends Enemy
## 분열 조각 — what a 분열체 bursts into: tiny, fast fodder (flinches on every hit, no poise).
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
# Line art from the Kit: a small bean with a cowlick and one eye; two red fangs come out for the bite.

## The outline: the big one's shape in small, with a tuft left standing at the back of its head.
static var BODY: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(0.94, -0.34), Vector2(0.92, -0.08), Vector2(0.5, 0.0), Vector2(-0.56, 0.0), Vector2(-0.98, -0.12),
	Vector2(-0.9, -0.46), Vector2(-0.66, -0.74), Vector2(-0.46, -1.0), Vector2(-0.18, -0.82), Vector2(0.32, -0.86),
	Vector2(0.78, -0.64),
]), 20)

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
	var bob := absf(sin(G.t * 9.0 + _wob)) * 2.0 if live and (state == &"idle" or state == &"dart") else 0.0
	var lean := Kit.recoil(self, 0.35)
	if live and state == &"dart":
		lean += 0.22                                   # nose down into the dash
	elif biting:
		lean -= 0.2 * clampf(st / BITE_WINDUP, 0.0, 1.0)   # rears back before the snap
	# a small bean with one eye: reads as "a piece of the big one"
	Kit.blob(self, BODY, Vector2(0.0, -bob), 14.5, 21.0, Kit.breathe(0.05, 6.0), lean)
	Kit.eye_px(self, Kit.at(0.2, -0.46), 2.5)
	if not biting or Kit.solid:
		return
	# the fangs are the dangerous bit: they come out red while it winds up the bite
	var out := clampf(st / 0.08, 0.0, 1.0)
	var root := Kit.at(0.86, -0.36)
	Ink.taper(self, root, root + Vector2(4.0, 8.0) * out, 4.5, 0.8, Pal.DANGER)
	Ink.taper(self, root + Vector2(-5.0, 3.0), root + Vector2(-2.0, 10.0 * out + 1.0), 4.5, 0.8, Pal.DANGER)
