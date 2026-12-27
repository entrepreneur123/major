extends UiScreen
## Home. The field is already there with the bare figure standing on his mark (the world draws him);
## this page sets the game's name above him and, where the thumb rests, everything a player wants
## before a run — and nothing else:
##
##                    ( 꾸미기 ) ( 도감 ) ( 설정 )    seldom used: out of the thumb's way
##                 A S C E N D
##            최고 기록  라운드 12
##
##                  (the hero)
##
##            사슬꾼 · 라운드 7 · 하드                a saved run, when there is one
##     (     이어하기 · 라운드 7     ) ( 새 게임 )    … continues it, in the middle of the fight it was left in;
##     [ 기본 ][ 하드 ][ 챌린지 ]                    a new run asks once before it replaces a saved one
##     처음이라면 여기서. …                          the mode of the next new run, and one line on what it is
##
## Without a saved run the two buttons are one: 시작. The stack is kept short so that it never reaches
## the hero's feet, also on a 9:16 screen.
## 설정 is a small sheet over the page (소리, 진동, 절전). Android back leaves the app (or closes a sheet).

const NAME := "ASCEND"
const NAME_MAX := 104            # the name's size on a phone (it is fitted to the column)
const TRACK := 0.16              # letter spacing of the name, as a part of its size
const GAP := 12.0
const BIG := 96.0                # 이어하기 / 시작 / 새 게임
const PILL := 64.0               # 꾸미기, 도감, 설정 (their touch area is UiKit.TOUCH)
const PILL_W := 128.0
const SEG := 68.0                # a mode's segment
const ROW_H := 72.0              # a switch's row in 설정
const PAD := 28.0

var _name_fs: int = NAME_MAX
var _name_at := Vector2.ZERO
var _best: String = ""
var _best_w: float = 0.0
var _started: bool = false
var _mode: StringName = &"home"      # &"home" | &"settings" | &"new"
var _mode_t: float = 0.0
var _col := Vector2(32.0, 656.0)
var _saved: String = ""              # "사슬꾼 · 라운드 7 · 하드"
var _note: String = ""               # one line that has to be said (say), until the next tap
var _saved_at := Vector2.ZERO
var _saved_fits: bool = true
var _pitch_at := Vector2.ZERO
var _pitch_w: float = 0.0
var _panel := Rect2()
var _rules: PackedFloat32Array = PackedFloat32Array()
var _b_go: UiKit.Btn                 # 이어하기 (a saved run) or 시작
var _b_new: UiKit.Btn
var _b_modes: Array[UiKit.Btn] = []
var _b_skins: UiKit.Btn
var _b_codex: UiKit.Btn
var _b_set: UiKit.Btn
var _b_sound: UiKit.Btn
var _b_haptic: UiKit.Btn
var _b_saver: UiKit.Btn
var _b_close: UiKit.Btn
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn


func setup() -> void:
	_b_sound = add_button(&"sound", "소리", UiKit.Btn.ROW)
	_b_haptic = add_button(&"haptic", "진동", UiKit.Btn.ROW)
	_b_saver = add_button(&"saver", "절전 (30프레임)", UiKit.Btn.ROW)
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	_b_no = add_button(&"no", "취소")
	_b_yes = add_button(&"yes", "새 게임", UiKit.Btn.SOLID)
	_b_go = add_button(&"go", "시작", UiKit.Btn.SOLID)
	_b_new = add_button(&"new", "새 게임")
	for m in Mode.COUNT:
		var b := add_button(StringName("mode%d" % m), Mode.NAME[m])
		b.fs = UiKit.T_BODY + 2
		_b_modes.append(b)
	_b_skins = add_button(&"skins", "꾸미기")
	_b_codex = add_button(&"codex", "도감")
	_b_set = add_button(&"settings", "설정")
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_saver, _b_new]:
		b.fs = UiKit.T_BODY + 2
	for b: UiKit.Btn in [_b_skins, _b_codex, _b_set]:
		b.fs = UiKit.T_BODY
	_sync()


## One line over the buttons, in the place of the saved run's (or of the mode's, on a short screen).
func say(line: String) -> void:
	_note = line
	queue_redraw()


func _has_run() -> bool:
	return Save.has_run()


