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
const MULT: Array[float] = [0.95, 1.1, 1.55]
const KNOCK: Array[float] = [32.0, 24.0, 64.0]     # a long needle keeps them off him
const PUSH_W := 38.0              # half the width of the line the deep push runs through

# --- poison ---
const POISON := &"medic_poison"
const POISON_DUR := 4.0
const POISON_TICK := 0.5
const POISON_MULT := 0.13         # × ATK a tick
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
const TR_PUSH_KNOCK := 110.0         # (comes to 120 px on the floor)
const TR_SPREAD_R := 260.0
const TR_LAST := 3.0
const TR_LAST_K := 2.0             # ... and every tick is that much stronger
const TR_TAINT := 0.4              # the bottle on somebody who is poisoned already
const TR_WEAK := 0.15
const TR_HURRY := 0.20

# --- handed down to another job ---
const LEG_CARE_WAIT := 5.0
const LEG_CARE_SHARE := 0.25
const LEG_POISON_EVERY := 3
const LEG_SK_MULT := 2.4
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
## He hurries on quick short steps, bobbing over them.
const STEP_K := 1.32
static var RUN_M: Dictionary = Rig.run_style({"lean": 9.0, "arm_swing": 6.0, "elbow": 40.0, "knee": 38.0, "bob": 3.3, "sink": 1.6, "spine": 5.0,
	"sq": 0.045, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})
## Where he carries it on the run: upright against his shoulder, both hands round it, out of harm's way.
const CARRY: Array[float] = [24.0, 5.0, 160.0, 21.0]

