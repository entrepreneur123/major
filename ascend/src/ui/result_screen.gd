extends UiScreen
## Result (death, or a land's last stage won). One quiet page on white — no HUD, nothing of the fight behind it:
##
##              [ figure ]            the hero as he was: his job's hat and weapon (awakened if he was)
##               닌자 · 무영             small, grey
##            랜드 1 · 스테이지           small, grey ("시간 초과 · 랜드 1 · 스테이지" when that is what ended it)
##                  9                 the stage he reached, large          ◆ 신기록 (the one gold mark)
##             랜드 2까지 2 / 3          what this run did for the land, when it did something: a job more for the
##                                    next one, the next one open, the land finished (then with a green tick)
##            06:41     132
##             시간      처치    딜량 ›  the run's numbers; 딜량 opens what did it (TallyPage)
##      획득 효과 9 · 눌러서 자세히     small, grey
##        [pic][pic×2][pic][+4]       the build, as the pause page shows it (StatSheet's tiles): a tap
##                                    opens the effect in full (PickDetail), "+4" turns the list's page
##
##     ( 타이틀 ) (        다시        )
## 다시 is the obvious action: death → result → 다시 → fighting is two taps.

const NUM_FS := 144                # the round
const PICK := 72.0                 # an effect's tile
const PICK_GAP := 10.0
const PICK_ROWS := 2
const FIG_GAP := 24.0              # feet → the job's name, per unit of the figure's scale (a chain's weight hangs under the feet)

var _res: Dictionary = {}
var _stage: String = "1"
var _stage_w: float = 0.0
var _time: String = ""
var _kills: String = ""
var _dealt: String = ""                # the run's damage ("" = none was done)
var _dealt_at := Rect2()
var _record: bool = false
var _record_w: float = 0.0
var _word: String = ""                 # over the number: "랜드 1 · 스테이지" (it says so when the round's time ran out)
var _word_w: float = 0.0
var _news: String = ""                 # what this run did for the land ("" = nothing new)
var _news_fs: int = UiKit.T_BODY
var _news_w: float = 0.0
var _won: bool = false
var _job_id: StringName = &""
var _awake: bool = false
var _accent: Color = UiKit.INK
var _who: String = ""
var _who_w: float = 0.0
var _items: Array[StatSheet.Item] = []   # the build: everything he picked (copies of a stat card are one)
var _tiles: Array[Rect2] = []          # the tiles on this page of the list, for _items[_first …]
var _first: int = 0
var _more: int = 0                     # items this page of the list leaves out: "+N" in _more_at
var _more_at := Rect2()
var _list_y: float = 0.0
var _list_word: String = ""
var _list_w: float = 0.0
var _flat: bool = false                # the list's page was turned: its tiles do not pop in again
var _per_row: int = 7
var _cx: float = 360.0
var _top: float = 0.0
var _fig_s: float = 1.3
var _fig_t: float = 0.0                # the figure's own clock
var _b_retry: UiKit.Btn
var _b_title: UiKit.Btn
var _fig: FigPaint = null              # the breathing figure, on a layer of its own


## The hero's figure. It is the one thing on the page that moves all the time, so it is drawn by a
## child of its own and redrawn every frame; the page under it (the numbers, the pictures of the
## build) is drawn once and then left alone.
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
	_stage = str(int(res.get("stage", 1)))
	_time = Mx.fmt_time(float(res.get("time", 0.0)))
	_kills = str(int(res.get("kills", 0)))
	if TallyPage.has_any():
		_dealt = TallyRows.num(Tally.total(Tally.of_run()))
	_won = bool(res.get("won", false))
	_b_title = add_button(&"title", "홈으로")
	_b_retry = add_button(&"retry", "다시 하기", UiKit.Btn.SOLID)
	_b_title.born = 0.2
	_b_retry.born = 0.2
	_read_land()
	if bool(res.get("late", false)):
		_word = "시간 초과 · " + _word
	_read_build()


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
			parts.append("%s %d부터 시작 가능" % [UiKit.ROUND_WORD, Land.SKIP])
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
	_accent = CardArt.accent_of(_job_id)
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
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_cx = cv.x * 0.5
	var h := UiKit.BTN_H
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - h
	_b_title.rect = Rect2(col.x, by, 208.0, h)
	_b_retry.rect = Rect2(col.x + 208.0 + 14.0, by, col.y - 208.0 - 14.0, h)
	_stage_w = UiKit.tw(_stage, NUM_FS, false)
	_record_w = UiKit.tw("신기록", UiKit.T_BODY, false)
	_word_w = UiKit.tw(_word, UiKit.T_CAP, false)
	_news_fs = UiKit.fit(_news, UiKit.T_BODY, col.y - 40.0, false)
	_news_w = UiKit.tw(_news, _news_fs, false)
	_who_w = UiKit.tw(_who, UiKit.T_BODY, false)
	_per_row = maxi(1, int(floorf((col.y + PICK_GAP) / (PICK + PICK_GAP))))
	_list_w = UiKit.tw(_list_word, UiKit.T_CAP, false)
	var rows := mini(PICK_ROWS, int(ceilf(float(_items.size()) / float(_per_row))))
	# the block is centred in what is left above the buttons
	_fig_s = clampf(cv.y / 760.0, 1.6, 2.0)
	var block := _block_h(rows)
	_top = maxf(ui.my + 24.0, (ui.my + by - 24.0 - block) * 0.5)
	_list_y = _top + block - (rows * PICK + (rows - 1) * PICK_GAP)
	_place_tiles()
	var nums := _top + block - UiKit.T_NAME - 6.0 - UiKit.T_CAP - (36.0 + UiKit.T_CAP + 14.0 + _top + block - _list_y if rows > 0 else 0.0)
	_dealt_at = Rect2(_cx + 184.0 - 88.0, nums - 14.0, 176.0, 96.0)


