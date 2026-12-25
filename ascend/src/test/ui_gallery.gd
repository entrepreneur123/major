extends Control
## UI KIT GALLERY — every UiKit component in every state, for checking the design system by eye.
##   render.sh <project> res://src/test/ui_gallery.tscn /abs/out.png 720x1280 --page=N [--theme=light] [--t=SEC] [--jobs]
##   pages: 1 foundations · 2 buttons + inputs · 3 cards (a hand) · 4 HUD parts · 5 card states ·
##          6 touch controls + hero / enemy drawings · 7 a live UiScreen driven by scripted touches
##          (prints "UISCREEN_TEST ok" or the list of failed checks)
##   --theme=light   the light palette (UiKit.use_theme); default = dark
##   --t=SEC   the animation clock used for everything animated (default 1.0)
##   --jobs    use the real job scripts instead of the gallery's stand-in looks
## Saves the PNG to --out= and quits (stays open when --out is missing).

const PAGES := 7
const W := 720.0

var _page: int = 1
var _t: float = 1.0
var _out: String = ""
var _glow: Control
var _btns: Array[UiKit.Btn] = []
var _rounds: Array[UiKit.RoundBtn] = []
var _toggles: Array[UiKit.Toggle] = []
var _segs: Array[UiKit.Segmented] = []
var _novice: Job
var _ninja: Job
var _pirate: Job
var _demo: DemoScreen


## Stand-in job looks so the figure plumbing (draw_back / draw_front, awakened, accessory) can be
## checked before the real jobs exist. Gallery only.
class DemoNinja extends Job:
	func _init() -> void:
		id = &"ninja"
		name = "닌자"
		glyph = "닌"
		stance = Rig.pose({"torso": 12, "armF": 40, "elbowF": 60, "weaponF": -50, "armB": -30, "elbowB": 40, "weaponB": 140, "legF": 20, "kneeF": 18, "legB": -18, "kneeB": 12}, Rig.STANCE)

	func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
		var h := j.p[Rig.J_HEAD]
		Ink.taper(ci, h + Vector2(-8, -2), h + Vector2(-34, 6), 6.0, 1.5, Pal.NINJA)
		Ink.taper(ci, h + Vector2(-8, 2), h + Vector2(-28, 16), 5.0, 1.5, Pal.NINJA)
		Rig.draw_blade(ci, j, 34.0, 4.0, Pal.NINJA_B if awakened else Pal.DARK, false, 4.0, 1.5)

	func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
		var h := j.p[Rig.J_HEAD]
		Ink.stroke(ci, h + Vector2(-10, -3), h + Vector2(10, -3), 5.0, Pal.NINJA)
		Rig.draw_blade(ci, j, 40.0, 5.0, Pal.NINJA_B if awakened else Pal.DARK, true, 5.0, 1.5)

	func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
		var h := j.p[Rig.J_HEAD]
		Ink.stroke(ci, h + Vector2(-10, -3), h + Vector2(10, -3), 5.0, Pal.NINJA)


## A real UiScreen (page 7): the base class routes the touches, this only lays out and reports.
class DemoScreen extends UiScreen:
	var events: PackedStringArray = PackedStringArray()

	func layout() -> void:
		var s := canvas()
		var x0 := 84.0
		var w := s.x - 168.0
		var ok := add_button(&"resume", "계속하기", &"primary")
		ok.rect = Rect2(x0, 760, w, 92)
		ok.text_size = UiKit.H2
		var quit := add_button(&"quit", "타이틀로", &"danger")
		quit.rect = Rect2(x0, 868, w * 0.5 - 8.0, 80)
		quit.two_tap = true
		quit.armed_label = "한 번 더 누르면 나간다"
		var off := add_button(&"retry", "다시 시작", &"secondary")
		off.rect = Rect2(x0 + w * 0.5 + 8.0, 868, w * 0.5 - 8.0, 80)
		off.enabled = false
		var x := add_button(&"close", "", &"ghost")
		x.icon = &"close"
		x.rect = Rect2(s.x - 60.0 - 72.0, 372, 48, 48)
		var names: Array[StringName] = [&"sound", &"haptic"]
		for i in 2:
			var tg := add_toggle(names[i], i == 0)
			tg.rect = Rect2(s.x - 84.0 - UiKit.TOGGLE_W, 478.0 + 76.0 * i, UiKit.TOGGLE_W, UiKit.TOGGLE_H)
			tg.row = Rect2(x0, 462.0 + 76.0 * i, w, 76)
		var sg := add_segmented(&"size", PackedStringArray(["작게", "보통", "크게"]), 1)
		sg.rect = Rect2(x0, 666, w, 64)

	func _draw() -> void:
		var s := canvas()
		draw_dim()
		UiKit.panel(self, Rect2(60, 350, s.x - 120.0, 626), &"surface")
		UiKit.txt(self, Vector2(84, 370), "일시정지", UiKit.H1, UiKit.TEXT)
		UiKit.divider(self, Vector2(84, 446), Vector2(s.x - 84.0, 446))
		var rows := ["소리", "진동"]
		for i in 2:
			UiKit.txt(self, Vector2(84, 478.0 + 76.0 * i + (UiKit.TOGGLE_H - UiKit.line_h(UiKit.BODY, false)) * 0.5), rows[i], UiKit.BODY, UiKit.TEXT, false)
		UiKit.txt(self, Vector2(84, 630), "버튼 크기", UiKit.LABEL, UiKit.TEXT_DIM, false)
		draw_widgets()
		draw_buttons()
		UiKit.panel(self, Rect2(60, 1000, s.x - 120.0, 250), &"sunken", UiKit.R_M)
		for i in mini(events.size(), 8):
			UiKit.txt(self, Vector2(78, 1012.0 + 28.0 * i), events[events.size() - mini(events.size(), 8) + i], UiKit.SMALL, UiKit.TEXT_DIM, false)

	func pressed_button(id: StringName) -> void:
		events.append("pressed_button(%s)" % id)

	func armed_button(id: StringName) -> void:
		events.append("armed_button(%s)" % id)

	func denied_button(id: StringName) -> void:
		events.append("denied_button(%s)" % id)

	func toggled(id: StringName, on: bool) -> void:
		events.append("toggled(%s, %s)" % [id, on])

	func seg_changed(id: StringName, index: int) -> void:
		events.append("seg_changed(%s, %d)" % [id, index])

	func tapped(pos: Vector2) -> void:
		events.append("tapped(%d, %d)" % [int(pos.x), int(pos.y)])

	func released(_index: int, pos: Vector2) -> void:
		events.append("released(%d, %d)" % [int(pos.x), int(pos.y)])


