extends Job
## 해적 (Pirate) · 화약 난투꾼 — "칼로 묻히고, 총으로 터뜨린다."
##
## Loop: cutlass hits stack 화약 (powder) on enemies → any EXPLOSION hit ignites it (점화; five
## stacks = 대폭발) → whatever the player kills explodes (유폭) and chains. A slow, sturdy bruiser
## that trades through super armor.
##   basic    S1 가로베기 → S2 올려베기 → S3 내려찍기 → S4 영거리 사격 (piercing bullet + blast)
##   skill    화약통 폭파: kick a keg, shoot it. Awakened: + 유령선 일제 포격 (five shells)
##   trait    유폭: kills explode 0.15 s later and chain; bosses / elites pop once per HP step
##   legacy   yupok (trait) · powder (basic) · keg (sub skill): hook-only, on any main job
##   전용 증강  eight job-only augments: traits() / on_trait(), numbers TR_*. Each only changes a number, a
##            flag or an action of THIS instance (built anew every run), so a replayed run gets it back.
##
## Layout: rules, numbers, poses and timing sit above the LOOK banner. Every drawing call, every
## G.fx call and every screen effect sits below it, one `_fx_*` function per moment. Hitstop and
## slow-mo are game time, so they stay with the logic (G.fx.hitstop — the kit's freeze budget, shared with every other blow — / add_slowmo); shake,
## zoom and flash amounts are the constants below, read by the `_fx_*` functions.

const KegScript := preload("res://src/jobs/pirate_keg.gd")

# ---- 화약 / 점화 / 대폭발 -----------------------------------------------------------------------------
const POWDER := &"powder"
const POWDER_MAX := 5
const POWDER_DUR := 6.0
const B_MULT: Array[float] = [0.9, 0.9, 1.2, 1.0]        # three cuts and the bullet ...
const BLAST_MULT := 0.6              # ... and what bursts where the bullet ends
const WAVE_MULT := 0.4               # awakened: the slam runs on along the ground
const IGNITE_MULT := 0.2             # one 화약 that catches fire
const BIG_MULT := 1.5                # five of them at once
const YUPOK_R := 80.0
const YUPOK_MULT := 0.7
const POP_MULT := 1.5                # an elite or a boss that has lost a piece of its life
const IGNITE_GAP := 0.2              # one 점화 per enemy per 0.2 s
const BIG_R_AWAKE := 120.0
const BIG_KNOCK := 60.0
const BIG_STOP := 0.060
const BIG_SHAKE := 0.30
const BIG_STAGGER := 0.06            # simultaneous 대폭발 go off as a rapid chain, not as one frame
# ---- 유폭 ---------------------------------------------------------------------------------------------
const YUPOK_DELAY := 0.15
const YUPOK_HP_FRAC := 0.05
const YUPOK_BONUS_CAP := 2.0         # × ATK
const YUPOK_R_AWAKE := 110.0
const YUPOK_MULT_AWAKE := 1.0
const CHAIN_STOP := 0.025
const CHAIN_STOP_GAP := 0.08
const CHAIN_SHAKE := 0.15
const AWAKE_CD := 8.0
const AWAKE_REFUND := 0.4            # skill cooldown cut per 유폭 / 대폭발 once awakened ...
const AWAKE_REFUND_CAP := 2.4        # ... and all of them together, from one cast to the next
# ---- basic combo (durations at attack speed 1; cw / strike are fractions) ------------------------------
const S_DUR: Array[float] = [0.40, 0.42, 0.52, 0.70]
const S_CW: Array[float] = [0.70, 0.70, 0.72, 0.80]
const S_STRIKE: Array[float] = [0.30, 0.32, 0.40, 0.32]
const S_STOP: Array[float] = [0.045, 0.055, 0.080, 0.110]
const S_SHAKE: Array[float] = [0.18, 0.22, 0.38, 0.55]
const S_REACH: Array[float] = [78.0, 74.0, 84.0]
const S_HALF: Array[float] = [70.0, 58.0, 65.0]
const SWING_LEAD := 0.07             # the crescent and the whoosh start with the blade snap, just before the strike
const S4_T_COCK := 0.15
const S4_T_RECOIL := 0.38
const S4_RANGE := 320.0
const S4_RADIUS := 16.0
const S4_BLAST_R := 70.0
const S4_SPREAD := 14.0              # degrees between the three awakened bullets
const WAVE_LEN := 160.0
const WAVE_HALF := 34.0
const WAVE_DELAY := 0.06
const GUN_LEN := 18.0
const GUN_LEN_AWAKE := 24.0
const BLADE_LEN := 40.0
const RUN_RATE := 0.94               # a long rolling step: the run cycle against Player.RUN_PHASE_PER_PX
# ---- skill: 화약통 폭파 (seconds; the action is not attack-speed scaled) --------------------------------
const KEG_DUR := 0.90
const KEG_T_KICK := 0.12
const KEG_T_LAND := 0.48
const KEG_T_SHOT := 0.58
const KEG_T_FREE := 0.70
const KEG_ARMOR_TO := 0.60
const KEG_RANGE := 380.0
const KEG_CLUSTER := 140.0
const KEG_AHEAD := 240.0
const KEG_R := 140.0
const KEG_MULT := 4.2
const KEG_MULT_AWAKE := 4.7
const KEG_FLY := 0.36
const KEG_APEX := 90.0
const KEG_LAUNCH := 90.0
const KEG_KNOCK := 220.0
const KEG_KICK_STOP := 0.040
const KEG_KICK_SHAKE := 0.15
const KEG_STOP := 0.100
const KEG_SHAKE := 0.80
const KEG_ZOOM := 0.06
const KEG_SLOW := 0.30               # decisive blow: the launched bodies hang for a moment
const KEG_SLOW_SEC := 0.16
# ---- awakened skill: 유령선 일제 포격 -------------------------------------------------------------------
const SHELL_OFFSETS: Array[float] = [-180.0, -90.0, 0.0, 90.0, 180.0]
const SHELL_FIRST := 0.25            # after the detonation: the ship appears, first marker
const SHELL_LEAD := 0.30             # marker → impact
const SHELL_GAP := 0.12
const SHELL_R := 90.0
const SHELL_MULT := 1.25
const SHELL_LAUNCH := 40.0
const SHELL_KNOCK := 90.0
const SHELL_STOP := 0.030
const SHELL_SHAKE := 0.30
const SHELL_SEEK := 150.0            # a shell looks this far from its slot for something to land on …
const SHELL_NUDGE := 70.0            # … and shifts at most this far toward it (decided when its marker appears)
# ---- legacy skill: 화약통 투척 ---------------------------------------------------------------------------
const LEG_YUPOK := 0.5             # legacies: a fallen body bursts; a body hit by five basics bursts
const LEG_POWDER := 0.45
const SUB_CD := 12.0
const SUB_DUR := 0.30
const SUB_T_RELEASE := 0.15
const SUB_RANGE := 300.0
const SUB_AHEAD := 200.0
const SUB_FLY := 0.35
const SUB_APEX := 80.0
const SUB_FUSE := 0.40
const SUB_R := 110.0
const SUB_MULT := 4.0
const SUB_LAUNCH := 70.0
const SUB_KNOCK := 180.0
const SUB_STOP := 0.080
const SUB_SHAKE := 0.60
# ---- 전용 증강 (job-only augments: traits()) ---------------------------------------------------------------
const TR_KEG2 := 0.7                 # 화약통 두 개: the second keg's share of the blast ...
const TR_KEG2_GAP := 0.16            # ... seconds after the first
const TR_KEG2_APART := 150.0         # ... on the thickest group at least this far from it ...
const TR_KEG2_SIDE := 80.0           # ... or, with nobody there, this far beside it
const TR_PULL_R := 240.0             # 끌어오는 화약통: who is pulled (× area) ...
const TR_PULL := 120.0               # ... and how far at most
const TR_SHOT2 := 0.8                # 두 발 쏘기: the second shot's share ...
const TR_SHOT2_T := 0.50             # ... at this fraction of S4
const TR_POWDER := 1.7               # 센 화약: × the damage of 점화 and 대폭발 ...
const TR_POWDER_R := 1.3             # ... and × the radius of a 대폭발
const TR_POP := 1.4                  # 더 큰 폭발: × the radius and × the damage of 유폭
const TR_RUM := 0.008                # 터뜨리고 회복: share of max health per body the keg hit ...
const TR_RUM_MAX := 5                # ... for at most so many bodies a cast
const TR_STEADY := 0.40              # 버티며 쏘기: damage cut during S3 and S4
const TR_RUSH := 0.30                # 터지면 빨라지기: running speed ...
const TR_RUSH_TIME := 2.0            # ... for so long after a body or a keg blew up (a new blast renews it)
# ---- awakening cinematic (seconds) ----------------------------------------------------------------------
const CINE_DUR := 1.80
const CINE_T_STAB := 0.25
const CINE_T_EYE := 0.90
const CINE_T_SHOT := 1.00
const CINE_T_TITLE := 1.15
const CINE_T_RAMP := 1.60
## The awakened form's own epithet (spec §6 / §8). The Job contract has no field for it: the HUD
## shows awaken_title ("해적 각성") small and awaken_name huge, so this is offered for the art / UI pass.
const AWAKEN_EPITHET := "검은 돛의 주인"

const TAG_YUPOK := &"pirate_yupok"
const TAG_POP := &"pirate_pop"
const TAG_BIG := &"pirate_big"
const TAG_IGNITE := &"pirate_ignite"
const META_IGN := &"pirate_ign_t"
const META_POP := &"pirate_pop_i"

# ---- poses and clips (built once) -----------------------------------------------------------------------
## Idle: both arms hang, loose: the cutlass low in front of him, the pistol in the back hand. Nothing is across his face or his neck.
static var STANCE_P: PackedFloat32Array = Rig.pose({
	"torso": -4, "head": 2, "armF": 20, "elbowF": 18, "weaponF": 22, "armB": -12, "elbowB": 15,
	"legF": 14, "kneeF": 6, "legB": -12, "kneeB": 4,
})
static var RUN_P: Dictionary = Rig.run_style({"stride": 40.0, "lean": 4.0, "arm_swing": 18.0, "elbow": 32.0, "knee": 48.0, "bob": 2.6,
	"sink": 3.5, "twist": 5.0, "spine": 4.0, "sq": 0.045, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * RUN_RATE)})

# ---- how he moves: a man who has never stood on a floor that keeps still -----------------------------------
## He casts off: the body stays behind for a moment, then it goes over his feet and he falls into the first step.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -15, "spine": -12, "head": 10, "armF": 26, "elbowF": 20, "weaponF": 26, "armB": 34, "elbowB": 26, "rootY": 3, "squash": -0.07, "twist": -4}},
	{"t": 0.42, "p": {"torso": 17, "spine": 9, "head": -12, "armF": -14, "elbowF": -8, "weaponF": -26, "armB": -30, "rootY": 2, "squash": -0.05, "twist": 4}, "e": "in_out_sine"},
	{"t": 0.7, "p": {"torso": -5, "spine": -3, "head": 4, "armF": 7, "weaponF": 10, "armB": 6, "rootY": -1, "squash": 0.03}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armF": 0.05, "weaponF": 0.1, "head": 0.05}})
## He stops and the deck goes on: back onto the heels, over onto the toes, back again, and still.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -22, "spine": -12, "head": 12, "armF": 42, "elbowF": 46, "weaponF": 16, "armB": -54, "elbowB": 20, "rootX": -11, "rootY": 5, "squash": -0.06, "twist": -5}},
	{"t": 0.1, "p": {"torso": -25, "spine": -14, "head": 14, "armF": 48, "elbowF": 42, "weaponF": 20, "armB": -66, "elbowB": 24, "rootX": -12, "rootY": 4, "squash": -0.04, "twist": -5}, "e": "out_quad"},
	{"t": 0.36, "p": {"torso": 21, "spine": 12, "head": -14, "armF": 24, "elbowF": 50, "weaponF": 14, "armB": 62, "elbowB": 22, "rootX": 9, "rootY": -2, "squash": 0.05, "twist": 5}, "e": "in_out_sine"},
	{"t": 0.6, "p": {"torso": -11, "spine": -6, "head": 8, "armF": 9, "elbowF": 8, "weaponF": -6, "armB": -26, "rootX": -5, "rootY": 1, "squash": -0.02, "twist": -2}, "e": "in_out_sine"},
	{"t": 0.82, "p": {"torso": 4, "spine": 2, "head": -3, "armF": -2, "weaponF": 3, "armB": 9, "rootX": 2}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armB": 0.05, "head": 0.04, "weaponF": 0.05}})
## Going about, like a boat: he heels far over the old way, hangs there on one bent leg, and swings through.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -13, "spine": -10, "head": 8, "armF": 34, "elbowF": 10, "weaponF": 30, "armB": 26, "elbowB": 20, "rootY": 2, "squash": -0.07, "twist": -5}},
	{"t": 0.5, "p": {"torso": 15, "spine": 8, "head": -10, "armF": -12, "weaponF": -22, "armB": -26, "rootY": 1, "squash": -0.04, "twist": 4}, "e": "in_out_sine"},
	{"t": 0.76, "p": {"torso": -4, "spine": -2, "head": 3, "armF": 5, "weaponF": 8, "armB": 6, "squash": 0.02}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"weaponF": 0.08, "head": 0.04}})
