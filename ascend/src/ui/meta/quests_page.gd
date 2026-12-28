extends UiScreen
## 퀘스트: what playing earns besides the coins of the stages (Quests), and the quests that give a character (Chars.QUEST).
##
##     퀘스트                        ● 1,240  ◆ 85
##     [ 오늘 1 ][ 이번 주 ][ 직업 ][ 업적 2 ]       a number = so many rewards wait there
##     5시간 남음                                   until when today's (this week's) can be taken
##     ╭─────────────────────────────────────╮
##     │ 보스 스테이지 3번 깨기          ● 150  ◆ 5 │    done: 받기 stands where the reward stood, and a touch anywhere on the
##     │ ▬▬▬▬▬▬▬▬▬▬▬▬▬─────────          2 / 3   │    row takes it; taken: it has its tick, is grey and goes to the end
##     ╰─────────────────────────────────────╯
##     (  닫기  ) (        모두 받기        )       everything that waits under the open tab
##
## A row of 직업 says who it gives; it opens the page of that character (jobs_page), one whose quest is done takes him there. What is taken flies up to
## what he has, and that counts up: half a second, one sound.

const GAP := 10.0
const TAB_H := 68.0
const BTN := 88.0
const ROW_H := 134.0
const PAD := 22.0
const FLY := 0.42                  # s a coin is under way ...
const EACH := 0.045                # ... and so much later the next one leaves
const FLOCK := 5
const COUNT := 0.5
const TAKE_W := 150.0              # 받기 on a row
const SHIRT := 34.0                # the little shirt before the name of a skin
const LEAN := {&"fisher": -20.0, &"medic": -14.0, &"cook": -6.0, &"axe": 10.0}       # what he holds out needs room in his corner

enum { TODAY, WEEK, JOBS, FEATS }
const TABS: Array[String] = ["오늘", "이번 주", "직업", "업적"]

## The coins on their way fly over the list, and that is a layer of its own.
class Air extends Control:
	var page: UiScreen

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = Ink.mat()

	func _draw() -> void:
		page.call(&"_draw_fly", self)


static var _tab := TODAY           # (the page comes back as it was left)

var _col := Vector2(32.0, 656.0)
var _head_at := Vector2.ZERO
var _left_at := Vector2.ZERO
var _left := ""
var _day := 0                      # the day the lists are of
var _look := 0.0                   # when the clock is looked at again
var _rows: Array[Dictionary] = []  # what the open tab lists: a quest and "fs" = the size its text fits at
var _list: DragSheet
var _touch := 0
var _b_tabs: Array[UiKit.Btn] = []
var _b_close: UiKit.Btn
var _b_all: UiKit.Btn
var _had := {}                     # currency -> what the header counts up from
var _pay_t := -9.0                 # when something was taken
var _fly: Array[Dictionary] = []   # {"cur", "from", "at"}
var _air: Air
var _home := {}                    # currency -> where it stands in the header


## `args`: {"tab"} opens that one, {"ready": true} the first in which something waits, the characters before all others.
func setup(args: Dictionary = {}) -> void:
	_tab = clampi(int(args.get("tab", _tab)), TODAY, FEATS)
	if args.has("ready"):
		for i: int in [FEATS, WEEK, TODAY, JOBS]:
			_tab = i if waiting(i) > 0 else _tab
	for i in TABS.size():
		var b := add_button(StringName("tab%d" % i), TABS[i])
		b.fs = UiKit.T_BODY
		_b_tabs.append(b)
	_b_close = add_button(&"close", "닫기")
	_b_all = add_button(&"all", "모두 받기", UiKit.Btn.SOLID)
	_list = DragSheet.make(self, _draw_rows)
	_air = Air.new()
	_air.page = self
	add_child(_air)
	_had = {Acct.COIN: Acct.have(Acct.COIN), Acct.GEM: Acct.have(Acct.GEM)}