static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 15, "spine": 9, "head": -9, "rootY": 2, "squash": -0.10}},
	{"t": 0.4, "p": {"torso": 9, "spine": 5, "head": -5, "rootY": 1, "squash": 0.02}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## He does not skid: two little steps, left and right, and he stands. The chest comes last.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -9, "spine": -5, "head": 3, "rootX": -7, "legF": 13, "kneeF": 6, "legB": -4, "kneeB": 26, "squash": -0.05}},
	{"t": 0.16, "p": {"torso": -5, "spine": -3, "head": 2, "rootX": -5, "legF": 34, "kneeF": 80, "legB": -2, "kneeB": 4, "squash": 0.04}, "e": "out_quad"},
	{"t": 0.34, "p": {"torso": 5, "spine": 2, "head": -2, "rootX": -1, "rootY": 1, "legF": 2, "kneeF": 4, "legB": 0, "kneeB": 6, "squash": -0.07}, "e": "in_quad"},
	{"t": 0.50, "p": {"torso": 7, "spine": 4, "head": -4, "rootX": 1, "legF": -4, "kneeF": 2, "legB": 36, "kneeB": 80, "squash": 0.04}, "e": "out_quad"},
	{"t": 0.68, "p": {"torso": 4, "spine": 5, "head": -3, "rootX": 1, "rootY": 1, "legF": 0, "kneeF": 5, "legB": 1, "kneeB": 5, "squash": -0.07}, "e": "in_quad"},
	{"t": 0.84, "p": {"torso": -3, "spine": -2, "head": 3, "rootX": -1, "squash": 0.025}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -10, "spine": -7, "head": 8, "rootY": 2, "squash": 0.05}},
	{"t": 0.35, "p": {"torso": 10, "spine": 6, "head": -7, "rootY": 3, "squash": -0.09}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Struck: first the glass. He is thrown back and holds it out of the way over his head, then counts its cracks.
static var M_HURT_B: Array = Rig.clip(STANCE_M, [
	_k(0.0, [20, -16, 172, 20], {"torso": -20, "spine": -17, "head": -15, "rootX": -8, "legF": 46, "kneeF": 26, "legB": -20, "kneeB": 24, "squash": 0.03, "headSq": 0.09}),
	_k(0.20, [22, -20, 182, 20], {"torso": -25, "spine": -21, "head": -19, "rootX": -11, "legF": 54, "kneeF": 34, "legB": -17, "kneeB": 34, "squash": 0.0, "headSq": 0.05}, "out_quad"),
	_k(0.52, [25, 9, 154, 20], {"torso": 15, "spine": 19, "head": 10, "rootX": -3, "legF": 40, "kneeF": 50, "legB": -31, "kneeB": 14, "squash": -0.15}, "in_quad"),
	_k(0.74, [27, 7, 148, 21], {"torso": 9, "spine": 12, "head": 9, "rootX": -1, "legF": 32, "kneeF": 32, "legB": -25, "kneeB": 9, "squash": -0.06}, "in_out_sine"),
	_k(1.0, GRIP0, {}, "in_out_sine"),
], {"lag": {"head": 0.04}})
## From behind: he runs into his own steps, the syringe stretched out ahead of him like a full cup.
static var M_HURT_F: Array = Rig.clip(STANCE_M, [
	_k(0.0, [36, 0, 128, 20], {"torso": 22, "spine": -12, "head": -22, "rootX": 7, "legF": 40, "kneeF": 34, "legB": -34, "kneeB": 16, "squash": 0.02, "headSq": 0.09}),
	_k(0.20, [40, -6, 140, 20], {"torso": 30, "spine": -8, "head": -28, "rootX": 11, "legF": 56, "kneeF": 60, "legB": -42, "kneeB": 8, "squash": -0.02, "headSq": 0.05}, "out_quad"),
	_k(0.46, [37, 2, 126, 20], {"torso": 32, "spine": 14, "head": -16, "rootX": 9, "legF": 52, "kneeF": 62, "legB": -38, "kneeB": 4, "squash": -0.16}, "in_quad"),
	_k(0.72, [27, 4, 144, 21], {"torso": -4, "spine": -4, "head": 2, "rootX": 2, "legF": 26, "kneeF": 14, "legB": -22, "kneeB": 8, "squash": 0.04}, "out_quad"),
	_k(1.0, GRIP0, {}, "in_out_sine"),
], {"lag": {"head": 0.04}})

## The opening: bent over it he looks along the barrel, like a man taking aim; snaps it upright and drives the air out
## of it, one thin jet; and he is ready.
const OP_UP := 0.36
const OP_JET := 0.47
const OP_SET := 0.80
static var C_OPEN: Array = Rig.clip(STANCE_M, [
	_k(0.0, [39, -3, 98, 25], {"torso": 13, "spine": 9, "head": 7, "rootX": -4, "legF": 40, "kneeF": 42, "legB": -30, "kneeB": 14, "squash": -0.09}),
	_k(0.18, [37, -4, 97, 27], {"torso": 16, "spine": 11, "head": 9, "rootX": -5, "legF": 43, "kneeF": 48, "legB": -30, "kneeB": 18, "squash": -0.12}, "in_out_sine"),
	_k(0.27, [30, 10, 84, 27], {"torso": 18, "spine": 13, "head": 3, "rootX": -4, "legF": 44, "kneeF": 52, "legB": -31, "kneeB": 20, "squash": -0.15}, "out_quad"),
	_k(OP_UP, [30, -15, 166, 27], {"torso": -9, "spine": -10, "head": -7, "rootX": -1, "legF": 24, "kneeF": 2, "legB": -21, "kneeB": 2, "squash": 0.09}, "in_cubic", 1),
	_k(OP_JET - 0.04, [30, -13, 170, 27], {"torso": -8, "spine": -9, "head": -8, "rootX": -1, "legF": 24, "kneeF": 3, "legB": -21, "kneeB": 3, "squash": 0.04}, "out_quad"),
	_k(OP_JET, [30, -10, 170, 12], {"torso": -5, "spine": -8, "head": -9, "rootX": -1, "legF": 25, "kneeF": 7, "legB": -21, "kneeB": 5, "squash": -0.04}, "in_quad"),
	_k(0.60, [30, -13, 168, 12], {"torso": -8, "spine": -9, "head": -13, "rootX": -1, "legF": 24, "kneeF": 3, "legB": -21, "kneeB": 3, "squash": 0.03}, "out_quad"),
	_k(0.72, [28, 5, 118, 20], {"torso": 0, "spine": -1, "head": -2, "rootX": 1, "legF": 42, "kneeF": 46, "legB": -18, "kneeB": 4, "squash": 0.02}, "in_out_sine"),
	_k(OP_SET, [31, 17, 88, 23], {"torso": 11, "spine": 8, "head": -2, "rootX": 2, "legF": 28, "kneeF": 22, "legB": -23, "kneeB": 12, "squash": -0.11}, "in_quad"),
	_k(1.0, GRIP0, {}, "out_back"),
], {"lag": {"head": 0.03}})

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

## The colour of his hits (Player.job_accent).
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
var _lobs: int = 0                    # how many he has thrown: each is another bottle (looks only)
var _to: Vector2 = Vector2.ZERO
var _to_e: Enemy = null
# the flap: 0 = hanging .. 1 = blown back, on a loose spring behind the speed of his head
var _wind: float = 0.0
var _wind_v: float = 0.0
var _head_x: float = 0.0

# the loose bandage behind him while he waits for the treatment: 0 = hanging .. 1 = streaming back
var _stream: float = 0.0
var _tail_p: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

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
	base_stats = {"max_hp": 112.0, "atk": 9.5, "aspd": 1.05, "move": 260.0, "def": 0.0, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "약병 던지기"
	skill_icon = &"medic_bottle"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 190.0
	engage_range = 122.0
	stance = STANCE_M
	run_style = RUN_M
	moves = {&"start": [M_START, 0.2], &"stop": [M_STOP, 0.46], &"turn": [M_TURN, 0.26], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.75, "accel": 1.2, "stop": 1.2}
	awake_gain = {"max_hp": 65.0, "atk": 0.25, "aspd": 0.10}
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
		"strikes": [SK_T],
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
	p.on(&"basic_hit", _on_basic_hit, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	_keep_care(p)
	p.keep_vars(&"medic_tick", self, [&"_poison_t"])
	p.keep(&"medic_weak", func() -> Array:
		return _weak.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead).map(func(e: Enemy) -> int: return FightSave.foe_num(e.get_instance_id())), func(list: Array) -> void:
		for i: Variant in list:
			var e := FightSave.foe(int(i))
			if e != null:
				_weak.append(e)
				_scale_dmg(e, 1.0 - TR_WEAK))


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_throw


func update(p: Player, dt: float) -> void:
	_tick_care(p, dt)
	_tick_poison(p, dt)
	_tick_weak()
	_stream = move_toward(_stream, clampf(p.vel.length() / 220.0, 0.0, 1.0), dt * 4.5)
	if _awake() and dt > 0.0:
		var x := p.position.x + p.j.p[Rig.J_HEAD].x * p.facing
		var ahead := clampf(maxf((x - _head_x) * float(p.facing), absf(p.vel.y) * 0.7 * dt) / dt / 260.0, -0.5, 1.2)
		_head_x = x
		_wind_v += ((ahead - _wind) * 110.0 - _wind_v * 12.0) * dt
		_wind = clampf(_wind + _wind_v * dt, -0.3, 1.25)


func win_clip() -> Dictionary:
	return win(&"medic_win", C_WIN, 0.75, [W_FLICK + 0.03, 0.82], {"events": [{"t": W_FLICK, "fn": _win_flick}]})


func open_clip() -> Dictionary:
	return open_move(&"medic_open", C_OPEN, 0.95, {"events": [{"t": OP_JET - 0.02, "fn": _open_jet}, {"t": OP_SET, "fn": _open_set}]})


func _open_jet(_p: Player) -> void:
	Sfx.play(&"orb_pickup", 0.35, 1.5)


func _open_set(_p: Player) -> void:
	Sfx.play(&"ui_tap", 0.3, 0.9)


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


static var STOP_U := PackedFloat32Array([0.0, 0.18, 0.5, 0.7, 0.86, 1.0])
static var STOP_K := PackedFloat32Array([1.0, 1.12, 0.6, -0.16, 0.05, 0.0])


## The syringe between its two places: 0 = ready in front of him, 1 = carried upright.
static func _between(out: PackedFloat32Array, k: float, dy: float = 0.0, turn: float = 0.0) -> void:
	_hold(out, lerpf(GRIP0[0], CARRY[0], k), lerpf(GRIP0[1], CARRY[1], k) + dy, lerpf(GRIP0[2], CARRY[2], k) + turn, lerpf(GRIP0[3], CARRY[3], k))


## How long he has been standing: a habit begins only when he has come to rest, never in the middle of a stop.
var _rest_from := -9.0
var _rest_last := -9.0
func _rested(p: Player, time: float) -> float:
	if p == null:
		return time                 # a picture on a card
	if p.stop_frac() >= 0.0 or absf(time - _rest_last) > 0.1:
		_rest_from = time
	_rest_last = time
	return time - _rest_from


## He breathes behind the syringe. Now and then he tips the needle up, reads the glass and taps the plunger; every
## other time he goes up on his toes instead and looks round for whoever needs him.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var st := p.stop_frac() if p != null else -1.0
	var rest := _rested(p, time)
	if st >= 0.0:
		# he has stopped: it comes down from his shoulder with the second step
		_between(out, Rig.keyed(STOP_U, STOP_K, st))
		return
	var late := sin(time * 2.5 - 0.9)
	var sway := sin(time * 0.83 + 0.4)
	var x := GRIP0[0] + sway * 1.2
	var y := GRIP0[1] - late * 1.4
	var line := GRIP0[2] + late * 2.0 + sway * 2.0
	var gap := GRIP0[3]
	var turn := fposmod(rest + 1.6, 8.4)
	var u := turn / 1.15
	if u < 1.0:
		var up := smoothstep(0.0, 0.26, u) * (1.0 - smoothstep(0.72, 1.0, u))
		var tap := smoothstep(0.38, 0.44, u) - smoothstep(0.44, 0.52, u) + smoothstep(0.56, 0.62, u) - smoothstep(0.62, 0.70, u)
		x += 5.0 * up
		y -= 14.0 * up - 2.5 * tap
		line += 66.0 * up + 5.0 * tap
		gap -= 8.0 * tap
		out[Rig.TORSO] += 5.0 * up
		out[Rig.SPINE] += 8.0 * up
		out[Rig.HEAD] += 7.0 * up - 4.0 * tap
	elif turn > 4.2 and turn < 5.5:
		u = (turn - 4.2) / 1.3
		var rise := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.76, 0.94, u))
		var look := sin(clampf((u - 0.16) / 0.62, 0.0, 1.0) * TAU)
		out[Rig.SQUASH] += 0.06 * rise - 0.05 * sin(PI * clampf((u - 0.82) / 0.18, 0.0, 1.0))
		out[Rig.TORSO] -= 5.0 * rise - 6.0 * look
		out[Rig.HEAD] -= 6.0 * rise - 9.0 * look
		line += 22.0 * rise
		y -= 4.0 * rise
	_hold(out, x, y, line, gap)


