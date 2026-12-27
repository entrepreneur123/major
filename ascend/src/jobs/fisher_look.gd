extends RefCounted
## 낚시꾼 — his hat and his rod, and what comes out of the water: the fish and the net. All static: the job,
## the job that took one of his legacies, the cards and the effects draw the same things.
##
## Every shape is one smooth outline authored in its own small space and laid on a basis of two axes; the rod,
## the fish and the net are bent in shared buffers. Nothing here allocates per frame. White, the pale khaki and
## the khaki of the job, one ink line. The face stays free.
##
## THE FLOAT TELLS HIS TRAIT: it fills with khaki from below, one part for every basic. Full = the next one
## brings the fish.

const LINE := 2.8

# --- the bucket hat: x = forward, y = up, px from the centre of the head (radius 11) ---------------------------
static var CROWN_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-12.0, 4.0), Vector2(-11.6, 11.0), Vector2(-10.2, 18.2), Vector2(-7.2, 21.0), Vector2(0.4, 21.6), Vector2(7.4, 20.4), Vector2(9.9, 17.4),
	Vector2(11.3, 10.6), Vector2(12.0, 3.6), Vector2(4.6, 3.0), Vector2(-4.4, 3.2),
]), 3)
## The band: a run of the crown's own width.
static var BAND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.9, 5.4), Vector2(-11.3, 12.0), Vector2(-3.6, 13.2), Vector2(4.4, 12.9), Vector2(11.0, 11.4), Vector2(11.8, 5.0), Vector2(3.6, 6.0),
	Vector2(-4.4, 6.2),
]), 3)
## The brim, soft and steep: it hangs down all round, lowest in front and at the nape.
static var BRIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-12.0, 8.4), Vector2(-15.4, 4.0), Vector2(-19.4, -2.2), Vector2(-17.6, -3.6), Vector2(-9.6, 0.4), Vector2(-0.4, 2.2), Vector2(9.4, 0.7),
	Vector2(18.2, -3.4), Vector2(20.2, -1.8), Vector2(15.8, 4.2), Vector2(12.2, 8.0), Vector2(5.0, 8.9), Vector2(-4.6, 9.2),
]), 3)
## The feather of the awakening, stuck in the band.
static var FEATHER_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-4.2, 8.6), Vector2(-10.0, 16.8), Vector2(-17.6, 24.4), Vector2(-26.6, 28.6), Vector2(-25.4, 20.6), Vector2(-18.8, 13.6), Vector2(-10.6, 8.4),
]), 3)

# --- the rod: x = along it from the front fist, px ----------------------------------------------------------------
const ROD := 80.0
const ROD_AWAKE := 100.0
const GRIP := 11.0                # the second hand holds it this far down toward the butt
const ROD_N := 11
static var GRIP_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-18.6, -2.7), Vector2(-14.0, -3.2), Vector2(-4.0, -2.5), Vector2(6.0, -3.0), Vector2(9.4, -1.9), Vector2(9.6, 1.8), Vector2(6.0, 2.9),
	Vector2(-4.0, 2.5), Vector2(-14.0, 3.1), Vector2(-18.8, 2.6),
]), 2)
static var REEL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(12.4, 1.4), Vector2(11.6, 6.0), Vector2(14.8, 9.4), Vector2(19.2, 8.4), Vector2(20.8, 4.4), Vector2(18.0, 1.2),
]), 3)
static var _rod: PackedVector2Array = PackedVector2Array()

# --- the end of the line -----------------------------------------------------------------------------------------------
## A plain egg with a short stick at both ends; x = across, y = up, for a radius of 1.
static var FLOAT_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-0.98, 0.0), Vector2(-0.74, 0.74), Vector2(0.0, 1.12), Vector2(0.76, 0.72), Vector2(1.0, -0.02), Vector2(0.7, -0.72), Vector2(0.0, -1.0), Vector2(-0.72, -0.7),
]), 3)
const FLOAT_R := 5.4
const REST := 40.0                # px of line under the tip when nothing is on it
const FLOAT_UP := 19.0            # px from the hook up to the float
static var HOOK_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(0.0, 0.0), Vector2(0.4, 6.0), Vector2(-0.6, 10.4), Vector2(-4.6, 11.4), Vector2(-6.8, 8.0), Vector2(-6.2, 5.0),
]), 3)
static var _clip: PackedVector2Array = PackedVector2Array()

