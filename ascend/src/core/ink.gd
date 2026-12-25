class_name Ink
## The whole look in one place: paper, ink and ONE accent — plus the stroke helpers every drawable
## uses, so line quality and draw cost are decided here and nowhere else.
##
## HOW IT DRAWS. Every helper emits untextured `draw_primitive` quads whose UVs encode a signed
## distance (|UV| = 1 is the edge). The shared material `Ink.mat()` turns that into a 1-pixel
## antialiased edge at any zoom / stretch. Because every quad uses the same material and no
## texture, the renderer merges whole frames of figures, particles and slashes into a few draw
## calls (measured: 40 figures + 600 particles + 40 crescents = 1 call; AA circles cost 2 each).
##
## RULES for any CanvasItem that calls Ink.* / Rig.draw:
##   1. set `material = Ink.mat()` on it once (Player, Enemy, Projectile and the Fx layers do);
##   2. plain engine draws (`draw_line`, `draw_circle`, `draw_rect`, `draw_string`, polygons, arcs)
##      still render normally on that node, but circles / polygons / arcs / text each cost their own
##      draw call and split the batch — prefer Ink.disc / Ink.ring / Ink.quad / Ink.rect in anything
##      drawn every frame.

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

const AA := true                       # for the rare plain draw_* call that still wants engine AA
const PAD := 1.0                       # canvas px added around a shape so its AA fringe is not clipped

const UVO := 8.0                       # SDF quads carry UV + 8; plain draws (UV in 0..1) pass through
const MIN_R := 0.34                    # keeps |uv| <= 4 so the two UV ranges can never overlap

const UVG := 24.0                      # soft-glow quads carry UV + 24: |UV - 24| is 0 at the core, 1 at the rim

const SHADER_BODY := "
// Ink quads encode a signed distance in UV, shifted by +8: |UV - 8| == 1 is the shape edge.
//   disc: (UV - 8) = local pos / radius;  stroke body / ribbon: (UV - 8) = (0, dist / half_width).
// Glow quads are shifted by +24 instead: alpha falls off smoothly from the core to the rim.
// Everything else on the node (draw_rect, draw_string, textures, lines: UV within 0..1) is left alone.
void fragment() {
	float glow = step(16.0, UV.x);
	vec2 uv = UV - vec2(8.0 + 16.0 * glow);
	float d = length(uv);
	vec2 n = d > 1e-4 ? uv / d : vec2(0.0, 1.0);
	float g = length(vec2(dot(dFdx(UV), n), dot(dFdy(UV), n)));
	float aa = clamp(0.5 + (1.0 - d) / max(g, 1e-6), 0.0, 1.0);
	float soft = clamp(1.0 - d, 0.0, 1.0);
	soft = soft * soft * (3.0 - 2.0 * soft);
	COLOR.a *= mix(1.0, mix(aa, soft * soft, glow), step(3.0, UV.x));
}"
const SHADER := "shader_type canvas_item;" + SHADER_BODY
const SHADER_ADD := "shader_type canvas_item;\nrender_mode blend_add;" + SHADER_BODY

static var _mat_add: ShaderMaterial = null
static var _mat: ShaderMaterial = null
static var _p := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _c := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
static var _uv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _uv0 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _uvr := PackedVector2Array([Vector2(8, 7), Vector2(8, 7), Vector2(8, 9), Vector2(8, 9)])
static var _p3 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _c3 := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK])
static var _uv3 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## The one shared material. Assign it to every node that draws with Ink.
static func mat() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


## Additive twin of mat(): everything drawn on a node with this material ADDS light (glows, sparks,
## energy). Put glows on their own node (one extra draw call per such node, not per shape).
static func add_mat() -> ShaderMaterial:
	if _mat_add == null:
		var sh := Shader.new()
		sh.code = SHADER_ADD
		_mat_add = ShaderMaterial.new()
		_mat_add.shader = sh
	return _mat_add


