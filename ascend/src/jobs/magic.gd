extends Job
## 마술사 — a top hat, a fan of cards, and nobody knows what comes next.
##
## Every card that flies has one of four faces, drawn at random; what it does is on it. Spade: goes through
## everybody in line. Club: a small burst round the first body. Diamond: +60 %. Heart: the body stands still
## for a moment. THE FRONT CARD OF HIS FAN IS THE NEXT ONE TO FLY: whoever looks at his hand knows it.
## Basics: a flick from the hip, one from behind his back, and both arms thrown open: three cards at once.
## Skill 모자 마술: he takes the hat off, turns it over and taps it, and one of three things comes out (never
## the same twice in a row): six birds, a huge rabbit, or paper streamers all round him.
## Awakening 대마술사: a hat twice as tall, two different tricks each time, five cards with the third basic.
##
## The drawings are in magic_look.gd, whatever is in the air in magic_cards.gd.
##
## THE DECK: card number n of a run is always the same card (_face_of: the run's seed and n), so a resumed run
## only has to know how many he has dealt.
## THE HAT: where it is follows from what he is doing now and from the clock (_hat_place), never from the end
## of an effect: on his head, in his hand (crown = the front hand's item angle, 180 = up, 0 = upside down),
## or on its way back through the air.

const Look := preload("res://src/jobs/magic_look.gd")
const Cards := preload("res://src/jobs/magic_cards.gd")

# who threw a card (Cards.kind)
const K_B1 := 0
const K_B2 := 1
const K_B3 := 2
const K_LEG := 3                     # the legacy's card (a &"proc")

# ---- numbers (the balance pass tunes these) -----------------------------------------------------------------------
const RANGE := 320.0
const F := 1.0 / 60.0
const B_LEN: Array[float] = [28.0, 30.0, 40.0]             # frames
const B_T: Array[float] = [10.0, 12.0, 15.0]               # the strike key ...
const B_LET := 1.0                                         # ... and the card leaves the stretched hand a frame later
const B_PICK: Array[float] = [1.0, 1.0, 3.0]
const B_CW: Array[float] = [0.70, 0.70, 0.74]
const B_MULT: Array[float] = [1.0, 1.0, 0.6]
const B_TAG: Array[StringName] = [&"magic_b1", &"magic_b2", &"magic_b3", &"magic_leg"]
const B3_N := 3
# ---- trait: 카드 뽑기 -----------------------------------------------------------------------------------------------
const CLUB_MULT := 0.45
const CLUB_R := 84.0
const DIA_UP := 0.6
const HEART_T := 0.4
# ---- skill: 모자 마술 -----------------------------------------------------------------------------------------------
const SK_CD := 9.0
const SK_LEN := 62.0                 # frames
const SK_GRAB := 8.0
const SK_TAP := 27.0
const SK_TOSS := 46.0
const SK2_LEN := 76.0                # awakened: two taps
const SK2_TAP := 40.0
const SK2_TOSS := 60.0
const T_BIRDS := 0
const T_RABBIT := 1
const T_PAPER := 2
const BIRD_N := 6
const BIRD_MULT := 0.95
const RAB_MULT := 3.4
const RAB_R := 130.0
const RAB_STUN := 0.6
const PAPER_MULT := 2.6
const PAPER_R := 215.0
const PAPER_KNOCK := 90.0
# ---- awakened --------------------------------------------------------------------------------------------------------
const AW_N := 5
const CINE_MULT := 3.0
# ---- job-only augments ------------------------------------------------------------------------------------------------
const TR_LINE := 0.2
const TR_CLUB := 1.5
const TR_HEART := 0.6
const TR_HEART_R := 130.0
const TR_BIRDS := 2
const TR_JUMP := 0.6
const TR_PAPER := 1.2
const TR_HIDE := 0.5
const TR_HIDE_T := 2.0
const TR_SEVEN := 7
# ---- handed down to another job ----------------------------------------------------------------------------------------
const LEG_FACE_N := 5
const LEG_EVERY := 3
const LEG_MULT := 0.55
const LEG_RANGE := 460.0
const LEG_SK_CD := 12.0
const LEG_SK_MULT := 2.6
const LEG_SK_LEN := 46.0
const LEG_SK_T := 18.0

# ---- the clips --------------------------------------------------------------------------------------------------------------
## The fan is held up in front of his chest, the other hand rests on his hip.
const FAN: Array[float] = [42.0, 60.0, 152.0]
const HIP: Array[float] = [-68.0, 108.0, 60.0]

static var STANCE_M: PackedFloat32Array = Rig.pose(Keys.arms(HIP, FAN, {
	"torso": 1, "spine": 2, "head": 1, "legF": 14, "kneeF": 5, "legB": -13, "kneeB": 6, "twist": 1.0,
}))
static var RUN_M: Dictionary = Rig.run_style({"lean": 13.0, "arm_swing": 34.0, "elbow": 66.0, "knee": 64.0, "bob": 3.4, "sink": 2.0,
	"cycle_px": TAU / Player.RUN_PHASE_PER_PX})

## 1. A flick from the hip: the card is out of the fan at once, the arm drops far behind him, and the whole
## body lets it go.
static var C_FLICK: Array = Rig.clip(STANCE_M, [
	Keys.k(0.0, [64, 46, 150], [44, 58, 150], {"torso": 9, "spine": 7, "twist": 4, "squash": -0.04, "rootX": 0, "head": -2, "legF": 24, "kneeF": 20, "legB": -18, "kneeB": 8}),
	Keys.k(5.0 / 28.0, [-62, 40, -70], [58, 38, 144], {"torso": -13, "spine": -9, "twist": -7, "hips": 2, "squash": -0.05, "rootX": -7, "head": 10, "legF": 35, "kneeF": 6, "legB": -11, "kneeB": 24}, "out_quad"),
	Keys.k(8.0 / 28.0, [-72, 38, -84], [62, 36, 143], {"torso": -17, "spine": -11, "twist": -8, "hips": 3, "squash": -0.07, "rootX": -9, "head": 13, "legF": 38, "kneeF": 6, "legB": -11, "kneeB": 30}),
	Keys.k(10.0 / 28.0, [98, -4, 92], [-6, 66, 108], {"torso": 25, "spine": 13, "twist": 8, "hips": -3, "squash": -0.05, "rootX": 9, "head": -9, "legF": 47, "kneeF": 36, "legB": -37, "kneeB": 0, "strAF": 0.24}, "in_quad"),
	Keys.k(12.0 / 28.0, [104, -8, 104], [-10, 66, 106], {"torso": 26, "spine": 14, "twist": 8, "hips": -3, "squash": -0.06, "rootX": 9, "head": -9, "legF": 47, "kneeF": 36, "legB": -37, "kneeB": 0, "strAF": 0.20}, "linear"),
	Keys.k(17.0 / 28.0, [94, 10, 128], [2, 66, 120], {"torso": 12, "spine": 6, "twist": 5, "squash": 0.02, "rootX": 5, "head": -2, "legF": 36, "kneeF": 26, "legB": -29, "kneeB": 2}, "out_back"),
	Keys.k(22.0 / 28.0, [10, 60, 80], [32, 64, 148], {"torso": 5, "spine": 4, "twist": 2, "rootX": 2, "head": 0, "legF": 24, "kneeF": 14, "legB": -20, "kneeB": 5}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.05}})

## 2. From behind his back: the card goes high up in front, the arm swings down and round behind him while he
## bows, and it leaves over his shoulder.
static var C_BEHIND: Array = Rig.clip(STANCE_M, [
	Keys.k(0.0, [80, 40, 154], [42, 60, 152], {"torso": 2, "spine": 2, "twist": 3, "squash": 0.0, "rootX": -1, "head": 2, "legF": 20, "kneeF": 10, "legB": -16, "kneeB": 8}),
	Keys.k(6.0 / 30.0, [128, 8, 168], [30, 60, 140], {"torso": -15, "spine": -12, "twist": 5, "hips": 2, "squash": 0.07, "rootX": -6, "rootY": -2, "head": 8, "legF": 26, "kneeF": 2, "legB": -16, "kneeB": 14, "strAF": 0.08}, "out_quad"),
	Keys.k(9.0 / 30.0, [134, 8, 174], [28, 60, 138], {"torso": -18, "spine": -13, "twist": 6, "hips": 2, "squash": 0.06, "rootX": -8, "rootY": -2, "head": 10, "legF": 28, "kneeF": 2, "legB": -16, "kneeB": 20, "strAF": 0.10}),
	Keys.k(12.0 / 30.0, [-112, -6, -134], [66, 30, 122], {"torso": 42, "spine": 20, "twist": -7, "hips": -3, "squash": -0.12, "rootX": 7, "head": -26, "legF": 56, "kneeF": 58, "legB": -34, "kneeB": 2, "strAF": 0.24}, "in_quad"),
	Keys.k(15.0 / 30.0, [-120, -8, -150], [68, 28, 120], {"torso": 45, "spine": 21, "twist": -7, "hips": -3, "squash": -0.13, "rootX": 7, "head": -28, "legF": 57, "kneeF": 60, "legB": -34, "kneeB": 2, "strAF": 0.16}, "linear"),
	Keys.k(20.0 / 30.0, [-86, 20, -60], [54, 46, 140], {"torso": 20, "spine": 9, "twist": -4, "squash": 0.0, "rootX": 4, "head": -8, "legF": 40, "kneeF": 36, "legB": -28, "kneeB": 2}, "out_back"),
	Keys.k(25.0 / 30.0, [-60, 64, 20], [44, 58, 150], {"torso": 6, "spine": 4, "twist": -1, "rootX": 2, "head": 0, "legF": 24, "kneeF": 16, "legB": -19, "kneeB": 5}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.04}})

