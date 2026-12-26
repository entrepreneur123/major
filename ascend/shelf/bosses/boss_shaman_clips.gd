extends RefCounted
## 먹구름 무당 — KEY POSES AND CLIPS. Presentation data only, built once when the script loads.
## The logic lives in boss_shaman.gd; this file is the animator's sheet.
##
## The shaman stands on the Rig's own skeleton (Rig.solve) and is inked by boss_shaman.gd, so the
## channels mean what the Rig says: torso / spine / head, armF elbowF weaponF (the STAFF arm),
## armB elbowB (the free sleeve), legF kneeF legB kneeB, rootX rootY air, twist, strXX (rubber),
## squash, and "smear": 1 on a key that is a STRIKE.
## Angles in degrees: an arm hangs at 0, points forward at 90, up at 180. The staff's HEAD (the
## ring) points along the weapon: forearm + weaponF = 180 is a staff standing straight up.
## Clip time runs 0..1 over the move; keys sit on 60 fps frames.

## Leaning on its staff: a small hunched body under a big hat, the staff planted a step ahead.
static var STAND: PackedFloat32Array = Rig.pose({
	"torso": 10, "spine": 14, "head": -8, "twist": 2,
	"armF": 62, "elbowF": 50, "weaponF": 68, "armB": 46, "elbowB": 56,
	"legF": 14, "kneeF": 16, "legB": -12, "kneeB": 12,
})

## The shuffle: short quick steps, the staff carried upright (Rig.run swings the rest).
static var RUN: PackedFloat32Array = Rig.pose({"weaponF": 62, "head": -6}, STAND)
static var RUN_STYLE: Dictionary = Rig.run_style({
	"stride": 25.0, "lean": 9.0, "arm_swing": 5.0, "arm_f": 66.0, "arm_b": 46.0, "elbow": 52.0, "knee": 34.0,
	"bob": 5.0, "twist": 1.5, "spine": 12.0, "sq": 0.06,
})

## Ducked under its hat (the landing, the hop's tell, the gathering before the cloud is thrown).
const _DUCK := {
	"torso": 26, "spine": 28, "head": 10, "armF": 44, "elbowF": 78, "weaponF": 46, "armB": 34, "elbowB": 84,
	"legF": 54, "kneeF": 100, "legB": -4, "kneeB": 92, "squash": -0.18,
}
static var DUCK: PackedFloat32Array = Rig.pose(_DUCK, STAND)

## Stunned: hanging on the staff, head down.
static var STUN: PackedFloat32Array = Rig.pose({
	"torso": 26, "spine": 26, "head": 30, "armF": 70, "elbowF": 58, "weaponF": 46, "armB": 8, "elbowB": 10,
	"legF": 20, "kneeF": 30, "legB": -14, "kneeB": 24, "squash": -0.06,
}, STAND)

# ---- arrival ---------------------------------------------------------------------------------------------

## Lands ducked, holds a beat, shoots up with the staff over its head and plants it.
static var ENTER: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": _DUCK},
	{"t": 0.26, "hold": true, "p": {"squash": -0.08}},
	{"t": 0.50, "p": {"torso": -8, "spine": -10, "head": -8, "armF": 152, "elbowF": 24, "weaponF": 4, "armB": -24, "elbowB": 26,
		"legF": 8, "kneeF": 4, "legB": -8, "kneeB": 6, "squash": 0.1}, "e": "in_out_cubic"},
	{"t": 0.57, "hold": true, "p": {"squash": 0.13, "torso": -11}},
	{"t": 0.66, "p": {"torso": 20, "spine": 18, "head": -12, "armF": 54, "elbowF": 34, "weaponF": 92, "strAF": 0.14, "armB": 30, "elbowB": 70,
		"legF": 30, "kneeF": 44, "legB": -16, "kneeB": 30, "squash": -0.1}, "e": "in_quad", "smear": 1},
	{"t": 0.70, "hold": true, "p": {}},
	{"t": 0.84, "prev": true, "p": {"strAF": 0.0, "squash": 0.02, "torso": 8, "legF": 16, "kneeF": 18}, "e": "out_back"},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"lag": {"head": 0.03}})

# ---- the casts: wind-up (0..1 over the warning), then the strike and every beat after it -------------------------

