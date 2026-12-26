extends RefCounted
## 메딕 — his drawings (the cap, the big syringe, the bottle, the small bag of the sub job) and the marks
## his effects are made of (a plus, a drop, a splash). All static: the job, its cards, the sub-job copy
## and the effects draw the same things.
##
## Every shape is authored once as a smooth outline in its own small space and placed on a basis of two
## axes, so nothing here allocates per frame. White, one grey and the job's sky blue; one ink line.
## The plus is BLUE, never red: red belongs to the enemies.
##
## THE SYRINGE IS DRAWN BETWEEN HIS TWO HANDS. The front fist holds the barrel, the other hand sits on the
## plunger: the pose alone moves the liquid. Hands far apart = full, hands together = pushed in.

const LINE := 2.8

# --- the cap: x = forward, y = up, px from the centre of the head (radius 11) ------------------------------
## A low soft cap that sits on top of the head, a little fuller at the back.
static var CAP_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.8, 5.8), Vector2(-14.4, 11.4), Vector2(-12.8, 17.8), Vector2(-5.2, 20.8), Vector2(4.6, 20.4),
	Vector2(11.8, 17.2), Vector2(13.8, 11.0), Vector2(11.8, 6.2), Vector2(4.2, 7.8), Vector2(-4.6, 7.6),
]), 3)
## The flap that hangs from it over the nape (awakened): two drawings of one cloth, at rest and blown back.
static var FLAP_A: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-6.6, 9.0), Vector2(-14.2, 10.6), Vector2(-18.4, 3.0), Vector2(-22.0, -7.0), Vector2(-24.0, -15.4), Vector2(-22.4, -17.6),
	Vector2(-15.0, -17.0), Vector2(-9.6, -14.4), Vector2(-9.0, -12.0), Vector2(-10.8, -4.6), Vector2(-9.4, 2.4),
]), 3)
static var FLAP_B: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-6.6, 9.0), Vector2(-13.6, 12.4), Vector2(-22.0, 12.0), Vector2(-32.0, 9.6), Vector2(-41.0, 10.8), Vector2(-42.6, 8.8),
	Vector2(-41.0, 1.0), Vector2(-37.4, -5.0), Vector2(-35.0, -5.4), Vector2(-25.0, -2.2), Vector2(-12.6, 1.0),
]), 3)
const FLAP_C := Vector2(-15.0, -1.0)
const FLAP_CB := Vector2(-23.0, 5.0)

# --- a plus: unit 1 = half its height ----------------------------------------------------------------------
## Drawn by hand: no two of its arms are quite the same.
static var PLUS_U: PackedVector2Array = PackedVector2Array([
	Vector2(-0.36, -0.98), Vector2(0.02, -1.03), Vector2(0.38, -0.96), Vector2(0.37, -0.38), Vector2(0.95, -0.36), Vector2(1.0, 0.02),
	Vector2(0.97, 0.38), Vector2(0.38, 0.37), Vector2(0.36, 0.98), Vector2(-0.02, 1.02), Vector2(-0.38, 0.97), Vector2(-0.37, 0.39),
	Vector2(-0.97, 0.37), Vector2(-1.02, -0.01), Vector2(-0.96, -0.38), Vector2(-0.38, -0.37),
])

# --- the syringe: x = along the needle from the front fist, y = across ---------------------------------------
const NEEDLE_END := 56.0             # its tip, px from the front fist
const AWAKE_K := 1.18                # awakened: the whole thing is this much bigger, and there are two barrels
const GAP_IN := 11.0                 # ... and when the plunger is home
const GAP_IDLE := 23.0               # how far behind the front fist the other hand holds the plunger at rest
const BARREL_BACK := -8.0
const BARREL_END := 30.0
static var BARREL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-9.0, 0.0), Vector2(-8.6, -4.8), Vector2(-6.4, -7.2), Vector2(-1.0, -7.9), Vector2(9.0, -8.0), Vector2(22.0, -7.8), Vector2(29.0, -7.0), Vector2(31.4, -4.6),
	Vector2(31.8, 0.0), Vector2(31.2, 4.8), Vector2(28.8, 7.1), Vector2(22.0, 7.7), Vector2(9.0, 7.9), Vector2(-1.0, 7.8), Vector2(-6.4, 7.1), Vector2(-8.6, 4.8),
]), 2)

