class_name EnemyDB
## Enemy registry + the stage scaling curve. One row per enemy; the script implements its AI.
##   hp / dmg / speed   stage-1 values (hp × hp_scale(stage), dmg × dmg_scale(stage))
##   min_stage          first stage it can appear on
##   weight             draw weight in the wave generator
##   cap                max alive at once
##   ranged / charge    which attack-director slot its windups take

const DATA := {
	# --- fodder: flinch on every hit, teach spacing ---
	&"slime":    {"name": "슬라임", "hint": "뛰어오르기 전 바닥 원을 벗어나라", "script": "res://src/enemies/slime.gd", "hp": 16.0, "dmg": 4.0, "speed": 110.0, "min_stage": 1, "weight": 2.0, "cap": 99},
	&"grunt":    {"name": "졸개", "hint": "칼을 치켜들면 뒤로 빠져라", "script": "res://src/enemies/grunt.gd", "hp": 28.0, "dmg": 7.0, "speed": 120.0, "min_stage": 1, "weight": 5.0, "cap": 99},
	# --- one new threat per stage: each tests one control skill ---
	&"slinger":  {"name": "투석꾼", "hint": "조준선이 굳으면 옆으로 한 걸음", "script": "res://src/enemies/slinger.gd", "hp": 20.0, "dmg": 6.0, "speed": 100.0, "min_stage": 2, "weight": 3.0, "cap": 3, "ranged": true},
	&"charger":  {"name": "들이받이", "hint": "돌진 길에서 비켜서고 미끄러질 때 친다", "script": "res://src/enemies/charger.gd", "hp": 44.0, "dmg": 12.0, "speed": 90.0, "min_stage": 4, "weight": 2.0, "cap": 2, "charge": true},
	&"bomber":   {"name": "자폭병", "hint": "심지가 타면 물러나라. 폭발은 적도 휩쓴다", "script": "res://src/enemies/bomber.gd", "hp": 16.0, "dmg": 15.0, "speed": 180.0, "min_stage": 5, "weight": 2.0, "cap": 3},
	&"shield":   {"name": "방패병", "hint": "정면은 막힌다. 등 뒤로 돌거나 스킬로 깨라", "script": "res://src/enemies/shield.gd", "hp": 60.0, "dmg": 10.0, "speed": 75.0, "min_stage": 7, "weight": 1.5, "cap": 2},
	&"splitter": {"name": "분열체", "hint": "죽으면 셋으로 갈라진다. 구석에 몰리지 마라", "script": "res://src/enemies/splitter.gd", "hp": 52.0, "dmg": 8.0, "speed": 85.0, "min_stage": 8, "weight": 1.5, "cap": 2},
	&"mite":     {"name": "분열 조각", "hint": "", "script": "res://src/enemies/mite.gd", "hp": 9.0, "dmg": 4.0, "speed": 210.0, "min_stage": 99, "weight": 0.0, "cap": 99},
	&"shaman":   {"name": "주술사", "hint": "발밑에 원이 뜨면 멈추지 마라", "script": "res://src/enemies/shaman.gd", "hp": 32.0, "dmg": 10.0, "speed": 80.0, "min_stage": 10, "weight": 1.5, "cap": 2, "ranged": true},
	&"sniper":   {"name": "저격수", "hint": "붉은 선이 멈추는 순간 회피", "script": "res://src/enemies/sniper.gd", "hp": 24.0, "dmg": 16.0, "speed": 95.0, "min_stage": 11, "weight": 1.2, "cap": 2, "ranged": true},
	&"stalker":  {"name": "암살자", "hint": "사라지면 등 뒤다. 나타나는 순간 굴러라", "script": "res://src/enemies/stalker.gd", "hp": 36.0, "dmg": 13.0, "speed": 150.0, "min_stage": 13, "weight": 1.2, "cap": 2},
	&"mortar":   {"name": "포격수", "hint": "떨어지는 원 밖으로. 포대부터 부숴라", "script": "res://src/enemies/mortar.gd", "hp": 46.0, "dmg": 14.0, "speed": 55.0, "min_stage": 14, "weight": 1.0, "cap": 2, "ranged": true},
	&"bannerman": {"name": "기수", "hint": "깃발 곁의 적은 빨라지고 버틴다. 기수부터", "script": "res://src/enemies/bannerman.gd", "hp": 58.0, "dmg": 8.0, "speed": 95.0, "min_stage": 16, "weight": 0.8, "cap": 1},
	&"brute":    {"name": "거한", "hint": "충격파 고리는 회피로 뚫는다", "script": "res://src/enemies/brute.gd", "hp": 150.0, "dmg": 16.0, "speed": 70.0, "min_stage": 17, "weight": 0.6, "cap": 1},
	# bosses (hp = base × hp_scale; base 320 before stage 13, 385 from 13 — applied by the Director)
	&"boss_ogre":   {"name": "두억시니", "sub": "철퇴 괴수", "script": "res://src/enemies/boss_ogre.gd", "hp": 320.0, "dmg": 12.0, "speed": 85.0, "boss": true, "min_stage": 3, "weight": 0.0, "cap": 1},
	&"boss_yaksha": {"name": "쌍칼 야차", "sub": "쌍검 살수", "script": "res://src/enemies/boss_yaksha.gd", "hp": 320.0, "dmg": 12.0, "speed": 170.0, "boss": true, "min_stage": 6, "weight": 0.0, "cap": 1},
	&"boss_shaman": {"name": "먹구름 무당", "sub": "벼락 술사", "script": "res://src/enemies/boss_shaman.gd", "hp": 320.0, "dmg": 12.0, "speed": 90.0, "boss": true, "min_stage": 9, "weight": 0.0, "cap": 1},
}

