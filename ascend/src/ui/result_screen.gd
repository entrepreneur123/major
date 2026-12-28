extends UiScreen
## Result (death, or a land's last stage won). One page on white — no HUD, nothing of the fight behind it:
##
##                      랜드 1 · 스테이지         small, grey ("시간 초과 · 랜드 1 · 스테이지" when that is what ended it)
##      [ figure ]      27  ◆ 신기록             the stage he reached, large (and the one gold mark)
##                      닌자 · 무영              the hero as he was: his job's hat and weapon (awakened if he was)
##                      06:41 · 132 처치
##                      (A) 코인 +412            what the stages of this run brought (nothing = no line)
##      랜드 2까지 2 / 3                         what this run did for the land, when it did something: a job more for the
##                                             next one, the next one open, the land finished (then with a green tick)
##      딜량                       128,340      THE WHOLE RUN'S DAMAGE, all of it on the page: a row per source, the
##      [pic] 평타           61,200   48%        biggest first (TallyRows.draw_row). A tap on a card's row opens the card
##            ━━━━━━━━━━━━━━━━━━━━━━━━          (PickDetail).
##      [pic] 그림자 베기      30,100   23%
##            ━━━━━━━━━━━
##      …                                      The list is dragged when it is longer than its place; after the last row come
##      숫자로 재지 않는 증강                     what no number is given for, and everything he picked, as tiles (a tap = PickDetail)
##      획득 효과 9 · 눌러서 자세히
##      [pic][pic×2][pic] …
##
##     새 직업: 낚시꾼 · 퀘스트 보상 2개      받기 ›    what waits to be taken by now (nothing = no line): to its page
##     (   [ad] 광고 보고 코인 두 배    )           once for a run, and only while there is an ad to see; then the line above says
##     ( 홈으로 ) (      다시 하기      )           what it has become. Ads.doubled() remembers it
## 다시 하기 is the obvious action: death → result → 다시 → fighting is two taps.

const NUM_FS := 116                # the round (lettered, G.font_tall) ...
const NUM_CAP := 0.9               # ... and how tall its figures are, in em
const ROW := 78.0                  # a row of the damage list
const TILE := 58.0                 # its picture
const GROW := 0.3                  # a bar runs out in this long
const PICK := 72.0                 # an effect's tile
const PICK_GAP := 10.0
const FIG_W := 284.0               # the figure's place, left of the words (the 낚시꾼's rod is the longest thing anyone holds)
const COIN_H := 36.0               # the line of the coins
const DOUBLE_H := 80.0             # the button that doubles them
const FIG_X := 94.0                # ... and where he stands in it

var _res: Dictionary = {}
var _stage: String = "1"
var _stage_w: float = 0.0
var _line: String = ""                 # "06:41 · 132 처치"
var _dealt: String = ""                # the run's damage ("" = none was done)
var _rows: Array[TallyRows.Row] = []   # ... and what did it
var _untold := PackedStringArray()     # the names no number is given for, in lines
var _untold_y: float = 0.0
var _record: bool = false
var _word: String = ""                 # over the number: "랜드 1 · 스테이지" (it says so when the round's time ran out)
var _news: String = ""                 # what this run did for the land ("" = nothing new)
var _news_fs: int = UiKit.T_BODY
var _won: bool = false
var _job_id: StringName = &""
var _awake: bool = false
var _who: String = ""
var _who_fs: int = UiKit.T_BODY
var _items: Array[StatSheet.Item] = []   # the build: everything he picked (copies of a stat card are one)
var _tiles: Array[Rect2] = []          # its tiles, on the sheet
var _list_y: float = 0.0
var _list_word: String = ""
var _col := Vector2(32.0, 656.0)
var _top: float = 0.0
var _news_y: float = 0.0
var _head_y: float = 0.0
var _touch: int = 0                    # the finger that is touching just now
var _sheet: DragSheet = null           # the damage and the build
var _fig_s: float = 1.55
var _fig_t: float = 0.0                # the figure's own clock
var _fig_due: float = 0.0              # s since its last picture
var _b_retry: UiKit.Btn
var _b_title: UiKit.Btn
var _b_double: UiKit.Btn
var _b_take: UiKit.Btn
var _coins: int = 0                    # what the run brought
var _coins_shown: float = 0.0          # ... as the page counts it
var _twice: bool = false               # ... and he has it twice
var _fig: FigPaint = null              # the breathing figure, on a layer of its own


