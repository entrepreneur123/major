extends Node2D
## 낚시꾼 — what flies about on its own: the big FISH, the round NET, and the HOOK of the job he handed it down
## to. One node each, added with world.add_extra() (the world ticks it and frees it on clear_all()). Load with
## preload — no class_name. `position` is the point of the floor under it.
##
##   fish(from, to, sec, k, slide, side)   out of the floor at `from`, over to `to` in `sec`, down with a slap,
##        `slide` px on through the line, one flap, and away into the floor again
##   net(hand, to, sec, r, hold)           off his hand, open to `r` over `to`; it closes over whoever
##        on_land put into `caught` and stays on them for `hold`
##   hook(root, e, sec)                    from root() to the body `e` and back
##
##   on_land   func(me: Node2D) -> void               down / open over them / in the body
##   on_touch  func(e: Enemy, me: Node2D) -> void     the sliding fish runs into one more
##   on_dive   func(at: Vector2) -> void              the fish goes back into the floor

const Look := preload("res://src/jobs/fisher_look.gd")

enum { FISH, NET, HOOK }

const ARC := 162.0                # px the fish flies over his head
const FLAP_T := 0.34
const AWAY_T := 0.40
const SLIDE_T := 0.26
const CLOSE_T := 0.17
const FOLD_T := 0.15
const PULL_T := 0.15
const BACK_T := 0.13

var dead: bool = false
var kind: int = FISH
var on_land: Callable = Callable()
var on_touch: Callable = Callable()
var on_dive: Callable = Callable()
var landed: bool = false
var src: StringName = &"basic"
var sid: int = 0                  # the swing (fish) or the cast (net) it belongs to
var mult: float = 1.0

var k: float = 1.0                # the size of the fish
var r: float = 95.0               # what it hits
var side: float = 1.0             # +1 = its mouth points right
var dir: Vector2 = Vector2.RIGHT
var caught: Array[Enemy] = []
var hold: float = 1.5

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _sec: float = 0.2
var _t: float = 0.0               # s since it left / since it landed
var _slide: float = 0.0
var _slid: float = 0.0
var _seen: Dictionary = {}
var _open: float = 0.0            # px the flying net is drawn open
var _wide: float = 60.0           # half the width of the closed net, and how high it stands
var _tall: float = 116.0
var _e: Enemy = null
var _root: Callable = Callable()


func fish(from: Vector2, to: Vector2, sec: float, size: float, slide_px: float, face: float) -> void:
	kind = FISH
	z_index = 4
	k = size
	side = face
	_from = Mx.clamp_to_rect(from, Cfg.ARENA, 8.0)
	_to = Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD)
	_sec = maxf(sec, 0.05)
	_slide = slide_px
	dir = (_to - _from).normalized() if _to.distance_squared_to(_from) > 1.0 else Vector2(face, 0.0)
	position = _from


func net(hand: Vector2, to: Vector2, sec: float, radius: float, hold_sec: float) -> void:
	kind = NET
	z_index = 4
	r = radius
	hold = hold_sec
	_from = hand
	_to = to
	_sec = maxf(sec, 0.05)
	position = to


func hook(root: Callable, e: Enemy, sec: float) -> void:
	kind = HOOK
	z_index = 4
	_root = root
	_e = e
	_sec = maxf(sec, 0.03)
	_from = root.call()
	_to = e.chest()
	position = _from


## Still at the end of his line.
func hooked() -> bool:
	return not dead and (not landed or (_slid <= 0.0 and _t < 0.05))


## Whoever the hook was sent to, if it still stands.
func prey() -> Enemy:
	return _e if is_instance_valid(_e) and not _e.dead else null


func tick(dt: float) -> void:
	if dead:
		return
	_t += dt
	queue_redraw()
	match kind:
		FISH:
			_tick_fish(dt)
		NET:
			_tick_net()
		HOOK:
			_tick_hook()


func _land() -> void:
	landed = true
	_t = 0.0
	if on_land.is_valid():
		on_land.call(self)


