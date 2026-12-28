extends Node
## Dev tool (--tool=heat_probe): WHAT A FRAME COSTS, split by system, and what it leaves behind.
## Run it with --gfx (a headless run executes no _draw code) on a fixed, seeded fight, so two builds
## play the very same frames:
##   run.sh 200 --gfx -- --bot --fixed --seed=1 --invincible --stage=14 --job=ninja \
##        --tool=heat_probe --heat-label=crowd14_ninja --heat-from=3 --heat-frames=900
## Prints  HEAT {json}  when the window is over (and appends it to --heat-out=FILE), then quits
## (--heat-stay keeps the game running).
##
## WHAT IS MEASURED, every frame of the window (median and 95th percentile are reported):
##   frame_ms    all script work of the frame: from before the first _process to after the last _draw
##               (a deferred call queued by the last _process runs after every redraw queued before it)
##   tick_ms     World._process: director, hero, enemies, projectiles, warnings, the effect kit's tick
##               and the camera (WITHOUT the test bot's own planning, which is timed apart as bot_ms)
##   draw split  the time from one node's `draw` signal (it fires right before its _draw) to the next:
##               hero · enemies · shots (projectiles + extras) · fx_ground (warnings, rings, marks, orbs)
##               · fx_under · fx_top · fx_text · fx_back · hud · pad · ui (anything else in the UI layer)
##   other_ms    frame_ms minus all of the above (autoloads, the UI's own tick, this probe)
##   draws / prims   draw calls and primitives of the last rendered frame (RenderingServer)
##   render_ms   the renderer's own CPU time for the root viewport (canvas culling, batching, GL
##               calls); under Xvfb the GL driver is a software one, so this is not a phone's number
##   new_objs    Objects created during the frame (nodes, RefCounted: read off the ObjectDB's running
##               instance counter), without this probe's own
##   mallocs     heap allocations of the main thread during the script part of the frame, and
##   mallocs_rs  during the rest of it (the renderer). Only when the game was started with
##               LD_PRELOAD=<OUT>/tools/malloc_count.so (it answers getenv("HEAT_MALLOCS")); else -1
##   frame_cpu_ms   the same frame as frame_ms, in CPU time of the main thread (the shim answers
##               getenv("HEAT_CPU_US")): it does not count time spent waiting for a core, so it is the
##               number to compare two builds by on a shared machine; -1 without the shim
## and every --heat-objs=SEC seconds one line  HEATOBJ t=.. objects=.. nodes=.. resources=.. mem_kb=..
##
## SCENES. Without --heat-scene the run is whatever the other arguments start (a bot fight, the title
## when there is no --bot / --stage, ...).
##   --heat-scene=storm [--heat-crowd=20]   the worst effect moment, held: the crowd round the hero is
##        topped up to N bodies every step (so there is always something to hit and to kill) and the
##        skill is ready again the moment it ends, so it is cast back to back. Use with --bot
##        --invincible --stage=14 --job=...
##   --heat-scene=pause [--heat-pause-at=4]  the pause screen is opened at that real time and stays
##   --heat-off   measure nothing (use it for seeded captures: the scene and the mute below still apply)
## SOUND IS MUTED for the run (in memory only, nothing is saved) unless --heat-sound is given: Sfx.play
## throttles by the wall clock and then draws from G.rng_fx, the generator that also seeds enemies,
## so with sound on two runs of one seed drift apart after a few seconds and cannot be compared.
##   --heat-twos=N   set Enemy.twos_from (from how many bodies the calm ones are drawn on twos)
##   --heat-nolobes  work every burst outline out again (Fx.lobe_cache off)
##   --heat-nohold   draw every body again on a hit-stop frame (Enemy.hold_frozen off). With
##        --heat-notwos --heat-nohold a build must draw the very frames of the build before the budget.
##   --heat-notwos   turn the crowd's "calm bodies on twos" draw budget off (Enemy.twos_from): with it
##        off, a build must draw the very same frames as the build before the budget existed
##   --heat-fps   measure real frame pacing instead (no --fixed): prints the mean and the spread of the
##        real time between frames, to check a frame cap

const CATS: Array[StringName] = [&"hero", &"enemies", &"shots", &"fx_ground", &"fx_back", &"fx_under", &"fx_top", &"fx_text", &"hud", &"pad", &"ui"]
const STORM_KINDS: Array[StringName] = [&"grunt", &"mite", &"slime", &"grunt", &"charger", &"grunt", &"mite", &"slinger"]