## The hero's figure. It is the one thing on the page that moves all the time, so it is drawn by a
## child of its own and redrawn every frame; the page under it is drawn once and then left alone.
class FigPaint extends Control:
	var page: Control = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = Ink.mat()

	func _draw() -> void:
		if page != null:
			page.call(&"_draw_figure", self)


func setup(res: Dictionary) -> void:
	_res = res
	stirs = true
	_fig = FigPaint.new()
	_fig.page = self
	add_child(_fig)
	_fig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet = DragSheet.make(self, _draw_sheet)
	_stage = str(int(res.get("stage", 1)))
	_line = "%s · %d 처치" % [Mx.fmt_time(float(res.get("time", 0.0))), int(res.get("kills", 0))]
	if TallyPage.has_any():
		var run := Tally.of_run()
		_rows = TallyRows.of(run)
		_dealt = TallyRows.num(Tally.total(run))
	_won = bool(res.get("won", false))
	_b_title = add_button(&"title", "홈으로")
	_b_retry = add_button(&"retry", "다시 하기", UiKit.Btn.SOLID)
	_coins = int(res.get("coins", 0))
	_twice = Ads.doubled(String(res.get("rid", "")))
	_coins_shown = float(_coins * (2 if _twice else 1))
	_b_double = add_button(&"double", "코인 두 배로 받기" if Ads.none_needed() else "")
	_b_double.fs = UiKit.T_BODY
	_b_double.shown = _may_double()
	_b_double.born = 0.2
	_b_take = add_button(&"take", _ready_word(), UiKit.Btn.ROW)
	_b_take.fs = UiKit.T_BODY
	_b_take.set_value("받기 ›")
	_b_take.shown = _b_take.label != ""
	_b_take.born = 0.2
	_b_title.born = 0.2
	_b_retry.born = 0.2
	_read_land()
	if bool(res.get("late", false)):
		_word = "시간 초과 · " + _word
	_read_build()


func _may_double() -> bool:
	return _coins > 0 and not _twice and String(_res.get("rid", "")) != "" and Ads.ready(Ads.DOUBLE)


## What lies ready since this run (or an earlier one): the characters by name, the other rewards as a number. "" = nothing.
func _ready_word() -> String:
	var who := Chars.QUEST.keys().filter(func(id: StringName) -> bool: return Chars.waiting(id))
	var parts := PackedStringArray()
	if not who.is_empty():
		parts.append("새 직업: %s" % JobDB.name_of(who[0]) + (" 외 %d개" % (who.size() - 1) if who.size() > 1 else ""))
	if Quests.waiting() > who.size():
		parts.append("퀘스트 보상 %d개" % (Quests.waiting() - who.size()))
	return " · ".join(parts)


## What the run was worth: the land's record, and what it opened. (The Director stores every stage as it is won, so
## the page compares with how far the land was when the run began.)
func _read_land() -> void:
	var n := int(_res.get("land", 1))
	var began: Dictionary = _res.get("began", {})
	_word = "%s · %s" % [Land.label(n), UiKit.ROUND_WORD]
	_record = int(_res.get("stage", 1)) > maxi(int(began.get("best", 0)), 1)
	var had := int(began.get("gate", 0))
	var now := Save.gate_jobs(n).size()
	var parts := PackedStringArray()
	if _won:
		parts.append("%s 완료" % Land.label(n))
		if not bool(began.get("done", false)):
			parts.append("%s %d부터 시작" % [UiKit.ROUND_WORD, Land.SKIP])
	if now > had and had < Land.GATE_JOBS and Land.made(n + 1):
		parts.append(Land.gate_line(n + 1, now))
	_news = " · ".join(parts)
	if _won and not bool(began.get("done", false)) and int(_res.get("from", 1)) == 1:
		_b_retry.set_label("%s 1부터 다시" % UiKit.ROUND_WORD)       # (the line above has just named the new start: that one is on the home screen)


