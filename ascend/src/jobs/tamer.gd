extends Job
## 조련사 — a dog trainer: a ranger hat, a throwing disc, and his dog.
##
## Basic: the disc flies out and comes back to his hand (a forehand throw straight ahead, a backhand throw in a
## bow), going through everybody both ways; the third time he lets it spin on his finger, jumps and throws it
## down at one enemy, and it bounces on to two more. While it is away his hand is empty and the next throw
## waits for it. Trait 강아지: his dog runs at the one the disc has hit and bites by itself; a bitten one is
## slower. It cannot be hit and is in nobody's way. Skill 모두 달려: he whistles, and a whole pack runs straight
## through the court from behind him.
## Awakening 훈련 대장: a larger disc, a tail on the band of the hat, a second dog with a dark head for good,
## and the pack comes back again.
##
## The drawings are in tamer_look.gd, the flying disc in tamer_disc.gd, the dog in tamer_dog.gd, the pack in
## tamer_pack.gd. Whether he has the disc is asked of the disc in the air (_away()), never remembered: whatever
## happens to that node, his hand is full again when it is gone.
##
## HOW THE MOVES ARE KEYED. Keys.k() takes an arm as [upper arm, elbow, held item], the item's angle absolute
## (0 = down, 90 = forward, 180 = up). The front hand holds the disc. The back hand is always empty, so ITS item
## says how far the disc is turned to us: 90 = its face, 20 = nearly from the side.

const Look := preload("res://src/jobs/tamer_look.gd")
const Disc := preload("res://src/jobs/tamer_disc.gd")
const Dog := preload("res://src/jobs/tamer_dog.gd")
const Pack := preload("res://src/jobs/tamer_pack.gd")

# --- the dog (trait) ---
const BITE := 0.35
const BITE_EVERY := 0.8
const BITE_SLOW := 0.15
const BITE_SLOW_T := 1.2
const SEEK := 300.0               # it looks for somebody this near to HIM
const LEASH := 430.0              # ... and follows the one the disc hit this far from him

# --- basics ---
const DUR: Array[float] = [0.50, 0.52, 0.80]
const STRIKE: Array[float] = [0.38, 0.38, 0.50]
const MULT: Array[float] = [1.4, 1.4, 2.3]
const BACK := 0.5                 # on its way back
const BOUNCE := 0.7
const HOPS := 2
const LENGTH := 250.0
const ROUND_T := 2.08                # seconds a round of the basics takes: each throw waits for the disc to come back
const BEND := 58.0
const DISC_R := 38.0
const DISC_R_AWAKE := 46.0

# --- skill ---
const SK_MULT := 2.8
const SK2_MULT := 2.0             # awakened: each way
const SK_N := 6
const SK_WIDE := 220.0
const SK_STUN := 0.6
const SK_LEN := 760.0             # how far ahead he looks for the thickest group
const SK_DUR := 0.62
const T_WHISTLE := 0.20
const T_POINT := 0.36

const CINE_DUR := 1.7
const CINE_T_BAND := 0.40
const CINE_T_DOG := 0.50
const CINE_T_UP := 0.62

# --- job-only augments ---
const TR_SAME := 0.5
const TR_SAME_T := 2.0
const TR_HOLD_N := 4
const TR_HOLD := 0.5
const TR_FAR := 0.25
const TR_JOY := 0.2
const TR_JOY_ASPD := 0.12
const TR_JOY_T := 3.0
const TR_GUARD := 1.5
const TR_GUARD_CD := 4.0
const TR_MORE := 3
const TR_MORE_WIDE := 320.0
const TR_REFUND := 0.5
const TR_REFUND_MAX := 3.0
const TR_WEAK := 0.12
const TR_WEAK_T := 2.0

# --- handed down to another job ---
const LEG_BITE := 0.3
const LEG_BITE_EVERY := 1.2
const LEG_EVERY := 4
const LEG_DISC := 0.6
const LEG_DISC_BACK := 0.3
const LEG_SK_MULT := 2.8
const LEG_SK_N := 3
const LEG_SK_WIDE := 130.0
const LEG_SK_CD := 13.0

static var STANCE_T: PackedFloat32Array = Rig.pose(Keys.arms([10, 66, 100], [-42, 74, 52],
	{"torso": 2, "spine": 1, "head": 0, "legF": 17, "kneeF": 7, "legB": -16, "kneeB": 7}))

# --- how he moves ---------------------------------------------------------------------------------------------------
## A morning in the park: he SKIPS. Step and hop on one foot, the other knee swinging up, then the other way round
## (_skip_leg); the disc turns on the tip of his finger, the free arm swings far and loose, the head goes from side to
## side as if to a tune.
const STEP_K := 0.80               # his cycle is that much longer than a plain run's: two steps and two hops
const HOP_A := 0.16                # one foot, in shares of a cycle: it stands until here ...
const HOP_B := 0.34                # ... hops, and is down again here ...
const HOP_C := 0.54                # ... and stands until here; then it swings through, the knee up
const SKIP_X1 := 21.0              # px before the hip where the step lands
const SKIP_X2 := 17.0              # ... and the hop
static var RUN_T: Dictionary = Rig.run_style({"lean": 4.0, "arm_swing": 48.0, "elbow": 40.0, "bob": 3.2, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})
static var HIP_U := PackedFloat32Array([0.0, 0.12, 0.32, 0.50, 0.70, 0.82, 1.0])
static var HIP_H := PackedFloat32Array([38.6, 38.2, 40.6, 45.0, 39.4, 37.2, 38.6])
static var SW_U := PackedFloat32Array([0.0, 0.16, 0.34, 0.52, 0.70, 0.86, 1.0])
static var SW_X := PackedFloat32Array([0.0, -4.0, 12.0, 25.0, 30.0, 36.0, 34.6])    # px on from where it left the floor
static var SW_H := PackedFloat32Array([0.0, 11.0, 22.0, 28.0, 25.0, 9.0, 0.0])

## Off: a dip, and the free arm calls the dog along.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 15, "spine": 9, "head": -9, "armF": -16, "elbowF": -14, "weaponF": 30, "armB": -34, "elbowB": 34, "rootY": 6, "squash": -0.11}},
	{"t": 0.40, "p": {"torso": 5, "spine": -7, "head": -7, "armF": 6, "elbowF": 2, "weaponF": -8, "armB": 54, "elbowB": 40, "weaponB": -94, "rootY": -5, "squash": 0.08}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.05}})
## Stop: his heels go in and he sits back against it; then the knee comes up, the hand comes down on it from far behind -
## slap! - and he stays bent over it for a moment, looking where that dog is.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -19, "spine": -9, "head": 15, "armF": 22, "elbowF": -20, "armB": -26, "elbowB": -30, "legF": 25, "kneeF": -5, "legB": 14, "kneeB": 22, "rootX": -11, "rootY": 5, "squash": -0.05}},
	{"t": 0.24, "p": {"torso": -12, "spine": -5, "head": 8, "armF": 14, "elbowF": -8, "armB": -62, "elbowB": -22, "legF": 24, "kneeF": 2, "legB": 6, "kneeB": 14, "rootX": -7, "rootY": 3, "squash": 0.03}, "e": "out_quad"},
	{"t": 0.40, "p": {"torso": 27, "spine": 15, "head": -20, "armF": -10, "elbowF": 8, "armB": 62, "elbowB": -76, "legF": 40, "kneeF": 42, "legB": -5, "kneeB": 34, "rootX": -3, "rootY": 5, "squash": -0.14}, "e": "in_quad"},
	{"t": 0.50, "p": {"torso": 21, "spine": 11, "head": -22, "armF": -6, "elbowF": 6, "armB": 80, "elbowB": -58, "legF": 34, "kneeF": 32, "legB": -4, "kneeB": 28, "rootX": -3, "rootY": 2, "squash": -0.02}, "e": "out_quad"},
	{"t": 0.60, "p": {"torso": 25, "spine": 14, "head": -22, "armF": -8, "elbowF": 7, "armB": 61, "elbowB": -75, "legF": 38, "kneeF": 40, "legB": -5, "kneeB": 33, "rootX": -3, "rootY": 4, "squash": -0.09}, "e": "in_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})
## Round on his heel, the free arm flying out like a rope.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -12, "spine": -7, "head": 9, "armF": 26, "elbowF": -34, "weaponF": 8, "armB": -58, "elbowB": -34, "weaponB": 92, "twist": -7, "rootY": 5, "squash": -0.08}},
	{"t": 0.40, "p": {"torso": 7, "spine": 6, "head": -7, "armF": 6, "elbowF": 0, "weaponF": -6, "armB": 44, "elbowB": -20, "weaponB": -24, "twist": 6, "rootY": -3, "squash": 0.06}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.04}})

## Struck from the front: he sits down on nothing, one leg up, the disc over his head like a waiter's tray; he hops back
## on the other one until it is all under him again.
static var M_HURT_B: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [92, 70, 168], [-96, 24, 40], {"torso": -30, "spine": -10, "head": -20, "legF": 74, "kneeF": 38, "legB": 6, "kneeB": 30, "rootX": -8, "squash": -0.06, "headSq": 0.1, "twist": -5, "strAB": 0.08}),
	Keys.k(0.24, [108, 60, 172], [-118, 18, 40], {"torso": -36, "spine": -12, "head": -26, "legF": 88, "kneeF": 30, "legB": 10, "kneeB": 38, "rootX": -10, "squash": -0.09, "headSq": 0.05, "twist": -6}, "out_quad"),
	Keys.k(0.54, [64, 74, 128], [48, 30, 46], {"torso": 24, "spine": 16, "head": 10, "legF": 44, "kneeF": 66, "legB": -20, "kneeB": 34, "rootX": -3, "squash": -0.12, "headSq": -0.08, "twist": 3}, "in_quad"),
	Keys.k(0.76, [26, 70, 110], [-10, 50, 50], {"torso": -3, "spine": 0, "head": -3, "legF": 26, "kneeF": 22, "legB": -18, "kneeB": 14, "rootX": 0, "squash": 0.04, "twist": 0}, "out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.04}})
## Struck from behind: he flies after the disc he holds, flat, one leg out behind him, runs two steps to catch up with his
## own head, and hugs it.
static var M_HURT_F: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [104, 10, 104], [-88, 30, 60], {"torso": 30, "spine": -14, "head": -34, "legF": 22, "kneeF": 30, "legB": -66, "kneeB": 26, "rootX": 6, "squash": 0.06, "headSq": 0.1, "twist": 6, "strAF": 0.1}),
	Keys.k(0.24, [112, 4, 100], [-112, 22, 66], {"torso": 42, "spine": -12, "head": -44, "legF": 28, "kneeF": 30, "legB": -76, "kneeB": 18, "rootX": 9, "squash": 0.03, "twist": 7, "strAF": 0.06}, "out_quad"),
	Keys.k(0.54, [52, 92, 118], [40, 78, 40], {"torso": 32, "spine": 26, "head": -4, "legF": 56, "kneeF": 62, "legB": -26, "kneeB": 20, "rootX": 6, "squash": -0.13, "headSq": -0.07, "twist": -2}, "in_quad"),
	Keys.k(0.78, [30, 78, 108], [2, 70, 48], {"torso": 10, "spine": 8, "head": 0, "legF": 26, "kneeF": 20, "legB": -20, "kneeB": 10, "rootX": 2, "squash": 0.02}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.05}})

