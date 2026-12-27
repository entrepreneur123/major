extends RefCounted
## 소방관 — his helmet, his nozzle and the hose that feeds it, and nothing else. All static: the job, the job
## that took one of his legacies and the pictures draw the same things.
##
## Every shape is one smooth outline authored in its own small space and laid on a basis of two axes, so
## nothing here allocates per frame. White, his water blue and its pale sibling, one ink line. The face stays
## free: the helmet sits on the upper half of the head.

const LINE := 2.8

# --- the helmet: x = forward, y = up, px from the centre of the head (radius 11) ------------------------------
static var DOME_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-13.6, 2.6), Vector2(-13.4, 9.6), Vector2(-9.8, 16.2), Vector2(-3.2, 20.0), Vector2(4.4, 20.0), Vector2(10.8, 16.4),
	Vector2(14.0, 10.0), Vector2(14.2, 4.6), Vector2(6.0, 5.4), Vector2(-4.0, 4.8),
]), 3)
## The brim: hardly any in front, and a long one that falls down behind his neck.
static var BRIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(17.6, 2.4), Vector2(15.6, 5.8), Vector2(6.0, 6.6), Vector2(-5.0, 5.8), Vector2(-13.0, 3.2), Vector2(-19.0, -2.6),
	Vector2(-23.4, -11.4), Vector2(-21.8, -13.6), Vector2(-17.0, -8.6), Vector2(-12.0, -2.6), Vector2(-4.6, 1.2), Vector2(6.0, 2.2), Vector2(14.6, 0.8),
]), 3)
## The shield plate on the forehead, and the tall one of the chief: a flat top, two corners, one point.
static var PLATE_U: PackedVector2Array = _plate(Vector2(3.4, 20.0), Vector2(10.2, 22.4), Vector2(17.4, 18.8), Vector2(17.0, 11.4), Vector2(11.4, 4.6), Vector2(5.2, 11.6))
static var PLATE_AW: PackedVector2Array = _plate(Vector2(1.6, 28.4), Vector2(10.0, 32.0), Vector2(19.6, 27.0), Vector2(18.8, 14.4), Vector2(11.6, 4.4), Vector2(3.8, 14.6))

# --- the nozzle: x = along it from the leading fist toward the mouth, y = across --------------------------------
const MOUTH := 25.0               # where the water comes out
const REAR := -15.0               # where the hose begins
static var NOZ_U: PackedVector2Array = _nozzle_line(-16.6, 25.4)
## Its long cone, the coloured part.
static var CONE_U: PackedVector2Array = PackedVector2Array([
	Vector2(-7.0, -5.8), Vector2(4.0, -5.0), Vector2(16.0, -3.6), Vector2(16.0, 3.6), Vector2(4.0, 5.0), Vector2(-7.0, 5.8),
])
const TWIN := 5.4                 # awakened: how far each of the two is from the middle