## 가둠: on its toes, the staff laid flat over its head with both hands (it stirs — see _stir).
static var RING_WIND: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.24, "p": {"torso": -10, "spine": -12, "head": 4, "armF": 164, "elbowF": 32, "weaponF": -106, "armB": 150, "elbowB": 44,
		"legF": 8, "kneeF": 6, "legB": -8, "kneeB": 6, "squash": 0.08}, "e": "out_back"},
	{"t": 0.84, "hold": true, "p": {"torso": -14, "squash": 0.1}},
	{"t": 0.95, "prev": true, "p": {"torso": -22, "spine": -18, "squash": 0.15, "armF": 172, "armB": 158}, "e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
])

## 쓸기: coiled, the staff drawn back flat behind its hip like a scythe.
static var SWEEP_WIND: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.22, "p": {"torso": 24, "spine": 16, "head": -22, "twist": -7, "armF": -58, "elbowF": 28, "weaponF": -62, "armB": 72, "elbowB": 30,
		"legF": 44, "kneeF": 60, "legB": -30, "kneeB": 24, "squash": -0.08}, "e": "out_cubic"},
	{"t": 0.84, "hold": true, "p": {"torso": 28, "squash": -0.1}},
	{"t": 0.95, "prev": true, "p": {"torso": 35, "spine": 22, "armF": -74, "squash": -0.15, "legF": 50, "kneeF": 72}, "e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
], {"lag": {"head": 0.02}})

## 바둑판: the staff lifted straight up in front of its face with both hands, to be dropped.
static var CHECK_WIND: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.24, "p": {"torso": -4, "spine": -6, "head": 6, "armF": 118, "elbowF": 52, "weaponF": 10, "armB": 108, "elbowB": 62,
		"legF": 8, "kneeF": 6, "legB": -8, "kneeB": 6, "squash": 0.09}, "e": "out_back"},
	{"t": 0.84, "hold": true, "p": {"squash": 0.11}},
	{"t": 0.95, "prev": true, "p": {"squash": 0.16, "armF": 126, "torso": -8}, "e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
])

## 가둠, the strike: the staff driven straight into the floor at its feet. It stays on it.
static var RING_HIT: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 40, "spine": 20, "head": -18, "armF": 40, "elbowF": 30, "weaponF": 110, "strAF": 0.2, "armB": 60, "elbowB": 40,
		"legF": 42, "kneeF": 72, "legB": -22, "kneeB": 52, "squash": -0.14}, "smear": 1},
	{"t": 0.12, "hold": true, "p": {}},
	{"t": 0.42, "prev": true, "p": {"strAF": 0.0, "squash": -0.05, "torso": 34}, "e": "out_back"},
	{"t": 1.00, "hold": true, "p": {"torso": 30}},
], {"lag": {"head": 0.04}})

## 쓸기, the strike: one flat sweep of the staff across the court, a long lunge under it.
static var SWEEP_HIT: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 32, "spine": -6, "head": -12, "twist": 9, "armF": 96, "elbowF": 4, "weaponF": -6, "strAF": 0.3, "armB": -50, "elbowB": 16,
		"legF": 56, "kneeF": 50, "legB": -44, "kneeB": 14, "squash": -0.07}, "smear": 1},
	{"t": 0.12, "hold": true, "p": {}},
	{"t": 0.42, "prev": true, "p": {"strAF": 0.03, "torso": 24, "armF": 90}, "e": "out_back"},
	{"t": 1.00, "hold": true, "p": {"torso": 21}},
], {"lag": {"head": 0.04}})

## 바둑판, the strike: the staff dropped on its butt — a stamp.
static var CHECK_HIT: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 16, "spine": 16, "head": -6, "armF": 66, "elbowF": 40, "weaponF": 74, "strAF": 0.1, "armB": 58, "elbowB": 52,
		"legF": 34, "kneeF": 60, "legB": -18, "kneeB": 44, "squash": -0.17}, "smear": 1},
	{"t": 0.12, "hold": true, "p": {}},
	{"t": 0.42, "prev": true, "p": {"strAF": 0.0, "squash": -0.04, "torso": 12}, "e": "out_back"},
	{"t": 1.00, "hold": true, "p": {"torso": 10}},
], {"lag": {"head": 0.04}})

