class_name EnemyDB
## Enemy registry + the stage scaling curve. One row per enemy; the script implements its AI.
##   hp / dmg / speed   stage-1 values (hp × hp_scale(stage), dmg × dmg_scale(stage))
##   min_stage          99 = never placed by hand. Else only the order they were made in: WHERE a kind stands and when it is
##                      first met is the lands' books' (src/stages/land1.gd ..., read by Formations.debuts)
##   hint               one short line: how to beat it (shown once, on its debut)
##   more               one more line, on its codex page only
##   role               how it behaves in a FORMATION once the wave's opening beat is over:
##                        &"front"    advances row by row, the row nearest the hero first
##                        &"ranged"   holds its post and fires (see `leash`)
##                        &"special"  goes a little later, one after another (chargers, assassins)
##   leash              ranged kinds: px they may stray from their formation post after the release
##                      (Enemy.keep_range honours it; it lengthens slowly, see Enemy.leashed)
##   ranged / charge    which attack-director slot its windups take
##   weight / cap       legacy (the old random wave generator); weight 0 = never placed by hand either
##
## THE ROSTER, land by land, is in the books.
##   (mite and chick are never placed: they come out of a splitter and a hen's eggs)
##   made    what it leaves the picture as (Fx.pop): &"soft" wet · &"hard" it breaks · &"rag" torn strips · &"big" lumps
##   marks   what its warnings carry inside, by shape (Telegraph.Mark): &"circle", &"fan", &"lane"
##   top     the highest authored y it may be posted at, if its drawing stands taller than the others' (Formations.TOP_MIN)
##   tall    how tall its DRAWING stands in body heights when something rises over its head (the codex)
## Names: what somebody would shout when they see it. Hints: one short line, what to DO.

