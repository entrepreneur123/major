extends UiScreen
## 계정: where the progress is kept, and by what name. (Net does all of it; server/README.md says what the server keeps.)
##
##     계정
##     ID 없이 하는 중                              &"home": without an ID: why to make one, and the two ways to it.
##     기록은 서버에도 저장되지만, ID가 …               With one: the ID
##     ( ID 만들기 ) (  로그인  )
##     닉네임                      정하지 않음 ›
##     지금 서버에 저장                 3분 전 ›
##     …                                         another password, new recovery code, log out, delete
##     (              닫기              )
##
## Every other view is a page of the same kind: words, fields, the button that does it right under them (so that the phone's keyboard,
## when it is up, leaves both to be seen), and the way back at the foot.
##   make, login, recover, name, renew, repass     fields. Whoever makes an ID or takes his first nickname without one says that he is 14 or older
##   code                                  the recovery code: shown this once, so only its own button leaves it
##   choose, sure                          two progresses, one stays: which; and what that means
##   logout, erase, erase2                 asked, and the last one twice
##
## FIELDS are the engine's LineEdit without a look of its own in a box of ours. Touches never reach it (Ui takes them all): the page
## focuses it and puts the caret where it was tapped. While one is written in, the game's keys are off (Pad: P is a pause, and a letter).
## Dev: --keyboard=PX: as if the phone's keyboard covered so much (logical px) while a field is written in.

const GAP := 12.0
const BTN := 88.0
const FIELD_H := 92.0
const ROW_H := UiKit.TOUCH
const PAD := 28.0
const HEAD := 34
const LINE := 38.0                    # from one line of body text to the next

const TITLE := {&"home": "계정", &"make": "ID 만들기", &"login": "로그인", &"recover": "비밀번호 찾기", &"name": "닉네임", &"renew": "새 복구 코드", &"repass": "비밀번호 바꾸기", &"code": "복구 코드",
	&"choose": "기록 고르기", &"sure": "기록 고르기", &"logout": "로그아웃", &"erase": "계정 삭제", &"erase2": "정말 삭제할까요?"}
## The fields of a view, and the button under them.
const FORM := {&"make": [&"id", &"pw"], &"login": [&"id", &"pw"], &"recover": [&"id", &"code", &"pw"], &"name": [&"nick"], &"renew": [&"pw"], &"repass": [&"pw", &"new"]}
const DO := {&"make": "만들기", &"login": "로그인", &"recover": "비밀번호 바꾸고 로그인", &"name": "규칙에 동의하고 정하기", &"renew": "새 코드 받기", &"repass": "바꾸기"}
const SAY := {
	&"make": "이메일이나 전화번호는 묻지 않습니다. 비밀번호를 잊었을 때 쓸 복구 코드를 바로 다음에 보여 드립니다.",
	&"login": "",
	&"recover": "ID를 만들 때 받은 복구 코드를 넣고 새 비밀번호를 정합니다. 다른 휴대폰에서는 로그아웃됩니다.",
	&"name": "랭킹에 이 이름으로 나옵니다. 한 주에 한 번 바꿀 수 있습니다.",
	&"name_rules": "닉네임 규칙: 욕설, 음란한 말, 차별하거나 괴롭히는 말, 남을 사칭하는 닉네임은 쓸 수 없습니다. 여러 사람이 신고한 닉네임은 랭킹에서 가려지고, 계속 어기면 랭킹에서 빠집니다.",
	&"name_hid": "여러 사람이 신고해서 지금 닉네임이 랭킹에서 가려졌습니다. 다른 닉네임을 정하면 다시 나옵니다. 기록은 그대로입니다.",
	&"repass": "다른 휴대폰에서는 로그아웃됩니다. 복구 코드도 새것으로 바뀌어 바로 다음에 보여 드립니다.",
	&"renew": "지금 쓰는 비밀번호를 넣으면 새 복구 코드를 드립니다. 전에 받은 코드는 못 쓰게 됩니다.",
	&"logout": "기록을 서버에 저장한 뒤 이 휴대폰에서는 지웁니다. 같은 ID로 로그인하면 모두 돌아옵니다.",
	&"logout_old": "이 앱은 이 ID의 기록보다 오래된 버전이라 서버에 저장하지 못합니다. 지금 로그아웃하면 이 휴대폰에서 새로 한 것은 사라집니다. 로그아웃하지 않고 앱을 업데이트하면 모두 이어집니다.",
	&"young": "만 14세 미만은 ID와 닉네임을 만들 수 없습니다. ID 없이도 게임은 모두 할 수 있습니다.",
	&"erasing": "계정을 지웠는지 서버의 답을 받지 못했습니다. 연결되면 확인해서, 지워졌으면 이 휴대폰의 기록도 지웁니다.",
	&"not_erased": "계정은 지워지지 않고 그대로 있습니다. 지우려면 '계정 삭제'를 다시 눌러 주세요.",
}
const WAITING := "잠시만요"
const FAULT := {
	"offline": "서버에 연결하지 못했습니다. 잠시 뒤에 다시 해 주세요.",
	"server": "서버에 문제가 있습니다. 잠시 뒤에 다시 해 주세요.",
	"linked": "이 계정에는 이미 ID가 있습니다.",
	"taken": "이미 누가 쓰고 있는 ID입니다.",
	"short_password": "비밀번호는 8자부터입니다.",
	"weak_password": "비밀번호를 ID와 다르게 정해 주세요.",
	"name_form": "닉네임은 한글, 영문, 숫자로 2~10자입니다.",
	"name_word": "닉네임에 쓸 수 없는 말이 들어 있습니다.",
	"name_taken": "이미 누가 쓰고 있는 닉네임입니다.",
	"no_account": "로그인이 풀렸습니다. 다시 로그인해 주세요.",
	"old": "이 ID의 기록은 더 새로운 버전에서 저장했습니다. 앱을 업데이트해 주세요.",
	"out": "로그인이 풀렸습니다. 다시 로그인해 주세요.",
	"id_form": "ID는 영문과 숫자로 4~16자입니다.",
	"code_form": "복구 코드는 글자와 숫자 20개입니다.",
	"empty": "비밀번호를 넣어 주세요.",
	"age": "만 14세 이상인지 표시해 주세요.",
}