static func _join(parts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for part: PackedVector2Array in parts:
		for i in part.size() - 1:
			out.append(part[i])
	return out


static func _plate(tl: Vector2, top: Vector2, tr: Vector2, right: Vector2, point: Vector2, left: Vector2) -> PackedVector2Array:
	return _join([
		Ink.open_curve(PackedVector2Array([tl, top, tr]), 3), Ink.open_curve(PackedVector2Array([tr, right, point]), 4),
		Ink.open_curve(PackedVector2Array([point, left, tl]), 4),
	])


## A collar where the hose comes in, a long cone, a ring at the mouth.
static func _nozzle_line(rear: float, mouth: float) -> PackedVector2Array:
	var half := PackedVector2Array([Vector2(rear, 5.0), Vector2(rear + 1.0, 6.6), Vector2(-8.4, 6.8), Vector2(-7.0, 5.8), Vector2(4.0, 5.0), Vector2(15.4, 3.6),
		Vector2(17.0, 5.0), Vector2(mouth - 1.0, 5.6), Vector2(mouth, 4.4)])
	var out := PackedVector2Array(half)
	for i in range(half.size() - 1, -1, -1):
		out.append(Vector2(half[i].x, -half[i].y))
	return out


static var _none := Color(0, 0, 0, 0)
static var _pts := PackedVector2Array()


## `tall` = 0 the plain plate, 1 the chief's (between: it grows).
static func helmet(ci: CanvasItem, j: Rig.Joints, tall: float) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := SkinLook.brow(j.p[Rig.J_HEAD], up, 2.4)
	var lw := LINE * j.s
	Ink.form(ci, DOME_U, c, fw, up, Pal.FIREMAN, Pal.DARK, lw, Vector2(0.0, 10.0))
	Ink.form(ci, BRIM_U, c, fw, up, Pal.FIREMAN, Pal.DARK, lw, Vector2(-4.0, 5.0))
	if tall <= 0.0:
		Ink.form(ci, PLATE_U, c, fw, up, Pal.LIGHT, Pal.DARK, lw, Vector2(10.4, 14.6))
		return
	var n := PLATE_U.size()
	if _pts.size() < n:
		_pts.resize(n)
	for i in n:
		var u := PLATE_U[i].lerp(PLATE_AW[i], tall)
		_pts[i] = c + fw * u.x + up * u.y
	Ink.poly(ci, _pts, c + fw * 10.6 + up * 16.0, Pal.LIGHT, n)
	Ink.loop(ci, _pts, lw, Pal.DARK, n)


## The nozzle with the leading fist at `h`, pointing along `d` (unit). `twin` = 0 one, 1 two of them side by side.
static func nozzle(ci: CanvasItem, h: Vector2, d: Vector2, s: float, twin: float, lw: float = LINE) -> void:
	var bx := d * s
	var by := Vector2(-d.y, d.x) * s
	if twin > 0.0:
		var off := by * TWIN * twin
		_one(ci, h - off, bx, by * 0.84, lw * s)
		_one(ci, h + off, bx, by * 0.84, lw * s)
		return
	_one(ci, h, bx, by, lw * s)


static func _one(ci: CanvasItem, h: Vector2, bx: Vector2, by: Vector2, lw: float) -> void:
	Ink.form(ci, NOZ_U, h, bx, by, Pal.LIGHT, Pal.DARK, 0.0, Vector2(4.0, 0.0), 1)
	Ink.form(ci, CONE_U, h, bx, by, Pal.FIREMAN, Pal.DARK, 0.0, Vector2(4.0, 0.0), 1)
	Ink.form(ci, NOZ_U, h, bx, by, _none, Pal.DARK, lw)


## The hose: from the back of the nozzle past his side into one round loop behind him, and up to his belt.
## `slack` moves the loop. `haul` 0..1: it is thrown over the shoulder instead (`sh` = the base of the neck) and the
## loop drags further back.
const LOOP: Array[Vector2] = [Vector2(-14.0, -12.0), Vector2(-27.0, -3.0), Vector2(-26.0, 13.0), Vector2(-12.0, 14.0)]
const OVER: Array[Vector2] = [Vector2(-6.0, -8.5), Vector2(-31.0, -10.0), Vector2(-39.0, 14.0), Vector2(-17.0, 19.0)]     # (the first one from the shoulder)
const HOSE_N := 25


static func hose(ci: CanvasItem, from: Vector2, d: Vector2, hip: Vector2, sh: Vector2, slack: Vector2, haul: float, s: float) -> void:
	if _pts.size() < HOSE_N:
		_pts.resize(HOSE_N)
	var before := from + d * 20.0 * s
	var p0 := from
	var p1 := (hip + LOOP[0] * s).lerp(sh + OVER[0] * s, haul)
	var p2 := hip + (LOOP[1].lerp(OVER[1], haul) + slack) * s
	var p3 := hip + (LOOP[2].lerp(OVER[2], haul) + slack * 1.4) * s
	var p4 := hip + (LOOP[3].lerp(OVER[3], haul) + slack * 0.6) * s
	var n := 0
	for k in 5:
		for i in 5:
			var t := float(i) / 5.0
			match k:
				0: _pts[n] = Ink._cr(before, p0, p1, p2, t)
				1: _pts[n] = Ink._cr(p0, p1, p2, p3, t)
				2: _pts[n] = Ink._cr(p1, p2, p3, p4, t)
				3: _pts[n] = Ink._cr(p2, p3, p4, hip, t)
				4: _pts[n] = Ink._cr(p3, p4, hip, hip + (hip - p4) * 0.5, t)
			n += 1
	Ink.path(ci, _pts, 8.8 * s, Pal.DARK, -1.0, HOSE_N)
	Ink.path(ci, _pts, 3.8 * s, Pal.LIGHT, -1.0, HOSE_N)
