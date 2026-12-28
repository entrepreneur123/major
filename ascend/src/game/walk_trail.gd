class_name WalkTrail
extends RefCounted
## What the hero leaves behind as he walks (Skins: TRAIL). A picture only: nothing of the fight reads it, and its
## chances come from G.rng_fx, so a run plays out the same with it and without it.
##
##   copies of him       trail_shadow: grey, the older the paler · trail_rainbow: a run of colours, each goes out in a spatter
##   at every footfall   trail_paw · trail_splash · trail_dust
##   whirled up          trail_leaf · trail_petal · trail_cash     they fly up behind his heels, come down swinging and lie
##   on their way up     trail_note · trail_bubble · trail_heart   until they burst
##   down on him         trail_snow
##   along his way       trail_bolt: cracks that jump along it and from his heels · trail_brush: one pull of a wide brush
##   on their own        trail_plane: paper planes that glide after him · trail_firework: a rocket from his heel, it bursts
##   behind him in a row trail_duck: five ducklings on his very path · trail_wisp: three ghost lights
##
## It lies on the bare floor under every body and every warning (Player.TrailMark, z -6), so it can hide nothing.
## Three seconds after he stops nothing of it is left.
## The drawings are in the brush book "cards" (tools/fx/skins.py). WHAT IT COSTS: a drawing is one quad of the running
## batch, a copy of him about 50 (80 with its edge); no draw call of its own. MARKS / COPIES are all there ever is,
## made once: a new one takes the place of the oldest. With "reduce effects" on there are about half as many.

const MARKS := 14
const COPIES := 5
const FAST := 90.0            # px/s: below this he is not walking, he is being placed
const AIR := 14.0             # px off the floor: in a leap he leaves neither copies nor leaves (they would hang there)
const LEAP := 120.0           # px in one tick: he was put somewhere else, nothing is drawn from there to here
const WAY := 10               # places of his way that are remembered, 18 px apart (the cracks run back along them)
const STRIDE := 104.0         # px without a footfall after which one is made up (a job that glides, a dash)

enum { SHADOW, PAW, LEAF, SPLASH, BOLT, RAINBOW, DUST, NOTE, BUBBLE, HEART, SNOW, PETAL, BRUSH, CASH, PLANE, WISP, FIREWORK, DUCK }
enum { M_PAW, M_LEAF, M_LEAF_END, M_SPLASH, M_CRACK, M_FORK, M_FLECK, M_DUST, M_NOTE, M_BUBBLE, M_HEART, M_SNOW, M_PETAL, M_SWIPE, M_BILL, M_PLANE, M_WISP,
	M_FIREWORK, M_DUCK }

const KIND := {&"trail_shadow": SHADOW, &"trail_paw": PAW, &"trail_leaf": LEAF, &"trail_splash": SPLASH, &"trail_bolt": BOLT, &"trail_rainbow": RAINBOW,
	&"trail_dust": DUST, &"trail_note": NOTE, &"trail_bubble": BUBBLE, &"trail_heart": HEART, &"trail_snow": SNOW, &"trail_petal": PETAL,
	&"trail_brush": BRUSH, &"trail_cash": CASH, &"trail_plane": PLANE, &"trail_wisp": WISP, &"trail_firework": FIREWORK, &"trail_duck": DUCK}
const DRAWN: Array[StringName] = [&"t_paw", &"t_leaf", &"t_leafend", &"t_splash", &"t_crack", &"t_fork", &"t_fleck", &"t_dust", &"t_note", &"t_bubble", &"t_heart",
	&"t_snow", &"t_petal", &"t_swipe", &"t_bill", &"t_plane", &"t_wisp", &"t_firework", &"t_duck"]      # by M_...

# How long each drawing of a run stands, seconds.
const PAW_T: Array[float] = [0.05, 0.85, 0.07, 0.07]
const SPLASH_T: Array[float] = [0.04, 0.07, 0.07, 0.07, 0.06]
const CRACK_T: Array[float] = [0.05, 0.05, 0.05]
const FORK_T: Array[float] = [0.05, 0.05]
const FLECK_T: Array[float] = [0.04, 0.05, 0.05, 0.05]
const LEAF_END_T: Array[float] = [0.16, 0.07, 0.07]       # after it has settled
const LEAF_TURN := 0.062                                   # one drawing of a leaf in the air
const DUST_T: Array[float] = [0.05, 0.13, 0.12, 0.10]
const LIE_T := 0.22                                        # a petal, a bank note, a crystal that has come down
const SWIPE_T: Array[float] = [0.42, 0.26, 0.12]
const BURST_T: Array[float] = [0.05, 0.09, 0.09, 0.08]    # a rocket, from where it goes off
const CLIMB := 0.17                                        # ... and how long it climbs before

