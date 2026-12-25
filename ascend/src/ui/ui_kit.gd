class_name UiKit
## The whole UI vocabulary: black type on white, ONE line weight, one type scale, an 8 px grid.
## There is nothing decorative in here on purpose — no shadows, glows, gradients, chips, plates,
## rounded corners or badges. A screen is text, a few rectangles and the game's own figures.
##
## Units are logical canvas px: the canvas is 720 wide, i.e. a 360 dp phone at 2x, so 22 px is the
## smallest text a thumb-distance reader should ever get.
##
## Text: every helper takes the TOP of the line box as y. A line box is exactly `size` px tall and
## Hangul, digits and capitals sit optically centred in it, so "centre a 36 px label in a 96 px
## button" is simply y = top + (96 - 36) / 2.
## Drawing goes through Ink quads (they batch) on a CanvasItem that carries Ink.mat().

# --- type scale (five sizes, nothing in between) -------------------------------------------------------
const T_CAP := 22          # captions, meta, the small print
const T_BODY := 26         # one-line descriptions, table rows
const T_NAME := 36         # card names, buttons, row labels
const T_HEAD := 56         # screen titles
const T_HUGE := 128        # the few big moments (stage number, the title, a result)

# --- grid --------------------------------------------------------------------------------------------
const U := 8.0             # everything is a multiple of this
const MARGIN := 32.0       # side margin of a screen
const COL_MAX := 656.0     # widest content column (720 - 2 × 32); wider canvases centre it
const GAP := 16.0          # between stacked blocks
const LINE := 3.0          # the one line weight
const TOUCH := 88.0        # smallest touch target
const BTN_H := 96.0        # button height

const L := 0
const C := 1
const R := 2

## Baseline of a line box, as a fraction of the size below its top (Pretendard: Hangul / caps centred).
const BASE := 0.855

# --- colour: ink, paper and two greys made from them -----------------------------------------------------
const INK := Pal.DARK
const PAPER := Pal.LIGHT
static var GREY: Color = Pal.LIGHT.lerp(Pal.DARK, 0.56)      # secondary text
static var FAINT: Color = Pal.LIGHT.lerp(Pal.DARK, 0.18)     # disabled, the empty part of a bar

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


## Rectangle outline, drawn INSIDE `r`.
static func frame(ci: CanvasItem, r: Rect2, col: Color, w: float = LINE) -> void:
	if col.a <= 0.004:
		return
	Ink.rect(ci, Rect2(r.position.x, r.position.y, r.size.x, w), col)
	Ink.rect(ci, Rect2(r.position.x, r.end.y - w, r.size.x, w), col)
	Ink.rect(ci, Rect2(r.position.x, r.position.y + w, w, r.size.y - w * 2.0), col)
	Ink.rect(ci, Rect2(r.end.x - w, r.position.y + w, w, r.size.y - w * 2.0), col)


## Horizontal rule, `w` thick, centred on y.
static func rule(ci: CanvasItem, x0: float, x1: float, y: float, col: Color, w: float = LINE) -> void:
	if x1 > x0 and col.a > 0.004:
		Ink.rect(ci, Rect2(x0, y - w * 0.5, x1 - x0, w), col)


## The one bar: an outlined box, filled from the left. `frac` 0..1.
static func bar(ci: CanvasItem, r: Rect2, frac: float, col: Color, w: float = LINE) -> void:
	frame(ci, r, col, w)
	var inner := r.grow(-w)
	var fw := inner.size.x * clampf(frac, 0.0, 1.0)
	if fw > 0.0:
		Ink.rect(ci, Rect2(inner.position, Vector2(fw, inner.size.y)), col)


## The centred content column of a canvas `canvas_w` wide: x and width (never wider than COL_MAX,
## never closer to the edge than `side`).
static func column(canvas_w: float, side: float = MARGIN) -> Vector2:
	var w := minf(COL_MAX, canvas_w - side * 2.0)
	return Vector2((canvas_w - w) * 0.5, w)


# --- the game's own figures, hosted on white -----------------------------------------------------------------

