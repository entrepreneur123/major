class_name AppInfo
extends UiScreen
## 앱 정보: which build this is, what it does with what it knows about the player (nothing leaves the phone), and, on the pages after
## the first, the terms of what the game is made with, as they ask to be handed on — the two fonts (SIL OFL), the engine (MIT) and
## what the engine itself is built with (Engine.get_copyright_info / get_license_info). It lies over the home screen (설정).
##
##     앱 정보
##     ASCEND 0.13.0
##     개인정보
##     이 앱은 개인정보를 수집하거나 …             page 1; from page 2 on: small print
##                        1 / 61
##     ( < ) (       닫기       ) ( > )

const FS := 18
const PITCH := 24.0
const PER_LINE := 70               # small letters a line holds
const BTN := 88.0
## What it says about itself: a heading, then its lines. (Keep it true: the app asks for no permission but the vibration's, and holds
## no code that sends anything; Android's own backup is allowed in export_presets.cfg.)
const TELLS: Array[Array] = [
	["개인정보", "이 앱은 개인정보를 수집하거나 전송하지 않습니다. 인터넷 권한도 쓰지 않습니다."],
	["게임 기록", "이 기기에 저장됩니다. 휴대폰의 백업 기능을 켜 두면 사용자의 구글 계정에도 보관될 수 있습니다. 백업이 없으면 앱을 지울 때 기록도 지워집니다."],
	["오픈소스", "글꼴 Pretendard (SIL OFL 1.1). 게임 엔진 Godot Engine (MIT). 라이선스 전문은 다음 장부터 있습니다."],
]
const TELL_PITCH := 38.0

const FONTS := {"res://assets/fonts/OFL.txt": "Pretendard"}

static var _all := PackedStringArray()     # the whole text, a line of the page each (made once)
static var _task := -1                     # ... by another thread (ahead)

var _told: Array[PackedStringArray] = []   # TELLS, broken into lines as wide as the page

var _host: UiScreen = null
var _at: int = 0                   # the page
var _per: int = 30
var _pages: int = 1
var _col := Vector2(32.0, 656.0)
var _top: float = 0.0
var _pager_y: float = 0.0
var _b_close: UiKit.Btn
var _b_prev: UiKit.Btn
var _b_next: UiKit.Btn


static func open(root: Ui, host: UiScreen) -> void:
	if host.over != null:
		return
	var d := AppInfo.new()
	d._host = host
	d.ui = root
	d._b_prev = d.add_button(&"prev", "‹")
	d._b_close = d.add_button(&"close", "닫기", UiKit.Btn.SOLID)
	d._b_next = d.add_button(&"next", "›")
	ahead()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	host.over = d
	host.add_child(d)
	d.layout()
	d.opened()


## 설정 is open, and the way here is in it: the small print takes too long to fold for it to begin with the tap.
static func ahead() -> void:
	if _all.is_empty() and _task < 0:
		_task = WorkerThreadPool.add_task(func() -> void: _all = lines())


static func version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", ""))


## Everything that has to be said, in lines.
static func lines() -> PackedStringArray:
	var out := PackedStringArray()
	_put(out, "글꼴 · Pretendard. SIL Open Font License 1.1을 따른다. (큰 제목의 손글씨는 이 게임을 위해 그린 것이다.)\n")
	for path: String in FONTS:
		_put(out, "\n— %s\n" % FONTS[path])
		_put(out, FileAccess.get_file_as_string(path))
	_put(out, "\n— Godot Engine\n")
	_put(out, Engine.get_license_text())
	_put(out, "\n— Godot Engine: third-party components\n")
	for c: Dictionary in Engine.get_copyright_info():
		_put(out, "\n%s" % c.name)
		for p: Dictionary in c.parts:
			for who: String in p.copyright:
				_put(out, "(c) %s" % who)
			_put(out, "License: %s" % p.license)
	var terms := Engine.get_license_info()
	for id: String in terms:
		_put(out, "\n— License: %s\n" % id)
		_put(out, String(terms[id]))
	return out