static func a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, alpha)


static func _col(col: Color) -> void:
	_c[0] = col
	_c[1] = col
	_c[2] = col
	_c[3] = col


## Filled circle.
static func disc(ci: CanvasItem, p: Vector2, radius: float, col: Color) -> void:
	if radius < MIN_R:
		return
	var h := radius + PAD
	var k := h / radius
	_uv[0] = Vector2(UVO - k, UVO - k)
	_uv[1] = Vector2(UVO + k, UVO - k)
	_uv[2] = Vector2(UVO + k, UVO + k)
	_uv[3] = Vector2(UVO - k, UVO + k)
	_p[0] = Vector2(p.x - h, p.y - h)
	_p[1] = Vector2(p.x + h, p.y - h)
	_p[2] = Vector2(p.x + h, p.y + h)
	_p[3] = Vector2(p.x - h, p.y + h)
	_col(col)
	ci.draw_primitive(_p, _c, _uv)


## Soft radial glow: full colour at the centre fading to nothing at `radius`. Works on both
## materials; on an add_mat() node it reads as light.
static func glow(ci: CanvasItem, p: Vector2, radius: float, col: Color, squash: float = 1.0) -> void:
	if radius < MIN_R:
		return
	var ry := radius * squash
	_uv[0] = Vector2(UVG - 1.0, UVG - 1.0)
	_uv[1] = Vector2(UVG + 1.0, UVG - 1.0)
	_uv[2] = Vector2(UVG + 1.0, UVG + 1.0)
	_uv[3] = Vector2(UVG - 1.0, UVG + 1.0)
	_p[0] = Vector2(p.x - radius, p.y - ry)
	_p[1] = Vector2(p.x + radius, p.y - ry)
	_p[2] = Vector2(p.x + radius, p.y + ry)
	_p[3] = Vector2(p.x - radius, p.y + ry)
	_col(col)
	ci.draw_primitive(_p, _c, _uv)


## Soft glowing line: brightest along p0-p1, fading to nothing `w` px to each side (round ends).
static func glow_line(ci: CanvasItem, p0: Vector2, p1: Vector2, w: float, col: Color) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.01 or w < MIN_R:
		glow(ci, p0, w, col)
		return
	var u := d / l
	var n := Vector2(-u.y, u.x) * w
	var e := u * w
	_col(col)
	# body
	_p[0] = p0 - n
	_p[1] = p1 - n
	_p[2] = p1 + n
	_p[3] = p0 + n
	_uv[0] = Vector2(UVG, UVG - 1.0)
	_uv[1] = Vector2(UVG, UVG - 1.0)
	_uv[2] = Vector2(UVG, UVG + 1.0)
	_uv[3] = Vector2(UVG, UVG + 1.0)
	ci.draw_primitive(_p, _c, _uv)
	# end caps (half glows)
	_p[0] = p0 - e - n
	_p[1] = p0 - n
	_p[2] = p0 + n
	_p[3] = p0 - e + n
	_uv[0] = Vector2(UVG - 1.0, UVG - 1.0)
	_uv[1] = Vector2(UVG, UVG - 1.0)
	_uv[2] = Vector2(UVG, UVG + 1.0)
	_uv[3] = Vector2(UVG - 1.0, UVG + 1.0)
	ci.draw_primitive(_p, _c, _uv)
	_p[0] = p1 - n
	_p[1] = p1 + e - n
	_p[2] = p1 + e + n
	_p[3] = p1 + n
	_uv[0] = Vector2(UVG, UVG - 1.0)
	_uv[1] = Vector2(UVG + 1.0, UVG - 1.0)
	_uv[2] = Vector2(UVG + 1.0, UVG + 1.0)
	_uv[3] = Vector2(UVG, UVG + 1.0)
	ci.draw_primitive(_p, _c, _uv)


