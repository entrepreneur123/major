class_name Cfg
## Global constants and the augment schedule. Pure data: no state lives here.

## PORTRAIT game. Logical canvas: 720 wide, 1280 tall (taller phones see more height).
const VIEW_W := 720.0
const VIEW_H := 1280.0

## ONE SCREEN. The arena is a fixed portrait rectangle on the ground plane, centred on the origin,
## and the whole of it is always visible: the camera never scrolls (World fits the zoom to the screen).
## Every stage uses this same court; the enemy formation stands in the top half, the hero starts
## in the bottom half.
const ARENA := Rect2(-300.0, -500.0, 600.0, 1000.0)
const ARENA_MARGIN := 10.0       # logical px kept free left / right of the arena on screen
const HUD_TOP := 110.0           # logical px at the top kept for the HUD (the arena starts below it)
const CTRL_ZONE := 190.0         # logical px at the bottom kept for the skill buttons (the arena ends above it)
const ARENA_PAD := 26.0          # actors are kept this far inside the border
const PLAYER_START := Vector2(0.0, 270.0)    # hero spawn: bottom half, centred

const CARDS_PER_ROUND := 5
const REROLLS_PER_RUN := 1

const GRAVITY := 1900.0          # px/s^2 for launched bodies (z axis)
const PLAYER_RADIUS := 14.0
const MERCY_TIME := 0.6          # i-frames after the player is hit
const COMBO_TIMEOUT := 2.6
const INPUT_BUFFER := 0.22
const DASH_CD := 2.5
const DASH_CD_FLOOR := 1.25

## CONTROLS (one thumb). Sizes are logical canvas px at control scale 1 (the touch pad multiplies
## them by Ui.ctrl_scale); times are real seconds.
const STICK_DEAD := 6.0          # thumb travel around the origin that does nothing
const STICK_FULL := 36.0         # travel that gives full speed. Short on purpose: on glass nobody can hold
                                 # "70 %", so a real push is full speed; the band below it is for small steps
const STICK_RIM := 56.0          # beyond this the origin follows the thumb: a full reversal is 92 px of thumb
const STICK_MIN := 0.35          # stick magnitude just outside the dead zone (no creeping; above Pad.STEER)
const BTN_R := 60.0              # radius of the dash / skill buttons (the sub skill is BTN_R_SUB)
const BTN_R_SUB := 50.0
const BTN_PITCH := 152.0         # centre-to-centre distance between neighbouring buttons
const BTN_MIN_HIT := 88.0        # smallest touch target (diameter)
const SKILL_BUFFER := 0.30       # a skill tapped this early still fires when it becomes possible
const DASH_BUFFER := 0.25        # the same for the dash (shorter: a late dash is a wrong dash)
const HOLD_BUFFER := 0.80        # ... and for this long while the button is still held down
const DASH_DIR_MEMORY := 0.50    # a dash tapped this soon after the thumb left the stick keeps its direction
                                 # (a real thumb needs 0.2-0.4 s from the stick to a button)
const BASIC_MOVE_MIN := 0.75     # an auto-attack never slows the hero below this while the thumb steers
const STRIKE_GRACE := 0.05       # a skill tapped this close before an auto-attack lands lets the hit land first
const TARGET_STICKY := 24.0      # px another enemy must be closer by before the auto-attack switches to it

enum Round { NONE, JOB, SUBJOB, STAT, PRISM, AWAKEN }

const ROUND_LABEL := {
	Round.JOB: "직업 선택",
	Round.SUBJOB: "부 직업",
	Round.STAT: "능력치 강화",
	Round.PRISM: "프리즘",
	Round.AWAKEN: "최종 각성",
}
const ROUND_SUB := {
	Round.JOB: "맨몸은 여기까지. 무엇이 될지 골라라.",
	Round.SUBJOB: "본업은 그대로. 다른 직업의 유산 하나를 잇는다.",
	Round.STAT: "하나만 올린다.",
	Round.PRISM: "규칙을 바꾸는 한 장.",
	Round.AWAKEN: "한계를 넘는다.",
}
const ROUND_GLYPH := {
	Round.JOB: "직", Round.SUBJOB: "부", Round.STAT: "능", Round.PRISM: "프", Round.AWAKEN: "각",
}


## Augment rounds happen at the START of stages 1, 4, 7, 10, 13, 16, ...
## 1 = main job, 4 = sub job, 7 = stat, 10 = prism, 13 = awakening, 16+ = stat forever.
static func round_for(stage: int) -> int:
	if stage < 1 or (stage - 1) % 3 != 0:
		return Round.NONE
	match stage:
		1: return Round.JOB
		4: return Round.SUBJOB
		7: return Round.STAT
		10: return Round.PRISM
		13: return Round.AWAKEN
	return Round.STAT


static func next_round_stage(stage: int) -> int:
	var s := stage + 1
	while round_for(s) == Round.NONE:
		s += 1
	return s


static func is_boss_stage(stage: int) -> bool:
	return stage % 3 == 0


## Index of a stat round (stage 7 = 0, 16 = 1, 19 = 2, ...), used for rarity odds.
static func stat_round_index(stage: int) -> int:
	if stage <= 7:
		return 0
	return 1 + maxi(0, (stage - 16) / 3)
