class_name Actor
extends Node2D
## Anything with a body on the ground plane: the player and every enemy.
## `position` is the GROUND point (feet). Height above the ground is `z` (drawn as -y).
## Actors never use _process: the World ticks them in a fixed order with the scaled game dt.

const KNOCK_DECEL := 1400.0

var world: World
var hp: float = 1.0
var max_hp: float = 1.0
var radius: float = 16.0          # body radius on the ground plane (hit tests, separation)
var body_h: float = 60.0          # visual height: where sparks / numbers appear
var facing: int = 1               # 1 = right, -1 = left
var z: float = 0.0
var vz: float = 0.0
var push: Vector2 = Vector2.ZERO  # knockback velocity, decays with KNOCK_DECEL
var dead: bool = false
var flash: float = 0.0            # > 0: draw in the hit-flash colour
var flash_col: Color = Ink.RED
var squash: Vector2 = Vector2.ONE # visual squash/stretch, eases back to ONE
var stun_t: float = 0.0
var slow_until: float = 0.0
var slow_mul: float = 1.0
var jitter: float = 0.0           # hit jitter seconds (x wobble while struck)


## Centre of the body in world space (for sparks, numbers, homing).
func chest() -> Vector2:
	return position + Vector2(0.0, -(body_h * 0.55) - z)


func airborne() -> bool:
	return z > 0.5


## Knock the body back so it SLIDES `dist` px in direction `dir`, optionally popping it up to
## an apex of `launch_h` px.
func knockback(dir: Vector2, dist: float, launch_h: float = 0.0) -> void:
	if dist > 0.0 and dir.length_squared() > 0.0001:
		push = dir.normalized() * sqrt(2.0 * KNOCK_DECEL * dist)
	if launch_h > 0.0:
		vz = maxf(vz, sqrt(2.0 * Cfg.GRAVITY * launch_h))
		z = maxf(z, 0.6)


func add_slow(mul: float, dur: float) -> void:
	slow_mul = minf(mul, slow_mul if G.t < slow_until else 1.0)
	slow_until = maxf(slow_until, G.t + dur)


func speed_mul() -> float:
	return slow_mul if G.t < slow_until else 1.0


func pop_squash(x: float, y: float) -> void:
	squash = Vector2(x, y)


## Shared body physics: knockback slide, launch arc, flash / squash recovery, arena clamp.
func tick_body(dt: float) -> void:
	if push != Vector2.ZERO:
		position += push * dt
		var sp := push.length()
		var ns := maxf(0.0, sp - KNOCK_DECEL * dt)
		push = push * (ns / sp) if sp > 0.001 and ns > 0.0 else Vector2.ZERO
	if z > 0.0 or vz > 0.0:
		vz -= Cfg.GRAVITY * dt
		z += vz * dt
		if z <= 0.0:
			z = 0.0
			vz = 0.0
			on_land()
	if flash > 0.0:
		flash -= dt
	if jitter > 0.0:
		jitter -= dt
	if stun_t > 0.0:
		stun_t -= dt
	squash = Mx.damp_v(squash, Vector2.ONE, 14.0, dt)
	position = Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)


func on_land() -> void:
	pass


## Additive light for this actor (glowing eyes, blades, auras). Called by the Fx glow layer — ONE
## additive node for the whole world — with the draw transform at this actor's ground position
## (not mirrored, not lifted by z). Draw with Ink.glow / Ink.glow_line / any Ink shape: everything
## drawn here ADDS light. Leave the transform as you found it or reset it to this origin.
func draw_glow(_ci: CanvasItem) -> void:
	pass