func _sync() -> void:
	var home := _mode == &"home"
	var has := _has_run()
	_b_go.set_label("이어하기 · %s %d" % [UiKit.ROUND_WORD, int(Save.run.get("stage", 1))] if has else "시작")
	_b_go.shown = home
	_b_new.shown = home and has
	_b_skins.shown = home
	_b_codex.shown = home
	_b_set.shown = home
	for m in Mode.COUNT:
		var b := _b_modes[m]
		b.shown = home
		b.look = UiKit.Btn.SOLID if m == Save.mode else UiKit.Btn.OUTLINE
		b.accent = Mode.col(m)
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_saver, _b_close]:
		b.shown = _mode == &"settings"
	_b_no.shown = _mode == &"new"
	_b_yes.shown = _mode == &"new"
	_b_sound.set_toggle(Save.sound)
	_b_haptic.set_toggle(Save.haptic)
	_b_saver.set_toggle(Save.saver)
	_saved = ""
	_note = ""
	if has:
		var d := Save.run
		_saved = "%s · %s %d" % [JobDB.name_of(StringName(String(d.get("job", "")))), UiKit.ROUND_WORD, int(d.get("stage", 1))]
		if int(d.get("mode", 0)) != Mode.NORMAL:
			_saved += " · " + Mode.name_of(int(d.get("mode", 0)))
	_best = ""
	var far := Save.best_of(Save.mode)
	if far > 0:
		# Save counts CLEARED rounds; the result page shows the round the hero REACHED (one more)
		_best = "최고 기록  %s %d" % [UiKit.ROUND_WORD, far + 1]
		if Save.mode != Mode.NORMAL:
			_best = "%s 최고 기록  %s %d" % [Mode.name_of(Save.mode), UiKit.ROUND_WORD, far + 1]
	_best_w = UiKit.tw(_best, UiKit.T_CAP, false)
	_pitch_w = UiKit.tw(Mode.PITCH[Save.mode], UiKit.T_CAP, false)


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	# the name sits where the enemy formation will stand (authored court point (0, −230), wherever
	# the screen puts it); the bare figure stands on his mark below it
	_name_fs = NAME_MAX
	while _name_fs > UiKit.T_HEAD and UiKit.tracked_w(NAME, _name_fs, _name_fs * TRACK, false) > w - 72.0:
		_name_fs -= 2
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	# top right: the three seldom-used doors
	var py := ui.my + 14.0
	_b_set.rect = Rect2(x + w - PILL_W, py, PILL_W, PILL)
	_b_codex.rect = Rect2(x + w - PILL_W * 2.0 - GAP, py, PILL_W, PILL)
	_b_skins.rect = Rect2(x + w - PILL_W * 3.0 - GAP * 2.0, py, PILL_W, PILL)
	# bottom: the mode's line, the modes, the way in
	var y := bottom - UiKit.T_CAP - 4.0
	_pitch_at = Vector2(cv.x * 0.5, y)
	y -= 12.0 + SEG
	var seg_w := (w - GAP * (Mode.COUNT - 1)) / float(Mode.COUNT)
	for m in Mode.COUNT:
		_b_modes[m].rect = Rect2(x + (seg_w + GAP) * m, y, seg_w, SEG)
	# a short screen: the way in is a little lower, so that the hero keeps air under his feet
	var feet := Cfg.to_canvas(Cfg.PLAYER_START).y
	var big := BIG if y - 20.0 - BIG >= feet + 36.0 else BIG - 14.0
	y -= 20.0 + big
	if _has_run():
		var new_w := floorf(w * 0.3)
		_b_go.rect = Rect2(x, y, w - new_w - GAP, big)
		_b_new.rect = Rect2(x + w - new_w, y, new_w, big)
	else:
		_b_go.rect = Rect2(x, y, w, big)
	# the saved run in words, when there is room between the hero's feet and the buttons
	_saved_at = Vector2(cv.x * 0.5, y - 16.0 - UiKit.T_CAP)
	_saved_fits = _saved_at.y >= feet + 14.0
	# the name: on the formation's spot, clear of the pills above and of the hero below
	var want := Cfg.to_canvas(Cfg.place(Vector2(0.0, -230.0))).y - _name_fs * 0.5
	var name_min := py + PILL + 36.0
	_name_at = Vector2(cv.x * 0.5, clampf(want, name_min, maxf(name_min, feet - 150.0 - _name_fs - 60.0)))
	# sheets (설정, the new-game question) rest at the bottom
	var ph := PAD + UiKit.T_NAME + 18.0 + ROW_H * 3.0 + 18.0 + BIG + PAD
	_panel = Rect2(x, bottom - ph, w, ph)
	_rules.clear()
	var ry := _panel.position.y + PAD + UiKit.T_NAME + 18.0
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_saver]:
		b.rect = Rect2(x + PAD, ry, w - PAD * 2.0, ROW_H)
		_rules.append(ry + ROW_H)
		ry += ROW_H
	_b_close.rect = Rect2(x + PAD, _panel.end.y - PAD - BIG, w - PAD * 2.0, BIG)
	var bw := (w - PAD * 2.0 - GAP) * 0.5
	_b_no.rect = Rect2(x + PAD, _panel.end.y - PAD - BIG, bw, BIG)
	_b_yes.rect = Rect2(x + PAD + bw + GAP, _panel.end.y - PAD - BIG, bw, BIG)


