extends Node
## Test tool: scripted touches, so UI flows can be screenshotted and checked without a person.
##   --tap=T:X,Y[:HOLD];T:X,Y...        press at real time T (s) at LOGICAL canvas position X,Y; HOLD s (default 0.08)
##   --drag=T:X0,Y0>X1,Y1:DUR[:ID];...  finger ID (default 1) goes down at T, slides to X1,Y1 over DUR s, lifts
## Positions are in logical canvas px (what the UI code uses); negative X / Y count from the right / bottom edge.
## Events go through Input.parse_input_event, i.e. the same path as a real finger.

var _ev: Array[Dictionary] = []      # {"t", "kind": "down"|"move"|"up", "id", "pos"}
var _i: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for part: String in String(G.args.get("tap", "")).split(";", false):
		var f := part.split(":")
		if f.size() < 2:
			continue
		var t := float(f[0])
		var pos := _pos(f[1])
		var hold := float(f[2]) if f.size() > 2 else 0.08
		_ev.append({"t": t, "kind": "down", "id": 0, "pos": pos})
		_ev.append({"t": t + hold, "kind": "up", "id": 0, "pos": pos})
	for part: String in String(G.args.get("drag", "")).split(";", false):
		var f := part.split(":")
		if f.size() < 3:
			continue
		var t := float(f[0])
		var ends := f[1].split(">")
		if ends.size() < 2:
			continue
		var a := _pos(ends[0])
		var b := _pos(ends[1])
		var dur := maxf(0.05, float(f[2]))
		var id := int(f[3]) if f.size() > 3 else 1
		_ev.append({"t": t, "kind": "down", "id": id, "pos": a})
		var steps := maxi(2, int(dur * 30.0))
		for k in range(1, steps + 1):
			_ev.append({"t": t + dur * float(k) / float(steps) * 0.6, "kind": "move", "id": id, "pos": a.lerp(b, float(k) / float(steps))})
		_ev.append({"t": t + dur, "kind": "up", "id": id, "pos": b})
	_ev.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.t) < float(y.t))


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
	while _i < _ev.size() and G.rt >= float(_ev[_i].t):
		var e: Dictionary = _ev[_i]
		_i += 1
		var wp := _to_window(e.pos)
		if e.kind == "move":
			var d := InputEventScreenDrag.new()
			d.index = e.id
			d.position = wp
			Input.parse_input_event(d)
		else:
			var tch := InputEventScreenTouch.new()
			tch.index = e.id
			tch.position = wp
			tch.pressed = e.kind == "down"
			Input.parse_input_event(tch)
			if G.args.has("tap-log"):
				print("TAP t=%.2f %s id=%d logical=%s window=%s" % [G.rt, e.kind, e.id, e.pos, wp])
