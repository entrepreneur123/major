extends Node2D
## 조련사 — the pack of his skill: a row of dogs that runs straight through the court, over everybody. One node per
## cast, added with world.add_extra() (the world ticks it and frees it on clear_all()). Load with preload.
##
## The pack runs on a band `wide` px wide along `dir`, from the edge of the screen behind him to the far one
## (`again` = and all the way back). A body on the band is struck when the dog of its lane has reached it, once
## each way.
##
##   on_hit   func(e: Enemy, leg: int, me: Node2D) -> void     leg: 0 = there, 1 = back
##   on_step  func(at: Vector2, me: Node2D) -> void            a paw throws up dust (a few times a second)

const Look := preload("res://src/jobs/tamer_look.gd")

const SPEED := 940.0
const MAX := 9
const RUN_IN := 420.0              # px it comes in from behind him, at most
const LANE := 36.0                 # px a dog takes
const BEAT := 0.070                # how far their legs go round for a px of the way

static var A_RUSH := Brush.art(&"tamer", &"rush")

var dead: bool = false
var on_hit: Callable = Callable()
var on_step: Callable = Callable()

var n: int = 6
var dir: Vector2 = Vector2.UP
var wide: float = 220.0
var again: bool = false
var leg: int = 0
var cast_id: int = 0
var face: float = 1.0
var size: float = 1.0

var _mid: Vector2 = Vector2.ZERO   # the middle line goes through here
var _s: float = 0.0                # the front of the pack, px along dir from _mid
var _end: float = 0.0
var _begin: float = 0.0
var _age: float = 0.0
var _step: float = 0.0
var _lane := PackedFloat32Array()
var _late := PackedFloat32Array()
var _ph := PackedFloat32Array()
var _breed := PackedInt32Array()   # which of Look.BREED each one is: a mixed bunch, no two alike side by side
var _big := PackedFloat32Array()
var _at := PackedVector2Array()
var _order := PackedInt32Array()
var _seen: Array[int] = []
var _ps := PackedFloat32Array()


## The dogs that run past behind him: they are drawn under everybody, or they would run over his face.
class Back extends Node2D:
	var pack: Node2D

	func _draw() -> void:
		pack.call(&"draw_row", self, true)


var _back: Back = Back.new()


func _init() -> void:
	z_index = 3
	_back.pack = self
	_back.z_index = -4
	_back.use_parent_material = true
	add_child(_back)
	_lane.resize(MAX)
	_late.resize(MAX)
	_ph.resize(MAX)
	_breed.resize(MAX)
	_big.resize(MAX)
	_at.resize(MAX)
	_order.resize(MAX)
	_ps.resize(Look.D_N)


## From behind `at` along `d`.
func start(at: Vector2, d: Vector2, look: float) -> void:
	dir = d.normalized() if d.length_squared() > 0.0001 else Vector2.UP
	face = signf(dir.x) if absf(dir.x) > 0.3 else look
	n = clampi(n, 1, MAX)
	var first := absi(hash([G.seed_base, cast_id]))
	for i in n:
		var u := (float(i) + 0.5) / float(n) - 0.5
		_lane[i] = u * maxf(wide - 14.0, 1.0)
		# the middle runs ahead, the wings hang back, and no two of them side by side
		_late[i] = absf(u) * 62.0 + (30.0 if i % 2 == 1 else 0.0) + 9.0 * sin(float(i) * 2.4)
		_ph[i] = float(i) * 1.9
		_breed[i] = (first + i * 2) % Look.BREEDS
		_big[i] = 1.0 + 0.08 * sin(float(first % 7 + i) * 2.7)
		_order[i] = i
	# the whole band stays on the court
	var side := dir.orthogonal()
	var a := at + side * wide * 0.5
	var b := at - side * wide * 0.5
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
	var box := Cfg.ARENA.grow(-6.0)
	_mid = at + Vector2(maxf(box.position.x - lo.x, 0.0) - maxf(hi.x - box.end.x, 0.0), maxf(box.position.y - lo.y, 0.0) - maxf(hi.y - box.end.y, 0.0))
	_begin = -minf(_out_of(_mid, -dir), RUN_IN)
	_end = _out_of(_mid, dir) + 110.0
	_s = _begin
	_place()


