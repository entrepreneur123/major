extends Node
## Autoload "Acct": THE ACCOUNT: what the player has earned, bought and unlocked. Settings, records and the runs in progress are
## Save's; the account's page of the file is written by Save.write() with them, in one go, so what is paid and what is got for it
## are always on the disk together.
##
## TWO CURRENCIES: coins (won with every stage, spent on characters and skins) and gems (quests, the season, money; spent on the
## 프리즘 characters and the better skins). They are only ever changed by give() and buy().
##
## ONE DOCUMENT, `d`, AND IT CAN BE MERGED. The same account may be played on two phones that do not see each other for days, so
## nothing in it is a plain number that the later writer would overwrite (merged()):
##   w        {currency: {device: [got, spent]}}   every device counts its own; the sum of all is what he has. Merge: the larger
##            of each. (Both phones may spend the same coins while apart: then he has less than nothing, shown as 0, and pays it back.)
##            WHAT HAS A NAME OF ITS OWN IS WRITTEN UNDER IT and not under the device: so two phones that both took it, or paid for it,
##            before they heard of each other have done it once (give, buy: `what`).
##              for good      f_FEAT_STEP   o_ORDER (gems of a purchase)   m_ORDER (the days of a month taken so far)
##                            c_JOB, k_SKIN (what was paid for it)
##              of a season   s3_dDAY_QUEST   s3_wWEEK_QUEST   s3_f7, s3_p7 (its rewards)   s3_r_RUN   s3_x_RUN (its coins, and doubled)
##                            s3_gDAY_DEVICE (the free gifts: each phone's own). All of an old season become one row, "s3" (fold)
##   chars    {job: 1}       bought or given characters          \
##   orders   {order: product}  purchases already handed out     |  sets that only grow. Merge: both together
##   done     {id: 1}        quests whose reward was taken for good  |
##   ended    {run: day}     runs that are over (the cloud must not bring one back)  /
##   paid     {run: [stage, coins]}  how far a run that still goes on has been paid. The run lies in a file of its own: a phone that
##            stops between the two writes brings it back before the stage it has just won, and that stage must not pay again (Quests.
##            stage_won). Merge: the larger of each; gone once the run is over
##   stats    {what: {device: n}}  counters for good (quests)      Merge: the larger of each
##   best     {what: n}            the highest ever                Merge: the larger
##   day, week  {"n": which, "c": {what: n}, "got": {id: 1}}       this day's and this week's count. Merge: the later one, or both together
##   season   {"n", "xp", "paid", "got": {"f3": 1, "p3": 1}}       the one that runs. Merge: the later one, the other goes to ...
##   past     {n: {the same}}      ... every other season he has played in: a clock that once stood wrong has closed one too early, and
##            it is found again as it was. Merge: season by season, more points and all that was taken
##   passes   {order: season}      the season passes bought. Merge: both together
##   moon     {"buys": {order: day}, "took": {order: days}, "until"}  the monthly gems: what was bought and when, how many of its days were
##            taken. Merge: both together, the larger. `until`, the last day it pays, is worked out from the purchases: one made on each
##            of two phones is 60 days, not 30
##   noads    bool
##   job, job_at                   the character he stands there with (the later choice wins)
##   v
## A DATE THAT CANNOT BE (the clock of one phone stood weeks ahead) must not win for being the later one: once the server has said what
## day it is, such a page is thrown away wherever it is met (_to_date).
## Everything a file or the server gives is asked for its kind first (_clean): damage costs the damaged part, never the rest.
##
## `dev` names this device in those counters. It is not the phone's name nor anything of the phone's: a random word, made at the
## first start. When the phone's own backup puts this file on a NEW phone, that one gets a word of its own (`phone`: a hash that never
## leaves the file), or the old and the new phone would count in the same row and the merge would keep only the larger.
##
## Dev: --acct=rich (plenty of both, everything can be tried), --acct=new (as at the first start).

