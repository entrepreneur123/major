extends RefCounted
## 기사 — his three drawings (helmet, sword, shield) and nothing else. All static: the job, its cards,
## the sub-job copy and the effects draw the same shield.
##
## Every shape is authored once as a smooth outline in its own small space and placed on a basis of two
## axes, so nothing here allocates per frame. White, two greys and the job's steel blue; one ink line.
##
## THE SHIELD TELLS HIS TRAIT. Ready to stop a hit: its face is solid steel blue with a white mark.
## Used up: the face is white and fills again from the point up, in the pale blue.

const LINE := 2.8

# --- the helmet: x = forward, y = up, px from the centre of the head (radius 11) ---------------------------
## A plain round helmet that closes over the head, a little pointed at the front and low at the nape.
static var HELM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-13.6, -8.6), Vector2(-13.8, 1.0), Vector2(-11.0, 9.0), Vector2(-3.6, 14.2), Vector2(5.0, 13.6),
	Vector2(11.6, 8.4), Vector2(14.8, 0.8), Vector2(13.4, -6.4), Vector2(7.4, -11.2), Vector2(-1.0, -11.8),
	Vector2(-8.4, -10.4),
]), 3)
## The slit he looks through, and the edge of the visor that runs down from it.
static var SLIT_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(1.2, 2.2), Vector2(6.8, 2.7), Vector2(12.6, 1.5),
]), 3)
static var VISOR_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-1.6, 6.6), Vector2(-3.2, 1.0), Vector2(-2.2, -5.4), Vector2(1.6, -10.6),
]), 3)
## With a face of his own (Skins) the visor is UP: the same helmet cut open in front, brow and cheek one edge, and the
## visor turned up over the brow with its slit in it.
static var OPEN_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-13.6, -8.6), Vector2(-13.8, 1.0), Vector2(-11.0, 9.0), Vector2(-3.6, 14.2), Vector2(5.0, 13.6),
	Vector2(10.8, 9.9), Vector2(12.4, 7.4), Vector2(11.2, 5.8), Vector2(6.4, 5.6), Vector2(0.4, 5.3), Vector2(-4.8, 3.2), Vector2(-6.6, -2.4),
	Vector2(-5.6, -10.6), Vector2(-9.4, -10.9),
]), 3)
static var RAISED_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-3.4, 9.0), Vector2(-2.0, 14.8), Vector2(2.6, 18.4), Vector2(8.6, 18.0), Vector2(13.6, 14.0), Vector2(16.2, 8.0),
	Vector2(12.6, 6.2), Vector2(7.2, 8.2), Vector2(1.6, 7.8),
]), 3)
static var RAISED_SLIT: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(4.0, 15.2), Vector2(8.2, 13.9), Vector2(11.6, 10.8),
]), 3)
## The knob on top (before the awakening) and the crest the plume grows from (after it).
static var KNOB_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-4.2, 12.6), Vector2(-4.4, 18.0), Vector2(-0.6, 21.6), Vector2(4.0, 19.0), Vector2(4.6, 12.8),
]), 3)
## The plume (awakened): one hand-drawn tuft that stays rooted in the crest. Two drawings of the same
## outline, hanging and blown back; `wind` moves between them (0 = he stands .. 1 = he runs).
static var PLUME_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(4.2, 12.6), Vector2(4.6, 19.6), Vector2(-1.4, 26.6), Vector2(-11.6, 28.6), Vector2(-21.6, 24.0),
	Vector2(-28.2, 14.4), Vector2(-30.2, 3.0), Vector2(-23.0, 9.6), Vector2(-15.0, 15.0), Vector2(-7.6, 16.2),
	Vector2(-4.6, 12.0),
]), 3)
static var PLUME_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(4.2, 12.6), Vector2(3.4, 18.6), Vector2(-3.6, 24.2), Vector2(-14.6, 25.6), Vector2(-26.4, 23.4),
	Vector2(-36.4, 20.4), Vector2(-45.0, 22.6), Vector2(-36.0, 13.6), Vector2(-24.4, 12.6), Vector2(-12.4, 14.4),
	Vector2(-5.0, 11.4),
]), 3)

# --- the shield: x = across, y = down, px from its middle ---------------------------------------------------
static var SHIELD_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.6, -12.6), Vector2(-5.6, -13.8), Vector2(0.0, -15.8), Vector2(5.6, -13.8), Vector2(11.6, -12.6),
	Vector2(12.8, -3.6), Vector2(10.4, 6.0), Vector2(5.4, 13.2), Vector2(0.0, 17.4), Vector2(-5.4, 13.2),
	Vector2(-10.4, 6.0), Vector2(-12.8, -3.6),
]), 3)
const SH_TOP := -15.8
const SH_BOT := 17.4
## Its mark: a plain cross, drawn by hand (neither bar is straight). Awakened: a line inside the rim too.
static var CROSS_V: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(0.3, -10.4), Vector2(-0.3, -3.0), Vector2(0.2, 4.0), Vector2(0.0, 11.0),
]), 3)
static var CROSS_H: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-7.6, -3.6), Vector2(-2.6, -2.7), Vector2(2.6, -2.7), Vector2(7.6, -3.6),
]), 3)