## 3. Arms crossed, low and small, and then as wide open as he is: three cards.
static var C_OPEN: Array = Rig.clip(STANCE_M, [
	Keys.k(0.0, [64, 50, 150], [44, 62, 152], {"torso": 8, "spine": 8, "twist": 2, "squash": -0.05, "rootX": -1, "head": 0, "legF": 28, "kneeF": 28, "legB": -20, "kneeB": 10}),
	Keys.k(7.0 / 40.0, [-24, 98, -66], [22, 74, 84], {"torso": 17, "spine": 21, "twist": 0, "hips": -2, "squash": -0.15, "rootX": -4, "head": 2, "legF": 50, "kneeF": 66, "legB": -24, "kneeB": 22}, "out_quad"),
	Keys.k(12.0 / 40.0, [-34, 104, -80], [16, 78, 76], {"torso": 20, "spine": 25, "twist": 0, "hips": -3, "squash": -0.19, "rootX": -5, "head": 2, "legF": 54, "kneeF": 76, "legB": -26, "kneeB": 28}),
	Keys.k(15.0 / 40.0, [106, -6, 96], [-88, -6, -100], {"torso": -14, "spine": -17, "twist": 7, "hips": 3, "squash": 0.10, "rootX": 7, "rootY": -4, "head": 4, "legF": 36, "kneeF": 2, "legB": -34, "kneeB": 0, "strAF": 0.24, "strAB": 0.18}, "in_quad"),
	Keys.k(19.0 / 40.0, [112, -8, 108], [-84, -6, -96], {"torso": -17, "spine": -19, "twist": 7, "hips": 3, "squash": 0.10, "rootX": 7, "rootY": -4, "head": 6, "legF": 36, "kneeF": 2, "legB": -34, "kneeB": 0, "strAF": 0.18, "strAB": 0.12}, "linear"),
	Keys.k(26.0 / 40.0, [88, 22, 128], [-92, 40, -60], {"torso": -4, "spine": -6, "twist": 4, "squash": -0.04, "rootX": 5, "head": 2, "legF": 34, "kneeF": 20, "legB": -28, "kneeB": 4}, "out_back"),
	Keys.k(30.0 / 40.0, [50, 44, 110], [-34, 118, 66], {"torso": 1, "spine": 0, "twist": 3, "squash": -0.03, "rootX": 3, "head": 1, "legF": 28, "kneeF": 17, "legB": -24, "kneeB": 5}, "spline"),
	Keys.k(34.0 / 40.0, [-12, 78, 76], [32, 68, 140], {"torso": 3, "spine": 3, "twist": 2, "squash": -0.01, "rootX": 1, "head": 1, "legF": 20, "kneeF": 11, "legB": -18, "kneeB": 6}, "spline"),
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.04}})

## 모자 마술: a hand on the brim, the hat comes off and down in front of him, bottom up; the fan goes high and
## knocks on it; what comes out throws him back. Then it is tossed up, turns over and lands on his head.
static func _hat_clip(taps: Array[float], toss: float, n: float) -> Array:
	var keys: Array = [
		Keys.k(0.0, [96, 62, 176], [40, 62, 152], {"torso": 8, "spine": 8, "twist": 2, "squash": -0.08, "rootX": -1, "head": 6, "legF": 30, "kneeF": 32, "legB": -20, "kneeB": 10}),
		Keys.k(SK_GRAB / n, [128, 36, 182], [34, 70, 150], {"torso": 2, "spine": 4, "twist": 3, "squash": -0.03, "rootX": 0, "head": 5, "legF": 22, "kneeF": 16, "legB": -17, "kneeB": 8}, "out_quad"),
		Keys.k(13.0 / n, [150, 10, 186], [24, 76, 148], {"torso": -9, "spine": -8, "twist": 4, "squash": 0.09, "rootX": -3, "rootY": -3, "head": 2, "legF": 18, "kneeF": 0, "legB": -18, "kneeB": 4, "strAF": 0.12}, "out_back"),
		Keys.k(19.0 / n, [52, 34, 4], [80, 50, 164], {"torso": 12, "spine": 9, "twist": 3, "squash": -0.09, "rootX": 1, "head": 5, "legF": 36, "kneeF": 36, "legB": -24, "kneeB": 6}, "in_out_quad"),
	]
	for i in taps.size():
		var t := taps[i]
		var a := 4.0 * float(i)
		if i > 0:                    # from the open arm back up over the hat
			keys.append(Keys.k((t - 7.0) / n, [50, 34, 4], [96, 44, 176], {"torso": 4, "spine": 4, "twist": 0, "squash": -0.06, "rootX": 1, "head": 5, "legF": 34, "kneeF": 32, "legB": -24, "kneeB": 6}, "in_out_quad"))
		keys.append(Keys.k((t - 2.0) / n, [56, 30, 6], [138, 26, 186], {"torso": -8, "spine": -6, "twist": -5, "squash": 0.03, "rootX": -3, "head": 8, "legF": 34, "kneeF": 14, "legB": -18, "kneeB": 14}, "out_quad"))
		keys.append(Keys.k(t / n, [36, 36, -2], [62, 12, 92], {"torso": 22, "spine": 14, "twist": -3, "hips": -2, "squash": -0.12, "rootX": 4, "head": 2, "legF": 46, "kneeF": 48, "legB": -30, "kneeB": 4}, "in_quad"))
		keys.append(Keys.k((t + 2.0) / n, [30, 40, -6], [58, 14, 94], {"torso": 22, "spine": 14, "twist": -3, "hips": -2, "squash": -0.14, "rootX": 3, "head": 0, "legF": 47, "kneeF": 52, "legB": -30, "kneeB": 6}))
		keys.append(Keys.k((t + 6.0) / n, [58, 26, 6], [-116 - a, -6, -136 - a], {"torso": -17 - a * 0.5, "spine": -15, "twist": 6, "hips": 2, "squash": 0.09, "rootX": -7, "head": 0, "legF": 34, "kneeF": 2, "legB": -22, "kneeB": 12}, "out_back"))
	keys.append_array([
		Keys.k((toss - 6.0) / n, [56, 28, 4], [-112, -4, -130], {"torso": -14, "spine": -13, "twist": 5, "squash": 0.05, "rootX": -6, "head": 1, "legF": 33, "kneeF": 4, "legB": -21, "kneeB": 12}),
		Keys.k((toss - 2.0) / n, [28, 42, -10], [-60, 20, -60], {"torso": 12, "spine": 10, "twist": 2, "squash": -0.12, "rootX": 1, "head": 6, "legF": 40, "kneeF": 46, "legB": -26, "kneeB": 10}, "in_out_quad"),
		Keys.k((toss + 1.0) / n, [142, 4, 160], [-10, 60, 80], {"torso": -8, "spine": -8, "twist": 4, "squash": 0.10, "rootX": -1, "rootY": -3, "head": -2, "legF": 18, "kneeF": 0, "legB": -18, "kneeB": 2, "strAF": 0.10}, "in_quad"),
		Keys.k((toss + 8.0) / n, [120, 20, 160], [24, 70, 140], {"torso": -5, "spine": -5, "twist": 3, "squash": 0.03, "rootX": -1, "head": 0, "legF": 18, "kneeF": 4, "legB": -17, "kneeB": 6}, "out_quad"),
		Keys.k((toss + 12.0) / n, [40, 70, 120], [40, 62, 152], {"torso": 5, "spine": 5, "twist": 2, "squash": -0.09, "rootX": 0, "head": 5, "legF": 26, "kneeF": 26, "legB": -19, "kneeB": 10}, "in_quad"),
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])
	return Rig.clip(STANCE_M, keys, {"lag": {"head": 0.02}})


static var C_HAT: Array = _hat_clip([SK_TAP] as Array[float], SK_TOSS, SK_LEN)
static var C_HAT2: Array = _hat_clip([SK_TAP, SK2_TAP] as Array[float], SK2_TOSS, SK2_LEN)

# ---- the awakening (seconds) ------------------------------------------------------------------------------------------------
const CINE_DUR := 1.95
const CINE_GRAB := 0.13
const CINE_DIG := 0.44
const CINE_TUGS: Array[float] = [0.60, 0.76]
const CINE_POP := 0.94
const CINE_SLAM := 1.20
const CINE_OPEN := 1.42
static var C_CINE: Array = _cine_clip()


