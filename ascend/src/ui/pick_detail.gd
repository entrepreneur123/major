class_name PickDetail
extends UiScreen
## One thing the player has picked this run, in full: opened by tapping its tile on the pause page,
## over the cards of an augment round, or on the result page. It lies over that screen as a sheet at
## the bottom, where the thumb is, and takes every touch until it is closed:
##
##     ╭──────────────────────────────────────╮
##     │ [ picture ]  공격력 강화 ×3       2 / 7 │
##     │              증강                      │
##     │ (일반) 공격력 +6%          라운드 5      │   one line per grade it was taken in
##     │ (희귀) 공격력 +9%          라운드 9, 11  │
##     │ 모두 합쳐서                             │   what the copies are worth together
##     │ 공격력 +26%                            │
##     │ 자세히                                 │   the exact rule, when the card has one
##     │ …                                     │
##     │ 한도                                   │   where it ends, one line each, when it does
##     │ • 라운드당 한 번                          │
##     │ 여러 장을 모아도 여기까지                  │   what any number of copies come to at most
##     │ ( ‹ ) (          닫기          ) ( › ) │
##     ╰──────────────────────────────────────╯
##
## ‹ › step through everything picked, in the order it was taken. 닫기, a tap beside the sheet and
## Android back close it. The words are StatSheet.describe()'s; nothing is measured while drawing.
##
## The cards of a hand open the same way before one of them is taken (StatSheet.offered, 자세히 in an augment round);
## `on_step` then tells the hand which of them he is reading.
##
##   PickDetail.open(screen, items, index)     items = StatSheet.owned(picks, player)

const PAD := 26.0
const ART := 116.0
const BTN := 84.0
const GAP := 10.0
const LINE_H := 31.0
const BODY_H := 36.0
const DOT := 20.0                    # a limit stands this far in, behind its dot
const IN := 0.14                     # the sheet slides up in this long

var _host: UiScreen = null
var _items: Array[StatSheet.Item] = []
var _i: int = 0
var on_step := Callable()             # func(i: int): another item was turned to
var _panel := Rect2()
var _art := Rect2()
var _rows: Array[Dictionary] = []    # {"k": "head" | "text" | "body" | "grade", "y": from the panel's top, …}
var _name: String = ""
var _name_fs: int = UiKit.T_NAME
var _meta: PackedStringArray = PackedStringArray()
var _cut: int = 0                    # rows a short screen had no room for (a probe reads it)
var _b_prev: UiKit.Btn
var _b_close: UiKit.Btn
var _b_next: UiKit.Btn


static func open(host: UiScreen, items: Array[StatSheet.Item], i: int, step: Callable = Callable()) -> void:
	if items.is_empty() or host.over != null:
		return
	var d := PickDetail.new()
	d.on_step = step
	d._host = host
	d.ui = host.ui
	d._items = items
	d._i = clampi(i, 0, items.size() - 1)
	d._b_prev = d.add_button(&"prev", "‹")
	d._b_close = d.add_button(&"close", "닫기", UiKit.Btn.SOLID)
	d._b_next = d.add_button(&"next", "›")
	d._b_prev.shown = items.size() > 1
	d._b_next.shown = items.size() > 1
	for b in d.buttons:
		b.born = -1.0                 # the buttons come with the sheet, not after it
	d.lock_until = 0.08
	d.anim_until = IN + 0.05
	host.over = d
	host.add_child(d)                 # last child: over the host's own layers
	d.layout()
	Sfx.play(&"ui_tap", 0.6)


func close() -> void:
	if _host != null and _host.over == self:
		_host.over = null
		_host.touch_anim(0.05)
	queue_free()


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := col.x
	var w := col.y
	var inner := w - PAD * 2.0
	var it := _items[_i]
	var d := StatSheet.describe(it, G.player)
	_rows.clear()
	# the head: the picture, the name, what kind of thing it is
	var tx := PAD + ART + 20.0
	_name = it.name if it.count <= 1 else "%s ×%d" % [it.name, it.count]
	var count_w := UiKit.tw("%d / %d" % [_i + 1, _items.size()], UiKit.T_CAP, false) + 16.0
	_name_fs = UiKit.fit(_name, UiKit.T_NAME, w - tx - PAD - count_w, false, UiKit.T_BODY)
	_meta = UiKit.lines_of(String(d.where), UiKit.T_CAP, w - tx - PAD, false, 2)
	var y := PAD + ART + 20.0
	# what it does, grade by grade, and when it was taken
	for row: Dictionary in d.rows:
		var cw := Rarity.chip_w(int(row.grade), 20) + 14.0
		var when := String(row.when)
		var when_w := UiKit.tw(when, UiKit.T_CAP, false) + 18.0 if when != "" else 0.0
		_rows.append({"k": "grade", "y": y, "g": int(row.grade), "when": when})
		var first := true
		for ln: String in row.lines:
			for cut: String in UiKit.lines_of(ln, UiKit.T_BODY, inner - cw - (when_w if first else 0.0), false, 3):
				_rows.append({"k": "body", "y": y, "s": cut, "x": cw})
				y += BODY_H
				first = false
		if first:
			y += BODY_H
		y += 6.0
	if not (d.total as Array).is_empty():
		y = _head(y + 8.0, "지금까지 합쳐서" if it.offer else "모두 합쳐서")
		for ln2: String in d.total:
			for cut2: String in UiKit.lines_of(ln2, UiKit.T_BODY, inner, false, 2):
				_rows.append({"k": "body", "y": y, "s": cut2, "x": 0.0})
				y += BODY_H
	if String(d.note) != "":
		for cut3: String in UiKit.lines_of(String(d.note), UiKit.T_CAP, inner, false, 2):
			_rows.append({"k": "text", "y": y, "s": cut3, "x": 0.0})
			y += LINE_H
	if String(d.detail) != "":
		y = _head(y + 8.0, "자세히")
		for cut4: String in UiKit.lines_of(String(d.detail), UiKit.T_CAP, inner, false, 12):
			_rows.append({"k": "text", "y": y, "s": cut4, "x": 0.0})
			y += LINE_H
	if not (d.limits as Array).is_empty():
		y = _head(y + 8.0, "한도")
		for lim: String in d.limits:
			var row1 := true
			for cut6: String in UiKit.lines_of(lim, UiKit.T_CAP, inner - DOT, false, 3):
				_rows.append({"k": "limit" if row1 else "text", "y": y, "s": cut6, "x": DOT})
				y += LINE_H
				row1 = false
	if not (d.most as Array).is_empty():
		y = _head(y + 8.0, "여러 장을 모아도 여기까지")
		for ln5: String in d.most:
			for cut5: String in UiKit.lines_of(ln5, UiKit.T_CAP, inner, false, 3):
				_rows.append({"k": "text", "y": y, "s": cut5, "x": 0.0})
				y += LINE_H
	# the sheet is as tall as its words, but never taller than the screen
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN + 8.0
	var h := minf(y + 22.0 + BTN + PAD, bottom - ui.my - 12.0)
	_cut = 0
	while not _rows.is_empty() and float(_rows[_rows.size() - 1].y) + LINE_H > h - PAD - BTN - 8.0:
		_rows.pop_back()
		_cut += 1
	_panel = Rect2(x, bottom - h, w, h)
	_art = Rect2(x + PAD, _panel.position.y + PAD, ART, ART)
	var by := _panel.end.y - PAD - BTN
	var side := 104.0
	_b_prev.rect = Rect2(x + PAD, by, side, BTN)
	_b_next.rect = Rect2(x + w - PAD - side, by, side, BTN)
	if _items.size() > 1:
		_b_close.rect = Rect2(x + PAD + side + GAP, by, inner - (side + GAP) * 2.0, BTN)
	else:
		_b_close.rect = Rect2(x + PAD, by, inner, BTN)


