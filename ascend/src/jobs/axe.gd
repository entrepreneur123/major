extends Job
## 집행자 — the executioner: a hood and one big axe held in both hands. Slow, wide, heavy.
##
## Basic: a chop down from the shoulder, a wide flat swing back, and the axe brought down on the ground.
## Trait 처형: whoever is left with 15 % of his life or less after one of his own blows falls at once (no
## elites, no bosses, no leader of a boss round). A blow that kills outright counts too: the enemy is below the line and falls. Every
## one of them makes his next basic swing 30 % harder: the blade turns indigo until it has landed.
## Skill 내려찍기: the axe goes over his head, he hops onto the thickest group close by and brings it down.
## If that executes anyone the button is back 4 s sooner. The hop is no way out: he can be hit all along.
## Awakening 수석 집행자: a second blade (the flat swing cuts again on its way back), a long tail on the hood,
## the line at 25 %, and the skill comes down three times, walking.
##
## The two drawings are in axe_look.gd. The state of the trait is ON the axe.
##
## HOW THE MOVES ARE KEYED. _k() takes the AXE, not the arms: [x, y, angle] = where the leading fist is, px
## from the base of the neck (x forward, y down), and where the head of the axe points, absolute (0 = down,
## 90 = forward, 180 = up, 270 or -90 = back). The other fist sits GRIP px further down the handle. _hands()
## works both arms out for every key, for the idle and the run, and _hold() puts the back fist exactly on the
## handle on the frame that is drawn, whatever springs and squash did to the pose.
## `turn` says how the axe lies (it travels in the item channel of the back hand): 0 = the edge on the side he
## chops down with, 180 = turned over (over the shoulder), 360 = turned over and swung FLAT, round him, so
## that up and down on the screen is near and far and the whole axe is seen squeezed. See _lie().
## Springs trail a fast swing by about 20 degrees: the strike keys are keyed that much further on.

const Look := preload("res://src/jobs/axe_look.gd")

# --- 처형 (trait) ---
const LINE_AT := 0.15             # share of its life at which an enemy falls
const LINE_AWAKE := 0.25
const HOT := 0.30                 # the next basic swing after it

# --- basics ---
const DUR: Array[float] = [0.58, 0.60, 0.70]
const STRIKE: Array[float] = [0.40, 0.40, 0.44]
const REACH: Array[float] = [104.0, 104.0, 72.0]      # (the third: the radius of the slam)
const HALF: Array[float] = [58.0, 100.0, 180.0]
const MULT: Array[float] = [1.35, 1.15, 1.8]
const SLAM_AHEAD := 58.0
const SLAM_STUN := 0.5
const AWAKE_REACH := 1.12
const BACK_MULT := 0.9            # awakened: the flat swing on its way back
const FLAT2_DUR := 0.74
const FLAT2_T1 := 0.33
const FLAT2_T2 := 0.60

# --- skill ---
const SK_CD := 10.0
const SK_BACK := 4.0              # seconds off when it executed anyone
const SK_DUR := 1.0
const SK_UP := 0.24               # his feet leave the ground
const SK_T := 0.55                # the axe lands
const SK_HOP := 170.0
const SK_APEX := 62.0
const SK_AHEAD := 50.0            # the axe comes down this far in front of him
const SK_R := 115.0
const SK_MULT := 3.8
const SK_STUN := 0.6
const SK3_DUR := 1.80
const SK3_UP := 0.12
const SK3_T: Array[float] = [0.30, 0.52, 0.74]
const SK3_MULT := 2.7
const SK3_STEP := 74.0

const CINE_DUR := 1.7
const CINE_T_PLANT := 0.15
const CINE_T_GROW := 0.44
const CINE_T_SLAM := 0.70

# --- job-only augments ---
const TR_EARLY := 0.05
const TR_REFUND := 1.0
const TR_RING_R := 95.0
const TR_RING := 0.6
const TR_ELITE := 0.12
const TR_RUSH := 0.20
const TR_RUSH_T := 1.5
const TR_WIDE := 0.20
const TR_WIDE_STUN := 0.4
const TR_GUARD := 0.5
const TR_WEAK := 0.22

# --- handed down to another job ---
const LEG_LINE := 0.08
const LEG_EVERY := 4
const LEG_FALL := 0.13            # seconds the axe is in the air
const LEG_AHEAD := 72.0
const LEG_R := 66.0
const LEG_MULT := 0.9
const LEG_CD := 12.0
const LEG_SK_MULT := 2.8

const GRIP := 16.0                # px between his two hands on the handle

## The axe of the stance: over the shoulder. With two blades it hangs behind his hip, clear of the hood.
const AX0: Array[float] = [3.0, 17.0, 238.0]
const AX1: Array[float] = [1.0, 20.0, 278.0]


## One key (see the header).
static func _k(t: float, axe: Array[float], body: Dictionary, e: String = "linear", smear: int = 0, turn: float = 0.0) -> Dictionary:
	return {"t": t, "p": body, "e": e, "smear": smear, "axe": axe, "turn": turn}


## How far the axe lies flat over the ground: 0 upright .. 1 flat.
static func _flat(turn: float) -> float:
	return clampf(turn / 180.0 - 1.0 if turn >= 180.0 else -turn / 180.0, 0.0, 1.0)


## How the axe lies on the screen, along the handle: length 1 or less.
static func _lie(ang: float, turn: float) -> Vector2:
	return Vector2(sin(ang), cos(ang) * lerpf(1.0, 0.36, _flat(turn)))


## The same from the handle toward the edge.
static func _lie_edge(ang: float, turn: float) -> Vector2:
	var side := -1.0 if turn >= 180.0 else 1.0
	if turn > 0.0 and turn < 180.0:
		side = cos(deg_to_rad(turn))
		if absf(side) < 0.14:
			side = 0.14 if side >= 0.0 else -0.14
	return Vector2(-cos(ang), sin(ang) * lerpf(1.0, 0.72, _flat(turn))) * side


static var _gj := Rig.Joints.new()


## Both arms onto the axe: writes the arm and item channels. `near_f`, `near_b` = the upper arms' angles on the
## key before, so that a swing never winds an arm the long way round.
static func _hands(ps: PackedFloat32Array, x: float, y: float, deg: float, turn: float, near_f: float = 0.0, near_b: float = 0.0) -> void:
	var sq := ps[Rig.SQUASH]
	ps[Rig.SQUASH] = 0.0
	Rig.solve(ps, _gj, 1.0, 0.0)
	ps[Rig.SQUASH] = sq
	var fist := _gj.p[Rig.J_SH] + Vector2(x, y)
	_arm(ps, fist - _gj.p[Rig.J_SH_F], Rig.ARM_F, Rig.ELBOW_F, Rig.STR_AF, near_f)
	ps[Rig.WEAPON_F] = deg - ps[Rig.ARM_F] - ps[Rig.ELBOW_F]
	_arm(ps, fist - _lie(deg_to_rad(deg), turn) * GRIP - _gj.p[Rig.J_SH_B], Rig.ARM_B, Rig.ELBOW_B, Rig.STR_AB, near_b)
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


static func _clip(keys: Array, opts: Dictionary = {}) -> Array:
	var c := Rig.clip(STANCE_A, keys, opts)
	var near_f := STANCE_A[Rig.ARM_F]
	var near_b := STANCE_A[Rig.ARM_B]
	for i in c.size():
		var k: Dictionary = c[i]
		var ps: PackedFloat32Array = k.pose
		var axe: Array[float] = keys[i].axe
		_hands(ps, axe[0], axe[1], axe[2], float(keys[i].turn), near_f, near_b)
		near_f = ps[Rig.ARM_F]
		if keys[i].has("off"):
			var off: Vector2 = keys[i].off
			ps[Rig.ARM_B] = off.x
			ps[Rig.ELBOW_B] = off.y
			ps[Rig.STR_AB] = 0.0
			ps[Rig.WEAPON_B] = float(keys[i].turn) - off.x - off.y
		near_b = ps[Rig.ARM_B]
		k["pose"] = ps
	return c


static func _stance() -> PackedFloat32Array:
	var ps := Rig.pose({"torso": 2, "spine": 4, "head": 2, "legF": 19, "kneeF": 6, "legB": -21, "kneeB": 5, "twist": -1})
	_hands(ps, AX0[0], AX0[1], AX0[2], 180.0, -50.0, 0.0)
	return ps


static var STANCE_A: PackedFloat32Array = _stance()
## He does not run, he TRAMPS: fewer and longer steps than anybody, deep in the knees, and every one of them lands.
const STEP_K := 0.80
static var RUN_A: Dictionary = Rig.run_style({"lean": 12.0, "arm_swing": 10.0, "elbow": 40.0, "knee": 46.0, "bob": 5.6, "sink": 5.5,
	"spine": 9.0, "sq": 0.07, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})