## A box to write in.
class Field:
	var id: StringName
	var label: String
	var hint: String
	var edit := LineEdit.new()
	var rect := Rect2()
	var shown := false

	func _init(page: Control, which: StringName, name: String, inside: String, most: int, keys: int) -> void:
		id = which
		label = name
		hint = inside
		edit.max_length = most
		edit.virtual_keyboard_type = keys
		edit.placeholder_text = inside
		edit.context_menu_enabled = false
		edit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edit.secret_character = "•"
		edit.caret_blink = true
		for box: StringName in [&"normal", &"focus", &"read_only"]:
			edit.add_theme_stylebox_override(box, StyleBoxEmpty.new())
		edit.add_theme_font_override(&"font", G.font_bold)
		edit.add_theme_font_size_override(&"font_size", UiKit.T_BTN)
		edit.add_theme_color_override(&"font_color", UiKit.INK)
		edit.add_theme_color_override(&"font_uneditable_color", UiKit.GREY)
		edit.add_theme_color_override(&"font_placeholder_color", UiKit.PAPER.lerp(UiKit.INK, 0.4))
		edit.add_theme_color_override(&"caret_color", UiKit.INK)
		edit.add_theme_color_override(&"selection_color", UiKit.FAINT)
		edit.add_theme_color_override(&"font_selected_color", UiKit.INK)
		edit.add_theme_constant_override(&"caret_width", 3)
		page.add_child(edit)

	## `right` = what stands in the box beside the words.
	func put(r: Rect2, right: float) -> void:
		rect = r
		edit.position = r.position + Vector2(PAD - 4.0, 0.0)
		edit.size = Vector2(r.size.x - PAD * 2.0 + 8.0 - right, r.size.y)

	func words() -> String:
		return edit.text.strip_edges()

	## The caret goes to where the finger was.
	func point(x: float) -> void:
		var all := edit.secret_character.repeat(edit.text.length()) if edit.secret else edit.text
		var at := x - edit.position.x + edit.get_scroll_offset()
		var n := 0
		while n < all.length() and UiKit.tw(all.left(n + 1), UiKit.T_BTN, false) - at < at - UiKit.tw(all.left(n), UiKit.T_BTN, false):
			n += 1
		edit.deselect()
		edit.caret_column = n


var _view: StringName = &"home"
var _alone: bool = false              # the page was opened for the nickname only: it leads back to where he came from
var _fields: Dictionary = {}          # id -> Field
var _waits: bool = false              # the server has been asked
var _fault: String = ""
var _said: String = ""                # what has just been done
var _code: String = ""
var _pick: StringName = &""           # choose: &"phone" | &"account"
var _two: Dictionary = {}             # ... and what there is to choose from (Net.log_in)
var _up: float = 0.0                  # so far the page has made room for the keyboard
var _keys_off: bool = false           # this page has switched the game's keys off
var _seen: String = ""                # what the home view says, to see when it is no longer true
var _of14: bool = false               # he has said that he is old enough
var _doomed: String = ""              # the account he has deleted, as long as nobody knows whether it is gone (Net.erasing)

var _col := Vector2(32.0, 656.0)
var _lines: Array[Dictionary] = []    # the words of the view: {"x", "y", "s", "fs", "col", "heavy", "align"}
var _rules := PackedFloat32Array()
var _box := Rect2()                   # the panel behind the code
var _cards: Array[Rect2] = [Rect2(), Rect2()]
var _b: Dictionary = {}               # id -> Btn


