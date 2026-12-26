extends Node
## Review tool (--tool=rev_probe): the reviewer's own measure of what a frame costs, made without a
## hook on any game node, so it can be held against heat_probe's numbers.
##
##   script_ms   from before the first _process of the frame to the moment the renderer starts
##               (RenderingServer.frame_pre_draw): every _process, every deferred call and every _draw
##               of the frame, the test bot, the HUD and the UI included. Wall clock, and the main
##               thread's own CPU time when the LD_PRELOAD shim of OUT/tools is loaded (it answers
##               OS.get_environment("HEAT_CPU_US")); -1 without it.
##   draws/prims draw calls and primitives of the frame just rendered (all viewport render-info types)
##   objects     Performance.OBJECT_COUNT / OBJECT_NODE_COUNT every --rev-objs=SEC game seconds, with
##               the number of bodies on the field next to it
##   bodies      with --rev-count: how many enemy _draw calls ran per frame (costs a signal per body)
##
## Run with --gfx --fixed --seed=N. Prints  REV {json}  after --rev-frames frames counted from game
## second --rev-from, appends it to --rev-out=FILE and quits (--rev-stay keeps running).
## --rev-series=FILE also writes every frame's cost (one JSON line: cpu, wall, alive per frame).
## Switches: --rev-twos=N (Enemy.twos_from), --rev-nohold (Enemy.hold_frozen off), --rev-sound,
##   --rev-step=HZ  the world steps HZ times a game second (G.fixed_dt = 1/HZ): a 30 fps phone, repeatable
##   --rev-maxfps=N force Engine.max_fps (real-time runs)
##   --rev-lazy=SEC from that real second on OS.low_processor_usage_mode is on; REV then also reports
##                  how many frames the engine really drew
##   --rev-pause=SEC open the pause menu at that real second (after --rev-marks: with the hurt wash,
##                  the flash and the rush lines called one frame earlier); with --rev-rawpause the
##                  world is paused without a menu, so the held sheet stays in view

var _label: String = "run"
var _from: float = 3.0
var _want: int = 600
var _out: String = ""
var _stay: bool = false
var _count: bool = false
var _objs_every: float = 0.0
var _objs_next: float = 0.0
var _lazy_at: float = -1.0
var _pause_at: float = -1.0
var _marks: bool = false
var _paused: bool = false
var _marked: bool = false

var _t0: int = 0
var _c0: int = 0
var _open: bool = false
var _has_cpu: bool = false
var _done: bool = false
var _vp: RID
var _types: PackedInt32Array = PackedInt32Array()
var _hooked: Dictionary = {}
var _bodies: int = 0
var _drawn0: int = -1
var _proc0: int = -1

var _s_wall := PackedFloat32Array()
var _s_cpu := PackedFloat32Array()
var _s_draws := PackedFloat32Array()
var _s_prims := PackedFloat32Array()
var _s_bodies := PackedFloat32Array()
var _s_alive := PackedFloat32Array()
var _fz_frames: int = 0
var _fz_stops: int = 0
var _fz_sec: float = 0.0
var _fz_was: bool = false
var _span: float = 0.0


class Head extends Node:
	var host: Node
	func _process(_dt: float) -> void:
		host.call(&"_begin")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = String(G.args.get("rev-label", "run"))
	_from = float(G.args.get("rev-from", "3"))
	_want = maxi(10, int(G.args.get("rev-frames", "600")))
	_out = String(G.args.get("rev-out", ""))
	_stay = G.args.has("rev-stay")
	_count = G.args.has("rev-count")
	_objs_every = float(G.args.get("rev-objs", "0"))
	_lazy_at = float(G.args.get("rev-lazy", "-1"))
	_pause_at = float(G.args.get("rev-pause", "-1"))
	_marks = G.args.has("rev-marks")
	if not G.args.has("rev-sound"):
		Save.sound = false
	var es: Script = load("res://src/game/enemy.gd")
	if G.args.has("rev-twos") and "twos_from" in es:
		es.set("twos_from", int(G.args.get("rev-twos", "10")))
	if G.args.has("rev-nohold") and "hold_frozen" in es:
		es.set("hold_frozen", false)
	if G.args.has("rev-step"):
		G.fixed_dt = 1.0 / maxf(float(G.args.get("rev-step", "60")), 1.0)
	if G.args.has("rev-maxfps"):
		Engine.max_fps = int(G.args.get("rev-maxfps", "60"))
	_has_cpu = OS.get_environment("HEAT_CPU_US") != ""
	_vp = get_viewport().get_viewport_rid()
	for k: String in ClassDB.class_get_enum_constants(&"RenderingServer", &"ViewportRenderInfoType"):
		if not k.ends_with("MAX"):
			_types.append(ClassDB.class_get_integer_constant(&"RenderingServer", k))
	var h := Head.new()
	h.host = self
	h.process_priority = -1000000
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(h)
	RenderingServer.frame_pre_draw.connect(_pre)
	RenderingServer.frame_post_draw.connect(_post)


func _cpu() -> int:
	return int(OS.get_environment("HEAT_CPU_US"))


