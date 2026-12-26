extends Node
## Test tool: scripted fingers, so the touch controls and UI flows can be recorded and checked without
## a person. Loaded by main.gd when --tap or --drag is given (or with --tool=uidrive, e.g. for --key
## or --probe alone).
##
##   --tap=T:X,Y[:HOLD[:ID]];...
##         finger ID (default 0) goes down at real time T (s) on X,Y and lifts HOLD s later (default 0.08)
##   --drag=T:P0>P1[>P2...]:DUR[:ID[:REST]];...
##         finger ID (default 1) goes down at T on P0, glides through the waypoints at an even speed
##         in DUR s, rests REST s (default 0) on the last one and lifts.
##         A waypoint is X,Y — or X,Y@S to stop S seconds there before moving on.
##         A drag may start on a button, cross one, or run while another finger taps: ids are independent.
##   --touch-rate=N    drag events per second (default 60, one per frame)
##   --mouse           finger 0 is the MOUSE (left button + motion): the engine turns it into touch 0,
##                     the way desktop and web builds are played
##   --key=T:NAME[:HOLD];...   keyboard: key NAME ("D", "Left", "K", "Shift", "Space"...) goes down at T
##         and up HOLD s later (default 0.08) — to check that the keyboard still plays the game
##   --tap-log         print one line per event: TAP t=.. f=.. down|move|up id=.. logical=(..) window=(..)
##   --blur=T;T...     the app loses focus at T (a phone call, the home button)
##   --overlay=T0-T1;...   a blank overlay screen is open from T0 to T1 (touches must not leak through it)
##   --probe=T0-T1     print one line per frame in that time span:
##                     PROBE f=.. t=.. pos=(world) scr=(canvas px) vel=(..) stick=(..) act=.. face=..
##                           freeze=(hitstop left) stun=(hit stun left) cd=(dash/skill cooldown left)
##                           tgt=(kind of the enemy being attacked @ its edge distance)
##                           ph=(Director.Phase) n=(actions the hero has started so far: count swings
##                           by its changes) and " locked" while the hero's input is locked
##
## Positions are LOGICAL canvas px (what the UI code uses); a negative X / Y counts from the right /
## bottom edge. Events go through Input.parse_input_event, the same path as a real finger. They are
## delivered at the start of the NEXT frame (this node runs after the world), so a hero that reacts
## one frame after a TAP line reacted in the first frame he possibly could.

const NOTIFY_FOCUS_OUT := 2017          # MainLoop / Node NOTIFICATION_APPLICATION_FOCUS_OUT

var _ev: Array[Dictionary] = []         # {"t", "kind": down|move|up|blur|open|close|keydown|keyup, "id", "pos"}
var _i: int = 0
var _log: bool = false
var _mouse: bool = false
var _probe_a: float = -1.0
var _probe_b: float = -1.0


