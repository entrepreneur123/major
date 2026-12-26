extends RefCounted
## 마술사 — his drawings: the top hat, the playing card with its four suits, and what comes out of the hat
## (a small bird, a huge rabbit, paper streamers). All static: the job, its cards, the sub-job copy and the
## effects draw the same ones.
##
## Every shape is authored once as a smooth outline in its own small space and placed on a basis of two axes,
## so nothing here allocates per frame. White, black, the job's plum; one ink line.
##
## THE FAN TELLS HIS TRAIT: its front card is the next one to fly. Two small suits on a card = it counts
## double, four = it has all four effects.

const LINE := 2.8

# what is on a card
const SPADE := 0
const CLUB := 1
const DIAMOND := 2
const HEART := 3
const FOUR := 4
const FOUR_ARE: Array[int] = [SPADE, HEART, DIAMOND, CLUB]
const BACK := 5                      # face down: no effect
const NONE := 9                      # a card behind others: nothing on it is seen

# --- the hat: x = forward, y = up along it, (0, 0) = the middle of its brim's lower edge ------------------------
static var BRIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-19.6, 4.2), Vector2(-13.0, 0.6), Vector2(-1.0, -1.0), Vector2(11.6, 0.2), Vector2(19.4, 3.0), Vector2(20.4, 5.6),
	Vector2(12.4, 4.6), Vector2(0.0, 3.8), Vector2(-12.6, 5.4), Vector2(-20.0, 7.0),
]), 3)
static var CROWN_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.0, 2.6), Vector2(-11.2, 11.0), Vector2(-12.4, 17.4), Vector2(-13.6, 22.0), Vector2(-6.4, 23.7), Vector2(3.6, 23.9),
	Vector2(12.6, 22.6), Vector2(12.0, 16.6), Vector2(11.0, 10.4), Vector2(10.8, 2.6), Vector2(0.0, 1.0),
]), 3)
static var BAND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.3, 5.4), Vector2(-5.4, 4.5), Vector2(0.4, 4.2), Vector2(6.0, 4.4), Vector2(11.1, 5.2), Vector2(11.6, 11.6),
	Vector2(5.8, 10.7), Vector2(0.0, 10.5), Vector2(-5.8, 10.9), Vector2(-11.7, 12.0),
]), 3)
## Awakened: much taller, and the top of it leans back.
static var TALL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.2, 2.6), Vector2(-11.0, 14.0), Vector2(-12.6, 23.8), Vector2(-17.6, 34.4), Vector2(-10.8, 37.9), Vector2(-1.0, 38.3),
	Vector2(8.6, 35.8), Vector2(10.6, 24.6), Vector2(11.4, 14.0), Vector2(11.0, 2.6), Vector2(0.0, 1.0),
]), 3)
static var TALL_BAND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.3, 5.6), Vector2(-5.4, 4.7), Vector2(0.4, 4.4), Vector2(6.0, 4.6), Vector2(11.2, 5.4), Vector2(11.4, 16.2),
	Vector2(5.8, 14.8), Vector2(0.0, 14.5), Vector2(-5.8, 15.0), Vector2(-11.4, 16.4),
]), 3)
## Its mouth, seen when he holds it upside down.
static var MOUTH_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.8, 2.6), Vector2(-6.6, -1.2), Vector2(0.4, -2.2), Vector2(7.0, -1.4), Vector2(11.8, 2.0), Vector2(7.4, 5.4),
	Vector2(0.0, 6.4), Vector2(-7.2, 5.8),
]), 3)
const SEAT := 7.4                    # where the brim sits above the middle of his head
const TILT := -0.13                  # ... a little crooked
const HAT_TOP := 23.7
const TALL_TOP := 37.7

