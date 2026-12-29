extends Job
## 닌자 — 그림자 암살자 (근접 / 암살 / 기동). design/job_ninja.md
##
## The fastest melee job. Weak hits stack 표식 on enemies and detonate it at three; the fourth basic
## (일섬) cuts THROUGH the target; the skill (그림자 난무) is cut → silence → one detonation.
##
##   trait   표식       basic hit +1 (crit +2), at 3: pop for ATK x0.5 around the enemy 0.10 s later (proc)
##   basic   4 steps    가로베기 / 올려베기 / 회전베기 x2 / 일섬 (teleport through the target)
##   ability 기습       1.5 s after 일섬 or the skill: the next basic strike that connects crits
##   skill   그림자 난무  6 blink cuts (x0.6) -> sheathe in slow-mo -> x0.4 per cut + a forced 표식 pop
##   awaken  무영       잔영 repeats every basic strike (30 %), 9 blinks, wider pops that refund the skill
##   legacy  mark / ambush / slash (see legacies())
##   traits  job-only augments (see traits()): left, quick, more, relay, star, recharge, smoke, mend. Without
##           one of them every number here is the one the job always had.
##
## Everything above the LOOK banner is behaviour. Everything below it is drawing and the `_fx_*`
## hooks: one per distinct moment, each receiving the positions / directions / indexes it needs.

# --- numbers -----------------------------------------------------------------------------------------
const MARK := &"nakin"            # enemy stack id
const MARK_NEED := 3
const MARK_MAX := 6
const MARK_DUR := 5.0
const POP_DELAY := 0.10
const B_MULT: Array[float] = [0.85, 0.85, 0.48, 1.4]        # (the third cuts twice)
const B4_STUN := 0.35
const DASHCUT_MULT := 1.3
const POP_MULT := 0.5
const POP_R := 60.0
const POP_R_AWAKE := 85.0
const POP_NEAR := 0.6               # those standing round the marked one get this share of it
const POP_LAUNCH := 90.0
const LEG_POP_MULT := 0.4
const LEG_POP_R := 55.0

const AMBUSH_DUR := 1.5
const LEG_AMBUSH_HOLD := 600.0    # once armed the legacy stays armed until a basic spends it
const LEG_AMBUSH_BONUS := 1.3
const LEG_AMBUSH_CD := 2.5        # the legacy arms itself this long after it was spent (there is no dash to arm it)
const LEG_AMBUSH_REFUND := 0.4    # ... a basic crit takes this much off that wait
const LEG_AMBUSH_ICD := 0.5       # ... at most this often
const AWAKE_RUSH := 0.25          # awakened: move speed bonus after the skill ...
const AWAKE_RUSH_TIME := 2.0      # ... for this long (it used to hand the dash back)

const ECHO_DELAY := 0.15
const ECHO_MULT := 0.25
const REFUND_STEP := 0.15
const REFUND_CAP := 2.5

const ISSEN_RANGE := 200.0        # target search
const ISSEN_CAP := 200.0          # travel cap
const ISSEN_CAP_AWAKE := 260.0
const ISSEN_PAST := 60.0          # stop this far behind the target
const ISSEN_FREE := 120.0         # no target: plain lunge
const ISSEN_R := 34.0             # half width of the cut
const ISSEN_STAY := 176.0         # stick held away: no travel, a long cut instead
const ISSEN_IFRAMES := 0.15

const SK_DUR := 1.05
const SK_FIRST := 0.10            # first blink (seconds into the cast)
const SK_GAP := 0.10
const SK_GAP_AWAKE := 0.07
const SK_BLINKS := 6
const SK_BLINKS_AWAKE := 9
const SK_SHEATHE := 0.70
const SK_BOOM := 0.92
const SK_POOL := 400.0
const SK_CUT := 0.6
const SK_BOOM_PER_CUT := 0.4
const SK_CD_MISS := 4.0
const SK_SLOW := 0.35
const DASHCUT_DUR := 0.30
const DASHCUT_DIST := 220.0
const DASHCUT_AIM := 4000.0          # it aims at the nearest enemy anywhere on the court

const SUB_DUR := 0.60
const SUB_CD := 12.0
const SUB_POOL := 320.0
const SUB_BLINKS: Array[float] = [0.08, 0.18, 0.28]
const SUB_RETURN := 0.36
const SUB_BOOM := 0.50
const SUB_BOOM_PER_CUT := 0.8

# job-only augments (전용 증강)
const TR_LEFT := 0.36             # 왼손 칼: the second cut of steps 1 and 2
const TR_LEFT_R := 78.0
const TR_LEFT_HOLD := 10.0        # ... whose first cut no longer knocks the body out of the second one's reach
const TR_LEFT_T := 0.42           # ... at this fraction of the step
const TR_LEFT_BLADE := 30.0       # the second blade is as long as the first
const TR_QUICK := 2               # 빠른 표식: marks a pop needs (instead of MARK_NEED)
const TR_MORE := 3                # 세 번 더 베기: blink cuts on top
const TR_MORE_SPAN := 0.60        # ... all of them inside the same stretch of the cast (s)
const TR_RELAY_REACH := 200.0     # 뚫고 또 뚫기: how far the next one looks for a target
const TR_RELAY_TIME := 0.9        # ... and how long it waits for one
const TR_RELAY_CANCEL := 0.44     # ... the fraction of the running one after which it may start
const TR_STAR := 0.90             # 표창: damage
const TR_STAR_GAP := 0.50         # ... seconds between two
const TR_STAR_REACH := 380.0
const TR_STAR_SPEED := 860.0
const TR_RECHARGE := 3.0          # 베고 바로 채우기: seconds per kill
const TR_SMOKE_R := 120.0         # 연막
const TR_SMOKE_STUN := 1.5
const TR_SMOKE_CD := 4.0
const TR_MEND := 0.002            # 표식 회복: share of max HP per pop ...
const TR_MEND_SEC := 0.004        # ... and at most this much in one second (and out of the life-steal budget of the round)
const STAR_POSE := 0.16           # the off hand's throw

const CINE_DUR := 1.8
const CINE_BEATS: Array[float] = [0.0, 0.25, 0.60, 0.78, 0.95, 1.10, 1.45]

const RUN_RATE := 1.85            # leg cycles faster than the default run: many small steps, eight a second

enum { SECTOR, CIRCLE, CAPSULE }

## Semitone ladder for the blink cuts (C5 D5 E5 G5 A5 C6 ...).
const TICK_PITCH: Array[float] = [1.0, 1.122, 1.26, 1.498, 1.682, 2.0, 2.245, 2.52, 2.997]
const BLINK_DY: Array[float] = [0.0, -14.0, 12.0, -8.0, 16.0, 0.0, -12.0, 10.0, 0.0]

# --- poses (built once) -------------------------------------------------------------------------------
static var ST: PackedFloat32Array = Rig.pose({
	"torso": 14, "head": -8, "armF": 35, "elbowF": 95, "weaponF": 145, "armB": 20, "elbowB": 120, "weaponB": 150,
	"legF": 34, "kneeF": 44, "legB": -22, "kneeB": 14,
}, Rig.STANCE)

# 1. 가로베기 — coil back, snap the blade across, let the arm carry through.
static var B1: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": -4, "head": 2, "armF": -60, "elbowF": 140, "weaponF": 175, "armB": 55, "elbowB": 70, "rootX": -3}},
	{"t": 0.17, "p": {"torso": -9, "head": 4, "armF": -78, "elbowF": 150, "weaponF": 183, "armB": 64, "elbowB": 56, "rootX": -5, "legF": 30, "kneeF": 48}},
	{"t": 0.26, "p": {"torso": 24, "head": -10, "armF": 98, "elbowF": 4, "weaponF": -6, "armB": -50, "elbowB": 30,
		"legF": 44, "kneeF": 50, "legB": -34, "kneeB": 2, "rootX": 12}, "e": "out_expo"},
	{"t": 0.50, "p": {"torso": 27, "head": -10, "armF": 120, "elbowF": 28, "weaponF": -84, "armB": -56, "elbowB": 26,
		"legF": 46, "kneeF": 52, "legB": -35, "kneeB": 2, "rootX": 12}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])

# 2. 올려베기 — sink low, then rip the blade up from the knee to above the head.
static var B2: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": 30, "head": -14, "armF": -6, "elbowF": 24, "weaponF": -40, "armB": 40, "elbowB": 80, "legF": 44, "kneeF": 66, "legB": -30, "kneeB": 30}},
	{"t": 0.20, "p": {"torso": 38, "head": -18, "armF": -18, "elbowF": 20, "weaponF": -42, "armB": 46, "elbowB": 80, "legF": 48, "kneeF": 76, "legB": -32, "kneeB": 38}},
	{"t": 0.30, "p": {"torso": -8, "head": 8, "armF": 165, "elbowF": 10, "weaponF": 8, "armB": -34, "elbowB": 30,
		"legF": 58, "kneeF": 84, "legB": -10, "kneeB": 4, "rootY": -12}, "e": "out_expo"},
	{"t": 0.52, "p": {"torso": -11, "head": 10, "armF": 178, "elbowF": 16, "weaponF": 24, "armB": -40, "elbowB": 26,
		"legF": 44, "kneeF": 62, "legB": -12, "kneeB": 6, "rootY": -6}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])

# 왼손 칼: the same two steps with a cut of the left hand after the first one. The right hand goes on as
# before; the body turns over and the back arm lashes across.
static var B1_LEFT: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": -4, "head": 2, "armF": -60, "elbowF": 140, "weaponF": 175, "armB": 55, "elbowB": 70, "weaponB": 150, "rootX": -3}},
	{"t": 0.17, "p": {"torso": -9, "head": 4, "armF": -78, "elbowF": 150, "weaponF": 183, "armB": 30, "elbowB": 100, "weaponB": 170, "rootX": -5, "legF": 30, "kneeF": 48}},
	{"t": 0.26, "p": {"torso": 20, "head": -10, "armF": 98, "elbowF": 4, "weaponF": -6, "armB": -72, "elbowB": 120, "weaponB": 178,
		"legF": 44, "kneeF": 50, "legB": -34, "kneeB": 2, "rootX": 12}, "e": "out_expo"},
	{"t": 0.36, "p": {"torso": 14, "head": -8, "armF": 118, "elbowF": 24, "weaponF": -70, "armB": -80, "elbowB": 130, "weaponB": 184, "rootX": 11}},
	{"t": 0.43, "p": {"torso": 32, "head": -14, "armF": -20, "elbowF": 60, "weaponF": 30, "armB": 100, "elbowB": 4, "weaponB": -6,
		"legF": 48, "kneeF": 54, "legB": -37, "kneeB": 2, "rootX": 16}, "e": "out_expo"},
	{"t": 0.60, "p": {"torso": 30, "head": -12, "armF": -34, "elbowF": 70, "weaponF": 60, "armB": 122, "elbowB": 26, "weaponB": -80,
		"legF": 48, "kneeF": 54, "legB": -36, "kneeB": 2, "rootX": 15}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
static var B2_LEFT: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": 30, "head": -14, "armF": -6, "elbowF": 24, "weaponF": -40, "armB": 40, "elbowB": 80, "weaponB": 150, "legF": 44, "kneeF": 66, "legB": -30, "kneeB": 30}},
	{"t": 0.20, "p": {"torso": 38, "head": -18, "armF": -18, "elbowF": 20, "weaponF": -42, "armB": 10, "elbowB": 60, "weaponB": 120, "legF": 48, "kneeF": 76, "legB": -32, "kneeB": 38}},
	{"t": 0.30, "p": {"torso": -8, "head": 8, "armF": 165, "elbowF": 10, "weaponF": 8, "armB": -30, "elbowB": 24, "weaponB": 10,
		"legF": 58, "kneeF": 84, "legB": -10, "kneeB": 4, "rootY": -12}, "e": "out_expo"},
	{"t": 0.37, "p": {"torso": -12, "head": 10, "armF": 176, "elbowF": 16, "weaponF": 24, "armB": -36, "elbowB": 18, "weaponB": 4,
		"legF": 48, "kneeF": 68, "legB": -12, "kneeB": 6, "rootY": -9}},
	{"t": 0.44, "p": {"torso": 14, "head": -4, "armF": 60, "elbowF": 80, "weaponF": 120, "armB": 150, "elbowB": 6, "weaponB": 4,
		"legF": 48, "kneeF": 56, "legB": -30, "kneeB": 2, "rootY": -8}, "e": "out_expo"},
	{"t": 0.60, "p": {"torso": 8, "head": 2, "armF": 40, "elbowF": 96, "weaponF": 140, "armB": 168, "elbowB": 14, "weaponB": 22,
		"legF": 42, "kneeF": 52, "legB": -26, "kneeB": 6, "rootY": -3}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])

# 3. 회전베기 — a tucked forward flip with the blade held out: the tip draws the ring.
static var _SPIN := {"torso": 35, "head": -10, "armF": 175, "elbowF": 0, "weaponF": 10, "armB": 40, "elbowB": 100,
	"legF": 75, "kneeF": 105, "legB": 55, "kneeB": 110, "air": 1}
static var B3: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": 26, "armF": 50, "elbowF": 110, "weaponF": 150, "legF": 44, "kneeF": 70, "legB": -30, "kneeB": 34}},
	{"t": 0.12, "p": {"torso": 30, "armF": 60, "elbowF": 110, "weaponF": 120, "armB": 30, "elbowB": 90, "legF": 48, "kneeF": 80, "legB": -32, "kneeB": 40}},
	{"t": 0.17, "p": _SPIN.merged({"rot": 36, "rootY": -10})},
	{"t": 0.37, "p": _SPIN.merged({"rot": 180, "rootY": -30})},
	{"t": 0.58, "p": _SPIN.merged({"rot": 331, "rootY": -8})},
	{"t": 0.64, "p": {"torso": 32, "head": -12, "armF": 70, "elbowF": 30, "weaponF": 60, "legF": 48, "kneeF": 80, "legB": -32, "kneeB": 44, "rot": 360}},
	{"t": 0.78, "p": {"torso": 24, "head": -10, "armF": 60, "elbowF": 50, "weaponF": 100, "legF": 42, "kneeF": 62, "legB": -28, "kneeB": 30, "rot": 360}},
	{"t": 1.0, "p": {"rot": 360}, "e": "in_out_quad"},
])

# 4. 일섬 — hand on the hilt in a deep crouch, vanish, reappear past the target in a long lunge.
static var _B4_HOLD := {"torso": 30, "head": -18, "armF": 140, "elbowF": 0, "weaponF": 0, "armB": -60, "elbowB": 20,
	"legF": 58, "kneeF": 62, "legB": -44, "kneeB": 0}
static var B4_HOLD: PackedFloat32Array = Rig.pose(_B4_HOLD, ST)
static var B4: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": 40, "head": -28, "armF": -22, "elbowF": 72, "weaponF": 240, "armB": 30, "elbowB": 60, "legF": 46, "kneeF": 64, "legB": -40, "kneeB": 24}},
	{"t": 0.17, "p": {"torso": 52, "head": -35, "armF": -34, "elbowF": 80, "weaponF": 240, "armB": 36, "elbowB": 50, "legF": 50, "kneeF": 70, "legB": -45, "kneeB": 25}, "e": "out_quad"},
	{"t": 0.21, "p": _B4_HOLD},
	{"t": 0.62, "p": {"torso": 28, "head": -16, "armF": 136, "elbowF": 2, "weaponF": 2, "armB": -58, "elbowB": 22, "legF": 56, "kneeF": 60, "legB": -43, "kneeB": 0}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])

# 그림자 난무: seal crouch, three cut silhouettes (strike frame -> follow-through), the sheathe.
static var SEAL: PackedFloat32Array = Rig.pose({"torso": 22, "head": -12, "armF": -20, "elbowF": 70, "weaponF": 150, "armB": 42, "elbowB": 112,
	"legF": 44, "kneeF": 74, "legB": -30, "kneeB": 40}, ST)