func _head(y: float, s: String) -> float:
	_rows.append({"k": "head", "y": y, "s": s})
	return y + LINE_H + 2.0


func _step(dir: int) -> void:
	if _items.size() < 2:
		return
	_i = posmod(_i + dir, _items.size())
	if on_step.is_valid():
		on_step.call(_i)
	layout()
	touch_anim(0.2)


func tapped(pos: Vector2) -> void:
	if not _panel.has_point(pos):
		close()


func pressed_button(id: StringName) -> void:
	match id:
		&"close": close()
		&"prev": _step(-1)
		&"next": _step(1)


func key(code: int) -> void:
	match code:
		KEY_LEFT: _step(-1)
		KEY_RIGHT: _step(1)
		KEY_ENTER, KEY_SPACE: close()


func back() -> bool:
	close()
	return true


func _draw() -> void:
	var e := UiKit.out(UiKit.prog(t, 0.0, IN))
	UiKit.fill(self, Rect2(Vector2.ZERO, canvas()), UiKit.a(UiKit.INK, 0.42 * e))
	# everything of the sheet is placed from `sheet` (CardArt resets the canvas transform, so no
	# transform can carry the slide)
	var off := Vector2(0.0, 46.0 * (1.0 - e))
	var sheet := Rect2(_panel.position + off, _panel.size)
	var art := Rect2(_art.position + off, _art.size)
	UiKit.panel(self, sheet)
	var it := _items[_i]
	UiKit.tile(self, art, UiKit.SOFT if it.rarity == Rarity.COMMON else Rarity.tint(it.rarity, 0.12), UiKit.RADIUS_S)
	Rarity.frame(self, art, it.rarity, UiKit.LINE + 0.5, UiKit.RADIUS_S)
	StatSheet.draw_art(self, art, it)
	var left := sheet.position.x + PAD
	var right := sheet.end.x - PAD
	var tx := art.end.x + 20.0
	var ty := sheet.position.y + PAD
	if _items.size() > 1:
		UiKit.text(self, right, ty + 8.0, "%d / %d" % [_i + 1, _items.size()], UiKit.T_CAP, UiKit.GREY, false, UiKit.R)
	UiKit.text(self, tx, ty + 4.0 + float(UiKit.T_NAME - _name_fs) * 0.5, _name, _name_fs, UiKit.INK, false)
	for m in _meta.size():
		UiKit.text(self, tx, ty + 58.0 + 28.0 * float(m), _meta[m], UiKit.T_CAP, UiKit.GREY, false)
	for row in _rows:
		var y := sheet.position.y + float(row.y)
		match String(row.k):
			"grade":
				Rarity.chip(self, left, y - 3.0, int(row.g), 20)
				if String(row.when) != "":
					UiKit.text(self, right, y + 2.0, String(row.when), UiKit.T_CAP, UiKit.GREY, false, UiKit.R)
			"head":
				UiKit.text(self, left, y, String(row.s), UiKit.T_CAP, UiKit.INK, true)
			"body":
				UiKit.text(self, left + float(row.x), y, String(row.s), UiKit.T_BODY, UiKit.INK, false)
			"text":
				UiKit.text(self, left + float(row.x), y, String(row.s), UiKit.T_CAP, UiKit.TEXT2, false)
			"limit":
				Ink.disc(self, Vector2(left + 6.0, y + float(UiKit.T_CAP) * 0.62), 3.5, UiKit.INK)
				UiKit.text(self, left + float(row.x), y, String(row.s), UiKit.T_CAP, UiKit.TEXT2, false)
	if e >= 0.7:
		draw_buttons()
