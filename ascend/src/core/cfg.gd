class_name Cfg
## Global constants, the augment schedule and THE SCREEN LAYOUT (the one piece of state in here: the
## playfield's rectangles follow the device's screen, see layout()).

## PORTRAIT game. Logical canvas: 720 wide, 1280 tall at the least (the stretch mode is canvas_items /
## expand: a taller phone gets a taller canvas, a wider tablet a wider one — never a smaller one).
const VIEW_W := 720.0
const VIEW_H := 1280.0

## ---- THE FULL-SCREEN PLAYFIELD -------------------------------------------------------------------------
## The fight fills the screen: there is no boxed court and no reserved band. One world px is ZOOM canvas
## px on EVERY device, so a phone screen is exactly 600 world px wide and as tall as its aspect makes
## it (1067 at 9:16, 1333 at 9:20); the camera is fixed and shows VIEW, nothing else.
## Three rectangles describe it (world px, set by layout() at boot and on every resize / inset change —
## READ THEM AT RUN TIME, never copy them into a const and never write 500 / 1000 / 270 by hand):
##
##   VIEW          what the camera shows = the whole screen. Draw backdrops to this (+ VIEW_BLEED).
##   STAGE         the part of VIEW the arena uses. It IS VIEW on every phone and tablet; only a window
##                 past the caps below (a landscape desktop / web window) has ground outside it.
##   ARENA         where FEET may stand — the walls. Its sides and bottom are the screen's edges (the
##                 bottom one lifted by the bottom safe inset: nobody stands on the gesture bar); its top
##                 is HEAD_PAD under the top line, so a body standing at the top wall still has its head
##                 on screen and out of the HUD. Actors are kept ARENA_PAD inside it, as before.
##   FIELD         the KEEP-CLEAR rect: VIEW minus the floating HUD strip (top) and minus the skill
##                 buttons' zone (bottom). Whatever is AUTHORED (formation posts, the hero's mark, drop-ins,
##                 numbers, intros) stays inside it; play itself may run under the buttons.
##                 FIELD.position.y is THE TOP LINE: no body's head is pushed or walks above it.
##   PLAYER_START  the hero's mark.
##
## AUTHORED COORDINATES. Formations (and anything else that was designed on the 600 × 1000 court: x −300 …
## 300, y −500 top line … +500, midline y = 0, hero's mark (0, 270)) go through place(): the picture of
## the founder's sketch — formation in the upper half, hero in the lower half — is kept RIGID wherever
## the screen has room for it, so the distances the stages were tuned with are the same on every phone:
##   · y <= 270 (top line → formation → midline → the hero's mark) maps 1 : 1. World y = 0 is still
##     the midline and y < 0 the formation's half, on every device.
##   · y > 270 (the 230 px behind the hero, where late waves come up from the bottom) is squeezed to what
##     is left above the buttons: 93 px on a 9:16 phone, all 230 px from 9:18.5 up.
##   · a taller screen has room to spare: half of it goes above the formation, half below the hero.
##   · only when even the hero's side does not fit (big notch + gesture bar on a short screen) is the
##     upper part squeezed too (map_s1 < 1) — Formations.problems() says what that costs.
## TABLETS. The canvas is never shorter than 1280, so the arena is never shorter than 1067: a 3:4 tablet
## shows the same height as a 9:16 phone and is WIDER instead (800 world px; the formation stays centred,
## side arrivals walk in from the screen edge). Past ARENA_W_MAX / ARENA_H_MAX (a landscape window, a
## 9:24 strip) the arena stops growing and sits in the middle of VIEW (= STAGE); the ground outside it
## is drawn as off-stage (World.draw_backdrop) and the HUD stays over the stage.
const ARENA_W := 600.0           # world px across a phone screen
const ZOOM := VIEW_W / ARENA_W   # canvas px per world px (1.2), the same on every device
const ARENA_W_MAX := 900.0       # the arena never gets wider (a 5:6 foldable) ...
const ARENA_H_MAX := 1600.0      # ... or taller (a 9:24 strip) than this
const VIEW_BLEED := 48.0         # world px a backdrop is drawn past VIEW (camera kick, shake, zoom punch)
const HUD_TOP := 88.0            # logical px: height of the floating HUD strip below the top safe inset
const CTRL_ZONE := 156.0         # logical px: height of the floating buttons' zone above the bottom safe inset,
                                 # at control scale 1 (see ctrl_zone())