static var CUT_A: Array = [
	Rig.pose({"torso": 26, "head": -10, "armF": 98, "elbowF": 4, "weaponF": -6, "armB": -55, "elbowB": 30, "legF": 48, "kneeF": 52, "legB": -36, "kneeB": 2}, ST),
	Rig.pose({"torso": -6, "head": 6, "armF": 140, "elbowF": 10, "weaponF": -30, "armB": -34, "elbowB": 30, "legF": 56, "kneeF": 80, "legB": -10, "kneeB": 4, "rootY": -10}, ST),
	Rig.pose({"torso": 42, "head": -20, "armF": 58, "elbowF": 14, "weaponF": 30, "armB": -70, "elbowB": 20, "legF": 54, "kneeF": 64, "legB": -40, "kneeB": 6}, ST),
]
static var CUT_B: Array = [
	Rig.pose({"torso": 30, "head": -10, "armF": 120, "elbowF": 28, "weaponF": -84, "armB": -60, "elbowB": 26, "legF": 50, "kneeF": 54, "legB": -37, "kneeB": 2}, ST),
	Rig.pose({"torso": -11, "head": 10, "armF": 178, "elbowF": 16, "weaponF": 24, "armB": -40, "elbowB": 26, "legF": 44, "kneeF": 62, "legB": -12, "kneeB": 6, "rootY": -6}, ST),
	Rig.pose({"torso": 46, "head": -22, "armF": 24, "elbowF": 10, "weaponF": 20, "armB": -76, "elbowB": 18, "legF": 56, "kneeF": 68, "legB": -41, "kneeB": 6}, ST),
]
static var SHEATHE: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": 2, "head": -4, "armF": 150, "elbowF": 100, "weaponF": 95, "armB": -6, "elbowB": 24, "legF": 12, "kneeF": 10, "legB": -10, "kneeB": 8}},
	{"t": 0.55, "p": {"torso": -2, "head": 4, "armF": 186, "elbowF": 118, "weaponF": 40, "armB": -8, "elbowB": 22, "legF": 10, "kneeF": 8, "legB": -10, "kneeB": 8}, "e": "in_out_quad"},
	{"t": 0.63, "p": {"torso": -3, "head": 8, "armF": 200, "elbowF": 120, "weaponF": 25, "armB": -8, "elbowB": 22, "legF": 10, "kneeF": 8, "legB": -10, "kneeB": 8}, "e": "out_expo"},
	{"t": 0.86, "p": {"torso": -3, "head": 8, "armF": 200, "elbowF": 120, "weaponF": 25, "armB": -8, "elbowB": 22, "legF": 10, "kneeF": 8, "legB": -10, "kneeB": 8}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
# The skill's stand-in when nobody is in reach: a low dashing cut.
static var DASHCUT: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": 46, "head": -30, "armF": -50, "elbowF": 100, "weaponF": 170, "legF": 48, "kneeF": 68, "legB": -42, "kneeB": 24}},
	{"t": 0.30, "p": {"torso": 54, "head": -34, "armF": 60, "elbowF": 20, "weaponF": 30, "armB": -76, "elbowB": 12, "legF": 60, "kneeF": 68, "legB": -44, "kneeB": 2}, "e": "out_expo"},
	{"t": 0.70, "p": {"torso": 36, "head": -20, "armF": 132, "elbowF": 4, "weaponF": 6, "armB": -60, "elbowB": 20, "legF": 56, "kneeF": 60, "legB": -43, "kneeB": 0}, "e": "out_cubic"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
# Legacy skill: a fixed slash pose on whatever rig the main job has.
static var SUB_POSE: PackedFloat32Array = Rig.pose({"torso": 30, "head": -12, "armF": 120, "elbowF": 0, "weaponF": 0, "armB": -50, "elbowB": 30,
	"legF": 46, "kneeF": 50, "legB": -34, "kneeB": 2}, Rig.STANCE)

# The win gesture: he stands up out of the crouch, the blade goes home over his shoulder without a hurry, his
# head goes down with it — and clicks. The off hand never leaves its sign in front of the chest.
const W_MOUTH := 0.22            # the point is at the sheath's mouth ...
const W_CLICK := 0.49            # ... and the guard on it
static var C_WIN: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {}},
	{"t": 0.07, "p": {"torso": 19, "head": -10, "armF": 48, "elbowF": 64, "weaponF": 163, "armB": 14, "elbowB": 122, "legF": 38, "kneeF": 52, "legB": -24, "kneeB": 20}, "e": "out_quad"},
	# (the blade lies back over his head while the hand goes up: it never crosses the face)
	{"t": 0.145, "p": {"torso": 4, "spine": 0, "head": -6, "armF": 156, "elbowF": 8, "weaponF": 84, "armB": 18, "elbowB": 116, "legF": 20, "kneeF": 22, "legB": -14, "kneeB": 8}, "e": "in_quad"},
	{"t": W_MOUTH, "p": {"torso": -3, "spine": -4, "head": -2, "armF": 212, "elbowF": 10, "weaponF": 118, "armB": 22, "elbowB": 112, "legF": 9, "kneeF": 4, "legB": -9, "kneeB": 3}, "e": "out_quad"},
	{"t": 0.34, "p": {"torso": 1, "spine": 2, "head": 16, "armF": 206, "elbowF": 58, "weaponF": 104, "armB": 23, "elbowB": 112, "legF": 8, "kneeF": 3, "legB": -8, "kneeB": 3}, "e": "in_out_sine"},
	{"t": W_CLICK - 0.035, "p": {"torso": 3, "spine": 5, "head": 25, "armF": 194, "elbowF": 126, "weaponF": 28, "armB": 24, "elbowB": 112, "legF": 7, "kneeF": 3, "legB": -8, "kneeB": 3}, "e": "out_quad"},
	{"t": W_CLICK, "p": {"torso": 7, "spine": 8, "head": 31, "armF": 190, "elbowF": 146, "weaponF": 11, "armB": 26, "elbowB": 112, "legF": 7, "kneeF": 6, "legB": -8, "kneeB": 6, "squash": -0.04}, "e": "in_quad"},
	{"t": 0.57, "p": {"torso": 4, "spine": 7, "head": 27, "armF": 192, "elbowF": 144, "weaponF": 11, "armB": 25, "elbowB": 112, "legF": 7, "kneeF": 3, "legB": -8, "kneeB": 3, "squash": 0.0}, "e": "out_quad"},
	{"t": 0.80, "hold": true, "p": {"head": 29}},
	{"t": 0.90, "p": {"torso": 6, "spine": 2, "head": 0, "armF": 164, "elbowF": 20, "weaponF": 60, "armB": 20, "elbowB": 116, "legF": 20, "kneeF": 20, "legB": -15, "kneeB": 8}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "out_quad"},
])

# HOW HE MOVES (Job.moves): a thrown knife. He is off before you see him go, lies on the air with his arms left
# behind, and when he stops he slides, one hand down on the floor.
# (The blade lies back along his way in all of it. Its angle is counted on past 360, so that a blend from the stance
# never turns it round through the floor.)
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 13, "spine": 12, "head": -10, "armF": 96, "elbowF": 44, "weaponF": -186, "armB": 84, "elbowB": 40, "rootY": 9, "squash": -0.1}},
	{"t": 0.3, "p": {"torso": 15, "spine": -4, "head": -4, "armF": 60, "elbowF": 26, "weaponF": -138, "armB": 44, "elbowB": 20, "rootY": 5, "squash": 0.07}, "e": "out_quad"},
	{"t": 0.62, "p": {"torso": 3, "spine": -4, "head": 2, "armF": -13, "elbowF": 0, "weaponF": 12, "armB": -9, "elbowB": 0, "rootY": -1, "squash": 0.02}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armB": 0.05}})
# (over the crouch: chest down, the front leg out along the floor, the back hand on it, the blade up behind)
static var _SLIDE := {"torso": 43, "spine": 20, "head": -36, "armF": -148, "elbowF": -80, "weaponF": 232, "armB": -24, "elbowB": -112,
	"legF": 12, "kneeF": -34, "rootX": -11, "rootY": 16}
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": _SLIDE.merged({"torso": 30, "armF": -118, "armB": -40, "rootX": -19, "rootY": 13, "squash": -0.07}, true)},
	{"t": 0.17, "p": _SLIDE.merged({"torso": 45, "rootX": -14, "rootY": 18}, true), "e": "out_quad"},
	{"t": 0.46, "p": _SLIDE.merged({"torso": 45, "head": -42, "armF": -156, "armB": -30, "rootX": -3, "rootY": 16}, true), "e": "out_quad"},
	{"t": 0.68, "p": {"torso": -9, "spine": -8, "head": 6, "armF": 22, "elbowF": 10, "weaponF": 14, "armB": 9, "elbowB": 6, "rootX": 3, "rootY": -3, "squash": 0.05}, "e": "in_out_quad"},
	{"t": 0.84, "p": {"torso": 3, "spine": 2, "head": -2, "armF": -5, "weaponF": -5, "rootY": 1.5}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armF": 0.03, "head": 0.02}})
# (a whip: the hips are round, the chest follows, the arms come round last and too far)
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -44, "spine": -34, "head": 36, "armF": 128, "elbowF": 26, "weaponF": -186, "armB": 150, "elbowB": 44, "twist": 5, "rootY": 9, "squash": -0.08}},
	{"t": 0.3, "p": {"torso": 8, "spine": -14, "head": 14, "armF": 84, "elbowF": 40, "weaponF": -164, "armB": 62, "elbowB": 30, "twist": -3, "rootY": 7}, "e": "out_quad"},
	{"t": 0.62, "p": {"torso": 9, "spine": 14, "head": -8, "armF": -24, "elbowF": -4, "weaponF": 16, "armB": -32, "elbowB": -4, "rootY": 1, "squash": 0.04}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "out_quad"},
], {"lag": {"head": 0.03}})
# (light: a blow throws him, he folds round it and comes down on hand and toes, ready)
static var _DOWN := {"torso": 63, "spine": 22, "head": -42, "armF": -112, "elbowF": 18, "weaponF": 372, "armB": -34, "elbowB": 78, "weaponB": 120,
	"legF": 78, "kneeF": 116, "legB": -52, "kneeB": 22}
static var M_HURT_B: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": -24, "spine": 34, "head": 26, "armF": 96, "elbowF": 20, "weaponF": 60, "armB": 78, "elbowB": 14, "legF": 58, "kneeF": 30, "legB": -8, "kneeB": 26, "rootX": -7, "squash": -0.08}},
	{"t": 0.26, "p": {"torso": -38, "spine": 12, "head": 14, "armF": 118, "elbowF": 34, "weaponF": 90, "armB": 104, "elbowB": 26, "legF": 66, "kneeF": 58, "legB": -14, "kneeB": 40, "rootX": -13}, "e": "out_quad"},
	{"t": 0.58, "p": _DOWN.merged({"rootX": -6, "squash": -0.08}, true), "e": "in_out_quad"},
	{"t": 0.8, "p": _DOWN.merged({"torso": 57, "rootX": -3}, true), "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "out_back"},
], {"lag": {"head": 0.03}})
static var M_HURT_F: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {"torso": 34, "spine": -36, "head": -24, "armF": -58, "elbowF": 24, "weaponF": 330, "armB": -82, "elbowB": 18, "legF": 40, "kneeF": 66, "legB": -30, "kneeB": 6, "rootX": 7, "squash": -0.06}},
	{"t": 0.3, "p": {"torso": 66, "spine": 8, "head": -26, "armF": -96, "elbowF": 30, "weaponF": 356, "armB": 34, "elbowB": 10, "legF": 62, "kneeF": 74, "legB": -40, "kneeB": 10, "rootX": 13}, "e": "out_quad"},
	{"t": 0.56, "p": _DOWN.merged({"rootX": 9, "squash": -0.08}, true), "e": "in_out_quad"},
	{"t": 0.8, "p": _DOWN.merged({"torso": 57, "rootX": 4}, true), "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "out_back"},
], {"lag": {"head": 0.03}})