class DemoPirate extends Job:
	func _init() -> void:
		id = &"pirate"
		name = "해적"
		glyph = "해"
		stance = Rig.pose({"torso": 2, "armF": 30, "elbowF": 50, "weaponF": -70, "armB": -20, "elbowB": 30, "legF": 14, "kneeF": 10, "legB": -14, "kneeB": 8}, Rig.STANCE)

	func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
		var h := j.p[Rig.J_HEAD]
		Ink.stroke(ci, h + Vector2(-17, -8), h + Vector2(17, -8), 6.0, Pal.PIRATE)
		Ink.tri(ci, h + Vector2(-12, -9), h + Vector2(12, -9), h + Vector2(0, -24), Pal.PIRATE)
		Rig.draw_blade(ci, j, 44.0, 8.0, Pal.PIRATE_B if awakened else Pal.DARK, true, 5.0, 3.0)

	func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
		var h := j.p[Rig.J_HEAD]
		Ink.stroke(ci, h + Vector2(-15, -8), h + Vector2(15, -8), 5.0, Pal.PIRATE)


func _ready() -> void:
	_page = clampi(int(G.args.get("page", "1")), 1, PAGES)
	_t = float(G.args.get("t", "1.0"))
	_out = String(G.args.get("out", ""))
	UiKit.use_theme(&"light" if String(G.args.get("theme", "dark")) == "light" else &"dark")
	RenderingServer.set_default_clear_color(UiKit.BG)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()
	_glow = UiKit.make_glow_layer(self, _draw_glow)
	_novice = JobDB.create(&"novice")
	if G.args.has("jobs") and JobDB.exists(&"ninja") and JobDB.exists(&"pirate"):
		_ninja = JobDB.create(&"ninja")
		_pirate = JobDB.create(&"pirate")
	else:
		_ninja = DemoNinja.new()
		_pirate = DemoPirate.new()
	_build()
	queue_redraw()
	_glow.queue_redraw()
	if _out == "":
		return
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png(_out)
	print("SAVED %s err=%d page=%d size=%s" % [_out, err, _page, get_viewport().get_visible_rect().size])
	get_tree().quit()


# --- small layout helpers -----------------------------------------------------------------------------------

func _head(title: String, note: String) -> void:
	UiKit.txt(self, Vector2(24, 16), title, UiKit.H2, UiKit.TEXT)
	UiKit.txt(self, Vector2(W - 24, 30), "%d / %d" % [_page, PAGES], UiKit.LABEL, UiKit.TEXT_FAINT, true, UiKit.R)
	UiKit.txt(self, Vector2(24, 60), note, UiKit.SMALL, UiKit.TEXT_DIM, false)
	UiKit.divider(self, Vector2(24, 90), Vector2(W - 24, 90))


func _sec(y: float, title: String) -> void:
	UiKit.txt(self, Vector2(24, y), title, UiKit.LABEL, UiKit.ACCENT)


func _cap(pos: Vector2, s: String, align: int = UiKit.L) -> void:
	UiKit.txt(self, pos, s, UiKit.SMALL, UiKit.TEXT_DIM, false, align)


func _btn(r: Rect2, label: String, kind: StringName) -> UiKit.Btn:
	var b := UiKit.Btn.new(&"b", label, kind)
	b.rect = r
	_btns.append(b)
	return b


func _round(c: Vector2, radius: float, icon_id: StringName, label: String, col: Color) -> UiKit.RoundBtn:
	var b := UiKit.RoundBtn.new(&"r", icon_id, label)
	b.center = c
	b.radius = radius
	b.col = col
	_rounds.append(b)
	return b


func _build() -> void:
	match _page:
		2:
			_build_buttons()
		3, 5:
			_build_rail()
		6:
			_build_controls()
		7:
			_build_screen()


func _draw() -> void:
	Ink.rect(self, Rect2(Vector2.ZERO, size), UiKit.BG)
	match _page:
		1:
			_p1()
		2:
			_p2()
		3:
			_p3()
		4:
			_p4()
		5:
			_p5()
		6:
			_p6()
		7:
			_p7()


func _draw_glow() -> void:
	match _page:
		1:
			_p1_glow()
		3:
			_p3_glow()
		4:
			_p4_glow()
		5:
			_p5_glow()
		6:
			_p6_glow()
	for b in _btns:
		b.draw_glow(_glow)
	for rb in _rounds:
		rb.draw_glow(_glow)


# ============================================ PAGE 1: foundations ============================================

func _swatch(i: int, row: int, col: Color, label: String) -> void:
	var x := 24.0 + 170.0 * float(i)
	var y := 124.0 + 46.0 * float(row)
	Ink.rrect(self, Rect2(x, y, 36, 36), UiKit.R_S, col)
	Ink.rrect_line(self, Rect2(x, y, 36, 36).grow(-0.75), UiKit.R_S - 0.75, UiKit.STROKE_S, UiKit.LINE_HI)
	UiKit.txt_fit(self, Rect2(x + 44, y, 118, 36), label, UiKit.SMALL, UiKit.TEXT_DIM, false, UiKit.L)


