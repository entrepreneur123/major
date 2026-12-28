extends UiScreen
## Home. The field is already there with the bare figure standing on his mark (the world draws him);
## this page sets the game's name above him and, where the thumb rests, everything a player wants
## before a run — and nothing else:
##
##                    ( 꾸미기 ) ( 도감 ) ( 설정 )    seldom used: out of the thumb's way
##                 A S C E N D                       lettered like the title card of an old cartoon, on its bar
##                 ===========
##               랜드 1 · 골목 패거리                 the land chosen below, and how far he got in it
##                최고 스테이지 27
##
##                  (the hero)
##             ───────────────────                    … on one long stroke of the brush: his ground
##
##               사슬꾼 · 스테이지 7                  a saved run, when there is one
##     (    이어하기 · 스테이지 7    ) ( 새 게임 )    … continues it, in the middle of the fight it was left in;
##     [1✓][2][🔒][🔒][🔒][🔒][🔒][🔒]                a new run asks once before it replaces a saved one
##     랜드 2 열기 · 스테이지 30에 간 직업 2 / 3       the eight lands (a tap chooses one), and one line: what the
##                                                   chosen one still asks for the next — or, after a tap on a
##                                                   closed one, what opens it
##
## Without a saved run the two buttons are one, 시작 — or, in a land that was finished once, the two places it may
## be started at. The stack is kept short so that it never reaches the hero's feet, also on a 9:16 screen.
## 설정 is a small sheet over the page (소리, 진동, 번쩍임 줄이기, 절전, the two skill buttons' order, and the way to AppInfo).
## Android back leaves the app (or closes a sheet).

const NAME := "ASCEND"
const NAME_MAX := 270            # the name's size on a phone (it is fitted to the column, and to what stands over and under it)
const NAME_CAP := 0.9            # its letters are this tall (tools/gen_sign.py: TALL), in em
const TRACK := 0.045             # letter spacing of the name, as a part of its size
const BAR := 0.052               # the bar under it: how thick, and how far below, in em
const BAR_GAP := 0.10
const HERO_H := 158.0            # what the bare figure takes over his feet, and a little air
const DOOR := 42                 # the words 꾸미기, 도감, 설정 (lettered, as the titles of those pages are)
const GAP := 12.0
const BIG := 96.0                # 이어하기 / 시작 / 새 게임
const PILL := 64.0               # 꾸미기, 도감, 설정 (their touch area is UiKit.TOUCH)
const PILL_W := 128.0
const SEG := 68.0                # a land's tile
const SEG_GAP := 10.0
const ROW_H := UiKit.TOUCH       # a switch's row in 설정 (no lower: the one above would take its touches)
const PAD := 28.0
const LINE_H := 38.0              # from one line under the name to the next
const UNDER := 24.0 + UiKit.T_BODY + LINE_H      # ... and what the two of them take

var _name_fs: int = NAME_MAX
var _name_at := Vector2.ZERO          # the middle of the line it stands on
var _name_w: float = 0.0
var _ground_y: float = 0.0
var _land: String = ""               # "랜드 1 · 골목 패거리"
var _best: String = ""               # "최고 스테이지 27", "50스테이지 완료"
var _done: bool = false
var _started: bool = false
var _mode: StringName = &"home"      # &"home" | &"settings" | &"new"
var _mode_t: float = 0.0
var _col := Vector2(32.0, 656.0)
var _saved: String = ""              # "사슬꾼 · 스테이지 7"
var _gone: String = ""               # ... and what 새 게임 says about it
var _note: String = ""               # one line that has to be said (say), until the next tap
var _saved_at := Vector2.ZERO
var _saved_fits: bool = true
var _goal: String = ""               # the line under the lands
var _asked: int = 0                  # the closed land that was tapped (its condition is shown), 0 = none
var _goal_at := Vector2.ZERO
var _panel := Rect2()
var _rules: PackedFloat32Array = PackedFloat32Array()
var _b_go: UiKit.Btn                 # 이어하기 (a saved run) or 시작
var _b_new: UiKit.Btn
var _b_skip: UiKit.Btn               # start at Land.SKIP (a finished land)
var _b_lands: Array[UiKit.Btn] = []
var _b_skins: UiKit.Btn
var _b_codex: UiKit.Btn
var _b_set: UiKit.Btn
var _b_sound: UiKit.Btn
var _b_haptic: UiKit.Btn
var _b_saver: UiKit.Btn
var _b_calm: UiKit.Btn
var _b_swap: UiKit.Btn
var _b_terms: UiKit.Btn
var _b_close: UiKit.Btn
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn
var _b_yes_skip: UiKit.Btn


