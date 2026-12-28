class_name SkinFaces
## The hero's faces (Skins: FACE). A few bold ink marks on the white of his head and nothing else: at the size of
## the fight the whole face is a disc of about 21 screen pixels.
##
## THE SPACE. Everything is authored in px of a head of radius 11: x = the way he looks, y = up, 0 = the middle of
## the head. The free white inside his line reaches to about 7 on every side, a little further at the jaw; what sticks out past
## it (whiskers, a beard, a lollipop) needs a contour of its own, for the floor has any colour. He is seen
## three quarters from the front: the eyes sit at x 0 and 5, the mouth at x 2.5. What makes a face stays
## below y 3; a hat that would come lower than that sits higher on a man with a face (SkinLook.brow).
##
## THE MOODS. CALM moves a little (blinks, a nod, the flicker of an eye, all from `t` alone). HURT = the eyes are
## squeezed shut, FALLEN = crosses. The marks of a face that is hit take the flash's colour like the rest of him.

const EYE_W := 1.5                # half width / half height of an open eye
const EYE_H := 2.1
const SINK := 0.6                 # every face sits this much lower than it is authored: room under the brims
const PEN := 1.7                  # the thin lines of a face: 2.5 pixels in the fight

# --- the smile -------------------------------------------------------------------------------------------------
## Wide open and a little crooked: the near corner sits lower than the one he pulls up in front. One tooth.
static var SMILE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-3.9, -1.9), Vector2(-1.1, -2.4), Vector2(1.8, -2.3), Vector2(4.7, -1.4), Vector2(4.2, -3.4),
	Vector2(2.2, -5.1), Vector2(-0.4, -5.3), Vector2(-2.7, -4.0),
]), 2)
static var TOOTH_U: PackedVector2Array = PackedVector2Array([
	Vector2(0.3, -2.9), Vector2(2.6, -2.6), Vector2(2.3, -4.0), Vector2(1.5, -4.3), Vector2(0.4, -4.2),
])
static var WAIL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-1.8, -5.6), Vector2(-1.0, -3.4), Vector2(1.4, -2.5), Vector2(3.6, -3.2), Vector2(4.2, -5.2), Vector2(1.4, -6.2),
]), 2)

# --- the angry one: brow and eye are one wedge ---------------------------------------------------------------------
static var GLARE_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-3.4, 0.6), Vector2(0.7, -1.2), Vector2(0.2, -2.4), Vector2(-1.5, -2.7), Vector2(-3.1, -1.5),
]), 2)
static var GLARE_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(5.3, 0.4), Vector2(2.6, -1.2), Vector2(3.0, -2.3), Vector2(4.2, -2.6), Vector2(5.3, -1.5),
]), 2)
static var GRIT_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-3.5, -3.8), Vector2(-2.6, -3.4), Vector2(0.8, -3.0), Vector2(4.6, -2.9), Vector2(5.2, -3.5), Vector2(4.8, -5.7), Vector2(3.9, -6.2),
	Vector2(1.0, -6.6), Vector2(-2.0, -6.3), Vector2(-2.9, -5.7),
]), 2)
static var TEETH_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-2.1, -4.4), Vector2(0.8, -4.1), Vector2(3.9, -4.0), Vector2(3.6, -5.1), Vector2(1.0, -5.4), Vector2(-1.7, -5.3),
]), 2)

# --- sunglasses ---------------------------------------------------------------------------------------------------
static var SHADE_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-5.2, 2.2), Vector2(-2.0, 2.6), Vector2(1.4, 2.3), Vector2(1.3, -0.2), Vector2(-0.1, -2.3), Vector2(-2.9, -2.4), Vector2(-4.9, -0.6),
]), 3)
static var SHADE_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(3.0, 2.3), Vector2(6.0, 2.7), Vector2(8.9, 2.5), Vector2(8.9, 0.2), Vector2(7.4, -2.0), Vector2(4.8, -2.2), Vector2(3.1, -0.4),
]), 3)

# --- the eyes that burn ---------------------------------------------------------------------------------------------
## The free inside of his head (Rig._HEAD_U inside his line): filled with ink.
static var INSIDE_U: PackedVector2Array = _inside(Rig._HEAD_U)
static var INSIDE_UF: PackedVector2Array = _inside(Rig._HEAD_UF)       # ... where he is drawn large (Rig.fine)
## Each eye in three drawings: the flame that streams back from it is long, breaks off, curls up.
static var BURN_A: Array[PackedVector2Array] = [
	Ink.closed_curve(PackedVector2Array([Vector2(1.0, -1.3), Vector2(0.7, -1.9), Vector2(-1.6, -2.0), Vector2(-4.0, -0.9), Vector2(-7.2, 3.2), Vector2(-4.2, 2.2), Vector2(-3.4, 4.2), Vector2(-1.3, 1.7)]), 2),
	Ink.closed_curve(PackedVector2Array([Vector2(1.0, -1.3), Vector2(0.7, -1.9), Vector2(-1.6, -2.0), Vector2(-4.0, -0.9), Vector2(-5.6, 1.4), Vector2(-3.9, 1.7), Vector2(-2.6, 3.4), Vector2(-1.3, 1.7)]), 2),
	Ink.closed_curve(PackedVector2Array([Vector2(1.0, -1.3), Vector2(0.7, -1.9), Vector2(-1.6, -2.0), Vector2(-4.0, -0.9), Vector2(-6.6, 1.2), Vector2(-4.4, 1.9), Vector2(-5.2, 4.6), Vector2(-1.3, 1.7)]), 2),
]
static var BURN_B: Array[PackedVector2Array] = [
	Ink.closed_curve(PackedVector2Array([Vector2(2.9, -1.3), Vector2(3.1, -1.9), Vector2(5.0, -1.8), Vector2(6.6, -0.2), Vector2(6.8, 2.0), Vector2(5.4, 1.5), Vector2(4.2, 1.1)]), 2),
	Ink.closed_curve(PackedVector2Array([Vector2(2.9, -1.3), Vector2(3.1, -1.9), Vector2(5.0, -1.8), Vector2(6.6, -0.2), Vector2(6.2, 1.5), Vector2(5.0, 3.2), Vector2(4.0, 1.0)]), 2),
	Ink.closed_curve(PackedVector2Array([Vector2(2.9, -1.3), Vector2(3.1, -1.9), Vector2(5.0, -1.8), Vector2(6.6, -0.2), Vector2(6.0, 2.9), Vector2(5.0, 1.6), Vector2(4.0, 1.0)]), 2),
]
static var HEART_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.1, -0.9), Vector2(-0.4, -1.3), Vector2(-2.0, -1.1), Vector2(-3.5, 0.2), Vector2(-3.2, 0.7), Vector2(-1.4, 0.5),
]), 2)
static var HEART_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(3.6, -0.8), Vector2(3.9, -1.2), Vector2(5.0, -1.0), Vector2(5.7, 0.1), Vector2(5.4, 0.5), Vector2(4.4, 0.2),
]), 2)
static var EMBER_U: PackedVector2Array = PackedVector2Array([Vector2(-7.0, 4.7), Vector2(-5.6, 4.4), Vector2(-5.1, 3.2), Vector2(-6.4, 3.3)])
const FLICKER: Array[int] = [0, 1, 2, 0, 2, 1, 2]       # the order the three are shown in, nine a second