func _p1() -> void:
	_head("UI KIT · 기초", "테마 토큰: 색, 글자, 모서리, 선, 깊이")
	_sec(98, "색")
	_swatch(0, 0, UiKit.BG, "BG")
	_swatch(1, 0, UiKit.SUNKEN, "SUNKEN")
	_swatch(2, 0, UiKit.SURFACE, "SURFACE")
	_swatch(3, 0, UiKit.RAISED, "RAISED")
	_swatch(0, 1, UiKit.RAISED_HI, "RAISED_HI")
	_swatch(1, 1, UiKit.TRACK, "TRACK")
	_swatch(2, 1, UiKit.LINE, "LINE")
	_swatch(3, 1, UiKit.LINE_HI, "LINE_HI")
	_swatch(0, 2, UiKit.TEXT, "TEXT")
	_swatch(1, 2, UiKit.TEXT_DIM, "TEXT_DIM")
	_swatch(2, 2, UiKit.TEXT_FAINT, "TEXT_FAINT")
	_swatch(3, 2, UiKit.TEXT_ON_ACCENT, "ON_ACCENT")
	_swatch(0, 3, UiKit.ACCENT, "ACCENT")
	_swatch(1, 3, UiKit.DANGER, "DANGER")
	_swatch(2, 3, UiKit.GOOD, "GOOD")
	_swatch(3, 3, UiKit.GOLD, "GOLD")
	_swatch(0, 4, UiKit.tier_col(0), "일반")
	_swatch(1, 4, UiKit.tier_col(1), "희귀")
	_swatch(2, 4, UiKit.tier_col(2), "영웅")
	_swatch(3, 4, UiKit.SHIELD, "SHIELD")
	_swatch(0, 5, UiKit.job_col(&"ninja"), "닌자")
	_swatch(1, 5, UiKit.job_col_b(&"ninja"), "닌자 B")
	_swatch(2, 5, UiKit.job_col(&"pirate"), "해적")
	_swatch(3, 5, UiKit.job_col_b(&"pirate"), "해적 B")
	# prism gradient: one full loop
	var n := 56
	for i in n:
		var x0 := 24.0 + 672.0 * float(i) / float(n)
		Ink.grad_quad(self, Vector2(x0, 404), Vector2(x0 + 672.0 / n, 404), Vector2(x0 + 672.0 / n, 420), Vector2(x0, 420),
			UiKit.prism_col(float(i) / n), UiKit.prism_col(float(i + 1) / n), UiKit.prism_col(float(i + 1) / n), UiKit.prism_col(float(i) / n))
	_cap(Vector2(W - 24, 424), "PRISM · prism_col(u)", UiKit.R)

	_sec(432, "글자")
	UiKit.txt(self, Vector2(24, 452), "각성", UiKit.D1, UiKit.TEXT)
	_cap(Vector2(236, 528), "D1 104")
	UiKit.txt(self, Vector2(330, 480), "쓰러졌다", UiKit.D2, UiKit.TEXT)
	_cap(Vector2(600, 528), "D2 68")
	UiKit.txt(self, Vector2(24, 578), "직업 선택", UiKit.H1, UiKit.TEXT)
	_cap(Vector2(218, 600), "H1 46")
	UiKit.txt(self, Vector2(330, 586), "능력치 강화", UiKit.H2, UiKit.TEXT)
	_cap(Vector2(520, 600), "H2 36")
	UiKit.txt(self, Vector2(24, 640), "강격 II 획득", UiKit.H3, UiKit.TEXT)
	_cap(Vector2(180, 648), "H3 29")
	UiKit.txt(self, Vector2(330, 643), "공격력 +15%. 스테이지 12", UiKit.BODY, UiKit.TEXT, false)
	_cap(Vector2(610, 648), "BODY 24")
	UiKit.txt(self, Vector2(24, 684), "한 번 더 누르면 교체", UiKit.LABEL, UiKit.TEXT_DIM, false)
	_cap(Vector2(218, 686), "LABEL 21")
	UiKit.txt(self, Vector2(330, 686), "보유 2 · 닌자 유산 · 스킬", UiKit.SMALL, UiKit.TEXT_DIM, false)
	_cap(Vector2(560, 686), "SMALL 18")

	_sec(722, "패널")
	var kinds: Array[StringName] = [&"surface", &"raised", &"sunken", &"selected", &"locked"]
	for i in kinds.size():
		var r := Rect2(24.0 + 136.0 * i, 752, 124, 96)
		UiKit.panel(self, r, kinds[i])
		UiKit.txt_in(self, r, String(kinds[i]), UiKit.SMALL, UiKit.TEXT if i != 4 else UiKit.TEXT_FAINT, false)

	_sec(866, "모서리 · 선 · 간격")
	var radii := [UiKit.R_S, UiKit.R_M, UiKit.R_L, UiKit.R_PILL]
	var rn := ["R_S 6", "R_M 10", "R_L 14", "PILL"]
	for i in 4:
		var r2 := Rect2(24.0 + 112.0 * i, 896, 100, 56)
		Ink.rrect(self, r2, radii[i], UiKit.RAISED)
		Ink.rrect_line(self, r2.grow(-0.75), radii[i], UiKit.STROKE_S, UiKit.LINE_HI)
		UiKit.txt_in(self, r2, rn[i], UiKit.SMALL, UiKit.TEXT, false)
	var sw := [UiKit.STROKE_S, UiKit.STROKE_M, UiKit.STROKE_L]
	for i in 3:
		Ink.stroke(self, Vector2(486, 904.0 + 20.0 * i), Vector2(566, 904.0 + 20.0 * i), sw[i], UiKit.TEXT)
	_cap(Vector2(486, 954), "선 1.5 / 2 / 3")
	var sp := [UiKit.SP1, UiKit.SP2, UiKit.SP3, UiKit.SP4, UiKit.SP5, UiKit.SP6, UiKit.SP7]
	var sx := 590.0
	for i in sp.size():
		Ink.rect(self, Rect2(sx, 950.0 - sp[i], 10, sp[i]), UiKit.ACCENT)
		sx += 16.0
	_cap(Vector2(W - 24, 954), "간격 4…48", UiKit.R)

	_sec(984, "깊이")
	var d0 := Rect2(24, 1016, 120, 84)
	UiKit.shadow(self, d0)
	UiKit.panel(self, d0, &"raised")
	UiKit.txt_in(self, d0, "shadow", UiKit.SMALL, UiKit.TEXT, false)
	var d1 := Rect2(170, 1016, 120, 84)
	UiKit.panel(self, d1, &"raised")
	UiKit.txt_in(self, d1, "glow", UiKit.SMALL, UiKit.TEXT, false)
	var d2 := Rect2(316, 1016, 120, 84)
	UiKit.panel(self, d2, &"raised")
	UiKit.focus(self, d2)
	UiKit.txt_in(self, d2, "focus", UiKit.SMALL, UiKit.TEXT, false)
	var d3 := Rect2(462, 1016, 108, 84)
	UiKit.panel(self, d3, &"raised")
	UiKit.txt_in(self, d3, "veil", UiKit.SMALL, UiKit.TEXT, false)
	UiKit.veil(self, d3)
	var d4 := Rect2(588, 1016, 108, 84)
	UiKit.panel(self, d4, &"raised")
	UiKit.txt_in(self, d4, "flash", UiKit.SMALL, UiKit.TEXT, false)
	UiKit.flash(self, d4, UiKit.R_L, 0.55)

	_sec(1130, "줄바꿈 · 맞춤")
	var body := "심지가 타면 물러나라. 폭발은 적도 휩쓴다. 죽으면 셋으로 갈라진다, 구석에 몰리지 마라."
	UiKit.panel(self, Rect2(24, 1160, 330, 104), &"sunken", UiKit.R_M)
	UiKit.para(self, Vector2(38, 1172), body, UiKit.LABEL, UiKit.TEXT, 302, 3)
	UiKit.panel(self, Rect2(372, 1160, 324, 46), &"sunken", UiKit.R_M)
	UiKit.txt_fit(self, Rect2(384, 1160, 300, 46), "프로토타입에는 닌자와 해적만 들어 있다 (txt_fit)", UiKit.BODY, UiKit.TEXT, false)
	UiKit.divider(self, Vector2(372, 1226), Vector2(696, 1226))
	UiKit.txt(self, Vector2(372, 1236), "왼쪽", UiKit.SMALL, UiKit.TEXT_DIM, false, UiKit.L)
	UiKit.txt(self, Vector2(534, 1236), "가운데", UiKit.SMALL, UiKit.TEXT_DIM, false, UiKit.C)
	UiKit.txt(self, Vector2(696, 1236), "오른쪽", UiKit.SMALL, UiKit.TEXT_DIM, false, UiKit.R)


func _p1_glow() -> void:
	UiKit.glow(_glow, Rect2(170, 1016, 120, 84), UiKit.R_L, UiKit.ACCENT)
	UiKit.edge_prism(_glow, Rect2(24, 404, 672, 16), 2.0, 9.0, _t, 0.35, true)


