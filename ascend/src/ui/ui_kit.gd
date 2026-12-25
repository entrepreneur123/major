class_name UiKit
## ASCEND UI design system: ONE theme block + stateless draw components + four tiny widget classes.
## Screens own layout, state, input and timing; every colour, radius, stroke, type size and shape
## comes from here. The art pass retunes the THEME block and the bodies of the components — the
## signatures below are the contract screens code against.
##
## ============================================ CONTRACT ============================================
## Nodes that draw with the kit: `material = Ink.mat()` (UiScreen sets it). Additive light goes on a
## child made with `UiKit.make_glow_layer(host, draw_fn)` (UiScreen has one: override draw_glow()).
## Components never touch the draw transform (only figure() sets it and resets it to identity) and
## never allocate. Every component takes `alpha` so a whole block can fade; `ci` is the CanvasItem.
## Canvas: logical px, 720 wide. Text positions: pos.y = TOP of the line box.
## Look: modern minimal — flat fills, hairlines, small radii, one accent. Feedback is motion (press
## scale, pop, slide), not decoration: shadow() and glow() exist but no component uses them by default.
##
## ---- THEME TOKENS --------------------------------------------------------------------------------
## COLOURS are `static var`s filled by use_theme(&"dark" | &"light") — read them while drawing, never
## copy one into a `const`. Everything else is a `const`.
##  surfaces   BG  SUNKEN  SURFACE  RAISED  RAISED_HI  TRACK  LINE  LINE_HI  DIM (wash)  SHADE (shadow)
##  text       TEXT  TEXT_DIM  TEXT_FAINT  TEXT_ON_ACCENT          on(plate_col) picks the readable one
##  signal     ACCENT (+ ACCENT_LO pressed)  DANGER  GOOD  GOLD  SHIELD
##  tiers      TIER[0..2] = 일반 / 희귀 / 영웅 → tier_col(i);  prism stops PRISM → prism_col(u) (cyclic 0..1)
##  jobs       job_col(job_id) / job_col_b(job_id)  (from Pal; novice = neutral)
##  figure     FIG_BODY  FIG_OUTLINE  WELL  (the hero's provisional skin + the plate behind it)
##  radii      R_S 6   R_M 10   R_L 14   R_PILL
##  strokes    STROKE_S 1.5 (hairline)   STROKE_M 2 (border)   STROKE_L 3 (selection)
##  depth      SHADOW_A  SHADOW_BLUR  SHADOW_Y    GLOW_A  GLOW_BLUR    VEIL_A (dimmed card)
##  type       D1 104  D2 68  H1 46  H2 36  H3 29  BODY 24  LABEL 21  SMALL 18   (nothing under 18)
##  spacing    SP1 4  SP2 8  SP3 12  SP4 16  SP5 24  SP6 32  SP7 48
##  touch      MIN_HIT 88   ARM_TIME 2.0 (two-tap window)   TOGGLE_W × TOGGLE_H
##  motion     DUR_PRESS 0.07  DUR_IN 0.22  DUR_OUT 0.12  PRESS_SCALE 0.96  ROUND_PRESS 0.92
##  align      L  C  R
##  use_theme(id)                      swap the whole palette (&"dark" default, &"light"); THEME = current id
##
## ---- COLOUR HELPERS --------------------------------------------------------------------------------
##  a(col, alpha) → Color              col with its alpha multiplied
##  lit(col, k) / shade(col, k)        toward white / toward BG
##  tone(col, k=0.25) → Color          toward TEXT: a signal colour made readable as text on a surface
##  on(plate) → Color                  TEXT or TEXT_ON_ACCENT, whichever reads on that plate
##  tier_col(tier) / job_col(id) / job_col_b(id) / prism_col(u)
##
## ---- TEXT (heavy = Pretendard Black, else SemiBold) ---------------------------------------------------
##  font(heavy) → Font                                        G.font_black / G.font_bold
##  text_w(s, size, heavy=true) → float                       cached width of one line
##  line_h(size, heavy=true) → float
##  fit(s, size, max_w, heavy=true, min_size=SMALL) → int     largest size ≤ `size` that fits max_w
##  txt(ci, pos, s, size, col, heavy=true, align=L, outline=0, outline_col=BG) → float (width)
##  txt_in(ci, rect, s, size, col, heavy=true)                one line centred in a rect (both axes)
##  clip(s, size, max_w, heavy=true) → String                 `s` cut to max_w with a trailing "…" (cached)
##  txt_fit(ci, rect, s, size, col, heavy=true, align=C)      one line shrunk (then "…") to the rect width, v-centred
##  wrap_lines(s, size, width, heavy=false) → PackedStringArray   (cached; breaks Korean by character)
##  para(ci, pos, s, size, col, width, max_lines=0, heavy=false, gap=1.3, align=L) → float (height)
##  para_h(s, size, width, max_lines=0, heavy=false, gap=1.3) → float
##
## ---- SHAPES (kit-level primitives on top of Ink) ------------------------------------------------------
##  rrect_grad(ci, r, radius, top, bottom)                    rounded rect, vertical gradient
##  rrect_line_grad(ci, r, radius, w, top, bottom)            rounded outline, vertical gradient
##  soft_rrect(ci, r, radius, blur, col, fill=true)           rounded rect with a soft outer falloff
##  soft_rrect_in(ci, r, radius, blur, col)                   soft falloff from the edge INWARD (blur ≤ radius)
##  edge_prism(ci, r, radius, w, time, alpha=1, soft=false)   animated iridescent outline
##
## ---- SURFACES ---------------------------------------------------------------------------------------
##  dim(ci, size, k=1)                                        wash over the world (k fades it)
##  shadow(ci, r, radius=R_L, k=1)                            soft drop shadow UNDER a shape (call first)
##  glow(ci, r, radius, col, k=1, blur=GLOW_BLUR)             light AROUND a shape — glow layer, rare
##  focus(ci, r, radius=R_L, col=ACCENT, k=1)                 crisp selection ring just outside a shape (reaches 5 px out)
##  flash(ci, r, radius, k, col=TEXT)                         blink of a shape (confirm) — either layer
##  veil(ci, r, radius=R_L, k=1)                              dims a finished block (unselected cards)
##  divider(ci, a, b, k=1)                                    hairline between two points
##  panel(ci, r, kind=&"surface", radius=R_L, alpha=1)        kinds: surface raised sunken selected locked
##  well(ci, r, tint=TEXT_DIM, alpha=1, radius=R_M)           plate for figures / enemy previews (world colours)
##  card(ci, r, edge, sel=0, prism=false, time=0, locked=false, alpha=1)   card frame; edge = tier / job colour
##  card_glow(ci, r, edge, sel=0, prism=false, time=0, alpha=1)            its additive pass (prism only) — glow layer
##
## ---- SMALL PARTS ------------------------------------------------------------------------------------
##  chip(ci, pos, s, col=TEXT_DIM, kind=&"tint", size=SMALL, align=L, glyph="", alpha=1) → float (width)
##       kinds: tint solid line.  chip_w(s, size=SMALL, glyph="") / chip_h(size=SMALL)
##  buff_chip(ci, r, glyph, stacks, frac, col, alpha=1)       HUD buff: glyph + count + timer line
##  bar(ci, r, frac, col, ghost=-1, shield=0, ticks=0, pulse=0, alpha=1)   bar (HP, boss)
##       ghost = delayed fraction behind the fill; shield = overlay fraction; ticks = number of segments
##  seg_bar(ci, r, n, done, cur_frac, col, pulse=0, alpha=1)  n segments: `done` full, the next one cur_frac
##  pips(ci, pos, n, filled, col, d=10, gap=6, align=L, cur=-1, pulse=0, alpha=1) → float (width)
##  badge(ci, r, glyph, col, shape=&"square", mode=&"fill", alpha=1)
##       shapes: square circle diamond hex.  modes: fill line off
##  badge_prism(ci, r, glyph, time, alpha=1)                  diamond badge with the iridescent edge
##  progress_ring(ci, c, radius, w, frac, col, alpha=1, track=true)        clockwise from 12 o'clock
##  toggle(ci, r, k, enabled=true, alpha=1)                   k = 0 off … 1 on (TOGGLE_W × TOGGLE_H)
##  segmented(ci, r, labels, pos_f, enabled=true, alpha=1)    pos_f = animated selected index
##  stick(ci, base_c, knob_c, base_r, knob_r, k)              move stick; k 0 = idle ghost … 1 = held
##  round_btn(ci, c, radius, icon_id, label, col, press=0, cd=0, secs=0, alpha=1)   touch-pad button face
##  round_btn_pulse(ci, c, radius, col, pulse, alpha=1)       "ready" ring flying outward (pulse 1 → 0)
##  round_btn_glow(ci, c, radius, col, press=0, pulse=0, alpha=1)                    optional additive pass
##
## ---- ICONS (c = centre, s = box size) -----------------------------------------------------------------
##  icon(ci, id, c, s, col)     ids: attack dash skill sub pause reroll check lock arrow close
##  icon_attack / icon_dash / icon_skill / icon_sub / icon_pause / icon_reroll / icon_check /
##  icon_lock / icon_close (ci, c, s, col);   icon_arrow(ci, c, s, col, dir=Vector2.RIGHT)
##
## ---- HERO / ENEMIES ---------------------------------------------------------------------------------
##  figure(ci, job, feet, sc, time, flip=false, awakened=false, sub_job=null, halo=true)
##       THE one place screens draw the hero (idle loop, job look). sc 1 = in-game size (≈ 103 px).
##  figure_glow(ci, job, feet, sc, time, awakened=false)      its additive aura — glow layer
##  portrait(ci, r, job, time, awakened=false, sub_job=null, alpha=1)      well + figure fitted to r
##  enemy_preview(parent, kind, feet, fit_h) → Enemy           live enemy node (EnemyDB.make_preview),
##       parented, placed and scaled; call queue_redraw() on it each frame, queue_free() when done.
##       Draw a well() under it — enemies are drawn in world colours.
##  make_glow_layer(host, draw_fn) → Control                   additive child; queue_redraw() it per tick
##
## ---- WIDGET CLASSES (RefCounted; the screen calls tick(dt) and draw(ci)) --------------------------------
##  Btn.new(id, label, kind=&"secondary")   kinds: primary secondary ghost danger
##       fields: rect label sub icon text_size enabled shown two_tap armed_label hold alpha offset
##       state: down, armed() ("tap again", ARM_TIME);  hit(p) (≥ MIN_HIT)  hit_rect()  press()
##       release(inside) → bool fire   deny()   tick(dt)   draw(ci)   draw_glow(ci)
##  RoundBtn.new(id, icon_id="", label="")  touch-pad button with its animation
##       fields: center radius col label icon shown;  set_cd(left, total)  hit(p, pad=10)  press()
##       release()  deny()  set_shown(on, stamp=true)  tick(dt) → bool (true once when it becomes ready)
##       draw(ci)  draw_glow(ci)
##  Toggle.new(id, on=false)     fields: rect row on enabled;  hit(p)  flip() → bool  set_on(v, snap)
##       tick(dt)  draw(ci)
##  Segmented.new(id, labels, index=0)   fields: rect index enabled;  index_at(p) → int  pick(i, snap)
##       tick(dt)  draw(ci)
## ====================================================================================================


