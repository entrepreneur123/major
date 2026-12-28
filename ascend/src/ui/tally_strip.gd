class_name TallyStrip
extends Control
## The round's damage, by itself, as soon as the round is won: how much it was and what did most of it. It comes in
## between the hero's mark and the buttons, stays through the next round's face-off and leaves when the fight begins
## (or when the cards open: their page has a way to the same report).
##
##     ╭───────────────────────────────────────────────╮
##     │ 딜량       [pic] 38%  [pic] 28%  [pic] 14%  …  │
##     │ 12,345          ━━━━       ━━━       ━━        │
##     ╰───────────────────────────────────────────────╯
##
## A short tap on it opens the page (TallyPage). A finger that stays or moves is the walking thumb: it is handed to
## the pad as if the strip were not there. It is never on the hero: while he stands where it wants to be, it is away.
## It counts real seconds, and only while no page is open.

const H := 80.0
const MOST := 4                       # sources
const IN := 0.16
const OUT := 0.1
const LEAD := 0.3                     # the last blow and the clear mark first
const GROW := 0.3                     # its bars
const HOLD := 0.16                    # a finger down longer than this walks ...
const SLIDE := 14.0                   # ... and so does one that went this far
const TILE := 54.0

var ui: Ui
var _rows: Array[TallyRows.Row] = []
var _sum: String = ""
var _ph: int = -1
var _t: float = 0.0
var _on: bool = false                 # it wants to be seen
var _k: float = 0.0                   # 0 away .. 1 here
var _rect := Rect2()
var _cell: float = 0.0
var _left: float = 0.0
var _finger: int = -1                 # the finger that went down on it and has not said yet what it is
var _from := Vector2.ZERO
var _held: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func tick(dt: float) -> void:
	var ph := G.dir.phase if G.dir != null else Director.Phase.IDLE
	if ph != _ph:
		if ph == Director.Phase.CLEAR:
			_show()
		elif ph != Director.Phase.INTRO:
			_on = false
			if ph == Director.Phase.AUGMENT or ph == Director.Phase.IDLE:
				_k = 0.0
		_ph = ph
	if not visible:
		return
	_t += dt
	if _finger >= 0:
		_held += dt
		if _held > HOLD:
			_walk()
	var want := 1.0 if _on and _t >= LEAD and not _hero_in() else 0.0
	var was := _k
	_k = move_toward(_k, want, dt / (IN if want > _k else OUT))
	if _k != was or _t < LEAD + IN + GROW + 0.4 or Brush.missed:
		queue_redraw()
	if _k <= 0.0 and not _on:
		visible = false
		_walk()                          # (a thumb that came down in its last moment)


func _show() -> void:
	_rows = TallyRows.most(TallyRows.of(Tally.of_round()), MOST)
	_on = not _rows.is_empty()
	if not _on:
		return
	_sum = TallyRows.num(Tally.total(Tally.of_round()))
	_t = 0.0
	_k = 0.0
	visible = true
	place()


## The cards are on the table: it is gone.
func drop() -> void:
	_on = false
	_k = 0.0
	visible = false


func place() -> void:
	if not visible:
		return
	var col := UiKit.column(ui.size.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var bottom := ui.size.y - Cfg.ctrl_zone(ui.ctrl_scale) - ui.inset_bottom + 4.0 - 6.0 * ui.ctrl_scale      # (clear of an awakened button's rings)
	_left = maxf(UiKit.tw(_sum, UiKit.T_BTN, false), 60.0) + 48.0
	_cell = minf((col.y - _left - 8.0) / float(MOST), 150.0)
	var w := _left + _cell * float(_rows.size()) + 8.0
	_rect = Rect2(col.x + (col.y - w) * 0.5, bottom - H, w, H)


## Does he stand where it is (or would be)?
func _hero_in() -> bool:
	var p := G.player
	if p == null:
		return false
	var feet := Cfg.to_canvas(p.position)
	return _rect.grow(6.0).intersects(Rect2(feet.x - 50.0 * Cfg.ZOOM, feet.y - (110.0 + p.z) * Cfg.ZOOM, 100.0 * Cfg.ZOOM, 110.0 * Cfg.ZOOM))


# --- touch --------------------------------------------------------------------------------------------------------

## True = it keeps the touch (for now).
func touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if pressed:
		if not visible or not _on or _k < 0.9 or _finger >= 0 or not _rect.grow(2.0).has_point(pos):
			return false
		_finger = index
		_from = pos
		_held = 0.0
		return true
	if index != _finger:
		return false
	_finger = -1
	Sfx.play(&"ui_tap", 0.6)
	TallyPage.open(ui)
	return true


func holds(index: int) -> bool:
	return index >= 0 and index == _finger


func drag(index: int, pos: Vector2) -> bool:
	if index != _finger:
		return false
	if pos.distance_to(_from) > SLIDE:
		_walk()
		return false
	return true


## It was the thumb after all: the pad gets it, from where it went down.
func _walk() -> void:
	var i := _finger
	_finger = -1
	if i >= 0 and ui.pad != null and ui.pad.visible:
		ui.pad.call("touch", i, _from, true)


func let_go() -> void:
	_finger = -1


# --- drawing ------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if _k <= 0.0 or _rows.is_empty():
		return
	var e := UiKit.pop(_k) if _on else UiKit.out(_k)
	var r := Rect2(_rect.position + Vector2(-(_rect.end.x + 20.0) * (1.0 - e), 0.0), _rect.size)
	UiKit.panel(self, r)
	UiKit.text(self, r.position.x + 24.0, r.position.y + 10.0, "딜량", UiKit.T_CAP, UiKit.GREY, false)
	UiKit.text(self, r.position.x + 24.0, r.position.y + 36.0, _sum, UiKit.T_BTN, UiKit.INK, false)
	var most := _rows[0].dmg
	for i in _rows.size():
		var row := _rows[i]
		var x := r.position.x + _left + _cell * float(i)
		TallyRows.draw_pic(self, Rect2(x, r.position.y + (H - TILE) * 0.5, TILE, TILE), row.it)
		var bx := x + TILE + 10.0
		var bw := _cell - TILE - 26.0
		UiKit.text(self, bx, r.position.y + 15.0, "%d%%" % int(round(row.part * 100.0)), UiKit.T_BODY, UiKit.INK, false)
		var u := UiKit.out(UiKit.prog(_t, LEAD + IN * 0.5 + 0.04 * float(i), GROW))
		var bar := Rect2(bx, r.position.y + 54.0, bw, 10.0)
		UiKit.mark(self, bar, UiKit.SOFT)
		UiKit.mark(self, Rect2(bar.position, Vector2(maxf(bw * row.dmg / most * u, 10.0), 10.0)), row.col())
