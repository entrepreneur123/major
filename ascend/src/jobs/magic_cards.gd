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
## Which breed it is, which colours, and how it moves is only to be seen: _act_rabbit().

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
const F_SEVEN := 16                  # the second of 일곱 번째 카드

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
var _b_who: Array[StringName] = []   # the card it is due to (Tally.scope)
var _b_tgt := PackedInt64Array()
var _b_kind := PackedInt32Array()
var _b_col := PackedColorArray()
var _b_roll := PackedFloat32Array()  # 1 = flies to the right, -1 = to the left, between = it is rolling over
var bird_col: Color = Pal.MAGIC      # the one that has just struck (read it in on_bird)
static var _bird_was: int = 0        # (static: the node goes with every round)

enum { R_NONE, R_OUT, R_FALL, R_SIT, R_LEAP, R_OFF }
const R_LEN: Array[float] = [0.0, 0.17, 0.20, 0.30, 0.34, 0.30]
var _r_phase: int = R_NONE
var _r_t: float = 0.0
var _r_hat: Vector2 = Vector2.ZERO
var _r_from: Vector2 = Vector2.ZERO
var _r_at: Vector2 = Vector2.ZERO
var _r_side: float = 1.0
var _r_left: int = 0
var _r_mult: float = 1.0
var _r_pick: Callable = Callable()
# how it looks (_act_rabbit)
const SEAT := 60.0                   # from the middle of its body to the floor
const EAR_X: Array[float] = [-17.0, 17.0]
## Where the head sits on each body (Look.B_*), and how far it is turned against it.
const HEAD_AT: Array[Vector2] = [Vector2(0.0, -140.0), Vector2(1.0, -130.0), Vector2(0.0, -110.0), Vector2(0.0, -118.0), Vector2(0.0, -58.0),
	Vector2(1.0, -108.0), Vector2(50.0, -82.0), Vector2(66.0, -94.0), Vector2(3.0, -116.0)]
const HEAD_TILT: Array[float] = [0.0, -0.05, 0.0, 0.05, 0.0, 0.0, -0.06, 0.28, -0.12]
static var _breed_was: int = -1
var _l_breed: int = 0
var _l_col: Color = Pal.MAGIC
var _l_mood: int = 0                 # what it does while it sits there
var _l_body: int = 0
var _l_face: int = 0
var _l_fside: float = 1.0            # where its face is turned
var _l_from: Vector2 = Vector2.ZERO  # the middle of its body when this phase began
var _l_c: Vector2 = Vector2.ZERO     # ... and now
var _l_s: float = 1.0
var _l_sx: float = 1.0
var _l_sy: float = 1.0
var _l_roll: float = 0.0
var _l_tilt: float = 0.0             # of its head
var _l_head: Vector2 = Vector2.ZERO  # where the head sits: it comes after the body
var _l_head_v: Vector2 = Vector2.ZERO
var _l_nod: Vector2 = Vector2.INF    # the head on the screen, the tick before, and its speed
var _l_v: Vector2 = Vector2.ZERO
var _l_ear := PackedFloat32Array([0.0, 0.0])      # the angle of its tips, 0 = up
var _l_ear_v := PackedFloat32Array([0.0, 0.0])
var _l_lift: float = 0.0             # its hat, over its head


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
	_b_who.resize(BIRDS)
	_b_tgt.resize(BIRDS)
	_b_kind.resize(BIRDS)
	_b_col.resize(BIRDS)
	_b_roll.resize(BIRDS)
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
func send_bird(from: Vector2, lift: Vector2, target: Enemy, m: float, wait: float, who: StringName = &"") -> void:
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
		_bird_was = (_bird_was + 1) % Look.BIRDS         # one after the other: a flock is always a mixed one
		_b_kind[i] = _bird_was
		_b_col[i] = Look.BIRD_COL[_bird_was * Look.BIRD_COATS + G.rng_fx.randi() % Look.BIRD_COATS]
		_b_roll[i] = 1.0 if target.position.x >= from.x else -1.0
		_b_who[i] = who
		_bn += 1
		return


func _bird_at(i: int, u: float) -> Vector2:
	var a := _b_from[i]
	var d := _b_to[i] + CHEST
	var b := a + _b_lift[i]
	var c := d + Vector2((a.x - d.x) * 0.22, -200.0)
	var w := 1.0 - u
	return a * (w * w * w) + b * (3.0 * w * w * u) + c * (3.0 * w * u * u) + d * (u * u * u)


