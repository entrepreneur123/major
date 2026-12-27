extends Node
## Dev tool: FILMS ONE ENEMY in a real fight, as a strip of pictures cut out round it (for judging its acting and its warnings).
##   tools/run.sh 60 --gfx -- --play --nosave --fixed --seed=3 --stage=12 --job=chain --invincible --only=frog \
##       --tool=foe_film --film=frog --film-out=/tmp/x.png [--film-n=40] [--film-dt=0.1] [--film-from=1.0] [--film-r=190] [--film-hero=still|bot|walk] [--film-tough]
##   --film       the kind to follow (the one standing nearest the court's middle line)
##   --film-n     pictures, --film-dt world seconds between two, --film-from seconds of the fight before the first
##   --film-r     px of the world to each side of it that are shown (the pictures are 2 x that, all of one strip alike)
##   --film-hero  still: he stands and does not strike · walk: he walks slowly round the court's middle, does not strike ·
##                bot: he fights (add --bot)      --film-tough: it does not die (its health is kept full)
##   --film-alone the others of the round are taken away first
##   --film-zoom=3  close up in a small window (RES=400x400: many times faster than cutting it out of a big one): the picture IS the window
##   --film-grid  thin marks on the floor every 20 px (does a foot slide over them?)
##   --film-keep  the picture stays where the enemy was first seen (to see how it moves); without it it follows the enemy
## Under every picture: the second of the fight and its state.

var _kind: StringName
var _n: int
var _dt: float
var _from: float
var _r: float
var _hero: String
var _tough: bool
var _keep: bool
var _next: float = -1.0
var _t0: float = -1.0
var _shots: Array[Image] = []
var _tags: PackedStringArray = []
var _foe: Enemy
var _at: Vector2
var _busy: bool = false
var _zoom: float = 0.0


func _ready() -> void:
	_kind = StringName(String(G.args.get("film", "slime")))
	_n = int(G.args.get("film-n", "40"))
	_dt = float(G.args.get("film-dt", "0.1"))
	_from = float(G.args.get("film-from", "0.6"))
	_r = float(G.args.get("film-r", "190"))
	_hero = String(G.args.get("film-hero", "still"))
	_tough = G.args.has("film-tough")
	_zoom = float(G.args.get("film-zoom", "0"))
	process_priority = 1000              # after the camera
	_keep = G.args.has("film-keep")
	G.cheat_invincible = _hero != "bot"
	if G.args.has("film-grid"):
		_grid.call_deferred()


func _grid() -> void:
	while G.world == null:
		await get_tree().process_frame
	var g := Node2D.new()
	g.z_index = -50
	g.draw.connect(func() -> void:
		for x in range(-360, 361, 20):
			for y in range(-520, 521, 20):
				g.draw_line(Vector2(x - 2.0, y), Vector2(x + 2.0, y), Color(0.55, 0.65, 0.95), 1.0)
				g.draw_line(Vector2(x, y - 2.0), Vector2(x, y + 2.0), Color(0.55, 0.65, 0.95), 1.0))
	G.world.add_child(g)


func _process(_d: float) -> void:
	var w: World = G.world
	if w == null or G.dir == null or G.dir.phase != Director.Phase.FIGHT:
		return
	var p := w.player
	if _hero != "bot":
		p.input_locked = true
	if _hero == "walk":
		var a := G.t * 0.55
		p.position = Vector2(cos(a) * 120.0, 150.0 + sin(a) * 90.0)
		p.vel = Vector2(-sin(a) * 120.0, cos(a) * 90.0) * 0.55
	if _foe == null or not is_instance_valid(_foe) or _foe.dead:
		_foe = null
		for e in w.enemies:
			if e.kind == _kind and not e.dead and (_foe == null or absf(e.position.x) < absf(_foe.position.x)):
				_foe = e
				_at = e.position
		if _foe != null and G.args.has("film-alone"):
			for e in w.enemies:
				if e != _foe and not e.dead:
					e.position = Vector2(e.position.x, -9000.0)
					e.dead = true
					e.queue_free()
			w.enemies.assign([_foe])
	if _foe == null:
		return
	if _zoom > 0.0:
		if not _keep:
			_at = _foe.position
		var k := get_viewport().get_visible_rect().size.x / 200.0 * _zoom
		get_viewport().canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, get_viewport().get_visible_rect().size * 0.5 - (_at + Vector2(0.0, -26.0)) * k)
	if _tough:
		_foe.hp = maxf(_foe.hp, _foe.max_hp * 0.9)
	if _t0 < 0.0:
		_t0 = G.t
	if _next < 0.0:
		_next = G.t + _from
	if G.t >= _next and not _busy:
		_next += _dt
		_busy = true
		await RenderingServer.frame_post_draw
		_take()
		_busy = false


func _take() -> void:
	if _foe != null and is_instance_valid(_foe) and not _keep:
		_at = _foe.position
	var img := get_viewport().get_texture().get_image()
	if _zoom > 0.0:
		img.convert(Image.FORMAT_RGB8)
		_keep_shot(img)
		return
	var full := get_viewport().get_visible_rect().size
	var k := float(img.get_width()) / full.x
	var c := Cfg.to_canvas(_at + Vector2(0.0, -20.0)) * k
	var r := _r * Cfg.ZOOM * k
	var cut := Image.create_empty(int(r * 2.0), int(r * 2.0), false, img.get_format())
	cut.fill(Color(0.8, 0.8, 0.8))
	cut.blit_rect(img, Rect2i(int(c.x - r), int(c.y - r), int(r * 2.0), int(r * 2.0)), Vector2i(maxi(0, int(r - c.x)), maxi(0, int(r - c.y))))
	cut.convert(Image.FORMAT_RGB8)
	_keep_shot(cut)


func _keep_shot(cut: Image) -> void:
	_shots.append(cut)
	_tags.append("%.2f %s" % [G.t - _t0, String(_foe.state) if _foe != null and is_instance_valid(_foe) else "-"])
	if _shots.size() >= _n:
		_done()


func _done() -> void:
	var cols := 8
	var side := _shots[0].get_width()
	var rows := ceili(float(_shots.size()) / float(cols))
	var out := Image.create_empty(cols * side, rows * side, false, Image.FORMAT_RGB8)
	for i in _shots.size():
		out.blit_rect(_shots[i], Rect2i(0, 0, side, side), Vector2i((i % cols) * side, (i / cols) * side))
	out.save_png(String(G.args.get("film-out", "user://film.png")))
	for i in _tags.size():
		print("FILM %d,%d  %s" % [i / cols, i % cols, _tags[i]])
	print("FILM saved %s (%d pictures of %d px)" % [G.args.get("film-out", ""), _shots.size(), side])
	get_tree().quit()