## The hat comes off, the arm goes into it up to the shoulder, two hard pulls, and out comes one that never
## fitted in; down on his head with both feet, and the arms fly open.
static func _cine_clip() -> Array:
	var n := CINE_DUR
	var low := {"torso": 30, "spine": 22, "twist": 2, "squash": -0.12, "rootX": 2, "head": 8, "legF": 48, "kneeF": 58, "legB": -32, "kneeB": 10}
	var pull := {"torso": -4, "spine": -8, "twist": 4, "hips": 2, "squash": 0.02, "rootX": -9, "head": 12, "legF": 40, "kneeF": 14, "legB": -20, "kneeB": 34}
	var keys: Array = [
		Keys.k(0.0, [96, 62, 176], [40, 62, 152], {"torso": 8, "spine": 8, "squash": -0.08, "head": 6, "legF": 30, "kneeF": 32, "legB": -20, "kneeB": 10}),
		Keys.k(CINE_GRAB / n, [128, 36, 182], [20, 60, 150], {"torso": 2, "spine": 4, "twist": 3, "squash": -0.03, "head": 5, "legF": 22, "kneeF": 16, "legB": -17, "kneeB": 8}, "out_quad"),
		Keys.k(0.22 / n, [150, 10, 186], [-20, 30, 0], {"torso": -9, "spine": -8, "twist": 4, "squash": 0.09, "rootX": -3, "rootY": -3, "head": 2, "legF": 18, "kneeF": 0, "legB": -18, "kneeB": 4, "strAF": 0.12}, "out_back"),
		Keys.k(0.33 / n, [46, 30, 0], [120, 20, 140], {"torso": 0, "spine": 0, "twist": -2, "squash": 0.0, "rootX": 0, "head": 6, "legF": 30, "kneeF": 20, "legB": -22, "kneeB": 6}, "in_out_quad"),
		Keys.k(CINE_DIG / n, [26, 34, 0], [44, 16, 60], low, "in_cubic"),
		Keys.k(0.52 / n, [24, 36, 0], [42, 18, 60], low),
	]
	for i in CINE_TUGS.size():
		var t := CINE_TUGS[i]
		keys.append(Keys.k(t / n, [40, 30, 0], [58 + 6 * i, 14, 70], pull, "in_cubic"))
		keys.append(Keys.k((t + 0.08) / n, [28, 34, 0], [48, 16, 62], low, "in_out_quad"))
	keys.append_array([
		Keys.k((CINE_POP - 0.02) / n, [30, 34, 0], [48, 18, 64], {"torso": 32, "spine": 24, "twist": 1, "squash": -0.18, "rootX": 1, "head": 6, "legF": 52, "kneeF": 68, "legB": -32, "kneeB": 20}),
		Keys.k((CINE_POP + 0.05) / n, [-50, 20, -30], [158, 6, 180], {"torso": -16, "spine": -16, "twist": -6, "squash": 0.14, "rootX": -4, "rootY": -20, "air": 1.0, "head": 6, "legF": 40, "kneeF": 50, "legB": -20, "kneeB": 40, "strAB": 0.16}, "out_quad"),
		Keys.k((CINE_SLAM - 0.08) / n, [-58, 24, -30], [164, 6, 184], {"torso": -18, "spine": -17, "twist": -6, "squash": 0.10, "rootX": -4, "rootY": -17, "air": 1.0, "head": 8, "legF": 46, "kneeF": 60, "legB": -20, "kneeB": 46, "strAB": 0.18}),
		Keys.k(CINE_SLAM / n, [-30, 40, 0], [118, 62, 184], {"torso": 16, "spine": 14, "twist": -2, "squash": -0.24, "rootX": 1, "head": 8, "legF": 58, "kneeF": 82, "legB": -40, "kneeB": 34}, "in_cubic"),
		Keys.k((CINE_OPEN - 0.05) / n, [20, 110, 190], [40, 108, 120], {"torso": 24, "spine": 24, "squash": -0.18, "rootX": -2, "head": 4, "legF": 52, "kneeF": 72, "legB": -34, "kneeB": 26}, "in_out_quad"),
		Keys.k(CINE_OPEN / n, [118, -6, 112], [-82, -6, -96], {"torso": -15, "spine": -18, "twist": 6, "hips": 3, "squash": 0.11, "rootX": 3, "rootY": -4, "head": 2, "legF": 36, "kneeF": 0, "legB": -36, "kneeB": 0, "strAF": 0.22, "strAB": 0.18}, "in_cubic"),
		Keys.k((CINE_OPEN + 0.20) / n, [122, -4, 118], [-78, -4, -90], {"torso": -17, "spine": -19, "twist": 6, "hips": 3, "squash": 0.09, "rootX": 3, "rootY": -3, "head": 3, "legF": 36, "kneeF": 0, "legB": -36, "kneeB": 0, "strAF": 0.10, "strAB": 0.08}, "linear"),
		Keys.k((CINE_OPEN + 0.34) / n, [66, 40, 120], [-26, 96, 64], {"torso": -4, "spine": -4, "twist": 3, "squash": -0.02, "rootX": 2, "head": 2, "legF": 28, "kneeF": 12, "legB": -26, "kneeB": 4}, "spline"),
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])
	return Rig.clip(STANCE_M, keys)


# ---- state ----------------------------------------------------------------------------------------------------------------------
## The colour of the reach ring (Player.job_accent) and of everything he sends.
var accent: Color = Pal.MAGIC

var _pl: Player = null
var _node_ref: Cards = null
var _acts: Array[Dictionary] = []
var _act_hat: Dictionary = {}
var _act_hat2: Dictionary = {}
var _look_awake: bool = false

# the deck
const AHEAD := 7
var _dealt: int = 0                  # cards that have flown in this run
var _seed: int = 1
var _q := PackedInt32Array()         # the next AHEAD faces ...
var _q_two := PackedByteArray()      # ... 1 = it is the same face as the one before it
var _four: bool = false              # the next card has all four effects
var _fx_step: int = -1                # the throw whose first card has not been seen yet
var _thrown_t: float = -9.0          # when a card last left his hand
var _club_t: float = -9.0            # the last clover line on the floor ...
var _club_at: Vector2 = Vector2.ZERO # ... and where

# the hat
var _casts: int = 0
var _cast_id: int = 0                # Player.cast_id of the trick (what comes out lands later, he may have cast again)
var _last: int = -1                  # the last trick
var _toss_t: float = -9.0            # it left his hand
var _toss_at: Vector2 = Vector2.ZERO # ... here (figure space), its crown this way
var _toss_a: float = 0.0
var _hover_until: float = -9.0       # 모자 밑에 숨기: it stays in the air above him
var _jolt_t: float = -9.0            # something came out of it
var _sway: float = 0.0
var _sway_v: float = 0.0
var _puff: float = 0.0
var _puff_v: float = 0.0
var _head_was: Vector2 = Vector2.ZERO
# where it is on this frame (_hat_place)
var _h_o: Vector2 = Vector2.ZERO
var _h_up: Vector2 = Vector2.UP

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _legacy_mode: bool = false
var _leg_n: int = 0
var _leg_hits: int = 0
var _leg_swing_id: int = 0
var _leg_drawn: int = 0
var _leg_act: Dictionary = {}
var _leg_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"magic"
	name = "마술사"
	title = "카드와 모자"
	tags = "원거리 / 그때그때 다름"
	tagline = "무슨 카드가 나올지 모른다. 모자 속도 모른다."
	glyph = "마"
	base_stats = {"max_hp": 88.0, "atk": 9.5, "aspd": 1.0, "move": 252.0, "def": 0.0, "crit": 0.05, "crit_dmg": 1.5}
	skill_label = "모자 마술"
	skill_icon = &"magic_hat"
	skill_cd = SK_CD
	combo_len = 3
	aim_range = 340.0
	engage_range = RANGE
	stance = STANCE_M
	run_style = RUN_M
	awaken_name = "대마술사"
	awaken_title = "마술사 각성"
	awaken_tagline = "모자가 훌쩍 높아지고, 마술이 둘씩 나온다."
	_q.resize(AHEAD)
	_q_two.resize(AHEAD)
	_fill()
	_build_actions()


func _build_actions() -> void:
	_acts = []
	var clips: Array = [C_FLICK, C_BEHIND, C_OPEN]
	for i in 3:
		_acts.append({
			"id": B_TAG[i], "kind": &"basic", "dur": B_LEN[i] * F, "aspd": true, "clip": clips[i], "move": 0.85,
			"aim_range": 340.0, "aim_pose": [0.55, 0.15, 0.3][i], "aim_back": [0.2, 0.2, -0.3][i], "strike_t": B_T[i] / B_LEN[i], "cancel": B_CW[i], "blend": 0.034,
			"events": [{"t": (B_T[i] + B_LET) / B_LEN[i], "fn": _throw.bind(i)}],
		})
	_act_hat = {
		"id": &"magic_hat", "kind": &"skill", "dur": SK_LEN * F, "aspd": false, "clip": C_HAT, "move": 0.0,
		"aim_range": 700.0, "aim_pose": 0.0, "cancel": 0.77, "blend": 0.034, "armor": [0.0, 0.6], "plant": true, "on_end": _hat_end,
		"events": [{"t": SK_GRAB / SK_LEN, "fn": _hat_grab}, {"t": SK_TAP / SK_LEN, "fn": _hat_tap}, {"t": SK_TOSS / SK_LEN, "fn": _hat_toss}],
	}
	_act_hat2 = {
		"id": &"magic_hat", "kind": &"skill", "dur": SK2_LEN * F, "aspd": false, "clip": C_HAT2, "move": 0.0,
		"aim_range": 700.0, "aim_pose": 0.0, "cancel": 0.81, "blend": 0.034, "armor": [0.0, 0.7], "plant": true, "on_end": _hat_end,
		"events": [{"t": SK_GRAB / SK2_LEN, "fn": _hat_grab}, {"t": SK_TAP / SK2_LEN, "fn": _hat_tap}, {"t": SK2_TAP / SK2_LEN, "fn": _hat_tap},
			{"t": SK2_TOSS / SK2_LEN, "fn": _hat_toss}],
	}


# --- contract ----------------------------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_pl = p
	_legacy_mode = false
	_dealt = 0
	_four = false
	_casts = 0
	_last = -1
	_seed = G.seed_base
	_fill()
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	p.keep(&"magic_dealt", func() -> float: return float(_dealt), _set_dealt)
	p.keep(&"magic_trick", func() -> float: return float(_casts * 4 + _last + 1), _set_trick)
	p.keep(&"magic_four", func() -> float: return 1.0 if _four else 0.0, func(x: float) -> void: _four = x > 0.5)


func _set_dealt(x: float) -> void:
	_dealt = int(x)
	_fill()


func _set_trick(x: float) -> void:
	_casts = int(x) / 4
	_last = int(x) % 4 - 1


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(p: Player) -> Dictionary:
	if _nobody(p):                         # it is not spent
		Sfx.play(&"ui_deny", 0.7)
		return {}
	return _act_hat2 if awakened else _act_hat


func update(p: Player, dt: float) -> void:
	_tick_hat(p, dt)


