extends Node
## Dev tool (`--tool=parse_all`): load EVERY script under res://src and quit. A script that does not
## parse or compile prints its SCRIPT ERROR — including the screens a headless run never opens, so a
## typo in a menu is caught without tapping through it. A drawing a script asks for by name and that is in no
## book (Brush.art) is a failure too: in the game it would only be missing, without a word.
##   godot --headless --path ascend -- --noui --tool=parse_all        → "PARSE_ALL n scripts, k failed"

func _ready() -> void:
	var n := 0
	var bad := 0
	var named := RegEx.create_from_string("Brush\\.art\\(&\"(\\w+)\", &\"(\\w+)\"\\)")
	var loose := RegEx.create_from_string("Brush\\.art\\(&\"(\\w+)\", [a-z_]+\\)")
	var short := RegEx.create_from_string("\\b_art\\(&\"(\\w+)\"\\)")
	var arts := 0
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
				continue
			var asked: Array = []
			for m in named.search_all(scr.source_code):
				asked.append([m.get_string(1), m.get_string(2)])
			var own := loose.search(scr.source_code)
			if own != null:
				for m in short.search_all(scr.source_code):
					asked.append([own.get_string(1), m.get_string(1)])
			for a: Array in asked:
				arts += 1
				if Brush.art(StringName(a[0]), StringName(a[1])) == null:
					bad += 1
					print("PARSE_ALL no drawing %s/%s, asked for by %s/%s" % [a[0], a[1], dir, f])
	print("PARSE_ALL %d scripts, %d failed (%d drawings asked for by name)" % [n, bad, arts])
	get_tree().quit(1 if bad > 0 else 0)
