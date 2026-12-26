extends Job
## 권투선수 — a headgear and two big gloves. He stands right in front of them and does not stop hitting.
##
## Basic: a one-two (two blows in one move), a low hook at the body with the hips turned in, and an uppercut
## out of a deep crouch that takes ordinary enemies off their feet. Trait 연속 주먹: every blow that lands makes
## him 3 % quicker, up to ten times; a pause empties it. Skill 주먹 소나기: his feet stay where they are, ten
## blows go out in a fan (who is hit by them cannot strike back), and one straight throws them back.
## Awakening 챔피언: bigger gloves, a thicker headgear, fourteen blows, and the straight leaves as a great glove
## that runs through everyone in line.
##
## The drawings are in boxer_look.gd. The state of the trait is IN the gloves: they fill with the bright green.
##
## HOW THE MOVES ARE KEYED. Keys.k(): the arms as [upper arm, elbow, glove], the glove's angle ABSOLUTE
## (0 = down, 90 = forward, 180 = up): mostly the forearm's own line. Front arm = jab and hook, back arm =
## cross, uppercut and the straight, so each blow is loaded by the one before it.
## The shower is not a clip: its length can grow while it runs, so _rain_pose() draws both arms from its clock.

const Look := preload("res://src/jobs/boxer_look.gd")

# --- trait: 연속 주먹 ---
const COUNT_MAX := 10
const COUNT_ASPD := 0.03
const COUNT_KEEP := 2.5           # s without a hit before it is gone

# --- basics ---
const DUR: Array[float] = [0.48, 0.50, 0.58]
const JAB_T := 0.20
const STRIKE: Array[float] = [0.49, 0.40, 0.45]
const REACH: Array[float] = [90.0, 94.0, 86.0]
const HALF: Array[float] = [48.0, 86.0, 56.0]
const MULT: Array[float] = [0.55, 1.0, 1.4]
const UP_LAUNCH := 44.0
const UP_STUN := 0.4              # he who comes down from it needs that long
const UP_STUN_BIG := 0.15         # an elite, the leader of a boss round: he stays on his feet
const WIDE_AWAKE := 0.12          # awakened: the bigger gloves reach that much further

# --- skill ---
const RAIN_N := 10
const RAIN_N_AWAKE := 14
const RAIN_GAP := 0.09
const RAIN_GAP_AWAKE := 0.076
const RAIN_T0 := 0.16             # the first blow
const RAIN_REST := 0.05           # ... and the breath after the last
const RAIN_MULT := 0.32
const RAIN_STUN := 0.25           # nobody strikes back between two blows (the big ones do: _no_hold)
const RAIN_REACH := 125.0
const RAIN_HALF := 48.0
const RAIN_DUR := 2.4             # never reached: the clock ends it
const STR_DUR := 0.66
const STR_T := 0.36
const STR_MULT := 1.5
const STR_REACH := 135.0
const STR_HALF := 52.0
const STR_KNOCK := 150.0
const SHOCK_LEN := 340.0          # awakened: the straight runs on
const SHOCK_HALF := 44.0
const SHOCK_TIME := 0.2
## Where in the fan each blow goes (degrees off the aim, + = up).
const FAN: Array[float] = [4.0, -15.0, 17.0, -4.0, 25.0, -24.0, 9.0, -10.0, 20.0, -19.0]

const CINE_DUR := 1.7
const CINE_T_JAB := 0.13
const CINE_T_CROSS := 0.24
const CINE_T_GROW := 0.50
const CINE_T_RAISE := 0.68

# --- job-only augments ---
const TR_MORE := 14
const TR_SLOW_STEP := 0.5
const TR_THIRD := 0.4
const TR_GUARD := 0.4
const TR_AIR := 0.2
const TR_AIR_H := 2.0
const TR_COUNTER := 0.6
const TR_COUNTER_KEEP := 3.0
const TR_REACH := 0.2
const TR_EXTRA := 2
const TR_EXTRA_MAX := 6

# --- handed down to another job ---
const LEG_COUNT_MAX := 6
const LEG_COUNT_ASPD := 0.02
const LEG_FLY_EVERY := 4
const LEG_FLY_MULT := 0.8
const LEG_FLY_LEN := 200.0
const LEG_FLY_HALF := 26.0
const LEG_FLY_KNOCK := 60.0
const LEG_RAIN_CD := 12.0
const LEG_RAIN_N := 7
const LEG_RAIN_MULT := 0.25
const LEG_RAIN_LAST := 1.05
const LEG_RAIN_DUR := 1.06
const LEG_RAIN_T0 := 0.13         # s
const LEG_RAIN_GAP := 0.085       # s
const LEG_RAIN_T := 0.80          # of the action: the straight

## The guard: both gloves up in front of the chest, the front one further out, the knees loose.
const F0: Array[float] = [58.0, 62.0, 120.0]
const B0: Array[float] = [-14.0, 106.0, 92.0]
static var STANCE_K: PackedFloat32Array = Rig.pose(Keys.arms(F0, B0, {
	"torso": 13, "spine": 13, "head": -11, "twist": 2, "squash": -0.03, "legF": 38, "kneeF": 36, "legB": -20, "kneeB": 22,
}))
static var RUN_K: Dictionary = Rig.run_style({"lean": 17.0, "arm_swing": 10.0, "elbow": 60.0, "knee": 64.0, "bob": 3.6, "sink": 3.0,
	"sq": 0.03, "cycle_px": TAU / Player.RUN_PHASE_PER_PX})

## 1. One-two: the front glove shot out and back, the back glove right behind it with the whole body.
static var C_ONETWO: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [-30, 142, 112], [-4, 122, 118], {"torso": -4, "spine": -5, "twist": -5, "squash": -0.06, "rootX": -5, "head": 4, "legF": 36, "kneeF": 40, "legB": -8, "kneeB": 31}),
	Keys.k(0.10, [-62, 152, 92], [-2, 124, 122], {"torso": -10, "spine": -9, "twist": -8, "squash": -0.09, "rootX": -8, "head": 9, "legF": 41, "kneeF": 48, "legB": -4, "kneeB": 40}, "out_quad"),
	Keys.k(0.155, [-56, 146, 92], [-6, 122, 118], {"torso": 3, "spine": -3, "twist": -3, "squash": -0.08, "rootX": 1, "head": 2, "legF": 46, "kneeF": 58, "legB": -8, "kneeB": 38}, "in_quad"),
	Keys.k(JAB_T, [94, -4, 90], [-46, 138, 98], {"torso": 20, "spine": 9, "twist": 9, "squash": -0.05, "rootX": 8, "head": -13, "legF": 44, "kneeF": 48, "legB": -36, "kneeB": 0, "strAF": 0.34, "strLB": 0.06}, "in_cubic", 1),
	Keys.k(0.25, [94, -4, 90], [-54, 142, 96], {"torso": 21, "spine": 9, "twist": 9, "squash": -0.05, "rootX": 8, "head": -13, "legF": 44, "kneeF": 48, "legB": -36, "kneeB": 0, "strAF": 0.26, "strLB": 0.06}, "linear", 1),
	Keys.k(0.36, [56, 48, 104], [-84, 152, 88], {"torso": -3, "spine": -8, "twist": 10, "squash": -0.09, "rootX": 1, "head": 6, "legF": 44, "kneeF": 54, "legB": -14, "kneeB": 34}, "in_out_quad"),
	Keys.k(0.43, [30, 74, 100], [-92, 150, 86], {"torso": 4, "spine": -8, "twist": 5, "squash": -0.10, "rootX": 5, "head": 3, "legF": 49, "kneeF": 62, "legB": -14, "kneeB": 34}, "in_quad"),
	Keys.k(STRIKE[0], [-44, 122, 80], [97, -5, 91], {"torso": 38, "spine": 16, "twist": -13, "squash": -0.06, "rootX": 15, "head": -22, "legF": 52, "kneeF": 52, "legB": -44, "kneeB": 0, "strAB": 0.42, "strLB": 0.12}, "in_cubic", 1),
	Keys.k(0.57, [-46, 124, 80], [97, -5, 91], {"torso": 39, "spine": 16, "twist": -13, "squash": -0.07, "rootX": 15, "head": -22, "legF": 52, "kneeF": 52, "legB": -44, "kneeB": 0, "strAB": 0.32, "strLB": 0.12}, "linear", 1),
	Keys.k(0.70, [-20, 110, 92], [84, 16, 98], {"torso": 24, "spine": 8, "twist": -8, "squash": -0.02, "rootX": 10, "head": -11, "legF": 45, "kneeF": 44, "legB": -36, "kneeB": 0, "strLB": 0.04}, "out_back"),
	Keys.k(0.86, [34, 72, 108], [12, 96, 110], {"torso": 13, "spine": 8, "twist": -1, "squash": -0.03, "rootX": 4, "head": -8, "legF": 36, "kneeF": 34, "legB": -22, "kneeB": 14}, "in_out_quad"),
	Keys.k(1.0, F0, B0, {}, "out_quad"),
], {"lag": {"head": 0.025}})