# --- the fish: x = toward its mouth, y = up, px at size 1 (as long as he is tall) ------------------------------------------
static var FISH_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(57.0, 1.6), Vector2(55.0, 8.0), Vector2(44.0, 20.0), Vector2(28.0, 26.6), Vector2(18.0, 29.6), Vector2(7.0, 37.0), Vector2(-4.0, 30.4),
	Vector2(-12.0, 20.6), Vector2(-27.0, 9.6), Vector2(-41.0, 14.6), Vector2(-56.4, 26.0), Vector2(-54.8, 11.0), Vector2(-49.0, 0.4),
	Vector2(-55.8, -10.6), Vector2(-58.6, -24.6), Vector2(-42.0, -13.0), Vector2(-27.0, -8.0), Vector2(-10.0, -19.0), Vector2(10.0, -26.6), Vector2(30.0, -25.4),
	Vector2(46.0, -16.4), Vector2(53.0, -7.6), Vector2(58.4, -5.0),
]), 3)
const TAIL_A := 24                        # its tail is the outline from here to
const TAIL_B := 48                        # here
const TAIL_C := Vector2(-40.0, 0.5)       # all of the tail is seen from here,
const BODY_C := Vector2(8.0, 2.0)         # all of the body from here
const FISH_LOW := 26.6                    # px from its middle to its belly
const FISH_MOUTH := 57.0
static var MOUTH_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(57.0, -1.8), Vector2(50.0, -2.6), Vector2(44.6, -5.8), Vector2(41.8, -10.6),
]), 3)
static var GILL_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(23.0, 13.0), Vector2(18.4, 4.0), Vector2(18.8, -5.0), Vector2(23.6, -13.4),
]), 3)
## What a brush puts on it: the pale belly (broad at the chin, thin at the tail), bars down its back, rays in the tail and
## a heavier line under it.
static var BELLY_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(41.0, -12.6), Vector2(28.0, -18.6), Vector2(9.0, -19.8), Vector2(-9.0, -13.6), Vector2(-22.0, -5.6),
]), 3)
static var BARS_U: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(35.0, 22.8), Vector2(32.4, 17.6), Vector2(31.6, 13.0)]),
	PackedVector2Array([Vector2(14.6, 29.4), Vector2(9.6, 19.0), Vector2(8.4, 7.0)]),
	PackedVector2Array([Vector2(2.6, 31.0), Vector2(-2.6, 21.0), Vector2(-3.6, 11.6)]),
	PackedVector2Array([Vector2(-10.6, 20.4), Vector2(-14.0, 13.6), Vector2(-14.4, 5.0)]),
	PackedVector2Array([Vector2(-52.6, 19.0), Vector2(-46.0, 12.0), Vector2(-39.0, 6.6)]),
	PackedVector2Array([Vector2(-53.6, -16.4), Vector2(-46.4, -9.4), Vector2(-40.0, -5.2)]),
]
const BARS_W: Array[float] = [4.6, 7.4, 6.0, 4.4, 3.2, 2.8]
static var UNDER_U: PackedVector2Array = FISH_U.slice(49, 65)
static var _fish: PackedVector2Array = PackedVector2Array()
static var _run: PackedVector2Array = PackedVector2Array()
static var _part: PackedVector2Array = PackedVector2Array()
static var _mark: PackedVector2Array = PackedVector2Array()

# --- the net, radius 1 ----------------------------------------------------------------------------------------------------
static var RIM_U: PackedVector2Array = _rim(13)
static var MESH_U: Array[PackedVector2Array] = _mesh()
## Thrown over somebody: a heap of net, wide at the floor, y = up.
static var HEAP_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-1.04, 0.02), Vector2(-0.93, 0.36), Vector2(-0.72, 0.74), Vector2(-0.36, 1.0), Vector2(0.06, 1.07), Vector2(0.44, 0.96), Vector2(0.76, 0.68),
	Vector2(0.95, 0.33), Vector2(1.05, 0.05), Vector2(0.80, -0.06), Vector2(0.52, 0.0), Vector2(0.26, -0.10), Vector2(-0.02, -0.03), Vector2(-0.30, -0.11),
	Vector2(-0.56, 0.0), Vector2(-0.82, -0.05),
]), 3)
static var HEAP_L: Array[PackedVector2Array] = [
	Ink.open_curve(PackedVector2Array([Vector2(-0.30, 1.0), Vector2(-0.52, 0.52), Vector2(-0.56, 0.0)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(0.06, 1.07), Vector2(0.0, 0.48), Vector2(-0.02, -0.03)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(0.40, 0.97), Vector2(0.54, 0.50), Vector2(0.52, 0.0)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(-0.80, 0.62), Vector2(-0.36, 0.50), Vector2(0.10, 0.49), Vector2(0.54, 0.53), Vector2(0.84, 0.56)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(-0.98, 0.26), Vector2(-0.44, 0.16), Vector2(0.06, 0.15), Vector2(0.60, 0.19), Vector2(0.98, 0.25)]), 4),
]


