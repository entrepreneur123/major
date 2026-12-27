class_name Telegraph
extends RefCounted
## A ground warning: the drawn shape IS the hit area. It fills over `dur`, flashes, then fires.
## Created through Enemy.warn_circle / warn_sector / warn_strip (or World.add_telegraph).

enum Shape { CIRCLE, SECTOR, STRIP }

var shape: int = Shape.CIRCLE
var pos: Vector2 = Vector2.ZERO      # circle / sector centre, strip start
var r: float = 60.0                  # circle / sector radius
var hole: float = 0.0                # a circle with a safe middle of this radius (0 = none): the way out is INTO it
var dir: Vector2 = Vector2.RIGHT     # sector / strip direction (unit)
var half: float = 0.6                # sector half angle (radians)
var length: float = 300.0            # strip length
var width: float = 44.0              # strip full width
var dur: float = 0.7
var t: float = 0.0
var owner: Enemy = null
var by: StringName = &""            # the kind it came from; stays when `owner` is gone or was let go (World.add_telegraph)
var amount: float = 0.0              # damage if the player is inside when it fires
var knock: float = 36.0              # knockback slide px
var heavy: bool = false
var then: Callable = Callable()      # func(landed: bool) after it fires
var on_fire: Callable = Callable()   # replaces the default "damage the player" (func(tele: Telegraph))
var follow: Node2D = null            # the centre follows this node while winding up
var follow_offset: Vector2 = Vector2.ZERO
var track_until: float = 0.0         # seconds: until then `pos`/`dir` re-aim at the player (see track_mode)
var track_mode: int = 0              # 0 none, 1 = pos follows the player, 2 = dir aims at the player
var silent: bool = false             # no tick sound
var cancelled: bool = false
var fired: bool = false
var after_t: float = 0.0             # time since firing (for the hit flash)
var ticked: bool = false


func cancel() -> void:
	cancelled = true


var hero_in: float = -9.0          # when the hero last stood in it (World.graze)


func frac() -> float:
	return clampf(t / dur, 0.0, 1.0) if dur > 0.0 else 1.0


## Is world point p (a body of radius `pad`) inside the shape?
func contains(p: Vector2, pad: float = 0.0) -> bool:
	match shape:
		Shape.CIRCLE:
			var d := p.distance_to(pos)
			return d <= r + pad * 0.5 and (hole <= 0.0 or d >= hole - pad * 0.5)
		Shape.SECTOR:
			return Mx.in_sector(p, pos, r, dir, half, pad * 0.5)
		Shape.STRIP:
			return Mx.seg_dist(p, pos, pos + dir * length) <= width * 0.5 + pad * 0.5
	return false


## End point of a strip.
func tip() -> Vector2:
	return pos + dir * length


# --- drawing ------------------------------------------------------------------------------------------
# ENEMY DANGER = RED, FILLED, ON THE GROUND, WITH A CLOCK. Only this file (and an enemy's shot)
# ever paints the danger red on the field, and nothing of the hero's is ever a filled area that
# waits. It is painted with the same brush as every blow (the drawings: tools/fx/base.py, "an enemy's
# red areas"), in flat OPAQUE tints of the one red:
#   WHERE   the whole area in a pale red from the first frame, exactly the hit area;
#   WHEN    wet paint that runs out from where the attack comes from, its front torn, with the slits
#           a dry brush leaves: it reaches the edge exactly when it fires;
#   EDGE    ONE brush stroke round the area, set down heavy, drawn thin, dry where it comes home. Its
#           outer side IS the true edge;
#   HOT     the last 0.08 s: the whole area strong red under a heavier stroke: "now";
#   FIRED   solid red for two frames.
# Edge and paint are three drawings each, another one nine times a second, so the area lives like
# everything else that is drawn by hand.
# What the edge says:  a HEAVY blow has a heavier stroke;  a lane that is still AIMING at the hero
# has a THIN stroke, and the brush comes down on it (thick, then its own weight) the moment it locks.
# The stroke is never broken: a closed contour round a fill is the enemy's, a broken outline with
# nothing in it is the hero's (his reach ring, his keg's ring), also with the colour taken away.
# WHO it comes from is one mark painted inside the area, picked once from the shape and the
# owner's kind (see _pick_mark): nothing that needs the enemies' own scripts.
#
# TRUTH. The shapes are the ones contains() tests: a circle, a fan, and a lane with ROUND ends
# (seg_dist <= width / 2 is a capsule). Soft corners and the torn front only ever take a few px AWAY
# from the unpadded shape, and contains() pads it by half the hero's radius, so nothing drawn here
# is ever outside what can hit. No time or area is decided here.