const SWIPE_LONG := 92.0      # px one pull of the brush covers before the next one begins
const ROW := {WISP: [3, 40.0, 30.0], DUCK: [5, 46.0, 25.0]}      # how many come along behind him, the first how far, the others how far apart (px of his path)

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
	var v := Vector2.ZERO             # how it drifts over the floor ...
	var vh := 0.0                     # ... and up
	var dir := Vector2.RIGHT          # which way it points
	var ang := 0.0
	var spin := 0.0
	var t := 0.0
	var end := -1.0                   # when it came to lie, when it burst, when it stayed behind (-1 = not yet)
	var life := 1.0                   # what rises: how long until it bursts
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

static var _arts: Array[Brush.Art] = []      # by M_...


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


static func _art() -> void:
	if _arts.is_empty():
		for n in DRAWN:
			_arts.append(Brush.art(&"cards", n))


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
	if ROW.has(kind):
		_row(dt, pos, vel, size, on)
		return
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
		LEAF, PETAL, CASH:
			if _gone >= (56.0 if few else 28.0) * (1.0 if kind != CASH else 1.4) and low:
				_gone = 0.0
				_blow(pos, dir, size)
		NOTE, BUBBLE, HEART:
			if _gone >= (68.0 if few else 34.0) and low:
				_gone = 0.0
				_rise(pos, dir, size)
		SNOW:
			if _gone >= (54.0 if few else 27.0):
				_gone = 0.0
				_snow(pos, dir, size)
		PLANE:
			if _gone >= (190.0 if few else 95.0):
				_gone = 0.0
				_throw(pos, dir, size)
		FIREWORK:
			if _gone >= (144.0 if few else 72.0) and low:
				_gone = 0.0
				_rocket(pos, dir, size)
		BRUSH:
			_pull(pos, dir, z, size)
		BOLT:
			_track(pos, step)
			if _gone >= (34.0 if few else 16.0) and _way_n > 2:
				_gone = 0.0
				_jump(pos, dir, z)
	if kind == PAW or kind == SPLASH or kind == DUST or kind == BOLT:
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
		DUST:
			m.kind = M_DUST
			m.p = pos + off - Vector2(dir.x * 3.0, 0.0) + Vector2(0.0, 2.0)
			m.v = dir * -26.0
			m.flip = dir.x < 0.0
			m.r = 23.0 * size * G.rng_fx.randf_range(0.9, 1.1)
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
	m.kind = M_LEAF if kind == LEAF else (M_PETAL if kind == PETAL else M_BILL)
	m.p = pos - dir * g.randf_range(4.0, 16.0) + Vector2(-dir.y, dir.x) * g.randf_range(-9.0, 9.0)
	m.h = g.randf_range(1.0, 9.0)
	m.v = dir * g.randf_range(20.0, 100.0) + Vector2(-dir.y, dir.x) * g.randf_range(-46.0, 46.0)
	m.vh = g.randf_range(105.0, 205.0)
	m.ang = g.randf_range(-PI, PI)
	m.spin = g.randf_range(3.0, 7.5) * (1.0 if g.randf() < 0.5 else -1.0)
	m.end = -1.0
	m.hops = 0
	m.t = g.randf_range(0.0, 0.3)      # (they do not all begin with the same side up)
	m.r = g.randf_range(9.0, 12.0) * size * (1.0 if kind == LEAF else 1.12)
	m.hand = g.randi() & 1
	m.flip = g.randf() < 0.5
	if kind == CASH:
		m.spin *= 0.45                 # (a sheet sails, it does not whirl)
		m.ang *= 0.3


const NOTE_COLS: Array[Color] = [Pal.BODY_RAINBOW[1], Pal.BODY_RAINBOW[2], Pal.BODY_RAINBOW[4], Pal.BODY_RAINBOW[3]]

