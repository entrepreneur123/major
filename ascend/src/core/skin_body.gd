class_name SkinBody
## The hero's body (Skins: BODY): its colours, and what is drawn on it. Rig inks the figure as ever; a pattern is laid on
## each part the moment that part is inked (Rig.Dress.mark), so an arm still passes in front of the chest.
##
## HE STAYS THE FIGURE THAT IS FOUND FIRST. Every body is one of two kinds:
##   a dark one      ink or a deep colour, 3 : 1 on white at least, mostly with a heavier pen than the plain hero's
##   an outlined one a light or a loud colour inside a heavy ink outline (more ink on the sheet than the plain line has)
## No red and nothing near it (Pal). skins_check measures it.
##
## WHERE A MARK SITS is said in px along the part's own curve, from its root (shoulder, hip, neck side of the hip) outward: it
## bends with the limb and never slides. Nothing here allocates; a pattern is 15 - 40 quads on top of the figure's own.

const EDGE := 2.6                 # px of the ink outline of an outlined body
const FAT := 1.3                  # an outlined body's own line, times Rig.LW
const TAU_F := 0.11               # one drawing of a flame

static var A_LICK: Brush.Art = null

# the part being marked: its curve (in Rig._cp / _cn from _off on, _n points), how long it is, how far along each point lies
static var _off := 0
static var _n := 0
static var _long := 0.0
static var _at := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
static var _i := 1                # where the last question was answered (marks are asked for in order)
static var _p := Vector2.ZERO     # the answer: the point, the way out along the part, across it
static var _t := Vector2.DOWN
static var _x := Vector2.RIGHT


## The colours and the pen of a body.
static func dress(d: SkinLook.Dress) -> void:
	var c := Pal.DARK
	d.marked = false
	match d.body:
		&"body_navy": c = Pal.BODY_NAVY
		&"body_green": c = Pal.BODY_GREEN
		&"body_sky": c = Pal.BODY_SKY
		&"body_violet": c = Pal.BODY_VIOLET
		&"body_white": _outlined(d, 1.12)
		&"body_rainbow": d.shift = true
		&"body_dots": _dark(d, 1.5)
		&"body_ink": _dark(d, 1.35)
		&"body_volt": _dark(d, 1.4)
		&"body_flame":
			_dark(d, 1.12)
			d.marked = false
			d.line = Pal.BODY_FLAME           # (his edge is the hot foot of the flames, not white: it would cut them off him)
			d.ow = 2.4
		&"body_galaxy":
			_dark(d, 1.55)
			c = Pal.BODY_NIGHT
		&"body_bone": _outlined(d, FAT, Pal.DARK)
		&"body_stripe", &"body_zebra", &"body_jeans", &"body_melon", &"body_bamboo", &"body_gold": _outlined(d, FAT)
	if d.line == Pal.DARK and d.body != &"body_bone":
		c = Pal.LIGHT
	match d.body:
		&"body_melon": c = Pal.BODY_MELON
		&"body_bamboo": c = Pal.BODY_BAMBOO
		&"body_gold": c = Pal.BODY_GOLD
	d.cols.fill(c)
	match d.body:
		&"body_jeans":
			d.cols[1] = Pal.BODY_JEANS
			d.cols[3] = Pal.BODY_JEANS
		&"body_galaxy":
			d.cols[2] = Pal.BODY_NIGHT_B
		&"body_gold", &"body_melon", &"body_bamboo", &"body_bone":
			d.cols[5] = Pal.LIGHT             # (his head stays white, whatever grows on the rest of him)


static func _dark(d: SkinLook.Dress, fat: float) -> void:
	d.pen = Rig.LW * fat
	d.skull = Rig.LW * minf(fat, 1.12)
	d.marked = true