static var A_RIM := Brush.art(&"base", &"rim")
static var A_TIDE := Brush.art(&"base", &"tide")
static var A_GUST := Brush.art(&"base", &"gust")
static var A_PEN := Brush.art(&"base", &"pen")
static var A_WHO := Brush.art(&"base", &"who")
static var A_POOL := Brush.art(&"foes", &"pool")

const RIM_W := 9.6             # how wide the edge's drawing is laid; its ink is about half of that
const HEAVY_W := 3.0           # ... more for a heavy blow
const AIM_W := 4.6             # ... of a lane that is still aiming (it locks to RIM_W)
const STAMP_W := 7.0           # ... more in the moment it lands: draws the eye, never lies about the size
const STAMP_T := 0.10
const HOT_W := 4.0             # ... more in the last moment
const WASH := 0.13             # how red the whole-area tint is (0 = white, 1 = the danger red)
const CLOCK := 0.42            # the paint that runs out
const MARK := 0.7              # the mark inside
const HOT := 0.62              # the whole area in its last 0.08 s ...
const HOT_WET := 0.8           # ... and the paint on it
const HOT_T := 0.08
const FLASH_T := 0.03          # seconds the area stays solid once it fires: 2 frames (longer under hitstop)
const BOIL := 9.0              # drawings per second
const START := -2.2            # where the brush starts a circle (radians; up and to the left)
const PAST := 0.24             # ... and how far past its start it comes home
const CORNER := 7.0            # radius of a fan's two soft outer corners
const UNDER := 1.6             # a fill's hard side lies this far inside the true edge, under the stroke
const GUST_L := 420.0 / 104.0  # the lane's paint: length of its drawing for a width of 1
const STEP := 13.0             # px of curve per piece of the stroke

enum Mark { UNSET = -1, NONE, SPLASH, TICKS, TARGET, SWELL, CURSE, RIM, ARC, TWIN, WALL, SPINE, CUT, CHEVRONS, DASHES, SIGHT }

var _mark: int = Mark.UNSET
var _seed: int = 0                                   # which drawing it starts with, and where a circle's paint has its seam
var _edge := PackedVector2Array()                    # the middle of the edge's stroke, for a fan and a lane ...
var _edge_of := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, -1.0])        # ... at this place, way and stroke width


const MARK_OF := {&"splash": Mark.SPLASH, &"ticks": Mark.TICKS, &"target": Mark.TARGET, &"swell": Mark.SWELL, &"curse": Mark.CURSE, &"rim": Mark.RIM,
	&"arc": Mark.ARC, &"twin": Mark.TWIN, &"wall": Mark.WALL, &"spine": Mark.SPINE, &"cut": Mark.CUT, &"chevrons": Mark.CHEVRONS, &"dashes": Mark.DASHES,
	&"sight": Mark.SIGHT, &"none": Mark.NONE}


## Which mark says who this warning comes from: it stands in the kind's row (EnemyDB.mark), by shape.
##   circle  splash (it lands there) · ticks (strokes thrown at the rim) · swell (a ring inside) · curse (a wide open eye) ·
##           rim (a second edge) · nobody's circle (a falling shell, a death blast): a target · one with a safe middle: nothing
##   fan     arc, a stroke along the swing (anything unknown) · twin: two · wall: a fat one on the front · spine: a spear's
##           line · cut: one straight cut
##   lane    chevrons (feet along the run) · dashes (something thrown) · sight (a sight line)
func _pick_mark() -> int:
	var k: StringName = &""
	if owner != null and is_instance_valid(owner):
		k = owner.kind
	match shape:
		Shape.CIRCLE:
			if owner == null:
				return Mark.TARGET
			return Mark.NONE if hole > 0.0 else MARK_OF.get(EnemyDB.mark(k, &"circle"), Mark.NONE)
		Shape.SECTOR:
			return Mark.NONE if half >= PI - 0.001 else MARK_OF.get(EnemyDB.mark(k, &"fan"), Mark.ARC)
	return MARK_OF.get(EnemyDB.mark(k, &"lane"), Mark.NONE)