## A bag-carrier's trot: only the feet hurry. The syringe rides upright at his shoulder and stays level while he bobs.
func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * STEP_K
	Rig.run(out, stance, ph, run_style)
	# his shoulders waddle with every other step, his head stays behind them; the glass does neither
	var wag := sin(ph + 0.4)
	out[Rig.TORSO] += 4.5 * wag
	out[Rig.HEAD] = lerpf(out[Rig.HEAD], -8.0, 0.6) - 5.5 * sin(ph - 0.5)
	var up := 1.0
	var swing := 0.0
	if p != null:
		var go := p.start_frac()
		if go >= 0.0:
			up = 1.0 - (1.0 - go) * (1.0 - go)
			swing = 9.0 * sin(go * PI)
		var tn := p.turn_frac()
		if tn >= 0.0:
			swing -= 34.0 * (1.0 - tn) * (1.0 - tn)
	_between(out, up, -0.85 * (out[Rig.ROOT_Y] - run_style.sink), swing + sin(ph + 0.6) * 3.0 + sin(ph * 2.0 - 0.9) * 2.0)


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("주사기 세 번", "두 번 찌르고, 깊게 찔러 독을 넣는다. 바늘이 길어 조금 떨어져서 찌른다.",
			[["첫째", MULT[0], "b1"], ["둘째", MULT[1], "b2"], ["깊게 찌르기", MULT[2], "b3"]],
			[["닿는 거리", share(REACH[0])], ["독, %s 동안 모두" % sec(POISON_DUR), pct(POISON_MULT * POISON_DUR / POISON_TICK), "t_poison"], ["독에 걸린 적", "이동 속도 -" + pct(POISON_SLOW)]]),
		fact("특성", "응급 치료", "한동안 안 맞으면 스스로 붕대를 감아, 잃은 체력의 일부를 되찾는다.",
			[["안 맞아야 하는 시간", sec(CARE_WAIT), "t_wait"], ["되찾는 몫", "마지막 치료 뒤에 잃은 체력의 " + pct(CARE_SHARE), "t_care"]]),
		fact("스킬", skill_label, "적이 모인 곳에 약병을 던진다. 맞은 적은 느려지고, 한동안 모든 피해를 더 받는다.",
			[["한 적에게", pct(SK_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["맞은 적이 받는 피해", "+" + pct(DOSE_VULN), "t_vuln"], ["맞은 적의 이동 속도", "-" + pct(DOSE_SLOW)], ["그 시간", sec(DOSE_DUR)], ["터지는 넓이", span(SK_R)]]),
		fact("각성", awaken_name, "주사기를 두 개 들고 약병을 세 개 던진다. 깊게 찌르면 둘레의 적도 중독된다.",
			gain_nums(awake_gain, awake_heal) + [["튄 약", "%s와 독" % pct(CLOUD_MULT)], ["약이 튀는 넓이", span(POISON_R)], ["약병 세 개", "한 병에 " + pct(SK2_MULT)]]),
		fact("강점", "", "혼자서 낫는 단 하나의 직업이다. 맞고 물러났다가 다시 싸울 수 있다."),
		fact("약점", "", "적을 기절시키지도, 공격을 막지도 못한다. 쉴 틈 없이 맞으면 치료가 시작되지 않는다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 두 번 찌르고, 깊게 찔러 독을 넣는다", "특성 · 응급 치료: %s 안 맞으면 받은 피해 %s 회복" % [sec(CARE_WAIT), pct(CARE_SHARE)], "스킬 · 약병 던지기: %s, 맞은 적은 피해를 더 받는다" % pct(SK_MULT)]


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
		if e.leads() or e.armored():
			continue
		e.knockback(e.position - p.position, TR_PUSH_KNOCK * (0.5 if e.is_elite else 1.0))
	_fx_shove(p, r)


# --- poison -----------------------------------------------------------------------------------------------------

func poison_dur() -> float:
	return POISON_DUR + (TR_LAST if has_trait(&"last") else 0.0)


func _poison(e: Enemy, who: StringName = &"") -> void:
	if e == null or e.dead or not e.targetable:
		return
	var dur := poison_dur()
	e.add_stack(POISON, 1, 1, dur)
	e.add_slow(1.0 - POISON_SLOW, dur)
	e.set_meta(&"medic_poison_by", who)
	e.set_meta(&"medic_poison_at", G.t + POISON_DUR)       # (what it does after that is 진한 독)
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
		var strong := has_trait(&"last")
		var h := Hit.make(&"proc", POISON_MULT * (TR_LAST_K if strong else 1.0), &"proc").with_tag(POISON).with_knock(0.0).with_origin(p.position)
		if strong:
			Tally.made(h, &"trait:medic:last", TR_LAST_K)
		h.silent = true
		h.no_flinch = true
		h.can_crit = false
		h.melee = false
		h.by = &"trait:medic:last" if G.t >= float(e.get_meta(&"medic_poison_at", INF)) else e.get_meta(&"medic_poison_by", &"")
		_fx_poison_tick(e)
		p.world.hit_one(e, h)
	_scratch.clear()


## 전용 옮는 독: every blow with the needle on somebody who is poisoned carries it over to the nearest one that has none yet.
func _on_basic_hit(h: Hit, e: Enemy) -> void:
	if not has_trait(&"spread") or h.echo or e.stack_n(POISON) <= 0 or G.world == null:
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
		_poison(best, &"trait:medic:spread")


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
	b.set(&"kind", _lobs % 3)
	_lobs += 1
	var hand := p.j.p[Rig.J_HA_B]
	b.position = Mx.clamp_to_rect(p.position + Vector2(hand.x * p.facing, 0.0), Cfg.ARENA, 4.0)
	b.set(&"start_h", -hand.y)
	b.set(&"on_land", _burst.bind(p, mult, src, cast))
	p.world.add_extra(b)
	b.call(&"lob", to, follow, sec, apex)
	p.aloft(src, sec, 1.0 / 3.0 if awakened and src == &"skill" else 1.0)


func _burst(at: Vector2, p: Player, mult: float, src: StringName, cast: int) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var r := SK_R * p.area()
	_fx_burst(at, r)
	var list := p.world.enemies_in_circle(at, r)
	if list.is_empty():
		return
	var ill: Array[Enemy] = []
	if has_trait(&"taint"):
		for e: Enemy in list:
			if e.stack_n(POISON) > 0:
				ill.append(e)
	for on_ill: bool in [false, true]:
		var h := Hit.make(src, mult * (1.0 + TR_TAINT if on_ill else 1.0), &"skill").with_tag(&"medic_bottle").with_knock(50.0).with_origin(at).with_accent(Pal.MEDIC).as_explosion()
		h.cast_id = cast
		if on_ill:
			Tally.made(h, &"trait:medic:taint", 1.0 + TR_TAINT)
			p.world.strike_list(ill, h)
		else:
			p.world.strike_list(list.filter(func(e: Enemy) -> bool: return not e in ill) if not ill.is_empty() else list, h)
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
		_poison(e, &"trait:medic:taint")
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
	gain(p, awake_gain, awake_heal)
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
			"desc": "받은 피해를 %s 대신 %s 되찾는다" % [pct(CARE_SHARE), pct(TR_MORE)],
			"detail": "마지막으로 치료된 뒤에 잃은 체력을 모두 더해 그 %s를 되찾는다. 스테이지가 바뀌어도 이어진다." % pct(TR_MORE),
		},
		{
			"id": &"fast", "name": "빠른 치료", "group": "방", "build": "특성", "rarity": Rarity.RARE,
			"desc": "%s만 안 맞아도 치료가 된다" % [sec(CARE_WAIT - TR_FAST)],
			"detail": "치료까지 기다리는 시간이 %s에서 %s가 된다. 보호막이 모두 막은 공격은 맞은 것으로 치지 않는다." % [sec(CARE_WAIT), sec(CARE_WAIT - TR_FAST)],
		},
		{
			"id": &"shove", "name": "치료하고 밀치기", "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "치료가 되는 순간 주변 적을 밀어낸다",
			"detail": "치료될 때마다 화면 폭의 1/5쯤 안의 적이 화면 폭의 1/5쯤 밀려난다. 공격을 준비하는 동안만 버티는 적도 그때는 안 밀린다.",
		},
		{
			"id": &"hurry", "name": "급한 손", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "치료를 기다릴 때 공격 속도 +%s" % pct(TR_HURRY),
			"detail": "체력이 줄어든 순간부터 켜진다. 보통 %s이고, 또 맞으면 치료가 늦어지는 만큼 이어진다." % sec(CARE_WAIT),
		},
		{
			"id": &"spread", "name": "옮는 독", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "중독된 적을 때리면 독이 옮겨 간다",
			"detail": "평타로 때릴 때마다 화면 폭의 2/5쯤 안에서 아직 중독되지 않은 가장 가까운 적이 %s 동안 중독된다. '진한 독'이 있으면 %s다. 옮은 독도 또 옮는다." % [sec(POISON_DUR), sec(POISON_DUR + TR_LAST)],
		},
		{
			"id": &"last", "name": "진한 독", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "독의 피해가 %s배, 시간은 %s 더 간다" % [num(TR_LAST_K), sec(TR_LAST)],
			"detail": "중독된 적은 %s마다 공격력 %s 대신 %s 피해를 받고, %s 대신 %s 동안 간다. %s 느려지는 시간도 똑같이 길어진다." % [sec(POISON_TICK), pct(POISON_MULT), pct(POISON_MULT * TR_LAST_K), sec(POISON_DUR), sec(POISON_DUR + TR_LAST), pct(POISON_SLOW)],
		},
		{
			"id": &"taint", "name": "독 탄 약병", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "약병도 독을 묻히고, 중독된 적엔 +%s" % pct(TR_TAINT),
			"detail": "약병에 맞은 적이 %s 동안 %s마다 공격력 %s 피해를 받는다. 이미 중독된 적은 약병의 피해를 %s 더 받는다. '진한 독'이 있으면 독이 %s 동안 간다." % [sec(POISON_DUR), sec(POISON_TICK), pct(POISON_MULT), pct(TR_TAINT), sec(POISON_DUR + TR_LAST)],
		},
		{
			"id": &"weak", "name": "힘 빠지는 약", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "약병에 맞은 적의 공격이 %s 약해진다" % pct(TR_WEAK),
			"detail": "%s 동안 약해지고, 또 맞으면 %s가 새로 시작된다. 이미 준비하던 공격도 약해진다. 정예와 보스도 똑같이 약해진다." % [sec(DOSE_DUR), sec(DOSE_DUR)],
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
			"id": &"care", "kind": "trait", "name": "응급 치료", "desc": "%s 안 맞으면 받은 피해 %s 회복" % [sec(LEG_CARE_WAIT), pct(LEG_CARE_SHARE)],
			"detail": "마지막으로 치료된 뒤에 잃은 체력을 모두 더해 그 %s를 되찾는다. 스테이지가 바뀌어도 이어진다." % pct(LEG_CARE_SHARE),
			"apply": func(p: Player) -> void: _legacy(p, &"care"),
		},
		{
			"id": &"poison", "kind": "basic", "name": "독 묻히기", "desc": "평타 %s번마다 맞은 적이 독에 걸린다" % str(LEG_POISON_EVERY),
			"detail": "빗나간 평타도 센다. 세 번째 평타에 맞은 적이 모두 %s 동안 %s마다 공격력 %s 피해를 받고 %s 느려진다. 특성 피해로 친다." % [sec(POISON_DUR), sec(POISON_TICK), pct(POISON_MULT), pct(POISON_SLOW)],
			"apply": func(p: Player) -> void: _legacy(p, &"poison"),
		},
		{
			"id": &"bottle", "kind": "skill", "name": "약병 던지기", "desc": "약병이 터져 %s, 쿨타임 %s" % [pct(LEG_SK_MULT), sec(LEG_SK_CD)],
			"detail": "적이 가장 많은 곳에 던진다. 화면 폭의 1/5쯤 안의 적이 맞아 %s 동안 피해를 %s 더 받고 %s 느려진다. 또 맞으면 %s가 새로 시작된다." % [sec(DOSE_DUR), pct(DOSE_VULN), pct(DOSE_SLOW), sec(DOSE_DUR)],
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
			p.keep_vars(&"medic_leg_poison", self, [&"_leg_n", &"_leg_swing_id", &"_poison_t"])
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
		"strikes": [LEG_SK_T],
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
	if hero and _wait > 0.0:
		_draw_tail(ci, j)
	Look.syringe(ci, j, _awake(), f > 0.1 and f < 0.92)
	if hero and _in_hand:
		_draw_in_hand(ci, j, _lobs)
	var fill := _care_fill() if hero else 1.0
	Look.cap(ci, j, _awake(), fill, _wind + 0.06 * sin(G.t * 14.0) * absf(_wind) if hero else 0.0)
	if f > W_FLICK:
		_draw_drop(ci, j, f)
	var o := open_frac(ci)
	if o > OP_JET - 0.01 and o < OP_JET + 0.24:
		_draw_squirt(ci, j, (o - OP_JET + 0.01) / 0.25)


## The opening's jet: three drops out of the needle, one after the other, over in a little arc and gone.
func _draw_squirt(ci: CanvasItem, j: Rig.Joints, u: float) -> void:
	var d := j.weapon_dir(true)
	var at := j.hand(true) + d * (Look.NEEDLE_END + 4.0) * j.s * (Look.AWAKE_K if _awake() else 1.0)
	for i in 3:
		var k := u * 1.5 - 0.22 * float(i)
		if k <= 0.0 or k >= 1.0:
			continue
		var c := at + Vector2(30.0 * k, -40.0 * k + 74.0 * k * k) * j.s
		Look.drop(ci, c, Vector2(30.0, -40.0 + 148.0 * k).normalized(), (4.6 - 0.9 * float(i)) * j.s * minf(k * 7.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, k)))


## While the treatment is on its way a bandage hangs loose from his arm: it drags behind him when he runs, hangs when he
## stands, and flutters (three drawings that go round).
func _draw_tail(ci: CanvasItem, j: Rig.Joints) -> void:
	var a := j.p[Rig.J_SH].lerp(j.p[Rig.J_EL_B], 0.62)
	var s := j.s
	var w := clampf(_stream, 0.0, 1.0)
	var f := int(G.t * lerpf(7.0, 12.0, w))
	var lift := 5.0 * s * w * (1.0 if f % 2 == 0 else -1.0)
	_tail_p[3] = a
	_tail_p[2] = a + Vector2(lerpf(-9.0, -15.0, w), lerpf(9.0, -2.0, w)) * s
	_tail_p[1] = a + Vector2(lerpf(-14.0, -31.0, w), lerpf(22.0, 3.0, w)) * s + Vector2(0.0, lift * 0.6)
	_tail_p[0] = a + Vector2(lerpf(-15.0, -47.0, w), lerpf(36.0, 2.0, w)) * s - Vector2(0.0, lift)
	Brush.lay(ci, _art(&"tail"), f % 3, 0, _tail_p, 19.0 * s, Pal.MEDIC)


func draw_world(ci: CanvasItem, _p: Player) -> void:
	_draw_wait(ci)


## The bottle in the hand that throws it: it lies along the forearm.
func _draw_in_hand(ci: CanvasItem, j: Rig.Joints, kind: int) -> void:
	var h := j.p[Rig.J_HA_B]
	var d := (h - j.p[Rig.J_EL_B]).normalized()
	Look.bottle(ci, h + d * 9.0 * j.s, d, 0.92 * j.s, kind)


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
			_draw_in_hand(ci, j, int(host.get(&"_lobs")))


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

## The point of the needle right now, in the world.
func _tip_at(p: Player) -> Vector2:
	var h := p.j.p[Rig.J_HA_F]
	var v := h - p.j.p[Rig.J_HA_B]
	var d := v.normalized() if v.length() > 4.0 else p.j.weapon_dir(true)
	return p.to_world(h + d * Look.NEEDLE_END * p.j.s * (Look.AWAKE_K if _awake() else 1.0))


## A drawing of his own book (tools/fx/jobs/medic.py: medicine, glass and cloth).
static func _art(name: StringName) -> Brush.Art:
	return Brush.art(&"medic", name)


## A drawing laid along the needle: from `back` px behind its point to where the blow reaches. It hangs on the needle as
## it is drawn: when the blow counts the pose is still one step behind, and a stroke laid down there would lie over his face.
func _streak(p: Player, art: Brush.Art, reach: float, back: float, w: float, life: float) -> void:
	var d := p.aim
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p):
			return
		var tip := _tip_at(p)
		var a := tip - d * back
		var b := tip + d * maxf(reach - (tip - p.position).dot(d), 22.0)
		Brush.line(ci, art, mini(int(t * float(art.frames)), art.frames - 1), 0, a, b, w if d.x >= 0.0 else -w, Pal.MEDIC), life)


