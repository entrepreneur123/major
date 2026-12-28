extends Node
## Autoload "Net": the game's server (server/README.md). Everything here may fail and nothing in the game waits for it: without a
## connection the game is whole, only the ranking is empty and the account stays on this phone.
##
## WHO TALKS TO IT. Only a build that was given to players: with any test argument, from the editor, without a screen, `on` is false and
## not one request is made, unless --server=URL names the server.
##
## THE ACCOUNT. The first time there is a connection the server is asked for an account without a name (a guest): an id nobody sees and a
## TOKEN, kept in user://net.cfg and never in the account's document or in a log. (Android's own backup of the phone takes that file along,
## as it takes the save: a guest finds his account again on a new phone. store/privacy_ko.md says so.) With an ID and a password
## (make_id) the same account can be reached from another phone (log_in). A phone that has a progress of its own is asked which of the two
## is to be kept (choose): two accounts are never mixed.
##
## DELETED IS DELETED (erase). The answer to a deletion may be lost on its way: then the account is gone and the phone does not know it,
## and what it still has must not make a new account of the old one. So `erasing` is written down before it is asked, and the next sync
## says how it is: the server knows nobody by that token any more (the phone forgets everything, too), or it does (nothing was deleted).
##
## THE CLOUD SAVE (Cloud says what is in it). `_base` is the document as the server had it last, `_rev` its number. A sync puts this
## phone's state and that one together and sends it when that says anything new; has another phone written meanwhile (409), its document
## comes back, is put together too, and it is tried again. Then the result is taken over here. When: at the start, after a run, after
## something was bought, when the app comes back after a while and when it goes to the back (then only the one request that sends:
## the system may stop the app right after). Never in a fight: it costs a few milliseconds. One that is under way when a run begins
## goes on at the next page that lies over the fight (_lull).
##
## THE RANKING. A run asks for its ticket when it starts: the server notes the time (a ticket that comes late is worth less than none,
## so after TICKET seconds it is given up). Its result waits in `queue`, which lies on the disk, until it is delivered.
##
## NICKNAMES are the one thing players see of each other. A nickname can be reported (report): this phone shows it no more at once (`hidden`,
## on this phone only), and when enough others have done so the server shows it to nobody (server: src/report.ts; `nick_hid`: it is his own).
##
## What a page calls ends with done.call({"ok": bool, "error": a word, …}); it is not called when the page is gone by then.
##
## Dev: --server=http://127.0.0.1:8787 (server/README.md: npm run dev). `wire` takes the place of the network in tests.

signal changed                              # logged in or out, synced, or the server came or went
signal came                                 # the cloud has brought runs or records this phone did not have

const BASE := "https://ascend-api.gridclash.workers.dev"
const FILE := "user://net.cfg"
const TIMEOUT := 8.0
const TICKET := 10.0                        # s a run's ticket is worth asking for
const WAIT := 5.0                           # s after a sync that failed until the next; doubled each time ...
const WAIT_MOST := 600.0                    # ... up to this
const QUEUE := 30                           # results that wait at most (the oldest goes)
const STALE := 300.0                        # s: a phone that comes back after so long asks what is new
const FRESH := 30.0                         # s a ranking is shown again without being asked for
const ANSWER_MOST := 1024 * 1024            # bytes
const HIDDEN := 200                         # nicknames this phone keeps hidden at most (the oldest comes back)

var on: bool = false
var id: String = ""                         # the account's ("" = none yet)
var login: String = ""                      # its ID as he typed it ("" = a guest)
var nick: String = ""                       # the name in the ranking ("" = none chosen)
var nick_next: int = 0                      # when it may be changed again (server time)
var nick_hid: bool = false                  # others have reported it: the ranking shows none until he takes another
var hidden: Array[String] = []              # nicknames he does not want to see
var out: bool = false                       # it has an ID, but its token no longer counts: he has to log in again
var old: bool = false                       # the document in the cloud is a newer game's: this one leaves it alone
var synced_at: int = 0
var online: bool = true                     # the last request came through
var busy: bool = false                      # the account is being talked about: one thing at a time
var asking: bool = false                    # he has logged in and is asked which progress he keeps (choose)
var erasing: bool = false                   # he has deleted the account, and the server has not said yet whether it is gone
var unshown: bool = false                   # the server kept a run of his out of the ranking (rank_page says it, once)
var queue: Array[Dictionary] = []

