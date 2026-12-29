extends Job
## 목수 — the carpenter: a hard hat, a big claw hammer, and a small nail launcher he knocks together in the
## middle of the fight.
##
## Basic: a short blow down, a wide one round the side, and with both hands far back over the shoulder a blow
## that drives a nail in: who is hit by it stands still for a moment.
## Skill 못 발사대: three blows, and a launcher stands there. It shoots a nail at the nearest enemy twice a second
## until its hopper is empty, then it falls apart. Nobody can hit it, everybody walks past it.
## Trait 고쳐 쓰기: a basic that lands while he is close to the launcher knocks it back into shape: it stands
## longer and shoots faster for a moment. So he wants to fight beside it.
## Awakening 목수 대장: a long hammer for two hands, a strap under the chin, two launchers at once, and the third blow
## of the building strikes everybody around.
##
## The drawings are in carp_look.gd, the launcher in carp_gun.gd, the nails in the air in carp_nails.gd. The state
## of the trait is ON the launcher: its hopper is full or empty.
##
## HOW THE MOVES ARE KEYED. _k() takes the HAMMER, not the arm: [x, y, angle] = where the leading fist is, px from
## the base of the neck (x forward, y down), and where the head points, absolute (0 = down, 90 = forward, 180 = up,
## 270 or -90 = back). `back` = the other arm [upper arm, elbow] when it is free, [] = that hand is on the handle
## too. _hands() works the arms out for every key, for the idle and the run; _hold() puts the back hand exactly on
## the handle on the frame that is drawn. Awakened both hands always are: the same keys give a second set of clips.
## `turn` says how the hammer lies (it travels in the item channel of the back hand): 0 = the face on the side he
## strikes down with, 180 = turned over, 360 = turned over and swung FLAT round him, so that up and down on the
## screen is near and far and the hammer is seen squeezed. See _lie().
## Springs trail a fast swing by about 20 degrees: the strike keys are keyed that much further on.

const Look := preload("res://src/jobs/carp_look.gd")
const Gun := preload("res://src/jobs/carp_gun.gd")
const Nails := preload("res://src/jobs/carp_nails.gd")

# his drawings (tools/fx/jobs/carp.py)
static var A_DOWN := Brush.art(&"carp", &"down")
static var A_SIDE := Brush.art(&"carp", &"side")
static var A_DECK := Brush.art(&"carp", &"deck")
static var A_FRAME := Brush.art(&"carp", &"frame")
static var A_TAP := Brush.art(&"carp", &"tap")
static var A_MUZZLE := Brush.art(&"carp", &"muzzle")
static var A_WRECK := Brush.art(&"carp", &"wreck")
static var A_PLANE := Brush.art(&"carp", &"plane")
static var A_DECKRUN := Brush.art(&"carp", &"deckrun")
static var A_BLOW := Brush.art(&"carp", &"blow")

# --- basics ---
const DUR: Array[float] = [0.46, 0.52, 0.66]
const STRIKE: Array[float] = [0.36, 0.385, 0.44]
const REACH: Array[float] = [98.0, 104.0, 70.0]        # (the third: the radius round the head of the hammer)
const HALF: Array[float] = [68.0, 95.0, 180.0]
const MULT: Array[float] = [1.05, 1.05, 1.5]
const NAIL_AHEAD := 60.0
const NAIL_STUN := 0.4
const NAIL_STUN_BIG := 0.15       # elites, and the leader of a boss round (bosses: none)
const AWAKE_REACH := 1.18

# --- 고쳐 쓰기 (trait) ---
const NEAR := 160.0
const MEND := 0.6
const MEND_MAX := 5.0
const HURRY := 1.3
const HURRY_T := 1.0

# --- skill ---
const SK_CD := 11.0
const SK_DUR := 0.65
const SK_AHEAD := 68.0            # the launcher stands this far beside him
const GUN_T := 9.0
const GUN_EVERY := 0.5
const GUN_RANGE := 380.0
const GUN_MULT := 0.4
const WAKE_R := 130.0             # awakened: the last blow of the building
const WAKE_MULT := 1.6
const WAKE_KNOCK := 70.0

const CINE_DUR := 1.7
const CINE_T_THROW := 0.16
const CINE_T_GROW := 0.32
const CINE_T_CATCH := 0.47
const CINE_T_SLAM := 0.72

# --- job-only augments ---
const TR_STAY := 4.0
const TR_BURST := 3.0
const TR_BURST_R := 140.0
const TR_NEAR := 0.25
const TR_STUN := 0.3
const TR_STUN_BIG := 0.15
const TR_GUARD := 0.5
const TR_GUARD_T := 1.5           # ... and this long after the last blow
const TR_REFUND := 1.0
const TR_BIG_EVERY := 5
const TR_BIG := 1.0
const TR_BIG_KNOCK := 60.0

# --- handed down to another job ---
const LEG_EVERY := 4
const LEG_STUN := 0.3
const LEG_STUN_BIG := 0.1
const LEG_FAN_EVERY := 5
const LEG_FAN := 0.45
const LEG_FAN_RANGE := 330.0
const LEG_GUN_T := 9.0
const LEG_GUN_CD := 14.0

const GRIP := 8.6                 # px between his two hands on the handle ...
const GRIP_AW := 18.0             # ... of the long hammer

## The hammer of the stance: up in front of him, ready. The other hand is on his hip.
const H0: Array[float] = [20.0, 21.0, 122.0]
const B0: Array[float] = [-42.0, 92.0]
const H1: Array[float] = [22.0, 14.0, 124.0]


## One key (see the header).
static func _k(t: float, ham: Array[float], back: Array, body: Dictionary, e: String = "linear", smear: int = 0, turn: float = 0.0) -> Dictionary:
	return {"t": t, "p": body, "e": e, "smear": smear, "ham": ham, "back": back, "turn": turn}


## How far the hammer lies flat over the ground: 0 upright .. 1 flat.
static func _flat(turn: float) -> float:
	return clampf(turn / 180.0 - 1.0 if turn >= 180.0 else 0.0, 0.0, 1.0)


## How the hammer lies on the screen, along the handle: length 1 or less.
static func _lie(ang: float, turn: float) -> Vector2:
	return Vector2(sin(ang), cos(ang) * lerpf(1.0, 0.36, _flat(turn)))


## The same from the handle toward the striking face.
static func _lie_edge(ang: float, turn: float) -> Vector2:
	var way := -1.0 if turn >= 180.0 else 1.0
	if turn > 0.0 and turn < 180.0:
		way = cos(deg_to_rad(turn))
		if absf(way) < 0.16:
			way = 0.16 if way >= 0.0 else -0.16
	return Vector2(-cos(ang), sin(ang) * lerpf(1.0, 0.72, _flat(turn))) * way


static var _gj := Rig.Joints.new()


## The arms onto the hammer: writes the arm and item channels. `both` = the back hand is on the handle, `grip` px
## under the leading one. `near_f`, `near_b` = the upper arms' angles on the key before, so that a swing never
## winds an arm the long way round.
static func _hands(ps: PackedFloat32Array, x: float, y: float, deg: float, turn: float, both: bool, grip: float, near_f: float = 0.0, near_b: float = 0.0) -> void:
	var sq := ps[Rig.SQUASH]
	ps[Rig.SQUASH] = 0.0
	Rig.solve(ps, _gj, 1.0, 0.0)
	ps[Rig.SQUASH] = sq
	var fist := _gj.p[Rig.J_SH] + Vector2(x, y)
	_arm(ps, fist - _gj.p[Rig.J_SH_F], Rig.ARM_F, Rig.ELBOW_F, Rig.STR_AF, near_f)
	ps[Rig.WEAPON_F] = deg - ps[Rig.ARM_F] - ps[Rig.ELBOW_F]
	if both:
		_arm(ps, fist - _lie(deg_to_rad(deg), turn) * grip - _gj.p[Rig.J_SH_B], Rig.ARM_B, Rig.ELBOW_B, Rig.STR_AB, near_b)
	ps[Rig.WEAPON_B] = turn - ps[Rig.ARM_B] - ps[Rig.ELBOW_B]


## One arm from its shoulder to `v`; the elbow bends back, a hand out of reach stretches the arm a little.
static func _arm(ps: PackedFloat32Array, v: Vector2, arm: int, elbow: int, stretch: int, near: float) -> void:
	var full := Rig.L_UPPER + Rig.L_FORE
	var dist := maxf(v.length(), 5.0)
	ps[stretch] = clampf(dist / full - 1.0, 0.0, 0.2)
	var al := acos(clampf(dist / full, 0.0, 1.0))
	var up := rad_to_deg(atan2(v.x, v.y) - al)
	ps[arm] = up + 360.0 * roundf((near - up) / 360.0)
	ps[elbow] = rad_to_deg(al) * 2.0


static func _clip(keys: Array, opts: Dictionary, awake: bool) -> Array:
	var base := STANCE_B if awake else STANCE_A
	var c := Rig.clip(base, keys, opts)
	var near_f := base[Rig.ARM_F]
	var near_b := base[Rig.ARM_B]
	for i in c.size():
		var k: Dictionary = c[i]
		var ps: PackedFloat32Array = k.pose
		var x: float = keys[i].ham[0]
		var y: float = keys[i].ham[1]
		var deg: float = keys[i].ham[2]
		var back: Array = keys[i].back
		var both: bool = back.is_empty() or (awake and not keys[i].has("one"))
		if awake and i == c.size() - 1:
			x = H1[0]
			y = H1[1]
			deg = H1[2]
		elif awake and y < -10.0 and y > -28.0:
			var far := Vector2(x + 10.0, y - 11.0).limit_length(36.0)      # the long handle is drawn back beside
			x = far.x                                                      # the hat, not across his face
			y = far.y
		if not both:
			ps[Rig.ARM_B] = float(back[0])
			ps[Rig.ELBOW_B] = float(back[1])
		_hands(ps, x, y, deg, float(keys[i].turn), both, GRIP_AW if awake else GRIP, near_f, near_b)
		near_f = ps[Rig.ARM_F]
		near_b = ps[Rig.ARM_B]
		k["pose"] = ps
	return c


static func _stance(awake: bool) -> PackedFloat32Array:
	var ps := Rig.pose({"torso": 1, "spine": 4, "head": 1, "legF": 19, "kneeF": 5, "legB": -20, "kneeB": 4, "twist": 1, "armB": B0[0], "elbowB": B0[1]})
	var h := H1 if awake else H0
	_hands(ps, h[0], h[1], h[2], 0.0, awake, GRIP_AW, 0.0, 0.0)
	return ps