## `args`: {"view": which (&"name": from the ranking)}
func setup(args: Dictionary = {}) -> void:
	_alone = args.get("view", &"") == &"name"
	for row: Array in [[&"make", "ID 만들기"], [&"login", "로그인"], [&"alone", "ID 없이 계속하기"], [&"copy", "복사"], [&"paste", "붙여넣기"], [&"see", "보기"], [&"lost", "비밀번호를 잊었습니다"], [&"of14", "만 14세 이상입니다"],
			[&"phone", ""], [&"account", ""], [&"do", ""], [&"sync", "지금 서버에 저장"], [&"name", "닉네임"], [&"repass", "비밀번호 바꾸기"], [&"renew", "새 복구 코드 받기"], [&"logout", "로그아웃"], [&"erase", "계정 삭제"], [&"back", ""], [&"yes", ""]]:
		_b[row[0]] = add_button(row[0], row[1])
	for id: StringName in [&"sync", &"name", &"repass", &"renew", &"logout", &"erase", &"of14"]:
		_b[id].look = UiKit.Btn.ROW
		_b[id].fs = UiKit.T_BODY + 2
	for id: StringName in [&"paste", &"see", &"lost", &"copy"]:
		_b[id].fs = UiKit.T_BODY
	_field(&"id", "ID", "영문·숫자 4~16자", 16, LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS)
	_field(&"pw", "비밀번호", "8자 이상", 64, LineEdit.KEYBOARD_TYPE_PASSWORD)
	_field(&"new", "새 비밀번호", "8자 이상", 64, LineEdit.KEYBOARD_TYPE_PASSWORD)
	_field(&"code", "복구 코드", "ABCD-EFGH-…", 40, LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS)
	_field(&"nick", "닉네임", "한글·영문·숫자 2~10자", 10, LineEdit.KEYBOARD_TYPE_DEFAULT)
	_b[&"of14"].set_toggle(false)
	Net.changed.connect(_on_net)
	_doomed = Net.id if Net.erasing else ""
	_view = args.get("view", &"home") if Net.on else &"home"


func _field(id: StringName, name: String, inside: String, most: int, keys: int) -> void:
	var f := Field.new(self, id, name, inside, most, keys)
	_fields[id] = f
	f.edit.text_submitted.connect(_on_enter.bind(id))
	f.edit.text_changed.connect(_on_typed)


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	Sfx.play(&"ui_flip", 0.5)
	if _view != &"home":
		_open_form()


func _exit_tree() -> void:
	if _keys_off:
		Pad.keyboard_enabled = true
	if Net.asking:
		Net.choose(&"", Callable())       # (left without an answer: he stays who he was)


# --- the views -----------------------------------------------------------------------------------------------------

func _go(view: StringName) -> void:
	_view = view
	_fault = ""
	if view != &"home":
		_said = ""
	_let_go_of_keys()
	if not view in FORM:
		for id: StringName in _fields:
			_fields[id].edit.text = ""    # (a password does not stay lying in a field)
	layout()
	touch_anim(0.3)
	if view in FORM:
		_open_form()


func _open_form() -> void:
	for id: StringName in [&"pw", &"new"]:
		_fields[id].edit.secret = true
	_b[&"see"].set_label("보기")
	if _view == &"name":
		_fields[&"nick"].edit.text = "" if Net.nick_hid else Net.nick
	var first: Field = _fields[FORM[_view][0]]
	if first.words() != "" and FORM[_view].size() > 1:
		first = _fields[FORM[_view][1]]   # (from 로그인 to 비밀번호 찾기 the ID comes along)
	if _rest_of_name() == "" or _view != &"name":
		_write_in(first)
		first.edit.caret_column = first.edit.text.length()


## What must be waited for until the nickname can be changed ("" = nothing). Rounded up: whoever comes back after that time can change it.
func _rest_of_name() -> String:
	var hours := ceili(float(Net.nick_next - Cal.now()) / 3600.0)
	if hours <= 0 or Net.nick == "":
		return ""
	return "%d일" % ceili(hours / 24.0) if hours > 24 else "%d시간" % hours


## The ID, the nickname and the state of things may have changed under the page.
func _on_net() -> void:
	_learn()
	if ui != null and not _waits and _view == &"home":
		layout()
		queue_redraw()


## Is it clear by now whether the deleted account is gone? Then it is said. True: just now.
func _learn() -> bool:
	if _doomed == "" or Net.erasing:
		return false
	_said = "계정을 지웠습니다." if Net.id != _doomed else SAY[&"not_erased"]
	_doomed = ""
	return true


## Is it his first ID, or a first nickname without one? Then he has to say that he is old enough.
func _asks_age() -> bool:
	return _view == &"make" or (_view == &"name" and Net.nick == "" and Net.login == "")


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_lines.clear()
	_rules.clear()
	_box = Rect2()
	for b in buttons:
		b.shown = false
		b.enabled = true
	for id: StringName in _fields:
		_fields[id].shown = false
	var low := cv.y - ui.inset_bottom - UiKit.MARGIN - BTN
	_show(&"back", Rect2(_col.x, low, _col.y, BTN), "취소", UiKit.Btn.OUTLINE)
	var y := ui.my + 18.0 + UiKit.T_TITLE + 30.0 - _up
	if _view in FORM:
		_lay_form(y)
	else:
		match _view:
			&"home": _lay_home(y)
			&"code": _lay_code(y)
			&"choose": _lay_choose(y)
			_: _lay_question(y)
	for id: StringName in _fields:
		_fields[id].edit.visible = _fields[id].shown
	_b[&"back"].enabled = not _waits


func _show(id: StringName, r: Rect2, label: String = "", look: int = -1) -> UiKit.Btn:
	var b: UiKit.Btn = _b[id]
	b.shown = true
	b.rect = r
	if label != "":
		b.set_label(label)
	if look >= 0:
		b.look = look
	return b


