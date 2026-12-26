extends Job
## 메딕 — the field medic: a small white cap with a blue plus, and one big syringe held in both hands like
## a short spear.
##
## Basic: a quick jab, a rising jab out of a step, and a deep push that runs a whole line through and
## leaves POISON in it (small ticks and a slow). Trait 응급 치료: life he lost comes partly back when nobody
## has hit him for a few seconds — he is the one job that mends himself, and only by staying out of
## trouble. Skill 약병 던지기: a bottle lobbed at the thickest group; what it splashes takes more damage
## and walks slower. Awakening 구급대장: a double syringe, three bottles, and the push splashes everyone
## around the first one it runs into: a small hit, and poison.
##
## The drawings are in medic_look.gd. The state of the trait is ON the cap: a solid plus = nothing to
## treat, an outline that fills from below = the treatment is on its way.
##
## HOW THE MOVES ARE KEYED. _k() takes the syringe, not the arms: [x, y, line, gap] = where the front fist is
## from the middle of the shoulders (px forward, px down), which way the needle points (0 = down, 90 =
## forward, 180 = up) and how far behind it the other hand holds the plunger. Both arms are worked out from
## that, so the syringe never leaves his hands and the plunger moves because his hand moves.

const Look := preload("res://src/jobs/medic_look.gd")
const Bottle := preload("res://src/jobs/medic_bottle.gd")

# --- 응급 치료 (trait) ---
const CARE_WAIT := 4.0            # seconds without a hit
const CARE_SHARE := 0.5           # of the life the hit (or the run of hits) took

# --- basics ---
const DUR: Array[float] = [0.44, 0.48, 0.66]
const STRIKE: Array[float] = [0.36, 0.38, 0.38]
const REACH: Array[float] = [124.0, 120.0, 176.0]
const HALF: Array[float] = [50.0, 88.0, 0.0]
const MULT: Array[float] = [0.85, 1.0, 1.4]
const KNOCK: Array[float] = [32.0, 24.0, 64.0]     # a long needle keeps them off him
const PUSH_W := 38.0              # half the width of the line the deep push runs through

# --- poison ---
const POISON := &"medic_poison"
const POISON_DUR := 4.0
const POISON_TICK := 0.5
const POISON_MULT := 0.10         # × ATK a tick
const POISON_SLOW := 0.25
const POISON_R := 105.0           # awakened: the medicine splashes everyone this near the one the push went into
const CLOUD_MULT := 0.6           # ... and what that splash does, × ATK

# --- 약병 던지기 (skill) ---
const DOSE := &"medic_dose"
const DOSE_DUR := 4.0
const DOSE_VULN := 0.15
const DOSE_SLOW := 0.30
const SK_DUR := 0.68
const SK_T := 0.42                # the bottle leaves his hand
const SK_RANGE := 380.0
const SK_CLUSTER := 120.0
const SK_AHEAD := 240.0
const SK_R := 120.0
const SK_MULT := 2.4
const SK_FLY := 0.42
const SK_APEX := 92.0
const SK2_MULT := 1.6             # awakened: each of the three
const SK2_APART := 105.0

const CINE_DUR := 1.6
const CINE_T_DOWN := 0.16
const CINE_T_GROW := 0.46
const CINE_T_RAISE := 0.68

# --- job-only augments ---
const TR_MORE := 0.7
const TR_FAST := 1.0
const TR_PUSH_R := 130.0
const TR_PUSH_KNOCK := 110.0
const TR_SPREAD_R := 260.0
const TR_LAST := 2.0
const TR_WEAK := 0.15
const TR_HURRY := 0.20

# --- handed down to another job ---
const LEG_CARE_WAIT := 5.0
const LEG_CARE_SHARE := 0.25
const LEG_POISON_EVERY := 4
const LEG_SK_MULT := 1.6
const LEG_SK_CD := 12.0
const LEG_SK_DUR := 0.62
const LEG_SK_T := 0.42

## The syringe at rest: in front of the belly, the needle a little up.
const GRIP0: Array[float] = [29.0, 13.0, 97.0, 22.0]
const BODY0 := {"torso": 4, "spine": 4, "head": 0, "legF": 21, "kneeF": 8, "legB": -20, "kneeB": 6, "twist": -2}


# --- the arms from the syringe -----------------------------------------------------------------------------------

static func _limb(out: PackedFloat32Array, v: Vector2, arm: int, elbow: int, stretch: int) -> void:
	var d := maxf(v.length(), 3.0)
	var st := clampf(d / (Rig.L_UPPER + Rig.L_FORE) - 1.0, 0.0, 0.3)
	var al := acos(clampf(d / (2.0 * Rig.L_UPPER * (1.0 + st)), -1.0, 1.0))
	out[arm] = rad_to_deg(atan2(v.x, v.y) - al)
	out[elbow] = rad_to_deg(al * 2.0)
	out[stretch] = st


## Both arms of `out` to the syringe (its torso, spine and twist are read, so set them first).
static func _hold(out: PackedFloat32Array, x: float, y: float, line: float, gap: float) -> void:
	var up := deg_to_rad(out[Rig.TORSO] + out[Rig.SPINE] * 0.5)
	var off := Vector2(cos(up), sin(up)) * out[Rig.TWIST]
	var f := Vector2(x, y)
	var a := deg_to_rad(line)
	_limb(out, f - off, Rig.ARM_F, Rig.ELBOW_F, Rig.STR_AF)
	_limb(out, f - Vector2(sin(a), cos(a)) * gap + off, Rig.ARM_B, Rig.ELBOW_B, Rig.STR_AB)
	out[Rig.WEAPON_F] = line - out[Rig.ARM_F] - out[Rig.ELBOW_F]
	out[Rig.WEAPON_B] = line - out[Rig.ARM_B] - out[Rig.ELBOW_B]


static func _with(grip: Array[float], body: Dictionary) -> Dictionary:
	var pose := Rig.new_pose()
	pose[Rig.TORSO] = float(body.get("torso", BODY0.torso))
	pose[Rig.SPINE] = float(body.get("spine", BODY0.spine))
	pose[Rig.TWIST] = float(body.get("twist", BODY0.twist))
	_hold(pose, grip[0], grip[1], grip[2], grip[3])
	var p := body.duplicate()
	for c: String in ["armF", "elbowF", "weaponF", "strAF", "armB", "elbowB", "weaponB", "strAB"]:
		p[c] = pose[int(Rig.KEY[c])]
	return p


static func _k(t: float, grip: Array[float], body: Dictionary, e: String = "linear", smear: int = 0) -> Dictionary:
	return {"t": t, "p": _with(grip, body), "e": e, "smear": smear}


static var STANCE_M: PackedFloat32Array = Rig.pose(_with(GRIP0, BODY0))
static var RUN_M: Dictionary = Rig.run_style({"lean": 13.0, "arm_swing": 12.0, "elbow": 40.0, "knee": 66.0, "bob": 3.4, "sink": 2.2,
	"sq": 0.03, "cycle_px": TAU / Player.RUN_PHASE_PER_PX})

