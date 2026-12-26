extends Node2D
## 드라이버 — the tyre while it rolls. One node per roll, added with world.add_extra() (the world ticks it and
## frees it on clear_all(); the job then simply has the tyre back). Load with preload — no class_name.
##
## It runs `length` px straight out, slowing down as a rolling thing does, and (if `home` is set) comes back to
## wherever that is by then, faster and faster. It goes through everybody: each body is struck once on the way
## out and once on the way back. The whole stretch it covered in a tick is tested, never only where it is now.
## The border of the court turns it back early.
##
##   on_hit   func(e: Enemy, back: bool, me: Node2D) -> void
##   on_home  func(me: Node2D) -> void          it is back (or, without `home`, it has run out)
##   home     func() -> Vector2                 where it returns to; not set = one way
##   draw_fn  func(ci: CanvasItem, me: Node2D) -> void       in its own space: (0, 0) = the ground under it

const OUT_T := 0.36
const BACK_V := 140.0
const BACK_ACC := 3600.0
const BACK_MAX := 1150.0
const CATCH := 26.0
const LIFE := 3.5

var dead: bool = false
var on_hit: Callable = Callable()
var on_home: Callable = Callable()
var home: Callable = Callable()
var draw_fn: Callable = Callable()

var dir: Vector2 = Vector2.RIGHT      # the way it is rolling now
var length: float = 230.0
var r: float = 26.0                   # what it touches
var wheel: float = 19.0               # its radius (for the turning)
var pace: float = 1.0                 # × time (attack speed)
var sid: int = 0
var back: bool = false
var spin: float = 0.0
var age: float = 0.0
var speed: float = 0.0
var hop: float = 0.0                  # px off the floor (drawing only)
var left: float = INF                 # px to go until he has it (on the way back)

var _t: float = 0.0
var _s: float = 0.0
var _seen: Array[int] = []


func start(from: Vector2, at: Vector2, d: Vector2) -> void:
	z_index = 4
	dir = d.normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT
	position = at
	_sweep(from, at)                  # whoever stands between his foot and the tyre


func tick(dt: float) -> void:
	if dead:
		return
	dt *= pace
	age += dt
	queue_redraw()
	var a := position
	if not back:
		_t = minf(_t + dt / OUT_T, 1.0)
		var s := length * (1.0 - (1.0 - _t) * (1.0 - _t))
		var b := a + dir * (s - _s)
		_s = s
		var c := Mx.clamp_to_rect(b, Cfg.ARENA, Cfg.ARENA_PAD * 0.7)
		_roll(a, c, dt)
		if _t >= 1.0 or c.distance_squared_to(b) > 1.0:
			if not home.is_valid():
				_done()
				return
			back = true
			speed = BACK_V
			_seen.clear()
	else:
		var to: Vector2 = home.call()
		var v := to - a
		left = v.length()
		speed = minf(speed + BACK_ACC * dt, BACK_MAX)
		if left > 1.0:
			dir = v / left
		_roll(a, a + dir * minf(speed * dt, left), dt)
		left = position.distance_to(to)
		if left <= CATCH or age > LIFE:
			_done()


func _done() -> void:
	dead = true
	if on_home.is_valid():
		on_home.call(self)


func _roll(a: Vector2, b: Vector2, dt: float) -> void:
	position = b
	var way := dir.x if absf(dir.x) > 0.15 else (0.6 if dir.x >= 0.0 else -0.6)
	spin += a.distance_to(b) / wheel * signf(way)
	if not back:
		speed = a.distance_to(b) / maxf(dt, 0.0001)
		hop = 9.0 * absf(sin(_t * PI * 2.0)) * (1.0 - _t)
	else:
		hop = 0.0
	_sweep(a, b)


func _sweep(a: Vector2, b: Vector2) -> void:
	for e: Enemy in G.world.enemies_in_capsule(a, b, r):
		var eid := e.get_instance_id()
		if _seen.has(eid):
			continue
		_seen.append(eid)
		if on_hit.is_valid():
			on_hit.call(e, back, self)


func _draw() -> void:
	if draw_fn.is_valid() and not dead:
		draw_fn.call(self, self)
