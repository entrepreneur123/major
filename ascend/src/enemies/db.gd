class_name EnemyDB
## Enemy registry + the stage scaling curve. One row per enemy; the script implements its AI.
##   hp / dmg / speed   stage-1 values (hp × hp_scale(stage), dmg × dmg_scale(stage))
##   min_stage          first stage it can appear on
##   weight             draw weight in the wave generator
##   cap                max alive at once
##   ranged / charge    which attack-director slot its windups take

const DATA := {
	&"slime":   {"name": "슬라임", "script": "res://src/enemies/slime.gd", "hp": 16.0, "dmg": 4.0, "speed": 110.0, "min_stage": 1, "weight": 2.0, "cap": 99},
	&"grunt":   {"name": "졸개", "script": "res://src/enemies/grunt.gd", "hp": 28.0, "dmg": 7.0, "speed": 120.0, "min_stage": 1, "weight": 5.0, "cap": 99},
	&"slinger": {"name": "투석꾼", "script": "res://src/enemies/slinger.gd", "hp": 20.0, "dmg": 6.0, "speed": 100.0, "min_stage": 2, "weight": 3.0, "cap": 3, "ranged": true},
	&"charger": {"name": "들이받이", "script": "res://src/enemies/charger.gd", "hp": 44.0, "dmg": 12.0, "speed": 90.0, "min_stage": 4, "weight": 2.0, "cap": 2, "charge": true},
	&"bomber":  {"name": "자폭병", "script": "res://src/enemies/bomber.gd", "hp": 16.0, "dmg": 15.0, "speed": 180.0, "min_stage": 5, "weight": 2.0, "cap": 3},
	&"shield":  {"name": "방패병", "script": "res://src/enemies/shield.gd", "hp": 60.0, "dmg": 10.0, "speed": 75.0, "min_stage": 7, "weight": 1.5, "cap": 2},
	&"shaman":  {"name": "주술사", "script": "res://src/enemies/shaman.gd", "hp": 32.0, "dmg": 10.0, "speed": 80.0, "min_stage": 10, "weight": 1.5, "cap": 2, "ranged": true},
	# bosses (hp = base × hp_scale; base 320 before stage 13, 385 from 13 — applied by the Director)
	&"boss_ogre":   {"name": "두억시니", "sub": "철퇴 괴수", "script": "res://src/enemies/boss_ogre.gd", "hp": 320.0, "dmg": 12.0, "speed": 85.0, "boss": true, "min_stage": 3, "weight": 0.0, "cap": 1},
	&"boss_yaksha": {"name": "쌍칼 야차", "sub": "쌍검 살수", "script": "res://src/enemies/boss_yaksha.gd", "hp": 320.0, "dmg": 12.0, "speed": 170.0, "boss": true, "min_stage": 6, "weight": 0.0, "cap": 1},
	&"boss_shaman": {"name": "먹구름 무당", "sub": "벼락 술사", "script": "res://src/enemies/boss_shaman.gd", "hp": 320.0, "dmg": 12.0, "speed": 90.0, "boss": true, "min_stage": 9, "weight": 0.0, "cap": 1},
}

const BOSS_ORDER: Array[StringName] = [&"boss_ogre", &"boss_yaksha", &"boss_shaman"]
const ELITE_KINDS: Array[StringName] = [&"grunt", &"slinger", &"charger", &"shield", &"shaman"]
const AFFIXES: Array[StringName] = [&"swift", &"steel", &"split"]

static var _cache: Dictionary = {}


static func hp_scale(stage: int) -> float:
	return pow(1.10, mini(stage, 15) - 1) * pow(1.06, maxi(0, stage - 15))


static func dmg_scale(stage: int) -> float:
	return 1.0 + 0.05 * (stage - 1)


static func exists(kind: StringName) -> bool:
	return DATA.has(kind) and ResourceLoader.exists(DATA[kind].script)


## Instantiate an enemy node of `kind` (null if its script is missing).
static func create(kind: StringName) -> Enemy:
	if not DATA.has(kind):
		push_error("EnemyDB: unknown enemy '%s'" % kind)
		return null
	var path: String = DATA[kind].script
	if not _cache.has(path):
		if not ResourceLoader.exists(path):
			push_warning("EnemyDB: script missing for '%s' (%s)" % [kind, path])
			return null
		var loaded := load(path) as GDScript
		if loaded == null or not loaded.can_instantiate():
			push_error("EnemyDB: script for '%s' failed to load" % kind)
			return null
		_cache[path] = loaded
	var scr: GDScript = _cache[path]
	return scr.new() as Enemy


## Boss for a boss stage (3, 6, 9, 12 ...) and its cycle (1 = first loop).
static func boss_for(stage: int) -> StringName:
	return BOSS_ORDER[((stage / 3) - 1) % BOSS_ORDER.size()]


static func boss_cycle(stage: int) -> int:
	return (stage - 3) / 9 + 1


## Enemy kinds that can appear on a normal stage.
static func unlocked(stage: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in DATA:
		var d: Dictionary = DATA[k]
		if not d.get("boss", false) and int(d.min_stage) <= stage and exists(k):
			out.append(k)
	return out