func setup() -> void:
	_b_sound = add_button(&"sound", "소리", UiKit.Btn.ROW)
	_b_sound.steps = Save.SOUND_WORD
	_b_haptic = add_button(&"haptic", "진동", UiKit.Btn.ROW)
	_b_saver = add_button(&"saver", "절전 (30프레임)", UiKit.Btn.ROW)
	_b_calm = add_button(&"calm", "번쩍임·흔들림 줄이기", UiKit.Btn.ROW)
	_b_swap = add_button(&"swap", "스킬 버튼 좌우 바꾸기", UiKit.Btn.ROW)
	_b_terms = add_button(&"terms", "앱 정보", UiKit.Btn.ROW)
	_b_terms.set_value("%s ›" % AppInfo.version())
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	_b_no = add_button(&"no", "취소")
	_b_yes = add_button(&"yes", "새 게임", UiKit.Btn.SOLID)
	_b_yes_skip = add_button(&"yes_skip", "%s %d" % [UiKit.ROUND_WORD, Land.SKIP], UiKit.Btn.SOLID)
	_b_go = add_button(&"go", "시작", UiKit.Btn.SOLID)
	_b_new = add_button(&"new", "새 게임")
	_b_skip = add_button(&"skip", "%s %d부터" % [UiKit.ROUND_WORD, Land.SKIP], UiKit.Btn.SOLID)
	for n in range(1, Land.COUNT + 1):
		var b := add_button(StringName("land%d" % n), str(n))
		b.fs = UiKit.T_BODY + 2
		_b_lands.append(b)
	_b_skins = add_button(&"skins", "꾸미기")
	_b_codex = add_button(&"codex", "도감")
	_b_set = add_button(&"settings", "설정")
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap, _b_terms, _b_new]:
		b.fs = UiKit.T_BODY + 2
	for b: UiKit.Btn in [_b_skins, _b_codex, _b_set]:
		b.fs = DOOR
		b.lettered = true
	_sync()


## One line over the buttons, in the place of the saved run's (or of the lands' line, on a short screen).
func say(line: String) -> void:
	_note = line
	queue_redraw()


func _has_run() -> bool:
	return Save.has_run()


func _sync() -> void:
	var home := _mode == &"home"
	var has := _has_run()
	var done := Save.land_done(Save.land)
	var away := has and int(Save.run.get("land", 1)) != Save.land       # the saved run is not in the land that is chosen
	var on := ("%s · " % Land.label(int(Save.run.get("land", 1))) if away else "") + "%s %d" % [UiKit.ROUND_WORD, _saved_stage()] if has else ""
	_b_go.set_label("이어하기 · %s" % on if has else "%s 1부터" % UiKit.ROUND_WORD if done else "시작")
	_b_go.look = UiKit.Btn.OUTLINE if done and not has else UiKit.Btn.SOLID
	_b_go.shown = home
	_b_skip.shown = home and done and not has
	_b_new.shown = home and has
	_b_skins.shown = home
	_b_codex.shown = home
	_b_set.shown = home
	for i in _b_lands.size():
		var b := _b_lands[i]
		b.shown = home
		b.look = UiKit.Btn.SOLID if i + 1 == Save.land else UiKit.Btn.OUTLINE
		b.set_label(str(i + 1) if Save.land_open(i + 1) else "")
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap, _b_terms, _b_close]:
		b.shown = _mode == &"settings"
	_b_no.shown = _mode == &"new"
	_b_yes.shown = _mode == &"new"
	_b_yes_skip.shown = _mode == &"new" and done
	_b_yes.set_label("%s 1" % UiKit.ROUND_WORD if done else "새 게임")
	_b_yes.look = UiKit.Btn.OUTLINE if done else UiKit.Btn.SOLID
	_b_sound.step = Save.sound_step()
	_b_haptic.set_toggle(Save.haptic)
	_b_saver.set_toggle(Save.saver)
	_b_calm.set_toggle(Save.reduce_fx)
	_b_swap.set_toggle(Save.hint_seen("pad_mirror"))
	_saved = ""
	_note = ""
	if has:
		var d := Save.run
		_saved = "%s · %s %d" % [JobDB.name_of(StringName(String(d.get("job", "")))), UiKit.ROUND_WORD, _saved_stage()]
		if away:
			_saved = "%s · %s" % [Land.label(int(d.get("land", 1))), _saved]
		_gone = "저장된 진행(%s)은 사라집니다" % _saved
	_land = "%s · %s" % [Land.label(Save.land), Land.name_of(Save.land)]
	_done = done
	var far := Save.reached(Save.land)
	_best = "%s %d 완료" % [UiKit.ROUND_WORD, Land.STAGES] if done else "최고 %s %d" % [UiKit.ROUND_WORD, far] if far > 0 else ""
	_goal = _goal_line()


