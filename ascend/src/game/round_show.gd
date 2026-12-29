class_name RoundShow
extends CanvasLayer
## THE ROUND'S STAGING: how every round starts and how it ends. One quiet layer of hand lettering and
## thin rules between the world and the UI (CanvasLayer 6: over the fight and the screen flashes, under
## the HUD, the buttons and every overlay screen). The Director owns the FLOW and tells this file what
## to show; this file owns the PICTURE and the CLOCK of each beat.
##
##   start(info)   THE START BEAT. The formation of wave 1 stands at its posts, the hero stands on his
##                 mark, nobody moves (the Director holds the face-off while holding() is true). In the
##                 EMPTY BAND between the two sides — never over a figure, and never in the hero's column:
##                 flush with the side of the screen he is not on — the round's number comes in, holds and
##                 leaves, the HUD's stage label takes it over with a tick, and a crisp "go" hands the game
##                 to the thumb.
##                    a boss round:    the same lockup, heavier — the boss's name lands with a kick,
##                                     a thick red rule, a longer hold
##                    a new enemy:     after the number, its own figure with its name and one-line hint
##                    the warm-up:     the face-off and the "go" alone
##   clear(info)   THE CLEAR BEAT. A clear mark with one sharp accent and at most two honest numbers
##                 (the round's time, its best combo), set beside the hero — never on him: it stands on
##                 the side of the screen he is not on and leaves at once if he walks into it.
##   death(info)   The hero fell: the whole field turns flat grey and one rule is drawn under him. When it was the round's
##                 time that ran out, the clear mark's place says so (시간 초과, and how many were left).
##                 reset() takes it away again.
##   tick(rdt)     real seconds, once per world step (Director.tick_real — not while an overlay is open)
##   holding()     the start beat still holds the fight
##   take_skip()   a finger went down during a beat (a NEW press: a thumb that was already steering does
##                 not count). The start beat ends by itself on it; the Director reads it for the clear.
##   reset()       a new run / the title: nothing of the show is left on screen
##   events        a log of what happened and when ({"name", "stage", "f", "rt"}), for the test tools: the
##                 last 96 entries; events_total counts all of them, so a reader never loses its place
##
## EVERY ROUND ITS OWN, CHEAPLY. Four start variations (the lockup rises out of its rule, comes in from
## its own edge and leaves across the screen, comes in across the screen and leaves by its own edge,
## drops onto its rule — on the left and on the right in turn) and four clear variations (enter by a side wipe /
## a rise / a stamp, accent a slash / a rule snap / a ring of ticks, upper or lower row) are picked by
## the round's number, so neighbouring rounds never look the same.
##
## THE LOOK: ink on the plain field, the big word lettered like an old title card (G.font_sign; the number in G.font_tall), what
## has to be read beside it in the UI's own face, one rule of the HUD's line weight, no panel, no shadow, no fade: things move in, hold, move
## out. Red only on a boss's rule; gold only on a boss clear's accent.
##
## Skippable, short, and invisible to the tests: the same clock runs headless and under --fast, the bot
## simply waits (the hero's input is locked while the face-off holds), `--noshow` leaves it all out.

enum Beat { NONE, START, CLEAR, DEATH }

const LAYER := 6

# --- timing, real seconds (frames at 60 fps in brackets) ---------------------------------------------------
const T_LEAD := 0.1            # [6]  the stage opened → the number starts to move (the first posts are popping in)
const T_IN := 0.2              # [12] in
const T_HOLD := 0.42           # [25] hold
const T_OUT := 0.16            # [10] out                         → "go" 0.88 s after the stage opened
const T_HOLD_DEBUT := 0.26     # [16] the number's hold when a new enemy's card follows
const T_NEW_IN := 0.16         # [10]
const T_NEW_HOLD := 0.64       # [38]
const T_NEW_HOLD_2 := 0.5      # ... each, when two of them are new in one round
const T_NEW_OUT := 0.14        # [8]                              → "go" at 1.66 s (0.78 s more)
const T_BOSS_IN := 0.22        # [13]
const T_BOSS_HOLD := 0.72      # [43]                             → "go" at 1.20 s
const T_BOSS_HOLD_DEBUT := 0.48
const T_WARM := 0.78           # [47] the warm-up's face-off: until the four blobs stand
const T_GO := 0.2              # [12] the "go" accent (control is back on its first frame)
const T_TICK := 0.2            # the HUD label's tick
const T_CLEAR_LEAD := 0.12     # [7]  the last blow's own burst first, then the mark
const T_CLEAR_IN := 0.12       # [7]
const T_CLEAR_OUT := 0.12      # [7]
const T_CLEAR_LIFE := 1.0      # the clear beat of the show lasts at most this long (lead + in + hold + out)
const UPPER_ROW := -190.0      # authored court height of the clear mark's upper row (the lower one is the midline)
const T_GREY_AT := 0.3         # death: the freeze of the blow, then the field turns grey ...
const T_GREY := 0.22           # ... in this long
const STAGGER := 0.034         # the small word follows the big one two frames later
const SKIP_FROM_START := 0.1   # a press this early in a beat is still the last beat's thumb: it does not skip
const SKIP_FROM_CLEAR := 0.24

# --- type ---------------------------------------------------------------------------------------------------
const CAP := 0.9               # height of the round's figures above the baseline, in em (tools/gen_sign.py: TALL)
const HAN_UP := 0.8            # a Hangul line: its top above the baseline ...
const HAN_DOWN := 0.13         # ... and what hangs under it, in em
const SIDE := 44.0             # the type's side margin, canvas px
const RULE := 3.0              # the show's one line weight (the HUD's)
const RULE_BOSS := 7.0
const NUM_MAX := 176           # the round's number, px ...
const NUM_MIN := 72
const CAPTION := 44            # "스테이지" beside it
const CAPTION_BOSS := 34       # "스테이지 10" over a boss's name: the name takes the room
const NAME_MAX := 108          # a boss's name ...
const NAME_ALONE := 64         # ... and the size under which the line over it is left out
const NEW_NAME := 62           # a new enemy's name / hint
const NEW_HINT := 24
const CLEAR_WORD := 108
const CLEAR_STAT := 28
const MIN_BAND := 62.0         # canvas px: a band thinner than this gets no lockup (the face-off and "go" only)
const HANG_MIN := 104.0        # canvas px under the court's midline that a lockup needs to hang from it
const HANG_GAP := 20.0         # the midline → the top of the type that hangs under it
const AIR := 18.0              # canvas px kept free between a lockup's rule and the band's lower edge (the hero's side)
const FIG_MAX := 1.3           # a new enemy's figure is drawn at most this large (its outline grows with it, so
                               # not larger: a line twice the field's weight reads as another drawing)
const HERO_W := 62.0           # world px: half the width kept clear round the hero ...
const HERO_UP := 150.0         # ... and the height above his feet (hat, weapon)
const HERO_OFF := 36.0         # canvas px: a hero this far off the middle has a side, and the number takes the other

