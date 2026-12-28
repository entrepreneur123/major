class_name Ink
## Shape primitives: every drawable goes through these, so line quality and draw cost are decided
## here and nowhere else. (The COLOURS live in Pal; the constants below are legacy aliases.)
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
##
## WHAT TO REACH FOR
##   dots, heads          disc, ellipse
##   straight lines       stroke (round caps), seg (flat ends), taper, limb
##   curved lines         path (open polyline, round caps, optional taper)   — sample a curve, pass the points
##                        pressed (a width for every point: a pen line; the UI's boxes and rules, see UiKit.box)
##   outlined shapes      poly (fill) + loop (closed outline, even weight, mitred)   — see Kit for bodies
##   circles              ring (outline / arc), pie (filled sector with an AA arc edge), sector (hard edge)
##   boxes                rect, rrect, rrect_line (radius 0 = a crisp square-cornered frame), quad, tri
##   slashes              crescent
##   DRAWN SHAPES         closed_curve / open_curve (build once) + form / line_form (place, fill, contour); oval

# Legacy colour names (the first, ink-on-paper look). They resolve to today's palette so old code
# is never beige; NEW CODE NAMES COLOURS THROUGH Pal.* ONLY.
const PAPER := Pal.LIGHT
const PAPER_SHADE := Pal.TRACK
const PAPER_LINE := Pal.COURT_MID
const INK := Pal.DARK
const INK_SOFT := Pal.ENEMY_B
const INK_FAINT := Pal.MID
const RED := Pal.DANGER
const WHITE := Color(1, 1, 1)

## Prism (iridescent) bands — used ONLY by prism cards / prism effects.
const PRISM := Pal.PRISM

const AA := true                       # for the rare plain draw_* call that still wants engine AA
const PAD := 1.0                       # canvas px added around a shape so its AA fringe is not clipped

const UVO := 8.0                       # SDF quads carry UV + 8; plain draws (UV in 0..1) pass through
const MIN_R := 0.34                    # keeps |uv| <= 4 so the two UV ranges can never overlap

const UVG := 24.0                      # soft-glow quads carry UV + 24: |UV - 24| is 0 at the core, 1 at the rim

const SHADER_BODY := "
// the held effect pictures (Brush): three flat tones, one per channel: ink, the job's colour, white
uniform sampler2D fx_page0 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx_page1 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx_page2 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx_page3 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx_page4 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx_page5 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx_page6 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx_page7 : hint_default_black, filter_linear_mipmap, repeat_disable;
const vec3 FX_INK = vec3(0.0667, 0.0667, 0.0784);     // Pal.DARK
const vec3 FX_GOLD = vec3(1.0, 0.7059, 0.0);          // Pal.CRIT
const vec3 FX_FOE = vec3(0.3137, 0.3373, 0.4039);     // Pal.ENEMY

