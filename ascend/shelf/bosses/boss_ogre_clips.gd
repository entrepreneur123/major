extends RefCounted
## 두억시니 — KEY POSES AND CLIPS. Presentation data only, built once when the script loads.
## The logic lives in boss_ogre.gd; this file is the animator's sheet.
##
## The ogre is not a stick figure: it is drawn from Kit shapes by boss_ogre.gd's own forward
## kinematics. It borrows the Rig's pose arrays, clip sampler, easings and springs (Rig.clip /
## Rig.sample / Rig.follow) and gives the channels its own meaning:
##
##   lean     body tilt about the belly, degrees (+ = forward)       curl    the top of the body curls over, px
##   head     head tilt, degrees (+ = chin down)                     headSq  head stretch (+ = taller)
##   jaw      0..1 the mouth is open (a roar)
##   arm / elbow / mace   the MACE arm: upper arm (0 = hanging, 90 = forward, 180 = up), forearm
##            relative to it, shaft relative to the forearm
##   armB / elbowB        the other arm            grip   0..1 its hand takes the shaft as well
##   reach    mace arm stretch (0.3 = 30 % longer: rubber)
##   aim      0..1 the mace head is pulled onto the AIM POINT (the centre of the warning circle):
##            a slam always lands exactly where the ground was painted
##   behind   where the mace is drawn: 1 = behind the whole figure (wound back, dragged), 0.5 = in front
##            of the body but behind the head (the shoulder carry), 0 = in front of everything
##   footF / liftF / footB / liftB   a foot's px forward of its rest spot / off the ground
##   x / y    hip shift in px over PLANTED feet (y > 0 sinks)        hop   the whole figure off the ground
##   rot      the whole figure rolls about its feet, degrees (- = falls backward)
##   sq       body squash: + tall and thin, - flat and wide
##   "smear": 1 on a key = that key is a STRIKE: the mace draws its swept path while it flies into it
##
## Clip time runs 0..1 over the move; keys sit on 60 fps frames of the first cycle's timing.

const NAMES := {
	"lean": "torso", "curl": "spine", "head": "head", "headSq": "headSq", "jaw": "bowAF",
	"arm": "armF", "elbow": "elbowF", "mace": "weaponF", "armB": "armB", "elbowB": "elbowB", "grip": "bowAB",
	"reach": "strAF", "aim": "strLF", "behind": "hips",
	"footF": "legF", "liftF": "kneeF", "footB": "legB", "liftB": "kneeB",
	"x": "rootX", "y": "rootY", "hop": "air", "rot": "rot", "sq": "squash",
}


