extends Job
## 드라이버 — a car driver with one tyre: he is as strong as he is fast.
##
## Trait 속도 붙이기: every 0.6 s on the move he shifts up a gear (0..5), each is worth a little speed and
## damage; standing still he loses them, a hit costs one. Basic: the tyre swung across, slammed down and
## back low, then stood on its edge and kicked: it rolls out through everyone and comes back to his hands.
## Until it is back they are empty and nothing is swung. Skill 자동차 돌진: he jumps into a small car and
## drives through them; he gets out in top gear.
## Awakening 레이서: a wider tyre that hits as hard on its way back, and a low racer that drives there and back.
##
## The drawings are in driver_look.gd, the rolling tyre is a node of its own (driver_tyre.gd). The state of
## the trait is ON the tyre: the line on its wall closes to a ring with the gears.
##
## HOW THE MOVES ARE KEYED. He holds one thing in both hands, so a key does not name two arms but where
## the hands are: _k(t, [x, y], item, half, ...) = the middle between them (px from the shoulder), the way
## from there to the middle of the tyre (0 = down, 90 = forward), half the gap between them (below 0: over his head). The arms are
## solved from that (_hold), and _held() puts the tyre back into the hands of ANY pose: on its rim, always.

const Look := preload("res://src/jobs/driver_look.gd")
const Roll := preload("res://src/jobs/driver_tyre.gd")

# --- the gears (trait) ---
const GEAR_TOP := 5
const GEAR_UP := 0.6              # seconds on the move for the next one
const GEAR_MOVE := 0.03
const GEAR_DMG := 0.05
const GEAR_HOLD := 1.0            # standing still this long costs nothing
const GEAR_DOWN := 0.5            # ... then one every so often
const GEAR_V := 60.0              # px/s that count as moving

# --- basics ---
const DUR: Array[float] = [0.52, 0.54, 0.72]
const STRIKE: Array[float] = [0.36, 0.36, 0.42]
const REACH: Array[float] = [102.0, 98.0]
const HALF: Array[float] = [76.0, 82.0]
const MULT: Array[float] = [1.25, 1.25, 1.55]
const BACK := 0.5                 # the rolling tyre on its way back
const AWAKE_REACH := 1.12
const T_SET := 0.20               # third basic: it stands on the floor from here on
const T_LEG := 0.31               # ... and, on the run, the kick has his legs from here
const T_LEG_BACK := 0.53          # ... to here
const SET_AT := Vector2(44.0, 0.0)
const ROLL_LEN := 230.0
const ROUND_T := 1.68                # seconds a round of the basics takes: the tyre has to come back first
const ROLL_R := 28.0
const ROLL_R_AWAKE := 36.0

# --- skill (seconds) ---
const SK_MULT := 2.8
const SK2_MULT := 2.3             # awakened: each way
const SK_LEN := 430.0
const SK_R := 46.0
const SK_KNOCK := 150.0
const T_CAR := 0.10               # the car is there
const T_GO := 0.28
const T_RIDE := 0.44
const T_TURN := 0.18
const T_OUT := 0.36               # braking and getting out

const CINE_DUR := 1.7
const CINE_T_GROW := 0.42
const CINE_T_UP := 0.62

# --- job-only augments ---
const TR_START := 5
const TR_START_T := 10.0           # ... and for so long into a round his arms are quicker
const TR_START_ASPD := 0.15
const TR_FIRM := 0.15              # what top gear takes off a blow
const TR_KEEP := 0.07              # with the engine always on, each gear is worth this instead of GEAR_DMG
const TR_SIX := 2                 # gears on top
const TR_ROLL := 0.3
const TR_SLOW := 0.6
const TR_SLOW_BOSS := 0.3
const TR_SLOW_T := 4.0
const TR_WIDE := 0.15
const TR_EVERY := 3
const TR_REFUND := 2.0

# --- handed down to another job ---
const LEG_TOP := 3
const LEG_EVERY := 5
const LEG_ROLL_MULT := 0.9
const LEG_SK_MULT := 4.0
const LEG_SK_CD := 13.0

const BODY0 := {"torso": 4.0, "spine": 3.0, "head": 0.0, "legF": 20.0, "kneeF": 6.0, "legB": -19.0, "kneeB": 6.0, "twist": 0.0}


## The two arms that put the hands round `m` (px from the shoulder), `half` a gap each way, square to `item`.
static func _hold(m: Vector2, item: float, half: float, body: Dictionary) -> Array:
	var u := deg_to_rad(item)
	var n := Vector2(cos(u), -sin(u)) * half
	var top := deg_to_rad(float(body.get("torso", BODY0.torso)) + float(body.get("spine", BODY0.spine)) * 0.5)
	var tw := Vector2(cos(top), sin(top)) * float(body.get("twist", 0.0))
	var out: Array = []
	for front: bool in [true, false]:
		var v := (m + n - tw) if front else (m - n + tw)
		var l := 17.0 * (1.0 + float(body.get("strAF" if front else "strAB", 0.0)))
		var a := rad_to_deg(atan2(v.x, v.y))
		if a < -125.0:
			a += 360.0                        # up over the front, never round the back
		var b := rad_to_deg(acos(clampf(v.length() / (2.0 * l), 0.05, 0.999)))
		if half < 0.0 and not front:
			b = -b                            # held up over his head: an elbow out to either side of it
		var arm: Array[float] = [a - b, 2.0 * b, item]
		out.append(arm)
	return out


static func _k(t: float, mx: float, my: float, item: float, half: float, body: Dictionary, e: String = "linear", smear: int = 0) -> Dictionary:
	var h := _hold(Vector2(mx, my), item, half, body)
	return Keys.k(t, h[0], h[1], body, e, smear)


## A key with free hands.
static func _f(t: float, front: Array[float], back: Array[float], body: Dictionary, e: String = "linear", smear: int = 0) -> Dictionary:
	return Keys.k(t, front, back, body, e, smear)


static func _stance() -> PackedFloat32Array:
	var h := _hold(Vector2(13.0, 17.0), 66.0, 9.0, BODY0)
	return Rig.pose(Keys.arms(h[0], h[1], BODY0))


static var STANCE_D: PackedFloat32Array = _stance()
## He does not run, he DRIVES: the body rides level and leans, the wheel held out in front of it, and the legs underneath
## go round as fast as they can.
const STEP_K := 1.42
static var RUN_D: Dictionary = Rig.run_style({"lean": 22.0, "arm_swing": 50.0, "elbow": 82.0, "knee": 76.0, "bob": 1.5, "sink": 5.0,
	"spine": 11.0, "sq": 0.02, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})