# The opening: he is already there, flat on the floor in his own shadow, the blade out behind him. His head comes up, he
# sinks once more — and stands, cutting the air from his hip to over his eyes; the blade turns over in his fingers.
const OP_CUT := 0.45
static var _LAIR := {"torso": 67, "spine": 22, "head": -12, "armF": -122, "elbowF": 14, "weaponF": 374, "armB": -36, "elbowB": 80, "legF": 80, "kneeF": 110, "legB": -58, "kneeB": 8}
static var C_OPEN: Array = Rig.clip(ST, [
	{"t": 0.0, "p": _LAIR},
	{"t": 0.1, "p": _LAIR.merged({"torso": 66}, true)},
	{"t": 0.22, "p": _LAIR.merged({"torso": 61, "spine": 10, "head": -44}, true), "e": "in_out_sine"},
	{"t": 0.3, "hold": true, "p": {"head": -46}},
	{"t": 0.38, "p": _LAIR.merged({"torso": 70, "spine": 26, "head": -42, "armF": -142, "elbowF": 6, "armB": -46, "elbowB": 100, "kneeF": 118, "squash": -0.05}, true), "e": "in_out_quad"},
	{"t": 0.42, "p": {"torso": 34, "spine": 10, "head": -20, "armF": -48, "elbowF": 104, "weaponF": 306, "armB": -20, "elbowB": 30, "legF": 60, "kneeF": 66, "legB": -46, "kneeB": 4, "rootX": 5}, "e": "in_quad"},
	{"t": OP_CUT, "p": {"torso": -2, "spine": -10, "head": 2, "armF": 112, "elbowF": 6, "weaponF": 372, "armB": -64, "elbowB": 26, "legF": 40, "kneeF": 30, "legB": -36, "kneeB": 4, "rootX": 6, "squash": 0.08, "strAF": 0.12}, "smear": 1},
	{"t": 0.52, "p": {"torso": -7, "spine": -12, "head": 6, "armF": 138, "elbowF": 10, "weaponF": 396, "armB": -76, "elbowB": 22, "legF": 40, "kneeF": 32, "legB": -36, "kneeB": 4, "rootX": 6, "squash": 0.02}, "e": "out_quad"},
	{"t": 0.7, "p": {"torso": 11, "spine": 2, "head": -6, "armF": 58, "elbowF": 78, "weaponF": 268, "armB": 34, "elbowB": 112, "legF": 36, "kneeF": 42, "legB": -26, "kneeB": 12, "rootX": 2}, "e": "in_out_quad"},
	{"t": 0.82, "p": {"torso": 19, "spine": 6, "head": -11, "armF": 30, "elbowF": 100, "weaponF": 128, "armB": 14, "elbowB": 126, "legF": 38, "kneeF": 52, "legB": -24, "kneeB": 20}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])

# Awakening: kneel in the seal -> rise -> the shadow slams in -> blades crossed -> snapped apart.
static var _KNEEL := {"torso": 26, "head": -16, "armF": 6, "elbowF": 40, "weaponF": 150, "armB": 46, "elbowB": 112, "legF": 80, "kneeF": 100, "legB": 10, "kneeB": 110}
static var _CROSS := {"torso": 6, "head": -6, "armF": 58, "elbowF": 78, "weaponF": 36, "armB": 78, "elbowB": 66, "weaponB": 62, "legF": 24, "kneeF": 26, "legB": -20, "kneeB": 12}
static var _SNAP := {"torso": -6, "head": 4, "armF": 104, "elbowF": 6, "weaponF": 18, "armB": -72, "elbowB": 10, "weaponB": 10, "legF": 36, "kneeF": 34, "legB": -32, "kneeB": 6}
static var CINE: Array = Rig.clip(ST, [
	{"t": 0.0, "p": {}},
	{"t": 0.139, "p": _KNEEL, "e": "in_out_quad"},
	{"t": 0.333, "p": _KNEEL.merged({"head": -22, "torso": 30}, true)},
	{"t": 0.50, "p": {"torso": 2, "head": 6, "armF": 18, "elbowF": 12, "weaponF": 150, "armB": -14, "elbowB": 16, "legF": 12, "kneeF": 10, "legB": -10, "kneeB": 8}, "e": "in_out_cubic"},
	{"t": 0.528, "p": {"torso": 2, "head": 6, "armF": 18, "elbowF": 12, "weaponF": 150, "armB": -14, "elbowB": 16, "legF": 12, "kneeF": 10, "legB": -10, "kneeB": 8}},
	{"t": 0.55, "p": {"torso": -14, "head": 18, "armF": -34, "elbowF": 24, "weaponF": 120, "armB": -44, "elbowB": 22, "legF": 20, "kneeF": 14, "legB": -18, "kneeB": 8}, "e": "out_expo"},
	{"t": 0.589, "p": _CROSS, "e": "out_cubic"},
	{"t": 0.611, "p": _CROSS},
	{"t": 0.65, "p": _SNAP, "e": "out_expo"},
	{"t": 0.806, "p": _SNAP.merged({"torso": -3, "armF": 100, "armB": -68}, true)},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
static var LOOM: PackedFloat32Array = Rig.pose({"torso": 8, "head": -10, "armF": 44, "elbowF": 30, "weaponF": 20, "armB": -40, "elbowB": 30, "weaponB": 20,
	"legF": 16, "kneeF": 12, "legB": -14, "kneeB": 8}, Rig.STANCE)

# --- state ---------------------------------------------------------------------------------------------
var _p: Player = null                 # the player this instance is equipped on (main job or legacy)
var _ambush_until: float = 0.0
var _ambush_by: StringName = Tally.BASIC   # whose crits they are (Tally): his own blows', or 연막's
var _ambush_swing: int = -1           # the swing that spent 기습: all of its targets crit
var _refund_left: float = REFUND_CAP  # awakened: skill-cooldown refund left for this cast

# skill / legacy skill (one instance only ever runs one of them)
var _sk_origin: Vector2 = Vector2.ZERO
var _sk_pool: float = SK_POOL
var _sk_gap: float = SK_GAP
var _sk_ents: Array = []              # [{"id": enemy instance id, "n": cuts, "pos": last seen position}]
var _sk_i: int = -1                   # index of the last blink, -1 before the first
var _sk_blink_t: float = 0.0          # action time of the last blink
var _sk_side: float = 1.0
var _sk_last: Vector2 = Vector2.ZERO  # position of the last target
var _sk_over: bool = false            # no more blinks
var _sk_sheathed: bool = false
var _sk_miss: bool = false            # cast with nobody in reach (short cooldown)
var _sk_pin: Dictionary = {"boom": -1.0}   # shared with this cast's pinned cut lines (LOOK)
var _dc_from: Vector2 = Vector2.ZERO
var _sub_face: int = 1

# job-only augments
var _relay_until: float = -1.0        # 뚫고 또 뚫기: the next basic is one more dash cut until this time
var _engage0: float = 0.0             # ... and the engage range to go back to
var _star_at: float = 0.0             # 표창: world time of the next one
var _star_t: float = -9.0             # ... and of the last one (the hand)
var _smoke_at: float = 0.0            # 연막: world time it is ready again
var _mend_sec: int = -1               # 표식 회복: the second being counted ...
var _mend_n: float = 0.0              # ... and what it has given back (share of max HP)

# legacy
var _leg_swing: int = -1
var _leg_seen: Dictionary = {}
var _leg_icd: float = 0.0
var _leg_arm_at: float = -1.0     # world time the legacy 기습 arms itself again (< 0: armed, waiting to be spent)

# awakening cinematic
var _cine_t0: float = -1.0
var _cine_i: int = 0


func _init() -> void:
	id = &"ninja"
	own_face = true                   # under the wrap (draw_front)
	name = "닌자"
	title = "날쌘 칼잡이"
	tags = "근접 / 빠름 / 치명타"
	tagline = "빠르게 베고, 표식을 터뜨린다."
	glyph = "닌"
	base_stats = {"max_hp": 86.0, "atk": 7.6, "aspd": 1.15, "move": 280.0, "def": 0.0, "crit": 0.15, "crit_dmg": 1.5}
	skill_label = "그림자 베기"
	skill_icon = &"ninja_flurry"
	skill_cd = 8.0
	combo_len = 4
	aim_range = ISSEN_RANGE
	stance = ST
	run_style = Rig.run_style({"cycle_px": TAU / (Player.RUN_PHASE_PER_PX * RUN_RATE), "lean": 64.0, "arm_swing": 4.0, "arm_f": -84.0, "arm_b": -97.0, "elbow": 6.0,
		"knee": 34.0, "bob": 0.7, "sink": 8.0, "spine": 14.0, "twist": 1.0, "sq": 0.0})
	moves = {&"start": [M_START, 0.19], &"stop": [M_STOP, 0.46], &"turn": [M_TURN, 0.25], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.95, "accel": 1.6, "stop": 1.6}
	awake_gain = {"max_hp": 28.0, "atk": 0.20, "aspd": 0.10, "crit": 0.10, "move": 0.08}
	awaken_name = "그림자 닌자"
	awaken_title = "닌자 각성"
	awaken_tagline = "칼을 두 자루 든다. 그림자가 한 번 더 벤다."
	_look_init()


# what a run that is left and taken up again has to go on with
const KEPT: Array[StringName] = [&"_ambush_swing", &"_refund_left", &"_mend_n", &"_mend_sec"]
const KEPT_T: Array[StringName] = [&"_ambush_until", &"_relay_until", &"_star_at", &"_smoke_at"]


func equip(p: Player) -> void:
	_p = p
	_look_setup()
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.on(&"basic_hit", _on_basic_hit, &"job")
	p.keep(&"ninja", func() -> Dictionary: return FightSave.take(self, KEPT, KEPT_T), func(d: Dictionary) -> void:
		var relay := _relay_until
		FightSave.give(d, self, KEPT, KEPT_T)
		if relay < 0.0 and _relay_until >= 0.0:      # 뚫고 또 뚫기 was on: he looks as far for it again
			_engage0 = engage_range
			engage_range = maxf(_engage0, TR_RELAY_REACH))


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("칼로 네 번 베기", "두 번 베고, 뛰어 돌며 두 번 베고, 적을 뚫고 지나가며 벤다. 뚫은 다음 평타는 치명타다.",
			[["첫째", B_MULT[0], "b1"], ["둘째", B_MULT[1], "b2"], ["돌며 베기", pct(B_MULT[2]) + " × 2", "b3"], ["뚫고 베기", B_MULT[3], "b4"]],
			[["뚫고 가는 거리", share(ISSEN_CAP)], ["뚫는 순간 무적", sec(ISSEN_IFRAMES)]]),
		fact("특성", "표식", "평타가 적에게 표식을 새긴다. 치명타는 한 번에 2개다. 다 모이면 터져서 둘레의 적도 다친다.",
			[["터지는 표식", "%d개" % MARK_NEED, "t_marks"], ["터지는 피해", pct(POP_MULT), "t_pop"], ["둘레의 적", pct(POP_MULT * POP_NEAR)], ["터지는 넓이", share(POP_R)], ["표식이 남는 시간", sec(MARK_DUR)]]),
		fact("스킬", skill_label, "사라져서 가까운 적들을 차례로 베고, 끝에 벤 만큼 한꺼번에 터뜨린다. 그동안 맞지 않는다.",
			[["혼자 있는 적에게", "%s × 6 + %s × 6" % [pct(SK_CUT), pct(SK_BOOM_PER_CUT)], "skill"], ["쿨타임", sec(skill_cd), "cd"], ["무적", sec(SK_DUR), "inv"], ["찾는 거리", share(SK_POOL)], ["벨 적이 없었으면", "쿨타임 " + sec(SK_CD_MISS)]]),
		fact("각성", awaken_name, "평타마다 그림자가 따라 벤다. 스킬이 아홉 번 베고, 끝나면 발이 빨라진다.",
			gain_nums(awake_gain, awake_heal) + [["그림자의 피해", "평타의 " + pct(ECHO_MULT)], ["스킬, 혼자 있는 적", "%s × 9 + %s × 9" % [pct(SK_CUT), pct(SK_BOOM_PER_CUT)], "a_skill"],
			["스킬 뒤 이동 속도", "+%s, %s" % [pct(AWAKE_RUSH), sec(AWAKE_RUSH_TIME)]], ["평타로 터진 표식마다", "쿨타임 -%s (최대 %s)" % [sec(REFUND_STEP), sec(REFUND_CAP)]]]),
		fact("강점", "", "발이 가장 빠르고 치명타가 잦다. 스킬을 쓰는 동안에는 아무것도 맞지 않는다."),
		fact("약점", "", "체력이 가장 낮다. 칼이 짧아 붙어야 하는데, 몇 대만 맞아도 쓰러진다."),
	]


func card_lines() -> Array[String]:
	return ["표식 %s개면 터진다. 치명타는 2개씩 새긴다" % str(MARK_NEED), "네 번째 평타는 뚫고 지나가고 다음은 치명타", "스킬 · 그림자 베기: 여섯 번 베고 모두 터뜨린다"]


func awaken_lines() -> Array[String]:
	return ["평타마다 그림자가 한 번 더 벤다. %s" % pct(ECHO_MULT), "스킬이 아홉 번 베고, 끝나면 %s간 이동 +%s" % [sec(AWAKE_RUSH_TIME), pct(AWAKE_RUSH)], "평타로 터진 표식마다 스킬 쿨타임 -%s(최대 -%s)" % [sec(REFUND_STEP), sec(REFUND_CAP)]]


func win_clip() -> Dictionary:
	return win(&"ninja_win", C_WIN, 0.76, [W_CLICK, 0.80], {"events": [{"t": W_CLICK, "fn": _win_click}]})


func open_clip() -> Dictionary:
	return open_move(&"ninja_open", C_OPEN, 0.92, {"events": [{"t": 0.0, "fn": _open_shadow}, {"t": OP_CUT - 0.05, "fn": _open_cut}]})


func _open_shadow(p: Player) -> void:
	G.fx.play(A_POOL, p.position, Vector2.RIGHT, 46.0, 0.36, {"under": true, "from": 1, "hand": 0})


func _open_cut(_pl: Player) -> void:
	Sfx.play(&"dash", 0.22, 1.35)


func _win_click(_pl: Player) -> void:
	Sfx.play(&"sheathe", 0.5, 1.15)


func idle_pose(_pl: Player, out: PackedFloat32Array, time: float) -> void:
	if _cine_t0 >= 0.0:
		Rig.sample(CINE, (G.t - _cine_t0) / CINE_DUR, out)
		return
	Rig.idle(out, stance, time)
	# every few seconds the blade turns over in his fingers, lies the other way for a moment and snaps back
	var u := fposmod(time + 2.9, 4.3) / 0.95
	if u < 1.0:
		var over := smoothstep(0.0, 0.2, u) - smoothstep(0.62, 0.78, u)
		out[Rig.WEAPON_F] -= 128.0 * over + 14.0 * sin(clampf((u - 0.78) / 0.22, 0.0, 1.0) * PI)
		out[Rig.ARM_F] += 12.0 * over
		out[Rig.ELBOW_F] -= 24.0 * over
		out[Rig.HEAD] -= 13.0 * over
		out[Rig.TORSO] += 3.0 * over
	_left_hand(out, 88.0)
	_star_hand(out)


## Chest on the air, his arms left behind him, the blade lying in the wind of it: only the feet are busy.
func run_pose(_pl: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase * RUN_RATE, run_style)
	var s := sin(phase * RUN_RATE - 0.8)
	out[Rig.HEAD] -= 20.0                               # he looks where he is going
	out[Rig.WEAPON_F] = 374.0 + 5.0 * s
	out[Rig.WEAPON_B] = 14.0
	out[Rig.ELBOW_F] += 4.0 * s
	_left_hand(out, 0.0)       # (running, the arm is back there already)
	_star_hand(out)


## 왼손 칼: the back arm hangs open behind him, its blade clear of the body — two blades, also at rest.
func _left_hand(out: PackedFloat32Array, back: float) -> void:
	if not has_trait(&"left"):
		return
	out[Rig.ARM_B] -= back
	out[Rig.ELBOW_B] = maxf(out[Rig.ELBOW_B] - 100.0, 10.0)
	out[Rig.WEAPON_B] = 6.0


## 표창: the off hand flicks forward as a star leaves it, and falls back.
func _star_hand(out: PackedFloat32Array) -> void:
	var k := 1.0 - (G.t - _star_t) / STAR_POSE
	if k <= 0.0 or k > 1.0:
		return
	k = minf(k * 1.6, 1.0)
	out[Rig.ARM_B] = lerpf(out[Rig.ARM_B], 104.0, k)
	out[Rig.ELBOW_B] = lerpf(out[Rig.ELBOW_B], 4.0, k)


func update(p: Player, dt: float) -> void:
	if _cine_t0 >= 0.0:
		_cine_tick(p)
	if p.acting() and _act_id(p) == &"ninja_skill":
		p.cloaked = _blink_hidden(p)
	if _relay_until >= 0.0:
		if G.t > _relay_until:
			_relay_off()
		else:
			p.combo_reset_at = maxf(p.combo_reset_at, _relay_until)      # (the string would start over before that)
	if has_trait(&"star"):
		_star_tick(p)
	_look_tick(p, dt)


## An enemy by instance id, or null once it is gone. Deferred calls and effects keep ids, never
## the objects (a lambda whose captured enemy was freed is an engine error).
static func _enemy(iid: int) -> Enemy:
	var e := instance_from_id(iid) as Enemy
	if e != null and e.is_queued_for_deletion():
		return null
	return e


static func _act_id(p: Player) -> StringName:
	if not p.acting():
		return &""
	var aid: StringName = p.act.get("id", &"")
	return aid


# --- 표식 ------------------------------------------------------------------------------------------------

func _on_basic_hit(h: Hit, e: Enemy) -> void:
	_mark_apply(_p, h, e, POP_MULT, POP_R_AWAKE if awakened else POP_R, true)


## One 표식 application: +1 (crit +2). At three: take three, pop 0.10 s later where the enemy is then.
func _mark_apply(p: Player, h: Hit, e: Enemy, mult: float, r: float, refunds: bool) -> void:
	_mark_add(p, e, 2 if h.crit else 1, mult, r, refunds)


func _mark_add(p: Player, e: Enemy, by: int, mult: float, r: float, refunds: bool) -> void:
	var need := TR_QUICK if has_trait(&"quick") else MARK_NEED
	var n := e.add_stack(MARK, by, MARK_MAX, MARK_DUR)
	if n < need:
		return
	e.take_stack(MARK, need)
	var at := e.position
	var eid := e.get_instance_id()
	p.world.defer(POP_DELAY, func() -> void: _mark_pop(p, _enemy(eid), at, mult, r, refunds))


## 표식 폭발: a proc — it fires "hit" only, never applies 표식, never triggers itself.
func _mark_pop(p: Player, e: Enemy, at: Vector2, mult: float, r: float, refunds: bool) -> void:
	if p.dead:
		return
	var c := at
	if e != null and not e.dead:
		c = e.position
	var rr := r * p.area()
	var h := Hit.make(&"proc", mult, &"proc").with_knock(0.0, POP_LAUNCH).with_origin(c).with_tag(&"ninja_pop")
	h.melee = false
	var near := p.world.enemies_in_circle(c, rr)
	var n := 0
	if near.has(e):
		near.erase(e)
		n = p.world.strike_list([e] as Array[Enemy], h)
	h.mult *= POP_NEAR
	n += p.world.strike_list(near, h)
	Sfx.play(&"mark_pop", 0.8)
	_fx_mark_pop(c, rr, n, e if (e != null and not e.dead) else null)
	if n > 0 and has_trait(&"mend"):
		_mend(p)
	# awakened: a pop caused by a basic or 잔영 hit takes 0.15 s off the skill, at most REFUND_CAP per cast
	if refunds and awakened and _refund_left > 0.0 and not p.cd_skill.ready():
		var cut := minf(REFUND_STEP, _refund_left)
		_refund_left -= cut
		p.cd_skill.refund(cut)
		_fx_refund(p)


## 표식 회복: a pop that struck somebody gives a little health back, up to a cap per second.
func _mend(p: Player) -> void:
	var sec := int(G.t)
	if sec != _mend_sec:
		_mend_sec = sec
		_mend_n = 0.0
	var give := minf(TR_MEND, TR_MEND_SEC - _mend_n)
	if give <= 0.0001 or p.hp >= p.max_hp:
		return
	_mend_n += give
	if p.leech(p.max_hp * give) > 0.0:
		_fx_mend(p)


# --- 기습 ------------------------------------------------------------------------------------------------

func _grant_ambush(p: Player, by: StringName = Tally.BASIC) -> void:
	_ambush_by = by
	_ambush_until = G.t + AMBUSH_DUR
	p.set_buff(&"ambush", "습", AMBUSH_DUR)
	_fx_ambush_ready(p)


## The next basic strike that connects crits on every enemy it hits, then the buff is spent.
## 잔영 repeats neither use it nor spend it.
func _on_pre_hit(h: Hit, e: Enemy) -> void:
	if h.src != &"basic" or h.echo:
		return
	if G.t < _ambush_until:
		_ambush_until = 0.0
		_ambush_swing = h.swing_id
		_p.clear_buff(&"ambush")
		_fx_ambush_hit(e.chest())
	if h.swing_id == _ambush_swing:
		h.force_crit = true
		Tally.forced(h, _ambush_by)


# --- 평타 ------------------------------------------------------------------------------------------------

func basic(_pl: Player, idx: int) -> Dictionary:
	_relay_off()
	var left := has_trait(&"left")
	match idx:
		0:
			return {
				"id": &"ninja_b1", "kind": &"basic", "dur": 0.46, "aspd": true, "clip": B1_LEFT if left else B1, "move": 0.25,
				"cancel": 0.65, "dash_cancel": false, "strike_t": 0.20, "aim_pose": 0.6,
				"lunge": {"from": 0.10, "to": 0.26, "dist": 20.0, "stop": 36.0},
				"events": [{"t": 0.20, "fn": _b1_hit}, {"t": TR_LEFT_T, "fn": _left_hit.bind(0)}] if left else [{"t": 0.20, "fn": _b1_hit}],
			}
		1:
			return {
				"id": &"ninja_b2", "kind": &"basic", "dur": 0.46, "aspd": true, "clip": B2_LEFT if left else B2, "move": 0.25,
				"cancel": 0.65, "dash_cancel": false, "strike_t": 0.22, "aim_pose": 0.5,
				"lunge": {"from": 0.12, "to": 0.28, "dist": 16.0, "stop": 36.0},
				"events": [{"t": 0.22, "fn": _b2_hit}, {"t": TR_LEFT_T, "fn": _left_hit.bind(1)}] if left else [{"t": 0.22, "fn": _b2_hit}],
			}
		2:
			return {
				"id": &"ninja_b3", "kind": &"basic", "dur": 0.56, "aspd": true, "pose_fn": _b3_pose, "move": 0.25,
				"cancel": 0.75, "dash_cancel": false, "strike_t": 0.25, "aim_pose": 0.0,
				"lunge": {"from": 0.12, "to": 0.50, "dist": 30.0, "stop": 30.0},
				"events": [{"t": 0.25, "fn": _b3_hit.bind(0)}, {"t": 0.50, "fn": _b3_hit.bind(1)}, {"t": 0.64, "fn": _b3_land}],
			}
	return {
		"id": &"ninja_b4", "kind": &"basic", "dur": 0.80, "aspd": true, "clip": B4, "move": 0.0,
		"cancel": 0.75, "dash_cancel": false, "strike_t": 0.22, "aim_pose": 0.0, "aim_range": ISSEN_RANGE,
		"hide": [0.19, 0.235],
		"events": [{"t": 0.14, "fn": _b4_glint}, {"t": 0.22, "fn": _b4_strike}, {"t": 0.62, "fn": _b4_turn}],
	}


## Every basic strike goes through here: allocate the swing, hit the shape and, when awakened,
## book the 잔영 repeat (same place, same shape, 30 %, 0.15 s later).
func _strike(p: Player, sh: Dictionary, h: Hit) -> int:
	h.swing_id = p.begin_swing(h.tag)
	var n := _hit_shape(p, sh, h)
	if awakened:
		var mult := h.mult * ECHO_MULT
		var sid := h.swing_id
		var tag := h.tag
		p.world.defer(ECHO_DELAY, func() -> void:
			if p.dead or not awakened:
				return
			var eh := Hit.make(&"basic", mult, &"proc").with_knock(0.0).with_tag(tag)
			eh.echo = true
			eh.swing_id = sid
			Sfx.play(&"swing", 0.3, 1.6)
			_fx_echo(sh)
			_hit_shape(p, sh, eh))
	return n


func _hit_shape(p: Player, sh: Dictionary, h: Hit) -> int:
	var c: Vector2 = sh.c
	var r: float = sh.r
	h.origin = c
	match int(sh.k):
		SECTOR:
			var dir: Vector2 = sh.dir
			var half: float = sh.half
			if h.dir == Vector2.ZERO:
				h.dir = dir
			return p.world.strike_sector(c, r, dir, half, h)
		CAPSULE:
			var b: Vector2 = sh.b
			return p.world.strike_capsule(c, b, r, h)
	return p.world.strike_circle(c, r, h)


func _b1_hit(p: Player) -> void:
	Sfx.play(&"slash", 0.75)
	var sh := {"k": SECTOR, "c": p.position, "r": 80.0 * p.area(), "dir": p.aim, "half": deg_to_rad(75.0), "sw": float(p.facing)}
	_fx_b1(p, sh)
	_strike(p, sh, Hit.make(&"basic", B_MULT[0], &"blade").with_knock(TR_LEFT_HOLD if has_trait(&"left") else 40.0).with_tag(&"ninja_b1"))


func _b2_hit(p: Player) -> void:
	Sfx.play(&"slash", 0.75, 1.12)
	var sh := {"k": SECTOR, "c": p.position, "r": 74.0 * p.area(), "dir": p.aim, "half": deg_to_rad(60.0), "sw": -float(p.facing)}
	_fx_b2(p, sh)
	_strike(p, sh, Hit.make(&"basic", B_MULT[1], &"blade").with_knock(20.0, 150.0).with_tag(&"ninja_b2"))


## 왼손 칼: the left hand cuts across the same fan, the other way. A swing of its own (like each half of the
## spin): it marks, it can crit, and awakened the shadow repeats it.
func _left_hit(p: Player, k: int) -> void:
	Sfx.play(&"slash", 0.6, 1.32)
	var sh := {"k": SECTOR, "c": p.position, "r": TR_LEFT_R * p.area(), "dir": p.aim, "half": deg_to_rad(68.0), "sw": (-1.0 if k == 0 else 1.0) * float(p.facing)}
	_fx_left(p, sh)
	_strike(p, sh, Hit.make(&"basic", TR_LEFT, &"blade").with_knock(30.0 if k == 0 else 16.0).with_tag(&"ninja_left"))


func _b3_pose(_pl: Player, f: float, out: PackedFloat32Array) -> void:
	Rig.sample(B3, f, out)
	out[Rig.ROT] = fposmod(out[Rig.ROT], 360.0)      # one full turn ends at 0, never unwinds


func _b3_hit(p: Player, k: int) -> void:
	Sfx.play(&"swing", 0.7, 1.26 if k == 0 else 1.335)
	var sh := {"k": CIRCLE, "c": p.position + p.aim * 12.0, "r": 78.0 * p.area(), "dir": p.aim, "sw": float(p.facing), "i": k}
	_fx_b3(p, sh)
	_strike(p, sh, Hit.make(&"basic", B_MULT[2], &"blade").with_knock(6.0, 100.0).with_tag(&"ninja_b3"))


func _b3_land(p: Player) -> void:
	Sfx.play(&"jump_land", 0.5)
	_fx_b3_land(p)


func _b4_glint(p: Player) -> void:
	Sfx.play(&"sheathe", 0.5, 1.5)
	_fx_b4_glint(p)


## 일섬: travel along the line to the target and stop 60 px behind it (capped). No target: a 120 px
## lunge. Stick held away from the target at this frame: stay and cut a long line instead.
func _b4_strike(p: Player) -> void:
	var from := p.position
	var dir := p.aim
	var travel := ISSEN_FREE
	var stay := false
	var tgt: Enemy = null
	if is_instance_valid(p.aim_target) and not p.aim_target.dead:
		tgt = p.aim_target
	if tgt != null:
		var to := tgt.position - from
		var d := to.length()
		if d > 4.0:
			dir = to / d
		travel = minf(d + ISSEN_PAST, ISSEN_CAP_AWAKE if awakened else ISSEN_CAP)
		var stick := Pad.stick
		stay = stick.length() >= 0.5 and stick.normalized().dot(dir) < -0.5
	var to_pt := from + dir * travel
	if stay:
		to_pt = from + dir * ISSEN_STAY * p.area()
	else:
		p.teleport(to_pt)
		to_pt = p.position                       # the arena clamps the far end
	p.aim = dir
	p.set_invuln(ISSEN_IFRAMES)
	Sfx.play(&"thrust", 0.9)
	Sfx.play(&"slash", 0.6, 1.5)
	var r := ISSEN_R * p.area()
	var sh := {"k": CAPSULE, "c": from - dir * 6.0, "b": to_pt + dir * 6.0, "r": r, "dir": dir, "sw": float(p.facing)}
	var cut: PackedVector2Array = PackedVector2Array()
	for e: Enemy in p.world.enemies_in_capsule(sh.c, sh.b, r):
		cut.append(e.chest())
	_fx_b4_streak(p, from, to_pt, stay)
	var fallen := p.kills
	_strike(p, sh, Hit.make(&"basic", B_MULT[3], &"blade_heavy").with_knock(0.0).with_stun(B4_STUN).with_tag(&"ninja_b4"))
	if p.kills > fallen and has_trait(&"relay"):
		_relay_on(p)
	if not cut.is_empty():
		p.world.defer(0.06, func() -> void: _fx_b4_cuts(cut, dir))
	_grant_ambush(p)


## 뚫고 또 뚫기: the cut has felled somebody, so the next basic is a 일섬 again, at once, and it may look as far
## for its target as it can travel.
func _relay_on(p: Player) -> void:
	p.combo_step = 3
	p.act["cancel"] = TR_RELAY_CANCEL            # basic() builds this table for every step: nobody shares it
	if _relay_until < 0.0:
		_engage0 = engage_range
	engage_range = maxf(_engage0, TR_RELAY_REACH)
	_relay_until = G.t + TR_RELAY_TIME
	_fx_relay(p)


func _relay_off() -> void:
	if _relay_until < 0.0:
		return
	_relay_until = -1.0
	engage_range = _engage0


func _b4_turn(p: Player) -> void:
	if is_instance_valid(p.aim_target) and not p.aim_target.dead:
		p.face_dir(p.aim_target.position - p.position)


# --- 스킬: 그림자 난무 ---------------------------------------------------------------------------------------

func skill(p: Player) -> Dictionary:
	_sk_ents.clear()
	_sk_origin = p.position
	_sk_pool = SK_POOL
	_sk_gap = SK_GAP_AWAKE if awakened else SK_GAP
	_refund_left = REFUND_CAP
	_sk_miss = _blink_pick(p) == null
	if _sk_miss:
		return _dash_cut()
	var n := SK_BLINKS_AWAKE if awakened else SK_BLINKS
	if has_trait(&"more"):
		n += TR_MORE
		_sk_gap = minf(_sk_gap, TR_MORE_SPAN / float(n))
	var evs: Array = []
	for i in n:
		evs.append({"t": (SK_FIRST + _sk_gap * i) / SK_DUR, "fn": _sk_blink.bind(i, n)})
	var strikes := evs.map(func(e: Dictionary) -> float: return e.t) + [SK_BOOM / SK_DUR]
	evs.append({"t": SK_SHEATHE / SK_DUR, "fn": _sk_sheathe})
	evs.append({"t": SK_BOOM / SK_DUR, "fn": _sk_detonate})
	return {
		"id": &"ninja_skill", "kind": &"skill", "dur": SK_DUR, "aspd": false, "move": 0.0, "aim": "keep", "aim_pose": 0.0,
		"cancel": 1.0 / SK_DUR, "iframes": [0.0, 1.0], "pose_fn": _sk_pose, "events": evs, "strikes": strikes,
		"on_start": _sk_start, "on_update": _sk_update, "on_end": _sk_end,
	}


func skill_cooldown(_pl: Player) -> float:
	return SK_CD_MISS if _sk_miss else skill_cd


func _blink_reset() -> void:
	_sk_ents.clear()
	_sk_i = -1
	_sk_blink_t = 0.0
	_sk_over = false
	_sk_sheathed = false
	_sk_last = _sk_origin
	_sk_pin = {"boom": -1.0}


func _blink_entry(e: Enemy) -> Dictionary:
	var iid := e.get_instance_id()
	for ent: Dictionary in _sk_ents:
		if int(ent.id) == iid:
			return ent
	return {}


## Next blink target: inside the pool around the cast point, fewest cuts this cast, then nearest.
func _blink_pick(p: Player) -> Enemy:
	var r := _sk_pool * p.area()
	var best: Enemy = null
	var best_n := 1 << 20
	var best_d := INF
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		if e.position.distance_to(_sk_origin) - e.radius > r:
			continue
		var ent := _blink_entry(e)
		var n: int = 0 if ent.is_empty() else int(ent.n)
		var d := e.position.distance_squared_to(p.position)
		if n < best_n or (n == best_n and d < best_d):
			best = e
			best_n = n
			best_d = d
	return best


## Appear beside the target (alternating sides) and count the cut. Returns the place we left.
func _blink_to(p: Player, e: Enemy, i: int) -> Vector2:
	var from := p.position
	if _sk_i < 0:
		_sk_side = -1.0 if from.x <= e.position.x else 1.0     # first cut: from the side we stand on
	else:
		_sk_side = -_sk_side
	p.teleport(e.position + Vector2(_sk_side * (e.radius + 30.0), BLINK_DY[i % BLINK_DY.size()]))
	var to := e.position - p.position
	p.facing = 1 if to.x >= 0.0 else -1
	p.aim = to.normalized() if to.length() > 1.0 else Vector2(p.facing, 0)
	_sk_i = i
	_sk_blink_t = p.act_t
	_sk_last = e.position
	var ent := _blink_entry(e)
	if ent.is_empty():
		_sk_ents.append({"id": e.get_instance_id(), "n": 1, "pos": e.position})
	else:
		ent.n = int(ent.n) + 1
		ent.pos = e.position
	return from


## Body hidden for the last third of every blink interval (and until the sheathe).
func _blink_hidden(p: Player) -> bool:
	if _sk_sheathed or _sk_i < 0:
		return false
	return p.act_t - _sk_blink_t > _sk_gap * 0.62


func _sk_start(p: Player) -> void:
	_blink_reset()
	Sfx.play(&"blink", 0.9, 0.8)
	_fx_skill_begin(p)


## The cast runs on unscaled time: give the action back what slow-mo took from this step.
func _sk_update(p: Player, _f: float, dt: float) -> void:
	var real := G.fixed_dt if G.fixed_dt > 0.0 else minf(p.get_process_delta_time(), 0.05)
	real *= p.world.time_scale
	if real > dt:
		p.act_t += real - dt


func _sk_pose(p: Player, f: float, out: PackedFloat32Array) -> void:
	var t := f * SK_DUR
	if _sk_sheathed:
		Rig.sample(SHEATHE, (t - SK_SHEATHE) / (SK_DUR - SK_SHEATHE), out)
	elif _sk_i < 0:
		Rig.copy(out, SEAL)
	else:
		var k := _sk_i % 3
		var u := clampf((p.act_t - _sk_blink_t) / _sk_gap, 0.0, 1.0)
		Rig.blend(out, CUT_A[k], CUT_B[k], Mx.ease(Mx.E.OUT_CUBIC, u))


func _sk_blink(p: Player, i: int, n: int) -> void:
	if _sk_over:
		return
	var e := _blink_pick(p)
	if e == null:
		# the pool emptied mid-cast: go straight to the sheathe
		_sk_over = true
		p.act_t = maxf(p.act_t, SK_SHEATHE)
		return
	var from := _blink_to(p, e, i)
	Sfx.play(&"level_tick", 0.8, TICK_PITCH[i % TICK_PITCH.size()])
	Sfx.play(&"slash", 0.45, 1.3)
	G.haptic(1)
	_fx_skill_cut(p, e, from, p.position, i, n)
	# The cut pins the enemy in place until the detonation.
	var h := Hit.make(&"skill", SK_CUT, &"proc").with_knock(0.0).with_origin(p.position).with_tag(&"ninja_cut")
	h.cast_id = p.cast_id
	if i >= (SK_BLINKS_AWAKE if awakened else SK_BLINKS):
		h.by = &"trait:ninja:more"
		var ent := _blink_entry(e)
		ent["more"] = int(ent.get("more", 0)) + 1
	h.stun = maxf(0.2, SK_BOOM - p.act_t + 0.06)
	p.world.hit_one(e, h)


## 납도: 80 px from the last target on the cast-point side, back turned, the world in slow-mo.
func _sk_sheathe(p: Player) -> void:
	_sk_over = true
	_sk_sheathed = true
	var d := _sk_origin - _sk_last
	d = d.normalized() if d.length() > 8.0 else Vector2(-p.facing, 0)
	var from := p.position
	if not _sk_ents.is_empty():
		p.teleport(_sk_last + d * 80.0)
	if absf(d.x) > 0.12:
		p.facing = 1 if d.x > 0.0 else -1
	Sfx.play(&"sheathe")
	_fx_skill_sheathe(p, from, p.position, SK_BOOM - SK_SHEATHE)


## "착": every cut enemy takes ATK x0.4 per cut as ONE hit, then a forced 표식 폭발 (stacks untouched).
func _sk_detonate(p: Player) -> void:
	var spots := _blink_spots()
	_sk_pin.boom = G.t
	Sfx.play(&"flurry_end")
	G.haptic(3)
	_fx_skill_finish(p, spots, (POP_R_AWAKE if awakened else POP_R) * p.area())
	_blink_boom(p, &"skill", SK_BOOM_PER_CUT, &"blast", 140.0, 240.0, &"ninja_boom")
	var k := 0
	for ent: Dictionary in _sk_ents:
		var eid: int = ent.id
		var at: Vector2 = ent.pos
		p.world.defer(0.06 + 0.035 * k, func() -> void:
			_mark_pop(p, _enemy(eid), at, POP_MULT, POP_R_AWAKE if awakened else POP_R, false))
		k += 1


## Refresh and return where every cut enemy is now (dead ones: where they were last seen).
func _blink_spots() -> PackedVector2Array:
	var spots := PackedVector2Array()
	for ent: Dictionary in _sk_ents:
		var e := _enemy(int(ent.id))
		if e != null and not e.dead:
			ent.pos = e.position
		spots.append(ent.pos)
	return spots


## One hit per cut enemy, scaled by the cuts it received (enemies with equal counts share a strike).
func _blink_boom(p: Player, src: StringName, per_cut: float, feel: StringName, knock: float, launch: float, tag: StringName) -> void:
	var most := 0
	for ent: Dictionary in _sk_ents:
		most = maxi(most, int(ent.n))
	for n in range(1, most + 1):
		var list: Array[Enemy] = []
		var more := 0
		for ent: Dictionary in _sk_ents:
			if int(ent.n) != n:
				continue
			var e := _enemy(int(ent.id))
			if e != null and not e.dead:
				list.append(e)
				more += int(ent.get("more", 0))
		if list.is_empty():
			continue
		var h := Hit.make(src, per_cut * n, feel).with_knock(knock, launch).with_origin(p.position).with_tag(tag)
		h.cast_id = p.cast_id
		if more >= n * list.size():
			h.by = &"trait:ninja:more"
		else:
			Tally.made(h, &"trait:ninja:more", float(n * list.size()) / float(n * list.size() - more))
		p.world.strike_list(list, h)


func _sk_end(p: Player, _interrupted: bool) -> void:
	if float(_sk_pin.boom) < 0.0:
		_sk_pin.boom = G.t
	_grant_ambush(p)
	if awakened:
		# awakened: out of the flurry at a sprint (same id = it refreshes, never stacks)
		p.stats.add(&"ninja_awake_rush", &"move", AWAKE_RUSH, "buff", G.t + AWAKE_RUSH_TIME)
	_fx_skill_end(p)


## Nobody in reach of the flurry: a 220 px lunging cut TOWARD THE NEAREST ENEMY instead, on a 4 s cooldown.
## It closes the gap and nothing else: it never goes where the stick points and the hero can be hit all
## through it (there is no dodge in this game, and a skill must not be one by the back door).
func _dash_cut() -> Dictionary:
	return {
		"id": &"ninja_skill_dash", "kind": &"skill", "dur": DASHCUT_DUR, "aspd": false, "move": 0.0,
		"aim": "auto", "aim_range": DASHCUT_AIM, "aim_pose": 0.0,
		"cancel": 0.85, "clip": DASHCUT,
		"lunge": {"from": 0.08, "to": 0.62, "dist": DASHCUT_DIST, "stop": 0.0},
		"on_start": _dash_cut_start, "events": [{"t": 0.34, "fn": _dash_cut_hit}], "on_end": _dash_cut_end,
	}


func _dash_cut_start(p: Player) -> void:
	_dc_from = p.position
	Sfx.play(&"dash", 0.9, 1.2)
	_fx_dash_cut_begin(p)


func _dash_cut_hit(p: Player) -> void:
	var to := Mx.clamp_to_rect(_dc_from + p.aim * DASHCUT_DIST, Cfg.ARENA, Cfg.ARENA_PAD)
	Sfx.play(&"slash", 0.8, 0.9)
	_fx_dash_cut(p, _dc_from, to)
	var h := Hit.make(&"skill", DASHCUT_MULT, &"skill").with_origin(_dc_from).with_tag(&"ninja_dashcut")
	h.cast_id = p.cast_id
	p.world.strike_capsule(_dc_from, to, ISSEN_R * p.area(), h)


func _dash_cut_end(p: Player, _interrupted: bool) -> void:
	_grant_ambush(p)


# --- job-only augments (전용 증강) --------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"left", "name": "왼손 칼", "group": "공", "build": "평타", "rarity": Rarity.EPIC,
			"desc": "첫째, 둘째 평타를 왼손으로 또 벤다",
			"detail": "한 번에 공격력 %s 피해를 준다. 따로 휘두른 평타로 쳐서 표식을 새기고(치명타면 2개), 각성하면 그림자도 따라 벤다. 닿는 거리는 화면 폭의 1/8쯤이다." % pct(TR_LEFT),
		},
		{
			"id": &"quick", "name": "빠른 표식", "group": "공", "build": "특성", "rarity": Rarity.EPIC,
			"desc": "표식이 %s개만 쌓여도 터진다" % str(TR_QUICK),
			"detail": "치명타는 표식을 2개 새기니 한 번에 터진다. 터지는 피해는 그대로 공격력 %s이고, 둘레의 적은 %s다." % [pct(POP_MULT), pct(POP_MULT * POP_NEAR)],
		},
		{
			"id": &"more", "name": "세 번 더 베기", "group": "공", "build": "스킬", "rarity": Rarity.EPIC,
			"desc": "그림자 베기가 %s번 더 벤다" % str(TR_MORE),
			"detail": "%s번이 %s번, 각성 뒤에는 %s번이 %s번이 된다. 한 번에 공격력 %s이고, 마지막 폭발은 그 적을 벤 횟수마다 %s다. 걸리는 시간은 같다." % [str(SK_BLINKS), str(SK_BLINKS + TR_MORE), str(SK_BLINKS_AWAKE), str(SK_BLINKS_AWAKE + TR_MORE), pct(SK_CUT), pct(SK_BOOM_PER_CUT)],
		},
		{
			"id": &"relay", "name": "뚫고 또 뚫기", "group": "유", "build": "평타", "rarity": Rarity.EPIC,
			"desc": "뚫어서 쓰러뜨리면 바로 또 뚫는다",
			"detail": "네 번째 평타에 바로 쓰러져야 한다. 화면 폭의 1/3 안에 있는 다음 적을 또 뚫고, 또 쓰러뜨리면 계속 이어진다.",
		},
		{
			"id": &"star", "name": "표창", "group": "공", "build": "기동", "rarity": Rarity.RARE,
			"desc": "칼이 안 닿는 적에게 표창을 던진다",
			"detail": "화면 폭의 2/3쯤 안에서 가장 가까운 적에게 던진다. 공격력 %s 피해를 주고 표식을 새긴다." % pct(TR_STAR),
		},
		{
			"id": &"recharge", "name": "베고 바로 채우기", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "스킬로 쓰러뜨릴 때마다 스킬 쿨타임 -%s" % sec(TR_RECHARGE),
			"detail": "그림자 베기의 베기와 마지막 폭발로 쓰러뜨린 적을 센다. 정예와 보스도 똑같이 센다.",
		},
		{
			"id": &"smoke", "name": "연막", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "맞으면 연막으로 적을 %s 멈춘다" % sec(TR_SMOKE_STUN),
			"detail": "화면 폭의 1/5 안의 적이 기절하고, 다음 평타는 맞은 적 모두에게 치명타다. 보호막으로 막거나 웅덩이에 닿아도 터진다.",
		},
		{
			"id": &"mend", "name": "표식 회복", "group": "방", "build": "특성", "rarity": Rarity.RARE,
			"desc": "표식이 터질 때마다 체력 %s 회복" % pct(TR_MEND),
			"detail": "최대 체력의 %s씩 찬다. 평타, 스킬, 표창으로 터진 표식을 모두 센다. 흡혈과 한도를 함께 쓴다." % pct(TR_MEND),
		},
	]


