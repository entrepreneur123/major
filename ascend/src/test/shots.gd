extends Node
## Test tool: saves screenshots at given real times and/or quits after a while.
##   --shots=DIR --shot-at=1.5,4,9     PNGs named shot_<n>.png (or --shot-name=prefix)
##   --quit-after=SEC

var _times: Array[float] = []
var _dir: String = ""
var _prefix: String = "shot"
var _i: int = 0
var _quit_at: float = -1.0
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dir = G.args.get("shots", "")
	_prefix = G.args.get("shot-name", "shot")
	for s: String in String(G.args.get("shot-at", "")).split(",", false):
		_times.append(float(s))
	_times.sort()
	if G.args.has("quit-after"):
		_quit_at = float(G.args["quit-after"])
	elif not _times.is_empty():
		_quit_at = _times[_times.size() - 1] + 0.3
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)


func _process(_delta: float) -> void:
	if _busy:
		return
	if _dir != "" and _i < _times.size() and G.rt >= _times[_i]:
		_busy = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := "%s/%s_%d.png" % [_dir, _prefix, _i + 1]
		var err := img.save_png(path)
		print("SHOT %s t=%.2f stage=%d err=%d" % [path, G.rt, G.world.stage if G.world != null else 0, err])
		_i += 1
		_busy = false
		return
	if _quit_at >= 0.0 and G.rt >= _quit_at and _i >= _times.size():
		if G.bot_node != null:
			G.bot_node.call(&"finish", "quit")
		print("QUIT t=%.2f frame=%d" % [G.rt, G.frame])
		get_tree().quit()