var _label: String = "run"
var _from: float = 3.0
var _want: int = 600
var _out: String = ""
var _stay: bool = false
var _objs_every: float = 0.0
var _objs_next: float = 0.0
var _scene: String = ""
var _crowd: int = 20
var _pause_at: float = 4.0
var _fps_mode: bool = false
var _off: bool = false
var _nosplit: bool = false        # --heat-nosplit: no draw hooks (frame_ms without the probe's own marks)

var _t0: int = 0                  # frame start (Head)
var _ta: int = 0                  # just before World._process
var _tb: int = 0                  # just after it
var _cur: int = -1                # category the running interval belongs to (-1 = none yet)
var _last: int = 0
var _acc := PackedInt64Array()
var _bot_usec: int = 0
var _done: bool = false
var _started: bool = false
var _hooked: Dictionary = {}      # instance id -> true
var _vp: RID
var _canvas_type: int = -1
var _id_prev: int = -1
var _own_objs: int = 0
var _storm_i: int = 0
var _storm_rng := RandomNumberGenerator.new()
var _rider: Node2D = null
var _paused_done: bool = false
var _real_prev: int = 0
var _has_malloc: bool = false
var _m_cost: int = 0              # allocations one reading of the counter costs by itself
# The main thread's own CPU time (the shim answers getenv("HEAT_CPU_US")): the wall clock also counts
# the time this thread waited for a core, which on a shared machine is most of the noise.
var _has_cpu: bool = false
var _cpu_cost: float = 0.0        # microseconds one reading costs by itself
var _c0: int = 0
var _bot_cpu: int = 0
var _bot_reads: int = 0
var _s_cpu := PackedFloat32Array()
var _en_draws: int = 0            # bodies whose _draw ran this frame (a plain count: no clock in it)
var _s_en_draws := PackedFloat32Array()
var _m0: int = 0                  # counter at the frame's start
var _m1: int = -1                 # counter at the last frame's end
var _m_rs: int = 0                # allocations between the last frame's end and this frame's start

# samples
var _s_frame := PackedFloat32Array()
var _s_tick := PackedFloat32Array()
var _s_bot := PackedFloat32Array()
var _s_other := PackedFloat32Array()
var _s_cat: Array[PackedFloat32Array] = []
var _s_draws := PackedFloat32Array()
var _s_prims := PackedFloat32Array()
var _s_objs_drawn := PackedFloat32Array()
var _s_render := PackedFloat32Array()
var _s_new := PackedFloat32Array()
var _s_en := PackedFloat32Array()
var _s_real := PackedFloat32Array()
var _s_mal := PackedFloat32Array()
var _s_mal_rs := PackedFloat32Array()
var _obj_rows: Array[String] = []
var _obj_first: Dictionary = {}
var _obj_last: Dictionary = {}


class Head extends Node:
	var host: Node
	func _process(_dt: float) -> void:
		host.call(&"_frame_begin")


class Tail extends Node:
	var host: Node
	func _process(_dt: float) -> void:
		# twice: what he stands on is asked for in the middle of drawing (Player.Stand) and is drawn after the first call
		(func() -> void: host.call_deferred(&"_frame_end")).call_deferred()


class MarkA extends Node:
	var host: Node
	func _process(_dt: float) -> void:
		host.set(&"_ta", Time.get_ticks_usec())


class MarkB extends Node:
	var host: Node
	func _process(_dt: float) -> void:
		host.set(&"_tb", Time.get_ticks_usec())