## A text, folded to the page. (By the number of its letters: there are too many of them to be measured one by one on a phone.)
static func _put(out: PackedStringArray, text: String) -> void:
	for para in _paras(text):
		var line := ""
		for word in para.split(" "):
			while word.length() > PER_LINE:
				if line != "":
					out.append(line)
					line = ""
				out.append(word.left(PER_LINE))
				word = word.substr(PER_LINE)
			if line != "" and _long(line) + 1 + _long(word) > PER_LINE:
				out.append(line)
				line = word
			else:
				line = word if line == "" else line + " " + word
		if line != "" or out.is_empty() or out[-1] != "":      # (never two empty lines on end)
			out.append(line)


## Its paragraphs: most of these texts were broken into lines for a typewriter, and a line that was broken twice cannot be read.
static func _paras(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var run := ""                          # the paragraph so far
	var full := false                      # ... whose last line went to the end of its line
	for raw in text.replace("\r", "").replace("\t", " ").split("\n"):
		var s := raw.strip_edges()
		if s.length() > 3 and s.replace("-", "").replace("=", "").replace("*", "") == "":
			s = ""                         # (a rule made of dashes)
		if run != "" and (s == "" or not full):
			out.append(run)
			run = ""
		if s == "":
			out.append("")
		else:
			run = s if run == "" else run + " " + s
		full = raw.length() > 54
	if run != "":
		out.append(run)
	return out


## How much of a line it takes, in letters: a Hangul syllable nearly two, five capitals as much as six small ones.
static func _long(s: String) -> float:
	var n := float(s.length())
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0xAC00:
			n += 0.9
		elif c >= 0x41 and c <= 0x5A:
			n += 0.22
	return n


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.3
	for b in buttons:
		b.born = 0.0
	Sfx.play(&"ui_flip", 0.5)


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_top = ui.my + 18.0 + UiKit.T_TITLE + 24.0
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - BTN
	_pager_y = by - 16.0 - UiKit.T_CAP
	_b_prev.rect = Rect2(_col.x, by, 110.0, BTN)
	_b_next.rect = Rect2(_col.x + _col.y - 110.0, by, 110.0, BTN)
	_b_close.rect = Rect2(_col.x + 122.0, by, _col.y - 244.0, BTN)
	_per = maxi(1, int((_pager_y - 14.0 - _top) / PITCH))
	_pages = 1 + maxi(1, ceili(float(_all.size()) / float(_per)))
	_told.clear()
	for tell in TELLS:
		_told.append(UiKit.lines_of(String(tell[1]), UiKit.T_BODY, _col.y, false, 5))
	_at = clampi(_at, 0, _pages - 1)


func close() -> void:
	if _host != null and _host.over == self:
		_host.over = null
		_host.touch_anim(0.05)
	queue_free()


func pressed_button(id: StringName) -> void:
	match id:
		&"close": close()
		&"prev": _turn(-1)
		&"next": _turn(1)


func _turn(by: int) -> void:
	_at = posmod(_at + by, _pages)
	queue_redraw()


func key(code: int) -> void:
	match code:
		KEY_ENTER, KEY_SPACE: close()
		KEY_LEFT: _turn(-1)
		KEY_RIGHT: _turn(1)


func back() -> bool:
	close()
	return true


func _draw() -> void:
	wash()
	UiKit.sign(self, _col.x, ui.my + 18.0, "앱 정보" if _at == 0 else "오픈소스 라이선스", UiKit.T_TITLE, UiKit.INK)
	if _at == 0:
		_draw_tells()
	for i in mini(_per, _all.size() - (_at - 1) * _per) if _at > 0 else 0:
		var s := _all[(_at - 1) * _per + i]
		if s != "":
			UiKit.text(self, _col.x, _top + PITCH * float(i), s, FS, UiKit.INK if s.begins_with("— ") else UiKit.TEXT2, false)
	UiKit.text(self, _col.x + _col.y * 0.5, _pager_y, "%d / %d" % [_at + 1, _pages], UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
	draw_buttons()


func _draw_tells() -> void:
	var y := _top
	UiKit.text(self, _col.x, y, "%s %s" % [ProjectSettings.get_setting("application/config/name", ""), version()], UiKit.T_NAME, UiKit.INK, false)
	y += UiKit.T_NAME + 44.0
	for i in TELLS.size():
		UiKit.text(self, _col.x, y, String(TELLS[i][0]), UiKit.T_NAME, UiKit.INK, false)
		y += UiKit.T_NAME + 16.0
		for line in _told[i]:
			UiKit.text(self, _col.x, y, line, UiKit.T_BODY, UiKit.TEXT2, false)
			y += TELL_PITCH
		y += 30.0
