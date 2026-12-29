extends Job
## 마법사 (Mage) — the first RANGED job. He stands back and throws bolts from his staff at whatever is
## nearest; he is the frailest of the jobs and nothing he throws holds an enemy off, so what comes close
## is his problem. At round 13 his awakening is a CHOICE of element (Job.awaken_forms()).
##
##   basic   three throws from the staff (push, flick, overhead): bolts that bend toward their target.
##           The third is big: it goes through every body on its way and flinches what it hits.
##   trait   메아리: every 4th throw that lands is followed by one more small bolt (a &"proc").
##   skill   마력 폭발: a committed cast (rooted, no armour); the blast lands where enemies are thickest.
##
## THE JOB SHOWS BY TWO THINGS: a soft pointed hat (its tip trails the head on a spring and swings
## through; the brim gives) and a staff with an orb. One arcane fuchsia (Pal.MAGE) until he awakens.
##
## ================================ AWAKENING FORMS =====================================================
## The forms are the rows of FORMS; each row names one script that extends mage_form.gd.
## TO ADD AN ELEMENT (얼음, 번개 ...):
##   1. core/pal.gd      two constants in the mage block (accent + pale sibling). Rules: mage_form.gd.
##   2. tools/fx/kit/k_mage.py  one picture for its skill, and its line in ui/skill_icons.gd (see &"mage_fire").
##   3. jobs/mage_<id>.gd  `extends "res://src/jobs/mage_form.gd"`; mage_fire.gd is the worked example.
##   4. one row in FORMS below. Nothing else: the Director's cards, `--form=<id>`, saving ("awaken:<id>"),
##      the card's figure, the costume switch and the skill button all read the row and the script.
## THE FORM INTERFACE (all optional, defaults in mage_form.gd):
##   facts set in _init(): accent, accent_b, skill_label, skill_icon, skill_cd, heal (0.30-0.40),
##                         bolt_speed, bolt_turn, basic_tempo
##   setup(stance)                         build clips on the mage's stance
##   awaken_stats(p)                       its base-stat bumps (the heal and the skill swap are done here)
##   tick(p, dt)                           every step while awake (damage over time ...)
##   bolt_hit(p, kind, e, at, dir, sid, mult, src) -> int   what a bolt does to a body: 1 spent, 0 flies
##                                         on, -1 not handled. kind K_SMALL / K_BIG / K_ECHO: the echo
##                                         is the TRAIT, so this is also where the trait changes
##   echo(p, tgt, mult) -> bool            메아리 delivered the element's own way (true) instead of a bolt
##   bolt_end(kind, at, dir)               a bolt that found nobody
##   draw_bolt(ci, kind, at, dir, age, id) -> bool          the bolt in flight
##   has_marks() / draw_marks(ci)          what it leaves on enemies (read Enemy.stack_n, keep no list)
##   fx_cast(p, kind, at, dir) -> bool     the flash at the staff's head
##   skill(p) -> Dictionary                the awakened skill's action
##   cinematic(p) -> float                 the awakening (sets `lit` = 1 where the costume changes)
##   draw_staff_head(ci, at, d, s, charge) -> bool / draw_hat_cue(ci, tip, back, s)      the costume
## STATUSES need no engine edit: Enemy.add_stack / stack_n / take_stack (+ Enemy.STACK_STYLE for the
## pips), Actor.add_slow(mul, dur), Enemy.stun(sec), Enemy.add_vuln(id, add, dur) all exist.
## ======================================================================================================

const Bolts := preload("res://src/jobs/mage_bolts.gd")
const Form := preload("res://src/jobs/mage_form.gd")

const FORMS: Array[Dictionary] = [
	{
		"id": &"fire", "name": "불의 마법사", "title": "불", "script": "res://src/jobs/mage_fire.gd",
		"tagline": "마력탄이 터지며 번지고, 맞은 적은 계속 탄다.",
		"lines": ["평타가 터지며 주변까지 태운다", "화상: 5번까지 쌓이는 지속 피해", "스킬 · 불덩이: 더 넓게 떨어지고 불을 붙인다"],
		"icon": &"mage_fire", "accent": Pal.MAGE_FIRE, "tags": "넓게 / 오래 태우기",
	},
	{
		"id": &"ice", "name": "얼음의 마법사", "title": "얼음", "script": "res://src/jobs/mage_ice.gd",
		"tagline": "맞을수록 느려지다 얼어붙고, 언 적은 깨진다.",
		"lines": ["평타가 서리를 쌓는다. 쌓일수록 느려진다", "서리 4번이면 얼어붙는다. 언 적은 더 아프게 맞고, 쓰러지면 깨져 주변을 친다", "스킬 · 얼음 기둥: 범위 안을 전부 얼린다"],
		"icon": &"mage_ice", "accent": Pal.MAGE_ICE, "tags": "얼리기 / 안전",
	},
	{
		"id": &"bolt", "name": "번개의 마법사", "title": "번개", "script": "res://src/jobs/mage_bolt.gd",
		"tagline": "빠르게 쏘고, 번개가 옆의 적으로 튄다.",
		"lines": ["평타가 빨라지고 적 서너 명에게 튄다. 튈 때마다 약해진다", "메아리는 하늘에서 벼락으로 떨어진다", "스킬 · 번개 폭풍: 잠시 동안 주변 적에게 벼락이 쏟아진다"],
		"icon": &"mage_bolt", "accent": Pal.MAGE_BOLT, "tags": "빠르게 / 여럿",
	},
]

const K_SMALL := 0
const K_BIG := 1
const K_ECHO := 2

# ---- numbers (the balance pass tunes these) ----------------------------------------------------------------
const RANGE := 430.0                 # engage range: the auto-attack starts this far out
const BOLT_SPEED := 860.0
const BOLT_TURN := 4.5               # rad/s a bolt bends toward the body it was thrown at
const BOLT_R: Array[float] = [9.0, 13.0, 8.0]
const B_DUR: Array[float] = [0.55, 0.45, 0.65]             # 33 / 27 / 39 frames
const B_REL: Array[float] = [14.0 / 33.0, 9.0 / 27.0, 19.0 / 39.0]
const B_CW: Array[float] = [0.74, 0.72, 0.78]
const B_MULT: Array[float] = [1.0, 1.0, 2.5]
const B_TAG: Array[StringName] = [&"mage_b1", &"mage_b2", &"mage_b3"]
const ECHO_EVERY := 4
const ECHO_MULT := 1.0
const ECHO_DELAY := 0.10
const ECHO_SPEED := 760.0
const ECHO_TURN := 9.0
# ---- skill: 마력 폭발 -----------------------------------------------------------------------------------------
const SK_DUR := 0.80                 # 48 frames
const SK_T_LAND := 27.0 / 60.0
const SK_T_FREE := 0.62
const SK_RANGE := 440.0
const SK_CLUSTER := 130.0
const SK_AHEAD := 260.0
const SK_R := 145.0
const SK_MULT := 4.6
const SK_KNOCK := 120.0
const SK_LAUNCH := 40.0
# ---- 전용 증강 (job-only augments: traits()) ----------------------------------------------------------------------
const TR_ECHO_GAP := 0.09            # 메아리 세 발: seconds between them
const TR_SPLIT := 0.5                # 세 갈래 마법: what each side bolt carries (× ATK, before the element's share) ...
const TR_SPLIT_A := 0.38             # ... and how far to the side it leaves (radians)
const TR_HOP_R := 260.0              # 이어서 맞히기: how far the next body may be from the one that fell
const TR_THREE := 0.7                # 메아리 세 발: what the two echoes that come with the first one do of its damage
const TR_AGAIN := 0.6                # 마법 한 번 더: the share of itself the skill comes back with
const TR_SHIELD := 0.015              # 메아리 보호막: share of max health a 메아리 gives ...
const TR_SHIELD_MAX := 0.08          # ... up to this much
const TR_PUSH_EVERY := 4.0           # 가까운 적 밀치기: seconds between two
const TR_PUSH_NEAR := 70.0           # ... an enemy this close (edge) sets it off ...
const TR_PUSH_R := 130.0             # ... and it reaches this far (× area)
const TR_PUSH_KNOCK := 190.0
const TR_PUSH_MULT := 1.4
const TR_WALK := 0.65                # 걸으면서 스킬: the share of his speed he keeps while he casts
const TR_CD := 1.0                   # 메아리 충전: seconds a 메아리 takes off the skill's cooldown
# ---- handed down (sub job) ----------------------------------------------------------------------------------
const LEG_FAN_EVERY := 4             # 마력탄 세 발: every 4th swing ...
const LEG_FAN_MULT := 0.3            # ... three bolts of this much, each to its own body
const LEG_FAN_SPREAD := 0.62         # how far apart they leave (radians); they bend home from there
const LEG_SK_CD := 12.0
const LEG_SK_MULT := 4.4
# ---- look ---------------------------------------------------------------------------------------------------
const STAFF_DOWN := 36.0             # px of shaft below the hand
const ORB_R := 5.0
const HAT_N := 7                     # stations along the cone
const TIP_K := 190.0                 # the hat tip's spring ...
const TIP_DRAG := 9.0                # ... and how fast it loses its swing
const TIP_MAX := 17.0
# ---- his drawings before he has an element (tools/fx/jobs/mage.py; each element has a book of its own) ----------------
static var A_ORB := Brush.art(&"mage", &"orb")
static var A_CAST := Brush.art(&"mage", &"cast")
static var A_RING := Brush.art(&"mage", &"ring")
static var A_BLAST := Brush.art(&"mage", &"blast")
static var A_RISE := Brush.art(&"mage", &"rise")