## 1. The needle's way: a black line in a wet sheath, and beads run off it.
func _fx_jab(p: Player, reach: float) -> void:
	_streak(p, _art(&"jab"), reach, 50.0, 30.0, 0.15)


## 2. Medicine flung off the needle on its way up: a sheet that hangs in the air and drips.
func _fx_rise(p: Player, reach: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -40.0), p.aim.angle() - 0.10 * float(p.facing), reach * 0.98, 145.0,
		{"art": _art(&"rise"), "col": Pal.MEDIC, "thick": 27.0, "life": 0.2, "sweep": -float(p.facing), "squash": 0.9, "follow": p})


## 3. The beat before the push: one fat drop leaps off the needle, and two that come after it as they can.
func _fx_ready(p: Player) -> void:
	var at := _tip_at(p)
	var f := float(p.facing)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		_flung(ci, at, Vector2(7.0 * f, -40.0), t, 7.4)
		if t > 0.2:
			_flung(ci, at, Vector2(-13.0 * f, -23.0), t - 0.2, 4.2)
		if t > 0.42:
			_flung(ci, at, Vector2(20.0 * f, -12.0), t - 0.42, 3.0), 0.2)


## One drop thrown from `at` with `v`, at `t` of its short life: it falls over, and its point is always behind it.
static func _flung(ci: CanvasItem, at: Vector2, v: Vector2, t: float, r: float) -> void:
	var g := 46.0
	Look.drop(ci, at + v * t + Vector2(0.0, g * t * t), v + Vector2(0.0, 2.0 * g * t), r * (1.0 - 0.45 * t))