static var _o := Vector2.ZERO           # the face being drawn: its middle, its axes, its size and its ink
static var _x := Vector2.RIGHT
static var _y := Vector2.UP
static var _s := 1.0
static var _ink := Pal.DARK
static var _brim := RING                # how wide the dark filling of _glow is stroked: up to his line, or over it

const RING := 0.8                       # his line is a colour and stays free
const OVER := 3.0                       # his line is ink too: no seam between the two
const FULL := 9.6                       # a white man in an ink outline: the ink reaches out to that outline (a white
                                        # ring round it would be an eyeball)


static func _inside(head: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for u in head:
		out.append(Vector2(u.x, -u.y) * (9.1 - 1.5 / u.length()))
	return out


static func _at(x: float, y: float) -> Vector2:
	return _o + _x * x + _y * y


static func draw(ci: CanvasItem, id: StringName, c: Vector2, fw: Vector2, up: Vector2, mood: int, t: float) -> void:
	var d := SkinLook.now
	var ink := Pal.DARK
	if d != null and d.mono.a > 0.0:
		ink = d.mono
	_brim = RING
	if d == null or d.cols[5] == ink:
		_brim = OVER
	elif d.cols[5] == Pal.LIGHT:
		_brim = FULL
	_paint(ci, id, c, fw, up, mood, t, ink)


## His head again with his face on it, over whatever the job has drawn across it (a blade that passes behind him,
## a shield): for the jobs that draw the face themselves (Job.own_face).
static func again(ci: CanvasItem, j: Rig.Joints) -> void:
	var d := SkinLook.now
	var lw := Rig.LW * j.s
	var col := Pal.DARK
	if d != null and not d.plain:
		col = d.cols[5]
		if d.skull > 0.0 or d.pen > 0.0:
			lw = d.skull if d.skull > 0.0 else d.pen
		if d.line != Pal.LIGHT:
			var hr := j.head_r
			var st := j.head_st
			Ink.oval(ci, j.p[Rig.J_HEAD] - j.head_ax * (hr * 0.03), j.head_ax, (hr * 1.09 + d.ow) * st, (hr * 1.04 + d.ow) / sqrt(st), d.line)
	var n := Rig._head_pts(j, j.head_r - lw * 0.5)      # (more of them where he is drawn large, see Rig.fine)
	Ink.poly(ci, Rig._hb, j.p[Rig.J_HEAD], Pal.LIGHT, n)
	Ink.loop(ci, Rig._hb, lw, col, n)
	SkinLook.face(ci, j)


static func _paint(ci: CanvasItem, id: StringName, c: Vector2, fw: Vector2, up: Vector2, mood: int, t: float, ink: Color) -> void:
	_o = c - up * SINK
	_x = fw
	_y = up
	_s = sqrt(fw.length() * up.length())
	_ink = ink
	match id:
		&"face_smile": _smile(ci, mood, t)
		&"face_sleepy": _sleepy(ci, mood, t)
		&"face_angry": _angry(ci, mood, t)
		&"face_glasses": _glasses(ci, mood, t)
		&"face_shades": _shades(ci, mood, t)
		&"face_glow": _glow(ci, mood, t)
		&"face_mustache": _mustache(ci, mood, t)
		&"face_tear": _tear(ci, mood, t)
		&"face_tongue": _tongue(ci, mood, t)
		&"face_plaster": _plaster(ci, mood, t)
		&"face_heart": _hearts(ci, mood, t)
		&"face_cat": _cat(ci, mood, t)
		&"face_patch": _patch(ci, mood, t)
		&"face_lolly": _lolly(ci, mood, t)
		&"face_groucho": _groucho(ci, mood, t)
		&"face_pixel": _pixel(ci, mood, t)
		&"face_beard": _beard(ci, mood, t)
		&"face_skull": _skull(ci, mood, t)
		&"face_screen": _screen(ci, mood, t)
		&"face_gush": _gush(ci, mood, t)


## True for the tenth of a second in which he blinks: every 3.3 to 3.7 s, now and then twice in a row.
static func _blink(t: float) -> bool:
	if t < 0.0:
		return false
	var i := floorf(t / 3.5)
	var u := t - i * 3.5 - 2.4 - 0.5 * fposmod(i * 0.618034, 1.0)
	return (u >= 0.0 and u < 0.11) or (int(i) % 3 == 1 and u >= 0.24 and u < 0.34)


# --- marks -------------------------------------------------------------------------------------------------------

static func _line(ci: CanvasItem, x0: float, y0: float, x1: float, y1: float, w: float = PEN) -> void:
	Ink.stroke(ci, _at(x0, y0), _at(x1, y1), w * _s, _ink)


## A bent line through three points.
static func _bow(ci: CanvasItem, x0: float, y0: float, x1: float, y1: float, x2: float, y2: float, w: float = PEN) -> void:
	Ink.bow(ci, _at(x0, y0), _at(x1, y1), _at(x2, y2), w * _s, _ink, -1.0, 7)


static func _dot(ci: CanvasItem, x: float, y: float, rx: float, ry: float) -> void:
	Ink.oval(ci, _at(x, y), _y.normalized(), ry * _s, rx * _s, _ink)


## A shape filled with one colour; a thin line in the same colour softens its edge. Side by side, not Ink.loop: the
## points of so small a shape lie closer than the loop's soft rim is wide, and in the wardrobe its corners would fray.
static func _fill(ci: CanvasItem, pts: PackedVector2Array, col: Color, cx: float, cy: float, w: float = 0.7) -> void:
	Ink.form(ci, pts, _o, _x, _y, col, col, 0.0, Vector2(cx, cy), 1)
	var n := pts.size()
	var large := _s > 1.6                                       # the wardrobe: a dot rounds every corner
	var a := Ink._fb[n - 1]
	for i in n:
		var b := Ink._fb[i]
		if large:
			Ink.seg(ci, a, b, w * _s, col)
			Ink.disc(ci, b, w * 0.5 * _s, col)
		else:
			var over := (b - a).normalized() * (0.16 * _s)      # in the fight this closes the notch between two sides
			Ink.seg(ci, a - over, b + over, w * _s, col)
		a = b


## One eye squeezed shut: > (`k` = 1) or < (-1), its point at (x, y); `r` = half its height.
static func _squeeze(ci: CanvasItem, x: float, y: float, k: float, r: float = 1.9, w: float = PEN) -> void:
	_line(ci, x - k * r * 1.5, y + r, x, y, w)
	_line(ci, x, y, x - k * r * 1.5, y - r, w)


## ... and one that is out: x
static func _cross(ci: CanvasItem, x: float, y: float, r: float = 1.6, w: float = PEN) -> void:
	_line(ci, x - r, y + r, x + r, y - r, w)
	_line(ci, x - r, y - r, x + r, y + r, w)


## Both eyes of a face that is hit or down. True = drawn, he has no other eyes now.
static func _hit(ci: CanvasItem, mood: int, y: float) -> bool:
	if mood == SkinLook.HURT:
		_squeeze(ci, 0.4, y, 1.0)
		_squeeze(ci, 2.8, y, -1.0)
	elif mood == SkinLook.FALLEN:
		_cross(ci, -1.2, y)
		_cross(ci, 4.0, y)
	return mood != SkinLook.CALM


## A colour on him; in the one tone of a hit there is none.
static func _hue(col: Color) -> Color:
	return col if _ink == Pal.DARK else _ink


## A shape with a contour of its own, `w` wide.
static func _plate(ci: CanvasItem, pts: PackedVector2Array, col: Color, cx: float, cy: float, w: float = 1.5) -> void:
	Ink.form(ci, pts, _o, _x, _y, col, _ink, w * _s, Vector2(cx, cy), 1)


## The eyes of the most of them: two dots, or two little roofs when he blinks.
static func _eyes(ci: CanvasItem, t: float, y: float, k: float = 1.0) -> void:
	if _blink(t):
		_bow(ci, -2.4, y - 0.7, -0.9, y + 1.6, 0.6, y - 0.6)
		_bow(ci, 2.9, y - 0.6, 4.2, y + 1.6, 5.4, y - 0.7)
	else:
		_dot(ci, -0.9, y, EYE_W * k, EYE_H * k)
		_dot(ci, 4.1, y + 0.1, EYE_W * 0.9 * k, EYE_H * k)


# --- the faces ----------------------------------------------------------------------------------------------------

static func _smile(ci: CanvasItem, mood: int, t: float) -> void:
	if _hit(ci, mood, 0.8):
		if mood == SkinLook.HURT:
			_fill(ci, WAIL_U, _ink, 1.4, -4.4)
		else:
			_bow(ci, -1.8, -4.0, 1.0, -6.4, 3.8, -3.8)
		return
	if _blink(t):
		_bow(ci, -2.4, 0.4, -0.9, 3.2, 0.6, 0.6)
		_bow(ci, 2.9, 0.6, 4.2, 3.2, 5.4, 0.5)
	else:
		_dot(ci, -0.9, 1.4, EYE_W, EYE_H)
		_dot(ci, 4.1, 1.6, EYE_W * 0.9, EYE_H)
	_fill(ci, SMILE_U, _ink, 0.4, -3.5)
	_fill(ci, TOOTH_U, Pal.LIGHT, 1.4, -3.4, 0.3)


static func _sleepy(ci: CanvasItem, mood: int, t: float) -> void:
	if _hit(ci, mood, 0.7):
		if mood == SkinLook.HURT:
			_bow(ci, -1.2, -5.2, 1.2, -2.8, 3.6, -5.0)
		else:
			_dot(ci, 1.4, -4.6, 1.8, 1.3)
		return
	var u := fposmod(t, 5.6) if t >= 0.0 else 0.0
	if u > 5.1:
		# he catches himself: wide awake for a moment
		_dot(ci, -1.1, 1.1, EYE_W * 1.15, EYE_H * 1.2)
		_dot(ci, 4.1, 1.2, EYE_W, EYE_H * 1.2)
		_line(ci, 0.4, -4.4, 2.6, -4.3)
	elif u > 2.2:
		# gone: the eyes shut, the head's marks sink a little, a bubble grows at his nose
		var y := -0.7 if u > 2.4 else 0.0
		_bow(ci, -3.0, 0.4 + y, -1.2, -1.8 + y, 0.7, 0.1 + y)
		_bow(ci, 2.8, 0.1 + y, 4.2, -1.8 + y, 5.6, 0.3 + y)
		_dot(ci, 1.0, -4.5 + y * 0.6, 2.0, 1.6)
		if u > 2.8:
			var r := 1.6 if u < 3.1 else (2.4 if u < 3.5 else (3.2 if fposmod(u, 0.8) < 0.45 else 2.8))
			Ink.disc(ci, _at(4.6 + r, -2.6), (r + 0.6) * _s, _ink)
			Ink.disc(ci, _at(4.6 + r, -2.6), (r - 0.6) * _s, Pal.FACE_GLINT)
			if r > 2.0:
				Ink.stroke(ci, _at(4.6 + r * 0.6, -2.4), _at(4.6 + r * 0.8, -2.6 + r * 0.42), 0.9 * _s, Pal.LIGHT)
	else:
		# heavy lids, low at their outer ends, and what is left of the eyes under them (deep in the face: a low brim
		# such as the fisher's must not hide them)
		_line(ci, -3.3, -0.2, 0.5, 0.3, 1.9)
		_dot(ci, -1.2, -0.9, 1.3, 1.4)
		_line(ci, 2.8, 0.3, 5.3, -0.1, 1.9)
		_dot(ci, 4.1, -0.9, 1.2, 1.4)
		_dot(ci, 1.2, -4.8, 1.5, 1.7)


static func _angry(ci: CanvasItem, mood: int, t: float) -> void:
	if not _hit(ci, mood, 0.6):
		if not _blink(t):
			_fill(ci, GLARE_A, _ink, -1.4, -1.4)
			_fill(ci, GLARE_B, _ink, 4.0, -1.4)
		_line(ci, -4.5, 2.0, 0.7, -0.6, 2.0)
		_line(ci, 5.7, 1.9, 2.6, -0.6, 2.0)
	_fill(ci, GRIT_U, _ink, 0.8, -4.8, 0.6)
	_fill(ci, TEETH_U, Pal.LIGHT, 0.8, -4.7, 0.5)
	_line(ci, -0.5, -3.8, -0.4, -5.8, 1.1)
	_line(ci, 2.1, -3.6, 2.0, -5.8, 1.1)


static func _glasses(ci: CanvasItem, mood: int, t: float) -> void:
	var w := 1.6
	var ax := _y.normalized()
	# the two lenses; knocked, the pair hangs askew
	var ay := 0.4
	var by := 0.5
	if mood != SkinLook.CALM:
		ay = 1.5
		by = -0.7
	_line(ci, -5.2, ay + 0.9, -8.2, ay + 1.7, w)
	for q in 2:
		var o := _at(-1.4 if q == 0 else 6.0, ay if q == 0 else by)
		var rx := 4.5 if q == 0 else 3.9
		Ink.oval(ci, o, ax, 4.5 * _s, rx * _s, _ink)
		Ink.oval(ci, o, ax, (4.5 - w) * _s, (rx - w) * _s, Pal.LIGHT)
	if mood == SkinLook.HURT:
		_squeeze(ci, -0.1, ay, 1.0, 1.4, 1.4)
		_squeeze(ci, 4.9, by, -1.0, 1.4, 1.4)
	elif mood == SkinLook.FALLEN:
		_cross(ci, -1.4, ay, 1.3, 1.4)
		_cross(ci, 6.0, by, 1.2, 1.4)
	elif _blink(t):
		_line(ci, -2.2, -0.1, 0.2, -0.1, 1.4)
		_line(ci, 4.9, 0.0, 6.9, 0.0, 1.4)
	else:
		_dot(ci, -0.8, -0.2, 1.2, 1.5)
		_dot(ci, 6.1, -0.1, 1.1, 1.5)
		Ink.stroke(ci, _at(-3.3, 1.2), _at(-2.4, 2.4), 1.0 * _s, Pal.FACE_GLINT)
	_bow(ci, 0.0, -4.9, 1.8, -6.3, 3.6, -4.7, 1.6)


static func _shades(ci: CanvasItem, mood: int, t: float) -> void:
	var o := _o
	if _hit(ci, mood, 1.9):
		_o = o - _y * 3.2                                  # they have slipped down his nose
	_line(ci, -5.0, 1.9, -8.4, 1.5, 1.7)
	_line(ci, -4.8, 2.2, 8.6, 2.4, 1.7)
	_fill(ci, SHADE_A, _ink, -1.8, 0.4)
	_fill(ci, SHADE_B, _ink, 6.0, 0.4)
	Ink.stroke(ci, _at(-3.5, -0.6), _at(-1.9, 1.2), 1.2 * _s, Pal.FACE_GLINT)
	Ink.stroke(ci, _at(4.8, -0.5), _at(6.3, 1.2), 1.2 * _s, Pal.FACE_GLINT)
	_o = o
	if mood == SkinLook.CALM:
		_bow(ci, -1.6, -4.8, 3.6, -5.9, 4.6, -3.6, 1.8)


static func _glow(ci: CanvasItem, mood: int, t: float) -> void:
	Ink.form(ci, INSIDE_UF if Rig.fine else INSIDE_U, _o + _y * SINK, _x, _y, _ink, _ink, _brim * _s, Vector2.ZERO, 1)
	var ink := _ink
	_ink = Pal.LIGHT if ink != Pal.DARK else (Pal.MID if mood == SkinLook.FALLEN else Pal.FACE_GLOW)     # (white in the flash of a hit)
	if not _hit(ci, mood, 0.2):
		if _blink(t):
			_line(ci, -3.6, 0.2, 0.6, -1.0, 1.2)
			_line(ci, 3.0, -1.0, 5.6, 0.0, 1.2)
		else:
			var i := FLICKER[int(t * 9.0) % FLICKER.size()] if t >= 0.0 else 0
			_fill(ci, BURN_A[i], _ink, -1.6, -0.2, 0.7)
			_fill(ci, BURN_B[i], _ink, 4.6, -0.2, 0.7)
			if i == 1:
				_fill(ci, EMBER_U, _ink, -6.0, 3.9)
			_fill(ci, HEART_A, Pal.LIGHT, -1.7, -0.2, 0.8)
			_fill(ci, HEART_B, Pal.LIGHT, 4.7, -0.3, 0.8)
	_ink = ink


# --- the common ones ----------------------------------------------------------------------------------------------------

## A proud one, waxed: each half is a horn that curls up at its tip. Now and then he twitches one side.
static var HORN_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.6, -1.7), Vector2(-1.0, -1.5), Vector2(-2.6, -2.8), Vector2(-3.8, -2.9), Vector2(-4.4, -1.9), Vector2(-4.2, -0.6), Vector2(-5.5, -1.4),
	Vector2(-5.6, -3.6), Vector2(-4.1, -5.0), Vector2(-1.5, -5.0), Vector2(0.6, -3.9),
]), 3)
static var HORN_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.6, -1.7), Vector2(2.0, -1.5), Vector2(3.1, -2.7), Vector2(4.0, -2.8), Vector2(4.6, -1.8), Vector2(4.2, -0.5), Vector2(5.5, -1.2),
	Vector2(5.8, -3.2), Vector2(4.6, -4.7), Vector2(2.4, -4.9), Vector2(0.6, -3.9),
]), 3)