## 1. A quick jab from the hip: drawn back past his ribs, and out along one flat line.
static var C_JAB: Array = Rig.clip(STANCE_M, [
	_k(0.0, [10, 15, 93, 26], {"torso": -5, "spine": -5, "twist": -4, "squash": -0.05, "rootX": -4, "head": 4, "legF": 30, "kneeF": 6, "legB": -18, "kneeB": 22}),
	_k(0.15, [0, 14, 92, 29], {"torso": -15, "spine": -11, "twist": -7, "hips": 3, "squash": -0.10, "rootX": -9, "head": 9, "legF": 38, "kneeF": 4, "legB": -14, "kneeB": 38}, "out_quad"),
	_k(0.27, [-3, 14, 92, 30], {"torso": -18, "spine": -13, "twist": -8, "hips": 4, "squash": -0.12, "rootX": -11, "head": 11, "legF": 39, "kneeF": 4, "legB": -14, "kneeB": 40}),
	_k(0.31, [10, 11, 92, 29], {"torso": 6, "spine": -2, "twist": 1, "squash": -0.06, "rootX": 6, "head": 0, "legF": 64, "kneeF": 62, "legB": -27, "kneeB": 8}, "in_quad"),
	_k(0.36, [41, 5, 86, 25], {"torso": 29, "spine": 15, "twist": 10, "hips": -4, "squash": -0.07, "rootX": 14, "head": -15, "legF": 58, "kneeF": 42, "legB": -45, "kneeB": 0}, "in_cubic", 1),
	_k(0.45, [42, 5, 88, 13], {"torso": 31, "spine": 15, "twist": 10, "hips": -4, "squash": -0.08, "rootX": 14, "head": -15, "legF": 58, "kneeF": 42, "legB": -45, "kneeB": 0}, "out_quad"),
	_k(0.58, [28, 11, 93, 15], {"torso": 16, "spine": 7, "twist": 5, "hips": -1, "squash": -0.02, "rootX": 9, "head": -5, "legF": 48, "kneeF": 40, "legB": -36, "kneeB": 0}, "out_back"),
	_k(0.76, [19, 16, 96, 21], {"torso": 8, "spine": 5, "twist": 1, "rootX": 4, "legF": 36, "kneeF": 30, "legB": -27, "kneeB": 0}, "in_out_quad"),
	_k(1.0, GRIP0, {"rootX": 1, "legF": 23, "kneeF": 11}, "settle"),
], {"lag": {"head": 0.03}})

## 2. From the other side: he ducks with the needle low, the back leg steps through and the jab comes up.
static var C_RISE: Array = Rig.clip(STANCE_M, [
	_k(0.0, [14, 22, 80, 24], {"torso": 16, "spine": 8, "twist": 5, "squash": -0.07, "rootX": 2, "head": 0, "legF": 40, "kneeF": 40, "legB": -34, "kneeB": 2}),
	_k(0.15, [5, 25, 70, 27], {"torso": 32, "spine": 16, "twist": 8, "hips": -4, "squash": -0.16, "rootX": 5, "head": -14, "legF": 52, "kneeF": 66, "legB": -40, "kneeB": 6}, "out_quad"),
	_k(0.28, [2, 25, 67, 29], {"torso": 36, "spine": 18, "twist": 9, "hips": -4, "squash": -0.18, "rootX": 6, "head": -17, "legF": 54, "kneeF": 70, "legB": -40, "kneeB": 10}),
	_k(0.33, [20, 14, 98, 27], {"torso": 12, "spine": 4, "twist": 2, "squash": -0.05, "rootX": 9, "head": -6, "legF": 20, "kneeF": 26, "legB": 24, "kneeB": 58}, "in_quad"),
	_k(0.38, [33, -7, 122, 24], {"torso": -8, "spine": -14, "twist": -2, "hips": -4, "squash": 0.11, "rootX": 13, "rootY": -4, "head": 4, "legF": -27, "kneeF": 6, "legB": 36, "kneeB": 6}, "in_cubic", 1),
	_k(0.47, [34, -8, 124, 12], {"torso": -10, "spine": -15, "twist": -2, "hips": -4, "squash": 0.11, "rootX": 13, "rootY": -4, "head": 5, "legF": -27, "kneeF": 6, "legB": 36, "kneeB": 6}, "out_quad"),
	_k(0.60, [28, 1, 115, 16], {"torso": -4, "spine": -6, "twist": -2, "hips": -3, "squash": -0.01, "rootX": 9, "head": 2, "legF": -20, "kneeF": 12, "legB": 30, "kneeB": 18}, "out_back"),
	_k(0.78, [21, 13, 102, 21], {"torso": 2, "spine": 1, "twist": -2, "squash": -0.02, "rootX": 4, "legF": 4, "kneeF": 26, "legB": 6, "kneeB": 24}, "in_out_quad"),
	_k(1.0, GRIP0, {"torso": 3}, "settle"),
], {"lag": {"head": 0.03}})

## 3. The deep push: the needle is held up in front of him for a beat, then the whole body goes in behind it
## and the back hand drives the plunger home.
static var C_PUSH: Array = Rig.clip(STANCE_M, [
	_k(0.0, [24, 4, 132, 26], {"torso": -2, "spine": -3, "twist": -3, "squash": 0.02, "rootX": -2, "head": 2, "legF": 22, "kneeF": 6, "legB": -20, "kneeB": 12}),
	_k(0.13, [27, -7, 171, 29], {"torso": -11, "spine": -11, "twist": -5, "hips": 2, "squash": 0.09, "rootX": -7, "rootY": -3, "head": -2, "legF": 25, "kneeF": 2, "legB": -15, "kneeB": 14}, "out_quad"),
	_k(0.26, [26, -7, 175, 24], {"torso": -14, "spine": -13, "twist": -6, "hips": 3, "squash": 0.07, "rootX": -10, "rootY": -2, "head": -4, "legF": 32, "kneeF": 2, "legB": -13, "kneeB": 26}),
	_k(0.315, [16, 4, 128, 29], {"torso": 2, "spine": -6, "twist": 0, "squash": -0.04, "rootX": 4, "head": 2, "legF": 70, "kneeF": 72, "legB": -26, "kneeB": 12}, "in_quad"),
	_k(0.38, [42, 8, 84, 28], {"torso": 44, "spine": 20, "twist": 10, "hips": -6, "squash": -0.11, "rootX": 22, "head": -29, "legF": 68, "kneeF": 60, "legB": -53, "kneeB": 0, "strLB": 0.08}, "in_cubic", 1),
	_k(0.53, [43, 5, 88, 11], {"torso": 47, "spine": 21, "twist": 10, "hips": -6, "squash": -0.12, "rootX": 23, "head": -31, "legF": 69, "kneeF": 63, "legB": -54, "kneeB": 0, "strLB": 0.08}, "in_out_quad"),
	_k(0.60, [43, 5, 88, 10], {"torso": 47, "spine": 20, "twist": 10, "hips": -6, "squash": -0.11, "rootX": 23, "head": -30, "legF": 69, "kneeF": 62, "legB": -54, "kneeB": 0, "strLB": 0.08}),
	_k(0.72, [24, 13, 90, 15], {"torso": 26, "spine": 10, "twist": 5, "hips": -2, "squash": -0.02, "rootX": 14, "head": -12, "legF": 54, "kneeF": 50, "legB": -41, "kneeB": 0}, "out_back"),
	_k(0.86, [18, 17, 95, 21], {"torso": 12, "spine": 6, "twist": 1, "squash": -0.02, "rootX": 6, "head": -2, "legF": 40, "kneeF": 36, "legB": -30, "kneeB": 0}, "in_out_quad"),
	_k(1.0, GRIP0, {"torso": 5, "rootX": 1, "legF": 23, "kneeF": 11}, "settle"),
], {"lag": {"head": 0.025}})

