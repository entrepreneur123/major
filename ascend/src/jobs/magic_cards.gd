extends Node2D
## 마술사 — everything of his that is on its way: the cards in the air, the birds and the rabbit out of the
## hat. One node for the whole job, added with world.add_extra() (the world ticks it and frees it on
## clear_all(); the job makes a new one when it is gone). Records are pooled in packed arrays: nothing is
## allocated in tick() or _draw(). Load with preload — no class_name.
##
## A CARD lives on the ground plane like every body: it leaves the hero, swings out by `bend` px, comes back
## onto the line to its target (which it follows while that walks) and then flies straight on until it leaves
## the screen. The whole stretch of a tick is tested, never only where it is now. The first body it touches
## stops it, unless it goes THROUGH: then it strikes everybody on its way once. F_BACK: at the edge of the
## screen it turns round and does it all again on its way home.
##   throw_card(from, off, target, to, bend, kind, face, sid, mult, flags)
##   on_card  func(i: int, e: Enemy, at: Vector2) -> void    read kind, face, flags, mult, sid, dir, passed [i]
##   draw_card func(ci: CanvasItem, i: int, at: Vector2) -> void
##   home     func() -> Vector2                              where F_BACK returns to
##   leave    func(i: int) -> Vector2                         asked on a card's first tick (the hero is posed by
##            then): where it is seen now, from `from`. So it leaves the hand that is drawn on that very frame.
##
## A BIRD is seen in the air only: out of the hat, up in a bow, and down onto the enemy it was sent to (or the
## next one, if that one has fallen).
##   send_bird(from, lift, target, mult, wait)      on_bird func(e: Enemy, mult: float, at: Vector2, d: Vector2)
##
## THE RABBIT: out of the hat small and straight up, down huge on the thickest group, and off again with one
## leap (or onto the next group first).
##   send_rabbit(from, pick, mult, jumps)           pick func(near: Vector2) -> Vector2
##   on_land  func(at: Vector2, mult: float) -> void
##   on_leap  func(at: Vector2) -> void

const Look := preload("res://src/jobs/magic_look.gd")

const CAP := 32
const SKIPS := 20                    # bodies one card remembers
const CHEST := Vector2(0.0, -32.0)
const FACE_R := 36.0                 # a bird keeps this far from his face
const SINK_T := 0.16                 # seconds until a card is down at chest height
const SPEED := 1180.0
const CARD_R := 14.0
const TURN_AT := 0.86                # from here on a card no longer follows its target

const F_THROUGH := 1
const F_TWICE := 2                   # its face counts double
const F_BACK := 4                    # it comes back
const F_HOME := 8                    # ... it is on its way back

var dead: bool = false
var on_card: Callable = Callable()
var draw_card: Callable = Callable()
var home: Callable = Callable()
var leave: Callable = Callable()
var on_bird: Callable = Callable()
var on_land: Callable = Callable()
var on_leap: Callable = Callable()
var head_at: Callable = Callable()   # func() -> Vector2: where his face is; no bird is drawn over it

var kind := PackedInt32Array()
var face := PackedInt32Array()
var flags := PackedInt32Array()
var sid := PackedInt32Array()
var passed := PackedInt32Array()
var mult := PackedFloat32Array()
var age := PackedFloat32Array()
var dir := PackedVector2Array()

var _n: int = 0
var _live := PackedByteArray()
var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _off := PackedVector2Array()
var _bend := PackedFloat32Array()
var _s := PackedFloat32Array()       # px flown
var _tgt := PackedInt64Array()
var _skip := PackedInt64Array()

const BIRDS := 24
const BIRD_T := 0.60
var _bn: int = 0
var _b_live := PackedByteArray()
var _b_from := PackedVector2Array()
var _b_lift := PackedVector2Array()
var _b_to := PackedVector2Array()
var _b_t := PackedFloat32Array()     # < 0 = still in the hat
var _b_mult := PackedFloat32Array()
var _b_tgt := PackedInt64Array()

enum { R_NONE, R_OUT, R_FALL, R_SIT, R_LEAP, R_OFF }
const R_LEN: Array[float] = [0.0, 0.17, 0.20, 0.30, 0.34, 0.30]
const R_SIZE := 1.0
var _r_phase: int = R_NONE
var _r_t: float = 0.0
var _r_hat: Vector2 = Vector2.ZERO
var _r_from: Vector2 = Vector2.ZERO
var _r_at: Vector2 = Vector2.ZERO
var _r_side: float = 1.0
var _r_left: int = 0
var _r_mult: float = 1.0
var _r_pick: Callable = Callable()


