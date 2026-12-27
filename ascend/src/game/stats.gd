class_name Stats
extends RefCounted
## The player's stat sheet.
##
## Stats (StringName keys):
##   max_hp, atk, aspd, move, area      final = base * prod(1 + card) * (1 + skin) * (1 + sum(buff))
##                                      (every card multiplies: the third copy is worth as much as the first)
##   crit, crit_dmg, lifesteal, haste, regen, kill_heal, kill_cdr
##                                      final = base + sum(card) + sum(buff)
##   (dash_cdr is still a key so old saves / callers read 0 instead of failing: nothing gives it and
##   nothing reads it — the game has no dash)
##   def                                final = 1 - (1 - base) * prod(1 - card) * prod(1 - buff)
##   dmg_mul, taken_mul, cd_mul, skill_dmg, proc_dmg, big_dmg   final = base(1) * prod(1 + mod)
##                                      (multiplicative buckets; cd_mul scales skill cooldowns, skill_dmg scales
##                                      skill / sub damage, proc_dmg scales trait / prism / summon damage,
##                                      big_dmg scales damage dealt to elites and bosses)
## Units: crit, def, lifesteal, haste are fractions; aspd, area, crit_dmg are multipliers;
## regen is a fraction of max HP per second; move is px/s; kill_heal is a fraction of max HP healed
## per takedown; kill_cdr is seconds of skill cooldown returned per takedown.
## proc_dmg, big_dmg, kill_heal and kill_cdr are applied by Growth (src/augments/growth.gd) through
## the player's hooks; everything else is read by the player / the world.
##
## FX KEYS. Any key that starts with "fx_" is the strength of a rule-type card (src/augments/perks.gd):
## it starts at 0 and adds up, card by card. Its cap is in Perks.CAPS. Nothing here knows what it does.
##
## A modifier is { id, stat, value, kind: "card" | "buff" | "skin", until: world time or -1 }.
## Cards are permanent for the run; buffs may expire (`until`) or be removed by id. "skin" is the account's own
## spec (Skins.apply): there from the first second of a run, under every job, and never counted as a card.

const MUL_STATS: Array[StringName] = [&"max_hp", &"atk", &"aspd", &"move", &"area"]
const ADD_STATS: Array[StringName] = [&"crit", &"crit_dmg", &"lifesteal", &"haste", &"regen", &"dash_cdr", &"kill_heal", &"kill_cdr"]

const DEFAULT_BASE := {
	&"max_hp": 100.0, &"atk": 10.0, &"aspd": 1.0, &"move": 250.0, &"def": 0.0, &"crit": 0.05, &"crit_dmg": 1.5,
	&"lifesteal": 0.0, &"haste": 0.0, &"area": 1.0, &"regen": 0.0, &"dash_cdr": 0.0, &"dmg_mul": 1.0, &"taken_mul": 1.0, &"cd_mul": 1.0, &"skill_dmg": 1.0,
	&"proc_dmg": 1.0, &"big_dmg": 1.0, &"kill_heal": 0.0, &"kill_cdr": 0.0,
}
## Final-value caps. aspd stops where the swing animations stop reading; the three specialised damage
## buckets stop at ×6 so that a deep run cannot turn one of them into the whole game (atk has no cap).
const CAPS := {
	&"aspd": 2.2, &"move": 400.0, &"def": 0.60, &"crit": 0.75, &"crit_dmg": 3.0, &"haste": 1.0,
	&"lifesteal": 0.12, &"area": 1.8, &"regen": 0.02, &"dash_cdr": 0.5, &"kill_heal": 0.003, &"kill_cdr": 1.5,
	&"skill_dmg": 6.0, &"proc_dmg": 6.0, &"big_dmg": 6.0,
}
const LABEL := {
	&"max_hp": "최대 체력", &"atk": "공격력", &"aspd": "공격 속도", &"move": "이동 속도", &"def": "받는 피해 감소",
	&"crit": "치명타 확률", &"crit_dmg": "치명타 피해", &"lifesteal": "흡혈", &"haste": "스킬 가속", &"area": "범위", &"regen": "재생",
	&"skill_dmg": "스킬 피해", &"proc_dmg": "특성·프리즘 피해", &"big_dmg": "강적 피해",
	&"kill_heal": "처치 회복", &"kill_cdr": "처치 충전",
}
const GLYPH := {
	&"max_hp": "체", &"atk": "공", &"aspd": "속", &"move": "이", &"def": "방", &"crit": "치", &"crit_dmg": "폭",
	&"lifesteal": "흡", &"haste": "가", &"area": "범", &"regen": "생", &"skill_dmg": "술", &"proc_dmg": "여",
	&"big_dmg": "강", &"kill_heal": "흡", &"kill_cdr": "순",
}

var base: Dictionary = DEFAULT_BASE.duplicate()
var mods: Array[Dictionary] = []
var _cache: Dictionary = {}
var _dirty := true
var rev: int = 0                 # goes up whenever a number may have changed (Tally keeps what it read until then)
var _next_expiry := INF


