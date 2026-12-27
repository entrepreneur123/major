extends Node2D
## 조련사 — the dog at his side. One node per dog, added with world.add_extra() (the world ticks it and frees it
## on clear_all(); the job makes a new one when it is gone). Nothing can hit it and it is in nobody's way: it
## is not an enemy and not a body, only a drawing with teeth. Load with preload — no class_name.
##
## It asks `goal_fn` whom to run at, stands before that one and bites every `every` seconds: a short leap, the
## teeth land in its middle, it springs back. With nobody to bite it comes back to him, trots along, and sits
## down when he stands.
##
##   goal_fn  func(me: Node2D) -> Enemy                     null = back to him
##   on_bite  func(e: Enemy, hard: bool, me: Node2D) -> void   hard = the leap of guard()
##   on_jump  func(me: Node2D) -> void                        it pushes off for a leap (looks only)

const Look := preload("res://src/jobs/tamer_look.gd")

enum M { HOME, HUNT, LEAP, HANG }

const SPEED := 470.0
const LEAP_IN := 0.12              # seconds from the start of the leap until the teeth land ...
const LEAP_OUT := 0.16             # ... and back onto its feet
const GAP := 36.0                  # px its middle stands off a body's edge: its nose is there
const TEETH := 24.0                # ... and off the middle of the body when they are in it
const SPOTS: Array[Vector2] = [Vector2(-36.0, 3.0), Vector2(-74.0, -8.0)]      # its place beside him (he faces right)

var dead: bool = false
var goal_fn: Callable = Callable()
var on_bite: Callable = Callable()
var on_jump: Callable = Callable()
var idx: int = 0                   # 0 = his dog, 1 = the second one
var breed: int = 0                 # which of Look.BREED it is (his own is the same one for the whole run)
var every: float = 0.8
var size: float = 1.0

var mode: int = M.HOME
var goal: Enemy = null
var face: float = 1.0
var wait: float = 0.0              # seconds until it may leap again

var _ph: float = 0.0
var _go: bool = false              # on its way to his side
var _still: float = 0.0
var _t: float = 0.0
var _in: float = LEAP_IN
var _from: Vector2 = Vector2.ZERO
var _land: Vector2 = Vector2.ZERO
var _hard: bool = false
var _bitten: bool = false
var _hang: float = 0.0
var _ps := PackedFloat32Array()
var _want := PackedFloat32Array()
# what hangs on it comes after it, on loose springs: the tips of ears and tail; and its body gives when it lands (looks only)
var _ear := Vector2.ZERO           # where the tip is (degrees), how fast it goes
var _tail := Vector2.ZERO
var _high: float = 0.0             # how high its head was a moment ago
var _give := Vector2.ZERO          # how flat it is pressed, x its height; how fast that changes
var _side: float = 0.0             # which way it is drawn: it turns round, it does not jump over (0 = not drawn yet)


func _init() -> void:
	_ps.resize(Look.D_N)
	_want.resize(Look.D_N)
	Look.dog_copy(_ps, Look.D_SIT)


func at_side(p: Player) -> Vector2:
	var s := SPOTS[idx]
	return Mx.clamp_to_rect(p.position + Vector2(s.x * float(p.facing), s.y), Cfg.ARENA, 14.0)


## At his side and sitting.
func sits() -> bool:
	return mode == M.HOME and _still > 0.35


## It drops what it does and leaps at `e`, from wherever it is.
func guard(e: Enemy) -> void:
	goal = e
	_leap(e, true)


## It holds on to the one it has just bitten.
func hang(sec: float) -> void:
	_hang = sec


func tick(dt: float) -> void:
	if dead or dt <= 0.0:
		return
	queue_redraw()
	wait = maxf(0.0, wait - dt)
	z_index = 0 if mode == M.HOME else 1        # at somebody's throat it is seen in front of him
	match mode:
		M.LEAP:
			_tick_leap(dt)
		M.HANG:
			_tick_hang(dt)
		_:
			_tick_feet(dt)
	_tick_loose(minf(dt, 0.034))