## Struck: his first thought is his hat. The gun hand claps it to his head and stays there while he staggers back over
## one leg and then the other; the cutlass flies wherever it likes.
static var M_HURT_B: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {"torso": -27, "spine": -28, "head": -12, "armF": 112, "elbowF": 24, "weaponF": 48, "strAF": 0.1, "armB": 212, "elbowB": -62, "weaponB": 40,
		"legF": 52, "kneeF": 60, "legB": -12, "kneeB": 6, "rootX": -8, "squash": 0.06, "headSq": 0.1, "twist": -5}},
	{"t": 0.24, "hold": true, "p": {"torso": -33, "spine": -31, "head": -16, "armF": 124, "weaponF": 62, "legF": 58, "kneeF": 72, "rootX": -11, "squash": 0.03}},
	{"t": 0.5, "p": {"torso": -14, "spine": -2, "head": 4, "armF": 58, "elbowF": 40, "weaponF": 78, "armB": 208, "elbowB": -72, "weaponB": 44,
		"legF": -4, "kneeF": 30, "legB": -34, "kneeB": 22, "rootX": -9, "squash": -0.06, "twist": -2}, "e": "in_out_sine"},
	{"t": 0.74, "p": {"torso": 17, "spine": 14, "head": 12, "armF": 26, "elbowF": 50, "weaponF": 40, "armB": 196, "elbowB": -78, "weaponB": 48,
		"legF": 26, "kneeF": 34, "legB": -26, "kneeB": 24, "rootX": -2, "squash": -0.11, "headSq": -0.06}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": -2, "spine": 1, "armB": 24, "elbowB": 30}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "weaponF": 0.05}})
static var M_HURT_F: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {"torso": 24, "spine": -30, "head": -24, "armF": 84, "elbowF": 6, "weaponF": 24, "strAF": 0.08, "armB": 226, "elbowB": -66, "weaponB": 40,
		"legF": 26, "kneeF": 24, "legB": -36, "kneeB": 74, "rootX": 7, "squash": 0.06, "headSq": 0.1, "twist": 5}},
	{"t": 0.24, "hold": true, "p": {"torso": 30, "spine": -33, "head": -30, "armF": 92, "weaponF": 34, "legB": -42, "rootX": 10, "squash": 0.03}},
	{"t": 0.62, "p": {"torso": 35, "spine": 18, "head": 8, "armF": 46, "elbowF": 4, "weaponF": -14, "armB": 200, "elbowB": -70, "weaponB": 46,
		"legF": 48, "kneeF": 56, "legB": -36, "kneeB": 8, "rootX": 6, "squash": -0.13, "headSq": -0.06}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": 4, "spine": 3, "armF": 26, "elbowF": 24, "armB": 26, "elbowB": 30}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "weaponF": 0.04}})

## The opening: one foot up on a rail that is not there, he looks them over through his spyglass (it is pulled out in two
## clicks and clapped shut again: _draw_glass); then the cutlass comes over his head and points: that way. And down it goes again.
const OP_SHUT := 0.40
const OP_CUT := 0.53
const OP_REST := 0.87
static var C_OPEN: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {"torso": 13, "spine": 9, "head": -8, "armF": -46, "elbowF": 98, "weaponF": -122, "armB": 90, "elbowB": 62, "weaponB": -60,
		"legF": 44, "kneeF": 34, "legB": -22, "kneeB": 0, "rootX": 3, "twist": -3}},
	{"t": 0.16, "p": {"torso": 16, "spine": 10, "head": -4, "armF": -46, "elbowF": 98, "weaponF": -120, "armB": 94, "elbowB": 58, "weaponB": -60,
		"legF": 46, "kneeF": 38, "legB": -23, "kneeB": 0, "rootX": 5, "twist": -4}, "e": "in_out_sine"},
	{"t": 0.32, "p": {"torso": 19, "spine": 12, "head": -10, "armF": -48, "elbowF": 98, "weaponF": -124, "armB": 92, "elbowB": 62, "weaponB": -60,
		"legF": 48, "kneeF": 44, "legB": -24, "kneeB": 0, "rootX": 7, "twist": -4}, "e": "in_out_sine"},
	{"t": 0.45, "p": {"torso": -18, "spine": -16, "head": 6, "armF": 168, "elbowF": 34, "weaponF": -2, "armB": 34, "elbowB": 66, "weaponB": 0,
		"legF": 30, "kneeF": 10, "legB": -14, "kneeB": 14, "rootX": -5, "squash": 0.07, "twist": -6}, "e": "in_out_quad"},
	{"t": OP_CUT, "p": {"torso": 21, "spine": 13, "head": -16, "armF": 92, "elbowF": -4, "weaponF": 2, "strAF": 0.14, "armB": -52, "elbowB": 34,
		"legF": 52, "kneeF": 46, "legB": -40, "kneeB": 0, "rootX": 10, "squash": -0.09, "twist": 8}, "e": "in_cubic", "smear": 1},
	{"t": 0.6, "p": {"torso": 17, "spine": 9, "head": -14, "armF": 98, "elbowF": 0, "weaponF": 4, "strAF": 0.03, "armB": -46, "elbowB": 34,
		"legF": 50, "kneeF": 44, "legB": -38, "kneeB": 0, "rootX": 9, "squash": -0.05, "twist": 7}, "e": "out_back"},
	{"t": 0.74, "hold": true, "p": {"torso": 14, "head": -10, "armF": 101}},
	{"t": OP_REST, "p": {"torso": 3, "head": 6, "armF": 12, "elbowF": 26, "weaponF": 12, "armB": 6, "elbowB": 26, "legF": 22, "kneeF": 18, "legB": -18, "kneeB": 10, "squash": -0.05}, "e": "in_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03}})

## S1 가로베기: wound up behind the hip → flat cut to the front.
static var CLIP_S1: Array = _swing_clip(S_STRIKE[0], S_CW[0],
	{"torso": -12, "head": 6, "armF": -62, "elbowF": 30, "weaponF": -58, "armB": 16, "elbowB": 96, "legF": 20, "kneeF": 14, "legB": -18, "kneeB": 10, "rootX": -4},
	{"torso": 18, "head": -8, "armF": 100, "elbowF": 5, "weaponF": 5, "armB": -40, "elbowB": 30, "legF": 30, "kneeF": 16, "legB": -26, "kneeB": 6, "rootX": 10},
	{"torso": 21, "head": -8, "armF": 112, "elbowF": 8, "weaponF": 16, "armB": -46, "elbowB": 30, "legF": 30, "kneeF": 18, "legB": -26, "kneeB": 6, "rootX": 11},
	{"torso": 8, "armF": 60, "elbowF": 40, "weaponF": 20, "armB": -24, "elbowB": 24, "legF": 20, "kneeF": 10, "legB": -18, "rootX": 6})
## S2 올려베기: crouch with the blade low → rip upward, rising on the toes.
static var CLIP_S2: Array = _swing_clip(S_STRIKE[1], S_CW[1],
	{"torso": 24, "head": -10, "armF": 14, "elbowF": 12, "weaponF": 34, "armB": -30, "elbowB": 40, "legF": 34, "kneeF": 44, "legB": -22, "kneeB": 30},
	{"torso": -12, "head": 8, "armF": 165, "elbowF": 10, "weaponF": -10, "armB": -46, "elbowB": 20, "legF": 16, "kneeF": 4, "legB": -20, "kneeB": 2, "rootY": -5, "rootX": 4},
	{"torso": -15, "head": 10, "armF": 178, "elbowF": 14, "weaponF": -24, "armB": -50, "elbowB": 20, "legF": 14, "kneeF": 4, "legB": -20, "kneeB": 2, "rootY": -3, "rootX": 4},
	{"torso": -6, "armF": 120, "elbowF": 60, "weaponF": 30, "armB": -24, "elbowB": 20, "legF": 14, "legB": -14})
## S3 내려찍기: blade hauled overhead, chest open → slammed into the ground, body folded over it.
static var CLIP_S3: Array = _swing_clip(S_STRIKE[2], S_CW[2],
	{"torso": -20, "head": 12, "armF": 192, "elbowF": 40, "weaponF": -30, "armB": 62, "elbowB": 30, "legF": 32, "kneeF": 20, "legB": -14, "kneeB": 8, "rootY": -6},
	{"torso": 36, "head": -16, "armF": 40, "elbowF": 0, "weaponF": 0, "armB": -54, "elbowB": 24, "legF": 40, "kneeF": 52, "legB": -34, "kneeB": 14, "rootX": 16},
	{"torso": 39, "head": -16, "armF": 34, "elbowF": 0, "weaponF": -6, "armB": -58, "elbowB": 24, "legF": 42, "kneeF": 56, "legB": -34, "kneeB": 14, "rootX": 17},
	{"torso": 16, "armF": 70, "elbowF": 20, "weaponF": 10, "armB": -30, "elbowB": 24, "legF": 26, "kneeF": 24, "legB": -22, "rootX": 10})
## S4 영거리 사격: cutlass swept back out of the line, pistol cocked at the chest → arm punched
## straight out on the shot → the recoil throws the arm up and the body back. (The gun arm is
## re-aimed along the real aim and the pistol twirl is added in _s4_pose.)
static var CLIP_S4: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {}},
	{"t": S4_T_COCK, "p": {"torso": -4, "armF": -40, "elbowF": 30, "weaponF": 20, "armB": 70, "elbowB": 60, "legF": 18, "legB": -16}, "e": "out_quad"},
	{"t": S_STRIKE[3] - 0.07, "p": {"torso": -6, "armF": -44, "elbowF": 30, "weaponF": 20, "armB": 66, "elbowB": 70, "legF": 18, "legB": -16}},
	{"t": S_STRIKE[3], "p": {"torso": 8, "head": -4, "armF": -48, "elbowF": 26, "weaponF": 20, "armB": 92, "elbowB": 0, "legF": 24, "kneeF": 10, "legB": -22, "rootX": 4}, "e": "out_quad"},
	{"t": S4_T_RECOIL, "p": {"torso": -14, "head": -8, "armF": -30, "elbowF": 40, "weaponF": 20, "armB": 135, "elbowB": 35, "legF": 26, "kneeF": 4, "legB": -8, "kneeB": 16, "rootX": -14}, "e": "out_expo"},
	{"t": 0.50, "p": {"torso": -9, "head": -4, "armF": -20, "elbowF": 44, "weaponF": 20, "armB": 112, "elbowB": 40, "legF": 22, "legB": -10, "kneeB": 10, "rootX": -12}, "e": "out_quad"},
	{"t": S_CW[3], "p": {"torso": -4, "armF": 30, "elbowF": 90, "weaponF": 60, "armB": 40, "elbowB": 20, "rootX": -6}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
## ... with 두 발 쏘기: the gun comes down out of its first recoil, fires again and goes up a second time.
static var CLIP_S4_TWO: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {}},
	{"t": S4_T_COCK, "p": {"torso": -4, "armF": -40, "elbowF": 30, "weaponF": 20, "armB": 70, "elbowB": 60, "legF": 18, "legB": -16}, "e": "out_quad"},
	{"t": S_STRIKE[3] - 0.07, "p": {"torso": -6, "armF": -44, "elbowF": 30, "weaponF": 20, "armB": 66, "elbowB": 70, "legF": 18, "legB": -16}},
	{"t": S_STRIKE[3], "p": {"torso": 8, "head": -4, "armF": -48, "elbowF": 26, "weaponF": 20, "armB": 92, "elbowB": 0, "legF": 24, "kneeF": 10, "legB": -22, "rootX": 4}, "e": "out_quad"},
	{"t": S4_T_RECOIL, "p": {"torso": -12, "head": -8, "armF": -34, "elbowF": 38, "weaponF": 20, "armB": 126, "elbowB": 30, "legF": 26, "kneeF": 4, "legB": -10, "kneeB": 14, "rootX": -10}, "e": "out_expo"},
	{"t": TR_SHOT2_T - 0.035, "p": {"torso": -4, "head": -4, "armF": -40, "elbowF": 34, "weaponF": 20, "armB": 84, "elbowB": 34, "legF": 20, "legB": -16, "rootX": -6}, "e": "in_out_quad"},
	{"t": TR_SHOT2_T, "p": {"torso": 8, "head": -4, "armF": -48, "elbowF": 26, "weaponF": 20, "armB": 92, "elbowB": 0, "legF": 26, "kneeF": 12, "legB": -24, "rootX": 0}, "e": "out_quad"},
	{"t": TR_SHOT2_T + 0.06, "p": {"torso": -16, "head": -8, "armF": -28, "elbowF": 42, "weaponF": 20, "armB": 140, "elbowB": 36, "legF": 28, "kneeF": 4, "legB": -8, "kneeB": 18, "rootX": -16}, "e": "out_expo"},
	{"t": S_CW[3], "p": {"torso": -5, "armF": 20, "elbowF": 80, "weaponF": 50, "armB": 52, "elbowB": 26, "rootX": -8}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
## 화약통 폭파: leg cocked back → kick → settle → pistol raised at the keg → shot and recoil.
static var CLIP_KEG: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {"torso": 10, "head": -6, "armF": 44, "elbowF": 40, "weaponF": 40, "armB": -34, "elbowB": 30, "legF": -30, "kneeF": 46, "legB": 6, "kneeB": 12}},
	{"t": (KEG_T_KICK - 0.035) / KEG_DUR, "p": {"torso": 12, "head": -6, "armF": 44, "elbowF": 40, "weaponF": 40, "armB": -38, "elbowB": 30, "legF": -34, "kneeF": 52, "legB": 6, "kneeB": 12}},
	{"t": KEG_T_KICK / KEG_DUR, "p": {"torso": -16, "head": 8, "armF": 40, "elbowF": 60, "weaponF": 40, "armB": 50, "elbowB": 40, "legF": 85, "kneeF": 0, "legB": -6, "kneeB": 10, "rootX": 4}, "e": "out_quad"},
	{"t": 0.24 / KEG_DUR, "p": {"torso": -14, "head": 6, "armF": 40, "elbowF": 60, "weaponF": 40, "armB": 46, "elbowB": 40, "legF": 80, "kneeF": 4, "legB": -6, "kneeB": 10, "rootX": 4}},
	{"t": 0.40 / KEG_DUR, "p": {"torso": -2, "armF": -30, "elbowF": 40, "weaponF": 20, "armB": 60, "elbowB": 70, "legF": 20, "legB": -16}, "e": "in_out_quad"},
	{"t": KEG_T_LAND / KEG_DUR, "p": {"torso": 4, "head": -4, "armF": -40, "elbowF": 34, "weaponF": 20, "armB": 92, "elbowB": 0, "legF": 22, "legB": -20, "rootX": 2}, "e": "out_quad"},
	{"t": KEG_T_SHOT / KEG_DUR, "p": {"torso": 6, "head": -4, "armF": -42, "elbowF": 34, "weaponF": 20, "armB": 92, "elbowB": 0, "legF": 22, "legB": -20, "rootX": 3}},
	{"t": (KEG_T_SHOT + 0.05) / KEG_DUR, "p": {"torso": -14, "head": -8, "armF": -30, "elbowF": 40, "weaponF": 20, "armB": 132, "elbowB": 34, "legF": 24, "legB": -8, "kneeB": 16, "rootX": -12}, "e": "out_expo"},
	{"t": KEG_T_FREE / KEG_DUR, "p": {"torso": -8, "armF": -10, "elbowF": 60, "weaponF": 30, "armB": 96, "elbowB": 40, "rootX": -8}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
## 각성: blade raised → stabbed into the ground on one knee → head snaps up → pistol fired at the
## sky → stands tall.
static var CLIP_AWAKEN: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {"torso": -10, "head": 8, "armF": 170, "elbowF": 20, "weaponF": -10, "armB": -20, "elbowB": 20}},
	{"t": (CINE_T_STAB - 0.06) / CINE_DUR, "p": {"torso": -14, "head": 10, "armF": 184, "elbowF": 26, "weaponF": -16, "armB": -24, "elbowB": 20, "rootY": -4}, "e": "out_quad"},
	{"t": CINE_T_STAB / CINE_DUR, "p": {"torso": 30, "head": 26, "armF": 26, "elbowF": 6, "weaponF": -30, "armB": -30, "elbowB": 40, "legF": 52, "kneeF": 84, "legB": -40, "kneeB": 62}, "e": "out_quad"},
	{"t": 0.80 / CINE_DUR, "p": {"torso": 24, "head": 22, "armF": 28, "elbowF": 6, "weaponF": -32, "armB": -26, "elbowB": 40, "legF": 50, "kneeF": 80, "legB": -40, "kneeB": 60}},
	{"t": CINE_T_EYE / CINE_DUR, "p": {"torso": 12, "head": -30, "armF": 30, "elbowF": 6, "weaponF": -34, "armB": -10, "elbowB": 60, "legF": 46, "kneeF": 70, "legB": -36, "kneeB": 50}, "e": "out_expo"},
	{"t": (CINE_T_SHOT - 0.03) / CINE_DUR, "p": {"torso": 4, "head": -30, "armF": 30, "elbowF": 10, "weaponF": -30, "armB": 120, "elbowB": 60, "legF": 30, "kneeF": 36, "legB": -26, "kneeB": 26}, "e": "in_quad"},
	{"t": CINE_T_SHOT / CINE_DUR, "p": {"torso": -8, "head": -34, "armF": 36, "elbowF": 14, "weaponF": -20, "armB": 176, "elbowB": 0, "legF": 18, "kneeF": 6, "legB": -16, "kneeB": 4, "rootY": -3}, "e": "out_quad"},
	{"t": (CINE_T_SHOT + 0.07) / CINE_DUR, "p": {"torso": -14, "head": -30, "armF": 40, "elbowF": 20, "weaponF": -10, "armB": 196, "elbowB": 30, "legF": 20, "kneeF": 14, "legB": -14, "kneeB": 14}, "e": "out_expo"},
	{"t": 1.45 / CINE_DUR, "p": {"torso": -8, "head": -8, "armF": 64, "elbowF": 30, "weaponF": 26, "armB": 30, "elbowB": 50, "legF": 20, "legB": -18}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])

