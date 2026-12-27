class_name SkinShoes
## The hero's shoes (Skins: SHOES). Each one is a few smooth outlines authored in px of the figure and laid on the
## foot: x = toward the toe, y = off the ground, (0, 0) = the sole under the ankle; the leg, a line 3.8 px wide,
## comes down to it. Flat fills, one ink contour, one accent.
##
##   draw(…)   one shoe on a foot of the figure (SkinLook.Dress.shoe calls it for each foot)
##   icon(…)   the shoe alone, large, for a tile of the wardrobe: the same drawing
##
## They are a size too big for him on purpose: at the size of the fight a foot is 10 px long, and a shoe has to be
## told by its outline alone. Nothing here allocates per frame: the outlines are built once, _b is written in place.
##
## AN OUTLINE starts where the shoe leaves the front of the leg, goes round the toe, the sole and the heel and ends
## across the opening. So its first points (the number given to _closed) are all that may cut the shoe free of what
## is behind it: the opening never cuts the leg.

const LINE := 2.0                 # the contour (px); the marks inside it are 1.4 - 1.9
const ICON_LINE := 1.5            # ... and of the large drawing on a tile
const FREE := 1.3                 # the white edge outside the contour
const FIT := 0.92                 # how large they sit on him

# --- 운동화: a thick sole, a tongue that stands up, one bold flash --------------------------------------------------
static var SNEAKER: Array[PackedVector2Array] = _closed([
	Vector2(8.2, 7.8), Vector2(11.6, 6.8), Vector2(14.0, 4.5), Vector2(13.4, 1.9), Vector2(10.6, 1.0), Vector2(3.0, 1.0),
	Vector2(-4.6, 1.0), Vector2(-6.3, 3.0), Vector2(-5.3, 6.4), Vector2(-5.9, 10.0), Vector2(-3.8, 10.6), Vector2(-0.6, 8.8),
	Vector2(2.4, 9.6), Vector2(4.8, 12.0), Vector2(6.4, 10.4),
], 9)
static var SNEAKER_SOLE: Array[PackedVector2Array] = _open([
	Vector2(-5.9, 4.6), Vector2(-1.0, 4.0), Vector2(5.0, 4.0), Vector2(9.6, 4.8), Vector2(13.7, 4.5),
])
static var SNEAKER_FLASH: Array[PackedVector2Array] = _closed([
	Vector2(5.4, 9.2), Vector2(7.0, 7.4), Vector2(3.6, 5.2), Vector2(-1.6, 5.2), Vector2(1.6, 7.0),
])

# --- 장화: a wide shaft up the shin, a turned rim, a round toe -------------------------------------------------------
static var RAIN: Array[PackedVector2Array] = _closed([
	Vector2(6.4, 7.7), Vector2(10.6, 7.2), Vector2(13.7, 4.6), Vector2(13.0, 1.8), Vector2(10.2, 1.0), Vector2(3.0, 1.3),
	Vector2(-4.2, 1.0), Vector2(-5.2, 2.6), Vector2(-4.1, 6.4), Vector2(-4.7, 14.6), Vector2(0.0, 14.2), Vector2(4.5, 14.6),
	Vector2(4.2, 9.6),
], 9)
static var RAIN_RIM: Array[PackedVector2Array] = _closed([
	Vector2(5.8, 17.2), Vector2(6.5, 15.4), Vector2(5.8, 13.7), Vector2(0.0, 13.2), Vector2(-6.0, 13.7), Vector2(-6.7, 15.4),
	Vector2(-5.9, 17.2), Vector2(0.0, 16.6),
])
static var RAIN_SHINE: Array[PackedVector2Array] = _open([
	Vector2(7.0, 5.6), Vector2(9.4, 5.2), Vector2(11.2, 3.9),
])