## 2. The hook at the body: he dips under, the glove far out behind the hip, and the hips throw it round, low.
static var C_HOOK: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [-34, 44, 24], [2, 118, 122], {"torso": 12, "spine": 12, "twist": -6, "hips": -2, "squash": -0.10, "rootX": -2, "head": -4, "legF": 44, "kneeF": 56, "legB": -14, "kneeB": 38}),
	Keys.k(0.16, [-84, 22, -48], [16, 108, 124], {"torso": 20, "spine": 20, "twist": -12, "hips": -5, "squash": -0.17, "rootX": -6, "head": -12, "legF": 53, "kneeF": 72, "legB": -10, "kneeB": 56}, "out_quad"),
	Keys.k(0.29, [-94, 20, -58], [18, 108, 126], {"torso": 22, "spine": 22, "twist": -13, "hips": -5, "squash": -0.20, "rootX": -7, "head": -14, "legF": 55, "kneeF": 76, "legB": -9, "kneeB": 61}),
	Keys.k(0.33, [-66, 108, 44], [-20, 112, 100], {"torso": 32, "spine": 14, "twist": 0, "hips": 4, "squash": -0.16, "rootX": 6, "head": -18, "legF": 58, "kneeF": 72, "legB": -28, "kneeB": 34}, "out_quad"),
	Keys.k(0.365, [-20, 112, 84], [-46, 112, 76], {"torso": 38, "spine": 16, "twist": 6, "hips": 5, "squash": -0.15, "rootX": 11, "head": -25, "legF": 61, "kneeF": 69, "legB": -40, "kneeB": 12, "strLB": 0.06}, "linear"),
	Keys.k(STRIKE[1], [62, 30, 92], [-62, 116, 60], {"torso": 48, "spine": 20, "twist": 14, "hips": 6, "squash": -0.15, "rootX": 15, "head": -32, "legF": 64, "kneeF": 68, "legB": -50, "kneeB": 0, "strAF": 0.24, "strLB": 0.12}, "in_cubic"),
	Keys.k(0.47, [72, 40, 114], [-64, 116, 58], {"torso": 50, "spine": 21, "twist": 15, "hips": 6, "squash": -0.16, "rootX": 15, "head": -33, "legF": 64, "kneeF": 68, "legB": -50, "kneeB": 0, "strAF": 0.16, "strLB": 0.12}),
	Keys.k(0.60, [70, 62, 134], [-52, 116, 70], {"torso": 34, "spine": 13, "twist": 11, "hips": 3, "squash": -0.08, "rootX": 11, "head": -20, "legF": 55, "kneeF": 60, "legB": -39, "kneeB": 2, "strLB": 0.06}, "out_back"),
	Keys.k(0.78, [62, 62, 124], [-28, 110, 84], {"torso": 20, "spine": 12, "twist": 5, "squash": -0.04, "rootX": 5, "head": -12, "legF": 42, "kneeF": 42, "legB": -28, "kneeB": 12}, "in_out_quad"),
	Keys.k(1.0, F0, B0, {}, "settle"),
], {"lag": {"head": 0.025}})

## 3. The uppercut: all the way down over the knees, the glove by the shin, and up with everything he has.
static var C_UPPER: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [46, 74, 122], [-34, 70, 34], {"torso": 18, "spine": 15, "twist": 5, "squash": -0.12, "rootX": 1, "head": -8, "legF": 50, "kneeF": 70, "legB": 2, "kneeB": 62}),
	Keys.k(0.18, [44, 88, 134], [-52, 56, 0], {"torso": 34, "spine": 25, "twist": 9, "hips": 2, "squash": -0.23, "rootX": 3, "head": -18, "legF": 60, "kneeF": 95, "legB": 8, "kneeB": 84}, "out_quad"),
	Keys.k(0.34, [44, 90, 136], [-58, 52, -8], {"torso": 38, "spine": 27, "twist": 10, "hips": 2, "squash": -0.27, "rootX": 4, "head": -20, "legF": 62, "kneeF": 99, "legB": 10, "kneeB": 89}),
	Keys.k(0.40, [20, 90, 110], [-26, 76, 40], {"torso": 20, "spine": 6, "twist": 2, "squash": -0.10, "rootX": 6, "head": -8, "legF": 42, "kneeF": 52, "legB": -8, "kneeB": 38}, "in_quad"),
	Keys.k(STRIKE[2], [-52, 66, 10], [126, 34, 164], {"torso": -12, "spine": -18, "twist": -9, "hips": 3, "squash": 0.16, "rootX": 9, "rootY": -7, "head": 0, "legF": 20, "kneeF": 2, "legB": -24, "kneeB": 4, "strAB": 0.24, "strLB": 0.08}, "in_cubic"),
	Keys.k(0.53, [-58, 62, 2], [132, 34, 170], {"torso": -16, "spine": -20, "twist": -10, "hips": 3, "squash": 0.15, "rootX": 9, "rootY": -10, "head": -1, "legF": 20, "kneeF": 4, "legB": -24, "kneeB": 8, "strAB": 0.14, "strLB": 0.08}),
	Keys.k(0.66, [-44, 72, 20], [138, 40, 178], {"torso": -11, "spine": -12, "twist": -6, "squash": 0.06, "rootX": 7, "rootY": -4, "head": 2, "legF": 22, "kneeF": 10, "legB": -22, "kneeB": 12}, "out_quad"),
	Keys.k(0.82, [18, 80, 88], [58, 84, 140], {"torso": 8, "spine": 6, "twist": 0, "squash": -0.08, "rootX": 4, "head": -4, "legF": 36, "kneeF": 38, "legB": -18, "kneeB": 22}, "in_out_quad"),
	Keys.k(1.0, F0, B0, {}, "out_quad"),
], {"lag": {"head": 0.03}})

## The body of the shower: low and wide over planted feet (the arms are put in by _rain_pose).
static var RAIN_BODY: PackedFloat32Array = Rig.pose({
	"torso": 22, "spine": 8, "head": -15, "squash": -0.09, "rootX": 6, "legF": 50, "kneeF": 52, "legB": -40, "kneeB": 0,
}, STANCE_K)

