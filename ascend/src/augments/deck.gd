class_name Deck
extends RefCounted
## Builds the hands of augment cards for every round and applies the chosen card.
##
## CARD (Dictionary) — what the UI receives:
##   "id": String           unique in a hand ("job:ninja", "job:wild:atk", "legacy:pirate:keg", "stat:atk:1", "prism:twin")
##   "kind": String         "job" | "legacy" | "stat" | "prism"
##   "name": String         card title
##   "glyph": String        one heavy Hangul syllable (the icon)
##   "head": String         small heading chip ("닌자", "해적 유산 · 특성", "희귀", "프리즘")
##   "tier": int            0 일반 | 1 희귀 | 2 영웅 (stat cards; 0 otherwise)
##   "rarity": int          the card's grade (Rarity.COMMON .. PRISM): a stat card's tier, 프리즘 for a prism,
##                          the job's own grade for a job card, 희귀 / 영웅 for an inherited trait / skill
##   "value": String        big value text ("+22%"), "" when the card has none
##   "lines": Array[String] body copy, ≤ 2 short lines. lines[0] is the card's SINGLE BEST LINE: a
##                          complete phrase that stands alone ("공격력 +22%"). A UI that shows one line shows this.
##   "delta": String        "공격력 8.5 → 10.4" (stat cards), "" otherwise
##   "mods": Array          stat cards: [[stat, value], ...] this card adds (StatSheet previews them)
##   "detail": String       longer text for the detail strip
##   "group": String        "공" | "방" | "유" | ""
##   "count": int           how many times this stat card is already owned
##   "job_id": StringName   job / legacy cards (&"" on a 방랑 card: the job is rolled when it is taken)
##   "build": String        the build it feeds: "평타" | "치명" | "스킬" | "특성" | "강적" | "생존" | "기동" | ""
##   "fit": bool            true = it leans the way this run is already going (the UI may mark it, or not)
##   "locked": bool         never set any more (kept so old readers still work): every card can be picked
##   "float": String        text floated above the player after the pick
##   "apply": Callable      func(p: Player) -> void
##
## HAND RULES — five cards per round, one reroll per run (the Director owns the counter):
##   job round (1)      every playable job once, then 방랑 cards up to five: a random job plus a 희귀
##                      stat card. No filler that cannot be picked. No reroll: every job is on the table.
##   sub-job round (4)  the legacies of every other playable job (with more than five, at least two per
##                      job), then 희귀 stat cards up to five. A reroll re-deals what can change.
##   stat rounds        five different stats, at least one 공 and one 방, from the second stat round on
##                      one that is already owned. The tiers of a round are FIXED by TIER_MIX (later
##                      rounds deal higher tiers) and are handed to cards that can use them: a stat near
##                      its cap never takes a high tier, a stat that would waste half a card is not dealt.
##                      Cards that feed what the run is already doing (Growth.fit) are a little more likely.
##   prism round (10)   five prisms, one or two of them defensive, leaning toward the build the same way.

const TIER_NAME: Array[String] = ["일반", "희귀", "영웅"]
const ROMAN: Array[String] = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