const DATA := {
	# --- the first ones, one idea each ---
	&"slime": {"name": "꿀렁이", "hint": "뛰어오르기 전에 바닥 원에서 나가라", "script": "res://src/enemies/slime.gd", "hp": 16.0, "dmg": 4.0, "speed": 110.0, "min_stage": 1, "weight": 2.0, "cap": 99, "role": &"front", "made": &"soft", "marks": {&"circle": &"splash"}},
	&"grunt": {"name": "냄비머리", "hint": "칼을 치켜들면 한 걸음 물러나라", "script": "res://src/enemies/grunt.gd", "hp": 28.0, "dmg": 7.0, "speed": 125.0, "min_stage": 2, "weight": 5.0, "cap": 99, "role": &"front", "made": &"hard", "top": -392.0},
	&"gnat": {"name": "앵앵이", "hint": "침을 겨누고 멈칫할 때 옆으로 비켜라", "script": "res://src/enemies/gnat.gd", "hp": 8.0, "dmg": 3.0, "speed": 170.0, "min_stage": 3, "weight": 2.0, "cap": 99, "role": &"front", "made": &"soft", "marks": {&"lane": &"dashes"}},
	&"slinger": {"name": "돌팔이", "hint": "조준선이 굳으면 가던 방향을 꺾어라", "script": "res://src/enemies/slinger.gd", "hp": 20.0, "dmg": 6.0, "speed": 100.0, "min_stage": 4, "weight": 3.0, "cap": 3, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 120.0, "marks": {&"lane": &"dashes"}},
	&"charger": {"name": "뿔났소", "hint": "붉은 길에서 비켜서고, 미끄러질 때 친다", "script": "res://src/enemies/charger.gd", "hp": 44.0, "dmg": 12.0, "speed": 95.0, "min_stage": 5, "weight": 2.0, "cap": 2, "role": &"special", "made": &"hard", "charge": true, "marks": {&"lane": &"chevrons"}},
	&"pigeon": {"name": "닭둘기", "hint": "날아오면 옆으로 피하고, 내려앉아 헐떡일 때 친다", "script": "res://src/enemies/pigeon.gd", "hp": 30.0, "dmg": 6.0, "speed": 120.0, "min_stage": 6, "weight": 2.0, "cap": 3, "role": &"special", "made": &"rag"},
	# --- made next ---
	&"bomber": {"name": "조마조마", "hint": "심지가 타면 물러나라. 폭발은 적도 삼킨다", "script": "res://src/enemies/bomber.gd", "hp": 16.0, "dmg": 14.0, "speed": 165.0, "min_stage": 7, "weight": 2.0, "cap": 3, "role": &"front", "made": &"hard", "marks": {&"circle": &"ticks"}},
	&"sneezer": {"name": "코찔찔이", "hint": "숨을 들이마시면 뒤로 돌아가라. 재채기에 날아간다", "script": "res://src/enemies/sneezer.gd", "hp": 38.0, "dmg": 5.0, "speed": 90.0, "min_stage": 7, "weight": 2.0, "cap": 3, "role": &"front", "made": &"soft"},
	&"shield": {"name": "문단속", "hint": "정면은 막힌다. 등 뒤로 돌거나 스킬로 깨라", "script": "res://src/enemies/shield.gd", "hp": 56.0, "dmg": 10.0, "speed": 80.0, "min_stage": 8, "weight": 1.5, "cap": 2, "role": &"front", "made": &"hard", "marks": {&"fan": &"wall"}},
	&"frog": {"name": "메롱개구리", "hint": "혀가 뻗는 줄에서 비켜라. 걸리면 끌려간다", "script": "res://src/enemies/frog.gd", "hp": 32.0, "dmg": 7.0, "speed": 140.0, "min_stage": 8, "weight": 2.0, "cap": 3, "role": &"front", "made": &"soft"},
	&"roller": {"name": "콩벌레", "hint": "벽에 튕겨 돌아온다. 붉은 길을 끝까지 봐라", "script": "res://src/enemies/roller.gd", "hp": 40.0, "dmg": 9.0, "speed": 85.0, "min_stage": 9, "weight": 1.5, "cap": 2, "role": &"special", "made": &"hard", "charge": true, "marks": {&"lane": &"chevrons"}},
	&"splitter": {"name": "세쌍둥이", "hint": "죽으면 셋으로 갈라진다. 구석에서 터뜨리지 마라", "script": "res://src/enemies/splitter.gd", "hp": 50.0, "dmg": 8.0, "speed": 90.0, "min_stage": 10, "weight": 1.5, "cap": 2, "role": &"front", "made": &"soft", "marks": {&"circle": &"swell"}},
	&"mite": {"name": "막내", "hint": "", "script": "res://src/enemies/mite.gd", "hp": 9.0, "dmg": 4.0, "speed": 200.0, "min_stage": 99, "weight": 0.0, "cap": 99, "role": &"front", "made": &"soft"},
	&"hen": {"name": "꼬꼬댁", "hint": "알을 낳는다. 깨기 전에 알부터 부숴라", "script": "res://src/enemies/hen.gd", "hp": 58.0, "dmg": 7.0, "speed": 85.0, "min_stage": 10, "weight": 1.5, "cap": 2, "role": &"front", "made": &"rag"},
	&"chick": {"name": "삐약이", "hint": "", "script": "res://src/enemies/chick.gd", "hp": 7.0, "dmg": 3.0, "speed": 190.0, "min_stage": 99, "weight": 0.0, "cap": 99, "role": &"front", "made": &"rag"},
	&"shaman": {"name": "중얼중얼", "hint": "발밑에 원이 뜨면 멈추지 마라. 먼저 잡아라", "script": "res://src/enemies/shaman.gd", "hp": 32.0, "dmg": 8.0, "speed": 80.0, "min_stage": 11, "weight": 1.5, "cap": 2, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 70.0, "top": -398.0, "marks": {&"circle": &"curse"}},
	&"crab": {"name": "옆집꽃게", "hint": "양옆이 위험하다. 위나 아래에서 쳐라", "script": "res://src/enemies/crab.gd", "hp": 52.0, "dmg": 10.0, "speed": 120.0, "min_stage": 11, "weight": 1.5, "cap": 3, "role": &"front", "made": &"hard", "top": -408.0, "tall": 1.35, "marks": {&"lane": &"dashes"}},
	&"drummer": {"name": "윗집쿵쾅이", "hint": "원에서 나갔다가, 쿵 하면 바로 안으로 들어와라", "script": "res://src/enemies/drummer.gd", "hp": 62.0, "dmg": 9.0, "speed": 75.0, "min_stage": 12, "weight": 1.2, "cap": 2, "role": &"front", "made": &"big", "marks": {&"circle": &"rim"}},
	# --- made third ---
	&"sniper": {"name": "꺽다리", "hint": "붉은 선이 멈추면 선 밖으로 비켜라", "script": "res://src/enemies/sniper.gd", "hp": 24.0, "dmg": 15.0, "speed": 95.0, "min_stage": 13, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 90.0, "top": -275.0, "tall": 1.45, "marks": {&"lane": &"sight"}},
	&"thief": {"name": "좀도둑", "hint": "스킬을 훔쳐 달아난다. 잡으면 돌려받는다", "script": "res://src/enemies/thief.gd", "hp": 34.0, "dmg": 3.0, "speed": 185.0, "min_stage": 13, "weight": 1.2, "cap": 2, "role": &"special", "made": &"rag"},
	&"stalker": {"name": "뒤통수", "hint": "사라지면 등 뒤다. 멈추지 말고 달려라", "script": "res://src/enemies/stalker.gd", "hp": 36.0, "dmg": 9.0, "speed": 150.0, "min_stage": 14, "weight": 1.2, "cap": 2, "role": &"special", "made": &"rag", "marks": {&"fan": &"cut"}},
	&"cactus": {"name": "건들지마", "hint": "때리면 부풀었다가 가시를 쏜다. 부풀면 물러나라", "script": "res://src/enemies/cactus.gd", "hp": 60.0, "dmg": 8.0, "speed": 65.0, "min_stage": 14, "weight": 1.2, "cap": 3, "role": &"front", "made": &"hard", "marks": {&"circle": &"ticks"}},
	&"roly": {"name": "칠전팔기", "hint": "쓰러져도 다시 일어난다. 누웠을 때 끝내라", "script": "res://src/enemies/roly.gd", "hp": 48.0, "dmg": 10.0, "speed": 95.0, "min_stage": 15, "weight": 1.2, "cap": 3, "role": &"front", "made": &"hard", "top": -412.0, "tall": 1.16, "marks": {&"circle": &"splash"}},
	&"mortar": {"name": "대포거북", "hint": "떨어지는 원 밖으로. 대포부터 부숴라", "script": "res://src/enemies/mortar.gd", "hp": 46.0, "dmg": 11.0, "speed": 60.0, "min_stage": 16, "weight": 1.0, "cap": 2, "role": &"ranged", "made": &"hard", "ranged": true, "leash": 50.0},
	&"mole": {"name": "땅굴김씨", "hint": "땅속으로 오면 계속 걸어라. 나온 뒤에 친다", "script": "res://src/enemies/mole.gd", "hp": 40.0, "dmg": 10.0, "speed": 130.0, "min_stage": 16, "weight": 1.2, "cap": 3, "role": &"special", "made": &"rag", "marks": {&"circle": &"ticks"}},
	&"bannerman": {"name": "응원단장", "hint": "깃발 곁의 적은 빨라지고 버틴다. 단장부터", "script": "res://src/enemies/bannerman.gd", "hp": 58.0, "dmg": 8.0, "speed": 95.0, "min_stage": 17, "weight": 0.8, "cap": 1, "role": &"front", "made": &"rag", "top": -270.0, "tall": 2.20, "marks": {&"fan": &"spine"}},
	&"cloud": {"name": "심술구름", "hint": "벼락은 서 있던 자리에 친다. 한쪽으로 쭉 걸어라", "script": "res://src/enemies/cloud.gd", "hp": 34.0, "dmg": 8.0, "speed": 70.0, "min_stage": 17, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"soft", "ranged": true, "leash": 160.0, "marks": {&"circle": &"target"}},
	&"brute": {"name": "큰형님", "hint": "내려찍으면 멀리 달아나라. 충격파가 퍼진다", "more": "밀리지 않고 버틴다. 기절도 절반만 한다. 공격 준비는 6초에 한 번만 끊긴다", "script": "res://src/enemies/brute.gd", "hp": 150.0, "dmg": 16.0, "speed": 70.0, "min_stage": 18, "weight": 0.6, "cap": 1, "role": &"front", "made": &"big", "top": -262.0, "marks": {&"circle": &"rim", &"fan": &"twin"}},
	# --- made last ---
	&"squid": {"name": "먹통문어", "hint": "먹물이 고인 곳은 밟지 마라", "script": "res://src/enemies/squid.gd", "hp": 40.0, "dmg": 8.0, "speed": 75.0, "min_stage": 19, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"soft", "ranged": true, "leash": 110.0, "marks": {&"circle": &"splash"}},
	&"healer": {"name": "약장수", "hint": "다친 적을 고쳐 준다. 제일 먼저 잡아라", "script": "res://src/enemies/healer.gd", "hp": 36.0, "dmg": 5.0, "speed": 120.0, "min_stage": 19, "weight": 1.0, "cap": 1, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 200.0, "top": -402.0, "tall": 1.32},
	&"pinwheel": {"name": "바람개비", "hint": "십자가 돌아간다. 빈칸에서 빈칸으로", "script": "res://src/enemies/pinwheel.gd", "hp": 54.0, "dmg": 10.0, "speed": 80.0, "min_stage": 20, "weight": 1.2, "cap": 2, "role": &"front", "made": &"rag"},
	&"bulb": {"name": "깜빡전구", "hint": "불이 켜지면 떨어져라. 꺼지면 친다", "script": "res://src/enemies/bulb.gd", "hp": 36.0, "dmg": 10.0, "speed": 110.0, "min_stage": 20, "weight": 1.2, "cap": 3, "role": &"special", "made": &"hard"},
	&"sumo": {"name": "씨름꾼", "hint": "코앞에 서지 마라. 잡히면 내던져진다", "more": "밀리지 않고 버틴다. 기절도 절반쯤만 한다. 공격 준비는 6초에 한 번만 끊긴다", "script": "res://src/enemies/sumo.gd", "hp": 135.0, "dmg": 12.0, "speed": 80.0, "min_stage": 21, "weight": 0.8, "cap": 1, "role": &"front", "made": &"big"},
	&"train": {"name": "기차놀이", "hint": "줄지어 달린다. 맨 앞이 가는 길에서 비켜라", "script": "res://src/enemies/train.gd", "hp": 22.0, "dmg": 8.0, "speed": 115.0, "min_stage": 22, "weight": 1.2, "cap": 5, "role": &"special", "made": &"rag", "charge": true, "marks": {&"lane": &"chevrons"}},
	&"eye": {"name": "뭘봐", "hint": "눈길이 훑고 지나간다. 지나간 자리로 들어가라", "script": "res://src/enemies/eye.gd", "hp": 58.0, "dmg": 10.0, "speed": 60.0, "min_stage": 23, "weight": 1.0, "cap": 2, "role": &"ranged", "made": &"soft", "ranged": true, "leash": 150.0},
	&"monkey": {"name": "바나나투수", "hint": "던진 바나나는 돌아온다. 돌아올 때까지 비켜 있어라", "script": "res://src/enemies/monkey.gd", "hp": 34.0, "dmg": 9.0, "speed": 120.0, "min_stage": 23, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 130.0, "marks": {&"lane": &"dashes"}},
	&"band": {"name": "고무줄남매", "hint": "둘 사이에 서지 마라. 하나만 잡으면 끊어진다", "script": "res://src/enemies/band.gd", "hp": 44.0, "dmg": 11.0, "speed": 125.0, "min_stage": 24, "weight": 1.2, "cap": 4, "role": &"special", "made": &"rag"},
	# bosses (hp = base × hp_scale; base 320 before stage 13, 385 from 13 — applied by the Director).
	# Their scripts do not exist yet: until they do, a boss stage is a designed elite formation.
	&"boss_ogre":   {"name": "두억시니", "sub": "철퇴 괴수", "script": "res://src/enemies/boss_ogre.gd", "hp": 320.0, "dmg": 12.0, "speed": 85.0, "boss": true, "min_stage": 3, "weight": 0.0, "cap": 1},
	&"boss_yaksha": {"name": "쌍칼 야차", "sub": "쌍검 살수", "script": "res://src/enemies/boss_yaksha.gd", "hp": 320.0, "dmg": 12.0, "speed": 170.0, "boss": true, "min_stage": 6, "weight": 0.0, "cap": 1},
	&"boss_shaman": {"name": "먹구름 무당", "sub": "벼락 술사", "script": "res://src/enemies/boss_shaman.gd", "hp": 320.0, "dmg": 12.0, "speed": 90.0, "boss": true, "min_stage": 9, "weight": 0.0, "cap": 1},
}