## The stage the saved run goes on at (a run still at the cards before its first fight: that fight's).
func _saved_stage() -> int:
	return maxi(int(Save.run.get("stage", 1)), int(Save.run.get("from", 1)))


## What the chosen land still asks for the next one, or what opens the closed land that was tapped.
func _goal_line() -> String:
	if _asked > 0:
		if not Land.made(_asked):
			return "%s · 준비 중" % Land.label(_asked)
		return "%s에서 직업 %d개로 %s %d에 가면 열린다" % [Land.label(_asked - 1), Land.GATE_JOBS, UiKit.ROUND_WORD, Land.GATE]
	var n := Save.land
	if n == 1 and Save.reached(1) == 0:
		return ""                                 # (he has not fought yet: lands and stages mean nothing to him)
	var jobs := Save.gate_jobs(n)
	var count := "%s %d에 간 직업" % [UiKit.ROUND_WORD, Land.GATE]
	if jobs.size() < Land.GATE_JOBS and Land.made(n + 1):
		var who := PackedStringArray()
		for id in jobs:
			who.append(JobDB.name_of(id))
		return "%s 열기 · %s %d / %d%s" % [Land.label(n + 1), count, jobs.size(), Land.GATE_JOBS, "" if who.is_empty() else " (%s)" % ", ".join(who)]
	if not Save.land_done(n):
		return "%s %d까지 깨면 %s %d부터 시작할 수 있다" % [UiKit.ROUND_WORD, Land.STAGES, UiKit.ROUND_WORD, Land.SKIP]
	return ""                                     # (nothing left to ask for)


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	# the name sits where the enemy formation will stand (authored court point (0, −230), wherever
	# the screen puts it); the bare figure stands on his mark below it
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	# top right: the three seldom-used doors
	var py := ui.my + 14.0
	_b_set.rect = Rect2(x + w - PILL_W, py, PILL_W, PILL)
	_b_codex.rect = Rect2(x + w - PILL_W * 2.0 - GAP, py, PILL_W, PILL)
	_b_skins.rect = Rect2(x + w - PILL_W * 3.0 - GAP * 2.0, py, PILL_W, PILL)
	# bottom: the lands' line, the lands, the way in
	var y := bottom - UiKit.T_CAP - 4.0
	_goal_at = Vector2(cv.x * 0.5, y)
	y -= 12.0 + SEG
	var seg_w := (w - SEG_GAP * (Land.COUNT - 1)) / float(Land.COUNT)
	for i in _b_lands.size():
		_b_lands[i].rect = Rect2(x + (seg_w + SEG_GAP) * i, y, seg_w, SEG)
	# a short screen: the way in is a little lower, so that the hero keeps air under his feet
	var feet := Cfg.to_canvas(Cfg.PLAYER_START).y
	var big := BIG if y - 20.0 - BIG >= feet + 36.0 else BIG - 14.0
	y -= 20.0 + big
	if _has_run():
		var new_w := floorf(w * 0.3)
		_b_go.rect = Rect2(x, y, w - new_w - GAP, big)
		_b_new.rect = Rect2(x + w - new_w, y, new_w, big)
	elif _b_skip.shown:
		var half := (w - GAP) * 0.5
		_b_go.rect = Rect2(x, y, half, big)
		_b_skip.rect = Rect2(x + half + GAP, y, half, big)
	else:
		_b_go.rect = Rect2(x, y, w, big)
	# the saved run in words, when there is room between the hero's feet and the buttons
	_saved_at = Vector2(cv.x * 0.5, y - 16.0 - UiKit.T_CAP)
	_saved_fits = _saved_at.y >= feet + 14.0
	_ground_y = feet + 9.0
	# the name: on the formation's spot, clear of the pills above and of the hero below, as large as the room between them
	# (what stands under its letters: the bar, the land, the record)
	var name_min := py + PILL + 34.0
	var name_max := feet - HERO_H - UNDER
	var wide := UiKit.tracked_w(NAME, NAME_MAX, NAME_MAX * TRACK) / float(NAME_MAX)
	_name_fs = int(minf(minf(NAME_MAX, (w - 24.0) / wide), (name_max - name_min) / (NAME_CAP + BAR_GAP + BAR)))
	_name_w = wide * float(_name_fs)
	var name_h := (NAME_CAP + BAR_GAP + BAR) * float(_name_fs)
	var want := Cfg.to_canvas(Cfg.place(Vector2(0.0, -230.0))).y - name_h * 0.5
	_name_at = Vector2(cv.x * 0.5, clampf(want, name_min, maxf(name_min, name_max - name_h)) + NAME_CAP * float(_name_fs))
	# sheets (설정, the new-game question) rest at the bottom
	var ph := PAD + UiKit.T_NAME + 18.0 + ROW_H * 6.0 + 18.0 + BIG + PAD
	_panel = Rect2(x, bottom - ph, w, ph)
	_rules.clear()
	var ry := _panel.position.y + PAD + UiKit.T_NAME + 18.0
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap, _b_terms]:
		b.rect = Rect2(x + PAD, ry, w - PAD * 2.0, ROW_H)
		_rules.append(ry + ROW_H)
		ry += ROW_H
	_b_close.rect = Rect2(x + PAD, _panel.end.y - PAD - BIG, w - PAD * 2.0, BIG)
	var row: Array[UiKit.Btn] = [_b_no, _b_yes]
	if Save.land_done(Save.land):
		row.append(_b_yes_skip)
	var bw := (w - PAD * 2.0 - GAP * (row.size() - 1)) / float(row.size())
	for i in row.size():
		row[i].rect = Rect2(x + PAD + (bw + GAP) * i, _panel.end.y - PAD - BIG, bw, BIG)
		row[i].fs = UiKit.T_BTN if row.size() < 3 else UiKit.T_BODY + 2