## 약병 던지기: the syringe swings out ahead for balance while the other hand takes a bottle up behind his
## shoulder; the whole back unrolls and the arm follows it over.
static var C_THROW: Array = Rig.clip(STANCE_M, [
	Keys.k(0.0, [22, 60, 100], [40, 60, 0], {"torso": 8, "spine": 6, "squash": -0.08, "head": 2, "legF": 34, "kneeF": 32, "legB": -30, "kneeB": 2, "twist": 2}),
	Keys.k(0.15, [50, 34, 100], [128, 60, 0], {"torso": -6, "spine": -4, "twist": 4, "squash": 0.02, "rootX": -5, "head": 4, "legF": 34, "kneeF": 6, "legB": -18, "kneeB": 20}, "out_quad"),
	Keys.k(0.27, [68, 22, 104], [200, 62, 0], {"torso": -24, "spine": -18, "twist": 9, "hips": 4, "squash": -0.10, "rootX": -13, "head": 14, "legF": 46, "kneeF": 2, "legB": -12, "kneeB": 46}, "out_quad"),
	Keys.k(0.345, [72, 20, 106], [212, 64, 0], {"torso": -28, "spine": -21, "twist": 10, "hips": 5, "squash": -0.13, "rootX": -15, "head": 17, "legF": 48, "kneeF": 2, "legB": -12, "kneeB": 49}),
	Keys.k(0.375, [30, 60, 70], [190, 50, 0], {"torso": 4, "spine": -8, "twist": 0, "squash": -0.04, "rootX": 5, "head": 4, "legF": 66, "kneeF": 58, "legB": -26, "kneeB": 10}, "in_quad"),
	Keys.k(SK_T, [-50, 82, 96], [112, 6, 0], {"torso": 34, "spine": 18, "twist": -12, "hips": -5, "squash": -0.06, "rootX": 15, "head": -16, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAB": 0.14}, "in_cubic", 1),
	Keys.k(0.52, [-52, 82, 99], [62, 6, 0], {"torso": 35, "spine": 16, "twist": -13, "hips": -5, "squash": -0.09, "rootX": 16, "head": -20, "legF": 60, "kneeF": 46, "legB": -47, "kneeB": 0, "strAB": 0.08}, "out_quad"),
	Keys.k(0.65, [-34, 82, 93], [36, 12, 0], {"torso": 24, "spine": 10, "twist": -7, "hips": -2, "squash": -0.02, "rootX": 11, "head": -8, "legF": 50, "kneeF": 44, "legB": -37, "kneeB": 0}, "out_back"),
	Keys.k(0.78, [-6, 74, 90], [-14, 14, 60], {"torso": 13, "spine": 6, "twist": -3, "rootX": 6, "head": -2, "legF": 40, "kneeF": 34, "legB": -29, "kneeB": 0}, "in_out_quad"),
	_k(1.0, GRIP0, {"rootX": 1}, "in_out_quad"),
], {"lag": {"head": 0.02}})

## The win gesture: the syringe upright before him, a finger flicks it, one drop jumps out of the needle.
const W_FLICK := 0.40
static var C_WIN: Array = Rig.clip(STANCE_M, [
	{"t": 0.0, "p": {}},
	_k(0.10, [22, 20, 92, 20], {"torso": 8, "spine": 6, "squash": -0.05, "head": 3, "legF": 23, "kneeF": 16, "legB": -20, "kneeB": 10}, "out_quad"),
	Keys.k(0.25, [60, 37, 177], [40, 118, 0], {"torso": -5, "spine": -6, "twist": -1, "squash": 0.04, "head": -4, "legF": 17, "kneeF": 2, "legB": -15, "kneeB": 3}, "out_quad"),
	Keys.k(W_FLICK - 0.04, [61, 35, 176], [56, 134, 0], {"torso": -5, "spine": -6, "twist": -1, "squash": 0.0, "head": -5, "legF": 17, "kneeF": 3, "legB": -15, "kneeB": 4}, "in_out_sine"),
	Keys.k(W_FLICK, [62, 36, 187], [79, 82, 0], {"torso": -3, "spine": -4, "twist": -1, "squash": 0.0, "head": -5, "legF": 17, "kneeF": 3, "legB": -15, "kneeB": 4}, "in_quad"),
	Keys.k(0.47, [61, 35, 170], [58, 124, 0], {"torso": -6, "spine": -6, "twist": -1, "squash": 0.02, "head": -10, "legF": 17, "kneeF": 2, "legB": -15, "kneeB": 3}, "out_quad"),
	Keys.k(0.56, [61, 35, 179], [56, 126, 0], {"torso": -6, "spine": -6, "twist": -1, "squash": 0.0, "head": -10, "legF": 17, "kneeF": 2, "legB": -15, "kneeB": 3}, "in_out_sine"),
	Keys.k(0.82, [60, 36, 177], [54, 128, 0], {"torso": -5, "spine": -5, "twist": -1, "head": -8, "legF": 17, "kneeF": 3, "legB": -15, "kneeB": 4}),
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})


## The awakening: down on one knee over the upright syringe, it swells, and up it goes with both arms.
static var C_CINE: Array = Rig.clip(STANCE_M, [
	_k(0.0, [22, 8, 120, 24], {"torso": -4, "spine": -4, "squash": 0.04, "legF": 24, "kneeF": 8, "legB": -22, "kneeB": 4}),
	_k(0.09, [27, -6, 168, 26], {"torso": -12, "spine": -10, "squash": 0.10, "rootY": -4, "head": -4, "legF": 20, "kneeF": 2, "legB": -18, "kneeB": 2}, "out_quad"),
	_k(CINE_T_DOWN, [31, 17, 170, 25], {"torso": 12, "spine": 8, "squash": -0.12, "rootX": 3, "head": 0, "legF": 62, "kneeF": 84, "legB": -38, "kneeB": 58}, "in_cubic"),
	_k(0.42, [31, 18, 172, 29], {"torso": 15, "spine": 9, "squash": -0.15, "rootX": 3, "head": 2, "legF": 62, "kneeF": 86, "legB": -38, "kneeB": 61}, "in_out_sine"),
	_k(CINE_T_GROW, [33, 8, 172, 28], {"torso": 4, "spine": 0, "squash": 0.0, "rootX": 3, "head": -12, "legF": 55, "kneeF": 70, "legB": -38, "kneeB": 42}, "out_back"),
	_k(0.60, [33, 17, 172, 29], {"torso": 10, "spine": 7, "squash": -0.14, "rootX": 3, "head": -2, "legF": 60, "kneeF": 80, "legB": -38, "kneeB": 54}, "in_out_quad"),
	_k(CINE_T_RAISE, [30, -20, 166, 27], {"torso": -11, "spine": -10, "twist": 2, "squash": 0.15, "rootY": -6, "head": -8, "legF": 26, "kneeF": 2, "legB": -26, "kneeB": 2}, "in_cubic", 1),
	_k(0.76, [30, -21, 167, 11], {"torso": -12, "spine": -11, "twist": 2, "squash": 0.12, "rootY": -5, "head": -9, "legF": 26, "kneeF": 2, "legB": -26, "kneeB": 2}, "out_quad"),
	_k(0.87, [26, -10, 160, 14], {"torso": -5, "spine": -5, "squash": 0.0, "head": -3, "legF": 25, "kneeF": 6, "legB": -24, "kneeB": 4}, "out_back"),
	_k(1.0, GRIP0, {}, "in_out_quad"),
])

## The colour of his reach ring and hits (Player.job_accent).
var accent: Color = Pal.MEDIC

var _acts: Array[Dictionary] = []
var _act_throw: Dictionary = {}
var _look_awake: bool = false

# 응급 치료
var _lost: float = 0.0            # life taken by the hits he waits out
var _wait: float = 0.0            # seconds left (0 = nothing to treat)
var _hp_was: float = 0.0
var _hurry: bool = false          # 전용 급한 손: the attack speed is on right now
var _pop: float = 0.0             # 1 → 0 after a treatment: the plus on the cap is drawn a size larger
# poison and medicine
var _poison_t: float = POISON_TICK
var _scratch: Array[Enemy] = []   # reused every tick, never held across a step
var _weak: Array[Enemy] = []      # 전용 힘 빠지는 약: whose damage is taken down right now
# the bottle
var _in_hand: bool = false
var _to: Vector2 = Vector2.ZERO
var _to_e: Enemy = null
# the flap: 0 = hanging .. 1 = blown back, on a loose spring behind the speed of his head
var _wind: float = 0.0
var _wind_v: float = 0.0
var _head_x: float = 0.0

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_care: bool = false
var _leg_n: int = 0
var _leg_swing_id: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"medic"
	name = "메딕"
	title = "스스로 낫는 의무병"
	tags = "근접 / 독 / 회복"
	tagline = "큰 주사기로 찌르고, 다치면 스스로 치료한다."
	glyph = "메"
	base_stats = {"max_hp": 100.0, "atk": 9.5, "aspd": 1.05, "move": 260.0, "def": 0.0, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "약병 던지기"
	skill_icon = &"medic_bottle"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 190.0
	engage_range = 122.0
	stance = STANCE_M
	run_style = RUN_M
	awaken_name = "구급대장"
	awaken_title = "메딕 각성"
	awaken_tagline = "주사기가 두 개가 되고, 약병을 세 개 던진다."
	Enemy.STACK_STYLE[POISON] = {"shape": "dot", "col": Pal.MEDIC}
	Enemy.STACK_STYLE[DOSE] = {"shape": "tick", "col": Pal.MEDIC}
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"medic_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_JAB, "move": 0.88, "cancel": 0.64, "blend": 0.034,
			"aim_pose": 0.7, "aim_back": 1.0, "strike_t": STRIKE[0], "lunge": {"from": 0.27, "to": STRIKE[0] - 0.01, "dist": 28.0, "stop": 50.0},
			"events": [{"t": STRIKE[0] - 0.05, "fn": _snd_jab}, {"t": STRIKE[0], "fn": _jab_hit}],
		},
		{
			"id": &"medic_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_RISE, "move": 0.88, "cancel": 0.64, "blend": 0.034,
			"aim_pose": 0.55, "aim_back": 1.0, "strike_t": STRIKE[1], "lunge": {"from": 0.28, "to": STRIKE[1], "dist": 28.0, "stop": 50.0},
			"events": [{"t": STRIKE[1] - 0.05, "fn": _snd_jab}, {"t": STRIKE[1], "fn": _rise_hit}],
		},
		{
			"id": &"medic_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_PUSH, "move": 0.78, "cancel": 0.72, "blend": 0.034,
			"aim_pose": 0.7, "aim_back": 1.0, "strike_t": STRIKE[2], "lunge": {"from": 0.31, "to": STRIKE[2] - 0.01, "dist": 42.0, "stop": 50.0},
			"events": [{"t": 0.20, "fn": _push_ready}, {"t": STRIKE[2] - 0.06, "fn": _snd_push}, {"t": STRIKE[2], "fn": _push_hit}, {"t": 0.47, "fn": _push_in}],
		},
	]
	_act_throw = {
		"id": &"medic_throw", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": C_THROW, "move": 0.5, "legs": false, "plant": true,
		"aim": "keep", "aim_pose": 0.0, "cancel": 0.58, "blend": 0.034, "on_start": _throw_start, "on_end": _throw_end,
		"events": [{"t": SK_T - 0.04, "fn": _snd_throw}, {"t": SK_T, "fn": _throw_go}],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_lost = 0.0
	_wait = 0.0
	_hurry = false
	_in_hand = false
	_weak.clear()
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"hurt", _on_hurt, &"job")
	p.on(&"kill", _on_kill, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	_keep_care(p)


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_throw


func update(p: Player, dt: float) -> void:
	_tick_care(p, dt)
	_tick_poison(p, dt)
	_tick_weak()
	if _awake() and dt > 0.0:
		var x := p.position.x + p.j.p[Rig.J_HEAD].x * p.facing
		var ahead := clampf(maxf((x - _head_x) * float(p.facing), absf(p.vel.y) * 0.7 * dt) / dt / 260.0, -0.5, 1.2)
		_head_x = x
		_wind_v += ((ahead - _wind) * 110.0 - _wind_v * 12.0) * dt
		_wind = clampf(_wind + _wind_v * dt, -0.3, 1.25)


func win_clip() -> Dictionary:
	return win(&"medic_win", C_WIN, 0.75, [W_FLICK + 0.03, 0.82], {"events": [{"t": W_FLICK, "fn": _win_flick}]})


func _win_flick(_p: Player) -> void:
	Sfx.play(&"ui_tap", 0.45, 1.7)


## The drop: up out of the needle and down again ahead of him; it is gone before it reaches the ground.
func _draw_drop(ci: CanvasItem, j: Rig.Joints, f: float) -> void:
	var u := (f - W_FLICK) / 0.44
	if u <= 0.0 or u >= 1.0:
		return
	var d := j.weapon_dir(true)
	var k := j.s * (Look.AWAKE_K if _awake() else 1.0)
	var at := j.hand(true) + d * (Look.NEEDLE_END + 5.0) * k + Vector2(d.y, -d.x) * (-6.4 * k if _awake() else 0.0)
	at += Vector2(19.0 * u, -44.0 * u + 118.0 * u * u) * j.s
	var way := Vector2(19.0, -44.0 + 236.0 * u).normalized()
	Look.drop(ci, at, way, 4.0 * j.s * minf(u * 8.0, 1.0) * (1.0 - smoothstep(0.8, 1.0, u)))


## He breathes behind the syringe; now and then he tips the needle up and taps the plunger.
func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var late := sin(time * 2.5 - 0.9)
	var sway := sin(time * 0.83 + 0.4)
	var x := GRIP0[0] + sway * 1.2
	var y := GRIP0[1] - late * 1.4
	var line := GRIP0[2] + late * 2.0 + sway * 2.0
	var gap := GRIP0[3]
	var u := fposmod(time + 1.6, 4.6) / 1.05
	if u < 1.0:
		var up := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.68, 1.0, u))
		x += 5.0 * up
		y -= 12.0 * up
		line += 62.0 * up
		gap -= 6.0 * up * smoothstep(0.36, 0.44, u)
		out[Rig.TORSO] -= 5.0 * up
		out[Rig.HEAD] -= 5.0 * up
	_hold(out, x, y, line, gap)