## The win gesture: the pistol goes round his finger twice, into the belt, and up goes the sabre.
const W_SPIN0 := 0.12
const W_SPIN1 := 0.44
const W_BELT := 0.53
static var C_WIN: Array = Rig.clip(STANCE_P, [
	{"t": 0.0, "p": {}},
	{"t": 0.09, "p": {"torso": 5, "head": -2, "armF": 12, "elbowF": 22, "armB": -36, "elbowB": 30, "legF": 18, "kneeF": 16, "legB": -14, "kneeB": 10, "squash": -0.04}, "e": "out_quad"},
	{"t": 0.21, "p": {"torso": -6, "head": 4, "armF": 24, "elbowF": 15, "armB": 58, "elbowB": 44, "legF": 14, "kneeF": 4, "legB": -14, "kneeB": 2, "squash": 0.02}, "e": "out_back"},
	{"t": W_SPIN1, "p": {"torso": -4, "head": 8, "armB": 50, "elbowB": 54, "armF": 24, "elbowF": 15, "legF": 14, "kneeF": 4, "legB": -14, "kneeB": 2}},
	{"t": W_BELT, "p": {"torso": 3, "head": 8, "armF": 10, "elbowF": 26, "armB": -34, "elbowB": 80, "weaponB": -64, "legF": 22, "kneeF": 12, "legB": -14, "kneeB": 6, "squash": -0.05}, "e": "in_out_quad"},
	{"t": 0.62, "p": {"torso": -15, "spine": -8, "head": -2, "armF": 146, "elbowF": 6, "weaponF": 10, "armB": -42, "elbowB": 86, "weaponB": -62, "legF": 26, "kneeF": 11, "legB": -14, "kneeB": 4, "rootX": -3, "squash": 0.03}, "e": "out_back"},
	{"t": 0.86, "hold": true, "p": {"torso": -13, "head": 0, "squash": 0.0}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})

# ---- state ---------------------------------------------------------------------------------------------
var _pl: Player = null
var _legacy_mode: bool = false       # true = this instance only serves a legacy on another main job
# 유폭 rule
var tr_on: bool = false
var tr_r: float = YUPOK_R
var tr_mult: float = YUPOK_MULT
var tr_hp_bonus: bool = true
var tr_step: float = 0.20            # boss / elite: one pop per this share of max HP lost
var tr_pop_mult: float = POP_MULT
var _refund_left: float = AWAKE_REFUND_CAP
var tr_knock: float = 120.0
var _pop_k: float = 1.0              # 더 큰 폭발: × the radius and the damage
# 화약 rule
var pw_on: bool = false
var pw_k: float = 1.0                # 센 화약: × the damage of the powder
var pw_rk: float = 1.0               # ... and × the radius of a 대폭발
var pw_auto: bool = false            # legacy: five stacks detonate by themselves, no partial 점화
var pw_per_stack: float = IGNITE_MULT
var pw_big_r: float = 90.0
var pw_big_mult: float = BIG_MULT
var pw_big_launch: float = 60.0

var _acts: Array[Dictionary] = []
var _act_skill: Dictionary = {}
var _act_sub: Dictionary = {}
var _sub_clip: Array = []
var _sub_released: bool = false
var _sub_to: Vector2 = Vector2.ZERO
var _keg: Node2D = null
var _keg_to: Vector2 = Vector2.ZERO
var _keg_done: bool = false
var _keg2: Node2D = null             # 화약통 두 개: the other keg of this cast (null without the card)
var _keg2_to: Vector2 = Vector2.ZERO
var _rush_on: bool = false           # 터지면 빨라지기
var _rush_until: float = -1.0
var _rush_fx: float = 0.0
var _rum_left: int = 0               # 터뜨리고 회복: bodies of this cast that still give health
# S4's clip, and when its gun arm lets go of the aim (두 발 쏘기 swaps them)
var _s4_clip: Array = CLIP_S4
var _s4_free: float = 0.5
var _s4_twirl: float = 0.46
var _s4_sid: int = 0
var _big_last: float = -9.0
var _big_seq: int = 0
var _chain_stop_rt: float = -9.0
var _last_step: int = 0
var _sizzle_t: float = 0.0
var _cine_fire_t: float = 0.0
var _tmp_pose := Rig.new_pose()
var _tmp_j := Rig.Joints.new()


func _init() -> void:
	id = &"pirate"
	name = "해적"
	title = "화약 난투꾼"
	tags = "근접 / 폭발 / 맷집"
	tagline = "칼로 묻히고, 총으로 터뜨린다."
	glyph = "해"
	base_stats = {"max_hp": 150.0, "atk": 10.0, "aspd": 0.9, "move": 245.0, "def": 0.33, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "화약통"
	skill_icon = &"pirate_keg"
	skill_cd = 9.0
	combo_len = 4
	aim_range = 150.0
	stance = STANCE_P
	run_style = RUN_P
	moves = {&"start": [M_START, 0.3], &"stop": [M_STOP, 0.66], &"turn": [M_TURN, 0.36], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.6, "accel": 0.95, "stop": 0.85}
	awake_gain = {"max_hp": 37.5, "atk": 0.15, "aspd": 0.10, "area": 0.15}
	awake_heal = 0.3
	awaken_name = "유령선장"
	awaken_title = "해적 각성"            # small label over the name (job.gd convention: "닌자 각성")
	awaken_tagline = "화약통 뒤에 유령선이 포격한다. 폭발마다 스킬이 빨리 돌아온다."
	_build_actions()


## Wind-up → hold → snap → follow-through → recovery. The anticipation pose is held until just before
## the strike so the blade ARRIVES on the strike frame (the damage event), not ahead of it.
static func _swing_clip(strike: float, cw: float, wind: Dictionary, hit: Dictionary, follow: Dictionary, recover: Dictionary) -> Array:
	return Rig.clip(STANCE_P, [
		{"t": 0.0, "p": {}},
		{"t": strike * 0.55, "p": wind, "e": "out_quad"},
		{"t": strike - 0.07, "p": wind},
		{"t": strike, "p": hit, "e": "out_quad"},
		{"t": strike + 0.10, "p": follow, "e": "out_quad"},
		{"t": cw, "p": recover, "e": "in_out_quad"},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])


func _build_actions() -> void:
	_acts = [
		{
			"id": &"pirate_s1", "kind": &"basic", "dur": S_DUR[0], "aspd": true, "clip": CLIP_S1, "move": 0.25,
			"aim_range": 150.0, "aim_pose": 0.6, "strike_t": S_STRIKE[0], "cancel": S_CW[0],
			"lunge": {"from": S_STRIKE[0] * 0.4, "to": S_STRIKE[0], "dist": 26.0, "stop": 38.0},
			"on_update": _combo_hold, "events": [{"t": S_STRIKE[0] - SWING_LEAD, "fn": _s1_swing}, {"t": S_STRIKE[0], "fn": _s1_strike}],
		},
		{
			"id": &"pirate_s2", "kind": &"basic", "dur": S_DUR[1], "aspd": true, "clip": CLIP_S2, "move": 0.25,
			"aim_range": 150.0, "aim_pose": 0.5, "strike_t": S_STRIKE[1], "cancel": S_CW[1],
			"lunge": {"from": S_STRIKE[1] * 0.4, "to": S_STRIKE[1], "dist": 20.0, "stop": 38.0},
			"on_update": _combo_hold, "events": [{"t": S_STRIKE[1] - SWING_LEAD, "fn": _s2_swing}, {"t": S_STRIKE[1], "fn": _s2_strike}],
		},
		{
			"id": &"pirate_s3", "kind": &"basic", "dur": S_DUR[2], "aspd": true, "clip": CLIP_S3, "move": 0.25,
			"aim_range": 150.0, "aim_pose": 0.4, "strike_t": S_STRIKE[2], "cancel": S_CW[2], "armor": [0.20, 0.48],
			"lunge": {"from": S_STRIKE[2] * 0.5, "to": S_STRIKE[2], "dist": 34.0, "stop": 38.0},
			"on_update": _combo_hold, "events": [{"t": S_STRIKE[2] - SWING_LEAD, "fn": _s3_swing}, {"t": S_STRIKE[2], "fn": _s3_strike}],
		},
		{
			"id": &"pirate_s4", "kind": &"basic", "dur": S_DUR[3], "aspd": true, "pose_fn": _s4_pose, "move": 0.0,
			"aim_range": S4_RANGE, "aim_pose": 0.0, "strike_t": S_STRIKE[3], "cancel": S_CW[3], "armor": [0.16, 0.40],
			"lunge": {"from": 0.04, "to": S_STRIKE[3] - 0.04, "dist": 6.0, "stop": 38.0},
			"on_update": _s4_track,
			"events": [{"t": S4_T_COCK, "fn": _s4_cock}, {"t": S_STRIKE[3], "fn": _s4_strike}],
		},
	]
	_act_skill = {
		"id": &"pirate_keg", "kind": &"skill", "dur": KEG_DUR, "aspd": false, "pose_fn": _keg_pose, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "armor": [0.0, KEG_ARMOR_TO / KEG_DUR], "cancel": KEG_T_FREE / KEG_DUR,
		"on_start": _keg_start, "on_end": _keg_end,
		"events": [
			{"t": KEG_T_KICK / KEG_DUR, "fn": _keg_kick},
			{"t": KEG_T_LAND / KEG_DUR, "fn": _keg_land},
			{"t": KEG_T_SHOT / KEG_DUR, "fn": _keg_shot},
		],
		"strikes": [KEG_T_SHOT / KEG_DUR],
	}


# ---- contract -----------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_pl = p
	_legacy_mode = false
	tr_on = true
	pw_on = true
	_look_init()
	p.on(&"basic_hit", _on_basic_hit, &"job")
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.on(&"hit", _on_hit, &"job")
	p.on(&"kill", _on_kill, &"job")
	p.keep_vars(&"pirate", self, [&"_refund_left", &"_rum_left"], [&"_rush_until"])


func basic(_p: Player, idx: int) -> Dictionary:
	return _acts[clampi(idx, 0, 3)]


func skill(_p: Player) -> Dictionary:
	return _act_skill


func update(p: Player, dt: float) -> void:
	_tick_cloth(p, dt)
	if not p.acting() and p.vel.length() > 60.0:
		var stride := int(floor(p.run_phase * RUN_RATE / PI))
		if stride != _last_step:
			_last_step = stride
			_fx_footfall(p)
	if G.t < _rush_until and G.t >= _rush_fx and p.vel.length() > 120.0:
		_rush_fx = G.t + 0.1
		_fx_rush_run(p)
	_sizzle_t -= dt
	if _sizzle_t <= 0.0:
		_sizzle_t = 0.14
		if pw_on:
			for e: Enemy in G.world.enemies:
				if not e.dead and e.stack_n(POWDER) >= POWDER_MAX:
					_fx_powder_full(e)
		if awakened:
			_fx_awake_fog(p)


func win_clip() -> Dictionary:
	return win(&"pirate_win", C_WIN, 0.75, [0.57, 0.86], {"events": [{"t": W_BELT, "fn": _win_belt}, {"t": W_BELT + 0.04, "fn": _win_raise}]})


func _win_belt(_p: Player) -> void:
	Sfx.play(&"ui_tap", 0.5, 0.8)


func _win_raise(_p: Player) -> void:
	Sfx.play(&"swing", 0.35, 1.3)


func open_clip() -> Dictionary:
	return open_move(&"pirate_open", C_OPEN, 0.95, {"events": [{"t": OP_CUT - 0.05, "fn": _open_cut}, {"t": OP_REST, "fn": _win_belt}]})


func _open_cut(_p: Player) -> void:
	Sfx.play(&"dash", 0.3, 1.3)


static var SIGHT_U := PackedFloat32Array([0.0, 0.07, 0.19, 0.55, 0.65, 0.76, 0.87, 1.0])
static var SIGHT_K := PackedFloat32Array([0.0, -0.04, 1.0, 1.08, -0.05, 0.05, 0.0, 0.0])
static var SIGHT_A := PackedFloat32Array([0.0, 0.75, 1.0, 1.06, 0.9, 0.06, 0.0, 0.0])   # the arm goes out before the blade and comes home after it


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


## The sea never leaves him: his weight goes over, slowly, from one foot to the other; what hangs hangs plumb. And now
## and then he takes the blade up to his eye, looks along it and lets it fall again: it bounces once.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 0.7)
	var sea := sin(time * 1.9)
	var late := sin(time * 1.9 - 0.8)
	Rig.plant(out, out, 6.0 * sea, 1.2 - 1.2 * cos(time * 3.8))
	out[Rig.TORSO] += 7.5 * sea
	out[Rig.HEAD] -= 9.0 * late
	out[Rig.ARM_B] -= 14.0 * late
	out[Rig.ELBOW_B] += 5.0 * late
	out[Rig.WEAPON_F] += 5.0 * late
	var u := fposmod(_rested(p, time) + 2.6, 4.3) / 1.15
	if u < 1.0:
		var k := Rig.keyed(SIGHT_U, SIGHT_K, u)
		var a := Rig.keyed(SIGHT_U, SIGHT_A, u)
		out[Rig.ARM_F] += 50.0 * a
		out[Rig.ELBOW_F] += 66.0 * a
		out[Rig.WEAPON_F] -= 32.0 * k
		out[Rig.HEAD] += 7.0 * k
		out[Rig.TORSO] -= 3.0 * k


## A deck under him that goes over once in two steps: he falls forward onto one foot and leans back over the other,
## knees out, both arms wide like a man on a beam, and all he carries comes after.
func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * RUN_RATE
	Rig.run(out, stance, ph, RUN_P)
	var roll := sin(ph - 0.4)
	var late := sin(ph - 1.2)
	Rig.plant(out, out, 3.5 * roll, 1.0 + 1.4 * roll)
	out[Rig.ROOT_Y] += 1.0 + 1.4 * roll
	out[Rig.TORSO] += 14.0 * roll
	out[Rig.SPINE] += 6.0 * late
	out[Rig.HEAD] -= 10.0 * late
	# knees out, but only of the leg in the air: a bowed leg that stands would push its toes through the deck
	out[Rig.BOW_LF] = 0.26 * maxf(0.0, sin((fposmod(ph / TAU, 1.0) - 0.4) / 0.6 * PI))
	out[Rig.BOW_LB] = 0.26 * maxf(0.0, sin((fposmod(ph / TAU + 0.5, 1.0) - 0.4) / 0.6 * PI))
	out[Rig.ARM_F] = 50.0 + 17.0 * late
	out[Rig.ELBOW_F] = 40.0 - 10.0 * roll
	out[Rig.WEAPON_F] = 50.0 + 15.0 * sin(ph - 2.0)
	out[Rig.ARM_B] = -50.0 + 20.0 * late
	out[Rig.ELBOW_B] = 28.0 + 14.0 * roll


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("칼 세 번, 총 한 발", "맞은 적에게 화약이 하나씩 묻는다. 총이나 폭발에 맞으면 묻은 화약이 터진다.",
			[["첫째 베기", B_MULT[0], "b1"], ["둘째 베기", B_MULT[1], "b2"], ["내려찍기", B_MULT[2], "b3"], ["총알과 폭발", "%s + %s" % [pct(B_MULT[3]), pct(BLAST_MULT)], "b4"]],
			[["칼이 닿는 거리", share(S_REACH[0])], ["총이 닿는 거리", share(S4_RANGE)], ["화약 하나가 터지면", pct(IGNITE_MULT)], ["화약 %d개가 터지면" % POWDER_MAX, pct(BIG_MULT)]]),
		fact("특성", "이어 터지기", "쓰러진 적이 터져 옆의 적을 친다. 거기에 쓰러진 적도 또 터진다. 정예와 보스는 체력이 깎일 때 터진다.",
			[["터지는 피해", pct(YUPOK_MULT), "t_pop"], ["거기에 더해", "쓰러진 적 체력의 %s (최대 %s)" % [pct(YUPOK_HP_FRAC), pct(YUPOK_BONUS_CAP)]], ["터지는 넓이", share(YUPOK_R)], ["정예와 보스", pct(POP_MULT)]]),
		fact("스킬", skill_label, "화약통을 적이 모인 곳에 차 넣고 총으로 쏘아 터뜨린다. 넓게 띄우고 밀어낸다.",
			[["한 적에게", pct(KEG_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["터지는 넓이", share(KEG_R)], ["차는 거리", share(KEG_RANGE)]]),
		fact("각성", awaken_name, "총알이 세 갈래로 나가고, 화약통 뒤에 유령선이 대포를 쏜다. 적이 터질 때마다 스킬이 빨리 찬다.",
			gain_nums(awake_gain, awake_heal) + [["내려찍기의 충격", "+" + pct(WAVE_MULT)], ["이어 터지는 피해", pct(YUPOK_MULT_AWAKE)], ["화약통", pct(KEG_MULT_AWAKE)], ["대포 %d발" % SHELL_OFFSETS.size(), "한 발에 " + pct(SHELL_MULT)],
			["쿨타임", sec(AWAKE_CD), "a_cd"], ["터질 때마다", "쿨타임 -%s (최대 %s)" % [sec(AWAKE_REFUND), sec(AWAKE_REFUND_CAP)]]]),
		fact("강점", "", "떼로 몰려온 적에게 세다. 하나가 터지면 줄줄이 이어 터진다."),
		fact("약점", "", "칼이 짧다. 보스처럼 혼자 남은 적에게는 이어 터질 것이 없다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 칼로 세 번 베고 총을 쏜다. 화약이 묻는다", "특성 · 이어 터지기: 쓰러진 적이 터지고, 옆으로 이어진다", "스킬 · 화약통 폭파: 넓게 %s, 띄운다. 쿨타임 %s" % [pct(KEG_MULT), sec(skill_cd)]]


func awaken_lines() -> Array[String]:
	return ["내려찍으면 땅이 울리고, 총알이 세 갈래로 나간다", "화약통이 터진 뒤 유령선이 대포 5발을 쏜다", "더 넓고 세게 터진다. 터지면 쿨타임 -%s(최대 -%s)" % [sec(AWAKE_REFUND), sec(AWAKE_REFUND_CAP)]]


func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"yupok", "kind": "trait", "name": "터지는 적", "desc": "쓰러진 적이 터진다. 공격력 %s" % pct(LEG_YUPOK),
			"detail": "0.15초 뒤 화면 폭의 1/9쯤 안에 피해를 준다. 거기에 쓰러진 적도 터진다. 정예와 보스는 체력이 깎여 터질 때 공격력 100%다.",
			"apply": func(p: Player) -> void: _legacy_trait(p),
		},
		{
			"id": &"powder", "kind": "basic", "name": "화약 묻히기", "desc": "평타가 다섯 번 맞은 적은 터진다. %s" % pct(LEG_POWDER),
			"detail": "그 적과 화면 폭의 1/7쯤 안의 적이 공격력 %s 피해를 받고 뜬다." % pct(LEG_POWDER),
			"apply": func(p: Player) -> void: _legacy_powder(p),
		},
		{
			"id": &"keg", "kind": "skill", "name": "화약통", "desc": "화약통을 던진다. 넓게 %s, 쿨타임 %s" % [pct(SUB_MULT), sec(SUB_CD)],
			"detail": "화면 폭의 절반 안의 가장 가까운 적에게 던지고, 없으면 앞으로 던진다. 떨어지고 %s 뒤 화면 폭의 1/5쯤 안을 터뜨려 띄우고 밀어낸다." % sec(SUB_FUSE),
			"apply": func(p: Player) -> void: _legacy_keg(p),
		},
	]


# ---- 화약 → 점화 → 대폭발 ------------------------------------------------------------------------------

func _on_basic_hit(h: Hit, e: Enemy) -> void:
	if not pw_on or h.explosion or e.dead:
		return
	var n := e.add_stack(POWDER, 1, POWDER_MAX, POWDER_DUR)
	_fx_powder_add(e, n)
	if pw_auto and n >= POWDER_MAX:
		e.take_stack(POWDER)
		_queue_big(e)


## An explosion is about to hit a powder carrier: the powder goes first. The damage it deals is a
## proc and is deferred (never strike inside a hook); the stacks are consumed right here.
func _on_pre_hit(h: Hit, e: Enemy) -> void:
	if not pw_on or pw_auto or not h.explosion or h.src == &"dot":
		return
	var n := e.stack_n(POWDER)
	if n <= 0 or G.t - float(e.get_meta(META_IGN, -9.0)) < IGNITE_GAP:
		return
	e.set_meta(META_IGN, G.t)
	e.take_stack(POWDER)
	if n >= POWDER_MAX:
		_queue_big(e)
	else:
		var eid := e.get_instance_id()
		G.world.defer(0.0, func() -> void: _ignite(eid, n))


## Deferred calls keep the enemy's instance id, never the node: a dead enemy is freed 0.15 s after
## it dies and a freed capture is an engine error.
func _enemy(eid: int) -> Enemy:
	return instance_from_id(eid) as Enemy if is_instance_id_valid(eid) else null


func _ignite(eid: int, stacks: int) -> void:
	var e := _enemy(eid)
	if _pl == null or e == null or e.dead:
		return
	var h := Hit.make(&"proc", pw_per_stack * stacks * pw_k, &"proc").with_tag(TAG_IGNITE).with_knock(0.0)
	Tally.made(h, &"trait:pirate:strong_powder", pw_k)
	h.no_flinch = true
	h.origin = e.position
	_fx_ignite(e, stacks)
	G.world.hit_one(e, h)


func _queue_big(e: Enemy) -> void:
	if G.t - _big_last > 0.35:
		_big_seq = 0
	else:
		_big_seq += 1
	_big_last = G.t
	var seq := _big_seq
	var at := e.position
	var eid := e.get_instance_id()
	G.world.defer(minf(seq, 6.0) * BIG_STAGGER, func() -> void:
		var live := _enemy(eid)
		_big_blast(live.position if live != null else at, seq))


func _big_blast(c: Vector2, seq: int) -> void:
	var p := _pl
	if p == null or p.dead:
		return
	var r := (BIG_R_AWAKE if awakened else pw_big_r) * pw_rk * p.area()
	var h := Hit.make(&"proc", pw_big_mult * pw_k, &"proc").with_tag(TAG_BIG).with_knock(BIG_KNOCK, pw_big_launch).as_explosion()
	Tally.made(h, &"trait:pirate:strong_powder", pw_k)
	h.origin = c
	_fx_big_blast(c, r)
	Sfx.play(&"explosion_l", 0.9, 1.0 + 0.05 * mini(seq, 6))
	G.world.strike_circle(c, r, h)
	G.fx.hitstop(BIG_STOP)
	G.haptic(2)
	_after_blast(p)


## Awakened passive 망자의 화약: every 유폭 / 대폭발 shaves the skill cooldown.
func _after_blast(p: Player) -> void:
	_rush(p)
	if awakened and not _legacy_mode:
		var cut := minf(AWAKE_REFUND, _refund_left)
		_refund_left -= cut
		p.cd_skill.refund(cut)


# ---- 유폭 ---------------------------------------------------------------------------------------------

func _on_kill(h: Hit, e: Enemy) -> void:
	if not tr_on:
		return
	var link := 0
	if h.tag == TAG_YUPOK:
		link = int(h.extra.get("link", 0)) + 1
	# The corpse slides with the killing blow for 0.15 s and is freed about then: predict where it
	# stops in case the node is already gone when the fuse runs out.
	var guess := e.position
	var v0 := e.push.length()
	if v0 > 1.0:
		var t := minf(YUPOK_DELAY, v0 / Actor.KNOCK_DECEL)
		guess += e.push / v0 * (v0 * t - 0.5 * Actor.KNOCK_DECEL * t * t)
	guess = Mx.clamp_to_rect(guess, Cfg.ARENA, Cfg.ARENA_PAD)
	var mhp := e.max_hp
	var eid := e.get_instance_id()
	_fx_yupok_fuse(e, link)
	Sfx.play(&"fuse", 0.5, 1.4)
	G.world.defer(YUPOK_DELAY, func() -> void:
		var live := _enemy(eid)
		_yupok(live.position if live != null else guess, mhp, link))


func _yupok(c: Vector2, victim_max_hp: float, link: int) -> void:
	var p := _pl
	if p == null or p.dead:
		return
	var woke := awakened and not _legacy_mode
	var r := (YUPOK_R_AWAKE if woke else tr_r) * _pop_k * p.area()
	var h := Hit.make(&"proc", (YUPOK_MULT_AWAKE if woke else tr_mult) * _pop_k, &"proc").with_tag(TAG_YUPOK).with_knock(tr_knock).as_explosion()
	if tr_hp_bonus:
		h.flat = minf(victim_max_hp * YUPOK_HP_FRAC, p.atk() * YUPOK_BONUS_CAP)
	h.extra = {"link": link}
	Tally.made(h, &"trait:pirate:wide_pop", (h.mult * p.atk() + h.flat) / (h.mult / _pop_k * p.atk() + h.flat))
	h.origin = c
	_fx_yupok(c, r)
	G.world.strike_circle(c, r, h)
	_chain_feel(link)
	_after_blast(p)


## Per chain link: pitch +1 semitone (max +7), a 25 ms stop (at most one per 80 ms), light haptic.
func _chain_feel(link: int) -> void:
	Sfx.play(&"explosion_s", 0.75, pow(2.0, float(mini(link, 7)) / 12.0))
	if G.rt - _chain_stop_rt >= CHAIN_STOP_GAP:
		_chain_stop_rt = G.rt
		G.fx.hitstop(CHAIN_STOP)
	G.haptic(1)


## Bosses and elites: every `tr_step` of max HP lost pops one 유폭 at their feet. A pop's own damage
## advances the counter but never triggers the next pop (no self-chain on low-HP elites).
func _on_hit(h: Hit, e: Enemy) -> void:
	if not tr_on or e.dead or not e.big():
		return
	var idx := int(floor((1.0 - e.hp / maxf(e.max_hp, 1.0)) / tr_step + 0.0001))
	var have := int(e.get_meta(META_POP, 0))
	if idx <= have:
		return
	e.set_meta(META_POP, idx)
	if h.tag == TAG_POP:
		return
	var eid := e.get_instance_id()
	for i in mini(idx - have, 2):
		G.world.defer(0.05 + 0.14 * i, func() -> void: _pop(eid))


func _pop(eid: int) -> void:
	var p := _pl
	var e := _enemy(eid)
	if p == null or p.dead or e == null or e.dead:
		return
	var c := e.position
	var r := (YUPOK_R_AWAKE if (awakened and not _legacy_mode) else tr_r) * _pop_k * p.area()
	var h := Hit.make(&"proc", tr_pop_mult * _pop_k, &"proc").with_tag(TAG_POP).with_knock(tr_knock).as_explosion()
	Tally.made(h, &"trait:pirate:wide_pop", _pop_k)
	h.origin = c
	_fx_yupok(c, r)
	G.world.strike_circle(c, r, h)
	_chain_feel(0)
	_after_blast(p)


# ---- basic combo --------------------------------------------------------------------------------------

## The player drops the string 0.4 s after the PREVIOUS basic ended, measured while the next one
## is still swinging; the slow steps (S3 at base attack speed) reach their cancel point later than
## that. Holding the window open while a basic plays keeps S1 → S4 intact at any attack speed.
func _combo_hold(p: Player, _f: float, _dt: float) -> void:
	p.combo_reset_at = maxf(p.combo_reset_at, G.t + 0.4)


func _stop_basic(p: Player, sec: float) -> void:
	G.fx.hitstop(sec * clampf(pow(p.stats.get_stat(&"aspd"), -0.5), 0.5, 1.0))


func _s1_swing(p: Player) -> void:
	Sfx.play(&"slash_2", 0.85)
	_fx_s1_swing(p, p.aim, S_REACH[0] * p.area())


func _s1_strike(p: Player) -> void:
	var h := Hit.make(&"basic", B_MULT[0], &"blade").with_tag(&"pirate_s1").with_knock(60.0)
	var n := p.melee(h, S_REACH[0], S_HALF[0])
	if n > 0:
		_stop_basic(p, S_STOP[0])
		_fx_s1_hit(p, n)


func _s2_swing(p: Player) -> void:
	Sfx.play(&"slash_1", 0.85)
	_fx_s2_swing(p, p.aim, S_REACH[1] * p.area())


func _s2_strike(p: Player) -> void:
	var h := Hit.make(&"basic", B_MULT[1], &"blade").with_tag(&"pirate_s2").with_knock(30.0, 40.0)
	var n := p.melee(h, S_REACH[1], S_HALF[1])
	if n > 0:
		_stop_basic(p, S_STOP[1])
		_fx_s2_hit(p, n)


func _s3_swing(p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.9)
	_fx_s3_swing(p, p.aim, S_REACH[2] * p.area())


func _s3_strike(p: Player) -> void:
	p.pop_squash(1.08, 0.92)
	var reach := S_REACH[2] * p.area()
	var h := Hit.make(&"basic", B_MULT[2], &"blade_heavy").with_tag(&"pirate_s3").with_knock(40.0, 14.0)
	var n := p.melee(h, S_REACH[2], S_HALF[2])
	_fx_s3_slam(p, p.position + p.aim * reach * 0.72, p.aim, n)
	if n > 0:
		_stop_basic(p, S_STOP[2])
	if awakened:
		# Basic+: the slam sends a shockwave down the ground a beat later (after the slam's own stop).
		var from := p.position + p.aim * 16.0
		var dir := p.aim
		var sid := h.swing_id
		_fx_awake_ghost(p)
		G.world.defer(WAVE_DELAY, func() -> void: _s3_wave(p, from, dir, sid))


func _s3_wave(p: Player, from: Vector2, dir: Vector2, sid: int) -> void:
	if p.dead:
		return
	var to := from + dir * WAVE_LEN
	var half := WAVE_HALF * p.area()
	var h := Hit.make(&"basic", WAVE_MULT, &"light").with_tag(&"pirate_s3_wave").with_knock(30.0, 10.0)
	h.swing_id = sid
	h.melee = false
	h.dir = dir
	h.origin = from
	_fx_s3_wave(p, from, to, half)
	Sfx.play(&"thrust", 0.6, 0.7)
	G.world.strike_capsule(from, to, half, h)


func _s4_cock(p: Player) -> void:
	Sfx.play(&"sheathe", 0.55, 1.5)                        # hammer click
	_fx_s4_cock(p)


## Until the shot the muzzle follows the target (the gun is the reliable finisher of the string).
func _s4_track(p: Player, f: float, _dt: float) -> void:
	_combo_hold(p, f, 0.0)
	if f >= S_STRIKE[3] or not is_instance_valid(p.aim_target) or p.aim_target.dead:
		return
	var v := p.aim_target.position - p.position
	if v.length() > 6.0:
		p.aim = v.normalized()
		p.face_dir(p.aim)


## Gun-arm angle (degrees, rig convention) that points along the aim for a side-view figure.
func _gun_angle(p: Player) -> float:
	return rad_to_deg(atan2(p.aim.x * p.facing, p.aim.y))


func _s4_pose(p: Player, f: float, out: PackedFloat32Array) -> void:
	Rig.sample(_s4_clip, f, out)
	var off := _gun_angle(p) - 90.0
	var w := 1.0 - clampf((f - _s4_free) / (S_CW[3] - _s4_free), 0.0, 1.0)
	out[Rig.ARM_B] += off * w
	out[Rig.HEAD] -= off * 0.2 * w
	if f > _s4_twirl and f < S_CW[3]:
		out[Rig.WEAPON_B] = 360.0 * Mx.ease(Mx.E.IN_OUT_QUAD, (f - _s4_twirl) / (S_CW[3] - _s4_twirl))   # pistol twirl


## World position of the muzzle in the pose `pose_fn` gives at fraction `f` (the joints the player
## carries are one frame old when an event fires).
func _muzzle(p: Player, pose_fn: Callable, f: float) -> Vector2:
	pose_fn.call(p, f, _tmp_pose)
	Rig.solve(_tmp_pose, _tmp_j)
	return p.to_world(_tmp_j.hand(false) + _tmp_j.weapon_dir(false) * (GUN_LEN_AWAKE if awakened else GUN_LEN))


func _s4_strike(p: Player) -> void:
	_s4_track(p, 0.0, 0.0)
	Sfx.play(&"gun_shot", 1.0, 0.9 if awakened else 1.0)
	p.knockback(-p.aim, 14.0)                                # recoil slide
	_s4_sid = p.begin_swing(&"pirate_s4")
	_s4_fire(p, _s4_sid, 1.0)


## 전용 증강 두 발 쏘기: the same pull of the string, a second shot (one swing: it is counted once). It goes
## where the first one drove its target; when that one is down, to the nearest enemy in range.
func _s4_again(p: Player) -> void:
	if not is_instance_valid(p.aim_target) or p.aim_target.dead or p.aim_target.position.distance_to(p.position) > S4_RANGE:
		p.aim_target = G.world.nearest_enemy(p.position, S4_RANGE)
	_s4_track(p, 0.0, 0.0)
	Sfx.play(&"gun_shot", 0.9, 1.0 if awakened else 1.12)
	p.knockback(-p.aim, 10.0)
	Tally.scope = &"trait:pirate:double_shot"
	_s4_fire(p, _s4_sid, TR_SHOT2)
	Tally.scope = &""


## The bullets and the blast of one shot; `k` = its share of the damage.
func _s4_fire(p: Player, sid: int, k: float) -> void:
	var muzzle := _muzzle(p, _s4_pose, S_STRIKE[3])
	var lift := muzzle - p.position - p.aim * 30.0
	var shots := 3 if awakened else 1
	var shot_seen := {}
	var blast_seen := {}
	var blasts := 0
	if awakened:
		_fx_awake_ghost(p)
	for i in shots:
		var dir := p.aim.rotated(deg_to_rad(S4_SPREAD * float(i - 1))) if shots > 1 else p.aim
		var from := p.position + dir * 12.0
		var to := p.position + dir * S4_RANGE
		var list := G.world.enemies_in_capsule(from, to, S4_RADIUS * p.area())
		list.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.position.distance_squared_to(from) < b.position.distance_squared_to(from))
		var first: Enemy = null
		for e in list:
			var eid := e.get_instance_id()
			if shot_seen.has(eid):
				continue                                   # one bullet per enemy per S4
			shot_seen[eid] = true
			if first == null:
				first = e
			var h := Hit.make(&"basic", B_MULT[3] * k, &"shot").with_tag(&"pirate_s4").with_knock(40.0)
			h.swing_id = sid
			h.melee = false
			h.dir = dir
			h.origin = from
			G.world.hit_one(e, h)                          # bullet first: damage, +1 화약 …
		_fx_s4_shot(p, muzzle, to + lift, dir, i, shots)
		if first == null:
			continue                                       # no hit, no blast
		var c := first.position
		var r := S4_BLAST_R * p.area()
		var targets: Array[Enemy] = []
		for e in G.world.enemies_in_circle(c, r):
			if not blast_seen.has(e.get_instance_id()):    # … one blast per enemy per S4
				blast_seen[e.get_instance_id()] = true
				targets.append(e)
		var hb := Hit.make(&"basic", BLAST_MULT * k, &"blast").with_tag(&"pirate_s4_blast").with_knock(240.0).as_explosion()
		hb.swing_id = sid
		hb.origin = c
		var nb := G.world.strike_list(targets, hb)         # … then the blast, which ignites it
		_fx_s4_blast(c, r, blasts, nb)
		Sfx.play(&"explosion_s", 0.8, 1.15)
		blasts += 1
	if blasts > 0:
		_stop_basic(p, S_STOP[3])


# ---- skill: 화약통 폭파 ---------------------------------------------------------------------------------

## Where the keg goes: among enemies within 380 px, the one with the most enemies within 140 px of
## it (tie → nearest); nobody → 240 px ahead.
func _keg_target(p: Player) -> Vector2:
	var best: Enemy = null
	var best_n := -1
	var best_d := INF
	for e: Enemy in G.world.enemies:
		if e.dead or not e.targetable:
			continue
		var d := e.position.distance_to(p.position)
		if d - e.radius > KEG_RANGE:
			continue
		var n := 0
		for o: Enemy in G.world.enemies:
			if not o.dead and o.targetable and o.position.distance_to(e.position) <= KEG_CLUSTER:
				n += 1
		if n > best_n or (n == best_n and d < best_d):
			best = e
			best_n = n
			best_d = d
	if best != null:
		return best.position
	var dir := Pad.stick.normalized() if Pad.stick.length() > 0.5 else Vector2(p.facing, 0.0)
	return Mx.clamp_to_rect(p.position + dir * KEG_AHEAD, Cfg.ARENA, Cfg.ARENA_PAD)


## 전용 증강 화약통 두 개: the spot of the second keg — the thickest group at least TR_KEG2_APART px from the
## first one's spot; nobody there → beside it.
func _keg2_target(p: Player) -> Vector2:
	var best: Enemy = null
	var best_n := -1
	var best_d := INF
	for e: Enemy in G.world.enemies:
		if e.dead or not e.targetable or e.position.distance_to(_keg_to) < TR_KEG2_APART:
			continue
		var d := e.position.distance_to(p.position)
		if d - e.radius > KEG_RANGE:
			continue
		var n := 0
		for o: Enemy in G.world.enemies:
			if not o.dead and o.targetable and o.position.distance_to(e.position) <= KEG_CLUSTER:
				n += 1
		if n > best_n or (n == best_n and d < best_d):
			best = e
			best_n = n
			best_d = d
	if best != null:
		return best.position
	var side := Vector2(-p.aim.y, p.aim.x) * TR_KEG2_SIDE
	return Mx.clamp_to_rect(_keg_to + (side if _keg_to.x + side.x < Cfg.ARENA.end.x - Cfg.ARENA_PAD else -side), Cfg.ARENA, Cfg.ARENA_PAD)


func _new_keg(p: Player, back: float) -> Node2D:
	var keg: Node2D = KegScript.new()
	keg.position = Mx.clamp_to_rect(p.position + Vector2(p.facing * (24.0 - back), 2.0 - back * 0.5), Cfg.ARENA, 8.0)
	keg.set(&"big", awakened)
	G.world.add_extra(keg)
	return keg


func _keg_start(p: Player) -> void:
	_refund_left = AWAKE_REFUND_CAP
	_keg_to = _keg_target(p)
	var v := _keg_to - p.position
	p.aim = v.normalized() if v.length() > 8.0 else Vector2(p.facing, 0.0)
	p.face_dir(p.aim)
	p.aim_target = null
	_keg_done = false
	_drop_keg()
	_drop_keg2()
	_keg = _new_keg(p, 0.0)
	if has_trait(&"twin_keg"):
		_keg2_to = _keg2_target(p)
		_keg2 = _new_keg(p, 22.0)
	_rum_left = TR_RUM_MAX if has_trait(&"rum") else 0
	_fx_keg_begin(p, _keg.position)


func _keg_pose(p: Player, f: float, out: PackedFloat32Array) -> void:
	Rig.sample(CLIP_KEG, f, out)
	# the pistol arm points at the keg while it is up (0.40 s → recovery)
	var t := f * KEG_DUR
	var w := clampf((t - 0.36) / 0.10, 0.0, 1.0) * (1.0 - clampf((t - KEG_T_FREE) / 0.12, 0.0, 1.0))
	if w > 0.0:
		var off := _gun_angle(p) - 90.0
		out[Rig.ARM_B] += off * w
		out[Rig.HEAD] -= off * 0.2 * w


func _keg_kick(p: Player) -> void:
	if _keg == null or not is_instance_valid(_keg):
		return
	Sfx.play(&"keg_kick", 1.0)
	G.fx.hitstop(KEG_KICK_STOP)
	_fx_keg_kick(p, _keg.position, _keg_to)
	_keg.call(&"lob", _keg_to, KEG_FLY, KEG_APEX)
	if _keg2 != null and is_instance_valid(_keg2):
		_keg2.call(&"lob", _keg2_to, KEG_FLY, KEG_APEX * 1.25)


func _keg_land(p: Player) -> void:
	var r := KEG_R * p.area()
	Sfx.play(&"jump_land", 0.8, 0.8)
	Sfx.play(&"fuse", 0.8)
	if has_trait(&"bait_keg"):
		_pull_in(p)
	_keg_powder(_keg_to, r)
	_fx_keg_land(p, _keg_to, r, _muzzle(p, _keg_pose, KEG_T_LAND / KEG_DUR), KEG_T_SHOT - KEG_T_LAND)
	if _keg2 != null:
		_keg_powder(_keg2_to, r)
		_fx_keg_land(p, _keg2_to, r, _muzzle(p, _keg_pose, KEG_T_LAND / KEG_DUR), KEG_T_SHOT - KEG_T_LAND + TR_KEG2_GAP)


## The landing dusts everything within `r` of `c` with two stacks.
func _keg_powder(c: Vector2, r: float) -> void:
	if pw_on and not pw_auto:
		for e in G.world.enemies_in_circle(c, r):
			_fx_powder_add(e, e.add_stack(POWDER, 2, POWDER_MAX, POWDER_DUR))


## 전용 증강 끌어오는 화약통: what stands round the landed keg is dragged toward it (the nearer one of two)
## and is in the blast 0.1 s later. A boss or an armoured body stays where it is.
func _pull_in(p: Player) -> void:
	var r := TR_PULL_R * p.area()
	for e: Enemy in G.world.enemies:
		if e.dead or not e.targetable or e.leads() or e.armored():
			continue
		var c := _keg_to
		if _keg2 != null and e.position.distance_squared_to(_keg2_to) < e.position.distance_squared_to(c):
			c = _keg2_to
		var v := c - e.position
		var d := v.length()
		if d - e.radius > r or d < 24.0:
			continue
		e.knockback(v, minf(TR_PULL, d - 16.0))
		_fx_pull(e, v / d)


func _keg_shot(p: Player) -> void:
	_keg_done = true
	_drop_keg()
	Sfx.play(&"gun_shot", 1.0, 0.95)
	Sfx.play(&"explosion_l", 1.0)
	var c := _keg_to
	var r := KEG_R * p.area()
	var h := Hit.make(&"skill", KEG_MULT_AWAKE if awakened else KEG_MULT, &"skill").with_tag(&"pirate_keg").with_knock(KEG_KNOCK, KEG_LAUNCH).as_explosion()
	h.cast_id = p.cast_id
	h.origin = c
	_fx_keg_shot(p, _muzzle(p, _keg_pose, KEG_T_SHOT / KEG_DUR), c)
	var n := G.world.strike_circle(c, r, h)
	_fx_keg_boom(c, r, n)
	_rum(p, n)
	_rush(p)
	G.fx.hitstop(KEG_STOP if n > 0 else KEG_STOP * 0.5)
	if n > 0:
		G.world.add_slowmo(KEG_SLOW, KEG_STOP + KEG_SLOW_SEC)
	G.haptic(3)
	if _keg2 != null:
		p.aloft(&"skill", TR_KEG2_GAP, TR_KEG2 / (1.0 + TR_KEG2))
		var cast := p.cast_id
		var at := _keg2_to
		G.world.defer(TR_KEG2_GAP, func() -> void: _keg2_shot(p, at, cast))
	if awakened:
		_barrage(p, c, p.cast_id)


## 전용 증강 화약통 두 개: the other keg goes up a beat later, with half of the blast.
func _keg2_shot(p: Player, c: Vector2, cast: int) -> void:
	_drop_keg2()
	if p.dead:
		return
	Sfx.play(&"gun_shot", 0.9, 1.1)
	Sfx.play(&"explosion_l", 0.9, 1.1)
	var r := KEG_R * p.area()
	var h := Hit.make(&"skill", (KEG_MULT_AWAKE if awakened else KEG_MULT) * TR_KEG2, &"skill").with_tag(&"pirate_keg2").with_knock(KEG_KNOCK, KEG_LAUNCH * 0.6).as_explosion()
	h.cast_id = cast
	h.origin = c
	_fx_keg_shot(p, _muzzle(p, _keg_pose, KEG_T_SHOT / KEG_DUR), c)
	var n := G.world.strike_circle(c, r, h)
	_fx_keg2_boom(c, r, n)
	_rum(p, n)
	_rush(p)
	G.fx.hitstop(KEG_STOP * (0.6 if n > 0 else 0.3))
	G.haptic(2)


## 전용 증강 터뜨리고 회복: health for each of the `n` bodies a keg just hit, five a cast at most.
func _rum(p: Player, n: int) -> void:
	var k := mini(n, _rum_left)
	if k <= 0:
		return
	_rum_left -= k
	if p.leech(p.max_hp * TR_RUM * float(k)) > 0.0:      # (out of the life-steal budget of the round)
		_fx_rum(p)


## 전용 증강 터지면 빨라지기: he runs faster for two seconds after a body or a keg blew up.
func _rush(p: Player) -> void:
	if not _rush_on or p.dead:
		return
	if G.t >= _rush_until:
		_fx_rush(p)
	_rush_until = G.t + TR_RUSH_TIME
	p.stats.add(&"pirate_rush", &"move", TR_RUSH, "buff", _rush_until)


func _keg_end(_p: Player, _interrupted: bool) -> void:
	if not _keg_done:
		_drop_keg()
		_drop_keg2()


func _drop_keg() -> void:
	if _keg != null and is_instance_valid(_keg):
		_keg.set(&"dead", true)
	_keg = null


func _drop_keg2() -> void:
	if _keg2 != null and is_instance_valid(_keg2):
		_keg2.set(&"dead", true)
	_keg2 = null


## Skill+ 유령선 일제 포격: five shells along the x-line through the keg point, sweeping away from
## the captain, each announced by a ground marker 0.3 s ahead.
func _barrage(p: Player, c: Vector2, cast: int) -> void:
	var sweep := 1.0 if c.x >= p.position.x else -1.0
	var n := SHELL_OFFSETS.size()
	for i in n:
		p.aloft(&"skill", SHELL_FIRST + SHELL_GAP * i + SHELL_LEAD, SHELL_MULT / (KEG_MULT_AWAKE + SHELL_MULT * n))
	G.world.defer(SHELL_FIRST, func() -> void:
		Sfx.play(&"cannon_far", 1.0)
		_fx_ship(c, sweep))
	for i in n:
		var slot := Mx.clamp_to_rect(c + Vector2(SHELL_OFFSETS[i] * sweep, 0.0), Cfg.ARENA, Cfg.ARENA_PAD)
		G.world.defer(SHELL_FIRST + SHELL_GAP * i, func() -> void: _shell_mark(p, slot, i, n, cast))


## The marker is the promise: the shell lands exactly where it is drawn, 0.3 s later. The gunner
## leads a little: the slot shifts up to SHELL_NUDGE px toward the nearest enemy near it.
func _shell_mark(p: Player, slot: Vector2, i: int, n: int, cast: int) -> void:
	if p.dead:
		return
	var at := slot
	var e := G.world.nearest_enemy(slot, SHELL_SEEK)
	if e != null:
		at = slot + (e.position - slot).limit_length(SHELL_NUDGE)
	_fx_shell_mark(at, SHELL_R * p.area(), SHELL_LEAD, i, n)
	G.world.defer(SHELL_LEAD, func() -> void: _shell_land(p, at, i, n, cast))


func _shell_land(p: Player, c: Vector2, i: int, n: int, cast: int) -> void:
	if p.dead:
		return
	var r := SHELL_R * p.area()
	var h := Hit.make(&"skill", SHELL_MULT, &"proc").with_tag(&"pirate_shell").with_knock(SHELL_KNOCK, SHELL_LAUNCH).as_explosion()
	h.cast_id = cast
	h.origin = c
	var hits := G.world.strike_circle(c, r, h)
	_fx_shell_land(c, r, i, n, hits)
	Sfx.play(&"explosion_s", 0.9, 0.8 + 0.04 * i)
	G.fx.hitstop(SHELL_STOP)
	G.haptic(2)
	if i == n - 1 and hits > 0:
		G.world.add_slowmo(0.4, SHELL_STOP + 0.12)          # the last shell closes the salvo


# ---- 전용 증강 (job-only augments) ------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"twin_keg", "name": "화약통 두 개", "group": "공", "build": "스킬", "rarity": Rarity.EPIC,
			"desc": "화약통을 하나 더 찬다. 피해는 %s" % pct(TR_KEG2),
			"detail": "%s 뒤에 터진다. 내게서 화면 폭의 2/3쯤 안, 첫 통과 화면 폭의 1/4 넘게 떨어진 가장 큰 무리로 간다. 없으면 바로 옆에 떨어진다. 두 통에 다 맞을 수도 있다." % sec(TR_KEG2_GAP),
		},
		{
			"id": &"double_shot", "name": "두 발 쏘기", "group": "공", "build": "평타", "rarity": Rarity.EPIC,
			"desc": "총을 두 번 쏜다. 둘째 발은 피해 %s" % pct(TR_SHOT2),
			"detail": "네 번째 평타다. 총알과 폭발 모두 %s이고 화약도 묻힌다. 첫 적이 쓰러졌으면 화면 폭의 절반쯤 안의 가장 가까운 적을 쏜다." % pct(TR_SHOT2),
		},
		{
			"id": &"strong_powder", "name": "센 화약", "group": "공", "build": "평타", "rarity": Rarity.EPIC,
			"desc": "적에게 묻힌 화약이 %s배로 세게 터진다" % num(TR_POWDER),
			"detail": "작은 폭발은 화약 하나에 공격력 %s에서 %s로, 화약 %s개의 대폭발은 %s에서 %s로 는다. 대폭발은 %s 더 넓다." % [pct(IGNITE_MULT), pct(IGNITE_MULT * TR_POWDER), str(POWDER_MAX), pct(BIG_MULT), pct(BIG_MULT * TR_POWDER), pct(TR_POWDER_R - 1.0)],
		},
		{
			"id": &"wide_pop", "name": "더 큰 폭발", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "쓰러진 적이 %s 더 넓고 세게 터진다" % [pct(TR_POP - 1.0)],
			"detail": "공격력 %s가 %s로, 각성 뒤에는 %s가 %s로 는다. 정예와 보스가 체력이 깎여 터질 때는 %s가 %s로 는다." % [pct(YUPOK_MULT), pct(YUPOK_MULT * TR_POP), pct(YUPOK_MULT_AWAKE), pct(YUPOK_MULT_AWAKE * TR_POP), pct(POP_MULT), pct(POP_MULT * TR_POP)],
		},
		{
			"id": &"steady", "name": "버티며 쏘기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "내려찍고 쏘는 동안 받는 피해 -%s" % pct(TR_STEADY),
			"detail": "세 번째 내려찍기와 네 번째 사격을 시작할 때부터 끝날 때까지다.",
		},
		{
			"id": &"rum", "name": "터뜨리고 회복", "group": "방", "build": "생존", "rarity": Rarity.EPIC,
			"desc": "화약통에 맞은 적마다 체력 %s 회복" % pct(TR_RUM),
			"detail": "한 명마다 최대 체력의 %s가 찬다. 통이 둘이면 두 통에 맞은 적을 합쳐 센다. 흡혈과 한도를 함께 쓴다." % pct(TR_RUM),
		},
		{
			"id": &"bait_keg", "name": "끌어오는 화약통", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "화약통이 떨어지며 주변 적을 끌어온다",
			"detail": "화면 폭의 2/5 안의 적이 끌려오고, 0.1초 뒤에 터진다. 통이 둘이면 가까운 통으로 간다. 정예도 끌려온다.",
		},
		{
			"id": &"blast_run", "name": "터지면 빨라지기", "group": "유", "build": "기동", "rarity": Rarity.RARE,
			"desc": "적이나 화약통이 터지면 이동 속도 +%s" % pct(TR_RUSH),
			"detail": "쓰러진 적, 정예와 보스, 대폭발, 화약통이 터질 때 %s 동안 빨라진다." % sec(TR_RUSH_TIME),
		},
	]


