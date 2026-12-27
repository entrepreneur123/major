class_name WalkTrail
extends RefCounted
## What the hero leaves behind as he walks (Skins: TRAIL). A picture only: nothing of the fight reads it, and its
## chances come from G.rng_fx, so a run plays out the same with it and without it.
##
##   trail_shadow    grey copies of himself, the older the paler           trail_rainbow   copies in a run of colours,
##   trail_paw       a cat's paw at every footfall                                         each goes out in a spatter
##   trail_leaf      leaves whirled up behind his heels                    trail_splash    a puddle at every footfall
##   trail_bolt      cracks that jump along his way and from his heels
##
## It lies on the bare floor under every body and every warning (Player.TrailMark, z -6), so it can hide nothing.
## The drawings are the brush book "skins" (tools/fx/skins.py). WHAT IT COSTS: a drawing is one quad of the running
## batch, a copy of him about 50 (80 with its edge); no draw call of its own. MARKS / COPIES are all there ever is,
## made once: a new one takes the place of the oldest. With "reduce effects" on there are about half as many.

const MARKS := 14
const COPIES := 5
const FAST := 90.0            # px/s: below this he is not walking, he is being placed
const AIR := 14.0             # px off the floor: in a leap he leaves neither copies nor leaves (they would hang there)
const LEAP := 120.0           # px in one tick: he was put somewhere else, nothing is drawn from there to here
const WAY := 10               # places of his way that are remembered, 18 px apart (the cracks run back along them)
const STRIDE := 104.0         # px without a footfall after which one is made up (a job that glides, a dash)

enum { SHADOW, PAW, LEAF, SPLASH, BOLT, RAINBOW }
enum { M_PAW, M_LEAF, M_SPLASH, M_CRACK, M_FORK, M_FLECK }

const KIND := {&"trail_shadow": SHADOW, &"trail_paw": PAW, &"trail_leaf": LEAF, &"trail_splash": SPLASH, &"trail_bolt": BOLT, &"trail_rainbow": RAINBOW}

# How long each drawing of a run stands, seconds.
const PAW_T: Array[float] = [0.05, 0.85, 0.07, 0.07]
const SPLASH_T: Array[float] = [0.04, 0.07, 0.07, 0.07, 0.06]
const CRACK_T: Array[float] = [0.05, 0.05, 0.05]
const FORK_T: Array[float] = [0.05, 0.05]
const FLECK_T: Array[float] = [0.04, 0.05, 0.05, 0.05]
const LEAF_END_T: Array[float] = [0.16, 0.07, 0.07]       # after it has settled
const LEAF_TURN := 0.062                                   # one drawing of a leaf in the air

const SHADOW_GAP := 34.0      # px between two copies
const STACK_GAP := 42.0       # ... when he goes up or down, whatever the kind: there they stand on top of each other
const EDGE := 2.4             # px of bare floor around such a copy, so that two that overlap stay two (side by side they are clear
                              # without, and the edge would only cut the hands of the one behind to crumbs)
const SHADOW_LIFE := 0.5
const SHADOW_TONE: Array[float] = [0.36, 0.27, 0.20, 0.14]       # how much ink, over its life
const RAINBOW_GAP := 27.0
const RAINBOW_LIFE := 0.56
const RAINBOW_TONE: Array[float] = [0.96, 0.92, 0.88, 0.84]      # how much of its colour: full to the end, pale it would be pastel, and its violet a pink


## One thing lying about. Not all of it is used by all kinds.
class Mark:
	var kind := -1                    # -1 = free
	var p := Vector2.ZERO             # where on the floor ...
	var h := 0.0                      # ... and how high above it
	var q := Vector2.ZERO             # a crack: its other end
	var v := Vector2.ZERO             # a leaf: how it drifts over the floor ...
	var vh := 0.0                     # ... and up
	var dir := Vector2.RIGHT          # which way it points
	var ang := 0.0
	var spin := 0.0
	var t := 0.0
	var end := -1.0                   # a leaf: when it came to lie (-1 = in the air)
	var hops := 0
	var r := 10.0
	var hand := 0
	var flip := false
	var col := Color.BLACK


## One copy of him.
class Copy:
	var j := Rig.Joints.new()
	var on := false
	var p := Vector2.ZERO
	var facing := 1.0
	var size := 1.0
	var t := 0.0
	var n := 0                        # how many there were before it: its colour
	var edge := 0.0