func on_trait(p: Player, trait_id: StringName) -> void:
	match trait_id:
		&"recharge":
			p.on(&"kill", _on_flurry_kill, &"trait")
		&"smoke":
			p.on(&"hurt", _on_hurt_smoke, &"trait")
		&"star":
			_star_at = G.t + TR_STAR_GAP


## 베고 바로 채우기: felled by a cut of the flurry or by its last blast (not by the marks that pop after it).
func _on_flurry_kill(h: Hit, _e: Enemy) -> void:
	if h.src != &"skill" or _p.cd_skill.ready():
		return
	_p.cd_skill.refund(TR_RECHARGE)
	_fx_refund(_p)


## 연막: the blow that lands sets off a smoke bomb. Whoever is close stands still, and 기습 is ready.
func _on_hurt_smoke(_h: Hit) -> void:
	var p := _p
	if G.t < _smoke_at or p.hp <= 0.0:
		return
	_smoke_at = G.t + TR_SMOKE_CD
	var r := TR_SMOKE_R * p.area()
	Sfx.play(&"blink", 0.9, 0.7)
	_fx_smoke(p.position, r)
	for e: Enemy in p.world.enemies_in_circle(p.position, r):
		e.stun(TR_SMOKE_STUN)
	_grant_ambush(p, &"trait:ninja:smoke")


