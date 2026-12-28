extends Job
## 기사 — the plain, sturdy soldier: a helmet, a sword and a shield.
##
## Basic: two different cuts (one down from the shoulder, one ripped up from below) and a bash with the
## shield that stuns. Trait 방패 막기: every few seconds the shield stops ONE hit completely, and his
## next blow after that is harder (the blade turns steel blue until it has landed). Skill 크게 베기: he
## plants himself behind the raised shield, then one wide cut. It is a commitment, not a way out: he
## stands still, hits taken behind the shield are smaller but they do land.
## Awakening 기사단장: the bash runs on along the ground, the skill cuts twice, the shield is back
## sooner and a stopped hit is answered on everyone around him.
##
## The three drawings are in knight_look.gd. The state of the trait is ON the shield: solid = ready,
## white and filling from the point up = not yet.
##
## HOW THE MOVES ARE KEYED. _k() takes the arms as [upper arm, elbow, held item], the item's angle
## ABSOLUTE (0 = down, 90 = forward, 180 = up), so a blade or the shield keeps its line whatever the arm
## does. Each strike: a coil that is still sinking when it breaks, the hips one frame ahead of the arm,
## the arrival on the event's frame, that drawing held, a recoil, and a settle longer than the strike.

const Look := preload("res://src/jobs/knight_look.gd")

# --- the shield (trait) ---
const BLOCK_CD := 6.0
const BLOCK_CD_AWAKE := 4.5
const BLOCK_GRACE := 0.3          # the beat after a stopped hit (half of what a taken hit gives)
const BONUS := 0.5                # the first blow after a stopped hit
const BONUS_KEEP := 4.0
const SHOCK_R := 115.0            # awakened: a stopped hit is answered around him
const SHOCK_MULT := 0.8
const SHOCK_KNOCK := 70.0

# --- basics ---
const DUR: Array[float] = [0.50, 0.48, 0.62]
const STRIKE: Array[float] = [0.36, 0.34, 0.37]
const REACH: Array[float] = [86.0, 86.0, 68.0]
const HALF: Array[float] = [62.0, 68.0, 60.0]
const MULT: Array[float] = [1.2, 1.2, 1.85]
const BASH_KNOCK := 90.0
const BASH_STUN := 0.5
const WAVE_LEN := 165.0           # awakened: the bash runs on
const WAVE_HALF := 34.0
const WAVE_MULT := 0.5

# --- skill ---
const SK_DUR := 0.98
const SK_T := 0.50                # the cut lands
const SK_REACH := 150.0
const SK_HALF := 100.0
const SK_MULT := 4.2
const SK2_DUR := 1.24
const SK2_T1 := 0.40
const SK2_T2 := 0.68
const SK2_REACH := 175.0
const SK2_MULT := 2.7

const CINE_DUR := 1.6
const CINE_T_PLANT := 0.16
const CINE_T_GROW := 0.46
const CINE_T_RAISE := 0.68

# --- job-only augments ---
const TR_QUICK := 2.0
const TR_BONUS := 2.0
const TR_PUSH_R := 120.0
const TR_PUSH_STUN := 1.0
const TR_PUSH_KNOCK := 60.0
const TR_BASH := 0.4
const TR_BASH_STUN := 0.5
const TR_LONG := 0.3
const TR_REFUND := 3.0
const TR_SINGLE := 1.0

# --- handed down to another job ---
const LEG_BLOCK_CD := 10.0
const LEG_BASH_EVERY := 4
const LEG_BASH_R := 92.0
const LEG_BASH_HALF := 65.0
const LEG_BASH_MULT := 0.8
const LEG_BASH_STUN := 0.5
const LEG_CUT_MULT := 2.8
const LEG_CUT_CD := 12.0
const LEG_CUT_DUR := 0.8
const LEG_CUT_T := 0.42

## The arms of the stance: the sword trails low behind him, the shield stands in front of the chest.
const SW0: Array[float] = [-34.0, 24.0, -52.0]
const SH0: Array[float] = [26.0, 58.0, 4.0]


static func _arms(sw: Array[float], sh: Array[float], body: Dictionary) -> Dictionary:
	var p := body.duplicate()
	p["armF"] = sw[0]
	p["elbowF"] = sw[1]
	p["weaponF"] = sw[2] - sw[0] - sw[1]
	p["armB"] = sh[0]
	p["elbowB"] = sh[1]
	p["weaponB"] = sh[2] - sh[0] - sh[1]
	return p


static func _k(t: float, sw: Array[float], sh: Array[float], body: Dictionary, e: String = "linear", smear: int = 0) -> Dictionary:
	return {"t": t, "p": _arms(sw, sh, body), "e": e, "smear": smear}


static var STANCE_K: PackedFloat32Array = Rig.pose(_arms(SW0, SH0, {
	"torso": 3, "spine": 3, "head": 0, "legF": 20, "kneeF": 6, "legB": -20, "kneeB": 6, "twist": -1.5,
}))
## He MARCHES: bolt upright behind the shield, the knees up square in front of him, every boot set down flat. The
## sword arm goes with it, straight as a rod.
const STEP_K := 0.94
static var RUN_K: Dictionary = Rig.run_style({"lean": 3.0, "arm_swing": 14.0, "elbow": 40.0, "knee": 104.0, "bob": 4.6, "sink": 0.5,
	"spine": -3.0, "sq": 0.055, "twist": 1.0, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})


# The marching leg, from the push to the boot's next contact (see Rig._run_leg): the knee comes straight up in front of
# him, the shin hangs plumb under it, and the boot is stamped down flat from there. No heel flies up behind.
static var MARCH_U := PackedFloat32Array([0.0, 0.15, 0.34, 0.54, 0.74, 0.9, 1.0])
static var MARCH_X := PackedFloat32Array([0.0, 0.1, 0.42, 0.78, 0.97, 1.03, 1.0])
static var MARCH_H := PackedFloat32Array([0.0, 0.62, 1.05, 1.12, 1.08, 0.52, 0.0])
const MARCH_TRAVEL := TAU / (Player.RUN_PHASE_PER_PX * STEP_K) * Rig._RUN_FS      # px a boot stands on the ground for
const MARCH_LIFT := 20.0


## The leg in the air marches; the one on the ground is the run's own (it does not slide).
func _march(out: PackedFloat32Array, ph: float) -> void:
	var pf := fposmod(ph / TAU, 1.0)
	var hip_h := Rig.STAND_H - (out[Rig.ROOT_Y] - stance[Rig.ROOT_Y])
	var hip_x := 2.2 * cos(TAU * pf)
	for i in 2:
		var u := (fposmod(pf + 0.5 * float(i), 1.0) - Rig._RUN_FS) / (1.0 - Rig._RUN_FS)
		if u <= 0.0:
			continue
		Rig.leg_ik(out, i == 0, MARCH_TRAVEL * (Rig.keyed(MARCH_U, MARCH_X, u) - 0.5) - (hip_x if i == 0 else -hip_x),
			hip_h - MARCH_LIFT * maxf(Rig.keyed(MARCH_U, MARCH_H, u), 0.0))


## A key of an ADDITIVE clip (Job.moves). The shield keeps its line: what the arm turns, the shield turns back.
static func _a(t: float, sw: Array[float], sh: Array[float], body: Dictionary, e: String = "linear") -> Dictionary:
	var p := body.duplicate()
	p["armF"] = sw[0]
	p["elbowF"] = sw[1]
	p["weaponF"] = sw[2] - sw[0] - sw[1]
	p["armB"] = sh[0]
	p["elbowB"] = sh[1]
	p["weaponB"] = sh[2] - sh[0] - sh[1]
	return {"t": t, "p": p, "e": e}


# HOW HE MOVES (Job.moves): the shield goes first and he goes after it. Setting off he ducks behind it, braking he
# stamps and it comes down on the floor in front of him, turning it is round before he is.
static var M_START: Array = Rig.clip(Player.ZERO, [
	_a(0.0, [-16, 6, -10], [34, -8, 0], {"torso": 15, "spine": 9, "head": 3, "rootY": 7, "squash": -0.12}),
	_a(0.5, [-8, 2, -6], [16, -2, 0], {"torso": 8, "spine": 4, "head": 0, "rootY": 3, "squash": -0.05}, "out_quad"),
	_a(1.0, [0, 0, 0], [0, 0, 0], {}, "in_out_sine"),
])
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	_a(0.0, [-20, 0, -26], [36, -14, 0], {"torso": -17, "spine": -7, "head": 6, "rootX": -7, "rootY": 3, "squash": 0.04}),
	_a(0.13, [-26, 0, -34], [44, -18, 0], {"torso": -19, "spine": -8, "head": 8, "rootX": -8, "rootY": 3, "squash": 0.07}, "out_quad"),
	_a(0.30, [-16, 6, -34], [-34, -44, 0], {"torso": 31, "spine": 17, "head": -24, "rootX": 5, "rootY": 16, "squash": -0.16}, "in_cubic"),
	_a(0.36, [-13, 8, -28], [-29, -40, 0], {"torso": 27, "spine": 15, "head": -20, "rootX": 4, "rootY": 14, "squash": -0.10}, "out_quad"),
	_a(0.56, [-15, 6, -32], [-33, -43, 0], {"torso": 29, "spine": 16, "head": -22, "rootX": 5, "rootY": 15, "squash": -0.14}, "in_out_sine"),
	_a(0.84, [5, -2, 4], [7, 3, 0], {"torso": -4, "spine": -3, "head": 3, "rootX": -1, "rootY": 0, "squash": 0.03}, "in_out_sine"),
	_a(1.0, [0, 0, 0], [0, 0, 0], {}, "in_out_sine"),
])
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	_a(0.0, [20, 14, 30], [44, -26, -14], {"torso": -4, "spine": -4, "head": 5, "twist": -3, "rootY": 5, "squash": -0.10}),
	_a(0.4, [6, 8, 10], [20, -10, -6], {"torso": 5, "spine": 3, "head": 0, "twist": -1.5, "rootY": 3, "squash": -0.06}, "out_quad"),
	_a(0.75, [-5, 0, -6], [-8, 4, 3], {"torso": -2, "twist": 1}, "in_out_sine"),
	_a(1.0, [0, 0, 0], [0, 0, 0], {}, "in_out_sine"),
])