## The other way round: light inside an ink outline.
static func _outlined(d: SkinLook.Dress, fat: float, smear: Color = Pal.DARK) -> void:
	d.line = Pal.DARK
	d.ow = EDGE
	d.pen = Rig.LW * fat
	d.smear = smear
	d.marked = d.body != &"body_white"


# --- where things are on a part --------------------------------------------------------------------------------------

static func _open(part: int) -> void:
	_off = part * Rig._MAXP
	_n = Rig._cnt[part]
	_i = 1
	var cp := Rig._cp
	var sum := 0.0
	_at[0] = 0.0
	for i in range(1, _n):
		sum += cp[_off + i].distance_to(cp[_off + i - 1])
		_at[i] = sum
	_long = sum


## `d` px along the part. Ask in rising order.
static func _go(d: float) -> void:
	while _i < _n - 1 and _at[_i] < d:
		_i += 1
	while _i > 1 and _at[_i - 1] > d:
		_i -= 1
	var a := Rig._cp[_off + _i - 1]
	var b := Rig._cp[_off + _i]
	var l := maxf(_at[_i] - _at[_i - 1], 0.01)
	_p = a.lerp(b, (d - _at[_i - 1]) / l)
	_t = (b - a) / l
	_x = Rig._cn[_off + _i - 1].lerp(Rig._cn[_off + _i], clampf((d - _at[_i - 1]) / l, 0.0, 1.0))


## Half as wide as the part is there (with the pen of this dress).
static func _half(part: int, d: float, s: float, pen: float) -> float:
	if part != 2:
		return pen * 0.5
	var u := clampf(d / maxf(_long, 0.01), 0.0, 1.0) * 5.0
	var k := mini(int(u), 4)
	return lerpf(Rig._TP[k], Rig._TP[k + 1], u - float(k)) * s + (pen - Rig.LW * s) * 0.5


## A band across the part, `w` thick, `lean` px further out on its one side than on its other.
static func _band(ci: CanvasItem, d: float, h: float, w: float, lean: float, col: Color) -> void:
	_go(d)
	var x := _x * h + _t * (lean * 0.5)
	Ink.seg(ci, _p - x, _p + x, w, col)


# --- the patterns ----------------------------------------------------------------------------------------------------

static func mark(ci: CanvasItem, d: SkinLook.Dress, part: int, j: Rig.Joints) -> void:
	if d.mono.a > 0.0:
		return
	_open(part)
	if _long < 4.0:
		return
	var s := j.s
	match d.body:
		&"body_dots": _dots(ci, part, s, d)
		&"body_stripe": _stripes(ci, part, s, d)
		&"body_zebra": _zebra(ci, part, s, d)
		&"body_jeans": _jeans(ci, part, s, d)
		&"body_melon": _melon(ci, part, s, d)
		&"body_bamboo": _bamboo(ci, part, s, d)
		&"body_gold": _gold(ci, part, s, d)
		&"body_bone": _bone(ci, part, s, d, j)
		&"body_ink": _drip(ci, part, s, d)
		&"body_volt": _volt(ci, part, s, d)
		&"body_galaxy": _galaxy(ci, part, s, d)


