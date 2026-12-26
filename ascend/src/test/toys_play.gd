extends Node
## Dev tool (--tool=toys_play): A SCRIPTED THUMB AND A CAMERA, to play with the toy prisms (or anything that needs
## steering) in REAL rounds, many scenes in one start of the game. It pushes the touch stick like a thumb would;
## the hero, the enemies and the clock are the game's.
##   RES=720x1280 run.sh 110 --gfx -- --tool=toys_play --play --nosave --noui --fixed --tp-file=scenes.txt --tp-out=DIR
##   (--headless: the same scenes without pictures, for the numbers)
## One scene a line, `#` = not played:
##   <name> <job> <card,card|-> <stage> <moves> <from> <len> <every> [key=value ...]
##     moves   one after another, joined by +, each `what:a:b@seconds` (the last one goes on):
##       circle:R:PUSH   round and round on the spot, radius R (stick pushed PUSH, 1 = all the way)
##       oval:A:B        a lying oval A wide and B high (half axes)       square:L   four sides of L
##       wild:R          a circle by a clumsy thumb: the radius wanders, pushed in steps of 45 degrees
##       turn:L          there and back again on nearly the same way      eight:R    a figure of eight
##       herd:R          round the middle of the enemies, wherever they are     flee   away from the nearest one
##       near:D          keeps D px from the nearest enemy                stand      nothing
##       toy:D           runs to the toy that wants him (the next stone, the top), without one like near:D
##       bot             the bot of the game plays (needs --bot --botui)
##     from    seconds after the hero has the round until the first picture; len = seconds; every = frames between two
##     keys    crop=640x700 (px of the 720 x 1280 screen round him)  k=0.55  cols=6  mid=1 (round the middle of the
##             court, not him)  skill=T (pressed every T seconds)  hurt=T:SHARE (struck at T)  mortal=1  seed=N
##             only=KIND (see --only)  sub=job  vars=1 (prints p.buffs)
## Every scene: DIR/<name>.png, one sheet; prints "TP <name> <move> loops=.. hits=.. t=.." (loops = triggers of prisms,
## hits = blows of prisms: only of those the scene names) after every move.

var _scenes: Array[PackedStringArray] = []
var _out: String = ""
var _s: int = -1
var _key: Dictionary = {}
var _moves: PackedStringArray
var _i: int = -1
var _t0: float = 0.0
var _until: float = 0.0
var _free: float = -1.0
var _a: float = 0.0
var _run: float = 0.0
var _side: int = 0
var _home := Vector2.ZERO
var _next_skill: float = 0.0
var _hurt_at: float = -1.0
var _hits: int = 0
var _mine: PackedStringArray       # tags of the prisms of this scene (the game deals him others as well)
var _worth: float = 0.0
var _n0: int = 0
var _frame: int = 0
var _shots: Array[Image] = []
var _busy: bool = false
var _want: int = 0
var _slow: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100                 # after the bot
	_out = String(G.args.get("tp-out", ""))
	if DisplayServer.get_name() == "headless":
		_out = ""
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
	var only := String(G.args.get("tp-only", "")).split(",", false)
	for l: String in FileAccess.get_file_as_string(String(G.args.get("tp-file", ""))).split("\n", false):
		var q := l.strip_edges().split(" ", false)
		if q.size() >= 8 and not q[0].begins_with("#") and (only.is_empty() or q[0] in only):
			_scenes.append(q)
	print("TP scenes=%d" % _scenes.size())


func _next() -> void:
	_s += 1
	if _s >= _scenes.size():
		print("TP done")
		get_tree().quit()
		_busy = true
		return
	var q := _scenes[_s]
	_key = {}
	for i in range(8, q.size()):
		var kv := q[i].split("=")
		_key[kv[0]] = kv[1] if kv.size() > 1 else "1"
	G.args["grant"] = "" if q[2] == "-" else q[2]
	G.args["seed"] = String(_key.get("seed", "4"))
	_mine.clear()
	for c: String in q[2].split(",", false):
		_mine.append(c.replace("prism:", "prism_"))
	G.args.erase("only")
	if _key.has("only"):
		G.args["only"] = _key["only"]
	var d := G.world.director
	d.start_job = StringName(q[1])
	d.start_stage = int(q[3])
	d.start_run()
	d._auto_resolve()
	if G.bot_node != null:
		G.bot_node.call(&"rewind")
	_moves = q[4].split("+", false)
	_i = -1
	_free = -1.0
	_shots.clear()
	_want = int(ceilf(float(q[6]) * 60.0 / float(q[7]))) if _out != "" else 0
	_frame = 0
	_slow = 0
	G.cheat_invincible = not _key.has("mortal")
	_hurt_at = float(String(_key.get("hurt", "-1:0")).split(":")[0])
	var p := G.player
	p.on(&"hit", func(h: Hit, _e: Enemy) -> void:
		if String(h.tag).trim_suffix("_line") in _mine:
			_hits += 1
			_worth += h.amount / p.atk(), &"toys_play")