## 표창: while no blade can reach anybody, a star flies at the nearest one every half second. It marks.
func _star_tick(p: Player) -> void:
	if G.t < _star_at or p.acting() or p.dead or p.stun_t > 0.0 or p.input_locked or _cine_t0 >= 0.0:
		return
	var near := p.engage_reach()
	var best: Enemy = null
	var best_d := TR_STAR_REACH
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable or e.state == &"spawn":
			continue
		var d := p.position.distance_to(e.position) - e.radius
		if d <= near:
			return                        # the blade's turn
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	_star_at = G.t + TR_STAR_GAP
	_star_t = G.t
	var dir := (best.position - p.position).normalized()
	var h := Hit.make(&"proc", TR_STAR, &"proc").with_knock(0.0).with_tag(&"ninja_star").with_accent(Pal.NINJA)
	h.melee = false
	Sfx.play(&"swing", 0.5, 1.7)
	p.world.shoot({
		"team": 0, "pos": p.position + dir * 16.0, "vel": dir * TR_STAR_SPEED, "radius": 9.0, "hit": h, "range": TR_STAR_REACH + 60.0,
		"style": &"blade", "col": Pal.NINJA, "height": 40.0, "draw_fn": _draw_star, "on_hit": _star_hit,
	})


func _star_hit(e: Actor, _at: Vector2) -> void:
	var foe := e as Enemy
	if foe != null and not foe.dead and _p != null:
		_mark_add(_p, foe, 1, POP_MULT, POP_R_AWAKE if awakened else POP_R, true)


# --- 각성: 무영 ---------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if _cine_t0 >= 0.0:
		_cine_t0 = -1.0
		_fx_cine_end(p)
	awakened = true
	gain(p, awake_gain, awake_heal)
	_refund_left = REFUND_CAP
	_fx_awaken_on(p)


## 1.8 s, driven from update() on the world clock: kneel -> the shadow rises -> slams in -> cross-cut.
func awaken_cinematic(p: Player) -> float:
	_cine_t0 = G.t
	_cine_i = 0
	_cine_tick(p)
	return CINE_DUR


func _cine_tick(p: Player) -> void:
	var t := G.t - _cine_t0
	while _cine_i < CINE_BEATS.size() and t >= CINE_BEATS[_cine_i]:
		_cine_beat(p, _cine_i)
		_cine_i += 1
	_fx_cine_frame(p, t)
	if t >= CINE_DUR:
		_cine_t0 = -1.0
		_fx_cine_end(p)


func _cine_beat(p: Player, i: int) -> void:
	match i:
		0:
			Sfx.play(&"awaken_charge")
			_fx_cine_begin(p)
		1:
			_fx_cine_kneel(p, _cine_t0)
		2:
			Sfx.play(&"heartbeat")
			_fx_cine_pulse(p, 0)
		3:
			Sfx.play(&"heartbeat", 1.0, 1.12)
			_fx_cine_pulse(p, 1)
		4:
			Sfx.play(&"awaken_burst")
			G.haptic(3)
			# on-screen enemies are thrown back and stunned
			for e: Enemy in p.world.enemies:
				if not e.dead and e.targetable and p.world.on_screen(e.position, 40.0):
					e.knockback(e.position - p.position, 140.0)
					e.stun(1.0)
			_fx_cine_slam(p)
		5:
			Sfx.play(&"flurry_end")
			Sfx.play(&"slash", 0.9, 1.3)
			G.haptic(2)
			_fx_cine_cross(p)
		6:
			_fx_cine_out(p)


# --- 유산 (닌자 as the sub-job) -----------------------------------------------------------------------------

## NOTE: the Deck applies an entry from a throw-away instance of this script and gives the player a
## SECOND instance as `sub_job` (for draw_accessory). The lambdas below hold the first one alive for
## as long as the player keeps the entry; its hooks carry the legacy's state.
func legacies() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"id": &"mark", "kind": "trait", "name": "표식", "desc": "평타로 새긴 표식 %s개면 터진다. %s" % [str(MARK_NEED), pct(LEG_POP_MULT)],
			"detail": "치명타면 2개를 새긴다. 터지면 그 적은 공격력 %s, 화면 폭의 1/10쯤 안의 다른 적은 %s 피해를 받는다." % [pct(LEG_POP_MULT), pct(LEG_POP_MULT * POP_NEAR)], "apply": func(p: Player) -> void: _legacy_mark(p)},
		{"id": &"ambush", "kind": "basic", "name": "기습", "desc": "%s마다 다음 평타가 치명타. +%s" % [sec(LEG_AMBUSH_CD), pct(LEG_AMBUSH_BONUS - 1.0)],
			"detail": "쓰고 %s 뒤에 준비되고, 평타가 맞을 때까지 남는다. 그 평타에 맞은 적 모두에게 붙는다. 평타가 치명타면 %s 빨리 준비된다." % [sec(LEG_AMBUSH_CD), sec(LEG_AMBUSH_REFUND)], "apply": func(p: Player) -> void: _legacy_ambush(p)},
		{"id": &"slash", "kind": "skill", "name": "그림자 베기", "desc": "세 번 베고 터뜨린다. 쿨타임 %s" % sec(SUB_CD),
			"detail": "공격력 %s씩 베고, 그 적을 벤 횟수마다 %s로 터뜨린다. %s 동안 맞지 않고, 끝나면 제자리로 돌아온다." % [pct(SK_CUT), pct(SUB_BOOM_PER_CUT), sec(SUB_DUR)], "apply": func(p: Player) -> void: _legacy_slash(p)},
	]
	return out


## Shared by the three legacies: a player holds ONE legacy, so a previous 닌자 legacy is replaced.
func _legacy_common(p: Player) -> void:
	_p = p
	for o: StringName in [&"legacy_ninja", &"legacy_ninja_look"]:
		p.off_owner(o)
	if String(p.sub_skill.get("label", "")) == "베기":
		p.sub_skill = {}
	p.vars[&"ninja_legacy"] = self        # the hooks are plain method callables: something must own this object
	_look_setup()
	p.on(&"update", _leg_tick, &"legacy_ninja_look")


func _leg_tick(dt: float) -> void:
	var p := _p
	if p.acting() and _act_id(p) == &"ninja_sub":
		p.cloaked = _blink_hidden(p)
	_look_tick_accessory(p, dt)


## [특성] 표식: the same stacking; pop ATK x0.4, radius 55. One application per enemy per swing.
func _legacy_mark(p: Player) -> void:
	_legacy_common(p)
	p.on(&"basic_hit", _leg_mark_hit, &"legacy_ninja")
	p.keep_vars(&"ninja_leg_mark", self, [&"_leg_swing"])


func _leg_mark_hit(h: Hit, e: Enemy) -> void:
	var key := h.swing_id * 2 + (1 if h.echo else 0)
	if key != _leg_swing:
		_leg_swing = key
		_leg_seen.clear()
	var iid := e.get_instance_id()
	if h.swing_id != 0:
		if _leg_seen.has(iid):
			return
		_leg_seen[iid] = true
	_mark_apply(_p, h, e, LEG_POP_MULT, LEG_POP_R, false)