static func _dots(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var step := 6.4 * s
	var n := int((_long - 2.0 * s) / step)
	for i in n + 1:
		var at := (3.4 if part != 2 else 2.0) * s + step * float(i)
		_go(at)
		var h := _half(part, at, s, d.pen)
		Ink.disc(ci, _p + _x * (h * (0.24 if i % 2 == 0 else -0.24)), (1.55 if part != 2 else 1.75) * s, Pal.LIGHT)


static func _stripes(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var step := 6.2 * s
	var at := (4.4 if part != 2 else 2.4) * s
	while at < _long - 1.0 * s:
		_band(ci, at, _half(part, at, s, d.pen) + 0.5 * s, 2.9 * s, 0.0, Pal.BODY_NAVY)
		at += step


## Broad black bands and narrow ones, never two alike in a row, each leaning its own way.
const ZEBRA: Array[float] = [3.6, 2.2, 4.2, 2.6, 3.4, 1.9, 4.0, 2.8]
const ZEBRA_LEAN: Array[float] = [2.6, -1.4, 3.0, 1.6, -2.4, 2.2, -1.0, 2.8]

static func _zebra(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var at := 2.6 * s
	var i := part * 3
	while at < _long:
		var w := ZEBRA[i & 7] * s
		_band(ci, at + w * 0.5, _half(part, at, s, d.pen) + 0.8 * s, w, ZEBRA_LEAN[i & 7] * s, Pal.DARK)
		at += w + (2.5 if i % 3 != 0 else 3.3) * s
		i += 1


## A white shirt with short sleeves over blue trousers.
static func _jeans(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var h := d.pen * 0.5
	match part:
		0, 4:
			_band(ci, _long * 0.42, h + 1.4 * s, 1.7 * s, 0.0, Pal.DARK)          # (the sleeve is a little wider than the arm)
		1, 3:
			# turned up at the ankle
			_band(ci, _long - 9.0 * s, h + 0.6 * s, 1.4 * s, 0.0, Pal.DARK)
			_band(ci, _long - 6.4 * s, h + 0.5 * s, 3.8 * s, 0.0, Pal.BODY_JEANS_B)
		2:
			# the shirt hangs over the belt
			_go(0.6 * s)
			Ink.disc(ci, _p, _half(2, 0.0, s, d.pen), Pal.BODY_JEANS)
			_band(ci, 3.0 * s, _half(2, 3.0 * s, s, d.pen) + 0.8 * s, 1.6 * s, 0.0, Pal.DARK)


## Dark flashes down a green rind: each a bent band, thick in its middle.
static func _melon(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var step := 8.4 * s
	var at := 5.0 * s
	var i := part
	while at < _long:
		var h := _half(part, at, s, d.pen) + 0.5 * s
		var k := (1.9 if i % 2 == 0 else -1.9) * s
		_go(at)
		# (two plain strokes that cross a little in the middle: tapered ones took twice as long, and at this width
		# nobody can tell)
		var m := _p + _t * k
		var a := _x * h + _t * (k * 2.0)
		var b := _x * h - _t * (k * 2.0)
		Ink.seg(ci, m - a, m + a * 0.12, 2.5 * s, Pal.BODY_MELON_B)
		Ink.seg(ci, m - b * 0.12, m + b, 2.5 * s, Pal.BODY_MELON_B)
		at += step
		i += 1


## Joints of a cane: an ink line, a pale ring over it; a leaf grows from three of them.
static func _bamboo(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var step := (9.0 if part != 2 else 10.5) * s
	var at := (7.0 if part != 2 else 5.0) * s
	while at < _long - 2.0 * s:
		var h := _half(part, at, s, d.pen)
		_go(at)
		var o := _p - _t * (1.7 * s)
		var x := _x * (h + 0.1 * s)
		Ink.seg(ci, o - x, o + x, 1.8 * s, Pal.BODY_BAMBOO_B)
		x = _x * (h + 1.2 * s)
		Ink.seg(ci, _p - x, _p + x, 1.7 * s, Pal.DARK)
		at += step
	if part == 1 or part == 2:
		return
	_go((13.0 if part != 3 else 7.0) * s)
	var side := 1.0 if part == 0 else -1.0
	var root := _p + _x * (_half(part, 0.0, s, d.pen) * side)
	var out := (_x * side - _t * 0.55).normalized() * s
	Ink.form(ci, LEAF, root, out, Vector2(-out.y, out.x), Pal.BODY_BAMBOO, Pal.DARK, 1.7 * s, Vector2(5.0, 0.0), 1)


static var LEAF: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, 0.0), Vector2(3.6, 2.7), Vector2(7.4, 1.9), Vector2(11.2, -1.0), Vector2(6.6, -2.0), Vector2(2.8, -1.7),
]), 2)


## Metal: a dark side, a light side, and a glint that runs over him from head to foot every two seconds.
static func _gold(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var w := d.pen * 0.3
	for i in range(1, _n):
		var ax := Rig._cn[_off + i - 1]
		var bx := Rig._cn[_off + i]
		var k := -1.0 if ax.y > 0.0 or (absf(ax.y) < 0.2 and ax.x > 0.0) else 1.0       # the side that looks up and back is lit
		var h := _half(part, _at[i - 1], s, d.pen) * 0.62
		Ink.seg(ci, Rig._cp[_off + i - 1] - ax * (h * k), Rig._cp[_off + i] - bx * (h * k), w, Pal.BODY_GOLD_B)
	if d.t < 0.0:
		return
	var y := fposmod(d.t, 2.1) * 150.0 - 118.0          # px over his feet, falling: the height the glint is at
	for i in range(1, _n):
		var a := Rig._cp[_off + i - 1]
		var b := Rig._cp[_off + i]
		if (a.y - y * s) * (b.y - y * s) <= 0.0 and a.y != b.y:
			_go(lerpf(_at[i - 1], _at[i], (y * s - a.y) / (b.y - a.y)))
			var x := _x * (_half(part, _at[i], s, d.pen) + 0.2 * s) + _t * (2.0 * s)
			Ink.seg(ci, _p - x, _p + x, 3.4 * s, Pal.LIGHT)
			return


## A bone between two points of the part: a shaft and two knobs at either end.
static func _knuckle(ci: CanvasItem, d0: float, d1: float, w: float) -> void:
	_go(d0)
	var a := _p
	var ax := _x
	_go(d1)
	Ink.seg(ci, a, _p, w, Pal.LIGHT)
	var r := w * 0.66
	Ink.disc(ci, a - ax * r, r, Pal.LIGHT)
	Ink.disc(ci, a + ax * r, r, Pal.LIGHT)
	Ink.disc(ci, _p - _x * r, r, Pal.LIGHT)
	Ink.disc(ci, _p + _x * r, r, Pal.LIGHT)


static func _bone(ci: CanvasItem, part: int, s: float, _d: SkinLook.Dress, j: Rig.Joints) -> void:
	if part != 2:
		var half := _long * 0.5
		_knuckle(ci, 3.4 * s, half - 2.4 * s, 2.5 * s)
		_knuckle(ci, half + 2.4 * s, _long - (2.0 if part == 0 or part == 4 else 5.0) * s, 2.3 * s)
		if part == 0 or part == 4:
			var k := 0 if part == 4 else 1
			for q in 3:
				var v := Rig._tx[k].rotated((float(q) - 1.0) * 0.52)
				Ink.seg(ci, Rig._tc[k] - Rig._tx[k] * (1.2 * s), Rig._tc[k] + v * (3.6 * s), 1.2 * s, Pal.LIGHT)
		return
	# the backbone, the hip bone, three ribs that get longer toward the chest
	_go(1.2 * s)
	Ink.oval(ci, _p, _x, 4.4 * s, 1.9 * s, Pal.LIGHT)
	_go(_long * 0.16)
	var a := _p
	_go(_long * 0.95)
	Ink.seg(ci, a, _p, 1.8 * s, Pal.LIGHT)
	for i in 3:
		_go(_long * (0.44 + 0.2 * float(i)))
		var w := (4.3 + 0.5 * float(i)) * s
		Ink.seg(ci, _p - _x * w - _t * (1.2 * s), _p, 1.7 * s, Pal.LIGHT)
		Ink.seg(ci, _p, _p + _x * w - _t * (1.2 * s), 1.7 * s, Pal.LIGHT)
	if j.p[Rig.J_SH_F].distance_squared_to(j.p[Rig.J_SH_B]) > 9.0:
		Ink.seg(ci, j.p[Rig.J_SH_B], j.p[Rig.J_SH_F], 1.6 * s, Pal.LIGHT)


## He is wet ink: a drop gathers under an elbow, a hand, the hip; it hangs, grows long, lets go.
const DRIP_T := 1.5

static func _drip(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var t := maxf(d.t, 0.0)
	for k in 2:
		if part == 2 and k == 1:
			return
		var ph := 0.31 * float(part) + 0.47 * float(k) + (0.35 if d.t < 0.0 else 0.0)
		var u := fposmod(t / DRIP_T + ph, 1.0)
		_go(_long * (0.5 if k == 0 else 0.86) if part != 2 else 0.5 * s)
		if part == 1 or part == 3:
			_go(_long * (0.42 if k == 0 else 0.66))
		var foot := _p + Vector2(0.0, _half(part, _at[_i], s, d.pen) - 0.6 * s)
		var grow := smoothstep(0.0, 0.62, u)
		if u < 0.72:
			var l := (2.5 + 9.0 * grow) * s
			Ink.taper(ci, foot, foot + Vector2(0.0, l), 4.4 * s, 1.9 * s, Pal.DARK)
			Ink.disc(ci, foot + Vector2(0.0, l), (1.2 + 1.5 * grow) * s, Pal.DARK)
		else:
			# off: it falls, what is left of its thread springs back
			var f := (u - 0.72) / 0.28
			var y := (11.5 + 26.0 * f * f + 6.0 * f) * s
			if foot.y + y < 0.0:
				Ink.taper(ci, foot + Vector2(0.0, y - 5.5 * s), foot + Vector2(0.0, y), 1.0 * s, 4.6 * s, Pal.DARK)
				Ink.disc(ci, foot + Vector2(0.0, y), 2.6 * s, Pal.DARK)
			Ink.taper(ci, foot, foot + Vector2(0.0, lerpf(6.0, 1.0, f) * s), 4.0 * s, 1.4 * s, Pal.DARK)


## Light runs out from his chest into his hands and feet, one spark after the other.
static func _volt(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var t := maxf(d.t, 0.0) if d.t >= 0.0 else 0.4
	var gap := 21.0 * s
	var head := fposmod(t * 62.0 * s + float(part) * 5.0, gap)
	while head < _long + 7.0 * s:
		var tail := head - 9.0 * s
		var a := clampf(tail, 1.0 * s, _long)
		var b := clampf(head, 1.0 * s, _long)
		if b - a > 1.0 * s:
			if part == 2:
				a = _long - a                     # (its curve starts at the hip: here the light goes down to it)
				b = _long - b
			_go(a)
			var p0 := _p
			_go((a + b) * 0.5)
			var p1 := _p
			_go(b)
			Ink.taper(ci, p0, p1, 0.9 * s, 2.0 * s, Pal.BODY_VOLT)
			Ink.taper(ci, p1, _p, 2.0 * s, 3.1 * s, Pal.BODY_VOLT)
			Ink.disc(ci, _p, 1.0 * s, Pal.LIGHT)
		head += gap


## Stars on the night, each with its own size, place and beat; now and then one goes out and comes back.
const STAR_X: Array[float] = [0.42, -0.5, 0.1, 0.55, -0.35, -0.05, 0.5, -0.55]
const STAR_R: Array[float] = [1.9, 1.0, 1.35, 0.95, 1.75, 0.9, 1.2, 1.5]

static func _galaxy(ci: CanvasItem, part: int, s: float, d: SkinLook.Dress) -> void:
	var t := maxf(d.t, 0.0)
	var at := 2.6 * s
	var i := part * 3
	while at < _long:
		_go(at)
		var k := i & 7
		var beat := sin(t * (1.6 + 0.35 * float(k)) + float(i) * 2.1)
		var r := STAR_R[k] * (0.82 + 0.4 * beat) * s
		if r > 0.36 * s:
			var c := _p + _x * (_half(part, at, s, d.pen) * STAR_X[k])
			if STAR_R[k] > 1.6 and beat > 0.35:
				# the big ones flare: four points
				Ink.taper(ci, c - _t * (4.2 * s), c, 0.5 * s, 2.0 * s, Pal.LIGHT)
				Ink.taper(ci, c, c + _t * (4.2 * s), 2.0 * s, 0.5 * s, Pal.LIGHT)
				Ink.seg(ci, c - _x * (2.7 * s), c + _x * (2.7 * s), 1.2 * s, Pal.LIGHT)
			else:
				Ink.disc(ci, c, r, Pal.LIGHT if i % 3 != 1 else Pal.FACE_GLOW)
		at += 5.2 * s
		i += 1


# --- behind him ----------------------------------------------------------------------------------------------------------

## What stands behind his whole figure: the flames.
static func back(ci: CanvasItem, d: SkinLook.Dress, j: Rig.Joints) -> void:
	if d.body == &"body_flame":
		_flames(ci, d, j)


## Where a flame stands on him: from this joint toward that one, how far; how large, which way it leans.
const FLAMES: Array[Array] = [
	[Rig.J_HA_B, Rig.J_EL_B, 0.15, 15.0, -0.1], [Rig.J_EL_B, Rig.J_SH_B, 0.2, 18.8, -0.2], [Rig.J_KN_B, Rig.J_HP_B, 0.1, 15.0, -0.2],
	[Rig.J_FT_B, Rig.J_KN_B, 0.35, 12.5, -0.1], [Rig.J_NECK, Rig.J_HIP, 0.0, 26.2, -0.3], [Rig.J_NECK, Rig.J_HIP, 0.5, 21.2, -0.45],
	[Rig.J_HIP, Rig.J_NECK, 0.05, 17.5, -0.3], [Rig.J_KN_F, Rig.J_HP_F, 0.1, 15.0, -0.1], [Rig.J_FT_F, Rig.J_KN_F, 0.35, 12.5, -0.1],
	[Rig.J_EL_F, Rig.J_SH_F, 0.1, 17.5, 0.1], [Rig.J_HA_F, Rig.J_EL_F, 0.1, 17.5, 0.05],
]

static func _flames(ci: CanvasItem, d: SkinLook.Dress, j: Rig.Joints) -> void:
	if A_LICK == null:
		A_LICK = Brush.art(&"cards", &"t_lick")
	var s := j.s
	var i := 0
	for f: Array in FLAMES:
		var p: Vector2 = j.p[f[0]].lerp(j.p[f[1]], f[2])
		_lick(ci, p, float(f[4]) - 0.5 * d.run, float(f[3]) * s, i, d)
		i += 1
	# the crown: over the back of his head, where no brim covers it
	var h := j.p[Rig.J_HEAD]
	var up := j.head_ax * j.head_r
	_lick(ci, h - Vector2(-up.y, up.x) * 0.75 + up * 0.35, -0.55 - 0.4 * d.run, 19.0 * s, i, d)
	_lick(ci, h + up * 0.6, -0.15 - 0.4 * d.run, 21.0 * s, i + 1, d)


## One tongue of fire from `p`, `r` long, `lean` radians off upright.
static func _lick(ci: CanvasItem, p: Vector2, lean: float, r: float, i: int, d: SkinLook.Dress) -> void:
	var f := int(maxf(d.t, 0.0) / TAU_F + float(i) * 1.7)
	var y := Vector2(-sin(lean), cos(lean)) * r
	var x := Vector2(cos(lean), sin(lean)) * (r if i % 2 == 0 else -r)
	Brush.stamp(ci, A_LICK, f % 4, i, p, x, y, Pal.BODY_FLAME if d.mono.a <= 0.0 else d.mono, Brush.PLAIN if d.mono.a <= 0.0 else Brush.FLAT)