## One card = one direction. mods: [stat, 일반, 희귀, 영웅]; lines: {0} / {1} are the numbers of mods 0 / 1,
## and the first line is the card's single best line.
const STAT_CARDS: Array[Dictionary] = [
	{"id": &"atk", "name": "공격력 강화", "group": "공", "build": "", "weight": 10.0, "glyph": "강",
		"mods": [[&"atk", 0.06, 0.09, 0.13]], "lines": ["공격력 +{0}%"]},
	{"id": &"aspd", "name": "공격 속도 강화", "group": "공", "build": "평타", "weight": 10.0, "glyph": "신",
		"mods": [[&"aspd", 0.07, 0.10, 0.15]], "lines": ["공격 속도 +{0}%"]},
	{"id": &"crit", "name": "치명타 강화", "group": "공", "build": "치명", "weight": 10.0, "glyph": "예",
		"mods": [[&"crit", 0.05, 0.08, 0.12], [&"crit_dmg", 0.10, 0.15, 0.22]], "lines": ["치명타 확률 +{0}%", "치명타 피해 +{1}%"]},
	{"id": &"skill", "name": "스킬 강화", "group": "공", "build": "스킬", "weight": 10.0, "glyph": "비",
		"mods": [[&"skill_dmg", 0.14, 0.20, 0.30]], "lines": ["스킬 피해 +{0}%"]},
	{"id": &"proc", "name": "특성 강화", "group": "공", "build": "특성", "weight": 10.0, "glyph": "여",
		"mods": [[&"proc_dmg", 0.14, 0.20, 0.30]], "lines": ["특성·프리즘 피해 +{0}%"]},
	{"id": &"hunt", "name": "보스 사냥", "group": "공", "build": "강적", "weight": 8.0, "glyph": "사",
		"mods": [[&"big_dmg", 0.14, 0.20, 0.30]], "lines": ["정예·보스에게 피해 +{0}%"]},
	{"id": &"wave", "name": "범위 확대", "group": "공", "build": "특성", "weight": 8.0, "glyph": "파",
		"mods": [[&"area", 0.06, 0.09, 0.13]], "lines": ["공격 범위 +{0}%"]},
	{"id": &"hp", "name": "체력 강화", "group": "방", "build": "생존", "weight": 10.0, "glyph": "골",
		"mods": [[&"max_hp", 0.08, 0.12, 0.18]], "lines": ["최대 체력 +{0}%", "늘어난 만큼 바로 회복"]},
	{"id": &"def", "name": "방어 강화", "group": "방", "build": "생존", "weight": 10.0, "glyph": "철",
		"mods": [[&"def", 0.05, 0.08, 0.11]], "lines": ["받는 피해 -{0}%"]},
	{"id": &"ls", "name": "처치 회복", "group": "방", "build": "생존", "weight": 10.0, "glyph": "흡",
		"mods": [[&"kill_heal", 0.0006, 0.0009, 0.0013]], "lines": ["처치할 때마다 체력 {0}% 회복"]},
	{"id": &"move", "name": "이동 속도 강화", "group": "유", "build": "기동", "weight": 7.0, "glyph": "풍",
		"mods": [[&"move", 0.05, 0.07, 0.10]], "lines": ["이동 속도 +{0}%"]},
	{"id": &"chain", "name": "처치 충전", "group": "유", "build": "스킬", "weight": 8.0, "glyph": "순",
		"mods": [[&"kill_cdr", 0.3, 0.4, 0.6]], "lines": ["처치할 때마다 스킬 쿨타임 -{0}초"]},
]

## Tiers dealt in a stat round, by stat round index (stage 7, 16, 19, 22, 25+): how many [일반, 희귀, 영웅].
const TIER_MIX: Array = [[2, 2, 1], [1, 3, 1], [0, 3, 2], [0, 3, 2], [0, 2, 3]]
const FILL_TIER := 1                # stat cards that fill a short sub-job hand
const WILD_FILL := false            # 방랑 cards pad the job round up to five (off: real jobs only)
const WILD_TIER := 1                # the stat card a 방랑 card carries
const WILD_BOONS: Array[StringName] = [&"atk", &"hp", &"aspd"]
const FIT_WEIGHT := 0.8             # a card that fully fits the build is this much more likely
const OWNED_WEIGHT := 1.25          # so is a stat that is already owned
const HALF := 0.5                   # a card must keep at least this much of its value under the cap

var rng := RandomNumberGenerator.new()
var stat_counts: Dictionary = {}          # card id -> times picked
var prisms_owned: Array[StringName] = []


func _init() -> void:
	rng.seed = G.seed_base + 4242


# --- public --------------------------------------------------------------------------------------------

func hand(round_kind: int, stage: int, p: Player) -> Array:
	Growth.attach(p)
	match round_kind:
		Cfg.Round.JOB:
			return _job_hand()
		Cfg.Round.SUBJOB:
			return _legacy_hand(stage, p, [])
		Cfg.Round.PRISM:
			var h2 := _prism_hand(p, [])
			return h2 if not h2.is_empty() else _stat_hand(stage, p, [], Cfg.CARDS_PER_ROUND, [])
		Cfg.Round.STAT:
			return _stat_hand(stage, p, [], Cfg.CARDS_PER_ROUND, [])
	return []


