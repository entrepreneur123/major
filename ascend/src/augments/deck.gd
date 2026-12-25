class_name Deck
extends RefCounted
## Builds the hands of augment cards for every round and applies the chosen card.
##
## CARD (Dictionary) — what the UI receives:
##   "id": String           unique in a hand ("job:ninja", "legacy:pirate:blast", "stat:atk:1", "prism:twin")
##   "kind": String         "job" | "legacy" | "stat" | "prism" | "locked"
##   "name": String         card title
##   "glyph": String        one heavy Hangul syllable (the icon)
##   "head": String         small heading chip ("닌자", "해적 유산 · 특성", "희귀", "프리즘")
##   "tier": int            0 일반 | 1 희귀 | 2 영웅 (stat cards; 0 otherwise)
##   "value": String        big value text ("+15%"), "" when the card has none
##   "lines": Array[String] body copy, ≤ 4 short lines
##   "delta": String        "공격력 8.5 → 9.8" (stat cards), "" otherwise
##   "detail": String       longer text for the detail strip
##   "group": String        "공" | "방" | "유" | ""
##   "count": int           how many times this stat card is already owned
##   "job_id": StringName   job / legacy cards
##   "locked": bool         filler card that cannot be picked (jobs not in the prototype yet)
##   "float": String        text floated above the player after the pick
##   "apply": Callable      func(p: Player) -> void
## Rules: 5 cards per round; one reroll per run (owned by the Director).

const TIER_NAME: Array[String] = ["일반", "희귀", "영웅"]
const ROMAN: Array[String] = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

## mods: [stat, 일반, 희귀, 영웅]
const STAT_CARDS: Array[Dictionary] = [
	{"id": &"atk", "name": "강격", "group": "공", "weight": 10.0, "glyph": "강", "mods": [[&"atk", 0.10, 0.15, 0.20]], "text": "공격력 +{a}%."},
	{"id": &"aspd", "name": "신속", "group": "공", "weight": 10.0, "glyph": "신", "mods": [[&"aspd", 0.12, 0.18, 0.25]], "text": "공격 속도 +{a}%."},
	{"id": &"hp", "name": "강골", "group": "방", "weight": 10.0, "glyph": "골", "mods": [[&"max_hp", 0.15, 0.22, 0.30]], "text": "최대 체력 +{a}%.\n늘어난 만큼 바로 회복."},
	{"id": &"move", "name": "질풍", "group": "유", "weight": 10.0, "glyph": "풍", "mods": [[&"move", 0.10, 0.15, 0.20], [&"dash_cdr", 0.06, 0.09, 0.12]], "text": "이동 속도 +{a}%.\n대시 쿨타임 -{b}%."},
	{"id": &"def", "name": "철갑", "group": "방", "weight": 10.0, "glyph": "철", "mods": [[&"def", 0.10, 0.15, 0.20]], "text": "받는 피해 -{a}%."},
	{"id": &"crit", "name": "예리", "group": "공", "weight": 10.0, "glyph": "예", "mods": [[&"crit", 0.12, 0.18, 0.25]], "text": "치명타 확률 +{a}%."},
	{"id": &"crit_dmg", "name": "파쇄", "group": "공", "weight": 10.0, "glyph": "쇄", "mods": [[&"crit_dmg", 0.30, 0.45, 0.65]], "text": "치명타 피해 +{a}%.", "min_crit": 0.15},
	{"id": &"haste", "name": "가속", "group": "유", "weight": 10.0, "glyph": "가", "mods": [[&"haste", 0.20, 0.30, 0.40]], "text": "스킬 쿨타임이\n{a}% 빨리 돈다."},
	{"id": &"ls", "name": "흡혈", "group": "방", "weight": 10.0, "glyph": "흡", "mods": [[&"lifesteal", 0.02, 0.03, 0.045]], "text": "직접 준 피해의\n{a}%만큼 회복."},
	{"id": &"fury", "name": "맹공", "group": "공", "weight": 7.0, "glyph": "맹", "mods": [[&"atk", 0.05, 0.07, 0.10], [&"aspd", 0.06, 0.09, 0.13]], "text": "공격력 +{a}%.\n공격 속도 +{b}%."},
	{"id": &"grit", "name": "근성", "group": "방", "weight": 7.0, "glyph": "근", "mods": [[&"max_hp", 0.08, 0.12, 0.18], [&"regen", 0.003, 0.0045, 0.007]], "text": "최대 체력 +{a}%.\n초당 체력 {b}% 재생."},
	{"id": &"wave", "name": "파동", "group": "공", "weight": 7.0, "glyph": "파", "mods": [[&"area", 0.10, 0.15, 0.22], [&"atk", 0.04, 0.06, 0.09]], "text": "공격 범위 +{a}%.\n공격력 +{b}%."},
]