func _tick_fish(dt: float) -> void:
	if not landed:
		position = _from.lerp(_to, minf(_t / _sec, 1.0))
		if _t >= _sec:
			_land()
		return
	if _slid < _slide:
		# on its belly through the line: fast, then slower
		var u := clampf(_t / SLIDE_T, 0.0, 1.0)
		var s := _slide * (1.0 - (1.0 - u) * (1.0 - u))
		var a := position
		position = Mx.clamp_to_rect(a + dir * (s - _slid), Cfg.ARENA, Cfg.ARENA_PAD)
		_slid = s if u < 1.0 else _slide
		for e: Enemy in G.world.enemies_in_capsule(a, position, r * 0.62):
			if not _seen.has(e.get_instance_id()):
				_seen[e.get_instance_id()] = true
				if on_touch.is_valid():
					on_touch.call(e, self)
		if _slid >= _slide:
			_slide = 0.0
			_t = 0.0
		return
	var dive := FLAP_T + AWAY_T * (0.59 if k > 1.2 else 0.65)      # its nose goes under: the bigger it is, the sooner
	if _t >= dive and _t - dt < dive and on_dive.is_valid():
		on_dive.call(Mx.clamp_to_rect(position + Vector2(side * 88.0 * k, 0.0), Cfg.ARENA, 10.0))
	if _t >= FLAP_T + AWAY_T:
		dead = true


## Those the fish has come down on are not hit again on its way.
func skip(list: Array[Enemy]) -> void:
	for e in list:
		_seen[e.get_instance_id()] = true


func _tick_net() -> void:
	if not landed:
		if _t >= _sec:
			_land()
		return
	if _t < hold:
		_cover(_t < CLOSE_T)
	elif _t >= hold + FOLD_T:
		dead = true


## It lies over everybody it holds, wherever they are pushed. Nobody left: it folds up.
func _cover(at_once: bool) -> void:
	var a := Vector2(INF, INF)
	var b := -a
	for e in caught:
		if is_instance_valid(e) and not e.dead:
			a = a.min(e.position - Vector2(e.radius, 0.0))
			b = b.max(e.position + Vector2(e.radius, 0.0))
	if a.x == INF:
		if _t > CLOSE_T:
			_t = maxf(_t, hold)
		return
	var c := Vector2((a.x + b.x) * 0.5, b.y + 8.0)
	var wide := clampf((b.x - a.x) * 0.5 + 16.0, 40.0, r)
	var tall := clampf(b.y - a.y + 116.0, 116.0, r + 116.0)
	var by := 1.0 if at_once else 0.3
	position = position.lerp(c, by)
	_wide = lerpf(_wide, wide, by)
	_tall = lerpf(_tall, tall, by)


func _tick_hook() -> void:
	if not landed:
		if is_instance_valid(_e) and not _e.dead:
			_to = _e.chest()
		position = _from.lerp(_to, minf(_t / _sec, 1.0))
		if _t >= _sec:
			_land()
		return
	if _t < PULL_T:
		if is_instance_valid(_e) and not _e.dead:
			_to = _e.chest()
		position = _to
	elif _t < PULL_T + BACK_T:
		position = _to.lerp(_root.call(), (_t - PULL_T) / BACK_T)
	else:
		dead = true


# ======== LOOK ========

const LINE_W := 3.4


func _draw() -> void:
	if dead:
		return
	match kind:
		FISH:
			_draw_fish()
		NET:
			_draw_net()
		HOOK:
			_draw_hook()


## Its mouth, on the screen plane of the world: the end of his line.
func mouth() -> Vector2:
	var u := minf(_t / _sec, 1.0) if not landed else 1.0
	var a := _nose(u)
	return position + Vector2(0.0, -_high(u)) + Vector2(cos(a) * side, -sin(a)) * (Look.FISH_MOUTH - 4.0) * k


## px its middle is off the floor on the way over.
func _high(u: float) -> float:
	return lerpf(-44.0 * k, Look.FISH_LOW * k * 0.8, minf(u * 1.6, 1.0)) + ARC * sqrt(k) * 4.0 * u * (1.0 - u)


## The way its nose points: straight up out of the water, over, and flat onto its belly.
static func _nose(u: float) -> float:
	if u < 0.78:
		return lerpf(1.35, -0.62, smoothstep(0.0, 1.0, u / 0.78))
	return lerpf(-0.62, 0.0, (u - 0.78) / 0.22)


func _lay(c: Vector2, nose: float, size: Vector2, bend: float, floor_y: float) -> void:
	var fw := Vector2(cos(nose) * side, -sin(nose))
	var up := Vector2(-sin(nose) * side, -cos(nose))
	Look.fish(self, c, fw, up, size, bend, floor_y, LINE_W * (1.0 if k < 1.2 else 1.15))