var wire := Callable()                      # tests: wire.call(method, path, body, token) -> [status (0 = no connection), text], may be awaited

var _token: String = ""
var _base_url: String = BASE
var _line: String = ""                      # Cloud: "line"
var _known: bool = false                    # `_base` is what the server has (as far as this phone knows)
var _base: Dictionary = {}
var _words: String = ""                     # ... as text
var _rev: int = 0
var _sync_at: float = INF
var _pull: bool = false                     # the next sync asks first what is new
var _fails: int = 0
var _calm: float = 0.0                      # nothing is sent on its own before that
var _left: float = -INF
var _over: String = ""                      # the run that has ended last
var _ticket: Dictionary = {}
var _next: Dictionary = {}                  # who has just logged in, until it is clear which progress is kept
var _left_over: Array[String] = []          # tokens of guests' accounts nobody can reach any more, until the server has deleted them
var _paid: int = 0
var _ranks: Dictionary = {}
var _idle: Array[HTTPRequest] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	on = G.args.has("server") or (G.args.is_empty() and DisplayServer.get_name() != "headless" and not OS.has_feature("editor"))
	_line = Acct.new_id()
	if not on:
		set_process(false)
		return
	_base_url = String(G.args.get("server", BASE)).trim_suffix("/")
	_read()
	begin()


## (Also for tests, that start it by hand.)
func begin() -> void:
	on = true
	set_process(true)
	_paid = _bought()
	if not Acct.changed.is_connected(_on_acct):
		Acct.changed.connect(_on_acct)
	_want(1.5, true)


static func _clock() -> float:
	return Time.get_ticks_msec() / 1000.0


# --- what the phone keeps -------------------------------------------------------------------------------------------

func _read() -> void:
	var cf := ConfigFile.new()
	if Save._no_io() or cf.load(FILE) != OK or String(cf.get_value("net", "base", "")) != _base_url:
		return                              # (another server's token is never sent to this one)
	var word := func(key: String) -> String:
		var v: Variant = cf.get_value("net", key, "")
		return v if v is String else ""
	_token = word.call("token")
	id = word.call("id")
	login = word.call("login")
	nick = word.call("nick")
	nick_next = Acct._int(cf.get_value("net", "nick_next", 0))
	nick_hid = Acct._flag(cf.get_value("net", "nick_hid", false))
	var unseen: Variant = cf.get_value("net", "hidden", [])
	for s: Variant in (unseen if unseen is Array else []):
		if s is String and s != "":
			hidden.append(s)
	out = Acct._flag(cf.get_value("net", "out", false))
	erasing = Acct._flag(cf.get_value("net", "erasing", false))
	synced_at = Acct._int(cf.get_value("net", "synced_at", 0))
	Cloud.worn = Acct._dict(cf.get_value("net", "worn", {}))
	Cloud.worn_at = Acct._int(cf.get_value("net", "worn_at", 0))
	if word.call("line") != "":
		_line = word.call("line")
	var waits: Variant = cf.get_value("net", "queue", [])
	for r: Variant in (waits if waits is Array else []):
		if r is Dictionary and r.get("rid") is String:
			queue.append(r)
	var gone: Variant = cf.get_value("net", "left_over", [])
	for t: Variant in (gone if gone is Array else []):
		if t is String and t != "":
			_left_over.append(t)


## False: it is not on the disk (no room left).
func _store() -> bool:
	if Save._no_io():
		return true
	var cf := ConfigFile.new()
	for row: Array in [["base", _base_url], ["token", _token], ["id", id], ["login", login], ["nick", nick], ["nick_next", nick_next], ["nick_hid", nick_hid], ["hidden", hidden], ["out", out],
			["synced_at", synced_at], ["line", _line], ["worn", Cloud.worn], ["worn_at", Cloud.worn_at], ["queue", queue], ["erasing", erasing],
			["left_over", _left_over]]:
		cf.set_value("net", row[0], row[1])
	return Save._save(cf, FILE)


# --- one request -----------------------------------------------------------------------------------------------------

