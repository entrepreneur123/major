extends "res://src/test/job_kit.gd"
## Dev tool: what comes out of the water and what is thrown, frame by frame from the real screen, and what it costs to draw.
##
##   RES=1080x2340 run.sh 88 gfx --play --nosave --fixed --stage=5 --job=fisher --seed=3 --tool=sea_film
##        --sea=fish,fish2,kinds,net,net1,net6,net2,legfish,legnet,cine,win,cost   --sea-out=DIR   [--sea-every=2]
## kinds = every one of them once in each of its colours, DIR/kind<species><colour>_<n>.png.   DIR/<scene>_<n>.png, one crop per captured frame.

const Catch := preload("res://src/jobs/fisher_catch.gd")
const AWAY := Vector2(0.0, -4000.0)
var out := ""
var _force: int = -1              # this fish and no other: 2 * species + colour


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	host = "knight"
	_go.call_deferred()


func _go() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	w = G.world
	p = w.player
	d = w.director
	out = String(G.args.get("sea-out", "/tmp/sea"))
	DirAccess.make_dir_recursive_absolute(out)
	for s: String in String(G.args.get("sea", "fish")).split(",", false):
		print("SEA ", s)
		await call("s_" + s)
	RenderingServer.render_loop_enabled = true
	get_tree().quit()


