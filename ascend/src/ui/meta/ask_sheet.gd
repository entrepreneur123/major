class_name AskSheet
extends UiScreen
## ONE QUESTION over a page, before something that cannot be taken back: coins are spent, a run is thrown away. What happens is
## written in full, 취소 is always there and is what the back key and a touch beside the sheet mean.
##
##     해적을 살까요?
##     코인 3,000을 씁니다. 1,240이 남습니다.
##     (   취소   ) (   사기   )
##
##   AskSheet.ask(ui, "해적을 살까요?", ["코인 3,000을 씁니다. …"], "사기", func() -> void: …)

const PAD := 28.0
const PITCH := 38.0
const GAP := 12.0

var _title := ""
var _said: Array[String] = []
var _rows := PackedStringArray()
var _panel := Rect2()
var _do := Callable()
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn


static func ask(root: Ui, title: String, said: Array[String], yes: String, on_yes: Callable) -> AskSheet:
	var s := AskSheet.new()
	s._title = title
	s._said = said
	s._do = on_yes
	s._b_no = s.add_button(&"no", "취소")
	s._b_yes = s.add_button(&"yes", yes, UiKit.Btn.SOLID)
	root.lay(s)
	return s


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var w := col.y - PAD * 2.0
	_rows.clear()
	for line in _said:
		_rows.append_array(UiKit.lines_of(line, UiKit.T_BODY, w, false, 0))
	var h := PAD + UiKit.T_NAME + 20.0 + PITCH * float(_rows.size()) + 22.0 + UiKit.BTN_H + PAD
	_panel = Rect2(col.x, cv.y - ui.inset_bottom - UiKit.MARGIN - h, col.y, h)
	var half := (w - GAP) * 0.5
	_b_no.rect = Rect2(_panel.position.x + PAD, _panel.end.y - PAD - UiKit.BTN_H, half, UiKit.BTN_H)
	_b_yes.rect = Rect2(_b_no.rect.end.x + GAP, _b_no.rect.position.y, half, UiKit.BTN_H)


func opened() -> void:
	lock_until = 0.15
	anim_until = 0.3


func pressed_button(id: StringName) -> void:
	ui.lift(self)
	if id == &"yes":
		_do.call()


func tapped(pos: Vector2) -> void:
	if not _panel.has_point(pos):
		ui.lift(self)


func back() -> bool:
	ui.lift(self)
	return true


func _draw() -> void:
	wash(0.72)
	UiKit.panel(self, _panel)
	UiKit.text(self, _panel.position.x + PAD, _panel.position.y + PAD, _title, UiKit.fit(_title, UiKit.T_NAME, _panel.size.x - PAD * 2.0, false, UiKit.T_BODY), UiKit.INK, false)
	var y := _panel.position.y + PAD + UiKit.T_NAME + 20.0
	for line in _rows:
		UiKit.text(self, _panel.position.x + PAD, y, line, UiKit.T_BODY, UiKit.TEXT2, false)
		y += PITCH
	draw_buttons()
