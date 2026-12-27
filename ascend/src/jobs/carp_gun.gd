extends Node2D
## 목수 — the nail launcher while it stands. One node each, added with world.add_extra() (the world ticks it and
## frees it on clear_all(); the job then simply has none). Load with preload, no class_name.
##
## It puts itself together on its own clock: the parts drop, and with each of the three blows (T) one of them
## jumps into place. So it gets finished even when the man with the hammer is knocked away from it. Then it
## stands for `left` seconds and asks to shoot every `every` seconds. The hopper is its clock: full of nails =
## it has long to go, empty = it falls apart. In its last second it wobbles.
##
## Its parts are pictures in his book (gun_*, tools/fx/jobs/carp.py): it is made of what lay about, another thing each time
## (`make`). The feet stay where they stand; what is on them gives and rocks on two springs, that every blow and shot pushes.
##
##   on_blow   func(i: int, me: Node2D) -> void       blow 0 / 1 / 2 has landed (2 = it stands and works)
##   on_shoot  func(me: Node2D) -> bool               false = nobody there, it asks again soon
##   on_end    func(me: Node2D) -> void               its time is up (not when it is taken down with fold_up())

const Look := preload("res://src/jobs/carp_look.gd")
const T: Array[float] = [0.15, 0.30, 0.50]
const FOLD_T := 0.46
const WOBBLE := 1.0
const RETRY := 0.08
const HUB_Y := -35.0
const BLOW_Y: Array[float] = [-34.0, -56.0, -72.0]      # what the three blows land on
const FEET: Array[Vector2] = [Vector2(4.0, -5.0), Vector2(-21.0, 1.0), Vector2(20.0, 2.0)]
const LEG := 42.0                                       # as long as its picture
const SEAT := 10.0                                      # the hopper stands this far over the pin the head turns on
const HEAD_LIES := Vector2(20.0, -10.0)                 # where the parts lie before they are knocked together
const HOPPER_LIES := Vector2(-22.0, -11.0)

static var A_HEAD := Brush.art(&"carp", &"gun_head")
static var A_HOPPER := Brush.art(&"carp", &"gun_hopper")
static var A_LEG := Brush.art(&"carp", &"gun_leg")
static var A_BIT := Brush.art(&"carp", &"gun_bit")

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
var make: int = 0                     # what it is made of: 0 a crate, 1 a bucket, 2 a stove pipe

var _b: float = 0.0                   # seconds since the first part fell
var _blow: int = 0
var _cool: float = 0.0
var _kick: float = 0.0                # 1 → 0 after a shot
var _fold: float = -1.0
var _show: float = 0.0                # the level the hopper is drawn with
var _sq: float = 0.0                  # how far it is pressed down (share of its height), a spring
var _sq_v: float = 0.0
var _rock: float = 0.0                # px its top is thrown aside, a softer one
var _rock_v: float = 0.0
var _over: float = 1.0                # 1 = the head looks right, -1 = left: between them it rolls over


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
	_sq_v += 6.0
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
	_settle(minf(dt, 0.034))
	if _fold >= 0.0:
		_fold += dt
		if _fold >= FOLD_T:
			dead = true
		return
	_b += dt
	if _blow < 3:
		if _b >= T[_blow]:
			_blow += 1
			_sq_v += 7.0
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
			_rock_v -= face.x * 120.0
			_sq_v += 1.6 + 1.6 * absf(face.y)
			shots += 1
		else:
			_cool = RETRY


# ======== LOOK ========

## The barrel on the screen: up and down on the floor is near and far, so it is seen shorter there.
func _lie() -> Vector2:
	return Vector2(face.x, face.y * 0.66)


func _settle(dt: float) -> void:
	_sq_v -= (_sq * 1150.0 + _sq_v * 20.0) * dt
	_sq += _sq_v * dt
	_rock_v -= (_rock * 620.0 + _rock_v * 13.0) * dt
	_rock += _rock_v * dt
	if absf(face.x) > 0.12:                    # (straight up or down it stays the way it was)
		_over = move_toward(_over, signf(face.x), dt / 0.045)


