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
const MULT: Array[float] = [0.9, 0.9, 1.3]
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
const SK_MULT := 3.6
const SK_GUARD := 0.5             # part of a hit the raised shield takes away until the cut lands
const SK2_DUR := 1.24
const SK2_T1 := 0.40
const SK2_T2 := 0.68
const SK2_REACH := 175.0
const SK2_MULT := 2.4

const CINE_DUR := 1.6
const CINE_T_PLANT := 0.16
const CINE_T_GROW := 0.46
const CINE_T_RAISE := 0.68

# --- job-only augments ---
const TR_QUICK := 1.5
const TR_BONUS := 0.9
const TR_PUSH_R := 120.0
const TR_PUSH_STUN := 1.0
const TR_PUSH_KNOCK := 60.0
const TR_BASH := 0.4
const TR_BASH_STUN := 0.5
const TR_LONG := 0.2
const TR_REFUND := 2.0
const TR_SINGLE := 0.5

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
static var RUN_K: Dictionary = Rig.run_style({"lean": 14.0, "arm_swing": 14.0, "elbow": 40.0, "knee": 66.0, "bob": 3.6, "sink": 3.0,
	"sq": 0.03, "cycle_px": TAU / Player.RUN_PHASE_PER_PX})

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

## The colour of his reach ring and hits (Player.job_accent).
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
# the harder blow after it
var _bonus_until: float = -1.0
var _bonus_key: int = 0
# the plume: 0 = hanging .. 1 = blown back, on a loose spring behind the speed of his head
var _wind: float = 0.0
var _wind_v: float = 0.0
var _head_x: float = 0.0

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_block: bool = false
var _leg_n: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"knight"
	name = "기사"
	title = "튼튼한 앞줄"
	tags = "근접 / 방어 / 쉬움"
	tagline = "방패로 막고, 더 세게 되받아친다."
	glyph = "기"
	base_stats = {"max_hp": 120.0, "atk": 10.0, "aspd": 1.0, "move": 245.0, "def": 0.2, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "크게 베기"
	skill_icon = &"knight_cut"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 160.0
	engage_range = 100.0
	stance = STANCE_K
	run_style = RUN_K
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
		"armor": [0.0, 0.62], "cancel": 0.72, "blend": 0.034, "lunge": {"from": 0.45, "to": SK_T - 0.005, "dist": 46.0, "stop": 42.0},
		"on_start": _big_start,
		"events": [{"t": SK_T - 0.03, "fn": _snd_big}, {"t": SK_T, "fn": _big_hit}],
	}
	_act_big2 = {
		"id": &"knight_big", "kind": &"skill", "dur": SK2_DUR, "aspd": false, "clip": C_BIG2, "move": 0.0, "aim_range": 250.0, "aim_pose": 0.35, "aim_back": 0.0,
		"armor": [0.0, 0.78], "cancel": 0.84, "blend": 0.034, "lunge": {"from": 0.35, "to": SK2_T1, "dist": 46.0, "stop": 42.0},
		"on_start": _big_start,
		"events": [{"t": SK2_T1 - 0.025, "fn": _snd_big}, {"t": SK2_T1, "fn": _big_hit}, {"t": SK2_T2 - 0.03, "fn": _snd_big}, {"t": SK2_T2, "fn": _big_hit2}],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_block_at = 0.0
	_bonus_until = -1.0
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.keep(&"knight_shield", _wait_left, _set_wait)


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_big2 if awakened else _act_big


func update(p: Player, dt: float) -> void:
	_tick_shield(p, dt)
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


## He shifts his weight now and then and settles the shield on his arm again.
func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var u := fposmod(time + 2.0, 4.1) / 0.7
	if u < 1.0:
		var up := sin(u * PI) * (1.0 - 0.35 * u)
		out[Rig.ARM_B] += 16.0 * up
		out[Rig.TORSO] -= 3.0 * up
		out[Rig.SQUASH] += 0.02 * sin(u * TAU)
	_level(out)


func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase, run_style)
	# the shield stays in front of him, the sword is carried low behind: they only ride the steps
	var s1 := sin(phase)
	var s2 := sin(phase * 2.0)
	out[Rig.ARM_F] = -46.0 + s1 * 9.0
	out[Rig.ELBOW_F] = 26.0
	out[Rig.WEAPON_F] = -48.0 + s2 * 4.0
	out[Rig.ARM_B] = 30.0 - s1 * 7.0 + s2 * 3.0
	out[Rig.ELBOW_B] = 60.0 + s2 * 4.0
	_level(out)


## The shield hangs plumb whatever the arm does.
static func _level(out: PackedFloat32Array) -> void:
	out[Rig.WEAPON_B] = SH0[2] - out[Rig.ARM_B] - out[Rig.ELBOW_B]