# --- the bottle: x = across, y = down, px from its middle -----------------------------------------------------
static var BOTTLE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-3.6, -12.6), Vector2(3.8, -12.8), Vector2(3.6, -6.6), Vector2(9.0, -1.4), Vector2(10.0, 6.0),
	Vector2(6.4, 11.6), Vector2(0.2, 12.8), Vector2(-6.2, 11.8), Vector2(-10.2, 6.2), Vector2(-8.8, -1.6), Vector2(-3.4, -6.4),
]), 3)
const BOTTLE_LEVEL := 0.6

# --- the bag of the sub job: x = across, y = down ---------------------------------------------------------------
static var BAG_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-9.4, -7.0), Vector2(0.0, -8.0), Vector2(9.2, -7.2), Vector2(10.4, 0.6), Vector2(9.2, 8.4),
	Vector2(0.0, 9.4), Vector2(-9.4, 8.6), Vector2(-10.6, 0.4),
]), 3)

# --- a drop and a splash (unit size) -----------------------------------------------------------------------------
static var DROP_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.06, -1.34), Vector2(0.44, -0.48), Vector2(0.74, 0.22), Vector2(0.46, 0.84), Vector2(-0.04, 1.0),
	Vector2(-0.54, 0.8), Vector2(-0.74, 0.18), Vector2(-0.36, -0.52),
]), 3)
## The splash of a bottle from above: round tongues of different length and width, thin necks between them.
static var SPLASH_U: PackedVector2Array = _tongues()

static var _clip: PackedVector2Array = PackedVector2Array()
static var _cloth: PackedVector2Array = PackedVector2Array()


static func _tongues() -> PackedVector2Array:
	# per tongue: where it points (degrees), how far it reaches, how wide it is (degrees)
	var t: Array[Vector3] = [Vector3(4, 1.0, 15), Vector3(47, 0.84, 12), Vector3(88, 0.97, 16), Vector3(133, 0.80, 12),
		Vector3(172, 1.0, 16), Vector3(219, 0.86, 13), Vector3(262, 0.95, 15), Vector3(311, 0.82, 14)]
	var c := PackedVector2Array()
	for i in t.size():
		var v := t[i]
		var next := t[(i + 1) % t.size()]
		var to := next.x + (360.0 if i == t.size() - 1 else 0.0)
		c.append(Vector2.from_angle(deg_to_rad(v.x - v.z)) * (v.y - 0.15))
		c.append(Vector2.from_angle(deg_to_rad(v.x - v.z * 0.45)) * (v.y - 0.02))
		c.append(Vector2.from_angle(deg_to_rad(v.x + v.z * 0.5)) * v.y)
		c.append(Vector2.from_angle(deg_to_rad(v.x + v.z)) * (v.y - 0.14))
		c.append(Vector2.from_angle(deg_to_rad((v.x + v.z + to - next.z) * 0.5)) * 0.58)
	return Ink.closed_curve(c, 3)


## The cap with its plus. `fill` 1 = the plus is solid; below 1 it is an outline filling from below (the
## treatment he is waiting for). `wind` 0 = the flap hangs .. 1 = it blows back.
static func cap(ci: CanvasItem, j: Rig.Joints, awake: bool, fill: float, wind: float) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := j.p[Rig.J_HEAD]
	if awake:
		var n := FLAP_A.size()
		if _cloth.size() != n:
			_cloth.resize(n)
		for i in n:
			_cloth[i] = FLAP_A[i].lerp(FLAP_B[i], wind)
		Ink.form(ci, _cloth, c, fw, up, Pal.MEDIC, Pal.DARK, LINE * j.s, FLAP_C.lerp(FLAP_CB, wind))
	Ink.form(ci, CAP_U, c, fw, up, Pal.LIGHT, Pal.DARK, LINE * j.s, Vector2(0.0, 12.4))
	plus(ci, c + up * 13.0 + fw * 0.6, fw, 5.2, fill)


