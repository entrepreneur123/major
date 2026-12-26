extends RefCounted
## 해커 — his drawings (headphones, laptop) and the two shapes everything of his is made of: the MOUSE
## CURSOR and the little empty WINDOW with an x. All static: the job, its cards, the sub-job copy and the
## effects draw the same ones.
##
## Every shape is authored once in its own small space and placed on a basis of two axes, so nothing here
## allocates per frame. White, one grey, the job's green; one ink line.
##
## THE LAPTOP is held by the back hand: `weapon_dir(false)` is the way its keyboard lies (from him to the
## hinge). The LID is keyed like a weapon of the front hand, which holds nothing: `weapon_dir(true)` is the
## way the screen stands on the hinge. So a clip opens, tips and slams it like any other limb.

const LINE := 2.8

# --- the headphones: x = forward, y = up, px from the centre of the head (radius 11) ---------------------------
## The band: slim, from the ear up over the crown with a little air under it, and down onto the far side of the head.
static var BAND_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-6.0, 6.0), Vector2(-6.8, 11.0), Vector2(-3.6, 15.0), Vector2(1.6, 16.2), Vector2(6.4, 14.0), Vector2(9.0, 10.0), Vector2(9.4, 6.8),
]), 3)
## The ear cup: a soft thick bean, a little taller than wide.
static var CUP_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-9.6, -0.4), Vector2(-9.0, 4.2), Vector2(-5.6, 6.6), Vector2(-1.8, 5.2), Vector2(-0.2, 1.0), Vector2(-0.5, -3.8),
	Vector2(-3.0, -7.2), Vector2(-6.6, -7.4), Vector2(-9.0, -4.6),
]), 3)
## The microphone arm (awakened): from the cup along the cheek to the mouth; its end is a small bud.
static var MIC_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-2.0, -4.6), Vector2(2.6, -7.0), Vector2(7.8, -6.8), Vector2(12.4, -4.2),
]), 3)

# --- the laptop ----------------------------------------------------------------------------------------------------
## A panel: a flat board with soft corners, 0 .. 1 along both sides.
static var PANEL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.14, 0.01), Vector2(0.5, -0.01), Vector2(0.86, 0.01), Vector2(0.99, 0.09), Vector2(1.01, 0.5), Vector2(0.99, 0.91),
	Vector2(0.85, 0.99), Vector2(0.5, 1.01), Vector2(0.15, 0.99), Vector2(0.01, 0.90), Vector2(-0.01, 0.5), Vector2(0.01, 0.10),
]), 3)
const BASE_L := 27.0                 # px from its near edge to the hinge
const LID_H := 23.0
const DEPTH := Vector2(-10.0, 8.0)   # the far side of it, seen from a little behind him (along the keys, up)

# --- the mouse cursor: x = the way it points, its tip at 0 -----------------------------------------------------------
## The plain arrow pointer. Straight edges, corners a touch soft.
static var CURSOR_U: PackedVector2Array = _cursor()
const CURSOR_C := Vector2(-12.5, 0.0)    # the point all of its outline is seen from
const CURSOR_L := 20.0               # px from its tip to the end of its tail, at size 1

# --- the window ------------------------------------------------------------------------------------------------------------
## A box drawn by hand: its corners are round by the same few px whatever its size, and no side is quite
## straight. One buffer, laid again for every window.
static var _box: PackedVector2Array = _new_box(16)
static var _strip: PackedVector2Array = _new_box(9)


static func _new_box(n: int) -> PackedVector2Array:
	var b := PackedVector2Array()
	b.resize(n)
	return b


## Lays the outline of a box round `c` into _box; `r` = its corners.
static func _lay(c: Vector2, half: Vector2, r: float) -> void:
	r = minf(r, minf(half.x, half.y) * 0.8)
	var bow := minf(1.6, half.y * 0.1)
	for i in 4:
		var sx := 1.0 if i == 1 or i == 2 else -1.0        # top left, top right, bottom right, bottom left
		var sy := -1.0 if i < 2 else 1.0
		var k := c + Vector2(sx * half.x, sy * half.y)
		var into := Vector2(0.0, -sy * r) if i % 2 == 0 else Vector2(-sx * r, 0.0)
		var out := Vector2(-sx * r, 0.0) if i % 2 == 0 else Vector2(0.0, -sy * r)
		_box[i * 4] = k + into
		_box[i * 4 + 1] = k + (into + out) * 0.29
		_box[i * 4 + 2] = k + out
		var side := Vector2(0.0, -bow * 0.6) if i == 0 else (Vector2(bow, 0.0) if i == 1 else (Vector2(0.0, bow) if i == 2 else Vector2(-bow * 0.7, 0.0)))
		_box[i * 4 + 3] = c + (Vector2(0.06 * half.x, -half.y) if i == 0 else (Vector2(half.x, 0.1 * half.y) if i == 1 else (Vector2(-0.1 * half.x, half.y) if i == 2 else Vector2(-half.x, -0.05 * half.y)))) + side


static func _cursor() -> PackedVector2Array:
	var raw := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 16.6), Vector2(4.0, 13.0), Vector2(6.8, 19.4), Vector2(9.7, 18.1),
		Vector2(6.9, 11.9), Vector2(12.1, 11.6)])
	var axis := Vector2(8.2, 18.7).angle()          # from its tip to the end of its tail
	var out := PackedVector2Array()
	for q in raw:
		var r := q.rotated(-axis)                   # tail along +x ...
		out.append(Vector2(-r.x, -r.y))             # ... so the tip looks along +x
	return out


# --- on the figure ----------------------------------------------------------------------------------------------------