## The way it flies there.
func _bird_dir(i: int, u: float) -> Vector2:
	var d := _bird_at(i, minf(u + 0.02, 1.0)) - _bird_at(i, maxf(u - 0.02, 0.0))
	return d.normalized() if d != Vector2.ZERO else Vector2.UP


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
			var side := _bird_dir(i, _b_t[i] / BIRD_T).x
			if absf(side) > 0.1:         # (straight up it stays as it is)
				_b_roll[i] = move_toward(_b_roll[i], signf(side), dt * 18.0)
			continue
		_b_live[i] = 0
		_bn -= 1
		if te != null and on_bird.is_valid():
			bird_col = _b_col[i]
			Tally.scope = _b_who[i]
			on_bird.call(te, _b_mult[i], _b_to[i], (_bird_at(i, 1.0) - _bird_at(i, 0.94)).normalized())
			Tally.scope = &""


# --- the rabbit --------------------------------------------------------------------------------------------------------

func send_rabbit(from: Vector2, pick: Callable, m: float, jumps: int) -> void:
	_r_hat = from
	_r_pick = pick
	_r_mult = m
	_r_left = jumps
	_r_at = pick.call(G.player.position)
	_r_side = 1.0 if _r_at.x >= from.x else -1.0
	# another one than last time, in one of its coats
	_l_breed = G.rng_fx.randi() % Look.BREEDS if _breed_was < 0 else (_breed_was + 1 + G.rng_fx.randi() % (Look.BREEDS - 1)) % Look.BREEDS
	_breed_was = _l_breed
	_l_col = Look.BREED_COL[_l_breed * Look.COATS + G.rng_fx.randi() % Look.COATS]
	_l_c = from + Vector2(0.0, -20.0)
	_l_roll = 0.0
	_l_head = HEAD_AT[Look.B_UP]
	_l_head_v = Vector2.ZERO
	_l_nod = Vector2.INF
	_l_v = Vector2.ZERO
	_l_lift = 0.0
	_r_go(R_OUT)
	_act_rabbit(0.0)


## What its next landing is worth (called from on_land).
func next_mult(m: float) -> void:
	_r_mult = m


func _r_go(phase: int) -> void:
	_r_phase = phase
	_r_t = 0.0
	_l_from = _l_c
	if phase == R_SIT:
		_l_mood = G.rng_fx.randi() % 3
		_l_head = HEAD_AT[Look.B_SPLAT] + Vector2(0.0, -8.0)      # (the world stands still on this one: the head is down too)
		_l_head_v = Vector2(0.0, 500.0)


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