## → {"code": the status (0 = no connection, or an answer that makes no sense), "d": the answer}. `calm`: what it brings is work, so it is
## not looked at in the middle of a fight.
func _ask(method: String, path: String, body: String, token: String, calm: bool = false) -> Dictionary:
	var got: Array = await wire.call(method, path, body, token) if wire.is_valid() else await _http(method, path, body, token)
	if calm:
		await _lull()
	var json := JSON.new()
	var r := {"code": 0, "d": {}}
	if int(got[0]) > 0 and json.parse(String(got[1])) == OK and json.data is Dictionary:
		var now: Variant = json.data.get("now")
		if now is float and now > 1.7e9 and now < 1e11:          # (every answer of ours says the time; a hotel's login page does not)
			r = {"code": int(got[0]), "d": json.data}
			Cal.heard(now)
	var was := online
	online = int(r.code) > 0 and int(r.code) < 500
	if online and not was:
		_calm = 0.0                         # (it is back: what waits need not wait any longer)
	if int(r.code) == 429:
		_calm = _clock() + clampf(float(Acct._int(r.d.get("wait", 60))), 1.0, WAIT_MOST)
	if online != was:
		changed.emit()
	return r


func _http(method: String, path: String, body: String, token: String) -> Array:
	var h: HTTPRequest = _idle.pop_back()
	if h == null:
		h = HTTPRequest.new()
		h.use_threads = OS.has_feature("threads") or not OS.has_feature("web")
		h.timeout = TIMEOUT
		h.max_redirects = 0                 # (the token goes to our server and nowhere else)
		h.body_size_limit = ANSWER_MOST
		h.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(h)
	var head := PackedStringArray(["Content-Type: application/json"])
	if token != "":
		head.append("Authorization: Bearer " + token)
	var how: int = {"GET": HTTPClient.METHOD_GET, "PUT": HTTPClient.METHOD_PUT, "DELETE": HTTPClient.METHOD_DELETE}.get(method, HTTPClient.METHOD_POST)
	var got: Array = [0, ""]
	if h.request(_base_url + path, head, how, body) == OK:
		var ans: Array = await h.request_completed
		if int(ans[0]) == HTTPRequest.RESULT_SUCCESS:
			got = [int(ans[1]), (ans[3] as PackedByteArray).get_string_from_utf8()]
	_idle.append(h)
	return got


## What a page gets to hear.
static func _told(r: Dictionary) -> Dictionary:
	var out_: Dictionary = r.d.duplicate()
	var code := int(r.code)
	out_["ok"] = code >= 200 and code < 300
	if code == 0:
		out_["error"] = "offline"
	elif code >= 500 or (not out_.ok and not out_.get("error") is String):
		out_["error"] = "server"
	return out_


static func _tell(done: Callable, res: Dictionary) -> void:
	if done.is_valid():
		done.call(res)


# --- when -------------------------------------------------------------------------------------------------------------

func _want(sec: float, pull: bool = false) -> void:
	_pull = _pull or pull
	_sync_at = minf(_sync_at, _clock() + sec)


## Is a run on (with its pauses and card pages, until its result is there)?
func playing() -> bool:
	return G.dir != null and G.dir.phase != Director.Phase.IDLE and G.dir.rid != _over


## Waits until no fight is seen: a page is up (his cards, the pause: also when the app is put away), or the run is over.
func _lull() -> void:
	while playing() and G.ui.playing():
		await get_tree().process_frame


func _process(_dt: float) -> void:
	var now := _clock()
	if not busy and not asking and now >= _sync_at and now >= _calm and not playing():
		_go(_pull)


## Everything that waits: the results, then the account.
func _go(pull: bool) -> bool:
	busy = true
	_sync_at = INF
	var ok := await _bury() and await _send_scores() and await _sync(pull)
	if ok:
		_pull = false
		_fails = 0
	elif not out and not old:
		_calm = maxf(_calm, _clock() + minf(WAIT * pow(2.0, mini(_fails, 10)), WAIT_MOST) * randf_range(0.8, 1.2))
		_fails += 1
		_want(_calm - _clock())
	busy = false
	changed.emit()
	return ok


## Something that was bought must not be on this phone alone for long.
func _on_acct() -> void:
	var n := _bought()
	if n != _paid:
		_paid = n
		_want(2.0)


static func _bought() -> int:
	var n: int = Acct.d.orders.size() + Acct.d.chars.size()
	for cur: String in Acct.d.w:
		for dev: String in Acct.d.w[cur]:
			n += int(Acct.d.w[cur][dev][1])
	return n


## The app goes to the back (Ui.on_focus_lost, after the run has been stored).
func leave() -> void:
	if not on or busy or asking or Ads.showing or _token == "" or not _known or _clock() < maxf(_left + 10.0, _calm):
		return
	if playing() and G.dir.phase == Director.Phase.DEAD:
		return                              # (he may still be stood up again: the run is over here, and not yet anywhere else)
	_left = _clock()
	_go(false)


