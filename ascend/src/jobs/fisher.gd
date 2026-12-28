extends Job
## 낚시꾼 — a soft hat and a long rod: whoever he hooks comes to him.
##
## Basic: a flick over the shoulder (the hook flies out to the nearest body and yanks it to him), a low sweep
## of the whole line, and a heave: the hooked one is lifted and dropped among the others.
## Trait 큰 물고기: every sixth basic a big fish comes out of the floor behind him, over his shoulder and down
## on them; it flaps once and jumps away. THE FLOAT ON HIS LINE fills up with every basic and jumps when the
## fish is next. Skill 그물 던지기: a round net over the thickest group; it draws them together and holds them.
## Awakening 낚시왕: a longer, thicker rod, a much bigger fish that slides on through the line, and two nets.
##
## fisher_look.gd = hat, rod, line, fish, net.   fisher_catch.gd = the fish, the net and a handed-down hook on
## their own way.   tools/fx/jobs/_sea.py = the drawings of the fish and the net.
##
## HOW THE MOVES ARE KEYED. Keys.k(): the arms as [upper arm, elbow, held item], the rod's angle ABSOLUTE
## (0 = down, 90 = forward, 180 = up, -90 = back). The front arm carries the rod; THE BACK HAND IS ON THE GRIP
## whenever its own "item" stands at 0, and free at 90: on_rod() puts it there on the drawn joints.
##
## THE LINE. Its end is one point (_end) that is either driven (out to a body, round him, down into the floor,
## at the mouth of the fish) or hangs from the tip on a short line and swings. What drives it is told by the
## clock of the world, so it always finds back by itself. The rod bends after its own speed and toward whatever
## pulls at it; both are springs of the job, never keyed.

const Look := preload("res://src/jobs/fisher_look.gd")
const Catch := preload("res://src/jobs/fisher_catch.gd")

# his drawings (tools/fx/jobs/fisher.py)
static var A_BITE := Brush.art(&"fisher", &"bite")
static var A_SWEEP := Brush.art(&"fisher", &"sweep")
static var A_SINK := Brush.art(&"fisher", &"sink")
static var A_PLOP := Brush.art(&"fisher", &"plop")
static var A_SPOUT := Brush.art(&"fisher", &"spout")
static var A_SLAP := Brush.art(&"fisher", &"slap")
static var A_SPLAT := Brush.art(&"fisher", &"splat")
static var A_WAVE := Brush.art(&"fisher", &"wave")

# --- trait: 큰 물고기 ---
const FISH_EVERY := 6
const FISH_MULT := 2.6
const FISH_R := 95.0
const FISH_STUN := 0.4
const FISH_NEAR := 84.0           # px from him it comes down, x its size: nearer it would lie on him
const FISH_FAR := 215.0
const FISH_SIZE := 1.0
const FISH_DUR := 0.95
const FISH_T_CAST := 0.07         # the hook goes down behind him ...
const FISH_T_IN := 0.15           # ... and is in the water
const FISH_T_OUT := 0.38          # it comes out
const FISH_T := 0.66              # it is down

# --- basics ---
const DUR: Array[float] = [0.50, 0.50, 0.66]
const STRIKE: Array[float] = [0.42, 0.40, 0.64]
const HOOK_T_OUT := 0.30
const HOOK_REACH := 270.0
const HOOK_MULT := 1.1
const HOOK_PULL := 70.0
const PULL_ELITE := 1.0 / 3.0
const PULL_KEEP := 62.0           # nobody is pulled closer than this
const SWEEP_T0 := 0.27
const SWEEP_T1 := 0.52
const SWEEP_REACH := 190.0
const SWEEP_HALF := 78.0
const SWEEP_MULT := 1.35
const LIFT_T_OUT := 0.07
const LIFT_T_IN := 0.20
const LIFT_T_UP := 0.37
const LIFT_MULT := 1.5
const LIFT_AROUND := 1.1
const LIFT_R := 85.0
const LIFT_H := 74.0
const LIFT_FAR := 130.0           # px it is carried at most

# --- skill ---
const NET_DUR := 0.80
const NET_T := 0.40
const NET_FAR := 330.0
const NET_R := 130.0
const NET_FLY := 0.24
const NET_MULT := 2.8
const NET_HOLD := 1.5
const NET_OFF := 96.0             # px: they are never heaped up closer to him than this

# --- awakened ---
const AW_HOOK := 310.0
const AW_SWEEP := 225.0
const AW_FISH_R := 130.0
const AW_FISH_SIZE := 1.5
const AW_SLIDE := 170.0
const AW_SLIDE_MULT := 1.1
const AW_NET_GAP := 0.14          # s between the two nets

const CINE_DUR := 1.75
const CINE_T_CAST := 0.11
const CINE_T_IN := 0.16
const CINE_T_GROW := 0.36
const CINE_T_OUT := 0.53
const CINE_T_SLAP := 0.73

# --- job-only augments ---
const TR_OFTEN := 4
const TR_HOLD := 1.0
const TR_SHARP := 0.15
const TR_SHARP_T := 2.0
const TR_SECOND := 0.7
const TR_SECOND_R := 170.0
const TR_INSIDE := 0.35
const TR_MANY := 0.4
const TR_MANY_MAX := 3.0          # s one throw gives back at most, both nets together
const TR_HIDE := 0.5
const TR_FLOP_STUN := 0.9
const TR_FLOP_PUSH := 90.0
const TR_FLOP_DMG := 0.3

# --- handed down to another job ---
const LEG_FISH_EVERY := 10
const LEG_FISH_MULT := 1.3
const LEG_HOOK_EVERY := 4
const LEG_HOOK_MULT := 0.7
const LEG_HOOK_FAR := 300.0
const LEG_NET_MULT := 1.8
const LEG_NET_HOLD := 1.0
const LEG_NET_CD := 12.0
const LEG_NET_DUR := 0.62
const LEG_NET_T := 0.42

## Both hands on the grip, the rod out in front of him, the knees soft.
const FS: Array[float] = [36.0, 60.0, 127.0]
const ON: Array[float] = [-60.0, 40.0, 0.0]      # the back hand is on the rod (see on_rod)

static var STANCE_F: PackedFloat32Array = Rig.pose(Keys.arms(FS, ON, {
	"torso": 1, "spine": 4, "head": -1, "legF": 21, "kneeF": 13, "legB": -19, "kneeB": 11, "twist": 2,
}))
## His run: he is in no hurry. Few long steps, upright, a soft drop into every one of them.
const STEP_K := 0.80
static var RUN_F: Dictionary = Rig.run_style({"lean": 5.0, "arm_swing": 34.0, "arm_b": -6.0, "elbow": 34.0, "knee": 56.0, "bob": 5.4, "sink": 2.4, "spine": 9.0,
	"sq": 0.045, "twist": 5.0, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})

# --- setting off, pulling up, turning, being struck ---------------------------------------------------------------
# The rod is posed by run_pose() / idle_pose(): the first three are only his body.

static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -9, "spine": -7, "head": 8, "rootY": 5, "squash": -0.10}},
	{"t": 0.38, "p": {"torso": 17, "spine": 9, "head": -11, "rootY": 3, "squash": -0.05}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## He leans back on his heels and lets it run out; then the rod, coming over, takes him forward with it.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -21, "spine": -11, "head": 13, "rootX": -11, "rootY": 5, "squash": -0.08}},
	{"t": 0.20, "p": {"torso": -23, "spine": -12, "head": 15, "rootX": -10, "rootY": 5, "squash": -0.06}, "e": "out_quad"},
	{"t": 0.46, "p": {"torso": 15, "spine": 12, "head": -7, "rootX": 6, "rootY": 5, "squash": -0.10}, "e": "in_out_sine"},
	{"t": 0.62, "p": {"torso": 13, "spine": 10, "head": -9, "rootX": 5, "rootY": 3, "squash": -0.06}, "e": "linear"},
	{"t": 0.82, "p": {"torso": -4, "spine": -4, "head": 4, "rootX": -2, "squash": 0.02}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -15, "spine": -9, "head": 11, "rootY": 6, "squash": -0.10}},
	{"t": 0.42, "p": {"torso": 14, "spine": 8, "head": -9, "rootY": 4, "squash": -0.07}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Struck: he goes slack from the knees up, the rod whips over his head, and he fishes it back.
static var M_HURT_B: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [96, 34, 206], [54, 26, 90], {"torso": -24, "spine": -18, "head": -20, "rootX": -10, "legF": 46, "kneeF": 14, "legB": -18, "kneeB": 34, "squash": -0.02, "headSq": 0.08, "twist": -7}),
	Keys.k(0.26, [112, 40, 236], [66, 34, 90], {"torso": -29, "spine": -22, "head": -26, "rootX": -13, "legF": 52, "kneeF": 14, "legB": -14, "kneeB": 44, "squash": -0.06, "headSq": 0.05, "twist": -8}, "out_quad"),
	Keys.k(0.62, [44, 40, 98], [-8, 40, 60], {"torso": 22, "spine": 15, "head": -6, "rootX": 3, "legF": 42, "kneeF": 52, "legB": -32, "kneeB": 18, "squash": -0.14}, "in_out_quad"),
	Keys.k(1.0, FS, ON, {}, "in_out_sine"),
], {"lag": {"head": 0.05}})
static var M_HURT_F: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [66, 18, 74], [-88, 30, 90], {"torso": 24, "spine": 16, "head": 16, "rootX": 9, "legF": 48, "kneeF": 36, "legB": -40, "kneeB": 16, "squash": 0.0, "headSq": 0.08, "twist": 7}),
	Keys.k(0.26, [58, 14, 50], [-104, 36, 90], {"torso": 34, "spine": 24, "head": 18, "rootX": 12, "legF": 54, "kneeF": 52, "legB": -44, "kneeB": 14, "squash": -0.07, "headSq": 0.05, "twist": 8}, "out_quad"),
	Keys.k(0.62, [44, 66, 152], [-40, 44, 50], {"torso": -5, "spine": -4, "head": 7, "rootX": -2, "legF": 30, "kneeF": 14, "legB": -20, "kneeB": 24, "squash": 0.03}, "in_out_quad"),
	Keys.k(1.0, FS, ON, {}, "in_out_sine"),
], {"lag": {"head": 0.05}})