const CTRL_GAP := 24.0           # ... of which this is the gap between the buttons and the bottom inset
const ARENA_PAD := 26.0          # actors are kept this far inside ARENA
const HEAD_PAD := 58.0           # ARENA's top is this far under the top line: with ARENA_PAD, feet stay 84 px under
                                 # it (the highest authored post is −415 = 85 px), so a head stays out of the HUD row
const COURT_TOP := -500.0        # authored coordinates: the top line ...
const COURT_MARK := Vector2(0.0, 270.0)    # ... the hero's mark ...
const COURT_BOTTOM := 500.0      # ... and the bottom of the designed court
const BELOW_MIN := 80.0          # world px the hero's mark stays above the buttons' zone, at the least

static var VIEW := Rect2(-300.0, -573.0, 600.0, 1067.0)
static var STAGE := Rect2(-300.0, -573.0, 600.0, 1067.0)
static var ARENA := Rect2(-300.0, -442.0, 600.0, 935.0)
static var FIELD := Rect2(-300.0, -500.0, 600.0, 863.0)
static var PLAYER_START := COURT_MARK
static var map_s1: float = 1.0   # place(): scale of authored y <= the mark (1 unless the screen is too short)
static var map_s2: float = 1.0   # ... and of authored y below the mark
static var layout_rev: int = 0   # goes up whenever layout() changed something
static var _layout_key := PackedFloat32Array()


static func _static_init() -> void:
	layout(Vector2(VIEW_W, VIEW_H))


## Height (logical px above the bottom inset) the buttons take at control scale `k`.
static func ctrl_zone(k: float = 1.0) -> float:
	return CTRL_ZONE + (k - 1.0) * BTN_R * 2.0


## Compute VIEW / ARENA / FIELD / PLAYER_START for a logical canvas of `canvas` px with the given safe
## insets (logical px) and control scale. World.relayout() calls it at boot and whenever the window, the
## safe area or the control size changes; returns true when anything moved.
static func layout(canvas: Vector2, inset_top: float = 0.0, inset_bottom: float = 0.0, ctrl_scale: float = 1.0) -> bool:
	var key := PackedFloat32Array([canvas.x, canvas.y, inset_top, inset_bottom, ctrl_scale])
	if key == _layout_key:
		return false
	_layout_key = key
	layout_rev += 1
	var view := Vector2(maxf(canvas.x, 64.0), maxf(canvas.y, 64.0)) / ZOOM
	var box := Vector2(minf(view.x, ARENA_W_MAX), minf(view.y, ARENA_H_MAX))    # the screen, or what the arena uses of it
	var hud := (HUD_TOP + maxf(inset_top, 0.0)) / ZOOM
	var pad := (ctrl_zone(ctrl_scale) + maxf(inset_bottom, 0.0)) / ZOOM
	var avail := maxf(box.y - hud - pad, 200.0)
	var upper := COURT_MARK.y - COURT_TOP             # top line → the hero's mark (770)
	var lower := COURT_BOTTOM - COURT_MARK.y          # the mark → the designed court's bottom (230)
	var slack := maxf(avail - upper - lower, 0.0)
	var below := clampf(avail - upper, minf(BELOW_MIN, avail * 0.1), lower)
	map_s1 = minf(1.0, (avail - below) / upper)
	map_s2 = below / lower
	var line := COURT_TOP * map_s1 - slack * 0.5       # the top line, world y
	var top := line - hud                              # top of the arena's box on screen
	VIEW = Rect2(-view.x * 0.5, top - (view.y - box.y) * 0.5, view.x, view.y)
	STAGE = Rect2(-box.x * 0.5, top, box.x, box.y)
	FIELD = Rect2(-box.x * 0.5, line, box.x, avail)
	# feet stay out of the gesture bar's strip (the scene itself runs to the edge of the glass)
	var floor_y := top + box.y - minf(maxf(inset_bottom, 0.0) / ZOOM, pad * 0.5)
	ARENA = Rect2(-box.x * 0.5, line + HEAD_PAD, box.x, floor_y - line - HEAD_PAD)
	PLAYER_START = Vector2(0.0, COURT_MARK.y * map_s1)
	return true


## Authored court coordinates → world. See AUTHORED COORDINATES above. x is not touched.
static func place(p: Vector2) -> Vector2:
	return Vector2(p.x, place_y(p.y))


static func place_y(y: float) -> float:
	if y <= COURT_MARK.y:
		return y * map_s1
	return COURT_MARK.y * map_s1 + (y - COURT_MARK.y) * map_s2


