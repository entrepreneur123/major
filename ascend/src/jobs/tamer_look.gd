extends RefCounted
## 조련사 — his drawings and nothing else: the ranger hat, the throwing disc and the dog. All static: the job,
## its cards, the sub-job copy, the disc in the air and the pack of his skill draw the same ones.
##
## Every shape is authored once as a smooth outline in its own small space and laid on a basis of two axes,
## so nothing here allocates per frame. Ink, white and the job's sage pair; one ink line.
##
## THE HAT is not the chain man's: his is a thin sloping brim under a round crown; this one is low and flat
## on top and its broad brim is rolled up at the sides.
## THE DOG is a stick figure like his master: a line for the body, four lines for the legs, a round white
## head with one floppy ear. A pose of it is a row of numbers (the D_ channels), so its few key drawings
## blend into each other; the run is made of sines.

const LINE := 2.8

# --- the hat: x = forward, y = up, px from the centre of the head (radius 11) -----------------------------------
static var CROWN_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.8, 7.6), Vector2(-12.6, 14.6), Vector2(-12.7, 21.0), Vector2(-10.4, 23.2), Vector2(-3.4, 23.1), Vector2(4.2, 23.6), Vector2(11.0, 24.2),
	Vector2(13.4, 21.8), Vector2(13.0, 14.8), Vector2(12.2, 7.8),
]), 3)
## The brim, its near side rolled up: broad in the middle, a turned-up tip at either end.
static var BRIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-24.4, 16.2), Vector2(-21.4, 8.6), Vector2(-12.0, 4.8), Vector2(0.0, 3.8), Vector2(12.4, 5.0), Vector2(22.4, 9.2), Vector2(26.0, 17.2),
	Vector2(18.2, 14.0), Vector2(8.6, 11.8), Vector2(-1.0, 11.2), Vector2(-10.0, 11.7), Vector2(-17.6, 13.5),
]), 3)
static var BAND_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-11.8, 14.0), Vector2(-4.0, 13.1), Vector2(4.6, 13.3), Vector2(12.4, 14.4),
]), 3)
## The two ends of the band (awakened), knotted behind the crown: hanging, and blown out behind him.
static var TAIL_A: PackedVector2Array = _cloth([
	Vector2(-11.0, 17.0), Vector2(-20.4, 19.2), Vector2(-28.0, 14.2), Vector2(-32.4, 4.0), Vector2(-39.0, -6.0)], [
	Vector2(-30.6, -8.0), Vector2(-24.6, 2.0), Vector2(-20.6, 9.2), Vector2(-15.6, 11.8), Vector2(-11.0, 12.0)])
static var TAIL_B: PackedVector2Array = _cloth([
	Vector2(-11.0, 17.0), Vector2(-21.4, 21.6), Vector2(-32.6, 20.0), Vector2(-43.4, 23.2), Vector2(-56.4, 28.6)], [
	Vector2(-53.6, 19.2), Vector2(-42.0, 14.8), Vector2(-31.6, 12.8), Vector2(-20.6, 14.2), Vector2(-11.0, 12.0)])

# --- the disc (unit: 1 = its radius) --------------------------------------------------------------------------------
const R := 14.5
const R_AWAKE := 19.0
const GRIP := 0.86                 # where the fingers hold it, × the radius
static var RIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.01, 0.05), Vector2(0.87, 0.52), Vector2(0.49, 0.88), Vector2(-0.04, 1.02), Vector2(-0.54, 0.86), Vector2(-0.89, 0.49),
	Vector2(-1.00, -0.03), Vector2(-0.86, -0.53), Vector2(-0.47, -0.89), Vector2(0.03, -0.99), Vector2(0.53, -0.86), Vector2(0.88, -0.48),
]), 3)
## The ring on it, in two parts: that it turns can be seen.
static var RING_A: PackedVector2Array = _bit(0.60, 12.0, 164.0)
static var RING_B: PackedVector2Array = _bit(0.60, 196.0, 338.0)

# --- the dog ----------------------------------------------------------------------------------------------------------
# x = forward, y = down, px from the ground under its middle (scale 1: 42 px to the top of its head)
const D_HX := 0                    # hip
const D_HY := 1
const D_SX := 2                    # shoulder
const D_SY := 3
const D_BOW := 4                   # its back arched up, px
const D_NX := 5                    # head, from the shoulder
const D_NY := 6
const D_NR := 7                    # ... turned, degrees (+ = nose down)
const D_EAR := 8                   # the ear, degrees (0 = hangs, 90 = blown straight back)
const D_TAIL := 9                  # the tail, degrees above straight back
const D_CURL := 10                 # ... and how much it bends up, px
const D_F1X := 11                  # feet: front near, front far, hind near, hind far
const D_F1Y := 12
const D_F2X := 13
const D_F2Y := 14
const D_H1X := 15
const D_H1Y := 16
const D_H2X := 17
const D_H2Y := 18
const D_JAW := 19                  # 0 = shut .. 1 = wide open
const D_KX := 20                   # how the hind legs bend, px off the straight line
const D_KY := 21
const D_LIFT := 22                 # px off the floor
const D_N := 23

