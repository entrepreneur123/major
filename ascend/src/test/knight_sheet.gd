extends Node
## Dev tool (track knight): his skill pictures as the touch pad draws them (big, then every state at real
## size, next to two of the old ones), and his figure before and after the awakening, as cards show it.
##   run.sh 60 --gfx -- --noui --nosave --fixed --tool=knight_sheet --shots=DIR --shot-at=1

const Pad_ := preload("res://src/ui/touch_pad.gd")
const ROWS: Array[StringName] = [&"knight_cut", &"knight_cut_awake", &"sub_cut", &"chain_storm", &"ninja_flurry"]

var _paint: Painter
var _figs: Array[Dictionary] = []


class Painter extends Node2D:
	var tool_node: Node
	func _draw() -> void:
		tool_node.call(&"_paint_sheet", self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	_paint = Painter.new()
	_paint.tool_node = self
	_paint.material = Ink.mat()
	layer.add_child(_paint)
	for awake: bool in [false, true]:
		var job := JobDB.create(&"knight")
		if awake:
			CardArt.wake(job)
		var j := Rig.Joints.new()
		var pose := Rig.new_pose()
		job.idle_pose(null, pose, 1.0)
		Rig.solve(pose, j)
		_figs.append({"job": job, "j": j})
	_stop_game.call_deferred()


func _stop_game() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false


func _process(delta: float) -> void:
	var dt := G.fixed_dt if G.fixed_dt > 0.0 else minf(delta, 0.05)
	G.rt += dt
	G.t += dt
	G.frame += 1
	_paint.queue_redraw()


func _paint_sheet(ci: CanvasItem) -> void:
	var sz := get_viewport().get_visible_rect().size
	var r := Cfg.BTN_R
	for i in ROWS.size():
		var id := ROWS[i]
		var tint := SkillIcons.accent(id)
		var awake := id == &"knight_cut_awake"
		if i < 3:
			var big := sz.x / 6.0 - 12.0
			Pad_.draw_button(ci, Vector2(sz.x * (float(i) * 2.0 + 1.0) / 6.0, big + 16.0), big, UiKit.LINE * big / r, id, tint, awake, 0.0, "", false, false)
		var y := sz.x / 3.0 + 80.0 + float(i) * (r * 2.0 + 10.0)
		for k in 5:
			var c := Vector2(sz.x * (float(k) + 0.5) / 5.0, y)
			match k:
				0: Pad_.draw_button(ci, c, r, UiKit.LINE, id, tint, awake, 0.0, "", false, false)
				1: Pad_.draw_button(ci, c, r, UiKit.LINE, id, tint, awake, 0.0, "", true, false, -0.07)
				2: Pad_.draw_button(ci, c, r, UiKit.LINE, id, tint, awake, 0.78, "7", false, false)
				3: Pad_.draw_button(ci, c, r, UiKit.LINE, id, tint, awake, 0.2, "2", false, false)
				4: Pad_.draw_button(ci, c, r, UiKit.LINE, id, tint, awake, 0.0, "", false, true)
	for i in _figs.size():
		UiKit.figure(ci, _figs[i].job, _figs[i].j, Vector2(sz.x * (0.3 + 0.42 * float(i)), sz.y - 40.0), 2.6)