## Rides in world.extras: the storm scene acts once per WORLD step, like the bot.
class Rider extends Node2D:
	var dead: bool = false
	var host: Node
	func tick(dt: float) -> void:
		host.call(&"_storm_step", dt)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = String(G.args.get("heat-label", "run"))
	_from = float(G.args.get("heat-from", "3"))
	_want = maxi(10, int(G.args.get("heat-frames", "600")))
	_out = String(G.args.get("heat-out", ""))
	_stay = G.args.has("heat-stay")
	_objs_every = float(G.args.get("heat-objs", "0"))
	_scene = String(G.args.get("heat-scene", ""))
	_crowd = int(G.args.get("heat-crowd", "20"))
	_pause_at = float(G.args.get("heat-pause-at", "4"))
	_fps_mode = G.args.has("heat-fps")
	_nosplit = G.args.has("heat-nosplit")
	_off = G.args.has("heat-off")
	if not G.args.has("heat-sound"):
		Save.sound = false
	if G.args.has("heat-notwos") or G.args.has("heat-twos"):
		var es: Script = load("res://src/game/enemy.gd")
		if "twos_from" in es:
			es.set("twos_from", int(G.args.get("heat-twos", "99999")))
	if G.args.has("heat-nohold"):
		var es2: Script = load("res://src/game/enemy.gd")
		if "hold_frozen" in es2:
			es2.set("hold_frozen", false)
	if G.args.has("heat-nolobes"):
		var fs: Script = load("res://src/game/fx.gd")
		if "lobe_cache" in fs:
			fs.set("lobe_cache", false)
	_storm_rng.seed = G.seed_base * 3 + 4242
	_acc.resize(CATS.size())
	for i in CATS.size():
		_s_cat.append(PackedFloat32Array())
	var h := Head.new()
	h.host = self
	h.process_priority = -100000
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(h)
	var t := Tail.new()
	t.host = self
	t.process_priority = 100000
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(t)
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	for k: String in ClassDB.class_get_enum_constants(&"RenderingServer", &"ViewportRenderInfoType"):
		if k.ends_with("CANVAS"):
			_canvas_type = ClassDB.class_get_integer_constant(&"RenderingServer", k)
	_has_malloc = OS.get_environment("HEAT_MALLOCS") != ""
	if _has_malloc:
		var a := _mallocs()
		var b := _mallocs()
		_m_cost = b - a
	_has_cpu = OS.get_environment("HEAT_CPU_US") != ""
	if _has_cpu:
		var c_a := _cpu()
		for i in 400:
			_cpu()
		_cpu_cost = float(_cpu() - c_a) / 401.0
	_setup_marks.call_deferred()


func _mallocs() -> int:
	return int(OS.get_environment("HEAT_MALLOCS"))


func _cpu() -> int:
	return int(OS.get_environment("HEAT_CPU_US"))


## The two marks stand right before and right after the World in tree order (same priority), so the
## time between them is World._process and nothing else.
func _setup_marks() -> void:
	var w := G.world
	if w == null:
		return
	var main := w.get_parent()
	var a := MarkA.new()
	a.host = self
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	main.add_child(a)
	main.move_child(a, w.get_index())
	var b := MarkB.new()
	b.host = self
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	main.add_child(b)
	main.move_child(b, w.get_index() + 1)


func _frame_begin() -> void:
	_cur = -1
	for i in _acc.size():
		_acc[i] = 0
	_bot_usec = 0
	if not _nosplit and not _off:
		_hook_all()
	_scene_step()
	if _has_malloc:
		_m0 = _mallocs()
		_m_rs = _m0 - _m1 - _m_cost if _m1 >= 0 else 0
	_bot_cpu = 0
	_bot_reads = 0
	_en_draws = 0
	if _has_cpu:
		_c0 = _cpu()
	_t0 = Time.get_ticks_usec()      # the probe's own housekeeping above is not part of the frame
	_last = _t0


# --- hooks: one `draw` signal per node of interest ------------------------------------------------------------

func _hook_all() -> void:
	var w := G.world
	if w == null:
		return
	_hook(w.player, 0)
	_hook(w.player._stand, 0)
	for e in w.enemies:
		_hook(e, 1)
	for p in w.projectiles:
		_hook(p, 2)
	for x in w.extras:
		_hook(x, 2)
		_wrap_bot(x)
	if w.fx != null:
		for c in w.fx.get_children():
			if c is Fx.Layer:
				var l := c as Fx.Layer
				var cat := 6
				match l.kind:
					Fx.L_GROUND:
						cat = 3
					Fx.L_BACK:
						cat = 4
					Fx.L_UNDER:
						cat = 5
					Fx.L_TEXT:
						cat = 7
				_hook(l, cat)
	if G.ui != null:
		_hook_ui(G.ui, 0)


func _hook_ui(n: Node, depth: int) -> void:
	if n is CanvasItem:
		var cat := 10
		var scr: Script = n.get_script()
		if scr != null:
			var f := scr.resource_path.get_file()
			if f == "hud.gd":
				cat = 8
			elif f == "touch_pad.gd":
				cat = 9
		_hook(n as CanvasItem, cat)
	if depth < 4:
		for c in n.get_children():
			_hook_ui(c, depth + 1)


func _hook(n: CanvasItem, cat: int) -> void:
	if n == null:
		return
	var id := n.get_instance_id()
	if _hooked.has(id):
		return
	_hooked[id] = true
	n.draw.connect(_mark.bind(cat))


func _mark(cat: int) -> void:
	var now := Time.get_ticks_usec()
	if cat == 1:
		_en_draws += 1
	if _cur >= 0:
		_acc[_cur] += now - _last
	_cur = cat
	_last = now