func opened() -> void:
	lock_until = 0.15
	anim_until = 0.5
	var i := 0
	for b: UiKit.Btn in [_b_go, _b_new, _b_skip]:
		b.born = 0.1
	for b in _b_lands:
		b.born = 0.13 + 0.012 * i
		i += 1
	_b_skins.born = 0.17
	_b_codex.born = 0.2
	_b_set.born = 0.23


## 닫기 of the wardrobe and of the 도감 lies where the lands are: the second tap of a double tap on it must not
## change the land.
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed and t < 0.45:
		for b in _b_lands:
			if b.hit(pos):
				return
	super.touch(index, pos, pressed)


func pressed_button(id: StringName) -> void:
	match id:
		&"go":
			_start(_b_go, _has_run())
		&"skip":
			_start(_b_skip, false, Land.SKIP)
		&"yes_skip":
			_start(_b_yes_skip, false, Land.SKIP)
		&"new":
			_enter(&"new")
		&"yes":
			_start(_b_yes, false)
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
			Save.set_sound_step(posmod(Save.sound_step() - 1, 3))
			Sfx.play(&"ui_tap", 0.6)
			_sync()
		&"haptic":
			Save.set_haptic(not Save.haptic)
			G.haptic(2)
			_sync()
		&"saver":
			Save.set_saver(not Save.saver)
			_sync()
		&"calm":
			Save.set_calm(not Save.reduce_fx)
			_sync()
		&"swap":
			ui.pad.call("set_mirrored", not Save.hint_seen("pad_mirror"))
			_sync()
		&"terms":
			AppInfo.open(ui, self)
			return
		_:
			var s := String(id)
			if s.begins_with("land"):
				_choose(int(s.substr(4)))
	touch_anim(0.25)


func _choose(n: int) -> void:
	G.haptic(1)
	_asked = 0 if Save.land_open(n) else n
	Save.set_land(n)
	if _asked == 0:
		# its book is opened now, once the tile has answered the finger, not when the run starts (a tenth of a second or more on a phone)
		get_tree().create_timer(0.15).timeout.connect(Formations.table.bind(n))
	_sync()
	layout()                              # (a finished land has two ways in)


func _enter(mode: StringName) -> void:
	_mode = mode
	_mode_t = t
	_sync()
	layout()
	touch_anim(0.3)


func key(code: int) -> void:
	if (code == KEY_ENTER or code == KEY_SPACE) and _mode == &"home":
		_start(_b_go, _has_run())


## Android back: a sheet closes; on the page itself it leaves the app.
func back() -> bool:
	if _started:
		return true                       # (it reads "불러오는 중", and the run comes in a moment: a page that went back would look like a no)
	if _mode != &"home":
		_enter(&"home")
		return true
	Save.write()
	get_tree().quit()
	return true


## (a tap in the first second or two finds the jobs still being read: the button says so, and the run starts by itself)
func _start(b: UiKit.Btn, resume: bool, from: int = 1) -> void:
	if _started:
		return
	_started = true
	Sfx.play(&"ui_confirm")
	G.haptic(1)
	if not ui.when_read(ui.resume_game if resume else ui.start_game.bind(from)):
		lock_until = INF
		b.set_label("불러오는 중")
		queue_redraw()