# ========================================= PAGE 2: buttons + inputs =========================================

func _build_buttons() -> void:
	var kinds: Array[StringName] = [&"primary", &"secondary", &"ghost", &"danger"]
	var names := ["확정", "다시 뽑기", "닫기", "다시 시작"]
	for i in 4:
		var y := 144.0 + 104.0 * i
		_btn(Rect2(24, y, 212, 80), names[i], kinds[i])
		var p := _btn(Rect2(254, y, 212, 80), names[i], kinds[i])
		p.down = true
		p.press_k = 1.0
		var d := _btn(Rect2(484, y, 212, 80), names[i], kinds[i])
		d.enabled = false
	# armed ("tap again")
	var a1 := _btn(Rect2(24, 576, 330, 92), "다시 뽑기 1/1", &"secondary")
	a1.two_tap = true
	a1.armed_label = "한 번 더 누르면 교체"
	a1.armed_t = UiKit.ARM_TIME * 0.6
	var a2 := _btn(Rect2(366, 576, 330, 92), "타이틀로", &"danger")
	a2.two_tap = true
	a2.armed_label = "한 번 더 누르면 나간다"
	a2.armed_t = UiKit.ARM_TIME * 0.25
	# real sizes with icons / second lines
	var rr := _btn(Rect2(24, 710, 250, 92), "다시 뽑기", &"secondary")
	rr.icon = &"reroll"
	rr.sub = "1 / 1"
	var ok := _btn(Rect2(296, 710, 400, 92), "확정", &"primary")
	ok.icon = &"check"
	ok.text_size = UiKit.H2
	# hold-to-confirm, release pop, denied shake
	var hold := _btn(Rect2(24, 844, 440, 108), "길게 눌러 각성", &"primary")
	hold.text_size = UiKit.H2
	hold.hold = 0.58
	hold.down = true
	hold.press_k = 1.0
	var fl := _btn(Rect2(486, 844, 210, 48), "방금 뗌", &"secondary")
	fl.text_size = UiKit.LABEL
	fl.flash_k = 0.6
	var sh := _btn(Rect2(486, 904, 210, 48), "거부 흔들림", &"secondary")
	sh.text_size = UiKit.LABEL
	sh.enabled = false
	sh.shake_k = 0.55
	# a small button keeps a full-size touch target (drawn last: _p2 outlines its hit rect)
	var tiny := _btn(Rect2(596, 1206, 84, 44), "닫기", &"ghost")
	tiny.text_size = UiKit.LABEL
	for i in 3:
		var tg := UiKit.Toggle.new(&"t", i == 0)
		tg.rect = Rect2(144.0 + 226.0 * i, 996, UiKit.TOGGLE_W, UiKit.TOGGLE_H)
		if i == 2:
			tg.k = 0.5
		_toggles.append(tg)
	var sg := UiKit.Segmented.new(&"s", PackedStringArray(["작게", "보통", "크게"]), 1)
	sg.rect = Rect2(24, 1084, 330, 64)
	_segs.append(sg)
	var sg2 := UiKit.Segmented.new(&"s", PackedStringArray(["작게", "보통", "크게"]), 2)
	sg2.rect = Rect2(366, 1084, 330, 64)
	sg2.pos_f = 1.55
	_segs.append(sg2)


func _p2() -> void:
	_head("UI KIT · 버튼과 입력", "Btn 4종 × 상태, 스위치, 3단 선택, 칩")
	_cap(Vector2(130, 96), "기본", UiKit.C)
	_cap(Vector2(360, 96), "누름", UiKit.C)
	_cap(Vector2(590, 96), "비활성", UiKit.C)
	var kinds := ["primary", "secondary", "ghost", "danger"]
	for i in 4:
		_cap(Vector2(24, 120.0 + 104.0 * i), kinds[i])
	_cap(Vector2(24, 552), "한 번 더 (armed) · 남은 시간 막대")
	_cap(Vector2(24, 686), "아이콘 · 둘째 줄 · 실제 크기 250×92 / 400×92")
	_cap(Vector2(24, 820), "길게 누르기 (hold 0.58) · 뗀 직후 · 거부 흔들림")
	for b in _btns:
		b.draw(self)
	var tiny := _btns[_btns.size() - 1]
	Ink.rrect_line(self, tiny.hit_rect(), UiKit.R_S, UiKit.STROKE_S, UiKit.a(UiKit.GOOD, 0.9))
	_cap(Vector2(582, 1217), "그려진 크기 84×44 · 터치 영역 ≥ 88", UiKit.R)

	_cap(Vector2(24, 970), "스위치: 켬 · 끔 · 전환 중")
	var names2 := ["소리", "진동", "효과 줄이기"]
	for i in 3:
		UiKit.txt(self, Vector2(24.0 + 226.0 * i, 996.0 + (UiKit.TOGGLE_H - UiKit.line_h(UiKit.LABEL, false)) * 0.5), names2[i], UiKit.LABEL, UiKit.TEXT, false)
	for tg in _toggles:
		tg.draw(self)
	_cap(Vector2(24, 1058), "3단 선택: 고정 · 이동 중")
	for sg in _segs:
		sg.draw(self)
	var x := 24.0
	x += UiKit.chip(self, Vector2(x, 1168), "일반", UiKit.tier_col(0)) + 8.0
	x += UiKit.chip(self, Vector2(x, 1168), "희귀", UiKit.tier_col(1)) + 8.0
	x += UiKit.chip(self, Vector2(x, 1168), "영웅", UiKit.tier_col(2)) + 8.0
	x += UiKit.chip(self, Vector2(x, 1168), "닌자 유산 · 스킬", UiKit.job_col(&"ninja"), &"line") + 8.0
	x += UiKit.chip(self, Vector2(x, 1168), "신기록", UiKit.GOLD, &"solid") + 8.0
	UiKit.chip(self, Vector2(x, 1168), "준비 중", UiKit.TEXT_FAINT, &"line")
	UiKit.chip(self, Vector2(24, 1214), "강격 ×2", UiKit.tier_col(1), &"tint", UiKit.SMALL, UiKit.L, "강")


# =========================================== PAGE 3 / 5: cards ===========================================

func _build_rail() -> void:
	var rr := _btn(Rect2(20, 1168, 250, 92), "다시 뽑기", &"secondary")
	rr.icon = &"reroll"
	rr.sub = "1 / 1"
	var ok := _btn(Rect2(290, 1168, 410, 92), "확정", &"primary")
	ok.icon = &"check"
	ok.text_size = UiKit.H2
	ok.age = _t
	if _page == 3:
		ok.enabled = false


