class_name TouchLook
## THE MARKS: what a job's blow draws on the body it struck, instead of the starburst (Touch says which
## job has which). One function per mark, all called through draw() from Fx's pooled shapes (S_MARK);
## nothing here keeps state or makes an object, and every outline is worked out once.
##
## They speak the kit's language (Fx): flat white or the job's accent inside an even ink contour, no
## glow, nothing see-through, nothing that thins to a hairline. And they are played like the starburst,
## on REAL time, so a freeze holds the bodies and not the drawing:
##   CONTACT   one frame (two for a heavy blow) of a small solid shape;
##   OPEN      the whole mark, thrown open a little too far, settling, held through the freeze;
##   APART     the world moves again and it comes apart in three frames, each mark in its own way.
## About 0.13 s in all, plus the freeze.
##
## Coordinates: x along the blow, y across it, 1 = the radius Fx.mark gives it.
## s.two = the full mark (the first body of a swing); without it the plain small one for the others.
## `o` 0 → 1 (with a little overshoot) = how far it is open · `q` 0 → 1 = how far it has come apart.

enum { LINK, SLIT, POWDER, WHIRL, FIRE, ICE, BOLT, NEEDLE, PLATE, WEDGE, DROP, PIXEL, BUMPER, BALL, PAN,
	GLOVE, SPLASH, SPLAT, NAIL, CLOVER, DISC, BITE }

## The marks that are one broad filled shape stand BEHIND the struck body, like the starburst: the body
## shows on them, black on white. The others are strokes and small pieces and lie on top of it: their
## contact frame is in the job's colour, because a black shape on a black body is no shape at all.
const BEHIND := [POWDER, FIRE, ICE, PLATE, WEDGE, DROP, BUMPER, BALL, PAN, GLOVE, SPLASH, SPLAT, NAIL, CLOVER]

## The struck body is WHITE on the contact frames of a mark that stands behind it (Enemy.apply_hit), so the
## contact shape has to be as tall as the body, or the body vanishes on the paper: x its size, first body only.
const PAD := {POWDER: 1.5, FIRE: 1.7, BALL: 1.3, PAN: 1.8, GLOVE: 1.6, SPLAT: 1.2, NAIL: 1.2}

const REL := 0.05                   # the last seconds of its life: it comes apart
const OPEN_T := 0.05                # it has thrown itself open after this long


static func behind(id: int) -> bool:
	return id in BEHIND


static func draw(ci: CanvasItem, s: Fx.Shape) -> void:
	var solid := s.solid > 0.0 and s.rt <= s.solid
	var ot := maxf(s.rt - s.solid, 0.0)
	var o := Mx.ease(Mx.E.OUT_BACK, 0.45 + 0.55 * minf(1.0, ot / OPEN_T))
	var rel := minf(REL, s.life * 0.55)
	var q := clampf(1.0 - (s.life - s.t) / rel, 0.0, 1.0)
	var lw := Fx.LINE if s.r >= 46.0 else Fx.LINE * 0.78
	var full := s.r
	if solid and s.two and full >= 46.0:
		s.r = full * float(PAD.get(s.n, 1.0))
	match s.n:
		LINK: _link(ci, s, solid, o, q, lw)
		SLIT: _slit(ci, s, solid, o, q, lw)
		POWDER: _powder(ci, s, solid, ot, q, lw)
		WHIRL: _whirl(ci, s, solid, ot, o, q, lw)
		FIRE: _fire(ci, s, solid, ot, o, q, lw)
		ICE: _ice(ci, s, solid, o, q, lw)
		BOLT: _bolt(ci, s, solid, ot, q, lw)
		NEEDLE: _needle(ci, s, solid, o, q, lw)
		PLATE: _plate(ci, s, solid, o, q, lw)
		WEDGE: _wedge(ci, s, solid, o, q, lw)
		DROP: _drop(ci, s, solid, o, q, lw)
		PIXEL: _pixel(ci, s, solid, ot, q, lw)
		BUMPER: _bumper(ci, s, solid, o, q, lw)
		BALL: _ball(ci, s, solid, o, q, lw)
		PAN: _pan(ci, s, solid, ot, o, q, lw)
		GLOVE: _glove(ci, s, solid, o, q, lw)
		SPLASH: _splash(ci, s, solid, o, q, lw)
		SPLAT: _splat(ci, s, solid, o, q, lw)
		NAIL: _nail(ci, s, solid, o, q, lw)
		CLOVER: _clover(ci, s, solid, ot, q, lw)
		DISC: _disc(ci, s, solid, ot, o, q, lw)
		BITE: _bite(ci, s, q, lw)
	s.r = full
	if s.heart and not solid and q < 0.7:
		# a crit opens its gold in the middle of whatever the job drew; a mark that lies ON the body has
		# it on the far side, or it would hide who was hit
		var at := s.a if behind(s.n) else s.a + s.b * (s.r * 0.8)
		Fx._blob(ci, at, s.r * (0.24 + 0.13 * o) * (1.0 - 0.6 * q), 7, s.seed + 91, 0.46, 0.0, s.b, 0.3, 1.0, Pal.CRIT, Pal.DARK, lw * 0.8)


# --- tools ------------------------------------------------------------------------------------------------

## A point of the mark: x along the blow, y across it.
static func _at(s: Fx.Shape, x: float, y: float) -> Vector2:
	return s.a + (s.b * x + Vector2(-s.b.y, s.b.x) * y) * s.r


static func _across(s: Fx.Shape) -> Vector2:
	return Vector2(-s.b.y, s.b.x)


## A round-ended stroke in the contour: `w` wide inside.
static func _bar(ci: CanvasItem, a: Vector2, b: Vector2, w: float, fill: Color, lw: float) -> void:
	Ink.stroke(ci, a, b, w + lw * 2.0, Pal.DARK)
	Ink.stroke(ci, a, b, w, fill)


const BAND := 13
static var _bp := _band_buf()


static func _band_buf() -> PackedVector2Array:
	var p := PackedVector2Array()
	p.resize(BAND)
	return p