## Something light leaves him behind his back and goes up, swaying.
func _rise(pos: Vector2, dir: Vector2, size: float) -> void:
	var g := G.rng_fx
	var m := _mark()
	_n += 1
	m.kind = M_NOTE if kind == NOTE else (M_BUBBLE if kind == BUBBLE else M_HEART)
	m.p = pos - dir * g.randf_range(8.0, 16.0) + Vector2(-dir.y, dir.x) * g.randf_range(-8.0, 8.0)
	m.h = g.randf_range(12.0, 50.0) * size
	m.v = dir * g.randf_range(10.0, 50.0)
	m.vh = g.randf_range(34.0, 66.0)
	m.life = g.randf_range(0.55, 0.85)
	m.end = -1.0
	m.ang = g.randf_range(0.0, TAU)
	m.hand = _n
	m.r = 14.0 * size
	m.col = Pal.TRAIL_HEART
	match kind:
		NOTE:
			m.col = NOTE_COLS[_n & 3]
			m.r = 15.0 * size
		BUBBLE:
			m.col = Pal.TRAIL_SOAP
			m.r = (g.randf_range(6.0, 9.0) if _n % 3 != 0 else 13.0) * size
			m.life *= 1.25


## A crystal comes down where he has just been.
func _snow(pos: Vector2, dir: Vector2, size: float) -> void:
	var g := G.rng_fx
	var m := _mark()
	m.kind = M_SNOW
	m.p = pos - dir * g.randf_range(0.0, 26.0) + Vector2(-dir.y, dir.x) * g.randf_range(-22.0, 22.0)
	m.h = g.randf_range(50.0, 112.0) * size
	m.v = dir * g.randf_range(0.0, 30.0)
	m.vh = g.randf_range(-108.0, -70.0)
	m.ang = g.randf_range(0.0, TAU)
	m.spin = g.randf_range(-1.6, 1.6)
	m.end = -1.0
	m.hand = g.randi() % 3
	m.r = g.randf_range(8.0, 12.5) * size


## A paper plane, thrown after him from his back: it dips, comes up once and slides to the floor.
func _throw(pos: Vector2, dir: Vector2, size: float) -> void:
	var g := G.rng_fx
	var m := _mark()
	m.kind = M_PLANE
	m.p = pos - dir * 18.0
	m.h = g.randf_range(44.0, 62.0) * size
	m.v = dir.rotated(g.randf_range(0.15, 0.5) * (1.0 if g.randf() < 0.5 else -1.0)) * g.randf_range(165.0, 205.0)
	m.vh = g.randf_range(18.0, 40.0)
	m.end = -1.0
	m.r = 15.0 * size


func _rocket(pos: Vector2, dir: Vector2, size: float) -> void:
	var g := G.rng_fx
	var m := _mark()
	_n += 1
	m.kind = M_FIREWORK
	m.p = pos - dir * g.randf_range(14.0, 26.0) + Vector2(-dir.y, dir.x) * g.randf_range(-20.0, 20.0)
	m.h = g.randf_range(44.0, 82.0) * size      # (where it goes off)
	m.ang = g.randf_range(-0.6, 0.6)
	m.flip = g.randf() < 0.5
	m.col = Pal.BODY_RAINBOW[_n % Pal.BODY_RAINBOW.size()]
	m.r = g.randf_range(22.0, 28.0) * size


## The brush is on the floor behind him: its stroke grows with him until it is long enough, then the next one begins on its end.
func _pull(pos: Vector2, dir: Vector2, z: float, size: float) -> void:
	var at := pos - dir * 8.0
	var m := _marks[(_m - 1 + MARKS) % MARKS]
	if m.kind == M_SWIPE and m.end < 0.0 and z < AIR and (m.q - m.p).dot(dir) >= 0.0:
		m.q = at
		if m.p.distance_to(at) >= SWIPE_LONG:
			m.end = m.t
		return
	if z >= AIR:
		return
	var from := m.q - dir * 14.0 if m.kind == M_SWIPE and m.q.distance_to(at) < 40.0 else at      # (over the square end of the last one)
	if m.kind == M_SWIPE and m.end < 0.0:
		m.end = m.t
	m = _mark()
	m.kind = M_SWIPE
	m.p = from
	m.q = at
	m.end = -1.0
	m.hand = _m & 1
	m.r = 17.0 * size


# --- behind him in a row ------------------------------------------------------------------------------------------------

var _still := 0.0                     # s he has been standing