## A plus of half-height `r` on the unit axis `fw` (px scaled). Solid at fill 1, else an outline that fills up.
static func plus(ci: CanvasItem, c: Vector2, fw: Vector2, r: float, fill: float = 1.0, line: float = 0.0) -> void:
	var bx := fw * r
	var by := Vector2(-fw.y, fw.x) * r
	if fill >= 1.0:
		Ink.form(ci, PLUS_U, c, bx, by, Pal.MEDIC, Pal.MEDIC if line <= 0.0 else Pal.DARK, line if line > 0.0 else 0.8, Vector2.ZERO, 1)
		return
	Ink.form(ci, PLUS_U, c, bx, by, Pal.LIGHT, Pal.MEDIC, 0.0, Vector2.ZERO, 1)
	if fill > 0.02:
		# the arms are their own shapes here: cut level by level the plus is not one star any more
		var level := lerpf(1.0, -1.0, fill)
		var w := r * 0.72
		Ink.seg(ci, c + by, c + by * maxf(level, -1.0), w, Pal.MEDIC)
		var arm := clampf((0.37 - level) / 0.74, 0.0, 1.0)
		if arm > 0.0:
			var y := lerpf(0.37, 0.0, arm)
			Ink.seg(ci, c - bx * 0.97 + by * y, c + bx * 0.97 + by * y, w * arm, Pal.MEDIC)
	Ink.form(ci, PLUS_U, c, bx, by, Color(0, 0, 0, 0), Pal.MEDIC, maxf(1.5, r * 0.2))


## The syringe in his hands. When both hands are on it the line from one to the other IS the syringe; with one
## hand busy it stays in the front fist along the pose's own weapon angle and the plunger rests (`one_hand`: also
## while the busy hand happens to pass along it).
static func syringe(ci: CanvasItem, j: Rig.Joints, awake: bool, one_hand: bool = false) -> void:
	var s := j.s
	var h := j.hand(true)
	var b := j.p[Rig.J_HA_B]
	var d := j.weapon_dir(true)
	var v := h - b
	var gap := GAP_IDLE
	var along := v.dot(d) / s
	if along > 3.0 and along < 44.0 and not one_hand:
		var off := absf(v.x * d.y - v.y * d.x) / s
		var k := (1.0 - smoothstep(5.0, 12.0, off)) * smoothstep(3.0, 9.0, along)
		if k > 0.0:
			var l := v.length()
			d = d.lerp(v / l, k).normalized()
			gap = lerpf(gap, l / s, k)
	syringe_at(ci, h, d, gap, s * (AWAKE_K if awake else 1.0), awake)


## `h` = the front fist, `d` = the way the needle points, `gap` = how far behind it the thumb plate is (px at
## size 1, already the real distance of the hands: it is not scaled with the awakened size).
static func syringe_at(ci: CanvasItem, h: Vector2, d: Vector2, gap: float, s: float, awake: bool) -> void:
	var n := Vector2(-d.y, d.x)
	var g := gap / (AWAKE_K if awake else 1.0)
	# the liquid tells more than the hand does: it runs out over the whole barrel
	var stop := clampf(remap(gap, GAP_IN, GAP_IDLE, BARREL_END - 3.0, 6.0), BARREL_BACK + 5.0, BARREL_END - 1.0)
	var plate := h - d * g * s
	var half := 6.4
	if awake:
		# two barrels side by side on one plunger
		half = 11.0
		_barrel(ci, h - n * 6.4 * s, d, n, s, stop, g, 0.8, false)
		_barrel(ci, h + n * 6.4 * s, d, n, s, stop, g, 0.8, false)
	else:
		_barrel(ci, h, d, n, s, stop, g, 1.0, true)
	# the rest for the fingers and the plate for the thumb: two bars, each a little bent
	var f := h + d * BARREL_BACK * s
	Ink.bow(ci, f - n * (half + 5.4) * s + d * 1.6 * s, f - d * 1.0 * s, f + n * (half + 5.0) * s + d * 1.8 * s, 3.8 * s, Pal.DARK)
	Ink.bow(ci, plate - n * half * s, plate - d * 1.4 * s, plate + n * (half + 0.4) * s, 4.4 * s, Pal.DARK)