// A drawing of the held pictures. UV.x = 40 + 2 x slot + u, UV.y = 2 x mode + v (mode 1: white is gold, 2: one tone,
// 3: ink and the middle tone are two strengths of dye, 4: as it is; in 3 and 4 dye.a thins what the lines hold, never the lines; 5: the ink is an enemy's).
vec4 fx_drawing(vec2 at, vec2 dx, vec2 dy, vec4 dye) {
	float slot = floor((at.x - 40.0) * 0.5);
	float mode = floor(at.y * 0.5);
	vec2 q = vec2(at.x - 40.0 - 2.0 * slot, at.y - 2.0 * mode);
	vec3 t;
	dx *= 0.55;                                       // a level sharper than usual: the edge is set below
	dy *= 0.55;
	if (slot < 0.5) { t = textureGrad(fx_page0, q, dx, dy).rgb; }
	else if (slot < 1.5) { t = textureGrad(fx_page1, q, dx, dy).rgb; }
	else if (slot < 2.5) { t = textureGrad(fx_page2, q, dx, dy).rgb; }
	else if (slot < 3.5) { t = textureGrad(fx_page3, q, dx, dy).rgb; }
	else if (slot < 4.5) { t = textureGrad(fx_page4, q, dx, dy).rgb; }
	else if (slot < 5.5) { t = textureGrad(fx_page5, q, dx, dy).rgb; }
	else if (slot < 6.5) { t = textureGrad(fx_page6, q, dx, dy).rgb; }
	else { t = textureGrad(fx_page7, q, dx, dy).rgb; }
	// whatever size it is drawn at, every edge is one screen pixel soft, like Ink's own
	float c = t.r + t.g + t.b;
	float a = clamp((c - 0.46) / max(fwidth(c), 0.04) + 0.5, 0.0, 1.0);
	vec3 w = t / max(c, 1e-3);
	w = clamp((w - 0.5) / max(fwidth(w), vec3(0.08)) + 0.5, 0.0, 1.0);
	w /= max(w.r + w.g + w.b, 1e-3);
	bool own = mode > 2.5 && mode < 3.5;
	bool foe = mode > 4.5;
	vec3 col = w.r * (own ? dye.rgb : (foe ? FX_FOE : FX_INK)) + w.g * (own ? mix(vec3(1.0), dye.rgb, 0.4) : dye.rgb) + w.b * (mode > 0.5 && mode < 1.5 ? FX_GOLD : vec3(1.0));
	return vec4(mode > 1.5 && mode < 2.5 ? dye.rgb : col, a * mix(dye.a, 1.0, mode > 2.5 && !foe ? w.r : 0.0));
}

// Ink quads encode a signed distance in UV, shifted by +8: |UV - 8| == 1 is the shape edge.
//   disc: (UV - 8) = local pos / radius;  stroke body / ribbon: (UV - 8) = (0, dist / half_width).
// Glow quads are shifted by +24 instead: alpha falls off smoothly from the core to the rim.
// Everything else on the node (draw_rect, draw_string, textures, lines: UV within 0..1) is left alone.
void fragment() {
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	float glow = step(16.0, UV.x);
	vec2 uv = UV - vec2(8.0 + 16.0 * glow);
	float d = length(uv);
	vec2 n = d > 1e-4 ? uv / d : vec2(0.0, 1.0);
	float g = length(vec2(dot(dx, n), dot(dy, n)));
	float aa = clamp(0.5 + (1.0 - d) / max(g, 1e-6), 0.0, 1.0);
	float soft = clamp(1.0 - d, 0.0, 1.0);
	soft = soft * soft * (3.0 - 2.0 * soft);
	if (UV.x > 39.0) {
		COLOR = fx_drawing(UV, dx, dy, COLOR);
	} else {
		COLOR.a *= mix(1.0, mix(aa, soft * soft, glow), step(3.0, UV.x));
	}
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
static var _uv3s := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
# What the scratch arrays hold right now, so a run of like shapes does not write them again:
static var _cc := Color(-1.0, -1.0, -1.0, -1.0)      # the colour in _c (never a real colour = nothing yet)
static var _uvd := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])   # disc UVs ...
static var _dr := -1.0                               # ... for this radius
static var _uvs := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])   # stroke UVs ...
static var _sh := -1.0                               # ... for this half width


## The one shared material. Assign it to every node that draws with Ink.
static func mat() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		Brush.join(_mat)
	return _mat


## Additive twin of mat(): everything drawn on a node with this material ADDS light (glows, sparks,
## energy). Put glows on their own node (one extra draw call per such node, not per shape).
static func add_mat() -> ShaderMaterial:
	if _mat_add == null:
		var sh := Shader.new()
		sh.code = SHADER_ADD
		_mat_add = ShaderMaterial.new()
		_mat_add.shader = sh
		Brush.join(_mat_add)
	return _mat_add


static func a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, alpha)


## The four corners' colour. Consecutive shapes nearly always share it (a body's line, a figure's
## limbs), so the array is written only when the colour really changes.
static func _col(col: Color) -> void:
	if col == _cc:
		return
	_cc = col
	_c[0] = col
	_c[1] = col
	_c[2] = col
	_c[3] = col


