extends Node
## THE MARKS OF ALL JOBS ON ONE SHEET — dev tool. One row per job of Touch.TABLE, four columns:
## light · medium · heavy · heavy with a crit, each on a standing enemy that is just being struck, at
## the frame the mark is clearest, at the size it has in a fight (1.2 px per world px).
##   RES=2160x2640 ... gfx --tool=touch_sheet --play --nosave --touch-out=/path/sheet.png
##   --touch=<job>[,<job>]   instead: EVERY frame of these jobs' marks, one row per power (60 fps, with
##                           the freeze the job really gets), so the opening and the coming apart show
##   --touch-dir=<degrees>   the way of the blow (default 0 = to the right; the sheet tilts it a little
##                           from column to column, as in a fight)
##   --touch-kind=<enemy>    who is struck (default grunt)
## A job that is not in the game yet is drawn in the colour given to it here.

const NAMES := ["light", "medium", "heavy", "heavy + crit"]
const CLASS := [&"light", &"medium", &"heavy", &"heavy"]
const COLS := {&"mage_fire": "MAGE_FIRE", &"mage_ice": "MAGE_ICE", &"mage_bolt": "MAGE_BOLT", &"dog": "TAMER"}
const FALLBACK := {&"boxer": "4d7c0f", &"fireman": "0e7490", &"fisher": "7c6f3a", &"carp": "4a4fc4", &"magic": "7e4b8e", &"tamer": "5e7d6a", &"dog": "5e7d6a"}
const CELL := Vector2(208.0, 178.0)
const LEFT := 92.0
const PER_COL := 11

var _layer: CanvasLayer
var _root: Node2D
var _back: Painter
var _stage: Node2D
var _front: Painter
var _marks: Array = []                  # Fx.Shape
var _labels: Array[Dictionary] = []
var _wait: int = 0
var _size := Vector2(1800.0, 2200.0)


class Painter extends Node2D:
	var tool_node: Node
	var behind: bool
	func _draw() -> void:
		tool_node.call(&"_paint", self, behind)


static func colour(id: StringName) -> Color:
	var map := (Pal as Script).get_script_constant_map()
	var key: String = COLS.get(id, String(id).to_upper())
	if map.has(key):
		return map[key]
	return Color(String(FALLBACK.get(id, "101114")))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(bg)
	_root = Node2D.new()
	_layer.add_child(_root)
	_back = _painter(true)
	_stage = Node2D.new()
	_root.add_child(_stage)
	_front = _painter(false)
	_build.call_deferred()


func _painter(behind: bool) -> Painter:
	var p := Painter.new()
	p.tool_node = self
	p.behind = behind
	p.material = Ink.mat()
	_root.add_child(p)
	return p


func _build() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false
	if G.ui != null:
		G.ui.process_mode = Node.PROCESS_MODE_DISABLED
		G.ui.set("visible", false)
	var which := String(G.args.get("touch", ""))
	if which == "":
		_build_all()
	else:
		_build_frames(which.split(",", false))
	var vs := get_viewport().get_visible_rect().size
	var k := minf(vs.x / _size.x, vs.y / _size.y)
	_root.scale = Vector2(k, k)
	_back.queue_redraw()
	_front.queue_redraw()


func _build_all() -> void:
	var ids: Array = Touch.TABLE.keys()
	var halves := int(ceil(float(ids.size()) / float(PER_COL)))
	var half_w := LEFT + CELL.x * 4.0 + 12.0
	_size = Vector2(half_w * float(halves), 40.0 + CELL.y * float(PER_COL))
	var deg := String(G.args.get("touch-dir", "0")).to_float()
	for h in halves:
		for c in 4:
			_label(Vector2(half_w * float(h) + LEFT + CELL.x * (float(c) + 0.42), 26.0), NAMES[c], 17, Pal.MID)
	for i in ids.size():
		var o := Vector2(half_w * float(i / PER_COL), 40.0 + CELL.y * float(i % PER_COL))
		_label(o + Vector2(LEFT * 0.5 + 4.0, CELL.y * 0.56), String(ids[i]), 17, colour(ids[i]))
		for c in 4:
			var feet := o + Vector2(LEFT + CELL.x * (float(c) + 0.36), CELL.y * 0.79)
			var dir := Vector2.RIGHT.rotated(deg_to_rad(deg + [-8.0, 6.0, -4.0, 8.0][c]))
			_cell(ids[i], c, feet, dir, i * 7 + c, 0.05, 0.0, 0.0)


