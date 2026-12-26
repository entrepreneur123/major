class_name Telegraph
extends RefCounted
## A ground warning: the drawn shape IS the hit area. It fills over `dur`, flashes, then fires.
## Created through Enemy.warn_circle / warn_sector / warn_strip (or World.add_telegraph).

enum Shape { CIRCLE, SECTOR, STRIP }

var shape: int = Shape.CIRCLE
var pos: Vector2 = Vector2.ZERO      # circle / sector centre, strip start
var r: float = 60.0                  # circle / sector radius
var dir: Vector2 = Vector2.RIGHT     # sector / strip direction (unit)
var half: float = 0.6                # sector half angle (radians)
var length: float = 300.0            # strip length
var width: float = 44.0              # strip full width
var dur: float = 0.7
var t: float = 0.0
var owner: Enemy = null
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
			return p.distance_to(pos) <= r + pad * 0.5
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
# waits. The drawn shape IS the hit area, in flat OPAQUE tints of the one red:
#   WHERE   the whole area in a pale red from the first frame;
#   WHEN    a stronger red that grows from the origin and reaches the edge exactly when it fires;
#   EDGE    ONE pen stroke round the area, drawn INSIDE the true edge (its outer side is the edge):
#           it starts heavy where the attack comes from, runs round, and comes back a little
#           thinner, with round ends and soft corners — a contour, not a ruled figure;
#   HOT     the last 0.08 s: the whole area one strong red inside a heavier stroke — "now";
#   FIRED   solid red for two frames.
# What the edge says:  a HEAVY blow has a heavier stroke;  a lane that is still AIMING at the hero
# has a THIN stroke, and the pen comes down on it (thick, then its own weight) the moment it locks.
# The stroke is never broken: a closed contour round a fill is the enemy's, a broken outline with
# nothing in it is the hero's (his reach ring, his keg's ring) — also with the colour taken away.
# WHO it comes from is one small quiet mark inside the area, picked once from the shape and the
# owner's kind (see _pick_mark): nothing that needs the enemies' own scripts.
#
# TRUTH. The shapes are the ones contains() tests: a circle, a fan, and a lane with ROUND ends
# (seg_dist <= width / 2 is a capsule; the old ruled rectangle left its two ends out). Soft corners
# only ever take a few px AWAY from the unpadded shape, and contains() pads it by half the hero's
# radius, so nothing drawn here is ever outside what can hit. No time or area is decided here.

const LINE_W := 3.4            # stroke weight, world px (it runs from x PEN_IN to x PEN_OUT of this)
const HEAVY_W := 1.3           # ... more for a heavy blow
const PEN_IN := 1.26
const PEN_OUT := 0.78
const WASH := 0.13             # how red the whole-area tint is (0 = white, 1 = the danger red)
const CLOCK := 0.4             # the growing fill
const MARK := 0.62             # the small marks inside
const MARK_W := 2.3
const HOT := 0.72              # the whole area in its last 0.08 s
const HOT_T := 0.08
const FLASH_T := 0.03          # seconds the area stays solid once it fires: 2 frames (longer under hitstop)
const STAMP_T := 0.10          # the stroke lands thick and settles: draws the eye, never lies about the size
const SEG := 10.0              # px of curve per stroke segment (mitred: it reads as a curve)
const CORNER := 7.0            # radius of a fan's two soft outer corners
const AIM_W := 2.0             # stroke weight of a lane that is still aiming (it locks to LINE_W)
const PEN_START := -2.2        # where the pen starts a circle (radians; up and to the left)
const UNDER := 1.3             # a fill's hard side lies this far inside the true edge, under the stroke

enum Mark { UNSET = -1, NONE, DENT, TICKS, CROSS, RING, BEADS, RIM, ARC, TWIN, WALL, SPINE, CUT, CHEVRONS, DOTS, SIGHT }

# one quad, reused for every piece of a stroke (no allocation per frame)
static var _qp := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _qc := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
static var _qu := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

var _mark: int = Mark.UNSET