func _init() -> void:
	kind.resize(CAP)
	face.resize(CAP)
	flags.resize(CAP)
	sid.resize(CAP)
	passed.resize(CAP)
	mult.resize(CAP)
	age.resize(CAP)
	dir.resize(CAP)
	_live.resize(CAP)
	_from.resize(CAP)
	_to.resize(CAP)
	_off.resize(CAP)
	_bend.resize(CAP)
	_s.resize(CAP)
	_tgt.resize(CAP)
	_skip.resize(CAP * SKIPS)
	_b_live.resize(BIRDS)
	_b_from.resize(BIRDS)
	_b_lift.resize(BIRDS)
	_b_to.resize(BIRDS)
	_b_t.resize(BIRDS)
	_b_mult.resize(BIRDS)
	_b_tgt.resize(BIRDS)
	z_index = 4                      # over the figures, under the effect kit's top layer


func count() -> int:
	return _n


func busy() -> bool:
	return _n > 0 or _bn > 0 or _r_phase != R_NONE


# --- cards -----------------------------------------------------------------------------------------------------------

## `from` = the hero's place on the ground, `off` = where the card is SEEN when it leaves, measured from there.
func throw_card(from: Vector2, off: Vector2, target: Enemy, to: Vector2, bend: float, k: int, f: int, swing: int, m: float, fl: int) -> bool:
	for i in CAP:
		if _live[i] != 0:
			continue
		_live[i] = 1
		_from[i] = from
		_off[i] = off
		var v := to - from
		_to[i] = to if v.length() > 40.0 else from + (v.normalized() if v.length_squared() > 1.0 else Vector2.RIGHT) * 40.0
		_tgt[i] = target.get_instance_id() if target != null else 0
		_bend[i] = bend
		_s[i] = 0.0
		kind[i] = k
		face[i] = f
		sid[i] = swing
		mult[i] = m
		flags[i] = fl
		passed[i] = 0
		age[i] = 0.0
		dir[i] = (_to[i] - from).normalized()
		_n += 1
		return true
	return false


## Where card `i` is on the ground after `s` px of its way.
func _ground(i: int, s: float) -> Vector2:
	var a := _from[i]
	var v := _to[i] - a
	var l := maxf(v.length(), 1.0)
	var d := v / l
	if s >= l:
		return _to[i] + d * (s - l)
	var e := s / l
	return a + v * e + Vector2(-d.y, d.x) * (_bend[i] * 6.75 * e * (1.0 - e) * (1.0 - e))


## Where it is SEEN, `back` px behind its place now.
func seen(i: int, back: float = 0.0) -> Vector2:
	var s := maxf(_s[i] - back, 0.0)
	return _ground(i, s) + _off[i].lerp(CHEST, smoothstep(0.0, SINK_T, age[i] - back / SPEED))


func flown(i: int) -> float:
	return _s[i]


func _tick_cards(dt: float) -> void:
	var view := Cfg.VIEW.grow(60.0)
	for i in CAP:
		if _live[i] == 0:
			continue
		if age[i] <= 0.0 and leave.is_valid():
			_off[i] = leave.call(i)
		var a := _ground(i, _s[i])
		var l := _from[i].distance_to(_to[i])
		if (flags[i] & F_HOME) != 0:
			_to[i] = home.call() if home.is_valid() else _to[i]
		elif _tgt[i] != 0 and _s[i] < l * TURN_AT:
			var te := instance_from_id(_tgt[i]) as Enemy if is_instance_id_valid(_tgt[i]) else null
			if te == null or te.dead:
				_tgt[i] = 0
			elif te.position.distance_to(_from[i]) > 40.0:
				_to[i] = _to[i].lerp(te.position, clampf(dt * 30.0, 0.0, 1.0))
		_s[i] += SPEED * dt
		age[i] += dt
		var b := _ground(i, _s[i])
		var v := b - a
		var step := v.length()
		if step > 0.01:
			dir[i] = v / step
		if _sweep(i, a, dir[i], step):
			_live[i] = 0
			_n -= 1
		elif (flags[i] & F_HOME) != 0:
			if _s[i] >= _from[i].distance_to(_to[i]):
				_live[i] = 0
				_n -= 1
		elif not view.has_point(b):
			if (flags[i] & F_BACK) != 0 and home.is_valid():
				flags[i] = (flags[i] & ~F_BACK) | F_HOME
				_from[i] = b
				_to[i] = home.call()
				_off[i] = CHEST
				_s[i] = 0.0
				_bend[i] = 0.0
				_tgt[i] = 0
				passed[i] = 0
			else:
				_live[i] = 0
				_n -= 1


