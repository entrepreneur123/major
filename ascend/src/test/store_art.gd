extends Node
## Dev tool: draws the picture that stands at the top of the store page (1024 x 500, no alpha, as Google Play asks) from the
## game's own drawings: the title in a stroke of the brush, the knight in mid blow, and some of those he has to do with.
## The store's icon is icon_art.gd's; its screenshots are shots of the game (store/README.md says how each one is taken).
##   run.sh 60 --gfx -- --noui --nosave --fixed --tool=store_art [--store-dir=DIR]

const W := 1024
const H := 500
const FINE := 2                       # drawn this much larger, then taken down
## The blow he is caught in (torso, arms, sword) and where he hangs.
const POSE := {"torso": 26, "spine": 14, "head": -16, "armF": 72, "elbowF": 4, "weaponF": 6, "armB": -38, "elbowB": 96, "weaponB": -40,
	"legF": 78, "kneeF": 84, "legB": -42, "kneeB": 34, "air": 1, "squash": 0.02}
const HERO := Vector2(636.0, 398.0)
const BIG := 2.55
## Who stands there: kind, feet (px), size, the way he looks.
const CROWD: Array = [
	[&"grunt", Vector2(880.0, 236.0), 1.55, -1],
	[&"hen", Vector2(968.0, 222.0), 1.2, -1],
	[&"bomber", Vector2(972.0, 330.0), 1.15, -1],
	[&"shield", Vector2(936.0, 474.0), 1.35, -1],
	[&"slime", Vector2(818.0, 476.0), 1.5, -1],
]

var _dir: String = "res://store"


class Pic extends Node2D:
	var tool_node: Node
	var fn: StringName
	func _draw() -> void:
		tool_node.call(fn, self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dir = String(G.args.get("store-dir", _dir))
	_run.call_deferred()


func _run() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H) * FINE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var all := Node2D.new()
	all.scale = Vector2.ONE * float(FINE)
	vp.add_child(all)
	_layer(all, &"_paint_back")
	for i in CROWD.size():
		var row: Array = CROWD[i]
		var e := EnemyDB.make_preview(row[0])
		e.seed_id = 17 + i * 31
		e.facing = row[3]
		e.position = row[1]
		e.scale = Vector2.ONE * float(row[2])
		all.add_child(e)
	_layer(all, &"_paint_hero")
	for i in 12:
		await get_tree().process_frame
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(W, H, Image.INTERPOLATE_LANCZOS)
	img.save_png(_dir + "/feature_1024x500.png")
	print("STORE_ART_DONE")
	get_tree().quit()


func _layer(all: Node2D, fn: StringName) -> void:
	var p := Pic.new()
	p.tool_node = self
	p.fn = fn
	p.material = Ink.mat()
	all.add_child(p)


func _paint_back(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0.0, 0.0, W, H), Pal.LIGHT)
	UiKit.slab(ci, Rect2(-60.0, 152.0, 640.0, 190.0), Pal.DARK, 1)
	UiKit.text(ci, 34.0, 184.0, "ASCEND", 122, Pal.LIGHT, true)


func _paint_hero(ci: CanvasItem) -> void:
	# the pull of his sword: broad where it is going, dry where it came from
	Brush.arc(ci, Brush.art(&"base", &"swing"), 1, 0, HERO + Vector2(14.0, -138.0), 156.0, -2.25, 0.72, 74.0, Pal.KNIGHT, 1.0, Brush.PLAIN, 1.0, 5.0)
	var j := Rig.Joints.new()
	Rig.solve(Rig.pose(POSE), j)
	UiKit.figure(ci, JobDB.create(&"knight"), j, HERO, BIG)
