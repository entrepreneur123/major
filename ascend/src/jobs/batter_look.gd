extends RefCounted
## 야구선수 — his cap, his bat and the ball, and nothing else. All static: the job, the job that took one of
## his legacies and the effects draw the same bat.
##
## Every shape is one smooth outline authored in its own small space and laid on a basis of two axes, so
## nothing here allocates per frame. White, the team navy, one ink line. The face stays free.

const LINE := 2.8

# --- the cap: x = forward, y = up, px from the centre of the head (radius 11) ---------------------------------
## The crown: it sits low at the nape, stands up at the forehead.
static var CROWN_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-13.2, 1.2), Vector2(-13.4, 6.6), Vector2(-9.8, 12.6), Vector2(-3.4, 16.2), Vector2(3.8, 16.6),
	Vector2(9.8, 13.6), Vector2(12.6, 8.4), Vector2(12.9, 4.4), Vector2(6.6, 4.9), Vector2(-0.4, 4.2), Vector2(-7.4, 2.2),
]), 3)
## Its front panel (the coloured part): the same edge, cut off by the seam that runs down from the top.
static var FRONT_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.4, 16.7), Vector2(3.8, 16.6), Vector2(9.8, 13.6), Vector2(12.6, 8.4), Vector2(12.9, 4.4), Vector2(6.6, 4.9),
	Vector2(-1.4, 4.1), Vector2(-2.6, 8.4), Vector2(-1.6, 12.8),
]), 3)
static var SEAM_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(0.4, 16.2), Vector2(-1.7, 12.6), Vector2(-2.6, 8.4), Vector2(-1.6, 4.4),
]), 3)
## The brim, a little bent at its end, and the longer one of the awakening.
static var BRIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(8.8, 7.8), Vector2(14.8, 8.0), Vector2(21.2, 7.0), Vector2(26.6, 4.6), Vector2(27.6, 2.4), Vector2(25.0, 2.0),
	Vector2(20.4, 3.2), Vector2(15.0, 3.7), Vector2(9.4, 3.3),
]), 3)
static var BRIM_AW: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(8.6, 8.4), Vector2(17.0, 9.0), Vector2(26.4, 7.8), Vector2(34.8, 4.0), Vector2(36.4, 1.2), Vector2(33.2, 0.8),
	Vector2(26.4, 2.9), Vector2(17.6, 3.7), Vector2(9.2, 3.1),
]), 3)

# --- the bat: x = along it from the fist, y = across; px ----------------------------------------------------------
const TIP := 46.0                # the round end, from the fist
const KNOB := -13.0
const GRIP := 7.6                # the second hand holds it this far down toward the knob
static var BAT_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-13.4, -2.7), Vector2(-10.6, -2.6), Vector2(-7.0, -1.9), Vector2(6.0, -2.1), Vector2(14.0, -3.0), Vector2(22.0, -4.7),
	Vector2(31.0, -5.6), Vector2(40.6, -5.6), Vector2(44.8, -4.4), Vector2(46.4, 0.1), Vector2(44.7, 4.6), Vector2(40.6, 5.7), Vector2(31.0, 5.5),
	Vector2(22.0, 4.6), Vector2(14.0, 3.0), Vector2(6.0, 2.1), Vector2(-7.0, 1.9), Vector2(-10.6, 2.6), Vector2(-13.4, 2.7), Vector2(-14.4, 0.0),
]), 3)
## The tape round its handle: a run of the bat's own width.
static var TAPE_U: PackedVector2Array = PackedVector2Array([
	Vector2(-13.2, -2.6), Vector2(-7.0, -1.9), Vector2(4.0, -2.0), Vector2(9.6, -2.4), Vector2(10.6, 0.0), Vector2(9.6, 2.4),
	Vector2(4.0, 2.0), Vector2(-7.0, 1.9), Vector2(-13.2, 2.6), Vector2(-14.3, 0.0),
])

# --- the ball ------------------------------------------------------------------------------------------------------
const BALL_R := 6.4
static var STITCH_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(0.50, -0.70), Vector2(0.18, -0.26), Vector2(0.18, 0.26), Vector2(0.50, 0.70),
]), 3)


static func cap(ci: CanvasItem, j: Rig.Joints, awake: bool) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := SkinLook.brow(j.p[Rig.J_HEAD], up, 1.4)
	Ink.form(ci, CROWN_U, c, fw, up, Pal.BATTER_B if awake else Pal.LIGHT, Pal.DARK, 0.0, Vector2(0.0, 9.0))
	Ink.form(ci, FRONT_U, c, fw, up, Pal.BATTER, Pal.DARK, 0.0, Vector2(5.0, 9.0))
	Ink.line_form(ci, SEAM_U, c, fw, up, 2.0 * j.s, Pal.DARK, 2.0 * j.s)
	Ink.form(ci, CROWN_U, c, fw, up, Color(0, 0, 0, 0), Pal.DARK, LINE * j.s)
	Ink.form(ci, BRIM_AW if awake else BRIM_U, c, fw, up, Pal.BATTER, Pal.DARK, LINE * j.s, Vector2(17.0, 5.0))


## The bat held at `h`, pointing along `d` (unit). `ks` = its size, `kl` = foreshortening along it.
static func bat(ci: CanvasItem, h: Vector2, d: Vector2, ks: float, awake: bool, lw: float = 2.6, kl: float = 1.0) -> void:
	var n := Vector2(-d.y, d.x)
	var k := ks * (1.2 if awake else 1.0)
	var bx := d * k * kl
	var by := n * k * (1.14 if awake else 1.0)
	Ink.form(ci, BAT_U, h, bx, by, Pal.LIGHT, Pal.DARK, 0.0, Vector2(20.0, 0.0), 1)
	Ink.form(ci, TAPE_U, h, bx, by, Pal.BATTER, Pal.DARK, 0.0, Vector2(-1.0, 0.0), 1)
	Ink.form(ci, BAT_U, h, bx, by, Color(0, 0, 0, 0), Pal.DARK, lw)
	if awake:
		# one band round the thick end
		Ink.stroke(ci, h + bx * 33.0 - by * 4.4, h + bx * 33.0 + by * 4.4, 3.4 * ks, Pal.BATTER)


## A bat that points at the floor is on its way round in front of him: it points at us too, so it is drawn
## shorter (and never goes into the ground).
static func short(d: Vector2) -> float:
	return lerpf(0.56, 1.0, smoothstep(0.08, 0.72, absf(atan2(d.x, d.y))))


## How far the end of the bat is from the fist.
static func reach(awake: bool) -> float:
	return TIP * (1.2 if awake else 1.0)


static func ball(ci: CanvasItem, c: Vector2, r: float, turn: float, lw: float = 2.4) -> void:
	Ink.disc(ci, c, r + lw * 0.5, Pal.DARK)
	Ink.disc(ci, c, r - lw * 0.5, Pal.LIGHT)
	var x := Vector2.from_angle(turn) * r
	var y := Vector2(-x.y, x.x)
	Ink.line_form(ci, STITCH_U, c, x, y, 1.7, Pal.BATTER, 1.7)
	Ink.line_form(ci, STITCH_U, c, -x, y, 1.7, Pal.BATTER, 1.7)