# --- the sword: x = along the blade from the fist, y = across ------------------------------------------------
const BLADE := 43.0
const BLADE_AWAKE := 52.0
## Unit blade: x 0 .. 1 is its length, y in px.
static var BLADE_U: PackedVector2Array = PackedVector2Array([
	Vector2(0.10, -3.1), Vector2(0.45, -3.3), Vector2(0.80, -3.0), Vector2(0.90, -2.2), Vector2(1.0, 0.0),
	Vector2(0.90, 2.2), Vector2(0.80, 3.0), Vector2(0.45, 3.3), Vector2(0.10, 3.1),
])

static var _clip: PackedVector2Array = PackedVector2Array()
static var _plume: PackedVector2Array = PackedVector2Array()


static func helmet(ci: CanvasItem, j: Rig.Joints, awake: bool, wind: float, open: bool = false) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := j.p[Rig.J_HEAD]
	if awake:
		var n := PLUME_A.size()
		if _plume.size() != n:
			_plume.resize(n)
		for i in n:
			_plume[i] = PLUME_A[i].lerp(PLUME_B[i], wind)
		Ink.form(ci, _plume, c, fw, up, Pal.KNIGHT, Pal.DARK, LINE * j.s, Vector2(-8.0, 20.0))
	else:
		Ink.form(ci, KNOB_U, c, fw, up, Pal.KNIGHT, Pal.DARK, LINE * j.s, Vector2(0.4, 15.0))
	var steel := Pal.KNIGHT_B if awake else Pal.LIGHT
	if open:
		Ink.form(ci, OPEN_U, c, fw, up, steel, Pal.DARK, 3.2 * j.s, Vector2(-7.6, 6.6))
		Ink.form(ci, RAISED_U, c, fw, up, steel, Pal.DARK, LINE * j.s, Vector2(4.4, 12.6))
		Ink.line_form(ci, RAISED_SLIT, c, fw, up, 3.2 * j.s, Pal.DARK, 3.2 * j.s)
		return
	Ink.form(ci, HELM_U, c, fw, up, steel, Pal.DARK, 3.2 * j.s)
	Ink.line_form(ci, VISOR_U, c, fw, up, 2.0 * j.s, Pal.MID, 2.0 * j.s)
	Ink.line_form(ci, SLIT_U, c, fw, up, 3.6 * j.s, Pal.DARK, 3.6 * j.s)


## A straight sword in the front fist (its swing is drawn by the cut's own crescent, never twice). `hot`:
## his next hit is the harder one, the blade is steel blue.
static func sword(ci: CanvasItem, j: Rig.Joints, awake: bool, hot: bool) -> void:
	var h := j.hand(true)
	var d := j.weapon_dir(true)
	var n := Vector2(-d.y, d.x)
	var s := j.s
	var length := (BLADE_AWAKE if awake else BLADE) * s
	Ink.stroke(ci, h - d * 6.0 * s, h, 4.0 * s, Pal.DARK)
	Ink.disc(ci, h - d * 7.0 * s, 2.9 * s, Pal.KNIGHT if awake else Pal.DARK)
	var wide := n * s * (1.24 if awake else 1.0)
	Ink.form(ci, BLADE_U, h, d * length, wide, Pal.KNIGHT if hot else Pal.LIGHT, Pal.DARK, 2.4 * s, Vector2(0.45, 0.0), 1)
	if not hot:
		Ink.stroke(ci, h + d * length * 0.2, h + d * length * 0.66, 1.5 * s, Pal.KNIGHT if awake else Pal.MID)
	# the guard: one bent bar across, its ends toward the blade
	var g := h + d * 3.4 * s
	Ink.bow(ci, g - n * 8.0 * s + d * 2.4 * s, g - d * 1.6 * s, g + n * 8.0 * s + d * 2.4 * s, 3.6 * s, Pal.DARK)


## Shield with its middle at `c`; `down` is the unit vector its point hangs along, `kx` squeezes it across
## (turned a little away), `ks` its size. `fill` 1 = ready, below 1 = how far it has filled again.
static func shield(ci: CanvasItem, c: Vector2, down: Vector2, kx: float, ks: float, fill: float, awake: bool, lw: float = LINE) -> void:
	var by := down * ks
	var bx := Vector2(down.y, -down.x) * ks * kx
	var full := fill >= 1.0
	Ink.form(ci, SHIELD_U, c, bx, by, Pal.KNIGHT if full else Pal.LIGHT, Pal.DARK, 0.0)
	if not full and fill > 0.02:
		# the part filled so far: the same outline with everything above the level pressed down to it
		var n := SHIELD_U.size()
		if _clip.size() != n:
			_clip.resize(n)
		var level := lerpf(SH_BOT, SH_TOP, fill)
		for i in n:
			_clip[i] = Vector2(SHIELD_U[i].x, maxf(SHIELD_U[i].y, level))
		Ink.form(ci, _clip, c, bx, by, Pal.KNIGHT_B, Pal.DARK, 0.0, Vector2(0.0, lerpf(SH_BOT, level, 0.6)))
	var mark := Pal.LIGHT if full else Pal.MID
	var mw := (3.4 if full else 2.4) * ks
	Ink.line_form(ci, CROSS_V, c, bx, by, mw, mark, mw)
	Ink.line_form(ci, CROSS_H, c, bx, by, mw, mark, mw)
	if awake:
		Ink.form(ci, SHIELD_U, c, bx * 0.8, by * 0.8, Color(0, 0, 0, 0), mark, 1.7 * ks)
	Ink.form(ci, SHIELD_U, c, bx, by, Color(0, 0, 0, 0), Pal.DARK, lw)