func _begin() -> void:
	var w := G.world
	if _count and w != null:
		for e in w.enemies:
			var id := e.get_instance_id()
			if not _hooked.has(id):
				_hooked[id] = true
				e.draw.connect(_body)
	if w != null and _pause_at >= 0.0 and not _paused:
		if _marks and not _marked and G.rt >= _pause_at - 0.02:
			_marked = true
			w.fx.hurt_wash(true)
			w.fx.flash(Pal.DARK, 1.0, 0.2)
			w.fx.speed_lines(0.31)      # not a whole number of frames: its last drawing still shows it
		if G.rt >= _pause_at and G.args.has("rev-rawpause"):
			_paused = true
			w.paused = true           # the sheet is paused with no menu over it: what it holds stays in view
		elif G.rt >= _pause_at and G.ui != null and G.ui.has_method("open_pause"):
			_paused = true
			G.ui.call("open_pause")
	if _lazy_at >= 0.0 and G.rt >= _lazy_at and not OS.low_processor_usage_mode:
		OS.low_processor_usage_mode = true
		_drawn0 = Engine.get_frames_drawn()
		_proc0 = Engine.get_process_frames()
	if _objs_every > 0.0 and G.rt >= _objs_next and w != null:
		_objs_next = G.rt + _objs_every
		print("REVOBJ t=%.1f objects=%d nodes=%d bodies=%d shots=%d extras=%d stage=%d" % [G.rt, int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), w.enemies.size(), w.projectiles.size(), w.extras.size(), w.director.stage])
	_bodies = 0
	_open = true
	if _has_cpu:
		_c0 = _cpu()
	_t0 = Time.get_ticks_usec()


func _body() -> void:
	_bodies += 1


func _pre() -> void:
	if not _open or _done:
		return
	var now := Time.get_ticks_usec()
	var c1 := _cpu() if _has_cpu else 0
	_open = false
	if G.rt < _from or G.world == null:
		return
	_s_wall.append(float(now - _t0) / 1000.0)
	_s_cpu.append(float(c1 - _c0) / 1000.0 if _has_cpu else -1.0)
	_s_bodies.append(float(_bodies))
	_s_alive.append(float(G.world.enemies.size()))
	# hit-stops: how many there were, how many frames and seconds the world stood still in them
	var fr: bool = G.world.frozen
	if fr:
		_fz_frames += 1
		_fz_sec += G.fixed_dt if G.fixed_dt > 0.0 else get_process_delta_time()
		if not _fz_was:
			_fz_stops += 1
	_fz_was = fr
	_span += G.fixed_dt if G.fixed_dt > 0.0 else get_process_delta_time()


func _post() -> void:
	if _done or _s_wall.is_empty():
		return
	var d := 0
	var p := 0
	for t in _types:
		d += RenderingServer.viewport_get_render_info(_vp, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		p += RenderingServer.viewport_get_render_info(_vp, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	_s_draws.append(float(d))
	_s_prims.append(float(p))
	if _s_wall.size() >= _want:
		_finish()


static func _stat(a: PackedFloat32Array) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var n := s.size()
	if n == 0:
		return {"med": -1.0, "p95": -1.0, "mean": -1.0}
	var sum := 0.0
	for v in s:
		sum += v
	return {"med": snappedf(s[n / 2], 0.001), "p95": snappedf(s[mini(n - 1, int(n * 0.95))], 0.001), "mean": snappedf(sum / n, 0.001), "max": snappedf(s[n - 1], 0.001)}


func _finish() -> void:
	_done = true
	var es: Script = load("res://src/game/enemy.gd")
	var row := {
		"label": _label, "n": _s_wall.size(), "seed": G.seed_base, "step_hz": snappedf(1.0 / G.fixed_dt, 0.1) if G.fixed_dt > 0.0 else 0.0,
		"wall": _stat(_s_wall), "cpu": _stat(_s_cpu), "draws": _stat(_s_draws), "prims": _stat(_s_prims),
		"alive": _stat(_s_alive), "bodies_drawn": _stat(_s_bodies) if _count else {},
		"twos_from": es.get("twos_from") if "twos_from" in es else -1,
		"hold": es.get("hold_frozen") if "hold_frozen" in es else false,
		"seconds": snappedf(_span, 0.001), "stops": _fz_stops, "frozen_frames": _fz_frames, "frozen_sec": snappedf(_fz_sec, 0.001),
		"max_fps": Engine.max_fps,
	}
	if _drawn0 >= 0:
		row["lazy_processed"] = Engine.get_process_frames() - _proc0
		row["lazy_drawn"] = Engine.get_frames_drawn() - _drawn0
	var line := JSON.stringify(row)
	print("REV ", line)
	var series := String(G.args.get("rev-series", ""))
	if series != "":
		# every frame's cost, so two builds (and repeats of one) can be held frame against frame
		var sf := FileAccess.open(series, FileAccess.WRITE)
		if sf != null:
			sf.store_line(JSON.stringify({"label": _label, "cpu": Array(_s_cpu), "wall": Array(_s_wall), "alive": Array(_s_alive)}))
			sf.close()
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.READ_WRITE if FileAccess.file_exists(_out) else FileAccess.WRITE)
		if f != null:
			f.seek_end()
			f.store_line(line)
			f.close()
	if not _stay:
		get_tree().quit()