static func _mustache(ci: CanvasItem, mood: int, t: float) -> void:
	if not _hit(ci, mood, 1.6):
		_eyes(ci, t, 1.9)
	var o := _o
	var u := fposmod(t, 3.1) if t >= 0.0 else 0.0
	var a := 1.3 if u > 2.5 and u < 2.62 or u > 2.75 and u < 2.87 else 0.0
	if mood != SkinLook.CALM:
		_y = -_y * 0.9                                      # its tips hang
		_o = o - _y * -6.2
	_o += _y * a
	_fill(ci, HORN_A, _ink, -2.4, -3.9)
	_o -= _y * a
	_fill(ci, HORN_B, _ink, 4.0, -3.8)


## He cries like the letters do: each eye a bar, two streams run down from under it, over the jaw and off.
static func _tear(ci: CanvasItem, mood: int, t: float) -> void:
	var time := maxf(t, 0.0)
	var blue := _hue(Pal.TRAIL_WATER)
	for q in 2:
		var x := -1.7 if q == 0 else 4.6
		var h := -7.4 if q == 0 else -6.8
		Ink.seg(ci, _at(x, 0.9), _at(x + (-0.6 if q == 0 else 0.4), h), 3.3 * _s, blue)
		# the light on it runs down
		for k in 2:
			var u := fposmod(time * 1.9 + 0.5 * float(k) + 0.23 * float(q), 1.0)
			var y := lerpf(0.0, h + 1.2, u)
			Ink.seg(ci, _at(x - 0.3, y), _at(x - 0.4, y - 1.5), 1.1 * _s, Pal.LIGHT)
		# and the drops leave his jaw
		var f := fposmod(time * 1.9 + 0.37 * float(q), 1.0)
		var d := _at(x + (-1.0 - 3.6 * f if q == 0 else 0.8 + 3.4 * f), h - 1.5 - 9.0 * f * f)
		if t >= 0.0 and mood != SkinLook.FALLEN:
			Ink.disc(ci, d, 2.3 * _s, _ink)
			Ink.disc(ci, d, 1.3 * _s, blue)
	if mood == SkinLook.FALLEN:
		_cross(ci, -1.6, 1.5)
		_cross(ci, 4.6, 1.5)
	else:
		_line(ci, -4.0, 1.3, 0.6, 1.9, 2.0)
		_line(ci, 2.7, 1.9, 6.6, 1.4, 2.0)
	_dot(ci, 1.5, -4.0 - (0.5 if fposmod(time, 0.4) < 0.2 else 0.0), 1.35, 2.3)