func card_lines() -> Array[String]:
	return ["평타: 두 번 베고 방패로 쳐서 기절시킨다", "특성 방패 막기: 6초마다 공격 한 번을 막는다", "스킬 크게 베기: 방패를 들었다가 넓게 360%"]


func awaken_lines() -> Array[String]:
	return ["방패 치기가 앞으로 길게 뻗어 나간다", "크게 베기를 두 번 이어서 벤다", "4.5초마다 막고, 막으면 주변 적을 친다"]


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


func _tick_shield(p: Player, dt: float) -> void:
	_pop = maxf(0.0, _pop - dt / 0.2)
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
	elif p.acting() and p.act.get("id", &"") == &"knight_big" and p.act_frac() < (SK2_T1 if awakened else SK_T):
		h.amount *= 1.0 - SK_GUARD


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
		if e.is_boss:
			continue
		e.stun(TR_PUSH_STUN)
		if not e.armored():
			e.knockback(e.position - p.position, TR_PUSH_KNOCK * (0.5 if e.is_elite else 1.0))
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
	if h.echo or not h.is_direct():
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
	if has_trait(&"single") and p.world.enemies_in_sector(p.position, r, p.aim, deg_to_rad(SK_HALF)).size() == 1:
		mult *= 1.0 + TR_SINGLE
	_fx_big(p, r, way)
	p.melee(Hit.make(&"skill", mult, &"skill").with_tag(&"knight_big").with_knock(knock, minf(knock * 0.4, 30.0)).with_accent(Pal.KNIGHT), reach, SK_HALF)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	var s := p.stats
	s.add_base(&"max_hp", 35.0)
	s.add_base(&"atk", float(s.base[&"atk"]) * 0.20)
	s.add_base(&"aspd", 0.10)
	p.refresh_stats()
	p.heal(p.max_hp * 0.4, false)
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
			"desc": "방패가 1.5초 빨리 다시 막는다",
			"detail": "막은 뒤 다시 막기까지 6초가 4.5초가 된다. 각성 뒤에는 4.5초가 3초가 된다.",
		},
		{
			"id": &"counter", "name": "더 센 반격", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "막은 뒤 첫 공격 피해 +50%가 +90%로",
			"detail": "공격을 막고 4초 안에 맞힌 첫 평타나 스킬의 피해가 90% 늘어난다.",
		},
		{
			"id": &"push", "name": "방패로 밀치기", "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "막으면 주변 적이 밀려나고 1초 기절한다",
			"detail": "방패로 막는 순간 가까이 있던 적이 모두 밀려나고 1초 동안 기절한다.",
		},
		{
			"id": &"bash", "name": "무거운 방패", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "방패 치기 피해 +40%, 기절 +0.5초",
			"detail": "평타 세 번째 방패 치기의 피해가 40% 늘고, 기절이 0.5초에서 1초가 된다.",
		},
		{
			"id": &"long", "name": "긴 칼", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "칼로 벨 때 20% 더 멀리 닿는다",
			"detail": "평타 첫 번째와 두 번째 베기가 닿는 거리가 20% 늘어난다.",
		},
		{
			"id": &"ready", "name": "방패 고쳐 들기", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "크게 베기를 쓰면 방패가 바로 준비된다",
			"detail": "크게 베기를 쓰는 순간 방패가 다시 준비되어 다음 공격 한 번을 막는다.",
		},
		{
			"id": &"refund", "name": "막고 바로 베기", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "공격을 막을 때마다 스킬 쿨 -2초",
			"detail": "방패로 공격을 막을 때마다 크게 베기의 남은 쿨타임이 2초 줄어든다.",
		},
		{
			"id": &"single", "name": "한 명만 베기", "group": "공", "build": "강적", "rarity": Rarity.RARE,
			"desc": "크게 베기가 한 명만 맞히면 피해 +50%",
			"detail": "크게 베기의 범위 안에 적이 한 명뿐이면 그 피해가 50% 늘어난다.",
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
			"id": &"block", "kind": "trait", "name": "방패 막기", "desc": "10초마다 공격 한 번을 막는다",
			"detail": "등에 멘 방패가 10초마다 맞는 공격 하나의 피해를 모두 막는다.",
			"apply": func(p: Player) -> void: _legacy(p, &"block"),
		},
		{
			"id": &"bash", "kind": "basic", "name": "방패 치기", "desc": "평타 4번마다 방패로 친다. 80%, 기절",
			"detail": "네 번째 평타마다 방패가 앞의 적을 쳐서 피해 80%를 주고 0.5초 기절시킨다.",
			"apply": func(p: Player) -> void: _legacy(p, &"bash"),
		},
		{
			"id": &"cut", "kind": "skill", "name": "크게 베기", "desc": "앞을 넓게 벤다. 280%, 쿨 12초",
			"detail": "가까운 적을 향해 큰 칼로 넓게 베어 피해 280%를 주고 밀어낸다.",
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
	Look.helmet(ci, j, awake, _wind + 0.07 * sin(G.t * 15.0) * absf(_wind) if hero else 0.0)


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


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

## The two cuts: one fat crescent each, the first thrown down across the front, the second up.
func _fx_cut(p: Player, reach: float, way: float) -> void:
	var sw := float(p.facing) * way
	var c := p.position + Vector2(0.0, -40.0)
	var hot := _bonus_until > G.t
	var col := Pal.KNIGHT if hot or awakened else Pal.DARK
	G.fx.slash(c, p.aim.angle() + (0.12 if way > 0.0 else -0.2) * float(p.facing), reach, 136.0,
		{"col": col, "thick": 25.0 if hot or awakened else 21.0, "life": 0.15, "sweep": sw, "squash": 0.86, "follow": p})
	if way < 0.0:
		G.fx.dust(p.position + p.aim * 24.0, 3, 90.0)


## The bash: the shield itself is the drawing. Three short strokes fly off its face.
func _fx_bash(p: Player, _r: float) -> void:
	_pop = maxf(_pop, 0.5)
	var at := p.to_world(p.j.p[Rig.J_HA_B]) + p.aim * 18.0
	var d := p.aim
	var n := d.orthogonal()
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := 1.0 - (1.0 - minf(1.0, t / 0.4)) * (1.0 - minf(1.0, t / 0.4))
		for i in 3:
			var a := (float(i) - 1.0) * 0.62
			var dv := d * cos(a) + n * sin(a)
			var near := lerpf(12.0, 26.0 if i == 1 else 22.0, clampf((t - 0.3) / 0.6, 0.0, 1.0))
			var far := lerpf(16.0, 38.0 if i == 1 else 30.0, k)
			Ink.taper(ci, at + dv * near, at + dv * maxf(far, near + 3.0), 5.4, 3.0, Pal.DARK), 0.13)
	G.fx.dust(p.position - p.aim * 14.0, 3, 110.0)