## Jobs planned for the full game, shown as locked filler so the hand keeps its 5-card format.
const LOCKED_JOBS: Array[String] = ["기사", "궁수", "해커", "메딕", "집행자", "드라이버"]

var rng := RandomNumberGenerator.new()
var stat_counts: Dictionary = {}          # card id -> times picked
var prisms_owned: Array[StringName] = []
var _hero_history: Array[bool] = []       # did each past stat round show a 영웅 card?


func _init() -> void:
	rng.seed = G.seed_base + 4242


# --- public --------------------------------------------------------------------------------------------

func hand(round_kind: int, stage: int, p: Player) -> Array:
	match round_kind:
		Cfg.Round.JOB:
			var hj := _job_hand()
			return hj if _pickable(hj) > 0 else []
		Cfg.Round.SUBJOB:
			var h := _legacy_hand(p)
			return h if _pickable(h) > 0 else _stat_hand(stage, p, [], true)
		Cfg.Round.PRISM:
			var h2 := _prism_hand([])
			return h2 if not h2.is_empty() else _stat_hand(stage, p, [], true)
		Cfg.Round.STAT:
			return _stat_hand(stage, p, [], true)
	return []


## Can a reroll show at least one card that is not in `shown`?
func can_reroll(round_kind: int, _stage: int, p: Player, shown: Array) -> bool:
	if shown.is_empty():
		return false
	match String(shown[0].get("kind", "")):
		"stat":
			return true
		"prism":
			return Prisms.LIST.size() - prisms_owned.size() - shown.size() > 0
	if round_kind == Cfg.Round.STAT:
		return true
	return false


## A fresh hand that avoids the cards in `shown`. [] when nothing new can be offered.
func reroll(round_kind: int, stage: int, p: Player, shown: Array) -> Array:
	if not can_reroll(round_kind, stage, p, shown):
		return []
	if String(shown[0].get("kind", "")) == "prism":
		var skip: Array[StringName] = []
		for c: Dictionary in shown:
			skip.append(c.prism_id)
		return _prism_hand(skip)
	return _stat_hand(stage, p, shown, false)


func apply(card: Dictionary, p: Player) -> void:
	if card.get("locked", false):
		return
	var fn: Callable = card.get("apply", Callable())
	if fn.is_valid():
		fn.call(p)


static func _pickable(cards: Array) -> int:
	var n := 0
	for c: Dictionary in cards:
		if not c.get("locked", false):
			n += 1
	return n


# --- job / legacy ----------------------------------------------------------------------------------------

func _job_hand() -> Array:
	var out: Array = []
	for jid in JobDB.playable():
		var job := JobDB.create(jid)
		if job == null:
			continue
		var lines: Array[String] = job.card_lines()
		out.append({
			"id": "job:%s" % jid, "kind": "job", "name": job.name, "glyph": job.glyph, "head": job.tags, "tier": 0, "value": "",
			"title": job.title, "lines": lines, "delta": "", "detail": job.tagline, "group": "", "count": 0, "job_id": jid,
			"float": job.name, "apply": func(p: Player) -> void: p.set_job(JobDB.create(jid)),
		})
	var i := 0
	while out.size() < Cfg.CARDS_PER_ROUND and i < LOCKED_JOBS.size():
		out.append(_locked(LOCKED_JOBS[i], "직업"))
		i += 1
	return out