## Who he was and what he picked, from the picks the Director recorded.
func _read_build() -> void:
	_who = String(_res.get("job", ""))
	if G.player != null and G.player.job != null:
		_job_id = G.player.job.id
		_awake = G.player.job.awakened
	var picks: Array = _res.get("picks", [])
	_items = StatSheet.owned(picks, G.player)
	for it in _items:
		if it.kind == "awaken":
			_awake = true
			if it.name != "":
				_who = "%s · %s" % [_who, it.name] if _who != "" else it.name
	_list_word = "획득 효과 %d · 눌러서 자세히" % _items.size()


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var h := UiKit.BTN_H
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - h
	_b_title.rect = Rect2(_col.x, by, 208.0, h)
	_b_retry.rect = Rect2(_col.x + 208.0 + 14.0, by, _col.y - 208.0 - 14.0, h)
	_stage_w = G.font_tall.get_string_size(_stage, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NUM_FS).x
	_news_fs = UiKit.fit(_news, UiKit.T_BODY, _col.y - (34.0 if _won else 0.0), true)
	_who_fs = UiKit.fit(_who, UiKit.T_BODY, _col.y - FIG_W, false)
	_top = ui.my + 24.0
	_news_y = _top + 112.0 * _fig_s + 62.0 + (COIN_H if _coins > 0 else 0.0)
	_head_y = _news_y + (UiKit.T_BODY + 24.0 if _news != "" else 0.0)
	var y := _head_y + UiKit.T_NAME + 22.0
	var end := by - 14.0
	if _b_double.shown:
		_b_double.rect = Rect2(_col.x, end - DOUBLE_H, _col.y, DOUBLE_H)
		end -= DOUBLE_H + 14.0
	if _b_take.shown:
		_b_take.rect = Rect2(_col.x + 4.0, end - UiKit.TOUCH, _col.y - 8.0, UiKit.TOUCH)
		end -= UiKit.TOUCH + 4.0
	_lay_sheet(Rect2(_col.x, y, _col.y, end - y))


## Where everything on the sheet stands: the rows, what no number is given for, the tiles of the build.
func _lay_sheet(r: Rect2) -> void:
	var y := ROW * float(_rows.size())
	_untold = PackedStringArray()
	var names := TallyRows.untold(_rows) if not _rows.is_empty() else PackedStringArray()
	if not names.is_empty():
		_untold = UiKit.lines_of(", ".join(names), UiKit.T_CAP, r.size.x, false, 0)
		_untold_y = y + 16.0
		y = _untold_y + 34.0 + 32.0 * float(_untold.size())
	_tiles.clear()
	if not _items.is_empty():
		_list_y = y + (18.0 if y > 0.0 else 0.0)
		y = _list_y + UiKit.T_CAP + 16.0
		var per_row := maxi(1, int(floorf((r.size.x + PICK_GAP) / (PICK + PICK_GAP))))
		for i in _items.size():
			_tiles.append(Rect2((PICK + PICK_GAP) * float(i % per_row), y + (PICK + PICK_GAP) * float(i / per_row), PICK, PICK))
		y = _tiles[-1].end.y + 6.0
	_sheet.lay(r, y)


func opened() -> void:
	lock_until = 0.45                     # a thumb still mashing must not restart by accident
	anim_until = 0.9
	Sfx.play(&"ui_flip", 0.7)