## The opening: he has dozed off on his feet, the chin on his chest, the rod sunk down in front of him. Something
## nibbles, twice. He wakes with a start, tears the rod up over his head: nothing on it.
const OP_NIB := 0.27
const OP_UP := 0.55
static var C_OPEN: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [22, 44, 92], ON, {"torso": 9, "spine": 24, "head": 30, "rootX": 1, "legF": 17, "kneeF": 6, "legB": -16, "kneeB": 4, "squash": -0.05}),
	Keys.k(0.20, [21, 45, 94], ON, {"torso": 10, "spine": 26, "head": 33, "rootX": 1, "legF": 17, "kneeF": 8, "legB": -16, "kneeB": 6, "squash": -0.07}, "in_out_sine"),
	Keys.k(OP_NIB, [26, 38, 78], ON, {"torso": 12, "spine": 26, "head": 30, "rootX": 2, "legF": 19, "kneeF": 12, "legB": -18, "kneeB": 7, "squash": -0.08}, "out_quad"),
	Keys.k(0.33, [22, 45, 94], ON, {"torso": 9, "spine": 20, "head": 20, "rootX": 1, "legF": 17, "kneeF": 8, "legB": -16, "kneeB": 6, "squash": -0.04}, "in_out_quad"),
	Keys.k(0.41, [34, 30, 70], ON, {"torso": 22, "spine": 17, "head": -10, "rootX": 5, "legF": 34, "kneeF": 40, "legB": -26, "kneeB": 20, "squash": -0.16}, "in_out_quad"),
	Keys.k(OP_UP, [146, 40, 206], ON, {"torso": -15, "spine": -16, "head": 6, "rootX": -7, "legF": 26, "kneeF": 4, "legB": -14, "kneeB": 12, "squash": 0.13, "strAF": 0.08}, "in_cubic"),
	Keys.k(0.66, [152, 42, 216], ON, {"torso": -17, "spine": -17, "head": 4, "rootX": -8, "legF": 29, "kneeF": 4, "legB": -13, "kneeB": 16, "squash": 0.09}, "out_quad"),
	Keys.k(0.83, [44, 52, 114], ON, {"torso": 7, "spine": 9, "head": -5, "rootX": 2, "legF": 26, "kneeF": 26, "legB": -22, "kneeB": 16, "squash": -0.09}, "in_out_quad"),
	Keys.k(1.0, FS, ON, {}, "in_out_sine"),
], {"lag": {"head": 0.03}})

## The win gesture: a fish came up. It is a very small one. He holds it up by the tail and looks at it, it wriggles,
## he throws it back. The rod waits low at his hip, clear of his face.
const W_UP := 0.24
const W_TOSS := 0.80
const W_PLOP := 0.95
static var C_WIN: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [28, 62, 134], [-20, 34, 90], {"torso": 8, "spine": 9, "head": -4, "legF": 27, "kneeF": 22, "legB": -21, "kneeB": 18, "squash": -0.08}),
	Keys.k(0.12, [6, 54, 116], [26, 8, 90], {"torso": 19, "spine": 14, "head": 6, "legF": 36, "kneeF": 40, "legB": -26, "kneeB": 26, "squash": -0.17}, "in_out_quad"),
	Keys.k(W_UP, [-15, 56, 109], [120, 14, 90], {"torso": -10, "spine": -8, "head": -4, "rootX": -3, "legF": 20, "kneeF": 4, "legB": -17, "kneeB": 12, "squash": 0.10}, "in_out_quad"),
	Keys.k(0.34, [-13, 56, 105], [106, 12, 90], {"torso": -5, "spine": 3, "head": -2, "rootX": -2, "legF": 20, "kneeF": 3, "legB": -19, "kneeB": 13, "squash": -0.02, "twist": 3}, "in_out_sine"),
	Keys.k(0.52, [-12, 56, 103], [103, 14, 90], {"torso": 3, "spine": 8, "head": 3, "rootX": 1, "legF": 21, "kneeF": 5, "legB": -21, "kneeB": 11, "squash": -0.03, "twist": 3}, "in_out_sine"),
	Keys.k(0.66, [-13, 56, 104], [104, 13, 90], {"torso": -3, "spine": 4, "head": 0, "rootX": -1, "legF": 20, "kneeF": 3, "legB": -20, "kneeB": 13, "squash": -0.02, "twist": 3}, "in_out_sine"),
	Keys.k(0.73, [-9, 54, 100], [44, 52, 90], {"torso": 5, "spine": 5, "head": 2, "rootX": -2, "legF": 25, "kneeF": 16, "legB": -20, "kneeB": 20, "squash": -0.08}, "in_out_quad"),
	Keys.k(W_TOSS, [2, 56, 108], [116, 12, 90], {"torso": 2, "spine": 0, "head": -4, "rootX": 3, "legF": 26, "kneeF": 12, "legB": -26, "kneeB": 5, "squash": 0.06, "strAB": 0.06}, "in_quad"),
	Keys.k(0.90, [24, 60, 136], [60, 30, 60], {"torso": 2, "spine": 3, "head": -2, "rootX": 1, "legF": 23, "kneeF": 14, "legB": -21, "kneeB": 10}, "in_out_quad"),
	Keys.k(1.0, FS, ON, {}, "in_out_sine"),
], {"lag": {"head": 0.03}})

## 1. The flick: back over the shoulder in one hand, a snap forward, and the yank.
static var C_FLICK: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [58, 74, 152], [-14, 36, 90], {"torso": 1, "spine": 2, "squash": -0.06, "rootX": -2, "head": 2, "legF": 25, "kneeF": 18, "legB": -20, "kneeB": 19}),
	Keys.k(0.13, [142, 74, 220], [30, 44, 90], {"torso": -13, "spine": -12, "twist": -7, "hips": 3, "squash": 0.05, "rootX": -7, "head": 9, "legF": 35, "kneeF": 6, "legB": -14, "kneeB": 32}, "out_quad"),
	Keys.k(0.23, [150, 78, 237], [42, 44, 90], {"torso": -18, "spine": -15, "twist": -8, "hips": 4, "squash": 0.02, "rootX": -10, "head": 12, "legF": 40, "kneeF": 6, "legB": -11, "kneeB": 40}),
	Keys.k(0.27, [124, 50, 196], [12, 52, 90], {"torso": 0, "spine": -7, "twist": 0, "squash": 0.0, "rootX": 3, "head": 2, "legF": 54, "kneeF": 48, "legB": -26, "kneeB": 10}, "in_quad"),
	Keys.k(0.33, [86, 2, 82], [-60, 26, 90], {"torso": 25, "spine": 14, "twist": 10, "hips": -5, "squash": -0.08, "rootX": 13, "head": -14, "legF": 55, "kneeF": 44, "legB": -45, "kneeB": 0, "strAF": 0.14}, "in_cubic", 1),
	Keys.k(0.42, [82, 4, 84], [-64, 30, 90], {"torso": 27, "spine": 15, "twist": 11, "hips": -5, "squash": -0.09, "rootX": 14, "head": -15, "legF": 56, "kneeF": 46, "legB": -46, "kneeB": 0, "strAF": 0.08}, "linear", 1),
	Keys.k(0.53, [74, 74, 172], [-34, 74, 90], {"torso": -20, "spine": -14, "twist": 2, "hips": 2, "squash": 0.02, "rootX": -9, "head": 12, "legF": 48, "kneeF": 8, "legB": -10, "kneeB": 40}, "out_back"),
	Keys.k(0.66, [70, 78, 166], [-32, 76, 90], {"torso": -18, "spine": -12, "twist": 2, "hips": 2, "squash": -0.01, "rootX": -8, "head": 11, "legF": 46, "kneeF": 10, "legB": -10, "kneeB": 39}, "in_out_sine"),
	Keys.k(0.83, [64, 74, 142], [-34, 50, 40], {"torso": 2, "spine": 1, "twist": 2, "squash": -0.03, "rootX": 0, "head": 0, "legF": 27, "kneeF": 16, "legB": -19, "kneeB": 18}, "in_out_sine"),
	Keys.k(1.0, FS, ON, {}, "settle"),
], {"lag": {"head": 0.03}})

## 2. The sweep: low behind him in both hands, and round level just over the floor.
static var C_SWEEP: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [30, 46, 84], ON, {"torso": 9, "spine": 7, "twist": -1, "squash": -0.09, "head": -2, "legF": 31, "kneeF": 30, "legB": -24, "kneeB": 24}),
	Keys.k(0.14, [-26, 14, -66], ON, {"torso": 13, "spine": 7, "twist": -9, "hips": 4, "squash": -0.15, "rootX": -7, "head": 2, "legF": 44, "kneeF": 52, "legB": -25, "kneeB": 50}, "out_quad"),
	Keys.k(0.25, [-40, 8, -94], ON, {"torso": 12, "spine": 6, "twist": -11, "hips": 5, "squash": -0.17, "rootX": -10, "head": 3, "legF": 47, "kneeF": 58, "legB": -26, "kneeB": 57}),
	Keys.k(0.30, [-8, 20, -58], ON, {"torso": 15, "spine": 8, "twist": -2, "squash": -0.16, "rootX": 1, "head": -2, "legF": 58, "kneeF": 70, "legB": -32, "kneeB": 34}, "in_quad"),
	Keys.k(0.40, [72, 2, 86], ON, {"torso": 23, "spine": 12, "twist": 11, "hips": -6, "squash": -0.16, "rootX": 13, "head": -13, "legF": 61, "kneeF": 66, "legB": -49, "kneeB": 6, "strAF": 0.1}, "in_cubic"),
	Keys.k(0.49, [92, 6, 116], ON, {"torso": 20, "spine": 9, "twist": 13, "hips": -6, "squash": -0.13, "rootX": 13, "head": -11, "legF": 60, "kneeF": 63, "legB": -48, "kneeB": 4, "strAF": 0.05}, "out_quad"),
	Keys.k(0.63, [98, 26, 146], ON, {"torso": 9, "spine": 2, "twist": 9, "hips": -3, "squash": -0.04, "rootX": 9, "head": -4, "legF": 48, "kneeF": 46, "legB": -38, "kneeB": 2}, "in_out_quad"),
	Keys.k(0.82, [58, 56, 134], ON, {"torso": 3, "spine": 3, "twist": 4, "squash": -0.02, "rootX": 3, "legF": 31, "kneeF": 25, "legB": -25, "kneeB": 8}, "in_out_sine"),
	Keys.k(1.0, FS, ON, {}, "settle"),
], {"lag": {"head": 0.03}})

## 3. The heave: a short toss, down under the load, up with all of him, and over.
static var C_LIFT: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [58, 52, 128], ON, {"torso": 0, "spine": 0, "squash": 0.03, "rootX": -2, "head": 3, "legF": 24, "kneeF": 10, "legB": -20, "kneeB": 18}),
	Keys.k(0.09, [84, 10, 90], ON, {"torso": 20, "spine": 12, "twist": 6, "squash": -0.06, "rootX": 9, "head": -11, "legF": 46, "kneeF": 34, "legB": -36, "kneeB": 2}, "out_quad"),
	Keys.k(0.21, [62, 18, 81], ON, {"torso": 34, "spine": 21, "twist": 5, "hips": -2, "squash": -0.18, "rootX": 9, "head": -20, "legF": 57, "kneeF": 72, "legB": -38, "kneeB": 38}, "in_out_quad"),
	Keys.k(0.32, [54, 22, 77], ON, {"torso": 38, "spine": 24, "twist": 5, "hips": -2, "squash": -0.22, "rootX": 8, "head": -22, "legF": 59, "kneeF": 80, "legB": -38, "kneeB": 46}),
	Keys.k(0.37, [92, 32, 116], ON, {"torso": 10, "spine": 4, "twist": 2, "squash": -0.04, "rootX": 2, "head": -4, "legF": 38, "kneeF": 34, "legB": -28, "kneeB": 20}, "in_quad"),
	Keys.k(0.45, [166, 26, 208], ON, {"torso": -20, "spine": -19, "twist": -3, "hips": 2, "squash": 0.16, "rootX": -7, "head": 11, "legF": 20, "kneeF": 2, "legB": -19, "kneeB": 3, "strAF": 0.12}, "in_cubic"),
	Keys.k(0.55, [174, 30, 220], ON, {"torso": -25, "spine": -22, "twist": -4, "hips": 3, "squash": 0.14, "rootX": -9, "head": 14, "legF": 26, "kneeF": 2, "legB": -15, "kneeB": 12}, "out_quad"),
	Keys.k(0.64, [82, 6, 87], ON, {"torso": 36, "spine": 20, "twist": 9, "hips": -5, "squash": -0.18, "rootX": 13, "head": -21, "legF": 61, "kneeF": 68, "legB": -48, "kneeB": 0, "strAF": 0.1}, "in_cubic"),
	Keys.k(0.72, [78, 8, 83], ON, {"torso": 37, "spine": 21, "twist": 9, "hips": -5, "squash": -0.19, "rootX": 13, "head": -21, "legF": 61, "kneeF": 69, "legB": -48, "kneeB": 0, "strAF": 0.05}),
	Keys.k(0.86, [62, 40, 112], ON, {"torso": 14, "spine": 8, "twist": 5, "squash": -0.05, "rootX": 6, "head": -6, "legF": 40, "kneeF": 38, "legB": -32, "kneeB": 2}, "in_out_quad"),
	Keys.k(1.0, FS, ON, {}, "settle"),
], {"lag": {"head": 0.03}})

