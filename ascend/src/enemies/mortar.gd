extends Enemy
## 대포거북 (mortar) — "rain". A turtle with a cannon grown out of its shell. Tests: AREA DENIAL, rush the artillery.
##
## Loop: trudges (55 px/s) to a spot 380-560 px from the hero, above / below them when it can
##   DEPLOY  0.6 s: plants its legs and raises the tube,
##   SALVO   every 3.4 s: 3 shells, 0.35 s apart. Each shell is an ownerless world.hazard_circle
##           (r 62, lands after 1.15 s): the first on the hero, the next two 90-140 px ahead of the
##           hero's movement (a random spread when they stand still). From heat 4 on more and more salvos are meant for where a
##           running hero will be as they land: there, half way there, there again (Enemy.ahead). The arcing shell is a picture.
## It cannot defend itself: with the hero inside 170 px it stops firing, PACKS UP (0.8 s) and walks
## away. That is the punish window. If he leaves it alone before it has packed, it lets the tube come up again from where it is and
## fires what is left of the salvo. Its blasts hurt nobody but the hero.
## Every shell asks the director's law before it is fired (World.fair_circle): one that would close the
## hero's last way out is put somewhere else, or not fired at all.

const R_MIN := 380.0
const R_MAX := 560.0
const FLEE_R := 170.0
const LOST_R := 700.0            # the hero got this far from a deployed mortar: pack up and follow
const DEPLOY := 0.6
const PACK := 0.8
const FIRST_SALVO := 0.35        # after the deploy finishes
const SALVO_EVERY := 3.4         # x Tune.tempo
const SHELLS := 3
const SHELL_GAP := 0.35
const SHELL_R := 62.0
const SHELL_FALL := 1.15
const SHELL_KNOCK := 70.0
const LEAD_MIN := 90.0
const LEAD_MAX := 140.0

var _deployed: bool = false          # planted and able to fire
var _packing: bool = false           # packing up (a flinch pauses it, it does not undo it)
var _dep: float = 0.0                # 0 = packed (walking) .. 1 = planted
var _next_salvo: float = 0.0
var _shot: int = 0                   # shells already fired in the running salvo
var _rest: bool = false              # it was driven off in the middle of one: the others are still to come
var _spread: float = 0.0             # last random spread angle (hero standing still)
var _settle: float = 0.0             # seconds it has stood on a good spot
var _still: float = 0.0              # seconds it could not move (cornered)
var _lost: float = 0.0               # seconds the hero has been out of reach / it has been off screen
var _air: Array = []                 # shells still falling: [Telegraph, Projectile (the picture)] pairs


func setup() -> void:
	radius = 24.0
	body_h = 62.0
	poise = true


func think(dt: float) -> void:
	var d := dist_to_player()
	match state:
		&"idle":
			# spawn, flinch and stun all land here: carry on with whatever it was doing
			if _packing:
				set_state(&"pack")
			elif _deployed:
				set_state(&"deployed")
			else:
				set_state(&"walk")
		&"walk":
			_think_walk(dt, d)
		&"deploy":
			_dep = minf(_dep + dt / DEPLOY, 1.0)
			if d < FLEE_R:
				_start_pack()
			elif _dep >= 1.0:
				_deployed = true
				_next_salvo = G.t + FIRST_SALVO
				set_state(&"deployed")
		&"deployed":
			_think_deployed(dt, d)
		&"salvo":
			_think_salvo(d)
		&"pack":
			_dep = maxf(_dep - dt / PACK, 0.0)
			if _dep <= 0.0:
				_packing = false
				set_state(&"walk")
			elif d > FLEE_R + 50.0 and d < LOST_R and not world.player.dead and world.on_screen(position, 10.0):
				_packing = false
				set_state(&"deploy")


func _think_walk(dt: float, d: float) -> void:
	_dep = maxf(_dep - dt / PACK, 0.0)       # a deploy that was interrupted folds back down
	var before := position
	var inside := keep_range(dt, R_MIN, R_MAX)
	var moved := position.distance_to(before)
	_still = _still + dt if moved < move_speed() * dt * 0.3 else 0.0
	if world.player.dead:
		return
	# in range, or cornered with nowhere better to go (never while the hero is on top of it)
	var ok := inside or (_still > 0.8 and d > FLEE_R + 40.0)
	_settle = _settle + dt if ok else 0.0
	if _settle >= 0.2 and world.on_screen(position, 30.0):
		_settle = 0.0
		_still = 0.0
		_lost = 0.0
		set_state(&"deploy")
		Sfx.play(&"sheathe", 0.7, 0.6)
		_fx_deploy()