## Words from the left edge (or round the middle), as many lines as they need. Returns where the next thing may stand.
func _say(y: float, s: String, fs: int = UiKit.T_BODY, col: Color = UiKit.TEXT2, heavy: bool = false, align: int = UiKit.L) -> float:
	if s == "":
		return y
	for line in UiKit.lines_of(s, fs, _col.y, heavy, 0):
		_lines.append({"x": _col.x + (_col.y * 0.5 if align == UiKit.C else 0.0), "y": y, "s": line, "fs": fs, "col": col, "heavy": heavy, "align": align})
		y += LINE if fs <= UiKit.T_BODY else float(fs) + 14.0
	return y


func _lay_home(y: float) -> void:
	var x := _col.x
	var w := _col.y
	var half := (w - GAP) * 0.5
	var guest := Net.login == ""
	if not guest:
		_lines.append({"x": x, "y": y + 2.0, "s": "ID", "fs": UiKit.T_CAP, "col": UiKit.GREY, "heavy": false, "align": UiKit.L})
		y += UiKit.T_CAP + 10.0
	y = _say(y, "ID 없이 하는 중" if guest else Net.login, HEAD if guest else UiKit.T_NAME, UiKit.INK) + 6.0
	if not Net.on:
		_say(y, "이 빌드는 서버에 연결하지 않습니다. 기록은 이 휴대폰에만 있습니다.")
	elif Net.out:
		y = _say(y, "비밀번호가 바뀌었거나, 휴대폰 여러 대에서 로그인했거나, 계정이 삭제되었습니다. 다시 로그인하면 이 휴대폰에서 한 것까지 이어집니다.") + 8.0
		y = _say(y, "ID 없이 계속하면 이 휴대폰에 남은 기록으로 새 계정을 만듭니다.") + 18.0
		_show(&"login", Rect2(x, y, half, BTN), "다시 로그인", UiKit.Btn.SOLID)
		_show(&"alone", Rect2(x + half + GAP, y, half, BTN))
		y += BTN + 14.0
	elif guest:
		y = _say(y, ("기록은 서버에도 저장되지만, ID가 없으면 이 휴대폰에서만 열 수 있습니다." if Net.id != "" else "지금까지의 기록은 이 휴대폰에만 있습니다.")
			+ " ID를 만들면 휴대폰을 바꾸거나 앱을 지워도 이어서 할 수 있습니다.") + 18.0
		_show(&"make", Rect2(x, y, half, BTN), "", UiKit.Btn.SOLID)
		_show(&"login", Rect2(x + half + GAP, y, half, BTN), "로그인", UiKit.Btn.OUTLINE)
		y += BTN + 14.0
	else:
		y = _say(y, "다른 휴대폰에서 이 ID로 로그인하면 이어서 할 수 있습니다.") + 8.0
	if Net.on:
		var rows: Array[StringName] = [&"name", &"sync"]
		if Net.out:
			rows.clear()
		elif not guest:
			rows.append_array([&"repass", &"renew", &"logout"])
		if not Net.out:
			rows.append(&"erase")
		_b[&"name"].set_value("%s ›" % ("가려졌습니다" if Net.nick_hid else Net.nick if Net.nick != "" else "정하지 않음"), Net.nick == "")
		_b[&"sync"].set_value((WAITING if _waits else _ago(Net.synced_at)) + " ›", _waits)
		_b[&"sync"].enabled = not _waits
		for id: StringName in [&"repass", &"renew", &"logout", &"erase"]:
			_b[id].set_value("›", true)
		for id in rows:
			_show(id, Rect2(x + 4.0, y, w - 8.0, ROW_H))
			y += ROW_H
			_rules.append(y)
		y += 22.0
		if Net.erasing:
			_say(y, SAY[&"erasing"], UiKit.T_BODY, UiKit.INK)
		elif Net.old:
			_say(y, "이 ID의 기록은 더 새로운 버전에서 저장했습니다. 앱을 업데이트하면 다시 이어집니다.")
		elif _fault != "":
			_say(y, _fault, UiKit.T_BODY, UiKit.INK)
		elif not Net.online and not Net.out:
			_say(y, "서버에 연결하지 못했습니다. 기록은 이 휴대폰에 있고, 연결되면 저장합니다.")
		elif _said != "":
			_say(y, _said, UiKit.T_BODY, UiKit.INK)
		elif guest and Net.id != "":
			_say(y, "앱을 지워도 서버의 기록은 남습니다. 서버의 기록까지 지우려면 앱을 지우기 전에 '계정 삭제'를 누르세요.")
	_show(&"back", _b[&"back"].rect, "닫기", UiKit.Btn.OUTLINE if Net.on and (guest or Net.out) else UiKit.Btn.SOLID)


static func _ago(at: int) -> String:
	var sec := Cal.now() - at
	if at <= 0:
		return "아직 안 함"
	if sec < 60:
		return "방금"
	return "%d분 전" % (sec / 60) if sec < 3600 else "%d시간 전" % (sec / 3600) if sec < 86400 else "%d일 전" % (sec / 86400)


