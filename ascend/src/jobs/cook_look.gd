extends RefCounted
## 요리사 — his two drawings (the hat, the pan) and nothing else. All static: the job, its cards, the
## sub-job copy and the effects draw the same pan.
##
## Every shape is authored once as a smooth outline in its own small space and placed on a basis of two
## axes, so nothing here allocates per frame. White, one grey, black iron and the job's brown; one line.
##
## THE PAN TELLS HIS TRAIT. Cold: its inside is grey. Every blow warms it: a brown patch grows from the
## middle. Hot: the brown fills it, the metal round it turns pale, and steam comes off it.
##
## THE PAN TURNS. `roll` is how it is turned about its handle: 0 = he shows us its inside, round;
## 90 = we see it from the side, a narrow bowl with its opening to the left of the handle (= up when the
## handle points forward, back when it points up: it strikes with its bottom).

const LINE := 2.8

# --- the hat: x = forward, y = up, px from the centre of the head (radius 11) ------------------------------
## The band round the forehead: it dips a little in front, because it goes round a head.
static var BAND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.4, 4.8), Vector2(-5.6, 3.0), Vector2(0.4, 2.6), Vector2(6.0, 3.2), Vector2(11.6, 5.4),
	Vector2(11.9, 12.6), Vector2(6.0, 10.8), Vector2(0.2, 10.4), Vector2(-5.8, 10.8), Vector2(-11.9, 12.2),
]), 3)
## The puff: a stem that opens into three soft lobes, the right one the heaviest.
static var PUFF_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.0, 10.9), Vector2(-11.6, 15.8), Vector2(-17.6, 19.9), Vector2(-18.4, 26.5), Vector2(-12.4, 30.8),
	Vector2(-7.2, 30.4), Vector2(-3.4, 34.4), Vector2(3.6, 35.0), Vector2(8.4, 31.3), Vector2(14.6, 31.6),
	Vector2(20.0, 26.7), Vector2(18.4, 20.3), Vector2(12.0, 15.8), Vector2(11.4, 11.3), Vector2(0.2, 9.6),
]), 3)
static var FOLD_A: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-7.0, 29.0), Vector2(-5.0, 25.4), Vector2(-5.2, 21.1),
]), 3)
static var FOLD_B: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(8.2, 29.8), Vector2(6.4, 26.0), Vector2(6.8, 22.4),
]), 3)
## Awakened: the same hat, much taller; the stem stands in long folds.
static var TALL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.2, 10.9), Vector2(-12.2, 18.9), Vector2(-13.0, 26.9), Vector2(-19.4, 31.4), Vector2(-20.6, 38.9),
	Vector2(-14.2, 43.6), Vector2(-8.4, 43.1), Vector2(-4.0, 47.7), Vector2(4.4, 48.4), Vector2(9.8, 44.0),
	Vector2(16.5, 44.5), Vector2(22.3, 39.1), Vector2(20.4, 31.6), Vector2(13.4, 27.1), Vector2(12.6, 18.9),
	Vector2(11.6, 11.2), Vector2(0.2, 9.6),
]), 3)
static var TALL_A: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-8.0, 41.0), Vector2(-5.8, 34.9), Vector2(-5.2, 25.3), Vector2(-4.6, 17.0),
]), 3)
static var TALL_B: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(9.4, 42.1), Vector2(6.6, 35.7), Vector2(5.8, 25.8), Vector2(5.0, 17.8),
]), 3)
const TOP := 35.0                 # (figure tiles have room for about 35 above a head, 48 when awakened)
const TOP_TALL := 48.0

# --- the pan: x = along the handle, y = across it, in parts of its radius -----------------------------------
const R_PAN := 18.0
const R_WOK := 23.0
const DEEP_PAN := 7.5
const DEEP_WOK := 14.0
const HANDLE := 16.0              # from the fist to the rim
const HANDLE_WOK := 15.0
const BUTT := 8.0                 # what sticks out behind the fist: the other hand's place
## The rim seen from above: round, drawn by hand.
static var RIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.0, 0.04), Vector2(0.85, 0.53), Vector2(0.48, 0.88), Vector2(-0.03, 1.02), Vector2(-0.52, 0.85), Vector2(-0.88, 0.5),
	Vector2(-1.01, -0.03), Vector2(-0.86, -0.52), Vector2(-0.49, -0.86), Vector2(0.02, -0.99), Vector2(0.53, -0.86), Vector2(0.88, -0.47),
]), 3)
static var INSIDE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.77, 0.02), Vector2(0.55, 0.55), Vector2(0.02, 0.78), Vector2(-0.54, 0.56), Vector2(-0.78, 0.0), Vector2(-0.55, -0.55),
	Vector2(-0.01, -0.76), Vector2(0.56, -0.54),
]), 4)
## Its body below the rim, seen from the side: flat with round corners (the pan), a round bowl (the wok).
## x along the handle, y = 0 at the rim .. 1 at the bottom.
static var SIDE_PAN: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.98, 0.06), Vector2(0.92, 0.5), Vector2(0.72, 0.92), Vector2(0.36, 1.04), Vector2(-0.36, 1.04), Vector2(-0.74, 0.91),
	Vector2(-0.93, 0.5), Vector2(-0.98, 0.06), Vector2(-0.6, -0.1), Vector2(0.6, -0.1),
]), 3)
static var SIDE_WOK: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.98, 0.06), Vector2(0.86, 0.46), Vector2(0.52, 0.86), Vector2(0.0, 1.02), Vector2(-0.54, 0.85), Vector2(-0.88, 0.44),
	Vector2(-0.98, 0.06), Vector2(-0.6, -0.1), Vector2(0.6, -0.1),
]), 3)

