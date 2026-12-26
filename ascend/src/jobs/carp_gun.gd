extends Node2D
## 목수 — the nail launcher while it stands. One node each, added with world.add_extra() (the world ticks it and
## frees it on clear_all(); the job then simply has none). Load with preload, no class_name.
##
## It puts itself together on its own clock: the parts drop, and with each of the three blows (T) one of them
## jumps into place. So it gets finished even when the man with the hammer is knocked away from it. Then it
## stands for `left` seconds and asks to shoot every `every` seconds. The hopper is its clock: full of nails =
## it has long to go, empty = it falls apart. In its last second it wobbles.
##
##   on_blow   func(i: int, me: Node2D) -> void       blow 0 / 1 / 2 has landed (2 = it stands and works)
##   on_shoot  func(me: Node2D) -> bool               false = nobody there, it asks again soon
##   on_end    func(me: Node2D) -> void               its time is up (not when it is taken down with fold_up())

const Look := preload("res://src/jobs/carp_look.gd")
const T: Array[float] = [0.15, 0.30, 0.50]
const FOLD_T := 0.46
const WOBBLE := 1.0
const RETRY := 0.08
const HUB := Vector2(0.0, -35.0)
const BLOW_Y: Array[float] = [-34.0, -72.0, -72.0]      # what the three blows land on
const FEET: Array[Vector2] = [Vector2(4.0, -5.0), Vector2(-21.0, 1.0), Vector2(20.0, 2.0)]

var dead: bool = false
var on_blow: Callable = Callable()
var on_shoot: Callable = Callable()
var on_end: Callable = Callable()

var full: float = 9.0                 # what counts as a full hopper
var left: float = 9.0
var added: float = 0.0                # seconds the trait has given it so far
var every: float = 0.5
var hurry_until: float = -1.0
var hurry: float = 1.3
var shots: int = 0
var face: Vector2 = Vector2.RIGHT     # where the barrel points
var want: Vector2 = Vector2.RIGHT     # ... and where it is turning to
var size: float = 1.0
var by_itself: bool = false           # no carpenter: a hammer in the air does the blows
var side: float = 1.0                 # which way from the one who builds it

var _b: float = 0.0                   # seconds since the first part fell
var _blow: int = 0
var _cool: float = 0.0
var _kick: float = 0.0                # 1 → 0 after a shot
var _pop: float = 0.0                 # 1 → 0 after a blow or a mend
var _fold: float = -1.0
var _show: float = 0.0                # the level the hopper is drawn with


func stands() -> bool:
	return _blow >= 3 and _fold < 0.0 and not dead


## It is on the floor and counts as his (being built or working).
func alive() -> bool:
	return _fold < 0.0 and not dead


func skip_building() -> void:
	_b = 9.0
	_blow = 3


## Another `sec` seconds, `most` in all.
func mend(sec: float, most: float) -> float:
	var got := minf(sec, most - added)
	_pop = 1.0
	if got <= 0.0:
		return 0.0
	added += got
	left += got
	return got


func fold_up() -> void:
	if _fold < 0.0:
		_fold = 0.0


## Where a nail leaves it, from the ground under it.
func muzzle() -> Vector2:
	return (Look.PIVOT + _lie() * Look.MUZZLE) * size


func tick(dt: float) -> void:
	if dead:
		return
	queue_redraw()
	_kick = maxf(0.0, _kick - dt / 0.13)
	_pop = maxf(0.0, _pop - dt / 0.2)
	if _fold >= 0.0:
		_fold += dt
		if _fold >= FOLD_T:
			dead = true
		return
	_b += dt
	if _blow < 3:
		if _b >= T[_blow]:
			_blow += 1
			_pop = 1.0
			if on_blow.is_valid():
				on_blow.call(_blow - 1, self)
		_show = 0.0
		return
	var goal := clampf(left / full, 0.0, 1.0)
	_show += (goal - _show) * (1.0 - exp(-dt * 14.0))
	face = face.slerp(want, 1.0 - exp(-dt * 22.0)) if face.dot(want) > -0.98 else want
	left -= dt
	if left <= 0.0:
		_fold = 0.0
		if on_end.is_valid():
			on_end.call(self)
		return
	_cool -= dt * (hurry if G.t < hurry_until else 1.0)
	if _cool <= 0.0 and on_shoot.is_valid():
		if bool(on_shoot.call(self)):
			_cool += every
			_kick = 1.0
			shots += 1
		else:
			_cool = RETRY


# ======== LOOK ========

## The barrel on the screen: up and down on the floor is near and far, so it is seen shorter there.
func _lie() -> Vector2:
	return Vector2(face.x, face.y * 0.66)


func _draw() -> void:
	if dead:
		return
	var sq := _pop * _pop * 0.16 * (1.0 if _blow >= 3 else 0.7)
	var tilt := 0.0
	if stands() and left < WOBBLE:
		var k := 1.0 - left / WOBBLE
		tilt = sin(_b * 44.0) * (0.03 + 0.10 * k)
	elif stands():
		tilt = -face.x * _kick * 0.05
	var lw := Look.LINE * size
	var bx := Vector2(cos(tilt), sin(tilt)) * size * (1.0 + sq)
	var by := Vector2(-sin(tilt), cos(tilt)) * size * (1.0 - sq)
	var shrink := 1.0
	if _fold >= 0.0:
		shrink = 1.0 - smoothstep(FOLD_T * 0.66, FOLD_T, _fold)
		lw *= maxf(shrink, 0.4)
	_legs(bx, by, shrink)
	var up := _lie().y < -0.12
	if up:
		_barrel(bx, by, shrink, lw)
	_hopper(bx, by, shrink, lw)
	if not up:
		_barrel(bx, by, shrink, lw)
	if by_itself and _fold < 0.0 and _b < T[2] + 0.12:
		_hammer()


