extends Enemy
## 삐약이 — out of the egg of the hen (hen.gd), and the egg itself. Never placed by a wave.
## EGG (state "egg"): lies where it was laid for HATCH s, wobbles more and more, cracks, cracks again. It hurts nobody
## and takes one or two blows; broken in time nothing comes out of it. Struck and still whole it goes on where it was.
## CHICK: out it comes with the lid of its shell for a hat, runs at him, crouches (a small circle, PECK_R) → hops into
## it beak first → the hat is over its eyes, it staggers about (REST) → again.
## Beat it: break the eggs, or step out of the small circle and swat it while it sees nothing.

const HATCH := 3.0
const OUT := 0.4                 # from the last crack until it runs
const PECK_R := 25.0
const PECK_FROM := 74.0
const WINDUP := 0.5
const HOP := 0.17
const HOP_H := 20.0
const REST := 0.8
const COOLDOWN := 0.7            # x Tune.tempo
const RING := 66.0
const STRIDE := 14.0

var hen_no: int = 0              # whose egg it was
var rest_until: float = 0.0
var _shell: bool = false         # it is still in there
var _age: float = 0.0
var _tele: Telegraph = null
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO


func setup() -> void:
	radius = 14.0
	body_h = 34.0
	no_orbs = true


## Called by the hen right after spawn_enemy(): no spawning, it lies there.
func lie(no: int) -> void:
	hen_no = no
	_shell = true
	_age = 0.0
	spawn_delay = 0.0
	targetable = true
	set_state(&"egg")
	pop_squash(1.3, 0.7)


func keep() -> Dictionary:
	return {"egg": _shell, "age": _age, "no": hen_no}


func take_back(d: Dictionary) -> void:
	hen_no = int(d.get("no", 0))
	_shell = bool(d.get("egg", false))
	_age = float(d.get("age", 0.0))
	if _shell:
		set_state(&"egg")


func think(dt: float) -> void:
	if _shell:
		if state != &"egg":
			set_state(&"egg")
		rest_until = G.t + 0.2
		_age += dt
		if _age >= HATCH:
			_hatch()
		return
	match state:
		&"idle":
			var d := dist_to_player()
			if d <= PECK_FROM and G.t >= rest_until:
				_to = Mx.clamp_to_rect(world.player.position, Cfg.ARENA, Cfg.ARENA_PAD)
				if want_token():
					_tele = warn_circle(_to, PECK_R, WINDUP, dmg, {"then": _pecked, "knock": 16.0})
					face_player()
					set_state(&"crouch")
					return
			if d > RING + 26.0:
				walk_to(world.player.position, dt)
				intent = &"close"
			elif surround(dt, RING, 0.75, smart()) > 0.0:
				intent = &"flank"
			elif feint_step(dt):
				intent = &"feint"
		&"crouch":
			if _tele == null or _tele.cancelled:
				_stand_down()
			elif _tele.dur - _tele.t <= HOP:
				_from = position
				# beak in the middle of the circle, not its feet
				_to -= Vector2(10.0 * facing, 0.0)
				Sfx.play(&"enemy_leap", 0.22, 1.9)
				set_state(&"hop")
		&"hop":
			if _tele != null and _tele.cancelled:
				_stand_down()
				return
			var u := clampf(st / HOP, 0.0, 1.0)
			position = _from.lerp(_to, u)
			z = sin(u * PI) * HOP_H
			vz = 0.0
			if u >= 1.0 and _tele == null:
				z = 0.0
				rest_until = G.t + REST
				set_state(&"rest")
		&"rest":
			go(Vector2(cos(st * 9.0) * facing, sin(st * 9.0) * 0.6) * 30.0, dt)
			if st >= REST:
				rest_until = G.t + tempo(COOLDOWN) + float(seed_id % 7) * 0.08
				set_state(&"idle")
		&"egg":
			set_state(&"idle")
		&"hatch":
			if st >= OUT:
				no_token_until = maxf(no_token_until, G.t + 0.4)
				set_state(&"idle")


func _hatch() -> void:
	_shell = false
	pop_squash(0.7, 1.4)
	face_player()
	G.fx.shards(position + Vector2(0.0, -14.0), 6, Pal.LIGHT, 190.0, 7.0)
	Sfx.play(&"shield_break", 0.22, 1.8)
	set_state(&"hatch")