signal changed                              # coins, gems or something owned

const COIN := &"coin"
const GEM := &"gem"
const CUR_NAME := {COIN: "코인", GEM: "보석"}
const V := 1
const ENDED_KEPT := 60                      # days a finished run is remembered
const ROWS_KEPT := 2                        # so many seasons before this one keep a row for everything they paid
const MOST := 1_000_000_000_000             # no number of the document is larger: a damaged one (1e300) must not become a negative one
const PASS_GEMS := 1000                     # a second pass for the same season (two phones that did not know of each other)

var dev: String = ""
var d: Dictionary = {}


func _ready() -> void:
	dev = String(Save.acct_raw.get("dev", ""))
	var was := String(Save.acct_raw.get("phone", ""))
	if dev.length() != 8 or (was != "" and _phone() != "" and was != _phone()):
		dev = new_id().substr(0, 8)
	var doc: Variant = Save.acct_raw.get("doc", {})
	d = _clean(doc if doc is Dictionary and not Save._no_io() else {})
	if G.args.get("acct", "") == "new":
		d = _clean({})
	elif G.args.get("acct", "") == "rich":
		d = _clean({})
		give(COIN, 25000)
		give(GEM, 3000)
	if Save._no_io():
		return
	for n in range(1, Land.COUNT + 1):
		raise_best("reach%d" % n, Save.reached(n))      # (what was reached before there was an account)
	for n in range(1, Save.SLOTS + 1):
		if run_ended(String(Save.slot_run(n).get("rid", ""))):
			Save.drop_slot(n)


## A random name nobody else has (a run, a device).
static func new_id() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()


static func _phone() -> String:
	var id := OS.get_unique_id()
	return "" if id == "" else ("ascend " + id).sha256_text().left(16)


## What Save writes.
func pack() -> Dictionary:
	return {"dev": dev, "phone": _phone(), "doc": d}


# --- money -------------------------------------------------------------------------------------------------

func have(cur: StringName) -> int:
	return sum(d, cur)


static func sum(doc: Dictionary, cur: StringName) -> int:
	var n := 0
	var by: Dictionary = doc.w.get(String(cur), {})
	for k: String in by:
		n += int(by[k][0]) - int(by[k][1])
	return maxi(0, n)


func coins() -> int:
	return have(COIN)


func gems() -> int:
	return have(GEM)


func _count(cur: StringName, at: int, n: int, what: String = "") -> void:
	var by: Dictionary = (d.w as Dictionary).get_or_add(String(cur), {})
	var row: Array = by.get_or_add(dev if what == "" else what, [0, 0])
	row[at] = int(row[at]) + n


## `n` more of a currency, written under `what` it is for ("" = it has no name: this phone's own row). (Kept with the next write; whoever
## closes a purchase writes at once.)
func give(cur: StringName, n: int, what: String = "") -> void:
	if n <= 0:
		return
	_count(cur, 0, n, what)
	touch()


## Has what goes by this name been paid already?
func paid_for(what: String) -> bool:
	return (d.w[String(COIN)] as Dictionary).has(what) or (d.w[String(GEM)] as Dictionary).has(what)


## How much of a currency came in under the names that begin so.
func came_in(cur: StringName, begins: String) -> int:
	var n := 0
	var by: Dictionary = d.w[String(cur)]
	for k: String in by:
		n += int(by[k][0]) if k.begins_with(begins) else 0
	return n


## Pay `n` for `what` and get what `effect` does, both on the disk in the same write. False (and nothing happens): he has not enough.
## (No room on the phone: what he paid and what he got wait together for the next write. Neither is ever there without the other.)
func buy(cur: StringName, n: int, effect: Callable, what: String = "") -> bool:
	if n < 0 or have(cur) < n:
		return false
	_count(cur, 1, n, what)
	effect.call()
	Save.write()
	changed.emit()
	return true