## Ducklings, ghost lights: each stays a fixed way behind him on the very path he took. When he stands they stop where they are,
## and after a while they are gone; the one furthest back goes first.
func _row(dt: float, pos: Vector2, vel: Vector2, size: float, on: bool) -> void:
	var speed := vel.length()
	if not on or _last.x == INF or pos.distance_squared_to(_last) > LEAP * LEAP:
		_cut()
	var step := pos.distance_to(_last) if _last.x != INF else 0.0
	if on:
		_last = pos
	var goes := on and speed >= FAST and step >= 0.2
	_still = 0.0 if goes else _still + dt
	if goes:
		_track(pos, step)
	var row: Array = ROW[kind]
	var n: int = row[0] if not Save.reduce_fx else int(row[0]) / 2 + 1
	var far := 18.0 * float(maxi(_way_n - 1, 0)) + _way_d
	for i in n:
		var m := _marks[i]
		var back := float(row[1]) + float(row[2]) * float(i)
		if goes and far >= back:
			var at := _along(pos, back * size)
			if m.kind < 0:
				m.kind = M_DUCK if kind == DUCK else M_WISP
				m.t = 0.0
				m.spin = float(i) * 0.6
				m.p = at
				m.flip = vel.x < 0.0
				_live += 1
			if absf(at.x - m.p.x) > 0.3:
				m.flip = at.x < m.p.x
			m.spin += at.distance_to(m.p)
			m.p = at
			m.end = -1.0
			m.r = (13.0 if kind == DUCK else 15.5) * size
		elif m.kind >= 0 and m.end < 0.0 and _still > 0.25 + 0.14 * float(n - 1 - i):
			m.end = m.t


## The place on his path `d` px behind him.
func _along(pos: Vector2, d: float) -> Vector2:
	var a := pos
	for i in _way_n:
		var l := a.distance_to(_way[i])
		if l >= d:
			return a.lerp(_way[i], d / maxf(l, 0.01))
		d -= l
		a = _way[i]
	return a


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
			M_DUST:
				m.p += m.v * dt
				over = _frame(DUST_T, m.t) < 0
			M_LEAF:
				if m.end >= 0.0:
					over = _frame(LEAF_END_T, m.t - m.end) < 0
				else:
					_fly(m, dt)
			M_PETAL, M_BILL:
				if m.end >= 0.0:
					over = m.t - m.end > LIE_T
				else:
					_fly(m, dt)
			M_NOTE, M_BUBBLE, M_HEART:
				if m.end < 0.0:
					m.p += m.v * dt
					m.v *= exp(-2.2 * dt)
					m.h += m.vh * dt
					if m.t > m.life:
						m.end = m.t
				over = m.end >= 0.0 and m.t - m.end > (0.12 if m.kind != M_HEART else 0.2)
			M_SNOW:
				if m.end < 0.0:
					m.p += (m.v + Vector2(sin(m.t * 4.0 + m.ang) * 26.0, 0.0)) * dt
					m.h += m.vh * dt
					m.ang += m.spin * dt
					if m.h <= 0.0:
						m.h = 0.0
						m.end = m.t
				over = m.end >= 0.0 and m.t - m.end > LIE_T + 0.14
			M_PLANE:
				if m.end < 0.0:
					# it falls, gathers way, and its wings lift it again
					m.vh += (sin(m.t * 7.0 + 0.6) * 230.0 - 62.0) * dt
					m.h += m.vh * dt
					m.p += m.v * dt
					m.v *= exp(-0.5 * dt)
					if m.h <= 0.0:
						m.h = 0.0
						m.end = m.t
				over = m.end >= 0.0 and m.t - m.end > 0.3
			M_SWIPE:
				# (one that is still being pulled does not dry; if he stops in the middle of it, it ends there)
				if m.end < 0.0 and m.t > 1.0:
					m.end = m.t
				over = m.end >= 0.0 and _frame(SWIPE_T, m.t - m.end) < 0
			M_FIREWORK: over = m.t > CLIMB and _frame(BURST_T, m.t - CLIMB) < 0
			M_WISP: over = m.end >= 0.0 and m.t - m.end > 0.14
			M_DUCK: over = m.end >= 0.0 and m.t - m.end > SIT + 0.16
		if over:
			m.kind = -1
			_live -= 1
	var life := RAINBOW_LIFE if kind == RAINBOW else SHADOW_LIFE
	for c in _copies:
		if c.on:
			c.t += dt
			if c.t >= life:
				_out(c)