static func headphones(ci: CanvasItem, j: Rig.Joints, awake: float) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := j.p[Rig.J_HEAD]
	Ink.line_form(ci, BAND_U, c, fw, up, 3.4 * j.s, Pal.DARK, 2.8 * j.s)
	if awake > 0.01:
		Ink.line_form(ci, MIC_U, c + fw * (-2.0 * (1.0 - awake)), fw * awake, up * awake, 2.4 * j.s, Pal.DARK, 2.4 * j.s)
		Ink.disc(ci, c + (fw * 13.6 + up * -3.6) * awake, 3.0 * j.s, Pal.DARK)
	Ink.form(ci, CUP_U, c, fw, up, Pal.HACKER, Pal.DARK, LINE * j.s, Vector2(-4.8, -0.4))


## The laptop in the back hand. `second` 0..1: how far the awakened second screen has swung out. `tuck` 0..1:
## shut and flat under his arm, its lid toward us (the win gesture).
static func laptop(ci: CanvasItem, j: Rig.Joints, second: float, tuck: float = 0.0) -> void:
	laptop_at(ci, j.hand(false), j.weapon_dir(false), j.weapon_dir(true), j.s, second, tuck)


## `d` = along the keys toward the hinge, `lid` = from the hinge up the screen.
static func laptop_at(ci: CanvasItem, hand: Vector2, d: Vector2, lid: Vector2, s: float, second: float, tuck: float = 0.0) -> void:
	var n := Vector2(d.y, -d.x)                      # up off the keys
	var z := (d * DEPTH.x + n * DEPTH.y) * s
	var a := hand + (d * -11.0 + n * 4.0) * s        # near edge, his side
	var hinge := a + d * (BASE_L * s)
	var up := lid * (LID_H * s)
	if tuck > 0.0:
		# from the way it lies in front of him to a flat board behind his body, the hand on its front corner
		a = a.lerp(hand + Vector2(0.5, 6.0) * s, tuck)
		hinge = hinge.lerp(hand + Vector2(-25.0, 3.5) * s, tuck)
		z = z.lerp(Vector2(1.5, -19.0) * s, tuck)
		up = up.lerp(a - hinge, tuck)
		second = 0.0
	if second > 0.01:
		# the second screen: the two stand on one edge like the pages of a book, so it is the first one mirrored in
		# that edge. It folds away with the lid.
		var out := second * clampf((lid.dot(d) + 0.9) * 1.6, 0.0, 1.0)
		if out > 0.01:
			Ink.form(ci, PANEL_U, hinge, (lid * (2.0 * z.dot(lid)) - z) * out, up, Pal.HACKER_B, Pal.DARK, LINE * s, Vector2(0.5, 0.5), 1)
	# (tucked: its lower half shows under the lid as a white edge)
	Ink.form(ci, PANEL_U, a + Vector2(0.0, 4.0 * s * tuck), z, hinge - a, Pal.LIGHT, Pal.DARK, LINE * s, Vector2(0.5, 0.5), 1)
	# the keys: one grey patch
	if tuck <= 0.0:
		Ink.stroke(ci, a + z * 0.5 + d * (8.0 * s), a + z * 0.5 + d * (19.0 * s), 3.6 * s, Pal.MID)
	Ink.form(ci, PANEL_U, hinge, z, up, Pal.HACKER, Pal.DARK, LINE * s, Vector2(0.5, 0.5), 1)


# --- in the air ----------------------------------------------------------------------------------------------------------

## The pointer, its tip at `tip`, looking along the unit vector `d`; `k` = its size.
static func cursor(ci: CanvasItem, tip: Vector2, d: Vector2, k: float, fill: Color = Pal.LIGHT, lw: float = 2.6) -> void:
	var by := Vector2(-d.y, d.x) * k
	Ink.form(ci, CURSOR_U, tip, d * k, by, fill, Pal.DARK, lw, CURSOR_C, 1)


## An empty window with its middle at `c`, `half` = half its size; a strip on top with an x in its corner.
static func window(ci: CanvasItem, c: Vector2, half: Vector2, bar: float, col: Color, lw: float) -> void:
	bar = minf(bar, half.y * 2.0)
	_lay(c, half, 4.0)
	# the strip: the top corners of the box itself, closed under them
	var y := c.y - half.y + bar
	_strip[0] = _box[0]
	for i in 6:
		_strip[i + 1] = _box[i + 1]
	_strip[0].y = minf(_strip[0].y, y)
	_strip[6].y = minf(_strip[6].y, y)
	_strip[7] = Vector2(c.x + half.x, y)
	_strip[8] = Vector2(c.x - half.x, y)
	Ink.poly(ci, _strip, Vector2(c.x, y - bar * 0.5), col, 9, 1)
	Ink.stroke(ci, _strip[8], _strip[7], lw * 0.8, Pal.DARK)
	Ink.loop(ci, _box, lw, Pal.DARK, 16)
	var x := Vector2(c.x + half.x - bar * 0.72, y - bar * 0.48)
	var r := bar * 0.22
	Ink.stroke(ci, x + Vector2(-r, -r), x + Vector2(r, r), 2.6, Pal.LIGHT)
	Ink.stroke(ci, x + Vector2(-r, r), x + Vector2(r, -r), 2.6, Pal.LIGHT)


## The headphones round the neck of somebody else.
static func neck(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var c := j.p[Rig.J_NECK] + Vector2(0.5, 3.0) * s
	Ink.bow(ci, c + Vector2(-8.5, -4.5) * s, c + Vector2(-5.0, 6.5) * s, c + Vector2(6.0, 5.0) * s, 4.2 * s, Pal.DARK)
	Ink.form(ci, CUP_U, c + Vector2(9.4, 3.4) * s, Vector2(0.74, 0.12) * s, Vector2(0.12, -0.74) * s, Pal.HACKER, Pal.DARK, 2.4 * s, Vector2(-4.0, -0.4))