## The opening: the disc is already up there and he is looking after it. It comes down onto his finger, his knees take
## it, it spins; then he has it by the rim and shows the dog who: that one! (An item of 0 in the free hand = the disc
## stands on his finger, see _on_finger.)
const OP_LAND := 0.30
const OP_GRAB := 0.62
static var C_HELLO: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [132, 14, 150], [-54, 20, 0], {"torso": -11, "spine": -13, "head": -20, "squash": 0.07, "legF": 14, "kneeF": 2, "legB": -15, "kneeB": 3, "rootX": -2}),
	Keys.k(0.20, [126, 26, 160], [-62, 18, 0], {"torso": -12, "spine": -14, "head": -22, "squash": 0.09, "legF": 14, "kneeF": 0, "legB": -15, "kneeB": 1, "rootX": -2, "strAF": 0.08}, "in_out_sine"),
	Keys.k(OP_LAND, [92, 62, 178], [-40, 30, 0], {"torso": 0, "spine": -2, "head": -12, "squash": 0.0, "legF": 22, "kneeF": 12, "legB": -18, "kneeB": 13}, "in_quad"),
	Keys.k(0.37, [62, 56, 178], [-22, 44, 0], {"torso": 9, "spine": 8, "head": -7, "squash": -0.14, "legF": 36, "kneeF": 46, "legB": -25, "kneeB": 23}, "out_quad"),
	Keys.k(0.48, [70, 40, 178], [-46, 84, 0], {"torso": -5, "spine": -5, "head": -4, "squash": 0.05, "legF": 17, "kneeF": 3, "legB": -16, "kneeB": 6, "rootX": -1}, "out_quad"),
	Keys.k(0.56, [58, 58, 176], [-44, 86, 4], {"torso": -9, "spine": -8, "head": -2, "twist": -4, "squash": -0.05, "legF": 26, "kneeF": 8, "legB": -16, "kneeB": 24, "rootX": -6}, "in_out_sine"),
	Keys.k(OP_GRAB, [60, 60, 120], [-40, 60, 40], {"torso": 4, "spine": 0, "head": -4, "twist": 0, "squash": -0.06, "legF": 40, "kneeF": 26, "legB": -22, "kneeB": 20, "rootX": 1}, "in_quad"),
	Keys.k(0.68, [90, 2, 92], [-72, 30, 34], {"torso": 21, "spine": 9, "head": -17, "twist": 7, "hips": -3, "squash": 0.02, "legF": 48, "kneeF": 38, "legB": -38, "kneeB": 0, "rootX": 9, "strAF": 0.2}, "in_quad"),
	Keys.k(0.82, [94, 4, 98], [-78, 32, 34], {"torso": 22, "spine": 9, "head": -18, "twist": 7, "hips": -3, "squash": -0.01, "legF": 48, "kneeF": 38, "legB": -38, "kneeB": 0, "rootX": 9, "strAF": 0.1}, "linear"),
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})

## The win gesture: up it goes, over his head, and he catches it behind his back without looking, the other arm thrown up,
## one leg out: ta-dah. (The dog sits down by itself, and wags.)
const W_TOSS := 0.15
const W_CATCH := 0.37
const W_OUT := 0.74
static var C_WIN: Array = Rig.clip(STANCE_T, [
	{"t": 0.0, "p": {}},
	Keys.k(0.09, [22, 50, 74], [-24, 56, 40], {"torso": 12, "spine": 10, "head": 2, "squash": -0.12, "legF": 32, "kneeF": 36, "legB": -24, "kneeB": 18, "rootX": 1}, "out_quad"),
	Keys.k(W_TOSS, [128, 12, 140], [-44, 40, 30], {"torso": -8, "spine": -8, "head": -12, "squash": 0.10, "legF": 16, "kneeF": 2, "legB": -16, "kneeB": 3, "rootX": -1, "strAF": 0.12}, "in_quad"),
	Keys.k(0.25, [30, 20, -10], [62, 34, 26], {"torso": -4, "spine": -8, "head": -14, "twist": -3, "squash": 0.05, "legF": 20, "kneeF": 6, "legB": -18, "kneeB": 8, "rootX": -1}, "in_out_quad"),
	Keys.k(W_CATCH, [-104, 16, -78], [128, 14, 60], {"torso": 11, "spine": -14, "head": -12, "twist": -7, "hips": 3, "squash": -0.08, "legF": 35, "kneeF": 2, "legB": -13, "kneeB": 35, "rootX": -7, "strAB": 0.16}, "in_quad"),
	Keys.k(0.46, [-98, 22, -72], [134, 10, 60], {"torso": 5, "spine": -16, "head": -8, "twist": -8, "hips": 3, "squash": 0.04, "legF": 36, "kneeF": 1, "legB": -12, "kneeB": 36, "rootX": -7, "strAB": 0.08}, "out_back"),
	Keys.k(W_OUT, [-100, 20, -74], [130, 13, 60], {"torso": 6, "spine": -15, "head": -9, "twist": -8, "hips": 3, "squash": 0.01, "legF": 36, "kneeF": 1, "legB": -12, "kneeB": 36, "rootX": -7, "strAB": 0.05}, "in_out_sine"),
	Keys.k(0.88, [-6, 58, 30], [30, 60, 46], {"torso": 5, "spine": 2, "head": -2, "twist": -2, "squash": -0.04, "legF": 24, "kneeF": 12, "legB": -16, "kneeB": 12, "rootX": -2}, "in_out_quad"),
	{"t": 1.0, "p": {}, "e": "out_quad"},
], {"lag": {"head": 0.03}})
# where the disc leaves his hand and comes back into it, from the clips themselves (scale 1, he looks along +x)
static var AT_LAND: Vector2 = _hand_in(C_HELLO, OP_LAND) + Vector2(0.0, -3.4)
static var AT_TOSS: Vector2 = _hand_in(C_WIN, W_TOSS)
static var AT_CATCH: Vector2 = _hand_in(C_WIN, W_CATCH)


static func _hand_in(clip: Array, t: float) -> Vector2:
	var ps := Rig.new_pose()
	var j := Rig.Joints.new()
	Rig.sample(clip, t, ps)
	Rig.solve(ps, j, 1.0)
	return j.hand(true)

## 1. Forehand: the arm goes far back behind him, the weight with it; it comes through low and flicks out level.
static var C_FORE: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [-18, 48, 24], [36, 40, 44], {"torso": -3, "spine": -4, "twist": -4, "squash": -0.06, "rootX": -2, "head": 3, "legF": 26, "kneeF": 6, "legB": -17, "kneeB": 20}),
	Keys.k(0.16, [-74, 24, -54], [66, 26, 30], {"torso": -14, "spine": -10, "twist": -7, "hips": 3, "squash": -0.10, "rootX": -8, "head": 12, "legF": 38, "kneeF": 4, "legB": -13, "kneeB": 36}, "out_quad"),
	Keys.k(0.30, [-86, 22, -70], [74, 22, 26], {"torso": -18, "spine": -12, "twist": -8, "hips": 4, "squash": -0.12, "rootX": -10, "head": 15, "legF": 40, "kneeF": 4, "legB": -12, "kneeB": 40}),
	Keys.k(0.34, [-34, 40, -10], [30, 36, 26], {"torso": 6, "spine": 0, "twist": 0, "squash": -0.06, "rootX": 4, "head": 2, "legF": 60, "kneeF": 56, "legB": -26, "kneeB": 10}, "in_quad"),
	Keys.k(0.38, [82, -4, 88], [-58, 26, 22], {"torso": 28, "spine": 15, "twist": 8, "hips": -5, "squash": -0.04, "rootX": 12, "head": -24, "legF": 58, "kneeF": 44, "legB": -44, "kneeB": 0, "strAF": 0.24}, "in_cubic"),
	Keys.k(0.46, [98, 2, 108], [-66, 26, 22], {"torso": 31, "spine": 16, "twist": 9, "hips": -5, "squash": -0.05, "rootX": 12, "head": -26, "legF": 58, "kneeF": 44, "legB": -44, "kneeB": 0, "strAF": 0.12}, "linear"),
	Keys.k(0.62, [98, 26, 120], [-34, 40, 30], {"torso": 16, "spine": 7, "twist": 4, "hips": -2, "squash": 0.0, "rootX": 8, "head": -11, "legF": 48, "kneeF": 40, "legB": -34, "kneeB": 0}, "out_back"),
	Keys.k(0.82, [72, 44, 100], [-22, 34, 44], {"torso": 7, "spine": 3, "twist": 1, "squash": -0.01, "rootX": 4, "head": 0, "legF": 34, "kneeF": 26, "legB": -26, "kneeB": 2}, "in_out_quad"),
	Keys.k(1.0, [44, 54, 98], [-38, 66, 52], {"torso": 3, "rootX": 1, "legF": 22, "kneeF": 9, "legB": -19, "kneeB": 6}, "settle"),
], {"lag": {"head": 0.03}})

