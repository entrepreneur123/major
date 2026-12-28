class_name SheetPage
extends UiScreen
## The frame of the shop's and the season's page: a lettered title with what he has beside it, something that stands still under it, a
## sheet the finger drags (it may carry buttons and pictures of its own), and the bar with 닫기 at the bottom.
##
## A page says:  begin("상점") in setup(), frame(top) in layout() (it gives the sheet's place), fill() = what lies on the sheet, laid anew
## whenever something was bought or taken; draw_here(ci) = its drawing, from (0, 0).
## Buttons on the sheet: here_button(). They answer like every other button, but a finger that drags takes none.

const TAB_H := 72.0
const GAP := 14.0
const SAID := 2.6                      # a line of say() stands for this long [s]
const COUNT := 0.5                     # what he has runs to its new number in this time [s]

var sheet: DragSheet
var col := Vector2(32.0, 656.0)        # where the column begins, how wide it is
var _title := ""
var _here: Array[UiKit.Btn] = []
var _pics: Array[SkinPic] = []
var _held: UiKit.Btn = null            # the sheet's button under the finger
var _touch := 0
var _had := {Acct.COIN: 0, Acct.GEM: 0}
var _has := {Acct.COIN: 0, Acct.GEM: 0}
var _has_at := -9.0
var _again := false                    # something changed: the page is laid anew with the next frame
var _left := ""                        # what is left of the day, in words: they change every hour, and at midnight
var _look := 0.0
var b_close: UiKit.Btn
var _said: Said


func begin(title: String) -> void:
	_title = title
	sheet = DragSheet.make(self, draw_here)
	b_close = add_button(&"close", "닫기")
	for c: StringName in _has:
		_has[c] = Acct.have(c)
		_had[c] = _has[c]
	Acct.changed.connect(_changed)
	_said = Said.new()
	add_child(_said)


## The heights every page of this kind has in common. `top` = where the sheet begins, `bar` = false: it goes down to the bottom.
func frame(top: float, close_w: float = -1.0) -> void:
	var cv := canvas()
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - UiKit.BTN_H
	b_close.rect = Rect2(col.x, by, close_w if close_w > 0.0 else col.y, UiKit.BTN_H)
	sheet.position = Vector2(col.x, top)
	sheet.size = Vector2(col.y, by - GAP - top)
	_lay_here()


func head_y() -> float:
	return ui.my + 18.0


func layout() -> void:
	col = UiKit.column(canvas().x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))


func _lay_here() -> void:
	_here.clear()
	_held = null
	for p in _pics:
		p.queue_free()
	_pics.clear()
	sheet.lay(Rect2(sheet.position, sheet.size), fill())


## A line that tells him how something went: over the bar, for a moment.
func say(words: String) -> void:
	if words == "":
		return
	_said.words = words
	_said.until = t + SAID
	_said.queue_redraw()


class Said extends Control:
	var words := ""
	var until := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = Ink.mat()

	func _draw() -> void:
		if words == "":
			return
		var page := get_parent() as SheetPage
		var lines := UiKit.lines_of(words, UiKit.T_BODY, page.col.y - 56.0, false, 3)
		var w := 0.0
		for l in lines:
			w = maxf(w, UiKit.tw(l, UiKit.T_BODY, false))
		var h := 36.0 * lines.size() + 30.0
		var r := Rect2(page.col.x + (page.col.y - w - 56.0) * 0.5, page.b_close.rect.position.y - 24.0 - h, w + 56.0, h)
		UiKit.box(self, r, UiKit.INK, UiKit.INK, UiKit.LINE, UiKit.RADIUS_S)
		for i in lines.size():
			UiKit.text(self, r.get_center().x, r.position.y + 20.0 + 36.0 * i, lines[i], UiKit.T_BODY, UiKit.PAPER, false, UiKit.C)


## Lays what is on the sheet; returns how tall it is.
func fill() -> float:
	return 0.0


func draw_here(_ci: CanvasItem) -> void:
	pass


func here_button(id: StringName, label: String, r: Rect2, look: int = UiKit.Btn.OUTLINE) -> UiKit.Btn:
	var b := UiKit.Btn.new(id, label, look)
	b.rect = r
	_here.append(b)
	return b


func here_pic(skin: StringName, r: Rect2) -> void:
	var p := SkinPic.make(skin, r)
	_pics.append(p)
	sheet.hold(p)


func _changed() -> void:
	_again = true


func tick(dt: float) -> void:
	var miss := Brush.missed
	super.tick(dt)
	if t >= _look:                         # midnight may pass while he looks at it: other offers, other prices, another season
		_look = t + 1.0
		var left := Cal.left_word(Cal.left_day())
		_again = _again or (_left != "" and _left != left)
		_left = left
	if _again:
		_again = false
		for c: StringName in _has:
			_had[c] = shown(c)
			_has[c] = Acct.have(c)
		_has_at = t
		layout()
		touch_anim(COUNT)
	if _said.words != "" and t > _said.until:
		_said.words = ""
		_said.queue_redraw()
	var moves := miss
	for b in _here:
		moves = b.tick(dt) or moves
	if moves:
		sheet.again()
	if sheet.run(dt):
		touch_anim(0.05)