static var STANCE_A: PackedFloat32Array = _stance(false)
static var STANCE_B: PackedFloat32Array = _stance(true)
## His run: always on the way to the next thing. Many short quick steps, and the hammer hangs from his hand and takes
## its own step between the other two, like a third leg.
const STEP_K := 1.46
static var RUN_A: Dictionary = Rig.run_style({"lean": 13.0, "arm_swing": 40.0, "elbow": 74.0, "knee": 40.0, "bob": 2.6, "sink": 2.6,
	"spine": 4.0, "sq": 0.05, "twist": 4.0, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})

# --- setting off, pulling up, turning, being struck -----------------------------------------------------------------
# The hammer is posed by run_pose() / idle_pose(): the first three are only his body.

static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 6, "spine": 6, "head": -4, "rootY": 5, "squash": -0.14}},
	{"t": 0.35, "p": {"torso": 13, "spine": 6, "head": -9, "rootY": 0, "squash": 0.05}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## He stops with a hop: both feet leave the floor (idle_pose lifts him: HOP), he comes down on them, and the knees
## take it.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -9, "spine": -5, "head": 6, "rootY": 7, "squash": -0.13}},
	{"t": 0.14, "p": {"torso": -11, "spine": -7, "head": 6, "rootX": 1, "rootY": -1, "squash": 0.09}, "e": "out_quad"},
	{"t": 0.32, "p": {"torso": -3, "spine": -2, "head": 0, "rootX": 3, "rootY": 8, "squash": -0.02}, "e": "out_quad"},
	{"t": 0.50, "p": {"torso": 14, "spine": 9, "head": -8, "rootX": 3, "rootY": 8, "squash": -0.17}, "e": "in_quad"},
	{"t": 0.72, "p": {"torso": -4, "spine": -3, "head": 3, "rootY": -1, "squash": 0.05}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
const HOP := 19.0                 # px, before the pose eases it
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 10, "spine": 7, "head": -9, "rootY": 5, "squash": -0.13}},
	{"t": 0.36, "p": {"torso": 7, "spine": 3, "head": -4, "rootY": -5, "squash": 0.07}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Struck: short and stiff, like everything of his. The hammer flies up and he holds on to the hat; then he is back.
static var M_HURT_B: Array = _clip([
	_k(0.0, [27, 9, 148], [-168, 52], {"torso": -20, "spine": -17, "head": -16, "rootX": -9, "legF": 42, "kneeF": 26, "legB": -20, "kneeB": 30, "squash": -0.05, "headSq": 0.08, "twist": -6}),
	_k(0.24, [25, 3, 160], [-154, 46], {"torso": -24, "spine": -20, "head": -20, "rootX": -11, "legF": 56, "kneeF": 40, "legB": -17, "kneeB": 38, "squash": -0.03, "headSq": 0.05, "twist": -7}, "out_quad"),
	_k(0.56, [23, 20, 84], [-166, 60], {"torso": 21, "spine": 13, "head": -4, "rootX": 3, "legF": 40, "kneeF": 52, "legB": -33, "kneeB": 20, "squash": -0.18}, "in_quad"),
	_k(1.0, H0, B0, {"torso": 3}, "in_out_sine"),
], {"lag": {"head": 0.04}}, false)
static var M_HURT_F: Array = _clip([
	_k(0.0, [27, 16, 66], [-66, 44], {"torso": 25, "spine": 14, "head": 15, "rootX": 9, "legF": 48, "kneeF": 38, "legB": -40, "kneeB": 12, "squash": -0.02, "headSq": 0.08, "twist": 6}),
	_k(0.24, [27, 22, 48], [-92, 40], {"torso": 34, "spine": 21, "head": 12, "rootX": 12, "legF": 56, "kneeF": 58, "legB": -44, "kneeB": 8, "squash": -0.09, "headSq": 0.05, "twist": 7}, "out_quad"),
	_k(0.56, [16, 10, 158], [-20, 90], {"torso": -7, "spine": -5, "head": 6, "rootX": -2, "legF": 28, "kneeF": 12, "legB": -19, "kneeB": 22, "squash": 0.05}, "in_out_quad"),
	_k(1.0, H0, B0, {"torso": 2}, "in_out_sine"),
], {"lag": {"head": 0.04}}, false)


## A key of the opening or the win gesture: the back hand is free even when the hammer is the long one.
static func _one(key: Dictionary) -> Dictionary:
	key["one"] = true
	return key


## The opening: arm out, thumb up, head back: he measures them. Moves the thumb a little, looks again from nearer,
## that will do: a nod, and the hammer comes up into his hand.
const OP_NOD := 0.52
const OP_UP := 0.74
static func _open_keys(awake: bool) -> Array:
	var hang: Array[float] = [6.0, 19.0, 36.0]
	var hang2: Array[float] = [4.0, 17.0, 29.0]
	if awake:
		hang = [4.0, 20.0, 64.0]
		hang2 = [2.0, 20.0, 60.0]
	return _clip([
		_one(_k(0.0, hang, [86, 6], {"torso": -7, "spine": -7, "head": -5, "rootX": -3, "legF": 24, "kneeF": 4, "legB": -17, "kneeB": 10, "squash": 0.02, "twist": 3})),
		_one(_k(0.17, hang2, [91, 5], {"torso": -11, "spine": -9, "head": -9, "rootX": -5, "legF": 25, "kneeF": 3, "legB": -15, "kneeB": 15, "squash": 0.03, "twist": 3}, "in_out_sine")),
		_one(_k(0.27, hang2, [93, 3], {"torso": -11, "spine": -9, "head": -10, "rootX": -5, "legF": 25, "kneeF": 3, "legB": -15, "kneeB": 15, "squash": 0.03, "twist": 3})),
		_one(_k(0.37, hang, [80, 26], {"torso": 9, "spine": 7, "head": 3, "rootX": 4, "legF": 30, "kneeF": 24, "legB": -25, "kneeB": 3, "squash": -0.06, "twist": 4}, "in_out_quad")),
		_one(_k(0.45, hang, [81, 25], {"torso": 10, "spine": 8, "head": 2, "rootX": 4, "legF": 30, "kneeF": 25, "legB": -25, "kneeB": 3, "squash": -0.06, "twist": 4})),
		_one(_k(OP_NOD, hang, [58, 60], {"torso": 6, "spine": 9, "head": 19, "rootX": 2, "legF": 28, "kneeF": 22, "legB": -23, "kneeB": 6, "squash": -0.10}, "in_out_quad")),
		_one(_k(0.62, [12, 15 if awake else 20, 62], [4, 60], {"torso": 13, "spine": 9, "head": -3, "rootX": 1, "legF": 34, "kneeF": 40, "legB": -26, "kneeB": 20, "squash": -0.15}, "in_out_quad")),
		_one(_k(OP_UP, [18, 4, 168], [-52, 60], {"torso": -7, "spine": -7, "head": 4, "rootX": -2, "legF": 22, "kneeF": 2, "legB": -20, "kneeB": 3, "squash": 0.09}, "in_quad", 1)),
		_k(0.86, [22, 23, 106], B0, {"torso": 7, "spine": 7, "head": -1, "rootX": 1, "legF": 28, "kneeF": 26, "legB": -24, "kneeB": 13, "squash": -0.09}, "in_out_quad"),
		_k(1.0, H0, B0, {}, "in_out_sine"),
	], {"lag": {"head": 0.03}}, awake)


static var C_OPEN: Array = _open_keys(false)
static var C_OPEN_AW: Array = _open_keys(true)


## The win gesture: he holds the hammer up to his mouth, breathes in, blows the sawdust off the head of it, and lets
## it go round once in his hand.
const W_BLOW := 0.42
const W_SPIN := 0.64
const W_ROUND := 0.86
static func _win_keys(awake: bool) -> Array:
	var up: Array[float] = [23.0, 24.0, 152.0]
	var near: Array[float] = [20.0, 21.0, 152.0]
	var off: Array[float] = [28.0, 25.0, 147.0]
	if awake:
		up = [19.0, 28.0, 132.0]
		near = [16.0, 27.0, 132.0]
		off = [22.0, 29.0, 130.0]
	var hip := [-46, 98]
	return _clip([
		_one(_k(0.0, H1 if awake else H0, [-30, 70], {"torso": 3, "squash": -0.02})),
		_one(_k(0.10, [18, 25, 132], [-34, 80], {"torso": 10, "spine": 8, "head": 5, "legF": 27, "kneeF": 24, "legB": -23, "kneeB": 13, "squash": -0.12}, "out_quad", 0, 60)),
		_one(_k(0.24, up, hip, {"torso": -4, "spine": -4, "head": 2, "rootX": -2, "legF": 20, "kneeF": 3, "legB": -19, "kneeB": 5, "squash": 0.05}, "in_out_quad", 0, 180)),
		_one(_k(0.36, near, hip, {"torso": -11, "spine": -11, "head": -7, "rootX": -4, "legF": 22, "kneeF": 2, "legB": -16, "kneeB": 9, "squash": 0.10, "headSq": -0.05}, "in_out_sine", 0, 180)),
		_one(_k(W_BLOW + 0.02, off, hip, {"torso": 10, "spine": 12, "head": 6, "rootX": 2, "legF": 25, "kneeF": 12, "legB": -23, "kneeB": 5, "squash": -0.07, "headSq": 0.05}, "in_quad", 0, 180)),
		_one(_k(0.58, off, hip, {"torso": 7, "spine": 9, "head": 4, "rootX": 1, "legF": 24, "kneeF": 9, "legB": -22, "kneeB": 5, "squash": -0.04}, "out_quad", 0, 180)),
		_one(_k(W_SPIN, [24, 21, 142], hip, {"torso": 9, "spine": 7, "head": 1, "rootX": 1, "legF": 27, "kneeF": 20, "legB": -23, "kneeB": 8, "squash": -0.09}, "in_out_quad", 0, 180)),
		_one(_k(W_ROUND, [28, 9, 494], hip, {"torso": -3, "spine": -4, "head": 3, "rootX": 0, "legF": 20, "kneeF": 2, "legB": -20, "kneeB": 3, "squash": 0.06}, "in_out_sine", 0, 0)),
		_one(_k(W_ROUND + 0.00001, [28, 9, 134], hip, {"torso": -3, "spine": -4, "head": 3, "rootX": 0, "legF": 20, "kneeF": 2, "legB": -20, "kneeB": 3, "squash": 0.06})),
		_k(0.93, [21, 21, 112], B0, {"torso": 4, "spine": 5, "head": 0, "legF": 23, "kneeF": 14, "legB": -22, "kneeB": 8, "squash": -0.05}, "in_out_quad"),
		_k(1.0, H0, B0, {}, "in_out_sine"),
	], {"lag": {"head": 0.03}}, awake)


static var C_WIN: Array = _win_keys(false)
static var C_WIN_AW: Array = _win_keys(true)

## 1. A short blow down: up beside the hat, and the weight of the body falls in after it.
static var K_DOWN: Array = [
	_k(0.0, [13, -2, 192], [18, 50], {"torso": -5, "spine": -4, "twist": -3, "squash": -0.05, "rootX": -3, "head": 3, "legF": 28, "kneeF": 6, "legB": -20, "kneeB": 20}),
	_k(0.16, [3, -15, 226], [46, 44], {"torso": -13, "spine": -10, "twist": -6, "hips": 2, "squash": -0.09, "rootX": -8, "head": 7, "legF": 36, "kneeF": 4, "legB": -15, "kneeB": 34}, "out_quad"),
	_k(0.275, [0, -17, 240], [52, 40], {"torso": -16, "spine": -12, "twist": -7, "hips": 3, "squash": -0.11, "rootX": -10, "head": 9, "legF": 38, "kneeF": 4, "legB": -14, "kneeB": 38}),
	_k(0.31, [16, -18, 204], [20, 56], {"torso": 6, "spine": -4, "twist": 0, "squash": -0.04, "rootX": 5, "head": 1, "legF": 58, "kneeF": 58, "legB": -26, "kneeB": 8}, "in_quad"),
	_k(0.36, [31, 4, 60], [-56, 34], {"torso": 30, "spine": 17, "twist": 9, "hips": -4, "squash": -0.07, "rootX": 11, "head": -14, "legF": 54, "kneeF": 40, "legB": -42, "kneeB": 0}, "in_cubic", 1),
	_k(0.46, [29, 10, 76], [-60, 32], {"torso": 33, "spine": 18, "twist": 9, "hips": -4, "squash": -0.10, "rootX": 11, "head": -15, "legF": 54, "kneeF": 42, "legB": -42, "kneeB": 0}, "out_quad", 1),
	_k(0.60, [26, 8, 104], [-34, 50], {"torso": 20, "spine": 8, "twist": 5, "hips": -1, "squash": -0.01, "rootX": 8, "head": -7, "legF": 46, "kneeF": 40, "legB": -34, "kneeB": 0}, "out_back"),
	_k(0.79, [22, 16, 118], [-36, 78], {"torso": 8, "spine": 5, "twist": 2, "squash": 0.0, "rootX": 4, "head": -1, "legF": 34, "kneeF": 26, "legB": -26, "kneeB": 1}, "in_out_quad"),
	_k(1.0, H0, B0, {"torso": 3, "rootX": 1}, "settle"),
]

## 2. Round the side: he turns away from them with the hammer behind his hip and swings it flat across his front.
static var K_SIDE: Array = [
	_k(0.0, [14, 13, 62], [30, 60], {"torso": 14, "spine": 8, "twist": 5, "squash": -0.07, "rootX": 2, "head": -1, "legF": 40, "kneeF": 38, "legB": -32, "kneeB": 2}, "linear", 0, 320),
	_k(0.17, [-13, 15, -80], [62, 48], {"torso": 18, "spine": 9, "twist": -8, "hips": 4, "squash": -0.15, "rootX": -5, "head": -6, "legF": 52, "kneeF": 60, "legB": -37, "kneeB": 15}, "out_quad", 0, 360),
	_k(0.30, [-18, 16, -100], [68, 44], {"torso": 19, "spine": 9, "twist": -10, "hips": 5, "squash": -0.18, "rootX": -8, "head": -6, "legF": 54, "kneeF": 64, "legB": -37, "kneeB": 19}, "linear", 0, 360),
	_k(0.335, [-8, 16, -72], [40, 60], {"torso": 20, "spine": 6, "twist": -4, "squash": -0.11, "rootX": 5, "head": -5, "legF": 62, "kneeF": 58, "legB": -37, "kneeB": 6}, "in_quad", 0, 360),
	_k(0.385, [33, 5, 104], [-58, 30], {"torso": 20, "spine": 10, "twist": 10, "hips": -5, "squash": -0.13, "rootX": 14, "head": -10, "legF": 60, "kneeF": 58, "legB": -48, "kneeB": 0}, "in_cubic", 1, 360),
	_k(0.49, [32, -2, 134], [-66, 28], {"torso": 12, "spine": 2, "twist": 12, "hips": -5, "squash": -0.11, "rootX": 14, "head": -6, "legF": 60, "kneeF": 57, "legB": -48, "kneeB": 0}, "out_quad", 1, 360),
	_k(0.64, [28, 0, 142], [-44, 50], {"torso": -2, "spine": -6, "twist": 7, "squash": 0.0, "rootX": 8, "head": 1, "legF": 48, "kneeF": 44, "legB": -36, "kneeB": 0}, "out_back", 0, 50),
	_k(0.82, [24, 12, 130], [-38, 80], {"torso": -1, "spine": 0, "twist": 3, "squash": -0.02, "rootX": 4, "head": 1, "legF": 34, "kneeF": 24, "legB": -27, "kneeB": 3}, "in_out_quad"),
	_k(1.0, H0, B0, {"torso": 2}, "settle"),
]

## 3. Both hands: the hammer far back over the shoulder, up on his toes, and down on the nail with all of him.
static var K_NAIL: Array = [
	_k(0.0, [19, -6, 190], [], {"torso": 8, "spine": 6, "squash": -0.10, "rootX": -2, "head": 0, "legF": 36, "kneeF": 40, "legB": -26, "kneeB": 26}),
	_k(0.18, [11, -32, 226], [], {"torso": -9, "spine": -12, "twist": -5, "hips": 2, "squash": 0.12, "rootX": -5, "rootY": -4, "head": 6, "legF": 22, "kneeF": 4, "legB": -19, "kneeB": 4}, "out_quad"),
	_k(0.34, [2, -31, 276], [], {"torso": -20, "spine": -20, "twist": -7, "hips": 4, "squash": 0.12, "rootX": -9, "rootY": -5, "head": 11, "legF": 27, "kneeF": 2, "legB": -15, "kneeB": 8}, "in_out_sine"),
	_k(0.385, [17, -33, 216], [], {"torso": 0, "spine": -10, "twist": -2, "squash": 0.08, "rootX": 5, "rootY": -5, "head": 4, "legF": 56, "kneeF": 58, "legB": -24, "kneeB": 6}, "in_quad"),
	_k(0.44, [30, 15, 72], [], {"torso": 42, "spine": 23, "twist": 9, "hips": -6, "squash": -0.09, "rootX": 16, "head": -20, "legF": 54, "kneeF": 56, "legB": -42, "kneeB": 0}, "in_cubic", 1),
	_k(0.56, [28, 15, 92], [], {"torso": 44, "spine": 24, "twist": 9, "hips": -6, "squash": -0.11, "rootX": 16, "head": -21, "legF": 54, "kneeF": 57, "legB": -42, "kneeB": 0}, "out_quad", 1),
	_k(0.69, [25, 14, 108], [], {"torso": 31, "spine": 14, "twist": 6, "squash": -0.04, "rootX": 11, "head": -11, "legF": 51, "kneeF": 58, "legB": -40, "kneeB": 0}, "out_back"),
	_k(0.84, [23, 15, 122], [-20, 70], {"torso": 11, "spine": 5, "twist": 2, "squash": 0.01, "rootX": 5, "head": 0, "legF": 37, "kneeF": 32, "legB": -29, "kneeB": 1}, "in_out_quad"),
	_k(1.0, H0, B0, {"torso": 4, "rootX": 1}, "settle"),
]

## 못 발사대: three blows, each from higher up: on the legs, on the hopper, and with both hands on the whole of it.
static var K_BUILD: Array = [
	_k(0.0, [16, -8, 200], [30, 46], {"torso": 12, "spine": 8, "squash": -0.10, "rootX": -3, "head": 2, "legF": 48, "kneeF": 56, "legB": -30, "kneeB": 30}),
	_k(0.12, [8, -20, 226], [44, 40], {"torso": 2, "spine": -2, "twist": -5, "squash": -0.08, "rootX": -5, "head": 4, "legF": 48, "kneeF": 56, "legB": -30, "kneeB": 36}, "out_quad"),
	_k(0.18, [15, -16, 200], [30, 46], {"torso": 16, "spine": 4, "squash": -0.10, "rootX": 0, "head": 0, "legF": 54, "kneeF": 66, "legB": -34, "kneeB": 24}, "in_quad"),
	_k(0.23, [22, 20, 70], [-40, 50], {"torso": 40, "spine": 24, "twist": 8, "squash": -0.20, "rootX": 6, "head": -14, "legF": 58, "kneeF": 80, "legB": -44, "kneeB": 6}, "in_cubic", 1),
	_k(0.285, [22, 14, 92], [-40, 52], {"torso": 36, "spine": 20, "twist": 7, "squash": -0.15, "rootX": 6, "head": -13, "legF": 56, "kneeF": 74, "legB": -42, "kneeB": 6}, "out_quad"),
	_k(0.37, [8, -22, 222], [40, 44], {"torso": -2, "spine": -8, "twist": -6, "squash": 0.02, "rootX": -2, "head": 6, "legF": 40, "kneeF": 36, "legB": -28, "kneeB": 18}, "out_quad"),
	_k(0.41, [16, -20, 200], [26, 50], {"torso": 10, "spine": -2, "squash": 0.0, "rootX": 2, "head": 2, "legF": 46, "kneeF": 44, "legB": -32, "kneeB": 8}, "in_quad"),
	_k(0.46, [27, 2, 72], [-44, 48], {"torso": 28, "spine": 16, "twist": 8, "squash": -0.09, "rootX": 7, "head": -10, "legF": 50, "kneeF": 54, "legB": -40, "kneeB": 0}, "in_cubic", 1),
	_k(0.515, [26, -2, 94], [-40, 50], {"torso": 25, "spine": 13, "twist": 7, "squash": -0.06, "rootX": 7, "head": -9, "legF": 48, "kneeF": 50, "legB": -39, "kneeB": 0}, "out_quad"),
	_k(0.64, [5, -33, 256], [], {"torso": -16, "spine": -17, "twist": -7, "hips": 4, "squash": 0.13, "rootX": -5, "rootY": -5, "head": 9, "legF": 26, "kneeF": 4, "legB": -17, "kneeB": 8}, "out_quad"),
	_k(0.69, [6, -33, 262], [], {"torso": -17, "spine": -18, "twist": -7, "hips": 4, "squash": 0.13, "rootX": -5, "rootY": -5, "head": 10, "legF": 26, "kneeF": 4, "legB": -17, "kneeB": 8}),
	_k(0.725, [17, -33, 212], [], {"torso": 2, "spine": -8, "twist": -2, "squash": 0.08, "rootX": 3, "rootY": -4, "head": 4, "legF": 46, "kneeF": 44, "legB": -24, "kneeB": 6}, "in_quad"),
	_k(0.77, [29, 0, 70], [], {"torso": 32, "spine": 18, "twist": 9, "hips": -5, "squash": -0.12, "rootX": 9, "head": -14, "legF": 54, "kneeF": 60, "legB": -44, "kneeB": 0}, "in_cubic", 1),
	_k(0.85, [28, 1, 90], [], {"torso": 32, "spine": 18, "twist": 9, "hips": -5, "squash": -0.11, "rootX": 9, "head": -14, "legF": 54, "kneeF": 59, "legB": -44, "kneeB": 0}, "out_quad"),
	_k(0.93, [23, 14, 118], [-24, 66], {"torso": 14, "spine": 7, "twist": 3, "squash": 0.01, "rootX": 5, "head": -3, "legF": 38, "kneeF": 34, "legB": -31, "kneeB": 0}, "in_out_quad"),
	_k(1.0, H0, B0, {"torso": 5, "rootX": 2, "legF": 25, "kneeF": 12, "legB": -23, "kneeB": 4}, "out_quad"),
]

const DOWN_ALL := {"torso": 45, "spine": 25, "twist": 9, "hips": -6, "squash": -0.12, "rootX": 14, "head": -22, "legF": 55, "kneeF": 60, "legB": -43, "kneeB": 0}

## The awakening: he throws the hammer up, looks after it while the hat gets its strap, catches a longer one with
## both hands, is pulled down by its weight, and brings it down.
static var K_CINE: Array = [
	_k(0.0, [15, 12, 120], [20, 40], {"torso": 8, "spine": 6, "squash": -0.06, "head": 2, "legF": 32, "kneeF": 30, "legB": -26, "kneeB": 12}),
	_k(0.09, [17, 24, 74], [10, 40], {"torso": 20, "spine": 14, "squash": -0.18, "head": -2, "legF": 50, "kneeF": 66, "legB": -34, "kneeB": 26}, "out_quad"),
	_k(CINE_T_THROW, [15, -31, 178], [-30, 30], {"torso": -8, "spine": -12, "squash": 0.16, "rootY": -5, "head": -8, "legF": 22, "kneeF": 2, "legB": -22, "kneeB": 2}, "in_cubic", 1),
	_k(0.22, [17, -30, 184], [-20, 60], {"torso": -10, "spine": -12, "squash": 0.08, "rootY": -2, "head": -14, "legF": 22, "kneeF": 3, "legB": -21, "kneeB": 3}, "out_quad"),
	_k(CINE_T_GROW, [18, -8, 190], [-40, 128], {"torso": -4, "spine": -4, "squash": -0.02, "head": -18, "legF": 25, "kneeF": 14, "legB": -23, "kneeB": 8}, "in_out_quad"),
	_k(0.42, [17, -30, 180], [152, 20], {"torso": -8, "spine": -10, "squash": 0.08, "rootY": -2, "head": -14, "legF": 22, "kneeF": 4, "legB": -21, "kneeB": 4}, "in_out_quad"),
	_k(CINE_T_CATCH, [18, -28, 172], [], {"torso": -4, "spine": -8, "squash": 0.04, "head": -10, "legF": 26, "kneeF": 16, "legB": -23, "kneeB": 10}, "in_quad"),
	_k(0.53, [22, 10, 146], [], {"torso": 16, "spine": 12, "squash": -0.18, "rootX": 3, "head": 4, "legF": 46, "kneeF": 60, "legB": -34, "kneeB": 26}, "out_quad"),
	_k(0.60, [11, -32, 220], [], {"torso": -10, "spine": -13, "twist": -5, "squash": 0.14, "rootX": -5, "rootY": -5, "head": 6, "legF": 23, "kneeF": 4, "legB": -19, "kneeB": 4}, "in_out_quad"),
	_k(0.67, [4, -33, 268], [], {"torso": -21, "spine": -20, "twist": -7, "hips": 4, "squash": 0.14, "rootX": -9, "rootY": -5, "head": 11, "legF": 27, "kneeF": 2, "legB": -15, "kneeB": 8}, "in_out_sine"),
	_k(0.695, [17, -33, 214], [], {"torso": 0, "spine": -10, "twist": -2, "squash": 0.08, "rootX": 5, "rootY": -5, "head": 4, "legF": 56, "kneeF": 58, "legB": -24, "kneeB": 6}, "in_quad"),
	_k(CINE_T_SLAM, [30, 15, 52], [], DOWN_ALL, "in_cubic", 1),
	_k(CINE_T_SLAM + 0.024, [29, 15, 76], [], DOWN_ALL, "out_quad", 1),
	_k(0.83, [28, 15, 88], [], DOWN_ALL, "out_quad", 1),
	_k(0.91, [24, 14, 110], [], {"torso": 28, "spine": 13, "twist": 5, "squash": -0.03, "rootX": 9, "head": -10, "legF": 48, "kneeF": 54, "legB": -38, "kneeB": 0}, "out_back"),
	_k(1.0, H0, B0, {"torso": 4, "rootX": 1}, "in_out_quad"),
]

static var CLIPS: Array = [
	_clip(K_DOWN, {"lag": {"head": 0.03}}, false), _clip(K_SIDE, {"lag": {"head": 0.03}}, false), _clip(K_NAIL, {"lag": {"head": 0.025}}, false),
	_clip(K_BUILD, {"lag": {"head": 0.015}}, false),
]
static var CLIPS_AW: Array = [
	_clip(K_DOWN, {"lag": {"head": 0.03}}, true), _clip(K_SIDE, {"lag": {"head": 0.03}}, true), _clip(K_NAIL, {"lag": {"head": 0.025}}, true),
	_clip(K_BUILD, {"lag": {"head": 0.015}}, true),
]
static var C_CINE: Array = _cine_clip()


## The throw is one-handed, what comes down is for both hands: the end of the awakened stance.
static func _cine_clip() -> Array:
	var c := _clip(K_CINE, {}, false)
	var last: Dictionary = c[c.size() - 1]
	var end := STANCE_B.duplicate()
	last["pose"] = end
	return c

## The colour of his hits (Player.job_accent).
var accent: Color = Pal.CARP

var _acts: Array[Dictionary] = []
var _acts_aw: Array[Dictionary] = []
var _act_build: Dictionary = {}
var _act_build_aw: Dictionary = {}
var _look_awake: bool = false

# his launchers, oldest first (freed by the world with the rest of a stage: see _prune), and the nails in the air
var _guns: Array = []
var _made: int = 0                         # how many he has built: each is made of something else
var _nails: Node2D = null
var _guard_until: float = -1.0
var _put := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])      # a resumed run: x, y, seconds given, seconds left of each