func _lay_form(y: float) -> void:
	var x := _col.x
	var w := _col.y
	var rest := _rest_of_name() if _view == &"name" else ""
	if _view == &"name" and Net.nick_hid:
		y = _say(y, SAY[&"name_hid"], UiKit.T_BODY, UiKit.INK) + 16.0
	for id: StringName in FORM[_view]:
		var f: Field = _fields[id]
		f.shown = true
		var name: String = "새 비밀번호" if id == &"pw" and _view == &"recover" else "지금 비밀번호" if id == &"pw" and _view == &"repass" else f.label
		_lines.append({"x": x + 4.0, "y": y, "s": name, "fs": UiKit.T_CAP, "col": UiKit.GREY, "heavy": false, "align": UiKit.L})
		y += UiKit.T_CAP + 12.0
		var beside := 0.0
		if id == &"pw" or id == &"code":
			var say := "보기" if id == &"pw" else "붙여넣기"
			beside = UiKit.tw(say, UiKit.T_BODY, false) + 44.0
			_show(&"see" if id == &"pw" else &"paste", Rect2(x + w - beside - 10.0, y + 12.0, beside, FIELD_H - 24.0))
		f.put(Rect2(x, y, w, FIELD_H), beside)
		f.edit.editable = not _waits and rest == ""
		y += FIELD_H + 22.0
	if _asks_age():
		_show(&"of14", Rect2(x + 4.0, y - 10.0, w - 8.0, ROW_H)).enabled = not _waits
		y += ROW_H + 4.0
	if _fault != "":
		y = _say(y - 6.0, _fault, UiKit.T_BODY, UiKit.INK) + 12.0
	elif rest != "":
		y = _say(y - 6.0, "%s 뒤에 바꿀 수 있습니다." % rest, UiKit.T_BODY, UiKit.INK) + 12.0
	var go := _show(&"do", Rect2(x, y, w, BTN), WAITING if _waits else DO[_view], UiKit.Btn.SOLID)
	go.enabled = not _waits and rest == ""
	y += BTN + 24.0
	if _view == &"login":
		_show(&"lost", Rect2(x, y, w, 72.0)).enabled = not _waits
	else:
		y = _say(y, SAY[_view])
	if _view == &"name":
		y = _say(y + 10.0, SAY[&"name_rules"])
	if _asks_age():
		_say(y + 10.0, SAY[&"young"])


func _lay_code(y: float) -> void:
	y = _say(y, "비밀번호를 잊으면 이 코드로만 다시 들어올 수 있습니다.", HEAD, UiKit.INK) + 6.0
	y = _say(y, "지금 한 번만 보여 드립니다. 종이에 적거나 화면을 캡처해 두세요.") + 22.0
	_box = Rect2(_col.x, y, _col.y, 232.0)
	var parts := _code.split("-")
	var half := (parts.size() + 1) / 2
	for i in 2:
		var line := " - ".join(parts.slice(0, half) if i == 0 else parts.slice(half))
		_lines.append({"x": _box.get_center().x, "y": y + 42.0 + 82.0 * float(i), "s": line, "fs": UiKit.fit(line, 52, _box.size.x - PAD * 2.0), "col": UiKit.INK, "heavy": true, "align": UiKit.C})
	y = _box.end.y + 20.0
	_show(&"copy", Rect2(_col.x, y, _col.y, BTN))
	_show(&"back", _b[&"back"].rect, "적어 두었습니다", UiKit.Btn.SOLID)


## Two progresses side by side.
func _lay_choose(y: float) -> void:
	y = _say(y, "이 ID에는 다른 기록이 있습니다.", HEAD, UiKit.INK) + 6.0
	y = _say(y, "두 기록은 합칠 수 없습니다. 계속할 하나를 골라 주세요. 고르지 않은 기록은 지워집니다.") + 22.0
	var w := (_col.y - GAP) * 0.5
	var tall := 0.0
	for i in 2:
		var r := Rect2(_col.x + (w + GAP) * float(i), y, w, 0.0)
		var sum: Dictionary = _two.phone if i == 0 else _two.account
		var ly := y + PAD
		var name: String = "이 휴대폰" if i == 0 else String(Net.asked_login())
		_lines.append({"x": r.position.x + 24.0, "y": ly, "s": name, "fs": UiKit.fit(name, UiKit.T_BTN, w - 96.0, false, UiKit.T_CAP), "col": UiKit.INK, "heavy": false, "align": UiKit.L})
		ly += UiKit.T_BTN + 24.0
		for row: Array in [["최고 기록", Land.label(sum.land) if sum.stage > 0 else "없음"], ["", "%s %d" % [UiKit.ROUND_WORD, sum.stage] if sum.stage > 0 else ""], ["코인", MetaArt.num(sum.coins)], ["보석", MetaArt.num(sum.gems)],
				["직업", "%d개" % sum.jobs], ["꾸미기", "%d개" % sum.skins], ["저장된 게임", "%d개" % sum.runs]]:
			_lines.append({"x": r.position.x + 24.0, "y": ly + 2.0, "s": row[0], "fs": UiKit.T_CAP, "col": UiKit.GREY, "heavy": false, "align": UiKit.L})
			_lines.append({"x": r.end.x - 24.0, "y": ly, "s": row[1], "fs": UiKit.T_BODY, "col": UiKit.INK, "heavy": false, "align": UiKit.R})
			ly += 44.0
		tall = ly - y + PAD - 18.0
		r.size.y = tall
		_cards[i] = r
		_show(&"phone" if i == 0 else &"account", r)
	y += tall + 24.0
	var go := _show(&"do", Rect2(_col.x, y, _col.y, BTN), "이 기록으로 계속", UiKit.Btn.SOLID)
	go.enabled = _pick != &""
	_show(&"back", _b[&"back"].rect, "로그인하지 않기")