## The hero as the game draws him (Player._draw): the job's back layer, the rig, the job's front
## layer, a sub-job's accessory — at `at` (his feet), scaled by `s`. Nothing is restyled here.
## The head follows the game's rig: where the rig knows the hero's open-circle head (HEAD_RING) the
## figure gets exactly that one, otherwise the plain call.
static var _ring_head: int = -2          # Rig.HEAD_RING if this build's rig has it, else -1

static func figure(ci: CanvasItem, job: Job, j: Rig.Joints, at: Vector2, s: float = 1.0, facing: float = 1.0, sub: Job = null) -> void:
	ci.draw_set_transform(at, 0.0, Vector2(facing * s, s))
	if job != null:
		job.draw_back(ci, j)
	var rig: Script = Rig
	if _ring_head == -2:
		_ring_head = int(rig.get_script_constant_map().get("HEAD_RING", -1))
	if _ring_head >= 0:
		rig.call(&"draw", ci, j, Pal.DARK, Pal.LIGHT, 2.0, Pal.LIGHT, -1.0, _ring_head)
	else:
		Rig.draw(ci, j, Pal.DARK)
	if job != null:
		job.draw_front(ci, j)
	if sub != null:
		sub.draw_accessory(ci, j)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- button ------------------------------------------------------------------------------------------

## A rectangle with a word in it. Two looks, one behaviour:
##   SOLID    black box, white word      the one obvious action of a screen
##   OUTLINE  outlined box, black word   everything else
## Pressing inverts it at once; releasing on it fires. A disabled button is an empty FAINT outline
## and answers a tap with a short shake. `value` is an optional right-aligned word (소리 … 켜짐).
class Btn:
	const SOLID := 0
	const OUTLINE := 1

	var id: StringName
	var label: String
	var value: String = ""
	var value_dim: bool = false          # draw the value in grey (an "off" state)
	var look: int = OUTLINE
	var rect: Rect2 = Rect2()
	var fs: int = UiKit.T_NAME           # label size
	var enabled: bool = true
	var shown: bool = true
	var down: bool = false
	var born: float = 0.0                # screen time at which it enters (entrance pop)

	var _press: float = 0.0              # 0 → 1 while held (scale)
	var _kick: float = 0.0               # 1 → 0 after a release (overshoot back)
	var _deny: float = 0.0               # 1 → 0 shake of a disabled tap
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
		return moving

	func paint(ci: CanvasItem, t: float = 99.0) -> void:
		if not shown or t < born:
			return
		if _lw < 0.0:
			_lw = UiKit.tw(label, fs, true)
		if _vw < 0.0:
			_vw = UiKit.tw(value, fs, true)
		var enter := UiKit.pop(UiKit.prog(t, born, UiKit.DUR_IN))
		var sc := (0.9 + 0.1 * enter) * (1.0 - 0.04 * _press + 0.03 * sin(_kick * PI) * _kick)
		var dx := sin(_deny * 28.0) * 7.0 * _deny
		var c := rect.get_center()
		ci.draw_set_transform(c + Vector2(dx, 0.0), 0.0, Vector2(sc, sc))
		var r := Rect2(-rect.size * 0.5, rect.size)
		var inv := down and enabled
		var solid := enabled and (look == SOLID) != inv      # a dead button is an empty outline
		var ink := UiKit.INK if enabled else UiKit.FAINT
		var word := ink
		if solid:
			UiKit.fill(ci, r, ink)
			word = UiKit.PAPER
		else:
			UiKit.fill(ci, r, UiKit.PAPER)
			UiKit.frame(ci, r, ink)
		var ty := -float(fs) * 0.5
		if value == "":
			UiKit.text(ci, 0.0, ty, label, fs, word, true, UiKit.C, _lw)
		else:
			var pad := 28.0
			UiKit.text(ci, r.position.x + pad, ty, label, fs, word, true, UiKit.L)
			var vcol := word
			if value_dim and not solid and enabled:
				vcol = UiKit.GREY
			UiKit.text(ci, r.end.x - pad, ty, value, fs, vcol, true, UiKit.R, _vw)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