# HOW HE MOVES (Job.moves): like a car. Setting off his nose comes up, braking he stands on the pedal and hangs back from
# the wheel, then nods; turning he lies into the bend. What the wheel does is in run_pose / idle_pose.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -25, "spine": -10, "head": 11, "rootY": 5, "squash": -0.09}},
	{"t": 0.3, "p": {"torso": -19, "spine": -8, "head": 8, "rootY": 4, "squash": -0.06}, "e": "out_quad"},
	{"t": 0.72, "p": {"torso": 8, "spine": 4, "head": -6, "rootY": 1, "squash": 0.01}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -20, "spine": -6, "head": 9, "rootX": -10, "rootY": 7, "squash": -0.05}},
	{"t": 0.14, "p": {"torso": -29, "spine": -9, "head": 15, "rootX": -15, "rootY": 12, "squash": -0.07}, "e": "out_quad"},
	{"t": 0.42, "p": {"torso": -25, "spine": -8, "head": 13, "rootX": -13, "rootY": 10, "squash": -0.06}, "e": "in_out_sine"},
	{"t": 0.64, "p": {"torso": 14, "spine": 9, "head": -8, "rootX": 5, "rootY": 5, "squash": -0.10}, "e": "in_out_sine"},
	{"t": 0.84, "p": {"torso": -5, "spine": -3, "head": 3, "rootX": -2, "rootY": 0, "squash": 0.03}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 13, "spine": 7, "head": -20, "rootY": 7, "squash": -0.09}},
	{"t": 0.42, "p": {"torso": 11, "spine": 6, "head": -13, "rootY": 5, "squash": -0.07}, "e": "out_quad"},
	{"t": 0.78, "p": {"torso": -6, "spine": -3, "head": 4, "squash": 0.02}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Struck like a car: the nose crumples and comes up, he bounces back down on his springs. From behind he is shunted, the
## wheel out in front of him and his head left behind.
static var M_HURT_B: Array = Rig.clip(STANCE_D, [
	_k(0.0, 8, 10, 98, 9, {"torso": -25, "spine": -18, "head": -12, "rootX": -10, "legF": 60, "kneeF": 34, "legB": -16, "kneeB": 24, "squash": 0.03, "headSq": 0.09}),
	_k(0.24, 7, 7, 106, 9, {"torso": -31, "spine": -20, "head": -18, "rootX": -14, "legF": 66, "kneeF": 32, "legB": -14, "kneeB": 32, "squash": 0.0, "headSq": 0.05}),
	_k(0.54, 19, 21, 56, 9, {"torso": 24, "spine": 13, "head": -9, "rootX": 3, "legF": 46, "kneeF": 52, "legB": -35, "kneeB": 4, "squash": -0.17}, "in_quad"),
	_k(0.76, 12, 15, 72, 9, {"torso": -3, "spine": 0, "head": 3, "rootX": -1, "legF": 22, "kneeF": 4, "legB": -19, "kneeB": 4, "squash": 0.05}, "in_out_sine"),
	_k(1.0, 13, 17, 66, 9, {}, "in_out_sine"),
], {"lag": {"head": 0.04}})
static var M_HURT_F: Array = Rig.clip(STANCE_D, [
	_k(0.0, 27, 6, 92, 9, {"torso": 22, "spine": -24, "head": -30, "rootX": 9, "legF": 30, "kneeF": 18, "legB": -38, "kneeB": 58, "squash": 0.05, "headSq": 0.09}),
	_k(0.22, 28, 3, 100, 9, {"torso": 27, "spine": -24, "head": -36, "rootX": 12, "legF": 42, "kneeF": 26, "legB": -42, "kneeB": 44, "squash": 0.02, "headSq": 0.05}),
	_k(0.5, 21, 22, 52, 9, {"torso": 36, "spine": 16, "head": -14, "rootX": 10, "legF": 58, "kneeF": 68, "legB": -44, "kneeB": 4, "squash": -0.17}, "in_quad"),
	_k(0.74, 14, 17, 64, 9, {"torso": 12, "spine": 6, "head": -4, "rootX": 4, "legF": 34, "kneeF": 30, "legB": -28, "kneeB": 2, "squash": -0.02}, "in_out_sine"),
	_k(1.0, 13, 17, 66, 9, {}, "in_out_sine"),
], {"lag": {"head": 0.04}})

## The opening: one hand on the wheel, the other reaches over it for the key. It coughs once; the second time it catches
## and shakes him from his cap to his heels; then both hands are on the wheel and he leans into it.
const OP_KEY1 := 0.15
const OP_KEY2 := 0.40
const OP_GRAB := 0.80
static var C_OPEN: Array = _open_keys()


static func _open_keys() -> Array:
	var keys: Array = [
		_o(0.0, 18, [96, 12, 90], {"torso": 20, "spine": 10, "head": -4, "legF": 32, "kneeF": 24, "legB": -26, "kneeB": 4, "squash": -0.04}),
		_o(OP_KEY1, 21, [70, 32, 90], {"torso": 30, "spine": 15, "head": 2, "legF": 38, "kneeF": 42, "legB": -31, "kneeB": 4, "squash": -0.10}, "in_quad"),
		_o(0.20, 12, [84, 22, 90], {"torso": -4, "spine": -3, "head": -10, "legF": 25, "kneeF": 4, "legB": -21, "kneeB": 2, "squash": 0.07}, "out_quad"),
		_o(0.25, 19, [92, 14, 90], {"torso": 19, "spine": 10, "head": 6, "legF": 31, "kneeF": 26, "legB": -26, "kneeB": 5, "squash": -0.07}, "in_out_sine"),
		_o(0.32, 16, [100, 10, 90], {"torso": 8, "spine": 4, "head": -4, "legF": 27, "kneeF": 12, "legB": -23, "kneeB": 3, "squash": 0.02}, "in_out_sine"),
		_o(OP_KEY2, 22, [66, 36, 90], {"torso": 34, "spine": 17, "head": 0, "legF": 41, "kneeF": 50, "legB": -33, "kneeB": 5, "squash": -0.13}, "in_quad"),
	]
	# the engine: it throws him back off the key, then two frames up, two frames down, dying away into a purr
	var t := OP_KEY2 + 0.035
	for i in 9:
		var k := (1.0 if i % 2 == 0 else -1.0) * (1.0 - 0.082 * float(i))
		var h := float(i) / 8.0
		keys.append(_o(t, 15.5 - 4.5 * k, [lerpf(84.0, 60.0, h) - 12.0 * k, lerpf(20.0, 34.0, h), 90.0], {"torso": lerpf(-6.0, 6.0, h) - 8.0 * k, "spine": 2.0 - 5.0 * k, "head": 10.0 * k,
			"legF": 26.0 - 6.0 * k, "kneeF": 20.0 - 17.0 * k, "legB": -22.0 + 3.0 * k, "kneeB": 13.0 - 10.0 * k, "squash": 0.075 * k}))
		t += 0.037
	keys.append(_k(OP_GRAB, 13, 16, 100, 9, {"torso": 27, "spine": 14, "head": -15, "rootX": 5, "legF": 44, "kneeF": 52, "legB": -36, "kneeB": 2, "squash": -0.15}, "in_out_sine"))
	keys.append(_k(0.90, 14, 16, 56, 9, {"torso": -3, "spine": -1, "head": 3, "rootX": -1, "squash": 0.03}, "out_quad"))
	keys.append(_k(1.0, 13, 17, 66, 9, {}, "in_out_sine"))
	return Rig.clip(STANCE_D, keys, {"lag": {"head": 0.02}})


## A key of it with the back hand on the wheel (`y` = how low it holds it), the front one free.
static func _o(t: float, y: float, front: Array[float], body: Dictionary, e: String = "linear") -> Dictionary:
	var h := _hold(Vector2(13.0, y), 66.0, 9.0, body)
	return Keys.k(t, front, h[1], body, e)


## Both hands round the wheel, its middle (x, y) px from the shoulder, turned to `item`: every frame, no allocation.
static func _wheel(out: PackedFloat32Array, x: float, y: float, item: float) -> void:
	var u := deg_to_rad(item)
	var s := sin(u)
	var c := cos(u)
	var top := deg_to_rad(out[Rig.TORSO] + out[Rig.SPINE] * 0.5)
	var tx := cos(top) * out[Rig.TWIST]
	var ty := sin(top) * out[Rig.TWIST]
	var mx := x - s * 12.2
	var my := y - c * 12.2
	_grip(out, mx + c * 9.0 - tx, my - s * 9.0 - ty, item, Rig.ARM_F, Rig.ELBOW_F, Rig.WEAPON_F, Rig.STR_AF)
	_grip(out, mx - c * 9.0 + tx, my + s * 9.0 + ty, item, Rig.ARM_B, Rig.ELBOW_B, Rig.WEAPON_B, Rig.STR_AB)


static func _grip(out: PackedFloat32Array, x: float, y: float, item: float, arm: int, elbow: int, wrist: int, stretch: int) -> void:
	var l := sqrt(x * x + y * y)
	var st := clampf(l / 34.0 - 1.0, 0.0, 0.16)
	var a := rad_to_deg(atan2(x, y))
	if a < -125.0:
		a += 360.0
	var b := rad_to_deg(acos(clampf(l / (34.0 * (1.0 + st)), 0.05, 0.999)))
	out[stretch] = st
	out[arm] = a - b
	out[elbow] = 2.0 * b
	out[wrist] = item - a - b

## 1. Swung across: the tyre goes far back past the hip, the weight with it, and comes round at arm's length.
static var C_ACROSS: Array = Rig.clip(STANCE_D, [
	_k(0.0, -8, 22, -20, 7, {"torso": -4, "spine": -4, "twist": -3, "squash": -0.07, "rootX": -3, "head": 4, "legF": 30, "kneeF": 6, "legB": -18, "kneeB": 22}),
	_k(0.15, -23, 12, -66, 6, {"torso": -14, "spine": -10, "twist": -6, "hips": 3, "squash": -0.12, "rootX": -9, "head": 12, "legF": 39, "kneeF": 4, "legB": -14, "kneeB": 38}, "out_quad"),
	_k(0.275, -26, 8, -78, 6, {"torso": -18, "spine": -12, "twist": -7, "hips": 4, "squash": -0.14, "rootX": -12, "head": 15, "legF": 41, "kneeF": 4, "legB": -14, "kneeB": 42}),
	_k(0.31, -16, 24, -34, 6, {"torso": 6, "spine": 0, "twist": 1, "squash": -0.08, "rootX": 5, "head": 2, "legF": 64, "kneeF": 62, "legB": -26, "kneeB": 10}, "in_quad"),
	_k(0.36, 31, 10, 82, 6, {"torso": 34, "spine": 18, "twist": 7, "hips": -5, "squash": -0.06, "rootX": 14, "head": -30, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.14, "strAB": 0.14}, "in_cubic", 1),
	_k(0.45, 32, 7, 90, 6, {"torso": 36, "spine": 19, "twist": 8, "hips": -5, "squash": -0.07, "rootX": 14, "head": -31, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.1, "strAB": 0.1}, "linear", 1),
	_k(0.60, 25, 11, 80, 7, {"torso": 20, "spine": 8, "twist": 4, "hips": -2, "squash": -0.02, "rootX": 9, "head": -14, "legF": 50, "kneeF": 44, "legB": -36, "kneeB": 0}, "out_back"),
	_k(0.80, 16, 16, 68, 8, {"torso": 10, "spine": 5, "twist": 1, "squash": -0.02, "rootX": 4, "head": 0, "legF": 38, "kneeF": 32, "legB": -28, "kneeB": 0}, "in_out_quad"),
	_k(1.0, 13, 17, 66, 9, {"torso": 5, "rootX": 2, "legF": 24, "kneeF": 10, "legB": -21, "kneeB": 5}, "settle"),
], {"lag": {"head": 0.03}})

## 2. Swung back low: held out high in front, up on his toes — then down onto the floor in front of him and
## back past his shins.
static var C_LOW: Array = Rig.clip(STANCE_D, [
	_k(0.0, 24, 2, 92, 7, {"torso": -6, "spine": -5, "twist": 3, "squash": 0.02, "rootX": -2, "head": 4, "legF": 24, "kneeF": 4, "legB": -20, "kneeB": 14}),
	_k(0.15, 27, -10, 116, 6, {"torso": -17, "spine": -12, "twist": 4, "hips": 3, "squash": 0.09, "rootX": -7, "rootY": -3, "head": 8, "legF": 26, "kneeF": 2, "legB": -16, "kneeB": 20, "strAF": 0.06, "strAB": 0.06}, "out_quad"),
	_k(0.275, 27, -13, 121, 6, {"torso": -20, "spine": -14, "twist": 4, "hips": 4, "squash": 0.11, "rootX": -9, "rootY": -4, "head": 9, "legF": 27, "kneeF": 2, "legB": -15, "kneeB": 24, "strAF": 0.06, "strAB": 0.06}),
	_k(0.31, 31, 0, 96, 6, {"torso": 14, "spine": 4, "twist": 2, "squash": 0.0, "rootX": 5, "head": -4, "legF": 60, "kneeF": 60, "legB": -30, "kneeB": 6}, "in_quad"),
	_k(0.36, 18, 22.5, 36, 6, {"torso": 48, "spine": 26, "twist": -3, "hips": -4, "squash": -0.12, "rootX": 12, "head": -26, "legF": 66, "kneeF": 84, "legB": -46, "kneeB": 6, "strAF": 0.08, "strAB": 0.08}, "in_cubic", 1),
	_k(0.43, 2, 24, 4, 6, {"torso": 46, "spine": 26, "twist": -5, "hips": -2, "squash": -0.12, "rootX": 8, "head": -24, "legF": 62, "kneeF": 74, "legB": -44, "kneeB": 4}, "linear", 1),
	_k(0.51, -17, 21, -44, 6, {"torso": 40, "spine": 22, "twist": -6, "hips": 0, "squash": -0.10, "rootX": 5, "head": -20, "legF": 56, "kneeF": 62, "legB": -40, "kneeB": 4}, "out_quad"),
	_k(0.62, -18, 19, -48, 6, {"torso": 34, "spine": 18, "twist": -6, "hips": 0, "squash": -0.07, "rootX": 5, "head": -15, "legF": 52, "kneeF": 56, "legB": -38, "kneeB": 4}),
	_k(0.80, 2, 24, 10, 7, {"torso": 18, "spine": 9, "twist": -3, "squash": -0.02, "rootX": 3, "head": -6, "legF": 38, "kneeF": 32, "legB": -28, "kneeB": 2}, "in_out_quad"),
	_k(1.0, 13, 17, 66, 9, {"torso": 5, "rootX": 1, "legF": 24, "kneeF": 10, "legB": -21, "kneeB": 5}, "settle"),
], {"lag": {"head": 0.03}})

## The open hands while the tyre is away.
const FREE_F: Array[float] = [20.0, 46.0, 66.0]
const FREE_B: Array[float] = [-10.0, 40.0, 30.0]

## 3. Set down on its edge, a step back, and kicked with the whole leg.
static var C_KICK: Array = Rig.clip(STANCE_D, [
	_k(0.0, 12, 22, 40, 7, {"torso": 18, "spine": 8, "squash": -0.05, "rootX": 3, "head": -4, "legF": 34, "kneeF": 28, "legB": -26, "kneeB": 0}),
	_k(0.12, 14, 25, 34, 7, {"torso": 34, "spine": 18, "squash": -0.10, "rootX": 6, "head": -16, "legF": 52, "kneeF": 60, "legB": -38, "kneeB": 2}, "out_quad"),
	_k(T_SET, 15, 25, 32, 7, {"torso": 38, "spine": 20, "squash": -0.11, "rootX": 7, "head": -18, "legF": 54, "kneeF": 64, "legB": -40, "kneeB": 2}),
	_f(0.30, [-26, 30, 0], [62, 26, 60], {"torso": 12, "spine": 4, "twist": -4, "squash": 0.0, "rootX": -6, "head": -4, "legF": 12, "kneeF": 14, "legB": -52, "kneeB": 58}, "out_quad"),
	_f(0.37, [-48, 26, 0], [84, 18, 60], {"torso": 16, "spine": 6, "twist": -6, "squash": -0.04, "rootX": -7, "head": -8, "legF": 14, "kneeF": 20, "legB": -66, "kneeB": 78}, "in_out_sine"),
	_f(0.395, [-10, 40, 0], [40, 34, 60], {"torso": 0, "spine": 0, "twist": 0, "squash": 0.0, "rootX": 0, "head": 0, "legF": 0, "kneeF": 14, "legB": 10, "kneeB": 74}, "in_quad"),
	_f(0.42, [66, 18, 60], [-74, 20, -40], {"torso": -22, "spine": -12, "twist": 7, "squash": 0.06, "rootX": 6, "head": 12, "legF": -10, "kneeF": 2, "legB": 60, "kneeB": 0, "strLB": 0.14}, "in_cubic", 1),
	_f(0.50, [72, 18, 60], [-82, 20, -40], {"torso": -25, "spine": -13, "twist": 8, "squash": 0.06, "rootX": 6, "head": 13, "legF": -11, "kneeF": 2, "legB": 74, "kneeB": 0, "strLB": 0.08}, "linear", 1),
	_f(0.62, [40, 36, 60], [-40, 30, -20], {"torso": -8, "spine": -4, "twist": 4, "squash": 0.0, "rootX": 5, "head": 6, "legF": -4, "kneeF": 6, "legB": 50, "kneeB": 46}, "out_quad"),
	_f(0.78, [24, 46, 60], [-12, 40, 20], {"torso": 8, "spine": 4, "twist": 0, "squash": -0.05, "rootX": 6, "head": 0, "legF": -20, "kneeF": 6, "legB": 28, "kneeB": 22}, "in_quad"),
	_f(1.0, FREE_F, FREE_B, {"torso": 4, "rootX": 2, "legF": -14, "kneeF": 6, "legB": 20, "kneeB": 8}, "settle"),
], {"lag": {"head": 0.03}})

## The win gesture: the tyre goes down on its edge behind him, he leans on it with one hand, the other thumb
## goes up, and he rocks a little to it (_win_stood = the tyre, _draw_thumb).
const W_DOWN := 0.25
const W_THUMB := 0.42
const W_TYRE := Vector2(-21.0, -39.2)    # where his palm lies on it, from his feet
static var C_WIN: Array = Rig.clip(STANCE_D, [
	{"t": 0.0, "p": {}},
	_k(0.11, 12, 11, 74, 9, {"torso": 0, "spine": 0, "twist": 1, "squash": 0.04, "head": 2, "legF": 20, "kneeF": 4, "legB": -16, "kneeB": 3}, "out_quad"),
	_f(W_DOWN, [-6, 52, 60], [-51, 23, -28], {"torso": -3, "spine": 4, "twist": -2, "squash": -0.08, "head": 6, "legF": 26, "kneeF": 22, "legB": -16, "kneeB": 18}, "in_out_quad"),
	_f(0.33, [22, 104, 120], [-35, 9, -26], {"torso": -11, "spine": -2, "twist": -3, "squash": -0.02, "head": 6, "legF": 22, "kneeF": 11, "legB": -13, "kneeB": 12}, "in_out_quad"),
	_f(W_THUMB, [74, 32, 100], [-29, 9, -20], {"torso": -17, "spine": -7, "twist": -2, "squash": 0.03, "head": 4, "legF": 20, "kneeF": 1, "legB": -13, "kneeB": 7}, "out_back"),
	_f(0.53, [70, 42, 100], [-34, 9, -25], {"torso": -12, "spine": -2, "twist": -3, "squash": -0.03, "head": 9, "legF": 22, "kneeF": 10, "legB": -13, "kneeB": 11}, "in_out_sine"),
	_f(0.64, [74, 34, 100], [-29, 9, -20], {"torso": -17, "spine": -7, "twist": -2, "squash": 0.02, "head": 3, "legF": 20, "kneeF": 1, "legB": -13, "kneeB": 7}, "in_out_sine"),
	_f(0.75, [70, 42, 100], [-34, 9, -25], {"torso": -12, "spine": -2, "twist": -3, "squash": -0.03, "head": 9, "legF": 22, "kneeF": 10, "legB": -13, "kneeB": 11}, "in_out_sine"),
	_f(0.84, [66, 38, 90], [-33, 10, -23], {"torso": -11, "spine": -3, "twist": -2, "squash": 0.0, "head": 5, "legF": 21, "kneeF": 6, "legB": -14, "kneeB": 8}, "in_out_sine"),
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})


## How far the tyre stands behind him at `f` of the gesture (0 = in his hands).
static func _win_stood(f: float) -> float:
	return smoothstep(0.08, W_DOWN, f) * (1.0 - smoothstep(0.82, 0.97, f))


## 자동차 돌진: into the car ...
const WHEEL_F: Array[float] = [52.0, 34.0, 90.0]
const WHEEL_B: Array[float] = [44.0, 46.0, 90.0]
const SIT := {"legF": 84.0, "kneeF": 14.0, "legB": 78.0, "kneeB": 8.0, "air": 1.0}


static func _sit(o: Dictionary) -> Dictionary:
	var d := SIT.duplicate()
	d["rootX"] = Look.CAR_SEAT.x
	d["rootY"] = Rig.STAND_H + Look.CAR_SEAT.y
	d.merge(o, true)
	return d


static var C_IN: Array = Rig.clip(STANCE_D, [
	_k(0.0, 12, 20, 50, 8, {"torso": 20, "spine": 10, "squash": -0.12, "head": -4, "legF": 46, "kneeF": 54, "legB": -34, "kneeB": 6}),
	_k(0.30, 6, 23, 30, 8, {"torso": 28, "spine": 15, "squash": -0.18, "rootX": -2, "head": -8, "legF": 54, "kneeF": 72, "legB": -36, "kneeB": 12}, "out_quad"),
	_f(0.52, [128, 24, 150], [116, 26, 150], {"torso": 4, "spine": 0, "squash": 0.10, "rootX": -6, "rootY": -34, "air": 1.0, "head": 2, "legF": 80, "kneeF": 84, "legB": 44, "kneeB": 92}, "out_quad"),
	_f(0.74, WHEEL_F, WHEEL_B, _sit({"torso": 12, "spine": 10, "squash": -0.10, "head": -4}), "in_quad"),
	_f(1.0, WHEEL_F, WHEEL_B, _sit({"torso": 6, "spine": 6, "head": -2}), "out_back"),
])
## ... thrown back by the start, then over the wheel ...
static var C_RIDE: Array = Rig.clip(STANCE_D, [
	_f(0.0, WHEEL_F, WHEEL_B, _sit({"torso": 4, "spine": 4, "head": -2})),
	_f(0.12, [62, 22, 90], [54, 32, 90], _sit({"torso": -20, "spine": -10, "head": -10}), "out_quad"),
	_f(0.42, [58, 28, 90], [50, 38, 90], _sit({"torso": -8, "spine": -4, "head": -2}), "in_out_sine"),
	_f(0.75, WHEEL_F, WHEEL_B, _sit({"torso": 12, "spine": 10, "head": -8}), "in_out_sine"),
	_f(1.0, WHEEL_F, WHEEL_B, _sit({"torso": 10, "spine": 8, "head": -8})),
])
## ... and out of it again.
static var C_OUT: Array = Rig.clip(STANCE_D, [
	_f(0.0, WHEEL_F, WHEEL_B, _sit({"torso": 12, "spine": 10, "head": -8})),
	_f(0.18, [40, 60, 90], [32, 70, 90], _sit({"torso": 34, "spine": 18, "head": -26}), "out_quad"),
	_k(0.46, 21, 4, 90, 8, {"torso": -8, "spine": -6, "squash": 0.08, "rootX": 0, "rootY": -30, "air": 1.0, "head": 4, "legF": 44, "kneeF": 56, "legB": -14, "kneeB": 72}, "out_quad"),
	_k(0.68, 13, 23, 50, 8, {"torso": 22, "spine": 12, "squash": -0.15, "rootX": 1, "head": -8, "legF": 50, "kneeF": 62, "legB": -38, "kneeB": 6}, "in_quad"),
	_k(1.0, 13, 17, 66, 9, {"torso": 5, "legF": 24, "kneeF": 12, "legB": -22, "kneeB": 5}, "settle"),
])

## The awakening: bent over the tyre; the scarf bursts out of the cap; up on his toes with the tyre over
## his head like the winner he is, while the racer goes through behind him.
static var C_CINE: Array = Rig.clip(STANCE_D, [
	_k(0.0, 14, 18, 60, 8, {"torso": 8, "spine": 5, "head": 2, "legF": 26, "kneeF": 12, "legB": -24, "kneeB": 4}),
	_k(0.16, 10, 23, 40, 8, {"torso": 26, "spine": 16, "squash": -0.10, "head": 14, "legF": 46, "kneeF": 52, "legB": -34, "kneeB": 4}, "out_quad"),
	_k(0.38, 8, 24, 34, 8, {"torso": 30, "spine": 19, "squash": -0.15, "head": 18, "legF": 52, "kneeF": 64, "legB": -37, "kneeB": 6}, "in_out_sine"),
	_k(CINE_T_GROW, 15, 17, 60, 8, {"torso": 10, "spine": 6, "squash": 0.02, "head": -8, "legF": 34, "kneeF": 28, "legB": -28, "kneeB": 2}, "out_back"),
	_k(0.56, 9, 23, 38, 8, {"torso": 26, "spine": 15, "squash": -0.15, "rootX": -2, "head": -4, "legF": 50, "kneeF": 62, "legB": -36, "kneeB": 6}, "in_out_quad"),
	_k(CINE_T_UP, 11, -48, 168, -9, {"torso": -7, "spine": -8, "squash": 0.13, "rootY": -5, "head": -2, "legF": 20, "kneeF": 2, "legB": -21, "kneeB": 2, "strAF": 0.46, "strAB": 0.46}, "in_cubic", 1),
	_k(0.70, 11, -47, 168, -9, {"torso": -8, "spine": -8, "squash": 0.10, "rootY": -4, "head": -2, "legF": 20, "kneeF": 2, "legB": -21, "kneeB": 2, "strAF": 0.44, "strAB": 0.44}),
	_k(0.86, 11, -47, 168, -9, {"torso": -5, "spine": -5, "squash": 0.0, "head": -4, "legF": 22, "kneeF": 8, "legB": -21, "kneeB": 6, "strAF": 0.45, "strAB": 0.45}, "out_back"),
	_k(1.0, 13, 17, 66, 9, {}, "in_out_quad"),
])

## The colour of his hits (Player.job_accent).
var accent: Color = Pal.DRIVER

var _acts: Array[Dictionary] = []
var _act_car: Dictionary = {}
var _act_car2: Dictionary = {}
var _look_awake: bool = false

# the gears
var _gear: int = 0
var _up_t: float = 0.0
var _still_t: float = 0.0
var _down_t: float = 0.0
var _off: bool = false              # 전용 5단 출발: he has not moved yet in this round

# the tyre
var _roll: Roll = null
var _set_k: float = 0.0           # 0 = in his hands .. 1 = on the floor in front of him (third basic)
var _set_spin: float = 0.0        # ... and how far it turned there (rad)
var _tail_k: float = 0.0          # 0 = in his hands .. 1 = on the tail of the car
var _catch: float = 0.0           # 1 → 0 after it came back into his hands
var _pop: float = 0.0             # 1 → 0: drawn a size larger

# the car
var _car: bool = false
var _car_grow: float = 0.0
var _car_sq: float = 0.0
var _car_tilt: float = 0.0
var _car_kx: float = 1.0
var _car_spin: float = 0.0            # px its wheels have rolled
var _rides: int = 0                   # how often he has driven: each time in something else (looks only)
var _kind: int = 0
var _paint: Color = Pal.DRIVER
var _bob: float = 0.0                 # its body on its springs: px down, and how far its nose hangs (rad)
var _bob_v: float = 0.0
var _nose: float = 0.0
var _nose_v: float = 0.0
var _riding: bool = false
var _dir: Vector2 = Vector2.RIGHT
var _way_now: Vector2 = Vector2.ZERO  # looks only: the way the car runs right now (zero = it turns or stands: no wind)
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _hits: Array[int] = []
var _leg: int = 0                 # 0 = there, 1 = back
var _run_over: int = 0            # (전용) how many so far, for the refund

# the scarf: 0 = hanging .. 1 = blown back, on a loose spring behind the speed of his head
var _wind: float = 0.0
var _wind_v: float = 0.0
var _head_x: float = 0.0
# the bend he is in: -1 = up the screen .. 1 = down it, on a spring; `_course` = the way he was going a moment ago
var _steer: float = 0.0
var _steer_v: float = 0.0
var _course: float = 0.0
var _mark_at: Vector2 = Vector2.ZERO      # where the next tyre mark begins
var _mark_n: int = 0

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _legacy_mode: bool = false
var _leg_n: int = 0
var _leg_gear: bool = false       # it was given 속도 붙이기


func _init() -> void:
	id = &"driver"
	name = "드라이버"
	title = "달리는 싸움꾼"
	tags = "근접 / 빠름 / 돌진"
	tagline = "달릴수록 빨라지고, 빠를수록 세진다."
	glyph = "드"
	base_stats = {"max_hp": 126.0, "atk": 10.5, "aspd": 0.95, "move": 262.0, "def": 0.13, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "자동차 돌진"
	skill_icon = &"driver_car"
	skill_cd = 10.0
	combo_len = 3
	aim_range = 170.0
	engage_range = 110.0
	stance = STANCE_D
	run_style = RUN_D
	moves = {&"start": [M_START, 0.22], &"stop": [M_STOP, 0.46], &"turn": [M_TURN, 0.34], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.5, "accel": 0.8, "stop": 0.75}
	awake_gain = {"max_hp": 60.0, "atk": 0.28, "aspd": 0.12}
	awaken_name = "레이서"
	awaken_title = "드라이버 각성"
	awaken_tagline = "타이어가 커지고, 경주용 차로 갔다가 돌아온다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"driver_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_ACROSS, "move": 0.75, "cancel": 0.68, "blend": 0.034,
			"aim_pose": 0.45, "aim_back": 1.0, "strike_t": STRIKE[0], "lunge": {"from": 0.285, "to": STRIKE[0] - 0.01, "dist": 34.0, "stop": 40.0},
			"events": [{"t": STRIKE[0] - 0.06, "fn": _snd_swing}, {"t": STRIKE[0], "fn": _across_hit}],
		},
		{
			"id": &"driver_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_LOW, "move": 0.75, "cancel": 0.70, "blend": 0.034,
			"aim_pose": 0.25, "aim_back": 1.0, "strike_t": STRIKE[1], "lunge": {"from": 0.285, "to": STRIKE[1] - 0.01, "dist": 28.0, "stop": 40.0},
			"events": [{"t": STRIKE[1] - 0.06, "fn": _snd_low}, {"t": STRIKE[1], "fn": _low_hit}],
		},
		{
			"id": &"driver_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_KICK, "move": 0.5, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.0, "strike_t": STRIKE[2], "on_update": _kick_update, "on_end": _kick_end,
			"events": [{"t": T_SET, "fn": _kick_set}, {"t": STRIKE[2], "fn": _kick_hit}],
		},
	]
	_act_car = _car_action(&"driver_car", 1)
	_act_car2 = _car_action(&"driver_car", 2)