const SIT := 1.1                      # s a duckling sits before it is gone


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
	var row_up := ROW.has(kind) and _marks[0].p.y > _marks[1].p.y      # (who stands further down stands nearer to us: over the others)
	for i in k:
		var m := _marks[(_m + i) % k if not row_up else k - 1 - i]
		match m.kind:
			M_PAW: Brush.put(ci, _arts[M_PAW], _frame(PAW_T, m.t * (1.7 if Save.reduce_fx else 1.0)), m.hand, at + m.p * s, m.dir, m.r * s, Pal.TRAIL_PAW, Brush.PLAIN, 1.0, m.flip)
			M_LEAF: _paint_leaf(ci, m, at, s)
			M_SPLASH: _side_on(ci, _arts[M_SPLASH], _frame(SPLASH_T, m.t), m.hand, at + m.p * s, m.r * s, Pal.TRAIL_WATER, m.flip)
			M_CRACK: _bolt(ci, _frame(CRACK_T, m.t), m.hand, at + m.p * s, at + m.q * s, m.flip)
			M_FORK: _side_on(ci, _arts[M_FORK], _frame(FORK_T, m.t), m.hand, at + m.p * s, m.r * s, Pal.TRAIL_BOLT, m.flip)
			M_FLECK: Brush.put(ci, _arts[M_FLECK], _frame(FLECK_T, m.t), m.hand, at + m.p * s, Vector2(cos(m.ang), sin(m.ang)), m.r * s, m.col)
			M_SWIPE:
				var f := 0 if m.end < 0.0 else _frame(SWIPE_T, m.t - m.end)
				Brush.line(ci, _arts[M_SWIPE], f, m.hand, at + m.p * s, at + m.q * s, m.r * 2.0 * s, Pal.TRAIL_BRUSH)
			-1: pass
			_: _paint_one(ci, m, at + (m.p + Vector2(0.0, -m.h)) * s, s)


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
		_side_on(ci, _arts[M_LEAF_END], _frame(LEAF_END_T, m.t - m.end), m.hand, p, m.r * s, Pal.TRAIL_LEAF, m.flip)
	else:
		Brush.put(ci, _arts[M_LEAF], int(m.t / LEAF_TURN) % 6, m.hand, p, Vector2(cos(m.ang), sin(m.ang)), m.r * s, Pal.TRAIL_LEAF, Brush.PLAIN, 1.0, m.flip)


## What is one drawing at one place, `p` on the screen.
static func _paint_one(ci: CanvasItem, m: Mark, p: Vector2, s: float) -> void:
	var a := _arts[m.kind]
	var r := m.r * s
	var gone := m.t - m.end if m.end >= 0.0 else -1.0
	match m.kind:
		M_DUST: _side_on(ci, a, _frame(DUST_T, m.t), m.hand, p, r, Pal.TRAIL_DUST, m.flip)
		M_PETAL, M_BILL:
			var lies := gone >= 0.0
			var turn := Vector2(cos(m.ang), sin(m.ang)) if not lies else Vector2(1.0, 0.0)
			var f := int(m.t / (LEAF_TURN * 1.5)) % a.frames if not lies else 0
			Brush.put(ci, a, f, m.hand, p, turn, r, Pal.TRAIL_PETAL if m.kind == M_PETAL else Pal.TRAIL_CASH, Brush.PLAIN, 1.0, m.flip)
		M_NOTE, M_HEART, M_BUBBLE:
			# it grows out of nothing in a moment, sways, and the last drawings are its end
			var x := sin(m.t * 6.5 + m.ang) * 5.0 * s
			var k := r * smoothstep(-0.05, 0.12, m.t)
			var f := int(m.t / 0.16) % 2
			if m.kind != M_NOTE:
				f = [0, 1, 2, 1][int(m.t / 0.11) & 3]
			if gone >= 0.0:
				f = (2 if m.kind == M_NOTE else 3) if m.kind != M_BUBBLE or gone < 0.06 else 4
			_side_on(ci, a, f, m.hand, p + Vector2(x, 0.0), k, m.col, false)
		M_SNOW: Brush.put(ci, a, 0 if gone < 0.0 else (1 if gone < LIE_T else 2), m.hand, p, Vector2(cos(m.ang), sin(m.ang)), r, Pal.TRAIL_SNOW)
		M_PLANE:
			var way := Vector2(m.v.x, m.v.y - m.vh)
			var f := 3 if gone >= 0.0 else (1 if m.vh > 26.0 else (2 if m.vh < -26.0 else 0))
			if f == 3 or way.length_squared() < 1.0:
				_side_on(ci, a, f, 0, p, r, Pal.TRAIL_PAPER, m.v.x < 0.0)
			else:
				# (the drawings already nod: only its way over the floor turns it)
				Brush.put(ci, a, f, 0, p, m.v.normalized(), r, Pal.TRAIL_PAPER, Brush.PLAIN, 1.0, m.v.x < 0.0)
		M_FIREWORK:
			if m.t < CLIMB:
				var u := m.t / CLIMB
				_side_on(ci, a, 0, 0, p + Vector2(0.0, m.h * (1.0 - u) * (1.0 - u)) * s, r, m.col, m.flip)
			else:
				Brush.put(ci, a, 1 + _frame(BURST_T, m.t - CLIMB), 0, p, Vector2(cos(m.ang), sin(m.ang)), r, m.col, Brush.PLAIN, 1.0, m.flip)
		M_WISP:
			var y := -(20.0 + sin(m.t * 5.2 + m.r + float(m.hand)) * 4.0) * s
			_side_on(ci, a, 4 if gone >= 0.0 else int(m.t / 0.1 + m.spin * 0.01) % 4, 0, p + Vector2(0.0, y), r * smoothstep(-0.04, 0.14, m.t), Pal.TRAIL_WISP, m.flip)
		M_DUCK:
			# a step every 7 px; every now and then one hops with its wings up. Standing it sits down
			var f := int(m.spin / 7.0) & 1
			if m.t < 0.14 or int(m.spin / 7.0) % 23 < 2:
				f = 2
			if gone >= 0.0:
				f = 3 if gone < SIT else 4
			_side_on(ci, a, f, 0, p, r, Pal.TRAIL_DUCK, m.flip)


