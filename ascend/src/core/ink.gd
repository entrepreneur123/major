class_name Ink
## The whole look in one place: paper, ink and ONE accent. Plus the stroke helpers every
## drawable uses, so line quality is decided here and nowhere else.

const PAPER := Color("f1eee5")
const PAPER_SHADE := Color("e6e2d6")
const PAPER_LINE := Color("d2cdbf")
const INK := Color("131416")
const INK_SOFT := Color("46484e")
const INK_FAINT := Color("8e9096")
const RED := Color("e5391f")          # danger, crit, telegraphs, hit flash — nothing else
const WHITE := Color(1, 1, 1)

## Prism (iridescent) bands — used ONLY by prism cards / prism effects.
const PRISM := [Color("35e0ff"), Color("ff3df0"), Color("ffe14a")]

const AA := true                       # antialiased primitives (see docs/TECH.md for the measurement)


static func a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, alpha)


## A straight stroke with round caps.
static func stroke(ci: CanvasItem, p0: Vector2, p1: Vector2, w: float, col: Color) -> void:
	ci.draw_line(p0, p1, col, w, AA)
	var r := w * 0.5
	ci.draw_circle(p0, r, col, true, -1.0, AA)
	ci.draw_circle(p1, r, col, true, -1.0, AA)


## A two-segment limb (round caps and a round joint).
static func limb(ci: CanvasItem, p0: Vector2, p1: Vector2, p2: Vector2, w: float, col: Color) -> void:
	ci.draw_line(p0, p1, col, w, AA)
	ci.draw_line(p1, p2, col, w, AA)
	var r := w * 0.5
	ci.draw_circle(p0, r, col, true, -1.0, AA)
	ci.draw_circle(p1, r, col, true, -1.0, AA)
	ci.draw_circle(p2, r, col, true, -1.0, AA)


## A stroke that tapers from width w0 at p0 to w1 at p1 (drawn as one quad + caps).
static func taper(ci: CanvasItem, p0: Vector2, p1: Vector2, w0: float, w1: float, col: Color) -> void:
	var d := p1 - p0
	if d.length_squared() < 0.01:
		return
	var n := d.normalized().orthogonal()
	var pts := PackedVector2Array([p0 + n * w0 * 0.5, p1 + n * w1 * 0.5, p1 - n * w1 * 0.5, p0 - n * w0 * 0.5])
	ci.draw_primitive(pts, PackedColorArray([col, col, col, col]), PackedVector2Array())
	if w0 > 1.5:
		ci.draw_circle(p0, w0 * 0.5, col, true, -1.0, AA)
	if w1 > 1.5:
		ci.draw_circle(p1, w1 * 0.5, col, true, -1.0, AA)


## Filled ellipse (ground shadows, puddles). Uses the draw transform, then restores `xf`.
static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	ci.draw_set_transform(c, 0.0, Vector2(1.0, ry / rx))
	ci.draw_circle(Vector2.ZERO, rx, col, true, -1.0, AA)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A crescent ("slash") between angles a0..a1 (radians) around c. The blade is thickest at
## `peak` (0..1 along the arc) and tapers to points at both ends. `inner` pulls the inner edge
## toward the centre (1 = full moon wedge, 0 = hairline). Drawn as quads, so it can never fail
## triangulation.
static func crescent(ci: CanvasItem, c: Vector2, radius: float, a0: float, a1: float, thick: float,
		col: Color, peak: float = 0.6, segs: int = 18, squash: float = 1.0) -> void:
	if absf(a1 - a0) < 0.01 or thick <= 0.2:
		return
	var prev_o := Vector2.ZERO
	var prev_i := Vector2.ZERO
	var cols := PackedColorArray([col, col, col, col])
	var no_uv := PackedVector2Array()
	for i in segs + 1:
		var u := float(i) / float(segs)
		var ang := lerpf(a0, a1, u)
		# width profile: 0 at the tail, max at `peak`, 0 at the head
		var w: float
		if u < peak:
			w = sin(u / peak * PI * 0.5)
		else:
			w = cos((u - peak) / (1.0 - peak) * PI * 0.5)
		w = maxf(w, 0.0) * thick
		var dirv := Vector2(cos(ang), sin(ang) * squash)
		var o := c + dirv * radius
		var inn := c + dirv * (radius - w)
		if i > 0:
			ci.draw_primitive(PackedVector2Array([prev_o, o, inn, prev_i]), cols, no_uv)
		prev_o = o
		prev_i = inn


## Regular-ish ink blot: a circle with a few satellite drops. Deterministic from `seed`.
static func blot(ci: CanvasItem, c: Vector2, r: float, col: Color, seed: int, squash: float = 0.55) -> void:
	ellipse(ci, c, r, r * squash, col)
	var s := seed
	for i in 5:
		s = (s * 1103515245 + 12345) & 0x7fffffff
		var ang := float(s % 628) / 100.0
		s = (s * 1103515245 + 12345) & 0x7fffffff
		var dist := r * (0.75 + float(s % 60) / 100.0)
		s = (s * 1103515245 + 12345) & 0x7fffffff
		var rr := r * (0.12 + float(s % 22) / 100.0)
		ellipse(ci, c + Vector2(cos(ang) * dist, sin(ang) * dist * squash), rr, rr * squash, col)
