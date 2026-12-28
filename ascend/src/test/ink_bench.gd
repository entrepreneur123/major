extends Node2D
## Dev tool (--tool=ink_bench, needs --gfx: a headless run executes no _draw): what ONE call of the
## drawing kit costs in script time, in microseconds. Prints INKBENCH lines and quits.
## Each row is timed inside a real _draw, the mean of --bench-reps (default 5) passes after a warm-up.

var _frame: int = 0
var _reps: int = 5
var _rows: Dictionary = {}          # name -> Array of usec per call, one entry per pass
var _order: Array[String] = []
var _dummy: Enemy = null
var _joints: Rig.Joints = null


func _ready() -> void:
	z_index = 200
	material = Ink.mat()
	_reps = int(G.args.get("bench-reps", "5"))
	position = Vector2(-4000.0, -4000.0)       # off screen: the cost of the calls, not of the pixels


func _process(_dt: float) -> void:
	_frame += 1
	if G.world != null and _dummy == null and _frame > 20:
		_dummy = G.world.spawn_enemy(&"grunt", Vector2(0, -200), {"instant": true})
		var p := G.world.player
		_joints = p.j
	if _frame > 30:
		queue_redraw()
	if _frame > 30 + _reps + 2:
		for k in _order:
			var a: Array = _rows[k]
			var s := 0.0
			var lo := 1e9
			for i in range(1, a.size()):
				s += a[i]
				lo = minf(lo, a[i])
			print("INKBENCH %-34s mean %.3f us  best %.3f us" % [k, s / float(a.size() - 1), lo])
		get_tree().quit()


func _row(name_: String, usec: int, calls: int) -> void:
	if not _rows.has(name_):
		_rows[name_] = []
		_order.append(name_)
	(_rows[name_] as Array).append(float(usec) / float(calls))


func _draw() -> void:
	if _frame <= 30:
		return
	var ci := self
	var p4 := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)])
	var c4 := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
	var uv4 := PackedVector2Array([Vector2(8, 7), Vector2(8, 7), Vector2(8, 9), Vector2(8, 9)])
	var n := 4000
	var t := Time.get_ticks_usec()
	for i in n:
		pass
	var loop_us := Time.get_ticks_usec() - t
	t = Time.get_ticks_usec()
	for i in n:
		ci.draw_primitive(p4, c4, uv4)
	_row("draw_primitive (engine call only)", Time.get_ticks_usec() - t - loop_us, n)
	t = Time.get_ticks_usec()
	for i in n:
		p4[0] = Vector2(1, 2)
		p4[1] = Vector2(3, 2)
		p4[2] = Vector2(3, 4)
		p4[3] = Vector2(1, 4)
	_row("4 packed Vector2 writes", Time.get_ticks_usec() - t - loop_us, n)
	t = Time.get_ticks_usec()
	for i in n:
		Ink.disc(ci, Vector2(5, 5), 4.0, Color.BLACK)
	_row("Ink.disc", Time.get_ticks_usec() - t - loop_us, n)
	t = Time.get_ticks_usec()
	for i in n:
		Ink.seg(ci, Vector2(5, 5), Vector2(25, 9), 4.0, Color.BLACK)
	_row("Ink.seg", Time.get_ticks_usec() - t - loop_us, n)
	t = Time.get_ticks_usec()
	for i in n:
		Ink.limb(ci, Vector2(5, 5), Vector2(25, 9), Vector2(30, 30), 4.0, Color.BLACK)
	_row("Ink.limb (5 prims)", Time.get_ticks_usec() - t - loop_us, n)
	var shape := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		shape.append(Vector2(cos(a) * 30.0, sin(a) * 22.0))
	n = 500
	t = Time.get_ticks_usec()
	for i in n:
		Ink.loop(ci, shape, 4.6, Color.BLACK)
	_row("Ink.loop 24 pts (24 prims)", Time.get_ticks_usec() - t, n)
	t = Time.get_ticks_usec()
	for i in n:
		Ink.poly(ci, shape, Vector2.ZERO, Color.WHITE, 24, 2)
	_row("Ink.poly 24 pts skip 2 (6 prims)", Time.get_ticks_usec() - t, n)
	t = Time.get_ticks_usec()
	for i in n:
		Ink.path(ci, shape, 4.6, Color.BLACK, 2.0, 12)
	_row("Ink.path 12 pts taper (13 prims)", Time.get_ticks_usec() - t, n)
	if _dummy != null and is_instance_valid(_dummy):
		Kit.begin(_dummy, true)
		t = Time.get_ticks_usec()
		for i in n:
			Kit.blob(ci, Kit.DOME, Vector2.ZERO, 24.0, 30.0, Vector2(1.02, 0.98), 0.1, 2.0)
		_row("Kit.blob DOME (30 prims)", Time.get_ticks_usec() - t, n)
		t = Time.get_ticks_usec()
		for i in n:
			Kit.begin(_dummy, true)
		_row("Kit.begin", Time.get_ticks_usec() - t, n)
		t = Time.get_ticks_usec()
		for i in n:
			Kit.eyes(ci, 0.34, -0.5)
		_row("Kit.eyes", Time.get_ticks_usec() - t, n)
	if _joints != null:
		n = 200
		t = Time.get_ticks_usec()
		for i in n:
			Rig.draw(ci, _joints, Pal.DARK, Pal.LIGHT, 2.0, Pal.LIGHT, -1.0, Rig.HEAD_RING)
		_row("Rig.draw (hero figure)", Time.get_ticks_usec() - t, n)
	n = 500
	t = Time.get_ticks_usec()
	for i in n:
		ci.draw_string_outline(G.font_black, Vector2(0, 0), "128", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 8, Color.BLACK)
		ci.draw_string(G.font_black, Vector2(0, 0), "128", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
	_row("number: outline + fill string", Time.get_ticks_usec() - t, n)
