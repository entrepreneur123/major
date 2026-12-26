extends Node
## Review tool (--tool=rev_who): WHO still draws on a still screen?
## --who-at=SEC (real seconds; default 5.5): from then on, for --who-frames=N frames (default 60), the
## `draw` signal of every CanvasItem in the tree is counted. Prints one WHO line per node that drew
## and a WHO_TOTAL line, then (with --who-lazy) switches OS.low_processor_usage_mode on and reports
## how many of the next N frames the engine really drew (WHO_LAZY), with whole subtrees switched off
## in turn. --who-pause=SEC opens the pause menu at that second (--who-rawpause: only World.paused).
## --who-on-screen: instead of --who-at, start --who-settle=1.5 s after the world got paused by a
## screen (the first card screen of a `--bot --botui --autopick=8` run); --who-phases=1: only "all_on".
## Run it WITHOUT rev_probe / heat_probe: a probe that reads the renderer every frame keeps the
## screen refreshing by itself.

var _at: float = 5.5
var _n: int = 60
var _seen: int = 0
var _hooked: bool = false
var _count: Dictionary = {}
var _lazy_from: int = -1
var _drawn0: int = 0
var _real: float = 0.0
var _pause_at: float = -1.0
var _on_screen: bool = false
var _screen_since: float = -1.0
var _settle: float = 1.5
var _phases: int = 99


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 900000
	_at = float(G.args.get("who-at", "5.5"))
	_n = int(G.args.get("who-frames", "60"))
	_pause_at = float(G.args.get("who-pause", "-1"))
	_on_screen = G.args.has("who-on-screen")
	_settle = float(G.args.get("who-settle", "1.5"))
	_phases = int(G.args.get("who-phases", "99"))


## Which part keeps the screen refreshing: whole subtrees are switched off in turn (they stop
## processing; nothing is removed) and the frames the engine still draws are counted.
const PHASES := ["all_on", "world_off", "ui_off", "world_and_ui_off", "everything_else_off_too"]
var _phase: int = 0


func _set_phase() -> void:
	var name := String(PHASES[_phase])
	var main := get_parent()
	for c in main.get_children():
		if c == self:
			continue
		var off := false
		if c == G.world:
			off = name in ["world_off", "world_and_ui_off", "everything_else_off_too"]
		elif c == G.ui:
			off = name in ["ui_off", "world_and_ui_off", "everything_else_off_too"]
		else:
			off = name == "everything_else_off_too"
		c.process_mode = Node.PROCESS_MODE_DISABLED if off else Node.PROCESS_MODE_INHERIT


func _hook(n: Node) -> void:
	if n is CanvasItem:
		var scr: Script = n.get_script()
		var path := String(get_tree().root.get_path_to(n)) + (" (" + scr.resource_path.get_file() + ")" if scr != null and scr.resource_path != "" else "")
		(n as CanvasItem).draw.connect(func() -> void: _count[path] = int(_count.get(path, 0)) + 1)
	for c in n.get_children():
		_hook(c)


func _process(delta: float) -> void:
	_real += delta if G.fixed_dt <= 0.0 else G.fixed_dt
	if _pause_at >= 0.0 and _real >= _pause_at:
		_pause_at = -1.0
		Save.sound = false
		if G.args.has("who-rawpause") or G.ui == null:
			G.world.paused = true          # the bare world pause: what a card screen does to the fight
		else:
			G.ui.call("open_pause")
	if _on_screen:
		# wait for a screen that pauses the world (cards, result), then give it a moment to settle
		if G.world == null or not G.world.paused:
			_screen_since = -1.0
			return
		if _screen_since < 0.0:
			_screen_since = _real
		if _real - _screen_since < _settle:
			return
	elif _real < _at:
		return
	if not _hooked:
		_hooked = true
		_hook(get_tree().root)
		return
	if _lazy_from >= 0:
		if Engine.get_process_frames() - _lazy_from >= _n:
			print("WHO_LAZY phase=%s frames_processed=%d frames_drawn=%d" % [PHASES[_phase], Engine.get_process_frames() - _lazy_from, Engine.get_frames_drawn() - _drawn0])
			_phase += 1
			if _phase >= mini(PHASES.size(), _phases):
				OS.low_processor_usage_mode = false
				get_tree().quit()
				return
			_set_phase()
			_lazy_from = Engine.get_process_frames()
			_drawn0 = Engine.get_frames_drawn()
		return
	_seen += 1
	if _seen < _n:
		return
	var total := 0
	var keys := _count.keys()
	keys.sort()
	for k: String in keys:
		total += int(_count[k])
		print("WHO %s draws=%d in %d frames" % [k, int(_count[k]), _n])
	print("WHO_TOTAL nodes_that_drew=%d draws=%d frames=%d paused=%s" % [keys.size(), total, _n, str(G.world.paused) if G.world != null else "?"])
	if G.args.has("who-lazy"):
		OS.low_processor_usage_mode = true
		_lazy_from = Engine.get_process_frames()
		_drawn0 = Engine.get_frames_drawn()
	else:
		get_tree().quit()