## Filled ellipse (ground shadows, puddles, flattened rings).
static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < MIN_R or ry < MIN_R:
		return
	var hx := rx + PAD
	var hy := ry + PAD
	var kx := hx / rx
	var ky := hy / ry
	_uv[0] = Vector2(UVO - kx, UVO - ky)
	_uv[1] = Vector2(UVO + kx, UVO - ky)
	_uv[2] = Vector2(UVO + kx, UVO + ky)
	_uv[3] = Vector2(UVO - kx, UVO + ky)
	_p[0] = Vector2(c.x - hx, c.y - hy)
	_p[1] = Vector2(c.x + hx, c.y - hy)
	_p[2] = Vector2(c.x + hx, c.y + hy)
	_p[3] = Vector2(c.x - hx, c.y + hy)
	_col(col)
	ci.draw_primitive(_p, _c, _uv)


## Stroke body with FLAT ends (use stroke() for round caps).
static func seg(ci: CanvasItem, p0: Vector2, p1: Vector2, w: float, col: Color) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.0001 or w <= 0.05:
		return
	var hw := maxf(w * 0.5, MIN_R)
	var k := (hw + PAD) / hw
	var n := Vector2(-d.y, d.x) * ((hw + PAD) / l)
	_uv[0] = Vector2(UVO, UVO - k)
	_uv[1] = Vector2(UVO, UVO - k)
	_uv[2] = Vector2(UVO, UVO + k)
	_uv[3] = Vector2(UVO, UVO + k)
	_p[0] = p0 - n
	_p[1] = p1 - n
	_p[2] = p1 + n
	_p[3] = p0 + n
	_col(col)
	ci.draw_primitive(_p, _c, _uv)


## A straight stroke with round caps.
static func stroke(ci: CanvasItem, p0: Vector2, p1: Vector2, w: float, col: Color) -> void:
	var r := w * 0.5
	disc(ci, p0, r, col)
	seg(ci, p0, p1, w, col)
	disc(ci, p1, r, col)


## A two-segment limb (round caps and a round joint).
static func limb(ci: CanvasItem, p0: Vector2, p1: Vector2, p2: Vector2, w: float, col: Color) -> void:
	var r := w * 0.5
	disc(ci, p0, r, col)
	seg(ci, p0, p1, w, col)
	disc(ci, p1, r, col)
	seg(ci, p1, p2, w, col)
	disc(ci, p2, r, col)


## A stroke that tapers from width w0 at p0 to w1 at p1 (round caps where it is thick enough).
static func taper(ci: CanvasItem, p0: Vector2, p1: Vector2, w0: float, w1: float, col: Color) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.01:
		return
	var h0 := maxf(w0 * 0.5, MIN_R)
	var h1 := maxf(w1 * 0.5, MIN_R)
	var n := Vector2(-d.y, d.x) / l
	var k0 := (h0 + PAD) / h0
	var k1 := (h1 + PAD) / h1
	_uv[0] = Vector2(UVO, UVO - k0)
	_uv[1] = Vector2(UVO, UVO - k1)
	_uv[2] = Vector2(UVO, UVO + k1)
	_uv[3] = Vector2(UVO, UVO + k0)
	_p[0] = p0 - n * (h0 + PAD)
	_p[1] = p1 - n * (h1 + PAD)
	_p[2] = p1 + n * (h1 + PAD)
	_p[3] = p0 + n * (h0 + PAD)
	_col(col)
	ci.draw_primitive(_p, _c, _uv)
	if w0 > 1.5:
		disc(ci, p0, h0, col)
	if w1 > 1.5:
		disc(ci, p1, h1, col)


## Solid convex quad (hard edges). Points in order around the shape.
static func quad(ci: CanvasItem, p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, col: Color) -> void:
	_p[0] = p0
	_p[1] = p1
	_p[2] = p2
	_p[3] = p3
	_col(col)
	ci.draw_primitive(_p, _c, _uv0)