func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 0.8)
	out[Rig.WEAPON_B] = FAN[2] - out[Rig.ARM_B] - out[Rig.ELBOW_B] + sin(time * 1.9) * 3.0


func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase, run_style)
	# the fan is carried in front of him and only rides the steps; the other hand pumps
	var s2 := sin(phase * 2.0)
	out[Rig.ARM_B] = 40.0 + s2 * 5.0
	out[Rig.ELBOW_B] = 58.0 - s2 * 6.0
	out[Rig.WEAPON_B] = 146.0 - out[Rig.ARM_B] - out[Rig.ELBOW_B]
	out[Rig.ARM_F] = -14.0 + sin(phase) * 42.0
	out[Rig.ELBOW_F] = 60.0 + sin(phase + 0.6) * 18.0


func card_lines() -> Array[String]:
	return ["평타: 카드를 던진다. 세 번째는 세 장", "특성 카드 뽑기: 카드 무늬마다 효과가 다르다", "스킬 모자 마술: 비둘기, 토끼, 폭죽 중 하나"]


func awaken_lines() -> Array[String]:
	return ["모자가 훌쩍 높아진다", "모자에서 서로 다른 마술이 둘 나온다", "세 번째 평타가 카드 다섯 장을 던진다"]


# --- the deck ------------------------------------------------------------------------------------------------------------------------

## A number out of the run's seed and `n`: the same run always gives the same one.
static func _mix(s: int, n: int) -> int:
	var x := (s * 73856093 + n * 19349663 + 83492791) & 0x7fffffff
	x = ((x ^ (x >> 15)) * 1540483477) & 0x7fffffff
	x = ((x ^ (x >> 13)) * 1103515245) & 0x7fffffff
	return (x ^ (x >> 16)) & 0x7fffffff


static func _face_of(s: int, n: int) -> int:
	return _mix(s, n) % 4


func _fill() -> void:
	for i in AHEAD:
		var n := _dealt + i
		_q[i] = _face_of(_seed, n)
		_q_two[i] = 1 if n > 0 and _face_of(_seed, n - 1) == _q[i] else 0


## The face of the card `k` places from the top (0 = the next one to fly).
func next_face(k: int = 0) -> int:
	return Look.FOUR if k == 0 and _four else _q[mini(k, AHEAD - 1)]


func _next_two(k: int) -> bool:
	return _q_two[mini(k, AHEAD - 1)] == 1 and not (k == 0 and _four) and has_trait(&"twice")


## The seventh, the fourteenth ... card of the run.
func _next_seven(k: int) -> bool:
	return (_dealt + k + 1) % TR_SEVEN == 0 and has_trait(&"seven")


func cards_of(step: int) -> int:
	if step != K_B3:
		return 1
	return AW_N if awakened else B3_N


# --- basics ---------------------------------------------------------------------------------------------------------------------------

func _node() -> Cards:
	if _node_ref == null or not is_instance_valid(_node_ref) or _node_ref.is_queued_for_deletion():
		_node_ref = Cards.new()
		_node_ref.on_card = _card_hit
		_node_ref.draw_card = _draw_card
		_node_ref.home = _home
		if not _legacy_mode:
			_node_ref.leave = _leave
		_node_ref.on_bird = _bird_hit
		_node_ref.on_leap = _fx_shadow
		_node_ref.on_land = _rabbit_land
		G.world.add_extra(_node_ref)
	return _node_ref


func _home() -> Vector2:
	return _pl.position if _pl != null and is_instance_valid(_pl) else Vector2.ZERO


## The hand opens: one card, or three (awakened: five) in a narrow fan. The outer ones look for somebody of
## their own near the line; alone, they swing out and meet on the same body.
func _throw(p: Player, step: int) -> void:
	var swing := p.begin_swing(B_TAG[step])
	var t := p.aim_target
	if t == null or not is_instance_valid(t) or t.dead or not t.targetable:
		t = p.auto_target()
	var n := cards_of(step)
	var side := -1.0 if p.aim.x >= 0.0 else 1.0          # + bend = up on the screen
	for i in n:
		var k := (i + n / 2) % n - n / 2                  # 0, then +-1, +-2: the middle one first
		var bend := 0.0
		var to := t
		if step == K_B2:
			bend = 66.0 * side
		elif k != 0:
			to = _beside(p, t, k)
			bend = 30.0 * float(k)
		_deal(p, step, swing, to, k, bend)
	_thrown_t = G.t
	_snd_throw(step)
	_fx_step = step


## Where a card is seen on its first frame (from the hero's feet): at the tip of his hand, as it is drawn now.
func _leave(_i: int) -> Vector2:
	var p := _pl
	if p == null or not is_instance_valid(p):
		return Cards.CHEST
	var at := p.to_world(p.j.hand(true) + p.j.weapon_dir(true) * 12.0)
	if _fx_step >= 0:
		_fx_throw(p, _fx_step, at)
		_fx_step = -1
	return at - p.position


## Whom an outer card goes for: somebody within reach near the line he throws along, on its side of it.
func _beside(p: Player, t: Enemy, k: int) -> Enemy:
	var best := t
	var want := float(k) * 0.24
	var bd := 0.34
	var reach := p.engage_reach() + 60.0
	for e in p.world.enemies:
		if e.dead or not e.targetable or e == t:
			continue
		var v := e.position - p.position
		if v.length() - e.radius > reach:
			continue
		var off := absf(p.aim.angle_to(v) - want)
		if off < bd:
			bd = off
			best = e
	return best


func _deal(p: Player, step: int, swing: int, t: Enemy, k: int, bend: float) -> void:
	var f := next_face()
	var two := _next_two(0)
	var again := _next_seven(0)
	_four = false
	_dealt += 1
	_fill()
	var fl := 0
	if f == Look.SPADE or f == Look.FOUR:
		fl = Cards.F_THROUGH
	if two:
		fl |= Cards.F_TWICE
		if f == Look.SPADE:
			fl |= Cards.F_BACK
	var d := p.aim.rotated(float(k) * 0.16)
	var to := t.position if t != null else p.position + d * 260.0
	_node().throw_card(p.position, Cards.CHEST, t, to, bend, step, f, swing, B_MULT[step], fl)
	if again:
		G.world.defer(0.1, _again.bind(t.get_instance_id() if t != null else 0, to, bend, step, f, swing, fl))


## 일곱 번째 카드: the same card once more, right behind it.
func _again(tid: int, to: Vector2, bend: float, step: int, f: int, swing: int, fl: int) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var t := instance_from_id(tid) as Enemy if tid != 0 and is_instance_id_valid(tid) else null
	_node().throw_card(p.position, Cards.CHEST, t if t != null and not t.dead else null, to, bend, step, f, swing, B_MULT[step], fl)
	Sfx.play(&"thrust", 0.3, 1.9)


func _card_hit(i: int, e: Enemy, at: Vector2) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var node := _node_ref
	var k := node.kind[i]
	var f := node.face[i]
	var d := node.dir[i]
	var n := node.passed[i]
	var times := 2.0 if (node.flags[i] & Cards.F_TWICE) != 0 else 1.0
	var m := node.mult[i]
	if f == Look.DIAMOND or f == Look.FOUR:
		m *= 1.0 + DIA_UP * times
	if n > 0 and has_trait(&"line"):
		m *= 1.0 + TR_LINE * float(n)
	var strong := f == Look.DIAMOND or f == Look.FOUR
	var h := Hit.make(&"proc" if k == K_LEG else &"basic", m, &"medium" if strong else &"shot").with_tag(B_TAG[k]).with_accent(Pal.MAGIC)
	h.swing_id = node.sid[i]
	h.melee = false
	h.dir = d
	h.origin = at - d * 30.0
	h.knock = 12.0 if strong else 0.0
	h.no_flinch = not strong and f != Look.HEART
	if f == Look.HEART or f == Look.FOUR:
		h.stun = _heart_time(e, times)
	_fx_card_hit(e, d, f, times > 1.0)
	G.world.hit_one(e, h)
	if h.stun > 0.0:
		_hold(e, h.stun)
		if has_trait(&"heart"):
			var o := p.world.nearest_enemy(e.position, TR_HEART_R, e)
			if o != null:
				var sec := _heart_time(o, times)
				o.stun(sec)
				_hold(o, sec)
	if f == Look.CLUB or (f == Look.FOUR and n == 0):
		_club(at.lerp(e.position, 0.5), CLUB_MULT * times)


func _heart_time(e: Enemy, times: float) -> float:
	var sec := (TR_HEART if has_trait(&"heart") else HEART_T) * times
	return sec * 0.4 if e.is_elite and not e.leads() else sec          # (a boss: Enemy.stun() itself)


## Club: a small burst round the spot. A hook's blow (&"proc"): it sets off nothing further.
func _club(at: Vector2, m: float) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var r := CLUB_R * p.area() * (TR_CLUB if has_trait(&"club") else 1.0)
	_fx_club(at, r)
	var h := Hit.make(&"proc", m, &"light").with_tag(&"magic_club").with_origin(at).with_knock(14.0).with_accent(Pal.MAGIC)
	h.melee = false
	p.world.strike_circle(at, r, h)


# --- 모자 마술 -------------------------------------------------------------------------------------------------------------------------

func _nobody(p: Player) -> bool:
	for e in p.world.enemies:
		if not e.dead and e.targetable and p.world.on_screen(e.position):
			return false
	return true


func _hat_grab(p: Player) -> void:
	Sfx.play(&"ui_flip", 0.7, 0.8)
	_fx_grab(p)


