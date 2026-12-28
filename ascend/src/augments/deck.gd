class_name Deck
extends RefCounted
## Builds the hands of augment cards for every round and applies the chosen card.
##
## CARD (Dictionary) — what the UI receives:
##   "id": String           unique in a hand ("job:ninja", "job:wild:atk", "legacy:pirate:keg", "stat:atk:1", "prism:twin",
##                          "trait:chain:brace")
##   "kind": String         "job" | "legacy" | "stat" | "prism" | "trait"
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
## A job-only card ("kind": "trait", id "trait:<job>:<id>") carries "trait_id" and "job_id".
##
## WHICH ROUND DEALS WHAT: Cfg.round_for() is the fixed part (job 1, sub job 3, job-only 7 / 15 / 23,
## awakening 13). The ordinary rounds between them turn into a PRISM round at random: see prism_at().
##
## HAND RULES — five cards per round, one reroll per run (the Director owns the counter):
##   job round          up to five different jobs; with more jobs than slots a rarer job is dealt less often.
##   sub-job round      inherited traits / basics / skills of five other jobs (never two of one job while
##                      there are five others), then 희귀 ordinary cards up to five.
##   ordinary round     five different ordinary cards (cards(): the plain stats of STAT_CARDS and the rule
##                      cards of Perks.CARDS), at least one 공 and one 방, from the second ordinary round on
##                      one that is already owned. The tiers of a round are FIXED by TIER_MIX (later
##                      rounds deal higher tiers) and are handed to cards that can use them: a stat near
##                      its cap never takes a high tier, a stat that would waste half a card is not dealt.
##                      Cards that feed what the run is already doing (Growth.fit) are a little more likely.
##   prism round        five prisms, one or two of them defensive, leaning toward the build the same way.
##                      (No ordinary card and no prism that is no use to the hero is ever dealt: Perks.allowed.)
##   job-only round     five of the main job's own augments (Job.traits), then 희귀 ordinary cards.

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
		"mods": [[&"crit", 0.06, 0.09, 0.13], [&"crit_dmg", 0.12, 0.18, 0.26]], "lines": ["치명타 확률 +{0}%", "치명타 피해 +{1}%"]},
	{"id": &"skill", "name": "스킬 강화", "group": "공", "build": "스킬", "weight": 10.0, "glyph": "비", "needs": "skill",
		"mods": [[&"skill_dmg", 0.18, 0.26, 0.38], [&"haste", 0.07, 0.10, 0.15]], "lines": ["스킬 피해 +{0}%", "스킬이 {1}% 더 빨리 돌아온다"]},
	{"id": &"proc", "name": "특성 강화", "group": "공", "build": "특성", "weight": 10.0, "glyph": "여", "needs": "proc",
		"mods": [[&"proc_dmg", 0.24, 0.36, 0.52]], "lines": ["특성·프리즘 피해 +{0}%"]},
	{"id": &"hunt", "name": "보스 사냥", "group": "공", "build": "강적", "weight": 8.0, "glyph": "사",
		"mods": [[&"big_dmg", 0.30, 0.44, 0.64]], "lines": ["정예·보스에게 피해 +{0}%"]},
	{"id": &"wave", "name": "범위 확대", "group": "공", "build": "특성", "weight": 8.0, "glyph": "파",
		"mods": [[&"area", 0.06, 0.09, 0.13]], "lines": ["공격 범위 +{0}%"]},
	{"id": &"hp", "name": "체력 강화", "group": "방", "build": "생존", "weight": 10.0, "glyph": "골",
		"mods": [[&"max_hp", 0.10, 0.14, 0.20]], "lines": ["최대 체력 +{0}%", "늘어난 만큼 바로 회복"]},
	{"id": &"def", "name": "방어 강화", "group": "방", "build": "생존", "weight": 10.0, "glyph": "철",
		"mods": [[&"def", 0.07, 0.10, 0.14]], "lines": ["받는 피해 -{0}%"]},
	{"id": &"ls", "name": "처치 회복", "group": "방", "build": "생존", "weight": 10.0, "glyph": "흡",
		"mods": [[&"kill_heal", 0.001, 0.0015, 0.0022]], "units": ["hundred"], "lines": ["적 100명을 쓰러뜨릴 때마다 체력 {0}% 회복"]},
	{"id": &"move", "name": "이동 속도 강화", "group": "유", "build": "기동", "weight": 7.0, "glyph": "풍",
		"mods": [[&"move", 0.06, 0.09, 0.13]], "lines": ["이동 속도 +{0}%"]},
	{"id": &"chain", "name": "처치 충전", "group": "유", "build": "스킬", "weight": 8.0, "glyph": "순", "needs": "skill",
		"mods": [[&"kill_cdr", 0.4, 0.6, 0.9], [&"skill_dmg", 0.12, 0.18, 0.26]], "lines": ["처치할 때마다 스킬 쿨타임 -{0}초", "스킬 피해 +{1}%"]},
]