# the arm the drawing borrows for a moment (_hold), and how the hammer lies on the frame being drawn
var _was_el: Vector2 = Vector2.ZERO
var _was_ha: Vector2 = Vector2.ZERO
var _was_bow: float = 0.0
var _held: bool = false
var _bx: Vector2 = Vector2.RIGHT
var _by: Vector2 = Vector2.DOWN

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _is_leg: bool = false
var _leg_n: int = 0
var _leg_sid: int = -1            # the swing that carries the nail: kept until it has landed
var _leg_fan_n: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"carp"
	name = "목수"
	title = "망치로 뚝딱"
	tags = "근접 / 만들기 / 튼튼함"
	tagline = "못 발사대를 뚝딱 짓고, 그 옆에서 같이 싸운다."
	glyph = "목"
	base_stats = {"max_hp": 152.0, "atk": 10.0, "aspd": 0.95, "move": 254.0, "def": 0.3, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "못 발사대"
	skill_icon = &"carp_gun"
	skill_cd = SK_CD
	combo_len = 3
	aim_range = 160.0
	engage_range = 108.0
	stance = STANCE_A
	run_style = RUN_A
	moves = {&"start": [M_START, 0.18], &"stop": [M_STOP, 0.42], &"turn": [M_TURN, 0.24], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.75, "accel": 1.2, "stop": 1.2}
	awake_gain = {"max_hp": 62.0, "atk": 0.50, "aspd": 0.10}
	awaken_name = "목수 대장"
	awaken_title = "목수 각성"
	awaken_tagline = "망치가 길어지고, 발사대를 두 대까지 세운다."
	_acts = _build_basics(CLIPS)
	_acts_aw = _build_basics(CLIPS_AW)
	_act_build = _build_skill(CLIPS[3])
	_act_build_aw = _build_skill(CLIPS_AW[3])


func _build_basics(clips: Array) -> Array[Dictionary]:
	return [
		{
			"id": &"carp_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": clips[0], "move": 0.85, "cancel": 0.64, "blend": 0.034,
			"aim_pose": 0.55, "aim_back": 0.0, "strike_t": STRIKE[0], "lunge": {"from": 0.285, "to": STRIKE[0] - 0.01, "dist": 30.0, "stop": 40.0},
			"events": [{"t": STRIKE[0] - 0.06, "fn": _snd_swing}, {"t": STRIKE[0], "fn": _down_hit}],
		},
		{
			"id": &"carp_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": clips[1], "move": 0.85, "cancel": 0.65, "blend": 0.05,
			"aim_pose": 0.5, "aim_back": 0.0, "strike_t": STRIKE[1], "lunge": {"from": 0.31, "to": STRIKE[1], "dist": 24.0, "stop": 40.0},
			"events": [{"t": STRIKE[1] - 0.06, "fn": _snd_swing}, {"t": STRIKE[1], "fn": _side_hit}],
		},
		{
			"id": &"carp_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": clips[2], "move": 0.8, "cancel": 0.72, "blend": 0.05,
			"aim_pose": 0.3, "aim_back": 0.0, "strike_t": STRIKE[2], "lunge": {"from": 0.36, "to": STRIKE[2] - 0.01, "dist": 38.0, "stop": 42.0},
			"events": [{"t": STRIKE[2] - 0.07, "fn": _snd_swing}, {"t": STRIKE[2], "fn": _nail_hit}],
		},
	]


## (The blows themselves are on the clock of the launcher: carp_gun.gd, T = 0.23, 0.46 and 0.77 of this.)
func _build_skill(clip: Array) -> Dictionary:
	return {
		"id": &"carp_gun", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": clip, "move": 0.0, "legs": false, "aim": "keep",
		"aim_pose": 0.0, "armor": [0.0, 0.84], "cancel": 0.86, "blend": 0.034, "strike_t": 0.77, "on_start": _build_start, "on_end": _build_end, "events": [],
		"strikes": [],                       # (what he builds is kept itself, finished: _gun_read)
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_guns.clear()
	_guard_until = -1.0
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"kill", _on_kill, &"job")
	p.on(&"stage_start", _on_stage_start, &"job")
	p.on(&"stage_clear", _on_stage_clear, &"job")
	_keep_guns(p)


func basic(_p: Player, step: int) -> Dictionary:
	return (_acts_aw if awakened else _acts)[clampi(step, 0, 2)]


## (He may build with nobody there yet: that is what a carpenter does before they come.)
func skill(_p: Player) -> Dictionary:
	return _act_build_aw if awakened else _act_build


func win_clip() -> Dictionary:
	return win(&"carp_win", C_WIN_AW if _awake() else C_WIN, 0.78, [0.34, 0.60], {"events": [{"t": W_BLOW, "fn": _win_blow}, {"t": W_SPIN + 0.04, "fn": _win_spin}]})


func open_clip() -> Dictionary:
	return open_move(&"carp_open", C_OPEN_AW if _awake() else C_OPEN, 0.95, {"events": [{"t": OP_UP - 0.08, "fn": _win_spin}]})


func _win_spin(_p: Player) -> void:
	Sfx.play(&"dash", 0.2, 1.3)


# pulling up: the hammer goes on, up in front of him while he is in the air, and drops into its place with him
static var STOP_U := PackedFloat32Array([0.0, 0.30, 0.52, 0.72, 1.0])
static var STOP_X := PackedFloat32Array([12.0, 27.0, 22.0, 20.0, 20.0])
static var STOP_Y := PackedFloat32Array([16.0, 3.0, 24.0, 19.0, 21.0])
static var STOP_D := PackedFloat32Array([46.0, 152.0, 92.0, 128.0, 122.0])


## Where he carries it when he does nothing else. Now and then he knocks on his hat, twice: it holds. (With the long
## hammer he has no hand free for that: he lets it bounce once.)
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	var awake := _awake()
	Rig.idle(out, STANCE_B if awake else stance, time, 1.0)
	var h := H1 if awake else H0
	var st := p.stop_frac() if p != null else -1.0
	if st >= 0.0:
		_hands(out, Rig.keyed(STOP_U, STOP_X, st) + h[0] - H0[0], Rig.keyed(STOP_U, STOP_Y, st) + h[1] - H0[1], Rig.keyed(STOP_U, STOP_D, st), 0.0, awake,
			GRIP_AW, stance[Rig.ARM_F], stance[Rig.ARM_B])
		out[Rig.ROOT_Y] -= HOP * maxf(0.0, sin(PI * clampf((st - 0.06) / 0.40, 0.0, 1.0)))
		if not awake:
			var away := 1.0 - st
			out[Rig.ARM_B] = lerpf(out[Rig.ARM_B], -78.0, away * away)
			out[Rig.ELBOW_B] = lerpf(out[Rig.ELBOW_B], 40.0, away * away)
			out[Rig.WEAPON_B] = -out[Rig.ARM_B] - out[Rig.ELBOW_B]
		return
	var y := h[1] + 0.5 * sin(time * 2.1 + 0.6)
	var deg := h[2] + 1.2 * sin(time * 2.1)
	var u := fposmod(time + 2.2, 4.4)
	if awake:
		u /= 0.6
		if u < 1.0:
			var up := sin(u * PI) * (1.0 - 0.3 * u)
			y -= 5.0 * up
			deg += 12.0 * sin(u * TAU) * (1.0 - u)
			out[Rig.TORSO] -= 2.0 * up
			out[Rig.SQUASH] += 0.02 * sin(u * TAU)
	elif u < 0.9:
		u /= 0.9
		var there := smoothstep(0.0, 0.26, u) * (1.0 - smoothstep(0.74, 1.0, u))
		var knock := maxf(0.0, sin((u - 0.26) / 0.48 * TAU * 2.0 - PI * 0.5)) if u > 0.26 and u < 0.74 else 0.0
		out[Rig.ARM_B] = lerpf(out[Rig.ARM_B], -174.0 - 5.0 * knock, there)
		out[Rig.ELBOW_B] = lerpf(out[Rig.ELBOW_B], 48.0 + 22.0 * knock, there)
		out[Rig.HEAD] += there * 4.0 + 3.0 * knock
		out[Rig.SPINE] -= 3.0 * there
		out[Rig.SQUASH] -= 0.025 * knock
		y += 2.0 * there
	_hands(out, h[0], y, deg, 0.0, awake, GRIP_AW, stance[Rig.ARM_F], stance[Rig.ARM_B])


## The hammer hangs from his hand and steps along: forward between the two feet, back between the two feet.
func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * STEP_K
	Rig.run(out, stance, ph, run_style)
	var awake := _awake()
	var s1 := sin(ph + 2.0)
	var s2 := sin(ph + 1.4)                     # (its head comes after his fist)
	var up := absf(cos(ph + 2.0))
	var x := 12.0 + 8.0 * s1
	var deg := 34.0 + 36.0 * s2
	var y := 18.0 - 1.5 * up + 8.0 * (1.0 - cos(deg_to_rad(deg)))      # (upright its head just clears the floor)
	if awake:
		x = 16.0 + 5.0 * s1
		y = 13.0 - 2.0 * up
		deg = 75.0 + 15.0 * s2
	if p != null:
		# setting off, turning: he still has it up in front of him, and it falls into step
		var u := maxf(p.start_frac(), p.turn_frac())
		if u >= 0.0:
			var h := H1 if awake else H0
			var late := (1.0 - u) * (1.0 - u)
			x = lerpf(x, h[0], late)
			y = lerpf(y, h[1], late)
			deg = lerpf(deg, h[2] + 24.0, late)
	_hands(out, x, y, deg, 0.0, awake, GRIP_AW, stance[Rig.ARM_F], 0.0)


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("망치 세 번", "두 번 치고, 땅에 못을 박아 둘레의 적을 기절시킨다.",
			[["첫째", MULT[0], "b1"], ["둘째", MULT[1], "b2"], ["못 박기", MULT[2], "b3"]], [["닿는 거리", share(REACH[0])], ["못 박기의 기절", sec(NAIL_STUN)]]),
		fact("특성", "고쳐 쓰기", "발사대 곁에서 평타를 맞히면 발사대가 더 오래 버티고 잠깐 빨리 쏜다.",
			[["한 번 맞히면", "+" + sec(MEND), "t_mend"], ["늘어나는 시간", "모두 %s까지" % sec(MEND_MAX)], ["빨리 쏘기", "%s배, %s" % [num(HURRY), sec(HURRY_T)]], ["곁이라는 거리", share(NEAR)]]),
		fact("스킬", skill_label, "못 발사대를 뚝딱 세운다. 스스로 가까운 적에게 못을 쏜다. 그동안 나는 따로 움직인다.",
			[["못 하나", pct(GUN_MULT), "t_nail"], ["쏘는 간격", sec(GUN_EVERY)], ["버티는 시간", sec(GUN_T), "t_gun"], ["못이 닿는 거리", share(GUN_RANGE)], ["쿨타임", sec(skill_cd), "cd"]]),
		fact("각성", awaken_name, "망치가 길어지고, 발사대를 두 대까지 세운다. 다 지으면 둘레의 적을 친다.",
			gain_nums(awake_gain, awake_heal) + [["망치가 닿는 거리", num(AWAKE_REACH) + "배"], ["지으며 치는 피해", pct(WAKE_MULT)], ["그 넓이", share(WAKE_R)]]),
		fact("강점", "", "발사대가 쉬지 않고 쏜다. 내가 도망 다니는 동안에도 싸움이 이어진다."),
		fact("약점", "", "발사대가 없으면 평범하다. 발사대에서 멀어지면 고쳐 쓸 수도 없다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 세 번째에 못을 박아 %s 기절시킨다" % sec(NAIL_STUN), "특성 · 고쳐 쓰기: 발사대 곁에서 치면 오래 버틴다", "스킬 · 못 발사대: %s 동안 못을 쏜다. 한 발 %s" % [sec(GUN_T), pct(GUN_MULT)]]


func awaken_lines() -> Array[String]:
	return ["못 발사대를 두 대까지 세운다", "발사대를 지으면 주변 적에게 %s 피해" % pct(WAKE_MULT), "망치가 길어져 더 멀리 닿는다"]


# --- the launchers ---------------------------------------------------------------------------------------------

func _on_stage_start(_stage: int) -> void:
	for g: Variant in _guns:
		if is_instance_valid(g):
			g.dead = true
	_guns.clear()
	_guard_until = -1.0


## The round is won: they come apart, without a bang.
func _on_stage_clear(_stage: int) -> void:
	for g: Variant in _guns:
		if is_instance_valid(g):
			g.fold_up()
	_guns.clear()


## Forget the ones that are gone (the world frees them with the rest of a stage).
func _prune() -> void:
	for i in range(_guns.size() - 1, -1, -1):
		var g: Variant = _guns[i]
		if not is_instance_valid(g) or not g.alive():
			_guns.remove_at(i)


func guns() -> int:
	_prune()
	return _guns.size()


func gun(i: int) -> Node2D:
	_prune()
	return _guns[i] if i < _guns.size() else null


## Is he close enough to one of them to work on it?
func _near(p: Player) -> bool:
	_prune()
	var r := NEAR * p.area()
	for g: Variant in _guns:
		if g.position.distance_squared_to(p.position) <= r * r:
			return true
	return false


func _stay() -> float:
	return LEG_GUN_T if _is_leg else GUN_T + (TR_STAY if has_trait(&"stay") else 0.0)


## A new one on the floor beside him. The oldest makes room for it.
func _place(p: Player, at: Vector2, side: float) -> Node2D:
	_prune()
	while _guns.size() >= (2 if awakened else 1):
		_guns.pop_front().fold_up()
	var g := Gun.new()
	g.position = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD)
	g.side = side
	g.face = Vector2(side, 0.0)
	g.want = g.face
	g.full = _stay()
	g.left = g.full
	g.every = GUN_EVERY
	g.hurry = HURRY
	g.by_itself = _is_leg
	g.make = _made % 3
	_made += 1
	g.on_blow = _on_blow
	g.on_shoot = _on_shoot
	g.on_end = _on_gun_end
	p.world.add_extra(g)
	_guns.append(g)
	return g