## One of the two that did not come out last time. The streamers stay in the hat while nobody is near enough
## for them: a trick is never wasted.
func _pick_trick(p: Player) -> int:
	var a := -1
	var b := -1
	var close := p.world.nearest_enemy(p.position, _paper_r(p)) != null
	for t in 3:
		if t == _last or (t == T_PAPER and not close):
			continue
		if a < 0:
			a = t
		else:
			b = t
	var out := a if b < 0 or _mix(_seed + 7, _casts) % 2 == 0 else b
	_casts += 1
	_last = out
	return out


func _hat_tap(p: Player) -> void:
	_jolt_t = G.t
	_cast_id = p.cast_id
	var mouth := _mouth(p)
	_snd_tap()
	_fx_tap(p, mouth)
	match _pick_trick(p):
		T_BIRDS: _birds(p, mouth)
		T_RABBIT: _rabbit(mouth, RAB_MULT, 2 if has_trait(&"more") else 1)
		_: _paper(p, mouth)
	if has_trait(&"four"):
		_four = true


## The mouth of the hat in his hand (world).
func _mouth(p: Player) -> Vector2:
	return p.to_world(p.j.hand(true) + Vector2(14.0, -4.0))


## Six small birds, one after the other: the nearest first, then round again.
func _birds(p: Player, from: Vector2) -> void:
	var list: Array[Enemy] = []
	for e in p.world.enemies:
		if not e.dead and e.targetable and p.world.on_screen(e.position):
			list.append(e)
	if list.is_empty():
		return
	list.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.position.distance_squared_to(p.position) < y.position.distance_squared_to(p.position))
	var n := BIRD_N + (TR_BIRDS if has_trait(&"more") else 0)
	for i in n:
		var k := (float(i) / float(n - 1) - 0.5) * 2.0
		if i % 2 == 1:
			k = -k
		_node().send_bird(from, Vector2(k * 150.0, -210.0 + absf(k) * 50.0), list[i % list.size()], BIRD_MULT, 0.045 * float(i))
	Sfx.play(&"ui_flip", 0.8, 1.5)
	Sfx.play(&"swing", 0.7, 1.7)


func _bird_hit(e: Enemy, m: float, _at: Vector2, d: Vector2) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var h := Hit.make(&"skill", m, &"shot").with_tag(&"magic_bird").with_knock(8.0).with_dir(d).with_accent(Pal.MAGIC)
	h.melee = false
	h.origin = p.position
	h.cast_id = _cast_id
	_fx_bird(e, d)
	G.world.hit_one(e, h)


func _rabbit(from: Vector2, m: float, jumps: int) -> void:
	_node().send_rabbit(from, _thick, m, jumps)
	Sfx.play(&"enemy_leap", 0.7, 1.5)


## Where most of them stand within the rabbit's reach (an elite counts 2, a boss 4); a tie goes to the nearest.
func _thick(near: Vector2) -> Vector2:
	var p := _pl
	if p == null or not is_instance_valid(p):
		return near
	var r := RAB_R * p.area()
	var best := near
	var bs := -INF
	for e in p.world.enemies:
		if e.dead or not e.targetable or not p.world.on_screen(e.position):
			continue
		var sc := -e.position.distance_to(p.position) * 0.0006
		for o in p.world.enemies:
			if not o.dead and o.targetable and o.position.distance_to(e.position) - o.radius <= r:
				sc += 4.0 if o.leads() else (2.0 if o.is_elite else 1.0)
		if sc > bs:
			bs = sc
			best = e.position
	return Mx.clamp_to_rect(best, Cfg.ARENA, 20.0)


## It is down. Its second landing (가득 찬 모자) is lighter.
func _rabbit_land(at: Vector2, m: float) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var r := RAB_R * p.area()
	_node_ref.next_mult(m * TR_JUMP)
	_fx_land(at, r)
	var list := p.world.enemies_in_circle(at, r)
	if list.is_empty():
		return
	var h := Hit.make(&"sub" if _legacy_mode else &"skill", m, &"heavy").with_tag(&"magic_sub_rabbit" if _legacy_mode else &"magic_rabbit")
	h.with_origin(at).with_knock(46.0).with_accent(Pal.MAGIC)
	h.melee = false
	h.cast_id = _cast_id
	p.world.strike_list(list, h)
	for e in list:
		if is_instance_valid(e) and not e.dead:
			e.stun(RAB_STUN * (0.4 if e.is_elite and not e.leads() else 1.0))


func _paper_r(p: Player) -> float:
	return PAPER_R * p.area() * (TR_PAPER if has_trait(&"more") else 1.0)


## Paper streamers all round him.
func _paper(p: Player, from: Vector2) -> void:
	var r := _paper_r(p)
	_fx_paper(p.position, from, r)
	Sfx.play(&"explosion_s", 0.8, 1.4)
	Sfx.play(&"ui_confirm", 0.6, 1.2)
	var h := Hit.make(&"skill", PAPER_MULT, &"medium").with_tag(&"magic_paper").with_origin(p.position).with_knock(PAPER_KNOCK, 18.0).with_accent(Pal.MAGIC)
	h.melee = false
	h.cast_id = _cast_id
	p.world.strike_circle(p.position, r, h)


## It leaves his hand, turns over in the air and finds his head.
func _hat_toss(p: Player) -> void:
	_toss(p)
	Sfx.play(&"swing", 0.5, 1.3)


func _toss(p: Player) -> void:
	var a := deg_to_rad(p.j.w_f)
	_toss_a = a
	_toss_at = p.j.hand(true) - _hat_fw(Vector2(sin(a), cos(a))) * GRIP
	_toss_t = G.t
	if has_trait(&"hide"):
		_hover_until = G.t + TR_HIDE_T


## Cut short (a blow, a round's end) while the hat was still in his hand: it flies back all the same.
func _hat_end(p: Player, interrupted: bool) -> void:
	if interrupted and _toss_t < G.t - 0.6:
		_toss(p)


## Is it off his head (in his hand, in the air, hovering over him)?
func hat_is_off() -> bool:
	var p := _pl
	if p == null or not is_instance_valid(p):
		return false
	if p.acting() and p.act.get("id", &"") == &"magic_hat" and p.act_t >= SK_GRAB * F:
		return true
	return G.t < _hover_until


## 모자 밑에 숨기.
func _on_pre_hurt(h: Hit) -> void:
	if has_trait(&"hide") and hat_is_off():
		h.amount *= 1.0 - TR_HIDE


func _on_stage(_stage: int) -> void:
	_hover_until = -9.0
	_toss_t = -9.0


