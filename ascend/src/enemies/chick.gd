extends Enemy
## 삐약이 — out of the egg of the hen (hen.gd), and the egg itself. Never placed by a wave.
## EGG (state "egg"): lies where it was laid for HATCH s, wobbles more and more, cracks, cracks again. It hurts nobody
## and takes one or two blows; broken in time nothing comes out of it. Struck and still whole it goes on where it was.
## CHICK: out it comes with the lid of its shell for a hat, runs at him, crouches (a small circle, PECK_R, where he is or where he is
## running to: Enemy.mark) → hops into it beak first → the hat is over its eyes, it staggers about (REST) → again.
## Beat it: break the eggs, or step out of the small circle and swat it while it sees nothing.

const HATCH := 3.0
const OUT := 0.4                 # from the last crack until it runs
const PECK_R := 25.0
const PECK_FROM := 84.0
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
			_to = Mx.clamp_to_rect(mark(wind_of(WINDUP)), Cfg.ARENA, Cfg.ARENA_PAD)
			if position.distance_to(_to) <= PECK_FROM and G.t >= rest_until:
				if want_token():
					_tele = warn_circle(_to, PECK_R, WINDUP, dmg, {"then": _pecked, "knock": 16.0})
					face_to(_to.x - position.x)
					set_state(&"crouch")
					return
			if d > RING + 26.0:
				walk_to(way_in(PECK_FROM * 0.6), dt)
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
				rest_until = G.t + REST + tempo(COOLDOWN) + float(seed_id % 7) * 0.08      # (now: a blow may end the rest early)
				set_state(&"rest")
		&"rest":
			go(Vector2(cos(st * 9.0) * facing, sin(st * 9.0) * 0.6) * 30.0, dt)
			if st >= REST:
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
	G.fx.foe_dust(_to, 2, 60.0)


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
	if state == &"idle":
		on_flinch()


func on_death(_h: Hit) -> void:
	if _shell:
		G.fx.shards(position + Vector2(0.0, -14.0), 7, Pal.LIGHT, 220.0, 7.0)
		Sfx.play(&"shield_break", 0.25, 1.5)


# ======== LOOK ========
# Everything it does is too fast for it, and its hat never gets there in time: the lid lies loose on its head (_lid).
#   egg      lies dead still; something knocks inside: it rocks and comes to rest; knocks again, harder, sooner; one crack, then a hole
#            with an eye in it
#   hatch    shoots up out of it, both feet off the floor, the lid higher still
#   idle     runs all bent forward, its wing going with its steps, the lid clattering; now and then it trips. Standing it turns its head
#            to one side and the other, in jerks
#   crouch   a start ("him!"), then down on its belly, and its rump goes to and fro like a cat's
#   hop      up on its hind end, over, beak first
#   rest     stands on its beak and kicks → falls back → the lid has come down over its eyes: it reels about, and pushes it up at last
#   struck   goes over like a skittle and comes up again · stunned it sits on its bottom, legs out, the lid on one ear

static var A_BODY := Brush.art(&"foes", &"chick")
static var A_HAT := Brush.art(&"foes", &"chick_hat")
static var A_EGG := Brush.art(&"foes", &"chick_egg")
const CROWN := Vector2(0.0, -26.0)          # where the lid sits
const LID_G := 1300.0                       # it falls (px/s²) ...
const LID_UP := 13.0                        # ... from this high at the most
const PLANT := 0.13                         # rest: this long it stands on its beak ...
const UNDER := 0.6                          # ... and from here on it sees again
# the knocks from inside the egg: when (s of its age), how hard, to which side
const KNOCK_AT: Array[float] = [0.0, 0.62, 1.12, 1.5, 1.66, 2.06, 2.4, 2.53, 2.68, 2.82]
const KNOCKS: Array[float] = [0.16, 0.1, -0.13, 0.24, -0.16, -0.2, 0.34, -0.26, 0.32, -0.42]

var _lid: Vector2 = Vector2.ZERO            # how high the lid is (px over the floor), and how fast
var _lid_tip: Vector2 = Vector2.ZERO        # its tilt, and how fast
var _lid_low: float = 0.0                   # 0 on its head … 1 over its eyes
var _tilt: Vector2 = Vector2.ZERO           # its head on one side
var _crown: float = 0.0                     # how high its head was in the last drawing
var _drawn_t: float = -9.0


