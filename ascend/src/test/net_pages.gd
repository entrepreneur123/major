extends Node
## Dev tool: the pages 계정 and 랭킹, walked through with a finger and a keyboard against the stand-in for the server (net_fake.gd).
##   run.sh 200 --headless -- --nosave --fixed --tool=net_pages                       the checks
##   [RES=720x1600] run.sh 300 --gfx -- --nosave --fixed --tool=net_pages --np-dir=DIR [--np-only=home,rank] [--inset=60,40]     and a picture of every state
## Prints CHECK ok|FAIL <state> | <what> …   and at the end   CHECK_SUM net_pages ok=.. fail=..
## In every state: everything stands on the page, no word runs over its edge, no button lies on another or on words.
##   home     guest, without a connection, with an ID, logged out from elsewhere, a newer game's save, a build without a server
##   make     → too short, how old, taken, in; the recovery code, copied; "p" is a letter here and no pause
##   login    → wrong, right, the question which progress stays, thought better of, and answered
##   recover, renew, repass (wrong, right, broken off half way), name (from the ranking and back to it), logout, erase (asked twice)
##   rank     loading, a hundred and he himself beyond them, he among them, a few, nobody, offline and again, no nickname
##   leave    the page is gone before the answer comes

const Fake := preload("res://src/test/net_fake.gd")

var _ok := 0
var _fail := 0
var _fake := Fake.new()
var _dir := ""
var _shots := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main.call_deferred()


func _main() -> void:
	while G.dir == null or G.ui == null or G.ui.screen == null:
		await get_tree().process_frame
	_dir = String(G.args.get("np-dir", ""))
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
		RenderingServer.render_loop_enabled = false
	while JobDB.warm():
		pass
	Net.wire = _fake.serve
	_fake.frames = 3
	var only := String(G.args.get("np-only", "")).split(",", false)
	await _run("off", _off, only)
	Net.begin()
	Net.set_process(false)
	for r: Array in [["home", _home], ["make", _make], ["login", _login], ["rest", _rest], ["rank", _rank], ["leave", _gone]]:
		await _run(r[0], r[1], only)
	print("CHECK_SUM net_pages ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _run(name: String, what: Callable, only: PackedStringArray) -> void:
	if only.is_empty() or name in only:
		await what.call()


func _say(id: String, what: String, want: Variant, got: Variant) -> void:
	var good: bool = typeof(want) == typeof(got) and want == got
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("np-all"):
		print("CHECK %s %s | %s expected=%s got=%s" % ["ok" if good else "FAIL", id, what, str(want).left(300), str(got).left(300)])


# --- a finger, a keyboard, an eye ----------------------------------------------------------------------------------------

func _page() -> UiScreen:
	return G.ui.screen


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _open(name: StringName, args: Dictionary = {}) -> void:
	G.ui.open_page(name, args)
	await _frames(26)


func _button(id: StringName) -> UiKit.Btn:
	var face := _page()
	while face.over != null:                 # (a question lies over it)
		face = face.over
	for b in face.buttons:
		if b.id == id and b.shown:
			return b
	return null


func _tap(id: StringName, wait: int = 30) -> void:
	var b := _button(id)
	if b == null:
		_say("tap", "there is a button %s" % id, true, false)
		return
	await _touch(b.rect.get_center(), wait)


## (Through the engine, as a finger comes.)
func _touch(at: Vector2, wait: int = 30) -> void:
	await _frames(24)                        # (never the second tap of a double one)
	for down: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = get_tree().root.get_final_transform() * at
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)
	await _frames(wait)


func _type(s: String) -> void:
	for ch in s:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.unicode = ch.unicode_at(0) if down else 0
			e.keycode = OS.find_keycode_from_string(ch.to_upper()) if ch.unicode_at(0) < 128 else KEY_NONE
			e.physical_keycode = e.keycode
			e.pressed = down
			Input.parse_input_event(e)
			await _frames(1)


func _key(code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)
	await _frames(24)


