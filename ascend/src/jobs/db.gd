class_name JobDB
## Job registry. Prototype: 사슬꾼 + 닌자 + 해적 (plus the bare starting figure). A job whose script is
## missing is simply not offered.

const PATHS := {
	&"novice": "res://src/jobs/novice.gd",
	&"chain": "res://src/jobs/chain.gd",
	&"ninja": "res://src/jobs/ninja.gd",
	&"pirate": "res://src/jobs/pirate.gd",
	&"mage": "res://src/jobs/mage.gd",
	&"knight": "res://src/jobs/knight.gd",
	&"archer": "res://src/jobs/archer.gd",
}
## Jobs offered at the stage-1 choice, in card order.
const PLAYABLE: Array[StringName] = [&"chain", &"ninja", &"pirate", &"mage", &"knight", &"archer"]
## A job's grade (Rarity): how unusual it is. It colours the job's card and its codex page, and once
## there are more jobs than card slots it decides how often the card is dealt (Rarity.JOB_WEIGHT).
## An exotic weapon nobody else fights with is 프리즘; a plain soldier's trade is 일반.
const RARITY := {
	&"novice": Rarity.COMMON,
	&"chain": Rarity.PRISM,
	&"ninja": Rarity.EPIC,
	&"pirate": Rarity.RARE,
	&"mage": Rarity.EPIC,
	&"knight": Rarity.COMMON,
	&"archer": Rarity.RARE,
}
## The game is planned for JOB_GOAL jobs. The codex shows the ones that exist and, as closed slots,
## the next ones in line (name and grade only: nothing here is playable or promised in detail).
const JOB_GOAL := 60
const UPCOMING: Array[Dictionary] = [
	{"name": "집행자", "rarity": Rarity.EPIC},
	{"name": "메딕", "rarity": Rarity.RARE},
]


static func exists(id: StringName) -> bool:
	return PATHS.has(id) and ResourceLoader.exists(PATHS[id])


static func create(id: StringName) -> Job:
	if not exists(id):
		push_error("JobDB: job '%s' is not available" % id)
		return null
	var scr := load(PATHS[id]) as GDScript
	if scr == null or not scr.can_instantiate():
		push_error("JobDB: script for '%s' failed to load" % id)
		return null
	return scr.new() as Job


static func playable() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in PLAYABLE:
		if exists(id):
			out.append(id)
	return out


static func rarity(id: StringName) -> int:
	return int(RARITY.get(id, Rarity.COMMON))


static var _protos: Dictionary = {}


## One shared instance of a job to READ from (its name, texts, numbers; the codex and menus use it).
## Never equip it on the player: create() makes the hero's own.
static func proto(id: StringName) -> Job:
	if _protos.has(id):
		return _protos[id]
	var job := create(id) if exists(id) else null
	_protos[id] = job
	return job


static func name_of(id: StringName) -> String:
	var job := proto(id)
	return job.name if job != null else ""