func _build_frames(ids: PackedStringArray) -> void:
	var frames := 13
	var w := 208.0
	_size = Vector2(LEFT + w * float(frames), (CELL.y * 3.0 + 30.0) * float(ids.size()))
	var dir := Vector2.RIGHT.rotated(deg_to_rad(String(G.args.get("touch-dir", "0")).to_float()))
	for i in ids.size():
		var id := StringName(ids[i])
		var y0 := (CELL.y * 3.0 + 30.0) * float(i)
		_label(Vector2(LEFT * 0.5, y0 + 20.0), String(id), 17, colour(id))
		for c in 3:
			var pw: float = Feel.row(CLASS[c]).power
			var stop := float(Feel.row(CLASS[c]).stop) * float((Touch.TABLE[id] as Dictionary).stop)
			var held := int(roundf(stop * 60.0))
			_label(Vector2(LEFT * 0.5, y0 + 30.0 + CELL.y * (float(c) + 0.5)), "%s\n%d f" % [NAMES[c], held], 14, Pal.MID)
			# the clocks of Fx._age, frame by frame
			var life := 0.14 if pw >= 1.6 else 0.12
			var solid := 0.036 if pw >= 1.6 else 0.02
			var t := 0.0
			for f in frames:
				var rt := float(f + 1) / 60.0       # a mark is a frame old when it is first drawn
				if rt > solid:
					t += (0.4 if f < held else 1.0) / 60.0
					if f >= held and rt - solid > Fx.OPEN_MAX:
						t = maxf(t, life - Fx.MARK_REL)
				if t >= life:
					break
				_cell(id, c, Vector2(LEFT + w * (float(f) + 0.36), y0 + 30.0 + CELL.y * (float(c) + 0.79)), dir, c + 3, rt, t, solid)


func _cell(id: StringName, c: int, feet: Vector2, dir: Vector2, seed_id: int, rt: float, t: float, solid: float) -> void:
	var row: Dictionary = Touch.TABLE[id]
	var e := EnemyDB.make_preview(StringName(G.args.get("touch-kind", "grunt")))
	e.position = feet
	e.preview = false
	e.targetable = true
	e.seed_id = 5
	e.facing = -1.0
	e.stagger_t = 0.2
	e.flash = 0.05
	e.jitter = 0.05
	e.shake_kind = &"none"
	e.squash = Vector2(1.0 - 0.12 * float(row.squash), 1.0 + 0.06 * float(row.squash))
	_stage.add_child(e)
	var pw: float = float(Feel.row(CLASS[c]).power) + (1.0 if c == 3 else 0.0) + float(row.plus)
	var s := Fx.Shape.new()
	s.k = Fx.S_MARK
	s.art = Touch.art(row) if Touch.art(row) != null else Fx.A_BURST
	s.fat = 1.0 if bool(row.under) else 0.0
	s.life = 0.14 if pw >= 1.6 else 0.12
	s.solid = solid
	s.rt = rt
	s.t = t
	s.b = dir
	s.a = e.chest() + dir * e.radius * (-0.5 if pw < 0.8 else 0.0)      # (it stands straight here)
	s.r = Feel.mark_size(pw, e.body_h * e.draw_scale * 0.5, true) * float(row.size)
	s.col = colour(id)
	s.two = true
	s.heart = c == 3
	s.seed = (seed_id + 1) * 7919
	s.wild = 0.0
	_marks.append(s)


func _label(at: Vector2, txt: String, size: int, col: Color) -> void:
	_labels.append({"at": at, "txt": txt, "size": size, "col": col})


func _paint(ci: Painter, behind: bool) -> void:
	for s: Fx.Shape in _marks:
		if (s.fat > 0.5) == behind:
			Fx.draw_mark(ci, s)
	if behind:
		return
	var font := G.font_bold
	for l in _labels:
		var y := 0.0
		for line in String(l.txt).split("\n"):
			var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, l.size).x
			ci.draw_string(font, l.at + Vector2(-w * 0.5, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, l.size, l.col)
			y += float(l.size) * 1.2


func _process(_delta: float) -> void:
	_wait += 1
	if _wait != 8:
		return
	var out := String(G.args.get("touch-out", ""))
	if out == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print("TOUCH_SHEET %s %dx%d err=%d" % [out, img.get_width(), img.get_height(), img.save_png(out)])
	get_tree().quit()
