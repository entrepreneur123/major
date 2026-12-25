class_name UiKit
## Drawing kit for every screen: type sizes, skewed "한 칼" plates, seals, paragraph wrapping,
## rect buttons and the job-figure preview. Pure helpers — no state except small caches.
##
## Look: ink on paper. HUD pieces are solid ink plates with paper text; overlays are a dark ink
## wash with paper cards. RED marks danger / selection / confirm only. Nothing is rounded,
## blurred or gradiented. Text is short, plain Korean; "icons" are heavy Hangul glyphs.
## All sizes are logical px on the 720-high canvas.

const D1 := 100
const D2 := 60
const H1 := 40
const H2 := 32
const BODY := 26
const LABEL := 22
const SMALL := 18

const SKEW := 0.2126            # tan(12°): top edge shifted right, bottom edge left
const MIN_HIT := 96.0           # smallest touch target (≈ 9 mm on a phone)

const L := 0
const C := 1
const R := 2

static var _wrap_cache: Dictionary = {}
static var _w_cache: Dictionary = {}
static var _pose := Rig.new_pose()
static var _joints := Rig.Joints.new()


static func font(heavy: bool) -> Font:
	return G.font_black if heavy else G.font_bold


## Width of one line of text (cached: screens redraw every frame).
static func text_w(s: String, size: int, heavy: bool = true) -> float:
	var key := "%s|%d|%d" % [s, size, int(heavy)]
	if _w_cache.has(key):
		var cached: float = _w_cache[key]
		return cached
	if _w_cache.size() > 600:
		_w_cache.clear()
	var w := font(heavy).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_w_cache[key] = w
	return w