## How it moves. Every phase goes on from where the one before it left its body; a drawing changes where it is
## fastest and as tall as the one before it; the head comes after the body, and the ears after the head.
func _act_rabbit(dt: float) -> void:
	var u := clampf(_r_t / R_LEN[_r_phase], 0.0, 1.0)
	var t := _r_t
	var roll := 0.0
	var lop := _l_breed == Look.LOP
	_l_fside = _r_side
	match _r_phase:
		R_OUT:
			# one bow with the fall: small out of the hat, over the top, and it comes nearer all the way
			var top := Vector2(lerpf(_l_from.x, _r_at.x, R_LEN[R_OUT] / (R_LEN[R_OUT] + R_LEN[R_FALL])), minf(_r_at.y - 520.0, _l_from.y - 330.0))
			_l_c = Vector2(lerpf(_l_from.x, top.x, u), lerpf(_l_from.y, top.y, u * (2.0 - u)))
			_l_s = lerpf(0.30, 0.86, u * sqrt(u))
			_l_sy = 1.30 - 0.30 * u
			_l_sx = 0.84 + 0.16 * u
			_l_body = Look.B_UP if u < 0.55 else Look.B_OPEN
			_l_face = Look.H_GLAD if u < 0.75 else Look.H_SCREAM
			roll = clampf((top.x - _l_from.x) / 500.0, -0.7, 0.7) * (1.0 - u)
		R_FALL:
			_l_c = Vector2(lerpf(_l_from.x, _r_at.x, u), lerpf(_l_from.y, _r_at.y - SEAT, u * u))
			_l_s = lerpf(0.86, 1.0, u)
			_l_sy = 1.0 + 0.20 * u
			_l_sx = 1.0 - 0.10 * u
			_l_body = Look.B_FALL if u < 0.6 else Look.B_DROP
			_l_face = Look.H_SCREAM
			_l_lift = 30.0 * u
		R_SIT:
			_l_c = _r_at + Vector2(0.0, -SEAT)
			_l_s = 1.0
			_l_lift = maxf(_l_lift - dt * 340.0, 0.0)
			if t < 0.07:             # flat (the world stands still on this one), and up out of it, faster and faster
				var k := t / 0.07
				_l_body = Look.B_SPLAT
				_l_sy = 0.70 + 0.62 * k * k
				_l_sx = 1.18 - 0.34 * k * k
			elif t < 0.222:          # it bounces on its seat until it is itself again
				var q := t - 0.07
				_l_body = Look.B_SIT
				_l_sy = 1.0 - 0.36 * exp(-q * 20.0) * cos(q * 44.0)
				_l_sx = 1.0 + (1.0 - _l_sy) * 0.55
				_l_sy *= 1.0 - 0.12 * smoothstep(0.19, 0.222, t)
			else:                    # and down into its knees
				var w := smoothstep(0.222, R_LEN[R_SIT], t)
				_l_body = Look.B_CROUCH
				_l_sy = 1.02 - 0.24 * w
				_l_sx = 0.94 + 0.18 * w
				_l_c.x -= _r_side * 10.0 * w
			if t < 0.09:
				_l_face = Look.H_SPLAT
			elif t < 0.145:
				_l_face = Look.H_GLARE
			elif t < 0.225:
				var late := t > 0.185
				_l_face = Look.H_CHEW if _l_mood == 1 or (_l_mood == 2 and late) else Look.H_ASIDE
				if _l_mood == 0 and late:
					_l_fside = -_r_side
			else:
				_l_face = Look.H_ASIDE
		R_LEAP:
			var to := _r_at + Vector2(0.0, -SEAT)
			_l_c = _l_from.lerp(to, u) + Vector2(0.0, -230.0 * 4.0 * u * (1.0 - u))
			var v := (to - _l_from) / R_LEN[R_LEAP] + Vector2(0.0, -2700.0 * (1.0 - 2.0 * u))
			if u < 0.62:
				_l_body = Look.B_LEAP
				_l_face = Look.H_ASIDE
				roll = clampf(atan2(v.y, absf(v.x) + 260.0), -1.05, 0.5) * _r_side
				_l_sx = 1.0 + 0.16 * minf(u * 8.0, 1.0) * (1.0 - u)
				_l_sy = 1.0 - 0.10 * (1.0 - u)
			else:
				_l_body = Look.B_FALL if u < 0.8 else Look.B_DROP
				_l_face = Look.H_SCREAM
				_l_sy = 0.96 + 0.22 * (u - 0.62) / 0.38
				_l_sx = 1.02 - 0.12 * (u - 0.62) / 0.38
			_l_lift = 30.0 * clampf(u * 2.0 - 1.0, 0.0, 1.0)
		R_OFF:
			# up and out over the top of the screen
			var far := maxf(_l_from.y - Cfg.VIEW.position.y + 190.0, 1000.0)
			_l_c = _l_from + Vector2(_r_side * 260.0 * u, -far * u * (0.72 + 0.28 * u))
			_l_s = 1.0 - 0.16 * u
			_l_body = Look.B_OFF
			_l_face = Look.H_WINK
			_l_fside = -_r_side
			_l_sy = 0.86 + 0.40 * smoothstep(0.0, 0.2, u) - 0.16 * smoothstep(0.2, 0.8, u)
			_l_sx = 1.06 - 0.20 * smoothstep(0.0, 0.2, u) + 0.10 * smoothstep(0.2, 0.8, u)
			roll = 0.16 * _r_side
	# what comes after
	var chase := 1.0 - exp(-dt * 46.0)
	_l_roll = lerpf(_l_roll, roll, chase)
	_l_tilt = lerpf(_l_tilt, HEAD_TILT[_l_body] * _r_side, chase)
	for i in 2:
		_l_head_v += ((HEAD_AT[_l_body] - _l_head) * 1500.0 - _l_head_v * 42.0) * dt * 0.5
		_l_head += _l_head_v * dt * 0.5
	if dt <= 0.0:
		_l_ear[0] = -2.2
		_l_ear[1] = 2.2
		return
	# the ears: they stream behind the way it goes, and what stops its head swings them on
	var at := _head_at()
	var was := _l_v
	if _l_nod != Vector2.INF:
		_l_v = (at - _l_nod) / dt
	_l_nod = at
	var jerk := was - _l_v
	var wind := atan2(-_l_v.x, _l_v.y)
	var pull := clampf(_l_v.length() / 2200.0, 0.0, 0.92)
	for i in 2:
		var out := -1.0 if i == 0 else 1.0
		var aim := _ear_rest(i, lop)
		aim += wrapf(wind + 0.13 * out - aim, -PI, PI) * pull
		var a := _l_ear[i]
		_l_ear_v[i] += clampf((jerk.x * cos(a) + jerk.y * sin(a)) / 46.0, -26.0, 26.0)
		for k in 2:
			_l_ear_v[i] += (wrapf(aim - a, -PI, PI) * 900.0 - _l_ear_v[i] * 21.0) * dt * 0.5
			a += _l_ear_v[i] * dt * 0.5
		if lop and _l_body != Look.B_LEAP and _l_body != Look.B_CROUCH:
			var tilt := _l_roll * 0.6 + _l_tilt
			var open := wrapf(a - tilt, -PI, PI) * out
			if open > 2.5 or open < -0.5:   # they lie against its cheeks, never across its eyes
				a = tilt + 2.5 * out
				_l_ear_v[i] *= -0.3
		_l_ear[i] = wrapf(a, -PI, PI)