## Filled circle.
static func disc(ci: CanvasItem, p: Vector2, radius: float, col: Color) -> void:
	if radius < MIN_R:
		return
	if radius != _dr:
		# a new size: its UVs (the dots of one drawing mostly share a size)
		_dr = radius
		var k := (radius + PAD) / radius
		_uvd[0] = Vector2(UVO - k, UVO - k)
		_uvd[1] = Vector2(UVO + k, UVO - k)
		_uvd[2] = Vector2(UVO + k, UVO + k)
		_uvd[3] = Vector2(UVO - k, UVO + k)
	var h := radius + PAD
	var x0 := p.x - h
	var x1 := p.x + h
	var y0 := p.y - h
	var y1 := p.y + h
	var qp := _p
	qp[0] = Vector2(x0, y0)
	qp[1] = Vector2(x1, y0)
	qp[2] = Vector2(x1, y1)
	qp[3] = Vector2(x0, y1)
	if col != _cc:
		_col(col)
	ci.draw_primitive(qp, _c, _uvd)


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
	if hw != _sh:
		_stroke_uv(hw)
	var n := Vector2(-d.y, d.x) * ((hw + PAD) / l)
	_p[0] = p0 - n
	_p[1] = p1 - n
	_p[2] = p1 + n
	_p[3] = p0 + n
	if col != _cc:
		_col(col)
	ci.draw_primitive(_p, _c, _uvs)


## UVs of an even stroke of half width `hw` into _uvs (seg and loop share them: one pen, one weight).
static func _stroke_uv(hw: float) -> void:
	_sh = hw
	var k := (hw + PAD) / hw
	_uvs[0] = Vector2(UVO, UVO - k)
	_uvs[1] = _uvs[0]
	_uvs[2] = Vector2(UVO, UVO + k)
	_uvs[3] = _uvs[2]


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
## Two quads, one per side of the centre line: each carries the true distance to its own edge, so
## the wedge is straight and symmetric however steep the taper is.
static func taper(ci: CanvasItem, p0: Vector2, p1: Vector2, w0: float, w1: float, col: Color) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.01:
		return
	var h0 := maxf(w0 * 0.5, MIN_R)
	var h1 := maxf(w1 * 0.5, MIN_R)
	var n := Vector2(-d.y, d.x) / l
	var unit := maxf(h0, h1)                    # px per UV unit: the centre line stays at >= 0
	if col != _cc:
		_col(col)
	_p[0] = p0
	_p[1] = p1
	var rim := Vector2(UVO, UVO + 1.0 + PAD / unit)
	_uv[2] = rim
	_uv[3] = rim
	for side in 2:
		var sn := n if side == 0 else -n
		var e0 := p0 + sn * h0
		var e1 := p1 + sn * h1
		var along := (e1 - e0).normalized()
		var out := Vector2(-along.y, along.x)
		if out.dot(sn) < 0.0:
			out = -out
		_p[2] = e1 + out * PAD
		_p[3] = e0 + out * PAD
		_uv[0] = Vector2(UVO, UVO + 1.0 + (p0 - e0).dot(out) / unit)
		_uv[1] = Vector2(UVO, UVO + 1.0 + (p1 - e0).dot(out) / unit)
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
	_cc = Color(-1.0, -1.0, -1.0, -1.0)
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
## a0..a1 (radians) draws only part of it. Segments are ~6 px long, so it never reads as a polygon.
static func ring(ci: CanvasItem, c: Vector2, radius: float, w: float, col: Color, squash: float = 1.0,
		a0: float = 0.0, a1: float = TAU, segs: int = 0) -> void:
	if radius <= 0.1 or w <= 0.05:
		return
	if segs <= 0:
		segs = clampi(int(radius * absf(a1 - a0) / 6.0), 12, 96)
	var hw := maxf(w * 0.5, MIN_R)
	var k := (hw + PAD) / hw
	var ro := radius + hw + PAD
	var ri := radius - hw - PAD
	var ki := k
	if ri < 0.0:
		# a ring thicker than its radius: the inner edge collapses to the centre
		ki = k * (radius / (hw + PAD))
		ri = 0.0
	_uv[0] = Vector2(UVO, UVO - k)
	_uv[1] = Vector2(UVO, UVO - k)
	_uv[2] = Vector2(UVO, UVO + ki)
	_uv[3] = Vector2(UVO, UVO + ki)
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
			ci.draw_primitive(_p, _c, _uv)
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