# --- 욕실 슬리퍼: a bare foot on a thick rubber sole, one broad band with holes in it for the water ----------------------------------------------------------
static var FOOT: Array[PackedVector2Array] = _closed([
	Vector2(2.2, 9.2), Vector2(6.6, 7.8), Vector2(9.8, 7.0), Vector2(12.4, 7.7), Vector2(14.7, 6.4), Vector2(14.8, 4.0),
	Vector2(12.0, 2.6), Vector2(4.0, 2.6), Vector2(-3.4, 2.6), Vector2(-5.6, 5.0), Vector2(-4.4, 8.2), Vector2(-1.6, 9.6),
])
static var SLIDE_SOLE: Array[PackedVector2Array] = _closed([
	Vector2(3.0, 2.6), Vector2(11.0, 2.9), Vector2(15.4, 3.3), Vector2(16.4, 1.9), Vector2(14.8, 0.5), Vector2(6.0, 0.4),
	Vector2(-6.4, 0.4), Vector2(-7.8, 1.6), Vector2(-6.6, 2.9),
], 9)
static var SLIDE_BAND: Array[PackedVector2Array] = _closed([
	Vector2(2.8, 11.0), Vector2(6.0, 10.9), Vector2(9.0, 9.0), Vector2(10.2, 6.0), Vector2(10.3, 1.8), Vector2(0.8, 1.8),
	Vector2(0.8, 6.6),
])
const SLIDE_HOLES: Array[Vector2] = [Vector2(3.6, 8.0), Vector2(6.7, 7.5), Vector2(3.4, 4.6), Vector2(6.8, 4.3)]

# --- 토끼 슬리퍼: the toe is the rabbit's head, the heel its tail -------------------------------------------------------
static var BUNNY: Array[PackedVector2Array] = _closed([
	Vector2(7.2, 11.6), Vector2(11.6, 10.2), Vector2(13.9, 6.5), Vector2(13.0, 2.6), Vector2(9.6, 1.0), Vector2(2.0, 1.0),
	Vector2(-4.2, 1.0), Vector2(-6.0, 3.4), Vector2(-5.0, 7.0), Vector2(-2.0, 7.9), Vector2(1.4, 7.6), Vector2(3.4, 9.8),
], 8)
static var BUNNY_TAIL: Array[PackedVector2Array] = _closed([
	Vector2(-4.4, 2.4), Vector2(-7.4, 2.2), Vector2(-9.4, 4.6), Vector2(-7.8, 7.2), Vector2(-4.8, 7.0),
])
## Its ears: up while he stands, thrown back while he runs (the same outline twice).
static var EAR_UP: Array[PackedVector2Array] = _even([
	Vector2(4.4, 9.4), Vector2(2.8, 14.0), Vector2(2.4, 18.6), Vector2(4.0, 21.4), Vector2(6.2, 21.0), Vector2(7.4, 17.6),
	Vector2(7.6, 13.4), Vector2(7.4, 10.0),
])
static var EAR_BACK: Array[PackedVector2Array] = _even([
	Vector2(4.2, 8.8), Vector2(-0.6, 10.4), Vector2(-5.0, 10.6), Vector2(-7.8, 12.0), Vector2(-7.4, 14.2), Vector2(-4.2, 15.2),
	Vector2(1.0, 14.8), Vector2(6.0, 11.6),
])

# --- 롤러스케이트: a high laced boot on a plate and two wheels ---------------------------------------------------------
static var SKATE: Array[PackedVector2Array] = _closed([
	Vector2(6.6, 11.6), Vector2(10.4, 10.9), Vector2(13.2, 8.6), Vector2(12.4, 6.2), Vector2(4.0, 6.1), Vector2(-4.4, 6.1),
	Vector2(-5.0, 8.4), Vector2(-4.1, 11.6), Vector2(-5.0, 16.6), Vector2(-0.4, 16.2), Vector2(4.6, 17.4), Vector2(4.4, 13.6),
], 7)
static var SKATE_CUFF: Array[PackedVector2Array] = _closed([
	Vector2(4.6, 17.4), Vector2(4.6, 14.4), Vector2(0.0, 13.4), Vector2(-4.6, 13.8), Vector2(-5.0, 16.6), Vector2(-0.4, 16.2),
])
const WHEEL := 3.0
const WHEEL_X := [-2.4, 9.4]