# --- the card: x = across, y = down, px from its middle ----------------------------------------------------------
static var CARD_U: PackedVector2Array = _card()
const CARD_H := 10.8                 # half its height
## The suits, half a card high at 1.
static var SPADE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, -1.0), Vector2(0.3, -0.62), Vector2(0.74, -0.2), Vector2(0.88, 0.22), Vector2(0.62, 0.52), Vector2(0.2, 0.44),
	Vector2(0.2, 0.66), Vector2(0.4, 0.96), Vector2(0.0, 0.94), Vector2(-0.4, 0.98), Vector2(-0.2, 0.66), Vector2(-0.2, 0.44),
	Vector2(-0.64, 0.52), Vector2(-0.88, 0.2), Vector2(-0.72, -0.22), Vector2(-0.28, -0.64),
]), 3)
static var CLUB_U: PackedVector2Array = _club(13)
static var CLUB_BIG: PackedVector2Array = _club(30)      # for the burst: at that size a leaf of 13 points shows its corners
static var DIAMOND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, -1.02), Vector2(0.1, -0.9), Vector2(0.36, -0.46), Vector2(0.7, -0.06), Vector2(0.7, 0.06), Vector2(0.36, 0.46), Vector2(0.09, 0.9), Vector2(0.0, 1.0),
	Vector2(-0.1, 0.9), Vector2(-0.37, 0.45), Vector2(-0.7, 0.06), Vector2(-0.7, -0.06), Vector2(-0.35, -0.47), Vector2(-0.09, -0.9),
]), 2)
static var HEART_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, -0.46), Vector2(0.2, -0.78), Vector2(0.56, -0.86), Vector2(0.9, -0.56), Vector2(0.88, -0.1), Vector2(0.52, 0.42), Vector2(0.08, 0.92), Vector2(-0.04, 0.92),
	Vector2(-0.52, 0.4), Vector2(-0.88, -0.12), Vector2(-0.9, -0.58), Vector2(-0.55, -0.88), Vector2(-0.19, -0.78),
]), 3)

# --- the bird: x = the way it flies, y = down --------------------------------------------------------------------
static var BIRD_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(17.6, -2.6), Vector2(12.4, -6.6), Vector2(7.0, -6.2), Vector2(2.4, -2.6), Vector2(-6.0, -1.4), Vector2(-15.8, -4.6), Vector2(-17.0, 0.6),
	Vector2(-9.0, 4.2), Vector2(-1.0, 6.6), Vector2(7.2, 4.8), Vector2(11.6, 0.8),
]), 3)
static var WING_UP: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(5.2, -0.8), Vector2(4.4, -9.4), Vector2(-1.4, -18.6), Vector2(-9.4, -22.6), Vector2(-8.6, -14.0), Vector2(-6.4, -6.4), Vector2(-3.4, 1.0),
]), 3)
static var WING_DOWN: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(5.2, -0.8), Vector2(3.8, 6.4), Vector2(-2.6, 13.0), Vector2(-11.0, 15.4), Vector2(-9.6, 8.6), Vector2(-7.0, 2.6), Vector2(-3.4, -1.4),
]), 3)

# --- the rabbit: x = the way it looks, y = down, (0, 0) = the ground under it -------------------------------------
## Sitting: a big round back, the head low in front, two long ears; everything in one go of the pen.
static var RAB_BODY: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-52.0, -6.0), Vector2(-58.0, -34.0), Vector2(-46.0, -66.0), Vector2(-18.0, -84.0), Vector2(12.0, -82.0), Vector2(34.0, -62.0),
	Vector2(42.0, -34.0), Vector2(46.0, -8.0), Vector2(30.0, -0.5), Vector2(-2.0, 1.0), Vector2(-34.0, 0.0),
]), 4)
static var RAB_HEAD: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(10.0, -96.0), Vector2(16.0, -116.0), Vector2(36.0, -124.0), Vector2(56.0, -114.0), Vector2(68.0, -94.0), Vector2(66.0, -78.0),
	Vector2(48.0, -68.0), Vector2(26.0, -70.0), Vector2(12.0, -80.0),
]), 4)
static var EAR_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(20.0, -112.0), Vector2(6.0, -138.0), Vector2(0.0, -168.0), Vector2(8.0, -184.0), Vector2(22.0, -172.0), Vector2(34.0, -144.0), Vector2(38.0, -116.0),
]), 4)
static var EAR_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(34.0, -114.0), Vector2(32.0, -142.0), Vector2(38.0, -170.0), Vector2(50.0, -182.0), Vector2(60.0, -168.0), Vector2(58.0, -140.0), Vector2(50.0, -112.0),
]), 4)
static var RAB_TAIL: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-52.0, -30.0), Vector2(-64.0, -40.0), Vector2(-78.0, -34.0), Vector2(-80.0, -18.0), Vector2(-68.0, -8.0), Vector2(-54.0, -12.0),
]), 4)
static var RAB_LEG: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-38.0, -14.0), Vector2(-40.0, -36.0), Vector2(-24.0, -50.0), Vector2(-6.0, -44.0), Vector2(0.0, -26.0),
]), 4)

