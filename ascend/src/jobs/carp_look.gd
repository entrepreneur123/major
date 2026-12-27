extends RefCounted
## 목수 — his hard hat, his claw hammer, and the parts of the nail launcher he builds. All static: the job, its
## cards, the job that took one of his legacies and the effects draw the same things.
##
## Every shape is one smooth outline authored in its own small space and laid on a basis of two axes, so nothing
## here allocates per frame. White, one grey, his work-clothes blue, one ink line. The face stays free.

const LINE := 2.8

# --- the hard hat: x = forward, y = up, px from the centre of the head (radius 11) ------------------------------
## The shell ...
static var SHELL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-13.6, 4.0), Vector2(-13.6, 9.4), Vector2(-10.4, 15.0), Vector2(-4.0, 18.6), Vector2(4.4, 18.4), Vector2(10.8, 14.4),
	Vector2(13.8, 8.6), Vector2(13.6, 4.4), Vector2(5.0, 4.8), Vector2(-5.0, 4.2),
]), 3)
## ... and the raised rib that runs over the top of every such hat, seen from the side.
static var RIB_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-8.8, 15.4), Vector2(-7.0, 19.6), Vector2(-2.4, 21.8), Vector2(3.4, 21.8), Vector2(7.8, 19.4), Vector2(9.8, 14.8),
	Vector2(5.0, 16.4), Vector2(0.0, 16.9), Vector2(-5.0, 16.4),
]), 3)
## The small brim: hardly a lip behind, a short peak in front.
static var BRIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-15.6, 3.6), Vector2(-14.2, 5.8), Vector2(-5.0, 6.0), Vector2(6.0, 6.9), Vector2(14.0, 7.5), Vector2(19.4, 7.0), Vector2(21.2, 4.6),
	Vector2(18.4, 2.9), Vector2(12.0, 3.0), Vector2(4.0, 2.4), Vector2(-6.0, 1.6), Vector2(-14.8, 1.4),
]), 3)
## Awakened: a longer peak ...
static var BRIM_AW: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-17.4, 3.0), Vector2(-15.0, 6.0), Vector2(-5.0, 6.4), Vector2(6.0, 7.6), Vector2(16.0, 8.2), Vector2(24.6, 7.0), Vector2(27.2, 4.0),
	Vector2(22.8, 2.2), Vector2(13.0, 2.8), Vector2(4.0, 2.2), Vector2(-6.0, 1.4), Vector2(-15.4, 0.8),
]), 3)
## ... and the strap that holds it on: a thin one, down the cheek to the chin. (The face and its line stay free.)
static var BAND_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-7.6, 2.0), Vector2(-7.2, -3.4), Vector2(-4.8, -7.4), Vector2(-1.2, -10.0),
]), 3)

# --- the hammer: x = along the handle from the leading fist, y = toward the striking face ----------------------------
const HEAD := 37.0                # the middle of the head along the handle
const HEAD_AW := 53.0
const FACE := 18.0                # how far its face stands out
const BIG := 1.24                 # the awakened head is this much larger
## The wooden handle: thicker where it is held, thin in the neck, its end in the head. All of it, and the part
## beyond the leading fist: the rest is hidden by his hands, or drawn in front of them (GRIP_U).
static var HANDLE_U: PackedVector2Array = _handle(-15.8, HEAD + 2.0, 1.0)
static var HANDLE_1: PackedVector2Array = _handle(-3.4, HEAD + 2.0, 1.0)
static var HANDLE_AW: PackedVector2Array = _handle(-26.8, HEAD_AW + 2.0, 1.1)
static var HANDLE_AW1: PackedVector2Array = _handle(-3.4, HEAD_AW + 2.0, 1.1)
## The end his two hands hold, open toward the head.
static var GRIP_U: PackedVector2Array = _grip(-15.8, 1.0)
static var GRIP_AW: PackedVector2Array = _grip(-26.8, 1.1)
## The head, round its own middle: a flat face on a short neck, and the long claw bent back toward the hand.
static var HEAD_U: PackedVector2Array = _head()

# --- a nail: x = toward its point, y = across; px --------------------------------------------------------------------
const NAIL := 15.0

