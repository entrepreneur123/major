extends Node
## Dev tool: the account on several phones (Net, Cloud, Acct.merged).
##   run.sh 200 --headless -- --play --savetest --fixed --tool=net_check                 against a stand-in in memory (net_fake.gd)
##   ... --server=http://127.0.0.1:8787                                                    against the real server on this machine (server: npm run dev)
## Prints CHECK ok|FAIL <row> | <what> expected=.. got=..   and at the end   CHECK_SUM net ok=.. fail=..
##   merge     Acct.merged and Cloud.merged on random documents: the order does not matter, nor how often; what the server's JSON does to it neither
##   bought    three phones that buy, spend and sync at random: at the end nothing that was paid for is missing, and nothing was handed out twice
##   form      damaged documents and runs; numbers no game can have; a run that unpacks to something else
##   first     a guest is made in silence, the first save goes up, the second phone gets it all
##   conflict  both phones change something, one is quicker; an answer that was lost on the way
##   runs      a run laid aside on one phone goes on on the other; the later copy wins; one that is over never comes back; a full phone loses none
##   dress     what he wears follows the later choice
##   queue     results wait offline, over a restart, and are delivered once, in their order
##   login     guest → ID → logged out → logged in on another phone; the question which progress stays, both answers and none
##   kicked    a token that no longer counts, for a guest and for an ID; the forgotten password
##   erase     everything is gone, on the server and here
##   bad       no connection, 500, half an answer, wrong kinds, somebody else's page: nothing is lost, and it is tried again later, ever more seldom
##   quiet     no request while a run is on, but its ticket; none at all when `on` is false; the answer to one that was on its way when the
##             run began waits for the next page over the fight
##   fast      what a sync costs the phone

const Fake := preload("res://src/test/net_fake.gd")

var _ok := 0
var _fail := 0
var _fake: Fake = null                       # null = the real server
var _phones: Dictionary = {}
var _here: String = ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main.call_deferred()


func _main() -> void:
	while G.dir == null or G.ui == null:
		await get_tree().process_frame
	G.ui.go_title()
	_rng.seed = int(G.args.get("seed", "1"))
	if not G.args.has("server"):
		_yes("quiet", "a test run without --server does not talk to anybody", not Net.on and not Net.is_processing())
		_fake = Fake.new()
		Net.wire = _fake.serve
	Net.begin()
	Net.set_process(false)                   # (the checks say when)
	while Net.busy:                          # (--server: the run --play began has asked for its ticket)
		await get_tree().process_frame
	var only := String(G.args.get("nc-only", "")).split(",", false)
	var rows: Array = [["merge", _merge], ["bought", _purchases], ["form", _form], ["first", _first], ["conflict", _conflict], ["runs", _runs], ["dress", _dress], ["queue", _queue], ["login", _login],
		["kicked", _kicked], ["erase", _erase], ["age", _age], ["numbers", _numbers], ["fast", _fast]]
	if _fake != null:
		rows.append_array([["lost", _lost], ["bad", _bad], ["quiet", _quiet]])
	for r: Array in rows:
		if only.is_empty() or String(r[0]) in only:
			await (r[1] as Callable).call()
	print("CHECK_SUM net%s ok=%d fail=%d" % ["" if _fake != null else "_server", _ok, _fail])
	get_tree().quit()


func _say(id: String, what: String, want: Variant, got: Variant) -> void:
	var good: bool = typeof(want) == typeof(got) and want == got
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("nc-all"):
		print("CHECK %s %s | %s expected=%s got=%s" % ["ok" if good else "FAIL", id, what, str(want).left(400), str(got).left(400)])


func _yes(id: String, what: String, good: bool) -> void:
	_say(id, what, true, good)


# --- phones ----------------------------------------------------------------------------------------------------------

const NET := ["id", "login", "nick", "nick_next", "nick_hid", "out", "old", "synced_at", "_token", "erasing", "unshown", "_line", "_known", "_base", "_words", "_rev", "_fails", "_calm"]


## This process is phone `name` from now on (a new one, the first time).
func _use(name: String) -> void:
	if _here != "":
		var p := {"d": Acct.d, "dev": Acct.dev, "lands": Save.lands.duplicate(true), "foes": Save.seen_enemies, "jobs": Save.seen_jobs, "skins": Skins.pack(), "slot": Save.slot,
			"runs": range(1, 4).map(func(n: int) -> Dictionary: return Save.slot_run(n)), "queue": Net.queue.duplicate(), "worn": Cloud.worn, "worn_at": Cloud.worn_at}
		for k: String in NET:
			p[k] = Net.get(k)
		_phones[_here] = p
	_here = name
	var q: Dictionary = _phones.get(name, {})
	Net._forget()
	Cloud._packed = {}
	Net._calm = 0.0
	Net._fails = 0
	Acct.dev = Acct.new_id().left(8)
	if q.is_empty():
		return
	Acct.d = q.d
	Acct.dev = q.dev
	for i in Land.COUNT:
		Save.lands[i] = q.lands[i]
	Save.seen_enemies = q.foes
	Save.seen_jobs = q.jobs
	Skins.unpack(q.skins.owned, q.skins.worn)
	for n in 3:
		Save.put_run(n + 1, q.runs[n])
	Save.slot = q.slot
	Net.queue.assign(q.queue)
	Cloud.worn = q.worn
	Cloud.worn_at = q.worn_at
	for k: String in NET:
		Net.set(k, q[k])


## The answer of one of Net's calls that end with done.call(…).
func _call(what: Callable) -> Dictionary:
	var box: Array = []
	what.call(func(r: Dictionary) -> void: box.append(r))
	var until := Time.get_ticks_msec() + 20000
	while box.is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	return box[0] if not box.is_empty() else {"ok": false, "error": "NO ANSWER"}


func _sync() -> bool:
	var r := await _call(Net.sync_now)
	if G.args.has("nc-all"):
		print("SYNC %s %s rev %d" % [_here, r, Net._rev])
	return r.ok


## What a run looks like in the file, with a fight in it.
func _run(rid: String, at: int, stage: int = 7) -> Dictionary:
	return {"v": Save.RUN_VERSION, "rid": rid, "at": at, "stage": stage, "land": 1, "from": 1, "seed": 5, "picks": ["job:chain", "stat:atk:1"], "pick_stage": [1, 2], "hand": [], "picked": true,
		"rerolls": 1, "hp": 0.5, "time": 100.0 + stage, "kills": 40, "combo": 9, "job": "chain", "fight": {"foes": [[Vector2(1.5, -2.0), &"brute", 0.25]]}, "coins": 80, "revived": false, "spent": [], "keep": {}}


func _name() -> String:
	return "nc" + Acct.new_id().left(10)


# --- merge ---------------------------------------------------------------------------------------------------------------

func _pick(from: Array) -> Variant:
	return from[_rng.randi() % from.size()]