## [평타] 기습: it arms ITSELF (there is no dash): LEG_AMBUSH_CD seconds after it was spent it is ready
## again and stays ready until the next basic strike / shot that connects — a sure crit at +30 %.
## A basic crit takes 0.4 s off the wait (0.5 s internal cooldown).
func _legacy_ambush(p: Player) -> void:
	_legacy_common(p)
	_leg_arm_at = G.t + 0.5
	p.on(&"update", _leg_arm_tick, &"legacy_ninja")
	p.on(&"pre_hit", _leg_pre_hit, &"legacy_ninja")
	p.on(&"crit", _leg_on_crit, &"legacy_ninja")
	p.on(&"draw_front", _leg_draw_glint, &"legacy_ninja_look")
	p.keep_vars(&"ninja_leg_ambush", self, [&"_ambush_swing"], [&"_ambush_until", &"_leg_icd", &"_leg_arm_at"])


func _leg_arm_tick(_dt: float) -> void:
	if _leg_arm_at < 0.0 or G.t < _leg_arm_at:
		return
	_leg_arm_at = -1.0                        # armed: nothing more to wait for until it is spent
	_ambush_until = G.t + LEG_AMBUSH_HOLD
	_p.set_buff(&"ambush", "습", LEG_AMBUSH_HOLD)
	_fx_legacy_ambush_ready(_p)


func _leg_pre_hit(h: Hit, e: Enemy) -> void:
	if h.src != &"basic" or h.echo:
		return
	var use := false
	if G.t < _ambush_until:
		_ambush_until = 0.0
		_leg_arm_at = G.t + LEG_AMBUSH_CD
		_ambush_swing = h.swing_id if h.swing_id != 0 else -1
		_p.clear_buff(&"ambush")
		_fx_legacy_ambush_hit(e.chest())
		use = true
	elif h.swing_id != 0 and h.swing_id == _ambush_swing:
		use = true
	if use:
		h.force_crit = true
		h.mult *= LEG_AMBUSH_BONUS
		Tally.forced(h, &"legacy:ninja:ambush")
		Tally.more(h, &"legacy:ninja:ambush", LEG_AMBUSH_BONUS)


func _leg_on_crit(h: Hit, _e: Enemy) -> void:
	if h.src != &"basic" or G.t < _leg_icd or _leg_arm_at < 0.0:
		return
	if h.swing_id != 0 and h.swing_id == _ambush_swing:
		return                                # the ambush's own sure crit does not pay for the next one: 2.5 s is 2.5 s
	_leg_icd = G.t + LEG_AMBUSH_ICD
	_leg_arm_at -= LEG_AMBUSH_REFUND
	_fx_refund(_p)


## [스킬] 그림자 베기 (SUB, 12 s): three blink cuts, back to where it was cast, then the detonation.
func _legacy_slash(p: Player) -> void:
	_legacy_common(p)
	p.set_sub_skill("베기", SUB_CD, _sub_cast, &"sub_slash")


func _sub_cast(p: Player) -> Dictionary:
	_sk_ents.clear()
	_sk_origin = p.position
	_sk_pool = SUB_POOL
	_sk_gap = 0.10
	if _blink_pick(p) == null:
		Sfx.play(&"ui_deny", 0.7)
		_fx_no_target(p)
		return {}
	var evs: Array = []
	for i in SUB_BLINKS.size():
		evs.append({"t": SUB_BLINKS[i] / SUB_DUR, "fn": _sub_blink.bind(i)})
	var strikes := evs.map(func(e: Dictionary) -> float: return e.t) + [SUB_BOOM / SUB_DUR]
	evs.append({"t": SUB_RETURN / SUB_DUR, "fn": _sub_return})
	evs.append({"t": SUB_BOOM / SUB_DUR, "fn": _sub_boom})
	return {
		"id": &"ninja_sub", "kind": &"sub", "dur": SUB_DUR, "aspd": false, "move": 0.0, "aim": "keep", "aim_pose": 0.0,
		"cancel": 0.92, "iframes": [0.0, 1.0], "pose_fn": _sub_pose, "events": evs, "strikes": strikes,
		"on_start": _sub_start, "on_end": _sub_end,
	}


func _sub_start(p: Player) -> void:
	_blink_reset()
	_sub_face = p.facing
	Sfx.play(&"blink", 0.8)
	_fx_sub_begin(p)


func _sub_pose(_pl: Player, _f: float, out: PackedFloat32Array) -> void:
	Rig.copy(out, SUB_POSE)


func _sub_blink(p: Player, i: int) -> void:
	if _sk_over:
		return
	var e := _blink_pick(p)
	if e == null:
		_sk_over = true
		return
	var from := _blink_to(p, e, i)
	Sfx.play(&"level_tick", 0.75, TICK_PITCH[i])
	Sfx.play(&"slash", 0.45, 1.3)
	G.haptic(1)
	_fx_sub_cut(p, e, from, p.position, i, SUB_BLINKS.size())
	var h := Hit.make(&"sub", SK_CUT, &"proc").with_knock(0.0).with_origin(p.position).with_tag(&"ninja_sub_cut")
	h.cast_id = p.cast_id
	h.stun = maxf(0.2, SUB_BOOM - p.act_t + 0.06)
	p.world.hit_one(e, h)


func _sub_return(p: Player) -> void:
	_sk_over = true
	_sk_sheathed = true
	var from := p.position
	p.teleport(_sk_origin)
	p.facing = _sub_face
	Sfx.play(&"blink", 0.6, 1.3)
	_fx_sub_return(p, from, p.position)


func _sub_boom(p: Player) -> void:
	var spots := _blink_spots()
	_sk_pin.boom = G.t
	Sfx.play(&"flurry_end", 0.8, 1.15)
	G.haptic(2)
	_fx_sub_finish(p, spots)
	_blink_boom(p, &"sub", SUB_BOOM_PER_CUT, &"skill", 60.0, 90.0, &"ninja_sub_boom")


func _sub_end(_pl: Player, _interrupted: bool) -> void:
	if float(_sk_pin.boom) < 0.0:
		_sk_pin.boom = G.t


# ======== LOOK ========
# Everything below is presentation: costume drawing, cloth, and one `_fx_*` hook per moment.
# The art pass rewrites this half; nothing above depends on what these functions draw.

const MID := Vector2(0.0, -34.0)      # body middle above the feet: where cuts are drawn
const BLADE := 30.0
const BLADE_AWAKE := 40.0
const BLADE_B := 22.0
const CUT_ANG: Array[float] = [-35.0, 20.0, -70.0, 50.0, -10.0, 80.0]
const SHADE_DELAY := 0.15
const EYE_TRAIL := 8

# His book (tools/fx/jobs/ninja.py). The "hit" page is played by Touch, "start" / "stop" / "miss" by the player and Feel.
static var A_SWING := Brush.art(&"ninja", &"swing")
static var A_ISSEN := Brush.art(&"ninja", &"issen")
static var A_POP := Brush.art(&"ninja", &"pop")
static var A_BLOOM := Brush.art(&"ninja", &"bloom")
static var A_GONE := Brush.art(&"ninja", &"gone")
static var A_SMOKE := Brush.art(&"ninja", &"smoke")
static var A_POOL := Brush.art(&"ninja", &"pool")
static var A_GLINT := Brush.art(&"ninja", &"glint")
static var A_STAR := Brush.art(&"ninja", &"throwstar")

var _look_awake: bool = false         # second blade, split scarf, red eye (from the slam of the cinematic on)
var _scarf: Rig.Chain
var _tail_a: Rig.Chain
var _tail_b: Rig.Chain
var _band_a: Rig.Chain
var _band_b: Rig.Chain
static var _acc: Rig.Chain = null     # shared: the sub_job instance draws what the legacy instance ticks
static var _acc_for: Player = null
var _step_i: int = 0
var _shade: Node2D = null
var _eye := PackedVector2Array()
var _eye_n: int = 0


func _look_init() -> void:
	_scarf = Rig.Chain.new(7, 9.0)
	_tail_a = Rig.Chain.new(10, 9.0)
	_tail_b = Rig.Chain.new(10, 9.0)
	_band_a = Rig.Chain.new(5, 8.0)       # the wrap's two tails: long enough to find him by in a crowd
	_band_b = Rig.Chain.new(5, 6.5)
	_eye.resize(EYE_TRAIL)


func _look_setup() -> void:
	Enemy.STACK_STYLE[MARK] = {"shape": "tick", "col": Pal.NINJA_B}


static func _head_up(j: Rig.Joints) -> Vector2:
	var up := j.p[Rig.J_HEAD] - j.p[Rig.J_NECK]
	return up.normalized() if up.length() > 0.01 else Vector2.UP


## Per-tick look state: cloth, footfall dust, the awakened eye trail and the 잔영 shade.
func _look_tick(p: Player, dt: float) -> void:
	var j := p.j
	var wind := Vector2(-230.0 * p.facing, -30.0) - p.vel * 1.6
	var neck := p.to_world(j.p[Rig.J_NECK] + Vector2(-4.0, 3.0))
	if _look_awake:
		_tail_a.update(neck, dt, wind + Vector2(0.0, -90.0), 150.0)
		_tail_b.update(neck + Vector2(0.0, 3.0), dt, wind * 0.8 + Vector2(0.0, 70.0), 170.0)
	var up := _head_up(j)
	var fw := Vector2(-up.y, up.x)
	var faced := Skins.worn(Skins.FACE) != &""
	var knot := p.to_world(_knot_at(j, up, fw, faced))     # the wrap's tails hang from the knot that is drawn
	_band_a.update(knot, dt, wind * 1.2 + Vector2(0.0, -60.0), 120.0)
	_band_b.update(knot, dt, wind + Vector2(0.0, 40.0), 200.0)
	# a puff of dust on every footfall while running
	var stride := int(p.run_phase * RUN_RATE / PI)
	if stride != _step_i:
		_step_i = stride
		if not p.acting() and not p.cloaked and p.vel.length() > 140.0:
			_fx_step(p)
	if _look_awake:
		_eye[_eye_n % EYE_TRAIL] = p.to_world(j.p[Rig.J_HEAD] + fw * (j.head_r * 0.45) + up * (j.head_r * BAND_Y if faced else 0.0))
		_eye_n += 1
	if awakened and not is_instance_valid(_shade):
		var sh := Shade.new()
		sh.src = p
		sh.position = p.position
		_shade = sh
		p.world.add_extra(sh)


func _look_tick_accessory(p: Player, dt: float) -> void:
	if _acc == null:
		_acc = Rig.Chain.new(4, 7.0)
	_acc_for = p
	var wind := Vector2(-200.0 * p.facing, -20.0) - p.vel * 1.4
	_acc.update(p.to_world(p.j.p[Rig.J_NECK] + Vector2(-3.0, 2.0)), dt, wind, 160.0)


## A world-space chain drawn from figure space (the caller's transform is mirrored by facing).
## `anchor` is where it is tied on THIS frame's joints: the chain was simulated from the previous
## frame's, so the difference is bled off along its length (a pose snap never tears it off).
func _draw_chain(ci: CanvasItem, p: Player, ch: Rig.Chain, anchor: Vector2, col: Color, w0: float, w1: float) -> void:
	if not ch.ready:
		return
	var o := p.position + Vector2(0.0, -p.z)
	var side := float(p.facing)
	var last := float(ch.n - 1)
	var delta := anchor - Vector2((ch.pts[0].x - o.x) * side, ch.pts[0].y - o.y)
	var prev := anchor
	for i in range(1, ch.n):
		var k := 1.0 - float(i) / last
		var q := Vector2((ch.pts[i].x - o.x) * side, ch.pts[i].y - o.y) + delta * (k * k)
		Ink.taper(ci, prev, q, lerpf(w0, w1, float(i - 1) / last), lerpf(w0, w1, float(i) / last), col)
		prev = q


## Cloth for previews (cards, menus): no player, no simulation.
static func _draw_still_tail(ci: CanvasItem, from: Vector2, span: float, droop: float, col: Color, w0: float) -> void:
	var a := from
	var b := from + Vector2(-span * 0.5, droop * 0.3)
	var c := from + Vector2(-span, droop)
	Ink.taper(ci, a, b, w0, w0 * 0.7, col)
	Ink.taper(ci, b, c, w0 * 0.7, 1.0, col)


## 닌자도: a short straight blade — a paper-white edge inside one ink contour, a small guard, a grip.
func _draw_blade(ci: CanvasItem, j: Rig.Joints, front: bool, length: float, hot: bool) -> void:
	_draw_blade_at(ci, j.hand(front), j.weapon_dir(front), length, hot)


func _draw_blade_at(ci: CanvasItem, h: Vector2, d: Vector2, length: float, hot: bool) -> void:
	var n := Vector2(-d.y, d.x)
	Ink.stroke(ci, h - d * 7.0, h + d * 2.0, 4.6, Pal.DARK)                     # grip
	Ink.stroke(ci, h + d * 2.4 - n * 4.2, h + d * 2.4 + n * 4.2, 2.8, Pal.DARK)   # guard
	if length <= 1.0:
		return
	Ink.taper(ci, h + d * 2.0, h + d * (2.0 + length), 7.0, 2.2, Pal.DARK)
	Ink.taper(ci, h + d * 4.0, h + d * (0.2 + length), 3.2, 0.5, Pal.NINJA_B if hot else Pal.LIGHT)
	if hot:
		# 기습 armed: the light runs up and down the edge
		Brush.put(ci, A_GLINT, int(G.t * 11.0) % 2, 0, h + d * (length * (0.55 + 0.35 * sin(G.t * 14.0))), d, 15.0, Pal.NINJA_B)


## Where the head wrap's knot sits: at the back of the head, on the band. `faced`: he wears a face (Skins), so the wrap
## is a band round his forehead and its knot sits higher.
static func _knot_at(j: Rig.Joints, up: Vector2, fw: Vector2, faced: bool = false) -> Vector2:
	return j.p[Rig.J_HEAD] + up * (j.head_r * (0.36 if faced else 0.2)) - fw * (j.head_r * 0.96)


## The headband of a ninja with a face: x forward, y up, px of a head of radius 11. A little lower at the back, where
## it is tied. BAND_Y = the height of its middle in front, in head radii: the light of the awakening runs along it.
const BAND_Y := 0.48
static var BAND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-10.6, 5.6), Vector2(-5.4, 7.3), Vector2(0.2, 7.9), Vector2(5.6, 7.7), Vector2(9.8, 6.6), Vector2(10.6, 3.6),
	Vector2(5.6, 4.0), Vector2(0.0, 3.7), Vector2(-5.4, 2.9), Vector2(-10.8, 1.9),
]), 3)


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	var p: Player = _p if (_p != null and ci == _p) else null
	var up := _head_up(j)
	var fw := Vector2(-up.y, up.x)
	var neck := j.p[Rig.J_NECK] + Vector2(-4.0, 3.0)
	var knot := _knot_at(j, up, fw, _faced(p))
	# the wrap's two tails fly behind the head (the job's one colour); awakened, two long ones from the neck too
	if p != null:
		if _look_awake:
			_draw_chain(ci, p, _tail_a, neck, Pal.NINJA, 7.0, 1.6)
			_draw_chain(ci, p, _tail_b, neck + Vector2(0.0, 3.0), Pal.NINJA_B, 6.0, 1.4)
			if _faced(p):
				_eye_light(ci, p, Vector2(float(p.facing), 1.0) / p.big)
		_draw_chain(ci, p, _band_a, knot, Pal.NINJA, 5.6, 1.6)
		_draw_chain(ci, p, _band_b, knot, Pal.NINJA, 5.0, 1.4)
		# 그림자 난무: the body is an ink silhouette with a bright rim
		if p.acting() and _act_id(p) == &"ninja_skill" and not _sk_sheathed:
			Rig.draw_flat(ci, j, Pal.NINJA_B, Rig.LW + 10.0)
	else:
		_draw_still_tail(ci, knot, 31.0, 5.0, Pal.NINJA, 5.6)
		_draw_still_tail(ci, knot, 25.0, 15.0, Pal.NINJA, 5.0)
	# the sheath across the back: grey inside the same ink contour
	var s0 := j.p[Rig.J_SH] + Vector2(-6.0, -4.0)
	var s1 := j.p[Rig.J_HIP] + Vector2(-13.0, 7.0)
	# bent low the arm lies along it: its mouth slips down behind the arm, or a crumb of it would stick out over the shoulder
	var back := j.p[Rig.J_SH] - j.p[Rig.J_HIP]
	s0 = s0.lerp(s1, 0.36 * smoothstep(0.45, 0.8, absf(back.x) / maxf(back.length(), 1.0)))
	Ink.stroke(ci, s0, s1, 5.6, Pal.DARK)
	Ink.stroke(ci, s0, s1, 2.2, Pal.MID)
	# awakened: the short blade in the back hand (왼손 칼: a full one, from the day it is taken)
	if has_trait(&"left"):
		_draw_blade(ci, j, false, BLADE_AWAKE if _look_awake else TR_LEFT_BLADE, false)
	elif _look_awake:
		_draw_blade(ci, j, false, BLADE_B, false)


