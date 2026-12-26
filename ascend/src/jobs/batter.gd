extends Job
## 야구선수 — a cap and a bat: whatever comes at him goes back.
##
## Basic: a flat swing, the bat brought down from over the other shoulder, and a ball: he throws it up,
## lifts the front leg and hits it with the whole body. The ball flies on and jumps to one more enemy.
## Trait 받아치기: a stone or a shell that is inside his swing when it lands flies back at the nearest
## enemy. With nobody in reach he swings at a shot that is coming at him by himself, so the trait works on
## the way in too. Skill 홈런: a long wind-up on one leg (hits hurt less), one huge swing; ordinary enemies
## fly off it like balls and hurt everybody they fly into.
## Awakening 홈런왕: a bigger bat, and five balls leave with the home run.
##
## The three drawings are in batter_look.gd.
##
## HOW THE MOVES ARE KEYED. Keys.k(): the arms as [upper arm, elbow, held item], the bat's angle ABSOLUTE
## (0 = down, 90 = forward, 180 = up, -90 = back). The front arm carries the bat. THE BACK HAND IS ON THE BAT
## whenever its own "item" stands at 0, and free at 90 (it throws the ball, it swings with the run): on_bat()
## puts it there on the drawn joints, so both hands stay on the handle in every in-between.
## The bat may go all the way round over his head: _unwind() takes the full turn out between two moves.

const Look := preload("res://src/jobs/batter_look.gd")

# --- trait: 받아치기 ---
const BACK_MULT := 1.0
const BACK_T := 0.10              # s after the bat has landed in which it still meets a shot
const BACK_SPEED := 900.0
const BACK_RANGE := 640.0
const BACK_WIDE := 22.0           # deg: the swing is this much wider for a shot than for a body
const SHELL_H := 175.0            # a falling shell is in reach of the bat from this height down
const SWAT_LEAD := 58.0           # he swings so that the bat meets the shot this far ahead of him

# --- basics ---
const DUR: Array[float] = [0.46, 0.45, 0.58]
const STRIKE: Array[float] = [0.36, 0.35, 0.50]
const REACH: Array[float] = [102.0, 102.0, 106.0]
const HALF: Array[float] = [80.0, 68.0, 76.0]
const MULT: Array[float] = [0.8, 0.8, 1.2]
const KNOCK: Array[float] = [46.0, 30.0, 90.0]
const TOSS_T := 0.19              # the ball leaves his hand

# --- the ball ---
const BALL_MULT := 0.9
const BALL_RANGE := 380.0
const BALL_SPEED := 980.0
const BALL_R := 11.0
const BALL_JUMP := 220.0          # px to the next body it jumps to
const BALL_JUMP_SPEED := 760.0

# --- skill ---
const HR_DUR := 1.05
const HR_T := 0.43                # the bat lands (0.45 s)
const HR_REACH := 135.0
const HR_HALF := 88.0
const HR_MULT := 4.0
const HR_GUARD := 0.4             # part of a hit taken away while he winds up
const FLY := 260.0                # px an ordinary body flies
const FLY_ELITE := 1.0 / 3.0
const FLY_MULT := 1.0             # what a flying body does to those it flies into
const FLY_DEAD := 200.0           # ... one that the bat has killed flies this far
const FLY_PAD := 6.0
const FLY_STUN := 0.7             # s until it is on its feet again

# --- awakened ---
const AW_REACH := 1.2
const AW_BAT := 1.15              # x what the bat itself does (basics and the home run)
const FAN: Array[float] = [-34.0, -17.0, 0.0, 17.0, 34.0]
const FAN_MULT := 0.8
const FAN_JUMPS := 1             # each of them jumps to one more body, like his own ball
const AW_CD := 7.0

const CINE_DUR := 1.6
const CINE_T_POINT := 0.09
const CINE_T_GROW := 0.29
const CINE_T_TOSS := 0.50
const CINE_T_HIT := 0.70

# --- job-only augments ---
const TR_STUN := 0.4
const TR_FAR := 0.4
const TR_FAR_DMG := 0.25
const TR_BACK := 2.0
const TR_GUARD := 0.7
const TR_TIP := 0.15
const TR_TIP_FROM := 0.65         # x the reach, to the middle of the body
const TR_CRASH := 0.5
const TR_STREAK := 0.10
const TR_STREAK_T := 3.0

# --- handed down to another job ---
const LEG_BACK_MULT := 0.6
const LEG_BACK_R := 95.0
const LEG_BACK_T := 0.12
const LEG_BALL_EVERY := 4
const LEG_BALL_MULT := 0.8
const LEG_HR_MULT := 2.8
const LEG_HR_CD := 12.0
const LEG_HR_DUR := 0.86
const LEG_HR_T := 0.44

## The stance of a batter: both hands at the back shoulder, the bat up behind him, the knees soft.
const BT0: Array[float] = [-119.0, 101.0, -152.0]
const ON: Array[float] = [-60.0, 40.0, 0.0]      # the back hand is on the bat (see on_bat)
## ... and the same stance after a swing that went all the way over his head.
const BT1: Array[float] = [241.0, 101.0, 208.0]

static var STANCE_B: PackedFloat32Array = Rig.pose(Keys.arms(BT0, ON, {
	"torso": 5, "spine": 5, "head": -2, "legF": 25, "kneeF": 18, "legB": -21, "kneeB": 14, "twist": -2,
}))
static var RUN_B: Dictionary = Rig.run_style({"lean": 14.0, "arm_swing": 40.0, "elbow": 60.0, "knee": 64.0, "bob": 3.4, "sink": 2.4,
	"sq": 0.03, "cycle_px": TAU / Player.RUN_PHASE_PER_PX})

## The win gesture: the bat falls off his shoulder, comes up at the end of a long arm and points at the far wall:
## that is where the next one goes. It falls back onto the shoulder the way it came: never past his face.
const W_POINT := 0.38
static var C_WIN: Array = Rig.clip(STANCE_B, [
	{"t": 0.0, "p": {}},
	Keys.k(0.11, [-122, 92, -160], ON, {"torso": 0, "spine": -2, "twist": -4, "squash": -0.05, "rootX": -2, "head": 5, "legF": 26, "kneeF": 18, "legB": -19, "kneeB": 20}, "out_quad"),
	Keys.k(0.23, [-58, 54, -56], [-60, 60, 60], {"torso": 5, "spine": 4, "twist": -1, "squash": -0.03, "rootX": 0, "head": 2, "legF": 27, "kneeF": 18, "legB": -20, "kneeB": 12}, "in_quad"),
	Keys.k(0.30, [26, 20, 24], [-60, 84, 90], {"torso": 3, "spine": 0, "twist": 3, "squash": 0.0, "rootX": 1, "head": 0, "legF": 26, "kneeF": 10, "legB": -19, "kneeB": 6}, "linear"),
	Keys.k(W_POINT, [96, 4, 118], [-58, 110, 90], {"torso": -9, "spine": -8, "twist": 5, "squash": 0.05, "rootX": 0, "head": -4, "legF": 22, "kneeF": 2, "legB": -19, "kneeB": 3}, "out_quad"),
	Keys.k(0.47, [91, 5, 108], [-58, 112, 90], {"torso": -6, "spine": -5, "twist": 5, "squash": 0.0, "rootX": 0, "head": -6, "legF": 23, "kneeF": 4, "legB": -19, "kneeB": 3}, "in_out_sine"),
	Keys.k(0.76, [92, 5, 110], [-58, 112, 90], {"torso": -7, "spine": -5, "twist": 5, "squash": 0.0, "rootX": 0, "head": -8, "legF": 23, "kneeF": 4, "legB": -19, "kneeB": 3}),
	Keys.k(0.84, [44, 14, 46], [-60, 92, 90], {"torso": -1, "spine": -1, "twist": 3, "squash": 0.0, "rootX": 0, "head": -2, "legF": 25, "kneeF": 8, "legB": -19, "kneeB": 4}, "in_quad"),
	Keys.k(0.905, [-38, 40, -42], [-60, 66, 40], {"torso": 3, "spine": 2, "twist": 0, "squash": -0.03, "rootX": 0, "head": 0, "legF": 25, "kneeF": 16, "legB": -20, "kneeB": 11}, "linear"),
	{"t": 1.0, "p": {}, "e": "out_quad"},
], {"lag": {"head": 0.03}})

