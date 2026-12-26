extends Node
## SKILL BUTTON SHEET — dev tool for art reviews. The game is stopped and covered by a white sheet
## that shows the skill buttons exactly as the touch pad draws them (TouchPad.draw_button).
##   --tool=skill_sheet [--sheet=states|big|small|forms]
##     states  (default) every picture (rows) in every state (columns): ready, just back (the pop and
##             the ring that leaves), pressed, cooling early, cooling late, unavailable, see-through.
##             Awakened pictures carry the awakened ring. Real size: run it with RES=1920x3200 for 2x.
##     big     every picture alone, three times the real size (for judging the drawing itself)
##     small   every picture ready, real size, on one line each job (what a phone shows)
##     forms   the 마법사 before his awakening and in each of its forms, side by side: the figure (hat,
##             staff head), the skill button, the small and the big bolt as they fly. Turn the PNG
##             grey to check the rule: the forms must still be told apart, by shape alone.
##   Add --shots=DIR --shot-at=1 to save a PNG.

const Pad_ := preload("res://src/ui/touch_pad.gd")

static var ROWS: Array[StringName] = [&"chain_storm", &"chain_storm_awake", &"ninja_flurry", &"ninja_flurry_awake",
	&"pirate_keg", &"pirate_broadside", &"mage_blast", &"mage_fire", &"mage_ice", &"mage_bolt",
	&"archer_pierce", &"archer_pierce_awake", &"knight_cut", &"knight_cut_awake", &"sub_storm", &"sub_slash", &"sub_keg", &"sub_pierce", &"sub_cut", &"generic"]
static var AWAKE: Dictionary = {&"chain_storm_awake": true, &"ninja_flurry_awake": true, &"pirate_broadside": true, &"mage_fire": true, &"mage_ice": true,
	&"mage_bolt": true, &"archer_pierce_awake": true, &"knight_cut_awake": true}
const COLS: Array[String] = ["ready", "just back", "pressed", "cooling", "cooling", "unavailable", "see-through"]

var _layer: CanvasLayer
var _paint: Painter
var _page: String = "states"
var _forms: Array[Dictionary] = []   # the forms page: one row for the plain mage, one for each form


class Painter extends Node2D:
	var tool_node: Node
	func _draw() -> void:
		tool_node.call(&"_paint_sheet", self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = String(G.args.get("sheet", "states"))
	for id: StringName in SkillIcons.ids():          # the pictures the jobs bring themselves (<id>_art.gd)
		if not ROWS.has(id):
			ROWS.append(id)
			AWAKE[id] = String(id).ends_with("_awake")
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bg)
	_paint = Painter.new()
	_paint.tool_node = self
	_paint.material = Ink.mat()
	_layer.add_child(_paint)
	_stop_game.call_deferred()


func _stop_game() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false
	if G.ui != null:
		G.ui.process_mode = Node.PROCESS_MODE_DISABLED
		G.ui.set("visible", false)


## The game underneath is frozen; this tool drives the clocks itself (the shots tool reads G.rt).
func _process(delta: float) -> void:
	var dt := G.fixed_dt if G.fixed_dt > 0.0 else minf(delta, 0.05)
	G.rt += dt
	G.t += dt
	G.frame += 1
	_paint.queue_redraw()