func _some(names: Array, value: Callable) -> Dictionary:
	var out := {}
	for k: String in names:
		if _rng.randf() < 0.5:
			out[k] = value.call()
	return out


## A document as a phone may have it, or as nobody should: now and then a value of another kind.
func _doc() -> Dictionary:
	var few := func() -> int: return _rng.randi_range(0, 4)
	var mixed := func() -> Variant: return _pick([1, 2, 7, "noads", "moon", "season", "gem_80", 3.0])
	var pair := func() -> Variant: return [few.call(), few.call()] if _rng.randf() < 0.95 else _pick([null, [1], "x", [1e300, -4]])
	var passes := {}
	for order: String in _some(["x1", "x2", "x3", "x4"], few):
		passes[order] = 1 if order < "x3" else 2           # (an order is for one season, whoever says so)
	return {"w": {"coin": _some(["a", "b", "c"], pair), "gem": _some(["a", "b", "o_x1"], pair)}, "chars": _some(["ninja", "mage", "axe"], mixed), "orders": _some(["x1", "x2", "x3"], mixed),
		"passes": passes, "done": _some(["q1", "q2"], mixed), "ended": _some(["r1", "r2", "r3", "r4"], func() -> int: return _pick([20800, 20830, 20870, 20900])),
		"stats": _some(["kill", "boss"], func() -> Dictionary: return _some(["a", "b", "c"], few)), "best": _some(["reach1", "reach2"], few),
		"day": {"n": few.call(), "c": _some(["kill", "run"], few), "got": _some(["d1", "d2"], mixed)}, "week": {"n": few.call(), "c": _some(["kill", "run"], few), "got": _some(["d1", "d2"], mixed)},
		"season": {"n": _rng.randi_range(1, 3), "xp": few.call() * 100, "paid": _rng.randf() < 0.3, "got": _some(["f1", "p1", "f2"], mixed)},
		"past": _some(["1", "2", "3", "4"], func() -> Dictionary: return {"n": _rng.randi_range(0, 4), "xp": few.call() * 100, "paid": _rng.randf() < 0.3, "got": _some(["f1", "p1", "f2"], mixed)}),
		"moon": {"buys": _some(["m1", "m2", "m3"], func() -> int: return _rng.randi_range(100, 180)), "took": _some(["m1", "m2", "m3"], few)},
		"noads": _pick([true, false, false, "yes"]), "job": _pick(["", "ninja", "mage"]), "job_at": few.call()}


func _cloud_doc() -> Dictionary:
	var runs: Array = []
	for i in _rng.randi_range(0, 6):
		runs.append({"rid": "%016x" % _rng.randi_range(1, 8), "at": _rng.randi_range(1, 4), "v": 3, "z": _pick(["AAAA", "BBBB", "CCCC"])})
	var jobs := func() -> Dictionary: return {"jobs": _some(["ninja", "mage"], func() -> int: return _rng.randi_range(0, 60)), "done": _rng.randf() < 0.3}
	var yes := func() -> bool: return _rng.randf() < 0.9
	var acct := _doc()
	acct.ended = _some(["%016x" % 1, "%016x" % 2], func() -> int: return 20900)
	return Cloud.clean({"v": 1, "line": "L", "acct": acct, "lands": [jobs.call(), jobs.call()], "codex": {"enemies": _some(["bug", "brute"], yes), "jobs": _some(["ninja"], yes)},
		"skins": {"owned": _some(["face_smile", "new_one"], yes), "worn": _some(["face"], func() -> String: return _pick(["face_smile", "new_one"])), "at": _rng.randi_range(0, 3)}, "runs": runs})


func _same(id: String, what: String, x: Dictionary, y: Dictionary) -> int:
	if x == y:
		return 0
	print("CHECK FAIL %s | %s\n  %s\n  %s" % [id, what, JSON.stringify(x, "", true).left(900), JSON.stringify(y, "", true).left(900)])
	return 1


func _merge() -> void:
	var bad := {"order": 0, "group": 0, "twice": 0, "json": 0, "less": 0}
	for i in 400:
		var a := _doc()
		var b := _doc()
		var c := _doc()
		var ab := Acct.merged(a, b)
		bad.order += _same("merge", "a+b = b+a", ab, Acct.merged(b, a))
		bad.group += _same("merge", "(a+b)+c = a+(b+c)", Acct.merged(ab, c), Acct.merged(a, Acct.merged(b, c)))
		bad.twice += _same("merge", "(a+b)+b = a+b", Acct.merged(ab, b), ab) + _same("merge", "a+a = a", Acct.merged(a, a), Acct._clean(a))
		bad.json += _same("merge", "over JSON", Acct.merged(JSON.parse_string(JSON.stringify(a)), JSON.parse_string(JSON.stringify(b))), ab)
		for x: Dictionary in [Acct._clean(a), Acct._clean(b)]:
			for key: String in ["orders", "chars", "done", "passes"]:
				bad.less += 0 if (ab[key] as Dictionary).has_all(x[key].keys()) else 1
			for cur: String in x.w:
				for dev: String in x.w[cur]:
					bad.less += 0 if ab.w[cur][dev][0] >= x.w[cur][dev][0] and ab.w[cur][dev][1] >= x.w[cur][dev][1] else 1
			for order: String in x.moon.buys:
				bad.less += 0 if ab.moon.buys.has(order) else 1
			bad.less += 0 if ab.noads or not x.noads else 1
		var days := 0
		for span: Array in Acct.moon_days(ab.moon.buys):
			days += int(span[1]) - int(span[0]) + 1
		bad.less += 0 if days == Iap.MOON_DAYS * ab.moon.buys.size() else 1
	for k: String in bad:
		_say("merge", "Acct.merged, 400 times: %s" % k, 0, bad[k])
	bad = {"order": 0, "group": 0, "twice": 0, "json": 0}
	for i in 200:
		var a := _cloud_doc()
		var b := _cloud_doc()
		var c := _cloud_doc()
		var ab := Cloud.merged(a, b)
		bad.order += _same("merge", "cloud a+b = b+a", ab, Cloud.merged(b, a))
		bad.group += _same("merge", "cloud (a+b)+c = a+(b+c)", Cloud.merged(ab, c), Cloud.merged(a, Cloud.merged(b, c)))
		bad.twice += _same("merge", "cloud a+a = a", Cloud.merged(a, a), a)
		bad.json += 0 if Cloud.text(Cloud.clean(JSON.parse_string(Cloud.text(ab)))) == Cloud.text(ab) else 1
	for k: String in bad:
		_say("merge", "Cloud.merged, 200 times: %s" % k, 0, bad[k])