var world: World
var events: Array[Dictionary] = []
var events_total: int = 0      # how many were ever noted (`events` keeps the last 96 of them)

var _beat: int = Beat.NONE
var _t: float = 0.0
var _stage: int = 1
var _variant: int = 0
var _late: bool = false        # the hero fell because the round's time was up
var _num_side: int = -1        # the number's lockup is flush with this side (-1 left, 1 right): never the hero's
var _holding: bool = false
var _skip: bool = false
var _thumb_was: bool = false
var _cv: Vector2 = Vector2(720.0, 1280.0)
var _band: Rect2 = Rect2()
var _zone: Rect2 = Rect2()     # where the TYPE goes: the band, or its part under the court's midline
var _hung: bool = false        # the type hangs under the midline (it never straddles it)
var _segs: Array[Seg] = []
var _seg_i: int = -1
var _go_at: float = 0.0
var _ticked: bool = false
var _kicked: bool = false

# the lockup on screen (one at a time)
var _big: String = ""
var _big_size: int = 96
var _big_face: Font = null     # G.font_sign, or G.font_tall for a number
var _small_face: Font = null   # lettered too beside a number or over a boss's name; else the face one reads
var _big_w: float = 0.0
var _small: String = ""
var _small_w: float = 0.0
var _small_size: int = CAPTION
var _lines: PackedStringArray = PackedStringArray()
var _line_w: PackedFloat32Array = PackedFloat32Array()
var _lock := Rect2()           # where the lockup rests (canvas px): x, top of the big word, width, height to the baseline
var _rule_y: float = 0.0
var _rule_x0: float = 0.0
var _rule_x1: float = 0.0
var _rule_from: float = 0.0    # where the rule grows from
var _rule_w: float = RULE
var _rule_col: Color = Pal.DARK
var _mask := Rect2()

# "go" and the label's tick run on after the beat
var _go_t: float = -1.0
var _go_y: float = 0.0
var _go_x0: float = 0.0
var _go_x1: float = 0.0
var _go_w: float = RULE
var _go_col: Color = Pal.DARK
var _tick_t: float = -1.0
var _tick_at: Vector2 = Vector2.ZERO

# clear
var _side: int = 1
var _c_life: float = T_CLEAR_LIFE
var _c_out_at: float = 0.0
var _c_stat_a: String = ""
var _c_stat_b: String = ""
var _c_stat_aw: float = 0.0
var _c_stat_bw: float = 0.0
var _c_stat_x: float = 0.0
var _c_enter: int = 0          # 0 wipes in from its side · 1 rises out of the rule · 2 stamps
var _c_accent: int = 0         # 0 a slash through the word · 1 the rule's end snaps · 2 a ring of ticks
var _c_rect := Rect2()
var _c_col: Color = Pal.DARK

# death
var _grey_k: float = 0.0
var _fall_at: Vector2 = Vector2.ZERO

var _art: Art
var _win: Art
var _sheet: Sheet
var _figure: Enemy = null
var _fig_scale: float = 1.0
var _fig_at: Vector2 = Vector2.ZERO
var _grey: Color = Pal.LIGHT.lerp(Pal.MID, 0.4)
var _quiet: Color = Pal.LIGHT.lerp(Pal.DARK, 0.56)


## One lockup's time on screen: in, hold, out.
class Seg:
	var kind: StringName = &"num"       # &"num" | &"boss" | &"new"
	var what: StringName = &""          # new: the enemy kind
	var t0: float = 0.0
	var t_in: float = 0.2
	var t_hold: float = 0.4
	var t_out: float = 0.16
	func leave_at() -> float:
		return t0 + t_in + t_hold
	func end_at() -> float:
		return t0 + t_in + t_hold + t_out


class Art extends Control:
	var fn: Callable
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = Ink.mat()
	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)


## Death's flat grey ground: a world-space sheet over the whole view, under every figure and effect.
class Sheet extends Node2D:
	var col: Color = Pal.LIGHT
	func _draw() -> void:
		draw_rect(Cfg.VIEW.grow(Cfg.VIEW_BLEED), col)


func _init() -> void:
	layer = LAYER


## The colour of the ground right now: paper, or death's grey sheet as it comes in. The HUD paints the
## strip it floats on in this colour, so the strip is never a band of another colour.
func ground() -> Color:
	return _sheet.col if _sheet != null and _sheet.visible else Pal.LIGHT


func _ready() -> void:
	_win = Art.new()
	_win.clip_contents = true
	_win.fn = _draw_masked
	add_child(_win)
	_art = Art.new()
	_art.fn = _draw_open
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_art)


# --- the Director's calls ------------------------------------------------------------------------------------

func reset() -> void:
	_end_beat()
	_go_t = -1.0
	_tick_t = -1.0
	_grey_k = 0.0
	if _sheet != null:
		_sheet.visible = false
	events.clear()
	_redraw()


## A screen opens over the field (the augment cards): whatever beat is still on leaves at once.
func cut() -> void:
	if _beat == Beat.DEATH:
		return
	_end_beat()
	_go_t = -1.0
	_tick_t = -1.0
	_redraw()


func holding() -> bool:
	return _holding


func busy() -> bool:
	return _beat != Beat.NONE


func take_skip() -> bool:
	var s := _skip
	_skip = false
	return s


## A mark in the log (the Director notes the round's last kill with it).
func note(name_: String, stage: int = -1) -> void:
	if events.size() >= 96:
		events.remove_at(0)
	events.append({"name": name_, "stage": _stage if stage < 0 else stage, "f": G.frame, "rt": G.rt})
	events_total += 1