## Awakened: the shield's outline runs ahead, three drawings of it.
func _fx_wave(a: Vector2, b: Vector2, dir: Vector2) -> void:
	var down := Vector2.DOWN
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := 1.0 - pow(1.0 - t, 2.0)
		var c := a.lerp(b, k) + Vector2(0.0, -34.0)
		var ks := lerpf(1.5, 2.3, minf(1.0, t * 2.5)) * (1.0 if t < 0.8 else 0.8)
		for i in 3:
			var y := (float(i) - 1.0) * 17.0
			var tail := c + Vector2(0.0, y) - dir * (30.0 + 8.0 * float(i % 2))
			Ink.taper(ci, tail - dir * (44.0 * (1.0 - t) + 6.0), tail, 3.0, 5.0, Pal.KNIGHT)
		Look.shield(ci, c, down, 0.86, ks, 1.0, true, 3.4), 0.2)


## The shield goes up: a short bright beat on it, and dust where he plants his feet.
func _fx_raise(p: Player) -> void:
	G.fx.dust(p.position, 4, 100.0)
	G.fx.ring(p.position, 58.0, 26.0, 0.16, Pal.KNIGHT, 5.0, 0.5)


## The big one. `way` +1 = round across the front, -1 = the second one, back the other way.
func _fx_big(p: Player, r: float, way: float) -> void:
	var fx := G.fx
	var sw := float(p.facing) * way
	var c := p.position + Vector2(0.0, -26.0)
	var a := p.aim.angle()
	fx.slash(c, a, r, 200.0, {"col": Pal.KNIGHT, "thick": 46.0, "life": 0.2, "sweep": sw, "follow": p})
	# two strokes thrown out ahead of its edge
	fx.slash(c, a + 0.16 * sw, r * 1.13, 74.0, {"col": Pal.DARK, "thick": 7.0, "life": 0.16, "sweep": sw, "core": false})
	fx.slash(c, a - 0.5 * sw, r * 0.62, 88.0, {"col": Pal.DARK, "thick": 7.0, "life": 0.14, "sweep": sw, "core": false})
	fx.dust(p.position + p.aim * 30.0, 6, 150.0)
	fx.kick(p.aim, 7.0)
	fx.shake(0.3)