# --- 날개 신발: a slim shoe, a pair of wings at the ankle ----------------------------------------------------------------
static var WINGED: Array[PackedVector2Array] = _closed([
	Vector2(6.2, 7.2), Vector2(10.4, 5.4), Vector2(14.6, 4.7), Vector2(15.6, 3.2), Vector2(13.0, 1.4), Vector2(8.0, 1.0),
	Vector2(2.0, 1.0), Vector2(-4.2, 1.0), Vector2(-5.4, 3.2), Vector2(-4.4, 6.6), Vector2(-4.0, 9.4), Vector2(-0.4, 7.8),
	Vector2(3.6, 9.4),
], 9)
static var WINGED_SOLE: Array[PackedVector2Array] = _closed([
	Vector2(-4.2, 1.0), Vector2(-5.2, 3.4), Vector2(0.0, 3.2), Vector2(6.0, 2.6), Vector2(11.0, 3.6), Vector2(14.8, 4.6),
	Vector2(15.6, 3.2), Vector2(13.0, 1.4), Vector2(8.0, 1.0), Vector2(2.0, 1.0),
])
static var WINGED_STRAP: Array[PackedVector2Array] = _open([
	Vector2(5.4, 7.6), Vector2(3.6, 6.4), Vector2(2.0, 4.2),
])
## The wing, from where it grows out of the heel (x < 0 = back): the leading edge up to the first feather, then three
## round feather ends with a notch between them, and back under it. Five drawings of it, point for point the same
## wing. They are held one after the other, never turned: a beat is up, out, down, folded in.
static var WING_UP: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.0), Vector2(1.6, 3.4), Vector2(-0.8, 8.8), Vector2(-5.4, 13.4), Vector2(-11.4, 17.2), Vector2(-14.0, 16.6),
	Vector2(-13.2, 13.8), Vector2(-12.2, 11.8), Vector2(-14.8, 11.4), Vector2(-16.2, 9.0), Vector2(-13.8, 7.2), Vector2(-11.7, 5.9),
	Vector2(-13.4, 5.0), Vector2(-13.8, 2.4), Vector2(-10.4, 1.0), Vector2(-4.4, -1.8),
])
static var WING_OUT: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.6), Vector2(1.2, 2.8), Vector2(-4.0, 6.6), Vector2(-10.6, 7.8), Vector2(-17.6, 7.0), Vector2(-19.2, 4.8),
	Vector2(-16.8, 3.4), Vector2(-14.6, 2.9), Vector2(-17.0, 1.6), Vector2(-17.4, -1.0), Vector2(-14.4, -1.4), Vector2(-12.0, -1.2),
	Vector2(-12.8, -2.8), Vector2(-12.0, -5.0), Vector2(-8.6, -4.6), Vector2(-3.4, -3.6),
])
static var WING_DOWN: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.2), Vector2(0.6, 3.0), Vector2(-4.8, 5.0), Vector2(-10.8, 3.4), Vector2(-16.2, -1.4), Vector2(-16.8, -4.0),
	Vector2(-14.0, -4.0), Vector2(-12.0, -2.9), Vector2(-13.0, -4.8), Vector2(-12.2, -7.0), Vector2(-9.4, -6.0), Vector2(-8.1, -4.4),
	Vector2(-8.2, -5.8), Vector2(-6.6, -7.2), Vector2(-4.4, -5.6), Vector2(-1.6, -3.4),
])
static var WING_IN: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.0), Vector2(1.6, 3.6), Vector2(-1.0, 7.8), Vector2(-5.4, 9.4), Vector2(-10.8, 7.8), Vector2(-12.2, 5.6),
	Vector2(-10.0, 4.8), Vector2(-8.8, 4.7), Vector2(-10.4, 3.4), Vector2(-10.8, 1.0), Vector2(-8.4, 0.8), Vector2(-7.1, 1.0),
	Vector2(-8.0, -0.6), Vector2(-7.4, -2.6), Vector2(-5.0, -2.2), Vector2(-2.0, -2.4),
])
static var WING_REST: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.4), Vector2(1.6, 2.6), Vector2(-0.4, 7.2), Vector2(-4.2, 11.0), Vector2(-9.4, 14.2), Vector2(-11.8, 13.6),
	Vector2(-11.0, 11.0), Vector2(-9.9, 9.2), Vector2(-12.0, 8.8), Vector2(-13.2, 6.6), Vector2(-11.0, 5.0), Vector2(-9.2, 4.1),
	Vector2(-10.4, 3.4), Vector2(-10.6, 1.0), Vector2(-7.8, 0.0), Vector2(-3.4, -2.2),
])
const WING_BEAT := 0.07           # seconds each of them is held
const WING_X := -2.6              # where it grows from
const WING_Y := 6.8

