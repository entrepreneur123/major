extends Node
## Dev tool: the trainer's dogs and the pirate's kegs on one sheet, without a fight.
##   RES=1600x1200 tools/run.sh 40 --gfx -- --nosave --noui --tool=dog_film --df=poses --df-k=3 --df-out=/tmp/x.png
##   --df=poses   a row per breed: stand, sit, pant, crouch, leap, bite, tug, six of a gallop     --df-k = how large (1.8 = a phone of 1080 px)
##   --df=run     a row per breed: twelve frames of the gallop one after another, as the pack runs
##   --df=him    him in the pictures of the menus, with every breed
##   --df=kegs    a row per kind: thrown, frame by frame, landed, standing

const Look := preload("res://src/jobs/tamer_look.gd")
const Dog := preload("res://src/jobs/tamer_dog.gd")
const Pack := preload("res://src/jobs/tamer_pack.gd")
const Keg := preload("res://src/jobs/pirate_keg.gd")


class Board extends Node2D:
	var what: Callable

	func _draw() -> void:
		draw_rect(Rect2(-50.0, -50.0, 9000.0, 9000.0), Color.WHITE)
		what.call(self)


var _k: float


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	_k = float(G.args.get("df-k", "3"))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var b := Board.new()
	b.material = Ink.mat()
	Brush.warm([&"tamer", &"pirate"] as Array[StringName])
	b.what = Callable(self, "_" + String(G.args.get("df", "poses")))
	layer.add_child(b)
	for i in 3:
		b.queue_redraw()
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(G.args.get("df-out", "/tmp/dogs.png")))
	get_tree().quit()


func _put(ci: CanvasItem, ps: PackedFloat32Array, col: int, row: int, breed: int, mood: int, coat: Color = Color(0, 0, 0, 0)) -> void:
	var o := Vector2(34.0 + 72.0 * col, 60.0 + 66.0 * row) * _k
	Look.dog(ci, ps, o, Vector2(_k, 0.0), Vector2(0.0, _k), breed, Look.COAT[breed] if coat.a == 0.0 else coat, mood)


func _poses(ci: CanvasItem) -> void:
	var ps := Look.row()
	for b in Look.BREEDS:
		_put(ci, Look.D_STAND, 0, b, b, 0)
		Look.dog_sit(ps, 1.6)
		_put(ci, ps, 1, b, b, 0)
		Look.dog_sit(ps, 4.6)
		_put(ci, ps, 2, b, b, 1)
		_put(ci, Look.D_CROUCH, 3, b, b, 0)
		_put(ci, Look.D_LEAP, 4, b, b, 2)
		_put(ci, Look.D_BITE, 5, b, b, 2)
		for i in 6:
			Look.dog_run(ps, TAU * float(i) / 6.0, 1.0, b)
			_put(ci, ps, 6 + i, b, b, 0, Look.COAT[b] if i % 2 == 0 else Look.COAT_2[b])


func _run(ci: CanvasItem) -> void:
	var ps := Look.row()
	for b in Look.BREEDS:
		for i in 12:
			Look.dog_run(ps, 940.0 / 60.0 * Pack.BEAT * Look.BREED[b][Look.B_BEAT] * float(i), 1.0, b)
			_put(ci, ps, i, b, b, 0)


func _kegs(ci: CanvasItem) -> void:
	var root := ci as Node2D
	for c in root.get_children():
		c.free()
	for k in 8:
		for i in 16:
			var n := Keg.new()
			n.kind = k % 4
			n.big = k > 3
			n.use_parent_material = true
			root.add_child(n)
			n.position = Vector2(20.0, 0.0)
			if i > 0:
				n.fuse = 0.4
				n.lob(Vector2(90.0, 0.0), 0.35, 80.0)
				for j in int([0, 1, 4, 7, 10, 13, 16, 19, 21, 22, 23, 25, 27, 30, 36, 43][i]):
					n.tick(1.0 / 60.0)
			n.position = Vector2(26.0 + 58.0 * i, 50.0 + 58.0 * k)
			n.height = 0.0
	root.scale = Vector2(_k, _k)


## Him in the pictures of the menus, with every breed (awakened: the second dog too).
func _him(ci: CanvasItem) -> void:
	var was := G.seed_base
	var n := 0
	for s in range(1, 999):
		G.seed_base = s
		if Look.mine() != n:
			continue
		CardArt.figure(ci, &"tamer", Vector2(70.0 + 130.0 * n, 130.0) * _k, _k, 1.6)
		CardArt.figure(ci, &"tamer", Vector2(70.0 + 130.0 * n, 280.0) * _k, _k, 4.6, true)
		n += 1
		if n == Look.BREEDS:
			break
	G.seed_base = was