## The straight at its end: he winds right up on the back leg while the front glove measures.
static var C_STRAIGHT: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [40, 70, 106], [-60, 146, 86], {"torso": 8, "spine": 0, "twist": 5, "squash": -0.10, "rootX": 2, "head": -4, "legF": 46, "kneeF": 52, "legB": -24, "kneeB": 20}),
	Keys.k(0.16, [82, 12, 94], [-92, 146, 74], {"torso": -20, "spine": -16, "twist": 12, "hips": -4, "squash": -0.14, "rootX": -12, "head": 12, "legF": 46, "kneeF": 40, "legB": -4, "kneeB": 50}, "out_quad"),
	Keys.k(0.28, [86, 8, 94], [-100, 146, 68], {"torso": -24, "spine": -18, "twist": 13, "hips": -4, "squash": -0.17, "rootX": -15, "head": 14, "legF": 47, "kneeF": 40, "legB": 0, "kneeB": 58}),
	Keys.k(0.32, [40, 60, 92], [-98, 146, 70], {"torso": 8, "spine": -8, "twist": 5, "hips": 2, "squash": -0.10, "rootX": 6, "head": 2, "legF": 64, "kneeF": 66, "legB": -26, "kneeB": 14}, "in_quad"),
	Keys.k(STR_T, [-66, 84, 22], [98, -6, 91], {"torso": 44, "spine": 18, "twist": -15, "hips": 4, "squash": -0.09, "rootX": 21, "head": -26, "legF": 62, "kneeF": 52, "legB": -48, "kneeB": 0, "strAB": 0.5, "strLB": 0.16}, "in_cubic", 1),
	Keys.k(0.50, [-70, 84, 18], [98, -5, 92], {"torso": 46, "spine": 19, "twist": -15, "hips": 4, "squash": -0.10, "rootX": 21, "head": -27, "legF": 62, "kneeF": 52, "legB": -48, "kneeB": 0, "strAB": 0.4, "strLB": 0.16}, "linear", 1),
	Keys.k(0.66, [-36, 104, 70], [84, 18, 100], {"torso": 27, "spine": 9, "twist": -9, "squash": -0.02, "rootX": 14, "head": -13, "legF": 51, "kneeF": 48, "legB": -39, "kneeB": 0, "strLB": 0.06}, "out_back"),
	Keys.k(0.84, [32, 74, 108], [10, 98, 110], {"torso": 14, "spine": 9, "twist": -2, "squash": -0.03, "rootX": 5, "head": -9, "legF": 37, "kneeF": 35, "legB": -23, "kneeB": 13}, "in_out_quad"),
	Keys.k(1.0, F0, B0, {}, "out_quad"),
], {"lag": {"head": 0.02}})

## The awakening: a one-two at nobody, down into a crouch where the gloves and the headgear swell, and up off
## the floor with both of them over his head.
static var C_CINE: Array = Rig.clip(STANCE_K, [
	Keys.k(0.0, [-30, 142, 112], [-4, 122, 118], {"torso": -4, "spine": -5, "twist": -5, "squash": -0.06, "rootX": -4, "head": 4, "legF": 36, "kneeF": 40, "legB": -8, "kneeB": 31}),
	Keys.k(0.10, [-62, 152, 92], [-2, 124, 122], {"torso": -10, "spine": -9, "twist": -8, "squash": -0.09, "rootX": -7, "head": 9, "legF": 41, "kneeF": 48, "legB": -4, "kneeB": 40}, "out_quad"),
	Keys.k(CINE_T_JAB, [94, -4, 90], [-46, 138, 98], {"torso": 20, "spine": 9, "twist": 9, "squash": -0.05, "rootX": 8, "head": -13, "legF": 44, "kneeF": 48, "legB": -36, "kneeB": 0, "strAF": 0.34}, "in_cubic", 1),
	Keys.k(0.16, [90, 4, 92], [-54, 142, 96], {"torso": 20, "spine": 8, "twist": 9, "squash": -0.05, "rootX": 8, "head": -13, "legF": 44, "kneeF": 48, "legB": -36, "kneeB": 0, "strAF": 0.1}, "out_quad"),
	Keys.k(0.21, [36, 70, 100], [-90, 152, 86], {"torso": -4, "spine": -9, "twist": 10, "squash": -0.09, "rootX": 1, "head": 6, "legF": 44, "kneeF": 54, "legB": -14, "kneeB": 34}, "in_out_quad"),
	Keys.k(CINE_T_CROSS, [-44, 122, 80], [97, -5, 91], {"torso": 38, "spine": 16, "twist": -13, "squash": -0.06, "rootX": 15, "head": -22, "legF": 52, "kneeF": 52, "legB": -44, "kneeB": 0, "strAB": 0.42}, "in_cubic", 1),
	Keys.k(0.29, [-44, 122, 80], [92, 2, 92], {"torso": 37, "spine": 15, "twist": -12, "squash": -0.06, "rootX": 15, "head": -22, "legF": 52, "kneeF": 52, "legB": -44, "kneeB": 0, "strAB": 0.12}, "out_quad"),
	Keys.k(0.40, [30, 84, 100], [4, 92, 90], {"torso": 34, "spine": 26, "twist": 2, "squash": -0.24, "rootX": 5, "head": 2, "legF": 60, "kneeF": 95, "legB": 6, "kneeB": 82}, "in_out_quad"),
	Keys.k(0.47, [26, 86, 98], [0, 94, 88], {"torso": 38, "spine": 28, "twist": 2, "squash": -0.28, "rootX": 5, "head": 4, "legF": 62, "kneeF": 99, "legB": 8, "kneeB": 86}),
	Keys.k(CINE_T_GROW, [44, 70, 106], [18, 78, 98], {"torso": 24, "spine": 16, "twist": 2, "squash": -0.12, "rootX": 5, "head": -6, "legF": 54, "kneeF": 78, "legB": -2, "kneeB": 66}, "out_back"),
	Keys.k(0.61, [24, 88, 98], [-4, 96, 88], {"torso": 38, "spine": 28, "twist": 2, "squash": -0.27, "rootX": 5, "head": 2, "legF": 62, "kneeF": 99, "legB": 8, "kneeB": 86}, "in_out_quad"),
	Keys.k(CINE_T_RAISE, [142, 14, 158], [-138, -16, -156], {"torso": -4, "spine": -14, "squash": 0.18, "rootX": 5, "rootY": -20, "air": 1, "head": 0, "legF": 26, "kneeF": 40, "legB": -20, "kneeB": 46, "strAF": 0.16, "strAB": 0.16}, "in_cubic"),
	Keys.k(0.75, [146, 14, 162], [-142, -16, -160], {"torso": -6, "spine": -16, "squash": 0.14, "rootX": 5, "rootY": -24, "air": 1, "head": -2, "legF": 28, "kneeF": 46, "legB": -22, "kneeB": 52, "strAF": 0.1, "strAB": 0.1}, "out_quad"),
	Keys.k(0.82, [134, 26, 158], [-128, -28, -154], {"torso": 4, "spine": 0, "squash": -0.10, "rootX": 5, "head": 0, "legF": 38, "kneeF": 40, "legB": -24, "kneeB": 26}, "in_quad"),
	Keys.k(0.90, [140, 18, 158], [-134, -20, -154], {"torso": -2, "spine": -6, "squash": 0.02, "rootX": 4, "head": 0, "legF": 27, "kneeF": 14, "legB": -20, "kneeB": 12}, "out_back"),
	Keys.k(1.0, F0, B0, {}, "in_out_quad"),
])

## The colour of his reach ring and hits (Player.job_accent).
var accent: Color = Pal.BOXER

var _acts: Array[Dictionary] = []
var _act_rain: Dictionary = {}
var _act_str: Dictionary = {}
var _look_awake: bool = false
var _owner: Player = null         # the hero these numbers belong to (null: a picture of him)

# the count (trait)
var _n: int = 0
var _hit_at: float = -9.0         # the last blow that landed
var _drop_at: float = 0.0         # 전용 천천히 식기: the next one goes
var _full_at: float = -9.0        # when it was last full
# the harder blow after he was struck (전용 맞받아치기)
var _counter_until: float = -1.0
var _counter_key: int = 0
# 전용 세 번째 주먹: enemy id -> blows it has taken
var _third: Dictionary = {}
var _sid: int = 0                 # the one-two is ONE swing
# the shower
var _rn_t: float = 0.0
var _rn_i: int = 0
var _rn_n: int = 0
var _rn_more: int = 0