static func _rim(n: int) -> PackedVector2Array:
	var c := PackedVector2Array()
	for i in n * 2:
		var a := TAU * float(i) / float(n * 2)
		c.append(Vector2.from_angle(a) * ((1.0 + 0.02 * sin(a * 3.0)) if i % 2 == 0 else 0.93))
	return Ink.closed_curve(c, 2)


## Its strings: three one way, three across, each bowed out a little toward the rim.
static func _mesh() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for w in 2:
		for i in 3:
			var x := (float(i) - 1.0) * 0.46 + 0.03
			var far := sqrt(1.0 - x * x) * 0.95
			var c := PackedVector2Array([Vector2(x * 0.86, -far), Vector2(x * 1.18, -far * 0.4), Vector2(x * 1.2, far * 0.42), Vector2(x * 0.88, far)])
			if w == 1:
				for k in c.size():
					c[k] = Vector2(c[k].y, c[k].x)
			out.append(Ink.open_curve(c, 3))
	return out


static func hat(ci: CanvasItem, j: Rig.Joints, awake: bool) -> void:
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var up := ax * j.s
	var fw := Vector2(-ax.y, ax.x) * j.s
	var c := SkinLook.brow(j.p[Rig.J_HEAD], up, 2.4)
	if awake:
		Ink.form(ci, FEATHER_U, c, fw, up, Pal.FISHER, Pal.DARK, 2.4 * j.s, Vector2(-15.0, 17.0))
	Ink.form(ci, CROWN_U, c, fw, up, Pal.FISHER_B, Pal.DARK, 0.0, Vector2(0.0, 11.0))
	Ink.form(ci, BAND_U, c, fw, up, Pal.FISHER, Pal.FISHER, 0.4 * j.s, Vector2(0.0, 9.0))
	Ink.form(ci, CROWN_U, c, fw, up, Color(0, 0, 0, 0), Pal.DARK, LINE * j.s)
	Ink.form(ci, BRIM_U, c, fw, up, Pal.FISHER_B, Pal.DARK, LINE * j.s, Vector2(0.0, 5.8), 1)


## How long it is.
static func length(awake: bool) -> float:
	return ROD_AWAKE if awake else ROD


## The rod in the fist `h`, its butt along `ang` (0 = down, + = forward), bent by `bend` radians at its tip.
## Returns the tip: whatever hangs on it starts there. `kl` = foreshortening.
static func rod(ci: CanvasItem, h: Vector2, ang: float, bend: float, s: float, awake: bool, kl: float = 1.0) -> Vector2:
	var tip := bend_rod(h, ang, bend, length(awake) * s * kl)
	var d := Vector2(sin(ang), cos(ang))
	var n := Vector2(-d.y, d.x)
	var fat := s * (1.28 if awake else 1.0)
	Ink.form(ci, REEL_U, h, d * s * kl, n * fat, Pal.LIGHT, Pal.DARK, 2.2 * s, Vector2(16.0, 5.0))
	Ink.path(ci, _rod, 4.6 * fat, Pal.DARK, 1.9 * fat, ROD_N)
	Ink.form(ci, GRIP_U, h, d * s * lerpf(0.7, 1.0, kl), n * fat, Pal.FISHER, Pal.DARK, 2.0 * s, Vector2(-4.0, 0.0), 1)
	if awake:
		# two turns of thread where the thin part begins
		Ink.stroke(ci, _rod[4] - (_rod[5] - _rod[3]).normalized() * 3.0 * s, _rod[4] + (_rod[5] - _rod[3]).normalized() * 3.0 * s, 6.4 * s, Pal.FISHER)
	return tip


## The curve alone (also for whoever only needs the tip). The bend grows toward the tip, as a rod's does.
static func bend_rod(h: Vector2, ang: float, bend: float, len_px: float) -> Vector2:
	if _rod.size() != ROD_N:
		_rod.resize(ROD_N)
	var step := len_px / float(ROD_N - 1)
	var at := h
	_rod[0] = h
	for i in range(1, ROD_N):
		var u := (float(i) - 0.5) / float(ROD_N - 1)
		var a := ang + bend * u * u * 1.35
		at += Vector2(sin(a), cos(a)) * step
		_rod[i] = at
	return at


## Up and back over his shoulder the rod runs behind his head: it is drawn before the body then.
static func behind(ang: float) -> bool:
	var a := fposmod(ang, TAU)
	return a > 3.0 and a < 5.0


