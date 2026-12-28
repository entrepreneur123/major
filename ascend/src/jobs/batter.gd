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
const BACK_MULT := 2.0
const BACK_T := 0.25              # s after the bat has landed in which it still meets a shot: all the way round and through
const BACK_SPEED := 900.0
const BACK_RANGE := 640.0
const BACK_WIDE := 60.0           # deg: the swing is this much wider for a shot than for a body
const SHELL_H := 175.0            # a falling shell is in reach of the bat from this height down
const SHELL_LATE := 0.105         # ... until this long before it lands: after that its blast comes anyway (Mortar._watch_shells)
const SWAT_LEAD := 58.0           # he swings so that the bat meets the shot this far ahead of him
const SHELL_AT := 74.0            # ... and a falling shell meets it here, near its end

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
const FLY_ELITE := 1.0 / 3.0      # the big ones: this part of the way and of the time off their feet
const FLY_MULT := 1.2             # what a flying body does to those it flies into
const FLY_DEAD := 200.0           # ... one that the bat has killed flies this far
const FLY_PAD := 14.0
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
const TR_BACK := 4.0
const TR_BACK_BALL := 0.4          # ... and the ball he has tossed up himself is hit that much harder
const TR_GUARD := 0.9
const TR_GUARD_UP := 0.25          # ... and what he held back goes into the home run
const TR_TIP := 0.15
const TR_TIP_FROM := 0.65         # x the reach, to the middle of the body
const TR_CRASH := 1.5
const TR_CRASH_PAD := 26.0         # ... and a flying body is that much wider
const TR_STREAK := 0.10
const TR_STREAK_T := 3.0

# --- handed down to another job ---
const LEG_BACK_MULT := 1.2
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

# HOW HE MOVES (Job.moves). He runs like a man between two bases: long strides, chest down, one arm pumping for two;
# the other holds the bat by its end and lets it trail out behind him like a tail.
const STRIDE_K := 0.93
static var RUN_B: Dictionary = Rig.run_style({"lean": 19.0, "arm_swing": 58.0, "elbow": 76.0, "knee": 80.0, "bob": 4.4, "sink": 2.6,
	"spine": 9.0, "twist": 6.0, "sq": 0.045, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STRIDE_K)})

