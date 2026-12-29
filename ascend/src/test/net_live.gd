extends "res://src/test/net_check.gd"
## Dev tool: the app against the server the players use, once, before a release.
##   run.sh 200 --headless -- --play --savetest --fixed --tool=net_live --server=https://ascend-api.gridclash.workers.dev
## One throw-away account goes the whole way on two phones: guest, first save, ID, second phone, both change something, a run with its
## ticket, nickname, ranking (it stands in land 2's list for a few seconds), forgotten password, and it is erased at the end, whatever went wrong before.
## (net_check makes dozens of accounts and is for the server on this machine: the live one would stop it, too many from one address.)
## Prints as net_check does; CHECK_SUM net_live.

const LAND := 2


func _main() -> void:
	while G.dir == null or G.ui == null:
		await get_tree().process_frame
	G.ui.go_title()
	Net.begin()
	Net.set_process(false)
	while Net.busy:
		await get_tree().process_frame
	if not Net.on:
		_yes("live", "--server= is given", false)
	else:
		if Net._token != "":                     # (the run --play began has made a guest of its own)
			_yes("first", "the guest of --play is deleted", (await _call(Net.erase)).ok)
		await _way()
		_use("A")
		var token := Net._token
		if token != "":
			var r := await _call(Net.erase)
			_yes("erase", "the account is deleted", r.ok and Net.id == "" and Net._token == "")
			_say("erase", "the server knows nobody by that token", 401, int((await Net._ask("GET", "/v1/account", "", token)).code))
			r = await _call(func(done: Callable) -> void: Net.rank(LAND, true, done))
			_yes("erase", "... and he is out of the ranking", r.ok and not r.rows.any(func(row: Dictionary) -> bool: return row.name == String(_phones.get("nick", {}).get("name", "-"))))
	print("CHECK_SUM net_live ok=%d fail=%d" % [_ok, _fail])


func _way() -> void:
	_use("A")
	Acct.give(Acct.COIN, 500)
	Save.lands[0].jobs["ninja"] = 14
	Save.put_run(1, _run(Acct.new_id(), Cal.now() - 50))
	_yes("first", "a guest is made and the first save goes up", await _sync() and Net.id != "" and Net._token != "" and Net._rev == 1)
	if Net._token == "":
		return
	_yes("first", "a second sync has nothing to send", await _sync() and Net._rev == 1)
	var id := _name()
	var r := await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
	_yes("id", "an ID with a recovery code", r.ok and String(r.get("recovery", "")).length() == 24 and Net.login == id)
	var code := String(r.get("recovery", ""))
	_use("B")
	r = await _call(func(done: Callable) -> void: Net.log_in(id, "a good password", done))
	_say("second", "the second phone has everything", [true, 500, 14, 1], [r.ok, Acct.coins(), Save.reached(1), Save.saved().size()])
	Acct.give(Acct.COIN, 30)
	_yes("both", "B is quicker", await _sync())
	_use("A")
	Acct.give(Acct.COIN, 70)
	_yes("both", "A comes later and gets through", await _sync())
	_say("both", "... with what both have earned", 600, Acct.coins())
	# a run with its ticket: 14 seconds for the first stage (the server takes no less than 12)
	var nick := "검사" + Acct.new_id().left(6).replace("a", "4").replace("b", "8").replace("c", "9").replace("d", "2").replace("e", "3").replace("f", "7")
	r = await _call(func(done: Callable) -> void: Net.rename(nick, done, true))
	_yes("rank", "a nickname", r.ok and Net.nick == nick)
	_phones["nick"] = {"name": nick}
	var rid := Acct.new_id()
	Net.run_started(rid, LAND, 1, &"knight")
	await get_tree().create_timer(14.0).timeout
	Net.run_over({"rid": rid, "land": LAND, "from": 1, "stage": 2, "time": 13.0, "job_id": &"knight", "won": false, "revived": false})
	_yes("rank", "the result is delivered", await _sync() and Net.queue.is_empty())
	r = await _call(func(done: Callable) -> void: Net.rank(LAND, true, done))
	_say("rank", "he stands in this week's list", [true, nick, 2, &"knight", true], [r.ok, r.me.get("name"), r.me.get("stage"), r.me.get("job"), r.me.get("timed")] if r.has("me") else r)
	r = await _call(func(done: Callable) -> void: Net.recover(id, code, "another password", done))
	_yes("lost", "the forgotten password is replaced with the code", r.ok)
	_use("B")
	await _sync()
	_yes("lost", "... and the other phone has to log in again", Net.out)
	r = await _call(func(done: Callable) -> void: Net.log_in(id, "another password", done))
	await _sync()
	_say("lost", "... which it does, and has it all", [true, 600], [r.ok, Acct.coins()])
