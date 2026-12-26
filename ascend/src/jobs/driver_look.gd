extends RefCounted
## 드라이버 — his drawings and nothing else: the flat cap with the goggles pushed up on it, the tyre, and
## the car of his skill. All static: the job, its cards, the sub-job copy and the effects draw the same ones.
##
## Every shape is authored once as a smooth outline in its own small space and laid on a basis of two axes,
## so nothing here allocates per frame. Ink, white and the job's olive pair; one ink line.
##
## THE TYRE is a thick ink ring; a broken white line on its wall shows it turning. It has
## one radius everywhere (tyre_r): in the hands, on the floor beside him, rolling, and on the car's tail.

const LINE := 2.8

# --- the cap: x = forward, y = up, px from the centre of the head (radius 11) -----------------------------------
## A soft flat cap that sits high on the head: low at the nape, highest a little behind the middle, then
## falling to a short stiff peak.
static var CAP_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-12.4, 5.4), Vector2(-15.0, 10.0), Vector2(-11.2, 16.2), Vector2(-2.8, 19.2), Vector2(6.0, 17.8), Vector2(12.8, 13.0),
	Vector2(20.8, 9.0), Vector2(21.8, 5.8), Vector2(12.4, 6.4), Vector2(0.0, 5.2),
]), 3)
## The strap round it, and the goggles pushed up on the front: one piece, with the dip for the nose.
static var STRAP_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-13.8, 9.8), Vector2(-6.0, 10.6), Vector2(3.0, 11.6),
]), 3)
static var GLASS_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.6, 10.2), Vector2(0.8, 15.6), Vector2(5.4, 18.8), Vector2(11.6, 17.6), Vector2(15.8, 13.0), Vector2(14.6, 8.8), Vector2(11.0, 8.4),
	Vector2(8.2, 10.4), Vector2(4.6, 8.4),
]), 3)
## The scarf (awakened), tied to the back of the cap: hanging, and blown out behind him; its two long edges
## from the knot to the cut end and back. `wind` moves between the two.
static var SCARF_A: PackedVector2Array = _cloth([
	Vector2(-11.6, 13.2), Vector2(-18.0, 12.2), Vector2(-23.4, 4.6), Vector2(-24.8, -7.0), Vector2(-31.0, -19.0)], [
	Vector2(-19.8, -23.4), Vector2(-15.4, -9.0), Vector2(-15.6, 1.6), Vector2(-14.0, 5.8), Vector2(-11.8, 7.6)])
static var SCARF_B: PackedVector2Array = _cloth([
	Vector2(-11.6, 13.2), Vector2(-20.0, 17.2), Vector2(-30.6, 15.0), Vector2(-41.2, 18.6), Vector2(-56.0, 23.6)], [
	Vector2(-53.0, 10.6), Vector2(-39.4, 9.0), Vector2(-28.4, 6.2), Vector2(-19.6, 8.0), Vector2(-12.6, 7.2)])

# --- the tyre (unit: 1 = its outer radius) ------------------------------------------------------------------------------
const R := 19.0
const R_AWAKE := 23.0
const GRIP := 0.80                 # where the hands hold it, × the radius
const HOLE := 0.50
static var TREAD_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.004, 0.000), Vector2(0.864, 0.499), Vector2(0.503, 0.870), Vector2(0.000, 1.000), Vector2(-0.498, 0.863), Vector2(-0.869, 0.501),
	Vector2(-1.000, 0.000), Vector2(-0.863, -0.499), Vector2(-0.502, -0.869), Vector2(0.000, -0.998), Vector2(0.501, -0.868), Vector2(0.863, -0.499),
]), 4)
static var HOLE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.50, 0.03), Vector2(0.36, 0.36), Vector2(-0.02, 0.51), Vector2(-0.37, 0.34), Vector2(-0.49, -0.03), Vector2(-0.34, -0.36),
	Vector2(0.03, -0.49), Vector2(0.37, -0.33),
]), 3)
static var WALL_A: PackedVector2Array = _bit(0.73, 12.0, 118.0)
static var WALL_B: PackedVector2Array = _bit(0.73, 196.0, 290.0)
## The line on its wall as he shifts up: a sixth, a fifth ... of the way round, closed in top gear.
static var WALLS: Dictionary = {}

