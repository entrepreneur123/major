extends Job
## 궁수 (Archer) — the job that is played by WHERE YOU STAND. The arrows are fast and dead straight, they
## go through everybody on their line and hit harder with every body behind them; and the hero shoots
## faster after a short moment of standing still. So the thumb has two questions all the time: from where
## do they stand in a row, and do I dare to stop here. Frail, and nothing small stops an enemy.
##
##   basic   three shots with a rhythm of their own: a full draw (reach back, set, draw, hold, loose), a
##           snap shot from half draw, and a deep one drawn down from above the head (it flinches).
##   trait   자리 잡기: STEADY_T seconds without a step = attack speed up, until the next step.
##           Four short strokes close round the feet and the arrowheads turn green.
##   skill   꿰뚫는 화살: a committed full draw aimed by itself along the line with the most enemies; one
##           great arrow goes through all of them. (Awakened: three, each on the best line of its moment.)
##
## THE JOB SHOWS BY TWO THINGS: a bow whose limbs bend and whose string goes to the drawing hand and
## snaps back, and a small cap with one feather on a spring. One green (Pal.ARCHER).
##
## How the bow is drawn: the front hand holds it, `weapon_dir(true)` is the way the ARROW points. `_str`
## (0..1) ties the string to the back hand, `_arrow` = an arrow is on it, `_carry` = one is in the hand
## on its way there. Each action says when (NOCK / REL fractions); the hands themselves are the clips'.

const Arrows := preload("res://src/jobs/archer_arrows.gd")

# what an arrow is (Arrows.kind)
static var A_TRAIL := Brush.art(&"archer", &"trail")      # his drawings (tools/fx/jobs/archer.py)
static var A_WAKE := Brush.art(&"archer", &"wake")
static var A_THROUGH := Brush.art(&"archer", &"through")
static var A_BURST := Brush.art(&"archer", &"burst")
static var A_GATHER := Brush.art(&"archer", &"gather")
static var A_GUST := Brush.art(&"archer", &"gust")
static var A_LAND := Brush.art(&"archer", &"land")
static var A_STEADY := Brush.art(&"archer", &"steady")
static var A_SIGHT := Brush.art(&"archer", &"sight")
static var A_LOOSE := Brush.art(&"archer", &"loose")

const K_B1 := 0
const K_B2 := 1
const K_B3 := 2
const K_SKILL := 3
const K_LEG := 4                     # the legacy's arrow (a &"proc")
const K_SUB := 5                     # the legacy's skill
# Arrows.flags
const F_STEADY := 1                  # loosed while standing still (look only)
const F_SIDE := 2                    # one of the awakened extra arrows
const F_TWIN := 4                    # 한 대 더: the second arrow of the third shot

# ---- numbers (the balance pass tunes these) ----------------------------------------------------------------
const RANGE := 400.0
const SPEED := 1500.0
const ARROW_R := 8.0
const PIERCE_UP := 0.20              # damage added for every body already behind the arrow
const PIERCE_MAX := 5
const B_DUR: Array[float] = [0.60, 0.42, 0.80]             # 36 / 25 / 48 frames
const B_GRAB: Array[float] = [4.0 / 36.0, 0.04, 6.0 / 48.0]
const B_NOCK: Array[float] = [10.0 / 36.0, 4.0 / 25.0, 13.0 / 48.0]
const B_REL: Array[float] = [21.0 / 36.0, 10.0 / 25.0, 27.0 / 48.0]
const B_CW: Array[float] = [0.80, 0.74, 0.80]
const B_MULT: Array[float] = [1.05, 0.9, 2.1]
const B_TAG: Array[StringName] = [&"archer_b1", &"archer_b2", &"archer_b3"]
const B3_KNOCK := 30.0
# ---- trait: 자리 잡기 -------------------------------------------------------------------------------------------
const STILL_V2 := 400.0              # px²/s²: slower than this is standing
const STEADY_T := 0.6
const STEADY_ASPD := 0.35
# ---- skill: 꿰뚫는 화살 ----------------------------------------------------------------------------------------
const SK_DUR := 56.0 / 60.0
const SK_REL := 34.0 / 60.0
const SK_LOCK := 26.0 / 60.0         # from here on the line no longer follows anybody
const SK_NOCK := 11.0 / 60.0
const SK_GRAB := 5.0 / 60.0
const SK_MULT := 4.2
const SK_R := 24.0
const SK_SPEED := 2600.0
const SK_AWAY := 0.12                # s until it has gone through those it was meant for (300 px)
const SK_LEN := 900.0                # how far along a line bodies are counted
const SK_KNOCK := 46.0
# ---- awakened -------------------------------------------------------------------------------------------------
const AW_HEAL := 0.35
const AW_STEADY_T := 0.3
const AW_ARROW := 0.45               # damage of each arrow when several leave together
const AW_GAP := 13.0                 # px between them
const AW_SK_DUR := 82.0 / 60.0
const AW_SK_REL: Array[float] = [34.0 / 60.0, 48.0 / 60.0, 62.0 / 60.0]
const AW_SK_NOCK: Array[float] = [11.0 / 60.0, 40.0 / 60.0, 54.0 / 60.0]
const AW_SK_MULT := 1.8
# ---- job-only augments ------------------------------------------------------------------------------------------
const TR_CALM := 0.15
const TR_FAR := 0.20
const TR_FAR_FROM := 0.5             # × the reach
const TR_THREAD := 0.35
const TR_TWIN := 0.5
const TR_TWIN_T := 0.10
const TR_PIN_SLOW := 0.65            # what is left of its speed
const TR_PIN_T := 1.5
const TR_PUSH := 40.0
const TR_PUSH_FROM := 1.0 / 3.0      # × the reach
const TR_WALK := 1.0
const TR_ROW_N := 3
const TR_ROW_CD := 3.0
# ---- legacies --------------------------------------------------------------------------------------------------
const LEG_ASPD := 0.20
const LEG_EVERY := 4
const LEG_MULT := 0.7
const LEG_SUB_CD := 12.0
const LEG_SUB_MULT := 2.8
const LEG_RANGE := 460.0
# ---- look ---------------------------------------------------------------------------------------------------------
const LIMB := 31.0                   # px from the grip to a tip (strung, at rest)
const LIMB_AW := 37.0
const BRACE := 6.6                   # px the string rests behind the grip
const ARROW_L := 42.0
const TIP_K := 210.0                 # the feather's spring, how fast it loses its swing, how far it goes
const TIP_DRAG := 7.0
const TIP_MAX := 15.0

# ---- poses and clips (built once; keys on 60 fps frames) ---------------------------------------------------------
## Low ready: side on, the bow low ahead, an arrow on the string and the drawing hand resting on it.
static var STANCE_A: PackedFloat32Array = Rig.pose({
	"torso": 1, "spine": 2, "head": 0, "armF": 42, "elbowF": 20, "weaponF": 4, "armB": 2, "elbowB": 84,
	"legF": 13, "kneeF": 6, "legB": -13, "kneeB": 8,
})
static var RUN_A: Dictionary = Rig.run_style({"stride": 40.0, "lean": 12.0, "arm_swing": 34.0, "elbow": 58.0, "knee": 74.0, "bob": 6.0, "sink": 0.5, "spine": 4.0,
	"sq": 0.05, "twist": 4.0, "cycle_px": TAU / Player.RUN_PHASE_PER_PX})

# HOW HE MOVES (Job.moves). Light: on the toes, a skip in every second step, the head still and the eyes on the
# mark. He stops on ONE foot, leans out over it and hops back into his stance.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 10, "spine": 8, "head": -9, "armF": -22, "elbowF": 16, "armB": 34, "rootY": 6, "squash": -0.13, "twist": -5}},
	{"t": 0.42, "p": {"torso": -5, "spine": -6, "head": 3, "armF": 18, "elbowF": -14, "armB": -26, "elbowB": -30, "rootY": -5, "squash": 0.09, "twist": 5}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.06}})
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	# up on the toes of one foot, the other heel flung up behind him, the back hollow, the bow held out for balance: he
	# teeters, over the front foot and back again ...
	{"t": 0.0, "p": {"torso": 8, "spine": 4, "head": -6, "armF": 26, "elbowF": -8, "armB": -50, "elbowB": -30, "legF": 12, "kneeF": 26, "legB": -20, "kneeB": 74, "rootX": 2, "squash": -0.09}},
	{"t": 0.18, "p": {"torso": 26, "spine": -16, "head": -18, "armF": 40, "elbowF": -16, "armB": -96, "elbowB": -40, "legF": -9, "kneeF": 0, "legB": -36, "kneeB": 98, "rootX": 12, "squash": 0.09, "twist": 4}, "e": "out_quad"},
	{"t": 0.42, "p": {"torso": 13, "spine": -12, "head": -9, "armF": 52, "elbowF": -20, "armB": -70, "elbowB": -52, "legF": -3, "kneeF": 6, "legB": -20, "kneeB": 112, "rootX": 6, "squash": 0.03, "twist": 0}, "e": "in_out_sine"},
	# ... he rocks back and hops: both feet leave the floor ...
	{"t": 0.58, "p": {"torso": -5, "spine": -6, "head": 0, "armF": 8, "elbowF": 10, "armB": -20, "legF": 34, "kneeF": 66, "legB": 2, "kneeB": 62, "rootX": 1, "squash": 0.06, "air": 1.0}, "e": "in_out_quad"},
	# ... and he is standing
	{"t": 0.72, "p": {"torso": 9, "spine": 6, "head": -7, "armF": -12, "elbowF": 10, "armB": 12, "elbowB": 8, "rootY": 7, "squash": -0.13}, "e": "in_quad"},
	{"t": 0.87, "p": {"torso": -2, "spine": -2, "head": 2, "armF": 4, "squash": 0.03}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03, "armB": 0.04}})
## He turns in the air: the head first, the bow swings through low behind him and comes last.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -14, "spine": -8, "head": 16, "armF": -74, "elbowF": 26, "weaponF": -20, "armB": 40, "elbowB": 10, "rootY": 5, "squash": -0.12, "twist": -9}},
	{"t": 0.40, "p": {"torso": 4, "spine": 6, "head": -7, "armF": 22, "elbowF": -24, "weaponF": 16, "armB": -40, "elbowB": -30, "rootY": -7, "squash": 0.08, "twist": 6}, "e": "out_quad"},
	{"t": 0.70, "p": {"torso": 6, "spine": 3, "head": -5, "armF": -12, "elbowF": 8, "armB": -10, "rootY": 3, "squash": -0.05, "twist": 2}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"elbowF": 0.06, "armB": 0.04}})
