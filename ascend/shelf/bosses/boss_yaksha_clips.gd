extends RefCounted
## 쌍칼 야차 — KEY POSES AND CLIPS. Presentation data only, built once when the script loads.
## The logic lives in boss_yaksha.gd; this file is the animator's sheet.
##
## The yaksha stands on the Rig's own skeleton (Rig.solve) and is inked by boss_yaksha.gd, so the
## channels mean what the Rig says: torso / spine / head, armF elbowF weaponF (the FRONT sword),
## armB elbowB weaponB (the back one), legF kneeF legB kneeB, rootX rootY rot air, twist hips,
## strXX (rubber), squash, and "smear": 1 on a key that is a STRIKE.
## Angles in degrees: an arm hangs at 0, points forward at 90, up at 180; a sword continues its
## forearm at 0. Clip time runs 0..1 over the move; keys sit on 60 fps frames of the first cycle.

## En garde: low, front sword up and forward, back sword trailing behind the hip.
static var STAND: PackedFloat32Array = Rig.pose({
	"torso": 14, "spine": 10, "head": -10, "twist": 3, "hips": 3,
	"armF": 55, "elbowF": 40, "weaponF": 25, "armB": -40, "elbowB": 20, "weaponB": -75,
	"legF": 36, "kneeF": 46, "legB": -32, "kneeB": 30,
})

## The prowl / the run: both swords carried back along the body (Rig.run swings the rest).
static var RUN: PackedFloat32Array = Rig.pose({"weaponF": -50, "weaponB": -45, "head": -12}, STAND)
static var RUN_STYLE: Dictionary = Rig.run_style({
	"stride": 46.0, "lean": 26.0, "arm_swing": 7.0, "arm_f": -58.0, "arm_b": -66.0, "elbow": 16.0, "knee": 70.0,
	"bob": 3.5, "twist": 2.0, "spine": 10.0, "sq": 0.035,
})

## Three-point landing: the same pose plants the swords (the fan) and takes them back.
const _CROUCH := {
	"torso": 34, "spine": 22, "head": 16, "armF": 20, "elbowF": 40, "weaponF": -60, "armB": -50, "elbowB": 20, "weaponB": 30,
	"legF": 58, "kneeF": 100, "legB": -8, "kneeB": 92, "squash": -0.12,
}
static var CROUCH: PackedFloat32Array = Rig.pose(_CROUCH, STAND)

## Stunned in the open: slumped, sword tips on the floor.
static var STUN: PackedFloat32Array = Rig.pose({
	"torso": 30, "spine": 26, "head": 30, "armF": 14, "elbowF": 8, "weaponF": 14, "armB": -6, "elbowB": 6, "weaponB": -20,
	"legF": 22, "kneeF": 30, "legB": -18, "kneeB": 24, "squash": -0.05,
}, STAND)

# ---- arrival ---------------------------------------------------------------------------------------------

## Lands in the crouch, holds a beat, rises with the swords crossed and flicks them open.
static var ENTER: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": _CROUCH},
	{"t": 0.30, "hold": true, "p": {"squash": -0.05}},
	{"t": 0.52, "p": {"torso": 2, "spine": -4, "head": 4, "armF": 70, "elbowF": 82, "weaponF": -112, "armB": 62, "elbowB": 86, "weaponB": -100,
		"legF": 22, "kneeF": 24, "legB": -18, "kneeB": 16, "squash": 0.04}, "e": "in_out_cubic"},
	{"t": 0.57, "hold": true, "p": {"torso": -3, "squash": 0.07}},
	{"t": 0.64, "p": {"torso": 8, "spine": -12, "head": -14, "armF": 28, "elbowF": 14, "weaponF": 58, "strAF": 0.18,
		"armB": -74, "elbowB": -10, "weaponB": -48, "strAB": 0.18, "legF": 34, "kneeF": 36, "legB": -28, "kneeB": 20, "squash": -0.03},
		"e": "in_quad", "smear": 1},
	{"t": 0.68, "hold": true, "p": {}},
	{"t": 0.80, "prev": true, "p": {"strAF": 0.0, "strAB": 0.0, "torso": 10}, "e": "out_back"},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"lag": {"head": 0.03}})

# ---- 일섬 (the dash-cut) -----------------------------------------------------------------------------------