## Does the figure being drawn wear a face of its own (Skins)?
static func _faced(p: Player) -> bool:
	if p != null or SkinLook.now == null:
		return Skins.worn(Skins.FACE) != &""
	return SkinLook.now.face != &""


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var p: Player = _p if (_p != null and ci == _p) else null
	var up := _head_up(j)
	var fw := Vector2(-up.y, up.x)
	var hc := j.p[Rig.J_HEAD]
	var hr := j.head_r
	var armed := p != null and G.t < _ambush_until
	var wf := win_frac(ci)
	if SkinLook.now != null and SkinLook.now.face != &"":
		_front_faced(ci, j, p, up, fw, wf, armed)
		return
	if _win_passes(wf):
		_draw_sword(ci, j, p, wf, armed)
		if SkinLook.now != null and not SkinLook.now.plain:
			SkinFaces.again(ci, j)                             # (in the colour of his body)
		else:
			Ink.disc(ci, hc, hr, Pal.DARK)
			Ink.disc(ci, hc, hr - Rig.LW, Pal.LIGHT)
	# THE HEAD WRAP — what says "ninja": one ink band round the head, a slit to see through, a knot behind
	var mid := hc + up * (hr * 0.2)
	Ink.seg(ci, mid - fw * (hr * 0.9), mid + fw * (hr * 0.9), hr * 0.56, Pal.DARK)
	Ink.disc(ci, _knot_at(j, up, fw), 2.9, Pal.DARK)
	var eye := mid + fw * (hr * 0.46)
	var el := hr * 0.3 if not armed else hr * (0.42 + 0.1 * sin(G.t * 20.0))
	var ec := Pal.LIGHT
	if _look_awake:
		ec = Pal.AWAKEN
	elif armed:
		ec = Pal.NINJA_B
	Ink.stroke(ci, eye - fw * el, eye + fw * el, 1.9 if not armed else 2.6, ec)
	if not _win_passes(wf):
		_draw_sword(ci, j, p, wf, armed)


## With a face the player has put on him: the wrap is a band round his forehead in the colour of its tails, the face is
## free under it. What the slit of the eyes says without one (awakened, 기습 armed) is a line of light on the band.
func _front_faced(ci: CanvasItem, j: Rig.Joints, p: Player, up: Vector2, fw: Vector2, wf: float, armed: bool) -> void:
	var hc := j.p[Rig.J_HEAD]
	var hr := j.head_r
	var k := hr / 11.0
	if _win_passes(wf):
		_draw_sword(ci, j, p, wf, armed)
		SkinFaces.again(ci, j)
	else:
		SkinLook.face(ci, j)
	Ink.disc(ci, _knot_at(j, up, fw, true), 3.1, Pal.DARK)
	Ink.form(ci, BAND_U, hc, fw * k, up * k, Pal.DARK if _look_awake or armed else Pal.NINJA, Pal.DARK, 1.8, Vector2(0.0, 5.4))
	if _look_awake or armed:
		var at := hc + up * (hr * BAND_Y) + fw * (hr * 0.4)
		var el := hr * 0.4 if not armed else hr * (0.46 + 0.1 * sin(G.t * 20.0))
		Ink.stroke(ci, at - fw * el, at + fw * el, 2.2, Pal.AWAKEN if _look_awake else Pal.NINJA_B)
	if not _win_passes(wf):
		_draw_sword(ci, j, p, wf, armed)


## 닌자도, reverse grip. It slides into the sheath during the sheathe.
func _draw_sword(ci: CanvasItem, j: Rig.Joints, p: Player, wf: float, armed: bool) -> void:
	var length := BLADE_AWAKE if _look_awake else BLADE
	if p != null and p.acting() and _act_id(p) == &"ninja_skill" and _sk_sheathed:
		var k2 := clampf((p.act_t - SK_SHEATHE - 0.03) / (SK_BOOM - SK_SHEATHE - 0.05), 0.0, 1.0)
		if p.act_t > SK_DUR - 0.06:
			k2 = 0.0
		length *= 1.0 - k2
	if wf > W_MOUTH - 0.05:
		_draw_homing(ci, j, length, wf)
	else:
		_draw_blade(ci, j, true, length, armed)


## The two moments of the win gesture in which the blade goes past his head: it passes behind it (the head is
## drawn again over it), the face is free.
static func _win_passes(f: float) -> bool:
	return (f > 0.07 and f < W_MOUTH - 0.05) or (f > 0.87 and f < 0.96)


## The win gesture: the blade points at the sheath's mouth, and only what is still outside of it is drawn.
func _draw_homing(ci: CanvasItem, j: Rig.Joints, length: float, f: float) -> void:
	var h := j.hand(true)
	var way := j.p[Rig.J_SH] + Vector2(-6.0, -4.0) - h
	var out := smoothstep(0.85, 0.91, f)                # ... and he has it out again as he goes back into his crouch
	var k := smoothstep(W_MOUTH - 0.05, W_MOUTH, f) * (1.0 - out)
	var d := j.weapon_dir(true)
	if way.length() > 7.0:
		d = d.lerp(way.normalized(), k).normalized()
	_draw_blade_at(ci, h, d, lerpf(length, minf(length, maxf(way.length() - 5.0, 0.0)), k), false)


func draw_world(ci: CanvasItem, p: Player) -> void:
	if _look_awake and ci == p and not _faced(p):
		_eye_light(ci, p, Vector2.ONE)


## The red eye leaves a short trail of light. `way` = from the court's px to those of the canvas it is drawn on. Over
## him; but behind him when he wears a face (draw_back), or it would run across the face whenever he goes up.
func _eye_light(ci: CanvasItem, p: Player, way: Vector2) -> void:
	if _eye_n < 2:
		return
	var o := p.position + Vector2(0.0, -p.z)
	var n := mini(_eye_n, EYE_TRAIL)
	var prev := (_eye[(_eye_n - 1) % EYE_TRAIL] - o) * way
	for k in range(1, n):
		var q := (_eye[(_eye_n - 1 - k) % EYE_TRAIL] - o) * way
		var f := 1.0 - float(k) / float(n)
		if prev.distance_squared_to(q) < 2500.0:           # (never a straight line across a blink)
			Ink.taper(ci, prev, q, 3.2 * f, 2.4 * f, Pal.AWAKEN)
		prev = q


## On another main job: a short scarf at the neck.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var nk := j.p[Rig.J_NECK]
	if _acc != null and is_instance_valid(_acc_for) and ci == _acc_for:
		_draw_chain(ci, _acc_for, _acc, nk + Vector2(-3.0, 2.0), Pal.NINJA_B, 7.0, 2.0)
	else:
		_draw_still_tail(ci, nk + Vector2(-3.0, 2.0), 24.0, 10.0, Pal.NINJA_B, 7.0)
	Ink.stroke(ci, nk + Vector2(-5.0, 2.0), nk + Vector2(5.0, 3.0), 7.0, Pal.NINJA_B)


## Legacy 기습 armed: a glint on the weapon hand of whatever job carries it.
func _leg_draw_glint(ci: CanvasItem, j: Rig.Joints) -> void:
	if G.t >= _ambush_until:
		return
	var h := j.hand(true)
	Brush.put(ci, A_GLINT, int(G.t * 11.0) % 2, 0, h, Vector2(0.94, -0.34), 17.0 + 2.0 * sin(G.t * 20.0), Pal.NINJA_B)


# --- shared effect pieces ---------------------------------------------------------------------------------

## Where he stood a moment ago (`at` = his feet) as he leaves along `way`: a wet stroke of ink, wiped away.
static func _wipe(at: Vector2, way: Vector2, life: float = 0.15, r: float = 41.0) -> void:
	var left := way.x < 0.0
	G.fx.play(A_GONE, at, Vector2.LEFT if left else Vector2.RIGHT, r, life, {"flip": left, "under": true})


## One line from a to b, cut: it comes in two and the halves slide off along it. `from` 1 = the dry drawings only.
static func _line(a: Vector2, b: Vector2, width: float, life: float, from: int = 0, col: Color = Pal.NINJA) -> void:
	G.fx.play_line(A_ISSEN, a, b, width, life, {"col": col, "from": from})


## A cut line pinned on an enemy until `pin.boom` is set, then it snaps shut. Follows the enemy.
static func _pin_line(e: Enemy, pin: Dictionary, ang: float, half_len: float) -> void:
	var d := Vector2(cos(ang), sin(ang))
	var c0 := e.chest()
	var eid := e.get_instance_id()
	var born := G.t
	var paint := func(ci: CanvasItem, _u: float) -> void:
		var c := c0
		var live := instance_from_id(eid) as Enemy
		if live != null and not live.dead:
			c = live.chest()
		var k := 1.0
		var boom: float = pin.boom
		if boom >= 0.0:
			k = 1.0 - clampf((G.t - boom) / 0.09, 0.0, 1.0)
		if k <= 0.0:
			return
		# it stands on them, redrawn over and over (never a still picture) — then comes in two with all the others
		var grow := Mx.ease(Mx.E.OUT_EXPO, clampf((G.t - born) / 0.05, 0.0, 1.0))
		var long := half_len * (1.2 - 0.12 * float(eid % 5))          # (no two alike)
		var fr := 0 if boom < 0.0 else 1 + mini(int((1.0 - k) * 3.0), 2)
		Brush.line(ci, A_ISSEN, fr, int(G.t * 11.0) + eid % 2, c - d * long * grow, c + d * long * (0.62 + 0.13 * float(eid % 4)) * grow, 14.0 + 1.5 * float(eid % 3), Pal.NINJA)
	G.fx.custom(paint, 2.2)


## The sky over the place is cut in two: one line, far longer than anybody there.
static func _moon_cut(c: Vector2, ang_deg: float, dur: float) -> void:
	var d := Vector2.from_angle(deg_to_rad(ang_deg)) * 220.0
	G.fx.play_line(A_ISSEN, c - d, c + d, 58.0, dur, {"col": Pal.NINJA, "ground": true})


# --- fx hooks: basics -----------------------------------------------------------------------------------------

## A running footfall.
func _fx_step(p: Player) -> void:
	G.fx.dust(p.position, 2, 60.0)


## 1타 가로베기 lands: a flat crescent across the hit fan. sh = {c, r, dir, half, sw}.
func _fx_b1(p: Player, sh: Dictionary) -> void:
	var c: Vector2 = sh.c
	var r: float = sh.r
	var dir: Vector2 = sh.dir
	var sw: float = sh.sw
	var ang := dir.angle()
	G.fx.slash(c + MID, ang, r * 0.92, 150.0, {"col": Pal.NINJA, "thick": 27.0, "life": 0.12, "sweep": sw, "art": A_SWING})
	G.fx.dust(p.position, 2, 50.0)


## 2타 올려베기 lands: a rising crescent and dust kicked off the floor.
func _fx_b2(p: Player, sh: Dictionary) -> void:
	var c: Vector2 = sh.c
	var r: float = sh.r
	var dir: Vector2 = sh.dir
	var sw: float = sh.sw
	var ang := dir.angle()
	G.fx.slash(c + MID, ang, r * 0.92, 120.0, {"col": Pal.NINJA, "thick": 29.0, "life": 0.13, "sweep": sw, "art": A_SWING})
	_line(c + MID + dir * r * 0.5 + Vector2(0.0, 26.0), c + MID + dir * r * 0.72 + Vector2(0.0, -66.0), 15.0, 0.12, 1)
	G.fx.dust(p.position + dir * 18.0, 4, 110.0)


## 왼손 칼: a second crescent the other way, in the accent's brighter sibling, so the pair reads as two blades.
func _fx_left(p: Player, sh: Dictionary) -> void:
	var c: Vector2 = sh.c
	var r: float = sh.r
	var dir: Vector2 = sh.dir
	var sw: float = sh.sw
	var ang := dir.angle() + sw * 0.16
	G.fx.slash(c + MID, ang, r * 0.98, 138.0, {"col": Pal.NINJA_B, "thick": 23.0, "life": 0.12, "sweep": sw, "art": A_SWING})
	G.fx.dust(p.position, 2, 50.0)


## 3타 회전베기, hit k (0 / 1): each half of the ring slash.
func _fx_b3(p: Player, sh: Dictionary) -> void:
	var c: Vector2 = sh.c
	var r: float = sh.r
	var dir: Vector2 = sh.dir
	var sw: float = sh.sw
	var k: int = sh.i
	var ang := dir.angle() + (PI if k == 1 else 0.0)
	G.fx.slash(c + MID, ang, r * 0.86, 215.0, {"col": Pal.NINJA, "thick": 25.0, "life": 0.14, "sweep": sw, "art": A_SWING})
	G.fx.play_arc(A_ISSEN, c + MID + Vector2(0.0, 8.0), r * 0.58, ang - sw * 1.9, ang + sw * 0.7, 15.0, 0.13, {"col": Pal.NINJA, "from": 1})      # (the turn itself, tighter and a little behind)
	if k == 0:
		G.fx.dust(p.position, 3, 80.0)


## 3타 lands back on the floor.
func _fx_b3_land(p: Player) -> void:
	p.pop_squash(1.12, 0.88)
	G.fx.dust(p.position, 5, 110.0)


## 4타 일섬, the hand closes on the hilt: a glint just before the body vanishes.
func _fx_b4_glint(p: Player) -> void:
	var h := p.hand_world()
	G.fx.play(A_GLINT, h, Vector2(p.facing, 0.0), 32.0, 0.1, {"col": Pal.NINJA, "flip": p.facing < 0})


## 4타 일섬, the cut: streak along the path, three afterimages, dust at both ends.
## stay = the no-travel variant (the body did not move; `to` is the far end of the cut).
func _fx_b4_streak(p: Player, from: Vector2, to: Vector2, stay: bool) -> void:
	var up := Vector2(0.0, -44.0)
	var d := (to - from).normalized()
	_line(from + up - d * 24.0, to + up + d * 30.0, 46.0, 0.18)
	G.fx.dust(from, 5, 120.0)
	G.fx.shake(0.12, 0.5)
	if stay:
		return
	_wipe(from, d, 0.2, 46.0)
	G.fx.dust(to, 5, 120.0)


## 4타 일섬, 60 ms after the cut: the line opens on every enemy that was cut (pts = their chests).
func _fx_b4_cuts(pts: PackedVector2Array, dir: Vector2) -> void:
	var i := 0
	for c in pts:
		var way := dir.rotated(0.2 if i % 2 == 0 else -0.27)      # (no two of them on one line)
		_line(c - way * (66.0 - 9.0 * (i % 3)), c + way * (74.0 - 6.0 * (i % 3)), 24.0, 0.17)
		G.fx.sparks(c, dir, 4, Pal.NINJA, 520.0, 0.5, 0.18, 3.0)
		i += 1


## 무영 잔영: the shadow repeats a basic strike — the same shape, drawn in ink.
func _fx_echo(sh: Dictionary) -> void:
	var c: Vector2 = sh.c
	var r: float = sh.r
	var dir: Vector2 = sh.dir
	var sw: float = sh.sw
	# the echo of a swing: the same razor, but dry and all of it ink
	var dry := {"mode": Brush.FLAT, "col": Pal.DARK, "from": 1}
	match int(sh.k):
		SECTOR:
			var half: float = sh.half
			G.fx.play_arc(A_SWING, c + MID, r * 0.9, dir.angle() - half * sw, dir.angle() + half * sw, 25.0, 0.13, dry)
		CIRCLE:
			var k: int = sh.i
			var mid := dir.angle() + (PI if k == 1 else 0.0)
			G.fx.play_arc(A_SWING, c + MID, r * 0.84, mid - 1.8 * sw, mid + 1.8 * sw, 23.0, 0.14, dry)
		CAPSULE:
			var b: Vector2 = sh.b
			G.fx.play_line(A_ISSEN, c + Vector2(0.0, -40.0), b + Vector2(0.0, -40.0), 32.0, 0.14, dry)


# --- fx hooks: job-only augments ----------------------------------------------------------------------------