## Struck he is thrown back onto one leg, the bow flung up before him; he catches himself low, the bow between
## him and them.
static var M_HURT_B: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"torso": -20, "spine": -30, "head": -24, "armF": 74, "elbowF": 10, "weaponF": 34, "armB": -76, "elbowB": 58, "legF": 62, "kneeF": 34, "legB": -16, "kneeB": 30,
		"rootX": -8, "squash": 0.03, "headSq": 0.09, "twist": -7}},
	{"t": 0.24, "hold": true, "p": {"torso": -26, "spine": -34, "head": -30, "armF": 80, "elbowF": 2, "weaponF": 48, "armB": -92, "elbowB": 44, "legF": 74, "kneeF": 52, "rootX": -12, "squash": -0.02}},
	{"t": 0.6, "p": {"torso": 20, "spine": 16, "head": -14, "armF": 66, "elbowF": 36, "weaponF": -14, "armB": -40, "elbowB": 60, "legF": 40, "kneeF": 48, "legB": -42, "kneeB": 22, "rootX": 1, "squash": -0.16,
		"headSq": -0.05, "twist": 6}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": 5, "spine": 4, "head": -2, "armB": -8, "elbowB": 70}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.05, "weaponF": 0.05}})
static var M_HURT_F: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"torso": 24, "spine": -34, "head": -34, "armF": 88, "elbowF": 10, "weaponF": -4, "armB": -40, "elbowB": -8, "legF": 20, "kneeF": 22, "legB": -52, "kneeB": 48,
		"rootX": 8, "squash": 0.04, "headSq": 0.09, "twist": 5}},
	{"t": 0.24, "hold": true, "p": {"torso": 30, "spine": -36, "head": -40, "armF": 97, "elbowF": 4, "weaponF": -12, "armB": -56, "elbowB": -14, "legF": 16, "kneeF": 26, "legB": -72, "kneeB": 58, "rootX": 12, "squash": -0.02}},
	{"t": 0.6, "p": {"torso": 34, "spine": 18, "head": -24, "armF": 64, "elbowF": 26, "weaponF": -10, "armB": -58, "elbowB": 30, "legF": 58, "kneeF": 66, "legB": -40, "kneeB": 8, "rootX": 8, "squash": -0.17,
		"headSq": -0.05, "twist": 4}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": 7, "spine": 4, "head": -3, "armB": -8, "elbowB": 70}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.05, "weaponF": 0.05}})

## The opening (open_clip): the bow up beside his face, one pluck of the string; a hand behind the ear, he listens;
## good, he nods, and the hand comes over the shoulder with the arrow.
const OP_TOUCH := 0.14          # the fingers are at the string ...
const OP_PLUCK := 0.29          # ... and let it go
const OP_GRAB := 0.79           # an arrow out from behind the shoulder ...
const OP_NOCK := 0.92           # ... onto the string
static var C_OPEN: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"torso": -5, "spine": -4, "head": 2, "armF": 36, "elbowF": 78, "weaponF": -24, "armB": -12, "elbowB": 128, "legF": 20, "kneeF": 4, "legB": -8, "kneeB": 0, "rootX": -3}},
	{"t": OP_TOUCH, "p": {"torso": 7, "spine": 6, "head": 4, "armF": 38, "elbowF": 76, "weaponF": -24, "armB": 10, "elbowB": 98, "legF": 20, "kneeF": 14, "legB": -10, "kneeB": 10, "rootX": 0, "squash": -0.05}, "e": "in_out_quad"},
	{"t": 0.26, "p": {"torso": 3, "spine": 8, "head": 6, "armF": 48, "elbowF": 60, "weaponF": -18, "armB": -18, "elbowB": 122, "legF": 22, "kneeF": 18, "legB": -12, "kneeB": 14, "rootX": -2, "squash": -0.08, "twist": 4}, "e": "in_out_sine"},
	{"t": 0.36, "p": {"torso": -12, "spine": -10, "head": 8, "armF": 60, "elbowF": 48, "weaponF": -20, "armB": -84, "elbowB": 30, "legF": 24, "kneeF": 4, "legB": -8, "kneeB": 0, "rootX": -6, "squash": 0.07, "twist": 6}, "e": "in_quad"},
	# a hand behind the ear: he leans in and listens
	{"t": 0.49, "p": {"torso": 17, "spine": 10, "head": 2, "armF": 48, "elbowF": 52, "weaponF": -12, "armB": -46, "elbowB": 212, "legF": 26, "kneeF": 26, "legB": -20, "kneeB": 6, "rootX": 5, "squash": -0.06, "twist": -2}, "e": "out_back"},
	{"t": 0.60, "hold": true, "p": {"torso": 19, "head": 5}},
	# yes: a nod with all of him
	{"t": 0.67, "p": {"torso": -7, "spine": -6, "head": -14, "armF": 34, "elbowF": 64, "weaponF": -18, "armB": -70, "elbowB": 226, "legF": 17, "kneeF": 2, "legB": -9, "kneeB": 0, "rootX": -3, "squash": 0.05, "twist": -3}, "e": "in_out_quad"},
	{"t": 0.76, "p": {"torso": 7, "spine": 9, "head": 24, "armF": 38, "elbowF": 44, "weaponF": -8, "armB": -82, "elbowB": 240, "legF": 20, "kneeF": 20, "legB": -14, "kneeB": 16, "rootX": 0, "squash": -0.10, "twist": -3}, "e": "in_out_quad"},
	{"t": 0.84, "p": {"torso": -1, "spine": -1, "head": -2, "armF": 42, "elbowF": 28, "weaponF": -2, "armB": -40, "elbowB": 176, "squash": 0.03}, "e": "in_out_quad"},
	{"t": OP_NOCK, "p": {"armB": 6, "elbowB": 84, "head": 1}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.02}})

## B1 곧게 쏘기 (36 f): over the shoulder for an arrow, onto the string, drawn to the jaw, held, let go.
static var CLIP_B1: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"armF": 58, "elbowF": 16, "weaponF": 2, "armB": -34, "elbowB": 150, "torso": -1}},
	{"t": 4.0 / 36.0, "p": {"armF": 70, "elbowF": 14, "weaponF": 2, "armB": -80, "elbowB": 236, "torso": -6, "spine": -4, "twist": -3, "head": 4,
		"legF": 15, "kneeF": 8, "legB": -14, "kneeB": 8}, "e": "out_cubic"},
	{"t": 10.0 / 36.0, "p": {"armF": 87, "elbowF": 5, "weaponF": 0, "armB": 43, "elbowB": 104, "torso": 5, "spine": 5, "twist": -3, "head": -2,
		"rootX": 1, "legF": 17, "kneeF": 10, "legB": -16, "kneeB": 8}, "e": "in_out_quad"},
	{"t": 13.0 / 36.0, "p": {"armF": 91, "elbowF": 2, "armB": 30, "elbowB": 139, "torso": 0, "spine": 0, "twist": 3, "head": 1,
		"rootX": -1, "legF": 18, "kneeF": 9, "legB": -18, "kneeB": 10}, "e": "in_quad"},
	{"t": 17.0 / 36.0, "p": {"armF": 94, "elbowF": 0, "weaponF": 0, "armB": -110, "elbowB": 197, "torso": -7, "spine": -7, "twist": 7, "head": 5,
		"rootX": -3, "legF": 20, "kneeF": 8, "legB": -17, "kneeB": 2}, "e": "out_quad"},
	{"t": 20.0 / 36.0, "hold": true, "p": {"torso": -9, "armB": -112, "elbowB": 199, "spine": -8}},
	{"t": 21.0 / 36.0, "p": {"armF": 95, "elbowF": 2, "weaponF": -9, "strAF": 0.16, "armB": -114, "elbowB": 278, "torso": 3, "spine": 0, "twist": 4,
		"head": -3, "rootX": 2, "legF": 20, "kneeF": 12, "legB": -17, "kneeB": 0}, "e": "in_quad", "smear": 1},
	{"t": 23.0 / 36.0, "hold": true, "p": {"weaponF": -16}},
	{"t": 28.0 / 36.0, "prev": true, "p": {"strAF": 0.0, "armF": 86, "elbowF": 8, "weaponF": -30, "armB": -92, "elbowB": 218, "torso": 0, "rootX": 0},
		"e": "out_back"},
	{"t": 31.0 / 36.0, "hold": true, "p": {"weaponF": -24}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.04}})

## B2 튕겨 쏘기 (25 f): the hand never leaves the string's side: set, half a draw from a crouch, gone.
static var CLIP_B2: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"armF": 60, "elbowF": 26, "weaponF": -2, "armB": 8, "elbowB": 104, "torso": 7}},
	{"t": 4.0 / 25.0, "p": {"armF": 76, "elbowF": 16, "weaponF": -4, "armB": 38, "elbowB": 104, "torso": 14, "spine": 10, "twist": -3, "head": -6,
		"legF": 26, "kneeF": 30, "legB": -18, "kneeB": 6}, "e": "out_cubic"},
	{"t": 8.0 / 25.0, "p": {"armF": 85, "elbowF": 2, "weaponF": -4, "armB": -70, "elbowB": 166, "torso": 7, "spine": 2, "twist": 5, "head": 0,
		"legF": 28, "kneeF": 30, "legB": -19, "kneeB": 3}, "e": "out_quad"},
	{"t": 9.0 / 25.0, "hold": true, "p": {"torso": 5}},
	{"t": 10.0 / 25.0, "p": {"armF": 94, "elbowF": 0, "weaponF": -12, "strAF": 0.2, "armB": -84, "elbowB": 96, "torso": 15, "spine": 6, "twist": 6,
		"head": -6, "rootX": 5, "legF": 28, "kneeF": 26, "legB": -21, "kneeB": 1}, "e": "in_quad", "smear": 1},
	{"t": 11.0 / 25.0, "hold": true, "p": {}},
	{"t": 16.0 / 25.0, "prev": true, "p": {"strAF": 0.02, "armF": 84, "elbowF": 8, "weaponF": -22, "armB": -66, "elbowB": 84, "torso": 10, "rootX": 2},
		"e": "out_back"},
	{"t": 19.0 / 25.0, "hold": true, "p": {"torso": 8}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.05, "elbowB": 0.03}})

## B3 깊게 당겨 쏘기 (48 f): the bow goes up over the head and comes down as it is drawn; the whole body
## sits into the hold, and the shot throws it back up.
static var CLIP_B3: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"armF": 66, "elbowF": 18, "weaponF": 2, "armB": -44, "elbowB": 170}},
	{"t": 6.0 / 48.0, "p": {"armF": 104, "elbowF": 16, "weaponF": 0, "armB": -84, "elbowB": 238, "torso": -9, "spine": -8, "twist": -4, "head": 0,
		"squash": 0.04, "legF": 9, "kneeF": 4, "legB": -9, "kneeB": 4}, "e": "out_cubic"},
	{"t": 13.0 / 48.0, "p": {"armF": 134, "elbowF": 6, "weaponF": 0, "armB": 84, "elbowB": 103, "torso": -6, "spine": -8, "twist": -2, "head": -10,
		"squash": 0.05, "legF": 12, "kneeF": 4, "legB": -10, "kneeB": 4}, "e": "in_out_quad"},
	{"t": 17.0 / 48.0, "p": {"armF": 110, "elbowF": 2, "armB": 36, "elbowB": 142, "torso": -9, "spine": -9, "twist": 3, "head": 0,
		"squash": 0.0, "rootX": -2, "legF": 22, "kneeF": 14, "legB": -17, "kneeB": 2}, "e": "in_quad"},
	{"t": 22.0 / 48.0, "p": {"armF": 94, "elbowF": 0, "weaponF": 0, "armB": -112, "elbowB": 205, "torso": -12, "spine": -10, "twist": 8, "head": 9,
		"rootX": -5, "squash": -0.03, "legF": 32, "kneeF": 30, "legB": -24, "kneeB": 2}, "e": "out_quad"},
	{"t": 26.0 / 48.0, "hold": true, "p": {"torso": -16, "armB": -114, "elbowB": 208, "squash": -0.055, "rootX": -7, "legF": 34, "kneeF": 36}},
	{"t": 27.0 / 48.0, "p": {"armF": 97, "elbowF": 0, "weaponF": -14, "strAF": 0.26, "armB": -116, "elbowB": 306, "torso": 9, "spine": 4, "twist": 7,
		"head": -7, "rootX": 5, "squash": 0.05, "legF": 28, "kneeF": 14, "legB": -23, "kneeB": 0}, "e": "in_quad", "smear": 1},
	{"t": 29.0 / 48.0, "hold": true, "p": {"weaponF": -24}},
	{"t": 36.0 / 48.0, "prev": true, "p": {"strAF": 0.0, "armF": 84, "elbowF": 10, "weaponF": -42, "armB": -96, "elbowB": 226, "torso": 1, "spine": -2,
		"rootX": -2, "squash": 0.0}, "e": "out_back"},
	{"t": 40.0 / 48.0, "hold": true, "p": {"weaponF": -34}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.045}})