## A crack from `a` to `b`, as heavy as it is long (within reason).
static func _bolt(ci: CanvasItem, f: int, hand: int, a: Vector2, b: Vector2, flip: bool) -> void:
	var w := a.distance_to(b) * 0.40
	Brush.line(ci, _arts[M_CRACK], f, hand, b if flip else a, a if flip else b, w, Pal.TRAIL_BOLT)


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
				Brush.put(ci, _arts[M_FLECK], 1 + int(time * 8.0) % 2, 1, c + Vector2(-0.35, -0.34) * u, Vector2(0.94, 0.34), u * 0.13, Pal.BODY_RAINBOW[(4 + int(time * 2.0)) % 5])
		PAW:
			# up to the right: left, right, left
			var d := Vector2(0.64, -0.77)
			for i in 3:
				var off := -0.07 if i % 2 == 0 else 0.07
				Brush.put(ci, _arts[M_PAW], 1, i, c + (d * (float(i) - 1.0) * 0.33 + Vector2(0.77, 0.64) * off + Vector2(0.0, 0.03)) * u, d.rotated(-0.1 if i % 2 == 0 else 0.12), u * 0.21, Pal.TRAIL_PAW, Brush.PLAIN, 1.0, i % 2 == 1)
		LEAF:
			var f := int(time / 0.16)
			Brush.put(ci, _arts[M_LEAF], f % 6, 0, c + Vector2(0.10, -0.20) * u, Vector2(0.86, -0.5), u * 0.30, Pal.TRAIL_LEAF)
			Brush.put(ci, _arts[M_LEAF], (f + 1) % 6, 1, c + Vector2(-0.23, 0.10) * u, Vector2(-0.45, -0.89), u * 0.22, Pal.TRAIL_LEAF)
			Brush.put(ci, _arts[M_LEAF], (f + 5) % 6, 0, c + Vector2(0.20, 0.27) * u, Vector2(0.96, 0.28), u * 0.23, Pal.TRAIL_LEAF)
		SPLASH:
			# the crown stands longest: it is what the thing is known by
			_side_on(ci, _arts[M_SPLASH], 1 if t < 0.0 else _frame(ICON_SPLASH_T, fposmod(time, 1.3)), 0, c + Vector2(0.0, 0.24) * u, u * 0.34, Pal.TRAIL_WATER, false)
		BOLT:
			var k := int(time / 0.24)
			_bolt(ci, k % 2, k, c + Vector2(-0.46, 0.20) * u, c + Vector2(0.42, -0.26) * u, false)
			_bolt(ci, (k + 1) % 2, k + 1, c + Vector2(-0.30, 0.42) * u, c + Vector2(0.44, 0.16) * u, false)
		BRUSH:
			Brush.line(ci, _arts[M_SWIPE], int(time / 0.4) % 2, 0, c + Vector2(-0.46, 0.17) * u, c + Vector2(0.44, -0.15) * u, u * 0.34, Pal.TRAIL_BRUSH)
		_:
			for q: Array in ICON.get(how, []):
				_icon_one(ci, q, c, u, time)


