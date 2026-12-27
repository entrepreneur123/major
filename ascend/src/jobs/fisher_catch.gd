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
static var A_WAKE := Brush.art(&"fisher", &"wake")
static var A_LIP := Brush.art(&"fisher", &"lip")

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
var who: int = 0                  # which one it is, and its colour
var tone: Color = Pal.FISHER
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
var _down: Vector2 = Vector2.ZERO # where it came down: its wake begins there
var _bit: int = 0                 # what hangs in the net, and on which side
var _bit_x: float = 0.4
var _lie: int = 0                 # which drawing of the net lies over them
var _wide: float = 60.0           # half the width of the closed net, and how high it stands
var _tall: float = 116.0
var _e: Enemy = null
var _root: Callable = Callable()


func fish(from: Vector2, to: Vector2, sec: float, size: float, slide_px: float, face: float) -> void:
	kind = FISH
	z_index = 4
	k = size
	side = face
	be(Look.another())
	_from = Mx.clamp_to_rect(from, Cfg.ARENA, 8.0)
	_to = Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD)
	_sec = maxf(sec, 0.05)
	_slide = slide_px
	dir = (_to - _from).normalized() if _to.distance_squared_to(_from) > 1.0 else Vector2(face, 0.0)
	position = _from


## This one it is.
func be(which: int) -> void:
	who = which
	tone = Look.TONE[which][G.rng_fx.randi() % 2]


func net(hand: Vector2, to: Vector2, sec: float, radius: float, hold_sec: float) -> void:
	kind = NET
	z_index = 4
	r = radius
	hold = hold_sec
	_from = hand
	_to = to
	_sec = maxf(sec, 0.05)
	_bit = Look.another_bit()
	_bit_x = 0.42 if G.rng_fx.randf() < 0.5 else -0.42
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
	_down = position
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
		on_dive.call(Mx.clamp_to_rect(position + Vector2(side * 88.0 * k, 0.0), Cfg.ARENA, 10.0), k)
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
		if _root.is_valid():
			position = _to.lerp(_root.call(), (_t - PULL_T) / BACK_T)
	else:
		dead = true


# ======== LOOK ========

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
	var a := lerpf(_nose(u), _nose(minf(u + LEAD, 1.0)), 0.5)
	return position + Vector2(0.0, -_high(u)) + Vector2(cos(a) * side, -sin(a)) * Look.MOUTH[who] * k


## px its middle is off the floor on the way over.
func _high(u: float) -> float:
	return lerpf(-44.0 * k, Look.LOW[who] * k * 0.62, minf(u * 1.6, 1.0)) + ARC * sqrt(k) * 4.0 * u * (1.0 - u)


## The way its nose points: straight up out of the water, over, and flat onto its belly.
static func _nose(u: float) -> float:
	if u < 0.78:
		return lerpf(1.35, -0.62, smoothstep(0.0, 1.0, u / 0.78))
	return lerpf(-0.62, 0.0, (u - 0.78) / 0.22)


# HOW IT MOVES. It follows its nose: the head is a little ahead of the body on the way it goes, the tail a good deal behind,
# so the body lies along its own arc. What it does on the floor is a row of turning points (time, value), each eased into
# the next; those of the tail are later and larger than those of the head.
const LEAD := 0.10
const LAG := 0.24
static var HEAD_K := PackedFloat32Array([0.0, 0.0, 0.05, -0.18, 0.16, 0.66, 0.27, -0.12, 0.34, 0.62])
static var TAIL_K := PackedFloat32Array([0.0, -0.61, 0.075, 0.24, 0.19, -0.80, 0.295, 0.22, 0.34, 0.30])
static var MID_K := PackedFloat32Array([0.0, 0.0, 0.16, 0.05, 0.26, 0.0, 0.34, 0.30])
static var FLAT_K := PackedFloat32Array([0.0, 0.66, 0.05, 0.62, 0.12, 1.07, 0.19, 1.0, 0.285, 0.84, 0.34, 1.05])      # how high it is, of its own
static var LIFT_K := PackedFloat32Array([0.0, 0.0, 0.09, 0.0, 0.18, 15.0, 0.28, 0.0, 0.34, 3.0])                      # px off the floor
static var AWAY_K := PackedFloat32Array([0.0, 0.30, 0.16, 0.95, 0.42, 0.30, 0.62, -0.40, 0.88, -1.40, 1.0, -1.50])    # its nose on the way back into the water


static func _at(keys: PackedFloat32Array, t: float) -> float:
	var i := 2
	while i < keys.size() - 2 and t > keys[i]:
		i += 2
	return lerpf(keys[i - 1], keys[i + 1], smoothstep(keys[i - 2], keys[i], t))


