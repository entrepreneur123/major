class_name TallyPage
extends UiScreen
## 딜량: what did the damage, in this round or in the whole run.
##
##     딜량
##     ( 라운드 9 )( 전체 )             12,345
##     [pic] 평타                 4,690   38%      a row per source, the biggest first: its picture, its name,
##           ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━      its damage, its share, and a bar as long as it is big beside
##     [pic] 크게 베기             3,456   28%      the first. A tap on a card's row opens the card (PickDetail).
##           ━━━━━━━━━━━━━━━━━━━━━━━               The list is dragged when it is longer than the page.
##     …
##     숫자로 재지 않는 증강                        what he has that no number is given for
##     공격 속도 강화, 범위 확대
##     (            닫기            )
##
## It is a page of its own (from the strip in the game: closing it goes back to play like the pause page) or lies
## over another one (from the cards, the pause page, the result):
##   TallyPage.open(ui)                     from play: the world rests under it
##   TallyPage.open(ui, host, run)          over `host`; `run` = it opens at the whole run

const TILE := 64.0
const ROW := 92.0
const TAB_H := 64.0
const PCT_W := 84.0
const GROW := 0.24                    # the bars run out in this long

var _host: UiScreen = null
var _run: bool = false
var _rows: Array[TallyRows.Row] = []
var _sum: String = ""
var _more := PackedStringArray()      # the names no number is given for, in lines
var _list := Rect2()
var _col := Vector2(32.0, 656.0)
var _touch: int = 0                   # the finger that is touching just now
var _t_rows: float = 0.0              # when these rows came
var _sheet: DragSheet = null          # the rows
var _b_round: UiKit.Btn
var _b_run: UiKit.Btn
var _b_close: UiKit.Btn


## Is there anything to show?
static func has_any() -> bool:
	return not Tally.of_round().is_empty() or not Tally.past.is_empty()


static func open(root: Ui, host: UiScreen = null, run: bool = false) -> void:
	if not has_any() or (host != null and host.over != null):
		return
	var d := TallyPage.new()
	d._host = host
	d.ui = root
	d._run = run
	d.setup()
	if host == null:
		G.world.paused = true
		root.show_screen(d)
		return
	host.over = d
	host.add_child(d)
	d.layout()
	d.opened()


func setup() -> void:
	_b_round = add_button(&"round", "%s %d" % [UiKit.ROUND_WORD, Tally.round_now()])
	_b_run = add_button(&"run", "전체")
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	_b_round.fs = UiKit.T_BODY
	_b_run.fs = UiKit.T_BODY
	_sheet = DragSheet.make(self, _draw_rows)
	_read()


func _read() -> void:
	var rows := Tally.of_run() if _run else Tally.of_round()
	_rows = TallyRows.of(rows)
	_sum = TallyRows.num(Tally.total(rows))
	_b_round.look = UiKit.Btn.OUTLINE if _run else UiKit.Btn.SOLID
	_b_run.look = UiKit.Btn.SOLID if _run else UiKit.Btn.OUTLINE
	_sheet.to_top()
	_t_rows = t


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.5
	for b in buttons:
		b.born = 0.0
	Sfx.play(&"ui_flip", 0.5)


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var y := ui.my + 18.0 + UiKit.T_TITLE + 24.0
	var w := maxf(150.0, UiKit.tw(_b_round.label, UiKit.T_BODY, false) + 48.0)
	_b_round.rect = Rect2(_col.x, y, w, TAB_H)
	_b_run.rect = Rect2(_col.x + w + 10.0, y, 110.0, TAB_H)
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - UiKit.BTN_H
	_b_close.rect = Rect2(_col.x, by, _col.y, UiKit.BTN_H)
	y += TAB_H + 22.0
	_list = Rect2(_col.x, y, _col.y, by - 16.0 - y)
	_fill_list()


## How tall the list is, and what it says at its end.
func _fill_list() -> void:
	_more = PackedStringArray()
	var names := TallyRows.untold(_rows)
	if not names.is_empty():
		_more = UiKit.lines_of(", ".join(names), UiKit.T_CAP, _list.size.x, false, 0)
	var h := ROW * float(_rows.size())
	if not _more.is_empty():
		h += 26.0 + 34.0 + 32.0 * float(_more.size())
	_sheet.lay(_list, h)