static var _hat: PackedVector2Array = PackedVector2Array()

static var A_STEAM := Brush.art(&"cook", &"steam")
## The egg, seen from above, in parts of its size: it ran a little before it set.
static var EGG_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.2, -0.1), Vector2(0.82, 0.42), Vector2(0.3, 0.74), Vector2(-0.3, 1.06), Vector2(-0.86, 0.72), Vector2(-0.94, 0.02),
	Vector2(-0.66, -0.66), Vector2(-0.12, -0.74), Vector2(0.38, -1.06), Vector2(0.9, -0.76),
]), 2)
static var YOLK_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.0, 0.0), Vector2(0.62, 0.8), Vector2(-0.2, 0.98), Vector2(-0.92, 0.5), Vector2(-0.94, -0.4), Vector2(-0.3, -0.98), Vector2(0.6, -0.8),
]), 2)


## `sway` bends the hat: its top trails behind (-) or runs ahead (+) of the head, in parts of its height.
static func hat(ci: CanvasItem, j: Rig.Joints, awake: bool, sway: float, puff: float = 0.0) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := SkinLook.brow(j.p[Rig.J_HEAD], up, 1.6)
	var top := TOP_TALL if awake else TOP
	var lw := LINE * j.s
	Ink.form(ci, _bend(TALL_U if awake else PUFF_U, sway, top, puff), c, fw, up, Pal.LIGHT, Pal.DARK, lw, Vector2(sway * top * 0.25, top * 0.62))
	Ink.line_form(ci, _bend(TALL_A if awake else FOLD_A, sway, top, puff), c, fw, up, 2.0 * j.s, Pal.MID, 1.4 * j.s)
	Ink.line_form(ci, _bend(TALL_B if awake else FOLD_B, sway, top, puff), c, fw, up, 2.0 * j.s, Pal.MID, 1.4 * j.s)
	Ink.form(ci, BAND_U, c, fw, up, Pal.COOK, Pal.DARK, lw, Vector2(0.0, 7.0))


## The outline with its upper part carried aside (the band stays on the head) and pressed down by `puff`.
static func _bend(src: PackedVector2Array, sway: float, top: float, puff: float) -> PackedVector2Array:
	var n := src.size()
	if _hat.size() != n:
		_hat.resize(n)
	for i in n:
		var q := src[i]
		var k := maxf(q.y - 10.0, 0.0) / (top - 10.0)
		_hat[i] = Vector2(q.x * (1.0 + 0.5 * puff * k) + sway * top * k * k, q.y - puff * k * (top - 10.0))
	return _hat


## The pan in the fist at `h`, its handle along the unit vector `d`. `heat` 0 = cold .. 1 = hot. `s` = size.
static func pan(ci: CanvasItem, h: Vector2, d: Vector2, roll: float, s: float, heat: float, awake: bool, longer: float = 0.0) -> void:
	plate(ci, h - d * BUTT * s, centre(h, d, s, awake, longer), d, (R_WOK if awake else R_PAN) * s, roll, heat, awake, 4.4 * s, 2.0 * s)


## Held low, the pan swings past the floor: it comes toward us there, so its handle looks shorter. Returns what
## must be added to `longer` so that nothing of it goes through the floor (`floor_y` in the same space as `h`).
static func clear_floor(h: Vector2, d: Vector2, roll: float, s: float, awake: bool, longer: float, floor_y: float) -> float:
	if d.y < 0.15:
		return longer
	var r := (R_WOK if awake else R_PAN) * s
	var k := cos(deg_to_rad(roll))
	var room := floor_y - r * sqrt(d.y * d.y + k * k * d.x * d.x) - h.y
	var far := (HANDLE_WOK + R_WOK if awake else HANDLE + R_PAN) + longer
	return longer + clampf(room / (d.y * s) - far, -(far - (R_WOK if awake else R_PAN) * 0.8), 0.0)


## Middle of the pan held at `h` (for the effects and the steam).
static func centre(h: Vector2, d: Vector2, s: float, awake: bool, longer: float = 0.0) -> Vector2:
	return h + d * ((HANDLE_WOK + R_WOK if awake else HANDLE + R_PAN) + longer) * s


