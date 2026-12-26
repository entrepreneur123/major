extends Node
## Test tool (--tool=round_probe): watches the Director's round flow, prints its timing and records
## frames from the moment a beat begins — so a start / clear / death beat is captured at the right
## frames without guessing times.
##
##   RP phase=<name> stage=N f=<frame> rt=<real s> t=<world s>      one line per phase / stage change
##   RP show <event> stage=N f=<frame> rt=..                        one line per RoundShow event
##                                                                  (its `events` log, when the show exists)
##   --rp-rec=DIR                 save frames as DIR/f_0001.png …
##   --rp-on=EVENT[:STAGE[:NTH]]  what starts the recording (default start:<current stage>).
##        Several, in the order they happen: --rp-on="start:6;kill:6;start:7" records one after the other
##        into DIR/1, DIR/2, DIR/3 (--rp-len may list a length for each: "1.6;1.6;2.2").
##        start   the stage's intro begins (Phase.INTRO)      warm   the warm-up begins
##        clear   the stage is cleared (Phase.CLEAR)           kill   the round's last kill (RoundShow event)
##        dead    the hero died                                any other word = a RoundShow event of that name
##   --rp-len=SEC (1.6)  --rp-every=N (1)  --rp-delay=SEC (0: start on the event's own frame)
##   --rp-quit            quit when the recording is done
##   --rp-skip=SEC        press a finger on the field SEC seconds after the event (the skip path)
##   --rp-ff=N            run N world steps per frame until the recording is armed, then 1
##   --rp-tap=SEC:X,Y;…   tap LOGICAL canvas point X,Y SEC seconds after the event (a result-screen button…)
##   --rp-kill=SEC        a blow from above kills the hero at real time SEC (the death beat without the wait)
##   --rp-cost            what the show costs per frame while a lockup stands: prints the mean time of one
##                        tick and of one redraw of each of its two canvases (RP cost ..., microseconds)
## Use with --fixed: one frame = 1/60 s.

const PHASE := ["idle", "warmup", "augment", "intro", "fight", "clear", "dead"]
const COST_ON := ["in:num", "in:boss", "in:new", "clear"]
const COST_N := 200

var _dir: String = ""
var _on: String = "start"
var _on_stage: int = -1
var _nth: int = 1
var _len: float = 1.6
var _every: int = 1
var _delay: float = 0.0
var _quit: bool = false
var _skip_at: float = -1.0

var _phase: int = -1
var _stage: int = -1
var _seen: int = 0
var _ev_i: int = 0
var _ev_seen: int = 0                 # entries of the show's log already printed (of events_total)
var _cost: bool = false               # --rp-cost
var _cost_at: int = -1
var _cost_what: String = ""
var _armed_rt: float = -1.0
var _rec_from: float = -1.0
var _rec_n: int = 0
var _tick: int = 0
var _busy: bool = false
var _done: bool = false
var _skip_sent: bool = false
var _taps: Array[Dictionary] = []     # {"t": seconds after the event, "pos": Vector2, "down": bool}
var _tap_i: int = 0
var _kill_rt: float = -1.0
var _skip_up: float = -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ff = maxi(0, int(G.args.get("rp-ff", "0")))      # fast-forward to the moment a recording is armed
	_root = G.args.get("rp-rec", "")
	_jobs = String(G.args.get("rp-on", "start")).split(";", false)
	_lens = String(G.args.get("rp-len", "1.6")).split(";", false)
	_load_job(0)
	_every = maxi(1, int(G.args.get("rp-every", "1")))
	_delay = float(G.args.get("rp-delay", "0"))
	_quit = G.args.has("rp-quit")
	_cost = G.args.has("rp-cost")
	_skip_at = float(G.args.get("rp-skip", "-1"))
	_kill_rt = float(G.args.get("rp-kill", "-1"))
	for part: String in String(G.args.get("rp-tap", "")).split(";", false):
		var f := part.split(":")
		if f.size() < 2:
			continue
		var xy := f[1].split(",")
		if xy.size() < 2:
			continue
		var at := Vector2(float(xy[0]), float(xy[1]))
		_taps.append({"t": float(f[0]), "pos": at, "down": true})
		_taps.append({"t": float(f[0]) + 0.08, "pos": at, "down": false})