static var _hat: PackedVector2Array = PackedVector2Array()
static var _wing: PackedVector2Array = PackedVector2Array()
const RIB_N := 41
static var _rib: PackedVector2Array = PackedVector2Array()
static var _ear: PackedVector2Array = PackedVector2Array()


## Three round leaves (not quite the same size) on a stem.
static func _club(n: int) -> PackedVector2Array:
	var raw := PackedVector2Array([Vector2(0.17, 0.42), Vector2(0.2, 0.7), Vector2(0.4, 0.97), Vector2(0.0, 0.94), Vector2(-0.4, 0.98), Vector2(-0.2, 0.7), Vector2(-0.17, 0.42)])
	var out := Ink.closed_curve(raw, 4)
	out = out.slice(0, out.size() - 4)
	for leaf: Array in [[Vector2(-0.49, 0.13), 0.45, 0.62, 5.05], [Vector2(0.0, -0.52), 0.47, 2.45, 6.98], [Vector2(0.5, 0.12), 0.44, 4.38, 8.8]]:
		var c: Vector2 = leaf[0]
		var a0: float = leaf[2]
		var a1: float = leaf[3]
		for i in n:
			var a := lerpf(a0, a1, float(i) / float(n - 1))
			out.append(c + Vector2(cos(a), sin(a)) * float(leaf[1]))
	return out


## A card: straight sides that give a hair, round corners.
static func _card() -> PackedVector2Array:
	var raw := PackedVector2Array([Vector2(-7.7, -8.4), Vector2(-7.1, -10.2), Vector2(-5.4, -10.8), Vector2(0.0, -11.0), Vector2(5.4, -10.8), Vector2(7.2, -10.1),
		Vector2(7.7, -8.3), Vector2(7.9, 0.0), Vector2(7.6, 8.4), Vector2(7.0, 10.2), Vector2(5.3, 10.8), Vector2(0.0, 10.9), Vector2(-5.4, 10.8), Vector2(-7.2, 10.1),
		Vector2(-7.7, 8.4), Vector2(-7.8, 0.0)])
	return Ink.closed_curve(raw, 2)


# --- the hat ------------------------------------------------------------------------------------------------------------

## The hat with the middle of its brim at `o`; `up` = the unit vector its crown points along. `sway` bends its
## upper part, `sq` presses it (+ taller, - flatter).
static func hat(ci: CanvasItem, o: Vector2, up: Vector2, s: float, awake: bool, sway: float = 0.0, sq: float = 0.0) -> void:
	var fw := Vector2(-up.y, up.x) * s * (1.0 - sq * 0.4)
	var uv := up * s * (1.0 + sq)
	var top := TALL_TOP if awake else HAT_TOP
	Ink.form(ci, _bend(TALL_U if awake else CROWN_U, sway, top), o, fw, uv, Pal.DARK, Pal.DARK, 1.6 * s, Vector2(sway * top * 0.2, top * 0.5), 1)
	Ink.form(ci, _bend(TALL_BAND_U if awake else BAND_U, sway, top), o, fw, uv, Pal.MAGIC, Pal.MAGIC, 0.8 * s, Vector2(0.0, 9.0 if awake else 8.0), 1)
	Ink.form(ci, BRIM_U, o, fw, uv, Pal.DARK, Pal.DARK, 1.6 * s, Vector2(0.0, 2.6))
	var open := clampf(up.y * 1.5 - 0.2, 0.0, 1.0)
	if open > 0.05:                  # upside down: we look into it
		Ink.form(ci, MOUTH_U, o, fw, uv * open, Pal.MAGIC_B, Pal.DARK, 2.2 * s, Vector2(0.0, 2.2))


static func _bend(src: PackedVector2Array, sway: float, top: float) -> PackedVector2Array:
	var n := src.size()
	if _hat.size() != n:
		_hat.resize(n)
	for i in n:
		var q := src[i]
		var k := maxf(q.y - 6.0, 0.0) / (top - 6.0)
		_hat[i] = Vector2(q.x + sway * top * k * k, q.y)
	return _hat


