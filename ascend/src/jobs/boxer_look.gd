extends RefCounted
## 권투선수 — his headgear and his gloves, and nothing else. All static: the job, its cards, the job that took
## one of his legacies and the effects draw the same glove.
##
## Every shape is one smooth outline authored in its own small space and laid on a basis of two axes, so
## nothing here allocates per frame. The job's moss green, its bright sibling, white, one ink line. The face
## stays free: the headgear closes over the brow, the ear and the back of the head.
##
## THE GLOVES TELL HIS TRAIT. Every blow that lands fills them a little further with the bright green, from the
## wrist to the knuckles; full = he is as fast as he gets.

const LINE := 2.8

# --- the headgear: x = forward, y = up, px from the centre of the head (radius 11) -------------------------------
## The whole of it: over the brow, over the crown, down the back of the head and forward again as the cheek pad.
static var SHELL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(12.6, 5.8), Vector2(15.8, 8.4), Vector2(13.6, 12.6), Vector2(6.6, 15.4), Vector2(-2.6, 15.8), Vector2(-10.6, 12.2),
	Vector2(-15.0, 4.6), Vector2(-14.8, -4.4), Vector2(-11.4, -10.6), Vector2(-7.0, -12.8), Vector2(-3.2, -10.2), Vector2(-3.4, -4.6),
	Vector2(-1.6, 2.6), Vector2(5.0, 5.8),
]), 3)
## The pad: a fat roll round the brow and down over the ear. What is left free above it is the white crown.
static var PAD_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(12.6, 5.8), Vector2(15.8, 8.4), Vector2(13.4, 12.4), Vector2(6.4, 12.2), Vector2(-1.6, 9.8), Vector2(-8.4, 5.6),
	Vector2(-14.6, 0.2), Vector2(-14.4, -5.6), Vector2(-11.4, -10.6), Vector2(-7.0, -12.8), Vector2(-3.2, -10.2), Vector2(-3.4, -4.6),
	Vector2(-1.6, 2.6), Vector2(5.0, 5.8),
]), 3)

# --- the glove: x = along the forearm from the wrist, y = toward the thumb; px ---------------------------------------
static var MITT_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.0, -6.2), Vector2(5.4, -9.4), Vector2(12.0, -10.4), Vector2(18.6, -8.0), Vector2(21.8, -1.4), Vector2(20.2, 5.4),
	Vector2(14.6, 8.8), Vector2(7.6, 8.4), Vector2(2.0, 6.0),
]), 3)
static var THUMB_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(3.0, 5.0), Vector2(5.4, 10.0), Vector2(10.4, 12.8), Vector2(15.2, 11.8), Vector2(16.0, 8.4), Vector2(12.4, 6.2), Vector2(7.6, 3.8),
]), 3)
static var CUFF_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-6.0, -5.0), Vector2(-2.0, -5.4), Vector2(2.2, -6.8), Vector2(3.6, 0.0), Vector2(2.2, 6.6), Vector2(-2.0, 5.2), Vector2(-6.0, 4.8), Vector2(-6.8, 0.0),
]), 3)
const MITT_X0 := 0.0
const MITT_X1 := 22.0
## The middle of the glove, from the wrist.
const MID := 11.0

static var _clip: PackedVector2Array = PackedVector2Array()


static func headgear(ci: CanvasItem, j: Rig.Joints, awake: bool) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var k := j.s * (1.1 if awake else 1.0)
	var up := ax * k
	var fw := Vector2(-ax.y, ax.x) * k
	var c := SkinLook.brow(j.p[Rig.J_HEAD], up * 0.4 - fw * 1.6, 1.0)
	var w := (3.2 if awake else LINE) * j.s
	Ink.form(ci, SHELL_U, c, fw, up, Pal.LIGHT, Pal.DARK, 0.0, Vector2(-4.0, 6.0))
	Ink.form(ci, PAD_U, c, fw, up, Pal.BOXER, Pal.DARK, w * 0.9, Vector2(-5.6, 5.6))
	Ink.form(ci, SHELL_U, c, fw, up, Color(0, 0, 0, 0), Pal.DARK, w)


## A glove on the fist at `h`, the forearm pointing along `d` (unit). `ks` = its size, `kx` > 1 = stretched along
## the blow. `fill` 0 .. 1 = how far the bright green has come. `way` -1 = the thumb on the other side.
static func glove(ci: CanvasItem, h: Vector2, d: Vector2, ks: float, kx: float = 1.0, fill: float = 0.0, lw: float = LINE, way: float = 1.0) -> void:
	var bx := d * ks * kx
	var by := Vector2(d.y, -d.x) * ks * way / sqrt(kx)
	Ink.form(ci, CUFF_U, h, bx, by, Pal.LIGHT, Pal.DARK, lw * 0.85)
	_part(ci, MITT_U, Vector2(11.0, 0.0), h, bx, by, fill, lw)
	_part(ci, THUMB_U, Vector2(10.4, 8.6), h, bx, by, fill, lw * 0.85)


static func _part(ci: CanvasItem, pts: PackedVector2Array, mid: Vector2, h: Vector2, bx: Vector2, by: Vector2, fill: float, lw: float) -> void:
	var full := fill >= 0.995
	Ink.form(ci, pts, h, bx, by, Pal.BOXER_B if full else Pal.BOXER, Pal.DARK, 0.0, mid, 1)
	if not full and fill > 0.02:
		# the part filled so far: the same outline with everything beyond the level pressed back to it
		var n := pts.size()
		var level := lerpf(MITT_X0, MITT_X1, fill)
		if level > pts[0].x + 1.0:
			if _clip.size() != n:
				_clip.resize(n)
			for i in n:
				_clip[i] = Vector2(minf(pts[i].x, level), pts[i].y)
			Ink.form(ci, _clip, h, bx, by, Pal.BOXER_B, Pal.DARK, 0.0, Vector2(minf(mid.x, lerpf(pts[0].x, level, 0.6)), mid.y), 1)
	Ink.form(ci, pts, h, bx, by, Color(0, 0, 0, 0), Pal.DARK, lw)