## info: "stage" int · "kind" &"stage" | &"boss" | &"warm" · "name" (a boss round: who) ·
##       "new" Array of enemy kinds met for the first time · "band" Rect2, WORLD px: the empty band
##       between the formation's feet and the hero's head · "lead" seconds before the lockup moves.
func start(info: Dictionary) -> void:
	_end_beat()
	_beat = Beat.START
	_t = 0.0
	_stage = int(info.get("stage", 1))
	_variant = posmod(_stage - 1, 4)
	_holding = true
	_skip = false
	_ticked = false
	_kicked = false
	_thumb_was = _thumb()
	_measure()
	var band: Rect2 = info.get("band", Rect2())
	_band = Rect2(Cfg.to_canvas(band.position), band.size * Cfg.ZOOM)
	_band.position.x = 0.0
	_band.size.x = _cv.x
	# Where the court has a midline (World.MIDLINE) it runs through most bands. Type never straddles it: it hangs under it,
	# in the hero's half, between that line and the show's own rule. Without one the words have the whole band, and are larger.
	var mid := Cfg.to_canvas(Vector2.ZERO).y
	_zone = _band
	_hung = World.MIDLINE and mid >= _band.position.y - 1.0 and _band.end.y - mid >= HANG_MIN
	if _hung:
		_zone.position.y = mid
		_zone.size.y = _band.end.y - mid
	_segs.clear()
	_seg_i = -1
	var kind: StringName = info.get("kind", &"stage")
	var news: Array = info.get("new", [])
	var t := float(info.get("lead", T_LEAD))
	if kind != &"warm" and _band.size.y >= MIN_BAND:
		if kind == &"boss":
			_small = "%s %d" % [_caption(), _stage]
			_big = String(info.get("name", ""))
			t = _seg(&"boss", &"", t, T_BOSS_IN, T_BOSS_HOLD if news.is_empty() else T_BOSS_HOLD_DEBUT, T_OUT)
		else:
			t = _seg(&"num", &"", t, T_IN, T_HOLD if news.is_empty() else T_HOLD_DEBUT, T_OUT)
		for k: StringName in news.slice(0, 2):
			if EnemyDB.DATA.has(k):
				t = _seg(&"new", k, t, T_NEW_IN, T_NEW_HOLD if news.size() == 1 else T_NEW_HOLD_2, T_NEW_OUT)
	_go_at = t if not _segs.is_empty() else t - T_LEAD + T_WARM
	# until a lockup draws its rule, "go" is two strokes in the middle of the type's zone (under the
	# court's midline when that runs through the band: never on it)
	_rule_y = _zone.get_center().y if _zone.size.y > 8.0 else _cv.y * 0.5
	_rule_x0 = _cv.x * 0.5 - 130.0
	_rule_x1 = _cv.x * 0.5 + 130.0
	_rule_w = RULE
	_rule_col = Pal.DARK
	_tick_at = _label_pos()
	note("warm" if kind == &"warm" else "start")
	_redraw()


## info: "stage" · "boss" bool · "time" seconds of the fight · "combo" the round's best combo ·
##       "hero" Vector2 (world: where he stands) · "home" Vector2 (world: where his leap home lands) ·
##       "kill" Vector2 (world: where the last enemy fell) · "life" real seconds the beat may last.
func clear(info: Dictionary) -> void:
	_end_beat()
	_beat = Beat.CLEAR
	_t = 0.0
	_stage = int(info.get("stage", 1))
	_variant = posmod(_stage - 1, 4)
	_skip = false
	_thumb_was = _thumb()
	_measure()
	_c_life = clampf(float(info.get("life", T_CLEAR_LIFE)), T_CLEAR_LEAD + T_CLEAR_IN + T_CLEAR_OUT + 0.1, T_CLEAR_LIFE)
	_c_out_at = _c_life - T_CLEAR_OUT
	_c_col = Pal.GOLD if bool(info.get("boss", false)) else Pal.DARK
	_c_enter = [0, 1, 2, 0][_variant]
	_c_accent = [0, 1, 2, 2][_variant]
	var hero: Vector2 = info.get("hero", Cfg.PLAYER_START)
	var home: Vector2 = info.get("home", hero)
	var kill: Vector2 = info.get("kill", hero)
	var time := float(info.get("time", 0.0))
	var combo := int(info.get("combo", 0))
	_lay_mark("클리어", Mx.fmt_time(time) if time >= 60.0 else "%.1f초" % time, "%d연타" % combo if combo >= 2 else "", hero, home, kill)
	note("clear")
	_redraw()


## info: "hero" Vector2 (world) · "late" bool: the round's time was up · "left" enemies who still stood then (0 = not said).
## Stays until reset().
func death(info: Dictionary) -> void:
	_end_beat()
	_go_t = -1.0
	_tick_t = -1.0
	_beat = Beat.DEATH
	_t = 0.0
	_measure()
	var hero: Vector2 = info.get("hero", Cfg.PLAYER_START)
	_fall_at = hero
	_late = bool(info.get("late", false))
	if _late:
		var left := int(info.get("left", 0))
		_variant = 2                      # it is stamped, on the side he does not lie on, and stays
		_c_enter = 2
		_c_accent = 2
		_c_col = Pal.DARK
		_c_out_at = INF
		_lay_mark("시간 초과", "남은 적 %d" % left if left > 0 else "", "", hero, hero, hero)
	if _sheet == null and world != null:
		_sheet = Sheet.new()
		_sheet.z_index = World.Z_FLOOR + 1
		_sheet.visible = false
		world.add_child(_sheet)
	note("dead")
	_redraw()


## The result screen is up: the rule under the hero goes (the grey ground stays behind the screen).
func death_done() -> void:
	if _beat == Beat.DEATH:
		_beat = Beat.NONE
		_redraw()


## He stands up again (revived): the grey ground goes too, the fight goes on where it was, on white.
func death_undone() -> void:
	death_done()
	_grey_k = 0.0
	if _sheet != null:
		_sheet.visible = false


func tick(rdt: float) -> void:
	if _beat == Beat.NONE and _go_t < 0.0 and _tick_t < 0.0:
		return
	if _go_t >= 0.0:
		_go_t += rdt
		if _go_t >= T_GO:
			_go_t = -1.0
	if _tick_t >= 0.0:
		_tick_t += rdt
		if _tick_t >= T_TICK:
			_tick_t = -1.0
	var down := _thumb()
	var pressed := (down and not _thumb_was) or _button()
	_thumb_was = down
	match _beat:
		Beat.START:
			_tick_start(rdt, pressed)
		Beat.CLEAR:
			_tick_clear(rdt, pressed)
		Beat.DEATH:
			_tick_death(rdt)
	_redraw()


# --- beats -----------------------------------------------------------------------------------------------------

func _seg(kind: StringName, what: StringName, t0: float, t_in: float, t_hold: float, t_out: float) -> float:
	var s := Seg.new()
	s.kind = kind
	s.what = what
	s.t0 = t0
	s.t_in = t_in
	s.t_hold = t_hold
	s.t_out = t_out
	_segs.append(s)
	return s.end_at()


func _tick_start(rdt: float, pressed: bool) -> void:
	_t += rdt
	if pressed and _t >= SKIP_FROM_START:
		_skip = true
		note("skip")
		_go()
		return
	while _seg_i + 1 < _segs.size() and _t >= _segs[_seg_i + 1].t0:
		_seg_i += 1
		_enter(_segs[_seg_i])
	if _seg_i >= 0:
		var s := _segs[_seg_i]
		if s.kind == &"boss" and not _kicked:
			_kicked = true
			_slam()
		if s.kind != &"new" and not _ticked and _t >= s.leave_at():
			_hand_over()
		if s.kind == &"new" and _figure != null:
			_pose_figure(s)
	if _t >= _go_at:
		_go()