## Draw on the ground layer (world space). Called by World.draw_ground.
func paint(ci: CanvasItem) -> void:
	if cancelled:
		return
	if _mark == Mark.UNSET:
		_mark = _pick_mark()
		_seed = int(get_instance_id() >> 3) & 1023
	var red := Pal.DANGER
	if fired:
		if after_t <= FLASH_T:
			_area(ci, red, 0.0)
		return
	var f := (int(t * BOIL) + _seed) % 3
	var w := RIM_W + (HEAVY_W if heavy else 0.0)
	if dur - t <= HOT_T:
		_area(ci, Pal.tint(red, HOT), UNDER)
		_wet(ci, f, Pal.tint(red, HOT_WET), 1.0)
		_stroke(ci, f, w + HOT_W, red)
		return
	_area(ci, Pal.tint(red, WASH), UNDER)
	_wet(ci, f, Pal.tint(red, CLOCK), frac())
	if _mark > Mark.NONE:
		_marks(ci, Pal.tint(red, MARK))
	if track_mode != 0 and t < track_until:
		w = AIM_W                                  # still aiming: the brush has not come down yet
	else:
		# the stroke lands thick and settles: when the warning appears, or when its aim locks
		w += STAMP_W * (1.0 - Mx.ease(Mx.E.OUT_CUBIC, (t - (track_until if track_mode != 0 else 0.0)) / STAMP_T))
	_stroke(ci, f, w, red)


func _round() -> bool:
	return shape == Shape.CIRCLE or (shape == Shape.SECTOR and half >= PI - 0.001)


## The hit area as a flat fill. `under` > 0 keeps a fan's hard sides that far inside the true edge,
## under the stroke; 0 = the exact shape (the two frames it stands solid).
func _area(ci: CanvasItem, col: Color, under: float) -> void:
	if hole > 0.0:
		Ink.ring(ci, pos, (r + hole) * 0.5, r - hole, col)
	elif _round():
		Ink.disc(ci, pos, r, col)
	elif shape == Shape.SECTOR:
		var ang := dir.angle()
		# the same fan moved `e` along its axis: its sides run `under` px inside the true sides
		var e := under / maxf(sin(half), 0.3) if half < PI * 0.5 else 0.0
		Ink.pie(ci, pos + dir * e, maxf(r - under - e, 1.0), ang - half, ang + half, col)
	else:
		_lane(ci, pos, pos + dir * length, width * 0.5, col)


static func _lane(ci: CanvasItem, a: Vector2, b: Vector2, hw: float, col: Color) -> void:
	if a.distance_squared_to(b) > 0.5:
		Ink.seg(ci, a, b, hw * 2.0, col)
	Ink.disc(ci, a, hw, col)
	Ink.disc(ci, b, hw, col)