func on_trait(p: Player, trait_id: StringName) -> void:
	match trait_id:
		&"strong_powder":
			pw_k = TR_POWDER
			pw_rk = TR_POWDER_R
		&"wide_pop":
			_pop_k = TR_POP
		&"double_shot":
			_s4_clip = CLIP_S4_TWO
			_s4_free = TR_SHOT2_T + 0.10
			_s4_twirl = TR_SHOT2_T + 0.10
			var evs: Array = _acts[3].events
			evs.append({"t": TR_SHOT2_T, "fn": _s4_again})
			_acts[3]["armor"] = [0.16, TR_SHOT2_T + 0.02]
		&"blast_run":
			_rush_on = true
		&"steady":
			p.on(&"pre_hurt", func(h: Hit) -> void:
				var aid: StringName = p.act.get("id", &"")
				if aid == &"pirate_s3" or aid == &"pirate_s4":
					h.amount *= 1.0 - TR_STEADY
					_fx_steady(p, h), &"trait")


# ---- awakening ------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look = 1.0
	gain(p, awake_gain, awake_heal)
	skill_label = "일제 포격"
	skill_icon = &"pirate_broadside"
	skill_cd = AWAKE_CD
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"pirate_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": CLIP_AWAKEN, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false,
		"on_start": _cine_start, "on_update": _cine_update, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_STAB / CINE_DUR, "fn": _cine_stab},
			{"t": CINE_T_EYE / CINE_DUR, "fn": _cine_eye},
			{"t": CINE_T_SHOT / CINE_DUR, "fn": _cine_shot},
			{"t": CINE_T_TITLE / CINE_DUR, "fn": _cine_title},
			{"t": CINE_T_RAMP / CINE_DUR, "fn": _cine_ramp},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	_cine_fire_t = 0.0
	Sfx.play(&"awaken_charge", 1.0)
	Sfx.play(&"ui_ready", 1.0, 0.5)                          # ship bell
	_fx_awaken_begin(p)


