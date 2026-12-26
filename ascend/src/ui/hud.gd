extends Control
## HUD while fighting. It shows what the player needs and nothing else:
##   top left    the hero's HP — one outlined bar and a number
##   top centre  "스테이지 N"
##   top right   pause (two bars; an 88 px touch target)
##   under it    ONE line: a boss's name and thin bar, or — for about two seconds — a new enemy
##               kind's name and how to beat it
##   on the court, for a moment: the stage number / the boss's name at a stage start, 클리어 at its end
##   above the control strip: a one-line toast
## No combo counter, buff chips, wave ticker or mini-map: banner kinds this HUD has no use for are
## ignored. It redraws only when a shown value changes or something is moving.
##
## Called by the Ui root: banner(kind, data), toast(text), reset(), tick(dt), pause_hit(pos).

const ROW1 := 26.0             # centre of the top row below ui.my
const ROW2 := 60.0             # centre of the line under it
const HP_W := 168.0
const HP_H := 20.0
const LOW_HP := 0.3
const BIG_STAGE := 220         # the stage number at a stage start
const BIG_WORD := 96           # a boss's name, 클리어
const NOTE_TIME := 2.4
const TOAST_TIME := 1.4
const EDGE := 6                # paper edge that keeps the HUD's words off whatever is drawn under them

var ui: Ui
var _dirty_layout: bool = true

# layout
var _x0: float = 32.0
var _x1: float = 688.0
var _y1: float = 40.0
var _y2: float = 84.0
var _mid: Vector2 = Vector2(360.0, 600.0)     # centre of the court on the canvas

# values on screen (redraw when they change)
var _hp: int = -1
var _hp_frac: float = 1.0
var _hp_text: String = ""
var _shield_frac: float = 0.0
var _stage: int = -1
var _stage_text: String = ""
var _stage_w: float = 0.0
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

# the big word on the court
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
	_boss_frac = -1.0
	_seek_champ = false
	_champ = null
	queue_redraw()


func _layout() -> void:
	_dirty_layout = false
	var cv := ui.size
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_x0 = col.x
	_x1 = col.x + col.y
	_y1 = ui.my + ROW1
	_y2 = ui.my + ROW2
	_mid = Vector2(cv.x * 0.5, Cfg.HUD_TOP + (cv.y - Cfg.HUD_TOP - Cfg.CTRL_ZONE) * 0.5)
	queue_redraw()


## The pause button's touch target.
func pause_hit(pos: Vector2) -> bool:
	var c := Vector2(_x1 - 22.0, _y1)
	return absf(pos.x - c.x) <= UiKit.TOUCH * 0.5 + 10.0 and absf(pos.y - c.y) <= UiKit.TOUCH * 0.5 + 10.0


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
			_big(kind, str(n), BIG_STAGE, 0.5)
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
		&"new_enemy":
			_notes.append({"name": String(data.get("name", "")), "hint": String(data.get("hint", "")), "danger": false})
		&"frenzy":
			_notes.append({"name": "광란", "hint": "적이 사나워진다", "danger": true})


func toast(text: String) -> void:
	_toast = text
	_toast_w = UiKit.tw(text, UiKit.T_BODY, true)
	_toast_t = 0.0
	queue_redraw()


func _big(kind: StringName, text: String, size_px: int, hold: float) -> void:
	if text == "":
		return
	_big_kind = kind
	_big_text = text
	_big_size = UiKit.fit(text, size_px, (_x1 - _x0) - 16.0, true, UiKit.T_HEAD)
	_big_w = UiKit.tw(text, _big_size, true)
	_big_t = 0.0
	_big_hold = hold
	queue_redraw()


func _start_note(n: Dictionary) -> void:
	_note_on = true
	_note_t = 0.0
	_note_name = n.name
	_note_hint = n.hint
	_note_danger = n.danger
	_note_name_w = UiKit.tw(_note_name, UiKit.T_CAP, true)
	_note_hint_w = UiKit.tw(_note_hint, UiKit.T_CAP, false)


func _end_note() -> void:
	_note_on = false


# --- frame --------------------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	if _dirty_layout:
		_layout()
	var redraw := false
	var p := G.player
	if p != null:
		var hp_now := maxi(0, int(ceil(p.hp)))
		var frac := clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0)
		if hp_now != _hp or absf(frac - _hp_frac) > 0.002:
			if _hp >= 0 and frac < _hp_frac - 0.002:
				if _hit_t < 0.0:
					_hit_from = _hp_frac
				_hit_t = 0.0
			if hp_now != _hp:
				_hp_text = str(hp_now)
			_hp = hp_now
			_hp_frac = frac
			redraw = true
		var sh := clampf(p.shield / maxf(p.max_hp, 1.0), 0.0, 1.0)
		if absf(sh - _shield_frac) > 0.002:
			_shield_frac = sh
			redraw = true
	var st := G.dir.stage if G.dir != null else 0
	if st != _stage:
		_stage = st
		_stage_text = "스테이지 %d" % maxi(1, st)
		_stage_w = UiKit.tw(_stage_text, UiKit.T_BODY, true)
		redraw = true
	var b := _boss_body()
	var bf := -1.0
	if b != null:
		bf = clampf(b.hp / maxf(b.max_hp, 1.0), 0.0, 1.0)
		if b.title != _boss_name:
			_boss_name = b.title
			_boss_w = UiKit.tw(_boss_name, UiKit.T_CAP, true)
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
			if _big_kind == &"stage":
				_label_tick = 0.0           # the number has landed in the label
			_big_kind = &""
		redraw = true
	if _note_on:
		_note_t += dt
		if _note_t > NOTE_TIME:
			_end_note()
		redraw = true
	elif not _notes.is_empty() and _boss_frac < 0.0:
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
	_draw_hp()
	_draw_stage()
	_draw_pause()
	if _boss_frac >= 0.0:
		if _big_kind != &"boss":
			_draw_boss()                # the row appears when the big name has flown into it
	elif _note_on:
		_draw_note()
	if _toast_t >= 0.0:
		_draw_toast()
	if _big_kind != &"":
		_draw_big()