## He builds it at his back: on the side away from the nearest of them, if there is room.
func _build_start(p: Player) -> void:
	var side := float(p.facing)
	var e := p.world.nearest_enemy(p.position)
	if e != null and absf(e.position.x - p.position.x) > 12.0:
		side = -signf(e.position.x - p.position.x)
	var x := p.position.x + side * SK_AHEAD
	if x < Cfg.ARENA.position.x + Cfg.ARENA_PAD or x > Cfg.ARENA.end.x - Cfg.ARENA_PAD:
		side = -side
	p.vel = Vector2.ZERO
	p.aim = Vector2(side, 0.0)
	p.face_dir(p.aim)
	_place(p, p.position + Vector2(side * SK_AHEAD, -6.0), side)
	_guard_until = G.t + Gun.T[2] + TR_GUARD_T
	Sfx.play(&"swing_heavy", 0.5, 1.2)


## Done: he turns his back on it, to where they come from.
func _build_end(p: Player, interrupted: bool) -> void:
	if interrupted or p.dead or p.world.nearest_enemy(p.position, GUN_RANGE) == null:
		return
	p.aim = Vector2(-p.aim.x, 0.0)
	p.face_dir(p.aim)


func _on_blow(i: int, me: Node2D) -> void:
	var p := G.player
	if p == null:
		return
	_fx_blow(me, i)
	if i == 2 and awakened and not _is_leg and not p.dead:
		var r := WAKE_R * p.area()
		_fx_wake(me.position, r)
		var h := Hit.make(&"skill", WAKE_MULT, &"skill").with_tag(&"carp_wake").with_origin(me.position).with_knock(WAKE_KNOCK, 20.0).with_accent(Pal.CARP)
		h.cast_id = p.cast_id
		p.world.strike_circle(me.position, r, h)