static func _p(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		assert(NAMES.has(k), "boss_ogre_clips: unknown channel '%s'" % k)
		out[NAMES[k]] = d[k]
	return out


static func _pose(d: Dictionary, base: PackedFloat32Array = PackedFloat32Array()) -> PackedFloat32Array:
	return Rig.pose(_p(d), base)


static func _clip(base: PackedFloat32Array, keys: Array, lag: Dictionary = {}) -> Array:
	var ks: Array = []
	for k: Dictionary in keys:
		var kk := k.duplicate()
		var part: Dictionary = k.get("p", {})
		kk["p"] = _p(part)
		ks.append(kk)
	if lag.is_empty():
		return Rig.clip(base, ks)
	return Rig.clip(base, ks, {"lag": _p(lag)})


# ---- stances ---------------------------------------------------------------------------------------------

## The carry: mace over the shoulder, belly out, weight on the heels.
static var STAND: PackedFloat32Array = _pose({
	"lean": 5, "arm": 60, "elbow": -111, "mace": -72, "behind": 0.5, "armB": -8, "elbowB": 16,
})

## Stunned in the open: slumped, the mace head on the floor.
static var STUN: PackedFloat32Array = _pose({
	"lean": 22, "curl": 10, "head": 30, "y": 10, "sq": -0.05, "arm": 24, "elbow": 14, "mace": 30, "aim": 1, "behind": 0,
	"armB": 10, "elbowB": 8,
}, STAND)

## The charge: horns first, the mace dragged behind.
static var RUN: PackedFloat32Array = _pose({
	"lean": 36, "curl": 8, "head": 14, "y": 4, "sq": 0.05, "arm": -58, "elbow": -16, "mace": -18, "behind": 1,
	"armB": -30, "elbowB": 40,
}, STAND)


## The end of the lane: heels dug in, rearing up, the free arm wheeling (the horns come up off the
## wall it is running at). The run blends into this over its last steps; SIT starts from it.
static var SKID: PackedFloat32Array = _pose({
	"lean": -20, "x": -12, "y": 8, "sq": -0.05, "head": -16, "arm": -34, "elbow": -24, "mace": -30, "behind": 1,
	"armB": 142, "elbowB": -30, "footF": 40, "footB": 30, "liftF": 4,
}, STAND)

## Falling in: stretched, feet first, both arms and the mace left above it.
static var FALL: PackedFloat32Array = _pose({
	"lean": -4, "head": -18, "y": -10, "sq": 0.2, "arm": 168, "elbow": 8, "mace": 12, "behind": 0, "armB": 162, "elbowB": -12,
	"liftF": 12, "liftB": 18, "footF": 4, "footB": -4,
}, STAND)


# ---- arriving ------------------------------------------------------------------------------------------------

## It has just dropped out of the sky (boss_ogre.gd flies FALL down onto the spot): the floor
## takes it — flat, a bounce, a held crouch — and then it hoists the mace onto its shoulder.
static var ENTER: Array = _clip(STAND, [
	{"t": 0.00, "p": {"y": 42, "sq": -0.38, "lean": 26, "head": 32, "arm": 28, "elbow": 20, "mace": 42, "behind": 0, "aim": 1,
		"armB": 30, "elbowB": 34, "footF": 10, "footB": -10}},
	{"t": 0.09, "prev": true, "p": {"y": 16, "sq": 0.0, "lean": 16, "head": 2}, "e": "out_quad"},
	{"t": 0.20, "prev": true, "p": {"y": 30, "sq": -0.2, "lean": 22, "head": 20}, "e": "in_out_quad"},
	{"t": 0.38, "hold": true, "p": {"y": 26, "sq": -0.16, "head": 8}},
	{"t": 0.52, "prev": true, "p": {"y": 32, "sq": -0.22, "lean": 26, "aim": 1}, "e": "out_quad"},
	{"t": 0.70, "p": {"y": -12, "sq": 0.14, "lean": -8, "head": -12, "arm": 74, "elbow": -100, "mace": -66, "behind": 0.5,
		"armB": -40, "elbowB": 30}, "e": "out_back"},
	{"t": 0.83, "p": {"y": 6, "sq": -0.07}, "e": "in_quad"},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"head": 0.04, "mace": 0.05})


# ---- 내려찍기 (slam) -----------------------------------------------------------------------------------------

## Wind-up, 0..1 over the WARNING. A dip the wrong way, then everything goes up: both hands, the
## mace, the belly — and hangs there, tipping further back, until the last tenth. The strike is
## that last tenth (6 frames of a 1 s warning, nearly all of the way in the last 3): the mace head
## arrives on the frame the circle fires.
static var SLAM_WIND: Array = _clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.13, "p": {"y": 16, "sq": -0.12, "lean": 14, "head": 10, "arm": 48, "elbow": -98, "mace": -66, "armB": 16, "elbowB": 30},
		"e": "out_cubic"},
	{"t": 0.44, "p": {"y": -12, "sq": 0.12, "lean": -15, "curl": -10, "head": -16, "arm": 196, "elbow": -10, "mace": -6,
		"behind": 0, "grip": 1, "armB": 190, "elbowB": -10, "liftF": 5}, "e": "in_out_back"},
	{"t": 0.90, "hold": true, "p": {"y": -22, "sq": 0.19, "lean": -24, "curl": -16, "head": -26, "arm": 210, "mace": -34,
		"liftF": 16, "footF": 8}, "e": "out_quad"},
	{"t": 1.00, "p": {"y": 22, "sq": -0.18, "lean": 28, "curl": 16, "head": 16, "arm": 30, "elbow": 10, "mace": 20, "reach": 0.0,
		"aim": 1, "behind": 0, "grip": 1, "armB": 40, "elbowB": 10, "footF": 12}, "e": "in_cubic", "smear": 1},
], {"head": 0.03})