static var LICK_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.4, -3.4), Vector2(4.6, -2.9), Vector2(5.4, -5.4), Vector2(4.9, -8.6), Vector2(2.7, -9.7), Vector2(0.7, -8.2), Vector2(0.0, -5.6),
]), 3)

static func _tongue(ci: CanvasItem, mood: int, t: float) -> void:
	if not _hit(ci, mood, 1.0):
		# one eye wide open, the other one winks
		_dot(ci, -1.1, 1.4, 1.9, 2.5)
		Ink.disc(ci, _at(-0.4, 2.2), 0.75 * _s, Pal.LIGHT)
		_line(ci, 6.0, 2.6, 2.9, 1.2)
		_line(ci, 2.9, 1.2, 5.9, 0.0)
	var x := _x
	if t >= 0.0 and mood != SkinLook.FALLEN:
		_x = _x + _y * (0.13 * signf(sin(t * 9.0)) if fposmod(t, 2.4) > 1.2 else 0.0)       # it wags at whoever looks
	_plate(ci, LICK_U, _hue(Pal.FACE_TONGUE), 2.6, -6.0, 1.6)
	Ink.stroke(ci, _at(2.6, -4.6), _at(2.8, -7.0), 1.0 * _s, _ink)
	_x = x
	_bow(ci, -3.8, -2.6, 1.6, -4.6, 6.0, -2.4, 1.9)


