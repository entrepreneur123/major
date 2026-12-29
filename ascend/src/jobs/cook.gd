extends Job
## 요리사 — a cook with a tall white hat who fights with his frying pan.
##
## Basic: a flat forehand smack, a backhand that comes up from the floor, and a leap with both hands on
## the handle that brings the pan down on their heads (a short stun). Trait 달군 팬: every blow warms the
## pan; after six it is hot for four seconds: his blows are harder and what they touch burns. Skill 볶기:
## he shoves the pan under everyone in front of him, tosses them up like fried rice and catches them all
## in one heap; until they are down nothing can hurt him. Awakening 주방장: a much taller hat, a great wok,
## and they are tossed twice.
##
## The drawings are in cook_look.gd. The state of the trait is IN the pan: grey = cold, a brown patch that
## grows = warming, full of brown with a pale edge and steaming = hot.
##
## HOW THE MOVES ARE KEYED. Keys.k() takes the arms as [upper arm, elbow, held item], the item's angle
## ABSOLUTE (0 = down, 90 = forward, 180 = up). The front hand holds the pan. The other hand holds nothing,
## so its third number says how the PAN IS TURNED about its handle (see cook_look.gd: 0 = round, 90 = from
## the side). _two() is a key with both fists on the handle: it works out the other arm itself.

const Look := preload("res://src/jobs/cook_look.gd")

# --- the hot pan (trait) ---
const HEAT_NEED := 6              # bodies hit by basics
const HOT_TIME := 4.0
const HOT_TIME_AWAKE := 5.0
const HOT_BONUS := 0.15           # basics while it is hot
const BURN_TICKS := 6             # one every half second
const BURN_EVERY := 0.5
const BURN_MULT := 0.075          # each: 45 % in 3 s

# --- basics ---
const DUR: Array[float] = [0.50, 0.48, 0.62]
const STRIKE: Array[float] = [0.36, 0.35, 0.42]
const REACH: Array[float] = [98.0, 94.0, 92.0]
const HALF: Array[float] = [80.0, 74.0, 84.0]
const MULT: Array[float] = [0.95, 0.95, 1.4]
const BONK_STUN := 0.4
const WOK_REACH := 0.12           # awakened: the wok is that much bigger ...
const WOK_DMG := 0.3              # ... and heavier (basics)

# --- skill ---
const SK_DUR := 1.36
const SK_T1 := 0.206                # the pan is under them: they fly
const SK_T2 := 0.77               # they are back in it, all in one heap
const SK_REACH := 135.0
const SK_HALF := 70.0
const SK_MULT1 := 2.0
const SK_MULT2 := 1.8
const SK2_DUR := 2.06
const SK2_T1 := 0.146
const SK2_T2 := 0.48
const SK2_T3 := 0.81
const SK2_MULT1 := 2.0
const SK2_MULT2 := 2.0
const SK2_MULT3 := 2.6
const HEAP := 78.0                # they come down this far in front of him ...
const HEAP_R := 62.0              # ... and whoever stands there gets it too
const AIR_H := 116.0
const HOP_H := 30.0               # elites and whoever wears armour only hop
const HOP_TIME := 0.32
const LAND_STUN := 0.3

const CINE_DUR := 1.8
const CINE_T_GRAB := 0.13
const CINE_T_HAT := 0.36
const CINE_T_WOK := 0.52
const CINE_T_SLAM := 0.72

# --- job-only augments ---
const TR_QUICK := 3
const TR_LONG := 4.0
const TR_SPREAD := 3
const TR_SPREAD_K := 2.0          # the fire that jumps burns that much harder
const TR_SPREAD_R := 190.0
const TR_AIR := 0.3
const TR_AIR_H := 62.0
const TR_BONK := 0.6
const TR_GUARD := 0.5
const TR_GUARD_T := 3.0           # after the landing
const TR_REACH := 0.25
const TR_DRAG := 70.0

# --- handed down to another job ---
const LEG_HEAT_NEED := 8
const LEG_HOT_TIME := 3.0
const LEG_SMACK_EVERY := 4
const LEG_SMACK_R := 92.0
const LEG_SMACK_HALF := 65.0
const LEG_SMACK_MULT := 0.8
const LEG_SMACK_STUN := 0.4
const LEG_TOSS_CD := 12.0
const LEG_TOSS_MULT1 := 2.2
const LEG_TOSS_MULT2 := 2.0
const LEG_TOSS_DUR := 1.3
const LEG_TOSS_T1 := 0.2
const LEG_TOSS_T2 := 0.76

## The arms of the stance: the pan level in front of him, the other fist on his hip.
const PAN0: Array[float] = [4.0, 80.0, 97.0]
const LEFT0: Array[float] = [-58.0, 104.0, 57.0]

static var STANCE_K: PackedFloat32Array = Rig.pose(Keys.arms(PAN0, LEFT0, {
	"torso": -2, "spine": 2, "head": 0, "legF": 18, "kneeF": 4, "legB": -19, "kneeB": 5, "twist": 1.0,
}))
## He waddles: short round hops, the belly first, the weight thrown from one leg to the other.
const RUN_RATE := 1.5
static var RUN_K: Dictionary = Rig.run_style({"lean": -9.0, "arm_swing": 13.0, "arm_b": -58.0, "elbow": 34.0, "knee": 84.0, "bob": 7.5, "sink": 7.0,
	"sq": 0.085, "twist": 5.0, "spine": -16.0, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * RUN_RATE)})

static var _kj := Rig.Joints.new()


## A key with both fists on the handle: the other arm is laid so that its hand closes on the handle's end.
static func _two(t: float, pan: Array[float], roll: float, body: Dictionary, e: String = "linear", smear: int = 0) -> Dictionary:
	var ps := Rig.pose(Keys.arms(pan, [0.0, 0.0, 0.0], body), STANCE_K)
	ps[Rig.SQUASH] = 0.0
	ps[Rig.ROT] = 0.0
	Rig.solve(ps, _kj, 1.0, 0.0)
	var v := _kj.hand(true) - _kj.weapon_dir(true) * GRIP_AT - _kj.p[Rig.J_SH_B]
	var arm := Rig.L_UPPER + Rig.L_FORE
	var far := v.length() / arm
	var bend := 2.0 * acos(clampf(far, 0.05, 1.0))
	var b := body.duplicate()
	if far > 1.0:
		b["strAB"] = minf(far - 1.0, 0.3)
	# one count for all keys, or the arm would go round the long way between two of them
	return Keys.k(t, pan, [wrapf(rad_to_deg(atan2(v.x, v.y) - bend * 0.5), -110.0, 250.0), rad_to_deg(bend), roll], b, e, smear)


## (Keys laid OVER another pose, Job.moves: what the arms are turned by; the third numbers = how much the pan itself
## tips, and turns about its handle. So it stays level whatever the arms do.)
## Setting off: he sits back against the pan's weight, then it goes and he goes after it.
static var M_START: Array = Rig.clip(Player.ZERO, [
	Keys.k(0.0, [-34, 24, -14], [22, 14, 8], {"torso": -9, "spine": -7, "head": 7, "rootY": 7, "squash": -0.13}),
	Keys.k(0.3, [-26, 16, -20], [30, 10, 10], {"torso": -11, "spine": -4, "head": 8, "rootY": 3, "squash": 0.03}, "out_quad"),
	Keys.k(0.62, [20, -22, 12], [-22, -8, -8], {"torso": 12, "spine": 7, "head": -8, "rootY": -3, "squash": 0.09}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armF": 0.05}})
## Stopping: his heels are in, but the pan is not done yet. It goes on, pulls him up on his toes after it, and
## is hauled back against his belly.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	Keys.k(0.0, [22, -34, 4], [34, -20, 0], {"torso": -15, "spine": -8, "head": 6, "rootX": -11, "rootY": 9, "squash": -0.14}),
	Keys.k(0.16, [58, -66, 10], [-20, -30, 6], {"torso": -4, "spine": 2, "head": 2, "rootX": -4, "rootY": 5, "squash": -0.06}, "out_quad"),
	Keys.k(0.36, [66, -72, 22], [-52, -40, 14], {"torso": 21, "spine": 12, "head": -14, "rootX": 11, "rootY": 0, "squash": 0.05}, "in_out_quad"),
	Keys.k(0.62, [-32, 34, -16], [14, 6, -8], {"torso": -11, "spine": -9, "head": 9, "rootX": -6, "rootY": 5, "squash": -0.09}, "in_out_quad"),
	Keys.k(0.82, [9, -8, 6], [-5, 0, 0], {"torso": 4, "spine": 3, "head": -3, "rootX": 2, "rootY": 0, "squash": 0.02}, "in_out_sine"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03}})
## Turning: the belly is round first; the pan is still where he came from and comes about in a big low curve.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	Keys.k(0.0, [-124, -30, -212], [96, -10, 0], {"torso": -18, "spine": -12, "head": 16, "twist": -8, "rootY": 6, "squash": -0.09}),
	Keys.k(0.16, [-116, 26, -176], [78, -4, 0], {"torso": -14, "spine": -4, "head": 12, "twist": -6, "rootY": 5, "squash": -0.06}, "out_quad"),
	Keys.k(0.36, [-112, 74, -98], [40, 0, 0], {"torso": 2, "spine": 8, "head": -2, "twist": -1, "rootY": -12, "squash": 0.08}, "in_out_sine"),
	Keys.k(0.62, [26, -38, 18], [-30, 8, 4], {"torso": 14, "spine": 8, "head": -10, "twist": 6, "rootY": 0, "squash": 0.06}, "in_out_quad"),
	Keys.k(0.8, [10, -10, 4], [-10, 2, 0], {"torso": -3, "spine": -2, "head": 3, "twist": 2, "rootY": 2, "squash": -0.02}, "in_out_sine"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armF": 0.03}})
## Hit from in front: he is folded over it and rocks back on his heels, the pan flying up before him; then his weight
## comes down and he sits into it.
static var M_HURT_B: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [62, 30, 126], [66, 34, 40], {"torso": -14, "spine": 34, "head": 22, "squash": -0.12, "rootX": -8, "legF": 36, "kneeF": 4, "legB": -10, "kneeB": 24}),
	Keys.k(0.24, [104, 18, 158], [92, 22, 26], {"torso": -29, "spine": 8, "head": 14, "twist": -4, "squash": 0.05, "rootX": -15, "legF": 50, "kneeF": 2, "legB": -4, "kneeB": 38}, "out_quad"),
	Keys.k(0.52, [22, 52, 78], [-34, 60, 50], {"torso": 13, "spine": 12, "head": -4, "squash": -0.17, "rootX": -7, "legF": 42, "kneeF": 48, "legB": -34, "kneeB": 14}, "in_out_quad"),
	Keys.k(0.76, [0, 86, 100], [-62, 108, 57], {"torso": -6, "spine": -3, "head": 3, "squash": 0.04, "rootX": -2, "legF": 20, "kneeF": 6, "legB": -19, "kneeB": 4}, "out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.04}})
## Hit from behind: the belly goes, the pan runs away with him and he has to run after it.
static var M_HURT_F: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [-6, 70, 74], [-84, 40, 60], {"torso": 16, "spine": -36, "head": -24, "squash": -0.10, "rootX": 8, "legF": 30, "kneeF": 40, "legB": -34, "kneeB": 6}),
	Keys.k(0.26, [84, 4, 98], [-112, 24, 70], {"torso": 40, "spine": 10, "head": -18, "twist": 5, "squash": 0.03, "rootX": 16, "legF": 62, "kneeF": 58, "legB": -48, "kneeB": 6}, "out_quad"),
	Keys.k(0.52, [66, 26, 110], [-88, 50, 60], {"torso": 24, "spine": 14, "head": -12, "squash": -0.15, "rootX": 13, "legF": 54, "kneeF": 62, "legB": -42, "kneeB": 4}, "in_out_quad"),
	Keys.k(0.78, [-8, 92, 92], [-50, 106, 57], {"torso": -9, "spine": -5, "head": 5, "squash": 0.04, "rootX": 1, "legF": 18, "kneeF": 6, "legB": -21, "kneeB": 6}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.04}})