func _track(cur: int) -> void:
	var glyphs := ["직", "부", "능", "프", "각", "능"]
	var stages := ["1", "4", "7", "10", "13", "16+"]
	var x0 := 360.0 - 5.0 * 58.0 * 0.5
	for i in 6:
		var c := Vector2(x0 + 58.0 * i, 40)
		if i < 5:
			Ink.seg(self, c + Vector2(22, 0), c + Vector2(36, 0), 3.0, UiKit.ACCENT if i < cur else UiKit.LINE)
		var mode: StringName = &"fill" if i < cur else (&"line" if i == cur else &"off")
		var col := UiKit.ACCENT if i <= cur else UiKit.TEXT_FAINT
		UiKit.badge(self, Rect2(c.x - 19, c.y - 19, 38, 38), glyphs[i], col, &"circle", mode)
		UiKit.txt(self, Vector2(c.x, 62), stages[i], UiKit.SMALL, UiKit.TEXT if i == cur else UiKit.TEXT_FAINT, i == cur, UiKit.C)


func _card_row(r: Rect2, c: Dictionary, sel: float, veil: float) -> void:
	var tier: int = c.get("tier", 0)
	var kind: String = c.get("kind", "stat")
	var locked: bool = kind == "locked"
	var prism: bool = kind == "prism"
	var edge: Color = UiKit.tier_col(tier)
	if kind == "job" or kind == "legacy":
		edge = UiKit.job_col(c.job_id)
	UiKit.card(self, r, edge, sel, prism, _t, locked)
	# left block
	var lb := Rect2(r.position.x + 12, r.position.y + 12, 100, r.size.y - 24)
	if kind == "job" or kind == "legacy":
		var job: Job = c.job
		UiKit.portrait(self, lb, job, _t)
	elif prism:
		UiKit.badge_prism(self, Rect2(lb.position.x + 10, lb.get_center().y - 42, 80, 84), c.glyph, _t)
	elif locked:
		UiKit.badge(self, Rect2(lb.position.x + 14, lb.get_center().y - 36, 72, 72), c.glyph, UiKit.TEXT_FAINT, &"square", &"off")
		UiKit.icon_lock(self, lb.position + Vector2(78, lb.size.y - 20), 30.0, UiKit.TEXT_FAINT)
	else:
		UiKit.badge(self, Rect2(lb.position.x + 12, lb.get_center().y - 40, 76, 80), c.glyph, edge, &"hex")
	# middle block
	var mx0 := r.position.x + 128.0
	var mw := r.size.x - 128.0 - 124.0
	var tcol := UiKit.TEXT_FAINT if locked else UiKit.TEXT
	var head_col := UiKit.TEXT_FAINT if locked else (UiKit.prism_col(_t * 0.22) if prism else edge)
	UiKit.chip(self, Vector2(mx0, r.position.y + 14), c.head, head_col, &"line" if locked else &"tint")
	UiKit.txt_fit(self, Rect2(mx0, r.position.y + 48, mw, 40), c.name, UiKit.H2, tcol, true, UiKit.L)
	UiKit.para(self, Vector2(mx0, r.position.y + 90), c.desc, UiKit.LABEL, UiKit.TEXT_FAINT if locked else UiKit.TEXT_DIM, mw + 20.0, 2, false, 1.22)
	# right block
	var rx := r.end.x - 18.0
	if c.get("value", "") != "":
		UiKit.txt(self, Vector2(rx, r.position.y + 22), c.value, UiKit.H2, UiKit.tone(edge, 0.2), true, UiKit.R)
	if kind == "stat":
		UiKit.pips(self, Vector2(rx, r.position.y + 86), 3, tier + 1, edge, 12.0, 6.0, UiKit.R)
	if int(c.get("count", 0)) > 0:
		UiKit.txt(self, Vector2(rx, r.position.y + 104), "보유 %d" % int(c.count), UiKit.SMALL, UiKit.TEXT_DIM, false, UiKit.R)
	UiKit.veil(self, r, UiKit.R_L, veil)


func _hand_a() -> Array[Dictionary]:
	return [
		{"kind": "job", "job_id": &"ninja", "job": _ninja, "head": "근접 / 암살 / 기동", "name": "닌자", "desc": "쌍검 연타와 그림자 베기.\n빠르지만 맞으면 아프다."},
		{"kind": "stat", "tier": 0, "glyph": "강", "head": "일반", "name": "강격", "desc": "공격력 +10%.", "value": "+10%", "count": 2},
		{"kind": "stat", "tier": 1, "glyph": "풍", "head": "희귀", "name": "질풍", "desc": "이동 속도 +15%.\n대시 쿨타임 -9%.", "value": "+15%", "count": 0},
		{"kind": "stat", "tier": 2, "glyph": "쇄", "head": "영웅", "name": "파쇄", "desc": "치명타 피해 +65%.", "value": "+65%", "count": 1},
		{"kind": "prism", "glyph": "쌍", "head": "프리즘", "name": "쌍둥이 칼날", "desc": "평타가 한 번 더 메아리친다.\n메아리는 피해 40%."},
	]


func _hand_b() -> Array[Dictionary]:
	return [
		{"kind": "legacy", "job_id": &"pirate", "job": _pirate, "head": "해적 유산 · 스킬", "name": "화약통", "desc": "화약통을 차서 터뜨린다.\n폭발은 적도 휩쓴다."},
		{"kind": "stat", "tier": 1, "glyph": "골", "head": "희귀", "name": "강골", "desc": "최대 체력 +22%.\n늘어난 만큼 바로 회복.", "value": "+22%", "count": 0},
		{"kind": "job", "job_id": &"novice", "job": _novice, "head": "맨주먹", "name": "졸라맨", "desc": "주먹 2연타 후 발차기.\n전직으로 강해진다."},
		{"kind": "locked", "glyph": "기", "head": "준비 중", "name": "기사", "desc": "정식 버전에서 열린다."},
		{"kind": "prism", "glyph": "뇌", "head": "프리즘", "name": "연쇄 번개", "desc": "치명타가 번개로 번진다.\n최대 4번 튄다."},
	]


func _cards_page(title: String, sub: String, hand: Array[Dictionary], sel_i: int, cur: int) -> void:
	_track(cur)
	UiKit.txt(self, Vector2(360, 88), title, UiKit.H1, UiKit.TEXT, true, UiKit.C)
	UiKit.txt(self, Vector2(360, 146), sub, UiKit.LABEL, UiKit.TEXT_DIM, false, UiKit.C)
	for i in hand.size():
		var r := Rect2(20, 190.0 + 158.0 * i, 680, 146)
		var sel := 1.0 if i == sel_i else 0.0
		if i == sel_i:
			r.position.y -= 4.0
		_card_row(r, hand[i], sel, 1.0 if (sel_i >= 0 and i != sel_i) else 0.0)
	UiKit.panel(self, Rect2(20, 984, 680, 168), &"sunken", UiKit.R_M)
	if sel_i >= 0:
		var c := hand[sel_i]
		UiKit.txt(self, Vector2(38, 998), String(c.name), UiKit.H3, UiKit.TEXT)
		UiKit.para(self, Vector2(38, 1042), "화약통을 발로 차 굴린다. 닿거나 2초 뒤 터져 주변을 휩쓴다. 스킬 쿨타임 9초.", UiKit.LABEL, UiKit.TEXT_DIM, 644, 3)
	else:
		UiKit.txt_in(self, Rect2(20, 984, 680, 168), "카드를 눌러 고른다", UiKit.BODY, UiKit.TEXT_FAINT, false)
	for b in _btns:
		b.draw(self)