func _text(id: StringName) -> String:
	return _page().get("_fields")[id].edit.text


func _view() -> StringName:
	return _page().get("_view") if _page() != null and "_view" in _page() else &""


## Does the page hold together? And a picture of it.
func _look(state: String) -> void:
	await _frames(26)
	var page := _page()
	var all := Rect2(Vector2.ZERO, G.ui.size)
	all.position.y = G.ui.inset_top
	all.size.y -= G.ui.inset_top + G.ui.inset_bottom
	var things: Array[Array] = []            # [Rect2, what]
	for b in page.buttons:
		if b.shown:
			things.append([b.rect, "button " + b.id])
	var words: Array[Array] = []
	if "_lines" in page:
		for l: Dictionary in page.get("_lines"):
			var w := UiKit.tw(l.s, l.fs, l.heavy)
			words.append([Rect2(l.x - (w * 0.5 if l.align == UiKit.C else w if l.align == UiKit.R else 0.0), l.y, w, l.fs), "\"%s\"" % l.s])
	var bad := PackedStringArray()
	var kb := G.args.has("keyboard")         # (the title may go for it)
	for row: Array in things + words:
		if not all.grow(1.0).encloses(row[0]) and not kb:
			bad.append("%s stands over the edge: %s" % [row[1], row[0]])
	for i in things.size():
		for j in range(i + 1, things.size()):
			if (things[i][0] as Rect2).grow(-2.0).intersects(things[j][0]):
				bad.append("%s lies on %s" % [things[i][1], things[j][1]])
	for i in words.size():
		for j in range(i + 1, words.size()):
			if (words[i][0] as Rect2).intersects(words[j][0]):
				bad.append("%s runs into %s" % [words[i][1], words[j][1]])
		for row: Array in things:
			if (words[i][0] as Rect2).intersects(row[0]) and not String(row[1]) in ["button phone", "button account"]:          # (the two cards are written on)
				bad.append("%s runs into %s" % [words[i][1], row[1]])
	_say(state, "the page holds together", "", "\n   ".join(bad))
	if _dir == "":
		return
	_shots += 1
	RenderingServer.render_loop_enabled = true          # (drawn are only the frames that are kept: shots.gd, LEAD)
	for i in 5:
		page.queue_redraw()                  # (a page that stands still is not drawn)
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_dir, _shots, state])


## A phone somebody has played on.
func _played(coins: int, stage: int, jobs: int = 3) -> void:
	Net._forget()
	Cloud._packed = {}
	Net._calm = 0.0
	Net.online = true
	Acct.dev = Acct.new_id().left(8)
	Acct.give(Acct.COIN, coins)
	Acct.give(Acct.GEM, coins / 10)
	Save.lands[0].jobs["knight"] = stage
	for id in JobDB.playable().slice(0, jobs):
		Acct.d.chars[String(id)] = 1
	Skins.take(&"face_heart")


func _go(pull: bool = true) -> void:
	await Net._go(pull)


# --- 계정 -----------------------------------------------------------------------------------------------------------------

func _off() -> void:
	await _open(&"account")
	_say("off", "a build without a server says so, and asks for nothing", [1, 0], [_page().buttons.filter(func(b: UiKit.Btn) -> bool: return b.shown).size(), _fake.log.size()])
	await _look("account_off")
	await _open(&"rank")
	_say("off", "... the ranking too", &"off", _page().get("_state"))
	await _look("rank_off")