func _lay_question(y: float) -> void:
	var yes := "로그아웃"
	match _view:
		&"logout":
			y = _say(y, SAY[&"logout_old" if Net.old else &"logout"])
			yes = "그래도 로그아웃" if Net.old else yes
		&"sure":
			var lost: Dictionary = _two.account if _pick == &"phone" else _two.phone
			y = _say(y, "이 휴대폰의 기록으로 계속합니다." if _pick == &"phone" else "%s의 기록으로 계속합니다." % Net.asked_login(), HEAD, UiKit.INK) + 6.0
			y = _say(y, "%s에 있던 기록은 지워지고 되돌릴 수 없습니다." % ("이 ID" if _pick == &"phone" else "이 휴대폰"))
			if lost.paid:
				y = _say(y + 12.0, "지워지는 기록에는 결제해서 얻은 것이 들어 있습니다.", UiKit.T_BODY, UiKit.INK)
			yes = "계속"
		&"erase":
			var sum := Cloud.summary(Cloud.build(""))
			y = _say(y, "이 계정의 모든 것이 서버와 이 휴대폰에서 지워집니다. 되돌릴 수 없습니다.", UiKit.T_BODY, UiKit.INK) + 14.0
			for line: String in ["코인 %s, 보석 %s" % [MetaArt.num(sum.coins), MetaArt.num(sum.gems)], "직업 %d개, 꾸미기 %d개" % [sum.jobs, sum.skins], "랜드 기록과 도감, 퀘스트, 시즌", "저장된 게임 %d개" % sum.runs if sum.runs > 0 else "", "랭킹 기록과 닉네임"]:
				y = _say(y, "–  " + line) if line != "" else y
			if sum.paid:
				y = _say(y + 12.0, "결제해서 얻은 것도 함께 지워집니다.", UiKit.T_BODY, UiKit.INK)
			yes = "삭제하기"
		&"erase2":
			y = _say(y, "%s 지우면 되살릴 수 없습니다." % ("%s 계정의 모든 기록을" % Net.login if Net.login != "" else "모든 기록을"), UiKit.T_BODY, UiKit.INK)
			yes = "모두 지우기"
	if _fault != "":
		_say(y + 14.0, _fault, UiKit.T_BODY, UiKit.INK)
	# the two answers share the foot. Where it is asked a second time they have changed places: a hurried double tap deletes nothing
	var r: Rect2 = _b[&"back"].rect
	var half := (r.size.x - GAP) * 0.5
	var left := Rect2(r.position, Vector2(half, BTN))
	var right := Rect2(r.position + Vector2(half + GAP, 0.0), Vector2(half, BTN))
	var last := _view == &"erase2"
	_show(&"back", right if last else left, "취소", UiKit.Btn.SOLID if _view in [&"erase", &"erase2"] else UiKit.Btn.OUTLINE)
	_show(&"yes", left if last else right, WAITING if _waits else yes, UiKit.Btn.OUTLINE if _view in [&"erase", &"erase2"] else UiKit.Btn.SOLID).enabled = not _waits


# --- the keyboard ----------------------------------------------------------------------------------------------------

func _writing() -> Field:
	for id: StringName in _fields:
		if _fields[id].edit.is_editing():
			return _fields[id]
	return null


func _let_go_of_keys() -> void:
	var f := _writing()
	if f != null:
		f.edit.unedit()
		f.edit.release_focus()
	_mind_keys()


## How much of the page the phone's keyboard covers, logical px.
func _covered() -> float:
	if G.args.has("keyboard"):
		return float(G.args.keyboard) if _writing() != null else 0.0
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	return float(DisplayServer.virtual_keyboard_get_height()) * canvas().y / maxf(1.0, float(DisplayServer.window_get_size().y))


## The field that is written in and the button under the fields stand over the keyboard; the title goes for it, if it must. (Looked at
## every frame: he goes on to the next field, or a line about a mistake comes in between, and the keyboard is as high as before.)
func _make_room() -> void:
	var kb := _covered()
	var f := _writing()
	var up := 0.0
	if kb > 0.0 and f != null and _view in FORM:
		var over := canvas().y - kb - 16.0
		up = clampf(_b[&"do"].rect.end.y + _up - over, 0.0, maxf(0.0, f.rect.position.y + _up - UiKit.T_CAP - 20.0 - ui.my))
	if absf(up - _up) > 0.5:
		_up = up
		layout()
		touch_anim(0.1)


## The game's keys are off while a field is written in. (Looked at every frame: LineEdit does not say it when it is told to begin or
## to end by the page itself.)
func _mind_keys() -> void:
	var on := _writing() != null
	if on != _keys_off:
		_keys_off = on
		Pad.keyboard_enabled = not on
		queue_redraw()


func _write_in(f: Field) -> void:
	f.edit.edit()
	_mind_keys()