# --- what is drawn of it
var _fill: float = 0.0            # how full the gloves look (runs after the count)
var _pop: float = 0.0             # 1 → 0: the gloves a size larger (the count is full, he was struck, ...)

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_count: bool = false
var _leg_n: int = 0
var _leg_i: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"boxer"
	name = "권투선수"
	title = "쉬지 않는 주먹"
	tags = "근접 / 빠름 / 튼튼함"
	tagline = "바로 앞에 붙어서 쉬지 않고 때린다."
	glyph = "권"
	base_stats = {"max_hp": 155.0, "atk": 9.0, "aspd": 1.15, "move": 268.0, "def": 0.3, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "주먹 소나기"
	skill_icon = &"boxer_rain"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 150.0
	engage_range = 96.0
	stance = STANCE_K
	run_style = RUN_K
	awaken_name = "챔피언"
	awaken_title = "권투선수 각성"
	awaken_tagline = "글러브가 커지고, 주먹 소나기가 훨씬 길어진다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"boxer_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_ONETWO, "move": 0.85, "cancel": 0.74, "blend": 0.034,
			"aim_pose": 0.75, "aim_back": 1.0, "strike_t": STRIKE[0], "lunge": {"from": 0.12, "to": JAB_T, "dist": 30.0, "stop": 50.0},
			"events": [{"t": JAB_T, "fn": _jab_hit}, {"t": STRIKE[0], "fn": _cross_hit}],
		},
		{
			"id": &"boxer_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_HOOK, "move": 0.8, "cancel": 0.68, "blend": 0.034,
			"aim_pose": 0.5, "aim_back": 0.0, "strike_t": STRIKE[1], "lunge": {"from": 0.30, "to": STRIKE[1] - 0.01, "dist": 28.0, "stop": 48.0},
			"events": [{"t": STRIKE[1] - 0.06, "fn": _snd_hook}, {"t": STRIKE[1], "fn": _hook_hit}],
		},
		{
			"id": &"boxer_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_UPPER, "move": 0.75, "cancel": 0.74, "blend": 0.034,
			"aim_pose": 0.2, "aim_back": 0.0, "strike_t": STRIKE[2], "lunge": {"from": 0.36, "to": STRIKE[2] - 0.01, "dist": 30.0, "stop": 44.0},
			"events": [{"t": STRIKE[2] - 0.05, "fn": _snd_upper}, {"t": STRIKE[2], "fn": _upper_hit}],
		},
	]
	_act_rain = {
		"id": &"boxer_rain", "kind": &"skill", "dur": RAIN_DUR, "aspd": false, "pose_fn": _rain_pose, "move": 0.0, "plant": true,
		"aim_range": 200.0, "aim_pose": 0.75, "aim_back": 1.0, "armor": [0.0, 1.0], "cancel": 2.0, "blend": 0.034,
		"lunge": {"from": 0.02, "to": RAIN_T0 / RAIN_DUR, "dist": 46.0, "stop": 52.0}, "on_start": _rain_start, "on_update": _rain_tick,
	}
	_act_str = {
		"id": &"boxer_straight", "kind": &"skill", "dur": STR_DUR, "aspd": false, "clip": C_STRAIGHT, "move": 0.0, "plant": true, "aim": "keep",
		"aim_pose": 0.75, "aim_back": 1.0, "armor": [0.0, 0.5], "cancel": 0.72, "blend": 0.034,
		"events": [{"t": STR_T - 0.05, "fn": _snd_straight}, {"t": STR_T, "fn": _straight_hit}],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_owner = p
	_n = 0
	_full_at = -9.0
	_hit_at = -9.0
	_counter_until = -1.0
	_third.clear()
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.on(&"hit", _on_hit, &"job")
	p.on(&"kill", _on_kill, &"job")
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"hurt", _on_hurt, &"job")
	p.on(&"stage_start", _on_stage, &"job")


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_rain


func update(p: Player, dt: float) -> void:
	_tick_count(p, dt)
	_tick_look(dt)


## On his toes: a light bounce that never stops, and now and then he knocks his gloves together twice.
func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 0.8)
	var b := sin(time * 9.4)
	var late := sin(time * 9.4 - 0.9)
	Rig.plant(out, stance, sin(time * 4.7) * 2.4, 2.2 + b * 2.2)
	out[Rig.SQUASH] -= 0.014 * b
	out[Rig.HEAD] -= late * 1.6
	out[Rig.ARM_F] += late * 3.4
	out[Rig.ARM_B] -= late * 3.0
	var u := fposmod(time + 1.2, 4.4) / 0.62
	if u < 1.0:
		var k := absf(sin(u * TAU)) * (1.0 - 0.3 * u)
		out[Rig.ARM_F] -= 26.0 * k
		out[Rig.ELBOW_F] += 26.0 * k
		out[Rig.ARM_B] += 24.0 * k
		out[Rig.ELBOW_B] -= 14.0 * k


func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase, run_style)
	# the gloves stay up: they only ride the steps
	var s1 := sin(phase)
	var s2 := sin(phase * 2.0)
	out[Rig.ARM_F] = 54.0 + s1 * 7.0
	out[Rig.ELBOW_F] = 66.0 + s2 * 4.0
	out[Rig.ARM_B] = -14.0 - s1 * 7.0
	out[Rig.ELBOW_B] = 104.0 - s2 * 4.0


func card_lines() -> Array[String]:
	return ["평타: 두 번 치고, 낮게 치고, 올려친다", "특성 연속 주먹: 맞힐 때마다 공속 +3%", "스킬 주먹 소나기: 10번 치고 크게 한 방"]


func awaken_lines() -> Array[String]:
	return ["글러브가 커져 평타가 12% 더 멀리 닿는다", "주먹 소나기가 10번에서 14번이 된다", "마지막 주먹이 앞으로 길게 날아간다"]


# --- 연속 주먹 --------------------------------------------------------------------------------------------------

func count_max() -> int:
	if _leg_count:
		return LEG_COUNT_MAX
	return TR_MORE if has_trait(&"more") else COUNT_MAX


func _set_count(p: Player, n: int) -> void:
	n = clampi(n, 0, count_max())
	if n == _n:
		return
	var was := _n
	_n = n
	if n > 0:
		p.stats.add(&"boxer_count", &"aspd", (LEG_COUNT_ASPD if _leg_count else COUNT_ASPD) * float(n), "buff")
	else:
		p.stats.remove(&"boxer_count")
	if n == count_max() and was < n and G.t - _full_at > 3.0:      # (not again for every one that comes and goes)
		_full_at = G.t
		_pop = 1.0
		_fx_full(p)


## A blow of his has landed.
func _landed(p: Player) -> void:
	_hit_at = G.t
	_set_count(p, _n + 1)


func _tick_count(p: Player, _dt: float) -> void:
	if _n <= 0 or G.t - _hit_at < COUNT_KEEP:
		return
	if not has_trait(&"slow"):
		_set_count(p, 0)
		return
	if _drop_at <= _hit_at:
		_drop_at = G.t                   # the first one goes when the time is up, the next ones follow
	if G.t >= _drop_at:
		_drop_at += TR_SLOW_STEP
		_set_count(p, _n - 1)


## The shower keeps the count alive, though only basics add to it.
func _on_hit(h: Hit, _e: Enemy) -> void:
	if h.src == &"skill":
		_hit_at = G.t


func _on_stage(_stage: int) -> void:
	_third.clear()


# --- the rules that sit on every blow ------------------------------------------------------------------------------

func _on_pre_hit(h: Hit, e: Enemy) -> void:
	if h.echo or not h.is_direct():
		return
	var own := h.src == &"basic" or h.src == &"skill"
	_no_hold(h, e)
	if own and has_trait(&"third"):
		var eid := e.get_instance_id()
		var k := int(_third.get(eid, 0)) + 1
		_third[eid] = k
		if k % 3 == 0:
			_harder(h, TR_THIRD)
	if has_trait(&"air") and e.airborne():
		_harder(h, TR_AIR)
	if h.src != &"basic":
		return
	if _counter_until > G.t:
		_counter_until = -1.0
		_counter_key = h.swing_id
	if _counter_key != 0 and _counter_key == h.swing_id:
		_harder(h, TR_COUNTER)