## The breath before every LATER beat of a cast: the staff plucked up off the floor.
static var BEAT_UP: PackedFloat32Array = Rig.pose({
	"torso": -2, "spine": -4, "head": 2, "armF": 104, "elbowF": 56, "weaponF": 20, "armB": 70, "elbowB": 60,
	"legF": 10, "kneeF": 8, "legB": -10, "kneeB": 8, "squash": 0.12,
}, STAND)

## ... and the same breath of the sweep: the staff swung back up over its shoulder.
static var SWEEP_UP: PackedFloat32Array = Rig.pose({
	"torso": 2, "spine": -8, "head": -10, "twist": -5, "armF": 150, "elbowF": 40, "weaponF": -60, "armB": 40, "elbowB": 40,
	"legF": 24, "kneeF": 24, "legB": -22, "kneeB": 14, "squash": 0.08,
}, STAND)

## Spent: hanging on the staff with both hands, then it shakes itself and stands.
static var REC: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 30, "spine": 26, "head": 26, "armF": 56, "elbowF": 62, "weaponF": 62, "armB": 56, "elbowB": 70,
		"legF": 26, "kneeF": 42, "legB": -14, "kneeB": 32, "squash": -0.09}},
	{"t": 0.64, "hold": true, "p": {"torso": 34, "head": 30}},
	{"t": 0.80, "p": {"torso": 0, "spine": 2, "head": -14, "squash": 0.06}, "e": "in_out_cubic"},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"lag": {"head": 0.04}})

# ---- 부름 (the summon) ----------------------------------------------------------------------------------------

## The staff stays planted; the free sleeve goes up with the paper charms in its fist.
static var CALL_WIND: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.26, "p": {"torso": -12, "spine": -12, "head": -4, "armB": 168, "elbowB": 22, "armF": 56, "elbowF": 56, "weaponF": 72,
		"legF": 10, "kneeF": 8, "legB": -12, "kneeB": 8, "squash": 0.07}, "e": "out_back"},
	{"t": 0.86, "hold": true, "p": {"torso": -15, "squash": 0.09}},
	{"t": 0.95, "prev": true, "p": {"torso": -22, "armB": 176, "squash": 0.13}, "e": "in_out_quad"},
	{"t": 1.00, "hold": true, "p": {}},
])

## ... and thrown: the whole sleeve flung forward.
static var CALL_HIT: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": 30, "spine": 10, "head": -16, "twist": -8, "armB": 84, "elbowB": 4, "strAB": 0.32, "armF": 50, "elbowF": 60, "weaponF": 64,
		"legF": 36, "kneeF": 46, "legB": -28, "kneeB": 20, "squash": -0.06}, "smear": 1},
	{"t": 0.10, "hold": true, "p": {}},
	{"t": 0.30, "prev": true, "p": {"strAB": 0.03, "torso": 24}, "e": "out_back"},
	{"t": 0.62, "hold": true, "p": {"torso": 22, "armB": 70}},
	{"t": 1.00, "p": {}, "e": "settle"},
], {"lag": {"head": 0.04}})

# ---- the hop ----------------------------------------------------------------------------------------------------

## Ducks under its hat — the tell.
static var HOP_TELL: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {}},
	{"t": 0.36, "p": _DUCK, "e": "out_cubic"},
	{"t": 1.00, "hold": true, "p": {"squash": -0.25, "torso": 30}},
])

## In the air: shot out long, tucked at the top, legs out for the floor.
static var HOP_AIR: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": -10, "spine": -14, "head": -10, "air": 1, "armF": 120, "elbowF": 30, "weaponF": 40, "armB": -40, "elbowB": 10,
		"legF": 10, "kneeF": 4, "legB": -14, "kneeB": 8, "strLF": 0.12, "strLB": 0.12, "squash": 0.22}},
	{"t": 0.50, "p": {"torso": 24, "spine": 24, "head": 6, "air": 1, "rootY": 10, "armF": 70, "elbowF": 80, "weaponF": 30, "armB": 40, "elbowB": 90,
		"legF": 70, "kneeF": 112, "legB": 34, "kneeB": 104, "squash": -0.03}, "e": "spline"},
	{"t": 1.00, "p": {"torso": 6, "spine": -4, "head": -10, "air": 1, "armF": 130, "elbowF": 30, "weaponF": 30, "armB": -60, "elbowB": 10,
		"legF": 24, "kneeF": 12, "legB": -12, "kneeB": 10, "squash": 0.14}, "e": "out_quad"},
])