## 1. Down from the shoulder: the sword goes up and lies back over him, the weight on the back leg; he
## falls forward under it.
static var C_CUT: Array = Rig.clip(STANCE_K, [
	_k(0.0, [140, 46, 214], [50, 44, 4], {"torso": -8, "spine": -6, "twist": -4, "squash": -0.06, "rootX": -4, "head": 4, "legF": 32, "kneeF": 4, "legB": -18, "kneeB": 24}),
	_k(0.15, [196, 48, 262], [74, 22, 2], {"torso": -19, "spine": -14, "twist": -7, "hips": 3, "squash": -0.11, "rootX": -10, "head": 10, "legF": 40, "kneeF": 4, "legB": -14, "kneeB": 40}, "out_quad"),
	_k(0.275, [207, 50, 276], [80, 16, 0], {"torso": -23, "spine": -17, "twist": -8, "hips": 4, "squash": -0.13, "rootX": -12, "head": 13, "legF": 41, "kneeF": 4, "legB": -14, "kneeB": 42}),
	_k(0.305, [198, 46, 266], [40, 62, 0], {"torso": 8, "spine": -6, "twist": 0, "squash": -0.06, "rootX": 7, "head": 2, "legF": 66, "kneeF": 66, "legB": -27, "kneeB": 10}, "in_quad"),
	_k(0.36, [58, 4, 56], [-26, 104, -6], {"torso": 42, "spine": 22, "twist": 10, "hips": -5, "squash": -0.08, "rootX": 13, "head": -20, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.12}, "in_cubic", 1),
	_k(0.44, [47, 6, 42], [-28, 106, -6], {"torso": 44, "spine": 23, "twist": 10, "hips": -5, "squash": -0.09, "rootX": 13, "head": -20, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.08}, "linear", 1),
	_k(0.57, [28, 34, 48], [6, 84, 0], {"torso": 24, "spine": 9, "twist": 6, "hips": -2, "squash": -0.02, "rootX": 9, "head": -7, "legF": 52, "kneeF": 46, "legB": -37, "kneeB": 0}, "out_back"),
	_k(0.76, [-26, 78, 2], [22, 68, 4], {"torso": 11, "spine": 5, "twist": 3, "squash": 0.0, "rootX": 5, "head": 0, "legF": 42, "kneeF": 38, "legB": -29, "kneeB": 0}, "in_out_quad"),
	_k(1.0, SW0, SH0, {"torso": 5, "rootX": 2, "legF": 24, "kneeF": 10, "legB": -22, "kneeB": 5}, "settle"),
], {"lag": {"head": 0.03}})

## 2. Ripped up from below: he sits down over the front knee, the sword far behind, and comes up with it.
static var C_RIP: Array = Rig.clip(STANCE_K, [
	_k(0.0, [-46, 18, -58], [34, 60, 4], {"torso": 16, "spine": 9, "twist": 6, "squash": -0.07, "rootX": 5, "head": 2, "legF": 42, "kneeF": 40, "legB": -35, "kneeB": 0}),
	_k(0.15, [-74, 12, -96], [58, 40, 10], {"torso": 30, "spine": 17, "twist": 8, "hips": -4, "squash": -0.15, "rootX": 9, "head": -10, "legF": 52, "kneeF": 63, "legB": -41, "kneeB": 0}, "out_quad"),
	_k(0.26, [-82, 10, -108], [62, 36, 12], {"torso": 33, "spine": 18, "twist": 9, "hips": -4, "squash": -0.17, "rootX": 10, "head": -11, "legF": 54, "kneeF": 67, "legB": -42, "kneeB": 0}),
	_k(0.30, [-52, 14, -92], [30, 66, 2], {"torso": 12, "spine": 2, "twist": 3, "squash": -0.06, "rootX": 9, "head": -2, "legF": 44, "kneeF": 44, "legB": -36, "kneeB": 0}, "in_quad"),
	_k(0.34, [120, 4, 128], [-40, 76, -14], {"torso": -20, "spine": -18, "twist": -8, "hips": 4, "squash": 0.12, "rootX": 3, "rootY": -5, "head": 8, "legF": 26, "kneeF": 4, "legB": -27, "kneeB": 2, "strAF": 0.12}, "in_cubic", 1),
	_k(0.42, [130, 6, 143], [-42, 78, -14], {"torso": -22, "spine": -19, "twist": -8, "hips": 4, "squash": 0.12, "rootX": 3, "rootY": -5, "head": 9, "legF": 26, "kneeF": 4, "legB": -27, "kneeB": 2, "strAF": 0.06}, "linear", 1),
	_k(0.56, [146, 24, 186], [0, 78, -2], {"torso": -11, "spine": -9, "twist": -4, "squash": 0.0, "rootX": 1, "head": 4, "legF": 26, "kneeF": 14, "legB": -23, "kneeB": 6}, "out_back"),
	_k(0.70, [84, 60, 130], [22, 64, 2], {"torso": -5, "spine": -3, "twist": -2, "squash": -0.03, "head": 1, "legF": 26, "kneeF": 18, "legB": -22, "kneeB": 8}, "in_out_quad"),
	_k(0.84, [-18, 82, 24], [25, 60, 3], {"torso": 3, "spine": 2, "twist": -1, "squash": -0.01, "head": 1, "legF": 24, "kneeF": 14, "legB": -21, "kneeB": 8}, "in_quad"),
	_k(1.0, SW0, SH0, {"torso": 2}, "out_quad"),
], {"lag": {"head": 0.03}})

## 3. The shield: pulled in tight against the ribs, then thrown with the whole body behind it.
static var C_BASH: Array = Rig.clip(STANCE_K, [
	_k(0.0, [-20, 60, 10], [2, 96, 4], {"torso": -10, "spine": -8, "twist": 5, "squash": -0.06, "rootX": -5, "head": 5, "legF": 34, "kneeF": 6, "legB": -17, "kneeB": 27}),
	_k(0.17, [22, 58, 50], [-42, 134, 10], {"torso": -22, "spine": -16, "twist": 9, "hips": 4, "squash": -0.13, "rootX": -11, "head": 11, "legF": 41, "kneeF": 6, "legB": -12, "kneeB": 44}, "out_quad"),
	_k(0.29, [28, 58, 56], [-50, 140, 12], {"torso": -26, "spine": -18, "twist": 10, "hips": 4, "squash": -0.16, "rootX": -13, "head": 13, "legF": 43, "kneeF": 8, "legB": -11, "kneeB": 49}),
	_k(0.32, [-24, 84, -4], [-40, 134, 8], {"torso": 8, "spine": -4, "twist": 3, "squash": -0.10, "rootX": 5, "head": 2, "legF": 68, "kneeF": 68, "legB": -28, "kneeB": 8}, "in_quad"),
	_k(0.37, [-96, 14, -104], [88, 4, 12], {"torso": 38, "spine": 18, "twist": -11, "hips": -5, "squash": -0.08, "rootX": 16, "head": -18, "legF": 61, "kneeF": 44, "legB": -46, "kneeB": 0, "strAB": 0.2, "strLB": 0.08}, "in_cubic", 1),
	_k(0.47, [-100, 16, -108], [90, 4, 12], {"torso": 40, "spine": 19, "twist": -11, "hips": -5, "squash": -0.09, "rootX": 16, "head": -18, "legF": 61, "kneeF": 44, "legB": -46, "kneeB": 0, "strAB": 0.16, "strLB": 0.08}),
	_k(0.60, [-78, 26, -86], [72, 26, 6], {"torso": 25, "spine": 9, "twist": -7, "hips": -2, "squash": -0.02, "rootX": 11, "head": -8, "legF": 52, "kneeF": 46, "legB": -37, "kneeB": 0}, "out_back"),
	_k(0.78, [-54, 26, -66], [44, 48, 4], {"torso": 12, "spine": 5, "twist": -3, "squash": -0.03, "rootX": 5, "head": -1, "legF": 40, "kneeF": 35, "legB": -28, "kneeB": 0}, "in_out_quad"),
	_k(1.0, SW0, SH0, {"torso": 4, "rootX": 1}, "settle"),
], {"lag": {"head": 0.025}})

## Struck: he has the shield there. It is driven back against him, his boots plough a foot of ground, he leans into it
## and sets it out in front again. From behind it goes to the floor and he holds himself up on it.
static var M_HURT_B: Array = Rig.clip(STANCE_K, [
	_k(0.0, [-66, 12, -96], [30, 104, 14], {"torso": -15, "spine": 14, "head": 8, "rootX": -11, "legF": 50, "kneeF": 22, "legB": -22, "kneeB": 34, "squash": -0.11, "headSq": 0.05, "twist": 5}),
	_k(0.24, [-72, 10, -104], [24, 114, 18], {"torso": -19, "spine": 16, "head": 11, "rootX": -14, "legF": 54, "kneeF": 24, "legB": -20, "kneeB": 44, "squash": -0.15, "headSq": 0.03, "twist": 6}),
	_k(0.52, [-44, 22, -66], [54, 36, 0], {"torso": 21, "spine": 9, "head": -7, "rootX": 3, "legF": 46, "kneeF": 46, "legB": -38, "kneeB": 2, "squash": -0.12, "twist": -4}, "in_quad"),
	_k(0.72, [-38, 24, -58], [38, 48, 2], {"torso": 12, "spine": 6, "head": -3, "rootX": 2, "legF": 34, "kneeF": 26, "legB": -30, "kneeB": 2, "squash": -0.03, "twist": -2}, "out_quad"),
	_k(1.0, SW0, SH0, {}, "in_out_sine"),
], {"lag": {"head": 0.04}})
static var M_HURT_F: Array = Rig.clip(STANCE_K, [
	_k(0.0, [-70, 34, -100], [54, 30, 16], {"torso": 20, "spine": -20, "head": -24, "rootX": 8, "legF": 40, "kneeF": 26, "legB": -36, "kneeB": 40, "squash": 0.05, "headSq": 0.08, "twist": 4}),
	_k(0.22, [-78, 36, -110], [50, 24, 12], {"torso": 26, "spine": -20, "head": -28, "rootX": 11, "legF": 48, "kneeF": 38, "legB": -40, "kneeB": 30, "squash": 0.0, "headSq": 0.05, "twist": 4}),
	_k(0.46, [-58, 24, -84], [26, 16, 6], {"torso": 36, "spine": 16, "head": -18, "rootX": 11, "legF": 52, "kneeF": 64, "legB": -35, "kneeB": 6, "squash": -0.18}, "in_quad"),
	_k(0.62, [-54, 24, -80], [28, 18, 6], {"torso": 33, "spine": 15, "head": -15, "rootX": 10, "legF": 51, "kneeF": 62, "legB": -35, "kneeB": 6, "squash": -0.15}, "out_quad"),
	_k(1.0, SW0, SH0, {}, "in_out_sine"),
], {"lag": {"head": 0.04}})