func _on_typed(_s: String) -> void:
	if _fault != "":
		_fault = ""
		layout()
	queue_redraw()


## Enter: the next field, or it is done.
func _on_enter(_s: String, id: StringName) -> void:
	var row: Array = FORM.get(_view, [])
	var next := row.find(id) + 1
	if next < row.size() and _fields[row[next]].words() == "":
		_write_in(_fields[row[next]])
	else:
		_submit()


func tick(dt: float) -> void:
	super.tick(dt)
	_mind_keys()
	_make_room()
	if _view == &"home":
		var now := "%s %s" % [_ago(Net.synced_at), Net.online]
		if now != _seen:
			_seen = now
			layout()
			queue_redraw()


# --- what the buttons do ------------------------------------------------------------------------------------------------

func tapped(pos: Vector2) -> void:
	if _waits:
		return
	for id: StringName in _fields:
		var f: Field = _fields[id]
		if f.shown and f.edit.editable and f.rect.has_point(pos):
			if f.edit.is_editing() and _covered() <= 0.0:
				f.edit.unedit()           # (the keyboard was put away: only a new beginning brings it back)
			if not f.edit.is_editing():
				_write_in(f)
			f.point(pos.x)
			queue_redraw()
			return
	_let_go_of_keys()


func pressed_button(id: StringName) -> void:
	match id:
		&"make", &"login", &"name", &"repass", &"renew", &"logout", &"erase":
			_go(id)
		&"lost":
			_go(&"recover")
		&"see":
			var e: LineEdit = _fields[&"pw"].edit
			e.secret = not e.secret
			_fields[&"new"].edit.secret = e.secret
			_b[&"see"].set_label("보기" if e.secret else "숨기기")
			queue_redraw()
		&"paste":
			_fields[&"code"].edit.text = DisplayServer.clipboard_get().strip_edges().left(40)
			_on_typed("")
		&"copy":
			DisplayServer.clipboard_set(_code)
			_b[&"copy"].set_label("복사했습니다")
			touch_anim(0.1)
		&"of14":
			_of14 = not _of14
			_b[&"of14"].set_toggle(_of14)
			_on_typed("")
			touch_anim(0.2)
		&"phone", &"account":
			_pick = id
			layout()
			touch_anim(0.1)
		&"do":
			if _view == &"choose":
				_go(&"sure")
			else:
				_submit()
		&"sync":
			_wait()
			Net.sync_now(_on_synced)
		&"alone":
			Net.go_on_alone(_on_done.bind("ID 없이 이어서 합니다."))
		&"yes":
			_answered()
		&"back":
			_leave()


func _answered() -> void:
	match _view:
		&"erase":
			_go(&"erase2")
		&"erase2":
			_wait()
			_doomed = Net.id
			Net.erase(_on_done.bind("계정을 지웠습니다."))
		&"logout":
			_wait()
			Net.log_out(_on_done.bind("로그아웃했습니다."), Net.old)
		&"sure":
			_wait()
			Net.choose(_pick, _on_done.bind("이 기록으로 계속합니다."))


## 닫기, 취소, and the phone's own way back.
func _leave() -> void:
	if _waits:
		return
	match _view:
		&"home":
			ui.leave_page()
		&"code":
			_code = ""
			_go(&"home" if _two.is_empty() else &"choose")
		&"sure":
			_go(&"choose")
		&"choose":
			_wait()
			Net.choose(&"", _on_done.bind(""))
		&"recover":
			_go(&"login")
		&"name":
			_done_with_name()
		_:
			_go(&"home")


func _done_with_name() -> void:
	if _alone:
		ui.leave_page()
	else:
		_go(&"home")


func back() -> bool:
	if _view == &"code":
		_b[&"back"].deny()                # (shown this once: not to be lost to a slip of the thumb)
		queue_redraw()
	elif _writing() != null and _covered() > 0.0:
		_let_go_of_keys()
	else:
		_leave()
	return true


func key(code: int) -> void:
	if code == KEY_ESCAPE and _writing() != null:
		back()                              # (Pad, that hears it otherwise, is off while he writes)
	elif code == KEY_ENTER and _view == &"home":
		_leave()


func _wait() -> void:
	_waits = true
	_fault = ""
	_said = ""
	_let_go_of_keys()
	layout()
	touch_anim(0.1)