func _lay(frame: int, c: Vector2, tail: float, mid: float, head: float, size: Vector2, floor_y: float = INF) -> void:
	var soft: float = Look.SOFT[who]
	Look.fish(self, Look.A_CATCH[who], frame, c, side, mid + (tail - mid) * soft, mid, mid + (head - mid) * soft, size, tone, floor_y)
	if Look.cut != Vector2.ZERO and Look.cut_head == landed:
		# the water stands up round it, in front of the place where it ends (out tail last, in head first)
		var wide := maxf(absf(Look.cut.x - Look.cut.y) * 0.5, 9.0 * k)
		Brush.stamp(self, A_LIP, int(_t * 14.0) % 2, 0, Vector2((Look.cut.x + Look.cut.y) * 0.5, floor_y + 2.0), Vector2(wide * 1.12, 0.0), Vector2(0.0, 11.0 * k + wide * 0.62), Pal.FISHER)


func _draw_fish() -> void:
	var low := Look.LOW[who] * k
	var fat := who == Look.PUFFER         # it blows itself up: every one of its drawings swells toward the next
	if not landed:
		var u := minf(_t / _sec, 1.0)
		# long and thin as it shoots up; in the air it beats its tail once
		var st := 0.14 * (1.0 - smoothstep(0.1, 0.6, u))
		var size := Vector2(1.0 + st, 1.0 - st) * k
		if fat:
			size *= lerpf(1.0, 1.16, smoothstep(0.35, 0.55, u)) if u < 0.55 else lerpf(0.86, 1.0, smoothstep(0.55, 0.7, u))
		var beat := 0.34 * sin(u * TAU * 1.4) * (1.0 - smoothstep(0.65, 0.95, u))
		_lay(0 if u < 0.55 else 1, Vector2(0.0, -_high(u)), _nose(maxf(u - LAG, 0.0)) + beat, _nose(u), _nose(minf(u + LEAD, 1.0)), size, 4.0 if u < 0.45 else INF)
		return
	if _slide > 0.0:
		_draw_wake(0)
		var g := smoothstep(0.0, 0.12, _t)
		var flat := lerpf(0.66, 0.95, g)
		var size := Vector2(1.0 + 0.5 * (1.0 - flat), flat) * k
		if fat and _t >= 0.13:
			size *= lerpf(1.15, 1.0, smoothstep(0.13, 0.22, _t))
		_lay(2 if _t < 0.13 else 1, Vector2(0.0, -low * lerpf(0.62, 0.92, g)), lerpf(-0.61, _wag(), g), 0.05 * g, 0.20 * g, size)
		return
	if _t < FLAP_T:
		# the belly is down first and is pressed flat, then the tail slaps after it; head and tail come up together, slap
		# once more, and it gathers itself for the leap
		var flat := _at(FLAT_K, _t)
		var tail := _at(TAIL_K, _t)
		var mid := _at(MID_K, _t)
		var head := _at(HEAD_K, _t)
		var y := low * minf(flat, 1.0) * 0.94 + _at(LIFT_K, _t) * k
		if _slid > 0.0:
			# out of the slide: its belly is down already
			_draw_wake(1 if _t < 0.11 else 2)
			var w := smoothstep(0.0, 0.12, _t)
			flat = lerpf(0.95, flat, w)
			tail = lerpf(_wag(SLIDE_T), tail, w)
			mid = lerpf(0.05, mid, w)
			head = lerpf(0.20, head, w)
			y = lerpf(low * 0.92, y, w)
		else:
			y += 2.4 * k * sin(_t * 95.0) * exp(-_t * 13.0)
		var ouch := _t < 0.13 and _slid <= 0.0
		var size := Vector2(1.0 + 0.5 * (1.0 - flat), flat) * k
		if fat and not ouch:
			size *= lerpf(1.15, 1.0, smoothstep(0.13, 0.22, _t)) if _slid <= 0.0 else 1.0
		_lay(2 if ouch else 1, Vector2(0.0, -y), tail, mid, head, size)
		return
	var v := clampf((_t - FLAP_T) / AWAY_T, 0.0, 1.0)
	var c := Vector2(side * 104.0 * k * v, -lerpf(low * 0.94 + 3.0 * k, -58.0 * k, v * v) - 96.0 * sqrt(k) * 4.0 * v * (1.0 - v) * 0.8)
	var slim := 1.05 - 0.13 * smoothstep(0.0, 0.3, v)
	var size := Vector2(1.0 + 0.5 * (1.0 - slim), slim) * k
	if fat:
		size *= lerpf(1.0, 0.86, smoothstep(0.2, 0.4, v)) if v < 0.4 else lerpf(1.16, 1.0, smoothstep(0.4, 0.6, v))
	_lay(1 if v < 0.4 else 0, c, _at(AWAY_K, v - 0.2) + 0.25 * sin(v * 15.0) * v, _at(AWAY_K, v), _at(AWAY_K, v + 0.08), size, 4.0 if v > 0.5 else INF)