func _home() -> void:
	G.ui.open_title()
	_played(12840, 23)
	await _open(&"account")
	_say("home", "never synced", "아직 안 함 ›", _button(&"sync").value)
	await _look("home_guest_new")
	await _tap(&"sync")
	_say("home", "synced", ["방금 ›", "저장했습니다."], [_button(&"sync").value, _page().get("_said")])
	Net.synced_at -= 200
	await _look("home_guest")
	_fake.faults.assign([&"down"])
	await _tap(&"sync")
	_say("home", "no connection", true, String(_page().get("_fault")).begins_with("서버에 연결하지 못했습니다"))
	await _look("home_offline_tried")
	_page().set("_fault", "")
	_page().layout()
	await _look("home_offline")
	Net._calm = 0.0
	await _go()
	# what must not fit too tightly: the longest ID and nickname
	Net.login = "WWWWWWWWWWWWWWWW"
	Net.nick = "가나다라마바사아자차"
	Net.synced_at = Cal.now() - 86400 * 123
	Net.changed.emit()
	await _look("home_longest")
	Net.old = true
	Net.changed.emit()
	await _look("home_old")
	await _tap(&"logout")
	_say("home", "logging out says what is lost", "그래도 로그아웃", _button(&"yes").label)
	await _look("logout_old")
	await _tap(&"back")
	Net.old = false
	Net.erasing = true
	Net.changed.emit()
	await _look("home_erasing")
	Net.erasing = false
	Net.out = true
	Net.changed.emit()
	await _look("home_out")
	await _tap(&"alone")
	_say("home", "ID 없이 계속하기", ["", false], [Net.login, Net.out])
	await _key(KEY_ESCAPE)
	_say("home", "Esc closes the page", true, _page() != null and _page().get("_mode") == &"home")


func _make() -> void:
	_played(500, 9)
	await _go()
	await _open(&"account")
	await _tap(&"make")
	_say("make", "the first field is written in", true, _page().get("_fields")[&"id"].edit.is_editing())
	await _look("make_empty")
	await _type("pip")
	_say("make", "p is a letter", [&"make", "pip"], [_view(), _text(&"id")])
	await _tap(&"do")
	_say("make", "three letters are too few", true, String(_page().get("_fault")).begins_with("ID는"))
	await _look("make_short")
	var f: Object = _page().get("_fields")[&"id"]
	await _touch(f.rect.position + Vector2(300.0, 40.0))
	await _type("po")
	await _key(KEY_ENTER)
	_say("make", "Enter goes on to the password", true, _page().get("_fields")[&"pw"].edit.is_editing())
	await _type("pass")
	await _key(KEY_ENTER)
	_say("make", "a short password", true, String(_page().get("_fault")).begins_with("비밀번호는 8자"))
	await _touch(_page().get("_fields")[&"pw"].rect.position + Vector2(300.0, 40.0))
	await _type("word1")
	await _tap(&"see")
	await _look("make_seen")
	await _tap(&"see")
	await _tap(&"do")
	_say("make", "he has to say how old he is", [&"make", "만 14세 이상인지 표시해 주세요."], [_view(), _page().get("_fault")])
	await _look("make_age")
	await _tap(&"of14")
	_say("make", "... he does", [true, "", 1.0], [_page().get("_of14"), _page().get("_fault"), _button(&"of14").toggle])
	_fake.accts["other"] = {"id": "other", "tokens": [], "login": "PIPPO", "pw": "x", "code": "", "name": "", "rev": 0, "doc": {}, "runs": {}, "scores": {}}
	await _tap(&"do")
	_say("make", "somebody has that ID", "이미 누가 쓰고 있는 ID입니다.", _page().get("_fault"))
	await _look("make_taken")
	_fake.accts.erase("other")
	_fake.frames = 40
	await _tap(&"do", 2)
	_say("make", "it says that it is waiting", ["잠시만요", false], [_button(&"do").label, _button(&"do").enabled])
	await _look("make_waiting")
	await _frames(30)
	_fake.frames = 3
	_say("make", "the code", [&"code", "pippo", 24], [_view(), Net.login, String(_page().get("_code")).length()])
	await _look("code")
	var code := String(_page().get("_code"))
	await _tap(&"copy")
	await _look("code_copied")
	await _key(KEY_ESCAPE)
	_say("make", "Esc does not take the code away", &"code", _view())
	await _tap(&"back")
	_say("make", "home, and the code is nowhere any more", [&"home", ""], [_view(), _page().get("_code")])
	_say("make", "... nor the password", "", _text(&"pw"))
	await _look("home_id")
	_fake.set_meta(&"code", code)