func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN) and on and Cal.now() - synced_at > STALE:
		_want(1.0, true)


# --- the account's document ---------------------------------------------------------------------------------------------

## True: this phone and the server have the same.
func _sync(pull: bool) -> bool:
	if old or out or (_token == "" and not await _guest()):
		return false
	if pull or not _known or erasing:
		var r := await _ask("GET", "/v1/save" + ("?have=%d" % _rev if _known else ""), "", _token, true)
		if int(r.code) != 200:
			return _refused(r)
		if not Acct._flag(r.d.get("same")) and not _hear(r.d):
			return false
	for i in 6:
		await _lull()
		var doc := Cloud.merged(Cloud.build(_line), _base)
		doc.line = _line
		var words := Cloud.text(doc)
		if words == _words:
			_take_over()
			return true
		var r := await _ask("PUT", "/v1/save", '{"rev":%d,"doc":%s}' % [_rev, words], _token, true)
		if int(r.code) == 200:
			_base = doc
			_words = words
			_rev = Acct._int(r.d.get("rev"))
			_take_over()
			return true
		if int(r.code) != 409:
			return _refused(r)
		if not _hear(r.d):
			return false
	return false                            # (six times somebody was quicker: later)


## A document of the server's. Is it another progress than this phone's (he chose so on his other phone), it takes this one's place.
func _hear(d: Dictionary) -> bool:
	var rev := Acct._int(d.get("rev"))
	if not d.get("rev") is float or rev < 0 or (rev > 0 and not d.get("doc") is Dictionary):
		return false
	var doc := Cloud.clean(d.get("doc", {}))
	if int(doc.v) > Cloud.V:
		old = true
		return false
	_rev = rev
	_base = doc
	_words = Cloud.text(doc) if rev > 0 else ""
	_known = true
	if rev > 0 and doc.line != "" and doc.line != _line:
		if playing():
			_known = false                  # (not under a run that is on: asked for again when it is over)
			return false
		_line = doc.line
		Cloud.put(doc)
		_paid = _bought()
		came.emit()
	return true


func _take_over() -> void:
	var more := Cloud.take(_base, playing())
	_paid = _bought()
	synced_at = Cal.now()
	erasing = false                         # (the account is there: the deletion has not come through)
	_store()
	if more:
		came.emit()


## An answer that was no yes. False, for whoever returns it.
func _refused(r: Dictionary) -> bool:
	if int(r.code) == 401:
		_known = false
		if erasing:
			if not playing():               # (not under a run that is on: asked again when it is over)
				_forget()
			return false
		_token = ""
		if login == "":
			id = ""                         # (a guest's account is gone: the next one takes over what is on this phone)
		else:
			out = true
		_store()
	return false


## (Not when its token could not be kept: the next start would ask for another one, and so every one after it.)
func _guest() -> bool:
	if not _store():
		return false
	var r := await _ask("POST", "/v1/guest", "{}", "")
	if int(r.code) != 201 or not _is(r.d):
		return false
	_become(r.d)
	return true


## The guests' accounts nobody can reach any more go from the server. True: none is left.
func _bury() -> bool:
	while not _left_over.is_empty():
		var token := _left_over[0]
		var r := await _ask("DELETE", "/v1/account", "", token)
		if int(r.code) != 200 and int(r.code) != 401:
			return false
		_left_over.erase(token)
		_store()
	return true


static func _is(d: Dictionary) -> bool:
	return d.get("id") is String and d.get("token") is String and String(d.token) != ""


func _become(d: Dictionary) -> void:
	if String(d.id) != id:
		_known = false
		_rev = 0
		_base = {}
		_words = ""
	id = d.id
	_token = d.token
	out = false
	old = false
	erasing = false
	_named(d)
	_store()


func _named(d: Dictionary) -> void:
	if d.get("login") is String:
		login = d.login
	if d.get("name") is String:
		nick = d.name
		nick_next = Acct._int(d.get("name_next", 0))
		nick_hid = Acct._flag(d.get("name_hid"))


# --- what the page of the account does ----------------------------------------------------------------------------------------

## One thing at a time: wait until what is under way is through.
func _mine() -> void:
	while busy:
		await get_tree().process_frame
	busy = true


