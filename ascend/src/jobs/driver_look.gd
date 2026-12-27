extends RefCounted
## 드라이버 — his drawings and nothing else: the flat cap with the goggles pushed up on it, the tyre, and
## the car of his skill. All static: the job, its cards, the sub-job copy and the effects draw the same ones.
##
## The cap is a smooth outline in its own small space, laid on a basis of two axes; the tyre and what he drives are pictures
## in his book (tools/fx/jobs/driver.py). Nothing here allocates per frame. One ink line.
##
## THE TYRE is a thick ink ring; its blocks and the light on its wall show it turning. It has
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
static var A_TYRE := Brush.art(&"driver", &"tyre")
## The line on its wall as he shifts up: a sixth, a fifth ... of the way round, closed in top gear.
static var WALLS: Dictionary = {}

# --- what he drives: x = forward, y = down, px from the ground under its middle ----------------------------------------------
## Another one each time: 0 his small car, 1 a van, 2 a scooter; the racer of the awakened. The pictures (car, car_in, wheel)
## are in his book; here is where their wheels are (x, y, radius) and where the tyre rides along.
const RACER := 3
const KINDS := 3
const CAR_WHEELS: Array[Vector3] = [
	Vector3(-39.0, -13.0, 14.0), Vector3(41.0, -13.0, 14.0), Vector3(-40.0, -12.5, 13.2), Vector3(42.0, -12.5, 13.2),
	Vector3(-41.0, -12.0, 12.5), Vector3(59.0, -12.0, 12.5), Vector3(-50.0, -16.0, 17.5), Vector3(43.0, -14.0, 15.0)]
const CAR_SEAT := Vector2(-9.0, -21.0)      # his hip
const RACER_SEAT := Vector2(-12.0, -15.0)
const CAR_TAIL: Array[Vector2] = [Vector2(-58.0, -40.0), Vector2(-74.0, -42.0), Vector2(-54.0, -59.0), Vector2(-58.0, -42.0)]
## No red (that is the enemies') and no gold (that is a reward).
const CAR_COLS: Array[Color] = [Pal.DRIVER, Pal.BODY_SKY, Pal.BODY_VIOLET, Pal.SHOE_RUBBER, Pal.DRIVER_B]
static var A_CAR := Brush.art(&"driver", &"car")
static var A_CAR_IN := Brush.art(&"driver", &"car_in")
static var A_WHEEL := Brush.art(&"driver", &"wheel")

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
	var one := 1 if awake else 0
	if kx < 0.95:
		var off := Vector2(side * r * (0.62 if awake else 0.5) * sqrt(1.0 - kx * kx), 0.0)
		c -= off * 0.5
		Brush.stamp(ci, A_TYRE, 2, one, c + off, bx, by, Pal.DRIVER)
		Brush.stamp(ci, A_TYRE, 2, one, c + off * 0.5, bx, by, Pal.DRIVER)
	Brush.stamp(ci, A_TYRE, 1 if gear > 0.01 else 0, one, c, bx, by, Pal.DRIVER)
	if gear > 0.01:
		var w := r * (0.115 if awake else 0.09)
		var key := roundi(gear * 60.0)
		if not WALLS.has(key):
			WALLS[key] = _bit(0.73, -90.0, -90.0 + 358.0 * gear, 6 + roundi(28.0 * gear))
		Ink.line_form(ci, WALLS[key], c, bx, by, w * 1.25, Pal.DRIVER_B, w * 1.25)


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


## What he drives, behind and in front of the man in it (he is drawn between the two): `body` = where its body has got to on its
## springs, from the ground point under it.
static func car_back(ci: CanvasItem, kind: int, col: Color, body: Transform2D) -> void:
	Brush.stamp(ci, A_CAR_IN, 0, kind, body.origin, body.x, body.y, col)


## `bump` = the picture of a jolt; `road` = the same without the springs: the wheels stay on it. `spin` = px it has rolled,
## `fast` = its spokes run together.
static func car_front(ci: CanvasItem, kind: int, col: Color, body: Transform2D, road: Transform2D, bump: bool, spin: float, fast: bool) -> void:
	Brush.stamp(ci, A_CAR, 1 if bump else 0, kind, body.origin, body.x, body.y, col)
	for i in 2:
		var w := CAR_WHEELS[kind * 2 + i]
		var d := Vector2.from_angle(spin / w.z + float(i)) * w.z
		var c := road * Vector2(w.x, w.y)
		Brush.stamp(ci, A_WHEEL, 1 if fast else 0, 1 if kind == RACER else 0, c,
			road.basis_xform(d), road.basis_xform(Vector2(-d.y, d.x)), col)