## 2. Backhand: he folds over the disc, held behind his far hip — then he opens up, both arms wide, chest out.
static var C_BACK: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [34, -30, 0], [-6, 30, 46], {"torso": 12, "spine": 9, "twist": 3, "squash": -0.05, "rootX": -1, "head": -4, "legF": 24, "kneeF": 12, "legB": -20, "kneeB": 12}),
	Keys.k(0.16, [50, -112, -66], [-26, 40, 38], {"torso": 24, "spine": 20, "twist": 6, "hips": 3, "squash": -0.12, "rootX": -7, "head": -8, "legF": 38, "kneeF": 30, "legB": -20, "kneeB": 34}, "out_quad"),
	Keys.k(0.30, [54, -126, -78], [-30, 44, 36], {"torso": 28, "spine": 24, "twist": 7, "hips": 4, "squash": -0.15, "rootX": -9, "head": -8, "legF": 41, "kneeF": 36, "legB": -20, "kneeB": 40}),
	Keys.k(0.34, [66, -60, 10], [-30, 30, 30], {"torso": 12, "spine": 6, "twist": 6, "squash": -0.05, "rootX": 2, "head": -4, "legF": 48, "kneeF": 40, "legB": -30, "kneeB": 14}, "in_quad"),
	Keys.k(0.38, [92, 6, 98], [-98, -8, 24], {"torso": -10, "spine": -14, "twist": 7, "hips": -4, "squash": 0.07, "rootX": 9, "head": 6, "legF": 44, "kneeF": 18, "legB": -40, "kneeB": 0, "strAF": 0.26, "strAB": 0.08}, "in_cubic"),
	Keys.k(0.46, [106, 8, 116], [-108, -10, 24], {"torso": -14, "spine": -16, "twist": 8, "hips": -4, "squash": 0.08, "rootX": 9, "head": 9, "legF": 44, "kneeF": 18, "legB": -40, "kneeB": 0, "strAF": 0.12, "strAB": 0.06}, "linear"),
	Keys.k(0.64, [116, 20, 132], [-74, 14, 30], {"torso": -6, "spine": -7, "twist": 4, "hips": -2, "squash": 0.02, "rootX": 6, "head": 4, "legF": 36, "kneeF": 20, "legB": -32, "kneeB": 2}, "out_back"),
	Keys.k(0.82, [76, 42, 102], [-36, 28, 44], {"torso": 1, "spine": -1, "twist": 1, "squash": -0.01, "rootX": 3, "head": 0, "legF": 27, "kneeF": 14, "legB": -24, "kneeB": 4}, "in_out_quad"),
	Keys.k(1.0, [44, 54, 98], [-38, 66, 52], {"torso": 3, "rootX": 1, "legF": 20, "kneeF": 9, "legB": -18, "kneeB": 6}, "settle"),
], {"lag": {"head": 0.03}})

## 3. Up on his finger it spins, he looks up at it; down, up into the air with it, and it is thrown at the floor.
const F_UP := 0.12                # it is on the finger from here ...
const F_GRAB := 0.34              # ... to here
static var C_DOWN: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [48, 62, 128], [-36, 66, 48], {"torso": 2, "squash": -0.04, "head": -4, "legF": 20, "kneeF": 12, "legB": -18, "kneeB": 12}),
	Keys.k(0.10, [94, 20, 172], [-46, 84, 30], {"torso": -5, "spine": -5, "squash": 0.07, "rootY": -2, "head": -8, "legF": 12, "kneeF": 2, "legB": -13, "kneeB": 2, "strAF": 0.2}, "out_quad"),
	Keys.k(0.24, [97, 18, 176], [-48, 86, 28], {"torso": -7, "spine": -7, "squash": 0.08, "rootY": -2, "head": -10, "legF": 12, "kneeF": 2, "legB": -13, "kneeB": 2, "strAF": 0.2}, "in_out_sine"),
	Keys.k(0.34, [104, 34, 190], [-60, 40, 30], {"torso": 16, "spine": 10, "squash": -0.15, "rootX": -2, "head": -10, "legF": 50, "kneeF": 66, "legB": -34, "kneeB": 20}, "in_out_quad"),
	Keys.k(0.44, [226, 40, 274], [96, 24, 30], {"torso": -22, "spine": -18, "twist": -4, "squash": 0.10, "rootX": 3, "rootY": -46, "air": 1, "head": 8, "legF": 28, "kneeF": 62, "legB": -26, "kneeB": 84}, "out_quad"),
	Keys.k(0.47, [214, 38, 260], [80, 30, 30], {"torso": -14, "spine": -10, "twist": -2, "squash": 0.06, "rootX": 6, "rootY": -46, "air": 1, "head": 4, "legF": 34, "kneeF": 60, "legB": -34, "kneeB": 74}),
	Keys.k(0.50, [58, 4, 64], [-62, 24, 20], {"torso": 48, "spine": 28, "twist": 8, "squash": -0.04, "rootX": 11, "rootY": -36, "air": 1, "head": -32, "legF": 52, "kneeF": 70, "legB": -52, "kneeB": 30, "strAF": 0.26}, "in_cubic"),
	Keys.k(0.56, [34, 6, 44], [-76, 24, 20], {"torso": 52, "spine": 30, "twist": 8, "squash": -0.05, "rootX": 13, "rootY": -26, "air": 1, "head": -34, "legF": 50, "kneeF": 60, "legB": -48, "kneeB": 24, "strAF": 0.12}, "linear"),
	Keys.k(0.66, [18, 24, 50], [-52, 30, 30], {"torso": 38, "spine": 20, "twist": 4, "squash": -0.16, "rootX": 13, "head": -24, "legF": 58, "kneeF": 72, "legB": -40, "kneeB": 6}, "in_quad"),
	Keys.k(0.74, [26, 34, 66], [-44, 32, 36], {"torso": 32, "spine": 16, "twist": 3, "squash": -0.13, "rootX": 12, "head": -20, "legF": 54, "kneeF": 64, "legB": -38, "kneeB": 4}, "out_quad"),
	Keys.k(0.88, [40, 50, 92], [-26, 32, 46], {"torso": 12, "spine": 6, "twist": 1, "squash": 0.02, "rootX": 6, "head": -5, "legF": 32, "kneeF": 24, "legB": -26, "kneeB": 2}, "in_out_quad"),
	Keys.k(1.0, [44, 54, 98], [-38, 66, 52], {"torso": 3, "rootX": 2, "legF": 21, "kneeF": 9, "legB": -19, "kneeB": 6}, "settle"),
], {"lag": {"head": 0.03}})

## 모두 달려: a breath with two fingers at his mouth, the whistle, and the arm thrown out: go!
static var C_CALL: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [-6, 50, 60], [56, 100, 50], {"torso": -2, "spine": -3, "squash": -0.03, "head": 2, "legF": 20, "kneeF": 10, "legB": -18, "kneeB": 12}),
	Keys.k(0.20, [-26, 44, 30], [90, 124, 46], {"torso": -10, "spine": -11, "squash": 0.05, "rootX": -4, "head": -2, "legF": 25, "kneeF": 3, "legB": -15, "kneeB": 20}, "out_quad"),
	Keys.k(T_WHISTLE / SK_DUR, [-30, 44, 26], [73, 119, 46], {"torso": 14, "spine": 13, "squash": -0.09, "rootX": 1, "head": 6, "legF": 34, "kneeF": 30, "legB": -26, "kneeB": 8}, "in_quad"),
	Keys.k(0.46, [-30, 44, 26], [73, 119, 46], {"torso": 12, "spine": 12, "squash": -0.07, "rootX": 1, "head": 5, "legF": 33, "kneeF": 28, "legB": -26, "kneeB": 8}),
	Keys.k(0.52, [-46, 40, 0], [40, 96, 46], {"torso": -4, "spine": -4, "twist": -2, "squash": -0.06, "rootX": -3, "head": 3, "legF": 36, "kneeF": 12, "legB": -18, "kneeB": 28}, "in_out_sine"),
	Keys.k(T_POINT / SK_DUR, [-64, 26, -30], [92, 2, 40], {"torso": 24, "spine": 10, "twist": -9, "hips": -4, "squash": 0.0, "rootX": 11, "head": -20, "legF": 54, "kneeF": 40, "legB": -42, "kneeB": 0, "strAB": 0.26}, "in_cubic", 1),
	Keys.k(0.66, [-68, 26, -34], [96, 0, 40], {"torso": 26, "spine": 11, "twist": -9, "hips": -4, "squash": -0.02, "rootX": 11, "head": -22, "legF": 54, "kneeF": 40, "legB": -42, "kneeB": 0, "strAB": 0.14}, "linear", 1),
	Keys.k(0.82, [-20, 50, 56], [70, 16, 46], {"torso": 12, "spine": 4, "twist": -4, "rootX": 7, "head": -8, "legF": 42, "kneeF": 32, "legB": -32, "kneeB": 0, "strAB": 0.04}, "out_quad"),
	Keys.k(1.0, [10, 66, 100], [-42, 74, 52], {"torso": 3, "rootX": 1, "legF": 21, "kneeF": 9, "legB": -19, "kneeB": 6}, "settle"),
], {"lag": {"head": 0.03}})

## The awakening: down on one knee, the hand on the brim; the band's tail springs out of the hat; up on his toes
## with the disc high over his head, and the second dog comes running.
static var C_CINE: Array = Rig.clip(STANCE_T, [
	Keys.k(0.0, [10, 66, 100], [-42, 74, 52], {"head": 2}),
	Keys.k(0.16, [-8, 50, 40], [97, 44, 46], {"torso": 13, "spine": 8, "squash": -0.08, "head": 0, "legF": 48, "kneeF": 56, "legB": -34, "kneeB": 26}, "out_quad"),
	Keys.k(0.36, [-12, 48, 34], [95, 44, 46], {"torso": 17, "spine": 10, "squash": -0.14, "head": 4, "legF": 56, "kneeF": 72, "legB": -36, "kneeB": 44}, "in_out_sine"),
	Keys.k(CINE_T_BAND, [-4, 54, 44], [116, 30, 46], {"torso": 4, "spine": 2, "squash": 0.03, "head": -8, "legF": 36, "kneeF": 32, "legB": -28, "kneeB": 10}, "out_back"),
	Keys.k(0.54, [-34, 40, 20], [30, 50, 46], {"torso": 24, "spine": 14, "squash": -0.15, "rootX": -2, "head": -2, "legF": 50, "kneeF": 64, "legB": -36, "kneeB": 20}, "in_out_quad"),
	Keys.k(CINE_T_UP, [160, 4, 170], [-52, 60, 80], {"torso": -5, "spine": -7, "twist": 3, "squash": 0.14, "rootY": -5, "head": -8, "legF": 17, "kneeF": 0, "legB": -19, "kneeB": 0, "strAF": 0.4}, "in_cubic"),
	Keys.k(0.70, [159, 5, 170], [-56, 64, 80], {"torso": -6, "spine": -7, "twist": 3, "squash": 0.11, "rootY": -4, "head": -9, "legF": 17, "kneeF": 0, "legB": -19, "kneeB": 0, "strAF": 0.3}),
	Keys.k(0.86, [156, 8, 170], [-50, 70, 80], {"torso": -4, "spine": -5, "twist": 2, "squash": 0.02, "head": -8, "legF": 20, "kneeF": 6, "legB": -19, "kneeB": 5, "strAF": 0.22}, "out_back"),
	Keys.k(1.0, [10, 66, 100], [-42, 74, 52], {}, "in_out_quad"),
])

## The colour of his hits (Player.job_accent).
var accent: Color = Pal.TAMER

var _acts: Array[Dictionary] = []
var _act_call: Dictionary = {}
var _look_awake: bool = false

# the disc
var _disc: Disc = null
var _fing: float = 0.0            # 1 = it spins on his finger (third basic)
var _catch: float = 0.0           # 1 → 0 after it came back into his hand
var _reach_k: float = 0.0         # 0..1: the hand goes out to meet it
var _pop: float = 0.0             # 1 → 0: drawn a size larger
var _mark: Enemy = null           # the one the last throw hit first
var _mark_sid: int = -1           # ... and which throw that was

