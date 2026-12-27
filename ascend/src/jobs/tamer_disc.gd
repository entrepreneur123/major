extends Node2D
## 조련사 — the disc while it flies. One node per throw, added with world.add_extra() (the world ticks it and
## frees it on clear_all(); the job then simply has the disc back). Load with preload — no class_name.
##
## Two ways to fly, both end in his hand:
##   throw_out()   `length` px out, slowing down, straight or in a bow of `bend` px, through everybody: each body
##                 is struck once on the way out and once on the way back. The whole stretch it covered in a tick
##                 is tested, never only where it is now. The border of the court turns it back early.
##   throw_down()  straight at one enemy, then it bounces on to up to `hops` more, the nearest first, then back.
##                 It touches nobody on its way.
##
##   on_hit   func(e: Enemy, leg: int, me: Node2D) -> void     leg: 0 = out / the first one, 1 = back, 2 + n = bounce n
##   on_land  func(leg: int, me: Node2D) -> void               thrown down: it struck the ground there (hit or not)
##   on_home  func(me: Node2D) -> void                         he has it again (or it is gone)
##   home     func() -> Vector2                                where it returns to
##   hand_fn  func() -> Vector2                                his hand as it is drawn: asked on the first tick (the
##                                                             throw itself is called before his pose of that frame)
##   draw_fn  func(ci: CanvasItem, me: Node2D) -> void         in its own space: (0, 0) = the ground under it

enum M { OUT, DOWN, HOP, BACK }

const OUT_T := 0.24
const BACK_V := 380.0
const BACK_ACC := 5000.0
const BACK_MAX := 1250.0
const NEAR := 250.0                # a throw longer than this comes home faster: it is away no longer
const TURN := 24.0                 # rad/s it can turn on its way back (in a bow it comes round, not back on its line)
const CATCH := 24.0
const LIFE := 3.5
const DOWN_V := 1400.0
const HOP_V := 980.0
const HOP_R := 215.0               # how far off the next one may stand
const CHEST := 42.0                # how high it flies
const HAND := 54.0                 # ... and arrives
const LOW := 22.0                  # ... where it strikes when it is thrown down
const TAIL := 9                    # points of its trail

var dead: bool = false
var on_hit: Callable = Callable()
var on_land: Callable = Callable()
var on_home: Callable = Callable()
var home: Callable = Callable()
var hand_fn: Callable = Callable()
var draw_fn: Callable = Callable()

var mode: int = M.OUT
var dir: Vector2 = Vector2.RIGHT   # the way it is flying now
var length: float = NEAR
var bend: float = 0.0
var r: float = 24.0                # what it touches
var hops: int = 2
var pace: float = 1.0              # × time (attack speed)
var sid: int = 0
var mark: Enemy = null             # in a bow: on its way home it comes past this one again
var age: float = 0.0
var lift: float = HAND             # px off the floor
var off: float = 0.0               # px beside its ground point it is drawn: it leaves his hand, not his middle
var left: float = INF              # px to go until he has it (on the way back)
var tail := PackedVector2Array()   # where it was, oldest first (world, as seen)

var _out: Vector2 = Vector2.RIGHT
var _from: Vector2 = Vector2.ZERO
var _lift0: float = HAND
var _off0: float = 0.0
var _t: float = 0.0
var _s: float = 0.0
var _speed: float = 0.0
var _fast: float = 1.0
var _hop: int = 0
var _dur: float = 0.1
var _aim: Enemy = null
var _to: Vector2 = Vector2.ZERO
var _via: bool = false
var _seen: Array[int] = []


func back() -> bool:
	return mode == M.BACK


## `from` = his feet; `hand` = where it leaves his hand, as seen.
func throw_out(from: Vector2, hand: Vector2, d: Vector2) -> void:
	mode = M.OUT
	_out = d.normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT
	dir = _out
	_begin(from, hand)


func throw_down(from: Vector2, hand: Vector2, e: Enemy, at: Vector2) -> void:
	mode = M.DOWN
	_aim = e
	_to = at
	dir = (at - from).normalized() if at.distance_squared_to(from) > 1.0 else Vector2.RIGHT
	_dur = maxf(from.distance_to(at) / DOWN_V, 0.05)
	_begin(from, hand)


func _begin(from: Vector2, hand: Vector2) -> void:
	z_index = 4
	position = from
	_from = from
	tail.resize(TAIL)
	_leave(hand)


func _leave(hand: Vector2) -> void:
	lift = _from.y - hand.y
	_lift0 = lift
	off = hand.x - _from.x
	_off0 = off
	tail.fill(hand)


