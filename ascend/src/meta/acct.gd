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
##   season   {"n", "xp", "paid", "got": {"f3": 1, "p3": 1}}       likewise
##   moon     {"until", "last"}    the monthly gems: the last day it pays, the last day it was taken
##   noads    bool
##   job, job_at                   the character he stands there with (the later choice wins)
##   v
## Everything a file or the server gives is asked for its kind first (_clean): damage costs the damaged part, never the rest.
##
## `dev` names this device in those counters. It is not the phone's name nor anything of the phone's: a random word, made at the
## first start.
##
## Dev: --acct=rich (plenty of both, everything can be tried), --acct=new (as at the first start).

signal changed                              # coins, gems or something owned

const COIN := &"coin"
const GEM := &"gem"
const CUR_NAME := {COIN: "코인", GEM: "보석"}
const V := 1
const ENDED_KEPT := 60                      # days a finished run is remembered
const MOST := 1_000_000_000_000             # no number of the document is larger (a damaged one must not run over when they are added)

var dev: String = ""
var d: Dictionary = {}


func _ready() -> void:
	dev = String(Save.acct_raw.get("dev", ""))
	if dev.length() != 8:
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


## What Save writes.
func pack() -> Dictionary:
	return {"dev": dev, "doc": d}


# --- money -------------------------------------------------------------------------------------------------

func have(cur: StringName) -> int:
	var n := 0
	var by: Dictionary = d.w.get(String(cur), {})
	for k: String in by:
		n += int(by[k][0]) - int(by[k][1])
	return maxi(0, n)


func coins() -> int:
	return have(COIN)


func gems() -> int:
	return have(GEM)


func _count(cur: StringName, at: int, n: int) -> void:
	var by: Dictionary = (d.w as Dictionary).get_or_add(String(cur), {})
	var row: Array = by.get_or_add(dev, [0, 0])
	row[at] = int(row[at]) + n


## `n` more of a currency. (Kept with the next write; whoever closes a purchase writes at once.)
func give(cur: StringName, n: int) -> void:
	if n <= 0:
		return
	_count(cur, 0, n)
	touch()


## Pay `n` and get what `effect` does, both on the disk in the same write. False (and nothing happens): he has not enough.
## (No room on the phone: what he paid and what he got wait together for the next write. Neither is ever there without the other.)
func buy(cur: StringName, n: int, effect: Callable) -> bool:
	if n < 0 or have(cur) < n:
		return false
	_count(cur, 1, n)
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
	if v is float:
		return int(clampf(v, -float(MOST), float(MOST))) if is_finite(v) else 0
	return clampi(v, -MOST, MOST) if v is int else 0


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
	var season := _dict(s.get("season", {}))
	var moon := _dict(s.get("moon", {}))
	var ended := _names(s.get("ended", {}))
	var paid := _pairs(s.get("paid", {}))
	for k: String in paid.keys():
		if ended.has(k):
			paid.erase(k)
	return {
		"v": V, "w": w, "chars": _names(s.get("chars", {})), "orders": _names(s.get("orders", {})), "done": _names(s.get("done", {})),
		"ended": ended, "paid": paid, "stats": stats, "best": _nums(s.get("best", {})),
		"day": _span(s.get("day", {})), "week": _span(s.get("week", {})),
		"season": {"n": maxi(0, _int(season.get("n", 0))), "xp": maxi(0, _int(season.get("xp", 0))), "paid": _flag(season.get("paid", false)), "got": _names(season.get("got", {}))},
		"moon": {"until": maxi(0, _int(moon.get("until", 0))), "last": maxi(0, _int(moon.get("last", 0)))},
		"noads": _flag(s.get("noads", false)),
		"job": String(s.get("job", "")) if s.get("job", "") is String or s.get("job", "") is StringName else "", "job_at": maxi(0, _int(s.get("job_at", 0))),
	}


static func _both(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k: String in b:
		out[k] = maxi(int(out.get(k, 0)), int(b[k])) if b[k] is int and out.get(k, 0) is int else (b[k] if not out.has(k) or str(b[k]) > str(out[k]) else out[k])
	return out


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
	for key: String in ["chars", "orders", "done", "ended", "best"]:
		out[key] = _both(a[key], b[key])
	out.paid = _larger(a.paid, b.paid)
	for k: String in out.ended:
		out.paid.erase(k)
	for k: String in b.stats:
		out.stats[k] = _both(a.stats.get(k, {}), b.stats[k])
	out.day = _spans(a.day, b.day)
	out.week = _spans(a.week, b.week)
	if int(a.season.n) == int(b.season.n):
		out.season = {"n": int(a.season.n), "xp": maxi(int(a.season.xp), int(b.season.xp)), "paid": bool(a.season.paid) or bool(b.season.paid), "got": _both(a.season.got, b.season.got)}
	elif int(b.season.n) > int(a.season.n):
		out.season = b.season.duplicate(true)
	out.moon = {"until": maxi(int(a.moon.until), int(b.moon.until)), "last": maxi(int(a.moon.last), int(b.moon.last))}
	out.noads = bool(a.noads) or bool(b.noads)
	if int(b.job_at) > int(a.job_at) or (int(b.job_at) == int(a.job_at) and String(b.job) > String(a.job)):
		out.job = b.job
		out.job_at = b.job_at
	return out


## Another state of this account has come in (the cloud).
func take_in(doc: Dictionary) -> void:
	d = merged(d, doc)
	touch()


## ... or a different account altogether (he logged in on a phone somebody had played on as a guest).
func replace(doc: Dictionary) -> void:
	d = _clean(doc)
	touch()


## A run is over: no copy of it may be taken up again anywhere.
func end_run(rid: String) -> void:
	if rid == "":
		return
	var day := Cal.today()
	d.ended[rid] = day
	d.paid.erase(rid)
	for k: String in d.ended.keys():
		if day - int(d.ended[k]) > ENDED_KEPT:
			d.ended.erase(k)
	Save.soil()


func run_ended(rid: String) -> bool:
	return rid != "" and d.ended.has(rid)


## How far the run `rid` has been paid: [the last stage, the coins in all].
func run_paid(rid: String) -> Array:
	return d.paid.get(rid, [0, 0]) if rid != "" else [0, 0]


func mark_paid(rid: String, stage: int, n: int) -> void:
	if rid != "":
		d.paid[rid] = [stage, int(run_paid(rid)[1]) + n]