func _pecked(_landed: bool) -> void:
	_tele = null
	release_token()
	Sfx.play(&"hit_light", 0.2, 1.7)
	G.fx.dust(_to, 2, 60.0)


func plan(c: Telegraph) -> bool:
	c.pos = _to
	c.r = PECK_R
	c.dur = WINDUP * windup_mul()
	return true


func _stand_down() -> void:
	_tele = null
	release_token()
	set_state(&"idle")


func on_flinch() -> void:
	_tele = null
	if _shell:
		set_state(&"egg")


func stun(sec: float) -> void:
	super.stun(sec)
	on_flinch()


func on_death(_h: Hit) -> void:
	if _shell:
		G.fx.shards(position + Vector2(0.0, -14.0), 7, Pal.LIGHT, 220.0, 7.0)
		Sfx.play(&"shield_break", 0.25, 1.5)


# ======== LOOK ========
#   egg      lies still, rocks, rocks harder; one crack, then a hole with an eye in it
#   hatch    springs up out of it, wings of shell to both sides
#   idle     runs on two sticks, all of it leaning forward
#   crouch   down, wide, and up on its toes
#   rest     the hat over its eyes, reeling

static var A_BODY := Brush.art(&"foes", &"chick")
static var A_EGG := Brush.art(&"foes", &"chick_egg")


func draw_body() -> void:
	Kit.begin(self)
	if _shell and not preview:
		_draw_egg()
		return
	Kit.walk(self, 2, 8.0, 8.0, STRIDE, 4.0, 4.0, -0.5)
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var act := Kit.breathe(0.05, 6.0)
	var rot := 0.0
	var base := Vector2(0.0, -2.0)
	var mood := Kit.AUTO
	if acting:
		match state:
			&"idle":
				var g := Kit.gait(2.5, 0.12)
				rot = 0.14 * mo.gait + g.y
				base.y -= g.x
			&"crouch":
				var u := clampf(st / WINDUP, 0.0, 1.0)
				act = Kit.crouch(u / 0.5, 0.26)
				rot = -0.25 * smoothstep(0.0, 0.5, u)
				base.x += sin(st * 75.0) * 1.1 * smoothstep(0.4, 1.0, u)
				mood = Kit.ANGRY
			&"hop":
				act = Kit.stretch(0.2)
				rot = lerpf(0.1, 0.85, clampf(st / HOP, 0.0, 1.0))
			&"rest":
				act = Kit.stretch(0.12 * Kit.spring(st, 5.0, 6.0) - 0.04)
				rot = 0.8 * maxf(0.0, 1.0 - st / 0.16) + 0.22 * sin(st * 13.0)
				mood = Kit.SHUT
			&"hatch":
				act = Kit.stretch(0.3 * Kit.spring(st, 4.0, 6.0))
				base.y -= 14.0 * sin(clampf(st / 0.28, 0.0, 1.0) * PI)
	elif not preview:
		rot = -Kit.recoil(self, 0.4)
	Kit.pic(self, A_BODY, 0, Kit.boil(2, 6.0), base, act, 0.0, rot)
	Kit.eyes_on(self, 5.0, -17.0, 0.0, 4.2, Kit.Eye.BALL, mood)


func _draw_egg() -> void:
	var u := clampf(_age / HATCH, 0.0, 1.0)
	# it rocks in bursts, each stronger and closer to the next
	var beat := sin(_age * 21.0) * maxf(0.0, sin(_age * lerpf(2.6, 7.0, u)))
	var rot := beat * lerpf(0.05, 0.3, u * u)
	var frame := 0 if u < 0.5 else (1 if u < 0.8 else 2)
	if stun_t > 0.0 or dying_t >= 0.0:
		rot = 0.0
	Kit.pic(self, A_EGG, frame, 0, Vector2(rot * 16.0, 0.0), Kit.stretch(0.1 * absf(beat) * u), 0.0, rot)
	if frame == 2:
		Kit.eyes_on(self, 1.0, -20.0, 0.0, 3.4, Kit.Eye.BALL, Kit.CALM)
