extends Enemy
## 기수 (bannerman, stage 16) — the banner. It never kills anyone; it makes everyone else harder to kill.
##
## Aura (r 230, centred on it): every OTHER enemy inside gets `banner_until` refreshed each tick, which
## the Enemy base turns into +30 % speed, wind-up armor and −20 % damage taken. The flag lingers
## 0.3 s on an ally that walks out of the ring and is wiped the instant the bannerman dies.
## Loop: it stays behind the pack — on the far side of its allies as seen from the hero, never closer
## than 260 px by choice — and only fights when cornered: a weak jab with the butt of the pole
## (fan r 80, 0.6 s warning), then 1.0 s stuck in the lunge (punish).
## Counter: target priority. Go around / through the pack and kill the flag first.

const AURA_R := 230.0
const AURA_LINGER := 0.3          # the buff outlives the ring by this much (the brief's timed flag)
const KEEP := 260.0               # never closer to the hero than this by choice
const HOLD := KEEP + 14.0         # where it settles when the pack is on top of the hero
const BEHIND := 90.0              # how far behind the allies' centroid it stands (seen from the hero)
const NEAR := 460.0               # "nearby allies": the ones it is leading
const ALONE_MAX := 380.0          # with no allies left it stays this close, so it can be hunted on screen
const JAB_R := 80.0
const JAB_HALF := 30.0
const JAB_WINDUP := 0.6
const JAB_RANGE := 96.0           # the hero this close ...
const JAB_PRESS := 0.35           # ... for this long = cornered
const JAB_STRIKE := 0.16
const JAB_RECOVER := 1.0          # punish window: stuck in the lunge
const JAB_CD := 2.4               # x Tune.tempo
const JAB_KNOCK := 60.0

var _aim: Vector2 = Vector2.RIGHT
var _press_t: float = 0.0         # how long the hero has been in its face
var _jab_ready: float = 0.0
var _moving: bool = false         # walked this tick (drives the walk cycle)
var _step_len: float = 0.0        # px walked this tick


func setup() -> void:
	radius = 17.0
	body_h = Rig.BODY_H
	poise = true
	_look_setup()


## The aura and the pose run every tick the bannerman is up — also while it is flinching or stunned
## (think() is skipped then): the banner is still standing, so the buff is too.
func tick(dt: float) -> void:
	if not dead and state != &"spawn":
		_look_tick(dt)
	super.tick(dt)
	if dead or state == &"spawn":
		return
	_aura()
	_fx_aura()


func _aura() -> void:
	var until := G.t + AURA_LINGER
	var r2 := AURA_R * AURA_R
	for o: Enemy in world.enemies:
		if o != self and not o.dead and not o.is_boss and position.distance_squared_to(o.position) <= r2:
			o.banner_until = until


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			_reposition(dt)
			if _moving:
				intent = &"form"        # keeping behind the line it leads
			if dist_to_player() <= JAB_RANGE:
				_press_t = minf(_press_t + dt, 1.0)
			else:
				_press_t = maxf(_press_t - dt * 2.0, 0.0)
			if _press_t >= JAB_PRESS and G.t >= _jab_ready and want_token():
				_start_jab()
		&"windup":
			# the warning was cancelled from outside (the hero died): do not stay frozen
			if st > JAB_WINDUP + 0.4 and telegraphs.is_empty():
				release_token()
				set_state(&"idle")
		&"jab":
			if st >= JAB_STRIKE:
				set_state(&"recover")
		&"recover":
			if st >= JAB_RECOVER:
				release_token()
				_jab_ready = G.t + tempo(JAB_CD)
				set_state(&"idle")