## 큰 물고기: the hook goes down behind him, he turns his back on it and pulls; it gives, pulls him back, and
## comes: up over his shoulder and flat down in front.
static var C_FISH: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [80, 72, 172], ON, {"torso": -4, "spine": -4, "twist": -3, "squash": 0.04, "rootX": -2, "head": 4, "legF": 28, "kneeF": 10, "legB": -18, "kneeB": 20}),
	Keys.k(0.11, [146, 62, 250], ON, {"torso": -20, "spine": -17, "twist": -8, "hips": 4, "squash": -0.04, "rootX": -9, "head": 6, "legF": 42, "kneeF": 8, "legB": -12, "kneeB": 38}, "out_quad"),
	Keys.k(0.20, [158, 50, 236], ON, {"torso": 12, "spine": 9, "twist": 4, "squash": -0.13, "rootX": 6, "head": -5, "legF": 56, "kneeF": 58, "legB": -36, "kneeB": 12}, "in_out_quad"),
	Keys.k(0.28, [150, 60, 244], ON, {"torso": 0, "spine": 2, "twist": 0, "squash": -0.17, "rootX": -3, "head": 1, "legF": 50, "kneeF": 44, "legB": -24, "kneeB": 34}, "in_out_sine"),
	Keys.k(0.35, [160, 44, 230], ON, {"torso": 22, "spine": 15, "twist": 6, "squash": -0.15, "rootX": 11, "head": -10, "legF": 64, "kneeF": 68, "legB": -45, "kneeB": 4}, "in_out_quad"),
	Keys.k(0.40, [170, 20, 208], ON, {"torso": 6, "spine": -4, "twist": 3, "squash": 0.10, "rootX": 6, "head": -2, "legF": 32, "kneeF": 14, "legB": -32, "kneeB": 2, "strAF": 0.1}, "out_quad"),
	Keys.k(0.55, [158, 16, 184], ON, {"torso": -10, "spine": -13, "twist": 0, "squash": 0.15, "rootX": -2, "head": 8, "legF": 22, "kneeF": 2, "legB": -20, "kneeB": 4, "strAF": 0.06}, "in_out_sine"),
	Keys.k(0.65, [76, 6, 82], ON, {"torso": 44, "spine": 26, "twist": 10, "hips": -5, "squash": -0.21, "rootX": 14, "head": -26, "legF": 64, "kneeF": 77, "legB": -50, "kneeB": 0, "strAF": 0.12}, "in_cubic"),
	Keys.k(0.74, [73, 8, 79], ON, {"torso": 46, "spine": 27, "twist": 10, "hips": -5, "squash": -0.22, "rootX": 14, "head": -26, "legF": 64, "kneeF": 78, "legB": -50, "kneeB": 0, "strAF": 0.06}),
	Keys.k(0.87, [58, 38, 108], ON, {"torso": 18, "spine": 10, "twist": 5, "squash": -0.06, "rootX": 7, "head": -8, "legF": 43, "kneeF": 42, "legB": -34, "kneeB": 2}, "in_out_quad"),
	Keys.k(1.0, FS, ON, {}, "settle"),
], {"lag": {"head": 0.03}})

## 그물 던지기: the net goes far back in the free hand, he turns through the throw onto his toes, and then draws
## the rope in.
static var C_NET: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [46, 72, 142], [-24, 44, 90], {"torso": 10, "spine": 8, "twist": -2, "squash": -0.11, "head": -3, "legF": 34, "kneeF": 36, "legB": -26, "kneeB": 26}),
	Keys.k(0.15, [70, 62, 152], [-72, 14, 90], {"torso": 4, "spine": 2, "twist": -10, "hips": 4, "squash": -0.10, "rootX": -7, "head": 5, "legF": 42, "kneeF": 22, "legB": -17, "kneeB": 40}, "out_quad"),
	Keys.k(0.29, [82, 52, 158], [-104, 8, 90], {"torso": -11, "spine": -10, "twist": -13, "hips": 6, "squash": -0.05, "rootX": -12, "head": 12, "legF": 47, "kneeF": 8, "legB": -10, "kneeB": 46}, "in_out_sine"),
	Keys.k(0.34, [36, 40, 188], [-30, 34, 90], {"torso": 6, "spine": -4, "twist": 0, "squash": -0.04, "rootX": 3, "head": 0, "legF": 56, "kneeF": 40, "legB": -28, "kneeB": 14}, "in_quad"),
	Keys.k(0.40, [-46, 14, 244], [98, 2, 90], {"torso": 23, "spine": 11, "twist": 14, "hips": -6, "squash": 0.09, "rootX": 16, "head": -13, "legF": 46, "kneeF": 14, "legB": -50, "kneeB": 8, "strAB": 0.2}, "in_cubic"),
	Keys.k(0.52, [-54, 12, 254], [112, 4, 90], {"torso": 22, "spine": 10, "twist": 14, "hips": -6, "squash": 0.07, "rootX": 16, "head": -12, "legF": 46, "kneeF": 15, "legB": -50, "kneeB": 10, "strAB": 0.1}),
	Keys.k(0.66, [14, 66, 162], [44, 118, 90], {"torso": -12, "spine": -12, "twist": 2, "hips": 1, "squash": -0.02, "rootX": -6, "head": 9, "legF": 43, "kneeF": 14, "legB": -15, "kneeB": 38}, "out_back"),
	Keys.k(0.79, [26, 68, 146], [34, 120, 90], {"torso": -10, "spine": -10, "twist": 2, "squash": -0.02, "rootX": -5, "head": 8, "legF": 41, "kneeF": 16, "legB": -16, "kneeB": 36}),
	Keys.k(0.90, [34, 62, 134], [0, 76, 36], {"torso": -1, "spine": 0, "twist": 2, "squash": -0.02, "rootX": -1, "head": 2, "legF": 28, "kneeF": 16, "legB": -18, "kneeB": 20}, "in_out_sine"),
	Keys.k(1.0, FS, ON, {}, "in_out_quad"),
], {"lag": {"head": 0.02}})

## The awakening: something bites that is far too big. It drags him, he drags it, the rod grows with it, and out
## it comes.
static var C_CINE: Array = Rig.clip(STANCE_F, [
	Keys.k(0.0, [80, 76, 176], ON, {"torso": -4, "spine": -4, "squash": 0.03, "rootX": -2, "head": 4, "legF": 28, "kneeF": 10, "legB": -18, "kneeB": 20}),
	Keys.k(0.06, [128, 78, 232], ON, {"torso": -17, "spine": -14, "twist": -7, "squash": 0.03, "rootX": -9, "head": 11, "legF": 40, "kneeF": 6, "legB": -12, "kneeB": 38}, "out_quad"),
	Keys.k(CINE_T_CAST, [84, 4, 82], ON, {"torso": 24, "spine": 13, "twist": 9, "squash": -0.08, "rootX": 12, "head": -13, "legF": 54, "kneeF": 42, "legB": -44, "kneeB": 0, "strAF": 0.1}, "in_cubic"),
	Keys.k(0.18, [70, 34, 112], ON, {"torso": 6, "spine": 4, "twist": 3, "squash": -0.03, "rootX": 2, "head": -3, "legF": 30, "kneeF": 22, "legB": -25, "kneeB": 12}, "in_out_quad"),
	Keys.k(0.24, [84, 6, 84], ON, {"torso": 34, "spine": 18, "twist": 8, "squash": -0.10, "rootX": 20, "head": -20, "legF": 42, "kneeF": 26, "legB": -56, "kneeB": 0, "strAF": 0.14}, "out_back"),
	Keys.k(0.33, [94, 44, 136], ON, {"torso": -22, "spine": -16, "twist": 0, "hips": 3, "squash": -0.13, "rootX": -10, "head": 14, "legF": 55, "kneeF": 32, "legB": -6, "kneeB": 44}, "in_out_quad"),
	Keys.k(0.40, [86, 28, 114], ON, {"torso": -4, "spine": -4, "twist": 2, "squash": -0.12, "rootX": 1, "head": 3, "legF": 48, "kneeF": 34, "legB": -22, "kneeB": 26}, "in_out_sine"),
	Keys.k(0.49, [96, 50, 144], ON, {"torso": -29, "spine": -20, "twist": -2, "hips": 4, "squash": -0.18, "rootX": -14, "head": 17, "legF": 62, "kneeF": 46, "legB": -4, "kneeB": 62}, "in_out_quad"),
	Keys.k(0.545, [166, 24, 206], ON, {"torso": -14, "spine": -17, "twist": -3, "squash": 0.19, "rootX": -5, "head": 8, "legF": 20, "kneeF": 2, "legB": -20, "kneeB": 2, "strAF": 0.14}, "in_cubic"),
	Keys.k(0.65, [176, 26, 216], ON, {"torso": -23, "spine": -22, "twist": -4, "squash": 0.15, "rootX": -8, "head": 15, "legF": 25, "kneeF": 2, "legB": -16, "kneeB": 10}, "out_quad"),
	Keys.k(CINE_T_SLAP, [78, 6, 74], ON, {"torso": 42, "spine": 25, "twist": 10, "hips": -5, "squash": -0.21, "rootX": 14, "head": -25, "legF": 63, "kneeF": 75, "legB": -50, "kneeB": 0, "strAF": 0.12}, "in_cubic"),
	Keys.k(0.80, [74, 8, 68], ON, {"torso": 44, "spine": 26, "twist": 10, "hips": -5, "squash": -0.22, "rootX": 14, "head": -25, "legF": 63, "kneeF": 76, "legB": -50, "kneeB": 0}),
	Keys.k(0.90, [56, 44, 134], ON, {"torso": -5, "spine": -5, "twist": 3, "squash": 0.06, "rootX": 1, "head": 3, "legF": 24, "kneeF": 8, "legB": -22, "kneeB": 5}, "out_back"),
	Keys.k(1.0, FS, ON, {}, "in_out_quad"),
])

## The colour of his hits (Player.job_accent).
var accent: Color = Pal.FISHER

var _acts: Array[Dictionary] = []
var _act_fish: Dictionary = {}
var _act_net: Dictionary = {}
var _look_awake: bool = false

var _n: int = 0                   # basics since the last fish

