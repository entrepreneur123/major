extends UiScreen
## Result (death). One quiet page on white — no HUD, nothing of the fight behind it:
##
##              [ figure ]            the hero as he was: his job's hat and weapon (awakened if he was)
##            닌자 · 무영 · 하드        small, grey (the mode, when it is not 기본)
##                라운드               small, grey
##                  9                 the round he reached, large          ◆ 신기록 (the one gold mark)
##            06:41     132
##             시간      처치           the run's two numbers
##        [pic][pic][pic][pic] …      the build: the small pictures of what was picked, in order,
##                                    each on a tint of its grade (Rarity)
##
##     ( 타이틀 ) (        다시        )
## 다시 is the obvious action: death → result → 다시 → fighting is two taps.

const NUM_FS := 144                # the round
const PICK := 68.0                 # a pick's tile
const PICK_GAP := 10.0
const PICK_ROWS := 2
const FIG_GAP := 24.0              # feet → the job's name, per unit of the figure's scale (a chain's weight hangs under the feet)

var _res: Dictionary = {}
var _stage: String = "1"
var _stage_w: float = 0.0
var _time: String = ""
var _kills: String = ""
var _record: bool = false
var _record_w: float = 0.0
var _word_w: float = 0.0
var _job_id: StringName = &""
var _awake: bool = false
var _accent: Color = UiKit.INK
var _who: String = ""
var _who_w: float = 0.0
var _picks: Array[StringName] = []     # CardArt ids of the build, in the order they were picked
var _pick_acc: Array[Color] = []
var _pick_grade: PackedInt32Array = PackedInt32Array()
var _more: int = 0                     # picks that did not fit the rows
var _more_text: String = ""            # "+5": written in the last tile when the build is longer than the rows
var _more_w: float = 0.0
var _per_row: int = 7
var _cx: float = 360.0
var _top: float = 0.0
var _fig_s: float = 1.3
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
	_fig = FigPaint.new()
	_fig.page = self
	add_child(_fig)
	_fig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = str(int(res.get("stage", 1)))
	_time = Mx.fmt_time(float(res.get("time", 0.0)))
	_kills = str(int(res.get("kills", 0)))
	_record = bool(res.get("new_record", false))
	_b_title = add_button(&"title", "타이틀")
	_b_retry = add_button(&"retry", "다시", UiKit.Btn.SOLID)
	_b_title.born = 0.2
	_b_retry.born = 0.2
	_read_build()


## Who he was and what he picked, from the picks the Director recorded.
func _read_build() -> void:
	_who = String(_res.get("job", ""))
	if G.player != null and G.player.job != null:
		_job_id = G.player.job.id
		_awake = G.player.job.awakened
	_accent = CardArt.accent_of(_job_id)
	_picks.clear()
	_pick_acc.clear()
	_pick_grade.clear()
	var picks: Array = _res.get("picks", [])
	for raw: Variant in picks:
		if not (raw is Dictionary):
			continue
		var p: Dictionary = raw
		var kind := String(p.get("kind", ""))
		if kind == "awaken":
			_awake = true
			var nm := String(p.get("name", ""))
			if nm != "":
				_who = "%s · %s" % [_who, nm] if _who != "" else nm
			continue
		if kind == "job":
			continue                   # the figure is the job
		_picks.append(CardArt.id_of(p))
		var src: StringName = p.get("job_id", &"")
		var grade := Rarity.of_card(p)
		_pick_grade.append(grade)
		if (kind == "legacy" or kind == "trait") and src != &"":
			_pick_acc.append(CardArt.accent_of(src))
		else:
			_pick_acc.append(Rarity.col(grade) if grade > Rarity.COMMON else Pal.MID)
	if int(_res.get("mode", Mode.NORMAL)) != Mode.NORMAL:
		var mode_name := Mode.name_of(int(_res.get("mode", Mode.NORMAL)))
		_who = "%s · %s" % [_who, mode_name] if _who != "" else mode_name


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
	_word_w = UiKit.tw(UiKit.ROUND_WORD, UiKit.T_CAP, false)
	_who_w = UiKit.tw(_who, UiKit.T_BODY, false)
	_per_row = maxi(1, int(floorf((col.y + PICK_GAP) / (PICK + PICK_GAP))))
	_more = maxi(0, _picks.size() - _per_row * PICK_ROWS)
	# a build longer than the rows: the last tile says how many more there are (itself included)
	_more_text = "+%d" % (_more + 1) if _more > 0 else ""
	_more_w = UiKit.tw(_more_text, UiKit.T_BODY, false)
	var rows := mini(PICK_ROWS, int(ceilf(float(_picks.size()) / float(_per_row))))
	# the block is centred in what is left above the buttons
	_fig_s = clampf(cv.y / 760.0, 1.6, 2.0)
	var block := _block_h(rows)
	_top = maxf(ui.my + 24.0, (ui.my + by - 24.0 - block) * 0.5)


