extends RefCounted
## 낚시꾼 — his hat and his rod, and what comes out of the water: the fish and the net. All static: the job,
## the job that took one of his legacies, the cards and the effects draw the same things.
##
## Hat and rod: every shape is one smooth outline authored in its own small space and laid on a basis of two axes; the
## fish and the net are brush drawings, bent in shared buffers. Nothing here allocates per frame. White, the pale khaki
## and the khaki of the job, one ink line. The face stays free.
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

# --- what comes out of the water (tools/fx/jobs/_sea.py) ----------------------------------------------------------------------
## Each is one drawing, lying straight with its mouth to the right. fish() lays it along its back, so it bends as
## softly as the pose asks: no second drawing for a bend. Frame 0 = its mouth open, 1 = shut, 2 = the slap (its face only;
## the puffer is slim, fat and round instead).
enum { CARP, CATFISH, PUFFER, SWORD, BOOT }
static var A_CATCH: Array[Brush.Art] = [Brush.art(&"fisher", &"carp"), Brush.art(&"fisher", &"catfish"), Brush.art(&"fisher", &"puffer"),
	Brush.art(&"fisher", &"sword"), Brush.art(&"fisher", &"boot")]
static var A_MINNOW := Brush.art(&"fisher", &"minnow")
const TONE: Array = [[Pal.FISHER, Pal.BATTER], [Pal.KNIGHT, Pal.FIREMAN], [Pal.SHOE_RUBBER, Pal.MAGE_ICE], [Pal.BODY_SKY, Pal.PIRATE], [Pal.BODY_GREEN, Pal.FISHER]]
const LOW: Array[float] = [25.0, 21.0, 34.0, 17.0, 36.0]        # px from its middle to its belly
const MOUTH: Array[float] = [54.0, 58.0, 39.0, 48.0, 47.0]      # and to the end of his line
const SOFT: Array[float] = [1.0, 1.0, 0.6, 0.85, 0.5]           # how much of a bend it takes
const R := 50.0                                                 # radius 1 of all these drawings, px
const BONES := 13
static var _top: PackedVector2Array = PackedVector2Array()      # its back and its belly, from the tail to the mouth
static var _low: PackedVector2Array = PackedVector2Array()
static var cut: Vector2 = Vector2.ZERO                          # where the one drawn last ends at the floor: from x to x (0, 0 = nowhere),
static var cut_head: bool = false                               # and whether it is its head that is under
static var _was: int = -1
static var _bit_was: int = -1

# --- the net: cords, and nothing between them ------------------------------------------------------------------------------------
static var A_OPEN := Brush.art(&"fisher", &"net_open")          # thrown, seen from above: small, half, whole
static var A_LIE := Brush.art(&"fisher", &"net_lie")            # over them: one, a heap, a row
static var A_BUNCH := Brush.art(&"fisher", &"net_bunch")        # in his hand; drawn up
## What else was in the water, and hangs in it.
static var A_BIT: Array[Brush.Art] = [Brush.art(&"fisher", &"in_weed"), Brush.art(&"fisher", &"in_crab"), Brush.art(&"fisher", &"in_shoe"), Brush.art(&"fisher", &"in_patch")]
const BIT_TONE: Array[Color] = [Pal.TRAIL_LEAF, Pal.MAGE_ICE, Pal.BATTER, Pal.FISHER_B]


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


## Another one than the last time.
static func another() -> int:
	_was = (_was + 1 + G.rng_fx.randi() % (A_CATCH.size() - 1)) % A_CATCH.size()
	return _was


static func another_bit() -> int:
	_bit_was = (_bit_was + 1 + G.rng_fx.randi() % (A_BIT.size() - 1)) % A_BIT.size()
	return _bit_was


## One of them. `c` = its middle, side = +1: its mouth points right. tail, mid, head = how far those parts of it point up
## (radians). size = along and across. Nothing of it is drawn below `floor_y`: it is still (or already) in the water there.
static func fish(ci: CanvasItem, a: Brush.Art, frame: int, c: Vector2, side: float, tail: float, mid: float, head: float, size: Vector2, col: Color, floor_y: float = INF) -> void:
	cut = Vector2.ZERO
	if a == null or Brush.away(a):
		return
	if _top.size() != BONES:
		_top.resize(BONES)
		_low.resize(BONES)
	var k := clampi(frame, 0, a.frames - 1) * 8
	var h := (BONES - 1) / 2
	var up := a.at[k + 5] * R * size.y
	var dn := a.at[k + 7] * R * size.y
	# out from the middle, first to the mouth, then to the tail
	for turn in 2:
		var way := 1 - 2 * turn
		var step := (a.at[k + 6] if way > 0 else a.at[k + 4]) * R * size.x / float(h)
		var q := c
		for i in h + 1:
			var u := float(i) / float(h)
			if i > 0:
				var v := u - 0.5 / float(h)
				var b := lerpf(mid, head, v) if way > 0 else lerpf(mid, tail, v * sqrt(v))
				q += Vector2(cos(b) * side, -sin(b)) * step
			var g := lerpf(mid, head, u) if way > 0 else lerpf(mid, tail, u * sqrt(u))
			var n := Vector2(sin(g) * side, cos(g))
			_top[h + i * way] = q + n * up
			_low[h + i * way] = q + n * dn
	var t := Vector2(0.0, float(BONES - 1))
	var l := t
	if floor_y != INF:
		t = _dry(_top, floor_y)
		l = _dry(_low, floor_y)
		if t.y <= t.x or l.y <= l.x:
			return
		cut_head = t.y < float(BONES - 1) or l.y < float(BONES - 1)
		if cut_head:
			cut = Vector2(_on(_top, t.y).x, _on(_low, l.y).x)
		elif t.x > 0.0 or l.x > 0.0:
			cut = Vector2(_on(_top, t.x).x, _on(_low, l.x).x)
	Brush._open(a, frame, 0, col, Brush.PLAIN)
	for i in BONES - 1:
		var t0 := clampf(float(i), t.x, t.y)
		var t1 := clampf(float(i + 1), t.x, t.y)
		var l0 := clampf(float(i), l.x, l.y)
		var l1 := clampf(float(i + 1), l.x, l.y)
		if t1 > t0 or l1 > l0:
			_corner(0, _top, t0, Brush._v0)
			_corner(1, _top, t1, Brush._v0)
			_corner(2, _low, l1, Brush._v1)
			_corner(3, _low, l0, Brush._v1)
			ci.draw_primitive(Brush._p, Brush._c, Brush._uv)