# ============================================== THEME ==============================================
# Look: modern minimal. Flat neutral surfaces, crisp text, hairlines, small radii, ONE accent; colour
# otherwise only carries meaning (tier, job, danger, gain). No gradients, no bevels, no glow haze.
# To restyle: change the values in use_theme() and the consts below. The colours are static vars so
# a whole palette swaps at once (&"dark" = default, &"light" = the same system inverted).

static var THEME: StringName = &"dark"

# --- surfaces
static var BG: Color                      # behind everything; text outlines; backing of HUD parts
static var SUNKEN: Color                  # insets: wells, text boxes, segmented tracks
static var SURFACE: Color                 # panels
static var RAISED: Color                  # cards, secondary buttons
static var RAISED_HI: Color               # pressed button / selected card
static var TRACK: Color                   # empty part of bars, pips, rings, switches
static var LINE: Color                    # hairlines, dividers
static var LINE_HI: Color                 # stronger hairline (button borders)
static var DIM: Color                     # wash over the world behind a screen (carries its alpha)
static var SHADE: Color                   # shadow colour

# --- text
static var TEXT: Color
static var TEXT_DIM: Color
static var TEXT_FAINT: Color
static var TEXT_ON_ACCENT: Color          # on ACCENT and on any plate TEXT does not read on

# --- signal colours
static var ACCENT: Color                  # the one accent: primary action, selection, current step
static var ACCENT_LO: Color               # pressed accent
static var DANGER: Color                  # destructive actions, low HP (UI only; enemy threat is Pal.DANGER)
static var GOOD: Color                    # health, gains
static var GOLD: Color                    # rewards, records
static var SHIELD: Color
static var TIER: Array[Color] = []        # 일반 / 희귀 / 영웅
static var PRISM: Array[Color] = []       # prism gradient stops (cyclic)

# --- the hero's provisional skin on UI surfaces (see figure())
static var FIG_BODY: Color
static var FIG_OUTLINE: Color
static var WELL: Color                    # plate behind figures / enemy previews (they use WORLD colours)


static func use_theme(id: StringName) -> void:
	THEME = id
	if id == &"light":
		BG = Color("f2f3f5")
		SUNKEN = Color("e6e8ec")
		SURFACE = Color("ffffff")
		RAISED = Color("ffffff")
		RAISED_HI = Color("e9ebef")
		TRACK = Color("d3d6dc")
		LINE = Color("d9dce2")
		LINE_HI = Color("aeb3bd")
		DIM = Color(0.93, 0.94, 0.955, 0.92)
		SHADE = Color(0.06, 0.07, 0.1)
		TEXT = Color("15171b")
		TEXT_DIM = Color("5c616c")
		TEXT_FAINT = Color("9da2ad")
		TEXT_ON_ACCENT = Color("ffffff")
		ACCENT = Color("15171b")
		ACCENT_LO = Color("41454f")
		DANGER = Color("e2364b")
		GOOD = Color("17a862")
		TIER = [Color("868c98"), Color("2f7df6"), Color("8c4bf0")]
		WELL = Color("e6e8ec")
	else:
		BG = Color("0b0c0f")
		SUNKEN = Color("101216")
		SURFACE = Color("16181d")
		RAISED = Color("1e2127")
		RAISED_HI = Color("2b2f37")
		TRACK = Color("2a2d35")
		LINE = Color("2c3038")
		LINE_HI = Color("4b505c")
		DIM = Color(0.035, 0.04, 0.05, 0.9)
		SHADE = Color(0.0, 0.0, 0.0)
		TEXT = Color("f4f5f7")
		TEXT_DIM = Color("a4a9b4")
		TEXT_FAINT = Color("676c78")
		TEXT_ON_ACCENT = Color("0b0c0f")
		ACCENT = Color("ffd60a")
		ACCENT_LO = Color("d4b000")
		DANGER = Color("ff4d5e")
		GOOD = Color("3ddc84")
		TIER = [Color("7f8591"), Color("4c9bff"), Color("b06cff")]
		WELL = Color("eceef2")
	GOLD = Pal.GOLD
	SHIELD = Pal.SHIELD
	PRISM = Pal.PRISM
	FIG_BODY = Pal.DARK
	FIG_OUTLINE = Pal.LIGHT


static func _static_init() -> void:
	use_theme(&"dark")


# --- radii
const R_S := 6.0                          # chips, bars, small plates
const R_M := 10.0                         # buttons, wells, insets
const R_L := 14.0                         # cards, panels
const R_PILL := 999.0

# --- strokes
const STROKE_S := 1.5                     # hairline
const STROKE_M := 2.0                     # card / badge border
const STROKE_L := 3.0                     # selection

# --- depth (kept low: this look is flat)
const SHADOW_A := 0.35
const SHADOW_BLUR := 18.0
const SHADOW_Y := 6.0
const GLOW_A := 0.5
const GLOW_BLUR := 16.0
const VEIL_A := 0.62

# --- type scale (logical px; nothing under 18)
const D1 := 104
const D2 := 68
const H1 := 46
const H2 := 36
const H3 := 29
const BODY := 24
const LABEL := 21
const SMALL := 18

# --- spacing steps
const SP1 := 4.0
const SP2 := 8.0
const SP3 := 12.0
const SP4 := 16.0
const SP5 := 24.0
const SP6 := 32.0
const SP7 := 48.0

# --- touch + motion
const MIN_HIT := 88.0                     # smallest touch target (≈ 9 mm)
const ARM_TIME := 2.0                     # "tap again" window of two-tap buttons
const DUR_PRESS := 0.07
const DUR_IN := 0.22
const DUR_OUT := 0.12
const PRESS_SCALE := 0.96
const ROUND_PRESS := 0.92
const TOGGLE_W := 80.0
const TOGGLE_H := 44.0

const L := 0
const C := 1
const R := 2
# ============================================ END THEME ============================================


static var _wrap_cache: Dictionary = {}
static var _w_cache: Dictionary = {}
static var _clip_cache: Dictionary = {}
static var _pose := Rig.new_pose()
static var _joints := Rig.Joints.new()

static var _qp := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _qc := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
static var _quv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

const _EDGE_GRAD := 0
const _EDGE_PRISM := 1
static var _e_mode: int = 0
static var _e_c0 := Color.WHITE
static var _e_c1 := Color.WHITE
static var _e_phase: float = 0.0
static var _e_alpha: float = 1.0
static var _e_y0: float = 0.0
static var _e_h: float = 1.0
static var _e_hw: float = 1.0
static var _e_soft: bool = false
static var _e_len: float = 1.0
static var _e_in: float = 1.0


# ============================================= COLOURS =============================================

static func a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * alpha)


## Toward white.
static func lit(c: Color, k: float) -> Color:
	return Color(c.r + (1.0 - c.r) * k, c.g + (1.0 - c.g) * k, c.b + (1.0 - c.b) * k, c.a)


## Toward the background.
static func shade(c: Color, k: float) -> Color:
	return Color(lerpf(c.r, BG.r, k), lerpf(c.g, BG.g, k), lerpf(c.b, BG.b, k), c.a)


## Toward TEXT: a signal colour (tier, job, danger) made readable as text or a line on a surface.
static func tone(c: Color, k: float = 0.25) -> Color:
	return Color(lerpf(c.r, TEXT.r, k), lerpf(c.g, TEXT.g, k), lerpf(c.b, TEXT.b, k), c.a)


## Text colour that reads on a plate of colour `plate`.
static func on(plate: Color) -> Color:
	var pl := plate.get_luminance()
	return TEXT if absf(TEXT.get_luminance() - pl) >= absf(TEXT_ON_ACCENT.get_luminance() - pl) else TEXT_ON_ACCENT


static func tier_col(tier: int) -> Color:
	return TIER[clampi(tier, 0, TIER.size() - 1)]


## A job's main colour (badges, card edges, skill button ring).
static func job_col(job_id: StringName) -> Color:
	match job_id:
		&"ninja":
			return Pal.NINJA
		&"pirate":
			return Pal.PIRATE
	return TEXT_DIM


## A job's hot accent.
static func job_col_b(job_id: StringName) -> Color:
	match job_id:
		&"ninja":
			return Pal.NINJA_B
		&"pirate":
			return Pal.PIRATE_B
	return TEXT


## The prism gradient, cyclic in u (0..1 = one full loop).
static func prism_col(u: float) -> Color:
	var n := PRISM.size()
	var x := fposmod(u, 1.0) * float(n)
	var i := int(x) % n
	var f := x - floorf(x)
	f = f * f * (3.0 - 2.0 * f)
	return PRISM[i].lerp(PRISM[(i + 1) % n], f)


# ============================================== TEXT ===============================================

static func font(heavy: bool) -> Font:
	return G.font_black if heavy else G.font_bold


## Width of one line of text (cached: screens redraw every frame).
static func text_w(s: String, size: int, heavy: bool = true) -> float:
	var key := "%s|%d|%d" % [s, size, int(heavy)]
	if _w_cache.has(key):
		var cached: float = _w_cache[key]
		return cached
	if _w_cache.size() > 800:
		_w_cache.clear()
	var w := font(heavy).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_w_cache[key] = w
	return w


static func line_h(size: int, heavy: bool = true) -> float:
	var f := font(heavy)
	return f.get_ascent(size) + f.get_descent(size)


## Largest size ≤ `size` at which `s` fits in `max_w` (never below `min_size`).
static func fit(s: String, size: int, max_w: float, heavy: bool = true, min_size: int = SMALL) -> int:
	var w := text_w(s, size, heavy)
	if w <= max_w or size <= min_size:
		return size
	var out := maxi(min_size, int(floorf(float(size) * max_w / w)))
	while out > min_size and text_w(s, out, heavy) > max_w:
		out -= 1
	return out


## `s` cut to `max_w` with a trailing "…" (cached). Text that already fits is returned as is.
static func clip(s: String, size: int, max_w: float, heavy: bool = true) -> String:
	if text_w(s, size, heavy) <= max_w:
		return s
	var key := "%s|%d|%d|%d" % [s, size, int(max_w), int(heavy)]
	if _clip_cache.has(key):
		var cached: String = _clip_cache[key]
		return cached
	if _clip_cache.size() > 200:
		_clip_cache.clear()
	var n := s.length()
	var out := "…"
	while n > 0:
		n -= 1
		out = s.substr(0, n).strip_edges(false, true) + "…"
		if text_w(out, size, heavy) <= max_w:
			break
	_clip_cache[key] = out
	return out