# the great draw, shared by the plain and the awakened skill (frames)
const _SK_LOW := {"armF": 60, "elbowF": 18, "weaponF": 0, "armB": -66, "elbowB": 222, "torso": 4, "spine": 6, "twist": -3, "head": 0, "rootX": -4,
	"legF": 30, "kneeF": 34, "legB": -22, "kneeB": 1}
const _SK_SET := {"armF": 86, "elbowF": 4, "weaponF": 0, "armB": 42, "elbowB": 104, "torso": 11, "spine": 9, "twist": -3, "head": -4, "rootX": 1,
	"legF": 32, "kneeF": 36, "legB": -23, "kneeB": 1}
const _SK_FULL := {"armF": 95, "elbowF": 0, "weaponF": 0, "strAF": 0.06, "armB": -112, "elbowB": 211, "torso": -14, "spine": -12, "twist": 9, "head": 10,
	"rootX": -8, "squash": -0.04, "legF": 38, "kneeF": 36, "legB": -27, "kneeB": 2}
const _SK_LOOSE := {"armF": 98, "elbowF": 0, "weaponF": -18, "strAF": 0.32, "armB": -112, "elbowB": 350, "torso": 12, "spine": 6, "twist": 8, "head": -8,
	"rootX": 6, "squash": 0.06, "legF": 34, "kneeF": 18, "legB": -27, "kneeB": 0}
const _SK_KICK := {"strAF": 0.0, "armF": 82, "elbowF": 10, "weaponF": -46, "armB": -98, "elbowB": 250, "torso": -4, "spine": -4, "rootX": -12, "squash": 0.0}

## Skill 꿰뚫는 화살 (56 f): a step back and down, the longest draw of the job, a breath, and the shot.
static var CLIP_SKILL: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"armF": 50, "elbowF": 20, "armB": -30, "elbowB": 140}},
	{"t": 5.0 / 56.0, "p": _SK_LOW, "e": "out_cubic"},
	{"t": 11.0 / 56.0, "p": _SK_SET, "e": "in_out_quad"},
	{"t": 24.0 / 56.0, "p": _SK_FULL, "e": "in_out_sine"},
	{"t": 33.0 / 56.0, "hold": true, "p": {"torso": -18, "armB": -115, "elbowB": 214, "squash": -0.065, "rootX": -10, "head": 12}},
	{"t": 34.0 / 56.0, "p": _SK_LOOSE, "e": "in_quad", "smear": 1},
	{"t": 36.0 / 56.0, "hold": true, "p": {"weaponF": -30}},
	{"t": 43.0 / 56.0, "prev": true, "p": _SK_KICK, "e": "out_back"},
	{"t": 48.0 / 56.0, "hold": true, "p": {"weaponF": -38}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.04}})

## Awakened skill (82 f): the same great draw, then twice more out of the recoil, quicker each time.
static var CLIP_SKILL_AW: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {"armF": 50, "elbowF": 20, "armB": -30, "elbowB": 140}},
	{"t": 5.0 / 82.0, "p": _SK_LOW, "e": "out_cubic"},
	{"t": 11.0 / 82.0, "p": _SK_SET, "e": "in_out_quad"},
	{"t": 24.0 / 82.0, "p": _SK_FULL, "e": "in_out_sine"},
	{"t": 33.0 / 82.0, "hold": true, "p": {"torso": -18, "armB": -115, "elbowB": 214, "squash": -0.065, "rootX": -10, "head": 12}},
	{"t": 34.0 / 82.0, "p": _SK_LOOSE, "e": "in_quad", "smear": 1},
	{"t": 36.0 / 82.0, "hold": true, "p": {"weaponF": -26}},
	{"t": 40.0 / 82.0, "p": _SK_SET, "e": "in_out_quad"},
	{"t": 46.0 / 82.0, "p": _SK_FULL, "e": "out_cubic"},
	{"t": 47.0 / 82.0, "hold": true, "p": {"torso": -16}},
	{"t": 48.0 / 82.0, "p": _SK_LOOSE, "e": "in_quad", "smear": 1},
	{"t": 50.0 / 82.0, "hold": true, "p": {"weaponF": -26}},
	{"t": 54.0 / 82.0, "p": _SK_SET, "e": "in_out_quad"},
	{"t": 60.0 / 82.0, "p": _SK_FULL, "e": "out_cubic"},
	{"t": 61.0 / 82.0, "hold": true, "p": {"torso": -18, "rootX": -10}},
	{"t": 62.0 / 82.0, "p": _SK_LOOSE, "e": "in_quad", "smear": 1},
	{"t": 64.0 / 82.0, "hold": true, "p": {"weaponF": -30}},
	{"t": 71.0 / 82.0, "prev": true, "p": _SK_KICK, "e": "out_back"},
	{"t": 75.0 / 82.0, "hold": true, "p": {"weaponF": -38}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.04}})

# ---- the awakening (seconds) --------------------------------------------------------------------------------------
const CINE_DUR := 2.4
const CINE_T_KNEEL := 0.24
const CINE_T_NOCK := 0.56
const CINE_T_LIGHT := 0.92
const CINE_T_LOOSE := 1.20
const CINE_T_RAIN := 1.56
const CINE_T_TITLE := 1.68
const CINE_MULT := 3.0
static var CLIP_CINE: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {}},
	{"t": CINE_T_KNEEL / CINE_DUR, "p": {"torso": 20, "spine": 14, "head": 14, "armF": 58, "elbowF": 6, "weaponF": -30, "armB": -40, "elbowB": 60,
		"legF": 62, "kneeF": 88, "legB": -6, "kneeB": 92}, "e": "out_cubic"},
	{"t": 0.36 / CINE_DUR, "hold": true, "p": {"torso": 23, "head": 18}},
	{"t": CINE_T_NOCK / CINE_DUR, "p": {"torso": -2, "spine": -4, "head": -14, "armF": 142, "elbowF": 10, "weaponF": 8, "armB": 96, "elbowB": 86,
		"legF": 16, "kneeF": 6, "legB": -16, "kneeB": 8}, "e": "in_out_quad"},
	{"t": 1.02 / CINE_DUR, "p": {"torso": -14, "spine": -16, "head": -24, "armF": 166, "elbowF": 0, "weaponF": 2, "strAF": 0.08, "armB": -34, "elbowB": 196,
		"twist": 8, "squash": -0.05, "legF": 24, "kneeF": 16, "legB": -24, "kneeB": 20}, "e": "in_out_sine"},
	{"t": (CINE_T_LOOSE - 1.0 / 60.0) / CINE_DUR, "hold": true, "p": {"squash": -0.08, "torso": -17}},
	{"t": CINE_T_LOOSE / CINE_DUR, "p": {"torso": -6, "spine": -10, "head": -26, "armF": 172, "elbowF": 0, "weaponF": -8, "strAF": 0.32, "armB": -44, "elbowB": 300,
		"squash": 0.09, "legF": 14, "kneeF": 2, "legB": -14, "kneeB": 2}, "e": "in_quad", "smear": 1},
	{"t": (CINE_T_LOOSE + 0.05) / CINE_DUR, "hold": true, "p": {}},
	{"t": 1.44 / CINE_DUR, "prev": true, "p": {"strAF": 0.0, "squash": 0.0, "armF": 158, "elbowF": 8, "weaponF": -24, "armB": -50, "elbowB": 210}, "e": "out_back"},
	{"t": 1.56 / CINE_DUR, "hold": true, "p": {}},
	{"t": 1.80 / CINE_DUR, "p": {"armF": 60, "elbowF": 18, "weaponF": -16, "armB": -30, "elbowB": 66, "torso": -3, "head": 2}, "e": "in_out_quad"},
	{"t": 2.1 / CINE_DUR, "hold": true, "p": {"torso": -4}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})

## The win gesture: the bow sinks, two fingers run along the brim of the cap and off its tip.
const W_BRIM := 0.24
const W_OFF := 0.45
static var C_WIN: Array = Rig.clip(STANCE_A, [
	{"t": 0.0, "p": {}},
	Keys.k(0.10, [30, 30, 58], [38, 96, 0], {"torso": 5, "spine": 4, "head": 5, "squash": -0.04, "legF": 14, "kneeF": 12, "legB": -13, "kneeB": 12}, "out_quad"),
	Keys.k(W_BRIM, [16, 16, 60], [115, 72, 0], {"torso": 1, "spine": 0, "head": 8, "squash": 0.0, "legF": 13, "kneeF": 6, "legB": -11, "kneeB": 3}, "in_out_quad"),
	Keys.k(0.39, [12, 16, 58], [130, 18, 0], {"torso": -2, "spine": -2, "head": 13, "squash": 0.0, "legF": 14, "kneeF": 7, "legB": -9, "kneeB": 0}, "in_out_sine"),
	Keys.k(W_OFF, [10, 18, 58], [119, 5, 0], {"torso": -6, "spine": -4, "head": 11, "squash": 0.02, "rootX": -2, "legF": 17, "kneeF": 10, "legB": -8, "kneeB": 0}, "out_quad"),
	Keys.k(0.54, [11, 18, 59], [115, 10, 0], {"torso": -5, "spine": -4, "head": 8, "squash": 0.0, "rootX": -2, "legF": 17, "kneeF": 10, "legB": -8, "kneeB": 0}, "in_out_sine"),
	Keys.k(0.82, [11, 18, 60], [113, 13, 0], {"torso": -4, "spine": -3, "head": 6, "rootX": -2, "legF": 17, "kneeF": 10, "legB": -8, "kneeB": 0}),
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})

# ---- drawn once -------------------------------------------------------------------------------------------------------
## The cap, seen from the side (x = the way he looks, y = up the head's axis): a long soft peak, a crown
## that leans back, the brim turned up behind.
static var CAP: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(20.5, -1.6), Vector2(11.0, 3.6), Vector2(4.5, 10.4), Vector2(-3.6, 13.4), Vector2(-10.6, 9.4), Vector2(-14.2, 4.6),
	Vector2(-17.6, 4.4), Vector2(-14.6, -3.4), Vector2(-4.0, -3.6), Vector2(8.0, -3.4),
]), 3)
## An arrowhead: a leaf with a point at each end (x along the arrow, from its socket to its tip).
static var HEAD: PackedVector2Array = _leaf(11.0, 4.1, 0.62, 6)

static var _lb := PackedVector2Array()     # scratch: one limb of the bow