## Running he carries it across in front of him, low, and it rides the steps.
func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase, run_style)
	var s1 := sin(phase)
	var s2 := sin(phase * 2.0 - 0.5)
	_hold(out, GRIP0[0] - 1.0 + s1 * 2.4, GRIP0[1] + 1.0 + s2 * 2.4, 100.0 + s1 * 4.0 + s2 * 3.0, GRIP0[3])


func card_lines() -> Array[String]:
	return ["평타: 두 번 찌르고, 깊게 찔러 독을 넣는다", "특성 응급 치료: 4초 안 맞으면 받은 피해 50% 회복", "스킬 약병 던지기: 터져서 240%, 맞은 적은 약해진다"]


func awaken_lines() -> Array[String]:
	return ["주사기가 두 개로 늘고 더 멀리 닿는다", "약병을 한 번에 세 개 던진다", "깊게 찌르면 약이 튀어 주변 적도 중독된다"]


# --- 응급 치료 --------------------------------------------------------------------------------------------------

func care_wait() -> float:
	if _leg_care:
		return LEG_CARE_WAIT
	return CARE_WAIT - (TR_FAST if has_trait(&"fast") else 0.0)


func care_share() -> float:
	if _leg_care:
		return LEG_CARE_SHARE
	return TR_MORE if has_trait(&"more") else CARE_SHARE


## A run left and taken up again finds the wound and the wait as they were.
func _keep_care(p: Player) -> void:
	p.keep(&"medic_lost", func() -> float: return _lost, func(v: float) -> void: _lost = maxf(v, 0.0))
	p.keep(&"medic_wait", func() -> float: return _wait, func(v: float) -> void: _wait = clampf(v, 0.0, care_wait()))


## 1 = nothing to treat, else how far the wait has run.
func _care_fill() -> float:
	if _wait <= 0.0:
		return 1.0
	return clampf(1.0 - _wait / care_wait(), 0.0, 0.99)


func _on_pre_hurt(_h: Hit) -> void:
	if G.player != null:
		_hp_was = G.player.hp


