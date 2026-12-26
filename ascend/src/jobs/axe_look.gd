extends RefCounted
## 집행자 — his two drawings, the hood and the axe, and nothing else. All static: the job, its cards, the
## sub-job copy and the effects draw the same axe.
##
## Every shape is authored once as a smooth outline in its own small space and placed on a basis of two
## axes, so nothing here allocates per frame. White, one grey and the job's night indigo; one ink line.
##
## THE AXE TELLS HIS TRAIT. White blade: nothing waits. Indigo blade: he has just finished somebody off and
## his next swing is the harder one.

const LINE := 2.8

# --- the hood: x = forward, y = up, px from the centre of the head (radius 11) -------------------------------
## One closed line: up from the brow, over the crown into a soft point that flops back, down the nape, the
## hem over the shoulders, and back up along the edge of the opening. The face stays free.
## The point is drawn twice, hanging and blown back, and `wind` moves between the two (0 = he stands .. 1 =
## he runs). Awakened it is a long tail.
static var HOOD_A: PackedVector2Array = _hood([Vector2(-6.0, 19.0), Vector2(-13.0, 21.6), Vector2(-20.0, 21.0), Vector2(-26.0, 15.4), Vector2(-20.4, 14.0), Vector2(-16.2, 9.0)])
static var HOOD_B: PackedVector2Array = _hood([Vector2(-6.0, 19.0), Vector2(-13.4, 21.4), Vector2(-21.0, 23.4), Vector2(-29.6, 24.4), Vector2(-21.4, 16.6), Vector2(-16.2, 9.6)])
static var TAIL_A: PackedVector2Array = _hood([Vector2(-7.4, 20.0), Vector2(-17.4, 18.8), Vector2(-24.6, 8.0), Vector2(-29.0, -23.0), Vector2(-20.4, -4.0), Vector2(-15.6, 5.0)])
static var TAIL_B: PackedVector2Array = _hood([Vector2(-7.4, 20.0), Vector2(-22.0, 21.0), Vector2(-37.0, 19.0), Vector2(-55.0, 23.0), Vector2(-38.0, 10.0), Vector2(-20.0, 8.0)])
## The fill, in pieces that are each seen whole from their middle (the point itself is filled in strips).
static var FILL_TOP: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(11.4, 5.4), Vector2(9.4, 12.2), Vector2(2.8, 17.0), Vector2(-6.0, 19.0), Vector2(-13.0, 18.6), Vector2(-15.2, 10.0),
	Vector2(-14.4, 2.0), Vector2(-5.4, -1.0), Vector2(-3.2, 4.4), Vector2(3.0, 7.0),
]), 3)
static var FILL_BACK: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-14.8, 8.0), Vector2(-14.2, -4.0), Vector2(-14.8, -11.4), Vector2(-16.8, -17.2), Vector2(-7.0, -17.4), Vector2(2.2, -15.0),
	Vector2(1.8, -11.4), Vector2(-3.6, -7.0), Vector2(-5.4, -1.0), Vector2(-3.2, 4.4), Vector2(-8.0, 9.0),
]), 3)


static func _hood(point: Array[Vector2]) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(11.4, 5.4), Vector2(9.4, 12.2), Vector2(2.8, 17.0)])
	pts.append_array(PackedVector2Array(point))
	pts.append_array(PackedVector2Array([Vector2(-14.2, -4.0), Vector2(-14.8, -11.4), Vector2(-16.8, -17.2), Vector2(-7.0, -17.4),
		Vector2(2.2, -15.0), Vector2(1.8, -11.4), Vector2(-3.6, -7.0), Vector2(-5.4, -1.0), Vector2(-3.2, 4.4), Vector2(3.0, 7.0)]))
	return Ink.closed_curve(pts, 3)

# --- the axe: x = along the handle from the leading fist, y = toward the cutting edge ----------------------------
const BUTT := -21.0               # the end he holds with the other hand
const TOP := 64.0
const HEAD := 51.0                # the middle of the blade
const BEVEL: PackedVector2Array = [Vector2(66.4, 20.6), Vector2(61.0, 24.4), Vector2(52.6, 26.0), Vector2(44.6, 25.0), Vector2(39.4, 22.0)]
## One broad blade: its two tips are the only corners.
static var BLADE_U: PackedVector2Array = _blade()
## The line inside the edge.
static var BEVEL_U: PackedVector2Array = Ink.open_curve(BEVEL, 3)
## ... and what is left of the blade behind it (awakened the edge itself is indigo).
static var INNER_U: PackedVector2Array = _inner()