## Three phones of one account; each buys, spends, and now and then talks to the "cloud".
func _purchases() -> void:
	_use("bought")
	for round in 12:
		var docs: Array = [Acct._clean({}), Acct._clean({}), Acct._clean({})]
		var cloud := Acct._clean({})
		var gems := 0
		var spent := 0
		var moons := 0
		var passes := 0
		var orders: Array[String] = []
		for i in 40:
			var p := _rng.randi() % 3
			Acct.d = docs[p]
			Acct.dev = "phone%d" % p
			match _rng.randi() % 6:
				0:
					orders.append("G%d" % i)
					Iap.grant("gem_80", "G%d" % i)
					gems += 80
				1:
					orders.append("M%d" % i)
					Iap.grant("moon", "M%d" % i)
					gems += Iap.MOON_NOW
					moons += 1
				2:
					orders.append("S%d" % i)
					Iap.grant("season", "S%d" % i)
					passes += 1
				3:
					if Acct.buy(Acct.GEM, 50, func() -> void: Acct.d.chars["char%d" % i] = 1):
						spent += 50
				4:
					if not orders.is_empty():
						Iap.grant("gem_80", orders[0]) if Acct.d.orders.has(orders[0]) else null     # (the store reports it again)
				_:
					cloud = Acct.merged(cloud, Acct.d)
					Acct.take_in(cloud)
			docs[p] = Acct.d
		var all := Acct.merged(Acct.merged(docs[2], cloud), Acct.merged(docs[0], docs[1]))
		var got := 0
		var paid := 0
		for dev: String in all.w.gem:
			got += int(all.w.gem[dev][0])
			paid += int(all.w.gem[dev][1])
		_say("bought", "round %d: gems got" % round, gems + maxi(0, passes - 1) * Acct.PASS_GEMS, got)
		_say("bought", "round %d: gems spent" % round, spent, paid)
		_say("bought", "round %d: orders" % round, orders.size(), all.orders.size())
		_say("bought", "round %d: days of monthly gems" % round, moons * Iap.MOON_DAYS, maxi(0, all.moon.until - Cal.today() + 1))
		_say("bought", "round %d: the pass" % round, passes > 0, bool(all.season.paid))
	# the season ends: what lay there untaken is given once, though both phones close it
	Acct.d = Acct._clean({})
	Season.gain(Season.LEVEL_XP * 4)
	var docs2: Array = [Acct.d.duplicate(true), Acct.d.duplicate(true)]
	Cal.fake = [Cal.now() + Cal.SEASON_WEEKS * 7 * Cal.DAY, 540]
	for p in 2:
		Acct.d = docs2[p]
		Acct.dev = "phone%d" % p
		Season.roll()
		docs2[p] = Acct.d
	var one: int = Acct.sum(docs2[0], Acct.COIN)
	_yes("bought", "the rest of a season is paid out", one > 0)
	_say("bought", "... once, on two phones", one, Acct.sum(Acct.merged(docs2[0], docs2[1]), Acct.COIN))
	Cal.fake = []
	# days of monthly gems that nobody took are not lost when it is bought again after a while
	Acct.d = Acct._clean({"moon": {"buys": {"old": Cal.today() - 50}, "took": {"old": 6}}})
	Iap.grant("moon", "new")
	_say("bought", "monthly gems: 24 old days and today", 25, Iap.moon_due())
	Iap.take_moon()
	_say("bought", "... taken", [0, 30], [Iap.moon_due(), Iap.moon_left()])


func _form() -> void:
	_use("form")
	for v: Variant in [null, 5, "x", [], {"acct": 3, "lands": "x", "codex": [], "skins": 1, "runs": {}}, {"runs": [1, null, {"rid": "x"}, {"rid": "0123456789abcdef", "z": 5}]}, {"lands": [{"jobs": {"ninja": NAN, "mage": INF, "axe": -5}}]}]:
		var c := Cloud.clean(v)
		_say("form", "clean(%s) is a whole document" % str(v).left(40), [Land.COUNT, 0, "acct,codex,lands,line,runs,skins,v"], [c.lands.size(), c.runs.size(), ",".join(PackedStringArray(_sorted(c.keys())))])
	_say("form", "numbers no game can have", [0, 0, Acct.MOST], [Acct._int(NAN), Acct._int(INF), Acct._int(1e300)])
	# runs that are not what they say
	var good := _run("00000000000000aa", 100)
	var bads := {"nothing": "", "no base64": "%%%", "not packed": "QUFBQUFBQUFBQUFB", "another kind": _zip([1, 2]), "no stage": _zip(good.merged({"stage": "x"}, true)), "another name": _zip(good.merged({"rid": "00000000000000ab"}, true)),
		"of a newer game": _zip(good.merged({"v": 99}, true)), "no cards": _zip(good.merged({"picks": 5}, true)), "in no land": _zip(good.merged({"land": 77}, true)), "too large": Marshalls.raw_to_base64(var_to_bytes({"x": "a".repeat(Cloud.RUN_MOST + 9)}).compress(FileAccess.COMPRESSION_DEFLATE))}
	for what: String in bads:
		var doc := Cloud.clean({"v": 1, "runs": [{"rid": "00000000000000aa", "at": 100, "v": 3, "z": bads[what]}]})
		Cloud.take(doc, false)
		_say("form", "a run with %s is not taken up" % what, 0, Save.saved().size())
	Cloud.take(Cloud.clean({"v": 1, "runs": [{"rid": "00000000000000aa", "at": 100, "v": 3, "z": _zip(good)}]}), false)
	_yes("form", "a good one is, to the last bit", Save.saved().size() == 1 and Save.slot_run(1) == good)
	# a run from before 0.14 has no name: it gets the same one every time
	var nameless := _run("", 100)
	nameless.erase("rid")
	_say("form", "a run without a name always gets the same", Save.sound_run(nameless.duplicate(true)).rid, Save.sound_run(nameless.duplicate(true)).rid)


func _sorted(a: Array) -> Array:
	a.sort()
	return a


func _zip(v: Variant) -> String:
	return Marshalls.raw_to_base64(var_to_bytes(v).compress(FileAccess.COMPRESSION_DEFLATE))


# --- the phones talk ------------------------------------------------------------------------------------------------------