## The paint that has run out to progress `k` from where the attack comes from (1 = up to the edge).
func _wet(ci: CanvasItem, f: int, col: Color, k: float) -> void:
	if k <= 0.0:
		return
	if hole > 0.0:
		var wide := maxf((r - hole) * k, 4.0)      # out of the safe middle towards the edge
		var a0 := float(_seed) * 0.6
		Brush.arc(ci, A_TIDE, f, 0, pos, hole + wide * 0.5, a0, a0 + TAU, wide, col, 1.0, Brush.FLAT, 1.0, 26.0)
		return
	if _round():
		if r * k < 9.0:
			Ink.disc(ci, pos, r * k, col)          # too small to show a brush's work
			return
		var a := float(_seed) * 0.6
		Brush.arc(ci, A_TIDE, f, 0, pos, r * k * 0.5, a, a + TAU, r * k, col, 1.0, Brush.FLAT, 1.0, minf(26.0, r * k * 0.4))      # (never fewer than 15 pieces: a small one is round too)
	elif shape == Shape.SECTOR:
		var ang := dir.angle()
		var e := UNDER / maxf(sin(half), 0.3) if half < PI * 0.5 else 0.0
		var ro := maxf(r - e, 1.0) * k
		# a fan is a piece of the circle's drawing: its slits are no shorter than theirs
		Brush.arc(ci, A_TIDE, f, 0, pos + dir * e, ro * 0.5, ang - half, ang + half, ro, col, 1.0, Brush.FLAT, half / PI, minf(26.0, ro * 0.4))
	else:
		var hw := width * 0.5
		var run := length * k + hw                 # how far its front is ahead of `pos`
		var l := width * GUST_L
		var front := pos + dir * run
		Ink.disc(ci, pos, hw - UNDER, col)
		if run > l:
			var back := front - dir * l
			Ink.seg(ci, pos, back + dir * 2.0, width - UNDER * 2.0, col)
			Brush.line(ci, A_GUST, f, 0, back, front, width, col, Brush.FLAT)
		else:
			Brush.line(ci, A_GUST, f, 0, pos, front, width, col, Brush.FLAT, 1.0 - run / l)


## THE EDGE: one brush stroke, laid `w` wide (about half of it is ink), its outer side on the true
## edge everywhere. It is always closed.
func _stroke(ci: CanvasItem, f: int, weight: float, col: Color) -> void:
	# never so fat that a small area is all edge
	var w := minf(weight, width * 0.4 if shape == Shape.STRIP else r * 0.36)
	if _round():
		if r > 1.0:
			Brush.arc(ci, A_RIM, f, 0, pos, r - w * 0.5, START, START + TAU + PAST, w, col, 1.0, Brush.FLAT)
		if hole > w:
			# the safe middle's edge: run the other way round, so its clean outer side lies on the middle
			Brush.arc(ci, A_RIM, (f + 1) % 3, 0, pos, hole + w * 0.5, START, START - TAU - PAST, -w, col, 1.0, Brush.FLAT)
		return
	var ang := dir.angle()
	if _edge_of[0] != pos.x or _edge_of[1] != pos.y or _edge_of[2] != ang or _edge_of[3] != length or _edge_of[4] != w:
		_edge_of[0] = pos.x
		_edge_of[1] = pos.y
		_edge_of[2] = ang
		_edge_of[3] = length
		_edge_of[4] = w
		_edge.clear()
		# (always clockwise on the screen: the drawing's outer side is on the left of its way)
		if shape == Shape.SECTOR:
			_fan_edge(ang, w * 0.5)
		else:
			_lane_edge(ang, w * 0.5)
	Brush.lay(ci, A_RIM, f, 0, _edge, w, col, Brush.FLAT)


func _bow(c: Vector2, ro: float, a0: float, a1: float) -> void:
	var turn := absf(a1 - a0)
	var n := clampi(ceili(maxf(ro * turn / STEP, turn / 0.4)), 2, 40)
	for i in n + 1:
		_edge.append(c + Mx.dir(lerpf(a0, a1, float(i) / float(n))) * ro)


## A fan: out along one side, round a soft corner, along the arc, round the other, and home. `h` = how
## far the middle of the stroke lies inside the edge.
func _fan_edge(ang: float, h: float) -> void:
	var a0 := ang - half
	var a2 := ang + half
	var rho := maxf(CORNER, h + 1.0)
	var phi := asin(clampf(rho / maxf(r - rho, 1.0), 0.0, 0.9))
	if phi * 2.4 > a2 - a0:
		rho = h
		phi = asin(clampf(h / maxf(r - h, 1.0), 0.0, 0.9))
	var home := pos + dir * minf(h / maxf(sin(minf(half, PI * 0.5)), 0.25), r * 0.5)
	_edge.append(home)
	_bow(pos + Mx.dir(a0 + phi) * (r - rho), maxf(rho - h, 0.5), a0 - PI * 0.5, a0 + phi)
	_bow(pos, r - h, a0 + phi + 0.02, a2 - phi - 0.02)
	_bow(pos + Mx.dir(a2 - phi) * (r - rho), maxf(rho - h, 0.5), a2 - phi, a2 + PI * 0.5)
	_edge.append(home)