func _tick_loose(dt: float) -> void:
	if dt <= 0.0:
		return                             # (the world stands still)
	var ear := _ps[Look.D_EAR]
	var tail := _ps[Look.D_TAIL]
	var high := _ps[Look.D_LIFT] - _ps[Look.D_SY] - _ps[Look.D_NY]
	if _side == 0.0:
		_side = face
		_ear.x = ear
		_tail.x = tail
		_high = high
	# falling, the air gets under the ears
	var air := clampf((_high - high) / dt * 0.16, -14.0, 56.0)
	_high = high
	_ear.y += ((ear + air - _ear.x) * 300.0 - _ear.y * 15.0) * dt
	_ear.x += _ear.y * dt
	_tail.y += ((tail - _tail.x) * 340.0 - _tail.y * 14.0) * dt
	_tail.x += _tail.y * dt
	_ps[Look.D_EAR2] = clampf(_ear.x - ear, -70.0, 70.0)
	_ps[Look.D_TAIL2] = clampf(_tail.x - tail, -60.0, 60.0)
	_give.y += (-_give.x * 620.0 - _give.y * 24.0) * dt
	_give.x = clampf(_give.x + _give.y * dt, -0.2, 0.24)
	_side = move_toward(_side, face, dt * 21.0)
	if absf(_side) < 0.3:
		_side = 0.3 * face


func _tick_feet(dt: float) -> void:
	var p := G.player
	goal = goal_fn.call(self) if goal_fn.is_valid() else null
	var was := position
	var amp := 0.0
	if goal != null:
		mode = M.HUNT
		_go = true
		_still = 0.0
		var off := position - goal.position
		if off.length_squared() < 4.0:
			off = Vector2(-face, 0.0)
		# it comes from the side: straight above or below, a body would hide it
		off.y *= 0.45
		var to := Mx.clamp_to_rect(goal.position + off.normalized() * (goal.radius + GAP), Cfg.ARENA, 14.0)
		_walk(to, dt)
		if absf(goal.position.x - position.x) > 5.0:
			face = signf(goal.position.x - position.x)
		if wait <= 0.0 and position.distance_to(goal.position) <= goal.radius + GAP + 12.0:
			_leap(goal, false)
			return
		amp = _amp(was, dt)
		if amp < 0.15:
			# waiting for the next bite: low on its elbows, the tail going
			Look.dog_copy(_want, Look.D_CROUCH)
			_want[Look.D_TAIL] += sin(G.t * 24.0) * 14.0
			_want[Look.D_HX] += sin(G.t * 24.0) * 1.2
	elif p != null:
		mode = M.HOME
		var spot := at_side(p)
		var d := position.distance_to(spot)
		if d > (24.0 if _go else 46.0):
			_go = true
		elif d < 7.0:
			_go = false
		if _go:
			_walk(spot, dt)
		amp = _amp(was, dt)
		if amp > 0.15:
			if absf(position.x - was.x) > 0.4:
				face = signf(position.x - was.x)
			_still = 0.0
		else:
			_still += dt
			if _still > 0.12:
				face = float(p.facing)
			if _still > 0.35:
				Look.dog_sit(_want, G.t + float(idx) * 1.7)
			else:
				Look.dog_copy(_want, Look.D_STAND)
				_want[Look.D_TAIL] += sin(G.t * 16.0) * 12.0
	if amp >= 0.15:
		_ph += was.distance_to(position) * 0.105 * Look.BREED[breed][Look.B_BEAT]
		Look.dog_run(_want, _ph, amp, breed)
		_mix(1.0 - exp(-dt * 40.0))
	else:
		_mix(1.0 - exp(-dt * 16.0))


func _amp(was: Vector2, dt: float) -> float:
	return clampf(was.distance_to(position) / dt / (SPEED * 0.7), 0.0, 1.0)


func _walk(to: Vector2, dt: float) -> void:
	var v := to - position
	var d := v.length()
	if d < 0.5:
		return
	# beside him it keeps his pace instead of stopping and starting
	var sp := SPEED * (1.0 if d > 60.0 else lerpf(0.45, 1.0, d / 60.0))
	position += v / d * minf(sp * dt, d)