## Would a reroll change at least two cards of `shown`?
func can_reroll(round_kind: int, _stage: int, p: Player, shown: Array) -> bool:
	if shown.is_empty():
		return false
	match round_kind:
		Cfg.Round.JOB:
			return false
		Cfg.Round.SUBJOB:
			var fresh := 0
			for c: Dictionary in _legacy_cards(p):
				if not _has_id(shown, String(c.id)):
					fresh += 1
			for c2: Dictionary in shown:
				if c2.get("kind", "") == "stat":
					fresh += 1
			return fresh >= 2
		Cfg.Round.PRISM:
			if String(shown[0].get("kind", "")) == "prism":
				return Prisms.LIST.size() - prisms_owned.size() - shown.size() >= 2
	return true


## A fresh hand that avoids the cards in `shown`. [] when nothing new can be offered.
func reroll(round_kind: int, stage: int, p: Player, shown: Array) -> Array:
	if not can_reroll(round_kind, stage, p, shown):
		return []
	Growth.attach(p)
	match round_kind:
		Cfg.Round.SUBJOB:
			return _legacy_hand(stage, p, shown)
		Cfg.Round.PRISM:
			if String(shown[0].get("kind", "")) == "prism":
				var skip: Array[StringName] = []
				for c: Dictionary in shown:
					skip.append(c.prism_id)
				return _prism_hand(p, skip)
	return _stat_hand(stage, p, shown, Cfg.CARDS_PER_ROUND, [])


func apply(card: Dictionary, p: Player) -> void:
	if card.get("locked", false):
		return
	Growth.attach(p)
	var fn: Callable = card.get("apply", Callable())
	if fn.is_valid():
		fn.call(p)


static func _has_id(cards: Array, card_id: String) -> bool:
	for c: Dictionary in cards:
		if String(c.get("id", "")) == card_id:
			return true
	return false


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := rng.randi() % (i + 1)
		var tmp: Variant = list[i]
		list[i] = list[k]
		list[k] = tmp


# --- job / legacy ----------------------------------------------------------------------------------------

func _job_hand() -> Array:
	var out: Array = []
	for jid in JobDB.playable():
		var c := _job_card(jid)
		if not c.is_empty():
			out.append(c)
	if out.is_empty():
		return []
	# more jobs than slots: the hand is drawn by grade (a rarer job's card is dealt less often)
	if out.size() > Cfg.CARDS_PER_ROUND:
		var kept: Array = []
		while kept.size() < Cfg.CARDS_PER_ROUND and not out.is_empty():
			var weights: Array = []
			for c0: Dictionary in out:
				weights.append(Rarity.JOB_WEIGHT[Rarity.of_card(c0)])
			var pick := Mx.weighted(rng, weights)
			if pick < 0:
				break
			kept.append(out[pick])
			out.remove_at(pick)
		out = kept
	# No 방랑 filler while fewer than five jobs exist: the job round shows the real jobs and nothing else
	# (set WILD_FILL to bring the wild cards back).
	var i := 0
	while WILD_FILL and out.size() < Cfg.CARDS_PER_ROUND and i < WILD_BOONS.size():
		var w := _wild_card(WILD_BOONS[i])
		if not w.is_empty():
			out.append(w)
		i += 1
	return out


func _job_card(jid: StringName) -> Dictionary:
	var job := JobDB.create(jid)
	if job == null:
		return {}
	var lines: Array[String] = job.card_lines()
	if lines.is_empty():
		lines = [job.tagline]
	return {
		"id": "job:%s" % jid, "kind": "job", "name": job.name, "glyph": job.glyph, "head": job.tags, "tier": 0, "value": "",
		"rarity": JobDB.rarity(jid),
		"title": job.title, "lines": lines, "delta": "", "detail": job.tagline, "group": "", "count": 0, "job_id": jid,
		"build": "", "fit": false, "float": job.name,
		"apply": func(pl: Player) -> void:
			pl.set_job(JobDB.create(jid))
			Growth.picked(pl, "job", 0),
	}


## 방랑: the job is rolled when the card is taken, and a 희귀 stat card comes with it. It keeps the job
## round at five real choices while fewer than five jobs exist: control (a job) or a head start.
func _wild_card(boon: StringName) -> Dictionary:
	var def := _stat_def(boon)
	if def.is_empty():
		return {}
	var tier := WILD_TIER
	var lines: Array[String] = ["무작위 직업, %s" % _line(def, 0, tier), "직업은 고를 수 없다"]
	return {
		"id": "job:wild:%s" % boon, "kind": "job", "name": "방랑", "glyph": "랑", "head": "운에 맡긴다", "tier": 0, "value": "",
		"title": "", "lines": lines, "delta": "",
		"detail": "직업 하나를 무작위로 얻고, %s 카드(%s)를 함께 받는다." % [def.name, TIER_NAME[tier]],
		"group": "", "count": 0, "job_id": &"", "build": "", "fit": false, "float": "방랑",
		"apply": func(pl: Player) -> void:
			var pool := JobDB.playable()
			if pool.is_empty():
				return
			pl.set_job(JobDB.create(pool[rng.randi() % pool.size()]))
			_grant_stat(def, tier, pl)
			Growth.picked(pl, "job", 0),
	}