## 1. The flat swing: the weight goes back, the hips go first, the bat comes round level.
static var C_FLAT: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [-114, 88, -140], ON, {"torso": -5, "spine": -5, "twist": -4, "squash": -0.05, "rootX": -4, "head": 4, "legF": 31, "kneeF": 8, "legB": -18, "kneeB": 24}),
	Keys.k(0.15, [-106, 62, -120], ON, {"torso": -13, "spine": -12, "twist": -7, "hips": 3, "squash": -0.11, "rootX": -9, "head": 10, "legF": 40, "kneeF": 6, "legB": -13, "kneeB": 40}, "out_quad"),
	Keys.k(0.275, [-103, 54, -110], ON, {"torso": -17, "spine": -14, "twist": -8, "hips": 4, "squash": -0.13, "rootX": -11, "head": 13, "legF": 42, "kneeF": 6, "legB": -12, "kneeB": 44}),
	Keys.k(0.305, [-62, 66, -100], ON, {"torso": 6, "spine": -4, "twist": 0, "squash": -0.09, "rootX": 6, "head": 2, "legF": 64, "kneeF": 60, "legB": -28, "kneeB": 8}, "in_quad"),
	Keys.k(0.36, [84, 2, 90], ON, {"torso": 29, "spine": 15, "twist": 10, "hips": -5, "squash": -0.09, "rootX": 14, "head": -16, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.12}, "in_cubic", 1),
	Keys.k(0.44, [95, 4, 110], ON, {"torso": 30, "spine": 15, "twist": 11, "hips": -5, "squash": -0.10, "rootX": 14, "head": -16, "legF": 60, "kneeF": 44, "legB": -46, "kneeB": 0, "strAF": 0.06}, "linear", 1),
	Keys.k(0.57, [122, 30, 168], ON, {"torso": 14, "spine": 4, "twist": 8, "hips": -2, "squash": -0.02, "rootX": 9, "head": -5, "legF": 50, "kneeF": 44, "legB": -37, "kneeB": 0}, "out_back"),
	Keys.k(0.66, [138, 26, 182], ON, {"torso": 9, "spine": 0, "twist": 6, "squash": 0.02, "rootX": 7, "head": -2, "legF": 45, "kneeF": 40, "legB": -33, "kneeB": 0}, "in_out_sine"),
	Keys.k(0.77, [184, 8, 204], ON, {"torso": 0, "spine": -5, "twist": 2, "squash": 0.04, "rootX": 4, "head": 3, "legF": 37, "kneeF": 30, "legB": -27, "kneeB": 3}, "in_out_sine"),
	Keys.k(0.87, [212, 46, 214], ON, {"torso": 1, "spine": -2, "twist": 0, "squash": 0.0, "rootX": 3, "head": 2, "legF": 31, "kneeF": 24, "legB": -24, "kneeB": 8}, "in_out_sine"),
	Keys.k(1.0, BT1, ON, {"torso": 6, "rootX": 1}, "settle"),
], {"lag": {"head": 0.03}})

## 2. Back the other way: the bat lies over the other shoulder and comes straight down out of a stretch.
static var C_DOWN: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [152, 44, 218], ON, {"torso": -3, "spine": -6, "twist": 3, "squash": 0.04, "rootX": -2, "head": 4, "legF": 30, "kneeF": 14, "legB": -19, "kneeB": 14}),
	Keys.k(0.15, [188, 52, 256], ON, {"torso": -16, "spine": -15, "twist": -6, "hips": 3, "squash": 0.09, "rootX": -7, "head": 9, "legF": 32, "kneeF": 6, "legB": -16, "kneeB": 26}, "out_quad"),
	Keys.k(0.265, [198, 54, 268], ON, {"torso": -20, "spine": -18, "twist": -7, "hips": 4, "squash": 0.09, "rootX": -9, "head": 12, "legF": 33, "kneeF": 6, "legB": -15, "kneeB": 30}),
	Keys.k(0.30, [172, 40, 238], ON, {"torso": 10, "spine": -4, "twist": 1, "squash": 0.0, "rootX": 7, "head": 0, "legF": 62, "kneeF": 64, "legB": -27, "kneeB": 8}, "in_quad"),
	Keys.k(0.35, [50, 4, 50], ON, {"torso": 46, "spine": 26, "twist": 10, "hips": -5, "squash": -0.17, "rootX": 13, "head": -24, "legF": 62, "kneeF": 72, "legB": -48, "kneeB": 0, "strAF": 0.12}, "in_cubic", 1),
	Keys.k(0.43, [44, 6, 42], ON, {"torso": 48, "spine": 27, "twist": 10, "hips": -5, "squash": -0.18, "rootX": 13, "head": -24, "legF": 62, "kneeF": 73, "legB": -48, "kneeB": 0, "strAF": 0.06}, "linear", 1),
	Keys.k(0.56, [22, 34, 16], ON, {"torso": 28, "spine": 14, "twist": 6, "hips": -2, "squash": -0.06, "rootX": 9, "head": -10, "legF": 52, "kneeF": 52, "legB": -38, "kneeB": 0}, "out_back"),
	Keys.k(0.76, [-58, 78, -84], ON, {"torso": 10, "spine": 6, "twist": 1, "squash": -0.04, "rootX": 4, "head": -2, "legF": 38, "kneeF": 34, "legB": -29, "kneeB": 2}, "in_out_quad"),
	Keys.k(1.0, BT0, ON, {"torso": 6, "rootX": 1}, "settle"),
], {"lag": {"head": 0.03}})

## 3. The ball: up it goes, the front leg comes up under him, and he steps into it.
static var C_BALL: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [-116, 98, -150], [22, 66, 90], {"torso": 8, "spine": 8, "squash": -0.06, "head": -2, "legF": 28, "kneeF": 22, "legB": -23, "kneeB": 18}),
	Keys.k(0.10, [-114, 96, -146], [2, 66, 90], {"torso": 14, "spine": 12, "squash": -0.13, "rootX": 2, "head": 0, "legF": 36, "kneeF": 40, "legB": -29, "kneeB": 24}, "out_quad"),
	Keys.k(TOSS_T, [-120, 104, -156], [112, 32, 90], {"torso": -5, "spine": -7, "twist": -3, "squash": 0.10, "rootX": -1, "head": 6, "legF": 23, "kneeF": 6, "legB": -20, "kneeB": 6, "strAB": 0.08}, "in_quad"),
	Keys.k(0.31, [-114, 82, -138], ON, {"torso": -13, "spine": -11, "twist": -6, "hips": 4, "squash": 0.03, "rootX": -7, "head": 10, "legF": 74, "kneeF": 98, "legB": -8, "kneeB": 12}, "out_quad"),
	Keys.k(0.41, [-107, 62, -120], ON, {"torso": -18, "spine": -15, "twist": -8, "hips": 5, "squash": -0.05, "rootX": -10, "head": 13, "legF": 80, "kneeF": 104, "legB": -10, "kneeB": 24}, "in_out_sine"),
	Keys.k(0.45, [-66, 66, -106], ON, {"torso": 2, "spine": -8, "twist": 0, "squash": -0.06, "rootX": 6, "head": 4, "legF": 54, "kneeF": 22, "legB": -28, "kneeB": 14}, "in_quad"),
	Keys.k(0.50, [90, 0, 100], ON, {"torso": 20, "spine": 6, "twist": 12, "hips": -6, "squash": -0.02, "rootX": 15, "head": -9, "legF": 46, "kneeF": 14, "legB": -45, "kneeB": 12, "strAF": 0.16}, "in_cubic", 1),
	Keys.k(0.57, [108, 4, 128], ON, {"torso": 16, "spine": 2, "twist": 12, "hips": -6, "squash": 0.0, "rootX": 15, "head": -7, "legF": 45, "kneeF": 13, "legB": -45, "kneeB": 14, "strAF": 0.08}, "linear", 1),
	Keys.k(0.68, [170, 48, 244], ON, {"torso": -8, "spine": -14, "twist": 9, "hips": -4, "squash": 0.09, "rootX": 11, "head": 2, "legF": 26, "kneeF": 2, "legB": -34, "kneeB": 26}, "out_back"),
	Keys.k(0.80, [176, 54, 250], ON, {"torso": -9, "spine": -13, "twist": 8, "hips": -3, "squash": 0.06, "rootX": 9, "head": 3, "legF": 26, "kneeF": 4, "legB": -31, "kneeB": 24}),
	Keys.k(0.87, [190, 10, 226], ON, {"torso": -5, "spine": -7, "twist": 4, "squash": 0.05, "rootX": 6, "head": 3, "legF": 26, "kneeF": 9, "legB": -28, "kneeB": 22}, "in_out_sine"),
	Keys.k(0.935, [216, 44, 216], ON, {"torso": 0, "spine": -2, "twist": 1, "squash": 0.01, "rootX": 3, "head": 2, "legF": 26, "kneeF": 15, "legB": -23, "kneeB": 17}, "in_out_sine"),
	Keys.k(1.0, BT1, ON, {"torso": 4, "rootX": 1}, "in_out_quad"),
], {"lag": {"head": 0.03}})

