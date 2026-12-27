extends "res://src/test/job_kit.gd"
## Film strips of what comes out of the magician's hat, over enemies, cut out of the real screen.
##   RES=1080x2340 tools/run.sh 100 --gfx -- --play --nosave --fixed --stage=5 --job=magic --seed=3 --tool=magic_film --mf-out=DIR
##       [--mf=rabbit,more,awake,birds,flock,paper,leg] [--mf-every=2] [--mf-left]     a number after the name = this breed: rabbit3,leg2
## One picture per captured frame: DIR/<scene>_<n>.png

const Cards := preload("res://src/jobs/magic_cards.gd")

var out := ""
var every := 2
var breed := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100               # after the world: the breed is set before its first picture is drawn
	G.args["autopick"] = "0.05"
	host = "knight"
	_go.call_deferred()


## The rabbit that has just left the hat is the one this strip is about.
func _process(_dt: float) -> void:
	if breed < 0 or p == null:
		return
	for o: Object in [p.job, p.vars.get(&"magic_legacy")]:
		if o != null and is_instance_valid(o.get("_node_ref")) and o._node_ref._r_phase == Cards.R_OUT:
			o._node_ref._l_breed = breed
			o._node_ref._l_col = Cards.Look.BREED_COL[breed * Cards.Look.COATS + breed % Cards.Look.COATS]


func _go() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	w = G.world
	p = w.player
	d = w.director
	out = String(G.args.get("mf-out", "/tmp/magic_film"))
	every = int(G.args.get("mf-every", 2))
	DirAccess.make_dir_recursive_absolute(out)
	for s: String in String(G.args.get("mf", "rabbit")).split(",", false):
		print("FILM ", s)
		breed = int(s.right(1)) if s.right(1).is_valid_int() else -1
		match s.rstrip("01234"):
			"rabbit": await _show(s, 1, [], false, 1.55)
			"more": await _show(s, 1, ["more"], false, 2.2)
			"awake": await _show(s, 1, [], true, 1.9)
			"birds": await _show(s, 0, [], false, 1.5)
			"flock": await _show(s, 0, ["more"], false, 1.6)
			"paper": await _show(s, 2, [], false, 1.1)
			"leg": await _show(s, -1, ["legacy:magic:rabbit"], false, 1.6)
	RenderingServer.render_loop_enabled = true
	get_tree().quit()


func _show(name: String, trick: int, cards: Array, awake: bool, sec: float) -> void:
	fresh(cards, awake, &"knight" if trick < 0 else &"magic")
	var side := -1.0 if G.args.has("mf-left") else 1.0
	for i in 5:
		post(HOME + Vector2(side, 1.0) * Vector2([130.0, 164.0, 150.0, -96.0, 214.0][i], [8.0, -52.0, 62.0, 30.0, 4.0][i]))
	hold_hero = true
	w.snap_camera()
	await run(0.4)
	if trick >= 0:
		_force(trick)
	p.stun_t = 0.0
	var b := &"sub" if trick < 0 else &"skill"
	Pad.press(b)
	w.defer(0.05, func() -> void: Pad.release(b))
	await _film(name, sec, HOME + Vector2(70.0 * side, -130.0), Vector2(430.0, 470.0))


## The next trick is this one.
func _force(t: int) -> void:
	var j := p.job
	j._last = (t + 1) % 3
	var o: int = 3 - t - int(j._last)
	for c in 200:
		if (j.get_script()._mix(j._seed + 7, c) % 2 == 0) == (t < o):
			j._casts = c
			return


func _film(name: String, sec: float, mid: Vector2, size: Vector2) -> void:
	var got := 0
	for i in int(sec * 60.0):
		var shot := i % every == 0
		RenderingServer.render_loop_enabled = shot or (i + 1) % every == 0 or (i + 2) % every == 0 or i < 2
		if shot:
			w.queue_redraw()
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var xf := p.get_global_transform_with_canvas()
			var win := get_viewport().get_screen_transform()
			var f := absf(xf.get_scale().y) * win.get_scale().x
			var at: Vector2 = win * (xf.origin + (mid - p.position) * absf(xf.get_scale().y))
			var r := Rect2i(Vector2i(at - size * f * 0.5), Vector2i(size * f)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img.get_region(r).save_png("%s/%s_%03d.png" % [out, name, got])
			if got == 0:
				print("  %.2f px per world px" % f)
			got += 1
		await get_tree().process_frame
		if hold_hero:
			p.position = HOME
		for e: Variant in pins:
			if is_instance_valid(e) and not e.dead:
				e.position = pins[e]
	RenderingServer.render_loop_enabled = false