# ---- poses and clips (built once; keys on 60 fps frames) ---------------------------------------------------------
## Idle: upright, the staff held like a walking stick a little ahead of him, the off hand loose.
static var STANCE_M: PackedFloat32Array = Rig.pose({
	"torso": -2, "head": 2, "armF": 36, "elbowF": 44, "weaponF": 84, "armB": -10, "elbowB": 16,
	"legF": 10, "kneeF": 4, "legB": -10, "kneeB": 6,
})
## THE GLIDE: short, soft, quick steps under a body that rides on one long wave, up over two steps and down over the
## next two, tipping back on the crest; the staff and the sleeve arm are towed behind him and swing with it. The elements walk a little differently: fire hurries and leans into it, ice
## holds itself like a post, lightning cannot carry its staff still.
## [steps for every one of the plain run, style, staff behind him (absolute), its sway, sleeve arm, its sway]
static func _gait(k: float, o: Dictionary) -> Dictionary:
	var d := {"stride": 20.0, "lean": 7.0, "arm_swing": 6.0, "elbow": 12.0, "knee": 13.0, "bob": 1.2, "twist": 0.6, "spine": 3.0, "sq": 0.02,
		"sink": 4.4, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * k), "steps": k, "staff": 244.0, "sway": 11.0, "sleeve": -40.0, "wave": 1.0}
	d.merge(o, true)
	return Rig.run_style(d)


static var RUN_M: Dictionary = _gait(1.5, {})
static var RUN_OF: Dictionary = {
	&"fire": _gait(1.72, {"lean": 10.0, "knee": 18.0, "bob": 1.3, "staff": 252.0, "sway": 8.0, "sleeve": -44.0, "spine": 4.0}),
	&"ice": _gait(1.32, {"lean": -1.0, "knee": 3.0, "bob": 0.2, "staff": 236.0, "sway": 1.0, "sleeve": -20.0, "spine": 0.0, "sq": 0.0, "sink": 1.0, "wave": 0.0}),
	&"bolt": _gait(1.6, {"lean": 5.0, "knee": 14.0, "bob": 1.0, "staff": 246.0, "sway": 3.0, "sleeve": -38.0}),
}