## ... and the push: a rope of medicine through the whole line; its head splits and it breaks up into drops.
func _fx_push(p: Player, reach: float) -> void:
	_streak(p, _art(&"push"), reach * 1.06, 34.0, 62.0 if not awakened else 76.0, 0.24)
	G.fx.play(_art(&"start"), p.position - p.aim * 6.0, p.aim, 30.0, 0.18, {"under": true, "col": Pal.MEDIC, "flip": p.aim.x < 0.0})


## Awakened: the medicine splashes round the one it went into, on the floor behind the bodies.
func _fx_cloud(at: Vector2, r: float) -> void:
	G.fx.play(_art(&"splat"), at, Vector2.RIGHT, r * 0.96, 0.26, {"under": true, "col": Pal.MEDIC})


## Poison has gone in: it froths up out of the body.
func _fx_poison(e: Enemy) -> void:
	G.fx.play(_art(&"bubble"), e.chest() + Vector2(0.0, -4.0), Vector2.RIGHT, 19.0, 0.3, {"col": Pal.MEDIC, "follow": e})


## Every tick one bubble comes up and goes pop.
func _fx_poison_tick(e: Enemy) -> void:
	var at := e.chest() + Vector2(float((e.seed_id * 7 + int(G.t * 2.0) * 5) % 19) - 9.0, -e.body_h * 0.18)
	G.fx.play(_art(&"bubble"), at, Vector2.RIGHT, 15.0, 0.36, {"col": Pal.MEDIC, "follow": e})


