extends Node
## Dev tool: what the trainer's dogs and the pirate's kegs cost to draw. A pack of nine is drawn 300 times over in one _draw.
##   tools/run.sh 60 --gfx -- --nosave --noui --tool=dog_cost
## Prints DOG_COST us per pack (the script's part) and what the renderer was given for one pack.

const Pack := preload("res://src/jobs/tamer_pack.gd")
const Keg := preload("res://src/jobs/pirate_keg.gd")


class Board extends Node2D:
	var what: Callable
	var times: int = 1
	var us: float = 0.0

	func _draw() -> void:
		if not what.is_valid():
			return
		var t0 := Time.get_ticks_usec()
		for i in times:
			what.call(self)
		us = float(Time.get_ticks_usec() - t0) / float(maxi(times, 1))


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var b := Board.new()
	b.material = Ink.mat()
	b.position = Vector2(360.0, 640.0)
	layer.add_child(b)
	Brush.warm([&"tamer", &"pirate"] as Array[StringName])
	var pack: Node2D = Pack.new()
	pack.n = 9
	pack.start(Vector2.ZERO, Vector2.UP, 1.0)
	pack.set("_age", 1.0)
	for i in 9:
		pack.get("_at")[i] = Vector2(-160.0 + 40.0 * i, 20.0 * float(i % 3))
	await _one("empty", b, func(_ci: CanvasItem) -> void: pass)
	await _one("pack of 9", b, func(ci: CanvasItem) -> void:
		pack.draw_row(ci, false)
		pack.draw_row(ci, true))
	var keg: Node2D = Keg.new()
	keg.material = Ink.mat()
	keg.position = b.position
	layer.add_child(keg)
	b.what = Callable()
	b.queue_redraw()
	for i in 3:
		await RenderingServer.frame_post_draw
	print("DOG_COST with a keg: primitives %d, draw calls %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	pack.free()
	get_tree().quit()


func _one(name: String, b: Board, what: Callable) -> void:
	b.what = what
	b.times = 300
	var best := INF
	for i in 8:
		b.queue_redraw()
		await RenderingServer.frame_post_draw
		best = minf(best, b.us)
	b.times = 1
	for i in 3:
		b.queue_redraw()
		await RenderingServer.frame_post_draw
	print("DOG_COST %s: %.0f us of script (best of 8 x 300), primitives %d, draw calls %d" % [name, best,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
