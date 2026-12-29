extends Job
## 해커 — a kid with big headphones and an open laptop on his arm. He types, and mouse cursors fly at them.
##
## Basic: one cursor over the top, one from below, and a DOUBLE CLICK: two cursors on the same spot, and the
## second one opens a window there that strikes whoever stands beside it. Trait 바이러스: every cursor that
## clicks on somebody leaves a virus; each virus makes that enemy take more from him, and when it falls its
## viruses jump to the nearest ones. Skill 강제 종료: he slams the lid shut, and round every infected enemy a
## window snaps shut with it: they stand still, and all their viruses go off at once.
## So the thumb has one question: who is infected by now, and is it time to shut them all down.
## Awakening 관리자: a second screen (one more cursor in the first two basics), windows that hold longer, and
## who falls inside one bursts.
##
## The drawings are in hacker_look.gd, the cursors in the air in hacker_cursors.gd.
##
## HOW THE MOVES ARE KEYED. Three gestures, none of them a finger tapping: the whole arm is thrown at the
## keys. The back arm is the desk ([upper arm, elbow, the way the keys lie]), the front one types. The front
## hand holds nothing, so its "held item" is the LID (Look): an absolute angle, 160 = open, 270 = shut on
## level keys. _keys() puts the typing hand ON the keys wherever the laptop is (`lift` px off them), so it
## never strikes beside them.

const Look := preload("res://src/jobs/hacker_look.gd")
const Cursors := preload("res://src/jobs/hacker_cursors.gd")

const VIRUS := &"hacker_virus"

# what a cursor is (Cursors.kind)
const K_B1 := 0
const K_B2 := 1
const K_B3A := 2                     # the first click of the double click
const K_B3B := 3                     # ... and the second one
const K_SIDE := 4                    # awakened: the one from the second screen
const K_BOUNCE := 5
const K_LEG := 6                     # the legacy's cursor (a &"proc")
const K_HOP := 7                     # not a blow: viruses on their way to the next one

# ---- numbers (the balance pass tunes these) -----------------------------------------------------------------------
const RANGE := 330.0
const F := 1.0 / 60.0
const B_LEN: Array[float] = [28.0, 28.0, 40.0]             # frames
const B_T: Array[float] = [10.0, 10.0, 12.0]
const B3_T2 := 22.0
const B_CW: Array[float] = [0.72, 0.72, 0.76]
const B_MULT: Array[float] = [1.05, 1.05, 0.75, 1.0]
const B_TAG: Array[StringName] = [&"hacker_b1", &"hacker_b2", &"hacker_b3", &"hacker_b3", &"hacker_side", &"hacker_bounce", &"hacker_leg", &"hacker_hop"]
## Where the screen is on the frame of each click (the joints are still those of the frame before it).
const B_FROM: Array[Vector2] = [Vector2(43.0, -54.0), Vector2(36.0, -72.0), Vector2(45.0, -52.0), Vector2(47.0, -40.0)]
## How far (px) each bows over (+) or under (-) the straight way: the first over the top, the second from below,
## the two of a double click almost straight.
const B_BOW: Array[float] = [46.0, -62.0, 14.0, -14.0]
const WIN_R := 120.0                 # the window a double click opens
const WIN_MULT := 1.25
const B3_KNOCK := 16.0
# ---- trait: 바이러스 ------------------------------------------------------------------------------------------------
const V_MAX := 5
const V_DUR := 6.0
const V_DMG := 0.04
const V_JUMP := 2
const V_JUMP_R := 330.0
# ---- skill: 강제 종료 ------------------------------------------------------------------------------------------------
const SK_LEN := 56.0                 # frames
const SK_T := 26.0
const SK_OPEN := 6.0
const SK_MULT := 1.5
const SK_PER := 0.4
const SK_STOP := 1.5
const SK_FEW := 3                    # with nobody infected: this many of the nearest
# ---- awakened ------------------------------------------------------------------------------------------------------
const AW_STOP := 2.2
const AW_BURST := 1.2
const AW_BURST_R := 92.0
const AW_SIDE := 0.45
const CINE_MULT := 3.0
# ---- job-only augments ---------------------------------------------------------------------------------------------
const TR_JUMP := 3
const TR_MAX := 7
const TR_STOP := 0.6
const TR_DOUBLE := 2
const TR_WEAK := 0.12
const TR_CD := 0.3
const TR_BOUNCE := 0.5
const TR_BOUNCE_R := 220.0
const TR_RUN := 0.20
const TR_RUN_T := 2.0
# ---- handed down to another job -------------------------------------------------------------------------------------
const LEG_MAX := 3
const LEG_DMG := 0.03
const LEG_EVERY := 3
const LEG_MULT := 0.6
const LEG_RANGE := 460.0
const LEG_SK_CD := 12.0
const LEG_SK_MULT := 2.6
const LEG_SK_STOP := 1.0
const LEG_SK_N := 5
const LEG_SK_LEN := 46.0
const LEG_SK_T := 20.0

# ---- the clips ----------------------------------------------------------------------------------------------------------
## The desk of the stance: the back forearm held level in front of him.
const DESK: Array[float] = [31.0, 58.0, 88.0]
const LID := 160.0


## Both arms: the back one as [upper arm, elbow, the way the keys lie], the front hand `lift` px off the
## middle of the keys (x along them, y away from them), its elbow UP, so the forearm comes down on them.
static func _on(lift: Vector2, lid: float, desk: Array[float], body: Dictionary) -> Dictionary:
	var a := deg_to_rad(desk[0])
	var b := a + deg_to_rad(desk[1])
	var tw := float(body.get("twist", 0.0))
	var a1 := deg_to_rad(float(body.get("torso", 0.0)) + 0.5 * float(body.get("spine", 0.0)))
	var stb := 1.0 + float(body.get("strAB", 0.0))
	var hand := Vector2(cos(a1), sin(a1)) * (-2.0 * tw) + (Vector2(sin(a), cos(a)) + Vector2(sin(b), cos(b))) * (Rig.L_UPPER * stb)
	var w := deg_to_rad(desk[2])
	var d := Vector2(sin(w), cos(w))
	var n := Vector2(d.y, -d.x)
	var to := hand + d * (-11.0 + 13.0 + Look.DEPTH.x * 0.5 + lift.x) + n * (4.0 + Look.DEPTH.y * 0.5 + 2.0 + lift.y)
	var l := Rig.L_UPPER * (1.0 + float(body.get("strAF", 0.0)))
	var r := clampf(to.length(), 5.0, 2.0 * l - 0.05)
	var half := acos(clampf(r / (2.0 * l), -1.0, 1.0))
	var dir := atan2(to.x, to.y)
	return Keys.arms([rad_to_deg(dir + half), rad_to_deg(half * -2.0), lid], desk, body)


static func _keys(t: float, lift: Vector2, lid: float, desk: Array[float], body: Dictionary, e: String = "linear", smear: int = 0) -> Dictionary:
	return {"t": t, "p": _on(lift, lid, desk, body), "e": e, "smear": smear}


static var STANCE_H: PackedFloat32Array = Rig.pose(_on(Vector2(0.0, 5.0), LID, DESK, {
	"torso": 9, "spine": 17, "head": 11, "legF": 16, "kneeF": 14, "legB": -12, "kneeB": 13, "twist": 1.0,
}))

## 1. One key from high up: the arm goes straight up over his head, the laptop comes up to meet it, and the
## whole body falls on the key.
static var C_ONE: Array = Rig.clip(STANCE_H, [
	Keys.k(0.0, [112, 10, 158], [28, 52, 92], {"torso": -3, "spine": -3, "twist": -2, "squash": -0.02, "rootX": -2, "head": 4, "legF": 22, "kneeF": 8, "legB": -14, "kneeB": 12}),
	Keys.k(5.0 / 28.0, [116, 40, 154], [40, 50, 98], {"torso": -15, "spine": -11, "twist": -4, "hips": 2, "squash": -0.03, "rootX": -6, "head": 12, "legF": 33, "kneeF": 4, "legB": -12, "kneeB": 20, "strAF": 0.12}, "out_quad"),
	Keys.k(8.0 / 28.0, [118, 46, 152], [43, 48, 101], {"torso": -19, "spine": -13, "twist": -5, "hips": 3, "squash": -0.05, "rootX": -8, "head": 15, "legF": 36, "kneeF": 4, "legB": -12, "kneeB": 25, "strAF": 0.14}),
	Keys.k(9.0 / 28.0, [122, 4, 158], [28, 46, 90], {"torso": 4, "spine": -2, "twist": 0, "squash": -0.03, "rootX": 3, "head": 2, "legF": 42, "kneeF": 36, "legB": -24, "kneeB": 6, "strAF": 0.12}, "in_quad"),
	_keys(10.0 / 28.0, Vector2(2.0, -1.0), 146.0, [6, 46, 76], {"torso": 29, "spine": 20, "twist": 5, "hips": -3, "squash": -0.10, "rootX": 8, "head": -8, "legF": 50, "kneeF": 42, "legB": -34, "kneeB": 0}, "in_quad", 1),
	_keys(12.0 / 28.0, Vector2(2.0, -1.0), 143.0, [4, 46, 75], {"torso": 31, "spine": 21, "twist": 5, "hips": -3, "squash": -0.11, "rootX": 8, "head": -8, "legF": 50, "kneeF": 42, "legB": -34, "kneeB": 0}, "linear", 1),
	_keys(17.0 / 28.0, Vector2(4.0, 11.0), 172.0, [20, 52, 95], {"torso": 7, "spine": 3, "twist": 2, "squash": 0.02, "rootX": 3, "head": 4, "legF": 34, "kneeF": 26, "legB": -26, "kneeB": 2}, "out_back"),
	_keys(21.0 / 28.0, Vector2(0.0, 9.0), 163.0, [24, 51, 90], {"torso": 5, "spine": 5, "twist": 1, "rootX": 2, "head": 4, "legF": 28, "kneeF": 20, "legB": -22, "kneeB": 4}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.05}})