## Where "behind the pack" is right now: past the allies' centroid on the hero → centroid line.
func _goal_point(pp: Vector2, bearing: Vector2, d: float) -> Vector2:
	var near := Vector2.ZERO
	var n_near := 0
	var all := Vector2.ZERO
	var n_all := 0
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.kind == kind:
			continue
		all += o.position
		n_all += 1
		if position.distance_squared_to(o.position) <= NEAR * NEAR:
			near += o.position
			n_near += 1
	if n_all == 0:
		# the last one standing: hold its distance on its own bearing
		return pp + bearing * clampf(d, HOLD, ALONE_MAX)
	var c := near / float(n_near) if n_near > 0 else all / float(n_all)
	var u := c - pp
	var l := u.length()
	var dir := u / l if l > 24.0 else bearing
	return Mx.clamp_to_rect(pp + dir * maxf(l + BEHIND, HOLD), Cfg.ARENA, Cfg.ARENA_PAD + 30.0)


## Steer in polar coordinates around the hero: out / in to the goal distance, around to the goal
## bearing. It never cuts through the hero's 260 px bubble to get to the other side of the pack.
func _reposition(dt: float) -> void:
	var pp := world.player.position
	var v := position - pp
	var d := v.length()
	if d < 1.0:
		v = Vector2(-facing, 0.0)
		d = 1.0
	var bearing := v / d
	var gv := _goal_point(pp, bearing, d) - pp
	var goal_r := maxf(gv.length(), HOLD)
	var dir := gv.normalized() if gv.length() > 1.0 else bearing
	var err_r := goal_r - d                                  # + = too close to the hero
	var err_arc := bearing.angle_to(dir) * minf(d, goal_r)   # px along the circle, signed
	if d >= KEEP and absf(err_r) < 12.0 and absf(err_arc) < 26.0:
		separate(dt)
		face_player()
		return
	var radial := clampf(err_r / 50.0, -1.0, 1.0)
	var around := clampf(err_arc / 70.0, -1.0, 1.0)
	if d < KEEP:
		radial = 1.0                                         # the hero is inside the bubble: back off first
	var mv := (bearing * radial + Vector2(-bearing.y, bearing.x) * around * 0.85).limit_length(1.0)
	var from := position
	position = Mx.clamp_to_rect(position + mv * move_speed() * dt, Cfg.ARENA, Cfg.ARENA_PAD)
	separate(dt)
	_step_len = position.distance_to(from)
	_moving = _step_len > 0.2
	if d < 620.0:
		face_player()
	elif absf(mv.x) > 0.2:
		facing = 1 if mv.x > 0.0 else -1


func plan(c: Telegraph) -> bool:
	var v := to_player()
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = JAB_R
	c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	c.half = deg_to_rad(JAB_HALF)
	c.dur = JAB_WINDUP * windup_mul()
	return true


func _start_jab() -> void:
	var v := to_player()
	_aim = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	face_player()
	_press_t = 0.0
	warn_sector(position, JAB_R, _aim, JAB_HALF, JAB_WINDUP, dmg, {"then": _jabbed, "knock": JAB_KNOCK})
	set_state(&"windup")


## Called by the telegraph when it fires (hit or miss).
func _jabbed(landed: bool) -> void:
	set_state(&"jab")
	Sfx.play(&"thrust", 0.6, 0.9)
	_fx_jab(landed)


func on_flinch() -> void:
	_press_t = 0.0
	_look_flinch()


## The banner falls: the buff ends NOW, not when the 0.3 s flag would have run out. `_h` is null when
## the stage is skipped or a boss takes its adds with it.
func on_death(_h: Hit) -> void:
	for o: Enemy in world.enemies:
		if o != self:
			o.banner_until = 0.0
	Sfx.play(&"shield_break", 0.8, 0.85)
	_fx_banner_fall()


# ======== LOOK ========
# Everything below is presentation: silhouette, poses, the aura ring, the marks on buffed enemies
# and every effect. The logic above only calls _look_setup / _look_tick / _look_flinch and _fx_*.