func _on_shoot(me: Node2D) -> bool:
	var p := G.player
	if p == null or p.dead:
		return false
	var e := p.world.nearest_enemy(me.position, GUN_RANGE)
	if e == null:
		return false
	var from := me.position
	var d := e.position - from
	d = d.normalized() if d.length_squared() > 4.0 else Vector2(me.side, 0.0)
	me.want = d
	if me.face.dot(d) < 0.92:
		return false                  # the barrel is still turning
	var big: bool = has_trait(&"big") and (int(me.shots) + 1) % TR_BIG_EVERY == 0
	var ahead := d * 14.0
	_shoot_nail(from + ahead, me.muzzle() - ahead, d, 1 if big else 0, TR_BIG if big else GUN_MULT, 1 if has_trait(&"pierce") else 0, GUN_RANGE + 40.0)
	_fx_shot(me, big)
	return true


func _shoot_nail(from: Vector2, off: Vector2, d: Vector2, kind: int, mult: float, through: int, far: float) -> void:
	if not is_instance_valid(_nails):
		_nails = Nails.new()
		_nails.on_hit = _on_nail
		_nails.draw_fn = _draw_nail
		G.world.add_extra(_nails)
	_nails.shoot(from, off, d, kind, mult, through, far)


## The launcher IS his skill: what it does counts as the skill's blows (스킬 강화, 스킬 흡혈, 벼락 ...), and all of it as
## those of one cast, so that a card with a limit per cast keeps to it.
func _gun_hit(mult: float, feel: StringName, tag: StringName) -> Hit:
	var h := Hit.make(&"sub" if _is_leg else &"skill", mult, feel).with_tag(tag)
	h.cast_id = G.player.cast_id
	return h