## One line of text. `pos.y` is the TOP of the line box; `align` L / C / R is relative to pos.x.
## Returns the text width.
static func txt(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, heavy: bool = true,
		align: int = L, outline: int = 0, outline_col: Color = BG) -> float:
	if s == "" or col.a <= 0.004:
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
		ci.draw_string_outline(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(outline_col.r, outline_col.g, outline_col.b, outline_col.a * col.a))
	ci.draw_string(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w


## One line centred in a rect (both axes).
static func txt_in(ci: CanvasItem, r: Rect2, s: String, size: int, col: Color, heavy: bool = true) -> void:
	txt(ci, Vector2(r.position.x + r.size.x * 0.5, r.position.y + (r.size.y - line_h(size, heavy)) * 0.5), s, size, col, heavy, C)


## One line, shrunk until it fits the rect's width, vertically centred. `align` places it in the rect.
static func txt_fit(ci: CanvasItem, r: Rect2, s: String, size: int, col: Color, heavy: bool = true, align: int = C) -> void:
	var fs := fit(s, size, r.size.x, heavy)
	if text_w(s, fs, heavy) > r.size.x:
		s = clip(s, fs, r.size.x, heavy)
	var x := r.position.x
	if align == C:
		x += r.size.x * 0.5
	elif align == R:
		x += r.size.x
	txt(ci, Vector2(x, r.position.y + (r.size.y - line_h(fs, heavy)) * 0.5), s, fs, col, heavy, align)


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
	for part in s.split("\n"):
		var line := ""
		for word in part.split(" ", false):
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
		max_lines: int = 0, heavy: bool = false, gap: float = 1.3, align: int = L) -> float:
	var lines := wrap_lines(s, size, width, heavy)
	var n := lines.size() if max_lines <= 0 else mini(lines.size(), max_lines)
	var pitch := float(size) * gap
	for i in n:
		var x := pos.x
		if align == C:
			x += width * 0.5
		elif align == R:
			x += width
		txt(ci, Vector2(x, pos.y + pitch * i), lines[i], size, col, heavy, align)
	return pitch * n


static func para_h(s: String, size: int, width: float, max_lines: int = 0, heavy: bool = false, gap: float = 1.3) -> float:
	var n := wrap_lines(s, size, width, heavy).size()
	if max_lines > 0:
		n = mini(n, max_lines)
	return float(size) * gap * n


# ============================================= SHAPES ==============================================
# Kit-level primitives. They use Ink's UV encoding (see Ink.SHADER_BODY): |UV − UVO| = 1 is a crisp
# antialiased edge, UV near UVG is a soft falloff. Everything batches with the rest of Ink.

static func _gcorner(ci: CanvasItem, c: Vector2, rad: float, sx: float, sy: float, c_mid: Color, c_edge: Color) -> void:
	var h := rad + Ink.PAD
	var k := h / rad
	_qp[0] = c
	_qp[1] = Vector2(c.x + sx * h, c.y)
	_qp[2] = Vector2(c.x + sx * h, c.y + sy * h)
	_qp[3] = Vector2(c.x, c.y + sy * h)
	_quv[0] = Vector2(Ink.UVO, Ink.UVO)
	_quv[1] = Vector2(Ink.UVO + k, Ink.UVO)
	_quv[2] = Vector2(Ink.UVO + k, Ink.UVO + k)
	_quv[3] = Vector2(Ink.UVO, Ink.UVO + k)
	_qc[0] = c_mid
	_qc[1] = c_mid
	_qc[2] = c_edge
	_qc[3] = c_edge
	ci.draw_primitive(_qp, _qc, _quv)