func _paint_sheet(ci: CanvasItem) -> void:
	var sz := get_viewport().get_visible_rect().size
	var lw := UiKit.LINE
	var r := Cfg.BTN_R
	match _page:
		"forms":
			_paint_forms(ci, sz)
		"big":
			var cols := 2
			var cw := sz.x / float(cols)
			var ch := (sz.y - 20.0) / ceilf(float(ROWS.size()) / float(cols))
			var rr := minf(cw, ch - 34.0) * 0.5 - 14.0
			for i in ROWS.size():
				var c := Vector2(cw * (float(i % cols) + 0.5), 10.0 + ch * (float(i / cols) + 0.5) - 8.0)
				Pad_.draw_button(ci, c, rr, lw * rr / r, ROWS[i], SkillIcons.accent(ROWS[i]), AWAKE.has(ROWS[i]), 0.0, "", false, false)
				_text(ci, Vector2(c.x, c.y + rr + 30.0), String(ROWS[i]), 16)
		"small":
			var n := ROWS.size()
			var pitch := minf(Cfg.BTN_PITCH, (sz.x - 20.0) / 5.0)
			for i in n:
				var c := Vector2(sz.x * 0.5 + (float(i % 5) - 2.0) * pitch, sz.y * 0.5 + (float(i / 5) - 0.5) * 170.0)
				Pad_.draw_button(ci, c, r, lw, ROWS[i], SkillIcons.accent(ROWS[i]), AWAKE.has(ROWS[i]), 0.0, "", false, false)
		_:
			var left := 20.0
			var cw := (sz.x - left * 2.0) / float(COLS.size())
			var top := 44.0
			var ch := (sz.y - top - 8.0) / float(ROWS.size())
			for k in COLS.size():
				_text(ci, Vector2(left + cw * (float(k) + 0.5), 26.0), COLS[k], 16)
			for i in ROWS.size():
				var id := ROWS[i]
				var tint := SkillIcons.accent(id)
				var awake := AWAKE.has(id)
				var y := top + ch * (float(i) + 0.5)
				for k in COLS.size():
					var c := Vector2(left + cw * (float(k) + 0.5), y)
					match k:
						0: Pad_.draw_button(ci, c, r, lw, id, tint, awake, 0.0, "", false, false)
						1: Pad_.draw_button(ci, c, r, lw, id, tint, awake, 0.0, "", false, false, 0.05, 0.0, 0.55)
						2: Pad_.draw_button(ci, c, r, lw, id, tint, awake, 0.0, "", true, false, -0.07)
						3: Pad_.draw_button(ci, c, r, lw, id, tint, awake, 0.78, "7", false, false)
						4: Pad_.draw_button(ci, c, r, lw, id, tint, awake, 0.2, "2", false, false)
						5: Pad_.draw_button(ci, c, r, lw, id, tint, awake, 0.0, "", false, true)
						6:
							# a body under the button: the disc thins out, outline and picture stay
							Ink.rrect(ci, Rect2(c.x - 22.0, c.y - 64.0, 44.0, 128.0), 20.0, Pal.DARK)
							Pad_.draw_button(ci, c, r, lw, id, tint, awake, 0.0, "", false, false, 0.0, 1.0)


func _text(ci: CanvasItem, at: Vector2, s: String, fs: int) -> void:
	ci.draw_string(G.font_bold, Vector2(at.x - 200.0, at.y), s, HORIZONTAL_ALIGNMENT_CENTER, 400.0, fs, Pal.a(Pal.DARK, 0.7))


## The forms page: one column for the mage before his awakening and one for each form.
func _paint_forms(ci: CanvasItem, sz: Vector2) -> void:
	if _forms.is_empty():
		var plain := JobDB.create(&"mage")
		_forms.append({"job": plain, "name": plain.name, "icon": plain.skill_icon, "skill": plain.skill_label, "awake": false,
			"pose": Rig.new_pose(), "j": Rig.Joints.new()})
		for f in plain.awaken_forms():
			var job := JobDB.create(&"mage")
			job.set_awaken_form(StringName(String(f.id)))
			CardArt.wake(job)
			var form: Object = job.get(&"_form")
			_forms.append({"job": job, "name": String(f.name), "icon": StringName(String(f.icon)), "skill": String(form.get(&"skill_label")),
				"awake": true, "pose": Rig.new_pose(), "j": Rig.Joints.new()})
	var n := _forms.size()
	var cw := sz.x / float(n)
	var fs := minf(2.3, cw / 80.0)
	var y_fig := sz.y * 0.36
	for i in n:
		var row := _forms[i]
		var job: Job = row.job
		var x := cw * (float(i) + 0.5)
		_text(ci, Vector2(x, sz.y * 0.07), String(row.name), 22)
		var pose: PackedFloat32Array = row.pose
		var j: Rig.Joints = row.j
		Rig.idle(pose, job.stance, G.t + float(i) * 0.7)
		Rig.solve(pose, j)
		UiKit.figure(ci, job, j, Vector2(x - 6.0 * fs, y_fig), fs)
		# the two bolts as they fly (age: well out of the staff)
		var age := 0.3 + fmod(G.t, 0.2)
		job.call(&"_draw_bolt", ci, 0, Vector2(x + 24.0, sz.y * 0.46), Vector2.RIGHT, age, 1)
		job.call(&"_draw_bolt", ci, 1, Vector2(x + 34.0, sz.y * 0.53), Vector2.RIGHT, age, 2)
		var r := minf(Cfg.BTN_R, cw * 0.3)
		var icon: StringName = row.icon
		Pad_.draw_button(ci, Vector2(x, sz.y * 0.69), r, UiKit.LINE * r / Cfg.BTN_R, icon, SkillIcons.accent(icon), bool(row.awake), 0.0, "", false, false)
		_text(ci, Vector2(x, sz.y * 0.69 + r + 34.0), String(row.skill), 18)