func _think_deployed(dt: float, d: float) -> void:
	_dep = 1.0
	face_player()
	if world.player.dead:
		return
	if d < FLEE_R:
		_start_pack()
		return
	_lost = _lost + dt if (d > LOST_R or not world.on_screen(position, 10.0)) else 0.0
	if _lost > 1.5:
		_lost = 0.0
		_start_pack()
		return
	if (G.t >= _next_salvo or _rest) and want_token(true):
		if not _rest:
			_shot = 0
			_next_salvo = G.t + tempo(SALVO_EVERY)
		# poise: like any specialist's wind-up, a salvo cannot be flinched away from range
		armor_until = maxf(armor_until, G.t + SHELL_GAP * float(SHELLS - 1) + 0.05)
		set_state(&"salvo")
		st = SHELL_GAP * float(_shot)
		_rest = false
		_fx_salvo()


func _think_salvo(d: float) -> void:
	_dep = 1.0
	face_player()
	if d < FLEE_R or world.player.dead:
		# defenceless at close range: the rest of the salvo is lost and so is the armor
		armor_until = minf(armor_until, G.t)
		release_token()
		_rest = _shot > 0 and _shot < SHELLS
		_start_pack()
		return
	if _shot < SHELLS and st >= float(_shot) * SHELL_GAP:
		_fire_shell(_shot)
		_shot += 1
	if _shot >= SHELLS and st >= float(SHELLS - 1) * SHELL_GAP + 0.25:
		release_token()
		set_state(&"deployed")


## Shell `i` of the salvo: 0 lands on the hero, the others ahead of where the hero is going; or all three on a runner's way.
func _fire_shell(i: int) -> void:
	var p := world.player
	var at := p.position
	if _for_a_runner():
		at = world.hero_at(SHELL_FALL * (0.5 if i == 1 else 1.0))
	elif i > 0:
		var dir: Vector2
		if p.vel.length() > 40.0:
			dir = p.vel.normalized()
		else:
			# standing still: scatter round them, the third well away from the second
			_spread = G.rng.randf() * TAU if i == 1 else _spread + G.rng.randf_range(1.7, 4.5)
			dir = Mx.dir(_spread)
		at += dir * G.rng.randf_range(LEAD_MIN, LEAD_MAX)
	at = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD)
	if i > 0 and not world.fair_circle(at, SHELL_R, SHELL_FALL):
		# it would close his last way out: try other spots round him, else this shell stays in the tube
		var found := false
		for k in 3:
			_spread += 2.1
			var alt := Mx.clamp_to_rect(p.position + Mx.dir(_spread) * LEAD_MAX, Cfg.ARENA, Cfg.ARENA_PAD)
			if world.fair_circle(alt, SHELL_R, SHELL_FALL):
				at = alt
				found = true
				break
		if not found:
			return
	var tele := world.hazard_circle(at, SHELL_R, SHELL_FALL, dmg, {"by": kind, "heavy": true, "knock": SHELL_KNOCK})
	Sfx.play(&"keg_kick", 0.9, 0.7)
	_air.append([tele, _fx_launch(at)])


func warning() -> bool:
	return super() or not _air.is_empty()


## Dug in, it cannot do anything else while it waits: among the shooters its salvo goes first.
func bid_bonus() -> float:
	return 2.0


func _for_a_runner() -> bool:
	return on_the_run() and ahead()


## The first shell of a salvo.
func plan(c: Telegraph) -> bool:
	c.pos = world.hero_at(SHELL_FALL) if _for_a_runner() else world.player.position
	c.r = SHELL_R
	c.dur = SHELL_FALL
	c.owner = null
	return true


func tick(dt: float) -> void:
	super.tick(dt)
	if not _air.is_empty():
		_watch_shells()
	if dying_t < 0.0 and dt > 0.0:
		_act(dt)


