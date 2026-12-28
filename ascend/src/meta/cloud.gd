class_name Cloud
## THE ACCOUNT AS THE SERVER KEEPS IT: one JSON document with everything a player would miss on a new phone. (Net carries it.)
##
##   v        the form of this document. One from a newer game is left alone (Net: old)
##   line     whose progress this is: a random word made with a new game. Two documents of one line are two states of the same progress
##            and are merged; one of another line has REPLACED it (the player chose so when he logged in) and is taken as it is
##   acct     Acct.d
##   lands    [{"jobs", "done"}] as in Save. Merge: the further stage
##   codex    {"enemies", "jobs"}: sets. Merge: both together
##   skins    {"owned", "worn", "at"}: the set; what he has on, and since when (the later choice wins)
##   runs     [{"rid", "at", "v", "z"}] the runs in progress, of all his phones: `z` = the run's data, packed. Merge: by name, the later copy;
##            none that is over (Acct.d.ended)
## Not in it: the settings, the hints seen, the slots' order: those are the phone's.
##
## Everything that comes from outside goes through clean() first. A run is unpacked WITHOUT objects (bytes_to_var never makes one) and has
## to pass the same questions as a run's file (Save.sound_run).

const V := 1
const MOST := 90 * 1024                # bytes of the document (the server takes 96 KB from who has no ID): over that the oldest runs stay behind
const RUNS := 9                        # runs kept at most
const RUN_MOST := 1024 * 1024          # bytes a run may unpack to

static var worn: Dictionary = {}       # what he had on when it was looked at last, and since when (kept by Net)
static var worn_at: int = 0
static var _packed: Dictionary = {}    # rid -> [at, z]: a run that has not changed is not packed again


# --- this phone's state ----------------------------------------------------------------------------------------

static func build(line: String) -> Dictionary:
	Season.roll()
	Acct.fold()
	var skins := Skins.pack()
	if skins.worn != worn:
		worn = skins.worn
		worn_at = maxi(Cal.now(), worn_at + 1)       # (a clock that was set back: it is still the later choice)
	var runs: Array = []
	for n in range(1, Save.SLOTS + 1):
		var d := Save.slot_run(n)
		if not d.is_empty():
			runs.append({"rid": String(d.get("rid", "")), "at": int(d.get("at", 0)), "v": int(d.get("v", 0)), "z": _pack(d)})
	return clean({
		"v": V, "line": line, "acct": Acct.d, "lands": Save.lands, "codex": {"enemies": Save.seen_enemies, "jobs": Save.seen_jobs},
		"skins": {"owned": skins.owned, "worn": worn, "at": worn_at}, "runs": runs,
	})


static func _pack(d: Dictionary) -> String:
	var rid := String(d.get("rid", ""))
	var at := int(d.get("at", 0))
	var had: Array = _packed.get(rid, [])
	if had.is_empty() or int(had[0]) != at:
		had = [at, Marshalls.raw_to_base64(var_to_bytes(d).compress(FileAccess.COMPRESSION_DEFLATE))]
		if _packed.size() > RUNS:
			_packed.clear()
		_packed[rid] = had
	return had[1]