func _submit() -> void:
	if _waits or not _view in FORM:
		return
	var id: String = _fields[&"id"].words()
	var pw: String = _fields[&"pw"].edit.text
	var bad := ""
	for f: StringName in FORM[_view]:
		if bad != "":
			break
		match f:
			&"id": bad = "" if RegEx.create_from_string("^[A-Za-z0-9]{4,16}$").search(id) != null else "id_form"
			&"code": bad = "" if _fields[&"code"].words().replace("-", "").replace(" ", "").length() == 20 else "code_form"
			&"nick": bad = "" if RegEx.create_from_string("^[가-힣A-Za-z0-9]{2,10}$").search(_fields[&"nick"].words()) != null else "name_form"
			&"pw":
				if _view in [&"login", &"renew", &"repass"]:
					bad = "empty" if pw == "" else ""
				else:
					bad = "short_password" if pw.length() < 8 else "weak_password" if pw.to_lower() == id.to_lower() else ""
			&"new":
				var other: String = _fields[&"new"].edit.text
				bad = "short_password" if other.length() < 8 else "weak_password" if other.to_lower() == Net.login.to_lower() else ""
	if bad == "" and _asks_age() and not _of14:
		bad = "age"
	if bad != "":
		_fault = FAULT[bad]
		Sfx.play(&"ui_deny", 0.6)
		layout()
		queue_redraw()
		return
	var view := _view
	_wait()
	match view:
		&"make": Net.make_id(id, pw, _on_entered, _of14)
		&"renew": Net.make_id(Net.login, pw, _on_entered)
		&"repass": Net.new_password(pw, _fields[&"new"].edit.text, _on_entered)
		&"login": Net.log_in(id, pw, _on_entered)
		&"recover": Net.recover(id, _fields[&"code"].words(), pw, _on_entered)
		&"name": Net.rename(_fields[&"nick"].words(), _on_named, _of14)


## In, or a new ID. A recovery code comes first, whatever else has to be said: the old one is worth nothing any more.
func _on_entered(res: Dictionary) -> void:
	var view := _view
	_waits = false
	_two = res.get("choose", {})
	_pick = &""
	_code = String(res.get("recovery", ""))
	if not res.ok and _code == "":
		_failed(res)
		return
	_said = "ID를 만들었습니다." if view == &"make" else "새 복구 코드를 받았습니다." if view == &"renew" else "비밀번호를 바꿨습니다." if view == &"repass" else "로그인했습니다."
	if not res.ok and view == &"repass":
		_said = "비밀번호를 바꾸지 못했습니다. 복구 코드만 새것으로 바뀌었습니다."
	elif not res.ok:
		_said = "비밀번호를 바꿨습니다. 새 비밀번호로 로그인해 주세요."
	_b[&"copy"].set_label("복사")
	Sfx.play(&"ui_flip", 0.6)
	var said := _said
	_go(&"code" if _code != "" else &"choose" if not _two.is_empty() else &"home")
	_said = said
	layout()


func _on_named(res: Dictionary) -> void:
	_waits = false
	if not res.ok:
		_failed(res)
		return
	_said = "닉네임을 정했습니다."
	_done_with_name()


func _on_done(res: Dictionary, said: String) -> void:
	_waits = false
	if not res.ok:
		_failed(res)
		return
	_two = {}
	_said = said
	_go(&"home")


func _on_synced(res: Dictionary) -> void:
	_waits = false
	if _said != "":
		pass                              # (the server has just said what became of the deleted account)
	elif not res.ok and res.error != "out" and res.error != "old":
		_failed(res)
		return
	else:
		_said = "저장했습니다." if res.ok else ""
	layout()
	touch_anim(0.1)


func _failed(res: Dictionary) -> void:
	var word := String(res.get("error", "server"))
	match word:
		"wrong":
			_fault = "ID나 복구 코드가 맞지 않습니다." if _view == &"recover" else "비밀번호가 맞지 않습니다." if _view in [&"renew", &"repass"] else "ID나 비밀번호가 맞지 않습니다."
		"slow_down":
			_fault = "너무 자주 시도했습니다. %s 뒤에 다시 해 주세요." % Cal.left_word(Acct._int(res.get("wait", 60))).trim_suffix(" 남음")
		"name_soon":
			_fault = "닉네임은 한 주에 한 번 바꿀 수 있습니다."
		"bad_field":
			_fault = FAULT["id_form"] if _view in [&"make", &"login", &"recover"] else FAULT["server"]
		"offline", "server" when Net.erasing:
			_fault = SAY[&"erasing"]
		"old" when _view == &"logout":
			_fault = ""                   # (the question itself says so from now on)
		_:
			_fault = FAULT.get(word, FAULT["server"])
	Sfx.play(&"ui_deny", 0.6)
	layout()
	touch_anim(0.1)


# --- drawing ----------------------------------------------------------------------------------------------------

func _draw() -> void:
	wash()
	UiKit.sign(self, _col.x, ui.my + 18.0 - _up, TITLE[_view], UiKit.T_TITLE, UiKit.INK)
	if _box.size.x > 0.0:
		UiKit.panel(self, _box, UiKit.SOFT)
	var on := _writing()
	for id: StringName in _fields:
		var f: Field = _fields[id]
		if f.shown:
			UiKit.panel(self, f.rect, UiKit.PAPER if f.edit.editable else UiKit.SOFT, UiKit.INK, UiKit.LINE_BOLD if f == on else UiKit.LINE)
	draw_buttons()
	if _view == &"choose":
		for i in 2:
			if _pick == (&"phone" if i == 0 else &"account"):
				UiKit.panel(self, _cards[i], Color(0, 0, 0, 0), UiKit.INK, UiKit.LINE_BOLD)
				UiKit.check(self, Vector2(_cards[i].end.x - 38.0, _cards[i].position.y + 44.0), 18.0, UiKit.INK)
	for y in _rules:
		UiKit.rule(self, _col.x, _col.x + _col.y, y, UiKit.FAINT)
	for l: Dictionary in _lines:
		UiKit.text(self, l.x, l.y, l.s, l.fs, l.col, l.heavy, l.align)