## The opening: he is down over the pan already, gives it one good heave, and the egg goes up over his hat, turning.
## He leans back and watches it, takes a small step under it, and it lands: the pan goes down with it to his knee.
const O_TOSS := 0.2
const O_CATCH := 0.68
const O_HIGH := 104.0                # how far it flies over the pan
static var C_OPEN: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [-20, 62, 76], [-34, 76, 60], {"torso": 21, "spine": 14, "head": -4, "squash": -0.17, "rootX": -1, "legF": 40, "kneeF": 54, "legB": -32, "kneeB": 16}),
	Keys.k(0.08, [-28, 60, 70], [-38, 74, 60], {"torso": 24, "spine": 15, "head": -5, "squash": -0.2, "rootX": -2, "legF": 42, "kneeF": 60, "legB": -33, "kneeB": 18}, "out_quad"),
	Keys.k(O_TOSS, [68, 52, 128], [-84, 60, 52], {"torso": -13, "spine": -12, "head": -8, "squash": 0.15, "rootX": 1, "rootY": -5, "legF": 18, "kneeF": 0, "legB": -20, "kneeB": 2}, "in_cubic", 1),
	Keys.k(0.3, [76, 46, 124], [-92, 54, 50], {"torso": -17, "spine": -14, "head": -16, "squash": 0.09, "rootX": -1, "rootY": -3, "legF": 20, "kneeF": 0, "legB": -19, "kneeB": 4}, "out_quad"),
	Keys.k(0.46, [58, 48, 106], [-66, 70, 54], {"torso": -14, "spine": -11, "head": -20, "squash": -0.04, "rootX": 3, "legF": 27, "kneeF": 26, "legB": -20, "kneeB": 6}, "in_out_sine"),
	Keys.k(0.6, [62, 44, 106], [-72, 66, 54], {"torso": -9, "spine": -8, "head": -14, "squash": 0.04, "rootX": 5, "legF": 23, "kneeF": 8, "legB": -23, "kneeB": 2}, "in_out_sine"),
	Keys.k(O_CATCH, [50, 46, 98], [-60, 74, 56], {"torso": 0, "spine": 0, "head": -4, "squash": -0.02, "rootX": 5, "legF": 26, "kneeF": 14, "legB": -23, "kneeB": 2}, "in_quad"),
	Keys.k(0.76, [6, 52, 78], [-42, 88, 58], {"torso": 17, "spine": 12, "head": -2, "squash": -0.16, "rootX": 4, "legF": 38, "kneeF": 48, "legB": -31, "kneeB": 12}, "out_quad"),
	Keys.k(0.88, [16, 78, 106], [-62, 106, 57], {"torso": -7, "spine": -4, "head": 2, "squash": 0.05, "rootX": 1, "legF": 18, "kneeF": 2, "legB": -19, "kneeB": 3}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03}})


## 1. A flat smack: the pan goes back at the height of his shoulder, the weight on the back leg; he falls
## into it and the arm comes round like a door.
static var C_FORE: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [-66, 74, 14], [40, 44, 30], {"torso": -5, "spine": -4, "twist": -4, "squash": -0.05, "rootX": -3, "head": 4, "legF": 30, "kneeF": 6, "legB": -18, "kneeB": 20}),
	Keys.k(0.10, [-96, 40, -78], [74, 18, 14], {"torso": -14, "spine": -11, "twist": -8, "hips": 2, "squash": -0.09, "rootX": -8, "head": 9, "legF": 38, "kneeF": 4, "legB": -15, "kneeB": 36}, "out_quad"),
	Keys.k(0.19, [-98, 10, -116], [84, 12, 8], {"torso": -19, "spine": -14, "twist": -10, "hips": 3, "squash": -0.13, "rootX": -11, "head": 12, "legF": 41, "kneeF": 4, "legB": -13, "kneeB": 42}, "out_quad"),
	Keys.k(0.285, [-102, 8, -122], [88, 10, 4], {"torso": -21, "spine": -15, "twist": -10, "hips": 4, "squash": -0.14, "rootX": -12, "head": 14, "legF": 42, "kneeF": 4, "legB": -13, "kneeB": 44}),
	Keys.k(0.32, [-28, 86, 52], [24, 50, 26], {"torso": 6, "spine": -4, "twist": -1, "squash": -0.02, "rootX": 6, "head": 2, "legF": 60, "kneeF": 60, "legB": -27, "kneeB": 10}, "in_quad"),
	Keys.k(0.36, [84, 2, 122], [-66, 26, 58], {"torso": 34, "spine": 18, "twist": 12, "hips": -5, "squash": -0.06, "rootX": 14, "head": -18, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.16}, "in_cubic", 1),
	Keys.k(0.43, [88, 2, 128], [-70, 26, 54], {"torso": 36, "spine": 19, "twist": 12, "hips": -5, "squash": -0.07, "rootX": 14, "head": -18, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.12}, "linear", 1),
	Keys.k(0.56, [70, 26, 106], [-54, 50, 40], {"torso": 22, "spine": 9, "twist": 7, "hips": -2, "squash": -0.02, "rootX": 10, "head": -6, "legF": 52, "kneeF": 46, "legB": -37, "kneeB": 0}, "out_back"),
	Keys.k(0.76, [30, 62, 88], [-52, 84, 52], {"torso": 10, "spine": 5, "twist": 3, "squash": -0.02, "rootX": 5, "head": 0, "legF": 42, "kneeF": 38, "legB": -29, "kneeB": 0}, "in_out_quad"),
	Keys.k(1.0, PAN0, LEFT0, {"torso": 2, "rootX": 1}, "settle"),
], {"lag": {"head": 0.03}})

## 2. The backhand: he turns his back, folds down with the pan drawn across his belly to the far side, and
## unfolds up onto his toes with it.
static var C_BACK: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [58, -66, 20], [-34, 60, 40], {"torso": 12, "spine": 7, "twist": 5, "squash": -0.05, "rootX": 4, "head": -2, "legF": 38, "kneeF": 36, "legB": -33, "kneeB": 0}),
	Keys.k(0.10, [54, -118, -70], [-52, 40, 30], {"torso": 22, "spine": 13, "twist": 8, "hips": -3, "squash": -0.11, "rootX": 7, "head": -8, "legF": 48, "kneeF": 54, "legB": -39, "kneeB": 0}, "out_quad"),
	Keys.k(0.19, [48, -130, -92], [-64, 34, 24], {"torso": 28, "spine": 17, "twist": 10, "hips": -4, "squash": -0.15, "rootX": 9, "head": -11, "legF": 52, "kneeF": 62, "legB": -42, "kneeB": 0}, "out_quad"),
	Keys.k(0.275, [46, -134, -98], [-68, 34, 22], {"torso": 31, "spine": 18, "twist": 10, "hips": -4, "squash": -0.16, "rootX": 10, "head": -12, "legF": 53, "kneeF": 65, "legB": -43, "kneeB": 0}),
	Keys.k(0.31, [84, -46, 48], [-34, 40, -14], {"torso": 8, "spine": 2, "twist": 3, "squash": 0.0, "rootX": 9, "head": -2, "legF": 42, "kneeF": 42, "legB": -35, "kneeB": 0}, "in_quad"),
	Keys.k(0.35, [122, 2, 142], [-46, 20, -52], {"torso": -19, "spine": -17, "twist": -4, "hips": 4, "squash": 0.13, "rootX": 4, "rootY": -5, "head": 8, "legF": 26, "kneeF": 4, "legB": -27, "kneeB": 2, "strAF": 0.16}, "in_cubic", 1),
	Keys.k(0.43, [130, 4, 152], [-50, 22, -48], {"torso": -21, "spine": -18, "twist": -4, "hips": 4, "squash": 0.13, "rootX": 4, "rootY": -5, "head": 9, "legF": 26, "kneeF": 4, "legB": -27, "kneeB": 2, "strAF": 0.1}, "linear", 1),
	Keys.k(0.57, [122, 24, 160], [-34, 52, -14], {"torso": -11, "spine": -9, "twist": -2, "squash": 0.0, "rootX": 2, "head": 4, "legF": 26, "kneeF": 14, "legB": -23, "kneeB": 6}, "out_back"),
	Keys.k(0.78, [56, 60, 116], [-50, 88, 34], {"torso": -5, "spine": -3, "squash": -0.03, "head": 1, "legF": 26, "kneeF": 18, "legB": -22, "kneeB": 8}, "in_out_quad"),
	Keys.k(1.0, PAN0, LEFT0, {}, "settle"),
], {"lag": {"head": 0.03}})

## 3. The bonk: both hands, up off the floor with the pan far behind his hat, and down with all his weight.
static var C_BONK: Array = Rig.clip(STANCE_K, [
	_two(0.0, [40, 60, 124], 40.0, {"torso": 10, "spine": 6, "squash": -0.12, "rootX": -2, "head": 2, "legF": 40, "kneeF": 44, "legB": -34, "kneeB": 8}),
	_two(0.12, [136, 26, 192], 14.0, {"torso": -10, "spine": -9, "twist": -3, "squash": 0.08, "rootX": -5, "rootY": -4, "head": 14, "legF": 26, "kneeF": 6, "legB": -24, "kneeB": 4}, "out_quad"),
	_two(0.24, [164, 14, 222], 20.0, {"torso": -19, "spine": -16, "twist": -5, "hips": 4, "squash": 0.14, "rootX": -5, "rootY": -17, "air": 1.0, "head": 26, "legF": 32, "kneeF": 56, "legB": -10, "kneeB": 66, "strAF": 0.14}, "out_quad"),
	_two(0.355, [170, 14, 232], 24.0, {"torso": -22, "spine": -18, "twist": -6, "hips": 4, "squash": 0.13, "rootX": -4, "rootY": -19, "air": 1.0, "head": 30, "legF": 34, "kneeF": 62, "legB": -8, "kneeB": 74, "strAF": 0.14}),
	_two(0.387, [120, 12, 164], 40.0, {"torso": 10, "spine": 2, "twist": 2, "squash": 0.04, "rootX": 8, "rootY": -9, "air": 1.0, "head": -2, "legF": 48, "kneeF": 48, "legB": -26, "kneeB": 34}, "in_quad"),
	_two(0.42, [60, 4, 76], 70.0, {"torso": 44, "spine": 22, "twist": 8, "hips": -6, "squash": -0.18, "rootX": 17, "head": -24, "legF": 58, "kneeF": 80, "legB": -49, "kneeB": 0, "strAF": 0.1}, "in_cubic"),
	_two(0.51, [60, 4, 90], 70.0, {"torso": 45, "spine": 22, "twist": 8, "hips": -6, "squash": -0.17, "rootX": 17, "head": -24, "legF": 58, "kneeF": 80, "legB": -49, "kneeB": 0, "strAF": 0.06}),
	_two(0.64, [56, 26, 108], 58.0, {"torso": 27, "spine": 11, "twist": 5, "squash": -0.02, "rootX": 12, "head": -8, "legF": 48, "kneeF": 54, "legB": -41, "kneeB": 0}, "out_back"),
	Keys.k(0.82, [24, 66, 94], [-18, 84, 60], {"torso": 12, "spine": 5, "twist": 3, "squash": -0.02, "rootX": 6, "head": -1, "legF": 40, "kneeF": 35, "legB": -30, "kneeB": 0}, "in_out_quad"),
	Keys.k(1.0, PAN0, LEFT0, {"torso": 3, "rootX": 1}, "settle"),
], {"lag": {"head": 0.025}})