## A lane: down one side, round its far end, back, round its near end, and a little past the start.
func _lane_edge(ang: float, h: float) -> void:
	var hw := maxf(width * 0.5 - h, 0.5)
	var b := pos + dir * length
	_edge.append(pos + Mx.dir(ang - PI * 0.5) * hw)
	_bow(b, hw, ang - PI * 0.5, ang + PI * 0.5)
	_bow(pos, hw, ang + PI * 0.5, ang + PI * 1.5)
	_edge.append(pos + Mx.dir(ang - PI * 0.5) * hw + dir * minf(length * 0.3, 40.0))


static var _run := PackedVector2Array()


## A lane that is BEING RUN right now (a charge after its warning fired): what is still ahead of
## the body, from `a` (where the body is: it lies over this end) to `b`, both ends round, `w` px wide, in the
## look of a warning's last moment, flat and opaque like everything else in this file. For an
## enemy script whose attack goes on after its warning: one call, so it stays in the one red hand.
static func paint_run(ci: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	var d := b - a
	var l := d.length()
	if l < 1.0:
		return
	d /= l
	var hw := w * 0.5
	var red := Pal.DANGER
	var f := int(G.rt * BOIL * 1.6) % 3
	var fill := Pal.tint(red, HOT)
	Ink.seg(ci, a, b, w, fill)
	Ink.disc(ci, a, hw, fill)
	Ink.disc(ci, b, hw, fill)
	Ink.disc(ci, a, hw - UNDER, Pal.tint(red, HOT_WET))
	var wet := minf(w * GUST_L, l + hw)
	if l + hw > wet:
		Ink.seg(ci, a, b + d * (hw - wet + 2.0), w - UNDER * 2.0, Pal.tint(red, HOT_WET))      # (as in _wet: behind the drawing it is all paint)
	Brush.line(ci, A_GUST, f, 0, b + d * (hw - wet), b + d * hw, w, Pal.tint(red, HOT_WET), Brush.FLAT, 1.0 - wet / (w * GUST_L))
	var sw := RIM_W + HEAVY_W + HOT_W
	var h := maxf(hw - sw * 0.5, 0.5)
	var ang := d.angle()
	_run.clear()
	for i in 5:
		_run.append(a + Mx.dir(ang - PI + PI * float(i) / 8.0) * h)
	for i in 9:
		_run.append(b + Mx.dir(ang - PI * 0.5 + PI * float(i) / 8.0) * h)
	for i in 5:
		_run.append(a + Mx.dir(ang + PI * 0.5 + PI * float(i) / 8.0) * h)
	Brush.lay(ci, A_RIM, f, 0, _run, sw, red, Brush.FLAT)


## A PUDDLE that lies on the ground and burns (World.hazard_pool), `r` px. It spreads as it lands and dries up from its edge
## in its last half second; what is seen is what hurts.
const POOL_IN := 0.12
const POOL_OUT := 0.5

static func paint_pool(ci: CanvasItem, c: Vector2, r: float, n: int, age: float, left: float) -> void:
	var k := Mx.ease(Mx.E.OUT_BACK, clampf(age / POOL_IN, 0.0, 1.0)) * clampf(left / POOL_OUT, 0.0, 1.0)
	if k <= 0.03:
		return
	var h := n % 3
	var ax := Vector2(r * k * (1.0 if n & 8 else -1.0), 0.0)
	var ay := Vector2(0.0, r * k)
	Brush.stamp(ci, A_POOL, 0, h, c, ax, ay, Pal.tint(Pal.DANGER, HOT), Brush.FLAT)
	Brush.stamp(ci, A_POOL, 1, (h + int(G.rt * 5.0)) % 3 if age < 0.5 else h, c, ax, ay, Pal.DANGER, Brush.FLAT)


## A shockwave that runs out over the floor: its outer side is the line that hurts; `fade` 1..0 = how strong it still is.
static func paint_ring(ci: CanvasItem, c: Vector2, ro: float, band: float, fade: float) -> void:
	var f := int(G.rt * BOIL * 1.6) % 3
	var w := (RIM_W + HEAVY_W + HOT_W) * fade
	var back := minf(band, ro * 0.6) * fade
	if ro > w + back and w > 1.0:
		Brush.arc(ci, A_RIM, (f + 1) % 3, 0, c, ro - back * 0.5 - w * 0.3, 0.9, 0.9 + TAU + PAST, back, Pal.tint(Pal.DANGER, 0.3), 1.0, Brush.FLAT)
		Brush.arc(ci, A_RIM, f, 0, c, ro - w * 0.5, START, START + TAU + PAST, w, Pal.DANGER, 1.0, Brush.FLAT)


## WHO: the mark of the owner's kind (see _pick_mark), a few strokes in one tone, inside the area.
func _marks(ci: CanvasItem, col: Color) -> void:
	match _mark:
		Mark.SPLASH:
			Brush.put(ci, A_WHO, 0, 0, pos, Vector2.RIGHT, r * 0.66, col, Brush.FLAT)
		Mark.TARGET:
			Brush.put(ci, A_WHO, 0, 1, pos, Vector2.RIGHT, r * 0.5, col, Brush.FLAT)
		Mark.CURSE:
			Brush.put(ci, A_WHO, 0, 2, pos, Vector2.RIGHT, r * 0.6, col, Brush.FLAT)
		Mark.TICKS:
			for i in 8:
				var d := Mx.dir(TAU * (float(i) + 0.5) / 8.0 + 0.09 * float(i % 3))
				Brush.line(ci, A_PEN, 0, i, pos + d * (r * 0.6), pos + d * (r - 8.0), 9.0, col, Brush.FLAT)
		Mark.SWELL:
			for i in 3:
				var a := TAU * float(i) / 3.0 + 0.4
				Brush.arc(ci, A_PEN, 0, i, pos, r * 0.7, a, a + 1.7, 9.0, col, 1.0, Brush.FLAT)
		Mark.RIM:
			Brush.arc(ci, A_RIM, 1, 0, pos, r - 19.0, 0.8, 0.8 + TAU + PAST, 8.0, col, 1.0, Brush.FLAT, 1.0, 20.0)
		Mark.ARC, Mark.TWIN, Mark.WALL:
			var ang := dir.angle()
			var span := maxf(half - 0.24, 0.12)
			if _mark == Mark.WALL:
				Brush.arc(ci, A_PEN, 0, 1, pos, r - 17.0, ang - span, ang + span, 15.0, col, 1.0, Brush.FLAT)
			else:
				Brush.arc(ci, A_PEN, 0, 0, pos, r * (0.66 if _mark == Mark.ARC else 0.76), ang - span, ang + span, 11.0 if _mark == Mark.ARC else 15.0, col, 1.0, Brush.FLAT)
				if _mark == Mark.TWIN:
					Brush.arc(ci, A_PEN, 0, 2, pos, r * 0.52, ang - span, ang + span, 13.0, col, 1.0, Brush.FLAT)
		Mark.SPINE:
			Brush.line(ci, A_PEN, 0, 0, pos + dir * (r * 0.3), pos + dir * (r - 9.0), 11.0, col, Brush.FLAT)
		Mark.CUT:
			var ang2 := dir.angle()
			var span2 := maxf(half - 0.2, 0.1)
			Brush.line(ci, A_PEN, 0, 2, pos + Mx.dir(ang2 - span2) * (r * 0.84), pos + Mx.dir(ang2 + span2) * (r * 0.44), 12.0, col, Brush.FLAT)
		Mark.CHEVRONS:
			var s := 42.0
			while s < length - 6.0:
				Brush.put(ci, A_WHO, 0, 3, pos + dir * s, dir, width * 0.4, col, Brush.FLAT)
				s += 62.0
		Mark.DASHES:
			var s2 := 24.0
			var i2 := 0
			while s2 < length - 4.0:
				Brush.line(ci, A_PEN, 0, i2, pos + dir * s2, pos + dir * (s2 + 20.0), 7.5, col, Brush.FLAT)
				s2 += 38.0
				i2 += 1
		Mark.SIGHT:
			Brush.line(ci, A_PEN, 0, 1, pos + dir * 10.0, pos + dir * maxf(length - 4.0, 13.0), 6.0, col, Brush.FLAT)