# --- awakening ---------------------------------------------------------------------------------------------------------------------------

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
	p.heal(p.max_hp * 0.35, false)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	_look_awake = false
	var evs: Array = [{"t": CINE_GRAB / CINE_DUR, "fn": _hat_grab}, {"t": CINE_DIG / CINE_DUR, "fn": _cine_dig}]
	for t in CINE_TUGS:
		evs.append({"t": t / CINE_DUR, "fn": _cine_tug})
	evs.append({"t": CINE_POP / CINE_DUR, "fn": _cine_pop})
	evs.append({"t": CINE_SLAM / CINE_DUR, "fn": _cine_slam})
	evs.append({"t": CINE_OPEN / CINE_DUR, "fn": _cine_open})
	evs.append({"t": (CINE_OPEN + 0.06) / CINE_DUR, "fn": _cine_title})
	p.start_action({
		"id": &"magic_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end, "events": evs,
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	_hover_until = -9.0
	_toss_t = -9.0
	Sfx.play(&"awaken_charge", 0.8)
	_fx_cine_begin(p)


func _cine_dig(p: Player) -> void:
	_jolt_t = G.t
	Sfx.play(&"thrust", 0.7, 0.8)
	_fx_tap(p, _mouth(p))


func _cine_tug(p: Player) -> void:
	_jolt_t = G.t
	Sfx.play(&"swing_heavy", 0.6, 1.2)
	G.haptic(1)
	_fx_tug(p)


## Out it comes: far too big for where it was.
func _cine_pop(p: Player) -> void:
	_look_awake = true
	Sfx.play(&"mark_pop", 1.0, 0.7)
	Sfx.play(&"shield_up", 0.8, 1.1)
	G.haptic(2)
	_fx_cine_pop(p)


func _cine_slam(p: Player) -> void:
	_puff_v = -7.0
	Sfx.play(&"hit_heavy", 1.0, 0.9)
	G.haptic(2)
	_fx_cine_slam(p)


func _cine_open(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	Sfx.play(&"explosion_s", 0.7, 1.4)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_thrown_t = G.t
	_fx_cine_open(p)
	var list: Array[Enemy] = []
	for e in p.world.enemies:
		if not e.dead and e.targetable and p.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", CINE_MULT, &"skill").with_tag(&"magic_awaken").with_knock(60.0).with_stun(1.0).with_accent(Pal.MAGIC)
		h.melee = false
		h.origin = p.position
		p.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 대마술사", Pal.MAGIC, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	_look_awake = true
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments ----------------------------------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{"id": &"twice", "name": "똑같은 카드", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "같은 무늬가 이어지면 효과가 두 배", "detail": "앞 카드와 같은 무늬가 나오면 그 효과가 두 배. 스페이드는 되돌아오며 또 맞힌다."},
		{"id": &"line", "name": "줄줄이 스페이드", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "스페이드가 뚫을 때마다 20% 세진다", "detail": "스페이드가 적을 하나 뚫을 때마다 다음 적에게 주는 피해가 20%씩 늘어난다."},
		{"id": &"club", "name": "커다란 클로버", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "클로버가 절반 더 넓게 터진다", "detail": "클로버가 터지는 넓이가 1.5배가 된다. 피해는 45% 그대로다."},
		{"id": &"heart", "name": "하트는 둘에게", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "하트가 옆 적까지 0.6초 멈춘다", "detail": "하트에 맞은 적과 가장 가까운 적 하나가 0.4초가 아니라 0.6초 멈춘다. 정예와 보스는 더 짧다."},
		{"id": &"four", "name": "네 무늬 카드", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "스킬 뒤 첫 카드는 네 효과를 다 낸다", "detail": "모자 마술 뒤 첫 카드는 모두 뚫고, 60% 세고, 멈추고, 처음 맞은 적에서 터진다."},
		{"id": &"more", "name": "가득 찬 모자", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "비둘기 +2마리, 토끼는 두 번 뛴다", "detail": "토끼가 두 번째 뛸 때 피해는 60%. 폭죽은 20% 더 넓게 터진다."},
		{"id": &"hide", "name": "모자 밑에 숨기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "모자를 벗은 동안 받는 피해 -50%", "detail": "스킬을 쓰면 모자가 2초 더 머리 위에 떠 있다. 모자가 내려올 때까지 피해를 절반만 받는다."},
		{"id": &"seven", "name": "일곱 번째 카드", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "일곱 장마다 카드가 한 번 더 나간다", "detail": "일곱 번째로 던지는 카드는 0.1초 뒤에 같은 무늬로 한 장 더 나간다."},
	]


# --- legacies (taken as a sub job) --------------------------------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"face", "kind": "trait", "name": "카드 뽑기", "desc": "평타 5번마다 카드 효과 하나",
			"detail": "다섯 번째 평타마다 주위에 45%, 피해 +60%, 0.4초 멈춤 중 하나가 나온다.",
			"apply": func(p: Player) -> void: _legacy(p, &"face"),
		},
		{
			"id": &"card", "kind": "basic", "name": "카드 던지기", "desc": "평타 3번마다 카드가 나간다. 55%",
			"detail": "세 번째 평타마다 카드 한 장이 가까운 적에게 날아가 피해 55%를 준다.",
			"apply": func(p: Player) -> void: _legacy(p, &"card"),
		},
		{
			"id": &"rabbit", "kind": "skill", "name": "토끼 꺼내기", "desc": "큰 토끼가 적 위로 떨어진다. 260%",
			"detail": "적이 가장 많은 곳에 떨어져 피해 260%를 주고 0.6초 멈춘다. 정예와 보스는 더 짧다. 쿨 12초.",
			"apply": func(p: Player) -> void: _legacy(p, &"rabbit"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the cards. The
## sub-job instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"magic_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"magic_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_pl = p
	_legacy_mode = true
	_seed = G.seed_base + 31
	var own := StringName("legacy_magic_%s" % which)
	p.off_owner(own)
	match which:
		&"face":
			_leg_hits = 0
			p.on(&"pre_hit", _leg_pre_hit, own)
		&"card":
			_leg_n = 0
			p.on(&"basic_swing", _leg_swing, own)
		&"rabbit":
			p.on(&"draw_front", _leg_draw_hat, own)
			p.set_sub_skill("토끼 꺼내기", LEG_SK_CD, _leg_cast, &"sub_rabbit")


## The first body of a swing counts; every fifth time it gets a face.
func _leg_pre_hit(h: Hit, e: Enemy) -> void:
	if h.src != &"basic" or h.echo or h.swing_id == _leg_swing_id:
		return
	_leg_swing_id = h.swing_id
	_leg_hits += 1
	if _leg_hits < LEG_FACE_N:
		return
	_leg_hits = 0
	_leg_drawn += 1
	var f := Look.CLUB + _mix(_seed, _leg_drawn) % 3
	match f:
		Look.DIAMOND:
			h.mult *= 1.0 + DIA_UP
			h.flat *= 1.0 + DIA_UP
		Look.HEART:
			var sec := _heart_time(e, 1.0)
			h.stun = maxf(h.stun, sec)
			_hold(e, sec)
		_:
			G.world.defer(0.02, _club.bind(e.position, CLUB_MULT))
	_fx_face(e, f)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_EVERY:
		return
	_leg_n = 0
	G.world.defer(0.1, _leg_card)


func _leg_card() -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var e := G.world.nearest_enemy(p.position, LEG_RANGE)
	if e == null:
		return
	var side := -1.0 if e.position.x >= p.position.x else 1.0
	_node().throw_card(p.position, Vector2(-10.0 * float(p.facing), -66.0), e, e.position, 48.0 * side, K_LEG, Look.BACK, 0, LEG_MULT, 0)
	Sfx.play(&"thrust", 0.4, 1.8)


func _leg_cast(p: Player) -> Dictionary:
	if _nobody(p):
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_act.is_empty() or _leg_base != base:
		_leg_base = base
		_leg_act = {
			"id": &"magic_sub", "kind": &"sub", "dur": LEG_SK_LEN * F, "aspd": false, "clip": _leg_clip(base), "move": 0.3, "legs": false,
			"aim_range": 700.0, "aim_pose": 0.0, "cancel": 0.72, "plant": true,
			"events": [{"t": 7.0 / LEG_SK_LEN, "fn": _leg_put}, {"t": LEG_SK_T / LEG_SK_LEN, "fn": _leg_pull}],
		}
	return _leg_act


## With whatever the other job holds: he bends over the hat on the floor and throws himself up with it.
static func _leg_clip(base: PackedFloat32Array) -> Array:
	return Rig.clip(base, [
		{"t": 0.0, "p": {"torso": 10, "squash": -0.06, "legF": 26, "kneeF": 26, "legB": -20, "kneeB": 8}},
		{"t": 9.0 / LEG_SK_LEN, "p": {"torso": 34, "spine": 22, "twist": 4, "squash": -0.16, "rootX": -2, "head": 2, "armF": 44, "elbowF": 14, "legF": 52, "kneeF": 68,
			"legB": -30, "kneeB": 16}, "e": "out_quad"},
		{"t": 16.0 / LEG_SK_LEN, "p": {"torso": 38, "spine": 25, "twist": 4, "squash": -0.19, "rootX": -3, "head": 2, "armF": 40, "elbowF": 16, "legF": 55, "kneeF": 74,
			"legB": -30, "kneeB": 20}},
		{"t": LEG_SK_T / LEG_SK_LEN, "p": {"torso": 4, "spine": 0, "twist": 5, "squash": 0.0, "rootX": -2, "head": 4, "armF": 110, "elbowF": 6, "legF": 34, "kneeF": 22,
			"legB": -24, "kneeB": 6}, "e": "in_quad"},
		{"t": 22.0 / LEG_SK_LEN, "p": {"torso": -16, "spine": -14, "twist": 6, "squash": 0.10, "rootX": -5, "rootY": -3, "head": 0, "armF": 150, "elbowF": 6, "legF": 30, "kneeF": 2,
			"legB": -24, "kneeB": 6, "strAF": 0.10}, "e": "out_back"},
		{"t": 32.0 / LEG_SK_LEN, "hold": true, "p": {"torso": -13}},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])


func _leg_put(_p: Player) -> void:
	Sfx.play(&"ui_flip", 0.7, 0.8)


func _leg_pull(p: Player) -> void:
	_jolt_t = G.t
	_cast_id = p.cast_id
	var at := p.to_world(LEG_HAT + Vector2(0.0, -30.0))
	_snd_tap()
	_fx_tap(p, at)
	_rabbit(at, LEG_SK_MULT, 1)


# --- sounds ------------------------------------------------------------------------------------------------------------------------------------

func _snd_throw(step: int) -> void:
	match step:
		K_B1:
			Sfx.play(&"thrust", 0.6, 1.6)
			Sfx.play(&"ui_tap", 0.4, 1.3)
		K_B2:
			Sfx.play(&"swing", 0.7, 1.4)
			Sfx.play(&"thrust", 0.4, 1.4)
		_:
			Sfx.play(&"swing_heavy", 0.6, 1.4)
			Sfx.play(&"thrust", 0.6, 1.7)


func _snd_tap() -> void:
	Sfx.play(&"mark_pop", 0.9, 0.9)
	Sfx.play(&"hit_heavy", 0.5, 1.4)


# ================================================ LOOK ======================================================================================

const GRIP := 15.0                   # px from the hand to the middle of the hat's brim
const TOSS_T := 0.26                 # seconds from his hand to his head
const LIFT_T := 0.07                 # ... and for the hand to have it
const HOVER := 26.0
const FAN_S := 1.02                  # size of the cards in his hand
const FLY_S := 1.5                   # ... and in the air
const LEG_HAT := Vector2(44.0, -2.0) # where the hat of the legacy stands (upside down, on its crown)


func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## The hat's own forward for a crown that points along `up`.
static func _hat_fw(up: Vector2) -> Vector2:
	return Vector2(-up.y, up.x)


## Its top trails behind his head and nods on; a landing presses it.
func _tick_hat(p: Player, dt: float) -> void:
	if dt <= 0.0:
		return
	var hd := p.to_world(p.j.p[Rig.J_HEAD])
	var v := (hd - _head_was) / dt
	_head_was = hd
	if v.length_squared() > 4.0e6:
		return
	var back := clampf(-v.x * float(p.facing) / 1900.0, -0.2, 0.2)
	var press := clampf(-v.y / 3000.0, -0.16, 0.18)
	_sway_v += ((back - _sway) * 230.0 - _sway_v * 15.0) * dt
	_sway = clampf(_sway + _sway_v * dt, -0.26, 0.26)
	_puff_v += ((press - _puff) * 300.0 - _puff_v * 17.0) * dt
	_puff = clampf(_puff + _puff_v * dt, -0.32, 0.3)


## Where the hat sits on his head.
func _hat_seat(j: Rig.Joints) -> void:
	var ax := j.head_ax if j.head_ax != Vector2.ZERO else Vector2.UP
	_h_up = ax.rotated(Look.TILT)
	_h_o = j.p[Rig.J_HEAD] + ax * (Look.SEAT * j.s)


## ... and where it is now, on the hero: out of the current move and the clock.
func _hat_place(p: Player, j: Rig.Joints) -> void:
	_hat_seat(j)
	if p.dead:
		return
	var aid: StringName = p.act.get("id", &"") if p.acting() else &""
	if aid == &"magic_hat" and _toss_t < G.t - p.act_t:
		_hat_held(j, true, clampf((p.act_t - SK_GRAB * F) / LIFT_T, 0.0, 1.0))
		return
	if aid == &"magic_awaken":
		if p.act_t < CINE_POP:
			_hat_held(j, true, clampf((p.act_t - CINE_GRAB) / LIFT_T, 0.0, 1.0))
		elif p.act_t < CINE_SLAM:
			_hat_held(j, false, clampf((CINE_SLAM - p.act_t) / 0.06, 0.0, 1.0))
		return
	# above him, dropping onto him, or on its way there
	var left := G.t - _hover_until
	if left < 0.09:
		var k := 1.0 if left < 0.0 else 1.0 - left / 0.09
		_h_o += Vector2(0.0, -(HOVER + 3.0 * sin(G.t * 5.0)) * k * j.s)
	var u := (G.t - _toss_t) / TOSS_T
	if u >= 0.0 and u < 1.0:
		var seat := _h_o
		var e := u * (1.7 - 0.7 * u)
		# high enough for its crown to clear his face while it hangs down
		_h_o = _toss_at.lerp(seat, e) + Vector2(0.0, -(250.0 if _awake() else 190.0) * u * (1.0 - u))
		# it turns once and a half on the way
		var a := lerpf(_toss_a, -PI * 3.0 - Look.TILT, e)
		_h_up = Vector2(sin(a), cos(a))


## In a hand: gripped by its brim, the crown along the hand's item angle. `k` 0 .. 1: from the head to the hand.
func _hat_held(j: Rig.Joints, front: bool, k: float) -> void:
	if k <= 0.0:
		return
	var up := j.weapon_dir(front)
	var o := j.hand(front) - _hat_fw(up) * GRIP * j.s
	_h_o = _h_o.lerp(o, k)
	_h_up = _h_up.slerp(up, k) if k < 1.0 else up


## 0 .. 1: how far the fan is open.
func _fan_open(p: Player) -> float:
	var u := clampf((G.t - _thrown_t) / 0.15, 0.0, 1.0)
	var o := lerpf(0.30, 1.0, u * (2.0 - u))
	if not p.acting():
		return o
	var aid: StringName = p.act.get("id", &"")
	if aid == B_TAG[K_B3]:
		# arms thrown open: shut on its way past his legs, open again in front of him
		var b := p.act_frac() * B_LEN[K_B3]
		return o * (1.0 - 0.78 * smoothstep(21.0, 25.0, b) * (1.0 - smoothstep(32.0, 37.0, b)))
	if aid == &"magic_hat" and _toss_t < G.t - p.act_t:
		var f := p.act_t / F
		# one packet while it knocks on the hat, wide open with what comes out
		var shut := smoothstep(14.0, 20.0, f)
		var since := (G.t - _jolt_t) / F
		if since > 2.0 and since < 11.0 or f > (SK2_TAP if awakened else SK_TAP):
			shut *= 1.0 - clampf((since - 2.0) / 4.0, 0.0, 1.0)
		o = minf(o, 1.0 - 0.8 * shut) if shut > 0.0 else o * 1.1
	return o


## How many cards he has in the throwing hand now (0 = none).
func _picked(p: Player) -> int:
	if not p.acting() or p.act.get("kind", &"") != &"basic":
		return 0
	var i := B_TAG.find(p.act.get("id", &""))
	if i < 0 or i > 2:
		return 0
	var f := p.act_frac() * B_LEN[i]
	return cards_of(i) if f >= B_PICK[i] and f < B_T[i] + B_LET else 0


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	var n := AW_N if _awake() else B3_N
	var h := j.hand(false)
	var d := j.weapon_dir(false)
	if not hero:
		Look.fan(ci, h, d, FAN_S * j.s, n, 1.0, Look.SPADE, false, false)
		return
	var p := G.player
	if p.acting() and p.act.get("id", &"") == &"magic_awaken" and p.act_t > CINE_GRAB and p.act_t < CINE_OPEN:
		return                                   # both hands are busy with the hat
	var k := _picked(p)
	Look.fan(ci, h, d, FAN_S * j.s, n, _fan_open(p), next_face(k), _next_two(k), _next_seven(k))


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var awake := _awake()
	if not _is_hero(ci, j):
		_hat_seat(j)
		Look.hat(ci, _h_o, _h_up, j.s, awake)
		return
	var p := G.player
	_hat_place(p, j)
	var jolt := (G.t - _jolt_t) / 0.16
	var sq := _puff
	if jolt >= 0.0 and jolt < 1.0:
		sq += 0.34 * sin(jolt * PI * 1.6) * (1.0 - jolt)
	Look.hat(ci, _h_o, _h_up, j.s, awake, _sway, sq)
	var n := _picked(p)
	if n == 1:
		var d := j.weapon_dir(true)
		Look.card(ci, j.hand(true) + d * (Look.CARD_H * FAN_S + 1.0) * j.s, d, FAN_S * j.s, next_face(), _next_two(0), _next_seven(0), 2.2 * j.s)
	elif n > 1:
		Look.fan(ci, j.hand(true), j.weapon_dir(true), FAN_S * j.s, n, 0.45, next_face(n - 1), _next_two(n - 1), _next_seven(n - 1))


## On another main job: two cards tucked in at the back of his waist.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var ax := (j.p[Rig.J_SH] - j.p[Rig.J_HIP]).normalized()
	if ax == Vector2.ZERO:
		ax = Vector2.UP
	var bk := Vector2(ax.y, -ax.x)
	var c := j.p[Rig.J_HIP] + (ax * 3.0 + bk * 5.0) * j.s
	Look.card(ci, c + ax.rotated(-0.75) * 8.0 * j.s, ax.rotated(-0.75), 0.74 * j.s, Look.NONE, false, false, 1.9 * j.s)
	Look.card(ci, c + ax.rotated(-0.35) * 8.0 * j.s, ax.rotated(-0.35), 0.74 * j.s, Look.HEART, false, false, 1.9 * j.s)


## The hat of the legacy: it stands on its crown in front of his feet for as long as the move lasts.
func _leg_draw_hat(ci: CanvasItem, j: Rig.Joints) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or not p.acting() or p.act.get("id", &"") != &"magic_sub":
		return
	var f := p.act_t / F
	var k := clampf((f - 3.0) / 6.0, 0.0, 1.0) * clampf((LEG_SK_LEN - f) / 6.0, 0.0, 1.0)
	if k <= 0.02:
		return
	k = k * (1.6 - 0.6 * k)
	var jolt := (G.t - _jolt_t) / 0.16
	var sq := 0.4 * sin(jolt * PI * 1.6) * (1.0 - jolt) if jolt >= 0.0 and jolt < 1.0 else 0.0
	Look.hat(ci, LEG_HAT + Vector2(0.0, -Look.HAT_TOP * k * (1.0 + sq)), Vector2.DOWN, k * j.s, false, 0.0, sq)


# --- cards in the air -----------------------------------------------------------------------------------------------------------------------------

func _draw_card(ci: CanvasItem, i: int, at: Vector2) -> void:
	var node := _node_ref
	var f := node.face[i]
	var d := node.dir[i]
	var s := FLY_S * (0.86 if node.kind[i] >= K_B3 else 1.0)
	var fl := node.flags[i]
	# one stroke behind it, along the way it came
	var gone := node.flown(i)
	if gone > 24.0:
		var a := node.seen(i, minf(gone, 96.0))
		var b := node.seen(i, minf(gone * 0.5, 46.0))
		var c := at - d * 8.0
		Ink.bow(ci, c, b * 2.0 - (a + c) * 0.5, a, 6.0 * s, Pal.DARK if f <= Look.CLUB else Pal.MAGIC, 1.2)
	# it spins off his hand and is steady (and readable) a moment later
	var spin := pow(1.0 - clampf(node.age[i] / 0.13, 0.0, 1.0), 2.0) * TAU
	var lean := d.x * 0.30 if (fl & Cards.F_HOME) == 0 else d.x * 0.30 - gone * 0.03
	Look.card(ci, at, Vector2.UP.rotated(lean + spin * (1.0 if d.x >= 0.0 else -1.0)), s, f, (fl & Cards.F_TWICE) != 0, false, 2.8)


# --- effects (every G.fx call lives here) --------------------------------------------------------------------------------------------------------

func _fx_throw(p: Player, step: int, at: Vector2) -> void:
	var d := p.aim
	if step == K_B3:
		G.fx.dust(p.position, 4, 120.0)
		G.fx.shake(0.1)
		return
	# the way his hand went: from below, forward or behind his back
	var side := 1.0 if d.x >= 0.0 else -1.0
	var turn := -side if step == K_B1 else side
	var mid := p.to_world(p.j.p[Rig.J_SH])
	G.fx.slash(mid, (at - mid).angle() - turn * 0.5, at.distance_to(mid), 58.0, {"col": Pal.MAGIC, "thick": 5.0, "life": 0.09, "sweep": turn, "core": false, "follow": p})


## What the card was, on the body it struck: a stroke through it, or its own suit, big, for a moment.
func _fx_card_hit(e: Enemy, d: Vector2, f: int, two: bool) -> void:
	var at := e.position + Cards.CHEST
	match f:
		Look.SPADE, Look.FOUR:
			G.fx.line(at - d * 34.0, at + d * 66.0, Pal.DARK, 7.0, 0.11)
		Look.BACK:
			G.fx.line(at - d * 20.0, at + d * 26.0, Pal.MAGIC, 5.0, 0.09)
	if f == Look.DIAMOND or f == Look.FOUR:
		_fx_suit(at, Look.DIAMOND, 46.0 if two else 34.0)


## A suit that jumps out of a spot: solid first, then only its line.
func _fx_suit(at: Vector2, f: int, r: float) -> void:
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := r * (0.55 + 0.75 * t * (2.0 - t))
		if t < 0.4:
			Look.suit(ci, f, at, Vector2.UP, k)
		else:
			Look.suit_line(ci, f, at, Vector2.UP, k, Look.suit_col(f), 7.0 - 3.6 * t), 0.12)


## Club: a small one jumps out of the body, and under everybody's feet its outline opens to the edge of the burst.
func _fx_club(at: Vector2, r: float) -> void:
	var c := at + Vector2(0.0, -20.0)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		Look.suit(ci, Look.CLUB, c, Vector2.UP, 17.0 + 13.0 * t * (2.0 - t)), 0.06)
	# three of them at one spot (the fan) would lie over each other as one tangle: one line is enough there
	if absf(G.t - _club_t) > 0.2 or at.distance_to(_club_at) > r * 1.4:
		_club_t = G.t
		_club_at = at
		G.fx.custom(func(ci: CanvasItem, t: float) -> void:
			var e := 1.0 - (1.0 - t) * (1.0 - t)
			Look.suit_line(ci, Look.CLUB, c, Vector2.UP, r * (0.35 + 0.65 * e), Pal.DARK, 9.0 - 6.5 * t), 0.18, true)
	Sfx.play(&"explosion_s", 0.35, 1.8)


## A heart over the head for as long as the body stands still.
func _hold(e: Enemy, sec: float) -> void:
	if e.leads():
		sec *= 0.3                           # (as long as Enemy.stun() holds him)
	var up := e.body_h * e.draw_scale + 22.0
	var id := e.get_instance_id()        # not the body itself: it can be gone before the heart is
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var b := instance_from_id(id) as Enemy if is_instance_id_valid(id) else null
		if b == null or b.dead:
			return
		var u := t * sec
		var k := 1.0 + 0.5 * maxf(0.0, 1.0 - u / 0.09) + 0.08 * sin(u * 22.0)
		if t > 0.85:
			k *= (1.0 - t) / 0.15
		if k > 0.05:
			Look.suit(ci, Look.HEART, b.position + Vector2(0.0, -up), Vector2.UP, 12.0 * k), sec)


## The legacy's face: a card stands over the enemy for a moment.
func _fx_face(e: Enemy, f: int) -> void:
	var at := e.position + Vector2(0.0, -e.body_h * e.draw_scale - 26.0)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var k := minf(t / 0.2, 1.0) if t < 0.75 else (1.0 - t) / 0.25
		if k > 0.05:
			Look.card(ci, at + Vector2(0.0, -10.0 * t), Vector2.UP.rotated(0.12), 1.35 * k, f, false, false, 2.6), 0.32)
	if f == Look.DIAMOND:
		_fx_suit(e.position + Cards.CHEST, f, 34.0)
	Sfx.play(&"ui_flip", 0.5, 1.4)