## 2. A swipe: he winds the arm down behind his hip, rakes it up across the keys and throws the cursor off
## the far edge, up on his toes.
static var C_SWIPE: Array = Rig.clip(STANCE_H, [
	Keys.k(0.0, [-6, 40, 160], [30, 50, 90], {"torso": 12, "spine": 8, "twist": -3, "squash": -0.05, "rootX": -1, "head": 0, "legF": 30, "kneeF": 28, "legB": -20, "kneeB": 8}),
	Keys.k(5.0 / 28.0, [-54, 22, 166], [44, 42, 90], {"torso": 24, "spine": 14, "twist": -6, "hips": -3, "squash": -0.13, "rootX": -2, "head": -6, "legF": 48, "kneeF": 58, "legB": -28, "kneeB": 6}, "out_quad"),
	Keys.k(8.0 / 28.0, [-66, 20, 168], [46, 40, 90], {"torso": 28, "spine": 16, "twist": -7, "hips": -4, "squash": -0.16, "rootX": -2, "head": -8, "legF": 52, "kneeF": 66, "legB": -30, "kneeB": 6}),
	Keys.k(9.0 / 28.0, [44, 14, 156], [36, 48, 92], {"torso": 10, "spine": 2, "twist": -1, "squash": -0.02, "rootX": 1, "head": -2, "legF": 34, "kneeF": 32, "legB": -24, "kneeB": 2}, "in_quad"),
	Keys.k(10.0 / 28.0, [116, 2, 134], [28, 58, 104], {"torso": -14, "spine": -14, "twist": 7, "hips": 3, "squash": 0.10, "rootX": 5, "rootY": -3, "head": 6, "legF": 22, "kneeF": 2, "legB": -24, "kneeB": 4, "strAF": 0.26}, "in_quad"),
	Keys.k(12.0 / 28.0, [124, 4, 132], [28, 58, 106], {"torso": -17, "spine": -16, "twist": 7, "hips": 3, "squash": 0.10, "rootX": 5, "rootY": -3, "head": 7, "legF": 22, "kneeF": 2, "legB": -24, "kneeB": 4, "strAF": 0.18}),
	Keys.k(17.0 / 28.0, [116, 2, 164], [26, 54, 92], {"torso": -6, "spine": -5, "twist": 4, "squash": -0.02, "rootX": 3, "head": 4, "legF": 22, "kneeF": 12, "legB": -20, "kneeB": 6}, "out_back"),
	_keys(22.0 / 28.0, Vector2(2.0, 10.0), 162.0, [25, 51, 90], {"torso": 2, "spine": 3, "twist": 2, "squash": -0.02, "rootX": 1, "head": 4, "legF": 20, "kneeF": 14, "legB": -18, "kneeB": 8}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.05}})

## 3. The double click: a short hard one out of a crouch, he bounces off it with a knee in the air, and lands
## on the second with everything.
static var C_DOUBLE: Array = Rig.clip(STANCE_H, [
	Keys.k(0.0, [112, -6, 158], [22, 60, 92], {"torso": 10, "spine": 8, "squash": -0.05, "rootX": -1, "head": 2, "legF": 28, "kneeF": 28, "legB": -20, "kneeB": 10}),
	Keys.k(6.0 / 40.0, [118, 14, 154], [18, 66, 96], {"torso": 2, "spine": 4, "twist": -3, "squash": -0.10, "rootX": -4, "head": 8, "legF": 40, "kneeF": 44, "legB": -18, "kneeB": 26}, "out_quad"),
	Keys.k(10.0 / 40.0, [122, 16, 152], [16, 68, 97], {"torso": -1, "spine": 3, "twist": -4, "squash": -0.12, "rootX": -5, "head": 9, "legF": 42, "kneeF": 48, "legB": -18, "kneeB": 30}),
	_keys(12.0 / 40.0, Vector2(2.0, -1.0), 148.0, [10, 50, 82], {"torso": 22, "spine": 16, "twist": 4, "squash": -0.10, "rootX": 3, "head": -4, "legF": 44, "kneeF": 46, "legB": -26, "kneeB": 8}, "in_cubic", 1),
	_keys(13.0 / 40.0, Vector2(2.0, -1.0), 147.0, [10, 50, 82], {"torso": 23, "spine": 16, "twist": 4, "squash": -0.10, "rootX": 3, "head": -4, "legF": 44, "kneeF": 46, "legB": -26, "kneeB": 8}),
	Keys.k(18.0 / 40.0, [116, 38, 160], [40, 50, 100], {"torso": -14, "spine": -11, "twist": -4, "squash": 0.12, "rootX": -2, "rootY": -13, "air": 1.0, "head": 10, "legF": 76, "kneeF": 96, "legB": -8, "kneeB": 10, "strAF": 0.12}, "out_quad"),
	Keys.k(20.0 / 40.0, [118, 48, 160], [43, 48, 102], {"torso": -17, "spine": -13, "twist": -5, "squash": 0.12, "rootX": -2, "rootY": -14, "air": 1.0, "head": 13, "legF": 80, "kneeF": 100, "legB": -8, "kneeB": 14, "strAF": 0.14}),
	_keys(22.0 / 40.0, Vector2(2.0, -1.0), 142.0, [5, 45, 70], {"torso": 38, "spine": 24, "twist": 6, "hips": -4, "squash": -0.16, "rootX": 12, "head": -12, "legF": 62, "kneeF": 70, "legB": -46, "kneeB": 0}, "in_cubic", 1),
	_keys(25.0 / 40.0, Vector2(2.0, -1.0), 139.0, [3, 45, 69], {"torso": 40, "spine": 25, "twist": 6, "hips": -4, "squash": -0.17, "rootX": 12, "head": -12, "legF": 62, "kneeF": 70, "legB": -46, "kneeB": 0}, "linear", 1),
	_keys(30.0 / 40.0, Vector2(4.0, 11.0), 172.0, [20, 52, 96], {"torso": 12, "spine": 7, "twist": 3, "squash": 0.0, "rootX": 6, "head": 2, "legF": 46, "kneeF": 46, "legB": -34, "kneeB": 0}, "out_back"),
	_keys(34.0 / 40.0, Vector2(0.0, 9.0), 163.0, [23, 51, 90], {"torso": 8, "spine": 6, "twist": 2, "squash": -0.02, "rootX": 4, "head": 3, "legF": 34, "kneeF": 28, "legB": -26, "kneeB": 2}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.04}})

## 강제 종료: the laptop goes up in front of him, its mouth wide open, both arms long; then he bites it shut
## against his belly with his whole weight.
static func _sk_clip(base: PackedFloat32Array) -> Array:
	return Rig.clip(base, [
		_keys(0.0, Vector2(4.0, 6.0), 152.0, [22, 58, 90], {"torso": 12, "spine": 10, "squash": -0.08, "rootX": -1, "head": 4, "legF": 34, "kneeF": 38, "legB": -22, "kneeB": 10}),
		Keys.k(9.0 / SK_LEN, [118, 14, 140], [66, 44, 108], {"torso": -10, "spine": -8, "twist": 3, "squash": 0.07, "rootX": -4, "rootY": -2, "head": 4, "legF": 26, "kneeF": 6, "legB": -22, "kneeB": 4, "strAF": 0.10}, "out_back"),
		Keys.k(18.0 / SK_LEN, [126, 12, 130], [74, 40, 112], {"torso": -17, "spine": -13, "twist": 4, "hips": 3, "squash": 0.04, "rootX": -9, "head": 8, "legF": 36, "kneeF": 8, "legB": -20, "kneeB": 22, "strAF": 0.12}, "in_out_quad"),
		Keys.k(23.0 / SK_LEN, [130, 12, 126], [77, 38, 114], {"torso": -21, "spine": -15, "twist": 4, "hips": 4, "squash": 0.0, "rootX": -11, "head": 10, "legF": 40, "kneeF": 8, "legB": -19, "kneeB": 32, "strAF": 0.12}),
		Keys.k(25.0 / SK_LEN, [84, 40, 196], [50, 50, 100], {"torso": 8, "spine": 0, "twist": 4, "squash": -0.06, "rootX": 1, "head": 0, "legF": 46, "kneeF": 44, "legB": -26, "kneeB": 6}, "in_quad"),
		_keys(SK_T / SK_LEN, Vector2(1.0, 8.0), 262.0, [-6, 58, 80], {"torso": 40, "spine": 30, "twist": 8, "hips": -4, "squash": -0.20, "rootX": 8, "head": -4, "legF": 60, "kneeF": 76, "legB": -40, "kneeB": 8}, "in_quad", 1),
		_keys(33.0 / SK_LEN, Vector2(1.0, 8.0), 265.0, [-8, 58, 80], {"torso": 42, "spine": 31, "twist": 8, "hips": -4, "squash": -0.21, "rootX": 8, "head": -4, "legF": 60, "kneeF": 76, "legB": -40, "kneeB": 8}, "linear", 1),
		_keys(39.0 / SK_LEN, Vector2(1.0, 11.0), 262.0, [20, 54, 92], {"torso": 14, "spine": 10, "twist": 3, "squash": 0.02, "rootX": 4, "head": 2, "legF": 40, "kneeF": 36, "legB": -30, "kneeB": 2}, "out_back"),
		_keys(43.0 / SK_LEN, Vector2(1.0, 11.0), 260.0, [22, 54, 90], {"torso": 12, "spine": 9, "twist": 3, "squash": -0.02, "rootX": 3, "head": 2, "legF": 36, "kneeF": 32, "legB": -26, "kneeB": 4}),
		_keys(48.0 / SK_LEN, Vector2(3.0, 14.0), 156.0, [25, 51, 92], {"torso": 5, "spine": 4, "twist": 1, "squash": 0.03, "rootX": 1, "head": 3, "legF": 22, "kneeF": 14, "legB": -18, "kneeB": 8}, "out_back"),
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	], {"lag": {"head": 0.03}})


static var C_QUIT: Array = _sk_clip(STANCE_H)

## The win gesture: the lid is clapped shut, the laptop goes flat under his arm (_win_tuck), and with the other
## hand on the headphones, its elbow out behind him, he nods to what he hears.
const W_SHUT := 0.21
const W_TUCK := 0.40
static var C_WIN: Array = Rig.clip(STANCE_H, [
	{"t": 0.0, "p": {}},
	Keys.k(0.11, [98, 38, 156], [34, 50, 94], {"torso": -5, "spine": -5, "twist": -2, "squash": 0.04, "rootX": -2, "head": 2, "legF": 19, "kneeF": 3, "legB": -13, "kneeB": 5}, "out_quad"),
	_keys(W_SHUT, Vector2(1.0, 8.0), 264.0, [12, 56, 84], {"torso": 16, "spine": 14, "twist": 3, "squash": -0.09, "head": 8, "legF": 28, "kneeF": 32, "legB": -20, "kneeB": 14}, "in_quad"),
	_keys(0.255, Vector2(1.0, 8.0), 267.0, [14, 56, 85], {"torso": 14, "spine": 13, "twist": 3, "squash": -0.08, "head": 8, "legF": 27, "kneeF": 29, "legB": -19, "kneeB": 13}),
	Keys.k(0.33, [-34, 150, 280], [-18, 78, 92], {"torso": 0, "spine": 10, "twist": 0, "squash": 0.02, "head": 4, "legF": 23, "kneeF": 12, "legB": -14, "kneeB": 7}, "in_quad"),
	Keys.k(W_TUCK, [-92, 253, 282], [-46, 92, 100], {"torso": -10, "spine": 7, "twist": -1, "squash": 0.03, "head": -3, "legF": 18, "kneeF": 1, "legB": -13, "kneeB": 5}, "out_quad"),
	Keys.k(0.50, [-115, 255, 282], [-46, 92, 100], {"torso": -5, "spine": 14, "twist": -1, "squash": -0.03, "head": 16, "legF": 19, "kneeF": 11, "legB": -13, "kneeB": 11}, "in_out_sine"),
	Keys.k(0.595, [-97, 254, 282], [-46, 92, 100], {"torso": -8, "spine": 9, "twist": -1, "squash": 0.0, "head": 0, "legF": 18, "kneeF": 3, "legB": -13, "kneeB": 6}, "in_out_sine"),
	Keys.k(0.69, [-115, 255, 282], [-46, 92, 100], {"torso": -5, "spine": 14, "twist": -1, "squash": -0.03, "head": 16, "legF": 19, "kneeF": 11, "legB": -13, "kneeB": 11}, "in_out_sine"),
	Keys.k(0.785, [-97, 254, 282], [-46, 92, 100], {"torso": -8, "spine": 9, "twist": -1, "squash": 0.0, "head": 1, "legF": 18, "kneeF": 3, "legB": -13, "kneeB": 6}, "in_out_sine"),
	Keys.k(0.89, [10, 90, 246], [4, 72, 92], {"torso": 0, "spine": 7, "twist": 0, "squash": -0.02, "head": 4, "legF": 17, "kneeF": 8, "legB": -12, "kneeB": 8}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "out_quad"},
])