func _login() -> void:
	if Net.login == "":
		return
	await _go()
	# another phone, somebody has played on it
	_played(120, 4, 1)
	Acct.d.orders["paid_1"] = "gem_80"
	await _go()
	await _open(&"account")
	await _tap(&"login")
	await _look("login_empty")
	await _type("pippo")
	await _key(KEY_ENTER)
	await _type("wrong one")
	await _key(KEY_ENTER)
	await _frames(20)
	_say("login", "wrong", "ID나 비밀번호가 맞지 않습니다.", _page().get("_fault"))
	await _look("login_wrong")
	_page().get("_fields")[&"pw"].edit.text = ""
	await _touch(_page().get("_fields")[&"pw"].rect.get_center())
	await _type("password1")
	await _tap(&"do")
	await _frames(20)
	_say("login", "the question", [&"choose", false, true], [_view(), _button(&"do").enabled, Net.asking])
	await _look("choose")
	await _tap(&"account")
	await _look("choose_picked")
	await _tap(&"do")
	_say("login", "said once more", &"sure", _view())
	await _look("sure_account")
	await _tap(&"back")
	await _tap(&"back")
	await _frames(20)
	_say("login", "thought better of", [&"home", "", 120, false], [_view(), Net.login, Acct.coins(), Net.asking])
	await _tap(&"login")
	await _type("pippo")
	await _key(KEY_ENTER)
	await _type("password1")
	await _key(KEY_ENTER)
	await _frames(20)
	await _tap(&"phone")
	await _tap(&"do")
	await _look("sure_phone")
	await _tap(&"back")
	await _tap(&"account")
	await _tap(&"do")
	await _tap(&"yes")
	await _frames(20)
	_say("login", "the account's stays", [&"home", "pippo", 500], [_view(), Net.login, Acct.coins()])
	await _look("home_logged_in")
	# a page that closes on the question answers it: he is who he was
	_played(77, 3)
	await _go()
	await _open(&"account", {"view": &"login"})
	await _type("pippo")
	await _key(KEY_ENTER)
	await _type("password1")
	await _key(KEY_ENTER)
	await _frames(20)
	_say("login", "the question again", &"choose", _view())
	G.ui.open_title()
	await _frames(20)
	_say("login", "... and the page is gone: nothing has changed", [false, 77, ""], [Net.asking, Acct.coins(), Net.login])