## Coils like a drawn bow: sinks onto the front knee, both swords laid back along the hip.
static var CUT_WIND: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.18, "p": {"torso": 34, "spine": 18, "head": -24, "twist": -5, "armF": -34, "elbowF": 24, "weaponF": -86,
		"armB": -56, "elbowB": 14, "weaponB": -60, "legF": 58, "kneeF": 70, "legB": -38, "kneeB": 30, "squash": -0.06}, "e": "out_cubic"},
	{"t": 0.80, "hold": true, "p": {"torso": 38, "squash": -0.09, "legF": 60, "kneeF": 76}},
	{"t": 0.94, "prev": true, "p": {"torso": 45, "spine": 24, "head": -32, "legF": 64, "kneeF": 86, "armF": -42, "armB": -62, "squash": -0.14},
		"e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
], {"lag": {"head": 0.02}})

## The cut itself: one long line from sword tip to sword tip, a hand above the floor.
static var CUT_FLY: PackedFloat32Array = Rig.pose({
	"torso": 74, "spine": -8, "head": -64, "air": 1, "rootY": 26,
	"armF": 97, "elbowF": 4, "weaponF": 0, "strAF": 0.3, "armB": -97, "elbowB": -4, "weaponB": 0, "strAB": 0.22,
	"legF": 78, "kneeF": 22, "strLF": 0.14, "legB": -72, "kneeB": 8, "strLB": 0.2, "smear": 1,
}, STAND)

## After the cut: held on one knee, swords out, then the blood is flicked off and it stands.
static var CUT_REC: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 44, "spine": 14, "head": 20, "armF": 72, "elbowF": 10, "weaponF": 28, "strAF": 0.1,
		"armB": -84, "elbowB": -14, "weaponB": -18, "legF": 70, "kneeF": 96, "legB": -50, "kneeB": 62, "squash": -0.1}},
	{"t": 0.08, "hold": true, "p": {"strAF": 0.0, "squash": -0.03}, "e": "out_back"},
	{"t": 0.56, "hold": true, "p": {"torso": 47, "head": 24}},
	{"t": 0.72, "p": {"torso": 16, "spine": 0, "head": -4, "armF": 22, "elbowF": 22, "weaponF": 68, "armB": -30, "elbowB": 10, "weaponB": -80,
		"legF": 36, "kneeF": 40, "legB": -26, "kneeB": 24}, "e": "in_out_cubic"},
	{"t": 0.80, "prev": true, "p": {"armF": 8, "elbowF": 8, "weaponF": 40, "torso": 12}, "e": "out_back"},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"lag": {"head": 0.03}})

# ---- 난무 (the flurry) --------------------------------------------------------------------------------------

## Rears up on its toes, both swords crossed overhead.
static var FL_WIND: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.22, "p": {"torso": -14, "spine": -14, "head": 8, "armF": 166, "elbowF": 26, "weaponF": -42, "armB": 150, "elbowB": 40, "weaponB": 40,
		"legF": 18, "kneeF": 10, "legB": -14, "kneeB": 8, "squash": 0.08}, "e": "out_back"},
	{"t": 0.84, "hold": true, "p": {"torso": -18, "squash": 0.1}},
	{"t": 0.95, "prev": true, "p": {"torso": -25, "spine": -20, "squash": 0.13, "armF": 172, "armB": 158}, "e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
])

## Beat 1: the front sword comes down. (Time runs over one beat; the next key pose is the
## anticipation of the beat after it.)
static var FL_1: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 38, "spine": 14, "head": -20, "armF": 62, "elbowF": 8, "weaponF": 24, "strAF": 0.28,
		"armB": 124, "elbowB": 58, "weaponB": 30, "legF": 46, "kneeF": 50, "legB": -34, "kneeB": 20, "squash": -0.05}, "smear": 1},
	{"t": 0.16, "hold": true, "p": {}},
	{"t": 0.46, "prev": true, "p": {"strAF": 0.04, "torso": 32}, "e": "out_back"},
	{"t": 0.86, "prev": true, "p": {"torso": 12, "twist": -6, "armB": 150, "elbowB": 30, "armF": 40, "weaponF": 50}, "e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
])

## Beat 2: the back sword goes across.
static var FL_2: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 30, "spine": 6, "twist": 8, "head": -14, "armB": 86, "elbowB": 4, "weaponB": 10, "strAB": 0.28,
		"armF": -42, "elbowF": 30, "weaponF": -70, "legF": 50, "kneeF": 56, "legB": -30, "kneeB": 16, "squash": -0.04}, "smear": 1},
	{"t": 0.16, "hold": true, "p": {}},
	{"t": 0.46, "prev": true, "p": {"strAB": 0.04, "torso": 26}, "e": "out_back"},
	{"t": 0.86, "prev": true, "p": {"torso": -8, "spine": -12, "armF": -64, "elbowF": 18, "armB": -72, "elbowB": 8, "weaponB": -40, "squash": 0.06},
		"e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
])