## Everybody on this stretch, nearest first. true = the card has stopped.
func _sweep(i: int, a: Vector2, d: Vector2, step: float) -> bool:
	var from := 0.0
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
			var lim := e.radius + CARD_R
			if rel.distance_squared_to(d * along) > lim * lim or _met(i, e.get_instance_id()):
				continue
			best = along
			hit = e
		if hit == null:
			return false
		from = best
		_skip[i * SKIPS + passed[i]] = hit.get_instance_id()
		if on_card.is_valid():
			on_card.call(i, hit, a + d * best)
		passed[i] += 1
		if (flags[i] & F_THROUGH) == 0:
			return true
	return false


func _met(i: int, eid: int) -> bool:
	for k in passed[i]:
		if _skip[i * SKIPS + k] == eid:
			return true
	return false


# --- birds -----------------------------------------------------------------------------------------------------------

## `from` = the mouth of the hat (where it is seen), `lift` = how it leaves it, `wait` seconds from now.
func send_bird(from: Vector2, lift: Vector2, target: Enemy, m: float, wait: float) -> void:
	for i in BIRDS:
		if _b_live[i] != 0:
			continue
		_b_live[i] = 1
		_b_from[i] = from
		_b_lift[i] = lift
		_b_to[i] = target.position
		_b_tgt[i] = target.get_instance_id()
		_b_t[i] = -wait
		_b_mult[i] = m
		_bn += 1
		return


func _bird_at(i: int, u: float) -> Vector2:
	var a := _b_from[i]
	var d := _b_to[i] + CHEST
	var b := a + _b_lift[i]
	var c := d + Vector2((a.x - d.x) * 0.22, -200.0)
	var w := 1.0 - u
	return a * (w * w * w) + b * (3.0 * w * w * u) + c * (3.0 * w * u * u) + d * (u * u * u)


func _tick_birds(dt: float) -> void:
	for i in BIRDS:
		if _b_live[i] == 0:
			continue
		_b_t[i] += dt
		if _b_t[i] < 0.0:
			continue
		var te: Enemy = null
		if _b_tgt[i] != 0:
			te = instance_from_id(_b_tgt[i]) as Enemy if is_instance_id_valid(_b_tgt[i]) else null
			if te == null or te.dead or not te.targetable:
				te = G.world.nearest_enemy(_b_to[i])
				_b_tgt[i] = te.get_instance_id() if te != null else 0
			if te != null:
				_b_to[i] = _b_to[i].lerp(te.position, clampf(dt * 14.0, 0.0, 1.0)) if _b_t[i] < BIRD_T * 0.8 else te.position
		if _b_t[i] < BIRD_T:
			continue
		_b_live[i] = 0
		_bn -= 1
		if te != null and on_bird.is_valid():
			on_bird.call(te, _b_mult[i], _b_to[i], (_bird_at(i, 1.0) - _bird_at(i, 0.94)).normalized())


# --- the rabbit --------------------------------------------------------------------------------------------------------

func send_rabbit(from: Vector2, pick: Callable, m: float, jumps: int) -> void:
	_r_hat = from
	_r_pick = pick
	_r_mult = m
	_r_left = jumps
	_r_at = pick.call(G.player.position)
	_r_side = 1.0 if _r_at.x >= from.x else -1.0
	_r_go(R_OUT)


## What its next landing is worth (called from on_land).
func next_mult(m: float) -> void:
	_r_mult = m


func _r_go(phase: int) -> void:
	_r_phase = phase
	_r_t = 0.0