## Filled circular sector whose ARC edge is antialiased (the two straight edges are hard: put a
## stroke on them, or let them coincide with one). Telegraph fans, cooldown pies.
static func pie(ci: CanvasItem, c: Vector2, radius: float, a0: float, a1: float, col: Color, segs: int = 0) -> void:
	if radius < MIN_R or absf(a1 - a0) < 0.0001:
		return
	if segs <= 0:
		segs = clampi(int(absf(a1 - a0) / 0.2), 2, 32)
	var stepa := (a1 - a0) / float(segs)
	# the outer vertices sit far enough out that the chord between them clears the padded arc
	var kk := ((radius + PAD) / radius) / cos(stepa * 0.5)
	_c3[0] = col
	_c3[1] = col
	_c3[2] = col
	_p3[0] = c
	_uv3s[0] = Vector2(UVO, UVO)
	var d0 := Vector2(cos(a0), sin(a0))
	for i in range(1, segs + 1):
		var ang := a0 + stepa * float(i)
		var d1 := Vector2(cos(ang), sin(ang))
		_p3[1] = c + d0 * (radius * kk)
		_p3[2] = c + d1 * (radius * kk)
		_uv3s[1] = Vector2(UVO + d0.x * kk, UVO + d0.y * kk)
		_uv3s[2] = Vector2(UVO + d1.x * kk, UVO + d1.y * kk)
		ci.draw_primitive(_p3, _c3, _uv3s)
		d0 = d1


## Solid fill of a closed outline as a fan around `centre` (hard edges: stroke it with loop()).
## The outline must be star-convex around `centre` (every blob, box, drop and dome is).
## `n` = how many points of `pts` to use (-1 = all), so a shared scratch buffer can be passed.
## `skip` > 1 fans over every skip-th point only: fewer triangles for a fill whose edge is hidden
## under a stroke anyway (the chords cut at most a pixel or two inside the outline).
static func poly(ci: CanvasItem, pts: PackedVector2Array, centre: Vector2, col: Color, n: int = -1, skip: int = 1) -> void:
	if n < 0:
		n = pts.size()
	if n < 3:
		return
	# two fan triangles per call; index n means "back to the first point"
	if col != _cc:
		_col(col)
	var qp := _p                       # the scratch arrays by local name (see loop)
	var qc := _c
	var qu := _uv0
	qp[0] = centre
	var i := 0
	var step := skip * 2
	var body := n - step               # up to here a call's three points need no wrapping
	while i < body:
		qp[1] = pts[i]
		qp[2] = pts[i + skip]
		i += step
		qp[3] = pts[i]
		ci.draw_primitive(qp, qc, qu)
	while i < n:
		var i1 := mini(i + skip, n)
		var i2 := mini(i1 + skip, n)
		qp[1] = pts[i]
		qp[2] = pts[i1 % n]
		qp[3] = pts[i2 % n]
		ci.draw_primitive(qp, qc, qu)
		i = i2


