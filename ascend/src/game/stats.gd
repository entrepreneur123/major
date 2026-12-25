class_name Stats
extends RefCounted
## The player's stat sheet.
##
## Stats (StringName keys):
##   max_hp, atk, aspd, move, area      final = base * (1 + sum(card)) * (1 + sum(buff))
##   crit, crit_dmg, lifesteal, haste, regen, dash_cdr   final = base + sum(card) + sum(buff)
##   def                                final = 1 - (1 - base) * prod(1 - card) * prod(1 - buff)
##   dmg_mul, taken_mul, cd_mul, skill_dmg   final = base(1) * prod(1 + mod)   (multiplicative buckets;
##                                      cd_mul scales skill cooldowns, skill_dmg scales skill/sub damage)
## Units: crit, def, lifesteal, haste are fractions; aspd, area, crit_dmg are multipliers;
## regen is a fraction of max HP per second; move is px/s.
##
## A modifier is { id, stat, value, kind: "card" | "buff", until: world time or -1 }.
## Cards are permanent for the run; buffs may expire (`until`) or be removed by id.

const MUL_STATS: Array[StringName] = [&"max_hp", &"atk", &"aspd", &"move", &"area"]
const ADD_STATS: Array[StringName] = [&"crit", &"crit_dmg", &"lifesteal", &"haste", &"regen", &"dash_cdr"]

const DEFAULT_BASE := {
	&"max_hp": 100.0, &"atk": 10.0, &"aspd": 1.0, &"move": 250.0, &"def": 0.0, &"crit": 0.05, &"crit_dmg": 1.5,
	&"lifesteal": 0.0, &"haste": 0.0, &"area": 1.0, &"regen": 0.0, &"dash_cdr": 0.0, &"dmg_mul": 1.0, &"taken_mul": 1.0, &"cd_mul": 1.0, &"skill_dmg": 1.0,
}
## Final-value caps (see docs/GAME_DESIGN.md §능력치).
const CAPS := {
	&"aspd": 2.5, &"move": 400.0, &"def": 0.60, &"crit": 0.75, &"crit_dmg": 3.0, &"haste": 1.0,
	&"lifesteal": 0.12, &"area": 1.8, &"regen": 0.02, &"dash_cdr": 0.5,
}
const LABEL := {
	&"max_hp": "최대 체력", &"atk": "공격력", &"aspd": "공격 속도", &"move": "이동 속도", &"def": "받는 피해 감소",
	&"crit": "치명타 확률", &"crit_dmg": "치명타 피해", &"lifesteal": "흡혈", &"haste": "스킬 가속", &"area": "범위", &"regen": "재생",
}
const GLYPH := {
	&"max_hp": "체", &"atk": "공", &"aspd": "속", &"move": "이", &"def": "방", &"crit": "치", &"crit_dmg": "폭",
	&"lifesteal": "흡", &"haste": "가", &"area": "범", &"regen": "생",
}

var base: Dictionary = DEFAULT_BASE.duplicate()
var mods: Array[Dictionary] = []
var _cache: Dictionary = {}
var _dirty := true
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
	mods.append({"id": id, "stat": stat, "value": value, "kind": kind, "until": until})
	if until >= 0.0:
		_next_expiry = minf(_next_expiry, until)
	_dirty = true


func remove(id: StringName, stat: StringName = &"") -> void:
	for i in range(mods.size() - 1, -1, -1):
		if mods[i].id == id and (stat == &"" or mods[i].stat == stat):
			mods.remove_at(i)
			_dirty = true


func has(id: StringName) -> bool:
	for m in mods:
		if m.id == id:
			return true
	return false


## Sum of card values for one stat (for "강격 x3 +45%" style summaries).
func card_sum(stat: StringName) -> float:
	var s := 0.0
	for m in mods:
		if m.stat == stat and m.kind == "card":
			s += float(m.value)
	return s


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
	if not CAPS.has(stat):
		return INF
	return maxf(0.0, float(CAPS[stat]) - get_stat(stat))


func _recompute() -> void:
	_dirty = false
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
		var card := 0.0
		var buff := 0.0
		for m in mods:
			if m.stat == stat:
				if m.kind == "card":
					card += float(m.value)
				else:
					buff += float(m.value)
		v = b * (1.0 + card) * (1.0 + buff)
	elif stat in ADD_STATS:
		for m in mods:
			if m.stat == stat:
				v += float(m.value)
	else:  # dmg_mul, taken_mul and any custom multiplicative bucket
		for m in mods:
			if m.stat == stat:
				v *= 1.0 + float(m.value)
	if capped and CAPS.has(stat):
		v = minf(v, float(CAPS[stat]))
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
	return "%d%%" % int(round(v * 100.0))