# --- the cards ------------------------------------------------------------------------------------------------------------

## One suit, its middle at `c`; `up` = its unit vector up, `r` = half its height.
static func suit(ci: CanvasItem, face: int, c: Vector2, up: Vector2, r: float, col: Color = Color(0, 0, 0, 0)) -> void:
	var by := -up * r
	var bx := Vector2(-up.y, up.x) * r
	if col.a <= 0.0:
		col = suit_col(face)
	Ink.form(ci, outline(face), c, bx, by, col, col, 0.5, Vector2(0.0, 0.1) if face <= CLUB else Vector2.ZERO)


## ... only its line.
static func suit_line(ci: CanvasItem, face: int, c: Vector2, up: Vector2, r: float, col: Color, w: float) -> void:
	Ink.form(ci, CLUB_BIG if face == CLUB else outline(face), c, Vector2(-up.y, up.x) * r, -up * r, Color(0, 0, 0, 0), col, w)


static func suit_col(face: int) -> Color:
	return Pal.DARK if face == SPADE or face == CLUB else Pal.MAGIC


static func outline(face: int) -> PackedVector2Array:
	match face:
		SPADE: return SPADE_U
		CLUB: return CLUB_U
		DIAMOND: return DIAMOND_U
	return HEART_U


## A card with its middle at `c`; `up` = the unit vector of its upper end. `twice`: two suits, it counts double;
## `tinted`: it will be thrown twice.
static func card(ci: CanvasItem, c: Vector2, up: Vector2, s: float, face: int, twice: bool = false, tinted: bool = false, lw: float = 2.4) -> void:
	var by := -up * s
	var bx := Vector2(-up.y, up.x) * s
	if face == BACK:
		Ink.form(ci, CARD_U, c, bx, by, Pal.MAGIC, Pal.DARK, lw)
		Ink.form(ci, CARD_U, c, bx * 0.66, by * 0.74, Color(0, 0, 0, 0), Pal.LIGHT, 1.1 * s)
		return
	Ink.form(ci, CARD_U, c, bx, by, Pal.MAGIC_B if tinted else Pal.LIGHT, Pal.DARK, lw)
	if face == NONE:
		return
	if face == FOUR:
		for f in 4:
			var q := Vector2(-3.3 if f % 2 == 0 else 3.3, -4.6 if f < 2 else 4.6)
			suit(ci, FOUR_ARE[f], c + bx * q.x + by * q.y, up, 3.3 * s)
	elif twice:
		suit(ci, face, c - bx * 2.5 - by * 4.5, up, 4.2 * s)
		suit(ci, face, c + bx * 2.5 + by * 4.5, up, 4.2 * s)
	else:
		suit(ci, face, c, up, 6.8 * s)


## His hand of cards at `h`, spread round the unit vector `d`. `open` 1 = spread, 0 = one packet. The front
## one shows `face`.
static func fan(ci: CanvasItem, h: Vector2, d: Vector2, s: float, n: int, open: float, face: int, twice: bool, tinted: bool) -> void:
	var step := (0.40 if n <= 3 else 0.26) * open
	for i in n:
		var v := d.rotated((float(n - 1) * 0.5 - float(i)) * step)
		var front := i == n - 1
		card(ci, h + v * ((CARD_H + 1.0) * s), v, s, face if front else NONE, twice and front, tinted and front, 2.2 * s)


# --- the bird ---------------------------------------------------------------------------------------------------------------