## The tiles of all the others: [which drawing, how many of them take turns, hand, x, y (parts of the tile from its middle), turned by, radius
## (part of the tile), colour].
const ICON := {
	DUST: [[M_DUST, 1, 0, 0.36, 0.30, 0.0, 0.62, Pal.TRAIL_DUST], [M_DUST, 1, 1, 0.0, 0.34, 0.0, 0.38, Pal.TRAIL_DUST]],
	NOTE: [[M_NOTE, 2, 1, -0.16, 0.13, 0.0, 0.31, Pal.BODY_RAINBOW[1]], [M_NOTE, 2, 0, 0.27, -0.16, 0.0, 0.29, Pal.BODY_RAINBOW[2]]],
	BUBBLE: [[M_BUBBLE, 3, 0, -0.13, 0.12, 0.0, 0.31, Pal.TRAIL_SOAP], [M_BUBBLE, 3, 0, 0.27, -0.10, 0.0, 0.18, Pal.TRAIL_SOAP], [M_BUBBLE, 3, 0, 0.0, -0.34, 0.0, 0.11, Pal.TRAIL_SOAP]],
	HEART: [[M_HEART, 3, 0, -0.14, 0.13, 0.0, 0.33, Pal.TRAIL_HEART], [M_HEART, 3, 1, 0.25, -0.22, 0.0, 0.21, Pal.TRAIL_HEART]],
	SNOW: [[M_SNOW, 1, 0, -0.12, 0.12, 0.2, 0.36, Pal.TRAIL_SNOW], [M_SNOW, 1, 1, 0.28, -0.25, 0.0, 0.22, Pal.TRAIL_SNOW]],
	PETAL: [[M_PETAL, 5, 0, 0.12, -0.20, -0.6, 0.27, Pal.TRAIL_PETAL], [M_PETAL, 5, 0, -0.20, 0.10, 0.9, 0.24, Pal.TRAIL_PETAL], [M_PETAL, 5, 0, 0.22, 0.28, 0.1, 0.22, Pal.TRAIL_PETAL]],
	CASH: [[M_BILL, 4, 1, 0.13, -0.21, -0.35, 0.30, Pal.TRAIL_CASH], [M_BILL, 4, 0, -0.13, 0.20, 0.25, 0.34, Pal.TRAIL_CASH]],
	PLANE: [[M_PLANE, 3, 0, 0.02, -0.02, -0.35, 0.46, Pal.TRAIL_PAPER]],
	WISP: [[M_WISP, 4, 0, 0.13, 0.17, 0.0, 0.38, Pal.TRAIL_WISP], [M_WISP, 4, 0, -0.32, 0.10, 0.0, 0.20, Pal.TRAIL_WISP]],
	FIREWORK: [[M_FIREWORK, 1, 0, -0.06, -0.06, 0.0, 0.40, Pal.BODY_RAINBOW[2]], [M_FIREWORK, 1, 0, 0.30, 0.30, 0.5, 0.17, Pal.BODY_RAINBOW[0]]],
	DUCK: [[M_DUCK, 2, 0, 0.18, 0.28, 0.0, 0.29, Pal.TRAIL_DUCK], [M_DUCK, 2, 0, -0.17, 0.31, 0.0, 0.19, Pal.TRAIL_DUCK], [M_DUCK, 2, 0, -0.39, 0.33, 0.0, 0.13, Pal.TRAIL_DUCK]],
}

static func _icon_one(ci: CanvasItem, q: Array, c: Vector2, u: float, time: float) -> void:
	var f := int(time / 0.16) % int(q[1])
	if q[0] == M_DUST or q[0] == M_FIREWORK:
		f += 1 if q[0] == M_DUST else 2          # (the drawing it is known by)
	Brush.put(ci, _arts[q[0]], f, q[2], c + Vector2(q[3], q[4]) * u, Vector2(cos(float(q[5])), sin(float(q[5]))), u * float(q[6]), q[7])