## The start beat is over: the thumb has the game. The rule that is on screen splits and leaves.
func _go() -> void:
	if not _ticked and not _segs.is_empty():
		_hand_over()
	_holding = false
	_beat = Beat.NONE
	_drop_figure()
	_go_t = 0.0
	_go_y = _rule_y
	_go_x0 = _rule_x0
	_go_x1 = _rule_x1
	_go_w = _rule_w
	_go_col = _rule_col
	Sfx.play(&"ui_ready", 0.5, 1.0)
	G.haptic(1)
	note("go")


## The number has left the band: the HUD's stage label takes it over with a tick.
func _hand_over() -> void:
	_ticked = true
	_tick_t = 0.0
	_tick_at = _label_pos()
	var hud := _hud()
	if hud != null:
		if hud.has_method(&"stage_label_tick"):
			hud.call(&"stage_label_tick")
			_tick_t = -1.0            # the label answers by itself: no second mark under it
		elif hud.get(&"_label_tick") != null:
			hud.set(&"_label_tick", 0.0)
	Sfx.play(&"level_tick", 0.45, 1.2)
	note("label")


## A boss's name lands: the one heavy frame of the start beat.
func _slam() -> void:
	if world == null or Save.reduce_fx:
		return
	world.fx.kick(Vector2.DOWN, 12.0, true)
	world.fx.zoom_punch(0.05)
	G.haptic(2)


func _tick_clear(rdt: float, pressed: bool) -> void:
	_t += rdt
	pressed = pressed and _t >= SKIP_FROM_CLEAR
	if pressed and not _skip:
		_skip = true
		note("skip")
	if _t < _c_out_at and (pressed or _hero_in(_c_rect)):
		_c_out_at = maxf(_t, T_CLEAR_LEAD)  # leaves now: a touch, or the hero walked into it
		note("clear_out")
	if _t >= _c_out_at + T_CLEAR_OUT:
		_beat = Beat.NONE
		note("clear_end")


func _tick_death(rdt: float) -> void:
	_t += rdt
	var k := Mx.ease(Mx.E.OUT_CUBIC, clampf((_t - T_GREY_AT) / T_GREY, 0.0, 1.0))
	if k != _grey_k and _sheet != null:
		_grey_k = k
		_sheet.col = Pal.LIGHT.lerp(_grey, k)
		_sheet.visible = k > 0.0
		_sheet.queue_redraw()


func _end_beat() -> void:
	_beat = Beat.NONE
	_holding = false
	_segs.clear()
	_seg_i = -1
	_drop_figure()


func _drop_figure() -> void:
	if _figure != null:
		_figure.queue_free()
		_figure = null


# --- input: a NEW press skips ---------------------------------------------------------------------------------

## A finger on the glass (the autopilot steers through Pad.bot_stick: it never counts as one).
func _thumb() -> bool:
	return Pad.touch_active


func _button() -> bool:
	if G.bot:
		return false
	return Pad.peek(&"skill", 0.02) or Pad.peek(&"sub", 0.02) or Pad.peek(&"attack", 0.02)


# --- layout ----------------------------------------------------------------------------------------------------

## The logical canvas: the World's (a run without a window plays the reference phone, or --canvas=WxH).
func _measure() -> void:
	if world != null:
		_cv = world.canvas_size()
	elif is_inside_tree():
		_cv = get_viewport().get_visible_rect().size
	else:
		_cv = Vector2(Cfg.VIEW_W, Cfg.VIEW_H)


func _redraw() -> void:
	if _art != null:
		_art.queue_redraw()
		_win.queue_redraw()


func _hud() -> Object:
	if G.ui == null:
		return null
	var h: Variant = G.ui.get(&"hud")
	if typeof(h) == TYPE_OBJECT and is_instance_valid(h):
		return h
	return null


## Where the HUD draws "스테이지 N" (canvas px): the HUD says, else the middle of its strip's top row.
func _label_pos() -> Vector2:
	var hud := _hud()
	if hud != null and hud.has_method(&"stage_label_pos"):
		var v: Variant = hud.call(&"stage_label_pos")
		if v is Vector2:
			return v
	var top := 14.0
	if G.ui != null and G.ui.get(&"my") != null:
		top = float(G.ui.get(&"my"))
	return Vector2(_cv.x * 0.5, top + 26.0)


func _tw(s: String, size: int, f: Font) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


## A lockup takes the band: its words, sizes and where it rests.
func _enter(s: Seg) -> void:
	var cx := _cv.x * 0.5
	var room := _zone.size.y - AIR
	_lines.clear()
	_line_w.clear()
	_big_face = G.font_tall if s.kind == &"num" else G.font_sign
	_small_face = G.font_bold if s.kind == &"new" else G.font_sign
	match s.kind:
		&"num":
			_big = str(_stage)
			_small = _caption()
			_small_size = CAPTION
			# the figure's height + the rule under it fit the zone
			var pad := (HANG_GAP if _hung else 6.0) + 18.0 + RULE
			_big_size = clampi(int((room - pad) / CAP), NUM_MIN, NUM_MAX)
			_big_w = _tw(_big, _big_size, _big_face)
			_small_w = _tw(_small, _small_size, _small_face)
			var h := CAP * float(_big_size)
			var w := _small_w + 18.0 + _big_w
			var top := _zone.position.y + HANG_GAP if _hung else _zone.get_center().y - (h + 18.0 + RULE) * 0.5
			# The number never stands in the hero's column (his mark is in the middle of the screen, so a
			# centred number would sit right over his head): it is flush with a side. The round's number
			# picks the side; a hero who stands off-centre on that side gets the other one.
			_num_side = -1 if _variant % 2 == 0 else 1
			var hx := _hero_x()
			if (_num_side < 0 and hx < cx - HERO_OFF) or (_num_side > 0 and hx > cx + HERO_OFF):
				_num_side = -_num_side
			var x := SIDE if _num_side < 0 else _cv.x - SIDE - w
			_lock = Rect2(x, top, w, h)
			_rule_y = top + h + 18.0
			_rule_w = RULE
			_rule_col = Pal.DARK
			# its rule runs in from that side's edge
			if _num_side < 0:
				_rule_x0 = 0.0
				_rule_x1 = x + w + 28.0
				_rule_from = 0.0
			else:
				_rule_x0 = x - 28.0
				_rule_x1 = _cv.x
				_rule_from = _cv.x
			_set_mask(top - HANG_GAP + 2.0)
		&"boss":
			_small_size = CAPTION_BOSS
			_small_w = _tw(_small, _small_size, _small_face)
			_big_size = NAME_MAX
			var lead := HANG_GAP - 2.0 if _hung else 6.0
			var per := _tw(_big, NAME_MAX, _big_face) / float(NAME_MAX)      # (measured once: every size it is measured at makes its glyphs)
			while _big_size > 40 and (per * float(_big_size) > _cv.x - SIDE * 2.0 or lead + float(_small_size) + 12.0 + (HAN_UP + HAN_DOWN) * float(_big_size) + 16.0 + RULE_BOSS > room):
				_big_size -= 4
			var over := float(_small_size) + 12.0
			if _big_size < NAME_ALONE:
				# a thin band: the name has it alone (which round it is stands in the HUD)
				over = 0.0
				_small = ""
				_small_w = 0.0
				_big_size = mini(NAME_MAX, int(minf((room - lead - 16.0 - RULE_BOSS) / (HAN_UP + HAN_DOWN), (_cv.x - SIDE * 2.0) / per)))
			_big_w = _tw(_big, _big_size, _big_face)
			var hb := over + HAN_UP * float(_big_size)
			var all := hb + HAN_DOWN * float(_big_size) + 16.0 + RULE_BOSS
			var top_b := _zone.position.y + lead if _hung else _zone.get_center().y - all * 0.5
			_lock = Rect2(cx - _big_w * 0.5, top_b, _big_w, hb)
			_rule_y = top_b + all - RULE_BOSS * 0.5
			_rule_w = RULE_BOSS
			_rule_col = Pal.DANGER
			_rule_x0 = 0.0
			_rule_x1 = _cv.x
			_rule_from = cx
			_set_mask(top_b - lead + 2.0)
		&"new":
			_enter_new(s, cx)
	note("in:" + String(s.kind))