func _free_again() -> void:
	busy = false
	changed.emit()


func sync_now(done: Callable) -> void:
	await _mine()
	_tell(done, _why_not(await _go(true)))


## A sync that went well or did not, and the word for why.
func _why_not(ok: bool) -> Dictionary:
	return {"ok": ok, "error": "" if ok else "out" if out else "old" if old else "server" if online else "offline"}


## The account gets an ID and a password. → "recovery": the code, said this once and never again. (With the ID it has already and its
## password: a new code. Also what helps when the first answer was lost on its way.)
## `of14`: he has said that he is fourteen or older. Without that the server makes no new ID and takes no first nickname from a guest.
func make_id(name: String, password: String, done: Callable, of14: bool = false) -> void:
	await _mine()
	var r := {"code": 0, "d": {}}
	if _token != "" or await _guest():
		r = await _ask("POST", "/v1/link", JSON.stringify({"login": name, "password": password, "of14": of14}), _token)
		if int(r.code) == 200:
			_named(r.d)
			_store()
			_want(0.5)
		elif r.d.get("error") == "linked":
			var a := await _ask("GET", "/v1/account", "", _token)       # (it has one this phone has not heard of)
			if int(a.code) == 200:
				_named(a.d)
				_store()
		else:
			_refused(r)
	_free_again()
	_tell(done, _told(r))


## → "choose": {"phone": Cloud.summary, "account": …} when he has to say which progress he keeps: then choose() is what comes next.
func log_in(name: String, password: String, done: Callable) -> void:
	await _enter("/v1/login", {"login": name, "password": password}, done)


## The password is lost. → like log_in, and "recovery": the new code.
func recover(name: String, code: String, password: String, done: Callable) -> void:
	await _enter("/v1/recover", {"login": name, "code": code, "password": password}, done)


## Another password for the ID he is logged in with. The server changes one only against a recovery code, so a new code is fetched with the
## old password and used up at once. → like recover. Broken off in between: "recovery" is that code, and the old password still counts.
func new_password(was: String, password: String, done: Callable) -> void:
	var name := login
	await make_id(name, was, func(r: Dictionary) -> void:
		if not r.ok or not r.has("recovery"):
			_tell(done, r)
			return
		recover(name, r.recovery, password, func(res: Dictionary) -> void:
			_tell(done, res if res.has("recovery") else res.merged({"recovery": r.recovery}))))


func _enter(path: String, body: Dictionary, done: Callable) -> void:
	await _mine()
	var r := await _ask("POST", path, JSON.stringify(body), "")
	var res := _told(r)
	if res.ok and not _is(r.d):
		res = {"ok": false, "error": "server"}
	elif res.ok and r.d.id == id:
		_become(r.d)                        # (his own account again: what this phone did meanwhile is added)
		_want(0.0, true)
	elif res.ok:
		_next = r.d
		var s := await _ask("GET", "/v1/save", "", _next.token)
		var theirs := Cloud.clean(s.d.get("doc", {}))
		var mine := Cloud.build(_line)
		if int(s.code) != 200 or int(theirs.v) > Cloud.V:
			_drop_next()
			res = {"ok": false, "error": "old" if int(s.code) == 200 else "offline", "recovery": r.d.get("recovery", "")}
		else:
			_next["doc"] = theirs
			_next["rev"] = Acct._int(s.d.get("rev", 0))
			if Cloud.blank(mine):
				await _settle(&"account")
			elif Cloud.blank(theirs):
				res.ok = await _settle(&"phone")
				res["error"] = "offline"
			elif done.is_valid():
				asking = true
				res["choose"] = {"phone": Cloud.summary(mine), "account": Cloud.summary(theirs)}
			else:
				_drop_next()                # (he has left the page: nobody is there to be asked)
	res.erase("token")                      # (no business of a page's)
	_free_again()
	_tell(done, res)


## Whose account it is that he is asked about (`asking`).
func asked_login() -> String:
	return String(_next.get("login", ""))


## Which progress stays: &"phone" (the account's is replaced), &"account" (this phone's is), &"" (he does not want to log in after all).
func choose(which: StringName, done: Callable) -> void:
	await _mine()
	var ok := true
	if which == &"":
		_drop_next()
	elif not _next.is_empty():
		ok = await _settle(which)
	asking = asking and not ok
	_free_again()
	_tell(done, {"ok": ok, "error": "" if ok else "offline"})