## The far side of the opening, seen only on a tile (on him the leg stands in it): x across it, y up.
static var MOUTH: Array[PackedVector2Array] = _closed([
	Vector2(-1.0, 0.0), Vector2(-0.6, 0.8), Vector2(0.0, 1.0), Vector2(0.6, 0.8), Vector2(1.0, 0.0), Vector2(0.6, -0.8), Vector2(0.0, -1.0), Vector2(-0.6, -0.8),
])

## Set by whoever draws the figure several times its own size (UiKit.figure): the finer outlines are used.
static var large := false

# the foot being drawn: its basis, its shin's lean (sine and cosine of the angle), where a shaft starts to follow it,
# the one tone of a hit (alpha 0 = its own colours), the pen
static var _o := Vector2.ZERO
static var _fw := Vector2.RIGHT
static var _up := Vector2.UP
static var _s := 1.0
static var _sn := 0.0
static var _cs := 1.0
static var _hinge := INF
static var _mono := Color(0, 0, 0, 0)
static var _line := LINE
static var _fine := 0              # which density of the outlines (0 on him, 1 large)
static var _tile := false         # drawn alone, without a leg in it
static var _b := PackedVector2Array()


## One shoe. `o` = the point of the sole under the ankle, `fw` / `up` = px axes toward the toe / off the ground;
## `t` seconds (< 0 = a still picture), `run` 0 stands .. 1 runs; `mono` with alpha = a silhouette in that colour.
static func draw(ci: CanvasItem, id: StringName, o: Vector2, fw: Vector2, up: Vector2, front: bool, t: float, run: float, mono: Color) -> void:
	_line = LINE
	_fine = 1 if large else 0
	_tile = false
	pose(ci, id, o, fw * FIT, up * FIT, Rig.shin_lean(front), front, t, run, mono)


## The shoe alone, large, in the middle of `r`: one shoe from the side, its toe to the right.
static func icon(ci: CanvasItem, id: StringName, r: Rect2, t: float) -> void:
	var box: Rect2 = BOX.get(id, BOX_ANY)
	var k := minf(r.size.x * 0.82 / box.size.x, r.size.y * 0.9 / box.size.y)
	var c := box.get_center()
	_line = ICON_LINE
	_fine = 1
	_tile = true
	pose(ci, id, r.get_center() + Vector2(-c.x, c.y) * k, Vector2(k, 0.0), Vector2(0.0, -k), 0.0, true, t, 0.0, Color(0, 0, 0, 0))


## What each drawing fills on a tile (px, y up), its contour included.
const BOX_ANY := Rect2(-7.0, 0.0, 22.0, 13.0)
const BOX := {
	&"shoes_sneaker": Rect2(-7.1, 0.0, 21.8, 12.9),
	&"shoes_rain": Rect2(-7.4, 0.0, 21.8, 18.2),
	&"shoes_slide": Rect2(-7.8, 0.0, 24.4, 11.6),
	&"shoes_bunny": Rect2(-10.2, 0.0, 25.0, 22.2),
	&"shoes_roller": Rect2(-5.8, 0.0, 20.0, 18.4),
	&"shoes_wing": Rect2(-17.4, 0.0, 34.2, 26.0),
}


