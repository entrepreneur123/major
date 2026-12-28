extends Control
## HUD while fighting. It FLOATS over the full-screen playfield in one strip at the top (Cfg.HUD_TOP px
## below the top safe inset — the playfield keeps its formations and its bodies' heads out of that
## strip, see Cfg.FIELD) and shows what the player needs and nothing else:
##   row 1 left    the hero's HP — one thin capsule and a number
##   row 1 centre  the round: a small grey "라운드" and its number (stage_label_pos() = where the number is)
##   row 1 right   the round's time that is left (1:52; the last half minute dark, the last ten seconds red), and
##                 pause (two short bars; an 88 px touch target)
##   row 2         ONE line: a boss's name and thin bar, or — for about two seconds — a new enemy
##                 kind's name and how to beat it
## NOTHING is written over the fight. A stage start is the "스테이지 N" label itself landing big in
## row 1; a boss's name and 클리어 land in row 2 — small, inside the strip, gone in under a second.
##   above the buttons: a one-line toast
## The strip spans the screen (HP at the left edge, pause at the right) on every width.
## No combo counter, buff chips, wave ticker or mini-map: banner kinds this HUD has no use for are
## ignored. It redraws only when a shown value changes or something is moving.
##
## Called by the Ui root: banner(kind, data), toast(text), reset(), tick(dt), pause_hit(pos).

const ROW1 := 26.0             # centre of the top row below ui.my
const ROW2 := 60.0             # centre of the line under it
const HP_W := 184.0
const HP_H := 14.0             # a thin bar
const BAR_LINE := 2.5
const ROUND_FS := 30           # the round's number
const LOW_HP := 0.3
const CLOCK_RED := 10          # seconds left from which the clock is red and jumps
const CLOCK_POP := 0.18
const CLOCK_GAP := 32.0        # between the clock and the middle of the pause mark
const STAGE_POP := 1.8         # "스테이지 N" lands this big at a stage start ...
const STAGE_HELD := 1.4        # ... is held at this size for a moment, then settles to 1
const STAGE_GAP := 24.0        # ... and stays this far from the HP number and the pause mark while it is big
const BIG_WORD := 50           # a boss's name, 클리어 (lettered; row 2, inside the strip)
const NOTE_TIME := 2.4
const BACK_FADE := 16.0        # the strip's ground thins out over this many px below its lower edge
const TOAST_TIME := 1.4
const EDGE := 6                # paper edge that keeps the HUD's words off whatever is drawn under them
const HALO := 3.0              # ... and the paper rim round its bars and the pause mark: the HUD floats over the
                               # field, so it must read on anything — a body, a backdrop, a black impact frame

var ui: Ui
var _dirty_layout: bool = true
var _bg: Color = Pal.LIGHT              # the ground's colour under the strip (RoundShow.ground())

# layout
var _x0: float = 32.0
var _x1: float = 688.0
var _y1: float = 40.0
var _y2: float = 84.0
var _mid: Vector2 = Vector2(360.0, 80.0)      # where a big word lands: the middle of row 2

# values on screen (redraw when they change)
var _hp: int = -1
var _hp_frac: float = 1.0
var _hp_text: String = ""
var _hp_w: float = 0.0
var _shield_frac: float = 0.0
var _stage: int = -1
var _stage_text: String = UiKit.ROUND_WORD    # "라운드 7": the label as words (RoundShow reads the HUD's word for a round from it; never empty)
var _num_text: String = ""                    # its number alone, as drawn
var _stage_w: float = 0.0
var _word_w: float = 0.0                      # width of the small "라운드" in front of the number
var _clock: int = -1                          # seconds the round has left, as written (-1 = no fight is on: no clock)
var _clock_text: String = ""
var _clock_w: float = 0.0
var _clock_pop: float = -1.0                  # the last seconds jump as they fall
var _boss_frac: float = -1.0
var _boss_name: String = ""
var _boss_w: float = 0.0
var _seek_champ: bool = false                 # a boss-slot stage is on: its champion gets the bar
var _champ: Enemy = null
var _champ_look_at: float = 0.0

# the hero was hit: the lost part of the bar stays red for a moment, then is gone
var _hit_t: float = -1.0
var _hit_from: float = 0.0
var _label_tick: float = -1.0                 # the stage label ticks when the big number lands in it