## What the hit really took (a shield may have eaten part of it) goes on the list, and the wait starts again.
func _on_hurt(_h: Hit) -> void:
	var p := G.player
	if p == null:
		return
	var took := minf(_hp_was - p.hp, _hp_was)
	if took <= 0.0:
		return
	_lost += took
	_wait = care_wait()
	p.set_buff(&"medic_care", "치", _wait)
	_set_hurry(p, true)


func _tick_care(p: Player, dt: float) -> void:
	_pop = maxf(0.0, _pop - dt / 0.25)
	if _wait <= 0.0 or p.dead:
		return
	if not _hurry and has_trait(&"hurry"):
		_set_hurry(p, true)
	_wait -= dt
	if _wait <= 0.0:
		_treat(p)


func _treat(p: Player) -> void:
	_wait = 0.0
	var got := p.heal(_lost * care_share(), false)
	_lost = 0.0
	_pop = 1.0
	p.clear_buff(&"medic_care")
	_set_hurry(p, false)
	_fx_treat(p, got)
	if has_trait(&"shove"):
		_shove(p)


## 전용 급한 손: faster hands while the treatment is on its way.
func _set_hurry(p: Player, on: bool) -> void:
	if on and has_trait(&"hurry"):
		if not _hurry:
			_hurry = true
			p.stats.add(&"medic_hurry", &"aspd", TR_HURRY, "buff")
	elif not on and _hurry:
		_hurry = false
		p.stats.remove(&"medic_hurry")


## 전용 치료하고 밀치기.
func _shove(p: Player) -> void:
	var r := TR_PUSH_R * p.area()
	for e: Enemy in p.world.enemies_in_circle(p.position, r):
		if e.is_boss or e.armored():
			continue
		e.knockback(e.position - p.position, TR_PUSH_KNOCK * (0.5 if e.is_elite else 1.0))
	_fx_shove(p, r)


# --- poison -----------------------------------------------------------------------------------------------------

func poison_dur() -> float:
	return POISON_DUR + (TR_LAST if has_trait(&"last") else 0.0)


func _poison(e: Enemy) -> void:
	if e == null or e.dead or not e.targetable:
		return
	var dur := poison_dur()
	e.add_stack(POISON, 1, 1, dur)
	e.add_slow(1.0 - POISON_SLOW, dur)
	_fx_poison(e)


func _tick_poison(p: Player, dt: float) -> void:
	_poison_t -= dt
	if _poison_t > 0.0:
		return
	_poison_t += POISON_TICK
	if _poison_t <= 0.0:
		_poison_t = POISON_TICK
	_scratch.clear()
	for e: Enemy in p.world.enemies:
		if not e.dead and e.stack_n(POISON) > 0:
			_scratch.append(e)
	if _scratch.is_empty():
		return
	for e: Enemy in _scratch:
		if not is_instance_valid(e) or e.dead:
			continue
		var h := Hit.make(&"proc", POISON_MULT, &"proc").with_tag(POISON).with_knock(0.0).with_origin(p.position)
		h.silent = true
		h.no_flinch = true
		h.can_crit = false
		h.melee = false
		_fx_poison_tick(e)
		p.world.hit_one(e, h)
	_scratch.clear()


## 전용 옮는 독: it goes over to the nearest one that has none yet.
func _on_kill(_h: Hit, e: Enemy) -> void:
	if not has_trait(&"spread") or e.stack_n(POISON) <= 0 or G.world == null:
		return
	var best: Enemy = null
	var bd := TR_SPREAD_R
	for o: Enemy in G.world.enemies:
		if o == e or o.dead or not o.targetable or o.stack_n(POISON) > 0:
			continue
		var d := o.position.distance_to(e.position) - o.radius
		if d < bd:
			bd = d
			best = o
	if best != null:
		_fx_spread(e, best)
		_poison(best)


# --- basics ---------------------------------------------------------------------------------------------------

func _reach(step: int) -> float:
	return REACH[step] * (1.12 if awakened else 1.0)


## Half the angle of a jab (degrees): two needles side by side cover more.
func _half(step: int) -> float:
	return HALF[step] * (1.15 if awakened else 1.0)


func _jab_hit(p: Player) -> void:
	_fx_jab(p, _reach(0) * p.area())
	p.melee(Hit.make(&"basic", MULT[0], &"light").with_tag(&"medic_1").with_knock(KNOCK[0]), _reach(0), _half(0))


func _rise_hit(p: Player) -> void:
	_fx_rise(p, _reach(1) * p.area())
	p.melee(Hit.make(&"basic", MULT[1], &"medium").with_tag(&"medic_2").with_knock(KNOCK[1], 34.0), _reach(1), _half(1))


## The needle is up: a few drops off its point.
func _push_ready(p: Player) -> void:
	_fx_ready(p)


func _push_hit(p: Player) -> void:
	var far := _reach(2) * p.area()
	var b := p.position + p.aim * far
	var w := PUSH_W * p.area() * (1.15 if awakened else 1.0)
	_fx_push(p, far)
	var h := Hit.make(&"basic", MULT[2], &"heavy").with_tag(&"medic_3").with_knock(KNOCK[2]).with_origin(p.position).with_dir(p.aim)
	h.swing_id = p.begin_swing(&"medic_3")
	var list := p.world.enemies_in_capsule(p.position, b, w)
	p.world.strike_list(list, h)
	for e: Enemy in list:
		_poison(e)
	if awakened and not list.is_empty():
		_cloud(p, list)


## Awakened: it splashes everyone round the first one on the line: a small hit, and poison.
func _cloud(p: Player, list: Array[Enemy]) -> void:
	var at: Enemy = null
	var bd := INF
	for e: Enemy in list:
		var d := e.position.distance_squared_to(p.position)
		if d < bd:
			bd = d
			at = e
	var r := POISON_R * p.area()
	_fx_cloud(at.position, r)
	var round_it: Array[Enemy] = []
	for e: Enemy in p.world.enemies_in_circle(at.position, r):
		if not e in list:
			round_it.append(e)
	if round_it.is_empty():
		return
	p.world.strike_list(round_it, Hit.make(&"proc", CLOUD_MULT, &"proc").with_tag(&"medic_splash").with_knock(14.0).with_origin(at.position).with_accent(Pal.MEDIC))
	for e: Enemy in round_it:
		_poison(e)


## The plunger is home.
func _push_in(_p: Player) -> void:
	Sfx.play(&"orb_pickup", 0.4, 0.7)


# --- 약병 던지기 -------------------------------------------------------------------------------------------------

## The one with the most others round it, within reach (a tie goes to the nearest). `away`: only bodies at
## least SK2_APART from every spot taken already.
func _thickest(p: Player, reach: float, away: PackedVector2Array) -> Enemy:
	var best: Enemy = null
	var best_n := -1
	var best_d := INF
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var d := e.position.distance_to(p.position)
		if d - e.radius > reach:
			continue
		var clear := true
		for v in away:
			if v.distance_to(e.position) < SK2_APART:
				clear = false
				break
		if not clear:
			continue
		var n := 0
		for o: Enemy in p.world.enemies:
			if not o.dead and o.targetable and o.position.distance_to(e.position) <= SK_CLUSTER:
				n += 1
		if n > best_n or (n == best_n and d < best_d):
			best = e
			best_n = n
			best_d = d
	return best


func _find_spot(p: Player) -> void:
	_to_e = _thickest(p, SK_RANGE, PackedVector2Array())
	if _to_e != null:
		_to = _to_e.position
	else:
		var dir := Pad.stick.normalized() if Pad.stick.length() > 0.5 else Vector2(p.facing, 0.0)
		_to = Mx.clamp_to_rect(p.position + dir * SK_AHEAD, Cfg.ARENA, Cfg.ARENA_PAD)
	var v := _to - p.position
	p.aim = v.normalized() if v.length() > 8.0 else Vector2(p.facing, 0.0)
	p.face_dir(p.aim)