func _first() -> void:
	await get_tree().create_timer(0.3).timeout      # (the rows before took seconds in one frame: a request begun in the next would count them as its own)
	_use("A")
	Acct.give(Acct.COIN, 500)
	Save.lands[0].jobs["ninja"] = 14
	Save.seen_enemies["brute"] = true
	Skins.take(&"face_heart")
	Save.put_run(1, _run(Acct.new_id(), Cal.now() - 50))
	_yes("first", "the first sync", await _sync())
	_yes("first", "it is a guest with an id and a token", Net.id != "" and Net._token != "" and Net.login == "")
	_say("first", "the first document", 1, Net._rev)
	_yes("first", "a second sync has nothing to send", await _sync() and Net._rev == 1)
	_yes("first", "the time of the last sync", absi(Net.synced_at - Cal.now()) <= 2)
	# the token lies in the file and nowhere in the document
	var cf := ConfigFile.new()
	cf.load(Net.FILE)
	_yes("first", "the token is kept", Net._token == String(cf.get_value("net", "token", "")))
	_yes("first", "... and is in no document and no other file", not Net._token in Net._words and not Net._token in FileAccess.get_file_as_string(Save.PATH))
	# the second phone
	var id := _name()
	var r := await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
	_yes("first", "an ID is made, with a recovery code", r.ok and String(r.get("recovery", "")).length() == 24 and Net.login == id)
	_phones["A_id"] = {"login": id, "code": r.get("recovery", "")}
	_use("B")
	r = await _call(func(done: Callable) -> void: Net.log_in(id, "a good password", done))
	_yes("first", "a phone nobody has played on logs in without a question", r.ok and not r.has("choose") and not Net.asking)
	_say("first", "... and has everything", [500, 14, true, true, 1], [Acct.coins(), Save.reached(1), Save.enemy_seen(&"brute"), Skins.owns(&"face_heart") and Skins.worn(Skins.FACE) == &"face_heart", Save.saved().size()])
	_yes("first", "... and nothing to send back", await _sync() and Net._rev == int(_phones.A._rev))
	r = await _call(func(done: Callable) -> void: Net.make_id(_name(), "a good password", done, true))
	_say("first", "an account has one ID", "linked", String(r.get("error", "")))


func _conflict() -> void:
	_use("A")
	await _sync()
	Acct.give(Acct.COIN, 70)
	Save.lands[0].jobs["mage"] = 9
	_use("B")
	await _sync()
	Acct.give(Acct.COIN, 30)
	Acct.buy(Acct.COIN, 100, func() -> void: Acct.d.chars["axe"] = 1)
	_yes("conflict", "B is quicker", await _sync())
	var rev := Net._rev
	_use("A")
	_yes("conflict", "A comes later and gets through", await Net._go(false))
	_say("conflict", "... with one more document", rev + 1, Net._rev)
	_say("conflict", "both have both, on A", [500, true, 9], [Acct.coins(), Chars.open(&"axe"), Save.job_reached(1, &"mage")])
	_use("B")
	await _sync()
	_say("conflict", "... and on B", [500, true, 9], [Acct.coins(), Chars.open(&"axe"), Save.job_reached(1, &"mage")])
	if _fake == null:
		return
	# the answer to a write is lost: the write is there, the phone does not know. Nothing is counted twice
	Acct.give(Acct.COIN, 11)
	_fake.faults.assign([&"lost"])
	_yes("conflict", "the answer is lost", not await Net._go(false))
	Net._calm = 0.0
	_yes("conflict", "the next one gets through", await Net._go(false))
	_say("conflict", "... and nothing is counted twice", 511, Acct.coins())
	# somebody is always quicker
	Acct.give(Acct.COIN, 1)
	var tries := [0]
	var again := func(a: Dictionary, me: Callable) -> void:
		tries[0] += 1
		a.rev += 1
		_fake.before_put = me.bind(me)
	_fake.before_put = again.bind(again)
	_yes("conflict", "it gives up after a few tries", not await Net._go(false) and tries[0] == 6)
	_fake.before_put = Callable()
	_yes("conflict", "... and comes back to it", Net._sync_at < INF and await _sync() and Acct.coins() == 512)


func _runs() -> void:
	_use("A")
	await _sync()
	var rid := String(Save.slot_run(1).get("rid", ""))
	var at := int(Save.slot_run(1).at)
	_use("B")
	await _sync()
	_say("runs", "B has A's run", rid, String(Save.slot_run(1).get("rid", "")))
	Save.put_run(1, _run(rid, at + 10, 12))
	await _sync()
	_use("A")
	await _sync()
	_say("runs", "B went on with it: A has the later copy", 12, int(Save.slot_run(1).get("stage", 0)))
	# A plays it to its end, B still has it
	Save.use_slot(1)
	Save.drop_slot(1)
	await _sync()
	_use("B")
	_say("runs", "before the sync B still has it", 1, Save.saved().size())
	await _sync()
	_say("runs", "after it no more", 0, Save.saved().size())
	await _sync()
	_use("A")
	await _sync()
	_say("runs", "... and it does not come back", 0, Save.saved().size())
	# three each: nobody loses one, and a place that gets free is filled
	var mine: Array = []
	for n in 3:
		mine.append(Acct.new_id())
		Save.put_run(n + 1, _run(mine[n], 1000 + n))
	await _sync()
	_use("C")
	await _call(func(done: Callable) -> void: Net.log_in(_phones.A_id.login, "a good password", done))
	for n in 3:
		Save.put_run(n + 1, _run(Acct.new_id(), 2000 + n) if n < 2 else {})
	await _sync()
	_say("runs", "C keeps its own two and takes a third", [2000, 2001], [int(Save.slot_run(1).at), int(Save.slot_run(2).at)])
	_use("A")
	await _sync()
	_say("runs", "A keeps its own", mine.slice(0, 2), [Save.slot_run(1).get("rid"), Save.slot_run(2).get("rid")])
	Save.drop_slot(1)
	Save.drop_slot(2)
	await _sync()
	_say("runs", "... and has room for C's", 3, Save.saved().size())
	# the run that is being played is not touched, and the others wait for the slot
	Save.use_slot(1)
	var now_on := Save.run.duplicate(true)
	var doc := Cloud.build(Net._line)
	for r: Dictionary in doc.runs:
		if r.rid == now_on.rid:
			r.at += 500
			r.z = _zip(_run(r.rid, r.at, 40))
	Cloud.take(doc, true)
	_say("runs", "a run that is on stays as it is", now_on.stage, Save.run.stage)
	Cloud.take(doc, false)
	_say("runs", "... and is taken over when it is not", 40, int(Save.slot_run(1).stage))
	for n in 3:
		Save.drop_slot(n + 1)
	await _sync()


func _dress() -> void:
	_use("A")
	Skins.take(&"shoes_heel")
	Skins.wear(Skins.FACE, &"face_heart")
	await _sync()
	_use("B")
	Cloud.worn_at -= 5
	await _sync()
	_say("dress", "B puts on what A has put on", &"shoes_heel", Skins.worn(Skins.SHOES))
	Skins.wear(Skins.SHOES, &"")
	Cloud.build(Net._line)
	Cloud.worn_at += 5                       # (some seconds later)
	await _sync()
	_use("A")
	await _sync()
	_say("dress", "A takes off what B has taken off", [&"", &"face_heart"], [Skins.worn(Skins.SHOES), Skins.worn(Skins.FACE)])
	_yes("dress", "... and still owns it", Skins.owns(&"shoes_heel"))


func _res(rid: String, stage: int) -> Dictionary:
	return {"rid": rid, "land": 1, "from": 1, "stage": stage, "time": 30.0 * stage, "job_id": &"chain", "won": false, "revived": false}


