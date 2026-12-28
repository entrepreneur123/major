extends UiScreen
## 랭킹: who got how far in a land, of all time or since Monday. (Net.rank; how a place comes about: server/README.md)
##
##     랭킹                       랜드 1 · 골목 패거리
##     [1][2][3][4][5][6][7][8]                       the lands there are
##     ( 전체 )( 이번 주 )                  4일 남음    ... of this week
##      1  [fig] 가나다라              스테이지 50 완료    the first hundred: place, the job as he fights, nickname and job, how far,
##               사슬꾼                      31:20     how long. The list is dragged; a tap on a row: report its nickname (Net.report)
##      2  ...
##               ···                                  whoever is further down sees himself and his neighbours after them
##     ╭──────────────────────────────────────────╮
##     │ 214  [fig] 나      스테이지 23    12:01    │    his own row is always there: a tap goes to it in the list (or, without a
##     ╰──────────────────────────────────────────╯    nickname, to where he chooses one)
##     (                 닫기                     )
##
## "오프라인": the server did not see the time of that run pass (Net: the ticket). "부활": he was stood up again in it. "13부터": it began
## there (it stands behind a run from the first stage that came as far). What the marks mean stands over the list as soon as a row has
## one of them. Who has no nickname is in nobody's list: his own row says how he gets into it. A run the server does not believe is not
## shown to anybody, and he is told so, once.
## Only the rows near the window are drawn: a hundred figures at once would be felt on every phone.

const GAP := 10.0
const TAB_H := 68.0
const BTN := 88.0
const ROW := 88.0
const PIC := 68.0
const OWN_H := 100.0
const DOTS := 44.0                    # the gap between the hundredth and his own neighbourhood
const AHEAD := 260.0                  # px of rows that are drawn beyond the window
const FS := UiKit.T_BODY + 2
const FAR := 1_000                    # the server counts no further

const TEXT := {
	&"load": ["불러오는 중"],
	&"empty": ["아직 기록이 없습니다", "랜드 %d에서 게임을 끝내면 여기에 올라갑니다."],
	&"empty_week": ["이번 주 기록이 아직 없습니다", "월요일마다 새로 시작합니다."],
	&"nameless": ["아직 기록이 없습니다", "닉네임을 정하면 내 기록이 여기에 올라갑니다."],
	&"offline": ["서버에 연결하지 못했습니다", "게임은 그대로 할 수 있습니다. 끝낸 게임은 연결되면 보냅니다. 서버에 처음 연결하기 전에 한 게임은 랭킹에 올라가지 않습니다."],
	&"off": ["이 빌드는 서버에 연결하지 않습니다"],
}
const UNSHOWN := "확인할 수 없는 게임은 랭킹에 올리지 않았습니다."
const REVIVED := "부활"
const UNSEEN := "오프라인"
const HID := "가린 닉네임"               # one he has reported, or enough others have
const REPORT := "닉네임을 누르면 신고할 수 있습니다."
const MEANS := {REVIVED: "부활: 한 번 되살아난 게임", UNSEEN: "오프라인: 걸린 시간을 확인하지 못한 게임"}

var _land: int = 1
var _week: bool = false
var _state: StringName = &"load"      # a key of TEXT, or &"rows"
var _asked: int = 0                   # which question the answer has to be for
var _t_ask: float = 0.0
var _rows: Array[Dictionary] = []     # what the list shows: Net's rows with their places on the page. {} = the dots
var _own: Dictionary = {}
var _own_at: float = -1.0             # where he stands in the list, px (-1 = nowhere)
var _place_w: float = 60.0
var _tall: float = 0.0