## What the tab `tab` lists: open rewards first, then what is still to be done, then what was taken.
static func rows_of(tab: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	match tab:
		TODAY:
			all = Quests.daily()
		WEEK:
			all = Quests.weekly()
		JOBS:
			for grade in Rarity.COUNT:
				for id: StringName in JobDB.playable():
					if JobDB.rarity(id) != grade or not Chars.has_quest(id):
						continue
					var at := Chars.quest_at(id)
					all.append({"id": id, "text": Chars.quest_text(id), "at": at[0], "of": at[1], "done": Chars.quest_done(id), "got": Chars.open(id), "pay": {}})
		FEATS:
			for f in Quests.feats():
				f["got"] = f.over
				f["done"] = f.done or f.over
				all.append(f)
	var out: Array[Dictionary] = []
	for turn in 3:
		for q in all:
			if turn == (2 if q.got else 0 if q.done else 1):
				out.append(q)
	return out


static func waiting(tab: int) -> int:
	return rows_of(tab).filter(func(q: Dictionary) -> bool: return q.done and not q.got).size()


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	_head_at = Vector2(x, ui.my + 18.0)
	var y := _head_at.y + UiKit.T_TITLE + 22.0
	var tw := (w - GAP * 3.0) / 4.0
	for i in _b_tabs.size():
		_b_tabs[i].rect = Rect2(x + (tw + GAP) * float(i), y, tw, TAB_H)
	_left_at = Vector2(x + 4.0, y + TAB_H + 18.0)
	var cw := floorf(w * 0.3)
	_b_close.rect = Rect2(x, bottom - BTN, cw, BTN)
	_b_all.rect = Rect2(x + cw + GAP, bottom - BTN, w - cw - GAP, BTN)
	_read()


## The lists anew: something was taken, another tab, another day.
func _read() -> void:
	_rows = rows_of(_tab)
	for q in _rows:
		q["fs"] = UiKit.fit(String(q.text), UiKit.T_CAP if _tab == JOBS else UiKit.T_BODY, _text_w(q), false, 18)
	for i in _b_tabs.size():
		var n := waiting(i)
		_b_tabs[i].set_label(TABS[i] if n == 0 else "%s %d" % [TABS[i], n])
		_b_tabs[i].look = UiKit.Btn.SOLID if i == _tab else UiKit.Btn.OUTLINE
	_b_all.enabled = waiting(_tab) > 0
	_day = int(Quests.day().n)
	_say_left()
	var top := _left_at.y + (UiKit.T_CAP + 16.0 if _left != "" else 0.0)
	_list.lay(Rect2(_col.x, top, _col.y, _b_close.rect.position.y - 20.0 - top), float(_rows.size()) * (ROW_H + GAP) - GAP)


func _say_left() -> void:
	match _tab:
		TODAY:
			_left = "%s · 받지 않은 보상은 사라집니다" % Cal.left_word(Cal.left_day(_day))
		WEEK:
			_left = "%s · 받지 않은 보상은 사라집니다" % Cal.left_word(Cal.left_week(_day))
		JOBS:
			_left = "끝내면 그 직업을 받습니다"
		_:
			_left = "단계마다 한 번씩 받습니다"


## The room a row's text has: what it pays stands beside it, or (직업) the button that takes him, or the tick.
func _text_w(q: Dictionary) -> float:
	return _col.y - PAD * 2.0 - _lead() - (_pay_w(q.pay) + 24.0 if _tab != JOBS else TAKE_W + 20.0 if q.done and not q.got else 48.0 if q.got else 0.0)


func _lead() -> float:
	return 92.0 if _tab == JOBS else 0.0


static func _pay_w(pay: Dictionary) -> float:
	var w := 0.0
	for cur: StringName in [Acct.COIN, Acct.GEM]:
		if pay.has(String(cur)):
			w += MetaArt.price_w(int(pay[String(cur)]), UiKit.T_BODY) + 16.0
	if pay.has("skin"):
		w += SHIRT + UiKit.tw(Skins.name_of(pay.skin), UiKit.T_CAP, false) + 16.0
	return w


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	for b in buttons:
		b.born = 0.0


func tick(dt: float) -> void:
	var miss := Brush.missed
	super.tick(dt)
	if miss:
		_list.again()
	if _list.run(dt):
		touch_anim(0.05)
	if _tab == JOBS and t > UiKit.DUR_IN and Engine.get_process_frames() % 2 == 0:
		for q in _rows:
			if not JobDB.known(q.id):
				JobDB.proto(q.id)          # (its figure: one a frame, a job takes long enough to load to be seen)
				_list.again()
				break
	if t >= _look:                         # midnight may pass while he looks at it
		_look = t + 1.0
		var was := _left
		if int(Quests.day().n) != _day:
			_read()
			_list.to_top()
			touch_anim(0.1)
		_say_left()
		if _left != was:
			queue_redraw()
	if not _fly.is_empty():
		_air.queue_redraw()
		if t - float(_fly[-1].at) > FLY:
			_fly.clear()


# --- taking -----------------------------------------------------------------------------------------------------

## `all`: every step of a feat that is ready, not only the one that is open.
func _take(rows: Array[Dictionary], all: bool = false) -> void:
	if rows.is_empty():
		return
	var skins: Array[StringName] = []
	var before := {Acct.COIN: Acct.have(Acct.COIN), Acct.GEM: Acct.have(Acct.GEM)}
	_fly.clear()
	for q in rows:
		var mid := Vector2(_col.x + _col.y - 110.0, clampf(_list.position.y + _row(_rows.find(q)).get_center().y - _list.x, _list.position.y, _list.position.y + _list.size.y))
		var pay := {}
		match _tab:
			TODAY:
				pay = Quests.claim(&"day", q.id)
			WEEK:
				pay = Quests.claim(&"week", q.id)
			JOBS:
				Chars.claim(q.id)
			FEATS:
				var step := Quests.claim_feat(q.id)
				while not step.is_empty():
					if step.has("skin"):
						skins.append(step.skin)
					pay.merge(step)
					step = Quests.claim_feat(q.id) if all else {}
		for cur: StringName in [Acct.COIN, Acct.GEM]:
			if pay.has(String(cur)):
				for i in FLOCK:
					_fly.append({"cur": cur, "from": mid + Vector2(float(i * 37 % 60) - 30.0, float(i * 23 % 40) - 20.0), "at": t + EACH * float(i)})
	_fly.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	_had = before
	_pay_t = t + FLY * 0.6
	Sfx.play(&"ui_ready", 0.8)
	G.haptic(1)
	_read()
	touch_anim(FLY + EACH * FLOCK + COUNT)
	_show_skins(skins)


## A skin came with it: what it is, and whether he puts it on now. One after the other.
func _show_skins(ids: Array[StringName]) -> void:
	if ids.is_empty():
		return
	var id: StringName = ids.pop_front()
	BuySheet.open(ui, {"skin": id, "title": "%s: 받았습니다" % Skins.name_of(id), "chip": Skins.grade_of(id), "yes": "입기", "no": "닫기",
		"lines": ["업적으로 받은 꾸미기입니다. 꾸미기에서 언제든 입을 수 있습니다."]}, func(yes: bool) -> void:
			if yes:
				Skins.wear(int(Skins.row(id).slot), id)
				Sfx.play(&"ui_confirm")
			_show_skins(ids))


func _tap_row(y: float) -> void:
	for i in _rows.size():
		if not _row(i).has_point(Vector2(1.0, y)):
			continue
		var q := _rows[i]
		if _tab == JOBS:
			Sfx.play(&"ui_tap", 0.6)
			ui.open_page(&"jobs", {"id": q.id, "take": q.done and not q.got})
		elif q.done and not q.got:
			_take([q])
		return


# --- input --------------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	if _list.holds(index) and not pressed:
		var y := _list.let_go(pos)
		if y >= 0.0:
			_tap_row(y)
		return
	super.touch(index, pos, pressed)


func drag(index: int, pos: Vector2) -> void:
	if _list.drag(index, pos):
		touch_anim(0.05)
	else:
		super.drag(index, pos)


func release_all() -> void:
	super.release_all()
	_list.drop()


func tapped(pos: Vector2) -> void:
	_list.grab(_touch, pos)


func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.leave_page()
			return
		&"all":
			_take(_rows.filter(func(q: Dictionary) -> bool: return q.done and not q.got), true)
		_:
			_tab = int(String(id).substr(3))
			_list.to_top()
			_read()
	touch_anim(0.25)


func key(code: int) -> void:
	if code == KEY_LEFT or code == KEY_RIGHT:
		pressed_button(StringName("tab%d" % posmod(_tab + (-1 if code == KEY_LEFT else 1), TABS.size())))


func back() -> bool:
	ui.leave_page()
	return true


# --- drawing --------------------------------------------------------------------------------------------------------

func _row(i: int) -> Rect2:
	return Rect2(0.0, (ROW_H + GAP) * float(i), _col.y, ROW_H)


func _draw() -> void:
	wash()
	UiKit.sign(self, _head_at.x, _head_at.y, "퀘스트", UiKit.T_TITLE, UiKit.INK)
	var u := UiKit.out(UiKit.prog(t, _pay_t, COUNT))
	var right := _col.x + _col.y
	var y := _head_at.y + (float(UiKit.T_TITLE) - UiKit.T_BODY) * 0.5
	for cur: StringName in [Acct.GEM, Acct.COIN]:
		var n := roundi(lerpf(float(_had[cur]), float(Acct.have(cur)), u))
		MetaArt.price(self, right, y, cur, n, UiKit.T_BODY, UiKit.INK, UiKit.R)
		right -= MetaArt.price_w(n, UiKit.T_BODY)
		_home[cur] = Vector2(right + UiKit.T_BODY * 0.55, y + UiKit.T_BODY * 0.5)
		right -= 22.0
	UiKit.text(self, _left_at.x, _left_at.y, _left, UiKit.T_CAP, UiKit.GREY, false)
	_list.draw_bar(self)
	draw_buttons()


func _draw_fly(ci: CanvasItem) -> void:
	for f in _fly:
		var u := UiKit.prog(t, f.at, FLY)
		if u > 0.0 and u < 1.0:
			var k := u * u * (3.0 - 2.0 * u)
			var p: Vector2 = (f.from as Vector2).lerp(_home[f.cur], k) + Vector2(-46.0 * sin(u * PI), 0.0)
			MetaArt.cur(ci, f.cur, p, lerpf(30.0, 24.0, u))


func _draw_rows(ci: CanvasItem) -> void:
	for i in _rows.size():
		_draw_row(ci, _row(i), _rows[i])


func _draw_row(ci: CanvasItem, r: Rect2, q: Dictionary) -> void:
	var got: bool = q.got
	var wait: bool = q.done and not got
	var ink := UiKit.GREY if got else UiKit.INK
	UiKit.panel(ci, r.grow(-2.0), UiKit.SOFT if got else UiKit.PAPER, UiKit.FAINT if got else UiKit.INK, UiKit.LINE, UiKit.RADIUS_S)
	var x := r.position.x + PAD
	var right := r.end.x - PAD
	var y := r.position.y + 24.0
	if _tab == JOBS:
		if JobDB.known(q.id):
			CardArt.figure(ci, q.id, Vector2(x + 34.0 + float(LEAN.get(q.id, 0.0)), r.end.y - 22.0), 0.7, 0.0)
		x += _lead()
		var who := JobDB.name_of(q.id)
		UiKit.text(ci, x, y - 6.0, who, UiKit.T_BODY, ink, false)
		Rarity.chip(ci, x + UiKit.tw(who, UiKit.T_BODY, false) + 14.0, y - 7.0, JobDB.rarity(q.id), 18)
		y += 30.0
	UiKit.text(ci, x, y + float(UiKit.T_BODY - int(q.fs)) * 0.5, String(q.text), int(q.fs), ink, false)
	var by := r.end.y - 38.0
	if wait:
		var slab := Rect2(right - TAKE_W, r.get_center().y - 34.0, TAKE_W, 68.0)
		UiKit.slab(ci, slab, UiKit.DONE)
		UiKit.text(ci, slab.get_center().x - 6.0, slab.get_center().y - float(UiKit.T_BODY) * 0.5, "받기", UiKit.T_BODY, UiKit.PAPER, false, UiKit.C)
		right = slab.position.x - 20.0
		_draw_pay(ci, x, by - 8.0, q.pay, UiKit.L)
		return
	if got:
		UiKit.check(ci, Vector2(right - 16.0, r.get_center().y), 15.0, UiKit.DONE)
		UiKit.text(ci, x, by - 6.0, "내 직업" if _tab == JOBS else "모두 달성" if _tab == FEATS else "받음", UiKit.T_CAP, UiKit.GREY, false)
		return
	_draw_pay(ci, right, y, q.pay, UiKit.R)
	var count := "%s / %s" % [TallyRows.num(q.at), TallyRows.num(q.of)]
	var cw := UiKit.tw(count, UiKit.T_CAP, false)
	UiKit.bar(ci, Rect2(x, by, right - x - cw - 18.0, 14.0), float(q.at) / maxf(float(q.of), 1.0), UiKit.INK)
	UiKit.text(ci, right, by - 4.0, count, UiKit.T_CAP, UiKit.INK, false, UiKit.R)


func _draw_pay(ci: CanvasItem, x: float, y: float, pay: Dictionary, align: int) -> void:
	x -= _pay_w(pay) - 16.0 if align == UiKit.R else 0.0
	for cur: StringName in [Acct.COIN, Acct.GEM]:
		if pay.has(String(cur)):
			var n := int(pay[String(cur)])
			MetaArt.price(ci, x, y, cur, n, UiKit.T_BODY)
			x += MetaArt.price_w(n, UiKit.T_BODY) + 16.0
	if pay.has("skin"):
		MetaArt.shirt(ci, Vector2(x + 14.0, y + float(UiKit.T_BODY) * 0.5), 30.0)
		UiKit.text(ci, x + SHIRT, y + float(UiKit.T_BODY - UiKit.T_CAP) * 0.5, Skins.name_of(pay.skin), UiKit.T_CAP, Rarity.ink(Skins.grade_of(pay.skin)), false)