func film(name: String, sec: float, mid: Variant, size: Vector2, every: int = 0) -> void:
	if every == 0:
		every = int(G.args.get("sea-every", 2))
	var n := int(sec * 60.0)
	var got := 0
	for i in n:
		var shot := i % every == 0
		RenderingServer.render_loop_enabled = shot or (i + 1) % every == 0 or (i + 2) % every == 0 or i < 2
		if shot:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var c: Vector2 = (mid as Callable).call() if mid is Callable else mid
			var xf := p.get_global_transform_with_canvas()
			var k := absf(xf.get_scale().y)
			var win := get_viewport().get_screen_transform()
			var at: Vector2 = win * (xf.origin + (c - p.position) * k)
			var f := k * win.get_scale().x
			if got == 0:
				print("  %.2f px per world px" % f)
			var r := Rect2i(Vector2i(at - size * f * 0.5), Vector2i(size * f)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img.get_region(r).save_png("%s/%s_%02d.png" % [out, name, got])
			got += 1
		await get_tree().process_frame
		if hold_hero:
			p.position = HOME
		var f: Node2D = p.job.get(&"_fish") if p.job != null else null
		if _force >= 0 and is_instance_valid(f) and not f.landed and f._t < 0.05:
			f.who = _force / 2
			f.tone = Catch.Look.TONE[_force / 2][_force % 2]
		for e: Variant in pins:
			if is_instance_valid(e) and not e.dead:
				e.position = pins[e]
	RenderingServer.render_loop_enabled = false


func setup(job: StringName, cards: Array = [], awake: bool = false, near: float = 84.0, way: float = 1.0) -> void:
	fresh(cards, awake, job)
	for i in 5:
		dummy(HOME + Vector2([near, near + 34.0, near + 20.0, near + 62.0, near + 84.0][i] * way, [8.0, -52.0, 62.0, -20.0, 34.0][i]))
	hold_hero = true
	p.aim = Vector2(way, 0.0)
	p.facing = int(way)
	w.snap_camera()
	await run(0.4)


func press(b: StringName = &"skill") -> void:
	p.stun_t = 0.0
	Pad.press(b)
	w.defer(0.05, func() -> void: Pad.release(b))


func _fish(name: String, awake: bool, way: float) -> void:
	await setup(&"fisher", [], awake, 40.0 if awake else 110.0, way)      # (near: its slide stays on the screen)
	p.job.set(&"_n", 5)
	p.start_action(p.job.basic(p, 0))
	await run(0.24)
	await film(name, 1.5 if awake else 1.24, HOME + Vector2((110.0 if awake else 60.0) * way, -80.0), Vector2(600.0 if awake else 420.0, 330.0))


func s_fish() -> void:
	await _fish("fish", false, 1.0)


func s_fishl() -> void:
	await _fish("fishl", false, -1.0)


func s_fish2() -> void:
	await _fish("fish2", true, 1.0)


func s_kinds() -> void:
	for i in 10:
		_force = i
		await _fish("kind%d%d" % [i / 2, i % 2], false, 1.0 if i % 2 == 0 else -1.0)
	_force = -1


func s_net() -> void:
	await setup(&"fisher", [], false, 130.0)
	press()
	await run(0.12)
	await film("net", 2.2, HOME + Vector2(110.0, -40.0), Vector2(440.0, 330.0))


## Over one body, and over a row of them.
func s_net1() -> void:
	fresh([], false, &"fisher")
	dummy(HOME + Vector2(140.0, 0.0))
	await _over("net1")


func s_net6() -> void:
	fresh([], false, &"fisher")
	for i in 7:
		# (a net draws them together: these stay where they are)
		var e := dummy(HOME + Vector2(60.0 + 38.0 * float(i), 26.0 * float(i % 2) - 10.0), &"slime" if i % 3 == 1 else &"grunt")
		pins[e] = e.position
	await _over("net6")


func _over(name: String) -> void:
	hold_hero = true
	p.aim = Vector2.RIGHT
	p.facing = 1
	w.snap_camera()
	await run(0.4)
	press()
	await run(0.3)
	await film(name, 0.9, HOME + Vector2(110.0, -40.0), Vector2(440.0, 330.0), 3)


func s_net2() -> void:
	await setup(&"fisher", [], true, 130.0)
	for i in 4:
		dummy(HOME + Vector2(-150.0 - 30.0 * float(i % 2), -120.0 + 34.0 * float(i)))
	await run(0.1)
	press()
	await run(0.2)
	await film("net2", 1.2, HOME + Vector2(0.0, -40.0), Vector2(620.0, 420.0))


func s_legfish() -> void:
	await setup(&"knight", ["legacy:fisher:fish"], false, 110.0)
	for i in 10:
		p.begin_swing(&"x")
	await film("legfish", 1.1, HOME + Vector2(60.0, -80.0), Vector2(420.0, 330.0))


func s_legnet() -> void:
	await setup(&"knight", ["legacy:fisher:net"], false, 130.0)
	press(&"sub")
	await run(0.12)
	await film("legnet", 1.6, HOME + Vector2(110.0, -40.0), Vector2(440.0, 330.0))


func s_cine() -> void:
	await setup(&"fisher", [], false, 130.0)
	p.job.awaken_cinematic(p)
	await run(0.4)
	await film("cine", 1.7, HOME + Vector2(60.0, -110.0), Vector2(560.0, 620.0), 3)


func s_win() -> void:
	fresh([], false, &"fisher")
	w.clear_all()
	await run(0.3)
	p.start_action(p.job.win_clip())
	await film("win", 0.85, HOME + Vector2(20.0, -50.0), Vector2(220.0, 170.0))


# --- what one drawing costs: the same moment 300 times --------------------------------------------------------------

class Timed extends "res://src/jobs/fisher_catch.gd":
	var us: Array[float] = []

	func _draw() -> void:
		var t := Time.get_ticks_usec()
		for i in 20:
			super._draw()
		us.append(float(Time.get_ticks_usec() - t) / 20.0)


func s_cost() -> void:
	await setup(&"fisher", [], false, 110.0)
	for what: String in ["out of the water", "in the air", "flapping", "net opening", "net lying"]:
		var c := Timed.new()
		if what.begins_with("net"):
			c.net(p.hand_world(false), HOME + Vector2(170.0, 0.0), 0.24, 130.0, 1.5)
			c._t = 0.14
			if what == "net lying":
				c.landed = true
				c._t = 0.5
				c._wide = 90.0
				c._tall = 170.0
		else:
			c.fish(HOME + Vector2(-80.0, 0.0), HOME + Vector2(140.0, 0.0), 0.28, 1.0, 0.0, 1.0)
			c._t = 0.06 if what == "out of the water" else 0.14
			if what == "flapping":
				c.landed = true
				c._t = 0.12
		c.material = Ink.mat()
		w.ents.add_child(c)
		for i in 60:
			c.queue_redraw()
			await get_tree().process_frame
		c.us.sort()
		print("SEA_COST %s: median %.1f us, %d drawings" % [what, c.us[c.us.size() / 2] if not c.us.is_empty() else -1.0, c.us.size() * 20])
		c.free()