## 홈런: the knee comes up to his chest, he leans away from it on one leg, waits, and lets all of it go.
## (No limb smear on the big swings: the arm travels so far that it would hang under his hands like a fang.)
static var C_HR: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [-116, 98, -148], ON, {"torso": 10, "spine": 8, "squash": -0.12, "head": -2, "legF": 34, "kneeF": 38, "legB": -28, "kneeB": 26}),
	Keys.k(0.06, [-120, 106, -164], ON, {"torso": -2, "spine": -2, "squash": 0.08, "rootX": -1, "head": 4, "legF": 34, "kneeF": 32, "legB": -14, "kneeB": 6}, "out_quad"),
	Keys.k(0.17, [-113, 76, -130], ON, {"torso": -14, "spine": -13, "twist": -8, "hips": 5, "squash": 0.04, "rootX": -9, "head": 11, "legF": 90, "kneeF": 114, "legB": -5, "kneeB": 8}, "out_back"),
	Keys.k(0.36, [-105, 56, -108], ON, {"torso": -24, "spine": -20, "twist": -10, "hips": 6, "squash": -0.06, "rootX": -15, "head": 17, "legF": 98, "kneeF": 120, "legB": -9, "kneeB": 26}, "in_out_sine"),
	Keys.k(0.385, [-103, 52, -102], ON, {"torso": -26, "spine": -21, "twist": -10, "hips": 6, "squash": -0.09, "rootX": -16, "head": 18, "legF": 98, "kneeF": 120, "legB": -9, "kneeB": 30}),
	Keys.k(0.405, [-60, 66, -98], ON, {"torso": 4, "spine": -10, "twist": 0, "squash": -0.10, "rootX": 8, "head": 6, "legF": 62, "kneeF": 26, "legB": -32, "kneeB": 12}, "in_quad"),
	Keys.k(HR_T, [88, 0, 94], ON, {"torso": 32, "spine": 14, "twist": 14, "hips": -7, "squash": -0.11, "rootX": 22, "head": -17, "legF": 62, "kneeF": 40, "legB": -52, "kneeB": 0, "strAF": 0.2}, "in_cubic"),
	Keys.k(0.52, [104, 2, 118], ON, {"torso": 29, "spine": 11, "twist": 14, "hips": -7, "squash": -0.10, "rootX": 22, "head": -15, "legF": 62, "kneeF": 40, "legB": -52, "kneeB": 0, "strAF": 0.12}, "linear"),
	Keys.k(0.63, [174, 50, 250], ON, {"torso": -12, "spine": -18, "twist": 10, "hips": -4, "squash": 0.12, "rootX": 15, "head": 3, "legF": 30, "kneeF": 2, "legB": -38, "kneeB": 28}, "out_back"),
	Keys.k(0.82, [182, 58, 258], ON, {"torso": -13, "spine": -17, "twist": 9, "hips": -3, "squash": 0.08, "rootX": 13, "head": 5, "legF": 30, "kneeF": 4, "legB": -35, "kneeB": 26}),
	Keys.k(0.885, [192, 10, 228], ON, {"torso": -7, "spine": -9, "twist": 5, "squash": 0.06, "rootX": 8, "head": 4, "legF": 28, "kneeF": 9, "legB": -30, "kneeB": 22}, "in_out_sine"),
	Keys.k(0.945, [217, 46, 216], ON, {"torso": 0, "spine": -3, "twist": 2, "squash": 0.01, "rootX": 4, "head": 3, "legF": 27, "kneeF": 15, "legB": -25, "kneeB": 17}, "in_out_sine"),
	Keys.k(1.0, BT1, ON, {"torso": 4, "rootX": 1}, "in_out_quad"),
], {"lag": {"head": 0.02}})

## The awakening. He points the bat at the sky (it grows in his hand), throws a ball up and hits it out.
static var C_CINE: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [40, 40, 60], [-20, 60, 90], {"torso": 8, "spine": 6, "squash": -0.08, "legF": 30, "kneeF": 26, "legB": -24, "kneeB": 20}),
	Keys.k(CINE_T_POINT, [128, 4, 134], [-46, 92, 90], {"torso": -5, "spine": -6, "twist": 5, "squash": 0.07, "head": -2, "legF": 22, "kneeF": 2, "legB": -24, "kneeB": 2, "strAF": 0.08}, "out_back"),
	Keys.k(CINE_T_GROW - 0.02, [130, 4, 136], [-46, 92, 90], {"torso": -6, "spine": -7, "twist": 5, "squash": 0.04, "head": -3, "legF": 22, "kneeF": 4, "legB": -24, "kneeB": 2}),
	Keys.k(CINE_T_GROW + 0.02, [124, 18, 150], [-40, 96, 90], {"torso": -13, "spine": -10, "twist": 4, "squash": -0.10, "rootX": -5, "head": 4, "legF": 34, "kneeF": 16, "legB": -18, "kneeB": 24}, "out_back"),
	Keys.k(0.36, [130, 6, 138], [-40, 90, 90], {"torso": -5, "spine": -6, "twist": 5, "squash": 0.05, "head": -3, "legF": 23, "kneeF": 4, "legB": -24, "kneeB": 2}, "in_out_quad"),
	Keys.k(0.44, [243, 98, 212], [6, 66, 90], {"torso": 13, "spine": 12, "squash": -0.13, "rootX": 2, "head": 0, "legF": 36, "kneeF": 40, "legB": -29, "kneeB": 24}, "in_out_quad"),
	Keys.k(CINE_T_TOSS, [240, 104, 204], [114, 32, 90], {"torso": -6, "spine": -8, "twist": -3, "squash": 0.11, "rootX": -1, "head": 6, "legF": 23, "kneeF": 6, "legB": -20, "kneeB": 6, "strAB": 0.08}, "in_quad"),
	Keys.k(0.58, [247, 76, 230], ON, {"torso": -14, "spine": -13, "twist": -8, "hips": 5, "squash": 0.04, "rootX": -9, "head": 11, "legF": 90, "kneeF": 114, "legB": -5, "kneeB": 8}, "out_back"),
	Keys.k(0.665, [255, 56, 252], ON, {"torso": -24, "spine": -20, "twist": -10, "hips": 6, "squash": -0.06, "rootX": -15, "head": 17, "legF": 98, "kneeF": 120, "legB": -9, "kneeB": 26}, "in_out_sine"),
	Keys.k(0.683, [298, 46, 266], ON, {"torso": 4, "spine": -10, "twist": 0, "squash": -0.10, "rootX": 8, "head": 6, "legF": 62, "kneeF": 26, "legB": -32, "kneeB": 12}, "in_quad"),
	Keys.k(CINE_T_HIT, [452, 0, 464], ON, {"torso": 24, "spine": 8, "twist": 14, "hips": -7, "squash": -0.06, "rootX": 20, "head": -12, "legF": 56, "kneeF": 30, "legB": -50, "kneeB": 4, "strAF": 0.2}, "in_cubic"),
	Keys.k(0.755, [470, 2, 490], ON, {"torso": 20, "spine": 4, "twist": 14, "hips": -7, "squash": -0.04, "rootX": 20, "head": -11, "legF": 56, "kneeF": 30, "legB": -50, "kneeB": 6, "strAF": 0.12}, "linear"),
	Keys.k(0.82, [536, 52, 612], ON, {"torso": -12, "spine": -18, "twist": 10, "hips": -4, "squash": 0.12, "rootX": 15, "head": 2, "legF": 30, "kneeF": 2, "legB": -38, "kneeB": 28}, "out_back"),
	Keys.k(0.90, [540, 56, 616], ON, {"torso": -12, "spine": -17, "twist": 9, "hips": -3, "squash": 0.08, "rootX": 13, "head": 4, "legF": 30, "kneeF": 4, "legB": -35, "kneeB": 26}),
	Keys.k(0.935, [552, 10, 588], ON, {"torso": -6, "spine": -8, "twist": 5, "squash": 0.06, "rootX": 8, "head": 3, "legF": 28, "kneeF": 9, "legB": -30, "kneeB": 22}, "in_out_sine"),
	Keys.k(0.968, [577, 46, 576], ON, {"torso": 0, "spine": -3, "twist": 2, "squash": 0.01, "rootX": 4, "head": 2, "legF": 27, "kneeF": 15, "legB": -25, "kneeB": 17}, "in_out_sine"),
	Keys.k(1.0, [601, 101, 568], ON, {}, "in_out_quad"),
])

## The colour of his reach ring and hits (Player.job_accent).
var accent: Color = Pal.BATTER

