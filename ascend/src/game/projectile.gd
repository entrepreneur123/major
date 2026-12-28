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
var _shaved := false            # it has gone by the hero closely, once is enough
var spin: float = 0.0
static var A_SHOT := Brush.art(&"base", &"shot")
static var A_STREAK := Brush.art(&"base", &"streak")
static var A_DAB := Brush.art(&"base", &"dab")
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
			if landed and on_hit.is_valid():
				on_hit.call(p, position)
			if landed or not p.is_invuln():
				_end()
				return
		elif not _shaved and p.position.distance_to(position) <= radius + Cfg.PLAYER_RADIUS + World.GRAZE_PX and vel.dot(p.position - position) < 0.0:
			_shaved = true                 # it is past him, and it was close
			world.graze(vel)
	if travelled >= max_range or not Cfg.VIEW.grow(60.0).has_point(position):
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
# One rule, the same as on the ground:  the ENEMY's is the one danger red and FILLED,  the HERO's
# is a HOLLOW shape in his colour (white inside a coloured contour), never red.
#   enemy shot  a solid red head whatever `col` says, a red wedge of a tail, and a small flat red
#               mark on the ground under it: the head flies at chest height, the mark is where it
#               really is (the point that hits);
#   hero shot   `col` — and where the caller left it at plain ink, the colour of the hero's job —
#               as a contour round a white inside, with a thin tail and no ground mark.
# They differ by form as well as by colour: with the colour taken away one is a solid dot on its
# ground mark, the other a ring. A lobbed shot keeps its tiny grey mark on the ground under it.

const TAIL_FROM := 220.0       # px/s: slower shots have no tail
const TAIL_SEC := 0.05         # tail length = speed x this ...
const TAIL_MAX := 56.0         # ... up to this many px
const KEY := 2.0               # white keyline around the head, so it stays readable over line art
const SPOT := 0.4              # how red the ground mark under an enemy shot is (0 = white, 1 = the danger red)


## The hero's colour for a shot the caller left at plain ink: his job's (Player.job_accent()).
func _hero_col() -> Color:
	if col != Pal.DARK or world == null or world.player == null:
		return col
	return world.player.job_accent()


## The mark on the ground right under it. An enemy's shot flies over everybody, its mark lies under everybody: the World
## paints it with the floor (draw_ground). (A lobbed thing with a picture of its own has its circle there.)
func paint_spot(ci: CanvasItem, at: Vector2) -> void:
	if lob:
		if not draw_fn.is_valid():
			var k := clampf(1.0 - (height - 8.0) / maxf(lob_h * 1.6, 1.0), 0.4, 1.0)
			Brush.put(ci, A_DAB, 0, 2, at, Vector2.RIGHT, radius * 0.95 * k, Pal.TRACK, Brush.FLAT, 0.42)
	elif team == 1:
		Brush.put(ci, A_DAB, 0, 2, at, Vector2.RIGHT, radius * 1.2, Pal.tint(Pal.DANGER, SPOT), Brush.FLAT, 0.42)


func _draw() -> void:
	if draw_fn.is_valid():
		draw_fn.call(self)
		return
	var c := Vector2(0.0, -height)
	var sp := vel.length()
	var d := vel / sp if sp > 1.0 else Vector2.RIGHT
	var foe := team == 1
	var ink := Pal.DANGER if foe else _hero_col()
	if not foe:
		paint_spot(self, Vector2.ZERO)
	var tail := 0.0
	if sp >= TAIL_FROM and not lob:
		tail = minf(minf(sp * TAIL_SEC, TAIL_MAX), travelled)
	match style:
		&"bullet":
			var hr := maxf(radius * 0.62, 2.6)
			if foe:
				clot(self, c, d, hr, tail)
			else:
				_hollow(c, d, maxf(hr, 4.0), tail, ink)
		&"blade":
			# a dart: fat at the back, a point at the front
			if tail > radius:
				Ink.taper(self, c - d * (radius * 1.6 + tail), c - d * radius * 1.6, 0.8, radius * (0.7 if foe else 0.3), ink)
			Ink.taper(self, c - d * radius * 2.2, c + d * radius * 1.4, radius * 0.9 + KEY * 2.0, 1.0 + KEY * 2.0, Pal.LIGHT)
			Ink.taper(self, c - d * radius * 2.2, c + d * radius * 1.4, radius * 0.9, 1.0, ink)
			if not foe and radius >= 7.0:
				# the hero's blade is a contour: white inside
				Ink.taper(self, c - d * radius * 1.7, c + d * radius * 0.5, radius * 0.9 - 4.4, 0.4, Pal.LIGHT)
		&"wave":
			var ang := d.angle()
			Ink.crescent(self, c - d * radius * 1.6, radius * 2.2, ang - 1.1, ang + 1.1, radius * (0.9 if foe else 0.36), ink, 0.5, 14)
		_:
			# "stone", "orb" and anything unknown: a ball
			if foe:
				clot(self, c, d, radius, tail)
			else:
				_hollow(c, d, radius, tail, ink)


## What an enemy throws: a wet red clot, the ball exactly as big as what hits, ragged behind where the air tears at it,
## another drawing twelve times a second; behind it a dry stroke of the brush as long as it is fast.
static func clot(ci: CanvasItem, c: Vector2, d: Vector2, r: float, tail: float) -> void:
	var f := int(G.rt * 12.0) % 3
	if tail > r * 2.0:
		Brush.line(ci, A_STREAK, f, 0, c - d * tail, c - d * r * 0.4, r * 2.1, Pal.DANGER, Brush.FLAT)
	Brush.put(ci, A_SHOT, f, 0, c, d, r, Pal.DANGER, Brush.FOE)


## The hero's ball: a contour in his colour round a white inside, and a thin tail.
func _hollow(c: Vector2, d: Vector2, hr: float, tail: float, ink: Color) -> void:
	Ink.disc(self, c, hr + KEY, Pal.LIGHT)
	if tail > hr:
		Ink.taper(self, c - d * tail, c - d * (hr * 0.8), 0.8, minf(hr * 0.7, 4.0), ink)
	Ink.disc(self, c, hr, ink)
	Ink.disc(self, c, hr - clampf(hr * 0.42, 1.8, 3.2), Pal.LIGHT)