## The test bot plans inside the world tick (it rides in world.extras): its time is taken out of tick_ms.
func _wrap_bot(x: Node) -> void:
	if x.has_meta(&"heat_wrapped") or not (&"fn" in x):
		return
	x.set_meta(&"heat_wrapped", true)
	var orig: Callable = x.get(&"fn")
	if not orig.is_valid():
		return
	x.set(&"fn", func(dt: float) -> void:
		var c := _cpu() if _has_cpu else 0
		var t := Time.get_ticks_usec()
		orig.call(dt)
		_bot_usec += Time.get_ticks_usec() - t
		if _has_cpu:
			_bot_cpu += _cpu() - c
			_bot_reads += 2)


# --- scenes -----------------------------------------------------------------------------------------------------

func _scene_step() -> void:
	var w := G.world
	if w == null:
		return
	if _scene == "storm":
		if _rider == null or not is_instance_valid(_rider) or _rider.is_queued_for_deletion():
			_rider = Rider.new()
			_rider.host = self
			w.add_extra(_rider)
			_hooked[_rider.get_instance_id()] = true
	elif _scene == "pause" and not _paused_done and G.rt >= _pause_at:
		_paused_done = true
		if G.ui != null and G.ui.has_method("open_pause"):
			G.ui.call("open_pause")


func _storm_step(_dt: float) -> void:
	var w := G.world
	var p := w.player
	if p == null or p.dead or p.input_locked or w.director.phase != Director.Phase.FIGHT:
		return
	var alive := 0
	for e in w.enemies:
		if not e.dead:
			alive += 1
	var guard := 0
	while alive < _crowd and guard < 3:
		guard += 1
		alive += 1
		_storm_i += 1
		var ang := _storm_rng.randf() * TAU
		var at := p.position + Vector2(cos(ang), sin(ang)) * _storm_rng.randf_range(150.0, 300.0)
		w.spawn_enemy(STORM_KINDS[_storm_i % STORM_KINDS.size()], at, {"instant": true})
	# the skill is ready again the moment the hero is free to cast it
	if not p.cd_skill.ready():
		p.cd_skill.reset()
	if not p.acting() or p.act.get("kind", &"") == &"basic":
		Pad.press(&"skill")
		Pad.release(&"skill")


# --- the frame's end ------------------------------------------------------------------------------------------

func _frame_end() -> void:
	var now := Time.get_ticks_usec()
	var c1 := _cpu() if _has_cpu else 0
	if _cur >= 0:
		_acc[_cur] += now - _last
	_cur = -1
	var m_frame := -1
	if _has_malloc:
		_m1 = _mallocs()
		m_frame = _m1 - _m0 - _m_cost
	if _done or _off or _t0 == 0:
		return
	# objects created since the last frame end: the ObjectDB stamps every new instance with a running
	# counter (the bits above the slot number); this probe's own marker objects are taken off
	var stamp := RefCounted.new()
	var id_now := (stamp.get_instance_id() & 0x7fffffffffffffff) >> 24
	var created := id_now - _id_prev - 1 if _id_prev >= 0 else 0
	_id_prev = id_now
	if G.rt < _from:
		return
	if not _started:
		_started = true
		_objs_next = G.rt
		_real_prev = 0
	if _objs_every > 0.0 and G.rt >= _objs_next:
		_objs_next += _objs_every
		_obj_row()
	if _fps_mode:
		var r := Time.get_ticks_usec()
		if _real_prev != 0:
			_s_real.append(float(r - _real_prev) / 1000.0)
		_real_prev = r
	var frame_us := now - _t0
	var tick_us := maxi(0, _tb - _ta - _bot_usec)
	var sum := tick_us + _bot_usec
	for i in CATS.size():
		_s_cat[i].append(float(_acc[i]) / 1000.0)
		sum += _acc[i]
	_s_frame.append(float(frame_us - _bot_usec) / 1000.0)
	_s_en_draws.append(float(_en_draws))
	# the same frame in CPU time of this thread (the readings' own cost taken off); -1 without the shim
	_s_cpu.append(maxf(0.0, float(c1 - _c0 - _bot_cpu) - _cpu_cost * float(1 + _bot_reads)) / 1000.0 if _has_cpu else -1.0)
	_s_tick.append(float(tick_us) / 1000.0)
	_s_bot.append(float(_bot_usec) / 1000.0)
	_s_other.append(float(maxi(0, frame_us - sum)) / 1000.0)
	_s_draws.append(float(_info(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)))
	_s_prims.append(float(_info(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)))
	_s_objs_drawn.append(float(_info(RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)))
	_s_render.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu())
	_s_new.append(float(created))
	_s_mal.append(float(m_frame))
	_s_mal_rs.append(float(_m_rs) if _has_malloc else -1.0)
	var en := 0
	if G.world != null:
		for e in G.world.enemies:
			if not e.dead:
				en += 1
	_s_en.append(float(en))
	if _s_frame.size() >= _want:
		_finish()


