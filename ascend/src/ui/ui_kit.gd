class_name UiKit
## The whole UI vocabulary. QUIET, MODERN, FLAT: Pretendard only, few words, a lot of air; a panel is a
## white shape with ONE thin dark outline and softly rounded corners. Flat fills, no drop shadows, no
## ornaments, no textures, no gradients. Colour is ink, white, two greys — plus the job's one accent
## where something is chosen and gold for the rarest. A screen is text, a few panels, the game's own
## figure and the small pictures of CardArt.
##
## Units are logical canvas px: the canvas is 720 wide, i.e. a 360 dp phone at 2x, so 22 px is the
## smallest text a thumb-distance reader should ever get.
##
## Text: every helper takes the TOP of the line box as y. A line box is exactly `size` px tall and
## Hangul, digits and capitals sit optically centred in it, so "centre a 36 px label in a 96 px
## button" is simply y = top + (96 - 36) / 2. The calm face (SemiBold, `heavy` = false) sets nearly
## everything; the heavy face is for the one big number or word of a screen.
## Drawing goes through Ink quads (they batch) on a CanvasItem that carries Ink.mat().

# --- type scale ----------------------------------------------------------------------------------------
const T_CAP := 22          # captions, meta, the small print
const T_BODY := 26         # one-line descriptions, table rows
const T_BTN := 32          # words on buttons
const T_NAME := 40         # card names, row labels
const T_TITLE := 46        # the title of a screen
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
const TOUCH := 88.0        # smallest touch target
const BTN_H := 96.0        # button height

const L := 0
const C := 1
const R := 2

## Baseline of a line box, as a fraction of the size below its top (Pretendard: Hangul / caps centred).
const BASE := 0.855

## The word for a round of the game, everywhere the UI says it (HUD, title, result).
const ROUND_WORD := "스테이지"

# --- colour: ink, paper and the greys made from them ------------------------------------------------------
const INK := Pal.DARK
const PAPER := Pal.LIGHT
static var TEXT2: Color = Pal.LIGHT.lerp(Pal.DARK, 0.74)     # body copy next to an ink name
static var GREY: Color = Pal.LIGHT.lerp(Pal.DARK, 0.56)      # secondary text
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


## THE panel: a flat fill with one thin outline and softly rounded corners. The outline is drawn
## INSIDE `r`. A transparent `line` gives a plain flat shape (a tile, a pressed state).
static func panel(ci: CanvasItem, r: Rect2, bg: Color = PAPER, line: Color = INK, w: float = LINE, radius: float = RADIUS) -> void:
	if bg.a > 0.004:
		Ink.rrect(ci, r, radius, bg)
	if line.a > 0.004 and w > 0.05:
		Ink.rrect_line(ci, r.grow(-w * 0.5), maxf(radius - w * 0.5, 1.0), w, line)


## Horizontal rule, `w` thick, centred on y.
static func rule(ci: CanvasItem, x0: float, x1: float, y: float, col: Color, w: float = LINE) -> void:
	if x1 > x0 and col.a > 0.004:
		Ink.rect(ci, Rect2(x0, y - w * 0.5, x1 - x0, w), col)


## The one bar: a thin capsule, filled from the left. `frac` 0..1. `track` is the empty part.
static func bar(ci: CanvasItem, r: Rect2, frac: float, col: Color, w: float = LINE, track: Color = PAPER) -> void:
	var rad := r.size.y * 0.5
	Ink.rrect(ci, r, rad, col)
	var inner := r.grow(-w)
	Ink.rrect(ci, inner, rad, track)
	var fw := inner.size.x * clampf(frac, 0.0, 1.0)
	if fw > 0.5:
		Ink.rrect(ci, Rect2(inner.position, Vector2(maxf(fw, inner.size.y), inner.size.y)), rad, col)


## A small on / off switch (a capsule with a knob), centred on `c`.
static func toggle_mark(ci: CanvasItem, c: Vector2, on: float, col: Color = INK) -> void:
	var r := Rect2(c.x - 34.0, c.y - 19.0, 68.0, 38.0)
	Ink.rrect(ci, r, 19.0, FAINT.lerp(col, on))
	Ink.disc(ci, Vector2(lerpf(r.position.x + 19.0, r.end.x - 19.0, on), c.y), 14.0, PAPER)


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


