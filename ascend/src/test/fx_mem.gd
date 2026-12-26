extends Node
## Test tool (--tool=fx_mem, with gfx): what the effect pictures cost in texture memory. Prints FXMEM lines:
## at the start, after every job was made once (what the codex does), after every job's hit was drawn once.
class Pad2 extends Node2D:
	var art: Brush.Art = null
	func _ready() -> void:
		material = Ink.mat()
	func _draw() -> void:
		if art != null:
			Brush.stamp(self, art, 0, 0, Vector2(200, 200), Vector2(60, 0), Vector2(0, 60), Pal.DARK)


func _say(what: String) -> void:
	print("FXMEM %-22s textures %.1f MB" % [what, float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) / 1048576.0])


func _ready() -> void:
	for i in 10:
		await get_tree().process_frame
	_say("start")
	var jobs: Array[Job] = []
	for j: StringName in JobDB.playable():
		jobs.append(JobDB.create(j))
	for i in 5:
		await get_tree().process_frame
	_say("all jobs made")
	var pad := Pad2.new()
	add_child(pad)
	var worst := 0.0
	for j in jobs:
		pad.art = Brush.art(j.id, &"hit")
		pad.queue_redraw()
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		worst = maxf(worst, float(Time.get_ticks_usec() - t) / 1000.0)
	for i in 5:
		await get_tree().process_frame
	_say("all hits drawn once")
	print("FXMEM slowest change of a book: %.1f ms for the whole frame" % worst)
	var each := PackedStringArray()
	for j in jobs:
		var t := Time.get_ticks_usec()
		Brush.warm([j.id])
		each.append("%s %.1f" % [j.id, float(Time.get_ticks_usec() - t) / 1000.0])
	print("FXMEM ms to load a book again: ", ", ".join(each))
	get_tree().quit()