static var D_STAND := PackedFloat32Array([-12.5, -17.0, 11.0, -18.0, 0.5, 8.0, -12.5, 0.0, 0.0, 48.0, 7.0,
	12.0, 0.0, 7.0, 0.0, -13.0, 0.0, -18.0, 0.0, 0.0, -3.4, 0.0, 0.0])
static var D_SIT := PackedFloat32Array([-9.5, -6.0, 5.0, -20.5, 3.4, 5.6, -13.0, -4.0, 0.0, 14.0, 9.0,
	8.6, 0.0, 4.2, 0.0, 1.4, 0.0, -1.8, 0.0, 0.0, -1.0, -8.6, 0.0])
## Down on its elbows before a jump, and the jump with its mouth open.
static var D_CROUCH := PackedFloat32Array([-13.0, -16.0, 10.0, -9.5, -1.0, 9.0, -7.0, 6.0, -8.0, 74.0, 6.0,
	19.0, 0.0, 15.0, 0.0, -13.0, 0.0, -17.0, 0.0, 0.15, -4.0, 0.0, 0.0])
static var D_LEAP := PackedFloat32Array([-14.0, -15.0, 11.0, -21.0, -1.6, 11.5, -9.0, -12.0, 96.0, -6.0, 5.0,
	24.0, -15.0, 21.0, -10.0, -29.0, -5.0, -31.0, -10.0, 1.0, -1.0, 3.0, 15.0])
static var D_BITE := PackedFloat32Array([-13.0, -21.0, 11.0, -17.0, 3.6, 11.0, -6.0, 14.0, 62.0, 40.0, 7.0,
	16.0, -4.0, 12.0, -7.0, -17.0, -6.0, -22.0, -3.0, 0.1, -3.0, 1.0, 12.0])

static var HEAD_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-8.0, 1.6), Vector2(-8.0, -4.4), Vector2(-3.6, -8.8), Vector2(2.6, -8.4), Vector2(6.6, -4.4), Vector2(12.4, -3.4), Vector2(15.2, -0.4),
	Vector2(13.4, 3.4), Vector2(7.0, 5.0), Vector2(0.8, 7.0), Vector2(-5.0, 6.0),
]), 3)
## The ear from where it is sewn on.
static var EAR_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(3.0, -0.4), Vector2(-0.6, -2.8), Vector2(-5.0, -0.6), Vector2(-7.8, 5.0), Vector2(-7.8, 11.4), Vector2(-4.4, 13.6), Vector2(-1.0, 10.2), Vector2(0.8, 4.4),
]), 3)
static var JAW_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-1.0, -1.0), Vector2(5.0, -1.6), Vector2(10.4, -1.4), Vector2(11.0, 1.4), Vector2(5.6, 3.4), Vector2(-0.4, 3.2),
]), 3)

static var _buf: PackedVector2Array = PackedVector2Array()
static var _dog: PackedFloat32Array = row()


static func row() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(D_N)
	return out


static func _bit(r: float, a0: float, a1: float, n: int = 13) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i) / float(n - 1)))) * r)
	return out


static func _cloth(there: Array[Vector2], back: Array[Vector2]) -> PackedVector2Array:
	var out := Ink.open_curve(PackedVector2Array(there), 3)
	out.append_array(Ink.open_curve(PackedVector2Array(back), 3))
	return out


# === the hat ==============================================================================================

static func hat(ci: CanvasItem, j: Rig.Joints, awake: bool, wind: float, flap: float = 0.0) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := SkinLook.brow(j.p[Rig.J_HEAD], up, 1.2)
	if awake:
		_band_tail(ci, c, fw, up, j.s, wind, flap)
	Ink.form(ci, CROWN_U, c, fw, up, Pal.TAMER_B, Pal.DARK, LINE * j.s, Vector2(0.0, 15.0))
	Ink.line_form(ci, BAND_U, c, fw, up, 5.4 * j.s, Pal.TAMER, 5.4 * j.s)
	Ink.form(ci, BRIM_U, c, fw, up, Pal.TAMER_B, Pal.DARK, LINE * j.s, Vector2(0.0, 8.0))


