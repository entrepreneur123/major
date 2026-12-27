extends RefCounted
## 조련사 — his drawings and nothing else: the ranger hat, the throwing disc and the dog. All static: the job,
## its cards, the sub-job copy, the disc in the air and the pack of his skill draw the same ones.
##
## Every shape is authored once as a smooth outline in its own small space and laid on a basis of two axes,
## so nothing here allocates per frame. Ink, white and the job's sage pair; one ink line.
##
## THE HAT is not the chain man's: his is a thin sloping brim under a round crown; this one is low and flat
## on top and its broad brim is rolled up at the sides.
## THE DOGS are drawn with the brush, in parts (tools/fx/jobs/_dogs.py): back, tail, legs, ears and tongue are strokes
## laid along the way they have just now, head and chops are pictures that turn. A pose is a row of numbers (the D_
## channels), so the few key poses blend into each other and no drawing is ever swapped for another but the eyes; the run
## is made of sines. Five breeds: the same poses on other legs, another back, another head.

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

# --- the dogs ---------------------------------------------------------------------------------------------------------
# x = forward, y = down, px from the ground under its middle (scale 1: about 45 px to the top of its head)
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
const D_CURL := 10                 # ... and how much it bends up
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
const D_TONG := 23                 # its tongue: 0 = in .. 1 = all the way out
const D_EAR2 := 24                 # how far the tips of the ears and of the tail are behind the rest of them, degrees
const D_TAIL2 := 25
const D_N := 26

static var D_STAND := _pose([-12.5, -17.0, 11.0, -18.0, 0.5, 8.0, -12.5, 0.0, 0.0, 48.0, 7.0,
	12.0, 0.0, 7.0, 0.0, -13.0, 0.0, -18.0, 0.0, 0.0, -3.4, 0.0, 0.0])
static var D_SIT := _pose([-9.5, -6.0, 5.0, -20.5, 3.4, 5.6, -13.0, -4.0, 0.0, 14.0, 9.0,
	8.6, 0.0, 4.2, 0.0, 1.4, 0.0, -1.8, 0.0, 0.0, -1.0, -8.6, 0.0])
## Down on its elbows before a jump, and the jump with its mouth open.
static var D_CROUCH := _pose([-13.0, -16.0, 10.0, -9.5, -1.0, 9.0, -7.0, 6.0, -8.0, 74.0, 6.0,
	19.0, 0.0, 15.0, 0.0, -13.0, 0.0, -17.0, 0.0, 0.15, -4.0, 0.0, 0.0])
static var D_LEAP := _pose([-14.0, -15.0, 11.0, -21.0, -1.6, 11.5, -9.0, -12.0, 96.0, -6.0, 5.0,
	24.0, -15.0, 21.0, -10.0, -29.0, -5.0, -31.0, -10.0, 1.0, -1.0, 3.0, 15.0])
static var D_BITE := _pose([-13.0, -21.0, 11.0, -17.0, 3.6, 11.0, -6.0, 14.0, 62.0, 40.0, 7.0,
	16.0, -4.0, 12.0, -7.0, -17.0, -6.0, -22.0, -3.0, 0.1, -3.0, 1.0, 12.0])

# THE BREEDS: the hand of the drawings (tools/fx/jobs/_dogs.py), and what makes one of them move unlike the next.
const BREEDS := 5                  # hound, watchdog, sausage, mop, bulldog
const B_LEG := 0                   # length of its legs, x the pose's
const B_LONG := 1                  # px its rump is further back
const B_NECK := 2                  # length of its neck, x the pose's
const B_HEAD := 3                  # size of its head
const B_RUMP := 4                  # half the height of its body behind and in front, px: it never sinks into the floor
const B_CHEST := 5
const B_BEAT := 6                  # how fast its legs go ...
const B_REACH := 7                 # ... how far they reach out ...
const B_HOP := 8                   # ... and how high it jumps with every stride
const B_TONG := 9                  # how far its tongue hangs out of it when it runs
const B_EX := 10                   # the root of the ear, px from the middle of the head ...
const B_EY := 11
const B_EA := 12                   # ... which way it stands by itself, degrees (0 = hangs, 180 = pricked) ...
const B_EK := 13                   # ... how much the wind does to it ...
const B_LIMP := 14                 # ... and to its tip
const B_FAR := 15                  # the other ear, px further forward
const B_WAG := 16                  # how much its tail bends (a rolled up one hardly does)
const B_THICK := 17                # 1 = thick legs and big paws
static var BREED: Array[PackedFloat32Array] = [
	PackedFloat32Array([1.00, 0.0, 1.0, 1.00, 6.6, 7.4, 1.00, 1.0, 1.0, 1.0, -2.6, -6.6, 6.0, 1.0, 1.0, 2.0, 1.0, 0.0]),
	PackedFloat32Array([1.12, 0.0, 1.0, 0.98, 6.6, 7.4, 0.95, 1.12, 1.0, 0.0, -3.4, -7.4, 160.0, -0.5, 0.2, 5.4, 0.15, 0.0]),
	PackedFloat32Array([0.62, 10.5, 0.8, 0.98, 6.2, 6.8, 1.25, 0.8, 0.7, 0.7, -3.6, -4.6, 8.0, 1.0, 1.0, 1.6, 1.0, 0.0]),
	PackedFloat32Array([0.94, 1.0, 0.9, 1.00, 7.8, 8.6, 0.86, 1.0, 1.6, 1.0, -5.0, -7.0, 14.0, 0.8, 0.9, 1.0, 1.0, 0.0]),
	PackedFloat32Array([0.82, -1.0, 0.72, 1.04, 6.8, 8.6, 1.10, 0.78, 0.55, 1.0, -5.4, -9.4, 34.0, 0.6, 0.5, 9.0, 0.5, 1.0]),
]
## What the middle tone of each is: its own, and that of the next one of the same breed in a pack.
static var COAT: Array[Color] = [Pal.TAMER, Pal.FISHER_B, Pal.KNIGHT, Pal.TAMER_B, Pal.MID]
static var COAT_2: Array[Color] = [Pal.KNIGHT, Pal.TAMER, Pal.FISHER, Pal.FISHER_B, Pal.TAMER]