func draw_body() -> void:
	Kit.begin(self)
	if _shell and not preview:
		_draw_egg()
		return
	var dt := clampf(Kit.t - _drawn_t, 0.0, 0.034)
	var fresh := preview or Kit.t - _drawn_t > 0.25 or Kit.t < _drawn_t
	_drawn_t = Kit.t
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var act := Kit.breathe(0.04, 6.0)
	var rot := 0.0
	var base := Vector2(0.0, -2.0)
	var mood := Kit.AUTO
	var wing := 0
	var feet := 0                            # 0 on the floor · 1 they go with its body · 2 it sits on them
	var kick := 0.0
	var low := 0.0
	var beside := 0.0                        # its head on one side
	if acting:
		match state:
			&"idle":
				var g := Kit.gait(2.8, 0.12)
				var run := mo.gait
				rot = 0.17 * run + g.y
				base.y -= g.x
				if run > 0.4:
					wing = 1 if mo.air.size() > 1 and mo.air[0] > 0.0 else 0
					# it trips over its own feet, and has caught itself before it is down
					var trip := fposmod(Kit.t * 0.27 + Kit.phase, 1.0) / 0.27
					if trip < 0.4:
						var s := sin(clampf(trip / 0.26, 0.0, 1.0) * PI)
						rot += 0.6 * s
						base.y -= 2.0 * s
						wing = 1
				else:
					# (its head goes over in one jerk, and stays there)
					var n := int(Kit.t * 1.35 + Kit.phase * 3.0)
					beside = (float((n * 37 + seed_id * 11) % 5) - 2.0) * 0.1 * (1.0 - run)
				rot += _hit_roll(0.75)
			&"crouch":
				var u := _wound()
				var down := smoothstep(0.12, 0.6, u)
				act = Kit.stretch(0.14 * sin(clampf(u / 0.16, 0.0, 1.0) * PI) - 0.27 * down)
				rot = -0.12 * down
				# the rump: slowly at first, then quicker, and still for a blink before it goes
				var rump := sin(pow(u, 1.5) * 15.5) * smoothstep(0.2, 0.45, u) * (1.0 - smoothstep(0.8, 0.98, u))
				rot += 0.2 * rump
				base.x += 3.6 * rump - 3.0 * down
				wing = 1 if u > 0.8 else 0
				mood = Kit.ANGRY
			&"hop":
				var u := clampf(st / HOP, 0.0, 1.0)
				act = Kit.stretch(0.34 * (1.0 - u) * (1.0 - u) + 0.1 * u)
				rot = lerpf(-0.45, 1.15, smoothstep(0.1, 0.95, u))
				wing = 1
				feet = 1
				kick = -0.5
			&"rest":
				if st < PLANT:
					# on its beak
					act = Kit.stretch(-0.2 * Kit.spring(st, 6.0, 12.0))
					rot = 1.2
					base = Vector2(1.0, -9.0)
					feet = 1
					kick = sin(st * 60.0)
					wing = 1
				else:
					var w := st - PLANT
					var reel := 1.0 - smoothstep(0.32, 0.5, w)
					rot = 1.2 * exp(-w * 16.0) - 0.4 * exp(-w * 8.0) * sin(minf(w * 14.0, PI)) + 0.24 * reel * sin(w * 12.5) * smoothstep(0.1, 0.25, w)
					base.y -= 7.0 * exp(-w * 18.0)
					act = Kit.stretch(-0.22 * sin(clampf((w - 0.06) / 0.12, 0.0, 1.0) * PI))
					wing = int(st * 7.0) % 2 if reel > 0.5 else 0
					if st > UNDER:
						# ... up with it: a jerk with all of it
						var p := st - UNDER
						act = Kit.stretch(0.22 * sin(clampf(p / 0.12, 0.0, 1.0) * PI))
						mood = Kit.CALM
					low = 1.0 if st < UNDER else 0.0
			&"hatch":
				var u := clampf(st / 0.3, 0.0, 1.0)
				act = Kit.stretch(0.3 * Kit.spring(st, 4.0, 6.0))
				base.y -= 17.0 * sin(u * PI)
				wing = 1 if u < 1.0 else 0
				if u < 1.0:
					feet = 1
					kick = sin(st * 40.0) * 0.6
	elif not preview:
		if stun_t > 0.0 and stagger_t <= 0.0 and z < 3.0 and dying_t < 0.0:
			feet = 2
			base.y = 1.5
			act = Kit.stretch(-0.08 + 0.03 * sin(Kit.t * 5.0))
			rot = -0.12 + 0.24 * sin(Kit.t * 4.1 + Kit.phase)
			low = 0.2
		else:
			rot = _hit_roll(0.95)
			wing = 1
	_tilt = _swing(_tilt, beside, 620.0, 34.0, dt) if not fresh else Vector2(beside, 0.0)
	rot += _tilt.x if feet != 2 else 0.0
	match feet:
		0:
			Kit.walk(self, 2, 8.0, 8.0, STRIDE, 4.0, 4.0, -0.5)
		1:
			for i in 2:
				var k := kick * (1.0 if i == 0 else -1.0)
				Kit.leg(self, base + Vector2(-3.0 + 6.0 * float(i), -5.0).rotated(rot), base + Vector2(-5.0 + 7.0 * float(i) + 3.0 * k, 3.5 - absf(k)).rotated(rot), 3.5, -1.0)
		_:
			for i in 2:
				Kit.leg(self, base + Vector2(6.0, -4.0), Vector2(15.0 + 4.5 * float(i), 1.5 - 4.0 * float(i)), 0.0, -1.5)
	Kit.pic(self, A_BODY, wing, Kit.boil(2, 6.0), base, act, 0.0, rot)
	if _lid_low < 0.6:
		Kit.eyes_on(self, 5.0, -17.0, 0.0, 4.2, Kit.Eye.BALL, mood)
	_hat(rot, low, feet == 2, fresh, dt)