# ---- state ------------------------------------------------------------------------------------------------
var _pl: Player = null
var _node_ref: Arrows = null
var _acts: Array[Dictionary] = []
var _act_skill: Dictionary = {}
var _act_skill_aw: Dictionary = {}
var _rel_kind: int = K_B1
## The colour of everything the hero shoots (Player.job_accent).
var accent: Color = Pal.ARCHER
# the bow
var _str: float = 1.0                # 1 = the string is in the drawing hand
var _arrow: bool = true              # an arrow lies on the string
var _carry: bool = false             # ... or is in the hand on its way to it
var _twang: float = 0.0              # seconds the loosed string still sings
var _gather: float = 0.0             # 0..1: the great draw
# 자리 잡기
var _stand_t: float = 0.0
var _steady: bool = false
var _walk_t: float = 0.0             # 걸으며 쏘기: seconds of it left once a step is taken
var _break_t: float = 0.0            # the strokes round the feet flying apart
var _snap_t: float = 0.0             # ... or just closed
# leading a walking target
var _lead_id: int = 0
var _lead_pos: Vector2 = Vector2.ZERO
var _lead_v: Vector2 = Vector2.ZERO
# skill
var _sk_dir: Vector2 = Vector2.RIGHT
var _sk_next: float = 0.0
var _sk_sight: float = 0.0           # 0..1: the sight line is out
var _sk_paid: bool = false           # 한 줄에 셋: this cast has given its seconds back
# look
var _look: float = 0.0               # CardArt.wake() sets it to 1: draw the awakened costume
var _lit: float = 0.0                # the awakening's turn
var _lit_t: float = -9.0
var _tip_live: bool = false          # the feather's tip: a small weight on a spring (world space)
var _tip_w: Vector2 = Vector2.ZERO
var _tip_v: Vector2 = Vector2.ZERO
var _tip_off: Vector2 = Vector2.ZERO # ... and where it is, in figure space
# legacies
var _legacy_mode: bool = false       # this instance serves another main job
var _leg_n: int = 0
var _act_sub: Dictionary = {}


func _init() -> void:
	id = &"archer"
	name = "궁수"
	title = "활잡이"
	tags = "원거리 / 꿰뚫기 / 약한 몸"
	tagline = "줄 세워 꿰뚫는다. 멈춰 서야 빨라진다."
	glyph = "궁"
	base_stats = {"max_hp": 90.0, "atk": 11.0, "aspd": 1.0, "move": 255.0, "def": 0.0, "crit": 0.10, "crit_dmg": 1.5}
	skill_label = "꿰뚫는 화살"
	skill_icon = &"archer_pierce"
	skill_cd = 9.0
	combo_len = 3
	aim_range = RANGE
	engage_range = RANGE
	stance = STANCE_A
	run_style = RUN_A
	moves = {&"start": [M_START, 0.22], &"stop": [M_STOP, 0.50], &"turn": [M_TURN, 0.30], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.8, "accel": 1.3, "stop": 1.3}
	awake_gain = {"max_hp": 20.0, "atk": 0.20, "aspd": 0.10, "crit": 0.10}
	awake_heal = AW_HEAL
	awaken_name = "명사수"
	awaken_title = "궁수 각성"
	awaken_tagline = "화살이 두 대씩 나가고, 금방 자리를 잡는다."
	_build_actions()


func _build_actions() -> void:
	var clips: Array = [CLIP_B1, CLIP_B2, CLIP_B3]
	_acts = []
	for i in 3:
		_acts.append({
			"id": B_TAG[i], "kind": &"basic", "dur": B_DUR[i], "aspd": true, "clip": clips[i], "move": 0.85,
			"aim_range": RANGE, "aim_pose": 0.86, "aim_back": 1.0, "strike_t": B_REL[i], "cancel": B_CW[i], "blend": 0.034,
			"on_update": _b_update.bind(i), "on_end": _b_end,
			"events": [{"t": B_REL[i], "fn": _release.bind(i)}],
		})
	_act_skill = {
		"id": &"archer_pierce", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": CLIP_SKILL, "move": 0.0,
		"aim": "keep", "aim_pose": 0.86, "aim_back": 1.0, "plant": true, "cancel": 0.82,
		"on_start": _sk_start, "on_update": _sk_update, "on_end": _sk_end,
		"events": [{"t": SK_REL / SK_DUR, "fn": _sk_loose.bind(0)}],
	}
	var evs: Array = []
	for i in 3:
		evs.append({"t": AW_SK_REL[i] / AW_SK_DUR, "fn": _sk_loose.bind(i)})
	_act_skill_aw = {
		"id": &"archer_pierce3", "kind": &"skill", "dur": AW_SK_DUR, "aspd": false, "clip": CLIP_SKILL_AW, "move": 0.0,
		"aim": "keep", "aim_pose": 0.86, "aim_back": 1.0, "plant": true, "cancel": 0.86,
		"on_start": _sk_start, "on_update": _sk_update, "on_end": _sk_end, "events": evs,
		"strikes": evs.map(func(e: Dictionary) -> float: return e.t),
	}


# ---- contract -----------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_pl = p
	_legacy_mode = false
	_stand_t = 0.0
	_steady = false
	_tip_live = false
	p.stats.remove(&"archer_steady")
	_keep_steady(p, &"archer")


## For a run that is left and taken up again: how firmly he stands.
func _keep_steady(p: Player, key: StringName) -> void:
	p.keep(key, func() -> Dictionary: return FightSave.take(self, [&"_stand_t", &"_steady", &"_walk_t"]), func(d: Variant) -> void:
		FightSave.give(d, self, [&"_stand_t", &"_steady", &"_walk_t"])
		if _steady:
			_steady_stats(p))


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_skill_aw if awakened else _act_skill


func update(p: Player, dt: float) -> void:
	_tick_steady(p, dt)
	_tick_feather(p, dt)
	_tick_lead(p, dt)
	_twang = maxf(0.0, _twang - dt)
	if p.winning():                      # the fingers leave the string, and come back to it at the end
		_carry = false
		_str = move_toward(_str, _win_str(p.act_frac()), dt * 14.0)
		_arrow = _str > 0.8              # the arrow is there again only when the hand is on the string
	elif p.opening():
		var of := p.act_frac()
		_str = _open_str(of)
		_arrow = of >= OP_NOCK
		_carry = of >= OP_GRAB and of < OP_NOCK
	if p.acting():
		return
	# nothing going on: standing, the hand rests on the string; walking, the bow is only carried
	_gather = maxf(0.0, _gather - dt * 6.0)
	_carry = false
	var rest := p.stun_t <= 0.0 and p.vel.length_squared() < STILL_V2 and not Pad.steering()
	_str = move_toward(_str, 1.0 if rest else 0.0, dt * (9.0 if rest else 14.0))
	_arrow = _str > 0.55


func win_clip() -> Dictionary:
	return win(&"archer_win", C_WIN, 0.72, [W_OFF, 0.82], {"events": [{"t": 0.38, "fn": _win_flick}]})


func _win_flick(_p: Player) -> void:
	Sfx.play(&"ui_flip", 0.35, 1.3)


static func _win_str(f: float) -> float:
	return 1.0 if f < 0.02 else smoothstep(0.93, 0.99, f)


func open_clip() -> Dictionary:
	return open_move(&"archer_open", C_OPEN, 0.98, {"events": [{"t": OP_PLUCK, "fn": _open_pluck}]})


func _open_pluck(_p: Player) -> void:
	_twang = 0.34
	Sfx.play(&"thrust", 0.3, 1.9)


## How far the string is in the fingers during the opening: for the pluck, and again with the arrow.
static func _open_str(f: float) -> float:
	return 1.0 if f >= OP_NOCK or (f >= OP_TOUCH and f < OP_PLUCK) else 0.0


const PEEK_EACH := 4.4                # seconds from one look out to the next
const PEEK_LEN := 1.7


func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 0.8)
	# the bow breathes with the chest: both hands ride up and down together
	var b := sin(time * TAU / 2.9) * 1.8
	out[Rig.ARM_F] += b
	out[Rig.ARM_B] += b
	out[Rig.WEAPON_F] -= b * 0.6
	# every few seconds he leans out over one foot to see farther, the other leg up behind him, and drops back
	var u := fposmod(time + 2.6, PEEK_EACH)
	if u < PEEK_LEN and (p == null or p.stop_frac() < 0.0):
		var go := smoothstep(0.0, 0.34, u) * (1.0 - smoothstep(1.12, 1.38, u))
		var drop := sin(clampf((u - 1.2) / 0.4, 0.0, 1.0) * PI)
		var look := sin(clampf((u - 0.45) / 0.6, 0.0, 1.0) * TAU) * go
		out[Rig.TORSO] += 25.0 * go - 6.0 * drop
		out[Rig.SPINE] -= 13.0 * go
		out[Rig.HEAD] += 8.0 * look - 20.0 * go
		out[Rig.ARM_F] -= 12.0 * go
		out[Rig.ELBOW_F] -= 6.0 * go
		out[Rig.ARM_B] -= 6.0 * go
		out[Rig.ELBOW_B] -= 8.0 * go
		out[Rig.LEG_F] -= 9.0 * go
		out[Rig.KNEE_F] -= 4.0 * go
		out[Rig.LEG_B] -= 38.0 * go
		out[Rig.KNEE_B] += 30.0 * go
		out[Rig.ROOT_X] += 11.0 * go
		out[Rig.TWIST] += 2.0 * go
		out[Rig.SQUASH] += 0.05 * go - 0.07 * drop