## 뚫고 또 뚫기: the hand is already back on the hilt.
func _fx_relay(p: Player) -> void:
	G.fx.play(A_GLINT, p.hand_world(), Vector2(p.facing, 0.0), 40.0, 0.14, {"col": Pal.NINJA, "flip": p.facing < 0})
	G.fx.play(A_POOL, p.position, Vector2.RIGHT, 40.0, 0.16, {"under": true})


## 표식 회복: two short strokes rise off him.
func _fx_mend(p: Player) -> void:
	G.fx.sparks(p.chest() + Vector2(0.0, -18.0), Vector2.UP, 2, Pal.HEAL, 190.0, 0.5, 0.24, 3.0)


## 연막: it bursts at his feet and a bank of it rolls out low, under the bodies, to the radius it stops them in.
func _fx_smoke(at: Vector2, r: float) -> void:
	G.fx.play(A_SMOKE, at + Vector2(0.0, -4.0), Vector2.RIGHT, r * 0.74, 0.44, {"col": Pal.NINJA, "under": true})


## 표창 in flight: a four-pointed star with a hole, turning.
static func _draw_star(ci: Projectile) -> void:
	var c := Vector2(0.0, -ci.height)
	Brush.put(ci, A_STAR, 0, 0, c, Vector2.from_angle(ci.age * 26.0), 14.0, Pal.NINJA)


# --- fx hooks: 기습 / 표식 ------------------------------------------------------------------------------------

## 기습 armed (after 일섬 or the skill): the blade and eye read it from then on.
func _fx_ambush_ready(p: Player) -> void:
	G.fx.play(A_GLINT, p.hand_world(), Vector2(p.facing, 0.0), 30.0, 0.13, {"col": Pal.NINJA, "flip": p.facing < 0})


## 기습 spent: the strike that connects, at the first enemy's chest.
func _fx_ambush_hit(at: Vector2) -> void:
	G.fx.play(A_GLINT, at, Vector2.RIGHT, 62.0, 0.14, {"mode": Brush.GOLD})


## 표식 폭발 at ground point c, true radius r, `hits` enemies caught. e = the marked enemy if alive.
func _fx_mark_pop(c: Vector2, r: float, hits: int, e: Enemy) -> void:
	var m := (e.chest() if e != null else c + MID)
	var way := Vector2.from_angle(G.rng_fx.randf_range(-0.3, 0.3))
	if not G.fx.piled(A_POP, m, r * 0.86):
		G.fx.play(A_POP, m, way, r * 0.86, 0.2, {"col": Pal.NINJA})
	if hits > 0:
		G.fx.hitstop(0.02)
		G.haptic(1)


## A wait was cut (무영 표식 → skill, legacy 기습 → its own timer).
func _fx_refund(p: Player) -> void:
	G.fx.sparks(p.chest() + Vector2(0.0, -30.0), Vector2.UP, 2, Pal.NINJA, 160.0, 0.4, 0.2, 2.0)


# --- fx hooks: 그림자 난무 -----------------------------------------------------------------------------------

## Cast: the seal crouch. Smoke ring; the camera holds on the cast point; awakened dims the world.
func _fx_skill_begin(p: Player) -> void:
	G.fx.play(A_POOL, p.position, Vector2.RIGHT, 58.0, 0.26, {"col": Pal.NINJA, "under": true})
	G.fx.dust(p.position, 7, 130.0)
	p.world.cam_focus = p.position + Vector2(0.0, -30.0)
	if awakened:
		G.fx.dim(0.45)


## Blink i of n: left `from`, appeared at `to` and cut enemy e. The line stays pinned on e.
func _fx_skill_cut(p: Player, e: Enemy, from: Vector2, to: Vector2, i: int, _n: int) -> void:
	var ang := deg_to_rad(CUT_ANG[i % CUT_ANG.size()])
	if p.facing < 0:
		ang = PI - ang
	_wipe(from, to - from)
	_pin_line(e, _sk_pin, ang, 80.0)
	var c := e.chest()
	_line(from + MID, to + MID, 17.0, 0.11, 1)
	G.fx.slash(to + MID, (c - (to + MID)).angle(), 52.0, 130.0, {"col": Pal.NINJA, "thick": 19.0, "life": 0.1, "sweep": float(p.facing), "art": A_SWING})
	G.fx.sparks(c, Vector2(cos(ang), sin(ang)), 4, Pal.NINJA, 520.0, 0.5, 0.16, 2.5)
	G.fx.hitstop(0.018)
	G.fx.shake(0.08, 0.5)


## 납도: gone from `from`, standing at `to` with the back turned; the world slows for `hold` seconds.
func _fx_skill_sheathe(p: Player, from: Vector2, to: Vector2, hold: float) -> void:
	_wipe(from, to - from)
	G.fx.play(A_POOL, to, Vector2.RIGHT, 46.0, 0.2, {"col": Pal.NINJA, "under": true})
	G.fx.slowmo(SK_SLOW, hold)


## "착": the detonation. spots = ground points of every cut enemy, r = pop radius.
func _fx_skill_finish(p: Player, spots: PackedVector2Array, r: float) -> void:
	Feel.auto_frame(2, p.chest())
	G.fx.hitstop(0.11, true)
	G.fx.shake(0.6)
	G.fx.zoom_punch(0.06)
	G.fx.dim(0.0)
	G.fx.flash(Pal.LIGHT, 0.3, 0.08)
	G.fx.play(A_GLINT, p.hand_world(), Vector2(p.facing, 0.0), 34.0, 0.14, {"col": Pal.NINJA, "flip": p.facing < 0})
	var mid := Vector2.ZERO
	var i := 0
	for c in spots:
		mid += c
		if not G.fx.piled(A_BLOOM, c + MID, r * 1.12):
			G.fx.play(A_BLOOM, c + MID, Vector2.from_angle(0.5 * float(i % 3) - 0.4), r * 1.12, 0.24, {"col": Pal.NINJA, "hand": i % 2})
		i += 1
	if awakened and not spots.is_empty():
		_moon_cut(mid / float(spots.size()) + Vector2(0.0, -200.0), -20.0, 0.4)


## The cast is over (also when it is cut short): release the camera and the dim.
func _fx_skill_end(p: Player) -> void:
	p.world.cam_focus = null
	G.fx.dim(0.0)


## Nobody in reach: the dashing cut starts.
func _fx_dash_cut_begin(p: Player) -> void:
	G.fx.dust(p.position, 6, 130.0)


## The dashing cut: one long line from `from` to `to`.
func _fx_dash_cut(p: Player, from: Vector2, to: Vector2) -> void:
	var up := Vector2(0.0, -40.0)
	_line(from + up, to + up, 44.0, 0.18)
	_wipe(from, to - from, 0.2, 46.0)
	G.fx.shake(0.15, 0.5)


## The skill / legacy skill refused to cast: nobody in range.
func _fx_no_target(p: Player) -> void:
	if G.ui != null and G.ui.has_method("toast"):
		G.ui.toast("대상 없음")
	else:
		G.fx.text(p.chest() + Vector2(0.0, -40.0), "대상 없음", Pal.MID, 20, 0.6)


# --- fx hooks: legacy 그림자 베기 / 기습 -----------------------------------------------------------------------

func _fx_sub_begin(p: Player) -> void:
	G.fx.dust(p.position, 5, 110.0)
	G.fx.play(A_POOL, p.position, Vector2.RIGHT, 48.0, 0.44, {"col": Pal.NINJA, "under": true})     # his shadow stays on the place he comes back to


## Legacy blink i of n: same reading as the main skill's cut, smaller.
func _fx_sub_cut(p: Player, e: Enemy, from: Vector2, to: Vector2, i: int, _n: int) -> void:
	var ang := deg_to_rad(CUT_ANG[i % CUT_ANG.size()])
	if p.facing < 0:
		ang = PI - ang
	_wipe(from, to - from)
	_pin_line(e, _sk_pin, ang, 70.0)
	_line(from + MID, to + MID, 17.0, 0.11, 1)
	G.fx.sparks(e.chest(), Vector2(cos(ang), sin(ang)), 4, Pal.NINJA, 480.0, 0.5, 0.16, 2.5)
	G.fx.hitstop(0.018)
	G.fx.shake(0.08, 0.5)


func _fx_sub_return(p: Player, from: Vector2, to: Vector2) -> void:
	_wipe(from, to - from)
	_line(from + MID, to + MID, 17.0, 0.11, 1)


func _fx_sub_finish(_pl: Player, spots: PackedVector2Array) -> void:
	for c in spots:
		G.fx.play(A_BLOOM, c + MID, Vector2.RIGHT, 58.0, 0.2, {"col": Pal.NINJA})


func _fx_legacy_ambush_ready(p: Player) -> void:
	G.fx.play(A_GLINT, p.hand_world(), Vector2(p.facing, 0.0), 30.0, 0.13, {"col": Pal.NINJA, "flip": p.facing < 0})


func _fx_legacy_ambush_hit(at: Vector2) -> void:
	G.fx.play(A_GLINT, at, Vector2.RIGHT, 62.0, 0.14, {"mode": Brush.GOLD})


# --- fx hooks: 각성 「무영」 ------------------------------------------------------------------------------------

## 0.00 — bars in, the camera locks on the hero, the world darkens.
func _fx_cine_begin(p: Player) -> void:
	G.fx.letterbox(true)
	G.fx.dim(0.25)
	p.world.cam_focus = p.position + Vector2(0.0, -40.0)


## Every frame of the cinematic (t = seconds in): the zoom curve 1.0 → 1.35 → 1.5 → 1.2 → 1.0.
func _fx_cine_frame(_pl: Player, t: float) -> void:
	var z := 1.0
	if t < 0.60:
		z = lerpf(1.0, 1.35, Mx.ease(Mx.E.OUT_QUAD, t / 0.60))
	elif t < 0.95:
		z = lerpf(1.35, 1.5, (t - 0.60) / 0.35)
	elif t < 1.45:
		z = 1.2
	else:
		z = lerpf(1.2, 1.0, clampf((t - 1.45) / 0.35, 0.0, 1.0))
	G.fx.zoom_punch(z - 1.0)


## 0.25 — kneeling in the seal: the foot shadow spreads into a pool (rx 120), which from 0.60 rises
## behind the hero as a 1.3x silhouette and at 0.95 slams into the body. t0 = cinematic start (G.t).
func _fx_cine_kneel(p: Player, t0: float) -> void:
	G.fx.dim(0.5)
	var at := p.position
	var sx := float(p.facing)
	var jj := Rig.Joints.new()
	Rig.solve(LOOM, jj, 1.3)
	var paint := func(ci: CanvasItem, _u: float) -> void:
		var t := G.t - t0
		if t > 0.97:
			return
		var grow := Mx.ease(Mx.E.OUT_CUBIC, clampf((t - 0.25) / 0.35, 0.0, 1.0))
		var rise := Mx.ease(Mx.E.IN_OUT_CUBIC, clampf((t - 0.60) / 0.30, 0.0, 1.0))
		var slam := Mx.ease(Mx.E.IN_CUBIC, clampf((t - 0.90) / 0.05, 0.0, 1.0))
		var beat := maxf(0.0, 1.0 - absf(t - 0.66) / 0.09) + 1.3 * maxf(0.0, 1.0 - absf(t - 0.84) / 0.09)        # the two heartbeats go through it
		var rx := 120.0 * grow * (1.0 - 0.45 * rise) * (1.0 + 0.2 * beat)
		if rx > 8.0:
			Brush.put(ci, A_POOL, 1 + int(t * 9.0) % 2, 0, at, Vector2.RIGHT, rx * 0.54, Pal.NINJA)
		if rise > 0.0:
			var back := Vector2(-sx * 34.0 * (1.0 - slam), -10.0 * (1.0 - slam))
			var sc := lerpf(1.0, 0.77, slam)
			ci.draw_set_transform(at + back + Vector2(0.0, 8.0 * (1.0 - rise)), 0.0, Vector2(sx * sc * lerpf(0.45, 1.0, rise), sc * rise))      # (drawn up out of it, narrow at first: no feet below the pool)
			Rig.draw_flat(ci, jj, Pal.DARK)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	G.fx.custom(paint, 1.2, true)


## 0.60 / 0.78 — the two heartbeats while the silhouette rises (k = 0, 1).
func _fx_cine_pulse(_pl: Player, k: int) -> void:
	G.fx.shake(0.15 + 0.1 * k)


## 0.95 — the silhouette slams into the body. The awakened look switches on here.
func _fx_cine_slam(p: Player) -> void:
	_look_awake = true
	G.fx.impact_frame(2)
	G.fx.hitstop(0.08, true)
	G.fx.shake(0.8)
	G.fx.flash(Pal.LIGHT, 0.5, 0.12)
	G.fx.dim(0.2)
	G.fx.play(A_BLOOM, p.chest(), Vector2.RIGHT.rotated(-0.35), 150.0, 0.34, {"col": Pal.AWAKEN, "under": true})


## 1.10 — the crossed blades snap apart: a slash across the whole view, the moon cut, the title.
func _fx_cine_cross(p: Player) -> void:
	var c := p.chest()
	var a0 := deg_to_rad(-20.0)
	var d := Vector2(cos(a0), sin(a0))
	G.fx.play_line(A_ISSEN, c - d * 470.0, c + d * 470.0, 74.0, 0.36, {"col": Pal.AWAKEN, "under": true})      # (under him: his face stays free)
	_moon_cut(p.position + Vector2(0.0, -230.0), -20.0, 0.4)
	G.fx.shake(0.45)
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(c + Vector2(0.0, -150.0), awaken_name, Pal.AWAKEN, 58, 1.4)
		G.fx.text(c + Vector2(0.0, -100.0), "닌자 각성", Pal.DARK, 26, 1.4)


## 1.45 — bars out, the light comes back.
func _fx_cine_out(_pl: Player) -> void:
	G.fx.letterbox(false)
	G.fx.dim(0.0)


## 1.80 — the camera is released (also when the Director ends the cinematic early).
func _fx_cine_end(p: Player) -> void:
	p.world.cam_focus = null
	G.fx.dim(0.0)


## The awakened kit switches on (after the cinematic, or directly when a run starts awakened).
func _fx_awaken_on(_pl: Player) -> void:
	_look_awake = true


## 무영 잔영: an ink shadow that replays the hero's pose and place from 0.15 s earlier. A world
## extra (freed by World.clear_all on every stage change, re-made by _look_tick).
class Shade extends Node2D:
	const CAP := 40
	var dead: bool = false
	var src: Player = null
	var _j: Array = []
	var _pos := PackedVector2Array()
	var _z := PackedFloat32Array()
	var _face := PackedInt32Array()
	var _at := PackedFloat32Array()
	var _on := PackedByteArray()
	var _head: int = -1
	var _n: int = 0
	var _show: int = -1

	func _init() -> void:
		z_index = -1                      # always behind the bodies
		for i in CAP:
			_j.append(Rig.Joints.new())
		_pos.resize(CAP)
		_z.resize(CAP)
		_face.resize(CAP)
		_at.resize(CAP)
		_on.resize(CAP)

	func tick(_dt: float) -> void:
		if not is_instance_valid(src):
			dead = true
			return
		_head = (_head + 1) % CAP
		(_j[_head] as Rig.Joints).copy_from(src.j)
		_pos[_head] = src.position
		_z[_head] = src.z
		_face[_head] = src.facing
		_at[_head] = G.t
		_on[_head] = 0 if (src.cloaked or src.dead) else 1
		_n = mini(_n + 1, CAP)
		var want := G.t - 0.15
		_show = -1
		for k in _n:
			var i := (_head - k + CAP) % CAP
			if _at[i] <= want:
				_show = i
				break
		if _show >= 0:
			position = _pos[_show]
		queue_redraw()

	func _draw() -> void:
		if _show < 0 or _on[_show] == 0 or not is_instance_valid(src):
			return
		var jj: Rig.Joints = _j[_show]
		draw_set_transform(Vector2(0.0, -_z[_show]), 0.0, Vector2(float(_face[_show]), 1.0))
		# the shadow that follows: one clean thin-line copy in the job's accent (nothing see-through,
		# no halo): it reads as his shadow, never as one more body and never as a pile on him
		Rig.draw_flat(self, jj, Pal.NINJA, Rig.LW * 0.5)
		Rig.draw_blade(self, jj, 40.0, 2.0, Pal.NINJA, true, 7.0, 0.8)
		Rig.draw_blade(self, jj, 22.0, 2.0, Pal.NINJA, false, 7.0, 0.8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