## After the hit, 0..1 over the recovery. The body keeps coming down after the mace has stopped
## (overshoot), bounces, settles — and then the mace will not come out. Two tugs with rubber arms
## (the punish window), the second one frees it and throws the ogre a step back.
static var SLAM_HIT: Array = _clip(STAND, [
	{"t": 0.000, "p": {"y": 22, "sq": -0.18, "lean": 28, "curl": 16, "head": 16, "arm": 30, "elbow": 10, "mace": 20, "reach": 0.0,
		"aim": 1, "behind": 0, "grip": 1, "armB": 40, "elbowB": 10, "footF": 12}, "smear": 1},
	{"t": 0.035, "prev": true, "p": {"y": 32, "sq": -0.3, "lean": 36, "head": 26, "liftB": 12}, "e": "out_quad"},
	{"t": 0.105, "prev": true, "p": {"y": 8, "sq": 0.07, "lean": 22, "head": 0, "liftB": 0}, "e": "out_back"},
	{"t": 0.190, "prev": true, "p": {"y": 16, "sq": -0.05, "lean": 26, "head": 8}, "e": "settle"},
	{"t": 0.300, "hold": true, "p": {"head": -8}},
	# tug 1
	{"t": 0.380, "prev": true, "p": {"y": 24, "sq": -0.1, "lean": 32, "head": 6}, "e": "in_out_quad"},
	{"t": 0.450, "prev": true, "p": {"y": 0, "sq": 0.1, "lean": 2, "x": -12, "reach": 0.34, "head": -18, "liftF": 8}, "e": "out_cubic"},
	{"t": 0.500, "hold": true, "p": {"lean": -2, "reach": 0.38}},
	{"t": 0.545, "prev": true, "p": {"y": 18, "sq": -0.08, "lean": 27, "x": 0, "reach": 0.0, "head": 12, "liftF": 0}, "e": "in_quad"},
	# tug 2: it comes free
	{"t": 0.630, "prev": true, "p": {"y": 26, "sq": -0.13, "lean": 34, "head": 8}, "e": "in_out_quad"},
	{"t": 0.700, "prev": true, "p": {"y": -2, "sq": 0.13, "lean": -6, "x": -18, "reach": 0.5, "head": -24, "liftF": 14}, "e": "out_cubic"},
	{"t": 0.740, "hold": true, "p": {"lean": -10, "reach": 0.55}},
	{"t": 0.800, "p": {"y": -6, "sq": 0.08, "lean": -24, "x": -30, "head": -20, "arm": 150, "elbow": 24, "mace": 34, "behind": 0,
		"armB": -70, "elbowB": -20, "footB": -16, "liftF": 22, "footF": -8}, "e": "out_cubic"},
	{"t": 0.890, "p": {"y": 10, "sq": -0.08, "lean": 0, "x": -12, "head": 6, "arm": 74, "elbow": -94, "mace": -70,
		"footB": -8}, "e": "in_quad"},
	{"t": 1.000, "p": {}, "e": "settle"},
], {"head": 0.02})


# ---- 휩쓸기 (sweep) ------------------------------------------------------------------------------------------

## Wind-up: a small step in, then the whole body coils the other way with the mace far behind it.
static var SWEEP_WIND: Array = _clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.14, "p": {"lean": 15, "x": 10, "arm": 72, "elbow": -84, "mace": -60, "head": 6}, "e": "out_cubic"},
	{"t": 0.50, "p": {"lean": -9, "x": -18, "y": 12, "sq": -0.08, "rot": -4, "head": 8, "arm": -60, "elbow": -30, "mace": 8,
		"behind": 1, "armB": 64, "elbowB": 44, "footB": -12, "liftF": 0}, "e": "in_out_cubic"},
	{"t": 0.91, "hold": true, "p": {"lean": -15, "x": -24, "y": 16, "sq": -0.12, "rot": -6, "arm": -72, "mace": 0, "armB": 74},
		"e": "out_quad"},
	{"t": 1.00, "p": {"lean": 26, "x": 22, "y": 8, "sq": -0.05, "rot": 5, "head": -6, "arm": 62, "elbow": 22, "mace": 14,
		"reach": 0.22, "behind": 0, "armB": -56, "elbowB": 24, "footF": 12}, "e": "in_cubic", "smear": 1},
], {"head": 0.03})