var id: StringName
var kind: int = -1
var _marks: Array[Mark] = []
var _m := 0                           # the next place of _marks (so _m, _m + 1 ... is oldest to newest)
var _copies: Array[Copy] = []
var _c := 0
var _n := 0
var _live := 0
var _last := Vector2.INF              # where he was on the last tick
var _gone := 0.0                      # px walked since the last copy / leaf / crack
var _stride := 0.0                    # px walked since the last footfall
var _up := PackedByteArray([0, 0])    # that foot is off the floor (front, back)
var _side := 0                        # left or right of his line: the prints take turns
var _way := PackedVector2Array()      # the last places of his way, newest first, 18 px apart
var _way_n := 0
var _way_d := 0.0

static var _paw: Brush.Art = null
static var _leaf: Brush.Art = null
static var _leaf_end: Brush.Art = null
static var _splash: Brush.Art = null
static var _crack: Brush.Art = null
static var _fork: Brush.Art = null
static var _fleck: Brush.Art = null


func _init(skin: StringName) -> void:
	id = skin
	kind = KIND.get(skin, -1)
	_art()
	if kind == SHADOW or kind == RAINBOW:
		for i in COPIES:
			_copies.append(Copy.new())
	if kind != SHADOW and kind >= 0:
		for i in MARKS:
			_marks.append(Mark.new())
	_way.resize(WAY)


## Does it use drawings of the brush book "skins"? (The shadow is copies of him alone: the Rig draws them.)
static func brushed(skin: StringName) -> bool:
	return KIND.has(skin) and KIND[skin] != SHADOW


static func _art() -> void:
	if _paw == null:
		_paw = Brush.art(&"skins", &"paw")
		_leaf = Brush.art(&"skins", &"leaf")
		_leaf_end = Brush.art(&"skins", &"leafend")
		_splash = Brush.art(&"skins", &"splash")
		_crack = Brush.art(&"skins", &"crack")
		_fork = Brush.art(&"skins", &"fork")
		_fleck = Brush.art(&"skins", &"fleck")


func clear() -> void:
	for m in _marks:
		m.kind = -1
	for c in _copies:
		c.on = false
	_live = 0
	_cut()


## He is somewhere else now: his way begins anew. What lies on the floor runs out by itself.
func _cut() -> void:
	_last = Vector2.INF
	_gone = 0.0
	_stride = 0.0
	_way_n = 0
	_way_d = 0.0
	_up[0] = 0
	_up[1] = 0


func alive() -> bool:
	return _live > 0


## One step of the world's clock. `pos` / `z` / `facing` / `size` = where and how he is drawn, `vel` in px/s.
func tick(dt: float, pos: Vector2, j: Rig.Joints, z: float, facing: float, size: float, vel: Vector2, on: bool) -> void:
	if dt <= 0.0 or kind < 0:
		return
	if _live > 0:
		_age(dt)
	if not on or _last.x == INF or pos.distance_squared_to(_last) > LEAP * LEAP:
		_cut()
		if on:
			_last = pos
		return
	var step := pos.distance_to(_last)
	_last = pos
	var speed := vel.length()
	if speed < FAST or step < 0.2:
		_way_n = 0
		_up[0] = 0
		_up[1] = 0
		return
	var dir := vel / speed
	var few := Save.reduce_fx
	# (a job leaps in its pose, or by z: what counts is the foot that is nearer the floor)
	var low := z - maxf(j.p[Rig.J_FT_F].y, j.p[Rig.J_FT_B].y) * size < AIR
	_gone += step
	match kind:
		SHADOW:
			if _gone >= lerpf(SHADOW_GAP, STACK_GAP, absf(dir.y)) * (2.0 if few else 1.0) and low:
				_gone = 0.0
				_copy(pos + Vector2(0.0, -z), j, facing, size, EDGE if absf(dir.y) > 0.6 else 0.0)
		RAINBOW:
			if _gone >= lerpf(RAINBOW_GAP, STACK_GAP, absf(dir.y)) * (2.0 if few else 1.0) and low:
				_gone = 0.0
				_copy(pos + Vector2(0.0, -z), j, facing, size, EDGE if absf(dir.y) > 0.6 else 0.0)
		LEAF:
			if _gone >= (56.0 if few else 28.0) and low:
				_gone = 0.0
				_blow(pos, dir, size)
		BOLT:
			_track(pos, step)
			if _gone >= (34.0 if few else 16.0) and _way_n > 2:
				_gone = 0.0
				_jump(pos, dir, z)
	if kind == PAW or kind == SPLASH or kind == BOLT:
		_feet(pos, j, z, facing, size, dir, step)