## Something in `d` was changed: it goes to the disk with the next write.
func touch() -> void:
	Save.soil()
	changed.emit()


# --- counters ----------------------------------------------------------------------------------------------

func stat(what: String) -> int:
	var n := 0
	var by: Dictionary = d.stats.get(what, {})
	for k: String in by:
		n += int(by[k])
	return n


func add_stat(what: String, n: int) -> void:
	var by: Dictionary = (d.stats as Dictionary).get_or_add(what, {})
	by[dev] = int(by.get(dev, 0)) + n


func best(what: String) -> int:
	return int(d.best.get(what, 0))


func raise_best(what: String, n: int) -> void:
	if n > best(what):
		d.best[what] = n


# --- the document -----------------------------------------------------------------------------------------

static func _dict(v: Variant) -> Dictionary:
	return (v as Dictionary) if v is Dictionary else {}


static func _int(v: Variant) -> int:
	if v is int:
		return clampi(v, -MOST, MOST)
	return int(clampf(v, -float(MOST), float(MOST))) if v is float and is_finite(v) else 0


static func _flag(v: Variant) -> bool:
	return v is bool and v


## A set: {name: 1}, or {name: a number / a word} where that says something.
static func _names(v: Variant) -> Dictionary:
	var out := {}
	for k: Variant in _dict(v):
		if k is String or k is StringName:
			var x: Variant = v[k]
			out[String(k)] = String(x) if x is String or x is StringName else maxi(1, _int(x))
	return out


static func _nums(v: Variant) -> Dictionary:
	var out := {}
	for k: Variant in _dict(v):
		if k is String or k is StringName:
			out[String(k)] = maxi(0, _int(v[k]))
	return out


static func _span(v: Variant) -> Dictionary:
	var s := _dict(v)
	return {"n": maxi(0, _int(s.get("n", 0))), "c": _nums(s.get("c", {})), "got": _names(s.get("got", {}))}


## {name: [a number, a number]}
static func _pairs(v: Variant) -> Dictionary:
	var out := {}
	for k: Variant in _dict(v):
		if (k is String or k is StringName) and v[k] is Array and (v[k] as Array).size() == 2:
			out[String(k)] = [maxi(0, _int(v[k][0])), maxi(0, _int(v[k][1]))]
	return out


static func _season(v: Variant) -> Dictionary:
	var s := _dict(v)
	return {"n": maxi(0, _int(s.get("n", 0))), "xp": maxi(0, _int(s.get("xp", 0))), "paid": _flag(s.get("paid", false)), "got": _names(s.get("got", {}))}


