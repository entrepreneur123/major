extends RefCounted
## 해커 — what he wears and carries: headphones and laptop. All static: the job, its cards and the sub-job copy
## draw the same ones. (Keys, pointers and torn windows are pages of his book: tools/fx/jobs/hacker.py.)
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

## With a face on (SkinLook.faced) the cup sits further back, on the rim of his head, so that both his eyes stay free;
## the arm of the microphone runs along his jaw, below the mouth.
const CUP_BACK := -4.6
static var BAND_F: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-10.0, 6.0), Vector2(-9.8, 10.6), Vector2(-5.8, 14.8), Vector2(0.4, 16.4), Vector2(6.0, 14.4), Vector2(9.0, 10.2), Vector2(9.4, 6.8),
]), 3)
static var MIC_F: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-6.6, -5.4), Vector2(-1.6, -9.4), Vector2(6.4, -9.2), Vector2(12.4, -4.8),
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

# --- on the figure ----------------------------------------------------------------------------------------------------

static func headphones(ci: CanvasItem, j: Rig.Joints, awake: float) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := j.p[Rig.J_HEAD]
	var face := SkinLook.faced()
	Ink.line_form(ci, BAND_F if face else BAND_U, c, fw, up, 3.4 * j.s, Pal.DARK, 2.8 * j.s)
	if awake > 0.01:
		Ink.line_form(ci, MIC_F if face else MIC_U, c + fw * (-2.0 * (1.0 - awake)), fw * awake, up * awake, 2.4 * j.s, Pal.DARK, 2.4 * j.s)
		Ink.disc(ci, c + (fw * 13.6 + up * -3.6) * awake, 3.0 * j.s, Pal.DARK)
	Ink.form(ci, CUP_U, SkinLook.brow(c, fw, CUP_BACK), fw, up, Pal.HACKER, Pal.DARK, LINE * j.s, Vector2(-4.8, -0.4))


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


## The headphones round the neck of somebody else.
static func neck(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := j.s
	var c := j.p[Rig.J_NECK] + Vector2(0.5, 3.0) * s
	Ink.bow(ci, c + Vector2(-8.5, -4.5) * s, c + Vector2(-5.0, 6.5) * s, c + Vector2(6.0, 5.0) * s, 4.2 * s, Pal.DARK)
	Ink.form(ci, CUP_U, c + Vector2(9.4, 3.4) * s, Vector2(0.74, 0.12) * s, Vector2(0.12, -0.74) * s, Pal.HACKER, Pal.DARK, 2.4 * s, Vector2(-4.0, -0.4))