# --- his feet --------------------------------------------------------------------------------------------

## A foot that was off the floor and is on it again has just come down there.
func _feet(pos: Vector2, j: Rig.Joints, z: float, facing: float, size: float, dir: Vector2, step: float) -> void:
	_stride += step
	if z > 6.0:
		return
	for k in 2:
		var f := j.p[Rig.J_FT_F if k == 0 else Rig.J_FT_B]
		if f.y < -4.0:
			_up[k] = 1
		elif _up[k] == 1 and f.y > -1.6:
			_up[k] = 0
			_fall(Vector2(f.x * facing * size, 0.0), pos, dir, size)
	if _stride > STRIDE:
		_fall(Vector2.ZERO, pos, dir, size)


## `off` = where his foot is, from him.
func _fall(off: Vector2, pos: Vector2, dir: Vector2, size: float) -> void:
	if _stride < (38.0 if kind != BOLT else 50.0) * (2.0 if Save.reduce_fx and kind != PAW else 1.0):
		return                         # quick little steps: not every one of them
	_stride = 0.0
	_side = 1 - _side                  # (not the foot itself: of quick steps it can be the same one every time)
	var m := _mark()
	m.flip = G.rng_fx.randf() < 0.5
	m.hand = G.rng_fx.randi() & 3
	match kind:
		PAW:
			m.kind = M_PAW
			# He is drawn from the side, so the feet of one who goes up or down the court land beside his line; a cat's
			# do not: the prints stay on it, one a little left, one a little right
			m.p = pos + Vector2(off.x * absf(dir.x), 0.0) + Vector2(-dir.y, dir.x) * (4.6 if _side == 0 else -4.6) * size
			m.dir = dir.rotated(G.rng_fx.randf_range(-0.12, 0.12))
			m.r = 10.5 * size
		SPLASH:
			m.kind = M_SPLASH
			m.p = pos + off + Vector2(3.0 * signf(off.x), 1.5)
			m.r = 20.0 * size * G.rng_fx.randf_range(0.9, 1.08)
		BOLT:
			m.kind = M_FORK
			m.p = pos + off * 0.8
			m.flip = dir.x < 0.0
			m.r = 25.0 * size


# --- what else he stirs up ----------------------------------------------------------------------------------

## A leaf off the floor behind his heels: up, and a little along with him.
func _blow(pos: Vector2, dir: Vector2, size: float) -> void:
	var g := G.rng_fx
	var m := _mark()
	m.kind = M_LEAF
	m.p = pos - dir * g.randf_range(4.0, 16.0) + Vector2(-dir.y, dir.x) * g.randf_range(-9.0, 9.0)
	m.h = g.randf_range(1.0, 9.0)
	m.v = dir * g.randf_range(20.0, 100.0) + Vector2(-dir.y, dir.x) * g.randf_range(-46.0, 46.0)
	m.vh = g.randf_range(105.0, 205.0)
	m.ang = g.randf_range(-PI, PI)
	m.spin = g.randf_range(3.0, 7.5) * (1.0 if g.randf() < 0.5 else -1.0)
	m.end = -1.0
	m.hops = 0
	m.t = g.randf_range(0.0, 0.3)      # (they do not all begin with the same side up)
	m.r = g.randf_range(9.0, 12.0) * size
	m.hand = g.randi() & 1
	m.flip = g.randf() < 0.5


## Remember where he went, so that a crack can run back along it.
func _track(pos: Vector2, step: float) -> void:
	_way_d += step
	if _way_n > 0 and _way_d < 18.0:
		return
	_way_d = 0.0
	for i in range(WAY - 1, 0, -1):
		_way[i] = _way[i - 1]
	_way[0] = pos
	_way_n = mini(_way_n + 1, WAY)