func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase, RUN_A)
	var pf := fposmod(phase / TAU, 1.0)
	# the skip: every second step the knee comes up to his belt, he straightens over it and sails
	var skip := sin(clampf((pf - 0.5) / 0.44, 0.0, 1.0) * PI)
	skip *= skip
	var fly := sin(clampf((pf - 0.7) / 0.3, 0.0, 1.0) * PI)
	out[Rig.LEG_F] += 60.0 * skip
	out[Rig.KNEE_F] += 58.0 * skip
	out[Rig.ROOT_Y] -= 16.0 * fly
	out[Rig.TORSO] -= 9.0 * skip
	out[Rig.SPINE] -= 6.0 * skip
	out[Rig.HEAD] += 8.0 * skip - 2.0
	out[Rig.SQUASH] += 0.05 * fly
	# the bow stays on the mark whatever the legs do; the other arm sails out behind him, straight, and comes home late
	var late := cos(2.0 * TAU * (pf - 0.24))
	var sail := cos(phase - 1.25)
	out[Rig.ARM_F] = 54.0 + 4.0 * sin(phase) + 4.0 * late + 8.0 * skip
	out[Rig.ELBOW_F] = 30.0 - 4.0 * late
	out[Rig.WEAPON_F] = -4.0 - 3.0 * late - 8.0 * skip
	out[Rig.ARM_B] = -42.0 - 46.0 * sail
	out[Rig.ELBOW_B] = 44.0 - 30.0 * sail


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("화살 3연사", "곧게 날아가며 줄 선 적을 모두 꿰뚫는다. 뚫을 때마다 세지고, 세 번째 화살은 크게 당긴다.",
			[["첫째", B_MULT[0], "b1"], ["둘째", B_MULT[1], "b2"], ["셋째", B_MULT[2], "b3"]], [["닿는 거리", share(RANGE)], ["뚫을 때마다", "피해 +%s (%d명까지)" % [pct(PIERCE_UP), PIERCE_MAX]]]),
		fact("특성", "자리 잡기", "멈춰 서면 자리를 잡고 빨리 쏜다. 다시 걸으면 풀린다.",
			[["자리 잡기까지", sec(STEADY_T)], ["공격 속도", "+" + pct(STEADY_ASPD), "t_aspd"]]),
		fact("스킬", skill_label, "적이 가장 많이 선 줄을 골라 크게 당겨 쏜다. 화면 끝까지 모두 꿰뚫는다.",
			[["한 적에게", pct(SK_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["당기는 시간", sec(SK_REL * SK_DUR)]]),
		fact("각성", awaken_name, "화살이 두 대씩, 세 번째는 세 대씩 나간다. 자리를 금방 잡는다.",
			gain_nums(awake_gain, awake_heal) + [["화살 하나하나", "원래의 " + pct(AW_ARROW)], ["자리 잡기까지", sec(AW_STEADY_T)], ["스킬 화살 %d대" % AW_SK_REL.size(), "한 대에 " + pct(AW_SK_MULT)]]),
		fact("강점", "", "가장 멀리서, 줄 선 적을 모두 꿰뚫는다. 한 자리에서 쏠 틈만 있으면 가장 빠르다."),
		fact("약점", "", "몸이 약하다. 쫓겨서 계속 걸으면 자리를 못 잡아 느려진다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 화살 3연사. 뚫을 때마다 %s 세진다" % pct(PIERCE_UP), "특성 · 자리 잡기: %s 서면 공격 속도 +%s" % [sec(STEADY_T), pct(STEADY_ASPD)],
		"스킬 · 꿰뚫는 화살: 줄 선 적에게 %s. 쿨타임 %s" % [pct(SK_MULT), sec(skill_cd)]]


func awaken_lines() -> Array[String]:
	return ["화살이 두 대씩, 세 번째는 세 대씩 나간다", "%s만 멈춰 서도 자리를 잡는다. 공격력 +%s" % [sec(AW_STEADY_T), pct(awake_gain.atk)], "스킬 · 꿰뚫는 화살 세 대: 쏠 때마다 줄을 새로 고른다"]


func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_lit = 1.0
	gain(p, awake_gain, awake_heal)
	skill_icon = &"archer_pierce_awake"
	p.cd_skill.reset()


# ---- trait: 자리 잡기 --------------------------------------------------------------------------------------------

func _steady_need() -> float:
	return AW_STEADY_T if awakened else STEADY_T


func _tick_steady(p: Player, dt: float) -> void:
	_break_t = maxf(0.0, _break_t - dt)
	_snap_t = maxf(0.0, _snap_t - dt)
	if p.vel.length_squared() < STILL_V2 and not Pad.steering() and not p.dead:
		_stand_t += dt
		_walk_t = TR_WALK if has_trait(&"walk") else 0.0
		if not _steady and _stand_t >= _steady_need():
			_steady = true
			_snap_t = 0.12
			_steady_stats(p)
			Sfx.play(&"level_tick", 0.22, 1.5)
		return
	_stand_t = 0.0
	if not _steady:
		return
	_walk_t -= dt
	if _walk_t <= 0.0:
		_steady = false
		_break_t = 0.12
		p.stats.remove(&"archer_steady")


## The buff is re-made from what is owned right now, so a card taken while it runs counts at once.
func _steady_stats(p: Player) -> void:
	p.stats.add(&"archer_steady", &"aspd", LEG_ASPD if _legacy_mode else STEADY_ASPD, "buff")
	if has_trait(&"calm"):
		p.stats.add(&"archer_steady", &"crit", TR_CALM, "buff")


# ---- the arrows --------------------------------------------------------------------------------------------------

func _node() -> Arrows:
	if _node_ref == null or not is_instance_valid(_node_ref) or _node_ref.is_queued_for_deletion():
		_node_ref = Arrows.new()
		_node_ref.on_hit = _arrow_hit
		_node_ref.draw_fn = _draw_flying
		G.world.add_extra(_node_ref)
	return _node_ref


## A walking target is led: the arrow goes where it will be (an arrow never turns). Its pace is measured here.
func _tick_lead(p: Player, dt: float) -> void:
	var t := p.aim_target
	if dt <= 0.0:
		return
	if t == null or not is_instance_valid(t) or t.dead:
		_lead_id = 0
		return
	var tid := t.get_instance_id()
	if tid != _lead_id:
		_lead_id = tid
		_lead_v = Vector2.ZERO
	else:
		var v := (t.position - _lead_pos) / dt
		if v.length_squared() < 160000.0:            # a knock or a blink is not a walk
			_lead_v += (v - _lead_v) * minf(1.0, dt * 14.0)
	_lead_pos = t.position


func _shot_dir(p: Player) -> Vector2:
	var t := p.aim_target
	if t == null or not is_instance_valid(t) or t.dead:
		return p.aim
	var v := t.position - p.position
	if t.get_instance_id() == _lead_id:
		v += _lead_v * (v.length() / SPEED)
	return v.normalized() if v.length() > 4.0 else p.aim


func _b_update(_p: Player, f: float, _dt: float, i: int) -> void:
	_bow_phase(f, B_GRAB[i], B_NOCK[i], B_REL[i])
	_gather = smoothstep(B_NOCK[2], B_REL[2] - 0.08, f) if i == 2 and f < B_REL[2] else 0.0


## Where the arrow is at `f` of an action: in the hand, on the string (and the string in the hand), gone.
func _bow_phase(f: float, grab: float, nock: float, rel: float) -> void:
	if f >= rel:
		if _str > 0.0:
			_twang = 0.3
		_str = 0.0
		_arrow = false
		_carry = false
	elif f >= nock:
		_str = 1.0
		_arrow = true
		_carry = false
	else:
		_str = 0.0
		_arrow = false
		_carry = f >= grab


func _b_end(_p: Player, _interrupted: bool) -> void:
	_gather = 0.0


func _release(p: Player, step: int) -> void:
	var tag := B_TAG[step]
	var swing := p.begin_swing(tag)
	var d := _shot_dir(p)
	var grip := p.to_world(p.j.hand(true))
	var fl := F_STEADY if _steady else 0
	if awakened:
		var n := 3 if step == 2 else 2
		var side := Vector2(-d.y, d.x) * AW_GAP
		for k in n:
			var o := side * (float(k) - float(n - 1) * 0.5)
			_node().shoot(p.position + o, grip - p.position, d, step, swing, B_MULT[step] * AW_ARROW, SPEED, ARROW_R, fl | (F_SIDE if k > 0 else 0))
	else:
		_node().shoot(p.position, grip - p.position, d, step, swing, B_MULT[step], SPEED, ARROW_R, fl)
	if step == 2 and has_trait(&"twin"):
		_twin_dir = d
		_twin_swing = swing
		G.world.defer(TR_TWIN_T, _twin_shot)
	if step == 2:
		Sfx.play(&"swing_heavy", 0.6, 1.45)
		Sfx.play(&"thrust", 0.6, 1.1)
		G.fx.shake(0.12)
	else:
		Sfx.play(&"thrust", 0.55, 1.35 if step == 0 else 1.6)
	_fx_loose(grip, d, step == 2)


var _twin_dir: Vector2 = Vector2.RIGHT
var _twin_swing: int = 0


## 한 대 더: the same line again, half as hard.
func _twin_shot() -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var grip := p.to_world(p.j.hand(true))
	_node().shoot(p.position, grip - p.position, _twin_dir, K_B3, _twin_swing, B_MULT[2] * TR_TWIN, SPEED, ARROW_R, (F_STEADY if _steady else 0) | F_SIDE | F_TWIN)
	_twang = 0.3
	Sfx.play(&"thrust", 0.4, 1.7)
	_fx_loose(grip, _twin_dir, false)


## Damage multiplier of an arrow that already has `n` bodies behind it.
func _pierce_mul(n: int) -> float:
	return 1.0 + (TR_THREAD if has_trait(&"thread") else PIERCE_UP) * float(mini(n, PIERCE_MAX))


func _arrow_hit(i: int, e: Enemy, at: Vector2) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p):
		return
	var node := _node_ref
	var k := node.kind[i]
	var n := node.passed[i]
	var d := node.dir[i]
	var h: Hit
	match k:
		K_SKILL, K_SUB:
			h = Hit.make(&"skill" if k == K_SKILL else &"sub", node.mult[i] * _pierce_mul(n), &"skill" if n == 0 else &"medium")
			h.with_tag(&"archer_pierce" if k == K_SKILL else &"archer_sub").with_knock(SK_KNOCK)
			h.cast_id = p.cast_id
		K_LEG:
			h = Hit.make(&"proc", node.mult[i] * _pierce_mul(n), &"proc").with_tag(&"archer_leg").with_knock(0.0)
		_:
			h = Hit.make(&"basic", node.mult[i] * _pierce_mul(n), &"medium" if k == K_B3 else &"shot").with_tag(B_TAG[k])
			h.swing_id = node.sid[i]
			if k == K_B3:
				h.knock = B3_KNOCK
			else:
				h.knock = 0.0              # a small arrow stops nobody: what walks at the hero keeps walking
				h.no_flinch = true
	h.with_accent(Pal.ARCHER)
	h.melee = false
	h.dir = d
	h.origin = at - d * 30.0
	if node.flags[i] & F_TWIN != 0:
		h.by = &"trait:archer:twin"
	if n > 0 and has_trait(&"thread"):
		Tally.made(h, &"trait:archer:thread", _pierce_mul(n) / (1.0 + PIERCE_UP * float(mini(n, PIERCE_MAX))))
	if k <= K_SKILL:
		_trait_hit(p, e, h, k)
	G.world.hit_one(e, h)
	if n > 0:
		_fx_through(e.chest(), d, n)
	if k == K_SKILL and n + 1 >= TR_ROW_N and not _sk_paid and has_trait(&"row"):
		_sk_paid = true                # once a cast, however many arrows it has
		p.cd_skill.refund(TR_ROW_CD)
		G.fx.play(A_GATHER, p.position, Vector2(p.facing, 0.0), 44.0, 0.24, {"under": true, "col": Pal.ARCHER, "flip": p.facing < 0})
		Sfx.play(&"ui_ready", 0.5, 1.2)


## The augments that change what an arrow does to a body.
func _trait_hit(p: Player, e: Enemy, h: Hit, k: int) -> void:
	if traits_on.is_empty():
		return
	var gap := p.position.distance_to(e.position)
	var reach := p.engage_reach()
	if has_trait(&"far") and gap >= reach * TR_FAR_FROM:
		h.mult *= 1.0 + TR_FAR
		Tally.made(h, &"trait:archer:far", 1.0 + TR_FAR)
	if k == K_B3 and has_trait(&"pin"):
		e.add_slow(TR_PIN_SLOW, TR_PIN_T)
		G.fx.play(A_LAND, e.position, Vector2(-1.0 if h.dir.x < 0.0 else 1.0, 0.0), e.radius + 10.0, 0.2, {"under": true, "col": Pal.ARCHER, "flip": h.dir.x < 0.0})
	if k < K_SKILL and has_trait(&"push") and gap - e.radius <= reach * TR_PUSH_FROM:
		h.knock = maxf(h.knock, 0.0) + TR_PUSH


# ---- skill: 꿰뚫는 화살 --------------------------------------------------------------------------------------------

## The direction from `from` along which an arrow of radius `r` meets the most: every body counts 1, an
## elite 2, a boss 4; a tie goes to the line of the nearest. `none` when nobody is there.
func _best_line(from: Vector2, r: float, none: Vector2) -> Vector2:
	var best := none
	var best_s := 0.0
	var list := G.world.enemies
	for e in list:
		if e.dead or not e.targetable:
			continue
		var v := e.position - from
		var l := v.length()
		if l < 2.0 or l > SK_LEN:
			continue
		var d := v / l
		var sc := -l * 0.0004
		for o in list:
			if o.dead or not o.targetable:
				continue
			var rel := o.position - from
			var along := rel.dot(d)
			if along < 0.0 or along > SK_LEN or absf(rel.cross(d)) > (r + o.radius) * 0.92:
				continue
			sc += 4.0 if o.leads() else (2.0 if o.is_elite else 1.0)
		if sc > best_s:
			best_s = sc
			best = d
	return best


func _sk_start(p: Player) -> void:
	p.vel = Vector2.ZERO
	p.aim_target = null
	var none := Pad.stick.normalized() if Pad.stick.length() > 0.5 else Vector2(p.facing, 0.0)
	_sk_dir = _best_line(p.position, SK_R * p.area(), none)
	p.aim = _sk_dir
	p.face_dir(_sk_dir)
	_sk_next = 0.1
	_sk_paid = false
	Sfx.play(&"awaken_charge", 0.5, 1.7)
	G.fx.play(A_GATHER, p.position, Vector2(p.facing, 0.0), 60.0, 0.28, {"under": true, "col": Pal.ARCHER, "flip": p.facing < 0})


func _sk_update(p: Player, f: float, dt: float) -> void:
	var aw: bool = awakened and p.act.get("id", &"") == &"archer_pierce3"
	var t := f * p.act_dur
	var i := 0
	var rel := SK_REL
	var nock := SK_NOCK
	if aw:
		while i < 2 and t >= AW_SK_REL[i] + 0.05:
			i += 1
		rel = AW_SK_REL[i]
		nock = AW_SK_NOCK[i]
	_bow_phase(t, SK_GRAB if i == 0 else rel - 0.17, nock, rel)
	if t >= rel:
		_gather = 0.0
		_sk_sight = 0.0
		return
	_gather = smoothstep(nock, rel - 0.08, t)
	_sk_sight = clampf((t - nock) / 0.12, 0.0, 1.0)
	# the line follows the enemies until shortly before the shot, then it is what it is
	var lock := SK_LOCK if i == 0 else rel - 0.05
	if t < lock:
		_sk_next -= dt
		if _sk_next <= 0.0:
			_sk_next = 0.06
			_sk_dir = _best_line(p.position, SK_R * p.area(), _sk_dir)
	var turn := p.aim.angle_to(_sk_dir)
	p.aim = p.aim.rotated(clampf(turn, -dt * 16.0, dt * 16.0)).normalized()
	p.face_dir(p.aim)


func _sk_loose(p: Player, i: int) -> void:
	p.aim = _sk_dir
	var grip := p.to_world(p.j.hand(true))
	_node().shoot(p.position, grip - p.position, _sk_dir, K_SKILL, 0, AW_SK_MULT if awakened else SK_MULT, SK_SPEED, SK_R * p.area(), F_STEADY)
	p.aloft(&"skill", SK_AWAY, 1.0 / 3.0 if awakened else 1.0)
	_sk_next = 0.0
	Sfx.play(&"swing_heavy", 1.0, 1.1 + 0.1 * float(i))
	Sfx.play(&"cannon_far", 0.6, 1.8)
	G.haptic(2)
	_fx_great(p, grip, _sk_dir, i)


func _sk_end(_p: Player, _interrupted: bool) -> void:
	_gather = 0.0
	_sk_sight = 0.0


# ---- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{"id": &"calm", "name": "숨 고르기", "group": "공", "build": "치명", "rarity": Rarity.RARE,
			"desc": "자리를 잡으면 치명타 확률 +%s" % pct(TR_CALM), "detail": "%s(각성 뒤 %s) 멈춰 서면 켜진다. 평타와 스킬, 대부분의 특성·프리즘 피해에 붙는다. '걸으며 쏘기'가 있으면 걸어도 %s는 남는다." % [sec(STEADY_T), sec(AW_STEADY_T), sec(TR_WALK)]},
		{"id": &"far", "name": "멀리 맞히기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "멀리 있는 적에게 화살 피해 +%s" % pct(TR_FAR), "detail": "맞는 순간 나와 적이 화면 폭의 1/3(사거리의 절반) 이상 떨어져 있으면 붙는다. 평타와 스킬 화살 모두다."},
		{"id": &"thread", "name": "줄줄이 꿰기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "화살이 뚫을 때마다 %s 세진다" % pct(TR_THREAD), "detail": "원래는 %s씩 세진다. 평타와 스킬 화살 모두에 붙고, 화살마다 따로 센다." % pct(PIERCE_UP)},
		{"id": &"twin", "name": "한 대 더", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "세 번째 화살 뒤에 한 대 더 쏜다", "detail": "%s 뒤 같은 방향으로 공격력 %s 화살이 나가 똑같이 꿰뚫는다. 세 번째 화살과 합쳐 평타 한 번으로 센다." % [sec(TR_TWIN_T), pct(B_MULT[2] * TR_TWIN)]},
		{"id": &"pin", "name": "발목 맞히기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "세 번째 화살에 맞으면 느려진다", "detail": "%s 동안 %s 느려지고, 또 맞으면 %s를 새로 센다. 정예와 보스도 똑같다. 세 번째에 함께 나가는 화살은 모두 된다." % [sec(TR_PIN_T), pct(1.0 - TR_PIN_SLOW), sec(TR_PIN_T)]},
		{"id": &"push", "name": "밀어내는 화살", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "가까운 적은 화살에 밀려난다", "detail": "화면 폭의 1/5쯤보다 가까운 적이 평타 화살에 맞을 때마다 화면 폭의 1/15쯤 밀려난다. 세 번째 화살은 더 민다."},
		{"id": &"walk", "name": "걸으며 쏘기", "group": "유", "build": "기동", "rarity": Rarity.RARE,
			"desc": "움직여도 %s는 자리가 유지된다" % sec(TR_WALK), "detail": "자리를 잡은 뒤라면 걸어도 공격 속도와 숨 고르기가 그대로 이어진다. 잠깐이라도 멈추면 %s를 새로 센다." % sec(TR_WALK)},
		{"id": &"row", "name": "한 줄에 셋", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "스킬 화살이 셋을 꿰뚫으면 쿨타임 -%s" % sec(TR_ROW_CD), "detail": "화살 한 대가 셋 이상을 꿰뚫어야 한다. 각성해서 쏘는 세 대는 뚫은 수를 한 대씩 따로 센다."},
	]


func on_trait(p: Player, trait_id: StringName) -> void:
	if trait_id == &"calm" and _steady:
		_steady_stats(p)


# ---- legacies (the archer as the sub job) ------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"still", "kind": "trait", "name": "자리 잡기", "desc": "%s 멈춰 서면 공격 속도 +%s" % [sec(STEADY_T), pct(LEG_ASPD)],
			"detail": "서 있는 동안 계속 이어지고, 꺼지면 다시 %s를 서야 켜진다. 맞아서 밀리는 것은 걸음으로 치지 않는다." % sec(STEADY_T),
			"apply": func(p: Player) -> void: _legacy(p, &"still"),
		},
		{
			"id": &"shot", "kind": "basic", "name": "화살 한 대", "desc": "평타 %s번마다 꿰뚫는 화살. %s" % [str(LEG_EVERY), pct(LEG_MULT)],
			"detail": "빗나간 평타도 세고, 센 수는 다음 스테이지로 이어진다. 가장 가까운 적 쪽으로 화면 끝까지 날아간다. 특성·프리즘 피해로 친다.",
			"apply": func(p: Player) -> void: _legacy(p, &"shot"),
		},
		{
			"id": &"pierce", "kind": "skill", "name": "꿰뚫는 화살", "desc": "줄 선 적을 모두 꿰뚫는다. %s, 쿨타임 %s" % [pct(LEG_SUB_MULT), sec(LEG_SUB_CD)],
			"detail": "멈춰 서서 0.6초쯤 당긴 뒤 적이 가장 많이 선 줄로 화면 끝까지 쏜다. 줄을 고를 때 정예는 둘, 보스는 넷으로 친다.",
			"apply": func(p: Player) -> void: _legacy(p, &"pierce"),
		},
	]