## After the swing: the mace's weight carries it on round, over the head and down behind the ogre,
## and takes the ogre with it; it stands there swaying, seeing stars (the wobble is added in code),
## the mace on the floor behind it, then hauls it back onto its shoulder.
static var SWEEP_HIT: Array = _clip(STAND, [
	{"t": 0.000, "p": {"lean": 26, "x": 22, "y": 8, "sq": -0.05, "rot": 5, "head": -6, "arm": 62, "elbow": 22, "mace": 14,
		"reach": 0.22, "behind": 0, "armB": -56, "elbowB": 24, "footF": 12}, "smear": 1},
	{"t": 0.045, "prev": true, "p": {"lean": 14, "x": 30, "rot": 11, "sq": 0.07, "arm": 138, "elbow": 36, "mace": 44, "reach": 0.1,
		"liftB": 16, "head": -14}, "e": "out_quad", "smear": 1},
	{"t": 0.120, "prev": true, "p": {"lean": -12, "x": 8, "rot": -7, "sq": 0.02, "arm": 196, "elbow": 70, "mace": 70, "reach": 0.0,
		"behind": 1, "liftB": 0, "footB": 10, "head": 10}, "e": "out_cubic"},
	{"t": 0.230, "p": {"lean": -7, "x": -4, "y": 8, "sq": -0.05, "head": 16, "arm": -40, "elbow": -10, "mace": -20, "aim": 1,
		"behind": 1, "armB": 34, "elbowB": 36}, "e": "in_out_quad"},
	{"t": 0.760, "hold": true, "p": {"lean": -3, "head": 22}},
	{"t": 0.860, "p": {"lean": 10, "y": -6, "sq": 0.07, "head": -10, "arm": 30, "elbow": -60, "mace": -50, "behind": 1,
		"armB": -30, "elbowB": 20}, "e": "out_back"},
	{"t": 1.000, "p": {}, "e": "settle"},
], {"head": 0.03})


# ---- 돌진 (charge) -------------------------------------------------------------------------------------------

## Wind-up: it rears back and stamps twice like a bull, then loads its whole weight onto the
## front foot. The horns turn red with the lane.
static var CHARGE_WIND: Array = _clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.18, "p": {"lean": -17, "x": -22, "y": 2, "sq": 0.06, "head": -12, "arm": -30, "elbow": -22, "mace": -28, "behind": 1,
		"armB": -44, "elbowB": 34, "footF": 14, "liftF": 24}, "e": "out_cubic"},
	{"t": 0.30, "prev": true, "p": {"lean": 6, "x": -8, "y": 10, "sq": -0.1, "head": 8, "liftF": 0, "footF": 16}, "e": "in_quad"},
	{"t": 0.47, "prev": true, "p": {"lean": -12, "x": -18, "y": 0, "sq": 0.05, "head": -8, "liftF": 20, "footF": 8}, "e": "out_cubic"},
	{"t": 0.58, "prev": true, "p": {"lean": 10, "x": -6, "y": 12, "sq": -0.11, "head": 10, "liftF": 0, "footF": 16}, "e": "in_quad"},
	{"t": 0.92, "prev": true, "p": {"lean": 31, "curl": 10, "x": -14, "y": 26, "sq": -0.18, "head": 20, "arm": -52, "elbow": -18,
		"mace": -24, "armB": -30, "elbowB": 50, "footB": -18}, "e": "in_out_quad"},
	{"t": 1.00, "prev": true, "p": {"lean": 42, "x": 24, "y": 4, "sq": 0.14, "head": 14, "footB": -30, "liftF": 12}, "e": "in_quad"},
], {"head": 0.03})

## The lane ran out: heels dug in, arms wheeling, over backwards onto its seat. It sits there
## dazed (the long punish window), then pushes itself up on the mace.
static var SIT: Array = _clip(STAND, [
	{"t": 0.000, "p": {"lean": -20, "x": -12, "y": 8, "sq": -0.05, "head": -16, "arm": -34, "elbow": -24, "mace": -30, "behind": 1,
		"armB": 142, "elbowB": -30, "footF": 40, "footB": 30, "liftF": 4}},
	{"t": 0.045, "p": {"lean": -26, "x": -16, "y": 8, "sq": -0.06, "head": -20, "arm": 156, "elbow": -16, "mace": 20, "behind": 0,
		"armB": 160, "elbowB": -30, "footF": 42, "footB": 32, "liftF": 6}, "e": "out_quad"},
	{"t": 0.110, "prev": true, "p": {"rot": -17, "y": 26, "arm": 190, "armB": -120, "liftF": 16, "liftB": 10, "head": -26, "jaw": 0.6},
		"e": "linear"},
	{"t": 0.160, "p": {"rot": -7, "lean": -8, "x": -16, "y": 42, "sq": -0.24, "head": 20, "arm": 34, "elbow": 12, "mace": 40,
		"aim": 1, "behind": 0, "armB": -24, "elbowB": 20, "footF": 50, "footB": 40}, "e": "in_quad"},
	{"t": 0.225, "prev": true, "p": {"y": 34, "sq": 0.08, "head": -14, "rot": -3, "liftF": 10, "liftB": 6}, "e": "out_quad"},
	{"t": 0.300, "prev": true, "p": {"y": 42, "sq": -0.06, "head": 10, "rot": -4, "liftF": 0, "liftB": 0, "lean": -4}, "e": "in_quad"},
	{"t": 0.700, "hold": true, "p": {"head": 16, "lean": -2}},
	{"t": 0.800, "p": {"lean": 28, "x": 8, "y": 28, "sq": -0.08, "head": 12, "arm": 40, "elbow": 20, "mace": 30, "aim": 1,
		"behind": 0, "armB": 30, "elbowB": 20, "footF": 22, "footB": -4}, "e": "in_out_quad"},
	{"t": 0.900, "p": {"lean": 10, "y": -6, "sq": 0.08, "head": -6, "arm": 72, "elbow": -96, "mace": -70}, "e": "out_back"},
	{"t": 1.000, "p": {}, "e": "settle"},
], {"head": 0.03})