## The big ones neither leave the ground nor stand still for him.
static func _no_hold(h: Hit, e: Enemy) -> void:
	if not (e.is_elite or e.is_champ or e.is_boss):
		return
	if h.tag == &"boxer_3":
		h.launch = 0.0
		h.stun = UP_STUN_BIG
	elif h.tag == &"boxer_rain" or h.tag == &"boxer_sub_rain":
		h.stun = 0.0


static func _harder(h: Hit, by: float) -> void:
	h.mult *= 1.0 + by
	h.flat *= 1.0 + by
	h.accent = Pal.BOXER


func _raining(p: Player) -> bool:
	var a: StringName = p.act.get("id", &"")
	return a == &"boxer_rain" or (a == &"boxer_straight" and p.act_frac() < STR_T)


func _on_pre_hurt(h: Hit) -> void:
	if _owner != null and has_trait(&"guard") and _raining(_owner):
		h.amount *= 1.0 - TR_GUARD


func _on_hurt(_h: Hit) -> void:
	if has_trait(&"counter"):
		_counter_until = G.t + TR_COUNTER_KEEP
		_pop = maxf(_pop, 0.7)


func _on_kill(h: Hit, _e: Enemy) -> void:
	if h.tag == &"boxer_rain" and has_trait(&"extra") and _rn_more < TR_EXTRA_MAX:
		_rn_more += TR_EXTRA
		_rn_n += TR_EXTRA


# --- basics ---------------------------------------------------------------------------------------------------

func _reach(step: int) -> float:
	return REACH[step] * (1.0 + (WIDE_AWAKE if awakened else 0.0)) * (1.0 + (TR_REACH if has_trait(&"reach") and _n >= count_max() else 0.0))


func _jab_hit(p: Player) -> void:
	_fx_jab(p, true, 1.12)
	var h := Hit.make(&"basic", MULT[0], &"light").with_tag(&"boxer_1").with_knock(5.0)
	if p.melee(h, _reach(0), HALF[0]) > 0:
		_landed(p)
	_sid = h.swing_id


func _cross_hit(p: Player) -> void:
	_fx_jab(p, false, 0.96)
	var h := Hit.make(&"basic", MULT[0], &"medium").with_tag(&"boxer_1").with_knock(24.0)
	h.swing_id = _sid                    # the second half of the same swing
	if p.melee(h, _reach(0), HALF[0]) > 0:
		_landed(p)


func _hook_hit(p: Player) -> void:
	_fx_hook(p, _reach(1) * p.area())
	if p.melee(Hit.make(&"basic", MULT[1], &"medium").with_tag(&"boxer_2").with_knock(32.0), _reach(1), HALF[1]) > 0:
		_landed(p)


func _upper_hit(p: Player) -> void:
	_fx_upper(p, _reach(2) * p.area())
	var up := UP_LAUNCH * (TR_AIR_H if has_trait(&"air") else 1.0)
	if p.melee(Hit.make(&"basic", MULT[2], &"heavy").with_tag(&"boxer_3").with_knock(24.0, up).with_stun(UP_STUN), _reach(2), HALF[2]) > 0:
		_landed(p)


# --- 주먹 소나기 -------------------------------------------------------------------------------------------------

func _gap() -> float:
	return RAIN_GAP_AWAKE if awakened else RAIN_GAP


func _rain_start(p: Player) -> void:
	_rn_t = 0.0
	_rn_i = 0
	_rn_n = RAIN_N_AWAKE if awakened else RAIN_N
	_rn_more = 0
	_fx_rain_start(p)


func _rain_tick(p: Player, _t01: float, dt: float) -> void:
	_rn_t += dt
	var gap := _gap()
	while _rn_i < _rn_n and _rn_t >= RAIN_T0 + gap * float(_rn_i):
		_rn_i += 1
		_rain_blow(p, _rn_i - 1)
	if _rn_i >= _rn_n and _rn_t >= RAIN_T0 + gap * float(_rn_n - 1) + RAIN_REST:
		_turn(p, 0.9)
		p.start_action(_act_str)


func _rain_blow(p: Player, i: int) -> void:
	_turn(p, 0.9)
	_fx_rain_blow(p, i, RAIN_REACH * p.area())
	# (the feel of a proc: no freeze, or ten blows would take two seconds)
	if p.melee(Hit.make(&"skill", RAIN_MULT, &"proc").with_tag(&"boxer_rain").with_knock(2.0).with_stun(RAIN_STUN), RAIN_REACH, RAIN_HALF) > 0:
		Sfx.play(&"hit_light", 0.8, 0.95 + 0.03 * float(i))


## Between two blows he turns after the one he is hitting, or to the next one when that one is down.
func _turn(p: Player, most: float) -> void:
	var far := RAIN_REACH * p.area() + 30.0
	var e := p.aim_target
	if not is_instance_valid(e) or e.dead or not e.targetable or p.position.distance_to(e.position) - e.radius > far:
		e = p.world.nearest_enemy(p.position, far)
		p.aim_target = e
	if e == null:
		return
	var v := e.position - p.position
	if v.length_squared() > 16.0:
		p.aim = p.aim.rotated(clampf(p.aim.angle_to(v), -most, most)).normalized()
		p.face_dir(p.aim)


## Both arms from the clock of the shower: even blows are the front arm's, odd ones the back arm's.
func _rain_pose(_p: Player, _t01: float, out: PackedFloat32Array) -> void:
	Rig.copy(out, RAIN_BODY)
	var beat := (_rn_t - RAIN_T0) / _gap()
	var f := _thrown(beat) if beat > -1.0 else 0.0
	var b := _thrown(beat - 1.0) if beat > 0.0 else 0.0
	_rain_arm(out, Rig.ARM_F, Rig.ELBOW_F, Rig.STR_AF, f, FAN[posmod(2 * roundi(beat * 0.5), FAN.size())])
	_rain_arm(out, Rig.ARM_B, Rig.ELBOW_B, Rig.STR_AB, b, FAN[posmod(2 * roundi((beat - 1.0) * 0.5) + 1, FAN.size())])
	out[Rig.WEAPON_F] = 0.0
	out[Rig.WEAPON_B] = 0.0
	out[Rig.TWIST] = 11.0 * (f - b)
	out[Rig.TORSO] += 5.0 * maxf(f, b)
	out[Rig.ROOT_X] += 3.0 * maxf(f, b)
	out[Rig.HEAD] += 4.0 * (b - f)
	out[Rig.SMEAR] = 0.0
	# he draws both fists in before the first one
	var w := 1.0 - clampf(_rn_t / RAIN_T0, 0.0, 1.0)
	if w > 0.0:
		out[Rig.TORSO] -= 30.0 * w
		out[Rig.SPINE] -= 14.0 * w
		out[Rig.ROOT_X] -= 12.0 * w
		out[Rig.HEAD] += 14.0 * w


## How far an arm is out, `u` = beats since its own blow (it strikes every second beat): out, held, back, out.
static func _thrown(u: float) -> float:
	var c := fposmod(u, 2.0)
	if c < 0.4:
		return 1.0
	if c < 1.1:
		var q := (c - 0.4) / 0.7
		return 1.0 - q * q * (3.0 - 2.0 * q)
	if c < 1.45:
		return 0.0
	var r := (c - 1.45) / 0.55
	return r * r * r


static func _rain_arm(out: PackedFloat32Array, arm: int, elbow: int, stretch: int, k: float, off: float) -> void:
	out[arm] = lerpf(-62.0, 91.0 + off, k)
	out[elbow] = lerpf(146.0, -3.0, k)
	out[stretch] = 0.34 * k