## The window type slides through: from `top` down to the show's rule.
func _set_mask(top: float) -> void:
	var bottom := _rule_y - _rule_w * 0.5
	_mask = Rect2(0.0, top, _cv.x, maxf(bottom - top, 0.0))


func _caption() -> String:
	# the HUD's own word for a round, so the label that takes the number over says the same
	var hud := _hud()
	if hud != null:
		var v: Variant = hud.get(&"_stage_text")
		if v is String:
			var word := String(v).rstrip("0123456789").strip_edges()
			if word != "":
				return word
	return "스테이지"


## Where the hero stands, canvas px across (the middle of the screen when there is no hero to ask).
func _hero_x() -> float:
	if world != null and world.player != null:
		return Cfg.to_canvas(world.player.position).x
	return _cv.x * 0.5


## A new enemy's card: its own figure standing on the show's rule — larger than it is in the field,
## its head over the midline — and beside it, under the midline, its name and how to beat it.
func _enter_new(s: Seg, cx: float) -> void:
	var d: Dictionary = EnemyDB.DATA[s.what]
	_big = String(d.get("name", ""))
	_small = "새로운 적"
	var hint := String(d.get("hint", ""))
	var room := _zone.size.y - AIR
	var k := clampf(room / 150.0, 0.62, 1.0)
	_big_size = int(float(NEW_NAME) * k)
	_small_size = int(float(NEW_HINT) * maxf(k, 0.84))
	var line_h := float(_small_size) * 1.32
	_drop_figure()
	_figure = EnemyDB.make_preview(s.what)
	var fig_w := 0.0
	var fig_right := 0.0
	if _figure != null:
		# as tall as the whole band allows (it stands in front of the midline, like any figure)
		var tall := clampf(_band.size.y - 18.0, 56.0, 190.0)
		var body := maxf(_figure.body_h, 30.0)
		_fig_scale = clampf(tall / body, 1.0, FIG_MAX)
		# its weapon reaches out on the side it faces: more room on the right (`reach`: what of it is no part of its body)
		var half := maxf(body * 0.34, _figure.radius * 1.5) * _fig_scale
		fig_right = maxf(maxf(body * 0.72, _figure.radius * 1.7), float(d.get("reach", 0.0))) * _fig_scale
		fig_w = clampf(half + fig_right, 70.0, 250.0)
		fig_right = fig_w - half
		_figure.facing = 1
		_figure.visible = false
		add_child(_figure)
		move_child(_figure, 0)
	var gap := 22.0 if _figure != null else 0.0
	var text_max := _cv.x - SIDE * 2.0 - fig_w - gap
	# the hint: one line, or two at its sentence break
	if hint != "":
		if _tw(hint, _small_size, _small_face) > text_max:
			var brk := hint.find(". ")
			if brk < 0:
				brk = hint.find(", ")
			if brk > 0:
				_lines.append(hint.substr(0, brk + 1))
				_lines.append(hint.substr(brk + 2))
			else:
				_lines.append(hint)
		else:
			_lines.append(hint)
	for line in _lines:
		while _tw(line, _small_size, _small_face) > text_max and _small_size > 17:
			_small_size -= 1
	var widest := 0.0
	for line in _lines:
		var lw := _tw(line, _small_size, _small_face)
		_line_w.append(lw)
		widest = maxf(widest, lw)
	_big_w = _tw(_big, _big_size, _big_face)
	_small_w = _tw(_small, _small_size, _small_face)
	widest = maxf(widest, maxf(_big_w, _small_w))
	var text_h := (HAN_UP + HAN_DOWN) * float(_big_size) + 8.0 + line_h * float(_lines.size())
	var lead := HANG_GAP - 4.0 if _hung else 6.0
	if room >= lead + text_h + line_h + 2.0 + 14.0 + RULE:
		text_h += line_h + 2.0          # room for the small "새로운 적" over the name
	else:
		_small = ""
	var total := fig_w + gap + widest
	var x0 := cx - total * 0.5
	var block := lead + text_h + 14.0 + RULE
	_rule_y = _zone.position.y + block - RULE * 0.5 if _hung else _zone.get_center().y + block * 0.5
	_rule_y = minf(_rule_y, _band.end.y - 4.0)
	_rule_w = RULE
	_rule_col = Pal.DARK
	_rule_x0 = x0 - 20.0
	_rule_x1 = x0 + total + 20.0
	_rule_from = cx
	_fig_at = Vector2(x0 + fig_w - fig_right, _rule_y - RULE * 0.5)
	if _figure != null:
		# never taller than what stands between the rule and the formation's feet
		var fit := (_rule_y - _band.position.y - 6.0) / maxf(_figure.body_h, 30.0)
		_fig_scale = clampf(minf(_fig_scale, fit), 0.8, FIG_MAX)
	# the text column: x, top, width, height (it stands on the rule)
	_lock = Rect2(x0 + fig_w + gap, _rule_y - RULE * 0.5 - 14.0 - text_h, widest, text_h)
	_set_mask(_lock.position.y - lead + 2.0)


## The figure sprouts out of the rule, breathes, and is pressed flat into it again.
func _pose_figure(s: Seg) -> void:
	var u := clampf((_t - s.t0) / s.t_in, 0.0, 1.0)
	var q := clampf((_t - s.leave_at()) / s.t_out, 0.0, 1.0)
	var sx := 1.0
	var sy := 1.0
	if q > 0.0:
		var e := Mx.ease(Mx.E.IN_CUBIC, q)
		sx = lerpf(1.0, 1.3, e)
		sy = lerpf(1.0, 0.04, e)
	elif u < 1.0:
		# a flat line that shoots up tall, then settles (the way a body sprouts in the field)
		if u < 0.55:
			var a := Mx.ease(Mx.E.OUT_CUBIC, u / 0.55)
			sx = lerpf(1.35, 0.84, a)
			sy = lerpf(0.05, 1.2, a)
		else:
			var b := Mx.ease(Mx.E.OUT_CUBIC, (u - 0.55) / 0.45)
			sx = lerpf(0.84, 1.0, b)
			sy = lerpf(1.2, 1.0, b)
	else:
		var br := sin((_t - s.t0 - s.t_in) * 7.0) * 0.025
		sx = 1.0 - br
		sy = 1.0 + br
	_figure.visible = q < 1.0
	_figure.position = _fig_at
	_figure.scale = Vector2(_fig_scale * sx, _fig_scale * sy)
	_figure.queue_redraw()