## A padlock, 26 px tall at scale 1, centred on `c`: "not open yet".
static func lock(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var w := 3.0 * s
	var top := c + Vector2(0.0, -5.0) * s
	var pts := PackedVector2Array([c + Vector2(-6.5, 0.0) * s])
	for i in 9:
		pts.append(top + Vector2.LEFT.rotated(PI * float(i) / 8.0) * 6.5 * s)
	pts.append(c + Vector2(6.5, 0.0) * s)
	for i in pts.size() - 1:
		Ink.stroke(ci, pts[i], pts[i + 1], w, col)
	Ink.rrect(ci, Rect2(c + Vector2(-11.0, -1.0) * s, Vector2(22.0, 16.0) * s), 4.0 * s, col)


## The centred content column of a canvas `canvas_w` wide: x and width (never wider than COL_MAX,
## never closer to the edge than `side`).
static func column(canvas_w: float, side: float = MARGIN) -> Vector2:
	var w := minf(COL_MAX, canvas_w - side * 2.0)
	return Vector2((canvas_w - w) * 0.5, w)


## One line with its letters set apart by `track` px (the title's wide, calm setting). `x` = centre.
static func text_tracked(ci: CanvasItem, x: float, y: float, s: String, size: int, col: Color, track: float, heavy: bool = false) -> void:
	if s == "" or col.a <= 0.004:
		return
	var f := font(heavy)
	var total := tracked_w(s, size, track, heavy)
	var cx := x - total * 0.5
	for i in s.length():
		var ch := s[i]
		ci.draw_string(f, Vector2(cx, y + float(size) * BASE), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		cx += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + track


static func tracked_w(s: String, size: int, track: float, heavy: bool = false) -> float:
	var f := font(heavy)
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
## button is a pale flat shape with a faint word and answers a tap with a short shake. `value` is an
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
	var look: int = OUTLINE
	var rect: Rect2 = Rect2()
	var fs: int = UiKit.T_BTN            # label size
	var enabled: bool = true
	var shown: bool = true
	var down: bool = false
	var born: float = 0.0                # screen time at which it enters (entrance pop)
	var accent: Color = UiKit.INK        # SOLID: the shape's colour

	var _press: float = 0.0              # 0 -> 1 while held (scale)
	var _kick: float = 0.0               # 1 -> 0 after a release (overshoot back)
	var _deny: float = 0.0               # 1 -> 0 shake of a disabled tap
	var _knob: float = -1.0              # where the switch's knob is (eases to `toggle`)
	var _lw: float = -1.0
	var _vw: float = -1.0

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
		if _lw < 0.0:
			_lw = UiKit.tw(label, fs, false)
		if _vw < 0.0:
			_vw = UiKit.tw(value, fs, false)
		var enter := UiKit.out(UiKit.prog(t, born, UiKit.DUR_IN))
		var sc := (0.96 + 0.04 * enter) * (1.0 - 0.03 * _press + 0.02 * sin(_kick * PI) * _kick)
		var dx := sin(_deny * 28.0) * 7.0 * _deny
		var c := rect.get_center()
		ci.draw_set_transform(c + Vector2(dx, 0.0), 0.0, Vector2(sc, sc))
		var r := Rect2(-rect.size * 0.5, rect.size)
		var rad := minf(UiKit.RADIUS, r.size.y * 0.5)
		var word := UiKit.INK
		var ty := -float(fs) * 0.5
		if look == ROW:
			if _press > 0.0:
				UiKit.panel(ci, r.grow_individual(12.0, 0.0, 12.0, 0.0), UiKit.a(UiKit.SOFT, _press), Color(0, 0, 0, 0), 0.0, UiKit.RADIUS_S)
			UiKit.text(ci, r.position.x, ty, label, fs, word, false, UiKit.L)
			if toggle >= 0.0:
				UiKit.toggle_mark(ci, Vector2(r.end.x - 34.0, 0.0), maxf(_knob, 0.0))
			elif value != "":
				UiKit.text(ci, r.end.x, ty, value, fs, UiKit.GREY if value_dim else word, false, UiKit.R, _vw)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		if not enabled:
			UiKit.panel(ci, r, UiKit.SOFT, Color(0, 0, 0, 0), 0.0, rad)
			word = UiKit.FAINT.lerp(UiKit.GREY, 0.35)
		elif look == SOLID:
			UiKit.panel(ci, r, accent.lerp(UiKit.PAPER, 0.22 * _press), Color(0, 0, 0, 0), 0.0, rad)
			word = UiKit.PAPER
		else:
			UiKit.panel(ci, r, UiKit.PAPER.lerp(UiKit.SOFT, _press), UiKit.INK, UiKit.LINE, rad)
		if value == "":
			UiKit.text(ci, 0.0, ty, label, fs, word, false, UiKit.C, _lw)
		else:
			var pad := 28.0
			UiKit.text(ci, r.position.x + pad, ty, label, fs, word, false, UiKit.L)
			var vcol := word
			if value_dim and look != SOLID and enabled:
				vcol = UiKit.GREY
			UiKit.text(ci, r.end.x - pad, ty, value, fs, vcol, false, UiKit.R, _vw)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