# ---- 포효 (the half-HP beat) -----------------------------------------------------------------------------------

## A breath in, small and tight — then everything opens: head back, jaw wide, the mace thrown up
## and back (out of the way of what comes out of its mouth).
## Nobody is hit by it.
static var ROAR: Array = _clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.24, "p": {"y": 20, "sq": -0.15, "lean": 18, "curl": 12, "head": 22, "arm": 50, "elbow": -104, "mace": -74,
		"armB": 26, "elbowB": 70}, "e": "out_cubic"},
	{"t": 0.33, "p": {"y": -14, "sq": 0.17, "lean": -17, "curl": -14, "head": -34, "headSq": 0.1, "jaw": 1, "arm": 216, "elbow": -18,
		"mace": -26, "behind": 1, "armB": -78, "elbowB": -34, "liftF": 0}, "e": "out_back"},
	{"t": 0.80, "hold": true, "p": {"lean": -21, "head": -40, "y": -8}},
	{"t": 0.90, "p": {"y": 8, "sq": -0.06, "lean": 8, "head": 6, "arm": 68, "elbow": -100, "mace": -72}, "e": "in_out_quad"},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"head": 0.02})


# ---- 쓰러짐 (death) ------------------------------------------------------------------------------------------

## The staged fall, 0..1 over the death act. Struck rigid (this pose is what the kill freeze and
## the slow motion hold), a teeter on one heel, over backwards like a tree, a bounce — and the mace
## it is still holding up comes down on its own head.
static var DEATH: Array = _clip(STAND, [
	{"t": 0.00, "p": {"lean": -18, "curl": -8, "head": -28, "jaw": 1, "y": -8, "sq": 0.1, "arm": 142, "elbow": -18, "mace": 18,
		"behind": 0, "armB": -112, "elbowB": -30, "liftF": 16}},
	{"t": 0.22, "prev": true, "p": {"rot": -11, "lean": -24, "x": -8, "liftF": 28, "footF": 10, "arm": 172, "armB": -150},
		"e": "out_quad"},
	{"t": 0.34, "prev": true, "p": {"rot": -3, "lean": -10, "arm": 112, "armB": -64, "liftF": 18, "head": -8}, "e": "in_out_sine"},
	{"t": 0.56, "prev": true, "p": {"rot": -86, "hop": 50, "lean": -6, "y": 6, "head": -16, "arm": 104, "elbow": 0, "mace": 0,
		"armB": 96, "elbowB": 10, "liftF": 30, "liftB": 8, "jaw": 1}, "e": "in_cubic"},
	{"t": 0.58, "prev": true, "p": {"rot": -90, "hop": 46, "sq": -0.16, "y": 12, "head": 10, "liftF": 6, "liftB": 0}, "e": "linear"},
	{"t": 0.66, "prev": true, "p": {"rot": -82, "sq": 0.06, "hop": 70, "head": -12, "liftF": 24, "arm": 96}, "e": "out_quad"},
	{"t": 0.75, "prev": true, "p": {"rot": -90, "sq": -0.05, "hop": 52, "y": 12, "head": 4, "liftF": 10, "jaw": 0.4}, "e": "in_quad"},
	{"t": 0.84, "hold": true, "p": {"arm": 84, "mace": -8}},
	{"t": 0.90, "prev": true, "p": {"arm": 150, "elbow": 40, "mace": 60, "aim": 1, "head": 14, "sq": -0.1, "jaw": 0, "liftF": 16},
		"e": "in_cubic", "smear": 1},
	{"t": 1.00, "prev": true, "p": {"sq": 0.0, "head": 6, "liftF": 0}, "e": "out_back"},
], {"head": 0.02})