func _legacy_hand(p: Player) -> Array:
	var out: Array = []
	var kind_name := {"trait": "특성", "basic": "평타", "skill": "스킬"}
	for jid in JobDB.playable():
		if p.job != null and jid == p.job.id:
			continue
		var job := JobDB.create(jid)
		if job == null:
			continue
		for entry: Dictionary in job.legacies():
			var lines: Array[String] = [String(entry.get("desc", ""))]
			out.append({
				"id": "legacy:%s:%s" % [jid, entry.id], "kind": "legacy", "name": entry.name, "glyph": job.glyph,
				"head": "%s 유산 · %s" % [job.name, kind_name.get(entry.get("kind", "trait"), "특성")], "tier": 0, "value": "",
				"lines": lines, "delta": "", "detail": String(entry.get("detail", entry.get("desc", ""))), "group": "", "count": 0,
				"job_id": jid, "float": "%s 유산" % job.name,
				"apply": func(pl: Player) -> void: pl.set_legacy(JobDB.create(jid), entry),
			})
	var i := 0
	while out.size() < Cfg.CARDS_PER_ROUND and i < LOCKED_JOBS.size():
		out.append(_locked(LOCKED_JOBS[i], "유산"))
		i += 1
	return out


func _locked(job_name: String, what: String) -> Dictionary:
	var lines: Array[String] = ["정식 버전에서 열린다."]
	return {
		"id": "locked:%s:%s" % [what, job_name], "kind": "locked", "locked": true, "name": job_name, "glyph": job_name.substr(0, 1),
		"head": "준비 중", "tier": 0, "value": "", "lines": lines, "delta": "", "detail": "프로토타입에는 닌자와 해적만 들어 있다.",
		"group": "", "count": 0, "float": "",
	}


# --- stat cards ------------------------------------------------------------------------------------------

func _eligible(p: Player) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in STAT_CARDS:
		if c.has("min_crit") and p.stats.get_stat(&"crit") < float(c.min_crit) - 0.0001:
			continue
		var ok := true
		for m: Array in c.mods:
			var stat: StringName = m[0]
			if not Stats.CAPS.has(stat):
				continue
			var gain := _gain(p, stat, float(m[1]))
			if gain[1] < gain[0] * 0.5 - 0.00001:
				ok = false
		if ok:
			out.append(c)
	return out


## [uncapped gain, gain after the cap] of adding `value` to `stat`.
func _gain(p: Player, stat: StringName, value: float) -> Array[float]:
	var s := p.stats
	var now_raw := s.uncapped(stat)
	var now := s.get_stat(stat)
	s.add(&"__sim", stat, value, "card")
	var raw := s.uncapped(stat)
	var capped := s.get_stat(stat)
	s.remove(&"__sim")
	return [raw - now_raw, capped - now]


func _roll_tier(r: int) -> int:
	var hero := minf(8.0 + 3.0 * r, 26.0)
	var rare := minf(32.0 + 2.0 * r, 44.0)
	var x := rng.randf() * 100.0
	if x < hero:
		return 2
	return 1 if x < hero + rare else 0


func _draw(pool: Array[Dictionary], taken: Array[StringName], group: String = "") -> Dictionary:
	var cands: Array[Dictionary] = []
	var weights: Array = []
	for c in pool:
		if c.id in taken or (group != "" and c.group != group):
			continue
		cands.append(c)
		weights.append(float(c.weight))
	var i := Mx.weighted(rng, weights)
	return cands[i] if i >= 0 else {}