# the big word of the moment (in the strip)
var _big_kind: StringName = &""
var _big_text: String = ""
var _big_size: int = BIG_WORD
var _big_w: float = 0.0
var _big_t: float = 0.0
var _big_hold: float = 0.6
var _last_big_stage: int = -1

# the line under the top row
var _notes: Array[Dictionary] = []            # waiting: {"name", "hint", "danger"}
var _note_on: bool = false
var _note_t: float = 0.0
var _note_name: String = ""
var _note_hint: String = ""
var _note_name_w: float = 0.0
var _note_hint_w: float = 0.0
var _note_danger: bool = false

var _toast: String = ""
var _toast_w: float = 0.0
var _toast_t: float = -1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func reset() -> void:
	_big_kind = &""
	_last_big_stage = -1
	_notes.clear()
	_end_note()
	_toast_t = -1.0
	_hit_t = -1.0
	_label_tick = -1.0
	_hp = -1
	_stage = -1
	_clock = -1
	_clock_pop = -1.0
	_boss_frac = -1.0
	_seek_champ = false
	_champ = null
	queue_redraw()


func _layout() -> void:
	_dirty_layout = false
	var cv := ui.size
	# the strip spans the stage: the whole screen, except on a window wider than the arena can be
	var side := maxf(maxf(UiKit.MARGIN, ui.inset_side + 12.0), (cv.x - Cfg.STAGE.size.x * Cfg.ZOOM) * 0.5 + UiKit.MARGIN)
	_x0 = side
	_x1 = cv.x - side
	_y1 = ui.my + ROW1
	_y2 = ui.my + ROW2
	_mid = Vector2(cv.x * 0.5, _y2 + 6.0)
	_word_w = UiKit.tw(UiKit.ROUND_WORD, UiKit.T_CAP, false)
	queue_redraw()


## The pause button's touch target.
func pause_hit(pos: Vector2) -> bool:
	var c := Vector2(_x1 - 22.0, _y1)
	return absf(pos.x - c.x) <= UiKit.TOUCH * 0.5 + 10.0 and absf(pos.y - c.y) <= UiKit.TOUCH * 0.5 + 10.0


## Where the round's number sits in the strip (logical canvas px, its centre): a round's opening
## number lands here. Call tick_stage_label() when it does — the label answers with a small tick.
func stage_label_pos() -> Vector2:
	if _dirty_layout and ui != null:
		_layout()
	return Vector2((_x0 + _x1) * 0.5 + (_word_w + 10.0) * 0.5, _y1)


func tick_stage_label() -> void:
	_label_tick = 0.0
	queue_redraw()


## The same, under the name the round's show calls.
func stage_label_tick() -> void:
	tick_stage_label()


## Whose HP the boss row shows: the body the Director names for this stage (its `boss_ref`, or the
## `champ_ref` of a boss-slot formation, where the Director has them), else whatever the world flags
## as a boss, else — on a boss-slot stage — the formation's champion (`Enemy.is_champ`).
func _boss_body() -> Enemy:
	var b: Enemy = null
	if G.dir != null:
		b = _alive(G.dir.get(&"boss_ref"))
		if b == null:
			b = _alive(G.dir.get(&"champ_ref"))
	if b == null and G.world != null:
		b = G.world.boss()
	if b == null and _seek_champ:
		b = _alive(_champ)
		if b == null and G.world != null and G.rt >= _champ_look_at:
			# not found yet (or it fell): look again a few times a second, never every frame
			_champ_look_at = G.rt + 0.2
			_champ = null
			for e in G.world.enemies:
				if not e.dead and e.get(&"is_champ") == true:
					_champ = e
					b = e
					break
	return b


static func _alive(v: Variant) -> Enemy:
	if typeof(v) != TYPE_OBJECT or not is_instance_valid(v):
		return null
	var e := v as Enemy
	return e if e != null and not e.dead else null


# --- the Director's notices ---------------------------------------------------------------------------------