## Setting off: he tips forward off his toes; the staff, upright a moment ago, is still up when he is already moving.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 12, "spine": 6, "head": -6, "rootY": -2, "squash": 0.05, "armF": 46, "elbowF": 26, "weaponF": -142, "armB": 22, "elbowB": 8}},
	{"t": 0.45, "p": {"torso": 8, "spine": 4, "head": -4, "rootY": 0, "squash": -0.02, "armF": 14, "elbowF": 8, "weaponF": -42, "armB": 4}, "e": "out_quad"},
	{"t": 0.75, "p": {"torso": -2, "spine": -2, "head": 1, "armF": -4, "weaponF": 14, "armB": -6}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armB": 0.08}})
## Stopping: his feet are done before he is. The body drifts on over them, up onto the toes, hangs there and comes
## down; the staff swings through from behind like the clapper of a bell, the sleeve arrives last.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -12, "spine": -8, "head": 7, "rootX": -7, "rootY": 4, "squash": -0.04, "armF": -58, "elbowF": -24, "weaponF": 162, "armB": -26, "elbowB": -6}},
	{"t": 0.17, "p": {"torso": -7, "spine": -7, "head": 5, "rootX": 1, "rootY": 0, "squash": 0.03, "armF": -20, "elbowF": -8, "weaponF": 58, "armB": -34, "elbowB": -8}, "e": "in_out_sine"},
	{"t": 0.38, "p": {"torso": 9, "spine": 5, "head": -5, "rootX": 9.5, "rootY": -3, "squash": 0.07, "armF": 18, "elbowF": 8, "weaponF": -56, "armB": -6, "elbowB": 6}, "e": "in_out_sine"},
	{"t": 0.5, "hold": true, "p": {"torso": 8, "rootX": 9, "armB": 34, "elbowB": 26, "weaponF": -48}, "e": "in_out_sine"},
	{"t": 0.7, "p": {"torso": -4, "spine": 1, "head": 5, "rootX": -2.5, "rootY": 3, "squash": -0.05, "armF": -7, "elbowF": -2, "weaponF": 22, "armB": 40, "elbowB": 26}, "e": "in_out_sine"},
	{"t": 0.86, "p": {"torso": 0.8, "rootX": 0, "rootY": 0, "squash": 0.0, "armF": 2, "weaponF": -6, "armB": -8, "elbowB": -4}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armB": 0.05, "head": 0.03}})
## Turning: he spins on the spot like a door; the staff still points where he was going and comes over the top.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -9, "spine": -5, "head": 7, "rootY": -1.5, "squash": 0.05, "armF": 66, "elbowF": 26, "weaponF": -216, "armB": 74, "elbowB": 20, "twist": -5}},
	{"t": 0.34, "p": {"torso": 3, "spine": 1, "head": -2, "rootY": 0, "armF": 40, "elbowF": 18, "weaponF": -112, "armB": 26, "elbowB": 10, "twist": 2}, "e": "in_out_sine"},
	{"t": 0.68, "p": {"torso": 3, "head": -2, "armF": -6, "elbowF": 0, "weaponF": 20, "armB": -10}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armB": 0.06}})
## Struck: he weighs nothing. He goes over like a reed, the staff thrown up; then he catches himself on it, both
## hands round the shaft and its foot on the floor, and hangs there before he straightens.
static var M_HURT_B: Array = Rig.clip(STANCE_M, [
	Keys.k(0.0, [116, 34, 208], [-74, -8, 0], {"torso": -31, "spine": -40, "head": -14, "rootX": -7, "legF": 44, "kneeF": 26, "legB": -8, "kneeB": 16, "squash": 0.08, "headSq": 0.1, "twist": 5}),
	Keys.k(0.24, [124, 30, 216], [-86, -10, 0], {"torso": -37, "spine": -44, "head": -20, "rootX": -9, "legF": 50, "kneeF": 26, "legB": -6, "kneeB": 20, "squash": 0.05, "headSq": 0.05, "twist": 6}),
	Keys.k(0.6, [44, 14, 168], [30, 44, 0], {"torso": 34, "spine": 26, "head": 6, "rootX": -2, "legF": 34, "kneeF": 50, "legB": -26, "kneeB": 34, "squash": -0.1, "twist": 2}, "in_quad"),
	Keys.k(0.76, [46, 20, 170], [34, 40, 0], {"torso": 29, "spine": 24, "head": 10, "rootX": -1, "legF": 32, "kneeF": 44, "legB": -24, "kneeB": 30, "squash": -0.06}, "out_quad"),
	{"t": 1.0, "p": {"torso": 3, "spine": 4}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.04}})
static var M_HURT_F: Array = Rig.clip(STANCE_M, [
	Keys.k(0.0, [-28, 30, 246], [-96, -14, 0], {"torso": 24, "spine": -44, "head": -26, "rootX": 6, "legF": 18, "kneeF": 14, "legB": -38, "kneeB": 58, "squash": 0.07, "headSq": 0.1, "twist": -5}),
	Keys.k(0.24, [-22, 34, 250], [-108, -16, 0], {"torso": 30, "spine": -48, "head": -32, "rootX": 9, "legF": 24, "kneeF": 16, "legB": -44, "kneeB": 66, "squash": 0.04, "headSq": 0.05, "twist": -6}),
	Keys.k(0.58, [62, 10, 194], [52, 26, 0], {"torso": 44, "spine": 24, "head": -4, "rootX": 6, "legF": 46, "kneeF": 58, "legB": -34, "kneeB": 26, "squash": -0.1, "twist": 3}, "in_quad"),
	Keys.k(0.76, [58, 18, 188], [48, 32, 0], {"torso": 36, "spine": 22, "head": 2, "rootX": 5, "legF": 42, "kneeF": 50, "legB": -30, "kneeB": 24, "squash": -0.06}, "out_quad"),
	{"t": 1.0, "p": {"torso": 5, "spine": 5}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.04}})

## B1 밀어 쏘기 (33 f): the staff is drawn back over the shoulder, then pushed straight at the target.
static var CLIP_B1: Array = Rig.clip(STANCE_M, [
	{"t": 0.0, "p": {"armF": 12, "elbowF": 78, "weaponF": 108, "torso": -4}},
	{"t": 8.0 / 33.0, "p": {"armF": -38, "elbowF": 118, "weaponF": 150, "torso": -12, "spine": -10, "twist": -6, "head": 6, "rootX": -3,
		"armB": 42, "elbowB": 58, "legF": 16, "kneeF": 8, "legB": -14, "kneeB": 10}, "e": "out_cubic"},
	{"t": 12.0 / 33.0, "hold": true, "p": {"torso": -14, "armF": -44, "weaponF": 156}},
	{"t": 14.0 / 33.0, "p": {"armF": 86, "elbowF": 4, "weaponF": 10, "strAF": 0.28, "torso": 18, "spine": 10, "twist": 8, "head": -4, "rootX": 5,
		"armB": -30, "elbowB": 22, "legF": 20, "kneeF": 14, "legB": -18, "kneeB": 8}, "e": "in_quad", "smear": 1},
	{"t": 15.0 / 33.0, "hold": true, "p": {}},
	{"t": 21.0 / 33.0, "prev": true, "p": {"strAF": 0.04, "armF": 79, "elbowF": 10, "weaponF": 18, "torso": 13, "spine": 5}, "e": "out_back"},
	{"t": 25.0 / 33.0, "hold": true, "p": {"torso": 11}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.04, "elbowB": 0.03}})

## B2 올려 쏘기 (27 f): a dip, then the staff flicks up from the knee and the whole body rises with it.
static var CLIP_B2: Array = Rig.clip(STANCE_M, [
	{"t": 0.0, "p": {"armF": 30, "elbowF": 40, "weaponF": 104, "torso": 2}},
	{"t": 5.0 / 27.0, "p": {"armF": 16, "elbowF": 12, "weaponF": 44, "torso": 10, "spine": 8, "head": 6, "rootY": 4, "twist": 5,
		"armB": -28, "elbowB": 40, "legF": 22, "kneeF": 24, "legB": -16, "kneeB": 22}, "e": "out_cubic"},
	{"t": 7.0 / 27.0, "hold": true, "p": {"rootY": 5, "armF": 12}},
	{"t": 9.0 / 27.0, "p": {"armF": 126, "elbowF": 6, "weaponF": -16, "strAF": 0.24, "torso": -8, "spine": -8, "head": -8, "rootY": -4, "twist": -4,
		"squash": 0.05, "armB": -36, "elbowB": 14, "legF": 8, "kneeF": 2, "legB": -12, "kneeB": 4}, "e": "in_quad", "smear": 1},
	{"t": 10.0 / 27.0, "hold": true, "p": {}},
	{"t": 15.0 / 27.0, "prev": true, "p": {"strAF": 0.03, "armF": 118, "elbowF": 14, "weaponF": -6, "torso": -5, "rootY": -1, "squash": 0.0}, "e": "out_back"},
	{"t": 19.0 / 27.0, "hold": true, "p": {"torso": -3}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.05}})

## B3 내려 쏘기 (39 f): both hands lift the staff over the head, the orb swells, and it is thrown down.
static var CLIP_B3: Array = Rig.clip(STANCE_M, [
	{"t": 0.0, "p": {"armF": 62, "elbowF": 58, "weaponF": 70, "armB": 30, "elbowB": 50}},
	{"t": 9.0 / 39.0, "p": {"armF": 166, "elbowF": 22, "weaponF": -6, "armB": 148, "elbowB": 32, "torso": -12, "spine": -14, "head": -12,
		"rootY": -5, "squash": 0.05, "legF": 8, "kneeF": 2, "legB": -8, "kneeB": 2}, "e": "out_cubic"},
	{"t": 16.0 / 39.0, "hold": true, "p": {"torso": -15, "armF": 173, "rootY": -6, "spine": -16}},
	{"t": 19.0 / 39.0, "p": {"armF": 74, "elbowF": 6, "weaponF": 8, "strAF": 0.3, "armB": 34, "elbowB": 44, "torso": 26, "spine": 14, "twist": 9,
		"head": 8, "rootY": 5, "rootX": 7, "squash": -0.05, "legF": 26, "kneeF": 30, "legB": -22, "kneeB": 16}, "e": "in_quad", "smear": 1},
	{"t": 20.0 / 39.0, "hold": true, "p": {}},
	{"t": 27.0 / 39.0, "prev": true, "p": {"strAF": 0.05, "armF": 68, "elbowF": 12, "torso": 20, "spine": 8, "rootY": 3, "squash": 0.0}, "e": "out_back"},
	{"t": 31.0 / 39.0, "hold": true, "p": {"torso": 18}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.045, "elbowB": 0.03}})

## Skill 마력 폭발 (48 f): the staff is planted with both hands and he sinks behind it while the orb
## gathers; then it is thrust at the sky and the blast comes down.
static var CLIP_SKILL: Array = Rig.clip(STANCE_M, [
	{"t": 0.0, "p": {"armF": 40, "elbowF": 54, "weaponF": 84}},
	{"t": 8.0 / 48.0, "p": {"armF": 58, "elbowF": 52, "weaponF": 70, "armB": 72, "elbowB": 58, "torso": 8, "spine": 8, "head": 8,
		"rootY": 4, "legF": 18, "kneeF": 20, "legB": -16, "kneeB": 18}, "e": "out_cubic"},
	{"t": 22.0 / 48.0, "hold": true, "p": {"rootY": 7, "torso": 11, "spine": 11, "head": 10}},
	{"t": 26.0 / 48.0, "p": {"armF": 172, "elbowF": 6, "weaponF": 2, "strAF": 0.22, "armB": -24, "elbowB": 18, "torso": -10, "spine": -12,
		"head": -14, "rootY": -6, "squash": 0.06, "legF": 8, "kneeF": 2, "legB": -10, "kneeB": 2}, "e": "in_quad", "smear": 1},
	{"t": 27.0 / 48.0, "hold": true, "p": {}},
	{"t": 34.0 / 48.0, "prev": true, "p": {"strAF": 0.04, "armF": 162, "torso": -6, "rootY": -2, "squash": 0.0}, "e": "out_back"},
	{"t": 39.0 / 48.0, "hold": true, "p": {"torso": -4}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.04}})

## The win gesture: the staff's foot raps the ground beside him, and his element answers over the open hand.
const W_TAP := 0.24
const W_ANSWER := 0.34
static var C_WIN: Array = Rig.clip(STANCE_M, [
	{"t": 0.0, "p": {}},
	Keys.k(0.12, [-10, 60, 178], [-20, 40, 0], {"torso": -5, "spine": -5, "head": 2, "squash": 0.05, "rootX": -2, "legF": 10, "kneeF": 2, "legB": -10, "kneeB": 2}, "out_quad"),
	Keys.k(W_TAP, [-44, 26, 187], [4, 62, 0], {"torso": 6, "spine": 6, "head": 8, "squash": -0.07, "legF": 16, "kneeF": 16, "legB": -14, "kneeB": 14}, "in_quad"),
	Keys.k(0.38, [-50, 32, 188], [40, 58, 0], {"torso": -4, "spine": -4, "head": 12, "squash": 0.03, "legF": 12, "kneeF": 2, "legB": -12, "kneeB": 2}, "out_back"),
	Keys.k(0.84, [-49, 32, 188], [38, 60, 0], {"torso": -2, "spine": -2, "head": 16, "squash": 0.0, "legF": 12, "kneeF": 3, "legB": -12, "kneeB": 3}, "out_quad"),
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})

## The opening: he stands behind the staff with both hands on it, his chin down. He lifts it, brings its foot
## down on the floor, and his element comes up out of the floor round it; it lifts his chin and throws the sleeve back.
const OP_LIFT := 0.17
const OP_KNOCK := 0.31
const OP_FREE := 0.60
static var C_OPEN: Array = Rig.clip(STANCE_M, [
	Keys.k(0.0, [52, 62, 178], [28, 74, 0], {"torso": 7, "spine": 8, "head": 12, "legF": 8, "kneeF": 6, "legB": -7, "kneeB": 6}),
	Keys.k(OP_LIFT, [84, 58, 181], [66, 64, 0], {"torso": -9, "spine": -10, "head": -2, "rootY": -3, "squash": 0.07, "legF": 6, "kneeF": 0, "legB": -6, "kneeB": 0}, "in_out_sine"),
	Keys.k(OP_KNOCK, [42, 34, 177], [20, 50, 0], {"torso": 19, "spine": 14, "head": 0, "rootX": 2, "legF": 22, "kneeF": 28, "legB": -18, "kneeB": 24, "squash": -0.11}, "in_cubic"),
	Keys.k(0.37, [43, 34, 177], [21, 50, 0], {"torso": 20, "spine": 14, "head": 1, "rootX": 2, "legF": 22, "kneeF": 29, "legB": -18, "kneeB": 25, "squash": -0.09}),
	Keys.k(0.50, [62, 32, 174], [-46, -10, 0], {"torso": -9, "spine": -12, "head": -8, "legF": 12, "kneeF": 2, "legB": -12, "kneeB": 2, "squash": 0.06, "twist": 4}, "out_back"),
	Keys.k(OP_FREE + 0.08, [60, 34, 173], [-52, 0, 0], {"torso": -8, "spine": -10, "head": -6, "legF": 12, "kneeF": 3, "legB": -12, "kneeB": 3, "squash": 0.03, "twist": 3}, "out_quad"),
	{"t": 0.88, "p": {"torso": 1, "spine": 1, "head": 4, "armB": 2, "squash": -0.02}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03, "armB": 0.03}})

# ---- state ------------------------------------------------------------------------------------------------
var _pl: Player = null
var _legacy_mode: bool = false       # this instance only serves the 메아리 legacy on another main job
var _form: Form = null               # the chosen element (null until the choice)
## The colour of his shots (Player.job_accent): the element's once he has one.
var accent: Color:
	get:
		return _form.accent if _dressed() else Pal.MAGE
var _bolts: Bolts = null
var _acts: Array[Dictionary] = []
var _act_skill: Dictionary = {}
var echo_every: int = ECHO_EVERY
var echo_mult: float = ECHO_MULT
var _echo_n: int = 0
var _echo_side: float = 1.0          # the echo leaves to one side, then the other
var _landed := PackedInt32Array([0, 0, 0, 0])   # the last throws that have connected (_bolt_hit)
var _landed_i: int = 0
# 전용 증강 (all off until on_trait)
var _tr_echo3: bool = false
var _tr_split: bool = false
var _tr_hop: float = 0.0             # the reach given to the bolts' hop_r
var _tr_again: float = 0.0
var _tr_shield: bool = false
var _tr_push: bool = false
var _push_at: float = 0.0            # when it can happen again
var _tr_walk: float = 0.0
var _tr_cd: bool = false
var _charge: float = 0.0             # 0..1: the orb swelling before a big throw / the blast
var _sk_to: Vector2 = Vector2.ZERO
var _sk_done: bool = false
var _leg_n: int = 0                  # 마력탄 세 발: swings since the last three
var _act_sub: Dictionary = {}
var _lean: float = 0.0               # 0..1: he leans on the staff (idle_pose), its foot is on the floor ...
var _lean_at: float = -1.0           # ... and when that was last so
var _look: float = 0.0               # CardArt.wake() sets it to 1: draw the awakened costume
# the hat's tip: a small weight on a soft cone (world space; figure space in _tip_off)
var _tip_live: bool = false
var _tip_w: Vector2 = Vector2.ZERO
var _tip_v: Vector2 = Vector2.ZERO
var _tip_off: Vector2 = Vector2.ZERO


func _init() -> void:
	id = &"mage"
	name = "마법사"
	title = "지팡이 마법사"
	tags = "원거리 / 넓게 / 약한 몸"
	tagline = "멀리서 쏜다. 붙으면 약하다."
	glyph = "마"
	base_stats = {"max_hp": 92.0, "atk": 10.0, "aspd": 1.0, "move": 250.0, "def": 0.0, "crit": 0.05, "crit_dmg": 1.5}
	skill_label = "마력 폭발"
	skill_icon = &"mage_blast"
	skill_cd = 9.0
	combo_len = 3
	aim_range = RANGE
	engage_range = RANGE
	stance = STANCE_M
	run_style = RUN_M
	moves = {&"start": [M_START, 0.26], &"stop": [M_STOP, 0.62], &"turn": [M_TURN, 0.30], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.6, "accel": 1.0, "stop": 0.8}
	awaken_name = "원소 각성"
	awaken_title = "마법사 각성"
	awaken_tagline = _choice_line()
	_build_actions()


func _build_actions() -> void:
	var clips: Array = [CLIP_B1, CLIP_B2, CLIP_B3]
	_acts = []
	for i in 3:
		var a := {
			"id": B_TAG[i], "kind": &"basic", "dur": B_DUR[i], "aspd": true, "clip": clips[i], "move": 0.85,
			"aim_range": RANGE, "aim_pose": 0.8, "aim_back": 0.5, "strike_t": B_REL[i], "cancel": B_CW[i], "blend": 0.034,
			"on_update": _combo_hold, "events": [{"t": B_REL[i], "fn": _release.bind(i)}],
		}
		if i == 2:
			a["on_update"] = _b3_update
			a["on_end"] = _b3_end
		_acts.append(a)
	_act_skill = {
		"id": &"mage_blast", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": CLIP_SKILL, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "cancel": SK_T_FREE / SK_DUR,
		"on_start": _sk_start, "on_update": _sk_update, "on_end": _sk_end,
		"events": [{"t": SK_T_LAND / SK_DUR, "fn": _sk_land}],
	}


# ---- contract -----------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_pl = p
	_legacy_mode = false
	_echo_n = 0
	_landed.fill(0)
	echo_every = ECHO_EVERY
	echo_mult = ECHO_MULT
	_tip_live = false
	_charge = 0.0
	p.on(&"basic_connect", _on_connect, &"job")
	p.keep_vars(&"mage", self, [&"_echo_n", &"_echo_side", &"_landed", &"_landed_i"])
	p.keep(&"mage_form", func() -> Dictionary: return _form.keep() if _form != null else {}, func(d: Variant) -> void:
		if _form != null:
			_form.take_back(d))


func basic(_p: Player, idx: int) -> Dictionary:
	return _acts[clampi(idx, 0, 2)]


func skill(p: Player) -> Dictionary:
	if awakened and _form != null:
		var a := _form.skill(p)
		if not a.is_empty():
			return a
	return _act_skill


func update(p: Player, dt: float) -> void:
	_tick_hat(p, dt)
	var node := _node()
	if awakened and _form != null:
		_form.tick(p, dt)
		node.marks_on = _form.has_marks()
	else:
		node.marks_on = false
	if _tr_push and G.t >= _push_at:
		_push_check(p)
	if not p.acting():
		_charge = maxf(0.0, _charge - dt * 6.0)


func win_clip() -> Dictionary:
	return win(&"mage_win", C_WIN, 0.74, [0.38, 0.84], {"events": [{"t": W_TAP, "fn": _win_tap}]})


func _win_tap(_p: Player) -> void:
	Sfx.play(&"jump_land", 0.3, 1.7)


## The answer: a flame, a flake, a spark — for a mage without an element the light of his own bolt. It jumps up
## out of the palm, floats there, and goes out.
func _draw_answer(ci: CanvasItem, j: Rig.Joints, f: float) -> void:
	var k := Mx.ease(Mx.E.OUT_BACK, clampf((f - W_ANSWER) / 0.1, 0.0, 1.0)) * (1.0 - smoothstep(0.84, 0.92, f))
	if k <= 0.05:
		return
	var at := j.hand(false) + Vector2(1.0, -7.0 - 5.0 * minf(k, 1.0) + sin(f * 16.0))
	if _dressed() and _form.draw_palm(ci, at, k * j.s):
		return
	Brush.put(ci, A_ORB, int(G.t * 12.0) % 3, 0, at + Vector2(0.0, -4.0), Vector2.UP, 11.0 * k * j.s, Pal.MAGE)


func open_clip() -> Dictionary:
	return open_move(&"mage_open", C_OPEN, 0.95, {"events": [{"t": OP_KNOCK, "fn": _open_knock}]})


## The staff's foot is on the floor: what he is answers out of it.
func _open_knock(p: Player) -> void:
	Sfx.play(&"jump_land", 0.3, 1.5)
	var at := p.position + Vector2(33.0 * float(p.facing), 1.0)
	if _dressed() and _form.fx_open(p, at):
		return
	G.fx.play(A_RISE, at, Vector2(p.facing, 0.0), 54.0, 0.36, {"col": Pal.MAGE, "under": true, "flip": p.facing < 0})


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


## Standing: he breathes behind the staff, and every few seconds leans on it to look into its light, the open hand
## held up to it.
const HABIT := 4.7
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 0.8)
	out[Rig.WEAPON_F] += sin(time * TAU / 3.1) * 2.2          # the staff is never quite still
	var c := fposmod(_rested(p, time), HABIT)
	if c < 2.4:
		return
	var h := smoothstep(2.4, 2.85, c) * (1.0 - smoothstep(3.9, 4.45, c))
	_lean = h
	_lean_at = G.t
	var hand := smoothstep(2.6, 3.1, c) * (1.0 - smoothstep(3.8, 4.35, c))
	out[Rig.TORSO] += 9.0 * h
	out[Rig.SPINE] += 11.0 * h
	out[Rig.HEAD] += 4.0 * h - 10.0 * smoothstep(2.4, 2.7, c) * (1.0 - smoothstep(2.7, 3.0, c))
	out[Rig.ARM_F] += 8.0 * h
	out[Rig.ELBOW_F] += 16.0 * h
	out[Rig.WEAPON_F] -= 18.0 * h
	out[Rig.ARM_B] += 58.0 * hand
	out[Rig.ELBOW_B] += (66.0 + 7.0 * sin(c * 9.0)) * hand
	Rig.plant(out, out, 3.0 * h, 2.0 * h)


func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	var o: Dictionary = RUN_OF.get(awaken_form, RUN_M) if awakened else RUN_M
	var ph := phase * float(o.steps)
	Rig.run(out, stance, ph, o)
	# the long wave: the hips ride it (the legs follow), the chest tips against it, the head stays on the mark
	var wave := float(o.wave)
	var crest := sin(ph * 0.5) * wave
	Rig.plant(out, out, 0.0, -3.4 * crest)
	out[Rig.ROOT_Y] -= 3.4 * crest
	out[Rig.TORSO] -= 5.5 * sin(ph * 0.5 + 0.5) * wave
	out[Rig.HEAD] += 3.0 * sin(ph * 0.5 + 0.2) * wave
	# what he tows rides on the steps a beat late: the staff out behind him, the sleeve arm under it
	var w := sin(ph - 0.8)
	var sway := float(o.sway)
	var staff := float(o.staff) + sin(ph * 0.5) * sway + w * sway * 0.4
	var sleeve := float(o.sleeve) + sin(ph * 0.5 - 0.9) * sway * 1.4
	if awakened and awaken_form == &"bolt" and p != null:
		# lightning: every so often a jolt runs through the arms
		var j := fposmod(p.anim_time, 0.62)
		if j < 0.1:
			staff += (1.0 - j * 10.0) * 24.0
			sleeve -= (1.0 - j * 10.0) * 20.0
	out[Rig.ARM_F] = -22.0 + w * 2.0
	out[Rig.ELBOW_F] = 20.0
	out[Rig.WEAPON_F] = staff - out[Rig.ARM_F] - out[Rig.ELBOW_F]
	out[Rig.ARM_B] = sleeve
	out[Rig.ELBOW_B] = 8.0 + w * sway * 0.5


func facts() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		body_fact(),
		blows_fact("마력탄 3연사", "작은 마력탄 둘과 큰 마력탄 하나를 쏜다. 큰 것은 적을 꿰뚫는다. 조금씩 적을 따라 휜다.",
			[["첫째", B_MULT[0], "b1"], ["둘째", B_MULT[1], "b2"], ["큰 마력탄", B_MULT[2], "b3"]], [["닿는 거리", share(RANGE)]]),
		fact("특성", "메아리", "평타가 적을 맞힌 수를 센다. 다 차면 마력탄이 한 발 더 나가 그 적을 쫓아간다.",
			[["메아리까지", "%d번 맞히기" % ECHO_EVERY, "t_every"], ["메아리의 피해", pct(ECHO_MULT), "t_echo"]]),
		fact("스킬", skill_label, "적이 가장 많이 모인 곳에 떨어져, 넓게 터지며 밀어낸다.",
			[["한 적에게", pct(SK_MULT), "skill"], ["쿨타임", sec(skill_cd), "cd"], ["터지는 넓이", span(SK_R)], ["닿는 거리", share(SK_RANGE)]]),
	]
	for f in FORMS:
		var form: RefCounted = load(f.script).new()
		out.append(fact("각성", f.name, f.tagline, gain_nums(form.gain, form.heal) + form.facts() + [["쿨타임", sec(form.skill_cd)]]))
	out.append(fact("강점", "", "멀리서 넓게 친다. 각성할 때 불, 얼음, 번개 가운데 하나를 골라 그 판에 맞출 수 있다."))
	out.append(fact("약점", "", "몸이 약하고 스킬을 쓰면 멈춰 선다. 적이 붙으면 위험하다."))
	return out


func card_lines() -> Array[String]:
	return ["평타: 지팡이로 마력탄 3연사. 세 번째는 크고 꿰뚫는다", "특성 · 메아리: 네 번 맞힐 때마다 마력탄 한 발 더", "스킬 · 마력 폭발: 적이 몰린 곳에 넓게 %s. 쿨타임 %s" % [pct(SK_MULT), sec(skill_cd)]]


func awaken_lines() -> Array[String]:
	var out: Array[String] = []
	if _form != null:
		for f in FORMS:
			if f.id == awaken_form:
				for ln: Variant in f.lines:
					out.append(String(ln))
		return out
	# before the choice (the codex reads this from a job nobody plays): one line per element
	for f in FORMS:
		out.append("%s: %s" % [f.title, f.tagline])
	return out


func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"echo", "kind": "trait", "name": "메아리", "desc": "평타가 5번 맞을 때마다 마력탄 한 발. 60%",
			"detail": "다섯 번째에 맞은 적을 쫓아가고, 그 적이 쓰러졌으면 가장 가까운 적에게 간다. 특성·프리즘 피해로 친다. 스테이지가 바뀌어도 이어서 센다.",
			"apply": func(p: Player) -> void: _legacy(p, &"echo"),
		},
		{
			"id": &"fan", "kind": "basic", "name": "마력탄 세 발", "desc": "평타 %s번마다 마력탄 세 발. %s씩" % [str(LEG_FAN_EVERY), pct(LEG_FAN_MULT)],
			"detail": "빗나간 평타도 센다. 세 발이 가까운 적을 하나씩 쫓아가고, 적이 모자라면 남은 발은 첫 적에게 간다. 특성·프리즘 피해로 친다.",
			"apply": func(p: Player) -> void: _legacy(p, &"fan"),
		},
		{
			"id": &"blast", "kind": "skill", "name": "마력 폭발", "desc": "적이 몰린 곳에 떨어진다. %s, 쿨타임 %s" % [pct(LEG_SK_MULT), sec(LEG_SK_CD)],
			"detail": "화면 폭의 3/4쯤 안에서 적이 가장 많은 곳에 0.45초 뒤 떨어져, 화면 폭의 1/5쯤 안의 적을 밀어낸다. 적이 없으면 앞에 떨어진다.",
			"apply": func(p: Player) -> void: _legacy(p, &"blast"),
		},
	]


