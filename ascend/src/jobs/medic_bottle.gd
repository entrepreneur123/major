extends Node2D
## 약병 — the medic's bottle in the air. It only flies: from the hand in an arc to its spot, which goes on
## following the body it was thrown at for as long as that lives; the job (medic.gd) decides what the burst
## does. Added with world.add_extra(); the world ticks and frees it.
##
##   bottle.lob(to, follow, sec, apex)     start the arc (travel is NOT scaled by the area stat)
##   bottle.on_land                        func(at: Vector2)

const Look := preload("res://src/jobs/medic_look.gd")
const FOLLOW := 260.0                # px a second the spot may move after its body

var dead: bool = false
var start_h: float = 60.0            # height of the hand it leaves
var kind: int = 0                    # which bottle it is (Look.bottle)
var on_land: Callable = Callable()

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _follow: Enemy = null
var _dur: float = 0.42
var _apex: float = 90.0
var _t: float = 0.0
var _way: float = 1.0
var _h: float = 0.0


func lob(to: Vector2, follow: Enemy, sec: float, apex: float) -> void:
	_from = position
	_to = to
	_follow = follow
	_dur = maxf(sec, 0.05)
	_apex = apex
	_h = start_h
	_way = 1.0 if to.x >= position.x else -1.0
	z_index = 4                      # over the figures


func tick(dt: float) -> void:
	_t += dt
	if _follow != null:
		if is_instance_valid(_follow) and not _follow.dead:
			_to = _to.move_toward(_follow.position, FOLLOW * dt)
		else:
			_follow = null
	var u := clampf(_t / _dur, 0.0, 1.0)
	position = _from.lerp(_to, u)
	_h = start_h * (1.0 - u) + 4.0 * _apex * u * (1.0 - u)
	if u >= 1.0:
		dead = true
		if on_land.is_valid():
			on_land.call(position)
	queue_redraw()


# ======== LOOK ========

func _draw() -> void:
	if dead:
		return
	var u := clampf(_t / _dur, 0.0, 1.0)
	# where it comes down: its shadow, a few dry strokes that draw together the lower it gets
	Brush.put(self, Brush.art(&"medic", &"spot"), int(_t * 11.0) % 3, 0, _to - position, Vector2.RIGHT, lerpf(60.0, 34.0, u), Pal.MEDIC)
	# end over end, a little stretched along its way at both ends of the arc
	var down := Vector2.DOWN.rotated(_way * (_t * 15.0 + 0.6))
	Look.bottle(self, Vector2(0.0, -_h - 8.0), down, 1.12, kind)
