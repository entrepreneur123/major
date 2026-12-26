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
# DANGER IS RED AND ONLY RED. The drawn shape IS the hit area, in flat OPAQUE tints of the one
# danger red — nothing see-through, so it reads the same on the white field and under any effect,
# and nothing a player's own effect ever looks like (those are ink, white and the job's accent):
#   WHERE   the whole area in a pale red from the first frame, inside a thin red outline whose
#           OUTER edge is the true edge;
#   WHEN    a stronger red that grows from the origin and reaches the edge exactly when it fires;
#   HOT     the last 0.08 s: the whole area one strong red inside a heavier outline — "now";
#   FIRED   solid red for two frames.

const LINE_W := 3.0            # outline weight, world px
const WASH := 0.13             # how red the whole-area tint is (0 = white, 1 = the danger red)
const CLOCK := 0.4             # the growing fill
const HOT := 0.72              # the whole area in its last 0.08 s
const HOT_T := 0.08
const FLASH_T := 0.03          # seconds the area stays solid once it fires: 2 frames (longer under hitstop)
const STAMP_T := 0.10          # the outline lands thick and settles: draws the eye, never lies about the size


## Draw on the ground layer (world space). Called by World.draw_ground.
func paint(ci: CanvasItem) -> void:
	if cancelled:
		return
	var red := Pal.DANGER
	if fired:
		if after_t <= FLASH_T:
			_fill(ci, 1.0, red)
		return
	var f := frac()
	var hot := dur - t <= HOT_T
	if hot:
		_fill(ci, 1.0, Pal.tint(red, HOT))
		_outline(ci, LINE_W + 2.0, red)
		return
	_fill(ci, 1.0, Pal.tint(red, WASH))
	_fill(ci, f, Pal.tint(red, CLOCK))
	var lw := LINE_W + 3.0 * (1.0 - Mx.ease(Mx.E.OUT_CUBIC, t / STAMP_T))
	_outline(ci, lw, red)


## Fill the part of the shape reached at progress `f` (1 = the whole hit area).
func _fill(ci: CanvasItem, f: float, col: Color) -> void:
	if f <= 0.0:
		return
	match shape:
		Shape.CIRCLE:
			Ink.disc(ci, pos, r * f, col)
		Shape.SECTOR:
			if half >= PI - 0.001:
				Ink.disc(ci, pos, r * f, col)
			else:
				var ang := dir.angle()
				Ink.pie(ci, pos, r * f, ang - half, ang + half, col)
		Shape.STRIP:
			# a "line" drawn ACROSS the strip, as thick as the filled length: its antialiased edges
			# are the front and the back of the fill, its hard ends lie under the outline.
			var ln := length * f
			if ln < 0.7:
				return
			var mid := pos + dir * (ln * 0.5)
			var nrm := dir.orthogonal() * (width * 0.5)
			Ink.seg(ci, mid + nrm, mid - nrm, ln, col)


## The outline, drawn INSIDE the true edge (its outer edge is the hit area's edge).
func _outline(ci: CanvasItem, lw: float, col: Color) -> void:
	var inset := lw * 0.5
	match shape:
		Shape.CIRCLE:
			Ink.ring(ci, pos, maxf(r - inset, 0.5), lw, col)
		Shape.SECTOR:
			var rr := maxf(r - inset, 0.5)
			if half >= PI - 0.001:
				Ink.ring(ci, pos, rr, lw, col)
				return
			var ang := dir.angle()
			var a0 := ang - half
			var a1 := ang + half
			Ink.ring(ci, pos, rr, lw, col, 1.0, a0, a1)
			Ink.stroke(ci, pos, pos + Mx.dir(a0) * rr, lw, col)
			Ink.stroke(ci, pos, pos + Mx.dir(a1) * rr, lw, col)
		Shape.STRIP:
			var nrm := dir.orthogonal() * maxf(width * 0.5 - inset, 0.5)
			var a := pos + dir * inset
			var b := pos + dir * maxf(length - inset, inset)
			Ink.stroke(ci, a + nrm, b + nrm, lw, col)
			Ink.stroke(ci, b + nrm, b - nrm, lw, col)
			Ink.stroke(ci, b - nrm, a - nrm, lw, col)
			Ink.stroke(ci, a - nrm, a + nrm, lw, col)