func _ready() -> void:
	# --tool=uidrive together with --tap / --drag loads this script twice: one driver is enough
	# (two would send every event twice and print every probe line twice).
	for other: Node in get_parent().get_children():
		if other != self and other.get_script() == get_script():
			set_process(false)
			queue_free()
			return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_log = G.args.has("tap-log")
	_mouse = G.args.has("mouse")
	var rate := maxf(5.0, float(G.args.get("touch-rate", 60.0)))
	for part: String in String(G.args.get("tap", "")).split(";", false):
		var f := part.split(":")
		if f.size() < 2:
			continue
		var t := float(f[0])
		var pos := _pos(f[1])
		var hold := float(f[2]) if f.size() > 2 else 0.08
		var id := int(f[3]) if f.size() > 3 else 0
		_ev.append({"t": t, "kind": "down", "id": id, "pos": pos})
		_ev.append({"t": t + maxf(hold, 0.0), "kind": "up", "id": id, "pos": pos})
	for part: String in String(G.args.get("drag", "")).split(";", false):
		var f := part.split(":")
		if f.size() < 3:
			continue
		_add_drag(float(f[0]), f[1], maxf(0.02, float(f[2])), int(f[3]) if f.size() > 3 else 1, float(f[4]) if f.size() > 4 else 0.0, rate)
	for part: String in String(G.args.get("key", "")).split(";", false):
		var f := part.split(":")
		if f.size() < 2:
			continue
		var code := OS.find_keycode_from_string(f[1])
		if code == KEY_NONE:
			push_warning("--key: unknown key '%s'" % f[1])
			continue
		var hold := float(f[2]) if f.size() > 2 else 0.08
		_ev.append({"t": float(f[0]), "kind": "keydown", "id": int(code), "pos": Vector2.ZERO})
		_ev.append({"t": float(f[0]) + maxf(hold, 0.0), "kind": "keyup", "id": int(code), "pos": Vector2.ZERO})
	for s: String in String(G.args.get("blur", "")).split(";", false):
		_ev.append({"t": float(s), "kind": "blur", "id": -1, "pos": Vector2.ZERO})
	for s: String in String(G.args.get("overlay", "")).split(";", false):
		var ab := s.split("-")
		if ab.size() >= 2:
			_ev.append({"t": float(ab[0]), "kind": "open", "id": -1, "pos": Vector2.ZERO})
			_ev.append({"t": float(ab[1]), "kind": "close", "id": -1, "pos": Vector2.ZERO})
	var pr := String(G.args.get("probe", "")).split("-")
	if G.args.has("probe"):
		_probe_a = float(pr[0]) if pr.size() >= 1 and pr[0] != "" else 0.0
		_probe_b = float(pr[1]) if pr.size() >= 2 else 1.0e9
	# stable order: events with the same time keep the order they were written in (a move never
	# comes after its own lift)
	for k in _ev.size():
		_ev[k]["seq"] = k
	_ev.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x.t) < float(y.t) or (float(x.t) == float(y.t) and int(x.seq) < int(y.seq)))


## One finger's path: waypoints at an even speed, optional stops, then a rest and the lift.
func _add_drag(t0: float, path: String, dur: float, id: int, rest: float, rate: float) -> void:
	var pts: Array[Vector2] = []
	var stops: Array[float] = []
	for w: String in path.split(">", false):
		var ws := w.split("@")
		pts.append(_pos(ws[0]))
		stops.append(maxf(0.0, float(ws[1])) if ws.size() > 1 else 0.0)
	if pts.size() < 2:
		return
	var length := 0.0
	var stopped := 0.0
	for k in pts.size():
		if k > 0:
			length += pts[k].distance_to(pts[k - 1])
		if k < pts.size() - 1:
			stopped += stops[k]
	var travel := maxf(0.02, dur - stopped)
	# timeline of legs: [t_from, t_to, from, to] (a stop is a leg that goes nowhere)
	var legs: Array = []
	var at := stops[0]
	if at > 0.0:
		legs.append([0.0, at, pts[0], pts[0]])
	for k in range(1, pts.size()):
		var seg := pts[k].distance_to(pts[k - 1])
		var seg_t := travel * (seg / length if length > 0.0 else 1.0 / float(pts.size() - 1))
		legs.append([at, at + seg_t, pts[k - 1], pts[k]])
		at += seg_t
		if k < pts.size() - 1 and stops[k] > 0.0:
			legs.append([at, at + stops[k], pts[k], pts[k]])
			at += stops[k]
	var total := at
	_ev.append({"t": t0, "kind": "down", "id": id, "pos": pts[0]})
	var steps := maxi(1, int(ceilf(total * rate)))
	var last := pts[0]
	for k in range(1, steps + 1):
		var tt := total * float(k) / float(steps)
		var p := pts[pts.size() - 1]
		for leg: Array in legs:
			if tt <= float(leg[1]) + 0.00001:
				var span := float(leg[1]) - float(leg[0])
				var a: Vector2 = leg[2]
				var b: Vector2 = leg[3]
				p = a.lerp(b, clampf((tt - float(leg[0])) / span, 0.0, 1.0) if span > 0.0 else 1.0)
				break
		if p.distance_squared_to(last) > 0.0001:        # a resting finger sends nothing
			_ev.append({"t": t0 + tt, "kind": "move", "id": id, "pos": p})
			last = p
	_ev.append({"t": t0 + total + maxf(rest, 0.0), "kind": "up", "id": id, "pos": last})