# the dogs
var _dogs: Array[Dog] = []
var _two: bool = false            # awakened: the second one is there for good
var _bites: Array[int] = [0, 0]   # (전용) per dog, for the one that holds on
var _guard_at: float = 0.0
var _joy_t: float = 0.0
var _weak: Array[Enemy] = []      # (전용) the bitten ones whose blows are weaker ...
var _weak_t: PackedFloat64Array = []   # ... and until when

# the pack
var _way: Vector2 = Vector2.UP    # where this whistle sends it
var _paid: float = 0.0            # (전용) seconds this cast has given back
var _steps: int = 0               # its paws, counted: which print is next (looks only)

# the tail of the band: 0 = hanging .. 1 = blown back, on a loose spring behind the speed of his head
var _wind: float = 0.0
var _wind_v: float = 0.0
var _head_x: float = 0.0

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _legacy_mode: bool = false
var _leg_n: int = 0


func _init() -> void:
	id = &"tamer"
	name = "조련사"
	title = "강아지의 단짝"
	tags = "중거리 / 원반 / 강아지"
	tagline = "원반을 던지면 강아지가 따라가서 문다."
	glyph = "조"
	base_stats = {"max_hp": 146.0, "atk": 9.5, "aspd": 1.0, "move": 256.0, "def": 0.22, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "모두 달려"
	skill_icon = &"tamer_pack"
	skill_cd = 10.0
	combo_len = 3
	aim_range = 280.0
	engage_range = 235.0
	stance = STANCE_T
	run_style = RUN_T
	moves = {&"start": [M_START, 0.24], &"stop": [M_STOP, 0.66], &"turn": [M_TURN, 0.28], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.70, "accel": 1.1, "stop": 1.0}          # in no hurry, but never standing still
	awake_gain = {"max_hp": 50.0, "atk": 0.33, "aspd": 0.12}
	awaken_name = "훈련 대장"
	awaken_title = "조련사 각성"
	awaken_tagline = "강아지가 둘이 되고, 강아지 떼가 갔다가 돌아온다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"tamer_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_FORE, "move": 0.85, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.55, "aim_back": 0.0, "strike_t": STRIKE[0],
			"events": [{"t": STRIKE[0] - 0.06, "fn": _snd_throw}, {"t": STRIKE[0], "fn": _throw_fore}],
		},
		{
			"id": &"tamer_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_BACK, "move": 0.85, "cancel": 0.66, "blend": 0.034,
			"aim_pose": 0.55, "aim_back": 0.0, "strike_t": STRIKE[1],
			"events": [{"t": STRIKE[1] - 0.06, "fn": _snd_throw}, {"t": STRIKE[1], "fn": _throw_back}],
		},
		{
			"id": &"tamer_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_DOWN, "move": 0.6, "legs": false, "cancel": 0.74, "blend": 0.034,
			"aim_pose": 0.2, "aim_back": 0.0, "strike_t": STRIKE[2], "on_update": _down_update, "on_end": _down_end,
			"events": [{"t": F_UP - 0.02, "fn": _snd_spin}, {"t": 0.40, "fn": _snd_jump}, {"t": STRIKE[2], "fn": _throw_down}],
		},
	]
	_act_call = _call_action(&"tamer_pack")