func _draw() -> void:
	if dead:
		return
	if _fold >= 0.0:
		_draw_fold()
		return
	var end := clampf(1.0 - left / WOBBLE, 0.0, 1.0) if stands() else 0.0
	# the whole top on its three feet: it sways the more, the less time it has
	var sway := _rock + end * (3.4 * sin(_b * 29.0) + 2.0 * sin(_b * 47.0))
	var top := Vector2(sway, Look.PIVOT.y * (1.0 - _sq))
	_legs(Vector2(sway * 0.8, HUB_Y * (1.0 - _sq)), end)
	var v := _lie()
	if v.y < -0.12:
		_head(top, v, end)
		_hopper(top, end)
	else:
		_hopper(top, end)
		_head(top, v, end)
	if by_itself and _b < T[2] + 0.12:
		_hammer()


## One picture, `turn` = how far it is turned, `k` its size.
func _part(art: Brush.Art, frame: int, at: Vector2, turn: float, k: float, sq: float = 0.0, over: float = 1.0) -> void:
	var d := Vector2.from_angle(turn) * size * k
	Brush.stamp(self, art, frame, make, at * size, Vector2(d.x * (1.0 + sq), d.y), Vector2(-d.y, d.x * (1.0 - sq)) * over, Pal.CARP)


## How far a part has got from the hands of the one who builds: 0 .. 1, and where that is for one that will lie at `rest`.
func _thrown(rest: Vector2) -> Vector2:
	var u := clampf(_b / 0.085, 0.0, 1.0)
	return Vector2(-side * 48.0, -50.0).lerp(rest, u) + Vector2(0.0, -22.0 * 4.0 * u * (1.0 - u))


## A closed bundle until the first blow, then it stands on three feet, and they stay where they are. At the end they rattle.
func _legs(hub: Vector2, end: float) -> void:
	var down := Vector2.ZERO
	var k := 1.0
	if _b < 0.085:
		down = _thrown(Vector2.ZERO)
		k = lerpf(0.4, 1.0, _b / 0.085)
	var open := 0.0 if _blow < 1 else Mx.ease(Mx.E.OUT_BACK, (_b - T[0]) / 0.11)
	hub.y = lerpf(-41.0 * (1.0 - _sq), hub.y, open)
	for i in 3:
		var foot := Vector2(FEET[i].x * lerpf(0.16, 1.0, open), FEET[i].y * open)
		foot.y -= 3.0 * end * maxf(0.0, sin(_b * 41.0 + 2.1 * float(i)))
		_leg(down + hub * k, down + foot * k, k * (0.8 if i == 0 else 1.0))


func _leg(a: Vector2, b: Vector2, k: float) -> void:
	var d := b - a
	var n := Vector2(-d.y, d.x) / maxf(d.length(), 0.01) * size * k
	if d.x > 0.0:
		n = -n                             # (the heavy side of its line is the lower one, on either side)
	Brush.stamp(self, A_LEG, 0, make, a * size, d * size / LEG, n, Pal.CARP)


## A part on its way from where it lies to its place, between two blows: it comes down on it as the hammer does.
func _jump(rest: Vector2, to: Vector2, t0: float, t1: float, apex: float) -> Vector2:
	if _b < t0:
		return _thrown(rest)
	var u := clampf((_b - t0) / (t1 - t0), 0.0, 1.0)
	return rest.lerp(to, u) + Vector2(0.0, -apex * 4.0 * u * (1.0 - u))


## On top, and last to come. What happens under it, it does a moment later and the other way.
func _hopper(top: Vector2, end: float) -> void:
	var to := top + Vector2(0.0, -SEAT)
	var turn := clampf(_rock_v * -0.0016, -0.22, 0.22) + end * 0.09 * sin(_b * 29.0 - 1.2)
	var k := 1.0
	if _blow < 3:
		to = _jump(HOPPER_LIES, to, T[1], T[2], 44.0)
		turn = -1.6 * (1.0 - smoothstep(T[1], T[2] - 0.03, _b))
		k = lerpf(0.4, 1.0, minf(_b / 0.085, 1.0))
	else:
		to.y -= 4.0 * _kick
	_part(A_HOPPER, 3 - ceili(_show * 3.0 - 0.02), to, turn, k, _sq * 0.7)