## A crack between two places of his way, 54 px apart: from his heels back, the next one from there on back, the third
## from there: it runs away behind him, link by link, and begins anew.
func _jump(pos: Vector2, dir: Vector2, z: float) -> void:
	var g := G.rng_fx
	var side := Vector2(-dir.y, dir.x)
	_n += 1
	var a := (_n % 3) * 3
	if a > _way_n - 3:
		a = 0
	var b := mini(a + 3, _way_n - 1)
	var m := _mark()
	m.kind = M_CRACK
	m.p = _way[b] + side * g.randf_range(-9.0, 9.0) + Vector2(0.0, -4.0)
	m.q = (_way[a] if a > 0 else pos - dir * 6.0) + side * g.randf_range(-7.0, 7.0) + Vector2(0.0, -4.0 - z)
	m.hand = g.randi() & 3
	m.flip = g.randf() < 0.5


func _mark() -> Mark:
	var m := _marks[_m]
	_m = (_m + 1) % MARKS
	if m.kind < 0:
		_live += 1
	m.t = 0.0
	m.h = 0.0
	return m


func _copy(at: Vector2, j: Rig.Joints, facing: float, size: float, edge: float) -> void:
	var most := COPIES if kind == RAINBOW else 4
	if Save.reduce_fx:
		most = (most + 1) / 2
	var c := _copies[_c]
	_c = (_c + 1) % most
	if c.on:
		_out(c)
	c.on = true
	_live += 1
	c.j.copy_from(j)
	c.p = at
	c.facing = facing
	c.size = size
	c.t = 0.0
	c.edge = edge
	c.n = _n
	_n += 1


## A copy is gone. One of the rainbow's bursts where it stood: at the chest, and at the feet.
func _out(c: Copy) -> void:
	c.on = false
	_live -= 1
	if kind != RAINBOW:
		return
	for i in (1 if Save.reduce_fx else 2):
		var m := _mark()
		m.kind = M_FLECK
		m.p = c.p + Vector2(c.j.p[Rig.J_NECK if i == 0 else Rig.J_FT_B].x * c.facing, c.j.p[Rig.J_NECK if i == 0 else Rig.J_FT_B].y) * c.size
		m.col = Pal.BODY_RAINBOW[c.n % Pal.BODY_RAINBOW.size()]
		m.r = (19.0 if i == 0 else 14.0) * c.size
		m.ang = G.rng_fx.randf_range(-PI, PI)
		m.hand = G.rng_fx.randi() & 1


# --- time -----------------------------------------------------------------------------------------------------

## Which drawing of a run stands at `t` (-1 = it is over).
static func _frame(run: Array[float], t: float) -> int:
	for i in run.size():
		t -= run[i]
		if t < 0.0:
			return i
	return -1


func _age(dt: float) -> void:
	for m in _marks:
		if m.kind < 0:
			continue
		m.t += dt
		var over := false
		match m.kind:
			M_PAW: over = _frame(PAW_T, m.t * (1.7 if Save.reduce_fx else 1.0)) < 0
			M_SPLASH: over = _frame(SPLASH_T, m.t) < 0
			M_CRACK: over = _frame(CRACK_T, m.t) < 0
			M_FORK: over = _frame(FORK_T, m.t) < 0
			M_FLECK: over = _frame(FLECK_T, m.t) < 0
			M_LEAF:
				if m.end >= 0.0:
					over = _frame(LEAF_END_T, m.t - m.end) < 0
				else:
					_fly(m, dt)
		if over:
			m.kind = -1
			_live -= 1
	var life := RAINBOW_LIFE if kind == RAINBOW else SHADOW_LIFE
	for c in _copies:
		if c.on:
			c.t += dt
			if c.t >= life:
				_out(c)


## A leaf in the air: it goes up fast and comes down slowly, swinging from side to side; it touches down, hops once
## and lies.
func _fly(m: Mark, dt: float) -> void:
	m.vh = maxf(m.vh - 620.0 * dt, -92.0)
	m.h += m.vh * dt
	var air := exp(-2.6 * dt)
	m.v *= air
	m.p += m.v * dt
	if m.vh < 0.0:
		m.p.x += sin(m.t * 11.0 + float(m.hand) * 2.0) * 38.0 * dt
	m.ang += m.spin * dt
	if m.h > 0.0:
		return
	m.h = 0.0
	if m.hops == 0:
		m.hops = 1
		m.vh = 74.0
		m.v *= 0.6
	else:
		m.end = m.t