## 볶기, in three parts that both casts are made of: the shove under them and the toss, the wait below, the
## catch. `t0` .. `t1` = when the pan is under them; `t2` = when they are back in it.
static func _shove(t0: float, t1: float, u: float) -> Array:
	return [
		_two(lerpf(t0, t1, 0.0), [10, 66, 70], 50.0, {"torso": 10, "spine": 6, "squash": -0.10, "rootX": -2, "head": 0, "legF": 40, "kneeF": 44, "legB": -34, "kneeB": 6}),
		_two(lerpf(t0, t1, 0.45), [-64, 26, -48], 30.0, {"torso": 14, "spine": 12, "twist": -7, "hips": 3, "squash": -0.2, "rootX": -12, "head": -2, "legF": 48, "kneeF": 40, "legB": -24, "kneeB": 52}, "out_quad"),
		_two(lerpf(t0, t1, 0.82), [-76, 22, -62], 26.0, {"torso": 16, "spine": 13, "twist": -8, "hips": 3, "squash": -0.23, "rootX": -15, "head": -3, "legF": 48, "kneeF": 38, "legB": -22, "kneeB": 58}),
		_two(t1, [44, 6, 78], 64.0, {"torso": 52, "spine": 26, "twist": 10, "hips": -6, "squash": -0.2, "rootX": 20, "head": -30, "legF": 66, "kneeF": 72, "legB": -52, "kneeB": 0, "strAF": 0.12, "strLB": 0.08}, "in_cubic"),
		_two(t1 + 2.0 * u, [48, 6, 84], 64.0, {"torso": 51, "spine": 26, "twist": 10, "hips": -6, "squash": -0.19, "rootX": 21, "head": -30, "legF": 66, "kneeF": 72, "legB": -52, "kneeB": 0, "strAF": 0.12, "strLB": 0.08}),
	]


## ... up onto his toes with the pan thrown over his head, and down again under what flies.
static func _fling(t1: float, t2: float, u: float) -> Array:
	return [
		_two(t1 + 7.0 * u, [146, 6, 158], 50.0, {"torso": -17, "spine": -17, "twist": -5, "hips": 4, "squash": 0.17, "rootX": 6, "rootY": -8, "head": -4, "legF": 27, "kneeF": 2, "legB": -30, "kneeB": 2, "strAF": 0.14}, "out_cubic", 1),
		_two(t1 + 12.0 * u, [150, 8, 166], 46.0, {"torso": -19, "spine": -18, "twist": -5, "hips": 4, "squash": 0.14, "rootX": 6, "rootY": -6, "head": -6, "legF": 27, "kneeF": 2, "legB": -30, "kneeB": 2, "strAF": 0.08}),
		_two(lerpf(t1, t2, 0.46), [52, 62, 104], 58.0, {"torso": -7, "spine": -9, "squash": -0.10, "rootX": 1, "head": -16, "legF": 42, "kneeF": 48, "legB": -34, "kneeB": 10}, "in_out_quad"),
		_two(lerpf(t1, t2, 0.60), [58, 58, 106], 58.0, {"torso": -10, "spine": -10, "squash": 0.02, "rootX": 11, "head": -18, "legF": 34, "kneeF": 44, "legB": -34, "kneeB": 2}, "in_out_sine"),
		_two(lerpf(t1, t2, 0.74), [58, 58, 105], 58.0, {"torso": -8, "spine": -10, "squash": -0.07, "rootX": 5, "head": -18, "legF": 38, "kneeF": 38, "legB": -30, "kneeB": 22}, "in_out_sine"),
		_two(t2 - 4.0 * u, [72, 46, 108], 58.0, {"torso": -10, "spine": -11, "squash": 0.05, "rootX": 9, "head": -18, "legF": 28, "kneeF": 16, "legB": -30, "kneeB": 4}, "in_out_sine"),
	]


static func _catch(t2: float, u: float) -> Array:
	return [
		_two(t2, [34, 22, 82], 66.0, {"torso": 40, "spine": 24, "twist": 6, "hips": -5, "squash": -0.26, "rootX": 15, "head": -28, "legF": 60, "kneeF": 84, "legB": -50, "kneeB": 6}, "in_cubic"),
		_two(t2 + 5.0 * u, [30, 24, 78], 66.0, {"torso": 42, "spine": 25, "twist": 6, "hips": -5, "squash": -0.28, "rootX": 15, "head": -29, "legF": 60, "kneeF": 85, "legB": -50, "kneeB": 6}),
		_two(t2 + 11.0 * u, [48, 38, 104], 60.0, {"torso": 14, "spine": 6, "twist": 3, "squash": 0.04, "rootX": 10, "head": -6, "legF": 40, "kneeF": 40, "legB": -36, "kneeB": 0}, "out_back"),
	]


static func _toss_clip(parts: Array, end_t: float) -> Array:
	parts.append(Keys.k(end_t, [22, 68, 94], [-30, 88, 60], {"torso": 7, "spine": 4, "twist": 2, "squash": -0.02, "rootX": 5, "head": -1, "legF": 34, "kneeF": 28, "legB": -28, "kneeB": 2}, "in_out_quad"))
	parts.append(Keys.k(1.0, PAN0, LEFT0, {"torso": 1, "rootX": 1}, "settle"))
	return Rig.clip(STANCE_K, parts, {"lag": {"head": 0.015}})


static var C_TOSS: Array = _toss_clip(_shove(0.0, SK_T1, 1.0 / (SK_DUR * 60.0)) + _fling(SK_T1, SK_T2, 1.0 / (SK_DUR * 60.0))
	+ _catch(SK_T2, 1.0 / (SK_DUR * 60.0)), 0.93)
## ... awakened: he sinks with what lands in the wok and flings it straight up again.
static var C_TOSS2: Array = _toss_clip(_shove(0.0, SK2_T1, 1.0 / (SK2_DUR * 60.0)) + _fling(SK2_T1, SK2_T2, 1.0 / (SK2_DUR * 60.0))
	+ _catch(SK2_T2, 1.0 / (SK2_DUR * 60.0)).slice(0, 2) + _fling(SK2_T2 + 1.0 / (SK2_DUR * 60.0), SK2_T3, 1.0 / (SK2_DUR * 60.0))
	+ _catch(SK2_T3, 1.0 / (SK2_DUR * 60.0)), 0.95)

## The awakening: he takes hold of his hat and pulls until it gives, whirls the pan once behind him and
## brings a wok down in front of him.
static var C_CINE: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [8, 70, 90], [-20, 90, 60], {"torso": 6, "spine": 5, "squash": -0.08, "head": 4, "legF": 34, "kneeF": 32, "legB": -30, "kneeB": 4}),
	Keys.k(CINE_T_GRAB, [2, 60, 74], [-122, -50, 56], {"torso": 8, "spine": 8, "squash": -0.15, "head": 10, "legF": 44, "kneeF": 56, "legB": -40, "kneeB": 6}, "out_quad"),
	Keys.k(0.20, [0, 58, 70], [-128, -48, 56], {"torso": 2, "spine": 4, "squash": -0.08, "head": 4, "legF": 40, "kneeF": 46, "legB": -36, "kneeB": 6}, "in_out_sine"),
	Keys.k(0.24, [0, 58, 70], [-122, -52, 56], {"torso": 6, "spine": 6, "squash": -0.14, "head": 8, "legF": 43, "kneeF": 54, "legB": -39, "kneeB": 6}, "in_out_sine"),
	Keys.k(0.31, [-2, 56, 66], [-136, -40, 56], {"torso": -3, "spine": 1, "squash": -0.03, "head": 0, "legF": 36, "kneeF": 38, "legB": -32, "kneeB": 6}, "in_out_sine"),
	Keys.k(CINE_T_HAT, [-24, 40, 40], [-156, -26, 50], {"torso": -10, "spine": -9, "squash": 0.17, "rootY": -6, "head": -4, "legF": 26, "kneeF": 2, "legB": -26, "kneeB": 2, "strAB": 0.16}, "in_cubic"),
	Keys.k(0.42, [-30, 40, 32], [-166, -14, 46], {"torso": -11, "spine": -9, "squash": 0.12, "rootY": -5, "head": -6, "legF": 26, "kneeF": 2, "legB": -26, "kneeB": 2}),
	Keys.k(CINE_T_WOK, [-104, 8, -124], [-290, 20, 8], {"torso": -14, "spine": -10, "twist": -9, "squash": -0.12, "rootX": -9, "head": 9, "legF": 40, "kneeF": 6, "legB": -16, "kneeB": 40}, "in_out_quad"),
	Keys.k(0.575, [-110, 8, -132], [-284, 16, 6], {"torso": -17, "spine": -12, "twist": -10, "squash": -0.15, "rootX": -11, "head": 11, "legF": 42, "kneeF": 6, "legB": -14, "kneeB": 44}),
	_two(0.64, [162, 16, 216], 16.0, {"torso": -20, "spine": -17, "twist": -5, "hips": 4, "squash": 0.15, "rootX": -4, "rootY": -20, "air": 1.0, "head": 26, "legF": 32, "kneeF": 58, "legB": -10, "kneeB": 66, "strAF": 0.08}, "out_quad"),
	_two(0.69, [170, 14, 230], 22.0, {"torso": -25, "spine": -20, "twist": -6, "hips": 4, "squash": 0.13, "rootX": -4, "rootY": -22, "air": 1.0, "head": 30, "legF": 34, "kneeF": 62, "legB": -8, "kneeB": 74, "strAF": 0.08}),
	_two(CINE_T_SLAM, [54, 4, 80], 70.0, {"torso": 47, "spine": 25, "twist": 8, "hips": -6, "squash": -0.24, "rootX": 17, "head": -26, "legF": 60, "kneeF": 84, "legB": -50, "kneeB": 0, "strAF": 0.1}, "in_cubic"),
	_two(0.79, [52, 4, 78], 70.0, {"torso": 48, "spine": 25, "twist": 8, "hips": -6, "squash": -0.22, "rootX": 17, "head": -26, "legF": 60, "kneeF": 84, "legB": -50, "kneeB": 0, "strAF": 0.06}),
	_two(0.88, [46, 40, 104], 60.0, {"torso": 14, "spine": 6, "twist": 3, "squash": 0.03, "rootX": 10, "head": -4, "legF": 40, "kneeF": 40, "legB": -36, "kneeB": 0}, "out_back"),
	Keys.k(1.0, PAN0, LEFT0, {}, "in_out_quad"),
])


## The win gesture: the empty pan is tossed up, turns over once and lands in his fist again (_win_air); he goes
## down a little under it, and then he is proud of it.
const W_TOSS := 0.23
const W_CATCH := 0.52
const W_HIGH := 46.0                 # how far it flies over his hand
static var C_WIN: Array = Rig.clip(STANCE_K, [
	{"t": 0.0, "p": {}},
	Keys.k(0.13, [-16, 74, 78], LEFT0, {"torso": 9, "spine": 7, "squash": -0.10, "head": 3, "legF": 26, "kneeF": 28, "legB": -23, "kneeB": 16}, "out_quad"),
	Keys.k(W_TOSS, [36, 66, 112], LEFT0, {"torso": -7, "spine": -6, "squash": 0.08, "head": -4, "legF": 16, "kneeF": 0, "legB": -16, "kneeB": 0}, "in_quad"),
	Keys.k(0.31, [44, 74, 112], LEFT0, {"torso": -9, "spine": -8, "squash": 0.05, "head": -8, "legF": 17, "kneeF": 1, "legB": -16, "kneeB": 0}, "out_quad"),
	Keys.k(W_CATCH - 0.05, [34, 70, 106], LEFT0, {"torso": -6, "spine": -5, "squash": 0.02, "head": -6, "legF": 18, "kneeF": 4, "legB": -17, "kneeB": 2}, "in_out_sine"),
	Keys.k(W_CATCH, [30, 68, 102], LEFT0, {"torso": -2, "spine": -2, "squash": -0.01, "head": -2, "legF": 20, "kneeF": 8, "legB": -18, "kneeB": 5}, "in_quad"),
	Keys.k(0.59, [2, 70, 86], LEFT0, {"torso": 7, "spine": 5, "squash": -0.10, "head": 6, "legF": 27, "kneeF": 30, "legB": -22, "kneeB": 16}, "out_quad"),
	Keys.k(0.68, [30, 74, 108], [-58, 106, 57], {"torso": -10, "spine": -8, "twist": 1, "squash": 0.04, "head": -2, "legF": 19, "kneeF": 0, "legB": -16, "kneeB": 0}, "out_back"),
	Keys.k(0.87, [28, 74, 106], [-58, 106, 57], {"torso": -9, "spine": -7, "twist": 1, "squash": 0.01, "head": -2, "legF": 19, "kneeF": 2, "legB": -16, "kneeB": 2}, "in_out_sine"),
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})