## The mark at a round's end: its word, and one or two small ones under its rule.
func _lay_mark(word: String, stat_a: String, stat_b: String, hero: Vector2, home: Vector2, kill: Vector2) -> void:
	_big = word
	_big_face = G.font_sign
	_small_face = G.font_bold
	_big_size = CLEAR_WORD
	_small_size = CLEAR_STAT
	_c_stat_a = stat_a
	_c_stat_b = stat_b
	_big_w = _tw(_big, _big_size, _big_face)
	_c_stat_aw = _tw(_c_stat_a, _small_size, _small_face)
	_c_stat_bw = _tw(_c_stat_b, _small_size, _small_face) if _c_stat_b != "" else 0.0
	var stat_w := _c_stat_aw + (18.0 + _c_stat_bw if _c_stat_b != "" else 0.0)
	var w := maxf(_big_w, stat_w)
	# Four places: the court's midline or the upper row, left or right. The mark takes the one farthest
	# from the hero, from where his leap home lands, from the way between the two and from the last
	# blow; the round's number says where the search begins, so equal places alternate.
	var mid := Cfg.to_canvas(Vector2.ZERO).y
	var up := Cfg.to_canvas(Vector2(0.0, Cfg.place_y(UPPER_ROW))).y
	var body := Vector2(0.0, -60.0 * Cfg.ZOOM)
	var h_c := Cfg.to_canvas(hero) + body
	var g_c := Cfg.to_canvas(home) + body
	var k_c := Cfg.to_canvas(kill) + body * 0.5
	var way := (h_c + g_c) * 0.5                                    # his leap home passes here
	var best := -1.0
	var slot := 0
	var foes: PackedVector2Array = []
	if _late and world != null:                                     # they stand all over the floor then: a place clear of them too
		for e in world.enemies:
			if not e.dead:
				foes.append(Cfg.to_canvas(e.position) + body * 0.6)
	for i in 4:
		var n := posmod(i + _variant, 4)
		var c := Vector2(SIDE + w * 0.5 if n % 2 == 0 else _cv.x - SIDE - w * 0.5, mid if n < 2 else up)
		var d := minf(minf(c.distance_to(h_c), c.distance_to(g_c)), minf(c.distance_to(way), c.distance_to(k_c) * 0.8))
		for f in foes:
			d = minf(d, Vector2(maxf(absf(f.x - c.x) - w * 0.5, 0.0), f.y - c.y).length() * 1.4)
		if d > best + 16.0:
			best = d
			slot = n
	_side = -1 if slot % 2 == 0 else 1
	_rule_y = mid if slot < 2 else up
	var x := SIDE if _side < 0 else _cv.x - SIDE - _big_w            # flush with its margin
	_c_stat_x = SIDE if _side < 0 else _cv.x - SIDE - stat_w
	var h := HAN_UP * float(_big_size)
	_lock = Rect2(x, _rule_y - 12.0 - HAN_DOWN * float(_big_size) - h, _big_w, h)
	_rule_w = RULE
	_rule_col = Pal.DARK
	var x0 := SIDE if _side < 0 else _cv.x - SIDE - w
	_rule_x0 = 0.0 if _side < 0 else x0 - 24.0
	_rule_x1 = x0 + w + 24.0 if _side < 0 else _cv.x
	_rule_from = 0.0 if _side < 0 else _cv.x
	_set_mask(_lock.position.y - 30.0)
	_c_rect = Rect2(x0 - 20.0, _lock.position.y - 16.0, w + 40.0, (_rule_y + 22.0 + float(_small_size) * 1.2) - (_lock.position.y - 16.0))


## Is the hero's body inside `r` (canvas px)?
func _hero_in(r: Rect2) -> bool:
	if world == null or world.player == null:
		return false
	var p := world.player
	var feet := Cfg.to_canvas(p.position)
	var body := Rect2(feet.x - HERO_W * Cfg.ZOOM, feet.y - (HERO_UP + p.z) * Cfg.ZOOM, HERO_W * 2.0 * Cfg.ZOOM, (HERO_UP + p.z + 10.0) * Cfg.ZOOM)
	return r.intersects(body)


# --- drawing -----------------------------------------------------------------------------------------------------
# Two canvases: `_win` clips to the lockup's mask (type rises out of / sinks into its rule), `_art` is
# open (rules, accents, type that crosses the screen). Nothing here runs unless a beat is on.

static func _out(u: float) -> float:
	return Mx.ease(Mx.E.OUT_EXPO, clampf(u, 0.0, 1.0))


static func _leave(u: float) -> float:
	return Mx.ease(Mx.E.IN_CUBIC, clampf(u, 0.0, 1.0))


func _word(ci: CanvasItem, x: float, base: float, s: String, size: int, f: Font, col: Color) -> void:
	if _beat == Beat.DEATH:                   # (somebody may stand behind it all the same)
		ci.draw_string_outline(f, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 14 if f == _big_face else 10, ground())
	ci.draw_string(f, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, col)


func _bar(ci: CanvasItem, x0: float, x1: float, y: float, w: float, col: Color) -> void:
	if x1 - x0 > 0.5:
		UiKit.rule(ci, x0, x1, y, col, w)


## The rule's span when it has grown `k` (0..1) from its origin.
func _rule_span(k: float) -> Vector2:
	return Vector2(lerpf(_rule_from, _rule_x0, k), lerpf(_rule_from, _rule_x1, k))


func _draw_masked(ci: Control) -> void:
	if _beat == Beat.START and _seg_i >= 0:
		var s := _segs[_seg_i]
		_fit_mask(ci)
		match s.kind:
			&"num":
				if _variant == 0 or _variant == 3:
					_draw_num(ci, s)
			&"new":
				_draw_new(ci, s)
	elif _beat == Beat.CLEAR and _c_enter == 1:
		_fit_mask(ci)
		_draw_clear_word(ci)
	else:
		ci.size = Vector2.ZERO


func _fit_mask(ci: Control) -> void:
	ci.position = _mask.position
	ci.size = _mask.size
	ci.draw_set_transform(-_mask.position, 0.0, Vector2.ONE)


