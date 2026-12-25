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


## Additive light (called by the Fx glow layer with the transform at the ground point).
func draw_glow(ci: CanvasItem) -> void:
	if glow_fn.is_valid():
		glow_fn.call(ci, self)
	elif glow_col.a > 0.0:
		Ink.glow(ci, Vector2(0.0, -height), radius * 3.2, glow_col)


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


func _draw() -> void:
	if draw_fn.is_valid():
		draw_fn.call(self)
		return
	var c := Vector2(0.0, -height)
	var d := vel.normalized() if vel.length() > 1.0 else Vector2.RIGHT
	match style:
		&"bullet":
			Ink.taper(self, c - d * minf(travelled, 70.0), c, 1.0, radius * 0.9, col)
		&"stone":
			Ink.disc(self, c, radius, col)
			Ink.disc(self, c, radius - 3.0, Ink.RED if team == 1 else Ink.PAPER)
		&"blade":
			Ink.taper(self, c - d * radius * 2.2, c + d * radius * 1.4, radius * 0.9, 1.0, col)
		&"wave":
			var ang := d.angle()
			Ink.crescent(self, c - d * radius * 1.6, radius * 2.2, ang - 1.1, ang + 1.1, radius * 0.9, col, 0.5, 12)
		_:
			Ink.disc(self, c, radius, col)
	# small ground shadow so height reads
	Ink.ellipse(self, Vector2.ZERO, radius * 0.9, radius * 0.4, Ink.a(Ink.INK, 0.16))