func _rest() -> void:
	_played(1234567, 47, 14)
	Acct.d.orders["paid_1"] = "gem_80"
	await _go()
	await _open(&"account")
	await _tap(&"erase")
	await _look("erase_guest")
	await _tap(&"back")
	var id := "test" + Acct.new_id().left(6)
	var got: Array = []
	Net.make_id(id, "password1", func(r: Dictionary) -> void: got.append(r), true)
	await _frames(30)
	var code := String(got[0].recovery)
	# a new recovery code
	await _tap(&"renew")
	await _look("renew")
	await _type("password1")
	await _key(KEY_ENTER)
	await _frames(20)
	_say("rest", "a new code, not the old one", [&"code", true], [_view(), String(_page().get("_code")) != code and String(_page().get("_code")).length() == 24])
	code = String(_page().get("_code"))
	await _tap(&"back")
	# another password: with the one he has, and he is given the new code with it
	await _tap(&"repass")
	await _look("repass")
	await _type("password0")
	await _key(KEY_ENTER)
	await _type("password3")
	await _tap(&"do")
	await _frames(20)
	_say("rest", "the wrong password changes nothing", [&"repass", id], [_view(), Net.login])
	_say("rest", "... and he is told", true, _page().get("_fault") != "")
	await _look("repass_wrong")
	_page().get("_fields")[&"pw"].edit.text = "password1"
	await _tap(&"do")
	await _frames(30)
	_say("rest", "another password: the new code first", [&"code", id, true], [_view(), Net.login, String(_page().get("_code")) != code])
	code = String(_page().get("_code"))
	await _tap(&"back")
	got.clear()
	Net.make_id(id, "password1", func(r: Dictionary) -> void: got.append(r))
	await _frames(20)
	_say("rest", "the old password is none any more", false, got[0].ok)
	_fake.faults.assign([&"", &"down"])
	got.clear()
	Net.new_password("password3", "password1", func(r: Dictionary) -> void: got.append(r))
	await _frames(30)
	_say("rest", "broken off half way: he still gets the code that is good now", [false, 24], [got[0].ok, String(got[0].get("recovery", "")).length()])
	_fake.faults.clear()
	got.clear()
	Net.new_password("password3", "password1", func(r: Dictionary) -> void: got.append(r))
	await _frames(30)
	_say("rest", "... and the next time it goes through", true, got[0].ok)
	code = String(got[0].recovery)
	# the nickname, in Korean
	await _tap(&"name")
	await _type("가나다")
	_say("rest", "Korean", "가나다", _text(&"nick"))
	await _look("name")
	await _key(KEY_ENTER)
	await _frames(20)
	_say("rest", "the nickname", [&"home", "가나다"], [_view(), Net.nick])
	await _tap(&"name")
	_say("rest", "not again this week", [false, false], [_button(&"do").enabled, _page().get("_fields")[&"nick"].edit.editable])
	_say("rest", "... and when he can", "7일 뒤에 바꿀 수 있습니다.", _page().get("_lines").filter(func(l: Dictionary) -> bool: return "뒤에" in l.s)[0].s)
	await _look("name_soon")
	await _tap(&"back")
	# logged out
	await _tap(&"logout")
	await _look("logout")
	await _tap(&"yes")
	await _frames(20)
	_say("rest", "logged out", [&"home", "", 0], [_view(), Net.login, Acct.coins()])
	# the password is lost
	await _tap(&"login")
	await _type(id)
	await _tap(&"lost")
	_say("rest", "the ID comes along", [&"recover", id], [_view(), _text(&"id")])
	await _type("abc")
	await _key(KEY_ENTER)
	await _type("password2")
	await _look("recover")
	await _tap(&"do")
	_say("rest", "no code at all", FAULT_CODE, _page().get("_fault"))
	# a tall keyboard: whichever field he writes in, it stands over it, and so does the button if there is room for both
	G.args["keyboard"] = "760"
	await _frames(4)
	for field: StringName in [&"id", &"code", &"pw"]:
		var box: Object = _page().get("_fields")[field]
		await _touch(Vector2(box.rect.position.x + 200.0, box.rect.get_center().y))
		var over: float = G.ui.size.y - 760.0
		_say("rest", "over the keyboard: %s" % field, [true, true, true], [box.edit.is_editing(), box.rect.position.y >= G.ui.my, box.rect.end.y <= over])
	_say("rest", "... with the last one the button too", true, _button(&"do").rect.end.y <= G.ui.size.y - 760.0)
	await _look("recover_keyboard")
	G.args.erase("keyboard")
	await _frames(4)
	_say("rest", "the keyboard is gone: everything is back in its place", 0.0, _page().get("_up"))
	_page().get("_fields")[&"code"].edit.text = code
	await _tap(&"do")
	await _frames(20)
	_say("rest", "in, with a new code first", [&"code", id, 1234567], [_view(), Net.login, Acct.coins()])
	await _tap(&"back")
	# deleted: asked twice, and a double tap on the first answer does not give the second
	await _tap(&"erase")
	await _look("erase_id")
	var at := _button(&"yes").rect.get_center()
	await _tap(&"yes", 2)
	_say("rest", "asked again", &"erase2", _view())
	_say("rest", "where the first answer was, there is the way back now", &"back", _page().buttons.filter(func(b: UiKit.Btn) -> bool: return b.shown and b.hit(at))[0].id)
	await _look("erase_again")
	await _tap(&"back")
	_say("rest", "no", [&"home", 1234567], [_view(), Acct.coins()])
	await _tap(&"erase")
	await _tap(&"yes")
	_fake.faults.assign([&"down"])
	await _tap(&"yes")
	_say("rest", "without a connection nothing is deleted", [&"erase2", 1234567, id], [_view(), Acct.coins(), Net.login])
	await _look("erase_offline")
	await _tap(&"back")
	Net._calm = 0.0
	await _go()
	await _frames(2)
	_say("rest", "... and he is told so when it is clear", [&"home", true], [_view(), String(_page().get("_said")).begins_with("계정은 지워지지 않고")])
	await _look("home_not_erased")
	await _tap(&"erase")
	await _tap(&"yes")
	await _tap(&"yes")
	await _frames(20)
	_say("rest", "deleted", [&"home", "", 0, false], [_view(), Net.login, Acct.coins(), _fake.accts.values().any(func(a: Dictionary) -> bool: return a.login == id)])
	await _look("home_deleted")
	# a guest's first nickname, and an answer to a deletion that is lost
	_played(300, 5)
	await _go()
	await _open(&"account")
	await _tap(&"name")
	await _type("새사람")
	await _key(KEY_ENTER)
	_say("rest", "a nickname without an ID: how old is he?", [&"name", "만 14세 이상인지 표시해 주세요."], [_view(), _page().get("_fault")])
	await _look("name_age")
	await _tap(&"of14")
	await _tap(&"do")
	await _frames(20)
	_say("rest", "... old enough", [&"home", "새사람"], [_view(), Net.nick])
	await _tap(&"erase")
	await _tap(&"yes")
	_fake.faults.assign([&"lost"])
	await _tap(&"yes")
	await _tap(&"back")
	Net._calm = 0.0
	await _tap(&"sync")
	_say("rest", "deleted, and the answer was lost: the next sync says so", [&"home", "계정을 지웠습니다.", 0, ""], [_view(), _page().get("_said"), Acct.coins(), Net.nick])