func _draw_open(ci: Control) -> void:
	if _beat == Beat.START and _seg_i >= 0:
		var s := _segs[_seg_i]
		var last := _seg_i == _segs.size() - 1
		var u := clampf((_t - s.t0) / s.t_in, 0.0, 1.0)
		var q := clampf((_t - s.leave_at()) / s.t_out, 0.0, 1.0)
		# the rule: grows from its origin; the last one stays for "go" to split, the others pull back
		var k := _out(u * 1.15)
		if q > 0.0 and not last:
			k = 1.0 - _leave(q)
		var sp := _rule_span(k)
		_bar(ci, minf(sp.x, sp.y), maxf(sp.x, sp.y), _rule_y, _rule_w, _rule_col)
		match s.kind:
			&"num":
				if _variant == 1 or _variant == 2:
					_draw_num(ci, s)
			&"boss":
				_draw_boss(ci, s)
	elif _beat == Beat.CLEAR:
		_draw_clear(ci)
	elif _beat == Beat.DEATH:
		_draw_death(ci)
	if _go_t >= 0.0:
		_draw_go(ci)
	if _tick_t >= 0.0:
		_draw_tick(ci)


## The round's number and its small word, flush with a side of the screen (_num_side). Variation 0 rises
## out of its rule and leaves upward, 3 drops onto the rule and sinks into it (both masked); 1 comes in
## from its own edge and leaves across the screen, 2 comes in across the screen and leaves by its own edge.
func _draw_num(ci: CanvasItem, s: Seg) -> void:
	var h := _lock.size.y
	var dir := 0.0                 # the way a crossing lockup travels: 1 to the right, -1 to the left
	if _variant == 1:
		dir = float(-_num_side)
	elif _variant == 2:
		dir = float(_num_side)
	var off_left := -(_lock.end.x + 30.0)                  # the whole lockup beyond the left edge ...
	var off_right := _cv.x - _lock.position.x + 30.0       # ... and beyond the right one
	for part in 2:
		# the one in front leads, so the two never cross: the figure — except when the lockup travels
		# to the left, where the small word is the one in front
		var lag := STAGGER if (part == 0) != (dir < 0.0) else 0.0
		var u := clampf((_t - s.t0 - lag) / s.t_in, 0.0, 1.0)
		var q := clampf((_t - s.leave_at() - lag) / (s.t_out - STAGGER), 0.0, 1.0)
		var off := Vector2.ZERO
		match _variant:
			0:
				off.y = lerpf(h + 30.0, 0.0, _out(u)) - (h + 40.0) * _leave(q)
			3:
				off.y = lerpf(-(h + 40.0), 0.0, _out(u)) + (h + 30.0) * _leave(q)
			_:
				if dir > 0.0:
					off.x = lerpf(off_left, 0.0, _out(u)) + off_right * _leave(q)
				else:
					off.x = lerpf(off_right, 0.0, _out(u)) + off_left * _leave(q)
		var base := _lock.position.y + h
		if part == 0:
			# the small word: beside the figure, its top on the figure's top
			_word(ci, _lock.position.x + off.x, _lock.position.y + HAN_UP * float(_small_size) - 2.0 + off.y, _small, _small_size, _small_face, Pal.DARK)
		else:
			_word(ci, _lock.end.x - _big_w + off.x, base + off.y, _big, _big_size, _big_face, Pal.DARK)


## A boss round: the round's small line, then the name, which LANDS (a size too big for three frames)
## on a thick red rule. It leaves sideways.
func _draw_boss(ci: CanvasItem, s: Seg) -> void:
	var u := clampf((_t - s.t0) / s.t_in, 0.0, 1.0)
	var q := clampf((_t - s.leave_at()) / s.t_out, 0.0, 1.0)
	var cx := _cv.x * 0.5
	var dir := -1.0 if _variant % 2 == 0 else 1.0
	var dx := dir * (cx + _big_w * 0.5 + 40.0) * _leave(q)
	var sc := lerpf(1.24, 1.0, _out(u * 1.8))
	var base := _lock.position.y + _lock.size.y
	var mid := Vector2(cx + dx, base - HAN_UP * float(_big_size) * 0.45)
	ci.draw_set_transform(mid, 0.0, Vector2(sc, sc))
	_word(ci, -_big_w * 0.5, base - mid.y, _big, _big_size, _big_face, Pal.DARK)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var us := clampf((_t - s.t0 - STAGGER * 2.0) / s.t_in, 0.0, 1.0)
	if us > 0.0:
		var sx := cx - _small_w * 0.5 - dir * 30.0 * (1.0 - _out(us)) + dx
		_word(ci, sx, _lock.position.y + HAN_UP * float(_small_size), _small, _small_size, _small_face, Pal.DARK)


## The new enemy's words rise out of the rule beside its figure (masked), and sink back.
func _draw_new(ci: CanvasItem, s: Seg) -> void:
	var x := _lock.position.x
	var n := _lines.size()
	var line_h := float(_small_size) * 1.32
	var drop := _lock.size.y + 30.0
	# The TOP line leads and each line under it follows two frames later: they all come up through the
	# same window, so a lower line that led would be passed through by the ones above it.
	var k := 0.0
	if _small != "":
		_word(ci, x, _lock.position.y + HAN_UP * float(_small_size) + _rise(s, 0.0, drop), _small, _small_size, _small_face, _quiet)
		k = 1.0
	var base := _lock.end.y - line_h * float(n) - 8.0 - HAN_DOWN * float(_big_size)
	_word(ci, x, base + _rise(s, STAGGER * k, drop), _big, _big_size, _big_face, Pal.DARK)
	base = _lock.end.y - HAN_DOWN * float(_small_size) - line_h * float(n - 1)
	for i in n:
		_word(ci, x, base + _rise(s, STAGGER * (k + 1.0 + float(i)), drop), _lines[i], _small_size, _small_face, Pal.DARK)
		base += line_h


func _rise(s: Seg, lag: float, drop: float) -> float:
	var u := clampf((_t - s.t0 - lag) / s.t_in, 0.0, 1.0)
	var q := clampf((_t - s.leave_at()) / s.t_out, 0.0, 1.0)
	return lerpf(drop, 0.0, _out(u)) + drop * _leave(q)


## "go": the rule splits in the middle and both halves run out of the screen.
func _draw_go(ci: CanvasItem) -> void:
	var u := clampf(_go_t / T_GO, 0.0, 1.0)
	var mid := (_go_x0 + _go_x1) * 0.5
	var e := Mx.ease(Mx.E.IN_OUT_CUBIC, u)
	var gap := lerpf(0.0, _cv.x * 0.5 + 40.0, e)
	var lead := lerpf(0.0, _cv.x * 0.5 + 40.0, Mx.ease(Mx.E.OUT_CUBIC, u))
	_bar(ci, minf(_go_x0, mid - lead - 60.0), mid - gap, _go_y, _go_w, _go_col)
	_bar(ci, mid + gap, maxf(_go_x1, mid + lead + 60.0), _go_y, _go_w, _go_col)