## Its tail as it slides: it steers with it.
func _wag(t: float = _t) -> float:
	return 0.26 * sin(t * 36.0)


## The water it ploughed up on its belly, from where it came down to where it is now.
func _draw_wake(frame: int) -> void:
	var a := _down - position - dir * 60.0
	var b := dir * 30.0
	Brush.line(self, A_WAKE, frame, 0, a, b, minf(74.0 * k, 0.6 * a.distance_to(b)), Pal.FISHER)


func _draw_net() -> void:
	if landed and _t < 0.02:
		# (it is held here by the hit: flat on the floor, as wide as it caught)
		var at := _to - position
		Look.net(self, at, r, r, 2.9, 1.0)
		Look.bit(self, _bit, at + Vector2(_bit_x * 1.3, -0.3) * r, 0.5 * sin(8.0), 0.76, _t)
		return
	if not landed:
		# a small bundle that opens as it turns, seen more and more from above; when it is down its leads lie where it catches
		var u := clampf(_t / _sec, 0.0, 1.0)
		var c := _from.lerp(_to, pow(u, 0.7)) - position + Vector2(0.0, -52.0 * 4.0 * u * (1.0 - u))
		var open := lerpf(0.16, 1.0, smoothstep(0.0, 0.92, u))
		var flat := lerpf(0.5, 1.0, u)
		Look.net(self, c, open * r, open * r * flat, 4.2 * u - 1.3 * u * u, open)
		Look.bit(self, _bit, c + Vector2(_bit_x * 1.3, -0.3 * flat) * open * r, 0.5 * sin(u * 8.0), 0.3 + 0.46 * open, _t)
		return
	if _t < hold:
		var w := _wide
		var h := _tall
		var c := Vector2.ZERO
		var lean := 5.0 * sin(_t * 9.0)
		var pull := 3.2 + 2.4 * sin(_t * 5.3)
		var held := 0.4
		if _t < CLOSE_T:
			# it falls shut round them, a little too tight, and gives again
			var u := _t / CLOSE_T
			var e := 1.0 - (1.0 - u) * (1.0 - u)
			var tight := 0.12 * sin(PI * u * u)
			c = (_to - position) * (1.0 - e) + Vector2(0.0, r * (1.0 - e))
			w = lerpf(r, w, e) * (1.0 - tight)
			h = lerpf(r * 1.95, h, e) * (1.0 + tight * 0.6)
			lean *= u
			pull *= u
			held = lerpf(0.66, held, e)
			_lie = Look.lie_of(w, h)
		Look.lie(self, _lie, c, w, h, lean, pull, _t)
		Look.bit(self, _bit, c + Vector2(w * _bit_x * 1.6 + lean * 0.4, -h * held), 0.24 * sin(_t * 10.0 + 1.0), 0.76, _t)
		return
	# drawn up by its knot, and home into his hand
	var f := clampf((_t - hold) / FOLD_T, 0.0, 1.0)
	var home: Vector2 = G.player.hand_world(false) - position
	if f < 0.3:
		var g := f / 0.3
		Look.lie(self, _lie, Vector2(0.0, -20.0 * g), _wide * (1.0 - 0.55 * g), _tall * (1.0 + 0.1 * g), 0.0, 0.0, 0.0)
		return
	var g := (f - 0.3) / 0.7
	var from := Vector2(0.0, -20.0 - _tall * 1.1)
	var at := from.lerp(home, g * g) + Vector2(0.0, -26.0 * sin(PI * g))
	Look.bunch(self, 1, at, (Vector2.DOWN + (from - home).normalized() * 1.4 * g).normalized(), 1.25 - 0.6 * g)


func _draw_hook() -> void:
	if not _root.is_valid():
		return                           # whoever threw it is gone (the run was left): it is drawn once more before it is freed
	var a: Vector2 = _root.call() - position
	var sag := 0.0 if landed and _t < PULL_T else 16.0
	Look.line(self, a, Vector2.ZERO, Vector2(0.0, sag), 34.0, 0.0, 1.0, 1.0)