## The opening: heels together behind the shield, and he raps the flat of the sword on its rim, once, and once more
## and harder; then one heavy step into his stance.
const OP_RAP1 := 0.27
const OP_RAP2 := 0.52
const OP_STEP := 0.76
static var C_OPEN: Array = Rig.clip(STANCE_K, [
	_k(0.0, [70, 62, 168], [40, 58, 2], {"torso": -3, "spine": -4, "head": -5, "legF": 7, "kneeF": 0, "legB": -7, "kneeB": 0, "squash": 0.02}),
	_k(0.14, [82, 58, 170], [32, 62, 2], {"torso": -7, "spine": -6, "head": -2, "twist": -3, "legF": 8, "kneeF": 2, "legB": -7, "kneeB": 0, "squash": 0.05}, "out_quad"),
	_k(OP_RAP1, [62, 44, 98], [50, 48, 7], {"torso": 6, "spine": 5, "head": 5, "twist": 3, "legF": 10, "kneeF": 9, "legB": -9, "kneeB": 8, "squash": -0.07}, "in_cubic", 1),
	_k(0.33, [70, 56, 118], [38, 56, -2], {"torso": 2, "spine": 1, "head": 1, "twist": 1, "legF": 8, "kneeF": 3, "legB": -8, "kneeB": 2, "squash": 0.0}, "out_quad"),
	_k(0.43, [86, 58, 177], [30, 62, 0], {"torso": -11, "spine": -9, "head": 1, "twist": -5, "rootX": -2, "legF": 10, "kneeF": 2, "legB": -7, "kneeB": 0, "squash": 0.08}, "in_out_sine"),
	_k(OP_RAP2, [60, 40, 92], [56, 44, 10], {"torso": 11, "spine": 9, "head": 7, "twist": 5, "rootX": 1, "legF": 13, "kneeF": 16, "legB": -12, "kneeB": 14, "squash": -0.12}, "in_cubic", 1),
	_k(0.60, [66, 54, 112], [38, 56, -3], {"torso": 3, "spine": 1, "head": 0, "twist": 1, "legF": 11, "kneeF": 6, "legB": -10, "kneeB": 6, "squash": 0.02}, "out_quad"),
	_k(0.69, [-30, 70, -30], [46, 46, 2], {"torso": -8, "spine": -5, "head": 3, "rootX": -4, "legF": 52, "kneeF": 66, "legB": -8, "kneeB": 4, "squash": 0.05}, "in_out_sine"),
	_k(OP_STEP, [-28, 24, -52], [22, 62, 4], {"torso": 11, "spine": 7, "head": -2, "rootX": 3, "legF": 34, "kneeF": 32, "legB": -27, "kneeB": 6, "squash": -0.15}, "in_cubic"),
	_k(0.88, [-37, 24, -56], [29, 57, 4], {"torso": 1, "spine": 1, "head": 1, "legF": 21, "kneeF": 6, "legB": -21, "kneeB": 5, "squash": 0.02}, "out_quad"),
	_k(1.0, SW0, SH0, {}, "in_out_sine"),
], {"lag": {"head": 0.03}})