func _legs(bx: Vector2, by: Vector2, shrink: float) -> void:
	var drop := 1.0 - clampf(_b / 0.075, 0.0, 1.0)
	var open := 0.0 if _blow < 1 else Mx.ease(Mx.E.OUT_BACK, clampf((_b - T[0]) / 0.11, 0.0, 1.0))
	var hub := Vector2(0.0, lerpf(-40.0, HUB.y, open) - 64.0 * drop * drop)
	var wide := lerpf(0.16, 1.0, open)
	var down := -64.0 * drop * drop
	if _fold >= 0.0:
		var u := clampf(_fold / 0.15, 0.0, 1.0)
		hub.y = lerpf(HUB.y, -3.0, u * u)
		wide = lerpf(1.0, 1.5, u)
	for i in 3:
		var foot := Vector2(FEET[i].x * wide, FEET[i].y * open + down)
		Look.leg(self, Vector2.ZERO, bx, by, hub, hub.lerp(foot, shrink), (4.0 if i == 0 else 5.0) * size)


## A part on its way: it lies at `rest`, and jumps from there to `to` between two blows.
func _jump(rest: Vector2, to: Vector2, t0: float, t1: float, apex: float) -> Vector2:
	if _b < t0:
		var d := 1.0 - clampf((_b - 0.03) / 0.09, 0.0, 1.0)
		return rest + Vector2(0.0, -70.0 * d * d)
	var u := clampf((_b - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)
	return rest.lerp(to, u) + Vector2(0.0, -apex * 4.0 * u * (1.0 - u))


func _hopper(bx: Vector2, by: Vector2, shrink: float, lw: float) -> void:
	var to := Vector2(0.0, Look.PIVOT.y - 5.0)
	var at := to
	var turn := 0.0
	if _fold >= 0.0:
		var u := clampf(_fold / 0.24, 0.0, 1.0)
		at = to.lerp(Vector2(-27.0, -6.0), u) + Vector2(0.0, -26.0 * 4.0 * u * (1.0 - u) * 0.6)
		turn = -1.75 * u
	elif _blow < 2:
		at = _jump(Vector2(-25.0, -7.0), to, T[0], T[1], 26.0)
		turn = -1.6 * (1.0 - clampf((_b - T[0]) / (T[1] - T[0] - 0.02), 0.0, 1.0))
	else:
		at.y -= 3.0 * _kick
	var o := bx * at.x + by * at.y
	var c := cos(turn) * shrink
	var s := sin(turn) * shrink
	Look.hopper(self, o, bx * c + by * s, by * c - bx * s, _show if _fold < 0.0 else 0.0, lw)


func _barrel(bx: Vector2, by: Vector2, shrink: float, lw: float) -> void:
	var v := _lie()
	var at := Look.PIVOT
	var turn := 0.0
	if _fold >= 0.0:
		var u := clampf(_fold / 0.2, 0.0, 1.0)
		at = at.lerp(Vector2(22.0, -6.0), u) + Vector2(0.0, -16.0 * 4.0 * u * (1.0 - u))
		v = v.lerp(Vector2(0.98, 0.1), u)
	elif _blow < 3:
		at = _jump(Vector2(18.0, -6.0), at, T[1], T[2], 40.0)
		var u2 := clampf((_b - T[1]) / (T[2] - T[1]), 0.0, 1.0)
		v = Vector2(0.98, 0.1).lerp(v, u2)
		turn = TAU * u2 * (1.0 if side >= 0.0 else -1.0)
	else:
		at -= v * 8.0 * _kick
	var o := bx * at.x + by * at.y
	var ax := (bx * v.x + by * v.y) * shrink
	var nr := Vector2(-ax.y, ax.x).normalized() * size * shrink
	if turn != 0.0:
		ax = ax.rotated(turn)
		nr = nr.rotated(turn)
	Look.barrel(self, o, ax, nr, lw)


## The hammer that does it alone (on another job): over the launcher, down on it three times. It comes from the far
## side, clear of the one who has called it.
func _hammer() -> void:
	var i := mini(_blow, 2)
	var t1 := T[i]
	var u := clampf((_b - (t1 - 0.06)) / 0.06, 0.0, 1.0)
	var hit := u * u
	if _b >= T[2]:
		hit = 1.0
	elif i > 0 and _b < T[i - 1] + 0.04:
		hit = 1.0 - (_b - T[i - 1]) / 0.04
		i -= 1
	var ang := lerpf(deg_to_rad(212.0), deg_to_rad(88.0), hit)
	var d := Vector2(-sin(ang) * side, cos(ang))
	var e := Vector2(cos(ang) * side, sin(ang))
	Look.hammer(self, Vector2(Look.HEAD * side, BLOW_Y[i] - Look.FACE * 1.1) * size, d, e, 1.1 * size, false)