## Tiers dealt in an ordinary round, by Cfg.stat_round_index (stage 5, 9, 11, 17, 19+): how many
## [일반, 희귀, 영웅].
const TIER_MIX: Array = [[3, 2, 0], [2, 2, 1], [1, 3, 1], [1, 2, 2], [0, 3, 2], [0, 2, 3]]
## PRISM ROUNDS come up at random among the ordinary rounds. A round is one with this chance ...
const PRISM_CHANCE := 0.30
const PRISM_BY := 11                # ... the first one comes no later than this round,
const PRISM_DRY := 3                # ... never more than this many ordinary rounds go by without one,
                                    # ... and never two in a row.
const FILL_TIER := 1                # stat cards that fill a short sub-job hand
const WILD_FILL := false            # 방랑 cards pad the job round up to five (off: real jobs only)
const WILD_TIER := 1                # the stat card a 방랑 card carries
const WILD_BOONS: Array[StringName] = [&"atk", &"hp", &"aspd"]
const FIT_WEIGHT := 0.8             # a card that fully fits the build is this much more likely
const OWNED_WEIGHT := 1.25          # so is a stat that is already owned
const HALF := 0.5                   # a card must keep at least this much of its value under the cap

var rng := RandomNumberGenerator.new()
var traits_owned: Array[StringName] = []
var stat_counts: Dictionary = {}          # card id -> times picked
var prisms_owned: Array[StringName] = []


func _init() -> void:
	rng.seed = G.seed_base + 4242


# --- public --------------------------------------------------------------------------------------------

## What `stage` of THIS run deals (Cfg.Round): the fixed schedule, with the prism rounds rolled in.
## It depends on the run's seed and the stage only, so a resumed run sees the same rounds.
func round_kind(stage: int) -> int:
	var r := Cfg.round_for(stage)
	return Cfg.Round.PRISM if r == Cfg.Round.STAT and prism_at(G.seed_base, stage) else r


static func prism_at(run_seed: int, stage: int) -> bool:
	var roll := RandomNumberGenerator.new()
	var hit := false
	var ever := false
	var dry := 0
	for s in range(5, stage + 1):
		if Cfg.round_for(s) != Cfg.Round.STAT:
			continue
		roll.seed = hash("prism:%d:%d" % [run_seed, s])
		var due := (not ever and s >= PRISM_BY) or dry >= PRISM_DRY
		hit = not hit and (due or roll.randf() < PRISM_CHANCE)
		ever = ever or hit
		dry = 0 if hit else dry + 1
	return hit


static var _cards: Array[Dictionary] = []


## Every ordinary card: the plain stats and the rule cards. Same shape for both.
static func cards() -> Array[Dictionary]:
	if _cards.is_empty():
		_cards.append_array(STAT_CARDS)
		_cards.append_array(Perks.CARDS)
	return _cards


