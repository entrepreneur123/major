extends Node2D
## 목수 — every nail in the air. One node for the job, added with world.add_extra() (the world ticks it and frees
## it on clear_all(); the job makes a new one when it is gone). The records are pooled in packed arrays: nothing is
## allocated in tick() or _draw(). Load with preload, no class_name.
##
## A nail flies straight, is tested along the whole stretch of a tick, stops in the body it meets first (or goes on
## through as many more as `through` says) and falls out of the air after `range` px.
##
##   shoot(from, off, dir, kind, mult, through, far)     launch one; `off` = where it is seen, above the ground point
##   on_hit   func(i: int, e: Enemy, at: Vector2) -> void       read kind[i], dir[i], mult[i]
##   draw_fn  func(ci: CanvasItem, i: int, at: Vector2) -> void

const CAP := 40
const SPEED := 980.0
const CHEST := Vector2(0.0, -30.0)
const SINK_T := 0.12
const R := 7.0
const R_BIG := 13.0
const SKIPS := 4

var dead: bool = false
var on_hit: Callable = Callable()
var draw_fn: Callable = Callable()

var kind := PackedInt32Array()
var dir := PackedVector2Array()
var mult := PackedFloat32Array()

var _n: int = 0
var _live := PackedByteArray()
var _pos := PackedVector2Array()
var _off := PackedVector2Array()
var _left := PackedFloat32Array()        # px it still flies
var _more := PackedInt32Array()          # bodies it may still go through
var _age := PackedFloat32Array()
var _past := PackedInt32Array()
var _skip := PackedInt64Array()


func _init() -> void:
	kind.resize(CAP)
	dir.resize(CAP)
	mult.resize(CAP)
	_live.resize(CAP)
	_pos.resize(CAP)
	_off.resize(CAP)
	_left.resize(CAP)
	_more.resize(CAP)
	_age.resize(CAP)
	_past.resize(CAP)
	_skip.resize(CAP * SKIPS)
	z_index = 4                      # over the figures, under the effect kit's top layer


func count() -> int:
	return _n


func shoot(from: Vector2, off: Vector2, d: Vector2, k: int, m: float, through: int, far: float) -> bool:
	for i in CAP:
		if _live[i] != 0:
			continue
		_live[i] = 1
		_pos[i] = from
		_off[i] = off
		dir[i] = d.normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT
		kind[i] = k
		mult[i] = m
		_more[i] = mini(through, SKIPS - 1)
		_left[i] = far
		_age[i] = 0.0
		_past[i] = 0
		_n += 1
		return true
	return false


func tick(dt: float) -> void:
	if _n <= 0:
		return
	queue_redraw()
	for i in CAP:
		if _live[i] == 0:
			continue
		var a := _pos[i]
		var d := dir[i]
		var step := minf(SPEED * dt, _left[i])
		var from := 0.0
		var r := R_BIG if kind[i] == 1 else R
		while _live[i] != 0:
			var hit: Enemy = null
			var best := INF
			for e in G.world.enemies:
				if e.dead or not e.targetable:
					continue
				var rel := e.position - a
				var along := clampf(rel.dot(d), 0.0, step)
				if along >= best or along < from - 0.01:
					continue
				var lim := e.radius + r
				if rel.distance_squared_to(d * along) > lim * lim or _seen(i, e.get_instance_id()):
					continue
				best = along
				hit = e
			if hit == null:
				break
			from = best
			_skip[i * SKIPS + _past[i]] = hit.get_instance_id()
			_past[i] += 1
			if on_hit.is_valid():
				on_hit.call(i, hit, a + d * best)
			_more[i] -= 1
			if _more[i] < 0:
				_end(i)
		if _live[i] == 0:
			continue
		_pos[i] = a + d * step
		_left[i] -= step
		_age[i] += dt
		if _left[i] <= 0.5:
			_end(i)


## Bodies it has met, the one it is hitting included.
func passed(i: int) -> int:
	return _past[i]


func _end(i: int) -> void:
	_live[i] = 0
	_n -= 1


func _seen(i: int, eid: int) -> bool:
	for k in _past[i]:
		if _skip[i * SKIPS + k] == eid:
			return true
	return false


func _draw() -> void:
	if _n <= 0 or not draw_fn.is_valid():
		return
	for i in CAP:
		if _live[i] != 0:
			draw_fn.call(self, i, _pos[i] + _off[i].lerp(CHEST, smoothstep(0.0, SINK_T, _age[i])))