## Solid axis-aligned box. Use instead of draw_rect on nodes that carry Ink.mat().
static func rect(ci: CanvasItem, r: Rect2, col: Color) -> void:
	quad(ci, r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), col)


## Quad with a colour per corner (gradients: p0 top-left, p1 top-right, p2 bottom-right, p3 bottom-left).
static func grad_quad(ci: CanvasItem, p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2,
		c0: Color, c1: Color, c2: Color, c3: Color) -> void:
	_p[0] = p0
	_p[1] = p1
	_p[2] = p2
	_p[3] = p3
	_c[0] = c0
	_c[1] = c1
	_c[2] = c2
	_c[3] = c3
	ci.draw_primitive(_p, _c, _uv0)


## Axis-aligned box with a vertical gradient.
static func grad_rect(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	grad_quad(ci, r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), top, top, bottom, bottom)


static func _corner(ci: CanvasItem, c: Vector2, rad: float, sx: float, sy: float, col: Color) -> void:
	var h := rad + PAD
	var k := h / rad
	_p[0] = c
	_p[1] = Vector2(c.x + sx * h, c.y)
	_p[2] = Vector2(c.x + sx * h, c.y + sy * h)
	_p[3] = Vector2(c.x, c.y + sy * h)
	_uv[0] = Vector2(UVO, UVO)
	_uv[1] = Vector2(UVO + k, UVO)
	_uv[2] = Vector2(UVO + k, UVO + k)
	_uv[3] = Vector2(UVO, UVO + k)
	_col(col)
	ci.draw_primitive(_p, _c, _uv)


## Solid rounded rectangle (panels, buttons, bars, pills). `radius` is clamped to half the short side,
## so a large radius gives a capsule. 7 primitives.
static func rrect(ci: CanvasItem, r: Rect2, radius: float, col: Color) -> void:
	var rad := minf(radius, minf(r.size.x, r.size.y) * 0.5)
	if rad < 0.75:
		rect(ci, r, col)
		return
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	if r.size.x > rad * 2.0:
		rect(ci, Rect2(x0 + rad, y0, r.size.x - rad * 2.0, r.size.y), col)
	if r.size.y > rad * 2.0:
		rect(ci, Rect2(x0, y0 + rad, rad, r.size.y - rad * 2.0), col)
		rect(ci, Rect2(x1 - rad, y0 + rad, rad, r.size.y - rad * 2.0), col)
	_corner(ci, Vector2(x0 + rad, y0 + rad), rad, -1.0, -1.0, col)
	_corner(ci, Vector2(x1 - rad, y0 + rad), rad, 1.0, -1.0, col)
	_corner(ci, Vector2(x1 - rad, y1 - rad), rad, 1.0, 1.0, col)
	_corner(ci, Vector2(x0 + rad, y1 - rad), rad, -1.0, 1.0, col)


## Outline of a rounded rectangle, `w` px wide, centred on the rect's edge (antialiased both sides).
static func rrect_line(ci: CanvasItem, r: Rect2, radius: float, w: float, col: Color) -> void:
	var rad := minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	if rad < 0.75:
		seg(ci, Vector2(x0 - w * 0.5, y0), Vector2(x1 + w * 0.5, y0), w, col)
		seg(ci, Vector2(x0 - w * 0.5, y1), Vector2(x1 + w * 0.5, y1), w, col)
		seg(ci, Vector2(x0, y0), Vector2(x0, y1), w, col)
		seg(ci, Vector2(x1, y0), Vector2(x1, y1), w, col)
		return
	if r.size.x > rad * 2.0:
		seg(ci, Vector2(x0 + rad, y0), Vector2(x1 - rad, y0), w, col)
		seg(ci, Vector2(x0 + rad, y1), Vector2(x1 - rad, y1), w, col)
	if r.size.y > rad * 2.0:
		seg(ci, Vector2(x0, y0 + rad), Vector2(x0, y1 - rad), w, col)
		seg(ci, Vector2(x1, y0 + rad), Vector2(x1, y1 - rad), w, col)
	var n := clampi(int(rad * 0.5), 4, 12)
	ring(ci, Vector2(x0 + rad, y0 + rad), rad, w, col, 1.0, PI, PI * 1.5, n)
	ring(ci, Vector2(x1 - rad, y0 + rad), rad, w, col, 1.0, PI * 1.5, TAU, n)
	ring(ci, Vector2(x1 - rad, y1 - rad), rad, w, col, 1.0, 0.0, PI * 0.5, n)
	ring(ci, Vector2(x0 + rad, y1 - rad), rad, w, col, 1.0, PI * 0.5, PI, n)