## A circle and the shell falling on it are ONE thing. If something takes the shell out of the air
## (the world clearing enemy projectiles, a skill that destroys them) its circle goes too.
func _watch_shells() -> void:
	var k := _air.size() - 1
	while k >= 0:
		var tele: Telegraph = _air[k][0]
		if tele.fired or tele.cancelled:
			_air.remove_at(k)
		elif tele.dur - tele.t > 0.1 and not _flying(_air[k][1]):
			tele.cancel()
			_air.remove_at(k)
		k -= 1


static func _flying(shell: Variant) -> bool:
	return is_instance_valid(shell) and not (shell as Projectile).dead


## Its shells die with it: nothing of a dead mortar is left to land on the hero (so a stage never
## ends with a circle still on the ground).
func on_death(_h: Hit) -> void:
	for pair: Array in _air:
		var tele: Telegraph = pair[0]
		if tele.fired or tele.cancelled:
			continue
		tele.cancel()
		if _flying(pair[1]):
			var shell: Projectile = pair[1]
			_fx_dud(shell)
			shell.dead = true
	_air.clear()


func _start_pack() -> void:
	_deployed = false
	_packing = true
	set_state(&"pack")
	Sfx.play(&"sheathe", 0.7, 0.5)
	_fx_pack()


# ======== LOOK ========
# A turtle who was never quick, and then a cannon grew out of his shell (tools/fx/foes/f_mortar.py). He could not care less:
#   walk      plods from one pair of feet to the other, his head goes ahead and waits for the rest; the barrel nods along behind
#   turns     like something that long turns: the head first, then he comes round facing you, the barrel last
#   deploy    gets up on his toes, drops on his belly, and only then the barrel swings up, too far, and back
#   deployed  dozes: the head sinks and sinks, touches the floor - and he starts up. The barrel follows the hero by itself
#   salvo     head and legs pulled in; at every shell the barrel slams down into him, he is flattened and hops
#   pack      the hero is on him: wide awake, neck out, up on kicking feet; the barrel falls back and nearly takes him with it - his weak moment
#   struck    into the shell, and out again when it has been quiet for a moment
#   stunned   the barrel has fallen over his nose
# Shell, head, legs and barrel are drawings of their own, and what swings is a spring (_s, _sv): the states say where it should be, a
# shot or a blow gives it a push. Everything below is presentation.

enum { TUBE, KICK, NECK, NOD, LOW, ROLL, FLAT, HOP }     # the barrel from upright, + = forward (rad) · px it is driven into the shell ·
                                                         # the head: 0 in … 1 out · its nod, + = down (rad) · px the belly is let down ·
                                                         # the shell's tilt, + = forward (rad) · its stretch · px it is off the floor
const CARRY := -0.96             # the barrel on his back while he walks
const TUBE_LEN := 46.0
const TURN := 0.36               # seconds he takes to come round
const SHELL_APEX := 250.0        # how high the picture of the shell climbs

static var _shell_draw: Callable = Callable()
static var A_SHELL := Brush.art(&"foes", &"mortar")
static var A_FRONT := Brush.art(&"foes", &"mortar_front")
static var A_HEAD := Brush.art(&"foes", &"mortar_head")
static var A_FACE := Brush.art(&"foes", &"mortar_face")
static var A_LEG := Brush.art(&"foes", &"mortar_leg")
static var A_TUBE := Brush.art(&"foes", &"mortar_tube")
static var A_HOT := Brush.art(&"foes", &"mortar_hot")

