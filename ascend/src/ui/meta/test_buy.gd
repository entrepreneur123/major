extends UiScreen
## A TEST BUILD'S STAND-IN FOR THE STORE'S OWN PAGE (Iap, Ads.testing): it says that no money is taken, names the article and its price,
## and asks 취소 / 사기.

const PAD := 32.0

var _row: Dictionary = {}
var _done := Callable()
var _panel := Rect2()
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn


func setup(id: String, done: Callable) -> void:
	_row = Iap.row(id)
	_done = done
	_b_no = add_button(&"no", "취소")
	_b_yes = add_button(&"yes", "사기", UiKit.Btn.SOLID)


func opened() -> void:
	lock_until = 0.16
	anim_until = 0.3


func layout() -> void:
	var cv := canvas()
	var w := minf(UiKit.column(cv.x, maxf(UiKit.MARGIN * 0.5, ui.inset_side + 8.0)).y, UiKit.COL_MAX + 32.0)
	var h := PAD + UiKit.T_NAME + 14.0 + UiKit.T_BODY + 34.0 + UiKit.T_BTN + 40.0 + UiKit.BTN_H + PAD
	_panel = Rect2((cv.x - w) * 0.5, cv.y - ui.inset_bottom - 16.0 - h, w, h)
	var bw := (w - PAD * 2.0 - UiKit.GAP) * 0.5
	var by := _panel.end.y - PAD - UiKit.BTN_H
	_b_no.rect = Rect2(_panel.position.x + PAD, by, bw, UiKit.BTN_H)
	_b_yes.rect = Rect2(_b_no.rect.end.x + UiKit.GAP, by, bw, UiKit.BTN_H)


func pressed_button(id: StringName) -> void:
	_end(id == &"yes")


func back() -> bool:
	_end(false)
	return true


func _end(ok: bool) -> void:
	if not _done.is_valid():
		return
	var done := _done
	_done = Callable()
	ui.lift(self)
	done.call(ok)


func _draw() -> void:
	UiKit.fill(self, Rect2(Vector2.ZERO, canvas()), UiKit.a(UiKit.INK, 0.42 * UiKit.prog(t, 0.0, 0.12)))
	UiKit.panel(self, _panel)
	var x := _panel.position.x + PAD
	var y := _panel.position.y + PAD
	UiKit.text(self, x, y, "테스트 결제", UiKit.T_NAME, UiKit.INK)
	y += UiKit.T_NAME + 14.0
	UiKit.text(self, x, y, "시험용 앱이라 돈이 나가지 않습니다", UiKit.T_BODY, UiKit.GREY, false)
	y += UiKit.T_BODY + 34.0
	UiKit.text(self, x, y, String(_row.get("name", "")), UiKit.T_BTN, UiKit.INK)
	UiKit.text(self, _panel.end.x - PAD, y, Iap.price(String(_row.get("id", ""))), UiKit.T_BTN, UiKit.INK, true, UiKit.R)
	draw_buttons()
