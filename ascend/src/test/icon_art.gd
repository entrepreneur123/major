extends Node
## Dev tool: draws the launcher icon with the game's own hand — the hero in a leap over one rising stroke of the brush — and
## writes the pictures Android asks for (assets/icon, named in export_presets.cfg under launcher_icons) and a big one: the store's
## (assets/icon/store_512.png), which icon.png is made smaller from.
##   run.sh 60 --gfx -- --noui --nosave --fixed --tool=icon_art [--icon-dir=DIR]

const SIDE := 432.0
const LEAP := {"torso": 12, "spine": -8, "head": -10, "armF": 138, "elbowF": 10, "armB": -58, "elbowB": 38, "legF": 74, "kneeF": 92, "legB": -30, "kneeB": 26, "air": 1, "rootY": -20}

var _dir: String = "res://assets/icon"


class Pic extends Node2D:
	var tool_node: Node
	var ground: Color
	var ink: Color
	func _draw() -> void:
		tool_node.call(&"_paint", self, ground, ink)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dir = String(G.args.get("icon-dir", _dir))
	_run.call_deferred()


func _run() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	var none := Color(0, 0, 0, 0)
	await _shot("foreground", 432, none, Pal.DARK, 0.9)
	await _shot("background", 432, Pal.LIGHT, none, 0.9)
	await _shot("monochrome", 432, none, Color.WHITE, 0.9)
	await _shot("icon_192", 192, Pal.LIGHT, Pal.DARK, 1.3)
	await _shot("store_512", 512, Pal.LIGHT, Pal.DARK, 1.3)
	print("ICON_DONE")
	get_tree().quit()


func _shot(name_: String, side: int, ground: Color, ink: Color, big: float) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(side, side) * 3               # drawn large, then taken down: smooth edges without the renderer's help
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var pic := Pic.new()
	pic.tool_node = self
	pic.ground = ground
	pic.ink = ink
	pic.material = Ink.mat()
	var k := float(side) * 3.0 / SIDE
	pic.scale = Vector2(k, k) * big
	pic.position = Vector2.ONE * float(side) * 1.5 * (1.0 - big)
	vp.add_child(pic)
	for i in 6:
		await get_tree().process_frame
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(side, side, Image.INTERPOLATE_LANCZOS)
	img.save_png(_dir + "/" + name_ + ".png")
	vp.queue_free()


func _paint(ci: CanvasItem, ground: Color, ink: Color) -> void:
	if ground.a > 0.0:
		ci.draw_rect(Rect2(-SIDE, -SIDE, SIDE * 3.0, SIDE * 3.0), ground)
	if ink.a <= 0.0:
		return
	# the stroke: thick where the brush came down, dry where it left; he leaves through the gap
	Brush.arc(ci, Brush.art(&"base", &"swing"), 1, 0, Vector2(208.0, 233.0), 100.0, -2.0, -0.95 - TAU, 58.0, ink, 1.0, Brush.FLAT if ink == Color.WHITE else Brush.PLAIN, 1.0, 5.0)
	var pose := Rig.pose(LEAP, Rig.STANCE)
	var j := Rig.Joints.new()
	Rig.solve(pose, j)
	ci.draw_set_transform(Vector2(208.0, 299.0), 0.12, Vector2(1.72, 1.72))
	Rig.fine = true
	Rig.draw(ci, j, ink, Pal.LIGHT, 0.0, Color(0, 0, 0, 0), 6.2)
	Rig.fine = false
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