## 0 .. 1 while the pan is in the air at `f` of the gesture, else -1.
static func _win_air(f: float) -> float:
	return (f - W_TOSS) / (W_CATCH - W_TOSS) if f > W_TOSS and f < W_CATCH else -1.0


## One body in the air (볶기).
class Fly:
	var e: Enemy
	var t: float = 0.0
	var dur: float = 0.8
	var from: Vector2
	var to: Vector2
	var h: float = 100.0
	var spin: float = 0.0        # how far it turns in all (whole turns)
	var rot: float = 0.0


class Burn:
	var e: Enemy
	var left: int = 0
	var next: float = 0.0
	var who: StringName = &""            # the card that set it alight (Tally)
	var k: float = 1.0                   # how hard it burns


## The colour of his hits (Player.job_accent).
var accent: Color = Pal.COOK

var _acts: Array[Dictionary] = []
var _act_toss: Dictionary = {}
var _act_toss2: Dictionary = {}
var _look_awake: bool = false

# the pan
var _heat: int = 0                # bodies hit since it was last hot
var _hot_until: float = -1.0
var _warm: float = 0.0            # what the picture shows: 0 .. 1, a beat behind the count
var _burns: Array[Burn] = []
# the toss
var _fly: Array[Fly] = []
var _up := {}                   # who of them comes down with the pan (a flight ends in the very step of the catch: which of the two came first was luck)
var _caught: Array[Enemy] = []    # everyone the first blow of the cast hit
# the hat: its top is on a loose spring behind the head
var _sway: float = 0.0
var _sway_v: float = 0.0
var _puff: float = 0.0
var _puff_v: float = 0.0
var _head_was: Vector2 = Vector2.ZERO
# what is in the pan (an egg): px over the pan, and how far it has turned over
var _hop: float = 0.0
var _flip: float = 0.0
var _pull: float = 0.0            # the awakening: he pulls it longer ...
var _old_pan: bool = false        # ... and still holds the small pan

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg: bool = false
var _leg_heat: bool = false
var _guard_until: float = -1.0      # 전용 팬 뒤에 숨기
var _leg_n: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"cook"
	name = "요리사"
	title = "뜨거운 프라이팬"
	tags = "근접 / 모아 치기 / 쉬움"
	tagline = "팬을 달궈 때리고, 적을 한꺼번에 던져 올린다."
	glyph = "요"
	base_stats = {"max_hp": 150.0, "atk": 10.6, "aspd": 0.97, "move": 250.0, "def": 0.25, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "볶기"
	skill_icon = &"cook_toss"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 160.0
	engage_range = 106.0
	stance = STANCE_K
	run_style = RUN_K
	moves = {&"start": [M_START, 0.24], &"stop": [M_STOP, 0.56], &"turn": [M_TURN, 0.34], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.65, "accel": 1.0, "stop": 0.95}
	awake_gain = {"max_hp": 35.0, "atk": 0.20, "aspd": 0.10}
	awaken_name = "주방장"
	awaken_title = "요리사 각성"
	awaken_tagline = "모자가 높아지고, 큰 팬으로 두 번 볶는다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"cook_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_FORE, "move": 0.75, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.6, "aim_back": 0.0, "strike_t": STRIKE[0], "lunge": {"from": 0.29, "to": STRIKE[0] - 0.01, "dist": 32.0, "stop": 38.0},
			"events": [{"t": STRIKE[0] - 0.06, "fn": _snd_swing}, {"t": STRIKE[0], "fn": _fore_hit}],
		},
		{
			"id": &"cook_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_BACK, "move": 0.75, "cancel": 0.64, "blend": 0.034,
			"aim_pose": 0.5, "aim_back": 0.0, "strike_t": STRIKE[1], "lunge": {"from": 0.27, "to": STRIKE[1], "dist": 22.0, "stop": 38.0},
			"events": [{"t": STRIKE[1] - 0.06, "fn": _snd_swing}, {"t": STRIKE[1], "fn": _back_hit}],
		},
		{
			"id": &"cook_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_BONK, "move": 0.75, "cancel": 0.74, "blend": 0.034, "legs": false,
			"aim_pose": 0.3, "aim_back": 1.0, "strike_t": STRIKE[2], "lunge": {"from": 0.30, "to": STRIKE[2] - 0.01, "dist": 38.0, "stop": 38.0},
			"events": [{"t": STRIKE[2] - 0.07, "fn": _snd_bonk}, {"t": STRIKE[2], "fn": _bonk_hit}],
		},
	]
	_act_toss = {
		"id": &"cook_toss", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": C_TOSS, "move": 0.0, "aim_range": 230.0, "aim_pose": 0.15, "aim_back": 1.0,
		"iframes": [0.0, SK_T2], "armor": [0.0, 0.86], "cancel": 0.86, "blend": 0.034, "lunge": {"from": SK_T1 * 0.84, "to": SK_T1, "dist": 26.0, "stop": 44.0},
		"on_start": _toss_start,
		"events": [{"t": 0.05, "fn": _toss_drag}, {"t": SK_T1 - 0.03, "fn": _snd_shove}, {"t": SK_T1, "fn": _toss_up}, {"t": SK_T2, "fn": _toss_down}],
		"strikes": [SK_T1, SK_T2],
	}
	_act_toss2 = {
		"id": &"cook_toss", "kind": &"skill", "dur": SK2_DUR, "aspd": false, "clip": C_TOSS2, "move": 0.0, "aim_range": 250.0, "aim_pose": 0.15, "aim_back": 1.0,
		"iframes": [0.0, SK2_T3], "armor": [0.0, 0.9], "cancel": 0.9, "blend": 0.034, "lunge": {"from": SK2_T1 * 0.84, "to": SK2_T1, "dist": 26.0, "stop": 44.0},
		"on_start": _toss_start,
		"strikes": [SK2_T1, SK2_T2, SK2_T3],
		"events": [{"t": 0.036, "fn": _toss_drag}, {"t": SK2_T1 - 0.022, "fn": _snd_shove}, {"t": SK2_T1, "fn": _toss_up}, {"t": SK2_T2, "fn": _toss_again},
			{"t": SK2_T3, "fn": _toss_down}],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_heat = 0
	_hot_until = -1.0
	_guard_until = -1.0
	_burns.clear()
	_fly.clear()
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.on(&"basic_hit", _on_basic_hit, &"job")
	p.on(&"kill", _on_kill, &"job")
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"stage_start", _on_stage_start, &"job")
	p.keep(&"cook_pan", _pack_heat, _set_heat)
	p.keep_vars(&"cook_guard", self, [], [&"_guard_until"])
	p.keep(&"cook_burns", _pack_burns, _set_burns)


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_toss2 if awakened else _act_toss


func update(p: Player, dt: float) -> void:
	_tick_pan(p, dt)
	_tick_fly(dt)
	_tick_hat(p, dt)
	if absf(G.t - _big_seen) > 0.15:
		_big_f = 0.0                     # nobody draws the great pan any more: he holds his own
	engage_range = 106.0 * _reach_mul()
	if p.acting():
		_hop = move_toward(_hop, 0.0, 320.0 * dt)
		_flip = 0.0


func open_clip() -> Dictionary:
	return open_move(&"cook_open", C_OPEN, 0.96, {"events": [{"t": O_TOSS - 0.03, "fn": _open_toss}, {"t": O_CATCH, "fn": _open_catch}]})


func _open_toss(_p: Player) -> void:
	Sfx.play(&"swing_1", 0.26, 1.2)


func _open_catch(_p: Player) -> void:
	Sfx.play(&"jump_land", 0.4, 1.5)


func win_clip() -> Dictionary:
	return win(&"cook_win", C_WIN, 0.80, [0.62, 0.87], {"events": [{"t": W_TOSS, "fn": _win_toss}, {"t": W_CATCH, "fn": _win_catch}]})


func _win_toss(_p: Player) -> void:
	Sfx.play(&"swing_1", 0.3, 1.3)


func _win_catch(_p: Player) -> void:
	Sfx.play(&"hit_cook", 0.4, 1.2)


## Every few seconds he gives the pan a toss: the egg goes up, turns over and slaps down again.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	_hop = 0.0
	_flip = 0.0
	var u := fposmod(time + 2.2, 3.7) / 0.86
	if u < 1.0:
		var dip := sin(clampf(u / 0.24, 0.0, 1.0) * PI)
		var up := sin(clampf((u - 0.18) / 0.34, 0.0, 1.0) * PI)
		var give := sin(clampf((u - 0.7) / 0.3, 0.0, 1.0) * PI)
		out[Rig.ARM_F] += -16.0 * dip + 26.0 * up - 13.0 * give
		out[Rig.ELBOW_F] += 9.0 * up
		out[Rig.WEAPON_F] += 9.0 * up + 6.0 * dip + 4.0 * give
		out[Rig.TORSO] += 5.0 * dip - 5.0 * up + 3.0 * give
		out[Rig.SQUASH] += -0.06 * dip + 0.05 * up - 0.05 * give
		out[Rig.HEAD] -= 9.0 * sin(clampf((u - 0.25) / 0.5, 0.0, 1.0) * PI)
		var fly := clampf((u - 0.3) / 0.42, 0.0, 1.0)
		_hop = 36.0 * 4.0 * fly * (1.0 - fly)
		_flip = fly
	var st := p.stop_frac() if p != null else -1.0
	if st >= 0.0:
		# (it leaves the pan when that is hauled back, and drops into it again)
		var fly := clampf((st - 0.4) / 0.44, 0.0, 1.0)
		_hop = 24.0 * 4.0 * fly * (1.0 - fly)
		_flip = 0.0
	_level(out, 0.0)


## Round hops, his weight over the left leg, over the right: his belly leads, his hat nods, and the pan is held out in
## front of it all like something he must not spill. The egg in it is always a moment behind.
func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * RUN_RATE
	Rig.run(out, stance, ph, run_style)
	var s1 := sin(ph + 0.5)
	var s2 := sin(ph * 2.0 - 0.6)
	out[Rig.TORSO] += 11.0 * s1
	out[Rig.SPINE] -= 7.0 * s1
	out[Rig.HEAD] -= 11.0 * sin(ph - 0.1)
	out[Rig.HIPS] += 3.0 * s1
	out[Rig.ARM_F] = 26.0 + 7.0 * s1 + 5.0 * s2
	out[Rig.ELBOW_F] = 60.0 + 9.0 * s2
	out[Rig.WEAPON_F] = 101.0 + 7.0 * s2 - out[Rig.ARM_F] - out[Rig.ELBOW_F]
	var u := fposmod(ph / PI + 0.62, 1.0)                 # one hop of it for every one of his: a high one, a low one
	var tall := 13.0 if fposmod(ph / PI + 0.62, 2.0) < 1.0 else 7.0
	_hop = tall * maxf(0.0, 4.0 * u * (1.0 - u) - 0.12)
	_flip = 0.0
	_level(out, 5.0 * s2)