## Which small mark says who this warning comes from. From the shape and the owner's kind only.
##   circle  slime: the dent where it lands · bomber: the blast's ticks round the rim · no owner (a
##           falling shell, a death blast): a target · splitter: the swell, a ring inside ·
##           shaman: a ring of beads · brute: a second rim (the ring that will run out from it)
##   fan     an arc along the swing (grunt and anything unknown) · brute: two · shield: a second
##           line on the front, the slab · bannerman: the spear's line · stalker: one straight cut
##   lane    charger: chevrons along the run · slinger: the stone's dotted path · sniper: a sight line
func _pick_mark() -> int:
	var k: StringName = &""
	if owner != null and is_instance_valid(owner):
		k = owner.kind
	match shape:
		Shape.CIRCLE:
			if owner == null:
				return Mark.CROSS
			match k:
				&"slime": return Mark.DENT
				&"bomber": return Mark.TICKS
				&"splitter": return Mark.RING
				&"shaman": return Mark.BEADS
				&"brute": return Mark.RIM
			return Mark.NONE
		Shape.SECTOR:
			if half >= PI - 0.001:
				return Mark.NONE
			match k:
				&"brute": return Mark.TWIN
				&"shield": return Mark.WALL
				&"bannerman": return Mark.SPINE
				&"stalker": return Mark.CUT
			return Mark.ARC
		Shape.STRIP:
			match k:
				&"charger": return Mark.CHEVRONS
				&"slinger": return Mark.DOTS
				&"sniper": return Mark.SIGHT
	return Mark.NONE


## Draw on the ground layer (world space). Called by World.draw_ground.
func paint(ci: CanvasItem) -> void:
	if cancelled:
		return
	if _mark == Mark.UNSET:
		_mark = _pick_mark()
	var red := Pal.DANGER
	if fired:
		if after_t <= FLASH_T:
			_area(ci, red, 1.0, 0.0)
		return
	var lw := LINE_W + (HEAVY_W if heavy else 0.0)
	if dur - t <= HOT_T:
		_area(ci, Pal.tint(red, HOT), 1.0, UNDER)
		_stroke(ci, lw + 2.0, red)
		return
	_area(ci, Pal.tint(red, WASH), 1.0, UNDER)
	_area(ci, Pal.tint(red, CLOCK), frac(), UNDER)
	if _mark > Mark.NONE:
		_marks(ci, Pal.tint(red, MARK))
	if track_mode != 0 and t < track_until:
		lw = AIM_W                                 # still aiming: the pen has not come down yet
	else:
		# the stroke lands thick and settles — when the warning appears, or when its aim locks
		lw += 3.0 * (1.0 - Mx.ease(Mx.E.OUT_CUBIC, (t - (track_until if track_mode != 0 else 0.0)) / STAMP_T))
	_stroke(ci, lw, red)


func _round() -> bool:
	return shape == Shape.CIRCLE or (shape == Shape.SECTOR and half >= PI - 0.001)


## The hit area as a flat fill, grown to progress `f` from where the attack comes from (1 = all of
## it: it reaches the edge exactly then). `under` > 0 keeps a fan's hard sides that far inside the
## true edge, under the stroke; 0 = the exact shape (the two frames it stands solid).
func _area(ci: CanvasItem, col: Color, f: float, under: float) -> void:
	if f <= 0.0:
		return
	if _round():
		Ink.disc(ci, pos, r * f, col)
	elif shape == Shape.SECTOR:
		var ang := dir.angle()
		# the same fan moved `e` along its axis: its sides run `under` px inside the true sides
		var e := under / maxf(sin(half), 0.3) if half < PI * 0.5 else 0.0
		Ink.pie(ci, pos + dir * e, maxf(r - under - e, 1.0) * f, ang - half, ang + half, col)
	else:
		var ln := length * f
		var hw := width * 0.5
		var front := pos + dir * ln
		if ln > 0.7:
			Ink.seg(ci, pos, front, width, col)
		Ink.disc(ci, pos, hw, col)
		Ink.disc(ci, front, hw, col)