var _ff: int = 0


var _root: String = ""
var _jobs: PackedStringArray = PackedStringArray()
var _lens: PackedStringArray = PackedStringArray()
var _job: int = 0


## Recording `i` of the list: what starts it, how long it is, where its frames go.
func _load_job(i: int) -> void:
	_job = i
	var on := _jobs[i].split(":") if i < _jobs.size() else PackedStringArray(["start"])
	_on = on[0]
	_on_stage = int(on[1]) if on.size() > 1 else -1
	_nth = maxi(1, int(on[2])) if on.size() > 2 else 1
	_len = float(_lens[mini(i, _lens.size() - 1)]) if not _lens.is_empty() else 1.6
	_dir = _root
	if _root != "" and _jobs.size() > 1:
		_dir = "%s/%d" % [_root, i + 1]
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
	_seen = 0
	_armed_rt = -1.0
	_rec_n = 0
	_tick = 0
	_done = false
	if _ff > 1:
		G.fast = _ff
		# Nothing is recorded while it fast-forwards, so nothing is drawn either (the software renderer of
		# the capture machine spends most of a run there). Needs --fixed (a step is 1/60 s however short the
		# frame); take it out if the game ever gets GPU particles or a shader that reads TIME.
		RenderingServer.render_loop_enabled = false


func _fire(name_: String, stage: int) -> void:
	# the next recording's event came while this one still runs (the world's clock stands still under
	# a card screen, so a recording can outlast it): this one ends here and the next one starts
	if _armed_rt >= 0.0 and not _done and _job + 1 < _jobs.size():
		var nx := _jobs[_job + 1].split(":")
		if nx[0] == name_ and (nx.size() < 2 or int(nx[1]) == stage) and (nx.size() < 3 or int(nx[2]) <= 1):
			print("RP done frames=%d f=%d rt=%.3f (the next recording starts)" % [_rec_n, G.frame, G.rt])
			_load_job(_job + 1)
	if _armed_rt >= 0.0 or _done:
		return
	if name_ != _on or (_on_stage >= 0 and stage != _on_stage):
		return
	_seen += 1
	if _seen < _nth:
		return
	_armed_rt = G.rt
	_rec_from = G.rt + _delay
	if _ff > 1:
		G.fast = 1
		RenderingServer.render_loop_enabled = true
	print("RP armed on=%s stage=%d f=%d rt=%.3f" % [name_, stage, G.frame, G.rt])