## 크게 베기: the shield goes up in front of the face, he sinks behind it while the sword winds back,
## and everything unwinds in one cut.
static var C_BIG: Array = Rig.clip(STANCE_K, [
	_k(0.0, [-30, 30, -50], [70, 50, 2], {"torso": 8, "spine": 4, "squash": -0.10, "head": 4, "legF": 44, "kneeF": 46, "legB": -36, "kneeB": 0}),
	_k(0.07, [-44, 30, -66], [112, 26, -6], {"torso": 0, "spine": 2, "twist": -3, "squash": 0.03, "rootX": 2, "rootY": -2, "head": 6, "legF": 34, "kneeF": 24, "legB": -31, "kneeB": 0}, "out_quad"),
	_k(0.15, [-60, 24, -84], [100, 30, 0], {"torso": 4, "spine": 4, "twist": 1, "squash": -0.15, "rootX": 1, "head": 6, "legF": 52, "kneeF": 63, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.40, [-98, 16, -122], [92, 34, 2], {"torso": -7, "spine": -8, "twist": 7, "hips": 3, "squash": -0.21, "rootX": -8, "head": 9, "legF": 54, "kneeF": 62, "legB": -34, "kneeB": 14}, "in_out_sine"),
	_k(0.445, [-104, 14, -128], [88, 38, 4], {"torso": -9, "spine": -10, "twist": 8, "hips": 3, "squash": -0.22, "rootX": -9, "head": 10, "legF": 54, "kneeF": 62, "legB": -34, "kneeB": 14}),
	_k(0.468, [-66, 14, -106], [40, 60, -10], {"torso": 16, "spine": 2, "twist": 5, "squash": -0.12, "rootX": 12, "head": -2, "legF": 70, "kneeF": 66, "legB": -34, "kneeB": 2}, "in_quad"),
	_k(0.50, [98, 2, 100], [-92, 12, -70], {"torso": 40, "spine": 20, "twist": 13, "hips": -6, "squash": -0.10, "rootX": 20, "head": -20, "legF": 64, "kneeF": 50, "legB": -46, "kneeB": 0, "strAF": 0.18, "strLB": 0.1}, "in_cubic", 1),
	_k(0.60, [108, 2, 112], [-96, 14, -74], {"torso": 42, "spine": 21, "twist": 13, "hips": -6, "squash": -0.11, "rootX": 20, "head": -20, "legF": 64, "kneeF": 50, "legB": -46, "kneeB": 0, "strAF": 0.12, "strLB": 0.1}, "linear", 1),
	_k(0.71, [128, 16, 150], [-58, 40, -34], {"torso": 24, "spine": 8, "twist": 8, "squash": 0.0, "rootX": 14, "head": -6, "legF": 48, "kneeF": 52, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.82, [60, 58, 84], [-6, 72, 0], {"torso": 14, "spine": 6, "twist": 4, "squash": -0.04, "rootX": 8, "legF": 42, "kneeF": 42, "legB": -34, "kneeB": 0}, "in_out_quad"),
	_k(0.91, [-20, 82, 10], [20, 66, 2], {"torso": 9, "spine": 4, "twist": 2, "squash": 0.0, "rootX": 4, "legF": 32, "kneeF": 24, "legB": -27, "kneeB": 2}, "in_quad"),
	_k(1.0, SW0, SH0, {"torso": 4, "rootX": 1}, "settle"),
], {"lag": {"head": 0.02}})

## ... awakened: the same cut, and out of its follow-through (the sword is up over the shoulder by then)
## a second one straight down.
static var C_BIG2: Array = Rig.clip(STANCE_K, [
	_k(0.0, [-30, 30, -50], [70, 50, 2], {"torso": 8, "spine": 4, "squash": -0.10, "head": 4, "legF": 44, "kneeF": 46, "legB": -36, "kneeB": 0}),
	_k(0.055, [-44, 30, -66], [112, 26, -6], {"torso": 0, "spine": 2, "twist": -3, "squash": 0.03, "rootX": 2, "rootY": -2, "head": 6, "legF": 34, "kneeF": 24, "legB": -31, "kneeB": 0}, "out_quad"),
	_k(0.12, [-60, 24, -84], [100, 30, 0], {"torso": 4, "spine": 4, "twist": 1, "squash": -0.15, "rootX": 1, "head": 6, "legF": 52, "kneeF": 63, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.355, [-104, 14, -128], [88, 38, 4], {"torso": -9, "spine": -10, "twist": 8, "hips": 3, "squash": -0.22, "rootX": -9, "head": 10, "legF": 54, "kneeF": 62, "legB": -34, "kneeB": 14}, "in_out_sine"),
	_k(0.38, [-60, 14, -100], [40, 60, -10], {"torso": 16, "spine": 2, "twist": 5, "squash": -0.12, "rootX": 12, "head": -2, "legF": 70, "kneeF": 66, "legB": -34, "kneeB": 2}, "in_quad"),
	_k(0.40, [98, 2, 100], [-92, 12, -70], {"torso": 40, "spine": 20, "twist": 13, "hips": -6, "squash": -0.10, "rootX": 20, "head": -20, "legF": 64, "kneeF": 50, "legB": -46, "kneeB": 0, "strAF": 0.18, "strLB": 0.1}, "in_cubic", 1),
	_k(0.46, [106, 2, 112], [-96, 14, -74], {"torso": 42, "spine": 21, "twist": 13, "hips": -6, "squash": -0.11, "rootX": 20, "head": -20, "legF": 64, "kneeF": 50, "legB": -46, "kneeB": 0, "strAF": 0.12, "strLB": 0.1}, "linear", 1),
	# he rides the sword up onto his toes, off the floor for a moment ...
	_k(0.58, [190, 34, 250], [20, 70, 0], {"torso": -20, "spine": -18, "twist": -8, "hips": 4, "squash": 0.14, "rootX": 2, "rootY": -20, "air": 1.0, "head": 12, "legF": 30, "kneeF": 58, "legB": -10, "kneeB": 66}, "out_quad"),
	_k(0.635, [204, 40, 270], [40, 60, 0], {"torso": -25, "spine": -21, "twist": -9, "hips": 4, "squash": 0.14, "rootX": 0, "rootY": -22, "air": 1.0, "head": 14, "legF": 32, "kneeF": 62, "legB": -8, "kneeB": 72}),
	# ... and comes down with it
	_k(0.68, [64, 4, 74], [-84, 16, -60], {"torso": 48, "spine": 24, "twist": 12, "hips": -6, "squash": -0.22, "rootX": 18, "head": -24, "legF": 58, "kneeF": 80, "legB": -49, "kneeB": 0, "strAF": 0.14}, "in_cubic", 1),
	_k(0.77, [60, 4, 68], [-86, 18, -62], {"torso": 48, "spine": 24, "twist": 12, "hips": -6, "squash": -0.20, "rootX": 18, "head": -24, "legF": 58, "kneeF": 80, "legB": -49, "kneeB": 0, "strAF": 0.1}, "linear", 1),
	_k(0.86, [36, 34, 62], [-30, 56, -12], {"torso": 28, "spine": 11, "twist": 7, "squash": -0.03, "rootX": 12, "head": -8, "legF": 48, "kneeF": 54, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.93, [-22, 80, 4], [6, 66, -2], {"torso": 14, "spine": 6, "twist": 4, "squash": 0.0, "rootX": 6, "head": -2, "legF": 38, "kneeF": 32, "legB": -32, "kneeB": 2}, "in_out_quad"),
	_k(1.0, SW0, SH0, {"torso": 6, "rootX": 2, "legF": 28, "kneeF": 16, "legB": -26, "kneeB": 4}, "out_quad"),
], {"lag": {"head": 0.02}})

## The win gesture: the shield goes on his back, the sword's point on the ground, both hands on it, chin up.
## The longer blade (awakened) is held higher: `f` = the fist on the grip, `b` = the hand on the pommel.
const W_SLUNG := 0.15            # the shield is on his back
const W_PLANT := 0.34            # the point is on the ground
static var C_WIN: Array = _win_keys([21, 28, 0], [7, 75, 0])
static var C_WIN_AW: Array = _win_keys([7, 75, 0], [9, 102, 0])


static func _win_keys(f: Array[float], b: Array[float]) -> Array:
	return Rig.clip(STANCE_K, [
		{"t": 0.0, "p": {}},
		_k(0.12, [6, 60, -14], [-62, 58, -8], {"torso": 5, "spine": 3, "twist": 4, "squash": -0.04, "head": 0, "legF": 18, "kneeF": 10, "legB": -18, "kneeB": 10}, "out_quad"),
		_k(0.25, [64, 72, 1], [58, 100, 0], {"torso": -7, "spine": -6, "twist": 0, "squash": 0.05, "rootX": -5, "head": -3, "legF": 15, "kneeF": 2, "legB": -15, "kneeB": 2}, "in_out_quad"),
		_k(W_PLANT, f, b, {"torso": 5, "spine": 4, "twist": 0, "squash": -0.07, "rootX": -5, "head": 4, "legF": 13, "kneeF": 13, "legB": -17, "kneeB": 12}, "in_quad"),
		_k(0.45, f, b, {"torso": -3, "spine": -5, "twist": 0, "squash": 0.02, "rootX": -6, "head": -15, "legF": 8, "kneeF": 0, "legB": -14, "kneeB": 0}, "out_back"),
		_k(0.80, f, b, {"torso": -2, "spine": -4, "twist": 0, "squash": 0.0, "rootX": -6, "head": -14, "legF": 8, "kneeF": 0, "legB": -14, "kneeB": 0}),
		_k(0.90, [-6, 50, -18], [-34, 66, -4], {"torso": 1, "spine": 0, "twist": 2, "squash": -0.02, "rootX": -3, "head": -4, "legF": 17, "kneeF": 6, "legB": -18, "kneeB": 6}, "in_out_quad"),
		{"t": 1.0, "p": {}, "e": "out_quad"},
	], {"lag": {"head": 0.03}})


## The awakening: down on one knee behind the shield, the sword stood in the ground; the helmet and the
## shield grow; up, and the sword at the sky.
static var C_CINE: Array = Rig.clip(STANCE_K, [
	_k(0.0, [100, 30, 40], [60, 50, 0], {"torso": -6, "spine": -6, "squash": 0.06, "head": 4, "legF": 30, "kneeF": 14, "legB": -28, "kneeB": 2}),
	_k(0.10, [140, 40, 10], [50, 60, 0], {"torso": -14, "spine": -10, "squash": 0.10, "rootY": -4, "head": 8, "legF": 24, "kneeF": 6, "legB": -22, "kneeB": 2}, "out_quad"),
	_k(CINE_T_PLANT, [58, 20, 2], [44, 62, 4], {"torso": 24, "spine": 14, "squash": -0.10, "rootX": 4, "head": 16, "legF": 62, "kneeF": 84, "legB": -38, "kneeB": 58}, "in_cubic"),
	_k(0.42, [60, 18, 2], [46, 60, 4], {"torso": 22, "spine": 14, "squash": -0.12, "rootX": 4, "head": 20, "legF": 62, "kneeF": 85, "legB": -38, "kneeB": 60}, "in_out_sine"),
	_k(CINE_T_GROW, [62, 16, 2], [60, 50, 2], {"torso": 8, "spine": 4, "squash": -0.02, "rootX": 3, "head": -6, "legF": 56, "kneeF": 72, "legB": -38, "kneeB": 44}, "out_back"),
	_k(0.60, [58, 22, 4], [50, 58, 4], {"torso": 14, "spine": 8, "squash": -0.10, "rootX": 3, "head": 4, "legF": 58, "kneeF": 76, "legB": -38, "kneeB": 50}, "in_out_quad"),
	_k(CINE_T_RAISE, [176, 4, 180], [30, 52, 6], {"torso": -12, "spine": -10, "twist": -5, "squash": 0.15, "rootY": -5, "head": -4, "legF": 27, "kneeF": 4, "legB": -27, "kneeB": 2, "strAF": 0.14}, "in_cubic", 1),
	_k(0.74, [178, 4, 182], [30, 52, 6], {"torso": -12, "spine": -10, "twist": -5, "squash": 0.12, "rootY": -4, "head": -4, "legF": 27, "kneeF": 4, "legB": -27, "kneeB": 2, "strAF": 0.1}),
	_k(0.86, [172, 8, 180], [30, 54, 6], {"torso": -6, "spine": -6, "twist": -3, "squash": 0.0, "head": 0, "legF": 27, "kneeF": 8, "legB": -25, "kneeB": 4}, "out_back"),
	_k(1.0, SW0, SH0, {}, "in_out_quad"),
])

## The colour of his hits (Player.job_accent).
var accent: Color = Pal.KNIGHT

var _acts: Array[Dictionary] = []
var _act_big: Dictionary = {}
var _act_big2: Dictionary = {}
var _look_awake: bool = false

# the shield
var _block_at: float = 0.0        # it is ready from this moment on
var _block_len: float = BLOCK_CD  # the wait that is running (for the fill)
var _was_ready: bool = true
var _pop: float = 0.0             # 1 → 0 after it stopped a hit or came back: the shield is drawn a size larger
var _ward_t: float = -9.0          # when a blow last broke on the raised shield
# the harder blow after it
var _bonus_until: float = -1.0
var _bonus_key: int = 0
# the plume: 0 = hanging .. 1 = blown back, on a loose spring behind the speed of his head
var _wind: float = 0.0
var _wind_v: float = 0.0
var _head_x: float = 0.0

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_block: bool = false
var _took: float = 1.0             # 0 .. 1 since the shield last stopped a blow (_take), 1 = over it
var _took_back: bool = false      # ... it came from behind him
var _leg_n: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"knight"
	own_face = true                   # behind his visor, or in the open helmet (draw_front)
	name = "기사"
	title = "튼튼한 앞줄"
	tags = "근접 / 방어 / 쉬움"
	tagline = "방패로 막고, 더 세게 되받아친다."
	glyph = "기"
	base_stats = {"max_hp": 130.0, "atk": 10.0, "aspd": 1.0, "move": 245.0, "def": 0.2, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "크게 베기"
	skill_icon = &"knight_cut"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 160.0
	engage_range = 100.0
	stance = STANCE_K
	run_style = RUN_K
	moves = {&"start": [M_START, 0.2], &"stop": [M_STOP, 0.46], &"turn": [M_TURN, 0.3], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.5, "accel": 0.75, "stop": 1.1}
	awake_gain = {"max_hp": 45.0, "atk": 0.26, "aspd": 0.10}
	awaken_name = "기사단장"
	awaken_title = "기사 각성"
	awaken_tagline = "방패가 더 자주 막고, 크게 베기가 두 번 나간다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"knight_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_CUT, "move": 0.7, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.6, "aim_back": 0.0, "strike_t": STRIKE[0], "lunge": {"from": 0.285, "to": STRIKE[0] - 0.01, "dist": 34.0, "stop": 38.0},
			"events": [{"t": STRIKE[0] - 0.05, "fn": _snd_cut}, {"t": STRIKE[0], "fn": _cut_hit}],
		},
		{
			"id": &"knight_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_RIP, "move": 0.7, "cancel": 0.64, "blend": 0.034,
			"aim_pose": 0.6, "aim_back": 0.0, "strike_t": STRIKE[1], "lunge": {"from": 0.26, "to": STRIKE[1], "dist": 24.0, "stop": 38.0},
			"events": [{"t": STRIKE[1] - 0.05, "fn": _snd_cut}, {"t": STRIKE[1], "fn": _rip_hit}],
		},
		{
			"id": &"knight_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_BASH, "move": 0.6, "cancel": 0.74, "blend": 0.034,
			"aim_pose": 0.3, "aim_back": 2.0, "strike_t": STRIKE[2], "lunge": {"from": 0.30, "to": STRIKE[2] - 0.01, "dist": 44.0, "stop": 38.0},
			"events": [{"t": STRIKE[2] - 0.06, "fn": _snd_bash}, {"t": STRIKE[2], "fn": _bash_hit}],
		},
	]
	_act_big = {
		"id": &"knight_big", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": C_BIG, "move": 0.0, "aim_range": 230.0, "aim_pose": 0.35, "aim_back": 0.0,
		"iframes": [0.0, SK_T], "armor": [0.0, 0.62], "cancel": 0.72, "blend": 0.034, "lunge": {"from": 0.45, "to": SK_T - 0.005, "dist": 46.0, "stop": 42.0},
		"on_start": _big_start,
		"events": [{"t": SK_T - 0.03, "fn": _snd_big}, {"t": SK_T, "fn": _big_hit}],
		"strikes": [SK_T],
	}
	_act_big2 = {
		"id": &"knight_big", "kind": &"skill", "dur": SK2_DUR, "aspd": false, "clip": C_BIG2, "move": 0.0, "aim_range": 250.0, "aim_pose": 0.35, "aim_back": 0.0,
		"iframes": [0.0, SK2_T1], "armor": [0.0, 0.78], "cancel": 0.84, "blend": 0.034, "lunge": {"from": 0.35, "to": SK2_T1, "dist": 46.0, "stop": 42.0},
		"on_start": _big_start,
		"events": [{"t": SK2_T1 - 0.025, "fn": _snd_big}, {"t": SK2_T1, "fn": _big_hit}, {"t": SK2_T2 - 0.03, "fn": _snd_big}, {"t": SK2_T2, "fn": _big_hit2}],
		"strikes": [SK2_T1, SK2_T2],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_block_at = 0.0
	_bonus_until = -1.0
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.keep(&"knight_shield", _wait_left, _set_wait)
	p.keep_vars(&"knight_bonus", self, [&"_bonus_key"], [&"_bonus_until"])


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_big2 if awakened else _act_big


func update(p: Player, dt: float) -> void:
	_tick_shield(p, dt)
	_took = minf(_took + dt / TOOK_LEN, 1.0)
	if _awake() and dt > 0.0:
		var x := p.position.x + p.j.p[Rig.J_HEAD].x * p.facing
		var ahead := clampf(maxf((x - _head_x) * float(p.facing), absf(p.vel.y) * 0.7 * dt) / dt / 260.0, -0.6, 1.25)
		_head_x = x
		_wind_v += ((ahead - _wind) * 110.0 - _wind_v * 13.0) * dt
		_wind = clampf(_wind + _wind_v * dt, -0.35, 1.3)


func win_clip() -> Dictionary:
	return win(&"knight_win", C_WIN_AW if _awake() else C_WIN, 0.75, [0.42, 0.80], {"events": [{"t": W_PLANT, "fn": _win_plant}]})


func _win_plant(_p: Player) -> void:
	Sfx.play(&"jump_land", 0.45, 0.9)


func open_clip() -> Dictionary:
	return open_move(&"knight_open", C_OPEN, 0.95, {"events": [{"t": OP_RAP1, "fn": _open_rap.bind(0.22, 1.5)}, {"t": OP_RAP2, "fn": _open_rap.bind(0.34, 1.3)}]})


func _open_rap(_p: Player, vol: float, pitch: float) -> void:
	Sfx.play(&"hit_blade", vol, pitch)
	_pop = maxf(_pop, vol)


## He shifts his weight now and then and settles the shield on his arm again.
func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var u := fposmod(time + 2.0, 4.1) / 0.72
	if u < 1.0:
		# he hitches it up with the whole shoulder and lets it drop: it lands, he gives a little
		var up := Rig.keyed(HITCH_U, HITCH_K, u)
		out[Rig.ARM_B] += 24.0 * up
		out[Rig.ELBOW_B] += 10.0 * up
		out[Rig.TORSO] -= 5.0 * up
		out[Rig.HEAD] += 4.0 * up
		out[Rig.ARM_F] -= 6.0 * up
		out[Rig.SQUASH] += 0.05 * up
	if _took < 1.0:
		_take(out)
		_shove(out)
	_level(out)


## A blow stopped by the shield goes INTO him: it drives the shield against his chest and flings the sword arm back, he is
## bent over it, and then he shoves it out again.
func _take(out: PackedFloat32Array) -> void:
	var k := Rig.keyed(TOOK_U, TOOK_K, _took)
	var w := -1.0 if _took_back else 1.0
	out[Rig.ARM_B] -= 30.0 * k
	out[Rig.ELBOW_B] += 38.0 * k
	out[Rig.ARM_F] -= 26.0 * k
	out[Rig.WEAPON_F] -= 14.0 * k
	out[Rig.TORSO] -= 13.0 * k * w
	out[Rig.SPINE] += 17.0 * k
	out[Rig.HEAD] += 6.0 * k * w
	out[Rig.SQUASH] -= 0.09 * k


## ... and a foot back, over the feet that hold.
func _shove(out: PackedFloat32Array) -> void:
	var k := Rig.keyed(TOOK_U, TOOK_K, _took)
	Rig.plant(out, out, (6.0 if _took_back else -9.0) * k, 7.0 * maxf(k, 0.0))


const TOOK_LEN := 0.4
static var TOOK_U := PackedFloat32Array([0.0, 0.12, 0.3, 0.55, 0.78, 1.0])
static var TOOK_K := PackedFloat32Array([0.9, 1.12, 0.86, -0.38, 0.1, 0.0])
static var HITCH_U := PackedFloat32Array([0.0, 0.16, 0.44, 0.62, 0.8, 1.0])
static var HITCH_K := PackedFloat32Array([0.0, -0.28, 1.0, -0.5, 0.14, 0.0])


func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * STEP_K
	Rig.run(out, stance, ph, run_style)
	_march(out, ph)
	var s1 := cos(ph + 0.2)                         # +1 = the front leg is forward: the sword arm is back
	var clank := cos(2.0 * (ph - 1.25))             # the plates and the shield come down a beat after the boot
	var sw := signf(s1) * pow(absf(s1), 0.7)
	out[Rig.ARM_F] = -34.0 - sw * 27.0
	out[Rig.ELBOW_F] = 12.0 - sw * 5.0
	out[Rig.WEAPON_F] = -72.0 - cos(ph - 0.25) * 9.0 - out[Rig.ARM_F] - out[Rig.ELBOW_F]
	out[Rig.ARM_B] = 33.0 - clank * 5.5
	out[Rig.ELBOW_B] = 58.0 - clank * 4.0
	if _took < 1.0:
		_take(out)
	_level(out)


## The shield hangs plumb whatever the arm does.
static func _level(out: PackedFloat32Array) -> void:
	out[Rig.WEAPON_B] = SH0[2] - out[Rig.ARM_B] - out[Rig.ELBOW_B]


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("칼 두 번, 방패 한 번", "옆으로 베고, 올려 베고, 방패로 쳐서 밀어낸다. 방패에 맞은 적은 기절한다.",
			[["첫째 베기", MULT[0], "b1"], ["둘째 베기", MULT[1], "b2"], ["방패 치기", MULT[2], "b3"]], [["닿는 거리", share(REACH[0])], ["방패의 기절", sec(BASH_STUN)]]),
		fact("특성", "방패 막기", "방패가 준비되면 다음 공격 하나를 저절로 막는다. 막으면 다음 공격이 세진다.",
			[["다시 막기까지", sec(BLOCK_CD), "t_block"], ["막은 뒤 첫 공격", "피해 +%s" % pct(BONUS), "t_bonus"], ["그 힘이 남는 시간", sec(BONUS_KEEP)], ["막는 순간 무적", sec(BLOCK_GRACE)]]),
		fact("스킬", skill_label, "방패를 들고 버티다가 앞과 옆을 크게 벤다. 방패를 든 동안에는 아무것도 맞지 않는다.",
			[["한 적에게", pct(SK_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["방패를 든 동안 무적", sec(SK_T * SK_DUR), "inv"], ["닿는 거리", share(SK_REACH)]]),
		fact("각성", awaken_name, "방패가 더 자주 막고, 막으면 둘레의 적을 친다. 크게 베기가 두 번 나간다.",
			gain_nums(awake_gain, awake_heal) + [["다시 막기까지", sec(BLOCK_CD_AWAKE), "t_block2"], ["막으면 둘레의 적에게", pct(SHOCK_MULT)], ["방패 치기의 충격", "+" + pct(WAVE_MULT)],
			["스킬, 한 적에게", pct(SK2_MULT) + " × 2", "a_skill"], ["무적", sec(SK2_T1 * SK2_DUR), "a_inv"]]),
		fact("강점", "", "덜 맞는다. 방패가 몇 초마다 공격 하나를 통째로 막고, 스킬로 큰 공격을 버틴다."),
		fact("약점", "", "발이 느리고 칼이 짧다. 멀리서 쏘는 적에게는 걸어가야 한다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 두 번 베고 방패로 쳐서 기절시킨다", "특성 · 방패 막기: %s마다 공격 한 번을 막는다" % sec(BLOCK_CD), "스킬 · 크게 베기: 방패를 들었다가 넓게 %s" % pct(SK_MULT)]


func awaken_lines() -> Array[String]:
	return ["방패 치기가 앞으로 길게 뻗어 나간다", "크게 베기를 두 번 이어서 벤다", "%s마다 막고, 막으면 주변 적을 친다" % sec(BLOCK_CD_AWAKE)]


# --- 방패 막기 --------------------------------------------------------------------------------------------------

func block_cd() -> float:
	if _leg_block:
		return LEG_BLOCK_CD
	return (BLOCK_CD_AWAKE if awakened else BLOCK_CD) - (TR_QUICK if has_trait(&"quick") else 0.0)


func block_ready() -> bool:
	return G.t >= _block_at


## Seconds until the shield stops a hit again: a run left and taken up again gets it back as it was.
func _wait_left() -> float:
	return maxf(_block_at - G.t, 0.0)


func _set_wait(left: float) -> void:
	_block_len = block_cd()
	_block_at = G.t + clampf(left, 0.0, _block_len)
	_was_ready = left <= 0.0


## 0 = just used .. 1 = ready.
func _fill() -> float:
	if block_ready():
		return 1.0
	return clampf(1.0 - (_block_at - G.t) / maxf(_block_len, 0.1), 0.0, 0.99)


## Behind the raised shield, until the cut comes down: nothing gets through (the action's "iframes").
func _behind(p: Player) -> bool:
	return p.acting() and p.act.get("id", &"") == &"knight_big" and p.act_frac() < (SK2_T1 if awakened else SK_T)


func warded(p: Player, h: Hit) -> void:
	if not _behind(p) or h.amount <= 0.0 or h.tag == Player.STING:
		return
	_pop = 1.0
	if G.t - _ward_t < 0.3:                    # (a crowd strikes at once: one picture says it for all of them)
		return
	_ward_t = G.t
	var d := h.dir if h.dir != Vector2.ZERO else (p.position - h.origin)
	_fx_ward(p, -d.normalized() if d.length_squared() > 0.01 else Vector2(float(p.facing), 0.0))


func _tick_shield(p: Player, dt: float) -> void:
	_pop = maxf(0.75 if _behind(p) else 0.0, _pop - dt / 0.2)
	var now := block_ready()
	if now and not _was_ready:
		_pop = 0.6
		_fx_shield_back(p)
	_was_ready = now
	if _bonus_until > 0.0 and G.t >= _bonus_until:
		_bonus_until = -1.0


func _on_pre_hurt(h: Hit) -> void:
	var p := G.player
	if h.amount <= 0.0 or p == null:
		return
	if block_ready():
		_block(p, h)


## The shield takes the whole hit.
func _block(p: Player, h: Hit) -> void:
	h.amount = 0.0
	h.blocked = true
	_block_len = block_cd()
	_block_at = G.t + _block_len
	_was_ready = false
	_pop = 1.0
	p.set_invuln(BLOCK_GRACE)
	var d := h.dir if h.dir != Vector2.ZERO else (p.position - h.origin)
	d = d.normalized() if d.length_squared() > 0.01 else Vector2(float(-p.facing), 0.0)
	_took = 0.0
	_took_back = d.x * float(p.facing) > 0.1
	if not _leg_block and not p.acting() and p.stun_t <= 0.0:
		# the world stops with this hit: the frame it stops on is already the one where he takes it
		_take(p.pose)
		if p.vel.length_squared() < 900.0:
			_shove(p.pose)
		_level(p.pose)
		Rig.solve(p.pose, p.j, 1.0, 0.0)
	if not p.is_armored():
		p.knockback(d, 12.0)
	_fx_block(p, -d)
	if _leg_block:
		return
	_bonus_until = G.t + BONUS_KEEP
	_bonus_key = 0
	if has_trait(&"refund"):
		p.cd_skill.refund(TR_REFUND)
	if has_trait(&"push"):
		_push(p)
	if awakened:
		p.world.defer(0.05, _shock.bind(p))


## 전용 방패로 밀치기.
func _push(p: Player) -> void:
	for e: Enemy in p.world.enemies_in_circle(p.position, TR_PUSH_R * p.area()):
		e.stun(TR_PUSH_STUN)
		if not (e.is_boss or e.armored()):
			e.knockback(e.position - p.position, TR_PUSH_KNOCK * (0.5 if e.big() else 1.0))
	_fx_push(p, TR_PUSH_R * p.area())


## Awakened: a stopped hit is answered on everyone around him.
func _shock(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var r := SHOCK_R * p.area()
	_fx_shock(p, r)
	p.world.strike_circle(p.position, r, Hit.make(&"proc", SHOCK_MULT, &"medium").with_tag(&"knight_shock").with_origin(p.position).with_knock(SHOCK_KNOCK).with_accent(Pal.KNIGHT))


## The first blow after a stopped hit is harder: the whole swing (or the whole cast), not only its first
## target.
func _on_pre_hit(h: Hit, _e: Enemy) -> void:
	if h.echo or not h.is_direct() or h.src == &"dash":      # (달리며 베기 comes by itself: it does not use the blow up)
		return
	var key := h.swing_id * 2 if h.src == &"basic" else h.cast_id * 2 + 1
	if _bonus_until > 0.0:
		_bonus_until = -1.0
		_bonus_key = key
	elif _bonus_key == 0 or _bonus_key != key:
		return
	var k := 1.0 + (TR_BONUS if has_trait(&"counter") else BONUS)
	h.mult *= k
	h.flat *= k
	Tally.more(h, Tally.OWN, 1.0 + BONUS)
	Tally.more(h, &"trait:knight:counter", k / (1.0 + BONUS))
	h.accent = Pal.KNIGHT


# --- basics ---------------------------------------------------------------------------------------------------

func _reach(step: int) -> float:
	return REACH[step] * (1.0 + (TR_LONG if step < 2 and has_trait(&"long") else 0.0)) * (1.12 if awakened and step < 2 else 1.0)


func _cut_hit(p: Player) -> void:
	_fx_cut(p, _reach(0) * p.area(), 1.0)
	p.melee(Hit.make(&"basic", MULT[0], &"blade").with_tag(&"knight_1").with_knock(34.0), _reach(0), HALF[0])


func _rip_hit(p: Player) -> void:
	_fx_cut(p, _reach(1) * p.area(), -1.0)
	p.melee(Hit.make(&"basic", MULT[1], &"blade").with_tag(&"knight_2").with_knock(22.0, 26.0), _reach(1), HALF[1])


func _bash_hit(p: Player) -> void:
	var up := has_trait(&"bash")
	var mult := MULT[2] * (1.0 + (TR_BASH if up else 0.0))
	var stun := BASH_STUN + (TR_BASH_STUN if up else 0.0)
	_fx_bash(p, _reach(2) * p.area())
	var h := Hit.make(&"basic", mult, &"heavy").with_tag(&"knight_3").with_knock(BASH_KNOCK).with_stun(stun)
	Tally.made(h, &"trait:knight:bash", mult / MULT[2])
	p.melee(h, _reach(2), HALF[2])
	if awakened:
		p.world.defer(0.06, _wave.bind(p, p.position, p.aim, h.swing_id))


## Awakened: the bash runs on in front of him.
func _wave(p: Player, from: Vector2, dir: Vector2, sid: int) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var a := from + dir * 40.0
	var b := from + dir * (WAVE_LEN * p.area())
	_fx_wave(a, b, dir)
	Sfx.play(&"thrust", 0.7, 0.7)
	var h := Hit.make(&"basic", WAVE_MULT * (1.0 + (TR_BASH if has_trait(&"bash") else 0.0)), &"medium").with_tag(&"knight_wave").with_knock(40.0).with_origin(from).with_dir(dir)
	Tally.made(h, &"trait:knight:bash", h.mult / WAVE_MULT)
	h.swing_id = sid
	h.melee = false
	p.world.strike_capsule(a, b, WAVE_HALF * p.area(), h)


# --- 크게 베기 -------------------------------------------------------------------------------------------------

func _big_start(p: Player) -> void:
	Sfx.play(&"shield_up", 0.9, 0.85)
	_pop = 0.8
	if has_trait(&"ready"):
		_block_at = G.t
	_fx_raise(p)


func _big_hit(p: Player) -> void:
	# (awakened: the first of the two leaves them standing where the second one comes down)
	if awakened:
		_big_strike(p, SK2_REACH, SK2_MULT, 1.0, 16.0)
	else:
		_big_strike(p, SK_REACH, SK_MULT, 1.0, 120.0)


func _big_hit2(p: Player) -> void:
	_big_strike(p, SK2_REACH, SK2_MULT, -1.0, 120.0)


func _big_strike(p: Player, reach: float, mult: float, way: float, knock: float) -> void:
	var r := reach * p.area()
	var alone := has_trait(&"single") and p.world.enemies_in_sector(p.position, r, p.aim, deg_to_rad(SK_HALF)).size() == 1
	if alone:
		mult *= 1.0 + TR_SINGLE
	_fx_big(p, r, way)
	var h := Hit.make(&"skill", mult, &"skill").with_tag(&"knight_big").with_knock(knock, minf(knock * 0.4, 30.0)).with_accent(Pal.KNIGHT)
	Tally.made(h, &"trait:knight:single", 1.0 + TR_SINGLE if alone else 1.0)
	p.melee(h, reach, SK_HALF)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	gain(p, awake_gain, awake_heal)
	p.cd_skill.reset()
	_block_at = G.t


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"knight_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_PLANT, "fn": _cine_plant}, {"t": CINE_T_GROW - 0.02, "fn": _cine_grow},
			{"t": CINE_T_RAISE, "fn": _cine_raise}, {"t": CINE_T_RAISE + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_plant(p: Player) -> void:
	Sfx.play(&"thrust", 0.9, 0.7)
	Sfx.play(&"hit_heavy", 0.7)
	G.haptic(2)
	_fx_cine_plant(p)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_wind_v = -9.0
	_pop = 1.0
	Sfx.play(&"shield_up", 1.0, 0.8)
	_fx_cine_grow(p)


func _cine_raise(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_raise(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"knight_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.KNIGHT)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 기사단장", Pal.KNIGHT, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"quick", "name": "빠른 방패", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "방패가 %s 빨리 다시 막는다" % sec(TR_QUICK),
			"detail": "막은 뒤 다시 막기까지 %s가 %s가 된다. 각성 뒤에는 %s가 %s가 된다." % [sec(BLOCK_CD), sec(BLOCK_CD - TR_QUICK), sec(BLOCK_CD_AWAKE), sec(BLOCK_CD_AWAKE - TR_QUICK)],
		},
		{
			"id": &"counter", "name": "더 센 반격", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "막은 뒤 첫 공격 피해 +%s가 +%s로" % [pct(BONUS), pct(TR_BONUS)],
			"detail": "유산 스킬에도 붙는다. 그 한 번에 맞은 적 모두에게 붙고, 각성한 크게 베기는 두 번 다 붙는다. 빗나간 공격은 세지 않는다.",
		},
		{
			"id": &"push", "name": "방패로 밀치기", "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "막으면 주변 적이 밀려나고 %s 기절한다" % sec(TR_PUSH_STUN),
			"detail": "화면 폭의 1/5 안에 있는 적이 모두 화면 폭의 1/10쯤 밀려난다. 정예는 %s를 다 기절한다." % sec(TR_PUSH_STUN),
		},
		{
			"id": &"bash", "name": "무거운 방패", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "방패 치기 피해 +%s, 기절 +%s" % [pct(TR_BASH), sec(TR_BASH_STUN)],
			"detail": "세 번째 평타다. 공격력 %s 피해가 %s로, 기절이 %s에서 %s로 는다. 각성 뒤 앞으로 뻗는 충격의 피해도 %s 는다." % [pct(MULT[2]), pct(MULT[2] * (1.0 + TR_BASH)), sec(BASH_STUN), sec(BASH_STUN + TR_BASH_STUN), pct(TR_BASH)],
		},
		{
			"id": &"long", "name": "긴 칼", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "칼로 벨 때 %s 더 멀리 닿는다" % pct(TR_LONG),
			"detail": "%s쯤이던 거리가 %s쯤이 된다." % [wide(REACH[0]), wide(REACH[0] * (1.0 + TR_LONG))],
		},
		{
			"id": &"ready", "name": "방패 고쳐 들기", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "크게 베기를 쓰면 방패가 바로 준비된다",
			"detail": "방패가 아직 준비되지 않았어도, 크게 베기를 쓰고 나면 다음 공격 하나를 막는다.",
		},
		{
			"id": &"refund", "name": "막고 바로 베기", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "공격을 막을 때마다 스킬 쿨타임 -%s" % sec(TR_REFUND),
			"detail": "크게 베기의 쿨타임이 준다. 웅덩이의 작은 피해를 막아도 똑같이 %s다." % sec(TR_REFUND),
		},
		{
			"id": &"single", "name": "한 명만 베기", "group": "공", "build": "강적", "rarity": Rarity.RARE,
			"desc": "크게 베기가 한 명만 맞히면 피해 +%s" % pct(TR_SINGLE),
			"detail": "공격력 %s 피해가 %s가 된다. 각성 뒤에는 벨 때마다 따로 따져 %s가 %s가 된다." % [pct(SK_MULT), pct(SK_MULT * (1.0 + TR_SINGLE)), pct(SK2_MULT), pct(SK2_MULT * (1.0 + TR_SINGLE))],
		},
	]


func on_trait(_p: Player, trait_id: StringName) -> void:
	# every one of them is read with has_trait() where its rule applies; the shorter wait also counts for
	# the one that is running
	if trait_id == &"quick" and not block_ready():
		_block_at -= TR_QUICK
		_block_len -= TR_QUICK


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"block", "kind": "trait", "name": "방패 막기", "desc": "%s마다 공격 한 번을 막는다" % sec(LEG_BLOCK_CD),
			"detail": "막은 뒤 %s 동안 무적이다. %s는 막은 순간부터 센다." % [sec(BLOCK_GRACE), sec(LEG_BLOCK_CD)],
			"apply": func(p: Player) -> void: _legacy(p, &"block"),
		},
		{
			"id": &"bash", "kind": "basic", "name": "방패 치기", "desc": "평타 %s번마다 방패로 친다. %s, 기절" % [str(LEG_BASH_EVERY), pct(LEG_BASH_MULT)],
			"detail": "빗나간 평타도 센다. 앞쪽 화면 폭의 1/7쯤 안의 적이 모두 맞아 %s 기절하고 조금 밀려난다." % sec(LEG_BASH_STUN),
			"apply": func(p: Player) -> void: _legacy(p, &"bash"),
		},
		{
			"id": &"cut", "kind": "skill", "name": "크게 베기", "desc": "앞을 넓게 벤다. %s, 쿨타임 %s" % [pct(LEG_CUT_MULT), sec(LEG_CUT_CD)],
			"detail": "앞과 옆으로 화면 폭의 1/4 안에 있는 적을 모두 베고 밀어낸다.",
			"apply": func(p: Player) -> void: _legacy(p, &"cut"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the state of the
## shield. The sub-job instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"knight_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"knight_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	match which:
		&"block":
			_leg_block = true
			_block_at = 0.0
			p.off_owner(&"legacy_knight_block")
			p.on(&"pre_hurt", _leg_pre_hurt, &"legacy_knight_block")
			p.on(&"update", _leg_update, &"legacy_knight_block")
			p.keep(&"knight_shield", _wait_left, _set_wait)
		&"bash":
			_leg_n = 0
			p.off_owner(&"legacy_knight_bash")
			p.on(&"basic_swing", _leg_swing, &"legacy_knight_bash")
			p.keep_vars(&"knight_bash", self, [&"_leg_n"])
		&"cut":
			p.set_sub_skill("크게 베기", LEG_CUT_CD, _leg_cut_cast, &"sub_cut")


func _leg_pre_hurt(h: Hit) -> void:
	if h.amount > 0.0 and block_ready() and G.player != null:
		_block(G.player, h)


func _leg_update(dt: float) -> void:
	if G.player != null:
		_tick_shield(G.player, dt)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_BASH_EVERY:
		return
	_leg_n = 0
	var p := G.player
	if p != null and not p.dead:
		p.world.defer(0.1, _leg_bash.bind(p))


func _leg_bash(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	Sfx.play(&"swing_heavy", 0.7, 1.1)
	_fx_leg_bash(p)
	var h := Hit.make(&"proc", LEG_BASH_MULT, &"medium").with_tag(&"knight_leg_bash").with_origin(p.position).with_knock(50.0).with_stun(LEG_BASH_STUN).with_accent(Pal.KNIGHT)
	h.dir = p.aim
	p.world.strike_sector(p.position, LEG_BASH_R * p.area(), p.aim, deg_to_rad(LEG_BASH_HALF), h)


func _leg_cut_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, 220.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"torso": 4, "squash": -0.10, "legF": 44, "kneeF": 46, "legB": -36, "kneeB": 0, "armF": -40, "elbowF": 24}},
			{"t": 0.32, "p": {"torso": -12, "spine": -10, "twist": 7, "squash": -0.18, "rootX": -8, "head": 8, "legF": 52, "kneeF": 58, "legB": -34, "kneeB": 12, "armF": -104, "elbowF": 14}, "e": "out_quad"},
			{"t": 0.37, "p": {"torso": -14, "spine": -11, "twist": 8, "squash": -0.19, "rootX": -9, "head": 9, "legF": 52, "kneeF": 58, "legB": -34, "kneeB": 12, "armF": -108, "elbowF": 14}},
			{"t": LEG_CUT_T, "p": {"torso": 38, "spine": 19, "twist": 12, "squash": -0.09, "rootX": 16, "head": -18, "legF": 52, "kneeF": 60, "legB": -45, "kneeB": 0, "armF": 98, "elbowF": 2, "strAF": 0.16}, "e": "in_cubic", "smear": 1},
			{"t": 0.54, "hold": true, "p": {"torso": 40}},
			{"t": 0.70, "p": {"torso": 20, "spine": 8, "twist": 6, "rootX": 9, "head": -5, "legF": 44, "kneeF": 46, "legB": -38, "kneeB": 0, "armF": 118, "elbowF": 20}, "e": "out_back"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"knight_sub_cut", "kind": &"sub", "dur": LEG_CUT_DUR, "aspd": false, "clip": _leg_clip, "move": 0.3, "legs": false,
		"aim_range": 220.0, "aim_pose": 0.3, "cancel": 0.72, "lunge": {"from": 0.36, "to": LEG_CUT_T, "dist": 40.0, "stop": 42.0},
		"events": [{"t": LEG_CUT_T - 0.04, "fn": _snd_big}, {"t": LEG_CUT_T, "fn": _leg_cut_hit}],
		"strikes": [LEG_CUT_T],
	}


func _leg_cut_hit(p: Player) -> void:
	_fx_big(p, SK_REACH * p.area(), 1.0)
	p.melee(Hit.make(&"sub", LEG_CUT_MULT, &"skill").with_tag(&"knight_sub_cut").with_knock(120.0, 30.0).with_accent(Pal.KNIGHT), SK_REACH, SK_HALF)


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_cut(p: Player) -> void:
	Sfx.play(&"slash", 0.8, 0.86 + 0.08 * float(p.combo_step % 2))


func _snd_bash(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.85, 1.0)


func _snd_big(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 1.0, 0.78)
	Sfx.play(&"slash", 0.7, 0.7)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## In the win gesture the shield hangs on his back: 0 = on the arm .. 1 = there.
func _slung(ci: CanvasItem) -> float:
	var f := win_frac(ci)
	return smoothstep(0.03, W_SLUNG, f) * (1.0 - smoothstep(0.86, 0.98, f)) if f > 0.0 else 0.0


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	var back := _slung(ci)
	if back > 0.5:
		var hero := _is_hero(ci, j)
		_draw_shield(ci, j, _fill() if hero else 1.0, _pop if hero else 0.0, _awake(), back)


## The sword passes behind the shield; the helmet lies over both.
func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	var awake := _awake()
	var back := _slung(ci)
	Look.sword(ci, j, awake, hero and _bonus_until > G.t)
	if back <= 0.5:
		_draw_shield(ci, j, _fill() if hero else 1.0, _pop if hero else 0.0, awake, back)
	# a face the player has put on him: the visor is up, and his head lies over the sword like the closed helmet does
	var open := SkinLook.now != null and SkinLook.now.face != &""
	if open:
		SkinFaces.again(ci, j)
	Look.helmet(ci, j, awake, _wind + 0.07 * sin(G.t * 15.0) * absf(_wind) if hero else 0.0, open)


## On his forearm. The further the forearm turns toward the viewer's line, the more of its face shows:
## held out ahead it is narrow, in front of the chest it is square on.
func _draw_shield(ci: CanvasItem, j: Rig.Joints, fill: float, pop: float, awake: bool, back: float = 0.0) -> void:
	var el := j.p[Rig.J_EL_B]
	var h := j.p[Rig.J_HA_B]
	var c := el.lerp(h, 0.72)
	var out := clampf((c.x - j.p[Rig.J_SH].x) / 34.0, 0.0, 1.0)
	var ks := j.s * (1.16 if awake else 1.0) * (1.0 + 0.34 * pop * pop)
	var at := c + Vector2(3.0, 0.0) * j.s
	var down := j.weapon_dir(false)
	var wide := lerpf(1.0, 0.8, out)
	if back > 0.0:
		var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
		at = at.lerp(j.p[Rig.J_SH].lerp(j.p[Rig.J_HIP], 0.4) + Vector2(ax.y, -ax.x) * -10.0 * j.s, back)
		down = down.lerp(ax, back).normalized()
		wide = lerpf(wide, 0.62, back)
	Look.shield(ci, at, down, wide, ks, fill, awake)


## On another main job: a small shield on the back.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var fill := 1.0
	var pop := 0.0
	if _is_hero(ci, j):
		var host: Object = G.player.vars.get(&"knight_legacy", null)
		if host != null and is_instance_valid(host) and bool(host.get(&"_leg_block")):
			fill = float(host.call(&"_fill"))
			pop = float(host.get(&"_pop"))
	var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
	var c := j.p[Rig.J_SH].lerp(j.p[Rig.J_HIP], 0.42) + Vector2(ax.y, -ax.x) * -9.0 * j.s
	Look.shield(ci, c, ax, 0.62, 0.74 * j.s * (1.0 + 0.4 * pop), fill, false, 2.4 * j.s)


# --- effects (every G.fx call lives here; the drawings are his own book, tools/fx/jobs/knight.py) -------------------

static var A_CUT := Brush.art(&"knight", &"cut")
static var A_BIG := Brush.art(&"knight", &"big")
static var A_WAVE := Brush.art(&"knight", &"wave")
static var A_BLOCK := Brush.art(&"knight", &"block")
static var A_SHOCK := Brush.art(&"knight", &"shock")
static var A_STAMP := Brush.art(&"knight", &"stop")
static var A_READY := Brush.art(&"knight", &"ready")
static var A_RAISED := Brush.art(&"knight", &"raised")

## A swing along his own page. `slash` lies over the bodies; thrown up the screen that would be over his face, so there the
## same stroke goes under them.
static func _swing(p: Player, c: Vector2, ang: float, r: float, deg: float, thick: float, life: float, sweep: float, sq: float, art: Brush.Art) -> void:
	if p.aim.y > -0.3:
		G.fx.slash(c, ang, r, deg, {"col": Pal.KNIGHT, "thick": thick, "life": life, "sweep": sweep, "squash": sq, "follow": p, "art": art})
		return
	var half := deg_to_rad(deg) * 0.5 * sweep
	G.fx.play_arc(art, c, r - thick * 0.44, ang - half, ang + half, thick * 1.22, life, {"col": Pal.KNIGHT, "squash": sq, "follow": p, "under": true, "hand": 0})


## A foot set down like a post: what it knocks out of the floor, always lying flat, whichever way he strikes.
static func _stamp(p: Player, at: Vector2, r: float) -> void:
	var f := float(p.facing) if p != null else 1.0
	G.fx.play(A_STAMP, at, Vector2(f, 0.0), r, 0.18, {"col": Pal.KNIGHT, "under": true, "flip": f < 0.0})


## The two cuts: one broad pull of a flat brush each, the first thrown down across the front, the second up.
func _fx_cut(p: Player, reach: float, way: float) -> void:
	var c := p.position + Vector2(0.0, -40.0)
	var hot := _bonus_until > G.t or awakened
	_swing(p, c, p.aim.angle() + (0.12 if way > 0.0 else -0.2) * float(p.facing), reach, 136.0, 32.0 if hot else 26.0, 0.16, float(p.facing) * way, 0.86, A_CUT)
	if way < 0.0:
		_stamp(p, p.position + p.aim * 24.0, 24.0)


## The bash: the air in front of the shield goes with it, a short way.
func _fx_bash(p: Player, r: float) -> void:
	_pop = maxf(_pop, 0.5)
	var at := p.to_world(p.j.p[Rig.J_HA_B])
	G.fx.play_line(A_WAVE, at - p.aim * r * 0.55, at + p.aim * r * 0.62, r * 0.78, 0.15, {"col": Pal.KNIGHT, "under": true, "from": 1})
	_stamp(p, p.position - p.aim * 14.0, 27.0)


## Awakened: it runs on along the ground, a wall of it as wide as it strikes.
func _fx_wave(a: Vector2, b: Vector2, dir: Vector2) -> void:
	var up := Vector2(0.0, -30.0)
	var l := a.distance_to(b)
	G.fx.play_line(A_WAVE, a + up - dir * 26.0, b + up + dir * 14.0, clampf(l * 0.95, 96.0, 170.0), 0.24, {"col": Pal.KNIGHT, "under": true})
	_stamp(G.player, b, 34.0)


## The shield goes up: it rings once, and dust where he plants his feet.
func _fx_raise(p: Player) -> void:
	_stamp(p, p.position, 30.0)
	_fx_ring_out(p, 34.0)


func _fx_ring_out(p: Player, r: float) -> void:
	var at := p.to_world(p.j.p[Rig.J_HA_B]) + Vector2(4.0 * float(p.facing), -6.0)
	G.fx.play(A_READY, at, Vector2(float(p.facing), 0.0), r, 0.17, {"col": Pal.KNIGHT, "follow": p, "flip": p.facing < 0})


## The big one. `way` +1 = round across the front, -1 = the second one, back the other way.
func _fx_big(p: Player, r: float, way: float) -> void:
	var fx := G.fx
	var c := p.position + Vector2(0.0, -26.0)
	fx.slash(c, p.aim.angle(), r * 1.04, 200.0, {"col": Pal.KNIGHT, "thick": 58.0, "life": 0.23, "sweep": float(p.facing) * way, "follow": p, "art": A_BIG})
	_stamp(p, p.position + p.aim * 20.0, 40.0)
	fx.kick(p.aim, 7.0)
	fx.shake(0.3)


## A stopped hit. `to` points at whoever struck: the blow runs apart along the shield and curls back at him.
func _fx_block(p: Player, to: Vector2) -> void:
	var fx := G.fx
	var c := p.chest() + Vector2(to.x * 24.0, to.y * 20.0)
	fx.play(A_BLOCK, c, to, 66.0, 0.24, {"col": Pal.KNIGHT})
	fx.text(p.position + Vector2(0.0, -p.body_h - 40.0), "막음", Pal.KNIGHT, 26, 0.6)
	fx.kick(-to, 6.0)
	G.world.add_hitstop(0.07)
	Sfx.play(&"shield_break", 0.6, 1.25)
	Sfx.play(&"hit_knight", 0.9, 0.85)
	G.haptic(1)


## ... and one that breaks on the shield he holds up for the big cut: the same blow, without the stop of the world.
func _fx_ward(p: Player, to: Vector2) -> void:
	G.fx.play(A_BLOCK, p.chest() + Vector2(to.x * 24.0, to.y * 20.0), to, 48.0, 0.2, {"col": Pal.KNIGHT})
	Sfx.play(&"hit_knight", 0.8, 0.95)
	Sfx.play(&"shield_break", 0.4, 1.4)


## Ready again: the shield is a size larger for a moment (_pop) and it rings.
func _fx_shield_back(p: Player) -> void:
	Sfx.play(&"shield_up", 0.45, 1.3)
	if not _leg_block:
		_fx_ring_out(p, 40.0)


func _fx_push(p: Player, r: float) -> void:
	G.fx.play(A_SHOCK, p.position + Vector2(0.0, -8.0), Vector2(float(p.facing), 0.0), r * 0.84, 0.2, {"col": Pal.KNIGHT, "under": true, "squash": 0.8, "hand": 0})


func _fx_shock(p: Player, r: float) -> void:
	G.fx.play(A_SHOCK, p.position + Vector2(0.0, -8.0), Vector2(float(p.facing), 0.0), r * 0.92, 0.24, {"col": Pal.KNIGHT, "under": true, "squash": 0.8, "hand": 0})


## Handed down: a big shield swings out in front of him and strikes, the air going with it.
func _fx_leg_bash(p: Player) -> void:
	var d := p.aim
	var c := p.position + Vector2(0.0, -36.0)
	var far := LEG_BASH_R * 0.62 * p.area()
	G.fx.play_line(A_WAVE, c - d * 14.0, c + d * (far + 34.0), 84.0, 0.2, {"col": Pal.KNIGHT, "under": true})
	G.fx.custom(_draw_leg_shield.bind(c + d * 20.0, c + d * far), 0.2)
	_stamp(p, p.position + d * far, 26.0)


static func _draw_leg_shield(ci: CanvasItem, t: float, a: Vector2, b: Vector2) -> void:
	var k := 1.0 - pow(1.0 - minf(1.0, t / 0.35), 2.0)
	Look.shield(ci, a.lerp(b, k), Vector2.DOWN, 0.8, 1.7 if t < 0.8 else 1.3, 1.0, false, 3.4)


func _fx_cine_begin(_p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25


func _fx_cine_plant(p: Player) -> void:
	var at := p.position + Vector2(p.facing * 30.0, 0.0)
	G.fx.play(A_SHOCK, at, Vector2(float(p.facing), 0.0), 104.0, 0.26, {"col": Pal.KNIGHT, "ground": true, "squash": 0.5, "hand": 0})
	G.fx.shake(0.4)


func _fx_cine_grow(p: Player) -> void:
	_fx_ring_out(p, 62.0)


func _fx_cine_raise(p: Player) -> void:
	var top := p.to_world(p.j.p[Rig.J_HA_F]) + Vector2(0.0, -Look.BLADE_AWAKE)
	G.fx.base_zoom = 1.0
	G.fx.play_line(A_RAISED, Vector2(top.x, p.position.y - 30.0), Vector2(top.x, p.position.y - 470.0), 190.0, 0.42, {"col": Pal.KNIGHT, "under": true})
	G.fx.play(A_SHOCK, p.position, Vector2(float(p.facing), 0.0), 300.0, 0.34, {"col": Pal.KNIGHT, "ground": true, "squash": 0.62, "hand": 0})
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