# ---- awakening forms ------------------------------------------------------------------------------------------

func awaken_forms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in FORMS:
		out.append({"id": f.id, "name": f.name, "title": f.title, "tagline": f.tagline, "lines": f.lines, "icon": f.icon, "accent": f.accent,
			"tags": f.get("tags", "")})
	return out


func set_awaken_form(fid: StringName) -> void:
	if _form != null and awaken_form == fid:
		return
	Brush.warm([StringName("mage_%s" % fid)])
	for f in FORMS:
		if f.id != fid:
			continue
		var scr := load(String(f.script)) as GDScript
		if scr == null or not scr.can_instantiate():
			push_error("mage: the script of form '%s' failed to load" % fid)
			return
		awaken_form = fid
		_form = scr.new() as Form
		_form.setup(STANCE_M)
		_tell_form()
		awaken_name = String(f.name)
		awaken_tagline = String(f.tagline)
		return
	push_warning("mage: unknown awakening form '%s'" % fid)


## The form taken when nobody chose (a `--stage` jump, a tool): `--form=<id>`, else the first row.
func _default_form() -> StringName:
	var want := StringName(String(G.args.get("form", "")))
	for f in FORMS:
		if f.id == want:
			return want
	return FORMS[0].id


static func _choice_line() -> String:
	var parts := PackedStringArray()
	for f in FORMS:
		parts.append(String(f.title))
	if parts.size() <= 1:
		return "%s의 힘으로 깨어난다." % (parts[0] if parts.size() == 1 else "원소")
	return "%s 가운데 하나로 깨어난다." % ", ".join(parts)