func _process(_delta: float) -> void:
	var d := G.dir
	if d == null:
		return
	if d.phase != _phase or d.stage != _stage:
		_phase = d.phase
		_stage = d.stage
		print("RP phase=%s stage=%d f=%d rt=%.3f t=%.3f" % [PHASE[_phase], _stage, G.frame, G.rt, G.t])
		match _phase:
			Director.Phase.INTRO:
				_fire("start", _stage)
			Director.Phase.WARMUP:
				_fire("warm", _stage)
			Director.Phase.CLEAR:
				_fire("clear", _stage)
			Director.Phase.DEAD:
				_fire("dead", _stage)
	var show: Variant = d.get(&"round_show")
	if typeof(show) == TYPE_OBJECT and is_instance_valid(show):
		var log: Variant = (show as Object).get(&"events")
		if log is Array:
			var arr: Array = log
			# the log keeps its last 96 entries: read on from the count of all entries ever noted
			var total: Variant = (show as Object).get(&"events_total")
			if total != null:
				_ev_i = arr.size() - clampi(int(total) - _ev_seen, 0, arr.size())
				_ev_seen = int(total)
			elif _ev_i > arr.size():
				_ev_i = 0
			while _ev_i < arr.size():
				var e: Dictionary = arr[_ev_i]
				_ev_i += 1
				if _cost and _cost_at < 0 and String(e.get("name", "")) in COST_ON:
					_cost_at = G.frame + 14          # the lockup stands
					_cost_what = String(e.get("name", ""))
				print("RP show %s stage=%d f=%d rt=%.3f" % [e.get("name", "?"), int(e.get("stage", 0)), int(e.get("f", 0)), float(e.get("rt", 0.0))])
				_fire(String(e.get("name", "")), int(e.get("stage", 0)))
	if _cost_at >= 0 and G.frame >= _cost_at and typeof(show) == TYPE_OBJECT and is_instance_valid(show):
		_cost_at = -1
		_measure_cost(show as Node)
	if _kill_rt >= 0.0 and G.rt >= _kill_rt and G.world != null and d.phase != Director.Phase.DEAD:
		var hero := G.world.player
		if hero != null and not hero.dead and d.phase == Director.Phase.FIGHT:
			_kill_rt = -1.0
			hero.invuln_until = 0.0
			hero.mercy_until = 0.0
			hero.shield = 0.0
			hero.hp = 1.0
			G.world.hurt_player(14.0 / maxf(1.0 - hero.stats.get_stat(&"def"), 0.2), hero.position + Vector2(0.0, -200.0), 36.0, true)
	while _armed_rt >= 0.0 and _tap_i < _taps.size() and G.rt >= _armed_rt + float(_taps[_tap_i].t):
		var tp: Dictionary = _taps[_tap_i]
		_tap_i += 1
		_touch(bool(tp.down), _to_window(tp.pos))
	if _armed_rt >= 0.0 and _skip_at >= 0.0:
		if not _skip_sent and G.rt >= _armed_rt + _skip_at:
			_skip_sent = true
			_skip_up = G.rt + 0.08
			_touch(true)
		elif _skip_sent and _skip_up >= 0.0 and G.rt >= _skip_up:
			_skip_up = -1.0
			_touch(false)
	if _busy or _done or _armed_rt < 0.0:
		return
	if G.rt >= _rec_from + _len:
		_done = true
		print("RP done frames=%d f=%d rt=%.3f" % [_rec_n, G.frame, G.rt])
		if _job + 1 < _jobs.size():
			_load_job(_job + 1)
			return
		if _quit:
			if G.bot_node != null:
				G.bot_node.call(&"finish", "quit")
			get_tree().quit()
		return
	if _dir == "" or G.rt < _rec_from:
		return
	_tick += 1
	if (_tick - 1) % _every != 0:
		return
	_busy = true
	var f := G.frame
	_rec_n += 1
	var n := _rec_n
	var to := _dir
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [to, n])
	if n == 1:
		print("RP rec first f=%d" % f)
	_busy = false


## A logical canvas point as a window position (what the engine's input events carry).
func _to_window(logical: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * logical


func _touch(down: bool, at: Vector2 = Vector2.INF) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = down
	var win := Vector2(get_viewport().get_visible_rect().size)
	ev.position = at if at != Vector2.INF else _to_window(Vector2(win.x * 0.5, win.y * 0.62))
	Input.parse_input_event(ev)
	print("RP touch %s f=%d rt=%.3f" % ["down" if down else "up", G.frame, G.rt])


## The show's cost with a lockup on screen: COST_N ticks (of 10 microseconds each: the whole beat
## logic and the redraw request) and COST_N runs of each canvas's drawing, on a throwaway canvas.
func _measure_cost(show: Node) -> void:
	var what := _cost_what
	var t0 := Time.get_ticks_usec()
	for i in COST_N:
		show.call(&"tick", 0.00001)
	var tick_us := float(Time.get_ticks_usec() - t0) / float(COST_N)
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	show.add_child(c)
	c.draw.connect(func() -> void:
		var a := Time.get_ticks_usec()
		for i in COST_N:
			show.call(&"_draw_open", c)
		var b := Time.get_ticks_usec()
		for i in COST_N:
			show.call(&"_draw_masked", c)
		var e := Time.get_ticks_usec()
		print("RP cost %s tick=%.1fus open=%.1fus masked=%.1fus (mean of %d, f=%d)" % [what, tick_us, float(b - a) / float(COST_N), float(e - b) / float(COST_N), COST_N, G.frame])
		c.queue_free(), CONNECT_ONE_SHOT)
	c.queue_redraw()