## Outline of a closed polyline: ONE even line weight all the way round, mitred joints, both
## edges antialiased. Sample curves densely enough (a point every 6-10 px) and it reads as a
## drawn curve. Corners sharper than ~120 degrees are bevelled by the mitre limit.
static func loop(ci: CanvasItem, pts: PackedVector2Array, w: float, col: Color, n: int = -1) -> void:
	if n < 0:
		n = pts.size()
	if n < 3 or w <= 0.05:
		return
	# even weight, closed: each segment's direction is worked out once and shared by its two ends
	var hw := maxf(w * 0.5, MIN_R)
	var h := hw + PAD
	if hw != _sh:
		_stroke_uv(hw)
	if col != _cc:
		_col(col)
	# the scratch arrays by local name: a local is read far faster than a static, and a quad reads them 7 times
	var qp := _p
	var qc := _c
	var qu := _uvs
	var p := pts[0]
	var d0 := (p - pts[n - 1]).normalized()
	var first_a := Vector2.ZERO
	var first_b := Vector2.ZERO
	var prev_a := Vector2.ZERO
	var prev_b := Vector2.ZERO
	var last := n - 1
	for i in n:
		var q := pts[i + 1] if i < last else pts[0]
		var d1 := (q - p).normalized()
		if d1 == Vector2.ZERO:             # a doubled point: carry the direction through
			d1 = d0
		elif d0 == Vector2.ZERO:
			d0 = d1
		var tng := d0 + d1
		var tl := tng.length()
		tng = tng / tl if tl > 0.0001 else Vector2(-d0.y, d0.x)
		# mitre: the offset point is `h` away from BOTH neighbouring segments (limit 2.2 x)
		var reach := h / maxf(tng.x * d0.x + tng.y * d0.y, 0.45)
		var off := Vector2(-tng.y * reach, tng.x * reach)
		var a := p + off
		var b := p - off
		if i > 0:
			qp[0] = prev_a
			qp[1] = a
			qp[2] = b
			qp[3] = prev_b
			ci.draw_primitive(qp, qc, qu)
		else:
			first_a = a
			first_b = b
		prev_a = a
		prev_b = b
		d0 = d1
		p = q
	qp[0] = prev_a
	qp[1] = first_a
	qp[2] = first_b
	qp[3] = prev_b
	ci.draw_primitive(qp, qc, qu)


## An open polyline stroke with round caps; the width runs from `w0` at the first point to `w1`
## at the last (w1 < 0 = constant). Curved limbs, tails, whiskers, cords, swooshes.
static func path(ci: CanvasItem, pts: PackedVector2Array, w0: float, col: Color, w1: float = -1.0, n: int = -1,
		caps: bool = true) -> void:
	if n < 0:
		n = pts.size()
	if n < 2 or w0 <= 0.05:
		return
	if w1 < 0.0:
		w1 = w0
	_strip(ci, pts, n, false, w0, w1, col)
	if not caps:
		return                     # small marks and ends that something else covers: square ends
	if w0 > 1.5:
		disc(ci, pts[0], w0 * 0.5, col)
	if w1 > 1.5:
		disc(ci, pts[n - 1], w1 * 0.5, col)


## An open stroke whose width is given point by point (`ws`), and its colour too when `cols` is given: a line drawn with a pen
## that is pressed and let go. The two arrays are as long as `pts`. Give the ends a small width: they get no cap.
static func pressed(ci: CanvasItem, pts: PackedVector2Array, ws: PackedFloat32Array, col: Color, cols: PackedColorArray = PackedColorArray()) -> void:
	var n := pts.size()
	if n < 2:
		return
	var many := cols.size() == n
	if not many and col != _cc:
		_col(col)
	var qp := _p
	var qc := _c
	var qu := _uv
	var last := n - 1
	var prev_a := Vector2.ZERO
	var prev_b := Vector2.ZERO
	var prev_k := 1.0
	for i in n:
		var p := pts[i]
		var d := (pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]).normalized()
		var hw := maxf(ws[i] * 0.5, MIN_R)
		var h := hw + PAD
		var k := h / hw
		var off := Vector2(-d.y, d.x) * h
		var a := p + off
		var b := p - off
		if i > 0:
			qp[0] = prev_a
			qp[1] = a
			qp[2] = b
			qp[3] = prev_b
			qu[0] = Vector2(UVO, UVO - prev_k)
			qu[1] = Vector2(UVO, UVO - k)
			qu[2] = Vector2(UVO, UVO + k)
			qu[3] = Vector2(UVO, UVO + prev_k)
			if many:
				qc[0] = cols[i - 1]
				qc[3] = cols[i - 1]
				qc[1] = cols[i]
				qc[2] = cols[i]
			ci.draw_primitive(qp, qc, qu)
		prev_a = a
		prev_b = b
		prev_k = k
	if many:
		_cc = Color(-1.0, -1.0, -1.0, -1.0)      # (the pen's colours were written over: the next one sets them again)