## A plaster across the nose of one who climbs on everything: a grin with a gap in it.
static func _plaster(ci: CanvasItem, mood: int, t: float) -> void:
	if not _hit(ci, mood, 2.3):
		_eyes(ci, t, 2.8, 0.86)
	var a := _at(-2.5, -1.9)
	var b := _at(5.3, -0.7)
	Ink.stroke(ci, a, b, 4.6 * _s, _ink)
	Ink.stroke(ci, a, b, 2.7 * _s, _hue(Pal.FACE_PLASTER))
	Ink.seg(ci, _at(0.5, -1.45), _at(2.4, -1.15), 2.7 * _s, Pal.LIGHT)
	if mood == SkinLook.CALM:
		_bow(ci, -3.0, -4.9, 1.2, -7.8, 4.9, -4.5, 1.9)
		Ink.seg(ci, _at(0.8, -5.4), _at(0.9, -7.3), 1.3 * _s, Pal.LIGHT)
	else:
		_bow(ci, -1.6, -6.9, 1.2, -4.9, 4.0, -6.7, 1.8)


# --- the rare ones --------------------------------------------------------------------------------------------------------

static var LOVE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, -3.1), Vector2(-2.3, -1.0), Vector2(-3.3, 0.9), Vector2(-2.5, 2.6), Vector2(-0.9, 2.5), Vector2(0.0, 1.3),
	Vector2(0.9, 2.5), Vector2(2.5, 2.6), Vector2(3.3, 0.9), Vector2(2.3, -1.0),
]), 2)

static func _hearts(ci: CanvasItem, mood: int, t: float) -> void:
	if mood == SkinLook.CALM:
		var u := fposmod(t, 1.0) if t >= 0.0 else 0.5
		var k := 1.0 + (0.24 * sin(u / 0.16 * PI) if u < 0.16 else (0.15 * sin((u - 0.22) / 0.18 * PI) if u > 0.22 and u < 0.4 else 0.0))
		var o := _o
		var x := _x
		var y := _y
		for q in 2:
			_o = o + x * (-2.9 if q == 0 else 3.6) + y * 0.6
			_x = x * k * (0.88 if q == 0 else 0.84)
			_y = y * k
			_fill(ci, LOVE_U, _hue(Pal.TRAIL_HEART), 0.0, 0.2)
			Ink.stroke(ci, _at(-1.9, 0.6), _at(-1.6, 1.4), 0.9 * _s, Pal.LIGHT)
		_o = o
		_x = x
		_y = y
		_bow(ci, -1.8, -4.3, 1.0, -7.2, 3.8, -4.1, 1.9)
	else:
		_hit(ci, mood, 0.8)
		_bow(ci, -1.6, -5.9, 1.0, -3.7, 3.6, -5.7, 1.9)          # the heart is broken


static func _cat(ci: CanvasItem, mood: int, t: float) -> void:
	# whiskers out past his cheeks: they twitch
	var k := 0.0
	if t >= 0.0 and fposmod(t, 2.7) > 2.4:
		k = 0.9 * signf(sin(t * 40.0))
	for i in 3:
		var y := -1.2 - 1.9 * float(i)
		_line(ci, -4.4, y, -12.6, y + (2.3 - 2.0 * float(i)) + k, 1.3)
		_line(ci, 7.0, y + 0.3, 14.0, y + (2.6 - 2.0 * float(i)) + k, 1.3)
	if not _hit(ci, mood, 1.2):
		if _blink(t):
			_bow(ci, -4.2, 1.8, -2.1, -0.6, 0.0, 1.7)
			_bow(ci, 2.4, 1.7, 4.2, -0.6, 6.0, 1.8)
		else:
			for q in 2:
				var c := _at(-2.1 if q == 0 else 4.2, 1.1)
				Ink.oval(ci, c, _y.normalized(), 3.1 * _s, (2.7 if q == 0 else 2.4) * _s, _ink)
				Ink.oval(ci, c, _y.normalized(), 2.1 * _s, (1.7 if q == 0 else 1.45) * _s, _hue(Pal.FACE_CAT))
				Ink.oval(ci, c, _y.normalized(), 1.8 * _s, 0.65 * _s, _ink)
	_dot(ci, 1.2, -2.5, 1.35, 0.9)
	_bow(ci, -2.4, -3.7, -1.4, -6.4, 1.1, -3.5, 1.5)
	_bow(ci, 1.1, -3.5, 3.4, -6.4, 4.4, -3.5, 1.5)


static var COVER_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-4.7, 2.7), Vector2(-1.4, 3.1), Vector2(1.6, 2.7), Vector2(1.4, 0.2), Vector2(-0.4, -2.3), Vector2(-2.8, -2.2), Vector2(-4.4, 0.0),
]), 3)