# the one that hangs on the hook and is lifted
var _up_e: Enemy = null
var _up_from: Vector2 = Vector2.ZERO
var _up_to: Vector2 = Vector2.ZERO
var _up_t: float = -1.0           # -1 = nobody
var _up_dur: float = 0.2
var _up_h: float = 0.0
var _up_sid: int = 0

var _net_until: float = -1.0      # his nets are on somebody (or on their way) until then
var _saved: float = 0.0           # s this throw has given back (한 번에 많이)

# the end of the line
enum { HANG, BODY, ROUND, WATER }
var _ln: int = HANG
var _ln_t0: float = 0.0           # G.t: it leaves, it is there, it is let go
var _ln_t1: float = 0.0
var _ln_t2: float = 0.0
var _ln_from: Vector2 = Vector2.ZERO
var _ln_at: Vector2 = Vector2.ZERO
var _ln_e: Enemy = null
var _ln_a: float = 0.0            # the sweep: the aim it began with
var _ln_r: float = 0.0
var _fish: Node2D = null          # the one at the end of it
var _end: Vector2 = Vector2.INF   # where the hook is, on the screen plane of the world
var _end_v: Vector2 = Vector2.ZERO
var _out: float = 0.0             # px of line that are out
var _bend: float = 0.0            # radians at the tip
var _bend_v: float = 0.0
var _w_was: float = INF
var _tip_at: Vector2 = Vector2.ZERO    # figure space, of the figure drawn last
var _grow: float = 0.0            # 1 -> 0 while the rod pops to its new size
var _sway: float = 0.0            # radians the net in his hand hangs back, and where that hand was
var _sway_at: Vector2 = Vector2.INF

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_fish_n: int = 0
var _leg_hook_n: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"fisher"
	name = "낚시꾼"
	title = "뭐든 낚는 사람"
	tags = "중거리 / 끌어오기 / 쉬움"
	tagline = "적을 낚아서 끌어오고, 큰 물고기로 내리친다."
	glyph = "낚"
	base_stats = {"max_hp": 138.0, "atk": 10.5, "aspd": 0.95, "move": 252.0, "def": 0.20, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "그물 던지기"
	skill_icon = &"fisher_net"
	skill_cd = 9.0
	combo_len = 3
	aim_range = 330.0
	engage_range = 210.0
	stance = STANCE_F
	run_style = RUN_F
	moves = {&"start": [M_START, 0.30], &"stop": [M_STOP, 0.60], &"turn": [M_TURN, 0.38], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.55, "accel": 0.9, "stop": 0.85}
	awake_gain = {"max_hp": 60.0, "atk": 0.26, "aspd": 0.10}
	awaken_name = "낚시왕"
	awaken_title = "낚시꾼 각성"
	awaken_tagline = "낚싯대가 길어지고, 훨씬 큰 물고기가 올라온다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"fisher_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_FLICK, "move": 0.75, "cancel": 0.68, "blend": 0.034,
			"aim_pose": 0.35, "aim_back": 0.0, "strike_t": STRIKE[0],
			"events": [{"t": HOOK_T_OUT - 0.04, "fn": _snd_swing}, {"t": HOOK_T_OUT, "fn": _hook_out}, {"t": STRIKE[0], "fn": _hook_hit}],
		},
		{
			"id": &"fisher_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_SWEEP, "move": 0.75, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.3, "aim_back": 0.0, "strike_t": STRIKE[1], "lunge": {"from": 0.27, "to": STRIKE[1] - 0.01, "dist": 26.0, "stop": 96.0},
			"events": [{"t": SWEEP_T0, "fn": _sweep_out}, {"t": STRIKE[1] - 0.06, "fn": _snd_swing}, {"t": STRIKE[1], "fn": _sweep_hit}],
		},
		{
			"id": &"fisher_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_LIFT, "move": 0.75, "cancel": 0.78, "blend": 0.034,
			"aim_pose": 0.3, "aim_back": 0.0, "strike_t": LIFT_T_UP,
			"events": [{"t": LIFT_T_OUT, "fn": _lift_out}, {"t": LIFT_T_UP, "fn": _lift_up}, {"t": STRIKE[2] - 0.08, "fn": _snd_big}],
		},
	]
	_act_fish = {
		"id": &"fisher_fish", "kind": &"basic", "dur": FISH_DUR, "aspd": true, "clip": C_FISH, "move": 0.75, "cancel": 0.80, "blend": 0.034,
		"aim_pose": 0.25, "aim_back": 0.0, "strike_t": FISH_T_OUT,
		"events": [{"t": FISH_T_CAST, "fn": _fish_cast}, {"t": FISH_T_IN, "fn": _fish_in}, {"t": FISH_T_OUT, "fn": _fish_out}, {"t": FISH_T - 0.07, "fn": _snd_big}],
	}
	_act_net = {
		"id": &"fisher_net", "kind": &"skill", "dur": NET_DUR, "aspd": false, "clip": C_NET, "move": 0.3, "legs": true, "aim_range": NET_FAR, "aim_pose": 0.35, "aim_back": 0.0,
		"cancel": 0.72, "blend": 0.034, "on_start": _net_start,
		"events": [{"t": NET_T - 0.05, "fn": _snd_big}, {"t": NET_T, "fn": _net_throw}],
		"strikes": [NET_T],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_let_go()
	p.on(&"pre_hurt", _on_pre_hurt, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	p.keep(&"fisher_fish", func() -> int: return _n, func(v: Variant) -> void: _n = clampi(int(v), 0, FISH_EVERY - 1))
	p.keep_vars(&"fisher_net", self, [], [&"_net_until"])


func win_clip() -> Dictionary:
	return win(&"fisher_win", C_WIN, 0.80, [0.34, 0.68], {"events": [{"t": W_TOSS, "fn": _win_toss}, {"t": W_PLOP, "fn": _win_plop}]})


func open_clip() -> Dictionary:
	return open_move(&"fisher_open", C_OPEN, 1.0, {"events": [{"t": OP_NIB, "fn": _open_nib}, {"t": OP_UP - 0.06, "fn": _win_toss}]})


func _win_toss(_p: Player) -> void:
	Sfx.play(&"dash", 0.2, 1.1)


func _open_nib(_p: Player) -> void:
	Sfx.play(&"ui_tap", 0.35, 1.2)


func basic(_p: Player, step: int) -> Dictionary:
	return _act_fish if _n >= fish_every() - 1 else _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	return _act_net


func update(p: Player, dt: float) -> void:
	_grow = maxf(0.0, _grow - dt / 0.3)
	_tick_lift(p, dt)
	_tick_line(p, dt)
	_tick_bundle(p, dt)


func _on_stage(_stage: int) -> void:
	_let_go()


## Nobody and nothing is on the line any more.
func _let_go() -> void:
	_ln = HANG
	_ln_e = null
	_fish = null
	_up_e = null
	_up_t = -1.0
	_net_until = -1.0


# pulling up: the rod comes over his shoulder, down in front of him, too far, and back up
static var STOP_U := PackedFloat32Array([0.0, 0.16, 0.44, 0.58, 0.82, 1.0])
static var STOP_W := PackedFloat32Array([236.0, 232.0, 92.0, 88.0, 134.0, 127.0])
static var STOP_A := PackedFloat32Array([26.0, 34.0, 78.0, 68.0, 32.0, 36.0])
static var STOP_E := PackedFloat32Array([114.0, 104.0, 14.0, 22.0, 66.0, 60.0])


## Now and then he gives the rod two small lifts, and looks after the float.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var st := p.stop_frac() if p != null else -1.0
	if st >= 0.0:
		out[Rig.ARM_F] = Rig.keyed(STOP_U, STOP_A, st)
		out[Rig.ELBOW_F] = Rig.keyed(STOP_U, STOP_E, st)
		out[Rig.WEAPON_F] = Rig.keyed(STOP_U, STOP_W, st) - out[Rig.ARM_F] - out[Rig.ELBOW_F]
		# the free hand comes to the grip while it swings down
		var g := smoothstep(0.2, 0.44, st)
		out[Rig.ARM_B] = lerpf(-30.0, out[Rig.ARM_B], g)
		out[Rig.WEAPON_B] = 90.0 * (1.0 - g) - out[Rig.ARM_B] - out[Rig.ELBOW_B]
		return
	var u := fposmod(time + 0.8, 3.4) / 1.0
	if u < 1.0:
		var k := sin(u * PI) * absf(sin(u * TAU))
		out[Rig.WEAPON_F] += 15.0 * k
		out[Rig.ELBOW_F] += 9.0 * k
		out[Rig.TORSO] -= 3.0 * k
		out[Rig.HEAD] += 5.0 * sin(u * PI)
	_on(out)


## The rod lies over his shoulder and nods behind him, half a step late; the other arm hangs and swings.
func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * STEP_K
	Rig.run(out, stance, ph, run_style)
	var s1 := sin(ph - 0.5)
	var s2 := sin(ph * 2.0 - 1.9)
	var arm := 26.0 + s1 * 4.0
	var elbow := 114.0 + s2 * 5.0
	var rod := 238.0 + s2 * 9.0
	if p != null:
		# setting off, turning: it is still out in front of him, and goes up over his head after him
		var u := maxf(p.start_frac(), p.turn_frac())
		if u >= 0.0:
			var late := 1.0 - smoothstep(0.12, 0.92, u)
			arm = lerpf(arm, 48.0, late)
			elbow = lerpf(elbow, 54.0, late)
			rod = lerpf(rod, 120.0, late)
	out[Rig.ARM_F] = arm
	out[Rig.ELBOW_F] = elbow
	out[Rig.WEAPON_F] = rod - arm - elbow
	out[Rig.WEAPON_B] = 90.0 - out[Rig.ARM_B] - out[Rig.ELBOW_B]


static func _on(out: PackedFloat32Array) -> void:
	out[Rig.WEAPON_B] = -out[Rig.ARM_B] - out[Rig.ELBOW_B]


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("낚싯대 세 번", "바늘을 던져 먼 적을 끌어오고, 낚싯대로 쓸고, 한 명을 들어 올렸다가 내리친다.",
			[["바늘", HOOK_MULT, "b1"], ["쓸기", SWEEP_MULT, "b2"], ["들었다 내리치기", LIFT_MULT, "b3"]], [["떨어진 자리의 적", pct(LIFT_AROUND)], ["바늘이 닿는 거리", share(HOOK_REACH)], ["끌어오는 거리", share(HOOK_PULL)]]),
		fact("특성", "큰 물고기", "평타를 몇 번 하면 다음 평타에 큰 물고기가 올라와 적을 덮친다. 헛친 평타도 센다.",
			[["물고기", "평타 %d번째마다" % FISH_EVERY, "t_every"], ["물고기의 피해", pct(FISH_MULT), "t_fish"], ["덮치는 넓이", share(FISH_R)], ["기절", sec(FISH_STUN)]]),
		fact("스킬", skill_label, "그물을 던져 안의 적을 한데 모아 묶는다. 모인 적은 한꺼번에 칠 수 있다.",
			[["한 적에게", pct(NET_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["묶는 시간", sec(NET_HOLD)], ["그물의 넓이", share(NET_R)], ["던지는 거리", share(NET_FAR)]]),
		fact("각성", awaken_name, "낚싯대가 길어지고, 훨씬 큰 물고기가 올라와 앞으로 미끄러진다. 그물을 둘 던진다.",
			gain_nums(awake_gain, awake_heal) + [["바늘이 닿는 거리", share(AW_HOOK)], ["물고기가 덮치는 넓이", share(AW_FISH_R)], ["미끄러지며", "+" + pct(AW_SLIDE_MULT)], ["그물 두 개", "하나에 " + pct(NET_MULT)]]),
		fact("강점", "", "흩어진 적을 한데 모은다. 멀리 숨어서 쏘는 적도 끌어낸다."),
		fact("약점", "", "정예와 보스는 거의 안 끌려온다. 적을 모은 만큼 자기도 위험하다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 바늘로 걸어 끌어오고, 들었다 놓는다", "특성 · 큰 물고기: 평타 %s번째마다 %s" % [str(FISH_EVERY), pct(FISH_MULT)], "스킬 · 그물: %s를 주고 한데 모아 묶는다" % pct(NET_MULT)]


func awaken_lines() -> Array[String]:
	return ["낚싯대가 길어져 더 멀리까지 닿는다", "물고기가 훨씬 커지고 앞으로 미끄러진다", "그물을 한 번에 두 개 던진다"]


# --- 큰 물고기 --------------------------------------------------------------------------------------------------

func fish_every() -> int:
	return TR_OFTEN if has_trait(&"often") else FISH_EVERY


func fish_stun() -> float:
	return TR_FLOP_STUN if has_trait(&"flop") else FISH_STUN


func _count() -> void:
	_n = mini(_n + 1, fish_every() - 1)
	if _n == fish_every() - 1:
		Sfx.play(&"ui_ready", 0.35, 1.3)


## Behind him, in the floor.
func _hole(p: Player) -> Vector2:
	return Mx.clamp_to_rect(p.position - p.aim * 74.0 - Vector2(float(p.facing) * 12.0, 0.0), Cfg.ARENA, 10.0)


func _fish_cast(p: Player) -> void:
	Sfx.play(&"swing", 0.7, 1.2)
	_send(WATER, (FISH_T_IN - FISH_T_CAST) * p.act_dur, (FISH_T_OUT - FISH_T_IN) * p.act_dur + 0.02)
	_ln_at = _hole(p)


func _fish_in(_p: Player) -> void:
	_fx_ripple(_ln_at, 1.0)


func _fish_out(p: Player) -> void:
	_n = 0
	var e := p.auto_target(FISH_FAR + 40.0)
	var to := p.position + p.aim * 120.0
	if e != null:
		var v := e.position - p.position
		to = p.position + v.normalized() * clampf(v.length(), FISH_NEAR * (AW_FISH_SIZE if awakened else FISH_SIZE), FISH_FAR)
	_fish = _jump(p, _ln_at, to, (FISH_T - FISH_T_OUT) * p.act_dur, &"basic", FISH_MULT)
	_fish.sid = p.begin_swing(&"fisher_fish")
	_send(WATER, 0.0, 0.1)
	_fx_fish_out(p, _ln_at)


## One fish on its way. It strikes when it is down, whatever he does by then.
func _jump(p: Player, from: Vector2, to: Vector2, sec: float, src: StringName, mult: float) -> Node2D:
	var f := Catch.new()
	var big := awakened and src == &"basic"
	f.fish(from, to, sec, AW_FISH_SIZE if big else FISH_SIZE, AW_SLIDE if big else 0.0, float(p.facing))
	f.r = (AW_FISH_R if big else FISH_R) * p.area()
	f.src = src
	f.mult = mult
	f.on_land = _fish_down
	f.on_touch = _fish_slides
	f.on_dive = _fx_dive
	p.world.add_extra(f)
	return f


func _fish_hit(f: Node2D, mult: float) -> Hit:
	var more := 1.0 + (TR_FLOP_DMG if has_trait(&"flop") else 0.0)
	var h := Hit.make(f.src, mult * more, &"heavy").with_tag(&"fisher_fish").with_accent(Pal.FISHER).with_origin(f.position)
	Tally.made(h, &"trait:fisher:flop", more)
	h.swing_id = f.sid
	h.melee = false
	return h


func _fish_down(f: Node2D) -> void:
	var p := G.player
	if p == null or p.dead:
		return
	_fx_fish_down(f)
	var list := p.world.enemies_in_circle(f.position, f.r)
	f.skip(list)
	var h := _fish_hit(f, f.mult).with_knock(TR_FLOP_PUSH if has_trait(&"flop") else 14.0).with_stun(fish_stun())
	p.world.strike_list(list, h)


func _fish_slides(e: Enemy, f: Node2D) -> void:
	var p := G.player
	if p == null or p.dead:
		return
	p.world.hit_one(e, _fish_hit(f, AW_SLIDE_MULT).with_dir(f.dir).with_knock(60.0))


# --- basics ---------------------------------------------------------------------------------------------------

func hook_reach() -> float:
	return AW_HOOK if awakened else HOOK_REACH


func sweep_reach() -> float:
	return AW_SWEEP if awakened else SWEEP_REACH


## The body he means: the one he aims at, else the nearest one the hook can reach.
func _prey(p: Player) -> Enemy:
	var far := hook_reach() * maxf(1.0, p.area())
	var e := p.aim_target
	if is_instance_valid(e) and not e.dead and e.position.distance_to(p.position) <= far + e.radius:
		return e
	return p.world.nearest_enemy(p.position, far)


## Toward him, never into him. Too heavy ones hardly come, a boss not at all.
func _pull(e: Enemy, to: Vector2, px: float, keep: float) -> void:
	if not is_instance_valid(e) or e.dead or e.leads() or e.armored():
		return
	var v := to - e.position
	var d := v.length()
	var by := minf(px * (PULL_ELITE if e.is_elite else 1.0), d - keep)
	if by > 1.0:
		e.knockback(v / d, by, 9.0)


func _hooked(e: Enemy) -> void:
	if has_trait(&"sharp") and is_instance_valid(e) and not e.dead:
		e.add_vuln(&"fisher_hook", TR_SHARP, TR_SHARP_T)


func _hook_out(p: Player) -> void:
	_send(BODY, (STRIKE[0] - HOOK_T_OUT) * p.act_dur, 0.10)
	_aim_line(p, _prey(p))


## The hook is there: it bites, and he pulls.
func _hook_hit(p: Player) -> void:
	var sid := p.begin_swing(&"fisher_1")
	_count()
	var e := _ln_e
	if not is_instance_valid(e) or e.dead:
		e = _prey(p)
	if e == null:
		_ln_t2 = G.t
		return
	_ln_e = e
	_hook_one(p, e, sid, HOOK_MULT, &"")
	if not has_trait(&"second"):
		return
	var next := _next_to(p, e)
	if next != null:
		_send(BODY, 0.06, 0.09)
		_aim_line(p, next)
		p.world.defer(0.06, _hook_second.bind(p, next, sid))


func _hook_one(p: Player, e: Enemy, sid: int, mult: float, who: StringName) -> void:
	var toward := (p.position - e.position).normalized()
	_fx_bite(e, toward)
	var h := Hit.make(&"basic", mult, &"medium").with_tag(&"fisher_1").with_knock(0.0).with_dir(toward).with_accent(Pal.FISHER).with_by(who)
	h.origin = p.position
	h.swing_id = sid
	h.melee = false
	p.world.hit_one(e, h)
	_hooked(e)
	_pull(e, p.position, HOOK_PULL, PULL_KEEP)


func _next_to(p: Player, e: Enemy) -> Enemy:
	return p.world.nearest_enemy(e.position, TR_SECOND_R, e)


func _hook_second(p: Player, e: Variant, sid: int) -> void:
	if is_instance_valid(p) and not p.dead and is_instance_valid(e) and not e.dead:
		_hook_one(p, e, sid, TR_SECOND, &"trait:fisher:second")


func _sweep_out(p: Player) -> void:
	_send(ROUND, (SWEEP_T1 - SWEEP_T0) * p.act_dur, 0.0)
	_ln_a = p.aim.angle()
	_ln_r = sweep_reach() * p.area()


func _sweep_hit(p: Player) -> void:
	_fx_sweep(p, sweep_reach() * p.area())
	_count()
	p.melee(Hit.make(&"basic", SWEEP_MULT, &"medium").with_tag(&"fisher_2").with_knock(24.0), sweep_reach(), SWEEP_HALF)


func _lift_out(p: Player) -> void:
	Sfx.play(&"swing", 0.6, 1.3)
	_send(BODY, (LIFT_T_IN - LIFT_T_OUT) * p.act_dur, (STRIKE[2] - LIFT_T_IN) * p.act_dur)
	_aim_line(p, _prey(p))


## Up he goes. It comes down on the thickest place near it.
func _lift_up(p: Player) -> void:
	var sid := p.begin_swing(&"fisher_3")
	_count()
	if _up_t >= 0.0:
		_drop(p)
	var e := _ln_e
	if not is_instance_valid(e) or e.dead:
		e = _prey(p)
		_aim_line(p, e)
	if e == null:
		return
	_up_e = e
	_up_sid = sid
	_up_t = 0.0
	_up_dur = maxf((STRIKE[2] - LIFT_T_UP) * p.act_dur, 0.05)
	_up_from = e.position
	_up_to = e.position
	_up_h = 0.0
	_fx_heave(p, e)
	if e.leads() or e.armored():
		return
	_up_h = LIFT_H * (0.4 if e.is_elite else 1.0)
	if not e.is_elite:
		_up_to = _among(p, e)
	e.stun(_up_dur + 0.05)            # whatever it was about to do comes to nothing


## Where it is dropped: beside its nearest neighbour, or a step nearer to him.
func _among(p: Player, e: Enemy) -> Vector2:
	var o := p.world.nearest_enemy(e.position, LIFT_FAR + 40.0, e)
	var to := e.position + (p.position - e.position).limit_length(40.0)
	if o != null:
		var v := o.position - e.position
		to = e.position + v.normalized() * clampf(v.length() - o.radius - e.radius * 0.5, 0.0, LIFT_FAR)
	return Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD)


func _tick_lift(p: Player, dt: float) -> void:
	if _up_t < 0.0:
		return
	_up_t += dt
	var u := minf(_up_t / _up_dur, 1.0)
	var alive := is_instance_valid(_up_e) and not _up_e.dead
	if alive and _up_h > 0.0:
		_up_e.z = maxf(_up_h * (1.0 - pow(absf(2.0 * u - 1.0), 2.4)), 1.0)
		_up_e.vz = 0.0
		_up_e.push = Vector2.ZERO
		_up_e.position = _up_from.lerp(_up_to, smoothstep(0.0, 1.0, u))
		_up_e.stagger_t = maxf(_up_e.stagger_t, 0.06)
	if u >= 1.0:
		_drop(p)


## Down on the others.
func _drop(p: Player) -> void:
	_up_t = -1.0
	var e := _up_e
	_up_e = null
	var at := _up_to
	var r := LIFT_R * p.area()
	var alive := is_instance_valid(e) and not e.dead
	if alive:
		if _up_h > 0.0:
			e.z = 0.0
			e.vz = 0.0
			e.pop_squash(1.34, 0.7)
		at = e.position
	_fx_drop(at, r)
	var around := p.world.enemies_in_circle(at, r)
	if alive:
		around.erase(e)
		var h := _lift_hit(LIFT_MULT, &"heavy", at)
		h.dir = p.aim
		p.world.hit_one(e, h)
		_hooked(e)
	if not around.is_empty():
		p.world.strike_list(around, _lift_hit(LIFT_AROUND, &"medium", at).with_knock(26.0))


func _lift_hit(mult: float, feel: StringName, at: Vector2) -> Hit:
	var h := Hit.make(&"basic", mult, feel).with_tag(&"fisher_3").with_knock(8.0).with_accent(Pal.FISHER).with_origin(at)
	h.swing_id = _up_sid
	h.melee = false
	return h


# --- 그물 던지기 -------------------------------------------------------------------------------------------------

func net_hold() -> float:
	return NET_HOLD + (TR_HOLD if has_trait(&"hold") else 0.0)


func _net_start(p: Player) -> void:
	_net_until = G.t + NET_DUR
	Sfx.play(&"sheathe", 0.8, 0.8)
	_fx_net_wind(p)


func _net_throw(p: Player) -> void:
	_saved = 0.0
	_net_until = G.t + NET_FLY + net_hold()
	var r := NET_R * p.area()
	var first := _thickest(p, NET_FAR, r, [])
	_throw_net(p, first, r, NET_MULT, net_hold(), &"skill", NET_FLY)
	if awakened:
		# the second one over the next group; if there is none, over the same one
		var rest := p.world.enemies_in_circle(first, r)
		_throw_net(p, _thickest(p, NET_FAR, r, rest, first), r, NET_MULT, net_hold(), &"skill", NET_FLY + AW_NET_GAP)
		_net_until += AW_NET_GAP


## The place within `far` px where a net of radius `r` covers the most of them, those in `skip` left out: over
## the middle of a group or right over one of it. Nobody: `none`, or a step ahead of him.
func _thickest(p: Player, far: float, r: float, skip: Array[Enemy], none: Vector2 = Vector2.INF) -> Vector2:
	var best := p.position + p.aim * 200.0 if none == Vector2.INF else none
	var top := 0.0
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable or skip.has(e) or e.position.distance_to(p.position) > far + e.radius:
			continue
		var n := 0
		var sum := Vector2.ZERO
		for o: Enemy in p.world.enemies:
			if not o.dead and o.targetable and not skip.has(o) and o.position.distance_to(e.position) <= r * 1.4:
				n += 1
				sum += o.position
		for at: Vector2 in [sum / float(n), e.position]:
			var score := 1000.0 * float(_covered(p, at, r, skip)) - at.distance_to(p.position)
			if score > top:
				top = score
				best = at
	return Mx.clamp_to_rect(best, Cfg.ARENA, Cfg.ARENA_PAD)


func _covered(p: Player, at: Vector2, r: float, skip: Array[Enemy]) -> int:
	var n := 0
	for o: Enemy in p.world.enemies:
		if not o.dead and o.targetable and not skip.has(o) and o.position.distance_to(at) <= r + o.radius * 0.5:
			n += 1
	return n


func _throw_net(p: Player, to: Vector2, r: float, mult: float, hold: float, src: StringName, sec: float) -> void:
	var c := Catch.new()
	c.net(p.hand_world(false), to, sec, r, hold)
	c.src = src
	c.sid = p.cast_id
	c.mult = mult
	c.on_land = _net_down
	p.world.add_extra(c)
	p.aloft(src, sec, 0.5 if awakened and src == &"skill" else 1.0)
	_fx_net_out(p)


## It is over them: everyone in it is hurt, and drawn to its middle and held.
func _net_down(c: Node2D) -> void:
	var p := G.player
	if p == null or p.dead:
		return
	var at: Vector2 = c.position
	var list := p.world.enemies_in_circle(at, c.r)
	_fx_net_down(at, c.r)
	var h := Hit.make(c.src, c.mult, &"skill").with_tag(&"fisher_net" if c.src == &"skill" else &"fisher_sub_net").with_knock(0.0).with_accent(Pal.FISHER).with_origin(at)
	h.cast_id = c.sid
	h.melee = false
	p.world.strike_list(list, h)
	if has_trait(&"many") and c.src == &"skill":
		var sec := minf(TR_MANY * float(list.size()), TR_MANY_MAX - _saved)
		_saved += sec
		p.cd_skill.refund(sec)
	var mid := _beside(p, at)
	var n := 0
	for e in list:
		if not is_instance_valid(e) or e.dead or e.leads():
			continue
		# a loose heap: the first one in the middle, the others round it
		var ring := 0.0 if n == 0 else 13.0 + 7.0 * sqrt(float(n))
		n += 1
		_pull(e, mid + Vector2.from_angle(float(n) * 2.4) * ring, c.r, 0.0)
		e.stun(c.hold)
		if has_trait(&"inside") and c.src == &"skill":
			e.add_vuln(&"fisher_net", TR_INSIDE, c.hold)
		c.caught.append(e)


## Where they are heaped up: in the middle of the net, but not on top of himself.
func _beside(p: Player, at: Vector2) -> Vector2:
	var v := at - p.position
	if v.length() >= NET_OFF:
		return at
	var d := v.normalized() if v.length() > 8.0 else p.aim
	return Mx.clamp_to_rect(p.position + d * NET_OFF, Cfg.ARENA, Cfg.ARENA_PAD)


func _on_pre_hurt(h: Hit) -> void:
	if h.amount > 0.0 and G.t < _net_until and has_trait(&"hide"):
		h.amount *= 1.0 - TR_HIDE


# --- the line ----------------------------------------------------------------------------------------------------

## The hook leaves for somewhere: `sec` on the way, `hold` there, and then it comes back by itself.
func _send(what: int, sec: float, hold: float) -> void:
	_ln = what
	_ln_e = null
	_ln_from = _end
	_ln_t0 = G.t
	_ln_t1 = G.t + sec
	_ln_t2 = _ln_t1 + hold


func _aim_line(p: Player, e: Enemy) -> void:
	_ln_e = e
	_ln_at = e.chest() if e != null else p.position + p.aim * hook_reach() * 0.8 + Vector2(0.0, -30.0)


func _tip(p: Player) -> Vector2:
	return p.to_world(Look.bend_rod(p.j.hand(true), p.j.w_f, _bend, _rod_px(p) * Look.short(p.j.w_f)))


func _rod_px(p: Player) -> float:
	return Look.length(_awake()) * p.j.s * (1.0 + 0.3 * _grow)


## px of line that hang from the tip when nothing is on it. Full float: something nibbles.
func _rest() -> float:
	if _n < fish_every() - 1:
		return Look.REST
	return Look.REST - 9.0 * absf(sin(G.t * 9.0))


func _tick_line(p: Player, dt: float) -> void:
	var tip := _tip(p)
	if _end == Vector2.INF or _end.distance_squared_to(tip) > 640000.0:
		_end = tip + Vector2(0.0, Look.REST)
		_end_v = Vector2.ZERO
		_out = Look.REST
	var was := _end
	var load_k := _drive(p, tip)
	if load_k >= 0.0:
		_end_v = ((_end - was) / dt).limit_length(900.0)
		_out = _end.distance_to(tip)
	else:
		# free: it is reeled in, and hangs and swings
		load_k = 0.0
		_ln = HANG
		var want := _rest()
		_out = maxf(want, _out - 2600.0 * dt) if _out > want else want
		_end_v.y += 1500.0 * dt
		_end_v *= exp(-3.2 * dt)
		_end += _end_v * dt
		var v := _end - tip
		var ln := v.length()
		if ln > _out:
			v /= ln
			_end = tip + v * _out
			_end_v -= v * maxf(_end_v.dot(v), 0.0)
	_tick_bend(p, tip, load_k, dt)


## Where the hook is while it is not free. Returns how hard it pulls at the rod, -1 = it is free.
func _drive(p: Player, tip: Vector2) -> float:
	if is_instance_valid(_fish):
		if _fish.hooked():
			_end = _fish.mouth()
			return 0.8
		_fish = null
	if _ln == HANG or G.t >= _ln_t2:
		return -1.0
	var u := clampf((G.t - _ln_t0) / maxf(_ln_t1 - _ln_t0, 0.001), 0.0, 1.0)
	if _ln == ROUND:
		# round him from behind to past his front, out to its full length on the way
		var a := _ln_a + float(p.facing) * lerpf(2.5, -1.05, u)
		var far := _ln_r * lerpf(0.42, 1.0, smoothstep(0.0, 0.42, u)) * lerpf(1.0, 0.8, smoothstep(0.72, 1.0, u))
		_end = p.position + Vector2(cos(a), sin(a) * 0.86) * far + Vector2(0.0, -16.0)
		return 0.35
	if is_instance_valid(_ln_e) and not _ln_e.dead:
		_ln_at = _ln_e.chest()
	if u < 1.0:
		_end = _ln_from.lerp(_ln_at, u) + Vector2(0.0, -26.0 * sin(u * PI))
		return 0.0
	_end = _ln_at
	return 0.62 if _ln_at.distance_squared_to(tip) > 100.0 else 0.0


## It lags behind the hand, and leans toward what hangs on it.
func _tick_bend(p: Player, tip: Vector2, load_k: float, dt: float) -> void:
	var a := p.j.w_f
	if _w_was == INF:
		_w_was = a
	var spin := wrapf(a - _w_was, -PI, PI) / dt
	_w_was = a
	var want := clampf(-spin * 0.024, -1.0, 1.0)
	if load_k > 0.0:
		var v := _end - tip
		want += load_k * clampf(wrapf(atan2(v.x * float(p.facing), v.y) - a, -PI, PI), -1.7, 1.7)
	want = clampf(want, -1.25, 1.25)
	# in small steps: in one big one (30 pictures a second) the rod would shiver
	var n := ceili(dt * 120.0)
	for i in n:
		_bend_v += ((want - _bend) * 1500.0 - _bend_v * 34.0) * dt / float(n)
		_bend += _bend_v * dt / float(n)
	_bend = clampf(_bend, -1.35, 1.35)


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
		"id": &"fisher_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_CAST - 0.02, "fn": _cine_cast}, {"t": CINE_T_IN, "fn": _cine_in}, {"t": CINE_T_GROW, "fn": _cine_grow},
			{"t": CINE_T_OUT, "fn": _cine_out}, {"t": CINE_T_SLAP + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin()


func _cine_spot(p: Player) -> Vector2:
	return Mx.clamp_to_rect(p.position + Vector2(float(p.facing) * 172.0, 6.0), Cfg.ARENA, 30.0)


func _cine_cast(p: Player) -> void:
	Sfx.play(&"swing", 0.9, 1.0)
	_send(WATER, (CINE_T_IN - CINE_T_CAST + 0.02) * CINE_DUR, (CINE_T_OUT - CINE_T_IN) * CINE_DUR + 0.02)
	_ln_at = _cine_spot(p)


func _cine_in(_p: Player) -> void:
	_fx_ripple(_ln_at, 1.6)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_grow = 1.0
	Sfx.play(&"shield_up", 1.0, 0.8)
	G.haptic(2)
	_fx_cine_grow(p, _ln_at)


## The biggest of them all.
func _cine_out(p: Player) -> void:
	var f := Catch.new()
	f.fish(_ln_at, _ln_at, (CINE_T_SLAP - CINE_T_OUT) * CINE_DUR, 2.5, 0.0, -float(p.facing))
	f.be(Look.CATFISH)
	f.on_land = _cine_slap
	f.on_dive = _fx_dive
	p.world.add_extra(f)
	_fish = f
	_fx_cine_out(_ln_at)


func _cine_slap(f: Node2D) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.12, true)
	_fx_cine_slap(f)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"fisher_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.FISHER)
		h.origin = f.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 낚시왕", Pal.FISHER, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"often", "name": "자주 무는 물고기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "큰 물고기가 평타 %s번째마다 나온다" % str(TR_OFTEN),
			"detail": "원래는 여섯 번째마다 나온다. 헛친 평타도 세고, 센 수는 다음 스테이지로 이어진다.",
		},
		{
			"id": &"hold", "name": "안 풀리는 그물", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "그물이 적을 %s 더 묶는다" % sec(TR_HOLD),
			"detail": "그물에 잡힌 적이 %s가 아니라 %s 동안 묶인다. 정예도 똑같이 묶인다." % [sec(NET_HOLD), sec(NET_HOLD + TR_HOLD)],
		},
		{
			"id": &"sharp", "name": "뾰족한 바늘", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "바늘에 걸린 적은 %s간 피해 +%s" % [sec(TR_SHARP_T), pct(TR_SHARP)],
			"detail": "첫 번째와 세 번째 평타가 건다. 그 뒤 %s 동안 모든 피해를 더 받고, 다시 걸리면 %s를 새로 센다. 보스도 같다." % [sec(TR_SHARP_T), sec(TR_SHARP_T)],
		},
		{
			"id": &"second", "name": "바늘 두 개", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "바늘이 옆의 적도 걸어 당긴다. %s" % pct(TR_SECOND),
			"detail": "걸린 적에게서 화면 폭의 1/4쯤 안의 가장 가까운 적도 공격력 %s 피해를 받고 끌려온다." % pct(TR_SECOND),
		},
		{
			"id": &"inside", "name": "그물 속 때리기", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "그물에 묶인 적은 피해 +%s" % pct(TR_INSIDE),
			"detail": "묶여 있는 %s 동안 모든 피해를 더 받는다. 특성 '안 풀리는 그물'이 있으면 %s 동안이다." % [sec(NET_HOLD), sec(NET_HOLD + TR_HOLD)],
		},
		{
			"id": &"many", "name": "한 번에 많이", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "그물에 든 적 한 명당 스킬 쿨타임 -%s" % sec(TR_MANY),
			"detail": "그물에 맞아 쓰러진 적과 보스도 센다. 각성하면 두 그물에 든 적을 모두 센다.",
		},
		{
			"id": &"hide", "name": "그물 치고 버티기", "group": "방", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "그물이 펴져 있으면 받는 피해 -%s" % pct(TR_HIDE),
			"detail": "던지기 시작할 때부터 2초쯤이고, 특성 '안 풀리는 그물'이 있으면 3초쯤이다. 아무도 안 걸려도 같다.",
		},
		{
			"id": &"flop", "name": "힘센 물고기", "group": "유", "build": "특성", "rarity": Rarity.RARE,
			"desc": "큰 물고기 피해 +%s, %s 기절시킨다" % [pct(TR_FLOP_DMG), sec(TR_FLOP_STUN)],
			"detail": "깔린 적이 화면 폭의 1/7쯤 밀려난다. 원래는 %s 기절한다. 정예는 %s를 다 기절한다." % [sec(FISH_STUN), sec(TR_FLOP_STUN)],
		},
	]


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"fish", "kind": "trait", "name": "큰 물고기", "desc": "평타 %s번마다 물고기가 덮친다. %s" % [str(LEG_FISH_EVERY), pct(LEG_FISH_MULT)],
			"detail": "가장 가까운 적 쪽에 떨어져 화면 폭의 1/6쯤 안의 적 모두를 %s 기절시킨다. 헛친 평타도 센다." % sec(FISH_STUN),
			"apply": func(p: Player) -> void: _legacy(p, &"fish"),
		},
		{
			"id": &"hook", "kind": "basic", "name": "바늘 던지기", "desc": "평타 %s번마다 먼 적을 끌어온다. %s" % [str(LEG_HOOK_EVERY), pct(LEG_HOOK_MULT)],
			"detail": "가장 먼 적을 화면 폭의 1/6쯤 끌어온다. 헛친 평타도 센다.",
			"apply": func(p: Player) -> void: _legacy(p, &"hook"),
		},
		{
			"id": &"net", "kind": "skill", "name": "그물 던지기", "desc": "그물로 모아 묶는다. %s, 쿨타임 %s" % [pct(LEG_NET_MULT), sec(LEG_NET_CD)],
			"detail": "적이 가장 많이 모인 곳에 던져, 화면 폭의 1/5쯤 안의 적을 한데 모아 %s 동안 묶는다." % sec(LEG_NET_HOLD),
			"apply": func(p: Player) -> void: _legacy(p, &"net"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the state. The sub-job
## instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"fisher_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"fisher_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	match which:
		&"fish":
			_leg_fish_n = 0
			p.off_owner(&"legacy_fisher_fish")
			p.on(&"basic_swing", _leg_fish, &"legacy_fisher_fish")
			p.keep_vars(&"fisher_leg_fish", self, [&"_leg_fish_n"])
		&"hook":
			_leg_hook_n = 0
			p.off_owner(&"legacy_fisher_hook")
			p.on(&"basic_swing", _leg_hook, &"legacy_fisher_hook")
			p.keep_vars(&"fisher_leg_hook", self, [&"_leg_hook_n"])
		&"net":
			p.set_sub_skill("그물 던지기", LEG_NET_CD, _leg_net_cast, &"sub_net")


func _leg_fish(_swing_id: int, _tag: StringName) -> void:
	_leg_fish_n += 1
	if _leg_fish_n < LEG_FISH_EVERY:
		return
	var p := G.player
	if p == null or p.dead:
		return
	var e := p.world.nearest_enemy(p.position, FISH_FAR + 60.0)
	if e == null:
		return                          # it waits for somebody to fall on
	_leg_fish_n = 0
	var v := e.position - p.position
	var from := _hole(p)
	_fx_ripple(from, 1.0)
	_fx_fish_out(p, from)
	_jump(p, from, p.position + v.normalized() * clampf(v.length(), FISH_NEAR, FISH_FAR), 0.30, &"proc", LEG_FISH_MULT)


func _leg_hook(_swing_id: int, _tag: StringName) -> void:
	_leg_hook_n += 1
	if _leg_hook_n < LEG_HOOK_EVERY:
		return
	var p := G.player
	if p == null or p.dead:
		return
	var far: Enemy = null
	var best := 0.0
	for e: Enemy in p.world.enemies:
		var d := e.position.distance_to(p.position)
		if not e.dead and e.targetable and d <= LEG_HOOK_FAR and d > best:
			best = d
			far = e
	if far == null:
		return
	_leg_hook_n = 0
	Sfx.play(&"swing", 0.6, 1.4)
	var c := Catch.new()
	c.hook(_back_tip.bind(p), far, 0.09)
	c.on_land = _leg_hook_bites
	p.world.add_extra(c)


func _leg_hook_bites(c: Node2D) -> void:
	var p := G.player
	var e: Enemy = c.prey()
	if p == null or p.dead or e == null:
		return
	var toward := (p.position - e.position).normalized()
	_fx_bite(e, toward)
	var h := Hit.make(&"proc", LEG_HOOK_MULT, &"medium").with_tag(&"fisher_leg_hook").with_knock(0.0).with_dir(toward).with_accent(Pal.FISHER)
	h.melee = false
	p.world.hit_one(e, h)
	_pull(e, p.position, HOOK_PULL * 1.5, PULL_KEEP)


func _leg_net_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, NET_FAR) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"torso": 8, "spine": 6, "squash": -0.10, "legF": 34, "kneeF": 34, "legB": -26, "kneeB": 26, "armB": -30, "elbowB": 40}},
			{"t": 0.16, "p": {"torso": -4, "spine": -4, "twist": -10, "squash": -0.06, "rootX": -8, "head": 8, "legF": 44, "kneeF": 14, "legB": -14, "kneeB": 42, "armB": -84, "elbowB": 12}, "e": "out_quad"},
			{"t": 0.31, "p": {"torso": -11, "spine": -10, "twist": -13, "squash": -0.05, "rootX": -11, "head": 12, "legF": 47, "kneeF": 8, "legB": -10, "kneeB": 46, "armB": -102, "elbowB": 8}, "e": "in_out_sine"},
			{"t": LEG_NET_T, "p": {"torso": 23, "spine": 11, "twist": 14, "squash": 0.08, "rootX": 15, "head": -13, "legF": 46, "kneeF": 14, "legB": -50, "kneeB": 8, "armB": 100, "elbowB": 2, "strAB": 0.18}, "e": "in_cubic", "smear": 1},
			{"t": 0.56, "hold": true, "p": {"torso": 24}},
			{"t": 0.74, "p": {"torso": -8, "spine": -8, "twist": 2, "rootX": -4, "head": 7, "legF": 36, "kneeF": 14, "legB": -17, "kneeB": 30, "armB": 40, "elbowB": 110}, "e": "out_back"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"fisher_sub_net", "kind": &"sub", "dur": LEG_NET_DUR, "aspd": false, "clip": _leg_clip, "move": 0.3, "legs": false,
		"aim_range": NET_FAR, "aim_pose": 0.3, "cancel": 0.72,
		"events": [{"t": LEG_NET_T - 0.05, "fn": _snd_big}, {"t": LEG_NET_T, "fn": _leg_net_throw}],
		"strikes": [LEG_NET_T],
	}