static func _strip(ci: CanvasItem, pts: PackedVector2Array, n: int, closed: bool, w0: float, w1: float, col: Color) -> void:
	if col != _cc:
		_col(col)
	var count := n + 1 if closed else n
	var prev_a := Vector2.ZERO
	var prev_b := Vector2.ZERO
	var prev_k := 1.0
	# one weight all along (most strokes): its UVs are the pen's, written once, not per quad
	var even := w0 == w1
	var hw := maxf(w0 * 0.5, MIN_R)
	var h := hw + PAD
	var k := h / hw
	if even and hw != _sh:
		_stroke_uv(hw)
	var last := n - 1
	var span := float(maxi(count - 1, 1))
	var qp := _p                 # the scratch arrays by local name (see loop)
	var qc := _c
	var qu := _uvs if even else _uv
	for i in count:
		var idx := i % n
		var p := pts[idx]
		var d0: Vector2
		var d1: Vector2
		if closed:
			d0 = p - pts[(idx - 1 + n) % n]
			d1 = pts[(idx + 1) % n] - p
		elif idx == 0:
			d1 = pts[mini(1, last)] - p
			d0 = d1
		elif idx == last:
			d0 = p - pts[idx - 1]
			d1 = d0
		else:
			d0 = p - pts[idx - 1]
			d1 = pts[idx + 1] - p
		var l0 := d0.length()
		var l1 := d1.length()
		if l0 < 0.0001 and l1 < 0.0001:
			continue
		d0 = d0 / l0 if l0 >= 0.0001 else d1 / l1
		d1 = d1 / l1 if l1 >= 0.0001 else d0
		var tng := d0 + d1
		var tl := tng.length()
		tng = tng / tl if tl > 0.0001 else Vector2(-d0.y, d0.x)
		var m := Vector2(-tng.y, tng.x)
		if not even:
			hw = maxf(lerpf(w0, w1, float(i) / span) * 0.5, MIN_R)
			h = hw + PAD
			k = h / hw
		# mitre: the offset point is `h` away from BOTH neighbouring segments (limit 2.2 x)
		var cm := maxf(m.dot(Vector2(-d0.y, d0.x)), 0.45)
		var a := p + m * (h / cm)
		var b := p - m * (h / cm)
		if i > 0:
			qp[0] = prev_a
			qp[1] = a
			qp[2] = b
			qp[3] = prev_b
			if not even:
				qu[0] = Vector2(UVO, UVO - prev_k)
				qu[1] = Vector2(UVO, UVO - k)
				qu[2] = Vector2(UVO, UVO + k)
				qu[3] = Vector2(UVO, UVO + prev_k)
			ci.draw_primitive(qp, qc, qu)
		prev_a = a
		prev_b = b
		prev_k = k


# --- drawn shapes: contours designed once, placed anywhere ------------------------------------------
# The game's drawing style is a CONTOUR with a flat fill, never a compass-and-ruler primitive.
#   static var HAT: PackedVector2Array = Ink.closed_curve(PackedVector2Array([...]))     # ONCE
#   Ink.form(ci, HAT, at, right, up, Pal.LIGHT, Pal.DARK, Rig.LW)                       # per frame
# `closed_curve` / `open_curve` run a smooth curve THROUGH a few hand-placed points, so an outline
# is a handful of numbers and still reads as drawn (bumps, a heavier side, a soft corner).

static var _fb := PackedVector2Array()