const BOSS_ORDER: Array[StringName] = [&"boss_ogre", &"boss_yaksha", &"boss_shaman"]
const AFFIXES: Array[StringName] = [&"swift", &"steel", &"split", &"volatile"]

## What a kind leaves behind or hatches (its own script calls it into the world).
const BRINGS: Dictionary = {&"splitter": &"mite", &"hen": &"chick"}

static var _cache: Dictionary = {}


## Stage scaling: the curves of the land being played (Land.LIST), times the global dial.
static func hp_scale(stage: int) -> float:
	return Land.hp_at(stage) * Tune.hp


static func dmg_scale(stage: int) -> float:
	return Land.dmg_at(stage) * Tune.dmg


## Formation role of a kind (see the header): &"front" | &"ranged" | &"special".
static func role(kind: StringName) -> StringName:
	if not DATA.has(kind):
		return &"front"
	return DATA[kind].get("role", &"front")


## Px a ranged kind may stray from its formation post (0 = free).
static func leash(kind: StringName) -> float:
	if not DATA.has(kind):
		return 0.0
	return float(DATA[kind].get("leash", 0.0))


## What it leaves the picture as when it dies (Fx.pop).
static func made(kind: StringName) -> StringName:
	return DATA[kind].get("made", &"soft") if DATA.has(kind) else &"soft"