func awaken(p: Player) -> void:
	if awakened:
		return
	if _form == null:
		set_awaken_form(_default_form())
	awakened = true
	if _form == null:
		return
	_form.lit = 1.0
	_form.awaken_stats(p)
	p.refresh_stats()
	p.heal(p.max_hp * _form.heal, false)
	if _form.skill_label != "":
		skill_label = _form.skill_label
		skill_icon = _form.skill_icon
		skill_cd = _form.skill_cd
	if _form.basic_tempo != 1.0:
		for a in _acts:
			a["dur"] = float(a.dur) * _form.basic_tempo
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	if _form == null:
		set_awaken_form(_default_form())
	if _form == null:
		return 0.0
	return _form.cinematic(p)


## The awakened costume is on (from the cinematic's turn; a picture of the awakened hero sets _look).
func _dressed() -> bool:
	return _form != null and (awakened or _look > 0.5 or _form.lit > 0.5)


# ---- the bolts ------------------------------------------------------------------------------------------------

func _node() -> Bolts:
	if _bolts == null or not is_instance_valid(_bolts) or _bolts.is_queued_for_deletion():
		_bolts = Bolts.new()
		_bolts.on_hit = _bolt_hit
		_bolts.on_end = _bolt_end
		_bolts.draw_fn = _draw_bolt
		_bolts.marks_fn = _draw_marks
		_bolts.on_hop = _fx_hop
		_bolts.hop_r = _tr_hop
		G.world.add_extra(_bolts)
	return _bolts


## Figure-space top of the shaft (where the head of the staff sits).
static func _shaft_top(j: Rig.Joints) -> Vector2:
	return j.hand(true) + j.weapon_dir(true) * (Form.STAFF_UP * j.s)


func _release(p: Player, step: int) -> void:
	var kind := K_BIG if step == 2 else K_SMALL
	var sid := p.begin_swing(B_TAG[step])
	var top := p.to_world(_shaft_top(p.j) + p.j.weapon_dir(true) * (ORB_R + 2.5))
	var from := Vector2(top.x, p.position.y)
	var tgt: Enemy = p.aim_target if is_instance_valid(p.aim_target) and not p.aim_target.dead else null
	var dir := p.aim
	if tgt != null and tgt.position.distance_to(from) > 4.0:
		dir = (tgt.position - from).normalized()
	var sp := BOLT_SPEED
	var turn := BOLT_TURN
	if awakened and _form != null:
		sp *= _form.bolt_speed
		turn *= _form.bolt_turn
	_node().shoot(from, p.position.y - top.y, dir, kind, sid, tgt, sp, p.engage_reach() * 1.25 + 60.0, BOLT_R[kind], turn)
	if _tr_split and kind == K_BIG:
		_split(p, from, p.position.y - top.y, dir, sid, tgt, sp, turn)
	_charge = 0.0
	if kind == K_BIG:
		Sfx.play(&"swing_heavy", 0.7, 1.25)
		G.fx.shake(0.1)
	else:
		Sfx.play(&"thrust", 0.45, 1.5 if step == 0 else 1.7)
	if awakened and _form != null and _form.fx_cast(p, kind, top, dir):
		return
	_fx_cast(top, dir, kind)


## The player drops the string 0.4 s after the PREVIOUS throw ended, measured while this one is still
## swinging; at attack speed 1 the first throw reaches its cancel point 0.407 s in, so without this the
## string started over every time and the second and third throws never came.
func _combo_hold(p: Player, _f: float, _dt: float) -> void:
	p.combo_reset_at = maxf(p.combo_reset_at, G.t + 0.4)


func _b3_update(_p: Player, f: float, _dt: float) -> void:
	_charge = smoothstep(0.12, B_REL[2], f) if f < B_REL[2] else 0.0


func _b3_end(_p: Player, _interrupted: bool) -> void:
	_charge = 0.0


## A bolt touched `e`. One throw is ONE connect: the big bolt can still be flying through bodies when the
## next throw has landed, and the world only remembers the last throw that connected.
func _bolt_hit(kind: int, e: Enemy, at: Vector2, dir: Vector2, sid: int) -> bool:
	var p := _pl
	if p == null or not is_instance_valid(p):
		return true
	if kind == K_ECHO:
		return _bolt_strike(p, kind, e, at, dir, sid)
	if not _landed.has(sid):
		_landed[_landed_i] = sid
		_landed_i = (_landed_i + 1) % _landed.size()
		return _bolt_strike(p, kind, e, at, dir, sid)
	var last := p.connected_swing
	p.connected_swing = sid
	var spent := _bolt_strike(p, kind, e, at, dir, sid)
	p.connected_swing = last
	return spent


## ... and what it does to it. True = the bolt is spent.
func _bolt_strike(p: Player, kind: int, e: Enemy, at: Vector2, dir: Vector2, sid: int) -> bool:
	var echo := kind == K_ECHO
	# the throw this bolt came from, for the two tables that are kept per THROW (`kind` is not its index)
	var step := 2 if kind == K_BIG else 0
	var mult := (echo_mult if echo else B_MULT[step]) * _bolts.hit_k
	var src: StringName = &"proc" if echo else &"basic"
	if awakened and _form != null and not _legacy_mode:
		var res := _form.bolt_hit(p, kind, e, at, dir, sid, mult, src)
		if res >= 0:
			return res == 1
	var h := Hit.make(src, mult, &"medium" if kind == K_BIG else &"shot").with_tag(&"mage_echo" if echo else B_TAG[step]).with_accent(Pal.MAGE)
	h.swing_id = sid
	h.melee = false
	h.dir = dir
	h.origin = at - dir * 30.0
	if kind == K_BIG:
		h.knock = 22.0
	else:
		# a small bolt stops nobody: no flinch, no push (what walks at him keeps walking)
		h.knock = 0.0
		h.no_flinch = true
	G.world.hit_one(e, h)
	if kind == K_BIG:
		# the big one goes through every body on its way
		_fx_pierce(e.chest(), dir)
		return false
	return true


func _bolt_end(kind: int, at: Vector2, dir: Vector2) -> void:
	if awakened and _form != null and not _legacy_mode:
		_form.bolt_end(kind, at, dir)
		return
	G.fx.play(A_CAST, at + Vector2(0.0, -Bolts.CHEST), dir, 24.0, 0.12, {"col": Pal.MAGE, "from": 1})


# ---- trait: 메아리 ---------------------------------------------------------------------------------------------