# --- the car: x = forward, y = down, px from the ground under its middle ---------------------------------------------------
## An open little car: round tail, the door cut low where he sits, a bonnet that falls to the nose.
static var CAR_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-58.0, -12.0), Vector2(-66.0, -22.0), Vector2(-61.0, -36.0), Vector2(-44.0, -43.0), Vector2(-27.0, -41.0), Vector2(-17.0, -34.0),
	Vector2(2.0, -33.0), Vector2(14.0, -39.0), Vector2(36.0, -38.0), Vector2(57.0, -31.0), Vector2(67.0, -19.0), Vector2(60.0, -11.0),
	Vector2(0.0, -8.0),
]), 3)
static var CAR_GLASS: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(20.0, -37.0), Vector2(17.4, -47.0), Vector2(11.0, -58.0), Vector2(5.0, -57.0), Vector2(8.4, -46.0), Vector2(11.4, -37.0),
]), 3)
static var CAR_LINE: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-56.0, -24.0), Vector2(-20.0, -22.0), Vector2(20.0, -23.0), Vector2(56.0, -21.0),
]), 3)
const CAR_WHEELS: Array[Vector2] = [Vector2(-39.0, -13.0), Vector2(41.0, -13.0)]
const CAR_WHEEL_R := 14.0
const CAR_SEAT := Vector2(-9.0, -21.0)      # his hip
const CAR_TAIL := Vector2(-58.0, -40.0)     # the tyre, riding along
## The low racer (awakened): a long flat body with a pointed nose and a short upright tail.
static var RACER_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-66.0, -11.0), Vector2(-76.0, -22.0), Vector2(-80.0, -44.0), Vector2(-66.0, -45.0), Vector2(-46.0, -34.0), Vector2(-26.0, -30.0),
	Vector2(0.0, -29.0), Vector2(16.0, -34.0), Vector2(46.0, -28.0), Vector2(78.0, -20.0), Vector2(92.0, -13.0), Vector2(74.0, -8.0),
	Vector2(0.0, -6.0),
]), 3)
static var RACER_GLASS: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(26.0, -31.0), Vector2(18.0, -41.0), Vector2(9.0, -46.0), Vector2(8.0, -40.0), Vector2(12.0, -31.0),
]), 3)
static var RACER_LINE: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-68.0, -22.0), Vector2(-20.0, -18.0), Vector2(30.0, -19.0), Vector2(78.0, -14.0),
]), 3)
const RACER_WHEELS: Array[Vector2] = [Vector2(-50.0, -16.0), Vector2(52.0, -14.0)]
const RACER_WHEEL_R: Array[float] = [17.5, 15.0]
const RACER_SEAT := Vector2(-12.0, -15.0)
const RACER_TAIL := Vector2(-58.0, -42.0)

static var _buf: PackedVector2Array = PackedVector2Array()


static func _bit(r: float, a0: float, a1: float, n: int = 11) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i) / float(n - 1)))) * r)
	return out


static func _cloth(there: Array[Vector2], back: Array[Vector2]) -> PackedVector2Array:
	var out := Ink.open_curve(PackedVector2Array(there), 3)
	out.append_array(Ink.open_curve(PackedVector2Array(back), 3))
	return out


static func tyre_r(awake: bool) -> float:
	return R_AWAKE if awake else R


## The tyre with its middle at `c`: `spin` its turn (rad), `kx` squeezes it across (1 = its face, 0.4 = nearly
## edge on: then the tread shows on the side `side`), `sx` / `sa` stretch it along the angle `sa` (a smear),
## `gear` 0..1 = how far the line on its wall has closed.
static func tyre(ci: CanvasItem, c: Vector2, r: float, spin: float, awake: bool, kx: float = 1.0, side: float = 1.0,
		sx: float = 1.0, sa: float = 0.0, gear: float = 0.0) -> void:
	var bx := Vector2(cos(spin), sin(spin)) * r
	var by := Vector2(-sin(spin), cos(spin)) * r
	if sx != 1.0:
		bx = _stretch(bx, sx, sa)
		by = _stretch(by, sx, sa)
	bx.x *= kx
	by.x *= kx
	if kx < 0.95:
		var off := Vector2(side * r * (0.62 if awake else 0.5) * sqrt(1.0 - kx * kx), 0.0)
		c -= off * 0.5
		Ink.form(ci, TREAD_U, c + off, bx, by, Pal.DARK, Pal.LIGHT, 1.6)
		Ink.form(ci, TREAD_U, c + off * 0.5, bx, by, Pal.DARK, Pal.DARK, 0.0)
	Ink.form(ci, TREAD_U, c, bx, by, Pal.DARK, Pal.DARK, 1.0)
	Ink.form(ci, HOLE_U, c, bx, by, Pal.LIGHT, Pal.DARK, 1.2)
	var w := r * (0.115 if awake else 0.09)
	if gear > 0.01:
		var key := roundi(gear * 60.0)
		if not WALLS.has(key):
			WALLS[key] = _bit(0.73, -90.0, -90.0 + 358.0 * gear, 6 + roundi(28.0 * gear))
		Ink.line_form(ci, WALLS[key], c, bx, by, w * 1.25, Pal.DRIVER_B, w * 1.25)
		return
	Ink.line_form(ci, WALL_A, c, bx, by, w, Pal.LIGHT, w)
	Ink.line_form(ci, WALL_B, c, bx, by, w, Pal.LIGHT, w)