func _p3() -> void:
	_cards_page("능력치 강화", "하나만 올린다.", _hand_a(), -1, 2)


func _p5() -> void:
	_cards_page("부 직업", "본업은 그대로. 다른 직업의 유산 하나를 잇는다.", _hand_b(), 0, 1)


func _cards_glow(hand: Array[Dictionary], sel_i: int) -> void:
	for i in hand.size():
		var r := Rect2(20, 190.0 + 158.0 * i, 680, 146)
		if i == sel_i:
			r.position.y -= 4.0
		var c := hand[i]
		var veiled := sel_i >= 0 and i != sel_i
		UiKit.card_glow(_glow, r, UiKit.tier_col(int(c.get("tier", 0))), 1.0 if i == sel_i else 0.0, c.kind == "prism", _t, 0.35 if veiled else 1.0)


func _p3_glow() -> void:
	_cards_glow(_hand_a(), -1)


func _p5_glow() -> void:
	_cards_glow(_hand_b(), 0)


# ============================================ PAGE 4: HUD parts ============================================

func _hud_mock(y: float, on_light: bool) -> void:
	var mx := 20.0
	if on_light:
		Ink.rect(self, Rect2(0, y - 14, W, 122), Pal.LIGHT)
	else:
		Ink.rect(self, Rect2(0, y - 14, W, 122), Pal.DARK)
	UiKit.badge(self, Rect2(mx, y, 56, 56), "닌", UiKit.job_col(&"ninja"), &"square")
	UiKit.badge(self, Rect2(mx + 36, y + 36, 26, 26), "해", UiKit.job_col(&"pirate"), &"square")
	UiKit.bar(self, Rect2(mx + 66, y + 4, 330, 28), 0.72, UiKit.GOOD, 0.84, 0.18)
	UiKit.txt(self, Vector2(mx + 66 + 318, y + 6), "86 / 120", UiKit.SMALL, UiKit.TEXT, true, UiKit.R, 4)
	for i in 4:
		UiKit.buff_chip(self, Rect2(mx + 66 + 38.0 * i, y + 40, 34, 22), ["속", "강", "은", "방"][i], [1, 3, 1, 2][i], [0.8, 0.45, 0.2, 1.0][i],
			[UiKit.ACCENT, UiKit.DANGER, UiKit.job_col(&"ninja"), UiKit.SHIELD][i])
	UiKit.txt(self, Vector2(W - mx - 70, y - 2), "STAGE 5", UiKit.H3, UiKit.TEXT, true, UiKit.R, 6)
	UiKit.pips(self, Vector2(W - mx - 142, y + 46), 3, 1, UiKit.ACCENT, 11.0, 6.0, UiKit.R, 1, 0.5 + 0.5 * sin(_t * 6.0))
	UiKit.txt(self, Vector2(W - mx - 70, y + 34), "01:42", UiKit.SMALL, UiKit.TEXT, true, UiKit.R, 4)
	UiKit.panel(self, Rect2(W - mx - 56, y, 56, 56), &"surface", UiKit.R_M, 0.92)
	UiKit.icon_pause(self, Vector2(W - mx - 28, y + 28), 34.0, UiKit.TEXT)
	UiKit.seg_bar(self, Rect2(mx, y + 76, W - mx * 2 - 40, 8), 4, 1, 0.55, UiKit.ACCENT, 0.5 + 0.5 * sin(_t * 6.0))
	UiKit.badge(self, Rect2(W - mx - 32, y + 64, 32, 32), "프", UiKit.ACCENT, &"circle", &"line")


