extends UiScreen
## Result (death). Plain text, anchored to the bottom:
##     스테이지
##     9                      신기록
##     06:41 · 처치 132
##     ─────────────────────────────
##     직업      닌자 · 무영 각성
##     부 직업    해적 유산 · 유폭
##     프리즘     쌍격
##     능력치     강격 ×2, 신속, 철갑
##     [ 타이틀 ] [        다시        ]
## 다시 is the obvious action: death → result → 다시 → fighting is two taps.

const ROW_PITCH := 40.0
const LABEL_W := 124.0

var _res: Dictionary = {}
var _stage: String = "1"
var _meta: String = ""
var _record: bool = false
var _record_w: float = 0.0
var _rows: Array[Dictionary] = []      # {"label": String, "lines": PackedStringArray}
var _x: float = 32.0
var _w: float = 656.0
var _top: float = 0.0
var _rows_y: float = 0.0
var _stage_w: float = 0.0
var _b_retry: UiKit.Btn
var _b_title: UiKit.Btn


func setup(res: Dictionary) -> void:
	_res = res
	_stage = str(int(res.get("stage", 1)))
	_meta = "%s · 처치 %d" % [Mx.fmt_time(float(res.get("time", 0.0))), int(res.get("kills", 0))]
	_record = bool(res.get("new_record", false))
	_b_title = add_button(&"title", "타이틀")
	_b_retry = add_button(&"retry", "다시", UiKit.Btn.SOLID)
	_b_title.born = 0.2
	_b_retry.born = 0.2


## The build as label → text, from the picks the Director recorded.
func _build(value_w: float) -> void:
	_rows.clear()
	var picks: Array = _res.get("picks", [])
	var job := String(_res.get("job", ""))
	var sub := ""
	var prisms := PackedStringArray()
	var stat_names := PackedStringArray()
	var stat_n: Dictionary = {}
	for raw: Variant in picks:
		if not (raw is Dictionary):
			continue
		var p: Dictionary = raw
		var nm := String(p.get("name", ""))
		match String(p.get("kind", "")):
			"awaken":
				job = "%s · %s 각성" % [job, nm] if job != "" else "%s 각성" % nm
			"legacy":
				var src := String(p.get("head", "")).get_slice(" · ", 0)
				sub = "%s · %s" % [src, nm] if src != "" else nm
			"prism":
				prisms.append(nm)
			"stat":
				if not stat_n.has(nm):
					stat_names.append(nm)
				stat_n[nm] = int(stat_n.get(nm, 0)) + 1
	var stats := PackedStringArray()
	for nm2 in stat_names:
		var k := int(stat_n[nm2])
		stats.append("%s ×%d" % [nm2, k] if k > 1 else nm2)
	_row("직업", job, value_w)
	_row("부 직업", sub, value_w)
	_row("프리즘", ", ".join(prisms), value_w)
	_row("능력치", ", ".join(stats), value_w)


func _row(label: String, value: String, value_w: float) -> void:
	if value == "":
		return
	_rows.append({"label": label, "lines": UiKit.lines_of(value, UiKit.T_BODY, value_w, true, 3)})


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_x = col.x
	_w = col.y
	_build(_w - LABEL_W)
	var h := UiKit.BTN_H
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - h
	_b_title.rect = Rect2(_x, by, 200.0, h)
	_b_retry.rect = Rect2(_x + 212.0, by, _w - 212.0, h)
	var n_lines := 0
	for r in _rows:
		var ls: PackedStringArray = r.lines
		n_lines += ls.size()
	var rows_h := n_lines * ROW_PITCH
	# from the bottom up: buttons, the build, a rule, the small print, the number, its caption
	_rows_y = by - 40.0 - rows_h
	var head_h := UiKit.T_CAP + 4.0 + UiKit.T_HUGE + 8.0 + UiKit.T_BODY + 24.0 + (28.0 if rows_h > 0.0 else 0.0)
	_top = maxf(ui.my + 16.0, _rows_y - head_h)
	_stage_w = UiKit.tw(_stage, UiKit.T_HUGE, true)
	_record_w = UiKit.tw("신기록", UiKit.T_NAME, true)


func opened() -> void:
	lock_until = 0.45                     # a thumb still mashing must not restart by accident
	anim_until = 0.6
	Sfx.play(&"ui_flip", 0.7)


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
	UiKit.text(self, _x, y, "스테이지", UiKit.T_CAP, UiKit.GREY, false)
	y += UiKit.T_CAP + 4.0
	# the number lands
	if t >= 0.05:
		var s := lerpf(1.35, 1.0, UiKit.pop(UiKit.prog(t, 0.05, UiKit.DUR_IN)))
		draw_set_transform(Vector2(_x + _stage_w * 0.5, y + UiKit.T_HUGE * 0.5), 0.0, Vector2(s, s))
		UiKit.text(self, -_stage_w * 0.5, -UiKit.T_HUGE * 0.5, _stage, UiKit.T_HUGE, UiKit.INK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _record and t >= 0.22:
		# 신기록: the one gold mark of the screen
		var rs := lerpf(1.4, 1.0, UiKit.pop(UiKit.prog(t, 0.22, UiKit.DUR_IN)))
		var rc := Vector2(_x + _w - _record_w * 0.5, y + UiKit.T_HUGE - 46.0)
		draw_set_transform(rc, 0.0, Vector2(rs, rs))
		UiKit.fill(self, Rect2(-_record_w * 0.5, UiKit.T_NAME * 0.5 + 4.0, _record_w, 8.0), Pal.GOLD)
		UiKit.text(self, -_record_w * 0.5, -UiKit.T_NAME * 0.5, "신기록", UiKit.T_NAME, UiKit.INK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	y += UiKit.T_HUGE + 8.0
	if t < 0.12:
		return
	var e := UiKit.out(UiKit.prog(t, 0.12, 0.1))
	var dx := -12.0 * (1.0 - e)
	UiKit.text(self, _x + dx, y, _meta, UiKit.T_BODY, UiKit.a(UiKit.GREY, e), false)
	if not _rows.is_empty():
		UiKit.rule(self, _x, _x + _w * e, _rows_y - 28.0, UiKit.INK)
	y = _rows_y
	for r in _rows:
		UiKit.text(self, _x + dx, y, r.label, UiKit.T_BODY, UiKit.a(UiKit.GREY, e), false)
		var ls: PackedStringArray = r.lines
		for ln in ls:
			UiKit.text(self, _x + LABEL_W + dx, y, ln, UiKit.T_BODY, UiKit.a(UiKit.INK, e))
			y += ROW_PITCH
	draw_buttons()
