extends Node
## Dev tool: everything a job is SEEN by, on one page. Top: its figure before and after the awakening, large
## (idle, and the middle of a run), then at the size of the fight between two other jobs. Middle: its skill
## pictures as the touch pad draws them. Bottom: the pictures of its eight augments and three legacies with
## their names and lines, as the augment screen words them.
##   run.sh 60 gfx --noui --nosave --fixed --tool=job_sheet --job=batter --shots=DIR --shot-at=1

const Pad_ := preload("res://src/ui/touch_pad.gd")

var _paint: Painter
var _jid: StringName
var _figs: Array[Dictionary] = []


class Painter extends Node2D:
	var tool_node: Node
	func _draw() -> void:
		tool_node.call(&"_paint_sheet", self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_jid = StringName(String(G.args.get("job", "knight")))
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
		for run: bool in [false, true]:
			var job := JobDB.create(_jid)
			if awake:
				CardArt.wake(job)
			var j := Rig.Joints.new()
			var pose := Rig.new_pose()
			if run:
				job.run_pose(null, pose, 1.1)
			else:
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
	var job := JobDB.proto(_jid)
	for i in 4:
		UiKit.figure(ci, _figs[i].job, _figs[i].j, Vector2(sz.x * (0.13 + 0.25 * float(i)), 330.0), 2.2)
	var row: Array[StringName] = [&"chain", _jid, &"knight", _jid, &"archer"]
	for i in row.size():
		CardArt.figure(ci, row[i], Vector2(sz.x * (0.1 + 0.2 * float(i)), 500.0), 1.0, G.t, i == 3)
	var ids: Array[StringName] = [job.skill_icon, SkillIcons.awake_of(job.skill_icon)]
	for id: StringName in SkillIcons.ids():
		if SkillIcons.accent(id) == CardArt.accent_of(_jid) and not ids.has(id):
			ids.append(id)
	for i in mini(ids.size(), 4):
		Pad_.draw_button(ci, Vector2(sz.x * (0.15 + 0.235 * float(i)), 630.0), Cfg.BTN_R * 1.35, UiKit.LINE, ids[i], SkillIcons.accent(ids[i]), i == 1, 0.0, "", false, false)
	var cards: Array = []
	for t: Dictionary in job.traits():
		cards.append(["trait", t])
	for l: Dictionary in job.legacies():
		cards.append(["legacy", l])
	var h := (sz.y - 740.0) / 6.0
	for i in cards.size():
		var c: Dictionary = cards[i][1]
		var x := 16.0 + float(i % 2) * sz.x * 0.5
		var y := 736.0 + float(i / 2) * h
		CardArt.draw(ci, Rect2(x, y, h - 14.0, h - 14.0), {"kind": cards[i][0], "id": "%s:%s:%s" % [cards[i][0], _jid, c.id], "job_id": _jid, "build": c.get("build", "")})
		UiKit.text(ci, x + h - 6.0, y + 8.0, String(c.name), 19, Pal.DARK, true)
		var ln := UiKit.lines_of(String(c.desc), 15, sz.x * 0.5 - h - 16.0, false, 4)
		for k in ln.size():
			UiKit.text(ci, x + h - 6.0, y + 38.0 + 21.0 * float(k), ln[k], 15, Pal.DARK, false)
