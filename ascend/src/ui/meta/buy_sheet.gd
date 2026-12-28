class_name BuySheet
extends UiScreen
## THE ONE QUESTION before something is paid for, and the kind answer when he has not enough: what it is, large; what it costs; the two
## answers beside each other. It lies at the bottom, where the thumb is; 닫기, a tap beside it and Android back all say no.
##
##   BuySheet.open(ui, {"skin": id | "job": id | "icon": name, "title": "…", "chip": grade, "lines": ["…", …],
##                      "yes": "사기", "cur": Acct.COIN, "n": 700, "no": "닫기"}, func(yes: bool) -> void: …)
## `cur`, `n`: the price, written on the button before its word. "yes": "" = there is nothing to say yes to.

const PAD := 28.0
const PIC_H := 250.0
const LINE_H := 38.0
const IN := 0.14
const SLIDE := 46.0

var _a: Dictionary = {}
var _done := Callable()
var _lines := PackedStringArray()
var _panel := Rect2()
var _pic := Rect2()
var _title_fs := UiKit.T_NAME
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn
var _live: SkinPic = null
var _body: Body


## The panel and all on it, on a layer that slides in.
class Body extends Control:
	var words := Callable()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = Ink.mat()

	func _draw() -> void:
		words.call(self)


static func open(root: Ui, about: Dictionary, done: Callable) -> BuySheet:
	var s := BuySheet.new()
	s._a = about
	s._done = done
	s._b_no = s.add_button(&"no", String(about.get("no", "닫기")))
	s._b_yes = s.add_button(&"yes", String(about.get("yes", "")), UiKit.Btn.SOLID)
	s._body = Body.new()
	s._body.words = s._paint
	s.add_child(s._body)
	root.lay(s)
	return s


func layout() -> void:
	var cv := canvas()
	var c := UiKit.column(cv.x, maxf(UiKit.MARGIN * 0.5, ui.inset_side + 8.0))
	var w := minf(c.y, UiKit.COL_MAX + 32.0)
	var x := (cv.x - w) * 0.5
	var inner := w - PAD * 2.0
	_lines = PackedStringArray()
	for l: String in _a.get("lines", []):
		_lines.append_array(UiKit.lines_of(l, UiKit.T_BODY, inner, false, 0))
	var pic := PIC_H if _a.has("skin") or _a.has("job") or _a.has("icon") else 0.0
	var h := PAD + pic + (22.0 if pic > 0.0 else 0.0) + UiKit.T_NAME + 20.0 + LINE_H * _lines.size() + 22.0 + UiKit.BTN_H + PAD
	_panel = Rect2(x, cv.y - ui.inset_bottom - 16.0 - h, w, h)
	_pic = Rect2(x + PAD, _panel.position.y + PAD, inner, pic)
	var room := inner - (Rarity.chip_w(int(_a.chip)) + 14.0 if _a.has("chip") else 0.0)
	_title_fs = UiKit.fit(String(_a.title), UiKit.T_NAME, room)
	var by := _panel.end.y - PAD - UiKit.BTN_H
	var one := String(_a.get("yes", "")) == "" and not _a.has("n")
	_b_yes.shown = not one
	var no_w := inner if one else floorf(inner * 0.36)
	_b_no.rect = Rect2(x + PAD, by, no_w, UiKit.BTN_H)
	_b_yes.rect = Rect2(x + PAD + no_w + UiKit.GAP, by, inner - no_w - UiKit.GAP, UiKit.BTN_H)
	if _live != null:
		_live.queue_free()
		_live = null
	if _a.has("skin"):
		_live = SkinPic.make(_a.skin, _pic.grow(-3.0))
		_body.add_child(_live)


func opened() -> void:
	lock_until = 0.16
	anim_until = 0.35
	Sfx.play(&"ui_flip", 0.5)


func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed and t >= lock_until and _down_btn == null and not _panel.has_point(pos):
		_answer(false)
		return
	super.touch(index, pos, pressed)


func pressed_button(id: StringName) -> void:
	_answer(id == &"yes")


func back() -> bool:
	_answer(false)
	return true


func key(code: int) -> void:
	if t >= lock_until and (code == KEY_ENTER or code == KEY_SPACE) and _b_yes.shown:
		_answer(true)


func _answer(yes: bool) -> void:
	if not _done.is_valid():
		return
	var done := _done
	_done = Callable()
	ui.lift(self)
	done.call(yes)


func tick(dt: float) -> void:
	super.tick(dt)
	_body.position.y = SLIDE * (1.0 - UiKit.out(UiKit.prog(t, 0.0, IN)))


func _draw() -> void:
	UiKit.fill(self, Rect2(Vector2.ZERO, canvas()), UiKit.a(UiKit.INK, 0.42 * UiKit.out(UiKit.prog(t, 0.0, IN))))
	_body.queue_redraw()


func _paint(ci: CanvasItem) -> void:
	UiKit.panel(ci, _panel)
	if _pic.size.y > 0.0:
		UiKit.tile(ci, _pic, UiKit.SOFT, UiKit.RADIUS_S)
	if _a.has("icon"):
		if _a.icon is int:
			MetaArt.pack(ci, _a.icon, _pic.get_center(), _pic.size.y * 0.86)
		else:
			MetaArt.icon(ci, _a.icon, _pic.get_center(), _pic.size.y * 0.8)
	elif _a.has("job"):
		CardArt.figure(ci, _a.job, Vector2(_pic.get_center().x, _pic.end.y - 20.0), _pic.size.y * 0.72 / Rig.BODY_H)
	var y := _pic.end.y + (22.0 if _pic.size.y > 0.0 else 0.0)
	var x := _panel.position.x + PAD
	UiKit.text(ci, x, y + (UiKit.T_NAME - _title_fs) * 0.5, String(_a.title), _title_fs, UiKit.INK)
	if _a.has("chip"):
		Rarity.chip(ci, _panel.end.x - PAD - Rarity.chip_w(int(_a.chip)), y + 2.0, int(_a.chip))
	y += UiKit.T_NAME + 20.0
	for l in _lines:
		UiKit.text(ci, x, y, l, UiKit.T_BODY, UiKit.TEXT2, false)
		y += LINE_H
	for b in buttons:
		b.paint(ci, t)
	if _a.has("n") and _b_yes.shown:
		SheetPage.price_word(ci, _b_yes, _a.cur, int(_a.n), String(_a.get("buy", "사기")))