## Px from `from` along `d` until a dog is off the screen.
static func _out_of(from: Vector2, d: Vector2) -> float:
	var v := Cfg.VIEW.grow(40.0)
	var k := 4000.0
	if absf(d.x) > 0.001:
		k = minf(k, ((v.end.x if d.x > 0.0 else v.position.x) - from.x) / d.x)
	if absf(d.y) > 0.001:
		k = minf(k, ((v.end.y if d.y > 0.0 else v.position.y) - from.y) / d.y)
	return maxf(k, 60.0)


func tick(dt: float) -> void:
	if dead:
		return
	queue_redraw()
	_back.queue_redraw()
	_age += dt
	_s += SPEED * dt
	for i in n:
		_ph[i] += SPEED * dt * BEAT * Look.BREED[_breed[i]][Look.B_BEAT]
	_place()
	_run_over()
	_step -= dt
	if _step <= 0.0:
		_step = 0.055
		if on_step.is_valid():
			on_step.call(_at[int(_age * 137.0) % n], self)
	if _s < _end:
		return
	if not again:
		dead = true
		return
	# round, off the screen, and back the same way
	again = false
	leg = 1
	_seen.clear()
	dir = -dir
	if absf(dir.x) > 0.3:
		face = signf(dir.x)
	_begin = -_end
	_end = _out_of(_mid, dir) + 110.0
	_s = _begin
	_place()


func _place() -> void:
	var side := dir.orthogonal()
	for i in n:
		_at[i] = _mid + dir * (_s - _late[i]) + side * _lane[i]
	# the lower one stands in front
	for a in range(1, n):
		var b := a
		while b > 0 and _at[_order[b]].y < _at[_order[b - 1]].y:
			var k := _order[b]
			_order[b] = _order[b - 1]
			_order[b - 1] = k
			b -= 1


## How far `e` stands from the middle line of the pack.
func off(e: Enemy) -> float:
	return absf((e.position - _mid).dot(dir.orthogonal()))


func _run_over() -> void:
	var side := dir.orthogonal()
	var all := G.world.enemies
	for q in range(all.size() - 1, -1, -1):
		if q >= all.size():
			continue                           # a blow may have taken others with it
		var e := all[q]
		if e.dead or not e.targetable or _seen.has(e.get_instance_id()):
			continue
		var rel := e.position - _mid
		var across := rel.dot(side)
		if absf(across) > wide * 0.5 + e.radius:
			continue
		var i := clampi(int((across / maxf(wide - 14.0, 1.0) + 0.5) * float(n)), 0, n - 1)
		var past := _s - _late[i] + 12.0 - (rel.dot(dir) - e.radius)
		if past < 0.0 or past > 120.0:
			continue
		_seen.append(e.get_instance_id())
		if on_hit.is_valid():
			on_hit.call(e, leg, self)


func _draw() -> void:
	draw_row(self, false)


## back = only the ones whose paws are higher up the court than his feet; else the others.
func draw_row(ci: CanvasItem, back: bool) -> void:
	if dead:
		return
	var line := G.world.player.position.y - 6.0 if G.world != null and G.world.player != null else -1.0e9
	var g := size * clampf(_age / 0.07, 0.3, 1.0)
	for q in n:
		var i := _order[q]
		if (_at[i].y < line) != back:
			continue
		if i % 3 != 0:
			continue                     # every third one says how fast they are; one behind each is a hatched field
		var o := _at[i] - position
		var w := o - dir * 30.0 - Vector2(0.0, 13.0)
		Brush.line(ci, A_RUSH, (int(_age * 7.0) + i) % 3, 0, w - dir * (74.0 + 26.0 * float((i * 2) % 3)), w, 20.0, Pal.TAMER)
	for q in n:
		var i := _order[q]
		if (_at[i].y < line) != back:
			continue
		var b := _breed[i]
		var s := g * _big[i]
		Look.dog_run(_ps, _ph[i], 1.0, b)
		Look.dog(ci, _ps, _at[i] - position, Vector2(s * face, 0.0), Vector2(0.0, s), b, Look.COAT[b] if i < Look.BREEDS else Look.COAT_2[b])