## A curved stroke on the arc of radius `rad` round `c` from angle a0 to a1 (`u`, `v`: the directions
## of 0 and of a quarter turn, so it can be flattened), `w0` -> `w1` wide inside, in its contour.
## caps = round ends; without them the ends are cut off square. lw = 0: one tone.
static func _band(ci: CanvasItem, c: Vector2, u: Vector2, v: Vector2, rad: float, a0: float, a1: float, w0: float, w1: float, fill: Color, lw: float, caps: bool = true) -> void:
	if absf(a1 - a0) < 0.05 or rad < 4.0:
		return
	if lw > 0.0:
		var more := 0.0 if caps else 0.4 * lw / rad * signf(a1 - a0)      # (the caller draws over the cut)
		_arc_pts(c, u * rad, v * rad, a0 - more, a1 + more)
		Ink.path(ci, _bp, w0 + lw * 2.0, Pal.DARK, w1 + lw * 2.0, BAND, caps)
	_arc_pts(c, u * rad, v * rad, a0, a1)
	Ink.path(ci, _bp, w0, fill, w1, BAND, caps)


static func _arc_pts(c: Vector2, u: Vector2, v: Vector2, a0: float, a1: float) -> void:
	for i in BAND:
		var a := lerpf(a0, a1, float(i) / float(BAND - 1))
		_bp[i] = c + u * cos(a) + v * sin(a)


static var _qp := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## A four-cornered chip `w` x `h` turned to `ang`, in its contour (lw 0 = one flat tone).
static func _chip(ci: CanvasItem, c: Vector2, w: float, h: float, ang: float, fill: Color, lw: float) -> void:
	var u := Mx.dir(ang) * w * 0.5
	var v := Mx.dir(ang + PI * 0.5) * h * 0.5
	_qp[0] = c - u - v
	_qp[1] = c + u - v * 0.8
	_qp[2] = c + u * 0.9 + v
	_qp[3] = c - u * 0.9 + v * 0.9
	Ink.poly(ci, _qp, c, fill, 4)
	Ink.loop(ci, _qp, lw if lw > 0.0 else 2.0, Pal.DARK if lw > 0.0 else fill, 4)


# --- chain: an iron link snaps ----------------------------------------------------------------------------