## A piece of stroke along an arc whose OUTER side is the circle (c, ro): its weight runs from
## w0 to w1 on the inside. Both sides antialiased; flat ends (they butt against the next piece).
static func _arc(ci: CanvasItem, c: Vector2, ro: float, a0: float, a1: float, w0: float, w1: float, col: Color, segs: int) -> void:
	_qc[0] = col
	_qc[1] = col
	_qc[2] = col
	_qc[3] = col
	# one edge code for the whole piece, from its mean weight (the weight changes by a px at most:
	# the edge it gives is right to a fifth of a px)
	var hm := maxf((w0 + w1) * 0.25, Ink.MIN_R)
	var k := (hm + Ink.PAD) / hm
	_qu[0] = Vector2(Ink.UVO, Ink.UVO - k)
	_qu[1] = _qu[0]
	_qu[2] = Vector2(Ink.UVO, Ink.UVO + k)
	_qu[3] = _qu[2]
	var out := ro + Ink.PAD
	var da := (a1 - a0) / float(segs)
	var dw := (w1 - w0) / float(segs)
	var a := a0
	var w := w0
	var dx := cos(a)
	var dy := sin(a)
	var ri := maxf(ro - w - Ink.PAD, 0.0)
	_qp[0] = Vector2(c.x + dx * out, c.y + dy * out)
	_qp[3] = Vector2(c.x + dx * ri, c.y + dy * ri)
	for i in segs:
		a += da
		w += dw
		dx = cos(a)
		dy = sin(a)
		ri = maxf(ro - w - Ink.PAD, 0.0)
		_qp[1] = Vector2(c.x + dx * out, c.y + dy * out)
		_qp[2] = Vector2(c.x + dx * ri, c.y + dy * ri)
		ci.draw_primitive(_qp, _qc, _qu)
		_qp[0] = _qp[1]
		_qp[3] = _qp[2]


## THE EDGE: one pen stroke, `lw` wide on average, heavier where it starts, lighter where it ends.
## Its outer side is the true edge everywhere, and it is always closed.
func _stroke(ci: CanvasItem, lw: float, col: Color) -> void:
	var w0 := lw * PEN_IN
	var w1 := lw * PEN_OUT
	if _round():
		# once round and a little past the start
		var a1 := PEN_START + TAU + 0.1
		_arc(ci, pos, r, PEN_START, a1, w0, w1, col, clampi(int(r * TAU / SEG), 14, 76))
		Ink.disc(ci, pos + Mx.dir(PEN_START) * maxf(r - w0 * 0.5, 0.5), w0 * 0.5, col)
		Ink.disc(ci, pos + Mx.dir(a1) * maxf(r - w1 * 0.5, 0.5), w1 * 0.5, col)
	elif shape == Shape.SECTOR:
		# out along one side, round a soft corner, along the arc, round the other, and home
		var ang := dir.angle()
		var a0 := ang - half
		var a2 := ang + half
		var rho := minf(CORNER, r * 0.22)
		var phi := asin(clampf(rho / maxf(r - rho, 1.0), 0.0, 0.9))
		if phi * 2.4 > a2 - a0:
			rho = 0.0
			phi = 0.0
		var d0 := Mx.dir(a0)
		var d2 := Mx.dir(a2)
		var n0 := Vector2(-d0.y, d0.x)             # into the fan from its first side
		var n2 := Vector2(d2.y, -d2.x)             # ... and from its second
		var reach := sqrt(maxf((r - rho) * (r - rho) - rho * rho, 1.0))      # where a side meets its corner
		var home := pos + dir * minf(lw * 0.5 / maxf(sin(minf(half, PI * 0.5)), 0.25), r * 0.5)
		Ink.seg(ci, home, pos + d0 * reach + n0 * (w0 * 0.5), w0, col)
		if rho > 0.0:
			_arc(ci, pos + Mx.dir(a0 + phi) * (r - rho), rho, a0 - PI * 0.5, a0 + phi, w0, w0, col, 4)
		_arc(ci, pos, r, a0 + phi, a2 - phi, w0, w1, col, clampi(int(r * (a2 - a0 - 2.0 * phi) / SEG), 4, 60))
		if rho > 0.0:
			_arc(ci, pos + Mx.dir(a2 - phi) * (r - rho), rho, a2 - phi, a2 + PI * 0.5, w1, w1, col, 4)
		Ink.seg(ci, pos + d2 * reach + n2 * (w1 * 0.5), home, w1, col)
		Ink.disc(ci, home, w0 * 0.5, col)
	else:
		var hw := width * 0.5
		var off := dir.orthogonal() * maxf(hw - lw * 0.5, 0.5)
		var b := pos + dir * length
		var ang2 := dir.angle()
		var cap := clampi(int(hw * PI / 7.0), 5, 14)
		_arc(ci, b, hw, ang2 - PI * 0.5, ang2 + PI * 0.5, lw, lw, col, cap)
		Ink.seg(ci, pos + off, b + off, lw, col)
		Ink.seg(ci, pos - off, b - off, lw, col)
		_arc(ci, pos, hw, ang2 + PI * 0.5, ang2 + PI * 1.5, lw, lw, col, cap)