func _straight_hit(p: Player) -> void:
	_fx_straight(p, STR_REACH * p.area())
	var h := Hit.make(&"skill", STR_MULT, &"skill").with_tag(&"boxer_straight").with_knock(STR_KNOCK, 24.0).with_accent(Pal.BOXER)
	if not awakened:
		p.melee(h, STR_REACH, STR_HALF)
		return
	var seen := {}
	for e: Enemy in p.world.enemies_in_sector(p.position, STR_REACH * p.area(), p.aim, deg_to_rad(STR_HALF)):
		seen[e.get_instance_id()] = true
	p.melee(h, STR_REACH, STR_HALF)
	var more := Hit.make(&"skill", STR_MULT, &"skill").with_tag(&"boxer_shock").with_knock(STR_KNOCK * 0.6, 20.0).with_accent(Pal.BOXER)
	more.cast_id = h.cast_id
	_send(p, 70.0, SHOCK_LEN * p.area(), SHOCK_HALF * p.area(), more, seen, SHOCK_TIME, 3.3)


## A great glove runs from `near` to `far` px in front of him and hits everyone in line once.
func _send(p: Player, near: float, far: float, half: float, h: Hit, seen: Dictionary, sec: float, ks: float) -> void:
	var from := p.position
	var dir := p.aim
	far = maxf(_room(from, dir, far), near + 10.0)
	h.origin = from
	h.dir = dir
	h.melee = false
	_fx_fly(from, dir, near, far, ks, sec)
	const STEPS := 6
	for i in STEPS:
		var a := from + dir * lerpf(near, far, _flight(float(i) / float(STEPS)))
		var b := from + dir * lerpf(near, far, _flight(float(i + 1) / float(STEPS)))
		p.world.defer(sec * float(i) / float(STEPS), _send_step.bind(p, a, b, half, h, seen))


static func _flight(u: float) -> float:
	return 1.0 - (1.0 - u) * (1.0 - u)


func _send_step(p: Player, a: Vector2, b: Vector2, half: float, h: Hit, seen: Dictionary) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var list: Array[Enemy] = []
	for e: Enemy in p.world.enemies_in_capsule(a, b, half):
		if not seen.has(e.get_instance_id()):
			seen[e.get_instance_id()] = true
			list.append(e)
	if not list.is_empty():
		p.world.strike_list(list, h)