var _acts: Array[Dictionary] = []
var _act_swat: Dictionary = {}
var _act_hr: Dictionary = {}
var _look_awake: bool = false

# the swing that meets shots: open for a moment from the frame the bat lands
var _back_until: float = -1.0
var _back_r: float = 0.0
var _back_half: float = PI
var _back_mult: float = BACK_MULT
# bodies in flight after a home run
var _fly: Array[Dictionary] = []
var _fly_seen: Dictionary = {}
var _fly_mult: float = FLY_MULT
# the combo that connects (전용: 세 번 다 맞히기)
var _landed: int = 0
# the ball he throws up himself: where it left his hand (figure space)
var _toss_from: Vector2 = Vector2.ZERO
var _grow: float = 0.0            # 1 -> 0 while the bat pops to its new size

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_n: int = 0
## Last frame the big bat of the handed-down home run was drawn. Static: the small bat on the back is drawn by
## another instance of this job.
static var _leg_bat_frame := -10
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"batter"
	name = "야구선수"
	title = "뭐든 치는 타자"
	tags = "근접 / 반격 / 쉬움"
	tagline = "날아오는 건 다 방망이로 받아친다."
	glyph = "야"
	base_stats = {"max_hp": 140.0, "atk": 10.6, "aspd": 1.0, "move": 256.0, "def": 0.3, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "홈런"
	skill_icon = &"batter_homer"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 160.0
	engage_range = 120.0
	stance = STANCE_B
	run_style = RUN_B
	awaken_name = "홈런왕"
	awaken_title = "야구선수 각성"
	awaken_tagline = "방망이가 커지고, 홈런에 공까지 같이 날아간다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"batter_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_FLAT, "move": 0.75, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.55, "aim_back": 0.0, "strike_t": STRIKE[0], "lunge": {"from": 0.285, "to": STRIKE[0] - 0.01, "dist": 34.0, "stop": 72.0},
			"on_start": _move_start, "on_end": _move_end,
			"events": [{"t": STRIKE[0] - 0.05, "fn": _snd_swing}, {"t": STRIKE[0], "fn": _flat_hit}],
		},
		{
			"id": &"batter_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_DOWN, "move": 0.75, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.55, "aim_back": 0.0, "strike_t": STRIKE[1], "lunge": {"from": 0.27, "to": STRIKE[1] - 0.01, "dist": 24.0, "stop": 72.0},
			"on_start": _move_start, "on_end": _move_end,
			"events": [{"t": STRIKE[1] - 0.05, "fn": _snd_swing}, {"t": STRIKE[1], "fn": _down_hit}],
		},
		{
			"id": &"batter_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_BALL, "move": 0.75, "cancel": 0.76, "blend": 0.034,
			"aim_pose": 0.45, "aim_back": 0.0, "strike_t": STRIKE[2], "lunge": {"from": 0.44, "to": STRIKE[2] - 0.01, "dist": 30.0, "stop": 74.0},
			"on_start": _move_start, "on_end": _move_end,
			"events": [{"t": TOSS_T - 0.02, "fn": _toss}, {"t": STRIKE[2] - 0.05, "fn": _snd_big}, {"t": STRIKE[2], "fn": _ball_swing}],
		},
	]
	# the flat swing at a shot that is coming in while nobody stands close: he turns to the shot, not to a body
	_act_swat = _acts[0].duplicate()
	_act_swat.erase("lunge")
	_act_swat["aim"] = "keep"
	_act_swat["aim_track"] = false
	_act_hr = {
		"id": &"batter_hr", "kind": &"skill", "dur": HR_DUR, "aspd": false, "clip": C_HR, "move": 0.0, "aim_range": 230.0, "aim_pose": 0.35, "aim_back": 0.0,
		"armor": [0.0, 0.56], "cancel": 0.74, "blend": 0.034, "lunge": {"from": 0.39, "to": HR_T - 0.005, "dist": 40.0, "stop": 44.0},
		"on_start": _hr_start, "on_end": _move_end,
		"events": [{"t": 0.33, "fn": _fx_hr_set}, {"t": HR_T - 0.03, "fn": _snd_big}, {"t": HR_T, "fn": _hr_hit}],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_back_until = -1.0
	_fly.clear()
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"stage_start", _on_stage, &"job")


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_hr


func update(p: Player, dt: float) -> void:
	_tick_job(p, dt)
	if not p.acting():
		_watch_shots(p)


func _tick_job(p: Player, dt: float) -> void:
	_grow = maxf(0.0, _grow - dt / 0.3)
	if G.t < _back_until:
		_hit_back(p)
	if not _fly.is_empty():
		_tick_fly(p, dt)


func _on_stage(_stage: int) -> void:
	_fly.clear()
	_back_until = -1.0


func win_clip() -> Dictionary:
	return win(&"batter_win", C_WIN, 0.75, [W_POINT, 0.76], {
		"on_start": _move_start, "on_end": _move_end, "events": [{"t": 0.27, "fn": _win_point}]})


func _win_point(_p: Player) -> void:
	Sfx.play(&"swing_2", 0.35, 1.1)


## He weighs the bat in his hands: now and then its end draws two small circles behind him, and the heel of
## the front foot taps the floor with it.
func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var u := fposmod(time + 1.2, 3.6) / 1.1
	if u < 1.0:
		var k := sin(u * PI)
		out[Rig.WEAPON_F] += 13.0 * k * sin(u * TAU * 2.0)
		out[Rig.ELBOW_F] += 6.0 * k * cos(u * TAU * 2.0)
		out[Rig.TORSO] -= 2.5 * k
		out[Rig.KNEE_F] += 7.0 * k * absf(sin(u * TAU))
	_on(out)


func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase, run_style)
	# one hand carries the bat on his shoulder and only rides the steps, the other arm swings with the legs
	var s1 := sin(phase)
	var s2 := sin(phase * 2.0)
	out[Rig.ARM_F] = -24.0 + s1 * 6.0
	out[Rig.ELBOW_F] = 124.0 + s2 * 4.0
	out[Rig.WEAPON_F] = -128.0 + s2 * 4.0 - out[Rig.ARM_F] - out[Rig.ELBOW_F]
	out[Rig.WEAPON_B] = 90.0 - out[Rig.ARM_B] - out[Rig.ELBOW_B]


static func _on(out: PackedFloat32Array) -> void:
	out[Rig.WEAPON_B] = -out[Rig.ARM_B] - out[Rig.ELBOW_B]


func card_lines() -> Array[String]:
	return ["평타: 두 번 휘두르고 공을 쳐서 날린다", "특성 받아치기: 날아온 탄을 되돌려 100%", "스킬 홈런: 400%로 쳐서 멀리 날려 보낸다"]


func awaken_lines() -> Array[String]:
	return ["방망이가 커져 20% 멀리, 15% 세게 친다", "홈런을 치면 공 다섯 개가 함께 날아간다", "공은 80%씩 주고, 홈런 쿨은 7초가 된다"]


# --- between two moves -----------------------------------------------------------------------------------------

## A swing that went right round his head leaves the arm a full turn away from where the next move starts
## counting: take the turn out, or the blend would spin him back.
static func _unwind(ps: PackedFloat32Array, to: PackedFloat32Array) -> void:
	for ch: int in [Rig.ARM_F, Rig.WEAPON_F]:
		ps[ch] -= 360.0 * roundf((ps[ch] - to[ch]) / 360.0)


func _move_start(p: Player) -> void:
	var c: Array = p.act.clip
	_unwind(p._blend_from, c[0].pose)
	if p.act.id == &"batter_1":
		_landed = 0


func _move_end(p: Player, _interrupted: bool) -> void:
	_unwind(p.pose, stance)


# --- 받아치기 ---------------------------------------------------------------------------------------------------

func back_mult() -> float:
	return TR_BACK if has_trait(&"harder") else BACK_MULT


## The bat lands now: whatever flies through its swing in the next moment goes back.
func _open_back(p: Player, reach: float, half_deg: float) -> void:
	_back_until = G.t + BACK_T
	_back_r = reach * p.area()
	_back_half = deg_to_rad(half_deg + BACK_WIDE)
	_back_mult = back_mult()
	_hit_back(p)


## A shell that is still high up is nobody's: only its last stretch is in reach.
static func _in_reach(pr: Projectile) -> bool:
	return pr.team == 1 and not pr.dead and (not pr.lob or (pr.height <= SHELL_H and pr.age > pr.lob_dur * 0.5))


func _hit_back(p: Player) -> void:
	var list := p.world.projectiles
	for i in list.size():
		var pr := list[i]
		if _in_reach(pr) and Mx.in_sector(pr.position, p.position, _back_r, p.aim, _back_half, pr.radius + 4.0):
			_send_back(p, pr)