func _head(top: Vector2, v: Vector2, end: float) -> void:
	var over := side if _blow < 3 else _over
	var frame := 0
	var k := 1.0
	if _blow < 2:
		v = Vector2(side * 0.99, 0.08)
		if _b > T[0]:
			v = v.rotated(TAU * smoothstep(T[0], T[1] - 0.02, _b) * -side)
		top = _jump(HEAD_LIES, top, T[0], T[1], 40.0)
		k = lerpf(0.4, 1.0, minf(_b / 0.085, 1.0))
	else:
		top -= v * 9.0 * _kick * _kick
		if _kick > 0.0:
			frame = 1 if _kick > 0.5 else 2
		elif end > 0.35:
			frame = 3
		else:
			v = v.rotated(0.045 * sin(_b * 2.7))        # it sniffs about
	var n := Vector2(-v.y, v.x) / v.length() * sin(over * PI * 0.5)
	Brush.stamp(self, A_HEAD, frame, make, top * size, v * size * k * (1.0 + _sq * 0.5), n * size * k * (1.0 - _sq * 0.5), Pal.CARP)


# --- it falls apart ----------------------------------------------------------------------------------------------------

const FALL := 2400.0
const BIT_V: Array[Vector2] = [Vector2(-150.0, -300.0), Vector2(60.0, -390.0), Vector2(170.0, -250.0), Vector2(-60.0, -210.0)]

## Every part for itself: thrown up a little, down, once more off the floor; then one after the other is gone.
func _draw_fold() -> void:
	var u := clampf(_fold / 0.17, 0.0, 1.0)
	for i in 3:
		var f := FEET[i]
		var a := (Vector2(0.0, HUB_Y) - f).angle()
		var flat := -PI if f.x < 0.0 else 0.0
		var to := Vector2.from_angle(lerpf(a, flat, u * u) + 0.12 * sin(u * PI) * signf(f.x))
		_leg(f + to * LEG * _here(i), f, 0.8 if i == 0 else 1.0)
	var way := signf(_over)
	_tumble(A_HOPPER, 3, Vector2(0.0, Look.PIVOT.y - SEAT), Vector2(-90.0 * way, -170.0), -8.0, -7.0 * way, 0.0, 4)
	_tumble(A_HEAD, 3, Look.PIVOT, Vector2(100.0 * way, -130.0), -10.0, 5.0 * way, _lie().angle(), 5, way)
	for i in 4:
		_tumble(A_BIT, i, Vector2(BIT_V[i].x * 0.05, -44.0), BIT_V[i], -4.0, BIT_V[i].x * 0.09, float(i), i)


## Its size: whole until its turn comes to go.
func _here(i: int) -> float:
	var g := clampf((_fold - FOLD_T + 0.17 - 0.012 * float(i)) / 0.1, 0.0, 1.0)
	return 1.0 - g * g


func _tumble(art: Brush.Art, frame: int, from: Vector2, v: Vector2, floor_y: float, spin: float, turn: float, i: int, over: float = 1.0) -> void:
	var t := _fold
	var hit := (-v.y + sqrt(v.y * v.y + 2.0 * FALL * (floor_y - from.y))) / FALL      # when it is down
	var c := from + v * minf(t, hit) + Vector2(0.0, 0.5 * FALL * minf(t, hit) * minf(t, hit))
	turn += spin * minf(t, hit)
	if t > hit:
		# off the floor once, a third as fast, and it lies
		var up := (v.y + FALL * hit) * 0.34
		var w := minf(t - hit, 2.0 * up / FALL)
		c += Vector2(v.x * 0.5 * w, -up * w + 0.5 * FALL * w * w)
		turn += spin * 0.4 * w
	var k := _here(i)
	if k > 0.02:
		_part(art, frame, c, turn, k, 0.0, over)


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