func _leg_net_throw(p: Player) -> void:
	var r := NET_R * p.area()
	_throw_net(p, _thickest(p, NET_FAR, r, []), r, LEG_NET_MULT, LEG_NET_HOLD, &"sub", NET_FLY)


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_swing(_p: Player) -> void:
	Sfx.play(&"swing", 0.9, 1.15)


func _snd_big(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.9, 1.0)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## The back hand goes to the grip, just under the front one. Called before the body is drawn.
static func on_rod(j: Rig.Joints) -> void:
	var k := 1.0 - smoothstep(0.45, 1.15, absf(wrapf(j.w_b, -PI, PI)))
	if k <= 0.0:
		return
	var s := j.s
	var p := j.p
	var g := j.hand(true) - j.weapon_dir(true) * (Look.GRIP * s * lerpf(0.7, 1.0, Look.short(j.w_f)))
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


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	on_rod(j)
	if Look.behind(j.w_f):
		_draw_rod(ci, j)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	if not Look.behind(j.w_f):
		_draw_rod(ci, j)
	# the fists close round it
	SkinLook.fist(ci, j, true, 3.1 * s)
	if absf(wrapf(j.w_b, -PI, PI)) < 0.8:
		SkinLook.fist(ci, j, false, 3.1 * s)
	Look.hat(ci, j, _awake())
	var w := win_frac(ci)
	if w >= 0.0:
		_draw_tiny(ci, j, w)
	if _is_hero(ci, j) and not G.player.dead:
		_draw_line(ci, G.player, _tip_at, s)
		_draw_bundle(ci, G.player, j)
	else:
		# the line of a picture just hangs
		var y := maxf(minf(_tip_at.y + Look.REST * s, -2.0), _tip_at.y + 12.0 * s)
		Look.line(ci, _tip_at, Vector2(_tip_at.x, y), Vector2.ZERO, Look.FLOAT_UP * s, 0.0, 0.0, s)