func _send_back(p: Player, pr: Projectile) -> void:
	var at := pr.position
	pr.dead = true
	var to := p.world.nearest_enemy(at)
	var dir := (to.position - at).normalized() if to != null and to.position.distance_squared_to(at) > 1.0 else p.aim
	var h := Hit.make(&"proc", _back_mult, &"shot").with_tag(&"batter_back").with_knock(26.0).with_accent(Pal.BATTER)
	h.melee = false
	p.world.shoot({"team": 0, "pos": at, "vel": dir * BACK_SPEED, "radius": 11.0, "range": BACK_RANGE, "hit": h,
		"height": minf(pr.height, 64.0), "draw_fn": _draw_shot_back})
	_fx_back(p, at + Vector2(0.0, -minf(pr.height, 90.0)), dir)


## Nobody in reach, but a shot is coming at him: he swings so that the bat meets it.
func _watch_shots(p: Player) -> void:
	if combo_len <= 0 or p.stun_t > 0.0 or p.dead or p.input_locked or p.world.projectiles.is_empty():
		return
	var lead := DUR[0] * STRIKE[0] / p.stats.get_stat(&"aspd")
	for pr: Projectile in p.world.projectiles:
		if pr.team != 1 or pr.dead:
			continue
		var v := pr.position - p.position
		if pr.lob:
			# a shell: it is in reach of the bat for its last moments
			if pr.lob_to.distance_to(p.position) > 62.0 + Cfg.PLAYER_RADIUS or pr.lob_dur - pr.age > lead + 0.24:
				continue
			v = pr.lob_to - p.position
		else:
			var sp := pr.vel.length()
			var dir := pr.vel / maxf(sp, 1.0)
			var ahead := -v.dot(dir)
			if ahead <= 0.0 or absf(v.dot(dir.orthogonal())) > pr.radius + 30.0 or ahead > SWAT_LEAD + sp * lead:
				continue
		if p.auto_target() != null:
			return                  # somebody stands close: that swing starts by itself
		p.aim = v.normalized() if v.length_squared() > 16.0 else Vector2(float(p.facing), 0.0)
		p.face_dir(p.aim)
		p.start_action(_act_swat)
		p.combo_step = 1
		return


# --- basics ---------------------------------------------------------------------------------------------------

func _reach(step: int) -> float:
	return REACH[step] * (AW_REACH if awakened else 1.0)


func _bat_mult() -> float:
	return AW_BAT if awakened else 1.0


func _swing_hit(p: Player, step: int, feel: StringName, hop: float) -> Hit:
	var r := _reach(step)
	_open_back(p, r, HALF[step])
	var h := Hit.make(&"basic", MULT[step] * _bat_mult(), feel).with_tag(_acts[step].id).with_knock(KNOCK[step], hop)
	h.swing_id = p.begin_swing(h.tag)
	return _strike(p, h, r, HALF[step], step)


## p.melee(), with the end of the bat told apart (전용: 방망이 끝으로).
func _strike(p: Player, h: Hit, reach: float, half: float, step: int) -> Hit:
	if has_trait(&"tip") and not p.world.enemies_in_sector(p.position, reach * p.area(), p.aim, deg_to_rad(half)).is_empty():
		h.extra["tip"] = reach * p.area() * TR_TIP_FROM
	if p.melee(h, reach, half) > 0 and step >= 0:
		_note_landed(p, step)
	return h


func _flat_hit(p: Player) -> void:
	_fx_flat(p, _reach(0) * p.area())
	_swing_hit(p, 0, &"medium", 0.0)


func _down_hit(p: Player) -> void:
	_fx_down(p, _reach(1) * p.area())
	_swing_hit(p, 1, &"medium", 0.0)


func _toss(p: Player) -> void:
	_toss_from = p.j.p[Rig.J_HA_B] + Vector2(3.0, -5.0) * p.j.s
	Sfx.play(&"swing", 0.35, 1.5)


func _ball_swing(p: Player) -> void:
	_fx_up(p, _reach(2) * p.area())
	var h := _swing_hit(p, 2, &"heavy", 24.0)
	Sfx.play(&"keg_kick", 0.8, 1.55)
	_shoot_ball(p, p.position + p.aim * 26.0, p.aim, 58.0, _ball_hit_tmpl(&"basic", BALL_MULT, h.swing_id), 1)


## The whole combo connects (전용).
func _note_landed(p: Player, step: int) -> void:
	_landed |= 1 << step
	if _landed == 7:
		_landed = 0
		if has_trait(&"streak"):
			p.stats.add(&"batter_streak", &"aspd", TR_STREAK, "buff", G.t + TR_STREAK_T)
			p.set_buff(&"batter_streak", "연", TR_STREAK_T)
			_fx_streak(p)


# --- the ball ---------------------------------------------------------------------------------------------------

func _ball_hit_tmpl(src: StringName, mult: float, sid: int = 0) -> Hit:
	var h := Hit.make(src, mult * (1.0 + (TR_FAR_DMG if has_trait(&"far") else 0.0)), &"shot").with_tag(&"batter_ball").with_knock(22.0).with_accent(Pal.BATTER)
	h.melee = false
	h.swing_id = sid
	if has_trait(&"stun"):
		h.stun = TR_STUN
	return h


## `jumps` = how many more bodies it goes on to after the first.
func _shoot_ball(p: Player, from: Vector2, dir: Vector2, height: float, h: Hit, jumps: int, seen: Dictionary = {}, dist: float = -1.0) -> void:
	var first := dist < 0.0
	if first:
		dist = BALL_RANGE * (1.0 + (TR_FAR if has_trait(&"far") else 0.0))
		if has_trait(&"bounce"):
			jumps += 1
	var pr := p.world.shoot({"team": 0, "pos": from, "vel": dir * (BALL_SPEED if first else BALL_JUMP_SPEED), "radius": BALL_R * p.area(), "range": dist,
		"hit": h, "height": height, "draw_fn": _draw_ball if first else _draw_ball_jump})
	pr.seen = seen
	pr.on_hit = _ball_lands.bind(pr, jumps)


func _ball_lands(e: Enemy, at: Vector2, pr: Projectile, jumps: int) -> void:
	var p := pr.world.player
	Sfx.play(&"hit_batter", 0.6, 1.2)
	if jumps > 0:
		pr.world.defer(0.0, _ball_jumps.bind(p, at, e.radius, pr.hit, jumps - 1, pr.seen))
	else:
		_fx_ball_off(at, pr.vel)


func _ball_jumps(p: Player, at: Vector2, r: float, h: Hit, jumps: int, seen: Dictionary) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var best: Enemy = null
	var bd := BALL_JUMP
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable or seen.has(e.get_instance_id()):
			continue
		var d := e.position.distance_to(at) - e.radius
		if d < bd:
			bd = d
			best = e
	if best == null:
		_fx_ball_off(at, Vector2(float(p.facing), 0.0))
		return
	var v := best.position - at
	_shoot_ball(p, at, v.normalized() if v.length_squared() > 1.0 else p.aim, 34.0, h, jumps, seen, v.length() + r + 40.0)


# --- 홈런 -------------------------------------------------------------------------------------------------------

func _hr_start(p: Player) -> void:
	_move_start(p)
	Sfx.play(&"sheathe", 0.8, 0.7)
	_fx_hr_wind(p)


func hr_guard() -> float:
	return TR_GUARD if has_trait(&"guard") else HR_GUARD


func _on_pre_hurt(h: Hit) -> void:
	var p := G.player
	if p != null and h.amount > 0.0 and p.acting() and p.act.get("id", &"") == &"batter_hr" and p.act_frac() < HR_T:
		h.amount *= 1.0 - hr_guard()


func _hr_hit(p: Player) -> void:
	var r := HR_REACH * (AW_REACH if awakened else 1.0)
	_open_back(p, r, HR_HALF)
	_fx_hr(p, r * p.area())
	_homer(p, Hit.make(&"skill", HR_MULT * _bat_mult(), &"heavy").with_tag(&"batter_hr"), r, FLY_MULT * (1.0 + (TR_CRASH if has_trait(&"crash") else 0.0)))
	if awakened:
		for a in FAN:
			var d := p.aim.rotated(deg_to_rad(a))
			var h := _ball_hit_tmpl(&"skill", FAN_MULT)
			h.cast_id = p.cast_id
			_shoot_ball(p, p.position + d * 24.0, d, 58.0, h, FAN_JUMPS)