func _throw_start(p: Player) -> void:
	_find_spot(p)
	_in_hand = true
	Sfx.play(&"sheathe", 0.6, 1.3)


func _throw_end(_p: Player, _interrupted: bool) -> void:
	_in_hand = false


func _throw_go(p: Player) -> void:
	_in_hand = false
	if _to_e == null or not is_instance_valid(_to_e) or _to_e.dead:
		_to_e = _thickest(p, SK_RANGE, PackedVector2Array())
	if _to_e != null:
		_to = _to_e.position
	_lob(p, _to, _to_e, SK_FLY, SK_APEX, SK2_MULT if awakened else SK_MULT, &"skill", p.cast_id)
	if not awakened:
		return
	# two more: to the next groups, or beside the first when there are none
	var spots := PackedVector2Array([_to])
	var side := (_to - p.position).normalized().orthogonal()
	for i in 2:
		var e := _thickest(p, SK_RANGE, spots)
		var at := e.position if e != null else Mx.clamp_to_rect(_to + side * (SK2_APART if i == 0 else -SK2_APART), Cfg.ARENA, Cfg.ARENA_PAD)
		spots.append(at)
		_lob(p, at, e, SK_FLY + 0.07 * float(i + 1), SK_APEX + 26.0 * float(i + 1), SK2_MULT, &"skill", p.cast_id)


func _lob(p: Player, to: Vector2, follow: Enemy, sec: float, apex: float, mult: float, src: StringName, cast: int) -> void:
	var b: Node2D = Bottle.new()
	var hand := p.j.p[Rig.J_HA_B]
	b.position = Mx.clamp_to_rect(p.position + Vector2(hand.x * p.facing, 0.0), Cfg.ARENA, 4.0)
	b.set(&"start_h", -hand.y)
	b.set(&"on_land", _burst.bind(p, mult, src, cast))
	p.world.add_extra(b)
	b.call(&"lob", to, follow, sec, apex)


func _burst(at: Vector2, p: Player, mult: float, src: StringName, cast: int) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var r := SK_R * p.area()
	_fx_burst(at, r)
	var list := p.world.enemies_in_circle(at, r)
	if list.is_empty():
		return
	var h := Hit.make(src, mult, &"skill").with_tag(&"medic_bottle").with_knock(50.0).with_origin(at).with_accent(Pal.MEDIC).as_explosion()
	h.cast_id = cast
	p.world.strike_list(list, h)
	for e: Enemy in list:
		_dose(e)


## What the medicine does to a body: it takes more damage and walks slower.
func _dose(e: Enemy) -> void:
	if e.dead or not e.targetable:
		return
	e.add_vuln(DOSE, DOSE_VULN, DOSE_DUR)
	e.add_slow(1.0 - DOSE_SLOW, DOSE_DUR)
	e.add_stack(DOSE, 1, 1, DOSE_DUR)
	if has_trait(&"taint"):
		_poison(e)
	if has_trait(&"weak") and not e in _weak:
		_weak.append(e)
		_scale_dmg(e, 1.0 - TR_WEAK)


## 전용 힘 빠지는 약: a body under the medicine hits softer, the blow it is already winding up included.
func _scale_dmg(e: Enemy, k: float) -> void:
	e.dmg *= k
	for t in e.telegraphs:
		if is_instance_valid(t):
			t.amount *= k


func _tick_weak() -> void:
	for i in range(_weak.size() - 1, -1, -1):
		var e: Variant = _weak[i]
		if not is_instance_valid(e) or e.dead:
			_weak.remove_at(i)
		elif e.stack_n(DOSE) <= 0:
			_scale_dmg(e, 1.0 / (1.0 - TR_WEAK))
			_weak.remove_at(i)


func _on_stage(_stage: int) -> void:
	_weak.clear()
	_to_e = null
	_in_hand = false


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	var s := p.stats
	s.add_base(&"max_hp", 50.0)
	s.add_base(&"atk", float(s.base[&"atk"]) * 0.25)
	s.add_base(&"aspd", 0.10)
	p.refresh_stats()
	p.heal(p.max_hp * 0.4, false)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"medic_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_DOWN, "fn": _cine_down}, {"t": CINE_T_GROW - 0.02, "fn": _cine_grow},
			{"t": CINE_T_RAISE, "fn": _cine_raise}, {"t": CINE_T_RAISE + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_down(p: Player) -> void:
	Sfx.play(&"hit_heavy", 0.6)
	G.haptic(2)
	_fx_cine_down(p)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_wind_v = 9.0
	_pop = 1.0
	Sfx.play(&"shield_up", 1.0, 1.1)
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
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"medic_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.MEDIC)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 구급대장", Pal.MEDIC, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"more", "name": "꼼꼼한 치료", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "받은 피해를 50% 대신 70% 되찾는다",
			"detail": "응급 치료가 되면 받은 피해의 50%가 아니라 70%가 체력으로 돌아온다.",
		},
		{
			"id": &"fast", "name": "빠른 치료", "group": "방", "build": "특성", "rarity": Rarity.RARE,
			"desc": "3초만 안 맞아도 치료가 된다",
			"detail": "응급 치료까지 맞지 않고 버텨야 하는 시간이 4초에서 3초로 준다.",
		},
		{
			"id": &"shove", "name": "치료하고 밀치기", "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "치료가 되는 순간 주변 적을 밀어낸다",
			"detail": "응급 치료가 될 때 130 거리 안의 적을 120만큼 민다. 정예는 절반, 보스는 안 밀린다.",
		},
		{
			"id": &"hurry", "name": "급한 손", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "치료를 기다릴 때 공격 속도 +20%",
			"detail": "맞은 뒤 응급 치료가 될 때까지 공격 속도가 20% 빨라진다.",
		},
		{
			"id": &"spread", "name": "옮는 독", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "중독된 적이 죽으면 독이 옮겨 간다",
			"detail": "독에 걸린 적이 쓰러지면 260 거리 안의 가장 가까운 적이 4초 동안 독에 걸린다.",
		},
		{
			"id": &"last", "name": "오래가는 독", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "독이 4초 대신 6초 동안 간다",
			"detail": "독의 피해와 느려짐이 4초가 아니라 6초 동안 이어진다.",
		},
		{
			"id": &"taint", "name": "독 탄 약병", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "약병에 맞은 적도 4초 동안 독에 걸린다",
			"detail": "약병에 맞은 적도 4초 동안 0.5초마다 10% 피해를 받고 25% 느려진다.",
		},
		{
			"id": &"weak", "name": "힘 빠지는 약", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "약병에 맞은 적의 공격이 15% 약해진다",
			"detail": "약병에 맞은 적이 주는 피해가 4초 동안 15% 줄어든다. 보스도 약해진다.",
		},
	]