func banner(kind: StringName, data: Dictionary) -> void:
	match kind:
		&"stage":
			var n := int(data.get("stage", 0))
			if n == _last_big_stage:
				return                      # stage 1 announces itself twice (warm-up, then the real start)
			_last_big_stage = n
			_seek_champ = false
			_champ = null
			_big(kind, "스테이지 %d" % maxi(1, n), UiKit.T_BODY, 0.45)
		&"boss":
			_last_big_stage = int(data.get("stage", 0))
			_seek_champ = true
			_champ = null
			_champ_look_at = 0.0
			_big(kind, String(data.get("name", "")), BIG_WORD, 0.7)
		&"clear":
			_seek_champ = false
			_champ = null
			_big(kind, "클리어", BIG_WORD, 0.6)
		&"over":
			_drop_warnings()
		&"new_enemy":
			_notes.append({"name": String(data.get("name", "")), "hint": String(data.get("hint", "")), "danger": false})
		&"late":
			_notes.push_front({"name": "%d초 남음" % int(Director.LIMIT_NOTE), "hint": "다 못 잡으면 끝납니다", "danger": true})
		&"land":
			if bool(data.get("open", false)):
				_big(kind, "%s %s" % [data.name, data.hint], BIG_WORD, 1.2)      # (gone before the next leader's hair is there)
			else:
				_notes.append({"name": "%s까지" % data.name, "hint": String(data.hint), "danger": false})
		&"frenzy":
			_notes.push_front({"name": "광란", "hint": "적이 사나워집니다", "danger": true})


## The round is over: what was still to be said about its clock is not true any more.
func _drop_warnings() -> void:
	for i in range(_notes.size() - 1, -1, -1):
		if _notes[i].danger:
			_notes.remove_at(i)
	if _note_on and _note_danger:
		_end_note()
		queue_redraw()


func toast(text: String) -> void:
	_toast = text
	_toast_w = UiKit.tw(text, UiKit.T_BODY, false)
	_toast_t = 0.0
	queue_redraw()


func _big(kind: StringName, text: String, size_px: int, hold: float) -> void:
	if text == "":
		return
	_big_kind = kind
	_big_text = text
	_big_size = UiKit.sign_fit(text, size_px, (_x1 - _x0) - 16.0, UiKit.T_CAP)
	_big_w = UiKit.sign_w(text, _big_size)
	_big_t = 0.0
	_big_hold = hold
	queue_redraw()


func _start_note(n: Dictionary) -> void:
	_note_on = true
	_note_t = 0.0
	_note_name = n.name
	_note_hint = n.hint
	_note_danger = n.danger
	_note_name_w = UiKit.tw(_note_name, UiKit.T_CAP, false)
	_note_hint_w = UiKit.tw(_note_hint, UiKit.T_CAP, false)


func _end_note() -> void:
	_note_on = false