func _p4() -> void:
	_head("UI KIT · HUD 부품", "막대, 구간, 점, 버프 칩, 배지, 고리, 아이콘")
	_hud_mock(112, true)
	_hud_mock(232, false)
	_cap(Vector2(W - 24, 338), "밝은 월드 위 / 어두운 월드 위", UiKit.R)

	_sec(346, "막대")
	var bx := 24.0
	UiKit.bar(self, Rect2(bx, 380, 330, 28), 1.0, UiKit.GOOD)
	_cap(Vector2(bx + 344, 384), "가득")
	UiKit.bar(self, Rect2(bx, 420, 330, 28), 0.55, UiKit.GOOD, 0.78)
	_cap(Vector2(bx + 344, 424), "피격 직후 (ghost)")
	UiKit.bar(self, Rect2(bx, 460, 330, 28), 0.66, UiKit.GOOD, -1.0, 0.4)
	_cap(Vector2(bx + 344, 464), "보호막 겹침")
	UiKit.bar(self, Rect2(bx, 500, 330, 28), 0.2, UiKit.DANGER, -1.0, 0.0, 0, 0.5 + 0.5 * sin(_t * 7.0))
	_cap(Vector2(bx + 344, 504), "체력 낮음 (pulse)")
	UiKit.bar(self, Rect2(bx, 540, 330, 28), 0.03, UiKit.DANGER)
	_cap(Vector2(bx + 344, 544), "거의 0")
	UiKit.txt(self, Vector2(360, 582), "두억시니", UiKit.H3, UiKit.TEXT, true, UiKit.C)
	UiKit.txt(self, Vector2(360, 616), "철퇴 괴수", UiKit.SMALL, UiKit.TEXT_DIM, false, UiKit.C)
	UiKit.bar(self, Rect2(20, 644, 680, 18), 0.58, UiKit.DANGER, 0.7, 0.0, 3)
	UiKit.seg_bar(self, Rect2(20, 682, 680, 8), 5, 2, 0.4, UiKit.ACCENT, 0.5)
	_cap(Vector2(20, 696), "보스 막대 (구간 눈금 3) · 스테이지 진행 (웨이브 5)")

	_sec(732, "점 · 버프 칩 · 고리")
	UiKit.pips(self, Vector2(24, 776), 3, 1, UiKit.tier_col(0), 12.0)
	UiKit.pips(self, Vector2(90, 776), 3, 2, UiKit.tier_col(1), 12.0)
	UiKit.pips(self, Vector2(156, 776), 3, 3, UiKit.tier_col(2), 12.0)
	UiKit.pips(self, Vector2(236, 776), 5, 2, UiKit.ACCENT, 14.0, 8.0, UiKit.L, 2, 0.5 + 0.5 * sin(_t * 6.0))
	var gl := ["속", "강", "은", "방", "흡"]
	var gs := [1, 3, 1, 12, 1]
	var gf := [1.0, 0.7, 0.45, 0.2, 0.05]
	var gcol := [UiKit.ACCENT, UiKit.DANGER, UiKit.job_col(&"ninja"), UiKit.SHIELD, UiKit.GOOD]
	for i in 5:
		UiKit.buff_chip(self, Rect2(372.0 + 40.0 * i, 764, 34, 22), gl[i], gs[i], gf[i], gcol[i])
	UiKit.progress_ring(self, Vector2(612, 776), 22.0, 6.0, 0.3, UiKit.ACCENT)
	UiKit.progress_ring(self, Vector2(672, 776), 22.0, 6.0, 0.82, UiKit.job_col(&"ninja"))

	_sec(812, "글자 배지 (모양 × 상태)")
	var shapes: Array[StringName] = [&"square", &"circle", &"hex", &"diamond"]
	var modes: Array[StringName] = [&"fill", &"line", &"off"]
	var cols := [UiKit.job_col(&"ninja"), UiKit.ACCENT, UiKit.tier_col(1), UiKit.tier_col(2)]
	var gly := ["닌", "능", "강", "쌍"]
	for i in 4:
		for m in 3:
			UiKit.badge(self, Rect2(24.0 + 70.0 * (i * 3 + m) * 0.82, 846, 52, 52), gly[i], cols[i], shapes[i], modes[m])
	UiKit.badge(self, Rect2(24, 916, 84, 84), "해", UiKit.job_col(&"pirate"), &"square")
	UiKit.badge(self, Rect2(124, 930, 56, 56), "맨", UiKit.job_col(&"novice"), &"square")
	UiKit.badge(self, Rect2(196, 944, 30, 30), "직", UiKit.ACCENT, &"circle", &"fill")
	UiKit.badge(self, Rect2(240, 946, 26, 26), "부", UiKit.job_col(&"ninja"), &"square")
	UiKit.badge(self, Rect2(286, 920, 76, 80), "쇄", UiKit.tier_col(2), &"hex")
	UiKit.badge(self, Rect2(378, 920, 76, 80), "골", UiKit.tier_col(0), &"hex")
	UiKit.badge_prism(self, Rect2(470, 918, 80, 84), "뇌", _t)
	UiKit.badge(self, Rect2(566, 916, 84, 84), "각", Pal.AWAKEN, &"square")
	_cap(Vector2(24, 1006), "84 · 56 · 30 · 26 · 능력치 (hex) · 프리즘 · 각성 (드문 빛)")

	_sec(1044, "아이콘")
	var ids: Array[StringName] = [&"attack", &"dash", &"skill", &"sub", &"pause", &"reroll", &"check", &"lock", &"arrow", &"close"]
	for i in ids.size():
		var c := Vector2(54.0 + 68.0 * i, 1104)
		UiKit.panel(self, Rect2(c.x - 28, c.y - 28, 56, 56), &"surface", UiKit.R_M)
		UiKit.icon(self, ids[i], c, 40.0, UiKit.TEXT)
		UiKit.txt_fit(self, Rect2(c.x - 33, c.y + 32, 66, 24), String(ids[i]), UiKit.SMALL, UiKit.TEXT_DIM, false)
	for i in 5:
		var c2 := Vector2(54.0 + 68.0 * i, 1210)
		UiKit.icon(self, ids[i], c2, [18.0, 24.0, 32.0, 48.0, 60.0][i], [UiKit.TEXT, UiKit.ACCENT, UiKit.job_col_b(&"ninja"), UiKit.DANGER, UiKit.TEXT_DIM][i])
	UiKit.icon_arrow(self, Vector2(420, 1210), 40.0, UiKit.TEXT, Vector2.LEFT)
	UiKit.icon_arrow(self, Vector2(480, 1210), 40.0, UiKit.TEXT, Vector2.UP)
	UiKit.icon_arrow(self, Vector2(540, 1210), 40.0, UiKit.TEXT, Vector2.DOWN)
	_cap(Vector2(W - 24, 1200), "크기 · 색 · 방향", UiKit.R)


func _p4_glow() -> void:
	UiKit.glow(_glow, Rect2(566, 916, 84, 84), UiKit.R_M, Pal.AWAKEN, 0.9)


# ====================================== PAGE 6: touch controls + hero ======================================

func _build_controls() -> void:
	var ncol := UiKit.job_col(&"ninja")
	_round(Vector2(96, 210), 75.0, &"attack", "", UiKit.TEXT)
	var p := _round(Vector2(262, 210), 75.0, &"attack", "", UiKit.TEXT)
	p.down = true
	p.press_k = 1.0
	_round(Vector2(404, 210), 50.0, &"dash", "", UiKit.TEXT)
	var cd := _round(Vector2(522, 210), 50.0, &"dash", "", UiKit.TEXT)
	cd.set_cd(1.6, 2.5)
	var cd2 := _round(Vector2(640, 210), 50.0, &"dash", "", UiKit.TEXT)
	cd2.set_cd(0.4, 2.5)
	_round(Vector2(80, 392), 56.0, &"", "표창", ncol)
	var s2 := _round(Vector2(208, 392), 56.0, &"", "일제포격", UiKit.job_col(&"pirate"))
	s2.set_cd(6.2, 9.0)
	var s3 := _round(Vector2(336, 392), 56.0, &"", "그림자", ncol)
	s3.pulse_k = 0.62
	var s4 := _round(Vector2(464, 392), 56.0, &"skill", "", ncol)
	s4.shake_k = 0.6
	s4.set_cd(3.0, 8.0)
	var s5 := _round(Vector2(584, 392), 50.0, &"sub", "", UiKit.job_col(&"pirate"))
	s5.appear_k = 0.45
	var s6 := _round(Vector2(672, 392), 34.0, &"", "화약통", UiKit.job_col(&"pirate"))
	# a live enemy node, scaled to its well (see _p6)
	UiKit.enemy_preview(self, &"grunt", Vector2(90, 1054), 84.0)