## How far its wind-up is: 0 … 1 when it leaves the floor.
func _wound() -> float:
	return clampf(_tele.t / maxf(_tele.dur - HOP, 0.05), 0.0, 1.0) if _tele != null else 1.0


## Struck: over it goes, the way of the blow, and up again with a wobble.
func _hit_roll(most: float) -> float:
	var s := G.t - _flinch_at
	if s > 0.7 or s < 0.0:
		return 0.0
	return most * (1.0 if hurt_dir.x * Kit.side >= 0.0 else -1.0) * exp(-s * 6.5) * cos(s * 12.0)


## A thing on a spring: x where it is, y how fast; pulled to `to`.
static func _swing(s: Vector2, to: float, k: float, c: float, dt: float) -> Vector2:
	var v := s.y + ((to - s.x) * k - s.y * c) * dt
	return Vector2(s.x + v * dt, v)


## THE LID. It only lies there: its head carries it up, and when that stops or drops away it goes on by itself, and falls back.
func _hat(rot: float, low: float, feet_out: bool, fresh: bool, dt: float) -> void:
	var at := Kit.on(CROWN.x, CROWN.y)
	var up := z - at.y
	if fresh:
		_lid = Vector2(up, 0.0)
		_lid_tip = Vector2(rot, 0.0)
		_lid_low = low
	elif dt > 0.0:
		var v := _lid.y - LID_G * dt
		var h := minf(_lid.x + v * dt, up + LID_UP)
		if h <= up:
			h = up
			v = clampf((up - _crown) / dt * 0.7, 0.0, 170.0)
			_lid_low = move_toward(_lid_low, low, dt * 14.0)
		_lid = Vector2(h, v)
		_lid_tip = _swing(_lid_tip, rot + (0.35 if feet_out else 0.0), 420.0, 17.0, dt)
	_crown = up
	var off := _lid.x - up
	var sink := Vector2(1.5, 9.5 * _lid_low).rotated(rot) if _lid_low > 0.0 else Vector2.ZERO
	Kit.free = true                  # (it has its own way of moving)
	Kit.prop(self, A_HAT, 0, 0, at + sink - Vector2(0.0, off), Vector2.from_angle(clampf(_lid_tip.x, rot - 0.6, rot + 0.6) + off * 0.02))
	Kit.free = false


## Nothing moves but when it knocks: then the egg rocks on its round end and comes to rest, like anything with its weight at the bottom.
func _draw_egg() -> void:
	var u := clampf(_age / HATCH, 0.0, 1.0)
	var rot := 0.0
	var jump := 0.0
	if stun_t <= 0.0 and dying_t < 0.0:
		for i in KNOCK_AT.size():
			var s := _age - KNOCK_AT[i]
			if s < 0.0:
				break
			if s < 0.8:
				rot += KNOCKS[i] * exp(-s * 6.0) * sin(s * 19.0) * 1.5
				if s < 0.12:
					jump += absf(KNOCKS[i]) * 12.0 * sin(s / 0.12 * PI)
		rot += _hit_roll(0.3)
	var frame := 0 if u < 0.5 else (1 if u < 0.8 else 2)
	Kit.pic(self, A_EGG, frame, 0, Vector2(rot * 14.0, -jump), Kit.stretch(0.02 * jump), 0.0, rot)
	if frame == 2:
		Kit.eyes_on(self, 1.0, -20.0, 0.0, 3.6, Kit.Eye.LIGHT, Kit.CALM)      # (a dark one is lost in the hole)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_shell", &"_age", &"hen_no"]
const KEPT_T: Array[StringName] = [&"rest_until"]          # moments
const KEPT_P: Array[StringName] = [&"_from", &"_to"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
	if _shell and state != &"egg":
		set_state(&"egg")
