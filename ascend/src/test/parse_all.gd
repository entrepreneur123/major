extends Node
## Dev tool (`--tool=parse_all`): load EVERY script under res://src and quit. A script that does not
## parse or compile prints its SCRIPT ERROR — including the screens a headless run never opens, so a
## typo in a menu is caught without tapping through it.
##   godot --headless --path ascend -- --noui --tool=parse_all        → "PARSE_ALL n scripts, k failed"

func _ready() -> void:
	var n := 0
	var bad := 0
	var dirs: Array[String] = ["res://src"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for sub in d.get_directories():
			dirs.append(dir + "/" + sub)
		for f in d.get_files():
			if not f.ends_with(".gd"):
				continue
			n += 1
			var scr := load(dir + "/" + f) as GDScript
			if scr == null or not scr.can_instantiate():
				bad += 1
				print("PARSE_ALL failed: %s/%s" % [dir, f])
	print("PARSE_ALL %d scripts, %d failed" % [n, bad])
	get_tree().quit(1 if bad > 0 else 0)