## The pan's turn about its handle stays what it is whatever the empty hand does.
static func _level(out: PackedFloat32Array, more: float) -> void:
	out[Rig.WEAPON_B] = LEFT0[2] + more - out[Rig.ARM_B] - out[Rig.ELBOW_B]


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("프라이팬 세 번", "두 번 치고, 내려찍어 기절시킨다.",
			[["첫째", MULT[0], "b1"], ["둘째", MULT[1], "b2"], ["내려찍기", MULT[2], "b3"]], [["닿는 거리", share(REACH[0])], ["내려찍기의 기절", sec(BONK_STUN)]]),
		fact("특성", "달군 팬", "평타로 맞힌 적의 수를 센다. 다 차면 팬이 뜨거워져 더 아프고, 맞은 적에게 불이 붙는다.",
			[["달구기까지", "%d번 맞히기" % HEAT_NEED, "t_need"], ["뜨거운 시간", sec(HOT_TIME), "t_hot"], ["뜨거운 평타", "피해 +" + pct(HOT_BONUS), "t_bonus"], ["불, %s 동안 모두" % sec(BURN_TICKS * BURN_EVERY), pct(BURN_TICKS * BURN_MULT), "t_burn"]]),
		fact("스킬", skill_label, "앞의 적을 모두 팬에 담아 던져 올린다. 한데 모여 떨어지며 또 맞는다. 던지는 동안 맞지 않는다.",
			[["한 적에게", "%s + %s" % [pct(SK_MULT1), pct(SK_MULT2)], "skill"], ["쿨타임", sec(skill_cd), "cd"], ["무적", sec(SK_T2 * SK_DUR), "inv"], ["담는 거리", share(SK_REACH)]]),
		fact("각성", awaken_name, "큰 팬으로 두 번 던져 올린다. 평타도 크고 무거워진다.",
			gain_nums(awake_gain, awake_heal) + [["평타의 피해", "+" + pct(WOK_DMG)], ["평타의 거리", "+" + pct(WOK_REACH)], ["뜨거운 시간", sec(HOT_TIME_AWAKE)],
			["스킬, 한 적에게", "%s + %s + %s" % [pct(SK2_MULT1), pct(SK2_MULT2), pct(SK2_MULT3)], "a_skill"], ["무적", sec(SK2_T3 * SK2_DUR), "a_inv"]]),
		fact("강점", "", "뭉친 적을 한 번에 던져 올리고, 여럿을 칠수록 팬이 빨리 달궈진다."),
		fact("약점", "", "적이 하나뿐이면 팬이 늦게 달궈진다. 흩어져서 쏘는 적이 까다롭다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 두 번 치고, 내려찍어 기절시킨다", "특성 · 달군 팬: %s번 맞히면 %s 평타 +%s, 불붙인다" % [str(HEAT_NEED), sec(HOT_TIME), pct(HOT_BONUS)], "스킬 · 볶기: 앞의 적을 모두 던져 올린다 %s" % [pct(SK_MULT1 + SK_MULT2)]]


func awaken_lines() -> Array[String]:
	return ["볶기로 두 번 던져 올린다. 모두 %s" % [pct(SK2_MULT1 + SK2_MULT2 + SK2_MULT3)], "큰 팬이라 평타가 %s 더 아프고, 더 멀리 닿는다" % pct(WOK_DMG), "달군 팬이 %s 동안 뜨겁다" % sec(HOT_TIME_AWAKE)]


# --- 달군 팬 ---------------------------------------------------------------------------------------------------

func hot() -> bool:
	return G.t < _hot_until


func heat_need() -> int:
	if _leg:
		return LEG_HEAT_NEED
	return TR_QUICK if has_trait(&"quick") else HEAT_NEED


func hot_time() -> float:
	if _leg:
		return LEG_HOT_TIME
	return (HOT_TIME_AWAKE if awakened else HOT_TIME) + (TR_LONG if has_trait(&"long") else 0.0)


## For a run that is left and taken up again: the count, or 100 + the seconds it is still hot.
func _pack_heat() -> float:
	return 100.0 + _hot_until - G.t if hot() else float(_heat)


func _set_heat(v: float) -> void:
	_heat = 0 if v >= 100.0 else int(v)
	_hot_until = G.t + v - 100.0 if v > 100.0 else -1.0


## ... and whom his fire is on.
func _pack_burns() -> Array:
	var out: Array = []
	for b in _burns:
		if is_instance_valid(b.e):
			out.append([FightSave.foe_num(b.e.get_instance_id()), b.left, b.next - FightSave.now, b.k, b.who])
	return out


func _set_burns(list: Array) -> void:
	for a: Array in list:
		var e := FightSave.foe(int(a[0]))
		if e != null:
			_ignite(e, StringName(a[4]) if a.size() > 4 else &"", float(a[3]) if a.size() > 4 else 1.0)
			_burns[-1].left = int(a[1])
			_burns[-1].next = G.t + float(a[2])


func _on_stage_start(_stage: int) -> void:
	_burns.clear()
	_fly.clear()
	_up.clear()
	_caught.clear()


func _on_pre_hit(h: Hit, e: Enemy) -> void:
	if h.echo or not h.is_direct():
		return
	var k := 1.0
	if h.src == &"basic" and hot():
		k += HOT_BONUS
		Tally.more(h, Tally.OWN, k)
		h.accent = Pal.COOK
	if has_trait(&"air") and (e.z > 0.5 or _up.has(e.get_instance_id())):
		k *= 1.0 + TR_AIR
		Tally.more(h, &"trait:cook:air", 1.0 + TR_AIR)
	h.mult *= k
	h.flat *= k


## Every body a basic hits warms the pan; the hot pan sets it on fire.
func _on_basic_hit(h: Hit, e: Enemy) -> void:
	if h.echo:
		return
	if hot():
		_ignite(e)
		return
	_heat += 1
	if _heat >= heat_need():
		_heat = 0
		_hot_until = G.t + hot_time()
		if G.player != null:
			G.player.set_buff(&"cook_hot", "달", hot_time())
			_fx_hot(G.player)


func _ignite(e: Enemy, who: StringName = &"", k: float = 1.0) -> void:
	if e.dead:
		return
	for b in _burns:
		if b.e == e:
			b.left = BURN_TICKS
			if k >= b.k:                 # (a plain flame does not calm a big one)
				b.who = who
				b.k = k
			return
	var b := Burn.new()
	b.e = e
	b.who = who
	b.k = k
	b.left = BURN_TICKS
	b.next = G.t + BURN_EVERY
	_burns.append(b)


func _tick_pan(p: Player, dt: float) -> void:
	var want := 1.0 if hot() else minf(float(_heat) / float(heat_need()), 0.95)
	_warm = move_toward(_warm, want, dt * 7.0)
	for i in range(_burns.size() - 1, -1, -1):
		var b := _burns[i]
		if not is_instance_valid(b.e) or b.e.dead or b.left <= 0:
			_burns.remove_at(i)
			continue
		if G.t < b.next:
			continue
		b.next += BURN_EVERY
		b.left -= 1
		var h := Hit.make(&"dot", BURN_MULT * b.k, &"dot").with_tag(&"cook_burn").with_origin(p.position).with_by(b.who)
		h.can_crit = false
		h.no_flinch = true
		h.silent = true
		p.world.hit_one(b.e, h)


## 전용 옮겨붙는 불: what burns when it dies sets the nearest ones on fire, twice as hard as the pan does.
func _on_kill(_h: Hit, e: Enemy) -> void:
	if not has_trait(&"spread"):
		return
	var was := false
	for b in _burns:
		was = was or b.e == e
	if not was:
		return
	var from := e.position
	var got := 0
	var list := e.world.enemies_in_circle(from, TR_SPREAD_R)
	list.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.position.distance_squared_to(from) < b.position.distance_squared_to(from))
	for o in list:
		if o == e or o.dead or _burns_big(o):
			continue
		_ignite(o, &"trait:cook:spread", TR_SPREAD_K)
		_fx_jump(e, o)
		got += 1
		if got >= TR_SPREAD:
			return


func _burns_big(e: Enemy) -> bool:
	for b in _burns:
		if b.e == e:
			return b.k >= TR_SPREAD_K
	return false


# --- basics ---------------------------------------------------------------------------------------------------

func _reach_mul() -> float:
	return (1.0 + WOK_REACH if awakened else 1.0) * (1.0 + TR_REACH if has_trait(&"reach") and hot() else 1.0)


func _mult(i: int) -> float:
	return MULT[i] * (1.0 + WOK_DMG if awakened else 1.0)


func _pan(i: int, feel: StringName) -> Hit:
	var h := Hit.make(&"basic", _mult(i), feel)
	Tally.made(h, Tally.AWAKEN, _mult(i) / MULT[i])
	return h


func _fore_hit(p: Player) -> void:
	var r := REACH[0] * _reach_mul()
	_fx_fore(p, r * p.area())
	p.melee(_pan(0, &"medium").with_tag(&"cook_1").with_knock(32.0), r, HALF[0])


func _back_hit(p: Player) -> void:
	var r := REACH[1] * _reach_mul()
	_fx_back(p, r * p.area())
	p.melee(_pan(1, &"medium").with_tag(&"cook_2").with_knock(20.0, TR_AIR_H if has_trait(&"air") else 24.0), r, HALF[1])


func _bonk_hit(p: Player) -> void:
	var r := REACH[2] * _reach_mul()
	_fx_bonk(p, r * p.area())
	p.melee(_pan(2, &"heavy").with_tag(&"cook_3").with_knock(24.0).with_stun(BONK_STUN + (TR_BONK if has_trait(&"bonk") else 0.0)), r, HALF[2])


# --- 볶기 -----------------------------------------------------------------------------------------------------

func _on_pre_hurt(h: Hit) -> void:
	if G.t < _guard_until:
		h.amount *= 1.0 - TR_GUARD


func _toss_start(p: Player) -> void:
	_caught.clear()
	Sfx.play(&"sheathe", 0.7, 0.7)
	_fx_big_pan(p, [SK2_T1, SK2_T2, SK2_T3] if awakened else [SK_T1, SK_T2], SK2_DUR if awakened else SK_DUR, &"cook_toss")


## 전용 끌어 담기: whoever stands a little too far is pulled to where the pan will reach.
func _toss_drag(p: Player) -> void:
	if not has_trait(&"drag"):
		return
	for e in p.world.enemies_in_sector(p.position, (SK_REACH + TR_DRAG) * p.area(), p.aim, deg_to_rad(SK_HALF)):
		if e.is_boss or e.armored():
			continue
		var v := p.position - e.position
		var far := minf(TR_DRAG * (0.5 if e.is_elite or e.is_champ else 1.0), v.length() - 60.0 - e.radius)
		if far > 4.0:
			e.knockback(v, far)
			_fx_drag(e, v.normalized(), far)


func _toss_up(p: Player) -> void:
	_scoop(p, &"skill", SK2_MULT1 if awakened else SK_MULT1, _air_time(0), &"cook_toss_up")


func _toss_again(p: Player) -> void:
	_drop(p, &"skill", SK2_MULT2, &"cook_toss_mid", _air_time(1))


func _toss_down(p: Player) -> void:
	_drop(p, &"skill", SK2_MULT3 if awakened else SK_MULT2, &"cook_toss_down", 0.0)
	if has_trait(&"guard"):
		_guard_until = G.t + TR_GUARD_T
		p.set_buff(&"cook_guard", "숨", TR_GUARD_T)


func _air_time(leg: int) -> float:
	if awakened:
		return (SK2_T2 - SK2_T1 if leg == 0 else SK2_T3 - SK2_T2) * SK2_DUR
	return (SK_T2 - SK_T1) * SK_DUR


## The pan goes under everyone in front of him and up they go.
func _scoop(p: Player, src: StringName, mult: float, air: float, tag: StringName) -> void:
	var r := SK_REACH * p.area()
	_caught = p.world.enemies_in_sector(p.position, r, p.aim, deg_to_rad(SK_HALF))
	_fx_scoop(p, r)
	# a light mark on each: the pan under them is what must be seen
	if not _caught.is_empty():
		p.world.add_hitstop(0.075, true)
	var h := Hit.make(src, mult, &"light").with_tag(tag).with_knock(0.0).with_accent(Pal.COOK).with_origin(p.position)
	h.cast_id = p.cast_id
	p.world.strike_list(_caught, h)
	_throw(p, air)