## The drive: getting in, `legs` stretches with a turn between them, getting out.
func _car_action(act_id: StringName, legs: int) -> Dictionary:
	var stop := T_GO + T_RIDE * float(legs) + T_TURN * float(legs - 1)
	var dur := stop + T_OUT
	var strikes: Array = []
	for i in legs * 4:                     # he runs them over all along the way: four parts of every stretch
		strikes.append((T_GO + T_RIDE * (float(i) + 0.8) / 4.0 + T_TURN * float(i / 4)) / dur)
	return {
		"id": act_id, "kind": &"skill", "dur": dur, "aspd": false, "strikes": strikes, "pose_fn": _car_pose, "move": 0.0, "legs": false, "plant": false,
		"aim": "keep", "aim_pose": 0.0, "blend": 0.034, "cancel": 0.9, "legs_n": legs,
		"iframes": [T_CAR / dur, (stop + T_OUT * 0.5) / dur], "armor": [0.0, 1.0],
		"on_start": _car_start, "on_update": _car_update, "on_end": _car_end,
		"events": [
			{"t": T_CAR / dur, "fn": _car_in}, {"t": T_GO / dur, "fn": _car_go},
			{"t": stop / dur, "fn": _car_brake}, {"t": (stop + T_OUT * 0.40) / dur, "fn": _car_leave},
		],
	}