static func _larger(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate(true)
	for k: String in b:
		var q: Array = out.get(k, [0, 0])
		out[k] = [maxi(int(b[k][0]), int(q[0])), maxi(int(b[k][1]), int(q[1]))]
	return out


## Any dictionary as a whole document: what is missing or not what it should be has its first value.
static func _clean(v: Variant) -> Dictionary:
	var s := _dict(v)
	var w := {}
	for cur: String in [String(COIN), String(GEM)]:
		w[cur] = _pairs(_dict(s.get("w", {})).get(cur, {}))
	var stats := {}
	for k: Variant in _dict(s.get("stats", {})):
		if k is String or k is StringName:
			stats[String(k)] = _nums(s.stats[k])
	var passes := _nums(s.get("passes", {}))
	for order: String in passes.keys():
		if passes[order] < 1:                # (there is no such season: two of them would be one bought twice)
			passes.erase(order)
	var moon := _dict(s.get("moon", {}))
	var out := {
		"v": V, "w": w, "chars": _names(s.get("chars", {})), "orders": _names(s.get("orders", {})), "done": _names(s.get("done", {})),
		"passes": passes, "ended": _names(s.get("ended", {})), "paid": _pairs(s.get("paid", {})), "stats": stats, "best": _nums(s.get("best", {})),
		"day": _span(s.get("day", {})), "week": _span(s.get("week", {})),
		"season": _season(s.get("season", {})), "past": {},
		"moon": {"buys": _nums(moon.get("buys", {})), "took": _nums(moon.get("took", {}))},
		"noads": _flag(s.get("noads", false)),
		"job": String(s.get("job", "")) if s.get("job", "") is String or s.get("job", "") is StringName else "", "job_at": maxi(0, _int(s.get("job_at", 0))),
	}
	_file_seasons(out, [out.season] + _dict(s.get("past", {})).values().map(_season), out.season.n)
	settle(out)
	return out


## What follows from the purchases, worked out from all of them (so it comes to the same on every phone and in every order). A run that
## is over needs no record of its pay any more; and the runs that ended long before the last one are forgotten: the document must not
## grow for ever.
static func settle(doc: Dictionary) -> void:
	if Cal.sure:
		_to_date(doc)
	var first := {}                         # season -> its pass; every other one bought for it is gems
	var orders: Array = doc.passes.keys()
	orders.sort()
	for order: String in orders:
		if first.has(doc.passes[order]):
			doc.w[String(GEM)]["o_" + order] = [PASS_GEMS, 0]
		else:
			first[doc.passes[order]] = order
	for s: Dictionary in [doc.season] + doc.past.values():
		s.paid = bool(s.paid) or first.has(s.n)
	var days := moon_days(doc.moon.buys)
	doc.moon["until"] = 0 if days.is_empty() else int(days[-1][1])
	var last := 0
	for rid: String in doc.ended:
		doc.paid.erase(rid)
		last = maxi(last, _int(doc.ended[rid]))
	for rid: String in doc.ended.keys():
		if last - _int(doc.ended[rid]) > ENDED_KEPT:
			doc.ended.erase(rid)


## What a clock that stood too far ahead (Cal.AHEAD) has written down: today's and this week's page are empty again, the season waits among
## the others until its time comes, and what was bought or ended then was so today (a run ended in a year to come would make every other
## look long gone).
static func _to_date(doc: Dictionary) -> void:
	var most := Cal.today() + Cal.AHEAD
	if int(doc.day.n) > most:
		doc.day = _span({})
	if int(doc.week.n) > Cal.week_of(most):
		doc.week = _span({})
	if int(doc.season.n) > Cal.season_of(most):
		_file_seasons(doc, [doc.season] + doc.past.values(), 0)
	for order: String in doc.moon.buys:
		if doc.moon.buys[order] > most:
			doc.moon.buys[order] = Cal.today()
	for rid: String in doc.ended:
		if _int(doc.ended[rid]) > most:
			doc.ended[rid] = Cal.today()


## Every season once, two states of the same one joined: number `n` is the one that runs (none of them: it has yet to begin), the others
## are past or to come.
static func _file_seasons(doc: Dictionary, all: Array, n: int) -> void:
	var by := {}
	for s: Dictionary in all:
		var k := str(int(s.n))
		var o: Dictionary = by.get(k, s)
		if int(s.n) > 0:
			by[k] = {"n": int(s.n), "xp": maxi(int(o.xp), int(s.xp)), "paid": bool(o.paid) or bool(s.paid), "got": _both(o.got, s.got)}
	doc.season = by.get(str(n), _season({}))
	by.erase(str(n))
	doc.past = by


## The days the monthly purchases pay for, [[first, last, order], …]: each from the day it was bought, or behind the one that still runs.
static func moon_days(buys: Dictionary) -> Array[Array]:
	var by_day: Array[Array] = []
	for order: String in buys:
		by_day.append([int(buys[order]), order])
	by_day.sort()
	var out: Array[Array] = []
	for b in by_day:
		var from := int(b[0]) if out.is_empty() else maxi(int(b[0]), int(out[-1][1]) + 1)
		out.append([from, from + Iap.MOON_DAYS - 1, b[1]])
	return out


## Two sets as one. The same name on both sides with different values: the larger number, and a word before any number.
static func _both(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k: String in b:
		if not out.has(k) or _above(b[k], out[k]):
			out[k] = b[k]
	return out


static func _above(p: Variant, q: Variant) -> bool:
	return p > q if typeof(p) == typeof(q) else p is String


static func _spans(a: Dictionary, b: Dictionary) -> Dictionary:
	if int(a.n) != int(b.n):
		return (a if int(a.n) > int(b.n) else b).duplicate(true)
	return {"n": int(a.n), "c": _both(a.c, b.c), "got": _both(a.got, b.got)}


## Two states of the same account as one. The order does not matter, nor how often it is done.
static func merged(x: Dictionary, y: Dictionary) -> Dictionary:
	var a := _clean(x)
	var b := _clean(y)
	var out := a.duplicate(true)
	for cur: String in b.w:
		out.w[cur] = _larger(a.w[cur], b.w[cur])
	for key: String in ["chars", "orders", "done", "passes", "ended", "best"]:
		out[key] = _both(a[key], b[key])
	out.paid = _larger(a.paid, b.paid)
	for k: String in b.stats:
		out.stats[k] = _both(a.stats.get(k, {}), b.stats[k])
	out.day = _spans(a.day, b.day)
	out.week = _spans(a.week, b.week)
	_file_seasons(out, [a.season, b.season] + a.past.values() + b.past.values(), maxi(int(a.season.n), int(b.season.n)))
	out.moon = {"buys": _both(a.moon.buys, b.moon.buys), "took": _both(a.moon.took, b.moon.took)}
	out.noads = bool(a.noads) or bool(b.noads)
	if int(b.job_at) > int(a.job_at) or (int(b.job_at) == int(a.job_at) and String(b.job) > String(a.job)):
		out.job = b.job
		out.job_at = b.job_at
	settle(out)
	return out


## Another state of this account has come in (the cloud). What was reached in a season that is over, there or here, is given out.
func take_in(doc: Dictionary) -> void:
	d = merged(d, doc)
	fold()
	Season.roll()
	Season.close()
	touch()


## ... or a different account altogether (he logged in on a phone somebody had played on as a guest).
func replace(doc: Dictionary) -> void:
	d = _clean(doc)
	touch()


## The rows of seasons long over become one for each ("s3"), or the document would grow for ever. Only when the date is sure: a season
## that was folded by mistake would forget what it has paid. (Another phone may bring the single rows back later: they are in the one
## already. If it knows of more than that one does, the larger sum stands.)
func fold() -> void:
	if not Cal.sure:
		return
	var keep := Cal.season_of(Cal.today()) - ROWS_KEPT
	for cur: String in d.w:
		var by: Dictionary = d.w[cur]
		var sums := {}
		for k: String in by.keys():
			if k.begins_with("s") and k.contains("_") and k.get_slice("_", 0).substr(1).to_int() < keep:
				var s := k.get_slice("_", 0)
				sums[s] = int(sums.get(s, 0)) + int(by[k][0])
				by.erase(k)
		for s: String in sums:
			by[s] = [maxi(int(sums[s]), int(by.get(s, [0, 0])[0])), 0]
	for k: String in d.past.keys():
		if int(k) < keep:
			d.past.erase(k)


## A run is over: no copy of it may be taken up again anywhere.
func end_run(rid: String) -> void:
	if rid == "":
		return
	d.ended[rid] = Cal.today(int(d.day.n))
	settle(d)
	Save.soil()


func run_ended(rid: String) -> bool:
	return rid != "" and d.ended.has(rid)


## How far the run `rid` has been paid: [the last stage, the coins in all].
func run_paid(rid: String) -> Array:
	return d.paid.get(rid, [0, 0]) if rid != "" else [0, 0]


func mark_paid(rid: String, stage: int, n: int) -> void:
	if rid != "":
		d.paid[rid] = [stage, int(run_paid(rid)[1]) + n]
