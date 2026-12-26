extends Node
## Dev tool of the 궁수: the REAL screen, frame by frame, in a staged fight (motion_sheet.gd records only
## the joints; this job also keeps the string, the arrow and the shots in the air, so its moves are looked
## at here), and its pictures at button size.
##
##   PROJ=$PROJ RES=1440x2560 run.sh 110 --gfx -- --noui --play --fixed --nosave --stage=5 --job=archer \
##        --tool=archer_sheet --as=basic --as-out=DIR
##   --as=basic|skill|run|cine|sub|icons     what is recorded (icons: no fight, one picture)
##   --as-dir=X,Y (0,-1)   where the enemies stand, in a row away from the hero      --as-n=4  how many
##   --as-frames=96  --as-step=1  --as-cols=8     --as-wait=0.8  seconds before the first frame
##   --as-box=W,H (170,170)  --as-off=X,Y (0,-50)   the part of the world a cell shows, round the hero
##   --as-awake            the awakened hero             --as-name=NAME   the file's name
##   --as-main=ID          another main job that carries an archer legacy (with --grant=legacy:archer:..)

var _what: String = "basic"
var _out: String = "user://sheets"
var _dir: Vector2 = Vector2.UP
var _held: Array[Enemy] = []
var _home := PackedVector2Array()
var _hold: bool = true
var _staged: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	_what = String(G.args.get("as", "basic"))
	_out = String(G.args.get("as-out", _out))
	_dir = _v2("as-dir", Vector2.UP).normalized()
	DirAccess.make_dir_recursive_absolute(_out)
	_main.call_deferred()


func _v2(key: String, def: Vector2) -> Vector2:
	var s := String(G.args.get(key, "")).split(",", false)
	return Vector2(float(s[0]), float(s[1])) if s.size() >= 2 else def


func _process(_dt: float) -> void:
	if not _hold:
		return
	if G.player != null and _staged:
		G.player.input_locked = false          # the round's own intro locks it again after the stage is empty
	for i in _held.size():
		var e := _held[i]
		if is_instance_valid(e) and not e.dead:
			e.position = _home[i]
			e.posted = e.targetable and e.state != &"spawn"


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _main() -> void:
	await _frames(3)
	var w := G.world
	var p := w.player
	if _what == "icons":
		await _icons()
		get_tree().quit()
		return
	var d: Director = G.dir
	d.phase = Director.Phase.IDLE
	d._auto_at = -1.0
	w.clear_all()
	G.fx.clear()
	_staged = true
	G.cheat_invincible = true
	p.position = Vector2(0.0, 150.0)
	if G.args.has("as-awake"):
		p.job.awaken(p)
		p.awakened = true
	var n := int(G.args.get("as-n", "4"))
	var side := Vector2(-_dir.y, _dir.x)
	for i in n:
		var at := p.position + _dir * (150.0 + 74.0 * float(i)) + side * (14.0 if i % 2 == 0 else -14.0)
		var e := w.spawn_enemy(&"grunt", at, {"stage": 5, "hp_mul": 200.0})
		if e != null:
			_held.append(e)
			_home.append(at)
	# Undrawn while it waits (the software renderer is the slow part). Needs --fixed; take it out if the
	# game ever gets GPU particles or a shader that reads TIME.
	RenderingServer.render_loop_enabled = false
	await _frames(int(float(G.args.get("as-wait", "0.8")) * 60.0))
	RenderingServer.render_loop_enabled = true
	if G.args.has("as-log"):
		for e in _held:
			print("AS body %s at=%s post=%s targetable=%s state=%s phase=%d" % [e.kind, e.position, e.posted, e.targetable, e.state, d.phase])
		print("AS hero at=%s locked=%s reach=%.0f tgt=%s act=%s dead=%s" % [p.position, p.input_locked, p.engage_reach(), p.auto_target(), p.act.get("id", ""), p.dead])
	match _what:
		"skill":
			p.cancel_action()
			p.cd_skill.reset()
			Pad.press(&"skill")
		"sub":
			p.cancel_action()
			p.cd_sub.reset()
			Pad.press(&"sub")
		"run":
			Pad.set_touch_stick(_v2("as-move", Vector2(0.9, 0.0)), true)
		"cine":
			p.job.awaken_cinematic(p)
			w.defer(p.act_dur, func() -> void: p.job.awaken(p))
	await _strip(p)
	print("AS done")
	get_tree().quit()


