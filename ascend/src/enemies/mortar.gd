extends Enemy
## 포격수 (mortar) — "rain". Squat and wide with a tube on its back. Tests: AREA DENIAL, rush the artillery.
##
## Loop: trudges (55 px/s) to a spot 380-560 px from the hero, above / below them when it can
##   DEPLOY  0.6 s: plants its legs and raises the tube,
##   SALVO   every 3.4 s: 3 shells, 0.35 s apart. Each shell is an ownerless world.hazard_circle
##           (r 62, lands after 1.15 s): the first on the hero, the next two 90-140 px ahead of the
##           hero's movement (a random spread when they stand still). The arcing shell is a picture.
## It cannot defend itself: with the hero inside 170 px it stops firing, PACKS UP (0.8 s) and walks
## away. That is the punish window. Its blasts hurt nobody but the hero.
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
var _spread: float = 0.0             # last random spread angle (hero standing still)
var _settle: float = 0.0             # seconds it has stood on a good spot
var _still: float = 0.0              # seconds it could not move (cornered)
var _lost: float = 0.0               # seconds the hero has been out of reach / it has been off screen
var _air: Array = []                 # shells still falling: [Telegraph, Projectile (the picture)] pairs
var _step: float = 0.0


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


func _think_walk(dt: float, d: float) -> void:
	_dep = maxf(_dep - dt / PACK, 0.0)       # a deploy that was interrupted folds back down
	var before := position
	var inside := keep_range(dt, R_MIN, R_MAX)
	var moved := position.distance_to(before)
	_step += moved * 0.1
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
	if G.t >= _next_salvo and want_token(true):
		_shot = 0
		_next_salvo = G.t + tempo(SALVO_EVERY)
		# poise: like any specialist's wind-up, a salvo cannot be flinched away from range
		armor_until = maxf(armor_until, G.t + SHELL_GAP * float(SHELLS - 1) + 0.05)
		set_state(&"salvo")
		_fx_salvo()


func _think_salvo(d: float) -> void:
	_dep = 1.0
	face_player()
	if d < FLEE_R or world.player.dead:
		# defenceless at close range: the rest of the salvo is lost and so is the armor
		armor_until = minf(armor_until, G.t)
		release_token()
		_start_pack()
		return
	if _shot < SHELLS and st >= float(_shot) * SHELL_GAP:
		_fire_shell(_shot)
		_shot += 1
	if _shot >= SHELLS and st >= float(SHELLS - 1) * SHELL_GAP + 0.25:
		release_token()
		set_state(&"deployed")


## Shell `i` of the salvo: 0 lands on the hero, the others ahead of where the hero is going.
func _fire_shell(i: int) -> void:
	var p := world.player
	var at := p.position
	if i > 0:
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
	var tele := world.hazard_circle(at, SHELL_R, SHELL_FALL, dmg, {"heavy": true, "knock": SHELL_KNOCK})
	Sfx.play(&"keg_kick", 0.9, 0.7)
	_air.append([tele, _fx_launch(at)])


## Dug in, it cannot do anything else while it waits: among the shooters its salvo goes first.
func bid_bonus() -> float:
	return 2.0


## The first shell of a salvo: on the hero.
func plan(c: Telegraph) -> bool:
	c.pos = world.player.position
	c.r = SHELL_R
	c.dur = SHELL_FALL
	c.owner = null
	return true


func tick(dt: float) -> void:
	super.tick(dt)
	if not _air.is_empty():
		_watch_shells()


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
# Line art from the Kit: a wide low outlined box on two stubby legs, a small head in front and a
# thick barrel across its back. Deployed: it sinks, two outriggers go down and the barrel points up.

const TUBE_CARRY := Vector2(-0.82, -0.57)    # tube direction on its back while walking (figure space)
const TUBE_UP := Vector2(0.26, -0.97)        # raised to fire
const TUBE_LEN := 46.0
const SHELL_APEX := 250.0                    # how high the picture of the shell climbs