func _draw_fish() -> void:
	var low := Look.FISH_LOW * k
	if not landed:
		var u := minf(_t / _sec, 1.0)
		# long and thin as it shoots up, and it beats its tail once in the air
		var st := 0.14 * (1.0 - smoothstep(0.1, 0.6, u))
		_lay(Vector2(0.0, -_high(u)), _nose(u), Vector2(1.0 + st, 1.0 - st) * k, 0.34 * sin(u * TAU), 4.0 if u < 0.45 else INF)
		return
	if _slide > 0.0:
		var g := smoothstep(0.0, 0.12, _t)
		_lay(Vector2(0.0, -low * lerpf(0.66, 0.94, g)), 0.0, Vector2(lerpf(1.14, 1.04, g), lerpf(0.7, 0.96, g)) * k, 0.3 * g, INF)
		return
	if _t < FLAP_T:
		# flat, then head and tail come up together and slap down again
		var u := _t / FLAP_T
		var hit := 1.0 - smoothstep(0.0, 0.3, u) if _slid <= 0.0 else 0.0
		var up := sin(clampf((u - 0.18) / 0.6, 0.0, 1.0) * PI)
		var down := sin(clampf((u - 0.74) / 0.26, 0.0, 1.0) * PI)
		_lay(Vector2(0.0, -low * (0.94 - 0.28 * hit) - 12.0 * k * up), 0.0,
			Vector2(1.0 + 0.14 * hit + 0.05 * down, 1.0 - 0.3 * hit - 0.08 * down) * k, 0.62 * up - 0.16 * down, INF)
		return
	var v := clampf((_t - FLAP_T) / AWAY_T, 0.0, 1.0)
	var c := Vector2(side * 104.0 * k * v, -lerpf(low * 0.94, -58.0 * k, v * v) - 96.0 * sqrt(k) * 4.0 * v * (1.0 - v) * 0.8)
	_lay(c, lerpf(0.75, -1.35, smoothstep(0.0, 0.9, v)), Vector2.ONE * k, 0.24 * sin(v * TAU * 1.2), 4.0 if v > 0.4 else INF)


func _draw_net() -> void:
	# his own head stays outside it: over a group close to him it opens less wide than it reaches
	var head := G.player.to_world(G.player.j.p[Rig.J_HEAD]) - position
	if not landed:
		# a small bundle that opens as it turns, seen more and more from above
		var u := clampf(_t / _sec, 0.0, 1.0)
		var c := _from.lerp(_to, pow(u, 0.7)) - position + Vector2(0.0, -52.0 * 4.0 * u * (1.0 - u))
		var flat := lerpf(0.5, 0.96, u)
		var most := Vector2(head.x - c.x, (head.y - c.y) / flat).length() - 32.0
		_open = clampf(most, 0.16 * r, lerpf(0.16, 1.0, smoothstep(0.0, 0.92, u)) * r)
		Look.net(self, c, _open, _open * flat, u * 3.4, 2.4)
		return
	if _t < CLOSE_T:
		var u := _t / CLOSE_T
		var e := 1.0 - (1.0 - u) * (1.0 - u)
		var c := (_to - position) * (1.0 - e)
		var from := minf(_open, maxf(absf(head.x) - 26.0, 40.0))
		Look.heap(self, c + Vector2(0.0, _open * 0.8 * (1.0 - e)), lerpf(from, _wide, e), lerpf(_open * 1.7, _tall, e), 2.4)
		return
	if _t < hold:
		# they pull at it: now this side, now that one
		var w := _wide * (1.0 + 0.035 * sin(_t * 19.0))
		Look.heap(self, Vector2(1.6 * sin(_t * 13.0), 0.0), w, _tall * (1.0 + 0.05 * sin(_t * 23.0 + 1.0)), 2.4)
		return
	var f := clampf((_t - hold) / FOLD_T, 0.0, 1.0)
	Look.heap(self, Vector2(0.0, -_tall * 0.9 * f), _wide * (1.0 - 0.86 * f), _tall * (1.0 - 0.84 * f), 2.4)


func _draw_hook() -> void:
	var a: Vector2 = _root.call() - position
	var sag := 0.0 if landed and _t < PULL_T else 16.0
	Look.line(self, a, Vector2.ZERO, Vector2(0.0, sag), 34.0, 0.0, 1.0, 1.0)