func _stat_hand(stage: int, p: Player, shown: Array, record: bool) -> Array:
	var r := Cfg.stat_round_index(stage)
	var elig := _eligible(p)
	var shown_ids: Array[StringName] = []
	var shown_pairs: Array[String] = []
	for c: Dictionary in shown:
		if c.get("kind", "") == "stat":
			shown_ids.append(c.stat_id)
			shown_pairs.append("%s:%d" % [c.stat_id, c.tier])
	var pool: Array[Dictionary] = []
	for c in elig:
		if not (c.id in shown_ids):
			pool.append(c)
	var picks: Array[Dictionary] = []
	var taken: Array[StringName] = []
	while picks.size() < Cfg.CARDS_PER_ROUND:
		var c := _draw(pool, taken)
		if c.is_empty():
			break
		picks.append(c)
		taken.append(c.id)
	var tiers: Array[int] = []
	for i in picks.size():
		tiers.append(_roll_tier(r))
	# guarantees: at least one 공 and one 방 card
	if picks.size() == Cfg.CARDS_PER_ROUND:
		if not _has_group(picks, "공"):
			var c1 := _draw(pool, taken, "공")
			if not c1.is_empty():
				taken.erase(picks[4].id)
				picks[4] = c1
				taken.append(c1.id)
		if not _has_group(picks, "방"):
			var c2 := _draw(pool, taken, "방")
			if not c2.is_empty():
				var slot := 3
				if picks[3].group == "공" and _count_group(picks, "공") == 1:
					slot = 2
				taken.erase(picks[slot].id)
				picks[slot] = c2
				taken.append(c2.id)
	# rarity fix-ups
	var heroes := 0
	for i in tiers.size():
		if tiers[i] == 2:
			heroes += 1
			if heroes > 2:
				tiers[i] = 1
	if not tiers.is_empty():
		if tiers.max() < 1:
			tiers[0] = 1
		var recent_hero := false
		for k in range(maxi(0, _hero_history.size() - 2), _hero_history.size()):
			recent_hero = recent_hero or _hero_history[k]
		if tiers.max() < 2 and not recent_hero and _hero_history.size() >= 2:
			tiers[0] = 2
	var out: Array = []
	var pairs: Array[String] = []
	for i in picks.size():
		out.append(_stat_card(picks[i], tiers[i], p))
		pairs.append("%s:%d" % [picks[i].id, tiers[i]])
	# fewer than 5 distinct ids: fill with eligible ids at a tier not already offered
	var guard := 0
	while out.size() < Cfg.CARDS_PER_ROUND and guard < 60 and not elig.is_empty():
		guard += 1
		var c3: Dictionary = elig[rng.randi() % elig.size()]
		var t := rng.randi() % 3
		var key := "%s:%d" % [c3.id, t]
		if key in pairs or key in shown_pairs:
			continue
		pairs.append(key)
		out.append(_stat_card(c3, t, p))
	if record:
		var any_hero := false
		for c4: Dictionary in out:
			any_hero = any_hero or int(c4.tier) == 2
		_hero_history.append(any_hero)
	return out


static func _has_group(picks: Array[Dictionary], g: String) -> bool:
	return _count_group(picks, g) > 0


static func _count_group(picks: Array[Dictionary], g: String) -> int:
	var n := 0
	for c in picks:
		if c.group == g:
			n += 1
	return n


static func pct(v: float) -> String:
	var s := "%.2f" % (v * 100.0)
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	return s