func tick(dt: float) -> void:
	var miss := Brush.missed
	super.tick(dt)
	if miss or t < _t_rows + GROW + 0.4:
		_sheet.again()
	if _sheet.run(dt):
		touch_anim(0.05)


func close() -> void:
	if _host == null:
		ui.resume()
		return
	if _host.over == self:
		_host.over = null
		_host.touch_anim(0.05)
	queue_free()


# --- input ------------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	if _sheet.holds(index) and not pressed:
		var at := _sheet.let_go(pos)
		if at >= 0.0:
			_tap_row(int(at / ROW))
		return
	super.touch(index, pos, pressed)


## A finger that hit no button: it is the list's, if it is on it.
func tapped(pos: Vector2) -> void:
	_sheet.grab(_touch, pos)


func drag(index: int, pos: Vector2) -> void:
	if _sheet.drag(index, pos):
		touch_anim(0.05)
	else:
		super.drag(index, pos)


func _tap_row(i: int) -> void:
	if i < 0 or i >= _rows.size() or not _rows[i].owned:
		return
	var items: Array[StatSheet.Item] = []
	var at := 0
	for r in _rows:
		if r.owned:
			if r == _rows[i]:
				at = items.size()
			items.append(r.it)
	PickDetail.open(self, items, at)


func pressed_button(id: StringName) -> void:
	match id:
		&"close": close()
		&"round", &"run":
			if _run != (id == &"run"):
				_run = id == &"run"
				_read()
				_fill_list()
				touch_anim(0.5)


func release_all() -> void:
	super.release_all()
	_sheet.drop()


func key(code: int) -> void:
	match code:
		KEY_ENTER, KEY_SPACE: close()
		KEY_LEFT: pressed_button(&"round")
		KEY_RIGHT: pressed_button(&"run")


func back() -> bool:
	close()
	return true


# --- drawing ----------------------------------------------------------------------------------------------------

func _draw() -> void:
	wash()
	UiKit.text(self, _col.x, ui.my + 18.0, "딜량", UiKit.T_TITLE, UiKit.INK, false)
	UiKit.text(self, _col.x + _col.y, _b_round.rect.position.y + (TAB_H - UiKit.T_NAME) * 0.5, _sum, UiKit.T_NAME, UiKit.INK, false, UiKit.R)
	draw_buttons()
	_sheet.draw_bar(self)


func _draw_rows(ci: CanvasItem) -> void:
	if _rows.is_empty():
		return
	var w := _list.size.x
	var most := _rows[0].dmg
	var x := TILE + 20.0
	for i in _rows.size():
		var r := _rows[i]
		var y := ROW * float(i)
		TallyRows.draw_pic(ci, Rect2(0.0, y + 8.0, TILE, TILE), r.it)
		UiKit.text(ci, x, y + 13.0, r.it.name, UiKit.T_BODY, UiKit.INK, false)
		UiKit.text(ci, w - PCT_W, y + 13.0, TallyRows.num(r.dmg), UiKit.T_BODY, UiKit.INK, false, UiKit.R)
		UiKit.text(ci, w, y + 13.0, TallyRows.pct(r.part), UiKit.T_BODY, UiKit.GREY, false, UiKit.R)
		var k := UiKit.out(UiKit.prog(t, _t_rows + 0.02 * float(mini(i, 8)), GROW))
		var full := Rect2(x, y + 54.0, w - x, 12.0)
		Ink.rrect(ci, full, 6.0, UiKit.SOFT)
		Ink.rrect(ci, Rect2(full.position, Vector2(maxf(full.size.x * r.dmg / most * k, 12.0), 12.0)), 6.0, r.col())
	if not _more.is_empty():
		var y := ROW * float(_rows.size()) + 26.0
		UiKit.text(ci, 0.0, y, "숫자로 재지 않는 증강", UiKit.T_CAP, UiKit.GREY, false)
		for i in _more.size():
			UiKit.text(ci, 0.0, y + 34.0 + 32.0 * float(i), _more[i], UiKit.T_CAP, UiKit.TEXT2, false)