## They are back in the pan: everyone who flew, whoever was too heavy to, and whoever stands there now.
## `again` > 0: and straight up once more.
func _drop(p: Player, src: StringName, mult: float, tag: StringName, again: float) -> void:
	var at := _heap(p)
	var list: Array[Enemy] = []
	for e in _caught:
		if is_instance_valid(e) and not e.dead:
			list.append(e)
	for e in p.world.enemies_in_circle(at, HEAP_R * p.area()):
		if e not in list:
			list.append(e)
	_caught = list
	_fx_drop(p, at, again > 0.0)
	if again > 0.0 and not list.is_empty():
		p.world.add_hitstop(0.075, true)
	var h := Hit.make(src, mult, &"light" if again > 0.0 else &"skill").with_tag(tag).with_knock(0.0 if again > 0.0 else 20.0).with_accent(Pal.COOK).with_origin(at)
	h.cast_id = p.cast_id
	if again <= 0.0:
		h.stun = LAND_STUN
	p.world.strike_list(list, h)
	_up.clear()
	_land_all()
	if again > 0.0:
		_throw(p, again)


func _heap(p: Player) -> Vector2:
	return Mx.clamp_to_rect(p.position + p.aim * HEAP * minf(p.area(), 1.4), Cfg.ARENA, Cfg.ARENA_PAD)


## Everyone still alive of the ones he caught leaves the floor; a boss does not.
func _throw(p: Player, air: float) -> void:
	_fly.clear()
	_up.clear()
	var at := _heap(p)
	var n := 0
	for e in _caught:
		if not is_instance_valid(e) or e.dead or e.is_boss:
			continue
		var f := Fly.new()
		f.e = e
		f.from = e.position
		if e.is_elite or e.is_champ or e.armor:
			f.dur = HOP_TIME
			f.h = HOP_H
			f.to = e.position
		else:
			# a loose heap: the first one in the middle, the others round it
			var ring := 0.0 if n == 0 else 15.0 + 7.0 * sqrt(float(n))
			f.to = Mx.clamp_to_rect(at + Vector2.from_angle(float(n) * 2.4) * ring * Vector2(1.0, 0.62), Cfg.ARENA, Cfg.ARENA_PAD)
			f.dur = air
			f.h = AIR_H * (0.86 + 0.28 * float((e.seed_id * 37) % 100) / 100.0) * (1.0 if air > 0.72 else 0.86)
			e.stun(air + 0.05)                 # whatever it was about to do comes to nothing
			_up[e.get_instance_id()] = true
			f.spin = TAU * (1.0 if e.seed_id % 2 == 0 else -1.0) * (1.0 if e.radius > 20.0 or n % 3 == 0 else 2.0)
			n += 1
		e.z = maxf(e.z, 1.0)
		_fly.append(f)


func _tick_fly(dt: float) -> void:
	for i in range(_fly.size() - 1, -1, -1):
		var f := _fly[i]
		if not is_instance_valid(f.e) or f.e.dead:
			_fly.remove_at(i)
			continue
		f.t += dt
		var u := minf(f.t / f.dur, 1.0)
		if u >= 1.0:
			_land(f)
			_fly.remove_at(i)
			continue
		# up like a shot, a long hang, down like a stone
		f.e.z = maxf(f.h * (1.0 - pow(absf(2.0 * u - 1.0), 2.3)), 1.0)
		f.e.vz = 0.0
		f.e.push = Vector2.ZERO
		f.e.position = f.from.lerp(f.to, smoothstep(0.0, 1.0, u))
		f.e.stagger_t = maxf(f.e.stagger_t, 0.06)        # nobody acts in the air
		f.rot = f.spin * smoothstep(0.0, 1.0, u)


func _land(f: Fly) -> void:
	f.e.z = 0.0
	f.e.vz = 0.0
	f.e.position = f.to
	f.e.pop_squash(1.3, 0.72)


