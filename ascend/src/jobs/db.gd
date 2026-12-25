class_name JobDB
## Job registry. Prototype: 닌자 + 해적 (plus the bare starting figure).

const PATHS := {
	&"novice": "res://src/jobs/novice.gd",
	&"ninja": "res://src/jobs/ninja.gd",
	&"pirate": "res://src/jobs/pirate.gd",
}
## Jobs offered at the stage-1 choice, in card order.
const PLAYABLE: Array[StringName] = [&"ninja", &"pirate"]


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