## A stopped hit. `to` points at whoever struck: a big shield stands there for a moment, the blow bursts
## on its far side.
func _fx_block(p: Player, to: Vector2) -> void:
	var fx := G.fx
	var c := p.chest() + Vector2(to.x * 30.0, to.y * 24.0)
	var kx := lerpf(1.0, 0.7, absf(to.x))
	fx.burst(c + to * 12.0, 40.0, Pal.DARK, Pal.LIGHT, 0.12)
	fx.custom(func(ci: CanvasItem, t: float) -> void:
		var ks := 1.9 * (1.18 - 0.18 * minf(1.0, t / 0.2)) if t < 0.72 else 1.9 * lerpf(1.0, 0.6, (t - 0.72) / 0.28)
		Look.shield(ci, c + to * (6.0 * (1.0 - minf(1.0, t / 0.3))), Vector2.DOWN, kx, ks, 1.0, false, 3.6), 0.26)
	fx.text(p.position + Vector2(0.0, -p.body_h - 40.0), "막음", Pal.KNIGHT, 26, 0.6)
	fx.sparks(c + to * 10.0, to, 5, Pal.DARK, 380.0, 1.0, 0.18, 3.4)
	fx.kick(-to, 6.0)
	G.world.add_hitstop(0.07)
	Sfx.play(&"shield_break", 0.6, 1.25)
	Sfx.play(&"hit_knight", 0.9, 0.85)
	G.haptic(1)


## Ready again: the shield is a size larger for a moment (_pop) and two short strokes leave it.
func _fx_shield_back(p: Player) -> void:
	Sfx.play(&"shield_up", 0.45, 1.3)
	if _leg_block:
		return
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p) or p.dead:
			return
		var c := p.to_world(p.j.p[Rig.J_HA_B])
		for i in 3:
			var d := Vector2.from_angle(-PI * 0.5 + (float(i) - 1.0) * 0.7)
			var k := minf(1.0, t / 0.4)
			Ink.stroke(ci, c + d * lerpf(20.0, 25.0, t), c + d * lerpf(23.0, 32.0, k), 3.4, Pal.KNIGHT), 0.16)


func _fx_push(p: Player, r: float) -> void:
	G.fx.ring(p.position, r * 0.4, r, 0.2, Pal.DARK, 7.0, 1.0)
	G.fx.dust(p.position, 6, 170.0)


func _fx_shock(p: Player, r: float) -> void:
	G.fx.ring(p.position, r * 0.35, r, 0.2, Pal.KNIGHT, 10.0, 1.0)


## Handed down: a big shield swings out in front of him and strikes.
func _fx_leg_bash(p: Player) -> void:
	var d := p.aim
	var c := p.position + Vector2(0.0, -36.0)
	var far := LEG_BASH_R * 0.62 * p.area()
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := 1.0 - pow(1.0 - minf(1.0, t / 0.35), 2.0)
		var at := c + d * lerpf(20.0, far, k)
		if t < 0.5:
			for i in 3:
				var tail := at - d * 24.0 + Vector2(0.0, (float(i) - 1.0) * 15.0)
				Ink.taper(ci, tail - d * 24.0 * (1.0 - t), tail, 3.0, 4.6, Pal.DARK)
		Look.shield(ci, at, Vector2.DOWN, 0.8, 1.7 if t < 0.8 else 1.3, 1.0, false, 3.4), 0.2)
	G.fx.dust(p.position + d * far, 3, 100.0)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	G.fx.ring(p.position, 160.0, 24.0, 0.25, Pal.KNIGHT, 5.0)


func _fx_cine_plant(p: Player) -> void:
	var at := p.position + Vector2(p.facing * 30.0, 0.0)
	G.fx.ring(at, 12.0, 130.0, 0.26, Pal.KNIGHT, 7.0)
	G.fx.dust(at, 6, 150.0)
	G.fx.shake(0.4)


func _fx_cine_grow(p: Player) -> void:
	G.fx.burst(p.to_world(p.j.p[Rig.J_HEAD]), 62.0, Pal.KNIGHT, Pal.LIGHT, 0.16)
	G.fx.sparks(p.to_world(p.j.p[Rig.J_HEAD]), Vector2.UP, 8, Pal.KNIGHT, 420.0, 1.6, 0.26, 4.0)


func _fx_cine_raise(p: Player) -> void:
	var top := p.to_world(p.j.p[Rig.J_HA_F]) + Vector2(0.0, -Look.BLADE_AWAKE)
	G.fx.base_zoom = 1.0
	G.fx.burst(top, 54.0, Pal.KNIGHT, Pal.LIGHT, 0.16)
	G.fx.ring(p.position, 30.0, 560.0, 0.34, Pal.KNIGHT, 12.0, 1.0)
	G.fx.ring(p.position, 20.0, 380.0, 0.4, Pal.DARK, 6.0, 1.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