## One line of text. `pos.y` is the TOP of the line box; `align` L / C / R is relative to pos.x.
## Returns the text width.
static func txt(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, heavy: bool = true,
		align: int = L, outline: int = 0, outline_col: Color = Ink.PAPER) -> float:
	if s == "":
		return 0.0
	var f := font(heavy)
	var w := text_w(s, size, heavy)
	var x := pos.x
	if align == C:
		x -= w * 0.5
	elif align == R:
		x -= w
	var base := Vector2(x, pos.y + f.get_ascent(size))
	if outline > 0:
		ci.draw_string_outline(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_col)
	ci.draw_string(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w


static func line_h(size: int, heavy: bool = true) -> float:
	var f := font(heavy)
	return f.get_ascent(size) + f.get_descent(size)


## One line centred in a rect (both axes).
static func txt_in(ci: CanvasItem, r: Rect2, s: String, size: int, col: Color, heavy: bool = true) -> void:
	txt(ci, Vector2(r.position.x + r.size.x * 0.5, r.position.y + (r.size.y - line_h(size, heavy)) * 0.5), s, size, col, heavy, C)


## Break text into lines no wider than `width`. Breaks at spaces; a word that is too long is
## broken between characters (Korean copy has few spaces). "\n" always breaks.
static func wrap_lines(s: String, size: int, width: float, heavy: bool = false) -> PackedStringArray:
	var key := "%s|%d|%d|%d" % [s, size, int(width), int(heavy)]
	if _wrap_cache.has(key):
		var cached: PackedStringArray = _wrap_cache[key]
		return cached
	if _wrap_cache.size() > 300:
		_wrap_cache.clear()
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			var trial := word if line == "" else line + " " + word
			if text_w(trial, size, heavy) <= width:
				line = trial
				continue
			if line != "":
				out.append(line)
				line = ""
			# the word alone may still be too wide: break it by characters
			var piece := ""
			for i in word.length():
				var ch := word[i]
				if piece != "" and text_w(piece + ch, size, heavy) > width:
					out.append(piece)
					piece = ch
				else:
					piece += ch
			line = piece
		out.append(line)
	_wrap_cache[key] = out
	return out


## A paragraph: wrapped lines from `pos` (top-left). Returns the height used.
static func para(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, width: float,
		max_lines: int = 0, heavy: bool = false, gap: float = 1.22, align: int = L) -> float:
	var lines := wrap_lines(s, size, width, heavy)
	var n := lines.size() if max_lines <= 0 else mini(lines.size(), max_lines)
	var step := float(size) * gap
	for i in n:
		var x := pos.x
		if align == C:
			x += width * 0.5
		elif align == R:
			x += width
		txt(ci, Vector2(x, pos.y + step * i), lines[i], size, col, heavy, align)
	return step * n


static func para_h(s: String, size: int, width: float, max_lines: int = 0, heavy: bool = false, gap: float = 1.22) -> float:
	var n := wrap_lines(s, size, width, heavy).size()
	if max_lines > 0:
		n = mini(n, max_lines)
	return float(size) * gap * n


# --- shapes --------------------------------------------------------------------------------------------

## Upright box with an optional border (border drawn inside the rect).
static func box(ci: CanvasItem, r: Rect2, fill: Color, border: Color = Color(0, 0, 0, 0), bw: float = 0.0) -> void:
	if bw > 0.0 and border.a > 0.0:
		Ink.rect(ci, r, border)
		Ink.rect(ci, r.grow(-bw), fill)
	else:
		Ink.rect(ci, r, fill)


## Skewed plate ("한 칼"): a parallelogram leaning 12° to the right. `r` is its bounding row:
## the top edge is shifted right by half the lean, the bottom edge left.
static func plate(ci: CanvasItem, r: Rect2, fill: Color, border: Color = Color(0, 0, 0, 0), bw: float = 0.0) -> void:
	var k := r.size.y * SKEW * 0.5
	var tl := Vector2(r.position.x + k, r.position.y)
	var tr := Vector2(r.end.x + k, r.position.y)
	var br := Vector2(r.end.x - k, r.end.y)
	var bl := Vector2(r.position.x - k, r.end.y)
	Ink.quad(ci, tl, tr, br, bl, fill)
	if bw > 0.0 and border.a > 0.0:
		Ink.stroke(ci, tl, tr, bw, border)
		Ink.stroke(ci, tr, br, bw, border)
		Ink.stroke(ci, br, bl, bw, border)
		Ink.stroke(ci, bl, tl, bw, border)
	else:
		# antialias the two slanted edges
		Ink.seg(ci, tl, bl, 1.6, fill)
		Ink.seg(ci, tr, br, 1.6, fill)


## Part of a plate from fraction f0 to f1 of its width (bars: fill, ghost).
static func plate_part(ci: CanvasItem, r: Rect2, f0: float, f1: float, fill: Color) -> void:
	if f1 <= f0:
		return
	plate(ci, Rect2(r.position.x + r.size.x * f0, r.position.y, r.size.x * (f1 - f0), r.size.y), fill)


## 인장: a square stamp, slightly rotated, holding one or two heavy syllables.
static func seal(ci: CanvasItem, c: Vector2, size: float, fill: Color, glyph: String, glyph_col: Color,
		rot_deg: float = -6.0, border: Color = Color(0, 0, 0, 0), bw: float = 0.0, scale: float = 1.0) -> void:
	ci.draw_set_transform(c, deg_to_rad(rot_deg), Vector2(scale, scale))
	var h := size * 0.5
	var r := Rect2(-h, -h, size, size)
	box(ci, r, fill, border, bw)
	if glyph != "":
		var fs := int(size * (0.62 if glyph.length() <= 1 else 0.40))
		txt_in(ci, r, glyph, fs, glyph_col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Display text with a cut through it (the "베인 글자" look): the text, then a paper-coloured
## slash and a thin red line across it. `pos` is top-left. Returns the width.
static func cut_text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, bg: Color, align: int = L) -> float:
	var w := text_w(s, size)
	var x := pos.x
	if align == C:
		x -= w * 0.5
	elif align == R:
		x -= w
	txt(ci, Vector2(x, pos.y), s, size, col)
	var h := line_h(size)
	var a := Vector2(x - size * 0.10, pos.y + h * 0.66)
	var b := Vector2(x + w + size * 0.10, pos.y + h * 0.40)
	Ink.seg(ci, a, b, maxf(3.0, size * 0.07), bg)
	var n := (b - a).normalized().orthogonal() * maxf(3.0, size * 0.055)
	Ink.seg(ci, a + n, b + n, maxf(1.6, size * 0.022), Ink.RED)
	return w


## Clockwise progress ring from 12 o'clock. frac 0..1.
static func arc(ci: CanvasItem, c: Vector2, r: float, w: float, frac: float, col: Color) -> void:
	if frac <= 0.001:
		return
	Ink.ring(ci, c, r, w, col, 1.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(frac, 0.0, 1.0))


# --- the three drawn icons ---------------------------------------------------------------------------

## 공격: a blade cutting down-left to up-right.
static func icon_attack(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var a := c + Vector2(-0.42, 0.42) * s
	var b := c + Vector2(0.46, -0.46) * s
	Ink.taper(ci, a.lerp(b, 0.22), b, s * 0.17, s * 0.03, col)
	Ink.stroke(ci, a, a.lerp(b, 0.2), s * 0.1, col)
	var g := a.lerp(b, 0.22)
	var n := (b - a).normalized().orthogonal() * s * 0.2
	Ink.stroke(ci, g - n, g + n, s * 0.09, col)


## 회피: a double chevron.
static func icon_dash(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	for i in 2:
		var o := c + Vector2((float(i) - 0.5) * s * 0.42, 0.0)
		Ink.stroke(ci, o + Vector2(-0.16, -0.36) * s, o + Vector2(0.16, 0.0) * s, s * 0.12, col)
		Ink.stroke(ci, o + Vector2(0.16, 0.0) * s, o + Vector2(-0.16, 0.36) * s, s * 0.12, col)


## 일시정지: two leaning bars.
static func icon_pause(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	for i in 2:
		var x := c.x + (float(i) - 0.5) * s * 0.44
		plate(ci, Rect2(x - s * 0.11, c.y - s * 0.34, s * 0.22, s * 0.68), col)


# --- job figure preview ---------------------------------------------------------------------------------

## Draw a job's stick figure (idle loop) with its hat and weapon. `feet` is the ground point,
## `scale` 1 = in-game size (≈ 103 px tall). The node needs `material = Ink.mat()`.
static func figure(ci: CanvasItem, job: Job, feet: Vector2, scale: float, time: float, col: Color = Ink.INK,
		outline: Color = Ink.PAPER, flip: bool = false) -> void:
	if job == null:
		return
	job.idle_pose(G.player, _pose, time)
	Rig.solve(_pose, _joints, 1.0)
	ci.draw_set_transform(feet, 0.0, Vector2(-scale if flip else scale, scale))
	Ink.ellipse(ci, Vector2.ZERO, 26.0, 7.0, Ink.a(Ink.INK, 0.14))
	job.draw_back(ci, _joints)
	Rig.draw(ci, _joints, col, outline)
	job.draw_front(ci, _joints)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- rect buttons ------------------------------------------------------------------------------------------

## A rectangular plate button. Screens own a few of these, call draw() and hit-test taps.
class Btn:
	var rect: Rect2
	var label: String
	var primary: bool = false
	var enabled: bool = true
	var down: bool = false
	var sub: String = ""              # small second line (e.g. "한 번 더 누르면 교체")
	var id: StringName = &""

	func _init(p_id: StringName, p_label: String, p_primary: bool = false) -> void:
		id = p_id
		label = p_label
		primary = p_primary

	func hit(p: Vector2) -> bool:
		# touch target is at least MIN_HIT tall / wide around the centre
		var r := rect
		if r.size.y < UiKit.MIN_HIT:
			r = r.grow_individual(0.0, (UiKit.MIN_HIT - r.size.y) * 0.5, 0.0, (UiKit.MIN_HIT - r.size.y) * 0.5)
		return enabled and r.grow(6.0).has_point(p)

	func draw(ci: CanvasItem, on_dark: bool = true) -> void:
		var r := rect
		if down and enabled:
			r = r.grow(-3.0)
		var alpha := 1.0 if enabled else 0.3
		var fill: Color
		var text_col: Color
		var border: Color
		if primary:
			fill = Ink.RED
			text_col = Ink.INK
			border = Ink.INK
		elif on_dark:
			fill = Ink.INK
			text_col = Ink.PAPER
			border = Ink.PAPER
		else:
			fill = Ink.PAPER
			text_col = Ink.INK
			border = Ink.INK
		if down and enabled and not primary:
			var swap := fill
			fill = text_col
			text_col = swap
		UiKit.plate(ci, r, Ink.a(fill, alpha), Ink.a(border, alpha), 3.0)
		if sub == "":
			UiKit.txt_in(ci, r, label, UiKit.H2, Ink.a(text_col, alpha))
		else:
			UiKit.txt(ci, Vector2(r.get_center().x, r.position.y + r.size.y * 0.5 - 34.0), label, UiKit.BODY, Ink.a(text_col, alpha), true, UiKit.C)
			UiKit.txt(ci, Vector2(r.get_center().x, r.position.y + r.size.y * 0.5 + 2.0), sub, UiKit.SMALL, Ink.a(text_col, alpha), false, UiKit.C)