static func _barrel(ci: CanvasItem, o: Vector2, d: Vector2, n: Vector2, s: float, stop: float, g: float, wide: float, rod: bool) -> void:
	var by := n * s * wide
	var bx := d * s
	Ink.stroke(ci, o - d * g * s, o + d * BARREL_BACK * s, 3.6 * s, Pal.DARK)
	Ink.taper(ci, o + d * 36.0 * s, o + d * NEEDLE_END * s, 3.0 * s, 1.5 * s, Pal.DARK)
	Ink.stroke(ci, o + d * 33.0 * s, o + d * 36.0 * s, 5.6 * s, Pal.DARK)
	Ink.form(ci, BARREL_U, o, bx, by, Pal.LIGHT, Pal.DARK, 0.0, Vector2(11.0, 0.0), 1)
	if stop < BARREL_END - 2.5:
		var m := BARREL_U.size()
		if _clip.size() != m:
			_clip.resize(m)
		for i in m:
			_clip[i] = Vector2(maxf(BARREL_U[i].x, stop), BARREL_U[i].y)
		Ink.form(ci, _clip, o, bx, by, Pal.MEDIC, Pal.DARK, 0.0, Vector2(lerpf(stop, BARREL_END, 0.5), 0.0), 1)
	# the rod inside the glass, and the stopper that pushes
	if rod:
		Ink.stroke(ci, o + d * (BARREL_BACK + 1.0) * s, o + d * stop * s, 2.6 * s, Pal.DARK)
	Ink.stroke(ci, o + d * stop * s - by * 5.8, o + d * stop * s + by * 5.8, 3.6 * s, Pal.DARK)
	Ink.form(ci, BARREL_U, o, bx, by, Color(0, 0, 0, 0), Pal.DARK, LINE * s, Vector2(11.0, 0.0))


## A round bottle, half full. `down` is the way its bottom points.
static func bottle(ci: CanvasItem, c: Vector2, down: Vector2, k: float, lw: float = LINE) -> void:
	var by := down * k
	var bx := Vector2(down.y, -down.x) * k
	Ink.form(ci, BOTTLE_U, c, bx, by, Pal.LIGHT, Pal.DARK, 0.0, Vector2(0.0, 1.0), 1)
	var n := BOTTLE_U.size()
	if _clip.size() != n:
		_clip.resize(n)
	for i in n:
		_clip[i] = Vector2(BOTTLE_U[i].x, maxf(BOTTLE_U[i].y, BOTTLE_LEVEL))
	Ink.form(ci, _clip, c, bx, by, Pal.MEDIC, Pal.DARK, 0.0, Vector2(0.0, 6.0), 1)
	Ink.form(ci, BOTTLE_U, c, bx, by, Color(0, 0, 0, 0), Pal.DARK, lw, Vector2(0.0, 1.0))
	Ink.stroke(ci, c - by * 14.6 - bx * 2.6, c - by * 14.6 + bx * 2.8, 5.0 * k, Pal.DARK)


static func drop(ci: CanvasItem, c: Vector2, down: Vector2, r: float, fill: Color = Pal.MEDIC, line: float = 0.0) -> void:
	Ink.form(ci, DROP_U, c, Vector2(down.y, -down.x) * r, down * r, fill, Pal.DARK if line > 0.0 else fill, line if line > 0.0 else 0.8, Vector2.ZERO, 1)


## The outline of a splash, nothing inside it.
static func splash(ci: CanvasItem, c: Vector2, r: float, turn: float, w: float, col: Color, squash: float = 1.0) -> void:
	var a := Vector2.from_angle(turn)
	Ink.form(ci, SPLASH_U, c, Vector2(a.x, a.y * squash) * r, Vector2(-a.y, a.x * squash) * r, Color(0, 0, 0, 0), col, w)


## On another main job: a small white bag on the hip.
static func bag(ci: CanvasItem, c: Vector2, down: Vector2, k: float, fill: float) -> void:
	var by := down * k
	var bx := Vector2(down.y, -down.x) * k
	Ink.bow(ci, c - by * 7.0 - bx * 4.4, c - by * 14.6, c - by * 7.0 + bx * 4.6, 2.6 * k, Pal.DARK)
	Ink.form(ci, BAG_U, c, bx, by, Pal.LIGHT, Pal.DARK, 2.5 * k)
	plus(ci, c + by * 0.8, Vector2(down.y, -down.x), 5.0 * k, fill)