static func _stretch(v: Vector2, k: float, ang: float) -> Vector2:
	var d := Vector2.from_angle(ang)
	var n := Vector2(-d.y, d.x)
	return d * (v.dot(d) * k) + n * (v.dot(n) / k)


static func cap(ci: CanvasItem, j: Rig.Joints, awake: bool, wind: float, flap: float = 0.0) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := j.p[Rig.J_HEAD]
	if awake:
		_scarf(ci, c, fw, up, j.s, wind, flap)
	Ink.form(ci, CAP_U, c, fw, up, Pal.DRIVER_B, Pal.DARK, LINE * j.s, Vector2(0.0, 10.0))
	Ink.line_form(ci, STRAP_U, c, fw, up, 4.6 * j.s, Pal.DRIVER, 4.6 * j.s)
	Ink.form(ci, GLASS_U, c, fw, up, Pal.LIGHT, Pal.DARK, 2.6 * j.s, Vector2(8.0, 13.6))


## The wave runs out along the cloth: none at the knot, most at the end. (No fan round one point: a strip
## between its two long edges.)
static func _scarf(ci: CanvasItem, c: Vector2, fw: Vector2, up: Vector2, s: float, wind: float, flap: float) -> void:
	var n := SCARF_A.size()
	if _buf.size() != n:
		_buf.resize(n)
	var blow := clampf(wind, 0.0, 1.0)
	for i in n:
		var q := SCARF_A[i].lerp(SCARF_B[i], wind)
		var far := clampf((-q.x - 12.0) / 40.0 + (7.6 - q.y) / 40.0, 0.0, 1.0)
		q.y += sin(flap - far * 3.4) * 5.0 * far * blow
		_buf[i] = c + fw * q.x + up * q.y
	var a := 0
	var b := n - 1
	while a + 1 < b:
		Ink.quad(ci, _buf[a], _buf[a + 1], _buf[b - 1], _buf[b], Pal.DRIVER_B)
		a += 1
		b -= 1
	Ink.loop(ci, _buf, LINE * s, Pal.DARK, n)


## The car, under and in front of the man in it (he is drawn between the two), standing on the ground point
## `o` on the basis (bx, by). `spin` = the turn of its wheels.
static func car_back(ci: CanvasItem, awake: bool, o: Vector2, bx: Vector2, by: Vector2) -> void:
	if awake:
		Ink.form(ci, RACER_GLASS, o, bx, by, Pal.LIGHT, Pal.DARK, 2.8, Vector2(15.0, -36.0))
	else:
		Ink.form(ci, CAR_GLASS, o, bx, by, Pal.LIGHT, Pal.DARK, 2.8, Vector2(12.0, -46.0))


static func car_front(ci: CanvasItem, awake: bool, o: Vector2, bx: Vector2, by: Vector2, spin: float) -> void:
	if awake:
		Ink.form(ci, RACER_U, o, bx, by, Pal.LIGHT, Pal.DARK, 3.6, Vector2(-20.0, -20.0), 1)
		Ink.line_form(ci, RACER_LINE, o, bx, by, 6.0, Pal.DRIVER, 6.0)
		for i in 2:
			_wheel(ci, o + bx * RACER_WHEELS[i].x + by * RACER_WHEELS[i].y, RACER_WHEEL_R[i] * by.length(), spin, bx.length() / maxf(by.length(), 0.01))
	else:
		Ink.form(ci, CAR_U, o, bx, by, Pal.LIGHT, Pal.DARK, 3.6, Vector2(0.0, -20.0), 1)
		Ink.line_form(ci, CAR_LINE, o, bx, by, 3.0, Pal.DRIVER, 3.0)
		for i in 2:
			_wheel(ci, o + bx * CAR_WHEELS[i].x + by * CAR_WHEELS[i].y, CAR_WHEEL_R * by.length(), spin, bx.length() / maxf(by.length(), 0.01))


## A wheel in its arch: a white edge keeps it off the body.
static func _wheel(ci: CanvasItem, c: Vector2, r: float, spin: float, kx: float) -> void:
	Ink.oval(ci, c, Vector2.RIGHT, r * 1.16 * minf(kx, 1.0), r * 1.16, Pal.DARK)
	Ink.oval(ci, c, Vector2.RIGHT, r * 0.5 * minf(kx, 1.0), r * 0.5, Pal.LIGHT)
	var d := Vector2.from_angle(spin) * r * 0.46
	Ink.stroke(ci, c - Vector2(d.x * kx, d.y), c + Vector2(d.x * kx, d.y), r * 0.2, Pal.DARK)