func _call_action(act_id: StringName) -> Dictionary:
	return {
		"id": act_id, "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": C_CALL, "move": 0.0, "legs": false,
		"aim": "keep", "aim_pose": 0.0, "blend": 0.034, "cancel": 0.74, "armor": [0.0, 0.7],
		"on_start": _call_start,
		"events": [{"t": T_WHISTLE / SK_DUR, "fn": _call_whistle}, {"t": T_POINT / SK_DUR, "fn": _call_go}],
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_disc = null
	_mark = null
	_dogs.clear()
	_weak.clear()
	_weak_t.clear()
	_guard_at = 0.0
	_joy_t = 0.0
	p.on(&"hurt", _on_hurt, &"job")
	p.on(&"kill", _on_kill, &"job")
	p.on(&"stage_start", _on_stage, &"job")
	p.keep_vars(&"tamer", self, [&"_joy_t", &"_bites", &"_paid"], [&"_guard_at"])
	p.keep(&"tamer_joy", func() -> bool: return _joy_t > 0.0, func(on: bool) -> void:
		if on:
			_joy(p))
	_keep_dogs(p, &"tamer_dogs")
	p.keep(&"tamer_weak", func() -> Array:
		var out: Array = []
		for i in _weak.size():
			if is_instance_valid(_weak[i]) and not _weak[i].dead:
				out.append([FightSave.foe_num(_weak[i].get_instance_id()), _weak_t[i] - FightSave.now])
		return out, func(list: Array) -> void:
		for a: Array in list:
			var e := FightSave.foe(int(a[0]))
			if e != null:
				_weaken(e)
				_weak_t[-1] = G.t + float(a[1]))


func basic(_p: Player, step: int) -> Dictionary:
	if _away():
		return {}                              # his hand is empty: the next one waits for the disc
	return _acts[clampi(step, 0, 2)]


func round_time() -> float:
	return ROUND_T


func skill(_p: Player) -> Dictionary:
	return _act_call


func update(p: Player, dt: float) -> void:
	_tick_dogs(p)
	_tick_weak()
	_catch = maxf(0.0, _catch - dt / 0.2)
	_pop = maxf(0.0, _pop - dt / 0.2)
	if _fing > 0.0 and not p.acting():
		_fing = 0.0
	if _joy_t > 0.0:
		_joy_t -= dt
		if _joy_t <= 0.0:
			p.stats.remove(&"tamer_joy")
	var near := 0.0
	if _away():
		# waiting for it is not a pause in the combo
		p.combo_reset_at = maxf(p.combo_reset_at, G.t + 0.2)
		if _disc.back():
			near = 1.0 - clampf((_disc.left - 30.0) / 130.0, 0.0, 1.0)
	_reach_k = near if near > _reach_k else maxf(0.0, _reach_k - dt / 0.12)
	if _awake() and dt > 0.0:
		var x := p.position.x + p.j.p[Rig.J_HEAD].x * p.facing
		var ahead := clampf(maxf((x - _head_x) * float(p.facing), absf(p.vel.y) * 0.7 * dt) / dt / 250.0, -0.3, 1.15)
		_head_x = x
		_wind_v += ((ahead - _wind) * 120.0 - _wind_v * 13.0) * dt
		_wind = clampf(_wind + _wind_v * dt, -0.2, 1.2)


func win_ready() -> bool:
	return not _away()                       # first it has to come back


func open_clip() -> Dictionary:
	return open_move(&"tamer_open", C_HELLO, 0.95, {"events": [{"t": OP_LAND, "fn": _open_land}, {"t": 0.66, "fn": _open_point}]})


func _open_land(_p: Player) -> void:
	Sfx.play(&"ui_flip", 0.5, 1.5)


func _open_point(p: Player) -> void:
	Sfx.play(&"swing", 0.4, 1.3)
	_fx_scratch(p.position + Vector2(-16.0 * float(p.facing), 2.0), float(p.facing), 26.0)


func win_clip() -> Dictionary:
	return win(&"tamer_win", C_WIN, 0.76, [W_CATCH, W_OUT], {"events": [{"t": W_TOSS, "fn": _win_toss}, {"t": W_CATCH, "fn": _win_catch}]})


func _win_toss(_p: Player) -> void:
	Sfx.play(&"swing", 0.35, 1.6)


func _win_catch(p: Player) -> void:
	Sfx.play(&"shield_up", 0.4, 1.7)
	_fx_scratch(p.position + Vector2(20.0 * float(p.facing), 2.0), -float(p.facing), 24.0)


# what he does while he waits, over and over (seconds): the disc goes round on his finger, and the dog gets its due
const IDLE_T := 6.4
static var ID_SPIN_U := PackedFloat32Array([0.9, 1.15, 1.45, 2.6, 2.95])
static var ID_SPIN := PackedFloat32Array([0.0, -0.22, 1.0, 1.0, 0.0])
static var ID_PAT_U := PackedFloat32Array([3.9, 4.35, 5.5, 5.95])
static var ID_PAT := PackedFloat32Array([0.0, 1.0, 1.0, 0.0])


func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var u := fposmod(time, IDLE_T)
	if p != null and (p.stop_frac() >= 0.0 or _away()):
		pass
	elif u > ID_SPIN_U[0] and u < 2.95:
		var k := Rig.keyed(ID_SPIN_U, ID_SPIN, u)
		out[Rig.ARM_F] = lerpf(stance[Rig.ARM_F], 64.0, k) + 3.0 * sin(u * 7.0) * maxf(k, 0.0)
		out[Rig.ELBOW_F] = lerpf(stance[Rig.ELBOW_F], 40.0, k)
		out[Rig.WEAPON_F] = lerpf(stance[Rig.WEAPON_F], 176.0 - 104.0, k)
		out[Rig.HEAD] -= 7.0 * k
		out[Rig.TORSO] -= 4.0 * k
		out[Rig.WEAPON_B] = lerpf(52.0, 0.0, clampf(k * 1.3, 0.0, 1.0)) - out[Rig.ARM_B] - out[Rig.ELBOW_B]
	elif u > ID_PAT_U[0] and u < 5.95 and _dog_there(p):
		var k := smoothstep(0.0, 1.0, Rig.keyed(ID_PAT_U, ID_PAT, u))
		Rig.plant(out, stance, -3.0 * k, 5.0 * k)
		out[Rig.TORSO] = lerpf(out[Rig.TORSO], -7.0, k)
		out[Rig.SPINE] = lerpf(out[Rig.SPINE], 9.0, k)
		out[Rig.HEAD] = lerpf(out[Rig.HEAD], 13.0, k)
		out[Rig.ARM_B] = lerpf(out[Rig.ARM_B], -33.0 + 6.5 * sin(u * 13.0), k)
		out[Rig.ELBOW_B] = lerpf(out[Rig.ELBOW_B], 7.0 - 5.0 * sin(u * 13.0 - 0.8), k)
		out[Rig.WEAPON_B] = 52.0 - out[Rig.ARM_B] - out[Rig.ELBOW_B]
	if p != null:
		_free_hand(out)


## The dog sits beside him (in a picture of him it always does).
func _dog_there(p: Player) -> bool:
	if p == null:
		return true
	return not _dogs.is_empty() and is_instance_valid(_dogs[0]) and _dogs[0].sits()


func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.copy(out, stance)
	var c := phase * STEP_K / TAU
	var pf := c - floorf(c)
	var pb := pf + 0.5 if pf < 0.5 else pf - 0.5
	var two := pf * 2.0 - floorf(pf * 2.0)                    # one step and its hop
	var hip := Rig.keyed(HIP_U, HIP_H, two)
	var side := cos(TAU * (pf - 0.08))
	out[Rig.HIPS] = 2.4 * side
	_skip_leg(out, true, pf, hip, 2.4 * side)
	_skip_leg(out, false, pb, hip, -2.4 * side)
	var up := cos(TAU * (two - 0.50))                          # 1 = at the top of the hop
	var late := cos(TAU * (two - 0.62))
	out[Rig.ROOT_Y] = Rig.STAND_H - hip
	out[Rig.AIR] = 1.0
	out[Rig.SQUASH] = 0.05 * cos(TAU * (two - 0.42))
	out[Rig.TORSO] = 6.0 - 5.0 * up
	out[Rig.SPINE] = 3.0 - 5.0 * late
	out[Rig.TWIST] = -5.0 * side
	out[Rig.HEAD] = -3.0 + 7.0 * cos(TAU * (pf - 0.20))        # to the tune
	# the free arm: against the leg of its side, loose in the elbow, its hand last
	out[Rig.ARM_B] = -6.0 + 56.0 * cos(TAU * (pf - 0.04))
	out[Rig.ELBOW_B] = 26.0 + 24.0 * cos(TAU * (pf - 0.16))
	if p != null and _away():
		# both arms swing: there is nothing to carry
		out[Rig.ARM_F] = 4.0 - 46.0 * cos(TAU * (pf - 0.04))
		out[Rig.ELBOW_F] = 30.0 - 22.0 * cos(TAU * (pf - 0.16))
		out[Rig.WEAPON_F] = 0.0
		out[Rig.WEAPON_B] = 52.0 - out[Rig.ARM_B] - out[Rig.ELBOW_B]
	else:
		# the finger stays where it is while he goes up and down under it
		out[Rig.ARM_F] = 62.0 + 7.0 * late - 0.4 * out[Rig.TORSO]      # (before his chest: his face stays free)
		out[Rig.ELBOW_F] = 40.0 - 9.0 * late
		out[Rig.WEAPON_F] = 176.0 - out[Rig.ARM_F] - out[Rig.ELBOW_F]
		out[Rig.WEAPON_B] = -out[Rig.ARM_B] - out[Rig.ELBOW_B]
	if p != null:
		_free_hand(out)


## One leg of the skip: step, hop on the same foot, and through with the knee up. On the floor it goes back exactly as
## fast as the ground.
static func _skip_leg(out: PackedFloat32Array, front: bool, ph: float, hip: float, hip_x: float) -> void:
	var cyc: float = RUN_T.cycle_px
	var x := SKIP_X1 - cyc * ph
	var h := 0.0
	if ph >= HOP_C:
		var u := (ph - HOP_C) / (1.0 - HOP_C)
		var off := SKIP_X2 - cyc * (HOP_C - HOP_B)
		x = off + Rig.keyed(SW_U, SW_X, u) * ((SKIP_X1 - off) / 34.6)
		h = maxf(Rig.keyed(SW_U, SW_H, u), 0.0)
	elif ph >= HOP_B:
		x = SKIP_X2 - cyc * (ph - HOP_B)
	elif ph >= HOP_A:
		var u := (ph - HOP_A) / (HOP_B - HOP_A)
		x = lerpf(SKIP_X1 - cyc * HOP_A, SKIP_X2, smoothstep(0.0, 1.0, u))
		h = 40.0 * u * (1.0 - u)
	Rig.leg_ik(out, front, x - hip_x, hip - h)


## His throwing arm while the disc is out, reaching for it as it comes in, and giving under it as he has it.
func _free_hand(out: PackedFloat32Array) -> void:
	if _away():
		var k := smoothstep(0.0, 1.0, _reach_k)
		var run := out[Rig.AIR] > 0.5
		out[Rig.ARM_F] = lerpf(out[Rig.ARM_F] if run else 28.0, 74.0, k)
		out[Rig.ELBOW_F] = lerpf(out[Rig.ELBOW_F] if run else 50.0, 12.0, k)
		out[Rig.WEAPON_F] = lerpf(16.0, 0.0, k)
		out[Rig.TORSO] += 7.0 * k
		out[Rig.TWIST] += 4.0 * k
	elif _catch > 0.0:
		var k := _catch * _catch * (3.0 - 2.0 * _catch)
		out[Rig.ARM_F] = lerpf(out[Rig.ARM_F], 30.0, k)
		out[Rig.ELBOW_F] = lerpf(out[Rig.ELBOW_F], 34.0, k)
		out[Rig.TORSO] -= 5.0 * k
		out[Rig.SQUASH] -= 0.04 * k


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("원반 던지기", "원반이 휘어 나갔다가 손으로 돌아오며 또 맞힌다. 세 번째는 옆의 적에게 튄다.",
			[["첫째, 돌아올 때", "%s + %s" % [pct(MULT[0]), pct(MULT[0] * BACK)], "b1"], ["둘째, 돌아올 때", "%s + %s" % [pct(MULT[1]), pct(MULT[1] * BACK)], "b2"], ["셋째", MULT[2], "b3"]], [["셋째가 튀면", "%s, %d명까지" % [pct(MULT[2] * BOUNCE), HOPS]], ["나가는 거리", share(LENGTH)]]),
		fact("특성", "강아지", "강아지가 스스로 적을 찾아 문다. 원반에 맞은 적을 먼저 쫓아가고, 물린 적은 느려진다.",
			[["무는 피해", pct(BITE), "t_bite"], ["무는 간격", sec(BITE_EVERY), "t_every"], ["물린 적", "%s 동안 이동 속도 -%s" % [sec(BITE_SLOW_T), pct(BITE_SLOW)]]]),
		fact("스킬", skill_label, "휘파람을 불면 강아지 떼가 화면을 가로질러 달린다. 치인 적은 넘어진다.",
			[["한 적에게", pct(SK_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["지나가는 폭", share(SK_WIDE)], ["기절", sec(SK_STUN)]]),
		fact("각성", awaken_name, "강아지가 둘이 되고, 강아지 떼가 갔다가 돌아온다.",
			gain_nums(awake_gain, awake_heal) + [["강아지", "두 마리"], ["갈 때와 올 때", pct(SK2_MULT) + " × 2", "a_skill"]]),
		fact("강점", "", "내가 도망치는 동안에도 강아지가 문다. 떨어져서 끊이지 않게 싸운다."),
		fact("약점", "", "한 번에 큰 피해를 못 준다. 원반이 돌아올 때까지 손이 빈다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 원반이 나갔다가 손으로 돌아온다", "특성 · 강아지: %s마다 %s, 물린 적 %s 느려짐" % [sec(BITE_EVERY), pct(BITE), pct(BITE_SLOW)], "스킬 · 모두 달려: 강아지 여섯이 지나간다 %s" % pct(SK_MULT)]


func awaken_lines() -> Array[String]:
	return ["원반이 커져서 더 넓게 맞힌다", "머리가 까만 강아지가 하나 더 생긴다", "강아지 떼가 갔다가 돌아온다. 지나갈 때마다 %s" % pct(SK2_MULT)]


func _on_stage(_stage: int) -> void:
	_mark = null
	_weak.clear()
	_weak_t.clear()


# --- the disc ---------------------------------------------------------------------------------------------------

func _away() -> bool:
	return _disc != null and is_instance_valid(_disc) and not _disc.dead and not _disc.is_queued_for_deletion()


## The middle of the disc in his hand, as he is drawn now.
func _hand_at() -> Vector2:
	var p := G.player
	return p.to_world(p.j.hand(true) + p.j.weapon_dir(true) * Look.disc_r(_awake()) * Look.GRIP)


func _new_disc(p: Player, swing: int) -> Disc:
	var n: Disc = Disc.new()
	n.r = (DISC_R_AWAKE if awakened and not _legacy_mode else DISC_R) * p.area()
	n.pace = clampf(p.stats.get_stat(&"aspd"), 0.75, 2.2)
	n.sid = swing
	n.home = _disc_home
	n.hand_fn = _hand_at
	n.on_home = _disc_back
	n.on_hit = _disc_hit
	n.on_land = _fx_land
	n.draw_fn = _draw_disc
	p.world.add_extra(n)
	return n


## How far it flies out: past the farthest one he throws at, however far his reach has grown.
func _length(p: Player) -> float:
	return maxf(LENGTH * (1.0 + (TR_FAR if has_trait(&"far") else 0.0)), p.engage_reach() + 15.0)


func _throw_fore(p: Player) -> void:
	_disc = _new_disc(p, p.begin_swing(&"tamer_1"))
	_disc.hops = 0
	_disc.length = _length(p)
	_throw(p, p.aim)
	_fx_fling(p, 2.3, 40.0)


## In a bow: it leaves beside the line to his target and crosses it there.
func _throw_back(p: Player) -> void:
	_disc = _new_disc(p, p.begin_swing(&"tamer_2"))
	_disc.hops = 0
	_disc.length = _length(p)
	var side := 1.0 if p.facing > 0 else -1.0
	_disc.bend = BEND * side
	var d := p.aim
	var t := p.aim_target
	if t != null and is_instance_valid(t) and not t.dead:
		_disc.mark = t
		var u := clampf(p.position.distance_to(t.position) / _disc.length, 0.12, 1.0)
		d = d.rotated(atan2(_disc.bend * 4.0 * u * (1.0 - u), u * _disc.length))
	_throw(p, d)
	_fx_fling(p, -1.9, 44.0)


func _throw(p: Player, d: Vector2) -> void:
	_disc.throw_out(p.position, _hand_at(), d)
	Sfx.play(&"swing_heavy", 0.7, 1.5)
	G.fx.kick(d, 1.6)


func _down_update(_p: Player, f: float, _dt: float) -> void:
	_fing = smoothstep(F_UP - 0.07, F_UP, f) * (1.0 - smoothstep(F_GRAB, F_GRAB + 0.05, f)) if f < STRIKE[2] else 0.0


func _down_end(_p: Player, _interrupted: bool) -> void:
	_fing = 0.0


func _throw_down(p: Player) -> void:
	_fing = 0.0
	_disc = _new_disc(p, p.begin_swing(&"tamer_3"))
	_disc.hops = HOPS
	var t := p.aim_target
	if t != null and (not is_instance_valid(t) or t.dead or not t.targetable):
		t = null
	if t == null:
		t = p.auto_target()
	var to := t.position if t != null else Mx.clamp_to_rect(p.position + p.aim * 150.0, Cfg.ARENA, Cfg.ARENA_PAD)
	_disc.throw_down(p.position, _hand_at(), t, to)
	Sfx.play(&"swing_heavy", 0.9, 1.2)
	G.fx.kick(to - p.position, 2.4)
	_fx_fling(p, -2.5, 48.0)


func _disc_home() -> Vector2:
	var p := G.player
	return p.position + Vector2(20.0 * float(p.facing), 0.0) if p != null else Vector2.ZERO


func _disc_hit(e: Enemy, leg: int, me: Node2D) -> void:
	var n: Disc = me
	var h: Hit
	if n.hops > 0:
		h = Hit.make(&"basic", MULT[2] * (1.0 if leg == 0 else BOUNCE), &"heavy" if leg == 0 else &"medium")
		h = h.with_tag(&"tamer_3" if leg == 0 else &"tamer_bounce").with_knock(46.0 if leg == 0 else 30.0)
	else:
		var bow := n.bend != 0.0
		h = Hit.make(&"basic", MULT[1 if bow else 0] * (1.0 if leg == 0 else BACK), &"medium" if leg == 0 else &"light")
		h = h.with_tag(&"tamer_back" if leg == 1 else (&"tamer_2" if bow else &"tamer_1")).with_knock(26.0 if leg == 0 else 10.0)
	h = h.with_origin(n.position).with_dir(n.dir)
	h.swing_id = n.sid
	h.melee = false
	if leg == 0 and (_mark == null or n.sid != _mark_sid or not is_instance_valid(_mark) or _mark.dead):
		_mark = e
		_mark_sid = n.sid
	e.set_meta(&"tamer_disc", G.t)
	G.world.hit_one(e, h)


func _disc_back(_me: Node2D) -> void:
	_disc = null
	_catch = 1.0
	var p := G.player
	if p != null and not p.dead:
		Sfx.play(&"shield_up", 0.35, 1.7)


# --- 강아지 -------------------------------------------------------------------------------------------------------

func _dog_n() -> int:
	return 2 if _two and not _legacy_mode else 1


## The dogs are nodes of the court and go with it (a run that begins or goes on): they are simply there again.
func _tick_dogs(p: Player) -> void:
	for i in range(_dogs.size() - 1, -1, -1):
		var gone: Variant = _dogs[i]
		if not is_instance_valid(gone) or gone.dead or gone.is_queued_for_deletion():
			_dogs.remove_at(i)
	while _dogs.size() < _dog_n():
		var used := _dogs.size() == 1 and _dogs[0].idx == 0
		_add_dog(p, 1 if used else 0)


func _add_dog(p: Player, idx: int) -> Dog:
	var n: Dog = Dog.new()
	n.idx = idx
	n.breed = Look.mine(idx == 1)
	n.every = LEG_BITE_EVERY if _legacy_mode else BITE_EVERY
	n.goal_fn = _dog_goal
	n.on_bite = _dog_bite
	n.on_jump = _fx_jump
	n.position = n.at_side(p)
	n.face = float(p.facing)
	p.world.add_extra(n)
	if idx == 0:
		_dogs.push_front(n)
	else:
		_dogs.append(n)
	return n


## For a run that is left and taken up again: the dogs stand where they were, and one that has just bitten does not bite again at once.
func _keep_dogs(p: Player, key: StringName) -> void:
	p.keep(key, func() -> Array:
		return _dogs.filter(is_instance_valid).map(func(n: Dog) -> Array: return [n.idx, n.wait, n.position.x, Cfg.unplace_y(n.position.y)]), func(list: Array) -> void:
		_tick_dogs(p)
		for a: Array in list:
			for n in _dogs:
				if n.idx == int(a[0]):
					n.wait = float(a[1])
					n.position = Vector2(float(a[2]), Cfg.place_y(float(a[3]))))


static func _alive(e: Variant) -> bool:
	return is_instance_valid(e) and not e.dead and e.targetable


## Whom a dog runs at. His dog: the one the disc hit, else the nearest to him, and it stays with that one. The
## second dog takes somebody else if there is somebody else.
func _dog_goal(me: Node2D) -> Enemy:
	var p := G.player
	if p == null or p.dead:
		return null
	var n: Dog = me
	var had: Enemy = n.goal if _alive(n.goal) else null
	if had != null and had.position.distance_to(p.position) - had.radius > SEEK + 50.0:
		had = null
	if n.idx == 0:
		if _alive(_mark) and _mark.position.distance_to(p.position) < LEASH:
			return _mark
		return had if had != null else p.world.nearest_enemy(p.position, SEEK)
	var first: Enemy = _dogs[0].goal if not _dogs.is_empty() and _dogs[0] != n and _alive(_dogs[0].goal) else null
	if had != null and had != first:
		return had
	var other := p.world.nearest_enemy(p.position, SEEK, first)
	return other if other != null else first


func _dog_bite(e: Enemy, hard: bool, me: Node2D) -> void:
	var p := G.player
	if p == null or p.dead:
		return
	var n: Dog = me
	var m := LEG_BITE if _legacy_mode else BITE
	if hard:
		m = TR_GUARD
	elif has_trait(&"same") and G.t - float(e.get_meta(&"tamer_disc", -9.0)) <= TR_SAME_T:
		m *= 1.0 + TR_SAME
	var h := Hit.make(&"summon", m, &"medium" if hard else &"proc").with_tag(&"tamer_guard" if hard else &"tamer_bite")
	h = h.with_knock(20.0 if hard else 0.0).with_origin(n.position).with_dir(Vector2(n.face, 0.0)).with_accent(Pal.TAMER)
	h.no_flinch = not hard
	if not hard and not _legacy_mode:
		Tally.made(h, &"trait:tamer:same", m / BITE)
	if not _legacy_mode:
		e.add_slow(1.0 - BITE_SLOW, BITE_SLOW_T)
		if has_trait(&"weak"):
			_weaken(e)
		if has_trait(&"hold") and not hard:
			_bites[n.idx] += 1
			if _bites[n.idx] >= TR_HOLD_N:
				_bites[n.idx] = 0
				h.stun = TR_HOLD
				if not e.leads():
					n.hang(TR_HOLD)
	Sfx.play(&"hit_light", 0.5, 1.7)
	p.world.hit_one(e, h)


func _on_hurt(h: Hit) -> void:
	var p := G.player
	if p == null or not has_trait(&"guard") or G.t < _guard_at or _dogs.is_empty():
		return
	var e := p.world.nearest_enemy(h.origin if h.origin != Vector2.ZERO else p.position, 460.0)
	if e == null:
		return
	_guard_at = G.t + TR_GUARD_CD
	_dogs[0].guard(e)
	Sfx.play(&"enemy_leap", 0.6, 1.6)


func _on_kill(h: Hit, _e: Enemy) -> void:
	if not has_trait(&"joy") or not (h.tag == &"tamer_bite" or h.tag == &"tamer_guard"):
		return
	var p := G.player
	_joy(p)
	p.set_buff(&"tamer_joy", "신", TR_JOY_T)
	_joy_t = TR_JOY_T


func _joy(p: Player) -> void:
	p.stats.add(&"tamer_joy", &"move", TR_JOY, "buff")
	p.stats.add(&"tamer_joy", &"aspd", TR_JOY_ASPD, "buff")


## (전용) A bitten one hits softer, the blow it is already winding up included.
func _weaken(e: Enemy) -> void:
	var i := _weak.find(e)
	if i < 0:
		_scale_dmg(e, 1.0 - TR_WEAK)
		_weak.append(e)
		_weak_t.append(G.t + TR_WEAK_T)
	else:
		_weak_t[i] = G.t + TR_WEAK_T


static func _scale_dmg(e: Enemy, k: float) -> void:
	e.dmg *= k
	for t in e.telegraphs:
		if is_instance_valid(t):
			t.amount *= k


func _tick_weak() -> void:
	for i in range(_weak.size() - 1, -1, -1):
		var e: Variant = _weak[i]
		var there: bool = is_instance_valid(e) and not e.dead
		if there and G.t < _weak_t[i]:
			continue
		if there:
			_scale_dmg(e, 1.0 / (1.0 - TR_WEAK))
		_weak.remove_at(i)
		_weak_t.remove_at(i)


# --- 모두 달려 ------------------------------------------------------------------------------------------------------

func _wide() -> float:
	if _legacy_mode:
		return LEG_SK_WIDE
	return TR_MORE_WIDE if has_trait(&"more") else SK_WIDE


func _call_start(p: Player) -> void:
	p.vel = Vector2.ZERO
	p.aim_target = null
	_way = _choose_way(p)
	p.aim = _way
	p.face_dir(_way)


## Where they run: the stick (or where it was pushed when the button was pressed), else through the thickest
## group.
func _choose_way(p: Player) -> Vector2:
	var d := Vector2.ZERO
	if Pad.stick.length() > 0.5:
		d = Pad.stick.normalized()
	else:
		d = p._pushed_dir(&"sub" if _legacy_mode else &"skill")
	if d != Vector2.ZERO:
		# a thumb is not exact: up to 20 degrees beside it, if more of them stand there
		var best := d
		var most := _on_way(p.position, d)
		for deg: float in [10.0, -10.0, 20.0, -20.0]:
			var n := _on_way(p.position, d.rotated(deg_to_rad(deg)))
			if n > most + 0.5:
				most = n
				best = d.rotated(deg_to_rad(deg))
		return best
	var out := Vector2(float(p.facing), 0.0)
	var top := 0.0
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var v := e.position - p.position
		var l := v.length()
		if l < 2.0 or l > SK_LEN:
			continue
		var sc := _on_way(p.position, v / l) - l * 0.0004
		if sc > top:
			top = sc
			out = v / l
	return out


## How much stands on the band along `d` (an elite counts for two, a boss for three).
func _on_way(from: Vector2, d: Vector2) -> float:
	var half := _wide() * G.player.area() * 0.5
	var sum := 0.0
	for o: Enemy in G.world.enemies:
		if o.dead or not o.targetable:
			continue
		var rel := o.position - from
		if rel.dot(d) >= -20.0 and rel.dot(d) <= SK_LEN and absf(rel.cross(d)) <= half + o.radius * 0.5:
			sum += 3.0 if o.leads() else (2.0 if o.is_elite else 1.0)
	return sum


func _call_whistle(p: Player) -> void:
	Sfx.play(&"ui_ready", 0.9, 2.1)
	Sfx.play(&"level_tick", 0.6, 2.4)
	G.haptic(1)
	_fx_whistle(p)
	var n: Pack = Pack.new()
	n.n = LEG_SK_N if _legacy_mode else SK_N + (TR_MORE if has_trait(&"more") else 0)
	n.wide = _wide() * p.area()
	n.again = awakened and not _legacy_mode
	n.cast_id = p.cast_id
	n.on_hit = _pack_hit
	n.on_step = _fx_step
	_paid = 0.0
	p.world.add_extra(n)
	n.start(p.position, _way, float(p.facing))
	# (they are through the thick of it when they have passed the middle of the court beyond him)
	var kind := &"sub" if _legacy_mode else &"skill"
	var there := (0.5 * n._end - n._begin) / Pack.SPEED
	p.aloft(kind, there, 0.5 if n.again else 1.0)
	if n.again:
		p.aloft(kind, (n._end - n._begin) / Pack.SPEED + there, 0.5)


func _call_go(_p: Player) -> void:
	Sfx.play(&"charger_rush", 0.7, 1.25)
	Sfx.play(&"swing_heavy", 0.6, 1.1)
	G.haptic(2)
	G.fx.kick(_way, 4.0)


func _pack_hit(e: Enemy, _leg: int, me: Node2D) -> void:
	var p := G.player
	if p == null or p.dead:
		return
	var n: Pack = me
	var m := LEG_SK_MULT if _legacy_mode else (SK2_MULT if awakened else SK_MULT)
	var h := Hit.make(&"sub" if _legacy_mode else &"skill", m, &"medium").with_tag(&"tamer_sub_pack" if _legacy_mode else &"tamer_pack")
	h = h.with_dir(n.dir).with_knock(64.0, 34.0).with_stun(SK_STUN).with_accent(Pal.TAMER)
	h.origin = e.position - n.dir * 20.0
	h.cast_id = n.cast_id
	h.melee = false
	if has_trait(&"more") and n.off(e) > SK_WIDE * p.area() * 0.5 + e.radius:
		h.by = &"trait:tamer:more"           # the pack without the three more dogs would have passed it
	_fx_run_over(e, n.dir)
	p.world.hit_one(e, h)
	if has_trait(&"refund") and _paid < TR_REFUND_MAX:
		_paid += TR_REFUND
		p.cd_skill.refund(TR_REFUND)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	_two = true
	gain(p, awake_gain, awake_heal)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"tamer_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_BAND - 0.02, "fn": _cine_band}, {"t": CINE_T_DOG, "fn": _cine_dog},
			{"t": CINE_T_UP, "fn": _cine_up}, {"t": CINE_T_UP + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	if _away():
		_disc.dead = true
		_disc = null
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_band(p: Player) -> void:
	_look_awake = true
	_wind_v = 12.0
	_pop = 1.0
	Sfx.play(&"shield_up", 1.0, 0.8)
	G.haptic(2)
	_fx_cine_band(p)


func _cine_dog(p: Player) -> void:
	# the second dog runs in from the edge of the picture, and stays
	_two = true
	_tick_dogs(p)
	for n in _dogs:
		if n.idx == 1:
			n.position = p.position + Vector2(-340.0 * float(p.facing), -10.0)
	Sfx.play(&"enemy_leap", 0.9, 1.3)


func _cine_up(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_up(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"tamer_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.TAMER)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 훈련 대장", Pal.TAMER, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"same", "name": "맞힌 적 물기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "원반에 맞은 적을 %s 세게 문다" % pct(TR_SAME),
			"detail": "공격력 %s 대신 %s 피해를 준다. 돌아오는 원반과 튄 원반에 맞은 적도 된다." % [pct(BITE), pct(BITE * (1.0 + TR_SAME))],
		},
		{
			"id": &"hold", "name": "꽉 물기", "group": "방", "build": "특성", "rarity": Rarity.RARE,
			"desc": "네 번째로 물 때 %s 붙잡는다" % sec(TR_HOLD),
			"detail": "강아지마다 따로 세고, 도중에 다른 적을 물어도 이어서 센다. 정예도 %s 기절한다." % sec(TR_HOLD),
		},
		{
			"id": &"far", "name": "멀리 던지기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "원반이 %s 더 멀리 나간다" % pct(TR_FAR),
			"detail": "원반이 화면 폭의 2/5쯤이 아니라 절반쯤까지 갔다가 돌아온다. 세 번째 평타도 %s 더 멀리 있는 적에게 던진다." % pct(TR_FAR),
		},
		{
			"id": &"joy", "name": "신나서 달리기", "group": "유", "build": "기동", "rarity": Rarity.RARE,
			"desc": "강아지가 쓰러뜨리면 %s간 나도 빨라진다" % sec(TR_JOY_T),
			"detail": "물거나 주인 지키기로 뛰어들어 쓰러뜨리면, 내가 %s 동안 이동 속도 +%s, 공격 속도 +%s가 된다." % [sec(TR_JOY_T), pct(TR_JOY), pct(TR_JOY_ASPD)],
		},
		{
			"id": &"guard", "name": "주인 지키기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "맞으면 강아지가 바로 달려든다. %s" % pct(TR_GUARD),
			"detail": "때린 적에게, 탄이나 마법, 벼락에 맞았으면 가장 가까운 적에게 뛰어든다. 보호막으로 막아도, 웅덩이에 닿아도 된다.",
		},
		{
			"id": &"more", "name": "세 마리 더", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "스킬에 강아지 셋이 더 온다",
			"detail": "아홉 마리가 달리며, 지나가는 폭이 화면 폭의 1/3쯤에서 절반쯤으로 넓어진다.",
		},
		{
			"id": &"refund", "name": "많이 넘어뜨리기", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "넘어뜨린 적마다 스킬 쿨타임 -%s" % sec(TR_REFUND),
			"detail": "강아지 떼에 맞은 적을 모두 센다. 정예와 보스도 세고, 각성하면 돌아올 때 맞은 것도 센다.",
		},
		{
			"id": &"weak", "name": "겁먹은 적", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "물린 적이 주는 피해가 %s 준다" % pct(TR_WEAK),
			"detail": "준비하던 공격도 약해진다. 정예와 보스도 똑같다.",
		},
	]


func on_trait(_p: Player, trait_id: StringName) -> void:
	if trait_id == &"far":
		engage_range *= 1.0 + TR_FAR
		aim_range *= 1.0 + TR_FAR


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"dog", "kind": "trait", "name": "강아지", "desc": "강아지가 %s마다 적을 문다. %s" % [sec(LEG_BITE_EVERY), pct(LEG_BITE)],
			"detail": "나에게서 화면 폭의 절반 안에 있는 가장 가까운 적에게 달려가, 그 적이 쓰러지거나 멀어질 때까지 문다.",
			"apply": func(p: Player) -> void: _legacy(p, &"dog"),
		},
		{
			"id": &"disc", "kind": "basic", "name": "원반 던지기", "desc": "평타 %s번마다 원반을 던진다. %s" % [str(LEG_EVERY), pct(LEG_DISC)],
			"detail": "헛친 평타도 세고, 스테이지가 바뀌어도 이어 센다. 겨눈 쪽으로 화면 폭의 2/5쯤까지 갔다가 돌아오며 지나는 적을 모두 맞힌다. 올 때는 공격력 %s다." % pct(LEG_DISC_BACK),
			"apply": func(p: Player) -> void: _legacy(p, &"disc"),
		},
		{
			"id": &"pack", "kind": "skill", "name": "모두 달려", "desc": "강아지 셋이 지나간다. %s, 쿨타임 %s" % [pct(LEG_SK_MULT), sec(LEG_SK_CD)],
			"detail": "내가 미는 쪽으로, 안 밀면 적이 많은 쪽으로 화면 끝까지 달린다. 화면 폭의 1/5쯤 되는 길 안의 적을 한 번씩 치고 밀며 %s 기절시킨다. 맞아도 끊기지 않는다." % sec(SK_STUN),
			"apply": func(p: Player) -> void: _legacy(p, &"pack"),
		},
	]


func _legacy(p: Player, which: StringName) -> void:
	var there: Object = p.vars.get(&"tamer_legacy", null)
	if there == null or not is_instance_valid(there):
		there = self
		p.vars[&"tamer_legacy"] = self
	there.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_legacy_mode = true
	match which:
		&"dog":
			p.off_owner(&"legacy_tamer_dog")
			p.on(&"update", _leg_update, &"legacy_tamer_dog")
			_keep_dogs(p, &"tamer_leg_dog")
		&"disc":
			_leg_n = 0
			p.off_owner(&"legacy_tamer_disc")
			p.on(&"basic_swing", _leg_swing, &"legacy_tamer_disc")
			p.keep_vars(&"tamer_leg_disc", self, [&"_leg_n"])
		&"pack":
			p.set_sub_skill("모두 달려", LEG_SK_CD, _leg_call, &"sub_pack")


func _leg_update(_dt: float) -> void:
	if G.player != null:
		_tick_dogs(G.player)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_EVERY:
		return
	_leg_n = 0
	var p := G.player
	if p != null and not p.dead:
		p.world.defer(0.1, _leg_throw.bind(p))


func _leg_throw(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var n := _new_disc(p, 0)
	n.pace = 1.0
	n.hops = 0
	n.length = LENGTH
	n.on_hit = _leg_hit
	n.on_home = Callable()
	n.hand_fn = Callable()               # it comes from beside him, his hands are another's
	n.throw_out(p.position, p.position + Vector2(16.0 * float(p.facing), -52.0), p.aim)
	Sfx.play(&"swing_heavy", 0.45, 1.6)


func _leg_hit(e: Enemy, leg: int, me: Node2D) -> void:
	var n: Disc = me
	var h := Hit.make(&"proc", LEG_DISC if leg == 0 else LEG_DISC_BACK, &"light").with_tag(&"tamer_leg_disc" if leg == 0 else &"tamer_leg_back")
	G.world.hit_one(e, h.with_knock(14.0).with_origin(n.position).with_dir(n.dir).with_accent(Pal.TAMER))


func _leg_call(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, SK_LEN) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var a := _call_action(&"tamer_sub_pack")
	a["kind"] = &"sub"
	a.erase("clip")
	a["pose_fn"] = _leg_pose
	return a


## Another main job whistles: his own things stay in his hands as he holds them.
func _leg_pose(p: Player, f: float, out: PackedFloat32Array) -> void:
	Rig.sample(C_CALL, f, out)
	if p.job == null:
		return
	out[Rig.WEAPON_F] = p.job.stance[Rig.WEAPON_F]
	out[Rig.WEAPON_B] = p.job.stance[Rig.WEAPON_B]
	var k := smoothstep(0.7, 1.0, f)
	if k > 0.0:
		Rig.blend(out, out, p.job.stance, k)


# --- sounds -------------------------------------------------------------------------------------------------------

func _snd_throw(_p: Player) -> void:
	Sfx.play(&"swing", 0.6, 1.0)


func _snd_spin(_p: Player) -> void:
	Sfx.play(&"ui_flip", 0.5, 1.5)


func _snd_jump(_p: Player) -> void:
	Sfx.play(&"enemy_leap", 0.35, 1.5)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	if not _is_hero(ci, j):
		# a picture of him is never without his dog
		if _awake():
			Look.dog_sits(ci, Vector2(55.0, 7.0) * j.s, j.s, G.t + 1.7, true, -1.0)
		Look.dog_sits(ci, Vector2(-37.0, 1.0) * j.s, j.s, G.t)
	_draw_held(ci, j, true)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var hero := _is_hero(ci, j)
	Look.hat(ci, j, _awake(), _wind if hero else 0.1, G.t * 15.0)
	_draw_held(ci, j, false)


## The disc in his hand, or on his finger. Held up at his head it lies behind the hat, else in front of him.
func _draw_held(ci: CanvasItem, j: Rig.Joints, behind: bool) -> void:
	var hero := _is_hero(ci, j)
	if hero and _away():
		return
	var r := Look.disc_r(_awake()) * j.s
	var wf := win_frac(ci)
	if _draw_toss(ci, j, r, wf, open_frac(ci), behind):
		return
	var d := j.weapon_dir(true)
	var at := j.hand(true)
	var k := clampf(rad_to_deg(absf(j.w_b)) / 90.0, 0.26, 1.0)
	var c := at + d * r * Look.GRIP
	var spin := atan2(d.y, d.x)
	var fing := maxf(_fing if hero else 0.0, _on_finger(j))
	if fing > 0.0:
		# flat on the tip of his finger, wobbling a little
		c = c.lerp(at + Vector2(0.0, -3.4 * j.s), fing)
		d = d.lerp(Vector2(1.0, 0.07 * sin(G.t * 21.0)), fing)
		d = d.normalized() if d.length_squared() > 0.01 else Vector2.RIGHT
		k = lerpf(k, 0.27, fing)
		spin += G.t * 26.0 * fing
	if hero:
		r *= 1.0 + 0.2 * _pop * _pop
	var head := j.p[Rig.J_HEAD]
	var back := c.y < head.y + 12.0 * j.s and c.x < head.x + (24.0 - 14.0 * fing) * j.s
	if wf > W_CATCH:
		back = c.x < j.p[Rig.J_HIP].x
	if back == behind:
		Look.disc(ci, c, r, d, k, spin)


## 0 .. 1: how far the disc stands on his finger: said by the pose, the free hand's item turned down to 0.
static func _on_finger(j: Rig.Joints) -> float:
	return 1.0 - smoothstep(3.0, 17.0, rad_to_deg(absf(j.w_b)))


## The disc on its way through the air above him in the opening (`op`) and the win gesture (`w`). true = it is up there.
func _draw_toss(ci: CanvasItem, j: Rig.Joints, r: float, w: float, op: float, behind: bool) -> bool:
	var c: Vector2
	var u: float
	if op >= 0.0 and op < OP_LAND:
		u = op / OP_LAND
		c = AT_LAND + Vector2(12.0 * (1.0 - u), -104.0 * (1.0 - u * u))
	elif w > W_TOSS and w < W_CATCH:
		u = (w - W_TOSS) / (W_CATCH - W_TOSS)
		var o := 1.0 - u
		c = AT_TOSS * (o * o) + Vector2(-12.0, -196.0) * (2.0 * o * u) + (AT_CATCH + Vector2(-8.0, 0.0)) * (u * u)
	else:
		return false
	if behind:
		Look.disc(ci, c * j.s, r, Vector2(1.0, 0.16 * sin(u * 9.0)).normalized(), 0.40 + 0.22 * sin(u * PI), u * 15.0)
	return true


## In the air: flat, turning, its path behind it.
func _draw_disc(ci: CanvasItem, me: Node2D) -> void:
	var n: Disc = me
	var r := Look.disc_r(_awake() and not _legacy_mode)
	var here := Vector2(n.off, -n.lift)
	var last := Disc.TAIL - 1
	for i in last:
		_tail[i] = n.tail[i] - n.position
	_tail[last] = here
	if _tail[0].distance_squared_to(here) > 900.0:
		Brush.lay(ci, A_TRAIL, int(n.age * 13.0) % 3, 0, _tail, r * (2.5 if n.hops > 0 else 2.0), Pal.TAMER)
	var tilt := Vector2(1.0, clampf(n.dir.y * signf(n.dir.x + 0.001) * 0.3, -0.3, 0.3)).normalized()
	Look.disc(ci, here, r, tilt, 0.42, n.age * 30.0)


## On another main job: a small disc on his back.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var ax := (j.p[Rig.J_HIP] - j.p[Rig.J_SH]).normalized()
	var c := j.p[Rig.J_SH].lerp(j.p[Rig.J_HIP], 0.5) + Vector2(ax.y, -ax.x) * -9.0 * j.s
	Look.disc(ci, c, 9.5 * j.s, ax, 0.62, 0.5)


# --- his own drawings (tools/fx/jobs/tamer.py): grass, teeth and what the disc mows ----------------------------------
static var A_HIT := Brush.art(&"tamer", &"hit")
static var A_TRAIL := Brush.art(&"tamer", &"trail")
static var A_FLING := Brush.art(&"tamer", &"fling")
static var A_TURF := Brush.art(&"tamer", &"turf")
static var A_SCRATCH := Brush.art(&"tamer", &"scratch")
static var A_BITS := Brush.art(&"tamer", &"bits")
static var A_TRACK := Brush.art(&"tamer", &"track")
static var A_CALL := Brush.art(&"tamer", &"call")
static var _tail: PackedVector2Array = _nine()


static func _nine() -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(Disc.TAIL)
	return out


## A number of its own for the i-th thing of a heap, 0 .. 1, the same every frame.
static func _rag(i: int, k: float) -> float:
	var x := sin(float(i) * 12.9898 + k * 78.233) * 43758.5453
	return x - floorf(x)


# --- effects (every G.fx call lives here) ---------------------------------------------------------------------------

## A foot or a paw pushes off to the side `way`: grass flies the other way.
func _fx_scratch(at: Vector2, way: float, r: float) -> void:
	G.fx.play(A_SCRATCH, at, Vector2(1.0 if way >= 0.0 else -1.0, 0.0), r, 0.2, {"col": Pal.TAMER, "flip": way < 0.0, "under": true})


## The pull of his arm as he lets go: `from` = how far round it came (rad, + = from below).
func _fx_fling(p: Player, from: float, r: float) -> void:
	var side := 1.0 if p.aim.x >= 0.0 else -1.0
	var ang := p.aim.angle()
	G.fx.play_arc(A_FLING, p.to_world(p.j.p[Rig.J_SH]), r, ang + side * from, ang - side * signf(from) * 0.12, 40.0, 0.15,
		{"col": Pal.TAMER, "follow": p, "under": true})
	_fx_scratch(p.position - Vector2(12.0 * side, -2.0), side, 24.0)


## Thrown down: the turf jumps up where it strikes the floor.
func _fx_land(leg: int, me: Node2D) -> void:
	G.fx.play(A_TURF, me.position + Vector2(0.0, 6.0), Vector2.RIGHT, 62.0 if leg == 0 else 40.0, 0.3 if leg == 0 else 0.24, {"col": Pal.TAMER, "under": true})


## The whistle: it shrills away from his mouth.
func _fx_whistle(p: Player) -> void:
	var f := float(p.facing)
	G.fx.play(A_CALL, p.to_world(p.j.p[Rig.J_HEAD]) + Vector2(f * 17.0, 2.0), Vector2(f, -0.12).normalized(), 40.0, 0.28, {"col": Pal.TAMER, "flip": f < 0.0})


## The pack: a paw's print stays for a moment where one of them trod, and grass flies up behind it.
func _fx_step(at: Vector2, me: Node2D) -> void:
	var n: Pack = me
	_steps += 1
	G.fx.play(A_TRACK, at, n.dir, 19.0, 0.42, {"col": Pal.TAMER, "ground": true, "hand": _steps % 2})
	if _steps % 2 == 0:
		_fx_scratch(at - n.dir * 16.0, n.face, 30.0)


func _fx_run_over(e: Enemy, _d: Vector2) -> void:
	G.fx.play(A_TURF, e.position + Vector2(0.0, 5.0), Vector2.RIGHT, 44.0, 0.28, {"col": Pal.TAMER, "under": true})


## The dog pushes off for a leap.
func _fx_jump(me: Node2D) -> void:
	var n: Dog = me
	_fx_scratch(n.position + Vector2(-10.0 * n.face, 0.0), n.face, 24.0)


## Grass in the wind round `c`: blown in (r1 < r0) or away, every blade on a way of its own.
func _fx_meadow(c: Vector2, r0: float, r1: float, n: int, size: float, life: float, sq: float) -> void:
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var e := 1.0 - (1.0 - t) * (1.0 - t)
		for i in n:
			var a := TAU * (float(i) + 0.9 * _rag(i, 1.0)) / float(n) + e * (1.1 + 0.9 * _rag(i, 2.0))
			var r := lerpf(r0, r1, e) * lerpf(0.55, 1.05, _rag(i, 3.0))
			var q := c + Vector2(cos(a) * r, sin(a) * r * sq - 46.0 * sin(t * PI) * _rag(i, 4.0))
			var s := size * lerpf(0.7, 1.2, _rag(i, 5.0)) * minf(1.0, minf(t * 8.0, (1.0 - t) * 5.0))
			Brush.put(ci, A_BITS, i % 6, 0, q, Vector2.from_angle(a + t * (6.0 if i % 2 == 0 else -5.0)), s, Pal.TAMER)
		, life, true)


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	_fx_meadow(p.position, 190.0, 34.0, 13, 17.0, 0.36, 0.4)


## The band's end springs out of the hat, and the straw that was stuck in it flies off behind.
func _fx_cine_band(p: Player) -> void:
	var f := float(p.facing)
	G.fx.play(A_HIT, p.to_world(p.j.p[Rig.J_HEAD]) + Vector2(-f * 26.0, -18.0), Vector2(-f, -0.45).normalized(), 34.0, 0.28, {"col": Pal.TAMER, "under": true, "hand": 1})


## Up with the disc: the wind goes round him, wider and wider, and takes the meadow with it.
func _fx_cine_up(p: Player) -> void:
	G.fx.base_zoom = 1.0
	var at := p.position + Vector2(0.0, -30.0)
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var e := 1.0 - pow(1.0 - t, 2.2)
		for i in 5:
			var u := clampf((t - 0.05 * float(i)) / 0.8, 0.0, 1.0)
			if u <= 0.0 or u >= 1.0:
				continue
			var a := TAU * (float(i) / 5.0 + 0.09 * _rag(i, 6.0)) + 2.6 * e
			var r := lerpf(46.0, 330.0 + 170.0 * _rag(i, 7.0), 1.0 - pow(1.0 - u, 2.2))
			Brush.arc(ci, A_TRAIL, int(t * 9.0 + float(i)) % 3, 0, at, r, a - lerpf(1.5, 0.7, u), a, 62.0 * (1.0 - 0.45 * u), Pal.TAMER)
		, 0.5, true)
	_fx_meadow(at, 40.0, 470.0, 24, 30.0, 0.62, 0.95)
	G.fx.play(A_TURF, p.position + Vector2(0.0, 5.0), Vector2.RIGHT, 84.0, 0.34, {"col": Pal.TAMER, "under": true})
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