const POLE_UP := 146.0            # pole length above the front hand (the tallest thing on the field)
const POLE_DOWN := 76.0           # ... and below it (the butt end, the part it jabs with)
const POLE_ANG := 178.0           # carried almost upright
const FLAG_LEN := 68.0
const FLAG_H := 48.0

static var STANCE: PackedFloat32Array = Rig.pose({
	"torso": 6, "head": -2, "armF": 64, "elbowF": 56, "weaponF": 58, "armB": 36, "elbowB": 84,
	"legF": 12, "kneeF": 10, "legB": -12, "kneeB": 8,
})
## Butt of the pole drawn back, the top tipping forward.
static var WIND: PackedFloat32Array = Rig.pose({
	"torso": -8, "head": 4, "armF": 28, "elbowF": 74, "weaponF": 54, "armB": -6, "elbowB": 96,
	"legF": 18, "kneeF": 18, "legB": -20, "kneeB": 6, "rootX": -6,
}, STANCE)
## Butt end punched forward and down; the flag swings back over the shoulder.
static var JAB: PackedFloat32Array = Rig.pose({
	"torso": 16, "head": -8, "armF": 58, "elbowF": 30, "weaponF": 127, "armB": 44, "elbowB": 50,
	"legF": 34, "kneeF": 28, "legB": -30, "kneeB": 4, "rootX": 8,
}, STANCE)
static var HURT: PackedFloat32Array = Rig.pose({
	"torso": -14, "head": 10, "armF": 50, "elbowF": 50, "weaponF": 64, "armB": 20, "elbowB": 70,
}, STANCE)
static var RUN_STYLE: Dictionary = Rig.run_style({"stride": 30.0, "lean": 8.0, "arm_swing": 3.0, "arm_f": 64.0, "arm_b": 36.0, "elbow": 56.0, "knee": 46.0, "bob": 2.5})

static var _mark_frame: int = -1  # the marks are drawn once per rendered frame, whoever draws them
## The cap (px from the head's centre; x = forward, y = up): a soft hood whose tip stands up behind.
static var CAP: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(11.5, -2.0), Vector2(9.0, -9.5), Vector2(0.0, -11.6), Vector2(-9.0, -9.5), Vector2(-11.6, -1.0),
	Vector2(-12.6, 8.0), Vector2(-15.5, 16.0), Vector2(-6.0, 12.6), Vector2(3.0, 12.2), Vector2(9.6, 7.0),
]), 2)

var _target := Rig.new_pose()
var _run_phase: float = 0.0
var _ring_frame: int = -1
var _fx_ring_at: float = -1.0     # world time to renew the ground ring effect
var _fx_mark_at: float = -1.0     # ... and the marks over buffed enemies


func _look_setup() -> void:
	use_rig = true
	body_col = Pal.ENEMY
	Rig.copy(pose, STANCE)
	Rig.solve(pose, j, rig_scale)     # previews are never ticked: the joints must be valid from the start


func _look_tick(dt: float) -> void:
	if stagger_t > 0.0 or stun_t > 0.0:
		Rig.blend(pose, pose, HURT, clampf(dt * 20.0, 0.0, 1.0))
		return
	match state:
		&"windup":
			Rig.blend(pose, pose, WIND, clampf(dt * 12.0, 0.0, 1.0))
		&"jab":
			Rig.blend(pose, pose, JAB, clampf(dt * 45.0, 0.0, 1.0))
		&"recover":
			if st > JAB_RECOVER - 0.3:
				Rig.blend(pose, pose, STANCE, clampf(dt * 10.0, 0.0, 1.0))
		_:
			if _moving:
				_run_phase += _step_len * 0.06
				Rig.run(_target, STANCE, _run_phase, RUN_STYLE)
				_target[Rig.ELBOW_B] = 84.0
				_target[Rig.WEAPON_F] = POLE_ANG - _target[Rig.ARM_F] - _target[Rig.ELBOW_F]
			else:
				Rig.idle(_target, STANCE, G.t, 0.6)
				_target[Rig.WEAPON_F] = POLE_ANG - _target[Rig.ARM_F] - _target[Rig.ELBOW_F] + sin(G.t * 1.7) * 2.0
			Rig.blend(pose, pose, _target, clampf(dt * 14.0, 0.0, 1.0))


