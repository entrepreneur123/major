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
