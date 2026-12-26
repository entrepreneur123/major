extends Node2D
## 궁수 — every arrow in the air. One node for the whole job, added with world.add_extra() (the world
## ticks it and frees it on clear_all(); the job makes a new one when it is gone). Records are pooled in
## packed arrays: nothing is allocated in tick() or _draw(). Load with preload — no class_name.
##
## An arrow is NOT a mage's bolt: it never turns, it never stops at a body, and it is fast — so it is
## tested along the whole stretch it flew this tick (never only where it is now) and every body on that
## stretch is struck in the order the arrow meets it. It flies until it leaves the screen.
##
##   shoot(from, off, dir, kind, sid, mult, speed, r, flags)      launch one
##   on_hit   func(i: int, e: Enemy, at: Vector2) -> void         arrow `i` went through `e` at ground point
##            `at`; read kind[i], dir[i], mult[i], sid[i], flags[i], passed[i] (bodies already behind it)
##   draw_fn  func(ci: CanvasItem, i: int, at: Vector2) -> void   draw arrow `i` (`at` = where it is SEEN)
##
## An arrow lives on the ground plane like every body; `off` is where it is drawn relative to that: it
## leaves exactly at the bow and sinks to chest height on the way.

const CAP := 32
const CHEST := Vector2(0.0, -30.0)
const SINK_T := 0.17                 # seconds of flight until it is down at chest height
const SKIPS := 20                    # bodies one arrow remembers (it strikes each of them once)

var dead: bool = false
var on_hit: Callable = Callable()
var draw_fn: Callable = Callable()

var kind := PackedInt32Array()
var dir := PackedVector2Array()
var mult := PackedFloat32Array()
var sid := PackedInt32Array()
var flags := PackedInt32Array()
var passed := PackedInt32Array()
var age := PackedFloat32Array()
var flown := PackedFloat32Array()

var _n: int = 0
var _live := PackedByteArray()
var _pos := PackedVector2Array()
var _off := PackedVector2Array()
var _speed := PackedFloat32Array()
var _r := PackedFloat32Array()
var _skip := PackedInt64Array()


func _init() -> void:
	kind.resize(CAP)
	dir.resize(CAP)
	mult.resize(CAP)
	sid.resize(CAP)
	flags.resize(CAP)
	passed.resize(CAP)
	age.resize(CAP)
	flown.resize(CAP)
	_live.resize(CAP)
	_pos.resize(CAP)
	_off.resize(CAP)
	_speed.resize(CAP)
	_r.resize(CAP)
	_skip.resize(CAP * SKIPS)
	z_index = 4                      # over the figures, under the effect kit's top layer


func count() -> int:
	return _n


func shoot(from: Vector2, off: Vector2, d: Vector2, k: int, swing: int, m: float, speed: float, r: float, fl: int = 0) -> bool:
	for i in CAP:
		if _live[i] != 0:
			continue
		_live[i] = 1
		_pos[i] = from
		_off[i] = off
		dir[i] = d.normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT
		kind[i] = k
		sid[i] = swing
		mult[i] = m
		flags[i] = fl
		passed[i] = 0
		age[i] = 0.0
		flown[i] = 0.0
		_speed[i] = speed
		_r[i] = r
		_n += 1
		return true
	return false


func tick(dt: float) -> void:
	if _n <= 0:
		return
	queue_redraw()
	var view := Cfg.VIEW.grow(90.0)
	for i in CAP:
		if _live[i] == 0:
			continue
		var a := _pos[i]
		var d := dir[i]
		var step := _speed[i] * dt
		var from := 0.0
		# every body on this stretch, nearest first
		while passed[i] < SKIPS:
			var hit: Enemy = null
			var best := INF
			for e in G.world.enemies:
				if e.dead or not e.targetable:
					continue
				var rel := e.position - a
				var along := clampf(rel.dot(d), 0.0, step)
				if along >= best or along < from - 0.01:
					continue
				var lim := e.radius + _r[i]
				if rel.distance_squared_to(d * along) > lim * lim or _seen(i, e.get_instance_id()):
					continue
				best = along
				hit = e
			if hit == null:
				break
			from = best
			_skip[i * SKIPS + passed[i]] = hit.get_instance_id()
			if on_hit.is_valid():
				on_hit.call(i, hit, a + d * best)
			passed[i] += 1
		a += d * step
		_pos[i] = a
		flown[i] += step
		age[i] += dt
		if not view.has_point(a):
			_live[i] = 0
			_n -= 1


func _seen(i: int, eid: int) -> bool:
	for k in passed[i]:
		if _skip[i * SKIPS + k] == eid:
			return true
	return false


func _draw() -> void:
	if _n <= 0 or not draw_fn.is_valid():
		return
	for i in CAP:
		if _live[i] != 0:
			draw_fn.call(self, i, _pos[i] + _off[i].lerp(CHEST, smoothstep(0.0, SINK_T, age[i])))