var _col := Vector2(32.0, 656.0)
var _list := Rect2()
var _own_r := Rect2()
var _name: String = ""
var _name_fs: int = UiKit.T_BODY
var _left: String = ""
var _note: String = ""                # said once: a run of his is not in the ranking
var _note_y: float = 0.0
var _marks := PackedStringArray()     # what the marks in the rows mean, in lines
var _marks_y: float = 0.0
var _head := PackedStringArray()
var _more := PackedStringArray()
var _touch: int = 0
var _drawn := Vector2(0.0, -1.0)      # the part of the list that is drawn
var _sheet: DragSheet = null
var _b_lands: Array[UiKit.Btn] = []
var _b_all: UiKit.Btn
var _b_week: UiKit.Btn
var _b_own: UiKit.Btn
var _b_again: UiKit.Btn
var _b_close: UiKit.Btn


## `args`: {"land": which (default: the one chosen on the home page), "week": true = of this week}
func setup(args: Dictionary = {}) -> void:
	_land = Land.clampl(int(args.get("land", Save.land)))
	_week = bool(args.get("week", false))
	for n in range(1, Land.COUNT + 1):
		var b := add_button(StringName("land%d" % n), str(n))
		b.fs = FS
		b.enabled = Land.made(n)
		_b_lands.append(b)
	_b_all = add_button(&"all", "전체")
	_b_week = add_button(&"week", "이번 주")
	_b_own = add_button(&"own", "")
	_b_again = add_button(&"again", "다시 시도")
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	for b: UiKit.Btn in [_b_all, _b_week, _b_again]:
		b.fs = FS
	_sheet = DragSheet.make(self, _draw_rows)
	_ask()


func place() -> Dictionary:
	return {"land": _land, "week": _week}


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	Sfx.play(&"ui_flip", 0.5)


func _ask() -> void:
	_asked += 1
	_t_ask = t
	_rows.clear()
	_own = {}
	_own_at = -1.0
	_state = &"load"
	for n in Land.COUNT:
		_b_lands[n].look = UiKit.Btn.SOLID if n + 1 == _land else UiKit.Btn.OUTLINE
	_b_all.look = UiKit.Btn.OUTLINE if _week else UiKit.Btn.SOLID
	_b_week.look = UiKit.Btn.SOLID if _week else UiKit.Btn.OUTLINE
	_sheet.to_top()
	if Net.on:
		Net.rank(_land, _week, _answer.bind(_asked))
	else:
		_state = &"off"
	_fresh()


func _answer(res: Dictionary, which: int) -> void:
	if which != _asked:
		return                          # (he looks at another list by now)
	if Net.unshown:
		Net.unshown = false
		_note = UNSHOWN
	if not res.ok:
		_state = &"offline"
	elif (res.rows as Array).is_empty():
		_state = &"nameless" if not res.me.is_empty() and res.me.name == "" else &"empty_week" if _week else &"empty"
	else:
		_state = &"rows"
		_own = (res.me as Dictionary).duplicate()
		for r: Dictionary in res.rows:
			_rows.append(r.duplicate())
		var further: Array = res.around.filter(func(r: Dictionary) -> bool: return r.place > _rows.size())
		if not further.is_empty() and not _own.is_empty() and _own.place > _rows.size():
			if further[0].place > _rows.size() + 1:
				_rows.append({})
			for r: Dictionary in further:
				_rows.append(r.duplicate())
	_fresh()