## A rod that points at the floor points at us on its way round in front of him: it is drawn shorter.
static func short(ang: float) -> float:
	return lerpf(0.42, 1.0, smoothstep(0.12, 1.15, absf(wrapf(ang, -PI, PI))))


## From the tip to the hook. `sag` = px its middle hangs off the straight line, `off` = px from the hook to the
## float, `fill` 0..1.
static func line(ci: CanvasItem, tip: Vector2, at: Vector2, sag: Vector2, off: float, turn: float, fill: float, s: float, bob: float = 1.0) -> void:
	var v := at - tip
	var ln := maxf(v.length(), 0.1)
	var ctrl := tip + v * 0.5 + sag * 2.0
	Ink.bow(ci, tip, ctrl, at, 1.6 * s, Pal.DARK, 1.6 * s, 11)
	hook(ci, at, turn, s)
	var u := clampf(1.0 - off / ln, 0.3, 1.0)
	var c := tip.lerp(ctrl, u).lerp(ctrl.lerp(at, u), u)
	var dir := (ctrl.lerp(at, u) - tip.lerp(ctrl, u)).normalized()
	bobber(ci, c, dir if dir != Vector2.ZERO else Vector2.DOWN, FLOAT_R * s * bob, fill, s)


static func hook(ci: CanvasItem, at: Vector2, turn: float, s: float) -> void:
	var y := Vector2(sin(turn), cos(turn)) * s
	Ink.line_form(ci, HOOK_U, at, Vector2(y.y, -y.x), y, 2.3 * s, Pal.DARK, 1.7 * s)


## The float: a small egg on the line, khaki up to `fill`.
static func bobber(ci: CanvasItem, c: Vector2, along: Vector2, r: float, fill: float, s: float) -> void:
	var by := -along * r
	var bx := Vector2(-by.y, by.x)
	Ink.stroke(ci, c + by * 1.0, c + by * 1.75, 2.0 * s, Pal.DARK)
	Ink.form(ci, FLOAT_U, c, bx, by, Pal.FISHER if fill >= 1.0 else Pal.LIGHT, Pal.DARK, 0.0)
	if fill > 0.02 and fill < 1.0:
		var n := FLOAT_U.size()
		if _clip.size() != n:
			_clip.resize(n)
		var level := lerpf(-1.0, 1.1, fill)
		for i in n:
			_clip[i] = Vector2(FLOAT_U[i].x, minf(FLOAT_U[i].y, level))
		Ink.form(ci, _clip, c, bx, by, Pal.FISHER, Pal.DARK, 0.0, Vector2(0.0, lerpf(-1.0, level, 0.4)))
	Ink.form(ci, FLOAT_U, c, bx, by, Color(0, 0, 0, 0), Pal.DARK, 1.9 * s)


