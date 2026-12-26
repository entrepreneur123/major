class_name JobDB
## Job registry. A job whose script is missing is simply not offered.
##
## ADDING A JOB takes its own files and one line in each table below, nothing else:
##   src/jobs/<id>.gd       the rules (extends Job; `var accent: Color` says its colour)
##   src/jobs/<id>_look.gd  what the figure wears and holds
##   src/jobs/<id>_art.gd   its pictures: static func icons() adds the skill buttons to SkillIcons,
##                          static func cards() the pictures of its augments to CardArt

const PATHS := {
	&"novice": "res://src/jobs/novice.gd",
	&"chain": "res://src/jobs/chain.gd",
	&"ninja": "res://src/jobs/ninja.gd",
	&"pirate": "res://src/jobs/pirate.gd",
	&"mage": "res://src/jobs/mage.gd",
	&"knight": "res://src/jobs/knight.gd",
	&"archer": "res://src/jobs/archer.gd",
	&"axe": "res://src/jobs/axe.gd",
	&"medic": "res://src/jobs/medic.gd",
	&"hacker": "res://src/jobs/hacker.gd",
	&"driver": "res://src/jobs/driver.gd",
	&"batter": "res://src/jobs/batter.gd",
	&"cook": "res://src/jobs/cook.gd",
	&"boxer": "res://src/jobs/boxer.gd",
	&"fireman": "res://src/jobs/fireman.gd",
	&"fisher": "res://src/jobs/fisher.gd",
	&"carp": "res://src/jobs/carp.gd",
	&"magic": "res://src/jobs/magic.gd",
	&"tamer": "res://src/jobs/tamer.gd",
}
## Jobs offered at the stage-1 choice, in card order.
const PLAYABLE: Array[StringName] = [&"chain", &"ninja", &"pirate", &"mage", &"knight", &"archer",
	&"axe", &"medic", &"hacker", &"driver", &"batter", &"cook",
	&"boxer", &"fireman", &"fisher", &"carp", &"magic", &"tamer"]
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
	&"axe": Rarity.EPIC,
	&"medic": Rarity.RARE,
	&"hacker": Rarity.PRISM,
	&"driver": Rarity.EPIC,
	&"batter": Rarity.COMMON,
	&"cook": Rarity.COMMON,
	&"boxer": Rarity.COMMON,
	&"fireman": Rarity.RARE,
	&"fisher": Rarity.RARE,
	&"carp": Rarity.EPIC,
	&"magic": Rarity.PRISM,
	&"tamer": Rarity.EPIC,
}
## The game is planned for JOB_GOAL jobs. The codex shows the ones that exist and, as closed slots,
## the next ones in line (name and grade only: nothing here is playable or promised in detail).
const JOB_GOAL := 60
const UPCOMING: Array[Dictionary] = [
	{"name": "권투선수", "rarity": Rarity.COMMON},
	{"name": "소방관", "rarity": Rarity.RARE},
	{"name": "낚시꾼", "rarity": Rarity.RARE},
	{"name": "목수", "rarity": Rarity.EPIC},
	{"name": "마술사", "rarity": Rarity.PRISM},
	{"name": "조련사", "rarity": Rarity.EPIC},
]


static func exists(id: StringName) -> bool:
	return PATHS.has(id) and ResourceLoader.exists(PATHS[id])


## The scripts that draw the jobs' own pictures (<id>_art.gd), for SkillIcons and CardArt.
static func art_scripts() -> Array[GDScript]:
	var out: Array[GDScript] = []
	for id: StringName in PATHS:
		var path := String(PATHS[id]).trim_suffix(".gd") + "_art.gd"
		if ResourceLoader.exists(path):
			var scr := load(path) as GDScript
			if scr != null:
				out.append(scr)
	return out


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