func hand(round_kind: int, stage: int, p: Player) -> Array:
	Growth.attach(p)
	match round_kind:
		Cfg.Round.JOB:
			return _job_hand([])
		Cfg.Round.TRAIT:
			return _trait_hand(stage, p, [])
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
			return JobDB.playable().size() - shown.size() >= 2
		Cfg.Round.TRAIT:
			var left := 0
			for t: Dictionary in _trait_cards(p):
				if not _has_id(shown, String(t.id)):
					left += 1
			if left == 0:
				return false              # it would take his last job-only cards off the table and deal ordinary ones
			for t2: Dictionary in shown:
				if t2.get("kind", "") == "stat":
					left += 1
			return left >= 2
		Cfg.Round.SUBJOB:
			var fresh := 0
			var jobs: Array[StringName] = []
			for c2: Dictionary in shown:
				if c2.get("kind", "") == "stat":
					fresh += 1
				elif StringName(c2.get("job_id", &"")) not in jobs:
					jobs.append(StringName(c2.get("job_id", &"")))
			for jid in JobDB.playable():      # (after the jobs on the table, which are loaded: two more cards are soon found)
				if jid not in jobs:
					jobs.append(jid)
			for jid in jobs:
				if fresh >= 2:
					break
				for c: Dictionary in _legacies_of(jid, p):
					if not _has_id(shown, String(c.id)):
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
		Cfg.Round.JOB:
			return _job_hand(shown)
		Cfg.Round.TRAIT:
			return _trait_hand(stage, p, shown)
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

func _job_hand(shown: Array) -> Array:
	var fresh: Array = []
	var seen: Array = []
	for jid in JobDB.playable():
		(seen if _has_id(shown, "job:%s" % jid) else fresh).append(jid)      # (names only: a job itself is slow to load the first time)
	var out: Array = []
	# more jobs than slots: the hand is drawn by grade (a rarer job's card is dealt less often). A job
	# that was just on the table comes back only when the others do not fill the hand.
	for list: Array in [fresh, seen]:
		while out.size() < Cfg.CARDS_PER_ROUND and not list.is_empty():
			var weights: Array = []
			for jid: StringName in list:
				weights.append(Rarity.JOB_WEIGHT[Rarity.clampr(JobDB.rarity(jid))])
			var pick := Mx.weighted(rng, weights)
			if pick < 0:
				break
			var card := _job_card(list[pick])
			if not card.is_empty():
				out.append(card)
			list.remove_at(pick)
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


## Every legacy the hero could inherit: all legacies of every other playable job, grouped by job. (Slow the first time: it loads every
## job. A hand of cards asks only the jobs it deals from.)
func _legacy_cards(p: Player) -> Array:
	var out: Array = []
	for jid in JobDB.playable():
		out.append_array(_legacies_of(jid, p))
	return out


## The legacies of one job (none of his own).
func _legacies_of(jid: StringName, p: Player) -> Array:
	var out: Array = []
	if (p.job != null and jid == p.job.id) or not JobDB.exists(jid):
		return out
	var job := JobDB.create(jid)
	if job == null:
		return out
	var kind_name := {"trait": "특성", "basic": "평타", "skill": "스킬"}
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
	# one card at a time, always from a job with the fewest cards on the table so far; what was just
	# shown is dealt again only when nothing else is left
	var jobs: Array[StringName] = []
	for jid in JobDB.playable():
		if p.job == null or jid != p.job.id:
			jobs.append(jid)
	var keep: Array = []
	var pool := {}                    # job -> its cards that are not on the table
	var per_job := {}
	var again: Array = []
	while keep.size() < Cfg.CARDS_PER_ROUND and not jobs.is_empty():
		var least := 1 << 20
		for jid in jobs:
			least = mini(least, int(per_job.get(jid, 0)))
		var from := jobs.filter(func(j: StringName) -> bool: return int(per_job.get(j, 0)) == least)
		var pick: StringName = from[rng.randi() % from.size()]
		if not pool.has(pick):
			pool[pick] = _legacies_of(pick, p)
		var fresh: Array = (pool[pick] as Array).filter(func(c: Dictionary) -> bool: return not _has_id(shown, String(c.id)))
		if fresh.is_empty():
			again.append_array(pool[pick])
			jobs.erase(pick)
			continue
		var got: Dictionary = fresh[rng.randi() % fresh.size()]
		per_job[pick] = int(per_job.get(pick, 0)) + 1
		keep.append(got)
		(pool[pick] as Array).erase(got)
	while keep.size() < Cfg.CARDS_PER_ROUND and not again.is_empty():
		var k := rng.randi() % again.size()
		keep.append(again[k])
		again.remove_at(k)
	return _fill(keep, stage, p, shown)