func set_base(values: Dictionary) -> void:
	for k in values:
		base[StringName(k)] = float(values[k])
	_dirty = true


func add_base(stat: StringName, delta: float) -> void:
	base[stat] = float(base.get(stat, 0.0)) + delta
	_dirty = true


## Add a modifier. A buff with the same id REPLACES the old one (refresh); cards always stack.
func add(id: StringName, stat: StringName, value: float, kind: String = "card", until: float = -1.0) -> void:
	if kind == "buff":
		remove(id, stat)
	if not base.has(stat) and is_fx(stat):
		base[stat] = 0.0
	mods.append({"id": id, "stat": stat, "value": value, "kind": kind, "until": until})
	if until >= 0.0:
		_next_expiry = minf(_next_expiry, until)
	_dirty = true


func remove(id: StringName, stat: StringName = &"") -> void:
	for i in range(mods.size() - 1, -1, -1):
		if mods[i].id == id and (stat == &"" or mods[i].stat == stat):
			mods.remove_at(i)
			_dirty = true


## Every buff that runs out by itself, now (a run taken up again: FightSave lays the ones he really had over them).
func end_timed() -> void:
	for i in range(mods.size() - 1, -1, -1):
		if float(mods[i].until) >= 0.0:
			mods.remove_at(i)
	_dirty = true


static func is_fx(stat: StringName) -> bool:
	return String(stat).begins_with("fx_")


## The cap of a stat's final value (INF = none).
static func cap_of(stat: StringName) -> float:
	if CAPS.has(stat):
		return float(CAPS[stat])
	return float(Perks.CAPS.get(stat, INF))


func has(id: StringName) -> bool:
	for m in mods:
		if m.id == id:
			return true
	return false


## Sum of card values for one stat (raw card numbers; see card_gain for what they are worth together).
func card_sum(stat: StringName) -> float:
	var s := 0.0
	for m in mods:
		if m.stat == stat and m.kind == "card":
			s += float(m.value)
	return s


## What all the cards of one stat are worth together, the way the stat combines them: +0.59 for two
## +26 % cards of a multiplying stat, the plain sum for an adding stat, the total cut for def.
func card_gain(stat: StringName) -> float:
	if stat in ADD_STATS or is_fx(stat):
		return card_sum(stat)
	var keep := 1.0
	for m in mods:
		if m.stat == stat and m.kind == "card":
			keep *= (1.0 - float(m.value)) if stat == &"def" else (1.0 + float(m.value))
	return (1.0 - keep) if stat == &"def" else (keep - 1.0)


## Drop expired buffs. Call once per frame with the world time.
func tick(now: float) -> void:
	if now < _next_expiry:
		return
	_next_expiry = INF
	for i in range(mods.size() - 1, -1, -1):
		var u: float = mods[i].until
		if u >= 0.0:
			if u <= now:
				mods.remove_at(i)
				_dirty = true
			else:
				_next_expiry = minf(_next_expiry, u)


func get_stat(stat: StringName) -> float:
	if _dirty:
		_recompute()
	return _cache.get(stat, 0.0)


## Value without caps (to show "(상한)" and to test head-room).
func uncapped(stat: StringName) -> float:
	return _compute(stat, false)


func headroom(stat: StringName) -> float:
	var cap := cap_of(stat)
	return INF if cap == INF else maxf(0.0, cap - get_stat(stat))


func _recompute() -> void:
	_dirty = false
	rev += 1
	for k in base:
		_cache[k] = _compute(k, true)


func _compute(stat: StringName, capped: bool) -> float:
	var b := float(base.get(stat, 0.0))
	var v := b
	if stat == &"def":
		var keep := 1.0 - b
		for m in mods:
			if m.stat == stat:
				keep *= 1.0 - float(m.value)
		v = 1.0 - keep
	elif stat in MUL_STATS:
		var card := 1.0
		var buff := 0.0
		for m in mods:
			if m.stat == stat:
				if m.kind == "buff":
					buff += float(m.value)
				else:
					card *= 1.0 + float(m.value)
		v = b * card * (1.0 + buff)
	elif stat in ADD_STATS or is_fx(stat):
		for m in mods:
			if m.stat == stat:
				v += float(m.value)
	else:  # dmg_mul, taken_mul and any custom multiplicative bucket
		for m in mods:
			if m.stat == stat:
				v *= 1.0 + float(m.value)
	if capped:
		v = minf(v, cap_of(stat))
	return v


## Human-readable value for cards and the pause sheet.
static func fmt(stat: StringName, v: float) -> String:
	match stat:
		&"max_hp", &"move":
			return str(int(round(v)))
		&"atk":
			return "%.1f" % v
		&"aspd", &"area":
			return "%.2f" % v
		&"crit_dmg":
			return "×%.2f" % v
		&"regen":
			return "%.1f%%/초" % (v * 100.0)
		&"kill_heal", &"lifesteal":
			return "%.1f%%" % (v * 100.0)
		&"kill_cdr":
			return "%.1f초" % v
	return "%d%%" % int(round(v * 100.0))