## Off: out of the stance he throws himself forward, low, the front arm rowing; the bat is still up behind him and
## drops into his trail.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 17, "spine": 9, "head": -12, "rootY": 5, "squash": -0.10, "armF": -30, "elbowF": 58, "weaponF": -66, "armB": 26, "elbowB": 14, "weaponB": -40}},
	{"t": 0.36, "p": {"torso": 15, "spine": 6, "head": -10, "rootY": 3, "squash": 0.03, "armF": -12, "elbowF": 16, "weaponF": 20, "armB": 10}, "e": "out_quad"},
	{"t": 0.68, "p": {"torso": 3, "spine": 1, "head": -3, "rootY": 0, "squash": 0.0, "armF": 3, "elbowF": -3, "weaponF": 15}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Stopping: he slides in. The front leg goes out stiff ahead of him, he sits back over the other, the free arm and the
## bat out behind for balance. Then he pops up over the foot, and the bat goes back to his shoulder last.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -6, "spine": -4, "head": 2, "rootX": -4, "rootY": 3.5, "squash": -0.05, "armF": 66, "elbowF": -84, "weaponF": 76, "armB": 96, "elbowB": 12, "weaponB": -20, "legF": 14, "kneeF": -6, "legB": 2, "kneeB": 18}},
	{"t": 0.16, "p": {"torso": -33, "spine": -14, "head": 20, "rootX": -13, "rootY": 10, "squash": -0.10, "armF": 58, "elbowF": -86, "weaponF": 94, "armB": 142, "elbowB": -22, "weaponB": -30, "legF": 29, "kneeF": -13, "legB": 27, "kneeB": 60}, "e": "out_quad"},
	{"t": 0.40, "p": {"torso": -30, "spine": -13, "head": 19, "rootX": -11, "rootY": 9.5, "squash": -0.09, "armF": 62, "elbowF": -84, "weaponF": 90, "armB": 134, "elbowB": -16, "weaponB": -28, "legF": 27.5, "kneeF": -13, "legB": 25, "kneeB": 56}},
	{"t": 0.64, "p": {"torso": 13, "spine": 7, "head": -8, "rootX": 5, "rootY": 1, "squash": 0.06, "armF": 34, "elbowF": -40, "weaponF": 36, "armB": 60, "elbowB": 26, "weaponB": 4, "legF": 2, "kneeF": 8, "legB": -4, "kneeB": -2}, "e": "in_out_quad"},
	{"t": 0.82, "p": {"torso": -5, "spine": -3, "head": 3, "rootX": -2, "rootY": 2, "squash": -0.04, "armF": -8, "elbowF": 9, "weaponF": -14, "armB": 0, "elbowB": 0, "weaponB": 0, "legF": 0, "kneeF": 0, "legB": 0, "kneeB": 0}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armF": 0.03, "weaponF": 0.05}})
## Turning round between two bases: he drops onto the outer foot, a hand almost on the floor, and pushes off again.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 24, "spine": 12, "head": -16, "rootY": 9, "squash": -0.13, "armF": 22, "elbowF": -4, "weaponF": -52, "armB": 34, "elbowB": -44, "twist": -6}},
	{"t": 0.38, "p": {"torso": 18, "spine": 9, "head": -12, "rootY": 6, "squash": -0.07, "armF": 6, "elbowF": 0, "weaponF": -8, "armB": 20, "elbowB": -22, "twist": 4}, "e": "out_quad"},
	{"t": 0.7, "p": {"torso": -3, "spine": -2, "head": 2, "rootY": -1, "squash": 0.03, "armF": -4, "weaponF": 16}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Hit by the pitch: the front foot leaves the floor, the bat flies up in one hand. He stamps back down into a crouch, both
## hands on it again, and glares.
static var M_HURT_B: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [-130, 26, -186], [-96, -14, 90], {"torso": -27, "spine": -30, "head": -16, "rootX": -8, "legF": 58, "kneeF": 14, "legB": -12, "kneeB": 24, "squash": 0.03, "headSq": 0.09, "twist": 6}),
	Keys.k(0.24, [-138, 22, -192], [-108, -14, 90], {"torso": -32, "spine": -33, "head": -20, "rootX": -10, "legF": 66, "kneeF": 22, "legB": -10, "kneeB": 28, "squash": 0.0, "headSq": 0.05, "twist": 7}),
	Keys.k(0.58, [-84, 108, -122], ON, {"torso": 30, "spine": 20, "head": -20, "rootX": 1, "legF": 48, "kneeF": 66, "legB": -38, "kneeB": 20, "squash": -0.17, "twist": -3}, "in_quad"),
	Keys.k(0.76, [-94, 106, -132], ON, {"torso": 24, "spine": 16, "head": -16, "rootX": 1, "legF": 42, "kneeF": 52, "legB": -34, "kneeB": 22, "squash": -0.09, "twist": -3}, "out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.05}})
## From behind: pitched off his feet, arms back, the bat dragging; one long lunge saves him.
static var M_HURT_F: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [-84, 12, -104], [-92, -10, 90], {"torso": 24, "spine": -34, "head": -26, "rootX": 7, "legF": 16, "kneeF": 20, "legB": -44, "kneeB": 52, "squash": 0.05, "headSq": 0.09, "twist": -5}),
	Keys.k(0.24, [-92, 10, -112], [-102, -10, 90], {"torso": 31, "spine": -38, "head": -32, "rootX": 10, "legF": 30, "kneeF": 40, "legB": -50, "kneeB": 58, "squash": 0.02, "headSq": 0.05, "twist": -6}),
	Keys.k(0.58, [-70, 60, -92], [30, 40, 90], {"torso": 44, "spine": 22, "head": -22, "rootX": 9, "legF": 64, "kneeF": 72, "legB": -50, "kneeB": 6, "squash": -0.16, "twist": 4}, "in_quad"),
	Keys.k(0.76, [-86, 88, -118], [-30, 60, 30], {"torso": 30, "spine": 16, "head": -14, "rootX": 6, "legF": 52, "kneeF": 56, "legB": -42, "kneeB": 6, "squash": -0.10, "twist": 2}, "out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.05}})

## The opening: at the plate. The end of the bat knocks on its far side, on its near side; then it comes up level, he looks
## along it at the one he means, and lays it on his shoulder.
const OP_TAP1 := 0.11
const OP_TAP2 := 0.29
static var C_OPEN: Array = Rig.clip(STANCE_B, [
	Keys.k(0.0, [44, 14, 62], [-34, 88, 90], {"torso": 25, "spine": 15, "head": 4, "rootX": 1, "legF": 30, "kneeF": 26, "legB": -24, "kneeB": 20, "squash": -0.04}),
	Keys.k(OP_TAP1, [34, 6, 41], [-34, 90, 90], {"torso": 34, "spine": 21, "head": 0, "rootX": 3, "legF": 34, "kneeF": 38, "legB": -27, "kneeB": 24, "squash": -0.11}, "in_quad"),
	Keys.k(0.20, [44, 20, 66], [-34, 86, 90], {"torso": 25, "spine": 14, "head": 4, "rootX": 1, "legF": 30, "kneeF": 26, "legB": -24, "kneeB": 20, "squash": -0.02}, "out_quad"),
	Keys.k(OP_TAP2, [23, 11, 32], [-34, 90, 90], {"torso": 33, "spine": 20, "head": 0, "rootX": 2, "legF": 33, "kneeF": 36, "legB": -26, "kneeB": 24, "squash": -0.10}, "in_quad"),
	Keys.k(0.36, [26, 30, 48], [-36, 86, 90], {"torso": 20, "spine": 12, "head": 0, "rootX": 0, "legF": 29, "kneeF": 26, "legB": -23, "kneeB": 20, "squash": -0.03}, "out_quad"),
	Keys.k(0.50, [92, 6, 104], [-52, 70, 90], {"torso": 17, "spine": 4, "head": -8, "rootX": 7, "legF": 40, "kneeF": 36, "legB": -32, "kneeB": 2, "squash": 0.02, "twist": 7}, "in_out_quad"),
	Keys.k(0.57, [86, 6, 94], [-54, 72, 90], {"torso": 16, "spine": 4, "head": -10, "rootX": 7, "legF": 40, "kneeF": 37, "legB": -32, "kneeB": 2, "squash": -0.02, "twist": 6}, "in_out_sine"),
	Keys.k(0.68, [87, 6, 95], [-54, 72, 90], {"torso": 16, "spine": 4, "head": -11, "rootX": 7, "legF": 40, "kneeF": 37, "legB": -32, "kneeB": 2, "squash": -0.02, "twist": 6}),
	Keys.k(0.77, [34, 16, 34], [-58, 64, 60], {"torso": 8, "spine": 5, "head": -3, "rootX": 2, "legF": 29, "kneeF": 24, "legB": -24, "kneeB": 10, "squash": -0.05, "twist": 2}, "in_quad"),
	Keys.k(0.84, [-46, 50, -52], [-60, 52, 26], {"torso": 1, "spine": 1, "head": 1, "rootX": -1, "legF": 26, "kneeF": 18, "legB": -21, "kneeB": 14, "squash": 0.02, "twist": -2}, "linear"),
	Keys.k(0.92, [-124, 106, -166], ON, {"torso": 1, "spine": 2, "head": 1, "rootX": -2, "legF": 25, "kneeF": 19, "legB": -21, "kneeB": 17, "squash": -0.05, "twist": -4}, "out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03}})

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

## The colour of his hits (Player.job_accent).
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
	moves = {&"start": [M_START, 0.24], &"stop": [M_STOP, 0.56], &"turn": [M_TURN, 0.24], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.7, "accel": 1.2, "stop": 0.9}
	awake_gain = {"max_hp": 60.0, "atk": 0.20, "aspd": 0.10}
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
		"strikes": [HR_T],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_back_until = -1.0
	_fly.clear()
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	p.keep_vars(&"batter", self, [&"_landed", &"_back_r", &"_back_half", &"_back_mult"], [&"_back_until"])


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


func open_clip() -> Dictionary:
	return open_move(&"batter_open", C_OPEN, 1.0, {
		"on_start": _move_start, "on_end": _move_end, "events": [{"t": OP_TAP1, "fn": _open_tap}, {"t": OP_TAP2, "fn": _open_tap}]})


func _open_tap(p: Player) -> void:
	Sfx.play(&"keg_kick", 0.2, 2.0)
	_fx_tap(p)


func _win_point(_p: Player) -> void:
	Sfx.play(&"swing_2", 0.35, 1.1)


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


## He waits for the pitch: the end of the bat draws small circles behind him; every few seconds he lets it down off the
## shoulder for a slow half swing, sights along it over the plate, and has it back up at once.
const HABIT := 4.3
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var c := fposmod(_rested(p, time), HABIT)
	var h := smoothstep(2.35, 2.78, c) * (1.0 - smoothstep(3.2, 3.62, c))
	out[Rig.WEAPON_F] += 6.0 * sin(time * 3.4) * (1.0 - h)
	out[Rig.ELBOW_F] += 3.0 * cos(time * 3.4)
	if c > 2.0:
		# a breath back before it, a little too far up after it
		var back := smoothstep(2.0, 2.3, c) * (1.0 - smoothstep(2.35, 2.55, c))
		var over := smoothstep(3.4, 3.66, c) * (1.0 - smoothstep(3.66, 4.15, c))
		out[Rig.ARM_F] += 171.0 * h + 6.0 * back - 5.0 * over
		out[Rig.ELBOW_F] += -91.0 * h - 18.0 * back + 6.0 * over
		out[Rig.WEAPON_F] += 142.0 * h + 26.0 * back - 18.0 * over
		out[Rig.TORSO] += 13.0 * h - 8.0 * back - 3.0 * over
		out[Rig.SPINE] += 5.0 * h - 6.0 * back
		out[Rig.HEAD] += -9.0 * h + 7.0 * back
		out[Rig.TWIST] += 6.0 * h - 3.0 * back
		Rig.plant(out, out, 5.0 * h - 5.0 * back - 1.5 * over, 3.5 * h + 1.5 * back)
	_on(out)


## The bat trails behind him, level, and nods with every stride a beat late; the arm that carries it only answers.
func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * STRIDE_K
	Rig.run(out, stance, ph, run_style)
	out[Rig.ARM_F] = -50.0 + sin(ph + 1.9) * 15.0
	out[Rig.ELBOW_F] = 20.0 + sin(ph + 1.3) * 12.0
	out[Rig.WEAPON_F] = -98.0 + sin(ph * 2.0 - 1.3) * 9.0 - out[Rig.ARM_F] - out[Rig.ELBOW_F]
	out[Rig.WEAPON_B] = 90.0 - out[Rig.ARM_B] - out[Rig.ELBOW_B]


static func _on(out: PackedFloat32Array) -> void:
	out[Rig.WEAPON_B] = -out[Rig.ARM_B] - out[Rig.ELBOW_B]


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("방망이 세 번", "두 번 휘두르고, 세 번째는 공을 던져 올려 친다. 친 공은 날아가 맞고 옆 적에게 한 번 튄다.",
			[["첫째", MULT[0], "b1"], ["둘째", MULT[1], "b2"], ["셋째 방망이와 공", "%s + %s" % [pct(MULT[2]), pct(BALL_MULT)], "b3"]], [["닿는 거리", share(REACH[0])], ["공이 나는 거리", share(BALL_RANGE)]]),
		fact("특성", "받아치기", "방망이에 닿은 적의 탄은 가까운 적에게 되날아간다. 탄이 오면 저절로 휘두른다.",
			[["되날아간 탄", pct(BACK_MULT), "t_back"], ["날아가는 거리", "화면 끝까지"]]),
		fact("스킬", skill_label, "크게 쳐서 적을 날려 보낸다. 날아간 적에 부딪힌 적도 다친다. 준비하는 동안 덜 아프다.",
			[["한 적에게", pct(HR_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["부딪힌 적에게", pct(FLY_MULT)], ["날아가는 거리", share(FLY)], ["준비 동안 받는 피해", "-" + pct(HR_GUARD), "t_guard"]]),
		fact("각성", awaken_name, "방망이가 커지고, 홈런을 치면 공 다섯 개가 부채꼴로 함께 날아간다.",
			gain_nums(awake_gain, awake_heal) + [["방망이의 힘", num(AW_BAT) + "배"], ["닿는 거리", num(AW_REACH) + "배"], ["공 %d개" % FAN.size(), "하나에 " + pct(FAN_MULT)], ["쿨타임", sec(AW_CD), "a_cd"]]),
		fact("강점", "", "쏘는 적에게 강하다. 날아온 탄을 막으면서 그대로 돌려준다."),
		fact("약점", "", "탄을 쏘지 않는 적에게 둘러싸이면 되받아칠 것이 없다. 휘두르는 동안 느리다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 두 번 휘두르고 공을 쳐서 날린다", "특성 · 받아치기: 날아온 탄을 되돌려 %s" % pct(BACK_MULT), "스킬 · 홈런: %s로 쳐서 멀리 날려 보낸다" % pct(HR_MULT)]


func awaken_lines() -> Array[String]:
	return ["방망이가 커져 %s 멀리, %s 세게 친다" % [pct(AW_REACH - 1.0), pct(AW_BAT - 1.0)], "홈런을 치면 공 다섯 개가 함께 날아간다", "공은 %s씩 주고, 홈런 쿨은 %s가 된다" % [pct(FAN_MULT), sec(AW_CD)]]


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


## A shell that is still high up is nobody's, and one that is about to burst neither.
static func _in_reach(pr: Projectile) -> bool:
	return pr.team == 1 and not pr.dead and (not pr.lob or (pr.height <= SHELL_H and pr.age > pr.lob_dur * 0.5 and pr.lob_dur - pr.age > SHELL_LATE))


func _hit_back(p: Player) -> void:
	var list := p.world.projectiles
	for i in list.size():
		var pr := list[i]
		if _in_reach(pr) and Mx.in_sector(pr.position, p.position, _back_r, p.aim, _back_half, pr.radius + 4.0):
			_send_back(p, pr)


func _send_back(p: Player, pr: Projectile) -> void:
	# a shell comes down on him: it meets the bat in front of him, not over his head
	var at := p.position + p.aim * SHELL_AT if pr.lob else pr.position
	var up := minf(pr.height, 46.0)
	pr.dead = true
	var to := p.world.nearest_enemy(at)
	var dir := (to.position - at).normalized() if to != null and to.position.distance_squared_to(at) > 1.0 else p.aim
	var h := Hit.make(&"proc", _back_mult, &"shot").with_tag(&"batter_back").with_knock(26.0).with_accent(Pal.BATTER)
	h.melee = false
	Tally.made(h, &"trait:batter:harder", _back_mult / BACK_MULT)
	p.world.shoot({"team": 0, "pos": at, "vel": dir * BACK_SPEED, "radius": 11.0, "range": BACK_RANGE, "hit": h,
		"height": up, "draw_fn": _draw_shot_back})
	_fx_back(p, at + Vector2(0.0, -up), dir)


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

## He starts to swing from as far as he now reaches.
func engage() -> float:
	return engage_range * _reach(0) / REACH[0]


func _reach(step: int) -> float:
	return REACH[step] * (AW_REACH if awakened else 1.0)


func _bat_mult() -> float:
	return AW_BAT if awakened else 1.0


func _swing_hit(p: Player, step: int, feel: StringName, hop: float) -> Hit:
	var r := _reach(step)
	_open_back(p, r, HALF[step])
	var h := Hit.make(&"basic", MULT[step] * _bat_mult(), feel).with_tag(_acts[step].id).with_knock(KNOCK[step], hop)
	h.swing_id = p.begin_swing(h.tag)
	Tally.made(h, Tally.AWAKEN, _bat_mult())
	return _strike(p, h, r, HALF[step], step)


## p.melee(), with the end of the bat told apart (전용: 방망이 끝으로).
func _strike(p: Player, h: Hit, reach: float, half: float, step: int) -> Hit:
	if has_trait(&"tip"):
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
	Tally.made(h, &"trait:batter:far", h.mult / mult)
	if has_trait(&"harder"):
		h.mult *= 1.0 + TR_BACK_BALL
		Tally.made(h, &"trait:batter:harder", 1.0 + TR_BACK_BALL)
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
	if jumps == 0 and has_trait(&"bounce"):
		h = h.clone()
		h.by = &"trait:batter:bounce"        # the last body is the one the card adds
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
	var bat := Hit.make(&"skill", HR_MULT * _bat_mult(), &"heavy").with_tag(&"batter_hr")
	Tally.made(bat, Tally.AWAKEN, _bat_mult())
	if has_trait(&"guard"):
		bat.mult *= 1.0 + TR_GUARD_UP
		Tally.made(bat, &"trait:batter:guard", 1.0 + TR_GUARD_UP)
	_homer(p, bat, r, FLY_MULT * (1.0 + (TR_CRASH if has_trait(&"crash") else 0.0)))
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
			var off := FLY_ELITE if e.big() else 1.0
			e.stun(FLY_STUN * (1.0 if e.leads() else off))      # (a leader shortens it by himself)
			e.knockback(d, FLY * off, 26.0)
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
		for x: Enemy in p.world.enemies_in_capsule(a, b, float(f.r) + FLY_PAD + (TR_CRASH_PAD if has_trait(&"crash") else 0.0)):
			if _fly_seen.has(x.get_instance_id()):
				continue
			_fly_seen[x.get_instance_id()] = true
			_fx_crash(b.lerp(x.position, 0.5), f.dir)
			var h := Hit.make(&"proc", _fly_mult, &"medium").with_tag(&"batter_crash").with_dir(f.dir).with_origin(b).with_knock(46.0).with_accent(Pal.BATTER)
			Tally.made(h, &"trait:batter:crash", _fly_mult / FLY_MULT)
			p.world.hit_one(x, h)
		if not on:
			_fly.remove_at(i)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	skill_cd = AW_CD
	gain(p, awake_gain, awake_heal)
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
			"detail": "튕길 때마다 화면 폭의 1/3쯤 안의 적에게 가고 피해는 줄지 않는다. 각성한 홈런의 공도 한 번 더 튕긴다.",
		},
		{
			"id": &"stun", "name": "단단한 공", "group": "유", "build": "평타", "rarity": Rarity.RARE,
			"desc": "공에 맞은 적이 %s 기절한다" % sec(TR_STUN),
			"detail": "세 번째 평타로 친 공, 튕긴 공, 각성한 홈런의 공에 붙는다. 정예는 %s 그대로 기절한다." % sec(TR_STUN),
		},
		{
			"id": &"far", "name": "쭉 뻗는 공", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "공이 %s 더 멀리 날고 피해 +%s" % [pct(TR_FAR), pct(TR_FAR_DMG)],
			"detail": "화면 폭의 3/5쯤에서 9/10쯤까지 날아간다. 각성한 홈런의 공도 같다. 피해 +%s는 튕긴 공에도 붙는다." % pct(TR_FAR_DMG),
		},
		{
			"id": &"harder", "name": "더 센 받아치기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "받아친 탄 %s, 내가 친 공 피해 +%s" % [pct(TR_BACK), pct(TR_BACK_BALL)],
			"detail": "평타와 홈런에 되날아간 탄은 공격력 %s 대신 %s 피해를 준다. 세 번째 평타로 친 공과, 각성한 홈런의 공도 %s 더 아프다." % [pct(BACK_MULT), pct(TR_BACK), pct(TR_BACK_BALL)],
		},
		{
			"id": &"guard", "name": "참았다가 치기", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "준비할 때 피해 -%s, 홈런 피해 +%s" % [pct(TR_GUARD), pct(TR_GUARD_UP)],
			"detail": "홈런을 시작해서 방망이가 맞을 때까지 %s 동안이다. 원래 %s 줄어들던 받는 피해가 %s 줄어든다. 방망이에 맞은 적은 피해를 %s 더 받는다." % [sec(HR_T * HR_DUR), pct(HR_GUARD), pct(TR_GUARD), pct(TR_GUARD_UP)],
		},
		{
			"id": &"tip", "name": "방망이 끝으로", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "방망이 끝에 맞은 적은 피해 +%s" % pct(TR_TIP),
			"detail": "방망이가 닿는 거리의 %s보다 멀리 있는 적이다. 평타와 홈런의 방망이 모두 되고, 정예와 보스도 같다." % pct(TR_TIP_FROM),
		},
		{
			"id": &"crash", "name": "더 세게 부딪히기", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "날아간 적이 부딪히는 피해 +%s" % pct(TR_CRASH),
			"detail": "공격력 %s이던 피해가 %s가 되고, 날아가며 스친 적도 부딪힌다. 홈런에 쓰러진 적도 날아가 부딪힌다." % [pct(FLY_MULT), pct(FLY_MULT * (1.0 + TR_CRASH))],
		},
		{
			"id": &"streak", "name": "세 번 다 맞히기", "group": "유", "build": "평타", "rarity": Rarity.RARE,
			"desc": "평타 셋을 다 맞히면 %s 공격 속도 +%s" % [sec(TR_STREAK_T), pct(TR_STREAK)],
			"detail": "평타 셋을 이어서 모두 방망이로 맞혀야 한다. %s 안에 또 해내면 %s를 새로 센다." % [sec(TR_STREAK_T), sec(TR_STREAK_T)],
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
		Tally.more(h, &"trait:batter:tip", 1.0 + TR_TIP)
		h.accent = Pal.BATTER


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"back", "kind": "trait", "name": "받아치기", "desc": "평타가 날아온 탄을 되돌린다. %s" % pct(LEG_BACK_MULT),
			"detail": "화면 폭의 1/6쯤 안에 든 탄은 뒤에서 온 것까지 모두 받아친다. 가장 가까운 적이 공격력 %s 피해를 받는다." % pct(LEG_BACK_MULT),
			"apply": func(p: Player) -> void: _legacy(p, &"back"),
		},
		{
			"id": &"ball", "kind": "basic", "name": "공 치기", "desc": "평타 %s번마다 공을 쳐서 날린다. %s" % [str(LEG_BALL_EVERY), pct(LEG_BALL_MULT)],
			"detail": "빗나간 평타도 세고, 센 수는 다음 스테이지로 이어진다. 앞으로 화면 폭의 3/5쯤 날아가 공격력 %s 피해를 준다. 특성·프리즘 피해로 친다." % pct(LEG_BALL_MULT),
			"apply": func(p: Player) -> void: _legacy(p, &"ball"),
		},
		{
			"id": &"homer", "kind": "skill", "name": "홈런", "desc": "크게 쳐서 날려 보낸다. %s, 쿨타임 %s" % [pct(LEG_HR_MULT), sec(LEG_HR_CD)],
			"detail": "맞은 적은 날아가 %s 기절한다. 날아간 적에 부딪힌 다른 적은 한 번만 공격력 %s 피해를 받는다." % [sec(FLY_STUN), pct(FLY_MULT)],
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
			p.keep_vars(&"batter_back", self, [&"_back_r", &"_back_half", &"_back_mult"], [&"_back_until"])
		&"ball":
			_leg_n = 0
			p.off_owner(&"legacy_batter_ball")
			p.on(&"basic_swing", _leg_ball, &"legacy_batter_ball")
			p.keep_vars(&"batter_ball", self, [&"_leg_n"])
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
		"strikes": [LEG_HR_T],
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
	SkinLook.fist(ci, j, true, 3.1 * s)
	if absf(wrapf(j.w_b, -PI, PI)) < 0.8:
		SkinLook.fist(ci, j, false, 3.1 * s)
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
# All of it is drawn by hand: tools/fx/jobs/batter.py. Wood on leather and the dirt of the infield, nothing else.

static var A_SWING := Brush.art(&"batter", &"swing")
static var A_BIG := Brush.art(&"batter", &"big")
static var A_TAIL := Brush.art(&"batter", &"tail")
static var A_SHOT := Brush.art(&"batter", &"shot")
static var A_CRACK := Brush.art(&"batter", &"crack")
static var A_COIL := Brush.art(&"batter", &"coil")
static var A_DUST := Brush.art(&"batter", &"dust")


## The dirt goes up at `at`, most of it to the side `way` (the sign counts).
func _fx_dirt(at: Vector2, way: float, r: float, life: float = 0.3) -> void:
	G.fx.play(A_DUST, at, Vector2(-1.0 if way < 0.0 else 1.0, 0.0), r, life, {"col": Pal.BATTER, "under": true, "flip": way < 0.0})


## The ball leaves the bat at `at`.
func _fx_crack(at: Vector2, dir: Vector2, r: float, life: float) -> void:
	G.fx.play(A_CRACK, at, dir, r, life, {"col": Pal.BATTER})


## The end of the bat on the plate.
func _fx_tap(p: Player) -> void:
	var tip := p.to_world(p.j.tip(Look.reach(awakened) * 0.9))
	_fx_dirt(Vector2(tip.x, p.position.y + 3.0), float(p.facing), 26.0, 0.24)


## Level in front of him, flat on the air: the barrel is the fat end, the thin one stays clear of his face.
func _fx_flat(p: Player, r: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -42.0), p.aim.angle() + 0.2 * float(p.facing), r * 1.06, 150.0,
		{"col": Pal.BATTER, "thick": 27.0, "life": 0.17, "sweep": -float(p.facing), "squash": 0.38, "follow": p, "art": A_SWING})


## Straight down in front of him, and the dirt jumps where the end of the bat stops.
func _fx_down(p: Player, r: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -40.0), p.aim.angle() + 0.05 * float(p.facing), r, 128.0,
		{"col": Pal.BATTER, "thick": 29.0, "life": 0.17, "sweep": float(p.facing), "squash": 0.94, "follow": p, "art": A_SWING})
	_fx_dirt(p.position + p.aim * (r * 0.74) + Vector2(0.0, 3.0), p.aim.x, 38.0, 0.28)


## From low behind him up over his front shoulder; the crack where the ball sat on the bat.
func _fx_up(p: Player, r: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -46.0), p.aim.angle() - 0.25 * float(p.facing), r * 1.05, 176.0,
		{"col": Pal.BATTER, "thick": 31.0, "life": 0.18, "sweep": -float(p.facing), "squash": 0.78, "follow": p, "art": A_SWING})
	_fx_crack(p.position + p.aim * 62.0 + Vector2(0.0, -58.0), p.aim, 27.0, 0.15)
	_fx_dirt(p.position - p.aim * 14.0 + Vector2(0.0, 3.0), -p.aim.x, 24.0, 0.22)


## A stroke of the brush behind something that flies: three drawings take turns. `w` = its width.
static func _draw_tail(ci: CanvasItem, c: Vector2, d: Vector2, ln: float, w: float, age: float) -> void:
	if ln > 12.0:
		Brush.line(ci, A_TAIL, int(age * 24.0) % 3, 0, c - d * ln, c + d * 1.0, w, Pal.BATTER)


func _draw_ball(pr: Projectile) -> void:
	var d := pr.vel.normalized()
	var sink := smoothstep(0.0, 200.0, pr.travelled)
	# it leaves from the bat, a little ahead of where it is reckoned
	var c := Vector2(0.0, -lerpf(pr.height, 34.0, sink)) + d * (34.0 * (1.0 - sink))
	_draw_tail(pr, c, d, minf(pr.travelled, 92.0), 19.0, pr.age)
	Look.ball(pr, c, Look.BALL_R, pr.age * 26.0)


## From body to body in a hop.
func _draw_ball_jump(pr: Projectile) -> void:
	var u := clampf(pr.travelled / maxf(pr.max_range - 40.0, 1.0), 0.0, 1.0)
	var c := Vector2(0.0, -34.0 - 40.0 * 4.0 * u * (1.0 - u))
	var d := (pr.vel.normalized() + Vector2(0.0, -(1.0 - 2.0 * u) * 0.8)).normalized()
	_draw_tail(pr, c, d, minf(pr.travelled, 58.0), 16.0, pr.age)
	Look.ball(pr, c, Look.BALL_R, pr.age * 22.0)


## Nobody left to jump to: it pops up off the body and is gone, not back over his own face. (Only the ball itself: his gear.)
func _fx_ball_off(at: Vector2, vel: Vector2) -> void:
	var side := -signf(vel.x) if absf(vel.x) > 1.0 else 1.0
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		Look.ball(ci, at + Vector2(side * 22.0 * t, -38.0 - 130.0 * t + 56.0 * t * t), Look.BALL_R * (1.0 - 0.35 * t * t), t * 9.0), 0.26)


## A shot that goes home: it tumbles, and it is his now.
func _draw_shot_back(pr: Projectile) -> void:
	var c := Vector2(0.0, -pr.height)
	var d := pr.vel.normalized()
	_draw_tail(pr, c - d * 8.0, d, minf(pr.travelled + 6.0, 88.0), 24.0, pr.age)
	Brush.put(pr, A_SHOT, int(pr.age * 18.0) % 3, 0, c, d, 14.0, Pal.BATTER, Brush.PLAIN, 1.0, d.x < 0.0)


func _fx_back(_p: Player, at: Vector2, dir: Vector2) -> void:
	_fx_crack(at, dir, 40.0, 0.18)
	G.fx.kick(dir, 5.0)
	G.world.add_hitstop(0.06)
	Sfx.play(&"keg_kick", 1.0, 1.7)
	Sfx.play(&"heavy_batter", 0.8, 1.1)
	G.haptic(1)


## Three for three: the bat's end whirls once.
func _fx_streak(p: Player) -> void:
	Sfx.play(&"ui_ready", 0.5, 1.2)
	_fx_coil(p, 26.0, 0.24)


## The air hangs behind the end of the bat.
func _fx_coil(p: Player, r: float, life: float) -> void:
	var tip := p.to_world(p.j.tip(Look.reach(awakened) - 6.0))
	G.fx.play(A_COIL, tip, Vector2(float(p.facing), 0.0), r, life, {"col": Pal.BATTER, "follow": p, "flip": p.facing < 0})


## The front foot leaves the floor: what it kicks up behind him.
func _fx_hr_wind(p: Player) -> void:
	_fx_dirt(p.position + Vector2(-8.0 * float(p.facing), 3.0), -float(p.facing), 26.0, 0.28)


## Fully drawn.
func _fx_hr_set(p: Player) -> void:
	_fx_coil(p, 34.0, 0.16)


## The home run: the whole barrel, all the way round the front; the ground opens under his feet.
func _fx_hr(p: Player, r: float) -> void:
	var fx := G.fx
	var sw := -float(p.facing)
	fx.slash(p.position + Vector2(0.0, -36.0), p.aim.angle(), r * 1.04, 206.0,
		{"col": Pal.BATTER, "thick": 47.0, "life": 0.23, "sweep": sw, "squash": 0.72, "follow": p, "art": A_BIG})
	_fx_crack(p.position + p.aim * (r * 0.62) + Vector2(0.0, -46.0), p.aim, 58.0, 0.2)
	_fx_dirt(p.position - p.aim * 18.0 + Vector2(0.0, 4.0), -p.aim.x, 58.0, 0.36)
	fx.kick(p.aim, 9.0)
	fx.shake(0.35)
	Sfx.play(&"keg_kick", 1.0, 1.2)


## One body flies into another.
func _fx_crash(at: Vector2, dir: Vector2) -> void:
	_fx_crack(at + Vector2(0.0, -34.0), dir, 32.0, 0.15)
	G.fx.kick(dir, 3.0)
	Sfx.play(&"hit_medium", 0.7, 0.9)


func _fx_leg_ball(p: Player) -> void:
	_fx_crack(p.position + p.aim * 34.0 + Vector2(0.0, -48.0), p.aim, 22.0, 0.14)


## Handed down: his bat comes round once in the fist of the other job.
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


## He shows where it will land.
func _fx_cine_point(p: Player) -> void:
	_fx_crack(p.to_world(p.j.tip(Look.TIP)), Vector2(float(p.facing) * 0.72, -0.7), 26.0, 0.2)


## The bat jumps to its new size in his hand: the air is thrown off it, the dirt off the floor.
func _fx_cine_grow(p: Player) -> void:
	_fx_coil(p, 62.0, 0.26)
	_fx_dirt(p.position + Vector2(0.0, 4.0), float(p.facing), 64.0, 0.4)
	G.fx.shake(0.3)


## Hit. The ball leaves the screen, and the dirt runs away from his feet to both sides.
func _fx_cine_hit(p: Player) -> void:
	var f := float(p.facing)
	var at := p.position + Vector2(f * 66.0, -62.0)
	var d := Vector2(f * 0.62, -0.78)
	G.fx.base_zoom = 1.0
	_fx_crack(at, d, 128.0, 0.26)
	G.fx.play_line(A_TAIL, at + d * 40.0, at + d * 900.0, 46.0, 0.16, {"col": Pal.BATTER})
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var c := at + d * (1500.0 * t)
		_draw_tail(ci, c, d, minf(1500.0 * t, 260.0), 34.0, t * 0.5)
		Look.ball(ci, c, 11.0, t * 30.0, 3.2), 0.5)
	G.fx.slash(p.position + Vector2(0.0, -46.0), -0.3 if p.facing > 0 else PI + 0.3, 134.0, 210.0,
		{"col": Pal.BATTER, "thick": 66.0, "life": 0.26, "sweep": -f, "squash": 0.8, "art": A_BIG})
	_fx_dirt(p.position + Vector2(f * 30.0, 6.0), f, 150.0, 0.44)
	_fx_dirt(p.position + Vector2(-f * 40.0, 6.0), -f, 104.0, 0.4)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
