extends Enemy
## 졸개 — hollow-headed stick figure with a short blade. The REFERENCE for a rigged enemy.
## Loop: approach to 60 px → windup (front fan) → slash → recover. Circles the player while it
## waits for an attack token.

const REACH := 74.0
const HALF_DEG := 55.0
const WINDUP := 0.55
const RECOVER := 0.8
const BLADE := 30.0

static var STANCE: PackedFloat32Array = Rig.pose({
	"torso": 10, "head": -4, "armF": 40, "elbowF": 70, "weaponF": -60, "armB": -10, "elbowB": 30, "legF": 16, "kneeF": 14, "legB": -14, "kneeB": 10,
})
static var WIND: PackedFloat32Array = Rig.pose({
	"torso": -8, "armF": 170, "elbowF": 40, "weaponF": -50, "armB": 40, "elbowB": 40, "legF": 20, "kneeF": 20, "legB": -20, "rootX": -4,
}, STANCE)
static var SLASH: PackedFloat32Array = Rig.pose({
	"torso": 30, "head": -10, "armF": 50, "elbowF": 6, "weaponF": 10, "armB": -40, "elbowB": 20, "legF": 34, "kneeF": 30, "legB": -30, "kneeB": 4, "rootX": 10,
}, STANCE)

var _run_phase: float = 0.0
var _aim: Vector2 = Vector2.RIGHT
var _target := Rig.new_pose()


func setup() -> void:
	radius = 17.0
	body_h = Rig.BODY_H
	use_rig = true
	Rig.copy(pose, STANCE)


func think(dt: float) -> void:
	match state:
		&"idle":
			var d := dist_to_player()
			if d > 64.0 and (token or d > 170.0):
				walk_to(world.player.position, dt)
				_run_phase += move_speed() * dt * 0.052
				Rig.run(_target, STANCE, _run_phase)
			elif d <= 76.0 and want_token():
				_aim = to_player().normalized() if d > 2.0 else Vector2(facing, 0)
				face_player()
				warn_sector(position, REACH, _aim, HALF_DEG, WINDUP, dmg, {"then": _slashed})
				set_state(&"windup")
			else:
				if want_token():
					walk_to(world.player.position, dt)
				else:
					circle_player(150.0, dt)
				_run_phase += move_speed() * dt * 0.03
				Rig.run(_target, STANCE, _run_phase)
			Rig.blend(pose, pose, _target, clampf(dt * 18.0, 0.0, 1.0))
		&"windup":
			Rig.blend(pose, pose, WIND, clampf(dt * 14.0, 0.0, 1.0))
		&"slash":
			Rig.blend(pose, pose, SLASH, clampf(dt * 40.0, 0.0, 1.0))
			if st >= 0.15:
				set_state(&"recover")
		&"recover":
			Rig.blend(pose, pose, STANCE, clampf(dt * 6.0, 0.0, 1.0))
			if st >= RECOVER:
				release_token()
				set_state(&"idle")


func _slashed(_hit: bool) -> void:
	set_state(&"slash")
	G.fx.slash(position + Vector2(0, -52), _aim.angle(), REACH * 0.8, HALF_DEG * 2.0, {"thick": 12.0, "col": Ink.INK_SOFT, "life": 0.13})
	Sfx.play(&"enemy_swing", 0.7)


func on_flinch() -> void:
	Rig.copy(pose, STANCE)
	pose[Rig.TORSO] = -14.0
	pose[Rig.HEAD] = 10.0


# ======== LOOK ========
# A stick body with a solid block of a head and a short blade: the same line as the hero, but only
# the hero has a hollow round head. What is drawn is authored here from `state` + `st` (the poses
# above the banner still drive `pose` for the logic; the look does not read them), so every beat
# is exact under hitstop and slow motion:
#   move     a low hurried run, the blade cocked and bobbing
#   windup   snaps the blade up and back PAST its mark, settles, then keeps coiling — a moving hold
#   slash    the frame the warning fires is already the contact pose with the blade's smear behind
#            it (that is the frame a hitstop freezes), then it overshoots and hangs on the follow-through
#   recover  pushes back up and settles into its stance
#   struck   folds back around the blow, head trailing