func opened() -> void:
	lock_until = 0.15
	anim_until = 0.5
	var i := 0
	for b: UiKit.Btn in [_b_go, _b_new, _b_modes[0], _b_modes[1], _b_modes[2]]:
		b.born = 0.1 + 0.03 * i
		i += 1
	_b_skins.born = 0.17
	_b_codex.born = 0.2
	_b_set.born = 0.23


## 닫기 of the wardrobe and of the 도감 lies where the modes are: the second tap of a double tap on it must not
## change the mode.
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed and t < 0.45:
		for b in _b_modes:
			if b.hit(pos):
				return
	super.touch(index, pos, pressed)


func pressed_button(id: StringName) -> void:
	match id:
		&"go":
			_start(_has_run())
		&"new":
			_enter(&"new")
		&"yes":
			_start(false)
		&"no", &"close":
			_enter(&"home")
		&"codex":
			Sfx.play(&"ui_confirm", 0.7)
			ui.open_codex()
			return
		&"skins":
			Sfx.play(&"ui_confirm", 0.7)
			ui.open_skins()
			return
		&"settings":
			_enter(&"settings")
		&"sound":
			Save.set_sound(not Save.sound)
			Sfx.play(&"ui_tap", 0.6)
			_sync()
		&"haptic":
			Save.set_haptic(not Save.haptic)
			G.haptic(2)
			_sync()
		&"saver":
			Save.set_saver(not Save.saver)
			_sync()
		_:
			var s := String(id)
			if s.begins_with("mode"):
				Save.set_mode(int(s.substr(4)))
				G.haptic(1)
				_sync()
	touch_anim(0.25)


func _enter(mode: StringName) -> void:
	_mode = mode
	_mode_t = t
	_sync()
	layout()
	touch_anim(0.3)


func key(code: int) -> void:
	if (code == KEY_ENTER or code == KEY_SPACE) and _mode == &"home":
		_start(_has_run())


## Android back: a sheet closes; on the page itself it leaves the app.
func back() -> bool:
	if _mode != &"home":
		_enter(&"home")
		return true
	Save.write()
	get_tree().quit()
	return true


func _start(resume: bool) -> void:
	if _started:
		return
	_started = true
	Sfx.play(&"ui_confirm")
	G.haptic(1)
	if resume:
		ui.resume_game()
	else:
		ui.start_game()


func _draw() -> void:
	var e := UiKit.out(UiKit.prog(t, 0.0, 0.22))
	# the name settles into place: its letters close up the last little bit
	var track := _name_fs * (TRACK + 0.05 * (1.0 - e))
	UiKit.text_tracked(self, _name_at.x, _name_at.y, NAME, _name_fs, UiKit.a(UiKit.INK, e), track, false)
	if _best != "" and t >= 0.12:
		UiKit.text(self, _name_at.x, _name_at.y + _name_fs + 20.0, _best, UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _best_w)
	if _mode == &"home":
		var over := _note if _note != "" else _saved
		if over != "" and _saved_fits and t >= _b_go.born:
			UiKit.text(self, _saved_at.x, _saved_at.y, over, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
		if _saved != "" and not _saved_fits:       # a short screen: whose run it is stands under the name
			UiKit.text(self, _name_at.x, _name_at.y + _name_fs + 20.0 + (UiKit.T_CAP * 1.5 if _best != "" else 0.0), _saved, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
		if _note != "" and not _saved_fits:
			UiKit.text(self, _pitch_at.x, _pitch_at.y, _note, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
		elif t >= _b_modes[0].born:
			UiKit.text(self, _pitch_at.x, _pitch_at.y, Mode.PITCH[Save.mode], UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _pitch_w)
		draw_buttons()
		return
	# a sheet over the page
	var k := UiKit.out(UiKit.prog(t, _mode_t, 0.12))
	UiKit.fill(self, Rect2(Vector2.ZERO, canvas()), UiKit.a(UiKit.PAPER, 0.8 * k))
	var dy := 18.0 * (1.0 - k)
	var r := _panel
	if _mode == &"new":
		var h := PAD + UiKit.T_NAME + 14.0 + UiKit.T_BODY + 26.0 + BIG + PAD
		r = Rect2(_panel.position.x, _panel.end.y - h, _panel.size.x, h)
	UiKit.panel(self, Rect2(r.position + Vector2(0.0, dy), r.size))
	var hx := r.position.x + PAD
	var hy := r.position.y + PAD + dy
	if _mode == &"settings":
		UiKit.text(self, hx, hy, "설정", UiKit.T_NAME, UiKit.INK, false)
		for i in _rules.size() - 1:
			UiKit.rule(self, hx, r.end.x - PAD, _rules[i], UiKit.FAINT, 2.0)
	else:
		UiKit.text(self, hx, hy, "새 게임을 시작할까요?", UiKit.T_NAME, UiKit.INK, false)
		UiKit.text(self, hx, hy + UiKit.T_NAME + 14.0, "저장된 진행(%s)은 사라집니다" % _saved, UiKit.T_BODY, UiKit.GREY, false)
	draw_buttons()