func _draw() -> void:
	var e := UiKit.out(UiKit.prog(t, 0.0, 0.22))
	# the name settles into place: its letters close up the last little bit
	var track := _name_fs * (TRACK + 0.05 * (1.0 - e))
	UiKit.text_tracked(self, _name_at.x, _name_at.y, NAME, _name_fs, UiKit.a(UiKit.INK, e), track)
	var ly := _name_at.y + (BAR_GAP + BAR) * float(_name_fs)
	var bar := (_name_w * 0.5 + 6.0) * UiKit.out(UiKit.prog(t, 0.08, 0.26))
	_draw_bar(Vector2(_name_at.x - bar, ly - BAR * 0.5 * float(_name_fs)), bar * 2.0, BAR * float(_name_fs))
	# the ground he stands on: one long stroke
	var gw := 208.0 * UiKit.out(UiKit.prog(t, 0.06, 0.3))
	UiKit.rule(self, _name_at.x - gw, _name_at.x + gw, _ground_y, UiKit.INK, 4.0)
	ly += 24.0
	if t >= 0.12:
		UiKit.text(self, _name_at.x, ly, _land, UiKit.T_BODY, UiKit.INK, false, UiKit.C)
		if _best != "":
			var bw := UiKit.tw(_best, UiKit.T_CAP, false)
			UiKit.text(self, _name_at.x + (15.0 if _done else 0.0), ly + LINE_H, _best, UiKit.T_CAP, UiKit.GREY, false, UiKit.C, bw)
			if _done:
				UiKit.check(self, Vector2(_name_at.x - bw * 0.5 - 5.0, ly + LINE_H + UiKit.T_CAP * 0.5), 11.0, UiKit.DONE)
	if _mode == &"home":
		var over := _note if _note != "" else _saved
		if over != "" and _saved_fits and t >= _b_go.born:
			UiKit.text(self, _saved_at.x, _saved_at.y, over, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
		if _saved != "" and not _saved_fits:       # a short screen: whose run it is stands under the name
			UiKit.text(self, _name_at.x, ly + LINE_H * (2.0 if _best != "" else 1.0), "저장된 진행 · " + _saved, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
		if _note != "" and not _saved_fits:
			UiKit.text(self, _goal_at.x, _goal_at.y, _note, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
		elif t >= _b_lands[0].born:
			UiKit.text(self, _goal_at.x, _goal_at.y, _goal, UiKit.fit(_goal, UiKit.T_CAP, _col.y, false, 16), UiKit.GREY, false, UiKit.C)
		draw_buttons()
		_draw_marks()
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
		UiKit.sign(self, hx, hy - 8.0, "설정", UiKit.T_NAME + 14, UiKit.INK)
		for i in _rules.size() - 1:
			UiKit.rule(self, hx, r.end.x - PAD, _rules[i], UiKit.FAINT, 2.0)
	else:
		UiKit.text(self, hx, hy, "%s에서 새 게임을 시작할까요?" % Land.label(Save.land), UiKit.T_NAME, UiKit.INK, false)
		UiKit.text(self, hx, hy + UiKit.T_NAME + 14.0, _gone, UiKit.fit(_gone, UiKit.T_BODY, r.size.x - PAD * 2.0, false, 18), UiKit.GREY, false)
	draw_buttons()


## The bar under the name: one stroke of the same pen, its ends cut off as square as the letters' are.
func _draw_bar(at: Vector2, long: float, w: float) -> void:
	var way := PackedVector2Array()
	var ws := PackedFloat32Array()
	for i in 9:
		var u := float(i) / 8.0
		way.append(at + Vector2(long * u, sin(u * 7.0 + 0.6) * w * 0.1 - (u - 0.5) * w * 0.35))
		ws.append(w * (0.94 + 0.1 * sin(u * 9.0 + 2.0)))
	Ink.pressed(self, way, ws, UiKit.INK)


## What a land's tile says besides its number: a tick on a finished one, a lock on a closed one.
func _draw_marks() -> void:
	for i in _b_lands.size():
		var b := _b_lands[i]
		if t < b.born + UiKit.DUR_IN:
			continue
		if not Save.land_open(i + 1):
			UiKit.lock(self, b.rect.get_center(), 1.0, UiKit.INK)
		elif Save.land_done(i + 1):
			UiKit.check(self, Vector2(b.rect.end.x - 6.0, b.rect.position.y + 6.0), 13.0, UiKit.DONE)