## The big swing: who is not too heavy flies off the bat.
func _homer(p: Player, h: Hit, reach: float, crash: float) -> void:
	var list := p.world.enemies_in_sector(p.position, reach * p.area(), p.aim, deg_to_rad(HR_HALF))
	var from := p.position
	h.with_knock(110.0)
	_strike(p, h, reach, HR_HALF, -1)
	_fly.clear()
	_fly_seen.clear()
	_fly_mult = crash
	for e in list:
		_fly_seen[e.get_instance_id()] = true
		var d := (e.position - from).normalized()
		d = (p.aim * 0.55 + d * 0.45).normalized() if d != Vector2.ZERO else p.aim
		if e.is_boss:
			continue
		if e.dead:
			_fly.append({"e": null, "at": e.position, "dir": d, "v": sqrt(2.0 * Fx.CORPSE_DECEL * FLY_DEAD), "r": e.radius, "t": 0.0})
		elif not e.armor:
			# in the middle of its own blow or not: it is off its feet, and does nothing until it is down again
			e.stun(FLY_STUN)
			e.knockback(d, FLY * (FLY_ELITE if e.big() else 1.0), 26.0)
			_fly.append({"e": e, "at": e.position, "dir": d, "v": 0.0, "r": e.radius, "t": 0.0})


## Everybody a flying body runs into is hurt, once a home run (those the bat has hit fly beside it).
func _tick_fly(p: Player, dt: float) -> void:
	for i in range(_fly.size() - 1, -1, -1):
		var f := _fly[i]
		var a: Vector2 = f.at
		var b := a
		var on := true
		f.t += dt
		if f.e == null:
			b = a + f.dir * (float(f.v) * dt)
			f.v = float(f.v) - Fx.CORPSE_DECEL * dt
			on = float(f.v) > 200.0
		elif is_instance_valid(f.e) and not f.e.dead:
			b = f.e.position
			on = f.e.push.length() > 240.0 and float(f.t) < 0.5
		else:
			_fly.remove_at(i)
			continue
		f.at = b
		for x: Enemy in p.world.enemies_in_capsule(a, b, float(f.r) + FLY_PAD):
			if _fly_seen.has(x.get_instance_id()):
				continue
			_fly_seen[x.get_instance_id()] = true
			_fx_crash(b.lerp(x.position, 0.5), f.dir)
			p.world.hit_one(x, Hit.make(&"proc", _fly_mult, &"medium").with_tag(&"batter_crash").with_dir(f.dir).with_origin(b).with_knock(46.0).with_accent(Pal.BATTER))
		if not on:
			_fly.remove_at(i)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	var s := p.stats
	skill_cd = AW_CD
	s.add_base(&"max_hp", 60.0)
	s.add_base(&"atk", float(s.base[&"atk"]) * 0.20)
	s.add_base(&"aspd", 0.10)
	p.refresh_stats()
	p.heal(p.max_hp * 0.4, false)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"batter_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_POINT, "fn": _cine_point}, {"t": CINE_T_GROW, "fn": _cine_grow}, {"t": CINE_T_TOSS - 0.01, "fn": _toss},
			{"t": CINE_T_HIT - 0.02, "fn": _snd_big}, {"t": CINE_T_HIT, "fn": _cine_hit}, {"t": CINE_T_HIT + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	_move_start(p)
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_point(p: Player) -> void:
	Sfx.play(&"thrust", 0.7, 0.9)
	_fx_cine_point(p)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_grow = 1.0
	Sfx.play(&"shield_up", 1.0, 0.8)
	G.haptic(2)
	_fx_cine_grow(p)


func _cine_hit(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	Sfx.play(&"keg_kick", 1.0, 1.4)
	G.haptic(3)
	G.world.add_hitstop(0.12, true)
	_fx_cine_hit(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"batter_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.BATTER)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 홈런왕", Pal.BATTER, 40, 0.8)


func _cine_end(p: Player, interrupted: bool) -> void:
	_move_end(p, interrupted)
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"bounce", "name": "한 번 더 튕기기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "친 공이 다른 적에게 한 번 더 튕긴다",
			"detail": "날린 공이 맞고 나서 가까운 다른 적에게 튕기는 횟수가 한 번 늘어난다.",
		},
		{
			"id": &"stun", "name": "단단한 공", "group": "유", "build": "평타", "rarity": Rarity.RARE,
			"desc": "공에 맞은 적이 0.4초 기절한다",
			"detail": "날린 공이나 튕긴 공에 맞은 적이 0.4초 동안 기절한다. 보스는 더 짧다.",
		},
		{
			"id": &"far", "name": "쭉 뻗는 공", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "공이 40% 더 멀리 날고 피해 +25%",
			"detail": "날린 공이 날아가는 거리가 40% 늘고, 공의 피해가 25% 늘어난다.",
		},
		{
			"id": &"harder", "name": "더 센 받아치기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "받아친 탄의 피해 100%가 200%로",
			"detail": "방망이로 받아쳐 되돌린 탄이 적에게 피해 200%를 준다.",
		},
		{
			"id": &"guard", "name": "참았다가 치기", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "홈런을 준비할 때 받는 피해 -70%",
			"detail": "다리를 들고 홈런을 준비하는 동안 줄어드는 피해가 40%에서 70%가 된다.",
		},
		{
			"id": &"tip", "name": "방망이 끝으로", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "방망이 끝에 맞은 적은 피해 +15%",
			"detail": "평타나 홈런이 닿는 거리의 바깥쪽에 있는 적에게 피해를 15% 더 준다.",
		},
		{
			"id": &"crash", "name": "더 세게 부딪히기", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "날아간 적이 부딪히는 피해 +50%",
			"detail": "홈런에 날아간 적이 다른 적에게 부딪힐 때 주는 피해가 100%에서 150%가 된다.",
		},
		{
			"id": &"streak", "name": "세 번 다 맞히기", "group": "유", "build": "평타", "rarity": Rarity.RARE,
			"desc": "평타 셋을 다 맞히면 3초 공속 +10%",
			"detail": "평타 세 번을 이어서 모두 맞히면 3초 동안 공격 속도가 10% 빨라진다.",
		},
	]


func on_trait(p: Player, trait_id: StringName) -> void:
	# most of them are read with has_trait() where their rule applies
	if trait_id == &"tip":
		p.on(&"pre_hit", _tip_hit, &"trait")