## A lane that is BEING RUN right now (a charge after its warning fired): what is still ahead of
## the body, from `a` (left open: the body is there) to `b` (the round far end), `w` px wide, in the
## look of a warning's last moment — flat and opaque like everything else in this file. For an
## enemy script whose attack goes on after its warning: one call, so it stays in the one red hand.
static func paint_run(ci: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	var d := b - a
	var l := d.length()
	if l < 1.0:
		return
	d /= l
	var hw := w * 0.5
	var red := Pal.DANGER
	var fill := Pal.tint(red, HOT)
	Ink.seg(ci, a, b, w, fill)
	Ink.disc(ci, b, hw, fill)
	var lw := LINE_W + HEAVY_W + 2.0
	var off := d.orthogonal() * maxf(hw - lw * 0.5, 0.5)
	Ink.seg(ci, a + off, b + off, lw, red)
	Ink.seg(ci, a - off, b - off, lw, red)
	var ang := d.angle()
	_arc(ci, b, hw, ang - PI * 0.5, ang + PI * 0.5, lw, lw, red, clampi(int(hw * PI / 7.0), 5, 14))


## WHO: the small mark of the owner's kind (see _pick_mark). Thin, one tone, inside the area.
func _marks(ci: CanvasItem, col: Color) -> void:
	var w := MARK_W
	match _mark:
		Mark.DENT:
			Ink.ring(ci, pos, r * 0.56, w, col, 1.0, 0.55, PI - 0.55, 8)
		Mark.TICKS:
			for i in 8:
				var d := Mx.dir(TAU * (float(i) + 0.5) / 8.0)
				Ink.seg(ci, pos + d * (r * 0.74), pos + d * (r - 9.0), w, col)
		Mark.CROSS:
			for i in 4:
				var d2 := Mx.dir(PI * 0.5 * float(i))
				Ink.seg(ci, pos + d2 * (r * 0.42), pos + d2 * (r - 9.0), w, col)
			Ink.disc(ci, pos, 3.2, col)
		Mark.RING:
			Ink.ring(ci, pos, r * 0.52, w, col, 1.0, 0.0, TAU, clampi(int(r * 0.4), 14, 32))
		Mark.BEADS:
			for i in 10:
				Ink.disc(ci, pos + Mx.dir(TAU * float(i) / 10.0) * (r * 0.68), 2.6, col)
		Mark.RIM:
			Ink.ring(ci, pos, r - 11.0, w, col, 1.0, 0.0, TAU, clampi(int(r * 0.3), 12, 40))
		Mark.ARC, Mark.TWIN, Mark.WALL:
			var ang := dir.angle()
			var span := maxf(half - 0.24, 0.12)
			if _mark == Mark.WALL:
				Ink.ring(ci, pos, r - 10.0, w, col, 1.0, ang - span, ang + span, clampi(int(r * span / 4.0), 6, 40))
			else:
				var ra := r * (0.62 if _mark == Mark.ARC else 0.74)
				Ink.ring(ci, pos, ra, w, col, 1.0, ang - span, ang + span, clampi(int(ra * span / 4.0), 6, 40))
				if _mark == Mark.TWIN:
					Ink.ring(ci, pos, r * 0.48, w, col, 1.0, ang - span, ang + span, clampi(int(r * span / 8.0), 6, 30))
		Mark.SPINE:
			Ink.seg(ci, pos + dir * (r * 0.3), pos + dir * (r - 10.0), w, col)
		Mark.CUT:
			var ang2 := dir.angle()
			var span2 := maxf(half - 0.2, 0.1)
			Ink.seg(ci, pos + Mx.dir(ang2 - span2) * (r * 0.82), pos + Mx.dir(ang2 + span2) * (r * 0.44), w, col)
		Mark.CHEVRONS:
			var nrm := dir.orthogonal() * (width * 0.24)
			var back := dir * (width * 0.24)
			var s := 46.0
			while s < length - 12.0:
				var tipp := pos + dir * s
				Ink.seg(ci, tipp - back + nrm, tipp, w, col)
				Ink.seg(ci, tipp - back - nrm, tipp, w, col)
				s += 62.0
		Mark.DOTS:
			var s2 := 30.0
			while s2 < length - 6.0:
				Ink.disc(ci, pos + dir * s2, 2.3, col)
				s2 += 30.0
		Mark.SIGHT:
			Ink.seg(ci, pos + dir * 12.0, pos + dir * maxf(length - 6.0, 13.0), 1.6, col)