const BOSS_ORDER: Array[StringName] = [&"boss_ogre", &"boss_yaksha", &"boss_shaman"]
const ELITE_KINDS: Array[StringName] = [&"grunt", &"slinger", &"charger", &"shield", &"shaman", &"splitter", &"stalker"]
const AFFIXES: Array[StringName] = [&"swift", &"steel", &"split", &"volatile"]

static var _cache: Dictionary = {}


static func hp_scale(stage: int) -> float:
	return pow(1.10, mini(stage, 15) - 1) * pow(1.06, maxi(0, stage - 15))


static func dmg_scale(stage: int) -> float:
	return 1.0 + 0.06 * (stage - 1)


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


## A detached enemy node for UI previews ("새로운 적" banner, bestiary): it draws its body in an
## idle state and is never ticked or registered in the world. The caller adds it as a child,
## positions / scales it and calls queue_redraw() each frame. Free it when done.
static func make_preview(kind: StringName) -> Enemy:
	var e := create(kind)
	if e == null:
		return null
	var d: Dictionary = DATA[kind]
	e.kind = kind
	e.title = d.name
	e.world = G.world
	e.preview = true
	e.max_hp = float(d.hp)
	e.hp = e.max_hp
	e.dmg = float(d.dmg)
	e.speed = float(d.speed)
	e.is_boss = d.get("boss", false)
	e.setup()
	e.state = &"idle"
	e.material = Ink.mat()
	return e


## Boss for a boss stage (3, 6, 9, 12 ...) and its cycle (1 = first loop).
static func boss_for(stage: int) -> StringName:
	return BOSS_ORDER[((stage / 3) - 1) % BOSS_ORDER.size()]


static func boss_cycle(stage: int) -> int:
	return (stage - 3) / 9 + 1


## Kinds whose first possible appearance is exactly this stage (for the "새로운 적" banner).
static func introduced(stage: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in DATA:
		var d: Dictionary = DATA[k]
		if not d.get("boss", false) and int(d.min_stage) == stage and float(d.weight) > 0.0 and exists(k):
			out.append(k)
	return out


## Enemy kinds that can appear on a normal stage.
static func unlocked(stage: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in DATA:
		var d: Dictionary = DATA[k]
		if not d.get("boss", false) and int(d.min_stage) <= stage and exists(k):
			out.append(k)
	return out