## It goes over: a spurt of it leaps from the dead one to the next.
func _fx_spread(e: Enemy, to: Enemy) -> void:
	var a := e.chest()
	var b := to.chest()
	var way := PackedVector2Array()
	for i in 9:
		var u := float(i) / 8.0
		way.append(a.lerp(b, u) + Vector2(0.0, -46.0 * 4.0 * u * (1.0 - u)))
	var art := _art(&"push")
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		Brush.lay(ci, art, mini(int(t * 4.0), 3), 0, way, 40.0 if b.x >= a.x else -40.0, Pal.MEDIC, Brush.PLAIN, 0.0), 0.26)


## The bottle bursts: the medicine shoots out over the floor under everyone's feet, the glass jumps up.
func _fx_burst(at: Vector2, r: float) -> void:
	Sfx.play(&"shield_break", 0.8, 1.35)
	Sfx.play(&"heavy_medic", 0.6)
	G.fx.play(_art(&"splat"), at, Vector2.RIGHT, r * 0.97, 0.34, {"under": true, "col": Pal.MEDIC})
	G.fx.play(_art(&"glass"), at + Vector2(0.0, -16.0), Vector2.RIGHT, r * 0.62, 0.3, {"col": Pal.MEDIC, "grow": 0.15})
	G.fx.kick(Vector2.DOWN, 5.0)
	G.fx.shake(0.22)
	G.haptic(1)