## Seconds of the drive `a` in which nothing touches him.
static func _car_safe(a: Dictionary) -> float:
	return (float(a.iframes[1]) - float(a.iframes[0])) * float(a.dur)


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_gear = 0
	_up_t = 0.0
	_still_t = 0.0
	_down_t = 0.0
	_roll = null
	_car = false
	_riding = false
	p.on(&"hurt", _on_hurt, &"job")
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	p.keep(&"driver_gear", _gear_left, _set_gear_back)
	p.keep_vars(&"driver_roll", self, [&"_up_t", &"_still_t", &"_down_t", &"_off"])


func basic(_p: Player, step: int) -> Dictionary:
	if _away():
		return {}                              # his hands are empty: the next one waits for the tyre
	return _acts[clampi(step, 0, 2)]


func round_time() -> float:
	return ROUND_T


func skill(_p: Player) -> Dictionary:
	return _act_car2 if awakened else _act_car


func update(p: Player, dt: float) -> void:
	_tick_gear(p, dt)
	_catch = maxf(0.0, _catch - dt / 0.22)
	_pop = maxf(0.0, _pop - dt / 0.2)
	if dt > 0.0:
		var sp := p.vel.length()
		var way := p.vel.y / sp if sp > 40.0 else 0.0
		_course += (way - _course) * minf(1.0, dt * 6.0)
		_steer_v += ((clampf((way - _course) * 1.3, -1.0, 1.0) - _steer) * 190.0 - _steer_v * 19.0) * dt
		_steer = clampf(_steer + _steer_v * dt, -1.2, 1.2)
	if _awake() and dt > 0.0:
		var x := p.position.x + p.j.p[Rig.J_HEAD].x * p.facing
		var ahead := clampf(maxf((x - _head_x) * float(p.facing), absf(p.vel.y) * 0.7 * dt) / dt / 250.0, -0.3, 1.15)
		if _riding:
			ahead = 1.15
		_head_x = x
		_wind_v += ((ahead - _wind) * 120.0 - _wind_v * 13.0) * dt
		_wind = clampf(_wind + _wind_v * dt, -0.2, 1.2)


func win_clip() -> Dictionary:
	return win(&"driver_win", C_WIN, 0.76, [W_THUMB, 0.84], {"events": [{"t": W_DOWN, "fn": _win_down}, {"t": 0.38, "fn": _win_thumb}]})


func open_clip() -> Dictionary:
	return open_move(&"driver_open", C_OPEN, 0.95, {"events": [{"t": OP_KEY1, "fn": _open_cough}, {"t": OP_KEY2 + 0.02, "fn": _open_catch}]})


func _open_cough(_p: Player) -> void:
	Sfx.play(&"ui_flip", 0.3, 0.9)


func _open_catch(p: Player) -> void:
	Sfx.play(&"cannon_far", 0.3, 1.7)
	_smoke(p.position + Vector2(-20.0 * float(p.facing), -9.0), -float(p.facing), 36.0, 0.34)


## (the tyre may still be rolling home)
func win_ready() -> bool:
	return not _away() and not _car


func _win_down(_p: Player) -> void:
	Sfx.play(&"jump_land", 0.4, 1.2)


func _win_thumb(_p: Player) -> void:
	Sfx.play(&"ui_flip", 0.35, 1.2)


static var STOP_U := PackedFloat32Array([0.0, 0.14, 0.42, 0.64, 0.84, 1.0])
static var STOP_K := PackedFloat32Array([0.5, 1.0, 0.92, -0.3, 0.1, 0.0])
static var BEND_U := PackedFloat32Array([0.0, 0.2, 0.42, 0.62, 0.82, 1.0])
static var BEND_K := PackedFloat32Array([0.0, -0.8, 1.0, -0.6, 0.2, 0.0])


## He holds the tyre like a steering wheel, and now and then he takes a bend with it, standing where he is.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	if p != null and _away():
		_free_arms(out, sin(time * 5.0) * 4.0)
		return
	var x := 24.1
	var y := 22.0 + 0.6 * sin(time * 2.1)
	var item := 66.0
	var st := p.stop_frac() if p != null else -1.0
	if st >= 0.0:
		# on the brake: he hangs from the wheel at the length of his arms
		var go := Rig.keyed(STOP_U, STOP_K, st)
		x += 7.0 * go
		y -= 15.0 * go
		item += 42.0 * go
	else:
		var u := fposmod(time + 2.4, 4.0) / 1.15
		if u < 1.0:
			var b := Rig.keyed(BEND_U, BEND_K, u)
			item += 62.0 * b
			y -= 3.0 * absf(b)
			out[Rig.TORSO] += 8.0 * b
			out[Rig.HEAD] -= 5.0 * b
			out[Rig.SQUASH] -= 0.035 * absf(b)
	_wheel(out, x, y, item)
	if p != null and _catch > 0.0:
		_take(out)


func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * STEP_K
	Rig.run(out, stance, ph, run_style)
	var x := 27.0
	var y := 14.5 + 0.9 * cos(2.0 * ph - 1.3)
	var item := 82.0 + 4.0 * sin(ph)
	if p != null:
		# the faster he is, the further he leans into it
		out[Rig.TORSO] += 2.2 * float(_gear) + 11.0 * _steer
		out[Rig.HEAD] -= 1.5 * float(_gear) + 7.0 * _steer
		if _away():
			out[Rig.WEAPON_F] = 0.0
			out[Rig.WEAPON_B] = 0.0
			return
		item += 58.0 * _steer
		var u := p.turn_frac()
		if u >= 0.0:
			item += 104.0 * (1.0 - u) * (1.0 - u) * cos(u * 4.4)          # hard round, and back through the middle
			x += 5.0 * (1.0 - u)
			y += 9.0 * (1.0 - u)
		u = p.start_frac()
		if u >= 0.0:
			x += 5.0 * (1.0 - u) * (1.0 - u)
			y -= 6.0 * (1.0 - u) * (1.0 - u)
	_wheel(out, x, y, item)
	if p != null and _catch > 0.0:
		_take(out)


static func _free_arms(out: PackedFloat32Array, d: float) -> void:
	out[Rig.ARM_F] = FREE_F[0] + d
	out[Rig.ELBOW_F] = FREE_F[1]
	out[Rig.WEAPON_F] = 0.0
	out[Rig.ARM_B] = FREE_B[0] - d
	out[Rig.ELBOW_B] = FREE_B[1]
	out[Rig.WEAPON_B] = 0.0