## Leaves its tip in _tip_at: the line starts there.
func _draw_rod(ci: CanvasItem, j: Rig.Joints) -> void:
	var bend := _bend
	var fat := 1.0 + 0.3 * _grow
	if not _is_hero(ci, j) or G.player.dead:
		# a picture of him: only what the pose itself knows
		bend = clampf(-wrapf(j.w_f - j.qw_f, -PI, PI) / j.sdt * 0.02, -0.9, 0.9) if j.sdt > 0.0 else 0.0
		fat = 1.0
	_tip_at = Look.rod(ci, j.hand(true), j.w_f, bend, j.s * fat, _awake(), Look.short(j.w_f))


func _draw_line(ci: CanvasItem, p: Player, tip: Vector2, s: float) -> void:
	if _end == Vector2.INF:
		return
	var at := Vector2((_end.x - p.position.x) * float(p.facing), _end.y - p.position.y + p.z)
	var d := at.distance_to(tip)
	var full := fish_every() - 1
	var slack := clampf((_out - d) * 0.5, 0.0, 26.0)
	var off := clampf(d * 0.42, Look.FLOAT_UP, 46.0) * s
	var turn := -atan2(tip.x - at.x, at.y - tip.y) if d > 1.0 else 0.0
	Look.line(ci, tip, at, Vector2(0.0, slack), off, turn, float(_n) / float(full), s, 1.0 if _n < full else 1.22)