## The tiles of this page of the list. When not everything fits, the last cell is the "+N" that turns it.
func _place_tiles() -> void:
	_tiles.clear()
	var room := _per_row * PICK_ROWS
	if _first >= _items.size():
		_first = 0
	var paged := _items.size() > room
	var shown := mini(_items.size() - _first, room - 1 if paged else room)
	_more = _items.size() - shown if paged else 0
	var cells := shown + (1 if paged else 0)
	# two rows share the tiles evenly (5 + 4, never 8 + 1)
	var row_n := _per_row if cells > room - 2 else (ceili(cells * 0.5) if cells > _per_row else maxi(1, cells))
	for i in cells:
		var row := i / row_n
		var in_row := mini(row_n, cells - row * row_n)
		var x := _cx - (in_row * PICK + (in_row - 1) * PICK_GAP) * 0.5
		var r := Rect2(x + (PICK + PICK_GAP) * (i % row_n), _list_y + (PICK + PICK_GAP) * row, PICK, PICK)
		if i < shown:
			_tiles.append(r)
		else:
			_more_at = r


func _block_h(rows: int) -> float:
	var hh := 112.0 * _fig_s + FIG_GAP * _fig_s + UiKit.T_BODY + 44.0 + UiKit.T_CAP + 2.0 + NUM_FS + 26.0 + UiKit.T_NAME + 6.0 + UiKit.T_CAP
	if _news != "":
		hh += UiKit.T_BODY + 26.0
	if rows > 0:
		hh += 36.0 + UiKit.T_CAP + 14.0 + rows * PICK + (rows - 1) * PICK_GAP
	return hh


func opened() -> void:
	lock_until = 0.45                     # a thumb still mashing must not restart by accident
	anim_until = 0.9                      # the last picture of a full build has landed by then
	Sfx.play(&"ui_flip", 0.7)


func tick(dt: float) -> void:
	super.tick(dt)
	if _fig != null and over == null:
		_fig_t += dt                      # the figure breathes (and holds still under a detail sheet)
		_fig.queue_redraw()


func _draw_figure(ci: CanvasItem) -> void:
	if _job_id != &"" and t >= 0.05:
		CardArt.figure(ci, _job_id, Vector2(_cx - 5.0 * _fig_s, _top + 112.0 * _fig_s), _fig_s, _fig_t, _awake)


func tapped(pos: Vector2) -> void:
	if _more > 0 and _more_at.grow(PICK_GAP * 0.5).has_point(pos):
		_first += _tiles.size()
		_flat = true
		_place_tiles()
		Sfx.play(&"ui_tap", 0.5)
		touch_anim(0.05)
		return
	if _dealt != "" and _dealt_at.has_point(pos):
		Sfx.play(&"ui_tap", 0.5)
		TallyPage.open(ui, self, true)
		return
	for i in _tiles.size():
		if _tiles[i].grow(PICK_GAP * 0.5).has_point(pos):
			PickDetail.open(self, _items, _first + i)
			return


func pressed_button(id: StringName) -> void:
	if id == &"retry":
		Sfx.play(&"ui_confirm")
		ui.restart()
	elif id == &"title":
		ui.go_title()