func _land_all() -> void:
	for f in _fly:
		if is_instance_valid(f.e) and not f.e.dead:
			_land(f)
	_fly.clear()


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
		"id": &"cook_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "blend": 0.05,
		"on_start": _cine_start, "on_update": _cine_tick, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_GRAB, "fn": _cine_grab}, {"t": CINE_T_HAT, "fn": _cine_hat}, {"t": CINE_T_WOK, "fn": _cine_wok},
			{"t": CINE_T_SLAM, "fn": _cine_slam}, {"t": CINE_T_SLAM + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	_old_pan = true
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_grab(_p: Player) -> void:
	Sfx.play(&"sheathe", 0.8, 0.8)


## The hat gives a little with every pull.
func _cine_tick(_p: Player, t01: float, _dt: float) -> void:
	_pull = clampf((t01 - CINE_T_GRAB) / (CINE_T_HAT - CINE_T_GRAB), 0.0, 1.0) if t01 < CINE_T_HAT else 0.0


func _cine_hat(p: Player) -> void:
	_look_awake = true
	_pull = 0.0
	_puff_v = -9.0
	Sfx.play(&"mark_pop", 1.0, 0.8)
	Sfx.play(&"jump_land", 0.8, 1.2)
	G.haptic(2)
	_fx_cine_hat(p)


func _cine_wok(p: Player) -> void:
	_old_pan = false
	Sfx.play(&"swing_heavy", 0.9, 0.7)
	_fx_cine_wok(p)


func _cine_slam(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	_snd_clang(1.0, 0.7)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_slam(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"cook_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.COOK)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -120.0), "각성: 주방장", Pal.COOK, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	_pull = 0.0
	_old_pan = false
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"quick", "name": "빨리 달구기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "%s 번만 맞혀도 팬이 뜨거워진다" % cnt(TR_QUICK),
			"detail": "%s 번이 %s 번으로 준다. 한 번에 두 명을 맞히면 두 번으로 센다. 스테이지가 바뀌어도 이어 센다." % [cnt(HEAT_NEED), cnt(TR_QUICK)],
		},
		{
			"id": &"long", "name": "오래 뜨거운 팬", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "팬이 %s 더 오래 뜨겁다" % sec(TR_LONG),
			"detail": "%s가 %s로, 각성 뒤에는 %s가 %s로 늘어난다." % [sec(HOT_TIME), sec(HOT_TIME + TR_LONG), sec(HOT_TIME_AWAKE), sec(HOT_TIME_AWAKE + TR_LONG)],
		},
		{
			"id": &"spread", "name": "옮겨붙는 불", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "불붙은 적이 쓰러지면 %s 명에게 크게 옮는다" % cnt(TR_SPREAD),
			"detail": "화면 폭의 1/3쯤 안의 가장 가까운 적에게 옮는다. 옮은 불은 %s 동안 공격력 %s 피해로, 팬이 붙인 불의 %s배다. 무엇으로 쓰러뜨려도 옮고, 옮은 불도 또 옮는다." % [sec(BURN_TICKS * BURN_EVERY), pct(BURN_TICKS * BURN_MULT * TR_SPREAD_K), num(TR_SPREAD_K)],
		},
		{
			"id": &"air", "name": "띄워서 치기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "두 번째 평타가 띄운다. 뜬 적 피해 +%s" % pct(TR_AIR),
			"detail": "0.5초쯤 뜬다. 뜬 동안 평타, 스킬, 유산 스킬에 %s 더 아프게 맞는다. 볶기로 던진 적이 떨어지며 맞을 때도 붙는다." % pct(TR_AIR),
		},
		{
			"id": &"bonk", "name": "무거운 팬", "group": "유", "build": "평타", "rarity": Rarity.RARE,
			"desc": "내려찍기에 맞으면 %s 더 기절한다" % sec(TR_BONK),
			"detail": "세 번째 평타로 내려찍을 때의 기절이 %s에서 %s로 늘어난다." % [sec(BONK_STUN), sec(BONK_STUN + TR_BONK)],
		},
		{
			"id": &"guard", "name": "팬 뒤에 숨기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "볶고 나서 %s간 받는 피해가 절반" % sec(TR_GUARD_T),
			"detail": "던진 적이 떨어지는 순간부터다. 각성 뒤에는 두 번째로 떨어질 때부터다. 아무도 못 던졌어도 켜진다. 그 전에는 아예 맞지 않는다.",
		},
		{
			"id": &"reach", "name": "긴 손잡이", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "팬이 뜨거우면 %s 더 멀리 닿는다" % pct(TR_REACH),
			"detail": "세 평타가 모두 멀리 닿고, 평타를 시작하는 거리도 %s 멀어진다." % pct(TR_REACH),
		},
		{
			"id": &"drag", "name": "끌어 담기", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "볶기가 멀리 있는 적까지 끌어온다",
			"detail": "앞쪽 화면 폭의 1/3쯤 안의 적을 화면 폭의 1/9쯤 끌어온 뒤 던져 올린다.",
		},
	]


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"heat", "kind": "trait", "name": "달군 팬", "desc": "평타 %s번 맞히면 %s간 불을 붙인다" % [str(LEG_HEAT_NEED), sec(LEG_HOT_TIME)],
			"detail": "한 번에 두 명을 맞히면 두 번으로 센다. 뜨거울 때 평타로 맞힌 적마다 불이 붙어 %s 동안 공격력 %s 피해를 받는다. 다시 맞히면 %s를 새로 센다. 스테이지가 바뀌어도 이어 센다." % [sec(BURN_TICKS * BURN_EVERY), pct(BURN_TICKS * BURN_MULT), sec(BURN_TICKS * BURN_EVERY)],
			"apply": func(p: Player) -> void: _legacy(p, &"heat"),
		},
		{
			"id": &"smack", "kind": "basic", "name": "팬으로 치기", "desc": "평타 %s번마다 팬으로 친다. %s, 기절" % [str(LEG_SMACK_EVERY), pct(LEG_SMACK_MULT)],
			"detail": "빗나간 평타도 세고, 스테이지가 바뀌어도 이어 센다. 앞쪽으로 화면 폭의 1/7쯤 안에 있는 적이 모두 맞고 %s 기절한다." % sec(LEG_SMACK_STUN),
			"apply": func(p: Player) -> void: _legacy(p, &"smack"),
		},
		{
			"id": &"toss", "kind": "skill", "name": "볶기", "desc": "앞의 적을 던져 올린다. %s, 쿨타임 %s" % [pct(LEG_TOSS_MULT1 + LEG_TOSS_MULT2), sec(LEG_TOSS_CD)],
			"detail": "팬은 화면 폭의 1/4쯤까지 닿는다. 올릴 때 공격력 %s, 떨어질 때 %s 피해를 준다. 맞아도 끊기지 않는다." % [pct(LEG_TOSS_MULT1), pct(LEG_TOSS_MULT2)],
			"apply": func(p: Player) -> void: _legacy(p, &"toss"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks, the heat and whoever is
## in the air. The sub-job instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"cook_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"cook_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_leg = true
	p.off_owner(&"legacy_cook")
	p.on(&"update", _leg_update, &"legacy_cook")
	p.on(&"draw_world", _leg_draw_world, &"legacy_cook")
	p.on(&"stage_start", _on_stage_start, &"legacy_cook")
	match which:
		&"heat":
			_leg_heat = true
			p.off_owner(&"legacy_cook_heat")
			p.on(&"basic_hit", _on_basic_hit, &"legacy_cook_heat")
			p.keep(&"cook_pan", _pack_heat, _set_heat)
			p.keep(&"cook_burns", _pack_burns, _set_burns)
		&"smack":
			_leg_n = 0
			p.off_owner(&"legacy_cook_smack")
			p.on(&"basic_swing", _leg_swing, &"legacy_cook_smack")
			p.keep_vars(&"cook_smack", self, [&"_leg_n"])
		&"toss":
			p.set_sub_skill("볶기", LEG_TOSS_CD, _leg_toss_cast, &"sub_toss")


func _leg_update(dt: float) -> void:
	if G.player != null:
		_tick_pan(G.player, dt)
		_tick_fly(dt)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_SMACK_EVERY:
		return
	_leg_n = 0
	var p := G.player
	if p != null and not p.dead:
		_fx_leg_smack(p)
		p.world.defer(0.1, _leg_smack.bind(p))


func _leg_smack(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	_snd_clang(0.7, 1.0)
	var h := Hit.make(&"proc", LEG_SMACK_MULT, &"medium").with_tag(&"cook_leg_smack").with_origin(p.position).with_knock(24.0).with_stun(LEG_SMACK_STUN).with_accent(Pal.COOK)
	h.dir = p.aim
	p.world.strike_sector(p.position, LEG_SMACK_R * p.area(), p.aim, deg_to_rad(LEG_SMACK_HALF), h)


func _leg_toss_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, 220.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"torso": 10, "spine": 6, "squash": -0.10, "legF": 40, "kneeF": 44, "legB": -34, "kneeB": 6, "armF": -20, "elbowF": 30, "armB": -30, "elbowB": 30}},
			{"t": 0.15, "p": {"torso": 15, "spine": 12, "twist": -7, "squash": -0.21, "rootX": -13, "head": -2, "legF": 48, "kneeF": 40, "legB": -24, "kneeB": 54, "armF": -58, "elbowF": 20, "armB": -46, "elbowB": 20}, "e": "out_quad"},
			{"t": LEG_TOSS_T1, "p": {"torso": 50, "spine": 25, "twist": 9, "squash": -0.2, "rootX": 18, "head": -28, "legF": 66, "kneeF": 72, "legB": -52, "kneeB": 0, "armF": 46, "elbowF": 6, "armB": 40, "elbowB": 8, "strAF": 0.1}, "e": "in_cubic"},
			{"t": 0.23, "hold": true, "p": {"torso": 49}},
			{"t": 0.30, "p": {"torso": -16, "spine": -16, "squash": 0.16, "rootX": 6, "rootY": -7, "head": -6, "legF": 27, "kneeF": 2, "legB": -30, "kneeB": 2, "armF": 150, "elbowF": 6, "armB": 142, "elbowB": 8, "strAF": 0.1}, "e": "out_cubic"},
			{"t": 0.36, "hold": true, "p": {"torso": -18}},
			{"t": 0.54, "p": {"torso": -7, "spine": -8, "squash": -0.06, "rootX": 5, "head": -16, "legF": 38, "kneeF": 40, "legB": -34, "kneeB": 8, "armF": 60, "elbowF": 56, "armB": 50, "elbowB": 60}, "e": "in_out_quad"},
			{"t": 0.71, "p": {"torso": -10, "spine": -10, "squash": 0.05, "rootX": 8, "head": -18, "legF": 28, "kneeF": 16, "legB": -30, "kneeB": 4, "armF": 76, "elbowF": 44, "armB": 66, "elbowB": 48}, "e": "in_out_sine"},
			{"t": LEG_TOSS_T2, "p": {"torso": 40, "spine": 24, "squash": -0.26, "rootX": 14, "head": -26, "legF": 60, "kneeF": 84, "legB": -50, "kneeB": 6, "armF": 34, "elbowF": 20, "armB": 28, "elbowB": 24}, "e": "in_cubic"},
			{"t": 0.83, "hold": true, "p": {"torso": 42}},
			{"t": 0.91, "p": {"torso": 12, "spine": 5, "rootX": 8, "head": -4, "legF": 38, "kneeF": 36, "legB": -34, "kneeB": 0}, "e": "out_back"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"cook_sub_toss", "kind": &"sub", "dur": LEG_TOSS_DUR, "aspd": false, "clip": _leg_clip, "move": 0.0, "legs": false,
		"aim_range": 220.0, "aim_pose": 0.1, "cancel": 0.88, "armor": [0.0, 0.88], "lunge": {"from": 0.16, "to": LEG_TOSS_T1, "dist": 26.0, "stop": 44.0},
		"on_start": _leg_toss_start,
		"events": [{"t": LEG_TOSS_T1 - 0.03, "fn": _snd_shove}, {"t": LEG_TOSS_T1, "fn": _leg_toss_up}, {"t": LEG_TOSS_T2, "fn": _leg_toss_down}],
		"strikes": [LEG_TOSS_T1, LEG_TOSS_T2],
	}


func _leg_toss_start(p: Player) -> void:
	_caught.clear()
	_fx_big_pan(p, [LEG_TOSS_T1, LEG_TOSS_T2], LEG_TOSS_DUR, &"cook_sub_toss")


func _leg_toss_up(p: Player) -> void:
	_scoop(p, &"sub", LEG_TOSS_MULT1, (LEG_TOSS_T2 - LEG_TOSS_T1) * LEG_TOSS_DUR, &"cook_sub_up")


func _leg_toss_down(p: Player) -> void:
	_drop(p, &"sub", LEG_TOSS_MULT2, &"cook_sub_down", 0.0)


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_swing(p: Player) -> void:
	Sfx.play(&"swing", 0.8, 0.82 + 0.1 * float(p.combo_step % 2))


func _snd_bonk(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.85, 0.95)


func _snd_shove(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 1.0, 0.75)


## Iron on something that is not iron.
func _snd_clang(vol: float, pitch: float) -> void:
	Sfx.play(&"shield_break", 0.5 * vol, 1.35 * pitch)


# ======== LOOK ========

const GRIP_AT := 5.5              # px behind the front fist: where the other hand holds the handle
const BIG_R := 50.0               # the great pan of the toss
const BIG_R_AWAKE := 60.0
const LONG_GRIP := 12.0           # 긴 손잡이

var _big_f: float = 0.0           # > 0: the great pan is out, the one in his hand is not drawn
var _big_seen: float = 0.0        # when it was last drawn: an effect can be thrown out before its end


func _awake() -> bool:
	return awakened or _look_awake


func _wok() -> bool:
	return _awake() and not _old_pan


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## Before the body is drawn: a fist that is as good as on the handle is put exactly on it (springs and
## in-betweens carry it a few pixels off).
func draw_back(_ci: CanvasItem, j: Rig.Joints) -> void:
	var at := j.hand(true) - j.weapon_dir(true) * GRIP_AT * j.s
	var off := j.p[Rig.J_HA_B].distance_to(at) / j.s
	if off < 0.2 or off > 13.0:
		return
	var k := clampf((13.0 - off) / 3.0, 0.0, 1.0)
	var sh := j.p[Rig.J_SH_B]
	var h := j.p[Rig.J_HA_B].lerp(at, k)
	var v := h - sh
	var half := v.length() * 0.5
	var l := maxf(Rig.L_UPPER * j.s, half + 0.01)
	var side := v.orthogonal().normalized() * sqrt(l * l - half * half)
	var m := sh + v * 0.5
	var was := j.p[Rig.J_EL_B]
	j.p[Rig.J_EL_B] = m + side if was.distance_squared_to(m + side) < was.distance_squared_to(m - side) else m - side
	j.p[Rig.J_HA_B] = h


## The pan is in front of the body, the hat over everything: whatever he lifts over his head passes behind it.
func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	var awake := _awake()
	var wok := _wok()
	if not (hero and _big_f > 0.0):
		var h := j.hand(true)
		var d := j.weapon_dir(true)
		var warm := _warm if hero else 0.0
		var longer := LONG_GRIP if hero and has_trait(&"reach") and hot() else 0.0
		longer = Look.clear_floor(h, d, rad_to_deg(j.w_b), j.s, wok, longer, 3.0)
		var air := _win_air(win_frac(ci))
		if air >= 0.0:
			# out of his hand: its middle goes up and comes down over the hand, and it turns over once on the way
			var c := Look.centre(h, d, j.s, wok, longer) + Vector2(4.0 * air, -W_HIGH * 4.0 * air * (1.0 - air)) * j.s
			d = d.rotated(-TAU * air)
			h = c - (Look.centre(h, d, j.s, wok, longer) - h)
		Look.pan(ci, h, d, rad_to_deg(j.w_b), j.s, warm, wok, longer)
		var of := open_frac(ci)
		if hero or of >= 0.0:
			# the egg: at home in the pan, or over it
			var u := clampf((of - O_TOSS) / (O_CATCH - O_TOSS), 0.0, 1.0)
			var hop := O_HIGH * 4.0 * u * (1.0 - u) if of >= 0.0 else _hop
			Look.egg(ci, h, d, rad_to_deg(j.w_b), j.s, wok, longer, hop, 2.0 * u if of >= 0.0 else _flip)
		if warm >= 1.0:
			Look.steam(ci, Look.centre(h, d, j.s, wok, longer), 17.0 if not wok else 21.0, j.s, G.t, 0.0)
	Look.hat(ci, j, awake, _sway if hero else 0.0, _puff - 0.45 * _pull if hero else 0.0)


## The hat's top is soft: it stays behind when he goes and nods on when he stops, it is pressed down when
## he shoots up and stretched when he drops.
func _tick_hat(p: Player, dt: float) -> void:
	if dt <= 0.0:
		return
	var hd := p.position + Vector2(p.j.p[Rig.J_HEAD].x * float(p.facing), p.j.p[Rig.J_HEAD].y)
	var v := (hd - _head_was) / dt
	_head_was = hd
	if v.length_squared() > 4.0e6:
		return
	var back := clampf(-v.x * float(p.facing) / 1500.0, -0.3, 0.3)
	var press := clampf(-v.y / 2600.0, -0.22, 0.26)
	_sway_v += ((back - _sway) * 190.0 - _sway_v * 13.0) * dt
	_sway = clampf(_sway + _sway_v * dt, -0.36, 0.36)
	_puff_v += ((press - _puff) * 260.0 - _puff_v * 15.0) * dt
	_puff = clampf(_puff + _puff_v * dt, -0.3, 0.3)


## Whoever flies turns over in the air (only its picture: the body the rules know stays upright), and whoever
## burns gives off a little steam.
func draw_world(ci: CanvasItem, p: Player) -> void:
	for f in _fly:
		if f.spin == 0.0 or not is_instance_valid(f.e) or f.e.dead:
			continue
		f.e.hp_bar_until = 0.0
		var mid := Vector2(0.0, -f.e.z - f.e.body_h * f.e.draw_scale * 0.5)
		var x := Transform2D(f.rot, f.e.position + mid) * Transform2D(0.0, -mid)
		RenderingServer.canvas_item_set_transform(f.e.get_canvas_item(), x)
	for b in _burns:
		if is_instance_valid(b.e) and not b.e.dead:
			var at := b.e.position - p.position + Vector2(0.0, p.z - b.e.z - b.e.body_h * b.e.draw_scale + 6.0)
			Look.steam(ci, at, 21.0 * (1.35 if b.k > 1.0 else 1.0), 1.0, G.t, float(b.e.seed_id % 7))


func _leg_draw_world(ci: CanvasItem) -> void:
	draw_world(ci, G.player)


## On another main job: a small pan on the back; its inside shows the heat if he has that.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var warm := 0.0
	if _is_hero(ci, j):
		var host: Object = G.player.vars.get(&"cook_legacy", null)
		if host != null and is_instance_valid(host) and bool(host.get(&"_leg_heat")):
			warm = float(host.get(&"_warm"))
	# behind his back, its handle over the shoulder
	var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
	var back := Vector2(-ax.y, ax.x)
	var c := j.p[Rig.J_SH].lerp(j.p[Rig.J_HIP], 0.68) + back * 12.0 * j.s
	var d := (ax - back * 0.3).normalized()
	Look.plate(ci, c - d * 33.0 * j.s, c, d, 13.5 * j.s, 42.0, warm, false, 4.4 * j.s, 1.6 * j.s)
	if warm >= 1.0:
		Look.steam(ci, c + back * 4.0 * j.s, 17.0, j.s, G.t, 0.0)


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------
# His book (tools/fx/jobs/cook.py). The "hit" page is played by Touch, "start" / "stop" / "miss" by the player and Feel.
static var A_SWING := Brush.art(&"cook", &"swing")
static var A_CLANG := Brush.art(&"cook", &"clang")
static var A_SPLASH := Brush.art(&"cook", &"splash")
static var A_BIG := Brush.art(&"cook", &"bigpan")
static var A_HANDLE := Brush.art(&"cook", &"bighandle")
static var A_HISS := Brush.art(&"cook", &"hiss")
static var A_LIFT := Brush.art(&"cook", &"lift")

## Iron came down on the floor there: it rings, `r` px round.
func _clang(at: Vector2, r: float, life: float) -> void:
	G.fx.play(A_CLANG, at, Vector2.RIGHT, r, life, {"col": Pal.COOK, "under": true})


## 1. A flat crescent round the front, as wide as it is low. (Hot: a fatter one.)
func _fx_fore(p: Player, reach: float) -> void:
	_snd_clang(0.55, 1.15)
	G.fx.slash(p.position + Vector2(0.0, -40.0), p.aim.angle() + 0.25 * float(p.facing), reach, 160.0,
		{"col": Pal.COOK, "thick": 46.0 if hot() else 36.0, "life": 0.15, "sweep": -float(p.facing), "squash": 0.62, "follow": p, "art": A_SWING})


## 2. ... and one thrown up from the floor.
func _fx_back(p: Player, reach: float) -> void:
	_snd_clang(0.55, 1.3)
	G.fx.slash(p.position + Vector2(0.0, -40.0), p.aim.angle() - 0.2 * float(p.facing), reach, 136.0,
		{"col": Pal.COOK, "thick": 46.0 if hot() else 36.0, "life": 0.15, "sweep": -float(p.facing), "squash": 0.92, "follow": p, "art": A_SWING})
	G.fx.dust(p.position + p.aim * 20.0, 3, 90.0)


## 3. A round flat ring where the pan came down.
func _fx_bonk(p: Player, reach: float) -> void:
	_snd_clang(1.0, 0.85)
	var at := p.position + p.aim * reach * 0.8
	_clang(at, reach * 0.8, 0.24)
	if hot():
		G.fx.play(A_HISS, at, Vector2.RIGHT, reach * 0.62, 0.3, {"col": Pal.COOK, "under": true})
	G.fx.dust(at, 4, 130.0)
	G.fx.kick(Vector2.DOWN, 5.0)


## The pan is hot: it hisses, once, all round.
func _fx_hot(p: Player) -> void:
	Sfx.play(&"fuse", 0.55, 1.3)
	if _leg:
		return
	var c := p.to_world(Look.centre(p.j.hand(true), p.j.weapon_dir(true), 1.0, _wok()))
	G.fx.play(A_HISS, c, Vector2.RIGHT, 46.0, 0.34, {"col": Pal.COOK, "follow": p})


## 옮겨붙는 불: it spits from the one that died to each it sets on fire.
func _fx_jump(from: Enemy, to: Enemy) -> void:
	var a := from.chest()
	var b := to.chest()
	G.fx.play_line(A_SWING, a, b, 26.0, 0.22, {"col": Pal.COOK})
	G.fx.play(A_HISS, b, Vector2.RIGHT, 34.0, 0.26, {"col": Pal.COOK, "under": true})


func _fx_drag(e: Enemy, dir: Vector2, far: float) -> void:
	G.fx.play_line(A_SWING, e.chest() - dir * 26.0, e.chest() + dir * far * 0.6, 20.0, 0.14, {"col": Pal.COOK, "under": true})


## The great pan. It grows out of the one in his hands in three frames, lies under them when the blow lands,
## and is drawn back in: at the toss it jerks up first. `at` = the fractions of the cast it lands at.
func _fx_big_pan(p: Player, at: Array, dur: float, act_id: StringName) -> void:
	var cast := p.cast_id
	var fr := 1.0 / (dur * 60.0)
	_big_f = 0.0
	G.fx.custom(func(ci: CanvasItem, _t: float) -> void:
		_big_f = 0.0
		if not is_instance_valid(p) or p.dead or not p.acting() or p.act.get("id", &"") != act_id or p.cast_id > cast + 1:
			return
		var f := p.act_frac()
		for i in at.size():
			var te := float(at[i])
			var toss := i < at.size() - 1
			var u := (f - te) / fr
			if u < -3.5 or u > 11.0:
				continue
			_paint_big(ci, p, u, i, toss), dur * 1.7, true)


## Where the great pan lies when a blow of the toss lands.
func _big_at(p: Player) -> Vector2:
	return Mx.clamp_to_rect(p.position + p.aim * (HEAP * 1.12) * minf(p.area(), 1.4), Cfg.ARENA, Cfg.ARENA_PAD) + Vector2(0.0, 6.0)


## `u` = frames since the blow.
func _paint_big(ci: CanvasItem, p: Player, u: float, i: int, toss: bool) -> void:
	var k := 1.0
	var lift := 0.0
	if u < 0.0:
		k = 1.0 - pow(-u / 3.5, 1.6)
		lift = 0.0 if i == 0 else (-u / 3.5) * 40.0
	elif u > 4.0:
		k = 1.0 - smoothstep(0.0, 1.0, (u - 4.0) / 7.0)
	if u >= 0.0 and toss:
		lift = 54.0 * (1.0 - pow(1.0 - minf(1.0, u / 6.0), 2.0))
	elif u >= 0.0:
		lift = -4.0 * sin(minf(1.0, u / 6.0) * PI)
	_big_f = maxf(k, 0.01)
	_big_seen = G.t
	var awake := _awake() and not _leg
	var h := p.to_world(p.j.hand(true))
	var d := p.j.weapon_dir(true)
	d.x *= float(p.facing)
	var small := Look.centre(h, d, 1.0, awake)
	var big := _big_at(p) - Vector2(0.0, lift)
	var r := lerpf(Look.R_WOK if awake else Look.R_PAN, (BIG_R_AWAKE if awake else BIG_R) * minf(p.area(), 1.4), k)
	# the blow goes through the iron: it is pressed flat, springs back and rocks itself out
	var ring := exp(-maxf(u, 0.0) * 0.34) if u >= 0.0 else 0.0
	r *= 1.0 + 0.09 * ring * cos(u * 1.5)
	var c := small.lerp(big, k)
	var ax := Vector2.from_angle(0.09 * ring * sin(u * 1.5)) * r
	var ay := Vector2(-ax.y, ax.x) * (1.0 - 0.16 * ring * cos(u * 1.5))
	ax *= float(p.facing)
	var col := Pal.COOK_B if _warm >= 1.0 else Pal.MID
	Brush.line(ci, A_HANDLE, 0, 0, h - d * 6.0, c - ax * 0.93, lerpf(8.0, 15.0, k), col)
	Brush.stamp(ci, A_BIG, 1 if u >= 0.0 and u < 3.0 else 0, 1 if awake else 0, c, ax, ay, col)


## The shove: the great pan is the picture and they are what flies out of it; the air goes up under each body.
func _fx_scoop(p: Player, r: float) -> void:
	_snd_clang(1.0, 0.8)
	var fx := G.fx
	_clang(_big_at(p), r * 0.6, 0.22)
	fx.dust(p.position + p.aim * 40.0, 6, 160.0)
	fx.kick(Vector2.UP, 8.0)
	fx.shake(0.25)
	G.world.defer(0.02, _fx_rise)


func _fx_rise() -> void:
	var i := 0
	for f in _fly:
		if f.spin == 0.0 or not is_instance_valid(f.e) or f.e.dead or f.t > 0.3:
			continue
		G.fx.play(A_LIFT, f.e.position + Vector2(0.0, 2.0), Vector2.RIGHT, 40.0 + f.e.radius * 0.8, 0.22, {"col": Pal.COOK, "under": true, "hand": i % 2})
		i += 1


## They are back in the pan: it rings all round, and what they lie in goes up at the sides.
func _fx_drop(p: Player, at: Vector2, again: bool) -> void:
	_snd_clang(1.2, 0.7 if not again else 0.9)
	Sfx.play(&"boss_slam", 0.35 if again else 0.55, 1.5)
	var fx := G.fx
	var r := HEAP_R * p.area()
	_clang(_big_at(p), r * (1.65 if not again else 1.3), 0.28)
	fx.play(A_SPLASH, _big_at(p) - Vector2(0.0, 4.0), Vector2(-p.facing, 0.0), r * (0.95 if not again else 0.75), 0.3, {"col": Pal.COOK, "under": true, "flip": p.facing > 0, "hand": 0})
	if hot() and not again:
		fx.play(A_HISS, _big_at(p), Vector2.RIGHT, r * 1.3, 0.34, {"col": Pal.COOK, "under": true})
	fx.dust(at + Vector2(0.0, 8.0), 6, 190.0)
	fx.kick(Vector2.UP if again else Vector2.DOWN, 9.0)
	fx.shake(0.2 if again else 0.4)
	if again:
		G.world.defer(0.02, _fx_rise)


## Handed down: a pan swings out in front of him and smacks.
func _fx_leg_smack(p: Player) -> void:
	var d := p.aim
	var far := LEG_SMACK_R * 0.5 * p.area()
	var side := float(p.facing)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p) or p.dead:
			return
		var c := p.position + Vector2(0.0, -40.0)
		# back over his shoulder, round in two frames, held, gone
		var u := clampf((t - 0.22) / 0.13, 0.0, 1.0)
		var a := lerpf(-2.0, 0.12, u * u) * side if t < 0.6 else 0.12 * side
		var dir := d.rotated(a)
		var butt := c + dir * lerpf(4.0, 18.0, u)
		var s := 1.35 if t < 0.82 else 1.35 * (1.0 - (t - 0.82) / 0.3)
		Look.plate(ci, butt, butt + dir * (far * 0.62 + 14.0), dir, 20.0 * s, lerpf(12.0, 64.0, u) * side, 0.0, false, 5.4 * s, 2.0)
		if t > 0.34 and t < 0.62:
			Brush.arc(ci, A_SWING, clampi(int((t - 0.34) / 0.07), 0, 3), 0, c, far * 1.42, d.angle() - 1.6 * side, d.angle() + 0.12 * side, 34.0, Pal.COOK), 0.28)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	G.fx.dust(p.position, 4, 90.0)