## A small white bird at `c`; `d` = the unit vector it flies along, `flap` -1 (wings down) .. 1 (up).
static func bird(ci: CanvasItem, c: Vector2, d: Vector2, s: float, flap: float) -> void:
	var bx := d * s
	var by := Vector2(-d.y, d.x) * s * (1.0 if d.x >= 0.0 else -1.0)     # never on its back
	var n := WING_UP.size()
	if _wing.size() != n:
		_wing.resize(n)
	var k := flap * 0.5 + 0.5
	for i in n:
		_wing[i] = WING_DOWN[i].lerp(WING_UP[i], k)
	Ink.form(ci, _wing, c + bx * 3.5 - by * 1.5, bx, by, Pal.LIGHT, Pal.DARK, 2.0 * s, Vector2(-1.0, -2.0 + 4.0 * (1.0 - k)))
	Ink.form(ci, BIRD_U, c, bx, by, Pal.LIGHT, Pal.DARK, 2.2 * s, Vector2(0.0, 0.0))
	Ink.form(ci, _wing, c - bx * 1.0, bx, by, Pal.LIGHT, Pal.DARK, 2.0 * s, Vector2(-1.0, -2.0 + 4.0 * (1.0 - k)))
	Ink.taper(ci, c + bx * 17.0 - by * 3.6, c + bx * 22.0 - by * 1.6, 3.2 * s, 1.2 * s, Pal.DARK)
	Ink.disc(ci, c + bx * 12.2 - by * 3.0, 1.35 * s, Pal.DARK)


# --- the rabbit --------------------------------------------------------------------------------------------------------------

## A huge simple rabbit standing on `o`, looking to `side` (+-1). `sq` presses it (- flat, + tall), `ears` lays
## the ears back (-1 .. 1), `roll` turns the whole of it.
static func rabbit(ci: CanvasItem, o: Vector2, side: float, s: float, sq: float, ears: float, roll: float = 0.0) -> void:
	var bx := Vector2(side * s * (1.0 - sq * 0.55), 0.0).rotated(roll)
	var by := Vector2(0.0, s * (1.0 + sq)).rotated(roll)
	var lw := maxf(4.2 * s, 2.4)
	_ears(ci, EAR_B, o, bx, by, ears * 0.8, lw)
	Ink.form(ci, RAB_TAIL, o, bx, by, Pal.LIGHT, Pal.DARK, lw, Vector2(-66.0, -22.0))
	Ink.form(ci, RAB_BODY, o, bx, by, Pal.LIGHT, Pal.DARK, lw, Vector2(-6.0, -40.0))
	Ink.line_form(ci, RAB_LEG, o, bx, by, lw, Pal.DARK)
	_ears(ci, EAR_A, o, bx, by, ears, lw)
	Ink.form(ci, RAB_HEAD, o, bx, by, Pal.LIGHT, Pal.DARK, lw, Vector2(40.0, -96.0))
	Ink.disc(ci, o + bx * 47.0 + by * -101.0, 4.4 * s, Pal.DARK)
	Ink.disc(ci, o + bx * 66.0 + by * -88.0, 3.6 * s, Pal.MAGIC)


## One ear, laid back round its root.
static func _ears(ci: CanvasItem, src: PackedVector2Array, o: Vector2, bx: Vector2, by: Vector2, lay: float, lw: float) -> void:
	var n := src.size()
	if _ear.size() != n:
		_ear.resize(n)
	for i in n:
		var q := src[i]
		var k := clampf((-112.0 - q.y) / 72.0, 0.0, 1.0)
		_ear[i] = Vector2(q.x - lay * 58.0 * k * k, q.y + absf(lay) * 26.0 * k * k)
	Ink.form(ci, _ear, o, bx, by, Pal.LIGHT, Pal.DARK, lw, Vector2(26.0 - lay * 10.0, -138.0))


# --- a paper streamer ---------------------------------------------------------------------------------------------------------

## A curly band from `a` along the unit vector `d`, `length` long: tight waves, the end rolled up a little.
static func streamer(ci: CanvasItem, a: Vector2, d: Vector2, length: float, amp: float, phase: float, w: float, col: Color) -> void:
	if _rib.size() != RIB_N:
		_rib.resize(RIB_N)
	var nr := Vector2(-d.y, d.x)
	for i in RIB_N:
		var u := float(i) / float(RIB_N - 1)
		_rib[i] = a + d * (length * u + cos(phase + u * length * 0.16) * amp * 0.5) + nr * (sin(phase + u * length * 0.16) * amp)
	Ink.path(ci, _rib, w, col, w * 0.8, RIB_N)


## A scrap of paper.
static func scrap(ci: CanvasItem, c: Vector2, rot: float, r: float, col: Color) -> void:
	var u := Vector2(cos(rot), sin(rot)) * r
	var v := Vector2(-u.y, u.x) * 0.62
	Ink.quad(ci, c - u - v, c + u - v * 0.8, c + u * 0.9 + v, c - u + v * 0.9, col)
