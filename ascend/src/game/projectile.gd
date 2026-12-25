class_name Projectile
extends Node2D
## A moving hit: bullets, stones, thrown blades, lobbed kegs. Created with World.shoot(spec).
## `position` is the ground point; it is drawn `height` px above it.

var world: World
var team: int = 0                    # 0 = player's, 1 = enemy's
var vel: Vector2 = Vector2.ZERO
var radius: float = 8.0
var height: float = 46.0
var max_range: float = 600.0
var travelled: float = 0.0
var pierce: int = 0                  # extra targets it may pass through (-1 = infinite)
var hit: Hit = null                  # player projectiles: the hit template
var amount: float = 0.0              # enemy projectiles: damage
var knock: float = 24.0
var style: StringName = &"bullet"    # &"bullet" | &"stone" | &"blade" | &"orb" | &"wave"
var col: Color = Ink.INK
var draw_fn: Callable = Callable()   # custom drawing: func(ci: Projectile)
var glow_fn: Callable = Callable()   # custom additive light: func(ci: CanvasItem, pr: Projectile), origin = ground point
var glow_col: Color = Color(0, 0, 0, 0)   # alpha > 0: a default glow of this colour around the projectile
var on_hit: Callable = Callable()    # func(target: Actor, at: Vector2)   (after damage)
var on_end: Callable = Callable()    # func(at: Vector2, hit_something: bool)
var seen: Dictionary = {}
var dead: bool = false
var age: float = 0.0
var hit_any: bool = false
var spin: float = 0.0
# lobbed arc (ignores collisions until it lands)
var lob: bool = false
var lob_from: Vector2
var lob_to: Vector2
var lob_dur: float = 0.4
var lob_h: float = 80.0


## Additive light hook (called by the Fx glow layer with the transform at the ground point).
## The look has no glow haze: only a custom `glow_fn` draws here; `glow_col` is accepted and ignored.
func draw_glow(ci: CanvasItem) -> void:
	if glow_fn.is_valid():
		glow_fn.call(ci, self)


func tick(dt: float) -> void:
	if dead:
		return
	age += dt
	if lob:
		var u := clampf(age / lob_dur, 0.0, 1.0)
		position = lob_from.lerp(lob_to, u)
		height = 4.0 * lob_h * u * (1.0 - u) + 8.0
		spin += dt * 9.0
		if u >= 1.0:
			_end()
		queue_redraw()
		return
	var step := vel * dt
	position += step
	travelled += step.length()
	if team == 0:
		for e: Enemy in world.enemies:
			if e.dead or not e.targetable or seen.has(e.get_instance_id()):
				continue
			if e.position.distance_to(position) <= radius + e.radius:
				seen[e.get_instance_id()] = true
				hit_any = true
				if hit != null:
					var h := hit.clone()
					h.dir = vel.normalized()
					h.origin = position - h.dir * 20.0
					world.hit_one(e, h)
				if on_hit.is_valid():
					on_hit.call(e, position)
				if pierce == 0:
					_end()
					return
				if pierce > 0:
					pierce -= 1
	else:
		var p := world.player
		if not p.dead and p.position.distance_to(position) <= radius + Cfg.PLAYER_RADIUS:
			var h2 := Hit.make(&"enemy", 0.0)
			h2.amount = amount
			h2.dir = vel.normalized()
			h2.origin = position
			h2.knock = knock
			var landed := p.take_hit(h2)
			hit_any = landed
			if landed or not p.is_invuln():
				_end()
				return
	if travelled >= max_range or not Cfg.ARENA.grow(60.0).has_point(position):
		_end()
		return
	queue_redraw()


func _end() -> void:
	if dead:
		return
	dead = true
	if on_end.is_valid():
		on_end.call(position, hit_any)


# --- drawing ------------------------------------------------------------------------------------------
# Small flat shapes. An ENEMY shot is always the one danger red, whatever `col` says, so a threat in
# the air can never be mistaken for anything else; the hero's shots are `col` (ink or the job accent).
# Fast shots drag a short tapered tail; a lobbed shot has a tiny flat mark on the ground under it.

const TAIL_FROM := 220.0       # px/s: slower shots have no tail
const TAIL_SEC := 0.05         # tail length = speed x this ...
const TAIL_MAX := 56.0         # ... up to this many px
const KEY := 2.0               # white keyline around the head, so it stays readable over line art


func _draw() -> void:
	if draw_fn.is_valid():
		draw_fn.call(self)
		return
	var c := Vector2(0.0, -height)
	var sp := vel.length()
	var d := vel / sp if sp > 1.0 else Vector2.RIGHT
	var ink := Pal.DANGER if team == 1 else col
	if lob:
		var k := clampf(1.0 - (height - 8.0) / maxf(lob_h * 1.6, 1.0), 0.4, 1.0)
		Ink.ellipse(self, Vector2.ZERO, radius * 0.9 * k, radius * 0.36 * k, Pal.TRACK)
	var tail := 0.0
	if sp >= TAIL_FROM and not lob:
		tail = minf(minf(sp * TAIL_SEC, TAIL_MAX), travelled)
	match style:
		&"bullet":
			var hr := maxf(radius * 0.62, 2.6)
			Ink.disc(self, c, hr + KEY, Pal.LIGHT)
			if tail > hr:
				Ink.taper(self, c - d * tail, c, 0.8, hr * 1.7, ink)
			Ink.disc(self, c, hr, ink)
		&"blade":
			# a dart: fat at the back, a point at the front
			if tail > radius:
				Ink.taper(self, c - d * (radius * 1.6 + tail), c - d * radius * 1.6, 0.8, radius * 0.7, ink)
			Ink.taper(self, c - d * radius * 2.2, c + d * radius * 1.4, radius * 0.9 + KEY * 2.0, 1.0 + KEY * 2.0, Pal.LIGHT)
			Ink.taper(self, c - d * radius * 2.2, c + d * radius * 1.4, radius * 0.9, 1.0, ink)
		&"wave":
			var ang := d.angle()
			Ink.crescent(self, c - d * radius * 1.6, radius * 2.2, ang - 1.1, ang + 1.1, radius * 0.9, ink, 0.5, 14)
		_:
			# "stone", "orb" and anything unknown: a ball
			Ink.disc(self, c, radius + KEY, Pal.LIGHT)
			if tail > radius:
				Ink.taper(self, c - d * tail, c, 0.8, radius * 1.5, ink)
			Ink.disc(self, c, radius, ink)
			if team == 0 and style == &"stone" and radius >= 5.0:
				# the hero's thrown things are line art: an outlined ball
				Ink.disc(self, c, radius - minf(3.0, radius * 0.45), Pal.LIGHT)