static var _shell_draw: Callable = Callable()
## The outline: an iron pot — bellied, with a lip at each side of the saddle the tube lies in.
static var POT: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(1.0, -0.5), Vector2(0.94, -0.16), Vector2(0.56, 0.0), Vector2(-0.56, 0.0), Vector2(-0.94, -0.16),
	Vector2(-1.0, -0.52), Vector2(-0.9, -0.86), Vector2(-0.6, -1.0), Vector2(0.0, -0.92), Vector2(0.6, -1.0),
	Vector2(0.9, -0.86),
]))
## The tube (x: 0 the breech .. 1 the lip; y: across, -1..1): a bottle of a barrel — a round breech, a
## slight waist, and a lip that flares. One contour, not two capsules.
static var TUBE: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-0.02, -0.46), Vector2(0.08, -0.8), Vector2(0.3, -0.76), Vector2(0.58, -0.68), Vector2(0.84, -0.76),
	Vector2(0.97, -1.0), Vector2(1.02, -0.5), Vector2(1.02, 0.5), Vector2(0.97, 1.0), Vector2(0.84, 0.76),
	Vector2(0.58, 0.68), Vector2(0.3, 0.76), Vector2(0.08, 0.8), Vector2(-0.02, 0.46),
]), 2)
const TUBE_HW := 11.5           # half width at the lip (drawing only)

var _kick_at: float = -9.0


func _tube_dir() -> Vector2:
	return TUBE_CARRY.lerp(TUBE_UP, Mx.ease(Mx.E.IN_OUT_QUAD, _dep)).normalized()


func _mouth_world() -> Vector2:
	var m := Vector2(-6.0, -44.0 + 6.0 * _dep) + _tube_dir() * TUBE_LEN
	return position + Vector2(m.x * facing, m.y) * draw_scale


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var dep := Mx.ease(Mx.E.IN_OUT_QUAD, _dep)
	var sink := 6.0 * dep
	var sw := sin(_step) * 5.0 * (1.0 - dep)
	var rock := Kit.recoil(self, 0.2)
	# stubby legs, planted wide when deployed, and two thin outriggers
	Kit.leg(self, Vector2(-14.0, -16.0 + sink), Vector2(-15.0 - 10.0 * dep + sw, 0.0), 5.0, -1.0)
	Kit.leg(self, Vector2(13.0, -16.0 + sink), Vector2(15.0 + 10.0 * dep - sw, 0.0), 5.0, 1.0)
	if dep > 0.05:
		Kit.stroke(self, Vector2(-25.0, -24.0 + sink), Vector2(-25.0 - 22.0 * dep, 0.0), Kit.lw * 0.6)
		Kit.stroke(self, Vector2(25.0, -24.0 + sink), Vector2(25.0 + 22.0 * dep, 0.0), Kit.lw * 0.6)
	# a small head tucked in front of a wide outlined box
	var kick := clampf(1.0 - (G.t - _kick_at) / 0.25, 0.0, 1.0)
	var act := Kit.breathe(0.02, 2.4) * Kit.stretch(-0.12 * kick)
	var head := Vector2(27.0, -50.0 + sink + 4.0 * kick)
	Kit.oval(self, head, Vector2.RIGHT, 10.4, 9.0)
	Kit.eye_px(self, head + Vector2(3.0, -1.0), 2.3)
	Kit.blob(self, POT, Vector2(0.0, -12.0 + sink), 30.0, 35.0, act, rock)
	# a band round the pot and its two rivets
	Kit.tick(self, Kit.at(-0.86, -0.56), Kit.at(0.0, -0.44), Kit.at(0.86, -0.56))
	Kit.dot(self, Kit.at(-0.5, -0.26), 1.9)
	Kit.dot(self, Kit.at(0.5, -0.26), 1.9)
	# the tube across its back: an outlined barrel with a flared mouth. The mouth is the dangerous
	# bit: it shows red through a salvo.
	var td := _tube_dir()
	var base := Vector2(-6.0, -44.0 + sink) - td * (9.0 * kick)
	var mouth := base + td * TUBE_LEN
	var tn := Vector2(-td.y, td.x)
	Kit.thing(self, TUBE, base - td * 8.0, td * (TUBE_LEN + 8.0), tn * TUBE_HW, Kit.shade, Vector2(0.5, 0.0))   # the grey of the look
	# the band behind the lip, and the bore seen from the side
	Kit.tick(self, mouth - td * 10.0 - tn * 6.6, mouth - td * 8.2, mouth - td * 10.0 + tn * 6.6)
	if live and state == &"salvo" and not Kit.solid:
		Ink.disc(self, mouth, 5.5, Pal.DANGER)
	else:
		Ink.oval(self, mouth - td * 1.6, tn, 5.4, 2.7, Kit.mark)