const HEAD_W := 13.0             # half width of the head block
const HEAD_H := 23.0
const BLEND_IN := 0.07           # seconds a new state takes to take over from the last drawn pose
const SMEAR_T := 0.05            # seconds the blade's smear lives (3 frames)
const BLADE_L := 40.0            # drawn length of the blade from the fist

static var L_STANCE: PackedFloat32Array = Rig.pose({
	"torso": 14, "head": -8, "armF": 30, "elbowF": 80, "weaponF": 20, "armB": -24, "elbowB": 46,
	"legF": 22, "kneeF": 24, "legB": -20, "kneeB": 18,
})
static var L_RUN: Dictionary = Rig.run_style({"stride": 36.0, "lean": 20.0, "arm_swing": 16.0, "arm_f": 30.0, "arm_b": -12.0, "elbow": 74.0, "knee": 60.0, "bob": 4.0})
static var L_HIT: PackedFloat32Array = Rig.pose({
	"torso": -26, "head": 22, "armF": 118, "elbowF": 30, "weaponF": 46, "armB": 84, "elbowB": 18,
	"legF": 36, "kneeF": 6, "legB": -4, "kneeB": 42, "rootX": -6,
}, L_STANCE)
# t = share of WINDUP
static var L_WIND: Array = Rig.clip(L_STANCE, [
	{"t": 0.0, "p": {}},
	{"t": 0.08, "e": "out_quad", "p": {"torso": 24, "head": -14, "armF": 10, "elbowF": 70, "weaponF": 30, "kneeF": 34, "kneeB": 28, "rootY": 3}},
	{"t": 0.26, "e": "out_cubic", "p": {"torso": -21, "head": 15, "armF": 206, "elbowF": 44, "weaponF": -20, "armB": 72, "elbowB": 28, "legF": 30, "kneeF": 8, "legB": -26, "kneeB": 30, "rootX": -8, "rootY": -3}},
	{"t": 0.42, "e": "in_out_quad", "p": {"torso": -12, "head": 8, "armF": 190, "elbowF": 56, "weaponF": -24, "armB": 60, "elbowB": 40, "legF": 26, "kneeF": 14, "legB": -24, "kneeB": 26, "rootX": -6}},
	{"t": 1.0, "e": "in_out_quad", "p": {"torso": -17, "head": 5, "armF": 200, "elbowF": 64, "weaponF": -30, "armB": 68, "elbowB": 34, "legF": 28, "kneeF": 12, "legB": -26, "kneeB": 36, "rootX": -10, "rootY": 2}},
])
# t = seconds since the warning fired (slash 0.15 s + recover)
static var L_SLASH: Array = Rig.clip(L_STANCE, [
	{"t": 0.0, "p": {"torso": 32, "head": -16, "armF": 58, "elbowF": 4, "weaponF": 12, "armB": -44, "elbowB": 14, "legF": 40, "kneeF": 34, "legB": -34, "kneeB": 6, "rootX": 12}},
	{"t": 0.034, "e": "out_quad", "p": {"torso": 44, "head": -20, "armF": 30, "elbowF": 0, "weaponF": 8, "armB": -56, "elbowB": 8, "legF": 46, "kneeF": 42, "legB": -38, "kneeB": 4, "rootX": 16, "rootY": 2}},
	{"t": 0.13, "e": "out_cubic", "p": {"torso": 37, "head": -10, "armF": 40, "elbowF": 6, "weaponF": 10, "armB": -46, "elbowB": 16, "legF": 42, "kneeF": 38, "legB": -34, "kneeB": 8, "rootX": 13}},
	{"t": 0.36, "e": "linear", "p": {"torso": 34, "head": -6, "armF": 44, "elbowF": 10, "weaponF": 10, "armB": -40, "elbowB": 20, "legF": 40, "kneeF": 36, "legB": -32, "kneeB": 10, "rootX": 12}},
	{"t": 0.62, "e": "in_out_cubic", "p": {"torso": -3, "head": 4, "armF": 16, "elbowF": 62, "weaponF": 30, "armB": -8, "elbowB": 30, "legF": 14, "kneeF": 8, "legB": -12, "kneeB": 8, "rootY": -2}},
	{"t": 0.82, "e": "in_out_quad", "p": {}},
])