## A filled ellipse turned to `ax` (unit vector of the axis `r_along` lies on).
static func oval(ci: CanvasItem, c: Vector2, ax: Vector2, r_along: float, r_across: float, col: Color) -> void:
	if r_along < MIN_R or r_across < MIN_R:
		return
	var u := ax * (r_along + PAD)
	var v := Vector2(-ax.y, ax.x) * (r_across + PAD)
	var ku := (r_along + PAD) / r_along
	var kv := (r_across + PAD) / r_across
	_p[0] = c - v + u
	_p[1] = c + v + u
	_p[2] = c + v - u
	_p[3] = c - v - u
	_uv[0] = Vector2(UVO - kv, UVO - ku)
	_uv[1] = Vector2(UVO + kv, UVO - ku)
	_uv[2] = Vector2(UVO + kv, UVO + ku)
	_uv[3] = Vector2(UVO - kv, UVO + ku)
	if col != _cc:
		_col(col)
	ci.draw_primitive(_p, _c, _uv)


static func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)


## BUILD ONCE (static var): a smooth closed outline through `ctrl`, `per` points per control point.
static func closed_curve(ctrl: PackedVector2Array, per: int = 4) -> PackedVector2Array:
	var n := ctrl.size()
	var out := PackedVector2Array()
	for i in n:
		for q in per:
			out.append(_cr(ctrl[(i - 1 + n) % n], ctrl[i], ctrl[(i + 1) % n], ctrl[(i + 2) % n], float(q) / float(per)))
	return out


## BUILD ONCE: a smooth open curve through `ctrl` (it starts on the first point, ends on the last).
static func open_curve(ctrl: PackedVector2Array, per: int = 4) -> PackedVector2Array:
	var n := ctrl.size()
	var out := PackedVector2Array()
	for i in n - 1:
		for q in per:
			out.append(_cr(ctrl[maxi(i - 1, 0)], ctrl[i], ctrl[i + 1], ctrl[mini(i + 2, n - 1)], float(q) / float(per)))
	out.append(ctrl[n - 1])
	return out


static func _place(pts: PackedVector2Array, o: Vector2, bx: Vector2, by: Vector2) -> int:
	var n := pts.size()
	if _fb.size() < n:
		_fb.resize(n)
	for i in n:
		var u := pts[i]
		_fb[i] = o + bx * u.x + by * u.y
	return n


## A designed closed outline at `o`, laid on the basis (bx, by): point = o + bx * x + by * y.
## `fill` inside (alpha 0 = none), then the contour `w` wide in `line` (w <= 0 = none).
## The outline must be star-convex around `centre` (given in the outline's own coords).
static func form(ci: CanvasItem, pts: PackedVector2Array, o: Vector2, bx: Vector2, by: Vector2,
		fill: Color, line: Color, w: float, centre: Vector2 = Vector2.ZERO, skip: int = 2) -> void:
	var n := _place(pts, o, bx, by)
	if fill.a > 0.0:
		poly(ci, _fb, o + bx * centre.x + by * centre.y, fill, n, skip)
	if w > 0.0:
		loop(ci, _fb, w, line, n)


## A designed open curve on the same kind of basis: a stroke with round ends, `w0` -> `w1` wide.
static func line_form(ci: CanvasItem, pts: PackedVector2Array, o: Vector2, bx: Vector2, by: Vector2,
		w0: float, col: Color, w1: float = -1.0) -> void:
	var n := _place(pts, o, bx, by)
	path(ci, _fb, w0, col, w1, n)


## A curved stroke from `a` to `b` pulled toward `ctrl` (a grip, a guard, a cord, a tail), round
## ends; `w1` >= 0 tapers it toward `b`.
static func bow(ci: CanvasItem, a: Vector2, ctrl: Vector2, b: Vector2, w: float, col: Color, w1: float = -1.0,
		n: int = 9) -> void:
	if _fb.size() < n:
		_fb.resize(n)
	for i in n:
		var u := float(i) / float(n - 1)
		_fb[i] = a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)
	path(ci, _fb, w, col, w1, n)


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
