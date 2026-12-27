class_name CodexCards
## Every augment card of the game as ONE flat list, for the codex (도감 · 증강).
##
## The cards live where the game deals them from — Deck.cards() (the plain stats and the rule cards),
## Prisms.LIST, each job's legacies() and traits(). This file only READS those tables and turns each
## card into an ENTRY the codex can show without knowing where it came from:
##   "id": String        "stat:atk" | "prism:twin" | "legacy:pirate:keg" | "trait:chain:<id>"
##   "kind": int         STAT | PRISM | LEGACY | TRAIT (the codex's filter)
##   "name": String
##   "rows": Array       [{"grade": int, "lines": Array[String]}, …] — what it does, one row per grade
##   "most": Array[String]   what any number of copies come to at most (ordinary cards; CardNotes.most)
##                       it can come in (a stat card: 일반 / 희귀 / 영웅 with that grade's numbers)
##   "where": String     one line on how it is met ("증강 라운드", "닌자의 유산 · 스킬", "사슬꾼 전용")
##   "detail": String    the longer text ("" when the card has none)
##   "limits": Array[String]  where it ends, one line each (CardLimits; [] = nowhere)
##   "job_id": StringName   the job it belongs to (&"" for stat cards and prisms)
##   "card": Dictionary  the least a card needs for CardArt.draw (kind, ids, build)
## Nothing here is saved and nothing here deals a hand: a card added to a table shows up by itself.

enum { ALL, STAT, PRISM, LEGACY, TRAIT }

const FILTERS: Array[String] = ["전체", "강화", "프리즘", "유산", "전용"]
const LEGACY_KIND := {"trait": "특성", "basic": "평타", "skill": "스킬"}


static func all() -> Array[Dictionary]:
	var out := common()
	for jid: StringName in JobDB.playable():
		out.append_array(of_job(jid))
	return out


## Those that belong to no job ...
static func common() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in Deck.cards():
		var e := _stat(c)
		if not e.is_empty():
			out.append(e)
	for d: Dictionary in Prisms.LIST:
		out.append(_prism(d))
	return out


## ... and those of one job.
static func of_job(jid: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var job := JobDB.proto(jid)
	if job == null:
		return out
	for t: Dictionary in job.traits():
		out.append(_trait(jid, job, t))
	for l: Dictionary in job.legacies():
		out.append(_legacy(jid, job, l))
	return out


## How many entries each filter lets through (index = the filter).
static func counts(list: Array[Dictionary]) -> PackedInt32Array:
	var n := PackedInt32Array()
	n.resize(FILTERS.size())
	n[ALL] = list.size()
	for e in list:
		n[int(e.kind)] += 1
	return n


static func _stat(c: Dictionary) -> Dictionary:
	var mods: Array = c.get("mods", [])
	var lines: Array = c.get("lines", [])
	if mods.is_empty() or lines.is_empty():
		return {}
	# a card comes in as many grades as its mods carry numbers ([stat, 일반, 희귀, 영웅]); a card with a
	# "rarity" of its own and one number is that one grade
	var tiers := 3
	for m: Array in mods:
		tiers = mini(tiers, m.size() - 1)
	if tiers < 1:
		return {}
	var rows: Array[Dictionary] = []
	for tier in tiers:
		var ls: Array[String] = []
		for i in lines.size():
			ls.append(Deck._line(c, i, tier))
		rows.append({"grade": Rarity.clampr(int(c.get("rarity", tier)) if tiers == 1 else tier), "lines": ls})
	var sid := String(c.get("id", ""))
	return {
		"id": "stat:%s" % sid, "kind": STAT, "name": String(c.get("name", "")), "rows": rows,
		"where": "%s 스테이지" % String(Cfg.ROUND_LABEL[Cfg.Round.STAT]), "detail": CardNotes.of(StringName(sid)),
		"limits": CardLimits.of("stat:%s" % sid) + CardNotes.caps(c), "most": CardNotes.most(c), "job_id": &"",
		"card": {"kind": "stat", "stat_id": StringName(sid), "id": "stat:%s" % sid, "build": String(c.get("build", ""))},
	}


static func _prism(d: Dictionary) -> Dictionary:
	var ls: Array[String] = []
	for s: String in String(d.get("text", "")).split("\n", false):
		ls.append(s)
	var pid := String(d.get("id", ""))
	var where := "%s 스테이지" % String(Cfg.ROUND_LABEL[Cfg.Round.PRISM])
	if String(d.get("chip", "")) != "":
		where += " · 발동: %s" % String(d.chip)
	return {
		"id": "prism:%s" % pid, "kind": PRISM, "name": String(d.get("name", "")),
		"rows": [{"grade": Rarity.PRISM, "lines": ls}], "where": where, "detail": String(d.get("detail", "")),
		"limits": CardLimits.of("prism:%s" % pid), "job_id": &"",
		"card": {"kind": "prism", "prism_id": StringName(pid), "id": "prism:%s" % pid, "build": String(d.get("build", ""))},
	}


## The grade is the one Deck._legacy_cards gives the card in a hand: an inherited skill is 영웅, the rest 희귀.
static func _legacy(jid: StringName, job: Job, l: Dictionary) -> Dictionary:
	var kind := String(l.get("kind", "trait"))
	var ls: Array[String] = [String(l.get("desc", ""))]
	var id := "legacy:%s:%s" % [jid, String(l.get("id", ""))]
	return {
		"id": id, "kind": LEGACY, "name": String(l.get("name", "")),
		"rows": [{"grade": Rarity.EPIC if kind == "skill" else Rarity.RARE, "lines": ls}],
		"where": "%s의 유산 · %s · 다른 직업이 부 직업으로 잇는다" % [job.name, String(LEGACY_KIND.get(kind, "특성"))],
		"detail": String(l.get("detail", "")), "limits": CardLimits.of(id), "job_id": jid,
		"card": {"kind": "legacy", "id": id, "job_id": jid, "build": String(l.get("build", ""))},
	}


static func _trait(jid: StringName, job: Job, t: Dictionary) -> Dictionary:
	var ls: Array[String] = []
	if t.has("lines"):
		for s: Variant in t.lines:
			ls.append(String(s))
	else:
		ls.append(String(t.get("desc", "")))
	var id := "trait:%s:%s" % [jid, String(t.get("id", ""))]
	return {
		"id": id, "kind": TRAIT, "name": String(t.get("name", "")),
		"rows": [{"grade": Rarity.clampr(int(t.get("rarity", Rarity.RARE))), "lines": ls}],
		"where": "%s 전용" % job.name, "detail": String(t.get("detail", "")), "limits": CardLimits.of(id), "job_id": jid,
		"card": {"kind": "trait", "id": id, "job_id": jid, "build": String(t.get("build", ""))},
	}