## World y → authored court y (the inverse of place_y).
static func unplace_y(y: float) -> float:
	var m := COURT_MARK.y * map_s1
	if y <= m:
		return y / maxf(map_s1, 0.001)
	return COURT_MARK.y + (y - m) / maxf(map_s2, 0.001)


## The soft keep-clear zones as world rects: what lies under the HUD strip / under the buttons' zone.
static func hud_zone() -> Rect2:
	return Rect2(VIEW.position.x, VIEW.position.y, VIEW.size.x, FIELD.position.y - VIEW.position.y)


static func pad_zone() -> Rect2:
	return Rect2(VIEW.position.x, FIELD.end.y, VIEW.size.x, VIEW.end.y - FIELD.end.y)


## `p` moved into the keep-clear rect, `pad` px inside it (labels, numbers, cinematic focus points).
static func keep_clear(p: Vector2, pad: float = 0.0) -> Vector2:
	return Vector2(clampf(p.x, FIELD.position.x + pad, FIELD.end.x - pad), clampf(p.y, FIELD.position.y + pad, FIELD.end.y - pad))


## World point → logical canvas px with the camera at rest (and back). The UI uses these to hang
## something on a spot of the field.
static func to_canvas(p: Vector2) -> Vector2:
	return (p - VIEW.position) * ZOOM


static func to_world(c: Vector2) -> Vector2:
	return VIEW.position + c / ZOOM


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
const BASIC_MOVE_MIN := 0.86     # an auto-attack never slows the hero below this while the thumb steers
const STRIKE_GRACE := 0.05       # a skill tapped this close before an auto-attack lands lets the hit land first
const TARGET_STICKY := 24.0      # px another enemy must be closer by before the auto-attack switches to it

enum Round { NONE, JOB, SUBJOB, STAT, PRISM, AWAKEN, TRAIT }

const ROUND_LABEL := {
	Round.JOB: "직업 선택",
	Round.SUBJOB: "부 직업",
	Round.STAT: "증강",
	Round.PRISM: "프리즘",
	Round.AWAKEN: "최종 각성",
	Round.TRAIT: "전용 증강",
}
const ROUND_SUB := {
	Round.JOB: "맨몸은 여기까지. 무엇이 될지 골라라.",
	Round.SUBJOB: "본업은 그대로. 다른 직업의 유산 하나를 잇는다.",
	Round.STAT: "하나만 고른다.",
	Round.PRISM: "규칙을 바꾸는 한 장.",
	Round.AWAKEN: "한계를 넘는다.",
	Round.TRAIT: "지금 직업만 쓸 수 있는 증강.",
}
const ROUND_GLYPH := {
	Round.JOB: "직", Round.SUBJOB: "부", Round.STAT: "능", Round.PRISM: "프", Round.AWAKEN: "각", Round.TRAIT: "전",
}


const TRAIT_FIRST := 7              # the first round of job-only augments ...
const TRAIT_EVERY := 8              # ... and the gap to the next one (7, 15, 23, 31, ...)

## Augment rounds happen at the START of every second stage: 1, 3, 5, 7, ...
##   1 main job | 3 sub job | 13 awakening | 7, 15, 23, ... job-only augments (TRAIT) | the rest STAT.
## A STAT round may turn out to be a PRISM round: that is rolled per run, not fixed to a stage. This
## table only knows the fixed part; ask Deck.round_kind(stage) for what a run really deals.
static func round_for(stage: int) -> int:
	if stage < 1 or stage % 2 == 0:
		return Round.NONE
	match stage:
		1: return Round.JOB
		3: return Round.SUBJOB
		13: return Round.AWAKEN
	if stage >= TRAIT_FIRST and (stage - TRAIT_FIRST) % TRAIT_EVERY == 0:
		return Round.TRAIT
	return Round.STAT


static func next_round_stage(stage: int) -> int:
	var s := stage + 1
	while round_for(s) == Round.NONE:
		s += 1
	return s


const BOSS_EVERY := 5               # 5, 10, ... 30 (the way to the next land) ... 50 (the land's end)


static func is_boss_stage(stage: int) -> bool:
	return stage > 0 and stage % BOSS_EVERY == 0


## Index of an ordinary round (stage 5 = 0, 9 = 1, 11 = 2, 17 = 3, ...), used for tier odds.
static func stat_round_index(stage: int) -> int:
	var n := -1
	for s in range(5, stage + 1):
		if round_for(s) == Round.STAT:
			n += 1
	return maxi(0, n)