func tick(dt: float) -> void:
	if dead:
		return
	if age == 0.0 and hand_fn.is_valid():
		_leave(hand_fn.call())
	dt *= pace
	age += dt
	queue_redraw()
	match mode:
		M.OUT:
			_tick_out(dt)
		M.DOWN, M.HOP:
			_tick_down(dt)
		M.BACK:
			_tick_back(dt)
	for i in TAIL - 1:
		tail[i] = tail[i + 1]
	tail[TAIL - 1] = position + Vector2(off, -lift)


func _tick_out(dt: float) -> void:
	_t = minf(_t + dt / OUT_T, 1.0)
	_s = 1.0 - pow(1.0 - _t, 1.8)
	var a := position
	var b := _from + _out * (length * _s) + _out.orthogonal() * (bend * 4.0 * _s * (1.0 - _s))
	var c := Mx.clamp_to_rect(b, Cfg.ARENA, Cfg.ARENA_PAD * 0.6)
	if c.distance_squared_to(a) > 0.25:
		dir = (c - a).normalized()
	position = c
	lift = lerpf(_lift0, CHEST, smoothstep(0.0, 0.5, _t))
	off = _off0 * (1.0 - smoothstep(0.0, 0.5, _t))
	_sweep(a, c, 0)
	if _t >= 1.0 or (b - c).dot(_out) > 1.0:
		_turn_back()


func _tick_down(dt: float) -> void:
	_t = minf(_t + dt / _dur, 1.0)
	if is_instance_valid(_aim) and not _aim.dead:
		_to = _aim.position
	var a := position
	position = _from.lerp(_to, _t)
	if position.distance_squared_to(a) > 0.25:
		dir = (position - a).normalized()
	if mode == M.DOWN:
		lift = lerpf(_lift0, LOW, _t)
		off = _off0 * (1.0 - _t)
	else:
		lift = LOW + sin(_t * PI) * 40.0
	if _t < 1.0:
		return
	var leg := 0 if mode == M.DOWN else 1 + _hop
	var e := _aim
	if on_land.is_valid():
		on_land.call(leg, self)
	if is_instance_valid(e):
		_seen.append(e.get_instance_id())
		if not e.dead and e.targetable and on_hit.is_valid():
			on_hit.call(e, leg, self)
	_aim = _next() if _hop < hops else null
	if _aim == null:
		_turn_back()
		return
	_hop += 1
	mode = M.HOP
	_from = position
	_to = _aim.position
	_t = 0.0
	_dur = clampf(_from.distance_to(_to) / HOP_V, 0.09, 0.22)


func _next() -> Enemy:
	var best: Enemy = null
	var bd := HOP_R
	for e: Enemy in G.world.enemies:
		if e.dead or not e.targetable or _seen.has(e.get_instance_id()):
			continue
		var d := e.position.distance_to(position) - e.radius
		if d < bd:
			bd = d
			best = e
	return best


func _turn_back() -> void:
	mode = M.BACK
	_fast = maxf(length / NEAR, 1.0)
	_speed = BACK_V * _fast
	_via = bend != 0.0 and is_instance_valid(mark) and not mark.dead
	_seen.clear()


func _tick_back(dt: float) -> void:
	var to: Vector2 = home.call()
	var a := position
	left = a.distance_to(to)
	if _via:
		_via = is_instance_valid(mark) and not mark.dead and mark.position.distance_to(to) < left and mark.position.distance_to(a) > 26.0
	if left > 1.0:
		var w := (to - a) / left if not _via else (mark.position - a).normalized()
		if bend == 0.0 or left < 70.0 or age > 1.4:
			dir = w
		else:
			dir = dir.rotated(clampf(dir.angle_to(w), -TURN * dt, TURN * dt)).normalized()
		# it comes round first, then it gathers speed
		_speed = minf(_speed + BACK_ACC * _fast * dt * clampf(dir.dot(w), 0.1, 1.0), BACK_MAX * _fast)
	var b := Mx.clamp_to_rect(a + dir * minf(_speed * dt, left), Cfg.ARENA, Cfg.ARENA_PAD * 0.6)
	position = b
	lift = lerpf(HAND, lift + (CHEST - lift) * minf(dt * 12.0, 1.0), clampf(left / 110.0, 0.0, 1.0))
	if on_hit.is_valid() and hops <= 0:
		_sweep(a, b, 1)
	left = b.distance_to(to)
	if left <= CATCH or age > LIFE:
		dead = true
		if on_home.is_valid():
			on_home.call(self)


func _sweep(a: Vector2, b: Vector2, leg: int) -> void:
	for e: Enemy in G.world.enemies_in_capsule(a, b, r):
		var eid := e.get_instance_id()
		if _seen.has(eid):
			continue
		_seen.append(eid)
		if on_hit.is_valid():
			on_hit.call(e, leg, self)


func _draw() -> void:
	if draw_fn.is_valid() and not dead:
		draw_fn.call(self, self)