# --- the launcher: x = across, y = down, px; (0, 0) = the ground under its middle --------------------------------------
const PIVOT := Vector2(0.0, -42.0)
const MUZZLE := 38.0              # from the pivot to the end of the barrel
## The hopper on top, that the nails are poured into: wide above, narrow below. Round its own foot.
static var HOPPER_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-8.6, 0.0), Vector2(-9.4, -6.0), Vector2(-11.6, -12.4), Vector2(-12.6, -16.0), Vector2(-6.0, -17.0), Vector2(5.0, -16.4), Vector2(11.8, -15.4),
	Vector2(11.0, -11.6), Vector2(9.2, -6.0), Vector2(8.8, 0.4), Vector2(0.0, 1.4),
]), 3)
const HOP_TOP := -16.4
## The nails that stick out of it, head up: where they stand on its edge, how far they lean and how far they look out.
const HOP_NAILS: Array[Vector3] = [Vector3(-8.0, -0.46, 10.0), Vector3(-2.6, -0.12, 14.0), Vector3(3.2, 0.24, 11.0), Vector3(8.2, 0.52, 13.0)]
const HOP_FOOT := 1.2
## The barrel, from behind its pivot to the muzzle, along x; a thick lip at the end.
static var BARREL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-15.0, -6.6), Vector2(-5.0, -8.8), Vector2(12.0, -7.0), Vector2(28.0, -5.8), Vector2(29.8, -9.0), Vector2(37.0, -8.6), Vector2(38.2, 0.0),
	Vector2(37.2, 8.8), Vector2(29.8, 9.2), Vector2(28.0, 6.0), Vector2(12.0, 7.0), Vector2(-5.0, 8.6), Vector2(-15.0, 6.8), Vector2(-17.4, 0.0),
]), 3)

static var _clip: PackedVector2Array = PackedVector2Array()


static func _handle(butt: float, top: float, w: float) -> PackedVector2Array:
	return Ink.closed_curve(PackedVector2Array([
		Vector2(butt + 1.2, -2.6 * w), Vector2(minf(butt + 7.0, 1.0), -3.3 * w), Vector2(5.0, -2.5 * w), Vector2(16.0, -2.1 * w), Vector2(top - 6.0, -2.5 * w), Vector2(top - 1.0, -2.3 * w), Vector2(top, 0.0),
		Vector2(top - 1.0, 2.3 * w), Vector2(top - 6.0, 2.5 * w), Vector2(16.0, 2.3 * w), Vector2(5.0, 2.8 * w), Vector2(minf(butt + 7.0, 1.0), 3.3 * w), Vector2(butt + 1.2, 2.4 * w), Vector2(butt, 0.0),
	]), 3)


static func _grip(butt: float, w: float) -> PackedVector2Array:
	return Ink.open_curve(PackedVector2Array([
		Vector2(9.0, -2.4 * w), Vector2(3.0, -2.8 * w), Vector2(butt + 7.0, -3.3 * w), Vector2(butt + 1.2, -2.6 * w), Vector2(butt, 0.0), Vector2(butt + 1.2, 2.4 * w),
		Vector2(butt + 7.0, 3.3 * w), Vector2(3.0, 2.9 * w), Vector2(9.0, 2.6 * w),
	]), 3)


static func _head() -> PackedVector2Array:
	var out := PackedVector2Array()
	for part: PackedVector2Array in [
		# the face: a block with a flat end
		Ink.open_curve(PackedVector2Array([Vector2(-7.6, 11.0), Vector2(-8.2, 14.4), Vector2(-7.6, 18.0)]), 2),
		Ink.open_curve(PackedVector2Array([Vector2(-7.6, 18.0), Vector2(0.2, 19.0), Vector2(7.8, 17.8)]), 2),
		Ink.open_curve(PackedVector2Array([Vector2(7.8, 17.8), Vector2(8.2, 14.2), Vector2(7.4, 11.0)]), 2),
		# up the outside: the neck, the cheek, the back of the claw to its tip ...
		Ink.open_curve(PackedVector2Array([Vector2(7.4, 11.0), Vector2(4.4, 8.0), Vector2(5.6, 3.0), Vector2(5.8, -3.0), Vector2(4.2, -9.6), Vector2(-0.4, -15.2), Vector2(-7.6, -20.2)]), 3),
		Ink.open_curve(PackedVector2Array([Vector2(-7.6, -20.2), Vector2(-9.8, -19.6), Vector2(-9.2, -17.4)]), 2),
		# ... and back along its inside
		Ink.open_curve(PackedVector2Array([Vector2(-9.2, -17.4), Vector2(-5.2, -13.6), Vector2(-3.8, -8.6), Vector2(-5.8, -3.0), Vector2(-5.6, 3.0), Vector2(-4.4, 8.0), Vector2(-7.6, 11.0)]), 3),
	]:
		for i in part.size() - 1:
			out.append(part[i])
	return out


static func hat(ci: CanvasItem, j: Rig.Joints, awake: bool) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := SkinLook.brow(j.p[Rig.J_HEAD], up, 2.0)
	if awake:
		Ink.line_form(ci, BAND_U, c, fw, up, 2.6 * j.s, Pal.CARP, 2.6 * j.s)
	Ink.form(ci, SHELL_U, c, fw, up, Pal.CARP, Pal.DARK, LINE * j.s, Vector2(0.0, 10.0))
	Ink.form(ci, RIB_U, c, fw, up, Pal.CARP, Pal.DARK, 2.4 * j.s, Vector2(0.4, 18.6), 1)
	Ink.form(ci, BRIM_AW if awake else BRIM_U, c, fw, up, Pal.CARP, Pal.DARK, LINE * j.s, Vector2(3.0, 4.4), 1)