## A throw (or, as a legacy, a swing) has landed: every `echo_every`-th one is followed by one more bolt.
func _on_connect(_h: Hit, e: Enemy) -> void:
	_echo_n += 1
	if _echo_n < echo_every:
		return
	_echo_n = 0
	var eid := e.get_instance_id()
	G.world.defer(ECHO_DELAY, func() -> void: _echo(eid))
	if _tr_echo3:
		G.world.defer(ECHO_DELAY + TR_ECHO_GAP, func() -> void: _echo(eid, 1))
		G.world.defer(ECHO_DELAY + TR_ECHO_GAP * 2.0, func() -> void: _echo(eid, 2))


## `nth` = 0 the 메아리 itself; 1 and 2 (메아리 세 발) go to the bodies next to its target.
func _echo(eid: int, nth: int = 0) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var tgt: Enemy = instance_from_id(eid) as Enemy if is_instance_id_valid(eid) else null
	if tgt == null or tgt.dead or not tgt.targetable:
		tgt = G.world.nearest_enemy(p.position, RANGE * 1.2)
	if tgt == null:
		return
	if nth > 0:
		tgt = _beside(tgt, nth)
	elif _tr_shield or _tr_cd:
		_echo_gives(p)
	var who := &"trait:mage:echo_three" if nth > 0 else &""
	var share := TR_THREE if nth > 0 else 1.0
	if awakened and _form != null and not _legacy_mode:
		Tally.scope = who
		var done := _form.echo(p, tgt, echo_mult * share)
		Tally.scope = &""
		if done:
			return
	var top := p.chest() if _legacy_mode else p.to_world(_shaft_top(p.j) + p.j.weapon_dir(true) * (ORB_R + 2.5))
	var from := Vector2(top.x, p.position.y)
	var to := tgt.position - from
	# it leaves sideways and swings round onto its target: an echo, not a second throw
	_echo_side = -_echo_side
	var side := _echo_side
	var dir := (to.normalized() if to.length() > 4.0 else p.aim).rotated(0.9 * side)
	_node().shoot(from, p.position.y - top.y, dir, K_ECHO, 0, tgt, ECHO_SPEED, RANGE * 1.6, BOLT_R[K_ECHO], ECHO_TURN, share, who)
	Sfx.play(&"thrust", 0.3, 2.0)
	if awakened and _form != null and not _legacy_mode and _form.fx_cast(p, K_ECHO, top, dir):
		return
	_fx_cast(top, dir, K_ECHO)


## The body nearest to `e` (`nth` 1) or the one after it (2); nobody left → `e` itself.
func _beside(e: Enemy, nth: int) -> Enemy:
	var a := G.world.nearest_enemy(e.position, RANGE, e)
	if a == null or nth <= 1:
		return a if a != null else e
	var best: Enemy = null
	var bd := RANGE
	for o in G.world.enemies:
		if o.dead or not o.targetable or o == e or o == a:
			continue
		var d := o.position.distance_to(e.position) - o.radius
		if d < bd:
			bd = d
			best = o
	return best if best != null else e


## 전용 증강 메아리 보호막 / 메아리 충전: what a 메아리 brings him as it leaves.
func _echo_gives(p: Player) -> void:
	if _tr_shield:
		p.add_shield(minf(p.shield + p.max_hp * TR_SHIELD, maxf(p.shield, p.max_hp * TR_SHIELD_MAX)))
		_fx_shield(p)
	if _tr_cd and not p.cd_skill.ready():
		p.cd_skill.refund(TR_CD)
		_fx_cd(p)


## 전용 증강 세 갈래 마법: two small bolts leave with the big one, one to each side, and bend toward two OTHER
## bodies (nobody else there → toward the same one). They are part of the throw: it is still one connect.
func _split(p: Player, from: Vector2, lift: float, dir: Vector2, sid: int, tgt: Enemy, sp: float, turn: float) -> void:
	var a: Enemy = null
	var b: Enemy = null
	var da := RANGE * 1.2
	var db := da
	for e in G.world.enemies:
		if e.dead or not e.targetable or e == tgt:
			continue
		var d := e.position.distance_to(from) - e.radius
		if d < da:
			b = a
			db = da
			a = e
			da = d
		elif d < db:
			b = e
			db = d
	if a == null:
		a = tgt
	if b == null:
		b = tgt
	# the one further to the left takes the left bolt
	if a != null and b != null and dir.angle_to(a.position - from) > dir.angle_to(b.position - from):
		var c := a
		a = b
		b = c
	var reach := p.engage_reach() * 1.25 + 60.0
	_node().shoot(from, lift, dir.rotated(-TR_SPLIT_A), K_SMALL, sid, a, sp, reach, BOLT_R[K_SMALL], maxf(turn * 2.0, 9.0), TR_SPLIT, &"trait:mage:split")
	_node().shoot(from, lift, dir.rotated(TR_SPLIT_A), K_SMALL, sid, b, sp, reach, BOLT_R[K_SMALL], maxf(turn * 2.0, 9.0), TR_SPLIT, &"trait:mage:split")


## The Deck applies an entry from a throw-away instance: p.vars keeps it (and its hooks) alive for the run.
func _legacy(p: Player, which: StringName) -> void:
	_pl = p
	_legacy_mode = true
	var keep: Array = p.vars.get(&"mage_legacy", [])
	keep.append(self)
	p.vars[&"mage_legacy"] = keep
	match which:
		&"echo":
			echo_every = 5
			echo_mult = 0.6
			_echo_n = 0
			p.on(&"basic_connect", _on_connect, &"legacy")
			p.keep_vars(&"mage_leg_echo", self, [&"_echo_n", &"_echo_side"])
		&"fan":
			echo_mult = LEG_FAN_MULT
			_leg_n = 0
			p.on(&"basic_swing", _leg_swing, &"legacy")
			p.keep_vars(&"mage_leg_fan", self, [&"_leg_n"])
		&"blast":
			_leg_build(p)
			p.on(&"draw_front", _leg_draw_orb, &"legacy")
			p.set_sub_skill("마력 폭발", LEG_SK_CD, func(_who: Player) -> Dictionary: return _act_sub, &"sub_mage_blast")


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_FAN_EVERY:
		return
	_leg_n = 0
	G.world.defer(0.1, _leg_fan)


## Three small bolts out of his chest: the middle one to the nearest body, the outer ones to the two beside it.
func _leg_fan() -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var tgt := G.world.nearest_enemy(p.position, RANGE * 1.2)
	if tgt == null:
		return
	var top := p.chest()
	var to := tgt.position - p.position
	var dir := to.normalized() if to.length() > 4.0 else p.aim
	for i in 3:
		var e := tgt if i == 0 else _beside(tgt, i)
		var side := 0.0 if i == 0 else (LEG_FAN_SPREAD if i == 1 else -LEG_FAN_SPREAD)
		_node().shoot(p.position, p.position.y - top.y, dir.rotated(side), K_ECHO, 0, e, ECHO_SPEED, RANGE * 1.6, BOLT_R[K_ECHO], ECHO_TURN)
	Sfx.play(&"thrust", 0.4, 1.8)
	_fx_cast(top + dir * 16.0, dir, K_SMALL)