func tick(dt: float) -> void:
	var miss := Brush.missed
	super.tick(dt)
	if miss or t < anim_until + 0.1:
		_sheet.again()
	if _sheet.run(dt):
		touch_anim(0.05)
	if _b_double.shown != _may_double() and not Ads.showing and _down_btn == null:
		_b_double.shown = not _b_double.shown       # (an ad has come, or the last one has gone)
		layout()
		_sheet.again()
		touch_anim(0.2)
	var want := float(_coins * (2 if _twice else 1))
	if _coins_shown != want:
		_coins_shown = move_toward(_coins_shown, want, maxf(float(_coins), 1.0) * dt / GROW)
		touch_anim(0.05)
	if _fig != null and over == null:
		_fig_due += dt                    # the figure breathes (and holds still under a detail sheet)
		if ui.stale(_fig_due):
			_fig_t += _fig_due
			_fig_due = 0.0
			_fig.queue_redraw()


func _draw_figure(ci: CanvasItem) -> void:
	if _job_id != &"" and t >= 0.05:
		CardArt.figure(ci, _job_id, Vector2(_col.x + FIG_X, _top + 118.0 * _fig_s), _fig_s, _fig_t, _awake)


# --- input ------------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	if _sheet.holds(index) and not pressed:
		var at := _sheet.let_go(pos)
		if at >= 0.0:
			_tap(Vector2(pos.x - _sheet.position.x, at))
		return
	super.touch(index, pos, pressed)


## A finger that hit no button: it is the sheet's, if it is on it.
func tapped(pos: Vector2) -> void:
	_sheet.grab(_touch, pos)


func drag(index: int, pos: Vector2) -> void:
	if _sheet.drag(index, pos):
		touch_anim(0.05)
	else:
		super.drag(index, pos)


## A tap on the sheet: a card's row or its tile opens the card.
func _tap(at: Vector2) -> void:
	var row := int(at.y / ROW)
	if row < _rows.size():
		for i in _items.size():
			if _items[i].key == String(_rows[row].key):
				PickDetail.open(self, _items, i)
				return
		return
	for i in _tiles.size():
		if _tiles[i].grow(PICK_GAP * 0.5).has_point(at):
			PickDetail.open(self, _items, i)
			return


func release_all() -> void:
	super.release_all()
	_sheet.drop()


## (the tests) the end of the list
func to_end() -> void:
	_sheet.to_end()


func pressed_button(id: StringName) -> void:
	if id == &"retry":
		Sfx.play(&"ui_confirm")
		ui.restart()
	elif id == &"title":
		ui.go_title()
	elif id == &"take":
		ui.go_title()
		ui.open_page(&"quests", {"ready": true})
	elif id == &"double":
		Ads.show(Ads.DOUBLE, _seen)


## The ad is over: seen to its end, the run's coins come in once more.
func _seen(ok: bool) -> void:
	if ok and Ads.take_double(String(_res.get("rid", "")), _coins) > 0:
		_twice = true
		Sfx.play(&"ui_confirm")
		G.haptic(2)


func key(code: int) -> void:
	if t >= lock_until and (code == KEY_ENTER or code == KEY_SPACE):
		ui.restart()


func back() -> bool:
	ui.go_title()
	return true


# --- drawing ----------------------------------------------------------------------------------------------------