func _fx_grab(p: Player) -> void:
	G.fx.dust(p.position, 3, 80.0)


## A knock on the hat: a few short strokes out of its mouth.
func _fx_tap(p: Player, at: Vector2) -> void:
	for i in 5:
		var d := Vector2.UP.rotated((float(i) - 2.0) * 0.42)
		G.fx.line(at + d * 14.0, at + d * (50.0 if i % 2 == 0 else 38.0), Pal.MAGIC if i % 2 == 0 else Pal.DARK, 5.0, 0.12)
	G.fx.dust(p.position, 4, 130.0)
	G.fx.shake(0.18)
	G.haptic(1)


func _fx_tug(p: Player) -> void:
	var at := _mouth(p)
	for i in 2:
		var d := Vector2.UP.rotated(0.7 if i == 0 else -0.7)
		G.fx.line(at + d * 20.0, at + d * 40.0, Pal.DARK, 4.0, 0.1)
	G.fx.dust(p.position, 3, 100.0)
	G.fx.shake(0.15)


func _fx_bird(e: Enemy, d: Vector2) -> void:
	var at := e.position + Cards.CHEST
	G.fx.line(at - d * 44.0, at + d * 8.0, Pal.MAGIC, 5.0, 0.09)


## Where the rabbit is about to land: a ring that closes on the spot.
func _fx_shadow(at: Vector2) -> void:
	var p := _pl
	if p != null and is_instance_valid(p):
		G.fx.ring(at, RAB_R * p.area(), 50.0, 0.2, Pal.MAGIC, 4.0, 0.5)
	Sfx.play(&"swing_heavy", 0.6, 0.8)