## The mark inside its warnings of this shape (&"circle" | &"fan" | &"lane"), &"" = the shape's plain one.
static func mark(kind: StringName, shape: StringName) -> StringName:
	return (DATA[kind].get("marks", {}) as Dictionary).get(shape, &"") if DATA.has(kind) else &""


static func exists(kind: StringName) -> bool:
	return DATA.has(kind) and ResourceLoader.exists(DATA[kind].script)


## Instantiate an enemy node of `kind` (null if its script is missing).
static func create(kind: StringName) -> Enemy:
	if not DATA.has(kind):
		push_error("EnemyDB: unknown enemy '%s'" % kind)
		return null
	var scr := _script(kind)
	return scr.new() as Enemy if scr != null else null


static func _script(kind: StringName) -> GDScript:
	var path: String = DATA[kind].script
	if not _cache.has(path):
		var loaded: GDScript = null
		if not ResourceLoader.exists(path):
			push_warning("EnemyDB: script missing for '%s' (%s)" % [kind, path])
		else:
			loaded = load(path) as GDScript
			if loaded == null or not loaded.can_instantiate():
				push_error("EnemyDB: script for '%s' failed to load" % kind)
				loaded = null
		_cache[path] = loaded
	return _cache[path]


## Reading a kind's script takes long enough to be seen (some 40 ms on a computer), so it is done where nobody sees it:
## one of them while a page stands still (Ui), and all that a stage brings before it begins (read_all).
static func known(kind: StringName) -> bool:
	return DATA.has(kind) and _cache.has(DATA[kind].script)