## The blast on another job's feet: no staff, so the orb grows over his raised off hand and is thrown down.
func _leg_build(p: Player) -> void:
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	var rel := SK_T_LAND / SK_DUR
	_act_sub = {
		"id": &"mage_sub", "kind": &"sub", "dur": SK_DUR, "aspd": false, "move": 0.5, "aim": "keep", "aim_pose": 0.0, "cancel": SK_T_FREE / SK_DUR,
		"clip": Rig.clip(base, [
			{"t": 0.0, "p": {}},
			{"t": 0.12, "p": {"torso": 8, "spine": 6, "head": 4, "armB": 30, "elbowB": 60, "rootY": 5}, "e": "out_quad"},
			{"t": 0.32, "p": {"torso": -12, "spine": -6, "head": -12, "armB": 176, "elbowB": 8, "rootY": -2, "squash": -0.05}, "e": "out_back"},
			{"t": rel - 0.1, "hold": true, "p": {"torso": -16, "armB": 188, "elbowB": 14, "rootX": -4}, "e": "in_out_sine"},
			{"t": rel, "p": {"torso": 24, "spine": 12, "head": 6, "armB": 66, "elbowB": 6, "rootX": 9, "rootY": 5, "squash": 0.06}, "e": "in_quad", "smear": 1},
			{"t": rel + 0.12, "hold": true, "p": {"armB": 52, "torso": 26}, "e": "out_quad"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		]),
		"on_start": _sk_start, "on_update": _sk_update, "on_end": _sk_end,
		"events": [{"t": rel, "fn": _leg_land}],
	}


func _leg_land(p: Player) -> void:
	_sk_done = true
	_sk_fall(p, _sk_to, 1.0, p.cast_id)


func _leg_draw_orb(ci: CanvasItem, j: Rig.Joints) -> void:
	if _charge <= 0.0 or not _pl.acting() or _pl.act.get("id", &"") != &"mage_sub":
		return
	Brush.put(ci, A_ORB, int(G.t * 16.0) % 3, 0, j.hand(false) + Vector2(0.0, -14.0 * j.s), Vector2.UP, lerpf(5.0, 19.0, _charge) * j.s, Pal.MAGE)


# ---- skill: 마력 폭발 -------------------------------------------------------------------------------------------

func _sk_start(p: Player) -> void:
	_sk_to = Form.thickest(p, SK_RANGE, SK_CLUSTER, SK_AHEAD)
	var v := _sk_to - p.position
	p.aim = v.normalized() if v.length() > 8.0 else Vector2(p.facing, 0.0)
	p.face_dir(p.aim)
	p.aim_target = null
	if _tr_walk <= 0.0:
		p.vel = Vector2.ZERO
	_sk_done = false
	Sfx.play(&"awaken_charge", 0.6, 1.5)
	_fx_sk_begin(p, _sk_to, SK_R * p.area())


func _sk_update(_p: Player, f: float, _dt: float) -> void:
	var rel := SK_T_LAND / SK_DUR
	_charge = smoothstep(0.1, rel, f) if f < rel else 0.0


func _sk_land(p: Player) -> void:
	_sk_done = true
	var cast := p.cast_id
	_sk_fall(p, _sk_to, 1.0, cast)
	if _tr_again > 0.0:
		p.aloft(&"skill", Form.AGAIN_WAIT + SK_T_LAND, _tr_again / (1.0 + _tr_again))
		G.world.defer(Form.AGAIN_WAIT, func() -> void: _sk_second(p, cast))


## 전용 증강 마법 한 번 더: a second, weaker blast where they are thickest once the first has thrown them.
func _sk_second(p: Player, cast: int) -> void:
	if p.dead:
		return
	var to := Form.thickest(p, SK_RANGE, SK_CLUSTER, SK_AHEAD)
	_fx_sk_begin(p, to, SK_R * p.area())
	G.world.defer(SK_T_LAND, func() -> void:
		if not p.dead:
			_sk_fall(p, to, _tr_again, cast, &"trait:mage:again"))


## The blast comes down on `c` with the share `k` of its damage.
func _sk_fall(p: Player, c: Vector2, k: float, cast: int, who: StringName = &"") -> void:
	var r := SK_R * p.area()
	var h := Hit.make(&"sub" if _legacy_mode else &"skill", (LEG_SK_MULT if _legacy_mode else SK_MULT) * k, &"skill").with_tag(&"mage_blast").with_knock(SK_KNOCK, SK_LAUNCH).with_accent(Pal.MAGE).as_explosion().with_by(who)
	h.cast_id = cast
	h.origin = c
	var n := G.world.strike_circle(c, r, h)
	Sfx.play(&"explosion_l", 0.9, 1.15)
	G.haptic(2)
	_fx_sk_land(p, c, r, n, k >= 1.0)


func _sk_end(_p: Player, _interrupted: bool) -> void:
	_charge = 0.0


# ---- 전용 증강 (job-only augments) ---------------------------------------------------------------------------------

## What a small bolt carries in a form (the row in FORMS) that throws weaker ones.
static func _share(form_row: int) -> float:
	return float((load(String(FORMS[form_row].script)) as GDScript).get_script_constant_map()["BOLT_MULT"])


func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"echo_three", "name": "메아리 세 발", "group": "공", "build": "특성", "rarity": Rarity.EPIC,
			"desc": "메아리가 세 발씩 나간다. 더해진 발은 %s" % pct(TR_THREE),
			"detail": "0.1초쯤 사이를 두고 나간다. 둘째와 셋째는 첫 메아리의 %s 피해를 주고, 곁의 다른 적에게 간다. 없으면 같은 적을 맞힌다. 특성 피해로 친다." % pct(TR_THREE),
		},
		{
			"id": &"split", "name": "세 갈래 마법", "group": "공", "build": "평타", "rarity": Rarity.EPIC,
			"desc": "세 번째 마력탄이 세 갈래로 나간다",
			"detail": "작은 마력탄은 한 발에 공격력 %s 피해다(얼음은 %s, 번개는 %s). 가장 가까운 다른 적을 하나씩 노리고, 없으면 같은 적에게 간다. 평타로 친다." % [pct(B_MULT[0] * TR_SPLIT), pct(B_MULT[0] * TR_SPLIT * _share(1)), pct(B_MULT[0] * TR_SPLIT * _share(2))],
		},
		{
			"id": &"hop", "name": "이어서 맞히기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "적을 쓰러뜨린 마력탄이 다음 적에게 간다",
			"detail": "화면 폭의 2/5쯤 안의 가장 가까운 적에게 같은 피해로 간다. 또 쓰러뜨리면 몇 번이든 이어진다. 메아리와 세 갈래 마법도 된다.",
		},
		{
			"id": &"again", "name": "마법 한 번 더", "group": "공", "build": "스킬", "rarity": Rarity.EPIC,
			"desc": "스킬이 %s의 힘으로 한 번 더 나간다" % pct(TR_AGAIN),
			"detail": "떨어지고 약 0.7초 뒤, 그때 적이 가장 많은 곳에 같은 넓이로 또 떨어진다. 번개 폭풍은 %s 더 오래, 약 4.2초 이어진다." % pct(TR_AGAIN),
		},
		{
			"id": &"echo_shield", "name": "메아리 보호막", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "메아리마다 최대 체력 %s의 보호막" % pct(TR_SHIELD),
			"detail": "메아리가 나가는 순간 남은 보호막에 %s를 더한다. 다 깎일 때까지 없어지지 않고, 다음 스테이지에도 남는다." % pct(TR_SHIELD),
		},
		{
			"id": &"push", "name": "가까운 적 밀치기", "group": "방", "build": "생존", "rarity": Rarity.EPIC,
			"desc": "다가온 적을 %s마다 멀리 밀쳐 낸다" % sec(TR_PUSH_EVERY),
			"detail": "적이 화면 폭의 1/9쯤까지 오면 저절로 나간다. 화면 폭의 1/5쯤 안의 적이 공격력 %s 피해를 받는다. 특성 피해로 치고, 각성하면 원소도 묻는다." % pct(TR_PUSH_MULT),
		},
		{
			"id": &"walk_cast", "name": "걸으면서 스킬", "group": "유", "build": "기동", "rarity": Rarity.RARE,
			"desc": "스킬을 쓰는 동안에도 걸을 수 있다",
			"detail": "원래는 스킬을 쓰면 멈춰 선다. 이제 이동 속도의 %s로 계속 움직인다. 각성한 뒤의 스킬도 된다." % pct(TR_WALK),
		},
		{
			"id": &"echo_cd", "name": "메아리 충전", "group": "유", "build": "스킬", "rarity": Rarity.EPIC,
			"desc": "메아리마다 스킬 쿨타임 -%s" % sec(TR_CD),
			"detail": "메아리가 나가는 순간 줄어든다. 마력 폭발과 얼음 기둥은 9초, 불덩이와 번개 폭풍은 8초가 기본이다.",
		},
	]


func on_trait(p: Player, trait_id: StringName) -> void:
	match trait_id:
		&"echo_three":
			_tr_echo3 = true
		&"split":
			_tr_split = true
		&"hop":
			_tr_hop = TR_HOP_R
			_node().hop_r = _tr_hop
		&"again":
			_tr_again = TR_AGAIN
		&"echo_shield":
			_tr_shield = true
		&"push":
			_tr_push = true
			p.keep(&"mage_push", func() -> float: return maxf(_push_at - G.t, 0.0), func(left: float) -> void:
				_push_at = G.t + clampf(left, 0.0, TR_PUSH_EVERY))
		&"walk_cast":
			_tr_walk = TR_WALK
			_act_skill["move"] = TR_WALK
			_act_skill["legs"] = true
		&"echo_cd":
			_tr_cd = true
	_tell_form()


## The element asks for two of the cards itself (whichever came first, the card or the element).
func _tell_form() -> void:
	if _form != null:
		_form.again = _tr_again
		_form.walk = _tr_walk


## 가까운 적 밀치기: is anybody near enough to set it off?
func _push_check(p: Player) -> void:
	for e in G.world.enemies:
		if e.dead or not e.targetable:
			continue
		var lim := TR_PUSH_NEAR + e.radius
		if e.position.distance_squared_to(p.position) <= lim * lim:
			_push_at = G.t + TR_PUSH_EVERY
			G.world.defer(0.0, func() -> void: _push(p))
			return


func _push(p: Player) -> void:
	if p.dead:
		return
	var r := TR_PUSH_R * p.area()
	var list := G.world.enemies_in_circle(p.position, r)
	var h := Hit.make(&"proc", TR_PUSH_MULT, &"medium").with_tag(&"mage_push").with_knock(TR_PUSH_KNOCK, 24.0).with_accent(accent)
	h.melee = false
	h.origin = p.position
	G.world.strike_list(list, h)
	if awakened and _form != null:
		_form.shove(p, list)
	Sfx.play(&"thrust", 0.8, 0.8)
	G.haptic(1)
	if awakened and _form != null and _form.fx_shove(p, r):
		return
	_fx_shove(p, r)


# ================================================ LOOK ===========================================================

## The hat's tip is a small weight at the end of a soft cone: tied to where it rests by a spring, it
## trails the head when he runs, drops behind a rising body and swings through when he stops.
func _tick_hat(p: Player, dt: float) -> void:
	if dt <= 0.0:
		return
	var face := float(p.facing)
	var hd := p.j.p[Rig.J_HEAD]
	var rest := p.position + Vector2((hd.x - 17.0) * face, hd.y - 30.0 - p.z)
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
	if win_frac(ci) > 0.0 or _behind(j):
		# from his front to his back the staff passes behind him: nothing crosses his face
		_draw_staff(ci, j)
		Ink.disc(ci, j.p[Rig.J_HEAD], j.head_r - 1.0, Pal.LIGHT)


## The staff's head is on the far side of his hand: it goes behind him.
func _behind(j: Rig.Joints) -> bool:
	return sin(j.w_f) < 0.03 and open_shown < 0.0 and (_pl == null or not _pl.opening())


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var wf := win_frac(ci)
	if wf <= 0.0:
		if _behind(j):
			_hold_staff(ci, j)
		else:
			_draw_staff(ci, j)
	_draw_hat(ci, j)
	if wf > W_ANSWER:
		_draw_answer(ci, j, wf)


## On another main job: a short wand tucked in at the hip, its tip in the mage's colour.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var hip := j.p[Rig.J_HIP]
	var s := j.s
	var a := hip + Vector2(-8.0, -1.0) * s
	var b := hip + Vector2(9.0, -10.0) * s
	Ink.stroke(ci, a, b, 2.8 * s + 2.4, Pal.LIGHT)
	Ink.stroke(ci, a, b, 2.8 * s, Pal.DARK)
	Ink.disc(ci, b, 3.4 * s, Pal.DARK)
	Ink.disc(ci, b, 2.1 * s, Pal.MAGE)


