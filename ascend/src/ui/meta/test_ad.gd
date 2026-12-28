extends UiScreen
## A TEST BUILD'S STAND-IN FOR AN AD (Ads.testing): a white page that says what it is and what it stands for. A bar runs for SEC seconds;
## after them 받기 gives what was promised. 닫기 before that is an ad broken off, exactly as with a real one.

const SEC := 3.0
const WHAT := {Ads.REVIVE: "부활", Ads.DOUBLE: "코인 두 배", Ads.GIFT: "무료 선물"}

var _what := ""
var _done := Callable()
var _col := Vector2.ZERO
var _y := 0.0
var _b_close: UiKit.Btn
var _b_take: UiKit.Btn


func setup(kind: StringName, done: Callable) -> void:
	_what = WHAT.get(kind, "")
	_done = done
	_b_close = add_button(&"close", "닫기")
	_b_take = add_button(&"take", "받기", UiKit.Btn.SOLID)
	_b_take.enabled = false


func opened() -> void:
	lock_until = 0.15
	anim_until = SEC + 0.1


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_y = floorf(cv.y * 0.34)
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - UiKit.BTN_H
	var w := (_col.y - UiKit.GAP) * 0.5
	_b_close.rect = Rect2(_col.x, by, w, UiKit.BTN_H)
	_b_take.rect = Rect2(_col.x + w + UiKit.GAP, by, w, UiKit.BTN_H)


func tick(dt: float) -> void:
	super.tick(dt)
	if not _b_take.enabled and t >= SEC:
		_b_take.enabled = true
		queue_redraw()


func pressed_button(id: StringName) -> void:
	_end(id == &"take")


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
	UiKit.fill(self, Rect2(Vector2.ZERO, canvas()), UiKit.PAPER)
	var x := _col.x
	MetaArt.icon(self, &"ad", Vector2(x + 62.0, _y - 84.0), 124.0)
	UiKit.sign(self, x, _y, "테스트 광고", UiKit.T_TITLE, UiKit.INK)
	UiKit.text(self, x, _y + 86.0, "여기에 진짜 광고가 나옵니다. 받는 것: %s" % _what, UiKit.T_BODY, UiKit.INK, false)
	UiKit.text(self, x, _y + 126.0, "끝나기 전에 닫으면 받지 못합니다", UiKit.T_BODY, UiKit.GREY, false)
	UiKit.bar(self, Rect2(x, _y + 184.0, _col.y, 20.0), clampf(t / SEC, 0.0, 1.0), UiKit.INK)
	draw_buttons()