static func _unpack(z: String) -> Dictionary:
	var raw := Marshalls.base64_to_raw(z)
	if raw.is_empty():
		return {}
	raw = raw.decompress_dynamic(RUN_MOST, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() < 8:
		return {}
	var d: Variant = bytes_to_var(raw)
	return d if d is Dictionary else {}


# --- the document -------------------------------------------------------------------------------------------------

static func _dict(v: Variant) -> Dictionary:
	return (v as Dictionary) if v is Dictionary else {}


static func _word(v: Variant) -> String:
	return String(v) if v is String or v is StringName else ""


static func _names(v: Variant) -> Dictionary:
	var out := {}
	for k: Variant in _dict(v):
		if (k is String or k is StringName) and v[k] is bool and v[k]:
			out[String(k)] = true
	return out


## Anything as a whole document of the form above.
static func clean(v: Variant) -> Dictionary:
	var s := _dict(v)
	var lands: Array = []
	var from: Array = s.lands if s.get("lands") is Array else []
	for i in Land.COUNT:
		var row := _dict(from[i]) if i < from.size() else {}
		var jobs := {}
		for id: Variant in _dict(row.get("jobs", {})):
			if id is String or id is StringName:
				jobs[String(id)] = clampi(Acct._int(row.jobs[id]), 0, Land.STAGES)
		lands.append({"jobs": jobs, "done": Acct._flag(row.get("done", false))})
	var codex := _dict(s.get("codex", {}))
	var skins := _dict(s.get("skins", {}))
	var on := {}
	for place: String in Skins.SLOT_ID:
		var id := _word(_dict(skins.get("worn", {})).get(place, ""))
		if id != "":
			on[place] = id
	var runs: Array = []
	for r: Variant in (s.runs if s.get("runs") is Array else []):
		var rid := _word(_dict(r).get("rid", ""))
		if rid.length() == 16 and rid.is_valid_hex_number() and _word(r.get("z", "")) != "":
			runs.append({"rid": rid, "at": maxi(0, Acct._int(r.get("at", 0))), "v": Acct._int(r.get("v", 0)), "z": _word(r.z)})
	var out := {
		"v": Acct._int(s.get("v", 0)), "line": _word(s.get("line", "")), "acct": Acct._clean(s.get("acct", {})), "lands": lands,
		"codex": {"enemies": _names(codex.get("enemies", {})), "jobs": _names(codex.get("jobs", {}))},
		"skins": {"owned": _names(skins.get("owned", {})), "worn": on, "at": maxi(0, Acct._int(skins.get("at", 0)))},
	}
	out["runs"] = _runs(runs, out.acct.ended)
	return out


## The runs of a list: each once (its later copy), none that is over, the latest RUNS of them, in the order of their names.
static func _runs(all: Array, ended: Dictionary) -> Array:
	var by := {}
	for r: Dictionary in all:
		if not ended.has(r.rid) and (not by.has(r.rid) or _later(r, by[r.rid])):
			by[r.rid] = r
	var out: Array = by.values()
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return _later(p, q))
	out.resize(mini(out.size(), RUNS))
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return String(p.rid) < String(q.rid))
	return out


static func _later(p: Dictionary, q: Dictionary) -> bool:
	if p.at != q.at:
		return p.at > q.at
	return p.z > q.z if p.rid == q.rid else p.rid > q.rid


## Two states of the same progress as one. The order does not matter, nor how often it is done.
static func merged(x: Dictionary, y: Dictionary) -> Dictionary:
	var a := clean(x)
	var b := clean(y)
	var out := a.duplicate()
	out.v = maxi(a.v, b.v)
	out.line = a.line if a.line >= b.line else b.line       # (they are the same, or one has none yet)
	out.acct = Acct.merged(a.acct, b.acct)
	for i in Land.COUNT:
		out.lands[i] = {"jobs": Acct._both(a.lands[i].jobs, b.lands[i].jobs), "done": a.lands[i].done or b.lands[i].done}
	out.codex = {"enemies": a.codex.enemies.merged(b.codex.enemies), "jobs": a.codex.jobs.merged(b.codex.jobs)}
	var later: Dictionary = b.skins if b.skins.at > a.skins.at or (b.skins.at == a.skins.at and str(b.skins.worn) > str(a.skins.worn)) else a.skins
	out.skins = {"owned": a.skins.owned.merged(b.skins.owned), "worn": later.worn, "at": later.at}
	out.runs = _runs(a.runs + b.runs, out.acct.ended)
	return out


## The document as it is sent: always the same words for the same state, so that two can be compared.
static func text(doc: Dictionary) -> String:
	var s := JSON.stringify(doc, "", true)
	while s.length() > MOST and not doc.runs.is_empty():
		var old: Dictionary = doc.runs[0]
		for r: Dictionary in doc.runs:
			old = r if _later(old, r) else old
		doc.runs.erase(old)
		s = JSON.stringify(doc, "", true)
	return s


# --- ... taken over by this phone ---------------------------------------------------------------------------------

## A state of THIS progress comes in: what is more in it is his from now on. `playing`: a run is on; its slot is left alone, and so is
## what he wears. Returns whether the home page has something new to say.
static func take(doc: Dictionary, playing: bool) -> bool:
	var news := false
	Season.roll()
	var more: bool = Acct.merged(Acct.d, doc.acct) != Acct.d
	if more:
		Acct.take_in(doc.acct)
	for i in Land.COUNT:
		var row := Save.lands[i]
		var jobs := Acct._both(row.jobs, doc.lands[i].jobs)
		var done: bool = row.done or doc.lands[i].done
		news = news or jobs != row.jobs or done != row.done
		row.jobs = jobs
		row.done = done
	var met := Save.seen_enemies.size() + Save.seen_jobs.size()
	Save.seen_enemies = Save.seen_enemies.merged(doc.codex.enemies)
	Save.seen_jobs = Save.seen_jobs.merged(doc.codex.jobs)
	var skins := Skins.pack()
	var own: Dictionary = skins.owned.merged(doc.skins.owned)
	var dress: bool = not playing and int(doc.skins.at) > worn_at and doc.skins.worn != skins.worn
	if dress:
		worn = doc.skins.worn
		worn_at = doc.skins.at
	if dress or own.size() > skins.owned.size():
		Skins.unpack(own, worn if dress else skins.worn)
		more = true
	news = _place(doc.runs, playing) or news
	if more or news or met < Save.seen_enemies.size() + Save.seen_jobs.size():
		Save.write()
	return news