## Rounded rectangle with a vertical gradient. `radius` is clamped to half the short side.
static func rrect_grad(ci: CanvasItem, r: Rect2, radius: float, top: Color, bottom: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var rad := minf(radius, minf(r.size.x, r.size.y) * 0.5)
	if rad < 0.75:
		Ink.grad_rect(ci, r, top, bottom)
		return
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	var k := rad / r.size.y
	var ca := top.lerp(bottom, k)
	var cb := top.lerp(bottom, 1.0 - k)
	if r.size.x > rad * 2.0:
		Ink.grad_rect(ci, Rect2(x0 + rad, y0, r.size.x - rad * 2.0, r.size.y), top, bottom)
	if r.size.y > rad * 2.0:
		Ink.grad_rect(ci, Rect2(x0, y0 + rad, rad, r.size.y - rad * 2.0), ca, cb)
		Ink.grad_rect(ci, Rect2(x1 - rad, y0 + rad, rad, r.size.y - rad * 2.0), ca, cb)
	_gcorner(ci, Vector2(x0 + rad, y0 + rad), rad, -1.0, -1.0, ca, top)
	_gcorner(ci, Vector2(x1 - rad, y0 + rad), rad, 1.0, -1.0, ca, top)
	_gcorner(ci, Vector2(x1 - rad, y1 - rad), rad, 1.0, 1.0, cb, bottom)
	_gcorner(ci, Vector2(x0 + rad, y1 - rad), rad, -1.0, 1.0, cb, bottom)


static func _edge_col(s: float, y: float) -> Color:
	if _e_mode == _EDGE_PRISM:
		var c := prism_col(s / _e_len * 2.0 + _e_phase)
		c.a *= _e_alpha
		return c
	return _e_c0.lerp(_e_c1, clampf((y - _e_y0) / _e_h, 0.0, 1.0))


static func _edge_quad(ci: CanvasItem, p0: Vector2, n0: Vector2, c0: Color, p1: Vector2, n1: Vector2, c1: Color) -> void:
	if _e_soft:
		var hw := _e_hw
		var hi := minf(hw, _e_in)
		_qp[0] = p0 + n0 * hw
		_qp[1] = p1 + n1 * hw
		_qp[2] = p1 - n1 * hi
		_qp[3] = p0 - n0 * hi
		_quv[0] = Vector2(Ink.UVG, Ink.UVG - 1.0)
		_quv[1] = _quv[0]
		_quv[2] = Vector2(Ink.UVG, Ink.UVG + 1.0)
		_quv[3] = _quv[2]
	else:
		var o := _e_hw + Ink.PAD
		var k := o / _e_hw
		var oi := minf(o, _e_in)
		_qp[0] = p0 + n0 * o
		_qp[1] = p1 + n1 * o
		_qp[2] = p1 - n1 * oi
		_qp[3] = p0 - n0 * oi
		_quv[0] = Vector2(Ink.UVO, Ink.UVO - k)
		_quv[1] = _quv[0]
		_quv[2] = Vector2(Ink.UVO, Ink.UVO + k)
		_quv[3] = _quv[2]
	_qc[0] = c0
	_qc[1] = c1
	_qc[2] = c1
	_qc[3] = c0
	ci.draw_primitive(_qp, _qc, _quv)


static func _edge_line(ci: CanvasItem, p0: Vector2, p1: Vector2, n: Vector2, s: float) -> float:
	var l := p0.distance_to(p1)
	if l < 0.01:
		return s
	var segs := 1
	_e_in = 9999.0
	if _e_mode == _EDGE_PRISM:
		segs = maxi(1, int(ceilf(l / 34.0)))
	var prev := p0
	var pc := _edge_col(s, p0.y)
	for i in range(1, segs + 1):
		var f := float(i) / float(segs)
		var q := p0.lerp(p1, f)
		var qc := _edge_col(s + l * f, q.y)
		_edge_quad(ci, prev, n, pc, q, n, qc)
		prev = q
		pc = qc
	return s + l


static func _edge_arc(ci: CanvasItem, c: Vector2, rad: float, a0: float, s: float) -> float:
	if rad < 0.5:
		return s
	var segs := clampi(int(rad * 0.45), 4, 10)
	var l := rad * PI * 0.5
	_e_in = rad
	var prev_n := Vector2(cos(a0), sin(a0))
	var prev := c + prev_n * rad
	var pc := _edge_col(s, prev.y)
	for i in range(1, segs + 1):
		var f := float(i) / float(segs)
		var ang := a0 + PI * 0.5 * f
		var n := Vector2(cos(ang), sin(ang))
		var q := c + n * rad
		var qc := _edge_col(s + l * f, q.y)
		_edge_quad(ci, prev, prev_n, pc, q, n, qc)
		prev = q
		prev_n = n
		pc = qc
	return s + l


## Walks the outline of a rounded rect clockwise from the top-left; colours come from _edge_col().
static func _edge(ci: CanvasItem, r: Rect2, radius: float) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0 or _e_hw <= 0.02:
		return
	var rad := clampf(radius, 0.0, minf(r.size.x, r.size.y) * 0.5)
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	_e_y0 = y0
	_e_h = maxf(r.size.y, 0.001)
	_e_len = maxf(2.0 * (r.size.x - 2.0 * rad) + 2.0 * (r.size.y - 2.0 * rad) + TAU * rad, 1.0)
	var s := 0.0
	s = _edge_line(ci, Vector2(x0 + rad, y0), Vector2(x1 - rad, y0), Vector2(0.0, -1.0), s)
	s = _edge_arc(ci, Vector2(x1 - rad, y0 + rad), rad, -PI * 0.5, s)
	s = _edge_line(ci, Vector2(x1, y0 + rad), Vector2(x1, y1 - rad), Vector2(1.0, 0.0), s)
	s = _edge_arc(ci, Vector2(x1 - rad, y1 - rad), rad, 0.0, s)
	s = _edge_line(ci, Vector2(x1 - rad, y1), Vector2(x0 + rad, y1), Vector2(0.0, 1.0), s)
	s = _edge_arc(ci, Vector2(x0 + rad, y1 - rad), rad, PI * 0.5, s)
	s = _edge_line(ci, Vector2(x0, y1 - rad), Vector2(x0, y0 + rad), Vector2(-1.0, 0.0), s)
	_edge_arc(ci, Vector2(x0 + rad, y0 + rad), rad, PI, s)


## Outline of a rounded rect, `w` px wide, centred on the rect's edge, with a vertical gradient.
static func rrect_line_grad(ci: CanvasItem, r: Rect2, radius: float, w: float, top: Color, bottom: Color) -> void:
	_e_mode = _EDGE_GRAD
	_e_c0 = top
	_e_c1 = bottom
	_e_hw = w * 0.5
	_e_soft = false
	_edge(ci, r, radius)


## Animated iridescent outline (prism cards). `soft` = a blurred line of half-width `w` for the glow layer.
static func edge_prism(ci: CanvasItem, r: Rect2, radius: float, w: float, time: float, alpha: float = 1.0, soft: bool = false) -> void:
	_e_mode = _EDGE_PRISM
	_e_phase = time * 0.22
	_e_alpha = alpha
	_e_hw = w if soft else w * 0.5
	_e_soft = soft
	_edge(ci, r, radius)


static func _soft_side(ci: CanvasItem, p0: Vector2, p1: Vector2, off: Vector2) -> void:
	_qp[0] = p0
	_qp[1] = p1
	_qp[2] = p1 + off
	_qp[3] = p0 + off
	_quv[0] = Vector2(Ink.UVG, Ink.UVG)
	_quv[1] = _quv[0]
	_quv[2] = Vector2(Ink.UVG, Ink.UVG + 1.0)
	_quv[3] = _quv[2]
	ci.draw_primitive(_qp, _qc, _quv)


static func _soft_corner(ci: CanvasItem, c: Vector2, r_in: float, r_out: float, a0: float) -> void:
	var segs := clampi(int(maxf(r_in, r_out) * 0.5), 6, 18)
	_quv[0] = Vector2(Ink.UVG, Ink.UVG)
	_quv[1] = _quv[0]
	_quv[2] = Vector2(Ink.UVG, Ink.UVG + 1.0)
	_quv[3] = _quv[2]
	var prev := Vector2(cos(a0), sin(a0))
	for i in range(1, segs + 1):
		var ang := a0 + PI * 0.5 * float(i) / float(segs)
		var n := Vector2(cos(ang), sin(ang))
		_qp[0] = c + prev * r_in
		_qp[1] = c + n * r_in
		_qp[2] = c + n * r_out
		_qp[3] = c + prev * r_out
		ci.draw_primitive(_qp, _qc, _quv)
		prev = n


## Rounded rect whose edge fades out over `blur` px. On a normal node with a dark colour it is a
## drop shadow; on the glow layer with a bright colour it is light. `fill` = false leaves the
## inside empty (a halo around a shape that is drawn elsewhere).
static func soft_rrect(ci: CanvasItem, r: Rect2, radius: float, blur: float, col: Color, fill: bool = true) -> void:
	if col.a <= 0.003 or r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var rad := clampf(radius, 0.0, minf(r.size.x, r.size.y) * 0.5)
	if fill:
		Ink.rrect(ci, r, rad, col)
	if blur <= 0.1:
		return
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	_qc[0] = col
	_qc[1] = col
	_qc[2] = col
	_qc[3] = col
	if r.size.x > rad * 2.0:
		_soft_side(ci, Vector2(x0 + rad, y0), Vector2(x1 - rad, y0), Vector2(0.0, -blur))
		_soft_side(ci, Vector2(x1 - rad, y1), Vector2(x0 + rad, y1), Vector2(0.0, blur))
	if r.size.y > rad * 2.0:
		_soft_side(ci, Vector2(x1, y0 + rad), Vector2(x1, y1 - rad), Vector2(blur, 0.0))
		_soft_side(ci, Vector2(x0, y1 - rad), Vector2(x0, y0 + rad), Vector2(-blur, 0.0))
	_soft_corner(ci, Vector2(x1 - rad, y0 + rad), rad, rad + blur, -PI * 0.5)
	_soft_corner(ci, Vector2(x1 - rad, y1 - rad), rad, rad + blur, 0.0)
	_soft_corner(ci, Vector2(x0 + rad, y1 - rad), rad, rad + blur, PI * 0.5)
	_soft_corner(ci, Vector2(x0 + rad, y0 + rad), rad, rad + blur, PI)


## Soft falloff from the edge of a rounded rect INWARD (inner glow). Keep `blur` ≤ the radius.
static func soft_rrect_in(ci: CanvasItem, r: Rect2, radius: float, blur: float, col: Color) -> void:
	if col.a <= 0.003 or blur <= 0.1 or r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var rad := clampf(radius, 0.0, minf(r.size.x, r.size.y) * 0.5)
	var b := minf(blur, maxf(rad, 1.0))
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	_qc[0] = col
	_qc[1] = col
	_qc[2] = col
	_qc[3] = col
	if r.size.x > rad * 2.0:
		_soft_side(ci, Vector2(x0 + rad, y0), Vector2(x1 - rad, y0), Vector2(0.0, b))
		_soft_side(ci, Vector2(x1 - rad, y1), Vector2(x0 + rad, y1), Vector2(0.0, -b))
	if r.size.y > rad * 2.0:
		_soft_side(ci, Vector2(x1, y0 + rad), Vector2(x1, y1 - rad), Vector2(-b, 0.0))
		_soft_side(ci, Vector2(x0, y1 - rad), Vector2(x0, y0 + rad), Vector2(b, 0.0))
	if rad >= 1.0:
		_soft_corner(ci, Vector2(x1 - rad, y0 + rad), rad, rad - b, -PI * 0.5)
		_soft_corner(ci, Vector2(x1 - rad, y1 - rad), rad, rad - b, 0.0)
		_soft_corner(ci, Vector2(x0 + rad, y1 - rad), rad, rad - b, PI * 0.5)
		_soft_corner(ci, Vector2(x0 + rad, y0 + rad), rad, rad - b, PI)


## Ink.ring with enough segments to stay round at UI sizes (its default is tuned for world effects).
static func _ring(ci: CanvasItem, c: Vector2, radius: float, w: float, col: Color, a0: float = 0.0, a1: float = TAU) -> void:
	Ink.ring(ci, c, radius, w, col, 1.0, a0, a1, clampi(int(ceilf(radius * absf(a1 - a0) / 4.0)), 6, 72))


## Filled regular polygon with rounded, antialiased corners (badge plates).
static func _ngon(ci: CanvasItem, c: Vector2, rx: float, ry: float, n: int, rot: float, col: Color, round_w: float) -> void:
	var ix := maxf(rx - round_w * 0.5, 0.5)
	var iy := maxf(ry - round_w * 0.5, 0.5)
	var prev := c + Vector2(cos(rot) * ix, sin(rot) * iy)
	for i in range(1, n + 1):
		var ang := rot + TAU * float(i) / float(n)
		var q := c + Vector2(cos(ang) * ix, sin(ang) * iy)
		Ink.tri(ci, c, prev, q, col)
		Ink.stroke(ci, prev, q, round_w, col)
		prev = q


# ============================================ SURFACES =============================================

## Wash over the world behind a screen. `size` = the canvas size (ui.size).
static func dim(ci: CanvasItem, size: Vector2, k: float = 1.0) -> void:
	if k <= 0.004:
		return
	Ink.rect(ci, Rect2(Vector2.ZERO, size), a(DIM, k))


## Soft drop shadow under a shape that really floats (a toast, a dragged card). Draw it BEFORE the
## shape. No component draws one by itself.
static func shadow(ci: CanvasItem, r: Rect2, radius: float = R_L, k: float = 1.0) -> void:
	var al := SHADOW_A * k
	if al <= 0.004:
		return
	soft_rrect(ci, Rect2(r.position.x, r.position.y + SHADOW_Y, r.size.x, r.size.y), radius, SHADOW_BLUR, a(SHADE, al), true)


## Light around a shape — a RARE accent (prism, awakening). Draw on the GLOW LAYER.
static func glow(ci: CanvasItem, r: Rect2, radius: float, col: Color, k: float = 1.0, blur: float = GLOW_BLUR) -> void:
	if k <= 0.004:
		return
	soft_rrect(ci, r, radius, blur, a(col, GLOW_A * k), false)
	soft_rrect_in(ci, r, radius, minf(radius, 8.0), a(col, GLOW_A * k))


## Crisp selection ring just outside a shape (a small gap keeps the shape's own border visible).
static func focus(ci: CanvasItem, r: Rect2, radius: float = R_L, col: Color = ACCENT, k: float = 1.0) -> void:
	if k <= 0.004:
		return
	var g := STROKE_L * 0.5 + STROKE_M
	Ink.rrect_line(ci, r.grow(g), radius + g, STROKE_L, a(col, k))


## Blink of a shape (confirm). k 1 → 0.
static func flash(ci: CanvasItem, r: Rect2, radius: float, k: float, col: Color = TEXT) -> void:
	if k <= 0.004:
		return
	Ink.rrect(ci, r, radius, a(col, k))


## Dims a finished block (the cards that were not selected). Draw it AFTER the block.
static func veil(ci: CanvasItem, r: Rect2, radius: float = R_L, k: float = 1.0) -> void:
	if k <= 0.004:
		return
	Ink.rrect(ci, r.grow(1.0), radius + 1.0, a(BG, VEIL_A * k))


## Hairline between two points.
static func divider(ci: CanvasItem, p0: Vector2, p1: Vector2, k: float = 1.0) -> void:
	Ink.seg(ci, p0, p1, STROKE_S, a(LINE, k))


## Panel. kinds: &"surface" (default plate) | &"raised" (one step up: cards, sheets) | &"sunken"
## (inset: text boxes) | &"selected" (accent border) | &"locked" (faint, unavailable).
static func panel(ci: CanvasItem, r: Rect2, kind: StringName = &"surface", radius: float = R_L, alpha: float = 1.0) -> void:
	if alpha <= 0.004:
		return
	var hs := STROKE_S * 0.5
	match kind:
		&"raised":
			Ink.rrect(ci, r, radius, a(RAISED, alpha))
			Ink.rrect_line(ci, r.grow(-hs), radius - hs, STROKE_S, a(LINE_HI, alpha * 0.55))
		&"sunken":
			Ink.rrect(ci, r, radius, a(SUNKEN, alpha))
			Ink.rrect_line(ci, r.grow(-hs), radius - hs, STROKE_S, a(LINE, alpha * 0.7))
		&"selected":
			var hl := STROKE_L * 0.5
			Ink.rrect(ci, r, radius, a(RAISED_HI, alpha))
			Ink.rrect_line(ci, r.grow(-hl), radius - hl, STROKE_L, a(ACCENT, alpha))
		&"locked":
			Ink.rrect(ci, r, radius, a(SURFACE, alpha * 0.45))
			Ink.rrect_line(ci, r.grow(-hs), radius - hs, STROKE_S, a(LINE, alpha * 0.7))
		_:
			Ink.rrect(ci, r, radius, a(SURFACE, alpha))
			Ink.rrect_line(ci, r.grow(-hs), radius - hs, STROKE_S, a(LINE, alpha))


## Plate for things drawn in WORLD colours (the hero, enemy previews). `tint` colours it a little.
static func well(ci: CanvasItem, r: Rect2, tint: Color = TEXT_DIM, alpha: float = 1.0, radius: float = R_M) -> void:
	if alpha <= 0.004:
		return
	Ink.rrect(ci, r, radius, a(WELL.lerp(tint, 0.16), alpha))


## Card frame (augment rows, list entries). `edge` = tier_col(tier) or job_col(id); `sel` 0..1 is
## the selection amount (lifted fill + the focus ring); `prism` swaps the edge for the animated
## iridescent one (pass the screen time); `locked` = faint filler card.
static func card(ci: CanvasItem, r: Rect2, edge: Color, sel: float = 0.0, prism: bool = false, time: float = 0.0,
		locked: bool = false, alpha: float = 1.0) -> void:
	if alpha <= 0.004:
		return
	if locked:
		panel(ci, r, &"locked", R_L, alpha)
		return
	var s := clampf(sel, 0.0, 1.0)
	Ink.rrect(ci, r, R_L, a(RAISED.lerp(RAISED_HI, s), alpha))
	var hm := STROKE_M * 0.5
	if prism:
		edge_prism(ci, r.grow(-hm), R_L - hm, STROKE_M, time, alpha)
	else:
		Ink.rrect_line(ci, r.grow(-hm), R_L - hm, STROKE_M, a(edge, alpha))
	focus(ci, r, R_L, ACCENT, s * alpha)


## Additive pass of card(): only the prism edge shimmers. Draw on the GLOW LAYER.
static func card_glow(ci: CanvasItem, r: Rect2, _edge: Color, _sel: float = 0.0, prism: bool = false, time: float = 0.0,
		alpha: float = 1.0) -> void:
	if alpha <= 0.004 or not prism:
		return
	edge_prism(ci, r, R_L, 7.0, time, 0.3 * alpha, true)


# =========================================== SMALL PARTS ===========================================

static func chip_h(size: int = SMALL) -> float:
	return float(size) + 10.0


static func chip_w(s: String, size: int = SMALL, glyph: String = "") -> float:
	var w := text_w(s, size, true) + 20.0
	if glyph != "":
		w += chip_h(size) - 2.0
	return w


## Chip / tag: a small plate with one short label. kinds: &"tint" (soft plate, coloured text) |
## &"solid" (filled) | &"line" (outline). `glyph` adds a mini badge in front. `pos` = top-left (L),
## top-centre (C) or top-right (R). Returns the width.
static func chip(ci: CanvasItem, pos: Vector2, s: String, col: Color = TEXT_DIM, kind: StringName = &"tint",
		size: int = SMALL, align: int = L, glyph: String = "", alpha: float = 1.0) -> float:
	var w := chip_w(s, size, glyph)
	var h := chip_h(size)
	var x := pos.x
	if align == C:
		x -= w * 0.5
	elif align == R:
		x -= w
	var r := Rect2(x, pos.y, w, h)
	var tc: Color
	match kind:
		&"solid":
			Ink.rrect(ci, r, R_S, a(col, alpha))
			tc = on(col)
		&"line":
			Ink.rrect_line(ci, r.grow(-STROKE_S * 0.5), R_S - STROKE_S * 0.5, STROKE_S, a(col, alpha * 0.75))
			tc = tone(col)
		_:
			Ink.rrect(ci, r, R_S, a(col, alpha * 0.18))
			tc = tone(col)
	var tx := x + 10.0
	if glyph != "":
		var d := h - 6.0
		var gr := Rect2(x + 3.0, pos.y + 3.0, d, d)
		Ink.rrect(ci, gr, R_S - 2.0, a(on(col) if kind == &"solid" else col, alpha))
		txt_in(ci, gr, glyph, SMALL, a(col if kind == &"solid" else on(col), alpha))
		tx += d
	txt(ci, Vector2(tx, pos.y + (h - line_h(size, true)) * 0.5), s, size, a(tc, alpha), true, L)
	return w


## HUD buff chip (≈ 34×22): glyph, stack count from 2 up, remaining time as a line along the bottom.
static func buff_chip(ci: CanvasItem, r: Rect2, glyph: String, stacks: int, frac: float, col: Color, alpha: float = 1.0) -> void:
	var rad := minf(R_S, r.size.y * 0.3)
	Ink.rrect(ci, r.grow(1.5), rad + 1.5, a(BG, 0.85 * alpha))
	Ink.rrect(ci, r, rad, a(shade(col, 0.7), alpha))
	var f := clampf(frac, 0.0, 1.0)
	if f > 0.01:
		Ink.rect(ci, Rect2(r.position.x + 3.0, r.end.y - 4.0, maxf((r.size.x - 6.0) * f, 2.0), 2.0), a(col, alpha))
	var fs := maxi(SMALL, int(r.size.y * 0.8))
	var ty := r.position.y + (r.size.y - line_h(fs, true)) * 0.5 - 1.5
	if stacks > 1:
		txt(ci, Vector2(r.position.x + 5.0, ty), glyph, fs, a(TEXT, alpha), true, L)
		txt(ci, Vector2(r.end.x - 4.0, ty), str(mini(stacks, 99)), fs, a(tone(col, 0.4), alpha), true, R)
	else:
		txt(ci, Vector2(r.position.x + r.size.x * 0.5, ty), glyph, fs, a(TEXT, alpha), true, C)


static func _bar_part(ci: CanvasItem, r: Rect2, f0: float, f1: float, col: Color) -> void:
	if f1 - f0 <= 0.0005:
		return
	var rad := minf(R_S, r.size.y * 0.5)
	var x0 := r.position.x + r.size.x * f0
	var w := maxf(r.size.x * (f1 - f0), minf(rad * 2.0, r.size.x))
	if x0 + w > r.end.x:
		x0 = r.end.x - w
	Ink.rrect(ci, Rect2(x0, r.position.y, w, r.size.y), rad, col)


## Bar: HP, boss HP, any meter. `frac` 0..1 is the fill; `ghost` (≥ 0) is the delayed fraction
## shown behind it after damage; `shield` 0..1 is an overlay measured from the left; `ticks` = the
## number of equal segments (phase marks); `pulse` 0..1 brightens the fill (low HP breathing).
## It carries its own backing, so it reads on the world as well as on a panel.
static func bar(ci: CanvasItem, r: Rect2, frac: float, col: Color, ghost: float = -1.0, shield: float = 0.0,
		ticks: int = 0, pulse: float = 0.0, alpha: float = 1.0) -> void:
	if alpha <= 0.004:
		return
	var h := r.size.y
	var rad := minf(R_S, h * 0.5)
	var f := clampf(frac, 0.0, 1.0)
	Ink.rrect(ci, r.grow(2.0), rad + 2.0, a(BG, 0.88 * alpha))
	Ink.rrect(ci, r, rad, a(TRACK, alpha))
	if ghost > f:
		_bar_part(ci, r, 0.0, clampf(ghost, 0.0, 1.0), a(TEXT, 0.9 * alpha))
	if f > 0.0005:
		_bar_part(ci, r, 0.0, f, a(lit(col, 0.5 * pulse), alpha))
	if shield > 0.0005:
		var sh := maxf(roundf(h * 0.3), 3.0)
		_bar_part(ci, Rect2(r.position.x, r.position.y, r.size.x, sh), 0.0, clampf(shield, 0.0, 1.0), a(SHIELD, alpha))
	if ticks > 1:
		for i in range(1, ticks):
			var x := r.position.x + r.size.x * float(i) / float(ticks)
			Ink.rect(ci, Rect2(x - 1.0, r.position.y, 2.0, h), a(BG, 0.9 * alpha))


## Segmented progress (stage waves): `n` segments in a row; the first `done` are full, the next one
## is filled to `cur_frac` and breathes with `pulse` (0..1), the rest are empty.
static func seg_bar(ci: CanvasItem, r: Rect2, n: int, done: int, cur_frac: float, col: Color, pulse: float = 0.0, alpha: float = 1.0) -> void:
	if n <= 0 or alpha <= 0.004:
		return
	var gap := 4.0
	var w := (r.size.x - gap * float(n - 1)) / float(n)
	var h := r.size.y
	var rad := minf(R_S, h * 0.5)
	for i in n:
		var sr := Rect2(r.position.x + (w + gap) * float(i), r.position.y, w, h)
		Ink.rrect(ci, sr.grow(1.5), rad + 1.5, a(BG, 0.88 * alpha))
		Ink.rrect(ci, sr, rad, a(TRACK, alpha))
		if i < done:
			Ink.rrect(ci, sr, rad, a(col, alpha))
		elif i == done:
			_bar_part(ci, sr, 0.0, clampf(cur_frac, 0.0, 1.0), a(lit(col, 0.45 * pulse), alpha))


## A row of round pips (waves, tiers, charges). `filled` are solid, `cur` (index, −1 = none) is the
## current one: a ring with a dot that breathes with `pulse` 0..1. `pos` = left / centre / right of
## the row at its vertical centre. Returns the width.
static func pips(ci: CanvasItem, pos: Vector2, n: int, filled: int, col: Color, d: float = 10.0, gap: float = 6.0,
		align: int = L, cur: int = -1, pulse: float = 0.0, alpha: float = 1.0) -> float:
	if n <= 0:
		return 0.0
	var w := d * float(n) + gap * float(n - 1)
	var x := pos.x
	if align == C:
		x -= w * 0.5
	elif align == R:
		x -= w
	for i in n:
		var c := Vector2(x + d * 0.5 + (d + gap) * float(i), pos.y)
		Ink.disc(ci, c, d * 0.5 + 1.5, a(BG, 0.88 * alpha))
		if i < filled:
			Ink.disc(ci, c, d * 0.5, a(col, alpha))
		else:
			Ink.disc(ci, c, d * 0.5, a(TRACK, alpha))
			if i == cur:
				Ink.ring(ci, c, d * 0.5 - 1.0, 2.0, a(col, alpha))
				Ink.disc(ci, c, d * (0.14 + 0.1 * pulse), a(col, alpha))
	return w


static func _plate(ci: CanvasItem, r: Rect2, shape: StringName, col: Color, inset: float) -> void:
	var c := r.get_center()
	var hx := r.size.x * 0.5 - inset
	var hy := r.size.y * 0.5 - inset
	if hx <= 0.5 or hy <= 0.5:
		return
	match shape:
		&"circle":
			Ink.ellipse(ci, c, hx, hy, col)
		&"diamond":
			_ngon(ci, c, hx * 1.06, hy * 1.06, 4, 0.0, col, minf(hx, hy) * 0.22)
		&"hex":
			_ngon(ci, c, hx * 1.04, hy * 1.04, 6, -PI * 0.5, col, minf(hx, hy) * 0.2)
		_:
			var rad := clampf(r.size.y * 0.2, 3.0, R_M) - inset
			Ink.rrect(ci, Rect2(c.x - hx, c.y - hy, hx * 2.0, hy * 2.0), maxf(rad, 1.0), col)


static func _glyph_size(h: float, glyph: String) -> int:
	if glyph.length() <= 1:
		return maxi(int(h * 0.56), mini(SMALL, int(h * 0.74)))
	return maxi(int(h * 0.4), mini(SMALL, int(h * 0.5)))


## Glyph badge: one heavy Hangul syllable on a flat shaped plate — job badge (&"square"), round-type
## badge (&"circle"), stat icon (&"hex"), prism icon (&"diamond"). modes: &"fill" (solid plate in
## `col`) | &"line" (`col` outline and glyph: current / next) | &"off" (empty, faint).
static func badge(ci: CanvasItem, r: Rect2, glyph: String, col: Color, shape: StringName = &"square",
		mode: StringName = &"fill", alpha: float = 1.0) -> void:
	if alpha <= 0.004:
		return
	var gc: Color
	match mode:
		&"line":
			_plate(ci, r, shape, a(col, alpha), 0.0)
			_plate(ci, r, shape, a(SURFACE, alpha), maxf(STROKE_M, r.size.y * 0.045))
			gc = tone(col, 0.15)
		&"off":
			_plate(ci, r, shape, a(TRACK, alpha), 0.0)
			gc = TEXT_FAINT
		_:
			_plate(ci, r, shape, a(col, alpha), 0.0)
			gc = on(col)
	if glyph != "":
		txt_in(ci, r, glyph, _glyph_size(r.size.y, glyph), a(gc, alpha))


## Prism icon: a diamond badge whose four edges run through the prism gradient.
static func badge_prism(ci: CanvasItem, r: Rect2, glyph: String, time: float, alpha: float = 1.0) -> void:
	if alpha <= 0.004:
		return
	var c := r.get_center()
	var w := maxf(STROKE_L, r.size.y * 0.055)
	var ex := r.size.x * 0.5 * 1.04 - w * 0.5
	var ey := r.size.y * 0.5 * 1.04 - w * 0.5
	_ngon(ci, c, ex, ey, 4, 0.0, a(SURFACE, alpha), w)
	var prev := c + Vector2(ex, 0.0)
	for i in range(1, 5):
		var ang := PI * 0.5 * float(i)
		var q := c + Vector2(cos(ang) * ex, sin(ang) * ey)
		Ink.stroke(ci, prev, q, w, a(prism_col(time * 0.22 + float(i) * 0.25), alpha))
		prev = q
	if glyph != "":
		txt_in(ci, r, glyph, _glyph_size(r.size.y * 0.84, glyph), a(TEXT, alpha))


## Progress ring, clockwise from 12 o'clock. `frac` 0..1.
static func progress_ring(ci: CanvasItem, c: Vector2, radius: float, w: float, frac: float, col: Color,
		alpha: float = 1.0, track: bool = true) -> void:
	if alpha <= 0.004:
		return
	if track:
		_ring(ci, c, radius, w, a(TRACK, alpha))
	var f := clampf(frac, 0.0, 1.0)
	if f <= 0.001:
		return
	var a0 := -PI * 0.5
	var a1 := a0 + TAU * f
	_ring(ci, c, radius, w, a(col, alpha), a0, a1)
	Ink.disc(ci, c + Vector2(cos(a0), sin(a0)) * radius, w * 0.5, a(col, alpha))
	Ink.disc(ci, c + Vector2(cos(a1), sin(a1)) * radius, w * 0.5, a(col, alpha))


## Switch. `k` = 0 (off) … 1 (on), animated by the caller (or use the Toggle class).
static func toggle(ci: CanvasItem, r: Rect2, k: float, enabled: bool = true, alpha: float = 1.0) -> void:
	var al := alpha * (1.0 if enabled else 0.4)
	var h := r.size.y
	var e := clampf(k, 0.0, 1.0)
	Ink.rrect(ci, r, h * 0.5, a(TRACK.lerp(ACCENT, e), al))
	var kr := h * 0.5 - 5.0
	var kc := Vector2(lerpf(r.position.x + h * 0.5, r.end.x - h * 0.5, e), r.position.y + h * 0.5)
	Ink.disc(ci, kc, kr, a(TEXT_DIM.lerp(TEXT_ON_ACCENT, e), al))


## Segmented control (2–4 choices). `pos_f` = the animated selected index (0 … n−1).
static func segmented(ci: CanvasItem, r: Rect2, labels: PackedStringArray, pos_f: float, enabled: bool = true, alpha: float = 1.0) -> void:
	var n := labels.size()
	if n <= 0:
		return
	var al := alpha * (1.0 if enabled else 0.4)
	var h := r.size.y
	var rad := minf(R_M, h * 0.5)
	var hs := STROKE_S * 0.5
	Ink.rrect(ci, r, rad, a(SUNKEN, al))
	Ink.rrect_line(ci, r.grow(-hs), rad - hs, STROKE_S, a(LINE, al))
	var pad := 4.0
	var sw := (r.size.x - pad * 2.0) / float(n)
	var tx := r.position.x + pad + sw * clampf(pos_f, 0.0, float(n - 1))
	Ink.rrect(ci, Rect2(tx, r.position.y + pad, sw, h - pad * 2.0), maxf(rad - pad, 2.0), a(TEXT, al))
	var sel_col := on(TEXT)
	for i in n:
		var near := clampf(1.0 - absf(pos_f - float(i)), 0.0, 1.0)
		var sr := Rect2(r.position.x + pad + sw * float(i), r.position.y, sw, h)
		txt_fit(ci, sr.grow_individual(-8.0, 0.0, -8.0, 0.0), labels[i], LABEL, a(TEXT_DIM.lerp(sel_col, near), al), true)


## Move stick. `k` 0 = the faint idle ghost, 1 = held.
static func stick(ci: CanvasItem, base_c: Vector2, knob_c: Vector2, base_r: float, knob_r: float, k: float) -> void:
	var m := lerpf(0.45, 1.0, clampf(k, 0.0, 1.0))
	Ink.disc(ci, base_c, base_r, a(BG, 0.55 * m))
	_ring(ci, base_c, base_r - STROKE_M * 0.5 - 3.0, STROKE_M, a(TEXT, 0.7 * m))
	Ink.disc(ci, knob_c, knob_r, a(TEXT, 0.95 * m))


static func _round_label(ci: CanvasItem, c: Vector2, radius: float, label: String, col: Color) -> void:
	var n := label.length()
	if n <= 3:
		var fs := fit(label, maxi(SMALL, int(radius * 0.46)), radius * 1.5, true)
		txt(ci, Vector2(c.x, c.y - line_h(fs, true) * 0.5), label, fs, col, true, C)
		return
	var cut := n / 2
	var fs2 := maxi(SMALL, int(radius * 0.38))
	var lh := float(fs2) * 1.08
	var top := label.substr(0, cut)
	var bot := label.substr(cut)
	fs2 = mini(fit(top, fs2, radius * 1.5, true), fit(bot, fs2, radius * 1.5, true))
	txt(ci, Vector2(c.x, c.y - lh - (line_h(fs2, true) - lh) * 0.5), top, fs2, col, true, C)
	txt(ci, Vector2(c.x, c.y - (line_h(fs2, true) - lh) * 0.5), bot, fs2, col, true, C)


## Face of a round touch-pad button: a flat translucent disc with a thin ring. All state is passed
## in (the RoundBtn class animates it):
##   press 0..1   pressed amount (shrinks to ROUND_PRESS, the disc turns solid, the ring thickens)
##   cd 0..1      remaining cooldown fraction (0 = ready): sweep + clockwise progress on the ring
##   secs         seconds left, shown in the middle while cd > 0 (it replaces a text label)
## `icon_id` (see icon()) wins over `label`; `col` = ring colour (TEXT, or the job colour).
static func round_btn(ci: CanvasItem, c: Vector2, radius: float, icon_id: StringName, label: String, col: Color,
		press: float = 0.0, cd: float = 0.0, secs: float = 0.0, alpha: float = 1.0) -> void:
	if alpha <= 0.004:
		return
	var p := clampf(press, 0.0, 1.0)
	var rr := radius * lerpf(1.0, ROUND_PRESS, p)
	var cool := clampf(cd, 0.0, 1.0)
	var w := maxf(STROKE_M, rr * 0.055) * (1.0 + 0.6 * p)
	var busy := cool > 0.002
	Ink.disc(ci, c, rr, a(BG.lerp(col, 0.32 * p), lerpf(0.82, 1.0, p) * alpha))
	var ring_r := rr - w * 0.5 - 3.0             # inset: the disc's own edge stays the outline
	if busy:
		var a0 := -PI * 0.5 + TAU * (1.0 - cool)
		Ink.sector(ci, c, ring_r - w * 0.5, a0, -PI * 0.5 + TAU, a(TEXT, 0.1 * alpha))
		_ring(ci, c, ring_r, w, a(col, 0.22 * alpha))
		_ring(ci, c, ring_r, w, a(col, alpha), -PI * 0.5, a0)
	else:
		_ring(ci, c, ring_r, w, a(col, alpha))
	var face := a(TEXT, alpha * (0.22 if busy else 1.0))
	if icon_id != &"":
		icon(ci, icon_id, c, rr * 0.96, face)
	elif label != "" and not (busy and secs > 0.0):
		_round_label(ci, c, rr, label, face)
	if busy and secs > 0.0:
		var st := str(int(ceilf(secs))) if secs >= 1.0 else "%.1f" % secs
		var fs := maxi(SMALL, int(rr * 0.62))
		txt(ci, Vector2(c.x, c.y - line_h(fs, true) * 0.5), st, fs, a(TEXT, alpha), true, C, maxi(4, int(rr * 0.1)), BG)


## The "ready" ring of a round button flying outward: `pulse` 1 → 0. Crisp, on the normal layer
## (the HUD sits on a bright world where additive light would not show).
static func round_btn_pulse(ci: CanvasItem, c: Vector2, radius: float, col: Color, pulse: float, alpha: float = 1.0) -> void:
	if pulse <= 0.01 or alpha <= 0.004:
		return
	var e := 1.0 - pulse
	var rr := radius * (1.0 + 0.3 * (1.0 - (1.0 - e) * (1.0 - e)))
	_ring(ci, c, rr, maxf(1.5, radius * 0.09 * pulse), a(col, pulse * alpha))


## Optional additive pass of round_btn() for dark worlds: a short bloom with the ready pulse.
## Draw on the GLOW LAYER.
static func round_btn_glow(ci: CanvasItem, c: Vector2, radius: float, col: Color, _press: float = 0.0, pulse: float = 0.0, alpha: float = 1.0) -> void:
	if alpha <= 0.004 or pulse <= 0.01:
		return
	Ink.glow(ci, c, radius * 1.5, a(col, 0.3 * pulse * alpha))


# ============================================== ICONS ==============================================
# c = centre, s = the icon's box size (strokes scale with it). One colour each.

static func icon(ci: CanvasItem, id: StringName, c: Vector2, s: float, col: Color) -> void:
	match id:
		&"attack":
			icon_attack(ci, c, s, col)
		&"dash":
			icon_dash(ci, c, s, col)
		&"skill":
			icon_skill(ci, c, s, col)
		&"sub":
			icon_sub(ci, c, s, col)
		&"pause":
			icon_pause(ci, c, s, col)
		&"reroll":
			icon_reroll(ci, c, s, col)
		&"check":
			icon_check(ci, c, s, col)
		&"lock":
			icon_lock(ci, c, s, col)
		&"arrow":
			icon_arrow(ci, c, s, col)
		&"close":
			icon_close(ci, c, s, col)


## 공격: a blade with its guard.
static func icon_attack(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var p0 := c + Vector2(-0.36, 0.36) * s
	var tip := c + Vector2(0.4, -0.4) * s
	var g := p0.lerp(tip, 0.27)
	Ink.taper(ci, g, tip, s * 0.21, s * 0.05, col)
	Ink.stroke(ci, p0, g, s * 0.11, col)
	var n := (tip - p0).normalized().orthogonal() * s * 0.23
	Ink.stroke(ci, g - n, g + n, s * 0.1, col)


## 회피: a double chevron.
static func icon_dash(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	for i in 2:
		var o := c + Vector2((float(i) - 0.5) * s * 0.4 - s * 0.01, 0.0)
		Ink.limb(ci, o + Vector2(-0.15, -0.33) * s, o + Vector2(0.17, 0.0) * s, o + Vector2(-0.15, 0.33) * s, s * 0.13, col)


## 스킬: a four-point spark.
static func icon_skill(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	Ink.taper(ci, c, c + Vector2(0.0, -0.48) * s, s * 0.26, 0.6, col)
	Ink.taper(ci, c, c + Vector2(0.0, 0.48) * s, s * 0.26, 0.6, col)
	Ink.taper(ci, c, c + Vector2(-0.4, 0.0) * s, s * 0.26, 0.6, col)
	Ink.taper(ci, c, c + Vector2(0.4, 0.0) * s, s * 0.26, 0.6, col)
	Ink.disc(ci, c + Vector2(0.31, -0.33) * s, s * 0.06, col)
	Ink.disc(ci, c + Vector2(-0.3, 0.32) * s, s * 0.045, col)


## 부 스킬: a diamond with a core.
static func icon_sub(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var w := s * 0.11
	var t := c + Vector2(0.0, -0.4) * s
	var r := c + Vector2(0.4, 0.0) * s
	var b := c + Vector2(0.0, 0.4) * s
	var l := c + Vector2(-0.4, 0.0) * s
	Ink.stroke(ci, t, r, w, col)
	Ink.stroke(ci, r, b, w, col)
	Ink.stroke(ci, b, l, w, col)
	Ink.stroke(ci, l, t, w, col)
	Ink.disc(ci, c, s * 0.13, col)


## 일시정지: two bars.
static func icon_pause(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	for i in 2:
		var x := c.x + (float(i) - 0.5) * s * 0.42
		Ink.rrect(ci, Rect2(x - s * 0.105, c.y - s * 0.32, s * 0.21, s * 0.64), s * 0.07, col)


## 다시 뽑기: a circular arrow.
static func icon_reroll(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var rad := s * 0.31
	var w := s * 0.11
	var a0 := deg_to_rad(-20.0)
	var a1 := deg_to_rad(258.0)
	Ink.ring(ci, c, rad, w, col, 1.0, a0, a1, 22)
	Ink.disc(ci, c + Vector2(cos(a0), sin(a0)) * rad, w * 0.5, col)
	var e := c + Vector2(cos(a1), sin(a1)) * rad
	var tg := Vector2(-sin(a1), cos(a1))
	var out := Vector2(cos(a1), sin(a1))
	var tip := e + tg * s * 0.14
	Ink.stroke(ci, tip, tip - tg * s * 0.24 + out * s * 0.2, w, col)
	Ink.stroke(ci, tip, tip - tg * s * 0.24 - out * s * 0.2, w, col)


## 확정: a check mark.
static func icon_check(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	Ink.limb(ci, c + Vector2(-0.31, 0.02) * s, c + Vector2(-0.09, 0.25) * s, c + Vector2(0.33, -0.23) * s, s * 0.13, col)


## 잠김: a padlock.
static func icon_lock(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var w := s * 0.09
	var sc := c + Vector2(0.0, -0.1) * s
	Ink.ring(ci, sc, s * 0.17, w, col, 1.0, PI, TAU, 12)
	Ink.seg(ci, sc + Vector2(-0.17, -0.01) * s, sc + Vector2(-0.17, 0.12) * s, w, col)
	Ink.seg(ci, sc + Vector2(0.17, -0.01) * s, sc + Vector2(0.17, 0.12) * s, w, col)
	Ink.rrect(ci, Rect2(c.x - s * 0.28, c.y - s * 0.03, s * 0.56, s * 0.42), s * 0.1, col)
	Ink.disc(ci, c + Vector2(0.0, 0.15) * s, s * 0.06, a(shade(col, 0.8), col.a))
	Ink.seg(ci, c + Vector2(0.0, 0.15) * s, c + Vector2(0.0, 0.27) * s, s * 0.05, a(shade(col, 0.8), col.a))


## 화살표: an arrow pointing along `dir` (a unit vector).
static func icon_arrow(ci: CanvasItem, c: Vector2, s: float, col: Color, dir: Vector2 = Vector2.RIGHT) -> void:
	var n := dir.orthogonal()
	var tip := c + dir * s * 0.34
	Ink.stroke(ci, c - dir * s * 0.34, tip, s * 0.12, col)
	Ink.limb(ci, tip - dir * s * 0.26 + n * s * 0.26, tip, tip - dir * s * 0.26 - n * s * 0.26, s * 0.12, col)


## 닫기: a cross.
static func icon_close(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var k := s * 0.28
	Ink.stroke(ci, c + Vector2(-k, -k), c + Vector2(k, k), s * 0.13, col)
	Ink.stroke(ci, c + Vector2(k, -k), c + Vector2(-k, k), s * 0.13, col)


# ========================================= HERO / ENEMIES ==========================================

## THE one place where screens draw the hero: the idle loop in a job's look. `feet` = the ground
## point, `sc` 1 = in-game size (≈ 103 px tall), `flip` faces left, `awakened` forces the job's
## awakened look, `sub_job` adds that job's legacy accessory. `halo` puts a flat round WELL plate
## behind the figure so its world-coloured skin reads on any UI surface (use portrait() for a
## framed one). Sets the draw transform and resets it to identity. Today: Rig.draw +
## job.draw_back / draw_front — the art pass swaps the hero's skin HERE.
static func figure(ci: CanvasItem, job: Job, feet: Vector2, sc: float, time: float, flip: bool = false,
		awakened: bool = false, sub_job: Job = null, halo: bool = true) -> void:
	if job == null:
		return
	var was := job.awakened
	if awakened:
		job.awakened = true
	job.idle_pose(G.player, _pose, time)
	Rig.solve(_pose, _joints, 1.0)
	if halo:
		Ink.disc(ci, feet + Vector2(0.0, -Rig.BODY_H * 0.5 * sc), Rig.BODY_H * 0.68 * sc, WELL)
	Ink.ellipse(ci, feet, 26.0 * sc, 7.0 * sc, a(SHADE, 0.16))
	ci.draw_set_transform(feet, 0.0, Vector2(-sc if flip else sc, sc))
	job.draw_back(ci, _joints)
	Rig.draw(ci, _joints, FIG_BODY, FIG_OUTLINE)
	job.draw_front(ci, _joints)
	if sub_job != null:
		sub_job.draw_accessory(ci, _joints)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	job.awakened = was


## Additive aura for figure() — a rare accent for the awakening: the job colours breathing around
## the hero. Not awakened = nothing. Draw on the GLOW LAYER.
static func figure_glow(ci: CanvasItem, job: Job, feet: Vector2, sc: float, time: float, awakened: bool = false) -> void:
	if job == null or not awakened:
		return
	var c := feet + Vector2(0.0, -Rig.BODY_H * 0.5 * sc)
	var breath := 0.5 + 0.5 * sin(time * 2.6)
	Ink.glow(ci, c, Rig.BODY_H * (1.05 + 0.08 * breath) * sc, a(Pal.AWAKEN, 0.22 + 0.08 * breath), 1.15)
	Ink.glow(ci, c, Rig.BODY_H * 0.8 * sc, a(job_col_b(job.id), 0.2), 1.2)


## A framed hero: a well() tinted in the job colour with the figure fitted inside `r`.
static func portrait(ci: CanvasItem, r: Rect2, job: Job, time: float, awakened: bool = false, sub_job: Job = null, alpha: float = 1.0) -> void:
	if alpha <= 0.004:
		return
	var tint := job_col(job.id) if job != null else TEXT_DIM
	well(ci, r, tint, alpha, R_M)
	if job == null or alpha < 0.5:
		return
	var sc := minf((r.size.y - 14.0) / (Rig.BODY_H + 14.0), (r.size.x - 8.0) / 84.0)
	figure(ci, job, Vector2(r.position.x + r.size.x * 0.5 - 5.0 * sc, r.end.y - 9.0), sc, time, false, awakened, sub_job, false)


## A LIVE enemy drawing for cards and banners ("새로운 적"): creates EnemyDB.make_preview(kind),
## parents it to `parent`, puts its feet at `feet` (parent space) and scales it so its body is
## about `fit_h` px tall. The caller must call queue_redraw() on it every frame and queue_free()
## it when the card leaves. Returns null while that enemy's script does not exist. Enemies draw
## in WORLD colours: put a well() under it.
static func enemy_preview(parent: Node, kind: StringName, feet: Vector2, fit_h: float) -> Enemy:
	var e := EnemyDB.make_preview(kind)
	if e == null:
		return null
	parent.add_child(e)
	e.position = feet
	var h := maxf(e.body_h * e.draw_scale, 24.0)
	var s := clampf(fit_h / h, 0.3, 2.5)
	e.scale = Vector2(s, s)
	if e.use_rig:
		Rig.solve(e.pose, e.j, e.rig_scale)
	e.queue_redraw()
	return e


## An additive child for `host`: everything `draw_fn` draws on it ADDS light on top of the host's
## own drawing. Call queue_redraw() on the returned node whenever the host redraws.
static func make_glow_layer(host: Node, draw_fn: Callable) -> Control:
	var g := Control.new()
	g.name = "Glow"
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.material = Ink.add_mat()
	g.draw.connect(draw_fn)
	host.add_child(g)
	return g


# ========================================= WIDGET CLASSES ==========================================

## Rectangular button: a flat plate. A screen owns a few, lays out `rect`, calls tick(dt) /
## draw(ci) / draw_glow(glow_ci) and routes touches (UiScreen does all of that for `buttons`).
##   kinds   &"primary" (the one main action: accent plate) | &"secondary" (neutral plate) |
##           &"ghost" (outline only) | &"danger" (destructive)
##   states  idle · pressed (down: shrinks to PRESS_SCALE, plate one step darker / lighter) ·
##           released (a quick pop + blink) · disabled (enabled = false) · armed (two_tap: the first
##           tap arms it for ARM_TIME and shows `armed_label` on a hot plate; the second tap fires)
##   hold    0..1 fill for hold-to-confirm buttons (the screen drives it)
class Btn:
	var id: StringName = &""
	var rect: Rect2 = Rect2()
	var label: String = ""
	var sub: String = ""               # small second line
	var kind: StringName = &"secondary"
	var icon: StringName = &""         # UiKit.icon id drawn before the label
	var text_size: int = UiKit.H3
	var enabled: bool = true
	var shown: bool = true
	var down: bool = false
	var two_tap: bool = false
	var armed_label: String = "한 번 더 누르면 실행"
	var armed_t: float = 0.0
	var hold: float = 0.0
	var alpha: float = 1.0
	var offset: Vector2 = Vector2.ZERO
	var press_k: float = 0.0           # animated 0..1
	var flash_k: float = 0.0           # release pop / blink 1 → 0
	var shake_k: float = 0.0           # denied shake 1 → 0
	var age: float = 0.0

	func _init(p_id: StringName = &"", p_label: String = "", p_kind: StringName = &"secondary") -> void:
		id = p_id
		label = p_label
		kind = p_kind

	func armed() -> bool:
		return armed_t > 0.0

	## Touch target: the drawn rect grown to at least MIN_HIT in both directions.
	func hit_rect() -> Rect2:
		var r := rect
		var gx := maxf(0.0, (UiKit.MIN_HIT - r.size.x) * 0.5) + 4.0
		var gy := maxf(0.0, (UiKit.MIN_HIT - r.size.y) * 0.5) + 4.0
		return r.grow_individual(gx, gy, gx, gy)

	## True when `p` is on the button (enabled or not — the screen decides what a disabled tap does).
	func hit(p: Vector2) -> bool:
		return shown and alpha > 0.5 and hit_rect().has_point(p - offset)

	func press() -> void:
		down = true

	## Finger up. Returns true when the action should FIRE. A two_tap button arms on the first
	## release (returns false, armed() becomes true) and fires on the second.
	func release(inside: bool) -> bool:
		down = false
		if not inside or not enabled:
			return false
		flash_k = 1.0
		if two_tap and armed_t <= 0.0:
			armed_t = UiKit.ARM_TIME
			return false
		armed_t = 0.0
		return true

	## A tap that is not allowed: the button shakes.
	func deny() -> void:
		shake_k = 1.0

	func tick(dt: float) -> void:
		age += dt
		press_k = move_toward(press_k, 1.0 if (down and enabled) else 0.0, dt / UiKit.DUR_PRESS)
		flash_k = maxf(0.0, flash_k - dt / 0.2)
		shake_k = maxf(0.0, shake_k - dt / 0.3)
		if armed_t > 0.0:
			armed_t = maxf(0.0, armed_t - dt)

	## The drawn plate: shaken when denied, scaled down while pressed, a small overshoot on release.
	func _face() -> Rect2:
		var o := offset + Vector2(sin(shake_k * 22.0) * 6.0 * shake_k, 0.0)
		var s := (1.0 - UiKit.PRESS_SCALE) * press_k - 0.014 * sin(PI * (1.0 - flash_k)) * flash_k
		var gx := rect.size.x * s * 0.5
		var gy := rect.size.y * s * 0.5
		return Rect2(rect.position + o, rect.size).grow_individual(-gx, -gy, -gx, -gy)

	func draw(ci: CanvasItem) -> void:
		if not shown or alpha <= 0.004:
			return
		var al := alpha
		var f := _face()
		var rad := minf(UiKit.R_M, f.size.y * 0.5)
		var is_armed := armed_t > 0.0
		var p := press_k
		var fill := Color(0, 0, 0, 0)
		var line := Color(0, 0, 0, 0)
		var tc: Color
		var bright := false
		if not enabled:
			fill = UiKit.a(UiKit.SURFACE, 0.6)
			line = UiKit.a(UiKit.LINE, 0.6)
			tc = UiKit.TEXT_FAINT
		elif is_armed:
			var hot := UiKit.DANGER if kind == &"danger" else UiKit.ACCENT
			fill = hot.lerp(UiKit.shade(hot, 0.22), p)
			tc = UiKit.on(hot)
			bright = true
		else:
			match kind:
				&"primary":
					fill = UiKit.ACCENT.lerp(UiKit.ACCENT_LO, p)
					tc = UiKit.TEXT_ON_ACCENT
					bright = true
				&"danger":
					fill = UiKit.RAISED.lerp(UiKit.RAISED_HI, p)
					line = UiKit.a(UiKit.DANGER, 0.75)
					tc = UiKit.tone(UiKit.DANGER, 0.12)
				&"ghost":
					fill = UiKit.a(UiKit.RAISED, p)
					line = UiKit.LINE_HI
					tc = UiKit.TEXT_DIM.lerp(UiKit.TEXT, p)
				_:
					fill = UiKit.RAISED.lerp(UiKit.RAISED_HI, p)
					line = UiKit.a(UiKit.LINE_HI, 0.7)
					tc = UiKit.TEXT
		if fill.a > 0.004:
			Ink.rrect(ci, f, rad, UiKit.a(fill, al))
		if line.a > 0.004:
			var hs := UiKit.STROKE_S * 0.5
			Ink.rrect_line(ci, f.grow(-hs), rad - hs, UiKit.STROKE_S, UiKit.a(line, al))
		if hold > 0.003 and enabled:
			var hw := clampf(f.size.x * hold, rad * 2.0, f.size.x)
			Ink.rrect(ci, Rect2(f.position.x, f.position.y, hw, f.size.y), rad, UiKit.a(tc, 0.2 * al))
		_draw_label(ci, f, tc, al, is_armed)
		if is_armed:
			var bw := (f.size.x - rad * 2.0) * clampf(armed_t / UiKit.ARM_TIME, 0.0, 1.0)
			if bw > 1.0:
				Ink.rect(ci, Rect2(f.position.x + f.size.x * 0.5 - bw * 0.5, f.end.y - 8.0, bw, 3.0), UiKit.a(tc, 0.85 * al))
		if flash_k > 0.004 and enabled:
			Ink.rrect(ci, f, rad, UiKit.a(Color.WHITE if bright else UiKit.TEXT, (0.4 if bright else 0.16) * flash_k * al))

	func _draw_label(ci: CanvasItem, f: Rect2, tc: Color, al: float, is_armed: bool) -> void:
		var second := armed_label if is_armed else sub
		var pad := UiKit.SP4
		var iw := 0.0
		var isz := float(text_size) * 1.05
		if icon != &"":
			iw = isz + (UiKit.SP2 if label != "" else 0.0)
		var fs := UiKit.fit(label, text_size, f.size.x - pad * 2.0 - iw, true)
		var lw := UiKit.text_w(label, fs, true) if label != "" else 0.0
		var lh := UiKit.line_h(fs, true)
		var x := f.position.x + (f.size.x - lw - iw) * 0.5
		var y := f.position.y + (f.size.y - lh) * 0.5
		if second != "":
			var sfs := UiKit.fit(second, UiKit.SMALL, f.size.x - pad * 2.0, false)
			var block := float(fs) * 1.02 + float(sfs) * 1.2
			y = f.position.y + (f.size.y - block) * 0.5 - (lh - float(fs)) * 0.5
			UiKit.txt(ci, Vector2(f.position.x + f.size.x * 0.5, y + float(fs) * 1.02 + (lh - float(fs)) * 0.5), second, sfs,
				UiKit.a(tc, al * 0.8), false, UiKit.C)
		if icon != &"":
			UiKit.icon(ci, icon, Vector2(x + isz * 0.5, f.position.y + f.size.y * 0.5 if second == "" else y + lh * 0.5), isz, UiKit.a(tc, al))
		if label != "":
			UiKit.txt(ci, Vector2(x + iw, y), label, fs, UiKit.a(tc, al), true, UiKit.L)

	## Additive pass — the one rare accent: a short light when the PRIMARY action is confirmed.
	func draw_glow(ci: CanvasItem) -> void:
		if not shown or not enabled or kind != &"primary" or flash_k <= 0.004 or alpha <= 0.004:
			return
		var f := _face()
		UiKit.glow(ci, f, minf(UiKit.R_M, f.size.y * 0.5), UiKit.ACCENT, alpha * flash_k * 0.7)


## Round touch-pad button with its animation: press shrink + fill, cooldown sweep with the seconds
## left, a ring pulse when it becomes ready, a shake when pressed too early, a stamp-in when it appears.
class RoundBtn:
	var id: StringName = &""           # Pad action
	var center: Vector2 = Vector2.ZERO
	var radius: float = 50.0
	var icon: StringName = &""
	var label: String = ""
	var col: Color = UiKit.TEXT        # ring colour (job colour on skill buttons)
	var shown: bool = true
	var down: bool = false
	var cd_left: float = 0.0
	var cd_total: float = 0.0
	var press_k: float = 0.0
	var pulse_k: float = 0.0           # ready pulse 1 → 0
	var shake_k: float = 0.0           # denied shake 1 → 0
	var appear_k: float = 1.0          # 0 hidden … 1 shown
	var _was_cooling: bool = false

	func _init(p_id: StringName = &"", p_icon: StringName = &"", p_label: String = "") -> void:
		id = p_id
		icon = p_icon
		label = p_label

	func set_cd(left: float, total: float) -> void:
		cd_left = maxf(left, 0.0)
		cd_total = maxf(total, 0.0)

	func cooling() -> bool:
		return cd_left > 0.0 and cd_total > 0.0

	## Touch target: the drawn circle + `pad` px.
	func hit(p: Vector2, pad: float = 10.0) -> bool:
		return shown and p.distance_squared_to(center) <= (radius + pad) * (radius + pad)

	func press() -> void:
		down = true

	func release() -> void:
		down = false

	## Pressed while it cannot be used: shake.
	func deny() -> void:
		shake_k = 1.0

	## Show / hide. `stamp` = pop in from 1.6× when it appears (a new skill).
	func set_shown(on_now: bool, stamp: bool = true) -> void:
		if on_now and not shown:
			appear_k = 0.0 if stamp else 1.0
		shown = on_now
		if not on_now:
			down = false

	## Returns true ONCE, on the tick the cooldown ends (play `ui_ready` + a light haptic then).
	func tick(dt: float) -> bool:
		press_k = move_toward(press_k, 1.0 if down else 0.0, dt / UiKit.DUR_PRESS)
		pulse_k = maxf(0.0, pulse_k - dt / 0.28)
		shake_k = maxf(0.0, shake_k - dt / 0.26)
		appear_k = move_toward(appear_k, 1.0 if shown else 0.0, dt / (0.14 if shown else 0.1))
		var now := cooling()
		var became_ready := _was_cooling and not now and shown
		_was_cooling = now
		if became_ready:
			pulse_k = 1.0
		return became_ready

	func _c() -> Vector2:
		return center + Vector2(sin(shake_k * 20.0) * 5.0 * shake_k, 0.0)

	func _r() -> float:
		var e := 1.0 - appear_k
		return radius * (1.0 + 0.6 * e * e) if shown else radius * appear_k

	func draw(ci: CanvasItem) -> void:
		if appear_k <= 0.01:
			return
		var frac := clampf(cd_left / cd_total, 0.0, 1.0) if cooling() else 0.0
		var al := minf(appear_k * 1.4, 1.0)
		UiKit.round_btn(ci, _c(), _r(), icon, label, col, press_k, frac, cd_left, al)
		UiKit.round_btn_pulse(ci, _c(), _r(), col, pulse_k, al)

	func draw_glow(ci: CanvasItem) -> void:
		if appear_k <= 0.01:
			return
		UiKit.round_btn_glow(ci, _c(), _r(), col, press_k, pulse_k, appear_k)


## Switch with its animation. `row` (optional) makes a whole settings row tappable.
class Toggle:
	var id: StringName = &""
	var rect: Rect2 = Rect2(0.0, 0.0, UiKit.TOGGLE_W, UiKit.TOGGLE_H)
	var row: Rect2 = Rect2()
	var on: bool = false
	var enabled: bool = true
	var alpha: float = 1.0
	var k: float = 0.0

	func _init(p_id: StringName = &"", p_on: bool = false) -> void:
		id = p_id
		on = p_on
		k = 1.0 if p_on else 0.0

	func set_on(v: bool, snap: bool = false) -> void:
		on = v
		if snap:
			k = 1.0 if v else 0.0

	func hit(p: Vector2) -> bool:
		if not enabled:
			return false
		if row.size.x > 0.0:
			return row.has_point(p)
		var gx := maxf(0.0, (UiKit.MIN_HIT - rect.size.x) * 0.5) + 4.0
		var gy := maxf(0.0, (UiKit.MIN_HIT - rect.size.y) * 0.5) + 4.0
		return rect.grow_individual(gx, gy, gx, gy).has_point(p)

	## Flip it; returns the new value.
	func flip() -> bool:
		on = not on
		return on

	func tick(dt: float) -> void:
		k = move_toward(k, 1.0 if on else 0.0, dt / 0.14)

	func draw(ci: CanvasItem) -> void:
		var e := k * k * (3.0 - 2.0 * k)
		UiKit.toggle(ci, rect, e, enabled, alpha)


## Segmented control with its sliding thumb (버튼 크기 작게 / 보통 / 크게).
class Segmented:
	var id: StringName = &""
	var rect: Rect2 = Rect2()
	var labels: PackedStringArray = PackedStringArray()
	var index: int = 0
	var enabled: bool = true
	var alpha: float = 1.0
	var pos_f: float = 0.0

	func _init(p_id: StringName = &"", p_labels: PackedStringArray = PackedStringArray(), p_index: int = 0) -> void:
		id = p_id
		labels = p_labels
		index = p_index
		pos_f = float(p_index)

	## Which choice is under `p` (−1 = none). The touch target is at least MIN_HIT tall.
	func index_at(p: Vector2) -> int:
		if not enabled or labels.is_empty():
			return -1
		var gy := maxf(0.0, (UiKit.MIN_HIT - rect.size.y) * 0.5)
		if not rect.grow_individual(4.0, gy, 4.0, gy).has_point(p):
			return -1
		return clampi(int((p.x - rect.position.x) / (rect.size.x / float(labels.size()))), 0, labels.size() - 1)

	func pick(i: int, snap: bool = false) -> void:
		index = clampi(i, 0, maxi(labels.size() - 1, 0))
		if snap:
			pos_f = float(index)

	func tick(dt: float) -> void:
		pos_f = Mx.damp(pos_f, float(index), 26.0, dt)
		if absf(pos_f - float(index)) < 0.004:
			pos_f = float(index)

	func draw(ci: CanvasItem) -> void:
		UiKit.segmented(ci, rect, labels, pos_f, enabled, alpha)