func _process(dt: float) -> void:
	if _busy or G.player == null or G.world == null or G.world.director == null:
		return
	if _s < 0:
		_next()
		return
	var d := G.world.director
	var p := G.player
	if d.phase == Director.Phase.AUGMENT:
		d._auto_resolve()
		return
	if _free < 0.0:
		_slow += 1
		if (p.input_locked or d._hold) and _slow < 900:
			_draw_on(false)
			return
		_free = G.t
		_next_skill = G.t
	var q := _scenes[_s]
	if _i < 0 or (_i < _moves.size() - 1 and G.t >= _until):
		_say(p)
		_i += 1
		_t0 = G.t
		_until = G.t + (float(_moves[_i].split("@")[1]) if _moves[_i].contains("@") else INF)
		_a = 0.0
		_run = 0.0
		_side = 0
		_home = p.position
		_hits = 0
		_worth = 0.0
		_n0 = _count(p)
	var t := G.t - _free - float(q[5])
	if t >= float(q[6]):
		_say(p)
		_sheet(q[0])
		_next()
		return
	if _hurt_at >= 0.0 and G.t - _free >= _hurt_at:
		_hurt_at = -1.0
		G.cheat_invincible = false
		p.invuln_until = 0.0
		var foe := G.world.nearest_enemy(p.position)
		G.world.hurt_player(p.max_hp * float(String(_key["hurt"]).split(":")[1]), foe.position if foe != null else p.position + Vector2(40, -40))
		G.cheat_invincible = not _key.has("mortal")
	_steer(p, dt)
	if _want <= 0:
		return
	var every := int(q[7])
	var due := int(t * 60.0 + 0.5)
	_draw_on(t >= -0.12)
	if t >= 0.0 and due >= _shots.size() * every and _shots.size() < _want:
		_busy = true
		G.world.queue_redraw()
		await RenderingServer.frame_post_draw
		_shoot(p)
		_busy = false


func _draw_on(on: bool) -> void:
	if RenderingServer.render_loop_enabled != on:
		RenderingServer.render_loop_enabled = on


func _shoot(p: Player) -> void:
	var img := get_viewport().get_texture().get_image()
	var c := String(_key.get("crop", "640x700")).split("x")
	var cw := int(c[0])
	var ch := int(c[1])
	var at := p.get_global_transform_with_canvas().origin + Vector2(0, -40)
	if _key.has("mid"):
		at = Vector2(img.get_width(), img.get_height()) * 0.5
	var x := clampi(int(at.x) - cw / 2, 0, maxi(0, img.get_width() - cw))
	var y := clampi(int(at.y) - ch / 2, 0, maxi(0, img.get_height() - ch))
	var part := img.get_region(Rect2i(x, y, mini(cw, img.get_width()), mini(ch, img.get_height())))
	var k := float(_key.get("k", "0.55"))
	part.resize(int(part.get_width() * k), int(part.get_height() * k), Image.INTERPOLATE_LANCZOS)
	part.convert(Image.FORMAT_RGB8)
	_shots.append(part)


func _sheet(name_: String) -> void:
	if _shots.is_empty():
		return
	var cols := int(_key.get("cols", "6"))
	var w := _shots[0].get_width() + 4
	var h := _shots[0].get_height() + 4
	var out := Image.create(cols * w, (_shots.size() + cols - 1) / cols * h, false, Image.FORMAT_RGB8)
	out.fill(Color(0.66, 0.66, 0.66))
	for i in _shots.size():
		out.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, _shots[i].get_size()), Vector2i(i % cols * w, i / cols * h))
	out.save_png("%s/%s.png" % [_out, name_])
	print("TP sheet %s/%s.png %dx%d" % [_out, name_, out.get_width(), out.get_height()])