func _stat_card(c: Dictionary, tier: int, p: Player) -> Dictionary:
	var sid: StringName = c.id
	var mods: Array = c.mods
	var a := float(mods[0][1 + tier])
	var text: String = String(c.text).replace("{a}", pct(a))
	if mods.size() > 1:
		text = text.replace("{b}", pct(float(mods[1][1 + tier])))
	var lines: Array[String] = []
	for ln in text.split("\n"):
		lines.append(ln)
	var stat: StringName = mods[0][0]
	var before := p.stats.get_stat(stat)
	var gain := _gain(p, stat, a)
	var capped := gain[1] < gain[0] - 0.00001
	var delta := "%s %s → %s%s" % [Stats.LABEL.get(stat, ""), Stats.fmt(stat, before), Stats.fmt(stat, before + gain[1]), " (상한)" if capped else ""]
	var count := int(stat_counts.get(sid, 0))
	var applied: Array = []
	for m: Array in mods:
		applied.append([m[0], float(m[1 + tier])])
	return {
		"id": "stat:%s:%d" % [sid, tier], "kind": "stat", "stat_id": sid, "name": c.name, "glyph": c.glyph, "head": TIER_NAME[tier],
		"tier": tier, "value": "+%s%%" % pct(a), "lines": lines, "delta": delta, "detail": text.replace("\n", " "), "group": c.group,
		"count": count, "float": "%s %s" % [c.name, ROMAN[mini(count + 1, 10)]],
		"apply": func(pl: Player) -> void:
			stat_counts[sid] = int(stat_counts.get(sid, 0)) + 1
			for m2: Array in applied:
				pl.stats.add(StringName("card_%s" % sid), m2[0], m2[1], "card"),
	}


# --- prisms ----------------------------------------------------------------------------------------------

func _prism_hand(skip: Array[StringName]) -> Array:
	var pool: Array[Dictionary] = []
	for d in Prisms.LIST:
		if not (d.id in prisms_owned) and not (d.id in skip):
			pool.append(d)
	if pool.is_empty():
		return []
	var picks: Array[Dictionary] = []
	var left := pool.duplicate()
	while picks.size() < Cfg.CARDS_PER_ROUND and not left.is_empty():
		var i := rng.randi() % left.size()
		picks.append(left[i])
		left.remove_at(i)
	# hold 1 or 2 defensive prisms
	if picks.size() == Cfg.CARDS_PER_ROUND:
		var defs := 0
		for d2 in picks:
			if d2.get("group", "공") == "방":
				defs += 1
		var want := ""
		if defs == 0:
			want = "방"
		elif defs >= 3:
			want = "공"
		if want != "":
			var cands: Array[Dictionary] = []
			for d3 in left:
				if d3.get("group", "공") == want:
					cands.append(d3)
			if not cands.is_empty():
				var slot := 4
				if want == "공":
					for k in range(4, -1, -1):
						if picks[k].get("group", "공") == "방":
							slot = k
							break
				picks[slot] = cands[rng.randi() % cands.size()]
	var out: Array = []
	for d4 in picks:
		out.append(_prism_card(d4))
	return out


func _prism_card(d4: Dictionary) -> Dictionary:
	var pid: StringName = d4.id
	var lines: Array[String] = []
	for ln in String(d4.get("text", "")).split("\n"):
		lines.append(ln)
	return {
		"id": "prism:%s" % pid, "kind": "prism", "prism_id": pid, "name": d4.name, "glyph": d4.get("glyph", String(d4.name).substr(0, 1)),
		"head": "프리즘 · %s" % d4.get("chip", ""), "tier": 0, "value": "", "lines": lines, "delta": "",
		"detail": String(d4.get("detail", d4.get("text", ""))).replace("\n", " "), "group": d4.get("group", "공"), "count": 0,
		"float": d4.name,
		"apply": func(pl: Player) -> void:
			prisms_owned.append(pid)
			Prisms.apply(pid, pl),
	}


## Test tool (--grant=prism:twin,stat:atk:2,legacy:pirate:<id>): build one card by id, {} if unknown.
func debug_card(card_id: String, p: Player) -> Dictionary:
	var parts := card_id.split(":")
	match parts[0]:
		"prism":
			for d in Prisms.LIST:
				if String(d.id) == parts[1]:
					return _prism_card(d)
		"stat":
			for c in STAT_CARDS:
				if String(c.id) == parts[1]:
					return _stat_card(c, clampi(int(parts[2]) if parts.size() > 2 else 0, 0, 2), p)
		"legacy":
			for c2: Dictionary in _legacy_hand(p):
				if String(c2.id) == card_id:
					return c2
		"job":
			for c3: Dictionary in _job_hand():
				if String(c3.id) == card_id:
					return c3
	return {}