static func _patch(ci: CanvasItem, mood: int, t: float) -> void:
	_line(ci, -3.6, 2.4, -8.8, 3.6, 1.6)
	_line(ci, 0.6, 2.5, 7.4, 5.6, 1.6)
	_fill(ci, COVER_U, _ink, -1.5, 0.6)
	Ink.stroke(ci, _at(-3.2, 0.6), _at(-2.2, 1.6), 0.9 * _s, _hue(Pal.FACE_GLINT))
	if mood == SkinLook.HURT:
		_squeeze(ci, 2.9, 0.6, -1.0)
	elif mood == SkinLook.FALLEN:
		_cross(ci, 4.3, 0.5)
	elif _blink(t):
		_line(ci, 2.8, 0.4, 5.8, 0.5)
	else:
		_dot(ci, 4.3, 0.5, 1.45, 1.9)
	# half a grin, one tooth in it
	_bow(ci, -2.2, -4.6, 2.2, -5.9, 5.2, -3.2, 1.9)
	if mood == SkinLook.CALM:
		Ink.seg(ci, _at(2.6, -4.3), _at(3.1, -7.1), 3.0 * _s, _ink)
		Ink.seg(ci, _at(2.8, -4.9), _at(3.1, -6.5), 1.2 * _s, Pal.LIGHT)


## In and out of his mouth it goes: outside one sees what it is, inside it fills his cheek.
static func _lolly(ci: CanvasItem, mood: int, t: float) -> void:
	if not _hit(ci, mood, 1.2):
		_eyes(ci, t, 1.6)
	var u := fposmod(t, 4.4) if t >= 0.0 else 0.0
	if mood == SkinLook.CALM and u > 2.9:
		# in: the stick wags out of a full cheek
		var w := sin(t * 11.0) * 0.9
		_line(ci, -1.6, -3.6, 2.6, -4.2, 1.9)
		_bow(ci, -5.0, -1.8, -7.8, -4.4, -4.4, -6.0, 1.5)
		Ink.stroke(ci, _at(2.8, -4.2), _at(11.6, -6.0 + w), 3.0 * _s, _ink)
		Ink.seg(ci, _at(3.0, -4.2), _at(11.4, -6.0 + w), 1.2 * _s, Pal.LIGHT)
		return
	_dot(ci, 2.4, -4.2, 2.1, 1.7)
	var c := _at(9.6, -6.4)
	Ink.stroke(ci, c, _at(15.4, -14.0), 3.0 * _s, _ink)
	Ink.seg(ci, c, _at(15.2, -13.7), 1.2 * _s, Pal.LIGHT)
	Ink.disc(ci, c, 6.0 * _s, _ink)
	Ink.disc(ci, c, 4.6 * _s, _hue(Pal.FACE_LOLLY))
	# the swirl in it
	var a := 0.4 + (0.9 if u > 1.4 else 0.0)
	for k in 3:
		var v := (_x * cos(a + float(k) * TAU / 3.0) + _y * sin(a + float(k) * TAU / 3.0))
		var n := (_x * cos(a + 0.9 + float(k) * TAU / 3.0) + _y * sin(a + 0.9 + float(k) * TAU / 3.0))
		Ink.bow(ci, c, c + v * 2.8, c + n * 4.2, 1.5 * _s, Pal.LIGHT, -1.0, 5)


# --- the epic ones ----------------------------------------------------------------------------------------------------------

static var BUSH_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-3.4, -4.7), Vector2(-1.2, -3.8), Vector2(0.8, -4.3), Vector2(2.8, -3.8), Vector2(5.0, -4.6), Vector2(5.4, -6.4), Vector2(4.0, -7.0),
	Vector2(2.4, -6.3), Vector2(0.8, -7.1), Vector2(-0.8, -6.3), Vector2(-2.4, -7.0), Vector2(-3.8, -6.4),
]), 3)
static var NOSE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.4, 1.0), Vector2(1.8, 0.9), Vector2(3.0, -0.8), Vector2(3.7, -2.4), Vector2(2.8, -4.0), Vector2(0.8, -4.3), Vector2(-1.1, -3.9), Vector2(-1.7, -2.4), Vector2(-0.8, -0.8),
]), 3)

## The disguise from the toy shop: rims, a nose, a brush under it, and brows that go up and down on their own.
static func _groucho(ci: CanvasItem, mood: int, t: float) -> void:
	var up := 0.0
	if t >= 0.0 and mood == SkinLook.CALM and fposmod(t, 2.6) > 1.7:
		up = 1.4 if fposmod(t, 0.3) < 0.15 else 0.0
	elif mood != SkinLook.CALM:
		up = -0.6
	var ax := _y.normalized()
	for q in 2:
		var x := -3.1 if q == 0 else 4.5
		var rx := 3.2 if q == 0 else 2.9
		Ink.oval(ci, _at(x, 0.9), ax, 3.1 * _s, rx * _s, _ink)
		Ink.oval(ci, _at(x, 0.9), ax, 1.9 * _s, (rx - 1.2) * _s, Pal.LIGHT)
		if mood == SkinLook.FALLEN:
			_cross(ci, x, 0.9, 1.0, 1.2)
		elif mood == SkinLook.HURT or _blink(t):
			_line(ci, x - 1.0, 0.8, x + 1.0, 0.8, 1.2)
		else:
			_dot(ci, x + 0.3, 0.7, 0.9, 1.1)
		_line(ci, x - 1.7, 5.0 + up - (0.5 if q == 0 else 0.0), x + 1.7, 5.0 + up - (0.0 if q == 0 else 0.5), 2.3)
	_fill(ci, BUSH_U, _ink, 0.8, -5.4)
	_plate(ci, NOSE_U, Pal.LIGHT, 1.0, -2.4, 1.5)


## Made of squares, and it comes down on him from above whenever he has done something great, which he always has.
const BLOCK := 1.5
const BLOCKS: Array[Vector3] = [Vector3(1.9, -9.0, 8.8), Vector3(0.45, -6.0, 0.6), Vector3(0.45, 2.1, 7.6), Vector3(-1.0, -4.5, -0.9), Vector3(-1.0, 3.6, 6.4)]      # y, from x, to x