func _look_flinch() -> void:
	Rig.copy(pose, HURT)


func draw_body() -> void:
	Kit.begin(self, true)
	var tt := G.rt if preview else G.t
	var hand := j.hand(true)
	var d := j.weapon_dir(true)                 # unit vector up the pole
	var top := hand + d * POLE_UP
	var butt := hand - d * POLE_DOWN
	# pole (light backing so it reads over anything) + spear tip; the fist closes over it
	Ink.stroke(self, butt, top, 8.4, Pal.LIGHT)
	Ink.stroke(self, butt, top, 4.6, Kit.line)
	Ink.taper(self, top, top + d * 20.0, 9.0, 0.8, Kit.line)
	Ink.disc(self, butt, 4.2, Kit.line)
	# body: a stick figure in the enemy line under a grey cap
	Kit.figure(self, j, Rig.HEAD_NONE)
	var head := j.p[Rig.J_HEAD]
	var hup := (head - j.p[Rig.J_NECK]).normalized()
	var hfw := Vector2(-hup.y, hup.x)
	Ink.stroke(self, j.p[Rig.J_NECK], head - hup * 8.0, Kit.lw, Kit.line)
	Kit.thing(self, CAP, head, hfw, hup, Kit.shade)
	Kit.eyes_px(self, head + hfw * 3.0 - hup * 1.0, 8.0, 2.2)
	# flag: an outlined white strip that trails behind the pole and waves (red is kept for attacks)
	var back := Vector2(d.y, -d.x)              # away from the facing side when the pole is upright
	var segs := 6
	var pa := top
	var pb := top - d * FLAG_H
	for i in range(1, segs + 1):
		var u := float(i) / float(segs)
		var wave := d * (sin(tt * 6.0 - u * 5.0) * 9.0 * u) + Vector2(0.0, 16.0 * u * u)
		var qa := top + back * (FLAG_LEN * u) + wave
		var qb := qa - d * (FLAG_H * (1.0 - 0.3 * u))
		Ink.quad(self, pa, qa, qb, pb, Kit.shade)
		Ink.stroke(self, pa, qa, Kit.lw, Kit.line)
		Ink.stroke(self, pb, qb, Kit.lw, Kit.line)
		if i == 3:
			Ink.disc(self, (pa + qb) * 0.5, 7.0, Kit.mark)       # the emblem
		pa = qa
		pb = qb
	Ink.stroke(self, pa, pb, Kit.lw, Kit.line)


## A soft light around the flag (additive layer; origin = the ground point, not mirrored).
func draw_glow(ci: CanvasItem) -> void:
	if dead or state == &"spawn":
		return
	var top := (j.hand(true) + j.weapon_dir(true) * (POLE_UP - FLAG_H * 0.5)) * draw_scale
	Ink.glow(ci, Vector2(top.x * float(facing), top.y - z), 78.0, Pal.a(Pal.DANGER, 0.22))


## Keeps two long-lived custom effects alive: the aura ring on the ground layer (under every actor)
## and the marks over buffed enemies on the top layer (over every actor). Effects are capped lists
## that recycle their oldest entry, so each is renewed before it can run out or be pushed out.
func _fx_aura() -> void:
	if G.t >= _fx_ring_at:
		_fx_ring_at = G.t + 0.6
		G.fx.custom(_draw_aura_ring, 1.2, true)
	if G.t >= _fx_mark_at:
		_fx_mark_at = G.t + 0.3
		G.fx.custom(_draw_marks, 0.6)