func _drop_next() -> void:
	_ask("POST", "/v1/logout", "{}", _next.token)
	_next = {}


func _settle(which: StringName) -> bool:
	var before := _token if login == "" else ""
	var rev := int(_next.rev)
	var doc: Dictionary = _next.doc
	if which == &"phone":
		doc = Cloud.build(_line)
		var words := Cloud.text(doc)
		var sent := false
		for i in 4:
			var r := await _ask("PUT", "/v1/save", '{"rev":%d,"doc":%s}' % [rev, words], _next.token)
			rev = Acct._int(r.d.get("rev", 0))
			sent = int(r.code) == 200
			if int(r.code) != 409:
				break
		if not sent:
			return false
	else:
		_line = doc.line if doc.line != "" else Acct.new_id()
		Cloud.put(doc)
		queue.clear()
	_become(_next)
	_next = {}
	_base = doc
	_words = Cloud.text(doc) if rev > 0 else ""
	_rev = rev
	_known = true
	synced_at = Cal.now()
	_paid = _bought()
	if before != "":
		_left_over.append(before)           # (nobody can ever reach the guest's account again: it does not stay lying there)
	_store()
	came.emit()
	_bury()
	return true


## Only when the server has everything: this phone begins anew afterwards. `anyway`: he has been told that it has not, and wants it all the same.
func log_out(done: Callable, anyway: bool = false) -> void:
	await _mine()
	var res := _why_not(out or (await _send_scores() and await _sync(false)) or anyway)
	if res.ok:
		if _token != "":
			await _ask("POST", "/v1/logout", "{}", _token)
		_forget()
	_free_again()
	_tell(done, res)


## The account and all that is in it, on the server and on this phone. Without an answer nothing is deleted here (`erasing`).
func erase(done: Callable) -> void:
	await _mine()
	var r := {"code": 200, "d": {}}
	if _token != "":
		var again := erasing
		erasing = true
		_store()
		r = await _ask("DELETE", "/v1/account", "", _token)
		if int(r.code) == 401 and (again or login == ""):
			r.code = 200                    # (it was deleted the first time; and a guest the server does not know has nothing there)
	if int(r.code) == 200:
		_forget()
	elif int(r.code) > 0 and int(r.code) < 500:
		erasing = false
		_refused(r)
		_store()
	_free_again()
	_tell(done, _told(r))


## A phone nobody has played on.
func _forget() -> void:
	_token = ""
	id = ""
	login = ""
	nick = ""
	nick_next = 0
	nick_hid = false
	hidden.clear()
	out = false
	old = false
	erasing = false
	unshown = false
	synced_at = 0
	queue.clear()
	_known = false
	_base = {}
	_words = ""
	_rev = 0
	_line = Acct.new_id()
	_ranks.clear()
	Cloud.put(Cloud.clean({}))
	_paid = _bought()
	_sync_at = INF
	_store()
	came.emit()


## He was logged out from elsewhere and does not want to log in again: his progress goes on without an ID.
func go_on_alone(done: Callable) -> void:
	await _mine()
	login = ""
	nick = ""
	nick_next = 0
	nick_hid = false
	id = ""
	out = false
	_line = Acct.new_id()
	_known = false
	_store()
	_free_again()
	_want(0.0, true)
	_tell(done, {"ok": true, "error": ""})


func rename(name: String, done: Callable, of14: bool = false) -> void:
	await _mine()
	var r := {"code": 0, "d": {}}
	if _token != "" or await _guest():
		r = await _ask("PUT", "/v1/name", JSON.stringify({"name": name, "of14": of14}), _token)
		if int(r.code) == 200:
			_named(r.d)
			_ranks.clear()
			_store()
		else:
			_refused(r)
	_free_again()
	_tell(done, _told(r))


# --- the ranking ------------------------------------------------------------------------------------------------------------

## A new run has begun (Director).
func run_started(rid: String, land: int, from: int, job: StringName) -> void:
	if on and job != &"":
		_ticket = {"rid": rid, "land": land, "from": from, "job": String(job)}
		_send_ticket(_ticket, _clock())


func _send_ticket(what: Dictionary, since: float) -> void:
	while is_same(what, _ticket) and _clock() - since < TICKET and not out:
		if _token == "" and not busy:
			busy = true
			await _guest()
			busy = false
		if _token != "":
			var r := await _ask("POST", "/v1/run", JSON.stringify(what), _token)
			if int(r.code) > 0 and int(r.code) < 500:
				return
		await get_tree().create_timer(2.0, true, false, true).timeout