## How its ears stand when nothing pulls at them (they lie back while its whole body is turned aside).
func _ear_rest(i: int, lop: bool) -> float:
	var out := -1.0 if i == 0 else 1.0
	var tilt := _l_roll * 0.6 + _l_tilt
	if lop:
		return tilt + 2.36 * out
	if _l_body == Look.B_CROUCH or _l_body == Look.B_LEAP:
		return tilt + 0.14 * out - 0.75 * _r_side
	return tilt + 0.22 * out


func _axis(x: float, y: float, turn: float) -> Vector2:
	return Vector2(x, y).rotated(turn) * _l_s


## The middle of its head on the screen.
func _head_at() -> Vector2:
	return _l_c + _axis(_r_side * _l_sx * _l_head.x, SEAT + _l_sy * _l_head.y, _l_roll)


func _draw_rabbit() -> void:
	var feet := _l_c + _axis(0.0, SEAT, _l_roll)
	var h := _head_at()
	var tilt := _l_roll * 0.6 + _l_tilt
	var hy := 1.0 + (_l_sy - 1.0) * 0.35
	var hx := _axis(1.0, 0.0, tilt) * (2.0 - hy)
	var hd := _axis(0.0, 1.0, tilt) * hy
	var lop := _l_breed == Look.LOP
	var aside := _l_body == Look.B_CROUCH or _l_body == Look.B_LEAP
	var over := aside or _l_body == Look.B_OFF       # they lie on its back
	if not over and not lop:
		_draw_ears(h, hx, hd, 0, 2)
	Brush.stamp(self, Look.A_BODY, _l_body, Look.BREED_BODY[_l_breed], feet, _axis(_r_side * _l_sx * 100.0, 0.0, _l_roll), _axis(0.0, _l_sy * 100.0, _l_roll), _l_col)
	if over and not lop:
		_draw_ears(h, hx, hd, 0, 2)
	elif aside:                          # the one on the far side of its head
		_draw_ears(h, hx, hd, 1 if _r_side > 0.0 else 0, 2 if _r_side > 0.0 else 1)
	if _l_breed == Look.VAIN and _l_body != Look.B_OFF:
		Brush.stamp(self, Look.A_WEAR, 1, 0, h + hd * 35.0, hx * 100.0, hd * 100.0, _l_col)
	Brush.stamp(self, Look.A_HEAD, _l_face, Look.BREED_HEAD[_l_breed], h, hx * (100.0 * _l_fside), hd * 100.0, _l_col)
	if lop:
		if aside:
			_draw_ears(h, hx, hd, 0 if _r_side > 0.0 else 1, 1 if _r_side > 0.0 else 2)
		else:
			_draw_ears(h, hx, hd, 0, 2)
	if _l_breed == Look.VAIN:
		Brush.stamp(self, Look.A_WEAR, 0, 0, h - hd * (29.0 + _l_lift) + hx * (2.0 * _r_side), (hx + hd * 0.12) * 100.0, (hd - hx * 0.12) * 100.0, _l_col)


## The ears from `a` up to `b` (0 = the left one, 1 = the right one).
func _draw_ears(h: Vector2, hx: Vector2, hd: Vector2, a: int, b: int) -> void:
	var lop := _l_breed == Look.LOP
	for i in range(a, b):
		var root := h + (hx * (EAR_X[i] * 2.0) - hd * 15.0 if lop else hx * EAR_X[i] - hd * 20.0)
		Look.ear(self, Look.BREED_EARS[_l_breed * 2 + i], root, _ear_rest(i, lop), _l_ear[i], _l_s, _l_col)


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
	if _r_phase != R_NONE:
		_act_rabbit(dt)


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
			# it beats its wings on the way up, tips over on one wing and folds them for the dive
			var tip := 1.0 - 0.45 * sin(clampf((u - 0.50) / 0.24, 0.0, 1.0) * PI)
			Look.bird(self, _b_kind[i], _b_col[i], at, _bird_dir(i, u), 0.68 + 0.30 * minf(u * 3.0, 1.0), _b_roll[i] * tip, _b_t[i] + float(i) * 0.037, clampf((u - 0.62) / 0.30, 0.0, 1.0))