## The outer part of the bat's way hits harder.
func _tip_hit(h: Hit, e: Enemy) -> void:
	if h.echo or not h.extra.has("tip"):
		return
	if e.position.distance_to(G.player.position) >= float(h.extra["tip"]):
		h.mult *= 1.0 + TR_TIP
		h.flat *= 1.0 + TR_TIP
		h.accent = Pal.BATTER


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"back", "kind": "trait", "name": "받아치기", "desc": "평타가 날아온 탄을 되돌린다. 60%",
			"detail": "평타를 할 때 바로 곁에 날아온 탄을 쳐서 가까운 적에게 피해 60%로 되돌린다.",
			"apply": func(p: Player) -> void: _legacy(p, &"back"),
		},
		{
			"id": &"ball", "kind": "basic", "name": "공 치기", "desc": "평타 4번마다 공을 쳐서 날린다. 80%",
			"detail": "네 번째 평타마다 공을 하나 쳐서 처음 맞는 적에게 피해 80%를 준다.",
			"apply": func(p: Player) -> void: _legacy(p, &"ball"),
		},
		{
			"id": &"homer", "kind": "skill", "name": "홈런", "desc": "크게 쳐서 날려 보낸다. 280%, 쿨 12초",
			"detail": "방망이로 피해 280%를 주고 날려 보낸다. 날아간 적은 부딪힌 적에게 100%를 준다.",
			"apply": func(p: Player) -> void: _legacy(p, &"homer"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the state. The sub-job
## instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"batter_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"batter_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	p.off_owner(&"legacy_batter")
	p.on(&"update", _leg_update, &"legacy_batter")
	p.on(&"stage_start", _on_stage, &"legacy_batter")
	match which:
		&"back":
			p.off_owner(&"legacy_batter_back")
			p.on(&"basic_swing", _leg_back, &"legacy_batter_back")
		&"ball":
			_leg_n = 0
			p.off_owner(&"legacy_batter_ball")
			p.on(&"basic_swing", _leg_ball, &"legacy_batter_ball")
		&"homer":
			p.set_sub_skill("홈런", LEG_HR_CD, _leg_homer_cast, &"sub_homer")


func _leg_update(dt: float) -> void:
	if G.player != null:
		_tick_job(G.player, dt)


func _leg_back(_swing_id: int, _tag: StringName) -> void:
	var p := G.player
	if p == null or p.dead:
		return
	_back_until = G.t + LEG_BACK_T
	_back_r = LEG_BACK_R * p.area()
	_back_half = PI
	_back_mult = LEG_BACK_MULT


func _leg_ball(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_BALL_EVERY:
		return
	_leg_n = 0
	var p := G.player
	if p != null and not p.dead:
		p.world.defer(0.08, _leg_ball_go.bind(p))


func _leg_ball_go(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	Sfx.play(&"keg_kick", 0.7, 1.6)
	_fx_leg_ball(p)
	_shoot_ball(p, p.position + p.aim * 24.0, p.aim, 48.0, _ball_hit_tmpl(&"proc", LEG_BALL_MULT), 0)


func _leg_homer_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, 220.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"torso": 8, "spine": 6, "squash": -0.10, "legF": 34, "kneeF": 38, "legB": -28, "kneeB": 26, "armF": -40, "elbowF": 60}},
			{"t": 0.20, "p": {"torso": -14, "spine": -12, "twist": -7, "squash": 0.03, "rootX": -8, "head": 10, "legF": 84, "kneeF": 110, "legB": -6, "kneeB": 10, "armF": -96, "elbowF": 40}, "e": "out_quad"},
			{"t": 0.38, "p": {"torso": -21, "spine": -17, "twist": -9, "squash": -0.06, "rootX": -13, "head": 15, "legF": 92, "kneeF": 116, "legB": -9, "kneeB": 24, "armF": -104, "elbowF": 26}, "e": "in_out_sine"},
			{"t": LEG_HR_T, "p": {"torso": 32, "spine": 15, "twist": 13, "squash": -0.10, "rootX": 19, "head": -17, "legF": 58, "kneeF": 50, "legB": -49, "kneeB": 0, "armF": 92, "elbowF": 2, "strAF": 0.16}, "e": "in_cubic", "smear": 1},
			{"t": 0.55, "hold": true, "p": {"torso": 33}},
			{"t": 0.72, "p": {"torso": 6, "spine": -4, "twist": 7, "squash": 0.06, "rootX": 10, "head": -2, "legF": 38, "kneeF": 26, "legB": -36, "kneeB": 10, "armF": 132, "elbowF": 26}, "e": "out_back"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"batter_sub_homer", "kind": &"sub", "dur": LEG_HR_DUR, "aspd": false, "clip": _leg_clip, "move": 0.3, "legs": false,
		"aim_range": 220.0, "aim_pose": 0.3, "cancel": 0.72, "lunge": {"from": 0.39, "to": LEG_HR_T, "dist": 40.0, "stop": 44.0},
		"events": [{"t": LEG_HR_T - 0.04, "fn": _snd_big}, {"t": LEG_HR_T, "fn": _leg_homer_hit}],
	}


func _leg_homer_hit(p: Player) -> void:
	_fx_hr(p, HR_REACH * p.area())
	_fx_leg_bat(p, HR_REACH * p.area())
	_homer(p, Hit.make(&"sub", LEG_HR_MULT, &"heavy").with_tag(&"batter_sub_homer"), HR_REACH, FLY_MULT)


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_swing(p: Player) -> void:
	Sfx.play(&"swing", 0.9, 0.82 + 0.08 * float(p.combo_step % 2))


func _snd_big(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 1.0, 0.9)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## The back hand goes to the handle, just under the front one. Called before the body is drawn.
static func on_bat(j: Rig.Joints) -> void:
	var k := 1.0 - smoothstep(0.45, 1.15, absf(wrapf(j.w_b, -PI, PI)))
	if k <= 0.0:
		return
	var s := j.s
	var p := j.p
	var g := j.hand(true) - j.weapon_dir(true) * (Look.GRIP * s)
	g = p[Rig.J_HA_B].lerp(g, k)
	var a := p[Rig.J_SH_B]
	var v := g - a
	var ln := maxf(v.length(), 0.01)
	var l := maxf(Rig.L_UPPER * s, ln * 0.5)
	# the elbow hangs down on either side, and turns toward us while the hands pass over or under the shoulder
	var bend := sqrt(maxf(l * l - ln * ln * 0.25, 0.0)) * clampf(v.x / (12.0 * s), -1.0, 1.0)
	var el := a + v * 0.5 + Vector2(-v.y, v.x) / ln * bend
	p[Rig.J_EL_B] = p[Rig.J_EL_B].lerp(el, k)
	p[Rig.J_HA_B] = g
	j.bow[1] *= 1.0 - k


func draw_back(_ci: CanvasItem, j: Rig.Joints) -> void:
	on_bat(j)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	var awake := _awake()
	var s := j.s
	var h := j.hand(true)
	var d := j.weapon_dir(true)
	var ks := s
	if hero:
		ks *= 1.0 + 0.5 * _grow * _grow + 0.34 * _swell(G.player)
	Look.bat(ci, h, d, ks, awake, 2.6 * s, Look.short(d))
	# the fists close round it
	Ink.disc(ci, h, 3.1 * s, Pal.DARK)
	if absf(wrapf(j.w_b, -PI, PI)) < 0.8:
		Ink.disc(ci, j.hand(false), 3.1 * s, Pal.DARK)
	if hero:
		_draw_toss(ci, j)
	Look.cap(ci, j, awake)


## The bat of the home run is a size larger while it comes round.
func _swell(p: Player) -> float:
	if p.act.get("id", &"") != &"batter_hr":
		return 0.0
	var f := p.act_frac()
	return smoothstep(HR_T - 0.05, HR_T - 0.01, f) * (1.0 - smoothstep(HR_T + 0.09, HR_T + 0.2, f))


## The ball he throws up for himself: in the hand, in the air, gone with the bat.
func _draw_toss(ci: CanvasItem, j: Rig.Joints) -> void:
	var p := G.player
	var t0 := TOSS_T - 0.02
	var t1 := STRIKE[2]
	var held := 0.2
	var what: StringName = p.act.get("id", &"")
	if what == &"batter_awaken":
		t0 = CINE_T_TOSS - 0.01
		t1 = CINE_T_HIT
		held = 0.09
	elif what != &"batter_3":
		return
	var f := p.act_frac()
	if f >= t1 or f < t0 - held:
		return
	var s := j.s
	if f < t0:
		Look.ball(ci, j.p[Rig.J_HA_B] + Vector2(3.0, -5.0) * s, Look.BALL_R * s, 0.4)
		return
	var u := (f - t0) / (t1 - t0)
	var c := _toss_from.lerp(Vector2(64.0, -62.0) * s, u) + Vector2(0.0, -4.0 * 34.0 * u * (1.0 - u)) * s
	Look.ball(ci, c, Look.BALL_R * s, 0.4 + u * 5.0)


## On another main job: a small bat across the back.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	if _is_hero(ci, j) and Engine.get_process_frames() - _leg_bat_frame <= 1:
		return  # it is in his hand just now
	var s := j.s
	var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
	var back := Vector2(-ax.y, ax.x)
	var at := j.p[Rig.J_SH].lerp(j.p[Rig.J_HIP], 0.86) + back * (3.0 * s)
	Look.bat(ci, at, (-ax * 0.88 + back * 0.48).normalized(), 0.72 * s, false, 2.2 * s)


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

## Level round him: a long flat crescent.
func _fx_flat(p: Player, r: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -42.0), p.aim.angle() + 0.1 * float(p.facing), r * 1.06, 172.0,
		{"col": Pal.BATTER, "thick": 23.0, "life": 0.15, "sweep": -float(p.facing), "squash": 0.38, "follow": p})


## Straight down in front of him, and dust where the end of the bat stops.
func _fx_down(p: Player, r: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -40.0), p.aim.angle() + 0.05 * float(p.facing), r, 128.0,
		{"col": Pal.BATTER, "thick": 24.0, "life": 0.15, "sweep": float(p.facing), "squash": 0.94, "follow": p})
	G.fx.dust(p.position + p.aim * (r * 0.72), 3, 100.0)


## From low behind him up over his front shoulder; a small burst where the ball sat on the bat.
func _fx_up(p: Player, r: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -46.0), p.aim.angle() - 0.25 * float(p.facing), r * 1.05, 176.0,
		{"col": Pal.BATTER, "thick": 27.0, "life": 0.16, "sweep": -float(p.facing), "squash": 0.78, "follow": p})
	_fx_rays(p.position + p.aim * 66.0 + Vector2(0.0, -58.0), 12.0, 44.0, 6, p.aim.angle() + 0.3, TAU, 6.0, 0.14)
	G.fx.dust(p.position - p.aim * 12.0, 3, 100.0)


func _draw_ball(pr: Projectile) -> void:
	var d := pr.vel.normalized()
	var sink := smoothstep(0.0, 200.0, pr.travelled)
	# it leaves from the bat, a little ahead of where it is reckoned
	var c := Vector2(0.0, -lerpf(pr.height, 34.0, sink)) + d * (34.0 * (1.0 - sink))
	var tail := minf(pr.travelled, 74.0)
	if tail > 10.0:
		Ink.taper(pr, c - d * tail, c - d * 4.0, 1.0, 8.4, Pal.BATTER)
	Ink.disc(pr, c, Look.BALL_R + 3.2, Pal.LIGHT)
	Look.ball(pr, c, Look.BALL_R, pr.age * 26.0)