static func _on(edge: PackedVector2Array, at: float) -> Vector2:
	var j := mini(int(at), BONES - 2)
	return edge[j].lerp(edge[j + 1], at - float(j))


static func _corner(i: int, edge: PackedVector2Array, at: float, v: float) -> void:
	Brush._p[i] = _on(edge, at)
	Brush._uv[i] = Vector2(lerpf(Brush._u0, Brush._u1, at / float(BONES - 1)), v)


## From where to where along it an edge is above the floor (y <= x: nowhere).
static func _dry(edge: PackedVector2Array, floor_y: float) -> Vector2:
	var a := -1
	var b := -1
	for i in BONES:
		if edge[i].y <= floor_y:
			if a < 0:
				a = i
			b = i
	if a < 0:
		return Vector2.ZERO
	var out := Vector2(float(a), float(b))
	if a > 0:
		out.x -= (floor_y - edge[a].y) / (edge[a - 1].y - edge[a].y)
	if b < BONES - 1:
		out.y += (floor_y - edge[b].y) / (edge[b + 1].y - edge[b].y)
	return out


## The net spread out, seen from above: its leads lie on `rx`, `ry`. open = 0..1 of what it can reach.
static func net(ci: CanvasItem, c: Vector2, rx: float, ry: float, turn: float, open: float) -> void:
	var a := Vector2.from_angle(turn)
	Brush.stamp(ci, A_OPEN, 0 if open < 0.42 else (1 if open < 0.76 else 2), 0, c, Vector2(a.x * rx, a.y * ry), Vector2(-a.y * rx, a.x * ry), Pal.FISHER)


const LIE_W: Array[float] = [50.0, 84.0, 124.0]     # what each was drawn for
const LIE_H: Array[float] = [128.0, 158.0, 134.0]
const LIE_N := 9


## Which of them lies over something `w` px to each side and `h` high: the one that is stretched the least.
static func lie_of(w: float, h: float) -> int:
	var best := 0
	var least := INF
	for i in LIE_W.size():
		var off := absf(log(w / LIE_W[i])) + absf(log(h / LIE_H[i]))
		if off < least:
			least = off
			best = i
	return best


## The net over them, its near rim at the floor point `c`: `w` px to each side, `h` px high. `lean` = px its top leans over, `pull` =
## px they push it out, now here, now there, `t` = when.
static func lie(ci: CanvasItem, which: int, c: Vector2, w: float, h: float, lean: float, pull: float, t: float) -> void:
	var a := A_LIE
	if a == null or Brush.away(a):
		return
	var k := which * 8
	var kx := w / LIE_W[which] * 100.0
	var ky := h / LIE_H[which] * 100.0
	Brush._open(a, which, 0, Pal.FISHER, Brush.PLAIN)
	var y0 := c.y + a.at[k + 5] * ky
	var y1 := c.y + a.at[k + 7] * ky
	for i in LIE_N:
		var u := float(i) / float(LIE_N - 1)
		var x := c.x + lerpf(a.at[k + 4], a.at[k + 6], u) * kx
		var out := pull * (sin(t * 17.0 + u * 7.0) + 0.7 * sin(t * 11.0 - u * 12.0))
		Brush._to(ci, Vector2(x + lean + out * 0.6 * (2.0 * u - 1.0), y0 + out), Vector2(x, y1), u, i == 0)


## All of it hanging from the point `at` along `dir`.
static func bunch(ci: CanvasItem, frame: int, at: Vector2, dir: Vector2, k: float) -> void:
	Brush.stamp(ci, A_BUNCH, frame, 0, at, Vector2(dir.y, -dir.x) * (R * k), dir * (R * k), Pal.FISHER)


## What hangs in it, held at `at`, swung by `swing` radians.
static func bit(ci: CanvasItem, which: int, at: Vector2, swing: float, k: float, t: float) -> void:
	var y := Vector2(sin(swing), cos(swing)) * (R * k)
	Brush.stamp(ci, A_BIT[which], int(t * 6.0) % 2, 0, at, Vector2(y.y, -y.x), y, BIT_TONE[which])