static var A_HEAD := Brush.art(&"tamer", &"dog_head")
static var A_JAW := Brush.art(&"tamer", &"dog_jaw")
static var A_TONGUE := Brush.art(&"tamer", &"dog_tongue")
static var A_EAR := Brush.art(&"tamer", &"dog_ear")
static var A_BODY := Brush.art(&"tamer", &"dog_body")
static var A_TAIL := Brush.art(&"tamer", &"dog_tail")
static var A_LEG := Brush.art(&"tamer", &"dog_leg")
static var A_PAW := Brush.art(&"tamer", &"dog_paw")

enum { CALM, GLAD, FIERCE }        # its face

static var _way4: PackedVector2Array = _room(4)
static var _way8: PackedVector2Array = _room(8)
static var _buf: PackedVector2Array = PackedVector2Array()
static var _dog: PackedFloat32Array = row()


static func row() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(D_N)
	return out


static func _pose(v: Array[float]) -> PackedFloat32Array:
	var out := PackedFloat32Array(v)
	while out.size() < D_N:
		out.append(0.0)
	return out


static func _room(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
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
static func dog_run(out: PackedFloat32Array, ph: float, amp: float, breed: int) -> void:
	dog_copy(out, D_STAND)
	var b := BREED[breed]
	var c := cos(ph)
	var s := sin(ph)
	var hop := b[B_HOP]
	var reach := 17.0 * b[B_REACH]
	out[D_HX] -= 2.6 * c * amp
	out[D_SX] += 3.0 * c * amp
	out[D_HY] += (3.0 * s) * amp
	out[D_SY] -= (3.4 * s + 1.0) * amp
	out[D_BOW] -= 5.0 * c * amp
	out[D_NX] += (3.0 + 1.6 * c) * amp
	out[D_NY] += (4.0 + 2.2 * s) * amp
	out[D_NR] += (-3.0 + 7.0 * s) * amp
	# the ears and the tail are a beat behind the body, their tips another one
	out[D_EAR] = (58.0 + 30.0 * hop * sin(ph - 1.1)) * amp
	out[D_EAR2] = 44.0 * sin(ph - 2.3) * amp
	out[D_TAIL] = lerpf(out[D_TAIL], 22.0 + 20.0 * sin(ph - 0.8), amp)
	out[D_TAIL2] = 34.0 * sin(ph - 2.0) * amp
	out[D_TONG] = b[B_TONG] * amp
	out[D_JAW] = b[B_TONG] * (0.42 + 0.14 * s) * amp
	for i in 2:
		var p1 := ph - 0.55 * float(i)
		out[D_F1X + 2 * i] = lerpf(out[D_F1X + 2 * i], 11.0 + reach * cos(p1), amp)
		out[D_F1Y + 2 * i] = minf(0.0, sin(p1)) * 9.0 * amp
		var p2 := ph - 0.35 - 0.55 * float(i)
		out[D_H1X + 2 * i] = lerpf(out[D_H1X + 2 * i], -12.0 - reach * cos(p2), amp)
		out[D_H1Y + 2 * i] = -maxf(0.0, sin(p2)) * 8.0 * amp
	out[D_LIFT] = 5.5 * hop * absf(c) * amp


## Sitting: it breathes, the tail wags on the floor, now and then it tilts its head, and now and then it pants.
static func dog_sit(out: PackedFloat32Array, t: float) -> void:
	dog_copy(out, D_SIT)
	out[D_SY] += sin(t * 3.0) * 0.6
	out[D_NY] += sin(t * 3.0 - 0.7) * 0.7
	out[D_TAIL] += sin(t * 11.0) * 15.0
	out[D_TAIL2] = sin(t * 11.0 - 1.3) * 24.0
	var u := fposmod(t + 1.3, 3.7)
	if u < 1.1:
		var k := sin(clampf(u / 1.1, 0.0, 1.0) * PI)
		out[D_NR] -= 15.0 * k
		out[D_EAR] += 12.0 * k
		out[D_EAR2] = -20.0 * cos(clampf(u / 1.1, 0.0, 1.0) * PI) * k
	var h := smoothstep(0.0, 0.35, fposmod(t, 7.4) - 3.4) - smoothstep(0.0, 0.3, fposmod(t, 7.4) - 6.4)
	if h > 0.0:
		out[D_TONG] = h * (0.85 + 0.15 * sin(t * 15.0))
		out[D_JAW] = h * (0.42 + 0.1 * sin(t * 15.0))
		out[D_NY] += h * 0.5 * sin(t * 15.0)


## Its face while it sits: it blinks, and when it pants it shuts its eyes for joy.
static func sit_mood(t: float) -> int:
	var u := fposmod(t, 7.4)
	return GLAD if (u > 3.6 and u < 6.5) or fposmod(t + 1.0, 2.9) < 0.11 else CALM


## His own dog is of one breed for the whole run (the seed of the run is saved with it), the second one of another.
static func mine(second: bool = false) -> int:
	var b := absi(hash([G.seed_base, &"dog"])) % BREEDS
	return (b + 1 + absi(hash([G.seed_base, &"dog2"])) % (BREEDS - 1)) % BREEDS if second else b


## The dog standing on the ground point `o` on the basis (bx, by): bx.x < 0 mirrors it.
static func dog(ci: CanvasItem, ps: PackedFloat32Array, o: Vector2, bx: Vector2, by: Vector2, breed: int, coat: Color, mood: int = CALM) -> void:
	var b := BREED[breed]
	var k := by.length()
	var side := k if bx.x * by.y - bx.y * by.x >= 0.0 else -k          # the drawings' upper edge stays the upper one
	var leg := b[B_LEG]
	o -= by * ps[D_LIFT]
	var hip := o + bx * (ps[D_HX] - b[B_LONG]) + by * minf(ps[D_HY] * leg, -b[B_RUMP])
	var sh := o + bx * ps[D_SX] + by * minf(ps[D_SY] * leg, -b[B_CHEST])
	var bend := (bx * ps[D_KX] + by * ps[D_KY]) * leg
	var rump := bx * b[B_LONG]
	_bent(ci, A_TAIL, breed, hip, PI + deg_to_rad(ps[D_TAIL]), deg_to_rad(ps[D_CURL] * 4.0 + ps[D_TAIL2]) * b[B_WAG], bx, by, -side, coat)
	# the legs: they come out from under the body
	var th := int(b[B_THICK])
	_leg(ci, hip, o - rump + bx * ps[D_H2X] + by * ps[D_H2Y], bend, bx, by, k, 1, th, ps[D_LIFT] - ps[D_H2Y])
	_leg(ci, sh, o + bx * ps[D_F2X] + by * ps[D_F2Y], -bend * 0.25, bx, by, k, 0, th, ps[D_LIFT] - ps[D_F2Y])
	_leg(ci, hip, o - rump + bx * ps[D_H1X] + by * ps[D_H1Y], bend, bx, by, k, 1, th, ps[D_LIFT] - ps[D_H1Y])
	_leg(ci, sh, o + bx * ps[D_F1X] + by * ps[D_F1Y], -bend * 0.25, bx, by, k, 0, th, ps[D_LIFT] - ps[D_F1Y])
	# the back and the neck: one stroke from the rump to the head
	var c := sh + (bx * ps[D_NX] + by * ps[D_NY]) * b[B_NECK]
	var top := (hip + sh) * 0.5 - by * ps[D_BOW] * 2.0
	var w := _way8
	w[1] = hip
	w[2] = hip.lerp(top, 0.35).lerp(top.lerp(sh, 0.35), 0.35)
	w[3] = hip.lerp(top, 0.68).lerp(top.lerp(sh, 0.68), 0.68)
	w[0] = hip - (w[2] - hip).normalized() * 7.5 * k
	# (round the shoulder, not through it: no corner in the line of its neck)
	var from := top.lerp(sh, 0.8)
	var to := sh.lerp(c, 0.6)
	w[4] = from.lerp(sh, 0.3).lerp(sh.lerp(to, 0.3), 0.3)
	w[5] = from.lerp(sh, 0.68).lerp(sh.lerp(to, 0.68), 0.68)
	w[6] = to
	w[7] = c
	Brush.lay(ci, A_BODY, 0, breed, w, _high(A_BODY, breed) * side, coat)
	# the head
	var na := deg_to_rad(ps[D_NR])
	var hx := (bx * cos(na) + by * sin(na)) * b[B_HEAD]
	var hy := (by * cos(na) - bx * sin(na)) * b[B_HEAD]
	var root := c + hx * b[B_EX] + hy * b[B_EY]
	var ea := PI * 0.5 + deg_to_rad(b[B_EA] + ps[D_EAR] * b[B_EK])
	var et := deg_to_rad(ps[D_EAR2]) * b[B_LIMP]
	_bent(ci, A_EAR, breed, root + hx * b[B_FAR], ea + 0.12, et, hx, hy, side, coat)
	var ja := deg_to_rad(38.0) * ps[D_JAW]
	var jx := hx * cos(ja) + hy * sin(ja)
	var jy := hy * cos(ja) - hx * sin(ja)
	var at := c + hx * 1.6 + hy * 2.5
	Brush.stamp(ci, A_JAW, 0, breed, at, jx, jy, coat)
	if ps[D_TONG] > 0.05:
		# out over its lower chops: it hangs, and the wind that lifts the ears lifts it too
		_bent(ci, A_TONGUE, 0, at + jx * 8.0 - jy * 0.5, ja + 0.35, 1.5 + deg_to_rad(ps[D_EAR] + ps[D_EAR2]) * 0.8, hx, hy, side, Pal.MAGIC_B, ps[D_TONG])
	Brush.stamp(ci, A_HEAD, mood, breed, c, hx, hy, coat)
	_bent(ci, A_EAR, breed, root, ea, et, hx, hy, side, coat)


## How high a stroke of the book lies, px (its page is measured in px of the game).
static func _high(a: Brush.Art, hand: int) -> float:
	var k := hand * a.frames * 8
	return a.at[k + 7] - a.at[k + 5]


## A stroke that is held by its root at `o` and sets out along `ang` (rad, 0 = forward, PI / 2 = down in the basis bx, by),
## turned by `turn` more until its tip. `much` 0..1 = how much of it is out.
static func _bent(ci: CanvasItem, a: Brush.Art, hand: int, o: Vector2, ang: float, turn: float, bx: Vector2, by: Vector2, side: float, col: Color, much: float = 1.0) -> void:
	var i := hand * a.frames * 8
	var x0 := a.at[i + 4]
	var step := (a.at[i + 6] - x0) * much / 3.0
	var w := _way4
	var q := o + (bx * cos(ang) + by * sin(ang)) * x0
	w[0] = q
	for n in 3:
		var g := ang + turn * float(n) * 0.5
		q += (bx * cos(g) + by * sin(g)) * step
		w[n + 1] = q
	Brush.lay(ci, a, 0, hand, w, (a.at[i + 7] - a.at[i + 5]) * side, col)


## A leg from `a` to the ankle `e`, and its paw: flat on the floor, `air` px above it it hangs after the leg.
static func _leg(ci: CanvasItem, a: Vector2, e: Vector2, bend: Vector2, bx: Vector2, by: Vector2, k: float, hind: int, hand: int, air: float) -> void:
	var m := (a + e) * 0.5 + bend * 2.0
	var ankle := e - by * 1.6
	var w := _way4
	w[0] = a
	w[1] = a.lerp(m, 0.36).lerp(m.lerp(ankle, 0.36), 0.36)
	w[2] = a.lerp(m, 0.7).lerp(m.lerp(ankle, 0.7), 0.7)
	w[3] = ankle
	Brush.lay(ci, A_LEG, hind, hand, w, _high(A_LEG, hand) * k, Pal.DARK)
	var px := bx
	var py := by
	if air > 1.0:
		var d := (ankle - w[2]).normalized() * bx.length()
		px = bx.lerp(d, clampf((air - 1.0) / 7.0, 0.0, 0.85)).normalized() * bx.length()
		py = Vector2(-px.y, px.x) if bx.x >= 0.0 else Vector2(px.y, -px.x)
	Brush.stamp(ci, A_PAW, 0, hand, ankle, px, py, Pal.DARK)


## The dog of a picture of him (cards, codex): it sits by his side and looks up at him (`way` -1 = to the left).
static func dog_sits(ci: CanvasItem, o: Vector2, s: float, t: float, second: bool = false, way: float = 1.0) -> void:
	dog_sit(_dog, t)
	var b := mine(second)
	dog(ci, _dog, o, Vector2(s * way, 0.0), Vector2(0.0, s), b, COAT[b], sit_mood(t))