## The hat (drawn on the head's own axes): a floppy brim wider than the head, a band in the accent, and
## a soft cone that leans back and ends in a tip bent over — the tip is where the spring pulls.
func _draw_hat(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var hd := j.p[Rig.J_HEAD]
	var up := (hd - j.p[Rig.J_NECK]).normalized()
	var fw := Vector2(-up.y, up.x)
	var base := hd + up * (j.head_r * 0.62)
	var lag := _tip_off
	var c0 := base + up * (8.5 * s)
	var c1 := base + (up * 28.0 - fw * 0.5) * s + lag * 0.3
	var c2 := base + (up * 23.0 - fw * 18.0) * s + lag
	var prev := c0
	var w_prev := 17.5 * s
	for i in range(1, HAT_N + 1):
		var u := float(i) / float(HAT_N)
		var q := c0.lerp(c1, u).lerp(c1.lerp(c2, u), u)
		var k := 1.0 - u
		var w := (17.5 * k * sqrt(k) * 0.82 + 17.5 * k * 0.18 + 2.6) * s
		Ink.taper(ci, prev, q, w_prev, w, Pal.DARK)
		prev = q
		w_prev = w
	# the band, just above the brim
	var band := _form.accent if _dressed() else Pal.MAGE
	Ink.bow(ci, base + (up * 5.2 - fw * 8.4) * s, base + up * (4.2 * s), base + (up * 5.2 + fw * 8.4) * s, 3.2 * s, band)
	# the brim: one soft stroke. Its ends hang; they dip when the body rises and lift when it drops
	var flap := clampf(-lag.y * 0.2, -3.0, 3.0)
	var lift := clampf(-lag.x * 0.12, -1.0, 3.0)
	var e0 := base + (-fw * 19.5 + up * (-1.6 + flap)) * s
	var e1 := base + (fw * 21.5 + up * (-2.6 + flap + lift)) * s
	Ink.bow(ci, e0, base + up * (4.0 * s), e1, 5.4 * s, Pal.DARK)
	if _dressed():
		_form.draw_hat_cue(ci, c2, (c2 - c1).normalized(), s)


## The staff: an ink shaft cut free of the body by a paper edge, two prongs and the orb they hold.
func _draw_staff(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var h := j.hand(true)
	var d := j.weapon_dir(true)
	var n := Vector2(d.y, -d.x)
	var wf := win_frac(ci)
	var of := open_frac(ci)
	var rest := _lean * (1.0 - clampf((G.t - _lean_at) * 10.0, 0.0, 1.0))
	if wf > 0.0 or of >= 0.0 or rest > 0.0:
		# knocking on the ground (or leaned on), the shaft slides through his hand until its foot stands on the floor
		var k := smoothstep(OP_LIFT + 0.03, OP_KNOCK, of) * (1.0 - smoothstep(OP_FREE + 0.08, 0.9, of)) if of >= 0.0 \
			else (smoothstep(0.12, W_TAP, wf) * (1.0 - smoothstep(0.84, 1.0, wf)) if wf > 0.0 else rest)
		var foot := (h - d * (STAFF_DOWN * s)).y + 1.0
		h -= d * (maxf(-foot, 0.0) / maxf(-d.y, 0.5) * k)
	var butt := h - d * (STAFF_DOWN * s)
	var top := h + d * (Form.STAFF_UP * s)
	Ink.stroke(ci, butt, top, 3.2 * s + 3.0, Pal.LIGHT)
	Ink.stroke(ci, butt, top, 3.2 * s, Pal.DARK)
	_close_fist(ci, j)
	if _dressed() and _form.draw_staff_head(ci, top, d, s, _charge):
		return
	var r := (ORB_R + 4.0 * _charge) * s
	var c := top + d * (r + 2.5 * s)
	Ink.taper(ci, top - d * (2.0 * s), c + n * (r * 0.95) - d * (r * 0.2), 3.4 * s, 1.6 * s, Pal.DARK)
	Ink.taper(ci, top - d * (2.0 * s), c - n * (r * 0.95) - d * (r * 0.2), 3.4 * s, 1.6 * s, Pal.DARK)
	Ink.disc(ci, c, r + 1.9 * s, Pal.DARK)
	Ink.disc(ci, c, r, Pal.MAGE_B if _charge > 0.5 else Pal.MAGE)
	Ink.disc(ci, c + (n * 0.35 + d * 0.35) * r, r * 0.3, Pal.LIGHT)


## The staff before him: its paper edge would cut his hand off at the wrist. The end of the arm and the fist are inked over
## it again, so that he HOLDS it.
func _close_fist(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var h := j.hand(true)
	var way := (j.p[Rig.J_EL_F] - h).normalized()
	SkinLook.fist(ci, j, true, 4.4 * s, way * (8.0 * s), Rig.LW * s, true)


## The staff behind him: the paper edge of his own arms would cut it into a row of dashes. From fist to fist, and a
## little further, it is one shaft; it is only gone where his body or a leg is really before it.
func _hold_staff(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var h := j.hand(true)
	var d := j.weapon_dir(true)
	var a := -8.0 * s
	var b := 8.0 * s
	var o := j.hand(false) - h
	var along := o.dot(d)
	if absf(o.x * d.y - o.y * d.x) < 5.0 * s:
		a = minf(a, along - 8.0 * s)
		b = maxf(b, along + 8.0 * s)
	Ink.stroke(ci, h + d * maxf(a, -STAFF_DOWN * s), h + d * minf(b, Form.STAFF_UP * s), 3.2 * s, Pal.DARK)


func _draw_bolt(ci: CanvasItem, kind: int, at: Vector2, dir: Vector2, age: float, bid: int) -> void:
	if awakened and _form != null and not _legacy_mode and _form.draw_bolt(ci, kind, at, dir, age, bid):
		return
	# a knot of light that spins itself on: three drawings, and what it leaves behind is dry brush
	var r := 21.0 if kind == K_BIG else (11.0 if kind == K_ECHO else 14.0)
	Brush.put(ci, A_ORB, (int(age * 16.0) + bid) % 3, 0, at, dir, r * minf(1.0, age * 12.0 + 0.4), Pal.MAGE, Brush.PLAIN, 1.0, bid % 2 == 0)


func _draw_marks(ci: CanvasItem) -> void:
	if awakened and _form != null and not _legacy_mode:
		_form.draw_marks(ci)


# ---- effects: one function per moment -------------------------------------------------------------------------

## A bolt leaves the staff's head at `at`: what it was wound up from comes off it.
func _fx_cast(at: Vector2, dir: Vector2, kind: int) -> void:
	var r := 56.0 if kind == K_BIG else (28.0 if kind == K_ECHO else 36.0)
	G.fx.play(A_CAST, at, dir, r, 0.15 if kind == K_BIG else 0.11, {"col": Pal.MAGE})
	if kind == K_BIG:
		G.fx.sparks(at, dir, 3, Pal.MAGE, 420.0, 0.5, 0.14, 3.0)


## 이어서 맞히기: the bolt turns at `at` and flies on along `dir`.
func _fx_hop(at: Vector2, dir: Vector2) -> void:
	G.fx.play(A_CAST, at, dir, 30.0, 0.11, {"col": accent if _form == null or awaken_form != &"fire" else Pal.DARK})


## 메아리 보호막: it comes up round his feet and closes over him.
func _fx_shield(p: Player) -> void:
	G.fx.play(A_RISE, p.position + Vector2(0.0, 3.0), Vector2(p.facing, 0.0), 46.0, 0.26, {"col": Pal.SHIELD, "under": true, "follow": p, "flip": p.facing < 0})


## 메아리 충전: a curl of it goes back up into the staff's head.
func _fx_cd(p: Player) -> void:
	G.fx.play(A_CAST, p.to_world(_shaft_top(p.j)), Vector2.UP, 26.0, 0.15, {"col": accent, "follow": p, "from": 1})


## 가까운 적 밀치기: it breaks out of the floor round him, away on every side.
func _fx_shove(p: Player, r: float) -> void:
	G.fx.play(A_RISE, p.position + Vector2(0.0, 6.0), Vector2(p.facing, 0.0), r * 0.92, 0.26, {"col": Pal.MAGE, "under": true, "flip": p.facing < 0})
	G.fx.shake(0.12)


## The big bolt went through a body at `at`.
func _fx_pierce(at: Vector2, dir: Vector2) -> void:
	G.fx.play(A_CAST, at + dir * 10.0, dir, 40.0, 0.12, {"col": Pal.MAGE, "from": 1})


## Skill 0.00: the blast is called down on `c` (radius `r`). The circle is WRITTEN while it waits, stroke after
## stroke, and it closes when it is due: never a filled disc (it must not hide an enemy's red warning).
func _fx_sk_begin(p: Player, c: Vector2, r: float) -> void:
	var fx := G.fx
	fx.play(A_RING, c, Vector2.RIGHT, r, SK_T_LAND, {"col": Pal.MAGE, "ground": true})
	fx.play(A_RISE, p.position + Vector2(0.0, 4.0), Vector2(p.facing, 0.0), 58.0, 0.34, {"col": Pal.MAGE, "under": true, "flip": p.facing < 0})
	fx.zoom_punch(0.02)


## Skill 0.45: the blast lands on `c`, hitting `hits` enemies.
func _fx_sk_land(_p: Player, c: Vector2, r: float, hits: int, full: bool = true) -> void:
	var fx := G.fx
	fx.play(A_BLAST, c, Vector2.LEFT if c.x < _p.position.x else Vector2.RIGHT, r * (1.12 if full else 0.9), 0.3, {"col": Pal.MAGE, "under": true, "flip": c.x < _p.position.x})
	fx.sparks(c + Vector2(0.0, -18.0), Vector2.ZERO, 8, Pal.MAGE, 540.0, 3.2, 0.3, 3.5)
	fx.shake(0.6 if full else 0.35)
	if not full:                       # the second one of 마법 한 번 더: no black frame, no flash
		return
	fx.zoom_punch(0.05)
	Feel.auto_frame(2, c)
	if hits > 0:
		fx.flash(Pal.LIGHT, 0.12, 0.08)