## Beat 3: both swords scissor shut in front.
static var FL_3: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 46, "spine": 18, "head": -26, "armF": 82, "elbowF": 30, "weaponF": -62, "strAF": 0.25,
		"armB": 72, "elbowB": 40, "weaponB": -22, "strAB": 0.25, "legF": 60, "kneeF": 70, "legB": -44, "kneeB": 26, "squash": -0.09}, "smear": 1},
	{"t": 0.30, "hold": true, "p": {}},
	{"t": 1.00, "prev": true, "p": {"strAF": 0.03, "strAB": 0.03, "torso": 40, "squash": -0.04}, "e": "out_back"},
])

## Spent: hunched over, sword tips on the floor, until it has its breath back.
static var FL_REC: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 44, "spine": 18, "head": -20, "armF": 82, "elbowF": 30, "weaponF": -62, "armB": 72, "elbowB": 40, "weaponB": -22,
		"legF": 60, "kneeF": 70, "legB": -44, "kneeB": 26, "squash": -0.04}},
	{"t": 0.14, "p": {"torso": 36, "spine": 30, "head": 34, "armF": 12, "elbowF": 8, "weaponF": 14, "armB": -6, "elbowB": 6, "weaponB": -20,
		"legF": 22, "kneeF": 30, "legB": -18, "kneeB": 24, "squash": -0.05}, "e": "out_cubic"},
	{"t": 0.72, "hold": true, "p": {"torso": 39}},
	{"t": 0.88, "p": {"torso": 14, "spine": 6, "head": -4}, "e": "in_out_cubic"},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"lag": {"head": 0.04}})

# ---- 도약, 비수 (the leap and the knife fan) ------------------------------------------------------------------

## A back somersault: crouch, kick off, tuck, open.
static var LEAP: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 30, "spine": 20, "legF": 50, "kneeF": 90, "legB": -6, "kneeB": 80, "armF": -30, "elbowF": 20, "armB": -50,
		"squash": -0.14}},
	{"t": 0.16, "hold": true, "p": {"squash": -0.17}},
	{"t": 0.26, "p": {"torso": -12, "spine": -16, "air": 1, "legF": 10, "kneeF": 4, "legB": -12, "kneeB": 6, "strLF": 0.12, "strLB": 0.12,
		"armF": 150, "elbowF": 12, "weaponF": -20, "armB": 136, "elbowB": 20, "weaponB": 20, "squash": 0.14}, "e": "out_cubic"},
	{"t": 0.56, "p": {"torso": 30, "spine": 30, "air": 1, "rot": -170, "legF": 82, "kneeF": 122, "legB": 62, "kneeB": 116,
		"armF": 42, "elbowF": 92, "weaponF": -30, "armB": 30, "elbowB": 96, "weaponB": -20}, "e": "spline"},
	{"t": 0.86, "p": {"torso": 2, "spine": -8, "air": 1, "rot": -336, "legF": 28, "kneeF": 26, "legB": -18, "kneeB": 20,
		"armF": 140, "elbowF": 16, "weaponF": -30, "armB": -130, "elbowB": -16, "weaponB": 30, "squash": 0.08}, "e": "spline"},
	{"t": 1.00, "p": {"torso": 14, "air": 1, "rot": -360, "legF": 32, "kneeF": 34, "legB": -16, "kneeB": 26,
		"armF": 100, "elbowF": 10, "weaponF": -60, "armB": -90, "elbowB": -10, "weaponB": 50, "squash": 0.1}, "e": "out_quad"},
])

## Lands, plants both swords, pulls a fan of knives into each hand and spreads its arms.
static var FAN_AIM: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": _CROUCH},
	{"t": 0.20, "hold": true, "p": {"squash": -0.06}},
	{"t": 0.44, "p": {"torso": 4, "spine": 6, "head": 6, "armF": 28, "elbowF": 118, "armB": 40, "elbowB": 108,
		"legF": 30, "kneeF": 34, "legB": -24, "kneeB": 24, "squash": -0.02}, "e": "in_out_cubic"},
	{"t": 0.66, "p": {"torso": -16, "spine": -18, "head": -6, "armF": 112, "elbowF": 40, "armB": -112, "elbowB": -40,
		"legF": 26, "kneeF": 20, "legB": -28, "kneeB": 20, "squash": 0.05}, "e": "out_back"},
	{"t": 1.00, "hold": true, "p": {"torso": -23, "spine": -22, "squash": 0.09, "armF": 120, "armB": -120}},
])