## A run has ended (Director): its score goes to the ranking when there is a server to take it.
func run_over(res: Dictionary) -> void:
	_over = String(res.get("rid", ""))
	if not on:
		return
	if int(res.stage) >= 2 and _over != "" and res.job_id != &"":           # (who fell in the first stage has done nothing to be shown)
		queue.append({"rid": _over, "land": int(res.land), "from": int(res.from), "stage": int(res.stage), "secs": snappedf(float(res.time), 0.1),
			"job": String(res.job_id), "won": bool(res.won), "revived": bool(res.revived), "ver": AppInfo.version()})
		while queue.size() > QUEUE:
			queue.pop_front()
		_store()
	_want(0.4)


## The results that wait, the oldest first. False: the server is not there (or does not know this phone any more).
func _send_scores() -> bool:
	if queue.is_empty() or out:
		return true
	if _token == "" and not await _guest():
		return false
	while not queue.is_empty():
		var r := await _ask("POST", "/v1/score", JSON.stringify(queue[0]), _token, true)
		var code := int(r.code)
		if code == 401:
			return _refused(r)
		if code == 0 or code == 429 or code >= 500:
			return false
		unshown = unshown or (code == 200 and r.d.get("shown") == false)
		queue.pop_front()                   # (delivered, or nothing the server will ever take)
		_ranks.clear()
		_store()
	return true


## The first hundred of a land, `week`: of this week. → "rows", "me" (his own row, {} = he has none), "around" (it with its neighbours):
## {"place", "name", "job": &"" = one this game does not know, "from": the stage it began at, "stage", "secs", "won", "revived", "timed": the server
##  saw the time pass, "me", "far", "listed": he has a nickname, so others see him, too}
func rank(land: int, week: bool, done: Callable) -> void:
	var key := "%d %s" % [land, week]
	var had: Dictionary = _ranks.get(key, {})
	if not had.is_empty() and _clock() - float(had.t) < FRESH:
		_tell(done, had.res)
		return
	var r := await _ask("GET", "/v1/rank?land=%d&span=%s&around=me" % [land, "week" if week else "all"], "", _token)
	var res := _told(r)
	if res.ok:
		res = {"ok": true, "rows": _rows(r.d.get("rows")), "around": _rows(r.d.get("around")), "me": {}}
		var own := _rows([r.d.get("me")])
		if not own.is_empty():
			res.me = own[0]
			var hid: bool = own[0].listed and own[0].name == ""          # (he stands in the list, and it does not say his nickname)
			if hid != nick_hid and nick != "":
				nick_hid = hid
				nick_next = 0 if hid else nick_next
				_store()
		_ranks[key] = {"t": _clock(), "res": res}
	_tell(done, res)


## A nickname he should not have to see: this phone shows it no more, and the server is told.
func report(name: String, done: Callable) -> void:
	hide(name, true)
	await _mine()
	var r := {"code": 0, "d": {}}
	if _token != "" or await _guest():
		r = await _ask("POST", "/v1/report", JSON.stringify({"name": name}), _token)
		if int(r.code) != 200:
			_refused(r)
	_free_again()
	_tell(done, _told(r))


func hide(name: String, yes: bool) -> void:
	hidden.erase(name)
	if yes:
		hidden.append(name)
		while hidden.size() > HIDDEN:
			hidden.pop_front()
	_store()


static func _rows(v: Variant) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for r: Variant in (v if v is Array else []):
		if not r is Dictionary or Acct._int(r.get("place")) < 1:
			continue
		var job := StringName(r.job) if r.get("job") is String else &""
		rows.append({"place": Acct._int(r.place), "name": String(r.name).left(10) if r.get("name") is String else "", "job": job if JobDB.exists(job) else &"",
			"from": clampi(Acct._int(r.get("from", 1)), 1, Land.STAGES), "stage": clampi(Acct._int(r.get("stage")), 1, Land.STAGES), "secs": maxi(0, Acct._int(r.get("secs"))), "won": Acct._flag(r.get("won")),
			"revived": Acct._flag(r.get("revived")), "timed": Acct._flag(r.get("timed")), "me": Acct._flag(r.get("me")), "far": Acct._flag(r.get("far")),
			"listed": Acct._flag(r.get("listed", true))})
	return rows