# --- the picture ------------------------------------------------------------------------------------------------

## Draw it: a point p of the world lands on `at` + p x `s`.
func paint(ci: CanvasItem, at: Vector2, s: float = 1.0) -> void:
	if _live <= 0:
		return
	var n := _copies.size()
	if n > 0:
		var life := RAINBOW_LIFE if kind == RAINBOW else SHADOW_LIFE
		var moved := false
		# The one further down stands nearer to us and lies on top, so that every head stays whole when he goes up. (Seen
		# from the first and the last of them: they are in a row.) Side by side the newest lies on top.
		var first := _end(1)
		var last := _end(-1)
		var up := first != null and last.p.y < first.p.y - 12.0
		for i in n:
			var c := _oldest(n - 1 - i if up else i)
			if c != null:
				_figure(ci, c.j, at + c.p * s, Vector2(c.facing * c.size * s, c.size * s), kind, c.t / life, c.n, c.edge)
				moved = true
		if moved:
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var k := _marks.size()
	for i in k:
		var m := _marks[(_m + i) % k]
		match m.kind:
			M_PAW: Brush.put(ci, _paw, _frame(PAW_T, m.t * (1.7 if Save.reduce_fx else 1.0)), m.hand, at + m.p * s, m.dir, m.r * s, Pal.TRAIL_PAW, Brush.PLAIN, 1.0, m.flip)
			M_LEAF: _paint_leaf(ci, m, at, s)
			M_SPLASH: _side_on(ci, _splash, _frame(SPLASH_T, m.t), m.hand, at + m.p * s, m.r * s, Pal.TRAIL_WATER, m.flip)
			M_CRACK: _bolt(ci, _frame(CRACK_T, m.t), m.hand, at + m.p * s, at + m.q * s, m.flip)
			M_FORK: _side_on(ci, _fork, _frame(FORK_T, m.t), m.hand, at + m.p * s, m.r * s, Pal.TRAIL_BOLT, m.flip)
			M_FLECK: Brush.put(ci, _fleck, _frame(FLECK_T, m.t), m.hand, at + m.p * s, Vector2(cos(m.ang), sin(m.ang)), m.r * s, m.col)


## The i-th oldest copy that is there (null = none).
func _oldest(i: int) -> Copy:
	var most := COPIES if kind == RAINBOW else 4
	if Save.reduce_fx:
		most = (most + 1) / 2
	if i >= most:
		return null
	var c := _copies[(_c + i) % most]
	return c if c.on else null


## The oldest copy there is (step 1) or the newest (step -1).
func _end(step: int) -> Copy:
	var i := 0 if step > 0 else _copies.size() - 1
	while i >= 0 and i < _copies.size():
		var c := _oldest(i)
		if c != null:
			return c
		i += step
	return null


## A copy of him, u = 0 (just left behind) .. 1 (gone): it pales in steps, and on its last step the line runs thin.
static func _figure(ci: CanvasItem, j: Rig.Joints, at: Vector2, scale: Vector2, how: int, u: float, n: int, edge: float) -> void:
	var tone := RAINBOW_TONE if how == RAINBOW else SHADOW_TONE
	var i := clampi(int(u * float(tone.size())), 0, tone.size() - 1)
	var c := Pal.BODY_RAINBOW[n % Pal.BODY_RAINBOW.size()] if how == RAINBOW else Pal.DARK
	var pen := Rig.LW * (1.0 if u < 0.88 else 0.62)
	ci.draw_set_transform(at, 0.0, scale)
	Rig.draw(ci, j, Pal.tint(c, tone[i]), Pal.LIGHT, edge, Color(0, 0, 0, 0), pen, Rig.HEAD_FILL)


## A drawing seen from the side: it stands upright on its spot, mirrored or not.
static func _side_on(ci: CanvasItem, a: Brush.Art, f: int, hand: int, at: Vector2, r: float, col: Color, flip: bool) -> void:
	Brush.stamp(ci, a, f, hand, at, Vector2(-r if flip else r, 0.0), Vector2(0.0, r), col)