static func _pixel(ci: CanvasItem, mood: int, t: float) -> void:
	var y := 0.0
	var u := fposmod(t, 6.0) if t >= 0.0 else 3.0
	if mood == SkinLook.CALM and u < 0.72:
		y = 12.0 - 2.0 * floorf(u / 0.12)                          # step by step: it is a thing of squares
	elif mood == SkinLook.HURT:
		y = 2.0
	elif mood == SkinLook.FALLEN:
		y = -4.0
	if y != 0.0:
		_line(ci, -2.6, 0.9 if y > 0.0 else 2.6, 0.4, 0.8 if y > 0.0 else 2.6, 1.6)
		_line(ci, 3.4, 0.8 if y > 0.0 else 2.6, 6.0, 0.9 if y > 0.0 else 2.6, 1.6)
	for b in BLOCKS:
		Ink.seg(ci, _at(b.y, b.x + y), _at(b.z, b.x + y), BLOCK * 1.06 * _s, _ink)
	for q in 2:
		var x := -4.4 if q == 0 else 3.6
		Ink.seg(ci, _at(x, 0.45 + y), _at(x + BLOCK, 0.45 + y), BLOCK * _s, Pal.LIGHT)
		Ink.seg(ci, _at(x + BLOCK, -1.0 + y), _at(x + BLOCK * 2.0, -1.0 + y), BLOCK * _s, Pal.LIGHT)
	if mood == SkinLook.CALM:
		_line(ci, -1.6, -5.0, 3.6, -5.0, 1.8)
		_line(ci, 3.6, -5.0, 5.0, -4.0, 1.8)
	else:
		_dot(ci, 1.6, -6.2, 1.7, 1.2)


static var BEARD_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.6, -1.6), Vector2(-3.0, -2.6), Vector2(-7.4, 0.6), Vector2(-9.6, -3.4), Vector2(-8.8, -8.4), Vector2(-7.0, -11.2), Vector2(-6.2, -15.0),
	Vector2(-3.4, -16.4), Vector2(-1.6, -20.4), Vector2(1.4, -19.0), Vector2(3.4, -21.0), Vector2(5.4, -16.6), Vector2(8.0, -14.6), Vector2(8.6, -10.4), Vector2(10.8, -7.0),
	Vector2(10.6, -2.8), Vector2(9.2, 0.4), Vector2(5.4, -2.4),
]), 3)
static var WAVE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.9, -1.6), Vector2(-1.2, -1.4), Vector2(-4.0, -3.0), Vector2(-6.2, -2.4), Vector2(-5.2, -5.2), Vector2(-1.8, -5.9), Vector2(1.9, -4.0),
	Vector2(5.0, -5.9), Vector2(8.2, -5.0), Vector2(9.2, -2.2), Vector2(7.2, -2.9), Vector2(4.8, -1.4),
]), 3)

## Down to his chest and as white as snow; it swings behind when he runs.
static func _beard(ci: CanvasItem, mood: int, t: float) -> void:
	var y := _y
	var run := SkinLook.now.run if SkinLook.now != null else 0.0
	if t >= 0.0:
		_y = y + _x * (0.20 * run + 0.05 * sin(t * (9.0 if run > 0.1 else 1.8)))       # (what hangs lower goes further: the whole of it leans)
	_plate(ci, BEARD_U, Pal.LIGHT, 0.8, -8.0, 1.7)
	_bow(ci, -4.4, -9.0, -3.8, -12.0, -2.4, -14.0, 1.1)
	_bow(ci, 1.0, -9.4, 1.3, -13.0, 1.8, -16.0, 1.1)
	_bow(ci, 6.2, -8.6, 6.0, -11.0, 5.0, -13.0, 1.1)
	_y = y
	if not _hit(ci, mood, 1.0):
		if _blink(t):
			_line(ci, -2.4, 0.8, 0.4, 0.8, 1.6)
			_line(ci, 3.0, 0.8, 5.6, 0.8, 1.6)
		else:
			_dot(ci, -0.9, 0.9, 1.4, 1.7)
			_dot(ci, 4.3, 1.0, 1.3, 1.7)
	_plate(ci, WAVE_U, Pal.LIGHT, 1.9, -3.4, 1.5)
	# brows like two clouds
	for q in 2:
		var a := _at(-3.8 if q == 0 else 3.4, 3.5 if q == 0 else 4.1)
		var b := _at(0.6 if q == 0 else 7.0, 4.1 if q == 0 else 3.4)
		Ink.stroke(ci, a, b, 3.6 * _s, _ink)
		Ink.stroke(ci, a, b, 1.3 * _s, Pal.LIGHT)


static var SOCKET_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-5.2, 1.4), Vector2(-3.8, 3.0), Vector2(-1.4, 2.8), Vector2(-0.1, 1.0), Vector2(-0.7, -1.2), Vector2(-2.8, -1.9), Vector2(-4.8, -0.9),
]), 3)
static var SOCKET_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(2.0, 1.0), Vector2(3.1, 2.7), Vector2(5.1, 2.8), Vector2(6.4, 1.2), Vector2(6.0, -0.8), Vector2(4.3, -1.8), Vector2(2.5, -1.1),
]), 3)

static func _skull(ci: CanvasItem, mood: int, t: float) -> void:
	_fill(ci, SOCKET_A, _ink, -2.7, 0.6)
	_fill(ci, SOCKET_B, _ink, 4.2, 0.6)
	if mood == SkinLook.HURT:
		pass                                                   # the lights in there are out
	elif mood == SkinLook.FALLEN:
		var ink := _ink
		_ink = Pal.LIGHT
		_cross(ci, -2.7, 0.5, 1.2, 1.1)
		_cross(ci, 4.2, 0.5, 1.1, 1.1)
		_ink = ink
	elif not _blink(t):
		var x := 0.55 * sin(maxf(t, 0.0) * 1.3)
		Ink.disc(ci, _at(-2.5 + x, 0.5), 1.0 * _s, _hue(Pal.FACE_GLOW))
		Ink.disc(ci, _at(4.3 + x, 0.5), 0.95 * _s, _hue(Pal.FACE_GLOW))
	# the nose: two slits
	_line(ci, 0.7, -1.5, 0.2, -2.6, 1.2)
	_line(ci, 1.3, -1.5, 1.8, -2.6, 1.2)
	# the teeth clatter
	var open := 1.0 if t >= 0.0 and fposmod(t, 3.4) > 2.7 and fposmod(t, 0.14) < 0.07 or mood == SkinLook.HURT else 0.0
	_line(ci, -3.8, -4.1, 5.4, -3.9, 1.3)
	_line(ci, -2.8, -6.6 - open, 4.4, -6.4 - open, 1.3)
	for i in 4:
		_line(ci, -2.4 + 2.2 * float(i), -4.1, -2.0 + 1.9 * float(i), -6.5 - open, 1.0)


# --- the prisms --------------------------------------------------------------------------------------------------------------