## kind: 0 a nail of the launcher, 1 its big one, 2 the fan another job throws
func _on_nail(i: int, e: Enemy, _at: Vector2) -> void:
	var kind: int = _nails.kind[i]
	var h: Hit
	match kind:
		1: h = _gun_hit(_nails.mult[i], &"medium", &"carp_big").with_knock(TR_BIG_KNOCK)
		2: h = Hit.make(&"proc", _nails.mult[i], &"shot").with_tag(&"carp_fan").with_knock(8.0)
		_: h = _gun_hit(_nails.mult[i], &"proc", &"carp_nail").with_knock(9.0)
	if _nails.passed(i) > 1 and not _is_leg:
		h.by = &"trait:carp:pierce"
	h.melee = false
	h.origin = G.player.position
	h.dir = _nails.dir[i]
	h.accent = Pal.CARP
	if kind == 0:
		Sfx.play(&"hit_shot", 0.35, 1.25)
	G.world.hit_one(e, h)


func _on_gun_end(me: Node2D) -> void:
	var p := G.player
	Sfx.play(&"shield_break", 0.4, 0.9)
	if p == null or p.dead or not has_trait(&"burst"):
		_fx_fall_apart(me)
		return
	me.dead = true
	var r := TR_BURST_R * p.area()
	_fx_burst(me.position, r)
	p.world.strike_circle(me.position, r, _gun_hit(TR_BURST, &"heavy", &"carp_burst").with_origin(me.position).with_knock(60.0, 24.0).with_accent(Pal.CARP))


# --- 고쳐 쓰기 ----------------------------------------------------------------------------------------------------

## One of his basics has landed: whatever stands close by is knocked back into shape.
func _mend(p: Player) -> void:
	_prune()
	var r := NEAR * p.area()
	for g: Variant in _guns:
		if not g.stands() or g.position.distance_squared_to(p.position) > r * r:
			continue
		g.mend(MEND, MEND_MAX)
		g.hurry_until = G.t + HURRY_T
		_fx_mend(g)


func _on_pre_hurt(h: Hit) -> void:
	var p := G.player
	if p == null or h.amount <= 0.0:
		return
	if has_trait(&"guard") and G.t < _guard_until:
		h.amount *= 1.0 - TR_GUARD
	if has_trait(&"near") and _near(p):
		h.amount *= 1.0 - TR_NEAR


func _on_kill(h: Hit, _e: Enemy) -> void:
	if has_trait(&"refund") and (h.tag == &"carp_nail" or h.tag == &"carp_big" or h.tag == &"carp_burst"):
		G.player.cd_skill.refund(TR_REFUND)


# --- basics ---------------------------------------------------------------------------------------------------

func _reach(step: int) -> float:
	return REACH[step] * (AWAKE_REACH if awakened else 1.0)


func _down_hit(p: Player) -> void:
	_fx_down(p, _reach(0) * p.area())
	if p.melee(Hit.make(&"basic", MULT[0], &"medium").with_tag(&"carp_1").with_knock(38.0), _reach(0), HALF[0]) > 0:
		_mend(p)


func _side_hit(p: Player) -> void:
	_fx_side(p, _reach(1) * p.area())
	if p.melee(Hit.make(&"basic", MULT[1], &"medium").with_tag(&"carp_2").with_knock(52.0), _reach(1), HALF[1]) > 0:
		_mend(p)


func _nail_hit(p: Player) -> void:
	var at := p.position + p.aim * (NAIL_AHEAD * (AWAKE_REACH if awakened else 1.0))
	var r := _reach(2) * p.area()
	_fx_nail_down(at, r)
	var h := Hit.make(&"basic", MULT[2], &"heavy").with_tag(&"carp_3").with_origin(p.position).with_knock(28.0)
	h.swing_id = p.begin_swing(&"carp_3")
	var list := p.world.enemies_in_circle(at, r)
	if p.world.strike_list(list, h) <= 0:
		return
	var up := has_trait(&"stun")
	for e in list:
		_drive_in(e, NAIL_STUN + (TR_STUN if up else 0.0), NAIL_STUN_BIG + (TR_STUN_BIG if up else 0.0))
	_mend(p)