## Down: flat under the hat for two frames, up past standing, and it stands.
static var HOP_LAND: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": _DUCK},
	{"t": 0.22, "hold": true, "p": {"squash": -0.26}},
	{"t": 0.62, "p": {"squash": 0.07, "torso": 4}, "e": "out_back"},
	{"t": 1.00, "p": {}, "e": "settle"},
])

# ---- half HP, death ---------------------------------------------------------------------------------------

## Reels, ducks and takes hold of its cloud with both sleeves, and THROWS it up off its head.
static var PHASE: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": -24, "spine": -16, "head": -22, "armF": 104, "elbowF": 30, "weaponF": 46, "armB": -64, "elbowB": 20,
		"legF": 28, "kneeF": 18, "legB": -30, "kneeB": 40, "squash": 0.03}},
	{"t": 0.10, "hold": true, "p": {"torso": -28}},
	{"t": 0.26, "p": {"torso": 22, "spine": 26, "head": 22, "armF": 150, "elbowF": 62, "weaponF": -32, "armB": 150, "elbowB": 62,
		"legF": 52, "kneeF": 98, "legB": -6, "kneeB": 90, "squash": -0.2}, "e": "in_out_cubic"},
	{"t": 0.41, "hold": true, "p": {"squash": -0.26}},
	{"t": 0.46, "p": {"torso": -10, "spine": -18, "head": -26, "armF": 178, "elbowF": 4, "weaponF": -2, "strAF": 0.26, "armB": 176, "elbowB": 2, "strAB": 0.26,
		"legF": 6, "kneeF": 2, "legB": -8, "kneeB": 4, "squash": 0.24}, "e": "in_quad", "smear": 1},
	{"t": 0.51, "hold": true, "p": {}},
	{"t": 0.63, "prev": true, "p": {"strAF": 0.0, "strAB": 0.0, "squash": 0.06, "torso": -6}, "e": "out_back"},
	{"t": 0.86, "hold": true, "p": {"torso": -9, "armB": 168}},
	{"t": 1.00, "p": {}, "e": "in_out_cubic"},
], {"lag": {"head": 0.03}})

## Struck: thrown back on its heels, a stagger onto the staff, the staff goes — and it sits down hard.
static var DEATH: Array = Rig.clip(STAND, [
	{"t": 0.00, "p": {"torso": -30, "spine": -22, "head": -30, "armF": 122, "elbowF": 20, "weaponF": 36, "armB": -110, "elbowB": -16,
		"legF": 18, "kneeF": 6, "legB": -30, "kneeB": 12, "squash": 0.08, "rootX": -5}},
	{"t": 0.16, "hold": true, "p": {"torso": -36, "rootX": -8}},
	{"t": 0.34, "p": {"torso": 28, "spine": 24, "head": 22, "armF": 60, "elbowF": 62, "weaponF": 58, "armB": 52, "elbowB": 70,
		"legF": 26, "kneeF": 44, "legB": -12, "kneeB": 36, "squash": -0.06, "rootX": -12}, "e": "in_out_quad"},
	{"t": 0.48, "hold": true, "p": {"torso": 34, "head": 30, "squash": -0.1}},
	{"t": 0.58, "p": {"torso": -14, "spine": -6, "head": -20, "air": 1, "rootY": 6, "armF": 150, "elbowF": 20, "armB": 140, "elbowB": 24,
		"legF": 40, "kneeF": 30, "legB": 20, "kneeB": 34, "squash": 0.1, "rootX": -18}, "e": "in_quad"},
	{"t": 0.70, "p": {"torso": 4, "spine": 20, "head": 34, "air": 1, "rootY": 37, "armF": 34, "elbowF": 12, "armB": 14, "elbowB": 10,
		"legF": 82, "kneeF": 8, "legB": 70, "kneeB": 22, "squash": -0.2, "rootX": -22}, "e": "in_cubic"},
	{"t": 0.76, "hold": true, "p": {}},
	{"t": 0.88, "prev": true, "p": {"squash": -0.02, "torso": 14, "head": 44}, "e": "out_back"},
	{"t": 1.00, "hold": true, "p": {"torso": 18}},
])
