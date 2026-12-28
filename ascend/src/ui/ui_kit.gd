class_name UiKit
## The whole UI vocabulary. QUIET, FLAT and INKED BY HAND: few words, a lot of air; everything that is READ is set in Pretendard,
## the few BIG words of a page (its title, ASCEND, the words of a round) are lettered with a felt pen: sign(); a panel is a white shape with ONE thin pen line round it, the one
## obvious button of a screen is a single stroke of a loaded brush. The hand is in the LINE and nowhere else: flat fills, no drop
## shadows, no ornaments, no textures, no gradients. Colour is ink, white, two greys — plus the job's one accent where something
## is chosen and gold for the rarest. A screen is text, a few panels, the game's own figure and the small pictures of CardArt.
##
## Units are logical canvas px: the canvas is 720 wide, i.e. a 360 dp phone at 2x, so 22 px is the
## smallest text a thumb-distance reader should ever get.
##
## Text: every helper takes the TOP of the line box as y. A line box is exactly `size` px tall and
## Hangul, digits and capitals sit optically centred in it, so "centre a 36 px label in a 96 px
## button" is simply y = top + (96 - 36) / 2. (The lettering has the same line box: tools/gen_sign.py.) The calm face
## (SemiBold, `heavy` = false) sets nearly everything; the heavy one is for the small words that head something and for numbers.
## Drawing goes through Ink quads (they batch) on a CanvasItem that carries Ink.mat().

# --- type scale ----------------------------------------------------------------------------------------
const T_CAP := 22          # captions, meta, the small print
const T_BODY := 26         # one-line descriptions, table rows
const T_BTN := 32          # words on buttons
const T_NAME := 40         # card names, row labels
const T_TITLE := 60        # the title of a screen (lettered)
const T_HEAD := 56         # (older screens) screen titles
const T_HUGE := 128        # the few big moments (the title, a result)

# --- grid --------------------------------------------------------------------------------------------
const U := 8.0             # everything is a multiple of this
const MARGIN := 32.0       # side margin of a screen
const COL_MAX := 656.0     # widest content column (720 - 2 x 32); wider canvases centre it
const GAP := 16.0          # between stacked blocks
const LINE := 2.5          # the one thin outline
const LINE_BOLD := 5.0     # the outline of the one chosen thing
const RADIUS := 22.0       # corners of panels and cards
const RADIUS_S := 16.0     # corners of the small things inside them (picture tiles)
const TOUCH := 96.0        # smallest touch target (48 dp on a phone 360 dp wide)
const BTN_H := 96.0        # button height

const L := 0
const C := 1
const R := 2

## Baseline of a line box, as a fraction of the size below its top (Hangul / caps centred).
const BASE := 0.855

## The word for a round of the game, everywhere the UI says it (HUD, title, result).
const ROUND_WORD := "스테이지"

# --- colour: ink, paper and the greys made from them ------------------------------------------------------
const INK := Pal.DARK
const PAPER := Pal.LIGHT
static var TEXT2: Color = Pal.LIGHT.lerp(Pal.DARK, 0.74)     # body copy next to an ink name
static var GREY: Color = Pal.LIGHT.lerp(Pal.DARK, 0.62)      # secondary text (5.3 : 1 on white)
static var FAINT: Color = Pal.LIGHT.lerp(Pal.DARK, 0.18)     # disabled, hairlines, the empty part of a bar
const DONE := Color("2fa66a")      # the tick of a finished land
static var SOFT: Color = Pal.LIGHT.lerp(Pal.DARK, 0.045)     # the flat tile a picture sits on

# --- motion (seconds): quick, with a little overshoot on entrances; never a slow fade -------------------------
const DUR_IN := 0.14
const DUR_OUT := 0.08
const STAGGER := 0.032


static func a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * alpha)


# --- motion ------------------------------------------------------------------------------------------

## 0 → 1 progress of something that started at `t0` and lasts `dur`.
static func prog(t: float, t0: float, dur: float) -> float:
	return clampf((t - t0) / maxf(dur, 0.0001), 0.0, 1.0)


## Entrance curve: fast, a small overshoot, settle.
static func pop(u: float) -> float:
	return Mx.ease(Mx.E.OUT_BACK, u)


## Fast-out curve for things that just arrive.
static func out(u: float) -> float:
	return Mx.ease(Mx.E.OUT_CUBIC, u)


## Accelerating curve for things that leave.
static func leave(u: float) -> float:
	return Mx.ease(Mx.E.IN_CUBIC, u)


# --- text --------------------------------------------------------------------------------------------

