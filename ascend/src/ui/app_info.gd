class_name AppInfo
extends UiScreen
## 앱 정보: which build this is, what it does with what it knows about the player (tells), and, on the pages after that, the terms of
## what the game is made with, as they ask to be handed on — the font (SIL OFL), the engine (MIT) and what the engine itself is built
## with (Engine.get_copyright_info / get_license_info). It lies over the home screen (설정).
##
##     앱 정보
##     ASCEND 0.14.0
##     개인정보
##     이름, 전화번호, 이메일, 위치는 …            as many pages as that needs (_told); then: small print
##                        1 / 61
##     ( < ) (       닫기       ) ( > )

const FS := 18
const PITCH := 24.0
const PER_LINE := 70               # small letters a line holds
const BTN := 88.0
const TELL_PITCH := 38.0

const FONTS := {"res://assets/fonts/OFL.txt": "Pretendard"}

static var _all := PackedStringArray()     # the whole text, a line of the page each (made once)
static var _task := -1                     # ... by another thread (ahead)

var _told: Array[Array] = []       # the first pages: of each its blocks [heading, lines, y]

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


## What it says about itself: a heading, then its words. KEEP IT TRUE, and the same as store/privacy_ko.md: what is sent stands in Net
## and Cloud, how long it is kept in server/src (index.ts clean, account.ts), what a phone's own backup takes in export_presets.cfg.
static func tells() -> Array[Array]:
	var out: Array[Array] = [
		["개인정보", "이름, 전화번호, 이메일, 위치는 묻지 않습니다. 인터넷에 처음 연결되면 서버가 무작위 계정 번호를 만들고, 게임 진행과 판 결과를 그 번호로 저장합니다. ID와 닉네임은 직접 만들었을 때만 저장합니다. 비밀번호는 원래 글자를 알 수 없는 값으로 바꾸어 보관합니다."],
		["어디에 얼마나", "Cloudflare의 서버에 암호화된 연결로 보냅니다. ID가 있는 계정은 삭제할 때까지, ID가 없는 계정은 마지막으로 접속한 날부터 400일 동안 보관합니다. 끝낸 판이 하나도 없으면 30일입니다. 닉네임을 정하면 닉네임, 직업, 기록이 랭킹에서 다른 사람에게 보입니다. 닉네임을 신고하면 누가 어떤 닉네임을 신고했는지 180일 동안 보관합니다."],
		["지우기", "계정 화면의 '계정 삭제'를 누르면 서버와 이 휴대폰의 기록이 함께 지워집니다. 앱을 지운 뒤에는 %s/delete 에서 ID와 비밀번호로 지울 수 있습니다." % Net.BASE.trim_prefix("https://")],
		["휴대폰의 기록", "게임 진행은 이 휴대폰에도 저장됩니다. 휴대폰의 백업 기능을 켜 두면 사용자의 구글 계정에도 보관될 수 있습니다."],
	]
	if Ads.on_phone() or Iap.on_phone():
		out.append(["광고와 결제", "광고는 직접 골랐을 때만 나옵니다. 광고를 보여 주기 위해 Google AdMob이 광고 ID, 대략적인 위치, 광고 사용 기록을 처리합니다. 결제는 Google Play가 처리하며, 카드 번호는 저희에게 오지 않습니다."])
	out.append(["개인정보처리방침과 문의", "%s · %s" % [Seller.policy(), Seller.mail()]])
	out.append(["오픈소스", "글꼴 Pretendard (SIL OFL 1.1). 게임 엔진 Godot Engine (MIT). 라이선스 전문은 다음 장부터 있습니다."])
	return out


## Everything that has to be said, in lines.
static func lines() -> PackedStringArray:
	var out := PackedStringArray()
	_put(out, "글꼴 · Pretendard. SIL Open Font License 1.1을 따릅니다. (큰 제목의 손글씨는 이 게임을 위해 그린 것입니다.)\n")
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
	_told.assign([[]])
	var y := _top + UiKit.T_NAME + 40.0         # (under the version)
	for tell in tells():
		var words := UiKit.lines_of(String(tell[1]), UiKit.T_BODY, _col.y, false, 0)
		var h := UiKit.T_NAME + 14.0 + TELL_PITCH * words.size()
		if y + h > _pager_y - 14.0:            # (a block stays whole)
			_told.append([])
			y = _top
		_told[-1].append([tell[0], words, y])
		y += h + 24.0
	_pages = _told.size() + maxi(1, ceili(float(_all.size()) / float(_per)))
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
	var small := _at - _told.size()        # which page of the small print (below 0: one of the first)
	UiKit.sign(self, _col.x, ui.my + 18.0, "앱 정보" if small < 0 else "오픈소스 라이선스", UiKit.T_TITLE, UiKit.INK)
	if _at == 0:
		UiKit.text(self, _col.x, _top, "%s %s" % [ProjectSettings.get_setting("application/config/name", ""), version()], UiKit.T_NAME, UiKit.INK, false)
	for block: Array in _told[_at] if small < 0 else []:
		UiKit.text(self, _col.x, block[2], block[0], UiKit.T_NAME, UiKit.INK, false)
		for i in (block[1] as PackedStringArray).size():
			UiKit.text(self, _col.x, block[2] + UiKit.T_NAME + 14.0 + TELL_PITCH * float(i), block[1][i], UiKit.T_BODY, UiKit.TEXT2, false)
	for i in mini(_per, _all.size() - small * _per) if small >= 0 else 0:
		var s := _all[small * _per + i]
		if s != "":
			UiKit.text(self, _col.x, _top + PITCH * float(i), s, FS, UiKit.INK if s.begins_with("— ") else UiKit.TEXT2, false)
	UiKit.text(self, _col.x + _col.y * 0.5, _pager_y, "%d / %d" % [_at + 1, _pages], UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
	draw_buttons()