func _steer(p: Player, dt: float) -> void:
	var gap := float(_key.get("skill", "-1"))
	if gap > 0.0 and G.t >= _next_skill:
		_next_skill = G.t + gap
		Pad.press(&"skill")
	else:
		Pad.release(&"skill")
	var q := _moves[_i].split("@")[0].split(":")
	if G.bot_node != null:
		G.bot_node.process_mode = Node.PROCESS_MODE_INHERIT if q[0] == "bot" else Node.PROCESS_MODE_DISABLED
		G.bot = q[0] == "bot"
		if G.bot:
			return
	var v := float(q[1]) if q.size() > 1 else 90.0
	var b := float(q[2]) if q.size() > 2 else 1.0
	var step := p.vel.length() * dt
	_run += step
	var stick := Vector2.ZERO
	match q[0]:
		"circle":
			_a += step / v
			stick = Vector2.from_angle(_a) * b
		"wild":
			_a += step / (v * (1.0 + 0.3 * sin(_run * 0.013) + 0.18 * sin(_run * 0.041)))
			stick = Vector2.from_angle(snappedf(_a, PI * 0.25))
		"oval":
			_a = fposmod(_a + step / lerpf(v, b, 0.5), TAU)
			var on := _home + Vector2(sin(_a + 0.35) * v, b - cos(_a + 0.35) * b)
			stick = (on - p.position).normalized()
		"square":
			if _run >= v:
				_run = 0.0
				_side += 1
			stick = Vector2.RIGHT.rotated(_side * PI * 0.5)
		"turn":
			if _run >= v:
				_run = 0.0
				_side += 1
			stick = Vector2.RIGHT.rotated(0.12) if _side % 2 == 0 else Vector2.LEFT.rotated(-0.12)
		"eight":
			_a += step / v
			stick = Vector2.from_angle(_a if fposmod(_a, TAU * 2.0) < TAU else -_a)
		"herd":
			var c := Vector2.ZERO
			var n := 0
			for e in G.world.enemies:
				if not e.dead and e.targetable:
					c += e.position
					n += 1
			if n > 0:
				var out := p.position - c / n
				var side := -out.orthogonal().normalized()
				stick = (side + out.normalized() * clampf((v - out.length()) / 40.0, -1.0, 1.0)).normalized()
		"near", "flee", "toy":
			var e := G.world.nearest_enemy(p.position)
			var want := wish(p) if q[0] == "toy" else Vector2.INF
			if want != Vector2.INF:
				stick = (want - p.position).normalized()
			elif e != null:
				var off := p.position - e.position
				if q[0] == "flee":
					stick = (off.normalized() - p.position.normalized() * clampf((p.position.length() - 150.0) / 100.0, 0.0, 1.5)).normalized()
				elif absf(off.length() - v) > 8.0:
					stick = off.normalized() * signf(v - off.length())
	Pad.set_touch_stick(stick, true)


## Where a player who plays with his toys runs to (INF = none of them wants him).
static func wish(p: Player) -> Vector2:
	var best := Vector2.INF
	for x in p.world.extras:
		if x is PrismsToys.Steps:
			var s := x as PrismsToys.Steps
			for i in s.at.size():
				if s.on[i] < 0.0 and p.position.distance_squared_to(s.at[i]) < p.position.distance_squared_to(best):
					best = s.at[i]
		elif x is PrismsToys.Top and (x as PrismsToys.Top).fall < 0.0 and (x as PrismsToys.Top).since > 0.9:
			best = (x as Node2D).position
	return best


func _count(p: Player) -> int:
	var all: Dictionary = p.vars.get(&"prism_count", {})
	var n := 0
	for k: StringName in all:
		if "prism_" + String(k) in _mine:
			n += int(all[k])
	return n


func _say(p: Player) -> void:
	if _i >= 0:
		print("TP %s %s fired=%d hits=%d worth=%.1fxATK t=%.1f stage=%d move=%.0f" % [_scenes[_s][0], _moves[_i], _count(p) - _n0, _hits, _worth, G.t - _t0,
			G.world.stage, p.stats.get_stat(&"move")])