func _fresh() -> void:
	if ui != null:
		layout()
	touch_anim(0.3)


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	var y := ui.my + 18.0
	_name = "%s · %s" % [Land.label(_land), Land.name_of(_land)]
	_name_fs = UiKit.fit(_name, UiKit.T_BODY, w - UiKit.sign_w("랭킹", UiKit.T_TITLE) - 30.0, false)
	y += UiKit.T_TITLE + 24.0
	var seg := (w - GAP * float(Land.COUNT - 1)) / float(Land.COUNT)
	for n in Land.COUNT:
		_b_lands[n].rect = Rect2(x + (seg + GAP) * float(n), y, seg, TAB_H)
	y += TAB_H + GAP
	_b_all.rect = Rect2(x, y, 150.0, TAB_H)
	_b_week.rect = Rect2(x + 150.0 + GAP, y, 170.0, TAB_H)
	_left = Cal.left_word(Cal.left_week(Cal.today())) if _week else ""
	y += TAB_H + 18.0
	if _note != "":
		_note_y = y
		y += UiKit.T_CAP + 18.0
	var low := cv.y - ui.inset_bottom - UiKit.MARGIN - BTN
	_b_close.rect = Rect2(x, low, w, BTN)
	_marks_y = y
	_marks = _meanings(w)
	if not _marks.is_empty():
		y += 32.0 * float(_marks.size()) + 6.0
	var with_own := _state == &"rows"
	_b_own.shown = with_own
	_b_own.enabled = not _own.is_empty()
	_own_r = Rect2(x, low - 14.0 - OWN_H, w, OWN_H)
	_b_own.rect = _own_r
	_list = Rect2(x, y, w, (_own_r.position.y if with_own else low) - 14.0 - y)
	_place_w = 56.0
	for r: Dictionary in _rows + [_own]:
		if not r.is_empty():
			_place_w = maxf(_place_w, UiKit.tw(_place(r), FS) + 8.0)
	_tall = 0.0
	_own_at = -1.0
	for r in _rows:
		r["y"] = _tall
		if r.has("place"):
			_measure(r, w - 8.0)
			if r.me:
				_own_at = _tall
		_tall += ROW if r.has("place") else DOTS
	if not _own.is_empty():
		_measure(_own, w - 28.0)
	_drawn = Vector2(0.0, -1.0)
	_sheet.visible = with_own
	_sheet.lay(_list, _tall)
	_b_again.shown = _state in [&"offline", &"nameless"]
	_b_again.set_label("다시 시도" if _state == &"offline" else "닉네임 정하기")
	_head = PackedStringArray()
	_more = PackedStringArray()
	if not with_own:
		_head = UiKit.lines_of(TEXT[_state][0], 34, w, false)
		if TEXT[_state].size() > 1:
			var line: String = TEXT[_state][1]
			_more = UiKit.lines_of(line % _land if "%d" in line else line, UiKit.T_BODY, w - 40.0, false, 4)
		_b_again.rect = Rect2(x + (w - 260.0) * 0.5, _list.get_center().y + 60.0, 260.0, BTN)


## The marks that are to be read in the list or in his own row, and what they mean; and what a tap on somebody else's does.
func _meanings(w: float) -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in _rows + [_own]:
		for m in _marks_of(r):
			var s: String = MEANS.get(m, "%s: 스테이지 %s 시작한 게임" % [m, m])
			if s not in out:
				out.append(s)
	var lines := UiKit.lines_of(" · ".join(out), UiKit.T_CAP, w, false, 0) if not out.is_empty() else out
	if _rows.any(func(r: Dictionary) -> bool: return r.has("place") and not r.me):
		lines.append(REPORT)
	return lines