func _fx_land(at: Vector2, r: float) -> void:
	G.fx.ring(at, r * 0.35, r, 0.22, Pal.DARK, 11.0, 0.5)
	G.fx.ring(at, r * 0.2, r * 0.72, 0.26, Pal.MAGIC, 7.0, 0.5)
	G.fx.dust(at + Vector2(-r * 0.45, 0.0), 5, 220.0)
	G.fx.dust(at + Vector2(r * 0.45, 0.0), 5, 220.0)
	G.fx.kick(Vector2.DOWN, 9.0)
	G.fx.shake(0.5)
	G.world.add_hitstop(0.06)
	G.haptic(2)
	Sfx.play(&"jump_land", 1.0, 0.7)
	Sfx.play(&"hit_heavy", 0.9, 0.8)


const PAPER_COL: Array[Color] = [Pal.MAGIC, Pal.DARK, Pal.MAGIC_B]

## The streamers: curly paper bands jump out of the hat, let go of it at once and fly on as a ring, with a few
## scraps of paper between them.
func _fx_paper(at: Vector2, from: Vector2, r: float) -> void:
	var c := at + Vector2(0.0, -30.0)
	var root := from.lerp(c, 0.5)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var out := 1.0 - pow(1.0 - minf(t / 0.62, 1.0), 2.6)
		var thin := 1.0 - maxf(0.0, t - 0.5) / 0.5
		for i in 14:
			var a := TAU * (float(i) + 0.22 * sin(float(i) * 2.4)) / 14.0
			var d := Vector2(cos(a), sin(a) * 0.88)
			var tip := r * (1.04 if i % 2 == 0 else 0.84) * out * d.length()
			var tail := maxf(44.0, tip - (118.0 if i % 2 == 0 else 86.0) * thin)
			if tip - tail > 8.0:
				Look.streamer(ci, root + d.normalized() * tail, d.normalized(), tip - tail, 9.5, float(i) * 1.7 + t * 9.0, 4.0 + 4.0 * thin,
					PAPER_COL[i % 3])
			if i % 2 == 0:
				var a2 := a + 0.21
				var q := root + Vector2(cos(a2), sin(a2) * 0.88) * (r * (0.5 + 0.08 * float(i % 5)) * out)
				Look.scrap(ci, q + Vector2(0.0, 40.0 * t * t), a * 3.0 + t * 7.0, 8.5 * thin, Pal.MAGIC if i % 4 == 0 else Pal.DARK)
		, 0.40, true)      # (behind the figures: his face stays free)
	G.fx.ring(at, r * 0.5, r, 0.16, Pal.MAGIC, 6.0, 0.88)
	G.fx.shake(0.35)
	G.fx.kick(Vector2.UP, 5.0)
	G.world.add_hitstop(0.05)
	G.haptic(2)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	G.fx.ring(p.position, 150.0, 24.0, 0.22, Pal.MAGIC, 5.0, 0.24)


## The tall hat is out; the small one is thrown away behind him.
func _fx_cine_pop(p: Player) -> void:
	var at := _mouth(p)
	G.fx.burst(at, 60.0, Pal.MAGIC, Pal.LIGHT, 0.15)
	G.fx.dust(p.position, 6, 150.0)
	G.fx.shake(0.4)
	var side := float(p.facing)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var o := at + Vector2(-side * 220.0 * t, -170.0 * t + 420.0 * t * t)
		if t < 0.92:
			Look.hat(ci, o, Vector2.DOWN.rotated(-side * t * 11.0), 1.0 - 0.5 * t, false), 0.5)


func _fx_cine_slam(p: Player) -> void:
	var at := p.to_world(p.j.p[Rig.J_HEAD])
	for i in 6:
		var d := Vector2.from_angle(PI + PI * float(i) / 5.0)
		G.fx.line(at + d * 34.0, at + d * 62.0, Pal.MAGIC if i % 2 == 0 else Pal.DARK, 5.0, 0.12)
	G.fx.ring(p.position + Vector2(0.0, 6.0), 64.0, 170.0, 0.2, Pal.MAGIC, 7.0, 0.22)
	G.fx.dust(p.position, 8, 220.0)
	G.fx.shake(0.5)
	G.fx.kick(Vector2.DOWN, 8.0)


## His whole pack flies out in a ring.
func _fx_cine_open(p: Player) -> void:
	G.fx.base_zoom = 1.0
	var at := p.position
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var e := 1.0 - pow(1.0 - t, 2.2)
		for i in 16:
			var a := TAU * float(i) / 16.0
			var d := Vector2(cos(a), sin(a))
			var c := at + Vector2(0.0, -40.0) + d * lerpf(40.0, 470.0 if i % 2 == 0 else 380.0, e)
			Look.card(ci, c, Vector2.UP.rotated(e * 7.0 + float(i)), 1.7 * (1.0 - maxf(0.0, t - 0.7) * 2.6), i % 4, false, false, 2.8), 0.5)
	G.fx.ring(at, 30.0, 560.0, 0.34, Pal.MAGIC, 12.0, 1.0)
	G.fx.ring(at, 20.0, 380.0, 0.4, Pal.DARK, 6.0, 1.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