# --- frame --------------------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	if _dirty_layout:
		_layout()
	var redraw := false
	var bg := Pal.LIGHT
	if G.dir != null and G.dir.round_show != null:
		bg = G.dir.round_show.ground()
	if bg != _bg:
		_bg = bg
		redraw = true
	var p := G.player
	if p != null:
		var hp_now := maxi(0, mini(int(ceil(p.hp)), int(round(p.max_hp))))      # (a full bar reads as on the stat sheet)
		var frac := clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0)
		if hp_now != _hp or absf(frac - _hp_frac) > 0.002:
			if _hp >= 0 and frac < _hp_frac - 0.002:
				if _hit_t < 0.0:
					_hit_from = _hp_frac
				_hit_t = 0.0
			if hp_now != _hp:
				_hp_text = str(hp_now)
				_hp_w = UiKit.tw(_hp_text, UiKit.T_BODY, false)
			_hp = hp_now
			_hp_frac = frac
			redraw = true
		var sh := clampf(p.shield / maxf(p.max_hp, 1.0), 0.0, 1.0)
		if absf(sh - _shield_frac) > 0.002:
			_shield_frac = sh
			redraw = true
	var st := G.dir.shown_stage() if G.dir != null else 0
	if st != _stage:
		_stage = st
		_num_text = str(maxi(1, st))
		_stage_text = "%s %s" % [UiKit.ROUND_WORD, _num_text]
		_stage_w = UiKit.tw(_num_text, ROUND_FS, false)
		_word_w = UiKit.tw(UiKit.ROUND_WORD, UiKit.T_CAP, false)
		redraw = true
	var left := -1
	if G.dir != null and (G.dir.phase == Director.Phase.FIGHT or G.dir.phase == Director.Phase.DEAD and G.dir.timed_out):
		left = int(ceilf(G.dir.time_left()))
	if left != _clock:
		_clock = left
		redraw = true
		if left >= 0:
			_clock_text = "%d:%02d" % [left / 60, left % 60]
			_clock_w = UiKit.tw(_clock_text, UiKit.T_BODY, false)
			if left <= CLOCK_RED:
				_clock_pop = 0.0
	if _clock_pop >= 0.0:
		_clock_pop += dt
		if _clock_pop > CLOCK_POP:
			_clock_pop = -1.0
		redraw = true
	var b := _boss_body()
	var bf := -1.0
	# the bar waits for the fight: while a round is opening, the boss's name is the start beat's to show
	# (its own big word, or the round's show), so it is never on the screen twice
	if b != null and G.dir != null and G.dir.phase == Director.Phase.INTRO:
		b = null
	if b != null:
		bf = clampf(b.hp / maxf(b.max_hp, 1.0), 0.0, 1.0)
		if b.title != _boss_name:
			_boss_name = b.title
			_boss_w = UiKit.tw(_boss_name, UiKit.T_CAP, false)
	if absf(bf - _boss_frac) > 0.001:
		_boss_frac = bf
		redraw = true
	if _hit_t >= 0.0:
		_hit_t += dt
		if _hit_t > 0.4:
			_hit_t = -1.0
		redraw = true
	if _label_tick >= 0.0:
		_label_tick += dt
		if _label_tick > 0.16:
			_label_tick = -1.0
		redraw = true
	if _big_kind != &"":
		_big_t += dt
		if _big_t >= 0.12 + _big_hold + 0.18:
			_big_kind = &""
		redraw = true
	if ui != null and ui.screen != null:
		pass                            # (a page lies over the fight: what is said there waits until it can be read)
	elif _note_on:
		_note_t += dt
		if _note_t > NOTE_TIME:
			_end_note()
		redraw = true
	elif not _notes.is_empty() and (_boss_frac < 0.0 or bool(_notes[0].danger)) and (_big_kind == &"" or _big_kind == &"stage"):
		_start_note(_notes.pop_front())
		redraw = true
	if _toast_t >= 0.0:
		_toast_t += dt
		if _toast_t > TOAST_TIME:
			_toast_t = -1.0
		redraw = true
	if redraw:
		queue_redraw()


func _draw() -> void:
	if ui == null:
		return
	_draw_back()
	_draw_hp()
	_draw_stage()
	_draw_clock()
	_draw_pause()
	match _row2():
		&"boss":
			if _big_kind != &"boss":
				_draw_boss()            # the row appears when the big name has flown into it
		&"note":
			_draw_note()
	if _toast_t >= 0.0:
		_draw_toast()
	if _big_kind != &"" and _big_kind != &"stage":
		_draw_big()


## Who has the second row: a leader, for as long as he lives, or a note. A warning takes it from him while it is said.
func _row2() -> StringName:
	if _boss_frac >= 0.0 and not (_note_on and _note_danger):
		return &"boss"
	return &"note" if _note_on else &""


## The strip's own ground. The playfield keeps formations and standing heads out of the strip, but a
## body that walks in from the top edge, one that is thrown up, a tall boss at the top wall and the
## effects of a fight up there would otherwise be drawn across the HP bar and the round's number. The
## strip is painted in the ground's colour (solid down to the top line, then thinning out over
## BACK_FADE px), so whatever is up there comes out from under its edge and the HUD stays readable.
func _draw_back() -> void:
	var cv := ui.size
	var x0 := maxf(0.0, (cv.x - Cfg.STAGE.size.x * Cfg.ZOOM) * 0.5)
	var x1 := cv.x - x0
	var y0 := ui.inset_top + Cfg.HUD_TOP        # the top line: both rows are above it
	var y1 := y0 + BACK_FADE
	draw_rect(Rect2(x0, 0.0, x1 - x0, y0), _bg)
	var clear := Color(_bg.r, _bg.g, _bg.b, 0.0)
	draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]),
			PackedColorArray([_bg, _bg, clear, clear]))