## The treatment works: a bandage flies in, goes round his body twice, is pulled tight and tied; and what it gave back.
func _fx_treat(p: Player, got: float) -> void:
	Sfx.play(&"heal", 0.8, 1.1)
	var y := -p.body_h - 26.0
	var turn := PackedVector2Array()
	turn.resize(9)
	for over: bool in [false, true]:
		G.fx.custom(func(ci: CanvasItem, t: float) -> void:
			if is_instance_valid(p):
				_draw_wrap(ci, p, t, over, turn), 0.62, not over)
	if got >= 1.0:
		G.fx.text(p.position + Vector2(0.0, y), "+%d" % int(round(got)), Pal.MEDIC, 28, 0.7)


const WRAP_HALVES := 5               # half turns round his body
const WRAP_T := 0.62                 # by then they are on

## The bandage round his body at `t` (0..1) of the treatment: the half turns behind him (`over` false) or in front of him,
## the loose end that is still flying, and the knot at the end. `w` = the path it is laid along (nine points, reused).
func _draw_wrap(ci: CanvasItem, p: Player, t: float, over: bool, w: PackedVector2Array) -> void:
	var f := int(G.t * 12.0) % 3
	var side := float(p.facing)
	var hip := p.position + Vector2(p.j.p[Rig.J_HIP].x * side, p.j.p[Rig.J_HIP].y)
	var sh := p.position + Vector2(p.j.p[Rig.J_SH].x * side, p.j.p[Rig.J_SH].y)
	var on := minf(t / WRAP_T, 1.0) * float(WRAP_HALVES)
	var tight := lerpf(1.0, 0.52, smoothstep(WRAP_T - 0.1, WRAP_T + 0.06, t))
	var last := w.size() - 1
	for h in WRAP_HALVES:
		var k := on - float(h)
		if k <= 0.0 or (h % 2 == 0) != over:
			continue
		# one half turn, its head at `k` of it; front ones hang low, the ones behind him run high
		var end := minf(k, 1.0)
		var bow := 7.0 if over else -5.0
		for i in w.size():
			var u := end * float(i) / float(last)
			var a := (float(h) + u) / float(WRAP_HALVES)
			var c := hip.lerp(sh, 0.12 + 0.66 * a)
			var x := cos(u * PI) * (25.0 if over else -25.0) * side * tight
			w[i] = c + Vector2(x, sin(u * PI) * bow)
		Brush.lay(ci, _art(&"band"), (f + h) % 3, 0, w, 15.0 if (w[last] - w[0]).x >= 0.0 else -15.0, Pal.MEDIC)
	if on < float(WRAP_HALVES):
		# the end that is still in the air streams after its own head
		var h := int(on)
		if (h % 2 == 0) == over:
			var u := on - float(h)
			var c := hip.lerp(sh, 0.12 + 0.66 * on / float(WRAP_HALVES))
			var s := (1.0 if over else -1.0) * side
			var q := c + Vector2(cos(u * PI) * 25.0 * s, sin(u * PI) * (7.0 if over else -5.0))
			for i in w.size():
				var v := 1.0 - float(i) / float(last)
				w[i] = q + Vector2(-s * 52.0 * v, (-14.0 - 12.0 * float(f % 2)) * v * v + 8.0 * sin(v * PI))
			Brush.lay(ci, _art(&"tail"), f, 0, w, 19.0 if s < 0.0 else -19.0, Pal.MEDIC)
	elif over and t < 0.97:
		var u := (t - WRAP_T) / (1.0 - WRAP_T)
		Brush.put(ci, _art(&"knot"), mini(int(u * 4.0), 2), 0, hip.lerp(sh, 0.72) + Vector2(4.0 * side, 0.0), Vector2.RIGHT, 21.0 * (1.2 - 0.2 * minf(u * 5.0, 1.0)), Pal.MEDIC)