func _draw_hp() -> void:
	var low := _hp_frac <= LOW_HP
	var col := Pal.HURT if low else UiKit.INK
	var x := _x0
	# a hit rattles the bar for a few frames
	if _hit_t >= 0.0 and _hit_t < 0.12:
		x += sin(_hit_t * 110.0) * 4.0 * (1.0 - _hit_t / 0.12)
	var r := Rect2(x, _y1 - HP_H * 0.5, HP_W, HP_H)
	UiKit.fill(self, r, UiKit.PAPER)
	if _hit_t >= 0.0:
		# what was just lost: red, then it drains away
		var k := 1.0 - UiKit.leave(UiKit.prog(_hit_t, 0.14, 0.24))
		var inner := r.grow(-UiKit.LINE)
		var lost0 := inner.size.x * _hp_frac
		var lost1 := inner.size.x * lerpf(_hp_frac, _hit_from, k)
		UiKit.fill(self, Rect2(inner.position.x + lost0, inner.position.y, lost1 - lost0, inner.size.y), Pal.HURT)
	UiKit.bar(self, r, _hp_frac, col)
	if _shield_frac > 0.0:
		UiKit.fill(self, Rect2(x, r.position.y - 7.0, HP_W * _shield_frac, 4.0), Pal.SHIELD)
	UiKit.text_edge(self, x + HP_W + 12.0, _y1 - UiKit.T_BODY * 0.5, _hp_text, UiKit.T_BODY, col, EDGE)


func _draw_stage() -> void:
	var cx := (_x0 + _x1) * 0.5
	if _label_tick >= 0.0:
		var s := 1.0 + 0.22 * (1.0 - UiKit.out(_label_tick / 0.16))
		draw_set_transform(Vector2(cx, _y1), 0.0, Vector2(s, s))
		UiKit.text_edge(self, 0.0, -UiKit.T_BODY * 0.5, _stage_text, UiKit.T_BODY, UiKit.INK, EDGE, true, UiKit.C, _stage_w)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		UiKit.text_edge(self, cx, _y1 - UiKit.T_BODY * 0.5, _stage_text, UiKit.T_BODY, UiKit.INK, EDGE, true, UiKit.C, _stage_w)


func _draw_pause() -> void:
	var c := Vector2(_x1 - 22.0, _y1)
	UiKit.fill(self, Rect2(c.x - 14.0, c.y - 16.0, 28.0, 32.0), UiKit.PAPER)
	UiKit.fill(self, Rect2(c.x - 11.0, c.y - 13.0, 7.0, 26.0), UiKit.INK)
	UiKit.fill(self, Rect2(c.x + 4.0, c.y - 13.0, 7.0, 26.0), UiKit.INK)


func _draw_boss() -> void:
	var top := _y2 - UiKit.T_CAP * 0.5
	UiKit.text_edge(self, _x0, top, _boss_name, UiKit.T_CAP, UiKit.INK, EDGE)
	var bx := _x0 + _boss_w + 14.0
	var r := Rect2(bx, _y2 - 7.0, _x1 - bx, 14.0)
	UiKit.fill(self, r, UiKit.PAPER)
	UiKit.bar(self, r, _boss_frac, UiKit.INK)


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
	UiKit.text_edge(self, x, top, _note_name, UiKit.T_CAP, UiKit.a(col, alpha), 6, true)
	x += _note_name_w + gap
	UiKit.text_edge(self, x, top, _note_hint, UiKit.T_CAP, UiKit.a(col, alpha), 6, false)


func _draw_toast() -> void:
	var enter := UiKit.pop(UiKit.prog(_toast_t, 0.0, 0.1))
	var quit := UiKit.prog(_toast_t, TOAST_TIME - 0.08, 0.08)
	var s := (0.8 + 0.2 * enter) * (1.0 - 0.1 * quit)
	var at := Vector2(ui.size.x * 0.5, ui.size.y - Cfg.CTRL_ZONE - ui.inset_bottom - 40.0)
	draw_set_transform(at, 0.0, Vector2(s, s))
	UiKit.text_edge(self, 0.0, -UiKit.T_BODY * 0.5, _toast, UiKit.T_BODY, UiKit.a(UiKit.INK, 1.0 - quit), 8, true, UiKit.C, _toast_w)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The stage number (or a boss's name, or 클리어) lands on the court's midline, holds, and leaves:
## the number flies up into the "스테이지 N" label, a boss's name into its bar's row, 클리어 pops away.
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
			&"stage":
				at = _mid.lerp(Vector2((_x0 + _x1) * 0.5, _y1), q)
				s = lerpf(1.0, float(UiKit.T_BODY) / float(_big_size), q)
			&"boss" when _boss_frac >= 0.0:
				at = _mid.lerp(Vector2(_x0 + _boss_w * 0.5, _y2), q)
				s = lerpf(1.0, float(UiKit.T_CAP) / float(_big_size), q)
			_:
				s = 1.0 + 0.25 * q
				alpha = 1.0 - q
	draw_set_transform(at, 0.0, Vector2(s, s))
	UiKit.text_edge(self, 0.0, -float(_big_size) * 0.5, _big_text, _big_size, UiKit.a(UiKit.INK, alpha), 16, true, UiKit.C, _big_w)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