## The tyre jumps back into his hands: he gives a little under it.
func _take(out: PackedFloat32Array) -> void:
	var k := sin(_catch * PI) if _catch < 0.5 else 1.0
	out[Rig.ARM_F] -= 26.0 * k
	out[Rig.ARM_B] -= 26.0 * k
	out[Rig.TORSO] -= 7.0 * k
	out[Rig.SQUASH] -= 0.07 * k


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("타이어 세 번", "타이어로 두 번 치고, 세 번째는 앞으로 굴린다. 굴린 타이어는 돌아오면서 또 친다.",
			[["첫째", MULT[0], "b1"], ["둘째", MULT[1], "b2"], ["굴리기, 돌아올 때", "%s + %s" % [pct(MULT[2]), pct(MULT[2] * BACK)], "b3"]], [["닿는 거리", share(REACH[0])], ["구르는 거리", share(ROLL_LEN)]]),
		fact("특성", "속도 붙이기", "달릴수록 기어가 올라 발이 빨라지고 피해가 커진다. 멈춰 서 있거나 맞으면 내려간다.",
			[["기어", "%d단까지" % GEAR_TOP, "t_top"], ["1단 오르는 데", "%s 달리기" % sec(GEAR_UP), "t_up"], ["1단마다 피해", "+" + pct(GEAR_DMG), "t_dmg"], ["1단마다 이동 속도", "+" + pct(GEAR_MOVE), "t_move"], ["멈추면", "%s 뒤부터 %s마다 1단씩" % [sec(GEAR_HOLD), sec(GEAR_DOWN)]], ["맞으면", "1단 내려감"]]),
		fact("스킬", skill_label, "차를 불러 타고 들이받는다. 차 안에서는 맞지 않고, 내리면 기어가 끝까지 찬다.",
			[["한 적에게", pct(SK_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["차 안에서 무적", sec(_car_safe(_act_car)), "inv"], ["달리는 거리", share(SK_LEN)]]),
		fact("각성", awaken_name, "타이어가 커지고, 경주용 차가 갔다가 돌아온다.",
			gain_nums(awake_gain, awake_heal) + [["굴리기, 돌아올 때", "%s × 2" % pct(MULT[2]), "a_b3"], ["차, 갈 때와 올 때", "%s × 2" % pct(SK2_MULT), "a_skill"], ["차 안에서 무적", sec(_car_safe(_act_car2)), "a_inv"]]),
		fact("강점", "", "멈추지 않고 달리면 점점 빠르고 세진다. 피하면서 싸울수록 좋다."),
		fact("약점", "", "막히거나 맞으면 기어가 내려가 평범해진다. 타이어를 굴리면 돌아올 때까지 못 친다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 타이어로 두 번 치고 한 번 굴린다", "특성 · 속도 붙이기: 달릴수록 빠르고 세진다", "스킬 · 자동차 돌진: 차로 들이받아 %s" % pct(SK_MULT)]


func awaken_lines() -> Array[String]:
	return ["타이어가 커져서 더 넓게 맞힌다", "굴린 타이어가 돌아올 때도 똑같이 세다", "차가 갔다가 돌아온다. 오갈 때 %s씩" % pct(SK2_MULT)]


# --- 속도 붙이기 ------------------------------------------------------------------------------------------------

func _top() -> int:
	if _legacy_mode:
		return LEG_TOP
	return GEAR_TOP + (TR_SIX if has_trait(&"six") else 0)


func _gear_left() -> float:
	return float(_gear)


func _set_gear_back(v: float) -> void:
	if G.player != null:
		_shift(G.player, int(v), true)


func _tick_gear(p: Player, dt: float) -> void:
	if p.input_locked:
		# the face-off before a round: he may not move, so it costs him no gear
		_still_t = 0.0
		_down_t = 0.0
		return
	if _off:
		_off = false
		p.stats.add(&"driver_start", &"aspd", TR_START_ASPD, "buff", G.t + TR_START_T)
		p.set_buff(&"driver_start", "출", TR_START_T)
	if _riding or p.vel.length() > GEAR_V:
		_still_t = 0.0
		_down_t = 0.0
		if _gear < _top():
			_up_t += dt
			if _up_t >= GEAR_UP:
				_up_t -= GEAR_UP
				_shift(p, _gear + 1)
		return
	_up_t = 0.0
	_still_t += dt
	if _gear <= 0 or _still_t < GEAR_HOLD or has_trait(&"keep"):
		return
	_down_t += dt
	if _down_t >= GEAR_DOWN:
		_down_t -= GEAR_DOWN
		_shift(p, _gear - 1)


func _shift(p: Player, to: int, quiet: bool = false) -> void:
	to = clampi(to, 0, _top())
	if to == _gear:
		return
	var up := to > _gear
	_gear = to
	_up_t = 0.0
	if _gear > 0:
		p.stats.add(&"driver_gear", &"move", GEAR_MOVE * float(_gear), "buff")
		p.stats.add(&"driver_gear", &"dmg_mul", (TR_KEEP if has_trait(&"keep") else GEAR_DMG) * float(_gear), "buff")
		p.set_buff(&"driver_gear", "단", 1.0e6, _gear)
	else:
		p.stats.remove(&"driver_gear")
		p.clear_buff(&"driver_gear")
	if quiet:
		return
	if up:
		_pop = maxf(_pop, 0.5)
		if _gear == _top():
			_fx_top(p)
		else:
			Sfx.play(&"level_tick", 0.3, 0.8 + 0.09 * float(_gear))


func _on_hurt(_h: Hit) -> void:
	if G.player != null and not has_trait(&"firm"):
		_shift(G.player, _gear - 1)


## 전용 맞아도 달리기: at full speed a blow slides off him in part.
func _on_pre_hurt(h: Hit) -> void:
	if has_trait(&"firm") and _gear >= GEAR_TOP:
		h.amount *= 1.0 - TR_FIRM


func _on_stage(_stage: int) -> void:
	if G.player != null and has_trait(&"start"):
		_shift(G.player, maxi(_gear, TR_START), true)
		_off = true


# --- basics ---------------------------------------------------------------------------------------------------

## He starts to swing from as far as he now reaches.
func engage() -> float:
	return engage_range * _reach(0) / REACH[0]


func _reach(step: int) -> float:
	return REACH[step] * (1.0 + (TR_WIDE if has_trait(&"wide") and _gear >= _top() else 0.0)) * (AWAKE_REACH if awakened else 1.0)


func _across_hit(p: Player) -> void:
	_fx_across(p, _reach(0) * p.area())
	p.melee(Hit.make(&"basic", MULT[0], &"medium").with_tag(&"driver_1").with_knock(66.0), _reach(0), HALF[0])


func _low_hit(p: Player) -> void:
	_fx_low(p, _reach(1) * p.area())
	p.melee(Hit.make(&"basic", MULT[1], &"medium").with_tag(&"driver_2").with_knock(52.0, 20.0), _reach(1), HALF[1])


## Where the tyre stands on the floor before the kick, from his feet (world px, not mirrored).
func _set_off(p: Player) -> Vector2:
	var v := p.aim * SET_AT.x
	v.y *= 0.7
	if absf(v.x) < 16.0:
		v.x = 16.0 * float(p.facing)
	return v


func _kick_update(p: Player, f: float, dt: float) -> void:
	_set_k = smoothstep(T_SET - 0.07, T_SET, f) if f < STRIKE[2] else 0.0
	_set_spin = _set_spin + p.vel.x * float(p.facing) * dt / Look.tyre_r(_awake()) if _set_k > 0.0 else 0.0
	# on the run he rolls it along in front of him and his legs run on: only the kick itself takes them
	if f > T_LEG and f < T_LEG_BACK:
		p._leg_run = minf(p._leg_run, clampf(1.0 - (f - T_LEG) / 0.06, 0.0, 1.0))


func _kick_set(p: Player) -> void:
	Sfx.play(&"hit_heavy", 0.3, 1.5)
	_scuff(p.position + _set_off(p), float(p.facing), 20.0)


func _kick_end(_p: Player, _interrupted: bool) -> void:
	_set_k = 0.0


func _kick_hit(p: Player) -> void:
	_set_k = 0.0
	var at := Mx.clamp_to_rect(p.position + _set_off(p), Cfg.ARENA, Cfg.ARENA_PAD * 0.7)
	var d := _helped(p.position, p.aim, ROLL_LEN, ROLL_R * p.area())
	_roll = _new_roll(p, ROLL_LEN * (1.0 + (TR_ROLL if has_trait(&"roll") else 0.0)), (ROLL_R_AWAKE if awakened else ROLL_R) * p.area())
	_roll.sid = p.begin_swing(&"driver_3")
	_roll.home = _roll_home
	_roll.on_home = _roll_back
	_roll.on_hit = _roll_hit
	_roll.start(p.position, at, d)
	Sfx.play(&"swing_heavy", 0.8, 1.15)
	Sfx.play(&"hit_driver", 0.7, 1.1)
	_fx_kick(at, d)


func _new_roll(p: Player, length: float, r: float) -> Roll:
	var n: Roll = Roll.new()
	n.length = length
	n.r = r
	n.wheel = Look.tyre_r(_awake())
	n.pace = clampf(p.stats.get_stat(&"aspd") / 0.95, 0.8, 2.0)
	n.draw_fn = _draw_roll
	p.world.add_extra(n)
	return n


func _away() -> bool:
	return _roll != null and is_instance_valid(_roll) and not _roll.dead and not _roll.is_queued_for_deletion()


func _roll_home() -> Vector2:
	var p := G.player
	return p.position + Vector2(18.0 * float(p.facing), 0.0) if p != null else Vector2.ZERO


func _roll_hit(e: Enemy, back: bool, me: Node2D) -> void:
	var n: Roll = me
	var k := 1.0 if not back or awakened else BACK
	var h := Hit.make(&"basic", MULT[2] * k, &"medium" if back else &"heavy").with_tag(&"driver_back" if back else &"driver_3")
	# on its way back it bumps them to the side, never on towards him
	var d := n.dir
	if back:
		var side := n.dir.orthogonal()
		d = (side * (1.0 if (e.position - n.position).dot(side) >= 0.0 else -1.0) - n.dir * 0.4).normalized()
	h = h.with_knock(34.0 if back else 58.0).with_origin(n.position).with_dir(d)
	h.swing_id = n.sid
	h.melee = false
	G.world.hit_one(e, h)


func _roll_back(_me: Node2D) -> void:
	_roll = null
	_catch = 1.0
	var p := G.player
	if p != null and not p.dead:
		Sfx.play(&"shield_up", 0.45, 1.2)


# --- 자동차 돌진 -----------------------------------------------------------------------------------------------

func _car_start(p: Player) -> void:
	p.vel = Vector2.ZERO
	p.aim_target = null
	_hits.clear()
	_leg = 0
	_riding = false
	_set_k = 0.0
	_dir = _way(p)
	p.aim = _dir
	p.face_dir(_dir)
	Sfx.play(&"blink", 0.5, 0.8)


## Where he drives: the stick (or where it was pushed when the button was pressed), else through the
## thickest group in reach. Never into a wall he already stands at: then along it.
func _way(p: Player) -> Vector2:
	var d := Vector2.ZERO
	if Pad.stick.length() > 0.5:
		d = Pad.stick.normalized()
	else:
		d = p._pushed_dir(&"sub" if _legacy_mode else &"skill")
	if d != Vector2.ZERO:
		d = _helped(p.position, d, SK_LEN, SK_R * p.area())
	else:
		d = _best_line(p.position, Vector2(float(p.facing), 0.0))
	if _room(p.position, d) >= 150.0:
		return d
	for deg: float in [25.0, 50.0, 75.0, 100.0, 130.0, 180.0]:
		var a := d.rotated(deg_to_rad(deg))
		var b := d.rotated(-deg_to_rad(deg))
		var ra := _room(p.position, a)
		var rb := _room(p.position, b)
		if maxf(ra, rb) >= 200.0:
			return a if ra >= rb else b
	return d


## A thumb is not exact, nor is a kick: up to 20 degrees beside `d`, if more of them stand there.
func _helped(from: Vector2, d: Vector2, length: float, r: float) -> Vector2:
	var best := d
	var most := _on_line(from, d, length, r)
	for deg: float in [10.0, -10.0, 20.0, -20.0]:
		var a := d.rotated(deg_to_rad(deg))
		var n := _on_line(from, a, length, r)
		if n > most + 0.5:
			most = n
			best = a
	return best


## How much stands on the way of something `r` wide that goes `length` px from `from` along `d` (an elite
## counts for two, a boss for three).
func _on_line(from: Vector2, d: Vector2, length: float, r: float) -> float:
	var far := minf(_room(from, d), length) + 40.0
	var sum := 0.0
	for o: Enemy in G.world.enemies:
		if o.dead or not o.targetable:
			continue
		var rel := o.position - from
		var along := rel.dot(d)
		if along >= -10.0 and along <= far and absf(rel.cross(d)) <= (r + o.radius) * 0.92:
			sum += 3.0 if o.leads() else (2.0 if o.is_elite else 1.0)
	return sum


func _room(from: Vector2, d: Vector2) -> float:
	return from.distance_to(_stop_at(from, d))


## The far end of a drive: inside the court, on the line.
func _stop_at(from: Vector2, d: Vector2) -> Vector2:
	var k := SK_LEN
	var lo := Cfg.ARENA.position + Vector2.ONE * (Cfg.ARENA_PAD + 14.0)
	var hi := Cfg.ARENA.end - Vector2.ONE * (Cfg.ARENA_PAD + 14.0)
	if absf(d.x) > 0.001:
		k = minf(k, maxf(((hi.x if d.x > 0.0 else lo.x) - from.x) / d.x, 0.0))
	if absf(d.y) > 0.001:
		k = minf(k, maxf(((hi.y if d.y > 0.0 else lo.y) - from.y) / d.y, 0.0))
	return from + d * k


func _best_line(from: Vector2, none: Vector2) -> Vector2:
	var best := none
	var best_s := 0.0
	for e: Enemy in G.world.enemies:
		if e.dead or not e.targetable:
			continue
		var v := e.position - from
		var l := v.length()
		if l < 2.0 or l > SK_LEN + 60.0:
			continue
		var sc := _on_line(from, v / l, SK_LEN, SK_R * G.player.area()) - l * 0.0004
		if sc > best_s:
			best_s = sc
			best = v / l
	return best


func _car_in(p: Player) -> void:
	_car = true
	_car_spin = 0.0
	_kind = Look.RACER if _awake() and not _legacy_mode else _rides % Look.KINDS
	_paint = Look.CAR_COLS[_rides % Look.CAR_COLS.size()]
	_rides += 1
	_bob = -5.0
	_bob_v = 0.0
	_nose = 0.0
	_nose_v = 1.6
	_from = p.position
	_to = _stop_at(p.position, _dir)
	Sfx.play(&"hit_heavy", 0.6, 0.8)
	_smoke(p.position + Vector2(-34.0 * float(p.facing), -8.0), -float(p.facing), 34.0, 0.26)


func _car_go(p: Player) -> void:
	_riding = true
	_nose_v -= 2.6
	Sfx.play(&"cannon_far", 0.8, 1.5)
	Sfx.play(&"swing_heavy", 0.9, 0.7)
	G.haptic(2)
	_fx_go(p, _dir)


## `t` seconds into the drive: which stretch (0 / 1), how far along it, and what the car itself does.
func _car_update(p: Player, f: float, dt: float) -> void:
	var t := f * p.act_dur
	var legs := int(p.act.get("legs_n", 1))
	var stop := T_GO + T_RIDE * float(legs) + T_TURN * float(legs - 1)
	_tail_k = smoothstep(T_CAR, T_CAR + 0.10, t) * (1.0 - smoothstep(stop + T_OUT * 0.2, stop + T_OUT * 0.42, t))
	_car_grow = clampf((t - T_CAR) / 0.09, 0.0, 1.0)
	_car_sq = 0.0
	_springs(minf(dt, 0.034))
	_car_kx = lerpf(1.0, 0.74, absf(_dir.y))
	if t < T_GO:
		# it comes rolling in under him, dips as he falls into the seat, crouches before the start
		_car_sq = 0.16 * sin(clampf((t - T_CAR) / 0.09, 0.0, 1.0) * PI) - 0.20 * sin(clampf((t - 0.19) / 0.09, 0.0, 1.0) * PI)
		_car_tilt = 0.0
		_car_spin = -80.0 * (1.0 - _car_grow) * (1.0 - _car_grow)
		return
	var u0 := (t - T_GO) / T_RIDE
	var way := 1.0
	if u0 <= 1.0:
		_leg = 0
		_way_now = _dir
		_drive(p, _from, _to, u0, dt)
	elif legs > 1 and t < T_GO + T_RIDE + T_TURN:
		# the turn: he throws it round, seen from the side it is narrow for a moment
		var k := (t - T_GO - T_RIDE) / T_TURN
		if _leg == 0:
			_leg = 1
			_hits.clear()
			_fx_turn(p, _dir)
			Sfx.play(&"slash", 0.8, 0.6)
		p.position = _to
		_way_now = Vector2.ZERO
		_car_kx *= maxf(absf(cos(k * PI)), 0.2)
		if k >= 0.5:
			p.aim = -_dir
			p.face_dir(p.aim)
	elif legs > 1 and t < stop:
		_leg = 1
		way = -1.0
		_way_now = -_dir
		_drive(p, _to, _from, (t - T_GO - T_RIDE - T_TURN) / T_RIDE, dt)
	else:
		way = -1.0 if legs > 1 else 1.0
		p.position = _from if legs > 1 else _to
		_riding = false
		_way_now = Vector2.ZERO
		_car_sq = -0.10 * sin(clampf((t - stop) / 0.12, 0.0, 1.0) * PI)
	var rush := clampf(u0 / 0.12, 0.0, 1.0) * (1.0 - clampf((t - stop) / 0.08, 0.0, 1.0))
	_car_tilt = _dir.y * way * 0.34 * rush
	if t < stop:
		_car_sq += 0.03 * sin(t * 70.0)


## The body gives and swings back: at the start its nose comes up, at the brake it goes down (looks only).
func _springs(dt: float) -> void:
	_bob_v -= (_bob * 900.0 + _bob_v * 15.0) * dt
	_bob += _bob_v * dt
	_nose_v -= ((_nose + (0.035 if _riding else 0.0)) * 420.0 + _nose_v * 11.0) * dt
	_nose = clampf(_nose + _nose_v * dt, -0.11, 0.11)


func _drive(p: Player, a: Vector2, b: Vector2, u: float, dt: float) -> void:
	var was := p.position
	var e := lerpf(u, u * u * (3.0 - 2.0 * u), 0.6)
	p.position = Mx.clamp_to_rect(a.lerp(b, clampf(e, 0.0, 1.0)), Cfg.ARENA, Cfg.ARENA_PAD)
	var way := (b - a).normalized() if a.distance_squared_to(b) > 1.0 else _dir
	_car_spin += was.distance_to(p.position)
	_ram(p, was, p.position + way * 26.0, way)
	if dt > 0.0 and int(p.act_t * 60.0) % 5 == 0:
		_fx_trail(p, way)


## Everyone the car touches, once each way: struck and thrown to the side he stands on.
func _ram(p: Player, a: Vector2, b: Vector2, way: Vector2) -> void:
	var sub := _legacy_mode
	for e: Enemy in p.world.enemies_in_capsule(a, b, SK_R * p.area()):
		var eid := e.get_instance_id()
		if _hits.has(eid):
			continue
		_hits.append(eid)
		var n := way.orthogonal()
		var side := signf((e.position - a).dot(n))
		if side == 0.0:
			side = 1.0 if (_hits.size() % 2) == 0 else -1.0
		var h := Hit.make(&"sub" if sub else &"skill", LEG_SK_MULT if sub else (SK2_MULT if awakened else SK_MULT), &"heavy" if _hits.size() == 1 else &"medium")
		h = h.with_tag(&"driver_sub_car" if sub else &"driver_car").with_dir((n * side + way * 0.45).normalized())
		h = h.with_knock(SK_KNOCK * (0.5 if awakened and _leg == 0 else 1.0), 46.0).with_accent(Pal.DRIVER)
		h.origin = p.position
		h.cast_id = p.cast_id
		h.melee = true
		_fx_ram(e, h.dir)
		if has_trait(&"slow"):
			e.add_slow(1.0 - (TR_SLOW_BOSS if e.leads() else TR_SLOW), TR_SLOW_T)
		p.world.hit_one(e, h)
		if has_trait(&"refund"):
			_run_over += 1
			if _run_over >= TR_EVERY:
				_run_over = 0
				p.cd_skill.refund(TR_REFUND)


func _car_brake(p: Player) -> void:
	_riding = false
	_nose_v += 3.0
	_bob_v += 60.0
	if not _legacy_mode or _leg_gear:
		_shift(p, _top())
	Sfx.play(&"slash", 0.6, 0.55)
	_fx_brake(p, p.aim)


func _car_leave(p: Player) -> void:
	_car = false
	_fx_gone(p)


func _car_end(p: Player, _interrupted: bool) -> void:
	if _car:
		_fx_gone(p)
	_car = false
	_riding = false
	_tail_k = 0.0


func _seat() -> Vector2:
	return Look.RACER_SEAT if _awake() and not _legacy_mode else Look.CAR_SEAT


## The road under it: where its wheels are.
func _car_road() -> Transform2D:
	var g := 1.0 - (1.0 - _car_grow) * (1.0 - _car_grow)
	var k := lerpf(0.5, 1.0, g)
	var c := cos(_car_tilt)
	var s := sin(_car_tilt)
	return Transform2D(Vector2(c, s) * k * _car_kx, Vector2(-s, c) * k, Vector2(-80.0 * (1.0 - g), 0.0))


## Its body, and he with it.
func _car_basis() -> Transform2D:
	var sy := 1.0 + _car_sq
	return _car_road() * Transform2D(Vector2(1.0, _nose) / sqrt(sy), Vector2(-_nose, 1.0) * sy, Vector2(0.0, _bob))


func _car_pose(p: Player, f: float, out: PackedFloat32Array) -> void:
	var t := f * p.act_dur
	var legs := int(p.act.get("legs_n", 1))
	var stop := T_GO + T_RIDE * float(legs) + T_TURN * float(legs - 1)
	if t < T_GO:
		Rig.sample(C_IN, t / T_GO, out)
	elif t < stop:
		var u := (t - T_GO) / T_RIDE
		if u > 1.0:
			u = clampf(1.0 - (u - 1.0) * T_RIDE / T_TURN, 0.0, 1.0) if t < T_GO + T_RIDE + T_TURN else (t - T_GO - T_RIDE - T_TURN) / T_RIDE
		Rig.sample(C_RIDE, u, out)
	else:
		Rig.sample(C_OUT, (t - stop) / T_OUT, out)
	# he sits in the car wherever that leans
	if _car and t > T_CAR + 0.09 and t < stop + T_OUT * 0.18:
		var s := _car_basis() * _seat()
		out[Rig.ROOT_X] = s.x
		out[Rig.ROOT_Y] = Rig.STAND_H + s.y
		out[Rig.ROT] = rad_to_deg(_car_tilt + _nose)
	if _legacy_mode and p.job != null:
		out[Rig.WEAPON_F] = p.job.stance[Rig.WEAPON_F]
		out[Rig.WEAPON_B] = p.job.stance[Rig.WEAPON_B]
		var k := smoothstep(stop + T_OUT * 0.45, stop + T_OUT, t)
		if k > 0.0:
			Rig.blend(out, out, p.job.stance, k)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	gain(p, awake_gain, awake_heal)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"driver_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_GROW - 0.02, "fn": _cine_grow}, {"t": CINE_T_UP - 0.06, "fn": _cine_car},
			{"t": CINE_T_UP, "fn": _cine_up}, {"t": CINE_T_UP + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	if _away():
		_roll.dead = true
		_roll = null
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_wind_v = 12.0
	_pop = 1.0
	Sfx.play(&"shield_up", 1.0, 0.8)
	G.haptic(2)
	_fx_cine_grow(p)


func _cine_car(p: Player) -> void:
	Sfx.play(&"cannon_far", 1.0, 1.4)
	_fx_cine_car(p)


func _cine_up(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_up(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"driver_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.DRIVER)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 레이서", Pal.DRIVER, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"start", "name": "%s단 출발" % str(TR_START), "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "%s단으로 시작, %s간 공격 속도 +%s" % [str(TR_START), sec(TR_START_T), pct(TR_START_ASPD)],
			"detail": "스테이지마다 다시 된다. %s단이면 이동 속도 +%s, 모든 피해 +%s다. 기어는 시작한 뒤에 평소처럼 오르내린다." % [str(TR_START), pct(GEAR_MOVE * TR_START), pct(GEAR_DMG * TR_START)],
		},
		{
			"id": &"keep", "name": "시동 켜 두기", "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "멈춰도 기어 그대로, 1단마다 피해 +%s" % pct(TR_KEEP),
			"detail": "원래는 멈추고 %s 뒤부터 %s마다 1단씩 내려간다. 이제 서서 싸워도 그대로다. 기어 1단의 피해도 +%s에서 +%s로 올라, %s단이면 모든 피해 +%s다." % [sec(GEAR_HOLD), sec(GEAR_DOWN), pct(GEAR_DMG), pct(TR_KEEP), str(GEAR_TOP), pct(TR_KEEP * GEAR_TOP)],
		},
		{
			"id": &"firm", "name": "맞아도 달리기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "맞아도 기어 그대로, %s단이면 피해 -%s" % [str(GEAR_TOP), pct(TR_FIRM)],
			"detail": "원래는 맞을 때마다 1단씩 내려간다. 보호막이 막아도, 붉은 웅덩이를 밟아도 내려간다. 그것이 모두 없어지고, 기어가 %s단 이상일 때는 받는 피해도 %s 줄어든다." % [str(GEAR_TOP), pct(TR_FIRM)],
		},
		{
			"id": &"six", "name": "%s단 기어" % str(GEAR_TOP + TR_SIX), "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "기어가 %s단까지 올라간다" % str(GEAR_TOP + TR_SIX),
			"detail": "%s단은 이동 속도 +%s, 모든 피해 +%s다. 자동차 돌진을 마치면 바로 %s단이 된다." % [str(GEAR_TOP), pct(GEAR_MOVE * GEAR_TOP), pct(GEAR_DMG * GEAR_TOP), str(GEAR_TOP + TR_SIX)],
		},
		{
			"id": &"roll", "name": "멀리 굴리기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "굴린 타이어가 %s 더 멀리 간다" % pct(TR_ROLL),
			"detail": "구르는 거리가 화면 폭의 2/5쯤에서 절반쯤으로 는다.",
		},
		{
			"id": &"slow", "name": "느림보 만들기", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "차에 치인 적은 %s 동안 느려진다" % sec(TR_SLOW_T),
			"detail": "걷는 속도가 %s 느려지고, 정예도 같다. 다시 치이면 %s를 새로 센다." % [pct(TR_SLOW), sec(TR_SLOW_T)],
		},
		{
			"id": &"wide", "name": "힘껏 휘두르기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "기어가 끝까지 차면 %s 멀리 휘두른다" % pct(TR_WIDE),
			"detail": "",
		},
		{
			"id": &"refund", "name": "여럿 치면 충전", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "차로 %s명을 칠 때마다 스킬 쿨타임 -%s" % [str(TR_EVERY), sec(TR_REFUND)],
			"detail": "%s명만 쳤으면 다음 돌진에 이어서 센다. 각성 뒤에는 갈 때와 올 때 친 수를 합쳐서 센다." % [str(TR_EVERY - 1)],
		},
	]


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"gear", "kind": "trait", "name": "속도 붙이기", "desc": "달릴수록 빠르고 세진다. %s단까지" % str(LEG_TOP),
			"detail": "%s 달릴 때마다 1단 오르고, 1단마다 이동 속도 +%s, 모든 피해 +%s다. 스테이지가 바뀌어도 이어진다." % [sec(GEAR_UP), pct(GEAR_MOVE), pct(GEAR_DMG)],
			"apply": func(p: Player) -> void: _legacy(p, &"gear"),
		},
		{
			"id": &"tyre", "kind": "basic", "name": "타이어 굴리기", "desc": "평타 %s번마다 타이어를 굴린다. %s" % [str(LEG_EVERY), pct(LEG_ROLL_MULT)],
			"detail": "빗나간 평타도 세고, 스테이지가 바뀌어도 이어 센다. 겨눈 쪽으로 화면 폭의 2/5쯤 굴러가며 지나는 적을 모두 친다.",
			"apply": func(p: Player) -> void: _legacy(p, &"tyre"),
		},
		{
			"id": &"car", "kind": "skill", "name": "자동차 돌진", "desc": "차를 타고 들이받는다. %s, 쿨타임 %s" % [pct(LEG_SK_MULT), sec(LEG_SK_CD)],
			"detail": "미는 쪽으로, 안 밀면 적이 많은 쪽으로 화면 폭의 7/10쯤까지 달린다. 차 안에서는 맞지 않고, 끊기지도 않는다.",
			"apply": func(p: Player) -> void: _legacy(p, &"car"),
		},
	]


func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"driver_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"driver_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_legacy_mode = true
	match which:
		&"gear":
			_gear = 0
			_leg_gear = true
			p.off_owner(&"legacy_driver_gear")
			p.on(&"update", _leg_update, &"legacy_driver_gear")
			p.on(&"hurt", _on_hurt, &"legacy_driver_gear")
			p.on(&"draw_back", _draw_speed, &"legacy_driver_gear")
			p.keep(&"driver_gear", _gear_left, _set_gear_back)
			p.keep_vars(&"driver_roll", self, [&"_up_t", &"_still_t", &"_down_t"])
		&"tyre":
			_leg_n = 0
			p.off_owner(&"legacy_driver_roll")
			p.on(&"basic_swing", _leg_swing, &"legacy_driver_roll")
			p.keep_vars(&"driver_tyre", self, [&"_leg_n"])
		&"car":
			p.off_owner(&"legacy_driver_car")
			p.on(&"draw_back", _leg_car_back, &"legacy_driver_car")
			p.on(&"draw_front", _leg_car_front, &"legacy_driver_car")
			p.set_sub_skill("자동차 돌진", LEG_SK_CD, _leg_car_cast, &"sub_car")


func _leg_update(dt: float) -> void:
	if G.player != null:
		_tick_gear(G.player, dt)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_EVERY:
		return
	_leg_n = 0
	var p := G.player
	if p != null and not p.dead:
		p.world.defer(0.1, _leg_roll.bind(p))


func _leg_roll(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var n := _new_roll(p, ROLL_LEN, ROLL_R * p.area())
	n.pace = 1.0
	n.on_hit = _leg_roll_hit
	n.on_home = _fx_roll_end
	n.start(p.position, Mx.clamp_to_rect(p.position + p.aim * 26.0, Cfg.ARENA, Cfg.ARENA_PAD * 0.7), p.aim)
	Sfx.play(&"swing_heavy", 0.5, 1.3)
	_scuff(p.position + p.aim * 12.0, float(p.facing), 26.0)


func _leg_roll_hit(e: Enemy, _back: bool, me: Node2D) -> void:
	var n: Roll = me
	G.world.hit_one(e, Hit.make(&"proc", LEG_ROLL_MULT, &"medium").with_tag(&"driver_leg_roll").with_knock(40.0).with_origin(n.position).with_dir(n.dir).with_accent(Pal.DRIVER))


func _leg_car_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, SK_LEN + 60.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var a := _car_action(&"driver_sub_car", 1)
	a["kind"] = &"sub"
	return a


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_swing(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.75, 1.0)


func _snd_low(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.8, 0.86)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## The middle of the tyre held in both hands: on the side the hands point to, so far that both are on its
## rim, however far apart the pose has them.
static func _held(j: Rig.Joints, r: float) -> Vector2:
	var f := j.hand(true)
	var b := j.hand(false)
	var g := r * Look.GRIP * j.s
	var d := f.distance_to(b) * 0.5
	return (f + b) * 0.5 + j.weapon_dir(true) * sqrt(maxf(g * g - d * d, 0.0))


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	if hero:
		_draw_speed(ci, j)
	if not hero or not _away():
		_draw_tyre(ci, j, hero, true)
	if hero and _car:
		_draw_car_back(ci)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	if not hero or not _away():
		_draw_tyre(ci, j, hero, false)
	Look.cap(ci, j, _awake(), _wind if hero else 0.12, G.t * 15.0)
	_draw_thumb(ci, j)
	_draw_key(ci, j)
	if hero and _car:
		_draw_car_front(ci)


## The thumb of the win gesture: one short stroke up from the fist.
func _draw_thumb(ci: CanvasItem, j: Rig.Joints) -> void:
	var f := win_frac(ci)
	var k := smoothstep(0.32, W_THUMB, f) * (1.0 - smoothstep(0.84, 0.92, f))
	if k <= 0.0:
		return
	SkinLook.fist(ci, j, true, 3.4 * j.s, Vector2(-1.5, -9.0 * k) * j.s, 3.8 * j.s)


## The key of the opening: a short stem ahead of his fist, and its bow that goes round with the turn.
func _draw_key(ci: CanvasItem, j: Rig.Joints) -> void:
	var f := open_frac(ci)
	if f < 0.0 or f > OP_KEY2 + 0.2:
		return
	var h := j.hand(true)
	var q := h + Vector2(7.5, 0.0) * j.s
	var turned := smoothstep(OP_KEY1 - 0.06, OP_KEY1, f) * (1.0 - smoothstep(OP_KEY1 + 0.02, 0.27, f)) + smoothstep(OP_KEY2 - 0.06, OP_KEY2, f)
	var n := Vector2.from_angle(-1.5 + 1.4 * turned) * 4.6 * j.s
	Ink.stroke(ci, h, q, 3.2 * j.s, Pal.DARK)
	Ink.stroke(ci, q - n, q + n, 3.6 * j.s, Pal.DARK)


## In his hands, on the floor before the kick, or on the tail of the car. `behind`: only what lies behind him.
func _draw_tyre(ci: CanvasItem, j: Rig.Joints, hero: bool, behind: bool) -> void:
	var awake := _awake()
	var r := Look.tyre_r(awake) * j.s
	var c := _held(j, Look.tyre_r(awake))
	var open := open_frac(ci)
	if open >= 0.0 and open < OP_GRAB:
		# one hand on it: where it would be if the other one were there too
		var w := j.weapon_dir(false)
		var g := Look.tyre_r(awake) * Look.GRIP
		c = j.hand(false) + (w * sqrt(g * g - 81.0) + Vector2(w.y, -w.x) * 9.0) * j.s
	var back := c.x < j.p[Rig.J_SH].x - 5.0 * j.s
	var spin := atan2(j.weapon_dir(true).y, j.weapon_dir(true).x) if open < 0.0 or open >= OP_GRAB else atan2(j.weapon_dir(false).y, j.weapon_dir(false).x)
	var gear := 0.0
	if hero:
		var p := G.player
		if _set_k > 0.0:
			var o := _set_off(p)
			c = c.lerp(Vector2(o.x * float(p.facing), o.y - r), _set_k)
			back = o.y < -2.0
			spin += _set_spin
		elif _tail_k > 0.0:
			# between his hands and the tail it goes low behind his back, never past his face
			var tail := _car_basis() * Look.CAR_TAIL[_kind]
			var low := tail.lerp(Vector2(30.0, -48.0), 1.0 - _tail_k)
			c = low.lerp(c, smoothstep(0.65, 1.0, 1.0 - _tail_k))
			back = c.x < 6.0
			spin -= _tail_k * 3.0
		gear = float(_gear) / float(_top())
		r *= 1.0 + 0.16 * _pop * _pop
	var stood := _win_stood(win_frac(ci))
	if stood > 0.0:
		# its rim comes to lie under his palm: the bigger one stands a little further back
		var up := W_TYRE.y * j.s + r
		var x := W_TYRE.x * j.s - sqrt(maxf(r * r - up * up, 0.0))
		c = Vector2(lerpf(c.x, x, stood), lerpf(c.y, -r, stood * stood))
		back = c.x < j.p[Rig.J_SH].x - 5.0 * j.s
		spin -= 1.6 * stood
	if back == behind:
		Look.tyre(ci, c, r, spin, awake, 1.0, 1.0, 1.0, 0.0, gear)


func _draw_roll(ci: CanvasItem, me: Node2D) -> void:
	var n: Roll = me
	var awake := _awake() and not _legacy_mode
	var r := Look.tyre_r(awake)
	var c := Vector2(0.0, -r - n.hop)
	if n.back and n.left < 90.0:
		c.y -= 30.0 * (1.0 - n.left / 90.0)        # it jumps up to his hands
	var d := n.dir
	var fast := clampf(n.speed / 700.0, 0.0, 1.0)
	if fast > 0.2:
		Brush.line(ci, A_WIND, int(n.age * 14.0) % 3, 0, c - d * (r + 18.0 + 52.0 * fast), c - d * (r + 1.0), r * 2.1, Pal.DRIVER)
	Look.tyre(ci, c, r, n.spin, awake, lerpf(0.5, 1.0, minf(absf(d.x) * 1.25, 1.0)), -signf(d.x + 0.001),
		1.0, 0.0, 0.0 if _legacy_mode else float(_gear) / float(_top()))


## The wind off his back from the fourth gear on (as a sub job: in the top one), three drawings of it in turn.
func _draw_speed(ci: CanvasItem, _j: Rig.Joints) -> void:
	var p := G.player
	if p == null or ci != p or _car or _gear < mini(4, _top()) or p.vel.length() < GEAR_V:
		return
	var top := _gear >= _top()
	var d := p.vel.normalized()
	d.x *= float(p.facing)
	if absf(d.x) < 0.4:
		return                       # (straight up or down it would hang between his legs)
	var c := Vector2(-3.0, lerpf(-30.0, -47.0, absf(d.x)))
	Brush.line(ci, A_WIND, int(G.t * 12.0) % 3, 0, c - d * (84.0 if top else 64.0), c - d * 15.0, 54.0 if top else 40.0, Pal.DRIVER if top else Pal.DARK)


func _draw_car_back(ci: CanvasItem) -> void:
	var t := _car_basis()
	var racer := _kind == Look.RACER
	var p := G.player
	# (up or down the court it would lie along the tyre mark like a second one: there the mark alone tells it)
	if _riding and p != null and absf(_way_now.x) > 0.4:
		var d := Vector2(_way_now.x * float(p.facing), _way_now.y)
		var b := t * Vector2(0.0, -32.0) - d * lerpf(26.0, 92.0 if racer else 76.0, absf(d.x))
		Brush.line(ci, A_WIND, int(G.t * 15.0) % 3, 0, b - d * 150.0, b, 74.0, Pal.DRIVER)
	Look.car_back(ci, _kind, _paint, t)


func _draw_car_front(ci: CanvasItem) -> void:
	var bump := _bob > 1.6 or (_riding and int(G.t * 13.0) % 3 == 0)
	Look.car_front(ci, _kind, _paint, _car_basis(), _car_road(), bump, _car_spin, _riding)


func _leg_car_back(ci: CanvasItem, _j: Rig.Joints) -> void:
	if _car:
		_draw_car_back(ci)


func _leg_car_front(ci: CanvasItem, _j: Rig.Joints) -> void:
	if _car:
		_draw_car_front(ci)


## On another main job: a small tyre slung on the back.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
	var c := j.p[Rig.J_SH].lerp(j.p[Rig.J_HIP], 0.5) + Vector2(ax.y, -ax.x) * -11.0 * j.s
	Look.tyre(ci, c, 10.5 * j.s, 0.4, false)


# --- effects (every G.fx call lives here; the drawings are his own book, tools/fx/jobs/driver.py) -------------------

static var A_SWING := Brush.art(&"driver", &"swing")
static var A_SKID := Brush.art(&"driver", &"skid")
static var A_WIND := Brush.art(&"driver", &"wind")
static var A_FUMES := Brush.art(&"driver", &"fumes")
static var A_OFF := Brush.art(&"driver", &"start")
static var A_BOOT := Brush.art(&"driver", &"boot")
static var A_SPIN := Brush.art(&"driver", &"start")
static var A_SLIDE := Brush.art(&"driver", &"stop")

## A swing along his own page. `slash` lies over the bodies; thrown up the screen that would be over his face, so there the
## same stroke goes under them.
static func _swing(p: Player, c: Vector2, ang: float, r: float, deg: float, thick: float, life: float, sweep: float, sq: float, art: Brush.Art) -> void:
	if p.aim.y > -0.3:
		G.fx.slash(c, ang, r, deg, {"col": Pal.DRIVER, "thick": thick, "life": life, "sweep": sweep, "squash": sq, "follow": p, "art": art})
		return
	var half := deg_to_rad(deg) * 0.5 * sweep
	G.fx.play_arc(art, c, r - thick * 0.44, ang - half, ang + half, thick * 1.22, life, {"col": Pal.DRIVER, "squash": sq, "follow": p, "under": true, "hand": 0})



func _fx_across(p: Player, reach: float) -> void:
	var sw := float(p.facing)
	_swing(p, p.position + Vector2(0.0, -44.0), p.aim.angle() + 0.1 * sw, reach, 150.0, 37.0 if awakened else 30.0, 0.17, -sw, 0.72, A_SWING)


## Down onto the floor: the tread round his feet, and the dust it throws up.
func _fx_low(p: Player, reach: float) -> void:
	var sw := float(p.facing)
	G.fx.slash(p.position + Vector2(0.0, -14.0), p.aim.angle() + 0.1 * sw, reach, 162.0,
		{"col": Pal.DRIVER, "thick": 33.0 if awakened else 27.0, "life": 0.17, "sweep": sw, "squash": 0.5, "follow": p, "art": A_SWING})
	_scuff(p.position + p.aim * 20.0, float(p.facing), 30.0)


func _fx_kick(at: Vector2, d: Vector2) -> void:
	var c := at + Vector2(0.0, -Look.tyre_r(_awake()))
	G.fx.play(A_BOOT, c - d * 6.0, d, 46.0, 0.16, {"col": Pal.DRIVER, "flip": d.x < 0.0})
	_mark(at - d * 8.0, at + d * 104.0, 17.0, 0.34)
	_scuff(at - d * 6.0, 1.0 if d.x >= 0.0 else -1.0, 30.0)
	G.fx.kick(d, 3.0)


func _fx_roll_end(me: Node2D) -> void:
	_scuff(me.position, 1.0, 28.0)


## Top gear: said once, when he gets there.
func _fx_top(p: Player) -> void:
	Sfx.play(&"ui_ready", 0.45, 1.1)
	# (after a ride he still hops down from the car: the word stands clear of his cap)
	var lift := 74.0 if p.act.get("kind", &"") in [&"skill", &"sub"] else 34.0
	G.fx.text(p.position + Vector2(0.0, -p.body_h - lift), "%d단!" % _gear, Pal.DRIVER, 24, 0.55)
	if p.act.get("kind", &"") not in [&"skill", &"sub"]:
		_smoke(p.position + Vector2(-14.0 * float(p.facing), -10.0), -float(p.facing), 34.0, 0.26)


## One tyre mark on the floor: a dry brush dragged along the way, never the same one twice running.
func _mark(a: Vector2, b: Vector2, w: float, life: float) -> void:
	_mark_n += 1
	G.fx.play_line(A_SKID, a, b, w, life, {"col": Pal.DRIVER, "ground": true, "hand": _mark_n % 4})


## Exhaust, blown off behind him: it lies along the floor and lifts whichever way he goes, so it is never turned with him.
func _smoke(at: Vector2, back: float, r: float, life: float) -> void:
	G.fx.play(A_FUMES, at, Vector2(back, 0.0), r, life, {"col": Pal.DRIVER, "under": true, "flip": back < 0.0})


## Rubber on the floor, thrown back from whatever set off to the side `f`: two black licks, never a ball.
func _scuff(at: Vector2, f: float, r: float) -> void:
	G.fx.play(A_OFF, at, Vector2(f, 0.0), r, 0.16, {"col": Pal.DRIVER, "under": true, "flip": f < 0.0})


## The wheels spin before they grip: a burn-out, the exhaust, and he is gone.
func _fx_go(p: Player, d: Vector2) -> void:
	var at := p.position
	var n := d.orthogonal()
	_mark(at - d * 118.0 - n * 7.0, at - d * 8.0 + n * 3.0, 31.0, 0.42)
	var f := float(p.facing)
	G.fx.play(A_SPIN, at - d * 30.0, Vector2(f, 0.0), 62.0, 0.2, {"col": Pal.DRIVER, "under": true, "flip": f < 0.0})
	_smoke(at - d * 58.0 + Vector2(0.0, -12.0), -f, 64.0, 0.36)
	_mark_at = at + d * 10.0
	G.fx.kick(d, 6.0)
	G.fx.shake(0.2)


const MARK_OFF: Array[float] = [8.0, -6.0, 2.0, -10.0, 11.0]
const MARK_W: Array[float] = [23.0, 15.0, 27.0, 18.0, 13.0]

## On the way: the car swims a little, and what it leaves is one long torn mark that changes from wheel to wheel.
func _fx_trail(p: Player, d: Vector2) -> void:
	var n := d.orthogonal()
	var i := _mark_n % 5
	var at := p.position - d * 30.0
	if (at - _mark_at).dot(d) > 26.0:
		_mark(_mark_at - d * 12.0 + n * MARK_OFF[(i + 4) % 5] * 0.6, at + n * MARK_OFF[i], MARK_W[i], 0.36)
		_mark_at = at
	if i % 2 == 0:
		_smoke(p.position - d * 66.0 + Vector2(0.0, -12.0), -float(p.facing), 36.0 + 7.0 * float(i % 3), 0.3)


## (the bumper itself is his hit mark: this is only what it does to the floor)
func _fx_ram(e: Enemy, d: Vector2) -> void:
	_bob_v -= 110.0
	_nose_v -= 1.5
	_scuff(e.position, 1.0 if d.x >= 0.0 else -1.0, 34.0)


## The turn: he throws it round: the back wheel draws the bow, the front one only a short hook inside it.
func _fx_turn(p: Player, d: Vector2) -> void:
	var at := p.position
	var a := d.angle()
	G.fx.play_arc(A_SKID, at - d * 26.0, 68.0, a - 2.0, a + 0.35, 31.0, 0.46, {"col": Pal.DRIVER, "ground": true, "hand": 0, "squash": 0.8})
	G.fx.play_arc(A_SKID, at - d * 30.0, 74.0, a + 0.2, a + 1.9, 24.0, 0.5, {"col": Pal.DRIVER, "ground": true, "hand": 2, "squash": 0.74})
	G.fx.play_arc(A_SKID, at - d * 6.0 + d.orthogonal() * 7.0, 33.0, a - 1.1, a + 0.9, 15.0, 0.36, {"col": Pal.DRIVER, "ground": true, "hand": 1, "squash": 0.8})
	_slide(at + d * 34.0, p)
	_mark_at = at - d * 10.0
	G.fx.shake(0.25)


## What the braking wheels push up in front of them.
func _slide(at: Vector2, p: Player) -> void:
	var f := float(p.facing)
	G.fx.play(A_SLIDE, at, Vector2(f, 0.0), 54.0, 0.22, {"col": Pal.DRIVER, "under": true, "flip": f < 0.0})


## The brake: one long bite, and a short one across it where the tail breaks out.
func _fx_brake(p: Player, d: Vector2) -> void:
	var at := p.position
	var n := d.orthogonal()
	_mark(at - d * 128.0 + n * 5.0, at + d * 22.0 - n * 4.0, 32.0, 0.46)
	_mark(at - d * 46.0 - n * 19.0, at + d * 40.0 + n * 9.0, 17.0, 0.38)
	_slide(at + d * 40.0, p)


## He is out: the car drives off on its own and is gone in its own smoke.
func _fx_gone(p: Player) -> void:
	var at := p.position
	var f := float(p.facing)
	_smoke(at + Vector2(-f * 44.0, -10.0), -f, 56.0, 0.34)
	G.fx.custom(_draw_gone.bind(_kind, _paint, at, f, _car_spin), 0.32, true)


static func _draw_gone(ci: CanvasItem, t: float, kind: int, col: Color, at: Vector2, f: float, spin: float) -> void:
	var x := 230.0 * t * (0.3 + 0.7 * t)
	var k := 1.0 - t * t * t
	var road := Transform2D(Vector2(f * k, 0.0), Vector2(0.0, k), at + Vector2(f * x, 0.0))
	var nose := -0.10 * sin(minf(t * 1.5, 1.0) * PI)
	var body := road * Transform2D(Vector2(1.0, nose), Vector2(-nose, 1.0), Vector2(0.0, -1.5 * sin(t * 24.0)))
	Look.car_back(ci, kind, col, body)
	Look.car_front(ci, kind, col, body, road, int(t * 9.0) % 3 == 1, spin + x, true)


func _fx_cine_begin(_p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25


func _fx_cine_grow(p: Player) -> void:
	var f := float(p.facing)
	var head := p.to_world(p.j.p[Rig.J_HEAD])
	G.fx.play(A_BOOT, head + Vector2(f * 6.0, 0.0), Vector2(f, 0.0), 70.0, 0.2, {"col": Pal.DRIVER, "under": true, "flip": f < 0.0})
	_smoke(p.position + Vector2(-f * 22.0, -10.0), -f, 58.0, 0.34)


## The racer goes through behind him, once across the whole picture, and its marks stay a moment longer than it does.
func _fx_cine_car(p: Player) -> void:
	var at := p.position + Vector2(0.0, -16.0)
	var f := float(p.facing)
	for i in 4:
		var x := -500.0 + 260.0 * float(i)
		_mark(at + Vector2(f * x, 6.0 + MARK_OFF[i]), at + Vector2(f * (x + 292.0), 6.0 + MARK_OFF[i + 1] * 0.7), 24.0 + MARK_W[i], 0.62 + 0.05 * float(i))
	G.fx.custom(_draw_through.bind(at, f), 0.42, true)


static func _draw_through(ci: CanvasItem, t: float, at: Vector2, f: float) -> void:
	var o := at + Vector2(f * lerpf(-560.0, 620.0, t), 0.0)
	var road := Transform2D(Vector2(f * 1.7, 0.0), Vector2(0.0, 1.5), o)
	var body := road * Transform2D(Vector2.RIGHT, Vector2.DOWN, Vector2(0.0, 1.6 * sin(t * 50.0)))
	Brush.line(ci, A_WIND, int(t * 8.0) % 3, 0, o + Vector2(-f * 430.0, -52.0), o + Vector2(-f * 118.0, -48.0), 128.0, Pal.DRIVER)
	Look.car_back(ci, Look.RACER, Pal.DRIVER, body)
	Look.car_front(ci, Look.RACER, Pal.DRIVER, body, road, int(t * 12.0) % 3 == 1, t * 690.0, true)


## A doughnut round the winner: three marks of three sizes that do not close.
func _fx_cine_up(p: Player) -> void:
	G.fx.base_zoom = 1.0
	var at := p.position
	G.fx.play_arc(A_SKID, at, 212.0, -0.5, 1.9, 56.0, 0.46, {"col": Pal.DRIVER, "ground": true, "hand": 0, "squash": 0.6})
	G.fx.play_arc(A_SKID, at + Vector2(-8.0, 4.0), 224.0, 1.7, 3.7, 44.0, 0.52, {"col": Pal.DRIVER, "ground": true, "hand": 2, "squash": 0.6})
	G.fx.play_arc(A_SKID, at + Vector2(6.0, 0.0), 198.0, 3.6, 5.3, 50.0, 0.42, {"col": Pal.DRIVER, "ground": true, "hand": 3, "squash": 0.6})
	G.fx.play_arc(A_SKID, at, 128.0, 2.3, 4.4, 27.0, 0.36, {"col": Pal.DRIVER, "ground": true, "hand": 1, "squash": 0.6})
	for f: float in [1.0, -1.0]:
		_smoke(at + Vector2(f * 44.0, -12.0), f, 84.0 if f > 0.0 else 66.0, 0.4)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