const FAULT_CODE := "복구 코드는 글자와 숫자 20개입니다."


# --- 랭킹 -----------------------------------------------------------------------------------------------------------------

func _row(place: int, more: Dictionary = {}) -> Dictionary:
	var jobs := JobDB.playable()
	const NAMES := ["바람개비", "Kim77", "별", "가나다라마바사아자차", "WWWWWWWWWW", "두부", "밤산책", "구름", "번개맨", "ascendo"]
	return {"place": place, "name": String(NAMES[place % 10]).left(10), "job": String(jobs[place * 7 % jobs.size()]), "from": 13 if place % 5 == 2 else 1, "stage": maxi(2, 51 - (place + 1) / 2), "secs": 1100 + (place * 377) % 3900, "won": place < 4,
		"revived": place % 9 == 4, "timed": place % 7 != 3, "me": false, "far": false, "listed": true}.merged(more, true)


## (Who has no nickname is in no list: the server sends only his own row.)
func _fill(n: int, me: int, nick: String = "나나나", far: bool = false) -> void:
	Net._ranks.clear()
	_fake.board = []
	_fake.around = []
	if nick == "":
		for i in n:
			_fake.board.append(_row(i + 1))
		_fake.own = _row(me, {"me": true, "name": "", "listed": false})
		return
	for i in n:
		_fake.board.append(_row(i + 1, {"me": i + 1 == me, "name": nick} if i + 1 == me else {}))
	_fake.own = {}
	if me > 0:
		_fake.own = _row(me, {"me": true, "stage": 14, "won": false, "far": far, "name": nick}) if me > n else _fake.board[me - 1]
	if me > n and not far:
		for p in range(me - 3, me + 4):
			_fake.around.append(_row(p, {"stage": 14, "won": false, "name": ["밤산책", "두부", "바람개비"][p % 3]}) if p != me else _fake.own)