func _fx_deploy() -> void:
	G.fx.dust(position, 5)
	pop_squash(1.2, 0.8)


func _fx_pack() -> void:
	G.fx.dust(position, 3)
	pop_squash(0.9, 1.12)


## A salvo starts: the body braces.
func _fx_salvo() -> void:
	flash = 0.08
	pop_squash(1.12, 0.88)


## One shell leaves the tube: recoil, smoke, and the picture of the shell arcing to its circle.
## The picture is a lobbed enemy Projectile that carries no damage (a lob never collides): the
## hazard circle is the attack, this only shows where it comes from. Returns the picture.
func _fx_launch(to: Vector2) -> Projectile:
	_kick_at = G.t
	pop_squash(1.18, 0.82)
	var mouth := _mouth_world()
	G.fx.ring(mouth, 6.0, 36.0, 0.2, Pal.DARK, 4.0, 1.0)
	G.fx.sparks(mouth, Vector2(0.0, -1.0), 6, Pal.DARK, 420.0, 0.5, 0.2, 3.0)
	G.fx.dust(position, 4)
	G.fx.shake(0.1)
	if not _shell_draw.is_valid():
		_shell_draw = _shell_look()
	var pr := world.shoot({
		"team": 1, "pos": position, "radius": 9.0, "amount": 0.0,
		"lob": {"to": to, "dur": SHELL_FALL, "h": SHELL_APEX}, "draw_fn": _shell_draw,
	})
	pr.z_index = 40                 # it flies over everybody's head
	return pr


## A shell that will never land (its mortar died): it pops in the air.
func _fx_dud(shell: Projectile) -> void:
	var at := shell.position - Vector2(0.0, shell.height)
	G.fx.ring(at, 4.0, 26.0, 0.2, Pal.DARK, 3.0, 1.0)
	G.fx.shards(at, 4, Pal.MID, 200.0, 7.0)


## How the falling shell is drawn: one callable for every shell of every mortar, built once (in a
## static function, so it does not hold on to the mortar that happened to fire first).
static func _shell_look() -> Callable:
	return func(pr: Projectile) -> void:
		var u := clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
		# the shell is an enemy hit on its way: red, nose first, a thinning tail behind it. (No
		# shadow: the warned circle on the ground already says where and when it lands.)
		var c := Vector2(0.0, -pr.height)
		var g := (pr.lob_to - pr.lob_from) / maxf(pr.lob_dur, 0.01)
		var nose := Vector2(g.x, g.y - 4.0 * pr.lob_h * (1.0 - 2.0 * u) / maxf(pr.lob_dur, 0.01)).normalized()
		Ink.taper(pr, c - nose * 34.0, c, 2.0, 17.0, Pal.DANGER)
		Ink.disc(pr, c, 11.0, Pal.DANGER)
		Ink.disc(pr, c + nose * 3.0, 4.0, Pal.LIGHT)