## The hammer with the leading fist at `h`: `along` = up the handle, `edge` = toward the striking face (length 1,
## less when it is seen squeezed), `s` = size, `cut` = without the end of the handle, that his hands are in front of.
static func hammer(ci: CanvasItem, h: Vector2, along: Vector2, edge: Vector2, s: float, awake: bool, lw: float = LINE, cut: bool = false) -> void:
	var bx := along * s
	var by := edge * s
	var n := Vector2(-along.y, along.x).normalized() * s
	var wood := HANDLE_AW1 if cut else HANDLE_AW
	if not awake:
		wood = HANDLE_1 if cut else HANDLE_U
	Ink.form(ci, wood, h, bx, n, Pal.LIGHT, Pal.DARK, 2.4 * s, Vector2(4.0, 0.0), 1)
	var k := BIG if awake else 1.0
	var o := h + bx * (HEAD_AW if awake else HEAD)
	Ink.form(ci, HEAD_U, o, bx * k, by * k, Pal.CARP if awake else Pal.MID, Pal.DARK, lw * s, Vector2(0.6, -4.0), 1)


## The end of the handle in front of the two hands that hold it, when the rest of the hammer is behind him.
static func grip(ci: CanvasItem, h: Vector2, along: Vector2, s: float, awake: bool) -> void:
	var u := GRIP_AW if awake else GRIP_U
	var bx := along * s
	var n := Vector2(-along.y, along.x).normalized() * s
	Ink.form(ci, u, h, bx, n, Pal.LIGHT, Color(0, 0, 0, 0), 0.0, Vector2(-6.0, 0.0), 1)
	Ink.line_form(ci, u, h, bx, n, 2.4 * s, Pal.DARK, 2.4 * s)


## A nail with its middle at `c`, pointing along `d` (unit).
static func nail(ci: CanvasItem, c: Vector2, d: Vector2, k: float, col: Color) -> void:
	var n := Vector2(-d.y, d.x)
	var a := c - d * NAIL * 0.5 * k
	Ink.taper(ci, a, c + d * NAIL * 0.5 * k, 3.6 * k, 1.6 * k, col)
	Ink.stroke(ci, a - n * 3.6 * k, a + n * 3.6 * k, 3.2 * k, col)


## The hopper with its foot at `o`; `level` = how full it is, 0 .. 1.
static func hopper(ci: CanvasItem, o: Vector2, bx: Vector2, by: Vector2, level: float, lw: float) -> void:
	var none := Color(0, 0, 0, 0)
	if level > 0.02:
		# (they sink with what is in it)
		for q in HOP_NAILS:
			var a := bx * q.x + by * (HOP_TOP + 5.0)
			var up := bx * sin(q.y) - by * cos(q.y)
			var tip := a + up * (5.0 + q.z * minf(1.0, level * 1.3))
			var n := Vector2(-up.y, up.x)
			Ink.stroke(ci, o + a, o + tip, 2.9, Pal.DARK)
			Ink.stroke(ci, o + tip - n * 3.7, o + tip + n * 3.7, 3.2, Pal.DARK)
	Ink.form(ci, HOPPER_U, o, bx, by, Pal.LIGHT, none, 0.0, Vector2(0.0, -9.0), 1)
	if level > 0.02:
		Ink.form(ci, filled(level), o, bx, by, Pal.CARP, none, 0.0, Vector2(0.0, lerpf(HOP_FOOT, HOP_TOP, level * 0.6)), 1)
	Ink.form(ci, HOPPER_U, o, bx, by, none, Pal.DARK, lw)


## The outline of what is in the hopper: the hopper itself, cut off at the level (one shared array).
static func filled(level: float) -> PackedVector2Array:
	var n := HOPPER_U.size()
	if _clip.size() != n:
		_clip.resize(n)
	var top := lerpf(HOP_FOOT, HOP_TOP, level)
	var half := lerpf(8.7, 9.3, clampf(-top / 6.0, 0.0, 1.0)) + lerpf(0.0, 2.6, clampf((-top - 6.0) / 9.0, 0.0, 1.0))
	for i in n:
		var q := HOPPER_U[i]
		_clip[i] = q if q.y >= top else Vector2(clampf(q.x, -half, half), top)
	return _clip


static func barrel(ci: CanvasItem, o: Vector2, bx: Vector2, by: Vector2, lw: float) -> void:
	Ink.form(ci, BARREL_U, o, bx, by, Pal.LIGHT, Pal.DARK, lw, Vector2(4.0, 0.0), 1)


## The three legs from `hub` (gun space) to their feet; `open` = 0 a closed bundle .. 1 standing.
static func leg(ci: CanvasItem, o: Vector2, bx: Vector2, by: Vector2, hub: Vector2, foot: Vector2, w: float) -> void:
	var a := o + bx * hub.x + by * hub.y
	var b := o + bx * foot.x + by * foot.y
	var m := (a + b) * 0.5 + bx * (foot.x - hub.x) * 0.10
	Ink.bow(ci, a, m, b, w, Pal.DARK)