static func font(heavy: bool) -> Font:
	return G.font_black if heavy else G.font_bold


## Width of one line. Measure in layout(), not in _draw().
static func tw(s: String, size: int, heavy: bool = true) -> float:
	if s == "":
		return 0.0
	return font(heavy).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## One line. `y` = top of the line box; `x` = left / centre / right edge depending on `align`.
## Pass the measured width `w` for C / R alignment when you have it (saves a measure per frame).
static func text(ci: CanvasItem, x: float, y: float, s: String, size: int, col: Color, heavy: bool = true,
		align: int = L, w: float = -1.0) -> void:
	if s == "" or col.a <= 0.004:
		return
	if align != L:
		if w < 0.0:
			w = tw(s, size, heavy)
		x -= w * 0.5 if align == C else w
	ci.draw_string(font(heavy), Vector2(x, y + float(size) * BASE), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## text() for words that sit on top of the world: a paper-coloured edge keeps them off the line art.
static func text_edge(ci: CanvasItem, x: float, y: float, s: String, size: int, col: Color, edge: int,
		heavy: bool = true, align: int = L, w: float = -1.0, edge_col: Color = PAPER) -> void:
	if s == "" or col.a <= 0.004:
		return
	if align != L:
		if w < 0.0:
			w = tw(s, size, heavy)
		x -= w * 0.5 if align == C else w
	var at := Vector2(x, y + float(size) * BASE)
	var f := font(heavy)
	ci.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Color(edge_col.r, edge_col.g, edge_col.b, edge_col.a * col.a))
	ci.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## A BIG word, lettered (G.font_sign): the title of a page and the like, never anything one has to read. Same line box as text().