func _block_h(rows: int) -> float:
	var hh := 112.0 * _fig_s + FIG_GAP * _fig_s + UiKit.T_BODY + 44.0 + UiKit.T_CAP + 2.0 + NUM_FS + 26.0 + UiKit.T_NAME + 6.0 + UiKit.T_CAP
	if rows > 0:
		hh += 44.0 + rows * PICK + (rows - 1) * PICK_GAP
	return hh


func opened() -> void:
	lock_until = 0.45                     # a thumb still mashing must not restart by accident
	anim_until = 0.9                      # the last picture of a full build has landed by then
	Sfx.play(&"ui_flip", 0.7)


func tick(dt: float) -> void:
	super.tick(dt)
	if _fig != null:
		_fig.queue_redraw()               # the figure breathes


func _draw_figure(ci: CanvasItem) -> void:
	if _job_id != &"" and t >= 0.05:
		CardArt.figure(ci, _job_id, Vector2(_cx - 5.0 * _fig_s, _top + 112.0 * _fig_s), _fig_s, t, _awake)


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
	UiKit.text(self, _cx, y, UiKit.ROUND_WORD, UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _word_w)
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
	# the run's two numbers
	_stat(_cx - 104.0, y, _time, "시간", e)
	_stat(_cx + 104.0, y, _kills, "처치", e)
	y += UiKit.T_NAME + 6.0 + UiKit.T_CAP + 44.0
	# the build
	var shown := mini(_picks.size(), _per_row * PICK_ROWS)
	var i := 0
	while i < shown:
		var in_row := mini(_per_row, shown - i)
		var x := _cx - (in_row * PICK + (in_row - 1) * PICK_GAP) * 0.5
		for k in in_row:
			var at := Rect2(x + (PICK + PICK_GAP) * k, y, PICK, PICK)
			var born := 0.16 + 0.02 * (i + k)
			if t >= born:
				var pe := UiKit.pop(UiKit.prog(t, born, UiKit.DUR_IN))
				var more_tile := _more > 0 and i + k == shown - 1
				var grade := Rarity.COMMON if more_tile else _pick_grade[i + k]
				UiKit.panel(self, at, UiKit.SOFT if grade == Rarity.COMMON else Rarity.tint(grade, 0.12), Color(0, 0, 0, 0), 0.0, UiKit.RADIUS_S)
				if grade > Rarity.COMMON:
					Rarity.frame(self, at, grade, UiKit.LINE, UiKit.RADIUS_S, pe)
				if more_tile:
					UiKit.text(self, at.get_center().x, at.get_center().y - UiKit.T_BODY * 0.5, _more_text, UiKit.T_BODY, UiKit.a(UiKit.GREY, pe), false, UiKit.C, _more_w)
				else:
					CardArt.paint(self, _picks[i + k], at.get_center(), PICK * 0.8 * (0.8 + 0.2 * pe), _pick_acc[i + k], 0.0, 2.5)
		i += in_row
		y += PICK + PICK_GAP
	draw_buttons()


func _stat(x: float, y: float, value: String, label: String, e: float) -> void:
	UiKit.text(self, x, y + 8.0 * (1.0 - e), value, UiKit.T_NAME, UiKit.a(UiKit.INK, e), false, UiKit.C)
	UiKit.text(self, x, y + UiKit.T_NAME + 6.0, label, UiKit.T_CAP, UiKit.a(UiKit.GREY, e), false, UiKit.C)