var _kick_at: float = -9.0
var _s := PackedFloat32Array([CARRY, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _sv := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _way: float = -1.0           # which way he looks, as an angle seen from above: 0 = to the right, PI = to the left; between them, at us ...
var _way_head: float = 0.0       # ... and his head, which is there first
var _flip: bool = false          # the picture has just changed sides
var _down: bool = false          # his belly is on the floor
var _hit_seen: float = -9.0
var _trod: int = 0               # which feet are in the air (a bit each)


## The walk to his post: he plods there too.
func on_march(_dt: float, _px: float) -> void:
	pass


func _swing(i: int, to: float, k: float, c: float, dt: float) -> void:
	_sv[i] += ((to - _s[i]) * k - _sv[i] * c) * dt
	_s[i] += _sv[i] * dt


## 0 awake … 1 fast asleep: it takes him some seconds, and every one his own.
func _doze() -> float:
	var u := fposmod(G.t * (0.21 + float(seed_id % 5) * 0.012) + float(seed_id % 97) * 0.083, 1.0)
	return smoothstep(0.12, 0.8, u) if u < 0.84 else 0.0


## Where everything wants to be now, and one step of the springs toward it.
func _act(dt: float) -> void:
	# coming round
	var to := 0.0 if facing > 0 else PI
	if _way < 0.0:
		_way = to
		_way_head = to
	_way_head = move_toward(_way_head, to, dt * PI / TURN * 1.7)
	if absf(_way_head - to) < 1.3 or absf(_way - to) < 2.6:
		_way = move_toward(_way, to, dt * PI / TURN)
	var c := cos(_way)
	_flip = mo.face * c < 0.0
	mo.face = (1.0 if c >= 0.0 else -1.0) * (remap(absf(c), 0.55, 1.0, 0.72, 1.0) if absf(c) > 0.55 else 1.0)
	var tube := CARRY
	var tk := 62.0               # (heavy, and badly fastened)
	var tc := 6.0
	var neck := 1.0
	var nk := 150.0
	var nod := 0.0
	var low := 0.0
	var roll := 0.0
	var flat := 0.0
	var kick := 0.0
	# every footfall goes through the whole of him
	var trod := 0
	for i in mo.air.size():
		if mo.air[i] > 0.0:
			trod |= 1 << i
	if _trod & ~trod != 0 and mo.gait > 0.3:
		_sv[FLAT] -= 0.55
		_sv[TUBE] -= 0.9
		_sv[NOD] += 0.8
	_trod = trod
	var toward := lerpf(0.1, 0.42, clampf((dist_to_player() - FLEE_R) / 500.0, 0.0, 1.0)) if world.player != null else 0.25
	var alarm := false
	if stun_t > 0.0:
		tube = 1.45
		tk = 48.0
		tc = 5.0
		low = 9.0
		neck = 0.8
		nod = 0.3
		roll = 0.05 * sin(G.t * 2.6 + float(seed_id % 60))
	elif stagger_t > 0.0:
		neck = 0.0
		nk = 900.0
		tube = lerpf(CARRY, toward, _dep)
		low = lerpf(5.0, 9.0, _dep)
	else:
		match state:
			&"walk", &"idle", &"spawn":
				# the head goes ahead with the step, and waits
				neck = 1.0 + 0.13 * mo.gait * sin(mo.px * 0.185)
				nod = -0.06 - 0.09 * mo.gait * cos(mo.px * 0.185)
				roll = 0.035 * mo.gait * sin(mo.px * 0.185 - 0.9)
				if _dep > 0.0:
					low = 9.0 * _dep
				elif mo.gait < 0.1:
					# waiting, he nods off on his feet; now and then he shoves the barrel up his back
					nod += 0.36 * _doze()
					var u := fposmod(G.t + float(seed_id % 211) * 0.37, 6.4)
					if u < 0.5:
						low = 4.0 if u < 0.3 else -3.0
						if u > 0.3:
							_sv[TUBE] += 14.0 * dt
							tk = 0.0
			&"deploy":
				if _dep < 0.24:
					# up on his toes ...
					low = -3.5
					nod = -0.22
					roll = -0.03
				else:
					# ... and down like a sack
					low = 9.0
					nod = -0.05
					if _dep > 0.42:
						tube = toward
						tk = 70.0
						tc = 6.5
			&"deployed":
				low = 9.0
				tube = toward
				tk = 70.0
				tc = 7.0
				var sleep := _doze()
				if G.t - _kick_at < 1.2 and st < 0.3:
					neck = 0.0           # is it over?
				elif _next_salvo - G.t < 0.34:
					# he feels it coming: the neck goes in, he makes himself broad
					neck = 0.45
					nk = 260.0
					nod = -0.08
					flat = -0.07
					kick = 4.0
				else:
					neck = 1.0
					nk = 70.0
					nod = -0.05 + 0.3 * sleep
			&"salvo":
				low = 9.0
				tube = toward
				tk = 170.0
				tc = 13.0
				neck = 0.0
				nk = 1000.0
				var next := fposmod(st, SHELL_GAP) if st < SHELL_GAP * float(SHELLS - 1) else 0.0
				if next > SHELL_GAP - 0.13:
					# the next one is coming up
					flat = -0.09
					kick = 5.0
			&"pack":
				alarm = true
				nod = -0.34
				neck = 1.3
				nk = 420.0
				low = -2.0 if st < 0.3 else 0.0
				if st < 0.16:
					tube = _s[TUBE] + 0.05       # (it is slower than he is)
				else:
					tk = 58.0
					tc = 5.0
	if _s[TUBE] < CARRY - 0.12 and _sv[TUBE] < -1.0:
		# it bangs down on his back: he sits up on his tail
		if _sv[TUBE] < -2.6 and state != &"walk":
			_sv[ROLL] -= 2.5
			_sv[FLAT] -= 1.0
		_s[TUBE] = CARRY - 0.12
		_sv[TUBE] *= -0.36
	elif _s[TUBE] > 1.42 and _sv[TUBE] > 0.0:
		# it comes down on his head
		_s[TUBE] = 1.42
		_sv[NOD] += 0.5 * _sv[TUBE]
		_sv[FLAT] -= 0.12 * _sv[TUBE]
		_sv[TUBE] *= -0.4
	if hurt_until > _hit_seen + 0.02 and hurt_until > G.t:
		_hit_seen = hurt_until
		var push_x := hurt_dir.x * (1.0 if mo.face >= 0.0 else -1.0)
		_sv[ROLL] += 2.2 * push_x
		_sv[TUBE] -= 3.0 * push_x
		_sv[FLAT] -= 0.6
	if low > 8.0 and not _down and _s[LOW] > 7.0:
		# his belly is on the floor
		_down = true
		_sv[FLAT] -= 2.1
		_sv[NOD] += 3.0
		if state == &"deploy":
			G.fx.foe_dust(position, 5)
	elif _s[LOW] < 4.0:
		_down = false
	_swing(TUBE, tube, tk, tc, dt)
	_swing(KICK, kick, 190.0 if state == &"salvo" else 120.0, 21.0, dt)
	_swing(NECK, neck, nk, 2.0 * sqrt(nk) * (0.62 if alarm or nk < 200.0 else 0.95), dt)
	_swing(NOD, nod, 34.0 if not alarm and _dep >= 1.0 and nod > _s[NOD] else 210.0, 15.0, dt)
	_swing(LOW, low, 420.0 if low > _s[LOW] else 300.0, 30.0 if low > _s[LOW] else 21.0, dt)
	_swing(ROLL, roll, 150.0, 9.0, dt)
	_swing(FLAT, flat, 330.0, 15.0, dt)
	# (off the floor he falls, he is not on a spring)
	if _s[HOP] > 0.0 or _sv[HOP] > 0.0:
		_sv[HOP] -= 900.0 * dt
		_s[HOP] += _sv[HOP] * dt
		if _s[HOP] <= 0.0:
			_s[HOP] = 0.0
			_sv[HOP] = 0.0
			_sv[FLAT] -= 1.3


func _mouth_world() -> Vector2:
	var a := _s[TUBE] + _s[ROLL]
	var m := Vector2(-3.0, -42.0 + _s[LOW]) + Vector2(sin(a), -cos(a)) * (TUBE_LEN + 3.0)
	return position + Vector2(m.x * mo.face, m.y) * draw_scale


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var salvo := live and state == &"salvo"
	var hard := live and G.t - _kick_at < 0.3                 # a shot is as hard as it is
	Kit.free = live                                           # (barrel, legs and head have springs of their own)
	var w := absf(face_w())
	var way := cos(_way) if live else Kit.side
	var way_h := cos(_way_head) if live else Kit.side
	var turn := way * Kit.side                                # 1 = seen from the side … 0 = coming at us
	var hid := clampf(1.0 - _s[NECK], 0.0, 1.0)               # head and legs: 0 out … 1 pulled in for the bang
	var sunk := clampf(_s[LOW] / 9.0, 0.0, 1.0)
	# the feet stand on the floor, the rest of him is over them
	var stride := 19.0 + clampf((mo.vel.length() - 60.0) * 0.1, 0.0, 15.0) if live else 19.0
	var feet: Vector2 = Kit.foot(0, 4, 42.0, stride, 5.0)
	var go := Kit.gait(2.2, 0.04)
	var roll := _s[ROLL] + go.y
	var act := Kit.breathe(0.022 if sunk > 0.5 else 0.014, 2.0) * Kit.stretch(_s[FLAT])
	var surge := 1.8 * mo.gait * sin(mo.px * 0.185 - 0.5) if live else 0.0
	var at := Vector2(surge, _s[LOW] - go.x - _s[HOP])
	# the barrel first: its breech sits inside the shell
	var a := _s[TUBE] + 0.012 * sin(Kit.t * 1.7 + Kit.phase) * sunk
	var td := Vector2(sin(a) * turn, -cos(a)).rotated(roll)   # (coming at us it is shorter: it points away)
	var long := td.length()
	td = td / maxf(long, 0.01)
	var root := at + Vector2(-3.0 * turn, -42.0 * act.y).rotated(roll) - td * _s[KICK]
	var push := Kit.stretch(clampf(-_s[KICK] * 0.02, -0.2, 0.25)) # driven in it is short and thick, on its way out long and thin
	Kit.prop(self, A_TUBE, 0, 0, root, td, 1.0) if long > 0.97 and absf(push.y - 1.0) < 0.02 else _barrel(root, td, push.y * lerpf(0.5, 1.0, smoothstep(0.2, 1.0, long)), push.x)
	if salvo and not Kit.solid:
		var k := clampf(1.0 - (G.t - _kick_at) / 0.25, 0.0, 1.0)
		Kit.prop(self, A_HOT, 0, 0, root + td * (TUBE_LEN * push.y + 1.0), td, 1.15 + 0.25 * k, false, Pal.DANGER)
	# four stubs of legs: they walk, one after the other gives way when he lies down, and they go in with a bang
	var kicking := live and state == &"pack" and st < 0.62
	for n in 4:
		var i := 1 + n if n < 2 else (n - 2) * 3              # the two on the far side first
		feet = Kit.foot(i, 4, 42.0, stride, 5.0)
		feet.x += 6.0 if i == 2 else (-6.0 if i == 1 else 0.0)      # (a fore pair, a hind pair)
		var out := signf(float(i) - 1.5) * clampf(sunk * 1.5 - 0.15 * float(n), 0.0, 1.0) * (1.0 - hid)
		if kicking:
			feet.y -= maxf(0.0, sin(st * 34.0 + PI * float(i))) * 6.0
			feet.x += cos(st * 34.0 + PI * float(i)) * 3.0
		feet.x = lerpf(feet.x, feet.x * 0.7, hid) + 8.0 * out
		feet.y = clampf(feet.y, -10.0, 6.0) - (0.0 if n > 1 else 2.0) - 4.0 * hid * sunk
		Kit.prop(self, A_LEG, 0, 0, feet, Vector2.from_angle(-0.32 * out), 1.0)
	var alarm := live and state == &"pack" and stagger_t <= 0.0
	if absf(way_h) >= 0.5:
		_head(at, roll, way_h, w, hid, alarm)
	Kit.free = hard or _flip                                  # (and the mirror changes sides behind his back, on the picture from the front)
	if absf(way) > 0.55:
		Kit.pic(self, A_SHELL, 0, Kit.boil(2, 3.0), at, act, Kit.recoil(self, 0.12), roll)
	else:
		Kit.pic(self, A_FRONT, 0, 0, at, act, 0.0, roll)
	Kit.free = live
	if absf(way_h) < 0.5:
		_head(at, roll, way_h, w, hid, alarm)


## The barrel, `long` and `thick` times its size.
func _barrel(root: Vector2, td: Vector2, long: float, thick: float) -> void:
	Kit.pic(self, A_TUBE, 0, 0, root, Vector2(long, thick) / Kit.sq, -Kit.tilt, td.angle())


## The head on its neck, looking `way` (1 = to the right of the screen … -1).
func _head(at: Vector2, roll: float, way: float, w: float, hid: float, alarm: bool) -> void:
	var over := maxf(_s[NECK] - 1.0, 0.0) * 34.0
	var x := (28.0 + over - 36.0 * hid) * way * Kit.side / w
	var p := at + Vector2(x, -19.0 - 0.2 * _s[LOW] + 3.0 * hid - over * 0.5).rotated(roll * 0.6)
	var eye := Kit.Eye.WIDE if alarm else Kit.Eye.SLEEPY
	var mood := Kit.CALM if Kit.mood == Kit.ANGRY else Kit.AUTO
	if mood == Kit.AUTO and Kit.mood == Kit.CALM and not alarm and mo != null and mo.gait < 0.2 and _s[NOD] > 0.13:
		mood = Kit.SHUT                                       # (gone)
	if absf(way) < 0.5:
		p.y += 4.0
		Kit.pic(self, A_FACE, 0, 0, p, Vector2(1.0 / w, 1.0) * (1.0 - 0.3 * hid), 0.0, 0.0)
		if hid < 0.4:
			Kit.eyes_on(self, 0.0, -10.4, 11.4, 5.0, eye, mood)
		return
	var turned := signf(way) * Kit.side
	Kit.pic(self, A_HEAD, 0, 0, p, Vector2(turned * remap(absf(way), 0.5, 1.0, 0.75, 1.0) / w, 1.0) * (1.0 - 0.3 * hid), 0.0, _s[NOD] * turned)
	if hid < 0.4:
		Kit.eyes_on(self, 20.0, -11.4, 0.0, 5.2, eye, mood)


func _fx_deploy() -> void:
	G.fx.foe_dust(position, 2)


func _fx_pack() -> void:
	G.fx.foe_dust(position, 4)
	_sv[LOW] = -190.0
	_sv[FLAT] += 1.8


## A salvo starts: the body braces.
func _fx_salvo() -> void:
	flash = 0.08


## One shell leaves the tube: recoil, smoke, and the picture of the shell arcing to its circle.
## The picture is a lobbed enemy Projectile that carries no damage (a lob never collides): the
## hazard circle is the attack, this only shows where it comes from. Returns the picture.
func _fx_launch(to: Vector2) -> Projectile:
	_kick_at = G.t
	# out it goes, and the barrel comes down into him
	_s[KICK] = -7.0
	_sv[KICK] = 640.0
	_sv[TUBE] -= 2.6
	_sv[FLAT] = -6.4
	_sv[HOP] = 95.0
	_sv[ROLL] -= 0.7
	var mouth := _mouth_world()
	G.fx.ring(mouth, 6.0, 36.0, 0.2, Pal.ENEMY, 4.0, 1.0)
	G.fx.sparks(mouth, Vector2(0.0, -1.0), 6, Pal.ENEMY, 420.0, 0.5, 0.2, 3.0)
	G.fx.foe_dust(position, 4)
	G.fx.shake(0.1)
	if not _shell_draw.is_valid():
		_shell_draw = _shell_look()
	var pr := world.shoot({
		"team": 1, "pos": position, "radius": 9.0, "amount": 0.0,
		"lob": {"to": to, "dur": SHELL_FALL, "h": SHELL_APEX}, "draw_fn": _shell_draw,
	})
	return pr


## A shell that will never land (its mortar died): it pops in the air.
func _fx_dud(shell: Projectile) -> void:
	var at := shell.position - Vector2(0.0, shell.height)
	G.fx.ring(at, 4.0, 26.0, 0.2, Pal.ENEMY, 3.0, 1.0)
	G.fx.shards(at, 4, Pal.MID, 200.0, 7.0)


## How the falling shell is drawn: one callable for every shell of every mortar, built once (in a
## static function, so it does not hold on to the mortar that happened to fire first).
static func _shell_look() -> Callable:
	return func(pr: Projectile) -> void:
		var u := clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
		# the shell is an enemy hit on its way: red, nose first, a thinning tail behind it. (No
		# shadow: the warned circle on the ground already says where and when it lands.)
		# (it is counted from his feet, but it comes out of the barrel: that much higher at first)
		var c := Vector2(0.0, -pr.height - 84.0 * (1.0 - smoothstep(0.0, 0.45, u)))
		var g := (pr.lob_to - pr.lob_from) / maxf(pr.lob_dur, 0.01)
		var nose := Vector2(g.x, g.y - 4.0 * pr.lob_h * (1.0 - 2.0 * u) / maxf(pr.lob_dur, 0.01)).normalized()
		Projectile.clot(pr, c, nose, 11.0, 34.0)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_deployed", &"_packing", &"_dep", &"_settle", &"_still", &"_lost"]
const KEPT_T: Array[StringName] = [&"_next_salvo"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"deploy"])
	if state == &"salvo" or not _air.is_empty():
		d["_next_salvo"] = 0.0           # shells still in the tube or in the air: it fires them again
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