## Ordinary 희귀 cards behind `keep` until the hand is full.
func _fill(keep: Array, stage: int, p: Player, shown: Array) -> Array:
	var need := Cfg.CARDS_PER_ROUND - keep.size()
	if need <= 0:
		return keep
	if keep.is_empty():
		return _stat_hand(stage, p, shown, Cfg.CARDS_PER_ROUND, [])
	var tiers: Array[int] = []
	for i in need:
		tiers.append(FILL_TIER)
	keep.append_array(_stat_hand(stage, p, shown, need, tiers))
	return keep


# --- job-only augments -------------------------------------------------------------------------------------

## The main job's own augments that are not taken yet.
func _trait_cards(p: Player) -> Array:
	var out: Array = []
	if p.job == null:
		return out
	var job := p.job
	for entry: Dictionary in job.traits():
		var tid: StringName = entry.id
		if job.has_trait(tid):
			continue
		var lines: Array[String] = [String(entry.get("desc", ""))]
		var build := String(entry.get("build", ""))
		out.append({
			"id": "trait:%s:%s" % [job.id, tid], "kind": "trait", "trait_id": tid, "name": entry.name, "glyph": job.glyph,
			"head": "%s 전용" % job.name, "tier": 0, "value": "", "rarity": int(entry.get("rarity", Rarity.RARE)),
			"lines": lines, "delta": "", "detail": String(entry.get("detail", entry.get("desc", ""))),
			"group": String(entry.get("group", "공")), "count": 0, "job_id": job.id, "build": build,
			"fit": build != "" and Growth.fit(p, build) >= Growth.FIT_MARK, "float": entry.name,
			"apply": func(pl: Player) -> void:
				traits_owned.append(tid)
				pl.job.take_trait(pl, tid)
				Growth.picked(pl, "trait", 0),
		})
	return out


func _trait_hand(stage: int, p: Player, shown: Array) -> Array:
	var fresh: Array = []
	var seen: Array = []
	for c: Dictionary in _trait_cards(p):
		(seen if _has_id(shown, String(c.id)) else fresh).append(c)
	_shuffle(fresh)
	_shuffle(seen)
	var keep: Array = fresh.slice(0, Cfg.CARDS_PER_ROUND)
	if shown.is_empty():
		keep.append_array(seen.slice(0, Cfg.CARDS_PER_ROUND - keep.size()))
	return _fill(keep, stage, p, shown)


# --- stat cards ------------------------------------------------------------------------------------------

func _stat_def(sid: StringName) -> Dictionary:
	for c in cards():
		if c.id == sid:
			return c
	return {}


## [uncapped gain, gain after the cap] of adding `value` to `stat`.
func _gain(p: Player, stat: StringName, value: float) -> Array[float]:
	var s := p.stats
	var now_raw := s.uncapped(stat)
	var now := s.get_stat(stat)
	# (this one number only: through add() and remove() every number he has would be worked out anew, twice, for each of the 73 cards)
	s.mods.append({"id": &"__sim", "stat": stat, "value": value, "kind": "card", "until": -1.0})
	var raw := s.uncapped(stat)
	s.mods.pop_back()
	return [raw - now_raw, minf(raw, Stats.cap_of(stat)) - now]