## A nail through him into the floor: he stands still. Bosses do not.
func _drive_in(e: Enemy, sec: float, sec_big: float) -> void:
	if not is_instance_valid(e) or e.dead or e.leads():
		return
	var t := sec_big if e.is_elite else sec
	e.stun(t)
	_fx_nailed(e, t)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	stance = STANCE_B
	gain(p, awake_gain, awake_heal)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"carp_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0, "legs": false,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_THROW, "fn": _cine_throw}, {"t": CINE_T_GROW, "fn": _cine_grow}, {"t": CINE_T_CATCH, "fn": _cine_catch},
			{"t": CINE_T_SLAM - 0.03, "fn": _snd_big}, {"t": CINE_T_SLAM + 0.01, "fn": _cine_slam}, {"t": CINE_T_SLAM + 0.04, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_throw(p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.9, 1.1)
	_fx_cine_throw(p)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	Sfx.play(&"shield_up", 1.0, 0.8)
	_fx_cine_grow(p)


func _cine_catch(p: Player) -> void:
	Sfx.play(&"hit_medium", 0.9, 0.8)
	G.haptic(2)
	_fx_cine_catch(p)


func _cine_slam(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_slam(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"carp_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.CARP)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 목수 대장", Pal.CARP, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"stay", "name": "튼튼한 발사대", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "못 발사대가 %s 더 버틴다" % sec(TR_STAY),
			"detail": "버티는 시간이 %s에서 %s가 된다." % [sec(GUN_T), sec(GUN_T + TR_STAY)],
		},
		{
			"id": &"pierce", "name": "뚫고 가는 못", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "발사대의 못이 적 하나를 더 뚫는다",
			"detail": "처음 맞은 적을 뚫고 나가, 뒤에 있는 적도 똑같은 피해로 맞힌다. 큰 못도 같다.",
		},
		{
			"id": &"burst", "name": "무너지며 터지기", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "시간이 다 된 발사대가 터진다. %s" % pct(TR_BURST),
			"detail": "%s쯤 안의 적이 모두 맞고 밀려난다." % wide(TR_BURST_R),
		},
		{
			"id": &"near", "name": "발사대 곁에서", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "발사대 가까이에서 받는 피해 -%s" % pct(TR_NEAR),
			"detail": "발사대에서 화면 폭의 1/4쯤 안에 있으면 된다. 짓고 있는 발사대도 된다.",
		},
		{
			"id": &"stun", "name": "더 긴 못", "group": "유", "build": "평타", "rarity": Rarity.RARE,
			"desc": "못 박힌 적이 %s 더 기절한다" % sec(TR_STUN),
			"detail": "세 번째 평타의 기절이 %s에서 %s가 된다." % [sec(NAIL_STUN), sec(NAIL_STUN + TR_STUN)],
		},
		{
			"id": &"guard", "name": "짓는 동안 버티기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "발사대를 지으면 잠깐 받는 피해 절반",
			"detail": "스킬을 쓴 순간부터 짓는 동안, 그리고 다 지은 뒤 %s까지 받는 피해가 %s 줄어든다. 모두 2초쯤이다." % [sec(TR_GUARD_T), pct(TR_GUARD)],
		},
		{
			"id": &"refund", "name": "다음 발사대", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "발사대가 잡은 적마다 쿨타임 -%s" % sec(TR_REFUND),
			"detail": "발사대의 못이나 무너지며 튄 판자로 쓰러뜨려야 한다. 그때마다 남은 쿨타임이 %s 줄어든다." % sec(TR_REFUND),
		},
		{
			"id": &"big", "name": "큰 못", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "못 다섯 개마다 큰 못. %s, 밀어낸다" % pct(TR_BIG),
			"detail": "다섯 번째로 쏘는 못마다 %s 대신 공격력 %s 피해를 주고 화면 폭의 1/10쯤 밀어낸다." % [pct(GUN_MULT), pct(TR_BIG)],
		},
	]


func on_trait(_p: Player, trait_id: StringName) -> void:
	# every one of them is read with has_trait() where its rule applies; the longer time also counts for the ones
	# that stand
	if trait_id == &"stay":
		_prune()
		for g: Variant in _guns:
			g.left += TR_STAY
			g.full += TR_STAY


# --- a run left and taken up again: the launchers stand where they stood -------------------------------------------

const GUN_KEPT: Array[StringName] = [&"full", &"shots", &"side", &"face", &"want", &"_b", &"_blow", &"_cool"]


func _keep_guns(p: Player) -> void:
	for i in 2:
		for what in 4:
			p.keep(StringName("carp_gun%d_%d" % [i, what]), _gun_read.bind(i, what), _gun_write.bind(i, what))
	# (after them, for those that stand by now: one that was still being put together goes on with that)
	p.keep(&"carp_guns", func() -> Array:
		_prune()
		return _guns.map(func(g: Node2D) -> Dictionary: return FightSave.take(g, GUN_KEPT, [&"hurry_until"])), func(list: Array) -> void:
		for i in mini(list.size(), _guns.size()):
			FightSave.give(list[i], _guns[i], GUN_KEPT, [&"hurry_until"]))
	p.keep_vars(&"carp", self, [], [&"_guard_until"])


func _gun_read(i: int, what: int) -> float:
	var g := gun(i)
	if g == null or not g.alive():
		return 0.0
	match what:
		0: return g.position.x
		1: return Cfg.unplace_y(g.position.y)
		2: return g.added
	return g.left


func _gun_write(v: float, i: int, what: int) -> void:
	_put[i * 4 + what] = v
	var p := G.player
	if what < 3 or v <= 0.0 or p == null:
		return
	var at := Vector2(_put[i * 4], Cfg.place_y(_put[i * 4 + 1]))
	var g := _place(p, at, 1.0)
	g.skip_building()
	g.added = _put[i * 4 + 2]
	g.left = v


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"nail", "kind": "trait", "name": "못 박기", "desc": "평타 %s번마다 못을 박아 %s 기절" % [str(LEG_EVERY), sec(LEG_STUN)],
			"detail": "빗나간 평타도 세고, 스테이지가 바뀌어도 이어 센다.",
			"apply": func(p: Player) -> void: _legacy(p, &"nail"),
		},
		{
			"id": &"fan", "kind": "basic", "name": "못 뿌리기", "desc": "평타 %s번마다 못 세 개를 뿌린다. %s" % [str(LEG_FAN_EVERY), pct(LEG_FAN)],
			"detail": "가장 가까운 적 쪽으로 퍼져 화면 폭의 절반 남짓 날아간다. 바로 앞의 적은 여러 개를 맞는다. 헛친 평타도 세고, 스테이지가 바뀌어도 이어 센다.",
			"apply": func(p: Player) -> void: _legacy(p, &"fan"),
		},
		{
			"id": &"gun", "kind": "skill", "name": "못 발사대", "desc": "%s 동안 못을 쏜다. 한 발 %s, 쿨타임 %s" % [sec(LEG_GUN_T), pct(GUN_MULT), sec(LEG_GUN_CD)],
			"detail": "내 옆에 서서 화면 폭의 3/5쯤 안의 가장 가까운 적에게 %s마다 쏜다. 맞아도 짓는 것은 끊기지 않는다." % sec(GUN_EVERY),
			"apply": func(p: Player) -> void: _legacy(p, &"gun"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the state. The sub-job
## instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"carp_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"carp_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_is_leg = true
	match which:
		&"nail":
			_leg_n = 0
			_leg_sid = -1
			p.off_owner(&"legacy_carp_nail")
			p.keep_vars(&"carp_nail", self, [&"_leg_n", &"_leg_sid"])
			p.on(&"basic_swing", _leg_swing, &"legacy_carp_nail")
			p.on(&"basic_hit", _leg_hit, &"legacy_carp_nail")
		&"fan":
			_leg_fan_n = 0
			p.off_owner(&"legacy_carp_fan")
			p.keep_vars(&"carp_fan", self, [&"_leg_fan_n"])
			p.on(&"basic_swing", _leg_fan_swing, &"legacy_carp_fan")
		&"gun":
			p.off_owner(&"legacy_carp_gun")
			p.on(&"stage_start", _on_stage_start, &"legacy_carp_gun")
			p.on(&"stage_clear", _on_stage_clear, &"legacy_carp_gun")
			_keep_guns(p)
			p.set_sub_skill("못 발사대", LEG_GUN_CD, _leg_cast, &"sub_carp")


func _leg_swing(swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n >= LEG_EVERY:
		_leg_n = 0
		_leg_sid = swing_id


## The first one the marked swing meets, however late its shot lands.
func _leg_hit(h: Hit, e: Enemy) -> void:
	if h.echo or _leg_sid < 0 or h.swing_id != _leg_sid:
		return
	_leg_sid = -1
	Sfx.play(&"keg_kick", 0.6, 1.4)
	_drive_in(e, LEG_STUN, LEG_STUN_BIG)


func _leg_fan_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_fan_n += 1
	if _leg_fan_n < LEG_FAN_EVERY:
		return
	_leg_fan_n = 0
	var p := G.player
	if p != null and not p.dead:
		p.world.defer(0.06, _leg_fan.bind(p))


func _leg_fan(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var d := p.aim
	var e := p.world.nearest_enemy(p.position, LEG_FAN_RANGE)
	if e != null and e.position.distance_squared_to(p.position) > 16.0:
		d = (e.position - p.position).normalized()
	Sfx.play(&"gun_shot", 0.4, 1.5)
	for i in 3:
		_shoot_nail(p.position, Vector2(d.x * 16.0, -44.0), d.rotated((float(i) - 1.0) * 0.24), 2, LEG_FAN, 0, LEG_FAN_RANGE)


## On another job: his own weapon stays in his hands, three stamps of the foot, and a hammer in the air does the work.
func _leg_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, _leg_keys())
	return {
		"id": &"carp_sub_gun", "kind": &"sub", "dur": SK_DUR, "aspd": false, "clip": _leg_clip, "move": 0.0, "legs": false, "aim": "keep",
		"aim_pose": 0.0, "armor": [0.0, 0.84], "cancel": 0.86, "blend": 0.05, "strike_t": 0.77, "on_start": _build_start, "events": [], "strikes": [],
	}


static func _leg_keys() -> Array:
	var up := {"torso": -8, "spine": -8, "squash": 0.08, "rootX": -2, "head": 5, "legF": 62, "kneeF": 74, "legB": -10, "kneeB": 6, "armB": -34, "elbowB": 40}
	var down := {"torso": 14, "spine": 8, "squash": -0.12, "rootX": 3, "head": -5, "legF": 34, "kneeF": 34, "legB": -26, "kneeB": 14, "armB": 34, "elbowB": 40}
	return [
		{"t": 0.0, "p": down},
		{"t": 0.13, "p": up, "e": "out_quad"}, {"t": 0.23, "p": down, "e": "in_cubic"}, {"t": 0.28, "hold": true, "p": {"torso": 12}},
		{"t": 0.38, "p": up, "e": "out_quad"}, {"t": 0.46, "p": down, "e": "in_cubic"}, {"t": 0.52, "hold": true, "p": {"torso": 12}},
		{"t": 0.66, "p": up, "e": "out_quad"}, {"t": 0.77, "p": down, "e": "in_cubic"}, {"t": 0.86, "hold": true, "p": {"torso": 12}},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	]


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_swing(p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.7, 1.16 - 0.1 * float(p.combo_step % 3))


func _snd_big(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 1.0, 0.74)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and p.job == self and (j == p.j or j == p._dead_j)


## How far his back hand is on the handle: 0 = free .. 1 = there.
func _grip_now(hero: bool) -> float:
	var shown := open_shown if open_shown >= 0.0 else win_shown
	if shown >= 0.0 and awakened:      # (a picture of a gesture: the same hand is free as on the screen)
		return _grip_open(shown) if open_shown >= 0.0 else _grip_win(shown)
	if hero and G.player.acting():
		var p := G.player
		var f := p.act_frac()
		match p.act.get("id", &""):
			&"carp_awaken":
				return smoothstep(CINE_T_CATCH - 0.05, CINE_T_CATCH, f)
			&"carp_open":                 # (one hand measures, or is on his hip: see _open_keys, _win_keys)
				return _grip_open(f) if _awake() else 0.0
			&"carp_win":
				return _grip_win(f) if _awake() else 0.0
			&"carp_3":
				if not awakened:
					return smoothstep(0.0, 0.1, f) * (1.0 - smoothstep(0.72, 0.84, f))
			&"carp_gun":
				if not awakened:
					return smoothstep(0.52, 0.60, f) * (1.0 - smoothstep(0.86, 0.93, f))
	return 1.0 if awakened or (_look_awake and not hero) else 0.0


static func _grip_open(f: float) -> float:
	return smoothstep(0.76, 0.86, f)


static func _grip_win(f: float) -> float:
	return maxf(1.0 - smoothstep(0.0, 0.07, f), smoothstep(0.88, 0.94, f))


## The back hand on the handle, on the very frame that is drawn. It slides up the handle when the arm is too
## short for its place. Given back in draw_front: the pose itself is not touched.
func _hold(j: Rig.Joints) -> void:
	var hero := _is_hero(j)
	var turn := rad_to_deg(j.w_b)
	if hero and (G.player.stun_t > 0.0 or G.player.dead or (G.player.acting() and G.player.act.get("kind", &"") == &"sub")):
		turn = 0.0                    # poses that know nothing of how the hammer lies
	_bx = _lie(j.w_f, turn)
	_by = _lie_edge(j.w_f, turn)
	var w := _grip_now(hero)
	_held = w > 0.001
	if not _held:
		return
	_was_el = j.p[Rig.J_EL_B]
	_was_ha = j.p[Rig.J_HA_B]
	_was_bow = j.bow[1]
	var sh := j.p[Rig.J_SH_B]
	var h := j.p[Rig.J_HA_F]
	var l := (sh.distance_to(_was_el) + _was_el.distance_to(_was_ha)) * 0.5
	var g := (GRIP_AW if _awake() else GRIP) * j.s
	while g > 5.0 * j.s and (h - _bx * g).distance_squared_to(sh) > l * l * 4.0:
		g -= 2.0 * j.s
	var to := _was_ha.lerp(h - _bx * g, w)
	var v := to - sh
	var dist := maxf(v.length(), 1.0)
	l = maxf(l, dist * 0.5)
	var al := acos(clampf(dist / (2.0 * l), -1.0, 1.0))
	j.p[Rig.J_EL_B] = sh + (v / dist).rotated(al) * l
	j.p[Rig.J_HA_B] = to
	j.bow[1] = _was_bow * (1.0 - w)


## Pointing back or up it passes behind him, ahead of him it is in front.
func _behind() -> bool:
	return _bx.x < 0.15 and (_bx.y < 0.12 or _bx.x < -0.5)


## Is the hammer in the air (the awakening)? 0 .. 1 along its way, -1 = it is in his hand.
func _thrown(j: Rig.Joints) -> float:
	if not _is_hero(j) or not G.player.acting() or G.player.act.get("id", &"") != &"carp_awaken":
		return -1.0
	var u := (G.player.act_frac() - CINE_T_THROW) / (CINE_T_CATCH - CINE_T_THROW)
	return u if u > 0.0 and u < 1.0 else -1.0


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	_hold(j)
	if _behind() and _thrown(j) < 0.0:
		Look.hammer(ci, j.hand(true), _bx, _by, j.s, _awake(), Look.LINE, true)
		# ... behind his head too: the ring of the head has nothing in it
		Ink.disc(ci, j.p[Rig.J_HEAD], j.head_r - 1.0, Pal.LIGHT)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var u := _thrown(j)
	if u >= 0.0:
		_draw_thrown(ci, j, u)
	elif not _behind():
		Look.hammer(ci, j.hand(true), _bx, _by, j.s, _awake())
	elif _held:                       # (from the moment the back hand reaches for it: no hand closes on nothing)
		Look.grip(ci, j.hand(true), _bx, j.s, _awake())
	if _held:
		_held = false
		j.p[Rig.J_EL_B] = _was_el
		j.p[Rig.J_HA_B] = _was_ha
		j.bow[1] = _was_bow
	Look.hat(ci, j, _awake())
	var o := open_frac(ci)
	if o >= 0.0 and o < OP_NOD:
		# the thumb he measures with, against the way he looks
		SkinLook.fist(ci, j, false, 3.9 * j.s, Vector2(0.6, -9.6) * j.s, 4.2 * j.s)


## Up over him, turning over, and down into his hands.
func _draw_thrown(ci: CanvasItem, j: Rig.Joints, u: float) -> void:
	var at := j.hand(true).lerp(Vector2(24.0, -92.0) * j.s, smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.8, 1.0, u)))
	at.y -= 176.0 * 4.0 * u * (1.0 - u) * j.s
	var ang := PI - TAU * 2.0 * u
	Look.hammer(ci, at - Vector2(sin(ang), cos(ang)) * 18.0 * j.s, Vector2(sin(ang), cos(ang)), Vector2(-cos(ang), sin(ang)), j.s, _awake())


## On another main job: a small hammer stuck in the belt at his back.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var up := (j.p[Rig.J_SH] - j.p[Rig.J_HIP]).normalized()
	var d := up.rotated(-0.55)
	var c := j.p[Rig.J_HIP].lerp(j.p[Rig.J_SH], 0.2) - Vector2(-up.y, up.x) * 4.0 * j.s
	Look.hammer(ci, c, d, Vector2(d.y, -d.x), 0.62 * j.s, false, 3.6)


func _draw_nail(ci: CanvasItem, i: int, at: Vector2) -> void:
	var d: Vector2 = _nails.dir[i]
	Look.nail(ci, at, d, 1.75 if _nails.kind[i] == 1 else 1.1, Pal.CARP)


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

## The short blow down: his tape measure, still hooked to his belt, whips out behind the hammer.
func _fx_down(p: Player, reach: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -42.0 + 16.0 * minf(p.aim.y, 0.0)), p.aim.angle() + 0.06 * float(p.facing), reach, 128.0,
		{"col": Pal.CARP, "thick": 42.0, "life": 0.15, "sweep": float(p.facing), "squash": 0.9, "follow": p, "art": A_DOWN})