func _p6() -> void:
	_head("UI KIT · 조작과 캐릭터", "원형 버튼 상태, 스틱, 영웅 그리기, 적 미리보기")
	Ink.rect(self, Rect2(0, 100, W, 380), Pal.LIGHT)
	var ink := UiKit.a(Pal.DARK, 0.6)
	var caps := ["기본", "누름", "회피", "쿨 1.6초", "0.4초"]
	var cx := [96.0, 262.0, 404.0, 522.0, 640.0]
	for i in 5:
		UiKit.txt(self, Vector2(cx[i], 104.0 if i < 2 else 132.0), caps[i], UiKit.SMALL, ink, false, UiKit.C)
	var caps2 := ["글자", "두 줄 + 쿨", "준비 완료", "거부", "등장 중", "작게"]
	var cx2 := [80.0, 208.0, 336.0, 464.0, 584.0, 672.0]
	for i in 6:
		UiKit.txt(self, Vector2(cx2[i], 454), caps2[i], UiKit.SMALL, ink, false, UiKit.C)
	for rb in _rounds:
		rb.draw(self)

	_sec(492, "이동 스틱 · 쉬는 중 / 잡음 / 중간")
	Ink.rect(self, Rect2(0, 520, W, 190), Pal.LIGHT)
	UiKit.stick(self, Vector2(138, 615), Vector2(138, 615), 84.0, 38.0, 0.0)
	UiKit.stick(self, Vector2(360, 615), Vector2(360 + 48, 615 - 40), 84.0, 38.0, 1.0)
	UiKit.stick(self, Vector2(582, 615), Vector2(582 - 20, 615 + 10), 84.0, 38.0, 0.5)

	_sec(722, "영웅: figure() · portrait()")
	UiKit.portrait(self, Rect2(24, 756, 92, 122), _novice, _t)
	UiKit.portrait(self, Rect2(126, 756, 92, 122), _ninja, _t)
	UiKit.portrait(self, Rect2(228, 756, 92, 122), _pirate, _t, false, _ninja)
	UiKit.portrait(self, Rect2(330, 756, 92, 122), _ninja, _t, true)
	_cap(Vector2(70, 882), "맨몸", UiKit.C)
	_cap(Vector2(172, 882), "닌자", UiKit.C)
	_cap(Vector2(274, 882), "해적+유산", UiKit.C)
	_cap(Vector2(376, 882), "각성", UiKit.C)
	# free-standing figures (awakening screen style): halo = the flat WELL disc behind them
	UiKit.figure(self, _pirate, Vector2(584, 944), 1.7, _t, false, true)
	UiKit.figure(self, _ninja, Vector2(590, 1082), 0.8, _t, true)
	_cap(Vector2(512, 1040), "뒤집기", UiKit.R)

	_sec(912, "적 미리보기: enemy_preview() + well()")
	UiKit.panel(self, Rect2(24, 944, 430, 132), &"raised")
	UiKit.well(self, Rect2(36, 956, 108, 108), UiKit.DANGER)
	UiKit.chip(self, Vector2(160, 958), "새로운 적", UiKit.DANGER, &"solid")
	UiKit.txt(self, Vector2(160, 990), "졸개", UiKit.H2, UiKit.TEXT)
	UiKit.txt(self, Vector2(160, 1036), "칼을 치켜들면 뒤로 빠져라", UiKit.LABEL, UiKit.TEXT_DIM, false)

	_sec(1100, "덧빛 (glow_layer) — 드물게만")
	UiKit.panel(self, Rect2(24, 1134, 200, 110), &"raised")
	UiKit.txt_in(self, Rect2(24, 1134, 200, 110), "glow", UiKit.LABEL, UiKit.TEXT, false)
	UiKit.card(self, Rect2(248, 1134, 200, 110), UiKit.tier_col(2), 0.0, true, _t)
	UiKit.txt_in(self, Rect2(248, 1134, 200, 110), "prism", UiKit.LABEL, UiKit.TEXT, false)
	UiKit.card(self, Rect2(472, 1134, 224, 110), UiKit.tier_col(1), 1.0)
	UiKit.txt_in(self, Rect2(472, 1134, 224, 110), "selected", UiKit.LABEL, UiKit.TEXT, false)


func _p6_glow() -> void:
	UiKit.figure_glow(_glow, _pirate, Vector2(584, 944), 1.7, _t, true)
	UiKit.glow(_glow, Rect2(24, 1134, 200, 110), UiKit.R_L, UiKit.tier_col(2), 0.8)
	UiKit.card_glow(_glow, Rect2(248, 1134, 200, 110), UiKit.tier_col(2), 0.0, true, _t)


# ========================================= PAGE 7: a live UiScreen =========================================

func _p7() -> void:
	# a stand-in world under the screen's wash
	Ink.rect(self, Rect2(Vector2.ZERO, size), Pal.LIGHT)
	UiKit.figure(self, _ninja, Vector2(360, 250), 1.0, _t, false, false, null, false)
	UiKit.txt(self, Vector2(24, 16), "UiScreen · 실제 입력 경로", UiKit.H3, Pal.DARK)


func _steps(n: int) -> void:
	for i in n:
		_demo.tick(1.0 / 60.0)


func _tap(pos: Vector2) -> void:
	_demo.touch(0, pos, true)
	_steps(3)
	_demo.touch(0, pos, false)
	_steps(3)


## Drives the screen exactly like Ui does (layout, opened, tick, touch, drag) and checks every route.
func _build_screen() -> void:
	_demo = DemoScreen.new()
	add_child(_demo)
	_demo.layout()
	_demo.opened()
	var fails: PackedStringArray = PackedStringArray()
	var ev := _demo.events
	_demo.lock_until = 0.2
	_tap(Vector2(360, 806))                                   # ignored: the screen is still locked
	if _demo.events.size() != 0:
		fails.append("lock_until did not block the first tap")
	_steps(12)
	_tap(Vector2(200, 500))                                   # row of the first toggle → off
	_tap(Vector2(600, 698))                                   # third segment
	_tap(Vector2(200, 908))                                   # two-tap button: arms
	_tap(Vector2(520, 908))                                   # disabled button: denied
	_tap(Vector2(650, 396))                                   # 48 px close button, hit 14 px outside its edge
	_demo.touch(0, Vector2(360, 806), true)                   # press, slide off, release: nothing fires
	_demo.drag(0, Vector2(360, 300))
	var slid_off := not _demo.button(&"resume").down
	_demo.touch(0, Vector2(360, 300), false)
	_tap(Vector2(40, 200))                                    # outside everything
	ev = _demo.events
	var want := ["toggled(sound, false)", "seg_changed(size, 2)", "armed_button(quit)", "denied_button(retry)",
		"pressed_button(close)", "tapped(40, 200)", "released(40, 200)"]
	for i in want.size():
		if i >= ev.size() or ev[i] != want[i]:
			fails.append("event %d: want %s, got %s" % [i, want[i], ev[i] if i < ev.size() else "nothing"])
	if ev.size() != want.size():
		fails.append("%d events, expected %d" % [ev.size(), want.size()])
	if not slid_off:
		fails.append("sliding off did not release the button")
	if not _demo.button(&"quit").armed():
		fails.append("two-tap button is not armed")
	if _demo.glow_layer == null or _demo.glow_layer.get_parent() != _demo or _demo.glow_layer.material != Ink.add_mat():
		fails.append("glow_layer is not an additive child")
	_tap(Vector2(200, 908))                                   # second tap fires the armed button
	if _demo.events[_demo.events.size() - 1] != "pressed_button(quit)":
		fails.append("armed button did not fire on the second tap")
	# leave it in a telling state for the picture: one button armed again, the primary held down
	_tap(Vector2(200, 908))
	_demo.touch(0, Vector2(360, 806), true)
	_steps(6)
	if not _demo.any_touch_down():
		fails.append("any_touch_down() is false while a button is held")
	print("UISCREEN_TEST ok (%d events)" % _demo.events.size() if fails.is_empty() else "UISCREEN_TEST FAIL: " + "; ".join(fails))