func on_trait(_p: Player, trait_id: StringName) -> void:
	# every one of them is read with has_trait() where its rule applies; the shorter wait also counts for
	# the one that is running
	if trait_id == &"fast" and _wait > 0.0:
		_wait = maxf(_wait - TR_FAST, 0.05)


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"care", "kind": "trait", "name": "응급 치료", "desc": "5초 안 맞으면 받은 피해 25% 회복",
			"detail": "맞은 뒤 5초 동안 더 맞지 않으면 그때까지 받은 피해의 25%를 되찾는다.",
			"apply": func(p: Player) -> void: _legacy(p, &"care"),
		},
		{
			"id": &"poison", "kind": "basic", "name": "독 묻히기", "desc": "평타 4번마다 맞은 적이 독에 걸린다",
			"detail": "네 번째 평타에 맞은 적이 4초 동안 0.5초마다 10% 피해를 받고 25% 느려진다.",
			"apply": func(p: Player) -> void: _legacy(p, &"poison"),
		},
		{
			"id": &"bottle", "kind": "skill", "name": "약병 던지기", "desc": "약병이 터져 160%, 쿨 12초",
			"detail": "약병이 터져 160% 피해를 준다. 맞은 적은 4초 동안 피해를 15% 더 받고 30% 느려진다.",
			"apply": func(p: Player) -> void: _legacy(p, &"bottle"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the state. The sub-job
## instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"medic_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"medic_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	match which:
		&"care":
			_leg_care = true
			_lost = 0.0
			_wait = 0.0
			p.off_owner(&"legacy_medic_care")
			p.on(&"pre_hurt", _on_pre_hurt, &"legacy_medic_care")
			p.on(&"hurt", _on_hurt, &"legacy_medic_care")
			p.on(&"update", _leg_care_update, &"legacy_medic_care")
			p.on(&"draw_world", _draw_wait, &"legacy_medic_care")
			_keep_care(p)
		&"poison":
			_leg_n = 0
			_leg_swing_id = 0
			p.off_owner(&"legacy_medic_poison")
			p.on(&"basic_swing", _leg_swing, &"legacy_medic_poison")
			p.on(&"basic_hit", _leg_hit, &"legacy_medic_poison")
			p.on(&"update", _leg_poison_update, &"legacy_medic_poison")
		&"bottle":
			p.set_sub_skill("약병 던지기", LEG_SK_CD, _leg_cast, &"sub_medic_bottle")


func _leg_care_update(dt: float) -> void:
	if G.player != null:
		_tick_care(G.player, dt)


func _leg_poison_update(dt: float) -> void:
	if G.player != null and not G.player.dead:
		_tick_poison(G.player, dt)


## Every fourth swing is a poisoned one: whatever that swing hits.
func _leg_swing(swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n >= LEG_POISON_EVERY:
		_leg_n = 0
		_leg_swing_id = swing_id             # kept until the next one: an arrow of it may still be on its way


func _leg_hit(h: Hit, e: Enemy) -> void:
	if _leg_swing_id != 0 and h.swing_id == _leg_swing_id and not h.echo:
		_poison(e)


func _leg_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, SK_RANGE) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"torso": 6, "squash": -0.08, "legF": 34, "kneeF": 32, "legB": -30, "kneeB": 2, "armB": 40, "elbowB": 60}},
			{"t": 0.26, "p": {"torso": -22, "spine": -16, "twist": 8, "squash": -0.10, "rootX": -12, "head": 13, "legF": 46, "kneeF": 2, "legB": -12, "kneeB": 46, "armB": 200, "elbowB": 62}, "e": "out_quad"},
			{"t": 0.34, "p": {"torso": -26, "spine": -19, "twist": 9, "squash": -0.12, "rootX": -14, "head": 16, "legF": 48, "kneeF": 2, "legB": -12, "kneeB": 49, "armB": 210, "elbowB": 64}},
			{"t": LEG_SK_T, "p": {"torso": 32, "spine": 17, "twist": -11, "squash": -0.06, "rootX": 14, "head": -15, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "armB": 112, "elbowB": 6, "strAB": 0.14}, "e": "in_cubic", "smear": 1},
			{"t": 0.54, "p": {"torso": 38, "spine": 19, "twist": -12, "squash": -0.09, "rootX": 15, "head": -19, "legF": 60, "kneeF": 46, "legB": -47, "kneeB": 0, "armB": 62, "elbowB": 6}, "e": "out_quad"},
			{"t": 0.72, "p": {"torso": 20, "spine": 8, "twist": -5, "rootX": 9, "head": -6, "legF": 46, "kneeF": 42, "legB": -36, "kneeB": 0, "armB": 30, "elbowB": 30}, "e": "out_back"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"medic_sub_bottle", "kind": &"sub", "dur": LEG_SK_DUR, "aspd": false, "clip": _leg_clip, "move": 0.35, "legs": false, "plant": true,
		"aim": "keep", "aim_pose": 0.0, "cancel": 0.68, "on_start": _throw_start, "on_end": _throw_end,
		"events": [{"t": LEG_SK_T - 0.04, "fn": _snd_throw}, {"t": LEG_SK_T, "fn": _leg_go}],
	}


func _leg_go(p: Player) -> void:
	_in_hand = false
	if _to_e == null or not is_instance_valid(_to_e) or _to_e.dead:
		_to_e = _thickest(p, SK_RANGE, PackedVector2Array())
	if _to_e != null:
		_to = _to_e.position
	_lob(p, _to, _to_e, SK_FLY, SK_APEX, LEG_SK_MULT, &"sub", p.cast_id)


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_jab(p: Player) -> void:
	Sfx.play(&"thrust", 0.75, 1.12 + 0.1 * float(p.combo_step % 2))


func _snd_push(_p: Player) -> void:
	Sfx.play(&"thrust", 1.0, 0.78)
	Sfx.play(&"swing_heavy", 0.5, 1.2)


func _snd_throw(_p: Player) -> void:
	Sfx.play(&"swing", 0.9, 0.9)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	var f := win_frac(ci)
	Look.syringe(ci, j, _awake(), f > 0.1 and f < 0.92)
	if hero and _in_hand:
		_draw_in_hand(ci, j)
	var fill := _care_fill() if hero else 1.0
	Look.cap(ci, j, _awake(), fill, _wind + 0.06 * sin(G.t * 14.0) * absf(_wind) if hero else 0.0)
	if f > W_FLICK:
		_draw_drop(ci, j, f)


func draw_world(ci: CanvasItem, _p: Player) -> void:
	_draw_wait(ci)


## The bottle in the hand that throws it: it lies along the forearm.
func _draw_in_hand(ci: CanvasItem, j: Rig.Joints) -> void:
	var h := j.p[Rig.J_HA_B]
	var d := (h - j.p[Rig.J_EL_B]).normalized()
	Look.bottle(ci, h + d * 9.0 * j.s, d, 0.92 * j.s, 2.6 * j.s)


## While he waits for the treatment: a small plus over his head, an outline that fills from below.
func _draw_wait(ci: CanvasItem) -> void:
	var p := G.player
	if _wait <= 0.0 or p == null or p.dead:
		return
	var at := p.j.p[Rig.J_HEAD]
	Look.plus(ci, Vector2(at.x * p.facing, at.y - 40.0), Vector2.RIGHT, 9.0, _care_fill())


## On another main job: a small white bag with the plus on his hip.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
	var c := j.p[Rig.J_HIP] + Vector2(-7.0, 1.0) * j.s
	Look.bag(ci, c, Vector2(ax.x * 0.4, 1.0).normalized(), 0.86 * j.s, 1.0)
	if _is_hero(ci, j):
		var host: Object = G.player.vars.get(&"medic_legacy", null)
		if host != null and is_instance_valid(host) and bool(host.get(&"_in_hand")):
			_draw_in_hand(ci, j)


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

## The point of the needle right now, in the world.
func _tip_at(p: Player) -> Vector2:
	var h := p.j.p[Rig.J_HA_F]
	var v := h - p.j.p[Rig.J_HA_B]
	var d := v.normalized() if v.length() > 4.0 else p.j.weapon_dir(true)
	return p.to_world(h + d * Look.NEEDLE_END * p.j.s * (Look.AWAKE_K if _awake() else 1.0))


## A straight streak along the needle: from `back` px behind its point to where the blow reaches, with a
## splash of `drops` where it ends. It hangs on the needle as it is drawn: when the blow counts the pose is
## still one step behind, and a streak laid down there would lie over his face.
func _streak(p: Player, reach: float, back: float, w: float, life: float, drops: int = 0) -> void:
	var d := p.aim
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p):
			return
		var tip := _tip_at(p)
		var a := tip - d * back
		var b := tip + d * maxf(reach - (tip - p.position).dot(d), 22.0)
		var head := a.lerp(b, lerpf(0.5, 1.0, minf(1.0, t / 0.2)))
		var wide := w * (1.0 - 0.6 * t)
		Ink.taper(ci, a.lerp(head, t * t), head, wide * 0.3, wide, Pal.MEDIC)
		var k := 1.0 - (1.0 - t) * (1.0 - t)
		for i in drops:
			var s := float(i) - 0.5 * float(drops - 1)
			var dv := (d + d.orthogonal() * s * 0.34).normalized()
			Look.drop(ci, b + dv * (34.0 - 5.0 * absf(s)) * k, -dv, 5.4 * (1.0 - 0.75 * t)), life)