## The Deck applies an entry from a throw-away instance: p.vars keeps it (and its hooks) alive for the run.
func _legacy(p: Player, which: StringName) -> void:
	_pl = p
	_legacy_mode = true
	_str = 0.0
	_arrow = false
	var keep: Array = p.vars.get(&"archer_legacy", [])
	keep.append(self)
	p.vars[&"archer_legacy"] = keep
	match which:
		&"still":
			p.on(&"update", _leg_still, &"legacy")
			_keep_steady(p, &"archer_still")
			p.on(&"draw_world", _draw_steady, &"legacy")
		&"shot":
			p.on(&"basic_swing", _leg_swing, &"legacy")
			p.keep_vars(&"archer_shot", self, [&"_leg_n"])
		&"pierce":
			_leg_build(p)
			p.on(&"draw_front", _leg_draw_bow, &"legacy")
			p.on(&"draw_world", _leg_draw_sight, &"legacy")
			p.set_sub_skill("꿰뚫는 화살", LEG_SUB_CD, _leg_cast, &"sub_pierce")


func _leg_still(dt: float) -> void:
	_tick_steady(_pl, dt)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_EVERY:
		return
	_leg_n = 0
	G.world.defer(0.12, _leg_shot)


func _leg_shot() -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var e := G.world.nearest_enemy(p.position, LEG_RANGE)
	var d := p.aim
	if e != null and e.position.distance_to(p.position) > 4.0:
		d = (e.position - p.position).normalized()
	_node().shoot(p.position, p.chest() - p.position + d * 18.0, d, K_LEG, 0, LEG_MULT, SPEED, ARROW_R, F_STEADY)
	Sfx.play(&"thrust", 0.4, 1.6)
	_fx_loose(p.chest() + d * 18.0, d, false)


## The great draw on another job's feet: its own stance, and the bow is there only while it is drawn.
func _leg_build(p: Player) -> void:
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	var clip := Rig.clip(base, [
		{"t": 0.0, "p": {}},
		{"t": 5.0 / 56.0, "p": _SK_LOW, "e": "out_cubic"},
		{"t": 11.0 / 56.0, "p": _SK_SET, "e": "in_out_quad"},
		{"t": 24.0 / 56.0, "p": _SK_FULL, "e": "in_out_sine"},
		{"t": 33.0 / 56.0, "hold": true, "p": {"torso": -18, "armB": -115, "elbowB": 214, "squash": -0.065, "rootX": -10}},
		{"t": 34.0 / 56.0, "p": _SK_LOOSE, "e": "in_quad", "smear": 1},
		{"t": 36.0 / 56.0, "hold": true, "p": {"weaponF": -30}},
		{"t": 43.0 / 56.0, "prev": true, "p": _SK_KICK, "e": "out_back"},
		{"t": 48.0 / 56.0, "hold": true, "p": {}},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])
	_act_sub = {
		"id": &"archer_sub", "kind": &"sub", "dur": SK_DUR, "aspd": false, "clip": clip, "move": 0.0,
		"aim": "keep", "aim_pose": 0.86, "aim_back": 1.0, "plant": true, "cancel": 0.82,
		"on_start": _sk_start, "on_update": _sk_update, "on_end": _sk_end,
		"events": [{"t": SK_REL / SK_DUR, "fn": _leg_loose}],
	}