## What the header shows of a currency just now: it runs to the new sum.
func shown(c: StringName) -> int:
	return int(round(lerpf(float(_had[c]), float(_has[c]), UiKit.out(UiKit.prog(t, _has_at, COUNT)))))


# --- input ------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	if sheet.holds(index) and not pressed:
		var y := sheet.let_go(pos)
		var b := _held
		_hold(null)
		if y >= 0.0 and b != null and b.hit(Vector2(pos.x - sheet.position.x, y)):
			b.release(true)
			pressed_button(b.id)
		elif y >= 0.0 and b == null:
			tapped_here(Vector2(pos.x - sheet.position.x, y))
		return
	super.touch(index, pos, pressed)


func tapped(pos: Vector2) -> void:
	if not sheet.grab(_touch, pos):
		return
	var at := pos - sheet.position + Vector2(0.0, sheet.x)
	for b in _here:
		if b.hit(at):
			if b.enabled:
				_hold(b)
				Sfx.play(&"ui_tap", 0.6)
			else:
				b.deny()
				sheet.again()
				Sfx.play(&"ui_deny", 0.6)
				denied_button(b.id)
			return


func drag(index: int, pos: Vector2) -> void:
	if not sheet.holds(index):
		super.drag(index, pos)
		return
	var x := sheet.x
	sheet.drag(index, pos)
	if sheet.far():
		_hold(null)
	if sheet.x != x:
		touch_anim(0.05)


func _hold(b: UiKit.Btn) -> void:
	if _held != null:
		_held.down = false
	_held = b
	if b != null:
		b.down = true
	sheet.again()


## A tap on the sheet that hit no button.
func tapped_here(_at: Vector2) -> void:
	pass


func release_all() -> void:
	super.release_all()
	sheet.drop()
	_hold(null)


func back() -> bool:
	ui.open_title()
	return true


# --- drawing ------------------------------------------------------------------------------------------------

## The title, and what he has at the right end of its line.
func draw_head() -> void:
	wash()
	var y := head_y()
	UiKit.sign(self, col.x, y, _title, UiKit.T_TITLE, UiKit.INK)
	var x := col.x + col.y
	for c: StringName in [Acct.GEM, Acct.COIN]:
		MetaArt.price(self, x, y + (UiKit.T_TITLE - UiKit.T_BODY) * 0.5, c, shown(c), UiKit.T_BODY, UiKit.INK, UiKit.R)
		x -= MetaArt.price_w(shown(c), UiKit.T_BODY) + 22.0


func draw_buttons_here(ci: CanvasItem) -> void:
	for b in _here:
		b.paint(ci)


## What a button does and what it costs, on its face: "◆ 900 사기". (The button itself carries no word then.)
static func price_word(ci: CanvasItem, b: UiKit.Btn, which: StringName, n: int, word: String, size: int = UiKit.T_BTN) -> void:
	var c := b.rect.get_center()
	var solid := b.look == UiKit.Btn.SOLID and b.enabled
	var tone := UiKit.PAPER if solid else UiKit.INK
	var pw := MetaArt.price_w(n, size)
	var w := pw + (size * 0.45 + UiKit.tw(word, size, false) if word != "" else 0.0)
	# (a brushed button's ink ends before its box does)
	var x := c.x - w * 0.5 - (b.rect.size.y * 0.1 if solid and b.rect.size.x >= b.rect.size.y * 1.9 else 0.0)
	MetaArt.price(ci, x, c.y - size * 0.5, which, n, size, tone)
	if word != "":
		UiKit.text(ci, x + pw + size * 0.45, c.y - size * 0.5, word, size, tone, false)


## A button that plays an ad says so: the ad's mark stands before its word. (The button itself carries no word then.)
static func ad_word(ci: CanvasItem, b: UiKit.Btn, word: String, size: int = UiKit.T_BTN) -> void:
	if not b.shown:
		return
	var solid := b.look == UiKit.Btn.SOLID and b.enabled
	var fs := UiKit.fit(word, size, b.rect.size.x - size * 2.6, false)
	var pic := fs * 1.35
	var w := pic + fs * 0.4 + UiKit.tw(word, fs, false)
	var c := b.rect.get_center()
	var x := c.x - w * 0.5 - (b.rect.size.y * 0.1 if solid and b.rect.size.x >= b.rect.size.y * 1.9 else 0.0)
	MetaArt.icon(ci, &"ad", Vector2(x + pic * 0.5, c.y), pic, Color(0, 0, 0, 0), 1.0 if b.enabled else 0.4)
	UiKit.text(ci, x + pic + fs * 0.4, c.y - fs * 0.5, word, fs, UiKit.PAPER if solid else (UiKit.INK if b.enabled else UiKit.GREY), false)