func _draw() -> void:
	wash()
	var x := _col.x + FIG_W
	var y := _top + 4.0
	# the round he reached, who he was, how long and how many
	UiKit.text(self, x, y, _word, UiKit.T_CAP, UiKit.GREY, false)
	y += UiKit.T_CAP + 2.0
	if t >= 0.05:
		var s := lerpf(1.18, 1.0, UiKit.pop(UiKit.prog(t, 0.05, UiKit.DUR_IN)))
		draw_set_transform(Vector2(x + _stage_w * 0.5, y + NUM_FS * 0.5), 0.0, Vector2(s, s))
		draw_string(G.font_tall, Vector2(-_stage_w * 0.5, NUM_CAP * float(NUM_FS) * 0.5), _stage, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NUM_FS, UiKit.INK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _record and t >= 0.22:
		# 신기록: the one gold mark of the page, beside the number
		var rs := UiKit.pop(UiKit.prog(t, 0.22, UiKit.DUR_IN))
		var rx := x + _stage_w + 26.0
		var ry := y + NUM_FS * 0.5 - UiKit.T_BODY * 0.5
		CardArt.paint(self, &"tier2", Vector2(rx + 10.0, ry + UiKit.T_BODY * 0.5), 28.0 * rs, UiKit.INK, 0.0, 2.0)
		UiKit.text(self, rx + 30.0, ry, "신기록", UiKit.T_BODY, UiKit.a(UiKit.INK, rs), true)
	y += NUM_FS + 8.0
	if t < 0.12:
		return
	var e := UiKit.out(UiKit.prog(t, 0.12, 0.12))
	UiKit.text(self, x, y, _who, _who_fs, UiKit.a(UiKit.INK, e), false)
	UiKit.text(self, x, y + UiKit.T_BODY + 10.0, _line, UiKit.T_CAP, UiKit.a(UiKit.GREY, e), false)
	if _coins > 0:
		var cy := y + UiKit.T_BODY + 10.0 + UiKit.T_CAP + 14.0
		MetaArt.cur(self, Acct.COIN, Vector2(x + 14.0, cy + UiKit.T_BODY * 0.5), 32.0)
		UiKit.text(self, x + 38.0, cy, "코인 +%s%s" % [MetaArt.num(roundi(_coins_shown)), " · 두 배" if _twice else ""], UiKit.T_BODY, UiKit.a(UiKit.INK, e), true)
	if _news != "":
		UiKit.text(self, _col.x + (34.0 if _won else 0.0), _news_y, _news, _news_fs, UiKit.a(UiKit.INK, e), true)
		if _won:
			UiKit.check(self, Vector2(_col.x + 13.0, _news_y + _news_fs * 0.5), 13.0, UiKit.DONE, UiKit.pop(UiKit.prog(t, 0.2, UiKit.DUR_IN)))
	if _dealt != "":
		UiKit.sign(self, _col.x, _head_y - 8.0, "딜량", UiKit.T_NAME + 14, UiKit.a(UiKit.INK, e))
		UiKit.text(self, _col.x + _col.y, _head_y, _dealt, UiKit.T_NAME, UiKit.a(UiKit.INK, e), false, UiKit.R)
		UiKit.rule(self, _col.x, _col.x + _col.y * e, _head_y + UiKit.T_NAME + 12.0, UiKit.INK, UiKit.LINE)
	if _b_take.shown and t >= _b_take.born:
		UiKit.rule(self, _col.x, _col.x + _col.y, _b_take.rect.position.y, UiKit.FAINT, 2.0)
	draw_buttons()
	if _b_double.shown and _b_double.label == "" and t >= _b_double.born:
		SheetPage.ad_word(self, _b_double, "광고 보고 코인 두 배", UiKit.T_BODY)
	_sheet.draw_bar(self)


func _draw_sheet(ci: CanvasItem) -> void:
	if t < 0.12:
		return
	var w := _sheet.size.x
	for i in _rows.size():
		var born := 0.14 + 0.03 * float(mini(i, 12))
		if t >= born:
			TallyRows.draw_row(ci, _rows[i], ROW * float(i) + 8.0, w, TILE, _rows[0].dmg, UiKit.out(UiKit.prog(t, born, GROW)))
	if not _untold.is_empty():
		UiKit.text(ci, 0.0, _untold_y, "숫자로 재지 않는 증강", UiKit.T_CAP, UiKit.GREY, false)
		for i in _untold.size():
			UiKit.text(ci, 0.0, _untold_y + 34.0 + 32.0 * float(i), _untold[i], UiKit.T_CAP, UiKit.TEXT2, false)
	if not _items.is_empty():
		UiKit.text(ci, 0.0, _list_y, _list_word, UiKit.T_CAP, UiKit.GREY, false)
	for i in _tiles.size():
		StatSheet.draw_tile(ci, _tiles[i], _items[i])