func _queue() -> void:
	_use("A")
	await _sync()
	var old_url := Net._base_url
	var down := func() -> void:
		if _fake != null:
			_fake.faults.assign([&"down"])
		else:
			Net._base_url = "http://127.0.0.1:1"
	var rids: Array[String] = []
	for i in 3:
		rids.append(Acct.new_id())
		Net.run_over(_res(rids[i], 5 + i))
	Net.run_over(_res(Acct.new_id(), 1))
	_say("queue", "three wait (who fell in stage 1 has nothing to send)", 3, Net.queue.size())
	down.call()
	_yes("queue", "offline it stays", not await Net._go(false) and Net.queue.size() == 3 and not Net.online)
	Net._base_url = old_url
	# (one that was over when the app was closed, before its page was up: at the next start it is handed in, and he may even do it twice)
	rids.append(Acct.new_id())
	for i in 2:
		Save.result_due = _res(rids[3], 9)
		G.dir.hand_in()
	_say("queue", "a run whose page never came waits with them", [5, 9], [Net.queue.size(), int(Net.queue.back().stage)])
	Save.news.clear()
	# the app is started again
	var had := Net.queue.duplicate(true)
	Net._store()
	Net.queue.clear()
	Net._read()
	_say("queue", "over a restart", had, Net.queue)
	Net._calm = 0.0
	_yes("queue", "online they go", await Net._go(false) and Net.queue.is_empty() and Net.online)
	if _fake != null:
		var there: Dictionary = _fake.accts[Net.id].scores
		_say("queue", "each once, in their order", rids, Array(there.keys(), TYPE_STRING, "", null).slice(-4))
	for i in Net.QUEUE + 5:
		Net.run_over(_res("%016x" % (i + 1), 3))
	_say("queue", "no more than so many wait", [Net.QUEUE, "%016x" % 6], [Net.queue.size(), Net.queue[0].rid])
	Net.queue.clear()
	# with a ticket, and on the list
	var rid := Acct.new_id()
	Net.run_started(rid, 1, 1, &"chain")
	await get_tree().create_timer(0.5).timeout
	var r := _res(rid, 2)
	r.time = 12.0
	Net.run_over(r)
	_yes("queue", "a run with a ticket", await Net._go(false) and Net.queue.is_empty())
	var got := await _call(func(done: Callable) -> void: Net.rank(1, false, done))
	_yes("queue", "the ranking answers", got.ok and got.rows is Array and got.around is Array)
	if _fake == null:
		_yes("queue", "... and he is on it, with a job the game knows", not got.me.is_empty() and got.me.stage == 2 and got.me.job == &"chain" and got.me.timed)
	else:
		_yes("queue", "... the ticket was there", _fake.accts[Net.id].runs.has(rid))


func _login() -> void:
	_use("A")
	var runs := func() -> Array: return Save.saved().map(func(n: int) -> String: return Save.slot_run(n).rid)
	var ids: Array = [Acct.new_id(), Acct.new_id(), Acct.new_id()]      # (a run of the account's, of the guest's, and of the third phone's)
	Save.put_run(2, _run(ids[0], Cal.now(), 31))
	await _sync()
	var id := Net.login
	var coins := Acct.coins()
	var rev := Net._rev
	# a guest with a progress of his own: he is asked, and does not want to after all
	_use("G")
	Acct.give(Acct.COIN, 9000)
	Save.lands[0].jobs["boxer"] = 33
	Save.put_run(1, _run(ids[1], Cal.now(), 12))
	await _sync()
	var guest := Net.id
	var token := Net._token
	var r := await _call(func(done: Callable) -> void: Net.log_in(id, "wrong password", done))
	_say("login", "a wrong password", [false, "wrong", guest], [r.ok, r.error, Net.id])
	r = await _call(func(done: Callable) -> void: Net.log_in(id, "a good password", done))
	_yes("login", "he is asked which one stays", r.ok and r.has("choose") and Net.asking)
	_say("login", "... for the account he has logged in to", id, Net.asked_login())
	_yes("login", "the page hears no token", not r.has("token"))
	_say("login", "... and sees both", [9000, 33, coins], [r.choose.phone.coins, r.choose.phone.stage, r.choose.account.coins] if r.has("choose") else [])
	_say("login", "nothing has happened yet", [guest, 9000], [Net.id, Acct.coins()])
	r = await _call(func(done: Callable) -> void: Net.choose(&"", done))
	_yes("login", "he changes his mind: he is the guest he was", r.ok and Net.id == guest and Acct.coins() == 9000 and runs.call() == [ids[1]] and not Net.asking and await _sync())
	# the page has gone before the question comes: nobody is there to be asked, so nothing happens
	await Net.log_in(id, "a good password", Callable())
	_yes("login", "without a page nothing is decided", not Net.asking and Net.asked_login() == "" and Net.id == guest and Acct.coins() == 9000)
	# ... he keeps the account's
	await _call(func(done: Callable) -> void: Net.log_in(id, "a good password", done))
	r = await _call(func(done: Callable) -> void: Net.choose(&"account", done))
	_say("login", "the account's stays", [true, id, coins, 0, [ids[0]]], [r.ok, Net.login, Acct.coins(), Save.job_reached(1, &"boxer"), runs.call()])
	await get_tree().create_timer(0.3).timeout
	_yes("login", "the account has not become richer by it", await _sync() and Net._rev == rev and Acct.coins() == coins)
	var gone := await Net._ask("GET", "/v1/save", "", token)
	_say("login", "the guest's account is gone from the server", 401, int(gone.code))
	# ... or his own: the account's other phone follows, and nothing is mixed
	_use("H")
	Acct.give(Acct.COIN, 123)
	Save.lands[0].jobs["boxer"] = 21
	Save.put_run(3, _run(ids[2], Cal.now(), 13))
	await _call(func(done: Callable) -> void: Net.log_in(id, "a good password", done))
	r = await _call(func(done: Callable) -> void: Net.choose(&"phone", done))
	_say("login", "his own stays", [true, id, 123, 21, [ids[2]]], [r.ok, Net.login, Acct.coins(), Save.reached(1), runs.call()])
	_use("A")
	Acct.give(Acct.COIN, 5)
	_yes("login", "the other phone of the account syncs", await _sync())
	_say("login", "... and has the new progress, not a mixture", [123, 21, 0, [ids[2]]], [Acct.coins(), Save.reached(1), Save.job_reached(1, &"ninja"), runs.call()])
	# out, and in again on a third
	r = await _call(Net.log_out)
	_yes("login", "logged out: the phone is new", r.ok and Net.id == "" and Net._token == "" and Net.login == "" and Acct.coins() == 0 and Save.reached(1) == 0 and Cloud.blank(Cloud.build(Net._line)))
	r = await _call(func(done: Callable) -> void: Net.log_in(id.to_upper(), "a good password", done))
	_say("login", "logged in again: everything is back", [true, 123], [r.ok, Acct.coins()])
	if _fake != null:
		_fake.faults.assign([&"down"])
		Acct.give(Acct.COIN, 1)
		r = await _call(Net.log_out)
		_yes("login", "without a connection nobody is logged out with something unsaved", not r.ok and Net.login == id and Acct.coins() == 124)
		Net._calm = 0.0
		await _sync()