func _cine_update(p: Player, f: float, dt: float) -> void:
	var t := f * CINE_DUR
	if t < CINE_T_EYE:
		_look = 0.75 * smoothstep(CINE_T_STAB, CINE_T_EYE, t)   # fire climbs, hat and coat grow
	_fx_awaken_zoom(t)
	if t >= CINE_T_STAB and t < CINE_T_EYE:
		_cine_fire_t -= dt
		if _cine_fire_t <= 0.0:
			_cine_fire_t = 0.05
			_fx_awaken_rise(p, (t - CINE_T_STAB) / (CINE_T_EYE - CINE_T_STAB))


func _cine_stab(p: Player) -> void:
	Sfx.play(&"thrust", 0.9, 0.7)
	Sfx.play(&"hit_heavy", 0.8)
	G.haptic(2)
	_fx_awaken_stab(p, p.position + Vector2(p.facing * 30.0, 0.0))
	_fx_ship(p.position + Vector2(0.0, 40.0), float(p.facing))


func _cine_eye(p: Player) -> void:
	_look = 1.0
	Sfx.play(&"blink", 0.9, 0.8)
	_fx_awaken_eye(p)


func _cine_shot(p: Player) -> void:
	Sfx.play(&"gun_shot", 1.0, 0.8)
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_awaken_shot(p, p.to_world(p.j.hand(false)) + Vector2(0.0, -GUN_LEN_AWAKE))
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"pirate_awaken").with_knock(300.0).with_stun(1.0)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# The HUD shows the title panel when the awakening screen ran; without it (bot / headless tests)
	# the job floats it itself so the beat still exists.
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		_fx_awaken_title(p)