func _tick_rabbit(dt: float) -> void:
	if _r_phase == R_NONE:
		return
	_r_t += dt
	if _r_t < R_LEN[_r_phase]:
		return
	match _r_phase:
		R_OUT:
			_r_at = _r_pick.call(_r_at)
			_r_side = 1.0 if _r_at.x >= _r_hat.x else -1.0
			_r_go(R_FALL)
			if on_leap.is_valid():
				on_leap.call(_r_at)
		R_FALL, R_LEAP:
			_r_left -= 1
			_r_go(R_SIT)
			if on_land.is_valid():
				on_land.call(_r_at, _r_mult)
		R_SIT:
			if _r_left > 0:
				_r_from = _r_at
				_r_at = _r_pick.call(_r_at)
				if absf(_r_at.x - _r_from.x) > 4.0:
					_r_side = signf(_r_at.x - _r_from.x)
				_r_go(R_LEAP)
				if on_leap.is_valid():
					on_leap.call(_r_at)
			else:
				_r_go(R_OFF)
		_:
			_r_go(R_NONE)


func _draw_rabbit() -> void:
	var u := clampf(_r_t / R_LEN[_r_phase], 0.0, 1.0)
	match _r_phase:
		R_OUT:
			# small, out of the hat and gone over the top
			var y := 40.0 + 430.0 * u * (1.4 - 0.4 * u)
			Look.rabbit(self, _r_hat + Vector2(_r_side * 26.0 * u, -y + 40.0), _r_side, 0.30 + 0.10 * u, 0.30 * (1.0 - u), 0.7)
		R_FALL:
			var y2 := 640.0 * (1.0 - u * u)
			Look.rabbit(self, _r_at + Vector2(0.0, -y2), _r_side, R_SIZE, 0.24, -0.8)
		R_SIT:
			# flat, up, and low again for the leap
			var sq := -0.42 * pow(1.0 - minf(u / 0.5, 1.0), 2.0) + 0.10 * sin(clampf((u - 0.2) / 0.4, 0.0, 1.0) * PI)
			sq -= 0.26 * smoothstep(0.66, 1.0, u)
			Look.rabbit(self, _r_at, _r_side, R_SIZE, sq, 0.9 * pow(1.0 - minf(u / 0.45, 1.0), 2.0) + 0.5 * smoothstep(0.7, 1.0, u))
		R_LEAP:
			var at := _r_from.lerp(_r_at, u) + Vector2(0.0, -230.0 * 4.0 * u * (1.0 - u))
			Look.rabbit(self, at, _r_side, R_SIZE, 0.18, 0.9 * (1.0 - 2.0 * u), _r_side * (u - 0.5) * 0.7)
		R_OFF:
			var at2 := _r_at + Vector2(_r_side * 260.0 * u, -(1500.0 * u - 260.0 * u * u))
			Look.rabbit(self, at2, _r_side, R_SIZE, 0.26 * minf(u * 6.0, 1.0), 0.9, _r_side * -0.18)


# --- node ----------------------------------------------------------------------------------------------------------------

var _shown: bool = false


func tick(dt: float) -> void:
	var on := busy()
	if on or _shown:
		queue_redraw()
	_shown = on
	if not on or dt <= 0.0:
		return
	if _n > 0:
		_tick_cards(dt)
	if _bn > 0:
		_tick_birds(dt)
	_tick_rabbit(dt)


func _draw() -> void:
	if _r_phase != R_NONE:
		_draw_rabbit()
	if _n > 0 and draw_card.is_valid():
		for i in CAP:
			if _live[i] != 0:
				draw_card.call(self, i, seen(i))
	if _bn > 0:
		var head: Vector2 = head_at.call() if head_at.is_valid() else Vector2.INF
		for i in BIRDS:
			if _b_live[i] == 0 or _b_t[i] < 0.0:
				continue
			var u := clampf(_b_t[i] / BIRD_T, 0.0, 1.0)
			var at := _bird_at(i, u)
			var off := at - head
			if off.length_squared() < FACE_R * FACE_R:      # (only the drawing: the flight itself is as it was)
				at = head + (off.normalized() if off != Vector2.ZERO else Vector2.UP) * FACE_R
			var d := (_bird_at(i, minf(u + 0.02, 1.0)) - _bird_at(i, maxf(u - 0.02, 0.0))).normalized()
			# it beats its wings on the way up and folds them for the dive
			var flap := sin(_b_t[i] * 52.0 + float(i)) if u < 0.62 else lerpf(0.2, 0.9, (u - 0.62) / 0.38)
			Look.bird(self, at, d if d != Vector2.ZERO else Vector2.UP, 0.75 + 0.35 * minf(u * 3.0, 1.0), flap)
