extends Node
## Dev tool: THE ACCOUNT KEEPS WHAT IS HIS AND NOTHING MORE (src/meta: Acct, Cal, Chars, Quests, Season; the slots of Save).
##   XDG_DATA_HOME=<a folder of its own> run.sh 100 --headless -- --play --savetest --fixed --seed=1 --tool=meta_check --mc=doc
##   HOME=<a folder of its own> run.sh 100 --headless -- --bot --savetest --fixed --seed=1 --tool=meta_check --mc=fight        (these fight)
## IT WRITES THE ACCOUNT AND THE RUNS (--savetest): never without a home of its own (tools/check_all.sh gives it one).
##   --mc=doc     junk in every field of the document and in the file: what is damaged is lost, the rest stays, and everything that
##                reads the account goes on; two states of it merge the same in any order and however often
##   --mc=money   thousands of calls in any order beside a ledger of their own: every sum is what was said, nothing is paid twice, nothing
##                goes below zero; with no room on the disk a purchase is there whole or not at all
##   --mc=days    midnight, Monday and the season in every time zone; a clock that is set back, ahead and to and fro; which quests are
##                asked: the same all day and for everybody, others tomorrow
##   --mc=once    what is given once is given once: on two phones that do not see each other, with the clock four weeks ahead and back again,
##                in a season that is closed twice; a date that cannot be wins over nothing; the monthly gems pay every day that was sold;
##                every feat to its last step, with the skins; the price he was told is the price he pays
##   --mc=pages   the three pages under a finger: every way through them, what they give, choose and throw away; 닫기 and back lead to
##                where one came from; what waits to be taken is said on the home page and on the result
##   --mc=fight   (a bot) what the quests count is what happened in the fight, and the coins of a run are the sum of its stages
##   --mc=paid    (a bot) a run that was cut off at any moment around a win pays that stage once; a run that is over stays over
##   --mc=over    (a bot) a run that ends is over on the disk in that moment, and what it came to reaches the quests once, whenever the app
##                is killed: on the page that asks for an ad, while the ad plays, after it was broken off, after the last stage. A new run
##                never takes the place of one the cloud has brought; a card dealt before the first fight counts when that is won
##   --mc=slots   (a bot) three runs side by side; all places taken; replaced, dropped; the one run of 0.13; the autosave of one run
##                while the next is chosen
## Prints CHECK FAIL <what> (all of them with --mc-all) and at the end CHECK_SUM meta ok=.. fail=..

const STEP := 1.0 / 60.0