# HOW HE MOVES (Job.moves): the axe weighs as much as he does and is always a beat late. Setting off it stays
# behind, braking it goes on without him and hauls him onto his front foot, turning it comes round last.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 20, "spine": 11, "head": -13, "rootY": 3, "squash": -0.09}},
	{"t": 0.45, "p": {"torso": 14, "spine": 7, "head": -9, "rootY": 2, "squash": -0.04}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -17, "spine": -9, "head": 9, "rootX": -9, "rootY": 9, "squash": -0.13}},
	{"t": 0.14, "p": {"torso": -12, "spine": -6, "head": 5, "rootX": -5, "rootY": 8, "squash": -0.11}, "e": "out_quad"},
	{"t": 0.42, "p": {"torso": 25, "spine": 12, "head": -14, "rootX": 9, "rootY": 5, "squash": -0.08}, "e": "in_out_sine"},
	{"t": 0.56, "hold": true, "p": {"torso": 23, "rootX": 9}},
	{"t": 0.80, "p": {"torso": -5, "spine": -4, "head": 4, "rootX": -3, "rootY": 0, "squash": 0.03}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 16, "spine": 8, "head": -10, "rootY": 5, "squash": -0.12}},
	{"t": 0.4, "p": {"torso": 13, "spine": 7, "head": -8, "rootY": 4, "squash": -0.09}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Struck: it takes more than that. He gives one step, sinks behind the axe and looks up from under the hood.
static var M_HURT_B: Array = _clip([
	_k(0.0, [14, 2, 214], {"torso": -20, "spine": -22, "head": -14, "rootX": -9, "legF": 40, "kneeF": 22, "legB": -26, "kneeB": 26, "squash": -0.03, "headSq": 0.08, "twist": -5}, "linear", 0, 180),
	_k(0.24, [16, 0, 210], {"torso": -23, "spine": -24, "head": -18, "rootX": -11, "legF": 42, "kneeF": 22, "legB": -25, "kneeB": 30, "squash": -0.06, "headSq": 0.05, "twist": -6}, "linear", 0, 180),
	_k(0.6, [15, 14, 232], {"torso": 24, "spine": 14, "head": -8, "rootX": 2, "legF": 48, "kneeF": 60, "legB": -34, "kneeB": 14, "squash": -0.17}, "in_quad", 0, 180),
	_k(1.0, AX0, {"torso": 6, "spine": 5, "head": 0}, "in_out_sine", 0, 180),
], {"lag": {"head": 0.05}})
static var M_HURT_F: Array = _clip([
	_k(0.0, [-2, 12, 262], {"torso": 20, "spine": -14, "head": -26, "rootX": 8, "legF": 44, "kneeF": 30, "legB": -36, "kneeB": 20, "squash": 0.02, "headSq": 0.08, "twist": 5}, "linear", 0, 180),
	_k(0.24, [-3, 12, 266], {"torso": 24, "spine": -14, "head": -30, "rootX": 11, "legF": 50, "kneeF": 40, "legB": -40, "kneeB": 16, "squash": -0.03, "headSq": 0.05, "twist": 5}, "linear", 0, 180),
	_k(0.6, [8, 16, 246], {"torso": 34, "spine": 16, "head": -12, "rootX": 8, "legF": 54, "kneeF": 66, "legB": -40, "kneeB": 6, "squash": -0.17}, "in_quad", 0, 180),
	_k(1.0, AX0, {"torso": 7, "spine": 5, "head": 0}, "in_out_sine", 0, 180),
], {"lag": {"head": 0.05}})

## The opening: he stands with the axe on the floor in front of him and both hands on the end of it. Then he takes
## a breath, hauls it off the floor in one swing and lets it drop where he carries it.
const OP_UP := 0.50
const OP_THUD := 0.72
static func _open_keys(rest: Array[float]) -> Array:
	return _clip([
		_k(0.0, [15, 3, 14], {"torso": 15, "spine": 12, "head": -8, "rootX": 2, "legF": 25, "kneeF": 8, "legB": -23, "kneeB": 2, "squash": -0.02}),
		_k(0.22, [15, 1, 14], {"torso": 12, "spine": 7, "head": -12, "rootX": 1, "legF": 25, "kneeF": 6, "legB": -23, "kneeB": 2, "squash": 0.02}, "in_out_sine"),
		_k(0.40, [18, 0, 24], {"torso": 24, "spine": 14, "head": -14, "rootX": -5, "legF": 42, "kneeF": 48, "legB": -26, "kneeB": 30, "squash": -0.15}, "in_out_sine"),
		_k(OP_UP, [30, 0, 92], {"torso": 6, "spine": 0, "head": -4, "rootX": -6, "legF": 36, "kneeF": 26, "legB": -24, "kneeB": 22, "squash": 0.04}, "in_quad", 1),
		_k(0.60, [12, -20, 196], {"torso": -15, "spine": -13, "head": 7, "rootX": -5, "legF": 30, "kneeF": 6, "legB": -17, "kneeB": 8, "squash": 0.11}, "out_quad", 0, 90),
		_k(OP_THUD, [rest[0] + 1.0, rest[1] - 1.0, rest[2] + 9.0], {"torso": 9, "spine": 9, "head": 3, "legF": 34, "kneeF": 36, "legB": -26, "kneeB": 18, "squash": -0.15}, "in_quad", 0, 180),
		_k(0.86, rest, {"torso": -1, "spine": 2, "squash": 0.02}, "out_quad", 0, 180),
		_k(1.0, rest, {}, "in_out_sine", 0, 180),
	], {"lag": {"head": 0.03}})


static var C_OPEN: Array = _open_keys(AX0)
static var C_OPEN_AW: Array = _open_keys(AX1)

## 1. Down from the shoulder: the axe goes back over it, the weight on the back leg; he falls in after it.
static var C_CHOP: Array = _clip([
	_k(0.0, [15, -2, 246], {"torso": -8, "spine": -6, "twist": -3, "squash": -0.06, "rootX": -4, "head": 5, "legF": 30, "kneeF": 4, "legB": -20, "kneeB": 24}, "linear", 0, 120),
	_k(0.17, [7, -2, 264], {"torso": -14, "spine": -11, "twist": -7, "hips": 3, "squash": -0.12, "rootX": -11, "head": 8, "legF": 40, "kneeF": 4, "legB": -14, "kneeB": 42}, "out_quad"),
	_k(0.31, [3, -1, 277], {"torso": -17, "spine": -13, "twist": -8, "hips": 4, "squash": -0.14, "rootX": -13, "head": 10, "legF": 41, "kneeF": 4, "legB": -14, "kneeB": 45}),
	_k(0.345, [18, -16, 226], {"torso": 4, "spine": -8, "twist": -1, "squash": -0.06, "rootX": 6, "head": 4, "legF": 66, "kneeF": 66, "legB": -27, "kneeB": 10}, "in_quad"),
	_k(0.40, [32, 6, 62], {"torso": 40, "spine": 22, "twist": 9, "hips": -5, "squash": -0.09, "rootX": 14, "head": -18, "legF": 60, "kneeF": 46, "legB": -46, "kneeB": 0}, "in_cubic", 1),
	_k(0.50, [27, 15, 66], {"torso": 45, "spine": 24, "twist": 10, "hips": -5, "squash": -0.12, "rootX": 14, "head": -20, "legF": 60, "kneeF": 48, "legB": -46, "kneeB": 0}, "out_quad", 1),
	_k(0.64, [24, 14, 68], {"torso": 30, "spine": 13, "twist": 6, "hips": -2, "squash": -0.04, "rootX": 10, "head": -10, "legF": 52, "kneeF": 46, "legB": -38, "kneeB": 0}, "out_back"),
	_k(0.78, [19, 9, 128], {"torso": 12, "spine": 6, "twist": 2, "squash": 0.0, "rootX": 5, "head": -2, "legF": 40, "kneeF": 34, "legB": -29, "kneeB": 0}, "in_quad", 0, 90),
	_k(0.88, [14, 10, 194], {"torso": 6, "spine": 3, "squash": 0.02, "rootX": 3, "head": 1, "legF": 31, "kneeF": 20, "legB": -25, "kneeB": 3}, "linear", 0, 150),
	_k(1.0, AX0, {"torso": 5, "rootX": 2, "legF": 24, "kneeF": 10, "legB": -22, "kneeB": 5}, "settle", 0, 180),
], {"lag": {"head": 0.03}})

## 2. The wide flat one: he turns away from them, the axe drawn round behind his hip, sits down into it and lets
## the whole weight swing round in front of him.
static var C_FLAT: Array = _clip([
	_k(0.0, [15, 17, 36], {"torso": 16, "spine": 9, "twist": 4, "squash": -0.07, "rootX": 3, "head": -2, "legF": 42, "kneeF": 40, "legB": -34, "kneeB": 2}, "linear", 0, 330),
	_k(0.17, [-7, 20, -78], {"torso": 20, "spine": 10, "twist": 9, "hips": 4, "squash": -0.16, "rootX": -5, "head": -8, "legF": 54, "kneeF": 62, "legB": -38, "kneeB": 16}, "out_quad", 0, 360),
	_k(0.31, [-12, 18, -104], {"torso": 21, "spine": 10, "twist": 10, "hips": 5, "squash": -0.19, "rootX": -8, "head": -8, "legF": 56, "kneeF": 66, "legB": -38, "kneeB": 20}, "linear", 0, 360),
	_k(0.345, [-2, 20, -58], {"torso": 22, "spine": 6, "twist": 6, "squash": -0.12, "rootX": 6, "head": -6, "legF": 64, "kneeF": 60, "legB": -38, "kneeB": 6}, "in_quad", 0, 360),
	_k(0.40, [32, 6, 110], {"torso": 22, "spine": 12, "twist": -9, "hips": -5, "squash": -0.14, "rootX": 15, "head": -12, "legF": 62, "kneeF": 60, "legB": -50, "kneeB": 0}, "in_cubic", 1, 360),
	_k(0.50, [31, 0, 132], {"torso": 15, "spine": 4, "twist": -11, "hips": -5, "squash": -0.13, "rootX": 15, "head": -8, "legF": 62, "kneeF": 60, "legB": -50, "kneeB": 0}, "out_quad", 1, 350),
	_k(0.65, [25, -4, 172], {"torso": -2, "spine": -7, "twist": -6, "squash": -0.02, "rootX": 9, "head": 0, "legF": 50, "kneeF": 46, "legB": -38, "kneeB": 0}, "out_back", 0, 230),
	_k(0.83, [17, 5, 220], {"torso": -2, "spine": -2, "twist": -3, "squash": -0.02, "rootX": 4, "head": 2, "legF": 36, "kneeF": 26, "legB": -28, "kneeB": 3}, "in_out_quad", 0, 180),
	_k(1.0, AX0, {"torso": 2}, "settle", 0, 180),
], {"lag": {"head": 0.03}})

## 3. Overhead: up on his toes, the axe as high as it goes, and straight down into the ground.
static var C_SLAM: Array = _clip([
	_k(0.0, [21, -8, 206], {"torso": 8, "spine": 6, "squash": -0.10, "rootX": -2, "head": 0, "legF": 36, "kneeF": 40, "legB": -26, "kneeB": 26}, "linear", 0, 60),
	_k(0.20, [11, -35, 212], {"torso": -10, "spine": -12, "twist": -5, "hips": 2, "squash": 0.13, "rootX": -5, "rootY": -4, "head": 6, "legF": 22, "kneeF": 4, "legB": -19, "kneeB": 4}, "out_quad"),
	_k(0.34, [7, -37, 246], {"torso": -18, "spine": -18, "twist": -7, "hips": 4, "squash": 0.15, "rootX": -8, "rootY": -5, "head": 10, "legF": 26, "kneeF": 2, "legB": -16, "kneeB": 6}, "in_out_sine"),
	_k(0.38, [17, -33, 214], {"torso": 0, "spine": -10, "twist": -2, "squash": 0.08, "rootX": 5, "rootY": -5, "head": 4, "legF": 56, "kneeF": 58, "legB": -24, "kneeB": 6}, "in_quad"),
	_k(0.44, [31, 12, 68], {"torso": 46, "spine": 24, "twist": 9, "hips": -6, "squash": -0.20, "rootX": 17, "head": -22, "legF": 60, "kneeF": 76, "legB": -49, "kneeB": 0}, "in_cubic", 1),
	_k(0.55, [29, 11, 97], {"torso": 47, "spine": 25, "twist": 9, "hips": -6, "squash": -0.22, "rootX": 17, "head": -23, "legF": 60, "kneeF": 78, "legB": -49, "kneeB": 0}, "out_quad", 1),
	_k(0.68, [25, 15, 92], {"torso": 34, "spine": 15, "twist": 6, "squash": -0.05, "rootX": 12, "head": -12, "legF": 52, "kneeF": 60, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.79, [19, 9, 128], {"torso": 12, "spine": 5, "twist": 2, "squash": 0.0, "rootX": 6, "head": 0, "legF": 40, "kneeF": 36, "legB": -31, "kneeB": 1}, "in_quad", 0, 90),
	_k(0.88, [14, 10, 194], {"torso": 7, "spine": 3, "squash": 0.02, "rootX": 3, "head": 1, "legF": 31, "kneeF": 20, "legB": -26, "kneeB": 3}, "linear", 0, 150),
	_k(1.0, AX0, {"torso": 4, "rootX": 1}, "settle", 0, 180),
], {"lag": {"head": 0.025}})

## 내려찍기: a deep crouch under the raised axe, the hop with it hanging behind him, and all of it down.
static var C_LEAP: Array = _clip([
	_k(0.0, [20, -8, 210], {"torso": 12, "spine": 8, "squash": -0.12, "head": 0, "legF": 46, "kneeF": 56, "legB": -30, "kneeB": 24}, "linear", 0, 60),
	_k(0.10, [16, -28, 224], {"torso": 14, "spine": 10, "squash": -0.22, "rootX": -2, "head": -4, "legF": 60, "kneeF": 84, "legB": -30, "kneeB": 44}, "out_quad"),
	_k(0.21, [14, -30, 238], {"torso": 10, "spine": 6, "squash": -0.27, "rootX": -4, "head": -2, "legF": 64, "kneeF": 92, "legB": -28, "kneeB": 52}, "in_out_sine"),
	_k(SK_UP, [13, -36, 214], {"torso": 2, "spine": -8, "squash": 0.16, "rootX": 4, "head": 2, "legF": 34, "kneeF": 14, "legB": -34, "kneeB": 4}, "in_quad"),
	_k(0.36, [7, -37, 256], {"torso": -16, "spine": -20, "twist": -7, "hips": 4, "squash": 0.10, "head": 10, "legF": 46, "kneeF": 80, "legB": -6, "kneeB": 84}, "out_quad"),
	_k(0.46, [5, -37, 266], {"torso": -19, "spine": -22, "twist": -8, "hips": 4, "squash": 0.10, "head": 12, "legF": 52, "kneeF": 86, "legB": 0, "kneeB": 92}),
	_k(0.505, [18, -32, 210], {"torso": 6, "spine": -8, "squash": 0.12, "head": 4, "legF": 54, "kneeF": 50, "legB": -20, "kneeB": 50}, "in_quad"),
	_k(SK_T, [31, 14, 82], {"torso": 50, "spine": 26, "twist": 10, "hips": -6, "squash": -0.28, "rootX": 12, "head": -24, "legF": 62, "kneeF": 88, "legB": -50, "kneeB": 2}, "in_cubic", 1),
	_k(0.68, [29, 12, 98], {"torso": 50, "spine": 26, "twist": 10, "hips": -6, "squash": -0.24, "rootX": 12, "head": -24, "legF": 62, "kneeF": 86, "legB": -50, "kneeB": 2}, "out_quad", 1),
	_k(0.78, [25, 16, 92], {"torso": 34, "spine": 15, "twist": 6, "squash": -0.05, "rootX": 9, "head": -12, "legF": 52, "kneeF": 62, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.87, [19, 9, 128], {"torso": 12, "spine": 5, "twist": 2, "squash": 0.0, "rootX": 5, "legF": 38, "kneeF": 34, "legB": -31, "kneeB": 1}, "in_quad", 0, 90),
	_k(0.93, [14, 10, 194], {"torso": 7, "spine": 3, "squash": 0.02, "rootX": 3, "legF": 31, "kneeF": 20, "legB": -26, "kneeB": 3}, "linear", 0, 150),
	_k(1.0, AX0, {"torso": 4, "rootX": 1}, "settle", 0, 180),
], {"lag": {"head": 0.02}})


## 2, awakened: the same swing, and the second blade back the way it came. (The two keys on one moment are one
## pose: the angle steps a full turn there, so that he can end it over the shoulder.)
static var C_FLAT2: Array = _clip([
	_k(0.0, [15, 17, 36], {"torso": 16, "spine": 9, "twist": 4, "squash": -0.07, "rootX": 3, "head": -2, "legF": 42, "kneeF": 40, "legB": -34, "kneeB": 2}, "linear", 0, 330),
	_k(0.13, [-7, 20, -78], {"torso": 20, "spine": 10, "twist": 9, "hips": 4, "squash": -0.16, "rootX": -5, "head": -8, "legF": 54, "kneeF": 62, "legB": -38, "kneeB": 16}, "out_quad", 0, 360),
	_k(0.25, [-12, 18, -104], {"torso": 21, "spine": 10, "twist": 10, "hips": 5, "squash": -0.19, "rootX": -8, "head": -8, "legF": 56, "kneeF": 66, "legB": -38, "kneeB": 20}, "linear", 0, 360),
	_k(0.285, [-2, 20, -58], {"torso": 22, "spine": 6, "twist": 6, "squash": -0.12, "rootX": 6, "head": -6, "legF": 64, "kneeF": 60, "legB": -38, "kneeB": 6}, "in_quad", 0, 360),
	_k(FLAT2_T1, [32, 6, 110], {"torso": 22, "spine": 12, "twist": -9, "hips": -5, "squash": -0.14, "rootX": 15, "head": -12, "legF": 62, "kneeF": 60, "legB": -50, "kneeB": 0}, "in_cubic", 1, 360),
	_k(0.42, [31, 1, 134], {"torso": 12, "spine": 2, "twist": -12, "hips": -5, "squash": -0.10, "rootX": 14, "head": -7, "legF": 60, "kneeF": 56, "legB": -50, "kneeB": 0}, "out_quad", 0, 360),
	_k(0.53, [29, -1, 150], {"torso": 6, "spine": -4, "twist": -13, "hips": -5, "squash": -0.15, "rootX": 11, "head": -4, "legF": 58, "kneeF": 58, "legB": -48, "kneeB": 4}, "in_out_sine", 0, 360),
	_k(FLAT2_T2, [28, 12, 62], {"torso": 26, "spine": 13, "twist": 6, "hips": 3, "squash": -0.15, "rootX": 15, "head": -12, "legF": 64, "kneeF": 66, "legB": -48, "kneeB": 0}, "in_cubic", 1, 360),
	_k(0.66, [2, 21, -66], {"torso": 24, "spine": 11, "twist": 11, "hips": 4, "squash": -0.16, "rootX": 8, "head": -9, "legF": 60, "kneeF": 64, "legB": -44, "kneeB": 4}, "out_quad", 1, 360),
	_k(0.77, [-5, 19, -84], {"torso": 16, "spine": 8, "twist": 8, "squash": -0.06, "rootX": 4, "head": -4, "legF": 48, "kneeF": 48, "legB": -36, "kneeB": 4}, "out_back", 0, 360),
	_k(0.77001, [-5, 19, 276], {"torso": 16, "spine": 8, "twist": 8, "squash": -0.06, "rootX": 4, "head": -4, "legF": 48, "kneeF": 48, "legB": -36, "kneeB": 4}, "linear", 0, 360),
	_k(1.0, AX1, {"torso": 3}, "in_out_quad", 0, 180),
], {"lag": {"head": 0.03}})

const DOWN_F := {"torso": 50, "spine": 26, "twist": 10, "hips": -6, "squash": -0.26, "rootX": 12, "head": -24, "legF": 62, "kneeF": 88, "legB": -50, "kneeB": 2}
const DOWN_B := {"torso": 48, "spine": 25, "twist": -4, "hips": 6, "squash": -0.26, "rootX": 12, "head": -24, "legF": -50, "kneeF": 2, "legB": 62, "kneeB": 88}

## 내려찍기, awakened: the hop, and then twice more, a step further each time, one foot after the other.
static var C_LEAP3: Array = _clip([
	_k(0.0, [20, -8, 210], {"torso": 12, "spine": 8, "squash": -0.12, "head": 0, "legF": 46, "kneeF": 56, "legB": -30, "kneeB": 24}, "linear", 0, 60),
	_k(0.05, [15, -29, 228], {"torso": 13, "spine": 9, "squash": -0.25, "rootX": -3, "head": -4, "legF": 62, "kneeF": 88, "legB": -30, "kneeB": 48}, "out_quad"),
	_k(SK3_UP, [13, -36, 216], {"torso": 2, "spine": -8, "squash": 0.16, "rootX": 4, "head": 2, "legF": 34, "kneeF": 14, "legB": -34, "kneeB": 4}, "in_quad"),
	_k(0.18, [7, -37, 256], {"torso": -16, "spine": -20, "twist": -7, "hips": 4, "squash": 0.10, "head": 10, "legF": 46, "kneeF": 80, "legB": -6, "kneeB": 84}, "out_quad"),
	_k(0.25, [5, -37, 266], {"torso": -19, "spine": -22, "twist": -8, "hips": 4, "squash": 0.10, "head": 12, "legF": 52, "kneeF": 86, "legB": 0, "kneeB": 92}),
	_k(0.275, [18, -32, 210], {"torso": 6, "spine": -8, "squash": 0.12, "head": 4, "legF": 54, "kneeF": 50, "legB": -20, "kneeB": 50}, "in_quad"),
	_k(SK3_T[0], [31, 14, 82], DOWN_F, "in_cubic", 1),
	_k(0.355, [29, 12, 98], DOWN_F, "out_quad", 1),
	_k(0.41, [22, -16, 176], {"torso": 12, "spine": 4, "squash": 0.08, "rootX": 4, "head": -2, "legF": 6, "kneeF": 30, "legB": 34, "kneeB": 74}, "in_out_quad"),
	_k(0.46, [8, -37, 246], {"torso": -14, "spine": -16, "twist": 4, "squash": 0.12, "head": 8, "legF": -10, "kneeF": 26, "legB": 50, "kneeB": 60}, "out_quad"),
	_k(0.495, [16, -33, 214], {"torso": 2, "spine": -8, "squash": 0.10, "head": 4, "legF": -22, "kneeF": 24, "legB": 56, "kneeB": 52}, "in_quad"),
	_k(SK3_T[1], [31, 13, 82], DOWN_B, "in_cubic", 1),
	_k(0.575, [29, 11, 98], DOWN_B, "out_quad", 1),
	_k(0.63, [22, -16, 176], {"torso": 12, "spine": 4, "squash": 0.08, "rootX": 4, "head": -2, "legF": 34, "kneeF": 74, "legB": 6, "kneeB": 30}, "in_out_quad"),
	_k(0.685, [6, -38, 256], {"torso": -20, "spine": -22, "twist": -7, "hips": 4, "squash": 0.16, "head": 12, "legF": 48, "kneeF": 66, "legB": -8, "kneeB": 40}, "out_quad"),
	_k(0.715, [16, -33, 214], {"torso": 4, "spine": -8, "squash": 0.12, "head": 4, "legF": 56, "kneeF": 54, "legB": -22, "kneeB": 30}, "in_quad"),
	_k(SK3_T[2], [31, 15, 82], DOWN_F, "in_cubic", 1),
	_k(0.83, [29, 13, 98], DOWN_F, "out_quad", 1),
	_k(0.89, [25, 16, 92], {"torso": 34, "spine": 15, "twist": 6, "squash": -0.05, "rootX": 9, "head": -12, "legF": 52, "kneeF": 62, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.93, [18, 8, 140], {"torso": 12, "spine": 5, "twist": 2, "squash": 0.0, "rootX": 5, "legF": 38, "kneeF": 34, "legB": -31, "kneeB": 1}, "in_quad", 0, 90),
	_k(0.965, [12, 11, 212], {"torso": 7, "spine": 3, "squash": 0.02, "rootX": 3, "legF": 31, "kneeF": 20, "legB": -26, "kneeB": 3}, "linear", 0, 160),
	_k(1.0, AX1, {"torso": 4, "rootX": 1}, "out_quad", 0, 180),
], {"lag": {"head": 0.012}})

## The win gesture: he heaves the axe up and lets it drop back on his shoulder, the other hand on his hip, and
## out comes a heavy breath. ("off" = the back arm of a key when that hand is not on the handle.)
const W_THUD := 0.27
const W_PUFF := 0.46
static var C_WIN: Array = _win_keys(AX0, 263.0)
static var C_WIN_AW: Array = _win_keys(AX1, 272.0)


## `deg` = how it lies on the shoulder: nearly level, the blade hanging down behind him.
static func _win_keys(rest: Array[float], deg: float) -> Array:
	return _clip([
		_k(0.0, rest, {}, "linear", 0, 180),
		_k(0.13, [10, -5, 222], {"torso": -5, "spine": -5, "twist": -2, "squash": 0.07, "rootX": -2, "head": 3, "legF": 21, "kneeF": 2, "legB": -19, "kneeB": 2}, "out_quad", 0, 180),
		_off(_k(W_THUD, [11, 10, deg + 5.0], {"torso": 12, "spine": 8, "twist": 2, "squash": -0.12, "rootX": 1, "head": 6, "legF": 30, "kneeF": 32, "legB": -27, "kneeB": 14}, "in_quad", 0, 180), -14, 66),
		_off(_k(0.40, [9, 2, deg - 5.0], {"torso": -10, "spine": -10, "twist": -2, "squash": 0.07, "rootX": -4, "head": -6, "legF": 24, "kneeF": 4, "legB": -20, "kneeB": 2}, "in_out_quad", 0, 180), -50, 104),
		_off(_k(0.52, [10, 6, deg + 1.0], {"torso": 6, "spine": 9, "twist": 0, "squash": -0.05, "rootX": -1, "head": 11, "legF": 25, "kneeF": 10, "legB": -23, "kneeB": 6}, "out_quad", 0, 180), -44, 98),
		_off(_k(0.83, [10, 4, deg], {"torso": 3, "spine": 6, "twist": 0, "squash": -0.02, "rootX": -1, "head": 8, "legF": 25, "kneeF": 8, "legB": -23, "kneeB": 5}, "in_out_sine", 0, 180), -46, 99),
		_k(1.0, rest, {}, "in_out_quad", 0, 180),
	], {"lag": {"head": 0.03}})


static func _off(key: Dictionary, arm: float, elbow: float) -> Dictionary:
	key["off"] = Vector2(arm, elbow)
	return key


## The awakening: the axe stood on its end in front of him, head bowed; it grows its second blade and he his
## tail; up over his head with it, and into the ground.
static var C_CINE: Array = _clip([
	_k(0.0, [20, -4, 196], {"torso": -4, "spine": -4, "squash": 0.06, "head": 4, "legF": 26, "kneeF": 10, "legB": -24, "kneeB": 2}, "linear", 0, 90),
	_k(0.09, [21, -16, 184], {"torso": -10, "spine": -8, "squash": 0.12, "rootY": -4, "head": 8, "legF": 24, "kneeF": 6, "legB": -22, "kneeB": 2}, "out_quad"),
	_k(CINE_T_PLANT, [24, 9, 180], {"torso": 12, "spine": 10, "squash": -0.10, "rootX": 2, "head": 14, "legF": 30, "kneeF": 26, "legB": -26, "kneeB": 8}, "in_cubic"),
	_k(0.38, [24, 10, 180], {"torso": 14, "spine": 12, "squash": -0.12, "rootX": 2, "head": 20, "legF": 32, "kneeF": 30, "legB": -26, "kneeB": 10}, "in_out_sine"),
	_k(CINE_T_GROW, [24, 3, 180], {"torso": -2, "spine": -2, "squash": 0.06, "rootX": 1, "head": -8, "legF": 24, "kneeF": 10, "legB": -23, "kneeB": 3}, "out_back"),
	_k(0.53, [22, 9, 184], {"torso": 8, "spine": 6, "squash": -0.12, "rootX": 1, "head": 2, "legF": 34, "kneeF": 36, "legB": -27, "kneeB": 14}, "in_out_quad"),
	_k(0.60, [10, -36, 214], {"torso": -12, "spine": -14, "twist": -5, "squash": 0.16, "rootX": -5, "rootY": -5, "head": 6, "legF": 24, "kneeF": 4, "legB": -19, "kneeB": 4}, "out_quad"),
	_k(0.655, [7, -38, 250], {"torso": -20, "spine": -20, "twist": -7, "hips": 4, "squash": 0.16, "rootX": -8, "rootY": -5, "head": 10, "legF": 27, "kneeF": 2, "legB": -16, "kneeB": 6}, "in_out_sine"),
	_k(0.68, [17, -33, 212], {"torso": 0, "spine": -10, "twist": -2, "squash": 0.08, "rootX": 5, "rootY": -5, "head": 4, "legF": 56, "kneeF": 58, "legB": -24, "kneeB": 6}, "in_quad"),
	_k(CINE_T_SLAM, [31, 13, 82], DOWN_F, "in_cubic", 1),
	_k(0.83, [29, 12, 97], DOWN_F, "out_quad", 1),
	_k(0.90, [25, 15, 92], {"torso": 34, "spine": 15, "twist": 6, "squash": -0.05, "rootX": 12, "head": -12, "legF": 52, "kneeF": 60, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.94, [18, 8, 140], {"torso": 12, "spine": 5, "twist": 2, "squash": 0.0, "rootX": 6, "head": 0, "legF": 40, "kneeF": 36, "legB": -31, "kneeB": 1}, "in_quad", 0, 90),
	_k(0.97, [12, 11, 212], {"torso": 7, "spine": 3, "squash": 0.02, "rootX": 3, "legF": 31, "kneeF": 20, "legB": -26, "kneeB": 3}, "linear", 0, 160),
	_k(1.0, AX1, {"torso": 4, "rootX": 1}, "out_quad", 0, 180),
])

## The colour of his hits (Player.job_accent).
var accent: Color = Pal.AXE

var _acts: Array[Dictionary] = []
var _act_flat2: Dictionary = {}
var _act_slam: Dictionary = {}
var _act_slam3: Dictionary = {}
var _look_awake: bool = false

# the harder swing after an execution
var _hot: bool = false
var _hot_from: int = -1           # the swing that earned it (it does not feed itself)
var _hot_key: int = 0             # the swing that spends it
# the skill
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _cast_paid: int = -1          # the cast that has had its seconds back
# the hood's tail: 0 = hanging .. 1 = blown back, on a loose spring behind the speed of his head
var _wind: float = 0.0
var _wind_v: float = 0.0
var _head_x: float = 0.0
# 0 → 1 while the second blade and the tail grow
var _grown: float = 0.0
# the arm the drawing borrows for a moment (_hold)
var _was_el: Vector2 = Vector2.ZERO
var _was_ha: Vector2 = Vector2.ZERO
var _was_bow: float = 0.0
# how the axe lies on the frame being drawn (_lie)
var _bx: Vector2 = Vector2.RIGHT
var _by: Vector2 = Vector2.DOWN

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_n: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"axe"
	name = "집행자"
	title = "큰 도끼로 끝내기"
	tags = "근접 / 넓게 / 느림"
	tagline = "느리지만 넓게 찍고, 약해진 적은 바로 끝낸다."
	glyph = "집"
	base_stats = {"max_hp": 140.0, "atk": 10.5, "aspd": 0.92, "move": 240.0, "def": 0.20, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "내려찍기"
	skill_icon = &"axe_slam"
	skill_cd = SK_CD
	combo_len = 3
	aim_range = 170.0
	engage_range = 106.0
	stance = STANCE_A
	run_style = RUN_A
	moves = {&"start": [M_START, 0.24], &"stop": [M_STOP, 0.52], &"turn": [M_TURN, 0.34], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.5, "accel": 0.75, "stop": 0.8}
	awake_gain = {"max_hp": 58.0, "atk": 0.25, "aspd": 0.10}
	awaken_name = "수석 집행자"
	awaken_title = "집행자 각성"
	awaken_tagline = "도끼날이 둘이 되고, 내려찍기를 세 번 한다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"axe_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_CHOP, "move": 0.85, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.55, "aim_back": 0.0, "strike_t": STRIKE[0], "lunge": {"from": 0.32, "to": STRIKE[0] - 0.01, "dist": 34.0, "stop": 40.0},
			"events": [{"t": STRIKE[0] - 0.06, "fn": _snd_swing}, {"t": STRIKE[0], "fn": _chop_hit}],
		},
		{
			"id": &"axe_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_FLAT, "move": 0.85, "cancel": 0.66, "blend": 0.05,
			"aim_pose": 0.5, "aim_back": 0.0, "strike_t": STRIKE[1], "lunge": {"from": 0.32, "to": STRIKE[1], "dist": 24.0, "stop": 40.0},
			"events": [{"t": STRIKE[1] - 0.06, "fn": _snd_swing}, {"t": STRIKE[1], "fn": _flat_hit}],
		},
		{
			"id": &"axe_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_SLAM, "move": 0.85, "cancel": 0.72, "blend": 0.05,
			"aim_pose": 0.3, "aim_back": 0.0, "strike_t": STRIKE[2], "lunge": {"from": 0.36, "to": STRIKE[2] - 0.01, "dist": 40.0, "stop": 42.0},
			"events": [{"t": STRIKE[2] - 0.07, "fn": _snd_swing}, {"t": STRIKE[2], "fn": _slam_hit}],
		},
	]
	_act_slam = {
		"id": &"axe_slam", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": C_LEAP, "move": 0.0, "legs": false, "aim_range": 260.0,
		"aim_pose": 0.0, "armor": [0.0, 0.72], "cancel": 0.78, "blend": 0.05,
		"on_start": _leap_start, "on_update": _leap_move, "on_end": _leap_end,
		"events": [{"t": SK_UP, "fn": _leap_off}, {"t": SK_T - 0.06, "fn": _snd_big}, {"t": SK_T, "fn": _leap_hit}],
		"strikes": [SK_T],
	}
	_act_flat2 = {
		"id": &"axe_2", "kind": &"basic", "dur": FLAT2_DUR, "aspd": true, "clip": C_FLAT2, "move": 0.85, "cancel": 0.76, "blend": 0.05,
		"aim_pose": 0.5, "aim_back": 0.0, "strike_t": FLAT2_T1, "lunge": {"from": 0.26, "to": FLAT2_T1, "dist": 24.0, "stop": 40.0},
		"events": [{"t": FLAT2_T1 - 0.05, "fn": _snd_swing}, {"t": FLAT2_T1, "fn": _flat_hit}, {"t": FLAT2_T2 - 0.05, "fn": _snd_swing}, {"t": FLAT2_T2, "fn": _flat_back}],
	}
	_act_slam3 = {
		"id": &"axe_slam", "kind": &"skill", "dur": SK3_DUR, "aspd": false, "clip": C_LEAP3, "move": 0.0, "legs": false, "aim_range": 260.0,
		"aim_pose": 0.0, "armor": [0.0, 0.85], "cancel": 0.87, "blend": 0.05,
		"on_start": _leap_start, "on_update": _walk_move, "on_end": _leap_end, "strikes": SK3_T,
		"events": [
			{"t": SK3_UP, "fn": _leap_off}, {"t": SK3_T[0] - 0.035, "fn": _snd_big}, {"t": SK3_T[0], "fn": _walk_hit.bind(0)},
			{"t": SK3_T[0] + 0.07, "fn": _walk_step}, {"t": SK3_T[1] - 0.035, "fn": _snd_big}, {"t": SK3_T[1], "fn": _walk_hit.bind(1)},
			{"t": SK3_T[1] + 0.07, "fn": _walk_step}, {"t": SK3_T[2] - 0.035, "fn": _snd_big}, {"t": SK3_T[2], "fn": _walk_hit.bind(2)},
		],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_hot = false
	_hot_key = 0
	_cast_paid = -1
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.on(&"hit", _on_hit, &"job")
	p.keep(&"axe_hot", func() -> float: return 1.0 if _hot else 0.0, func(v: float) -> void:
		_hot = v > 0.5
		_hot_from = -1)


func basic(_p: Player, step: int) -> Dictionary:
	return _act_flat2 if awakened and step == 1 else _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_slam3 if awakened else _act_slam


func update(p: Player, dt: float) -> void:
	if dt > 0.0:
		if _awake() and _grown < 1.0:
			_grown = minf(1.0, _grown + dt / 0.26)
		var x := p.position.x + p.j.p[Rig.J_HEAD].x * p.facing
		var ahead := clampf(maxf((x - _head_x) * float(p.facing), absf(p.vel.y) * 0.7 * dt) / dt / 260.0, -0.6, 1.25)
		_head_x = x
		_wind_v += ((ahead - _wind) * 110.0 - _wind_v * 13.0) * dt
		_wind = clampf(_wind + _wind_v * dt, -0.35, 1.3)


## Where he carries it when he does nothing else.
func _carry() -> Array[float]:
	return AX1 if _awake() else AX0


func win_clip() -> Dictionary:
	return win(&"axe_win", C_WIN_AW if _awake() else C_WIN, 0.75, [0.46, 0.83], {"events": [{"t": W_THUD, "fn": _win_thud}, {"t": W_PUFF, "fn": _win_puff}]})


func open_clip() -> Dictionary:
	return open_move(&"axe_open", C_OPEN_AW if _awake() else C_OPEN, 0.95, {"events": [{"t": OP_UP - 0.04, "fn": _snd_swing}, {"t": OP_THUD, "fn": _win_thud}]})


func _win_thud(_p: Player) -> void:
	Sfx.play(&"jump_land", 0.5, 0.75)


func _win_puff(_p: Player) -> void:
	Sfx.play(&"dash", 0.16, 0.55)


## The breath: three puffs out of the hood, ahead of him and a little down, that swell, tear and are gone.
func _draw_puff(ci: CanvasItem, j: Rig.Joints, f: float) -> void:
	var up := j.head_ax if j.head_ax.length_squared() > 0.5 else Vector2.UP
	var mouth := j.p[Rig.J_HEAD] + (Vector2(-up.y, up.x) * 15.0 - up * 5.0) * j.s
	for i in 3:
		var u := (f - W_PUFF - 0.035 * float(i)) / (0.36 - 0.03 * float(i))
		if u <= 0.0 or u >= 1.0:
			continue
		var go := 1.0 - (1.0 - u) * (1.0 - u)
		var at := mouth + Vector2(go * (30.0 - 8.5 * float(i)), go * (3.0 + 5.0 * float(i % 2)) - 7.0 * u * u) * j.s
		Brush.put(ci, A_BREATH, 0 if u < 0.3 else (1 if u < 0.72 else 2), 0, at, Vector2.RIGHT.rotated(0.7 * float(i)), (9.6 - 1.5 * float(i)) * (0.5 + 0.5 * go) * j.s, Pal.AXE)


static var STOP_U := PackedFloat32Array([0.0, 0.12, 0.42, 0.56, 0.84, 1.0])
static var STOP_K := PackedFloat32Array([0.0, 0.12, 1.0, 0.94, -0.06, 0.0])


## Now and then he shrugs the axe back into place on his shoulder.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var ax := _carry()
	var st := p.stop_frac() if p != null else -1.0
	if st >= 0.0:
		# braking: the axe goes on over his shoulder, hangs in front of him, and he hauls it back
		var go := Rig.keyed(STOP_U, STOP_K, st)
		_hands(out, lerpf(ax[0], 25.0, go), lerpf(ax[1], -2.0, go), lerpf(ax[2], 128.0, go), 180.0 - 60.0 * go, stance[Rig.ARM_F], stance[Rig.ARM_B])
		return
	var turn := ax[2] + 1.2 * sin(time * 2.1)
	var y := ax[1] + 0.5 * sin(time * 2.1 + 0.6)
	var u := fposmod(time + 2.4, 4.6) / 0.62
	if u < 1.0:
		var up := sin(u * PI) * (1.0 - 0.3 * u)
		y -= 5.0 * up
		out[Rig.TORSO] -= 3.0 * up
		out[Rig.SQUASH] += 0.025 * sin(u * TAU)
		turn -= 9.0 * sin(u * TAU) * (1.0 - u)
	_hands(out, ax[0], y, turn, 180.0, stance[Rig.ARM_F], stance[Rig.ARM_B])


## It lies where he carries it and rides the steps, a beat late.
func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase * STEP_K, run_style)
	var s2 := sin(phase * STEP_K * 2.0 - 0.9)
	var ax := _carry()
	var deg := 268.0 + s2 * 4.0 if _awake() else 246.0 + s2 * 7.0
	var back := 0.0
	if p != null:
		# setting off, turning: the axe stays where it was and is pulled after him
		var u := maxf(p.start_frac(), p.turn_frac())
		if u >= 0.0:
			back = (1.0 - u) * (1.0 - u)
	_hands(out, ax[0] + 3.0 - 7.0 * back, ax[1] - 1.0 + s2 * 2.4 + 3.0 * back, deg + 30.0 * back, 180.0, stance[Rig.ARM_F], stance[Rig.ARM_B])


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("큰 도끼 세 번", "찍고, 넓게 휘두르고, 땅을 내려쳐 둘레를 기절시킨다. 한 번 한 번이 느리고 무겁다.",
			[["찍기", MULT[0], "b1"], ["넓게 휘두르기", MULT[1], "b2"], ["땅 내려치기", MULT[2], "b3"]], [["닿는 거리", share(REACH[0])], ["내려치기의 기절", sec(SLAM_STUN)]]),
		fact("특성", "처형", "맞고 체력이 조금 남은 적은 그 자리에서 쓰러진다. 정예와 보스는 안 된다.",
			[["쓰러뜨리는 체력", pct(LINE_AT) + " 이하", "t_line"], ["처형한 뒤 다음 평타", "피해 +" + pct(HOT), "t_hot"]]),
		fact("스킬", skill_label, "뛰어올라 도끼로 땅을 찍는다. 둥글게 맞은 적이 모두 기절한다.",
			[["한 적에게", pct(SK_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["처형하면", "쿨타임 -" + sec(SK_BACK)], ["찍는 넓이", share(SK_R)], ["기절", sec(SK_STUN)]]),
		fact("각성", awaken_name, "도끼날이 둘이 되어 휘두르기가 되돌아오며 또 벤다. 스킬은 앞으로 가며 세 번 찍는다.",
			gain_nums(awake_gain, awake_heal) + [["쓰러뜨리는 체력", pct(LINE_AWAKE) + " 이하", "t_line2"], ["넓게 휘두르기", "%s + %s" % [pct(MULT[1]), pct(BACK_MULT)], "a_b2"], ["스킬 세 번", "한 번에 " + pct(SK3_MULT)]]),
		fact("강점", "", "약해진 적을 바로 끝낸다. 체력이 많은 적일수록 마지막 몫을 크게 아낀다."),
		fact("약점", "", "손이 가장 느리다. 한 번 헛치면 그동안 맞는다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 찍고, 넓게 휘두르고, 땅을 내려친다", "특성 · 처형: 체력 %s 이하면 처형, 다음 평타 +%s" % [pct(LINE_AT), pct(HOT)], "스킬 · 내려찍기: 둥글게 %s, 처형하면 %s 빨리 찬다" % [pct(SK_MULT), sec(SK_BACK)]]


func awaken_lines() -> Array[String]:
	return ["두 번째 평타가 돌아오면서 한 번 더 벤다", "처형하는 체력이 %s에서 %s가 된다" % [pct(LINE_AT), pct(LINE_AWAKE)], "앞으로 걸으며 세 번 내려찍는다"]


# --- 처형 --------------------------------------------------------------------------------------------------------

## The share of its life at which this enemy falls to him (0 = never).
func line_for(e: Enemy) -> float:
	if e.leads():
		return 0.0
	if e.is_elite:
		return TR_ELITE if has_trait(&"elite") else 0.0
	return (LINE_AWAKE if awakened else LINE_AT) + (TR_EARLY if has_trait(&"early") else 0.0)


func _on_hit(h: Hit, e: Enemy) -> void:
	if h.echo or not h.is_direct():
		return
	var at := line_for(e)
	if at <= 0.0 or e.hp > e.max_hp * at:
		return
	if not e.dead:
		# the kill is credited to this hit: the world counts it and fires the kill hooks right after
		# (what falls only because 빠른 처형 raised the line is that card's)
		var early := e.hp > e.max_hp * (LINE_AWAKE if awakened else LINE_AT)
		Tally.finish(&"trait:axe:elite" if e.is_elite else (&"trait:axe:early" if early else Tally.OWN), e)
		e.die(h)
		h.killed = true
	_executed(G.player, h, e)


func _executed(p: Player, h: Hit, e: Enemy) -> void:
	_hot = true
	_hot_from = h.swing_id if h.src == &"basic" else -1
	if h.src == &"skill" and _cast_paid != h.cast_id:
		_cast_paid = h.cast_id
		p.cd_skill.refund(SK_BACK)
	if has_trait(&"refund"):
		p.cd_skill.refund(TR_REFUND)
	if has_trait(&"rush"):
		p.stats.add(&"axe_rush", &"move", TR_RUSH, "buff", G.t + TR_RUSH_T)
		p.set_buff(&"axe_rush", "달", TR_RUSH_T)
	if has_trait(&"ring"):
		p.world.defer(0.05, _ring.bind(p, e.position))
	_fx_execute(p, e)


## 전용 옆으로 퍼지기: the blow goes on into whoever stands close.
func _ring(p: Player, at: Vector2) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var r := TR_RING_R * p.area()
	_fx_ring(at, r)
	p.world.strike_circle(at, r, Hit.make(&"proc", TR_RING, &"light").with_tag(&"axe_ring").with_origin(at).with_knock(16.0).with_accent(Pal.AXE))


func _on_pre_hit(h: Hit, e: Enemy) -> void:
	if h.echo or not h.is_direct():
		return
	var k := 1.0
	if h.src == &"basic":
		if _hot and h.swing_id != _hot_from:
			_hot = false
			_hot_key = h.swing_id
		if _hot_key != 0 and _hot_key == h.swing_id:
			k *= 1.0 + HOT
			Tally.more(h, Tally.OWN, k)
			h.accent = Pal.AXE
	if has_trait(&"weak") and e.hp <= e.max_hp * 0.5:
		k *= 1.0 + TR_WEAK
		Tally.more(h, &"trait:axe:weak", 1.0 + TR_WEAK)
	h.mult *= k
	h.flat *= k


func _on_pre_hurt(h: Hit) -> void:
	var p := G.player
	if p == null or not has_trait(&"guard") or not p.acting() or p.act.get("id", &"") != &"axe_slam":
		return
	if p.act_frac() < (SK3_T[2] if awakened else SK_T):
		h.amount *= 1.0 - TR_GUARD


# --- basics ---------------------------------------------------------------------------------------------------

func _reach(step: int) -> float:
	return REACH[step] * (AWAKE_REACH if awakened else 1.0)


## The weight of the axe is in how long the picture stands still, not in more things drawn: many are hit at once.
func _weigh(p: Player, sec: float, hits: int) -> void:
	if hits > 0:
		p.world.add_hitstop(sec)
		if sec >= 0.09:
			Sfx.play(&"heavy_axe", 0.8)          # the slam: a basic, but it falls like a skill
		G.haptic(12)


func _chop_hit(p: Player) -> void:
	_fx_chop(p, _reach(0) * p.area())
	_weigh(p, 0.075, p.melee(Hit.make(&"basic", MULT[0], &"blade").with_tag(&"axe_1").with_knock(44.0), _reach(0), HALF[0]))


func _flat_hit(p: Player) -> void:
	_fx_flat(p, _reach(1) * p.area(), 1.0)
	_weigh(p, 0.06, p.melee(Hit.make(&"basic", MULT[1], &"blade").with_tag(&"axe_2").with_knock(54.0), _reach(1), HALF[1]))


## Awakened: the second blade, on the way back.
func _flat_back(p: Player) -> void:
	_fx_flat(p, _reach(1) * p.area(), -1.0)
	p.melee(Hit.make(&"basic", BACK_MULT, &"blade").with_tag(&"axe_2b").with_knock(-20.0), _reach(1), HALF[1])


func _slam_hit(p: Player) -> void:
	var r := _reach(2) * p.area()
	var at := p.position + p.aim * SLAM_AHEAD
	_fx_slam(p, at, r)
	var h := Hit.make(&"basic", MULT[2], &"blade").with_tag(&"axe_3").with_knock(26.0).with_stun(SLAM_STUN).with_origin(at)
	h.swing_id = p.begin_swing(h.tag)
	_weigh(p, 0.09, p.world.strike_circle(at, r, h))


# --- 내려찍기 --------------------------------------------------------------------------------------------------------

func _slam_r() -> float:
	return SK_R * (1.0 + (TR_WIDE if has_trait(&"wide") else 0.0))


## The enemy with the most others round it, within the hop (a tie: the nearest). null = nobody.
func _thickest(p: Player, reach: float, r: float) -> Enemy:
	var best: Enemy = null
	var best_n := 0
	var best_d := INF
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var dist := e.position.distance_to(p.position)
		if dist - e.radius > reach:
			continue
		var n := p.world.enemies_in_circle(e.position, r * 0.8).size()
		if n > best_n or (n == best_n and dist < best_d):
			best = e
			best_n = n
			best_d = dist
	return best


## Where he comes down so that the axe lands on `e`: beside it, on his own side of it, no further than `most`.
func _beside(p: Player, e: Enemy, most: float) -> Vector2:
	if e == null:
		p.face_dir(p.aim)
		return Mx.clamp_to_rect(p.position + p.aim * minf(most, 60.0), Cfg.ARENA, Cfg.ARENA_PAD)
	var dx := e.position.x - p.position.x
	if absf(dx) > 6.0:
		p.facing = 1 if dx > 0.0 else -1
	var to := e.position - Vector2(SK_AHEAD * float(p.facing), 0.0)
	return Mx.clamp_to_rect(p.position + (to - p.position).limit_length(most), Cfg.ARENA, Cfg.ARENA_PAD)


func _leap_start(p: Player) -> void:
	_from = p.position
	_to = _beside(p, _thickest(p, SK_HOP + SK_AHEAD, _slam_r()), SK_HOP)
	p.aim = Vector2(float(p.facing), 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"thrust", 0.6, 0.6)
	_fx_raise(p)


func _leap_off(p: Player) -> void:
	Sfx.play(&"dash", 0.6, 0.8)
	_fx_leap(p)


func _leap_move(p: Player, f: float, _dt: float) -> void:
	if f < SK_UP or f >= SK_T:
		return
	var u := (f - SK_UP) / (SK_T - SK_UP)
	p.position = _from.lerp(_to, Mx.ease(Mx.E.OUT_QUAD, u))
	p.z = maxf(SK_APEX * 4.0 * u * (1.0 - u), 0.6)
	p.vz = 0.0


func _leap_end(p: Player, _interrupted: bool) -> void:
	p.z = 0.0
	p.vz = 0.0


func _leap_hit(p: Player) -> void:
	p.position = _to
	p.z = 0.0
	p.vz = 0.0
	_slam_down(p, SK_MULT, 90.0)


# awakened: the hop to them, then two short ones, each beside whoever stands closest ahead

func _walk_move(p: Player, f: float, _dt: float) -> void:
	for i in 3:
		var a := SK3_UP if i == 0 else SK3_T[i - 1] + 0.07
		if f >= a and f < SK3_T[i]:
			var u := (f - a) / (SK3_T[i] - a)
			p.position = _from.lerp(_to, Mx.ease(Mx.E.OUT_QUAD, u))
			p.z = maxf((SK_APEX if i == 0 else 20.0 + 8.0 * float(i)) * 4.0 * u * (1.0 - u), 0.6)
			p.vz = 0.0


func _walk_step(p: Player) -> void:
	_from = p.position
	var e := p.world.nearest_enemy(p.position, SK3_STEP + SK_AHEAD + _slam_r())
	_to = _beside(p, e, SK3_STEP) if e != null else Mx.clamp_to_rect(p.position + p.aim * SK3_STEP, Cfg.ARENA, Cfg.ARENA_PAD)
	p.aim = Vector2(float(p.facing), 0.0)


func _walk_hit(p: Player, i: int) -> void:
	p.position = _to
	p.z = 0.0
	p.vz = 0.0
	_slam_down(p, SK3_MULT, 90.0 if i == 2 else 20.0)


func _slam_down(p: Player, mult: float, knock: float) -> void:
	var r := _slam_r() * p.area()
	var at := p.position + p.aim * SK_AHEAD
	_fx_big(p, at, r)
	var h := Hit.make(&"skill", mult, &"blade").with_tag(&"axe_slam").with_origin(at).with_knock(knock, minf(knock * 0.3, 26.0)).with_accent(Pal.AXE)
	h.stun = SK_STUN + (TR_WIDE_STUN if has_trait(&"wide") else 0.0)
	h.cast_id = p.cast_id
	_weigh(p, 0.11, p.world.strike_circle(at, r, h))


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	gain(p, awake_gain, awake_heal)
	p.cd_skill.reset()


## One move with two hits of the eye: the axe stood on the ground, and into it.
func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"axe_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_PLANT, "fn": _cine_plant}, {"t": CINE_T_GROW - 0.02, "fn": _cine_grow}, {"t": CINE_T_SLAM - 0.05, "fn": _snd_big},
			{"t": CINE_T_SLAM, "fn": _cine_slam}, {"t": CINE_T_SLAM + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_plant(p: Player) -> void:
	Sfx.play(&"hit_heavy", 0.8, 0.8)
	G.haptic(2)
	_fx_cine_plant(p)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_grown = 0.0
	_wind_v = 9.0
	Sfx.play(&"sheathe", 1.0, 0.7)
	_fx_cine_grow(p)


func _cine_slam(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	Sfx.play(&"boss_slam", 0.8, 0.9)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_slam(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"axe_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.AXE)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 수석 집행자", Pal.AXE, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"early", "name": "빠른 처형", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "체력 %s 이하면 바로 쓰러뜨린다" % [pct(LINE_AT + TR_EARLY)],
			"detail": "처형하는 체력이 %s에서 %s로, 각성 뒤에는 %s에서 %s로 오른다. 평타, 스킬, 유산 스킬, 달리며 베기로 때려야 한다." % [pct(LINE_AT), pct(LINE_AT + TR_EARLY), pct(LINE_AWAKE), pct(LINE_AWAKE + TR_EARLY)],
		},
		{
			"id": &"refund", "name": "다시 찍을 힘", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "처형할 때마다 스킬이 %s 빨리 찬다" % sec(TR_REFUND),
			"detail": "처형한 적 1명마다 %s씩 줄어든다. 평타로 처형해도 되고, 내려찍기로 처형하면 원래 줄던 %s에 더해진다. 때려서 바로 쓰러뜨려도 처형이다." % [sec(TR_REFUND), sec(SK_BACK)],
		},
		{
			"id": &"ring", "name": "퍼지는 도끼질", "group": "공", "build": "폭발", "rarity": Rarity.RARE,
			"desc": "처형하면 둘레의 적도 %s 피해" % pct(TR_RING),
			"detail": "처형된 적에게서 화면 폭의 1/6쯤 안의 적이 모두 공격력 %s 피해를 받는다. 정예와 보스도 맞는다." % pct(TR_RING),
		},
		{
			"id": &"elite", "name": "정예도 처형", "group": "공", "build": "강적", "rarity": Rarity.RARE,
			"desc": "정예도 체력 %s 이하면 쓰러진다" % pct(TR_ELITE),
			"detail": "평타, 스킬, 유산 스킬, 달리며 베기에 맞고 체력이 %s 이하로 남은 정예를 처형한다. 다음 평타 +%s와 스킬 %s도 똑같이 받는다." % [pct(TR_ELITE), pct(HOT), sec(SK_BACK)],
		},
		{
			"id": &"rush", "name": "처형하고 달리기", "group": "유", "build": "속도", "rarity": Rarity.RARE,
			"desc": "처형하면 이동 속도 +%s" % pct(TR_RUSH),
			"detail": "%s 동안 빨라지고, 그 안에 또 처형하면 %s를 새로 센다. 때려서 바로 쓰러뜨려도 처형이다." % [sec(TR_RUSH_T), sec(TR_RUSH_T)],
		},
		{
			"id": &"wide", "name": "넓게 내려찍기", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "내려찍기가 %s 넓고 더 오래 기절" % pct(TR_WIDE),
			"detail": "내려찍기가 닿는 거리가 %s 늘고, 기절이 %s에서 %s가 된다. 각성 뒤에는 세 번의 내려찍기가 모두 그렇다." % [pct(TR_WIDE), sec(SK_STUN), sec(SK_STUN + TR_WIDE_STUN)],
		},
		{
			"id": &"guard", "name": "버티며 찍기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "내려찍을 때까지 받는 피해 절반",
			"detail": "내려찍기를 시작해서 %s 동안이다. 각성 뒤에는 세 번째로 찍을 때까지 %s쯤이다." % [sec(SK_T * SK_DUR), sec(snappedf(SK3_T[2] * SK3_DUR, 0.1))],
		},
		{
			"id": &"weak", "name": "약해진 적 노리기", "group": "공", "build": "강적", "rarity": Rarity.RARE,
			"desc": "체력이 절반 이하인 적에게 피해 +%s" % pct(TR_WEAK),
			"detail": "평타, 스킬, 유산 스킬, 달리며 베기에 붙는다. 정예와 보스에게도 통한다.",
		},
	]


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"line", "kind": "trait", "name": "처형", "desc": "체력 %s 이하면 바로 쓰러뜨린다" % pct(LEG_LINE),
			"detail": "평타, 스킬, 유산 스킬, 달리며 베기에 맞고 체력이 %s 이하로 남은 적이 쓰러진다." % pct(LEG_LINE),
			"apply": func(p: Player) -> void: _legacy(p, &"line"),
		},
		{
			"id": &"fall", "kind": "basic", "name": "떨어지는 도끼", "desc": "평타 %s번마다 도끼가 찍는다. %s" % [str(LEG_EVERY), pct(LEG_MULT)],
			"detail": "빗나간 평타도 세고, 센 수는 다음 스테이지로 이어진다. 앞쪽 가까운 적에게(없으면 바로 앞에) 떨어져 화면 폭의 1/9쯤 안의 적이 모두 공격력 %s 피해를 받는다." % pct(LEG_MULT),
			"apply": func(p: Player) -> void: _legacy(p, &"fall"),
		},
		{
			"id": &"slam", "kind": "skill", "name": "내려찍기", "desc": "뛰어올라 둥글게 찍는다. %s, 쿨타임 %s" % [pct(LEG_SK_MULT), sec(LEG_CD)],
			"detail": "적이 모인 곳으로 뛰어가 화면 폭의 1/5쯤 안을 찍고 %s 기절시킨다. 뛰는 동안 맞아도 끊기지 않지만 피해는 받는다." % sec(SK_STUN),
			"apply": func(p: Player) -> void: _legacy(p, &"slam"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the counter. The
## sub-job instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"axe_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"axe_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	match which:
		&"line":
			p.off_owner(&"legacy_axe_line")
			p.on(&"hit", _leg_line, &"legacy_axe_line")
		&"fall":
			_leg_n = 0
			p.off_owner(&"legacy_axe_fall")
			p.on(&"basic_swing", _leg_swing, &"legacy_axe_fall")
			p.keep_vars(&"axe_fall", self, [&"_leg_n"])
		&"slam":
			p.set_sub_skill("내려찍기", LEG_CD, _leg_cast, &"sub_axe")


func _leg_line(h: Hit, e: Enemy) -> void:
	if h.echo or not h.is_direct() or e.dead or e.big() or e.hp > e.max_hp * LEG_LINE:
		return
	Tally.finish(&"legacy:axe:line", e)
	e.die(h)
	h.killed = true
	_fx_execute(G.player, e)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_EVERY:
		return
	_leg_n = 0
	var p := G.player
	if p == null or p.dead:
		return
	# on whoever is in front, else a step ahead
	var at := p.position + p.aim * LEG_AHEAD
	var e := p.world.nearest_enemy(p.position + p.aim * 60.0, 130.0)
	if e != null:
		at = e.position
	Sfx.play(&"swing_heavy", 0.6, 1.0)
	_fx_fall(at, float(p.facing), 1.15)
	p.world.defer(LEG_FALL, _leg_fall.bind(p, at))


func _leg_fall(p: Player, at: Vector2) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var r := LEG_R * p.area()
	_break(at, Vector2.RIGHT, r * 1.05, 0.2)
	Sfx.play(&"boss_slam", 0.45, 1.3)
	p.world.strike_circle(at, r, Hit.make(&"proc", LEG_MULT, &"blade").with_tag(&"axe_leg_fall").with_origin(at).with_knock(24.0).with_accent(Pal.AXE))


## The leap on another job: his own weapon stays in his hands, the big axe falls in front of him as he lands.
func _leg_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, SK_HOP + SK_AHEAD + 40.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"torso": 12, "spine": 8, "squash": -0.12, "legF": 46, "kneeF": 56, "legB": -30, "kneeB": 24, "armF": -20, "elbowF": 40, "armB": -30, "elbowB": 40}},
			{"t": 0.21, "p": {"torso": 14, "spine": 10, "squash": -0.27, "rootX": -4, "head": -4, "legF": 64, "kneeF": 92, "legB": -28, "kneeB": 52, "armF": -48, "elbowF": 40, "armB": -56, "elbowB": 40}, "e": "out_quad"},
			{"t": SK_UP, "p": {"torso": 2, "spine": -8, "squash": 0.16, "rootX": 4, "head": 2, "legF": 34, "kneeF": 14, "legB": -34, "kneeB": 4, "armF": 120, "elbowF": 20, "armB": 100, "elbowB": 20}, "e": "in_quad"},
			{"t": 0.38, "p": {"torso": -16, "spine": -20, "squash": 0.10, "head": 10, "legF": 46, "kneeF": 80, "legB": -6, "kneeB": 84, "armF": 176, "elbowF": 18, "armB": 164, "elbowB": 20}, "e": "out_quad"},
			{"t": 0.49, "p": {"torso": -18, "spine": -21, "squash": 0.10, "head": 11, "legF": 52, "kneeF": 86, "legB": 0, "kneeB": 92, "armF": 180, "elbowF": 18, "armB": 168, "elbowB": 20}},
			{"t": SK_T, "p": {"torso": 48, "spine": 25, "twist": 9, "squash": -0.27, "rootX": 10, "head": -22, "legF": 62, "kneeF": 88, "legB": -50, "kneeB": 2, "armF": 62, "elbowF": 8, "armB": 50, "elbowB": 10}, "e": "in_cubic", "smear": 1},
			{"t": 0.70, "hold": true, "p": {"torso": 50}},
			{"t": 0.84, "p": {"torso": 24, "spine": 10, "twist": 4, "rootX": 7, "head": -8, "legF": 48, "kneeF": 56, "legB": -38, "kneeB": 0, "armF": 34, "elbowF": 30, "armB": 20, "elbowB": 30}, "e": "out_back"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"axe_sub_slam", "kind": &"sub", "dur": SK_DUR, "aspd": false, "clip": _leg_clip, "move": 0.0, "legs": false,
		"aim_range": 260.0, "aim_pose": 0.0, "armor": [0.0, 0.72], "cancel": 0.78, "blend": 0.05,
		"on_start": _leap_start, "on_update": _leap_move, "on_end": _leap_end,
		"events": [{"t": SK_UP, "fn": _leap_off}, {"t": SK_T - 0.13, "fn": _leg_drop}, {"t": SK_T - 0.06, "fn": _snd_big}, {"t": SK_T, "fn": _leg_hit}],
		"strikes": [SK_T],
	}


func _leg_drop(p: Player) -> void:
	_fx_fall(_to + p.aim * (SK_AHEAD + 26.0), float(p.facing), 1.5)


func _leg_hit(p: Player) -> void:
	p.position = _to
	p.z = 0.0
	p.vz = 0.0
	var r := SK_R * p.area()
	var at := p.position + p.aim * SK_AHEAD
	_fx_big(p, at, r)
	var h := Hit.make(&"sub", LEG_SK_MULT, &"blade").with_tag(&"axe_sub_slam").with_origin(at).with_knock(80.0, 24.0).with_stun(SK_STUN).with_accent(Pal.AXE)
	h.cast_id = p.cast_id
	_weigh(p, 0.11, p.world.strike_circle(at, r, h))


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_swing(p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.75, 0.94 - 0.07 * float(p.combo_step % 3))


func _snd_big(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 1.0, 0.72)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and (j == p.j or j == p._dead_j)


## The back hand on the handle, on the very frame that is drawn. It slides up the handle when the arm is too
## short for its place. Given back in draw_front: the pose itself is not touched.
func _hold(j: Rig.Joints, off: float = 0.0) -> void:
	_was_el = j.p[Rig.J_EL_B]
	_was_ha = j.p[Rig.J_HA_B]
	_was_bow = j.bow[1]
	var turn := rad_to_deg(j.w_b)
	if _is_hero(j) and (G.player.stun_t > 0.0 or G.player.dead):
		turn = 180.0
	_bx = _lie(j.w_f, turn)
	_by = _lie_edge(j.w_f, turn)
	var sh := j.p[Rig.J_SH_B]
	var h := j.p[Rig.J_HA_F]
	var l := (sh.distance_to(_was_el) + _was_el.distance_to(_was_ha)) * 0.5
	var g := GRIP * j.s
	while g > 5.0 * j.s and (h - _bx * g).distance_squared_to(sh) > l * l * 4.0:
		g -= 2.0 * j.s
	var to := h - _bx * g
	var v := to - sh
	var dist := maxf(v.length(), 1.0)
	l = maxf(l, dist * 0.5)
	var al := acos(clampf(dist / (2.0 * l), -1.0, 1.0))
	j.p[Rig.J_EL_B] = (sh + (v / dist).rotated(al) * l).lerp(_was_el, off)
	j.p[Rig.J_HA_B] = to.lerp(_was_ha, off)
	j.bow[1] = _was_bow * off


## Pointing back or up it passes behind him, ahead of him it is in front.
func _behind() -> bool:
	return _bx.x < 0.3 and (_bx.y < 0.12 or _bx.x < -0.5)


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	var f := win_frac(ci)
	_hold(j, smoothstep(0.14, W_THUD, f) * (1.0 - smoothstep(0.84, 0.97, f)) if f > 0.0 else 0.0)
	if _behind():
		_draw_axe(ci, j)
		# ... behind his head too: the ring of the head has nothing in it
		Ink.disc(ci, j.p[Rig.J_HEAD], j.head_r - 1.0, Pal.LIGHT)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	if _behind():
		var h := j.hand(true)
		Look.grip(ci, h, _bx, j.s, 18.0 if h.y > j.p[Rig.J_NECK].y + 6.0 * j.s else 5.0)
	else:
		_draw_axe(ci, j)
	j.p[Rig.J_EL_B] = _was_el
	j.p[Rig.J_HA_B] = _was_ha
	j.bow[1] = _was_bow
	var hero := _is_hero(j)
	Look.hood(ci, j, _second(hero), _wind + 0.07 * sin(G.t * 15.0) * absf(_wind) if hero else 0.0)
	var f := win_frac(ci)
	if f > W_PUFF:
		_draw_puff(ci, j, f)


func _draw_axe(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(j)
	Look.axe(ci, j.hand(true), _bx, _by, j.s, _second(hero), hero and _hot_now())


## The size of the second blade: 0 = he has none, a spring past 1 while it grows.
func _second(hero: bool) -> float:
	if not _awake():
		return 0.0
	return Mx.ease(Mx.E.OUT_BACK, _grown) if hero and _grown < 1.0 else 1.0


## On another main job: a small axe stuck in the belt at his back.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var up := (j.p[Rig.J_SH] - j.p[Rig.J_HIP]).normalized()
	var d := up.rotated(-0.5)
	var c := j.p[Rig.J_HIP].lerp(j.p[Rig.J_SH], 0.3) - Vector2(-up.y, up.x) * 4.0 * j.s
	Look.axe(ci, c, d, Vector2(d.y, -d.x), 0.42 * j.s, 0.0, false, 5.4)


func _hot_now() -> bool:
	if _hot:
		return true
	var p := G.player
	return p.acting() and p.act.get("kind", &"") == &"basic" and _hot_key != 0 and _hot_key == p.swing_id


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

# his drawings (tools/fx/jobs/axe.py): everything he hits is wood, and it splits
static var A_SWING := Brush.art(&"axe", &"swing")
static var A_SLAM := Brush.art(&"axe", &"slam")
static var A_HEAVE := Brush.art(&"axe", &"heave")
static var A_EXECUTE := Brush.art(&"axe", &"execute")
static var A_WAKE := Brush.art(&"axe", &"wake")
static var A_CHUNK := Brush.art(&"axe", &"chunk")
static var A_BREATH := Brush.art(&"axe", &"breath")
static var A_CLODS := Brush.art(&"axe", &"start")


func _fx_chop(p: Player, reach: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -40.0), p.aim.angle() + 0.1 * float(p.facing), reach, 140.0,
		{"col": Pal.AXE, "thick": 34.0 if _hot else 26.0, "life": 0.16, "sweep": float(p.facing), "squash": 0.9, "follow": p, "art": A_SWING})
	_clods(p.position + p.aim * 40.0, -p.aim.x, 26.0)


func _fx_flat(p: Player, reach: float, way: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -30.0), p.aim.angle(), reach, 220.0,
		{"col": Pal.AXE, "thick": 31.0 if _hot else 23.0, "life": 0.17, "sweep": -float(p.facing) * way, "squash": 0.62, "follow": p, "art": A_SWING})


func _fx_slam(p: Player, at: Vector2, r: float) -> void:
	# (twice a second in a crowd: only what is thrown up. The boards that split under it belong to his skills, or he is buried in them)
	_heave(at, -1.0 if p.aim.x < 0.0 else 1.0, r * (1.08 if _hot else 1.0), 0.24)
	G.fx.kick(Vector2.DOWN, 6.0 * Feel.BASIC_KICK)
	Sfx.play(&"boss_slam", 0.5, 1.25)


## The floor breaks open under the axe (`r` = how far the boards jump), and what it throws up rolls away on both
## sides: all of it lies on the floor or stands behind the bodies, so he stays in sight.
func _break(at: Vector2, dir: Vector2, r: float, life: float) -> void:
	var face := -1.0 if dir.x < 0.0 else 1.0
	G.fx.play(A_SLAM, at, dir, r * 0.84, life, {"ground": true, "squash": 0.68, "flip": face < 0.0})
	_heave(at, face, r, life)


func _heave(at: Vector2, face: float, r: float, life: float) -> void:
	G.fx.play(A_HEAVE, at + Vector2(0.0, 4.0), Vector2(face, 0.0), r * 0.62, life * 0.9, {"under": true, "flip": face < 0.0})


## A piece of the floor his heel or his axe tears out, thrown back from the side `f` (never the round cloud everybody has).
func _clods(at: Vector2, f: float, r: float) -> void:
	G.fx.play(A_CLODS, at, Vector2(-1.0 if f < 0.0 else 1.0, 0.0), r, 0.18, {"under": true, "flip": f < 0.0})


func _fx_raise(p: Player) -> void:
	_clods(p.position, float(p.facing), 30.0)


func _fx_leap(p: Player) -> void:
	_clods(p.position + Vector2(-6.0 * float(p.facing), 0.0), float(p.facing), 42.0)


func _fx_big(p: Player, at: Vector2, r: float) -> void:
	_break(at, Vector2(p.facing, 0.0), r * 1.06, 0.27)
	G.fx.kick(Vector2.DOWN, 9.0)
	G.fx.shake(0.4)
	Sfx.play(&"boss_slam", 0.9, 1.0)
	p.pop_squash(1.2, 0.84)


## Somebody falls: split from top to bottom.
func _fx_execute(_p: Player, e: Enemy) -> void:
	Sfx.play(&"hit_axe", 0.9, 0.8)
	G.fx.play(A_EXECUTE, e.chest() + Vector2(0.0, -8.0), Vector2.RIGHT, 60.0, 0.18, {"under": true})


func _fx_ring(at: Vector2, r: float) -> void:
	G.fx.play(A_SLAM, at, Vector2.RIGHT, r * 0.8, 0.18, {"ground": true, "squash": 0.62})


## The big axe of the legacies: it falls out of the air, stands in the ground for a moment and is gone.
func _fx_fall(at: Vector2, face: float, size: float) -> void:
	var life := 0.34
	var fall := LEG_FALL / life
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var u := minf(1.0, t / fall)
		var tilt := deg_to_rad(lerpf(24.0, 60.0, u))          # the handle leans away from him
		var d := Vector2(-sin(tilt) * face, cos(tilt))
		var e := Vector2(cos(tilt) * face, sin(tilt))
		var s := size * (1.0 if t < 0.88 else 0.7)
		var h := at + Vector2(0.0, -170.0 * (1.0 - u * u)) - d * 50.0 * s - e * 26.0 * s
		Look.axe(ci, h, d, e, s, 0.0, true), life)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	# the splinters lying about come to him
	G.fx.custom(_scatter.bind(p.position, 170.0, 26.0, 9, 6), 0.26, true)


func _fx_cine_plant(p: Player) -> void:
	var at := p.position + Vector2(p.facing * 26.0, 0.0)
	_break(at, Vector2(p.facing, 0.0), 104.0, 0.26)
	G.fx.shake(0.35)


func _fx_cine_grow(p: Player) -> void:
	var at := p.to_world(p.j.p[Rig.J_HA_F]) + Vector2(0.0, -Look.HEAD)
	G.fx.play(A_WAKE, at + Vector2(0.0, 26.0), Vector2(float(p.facing), 0.0), 74.0, 0.24, {"under": true, "flip": p.facing < 0})


func _fx_cine_slam(p: Player) -> void:
	var at := p.position + Vector2(p.facing * 60.0, 0.0)
	G.fx.base_zoom = 1.0
	_break(at, Vector2(p.facing, 0.0), 250.0, 0.32)
	G.fx.custom(_scatter.bind(at, 60.0, 560.0, 21, 9), 0.38, true)
	G.fx.kick(Vector2.DOWN, 12.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)


## Broken wood over the whole floor: `n` pieces go from `r0` to `r1` px in `steps` hard steps, each its own way and pace,
## turning over as they go.
static func _scatter(ci: CanvasItem, t: float, c: Vector2, r0: float, r1: float, n: int, steps: int) -> void:
	var k := int(t * float(steps))
	var u := float(k + 1) / float(steps)
	u = 1.0 - (1.0 - u) * (1.0 - u)
	for i in n:
		var h := fposmod(float(i) * 0.7548777 + 0.2, 1.0)
		var h2 := fposmod(float(i) * 0.5698403, 1.0)
		var a := (float(i) + (h - 0.5) * 1.1) * TAU / float(n)
		var far := lerpf(r0, r1, u) * (0.5 + 0.55 * h2)
		var hop := -46.0 * h * sin(u * PI)                         # it flies in a bow over the floor
		var q := c + Vector2(cos(a) * far, sin(a) * far * 0.74 + hop)
		var r := (11.0 + 15.0 * h2) * (1.0 if u < 0.8 else 0.7)
		Brush.put(ci, A_CHUNK, i % 4, 0, q, Vector2.from_angle(h * TAU + float(k) * (0.6 if i % 2 == 0 else -0.8)), r, Pal.AXE)