## How far the shut laptop has gone flat under his arm at `f` of the gesture.
static func _win_tuck(f: float) -> float:
	return smoothstep(0.26, W_TUCK, f) * (1.0 - smoothstep(0.785, 0.88, f))


# ---- how he moves -------------------------------------------------------------------------------------------------------
## He walks the way one walks with a screen in front of one's nose: bent over it, small quick steps on flat soles
## that never leave the floor, the hand on the keys all the way. Now and then a glance over the lid.
const STEP_K := 1.55                 # his steps are that much shorter and quicker than a plain run
static var RUN_H: Dictionary = Rig.run_style({"lean": 15.0, "arm_swing": 0.0, "elbow": 60.0, "knee": -9.0, "bob": 0.8, "sink": 5.0,
	"spine": 24.0, "twist": 0.4, "sq": 0.012, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})

## Setting off: the feet go first, he is left sitting behind them; then he tips over the laptop and is off.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -19, "spine": -7, "head": 10, "rootX": -5, "rootY": 5, "squash": -0.05}},
	{"t": 0.34, "p": {"torso": -11, "spine": -4, "head": 7, "rootX": -3, "rootY": 3, "squash": -0.02}, "e": "out_quad"},
	{"t": 0.68, "p": {"torso": 7, "spine": 4, "head": -5, "rootX": 2, "squash": 0.02}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.06}})
## He has not seen that he is there: he slides on, tips over the laptop, catches himself - and only then his head
## comes up. A look round, and down to the screen again.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 8, "spine": 6, "head": 4, "rootX": -8, "rootY": 5, "squash": -0.05}},
	{"t": 0.17, "p": {"torso": 21, "spine": 12, "head": 8, "rootX": 4, "rootY": 6, "squash": -0.09}, "e": "out_quad"},
	{"t": 0.36, "p": {"torso": -15, "spine": -17, "head": -21, "rootX": -4, "rootY": -1, "squash": 0.06}, "e": "in_out_quad"},
	{"t": 0.46, "p": {"torso": -11, "spine": -14, "head": -27, "rootX": -3, "squash": 0.03}, "e": "out_quad"},
	{"t": 0.74, "p": {"torso": -9, "spine": -12, "head": -23, "rootX": -2, "squash": 0.02}},
	{"t": 0.89, "p": {"torso": 3, "spine": 2, "head": 5, "squash": -0.015}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "out_quad"},
])
## Turning: he swings round under the screen, his head never leaves it.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -13, "spine": -6, "head": 13, "rootX": -4, "rootY": 5, "squash": -0.06}},
	{"t": 0.32, "p": {"torso": -7, "spine": -3, "head": 8, "rootX": -2, "rootY": 5, "squash": -0.05}, "e": "out_quad"},
	{"t": 0.7, "p": {"torso": 8, "spine": 4, "head": -6, "rootX": 1.5, "rootY": -1, "squash": 0.03}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])

## Struck from the front: the laptop flies up at his nose and the lid claps shut on it; he hugs it shut, both arms round
## it, and opens it again.
static var M_HURT_B: Array = Rig.clip(STANCE_H, [
	Keys.k(0.0, [122, 40, 148], [58, 62, 116], {"torso": -24, "spine": -34, "head": -22, "strAF": 0.1, "legF": 54, "kneeF": 80, "legB": -13, "kneeB": 7, "rootX": -6, "squash": 0.07, "headSq": 0.1, "twist": -4}),
	Keys.k(0.12, [134, 42, 292], [70, 66, 126], {"torso": -28, "spine": -38, "head": -28, "strAF": 0.06, "legF": 60, "kneeF": 84, "legB": -13, "kneeB": 7, "rootX": -7, "squash": 0.05, "headSq": 0.08, "twist": -4}, "in_quad"),
	Keys.k(0.26, [140, 44, 298], [72, 66, 128], {"torso": -30, "spine": -39, "head": -30, "legF": 63, "kneeF": 84, "legB": -13, "kneeB": 8, "rootX": -7, "squash": 0.04, "headSq": 0.05, "twist": -4}),
	Keys.k(0.58, [38, 92, 272], [14, 96, 98], {"torso": 17, "spine": 27, "head": 22, "legF": 28, "kneeF": 40, "legB": -24, "kneeB": 28, "rootX": -2, "squash": -0.12, "headSq": -0.07, "twist": 3}, "in_quad"),
	Keys.k(0.74, [36, 90, 268], [16, 90, 94], {"torso": 12, "spine": 23, "head": 17, "legF": 24, "kneeF": 30, "legB": -20, "kneeB": 24, "rootX": -1, "squash": -0.06, "twist": 2}, "out_quad"),
	_keys(0.88, Vector2(4.0, 13.0), 146.0, [30, 58, 90], {"torso": 6, "spine": 13, "head": 6, "legF": 18, "kneeF": 16, "legB": -14, "kneeB": 15}, "out_back"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.04}})