## The aura's true radius as a thin dashed ring that turns slowly: the court's grey, never filled,
## so it can not be mistaken for an attack warning (those are solid DANGER shapes).
func _draw_aura_ring(ci: CanvasItem, _u: float) -> void:
	if dead or state == &"spawn":
		return
	var f := Engine.get_frames_drawn()
	if f == _ring_frame:
		return
	_ring_frame = f
	var spin := G.t * 0.22
	var dashes := 40
	var arc := TAU / float(dashes)
	for i in dashes:
		var a0 := spin + float(i) * arc
		Ink.ring(ci, position, AURA_R, 2.5, Pal.COURT_MID, 1.0, a0, a0 + arc * 0.55, 3)


## A small pennant at the upper left of every buffed enemy.
func _draw_marks(ci: CanvasItem, _u: float) -> void:
	if dead:
		return
	var f := Engine.get_frames_drawn()
	if f == _mark_frame:
		return
	_mark_frame = f
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.state == &"spawn" or not o.banner_buffed():
			continue
		var s := o.draw_scale
		_draw_pennant(ci, o.position + Vector2(-(o.radius * s + 9.0), -(o.body_h * s) - o.z + 8.0))


static func _draw_pennant(ci: CanvasItem, at: Vector2) -> void:
	var top := at + Vector2(0.0, -18.0)
	Ink.stroke(ci, at, top, 6.0, Pal.LIGHT)
	Ink.taper(ci, top + Vector2(0.0, 5.0), top + Vector2(-15.0, 5.6), 15.0, 2.4, Pal.LIGHT)
	Ink.stroke(ci, at, top, 2.6, Pal.DARK)
	Ink.taper(ci, top + Vector2(-1.0, 5.0), top + Vector2(-12.5, 5.6), 10.0, 0.8, Pal.DARK)


func _fx_jab(_landed: bool) -> void:
	Rig.copy(pose, JAB)                   # the pole is out ON the strike frame, not two frames later
	var from := position + Vector2(0.0, -20.0)
	G.fx.thrust(from, from + _aim * JAB_R, 12.0, Pal.DARK, 0.12)
	G.fx.dust(position + _aim * (JAB_R * 0.8), 3, 90.0, _aim)


## The banner falls. The lambda captures plain values only: this node is freed 0.15 s after death and
## the toppling pole has to outlive it.
func _fx_banner_fall() -> void:
	var at := position
	var f := float(facing)
	var pole := POLE_UP + POLE_DOWN
	var flag_h := FLAG_H
	var flag_len := FLAG_LEN
	var base := at + Vector2(f * 30.0, 0.0)
	G.fx.ring(at, AURA_R, AURA_R * 0.12, 0.34, Pal.ENEMY, 5.0, 1.0)       # the aura collapses
	G.fx.text(at + Vector2(0.0, -150.0), "깃발 파괴", Pal.DARK, 22, 0.9)
	G.fx.shards(at + Vector2(f * 30.0, -190.0), 6, Pal.DANGER, 300.0, 9.0)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var fall := Mx.ease(Mx.E.IN_QUAD, minf(u / 0.55, 1.0))
		var ang := deg_to_rad(88.0) * fall                    # 0 = upright, 88° = flat on the ground
		var d := Vector2(-f * sin(ang), -cos(ang))            # falls away from the facing side
		var tip := base + d * pole
		var w := 5.0 * clampf((1.0 - u) / 0.3, 0.0, 1.0)      # shrinks away at the end
		if w < 0.3:
			return
		Ink.stroke(ci, base, tip, w, Pal.DARK)
		var hang := Vector2(-f * 0.25, 1.0) * (flag_len * (0.35 + 0.65 * (1.0 - fall)))
		var q := tip - d * flag_h
		Ink.quad(ci, tip, tip + hang, q + hang * 0.8, q, Pal.a(Pal.DARK, clampf((1.0 - u) / 0.3, 0.0, 1.0)))
	, 0.75)