## From body to body in a hop.
func _draw_ball_jump(pr: Projectile) -> void:
	var u := clampf(pr.travelled / maxf(pr.max_range - 40.0, 1.0), 0.0, 1.0)
	var c := Vector2(0.0, -34.0 - 40.0 * 4.0 * u * (1.0 - u))
	var d := (pr.vel.normalized() + Vector2(0.0, -(1.0 - 2.0 * u) * 0.8)).normalized()
	if pr.travelled > 10.0:
		Ink.taper(pr, c - d * minf(pr.travelled, 48.0), c - d * 4.0, 1.0, 7.0, Pal.BATTER)
	Ink.disc(pr, c, Look.BALL_R + 3.2, Pal.LIGHT)
	Look.ball(pr, c, Look.BALL_R, pr.age * 22.0)


## Nobody left to jump to: it hops off the body and is gone.
func _fx_ball_off(at: Vector2, vel: Vector2) -> void:
	var side := -signf(vel.x) if absf(vel.x) > 1.0 else 1.0
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		Look.ball(ci, at + Vector2(side * 46.0 * t, -38.0 - 96.0 * t + 104.0 * t * t), Look.BALL_R * (1.0 - 0.35 * t * t), t * 9.0), 0.26)


## A shot that goes home: a dark core in his colour with a long tail.
func _draw_shot_back(pr: Projectile) -> void:
	var c := Vector2(0.0, -pr.height)
	var d := pr.vel.normalized()
	Ink.disc(pr, c, 10.5, Pal.LIGHT)
	Ink.taper(pr, c - d * minf(pr.travelled + 8.0, 70.0), c, 1.0, 13.0, Pal.BATTER)
	Ink.disc(pr, c, 8.2, Pal.BATTER)
	Ink.disc(pr, c, 4.6, Pal.LIGHT)


func _fx_back(p: Player, at: Vector2, dir: Vector2) -> void:
	var fx := G.fx
	_fx_rays(at, 14.0, 58.0, 8, dir.angle(), TAU, 7.0, 0.16)
	var say := p.position + Vector2(0.0, -p.body_h - 40.0)
	if say.distance_to(at) < 100.0:
		say.x = at.x - 96.0 * (signf(dir.x) if absf(dir.x) > 0.1 else float(p.facing))  # clear of the strokes
	fx.text(say, "깡!", Pal.BATTER, 28, 0.5)
	fx.kick(dir, 5.0)
	G.world.add_hitstop(0.06)
	Sfx.play(&"keg_kick", 1.0, 1.7)
	Sfx.play(&"heavy_batter", 0.8, 1.1)
	G.haptic(1)


func _fx_streak(p: Player) -> void:
	Sfx.play(&"ui_ready", 0.5, 1.2)
	G.fx.ring(p.position, 24.0, 62.0, 0.2, Pal.BATTER, 5.0)


## Short strokes that run out from a point and are gone: the clean "crack!" of a ball on a bat.
func _fx_rays(at: Vector2, r0: float, r1: float, n: int, a0: float, spread: float, w: float, life: float) -> void:
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if t > 0.85:
			return                  # the last of them would only be dots
		var k := 1.0 - (1.0 - t) * (1.0 - t)
		for i in n:
			var d := Vector2.from_angle(a0 + spread * (float(i) / float(n) if spread > 6.0 else float(i) / float(maxi(n - 1, 1)) - 0.5))
			var far := r1 * (1.0 if i % 2 == 0 else 0.8)
			Ink.taper(ci, at + d * lerpf(r0, far, k * k), at + d * lerpf(r0 + 6.0, far, k), w * 0.4 * (1.0 - t), w * (1.0 - t * 0.7), Pal.BATTER), life)


func _fx_hr_wind(p: Player) -> void:
	G.fx.dust(p.position, 4, 100.0)


## Fully drawn: the end of the bat glints.
func _fx_hr_set(p: Player) -> void:
	_fx_rays(p.to_world(p.j.tip(Look.reach(awakened) - 4.0)), 12.0, 34.0, 5, PI + (0.5 if p.facing > 0 else PI - 0.5), 2.6, 5.0, 0.18)


## The home run: one fat flat crescent all the way round the front, an ink stroke ahead of it.
func _fx_hr(p: Player, r: float) -> void:
	var fx := G.fx
	var sw := -float(p.facing)
	var c := p.position + Vector2(0.0, -36.0)
	var a := p.aim.angle()
	fx.slash(c, a, r * 1.02, 206.0, {"col": Pal.BATTER, "thick": 32.0, "life": 0.2, "sweep": sw, "squash": 0.72, "follow": p})
	fx.slash(c, a + 0.2 * sw, r * 1.15, 80.0, {"col": Pal.DARK, "thick": 7.0, "life": 0.16, "sweep": sw, "squash": 0.72, "core": false})
	fx.dust(p.position - p.aim * 16.0, 6, 150.0)
	fx.kick(p.aim, 9.0)
	fx.shake(0.35)
	Sfx.play(&"keg_kick", 1.0, 1.2)


## One body flies into another.
func _fx_crash(at: Vector2, dir: Vector2) -> void:
	G.fx.star(at + Vector2(0.0, -34.0), 34.0, 6, Pal.BATTER, 0.1)
	G.fx.kick(dir, 3.0)
	Sfx.play(&"hit_medium", 0.7, 0.9)


func _fx_leg_ball(p: Player) -> void:
	_fx_rays(p.position + p.aim * 36.0 + Vector2(0.0, -48.0), 9.0, 34.0, 6, p.aim.angle() + 0.3, TAU, 5.0, 0.13)


## Handed down: his bat comes round once, held by nobody.
func _fx_leg_bat(p: Player, r: float) -> void:
	var f := float(p.facing)
	var c := p.position + Vector2(0.0, -46.0)
	var a0 := p.aim.angle()
	var big := r / (Look.TIP * 1.5)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p):
			return
		_leg_bat_frame = Engine.get_process_frames()
		var k := 1.0 - pow(1.0 - minf(1.0, t / 0.5), 3.0)
		var a := a0 + f * lerpf(1.2, -0.7, k)
		# from his fist to the point the end of the bat has reached
		var fist := p.to_world(p.j.hand(true))
		var d := c + Vector2(cos(a), sin(a) * 0.72) * r - fist
		var size := big * (1.0 if t < 0.8 else lerpf(1.0, 0.7, (t - 0.8) / 0.2))
		Look.bat(ci, fist, d.normalized(), size, false, 3.6, clampf(d.length() / (Look.TIP * big), 0.6, 1.1)), 0.19)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25


## He shows where it will land: a stroke runs off the end of the bat.
func _fx_cine_point(p: Player) -> void:
	var d := Vector2(float(p.facing) * 0.72, -0.7)
	var tip := p.to_world(p.j.tip(Look.TIP))
	_fx_rays(tip, 12.0, 40.0, 3, d.angle(), 1.5, 6.0, 0.24)


func _fx_cine_grow(p: Player) -> void:
	var tip := p.to_world(p.j.tip(Look.TIP * 0.8))
	_fx_rays(tip, 34.0, 84.0, 10, 0.2, TAU, 8.0, 0.3)
	G.fx.shake(0.3)


## Hit. The ball leaves the screen, a ring runs out over the floor.
func _fx_cine_hit(p: Player) -> void:
	var at := p.position + Vector2(float(p.facing) * 66.0, -62.0)
	var d := Vector2(float(p.facing) * 0.62, -0.78)
	G.fx.base_zoom = 1.0
	_fx_rays(at, 24.0, 120.0, 10, d.angle(), TAU, 11.0, 0.24)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var c := at + d * (1500.0 * t)
		Ink.taper(ci, c - d * minf(1500.0 * t, 260.0), c, 1.0, 15.0, Pal.BATTER)
		Look.ball(ci, c, 11.0, t * 30.0, 3.2), 0.5)
	G.fx.slash(p.position + Vector2(0.0, -46.0), -0.3 if p.facing > 0 else PI + 0.3, 130.0, 210.0,
		{"col": Pal.BATTER, "thick": 48.0, "life": 0.2, "sweep": -float(p.facing), "squash": 0.8})
	G.fx.ring(p.position, 30.0, 560.0, 0.34, Pal.BATTER, 12.0, 1.0)
	G.fx.ring(p.position, 20.0, 380.0, 0.4, Pal.DARK, 6.0, 1.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