func _cine_ramp(_p: Player) -> void:
	G.world.add_slowmo(0.3, 0.07)
	G.world.add_slowmo(0.6, 0.14)
	G.world.add_slowmo(0.85, 0.20)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	_fx_awaken_end()



# ---- legacies (sub job) -----------------------------------------------------------------------------------

func _bind_legacy(p: Player) -> void:
	_pl = p
	_legacy_mode = true
	# The hooks are plain method callables: something must own this instance for the rest of the run.
	var keep: Array = p.vars.get(&"pirate_legacy", [])
	keep.append(self)
	p.vars[&"pirate_legacy"] = keep
	_look_init()


func _legacy_trait(p: Player) -> void:
	_bind_legacy(p)
	tr_on = true
	tr_r = 70.0
	tr_mult = LEG_YUPOK
	tr_hp_bonus = false
	tr_step = 0.25
	tr_pop_mult = 1.0
	tr_knock = 100.0
	p.on(&"kill", _on_kill, &"legacy")
	p.on(&"hit", _on_hit, &"legacy")


func _legacy_powder(p: Player) -> void:
	_bind_legacy(p)
	pw_on = true
	pw_auto = true
	pw_per_stack = 0.0
	pw_big_r = 80.0
	pw_big_mult = LEG_POWDER
	pw_big_launch = 40.0
	p.on(&"basic_hit", _on_basic_hit, &"legacy")


func _legacy_keg(p: Player) -> void:
	_bind_legacy(p)
	# generic "subThrow": an underarm lob with the back hand, layered on the main job's own stance
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	var rel := SUB_T_RELEASE / SUB_DUR
	_sub_clip = Rig.clip(base, [
		{"t": 0.0, "p": {"armB": -60, "elbowB": 80, "torso": -6}},
		{"t": rel - 0.14, "p": {"armB": -70, "elbowB": 84, "torso": -8}},
		{"t": rel, "p": {"armB": 110, "elbowB": 10, "torso": 10}, "e": "out_quad"},
		{"t": rel + 0.2, "p": {"armB": 122, "elbowB": 6, "torso": 12}},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	])
	_act_sub = {
		"id": &"pirate_sub_keg", "kind": &"sub", "dur": SUB_DUR, "aspd": false, "clip": _sub_clip, "move": 0.6,
		"aim": "keep", "aim_pose": 0.0, "cancel": 0.85, "on_start": _sub_start, "on_end": _sub_end,
		"events": [{"t": rel, "fn": _sub_release}],
	}
	p.set_sub_skill("화약통", SUB_CD, _sub_cast, &"sub_keg")


func _sub_cast(_p: Player) -> Dictionary:
	return _act_sub


func _sub_start(p: Player) -> void:
	_sub_released = false
	var e := G.world.nearest_enemy(p.position, SUB_RANGE)
	if e != null:
		_sub_to = e.position
	else:
		var dir := Pad.stick.normalized() if Pad.stick.length() > 0.5 else Vector2(p.facing, 0.0)
		_sub_to = Mx.clamp_to_rect(p.position + dir * SUB_AHEAD, Cfg.ARENA, Cfg.ARENA_PAD)
	var v := _sub_to - p.position
	p.aim = v.normalized() if v.length() > 8.0 else Vector2(p.facing, 0.0)
	p.face_dir(p.aim)


func _sub_release(p: Player) -> void:
	_sub_released = true
	var cast := p.cast_id
	var r := SUB_R * p.area()
	var keg: Node2D = KegScript.new()
	keg.position = p.position + p.aim * 14.0
	keg.set(&"start_h", 58.0)
	keg.set(&"fuse", SUB_FUSE)
	keg.set(&"on_land", func(at: Vector2) -> void:
		Sfx.play(&"jump_land", 0.7, 0.8)
		Sfx.play(&"fuse", 0.9)
		_fx_sub_keg_land(at, r, SUB_FUSE))
	keg.set(&"on_boom", func(at: Vector2) -> void: _sub_boom(at, r, cast))
	G.world.add_extra(keg)
	keg.call(&"lob", _sub_to, SUB_FLY, SUB_APEX)
	p.aloft(&"sub", SUB_FLY + SUB_FUSE)
	Sfx.play(&"swing", 0.8, 0.8)
	_fx_sub_throw(p, keg.position, _sub_to)


## A hit that knocks the keg out of the hand before the release gives the cooldown back.
func _sub_end(p: Player, interrupted: bool) -> void:
	if interrupted and not _sub_released:
		p.cd_sub.reset()


func _sub_boom(c: Vector2, r: float, cast: int) -> void:
	var p := _pl
	if p == null or p.dead:
		return
	var h := Hit.make(&"sub", SUB_MULT, &"skill").with_tag(&"pirate_sub_keg").with_knock(SUB_KNOCK, SUB_LAUNCH).as_explosion()
	h.cast_id = cast
	h.origin = c
	Sfx.play(&"explosion_l", 0.95, 1.05)
	var n := G.world.strike_circle(c, r, h)
	_fx_sub_keg_boom(c, r, n)
	G.fx.hitstop(SUB_STOP if n > 0 else SUB_STOP * 0.5)
	G.haptic(3)


# ======== LOOK ========
# What he does to the world is powder and sea water, drawn with the brush (tools/fx/jobs/pirate.py).
# Colours only through Pal.*. `_look` (0..1) is how far the awakened costume has taken over.

var _look: float = 0.0
var _lap: int = 0
var _tail := Rig.Chain.new(5, 9.0)
var _tail2 := Rig.Chain.new(7, 9.0)
var _plume := Rig.Chain.new(4, 8.0)


func _look_init() -> void:
	Enemy.STACK_STYLE[POWDER] = {"shape": "dot", "col": Pal.PIRATE_B}


func _woke() -> float:
	return maxf(_look, 1.0 if awakened else 0.0)


## The one piece of cloth left on him: the awakened hat's plume (the coat and its tails are gone —
## the job shows by its hat and its weapons only).
func _tick_cloth(p: Player, dt: float) -> void:
	var wind := Vector2(-p.facing * 240.0, 0.0) - p.vel * 1.4
	if _woke() > 0.0:
		var head := p.position + Vector2(p.j.p[Rig.J_HEAD].x * p.facing, p.j.p[Rig.J_HEAD].y)
		_plume.update(head + Vector2(-p.facing * 4.0, -24.0), dt, wind * 0.8 + Vector2(0.0, -620.0), 0.0)


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	_draw_gun(ci, j, _woke())


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var k := _woke()
	_join_gun(ci, j, k)
	_draw_cutlass(ci, j, k)
	_draw_hat(ci, j, k)


func draw_world(ci: CanvasItem, p: Player) -> void:
	if p == null:
		return
	var k := _woke()
	if k > 0.0:
		# awakened: a plume on the hat (opaque: the kit draws nothing see-through)
		_plume.draw(ci, p.position, Pal.tint(Pal.PIRATE_B, k), 6.0, 1.4)


## On another main job: the sash at the hip.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	_draw_sash(ci, j)


## Head-local point → figure space. x = forward, y = down (negative = above the head centre).
func _head_pt(j: Rig.Joints, x: float, y: float, s: float) -> Vector2:
	var hd := j.p[Rig.J_HEAD]
	var up := (hd - j.p[Rig.J_NECK]).normalized()
	var fw := Vector2(-up.y, up.x)
	return hd + fw * (x * s) - up * (y * s)


## The hat (x = forward, y = up, px from where it sits on the head): a black bicorne seen from the
## side — a low boat with both ends turned up and a soft peak, the front end the longer one.
static var HAT_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-21.0, 8.6), Vector2(-14.5, 1.6), Vector2(-2.0, -2.4), Vector2(12.0, -0.4), Vector2(24.5, 9.4),
	Vector2(15.0, 8.6), Vector2(9.0, 13.2), Vector2(0.5, 15.4), Vector2(-7.5, 13.0), Vector2(-13.0, 8.2),
]), 3)
## ... and the marks on it: a paper-white trim along the turned-up brim.
static var TRIM_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-14.5, 6.0), Vector2(-6.0, 2.6), Vector2(4.0, 2.4), Vector2(16.5, 6.4),
]), 3)


func _draw_hat(ci: CanvasItem, j: Rig.Joints, k: float) -> void:
	var s := j.s * (1.0 + 0.12 * k)
	var hd := j.p[Rig.J_HEAD]
	var up := (hd - j.p[Rig.J_NECK]).normalized()
	var fw := Vector2(-up.y, up.x)
	var base := hd + up * (j.head_r * 0.7)
	var hop := _hat_hop(ci)
	if hop > 0.0:
		# struck: it jumps off his head and comes down again under his hand
		base += (up * 11.0 - fw * 5.0) * hop * s
		up = up.rotated(-0.5 * hop)
		fw = fw.rotated(-0.5 * hop)
	Ink.form(ci, HAT_U, base, fw * s, up * s, Pal.DARK, Pal.DARK, 2.0, Vector2(0.0, 6.5))
	Ink.line_form(ci, TRIM_U, base, fw * s, up * s, 1.7, Pal.PIRATE_B if k > 0.5 else Pal.LIGHT)
	Ink.disc(ci, base + (fw * 1.0 + up * 9.6) * s, 1.9 * s, Pal.PIRATE_B if k > 0.5 else Pal.LIGHT)
	if k > 0.0 and not _plume.ready:
		var c := base + up * (16.0 * s)
		Ink.taper(ci, c, c + (-fw * 14.0 + up * 15.0) * s, 6.0 * k, 1.0, Pal.PIRATE_B)