## The HUD's stage label takes the number over: a short rule flicks under it.
func _draw_tick(ci: CanvasItem) -> void:
	var u := clampf(_tick_t / T_TICK, 0.0, 1.0)
	var half := 46.0
	var a := _out(u / 0.4)
	var b := _leave((u - 0.55) / 0.45)
	var y := _tick_at.y + 19.0
	_bar(ci, _tick_at.x - half * a + half * 2.0 * a * b, _tick_at.x + half * a, y, RULE, Pal.DARK)


# The clear mark:   클리어           the word stands on its rule (the court's midline, or the upper row),
#                   ─────────        the round's time and best combo hang under it. By the round's number:
#                   8.4초 23연타     0 wipes in from its side, a slash cuts through the word
#                                    1 rises out of the rule, the rule's free end snaps
#                                    2 stamps in, a ring of ticks jumps off it
#                                    3 wipes in, a ring of ticks
func _draw_clear(ci: CanvasItem) -> void:
	var t := _t - T_CLEAR_LEAD
	if t < 0.0:
		return
	var u := clampf(t / T_CLEAR_IN, 0.0, 1.0)
	var q := clampf((_t - _c_out_at) / T_CLEAR_OUT, 0.0, 1.0)
	var away := float(_side) * (_lock.size.x + SIDE + 60.0)
	var dx := away * _leave(q)
	# the rule
	var k := _out(u * 1.2) * (1.0 - _leave(q))
	var sp := _rule_span(k)
	_bar(ci, minf(sp.x, sp.y), maxf(sp.x, sp.y), _rule_y, RULE, Pal.DARK)
	# the two numbers under it: they come with the rule, two frames behind the word
	var us := clampf((t - STAGGER) / T_CLEAR_IN, 0.0, 1.0)
	var sx := _c_stat_x + away * (1.0 - _out(us)) + dx
	var sy := _rule_y + 12.0 + HAN_UP * float(_small_size)
	_word(ci, sx, sy, _c_stat_a, _small_size, _small_face, Pal.DARK)
	if _c_stat_b != "":
		_word(ci, sx + _c_stat_aw + 18.0, sy, _c_stat_b, _small_size, _small_face, Pal.DARK)
	if _c_enter != 1:
		_draw_clear_word(ci)
	# the accent, once the word has landed
	var ta := t - T_CLEAR_IN
	if ta >= 0.0 and q <= 0.0:
		var c := Vector2(_lock.position.x + _big_w * 0.5, _lock.position.y + _lock.size.y * 0.5)
		match _c_accent:
			0:
				_accent_slash(ci, c, ta)
			1:
				_accent_snap(ci, ta)
			2:
				_accent_ticks(ci, c, ta)


func _draw_clear_word(ci: CanvasItem) -> void:
	var t := _t - T_CLEAR_LEAD
	if t < 0.0:
		return
	var u := clampf(t / T_CLEAR_IN, 0.0, 1.0)
	var q := clampf((_t - _c_out_at) / T_CLEAR_OUT, 0.0, 1.0)
	var away := float(_side) * (_lock.size.x + SIDE + 60.0)
	var dx := away * _leave(q)
	var base := _lock.position.y + _lock.size.y
	match _c_enter:
		1:
			var drop := _lock.size.y + 40.0
			_word(ci, _lock.position.x + dx, base + lerpf(drop, 0.0, _out(u)), _big, _big_size, _big_face, Pal.DARK)
		2:
			var sc := lerpf(1.32, 1.0, _out(u * 1.6))
			var mid := Vector2(_lock.position.x + _big_w * 0.5 + dx, base - _lock.size.y * 0.45)
			ci.draw_set_transform(mid, 0.0, Vector2(sc, sc))
			_word(ci, -_big_w * 0.5, base - mid.y, _big, _big_size, _big_face, Pal.DARK)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_:
			_word(ci, _lock.position.x + away * (1.0 - _out(u)) + dx, base, _big, _big_size, _big_face, Pal.DARK)


## A sharp stroke cuts through the word and is gone in six frames.
func _accent_slash(ci: CanvasItem, c: Vector2, ta: float) -> void:
	var u := ta / 0.1
	if u >= 1.0:
		return
	var d := Vector2(float(-_side), -0.34).normalized()
	var reach := _big_w * 0.5 + 54.0
	var head := c + d * lerpf(-reach, reach * 1.25, Mx.ease(Mx.E.OUT_CUBIC, u))
	var tail := c + d * lerpf(-reach, reach * 1.25, Mx.ease(Mx.E.IN_CUBIC, u))
	Ink.taper(ci, tail, head, 2.0, 9.0, _c_col)


## The rule's free end snaps: three short strokes fly off it.
func _accent_snap(ci: CanvasItem, ta: float) -> void:
	var u := ta / 0.12
	if u >= 1.0:
		return
	var tip := Vector2(_rule_x1 if _side < 0 else _rule_x0, _rule_y)
	var e := Mx.ease(Mx.E.OUT_CUBIC, u)
	for i in 3:
		var d := Vector2(float(-_side), 0.0).rotated(deg_to_rad(-38.0 + 38.0 * float(i)) * float(-_side))
		var a := tip + d * lerpf(8.0, 44.0, e)
		var b := tip + d * lerpf(26.0, 52.0, Mx.ease(Mx.E.OUT_QUAD, u))
		Ink.stroke(ci, a, b, 5.0, _c_col)


## A ring of short ticks jumps off the stamped word.
func _accent_ticks(ci: CanvasItem, c: Vector2, ta: float) -> void:
	var u := ta / 0.13
	if u >= 1.0:
		return
	var e := Mx.ease(Mx.E.OUT_CUBIC, u)
	var rx := _big_w * 0.5 + 18.0
	var ry := _lock.size.y * 0.5 + 16.0
	for i in 10:
		var ang := TAU * (float(i) + 0.5) / 10.0
		var d := Vector2(cos(ang), sin(ang))
		var rim := Vector2(d.x * rx, d.y * ry)
		var a := c + rim + d * lerpf(0.0, 30.0, e)
		var b := c + rim + d * lerpf(16.0, 38.0, Mx.ease(Mx.E.OUT_QUAD, u))
		Ink.stroke(ci, a, b, 5.0, _c_col)


## The hero fell: one rule under him, drawn outward from where he lies.
func _draw_death(ci: CanvasItem) -> void:
	var u := clampf((_t - T_GREY_AT - T_GREY * 0.5) / 0.16, 0.0, 1.0)
	if u <= 0.0:
		return
	var at := Cfg.to_canvas(_fall_at if world == null or world.player == null else world.player.position)
	var half := 96.0 * _out(u)
	_bar(ci, at.x - half, at.x + half, at.y + 16.0, RULE, Pal.DARK)
	if _late:
		_draw_clear(ci)