static var _line: PackedVector2Array = PackedVector2Array()
static var _quad: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func _join(parts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for part: PackedVector2Array in parts:
		for i in part.size() - 1:
			out.append(part[i])
	return out


static func _blade() -> PackedVector2Array:
	return _join([
		Ink.open_curve(PackedVector2Array([Vector2(58.6, -5.4), Vector2(59.0, 4.0), Vector2(63.0, 14.6), Vector2(71.0, 24.0)]), 3),
		Ink.open_curve(PackedVector2Array([Vector2(71.0, 24.0), Vector2(63.8, 30.8), Vector2(52.6, 33.4), Vector2(41.4, 32.0), Vector2(33.0, 27.4)]), 3),
		Ink.open_curve(PackedVector2Array([Vector2(33.0, 27.4), Vector2(39.6, 17.0), Vector2(43.0, 6.0), Vector2(43.6, -5.4)]), 3),
		PackedVector2Array([Vector2(43.6, -5.4), Vector2(51.2, -6.6), Vector2(58.6, -5.4)]),
	])


static func _inner() -> PackedVector2Array:
	return _join([
		Ink.open_curve(PackedVector2Array([Vector2(58.6, -5.4), Vector2(59.0, 4.0), Vector2(63.0, 14.6), Vector2(66.4, 20.6)]), 3),
		BEVEL_U,
		Ink.open_curve(PackedVector2Array([Vector2(39.4, 22.0), Vector2(41.4, 15.0), Vector2(43.0, 6.0), Vector2(43.6, -5.4)]), 3),
		PackedVector2Array([Vector2(43.6, -5.4), Vector2(51.2, -6.6), Vector2(58.6, -5.4)]),
	])


## `tail` = 0 the soft point, 1 the long tail (between: it grows).
static func hood(ci: CanvasItem, j: Rig.Joints, tail: float, wind: float) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := j.p[Rig.J_HEAD]
	var none := Color(0, 0, 0, 0)
	var n := HOOD_A.size()
	if _line.size() != n:
		_line.resize(n)
	for i in n:
		_line[i] = HOOD_A[i].lerp(HOOD_B[i], wind)
	if tail > 0.0:
		for i in range(6, 30):
			_line[i] = _line[i].lerp(TAIL_A[i].lerp(TAIL_B[i], wind), tail)
	# the point, crown to tip: outline points 9 .. 18 along its top, 27 .. 18 along its underside
	for k in 9:
		_quad[0] = c + fw * _line[9 + k].x + up * _line[9 + k].y
		_quad[1] = c + fw * _line[10 + k].x + up * _line[10 + k].y
		_quad[2] = c + fw * _line[26 - k].x + up * _line[26 - k].y
		_quad[3] = c + fw * _line[27 - k].x + up * _line[27 - k].y
		Ink.poly(ci, _quad, (_quad[0] + _quad[1] + _quad[2] + _quad[3]) * 0.25, Pal.AXE, 4)
	Ink.form(ci, FILL_TOP, c, fw, up, Pal.AXE, none, 0.0, Vector2(-6.0, 11.0))
	Ink.form(ci, FILL_BACK, c, fw, up, Pal.AXE, none, 0.0, Vector2(-9.6, -5.0))
	Ink.form(ci, _line, c, fw, up, none, Pal.DARK, LINE * j.s)


## The axe with the leading fist at `h`: `along` = up the handle, `edge` = toward the cutting edge (length 1, less
## when it is seen squeezed), `s` = size, `second` = the size of the second blade (0 = none).
static func axe(ci: CanvasItem, h: Vector2, along: Vector2, edge: Vector2, s: float, second: float, hot: bool, lw: float = LINE) -> void:
	var bx := along * s
	var by := edge * s
	Ink.stroke(ci, h + bx * BUTT, h + bx * TOP, 5.2 * s, Pal.DARK)
	if second > 0.0:
		_head(ci, h, bx, -by * 0.94 * second, true, hot, lw * s)
	_head(ci, h, bx, by, second > 0.0, hot, lw * s)


static func _head(ci: CanvasItem, h: Vector2, bx: Vector2, by: Vector2, awake: bool, hot: bool, lw: float) -> void:
	var mid := Vector2(HEAD, 8.0)
	var none := Color(0, 0, 0, 0)
	if hot:
		Ink.form(ci, BLADE_U, h, bx, by, Pal.AXE, Pal.DARK, lw, mid, 1)
		Ink.line_form(ci, BEVEL_U, h, bx, by, lw * 0.7, Pal.AXE_B, lw * 0.7)
	elif awake:
		Ink.form(ci, BLADE_U, h, bx, by, Pal.AXE, none, 0.0, mid, 1)
		Ink.form(ci, INNER_U, h, bx, by, Pal.LIGHT, none, 0.0, mid, 1)
		Ink.line_form(ci, BEVEL_U, h, bx, by, lw * 0.5, Pal.AXE, lw * 0.5)
		Ink.form(ci, BLADE_U, h, bx, by, none, Pal.DARK, lw, mid, 1)
	else:
		Ink.form(ci, BLADE_U, h, bx, by, Pal.LIGHT, Pal.DARK, lw, mid, 1)
		Ink.line_form(ci, BEVEL_U, h, bx, by, lw * 0.7, Pal.MID, lw * 0.7)


## The piece of the handle his two fists are closed round, laid over the arms when the axe itself is behind him.
static func grip(ci: CanvasItem, h: Vector2, along: Vector2, s: float, upto: float) -> void:
	Ink.stroke(ci, h + along * (BUTT * s), h + along * (upto * s), 5.2 * s, Pal.DARK)