## Any pan: the end of its handle at `butt`, the middle of its rim at `c`, radius `r`. `d` = the way the
## round body lies: along the handle for a pan in the hand, level for the great one on the floor.
static func plate(ci: CanvasItem, butt: Vector2, c: Vector2, d: Vector2, r: float, roll: float, heat: float, awake: bool, grip: float, halo: float) -> void:
	var u := Vector2(d.y, -d.x)
	var a := deg_to_rad(clampf(roll, -88.0, 88.0))
	var k := maxf(cos(a), 0.1)
	var deep := (DEEP_WOK / R_WOK if awake else DEEP_PAN / R_PAN) * r * sin(a)
	var along := d * r
	var across := u * r * k
	var side := SIDE_WOK if awake else SIDE_PAN
	# the handle runs into the rim, a little bent
	var to := butt - c
	var flat := Vector2(to.dot(d), to.dot(u) / k)
	flat = flat / maxf(flat.length(), 0.001) * 0.9
	var rim := c + along * flat.x + across * flat.y
	var bent := butt.lerp(rim, 0.55) + u * r * 0.09
	var none := Color(0, 0, 0, 0)
	if halo > 0.0:
		Ink.bow(ci, butt.lerp(rim, 0.72), bent.lerp(rim, 0.72), rim, grip + halo * 2.0, Pal.LIGHT)
		Ink.form(ci, RIM_U, c, along, across, none, Pal.LIGHT, halo * 2.0 + 1.0)
		if absf(deep) > 1.0:
			Ink.form(ci, side, c, along, -u * deep, none, Pal.LIGHT, halo * 2.0 + 1.0, Vector2(0.0, 0.4))
	Ink.bow(ci, butt, bent, rim, grip * 1.14, Pal.DARK, grip * 0.86)
	if absf(deep) > 1.0:
		Ink.form(ci, side, c, along, -u * deep, Pal.DARK, Pal.DARK, 1.2, Vector2(0.0, 0.4))
	Ink.form(ci, RIM_U, c, along, across, Pal.DARK, Pal.DARK, 1.2)
	if k > 0.16:
		var at := c - u * deep * 0.12
		# (each patch is lined in its own colour: a bare fill has a stepped edge)
		var iron := Pal.COOK_B if heat >= 1.0 else Pal.MID
		Ink.form(ci, INSIDE_U, at, along, across, iron, iron, r * 0.09)
		if heat > 0.02:
			var g := 0.2 + 0.56 * minf(heat, 1.0)
			Ink.form(ci, INSIDE_U, at + along * 0.03 - across * 0.03, along * g, across * g, Pal.COOK, Pal.COOK, r * 0.07)
		else:
			# cold iron: a worn shine up on the left as the page sees it, and a scratch across from it
			var v := Vector2(-0.64, -0.77)
			var on := Vector2(v.dot(d), v.dot(u))
			var by := Vector2(-on.y, on.x)
			Ink.bow(ci, _in(at, along, across, on * 0.46 - by * 0.44), _in(at, along, across, on * 0.80), _in(at, along, across, on * 0.52 + by * 0.36), r * 0.15, Pal.LIGHT, r * 0.05)
			Ink.bow(ci, _in(at, along, across, on * -0.36 - by * 0.34), _in(at, along, across, on * -0.52), _in(at, along, across, on * -0.40 + by * 0.12), r * 0.05, Pal.DARK, r * 0.03)


static func _in(at: Vector2, along: Vector2, across: Vector2, q: Vector2) -> Vector2:
	return at + along * q.x + across * q.y


## Steam over something hot at `at`, about 2 * `r` high: his book's page, on and on. `beat` = another start for each.
static func steam(ci: CanvasItem, at: Vector2, r: float, s: float, t: float, beat: float) -> void:
	Brush.put(ci, A_STEAM, int(t * 9.0 + beat) % 4, 0, at + Vector2(r * 0.35, -r * 0.3) * s, Vector2.RIGHT, r * s, Pal.COOK)


## What is in the pan he holds (see pan()): an egg. `hop` px over the pan; `flip` = how often it has turned over.
static func egg(ci: CanvasItem, h: Vector2, d: Vector2, roll: float, s: float, awake: bool, longer: float, hop: float, flip: float) -> void:
	var a := deg_to_rad(clampf(roll, -88.0, 88.0))
	var k := maxf(cos(a), 0.1)
	if k < 0.2 and hop < 1.0:
		return                              # (he shows us the side of the pan)
	var u := Vector2(d.y, -d.x)
	var r := (R_WOK if awake else R_PAN) * s
	var c := centre(h, d, s, awake, longer) - u * (DEEP_WOK if awake else DEEP_PAN) * s * sin(a) * 0.12 + d * r * 0.16
	c.y -= hop * s
	var turn := cos(flip * TAU)
	# on its way it leaves the pan's plane and comes back to it
	var air := smoothstep(0.0, 14.0, hop)
	var across := lerpf(k, maxf(absf(turn), 0.3) * 0.62, air) * 0.5 * r
	var along := d.lerp(Vector2(signf(d.x) if absf(d.x) > 0.1 else 1.0, 0.0), air).normalized()
	var by := Vector2(along.y, -along.x) * across
	Ink.form(ci, EGG_U, c, along * r * 0.56, by, Pal.LIGHT, Pal.DARK, 2.4 * s)
	if turn > 0.25:
		Ink.form(ci, YOLK_U, c - along * r * 0.13 + by * 0.2, along * r * 0.27, by * 0.5, Pal.COOK, Pal.COOK, 1.0)