static func _link(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var n := _across(s)
	var spin := 1.0 if s.seed % 2 == 0 else -1.0
	var rad := s.r * (0.6 if solid else 0.68) * (1.0 - 0.25 * q)
	var gap := 0.0 if solid else (0.2 * o + 0.5 * q) * s.r
	var tilt := 0.0 if solid else (0.22 * o + 0.5 * q) * spin
	for i in (2 if s.two else 1):                   # (a further body gets one half: two would be a scribble)
		var w := 1.0 if i == 0 else -1.0
		# the two halves turn away from each other: it was one ring, and it has snapped
		var u := s.b.rotated(tilt * w + 0.22 * spin) * 1.2                  # (long along the pull, like a real link)
		var v := n.rotated(tilt * w + 0.22 * spin) * (w * 0.7)
		var c := s.a + n * (w * gap)
		_band(ci, c, u, v, rad, 0.12, PI - 0.16, s.r * 0.22, s.r * 0.22, s.col, lw, false)
		if not solid:
			for k in 2:
				var a := 0.12 if k == 0 else PI - 0.16
				var e := (u * cos(a) + v * sin(a)) * rad
				var h := e * (s.r * 0.11 / rad)
				Ink.stroke(ci, c + e - h, c + e + h, lw * 1.3, Pal.DARK)
	if solid or not s.two:
		return
	for i in 2:
		var w := 1.0 if i == 0 else -1.0
		var out := 0.98 + 0.3 * o + (0.6 + s.wild) * q
		_chip(ci, _at(s, w * out, -0.22 * w * spin), s.r * 0.2 * (1.0 - 0.3 * q), s.r * 0.15, 0.7 * w + 2.0 * q, Pal.DARK, 0.0)


# --- ninja: a slit, and it slips ---------------------------------------------------------------------------

static func _slit(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var side := 1.0 if s.seed % 2 == 0 else -1.0
	var v := (_across(s) * (0.8 * side) + s.b * 0.6).normalized()
	var u := v.orthogonal()
	var half := s.r * (1.72 if s.two else 1.35)
	var w := s.r * 0.09 + 2.6
	if solid:
		Fx._needle(ci, s.a - v * half * 1.16, s.a + v * half * 1.16, w + 1.6, 0.5, Pal.DARK)
		return
	half *= 1.12 - 0.12 * o
	# two halves lie edge to edge; as it goes they slip along each other, each its own way
	for i in 2:
		var g := 1.0 if i == 0 else -1.0
		var c := s.a + v * (g * half * (0.03 * o + 0.4 * q)) + u * (g * (w * 0.5 + lw * 0.36 + s.r * 0.03 * q))
		var h := v * (half * (1.0 - 0.3 * q))
		Fx._needle(ci, c - h, c + h, w + lw * 1.5, 0.5, Pal.DARK)
		Fx._needle(ci, c - h * 0.86, c + h * 0.86, w, 0.5, Pal.LIGHT if i == 0 else s.col)


# --- pirate: powder ------------------------------------------------------------------------------------------

## A puff of smoke: the outline of a few round lumps of different size pushed together.
static func _puff_u(lumps: Array, pts: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in pts:
		var d := Mx.dir(TAU * float(i) / float(pts))
		var far := 0.0
		for l: Array in lumps:
			var c := Mx.dir(float(l[0])) * float(l[1])
			var b := d.dot(c)
			var disc := b * b - c.length_squared() + float(l[2]) * float(l[2])
			if disc >= 0.0:
				far = maxf(far, b + sqrt(disc))
		p.append(d * far)
	return p


static var PUFF_BIG := _puff_u([[0.2, 0.5, 0.52], [1.5, 0.56, 0.44], [2.5, 0.5, 0.5], [3.7, 0.54, 0.4], [4.6, 0.5, 0.5], [5.5, 0.6, 0.36]], 48)
static var PUFF_SMALL := _puff_u([[0.6, 0.46, 0.56], [2.1, 0.5, 0.48], [3.6, 0.44, 0.54], [5.0, 0.52, 0.46]], 32)

const PUFFS := [[1.2, 0.16, 0.34], [0.66, -0.14, 0.46], [-0.02, 0.04, 0.66]]     # x, y, radius: the near one lies on top


static func _powder(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, q: float, lw: float) -> void:
	if solid:
		Ink.form(ci, PUFF_SMALL, _at(s, 0.16, 0.0), s.b * (s.r * 0.66), _across(s) * (s.r * 0.56), Pal.DARK, Pal.DARK, 2.0, Vector2.ZERO, 1)
		return
	var side := 1.0 if s.seed % 2 == 0 else -1.0
	for i in range(0 if s.two else 1, 3):
		var f: Array = PUFFS[i]
		var late := float(2 - i)                            # the shove runs outward: the far ones open later
		var g := Mx.ease(Mx.E.OUT_BACK, clampf((ot + 0.018 - 0.013 * late) / 0.045, 0.0, 1.0))
		var rad := s.r * float(f[2]) * g * (1.0 - 0.6 * q)
		if rad < 4.0:
			continue
		var c := _at(s, float(f[0]) * (0.7 + 0.3 * g) + (0.12 + 0.2 * late + s.wild) * q, float(f[1]) * side)
		var turn := Mx.dir(float((s.seed / 7 + i * 3) % 6))
		Ink.form(ci, PUFF_BIG if i == 2 else PUFF_SMALL, c, turn * rad, turn.orthogonal() * rad, Pal.LIGHT if i != 1 else s.col, Pal.DARK, lw, Vector2.ZERO, 1)
	if s.two:
		# grit
		for i in 3:
			var y := (float(i) - 1.0) * 0.56 * side
			var x := 1.28 + 0.22 * float((i * 2 + 1) % 3) + 0.5 * q
			Ink.stroke(ci, _at(s, x, y), _at(s, x + 0.12 * (1.0 - q), y * 1.08), lw * 1.15, Pal.DARK)


# --- mage before the choice: three strokes that whirl --------------------------------------------------------------

static func _whirl(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, o: float, q: float, lw: float) -> void:
	if solid:
		Ink.disc(ci, s.a, s.r * 0.42, Pal.DARK)
		Ink.disc(ci, s.a, s.r * 0.42 - lw, s.col)
		return
	var ph := float(s.seed % 628) / 100.0 + 9.0 * minf(ot, 0.12) + 1.1 * q
	var rad := s.r * (0.64 * o + 0.42 * q)
	var span := 1.42 * (1.0 - 0.6 * q)
	var w := s.r * 0.3 * (1.0 - 0.3 * q)
	for i in 3:
		var a := ph + TAU * float(i) / 3.0
		_band(ci, s.a, Vector2.RIGHT, Vector2.DOWN, rad, a - span, a, w * 0.16, w, s.col if i != 1 else Pal.LIGHT, lw)


# --- fire: three tongues --------------------------------------------------------------------------------------------

static var TONGUES: Array[PackedVector2Array] = [
	Ink.closed_curve(PackedVector2Array([Vector2(-0.06, 0.0), Vector2(0.12, -0.4), Vector2(0.5, -0.42), Vector2(0.86, -0.12),
		Vector2(1.34, 0.12), Vector2(0.92, 0.26), Vector2(0.62, 0.28), Vector2(0.4, 0.46), Vector2(0.1, 0.36)]), 3),
	Ink.closed_curve(PackedVector2Array([Vector2(-0.06, 0.0), Vector2(0.12, -0.36), Vector2(0.44, -0.46), Vector2(0.7, -0.24),
		Vector2(0.98, -0.2), Vector2(1.36, -0.2), Vector2(0.98, 0.14), Vector2(0.56, 0.44), Vector2(0.12, 0.4)]), 3),
]


## The whole flame: a round foot and three tongues that lean over each other (x = the way it licks).
static var FLAME_U: Array[PackedVector2Array] = [
	Ink.closed_curve(PackedVector2Array([Vector2(-0.52, 0.02), Vector2(-0.36, -0.42), Vector2(0.06, -0.72), Vector2(0.52, -0.84), Vector2(1.02, -0.7), Vector2(0.62, -0.5), Vector2(0.5, -0.34),
		Vector2(0.92, -0.26), Vector2(1.56, 0.08), Vector2(0.98, 0.16), Vector2(0.56, 0.32), Vector2(0.74, 0.62), Vector2(1.08, 0.98), Vector2(0.5, 0.84), Vector2(0.04, 0.68), Vector2(-0.36, 0.42)]), 3),
	Ink.closed_curve(PackedVector2Array([Vector2(-0.52, -0.02), Vector2(-0.36, -0.44), Vector2(0.04, -0.7), Vector2(0.44, -0.86), Vector2(0.9, -1.02), Vector2(0.66, -0.62), Vector2(0.5, -0.34),
		Vector2(0.98, -0.18), Vector2(1.5, -0.2), Vector2(1.0, 0.16), Vector2(0.54, 0.32), Vector2(0.7, 0.54), Vector2(1.22, 0.76), Vector2(0.58, 0.86), Vector2(0.06, 0.7), Vector2(-0.38, 0.4)]), 3),
]


const LICKS := [[-0.66, 0.62], [0.7, 0.7], [0.02, 0.9]]       # the three pieces it leaves in: angle, length


static func _fire(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, o: float, q: float, lw: float) -> void:
	if solid:
		Ink.form(ci, DROP_U, s.a, s.b * (s.r * -0.6), _across(s) * (s.r * 0.56), Pal.MAGE_FIRE, Pal.DARK, lw)
		return
	# a flame goes the way it is blown, and up
	var up := (s.b * 0.72 + Vector2(0.0, -0.7)).normalized()
	var k := (int(s.rt * 20.0) + s.seed) % 2
	var n := up.orthogonal()
	if q <= 0.0:
		var sz := s.r * 0.98 * o
		Ink.form(ci, FLAME_U[k], s.a - up * (s.r * 0.16), up * (sz * (1.0 + 0.06 * float(k))), n * sz, Pal.MAGE_FIRE, Pal.DARK, lw, Vector2(0.12, 0.0), 1)
		Ink.form(ci, FLAME_U[1 - k], s.a - up * (s.r * 0.2), up * (sz * 0.5), n * (sz * 0.5), Pal.MAGE_FIRE_B, Pal.MAGE_FIRE_B, 2.0, Vector2(0.12, 0.0), 1)
		return
	for i in 3:
		var f: Array = LICKS[i]
		var lean: float = f[0]
		var d := up.rotated(lean)
		var sz := s.r * float(f[1]) * (1.0 - 0.6 * q)
		var from := s.a + d * (s.r * (0.3 + (0.8 + s.wild) * q))
		Ink.form(ci, TONGUES[(k + i) % 2], from, d * sz, d.orthogonal() * (sz * (1.0 if lean >= 0.0 else -1.0)), Pal.MAGE_FIRE, Pal.DARK, lw, Vector2(0.4, 0.0), 1)


# --- ice: straight splinters ---------------------------------------------------------------------------------------

const SPLINTERS := [[-1.1, 0.98, 0.34], [1.04, 1.06, 0.34], [-0.52, 1.24, 0.36], [0.48, 1.12, 0.32], [-0.04, 1.56, 0.42]]   # angle, length, width
static var _tp := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func _ice(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var turn := 0.16 * (1.0 if s.seed % 2 == 0 else -1.0)
	if solid:
		_splinter(ci, s.a - s.b * (s.r * 0.3), s.b.rotated(turn), s.r * 0.9, s.r * 0.5, Pal.MAGE_ICE, lw)
		return
	for i in 5:
		if i < 2 and (not s.two or s.r < 46.0):
			continue                                         # (a small one keeps three: five would be a scribble)
		var f: Array = SPLINTERS[i]
		var d := s.b.rotated(float(f[0]) + turn)
		var ln := s.r * float(f[1]) * (0.55 + 0.45 * o) * (1.0 - 0.42 * q)
		_splinter(ci, s.a + d * (s.r * (-0.12 + (0.8 + s.wild) * q)), d, ln, s.r * float(f[2]) * (1.0 - 0.3 * q), Pal.MAGE_ICE_B if i != 4 else Pal.MAGE_ICE, lw)


static func _splinter(ci: CanvasItem, from: Vector2, d: Vector2, ln: float, w: float, fill: Color, lw: float) -> void:
	var n := d.orthogonal() * (w * 0.5)
	_tp[0] = from
	_tp[1] = from + d * (ln * 0.42) + n
	_tp[2] = from + d * ln
	_tp[3] = from + d * (ln * 0.3) - n
	Ink.poly(ci, _tp, from + d * (ln * 0.35), fill, 4)
	Ink.loop(ci, _tp, lw * 0.85, Pal.DARK, 4)


# --- lightning: a short broken zigzag ------------------------------------------------------------------------------

const ZIG := [
	[-1.0, -0.24, -0.42, 0.34, -0.2, -0.3, 0.42, 0.26, 0.6, -0.34, 1.3, 0.12],
	[-0.96, 0.3, -0.5, -0.26, -0.1, 0.36, 0.34, -0.3, 0.7, 0.3, 1.26, -0.2],
]
static var _zp := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func _bolt(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, q: float, lw: float) -> void:
	# it is never the same twice: another drawing every two frames
	var pose := (int(ot * 30.0) + s.seed) % 2
	var z: Array = ZIG[pose]
	for i in 6:
		_zp[i] = _at(s, float(z[i * 2]), float(z[i * 2 + 1]) * (1.0 if not solid else 0.6))
	var w := s.r * 0.13 + 2.4
	if solid:
		Ink.path(ci, _zp, w + lw * 2.0, Pal.MAGE_BOLT, w, 6)
		return
	if q <= 0.0:
		Ink.path(ci, _zp, w + lw * 1.5, Pal.MAGE_BOLT, w * 0.7 + lw, 6)
		Ink.path(ci, _zp, w, Pal.MAGE_BOLT_B, w * 0.5, 6)
		return
	# broken: the pieces stay where they are and wink out one by one
	for i in 5:
		if (i + pose) % 2 == 0 and q > 0.34:
			continue
		var a := _zp[i].lerp(_zp[i + 1], 0.2)
		var b := _zp[i].lerp(_zp[i + 1], 0.8)
		Ink.stroke(ci, a, b, w * 0.55 + lw * 0.7, Pal.MAGE_BOLT)


# --- archer: it comes out on the far side ----------------------------------------------------------------------------

static var NEEDLE_U := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.4, -0.5), Vector2(0.8, -0.96), Vector2(1.0, 0.0),
	Vector2(0.8, 0.96), Vector2(0.4, 0.5)])


static func _needle(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var far := (2.3 if s.two else 1.8) * o
	if solid:
		Ink.taper(ci, _at(s, -0.5, 0.0), _at(s, 1.5, 0.0), s.r * 0.24, 2.4, Pal.DARK)
		return
	var tail := lerpf(0.12, far * 0.8, q)
	var w := s.r * 0.085 + 1.5
	Ink.form(ci, NEEDLE_U, _at(s, tail, 0.0), s.b * ((far + 0.5 * q - tail) * s.r), _across(s) * w, s.col, Pal.DARK, lw * 0.7, Vector2(0.6, 0.0), 1)
	# where it went in: a small V, open toward the bow
	var v0 := 0.36 + 0.3 * q
	for i in 2:
		var y := 1.0 if i == 0 else -1.0
		Ink.taper(ci, _at(s, -v0, 0.1 * y), _at(s, -v0 - 0.52 * (1.0 - 0.7 * q), (0.1 + 0.4 * (1.0 - 0.3 * q)) * y), lw * 1.35, lw * 0.8, Pal.DARK)


# --- knight: the edge of a plate -------------------------------------------------------------------------------------

static var PLATE_U := Ink.closed_curve(PackedVector2Array([Vector2(-0.24, -0.88), Vector2(-0.15, -1.0), Vector2(0.12, -1.0), Vector2(0.24, -0.88), Vector2(0.33, -0.44),
	Vector2(0.36, 0.0), Vector2(0.33, 0.44), Vector2(0.24, 0.88), Vector2(0.12, 1.0), Vector2(-0.15, 1.0), Vector2(-0.24, 0.88), Vector2(-0.17, 0.44), Vector2(-0.14, 0.0), Vector2(-0.17, -0.44)]), 3)


static func _plate(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var n := _across(s)
	if solid:
		# (broad: the body is bent over the plate, white, and has to have it behind it from hip to head)
		Ink.form(ci, PLATE_U, _at(s, 0.3, 0.0), s.b * (s.r * (2.4 if s.two else 1.0)), n * (s.r * 0.8), Pal.DARK, Pal.DARK, 2.0)
		return
	var x := -0.34 + 0.22 * o
	if q <= 0.0:
		Ink.form(ci, PLATE_U, _at(s, x, 0.0), s.b * (s.r * 1.15), n * (s.r * (0.8 + 0.3 * o)), s.col, Pal.DARK, lw)
		_shine(ci, s, x, 0.0, 0.62, lw)
	else:
		# it parts in the middle and slides off to both sides
		for i in 2:
			var y := 1.0 if i == 0 else -1.0
			Ink.form(ci, PLATE_U, _at(s, x + 0.1 * q, y * (0.62 + (0.7 + s.wild) * q)), s.b * (s.r * 0.95 * (1.0 - 0.3 * q)), n * (s.r * 0.44 * (1.0 - 0.5 * q)), s.col, Pal.DARK, lw)
	for i in (3 if s.two else 0):
		var y := (float(i) - 1.0) * 0.52
		var a := x - 0.42
		var b := a - (0.5 if i == 1 else 0.36) * (1.0 - q)
		if a - b > 0.06:
			Ink.stroke(ci, _at(s, a, y), _at(s, b, y), lw * 1.3, Pal.DARK)


## The one light line along the plate.
static func _shine(ci: CanvasItem, s: Fx.Shape, x: float, y: float, h: float, lw: float) -> void:
	Ink.stroke(ci, _at(s, x + 0.12, y - h), _at(s, x + 0.2, y + h * 0.3), lw * 0.8, Pal.LIGHT)


# --- axe: a log splits -------------------------------------------------------------------------------------------------

static var WEDGE_U := PackedVector2Array([Vector2(-0.86, 0.0), Vector2(-0.34, 0.27), Vector2(0.26, 0.5), Vector2(0.92, 0.66),
	Vector2(1.05, 0.34), Vector2(0.98, 0.0)])     # one half of the log: its straight side is the split


static func _wedge(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var n := _across(s)
	if solid:
		for i in 2:
			Ink.form(ci, WEDGE_U, _at(s, 0.1, 0.0), s.b * (s.r * 0.78), n * (s.r * (1.1 if i == 0 else -1.1)), Pal.DARK, Pal.DARK, 2.0, Vector2(0.3, 0.12), 1)
		return
	for i in 2:
		var w := 1.0 if i == 0 else -1.0
		# both halves turn about the point of the wedge: the split opens toward the far side
		var turn := (0.24 * o + 0.36 * q) * w
		var bx := s.b.rotated(turn) * (s.r * (1.06 - 0.3 * q))
		var by := n.rotated(turn) * (w * s.r * (1.02 - 0.34 * q))
		var c := _at(s, -0.86 + 0.3 * q, (0.02 + 0.2 * q) * w) + bx * 0.86
		Ink.form(ci, WEDGE_U, c, bx, by, s.col if i == 0 else Pal.LIGHT, Pal.DARK, lw * 1.12, Vector2(0.3, 0.16), 1)
	# chips to both sides
	for i in (4 if s.two else 0):
		var w := 1.0 if i % 2 == 0 else -1.0
		var far := float(i / 2)
		var x := -0.24 + 0.5 * far + 0.12 * q
		var y := (0.62 + 0.24 * o + 0.3 * far + (0.62 + s.wild) * q) * w
		_chip(ci, _at(s, x, y), s.r * 0.26 * (1.0 - 0.35 * q), s.r * 0.13, s.b.angle() + (0.7 + far + 1.6 * q) * w, Pal.DARK, 0.0)


# --- medic: one fat drop -------------------------------------------------------------------------------------------------

static var DROP_U := Ink.closed_curve(PackedVector2Array([Vector2(-1.5, 0.0), Vector2(-0.86, -0.36), Vector2(-0.3, -0.82), Vector2(0.36, -0.9), Vector2(0.86, -0.5),
	Vector2(1.0, 0.04), Vector2(0.82, 0.56), Vector2(0.32, 0.92), Vector2(-0.34, 0.8), Vector2(-0.88, 0.34)]), 3)


const DROPS := [0.2, -0.24, 0.1]


static func _drop(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var n := _across(s)
	if solid:
		Ink.form(ci, DROP_U, _at(s, 0.1, 0.0), s.b * (s.r * 0.56), n * (s.r * 0.86), Pal.DARK, Pal.DARK, 2.0)
		return
	var big := s.r * (0.3 + 0.24 * o) * (1.0 - 0.7 * q)
	# (white round its colour: it lands in the middle of the job's own jet, which has the same colour)
	var at := _at(s, 0.12 + 0.2 * q, 0.0)
	Ink.form(ci, DROP_U, at, s.b * big, n * (big * (1.02 - 0.2 * q)), Pal.LIGHT, Pal.DARK, lw)
	Ink.form(ci, DROP_U, at + s.b * (big * 0.03), s.b * (big * 0.8), n * (big * 0.78), s.col, s.col, 2.0)
	for i in (3 if s.two else 1):
		var x := 0.92 + 0.36 * float(i) * o + (0.5 + 0.2 * float(i) + s.wild) * q
		var y: float = DROPS[i]
		var sz := s.r * (0.17 - 0.03 * float(i)) * (1.0 - 0.5 * q)
		if sz > 2.0:
			Ink.form(ci, DROP_U, _at(s, x, y), s.b * sz, n * sz, Pal.LIGHT if i == 1 else s.col, Pal.DARK, lw * 0.8)


# --- hacker: small squares that jump -----------------------------------------------------------------------------------

const CELLS := [[-0.5, -0.42, 0.34], [0.52, -0.7, 0.42], [-0.62, 0.5, 0.26], [0.7, 0.24, 0.32], [0.1, 0.78, 0.4], [-0.08, -0.9, 0.24], [1.0, -0.26, 0.24]]   # x, y (screen), size


static func _pixel(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, q: float, lw: float) -> void:
	var u := maxf(roundf(s.r * 0.12), 3.0)                  # everything sits on this grid
	if solid:
		_square(ci, s.a, u * 6.0, s.col, lw)
		return
	var step := int(ot * 30.0)                              # a new place every two frames, nothing in between
	var cnt := 7 if s.two else 4
	for i in cnt:
		if q > 0.0 and (i + step) % 2 == 0:
			continue
		var f: Array = CELLS[(i + s.seed) % 7 if s.two else i + 1]
		var k := 0.62 + 0.2 * float(mini(step + i % 2, 4)) + 0.3 * float(int(q * 3.0))
		var c := Vector2(float(f[0]), float(f[1])) * k + s.b * 0.22
		c = s.a + (c * s.r / u).round() * u
		_square(ci, c, maxf(roundf(float(f[2]) * s.r / u), 2.0) * u, s.col if i % 3 != 1 else Pal.LIGHT, lw * 0.85)


static func _square(ci: CanvasItem, c: Vector2, w: float, fill: Color, lw: float) -> void:
	var h := w * 0.5
	if lw > 0.0:
		Ink.rect(ci, Rect2(c.x - h - lw * 0.5, c.y - h - lw * 0.5, w + lw, w + lw), Pal.DARK)
		h -= lw * 0.5
	Ink.rect(ci, Rect2(c.x - h, c.y - h, h * 2.0, h * 2.0), fill)


# --- driver: a bumper and the road behind it -----------------------------------------------------------------------------

static var BOW_U := Ink.closed_curve(PackedVector2Array([Vector2(-0.3, -0.98), Vector2(-0.06, -0.94), Vector2(0.14, -0.6), Vector2(0.24, -0.2), Vector2(0.24, 0.24),
	Vector2(0.13, 0.62), Vector2(-0.08, 0.95), Vector2(-0.32, 0.96), Vector2(-0.2, 0.56), Vector2(-0.12, 0.2), Vector2(-0.12, -0.2), Vector2(-0.19, -0.58)]), 3)


static func _bumper(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var n := _across(s)
	var x := 0.34 + 0.4 * o + (0.6 + s.wild) * q
	if solid:
		# the bow alone is too thin for a white body to stand on: the first frame is a full pad
		Ink.form(ci, GLOVE_U, _at(s, 0.1, 0.0), s.b * (s.r * 0.8), n * (s.r * 0.86), Pal.DARK, Pal.DARK, 2.0, Vector2(-0.1, 0.0), 1)
		return
	for i in range(0, 3, 1 if s.two else 2):
		var y := (float(i) - 1.0) * 0.44
		var ln := (1.9 if i == 1 else (1.55 if i == 0 else 1.3)) * (0.7 if not s.two else 1.0) * (1.0 - 0.85 * q)
		var a := x - 0.32 - (0.0 if i == 1 else 0.08)
		Ink.taper(ci, _at(s, a, y), _at(s, a - ln, y), lw * 1.7, lw * 1.2, Pal.DARK)
	Ink.form(ci, BOW_U, _at(s, x, 0.0), s.b * (s.r * 1.1 * (1.0 - 0.3 * q)), n * (s.r * 0.84 * (1.0 - 0.45 * q)),
		s.col, Pal.DARK, lw, Vector2(0.05, 0.0), 1)


# --- batter: a flash, and then one long line --------------------------------------------------------------------------------

## A ball in the moment it is hit: flat where the bat stands, bulging away from it.
static var BALL_U := Ink.closed_curve(PackedVector2Array([Vector2(-0.7, 0.04), Vector2(-0.66, -0.58), Vector2(-0.22, -1.0), Vector2(0.44, -0.9),
	Vector2(0.98, -0.36), Vector2(1.04, 0.24), Vector2(0.6, 0.82), Vector2(-0.12, 1.04), Vector2(-0.62, 0.68)]), 3)


static func _ball(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	if solid:
		Ink.form(ci, BALL_U, _at(s, 0.2, 0.0), s.b * (s.r * 0.56), _across(s) * (s.r * 0.56), Pal.DARK, Pal.DARK, 2.0)
		return
	# the flash the bat leaves
	var rad := s.r * (0.66 * o)
	if q <= 0.0:
		Ink.form(ci, BALL_U, s.a, s.b * rad, _across(s) * (rad if s.seed % 2 == 0 else -rad), Pal.LIGHT, Pal.DARK, lw * 1.1)
	else:
		for i in 2:
			var w := 1.0 if i == 0 else -1.0
			var sp := 0.8 * (1.0 - 0.6 * q)
			_band(ci, s.a, s.b, _across(s) * w, rad * (1.08 + 0.4 * q), 1.9 - sp, 1.9 + sp, lw * 1.5, lw * 1.5, Pal.DARK, 0.0)
	# the line: it is out at once, the ball at its head, and it runs off after the body
	var far := (3.3 if s.two else 2.3) * (0.5 + 0.5 * o) + 0.6 * q
	var tail := lerpf(0.2, far - 0.3, q)
	_bar(ci, _at(s, tail, 0.0), _at(s, far, 0.0), s.r * 0.07 + 1.0, s.col, lw * 0.8)
	var ball := s.r * 0.17 + 2.0
	Ink.disc(ci, _at(s, far, 0.0), ball + lw, Pal.DARK)
	Ink.disc(ci, _at(s, far, 0.0), ball, Pal.LIGHT)


# --- cook: it rings on both sides -------------------------------------------------------------------------------------------

const RINGS := [0.8, 0.62, 0.4]         # half the angle of each stroke, inner to outer


static func _pan(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, o: float, q: float, lw: float) -> void:
	if solid:
		Ink.oval(ci, s.a, Vector2.RIGHT, s.r * 0.6, s.r * 0.48, Pal.DARK)
		return
	# it always rings left and right of the body: that is where there is paper
	var lean := clampf(s.b.x * s.b.y, -0.5, 0.5) * 0.7
	for i in 2:
		var side := (0.0 if i == 0 else PI) + lean
		# the side he stands on: fewer and closer, nothing rings over the cook himself
		var near := (s.b.x > 0.0) == (i == 1)
		if near and not s.two:
			continue
		for k in ((2 if near else 3) if s.two else 1):
			var buzz := 0.05 * sin(ot * 190.0 + PI * float(k) + float(i))
			var rad := s.r * (0.62 + 0.32 * float(k) * o + buzz + (0.3 + s.wild) * q) * (0.82 if near else 1.0)
			var half := (float(RINGS[k]) + 0.12) * (1.0 - 0.6 * q) * (1.1 if (k + i) % 2 == 0 else 0.84)
			var mid := side + 0.07 * (float((s.seed / 7 + k * 3 + i) % 5) - 2.0)
			# fat in the middle, run out to points: strokes of a pen, not pipes
			var w := (s.r * 0.13 + lw) * (1.0 - 0.22 * float(k)) * (1.0 - 0.5 * q)
			if k == 0:
				Ink.crescent(ci, s.a, rad + lw, mid - half - 0.12, mid + half + 0.12, w + lw * 2.0, Pal.DARK, 0.5, 14, 1.12)
				Ink.crescent(ci, s.a, rad, mid - half, mid + half, w, s.col, 0.5, 14, 1.12)
			else:
				Ink.crescent(ci, s.a, rad, mid - half, mid + half, w, Pal.DARK, 0.5, 14, 1.12)


# --- boxer: a padded puff, flat in front ------------------------------------------------------------------------------------

static var GLOVE_U := Ink.closed_curve(PackedVector2Array([Vector2(0.42, -0.56), Vector2(0.47, 0.0), Vector2(0.42, 0.58), Vector2(0.16, 0.82), Vector2(-0.2, 0.86),
	Vector2(-0.42, 0.62), Vector2(-0.74, 0.62), Vector2(-0.86, 0.3), Vector2(-0.76, 0.02), Vector2(-0.9, -0.28), Vector2(-0.72, -0.62), Vector2(-0.4, -0.62),
	Vector2(-0.16, -0.88), Vector2(0.18, -0.8)]), 3)


static func _glove(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var n := _across(s)
	var k := s.r * (0.6 if solid else 0.96 * o * (1.0 - 0.5 * q))
	var flat := 1.0 + (0.12 * (1.0 - o) if not solid else 0.0)
	Ink.form(ci, GLOVE_U, _at(s, 0.0 - 0.24 * q, 0.0), s.b * k, n * (k * flat), Pal.DARK if solid else Pal.LIGHT, Pal.DARK, 2.0 if solid else lw, Vector2(-0.1, 0.0), 1)
	if solid:
		return
	if q <= 0.0:
		Ink.bow(ci, _at(s, 0.2, -0.44), _at(s, 0.34, 0.0), _at(s, 0.2, 0.46), s.r * 0.12 + 2.0, s.col, -1.0, 7)
	for i in (3 if s.two else 0):
		var y := (float(i) - 1.0) * 0.5
		var x0 := 0.66 + 0.34 * q
		var x1 := x0 + (0.42 if i == 1 else 0.32) * (1.0 - 0.8 * q)
		Ink.stroke(ci, _at(s, x0, y), _at(s, x1, y * 1.22), lw * 1.35, Pal.DARK)


# --- fireman: a crown of water ------------------------------------------------------------------------------------------------

const CROWN := [[-1.0, 0.86], [-0.5, 1.2], [0.0, 1.46], [0.48, 1.16], [1.02, 0.9]]       # angle, reach


static func _splash(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	if solid:
		Ink.form(ci, DROP_U, _at(s, 0.1, 0.0), s.b * (s.r * 0.58), _across(s) * (s.r * 0.88), s.col, Pal.DARK, lw)
		return
	for i in 5:
		if not s.two and (i == 1 or i == 3):
			continue
		var f: Array = CROWN[i]
		var d := s.b.rotated(float(f[0]) * (0.7 + 0.3 * o))
		var head := s.r * float(f[1]) * (0.45 + 0.55 * o) + s.r * (0.5 + s.wild) * q
		var tail := lerpf(s.r * (0.3 + 0.16 * o), head - s.r * 0.18, q)
		Fx._petal(ci, s.a + d * tail, s.a + d * head, s.r * 0.33 * (1.0 - 0.4 * q), s.col if i % 2 == 0 else Pal.LIGHT, Pal.DARK, lw * 0.9)


# --- fisher: flat, wide and low -------------------------------------------------------------------------------------------------

static var SPLAT_U := Ink.closed_curve(PackedVector2Array([Vector2(-1.42, 0.06), Vector2(-1.2, -0.2), Vector2(-0.82, -0.16), Vector2(-0.66, -0.4), Vector2(-0.24, -0.34),
	Vector2(0.06, -0.52), Vector2(0.4, -0.34), Vector2(0.78, -0.4), Vector2(0.92, -0.16), Vector2(1.3, -0.16), Vector2(1.46, 0.08), Vector2(1.1, 0.26),
	Vector2(0.62, 0.3), Vector2(0.24, 0.44), Vector2(-0.3, 0.34), Vector2(-0.72, 0.42), Vector2(-1.1, 0.24)]), 3)


static func _splat(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var c := s.a + Vector2(0.0, s.r * 0.14)
	if solid:
		Fx._blob(ci, c, s.r * 0.8, 6, s.seed + 17, 0.3, 1.0, Vector2.ZERO, 0.0, 0.4, Pal.DARK, Pal.DARK, 0.0)
		return
	if q < 0.5:
		var wide := s.r * 0.96 * o * (1.0 - 0.25 * q) * (1.0 if s.b.x >= 0.0 else -1.0)
		var high := s.r * (1.5 - 0.5 * o) * (1.0 - 0.5 * q)          # it slaps flat: tall first, then wide
		Ink.form(ci, SPLAT_U, c, Vector2(wide, 0.0), Vector2(0.0, high), Pal.LIGHT, Pal.DARK, lw, Vector2.ZERO, 1)
		Ink.form(ci, SPLAT_U, c + Vector2(0.0, high * 0.03), Vector2(wide * -0.58, 0.0), Vector2(0.0, high * 0.5), s.col, s.col, 2.0, Vector2.ZERO, 1)
	for i in (4 if s.two else 0):
		var w := 1.0 if i % 2 == 0 else -1.0
		var far := float(i / 2)
		var from := c + Vector2(w * s.r * (1.02 - 0.5 * far), -s.r * (0.34 + 0.16 * far))
		var d := Vector2(w * (1.0 - 0.45 * far), -0.62).normalized()
		var head := from + d * (s.r * (0.36 * o + 0.55 * q))
		Fx._petal(ci, head - d * (s.r * 0.26 * (1.0 - 0.5 * q)), head, s.r * 0.16, Pal.LIGHT if far > 0.0 else s.col, Pal.DARK, lw * 0.8)


# --- carpenter: a nail --------------------------------------------------------------------------------------------------------------

static var NAIL_U := PackedVector2Array([Vector2(1.16, 0.0), Vector2(0.3, 0.29), Vector2(0.0, 0.94), Vector2(-0.29, 0.29), Vector2(-0.96, 0.0), Vector2(-0.29, -0.29), Vector2(0.0, -0.94), Vector2(0.3, -0.29)])


static func _nail(ci: CanvasItem, s: Fx.Shape, solid: bool, o: float, q: float, lw: float) -> void:
	var d := s.b.rotated(0.18 if s.seed % 2 == 0 else -0.18)
	var n := d.orthogonal()
	if solid:
		Ink.form(ci, NAIL_U, s.a, d * (s.r * 0.8), n * (s.r * 0.8), Pal.DARK, Pal.DARK, 2.0, Vector2.ZERO, 1)
		return
	var k := s.r * 0.98 * o * (1.0 - 0.72 * q)
	if q < 0.6:
		Ink.form(ci, NAIL_U, s.a, d * k, n * k, Pal.LIGHT, Pal.DARK, lw, Vector2.ZERO, 1)
	for i in 4:
		if not s.two and i > 1:
			break
		var a := d.angle() + PI * 0.25 + PI * 0.5 * float(i if s.two else i * 2)
		var c := s.a + Mx.dir(a) * (s.r * (0.52 + 0.24 * o + (0.6 + s.wild) * q))
		_chip(ci, c, s.r * 0.22 * (1.0 - 0.3 * q), s.r * 0.2 * (1.0 - 0.3 * q), a + 0.4 + 1.4 * q, s.col, lw * 0.75)


# --- magician: a clover flips open ---------------------------------------------------------------------------------------------------

static var CLOVER_U := _clover_u()


static func _clover_u() -> PackedVector2Array:
	var c := PackedVector2Array()
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * float(i)
		var k: float = [1.0, 0.94, 1.04, 0.97][i]
		c.append(Mx.dir(a - PI * 0.25) * 0.3)
		c.append(Mx.dir(a - 0.56) * 0.8 * k)
		c.append(Mx.dir(a - 0.24) * 1.04 * k)
		c.append(Mx.dir(a + 0.2) * 1.06 * k)
		c.append(Mx.dir(a + 0.54) * 0.82 * k)
	return Ink.closed_curve(c, 3)


static func _clover(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, q: float, lw: float) -> void:
	# like a card turned over: a thin edge, then the whole face (a little too wide), and it turns away again
	var u := minf(1.0, ot / 0.06)
	var open := 0.12 if solid else Mx.ease(Mx.E.OUT_BACK, u)
	open = maxf(open * (1.0 - 0.9 * q), 0.1)
	var rise := Vector2(0.0, -s.r * 0.3 * q)
	var k := s.r * 0.94 * (1.0 - 0.25 * q)
	var tilt := 0.14 if s.seed % 2 == 0 else -0.14
	var bx := Mx.dir(tilt) * k
	var by := Mx.dir(tilt + PI * 0.5) * k
	Ink.form(ci, CLOVER_U, s.a + rise, bx * open, by, Pal.DARK if solid else Pal.LIGHT, Pal.DARK, lw, Vector2.ZERO, 1)
	if not solid and open > 0.4:
		Ink.form(ci, CLOVER_U, s.a + rise, bx * (open * 0.42), by * 0.42, s.col, s.col, 2.0, Vector2.ZERO, 1)


# --- trainer: a disc, and his dog ----------------------------------------------------------------------------------------------------------

static var DISC_U := _disc_u()


static func _disc_u() -> PackedVector2Array:
	var c := PackedVector2Array()
	for i in 31:
		var a := lerpf(0.42, TAU - 0.42, float(i) / 30.0)
		c.append(Mx.dir(a) * (1.0 + 0.03 * sin(a * 2.0 + 0.7)))
	return c


static func _disc(ci: CanvasItem, s: Fx.Shape, solid: bool, ot: float, o: float, q: float, lw: float) -> void:
	if solid:
		Ink.oval(ci, s.a, _across(s), s.r * 0.6 + lw, s.r * 0.22 + lw, Pal.DARK)
		Ink.oval(ci, s.a, _across(s), s.r * 0.6, s.r * 0.22, s.col)
		return
	var turn := s.b.angle() + PI + 7.0 * minf(ot, 0.12) + 1.2 * q
	var k := s.r * (0.72 * o + 0.34 * q)
	var w := s.r * 0.15 * (1.0 - 0.5 * q) + 1.0
	var bx := Mx.dir(turn) * k
	var by := Mx.dir(turn + PI * 0.5) * (k * 0.94)
	var from := s.a + s.b * (s.r * 0.12 * q)
	Ink.line_form(ci, DISC_U, from, bx, by, w + lw * 2.0, Pal.DARK)
	Ink.line_form(ci, DISC_U, from, bx, by, w, s.col)


static var TOOTH_U := Ink.closed_curve(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.5, 0.26), Vector2(0.06, 0.48), Vector2(-0.12, 0.3), Vector2(-0.14, -0.3), Vector2(0.06, -0.48), Vector2(0.5, -0.26)]), 3)


static func _bite(ci: CanvasItem, s: Fx.Shape, q: float, lw: float) -> void:
	# open jaws on the first frame, shut on the third, and they let go
	var shut := minf(1.0, maxf(s.rt - 0.017, 0.0) / 0.033)
	var far := lerpf(0.62, -0.14, shut * shut) + 0.5 * q
	for i in 2:
		var w := 1.0 if i == 0 else -1.0
		for k in 3:
			var mid := k == 1
			var x := (float(k) - 1.0) * 0.52 + (0.13 if i == 0 else -0.13)
			var ln := (0.74 if mid else 0.56) * (1.0 - 0.45 * q)
			var gum := far + (0.7 if mid else 0.62)            # the row bends round the jaw
			var way := _across(s) * -w
			Ink.form(ci, TOOTH_U, _at(s, x, gum * w), way * (s.r * ln), s.b * (s.r * 0.5 * (1.0 - 0.3 * q)), s.col if mid else Pal.LIGHT, Pal.DARK, lw * 0.85, Vector2(0.2, 0.0), 1)