## The wide one: it takes one long shaving off everything in front of him.
func _fx_side(p: Player, reach: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -16.0 + 46.0 * minf(p.aim.y, 0.0)), p.aim.angle(), reach, 180.0,
		{"col": Pal.CARP, "thick": 58.0, "life": 0.18, "sweep": -float(p.facing), "squash": 0.6, "follow": p, "art": A_SIDE})


## The nail goes in, and the boards of the floor jump up round it.
func _fx_nail_down(at: Vector2, r: float) -> void:
	G.fx.play(A_DECK, at, Vector2(float(G.player.facing), 0.0), r * 0.62, 0.26, {"col": Pal.CARP, "under": true, "flip": G.player.facing < 0})
	G.fx.kick(Vector2.DOWN, 5.0)
	Sfx.play(&"keg_kick", 0.8, 0.8)


## Nailed to the floor: a nail stands in the top of him as long as he cannot move.
func _fx_nailed(who: Enemy, sec: float) -> void:
	var eid := who.get_instance_id()              # (he may be gone before the nail is)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var e := instance_from_id(eid) as Enemy
		if e == null or e.dead:
			return
		var u := minf(1.0, t * sec / 0.06)
		var k := 1.5 if t < 0.88 else 1.0
		Look.nail(ci, e.position + Vector2(0.0, -e.body_h - lerpf(26.0, 4.0, u) - e.z), Vector2.DOWN, k, Pal.DARK), maxf(sec, 0.12))


func _fx_blow(me: Node2D, i: int) -> void:
	var at := me.position + Vector2(0.0, [-34.0, -56.0, -68.0][i])
	Sfx.play(&"keg_kick", 0.8, [1.0, 1.15, 0.85][i])
	Sfx.play(&"hit_medium", 0.45, [1.2, 1.35, 1.0][i])
	G.haptic(1)
	G.fx.play(A_TAP, at, Vector2.RIGHT, [30.0, 27.0, 36.0][i], 0.18, {"col": Pal.CARP, "hand": i % 2})
	if i == 2:
		G.fx.foot(&"stop", me.position, Vector2(G.player.facing, 0.0))
		G.fx.kick(Vector2.DOWN, 4.0)


## Awakened, the last blow is too much for a frame that lay there: it flies to pieces, as wide as it hurts.
func _fx_wake(at: Vector2, r: float) -> void:
	G.fx.play(A_FRAME, at, Vector2.RIGHT, r * 0.6, 0.28, {"col": Pal.CARP, "under": true, "squash": 0.8})
	G.fx.shake(0.3)


## A nail leaves: the muzzle spits.
func _fx_shot(me: Node2D, big: bool) -> void:
	Sfx.play(&"gun_shot", 0.42 if big else 0.22, 1.25 if big else 1.9)
	G.fx.play(A_MUZZLE, me.position + me.muzzle(), me.face, 25.0 if big else 16.0, 0.12 if big else 0.1, {"col": Pal.CARP})


## It is knocked back into shape: it jumps (carp_gun.gd), and chips leave its top.
func _fx_mend(me: Node2D) -> void:
	Sfx.play(&"hit_shot", 0.3, 0.8)
	G.fx.play(A_TAP, me.position + Vector2(0.0, -70.0), Vector2.RIGHT, 22.0, 0.15, {"col": Pal.CARP})


func _fx_fall_apart(me: Node2D) -> void:
	G.fx.play(A_TAP, me.position, Vector2.RIGHT, 32.0, 0.22, {"col": Pal.CARP, "under": true})


## It flies to pieces: its own.
func _fx_burst(at: Vector2, r: float) -> void:
	Sfx.play(&"boss_slam", 0.6, 1.3)
	G.fx.kick(Vector2.DOWN, 6.0)
	var left := G.rng_fx.randf() < 0.5      # (turned round and mirrored: it still stands upright)
	G.fx.play(A_WRECK, at, Vector2.LEFT if left else Vector2.RIGHT, r * 0.68, 0.36, {"col": Pal.CARP, "flip": left})


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.2
	G.fx.foot(&"start", p.position, Vector2(-p.facing, 0.0))


func _fx_cine_throw(p: Player) -> void:
	G.fx.foot(&"start", p.position, Vector2(p.facing, 0.0))


## Up there it is planed into a longer one: the shavings come off all round it.
func _fx_cine_grow(p: Player) -> void:
	G.fx.play(A_PLANE, p.position + Vector2(24.0 * float(p.facing), -262.0), Vector2(float(p.facing), 0.0), 58.0, 0.34, {"col": Pal.CARP, "flip": p.facing < 0})


func _fx_cine_catch(p: Player) -> void:
	G.fx.foot(&"stop", p.position, Vector2(p.facing, 0.0))
	G.fx.shake(0.3)


## The whole floor goes: board after board stands up, away from the hammer, further on the side he looks to.
func _fx_cine_slam(p: Player) -> void:
	var way := float(p.facing)
	var at := p.position + Vector2(way * 82.0, 0.0)
	G.fx.base_zoom = 1.0
	G.fx.play_line(A_DECKRUN, at + Vector2(70.0 * way, 6.0), at + Vector2(500.0 * way, 14.0), 190.0 * way, 0.42, {"col": Pal.CARP, "under": true})
	G.fx.play_line(A_DECKRUN, at + Vector2(-90.0 * way, 0.0), at + Vector2(-400.0 * way, -14.0), -128.0 * way, 0.36, {"col": Pal.CARP, "under": true})
	G.fx.play(A_DECK, at, Vector2(way, 0.0), 92.0, 0.4, {"col": Pal.CARP, "under": true, "flip": way < 0.0})
	G.fx.kick(Vector2.DOWN, 12.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)


## His win gesture: the breath, and what it takes off the head of the hammer.
func _win_blow(p: Player) -> void:
	Sfx.play(&"dash", 0.28, 0.7)
	G.fx.play(A_BLOW, p.position + Vector2((42.0 if _awake() else 32.0) * float(p.facing), -84.0), Vector2(p.facing, 0.0), 27.0, 0.24, {"col": Pal.CARP, "flip": p.facing < 0})