func _fx_cine_hat(p: Player) -> void:
	var at := p.to_world(p.j.p[Rig.J_HEAD]) + Vector2(0.0, -42.0)
	G.fx.play(A_HISS, at + Vector2(0.0, 10.0), Vector2.RIGHT, 58.0, 0.32, {"col": Pal.COOK, "under": true})      # (behind the hat, never over his face)
	G.fx.shake(0.3)


func _fx_cine_wok(p: Player) -> void:
	var at := p.to_world(p.j.hand(true))
	G.fx.play_arc(A_SWING, at + Vector2(-20.0 * p.facing, -8.0), 40.0, -2.6 if p.facing > 0 else -0.54, 1.2 if p.facing > 0 else -4.34, 26.0, 0.16, {"col": Pal.COOK, "under": true})


func _fx_cine_slam(p: Player) -> void:
	var at := p.position + Vector2(p.facing * 74.0, -6.0)
	G.fx.base_zoom = 1.0
	_clang(at, 250.0, 0.4)
	G.fx.play(A_SPLASH, at, Vector2(p.facing, 0.0), 118.0, 0.34, {"col": Pal.COOK, "under": true, "flip": p.facing < 0, "hand": 0})
	G.fx.play(A_HISS, at, Vector2.RIGHT, 170.0, 0.46, {"col": Pal.COOK, "under": true})
	G.fx.dust(at, 8, 200.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