static func _marks_of(r: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if int(r.get("from", 1)) > 1:
		out.append("%d부터" % int(r.from))
	if r.get("revived", false):
		out.append(REVIVED)
	if not r.get("timed", true):
		out.append(UNSEEN)
	return out


static func _place(r: Dictionary) -> String:
	if not r.listed:
		return "–"
	return "%s+" % _num(FAR) if r.far else _num(r.place)


static func _num(n: int) -> String:
	return str(n) if n < 1000 else "%d,%03d" % [n / 1000, n % 1000]


## 9:05, 31:20, 1:02:40
static func _time(sec: int) -> String:
	return "%d:%02d:%02d" % [sec / 3600, sec / 60 % 60, sec % 60] if sec >= 3600 else "%d:%02d" % [sec / 60, sec % 60]


## The words of a row and how large they may be. `w` = where its right edge is.
func _measure(r: Dictionary, w: float) -> void:
	r["far_word"] = "%s %d%s" % [UiKit.ROUND_WORD, r.stage, " 완료" if r.won else ""]
	r["time_word"] = _time(r.secs)
	r["low"] = " · ".join(_marks_of(r) + PackedStringArray([r.time_word]))
	r["job_word"] = JobDB.name_of(r.job) if r.job != &"" else ""
	r["hid"] = r.name == "" or (not r.me and r.name in Net.hidden)
	r["who"] = r.name if not r.hid else HID if not r.me else "가려짐, 새로 정하기 ›" if r.listed and r == _own else HID if r.listed else "닉네임을 정하면 올라갑니다 ›"
	var x := _place_w + PIC + 30.0
	r["fs"] = UiKit.fit(r.who, FS, w - x - UiKit.tw(r.far_word, FS, false) - 20.0, false, 20)


func tick(dt: float) -> void:
	var miss := Brush.missed
	super.tick(dt)
	if miss:
		_sheet.again()
	if _sheet.run(dt):
		_moved()
	if _state == &"load":
		touch_anim(0.05)


## The list stands elsewhere: is all of it drawn that can be seen?
func _moved() -> void:
	if _sheet.x < _drawn.x or _sheet.x + _list.size.y > _drawn.y:
		_sheet.again()
	touch_anim(0.05)


# --- input ------------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	if _sheet.holds(index) and not pressed:
		var down := _sheet.let_go(pos)
		if down >= 0.0:
			_tap_row(down)
		return
	super.touch(index, pos, pressed)


func tapped(pos: Vector2) -> void:
	if _state == &"rows":
		_sheet.grab(_touch, pos)


## A tap `down` px down the list: is it somebody else's row, he can report that nickname, or see one again that he had hidden.
func _tap_row(down: float) -> void:
	for r in _rows:
		if down < r.y or down >= r.y + ROW or not r.has("place") or r.me or r.name == "":
			continue
		var name: String = r.name
		if r.hid:
			BuySheet.open(ui, {"title": HID, "yes": "다시 보기", "no": "닫기", "lines": ["신고해서 이 휴대폰에서 가린 닉네임입니다. 신고는 그대로 남습니다."]}, func(yes: bool) -> void:
				if yes:
					Net.hide(name, false)
					_fresh())
		else:
			BuySheet.open(ui, {"title": name, "yes": "신고하고 가리기", "no": "닫기", "lines": ["욕설, 음란한 말, 차별하거나 괴롭히는 말, 남을 사칭하는 닉네임인가요?",
					"신고하면 이 휴대폰에서 바로 가려집니다. 여러 사람이 신고하면 모두에게 가려집니다."]}, func(yes: bool) -> void:
				if yes:
					Net.report(name, _reported)
					_fresh())
		return


func _reported(res: Dictionary) -> void:
	_note = "신고했습니다." if res.ok else "연결이 안 되어 신고하지 못했습니다. 이 휴대폰에서는 가렸습니다."
	_fresh()


func drag(index: int, pos: Vector2) -> void:
	if _sheet.drag(index, pos):
		_moved()
	else:
		super.drag(index, pos)


func release_all() -> void:
	super.release_all()
	_sheet.drop()


func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.leave_page()
		&"again":
			if _state == &"nameless":
				_name_him()
			else:
				_ask()
		&"all", &"week":
			if _week != (id == &"week"):
				_week = id == &"week"
				_ask()
		&"own":
			if _own.name == "":
				_name_him()
			elif _own_at >= 0.0:
				_sheet.at(_own_at + ROW * 0.5 - _list.size.y * 0.5)
				_moved()
		_:
			var n := int(String(id).trim_prefix("land"))
			if n != _land:
				_land = n
				_ask()


## To where he chooses a nickname, and back.
func _name_him() -> void:
	ui.open_page(&"account", {"view": &"name"})


func key(code: int) -> void:
	match code:
		KEY_ENTER, KEY_SPACE: ui.leave_page()
		KEY_LEFT, KEY_RIGHT: pressed_button(&"all" if code == KEY_LEFT else &"week")


func back() -> bool:
	ui.leave_page()
	return true


# --- drawing ----------------------------------------------------------------------------------------------------

func _draw() -> void:
	wash()
	var y := ui.my + 18.0
	UiKit.sign(self, _col.x, y, "랭킹", UiKit.T_TITLE, UiKit.INK)
	UiKit.text(self, _col.x + _col.y, y + 24.0, _name, _name_fs, UiKit.TEXT2, false, UiKit.R)
	if _left != "":
		UiKit.text(self, _col.x + _col.y, _b_week.rect.position.y + (TAB_H - UiKit.T_CAP) * 0.5, _left, UiKit.T_CAP, UiKit.GREY, false, UiKit.R)
	if _note != "":
		UiKit.text(self, _col.x, _note_y, _note, UiKit.T_CAP, UiKit.TEXT2, false)
	for i in _marks.size():
		UiKit.text(self, _col.x, _marks_y + 32.0 * float(i), _marks[i], UiKit.T_CAP, UiKit.GREY, false)
	draw_buttons()
	if _state == &"rows":
		if _own.is_empty():
			UiKit.text(self, _own_r.get_center().x, _own_r.get_center().y - UiKit.T_BODY * 0.5, "이번 주에는 내 기록이 없습니다" if _week else "이 랜드에는 내 기록이 없습니다", UiKit.T_BODY, UiKit.GREY, false, UiKit.C)
		else:
			_draw_row(self, _own, _own_r.position + Vector2(8.0, (OWN_H - ROW) * 0.5), _own_r.size.x - 28.0)
		_sheet.draw_bar(self)
		return
	if _state == &"load" and t < _t_ask + 0.4:
		return                          # (an answer that comes at once: no word flashes by)
	var c := _list.get_center()
	var top := c.y - 30.0 - 44.0 * float(_head.size()) - 36.0 * float(_more.size()) * 0.5
	for i in _head.size():
		UiKit.text(self, c.x, top + 44.0 * float(i), _head[i], 34, UiKit.INK, false, UiKit.C)
	top += 44.0 * float(_head.size()) + 10.0
	for i in _more.size():
		UiKit.text(self, c.x, top + 36.0 * float(i), _more[i], UiKit.T_BODY, UiKit.TEXT2, false, UiKit.C)


func _draw_rows(ci: CanvasItem) -> void:
	_drawn = Vector2(_sheet.x - AHEAD, _sheet.x + _list.size.y + AHEAD)
	if _drawn.x < 0.0:
		_drawn.x = 0.0
	if _drawn.y >= _tall:
		_drawn.y = INF
	for i in _rows.size():
		var r := _rows[i]
		if r.y + ROW < _drawn.x or r.y > _drawn.y:
			continue
		if not r.has("place"):
			UiKit.text(ci, _list.size.x * 0.5, r.y + 2.0, "···", UiKit.T_BTN, UiKit.GREY, false, UiKit.C)
			continue
		if r.me:
			UiKit.tile(ci, Rect2(0.0, r.y + 2.0, _list.size.x, ROW - 4.0), UiKit.SOFT, UiKit.RADIUS_S, i % UiKit.HANDS)
		_draw_row(ci, r, Vector2(0.0, r.y), _list.size.x - 8.0)


func _draw_row(ci: CanvasItem, r: Dictionary, at: Vector2, w: float) -> void:
	var x := at.x
	var mid := at.y + ROW * 0.5
	UiKit.text(ci, x + _place_w, mid - FS * 0.5, _place(r), FS, UiKit.INK if r.place <= 3 or r.me else UiKit.GREY, true, UiKit.R)
	var pic := Rect2(x + _place_w + 14.0, mid - PIC * 0.5, PIC, PIC)
	if r.job != &"":
		TallyRows.strike(ci, pic, r.job, false)
	x += _place_w + PIC + 30.0
	var up := mid - 32.0
	UiKit.text(ci, x, up + (FS - r.fs) * 0.5, r.who, r.fs, UiKit.INK if not r.hid or r == _own else UiKit.GREY, false)
	UiKit.text(ci, x, up + 38.0, r.job_word, UiKit.T_CAP, UiKit.GREY, false)
	UiKit.text(ci, at.x + w, up, r.far_word, FS, UiKit.INK, false, UiKit.R)
	UiKit.text(ci, at.x + w, up + 38.0, r.low, UiKit.T_CAP, UiKit.GREY, false, UiKit.R)