func _rank() -> void:
	_played(500, 14)
	await _go()
	Net.nick = "나나나"
	_fill(100, 214)
	_fake.frames = 60
	G.ui.open_page(&"rank")
	await _frames(40)
	_say("rank", "loading", &"load", _page().get("_state"))
	await _look("rank_loading")
	await _frames(30)
	_fake.frames = 3
	_say("rank", "a hundred, dots, and his neighbourhood", [&"rows", 108], [_page().get("_state"), _page().get("_rows").size()])
	_say("rank", "what the marks in the rows mean is said", true, " ".join(_page().get("_marks")).contains("부활:") and " ".join(_page().get("_marks")).contains("오프라인:")
		and " ".join(_page().get("_marks")).contains("13부터:"))
	await _look("rank_top")
	var sheet: DragSheet = _page().get("_sheet")
	# dragged with a finger
	var at: Vector2 = _page().get("_list").get_center()
	for step in 9:
		_page().touch(0, at, true) if step == 0 else _page().drag(0, at - Vector2(0.0, 40.0 * step))
		await _frames(1)
	await _frames(8)
	_page().touch(0, at - Vector2(0.0, 320.0), false)
	_say("rank", "the finger drags the list", 320, roundi(sheet.x))
	await _look("rank_dragged")
	await _tap(&"own")
	_say("rank", "a tap on his own row goes to it", true, sheet.x > 8000.0)
	await _look("rank_own")
	await _tap(&"week")
	_say("rank", "this week", true, _page().get("_week"))
	await _look("rank_week")
	_fill(100, 5)
	await _tap(&"all")
	_say("rank", "he is among them", [&"rows", 100], [_page().get("_state"), _page().get("_rows").size()])
	await _look("rank_among")
	_fill(100, 1001, "나나나", true)
	Net._ranks.clear()
	await _tap(&"land1")
	await _open(&"rank")
	_say("rank", "beyond a thousand", ["1,000+", 100], [_page().call("_place", _page().get("_own")), _page().get("_rows").size()])
	await _look("rank_far")
	_fill(4, 0)
	await _tap(&"week")
	await _look("rank_few")
	_fake.board = [_row(1, {"from": 1}), _row(2, {"from": 1})]
	Net._ranks.clear()
	await _tap(&"all")
	_say("rank", "... and nothing where there are none, but how a nickname is reported", ["닉네임을 누르면 신고할 수 있습니다."], Array(_page().get("_marks")))
	await _tap(&"week")
	_fill(0, 0)
	await _tap(&"all")
	_say("rank", "nobody", &"empty", _page().get("_state"))
	await _look("rank_empty")
	Net._ranks.clear()
	await _tap(&"week")
	_say("rank", "nobody this week", &"empty_week", _page().get("_state"))
	await _look("rank_empty_week")
	_fill(100, 3, "")
	Net.nick = ""
	_fake.faults.assign([&"down"])
	await _tap(&"all")
	_say("rank", "offline", &"offline", _page().get("_state"))
	await _look("rank_offline")
	await _tap(&"again")
	_say("rank", "again, and it is there", [&"rows", "–"], [_page().get("_state"), _page().call("_place", _page().get("_own"))])
	await _look("rank_nameless")
	_fill(0, 1, "")
	await _tap(&"week")
	_say("rank", "nobody but he, who has no nickname", [&"nameless", "닉네임 정하기"], [_page().get("_state"), _button(&"again").label])
	await _look("rank_nameless_alone")
	_fill(100, 3, "")
	Net.unshown = true
	await _tap(&"all")
	_say("rank", "a run that is not shown: he is told", [false, false], [String(_page().get("_note")) == "", Net.unshown])
	await _look("rank_unshown")
	# an answer that comes for a list he no longer looks at
	Net._ranks.clear()
	_fake.frames = 20
	await _tap(&"week", 1)
	_fill(2, 0)
	await _tap(&"all", 40)
	_say("rank", "a late answer is for its own list", [false, &"rows"], [_page().get("_week"), _page().get("_state")])
	_fake.frames = 3
	# to the nickname and back
	Net._ranks.clear()
	_fill(100, 3, "")
	await _open(&"rank", {"land": 1, "week": true})
	await _tap(&"own")
	_say("rank", "no nickname: there he chooses one", &"name", _view())
	await _type("새이름")
	await _tap(&"of14")
	await _key(KEY_ENTER)
	await _frames(30)
	_say("rank", "... and is back in the ranking, on the list he came from", [true, true, "새이름"], [_page().get("_state") != null, _page().get("_week"), Net.nick])
	await _report()