## Every legacy the hero could inherit: all legacies of every other playable job, grouped by job.
func _legacy_cards(p: Player) -> Array:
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
				"rarity": Rarity.EPIC if String(entry.get("kind", "trait")) == "skill" else Rarity.RARE,
				"lines": lines, "delta": "", "detail": String(entry.get("detail", entry.get("desc", ""))), "group": "", "count": 0,
				"job_id": jid, "build": "", "fit": false, "float": "%s 유산" % job.name,
				"apply": func(pl: Player) -> void:
					pl.set_legacy(JobDB.create(jid), entry)
					Growth.picked(pl, "legacy", 0),
			})
	return out


func _legacy_hand(stage: int, p: Player, shown: Array) -> Array:
	var keep := _legacy_cards(p)
	# more legacies than slots: drop extras, shown ones first, never leaving a job with fewer than two
	while keep.size() > Cfg.CARDS_PER_ROUND:
		var per_job := {}
		for c: Dictionary in keep:
			per_job[c.job_id] = int(per_job.get(c.job_id, 0)) + 1
		var loose: Array[int] = []
		var loose_shown: Array[int] = []
		for i in keep.size():
			var c2: Dictionary = keep[i]
			if int(per_job[c2.job_id]) > 2:
				loose.append(i)
				if _has_id(shown, String(c2.id)):
					loose_shown.append(i)
		if not loose_shown.is_empty():
			loose = loose_shown
		if loose.is_empty():
			keep.remove_at(rng.randi() % keep.size())
		else:
			keep.remove_at(loose[rng.randi() % loose.size()])
	var need := Cfg.CARDS_PER_ROUND - keep.size()
	if need <= 0:
		return keep
	if keep.is_empty():
		return _stat_hand(stage, p, shown, Cfg.CARDS_PER_ROUND, [])
	var tiers: Array[int] = []
	for i2 in need:
		tiers.append(FILL_TIER)
	keep.append_array(_stat_hand(stage, p, shown, need, tiers))
	return keep


# --- stat cards ------------------------------------------------------------------------------------------

func _stat_def(sid: StringName) -> Dictionary:
	for c in STAT_CARDS:
		if c.id == sid:
			return c
	return {}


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


## Would this card at this tier keep at least half of its main value under the stat's cap?
func _fits(p: Player, c: Dictionary, tier: int) -> bool:
	var m: Array = c.mods[0]
	var stat: StringName = m[0]
	if not Stats.CAPS.has(stat):
		return true
	var gain := _gain(p, stat, float(m[1 + tier]))
	return gain[1] >= gain[0] * HALF - 0.00001


func _weight(p: Player, c: Dictionary) -> float:
	var w := float(c.weight) * (1.0 + FIT_WEIGHT * Growth.fit(p, String(c.build)))
	if int(stat_counts.get(c.id, 0)) > 0:
		w *= OWNED_WEIGHT
	return w


func _draw(p: Player, pool: Array[Dictionary], taken: Array[StringName], group: String = "", owned_only: bool = false) -> Dictionary:
	var cands: Array[Dictionary] = []
	var weights: Array = []
	for c in pool:
		if c.id in taken or (group != "" and c.group != group):
			continue
		if owned_only and int(stat_counts.get(c.id, 0)) <= 0:
			continue
		cands.append(c)
		weights.append(_weight(p, c))
	var i := Mx.weighted(rng, weights)
	return cands[i] if i >= 0 else {}