func _leap(e: Enemy, hard: bool) -> void:
	mode = M.LEAP
	goal = e
	_t = 0.0
	_hard = hard
	_bitten = false
	_from = position
	_in = LEAP_IN if not hard else clampf(position.distance_to(e.position) / 1150.0, 0.12, 0.26)
	_land = _from
	_hang = 0.0
	if on_jump.is_valid():
		on_jump.call(self)


func _tick_leap(dt: float) -> void:
	_t += dt
	if not _bitten:
		var ok := is_instance_valid(goal) and not goal.dead and goal.targetable
		if ok:
			var off := _from - goal.position
			off = off.normalized() if off.length_squared() > 1.0 else Vector2(-face, 0.0)
			_land = goal.position + Vector2(off.x * (TEETH + goal.radius * 0.4), off.y * goal.radius * 0.6)
			if absf(goal.position.x - _from.x) > 4.0:
				face = signf(goal.position.x - _from.x)
		var u := clampf(_t / _in, 0.0, 1.0)
		position = _from.lerp(_land, u * u * (3.0 - 2.0 * u))
		Look.dog_copy(_want, Look.D_LEAP)
		_want[Look.D_LIFT] = lerpf(2.0, Look.D_LEAP[Look.D_LIFT], sin(u * PI * 0.62)) * (1.7 if _hard else 1.0)
		_mix(1.0 - exp(-dt * 55.0))
		if u >= 1.0:
			_bitten = true
			_t = 0.0
			_from = position
			_give.y -= 5.0                     # it runs into him with all it weighs
			Look.dog_copy(_ps, Look.D_BITE)
			if ok:
				var e := goal
				wait = maxf(0.0, every - LEAP_IN)
				if on_bite.is_valid():
					on_bite.call(e, _hard, self)
				if _hang > 0.0 and is_instance_valid(e) and not e.dead:
					mode = M.HANG
		return
	# off again, half a body back
	var v := clampf(_t / LEAP_OUT, 0.0, 1.0)
	position = Mx.clamp_to_rect(_from + Vector2(-face * 20.0 * (1.0 - (1.0 - v) * (1.0 - v)), 0.0), Cfg.ARENA, 14.0)
	Look.dog_blend(_want, Look.D_BITE, Look.D_STAND, v)
	_want[Look.D_LIFT] = 12.0 * (1.0 - v * v)
	_mix(1.0 - exp(-dt * 45.0))
	if v >= 1.0:
		mode = M.HUNT
		_give.y += 7.0


## Its teeth in the enemy: it tugs from side to side.
func _tick_hang(dt: float) -> void:
	_hang -= dt
	if _hang <= 0.0 or not is_instance_valid(goal) or goal.dead:
		mode = M.LEAP
		_t = 0.0
		_from = position
		_bitten = true
		return
	position = goal.position + Vector2(-face * (TEETH + goal.radius * 0.4), 1.0)
	Look.dog_copy(_want, Look.D_BITE)
	var s := sin(G.t * 34.0)
	_want[Look.D_LIFT] = 4.0
	_want[Look.D_NR] += 13.0 * s
	_want[Look.D_HX] -= 3.0 + 2.6 * s
	_want[Look.D_TAIL] += 26.0 * s
	_mix(1.0 - exp(-dt * 60.0))


func _mix(k: float) -> void:
	Look.dog_blend(_ps, _ps, _want, k)


## What it looks like about it: grim with its teeth in somebody, else good-natured.
func _mood() -> int:
	if mode == M.LEAP or mode == M.HANG:
		return Look.FIERCE
	return Look.sit_mood(G.t + float(idx) * 1.7) if sits() else Look.CALM


func _draw() -> void:
	if dead:
		return
	Look.dog(self, _ps, Vector2.ZERO, Vector2(size * _side * (1.0 + 0.6 * _give.x), 0.0), Vector2(0.0, size * (1.0 - _give.x)), breed, Look.COAT[breed], _mood())