## Somebody else's nickname is reported and hidden, seen again, reported without a connection; and his own is the one that was.
func _report() -> void:
	_fill(6, 3, "새이름")
	await _open(&"rank", {"land": 1})
	var page := _page()
	var list: Rect2 = page.get("_list")
	var row := func(i: int) -> Vector2: return list.position + Vector2(200.0, 88.0 * (float(i) + 0.5))
	var who := func(i: int) -> String: return page.get("_rows")[i].who
	var name: String = who.call(1)
	await _touch(row.call(2))
	_say("report", "a tap on his own row asks nothing", null, page.over)
	await _touch(row.call(1))
	_say("report", "somebody else's", ["신고하고 가리기", "닫기"], [_button(&"yes").label, _button(&"no").label])
	await _look("rank_report")
	await _tap(&"no")
	_say("report", "thought better of", [name, 0, 0], [who.call(1), Net.hidden.size(), _fake.reported.size()])
	await _touch(row.call(1))
	await _tap(&"yes")
	_say("report", "hidden here, and the server knows", ["가린 닉네임", [name], [name], "신고했습니다."], [who.call(1), Net.hidden, _fake.reported, page.get("_note")])
	await _look("rank_reported")
	list = page.get("_list")                 # (the note has moved it)
	await _touch(row.call(1))
	_say("report", "it can be seen again", "다시 보기", _button(&"yes").label)
	await _tap(&"yes")
	_say("report", "... it is", [name, 0], [who.call(1), Net.hidden.size()])
	_fake.faults.assign([&"down"])
	await _touch(row.call(1))
	await _tap(&"yes")
	_say("report", "without a connection it is hidden here, and he is told", ["가린 닉네임", true, 1], [who.call(1), String(page.get("_note")).begins_with("연결이 안 되어"), _fake.reported.size()])
	Net.hide(name, false)
	# others have reported his
	_fill(6, 3, "새이름")
	_fake.board[2].name = ""
	Net.nick_next = int(Cal.now()) + 86400 * 5
	await _open(&"rank", {"land": 1})
	_say("report", "his own is hidden: he is told, and may take another now", [true, 0, "가려짐, 새로 정하기 ›"], [Net.nick_hid, Net.nick_next, _page().get("_own").who])
	await _look("rank_hidden")
	await _tap(&"own")
	_say("report", "... there", [&"name", "", true], [_view(), _text(&"nick"), _button(&"do").enabled])
	await _look("account_name_hidden")
	await _type("고운이름")
	_fill(6, 3, "고운이름")                 # (what the server says from then on)
	await _key(KEY_ENTER)
	await _frames(30)
	_say("report", "... and it is over", [false, "고운이름"], [Net.nick_hid, Net.nick])


func _gone() -> void:
	_played(500, 14)
	await _go()
	_fake.frames = 20
	Net._ranks.clear()
	G.ui.open_page(&"rank")
	await _frames(3)
	G.ui.open_title()
	await _frames(40)
	_say("leave", "the ranking was left before it came", true, _page().get("_mode") == &"home")
	await _open(&"account")
	Net._calm = 0.0
	Acct.give(Acct.COIN, 1)
	await _tap(&"sync", 1)
	await _key(KEY_ESCAPE)
	_say("leave", "while the server is asked the page stays", true, _view() == &"home")
	await _frames(60)
	_say("leave", "... and answers again afterwards", false, _page().get("_waits"))
	_fake.frames = 3
	G.ui.open_title()
	_say("leave", "the game's keys are on again", true, Pad.keyboard_enabled)