## `n` different stat cards. `tiers_in` fixes their tiers ([] = the round's TIER_MIX).
func _stat_hand(stage: int, p: Player, shown: Array, n: int, tiers_in: Array[int]) -> Array:
	var r := Cfg.stat_round_index(stage)
	var shown_ids: Array[StringName] = []
	var pairs: Array[String] = []
	for c: Dictionary in shown:
		if c.get("kind", "") == "stat":
			shown_ids.append(c.stat_id)
			pairs.append("%s:%d" % [c.stat_id, c.tier])
	var pool: Array[Dictionary] = []
	var spare: Array[Dictionary] = []          # could be dealt, but was just shown: only when the pool runs dry
	for c2 in STAT_CARDS:
		if not _fits(p, c2, 0):
			continue
		if c2.id in shown_ids:
			spare.append(c2)
		else:
			pool.append(c2)
	var picks: Array[Dictionary] = []
	var taken: Array[StringName] = []
	var wanted: Array = []
	if n >= 2:
		wanted = [["공", false], ["방", false]]
	if n >= 3 and r >= 1:
		wanted.append(["", true])
	for want: Array in wanted:
		if bool(want[1]) and _any_owned(picks):
			continue
		var g := _draw(p, pool, taken, String(want[0]), bool(want[1]))
		if not g.is_empty():
			picks.append(g)
			taken.append(g.id)
	while picks.size() < n:
		var c3 := _draw(p, pool, taken)
		if c3.is_empty():
			c3 = _draw(p, spare, taken)
		if c3.is_empty():
			break
		picks.append(c3)
		taken.append(c3.id)
	# the round's tiers, high first, each to a card that can use it
	var tiers: Array[int] = []
	tiers.assign(tiers_in)
	if tiers.is_empty():
		var mix: Array = TIER_MIX[mini(r, TIER_MIX.size() - 1)]
		for t in 3:
			for k in int(mix[t]):
				tiers.append(t)
	tiers.sort()
	tiers.reverse()
	while tiers.size() < picks.size():
		tiers.append(1)
	var order: Array = []
	for i in picks.size():
		order.append(i)
	_shuffle(order)
	var given: Array[int] = []
	given.resize(picks.size())
	given.fill(-1)
	for ti in picks.size():
		var t2 := tiers[ti]
		var slot := -1
		for idx: int in order:
			if given[idx] == -1 and _fits(p, picks[idx], t2):
				slot = idx
				break
		if slot == -1:
			for idx2: int in order:
				if given[idx2] == -1:
					slot = idx2
					break
			while t2 > 0 and not _fits(p, picks[slot], t2):
				t2 -= 1
		given[slot] = t2
	var out: Array = []
	for i2 in picks.size():
		out.append(_stat_card(picks[i2], given[i2], p))
		pairs.append("%s:%d" % [picks[i2].id, given[i2]])
	# fewer than n stats left (deep runs, most stats capped): the same stats at tiers not on the table
	for t3: int in [2, 1, 0]:
		for c4 in STAT_CARDS:
			if out.size() >= n:
				break
			var key := "%s:%d" % [c4.id, t3]
			if key in pairs or not _fits(p, c4, t3):
				continue
			pairs.append(key)
			out.append(_stat_card(c4, t3, p))
	_shuffle(out)
	return out


func _any_owned(picks: Array[Dictionary]) -> bool:
	for c in picks:
		if int(stat_counts.get(c.id, 0)) > 0:
			return true
	return false


static func pct(v: float) -> String:
	var s := "%.2f" % (v * 100.0)
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	return s


static func _num(stat: StringName, v: float) -> String:
	if stat == &"kill_cdr":
		return ("%.2f" % v).rstrip("0").rstrip(".")
	return pct(v)


## Line `i` of a stat card at a tier, with its numbers filled in.
static func _line(c: Dictionary, i: int, tier: int) -> String:
	var mods: Array = c.mods
	var s := String(c.lines[i])
	for k in mods.size():
		s = s.replace("{%d}" % k, _num(mods[k][0], float(mods[k][1 + tier])))
	return s


func _grant_stat(c: Dictionary, tier: int, pl: Player) -> void:
	var sid: StringName = c.id
	stat_counts[sid] = int(stat_counts.get(sid, 0)) + 1
	for m: Array in c.mods:
		pl.stats.add(StringName("card_%s" % sid), m[0], float(m[1 + tier]), "card")