func _leg_cast(p: Player) -> Dictionary:
	if G.world.nearest_enemy(p.position, SK_LEN) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	return _act_sub


func _leg_loose(p: Player) -> void:
	p.aim = _sk_dir
	var grip := p.to_world(p.j.hand(true))
	_node().shoot(p.position, grip - p.position, _sk_dir, K_SUB, 0, LEG_SUB_MULT, SK_SPEED, SK_R * p.area(), F_STEADY)
	p.aloft(&"sub", SK_AWAY)
	Sfx.play(&"swing_heavy", 1.0, 1.1)
	Sfx.play(&"cannon_far", 0.6, 1.8)
	G.haptic(2)
	_fx_great(p, grip, _sk_dir, 0)


func _leg_draw_bow(ci: CanvasItem, j: Rig.Joints) -> void:
	if _pl.acting() and _pl.act.get("id", &"") == &"archer_sub":
		if _carry:
			_draw_carried(ci, j)
		_draw_bow(ci, j)


func _leg_draw_sight(ci: CanvasItem) -> void:
	if _sk_sight > 0.0:
		_draw_sight(ci, _pl)


# ---- the awakening -------------------------------------------------------------------------------------------------

func awaken_cinematic(p: Player) -> float:
	_lit = 0.0
	p.start_action({
		"id": &"archer_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": CLIP_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false,
		"on_start": _cine_start, "on_update": _cine_update, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_KNEEL / CINE_DUR, "fn": _cine_kneel},
			{"t": CINE_T_LIGHT / CINE_DUR, "fn": _cine_light},
			{"t": CINE_T_LOOSE / CINE_DUR, "fn": _cine_loose},
			{"t": CINE_T_RAIN / CINE_DUR, "fn": _cine_rain},
			{"t": CINE_T_TITLE / CINE_DUR, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.play(A_GATHER, p.position, Vector2(p.facing, 0.0), 88.0, 0.3, {"under": true, "col": Pal.ARCHER, "flip": p.facing < 0})


func _cine_update(p: Player, f: float, dt: float) -> void:
	var t := f * CINE_DUR
	_bow_phase(t, 0.36, CINE_T_NOCK, CINE_T_LOOSE)
	_gather = smoothstep(CINE_T_NOCK, 1.05, t) if t < CINE_T_LOOSE else 0.0
	var z := 1.0
	if t < CINE_T_LOOSE:
		z = lerpf(1.0, 1.35, Mx.ease(Mx.E.OUT_CUBIC, minf(t / 0.6, 1.0)))
	elif t < CINE_T_LOOSE + 0.12:
		z = lerpf(1.35, 0.95, (t - CINE_T_LOOSE) / 0.12)
	else:
		z = lerpf(0.95, 1.0, Mx.ease(Mx.E.OUT_QUAD, minf((t - CINE_T_LOOSE - 0.12) / 0.4, 1.0)))
	G.fx.base_zoom = z
	# while the string comes back, short strokes rush up past the hero toward the point of the arrow
	if t >= CINE_T_NOCK and t < CINE_T_LOOSE:
		_sk_next -= dt
		if _sk_next <= 0.0:
			_sk_next = 0.05
			var x := G.rng_fx.randf_range(-58.0, 58.0)
			var y := G.rng_fx.randf_range(-70.0, 10.0)
			G.fx.play_line(A_TRAIL, p.position + Vector2(x, y + 12.0), p.position + Vector2(x * 0.7, y - 52.0), 15.0, 0.14, {"col": Pal.ARCHER, "under": true})


func _cine_kneel(p: Player) -> void:
	Sfx.play(&"hit_heavy", 0.7)
	G.haptic(2)
	G.fx.play(A_GUST, p.position, Vector2(p.facing, 0.0), 74.0, 0.3, {"under": true, "col": Pal.ARCHER, "flip": p.facing < 0})
	G.fx.dust(p.position, 6, 150.0)
	G.fx.shake(0.35)


func _cine_light(p: Player) -> void:
	_lit = 1.0                         # the costume turns: the long feather, the great bow
	_lit_t = G.t
	Sfx.play(&"blink", 0.9, 0.8)
	var hd := p.to_world(p.j.p[Rig.J_HEAD])
	G.fx.play(A_BURST, hd + Vector2(-8.0 * p.facing, -14.0), Vector2(-0.78 * p.facing, -0.62), 42.0, 0.26, {"under": true, "col": Pal.ARCHER, "flip": p.facing > 0})
	G.fx.play(A_LOOSE, p.hand_world(true), Vector2.UP, 50.0, 0.18, {"col": Pal.ARCHER})
	G.fx.impact_frame(2)


func _cine_loose(p: Player) -> void:
	Sfx.play(&"swing_heavy", 1.0, 0.9)
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	var fx := G.fx
	var tip := p.hand_world(true)
	fx.play_line(A_WAKE, tip + Vector2(0.0, -20.0), tip + Vector2(12.0 * p.facing, -900.0), 132.0, 0.2, {"col": Pal.ARCHER})
	fx.play(A_BURST, tip + Vector2(0.0, -26.0), Vector2.UP, 96.0, 0.32, {"col": Pal.ARCHER, "flip": p.facing < 0})
	fx.play(A_GUST, p.position, Vector2(p.facing, 0.0), 132.0, 0.36, {"under": true, "col": Pal.ARCHER, "flip": p.facing < 0, "from": 1, "grow": 0.25})
	fx.shake(0.9)
	fx.flash(Pal.LIGHT, 0.35, 0.18)
	fx.dim(0.0)


## What went up comes down: one arrow out of the sky on every enemy in sight.
func _cine_rain(p: Player) -> void:
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	var fx := G.fx
	var shown := 0
	for e in list:
		if shown < 14:
			shown += 1
			var c := e.position + Vector2(0.0, -6.0)
			fx.play_line(A_WAKE, c + Vector2(-34.0, -350.0), c, 40.0, 0.14, {"col": Pal.ARCHER})
			fx.play(A_LAND, c, Vector2(-1.0 if shown % 2 == 0 else 1.0, 0.0), 40.0, 0.28, {"under": true, "col": Pal.ARCHER, "flip": shown % 2 == 0})
	Sfx.play(&"explosion_l", 0.8, 1.3)
	fx.shake(0.6)
	if list.is_empty():
		return
	var h := Hit.make(&"proc", CINE_MULT, &"skill").with_tag(&"archer_awaken").with_knock(120.0).with_stun(1.0).with_accent(Pal.ARCHER)
	h.melee = false
	h.origin = p.position
	G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# The HUD shows the title when the UI ran the round; without it (bot / headless) the beat is drawn here.
	if G.ui == null or not G.ui_rounds:
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성 — " + awaken_name, Pal.DARK, 40, 0.7)
		G.fx.text(p.chest() + Vector2(0.0, -76.0), awaken_tagline, Pal.DARK, 20, 0.7)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	_lit = 1.0
	_gather = 0.0
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# ================================================ LOOK ===========================================================

func _dressed() -> bool:
	return awakened or _look > 0.5 or _lit > 0.5


## The feather's tip hangs on a spring: it trails the head when the hero runs and whips when he stops.
func _tick_feather(p: Player, dt: float) -> void:
	if dt <= 0.0:
		return
	var face := float(p.facing)
	var hd := p.j.p[Rig.J_HEAD]
	var rest := p.position + Vector2((hd.x - 26.0) * face, hd.y - 26.0 - p.z)
	if not _tip_live or _tip_w.distance_to(rest) > 90.0:
		_tip_live = true
		_tip_w = rest
		_tip_v = Vector2.ZERO
	_tip_v += (rest - _tip_w) * (TIP_K * dt)
	_tip_v *= exp(-TIP_DRAG * dt)
	_tip_w += _tip_v * dt
	var off := _tip_w - rest
	var l := off.length()
	if l > TIP_MAX:
		off *= TIP_MAX / l
		_tip_w = rest + off
	_tip_off = Vector2(off.x * face, off.y)


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	if _carry:
		_draw_carried(ci, j)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	# aimed steeply up, the bow stands beside the head: then the cap goes over its limb, the arrow over both
	var up := j.weapon_dir(true).y < -0.45
	if not up:
		_draw_cap(ci, j)
	_draw_bow(ci, j, up)


func draw_world(ci: CanvasItem, p: Player) -> void:
	_draw_steady(ci)
	if _sk_sight > 0.0:
		_draw_sight(ci, p)


## On another main job: two feathered arrow ends over the back shoulder.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var sh := j.p[Rig.J_SH_B].lerp(j.p[Rig.J_HIP], 0.24)
	for k in 2:
		var a := sh + Vector2(1.0 - 5.0 * float(k), 1.0) * s
		var d := Vector2(-0.62 - 0.16 * float(k), -0.78 + 0.13 * float(k)).normalized()
		var n := Vector2(-d.y, d.x)
		var b := a + d * ((22.0 - 3.0 * float(k)) * s)
		Ink.stroke(ci, a, b, 4.6 * s, Pal.LIGHT)
		Ink.stroke(ci, a, b, 2.2 * s, Pal.DARK)
		for q: float in [-1.0, 1.0]:
			Ink.taper(ci, b - d * (8.0 * s), b + (n * q * 4.4 - d * 0.5) * s, 2.0 * s, 3.4 * s, Pal.ARCHER)


# ---- the bow --------------------------------------------------------------------------------------------------------

func _draw_bow(ci: CanvasItem, j: Rig.Joints, cap_over: bool = false) -> void:
	var s := j.s
	var g := j.hand(true)
	var d := j.weapon_dir(true)
	var hb := j.hand(false)
	var held := _str if win_shown < 0.0 else _win_str(win_shown)
	if open_shown >= 0.0:
		held = _open_str(open_shown)
	if held > 0.0:
		# with the string in the hand the bow turns to face the hand that draws it
		var pull := g - hb
		var pl := pull.length()
		if pl > 1.0:
			d = d.lerp(pull / pl, held * clampf((pl - 8.0 * s) / (12.0 * s), 0.0, 1.0)).normalized()
	var n := Vector2(d.y, -d.x)                      # up the stave
	var rest := g - d * (BRACE * s)
	var nock := rest.lerp(hb, held)
	if _twang > 0.0 and held <= 0.0:
		nock = rest + d * (sin(_twang * 150.0) * 34.0 * _twang * _twang * 10.0 * s * 0.3)
	var b := clampf(((g - nock).dot(d) / s - BRACE) / 36.0, -0.15, 1.2)
	var big := _dressed()
	var tip_len := LIMB
	if big:
		tip_len = lerpf(LIMB, LIMB_AW, clampf((G.t - _lit_t) / 0.12, 0.0, 1.0))
	var up := Vector2.ZERO
	var dn := Vector2.ZERO
	for side: float in [1.0, -1.0]:
		var e := _limb(ci, g, d, n * side, b, tip_len, s, big)
		if side > 0.0:
			up = e
		else:
			dn = e
	# the wrapped grip
	Ink.stroke(ci, g + n * (5.0 * s) + d * (1.6 * s), g - n * (5.0 * s) + d * (1.6 * s), 6.6 * s, Pal.DARK)
	Ink.stroke(ci, g + n * (4.0 * s) + d * (1.6 * s), g - n * (4.0 * s) + d * (1.6 * s), 3.0 * s, Pal.ARCHER)
	Ink.seg(ci, up, nock, 1.5 * s, Pal.DARK)
	Ink.seg(ci, nock, dn, 1.5 * s, Pal.DARK)
	if cap_over:
		_draw_cap(ci, j)
	if _arrow and (win_shown < 0.0 or held > 0.8) and (open_shown < 0.0 or open_shown >= OP_NOCK):
		var al := (g - nock)
		var ad := al.normalized() if held > 0.3 and al.length() > 9.0 * s else d
		_draw_arrow(ci, nock, ad, (ARROW_L + 10.0 * _gather) * s, s * (1.0 + 0.3 * _gather), _steady or _gather > 0.4 or _pl == null)


## One limb: thick at the grip, thin at the tip, the tip turned away from the archer. `b` = how far it is
## bent (0 strung at rest, 1 full draw). Returns the point the string is tied to.
func _limb(ci: CanvasItem, g: Vector2, d: Vector2, n: Vector2, b: float, tip_len: float, s: float, big: bool) -> Vector2:
	if _lb.size() != 9:
		_lb.resize(9)
	for q in 9:
		var u := float(q) / 8.0
		var w := pow(u, 1.6)
		var x := 2.2 - (14.6 + 10.5 * b) * w + (7.0 - 1.5 * b) * smoothstep(0.7, 1.0, u)
		var y := tip_len * u * (1.0 - 0.17 * b * u)
		_lb[q] = g + (d * x + n * y) * s
	Ink.path(ci, _lb, 7.4 * s, Pal.LIGHT, 5.0 * s, 9)
	Ink.path(ci, _lb, (6.0 if big else 4.8) * s, Pal.DARK, (3.4 if big else 2.3) * s, 9)
	if big:
		Ink.path(ci, _lb, 2.6 * s, Pal.ARCHER, 1.0 * s, 8, false)
	return _lb[7]


## An arrow from its nock `a` along `d`. `hot` = the head is filled with the accent (standing still, a great draw).
func _draw_arrow(ci: CanvasItem, a: Vector2, d: Vector2, length: float, k: float, hot: bool) -> void:
	var n := Vector2(-d.y, d.x)
	var tip := a + d * length
	var neck := tip - d * (9.0 * k)
	Ink.seg(ci, a, neck, 4.8 * k, Pal.LIGHT)
	Ink.stroke(ci, a, neck, 2.3 * k, Pal.DARK)
	for q: float in [-1.0, 1.0]:
		Ink.taper(ci, a + d * (9.5 * k), a + (n * q * 4.4 - d * 1.5) * k, 1.6 * k, 3.4 * k, Pal.ARCHER)
	Ink.form(ci, HEAD, neck - d * (1.0 * k), d * k, n * k, Pal.ARCHER if hot else Pal.LIGHT, Pal.DARK, 1.9 * k, Vector2(4.6, 0.0), 1)


func _draw_carried(ci: CanvasItem, j: Rig.Joints) -> void:
	var a := j.hand(false)
	var to := j.hand(true) - a
	var d := to.normalized() if to.length() > 6.0 else Vector2.RIGHT
	d = d.lerp(Vector2(0.5, -0.86), clampf(-a.x / (14.0 * j.s), 0.0, 1.0) * 0.6).normalized()
	_draw_arrow(ci, a - d * (4.0 * j.s), d, ARROW_L * j.s, j.s, _steady)


# ---- the cap ----------------------------------------------------------------------------------------------------------

func _draw_cap(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var hd := j.p[Rig.J_HEAD]
	var up := (hd - j.p[Rig.J_NECK]).normalized()
	var fw := Vector2(-up.y, up.x)
	var base := SkinLook.brow(hd + up * (j.head_r * 0.5), up * s, 2.4)
	var big := _dressed()
	# the feather is stuck in the band behind the ear: it goes first, the cap closes over its foot
	var foot := base + (fw * -5.0 + up * 6.0) * s
	var grow := 1.0
	if big:
		grow = 1.42 + 0.5 * maxf(0.0, 1.0 - (G.t - _lit_t) / 0.14)
	var lag := _tip_off
	var c1 := foot + (fw * -8.0 + up * 17.0) * (s * grow) + lag * 0.35
	var c2 := foot + (fw * -25.0 + up * 13.0) * (s * grow) + lag
	_plume(ci, foot, c1, c2, (6.6 if big else 5.6) * s, s)
	Ink.form(ci, CAP, base, fw * s, up * s, Pal.ARCHER, Pal.DARK, 2.6 * s, Vector2(0.0, 2.0), 1)
	# the fold of the brim
	Ink.bow(ci, base + (fw * -13.0 + up * 0.6) * s, base + (fw * -1.0 + up * 2.6) * s, base + (fw * 10.5 + up * 0.3) * s, 1.8 * s, Pal.DARK)


## A feather along the curve a → c1 → c2: ink first, then its pale vane inside, then the quill.
func _plume(ci: CanvasItem, a: Vector2, c1: Vector2, c2: Vector2, w: float, s: float) -> void:
	for pass_i in 2:
		var add := 3.4 * s if pass_i == 0 else 0.0
		var col := Pal.DARK if pass_i == 0 else Pal.LIGHT
		var prev := a
		var pw := 1.2 * s + add
		for q in range(1, 8):
			var u := float(q) / 7.0
			var at := a.lerp(c1, u).lerp(c1.lerp(c2, u), u)
			var wd := w * 2.0 * sin(PI * pow(u, 0.8) * 0.96) * 0.62 + add + 0.5 * s
			Ink.taper(ci, prev, at, pw, wd, col)
			prev = at
			pw = wd
	Ink.bow(ci, a, a.lerp(c1, 0.86), a.lerp(c1, 0.8).lerp(c1.lerp(c2, 0.8), 0.8), 1.7 * s, Pal.ARCHER, 1.0 * s, 7)


# ---- 자리 잡기, drawn ----------------------------------------------------------------------------------------------------

## The ground scraped round his feet: a long stroke and a short one that close in while the hero stands, snap shut when the
## ground is taken, and fly apart with the first step. Dry until then; once it is his they are wet and two feathers lie there.
func _draw_steady(ci: CanvasItem) -> void:
	var k := 0.0                      # 0 = wide open, 1 = closed
	if _steady:
		k = 1.0 + 0.22 * (_snap_t / 0.12)
	elif _break_t > 0.0:
		var u := 1.0 - _break_t / 0.12
		k = 1.0 - 0.9 * u
	elif _stand_t > 0.06 and (_pl == null or _pl.acting() or not _legacy_mode):
		var q := clampf(_stand_t / _steady_need(), 0.0, 1.0)
		k = q * q
	else:
		return
	if G.world == null or G.world.enemies.is_empty():
		return
	var rx := lerpf(56.0, 31.0, minf(k, 1.0)) - 7.0 * maxf(k - 1.0, 0.0) * 4.0
	Brush.stamp(ci, A_STEADY, int(G.t * 7.0) % 2 if _steady else 2, 0, Vector2.ZERO, Vector2(rx, 0.0), Vector2(0.0, rx), Pal.ARCHER)


## The sight line of the great draw: short strokes running out along the line the arrow will take.
func _draw_sight(ci: CanvasItem, p: Player) -> void:
	var d := p.aim
	var o := p.to_world(p.j.hand(true)) - p.position      # from the bow, sinking the way the arrow will
	var gap := 40.0
	var far := 760.0 * Mx.ease(Mx.E.OUT_CUBIC, _sk_sight)
	var x := 74.0 + fposmod(G.t * 190.0, gap)
	var w := 9.0 + 4.0 * _gather
	while x < far:
		var l := 17.0 + 8.0 * _gather
		var h := o.lerp(Arrows.CHEST, smoothstep(0.0, Arrows.SINK_T * SK_SPEED, x))
		Brush.line(ci, A_SIGHT, posmod(int(roundf((x - G.t * 190.0) / gap)), 3), 0, h + d * x, h + d * (x + l), w, Pal.ARCHER)
		x += gap


# ---- effects: one function per moment -------------------------------------------------------------------------

func _draw_flying(ci: CanvasItem, i: int, at: Vector2) -> void:
	var node := _node_ref
	var d := node.dir[i]
	var k := node.kind[i]
	var fl := node.flown[i]
	if k == K_SKILL or k == K_SUB:
		# the great arrow drags a feather behind it as long as a man, the wind tearing at it
		var tail := clampf(fl - 34.0, 1.0, 300.0)      # it starts ahead of the bow: never over the hero
		Brush.line(ci, A_WAKE, int(fl / 60.0) % 3, 0, at - d * (tail + 40.0), at - d * 34.0, 62.0 * minf(1.0, 0.3 + tail / 150.0), Pal.ARCHER)
		_draw_arrow(ci, at - d * 62.0, d, 104.0, 2.3, true)
		return
	var hot := node.flags[i] & F_STEADY != 0
	var big := k == K_B3 and node.flags[i] & F_SIDE == 0
	var sc := 1.32 if big else 1.08
	var tl := minf(fl, 92.0 if big else (74.0 if hot else 44.0))
	if tl > 6.0:
		Brush.line(ci, A_TRAIL, int(fl / 50.0) % 3, 0, at - d * (tl + 24.0), at - d * 14.0, 28.0 if big else (20.0 if hot else 13.0), Pal.ARCHER)
	_draw_arrow(ci, at - d * (24.0 * sc), d, 46.0 * sc, sc, hot or big)


## The string lets go: it sings, and two flicks come off the ends of the bow.
func _fx_loose(at: Vector2, d: Vector2, big: bool) -> void:
	G.fx.play(A_LOOSE, at, d, 42.0 if big else 31.0, 0.15 if big else 0.1, {"col": Pal.ARCHER, "flip": G.rng_fx.randf() < 0.5})


## An arrow came out of the far side of its second, third ... body: longer and thicker each time.
func _fx_through(at: Vector2, d: Vector2, n: int) -> void:
	var k := float(mini(n, PIERCE_MAX))
	G.fx.play_line(A_THROUGH, at + d * 8.0, at + d * (52.0 + 13.0 * k), 21.0 + 3.5 * k, 0.13, {"col": Pal.ARCHER})


## The great arrow leaves: the air parts ahead of the bow, and feathers fly.
func _fx_great(p: Player, at: Vector2, d: Vector2, i: int) -> void:
	var fx := G.fx
	# everything opens AHEAD of the bow: the hero stays clear to read
	fx.play(A_BURST, at + d * 34.0, d, 62.0, 0.3, {"col": Pal.ARCHER, "flip": (i % 2 == 0) == (d.x >= 0.0)})
	fx.dust(p.position - Vector2(d.x, 0.0) * 14.0, 5, 170.0)
	fx.shake(0.5)
	fx.kick(-d, 7.0)
	fx.zoom_punch(0.04)


## BUILD ONCE: a leaf along +x, `l` long and ±`w` wide, fattest where `skew` puts it.
static func _leaf(l: float, w: float, skew: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in n:
		var u := float(q) / float(n)
		out.append(Vector2(u * l, w * sin(PI * pow(u, skew))))
	for q in n:
		var u := 1.0 - float(q) / float(n)
		out.append(Vector2(u * l, -w * sin(PI * pow(u, skew))))
	return out