## How far something may fly from `from` before it leaves the arena.
static func _room(from: Vector2, dir: Vector2, far: float) -> float:
	var r := Cfg.ARENA
	if absf(dir.x) > 0.001:
		far = minf(far, ((r.end.x if dir.x > 0.0 else r.position.x) - from.x) / dir.x)
	if absf(dir.y) > 0.001:
		far = minf(far, ((r.end.y if dir.y > 0.0 else r.position.y) - from.y) / dir.y)
	return maxf(far, 0.0)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	var s := p.stats
	s.add_base(&"max_hp", 88.0)
	s.add_base(&"atk", float(s.base[&"atk"]) * 0.42)
	s.add_base(&"aspd", 0.10)
	s.add_base(&"def", 0.11)
	p.refresh_stats()
	p.heal(p.max_hp * 0.4, false)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"boxer_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_JAB, "fn": _cine_jab}, {"t": CINE_T_CROSS, "fn": _cine_cross}, {"t": CINE_T_GROW - 0.02, "fn": _cine_grow},
			{"t": CINE_T_RAISE, "fn": _cine_raise}, {"t": CINE_T_RAISE + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_jab(p: Player) -> void:
	_fx_jab(p, true, 1.1)


func _cine_cross(p: Player) -> void:
	_fx_jab(p, false, 0.9)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_pop = 1.0
	Sfx.play(&"shield_up", 1.0, 0.7)
	G.haptic(2)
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
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"boxer_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.BOXER)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -120.0), "각성: 챔피언", Pal.BOXER, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"more", "name": "더 이어 치기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "연속 주먹이 10번 대신 14번까지 쌓인다",
			"detail": "한 번에 3%씩 빨라지는 것은 같고, 공격 속도가 최대 30%가 아니라 42%까지 빨라진다.",
		},
		{
			"id": &"slow", "name": "천천히 식기", "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "못 때려도 연속 주먹이 하나씩만 준다",
			"detail": "2.5초 동안 못 맞혀도 한 번에 사라지지 않고, 그때부터 0.5초마다 하나씩 줄어든다.",
		},
		{
			"id": &"third", "name": "세 번째 주먹", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "같은 적을 세 번째 칠 때마다 피해 +40%",
			"detail": "평타와 주먹 소나기로 같은 적을 때릴 때, 세 번째마다 그 주먹의 피해가 40% 늘어난다.",
		},
		{
			"id": &"guard", "name": "맞으면서 치기", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "주먹 소나기 중에 받는 피해 -40%",
			"detail": "주먹 소나기를 시작해서 마지막 큰 주먹이 나갈 때까지, 받는 피해가 40% 줄어든다.",
		},
		{
			"id": &"air", "name": "높이 올려치기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "더 높이 띄우고, 뜬 적에게 피해 +20%",
			"detail": "세 번째 평타가 적을 두 배 높이 띄운다. 공중에 뜬 적에게 주는 피해가 20% 늘어난다.",
		},
		{
			"id": &"counter", "name": "맞받아치기", "group": "공", "build": "생존", "rarity": Rarity.RARE,
			"desc": "적에게 맞은 뒤 첫 평타 피해 +60%",
			"detail": "맞으면 글러브가 커지고, 3초 안에 맞힌 첫 평타의 피해가 60% 늘어난다.",
		},
		{
			"id": &"reach", "name": "쭉 뻗기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "글러브가 가득 차면 평타가 20% 더 멀리",
			"detail": "연속 주먹이 끝까지 쌓여 글러브가 가득 찬 동안, 평타가 닿는 거리가 20% 늘어난다.",
		},
		{
			"id": &"extra", "name": "두 대 더", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "소나기로 쓰러뜨리면 주먹 두 번 더",
			"detail": "주먹 소나기로 적을 쓰러뜨릴 때마다 주먹이 두 번 늘어난다. 한 번 쓸 때 6번까지.",
		},
	]


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"count", "kind": "trait", "name": "연속 주먹", "desc": "평타를 맞힐 때마다 공속 +2%, 6번까지",
			"detail": "평타가 맞을 때마다 공격 속도가 2% 빨라진다. 2.5초 동안 못 맞히면 처음으로 돌아간다.",
			"apply": func(p: Player) -> void: _legacy(p, &"count"),
		},
		{
			"id": &"fly", "kind": "basic", "name": "글러브 날리기", "desc": "평타 4번마다 글러브가 날아간다. 80%",
			"detail": "네 번째 평타마다 큰 글러브가 앞으로 날아가, 지나가는 적에게 피해 80%를 주고 밀어낸다.",
			"apply": func(p: Player) -> void: _legacy(p, &"fly"),
		},
		{
			"id": &"rain", "kind": "skill", "name": "주먹 소나기", "desc": "7번 치고 크게 한 방. 280%, 쿨 12초",
			"detail": "앞의 적을 25%씩 일곱 번, 105%로 크게 한 번 친다. 맞는 동안 보통 적은 움직이지 못한다.",
			"apply": func(p: Player) -> void: _legacy(p, &"rain"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the count. The sub-job
## instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"boxer_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"boxer_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_owner = p
	p.off_owner(&"legacy_boxer_look")
	p.on(&"update", _leg_update, &"legacy_boxer_look")
	match which:
		&"count":
			_leg_count = true
			_n = 0
			p.off_owner(&"legacy_boxer_count")
			p.on(&"basic_connect", _leg_connect, &"legacy_boxer_count")
		&"fly":
			_leg_n = 0
			p.off_owner(&"legacy_boxer_fly")
			p.on(&"basic_swing", _leg_swing, &"legacy_boxer_fly")
		&"rain":
			p.off_owner(&"legacy_boxer_rain")
			p.on(&"pre_hit", _no_hold, &"legacy_boxer_rain")
			p.set_sub_skill("주먹 소나기", LEG_RAIN_CD, _leg_rain_cast, &"sub_rain")


func _leg_update(dt: float) -> void:
	if _leg_count and _owner != null:
		_tick_count(_owner, dt)
	_tick_look(dt)


func _leg_connect(_h: Hit, _e: Enemy) -> void:
	_landed(_owner)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_FLY_EVERY:
		return
	_leg_n = 0
	_owner.world.defer(0.08, _leg_fly.bind(_owner))


func _leg_fly(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	Sfx.play(&"thrust", 0.8, 0.8)
	var h := Hit.make(&"proc", LEG_FLY_MULT, &"medium").with_tag(&"boxer_leg_fly").with_knock(LEG_FLY_KNOCK).with_accent(Pal.BOXER)
	_send(p, 26.0, LEG_FLY_LEN * p.area(), LEG_FLY_HALF * p.area(), h, {}, 0.18, 1.7)


func _leg_rain_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, 200.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		var keys: Array = [
			{"t": 0.0, "p": {"torso": -6, "spine": -4, "squash": -0.06, "rootX": -4, "legF": 34, "kneeF": 30, "legB": -16, "kneeB": 24}},
			{"t": 0.07, "p": {"torso": -12, "spine": -8, "squash": -0.10, "rootX": -8, "head": 6, "legF": 40, "kneeF": 40, "legB": -12, "kneeB": 36}, "e": "out_quad"},
		]
		for i in LEG_RAIN_N:
			var s := 1.0 if i % 2 == 0 else -1.0
			keys.append({"t": (LEG_RAIN_T0 + LEG_RAIN_GAP * float(i)) / LEG_RAIN_DUR, "e": "in_out_quad",
				"p": {"torso": 18.0 + 3.0 * s, "spine": 6, "twist": 8.0 * s, "squash": -0.09, "rootX": 6.0 + s, "head": -8, "legF": 46, "kneeF": 48, "legB": -38, "kneeB": 0}})
		keys.append_array([
			{"t": LEG_RAIN_T - 0.06, "p": {"torso": -16, "spine": -12, "twist": 9, "squash": -0.13, "rootX": -9, "head": 10, "legF": 44, "kneeF": 40, "legB": -6, "kneeB": 46}, "e": "out_quad"},
			{"t": LEG_RAIN_T, "p": {"torso": 34, "spine": 15, "twist": -11, "squash": -0.07, "rootX": 15, "head": -17, "legF": 52, "kneeF": 46, "legB": -45, "kneeB": 0}, "e": "in_cubic"},
			{"t": LEG_RAIN_T + 0.07, "hold": true, "p": {"torso": 35}},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
		_leg_clip = Rig.clip(base, keys)
	_leg_i = 0
	var evs: Array = []
	for i in LEG_RAIN_N:
		evs.append({"t": (LEG_RAIN_T0 + LEG_RAIN_GAP * float(i)) / LEG_RAIN_DUR, "fn": _leg_rain_blow})
	evs.append({"t": LEG_RAIN_T - 0.04, "fn": _snd_straight})
	evs.append({"t": LEG_RAIN_T, "fn": _leg_rain_last})
	return {
		"id": &"boxer_sub_rain", "kind": &"sub", "dur": LEG_RAIN_DUR, "aspd": false, "clip": _leg_clip, "move": 0.15, "legs": false, "plant": true,
		"aim_range": 200.0, "aim_pose": 0.2, "armor": [0.0, LEG_RAIN_T], "cancel": 0.9, "lunge": {"from": 0.03, "to": 0.12, "dist": 40.0, "stop": 52.0}, "events": evs,
	}


func _leg_rain_blow(p: Player) -> void:
	_fx_rain_blow(p, _leg_i, RAIN_REACH * p.area())
	_leg_i += 1
	_turn(p, 0.9)
	if p.melee(Hit.make(&"sub", LEG_RAIN_MULT, &"proc").with_tag(&"boxer_sub_rain").with_knock(2.0).with_stun(RAIN_STUN), RAIN_REACH, RAIN_HALF) > 0:
		Sfx.play(&"hit_light", 0.8, 0.95 + 0.03 * float(_leg_i))


func _leg_rain_last(p: Player) -> void:
	_fx_leg_last(p, STR_REACH * p.area())
	p.melee(Hit.make(&"sub", LEG_RAIN_LAST, &"skill").with_tag(&"boxer_sub_last").with_knock(STR_KNOCK, 24.0).with_accent(Pal.BOXER), STR_REACH, STR_HALF)


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_hook(_p: Player) -> void:
	Sfx.play(&"swing", 0.9, 0.78)


func _snd_upper(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.85, 1.15)


func _snd_straight(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 1.0, 0.85)


# ======== LOOK ========

const GLOVE := 1.0               # his gloves on the figure
const GLOVE_AWAKE := 1.3
const PUNCH_T := 0.13             # s a blow is drawn over the one it hits
const FAN_T := 0.17               # ... and an arm of the fan

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## Everything that runs out by itself: nothing here waits for an effect's end.
func _tick_look(dt: float) -> void:
	_fill = move_toward(_fill, float(_n) / float(count_max()), dt * 3.0)
	_pop = maxf(0.0, _pop - dt / 0.22)


## How much bigger the glove of the straight is just now: it swells while he winds up, is huge when it lands.
func _great() -> float:
	if _owner == null or _owner.act.get("id", &"") != &"boxer_straight":
		return 1.0
	var f := _owner.act_frac()
	if f < STR_T:
		return lerpf(1.0, 1.35, smoothstep(0.02, 0.26, f)) if f < STR_T - 0.03 else lerpf(1.35, 1.9, (f - STR_T + 0.03) / 0.03)
	return lerpf(1.9, 1.0, smoothstep(0.52, 0.86, f))


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	var up := hero and not G.player.dead          # (his clock stands still when he falls: no swollen gloves on the floor)
	var ks := _size() * (1.0 + (0.3 * _pop * _pop if up else 0.0)) * (1.2 if up and _counter_until > G.t else 1.0)
	var fill := _fill if hero else 0.0
	_draw_glove(ci, j, false, ks * (_great() if hero else 1.0), fill)
	Look.headgear(ci, j, _awake())
	_draw_glove(ci, j, true, ks, fill)


func _size() -> float:
	return GLOVE_AWAKE if _awake() else GLOVE


## On the fist, along the forearm; an arm that is thrown past its length pulls the glove long with it.
func _draw_glove(ci: CanvasItem, j: Rig.Joints, front: bool, ks: float, fill: float) -> void:
	var h := j.hand(front)
	var el := j.p[Rig.J_EL_F if front else Rig.J_EL_B]
	var long := clampf(h.distance_to(el) / (Rig.L_FORE * j.s) - 1.0, 0.0, 0.5)
	Look.glove(ci, h, j.weapon_dir(front), ks * j.s, 1.0 + 0.5 * long, fill)


## On another main job: one small glove on a string at the back of his hip.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var fill := 0.0
	var pop := 0.0
	if _is_hero(ci, j):
		var host: Object = G.player.vars.get(&"boxer_legacy", null)
		if host != null and is_instance_valid(host) and bool(host.get(&"_leg_count")):
			fill = float(host.get(&"_fill"))
			pop = float(host.get(&"_pop"))
	var hip := j.p[Rig.J_HIP].lerp(j.p[Rig.J_SH], 0.12)
	var at := hip + Vector2(-8.0, 7.0) * j.s
	Ink.bow(ci, hip, hip + Vector2(-8.0, -1.0) * j.s, at, 2.0 * j.s, Pal.DARK)
	Look.glove(ci, at, Vector2(-0.24, 0.97), 0.62 * j.s * (1.0 + 0.3 * pop), 1.0, fill, 2.3 * j.s)


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

func _fx_jab(p: Player, front: bool, pitch: float) -> void:
	Sfx.play(&"swing", 0.75, pitch)
	_fx_punch(p, front, true)


## His glove once more, over the bodies it goes into (they may stand in front of him), with the dart it came on.
func _fx_punch(p: Player, front: bool, dart: bool, great: float = 1.0) -> void:
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p) or p.dead:
			return
		var j := p.j
		var h := p.to_world(j.hand(front))
		var el := p.to_world(j.p[Rig.J_EL_F if front else Rig.J_EL_B])
		var d := (p.to_world(j.hand(front) + j.weapon_dir(front) * 10.0) - h).normalized()
		var ks := _size() * j.s * great * (1.12 - 0.12 * t)
		if dart:
			var sh := p.to_world(j.p[Rig.J_SH_F if front else Rig.J_SH_B])
			var a := sh.lerp(h, 0.1 + 0.75 * t * t)
			var w := 17.0 * ks * (1.0 - 0.6 * t)
			Ink.taper(ci, a, h + d * 5.0 * ks, 3.0, w + 4.6, Pal.DARK)
			Ink.taper(ci, a + d * 3.0, h + d * 5.0 * ks, 0.6, w, Pal.BOXER_B)
		var long := clampf(h.distance_to(el) / (Rig.L_FORE * j.s) - 1.0, 0.0, 0.5)
		Look.glove(ci, h, d, ks, 1.0 + 0.5 * long, _fill, Look.LINE, float(p.facing)), PUNCH_T)


## Low and flat round the front of him.
func _fx_hook(p: Player, reach: float) -> void:
	var sw := float(p.facing)
	G.fx.slash(p.position + Vector2(0.0, -32.0), p.aim.angle() + 1.0 * sw, reach * 0.94, 128.0,
		{"col": Pal.BOXER, "thick": 20.0, "life": 0.16, "sweep": -sw, "squash": 0.5, "follow": p})
	_fx_punch(p, true, false)
	G.fx.dust(p.position - p.aim * 16.0, 3, 110.0)


## Straight up in front of him.
func _fx_upper(p: Player, reach: float) -> void:
	var sw := float(p.facing)
	var c := p.position + p.aim * 5.0 + Vector2(0.0, -50.0)
	G.fx.slash(c, (0.0 if p.facing > 0 else PI) - 0.05 * sw, reach * 0.86, 100.0,
		{"col": Pal.BOXER, "thick": 22.0, "life": 0.17, "sweep": -sw, "squash": 1.0, "follow": p})
	_fx_punch(p, false, false)
	G.fx.dust(p.position, 4, 130.0)


func _fx_full(p: Player) -> void:
	Sfx.play(&"ui_ready", 0.5, 1.35)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p) or p.dead:
			return
		var c := p.to_world(p.j.hand(true) + p.j.weapon_dir(true) * 10.0)
		var k := minf(1.0, t / 0.4)
		for i in 3:
			var d := Vector2.from_angle(-PI * 0.5 + (float(i) - 1.0) * 0.8)
			Ink.stroke(ci, c + d * lerpf(17.0, 23.0, t), c + d * lerpf(20.0, 31.0, k), 3.4, Pal.BOXER), 0.16)


func _fx_rain_start(p: Player) -> void:
	Sfx.play(&"thrust", 0.7, 0.8)
	G.fx.dust(p.position, 5, 120.0)


## One blow of the shower: the arm itself out at its place in the fan, and a second one a little behind it.
func _fx_rain_blow(p: Player, i: int, reach: float) -> void:
	Sfx.play(&"swing", 0.6, 1.0 + 0.045 * float(i))
	var ang := p.aim.angle() if p.facing > 0 else PI - p.aim.angle()        # in the figure's own space
	var ks := _size() if G.player.job == self else GLOVE
	var far := reach - 30.0 - 10.0 * ks
	_fx_arm(p, ang - deg_to_rad(FAN[(i * 3 + 5) % FAN.size()] * 1.25), far * 0.8, ks * 0.84, false, 0.03)
	_fx_arm(p, ang - deg_to_rad(FAN[i % FAN.size()]), far, ks * 1.12, true, 0.0)
	G.fx.kick(p.aim, 1.6)


func _fx_arm(p: Player, ang: float, far: float, ks: float, dart: bool, late: float) -> void:
	var life := FAN_T + late
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p) or p.dead or t * life < late:
			return
		var u := (t * life - late) / FAN_T
		var k := 1.0 if u < 0.3 else 1.0 - (u - 0.3) / 0.7
		var o := p.to_world(p.j.p[Rig.J_SH])
		var d := Vector2.from_angle(ang)
		d.x *= float(p.facing)
		var h := o + d * far * lerpf(0.72, 1.0, k)
		var a := o + d * far * lerpf(0.6, 0.12, k)
		if dart:
			var w := 16.0 * ks * (0.35 + 0.65 * k)
			Ink.taper(ci, a, h + d * 5.0 * ks, 3.0, w + 4.6, Pal.DARK)
			Ink.taper(ci, a + d * 3.0, h + d * 5.0 * ks, 0.6, w, Pal.BOXER_B)
		else:
			Ink.taper(ci, a, h + d * 4.0, 2.0, 5.0 * ks, Pal.DARK)
		Look.glove(ci, h, d, ks * lerpf(0.55, 1.0, k), 1.0 + 0.24 * k, _fill, Look.LINE, float(p.facing)), life)