## The wave runs out along the cloth: none at the knot, most at the end. A strip between its two long edges.
static func _band_tail(ci: CanvasItem, c: Vector2, fw: Vector2, up: Vector2, s: float, wind: float, flap: float) -> void:
	var n := TAIL_A.size()
	if _buf.size() != n:
		_buf.resize(n)
	var blow := clampf(wind, 0.0, 1.0)
	for i in n:
		var q := TAIL_A[i].lerp(TAIL_B[i], wind)
		var far := clampf((-q.x - 12.0) / 40.0 + (10.0 - q.y) / 40.0, 0.0, 1.0)
		q.y += sin(flap - far * 3.4) * 4.6 * far * blow
		_buf[i] = c + fw * q.x + up * q.y
	var a := 0
	var b := n - 1
	while a + 1 < b:
		Ink.quad(ci, _buf[a], _buf[a + 1], _buf[b - 1], _buf[b], Pal.TAMER)
		a += 1
		b -= 1
	Ink.loop(ci, _buf, LINE * s, Pal.DARK, n)


# === the disc =============================================================================================

static func disc_r(awake: bool) -> float:
	return R_AWAKE if awake else R


## The disc with its middle at `c`: `ax` its long axis (unit vector), `k` how far it is turned to us (1 = its
## face, 0.3 = nearly from the side), `spin` its turn (rad).
static func disc(ci: CanvasItem, c: Vector2, r: float, ax: Vector2, k: float, spin: float) -> void:
	var n := Vector2(-ax.y, ax.x)
	if n.y > 0.0:
		n = -n
	var cs := cos(spin)
	var sn := sin(spin)
	var bx := ax * (r * cs) + n * (r * k * sn)
	var by := -ax * (r * sn) + n * (r * k * cs)
	# its edge, under the plate
	var lip := -n * r * 0.24 * (1.0 - k * 0.8)
	Ink.form(ci, RIM_U, c + lip, bx, by, Pal.DARK, Pal.DARK, LINE)
	Ink.form(ci, RIM_U, c, bx, by, Pal.LIGHT, Pal.DARK, LINE)
	var w := r * 0.21 * lerpf(0.62, 1.0, k)
	Ink.line_form(ci, RING_A, c, bx, by, w, Pal.TAMER, w)
	Ink.line_form(ci, RING_B, c, bx, by, w, Pal.TAMER, w)


# === the dog ==============================================================================================

static func dog_copy(out: PackedFloat32Array, src: PackedFloat32Array) -> void:
	for i in D_N:
		out[i] = src[i]


static func dog_blend(out: PackedFloat32Array, a: PackedFloat32Array, b: PackedFloat32Array, t: float) -> void:
	for i in D_N:
		out[i] = a[i] + (b[i] - a[i]) * t


## The gallop: gathered under itself at ph = PI, stretched out at ph = 0. `amp` 0 = standing .. 1 = full speed.
static func dog_run(out: PackedFloat32Array, ph: float, amp: float) -> void:
	dog_copy(out, D_STAND)
	var c := cos(ph)
	var s := sin(ph)
	out[D_HX] -= 2.6 * c * amp
	out[D_SX] += 3.0 * c * amp
	out[D_HY] += (3.0 * s) * amp
	out[D_SY] -= (3.4 * s + 1.0) * amp
	out[D_BOW] -= 5.0 * c * amp
	out[D_NX] += (3.0 + 1.6 * c) * amp
	out[D_NY] += (4.0 + 2.2 * s) * amp
	out[D_NR] += (-3.0 + 7.0 * s) * amp
	out[D_EAR] = (58.0 + 26.0 * sin(ph - 1.1)) * amp
	out[D_TAIL] = lerpf(out[D_TAIL], 22.0 + 20.0 * sin(ph - 0.8), amp)
	for i in 2:
		var p1 := ph - 0.55 * float(i)
		out[D_F1X + 2 * i] = lerpf(out[D_F1X + 2 * i], 11.0 + 17.0 * cos(p1), amp)
		out[D_F1Y + 2 * i] = minf(0.0, sin(p1)) * 9.0 * amp
		var p2 := ph - 0.35 - 0.55 * float(i)
		out[D_H1X + 2 * i] = lerpf(out[D_H1X + 2 * i], -12.0 - 17.0 * cos(p2), amp)
		out[D_H1Y + 2 * i] = -maxf(0.0, sin(p2)) * 8.0 * amp
	out[D_LIFT] = 5.5 * absf(c) * amp