var _lp: PackedFloat32Array = Rig.new_pose()
var _lfrom: PackedFloat32Array = Rig.new_pose()
var _lj: Rig.Joints = Rig.Joints.new()
var _lstate: StringName = &"-"
var _lsince: float = 0.0


func draw_body() -> void:
	Kit.begin(self, true)
	_look_pose()
	Rig.solve(_lp, _lj, rig_scale)
	var c := Kit.line
	var hd := _lj.p[Rig.J_HEAD]
	var up := (hd - _lj.p[Rig.J_NECK]).normalized()
	var tilt := atan2(up.x, -up.y)
	# the blade's smear: the arc it has just come through, for the first frames of the slash
	if state == &"slash" and st < SMEAR_T and not preview:
		var sh := _lj.p[Rig.J_SH]
		var tip := _lj.tip(BLADE_L)
		var a1 := (tip - sh).angle()
		var k := 1.0 - st / SMEAR_T
		Ink.crescent(self, sh, sh.distance_to(tip) + 3.0, a1 - 2.9 * k, a1 + 0.05, 20.0 * k, c, 0.86, 22)
	Kit.figure(self, _lj)
	# the blade: the body's own line, tapering, with a short guard across the fist
	var grip := _lj.hand(true)
	var along := _lj.weapon_dir(true)
	var across := Vector2(-along.y, along.x)
	Ink.taper(self, grip - along * 5.0, grip + along * BLADE_L, Kit.lw, 2.0, c)
	Ink.stroke(self, grip + along * 3.0 - across * 6.5, grip + along * 3.0 + across * 6.5, 4.0, c)
	Kit.solid_blob(self, Kit.BOX, hd - up * (HEAD_H * 0.5), HEAD_W, HEAD_H, Vector2.ONE, 0.0, 0.0, tilt)
	Kit.eyes_px(self, hd + Vector2(3.5, -1.0).rotated(tilt), 9.0, 2.3, Kit.AUTO, Pal.LIGHT)


## Fill _lp with the pose for this frame.
func _look_pose() -> void:
	var now := state if stagger_t <= 0.0 or state != &"idle" else &"struck"
	if now != _lstate:
		Rig.copy(_lfrom, _lp if _lstate != &"-" else L_STANCE)
		_lstate = now
		_lsince = G.t
	var blend_in := BLEND_IN
	match now:
		&"windup":
			var w := st / (WINDUP * windup_mul())
			Rig.sample(L_WIND, w, _lp)
			# the last of the hold: the blade shakes with the strain
			_lp[Rig.WEAPON_F] += sin(st * 80.0) * 4.0 * smoothstep(0.55, 1.0, w)
		&"slash":
			Rig.sample(L_SLASH, st, _lp)
			blend_in = 0.0
		&"recover":
			Rig.sample(L_SLASH, 0.15 + st, _lp)
			blend_in = 0.0
		&"struck":
			# snaps into the hit pose, eases out of it as the stagger ends
			Rig.blend(_lp, L_STANCE, L_HIT, Mx.ease(Mx.E.OUT_QUAD, stagger_t / FLINCH_TIME))
			blend_in = 0.0
		_:
			if stun_t > 0.0 and not preview:
				Rig.idle(_lp, L_STANCE, G.t * 1.6 + float(seed_id % 7), 3.0)
			elif preview or state == &"spawn":
				Rig.idle(_lp, L_STANCE, G.t + float(seed_id % 7))
			else:
				Rig.run(_lp, L_STANCE, _run_phase, L_RUN)
				_lp[Rig.WEAPON_F] = 20.0 + sin(_run_phase * 2.0) * 9.0       # the blade bobs a beat behind the hand
	var since := G.t - _lsince
	if blend_in > 0.0 and since < blend_in:
		Rig.blend(_lp, _lfrom, _lp, Mx.ease(Mx.E.OUT_QUAD, since / blend_in))