## Reads one that is not known yet, those of the chosen land first, in the order they come: of its stages up to `upto`, or of
## the whole game. False = there is none left.
static func warm(land: int, upto: int = Land.STAGES) -> bool:
	var first := Formations.debuts(land)
	for list: Dictionary in [first, DATA]:
		for kind: StringName in list:
			if upto < Land.STAGES and int(first.get(kind, Land.STAGES)) > upto:
				continue
			if not known(kind) and exists(kind):
				_script(kind)
				return true
	return false


## Everybody a stage brings, and whom they bring along: nothing is read in the middle of the fight.
static func read_all(form: Dictionary) -> void:
	while read_next(form, Land.cur):
		pass


## Reads one of them that is not known yet. False = there is none left.
static func read_next(form: Dictionary, land: int) -> bool:
	var first: StringName = Land.LIST[land - 1].first    # (what a splitting elite falls apart into)
	if not known(first):
		_script(first)
		return true
	for w: Dictionary in form.get("waves", []):
		for u: Dictionary in w.units:
			for kind: StringName in [u.kind, BRINGS.get(u.kind, &"")]:
				if kind != &"" and not known(kind) and exists(kind):
					_script(kind)
					return true
	return false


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


## Boss for a boss stage (Cfg.is_boss_stage) and its cycle (1 = the first time round).
static func boss_for(stage: int) -> StringName:
	return BOSS_ORDER[maxi(stage / Cfg.BOSS_EVERY - 1, 0) % BOSS_ORDER.size()]


static func boss_cycle(stage: int) -> int:
	return maxi(stage / Cfg.BOSS_EVERY - 1, 0) / BOSS_ORDER.size() + 1


## Where a kind is met first: Vector2i(land, stage). (0, 0) = in no land that is made (what another enemy leaves behind).
static func first_met(kind: StringName) -> Vector2i:
	for land in range(1, Land.last_made() + 1):
		var at: int = Formations.debuts(land).get(kind, 0)
		if at > 0:
			return Vector2i(land, at)
	return Vector2i.ZERO


## Kinds that are met for the first time in this land on exactly this stage (its opening shows them by name).
static func introduced(stage: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var first := Formations.debuts()
	for k: StringName in first:
		if int(first[k]) == stage:
			out.append(k)
	return out