func _kicked() -> void:
	# a guest whose account the server no longer knows
	_use("K")
	Acct.give(Acct.COIN, 77)
	await _sync()
	var was := Net.id
	await Net._ask("DELETE", "/v1/account", "", Net._token)
	_yes("kicked", "a guest nobody knows any more", not await Net._go(true) and not Net.out)
	Net._calm = 0.0
	_yes("kicked", "... gets a new account, with what is on his phone", await _sync() and Net.id != was and Acct.coins() == 77 and Net._rev == 1)
	# an ID whose password was changed elsewhere
	var id := _name()
	var r := await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
	var first := String(r.get("recovery", ""))
	await _sync()
	# the same ID once more: a new code, the old one no longer counts; another ID: no, and the phone learns the one it has
	r = await _call(func(done: Callable) -> void: Net.make_id(id, "not the password", done, true))
	_say("kicked", "a new code needs the password", [false, "wrong"], [r.ok, r.error])
	r = await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
	var code := String(r.get("recovery", ""))
	_yes("kicked", "a new code for the same ID", r.ok and code.length() == 24 and code != first)
	Net.login = ""
	r = await _call(func(done: Callable) -> void: Net.make_id(_name(), "a good password", done, true))
	_say("kicked", "a second ID there is not", [false, "linked", id], [r.ok, r.error, Net.login])
	_use("L")
	r = await _call(func(done: Callable) -> void: Net.recover(id, first, "another password", done))
	_say("kicked", "the old code", [false, "wrong"], [r.ok, r.error])
	r = await _call(func(done: Callable) -> void: Net.recover(id, "0000-0000-0000-0000-0000", "another password", done))
	_say("kicked", "a wrong code", [false, "wrong"], [r.ok, r.error])
	r = await _call(func(done: Callable) -> void: Net.recover(id, code, "another password", done))
	_yes("kicked", "the right one: he is in, with a new code", r.ok and Net.login == id and Acct.coins() == 77 and String(r.get("recovery", "")) != code and String(r.get("recovery", "")).length() == 24)
	_use("K")
	Acct.give(Acct.COIN, 3)
	_yes("kicked", "the first phone is out, and says so", not await Net._go(false) and Net.out and Net.login == id)
	_say("kicked", "... its progress is still there", 80, Acct.coins())
	_yes("kicked", "... and no guest is made in its place", not await _sync() and Net._token == "")
	r = await _call(func(done: Callable) -> void: Net.log_in(id, "another password", done))
	_yes("kicked", "logged in again, what it did meanwhile is added without a question", r.ok and not Net.out and await _sync() and Acct.coins() == 80)
	_use("L")
	await _sync()
	_say("kicked", "... on the other one too", 80, Acct.coins())


func _erase() -> void:
	_use("E")
	Acct.give(Acct.COIN, 40)
	await _sync()
	var token := Net._token
	var id := _name()
	await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
	var nick := "검사" + Acct.new_id().left(6).replace("a", "4").replace("b", "8").replace("c", "9").replace("d", "2").replace("e", "3").replace("f", "7")
	var r := await _call(func(done: Callable) -> void: Net.rename(nick, done))
	_yes("erase", "a nickname", r.ok and Net.nick == nick and Net.nick_next > Cal.now() + 6 * 86400)
	r = await _call(func(done: Callable) -> void: Net.report("아무도아님", done))
	_yes("erase", "a nickname is reported: the server takes it, and it is hidden here", r.ok and "아무도아님" in Net.hidden)
	r = await _call(Net.erase)
	_yes("erase", "deleted: the phone is new", r.ok and Net.id == "" and Net._token == "" and Acct.coins() == 0)
	_say("erase", "the server knows nobody with that token", 401, int((await Net._ask("GET", "/v1/account", "", token)).code))
	r = await _call(func(done: Callable) -> void: Net.log_in(id, "a good password", done))
	_say("erase", "... nor with that ID", "wrong", r.error)
	var cf := ConfigFile.new()
	cf.load(Net.FILE)
	_say("erase", "nor does the phone", "", String(cf.get_value("net", "token", "")))


## An ID, and a nickname without one, are for whoever says that he is fourteen or older.
func _age() -> void:
	_use("Z")
	var id := _name()
	var r := await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done))
	_say("age", "no ID without it", [false, "age", ""], [r.ok, r.error, Net.login])
	r = await _call(func(done: Callable) -> void: Net.rename("검사하나", done))
	_say("age", "nor a nickname", [false, "age", ""], [r.ok, r.error, Net.nick])
	r = await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
	_say("age", "with it, yes", [true, id], [r.ok, Net.login])
	await _call(Net.erase)


## What the server knows of the game (server/src/rules.ts, wrangler.jsonc) is what the game is: a run of a job or in a land it has not heard
## of would be kept out of the ranking.
func _numbers() -> void:
	var rules := FileAccess.get_file_as_string("res://server/src/rules.ts")
	var vars := FileAccess.get_file_as_string("res://server/wrangler.jsonc")
	var row := RegEx.create_from_string("JOBS = new Set\\(\\[([^\\]]*)\\]").search(rules)
	var jobs: Array = Array(row.get_string(1).replace("\"", "").replace(" ", "").split(",", false)) if row != null else []
	_say("numbers", "the jobs", _sorted(JobDB.playable().map(func(j: StringName) -> String: return String(j))), _sorted(jobs))
	var num := func(from: String, what: String) -> String:
		var m := RegEx.create_from_string(what).search(from)
		return m.get_string(1) if m != null else "?"
	_say("numbers", "the lands there are to play", str(Land.last_made()), num.call(vars, "\"LANDS\": \"(\\d+)\""))
	_say("numbers", "all lands, stages, where a run may begin", ["%d" % Land.COUNT, "%d" % Land.STAGES, "1, %d" % Land.SKIP],
		[num.call(rules, "LANDS = (\\d+)"), num.call(rules, "STAGES = (\\d+)"), num.call(rules, "STARTS = \\[([^\\]]*)\\]")])
	# (three numbers, each below a thousand: 0.14.0 = 14000)
	var worth := func(v: String) -> int:
		var n := 0
		for x in v.split("."):
			n = n * 1000 + int(x)
		return n
	_yes("numbers", "this version is one the ranking takes", worth.call(AppInfo.version()) >= worth.call(num.call(vars, "\"VERSION_MIN\": \"([^\"]*)\"")))