## The drawing itself. `lean` = how far the shin leans toward the toe for each px it rises: a shaft goes along it.
static func pose(ci: CanvasItem, id: StringName, o: Vector2, fw: Vector2, up: Vector2, lean: float, front: bool, t: float, run: float, mono: Color) -> void:
	_o = o
	_fw = fw
	_up = up
	_s = fw.length()
	_mono = mono
	_hinge = INF
	var k := clampf(lean, -0.5, 0.5)
	_cs = 1.0 / sqrt(1.0 + k * k)
	_sn = k * _cs
	match id:
		&"shoes_sneaker": _sneaker(ci)
		&"shoes_rain": _rain(ci)
		&"shoes_slide": _slide(ci)
		&"shoes_bunny": _bunny(ci, front, t, run)
		&"shoes_roller": _roller(ci, front, t, run)
		&"shoes_wing": _winged(ci, front, t, run)


## The opening of the shoe between two points of its rim, `h` px deep.
static func _mouth(ci: CanvasItem, x0: float, y0: float, x1: float, y1: float, h: float, col: Color) -> void:
	if not _tile:
		return
	var n := _lay(MOUTH)
	var a := _at(x0, y0)
	var b := _at(x1, y1)
	var x := (b - a) * 0.5
	var y := Vector2(x.y, -x.x).normalized() * (h * _s)
	var pts := MOUTH[1]
	for i in n:
		_b[i] = a + x + x * pts[i].x + y * pts[i].y
	Ink.poly(ci, _b, a + x, col, n)
	Ink.loop(ci, _b, _line * _s, Pal.DARK, n)


static func _sneaker(ci: CanvasItem) -> void:
	_mouth(ci, -4.6, 10.2, 4.2, 11.0, 1.7, Pal.COURT_MID)
	_free(ci, SNEAKER)
	_fill(ci, SNEAKER, 3.0, 4.6, Pal.LIGHT)
	if _mono.a <= 0.0:
		_patch(ci, SNEAKER_FLASH, 2.8, 6.8, Pal.SHOE_BLUE)
		_pen(ci, SNEAKER_SOLE, 1.4, Pal.DARK)
	_edge(ci, SNEAKER)


static func _rain(ci: CanvasItem) -> void:
	_hinge = 6.0
	_mouth(ci, -5.7, 16.9, 5.7, 16.9, 1.9, Pal.COURT_MID)
	_free(ci, RAIN)
	_fill(ci, RAIN, 0.4, 5.0, Pal.SHOE_RUBBER)
	_edge(ci, RAIN)
	if _mono.a <= 0.0:
		_pen(ci, RAIN_SHINE, 1.6, Pal.LIGHT)
	_fill(ci, RAIN_RIM, 0.0, 15.2, Pal.SHOE_RUBBER_B)
	_edge(ci, RAIN_RIM)


static func _slide(ci: CanvasItem) -> void:
	_mouth(ci, 0.4, 2.6, 2.4, 10.7, 2.7, Pal.COURT_MID)
	_free(ci, SLIDE_SOLE)
	if not _tile:
		_fill(ci, FOOT, 3.0, 5.6, Pal.LIGHT)
		_edge(ci, FOOT, 0.8)
	_fill(ci, SLIDE_SOLE, 4.0, 1.7, Pal.SHOE_LILAC)
	_edge(ci, SLIDE_SOLE, 0.8)
	_fill(ci, SLIDE_BAND, 6.0, 5.4, Pal.SHOE_LILAC)
	_edge(ci, SLIDE_BAND, 0.8)
	if _mono.a > 0.0:
		return
	for h in SLIDE_HOLES:
		Ink.disc(ci, _at(h.x, h.y), 0.85 * _s, Pal.DARK)