## 0 .. 1: how high the hat is off his head after a blow (only the hero himself, never a picture of him).
func _hat_hop(ci: CanvasItem) -> float:
	var p := G.player
	if p == null or ci != p or p.job != self or p.stun_t <= 0.0:
		return 0.0
	var u := p._hurt_t / maxf(p._hurt_len, 0.01)
	return sin(PI * clampf((u + 0.12) / 0.62, 0.0, 1.0))


func _draw_sash(ci: CanvasItem, j: Rig.Joints) -> void:
	var hip := j.p[Rig.J_HIP]
	var s := j.s
	Ink.stroke(ci, hip + Vector2(-6.0, -4.0) * s, hip + Vector2(6.0, -1.5) * s, 4.4 * s, Pal.PIRATE)
	Ink.taper(ci, hip + Vector2(-5.0, -3.0) * s, hip + Vector2(-10.0, 8.0) * s, 3.6 * s, 1.2, Pal.PIRATE)


## Curved cutlass: a paper-white blade with a belly inside one ink contour, and a knuckle guard
## in the job's colour at the hand.
func _draw_cutlass(ci: CanvasItem, j: Rig.Joints, k: float) -> void:
	var h := j.hand(true)
	var d := j.weapon_dir(true)
	var n := Vector2(d.y, -d.x)
	var s := j.s
	var len := BLADE_LEN * s
	var ctrl := h + d * len * 0.5 + n * 7.0 * s
	var tip := h + d * len
	var edge := Pal.DARK                                    # awakened too: the blade keeps its ink contour, only its inside turns
	var core := Pal.PIRATE_B if k > 0.5 else Pal.LIGHT
	var prev := h
	for i in range(1, 6):
		var u := float(i) / 5.0
		var q := h.lerp(ctrl, u).lerp(ctrl.lerp(tip, u), u)
		var w0 := _blade_w(float(i - 1) / 5.0) * s
		var w1 := _blade_w(u) * s
		Ink.taper(ci, prev, q, w0 + 3.6 + 2.0 * k, w1 + 3.0 + 2.0 * k, edge)
		prev = q
	prev = h + d * 2.0 * s
	for i in range(1, 6):
		var u2 := float(i) / 5.0
		var q2 := h.lerp(ctrl, u2).lerp(ctrl.lerp(tip, minf(u2, 0.97)), u2)
		Ink.taper(ci, prev, q2, _blade_w(float(i - 1) / 5.0) * s, _blade_w(u2) * s, core)
		prev = q2
	# the knuckle guard: a small bow from the grip's end round the fist
	var g0 := h - d * 4.5 * s
	var g1 := h + d * 2.5 * s
	var gm := h - n * 7.5 * s
	Ink.bow(ci, g0, gm, g1, 2.6 * s, Pal.PIRATE)
	Ink.stroke(ci, g0, h, 4.0 * s, Pal.DARK)


## Width of the cutlass's paper-white inside along the blade: it swells toward the far third (the
## belly) and comes to a point.
static func _blade_w(u: float) -> float:
	return 3.4 + 2.2 * sin(clampf(u * 1.25, 0.0, 1.0) * PI) - 4.4 * u * u * u


## Flintlock in the back hand (awakened: a longer, heavier barrel): an ink barrel and a curved
## grip, cut free of the body by a paper edge. All ink: a coloured mouth showed as a stray fleck
## between the legs whenever the body hid the barrel.
func _draw_gun(ci: CanvasItem, j: Rig.Joints, k: float) -> void:
	var h := j.hand(false)
	var of := open_frac(ci)
	if of >= 0.0 and of < OP_SHUT:
		_draw_glass(ci, j, h, of)
		return
	var d := _gun_dir(ci, j)
	var n := Vector2(d.y, -d.x)
	var s := j.s
	var len := lerpf(GUN_LEN, GUN_LEN_AWAKE, k) * s
	var w := lerpf(4.4, 7.0, k) * s
	var butt := h - n * 7.5 * s - d * 3.0 * s
	var bend := h - n * 1.0 * s - d * 3.0 * s
	Ink.stroke(ci, h - d * 2.0 * s, h + d * len, w + 3.6, Pal.LIGHT)
	Ink.bow(ci, h + d * 2.0 * s, bend, butt, w + 3.4, Pal.LIGHT)
	Ink.stroke(ci, h - d * 2.0 * s, h + d * len, w, Pal.DARK)
	Ink.bow(ci, h + d * 2.0 * s, bend, butt, w + 0.4, Pal.DARK, w - 0.6)


func _gun_dir(ci: CanvasItem, j: Rig.Joints) -> Vector2:
	var d := j.weapon_dir(false)
	var wf := win_frac(ci)
	if wf > W_SPIN0 and wf < W_SPIN1:
		# round his finger: fast at first, and it runs out
		d = d.rotated(-TAU * 2.0 * Mx.ease(Mx.E.OUT_QUAD, (wf - W_SPIN0) / (W_SPIN1 - W_SPIN0)))
	return d


## The pistol lies behind him, and the white edge of his own fist would cut it into a barrel and a loose butt: the ink
## between fist, barrel and butt goes over that edge again, so that he holds ONE thing.
func _join_gun(ci: CanvasItem, j: Rig.Joints, k: float) -> void:
	var of := open_frac(ci)
	if of >= 0.0 and of < OP_SHUT:
		return
	var h := j.hand(false)
	var d := _gun_dir(ci, j)
	var n := Vector2(d.y, -d.x)
	var s := j.s
	var w := lerpf(4.4, 7.0, k) * s
	Ink.stroke(ci, h, h + d * 9.0 * s, w, Pal.DARK)
	Ink.stroke(ci, h - n * 0.5 * s - d * 2.0 * s, h - n * 6.5 * s - d * 3.0 * s, w, Pal.DARK)


## His spyglass, only in the opening: three brass tubes (paper-white in one ink contour, a band of his colour at the end)
## from his eye through his hand and out past the brim. `u` = where the opening is.
func _draw_glass(ci: CanvasItem, j: Rig.Joints, h: Vector2, u: float) -> void:
	var s := j.s
	var eye := _head_pt(j, 6.5, 1.0, s)
	var d := (h - eye).normalized() if h.distance_squared_to(eye) > 9.0 else j.weapon_dir(false)
	# pulled out: click, click; shut in one go
	var out := 0.34 * smoothstep(0.0, 0.03, u) + 0.33 * smoothstep(0.05, 0.075, u) + 0.33 * smoothstep(0.11, 0.135, u)
	out *= 1.0 - smoothstep(OP_SHUT - 0.05, OP_SHUT, u)
	var l := (12.0 + 38.0 * out) * s
	eye += d * maxf(h.distance_to(eye) - 15.0 * s, 0.0)      # on its way up and down it is in his hand, not at his eye
	var a := eye + d * (l * 0.36)
	var b := eye + d * (l * 0.68)
	var c := eye + d * l
	Ink.seg(ci, eye - d * 2.0, a + d * 2.0, 5.0 * s + 4.0, Pal.DARK)
	Ink.seg(ci, a - d * 2.0, b + d * 2.0, 7.2 * s + 4.0, Pal.DARK)
	Ink.seg(ci, b - d * 2.0, c + d * 2.0, 9.6 * s + 4.0, Pal.DARK)
	Ink.seg(ci, eye, a, 5.0 * s, Pal.LIGHT)
	Ink.seg(ci, a + d * 1.6, b, 7.2 * s, Pal.LIGHT)
	Ink.seg(ci, b + d * 1.6, c, 9.6 * s, Pal.LIGHT)
	Ink.seg(ci, c - d * (6.0 * s), c - d * (1.6 * s), 9.6 * s, Pal.PIRATE)


# ---- effects: one function per moment ----------------------------------------------------------------------

## A drawing of his own book.
static func _art(name: StringName) -> Brush.Art:
	return Brush.art(&"pirate", name)


## How fat the smear of the cutlass is: 1.3 × once awakened.
func _cut_thick() -> float:
	return 27.0 * (1.3 if awakened else 1.0)


## A wave kicked up at `at`, away from `dir`. It stands on the floor whichever way that is: turned a little, never on its end.
func _splash(at: Vector2, dir: Vector2, r: float, life: float = 0.2) -> void:
	var left := dir.x < -0.15 or (absf(dir.x) <= 0.15 and _pl != null and _pl.facing < 0)
	G.fx.play(_art(&"start"), at, Vector2(-1.0 if left else 1.0, clampf(dir.y, -0.7, 0.7) * 0.6).normalized(), r, life, {"under": true, "col": Pal.PIRATE, "flip": left})


## The wave runs over the ground from `a` to `b`, `h` px high (it always stands the right way up).
func _sea(a: Vector2, b: Vector2, h: float, life: float) -> void:
	G.fx.play_line(_art(&"wave"), a, b, -h if b.x < a.x else h, life, {"under": true, "col": Pal.PIRATE})


## Shared explosion look: powder. One big drawing under the figures (a blast never hides who it hit): a white flash, black
## smoke with the fire still in it, the smoke rolling up white, and it parts. size 0 / 1 / 2 = one of a chain, a big one, his
## keg. All but the keg lie on the floor, under the red warnings, and where one already smokes the next only throws sparks.
func _boom(c: Vector2, r: float, size: int) -> void:
	var fx := G.fx
	var at := c + Vector2(0.0, -r * 0.12)
	if size == 2 or not fx.piled(_art(&"blast"), at, r * 0.86):
		fx.play(_art(&"blast"), at, Vector2.RIGHT, r * 0.86, 0.24 + 0.05 * size, {"under" if size == 2 else "ground": true, "col": Pal.PIRATE, "squash": 0.9})
	fx.sparks(c + Vector2(0.0, -22.0), Vector2.ZERO, 4 + 3 * size, Pal.DARK, 460.0 + 90.0 * size, 3.2, 0.28, 3.4)


## Run: a dust puff per footfall.
func _fx_footfall(p: Player) -> void:
	G.fx.dust(p.position + Vector2(-p.facing * 8.0, 0.0), 2, 60.0)


## S1 가로베기 strike frame: one flat hack across the front, 150°. `dir` = aim, `reach` = hit radius.
func _fx_s1_swing(p: Player, dir: Vector2, reach: float) -> void:
	G.fx.slash(p.position + Vector2(0.0, -42.0), dir.angle(), reach * 1.05, 150.0, {"art": _art(&"swing"), "col": Pal.PIRATE, "thick": _cut_thick(), "life": 0.18, "sweep": float(p.facing), "squash": 0.55, "follow": p})


## S1 connected with `n` enemies.
func _fx_s1_hit(_p: Player, _n: int) -> void:
	G.fx.shake(S_SHAKE[0] - float(Feel.row(&"blade").shake), 0.6)


## S2 올려베기 strike frame: up from the floor, 130°, and the floor's water comes up with it.
func _fx_s2_swing(p: Player, dir: Vector2, reach: float) -> void:
	var ang := dir.angle() - 0.30 * p.facing
	G.fx.slash(p.position + Vector2(0.0, -46.0), ang, reach * 1.02, 130.0, {"art": _art(&"swing"), "col": Pal.PIRATE, "thick": _cut_thick() * 0.95, "life": 0.18, "sweep": -float(p.facing), "follow": p})
	_splash(p.position + dir * 20.0, -dir, 30.0)


## S2 connected with `n` enemies (they pop up 40 px).
func _fx_s2_hit(_p: Player, _n: int) -> void:
	G.fx.shake(S_SHAKE[1] - float(Feel.row(&"blade").shake), 0.6)


## S3 내려찍기 strike frame: the fat one, 160° from overhead down to the ground.
func _fx_s3_swing(p: Player, dir: Vector2, reach: float) -> void:
	var ang := dir.angle() - 0.42 * p.facing
	G.fx.slash(p.position + Vector2(0.0, -40.0), ang, reach * 1.1, 160.0, {"art": _art(&"swing"), "col": Pal.PIRATE, "thick": _cut_thick() * 1.5, "life": 0.2, "sweep": float(p.facing), "follow": p})


## S3: the blade meets the ground at `at` (hit or miss): water jumps up out of the cut, back at him (ahead stand the foes and the smoke). `n` = enemies hit.
func _fx_s3_slam(_p: Player, at: Vector2, dir: Vector2, n: int) -> void:
	var fx := G.fx
	_splash(at - dir * 2.0, dir, 34.0, 0.22)
	fx.shake(0.12 if n <= 0 else maxf(0.0, S_SHAKE[2] - float(Feel.row(&"blade_heavy").shake)), 0.6)


## Awakened S3: the ground turns to sea: a wave runs from `from` to `to` and breaks, `half` px to each side.
func _fx_s3_wave(_p: Player, from: Vector2, to: Vector2, half: float) -> void:
	_sea(from + Vector2(0.0, half * 0.3), to + (to - from) * 0.12 + Vector2(0.0, half * 0.3), half * 2.1, 0.32)
	G.fx.sparks(to, (to - from).normalized(), 4, Pal.PIRATE, 360.0, 0.5, 0.2, 3.0)


## S4: the hammer clicks back (0.15): the flint spits.
func _fx_s4_cock(p: Player) -> void:
	G.fx.play(_art(&"spark"), p.hand_world(false) + Vector2(0.0, -6.0), Vector2.RIGHT, 13.0, 0.13, {"col": Pal.PIRATE, "follow": p})


## S4 strike frame, bullet `i` of `n`: the flash at `muzzle`, the ball's way to `to` and the smoke it leaves there.
func _fx_s4_shot(p: Player, muzzle: Vector2, to: Vector2, dir: Vector2, i: int, _n: int) -> void:
	var fx := G.fx
	fx.play_line(_art(&"shot"), muzzle, to, 24.0, 0.17, {"col": Pal.PIRATE})
	if i == 0:
		_muzzle_fx(muzzle, dir, 34.0 * (1.3 if awakened else 1.0))
		_splash(p.position + dir * 4.0, dir, 24.0)           # recoil skid


## The pistol goes off: the tongue of fire, the smoke, the smoke ring that rolls away from it.
func _muzzle_fx(muzzle: Vector2, dir: Vector2, r: float) -> void:
	G.fx.play(_art(&"muzzle"), muzzle, dir, r, 0.24, {"col": Pal.PIRATE, "flip": dir.x < 0.0})


## S4 blast number `i` of this shot, r `r`, hitting `hits` enemies (point-blank explosion at the first enemy).
func _fx_s4_blast(c: Vector2, r: float, i: int, hits: int) -> void:
	_boom(c, r, 0)
	if i == 0 and hits > 0:
		G.fx.flash(Pal.LIGHT, 0.08, 0.06)
		G.fx.shake(S_SHAKE[3] - float(Feel.row(&"blast").shake), 0.6)
		if hits >= 3:
			G.fx.zoom_punch(0.03)


## One 화약 stack landed on `e` (now `n` stacks).
func _fx_powder_add(e: Enemy, n: int) -> void:
	if n >= POWDER_MAX:      # the dots over the foe count the others; grains in the air there fell across his own face
		G.fx.sparks(e.chest() + Vector2(0.0, -e.body_h * 0.4), Vector2.UP, 6, Pal.PIRATE, 180.0, 1.2, 0.16, 2.5)


## An enemy carrying the full five stacks: the powder on it spits (called every 0.14 s while it does).
func _fx_powder_full(e: Enemy) -> void:
	G.fx.play(_art(&"spark"), e.chest() + Vector2(0.0, -e.body_h * 0.36), Vector2.RIGHT, 13.0, 0.15, {"col": Pal.PIRATE, "follow": e})


## 점화 with 1–4 stacks: the powder on `e` flashes off.
func _fx_ignite(e: Enemy, stacks: int) -> void:
	var c := e.chest()
	G.fx.play(_art(&"spark"), c, Vector2.RIGHT, (20.0 + 6.0 * stacks) * (1.5 if pw_k > 1.0 else 1.0), 0.15, {"col": Pal.PIRATE})
	G.fx.sparks(c, Vector2.ZERO, 2 * stacks, Pal.PIRATE, 300.0, 3.2, 0.2, 3.0)