func _stat_card(c: Dictionary, tier: int, p: Player) -> Dictionary:
	var sid: StringName = c.id
	var mods: Array = c.mods
	var stat: StringName = mods[0][0]
	var a := float(mods[0][1 + tier])
	var lines: Array[String] = []
	for i in (c.lines as Array).size():
		lines.append(_line(c, i, tier))
	var before := p.stats.get_stat(stat)
	var gain := _gain(p, stat, a)
	var capped := gain[1] < gain[0] - 0.00001
	var delta := "%s %s → %s%s" % [Stats.LABEL.get(stat, ""), Stats.fmt(stat, before), Stats.fmt(stat, before + gain[1]), " (상한)" if capped else ""]
	var count := int(stat_counts.get(sid, 0))
	var value := "%s%s%s" % ["-" if (stat == &"def" or stat == &"kill_cdr") else "+", _num(stat, a), "초" if stat == &"kill_cdr" else "%"]
	var build := String(c.build)
	var now: Array = []                     # what this card adds: [[stat, value], ...] (the UI previews it)
	for m: Array in mods:
		now.append([m[0], float(m[1 + tier])])
	return {
		"mods": now,
		"id": "stat:%s:%d" % [sid, tier], "kind": "stat", "stat_id": sid, "name": c.name, "glyph": c.glyph, "head": TIER_NAME[tier],
		"tier": tier, "rarity": tier, "value": value, "lines": lines, "delta": delta, "detail": " · ".join(PackedStringArray(lines)), "group": c.group,
		"count": count, "build": build, "fit": build != "" and Growth.fit(p, build) >= Growth.FIT_MARK,
		"float": "%s %s" % [c.name, ROMAN[mini(count + 1, 10)]],
		"apply": func(pl: Player) -> void:
			_grant_stat(c, tier, pl)
			Growth.picked(pl, "stat", tier),
	}


# --- prisms ----------------------------------------------------------------------------------------------

func _prism_hand(p: Player, skip: Array[StringName]) -> Array:
	var left: Array[Dictionary] = []
	for d in Prisms.LIST:
		if not (d.id in prisms_owned) and not (d.id in skip):
			left.append(d)
	if left.is_empty():
		return []
	var picks: Array[Dictionary] = []
	while picks.size() < Cfg.CARDS_PER_ROUND and not left.is_empty():
		var weights: Array = []
		for d1 in left:
			weights.append(1.0 + FIT_WEIGHT * Growth.fit(p, String(d1.get("build", ""))))
		var i := Mx.weighted(rng, weights)
		if i < 0:
			break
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
		out.append(_prism_card(d4, p))
	return out


func _prism_card(d4: Dictionary, p: Player) -> Dictionary:
	var pid: StringName = d4.id
	var lines: Array[String] = []
	for ln in String(d4.get("text", "")).split("\n"):
		lines.append(ln)
	var build := String(d4.get("build", ""))
	return {
		"id": "prism:%s" % pid, "kind": "prism", "prism_id": pid, "name": d4.name, "glyph": d4.get("glyph", String(d4.name).substr(0, 1)),
		"head": "프리즘 · %s" % d4.get("chip", ""), "tier": 0, "rarity": Rarity.PRISM, "value": "", "lines": lines, "delta": "",
		"detail": String(d4.get("detail", d4.get("text", ""))).replace("\n", " "), "group": d4.get("group", "공"), "count": 0,
		"build": build, "fit": build != "" and Growth.fit(p, build) >= Growth.FIT_MARK, "float": d4.name,
		"apply": func(pl: Player) -> void:
			prisms_owned.append(pid)
			Prisms.apply(pid, pl)
			Growth.picked(pl, "prism", 0),
	}


## Test tool (--grant=prism:twin,stat:atk:2,legacy:pirate:<id>,job:ninja): build one card by id, {} if unknown.
func debug_card(card_id: String, p: Player) -> Dictionary:
	Growth.attach(p)
	var parts := card_id.split(":")
	if parts.size() < 2:
		return {}
	match parts[0]:
		"prism":
			for d in Prisms.LIST:
				if String(d.id) == parts[1]:
					return _prism_card(d, p)
		"stat":
			var c := _stat_def(StringName(parts[1]))
			if not c.is_empty():
				return _stat_card(c, clampi(int(parts[2]) if parts.size() > 2 else 0, 0, 2), p)
		"legacy":
			for c2: Dictionary in _legacy_cards(p):
				if String(c2.id) == card_id:
					return c2
		"job":
			if parts[1] == "wild":
				return _wild_card(StringName(parts[2]) if parts.size() > 2 else WILD_BOONS[0])
			return _job_card(StringName(parts[1])) if JobDB.exists(StringName(parts[1])) else {}
	return {}