## What the screen shows, seven rows of nine lamps from the top, one bit a lamp (the leftmost is the highest bit).
const SHOWS := 5
const SHOW: PackedInt32Array = [
	0b000000000, 0b010000010, 0b101000101, 0b000000000, 0b100000001, 0b010000010, 0b001111100,      # ^ ^ and a smile
	0b000000000, 0b011101110, 0b010101010, 0b011101110, 0b000000000, 0b000111000, 0b000000000,      # o o
	0b010000010, 0b001000100, 0b010000010, 0b000000000, 0b000111000, 0b001000100, 0b000111000,      # > < o
	0b001101100, 0b011111110, 0b011111110, 0b001111100, 0b000111000, 0b000010000, 0b000000000,      # a heart
	0b000000000, 0b111101111, 0b011000110, 0b011000110, 0b000000000, 0b001111110, 0b000000000,      # half shut: bored
]
const SHOW_HIT: PackedInt32Array = [0b101000101, 0b010000010, 0b101000101, 0b000000000, 0b001010100, 0b010101010, 0b000000000]
const SHOW_OFF: PackedInt32Array = [0b000000000, 0b000000000, 0b000000000, 0b111111111, 0b000000000, 0b000000000, 0b000000000]
const LAMP := 1.55

static func _screen(ci: CanvasItem, mood: int, t: float) -> void:
	Ink.form(ci, INSIDE_UF if Rig.fine else INSIDE_U, _o + _y * SINK, _x, _y, _ink, _ink, _brim * _s, Vector2.ZERO, 1)
	var show := SHOW
	var first := 7 * (int(t / 1.3) % SHOWS) if t >= 0.0 else 0
	var rows := 7
	if mood == SkinLook.HURT:
		show = SHOW_HIT
		first = 0
	elif mood == SkinLook.FALLEN:
		show = SHOW_OFF
		first = 0
	elif t >= 0.0:
		rows = mini(7, int(fposmod(t, 1.3) / 0.025))           # the new picture comes in from the top
	var col := Pal.FACE_LED if _ink == Pal.DARK else Pal.LIGHT
	var half := LAMP * 0.41
	for y in rows:
		var bits := show[first + y]
		for x in 9:
			if bits & (256 >> x):
				var c := _at(-5.6 + LAMP * float(x), 4.3 - LAMP * float(y))
				Ink.seg(ci, c - _x * half, c + _x * half, LAMP * 0.82 * _s, col)


static var _fall := 30.0                # px it falls; on a tile there is no room for more than a mouthful

## He has seen something so beautiful that it comes out of him again.
static func _gush(ci: CanvasItem, mood: int, t: float) -> void:
	if mood != SkinLook.CALM:
		_hit(ci, mood, 0.8)
		_fill(ci, WAIL_U, _ink, 1.4, -4.4)
		return
	var u := fposmod(t, 4.0) if t >= 0.0 else 1.0
	if u > 3.1:
		# he swallows and is happy
		_bow(ci, -2.8, 0.6, -0.9, 3.4, 1.0, 0.8, 1.8)
		_bow(ci, 3.0, 0.8, 4.7, 3.4, 6.4, 0.7, 1.8)
		_bow(ci, -1.4, -4.0, 1.4, -6.2, 4.2, -3.8, 1.8)
		return
	for q in 2:
		var c := _at(-1.8 if q == 0 else 5.2, 1.7)
		Ink.disc(ci, c, (3.1 if q == 0 else 2.8) * _s, _ink)
		Ink.disc(ci, c, (1.9 if q == 0 else 1.65) * _s, Pal.LIGHT)
		Ink.disc(ci, _at(-1.4 if q == 0 else 5.5, 1.9), 0.8 * _s, _ink)
	Ink.oval(ci, _at(3.2, -4.4), _x.normalized(), 4.3 * _s, 3.1 * _s, _ink)
	# out of his mouth, over the lip, and straight down whichever way he holds his head: five bands in one contour
	var run := SkinLook.now.run if SkinLook.now != null else 0.0
	var on := smoothstep(0.0, 0.25, u) if t >= 0.0 else 1.0
	var off := smoothstep(2.85, 3.1, u) if t >= 0.0 else 0.0
	var a := _at(4.4, -4.6)
	var sway := sin(maxf(t, 0.0) * 13.0) * 1.1
	var lip := a + _x * (6.8 - 2.0 * run)
	var end := a + _x * (9.6 - 13.0 * run + sway) + Vector2(0.0, _fall * _s * on)
	var from := a.lerp(end, off * 0.8)
	Ink.bow(ci, from, lip, end, 9.0 * _s, _ink, -1.0, 9)
	var side := _y * 1.35
	var step := int(maxf(t, 0.0) * 10.0)
	for i in 5:
		var k := float(i) - 2.0
		# (across the stream: up at the mouth, forward where it falls)
		var out := _x * (k * 1.35)
		Ink.bow(ci, from + side * k, lip + (side + _x * 1.35) * (k * 0.8), end + out - Vector2(0.0, float((i * 2 + step) % 3) * 1.6 * _s), 1.7 * _s, _hue(Pal.BODY_RAINBOW[i]), -1.0, 9)


# --- the picture of a face alone ------------------------------------------------------------------------------------

## His head's outline (Rig._HEAD_U) with more points: it is drawn many times larger here than in the fight. A little
## rounder too: at that size its bumps would be a shape of their own.
static var HEAD_U: PackedVector2Array = _outline()


static func _outline() -> PackedVector2Array:
	var u := Rig._HEAD_U.duplicate()
	for i in u.size():
		u[i] = u[i].lerp(u[i].normalized() * 1.01, 0.4)
	return Ink.closed_curve(u, 3)


## His head alone, `s` times the size it has in the fight, with the face on it.
static func head(ci: CanvasItem, id: StringName, c: Vector2, s: float, mood: int, t: float) -> void:
	var lw := Rig.LW * 0.88                     # (a line this large looks heavier than it is)
	var r := (Rig.HEAD_R - lw * 0.5) * s
	Ink.form(ci, HEAD_U, c, Vector2(r, 0.0), Vector2(0.0, r), Pal.LIGHT, Pal.DARK, lw * s)
	if id != &"":
		_brim = OVER
		_paint(ci, id, c, Vector2(s, 0.0), Vector2(0.0, -s), mood, t, Pal.DARK)


## What hangs out of a head far enough that the head on a tile is smaller for it: its share of the usual size, and how far
## up (of the tile) it stands.
const ICON := {&"face_beard": Vector2(0.68, 0.17), &"face_gush": Vector2(0.72, 0.15), &"face_lolly": Vector2(0.84, 0.06), &"face_cat": Vector2(0.88, 0.0)}

## The wardrobe's picture: the head fills about four fifths of `r`. &"" = the empty head.
static func icon(ci: CanvasItem, id: StringName, r: Rect2, t: float) -> void:
	var u := minf(r.size.x, r.size.y)
	var k: Vector2 = ICON.get(id, Vector2(1.0, 0.0))
	_fall = 13.0
	head(ci, id, r.get_center() - Vector2(0.0, k.y * u), u * 0.8 * k.x / (Rig.HEAD_R * 2.0), SkinLook.CALM, t)
	_fall = 30.0