## 1. One flat streak past the needle.
func _fx_jab(p: Player, reach: float) -> void:
	_streak(p, reach, 46.0, 17.0, 0.13)


## 2. A narrow crescent that goes up with the needle.
func _fx_rise(p: Player, reach: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -40.0), p.aim.angle() - 0.10 * float(p.facing), reach * 0.98, 152.0,
		{"col": Pal.MEDIC, "thick": 17.0, "life": 0.15, "sweep": -float(p.facing), "squash": 0.9, "follow": p})
	G.fx.dust(p.position, 3, 90.0)


## 3. The beat before the push: three drops off the needle.
func _fx_ready(p: Player) -> void:
	var at := _tip_at(p)
	var f := float(p.facing)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		for i in 3:
			var x := (float(i) - 0.7) * 9.0 * f
			var c := at + Vector2(x * (0.4 + t), -26.0 * t * (1.0 - 0.2 * float(i)) + 34.0 * t * t)
			Look.drop(ci, c, Vector2.DOWN, 4.4 * (1.0 - 0.6 * t)), 0.15)


## ... and the push: a long streak through the whole line, a splash of drops where it ends.
func _fx_push(p: Player, reach: float) -> void:
	_streak(p, reach, 40.0, 30.0, 0.18, 5)
	G.fx.dust(p.position - p.aim * 16.0, 4, 120.0)


## Awakened: the medicine splashes round the one it went into, on the floor behind the bodies.
func _fx_cloud(at: Vector2, r: float) -> void:
	var turn := at.x * 0.01
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := 1.0 - pow(1.0 - minf(1.0, t / 0.6), 3.0)
		Look.splash(ci, at, lerpf(r * 0.35, r, k), turn, 6.0 * (1.0 - smoothstep(0.6, 1.0, t)), Pal.MEDIC), 0.24, true)


## Poison has gone in: a drop over the body.
func _fx_poison(e: Enemy) -> void:
	G.fx.sparks(e.chest(), Vector2.UP, 3, Pal.MEDIC, 260.0, 1.2, 0.16, 3.2)


## Every tick lets one small drop go.
func _fx_poison_tick(e: Enemy) -> void:
	var at := e.chest() + Vector2(float((e.seed_id * 7 + int(G.t * 2.0) * 5) % 19) - 9.0, -8.0)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		Look.drop(ci, at + Vector2(0.0, -16.0 * t), Vector2.DOWN, 4.6 * (1.0 - t * t)), 0.34)


## It goes over: a short arc of drops from the dead one to the next.
func _fx_spread(e: Enemy, to: Enemy) -> void:
	var a := e.chest()
	var b := to.chest()
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		for i in 3:
			var u := clampf(t * 1.35 - 0.12 * float(i), 0.0, 1.0)
			if u <= 0.0 or u >= 1.0:
				continue
			var c := a.lerp(b, u) + Vector2(0.0, -44.0 * 4.0 * u * (1.0 - u))
			Look.drop(ci, c, (a - b).normalized(), 6.4 - 1.4 * float(i)), 0.26)


## The bottle bursts: the outline of the splash, drops thrown over its edge, the glass in two strokes.
func _fx_burst(at: Vector2, r: float) -> void:
	var turn := at.x * 0.013
	Sfx.play(&"shield_break", 0.8, 1.35)
	Sfx.play(&"hit_heavy", 0.5, 1.3)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := 1.0 - pow(1.0 - minf(1.0, t / 0.45), 3.0)
		var fade := 1.0 - smoothstep(0.62, 1.0, t)
		Look.splash(ci, at, lerpf(r * 0.3, r, k), turn, 10.0 * fade, Pal.MEDIC), 0.3, true)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := 1.0 - (1.0 - t) * (1.0 - t)
		for i in 7:
			var dv := Vector2.from_angle(turn + float(i) * TAU / 7.0 + 0.2 * sin(float(i) * 2.4))
			var far := r * (0.72 + 0.22 * sin(float(i) * 1.9))
			var up := -46.0 * 4.0 * k * (1.0 - k) * (0.7 + 0.3 * sin(float(i)))
			Look.drop(ci, at + dv * lerpf(r * 0.2, far, k) + Vector2(0.0, up - 12.0 * (1.0 - k)), -dv, 7.0 * (1.0 - 0.7 * t * t)), 0.32)
	G.fx.kick(Vector2.DOWN, 5.0)
	G.fx.shake(0.22)
	G.haptic(1)


## The treatment works: one plus that pops over him, and what it gave back.
func _fx_treat(p: Player, got: float) -> void:
	Sfx.play(&"heal", 0.8, 1.1)
	var y := -p.body_h - 26.0
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p):
			return
		var k := 1.35 - 0.35 * minf(1.0, t / 0.25) if t < 0.7 else lerpf(1.0, 0.0, (t - 0.7) / 0.3)
		Look.plus(ci, p.position + Vector2(-20.0, y - 14.0 * t), Vector2.RIGHT, 13.0 * k, 1.0, 2.6 if k > 0.4 else 0.0), 0.5)
	if got >= 1.0:
		G.fx.text(p.position + Vector2(16.0, y), "+%d" % int(round(got)), Pal.MEDIC, 28, 0.7)


func _fx_shove(p: Player, r: float) -> void:
	G.fx.ring(p.position, r * 0.3, r, 0.2, Pal.MEDIC, 8.0, 1.0)
	G.fx.dust(p.position, 6, 170.0)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	G.fx.ring(p.position, 160.0, 24.0, 0.25, Pal.MEDIC, 5.0)


func _fx_cine_down(p: Player) -> void:
	G.fx.ring(p.position, 12.0, 130.0, 0.26, Pal.MEDIC, 7.0, 0.3)   # flat: it stays under his face
	G.fx.dust(p.position, 6, 150.0)
	G.fx.shake(0.35)


func _fx_cine_grow(p: Player) -> void:
	var at := p.to_world(p.j.p[Rig.J_HA_F]) + Vector2(0.0, -24.0)
	G.fx.burst(at, 60.0, Pal.MEDIC, Pal.LIGHT, 0.16)
	G.fx.sparks(at, Vector2.UP, 8, Pal.MEDIC, 420.0, 1.6, 0.26, 4.0)


## Up it goes: two jets of medicine shoot from the needles and fall round him.
func _fx_cine_raise(p: Player) -> void:
	var top := _tip_at(p)
	G.fx.base_zoom = 1.0
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		for i in 11:
			var s := (float(i) - 5.0) / 5.0
			var u := clampf(t * 1.2 - 0.04 * float(i % 3), 0.0, 1.0)
			if u <= 0.0 or u >= 1.0:
				continue
			var c := top + Vector2(s * 190.0 * u, -230.0 * u * (1.0 - 0.32 * absf(s)) + 300.0 * u * u)
			var v := Vector2(s * 190.0, -230.0 * (1.0 - 0.32 * absf(s)) + 600.0 * u)
			Look.drop(ci, c, v.normalized(), 9.0 * (1.0 - 0.6 * u), Pal.MEDIC, 2.4 if i % 2 == 0 else 0.0), 0.6)
	G.fx.ring(p.position, 30.0, 560.0, 0.34, Pal.MEDIC, 12.0, 1.0)
	G.fx.ring(p.position, 20.0, 380.0, 0.4, Pal.DARK, 6.0, 1.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
