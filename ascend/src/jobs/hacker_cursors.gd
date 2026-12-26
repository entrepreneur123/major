extends Node2D
## 해커 — every mouse cursor on its way, and the marks he keeps on enemies (his windows). One node for the
## whole job, added with world.add_extra() (the world ticks it and frees it on clear_all(); the job makes a
## new one when it is gone). Records are pooled in packed arrays: nothing is allocated in tick() or _draw().
## Load with preload — no class_name.
##
## A cursor is neither an arrow nor a bolt: it GOES TO an enemy the way a hand moves a mouse, off fast, along
## a bow, slowing down onto the spot, and there it clicks. It touches nobody on the way. The body it was sent
## to may walk (the end of the bow walks with it) or fall (then it turns to the nearest one left, or clicks
## on the empty ground where that body stood).
##
##   send(from, off, target, to, kind, sid, mult, bend, load)   send one off
##   on_hit   func(i: int, e: Enemy, at: Vector2) -> void       cursor `i` clicked on `e` (ground point `at`);
##            read kind[i], mult[i], sid[i], load[i], dir[i]
##   on_miss  func(i: int, at: Vector2) -> void                 ... on nothing
##   draw_fn  func(ci: CanvasItem, i: int, at: Vector2) -> void draw cursor `i` with its tip at `at`
##   marks_fn func(ci: CanvasItem) -> void                      drawn first: whatever the job keeps on enemies

const CAP := 48
const CHEST := -30.0                 # where on a body it clicks
const SPEED := 1250.0                # px/s, the mean along the straight line
const T_MIN := 0.13
const T_MAX := 0.36
const TURN_R := 190.0                # the body it was sent to is gone: the next one within this

var dead: bool = false
var on_hit: Callable = Callable()
var on_miss: Callable = Callable()
var draw_fn: Callable = Callable()
var marks_fn: Callable = Callable()
var marks_on: bool = false           # the job has something on enemies: redraw every tick
var _marked: bool = false

var kind := PackedInt32Array()
var sid := PackedInt32Array()
var load_n := PackedInt32Array()     # viruses it carries
var mult := PackedFloat32Array()
var dir := PackedVector2Array()
var age := PackedFloat32Array()

var _n: int = 0
var _live := PackedByteArray()
var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _off := PackedVector2Array()     # where it is seen, measured from its ground point, when it leaves
var _bend := PackedFloat32Array()    # px the bow stands off the straight line at its middle
var _dur := PackedFloat32Array()
var _tgt := PackedInt64Array()


func _init() -> void:
	kind.resize(CAP)
	sid.resize(CAP)
	load_n.resize(CAP)
	mult.resize(CAP)
	dir.resize(CAP)
	age.resize(CAP)
	_live.resize(CAP)
	_from.resize(CAP)
	_to.resize(CAP)
	_off.resize(CAP)
	_bend.resize(CAP)
	_dur.resize(CAP)
	_tgt.resize(CAP)
	z_index = 4                      # over the figures, under the effect kit's top layer


func count() -> int:
	return _n


func send(from: Vector2, off: Vector2, target: Enemy, to: Vector2, k: int, swing: int, m: float, bend: float, viruses: int) -> bool:
	for i in CAP:
		if _live[i] != 0:
			continue
		_live[i] = 1
		_from[i] = from
		_to[i] = to
		_off[i] = off
		_tgt[i] = target.get_instance_id() if target != null else 0
		_bend[i] = bend
		_dur[i] = clampf(from.distance_to(to) / SPEED, T_MIN, T_MAX)
		kind[i] = k
		sid[i] = swing
		mult[i] = m
		load_n[i] = viruses
		age[i] = 0.0
		dir[i] = (to - from).normalized() if from.distance_squared_to(to) > 1.0 else Vector2.RIGHT
		_n += 1
		return true
	return false


## Where cursor `i` is SEEN at `u` 0..1 of its way.
func seen_at(i: int, u: float) -> Vector2:
	var e := u * (1.55 - 0.55 * u)                   # off fast, slowing down onto the spot
	var a := _from[i]
	var v := _to[i] - a
	var side := Vector2(-v.y, v.x).normalized() * (_bend[i] * sin(PI * e))
	return a + v * e + side + _off[i].lerp(Vector2(0.0, CHEST), e)


## ... and its trail: how far along it is.
func part(i: int) -> float:
	return clampf(age[i] / _dur[i], 0.0, 1.0)


func tick(dt: float) -> void:
	if _n > 0 or marks_on or _marked:
		queue_redraw()
	_marked = marks_on
	if _n <= 0 or dt <= 0.0:
		return
	for i in CAP:
		if _live[i] == 0:
			continue
		var tid := _tgt[i]
		var te: Enemy = null
		if tid != 0:
			te = instance_from_id(tid) as Enemy if is_instance_id_valid(tid) else null
			if te == null or te.dead or not te.targetable:
				te = _next(_to[i])
				_tgt[i] = te.get_instance_id() if te != null else 0
			if te != null:
				_to[i] = _to[i].lerp(te.position, clampf(dt * 40.0, 0.0, 1.0)) if part(i) < 0.8 else te.position
		var was := seen_at(i, part(i))
		age[i] += dt
		var u := part(i)
		var now := seen_at(i, u)
		if now.distance_squared_to(was) > 0.2:
			dir[i] = (now - was).normalized()
		if u < 1.0:
			continue
		_live[i] = 0
		_n -= 1
		if te != null:
			if on_hit.is_valid():
				on_hit.call(i, te, _to[i])
		elif on_miss.is_valid():
			on_miss.call(i, _to[i])


func _next(at: Vector2) -> Enemy:
	return G.world.nearest_enemy(at, TURN_R)


func _draw() -> void:
	if marks_fn.is_valid():
		marks_fn.call(self)
	if _n <= 0 or not draw_fn.is_valid():
		return
	for i in CAP:
		if _live[i] != 0:
			draw_fn.call(self, i, seen_at(i, part(i)))