func _info(what: int) -> int:
	var n := 0
	if _canvas_type >= 0:
		n += RenderingServer.viewport_get_render_info(_vp, _canvas_type, what)
	n += RenderingServer.viewport_get_render_info(_vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, what)
	return n


func _obj_row() -> void:
	var d := {
		"t": snappedf(G.rt, 0.01),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"mem_kb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0),
		"enemies": G.world.enemies.size() if G.world != null else 0,
	}
	# what the effect kit holds: its live effects and the pooled ones waiting for the next hit (the
	# pools only ever grow to the caps: MAX_PARTS + MAX_SHAPES + MAX_UNDER + MAX_GROUND + MAX_TEXTS + ...)
	if G.world != null and G.world.fx != null:
		var held := 0
		var pooled := 0
		for k: StringName in [&"_parts", &"_shapes", &"_under_shapes", &"_ground_shapes", &"_lanes", &"_texts", &"_ghosts", &"_corpses"]:
			var v: Variant = G.world.fx.get(k)
			if v is Array:
				held += (v as Array).size()
		for k: StringName in [&"_part_pool", &"_shape_pool", &"_text_pool", &"_ghost_pool", &"_corpse_pool"]:
			var v: Variant = G.world.fx.get(k)
			if v is Array:
				pooled += (v as Array).size()
		d["fx_live"] = held
		d["fx_pooled"] = pooled
	if _obj_first.is_empty():
		_obj_first = d
	_obj_last = d
	print("HEATOBJ %s" % JSON.stringify(d))


static func _stat(a: PackedFloat32Array) -> Dictionary:
	if a.is_empty():
		return {"med": 0.0, "p95": 0.0, "mean": 0.0, "max": 0.0}
	var s := a.duplicate()
	s.sort()
	var n := s.size()
	var sum := 0.0
	for v in s:
		sum += v
	return {"med": snappedf(s[n / 2], 0.001), "p95": snappedf(s[mini(n - 1, int(float(n) * 0.95))], 0.001),
		"mean": snappedf(sum / float(n), 0.001), "max": snappedf(s[n - 1], 0.001)}


func _finish() -> void:
	_done = true
	var res := {
		"label": _label, "frames": _s_frame.size(), "from": _from, "seed": G.seed_base,
		"stage": G.world.stage if G.world != null else 0,
		"frame_ms": _stat(_s_frame), "frame_cpu_ms": _stat(_s_cpu), "enemy_draws": _stat(_s_en_draws), "tick_ms": _stat(_s_tick), "bot_ms": _stat(_s_bot), "other_ms": _stat(_s_other),
		"draws": _stat(_s_draws), "prims": _stat(_s_prims), "items": _stat(_s_objs_drawn), "render_ms": _stat(_s_render),
		"new_objs": _stat(_s_new), "enemies": _stat(_s_en),
		"mallocs": _stat(_s_mal), "mallocs_rs": _stat(_s_mal_rs),
		"canvas_info": _canvas_type >= 0,
	}
	var draw_sum := 0.0
	for i in CATS.size():
		var st := _stat(_s_cat[i])
		res[String(CATS[i]) + "_ms"] = st
		draw_sum += float(st.mean)
	res["draw_ms_mean"] = snappedf(draw_sum, 0.001)
	if not _s_new.is_empty():
		var tot := 0.0
		for v in _s_new:
			tot += v
		res["new_objs_per_s"] = snappedf(tot / (float(_s_new.size()) / 60.0), 0.1)
	if not _obj_first.is_empty():
		res["objs_first"] = _obj_first
		res["objs_last"] = _obj_last
	if _fps_mode and _s_real.size() > 10:
		res["real_frame_ms"] = _stat(_s_real)
		res["fps"] = snappedf(1000.0 / maxf(float(_stat(_s_real).mean), 0.001), 0.1)
		res["max_fps"] = Engine.max_fps
	var line := JSON.stringify(res)
	print("HEAT %s" % line)
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.READ_WRITE if FileAccess.file_exists(_out) else FileAccess.WRITE)
		if f != null:
			f.seek_end()
			f.store_line(line)
			f.close()
	if not _stay:
		if G.bot_node != null:
			G.bot_node.call(&"finish", "quit")
		get_tree().quit()