## Another progress altogether takes the place of the one on this phone.
static func put(doc: Dictionary) -> void:
	Acct.replace(doc.acct)
	for i in Land.COUNT:
		Save.lands[i] = doc.lands[i].duplicate(true)
	Save.seen_enemies = doc.codex.enemies.duplicate()
	Save.seen_jobs = doc.codex.jobs.duplicate()
	Skins.unpack(doc.skins.owned, doc.skins.worn)
	worn = Skins.pack().worn
	worn_at = doc.skins.at
	for n in range(1, Save.SLOTS + 1):
		Save.put_run(n, {})
	_place(doc.runs, false)
	if not Save.land_open(Save.land):
		Save.land = 1
	Save.write()


## The runs of the document into the slots: a later copy of one that lies there, others where there is room. None of the player's own is
## ever pushed out: a run that finds no place stays in the cloud until there is one.
static func _place(runs: Array, playing: bool) -> bool:
	var news := false
	var at := {}                            # rid -> its slot
	for n in range(1, Save.SLOTS + 1):
		var d := Save.slot_run(n)
		var rid := String(d.get("rid", ""))
		if playing and n == Save.slot:
			at[rid] = 0
		elif Acct.run_ended(rid):
			Save.put_run(n, {})
			news = true
		elif not d.is_empty():
			at[rid] = n
	var late := runs.duplicate()
	late.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return _later(p, q))
	for r: Dictionary in late:
		var n: int = at.get(r.rid, -1)
		if n == 0 or Acct.run_ended(r.rid) or (n > 0 and int(Save.slot_run(n).get("at", 0)) >= int(r.at)):
			continue
		if n < 0:
			for k in range(Save.SLOTS, 0, -1):
				if Save.slot_run(k).is_empty() and not (playing and k == Save.slot):
					n = k
			if n < 0:
				continue
		var d := Save.sound_run(_unpack(r.z))
		if d.is_empty() or String(d.rid) != r.rid:
			continue                             # (of a newer game, or damaged: it stays where it is)
		_packed[r.rid] = [int(d.get("at", 0)), r.z]
		Save.put_run(n, d)
		news = true
	if news and not playing and not Save.saved().is_empty():
		Save.use_slot(Save.saved()[0])       # (the home page speaks of the latest)
	return news


# --- what is in it, for the page that asks which of two is to be kept --------------------------------------------------

## Is there anything in it that somebody would miss?
static func blank(doc: Dictionary) -> bool:
	if not doc.runs.is_empty() or not doc.skins.owned.is_empty() or not doc.acct.chars.is_empty() or not doc.acct.orders.is_empty():
		return false
	for row: Dictionary in doc.lands:
		if not row.jobs.is_empty():
			return false
	for cur: String in doc.acct.w:
		for dev: String in doc.acct.w[cur]:
			if int(doc.acct.w[cur][dev][0]) > 0:
				return false
	return true


## {"coins", "gems", "jobs", "skins": all he has, the free ones too, as their pages count them, "runs", "land", "stage": the furthest land
## he has fought in and how far, "paid": he bought something with money}
static func summary(doc: Dictionary) -> Dictionary:
	var out := {"coins": Acct.sum(doc.acct, Acct.COIN), "gems": Acct.sum(doc.acct, Acct.GEM), "jobs": 0, "skins": 0, "runs": doc.runs.size(),
		"land": 0, "stage": 0, "paid": not doc.acct.orders.is_empty()}
	for id in JobDB.playable():
		out.jobs += 1 if JobDB.rarity(id) == Rarity.COMMON or doc.acct.chars.has(String(id)) else 0
	for r in Skins.LIST:
		out.skins += 1 if r.from == &"free" or String(r.id) in doc.skins.owned else 0
	for i in Land.COUNT:
		var far := 0
		for id: String in doc.lands[i].jobs:
			far = maxi(far, int(doc.lands[i].jobs[id]))
		if far > 0:
			out.land = i + 1
			out.stage = far
	return out