## 치료하고 밀치기: the bandage cracks round him like a whip and throws them back.
func _fx_shove(p: Player, r: float) -> void:
	var a0 := PI * (0.9 if p.facing > 0 else 0.1)
	var s := float(p.facing)
	var art := _art(&"whip")
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p):
			return
		var k := 1.0 - pow(1.0 - minf(t / 0.6, 1.0), 3.0)
		var head := a0 + s * TAU * 1.05 * k
		var f := 2 if t > 0.76 else int(t * 9.0) % 2
		Brush.arc(ci, art, f, 0, p.position + Vector2(0.0, -8.0), lerpf(r * 0.5, r * 0.9, k), head, head - s * minf(TAU * 0.8, TAU * 1.05 * k + 0.3), 40.0, Pal.MEDIC, 0.72), 0.3, true)
	G.fx.dust(p.position, 5, 170.0)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	# a bandage draws in round him
	var art := _art(&"whip")
	var at := p.position
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var head := -0.4 + 5.0 * t
		Brush.arc(ci, art, int(t * 7.0) % 2, 0, at, lerpf(150.0, 26.0, t * t), head, head - 4.4 * (1.0 - 0.6 * t), 38.0, Pal.MEDIC, 0.45), 0.3, true)


func _fx_cine_down(p: Player) -> void:
	G.fx.play(_art(&"splat"), p.position, Vector2.RIGHT, 118.0, 0.3, {"under": true, "col": Pal.MEDIC, "squash": 0.42})   # flat: it stays under his face
	G.fx.dust(p.position, 6, 150.0)
	G.fx.shake(0.35)


func _fx_cine_grow(p: Player) -> void:
	var at := p.to_world(p.j.p[Rig.J_HA_F]) + Vector2(0.0, -34.0)
	G.fx.play(_art(&"plus"), at + Vector2(0.0, -74.0), Vector2.RIGHT, 44.0, 0.36, {"col": Pal.MEDIC})
	G.fx.sparks(at, Vector2.UP, 8, Pal.MEDIC, 420.0, 1.6, 0.26, 4.0)


## Up it goes: medicine shoots out of the needles, leans over and comes down round him in drops.
func _fx_cine_raise(p: Player) -> void:
	var top := _tip_at(p)
	G.fx.base_zoom = 1.0
	G.fx.play(_art(&"fount"), top + Vector2(0.0, 6.0), Vector2.RIGHT, 176.0, 0.62, {"col": Pal.MEDIC})
	G.fx.play(_art(&"splat"), p.position, Vector2.RIGHT, 300.0, 0.42, {"under": true, "col": Pal.MEDIC, "squash": 0.5})
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