## Would this card at this tier keep at least half of its main value under the stat's cap?
func _fits(p: Player, c: Dictionary, tier: int) -> bool:
	var m: Array = c.mods[0]
	var stat: StringName = m[0]
	if Stats.cap_of(stat) == INF:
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
	for c2 in cards():
		if not _fits(p, c2, 0) or not Perks.allowed(c2, p):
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
		for c4 in cards():
			if out.size() >= n:
				break
			var key := "%s:%d" % [c4.id, t3]
			if key in pairs or not _fits(p, c4, t3) or not Perks.allowed(c4, p):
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


static func _num(stat: StringName, v: float, unit: String = "") -> String:
	if unit == "every":
		return ("%.1f" % (1.0 / maxf(v, 0.001))).trim_suffix(".0")
	if stat == &"kill_cdr" or unit == "n":
		return ("%.2f" % v).rstrip("0").rstrip(".")
	return pct(v * 100.0 if unit == "hundred" else v)


## Line `i` of a stat card at a tier, with its numbers filled in.
static func _line(c: Dictionary, i: int, tier: int) -> String:
	var mods: Array = c.mods
	var units: Array = c.get("units", [])      # "n" = a plain number (seconds, hits), "every" = 1 / it, "hundred" = the percentage of a hundred of them; default a percentage
	var s := String(c.lines[i])
	for k in mods.size():
		s = s.replace("{%d}" % k, _num(mods[k][0], float(mods[k][1 + tier]), String(units[k]) if k < units.size() else ""))
	return s


func _grant_stat(c: Dictionary, tier: int, pl: Player) -> void:
	var sid: StringName = c.id
	stat_counts[sid] = int(stat_counts.get(sid, 0)) + 1
	for m: Array in c.mods:
		pl.stats.add(StringName("card_%s" % sid), m[0], float(m[1 + tier]), "card")
	if c.has("perk"):
		Perks.start(c.perk, pl)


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
	var delta := "" if Stats.is_fx(stat) else "%s %s → %s%s" % [Stats.LABEL.get(stat, ""), Stats.fmt(stat, before), Stats.fmt(stat, before + gain[1]), " (상한)" if capped else ""]
	var count := int(stat_counts.get(sid, 0))
	# the big number of the card: a plain stat's own gain; a rule card says it in its line
	var value := "" if Stats.is_fx(stat) else "%s%s%s" % ["-" if (stat == &"def" or stat == &"kill_cdr") else "+", _num(stat, a), "초" if stat == &"kill_cdr" else "%"]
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
		if not (d.id in prisms_owned) and not (d.id in skip) and Perks.allowed(d, p):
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
			for n in maxi(1, defs - 2):             # (one card too few, or every one over two)
				if cands.is_empty():
					break
				var slot := 4
				if want == "공":
					for k in range(4, -1, -1):
						if picks[k].get("group", "공") == "방":
							slot = k
							break
				var take := rng.randi() % cands.size()
				picks[slot] = cands[take]
				cands.remove_at(take)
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
			var pid := Prisms.current(StringName(parts[1]))      # (a run saved before a prism was replaced)
			for d in Prisms.LIST:
				if d.id == pid:
					return _prism_card(d, p)
		"stat":
			var c := _stat_def(Perks.current(StringName(parts[1])))      # (... before a card was replaced)
			if not c.is_empty():
				return _stat_card(c, clampi(int(parts[2]) if parts.size() > 2 else 0, 0, 2), p)
		"trait":
			for t: Dictionary in _trait_cards(p):
				if String(t.id) == card_id:
					return t
		"legacy":
			for c2: Dictionary in _legacies_of(StringName(parts[1]), p):
				if String(c2.id) == card_id:
					return c2
		"job":
			if parts[1] == "wild":
				return _wild_card(StringName(parts[2]) if parts.size() > 2 else WILD_BOONS[0])
			return _job_card(StringName(parts[1])) if JobDB.exists(StringName(parts[1])) else {}
	return {}