static func _bunny(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	var back := smoothstep(0.1, 0.8, run)
	var flap := 0.0
	if t >= 0.0:
		flap = back * 0.16 * sin(t * 19.0 + (0.0 if front else 1.7))
	_mouth(ci, -4.4, 7.4, 2.4, 8.4, 1.8, Pal.SHOE_LILAC)
	_free(ci, BUNNY)
	_fill(ci, BUNNY_TAIL, -6.4, 4.8, Pal.LIGHT)
	_edge(ci, BUNNY_TAIL)
	_ear(ci, back * 0.7 - 0.14 - flap, 2.6)
	_ear(ci, back + flap, 0.0)
	_fill(ci, BUNNY, 4.0, 5.0, Pal.LIGHT)
	_edge(ci, BUNNY)
	if _mono.a > 0.0:
		return
	Ink.disc(ci, _at(8.8, 6.9), 1.15 * _s, Pal.DARK)
	Ink.disc(ci, _at(13.4, 6.4), 1.3 * _s, Pal.DARK)


static func _ear(ci: CanvasItem, back: float, dx: float) -> void:
	var n := _mix(EAR_UP, EAR_BACK, back, dx)
	var c := Vector2(5.2, 14.0).lerp(Vector2(-1.0, 12.4), back)
	Ink.poly(ci, _b, _at(c.x + dx, c.y), _tone(Pal.LIGHT), n)
	Ink.loop(ci, _b, _line * _s, _tone(Pal.DARK), n)
	if _mono.a <= 0.0:
		var a := Vector2(5.7, 12.4).lerp(Vector2(1.6, 11.8), back)
		var b := Vector2(4.8, 18.2).lerp(Vector2(-4.4, 13.0), back)
		Ink.stroke(ci, _at(a.x + dx, a.y), _at(b.x + dx, b.y), 1.8 * _s, Pal.SHOE_LILAC)


static func _roller(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	_hinge = 10.0
	_mouth(ci, -4.8, 16.6, 4.4, 17.2, 1.6, Pal.COURT_MID)
	_free(ci, SKATE)
	var turn := 0.5 if t < 0.0 or run < 0.1 else t * 15.0 + (0.0 if front else 1.2)
	var spoke := (_fw * cos(turn) - _up * sin(turn)) * (WHEEL - 1.9)
	for x: float in WHEEL_X:
		var c := _at(x, WHEEL)
		Ink.disc(ci, c, WHEEL * _s, _tone(Pal.DARK))
		if _mono.a <= 0.0:
			Ink.disc(ci, c, (WHEEL - _line * 0.6) * _s, Pal.SHOE_CYAN)
			Ink.stroke(ci, c - spoke, c + spoke, 1.4 * _s, Pal.LIGHT)
	Ink.stroke(ci, _at(-3.8, 5.6), _at(12.0, 5.6), 2.0 * _s, _tone(Pal.DARK))
	Ink.stroke(ci, _at(13.0, 5.6), _at(14.2, 3.4), 2.4 * _s, _tone(Pal.DARK))
	_fill(ci, SKATE, 0.6, 9.0, Pal.SHOE_SKATE)
	if _mono.a <= 0.0:
		_patch(ci, SKATE_CUFF, 0.0, 15.2, Pal.LIGHT)
		Ink.stroke(ci, _at(3.0, 9.6), _at(5.6, 11.0), 1.5 * _s, Pal.LIGHT)
		Ink.stroke(ci, _at(1.2, 11.2), _at(3.8, 12.6), 1.5 * _s, Pal.LIGHT)
	_edge(ci, SKATE)


static func _winged(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	var w := WING_REST
	var sway := 0.0
	if _tile:
		w = WING_UP
	elif run > 0.2 and t >= 0.0:
		match int(t / WING_BEAT + (0.0 if front else 2.0)) % 4:
			0: w = WING_UP
			1: w = WING_OUT
			2: w = WING_DOWN
			3: w = WING_IN
	if t >= 0.0 and run <= 0.2:
		sway = 0.06 * sin(t * 2.4 + (0.0 if front else 0.8))
	_mouth(ci, -3.6, 9.2, 3.2, 9.2, 1.5, Pal.COURT_MID)
	_free(ci, WINGED)
	_wing(ci, w, 1.6, 1.2, 0.2 + sway * 0.6, true)
	_fill(ci, WINGED, 2.0, 4.0, Pal.LIGHT)
	if _mono.a <= 0.0:
		_patch(ci, WINGED_SOLE, 3.0, 2.2, Pal.SHOE_CYAN)
		_pen(ci, WINGED_STRAP, 1.9, Pal.SHOE_SKATE)
	_edge(ci, WINGED)
	_wing(ci, w, 0.0, 0.0, sway, false)


## A wing in one of its drawings, `turn` radians further up. The `far` one of the pair is a violet edge behind it.
static func _wing(ci: CanvasItem, w: Array[PackedVector2Array], dx: float, dy: float, turn: float, far: bool) -> void:
	var o := _o
	var fw := _fw
	var up := _up
	_o = _at(WING_X + dx, WING_Y + dy)
	_fw = fw * cos(turn) - up * sin(turn)
	_up = up * cos(turn) + fw * sin(turn)
	if far:
		# (the near one covers the rest of it)
		_fill(ci, w, WING_MID.x, WING_MID.y, Pal.SHOE_LILAC)
		var m := _lay(w, 0.0, 0.0, LEAD)
		Ink.path(ci, _b, _line * 0.85 * _s, _tone(Pal.DARK), -1.0, m, false)
	else:
		_fill(ci, w, WING_MID.x, WING_MID.y, Pal.LIGHT)
		if _mono.a <= 0.0:
			_patch(ci, w, WING_MID.x * 0.52, WING_MID.y * 0.52, Pal.SHOE_CYAN, COVERT)
			for q in w[NOTCH]:
				Ink.taper(ci, _at(q.x, q.y), _at(q.x * 0.6, q.y * 0.6), 1.5 * _s, 0.8 * _s, Pal.DARK)
		_edge(ci, w, 0.85)
	_o = o
	_fw = fw
	_up = up


# --- the kit: points, fills and contours in the foot's own px --------------------------------------------------------------

# A drawing is a list of outlines, built once: how it is on him and how it is on a tile (many more points), then what
# else belongs to it. _fine picks one of the first two.
const EXTRA := 2                  # the part of a shoe's outline its white edge follows (the first control points)
const COVERT := 2                 # a wing: the small feathers over the roots (the wing again, about half as large) ...
const LEAD := 4                   # ... its edge down to the first notch ...
const NOTCH := 6                  # ... and its two notches
const TOL := 0.07                 # px an outline may be off its curve on him ...
const TOL_TILE := 0.012           # ... and on a tile
const WING_MID := Vector2(-4.4, 3.0)     # every wing is seen whole from here


static func _closed(ctrl: PackedVector2Array, free: int = 0) -> Array[PackedVector2Array]:
	var c := Ink.closed_curve(ctrl, 10)
	var out: Array[PackedVector2Array] = [_thin(c, TOL, true), _thin(c, TOL_TILE, true)]
	if free > 0:
		out.append(_thin(c.slice(0, (free - 1) * 10 + 1), 0.25, false))
	return out


static func _open(ctrl: PackedVector2Array) -> Array[PackedVector2Array]:
	var c := Ink.open_curve(ctrl, 10)
	return [_thin(c, TOL, false), _thin(c, TOL_TILE, false)]


## Two drawings that are blended need point for point the same outline: evenly spaced.
static func _even(ctrl: PackedVector2Array) -> Array[PackedVector2Array]:
	return [Ink.closed_curve(ctrl, 3), Ink.closed_curve(ctrl, 9)]


static func _wing_form(ctrl: PackedVector2Array) -> Array[PackedVector2Array]:
	var out := _closed(ctrl)
	var c := Ink.closed_curve(ctrl, 10)
	for i in c.size():
		c[i] *= 0.52
	out.append(_thin(c, 0.12, true))
	out.append(_thin(c, TOL_TILE, true))
	var e := Ink.closed_curve(ctrl, 10).slice(0, 7 * 10 + 1)
	out.append(_thin(e, TOL, false))
	out.append(_thin(e, TOL_TILE, false))
	out.append(PackedVector2Array([ctrl[7], ctrl[11]]))
	return out


## The same curve on fewer points: every point the line can do without is left out (straight runs need two, a round
## toe many), so a contour costs a third of what even spacing would and is smoother where it turns.
static func _thin(c: PackedVector2Array, tol: float, closed: bool) -> PackedVector2Array:
	c = c.duplicate()                 # (a packed array comes by reference)
	if closed:
		c.append(c[0])
	var out := PackedVector2Array([c[0]])
	var i := 0
	var last := c.size() - 1
	while i < last:
		var k := i + 1
		while k < last and _runs(c, i, k + 1, tol):
			k += 1
		out.append(c[k])
		i = k
	if closed:
		out.resize(out.size() - 1)
	return out


static func _runs(c: PackedVector2Array, i: int, k: int, tol: float) -> bool:
	for q in range(i + 1, k):
		if Geometry2D.get_closest_point_to_segment(c[q], c[i], c[k]).distance_to(c[q]) > tol:
			return false
	return true


static func _tone(c: Color) -> Color:
	return c if _mono.a <= 0.0 else _mono


## A point of the shoe on the canvas. Above the hinge what stands round the leg turns with it.
static func _at(x: float, y: float) -> Vector2:
	if y > _hinge:
		var k := smoothstep(_hinge, _hinge + 5.0, y)
		if y < _hinge + 4.5:
			k *= 1.0 - smoothstep(4.8, 7.5, x)              # (the instep stays with the foot)
		var h := y - _hinge
		return _o + _fw * lerpf(x, x * _cs + h * _sn, k) + _up * (_hinge + lerpf(h, h * _cs - x * _sn, k))
	return _o + _fw * x + _up * y


## An outline laid on the foot, into _b (`part` > 0: another of the drawing's outlines).
static func _lay(form: Array[PackedVector2Array], dx: float = 0.0, dy: float = 0.0, part: int = 0) -> int:
	var pts := form[part + _fine]
	var n := pts.size()
	if _b.size() < n:
		_b.resize(maxi(n, 200))
	var o := _o + _fw * dx + _up * dy
	var fw := _fw
	var up := _up
	var h := _hinge
	for i in n:
		var u := pts[i]
		_b[i] = o + fw * u.x + up * u.y if u.y <= h else _at(u.x + dx, u.y + dy)
	return n


## Two drawings of one outline, `k` of the way from the first to the second, `dx` px further to the toe.
static func _mix(p: Array[PackedVector2Array], q: Array[PackedVector2Array], k: float, dx: float) -> int:
	var a := p[_fine]
	var b := q[_fine]
	var n := a.size()
	if _b.size() < n:
		_b.resize(maxi(n, 200))
	for i in n:
		var u := a[i].lerp(b[i], k)
		_b[i] = _o + _fw * (u.x + dx) + _up * u.y
	return n


## The white edge that cuts the shoe free of what is behind it.
static func _free(ci: CanvasItem, form: Array[PackedVector2Array]) -> void:
	if not _tile and _mono.a <= 0.0:
		var n := _lay(form, 0.0, 0.0, EXTRA - _fine)
		Ink.path(ci, _b, (_line + FREE * 2.0) * _s, Pal.LIGHT, -1.0, n, false)


## The inside of an outline that gets a contour; it must be seen whole from (cx, cy).
static func _fill(ci: CanvasItem, form: Array[PackedVector2Array], cx: float, cy: float, col: Color) -> void:
	var n := _lay(form)
	Ink.poly(ci, _b, _at(cx, cy), _tone(col), n)


## The contour, over what was laid inside it (`k` times the usual line).
static func _edge(ci: CanvasItem, form: Array[PackedVector2Array], k: float = 1.0) -> void:
	var n := _lay(form)
	Ink.loop(ci, _b, _line * k * _s, _tone(Pal.DARK), n)


## A flat patch without a contour. (The thin line round it is its own colour: a bare fill has a hard edge.)
static func _patch(ci: CanvasItem, form: Array[PackedVector2Array], cx: float, cy: float, col: Color, part: int = 0) -> void:
	var n := _lay(form, 0.0, 0.0, part)
	Ink.poly(ci, _b, _at(cx, cy), _tone(col), n)
	Ink.loop(ci, _b, 0.8 * _s, _tone(col), n)


## A line of the drawing, `w` px wide.
static func _pen(ci: CanvasItem, form: Array[PackedVector2Array], w: float, col: Color, dx: float = 0.0, dy: float = 0.0) -> void:
	var n := _lay(form, dx, dy)
	Ink.path(ci, _b, w * _s, _tone(col), -1.0, n)