## A deletion whose answer never comes. (Only here: the real server answers.)
func _lost() -> void:
	for id: String in ["", _name()]:
		var who := "a guest" if id == "" else "an ID"
		_use("L1" + id)
		Acct.give(Acct.COIN, 40)
		await _sync()
		if id != "":
			await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
		var was := Net.id
		var there := func() -> bool: return _fake.accts.has(was)
		# it never arrived: nothing is deleted, here nor there, and that is found out by itself
		_fake.faults.assign([&"down"])
		var r := await _call(Net.erase)
		_say("lost", "%s: the question did not arrive" % who, [false, "offline", true, true, 40], [r.ok, r.error, Net.erasing, there.call(), Acct.coins()])
		Net._calm = 0.0
		_say("lost", "... the next sync finds the account there", [true, false, true, 40, was], [await Net._go(false), Net.erasing, there.call(), Acct.coins(), Net.id])
		# it did, and only the answer got lost: whatever comes next, over a restart too, brings nothing of it back
		_fake.faults.assign([&"lost"])
		r = await _call(Net.erase)
		_say("lost", "%s: the answer got lost" % who, [false, "offline", true, false, 40], [r.ok, r.error, Net.erasing, there.call(), Acct.coins()])
		var had := _fake.accts.size()
		Net.run_over(_res(Acct.new_id(), 5))
		Net.erasing = false
		Net._read()
		Net._calm = 0.0
		await Net._go(false)
		_say("lost", "... the phone forgets everything, too", ["", "", 0, false, false], [Net.id, Net.login, Acct.coins(), Net.erasing, Net.out])
		_say("lost", "... and nothing of it is sent", had, _fake.accts.size())
	# pressed again: the server knows nobody any more, and that is what he wanted
	_use("L2")
	Acct.give(Acct.COIN, 40)
	await _sync()
	_fake.faults.assign([&"lost"])
	await _call(Net.erase)
	var r := await _call(Net.erase)
	_say("lost", "pressed again: it is deleted", [true, 0, false], [r.ok, Acct.coins(), Net.erasing])
	# not under a run that is on
	_use("L3")
	Acct.give(Acct.COIN, 40)
	await _sync()
	_fake.faults.assign([&"lost"])
	await _call(Net.erase)
	var phase := G.dir.phase
	G.dir.phase = Director.Phase.DEAD
	Net._over = "x"
	await Net._go(false)
	_say("lost", "nothing is forgotten under a run", [40, true], [Acct.coins(), Net.erasing])
	G.dir.phase = phase
	Net._calm = 0.0
	await Net._go(false)
	_say("lost", "... but after it", [0, false], [Acct.coins(), Net.erasing])
	# the account of a guest who has logged in to another one: gone in the end, even if the first try is lost
	_use("L4")
	var id := _name()
	await _call(func(done: Callable) -> void: Net.make_id(id, "a good password", done, true))
	_use("L5")
	await _sync()
	var guest := Net.id
	_fake.faults.assign([&"", &"", &"down"])
	await _call(func(done: Callable) -> void: Net.log_in(id, "a good password", done))
	await get_tree().create_timer(0.2).timeout
	_say("lost", "the guest's account is still there", [id, true], [Net.login, _fake.accts.has(guest)])
	Net._left_over.clear()
	Net._read()
	await _sync()
	_say("lost", "... until the next sync", [false, 0], [_fake.accts.has(guest), Net._left_over.size()])
	# logging out with something the server cannot take: the reason, and out all the same when he says so
	Acct.give(Acct.COIN, 7)
	var a: Dictionary = _fake.accts[Net.id]
	a.doc = (a.doc as Dictionary).merged({"v": 2}, true)
	a.rev += 1
	r = await _call(Net.log_out)
	_say("lost", "a newer game's save: why he is not logged out", [false, "old", id, 7], [r.ok, r.error, Net.login, Acct.coins()])
	r = await _call(func(done: Callable) -> void: Net.log_out(done, true))
	_say("lost", "... and he is, if he wants it", [true, "", 0, 2.0], [r.ok, Net.login, Acct.coins(), float(a.doc.v)])
	# a run the server does not believe
	_use("L6")
	_fake.doubts = true
	Net.run_over(_res(Acct.new_id(), 5))
	await Net._go(false)
	_yes("lost", "a run that is not shown is remembered", Net.unshown and Net.queue.is_empty())
	_fake.doubts = false


func _bad() -> void:
	_use("X")
	Acct.give(Acct.COIN, 60)
	Save.put_run(1, _run("00000000000000cc", 100))
	await _sync()
	for fault: StringName in [&"down", &"500", &"cut", &"hotel", &"kinds", &"lost"]:
		for pull: bool in [true, false]:
			Net._calm = 0.0
			Acct.give(Acct.COIN, 5)
			var before := Acct.d.duplicate(true)
			_fake.faults.assign([fault])
			var ok := await Net._go(pull)
			if fault != &"kinds" or pull:
				_yes("bad", "%s (%s): not done" % [fault, "asking" if pull else "sending"], not ok)
			_yes("bad", "... and nothing is lost", Acct.d == before and Save.saved().size() == 1)
			Net._calm = 0.0
			_yes("bad", "... and the next time it is", await Net._go(true))
	# ever more seldom
	var waits: Array[float] = []
	Acct.give(Acct.COIN, 5)
	for i in 9:
		_fake.faults.assign([&"down"])
		await Net._go(false)
		waits.append(Net._calm - Net._clock())
	_yes("bad", "the waits grow from seconds to ten minutes: %s" % [waits.map(func(x: float) -> int: return roundi(x))], waits[0] > 3.0 and waits[0] < 7.0 and waits[3] > waits[1] * 2.0 and waits[8] > 400.0 and waits[8] <= 720.0)
	Net._calm = 0.0
	await _sync()
	_yes("bad", "... and are short again after a good answer", Net._fails == 0)
	# a newer game's document is left alone
	var there: Dictionary = _fake.accts[Net.id]
	there.doc = (there.doc as Dictionary).merged({"v": 2, "something": "new"}, true)
	there.rev += 1
	var rev: int = there.rev
	Acct.give(Acct.COIN, 1)
	_yes("bad", "a newer game's document is not written over", not await _sync() and Net.old and int(there.rev) == rev and there.doc.has("something"))
	# the pages' calls
	for fault: StringName in [&"down", &"500", &"cut", &"kinds"]:
		_use("Y%s" % fault)
		_fake.faults.assign([fault])
		var r := await _call(func(done: Callable) -> void: Net.log_in("someone", "a good password", done))
		_yes("bad", "log in, %s: %s" % [fault, r.error], not r.ok and r.error in ["offline", "server"] and Net._token == "")
		_fake.faults.assign([fault])
		r = await _call(func(done: Callable) -> void: Net.rank(2, false, done))
		_yes("bad", "ranking, %s" % fault, (r.ok and r.rows.is_empty() and r.me.is_empty() and r.around.size() == 1) if fault == &"kinds" else not r.ok)
		Net._ranks.clear()
	_fake.faults.clear()
	# no room on the disk for the token of a guest: none is asked for, or every start would leave one behind
	_use("full")
	var n: int = _fake.accts.size()
	var at := Net.FILE + Save.TMP
	DirAccess.make_dir_recursive_absolute(at)
	FileAccess.open(at + "/x", FileAccess.WRITE).store_string("x")
	_yes("bad", "no room for a guest's token: no guest", not await _sync() and not await _sync() and _fake.accts.size() == n and Net._token == "")
	DirAccess.remove_absolute(at + "/x")
	DirAccess.remove_absolute(at)
	_yes("bad", "... room again: one", await _sync() and _fake.accts.size() == n + 1)


