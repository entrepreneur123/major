class_name SkinFaces
## The hero's faces (Skins: FACE). A few bold ink marks on the white of his head and nothing else: at the size of
## the fight the whole face is a disc of about 21 screen pixels.
##
## THE SPACE. Everything is authored in px of a head of radius 11: x = the way he looks, y = up, 0 = the middle of
## the head. The free white inside his line reaches to about 7 on every side, a little further at the jaw. He is seen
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
		if d.pen > 0.0:
			lw = d.pen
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


## The wardrobe's picture: the head fills about four fifths of `r`. &"" = the empty head.
static func icon(ci: CanvasItem, id: StringName, r: Rect2, t: float) -> void:
	head(ci, id, r.get_center(), minf(r.size.x, r.size.y) * 0.8 / (Rig.HEAD_R * 2.0), SkinLook.CALM, t)