var _ok := 0
var _fail := 0
var _w: World
var _p: Player
var _d: Director
var _r := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _main() -> void:
	if not G.args.has("savetest"):
		print("CHECK FAIL needs --savetest and a home of its own")
		print("CHECK_SUM meta ok=0 fail=1")
		get_tree().quit()
		return
	_w = G.world
	_p = _w.player
	_d = _w.director
	_r.seed = int(G.args.get("seed", "1"))
	for part in String(G.args.get("mc", "doc,money,days,once,pages")).split(",", false):
		_fresh()
		await call("_mc_" + part)
	Cal.fake = []
	print("CHECK_SUM meta ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _yes(what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("mc-all"):
		print("CHECK %s %s" % ["ok" if good else "FAIL", what])


func _fresh() -> void:
	Acct.d = Acct._clean({})
	Cal.fake = []
	Cal.offset = 0.0
	Cal.sure = false
	Shop._day = -1


## A file cannot be written while a folder that is not empty stands where it is put together (what a full disk does, as Save sees it).
func _block(path: String, on: bool) -> void:
	var at := path + Save.TMP
	if on:
		DirAccess.make_dir_recursive_absolute(at)
		FileAccess.open(at + "/x", FileAccess.WRITE).store_string("x")
	else:
		DirAccess.remove_absolute(at + "/x")
		DirAccess.remove_absolute(at)


## The account as it lies on the disk.
func _disk() -> Dictionary:
	var cf := ConfigFile.new()
	cf.load(Save.PATH)
	var a: Variant = cf.get_value("acct", "a", {})
	return Acct._clean((a as Dictionary).get("doc", {}) if a is Dictionary else {})


func _coins_in(doc: Dictionary, cur: StringName = Acct.COIN) -> int:
	var n := 0
	for k: String in doc.w[String(cur)]:
		n += int(doc.w[String(cur)][k][0]) - int(doc.w[String(cur)][k][1])
	return n


# --- the document ---------------------------------------------------------------------------------------------------

func _junk() -> Variant:
	match _r.randi_range(0, 15):
		0: return null
		1: return -5
		2: return 9223372036854775807
		3: return -9223372036854775807
		4: return NAN
		5: return INF
		6: return -INF
		7: return 1.0e300
		8: return "abc"
		9: return ""
		10: return []
		11: return [1, 2, 3]
		12: return {}
		13: return {"x": [NAN, "y"], 3: 4, "z": {"q": null}}
		14: return true
	return Vector2(3.0, 4.0)


## A document as it is after weeks of play, on two phones.
func _full_doc() -> Dictionary:
	var day := Cal.today()
	return Acct._clean({
		"w": {"coin": {"phoneone": [9000, 3000], "phonetwo": [500, 100], "s1_f1": [150, 0], "c_pirate": [0, 3000]}, "gem": {"phoneone": [400, 100], "o_GPA.2": [300, 0]}},
		"chars": {"pirate": 1, "ninja": 1}, "orders": {"GPA.1": "gems_s"}, "done": {"stage_0": 1}, "ended": {"aa": day}, "paid": {"bb": [4, 90]},
		"stats": {"stage": {"phoneone": 70, "phonetwo": 9}, "kill": {"phoneone": 1500}}, "best": {"reach1": 22, "combo": 90},
		"day": {"n": day, "c": {"stage": 50}, "got": {}}, "week": {"n": Cal.week_of(day), "c": {"stage": 60}, "got": {"j_boxer": 1}},
		"season": {"n": Cal.season_of(day), "xp": 420, "paid": true, "got": {"f1": 1}}, "past": {"7": {"n": 7, "xp": 90, "paid": false, "got": {}}},
		"moon": {"buys": {"GPA.2": day - 4}, "took": {"GPA.2": 2}}, "noads": true, "job": "ninja", "job_at": 77,
	})


## Everything that reads the account, once. Returns "" or what was wrong with what it said.
func _look() -> String:
	var bad := ""
	for cur: StringName in [Acct.COIN, Acct.GEM]:
		if Acct.have(cur) < 0:
			bad += "%s %d  " % [cur, Acct.have(cur)]
	for q in Quests.daily() + Quests.weekly() + Quests.feats():
		if int(q.at) < 0 or int(q.at) > int(q.of) or String(q.text) == "":
			bad += "quest %s %d/%d  " % [q.id, q.at, q.of]
	if Quests.daily().size() != Quests.ASKED or Quests.weekly().size() != Quests.ASKED:
		bad += "not %d quests  " % Quests.ASKED
	if Quests.waiting() < 0 or Season.level() < 0 or Season.waiting() < 0:
		bad += "waiting  "
	for id in JobDB.playable():
		var at := Chars.quest_at(id)
		if int(at[0]) < 0 or int(at[0]) > int(at[1]):
			bad += "%s %s  " % [id, at]
	if not Chars.open(Chars.chosen()) or not Chars.chosen() in JobDB.playable():
		bad += "stands there as %s  " % Chars.chosen()
	Shop.offers()
	return bad


func _mc_doc() -> void:
	var full := _full_doc()
	_yes("a whole document is not changed by being looked through", full.hash() == Acct._clean(full).hash() and str(full) == str(Acct._clean(full)))
	_yes("nothing at all is a document", _same_kind(Acct._clean({}), full))
	# one field at a time: all the others stay
	var lost := 0
	var odd := ""
	for key: String in full:
		for i in 24:
			var hurt := full.duplicate(true)
			hurt[key] = _junk()
			var c := Acct._clean(hurt)
			for other: String in full:
				if other != key and str(c[other]) != str(full[other]) and not (key == "ended" and other == "paid"):
					lost += 1
			Acct.d = c
			odd = _look() if odd == "" else odd
	_yes("junk in one field costs no other (%d lost)" % lost, lost == 0)
	_yes("... and everything goes on (%s)" % odd, odd == "")
	# a level deeper, and everywhere at once
	odd = ""
	for i in 600:
		var hurt := full.duplicate(true)
		_spoil(hurt, 0.05 + 0.5 * _r.randf())
		var c := Acct._clean(hurt)
		if not _same_kind(c, full) or str(Acct._clean(c)) != str(c):
			odd = "not whole: %s" % str(c).left(200)
		Acct.d = c
		var said := _look()
		if said != "":
			odd = said
		Quests.note(&"kill", 5)
		Season.gain(3)
		Acct.give(Acct.COIN, 7)
		if odd != "":
			break
	_yes("600 documents damaged all over (%s)" % odd, odd == "")
	for v: Variant in [null, 5, "x", [], [1], NAN]:
		_yes("%s for a document" % str(v), _same_kind(Acct._clean(v), full))
	# ... from the file: the settings and the records beside it stay, and the other way round
	var n := 0
	for i in 40:
		var hurt := full.duplicate(true)
		_spoil(hurt, 0.4)
		var cf := ConfigFile.new()
		cf.set_value("file", "v", 2)
		cf.set_value("land1", "jobs", {"boxer": 17})
		cf.set_value("acct", "a", {"dev": "phoneone", "doc": hurt} if i % 4 > 0 else _junk())
		cf.set_value("end", "whole", true)
		cf.save(Save.PATH)
		var back := ConfigFile.new()
		back.load(Save.PATH)
		Save.acct_raw = Save._dict(back.get_value("acct", "a", {}))
		Acct._ready()
		n += 1 if _look() == "" and Acct.dev.length() == 8 else 0
	_yes("read from a damaged file and played on: %d of 40" % n, n == 40)
	# two phones
	var a := _full_doc()
	var bad := 0
	for i in 200:
		var x := _drift(a)
		var y := _drift(a)
		var z := _drift(y)
		var xy := Acct.merged(x, y)
		bad += 0 if _eq(xy, Acct.merged(y, x)) and _eq(Acct.merged(xy, y), xy) and _eq(Acct.merged(xy, z), Acct.merged(x, Acct.merged(y, z))) else 1
		for cur: StringName in [Acct.COIN, Acct.GEM]:       # (what each phone got and spent since they parted, on top of what both had)
			bad += 0 if _coins_in(xy, cur) == _coins_in(x, cur) + _coins_in(y, cur) - _coins_in(a, cur) else 1
	_yes("200 pairs of phones: in any order and however often, the same account (%d not)" % bad, bad == 0)
	bad = 0
	for i in 200:
		var hurt := _drift(a)
		_spoil(hurt, 0.3)
		var m := Acct.merged(a, hurt)
		bad += 0 if _same_kind(m, a) and (a.chars as Dictionary).keys().all(func(k: String) -> bool: return m.chars.has(k)) and _eq(m, Acct.merged(hurt, a)) else 1
	_yes("a damaged one from the cloud takes nothing away (%d did)" % bad, bad == 0)
	_yes("a run that is over is not paid any more after a merge", not (Acct.merged(a, Acct._clean({"ended": {"bb": 1}})).paid as Dictionary).has("bb"))


## The same account played on, on another phone.
func _drift(a: Dictionary) -> Dictionary:
	var x := a.duplicate(true)
	var was_d := Acct.d
	var was_dev := Acct.dev
	Acct.d = x
	Acct.dev = "ph%06d" % _r.randi_range(0, 999999)
	for i in _r.randi_range(0, 6):
		match _r.randi_range(0, 6):
			0: Acct.give(Acct.COIN, _r.randi_range(1, 500))
			1: Acct._count(Acct.COIN, 1, _r.randi_range(1, 50))
			2: Quests.note(&"stage", _r.randi_range(1, 9))
			3: x.chars[["mage", "axe", "medic"][_r.randi_range(0, 2)]] = 1
			4: Acct.raise_best("reach1", _r.randi_range(1, 50))
			5: Acct.mark_paid("run%d" % _r.randi_range(0, 3), _r.randi_range(1, 20), 30)
			6: Acct.d.ended["run%d" % _r.randi_range(0, 3)] = 20000
	for k: String in x.ended:
		x.paid.erase(k)
	x.job = ["ninja", "pirate", "knight"][_r.randi_range(0, 2)]
	x.job_at = 77 + _r.randi_range(0, 3)
	Acct.d = was_d
	Acct.dev = was_dev
	return x


func _spoil(v: Variant, chance: float) -> void:
	for k: Variant in (v as Dictionary).keys() if v is Dictionary else range((v as Array).size()):
		if _r.randf() < chance * 0.5:
			v[k] = _junk()
		elif v[k] is Dictionary or v[k] is Array:
			_spoil(v[k], chance)
	if v is Dictionary and _r.randf() < chance * 0.3:
		v[_junk()] = _junk()


## (the order in which a dictionary was filled is no difference)
func _eq(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and (a as Dictionary).keys().all(func(k: Variant) -> bool: return b.has(k) and _eq(a[k], b[k]))
	return typeof(a) == typeof(b) and a == b


## The first thing in which a run read from its file is not the one that was written ("" = none). A number goes through the text and may
## lose its last digit there.
func _unlike(a: Variant, b: Variant, path: String = "run") -> String:
	if a is Dictionary and b is Dictionary:
		for k: Variant in (a as Dictionary).keys() + (b as Dictionary).keys():
			if not a.has(k) or not b.has(k):
				return "%s.%s is only in one" % [path, k]
			var said := _unlike(a[k], b[k], "%s.%s" % [path, k])
			if said != "":
				return said
		return ""
	if a is Array and b is Array and a.size() == b.size():
		for i in (a as Array).size():
			var said := _unlike(a[i], b[i], "%s[%d]" % [path, i])
			if said != "":
				return said
		return ""
	if a is float and b is float:
		return "" if is_equal_approx(a, b) else "%s: %s, %s" % [path, a, b]
	return "" if typeof(a) == typeof(b) and a == b else "%s: %s, %s" % [path, a, b]


func _same_kind(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and b.keys().all(func(k: String) -> bool: return a.has(k) and typeof(a[k]) == typeof(b[k]))


# --- money ------------------------------------------------------------------------------------------------------------

func _mc_money() -> void:
	var skins: Array[StringName] = []
	for row in Skins.LIST:
		skins.append(row.id)
	var jobs := JobDB.playable()
	var bad := ""
	var paid := {}
	var done := {}
	Cal.fake = [1_798_500_000, 540]
	for turn in 6000:
		var was := {Acct.COIN: Acct.have(Acct.COIN), Acct.GEM: Acct.have(Acct.GEM)}
		var want := was.duplicate()
		var id: StringName = jobs[_r.randi_range(0, jobs.size() - 1)]
		var what := _r.randi_range(0, 12)
		match what:
			0:
				var n := _r.randi_range(-50, 200)
				Acct.give(Acct.COIN if turn % 3 else Acct.GEM, n)
				want[Acct.COIN if turn % 3 else Acct.GEM] += maxi(0, n)
			1:
				var n := _r.randi_range(-50, 4000)
				var got := [false]
				var took := Acct.buy(Acct.COIN, n, func() -> void: got[0] = true)
				if took != got[0] or took != (n >= 0 and n <= was[Acct.COIN]):
					bad = "buy %d of %d: %s" % [n, was[Acct.COIN], took]
				want[Acct.COIN] -= n if took else 0
			2:
				var had := Chars.open(id)
				var p := Chars.price(id)
				var can := Chars.can_buy(id)
				var took := Chars.buy(id)
				if took != can or (had and took) or Chars.open(id) != (had or took):
					bad = "the character %s" % id
				if took:
					want[p[0]] -= int(p[1])
			3:
				var had := Chars.open(id)
				var may := Chars.waiting(id)
				if Chars.claim(id) != may or (may and had) or (may and not Chars.open(id)) or Chars.claim(id):
					bad = "the quest of %s" % id
			4:
				var sk := skins[_r.randi_range(0, skins.size() - 1)]
				var had := Skins.owns(sk)
				var p := Shop.skin_price(sk)
				var took := Shop.buy_skin(sk)
				if took and (had or p.is_empty() or not Skins.owns(sk)):
					bad = "the skin %s" % sk
				if took:
					want[p.cur] -= int(p.n)
			5, 6:
				var day := what == 5
				for q in Quests.daily() if day else Quests.weekly():
					var pay := Quests.claim(&"day" if day else &"week", q.id)
					var key := "%s %d %s" % ["day" if day else "week", int((Quests.day() if day else Quests.week()).n), q.id]
					if pay.is_empty() == (q.done and not q.got) or (not pay.is_empty() and paid.has(key)):
						bad = "%s: %s" % [key, pay]
					if not pay.is_empty():
						paid[key] = true
						want[Acct.COIN] += int(pay.coin)
						want[Acct.GEM] += int(pay.gem)
			7:
				for f in Quests.feats():
					var pay := Quests.claim_feat(f.id)
					var key := "%s %d" % [f.id, f.step]
					if pay.is_empty() == f.done or (not pay.is_empty() and done.has(key)):
						bad = "the feat %s: %s" % [key, pay]
					if not pay.is_empty():
						done[key] = true
						want[Acct.GEM] += int(pay.gem)
			8:
				var lv := _r.randi_range(-1, Season.LEVELS + 2)
				var on_paid := turn % 2 == 0
				var may := Season.ready(lv, on_paid)
				var r := Season.reward(lv, on_paid, Season.number()) if may else {}
				var skin := r.has("skin") and not Skins.owns(r.skin)
				if Season.claim(lv, on_paid) != may or Season.claim(lv, on_paid):
					bad = "the season's %d" % lv
				if may and not skin:
					want[r.cur] += int(r.n)
			9:
				Quests.note([&"stage", &"kill", &"boss", &"clean", &"fast", &"low", &"prism", &"run"][_r.randi_range(0, 7)], _r.randi_range(-3, 40))
			10:
				var info := {"land": 1, "stage": _r.randi_range(1, 50), "job": id, "boss": false, "time": 30.0, "hurt": 1, "hp": 0.9, "kills": 4, "combo": 3, "best": 20, "rid": "r%d" % _r.randi_range(0, 30)}
				var again := int(info.stage) <= int(Acct.run_paid(info.rid)[0])
				var n := Quests.stage_won(info)
				if (n == 0) != again or (not again and n != Quests.coins_for(1, info.stage, int(info.stage) >= 20)):
					bad = "stage %d paid %d" % [info.stage, n]
				want[Acct.COIN] += n
			11:
				Season.gain(_r.randi_range(-20, 60))
			12:
				Cal.fake[0] = int(Cal.fake[0]) + _r.randi_range(-90000, 100000)       # (days go by, forwards and backwards)
				Quests.day()
				Quests.week()
				want = {Acct.COIN: Acct.have(Acct.COIN), Acct.GEM: Acct.have(Acct.GEM)}          # (a season that ends gives out what it still owed)
		for cur: StringName in [Acct.COIN, Acct.GEM]:
			if Acct.have(cur) != int(want[cur]) or Acct.have(cur) < 0 or Acct.have(cur) != _coins_in(Acct.d, cur):
				bad = "call %d: %s was %d, is %d, should be %d" % [what, cur, was[cur], Acct.have(cur), want[cur]]
		if bad != "":
			break
	_yes("6,000 calls in any order: every sum is right, nothing twice, nothing below zero (%s)" % bad, bad == "")
	_yes("... and there was something to take: %d of the day and week, %d feats, %d characters" % [paid.size(), done.size(), Chars.owned() - 4], paid.size() > 5 and done.size() > 5 and Chars.owned() > 6)
	# two phones that spent the same coins: nothing below zero is shown, and it is paid back
	_fresh()
	Acct.d.w.coin = {"phoneone": [100, 90], "phonetwo": [0, 90]}
	_yes("spent on two phones: %d" % Acct.have(Acct.COIN), Acct.have(Acct.COIN) == 0 and not Acct.buy(Acct.COIN, 1, func() -> void: pass))
	Acct.give(Acct.COIN, 100)
	_yes("... and earned back: %d" % Acct.have(Acct.COIN), Acct.have(Acct.COIN) == 20)
	_full_disk()


func _full_disk() -> void:
	_fresh()
	Acct.give(Acct.COIN, 5000)
	Acct.give(Acct.GEM, 1000)
	_yes("there is room: it is written", Save.write() and _coins_in(_disk()) == 5000)
	_block(Save.PATH, true)
	_yes("no room: he gets the character", Chars.buy(&"archer") and Chars.open(&"archer") and Acct.coins() == 2000)
	_yes("... Save knows that it is not on the disk", not Save.stored)
	var on := _disk()
	_yes("... where he still has all his coins and not the character", _coins_in(on) == 5000 and not on.chars.has("archer"))
	Chars.choose(&"archer")
	_yes("... he can play him", Chars.chosen() == &"archer")
	_yes("... and cannot spend the coins twice", not Chars.buy(&"pirate") and Acct.coins() == 2000)
	_yes("... a prism character for gems", Chars.buy(&"chain") and Acct.gems() == 100 and _coins_in(_disk(), Acct.GEM) == 1000)
	G.ui.open_title()
	_yes("... and the home page says so, with no run beside it: \"%s\"" % G.ui.screen._note, G.ui.screen._note == Ui.NO_ROOM and not Save.has_run())
	_block(Save.PATH, false)
	G.ui.open_title()
	_yes("... and tries again: nothing to say any more", G.ui.screen._note != Ui.NO_ROOM)
	Save.flush()
	on = _disk()
	_yes("room again: both are there, with what they cost", Save.stored and _coins_in(on) == 2000 and _coins_in(on, Acct.GEM) == 100 and on.chars.has("archer") and on.chars.has("chain"))
	_yes("... and he stands there", on.job == "archer")


# --- days -------------------------------------------------------------------------------------------------------------

func _at(y: int, m: int, day: int, h: int, mi: int, s: int, east: int) -> void:
	Cal.fake = [int(Time.get_unix_time_from_datetime_dict({"year": y, "month": m, "day": day, "hour": h, "minute": mi, "second": s})) - east * 60, east]


func _mc_days() -> void:
	var bad := ""
	_at(2026, 12, 28, 0, 0, 0, 0)
	_yes("the first season begins on Monday 2026-12-28 (day %d)" % Cal.today(), Cal.today() == Cal.SEASON_ONE and posmod(Cal.SEASON_ONE + 3, 7) == 0)
	for east: int in [-720, -480, -210, 0, 60, 330, 345, 540, 840]:
		var z := "%+d min" % east
		_at(2027, 3, 9, 23, 59, 59, east)
		var d := Cal.today()
		_yes("%s: a second before midnight there is 1 s left" % z, Cal.left_day() == 1)
		Cal.fake[0] += 1
		_yes("%s: midnight is a new day, with 24 hours" % z, Cal.today() == d + 1 and Cal.left_day() == Cal.DAY)
		_at(2027, 3, 14, 23, 59, 59, east)                       # (a Sunday)
		var w := Cal.week_of(Cal.today())
		_yes("%s: Sunday night" % z, Cal.left_week(Cal.today()) == 1)
		Cal.fake[0] += 1
		_yes("%s: Monday is a new week, with 7 days" % z, Cal.week_of(Cal.today()) == w + 1 and Cal.left_week(Cal.today()) == 7 * Cal.DAY)
		_at(2027, 1, 24, 23, 59, 59, east)
		var one := Cal.season_of(Cal.today())
		_yes("%s: the last second of season 1" % z, one == 1 and Cal.left_season(Cal.today()) == 1)
		Cal.fake[0] += 1
		_yes("%s: season 2, with 28 days" % z, Cal.season_of(Cal.today()) == 2 and Cal.left_season(Cal.today()) == 28 * Cal.DAY)
	_at(2001, 1, 1, 12, 0, 0, 0)
	_yes("a phone that stands in 2001 is in season 1", Cal.season_of(Cal.today()) == 1)
	# which quests are asked
	var asked := {}
	var before := ""
	for i in 420:
		_at(2027, 1, 1, 0, 0, 0, 540)
		Cal.fake[0] += i * Cal.DAY
		_fresh_day()
		var now := _names(Quests.daily())
		for h in [0, 5, 13, 23]:
			_at(2027, 1, 1, h, 59, 59, [-600, 0, 540, 780][i % 4])
			Cal.fake[0] += i * Cal.DAY
			_fresh_day()
			if _names(Quests.daily()) != now:
				bad = "day %d at %d:59 it is %s, was %s" % [i, h, _names(Quests.daily()), now]
		if now == before or Quests.daily().size() != 3:
			bad = "day %d asks %s again" % [i, now]
		before = now
		for q in Quests.daily():
			asked[q.id] = int(asked.get(q.id, 0)) + 1
	_yes("420 days: the same all day and in every time zone, others the next day (%s)" % bad, bad == "")
	_yes("... each comes about as often: %s" % str(asked), asked.size() == Quests.DAILY.size() and asked.values().min() * 2 > asked.values().max())
	bad = ""
	before = ""
	asked = {}
	for i in 120:
		_at(2027, 1, 4, 0, 0, 0, 540)
		Cal.fake[0] += i * 7 * Cal.DAY
		_fresh_day()
		var now := _names(Quests.weekly())
		Cal.fake[0] += 7 * Cal.DAY - 1
		_fresh_day()
		if _names(Quests.weekly()) != now or now == before:
			bad = "week %d: %s, before %s, on Sunday %s" % [i, now, before, _names(Quests.weekly())]
		before = now
		for q in Quests.weekly():
			asked[q.id] = int(asked.get(q.id, 0)) + 1
	_yes("120 weeks: the same all week, others the next (%s); %s" % [bad, str(asked)], bad == "" and asked.size() == Quests.WEEKLY.size())
	_clocks()


func _fresh_day() -> void:
	Acct.d.day = {"n": 0, "c": {}, "got": {}}
	Acct.d.week = {"n": 0, "c": {}, "got": {}}


func _names(list: Array[Dictionary]) -> String:
	var out := list.map(func(q: Dictionary) -> String: return q.id)
	out.sort()
	return " ".join(out)


func _do_all() -> int:
	for ev: StringName in [&"stage", &"kill", &"boss", &"clean", &"fast", &"prism", &"run"]:
		Quests.note(ev, 2000)
	var n := 0
	for q in Quests.daily():
		n += 0 if Quests.claim(&"day", q.id).is_empty() else 1
	return n


func _clocks() -> void:
	_fresh()
	_at(2027, 3, 9, 12, 0, 0, 540)
	var d := Cal.today()
	_yes("the day's three are taken", _do_all() == 3 and _do_all() == 0)
	for back: int in [1, 5, 400]:
		Cal.fake[0] -= back * Cal.DAY
		_yes("the clock %d days back: it is still that day (%d) and there is nothing to take" % [back, Quests.day().n], int(Quests.day().n) == d and _do_all() == 0)
		_yes("... and the page counts down to the end of it", Cal.left_day(int(Quests.day().n)) > 0)
		Cal.fake[0] += back * Cal.DAY
	Cal.fake[0] += Cal.DAY
	_yes("the next day there are three again", _do_all() == 3)
	Cal.fake[0] -= Cal.DAY
	_yes("... and set back to the day before: nothing", _do_all() == 0)
	# to and fro, a thousand times: no day pays twice
	var paid := {}
	var bad := ""
	for i in 1000:
		Cal.fake = [int(Cal.fake[0]) + _r.randi_range(-3 * Cal.DAY, 3 * Cal.DAY), _r.randi_range(-48, 56) * 15]
		var n := _do_all()
		var day := int(Quests.day().n)
		if n > 0 and (n != 3 or paid.has(day)):
			bad = "day %d paid %d" % [day, n]
		if n > 0:
			paid[day] = true
	_yes("the clock to and fro a thousand times: no day pays twice (%s)" % bad, bad == "" and paid.size() > 3)
	# the server's word
	_fresh()
	_at(2031, 1, 1, 12, 0, 0, 540)
	_do_all()
	var far := int(Quests.day().n)
	Cal.heard(float(Cal.now() - 1000 * Cal.DAY))
	_yes("the phone stood four years ahead, the server says so: the true day (%d, was %d)" % [Quests.day().n, far], int(Quests.day().n) == far - 1000 and _do_all() == 3)
	Cal.fake[0] += 300 * Cal.DAY
	Cal.heard(float(Cal.now() - 300 * Cal.DAY))
	_yes("the phone's clock is set, the server's word holds", int(Quests.day().n) == far - 1000 and _do_all() == 0)
	# from Seoul to Honolulu: the calendar goes back a day
	_fresh()
	_at(2027, 5, 5, 9, 0, 0, 540)
	Cal.heard(float(Cal.now()))
	_do_all()
	Cal.fake[1] = -600
	_yes("a journey that goes back a day does not open it twice, with the server's word", _do_all() == 0)
	# the season ends while he was away
	_fresh()
	_at(2027, 1, 20, 12, 0, 0, 540)
	Season.gain(Season.LEVEL_XP * 7)
	var lv := Season.level()
	var owed := {Acct.COIN: 0, Acct.GEM: 0}
	for n in range(1, lv + 1):
		var r := Season.reward(n, false, 1)
		if r.has("cur"):
			owed[r.cur] += int(r.n)
	Season.claim(1, false)
	Cal.fake[0] += 30 * Cal.DAY
	_yes("season 2 begins at nothing", Season.number() == 2 and Season.level() < lv and Season.waiting() == 0)
	_yes("... and what season 1 still owed is there: %d coins, %d gems" % [Acct.coins(), Acct.gems()], Acct.coins() == owed[Acct.COIN] and Acct.gems() == owed[Acct.GEM])
	# (nothing but the season is asked here, as on its page: it has to remember the day by itself, or a clock that was wrong for a
	# while would throw him back into season 1 with an empty record, and the pass he has bought would be gone)
	Season.now()
	Acct.d.season.paid = true
	Cal.fake[0] -= 30 * Cal.DAY
	Season.now()
	_yes("... once, also when the clock goes back (season %d)" % Season.number(), Season.number() == 2 and Acct.coins() == owed[Acct.COIN])
	_yes("... and the pass he has bought is still his", bool(Acct.d.season.paid))
	# "오늘", "어제"
	_at(2027, 5, 5, 0, 10, 0, 540)
	var t := Cal.now()
	_yes("a run left before midnight: %s; earlier today: %s; long ago: %s; to come: %s" % [Cal.ago(t - 1200), Cal.ago(t - 300), Cal.ago(t - 3 * Cal.DAY), Cal.ago(t + 999)],
		Cal.ago(t - 1200) == "어제 23:50" and Cal.ago(t - 300) == "오늘 00:05" and Cal.ago(t - 3 * Cal.DAY) == "3일 전" and Cal.ago(t + 999) == "방금")


# --- once -------------------------------------------------------------------------------------------------------------------

## Everything that can be taken today, taken. Returns what the wallet holds then.
func _take_all() -> Array:
	for q in Quests.daily():
		Quests.claim(&"day", q.id)
	for q in Quests.weekly():
		Quests.claim(&"week", q.id)
	for id: StringName in Chars.QUEST:
		Chars.claim(id)
	for i in 5:
		for f in Quests.feats():
			Quests.claim_feat(f.id)
	Season.claim_all()
	Iap.take_moon()
	Ads.take_double("a_run", 412)
	return [_coins_in(Acct.d), _coins_in(Acct.d, Acct.GEM)]


## A day on which there is much to be taken.
func _rich_day() -> void:
	for ev: StringName in [&"stage", &"kill", &"boss", &"clean", &"fast", &"prism", &"run"]:
		Quests.note(ev, 200000)
	for id in ["knight", "gunner", "boxer", "chain"]:
		Quests.week().got[Quests.JOB_MARK + id] = 1
	Acct.raise_best("reach1", 50)
	Acct.raise_best("reach2", 50)
	Season.gain(Season.LEVEL_XP * 12)
	Iap.grant("moon", "GPA.moon")
	Iap.grant("season", "GPA.pass")


## The app is started anew: what is in memory is gone, and nobody has said yet what day it is.
func _anew() -> void:
	Acct.d = _disk()
	Cal.sure = false
	Cal.offset = 0.0


func _mc_once() -> void:
	Skins.unpack({}, {})
	_once_phones()
	_once_clock()
	_once_ahead()
	_once_moon()
	_once_feats()
	_once_fold()
	await _once_asked()
	Skins.unpack({}, {})


func _once_phones() -> void:
	_at(2027, 1, 20, 12, 0, 0, 540)
	_rich_day()
	var base := Acct.d.duplicate(true)
	var had := [_coins_in(base), _coins_in(base, Acct.GEM)]
	var one := _take_all()
	var a := Acct.d
	_yes("there is much to be taken: %d coins, %d gems" % [one[0] - had[0], one[1] - had[1]], one[0] - had[0] > 9000 and one[1] - had[1] > 2500)
	_yes("... and nothing is left then", _take_all() == one and Quests.waiting() == 0 and Season.waiting() == 0 and Iap.moon_due() == 0)
	# (the second phone has not heard of it, nor has it the skins)
	Skins.unpack({}, {})
	Acct.d = base.duplicate(true)
	Acct.dev = "phonetwo"
	var two := _take_all()
	Acct.take_in(a)
	_yes("both phones took all of it before they heard of each other: %s, once it is %s" % [[_coins_in(Acct.d), _coins_in(Acct.d, Acct.GEM)], one], two == one and [_coins_in(Acct.d), _coins_in(Acct.d, Acct.GEM)] == one)
	# bought on both
	_fresh()
	_at(2027, 1, 20, 12, 0, 0, 540)
	Skins.unpack({}, {})
	Acct.give(Acct.COIN, 9000)
	Acct.give(Acct.GEM, 2000)
	base = Acct.d.duplicate(true)
	var skin: StringName = Shop.offers()[0]
	var sides: Array[Dictionary] = []
	for dev: String in ["phoneone", "phonetwo"]:
		Acct.d = base.duplicate(true)
		Acct.dev = dev
		Skins.unpack({}, {})
		Chars.buy(&"archer")
		Chars.buy(JobDB.playable().filter(func(id: StringName) -> bool: return JobDB.rarity(id) == Rarity.PRISM)[0])
		Shop.buy_skin(skin)
		sides.append(Acct.d)
	var m := Acct.merged(sides[0], sides[1])
	_yes("two characters and a skin bought on both phones are paid for once: %d coins, %d gems" % [_coins_in(m), _coins_in(m, Acct.GEM)],
		_coins_in(sides[0]) < 9000 and _coins_in(m) == _coins_in(sides[0]) and _coins_in(m, Acct.GEM) == _coins_in(sides[0], Acct.GEM) and m.chars.size() == 2)
	# the same order handed out on both, and an ad seen on each
	for i in 2:
		Acct.d = base.duplicate(true)
		Acct.dev = ["phoneone", "phonetwo"][i]
		Iap.grant("gem_450", "GPA.7")
		Ads.take_gift()
		Ads.take_gift()
		sides[i] = Acct.d
	Acct.d = Acct.merged(sides[0], sides[1])
	_yes("an order both phones found is paid once: %d gems" % Acct.gems(), Acct.gems() == 2450)
	_yes("two gifts seen on each are four, and then there is none left today: %d coins" % Acct.coins(), Acct.coins() == 9000 + 4 * Ads.GIFT_COINS and Ads.gifts_left() == 0)


## The clock stands a season ahead, and is right again.
func _once_clock() -> void:
	for told: bool in [false, true]:
		_fresh()
		_at(2027, 1, 20, 12, 0, 0, 540)
		Skins.unpack({}, {})
		Season.gain(2500)
		Iap.grant("season", "GPA.pass")
		Season.claim(3, true)
		Save.write()
		var sums: Array = []
		var bad := ""
		for i in 4:
			_anew()
			Cal.fake[0] += 28 * Cal.DAY
			if told:
				Cal.heard(Cal.fake[0])                # (he moves it while the app is in the back: what the server said is wrong from then on)
			if Season.number() != 2 or Season.level() != i or Season.paid():
				bad += "ahead: season %d level %d paid %s  " % [Season.number(), Season.level(), Season.paid()]
			Season.gain(100)
			Save.write()
			_anew()
			Cal.fake[0] -= 28 * Cal.DAY
			Cal.heard(Cal.fake[0])
			if Season.number() != 1 or int(Season.now().xp) != 2500 or not Season.paid() or Season.waiting() != 0 or Iap.has("season") != true:
				bad += "back: season %d xp %d paid %s waiting %d  " % [Season.number(), Season.now().xp, Season.paid(), Season.waiting()]
			sums.append([_coins_in(Acct.d), _coins_in(Acct.d, Acct.GEM)])
			Save.write()
		_yes("four weeks ahead and back, four times: the season is as he left it (%s)" % bad, bad == "")
		_yes("... and what it owed came in once: %s" % str(sums), sums[0] == sums[3] and int(sums[0][0]) > 5000)
		_anew()
		Cal.fake[0] += 28 * Cal.DAY
		_yes("when that season comes, what he played for then is there: %d" % int(Season.now().xp), Season.number() == 2 and int(Season.now().xp) == 400)
	# day by day into the future, and the days come: each is paid once
	_fresh()
	_at(2027, 1, 20, 12, 0, 0, 540)
	Save.write()
	for i in 10:
		for k in Ads.GIFTS:
			Ads.take_gift()
		_do_all()
		Cal.fake[0] += Cal.DAY
	var ten := Acct.coins()
	Cal.fake[0] -= 10 * Cal.DAY
	Cal.heard(Cal.fake[0])
	var n := 0
	for i in 10:
		n += _do_all() + Ads.take_gift()
		Cal.fake[0] += Cal.DAY
	_yes("ten days taken ahead of time are not paid again when they come (%d coins, had %d)" % [Acct.coins(), ten], n == 0 and ten > 0 and Acct.coins() == ten)
	_yes("... the eleventh is", _do_all() == 3 and Ads.gifts_left() == Ads.GIFTS)


## A date weeks ahead has reached the cloud. It must win over nothing.
func _once_ahead() -> void:
	_fresh()
	_at(2027, 1, 20, 12, 0, 0, 540)
	var base := Acct.d.duplicate(true)
	Cal.fake[0] += 90 * Cal.DAY
	Quests.note(&"stage", 1)
	Season.gain(10)
	Acct.end_run("a_far_run")
	Iap.grant("moon", "GPA.far")
	var cloud := Acct.d.duplicate(true)
	Cal.fake[0] -= 90 * Cal.DAY
	Cal.heard(Cal.fake[0])
	Acct.d = base
	var bad := ""
	for i in 3:
		Quests.note(&"stage", 20)
		Season.gain(500)
		Acct.end_run("a_run_%d" % i)
		if i == 1:
			Iap.grant("season", "GPA.p")
		Acct.take_in(cloud)
		cloud = Acct.d.duplicate(true)
		if int(Quests.day().c.stage) != 20 * (i + 1) or int(Quests.week().c.stage) != 20 * (i + 1) or int(Season.now().xp) != 500 * (i + 1) or Season.paid() != (i > 0):
			bad = "round %d: %s %s xp %d paid %s" % [i, Quests.day().c, Quests.week().c, Season.now().xp, Season.paid()]
	_yes("a day three months ahead in the cloud takes nothing from today, this week and this season (%s)" % bad, bad == "")
	_yes("... no run that is over is forgotten for it", ["a_run_0", "a_run_1", "a_run_2", "a_far_run"].all(Acct.run_ended))
	_yes("... and gems bought on such a day begin today: %d days, %d due" % [Iap.moon_left(), Iap.moon_due()], Iap.moon_left() == Iap.MOON_DAYS and Iap.moon_due() == 1)
	_yes("... what was played for then waits for its time", int(Acct.d.past.get(str(Cal.season_of(Cal.today() + 90)), {}).get("xp", 0)) == 10)


func _once_moon() -> void:
	# his month is over with some days left there; he takes them and buys the next at once
	_fresh()
	_at(2027, 3, 1, 12, 0, 0, 540)
	Iap.grant("moon", "m1")
	for i in 25:
		Iap.take_moon()
		Cal.fake[0] += Cal.DAY
	Cal.fake[0] += 8 * Cal.DAY
	_yes("the five days he missed lie there", Iap.take_moon() == 5 * Iap.MOON_DAY and Iap.moon_left() == 0)
	Iap.grant("moon", "m2")
	_yes("bought again on that day: it begins that day (%d due)" % Iap.moon_due(), Iap.moon_due() == 1)
	_yes("... and pays all its days", _moon_days(40) == Iap.MOON_DAYS)
	# the clock stood 90 days ahead once
	_fresh()
	_at(2027, 3, 1, 12, 0, 0, 540)
	Iap.grant("moon", "m1")
	Cal.fake[0] += 90 * Cal.DAY
	Iap.take_moon()
	Cal.fake[0] -= 90 * Cal.DAY
	Cal.heard(Cal.fake[0])
	_yes("taken with the clock 90 days ahead: nothing more of that month", _moon_days(31) == 0)
	Iap.grant("moon", "m2")
	_yes("... the month he buys after it pays all its days", _moon_days(40) == Iap.MOON_DAYS)
	_yes("... in all what was sold: %d gems" % Acct.gems(), Acct.gems() == 2 * (Iap.MOON_NOW + Iap.MOON_DAY * Iap.MOON_DAYS))


## So many days go by, each with a look at the shop. Returns for how many of them the monthly gems paid.
func _moon_days(n: int) -> int:
	var gems := 0
	for i in n:
		gems += Iap.take_moon()
		Cal.fake[0] += Cal.DAY
		Cal.heard(Cal.fake[0])
	return gems / Iap.MOON_DAY


## Every feat to its last step. The skins that are to be had nowhere else come with the step they stand at, not worn, and stay.
func _once_feats() -> void:
	_fresh()
	Skins.unpack({}, {})
	_at(2027, 3, 9, 12, 0, 0, 540)
	_rich_day()
	Acct.d.w.gem = {}
	for id in JobDB.playable():
		Acct.d.chars[String(id)] = 1
	var bad := ""
	var steps := 0
	var skins := {}
	for turn in 6:
		for f in Quests.feats():
			var row: Dictionary = Quests.FEATS.filter(func(r: Dictionary) -> bool: return r.id == f.id)[0]
			var skin: StringName = row.skin[1] if not f.over and row.has("skin") and int(row.skin[0]) == int(f.step) else &""
			var had := skin != &"" and Skins.owns(skin)
			var pay := Quests.claim_feat(f.id)
			if pay.is_empty() != bool(f.over) or StringName(pay.get("skin", &"")) != skin or had or (skin != &"" and not Skins.owns(skin)):
				bad += "%s step %d: %s  " % [f.id, f.step, pay]
			steps += 0 if pay.is_empty() else 1
			if skin != &"":
				skins[skin] = f.id
	var all := 0
	var gems := 0
	for f in Quests.FEATS:
		all += (f.steps as Array).size()
		for n: int in f.gem:
			gems += n
	_yes("every step of every feat pays once: %d, %d gems (%s)" % [steps, Acct.gems(), bad], bad == "" and steps == all and Acct.gems() == gems)
	var quest := Skins.LIST.filter(func(r: Dictionary) -> bool: return r.from == &"quest").map(func(r: Dictionary) -> StringName: return r.id)
	_yes("the skins that only a quest gives: %d, each by one feat" % quest.size(), quest.size() == skins.size() and quest.all(func(id: StringName) -> bool: return skins.has(id) and Quests.skin_feat(id) != ""))
	_yes("... none is put on him without being asked", range(Skins.SLOTS).all(func(s: int) -> bool: return Skins.worn(s) == &""))
	var cf := ConfigFile.new()
	cf.load(Save.PATH)
	_yes("... and they are on the disk", quest.all(func(id: StringName) -> bool: return (cf.get_value("skins", "owned", {}) as Dictionary).has(String(id))))


## Two years of play: the document stays small, the sums stay right, and a phone that comes back with old rows brings nothing twice.
func _once_fold() -> void:
	_fresh()
	_at(2027, 1, 4, 12, 0, 0, 540)
	Cal.heard(Cal.fake[0])
	var coins := 0
	var old := {}
	var most := 0
	var then := 0
	for i in 730:
		for ev: StringName in [&"stage", &"kill", &"boss", &"clean", &"fast", &"prism", &"run"]:
			Quests.note(ev, 2000)
		for q in Quests.daily():
			coins += int(Quests.claim(&"day", q.id).get("coin", 0))
		for q in Quests.weekly():
			coins += int(Quests.claim(&"week", q.id).get("coin", 0))
		coins += Ads.take_gift() + Ads.take_gift() + Ads.take_gift()
		for n in 4:
			coins += Quests.stage_won({"land": 1, "stage": 20, "job": "knight", "boss": false, "time": 30.0, "hurt": 1, "hp": 0.9, "kills": 4, "combo": 3, "best": 50, "rid": "%016x" % (i * 4 + n)})
			Acct.end_run("%016x" % (i * 4 + n))
		if i == 100:
			old = Acct.d.duplicate(true)
		Cal.fake[0] += Cal.DAY
		Cal.heard(Cal.fake[0])
		Season.roll()
		then = _coins_in(Acct.d)
		Acct.fold()
		if _coins_in(Acct.d) != then:
			break
		most = maxi(most, JSON.stringify(Acct.d).length())
	_yes("folding the old rows changes no sum", _coins_in(Acct.d) == then)
	_yes("two years of play: the account is never longer than %d bytes" % most, most < 60000)
	var had := _coins_in(Acct.d)
	Acct.take_in(old)
	_yes("a phone comes back with the rows of long ago: %d, was %d" % [_coins_in(Acct.d), had], _coins_in(Acct.d) == had)
	Acct.take_in(old)
	_yes("... a second time too", _coins_in(Acct.d) == had)


## He says yes, and in that moment the day is over.
func _once_asked() -> void:
	_fresh()
	Skins.unpack({}, {})
	_at(2027, 3, 9, 23, 59, 30, 540)
	Acct.give(Acct.COIN, 50000)
	Acct.give(Acct.GEM, 5000)
	G.ui.go_title()
	G.ui.open_page(&"shop", {"tab": &"offers"})
	await _wait(0.6)
	var id: StringName = Shop.offers()[0]
	var p := Shop.skin_price(id)
	G.ui.screen.call(&"_skin", id)
	await _wait(0.4)
	Cal.fake[0] += 60
	G.ui._top().call(&"_answer", true)
	await _wait(1.4)
	_yes("the price he was told is over: nothing is taken, nothing given", not Skins.owns(id) and Acct.have(p.cur) == (50000 if p.cur == Acct.COIN else 5000))
	var told: bool = G.ui._top() is BuySheet and String(G.ui._top()._a.title) == "값이 바뀌었습니다"
	if told:
		G.ui._top().call(&"_answer", false)
		await _wait(0.4)
	_yes("... he is told so, and the page shows the new day's offers", told and not G.ui._top() is BuySheet and G.ui.screen._cards.any(func(c: Dictionary) -> bool: return c.id == Shop.offers()[0]))
	# the pass, paid for in the last minute of a season
	_fresh()
	_at(2027, 1, 24, 23, 59, 30, 540)
	Season.gain(2500)
	G.ui.open_page(&"season")
	await _wait(0.5)
	G.ui.screen.call(&"_pay")
	await _wait(0.4)
	Cal.fake[0] += 45
	G.ui._top().call(&"_end", true)
	await _wait(0.4)
	var skins := range(1, 26).filter(func(lv: int) -> bool: return Season.PAID_SKIN.has(lv)).all(func(lv: int) -> bool: return Skins.owns(Season.reward(lv, true, 1).skin))
	_yes("a pass bought in the last minute of season 1 gives what the page promised (%d coins)" % Acct.coins(), Season.number() == 2 and Acct.d.passes.values() == [1] and Acct.coins() > 5000 and skins)
	_yes("... and season 2 has none, and can be bought", not Season.paid() and not Iap.has("season") and String(G.ui.screen._title) == "시즌 2")
	# another account with as many skins
	_fresh()
	Skins.unpack({"face_mustache": true}, {})
	id = Shop.offers()[0]
	Skins.unpack({String(id): true}, {})
	_yes("logged in to an account that owns what was on offer: it is not offered", not id in Shop.offers())
	G.ui.go_title()


# --- the pages -----------------------------------------------------------------------------------------------------------

func _wait(sec: float = 0.3) -> void:
	var to := G.rt + sec
	while G.rt < to:
		await get_tree().process_frame


func _tap(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = at
		e.pressed = down
		G.ui._input(e)
		for i in 3:
			await get_tree().process_frame
	await _wait(0.3)


func _press(id: StringName) -> void:
	for b: UiKit.Btn in G.ui._top().buttons:
		if b.id == id:
			await _tap(b.rect.get_center())
			return
	_yes("there is a button %s" % id, false)


func _btn(id: StringName) -> UiKit.Btn:
	for b: UiKit.Btn in G.ui._top().buttons:
		if b.id == id and b.shown:
			return b
	return null


func _is(path: String) -> bool:
	return G.ui.screen != null and String((G.ui.screen.get_script() as Script).resource_path).ends_with(path)


## Every button of the page on top is on the canvas, clear of the others, and no smaller to the finger than TOUCH.
func _sound_page(what: String) -> void:
	var s: UiScreen = G.ui._top()
	var bad := ""
	var on := s.buttons.filter(func(b: UiKit.Btn) -> bool: return b.shown)
	for b: UiKit.Btn in on:
		if not Rect2(Vector2.ZERO, s.canvas()).encloses(b.rect):
			bad += "%s is off the canvas  " % b.id
		for v: Vector2 in [Vector2(UiKit.TOUCH * 0.5 - 1.0, 0.0), Vector2(0.0, UiKit.TOUCH * 0.5 - 1.0)]:
			if not b.hit(b.rect.get_center() + v) or not b.hit(b.rect.get_center() - v):
				bad += "%s is small  " % b.id
		for o: UiKit.Btn in on:
			if o != b and o.rect.intersects(b.rect):
				bad += "%s lies on %s  " % [b.id, o.id]
	_yes("%s: its buttons (%s)" % [what, bad], bad == "")


func _a_run(job: String, stage: int, ago: int) -> Dictionary:
	return {"v": Save.RUN_VERSION, "job": job, "land": 1, "from": 1, "stage": stage, "hp": 0.5, "time": 100.0, "at": Cal.now() - ago, "picks": ["job:" + job], "pick_stage": [1], "hand": [], "picked": true, "rid": "r_" + job}


func _mc_pages() -> void:
	G.ui.go_title()
	_fresh()
	# 직업
	G.ui.open_page(&"jobs")
	await _wait(1.2)
	_sound_page("jobs")
	var pg: UiScreen = G.ui.screen
	await _tap(Vector2(pg._col.x, pg._list.position.y) + pg._tile(1).get_center())
	_yes("jobs: a touch on a tile opens that job", pg._page == 1)
	_sound_page("a job that is his")
	G.ui.on_back()
	await _wait()
	_yes("jobs: back goes to the list", _is("jobs_page.gd") and pg._page < 0)
	await _tap(Vector2(pg._col.x, pg._list.position.y) + pg._tile(1).get_center())
	var id: StringName = pg._ids[1]
	await _press(&"act")
	_yes("jobs: 이 직업으로 하기 takes %s and is back home, where he stands" % id, Chars.chosen() == id and _is("title_screen.gd") and _p.job.id == id)
	G.ui.open_page(&"jobs", {"id": "archer"})
	await _wait()
	_sound_page("a job for coins")
	await _press(&"act")
	_yes("archer without coins: he is told how many are missing", not Chars.open(&"archer") and G.ui.screen.over is BuySheet and String((G.ui.screen.over as BuySheet)._a.title).ends_with("3,000개가 모자랍니다"))
	_sound_page("too few coins")
	await _press(&"yes")
	_yes("... and led to the quests", _is("quests_page.gd"))
	G.ui.on_back()
	await _wait()
	_yes("... from there back is the job again", _is("jobs_page.gd") and G.ui.screen._ids[G.ui.screen._page] == &"archer")
	Acct.give(Acct.COIN, 3100)
	G.ui.open_page(&"jobs", {"id": "archer"})
	await _wait()
	await _press(&"act")
	_yes("archer for coins: it asks", G.ui.screen.over != null and not Chars.open(&"archer"))
	_sound_page("the question")
	await _press(&"no")
	_yes("... no: nothing is spent", not Chars.open(&"archer") and Acct.coins() == 3100 and G.ui.screen.over == null)
	await _press(&"act")
	G.ui.on_back()
	await _wait()
	_yes("... back is a no", not Chars.open(&"archer") and G.ui.screen.over == null and _is("jobs_page.gd"))
	await _press(&"act")
	await _press(&"yes")
	_yes("... yes: he is his, for the price", Chars.open(&"archer") and Acct.coins() == 100 and Chars.chosen() == id)
	await _press(&"act")
	_yes("... and can be taken at once", Chars.chosen() == &"archer" and _p.job.id == &"archer")
	Acct.add_stat("boss", int(Chars.QUEST[&"pirate"].of))
	G.ui.open_page(&"jobs", {"id": "pirate"})
	await _wait()
	await _press(&"act")
	_yes("pirate, his quest done: 받기 gives him, for nothing", Chars.open(&"pirate") and Acct.coins() == 100)
	Acct.add_stat("kill", int(Chars.QUEST[&"fisher"].of))
	G.ui.open_page(&"jobs")
	await _wait()
	pg = G.ui.screen
	var at: int = pg._ids.find(&"fisher")
	await _tap(Vector2(pg._col.x, pg._list.position.y) + pg._tile(at).get_center())
	_yes("fisher, his quest done: 받기 on his tile gives him at once", Chars.open(&"fisher") and pg._ids[pg._page] == &"fisher")
	# 퀘스트
	_fresh()
	G.ui.open_page(&"quests", {"tab": 0})
	await _wait()
	_sound_page("quests")
	await _press(&"all")
	_yes("quests: nothing is done, nothing to take", Acct.coins() == 0)
	for ev: StringName in [&"stage", &"kill", &"boss", &"clean", &"fast", &"prism", &"run"]:
		Quests.note(ev, 50)
	G.ui.open_page(&"quests", {"tab": 0})
	await _wait()
	pg = G.ui.screen
	var ready := Quests.daily().filter(func(q: Dictionary) -> bool: return q.done)
	await _tap(Vector2(pg._col.x + 200.0, pg._list.position.y + pg._row(0).get_center().y))
	_yes("quests: a touch on a row that is done takes it (%d coins)" % Acct.coins(), ready.size() > 1 and Acct.coins() == int(Quests.DAILY_PAY.coin))
	await _press(&"all")
	_yes("quests: 모두 받기 takes the rest", Acct.coins() == int(Quests.DAILY_PAY.coin) * ready.size() and Quests.daily().all(func(q: Dictionary) -> bool: return q.got or not q.done))
	_yes("... what was taken goes to the end", pg._rows[-1].got)
	for tab in 4:
		await _press(StringName("tab%d" % tab))
		_sound_page("quests, tab %d" % tab)
		var tight: Array = pg._rows.filter(func(q: Dictionary) -> bool: return UiKit.tw(q.text, q.fs, false) > pg._text_w(q) + 1.0).map(func(q: Dictionary) -> String: return q.text)
		_yes("quests, tab %d: every text has its room %s" % [tab, tight], pg._rows.size() > 0 and tight.is_empty())
	Acct.add_stat("boss", int(Chars.QUEST[&"pirate"].of))
	G.ui.open_page(&"quests", {"tab": 2})
	await _wait()
	pg = G.ui.screen
	await _tap(Vector2(pg._col.x + 200.0, pg._list.position.y + pg._row(0).get_center().y))
	_yes("quests: a character's row takes him and shows him", Chars.open(&"pirate") and _is("jobs_page.gd"))
	G.ui.on_back()
	await _wait()
	_yes("... and back is the quests, on the same list", _is("quests_page.gd") and G.ui.screen._tab == 2)
	# 업적: several steps at once, and a skin among them
	_fresh()
	Skins.unpack({}, {})
	Acct.add_stat("clean", int(Quests.FEATS[5].steps[2]))
	G.ui.open_page(&"quests", {"tab": 3})
	await _wait()
	await _press(&"all")
	_yes("feats: 모두 받기 takes every step that is reached", Acct.gems() == int(Quests.FEATS[5].gem[0]) + int(Quests.FEATS[5].gem[1]) + int(Quests.FEATS[5].gem[2]) and Quests.feats().all(func(f: Dictionary) -> bool: return not f.done))
	_yes("... and shows the skin that came with it", Skins.owns(&"face_patch") and G.ui.screen.over is BuySheet and (G.ui.screen.over as BuySheet)._a.skin == &"face_patch")
	_sound_page("a skin from a feat")
	await _press(&"yes")
	_yes("... 입기 puts it on", Skins.worn(Skins.FACE) == &"face_patch" and G.ui.screen.over == null)
	# the ways between the pages
	G.ui.go_title()
	G.ui.open_page(&"shop", {"tab": &"gems"})
	await _wait()
	G.ui.screen.sheet.at(300.0)
	var stood: float = G.ui.screen.sheet.x
	G.ui.open_page(&"jobs", {"id": "pirate"})
	await _wait()
	await _press(&"act")
	await _press(&"yes")
	_yes("shop › job › quests", _is("quests_page.gd"))
	G.ui.on_back()
	await _wait()
	_yes("... back: the job", _is("jobs_page.gd") and G.ui.screen._page >= 0)
	G.ui.on_back()
	await _wait()
	_yes("... back: the shop, where he had left it (%s, %.0f of %.0f)" % [G.ui.screen._tab, G.ui.screen.sheet.x, stood], _is("shop_page.gd") and G.ui.screen._tab == &"gems" and stood > 0.0 and is_equal_approx(G.ui.screen.sheet.x, stood))
	G.ui.on_back()
	await _wait()
	_yes("... back: home", _is("title_screen.gd"))
	G.ui.on_back()
	await _wait()
	_yes("home: one back too many is told, and the game is still there", _is("title_screen.gd") and G.ui.screen._note == G.ui.screen.LEAVE)
	await _wait(2.2)
	_yes("... and forgotten after two seconds", G.ui.screen._note == "" and G.ui.screen._leave_t < 0.0)
	# what waits is said
	_fresh()
	Iap.grant("moon", "order_m")
	Acct.add_stat("kill", int(Chars.QUEST[&"fisher"].of))
	G.ui.go_title()
	await _wait()
	_yes("home: a number for the monthly gems and one for the new job", G.ui.screen._waits[1] == 1 and G.ui.screen._new_jobs == 1 and Iap.moon_due() > 0)
	G.ui.open_page(&"shop")
	await _wait()
	var due: Array = G.ui.screen._here.filter(func(b: UiKit.Btn) -> bool: return b.id == &"take_moon")
	_yes("shop: they lie at the top", due.size() == 1 and due[0].rect.end.y < G.ui.screen.sheet.size.y * 0.5)
	G.ui.open_result({"land": 1, "stage": 5, "from": 1, "time": 61.0, "kills": 20, "job": "기사", "picks": [], "coins": 40, "rid": "r_x", "won": false, "began": {}})
	await _wait(1.0)
	_yes("the result names them (%s)" % _btn(&"take").label, _btn(&"take") != null and "낚시꾼" in _btn(&"take").label)
	_sound_page("the result, with something to take")
	await _press(&"take")
	_yes("... and leads to them", _is("quests_page.gd") and G.ui.screen._tab == 2)
	_fresh()
	Cal.fake = [Cal.now() + Cal.DAY, 540]
	G.ui.open_page(&"quests", {"tab": 0})
	await _wait()
	_yes("quests: the next day it is a new list", G.ui.screen._rows.all(func(q: Dictionary) -> bool: return not q.got and int(q.at) == 0))
	Cal.fake[0] = int(Cal.fake[0]) + Cal.DAY
	await _wait(1.3)
	_yes("quests: midnight passes while he looks: the list is the new day's", _names(G.ui.screen._rows) == _names(Quests.daily()) and G.ui.screen._day == int(Quests.day().n))
	G.ui.on_back()
	await _wait()
	_yes("quests: back goes home", _is("title_screen.gd"))
	# 이어하기
	_fresh()
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	Save.use_slot(1)
	Save.store_run(_a_run("knight", 7, 0))
	Save.use_slot(3)
	Save.store_run(_a_run("cook", 9, 0))
	G.ui.open_page(&"slots")
	await _wait()
	pg = G.ui.screen
	_sound_page("slots")
	_yes("slots: 지우기 stands on the two that are taken", _btn(&"del1") != null and _btn(&"del2") == null and _btn(&"del3") != null)
	await _press(&"del1")
	await _press(&"no")
	_yes("slots: 지우기, no: it is still there", not Save.slot_run(1).is_empty())
	await _press(&"del1")
	await _press(&"yes")
	_yes("slots: 지우기, yes: that one is gone, the other is not", Save.slot_run(1).is_empty() and Save.slot_run(3).get("job") == "cook" and not FileAccess.file_exists(Save.run_path(1)) and _is("slots_page.gd"))
	_yes("... and cannot come back from anywhere", Acct.run_ended("r_knight") and not Acct.run_ended("r_cook"))
	await _tap(pg._row(3).get_center())
	_yes("slots: a touch goes on with that run", _d.phase != Director.Phase.IDLE and _d.stage == 9 and _p.job.id == &"cook" and Save.slot == 3)
	_d.save_on_leave()
	G.ui.go_title()
	G.ui.open_page(&"slots")
	await _wait()
	await _tap(G.ui.screen._row(2).get_center())
	_yes("slots: an empty place starts a new run there", _d.phase != Director.Phase.IDLE and _d.stage == 1 and Save.slot == 2 and Save.slot_run(3).get("job") == "cook")
	_d.save_on_leave()
	Save.use_slot(1)
	Save.store_run(_a_run("knight", 7, 0))
	G.ui.go_title()
	var rid := String(Save.slot_run(2).get("rid", ""))
	G.ui.start_game()
	await _wait()
	pg = G.ui.screen
	_yes("all places taken: a new run asks for one", _is("slots_page.gd") and pg._full and Save.saved().size() == 3 and _d.phase == Director.Phase.IDLE)
	_sound_page("slots, full")
	await _tap(pg._row(2).get_center())
	_yes("... it says what is lost and asks", pg.over != null and Save.saved().size() == 3)
	G.ui.on_back()
	await _wait()
	_yes("... no: all three are there", Save.saved().size() == 3 and _is("slots_page.gd"))
	await _tap(pg._row(2).get_center())
	await _press(&"yes")
	_yes("... yes: a new run in that place, the others as they were", _d.phase != Director.Phase.IDLE and _d.stage == 1 and Save.slot == 2 and Acct.run_ended(rid) and _d.rid != rid
		and Save.slot_run(1).get("job") == "knight" and Save.slot_run(3).get("job") == "cook")
	_d.save_on_leave()
	G.ui.go_title()
	G.ui.start_game()
	await _wait()
	G.ui.on_back()
	await _wait()
	_yes("... and back from there is home, nothing lost", _is("title_screen.gd") and Save.saved().size() == 3)


# --- fights ---------------------------------------------------------------------------------------------------------------

## The world by hand, step by step (as in resume_check).
func _go(n: int = 1) -> void:
	for i in n:
		G.bot_node._process(STEP)
		_w._step(STEP)


func _run(job: StringName, stage: int, slot: int = 1) -> void:
	G.ui.go_title()
	Save.use_slot(slot)                  # (the home page has turned to the run that was left last)
	G.args["grant"] = ""
	_d.start_job = job
	_d.start_stage = stage
	_d.start_run()
	_by_hand()
	for i in 1200:
		if _d.phase == Director.Phase.FIGHT:
			break
		await _step()


func _by_hand() -> void:
	_w.set_process(false)
	_w.time_scale = 1.0
	G.ui._resume_t = -1.0
	G.bot_node.set("_idle", false)


## A step; cards are taken as they come (the first of them is a prism where `prism` says so).
func _step(prism: String = "") -> void:
	if _d.phase == Director.Phase.AUGMENT:
		await get_tree().process_frame
		if prism != "" and not _d._hand.is_empty() and _d._round != Cfg.Round.AWAKEN:
			var c := _d.deck.debug_card(prism, _p)
			if not c.is_empty():
				_d._hand.clear()
				_d._hand.append(c)
		_d._auto_resolve()
	_go()


func _reached(ph: int, sec: float = 60.0) -> bool:
	for i in int(sec / STEP):
		if _d.phase == ph:
			return true
		await _step()
		_p.hp = maxf(_p.hp, _p.max_hp * 0.5) if not _p.dead else 0.0
	return false


## Wins the stage he stands in: everybody has one last bit of health, and nobody can hurt him.
func _win() -> bool:
	for i in 3600:
		if _d.phase == Director.Phase.CLEAR:
			return true
		if _d.phase == Director.Phase.FIGHT:
			_p.set_invuln(0.1)
			for e in _w.enemies:
				e.hp = minf(e.hp, 1.0)
		await _step()
	return false


func _count_of(ev: String) -> int:
	return Acct.stat(ev)


func _mc_fight() -> void:
	const EVS: Array[String] = ["stage", "kill", "boss", "clean", "low", "fast", "prism", "run"]
	var want := {}
	for ev in EVS:
		want[ev] = 0
	var paid := 0
	var been := 1
	var seen := {}
	_yes("nothing yet", EVS.all(func(ev: String) -> bool: return _count_of(ev) == 0))
	await _run(&"boxer", 4)
	_yes("cards dealt to a run that begins later are no choices of his", _count_of("prism") == 0)
	var dealt := _d.picks.size()
	for stage in range(4, 12):
		if not await _reached(Director.Phase.FIGHT):
			_yes("stage %d is fought" % stage, false)
			return
		# what this stage is to be: untouched and quick · a boss · hit · slow · nearly dead ...
		var how: String = ["safe", "boss", "hit", "slow", "low", "plain", "boss", "safe"][stage - 4]
		var kills := _p.kills
		var hits := 0
		var secs := 0.0
		var body := _p.hp + _p.shield
		var t := G.t
		for i in 7200:
			if _d.phase != Director.Phase.FIGHT:
				break
			var one := _w.alive_count() <= 1
			if how == "safe":
				_p.set_invuln(0.1)
			if how == "slow":
				_p.set_invuln(0.1)
				for e in _w.enemies:
					e.hp = maxf(e.hp, e.max_hp * 0.5) if secs < Quests.FAST + 2.0 else minf(e.hp, 1.0)
			elif how != "plain" and how != "hit":
				for e in _w.enemies:
					e.hp = minf(e.hp, maxf(e.max_hp * 0.08, 1.0))
			body = _p.hp + _p.shield
			t = G.t
			if how == "hit" and hits == 0 and i > 60:
				_p.take_hit(_a_hit())
			await _step()
			secs += G.t - t
			hits += 1 if _p.hp + _p.shield < body - 0.001 else 0
			if not _p.dead:
				if how == "low" and one:
					_p.hp = _p.max_hp * 0.2
				elif how != "low" and _p.hp < _p.max_hp * 0.45:
					_p.hp = _p.max_hp * 0.8
		if _d.phase != Director.Phase.CLEAR:
			_yes("stage %d is won (%s)" % [stage, Director.Phase.keys()[_d.phase]], false)
			return
		want.stage += 1
		want.kill += _p.kills - kills
		want.boss += 1 if stage % 5 == 0 else 0
		want.clean += 1 if hits == 0 and stage >= Quests.FROM else 0
		want.low += 1 if _p.hp / _p.max_hp < Quests.LOW else 0
		want.fast += 1 if secs <= Quests.FAST and stage >= Quests.FROM else 0
		var fresh := stage >= been
		been = maxi(been, stage + 1)
		paid += roundi(float(Quests.COIN_BASE + stage)) * (Quests.COIN_NEW if fresh else 1)
		for ev in EVS:
			if ev != "prism" and ev != "run":
				seen[ev] = bool(seen.get(ev, false)) or _count_of(ev) > 0
				_yes("stage %d (%s, %.1f s, %d hits): %s %d, happened %d" % [stage, how, secs, hits, ev, _count_of(ev), want[ev]], _count_of(ev) == want[ev])
		_yes("stage %d: the run has %d coins, he has %d, the stages are worth %d" % [stage, _d.coins, Acct.coins(), paid], _d.coins == paid and Acct.coins() == paid)
		while _d.phase == Director.Phase.CLEAR or _d.phase == Director.Phase.AUGMENT or _d.phase == Director.Phase.INTRO:
			await _step("prism:orbit" if dealt >= 0 and want.prism == 0 else "prism:bomb")
			var n := _d.picks.slice(dealt).filter(func(rec: Dictionary) -> bool: return String(rec.id).begins_with("prism:")).size()
			want.prism = n
	_yes("prisms: %d counted, %d chosen" % [_count_of("prism"), want.prism], _count_of("prism") == want.prism and want.prism > 0)
	_yes("every kind of thing happened: %s" % str(seen), seen.values().all(func(b: bool) -> bool: return b))
	_yes("the furthest he got: %d" % Acct.best("reach1"), Acct.best("reach1") == _d.stage and _d.stage == Save.reached(1))
	_yes("the day and the week count the same", EVS.all(func(ev: String) -> bool: return int(Quests.day().c.get(ev, 0)) == _count_of(ev) and int(Quests.week().c.get(ev, 0)) == _count_of(ev)))
	# he falls: what he beat in that stage counts too
	var kills := _p.kills
	for i in 300:
		await _step()
	kills = _p.kills - kills
	var now := _count_of("kill")
	_p.hp = 1.0
	_p.invuln_until = 0.0
	_p.shield = 0.0
	for i in 600:
		if _p.dead:
			break
		_p.invuln_until = 0.0
		_p.take_hit(_a_hit(9999.0))
		await _step()
	_yes("he falls", _p.dead)
	var rest := _p.kills - _d._kills_then
	_w.set_process(true)
	for i in 900:
		if _count_of("run") > 0:
			break
		if _d._offer and G.ui.screen != null:
			G.ui.on_back()
		await get_tree().process_frame
	_yes("the run counts once (%d)" % _count_of("run"), _count_of("run") == 1)
	_yes("... with the %d he beat before he fell" % rest, _count_of("kill") == now + rest)
	_yes("... and its page says what was paid: %d" % int(G.last_result.get("coins", -1)), int(G.last_result.get("coins", -1)) == paid and Acct.coins() == paid)
	_yes("... the week knows the job", Quests._count(Quests.week(), "jobs") == 1)


func _a_hit(n: float = 1.0) -> Hit:
	var h := Hit.new()
	h.amount = n
	h.origin = _p.position + Vector2(20.0, 0.0)
	h.dir = Vector2.LEFT
	return h


func _copy(n: int) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(Save.run_path(n))


func _put_back(n: int, data: PackedByteArray) -> void:
	var f := FileAccess.open(Save.run_path(n), FileAccess.WRITE)
	f.store_buffer(data)
	f.close()


## The app was killed and is started again: all it knows is what lies on the disk.
func _restart() -> void:
	_d.to_title()
	var cf := ConfigFile.new()
	cf.load(Save.PATH)
	Save.acct_raw = Save._dict(cf.get_value("acct", "a", {}))
	Save.result_due = Save._sound_result(Save._dict(cf.get_value("over", "result", {})))
	Save._dirty = false
	Save._load_runs()
	Acct._ready()
	_d.hand_in()


func _again() -> bool:
	var ok := _d.resume_run()
	_by_hand()
	return ok


func _mc_paid() -> void:
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	Save.use_slot(1)
	await _run(&"boxer", 6)
	for i in 90:
		await _step()
	_d.save_on_leave()
	var old := _copy(1)
	var zero := _count_of("stage")
	_yes("stage 6 is won", await _win())
	var coins := Acct.coins()
	var kills := _count_of("kill")
	_yes("... and paid (%d)" % coins, coins == Quests.coins_for(1, 6, true))
	# the account is on the disk, the run's file is still the one before the win
	Save.flush()
	_put_back(1, old)
	_restart()
	_yes("cut off after the win: the coins are there", Acct.coins() == coins)
	_yes("... the run stands before it", int(Save.run.stage) == 6 and _again())
	_yes("... and its page knows what it has earned (%d)" % _d.coins, _d.coins == coins)
	_yes("... it is won again", await _win())
	_yes("... and pays nothing (%d), counts nothing" % (Acct.coins() - coins), Acct.coins() == coins and _d.coins == coins and _count_of("stage") == zero + 1 and _count_of("kill") == kills)
	_yes("the next stage pays", await _reached(Director.Phase.FIGHT) and await _win() and Acct.coins() == coins + Quests.coins_for(1, 7, true))
	# neither is on the disk: he fights it again and is paid for the first time
	await _reached(Director.Phase.FIGHT)
	for i in 60:
		await _step()
	_d.save_on_leave()
	var before := _coins_in(_disk())
	await _win()
	coins = Acct.coins()
	_restart()
	var at := Acct.coins()               # (a new record writes the account at once, an old one does not: he is paid by now, or he is not)
	_yes("killed in the very moment of the win: %d on the disk, %d before, %d after" % [at, before, coins], at == before or at == coins)
	_yes("... won again, it has been paid once in all (%d)" % Acct.coins(), _again() and await _win() and Acct.coins() == coins)
	# the order: the run's file cannot be written, the account can
	await _reached(Director.Phase.FIGHT)
	await _win()
	coins = Acct.coins()
	_block(Save.run_path(1), true)
	_d.save_on_leave()
	_yes("no room for the run: Save says so (%s), the coins are on the disk (%d of %d)" % [Save.run_unsaved(), _coins_in(_disk()), coins], Save.run_unsaved() and _coins_in(_disk()) == coins)
	_block(Save.run_path(1), false)
	_restart()
	_yes("... and the stage does not pay again", _again() and await _win() and Acct.coins() == coins)
	# ... and the other way round
	await _reached(Director.Phase.FIGHT)
	var had := _coins_in(_disk())
	_block(Save.PATH, true)
	await _win()
	coins = Acct.coins()
	_d.save_on_leave()
	_block(Save.PATH, false)
	_restart()
	_yes("no room for the account: at worst that stage is not paid (%d, was %d), never twice" % [Acct.coins(), coins], Acct.coins() == had and _again())
	_yes("... the next is", await _reached(Director.Phase.FIGHT) and await _win() and Acct.coins() == had + Quests.coins_for(1, _d.stage, true))
	# a blow he took before he left is not forgotten
	await _reached(Director.Phase.FIGHT)
	var clean := _count_of("clean")
	kills = _count_of("kill")
	for i in 20:
		await _step()
	_p.invuln_until = 0.0
	_yes("he is hit", _p.take_hit(_a_hit()))
	for i in 240:
		_p.set_invuln(0.1)
		await _step()
	var beaten := _p.kills - _d._kills_then
	_d.save_on_leave()
	_restart()
	_yes("hit, left and taken up: that stage is not a clean one", _again() and await _win() and _count_of("clean") == clean)
	_yes("... the enemies he beat before he left count, once (%d of %d)" % [beaten, _count_of("kill") - kills], _count_of("kill") - kills >= beaten and _count_of("kill") - kills == _p.kills - _d._kills_then)
	# a run that is over
	await _reached(Director.Phase.FIGHT)
	_d.save_on_leave()
	old = _copy(1)
	Quests.run_over({"rid": _d.rid, "job_id": &"boxer", "stage": _d.stage})
	Save.clear_run()
	Save.flush()
	_put_back(1, old)
	_restart()
	_yes("a copy of a run that is over is not taken up", Save.saved().is_empty() and not FileAccess.file_exists(Save.run_path(1)))


## A boxer in the fight of `stage`, stored as he stands there. Returns the run's name.
func _stands_in(stage: int) -> String:
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	await _run(&"boxer", stage)
	for i in 60:
		await _step()
	_d.save_on_leave()
	return _d.rid


## The page that asks whether he shall stand up again.
func _asked_up() -> bool:
	_w.set_process(true)
	for i in 900:
		if G.ui.screen != null and G.ui.screen.has_method("_seen"):
			return true
		await get_tree().process_frame
	return false


## What a start after the kill makes of it: [the runs that count, that week's jobs, is it over, the places that are taken, what is said].
func _what_is_left(rid: String) -> Array:
	_restart()
	var said := Save.news.duplicate()
	Save.news.clear()
	return [_count_of("run"), Quests._count(Quests.week(), "jobs"), Acct.run_ended(rid), Save.saved(), said]


func _mc_over() -> void:
	G.args["revive"] = ""
	Save.news.clear()
	const FELL: Array[String] = ["지난 게임은 랜드 1 스테이지 7에서 끝났습니다. 기록은 남아 있습니다"]
	const DONE: Array[String] = ["지난 게임은 랜드 1 마지막 스테이지까지 깼습니다. 기록은 남아 있습니다"]
	# (these runs begin at stage 7 and win nothing: the week's jobs stay at 0 until a stage is won, see the last one)
	# killed on the page that asks
	var rid := await _stands_in(7)
	var file := _copy(1)
	_d.on_player_dead()
	_yes("he fell at stage 7 and may be asked", _d._offer)
	_yes("killed before the result: it counts, it is over, it is said", _what_is_left(rid) == [1, 0, true, [], FELL])
	_yes("... once", _what_is_left(rid) == [1, 0, true, [], []])
	# ... between the account and the run's file
	rid = await _stands_in(7)
	file = _copy(1)
	_d.on_player_dead()
	_put_back(1, file)
	_yes("killed before the run's file was gone: over all the same", _what_is_left(rid) == [2, 0, true, [], FELL] and not FileAccess.file_exists(Save.run_path(1)))
	# while the ad plays: it goes on; broken off: it is over
	rid = await _stands_in(7)
	_d.on_player_dead()
	_yes("the page asks", await _asked_up())
	_d.revive_paid(true)
	_yes("killed while the ad plays: it goes on, half his health, nothing counts", _what_is_left(rid) == [2, 0, false, [1], []] and bool(Save.run.revived) and is_equal_approx(float(Save.run.hp), Director.REVIVE_HP))
	rid = await _stands_in(7)
	_d.on_player_dead()
	await _asked_up()
	_d.revive_paid(true)
	_d.revive_paid(false)
	_yes("broken off, then killed: it is over", _what_is_left(rid) == [3, 0, true, [], FELL])
	# ... no room for the run while the ad plays: it is not gone without a word
	rid = await _stands_in(7)
	_d.on_player_dead()
	await _asked_up()
	_block(Save.run_path(1), true)
	_d.revive_paid(true)
	_block(Save.run_path(1), false)
	_yes("no room for the run while the ad plays, killed: it counts", _what_is_left(rid).slice(0, 2) == [4, 0])
	# he sees the result: nothing is left for the next start
	rid = await _stands_in(7)
	_d.on_player_dead()
	await _asked_up()
	G.ui.screen.pressed_button(&"end")
	_yes("the result page counts it", _count_of("run") == 5 and Save.result_due.is_empty())
	_yes("... and the next start does not", _what_is_left(rid) == [5, 0, true, [], []])
	# the last stage
	rid = await _stands_in(Land.STAGES)
	file = _copy(1)
	_yes("the last stage is won", await _win() and _d.won)
	_put_back(1, file)
	_yes("killed before its page: won, over, counted", _what_is_left(rid) == [6, 1, true, [], DONE])
	# damaged
	for junk: Variant in [null, 3, "x", [], {"rid": 5}, {"rid": "a", "land": 99, "job_id": "boxer"}, {"rid": "a", "land": 1, "job_id": []}]:
		_yes("a damaged result is none: %s" % str(junk), Save._sound_result(Save._dict(junk)).is_empty())
	var odd := Save._sound_result({"rid": "a", "land": 1.0, "job_id": "boxer", "stage": 900, "time": NAN, "rest": -5, "won": 1})
	_yes("... or is mended (%s)" % odd, odd.stage == Land.STAGES and odd.time == 0.0 and odd.rest == 0 and odd.won == false and odd.job_id == &"boxer")
	# 다시 하기, and the cloud has put a run of his other phone where this one was
	for full in [false, true]:
		rid = await _stands_in(7)
		var other := Save.run.duplicate(true)
		_d.on_player_dead()
		await _asked_up()
		G.ui.screen.pressed_button(&"end")
		for n in range(1, Save.SLOTS + 1 if full else 2):
			var d := other.duplicate(true)
			d["rid"] = "other%d%s" % [n, full]
			Save.put_run(n, d)
		Save.use_slot(1)
		G.ui.restart()
		await get_tree().process_frame
		var kept := range(1, Save.SLOTS + 1 if full else 2).all(func(n: int) -> bool: return Save.slot_run(n).get("rid") == "other%d%s" % [n, full] and not Acct.run_ended("other%d%s" % [n, full]))
		_yes("다시 하기 beside a run of the other phone%s: that one stays" % (", all places taken" if full else ""), kept)
		_yes("... and %s" % ("he is asked which is to go" if full else "the new one has a place of its own"),
			(G.ui.screen != null and G.ui.screen.get_script().resource_path.ends_with("slots_page.gd")) if full else (Save.slot == 2 and _d.phase != Director.Phase.IDLE and _d.rid != rid))
	# a copy is always later than the one before it
	rid = await _stands_in(7)
	var was := Cal.now()
	Cal.fake = [was + 5000, 540]
	for i in 30:
		await _step()
	_d.save_on_leave()
	var at := int(Save.run.at)
	Cal.fake = [was, 540]
	for i in 30:
		await _step()
	_d.save_on_leave()
	_yes("left again after the clock was set right: the later copy says so (%d after %d)" % [Save.run.at, at], int(Save.run.at) == at + 1 and at == was + 5000)
	await _stands_in(7)
	_yes("... another run has the time it is", absi(int(Save.run.at) - was) < 10)
	Cal.fake = []
	# the cards before the first fight
	Save.lands[0].done = true
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	var had := _count_of("prism")
	for round_: int in 3:
		G.ui.go_title()
		Save.use_slot(1)
		_d.start_stage = 1
		_d.start_job = &""
		_d.start_run(Land.SKIP)
		_by_hand()
		for i in 1200:
			if _d.phase == Director.Phase.FIGHT:
				break
			await _step("prism:orbit" if _prisms() == 0 else "")
		_yes("from stage %d with a 프리즘 card: not counted before he fights (%d)" % [_d.stage, _prisms()], _d.stage == Land.SKIP and _prisms() > 0 and _count_of("prism") == had)
	_yes("... but when the first fight is won", await _win() and _count_of("prism") == had + _prisms())
	G.args.erase("revive")


func _prisms() -> int:
	return _d.picks.filter(func(rec: Dictionary) -> bool: return String(rec.get("kind", "")) == "prism").size()


func _mc_slots() -> void:
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	_yes("three empty places", Save.saved().is_empty() and Save.free_slot() == 1)
	# side by side
	var was: Array[Dictionary] = [{}]
	for row: Array in [[&"knight", 6], [&"cook", 8], [&"batter", 12]]:
		var n := Save.free_slot()
		await _run(row[0], row[1], n)
		for i in 80 + 40 * n:
			await _step()
		_d.save_on_leave()
		was.append(Save.run.duplicate(true))
	_yes("three runs in three files", [1, 2, 3].all(func(n: int) -> bool: return FileAccess.file_exists(Save.run_path(n))) and Save.free_slot() == 0)
	var rids := {}
	for n in [1, 2, 3]:
		rids[was[n].rid] = true
	_yes("... each with a name of its own", rids.size() == 3)
	_restart()
	for n: int in [2, 3, 1]:
		var not_so := _unlike(Save.slot_run(n), was[n])
		_yes("place %d is what was left there (%s)" % [n, not_so], not_so == "")
		Save.use_slot(n)
		_yes("... and goes on: %s, stage %d" % [_p.job.id, _d.stage], _again() and String(_p.job.id) == was[n].job and _d.stage == int(was[n].stage) and _d.rid == was[n].rid and absf(_p.hp / _p.max_hp - float(was[n].hp)) < 0.01)
		for i in 30:
			await _step()
		_d.save_on_leave()
		was[n] = Save.run.duplicate(true)
	_yes("the one left last comes first", Save.saved()[0] == 1 or int(was[1].at) == int(was[3].at))
	# all taken
	G.ui.go_title()
	G.ui.start_game()
	_yes("all taken: nothing begins, nothing is lost", _d.phase == Director.Phase.IDLE and Save.saved().size() == 3 and [1, 2, 3].all(func(n: int) -> bool: return Save.slot_run(n).rid == was[n].rid))
	_d.start_stage = 5
	G.ui.start_game(1, 0, 2)
	_by_hand()
	_yes("place 2 for a new run: that one is over, the others are not", Acct.run_ended(was[2].rid) and not Acct.run_ended(was[1].rid) and Save.slot == 2)
	await _reached(Director.Phase.FIGHT)
	_d.save_on_leave()
	var two := String(Save.slot_run(2).get("rid", ""))
	_restart()
	_yes("... on the disk too", two != "" and two != was[2].rid and Save.slot_run(2).rid == two and _unlike(Save.slot_run(1), was[1]) == "" and _unlike(Save.slot_run(3), was[3]) == "")
	# the autosave of one run, on its way to the disk, while another place is chosen
	Save.use_slot(1)
	_yes("place 1 goes on", _again())
	var bad := ""
	var three := _copy(3)
	for i in 25:
		for k in 4:
			await _step()
		if _d.phase != Director.Phase.FIGHT:
			break
		_d.save_on_leave(true)
		var t := float(Save.run.get("time"))
		Save.use_slot(2 if i % 2 else 3)
		if i % 5 == 0:
			Save.store_run(Save.run.duplicate(true), true)
		var cf := ConfigFile.new()
		cf.load(Save.run_path(1))
		var d: Dictionary = cf.get_value("run", "data", {})
		if absf(float(d.get("time", 0.0)) - t) > 0.0001 or d.get("rid") != was[1].rid:
			bad = "place 1 has %s, should have %s" % [d.get("time"), t]
		Save.use_slot(1)
	Save._wait_run()
	var c3 := ConfigFile.new()
	c3.parse(three.get_string_from_utf8())
	var c3b := ConfigFile.new()
	c3b.load(Save.run_path(3))
	var a3: Dictionary = c3.get_value("run", "data")
	var b3: Dictionary = c3b.get_value("run", "data")
	a3.erase("at")
	b3.erase("at")
	_yes("25 autosaves on their way while another place is chosen: each in its own file (%s)" % bad, bad == "" and Save.slot_run(2).rid == two and _unlike(a3, b3) == "")
	_d.save_on_leave(true)
	Save.drop_slot(1)
	Save._wait_run()
	_yes("dropped while it is being written: it stays away", not FileAccess.file_exists(Save.run_path(1)) and Save.slot_run(1).is_empty() and Save.free_slot() == 1)
	_restart()
	_yes("... also after a restart, and the other two are there", Save.saved().size() == 2 and Save.slot_run(1).is_empty())
	# one of them is damaged: it is laid aside and said, the others are not touched
	_put_back(3, "[run]\ndata={ \"v\": 3, \"sta".to_utf8_buffer())
	_restart()
	_yes("place 3 cut off: it is said, place 2 is still there", Save.run_lost and Save.slot_run(3).is_empty() and Save.slot_run(2).rid == two)
	Save.run_lost = false
	# the one run of 0.13: it knows no name, no coins, no blows
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	Save.use_slot(1)
	var old := was[1].duplicate(true)
	for k: String in ["rid", "coins", "revived", "hurt", "kills_then"]:
		old.erase(k)
	var cf := ConfigFile.new()
	cf.set_value("run", "data", old)
	cf.save("user://run.cfg")
	_restart()
	_yes("the run of 0.13 lies in place 1", Save.saved() == [1] and Save.slot == 1 and Save.free_slot() == 2)
	_yes("... goes on, and has a name from now on", _again() and _d.stage == int(old.stage) and _d.rid != "")
	var name_ := _d.rid
	_yes("... and is paid like any other", await _win() and _d.coins > 0)
	var coins := Acct.coins()
	Save.flush()
	_restart()                           # (killed right after the win: the file is still the one he took up)
	_yes("... which it keeps when the app is killed", String(Save.slot_run(1).get("rid", "")) == name_ and _again() and _d.rid == name_)
	_yes("... so that this stage does not pay twice", await _win() and Acct.coins() == coins)
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	_yes("all dropped", Save.saved().is_empty() and [1, 2, 3].all(func(n: int) -> bool: return not FileAccess.file_exists(Save.run_path(n))))