func _quiet() -> void:
	_use("Q")
	Acct.give(Acct.COIN, 60)
	await _sync()
	Net.set_process(true)
	Net._sync_at = INF
	# in a run
	G.ui.start_game()
	while G.dir.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_yes("quiet", "a run is on", Net.playing())
	_fake.log.clear()
	Iap.grant("gem_80", "quiet_1")
	Net._want(0.0, true)
	var until := Net._clock() + 2.6
	while Net._clock() < until:
		await get_tree().process_frame
	_say("quiet", "nothing is asked for in a fight", [], _fake.log)
	_say("quiet", "its ticket was", true, _fake.accts[Net.id].runs.has(G.dir.rid))
	# the app goes to the back: one request, that writes
	G.dir.save_on_leave()
	Save.flush()
	G.ui.on_focus_lost()
	until = Net._clock() + 0.5
	while Net._clock() < until:
		await get_tree().process_frame
	_say("quiet", "on leaving it is sent, with one request", ["PUT /v1/save"], _fake.log)
	_say("quiet", "... the run and what was bought in it", [1, true], [_fake.accts[Net.id].doc.runs.size(), _fake.accts[Net.id].doc.acct.orders.has("quiet_1")])
	# he comes back, and falls: while the page asks whether he goes on, nobody is told that it is over
	_fake.log.clear()
	Net._left = -INF
	var phase := G.dir.phase
	G.dir.phase = Director.Phase.DEAD
	Net.leave()
	_say("quiet", "leaving from where he fell", [], _fake.log)
	G.dir.phase = phase
	# the run is over: the result goes out, then the save, on the result's page
	G.dir._show_result()
	until = Net._clock() + 1.5
	while Net._clock() < until:
		await get_tree().process_frame
	_say("quiet", "after the run", ["PUT /v1/save"], _fake.log)
	_say("quiet", "... which is over for every phone", 0, _fake.accts[Net.id].doc.runs.size())
	G.ui.go_title()
	# bought on a page: a moment later it is on the server
	_fake.log.clear()
	Iap.grant("gem_80", "quiet_2")
	Iap.grant("gem_80", "quiet_3")
	until = Net._clock() + 2.8
	while Net._clock() < until:
		await get_tree().process_frame
	_say("quiet", "two purchases, one request", ["PUT /v1/save"], _fake.log)
	_yes("quiet", "... with both", _fake.accts[Net.id].doc.acct.orders.has_all(["quiet_2", "quiet_3"]))
	# from another phone comes a run: the home page says so
	var a: Dictionary = _fake.accts[Net.id]
	var doc: Dictionary = (a.doc as Dictionary).duplicate(true)
	doc.runs = [{"rid": "00000000000000dd", "at": Cal.now(), "v": 3, "z": _zip(_run("00000000000000dd", Cal.now(), 23))}]
	a.doc = doc
	a.rev += 1
	Net._want(0.0, true)
	until = Net._clock() + 0.6
	while Net._clock() < until:
		await get_tree().process_frame
	_yes("quiet", "the home page offers another phone's run", G.ui.screen != null and "23" in String(G.ui.screen.get("_saved")))
	# he presses 시작 while the app still asks what is new
	_use("late")
	G.ui.on_focus_gained()
	Acct.give(Acct.COIN, 60)
	await _sync()
	var b: Dictionary = _fake.accts[Net.id]
	b.doc.acct.orders["quiet_4"] = 1
	b.rev += 1
	var rev: int = Net._rev
	_fake.log.clear()
	_fake.frames = 30
	Net._want(0.0, true)
	while not Net.busy:
		await get_tree().process_frame
	G.ui.start_game()
	while G.dir.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	for i in 90:
		await get_tree().process_frame
	_yes("quiet", "a sync begun before the run: its answer is there and waits (%s)" % [_fake.log], "GET /v1/save" in _fake.log and not "PUT /v1/save" in _fake.log and Net.busy and Net._rev == rev)
	G.ui.open_pause()
	_fake.frames = 1
	for i in 60:
		await get_tree().process_frame
	_yes("quiet", "... until the fight rests", not Net.busy and Net._rev >= rev + 1 and Acct.d.orders.has("quiet_4"))
	G.ui.go_title()
	Net.set_process(false)
	Save.drop_slot(1)


func _fast() -> void:
	_use("F")
	# a long-played account with three runs in it
	for i in 240:
		Acct.d.ended[Acct.new_id()] = Cal.today() - i / 5
	for kind in 60:
		Save.seen_enemies["kind%d" % kind] = true
	for n in 3:
		var run := _run(Acct.new_id(), 100 + n, 30)
		for i in 40:
			run.picks.append("legacy:pirate:keg%d" % i)
			run.pick_stage.append(i)
		for i in 60:
			run.fight.foes.append([Vector2(_rng.randf(), _rng.randf()), &"brute", _rng.randf(), {"at": _rng.randf(), "from": Vector2(_rng.randf(), 1.0)}])
		Save.put_run(n + 1, run)
	var t0 := Time.get_ticks_usec()
	var doc := Cloud.build(Net._line)
	var t1 := Time.get_ticks_usec()
	var words := Cloud.text(Cloud.merged(doc, doc))
	var t2 := Time.get_ticks_usec()
	Cloud.take(doc, false)
	var t3 := Time.get_ticks_usec()
	print("NET_COST build %.1f ms, merge and write out %.1f ms, take over %.1f ms, document %d bytes, runs %s" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, words.length(),
		doc.runs.map(func(r: Dictionary) -> int: return r.z.length())])
	_yes("fast", "the document is far from the server's limit", words.length() < Cloud.MOST / 2)
	_yes("fast", "... and one that is not leaves its oldest runs behind", _fits())
	_yes("fast", "it is sent", await _sync())


func _fits() -> bool:
	var runs: Array = []
	for i in 5:
		runs.append({"rid": "%016x" % (i + 1), "at": 10 - i, "v": 3, "z": "A".repeat(40000)})
	var doc := Cloud.clean({"v": 1, "runs": runs})
	return Cloud.text(doc).length() <= Cloud.MOST and doc.runs.map(func(r: Dictionary) -> int: return r.at) == [10, 9]