## The throw, the empty-handed stoop, then back to its swords and out they come.
static var FAN_THROW: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 50, "spine": 22, "head": -32, "armF": 80, "elbowF": 0, "strAF": 0.3, "armB": 62, "elbowB": 10, "strAB": 0.3,
		"legF": 54, "kneeF": 62, "legB": -40, "kneeB": 22, "squash": -0.06}, "smear": 1},
	{"t": 0.07, "hold": true, "p": {}},
	{"t": 0.20, "prev": true, "p": {"strAF": 0.04, "strAB": 0.04, "torso": 44}, "e": "out_back"},
	{"t": 0.44, "hold": true, "p": {"torso": 46, "armF": 60, "armB": 44}},
	{"t": 0.62, "p": _CROUCH, "e": "in_out_cubic"},
	{"t": 0.74, "hold": true, "p": {"squash": -0.16}},
	{"t": 0.83, "p": {"torso": -8, "spine": -10, "head": -10, "armF": 62, "elbowF": 70, "weaponF": 12, "armB": -52, "elbowB": 30, "weaponB": -70,
		"legF": 26, "kneeF": 22, "legB": -22, "kneeB": 18, "squash": 0.09}, "e": "out_back"},
	{"t": 1.00, "p": {}, "e": "settle"},
])

# ---- half HP, death ---------------------------------------------------------------------------------------

## Reels, gathers itself behind crossed swords, and tears them apart: its after-image steps out.
static var PHASE: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": -20, "spine": -16, "head": -24, "armF": 100, "elbowF": 30, "armB": -100, "elbowB": -30,
		"legF": 20, "kneeF": 14, "legB": -30, "kneeB": 12, "squash": 0.04}},
	{"t": 0.08, "hold": true, "p": {"torso": -24}},
	{"t": 0.22, "p": {"torso": 26, "spine": 22, "head": 14, "armF": 96, "elbowF": 86, "weaponF": -22, "armB": 80, "elbowB": 100, "weaponB": 16,
		"legF": 44, "kneeF": 60, "legB": -30, "kneeB": 40, "squash": -0.12}, "e": "in_out_cubic"},
	{"t": 0.33, "hold": true, "p": {"squash": -0.17}},
	{"t": 0.38, "p": {"torso": -10, "spine": -20, "head": -16, "armF": 62, "elbowF": 8, "weaponF": 40, "strAF": 0.2,
		"armB": -112, "elbowB": -8, "weaponB": -10, "strAB": 0.2, "legF": 40, "kneeF": 30, "legB": -40, "kneeB": 22, "squash": 0.12},
		"e": "in_quad", "smear": 1},
	{"t": 0.42, "hold": true, "p": {}},
	{"t": 0.80, "hold": true, "p": {"strAF": 0.0, "strAB": 0.0, "squash": 0.03, "torso": -4}},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"lag": {"head": 0.03}})

## Struck: thrown back on its heels, a step, down on its knees, and over onto its mask.
static var DEATH: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": -30, "spine": -24, "head": -30, "armF": 122, "elbowF": 20, "weaponF": 30, "armB": -122, "elbowB": -20, "weaponB": -30,
		"legF": 14, "kneeF": 6, "legB": -30, "kneeB": 10, "squash": 0.08, "rootX": -6}},
	{"t": 0.20, "hold": true, "p": {"torso": -35, "rootX": -9}},
	{"t": 0.36, "p": {"torso": 12, "spine": 16, "head": 22, "armF": 30, "elbowF": 10, "weaponF": 20, "armB": -20, "elbowB": 6, "weaponB": -30,
		"legF": 6, "kneeF": 22, "legB": -16, "kneeB": 30, "rootX": -16}, "e": "in_out_quad"},
	{"t": 0.50, "p": {"torso": 8, "spine": 24, "head": 36, "air": 1, "rootY": 31, "armF": 10, "elbowF": 4, "weaponF": 30, "armB": -8, "elbowB": 4, "weaponB": -40,
		"legF": 34, "kneeF": 124, "legB": 10, "kneeB": 100, "squash": -0.05, "rootX": -16}, "e": "in_quad"},
	{"t": 0.64, "hold": true, "p": {"torso": 2, "head": 40}},
	{"t": 0.78, "p": {"torso": 84, "spine": 4, "head": -14, "air": 1, "rootY": 30, "armF": 100, "elbowF": 10, "weaponF": 10, "armB": 78, "elbowB": 8, "weaponB": 14,
		"legF": -78, "kneeF": 8, "legB": -66, "kneeB": 26, "rootX": 6}, "e": "in_cubic"},
	{"t": 1.00, "hold": true, "p": {}},
])