func _fx_straight(p: Player, _r: float) -> void:
	_fx_punch(p, false, true, 1.8)
	G.fx.dust(p.position - p.aim * 18.0, 6, 170.0)
	G.fx.kick(p.aim, 8.0)
	G.fx.shake(0.35)


## A great glove on its way, three strokes behind it.
func _fx_fly(from: Vector2, dir: Vector2, near: float, far: float, ks: float, sec: float) -> void:
	var c := from + Vector2(0.0, -38.0)
	var n := dir.orthogonal()
	var way := 1.0 if dir.x >= 0.0 else -1.0
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var u := minf(1.0, t / 0.78)
		var gone := clampf((t - 0.78) / 0.22, 0.0, 1.0)
		var tip := c + dir * lerpf(near, far, _flight(u))
		var k := ks * minf(1.0, 0.7 + u * 1.6) * (1.0 - 0.45 * gone)
		var h := tip - dir * 20.0 * k
		for i in 3:
			var tail := h + n * (float(i) - 1.0) * 8.0 * k - dir * (6.0 + 3.0 * float(i % 2)) * k
			Ink.taper(ci, tail - dir * (26.0 * k * (1.0 - u) + 6.0), tail, 1.6, 5.4, Pal.BOXER)
		Look.glove(ci, h, dir, k, 1.0 + 0.25 * (1.0 - u), 1.0, 3.4, way), sec / 0.78)


func _fx_leg_last(p: Player, reach: float) -> void:
	_fx_fly(p.position, p.aim, 24.0, reach + 8.0, 1.9, 0.09)
	G.fx.dust(p.position - p.aim * 14.0, 5, 150.0)
	G.fx.kick(p.aim, 7.0)
	G.fx.shake(0.3)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	# (drawn here: the brush ring of G.fx breaks into splinters when it closes to a small one)
	var at := p.position
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		Ink.ring(ci, at, lerpf(110.0, 26.0, 1.0 - (1.0 - t) * (1.0 - t)), 6.0 * (1.0 - t * t), Pal.BOXER, 0.62), 0.25, true)


func _fx_cine_grow(p: Player) -> void:
	var at := p.to_world(p.j.hand(true) + p.j.weapon_dir(true) * 8.0)
	G.fx.burst(at, 60.0, Pal.BOXER, Pal.LIGHT, 0.16)
	G.fx.ring(p.position, 14.0, 130.0, 0.26, Pal.BOXER, 7.0)
	G.fx.shake(0.4)


func _fx_cine_raise(p: Player) -> void:
	G.fx.base_zoom = 1.0
	G.fx.ring(p.position, 30.0, 560.0, 0.34, Pal.BOXER, 12.0, 1.0)
	G.fx.ring(p.position, 20.0, 380.0, 0.4, Pal.DARK, 6.0, 1.0)
	G.fx.dust(p.position, 8, 200.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
