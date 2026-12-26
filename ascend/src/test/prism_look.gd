extends Node
## Dev tool (--tool=prism_look): HOW A PRISM LOOKS IN A FIGHT. Waits until a prism triggers (its
## counter in p.vars.prism_count goes up) and saves the frames right after that, cropped round the hero.
##   RES=1440x2560 run.sh 100 --gfx -- --fixed --nosave --bot --invincible --stage=5 --job=chain --seed=3 \
##       --tool=prism_look --grant=prism:<id> --look=<id> --look-out=DIR
##   --look-n=2          how many triggers are photographed          --look-skip=0   the first N are let go
##   --look-offs=2,6,12  frames after the trigger that are saved     --look-from=0   not before this second
##   --look-hurt=T:HP    the hero is struck for that share of his maximum health at T seconds (needs no bot
##                       luck: barrier, retaliate, undying). Several: T:HP;T:HP
##   --look-hp=0.4       holds the hero's health at this share       --look-max=40   give up after this long
##   --look-pic=460x420  half size of the picture in canvas px       --look-every=T  no trigger: a picture every T s
##   --look-pick=T       the moment the card is taken is shown at T seconds and photographed

const LEAD := 6

var _id: StringName
var _out: String
var _offs: Array[int] = []
var _left: int = 2
var _skip: int = 0
var _from: float = 0.0
var _max: float = 40.0
var _hurts: Array = []
var _hp: float = -1.0
var _half := Vector2(230, 220)
var _every: float = -1.0
var _pick: float = -1.0
var _next_at: float = 0.0
var _seen: int = 0
var _at: int = -1
var _n: int = 0
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_id = StringName(G.args.get("look", ""))
	_out = G.args.get("look-out", "user://look")
	DirAccess.make_dir_recursive_absolute(_out)
	for s: String in String(G.args.get("look-offs", "2,6,12")).split(",", false):
		_offs.append(int(s))
	_left = int(G.args.get("look-n", "2"))
	_skip = int(G.args.get("look-skip", "0"))
	_from = float(G.args.get("look-from", "0"))
	_max = float(G.args.get("look-max", "40"))
	_hp = float(G.args.get("look-hp", "-1"))
	_every = float(G.args.get("look-every", "-1"))
	_pick = float(G.args.get("look-pick", "-1"))
	_next_at = _from
	var pic := String(G.args.get("look-pic", "230x220")).split("x")
	_half = Vector2(float(pic[0]), float(pic[1]))
	for h: String in String(G.args.get("look-hurt", "")).split(";", false):
		var q := h.split(":")
		_hurts.append([float(q[0]), float(q[1])])


func _process(_dt: float) -> void:
	if _busy or G.player == null:
		return
	var p := G.player
	if _hp > 0.0 and not p.dead:
		p.hp = p.max_hp * _hp
	while not _hurts.is_empty() and G.t >= float(_hurts[0][0]):
		var was := G.cheat_invincible
		G.cheat_invincible = false
		p.invuln_until = 0.0
		var foe := G.world.nearest_enemy(p.position)
		G.world.hurt_player(p.max_hp * float(_hurts[0][1]), foe.position if foe != null else p.position + Vector2(40, -40))
		G.cheat_invincible = was
		_hurts.pop_front()
	if _pick > 0.0:
		if G.t >= _pick:
			_pick = INF
			_left = 1
			_at = G.frame
			PrismLook.fx_pick(p)
	elif _every > 0.0:
		if _at < 0 and G.t >= _next_at and G.world.alive_count() > 0:
			_next_at = G.t + _every
			_at = G.frame
	else:
		var n := int((p.vars.get(&"prism_count", {}) as Dictionary).get(_id, 0))
		if n > _seen:
			_seen = n
			if _skip > 0:
				_skip -= 1
			elif _at < 0 and G.t >= _from:
				_at = G.frame
	var want := false
	if _at >= 0:
		var age := G.frame - _at
		want = true
		if age in _offs:
			_shot(age)
		elif age > _offs[-1]:
			_at = -1
			_n += 1
			_left -= 1
	if RenderingServer.render_loop_enabled != want:
		RenderingServer.render_loop_enabled = want
	if _left <= 0 or G.t > _max or p.dead:
		print("LOOK %s triggers=%d shots=%d t=%.1f | cards %s" % [_id, _seen, _n, G.t, G.dir.picks.map(func(c: Dictionary) -> String: return String(c.get("id", "")))])
		_left = 1 << 20
		get_tree().quit()


func _shot(age: int) -> void:
	_busy = true
	G.world.queue_redraw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var k := float(img.get_width()) / G.world.canvas_size().x
	var c := (Cfg.to_canvas(G.player.position + Vector2(0, -50))) * k
	var r := Rect2i(Rect2(c - _half * k, _half * 2.0 * k))
	r.position.x = clampi(r.position.x, 0, maxi(0, img.get_width() - r.size.x))
	r.position.y = clampi(r.position.y, 0, maxi(0, img.get_height() - r.size.y))
	img.get_region(r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_png("%s/%s_%d_%02d.png" % [_out, _id, _n, age])
	_busy = false