## 대폭발 at `c`, radius `r`.
func _fx_big_blast(c: Vector2, r: float) -> void:
	_boom(c, r, 1)
	G.fx.shake(BIG_SHAKE, 0.6)
	G.fx.zoom_punch(0.025)


## 유폭 fuse: the corpse `e` spits sparks for 0.15 s before it goes off. `link` = chain depth.
func _fx_yupok_fuse(e: Enemy, _link: int) -> void:
	G.fx.play(_art(&"spark"), e.chest(), Vector2.RIGHT, maxf(e.radius * 0.8, 15.0), YUPOK_DELAY, {"col": Pal.PIRATE, "grow": 0.5})


## 유폭 explosion at `c`, radius `r` (it grows with the chain).
func _fx_yupok(c: Vector2, r: float) -> void:
	_boom(c, r, 0)
	G.fx.shake(CHAIN_SHAKE, 0.6)


## Skill start: the keg appears at the front foot (`at`), its fuse already lit.
func _fx_keg_begin(_p: Player, at: Vector2) -> void:
	G.fx.play(_art(&"spark"), at + Vector2(7.0, -34.0), Vector2.RIGHT, 17.0, 0.12, {"col": Pal.PIRATE})
	G.fx.zoom_punch(0.03)
	G.fx.dust(at, 3, 60.0)


## Skill 0.12: the boot meets the keg at `from`; it leaves for `to`.
func _fx_keg_kick(_p: Player, from: Vector2, to: Vector2) -> void:
	var fx := G.fx
	var dir := (to - from).normalized()
	_splash(from, dir, 40.0, 0.22)
	fx.play(_art(&"hit"), from + Vector2(0.0, -14.0), dir, 32.0, 0.2, {"under": true, "col": Pal.PIRATE})
	fx.shake(KEG_KICK_SHAKE)


## THE PIRATE'S AREA MARK, for a blast that has not gone off yet (a keg on the ground, a shell in the air): the hit circle
## dashed by hand and an X in it, as on a treasure map; three drawings go round, `t` = seconds. An OUTLINE inside the true
## radius: the hero's side never leaves a filled area waiting on the ground, and never a red one. That is how it differs
## from an enemy's warning even with the colour taken away.
static func _spot(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	Brush.put(ci, _art(&"mark"), int(t * 11.0) % 3, 0, c, Vector2.RIGHT, r, Pal.PIRATE)


## A keg comes down at `c`, thrown towards `way` (±1): the water jumps on ahead of it, and only a little comes back.
func _keg_down(c: Vector2, way: float, r: float) -> void:
	_splash(c + Vector2(4.0 * way, 2.0), Vector2(-way, 0.0), r, 0.22)
	_splash(c + Vector2(-9.0 * way, 4.0), Vector2(way, 0.0), r * 0.52, 0.15)


## Skill 0.48: the keg lands at `c`. The spot (radius `r`) stays marked for `wait` seconds, until its shot.
func _fx_keg_land(_p: Player, c: Vector2, r: float, from: Vector2, wait: float) -> void:
	var fx := G.fx
	_keg_down(c, 1.0 if c.x >= from.x else -1.0, 40.0)
	fx.custom(func(ci: CanvasItem, u: float) -> void:
		_spot(ci, c, r, u * wait), wait, true)


## 끌어오는 화약통: the body `e` is dragged along `dir`: two short strokes on the floor behind it.
func _fx_pull(e: Enemy, dir: Vector2) -> void:
	var n := Vector2(-dir.y, dir.x) * (e.radius * 0.45)
	var a := e.position - dir * (e.radius + 30.0)
	var b := e.position + dir * (e.radius * 0.2)
	G.fx.thrust(a + n, b + n, 5.0, Pal.PIRATE, 0.16)
	G.fx.thrust(a - n, b - n, 5.0, Pal.PIRATE, 0.16)


## 화약통 두 개: the second keg goes up. The look of the first one without the screen's big beat.
func _fx_keg2_boom(c: Vector2, r: float, _hits: int) -> void:
	_keg_blast(c, r, 1)
	G.fx.shake(KEG_SHAKE * 0.5)
	G.fx.zoom_punch(KEG_ZOOM * 0.5)


## A keg goes up: the powder, and what the keg was made of.
func _keg_blast(c: Vector2, r: float, size: int) -> void:
	_boom(c, r, size)
	G.fx.play(_art(&"staves"), c + Vector2(0.0, -r * 0.16), Vector2.RIGHT, r * 0.78, 0.3 + 0.03 * size, {"under": true, "col": Pal.PIRATE, "grow": 0.12})


## The smoke over it has a face, and it laughs: a black ball, the skull and its jaw going, and it is torn away. It rises.
func _skull(c: Vector2, r: float, life: float) -> void:
	var a := _art(&"skull")
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var f := 0 if u < 0.13 else (3 if u > 0.82 else (1 if int(u * 11.0) % 2 == 1 else 2))
		var at := c - Vector2(0.0, r * 0.9 * (1.0 - (1.0 - u) * (1.0 - u)))
		Brush.stamp(ci, a, f, 0, at, Vector2(r, 0.0), Vector2(0.0, r), Pal.PIRATE), life)


## 터뜨리고 회복: drops of his rum (the number floats by itself: Player.leech).
func _fx_rum(p: Player) -> void:
	G.fx.sparks(p.chest() + Vector2(0.0, -26.0), Vector2.UP, 7, Pal.HEAL, 300.0, 0.9, 0.24, 3.6)


## 터지면 빨라지기, its start: water kicked up behind him ...
func _fx_rush(p: Player) -> void:
	_splash(p.position, Vector2(p.facing, 0.0), 42.0, 0.24)


## ... and while it lasts and he runs, a splash at every step, ten times a second.
func _fx_rush_run(p: Player) -> void:
	var dir := p.vel.normalized()
	_splash(p.position - dir * 8.0 + Vector2(0.0, 3.0), dir, 25.0, 0.16)


## 버티며 쏘기: a blow glances off: sparks thrown back along the way it came.
func _fx_steady(p: Player, h: Hit) -> void:
	var back := (h.origin - p.position).normalized()
	G.fx.play(_art(&"spark"), p.chest() + back * 20.0, Vector2.RIGHT, 22.0, 0.13, {"col": Pal.PIRATE, "follow": p})
	G.fx.sparks(p.chest() + back * 18.0, back, 5, Pal.PIRATE, 420.0, 0.9, 0.18, 3.0)


## Skill 0.58: the shot, from `muzzle` to the keg at `c`.
func _fx_keg_shot(_p: Player, muzzle: Vector2, c: Vector2) -> void:
	var to := c + Vector2(0.0, -14.0)
	G.fx.play_line(_art(&"shot"), muzzle, to, 22.0, 0.17, {"col": Pal.PIRATE})
	_muzzle_fx(muzzle, (to - muzzle).normalized(), 34.0)


## Skill 0.58: the keg goes up at `c`, radius `r`, launching `hits` enemies. The big moment.
func _fx_keg_boom(c: Vector2, r: float, hits: int) -> void:
	var fx := G.fx
	_keg_blast(c, r, 2)
	_skull(c + Vector2(0.0, -r * 0.62), 58.0, 0.62)
	fx.shake(KEG_SHAKE)
	fx.zoom_punch(KEG_ZOOM)
	Feel.auto_frame(2, c)
	if hits > 0:
		fx.flash(Pal.LIGHT, 0.14, 0.08)


## Awakened skill: the ghost ship crosses the backdrop above the keg point `c`, moving along `sweep` (±1): torn lines on
## the ground layer, under every figure, two drawings that go round. Nothing of it is filled, so it never hides a body or
## an enemy's red warning.
func _fx_ship(c: Vector2, sweep: float) -> void:
	var a := _art(&"ship")
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var f := int(u * 8.0)
		var ax := Vector2(182.0 * sweep, (5.0 if f % 4 < 2 else -4.0) * sweep)
		Brush.stamp(ci, a, f % 2, 0, c + Vector2((u - 0.5) * 520.0 * sweep, -286.0 + (3.0 if f % 4 < 2 else -3.0)), ax, Vector2(-ax.y * sweep, 182.0), Pal.PIRATE), 1.1, true)


## Awakened skill: ground marker of shell `i` of `n` at `c` (radius `r`), `lead` seconds before it lands: the player's own
## mark (never filled, never red: it cannot be taken for an enemy's warning), and the ball coming down on it.
func _fx_shell_mark(c: Vector2, r: float, lead: float, _i: int, _n: int) -> void:
	var a := _art(&"shot")
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		_spot(ci, c, r, u * lead), lead, true)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var tip := c + Vector2(-120.0, -900.0) * (1.0 - u)
		Brush.line(ci, a, 0, 0, tip + Vector2(-24.0, -180.0), tip, 34.0, Pal.PIRATE), lead, false)


## Awakened skill: shell `i` of `n` lands at `c` (radius `r`), hitting `hits` enemies.
func _fx_shell_land(c: Vector2, r: float, i: int, n: int, hits: int) -> void:
	_boom(c, r, 1)
	G.fx.shake(SHELL_SHAKE + (0.15 if i == n - 1 else 0.0))
	if i == n - 1 and hits > 0:
		G.fx.zoom_punch(0.04)


## Legacy keg: the underarm throw leaves the hand at `from` for `to`.
func _fx_sub_throw(p: Player, _from: Vector2, to: Vector2) -> void:
	_splash(p.position, (to - p.position).normalized(), 28.0)


## Legacy keg landed at `c`: his mark of the blast radius `r`, until the fuse is down.
func _fx_sub_keg_land(c: Vector2, r: float, fuse: float) -> void:
	_keg_down(c, float(_pl.facing) if _pl != null else 1.0, 37.0)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		_spot(ci, c, r, u * fuse), fuse, true)


## Legacy keg explodes at `c`, radius `r`, hitting `hits` enemies.
func _fx_sub_keg_boom(c: Vector2, r: float, hits: int) -> void:
	var fx := G.fx
	_keg_blast(c, r, 2)
	_skull(c + Vector2(0.0, -r * 0.62), 48.0, 0.56)
	fx.shake(SUB_SHAKE)
	fx.zoom_punch(0.04)
	if hits > 0:
		fx.flash(Pal.LIGHT, 0.1, 0.07)


## Awakened afterimage (S3, S4).
func _fx_awake_ghost(p: Player) -> void:
	G.fx.ghost(p, 0.26, Pal.PIRATE, 0.5)


## Awakened: he brings the sea with him; it laps at his feet, now left, now right (called every 0.14 s).
func _fx_awake_fog(p: Player) -> void:
	_lap += 1
	if _lap % 3 == 0 and p.vel.length() < 60.0:
		var side := 1.0 if _lap % 2 == 0 else -1.0
		G.fx.play(_art(&"stop"), p.position + Vector2(8.0 * side, 4.0), Vector2(side, 0.0), 21.0, 0.36, {"under": true, "col": Pal.PIRATE, "flip": side < 0.0})


## Cinematic 0.00: the camera closes in and the sea comes in from both sides.
func _fx_awaken_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	for side: float in [-1.0, 1.0]:
		var near := side == float(p.facing)      # the bigger one, and the first, comes from ahead of him
		_sea(p.position + Vector2((250.0 if near else 205.0) * side, 10.0), p.position + Vector2(26.0 * side, 10.0), 84.0 if near else 52.0, 0.25 if near else 0.32)


## Cinematic camera, called every frame with the cinematic time `t` (seconds): 1.0 → 1.35, held,
## then 1.35 → 0.95 → 1.0 on the shot.
func _fx_awaken_zoom(t: float) -> void:
	var z := 1.0
	if t < CINE_T_SHOT:
		z = lerpf(1.0, 1.35, Mx.ease(Mx.E.OUT_CUBIC, t / CINE_T_STAB))
	elif t < CINE_T_SHOT + 0.12:
		z = lerpf(1.35, 0.95, (t - CINE_T_SHOT) / 0.12)
	else:
		z = lerpf(0.95, 1.0, Mx.ease(Mx.E.OUT_QUAD, (t - CINE_T_SHOT - 0.12) / 0.35))
	G.fx.base_zoom = z


## Cinematic 0.25: the cutlass is driven into the ground at `at`; it stands in water, which runs off both ways.
func _fx_awaken_stab(p: Player, at: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var near := side == float(p.facing)
		_splash(at + Vector2(8.0 * side, 2.0), Vector2(-side, 0.0), 60.0 if near else 34.0, 0.26 if near else 0.2)
		_sea(at + Vector2(20.0 * side, 8.0), at + Vector2((230.0 if near else 150.0) * side, 8.0), 68.0 if near else 44.0, 0.42 if near else 0.34)
	G.fx.shake(0.45)


## Cinematic 0.25–0.90: ghost fire climbs his back (called every 0.05 s, `u` 0 → 1), one small flame above the other, and
## each lets go of a grain. It keeps behind him: his face stays free.
func _fx_awaken_rise(p: Player, u: float) -> void:
	# up the leg he kicks out behind him, then up his spine
	var hip := p.j.p[Rig.J_HIP]
	var on := p.j.p[Rig.J_FT_B].lerp(hip, u / 0.4) if u < 0.4 else hip.lerp(p.j.p[Rig.J_NECK], (u - 0.4) / 0.6)
	var at := p.to_world(on) + Vector2(-p.facing * 5.0 + G.rng_fx.randf_range(-4.0, 4.0), -12.0)
	G.fx.play(_art(&"spark"), at, Vector2(p.facing, 0.0), G.rng_fx.randf_range(18.0, 26.0) + 9.0 * u, 0.2, {"under": true, "col": Pal.PIRATE, "flip": p.facing < 0})
	G.fx.sparks(at, Vector2(-0.5 * p.facing, -1.0), 1, Pal.PIRATE, 260.0, 0.5, 0.24, 3.0)


## Cinematic 0.90: the head snaps up, the eyepatch burns away, the eye ignites.
func _fx_awaken_eye(p: Player) -> void:
	var eye := p.to_world(p.j.p[Rig.J_HEAD]) + Vector2(p.facing * 5.0, 0.0)
	G.fx.play(_art(&"spark"), eye + Vector2(p.facing * 10.0, 0.0), Vector2.RIGHT, 38.0, 0.2, {"col": Pal.PIRATE})
	G.fx.sparks(eye, Vector2.ZERO, 8, Pal.PIRATE, 300.0, 3.2, 0.25, 3.0)
	G.fx.impact_frame(2)


## Cinematic 1.00: the pistol fires at the sky from `muzzle`: the ball goes up, a wave goes out on both sides, and the
## smoke over him laughs. White flash, full trauma.
func _fx_awaken_shot(p: Player, muzzle: Vector2) -> void:
	var fx := G.fx
	_muzzle_fx(muzzle, Vector2.UP, 58.0)
	fx.play_line(_art(&"shot"), muzzle, muzzle + Vector2(0.0, -500.0), 30.0, 0.22, {"col": Pal.PIRATE})
	for side: float in [-1.0, 1.0]:
		var near := side == float(p.facing)
		_sea(p.position + Vector2(20.0 * side, 12.0), p.position + Vector2((350.0 if near else 270.0) * side, 12.0), 124.0 if near else 82.0, 0.48 if near else 0.4)
	_skull(muzzle + Vector2(0.0, -96.0), 96.0, 0.8)
	fx.sparks(p.chest(), Vector2.ZERO, 12, Pal.PIRATE, 640.0, 3.2, 0.4, 3.5)
	fx.shake(1.0)
	fx.flash(Pal.LIGHT, 0.4, 0.2)
	fx.dim(0.0)


## Cinematic 1.15: title, only when no HUD banner will show it (bot / headless runs).
func _fx_awaken_title(p: Player) -> void:
	G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성 — 유령선장", Pal.PIRATE, 40, 0.7)
	G.fx.text(p.chest() + Vector2(0.0, -76.0), AWAKEN_EPITHET, Pal.DARK, 20, 0.7)


## Cinematic over (or cancelled): give the camera and the screen back.
func _fx_awaken_end() -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)