func key(code: int) -> void:
	if t >= lock_until and (code == KEY_ENTER or code == KEY_SPACE):
		ui.restart()


func back() -> bool:
	ui.go_title()
	return true


func _draw() -> void:
	wash()
	var y := _top
	# who he was
	var fh := 112.0 * _fig_s              # the figure itself: _draw_figure, on its own layer
	y += fh + FIG_GAP * _fig_s
	UiKit.text(self, _cx, y, _who, UiKit.T_BODY, UiKit.GREY, false, UiKit.C, _who_w)
	y += UiKit.T_BODY + 44.0
	# the round he reached
	UiKit.text(self, _cx, y, _word, UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _word_w)
	y += UiKit.T_CAP + 2.0
	if t >= 0.05:
		var s := lerpf(1.18, 1.0, UiKit.pop(UiKit.prog(t, 0.05, UiKit.DUR_IN)))
		draw_set_transform(Vector2(_cx, y + NUM_FS * 0.5), 0.0, Vector2(s, s))
		UiKit.text(self, 0.0, -NUM_FS * 0.5, _stage, NUM_FS, UiKit.INK, false, UiKit.C, _stage_w)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _record and t >= 0.22:
		# 신기록: the one gold mark of the page, beside the number
		var rs := UiKit.pop(UiKit.prog(t, 0.22, UiKit.DUR_IN))
		var rx := _cx + _stage_w * 0.5 + 30.0
		var ry := y + NUM_FS * 0.5 - UiKit.T_BODY * 0.5
		CardArt.paint(self, &"tier2", Vector2(rx + 10.0, ry + UiKit.T_BODY * 0.5), 28.0 * rs, UiKit.INK, 0.0, 2.0)
		UiKit.text(self, rx + 30.0, ry, "신기록", UiKit.T_BODY, UiKit.a(UiKit.INK, rs), false)
	y += NUM_FS + 26.0
	if t < 0.12:
		return
	var e := UiKit.out(UiKit.prog(t, 0.12, 0.12))
	if _news != "":
		UiKit.text(self, _cx + (18.0 if _won else 0.0), y - 6.0, _news, _news_fs, UiKit.a(UiKit.INK, e), false, UiKit.C, _news_w)
		if _won:
			UiKit.check(self, Vector2(_cx - _news_w * 0.5 - 4.0, y - 6.0 + _news_fs * 0.5), 13.0, UiKit.DONE, UiKit.pop(UiKit.prog(t, 0.2, UiKit.DUR_IN)))
		y += UiKit.T_BODY + 26.0
	# the run's two numbers
	if _dealt == "":
		_stat(_cx - 104.0, y, _time, "시간", e)
		_stat(_cx + 104.0, y, _kills, "처치", e)
	else:
		_stat(_cx - 184.0, y, _time, "시간", e)
		_stat(_cx, y, _kills, "처치", e)
		_stat(_cx + 184.0, y, _dealt, "딜량 ›", e, UiKit.INK)
	# the build
	if not _items.is_empty():
		UiKit.text(self, _cx, _list_y - 14.0 - UiKit.T_CAP, _list_word, UiKit.T_CAP, UiKit.a(UiKit.GREY, e), false, UiKit.C, _list_w)
	for i in _tiles.size():
		var born := 0.16 + 0.02 * i
		if _flat or t >= born:
			var pe := 1.0 if _flat else UiKit.pop(UiKit.prog(t, born, UiKit.DUR_IN))
			StatSheet.draw_tile(self, _tiles[i].grow(PICK * 0.1 * (pe - 1.0)), _items[_first + i])
	if _more > 0 and (_flat or t >= 0.3):
		UiKit.panel(self, _more_at, UiKit.PAPER, UiKit.INK, UiKit.LINE, UiKit.RADIUS_S)
		UiKit.text(self, _more_at.get_center().x, _more_at.get_center().y - 13.0, "+%d" % _more, UiKit.T_CAP, UiKit.INK, true, UiKit.C)
	draw_buttons()


func _stat(x: float, y: float, value: String, label: String, e: float, ink: Color = UiKit.GREY) -> void:
	UiKit.text(self, x, y + 8.0 * (1.0 - e), value, UiKit.T_NAME, UiKit.a(UiKit.INK, e), false, UiKit.C)
	UiKit.text(self, x, y + UiKit.T_NAME + 6.0, label, UiKit.T_CAP, UiKit.a(ink, e), false, UiKit.C)