## Struck from behind: the laptop shoots out of his arms in front of him, the lid falls flat open, and he runs after it
## with the other hand until he has it again.
static var M_HURT_F: Array = Rig.clip(STANCE_H, [
	Keys.k(0.0, [-34, 66, 118], [66, 14, 74], {"torso": 24, "spine": -32, "head": -28, "strAB": 0.12, "legF": 24, "kneeF": 26, "legB": -34, "kneeB": 84, "rootX": 6, "squash": 0.07, "headSq": 0.1, "twist": -4}),
	Keys.k(0.24, [-46, 56, 92], [62, 8, 56], {"torso": 30, "spine": -36, "head": -34, "strAB": 0.1, "legF": 26, "kneeF": 28, "legB": -40, "kneeB": 86, "rootX": 7, "squash": 0.04, "twist": -5}, "out_quad"),
	Keys.k(0.42, [84, 12, 112], [52, 30, 70], {"torso": 38, "spine": 2, "head": -4, "strAF": 0.1, "legF": 44, "kneeF": 48, "legB": -34, "kneeB": 36, "rootX": 5, "squash": -0.05, "twist": 3}, "in_quad"),
	_keys(0.62, Vector2(6.0, 1.0), 150.0, [34, 62, 100], {"torso": 34, "spine": 24, "head": 18, "legF": 40, "kneeF": 52, "legB": -28, "kneeB": 16, "rootX": 3, "squash": -0.12, "headSq": -0.07, "twist": 3}, "in_out_quad"),
	_keys(0.82, Vector2(2.0, 8.0), 166.0, [32, 58, 92], {"torso": 12, "spine": 16, "head": 8, "legF": 24, "kneeF": 22, "legB": -18, "kneeB": 14, "rootX": 1, "squash": 0.02, "twist": 1}, "out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.04}})

## The opening: he stands up straight for once, the shut laptop clamped under his arm (_open_tuck). Fingers together,
## pushed out in front of him: crack. A roll of the neck. Then the laptop comes round, the lid flies up, and he is gone
## behind it.
const OP_CRACK := 0.27
const OP_LIFT := 0.50
const OP_FLIP := 0.70
static var C_OPEN: Array = Rig.clip(STANCE_H, [
	Keys.k(0.0, [16, 92, 266], [6, 98, 92], {"torso": 0, "spine": 6, "head": 4, "squash": -0.01, "legF": 14, "kneeF": 4, "legB": -14, "kneeB": 5}),
	Keys.k(0.15, [8, 118, 266], [-4, 122, 92], {"torso": -5, "spine": 8, "head": 11, "twist": -1, "squash": -0.03, "rootX": -2, "legF": 17, "kneeF": 9, "legB": -13, "kneeB": 11}, "in_out_sine"),
	Keys.k(OP_CRACK, [40, 46, 266], [24, 60, 92], {"torso": 5, "spine": 13, "head": -4, "twist": 2, "squash": 0.02, "rootX": 1, "legF": 15, "kneeF": 3, "legB": -15, "kneeB": 3, "strAF": 0.08, "strAB": 0.06}, "in_quad"),
	Keys.k(0.33, [43, 42, 266], [26, 56, 92], {"torso": 6, "spine": 15, "head": -7, "twist": 2, "squash": 0.03, "rootX": 1, "legF": 15, "kneeF": 2, "legB": -15, "kneeB": 3, "strAF": 0.1, "strAB": 0.08}),
	Keys.k(0.43, [18, 82, 266], [6, 88, 92], {"torso": -4, "spine": 3, "head": -15, "twist": 0, "squash": 0.01, "legF": 15, "kneeF": 6, "legB": -13, "kneeB": 8}, "in_out_quad"),
	Keys.k(OP_LIFT, [8, 74, 266], [-30, 84, 98], {"torso": -4, "spine": 7, "head": 3, "twist": -3, "squash": -0.02, "legF": 18, "kneeF": 12, "legB": -13, "kneeB": 12}, "in_out_quad"),
	_keys(0.63, Vector2(9.0, 7.0), 268.0, [36, 60, 96], {"torso": 1, "spine": 8, "head": 7, "twist": 2, "squash": 0.02, "legF": 17, "kneeF": 10, "legB": -14, "kneeB": 9}, "out_back"),
	Keys.k(OP_FLIP, [92, 26, 176], [36, 56, 90], {"torso": -6, "spine": 2, "head": 4, "twist": 3, "squash": 0.05, "rootX": -1, "legF": 14, "kneeF": 2, "legB": -14, "kneeB": 4, "strAF": 0.08}, "in_quad"),
	Keys.k(0.77, [104, 22, 142], [35, 56, 88], {"torso": -8, "spine": 0, "head": 5, "twist": 3, "squash": 0.05, "rootX": -2, "legF": 15, "kneeF": 3, "legB": -14, "kneeB": 6}, "out_quad"),
	_keys(0.88, Vector2(3.0, -1.0), 163.0, [29, 58, 86], {"torso": 14, "spine": 22, "head": 15, "twist": 2, "squash": -0.05, "rootX": 1, "legF": 20, "kneeF": 21, "legB": -14, "kneeB": 15}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "out_quad"},
], {"lag": {"head": 0.03}})


## How far the laptop is still clamped under his arm at `f` of the opening (it leaves it with the hand that takes it).
static func _open_tuck(f: float) -> float:
	return 1.0 - smoothstep(OP_LIFT, 0.61, f)

# ---- the awakening (seconds) ----------------------------------------------------------------------------------------
const CINE_DUR := 1.75
const CINE_T_TAPS: Array[float] = [0.16, 0.26, 0.36, 0.45, 0.53]
const CINE_T_GROW := 0.80
const CINE_T_SHUT := 1.22
static var C_CINE: Array = _cine_clip()


## Bent low over the keys, five quick ones; a hand high in the air, and the key that opens the second screen;
## then the lid.
static func _cine_clip() -> Array:
	var low := {"torso": 26, "spine": 24, "twist": 5, "squash": -0.12, "rootX": 1, "head": 10, "legF": 50, "kneeF": 62, "legB": -32, "kneeB": 14}
	var low2 := {"torso": 23, "spine": 22, "twist": 3, "squash": -0.09, "rootX": 1, "head": 6, "legF": 48, "kneeF": 58, "legB": -31, "kneeB": 14}
	var keys: Array = [_keys(0.0, Vector2(0.0, 10.0), LID, DESK, {"torso": 6, "spine": 8, "head": 4, "legF": 22, "kneeF": 18, "legB": -18, "kneeB": 10}),
		_keys(0.10 / CINE_DUR, Vector2(-2.0, 13.0), 156.0, [14, 58, 86], low2, "out_quad")]
	for i in CINE_T_TAPS.size():
		var x := 4.0 if i % 2 == 0 else -4.0
		keys.append(_keys(CINE_T_TAPS[i] / CINE_DUR, Vector2(x, -1.0), 152.0, [10, 56, 82], low, "in_quad"))
		keys.append(_keys((CINE_T_TAPS[i] + 0.045) / CINE_DUR, Vector2(-x, 11.0), 157.0, [14, 58, 86], low2, "out_quad"))
	keys.append_array([
		Keys.k(0.68 / CINE_DUR, [116, 40, 156], [40, 50, 98], {"torso": -17, "spine": -14, "twist": -7, "squash": 0.08, "rootX": -7, "head": 10, "legF": 34, "kneeF": 6, "legB": -14, "kneeB": 24}, "out_quad"),
		Keys.k(0.76 / CINE_DUR, [118, 46, 154], [43, 48, 101], {"torso": -21, "spine": -16, "twist": -8, "squash": 0.06, "rootX": -9, "head": 12, "legF": 37, "kneeF": 6, "legB": -13, "kneeB": 32}),
		_keys(CINE_T_GROW / CINE_DUR, Vector2(2.0, -1.0), 146.0, [6, 46, 76], {"torso": 30, "spine": 21, "twist": 5, "hips": -4, "squash": -0.14, "rootX": 9, "head": -10, "legF": 54, "kneeF": 52, "legB": -38, "kneeB": 0}, "in_cubic", 1),
		_keys(0.88 / CINE_DUR, Vector2(2.0, -1.0), 144.0, [4, 46, 75], {"torso": 31, "spine": 22, "twist": 5, "hips": -4, "squash": -0.15, "rootX": 9, "head": -10, "legF": 54, "kneeF": 52, "legB": -38, "kneeB": 0}, "linear", 1),
		Keys.k(1.02 / CINE_DUR, [120, 14, 138], [68, 44, 108], {"torso": -12, "spine": -10, "twist": 3, "squash": 0.10, "rootX": -4, "rootY": -3, "head": 2, "legF": 26, "kneeF": 4, "legB": -22, "kneeB": 4, "strAF": 0.10}, "out_back"),
		Keys.k(1.17 / CINE_DUR, [128, 12, 128], [75, 40, 113], {"torso": -20, "spine": -15, "twist": 4, "squash": 0.04, "rootX": -10, "head": 8, "legF": 40, "kneeF": 8, "legB": -19, "kneeB": 30, "strAF": 0.12}),
		_keys(CINE_T_SHUT / CINE_DUR, Vector2(1.0, 8.0), 262.0, [-6, 58, 80], {"torso": 40, "spine": 30, "twist": 8, "hips": -4, "squash": -0.20, "rootX": 8, "head": -4, "legF": 60, "kneeF": 76, "legB": -40, "kneeB": 8}, "in_cubic", 1),
		_keys(1.36 / CINE_DUR, Vector2(1.0, 8.0), 265.0, [-8, 58, 80], {"torso": 42, "spine": 31, "twist": 8, "hips": -4, "squash": -0.21, "rootX": 8, "head": -4, "legF": 60, "kneeF": 76, "legB": -40, "kneeB": 8}, "linear", 1),
		_keys(1.50 / CINE_DUR, Vector2(2.0, 14.0), 154.0, [27, 52, 94], {"torso": 0, "spine": 0, "twist": 1, "squash": 0.05, "rootX": 2, "head": 0, "legF": 26, "kneeF": 14, "legB": -22, "kneeB": 4}, "out_back"),
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])
	return Rig.clip(STANCE_H, keys)


# ---- state ----------------------------------------------------------------------------------------------------------------
## The colour of everything he sends (Player.job_accent).
var accent: Color = Pal.HACKER

var _pl: Player = null
var _node_ref: Cursors = null
var _acts: Array[Dictionary] = []
var _act_quit: Dictionary = {}
var _look_awake: bool = false
var _grow_t: float = -9.0            # when the second screen began to swing out
# the blow that is being dealt: how many viruses its target had before this click left its own
var _pre_e: Enemy = null
var _pre_n: int = 0
# his windows: one record per enemy inside one
const WINS := 28
var _w_n: int = 0
var _w_live := PackedByteArray()
var _w_id := PackedInt64Array()
var _w_at := PackedVector2Array()    # where it was last seen (feet)
var _w_half := PackedVector2Array()
var _w_t0 := PackedFloat32Array()    # it opened
var _w_snap := PackedFloat32Array()  # it snapped shut on the body (INF = still open)
var _w_end := PackedFloat32Array()   # it goes away
var _w_hold := PackedByteArray()     # 1 = the body inside stands still because of it

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _legacy_mode: bool = false
var _leg_n: int = 0
var _leg_act: Dictionary = {}
var _leg_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"hacker"
	name = "해커"
	title = "컴퓨터 박사"
	tags = "원거리 / 바이러스 / 여럿"
	tagline = "바이러스를 옮기고, 한꺼번에 꺼 버린다."
	glyph = "해"
	base_stats = {"max_hp": 94.0, "atk": 9.5, "aspd": 1.0, "move": 250.0, "def": 0.0, "crit": 0.05, "crit_dmg": 1.5}
	skill_label = "강제 종료"
	skill_icon = &"hacker_quit"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 350.0
	engage_range = RANGE
	stance = STANCE_H
	run_style = RUN_H
	moves = {&"start": [M_START, 0.22], &"stop": [M_STOP, 0.62], &"turn": [M_TURN, 0.30], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.6, "accel": 1.0, "stop": 1.0}
	awake_gain = {"max_hp": 45.0, "atk": 0.28, "aspd": 0.10}
	awake_heal = 0.35
	awaken_name = "관리자"
	awaken_title = "해커 각성"
	awaken_tagline = "화면이 하나 더 열리고, 갇힌 적은 터진다."
	_w_live.resize(WINS)
	_w_id.resize(WINS)
	_w_at.resize(WINS)
	_w_half.resize(WINS)
	_w_t0.resize(WINS)
	_w_snap.resize(WINS)
	_w_end.resize(WINS)
	_w_hold.resize(WINS)
	Enemy.STACK_STYLE[VIRUS] = {"shape": "dot", "col": Pal.HACKER}
	_build_actions()


func _build_actions() -> void:
	_acts = []
	var clips: Array = [C_ONE, C_SWIPE, C_DOUBLE]
	for i in 3:
		var evs: Array = [{"t": B_T[i] / B_LEN[i], "fn": _click.bind(i)}]
		if i == 2:
			evs.append({"t": B3_T2 / B_LEN[2], "fn": _click.bind(3)})
		_acts.append({
			"id": B_TAG[i], "kind": &"basic", "dur": B_LEN[i] * F, "aspd": true, "clip": clips[i], "move": 0.85,
			"aim_range": 350.0, "aim_pose": 0.3, "aim_back": 1.0, "strike_t": B_T[i] / B_LEN[i], "cancel": B_CW[i], "blend": 0.034, "events": evs,
		})
	_act_quit = {
		"id": &"hacker_quit", "kind": &"skill", "dur": SK_LEN * F, "aspd": false, "clip": C_QUIT, "move": 0.0,
		"aim_range": 700.0, "aim_pose": 0.0, "cancel": 0.72, "blend": 0.034, "armor": [0.0, 0.5], "plant": true,
		"events": [{"t": SK_OPEN / SK_LEN, "fn": _quit_open}, {"t": SK_T / SK_LEN, "fn": _quit_shut}],
		"strikes": [SK_T / SK_LEN],
	}


# --- contract ---------------------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_pl = p
	_legacy_mode = false
	_wins_clear()
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.on(&"kill", _on_kill, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	p.keep(&"hacker_windows", _pack_wins, _set_wins)


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(p: Player) -> Dictionary:
	if _quit_list(p).is_empty():           # nobody in sight: it is not spent
		Sfx.play(&"ui_deny", 0.7)
		return {}
	return _act_quit


func win_clip() -> Dictionary:
	return win(&"hacker_win", C_WIN, 0.78, [W_TUCK, 0.785], {"events": [{"t": W_SHUT, "fn": _win_shut_lid}]})


func _win_shut_lid(_p: Player) -> void:
	Sfx.play(&"ui_tap", 0.8, 0.7)
	Sfx.play(&"ui_flip", 0.4, 0.8)


func update(p: Player, _dt: float) -> void:
	_tick_wins(p)
	if has_trait(&"weak"):
		_tick_weak(p)


func open_clip() -> Dictionary:
	return open_move(&"hacker_open", C_OPEN, 0.95, {"events": [{"t": OP_CRACK, "fn": _open_crack}, {"t": OP_FLIP, "fn": _open_flip}]})


func _open_crack(_p: Player) -> void:
	Sfx.play(&"ui_tap", 0.45, 0.55)


func _open_flip(_p: Player) -> void:
	Sfx.play(&"ui_flip", 0.5, 1.0)


# what he does in one round of waiting (seconds): a burst of typing, a shorter one; then he leans in, reads, and
# presses ONE key with the whole arm
const IDLE_T := 4.6
static var ID_U := PackedFloat32Array([2.5, 2.95, 3.4, 3.52, 3.66, 3.86, 4.3])
static var ID_BODY := PackedFloat32Array([0.0, 8.0, 10.0, 15.0, 13.0, -5.0, 0.0])
static var ID_HAND := PackedFloat32Array([5.0, 13.0, 27.0, -1.0, -1.0, 15.0, 5.0])


func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 0.7)
	var u := fposmod(time, IDLE_T)
	var up := 5.0
	var x := 0.0
	if u < 1.1:
		up = 9.0 * absf(sin(u / 1.1 * PI * 5.0))
		x = 5.0 * sin(u * 7.0)
	elif u > 1.45 and u < 2.1:
		up = 5.0 + 5.0 * sin((u - 1.45) / 0.65 * TAU * 1.5)
		x = -4.0
	elif u > ID_U[0]:
		var b := Rig.keyed(ID_U, ID_BODY, u)
		up = Rig.keyed(ID_U, ID_HAND, u)
		x = 4.0
		out[Rig.TORSO] += b
		out[Rig.SPINE] += b * 0.7
		out[Rig.HEAD] += b * 0.5
	var stop := p.stop_frac() if p != null else -1.0
	if stop >= 0.0:
		# he has only just stopped: the hand hangs in the air over the keys until he looks down again
		var k := 1.0 - smoothstep(0.66, 0.95, stop)
		up = lerpf(up, 17.0, k)
		out[Rig.ARM_B] += 9.0 * k * smoothstep(0.1, 0.4, stop)
		out[Rig.ELBOW_B] -= 13.0 * k
	_at_keys(out, x, up)


func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	var w := phase * STEP_K
	Rig.run(out, stance, w, run_style)
	var beat := sin(w * 2.0 - 1.1)
	# once in a while his eyes come up over the lid, and the hand waits
	var g := fposmod(phase, 36.0)
	g = smoothstep(17.0, 18.4, g) * (1.0 - smoothstep(22.0, 24.0, g))
	out[Rig.HEAD] = 9.0 + beat * 3.2 - 34.0 * g
	out[Rig.TORSO] -= 5.0 * g
	out[Rig.ARM_B] = 33.0 + beat * 1.6
	out[Rig.ELBOW_B] = 58.0 - beat * 2.2
	var up := 10.0 * absf(sin(phase * 1.7)) if sin(phase * 0.42) > -0.45 else 6.0
	if p != null:
		# setting off, turning: the laptop stays behind him for a moment and swings after him
		var u := maxf(p.start_frac(), p.turn_frac())
		if u >= 0.0:
			var back := (1.0 - u) * (1.0 - u)
			out[Rig.ARM_B] += 15.0 * back
			out[Rig.ELBOW_B] += 20.0 * back - 26.0 * (1.0 - u) * u
			up += 8.0 * back
	_at_keys(out, 4.0 * sin(phase * 0.9), lerpf(up, 13.0, g))


## The front hand over the keys, wherever the laptop is: `x` px along them, `up` px off them (see _on, which
## does the same for the keys of a clip).
static func _at_keys(out: PackedFloat32Array, x: float, up: float) -> void:
	var a := deg_to_rad(out[Rig.ARM_B])
	var b := a + deg_to_rad(out[Rig.ELBOW_B])
	var a1 := deg_to_rad(out[Rig.TORSO] + 0.5 * out[Rig.SPINE])
	var hand := Vector2(cos(a1), sin(a1)) * (-2.0 * out[Rig.TWIST]) + (Vector2(sin(a), cos(a)) + Vector2(sin(b), cos(b))) * (Rig.L_UPPER * (1.0 + out[Rig.STR_AB]))
	var w := deg_to_rad(DESK[2])
	var d := Vector2(sin(w), cos(w))
	var to := hand + d * (2.0 + Look.DEPTH.x * 0.5 + x) + Vector2(d.y, -d.x) * (6.0 + Look.DEPTH.y * 0.5 + up)
	var r := clampf(to.length(), 5.0, 2.0 * Rig.L_UPPER - 0.05)
	var half := acos(r / (2.0 * Rig.L_UPPER))
	var dir := atan2(to.x, to.y)
	out[Rig.ARM_F] = rad_to_deg(dir + half)
	out[Rig.ELBOW_F] = rad_to_deg(half * -2.0)
	_level(out)


## The keys stay level and the lid open, whatever the arms do.
static func _level(out: PackedFloat32Array) -> void:
	out[Rig.WEAPON_B] = DESK[2] - out[Rig.ARM_B] - out[Rig.ELBOW_B]
	out[Rig.WEAPON_F] = LID - out[Rig.ARM_F] - out[Rig.ELBOW_F]


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("커서 쏘기", "커서가 적을 쫓아가 누른다. 세 번째는 두 번 누르고, 거기서 창이 열려 둘레의 적도 친다.",
			[["첫째", B_MULT[0], "b1"], ["둘째", B_MULT[1], "b2"], ["두 번 누르기", "%s + %s" % [pct(B_MULT[2]), pct(B_MULT[3])], "b3"]], [["열린 창, 둘레의 적에게", pct(WIN_MULT)], ["닿는 거리", share(RANGE)]]),
		fact("특성", "바이러스", "맞은 적에게 바이러스가 쌓여 모든 피해를 더 받는다. 그 적이 쓰러지면 옆의 적에게 옮는다.",
			[["하나에 받는 피해", "+" + pct(V_DMG), "t_vuln"], ["쌓이는 수", "%d개까지" % V_MAX, "t_max"], ["옮는 적", "%d명" % V_JUMP], ["옮는 거리", share(V_JUMP_R)], ["남는 시간", sec(V_DUR)]]),
		fact("스킬", skill_label, "바이러스에 걸린 적을 모두 멈춰 세우고 친다. 많이 쌓인 적일수록 아프다. 걸린 적이 없으면 가까운 %s 명." % cnt(SK_FEW),
			[["기본 피해", pct(SK_MULT), "skill"], ["바이러스 하나마다", "+" + pct(SK_PER)], ["멈추는 시간", sec(SK_STOP)], ["쿨타임", sec(skill_cd), "cd"]]),
		fact("각성", awaken_name, "화면이 하나 더 열려 커서가 하나씩 더 나간다. 멈춘 채 쓰러진 적은 터진다.",
			gain_nums(awake_gain, awake_heal) + [["더 나가는 커서", "평타의 " + pct(AW_SIDE)], ["멈추는 시간", sec(AW_STOP)], ["터지는 피해", pct(AW_BURST)], ["터지는 넓이", span(AW_BURST_R)]]),
		fact("강점", "", "화면에 흩어진 적을 한꺼번에 멈춘다. 적이 많을수록 바이러스가 빨리 퍼진다."),
		fact("약점", "", "몸이 약하다. 적이 하나뿐이면 옮길 곳이 없고, 처음 몇 초는 힘이 안 난다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 커서를 쏜다. 세 번째는 두 번 누르기", "특성 · 바이러스: 하나당 피해 +%s, 쓰러지면 옮는다" % pct(V_DMG), "스킬 · 강제 종료: 바이러스에 걸린 적을 모두 멈춘다"]


func awaken_lines() -> Array[String]:
	return ["첫째, 둘째 평타에 커서가 하나씩 더 나간다", "강제 종료가 %s 동안 멈춰 세운다" % sec(AW_STOP), "멈춘 채로 쓰러진 적은 터진다. 피해 %s" % pct(AW_BURST)]


# --- 바이러스 -----------------------------------------------------------------------------------------------------------------

func virus_max() -> int:
	if _legacy_mode:
		return LEG_MAX
	return TR_MAX if has_trait(&"more") else V_MAX


## Every blow of his: the more viruses, the harder. A click counts the ones that were there before it. A repeat
## (mult 0) brings a damage that has this in it already.
func _on_pre_hit(h: Hit, e: Enemy) -> void:
	if h.mult == 0.0:
		return
	if h.tag == &"hacker_quit":
		var bare := h.mult
		h.mult += SK_PER * float(e.take_stack(VIRUS))
		Tally.more(h, Tally.OWN, h.mult / bare)
		return
	var n := _pre_n if e == _pre_e else e.stack_n(VIRUS)
	if n > 0:
		var k := 1.0 + V_DMG * float(n)
		h.mult *= k
		h.flat *= k
		var own := 1.0 + V_DMG * float(mini(n, V_MAX))
		Tally.more(h, Tally.OWN, own)
		Tally.more(h, &"trait:hacker:more", k / own)


func _infect(e: Enemy, n: int) -> void:
	if n > 0 and not e.dead:
		e.add_stack(VIRUS, n, virus_max(), V_DUR)


func _on_kill(_h: Hit, e: Enemy) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	if awakened and _held(e):
		p.world.defer(0.05, _burst.bind(e.position))
	var n := e.stack_n(VIRUS)
	if n > 0:
		_jump(e, n, TR_JUMP if has_trait(&"spread") else V_JUMP)


## Its viruses go on to the nearest ones.
func _jump(e: Enemy, n: int, bodies: int) -> void:
	var world := G.world
	var a: Enemy = null
	var b: Enemy = null
	for i in bodies:
		var best: Enemy = null
		var bd := V_JUMP_R
		for o in world.enemies:
			if o.dead or not o.targetable or o == e or o == a or o == b:
				continue
			var dist := o.position.distance_to(e.position) - o.radius
			if dist < bd:
				bd = dist
				best = o
		if best == null:
			return
		_node().send(e.position, Vector2(0.0, Cursors.CHEST), best, best.position, K_HOP, 0, 0.0, 34.0 * (1.0 if i % 2 == 0 else -1.0), n)
		b = a
		a = best


# --- basics --------------------------------------------------------------------------------------------------------------------

func _node() -> Cursors:
	if _node_ref == null or not is_instance_valid(_node_ref) or _node_ref.is_queued_for_deletion():
		_node_ref = Cursors.new()
		_node_ref.on_hit = _cursor_hit
		_node_ref.draw_fn = _draw_cursor
		_node_ref.marks_fn = _draw_wins
		G.world.add_extra(_node_ref)
	return _node_ref


var _swing: int = 0


## A key goes down and a cursor leaves the screen. `k` = K_B1, K_B2, K_B3A or K_B3B.
func _click(p: Player, k: int) -> void:
	if k != K_B3B:
		_swing = p.begin_swing(B_TAG[k])
	var t := p.aim_target
	if t == null or not is_instance_valid(t) or t.dead or not t.targetable:
		t = p.auto_target()
	_send(p, t, k, B_MULT[k], B_BOW[k], B_FROM[k])
	if awakened and k <= K_B2:
		var o := _other(p, t)
		if o != null:
			_send(p, o, K_SIDE, B_MULT[k] * AW_SIDE, B_BOW[k] * -0.7, B_FROM[k] + Vector2(12.0, -18.0))
	_snd_key(k)
	_fx_key(p, k)


func _send(p: Player, t: Enemy, k: int, m: float, bow: float, from: Vector2) -> void:
	var to := t.position if t != null else p.position + p.aim * 240.0
	_node().send(p.position, p.to_world(from) - p.position, t, to, k, _swing, m, _bend(p, to - p.position, bow), _load_of(k))


## `bow` px over (+) or under (-) the way `v`, for the cursors' node. Never across his own face: to somebody
## high over him it swings out in front, to somebody behind him it goes low.
func _bend(p: Player, v: Vector2, bow: float) -> float:
	var side := signf(v.x) if v.x != 0.0 else float(p.facing)
	if side != float(p.facing):
		bow = -absf(bow)
	elif bow > 0.0 and -v.y > absf(v.x):
		bow = -bow
	return -bow * side


## How many viruses a cursor carries.
func _load_of(k: int) -> int:
	return TR_DOUBLE if (k == K_B3A or k == K_B3B) and has_trait(&"double") else 1


## Awakened: the nearest one in reach that is not `t` (alone, he gets both).
func _other(p: Player, t: Enemy) -> Enemy:
	var e := p.world.nearest_enemy(p.position, p.engage_reach() + 30.0, t)
	return e if e != null else t


func _cursor_hit(i: int, e: Enemy, at: Vector2) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var node := _node_ref
	var k := node.kind[i]
	var d := node.dir[i]
	var n := node.load_n[i]
	if k == K_HOP:
		_infect(e, n)
		if has_trait(&"haste"):
			p.cd_skill.refund(TR_CD)
		_fx_infect(e)
		return
	var swing := node.sid[i]
	var m := node.mult[i]
	var h := Hit.make(&"proc" if k == K_LEG else &"basic", m, &"medium" if k == K_B3B else &"shot").with_tag(B_TAG[k]).with_accent(Pal.HACKER)
	h.swing_id = swing
	h.melee = false
	h.dir = d
	h.origin = p.position
	if k == K_B3B:
		h.knock = B3_KNOCK
	else:
		h.knock = 0.0                      # one click stops nobody
		h.no_flinch = true
	_strike(e, h, n)
	_fx_click(e, d, k)
	if k == K_B3B:
		_open_window(p, e, at, swing, m)
	elif k == K_B1 and has_trait(&"bounce"):
		var o := p.world.nearest_enemy(at, TR_BOUNCE_R, e)
		if o != null:
			node.send(at, Vector2(0.0, Cursors.CHEST), o, o.position, K_BOUNCE, swing, m * TR_BOUNCE, 26.0, 1)


## One blow of a cursor: its virus is in the body before it lands (one that falls to it passes it on), but
## this blow itself is only as hard as the ones before it made it.
func _strike(e: Enemy, h: Hit, n: int) -> void:
	_pre_n = e.stack_n(VIRUS)
	_pre_e = e
	if not _legacy_mode:
		_infect(e, n)
	G.world.hit_one(e, h)
	_pre_e = null


## The second click of a double click opens a window: it strikes the ones round the body that was clicked on.
func _open_window(p: Player, on: Enemy, at: Vector2, swing: int, m: float) -> void:
	var r := WIN_R * p.area()
	_fx_window(at, r)
	var list := p.world.enemies_in_circle(at, r)
	list.erase(on)
	if list.is_empty():
		return
	for e: Enemy in list:
		_infect(e, _load_of(K_B3B))
	var h := Hit.make(&"basic", m / B_MULT[K_B3B] * WIN_MULT, &"light").with_tag(&"hacker_win").with_knock(10.0).with_origin(at).with_accent(Pal.HACKER)
	h.swing_id = swing
	h.melee = false
	p.world.strike_list(list, h)


# --- 강제 종료 ------------------------------------------------------------------------------------------------------------------

func stop_time() -> float:
	if _legacy_mode:
		return LEG_SK_STOP
	return (AW_STOP if awakened else SK_STOP) + (TR_STOP if has_trait(&"stop") else 0.0)


## Whom it will catch: everybody infected in sight, or else the nearest few.
func _quit_list(p: Player) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if not _legacy_mode:
		for e in p.world.enemies:
			if not e.dead and e.targetable and e.stack_n(VIRUS) > 0 and p.world.on_screen(e.position):
				out.append(e)
		if not out.is_empty():
			return out
	var want := LEG_SK_N if _legacy_mode else SK_FEW
	while out.size() < want:
		var best: Enemy = null
		var bd := INF
		for e in p.world.enemies:
			if e.dead or not e.targetable or out.has(e) or not p.world.on_screen(e.position):
				continue
			var dist := e.position.distance_squared_to(p.position)
			if dist < bd:
				bd = dist
				best = e
		if best == null:
			break
		out.append(best)
	return out


## The windows open round them while he lifts the laptop ...
func _quit_open(p: Player) -> void:
	Sfx.play(&"ui_flip", 0.8, 0.8)
	Sfx.play(&"awaken_charge", 0.35, 1.9)
	for e in _quit_list(p):
		_win_open(e)
	_fx_quit_open(p)


## ... and shut with its lid.
func _quit_shut(p: Player) -> void:
	var list: Array[Enemy] = []
	for i in WINS:                         # whoever has a window round him is in, whatever became of his viruses
		if _w_live[i] != 0 and _w_snap[i] == INF:
			var e := instance_from_id(_w_id[i]) as Enemy if is_instance_id_valid(_w_id[i]) else null
			if e != null and not e.dead and e.targetable:
				list.append(e)
	var few := LEG_SK_N if _legacy_mode else SK_FEW
	for e in _quit_list(p):                # (and who has caught one since; without any, no more than the few it is good for)
		if not list.has(e) and (list.size() < few or (not _legacy_mode and e.stack_n(VIRUS) > 0)):
			list.append(e)
	var sec := stop_time()
	for e in list:
		e.stun(sec)
		_win_shut(e, clampf(e.stun_t, sec * 0.3, sec))      # (the big ones are free again sooner: so is the window)
	_snd_shut()
	_fx_quit_shut(p, list.size())
	if not list.is_empty():
		var h := Hit.make(&"sub" if _legacy_mode else &"skill", LEG_SK_MULT if _legacy_mode else SK_MULT, &"medium")
		h.with_tag(&"hacker_sub_quit" if _legacy_mode else &"hacker_quit").with_knock(0.0).with_origin(p.position).with_accent(Pal.HACKER)
		h.melee = false
		h.cast_id = p.cast_id
		p.world.strike_list(list, h)
	if has_trait(&"run"):
		p.stats.add(&"hacker_run", &"move", TR_RUN, "buff", G.t + TR_RUN_T)
		p.set_buff(&"hacker_run", "속", TR_RUN_T)


## Awakened: who falls inside his window bursts.
func _burst(at: Vector2) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var r := AW_BURST_R * p.area()
	_fx_burst(at, r)
	p.world.strike_circle(at, r, Hit.make(&"proc", AW_BURST, &"medium").with_tag(&"hacker_burst").with_origin(at).with_knock(40.0).with_accent(Pal.HACKER))


# --- the windows (records; drawn by _draw_wins) ------------------------------------------------------------------------------------

func _wins_clear() -> void:
	_w_live.fill(0)
	_w_n = 0
	if _node_ref != null and is_instance_valid(_node_ref):
		_node_ref.marks_on = false


func _win_of(e: Enemy) -> int:
	var eid := e.get_instance_id()
	for i in WINS:
		if _w_live[i] != 0 and _w_id[i] == eid:
			return i
	return -1


func _win_open(e: Enemy) -> int:
	var i := _win_of(e)
	if i < 0:
		for q in WINS:
			if _w_live[q] == 0:
				i = q
				break
		if i < 0:
			return -1
		_w_live[i] = 1
		_w_n += 1
	_w_id[i] = e.get_instance_id()
	_w_at[i] = e.position
	var h := e.body_h * e.draw_scale
	_w_half[i] = Vector2(maxf(e.radius * 1.25 + 9.0, h * 0.36), h * 0.5 + 12.0)
	_w_t0[i] = G.t
	_w_snap[i] = INF
	_w_end[i] = G.t + 1.0
	_w_hold[i] = 0
	_node().marks_on = true
	return i


func _win_shut(e: Enemy, sec: float) -> void:
	var i := _win_of(e)
	if i < 0:
		i = _win_open(e)
		if i < 0:
			return
	_w_snap[i] = G.t
	_w_end[i] = G.t + sec
	_w_hold[i] = 1


## Is this body standing still in one of his windows (or was it, when it fell a moment ago)?
func _held(e: Enemy) -> bool:
	var i := _win_of(e)
	return i >= 0 and _w_hold[i] == 1 and G.t <= _w_end[i]


func _tick_wins(_p: Player) -> void:
	if _w_n <= 0:
		return
	for i in WINS:
		if _w_live[i] == 0:
			continue
		var e := instance_from_id(_w_id[i]) as Enemy if is_instance_id_valid(_w_id[i]) else null
		if e != null and not e.dead:
			_w_at[i] = e.position
		elif _w_end[i] > G.t:
			_w_end[i] = G.t                # he is gone: it goes too
			_w_id[i] = 0
		if G.t > _w_end[i] + WIN_OUT:
			_w_live[i] = 0
			_w_n -= 1
	if _w_n <= 0 and _node_ref != null and is_instance_valid(_node_ref):
		_node_ref.marks_on = false


func _on_stage(_stage: int) -> void:
	_wins_clear()


## For a run that is left and taken up again: who stands still in a window, and how long it stays.
func _pack_wins() -> Array:
	var out: Array = []
	for i in WINS:
		if _w_live[i] != 0 and _w_hold[i] == 1 and _w_end[i] > G.t and FightSave.foe_num(_w_id[i]) >= 0:
			out.append([FightSave.foe_num(_w_id[i]), _w_end[i] - FightSave.now])
	return out


func _set_wins(list: Array) -> void:
	for a: Array in list:
		var e := FightSave.foe(int(a[0]))
		var i := _win_open(e) if e != null else -1
		if i >= 0:
			_w_snap[i] = G.t
			_w_end[i] = G.t + float(a[1])
			_w_hold[i] = 1


# --- awakening ------------------------------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	gain(p, awake_gain, awake_heal)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	_look_awake = false
	var evs: Array = []
	for t in CINE_T_TAPS:
		evs.append({"t": t / CINE_DUR, "fn": _cine_tap})
	evs.append({"t": CINE_T_GROW / CINE_DUR, "fn": _cine_grow})
	evs.append({"t": (CINE_T_GROW + 0.14) / CINE_DUR, "fn": _cine_open})
	evs.append({"t": CINE_T_SHUT / CINE_DUR, "fn": _cine_shut})
	evs.append({"t": (CINE_T_SHUT + 0.06) / CINE_DUR, "fn": _cine_title})
	p.start_action({
		"id": &"hacker_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end, "events": evs,
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 0.8)
	_fx_cine_begin(p)


func _cine_tap(p: Player) -> void:
	Sfx.play(&"ui_tap", 0.9, 1.1)
	_fx_cine_tap(p)


## The key that opens the second screen; the microphone comes down.
func _cine_grow(p: Player) -> void:
	_look_awake = true
	_grow_t = G.t
	Sfx.play(&"hit_heavy", 0.8)
	Sfx.play(&"shield_up", 0.8, 1.1)
	G.haptic(2)
	_fx_cine_grow(p)


func _cine_open(p: Player) -> void:
	for e in p.world.enemies:
		if not e.dead and e.targetable and p.world.on_screen(e.position):
			_win_open(e)
	Sfx.play(&"ui_flip", 0.9, 0.8)


func _cine_shut(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	_snd_shut()
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_shut(p)
	var list: Array[Enemy] = []
	for e in p.world.enemies:
		if not e.dead and e.targetable and p.world.on_screen(e.position):
			list.append(e)
			_win_shut(e, 1.0)
	if not list.is_empty():
		var h := Hit.make(&"proc", CINE_MULT, &"skill").with_tag(&"hacker_awaken").with_knock(0.0).with_stun(1.0).with_accent(Pal.HACKER)
		h.melee = false
		h.origin = p.position
		p.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 관리자", Pal.HACKER, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	_look_awake = true
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments ------------------------------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{"id": &"spread", "name": "셋에게 옮기기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "바이러스가 적 %s명에게 옮는다" % str(TR_JUMP), "detail": "원래는 %s명이다. 화면 폭의 절반쯤 안에서 가까운 적들이, 쓰러진 적이 가졌던 수만큼 바이러스를 받는다." % str(V_JUMP)},
		{"id": &"more", "name": "바이러스 일곱", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "바이러스가 %s개까지 쌓인다" % str(TR_MAX), "detail": "원래는 %s개까지다. 하나마다 그 적에게 주는 피해는 %s, 강제 종료의 피해는 공격력의 %s만큼 늘어난다." % [str(V_MAX), pct(V_DMG), pct(SK_PER)]},
		{"id": &"stop", "name": "오래 멈추기", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "강제 종료가 %s 더 멈춰 세운다" % sec(TR_STOP), "detail": "%s가 %s로, 각성 뒤에는 %s가 %s로 늘어난다. 정예도 똑같이 멈춘다." % [sec(SK_STOP), sec(SK_STOP + TR_STOP), sec(AW_STOP), sec(AW_STOP + TR_STOP)]},
		{"id": &"double", "name": "두 배로 심기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "두 번 누르기가 바이러스를 %s개씩 심는다" % str(TR_DOUBLE), "detail": "세 번째 평타의 커서 둘이 각각 %s개씩, 그때 열리는 창도 둘레의 적에게 %s개씩 심는다." % [str(TR_DOUBLE), str(TR_DOUBLE)]},
		{"id": &"weak", "name": "힘 빠진 적", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "바이러스에 걸린 적이 주는 피해가 %s 준다" % pct(TR_WEAK), "detail": "보스도 약해지고, 이미 준비하던 공격도 약해진다."},
		{"id": &"haste", "name": "옮으면 충전", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "바이러스가 옮을 때마다 스킬 쿨타임 -%s" % sec(TR_CD), "detail": "바이러스를 받은 적 한 명마다 센다. 두 명이면 %s, 특성 '셋에게 옮기기'가 있으면 %s까지 준다." % [sec(TR_CD * V_JUMP), sec(TR_CD * TR_JUMP)]},
		{"id": &"bounce", "name": "튕기는 커서", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "첫 번째 커서가 옆 적에게 튕긴다", "detail": "화면 폭의 1/3쯤 안의 가장 가까운 다른 적에게 간다. 피해는 절반이고 바이러스도 1개 심는다."},
		{"id": &"run", "name": "끄고 달리기", "group": "유", "build": "기동", "rarity": Rarity.RARE,
			"desc": "강제 종료 뒤 %s 동안 %s 빨라진다" % [sec(TR_RUN_T), pct(TR_RUN)], "detail": "강제 종료로 창을 닫는 순간부터 센다. 그 뒤 0.2초쯤은 아직 서 있다."},
	]


## 힘 빠진 적: an infected body's own blows are weaker while the virus is in it, the ones it has already
## announced too.
func _tick_weak(p: Player) -> void:
	for e in p.world.enemies:
		if e.dead:
			continue
		var on := e.stack_n(VIRUS) > 0
		if on == e.has_meta(&"hacker_weak"):
			continue
		var k := 1.0 - TR_WEAK if on else 1.0 / (1.0 - TR_WEAK)
		e.dmg *= k
		for t in e.telegraphs:
			t.amount *= k
		if on:
			e.set_meta(&"hacker_weak", true)
		else:
			e.remove_meta(&"hacker_weak")


# --- legacies (taken as a sub job) --------------------------------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"virus", "kind": "trait", "name": "바이러스", "desc": "평타가 바이러스를 심는다. 피해 +%s씩" % pct(LEG_DMG),
			"detail": "내가 주는 모든 피해가 늘어난다. 쓰러지면 화면 폭의 절반쯤 안에서 가장 가까운 적에게 모두 옮는다.",
			"apply": func(p: Player) -> void: _legacy(p, &"virus"),
		},
		{
			"id": &"cursor", "kind": "basic", "name": "커서 쏘기", "desc": "평타 %s번마다 커서가 나간다. %s" % [str(LEG_EVERY), pct(LEG_MULT)],
			"detail": "빗나간 평타도 센다. 화면 폭의 3/4쯤 안에서 가장 가까운 적 1명이 맞는다.",
			"apply": func(p: Player) -> void: _legacy(p, &"cursor"),
		},
		{
			"id": &"quit", "kind": "skill", "name": "강제 종료", "desc": "가까운 다섯을 %s 멈춘다. %s" % [sec(LEG_SK_STOP), pct(LEG_SK_MULT)],
			"detail": "화면에 보이는 적 가운데 가까운 순서로 고른다.",
			"apply": func(p: Player) -> void: _legacy(p, &"quit"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks, the cursors and the
## windows. The sub-job instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"hacker_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"hacker_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_pl = p
	_legacy_mode = true
	var own := StringName("legacy_hacker_%s" % which)
	p.off_owner(own)
	match which:
		&"virus":
			p.on(&"pre_hit", _leg_pre_hit, own)
			p.on(&"kill", _leg_kill, own)
		&"cursor":
			_leg_n = 0
			p.on(&"basic_swing", _leg_swing, own)
			p.keep_vars(own, self, [&"_leg_n"])
		&"quit":
			p.on(&"update", _leg_update, own)
			p.on(&"stage_start", _on_stage, own)
			p.keep(own, _pack_wins, _set_wins)
			p.set_sub_skill("강제 종료", LEG_SK_CD, _leg_cast, &"sub_quit")


func _leg_pre_hit(h: Hit, e: Enemy) -> void:
	var n := e.stack_n(VIRUS)
	if n > 0 and h.mult != 0.0:
		var k := 1.0 + LEG_DMG * float(n)
		h.mult *= k
		h.flat *= k
		Tally.more(h, &"legacy:hacker:virus", k)
	if h.src == &"basic" and not h.echo:
		e.add_stack(VIRUS, 1, LEG_MAX, V_DUR)


func _leg_kill(_h: Hit, e: Enemy) -> void:
	var n := e.stack_n(VIRUS)
	if n > 0:
		_jump(e, n, 1)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_EVERY:
		return
	_leg_n = 0
	G.world.defer(0.1, _leg_shot)


func _leg_shot() -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var e := G.world.nearest_enemy(p.position, LEG_RANGE)
	if e == null:
		return
	var from := Vector2(-6.0 * float(p.facing), -112.0)
	_node().send(p.position, from, e, e.position, K_LEG, 0, LEG_MULT, 40.0 * (-1.0 if e.position.x >= p.position.x else 1.0), 0)
	Sfx.play(&"ui_tap", 0.6, 1.2)


func _leg_update(_dt: float) -> void:
	_tick_wins(_pl)


func _leg_cast(p: Player) -> Dictionary:
	if _quit_list(p).is_empty():
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_act.is_empty() or _leg_base != base:
		_leg_base = base
		_leg_act = {
			"id": &"hacker_sub_quit", "kind": &"sub", "dur": LEG_SK_LEN * F, "aspd": false, "clip": _leg_clip(base), "move": 0.3, "legs": false,
			"aim_range": 700.0, "aim_pose": 0.0, "cancel": 0.72, "plant": true,
			"events": [{"t": 4.0 / LEG_SK_LEN, "fn": _quit_open}, {"t": LEG_SK_T / LEG_SK_LEN, "fn": _quit_shut}],
			"strikes": [LEG_SK_T / LEG_SK_LEN],
		}
	return _leg_act


## The same bite with empty hands: both arms long and wide apart, then clapped together.
static func _leg_clip(base: PackedFloat32Array) -> Array:
	return Rig.clip(base, [
		{"t": 0.0, "p": {"torso": 8, "squash": -0.08, "armF": 60, "elbowF": 60, "legF": 30, "kneeF": 32, "legB": -22, "kneeB": 8}},
		{"t": 9.0 / LEG_SK_LEN, "p": {"torso": -14, "spine": -12, "twist": -4, "squash": 0.08, "rootX": -6, "head": 8, "armF": 158, "elbowF": 14, "legF": 32, "kneeF": 6,
			"legB": -18, "kneeB": 16}, "e": "out_quad"},
		{"t": 17.0 / LEG_SK_LEN, "p": {"torso": -19, "spine": -14, "twist": -5, "squash": 0.05, "rootX": -9, "head": 10, "armF": 166, "elbowF": 16, "legF": 36, "kneeF": 6,
			"legB": -17, "kneeB": 26}},
		{"t": LEG_SK_T / LEG_SK_LEN, "p": {"torso": 36, "spine": 22, "twist": 8, "squash": -0.16, "rootX": 9, "head": -10, "armF": 54, "elbowF": 12, "legF": 56, "kneeF": 64,
			"legB": -40, "kneeB": 2, "strAF": 0.12}, "e": "in_cubic", "smear": 1},
		{"t": 26.0 / LEG_SK_LEN, "hold": true, "p": {"torso": 38}},
		{"t": 34.0 / LEG_SK_LEN, "p": {"torso": 14, "spine": 8, "rootX": 4, "armF": 40, "elbowF": 40, "legF": 38, "kneeF": 38, "legB": -28, "kneeB": 2}, "e": "out_back"},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])


# --- sounds ----------------------------------------------------------------------------------------------------------------------------------

func _snd_key(k: int) -> void:
	match k:
		K_B1:
			Sfx.play(&"ui_tap", 1.0, 0.8)
			Sfx.play(&"thrust", 0.4, 1.5)
		K_B2:
			Sfx.play(&"ui_tap", 0.8, 1.0)
			Sfx.play(&"swing", 0.5, 1.4)
		K_B3A:
			Sfx.play(&"ui_tap", 1.0, 1.0)
		_:
			Sfx.play(&"ui_confirm", 0.6, 1.0)
			Sfx.play(&"hit_hacker", 0.4, 0.8)


func _snd_shut() -> void:
	Sfx.play(&"shield_break", 0.7, 0.8)
	Sfx.play(&"heavy_hacker", 0.9)


# ================================================ LOOK ====================================================================================

const WIN_OUT := 0.12                # seconds a window takes to go
# his drawings (tools/fx/jobs/hacker.py): keys off the board, and windows that are paper and get torn
static var A_PRESS := Brush.art(&"hacker", &"press")
static var A_ARROW := Brush.art(&"hacker", &"arrow")
static var A_BIT := Brush.art(&"hacker", &"bit")
static var A_CLICK := Brush.art(&"hacker", &"click")
static var A_WIN := Brush.art(&"hacker", &"win")
static var A_CORNER := Brush.art(&"hacker", &"corner")
static var A_SHUT := Brush.art(&"hacker", &"shut")
static var A_BURST := Brush.art(&"hacker", &"burst")
static var A_STREAK := Brush.art(&"base", &"streak")


func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## 0..1: how far the second screen and the microphone are out (with a little overshoot when they come).
func _grown() -> float:
	if not _awake():
		return 0.0
	var u := (G.t - _grow_t) / 0.16
	if u >= 1.0 or u < 0.0:
		return 1.0
	return u * (2.1 - 1.1 * u)


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	var o := open_frac(ci)
	if o >= 0.0:
		# from under his arm into his hand
		var t := _open_tuck(o)
		Look.laptop_at(ci, j.hand(false).lerp(j.p[Rig.J_SH] + Vector2(-4.0, 23.0) * j.s, t), j.weapon_dir(false), j.weapon_dir(true), j.s, 1.0 - t if _awake() else 0.0, t)
		return
	Look.laptop(ci, j, _grown() if _is_hero(ci, j) else (1.0 if _awake() else 0.0), _win_tuck(win_frac(ci)))


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	Look.headphones(ci, j, _grown() if _is_hero(ci, j) else (1.0 if _awake() else 0.0))


## On another main job: the headphones hang round his neck.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	Look.neck(ci, j)


# --- cursors, windows ------------------------------------------------------------------------------------------------------------------------

func _draw_cursor(ci: CanvasItem, i: int, at: Vector2) -> void:
	var node := _node_ref
	var k := node.kind[i]
	var d := node.dir[i]
	var u := node.part(i)
	var size := 1.5
	match k:
		K_B3A, K_B3B: size = 1.65
		K_SIDE, K_BOUNCE, K_LEG: size = 1.25
		K_HOP: size = 0.95
	# what falls off it stays where it fell, a hard turn further on every drawing, until the pointer is far away
	var step := int(G.t * 14.0)
	for q in 6:
		var v := 0.07 + 0.16 * float(q)
		var far := u - v
		if far < 0.09 or far > 0.44:
			continue
		var lie := Vector2.from_angle(float((q * 5 + i * 3 + step) % 7) * 0.9)
		Brush.put(ci, A_BIT, (q + i) % 4, 0, node.seen_at(i, v) - d * (18.0 * size), lie, size * (6.6 - 9.0 * far), Pal.HACKER)
	if k == K_HOP:
		# viruses on their way: one key, head over heels
		Brush.put(ci, A_BIT, 2 if (step + i) % 2 == 0 else 0, 0, at, Vector2.from_angle(float((step + i) % 8) * 0.8), 13.0, Pal.HACKER)
		return
	if u > 0.1:
		Brush.line(ci, A_STREAK, (step + i) % 3, 0, node.seen_at(i, maxf(u - 0.24, 0.0)) - d * (16.0 * size), at - d * (15.0 * size), 5.0 * size, Pal.HACKER, Brush.FLAT)
	Brush.put(ci, A_ARROW, (step + i) % 3, 0, at, d, 12.4 * size, Pal.HACKER)


## A window held round somebody is nothing but its four corners, torn off: `k` = how far out they stand (1 = tight),
## `turn` = how far they have let go (radians), `step` = which drawing.
static func _corners(ci: CanvasItem, c: Vector2, half: Vector2, k: float, turn: float, r: float, step: int) -> void:
	for q in 4:
		var sx := -1.0 if q % 2 == 0 else 1.0
		var sy := -1.0 if q < 2 else 1.0
		var a := turn * sx * sy * (1.0 + 0.35 * float(q % 3))
		var ax := Vector2(-sx * r, 0.0).rotated(a)
		var ay := Vector2(0.0, -sy * r).rotated(a)
		Brush.stamp(ci, A_CORNER, (step + q * 2) % 3, q, c + Vector2(half.x * sx, half.y * sy) * k, ax, ay, Pal.HACKER)


## Every window he has on somebody: its corners are thrown wide round them while he lifts the laptop, bite tight with
## its lid, and at the end let go and tumble off.
func _draw_wins(ci: CanvasItem) -> void:
	if _w_n <= 0:
		return
	for i in WINS:
		if _w_live[i] == 0:
			continue
		var half := _w_half[i]
		var c := _w_at[i] + Vector2(0.0, -half.y + 9.0)
		var k := 1.0
		var turn := 0.0
		var r := clampf(half.x * 0.86, 20.0, 40.0)
		if _w_snap[i] == INF:
			var n := int((G.t - _w_t0[i]) * 25.0)          # steps, not a glide
			k = 1.62 if n <= 0 else (1.14 if n == 1 else (1.30 if n == 2 else 1.22))
			turn = 0.5 if n <= 0 else (-0.12 if n == 1 else 0.05)
		else:
			var n := int((G.t - _w_snap[i]) * 28.0)
			k = 0.84 if n <= 0 else (1.07 if n == 1 else 1.0)
			turn = 0.16 if n <= 0 else (-0.08 if n == 1 else 0.0)
			if n > 4:
				r *= 0.68                                  # shut: they get small, so that a crowd does not turn into a heap of corners
		var out := (G.t - _w_end[i]) / WIN_OUT
		if out > 0.0:
			var n := mini(int(out * 3.0), 2)
			k = 1.12 + 0.17 * float(n)
			turn = 0.35 + 0.65 * float(n)
			r *= 0.92 - 0.24 * float(n)
		_corners(ci, c, half, k, turn, r, int(G.t * 11.0) + i)


# --- effects (every G.fx call lives here) ------------------------------------------------------------------------------------------------------

## A key went down: the ones beside it jump off the board.
func _fx_key(p: Player, k: int) -> void:
	var at := p.to_world(B_FROM[k] + Vector2(-8.0, 2.0))
	# behind him: he is bent over the board, and nothing may cover his face
	G.fx.play(A_PRESS, at, Vector2(0.62 * float(p.facing), -1.0).normalized(), 27.0 if k != K_B3B else 34.0, 0.14, {"under": true})
	if k == K_B3B:
		G.fx.foot(&"stop", p.position, Vector2(float(p.facing), 0.0))
		G.fx.shake(0.12)


## The click itself: the pointer sits on the spot for a moment, pressed small, and the spot gives way round it.
func _fx_click(e: Enemy, d: Vector2, k: int) -> void:
	var size := 1.65 if k == K_B3B else (1.5 if k <= K_B3A else 1.25)
	G.fx.play(A_CLICK, e.position + Vector2(0.0, Cursors.CHEST), d, 14.0 * size, 0.15)


## The window of a double click: thrown open under them, ripped, gone. Behind the figures: he often stands inside it.
func _fx_window(at: Vector2, r: float) -> void:
	G.fx.play(A_WIN, at + Vector2(0.0, Cursors.CHEST), Vector2.RIGHT, r, 0.24, {"ground": true})


## Viruses have arrived in the next one.
func _fx_infect(e: Enemy) -> void:
	G.fx.play(A_PRESS, e.position + Vector2(0.0, Cursors.CHEST - 6.0), Vector2.UP, 19.0, 0.12)
	Sfx.play(&"mark_pop", 0.3, 1.5)


func _fx_quit_open(p: Player) -> void:
	G.fx.foot(&"start", p.position, Vector2(float(p.facing), 0.0))


## The lid is down: what was on the board is spat out on both sides of it.
func _fx_quit_shut(p: Player, n: int) -> void:
	var fx := G.fx
	var at := p.to_world(Vector2(22.0, -38.0))
	fx.play(A_SHUT, at, Vector2(float(p.facing), 0.0), 56.0, 0.17, {"under": true, "flip": p.facing < 0})
	fx.foot(&"stop", p.position, Vector2(float(p.facing), 0.0))
	fx.shake(0.35 if n > 0 else 0.15)
	fx.kick(Vector2.DOWN, 6.0)
	if n > 0:
		G.world.add_hitstop(0.06)
		G.haptic(2)


func _fx_burst(at: Vector2, r: float) -> void:
	var left := G.rng_fx.randf() < 0.5
	G.fx.play(A_BURST, at + Vector2(0.0, -28.0), Vector2(-1.0 if left else 1.0, 0.0), r * 0.86, 0.2, {"under": true, "flip": left})
	Sfx.play(&"explosion_s", 0.6, 1.4)


## A window of his own closes in on him, in four hard steps.
func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	var c := p.position + Vector2(0.0, -46.0)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var n := mini(int(t * 4.0), 3)
		_corners(ci, c, Vector2(50.0, 58.0), 2.7 - 0.52 * float(n), 0.42 - 0.14 * float(n), 40.0, n), 0.24)


func _fx_cine_tap(p: Player) -> void:
	_fx_key(p, K_B1)


func _fx_cine_grow(p: Player) -> void:
	var at := p.to_world(Vector2(43.0, -50.0))
	G.fx.play(A_BURST, at, Vector2(float(p.facing), 0.0), 62.0, 0.2, {"under": true, "flip": p.facing < 0})
	G.fx.play(A_PRESS, at, Vector2(0.4 * float(p.facing), -1.0).normalized(), 44.0, 0.2, {"under": true})
	G.fx.foot(&"stop", p.position, Vector2(float(p.facing), 0.0))
	G.fx.shake(0.4)


## Every window there was is torn up at once: keys and corners fly over the whole court, tumbling.
const STORM_N := 19

func _fx_cine_shut(p: Player) -> void:
	G.fx.base_zoom = 1.0
	var at := p.to_world(Vector2(22.0, -38.0))
	G.fx.play(A_SHUT, at, Vector2(float(p.facing), 0.0), 150.0, 0.24, {"under": true, "flip": p.facing < 0})
	G.fx.custom(_storm.bind(p.position + Vector2(0.0, -30.0)), 0.4)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)


static func _storm(ci: CanvasItem, t: float, c: Vector2) -> void:
	var n := int(t * 9.0)                              # nine drawings, each a hard step on
	var u := float(n + 1) / 9.0
	u = 1.0 - (1.0 - u) * (1.0 - u)
	for i in STORM_N:
		var h := fposmod(float(i) * 0.7548777, 1.0)
		var h2 := fposmod(float(i) * 0.5698403 + 0.31, 1.0)
		var a := (float(i) + (h2 - 0.5) * 0.9) * TAU / float(STORM_N)
		var q := c + Vector2.from_angle(a) * (30.0 + (250.0 + 350.0 * h) * u) + Vector2(0.0, 60.0 * u * u * h2)
		var lie := Vector2.from_angle(h * TAU + float(n) * (0.7 if i % 2 == 0 else -0.9))
		var r := (12.0 + 16.0 * h2) * (1.0 if n < 6 else 1.0 - 0.22 * float(n - 5))
		if i % 3 == 0:
			Brush.put(ci, A_CORNER, n % 3, i % 4, q, lie, r * 1.9, Pal.HACKER)
		else:
			Brush.put(ci, A_BIT, (i + n / 3) % 4, 0, q, lie, r, Pal.HACKER)