## The fish. `c` = its middle, `fw` = the way its mouth points, `up` = its back (unit vectors), `k` its size
## along and across, `bend` > 0 lifts head and tail. Nothing of it is drawn below `floor_y`: it is still (or
## already) in the water there, and has no line along the cut.
static func fish(ci: CanvasItem, c: Vector2, fw: Vector2, up: Vector2, k: Vector2, bend: float, floor_y: float = INF, lw: float = 3.4) -> void:
	var n := FISH_U.size()
	if _fish.size() != n:
		_fish.resize(n)
		_run.resize(n + 2)
		_part.resize(n)
	var bx := fw * k.x
	var by := up * k.y
	var dry := true
	var lo := INF
	var hi := -INF
	for i in n:
		_fish[i] = _at(FISH_U[i], c, bx, by, bend)
		dry = dry and _fish[i].y <= floor_y
	if dry:
		_fill_part(ci, TAIL_A, TAIL_B - TAIL_A + 1, _at(TAIL_C, c, bx, by, bend))
		_fill_part(ci, TAIL_B, n - TAIL_B + TAIL_A + 1, _at(BODY_C, c, bx, by, bend))
		Ink.loop(ci, _fish, lw, Pal.DARK, n)
	else:
		# where the outline goes through the floor
		var start := -1
		for i in n:
			var p := _fish[i]
			var q := _fish[(i + 1) % n]
			if (p.y > floor_y) != (q.y > floor_y):
				var x := lerpf(p.x, q.x, (floor_y - p.y) / (q.y - p.y))
				lo = minf(lo, x)
				hi = maxf(hi, x)
				if p.y > floor_y:
					start = i
		if start < 0:
			return                       # all of it is under water
		for i in n:
			if _fish[i].y > floor_y:
				_fish[i] = Vector2(clampf(_fish[i].x, lo, hi), floor_y + 0.01)
		var tail := _at(TAIL_C, c, bx, by, bend)
		var body := _at(BODY_C, c, bx, by, bend)
		_fill_part(ci, TAIL_A, TAIL_B - TAIL_A + 1, tail if tail.y < floor_y else Vector2(clampf(tail.x, lo, hi), floor_y))
		_fill_part(ci, TAIL_B, n - TAIL_B + TAIL_A + 1, body if body.y < floor_y else Vector2(clampf(body.x, lo, hi), floor_y))
		# each piece above the floor is one open line
		var m := 0
		for i in n + 1:
			var q := _fish[(start + i) % n]
			if q.y <= floor_y:
				_run[m] = q
				m += 1
			elif m > 0:
				Ink.path(ci, _run, lw, Pal.DARK, lw, m)
				m = 0
	var fat := minf(k.x, k.y)
	_line_on(ci, BELLY_U, c, bx, by, bend, floor_y, 12.0 * fat, 3.0 * fat, Pal.LIGHT)
	for i in BARS_U.size():
		_line_on(ci, BARS_U[i], c, bx, by, bend, floor_y, BARS_W[i] * fat, 1.4 * fat)
	_line_on(ci, UNDER_U, c, bx, by, bend, floor_y, lw * 1.1, lw * 1.9)
	_line_on(ci, GILL_U, c, bx, by, bend, floor_y, lw * 1.25, lw * 0.5)
	_line_on(ci, MOUTH_U, c, bx, by, bend, floor_y, lw * 1.1, lw * 0.6)
	var eye := _at(Vector2(39.0, 7.0), c, bx, by, bend)
	var r := 4.2 * minf(k.x, k.y)
	if eye.y + r < floor_y:
		# a small dark one under a heavy lid: it is not pleased
		Ink.disc(ci, eye, r, Pal.DARK)
		Ink.path(ci, PackedVector2Array([eye - fw * r * 1.7 + up * r * 1.7, eye + fw * r * 0.3 + up * r * 1.5, eye + fw * r * 1.8 + up * r * 0.5]), lw * 0.7, Pal.DARK, lw * 1.0)


## A piece of the fish, `m` points of its outline from `from` on, filled from its own middle: from one middle
## alone a bent tail is not seen, and the fill would run out over the outline.
static func _fill_part(ci: CanvasItem, from: int, m: int, mid: Vector2) -> void:
	var n := _fish.size()
	for i in m:
		_part[i] = _fish[(from + i) % n]
	Ink.poly(ci, _part, mid, Pal.FISHER_B, m, 1)


static func _at(u: Vector2, c: Vector2, bx: Vector2, by: Vector2, bend: float) -> Vector2:
	return c + bx * u.x + by * (u.y + bend * u.x * u.x / 58.0)


static func _line_on(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, bx: Vector2, by: Vector2, bend: float, floor_y: float, w: float, w1: float = -1.0, col: Color = Pal.DARK) -> void:
	var n := pts.size()
	if _mark.size() < n:
		_mark.resize(n)
	for i in n:
		_mark[i] = _at(pts[i], c, bx, by, bend)
		if _mark[i].y >= floor_y - 1.0:
			return
	Ink.path(ci, _mark, w, col, w1 if w1 >= 0.0 else w, n)


## The net spread out: `rx`, `ry` px, turned by `turn`.
static func net(ci: CanvasItem, c: Vector2, rx: float, ry: float, turn: float, lw: float = 2.4) -> void:
	var a := Vector2.from_angle(turn)
	var bx := Vector2(a.x * rx, a.y * ry)
	var by := Vector2(-a.y * rx, a.x * ry)
	for l in MESH_U:
		Ink.line_form(ci, l, c, bx, by, lw * 0.8, Pal.FISHER, lw * 0.8)
	Ink.form(ci, RIM_U, c, bx, by, Color(0, 0, 0, 0), Pal.DARK, lw * 1.25)


## The net thrown over somebody at the floor point `c`: `w` px to each side, `h` px high.
static func heap(ci: CanvasItem, c: Vector2, w: float, h: float, lw: float = 2.4) -> void:
	var bx := Vector2(w, 0.0)
	var by := Vector2(0.0, -h)
	for l in HEAP_L:
		Ink.line_form(ci, l, c, bx, by, lw * 0.8, Pal.FISHER, lw * 0.8)
	Ink.form(ci, HEAP_U, c, bx, by, Color(0, 0, 0, 0), Pal.DARK, lw * 1.25)