func _draw_hp() -> void:
	var low := _hp_frac <= LOW_HP
	var col := Pal.HURT if low else UiKit.INK
	var x := _x0
	# a hit rattles the bar for a few frames
	if _hit_t >= 0.0 and _hit_t < 0.12:
		x += sin(_hit_t * 110.0) * 4.0 * (1.0 - _hit_t / 0.12)
	var r := Rect2(x, _y1 - HP_H * 0.5, HP_W, HP_H)
	var rad := HP_H * 0.5
	Ink.rrect(self, r.grow(HALO), rad + HALO, UiKit.PAPER)
	UiKit.box(self, r, UiKit.PAPER, col, BAR_LINE, rad, 1)
	var inner := r.grow(-BAR_LINE)
	if _hit_t >= 0.0:
		# what was just lost: red, then it drains away
		var k := 1.0 - UiKit.leave(UiKit.prog(_hit_t, 0.14, 0.24))
		var lost := inner.size.x * lerpf(_hp_frac, _hit_from, k)
		if lost > inner.size.y:
			UiKit.mark(self, Rect2(inner.position, Vector2(lost, inner.size.y)), Pal.HURT)
	var fw := inner.size.x * _hp_frac
	if fw > 0.5:
		UiKit.mark(self, Rect2(inner.position, Vector2(maxf(fw, inner.size.y), inner.size.y)), col)
	if _shield_frac > 0.0:
		UiKit.mark(self, Rect2(x, r.position.y - 8.0, maxf(HP_W * _shield_frac, 5.0), 5.0), UiKit.GREY)
	UiKit.text_edge(self, x + HP_W + 12.0, _y1 - UiKit.T_BODY * 0.5, _hp_text, UiKit.T_BODY, col, EDGE, false)