## The net in his hand hangs behind the way the hand goes.
func _tick_bundle(p: Player, dt: float) -> void:
	if p.act.get("id", &"") != &"fisher_net":
		_sway = 0.0
		_sway_at = Vector2.INF
		return
	var at := p.j.p[Rig.J_HA_B]
	if _sway_at != Vector2.INF and dt > 0.0:
		_sway = lerpf(_sway, clampf((at.x - _sway_at.x) / dt * 0.0024, -1.3, 1.3), 1.0 - exp(-15.0 * dt))
	_sway_at = at


## The net in his free hand until he lets go of it.
func _draw_bundle(ci: CanvasItem, p: Player, j: Rig.Joints) -> void:
	if p.act.get("id", &"") != &"fisher_net":
		return
	var f := p.act_frac()
	if f < NET_T:
		var g := smoothstep(0.0, 0.1, f)
		Look.bunch(ci, 0, j.p[Rig.J_HA_B], Vector2.DOWN.rotated(_sway), lerpf(0.3, 0.86, g) * j.s)


## The end of the small rod on another job's back.
func _back_tip(p: Player) -> Vector2:
	var j := p.j
	return p.to_world(j.p[Rig.J_SH] + Vector2(-20.0, -30.0) * j.s)


## On another main job: a small rod across the back.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
	var back := Vector2(-ax.y, ax.x)
	var at := j.p[Rig.J_SH].lerp(j.p[Rig.J_HIP], 0.8) + back * (4.0 * s)
	var d := (-ax * 0.86 + back * 0.5).normalized()
	var tip := Look.rod(ci, at, atan2(d.x, d.y), 0.35, 0.66 * s, false)
	Look.line(ci, tip, tip + Vector2(0.0, 20.0 * s), Vector2.ZERO, 11.0 * s, 0.0, 1.0, 0.7 * s)


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