static func _paint_leaf(ci: CanvasItem, m: Mark, at: Vector2, s: float) -> void:
	var p := at + (m.p + Vector2(0.0, -m.h)) * s
	if m.end >= 0.0:
		_side_on(ci, _leaf_end, _frame(LEAF_END_T, m.t - m.end), m.hand, p, m.r * s, Pal.TRAIL_LEAF, m.flip)
	else:
		Brush.put(ci, _leaf, int(m.t / LEAF_TURN) % 6, m.hand, p, Vector2(cos(m.ang), sin(m.ang)), m.r * s, Pal.TRAIL_LEAF, Brush.PLAIN, 1.0, m.flip)


## A crack from `a` to `b`, as heavy as it is long (within reason).
static func _bolt(ci: CanvasItem, f: int, hand: int, a: Vector2, b: Vector2, flip: bool) -> void:
	var w := a.distance_to(b) * 0.40
	Brush.line(ci, _crack, f, hand, b if flip else a, a if flip else b, w, Pal.TRAIL_BOLT)


# --- the wardrobe's tile --------------------------------------------------------------------------------------------

const ICON_SPLASH_T: Array[float] = [0.10, 0.55, 0.30, 0.20, 0.16]

static var _pose := PackedFloat32Array()
static var _js: Array[Rig.Joints] = []


## A small picture of the trail by itself, as large as `r` allows. `t` = seconds for one that moves, below 0 for a still one.
static func icon(ci: CanvasItem, id_: StringName, r: Rect2, t: float) -> void:
	var how: int = KIND.get(id_, -1)
	if how < 0:
		return
	_art()
	var u := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var time := maxf(t, 0.0)
	match how:
		SHADOW, RAINBOW:
			if _js.is_empty():
				_pose = Rig.new_pose()
				for i in 3:
					_js.append(Rig.Joints.new())
			var s := u * 0.0074
			for i in 3:
				# three moments of one run, the first of them furthest back
				Rig.run(_pose, Rig.STANCE, 2.05 + 0.62 * float(i) + time * 3.0)
				Rig.solve(_pose, _js[i], 1.0, 0.0)
				var at := c + Vector2((float(i) - 1.0) * 27.0 * s - 0.04 * u, 51.0 * s)
				_figure(ci, _js[i], at, Vector2(s, s), how, 0.60 - 0.28 * float(i), i + int(time * 2.0), 0.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if how == RAINBOW:
				Brush.put(ci, _fleck, 1 + int(time * 8.0) % 2, 1, c + Vector2(-0.35, -0.34) * u, Vector2(0.94, 0.34), u * 0.13, Pal.BODY_RAINBOW[(4 + int(time * 2.0)) % 5])
		PAW:
			# up to the right: left, right, left
			var d := Vector2(0.64, -0.77)
			for i in 3:
				var off := -0.07 if i % 2 == 0 else 0.07
				Brush.put(ci, _paw, 1, i, c + (d * (float(i) - 1.0) * 0.33 + Vector2(0.77, 0.64) * off + Vector2(0.0, 0.03)) * u, d.rotated(-0.1 if i % 2 == 0 else 0.12), u * 0.21, Pal.TRAIL_PAW, Brush.PLAIN, 1.0, i % 2 == 1)
		LEAF:
			var f := int(time / 0.16)
			Brush.put(ci, _leaf, f % 6, 0, c + Vector2(0.10, -0.20) * u, Vector2(0.86, -0.5), u * 0.30, Pal.TRAIL_LEAF)
			Brush.put(ci, _leaf, (f + 1) % 6, 1, c + Vector2(-0.23, 0.10) * u, Vector2(-0.45, -0.89), u * 0.22, Pal.TRAIL_LEAF)
			Brush.put(ci, _leaf, (f + 5) % 6, 0, c + Vector2(0.20, 0.27) * u, Vector2(0.96, 0.28), u * 0.23, Pal.TRAIL_LEAF)
		SPLASH:
			# the crown stands longest: it is what the thing is known by
			_side_on(ci, _splash, 1 if t < 0.0 else _frame(ICON_SPLASH_T, fposmod(time, 1.3)), 0, c + Vector2(0.0, 0.24) * u, u * 0.34, Pal.TRAIL_WATER, false)
		BOLT:
			var k := int(time / 0.24)
			_bolt(ci, k % 2, k, c + Vector2(-0.46, 0.20) * u, c + Vector2(0.42, -0.26) * u, false)
			_bolt(ci, (k + 1) % 2, k + 1, c + Vector2(-0.30, 0.42) * u, c + Vector2(0.44, 0.16) * u, false)