## The round: a small grey word and the number. A round opening (the &"stage" notice) lands it big for
## a moment; tick_stage_label() gives it a small tick.
func _draw_stage() -> void:
	var cx := (_x0 + _x1) * 0.5
	var s := 1.0
	if _big_kind == &"stage":
		# a round opens: the label itself lands big, holds, settles — nothing is written over the fight
		var quit := UiKit.prog(_big_t, 0.12 + _big_hold, 0.18)
		s = lerpf(STAGE_POP, STAGE_HELD, UiKit.pop(UiKit.prog(_big_t, 0.0, 0.12)))
		if quit > 0.0:
			s = lerpf(STAGE_HELD, 1.0, UiKit.out(quit))
	elif _label_tick >= 0.0:
		s = 1.0 + 0.22 * (1.0 - UiKit.out(_label_tick / 0.16))
	var total := _word_w + 10.0 + _stage_w
	if s > 1.0:
		# landing big it never touches the HP number: it slides right for as long as it is that wide
		cx = maxf(cx, _x0 + HP_W + 12.0 + _hp_w + 24.0 + total * 0.5 * s)
	# it grows downward, into the empty row under it
	draw_set_transform(Vector2(cx, _y1 + (s - 1.0) * 12.0), 0.0, Vector2(s, s))
	UiKit.text_edge(self, -total * 0.5, -UiKit.T_CAP * 0.5 + 2.0, UiKit.ROUND_WORD, UiKit.T_CAP, UiKit.GREY, EDGE, false)
	UiKit.text_edge(self, -total * 0.5 + _word_w + 10.0, -ROUND_FS * 0.5, _num_text, ROUND_FS, UiKit.INK, EDGE, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The time that is left stands beside the pause mark. It is written once a second, and nothing of it moves until the end is near.
func _draw_clock() -> void:
	if _clock < 0:
		return
	var red := _clock <= CLOCK_RED
	var col := Pal.HURT if red else (UiKit.INK if _clock <= int(Director.LIMIT_NOTE) else UiKit.GREY)
	var right := _x1 - 20.0 - CLOCK_GAP
	var s := 1.0
	if _clock_pop >= 0.0:
		s = 1.0 + 0.3 * (1.0 - UiKit.out(_clock_pop / CLOCK_POP))
	draw_set_transform(Vector2(right - _clock_w * 0.5, _y1), 0.0, Vector2(s, s))
	UiKit.text_edge(self, -_clock_w * 0.5, -UiKit.T_BODY * 0.5, _clock_text, UiKit.T_BODY, col, EDGE, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_pause() -> void:
	var c := Vector2(_x1 - 20.0, _y1)
	Ink.rrect(self, Rect2(c.x - 11.0, c.y - 13.0, 22.0, 26.0).grow(HALO), 6.0, UiKit.PAPER)
	Ink.rrect(self, Rect2(c.x - 10.0, c.y - 12.0, 7.0, 24.0), 3.5, UiKit.INK)
	Ink.rrect(self, Rect2(c.x + 3.0, c.y - 12.0, 7.0, 24.0), 3.5, UiKit.INK)


func _draw_boss() -> void:
	var top := _y2 - UiKit.T_CAP * 0.5
	UiKit.text_edge(self, _x0, top, _boss_name, UiKit.T_CAP, UiKit.INK, EDGE, false)
	var bx := _x0 + _boss_w + 14.0
	var r := Rect2(bx, _y2 - 5.0, _x1 - bx, 10.0)
	Ink.rrect(self, r.grow(HALO), 5.0 + HALO, UiKit.PAPER)
	UiKit.bar(self, r, _boss_frac, UiKit.INK, 2.0)


func _draw_note() -> void:
	# slides in from the left, sits, and is gone — no fade
	var enter := UiKit.out(UiKit.prog(_note_t, 0.0, 0.12))
	var quit := UiKit.leave(UiKit.prog(_note_t, NOTE_TIME - 0.1, 0.1))
	var alpha := enter * (1.0 - quit)
	var gap := 12.0
	var total := _note_name_w + gap + _note_hint_w
	var x := (_x0 + _x1) * 0.5 - total * 0.5 - 20.0 * (1.0 - enter)
	var top := _y2 - UiKit.T_CAP * 0.5
	var col := Pal.DANGER if _note_danger else UiKit.INK
	UiKit.text_edge(self, x, top, _note_name, UiKit.T_CAP, UiKit.a(col, alpha), 6, false)
	x += _note_name_w + gap
	UiKit.text_edge(self, x, top, _note_hint, UiKit.T_CAP, UiKit.a(col if _note_danger else UiKit.GREY, alpha), 6, false)


func _draw_toast() -> void:
	var enter := UiKit.pop(UiKit.prog(_toast_t, 0.0, 0.1))
	var quit := UiKit.prog(_toast_t, TOAST_TIME - 0.08, 0.08)
	var s := (0.8 + 0.2 * enter) * (1.0 - 0.1 * quit)
	var at := Vector2(ui.size.x * 0.5, ui.size.y - Cfg.ctrl_zone(ui.ctrl_scale) - ui.inset_bottom - 40.0)
	draw_set_transform(at, 0.0, Vector2(s, s))
	UiKit.text_edge(self, 0.0, -UiKit.T_BODY * 0.5, _toast, UiKit.T_BODY, UiKit.a(UiKit.INK, 1.0 - quit), 8, false, UiKit.C, _toast_w)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A boss's name or 클리어 lands in row 2 (inside the HUD strip), holds, and leaves: a boss's name
## shrinks into the label of its bar, 클리어 pops away. (A stage start is drawn by _draw_stage.)
func _draw_big() -> void:
	var t_in := 0.12
	var t_out := t_in + _big_hold
	var enter := UiKit.prog(_big_t, 0.0, t_in)
	var quit := UiKit.prog(_big_t, t_out, 0.18)
	var s := lerpf(1.5, 1.0, UiKit.pop(enter))
	var at := _mid
	var alpha := 1.0
	if quit > 0.0:
		var q := UiKit.leave(quit)
		match _big_kind:
			&"boss" when _boss_frac >= 0.0:
				at = _mid.lerp(Vector2(_x0 + _boss_w * 0.5, _y2), q)
				s = lerpf(1.0, float(UiKit.T_CAP) / float(_big_size), q)
			_:
				s = 1.0 + 0.25 * q
				alpha = 1.0 - q
	draw_set_transform(at, 0.0, Vector2(s, s))
	var o := Vector2(-_big_w * 0.5, float(_big_size) * (UiKit.BASE - 0.5))
	draw_string_outline(G.font_sign, o, _big_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _big_size, 10, UiKit.a(UiKit.PAPER, alpha))
	draw_string(G.font_sign, o, _big_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _big_size, UiKit.a(UiKit.INK, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