static func sign(ci: CanvasItem, x: float, y: float, s: String, size: int, col: Color, align: int = L, w: float = -1.0) -> void:
	if s == "" or col.a <= 0.004:
		return
	if align != L:
		if w < 0.0:
			w = sign_w(s, size)
		x -= w * 0.5 if align == C else w
	ci.draw_string(G.font_sign, Vector2(x, y + float(size) * BASE), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func sign_w(s: String, size: int) -> float:
	return G.font_sign.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Largest size ≤ `size` at which the lettered word fits `max_w` (never below `min_size`). It scales, so it is measured once.
static func sign_fit(s: String, size: int, max_w: float, min_size: int) -> int:
	var w := sign_w(s, size)
	return size if w <= max_w else maxi(min_size, int(floorf(float(size) * max_w / w)))


## Largest size ≤ `size` at which `s` fits `max_w` (never below `min_size`).
static func fit(s: String, size: int, max_w: float, heavy: bool = true, min_size: int = T_CAP) -> int:
	var w := tw(s, size, heavy)
	if w <= max_w or size <= min_size:
		return size
	var n := maxi(min_size, int(floorf(float(size) * max_w / w)))
	while n > min_size and tw(s, n, heavy) > max_w:
		n -= 1
	return n


## Break `s` into at most `max_lines` lines no wider than `width`. Breaks at spaces; a single word
## that is too wide is broken between characters. A phrase that takes two lines is split evenly, so
## the second line is never one stray word. What does not fit ends in "…". Call in layout().
static func lines_of(s: String, size: int, width: float, heavy: bool = false, max_lines: int = 2) -> PackedStringArray:
	var out := PackedStringArray()
	var cut := false
	for part: String in s.split("\n"):
		var first := out.size()
		var whole_words := true
		var line := ""
		for word: String in part.split(" ", false):
			var trial := word if line == "" else line + " " + word
			if tw(trial, size, heavy) <= width:
				line = trial
				continue
			if line != "":
				out.append(line)
				line = ""
			var piece := ""
			for i in word.length():
				var ch := word[i]
				if piece != "" and tw(piece + ch, size, heavy) > width:
					out.append(piece)
					piece = ch
					whole_words = false
				else:
					piece += ch
			line = piece
		if line != "":
			out.append(line)
		if whole_words and out.size() - first == 2:
			# move words down from the first line for as long as the second stays the shorter one
			var top := out[first]
			var low := out[first + 1]
			while true:
				var at := top.rfind(" ")
				if at <= 0:
					break
				var low2 := top.substr(at + 1) + " " + low
				if tw(low2, size, heavy) > tw(top.substr(0, at), size, heavy):
					break
				top = top.substr(0, at)
				low = low2
			out[first] = top
			out[first + 1] = low
	if max_lines > 0 and out.size() > max_lines:
		out.resize(max_lines)
		cut = true
	if cut:
		var last := out[max_lines - 1]
		while last.length() > 1 and tw(last + "…", size, heavy) > width:
			last = last.substr(0, last.length() - 1)
		out[max_lines - 1] = last.strip_edges(false, true) + "…"
	return out


# --- shapes ------------------------------------------------------------------------------------------

static func fill(ci: CanvasItem, r: Rect2, col: Color) -> void:
	if col.a > 0.004:
		Ink.rect(ci, r, col)


## Rectangle outline, drawn INSIDE `r` (square corners: the few hairline boxes; panels use panel()).
static func frame(ci: CanvasItem, r: Rect2, col: Color, w: float = LINE) -> void:
	if col.a <= 0.004:
		return
	Ink.rect(ci, Rect2(r.position.x, r.position.y, r.size.x, w), col)
	Ink.rect(ci, Rect2(r.position.x, r.end.y - w, r.size.x, w), col)
	Ink.rect(ci, Rect2(r.position.x, r.position.y + w, w, r.size.y - w * 2.0), col)
	Ink.rect(ci, Rect2(r.end.x - w, r.position.y + w, w, r.size.y - w * 2.0), col)


# The boxes, rules and bars are INKED BY HAND, like everything else in the game: an edge is a little off straight, a line swells
# and thins and runs a bit past its own beginning, the one obvious button is a single loaded brush stroke. How a shape of a size
# comes out is worked out once and kept: drawing it again is placing the same points (UiKit does not roll the game's dice).

## A shape of the hand: the outline (fill, clockwise), the pen's way round it, and how hard the pen is pressed (parts of 1).
class Hand:
	var edge := PackedVector2Array()
	var way := PackedVector2Array()
	var press := PackedFloat32Array()


const HANDS := 5                     # so many ways to draw the same box
static var _hands: Dictionary = {}   # Vector4i(w, h, radius, which) -> Hand
static var _slabs: Dictionary = {}   # Vector3i(w, h, which) -> [way, widths, way, widths, ...]


## Which hand draws the shape at `r`: neighbours get different ones, the same place always the same.
static func hand_at(r: Rect2) -> int:
	return posmod(int(r.position.x * 0.031) * 2 + int(r.position.y * 0.037) * 3 + int(r.size.x), HANDS)


static func _hand(size: Vector2, radius: float, which: int) -> Hand:
	var key := Vector4i(roundi(size.x), roundi(size.y), roundi(radius), which)
	var h: Hand = _hands.get(key)
	if h != null:
		return h
	if _hands.size() > 600:
		_hands.clear()                   # (a box that grew through many sizes)
	h = Hand.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7001 + which * 97         # (by the hand alone: a fill and the line round it, a little smaller, are the same shape)
	var w := float(key.x)
	var t := float(key.y)
	var low := minf(w, t)
	var off := clampf(low * 0.016, 0.5, 1.7)
	# the four corners, each a little off its place and rounded its own way (never outside the box)
	var at: Array[Vector2] = []
	var rad: Array[float] = []
	for i in 4:
		var c := Vector2(w if i == 1 or i == 2 else 0.0, t if i >= 2 else 0.0)
		var inward := Vector2(1.0 if c.x == 0.0 else -1.0, 1.0 if c.y == 0.0 else -1.0)
		at.append(c + inward * Vector2(rng.randf(), rng.randf()) * off)
		rad.append(clampf(radius * rng.randf_range(0.86, 1.16), 1.0, low * 0.5 - off))
	for i in 4:
		var c := at[i]
		var n := at[(i + 1) % 4]
		var before := (at[(i + 3) % 4] - c).normalized()
		var after := (n - c).normalized()
		var from := c + before * rad[i]
		var to := c + after * rad[i]
		var steps := 8 if rad[i] > 5.0 else 2
		for k in steps + 1:
			var u := float(k) / float(steps)
			# a corner of a pen: rounder than a parabola, squarer than a circle
			var mid := c + (from + to - c * 2.0) * 0.085
			h.edge.append(from.lerp(mid, u).lerp(mid.lerp(to, u), u))
		# the long edge between two corners: it bows, once or twice
		var end := n - after * rad[(i + 1) % 4]
		var long := to.distance_to(end)
		var cuts := int(long / 58.0)
		var bow := rng.randf_range(0.35, 1.0) * off * (1.0 if rng.randf() < 0.7 else 0.5)
		var turn := rng.randf_range(0.8, 1.7)
		for k in cuts:
			var u := float(k + 1) / float(cuts + 1)
			h.edge.append(to.lerp(end, u) + Vector2(-after.y, after.x) * absf(sin(u * PI * turn)) * bow)
	# the pen starts on the top edge, goes all the way round and a little past where it began
	var count := h.edge.size()
	var start := 9 + (which % 2)
	var ph := rng.randf() * TAU
	for i in count + 2:
		var u := float(i) / float(count + 1)
		h.way.append(h.edge[(start + i) % count])
		h.press.append((1.0 + 0.24 * sin(u * TAU + ph) + 0.1 * sin(u * TAU * 3.0 + ph * 2.0)) * (0.3 if i == 0 or i == count + 1 else 1.0))
	_hands[key] = h
	return h


static func _moved(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * pts


## A box drawn by hand, inside `r`: its fill and one pen line round it (either may be see-through = left out). `which` = the hand
## (hand_at), `cols` = the pen's colour from left to right (a grade that runs through several).
static func box(ci: CanvasItem, r: Rect2, bg: Color, line: Color, w: float, radius: float, which: int = -1, cols: Array[Color] = []) -> void:
	if r.size.x < 3.0 or r.size.y < 3.0:
		return
	var lined := line.a > 0.004 and w > 0.05
	var inner := r.grow(-w * 0.55) if lined else r
	var h := _hand(inner.size, minf(radius, minf(r.size.x, r.size.y) * 0.5), which if which >= 0 else hand_at(r))
	if bg.a > 0.004:
		var edge := _moved(h.edge, inner.position)
		Ink.poly(ci, edge, inner.get_center(), bg)
		if not lined and bg.a > 0.99:
			Ink.loop(ci, edge, 1.2, bg)          # (its soft edge)
	if not lined:
		return
	var way := _moved(h.way, inner.position)
	var ws := h.press.duplicate()
	for i in ws.size():
		ws[i] *= w
	if cols.is_empty():
		Ink.pressed(ci, way, ws, line)
		return
	var many := PackedColorArray()
	for p in way:
		var u := clampf((p.x - inner.position.x) / inner.size.x, 0.0, 1.0) * float(cols.size() - 1)
		var k := mini(int(u), cols.size() - 2)
		var c := cols[k].lerp(cols[k + 1], u - float(k))
		many.append(Color(c.r, c.g, c.b, c.a * line.a))
	Ink.pressed(ci, way, ws, line, many)


## A flat shape without a line: what a picture sits on, or the ground of a card whose line is drawn after it (Rarity.frame).
static func tile(ci: CanvasItem, r: Rect2, bg: Color, radius: float = RADIUS_S, which: int = -1) -> void:
	box(ci, r, bg, Color(0, 0, 0, 0), 0.0, radius, which)


## THE panel: a flat fill with one thin pen line round it and softly rounded corners, drawn INSIDE `r`. A transparent `line`
## gives a plain flat shape (a tile, a pressed state).
static func panel(ci: CanvasItem, r: Rect2, bg: Color = PAPER, line: Color = INK, w: float = LINE, radius: float = RADIUS, which: int = -1) -> void:
	box(ci, r, bg, line, w, radius, which)


## One stroke of a loaded brush that fills `r` from left to right: round where it was set down, split into hairs where it was
## lifted. The one obvious button of a screen. (Too short for that = a filled box.)
static func slab(ci: CanvasItem, r: Rect2, col: Color, which: int = -1) -> void:
	if which < 0:
		which = hand_at(r)
	if r.size.x < r.size.y * 1.9:
		box(ci, r, col, Color(0, 0, 0, 0), 0.0, RADIUS, which)
		return
	var key := Vector3i(roundi(r.size.x), roundi(r.size.y), which)
	var parts: Array = _slabs.get(key, [])
	if parts.is_empty():
		if _slabs.size() > 200:
			_slabs.clear()
		parts = _slab_of(key)
		_slabs[key] = parts
	var dry := parts.size() - DRY * 2      # (the last few are where no ink came)
	for i in range(0, parts.size() if parts[-1][2] > 0.0 else dry, 2):
		Ink.pressed(ci, _moved(parts[i], r.position), parts[i + 1], col if i < dry else PAPER)


const DRY := 3


static func _slab_of(key: Vector3i) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var w := float(key.x)
	var h := float(key.y)
	var out: Array = []
	var hairs := clampi(roundi(h / 13.0), 4, 8)
	var each := h / float(hairs)
	for i in hairs:
		var v := (float(i) + 0.5) / float(hairs)
		var out_of_mid := absf(v - 0.5) * 2.0
		var y := v * h
		var thick := each * 1.75
		if i == 0:
			y = thick * 0.5
		elif i == hairs - 1:
			y = h - thick * 0.5
		var x0 := h * 0.2 * pow(out_of_mid, 2.2) + rng.randf_range(0.0, h * 0.02)
		var x1 := w - h * 0.14 * pow(out_of_mid, 2.0) - h * 0.3 * pow(rng.randf(), 1.6)
		var tail := h * rng.randf_range(0.35, 0.8)
		var sway := rng.randf_range(-0.8, 0.8)
		var way := PackedVector2Array()
		var ws := PackedFloat32Array()
		var marks: Array[Vector2] = [Vector2(x0, 0.16), Vector2(x0 + h * 0.016, 0.56), Vector2(x0 + h * 0.05, 0.86), Vector2(x0 + h * 0.12, 1.0), Vector2(w * 0.36, 1.0), Vector2(w * 0.66, 1.0),
			Vector2(x1 - tail, 1.0), Vector2(x1 - tail * 0.5, 0.92), Vector2(x1 - tail * 0.16, 0.6), Vector2(x1, 0.1)]
		for m in marks:
			var dy := sway * sin(m.x / w * PI * 2.0)
			# (never out of the box: what would stand over its edge is pushed in)
			way.append(Vector2(m.x, clampf(y + dy, thick * m.y * 0.5, h - thick * m.y * 0.5)))
			ws.append(thick * m.y)
		out.append(way)
		out.append(ws)
	for i in DRY:
		var y := h * (0.2 + 0.6 * (float(i) + rng.randf()) / float(DRY))
		var a := w - h * rng.randf_range(0.75, 1.5)
		var b := w - h * rng.randf_range(0.02, 0.2)
		out.append(PackedVector2Array([Vector2(a, y), Vector2(lerpf(a, b, 0.6), y + rng.randf_range(-0.6, 0.6)), Vector2(b, y)]))
		var thin := 1.0 if w > h * 5.6 else 0.0          # (a shorter button: they would run through its word)
		out.append(PackedFloat32Array([0.4 * thin, h * rng.randf_range(0.014, 0.024) * thin, h * 0.034 * thin]))
	return out


## Horizontal rule: one pen stroke from x0 to x1, about `w` thick, centred on y.
static func rule(ci: CanvasItem, x0: float, x1: float, y: float, col: Color, w: float = LINE) -> void:
	if x1 <= x0 or col.a <= 0.004:
		return
	var long := x1 - x0
	var n := clampi(int(long / 90.0) + 3, 4, 9)
	var ph := x0 * 0.13 + y * 0.31
	var way := PackedVector2Array()
	var ws := PackedFloat32Array()
	for i in n:
		var u := float(i) / float(n - 1)
		way.append(Vector2(x0 + long * u, y + sin(u * 4.4 + ph) * minf(1.1, long * 0.006)))
		ws.append(w * (0.45 if i == 0 or i == n - 1 else 1.0 + 0.22 * sin(u * 5.0 + ph * 1.7)))
	Ink.pressed(ci, way, ws, col)


## A mark of a felt pen as long as `r` and about as thick: the full part of a bar, a length to compare. `r` may change every
## frame (a bar that runs up): the mark only grows at its right end.
static func mark(ci: CanvasItem, r: Rect2, col: Color) -> void:
	if r.size.x < 1.0 or col.a <= 0.004:
		return
	var h := r.size.y
	var y := r.position.y + h * 0.5
	var x0 := r.position.x
	var x1 := r.end.x
	var way := PackedVector2Array([Vector2(x0, y)])
	var ws := PackedFloat32Array([h * 0.5])
	var cap := minf(h * 0.45, r.size.x * 0.3)
	way.append(Vector2(x0 + cap, y))
	ws.append(h)
	var x := x0 + 70.0
	while x < x1 - 40.0:
		way.append(Vector2(x, y + sin(x * 0.021) * h * 0.05))
		ws.append(h * (0.93 + 0.07 * sin(x * 0.034 + 1.0)))
		x += 70.0
	way.append(Vector2(x1 - cap, y))
	ws.append(h * 0.94)
	way.append(Vector2(x1, y - h * 0.06))
	ws.append(h * 0.36)
	Ink.pressed(ci, way, ws, col)


## The one bar: a thin capsule, filled from the left. `frac` 0..1. `track` is the empty part.
static func bar(ci: CanvasItem, r: Rect2, frac: float, col: Color, w: float = LINE, track: Color = PAPER) -> void:
	box(ci, r, track, col, w, r.size.y * 0.5, 1)
	var inner := r.grow(-w)
	var fw := inner.size.x * clampf(frac, 0.0, 1.0)
	if fw > 0.5:
		mark(ci, Rect2(inner.position, Vector2(maxf(fw, inner.size.y), inner.size.y)), col)


static var _KNOB := Ink.closed_curve(PackedVector2Array([
	Vector2(-11.4, -5.6), Vector2(-4.6, -12.0), Vector2(4.4, -12.2), Vector2(11.6, -6.0), Vector2(12.4, 3.0), Vector2(6.6, 11.0),
	Vector2(-2.4, 12.6), Vector2(-10.6, 7.4)]), 4)


## A small on / off switch, centred on `c`, drawn like everything else: a slot of one pen line, a knob, and the ink that
## runs in behind the knob as it goes over to "on".
static func toggle_mark(ci: CanvasItem, c: Vector2, on: float, col: Color = INK) -> void:
	var r := Rect2(c.x - 35.0, c.y - 19.0, 70.0, 38.0)
	box(ci, r, PAPER, INK, LINE, 19.0, 1)
	var x := lerpf(r.position.x + 19.0, r.end.x - 19.0, on)
	if on > 0.02:
		mark(ci, Rect2(r.position + Vector2(4.5, 5.0), Vector2(x - r.position.x + 8.0, r.size.y - 10.0)), col)
	Ink.form(ci, _KNOB, Vector2(x, c.y), Vector2.RIGHT, Vector2.DOWN, PAPER, INK, LINE, Vector2.ZERO, 1)


## A tick mark in a flat disc: "this one is chosen".
static func check(ci: CanvasItem, c: Vector2, radius: float, col: Color, k: float = 1.0) -> void:
	if k <= 0.01:
		return
	var rr := radius * k
	Ink.disc(ci, c, rr, col)
	var w := maxf(2.0, rr * 0.22)
	var a := c + Vector2(-0.42, 0.02) * rr
	var b := c + Vector2(-0.1, 0.34) * rr
	var d := c + Vector2(0.46, -0.3) * rr
	Ink.stroke(ci, a, b, w, PAPER)
	Ink.stroke(ci, b, d, w, PAPER)


## A padlock, 20 px wide, its own centre at (0, 0): the bow, and the body under it.
static var _LOCK_BOW := Ink.open_curve(PackedVector2Array([
	Vector2(-5.6, 0.0), Vector2(-5.7, -5.4), Vector2(-3.4, -9.6), Vector2(0.4, -10.8), Vector2(4.0, -9.4), Vector2(5.9, -5.2), Vector2(5.6, 0.0)]), 3)
static var _LOCK_BODY := Ink.closed_curve(PackedVector2Array([
	Vector2(-7.8, -1.6), Vector2(0.0, -2.2), Vector2(7.9, -1.5), Vector2(9.4, 0.6), Vector2(8.9, 8.6), Vector2(7.0, 10.6),
	Vector2(0.0, 11.2), Vector2(-7.1, 10.5), Vector2(-9.0, 8.4), Vector2(-9.3, 0.5)]), 3)


## "Not open yet", `s` times that size, centred on `c`. (`col` opaque: its strokes lie over each other.)
static func lock(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var bx := Vector2(s, 0.0)
	var by := Vector2(0.0, s)
	Ink.line_form(ci, _LOCK_BOW, c, bx, by, 2.6 * s, col)
	Ink.form(ci, _LOCK_BODY, c, bx, by, PAPER, col, 2.4 * s, Vector2(0.0, 4.5), 1)
	Ink.stroke(ci, c + by * 3.2, c + by * 6.2, 2.8 * s, col)


## The centred content column of a canvas `canvas_w` wide: x and width (never wider than COL_MAX,
## never closer to the edge than `side`).
static func column(canvas_w: float, side: float = MARGIN) -> Vector2:
	var w := minf(COL_MAX, canvas_w - side * 2.0)
	return Vector2((canvas_w - w) * 0.5, w)


## The game's name: one line of the tall lettering, its letters set apart by `track` px. `x` = centre, `base` = the line it stands on.
static func text_tracked(ci: CanvasItem, x: float, base: float, s: String, size: int, col: Color, track: float) -> void:
	if s == "" or col.a <= 0.004:
		return
	var f := G.font_tall
	var cx := x - tracked_w(s, size, track) * 0.5
	for i in s.length():
		var ch := s[i]
		ci.draw_string(f, Vector2(cx, base), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		cx += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + track


static func tracked_w(s: String, size: int, track: float) -> float:
	var f := G.font_tall
	var total := 0.0
	for i in s.length():
		total += f.get_string_size(s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return total + track * maxf(0.0, float(s.length() - 1))


# --- the game's own figures, hosted on white -----------------------------------------------------------------

## The hero as the game draws him (Player._draw): the job's back layer, the rig, the job's front
## layer, a sub-job's accessory — at `at` (his feet), scaled by `s`. Nothing is restyled here.
## He wears the player's skins here too (`dress` = another look than the one he has on: the wardrobe). `time` in
## seconds where the picture moves (he blinks), below 0 for a still one; `run` 0 .. 1 = how fast he runs.
static func figure(ci: CanvasItem, job: Job, j: Rig.Joints, at: Vector2, s: float = 1.0, facing: float = 1.0, sub: Job = null,
		dress: SkinLook.Dress = null, time: float = -1.0, run: float = 0.0) -> void:
	ci.draw_set_transform(at, 0.0, Vector2(facing * s, s))
	var d := dress if dress != null else Skins.dress()
	SkinLook.now = d                     # (what the job hangs behind him already asks what he wears)
	if job != null:
		job.draw_back(ci, j)
	Rig.fine = s > 1.6
	SkinShoes.large = s > 1.8
	SkinLook.hero(ci, job, j, d, SkinLook.NONE, SkinLook.CALM, time, run)
	if job != null:
		job.draw_front(ci, j)            # (still `fine`: some of them draw his head again)
	SkinShoes.large = false
	Rig.fine = false
	if sub != null:
		sub.draw_accessory(ci, j)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- button ------------------------------------------------------------------------------------------

## A rounded shape with a word in it. Three looks, one behaviour:
##   SOLID    ink shape, white word        the one obvious action of a screen
##   OUTLINE  white shape, thin outline    everything else
##   ROW      no shape: a label on the left, a switch (or a value) on the right, a hairline under it
## Pressing answers at once (the shape gives a little and tones); releasing on it fires. A disabled
## button is a pale flat shape with a pale word and answers a tap with a short shake. `value` is an
## optional right-aligned word; `toggle` >= 0 draws a switch there instead (0 off, 1 on).
class Btn:
	const SOLID := 0
	const OUTLINE := 1
	const ROW := 2

	var id: StringName
	var label: String
	var value: String = ""
	var value_dim: bool = false          # draw the value in grey (an "off" state)
	var toggle: float = -1.0             # >= 0: a switch on the right (0 off .. 1 on)
	var steps: Array[String] = []        # ROW: more than two states: all their words stand on the right, the one that holds in ink and underlined
	var step: int = 0
	var look: int = OUTLINE
	var rect: Rect2 = Rect2()
	var fs: int = UiKit.T_BTN            # label size
	var enabled: bool = true
	var shown: bool = true
	var down: bool = false
	var born: float = 0.0                # screen time at which it enters (entrance pop)
	var accent: Color = UiKit.INK        # SOLID: the shape's colour
	var lettered: bool = false           # its word is a BIG one (UiKit.sign): the doors to the pages that are titled so

	var _press: float = 0.0              # 0 -> 1 while held (scale)
	var _kick: float = 0.0               # 1 -> 0 after a release (overshoot back)
	var _deny: float = 0.0               # 1 -> 0 shake of a disabled tap
	var _knob: float = -1.0              # where the switch's knob is (eases to `toggle`)
	var _lw: float = -1.0
	var _vw: float = -1.0
	var _lfs: int = 0                    # the size its word is written in: `fs`, or as much smaller as the box asks for ...
	var _room: float = -1.0              # ... and the room that was measured for

	func _init(btn_id: StringName, text: String, btn_look: int = OUTLINE) -> void:
		id = btn_id
		label = text
		look = btn_look

	func set_label(text: String) -> void:
		if text != label:
			label = text
			_lw = -1.0

	func set_value(text: String, dim: bool = false) -> void:
		value_dim = dim
		if text != value:
			value = text
			_vw = -1.0

	func set_toggle(on: bool) -> void:
		toggle = 1.0 if on else 0.0
		if _knob < 0.0:
			_knob = toggle

	## The touch area: the box, grown to at least TOUCH px in each direction.
	func hit(pos: Vector2) -> bool:
		if not shown:
			return false
		var gx := maxf(0.0, (UiKit.TOUCH - rect.size.x) * 0.5)
		var gy := maxf(0.0, (UiKit.TOUCH - rect.size.y) * 0.5)
		return rect.grow_individual(gx, gy, gx, gy).has_point(pos)

	func deny() -> void:
		_deny = 1.0

	func release(fire: bool) -> void:
		down = false
		if fire:
			_kick = 1.0

	## Returns true while something is still moving (the screen keeps redrawing).
	func tick(dt: float) -> bool:
		var target := 1.0 if down else 0.0
		var moving := false
		if _press != target:
			_press = move_toward(_press, target, dt / 0.05)
			moving = true
		if _kick > 0.0:
			_kick = maxf(0.0, _kick - dt / 0.16)
			moving = true
		if _deny > 0.0:
			_deny = maxf(0.0, _deny - dt / 0.22)
			moving = true
		if toggle >= 0.0 and _knob != toggle:
			_knob = move_toward(_knob, toggle, dt / 0.1)
			moving = true
		return moving

	func paint(ci: CanvasItem, t: float = 99.0) -> void:
		if not shown or t < born:
			return
		# (the brush of a SOLID button lifts off before the right edge: its word stands in the ink, not in the box)
		var brushed := look == SOLID and enabled and rect.size.x >= rect.size.y * 1.9
		var room := rect.size.x - (rect.size.y * 0.7 if brushed else 20.0)
		if _lw < 0.0 or room != _room:
			_room = room
			if lettered:
				_lfs = UiKit.sign_fit(label, fs, room, mini(fs, UiKit.T_BTN))
				_lw = UiKit.sign_w(label, _lfs)
			else:
				_lfs = fs if look == ROW or value != "" else UiKit.fit(label, fs, room, false, mini(fs, UiKit.T_CAP))
				_lw = UiKit.tw(label, _lfs, false)
		if _vw < 0.0:
			_vw = UiKit.tw(value, fs, false)
		var enter := UiKit.out(UiKit.prog(t, born, UiKit.DUR_IN))
		var sc := (0.96 + 0.04 * enter) * (1.0 - 0.03 * _press + 0.02 * sin(_kick * PI) * _kick)
		var dx := sin(_deny * 28.0) * 7.0 * _deny
		var c := rect.get_center()
		ci.draw_set_transform(c + Vector2(dx, 0.0), 0.0, Vector2(sc, sc))
		var r := Rect2(-rect.size * 0.5, rect.size)
		var rad := minf(UiKit.RADIUS, r.size.y * 0.5)
		var which := UiKit.hand_at(rect)      # (`r` is the same for every button: the hand goes by where it stands)
		var word := UiKit.INK
		var ty := -float(fs) * 0.5
		if look == ROW:
			if _press > 0.0:
				UiKit.panel(ci, r.grow_individual(12.0, 0.0, 12.0, 0.0), UiKit.a(UiKit.SOFT, _press), Color(0, 0, 0, 0), 0.0, UiKit.RADIUS_S)
			UiKit.text(ci, r.position.x, ty, label, fs, word, false, UiKit.L)
			if toggle >= 0.0:
				UiKit.toggle_mark(ci, Vector2(r.end.x - 34.0, 0.0), maxf(_knob, 0.0))
			elif not steps.is_empty():
				var x := r.end.x
				for i in range(steps.size() - 1, -1, -1):
					var wide := UiKit.tw(steps[i], fs, false)
					UiKit.text(ci, x, ty, steps[i], fs, word if i == step else UiKit.GREY, false, UiKit.R)
					if i == step:
						UiKit.rule(ci, x - wide, x, float(fs) * 0.5 + 9.0, word, 4.0)
					x -= wide + 18.0
			elif value != "":
				UiKit.text(ci, r.end.x, ty, value, fs, UiKit.GREY if value_dim else word, false, UiKit.R, _vw)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		if not enabled:
			UiKit.panel(ci, r, UiKit.SOFT, Color(0, 0, 0, 0), 0.0, rad, which)
			word = UiKit.FAINT.lerp(UiKit.GREY, 0.7)      # (3.3 : 1 on its shape: it is still read, "사용 중", "30개 남음")
		elif look == SOLID:
			UiKit.slab(ci, r, accent.lerp(UiKit.PAPER, 0.22 * _press), which)
			word = UiKit.PAPER
		else:
			UiKit.panel(ci, r, UiKit.PAPER.lerp(UiKit.SOFT, _press), UiKit.INK, UiKit.LINE, rad, which)
		if lettered:
			UiKit.sign(ci, 0.0, -float(_lfs) * 0.5, label, _lfs, word, UiKit.C, _lw)
		elif value == "":
			UiKit.text(ci, -r.size.y * 0.12 if brushed else 0.0, -float(_lfs) * 0.5, label, _lfs, word, false, UiKit.C, _lw)
		else:
			var pad := 28.0
			UiKit.text(ci, r.position.x + pad, ty, label, fs, word, false, UiKit.L)
			var vcol := word
			if value_dim and look != SOLID and enabled:
				vcol = UiKit.GREY
			UiKit.text(ci, r.end.x - pad, ty, value, fs, vcol, false, UiKit.R, _vw)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