func _strip(p: Player) -> void:
	var frames := int(G.args.get("as-frames", "96"))
	var step := maxi(1, int(G.args.get("as-step", "1")))
	var cols := int(G.args.get("as-cols", "8"))
	var box := _v2("as-box", Vector2(170.0, 170.0))
	var off := _v2("as-off", Vector2(0.0, -50.0))
	var sheet: Image = null
	var cell := Vector2i.ZERO
	var rows := int(ceil(float(frames) / float(step) / float(cols)))
	var k := 0
	for i in frames:
		if i == 8:
			Pad.release(&"skill")
			Pad.release(&"sub")
		if i % step != 0:
			await get_tree().process_frame
			continue
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var xf: Transform2D = get_viewport().get_final_transform() * p.get_viewport().get_canvas_transform() * (p.get_parent() as Node2D).get_global_transform()
		var a: Vector2 = xf * (p.position + off - box * 0.5)
		var b: Vector2 = xf * (p.position + off + box * 0.5)
		if sheet == null:
			cell = Vector2i((b - a).abs())
			sheet = Image.create((cell.x + 2) * cols + 2, (cell.y + 2) * rows + 2, false, Image.FORMAT_RGB8)
			sheet.fill(Pal.MID)
		var from := Vector2i(a)
		var src := Rect2i(from, cell).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		sheet.blit_rect(img, src, Vector2i(2 + (cell.x + 2) * (k % cols), 2 + (cell.y + 2) * (k / cols)) + (src.position - from))
		k += 1
	var path := "%s/%s.png" % [_out, String(G.args.get("as-name", _what))]
	print("AS %s err=%d" % [path, sheet.save_png(path)])


class Board extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 720, 1280), Pal.LIGHT)
		var ids: Array[StringName] = [&"archer_pierce", &"archer_pierce_awake", &"sub_pierce", &"mage_blast", &"pirate_keg"]
		for i in ids.size():
			var x := 80.0 + 138.0 * float(i)
			var ac := Pal.ARCHER if i < 3 else (Pal.MAGE if i == 3 else Pal.PIRATE)
			for r in 3:
				var rad: float = [58.0, 34.0, 20.0][r]
				var y: float = [90.0, 200.0, 274.0][r]
				Ink.disc(self, Vector2(x, y), rad + 3.0, Pal.DARK)
				Ink.disc(self, Vector2(x, y), rad, Pal.LIGHT)
				SkillIcons.draw(self, ids[i], Rect2(x - rad * 0.74, y - rad * 0.74, rad * 1.48, rad * 1.48), Pal.DARK, ac)
		var t := G.t
		CardArt.figure(self, &"archer", Vector2(110.0, 560.0), 1.7, t, false)
		CardArt.figure(self, &"archer", Vector2(330.0, 560.0), 1.7, t, true)
		CardArt.figure(self, &"mage", Vector2(560.0, 560.0), 1.7, t, false)
		CardArt.figure(self, &"archer", Vector2(80.0, 700.0), 0.8, t, false)
		CardArt.figure(self, &"archer", Vector2(200.0, 700.0), 0.8, t, true)
		CardArt.figure(self, &"ninja", Vector2(320.0, 700.0), 0.8, t, false)
		CardArt.figure(self, &"pirate", Vector2(440.0, 700.0), 0.8, t, false)
		CardArt.figure(self, &"chain", Vector2(560.0, 700.0), 0.8, t, false)


func _icons() -> void:
	var lay := CanvasLayer.new()
	lay.layer = 100
	add_child(lay)
	var b := Board.new()
	b.material = Ink.mat()
	lay.add_child(b)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_out, String(G.args.get("as-name", "icons"))]
	print("AS %s err=%d" % [path, img.save_png(path)])