## Solid triangle.
static func tri(ci: CanvasItem, p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	_p3[0] = p0
	_p3[1] = p1
	_p3[2] = p2
	_c3[0] = col
	_c3[1] = col
	_c3[2] = col
	ci.draw_primitive(_p3, _c3, _uv3)


## Circle outline of width `w` (antialiased both sides). `squash` < 1 flattens it onto the ground;
## a0..a1 (radians) draws only part of it.
static func ring(ci: CanvasItem, c: Vector2, radius: float, w: float, col: Color, squash: float = 1.0,
		a0: float = 0.0, a1: float = TAU, segs: int = 0) -> void:
	if radius <= 0.1 or w <= 0.05:
		return
	if segs <= 0:
		segs = clampi(int(radius * absf(a1 - a0) / 14.0), 10, 48)
	var hw := w * 0.5
	var ro := radius + hw
	var ri := maxf(radius - hw, 0.0)
	var prev_o := Vector2.ZERO
	var prev_i := Vector2.ZERO
	_col(col)
	for i in segs + 1:
		var ang := lerpf(a0, a1, float(i) / float(segs))
		var dv := Vector2(cos(ang), sin(ang) * squash)
		var o := c + dv * ro
		var inn := c + dv * ri
		if i > 0:
			_p[0] = prev_o
			_p[1] = o
			_p[2] = inn
			_p[3] = prev_i
			ci.draw_primitive(_p, _c, _uvr)
		prev_o = o
		prev_i = inn


## A crescent ("slash") between angles a0..a1 (radians) around c. The blade is thickest at `peak`
## (0..1 along the arc) and tapers to points at both ends. Drawn as a quad strip: it can never
## fail triangulation, and both edges are antialiased.
static func crescent(ci: CanvasItem, c: Vector2, radius: float, a0: float, a1: float, thick: float,
		col: Color, peak: float = 0.6, segs: int = 18, squash: float = 1.0) -> void:
	if absf(a1 - a0) < 0.01 or thick <= 0.2:
		return
	var prev_o := Vector2.ZERO
	var prev_i := Vector2.ZERO
	_col(col)
	for i in segs + 1:
		var u := float(i) / float(segs)
		var ang := lerpf(a0, a1, u)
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
			_p[0] = prev_o
			_p[1] = o
			_p[2] = inn
			_p[3] = prev_i
			ci.draw_primitive(_p, _c, _uvr)
		prev_o = o
		prev_i = inn


## Filled circular sector (telegraph fans). Hard edges.
static func sector(ci: CanvasItem, c: Vector2, radius: float, a0: float, a1: float, col: Color, segs: int = 0) -> void:
	if radius <= 0.1:
		return
	if segs <= 0:
		segs = clampi(int(radius * absf(a1 - a0) / 16.0), 4, 32)
	var prev := c + Vector2(cos(a0), sin(a0)) * radius
	for i in range(1, segs + 1):
		var ang := lerpf(a0, a1, float(i) / float(segs))
		var q := c + Vector2(cos(ang), sin(ang)) * radius
		tri(ci, c, prev, q, col)
		prev = q


## Regular-ish ink blot: an ellipse with a few satellite drops. Deterministic from `seed`.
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