## The floor is water where something goes into it or comes out of it: it spits.
func _fx_ripple(at: Vector2, k: float) -> void:
	Sfx.play(&"ui_tap", 0.7, 0.7)
	_plop(at, 31.0 * k)


func _plop(at: Vector2, r: float) -> void:
	G.fx.play(A_PLOP, at, Vector2.RIGHT, r, 0.28, {"col": Pal.FISHER, "under": true})


## The hook bites: there it stands, and jerks along the pull.
func _fx_bite(e: Enemy, toward: Vector2) -> void:
	G.fx.play(A_BITE, e.chest() - toward * 24.0, toward, 31.0, 0.2, {"col": Pal.FISHER, "flip": toward.x < 0.0})
	G.fx.kick(toward, 3.0)


## What the wet line throws off on its way round.
func _fx_sweep(p: Player, r: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -14.0), p.aim.angle() + 0.2 * float(p.facing), r, 150.0,
		{"col": Pal.FISHER, "thick": 46.0, "life": 0.18, "sweep": -float(p.facing), "squash": 0.86, "follow": p, "art": A_SWEEP})


func _fx_heave(p: Player, e: Enemy) -> void:
	Sfx.play(&"swing_heavy", 0.7, 1.3)
	G.fx.foot(&"start", p.position, -p.aim)
	_plop(e.position, 44.0)


## It comes down like a wet sack: water as wide as it hurts.
func _fx_drop(at: Vector2, r: float) -> void:
	Sfx.play(&"jump_land", 0.8, 0.9)
	G.fx.play(A_SPLAT, at, Vector2.RIGHT, r * 0.68, 0.26, {"col": Pal.FISHER, "under": true, "squash": 0.9})
	G.fx.kick(Vector2.DOWN, 5.0)


func _fx_fish_out(p: Player, at: Vector2) -> void:
	Sfx.play(&"enemy_leap", 0.9, 0.7)
	G.fx.play(A_SPOUT, at, Vector2(-float(p.facing), 0.0), 66.0, 0.38, {"col": Pal.FISHER, "under": true, "flip": p.facing > 0})
	G.fx.kick(-p.aim, 4.0)


func _fx_dive(at: Vector2, k: float) -> void:
	Sfx.play(&"ui_tap", 0.7, 0.7)
	_plop(at, 52.0 * lerpf(1.0, k, 0.8))


## The slap of the big fish: the water is squeezed out from under it, to both ends, as wide as it hurts.
func _fx_fish_down(f: Node2D) -> void:
	var at: Vector2 = f.position
	var fx := G.fx
	var left := G.rng_fx.randf() < 0.5      # (turned round and mirrored: the water still stands up)
	fx.play(A_SLAP, at + Vector2(0.0, 8.0), Vector2.LEFT if left else Vector2.RIGHT, f.r * 0.68, 0.36, {"col": Pal.FISHER, "under": true, "flip": left})
	fx.kick(Vector2.DOWN, 10.0)
	fx.shake(0.3)
	Sfx.play(&"hit_heavy", 1.0, 0.8)
	Sfx.play(&"jump_land", 1.0, 0.7)
	G.haptic(2)


func _fx_net_wind(p: Player) -> void:
	G.fx.foot(&"start", p.position, -p.aim)


func _fx_net_out(p: Player) -> void:
	Sfx.play(&"thrust", 0.8, 0.7)
	G.fx.kick(p.aim, 4.0)


## Down over them, and closing: the leads hit the floor and are drawn in.
func _fx_net_down(at: Vector2, r: float) -> void:
	Sfx.play(&"sheathe", 1.0, 0.6)
	Sfx.play(&"hit_medium", 0.8, 0.8)
	# (at its near rim, where the net touches the floor; turned round and mirrored it still stands up)
	var left := G.rng_fx.randf() < 0.5
	G.fx.play(A_SINK, at + Vector2(0.0, r * 0.52), Vector2.LEFT if left else Vector2.RIGHT, r * 0.78, 0.26, {"col": Pal.FISHER, "under": true, "flip": left})
	G.fx.shake(0.2)


func _fx_cine_begin() -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25


## The rod grows with what pulls at it: the hook at the end of it, and the floor bulges.
func _fx_cine_grow(p: Player, at: Vector2) -> void:
	Sfx.play(&"ui_tap", 0.7, 0.7)
	var tip := _tip(p)
	G.fx.play(A_BITE, tip, tip.direction_to(at), 48.0, 0.3, {"col": Pal.FISHER, "flip": at.x < tip.x})
	_plop(at, 104.0)
	G.fx.shake(0.4)


func _fx_cine_out(at: Vector2) -> void:
	Sfx.play(&"enemy_leap", 1.0, 0.5)
	Sfx.play(&"ui_tap", 0.7, 0.7)
	G.fx.play(A_SPOUT, at, Vector2(-float(G.player.facing), 0.0), 136.0, 0.5, {"col": Pal.FISHER, "under": true, "flip": G.player.facing > 0})
	G.fx.shake(0.5)


## The whole floor jumps: a breaker runs away from it to either side, one long and low, one short and high.
func _fx_cine_slap(f: Node2D) -> void:
	var at: Vector2 = f.position
	var way := float(G.player.facing)
	G.fx.base_zoom = 1.0
	Sfx.play(&"boss_slam", 0.9, 1.0)
	G.fx.play_line(A_WAVE, at + Vector2(90.0 * way, 0.0), at + Vector2(560.0 * way, 16.0), 190.0 * way, 0.4, {"col": Pal.FISHER, "under": true})
	G.fx.play_line(A_WAVE, at + Vector2(-80.0 * way, 4.0), at + Vector2(-440.0 * way, -10.0), -132.0 * way, 0.34, {"col": Pal.FISHER, "under": true})
	G.fx.play(A_SLAP, at + Vector2(0.0, 24.0), Vector2(way, 0.0), 150.0, 0.42, {"col": Pal.FISHER, "under": true, "flip": way < 0.0})
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)


## His win gesture: the very small fish. By the tail in his fingers it wriggles, in front of his eyes; thrown, it turns
## over once in the air and is back in the water.
func _draw_tiny(ci: CanvasItem, j: Rig.Joints, f: float) -> void:
	if f < 0.13 or f >= W_PLOP:
		return
	var s := j.s
	if f < W_TOSS:
		# it comes up out of nowhere behind his leg, wet, and hangs head down
		var grown := smoothstep(0.13, 0.2, f)
		var hand := j.hand(false)
		var wag := sin((f - W_UP) * 62.0) * (0.75 if f < 0.5 else 0.35) * smoothstep(W_UP, 0.34, f)
		# (it hangs by its tail: the head swings the furthest)
		var nose := -PI * 0.5 + 0.12 + 0.3 * wag
		Look.fish(ci, Look.A_MINNOW, 0, hand + Vector2(cos(nose), -sin(nose)) * (11.0 * s * grown), 1.0, nose, nose + 0.25 * wag, nose + 0.9 * wag, Vector2.ONE * s * grown, Pal.SHOE_RUBBER)
		return
	var u := (f - W_TOSS) / (W_PLOP - W_TOSS)
	var a := j.p[Rig.J_SH] + Vector2(34.0, -14.0) * s
	var b := Vector2(74.0 * s, -4.0 * s)
	var c := a.lerp(b, u) + Vector2(0.0, -30.0 * s * 4.0 * u * (1.0 - u) * 0.6)
	var nose := 1.2 - 3.0 * u
	var beat := 0.7 * sin(u * 9.0)
	Look.fish(ci, Look.A_MINNOW, 0, c, 1.0, nose + 0.5 - beat, nose, nose + beat * 0.6, Vector2.ONE * s, Pal.SHOE_RUBBER, 0.0)


func _win_plop(p: Player) -> void:
	Sfx.play(&"ui_tap", 0.4, 0.9)
	_plop(p.position + Vector2(74.0 * float(p.facing), 0.0), 25.0)