## Sitting: it breathes, the tail wags on the floor, now and then it tilts its head.
static func dog_sit(out: PackedFloat32Array, t: float) -> void:
	dog_copy(out, D_SIT)
	out[D_SY] += sin(t * 3.0) * 0.6
	out[D_NY] += sin(t * 3.0 - 0.7) * 0.7
	out[D_TAIL] += sin(t * 11.0) * 15.0
	var u := fposmod(t + 1.3, 3.7)
	if u < 1.1:
		var k := sin(clampf(u / 1.1, 0.0, 1.0) * PI)
		out[D_NR] -= 15.0 * k
		out[D_EAR] += 12.0 * k


## The dog standing on the ground point `o` on the basis (bx, by): bx.x < 0 mirrors it. `dark`: the second one.
static func dog(ci: CanvasItem, ps: PackedFloat32Array, o: Vector2, bx: Vector2, by: Vector2, dark: bool = false) -> void:
	var k := by.length()
	o -= by * ps[D_LIFT]
	var hip := o + bx * ps[D_HX] + by * ps[D_HY]
	var sh := o + bx * ps[D_SX] + by * ps[D_SY]
	var bend := bx * ps[D_KX] + by * ps[D_KY]
	var lw := 3.5 * k
	var ink := Pal.DARK
	# the tail
	var ta := deg_to_rad(ps[D_TAIL])
	var td := (-bx * cos(ta) - by * sin(ta)) * 15.0
	var tip := hip + td - by * ps[D_CURL]
	Ink.bow(ci, hip, hip + td * 0.6, tip, 3.6 * k, ink, 2.6 * k)
	# the far legs, the body, the near legs
	_leg(ci, hip, o + bx * ps[D_H2X] + by * ps[D_H2Y], bend, lw, bx)
	_leg(ci, sh, o + bx * ps[D_F2X] + by * ps[D_F2Y], -bend * 0.25, lw, bx)
	Ink.bow(ci, hip, (hip + sh) * 0.5 - by * ps[D_BOW] * 2.0, sh, 6.4 * k, ink, 7.4 * k)
	_leg(ci, hip, o + bx * ps[D_H1X] + by * ps[D_H1Y], bend, lw, bx)
	_leg(ci, sh, o + bx * ps[D_F1X] + by * ps[D_F1Y], -bend * 0.25, lw, bx)
	# the neck and the head
	var c := sh + bx * ps[D_NX] + by * ps[D_NY]
	Ink.stroke(ci, sh, c, 5.4 * k, ink)
	var na := deg_to_rad(ps[D_NR])
	var hx := bx * cos(na) + by * sin(na)
	var hy := by * cos(na) - bx * sin(na)
	var skin := Pal.DARK if dark else Pal.LIGHT
	var line := 2.7 * k
	if ps[D_JAW] > 0.05:
		var ja := deg_to_rad(38.0) * ps[D_JAW]
		var jx := hx * cos(ja) + hy * sin(ja)
		var jy := hy * cos(ja) - hx * sin(ja)
		Ink.form(ci, JAW_U, c + hx * 2.4 + hy * 4.4, jx, jy, skin, ink, line * 0.9, Vector2(5.0, 0.6))
	Ink.form(ci, HEAD_U, c, hx, hy, skin, ink, line, Vector2(1.0, -1.0))
	Ink.disc(ci, c + hx * 14.0 - hy * 1.4, 2.6 * k, ink)
	Ink.disc(ci, c + hx * 4.4 - hy * 2.6, 1.5 * k, Pal.LIGHT if dark else ink)
	var ea := deg_to_rad(ps[D_EAR])
	var ex := hx * cos(ea) + hy * sin(ea)
	var ey := hy * cos(ea) - hx * sin(ea)
	Ink.form(ci, EAR_U, c - hx * 2.6 - hy * 5.6, ex, ey, Pal.TAMER, Pal.LIGHT if dark else ink, 2.2 * k, Vector2(-3.4, 4.4))


static func _leg(ci: CanvasItem, a: Vector2, b: Vector2, bend: Vector2, w: float, bx: Vector2) -> void:
	Ink.bow(ci, a, (a + b) * 0.5 + bend * 2.0, b, w, Pal.DARK)
	Ink.stroke(ci, b, b + bx * 2.6, w, Pal.DARK)


## The dog of a picture of him (cards, codex): it sits by his side and looks up at him (`way` -1 = to the left).
static func dog_sits(ci: CanvasItem, o: Vector2, s: float, t: float, dark: bool = false, way: float = 1.0) -> void:
	dog_sit(_dog, t)
	dog(ci, _dog, o, Vector2(s * way, 0.0), Vector2(0.0, s), dark)