func _pos(s: String) -> Vector2:
	var xy := s.split(",")
	if xy.size() < 2:
		return Vector2.ZERO
	return Vector2(float(xy[0]), float(xy[1]))


## Logical canvas px -> window px (what input events carry before the viewport transforms them).
func _to_window(p: Vector2) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	if p.x < 0.0:
		p.x += vs.x
	if p.y < 0.0:
		p.y += vs.y
	return get_tree().root.get_final_transform() * p


func _process(_delta: float) -> void:
	while _i < _ev.size() and G.rt + 0.0005 >= float(_ev[_i].t):
		var e: Dictionary = _ev[_i]
		_i += 1
		var kind: String = e.kind
		match kind:
			"blur":
				get_tree().root.propagate_notification(NOTIFY_FOCUS_OUT)
				if _log:
					print("TAP t=%.3f f=%d blur" % [G.rt, G.frame])
				continue
			"open":
				if G.ui != null:
					var scr: GDScript = load("res://src/ui/screen.gd")
					G.ui.call("show_screen", scr.new())
				if _log:
					print("TAP t=%.3f f=%d overlay-open" % [G.rt, G.frame])
				continue
			"close":
				if G.ui != null:
					G.ui.call("close_screen")
				if _log:
					print("TAP t=%.3f f=%d overlay-close" % [G.rt, G.frame])
				continue
			"keydown", "keyup":
				var kev := InputEventKey.new()
				kev.keycode = int(e.id) as Key
				kev.physical_keycode = int(e.id) as Key
				kev.pressed = kind == "keydown"
				Input.parse_input_event(kev)
				if _log:
					print("TAP t=%.3f f=%d %s %s" % [G.rt, G.frame, kind, OS.get_keycode_string(int(e.id) as Key)])
				continue
		var wp := _to_window(e.pos)
		if _mouse and int(e.id) == 0:
			if kind == "move":
				var mm := InputEventMouseMotion.new()
				mm.position = wp
				mm.global_position = wp
				mm.button_mask = MOUSE_BUTTON_MASK_LEFT
				Input.parse_input_event(mm)
			else:
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_LEFT
				mb.position = wp
				mb.global_position = wp
				mb.pressed = kind == "down"
				mb.button_mask = MOUSE_BUTTON_MASK_LEFT if mb.pressed else 0
				Input.parse_input_event(mb)
		elif kind == "move":
			var d := InputEventScreenDrag.new()
			d.index = e.id
			d.position = wp
			Input.parse_input_event(d)
		else:
			var tch := InputEventScreenTouch.new()
			tch.index = e.id
			tch.position = wp
			tch.pressed = kind == "down"
			Input.parse_input_event(tch)
		if _log:
			print("TAP t=%.3f f=%d %s id=%d logical=%s window=%s" % [G.rt, G.frame, kind, int(e.id), e.pos, wp])
	if _probe_a >= 0.0 and G.rt >= _probe_a and G.rt <= _probe_b and G.player != null:
		var p := G.player
		var scr_pos: Vector2 = p.get_viewport().get_canvas_transform() * p.global_position
		var kind_now: String = String(p.act.get("kind", &"-")) if p.acting() else "-"
		var tgt := "-"
		if p.acting() and is_instance_valid(p.aim_target):
			tgt = "%s@%d" % [p.aim_target.kind, int(p.position.distance_to(p.aim_target.position) - p.aim_target.radius)]
		print("PROBE f=%d t=%.3f pos=(%.2f,%.2f) scr=(%.2f,%.2f) vel=(%.1f,%.1f) stick=(%.2f,%.2f) act=%s face=%d freeze=%.3f stun=%.2f cd=%.2f/%.2f tgt=%s ph=%d n=%d%s" % [
			G.frame, G.rt, p.position.x, p.position.y, scr_pos.x, scr_pos.y, p.vel.x, p.vel.y, Pad.stick.x, Pad.stick.y, kind_now, p.facing,
			maxf(G.world.hitstop, 0.0), maxf(p.stun_t, 0.0), p.cd_dash.left(), p.cd_skill.left(), tgt,
			int(G.dir.phase) if G.dir != null else -1, p._act_serial, " locked" if p.input_locked else ""])
