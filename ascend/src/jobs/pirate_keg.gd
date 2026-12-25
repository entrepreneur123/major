extends Node2D
## 화약통 — the pirate's keg while it exists in the world: it sits at the kicker's foot, flies in an
## arc, lands and waits. It only carries position and timing; the job (pirate.gd) decides what the
## landing and the explosion do. Added with world.add_extra(); the world ticks and frees it.
##
##   keg.lob(to, dur, apex)     start the arc (travel is NOT scaled by the area stat)
##   keg.fuse = 0.4             seconds after landing until on_boom fires (< 0 = wait for the job)
##   keg.on_land / keg.on_boom  func(at: Vector2)
##   keg.dead = true            remove it (the job does this when it detonates the keg itself)

const REST_LIMIT := 1.5              # a landed keg nobody detonated fizzles out after this long

var dead: bool = false
var height: float = 0.0              # px above the ground point
var start_h: float = 0.0             # height it leaves from (a hand-thrown keg starts at the hand)
var spin: float = 0.0                # radians, while flying
var fuse: float = -1.0
var fuse_total: float = 0.0
var flying: bool = false
var landed: bool = false
var age: float = 0.0
var big: bool = false                # awakened look (ghost keg)
var on_land: Callable = Callable()
var on_boom: Callable = Callable()

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _dur: float = 0.36
var _apex: float = 90.0
var _t: float = 0.0
var _rest: float = 0.0
var _bounce: float = 0.0


func lob(to: Vector2, dur: float, apex: float) -> void:
	_from = position
	_to = to
	_dur = maxf(dur, 0.05)
	_apex = apex
	_t = 0.0
	flying = true
	landed = false
	height = start_h
	fuse_total = fuse


func tick(dt: float) -> void:
	age += dt
	if flying:
		_t += dt
		var u := clampf(_t / _dur, 0.0, 1.0)
		position = _from.lerp(_to, u)
		height = start_h * (1.0 - u) + 4.0 * _apex * u * (1.0 - u)
		spin += dt * 13.0
		if u >= 1.0:
			flying = false
			landed = true
			height = 0.0
			spin = 0.0
			_bounce = 1.0
			if on_land.is_valid():
				on_land.call(position)
	elif landed:
		_rest += dt
		_bounce = maxf(0.0, _bounce - dt * 7.0)
		if fuse >= 0.0:
			fuse -= dt
			if fuse <= 0.0:
				dead = true
				if on_boom.is_valid():
					on_boom.call(position)
		elif _rest >= REST_LIMIT:
			dead = true
	queue_redraw()


# ======== LOOK ========
# Placeholder barrel: 22 × 26, two bands, a blinking fuse spark. Everything below is re-skinned.

func _draw() -> void:
	var w := 11.0 * (1.2 if big else 1.0)
	var h := 26.0 * (1.2 if big else 1.0)
	var sh := clampf(1.0 - height / 200.0, 0.4, 1.0)
	Ink.ellipse(self, Vector2.ZERO, 13.0 * sh, 5.0 * sh, Pal.a(Pal.DARK, 0.18))
	var sq := 1.0 + 0.22 * _bounce
	draw_set_transform(Vector2(0.0, -height - h * 0.5 / sq), spin, Vector2(sq, 1.0 / sq))
	var body := Pal.PIRATE if big else Pal.MID
	Ink.rrect(self, Rect2(-w - 2.0, -h * 0.5 - 2.0, w * 2.0 + 4.0, h + 4.0), 6.0, Pal.DARK)
	Ink.rrect(self, Rect2(-w, -h * 0.5, w * 2.0, h), 5.0, body)
	Ink.rect(self, Rect2(-w, -h * 0.28, w * 2.0, 3.0), Pal.PIRATE_B)
	Ink.rect(self, Rect2(-w, h * 0.20, w * 2.0, 3.0), Pal.PIRATE_B)
	# fuse: a short cord and a spark that blinks faster as the fuse runs down
	var top := Vector2(3.0, -h * 0.5)
	Ink.stroke(self, top, top + Vector2(4.0, -7.0), 2.5, Pal.DARK)
	var rate := 14.0
	if fuse_total > 0.0 and landed:
		rate = lerpf(34.0, 14.0, clampf(fuse / fuse_total, 0.0, 1.0))
	if int(age * rate) % 2 == 0:
		Ink.disc(self, top + Vector2(4.0, -8.0), 4.0, Pal.PIRATE_B)
		Ink.disc(self, top + Vector2(4.0, -8.0), 2.0, Pal.LIGHT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Additive light of the fuse spark (Fx glow layer; origin = ground point).
func draw_glow(ci: CanvasItem) -> void:
	var a := 0.55 + 0.35 * sin(age * 40.0)
	Ink.glow(ci, Vector2(6.0, -height - 34.0), 18.0, Pal.a(Pal.PIRATE_B, a))
