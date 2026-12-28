class_name Actor
extends Node2D
## Anything with a body on the ground plane: the player and every enemy.
## `position` is the GROUND point (feet). Height above the ground is `z` (drawn as -y).
## Actors never use _process: the World ticks them in a fixed order with the scaled game dt.
##
## ---- Hit reaction every body gets for free (driven by Enemy.apply_hit / Player.take_hit) -------------
##   knockback(dir, dist, launch_h)   a THROW: the body is squashed against the blow while the hit
##                                    is held, then leaves fast and STRETCHED along its path with
##                                    speed lines behind it, brakes hard, and a long slide ends in
##                                    a puff of dust (weight)
##   hit_squash(dir, amount)          squashed along the hit, then it springs back with one overshoot
##   hit_reel(dir, amount)            the whole body leans back from its feet with the blow, is held
##                                    there through the freeze, and rocks back past upright and
##                                    forward again before it stands
##   hit_blink(first, second, ...)    the WHOLE body goes one flat tone, then another, then back —
##                                    a hard blink, never a fade (see flat_mat). It needs nothing
##                                    from the body's draw code: the node's material is swapped.
##   `flash` / `flash_col` are still there for draw code that tints itself (an enemy's wind-up
##   tell, tint()): set `flash = seconds` and it counts down as before. Hits no longer use it.

## A knock brakes at this rate (px/s²): start speed = sqrt(2 · KNOCK_DECEL · distance). High on
## purpose: the body is GONE from where it stood in a frame or two and has stopped a few frames
## later (a 64 px knock leaves at 16 px a frame and is over in 8 frames).
const KNOCK_DECEL := 7600.0
## Squash spring: stiffness and damping (one visible overshoot, settled in about a quarter second).
const SQUASH_K := 820.0
const SQUASH_C := 24.0
## Reel spring (the lean of a struck body). The lean is HELD for as long as the blow carries the
## body; when it has all but stopped the body whips back past upright by half the lean and once
## more the other way — a quarter of a second, like a punched bag.
const REEL_K := 720.0
const REEL_C := 11.0
const REEL_MAX := 0.5
const REEL_CARRY := 520.0        # px/s: faster than this, the body is still being carried
## A knock of at least this many px is a throw: stretch on leaving, speed lines, dust where it stops.
const KNOCK_THROW_MIN := 28.0
const KNOCK_SKID_MIN := 52.0
const KNOCK_HOP_MAX := 26.0       # a launch this low that comes with a slide is a hop, not a juggle
const KNOCK_HOP_GRAV := 3.0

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
var flash: float = 0.0            # > 0: draw code that tints itself shows `flash_col` (tells; not hits)
var flash_col: Color = Pal.HURT
var squash: Vector2 = Vector2.ONE # visual squash/stretch, springs back to ONE
var pop_frame: int = -1           # the frame of the last pop_squash: a blow or a landing, drawn at once (Gait)
var stun_t: float = 0.0
var slow_until: float = 0.0
var slow_mul: float = 1.0
var jitter: float = 0.0           # hit jitter seconds (x wobble while struck)

var _blink_on: bool = false       # a hit_blink is running
var _blink_t: float = 0.0         # seconds of it left
var _blink_b: float = 0.0         # how many of those belong to the second tone
var _blink_col: Color = Pal.LIGHT # its current tone
var _blink_col_b: Color = Pal.DARK
var _blink_frame: int = -1        # the frame the blink started on (that frame always shows the first tone)
var _hold_on: bool = false        # tone_hold(): one flat tone until tone_clear()
var _hold_col: Color = Pal.DARK
var _tone_on: bool = false        # the node currently carries a flat material
var _tone_base: Material = null   # the material to give back
var _tone_key: int = -1
var _force_on: bool = false       # impact frames: Fx holds every body in one tone
var _force_col: Color = Pal.LIGHT
var _sq_vel: Vector2 = Vector2.ZERO
var _sq_seen: Vector2 = Vector2.ONE
var _reel: float = 0.0            # lean of the struck body in radians (the node's skew: feet stay put)
var _reel_vel: float = 0.0
var _launched: bool = false
var _kb_throw: float = 0.0        # > 0: a throw of this many px was ordered and has not left yet
var _kb_skid: bool = false        # a long slide is running: dust where it ends
var _kb_hop: bool = false         # the knock took its feet off the floor: it comes down hard, with dust
var _grav_k: float = 1.0          # gravity scale of the current hop (a knock's little hop is snappy)
var overkill: float = 0.0         # set by the killing blow: how far past zero it went, in max-HP units (0..2)

static var _flat_cache: Dictionary = {}
static var _flat_shader: Shader = null

## Used only if Ink's own shader text cannot be reused (see flat_mat): the same edge decoding.
const FLAT_FALLBACK := "
void fragment() {
	float glow = step(16.0, UV.x);
	vec2 uv = UV - vec2(8.0 + 16.0 * glow);
	float d = length(uv);
	vec2 n = d > 1e-4 ? uv / d : vec2(0.0, 1.0);
	float g = length(vec2(dot(dFdx(UV), n), dot(dFdy(UV), n)));
	float aa = clamp(0.5 + (1.0 - d) / max(g, 1e-6), 0.0, 1.0);
	float soft = clamp(1.0 - d, 0.0, 1.0);
	COLOR.a *= mix(1.0, mix(aa, soft * soft, glow), step(3.0, UV.x));
}"


## Centre of the body in world space (for sparks, numbers, homing).
func chest() -> Vector2:
	return position + Vector2(0.0, -(body_h * 0.55) - z)


func airborne() -> bool:
	return z > 0.5


## Knock the body back so it SLIDES `dist` px in direction `dir`, optionally popping it up to
## an apex of `launch_h` px. The slide starts at full speed and brakes hard.
func knockback(dir: Vector2, dist: float, launch_h: float = 0.0) -> void:
	if dist > 0.0 and dir.length_squared() > 0.0001:
		push = dir.normalized() * sqrt(2.0 * KNOCK_DECEL * dist)
		if dist >= KNOCK_THROW_MIN:
			if _kb_throw <= 0.0 and G.fx != null:
				G.fx.wake(self)
			_kb_throw = maxf(_kb_throw, dist)
	if launch_h > 0.0:
		# the little hop that comes with a slide is SNAPPY (three times the gravity): the body is
		# back on its feet as the slide ends, it never hangs in the air after it has stopped
		var hop := launch_h <= KNOCK_HOP_MAX and dist > 0.0 and z <= 0.5
		_grav_k = KNOCK_HOP_GRAV if hop else 1.0
		_kb_hop = hop and dist >= KNOCK_THROW_MIN
		vz = maxf(vz, sqrt(2.0 * Cfg.GRAVITY * _grav_k * launch_h))
		z = maxf(z, 0.6)
		_launched = true


func add_slow(mul: float, dur: float) -> void:
	slow_mul = minf(mul, slow_mul if G.t < slow_until else 1.0)
	slow_until = maxf(slow_until, G.t + dur)


func speed_mul() -> float:
	return slow_mul if G.t < slow_until else 1.0


## Set the squash; the body springs back to ONE by itself (with a little overshoot).
func pop_squash(x: float, y: float) -> void:
	pop_frame = G.frame
	squash = Vector2(x, y)
	_sq_vel = Vector2.ZERO
	_sq_seen = squash
	# shown on THIS frame: a blow can land after the body's own tick (a shot, a blast, a timer), and
	# a body is not always drawn again by its tick (Enemy: THE DRAW BUDGET)
	queue_redraw()


## Squash the body ALONG a hit: a sideways hit flattens it sideways (thin and tall), a hit up or
## down the court flattens it vertically (short and wide). `amount` 0..0.4.
func hit_squash(dir: Vector2, amount: float) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var side := absf(d.x) >= absf(d.y) * 0.8
	if side:
		pop_squash(1.0 - amount, 1.0 + amount * 0.4)
	else:
		pop_squash(1.0 + amount * 0.5, 1.0 - amount)


## Lean the body back from its feet, away from a blow going `dir` (`amount` = radians for a blow
## straight from the side). A blow up or down the court cannot lean a side-view figure over, so it
## only rocks it a little, to the side it was already going. The lean is set at once — it is the
## pose a hit-stop holds — and tick_body swings it back with one overshoot.
## It is the node's `skew`, not its rotation: the feet stay flat on the floor and whatever the node
## draws above the body (a health bar, a name) slides along with the head but stays level.
func hit_reel(dir: Vector2, amount: float) -> void:
	if amount <= 0.0:
		return
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2(float(-facing), 0.0)
	var side := d.x
	if absf(side) < 0.3:
		var way := signf(_reel) if absf(_reel) > 0.02 else (signf(side) if absf(side) > 0.05 else float(-facing))
		side = 0.3 * way
	_reel = clampf(_reel * 0.4 + amount * clampf(side * 1.3, -1.0, 1.0), -REEL_MAX, REEL_MAX)
	_reel_vel = 0.0
	skew = _reel


## Stand the body straight at once (a body that dies is handed to Fx, which tumbles it).
func reel_clear() -> void:
	_reel = 0.0
	_reel_vel = 0.0
	skew = 0.0


## It stands: nothing of the last blow or hop is left on it (a run begins, or is taken up again).
func body_clear() -> void:
	reel_clear()
	vz = 0.0
	jitter = 0.0
	flash = 0.0
	squash = Vector2.ONE
	_launched = false
	_kb_throw = 0.0
	_kb_skid = false
	_kb_hop = false
	_grav_k = 1.0
	if _blink_on:
		_blink_on = false
		_tone_refresh()


func _tick_reel(dt: float) -> void:
	if _reel == 0.0 and _reel_vel == 0.0:
		return
	if _reel_vel == 0.0 and push.length_squared() > REEL_CARRY * REEL_CARRY:
		return                    # thrown: it travels in the pose the blow gave it
	# A step longer than 0.02 s (a 30 fps frame) is taken in equal parts, so the spring keeps its pace
	# in seconds at any frame rate (it used to run at 60 % of it there: the step was cut to 0.02 s).
	# At 60 fps this is the one step it always was.
	var parts := 1 if dt <= 0.02 else ceili(dt / 0.02)
	var h := dt / float(parts)
	for i in parts:
		_reel_vel += (-REEL_K * _reel - REEL_C * _reel_vel) * h
		_reel += _reel_vel * h
	if absf(_reel) < 0.004 and absf(_reel_vel) < 0.08:
		_reel = 0.0
		_reel_vel = 0.0
	skew = _reel


# --- the blink -----------------------------------------------------------------------------------------

## Hard two-tone blink of the whole body: every pixel this node draws turns flat `first` on the
## frame of the hit (and for `t_first` seconds more), then flat `second` for `t_second`, then back
## to normal. No fade. In a hit-stop the first tone still runs on real time and the second one is
## HELD until the world moves again — so a frozen victim reads as one bold silhouette.
func hit_blink(first: Color = Pal.LIGHT, second: Color = Pal.DARK, t_first: float = 0.0, t_second: float = 0.034) -> void:
	_blink_on = true
	_blink_frame = G.frame
	_blink_t = t_first + t_second + 0.0005
	_blink_col = first
	_blink_b = t_second
	_blink_col_b = second
	_tone_refresh()
	queue_redraw()                # the struck pose with it, whatever the draw budget had decided this frame


## World calls this instead of tick_body on frozen frames (real time).
func blink_step(rdt: float) -> void:
	if _blink_on and _blink_t > _blink_b and G.frame != _blink_frame:
		_blink_t = maxf(_blink_t - rdt, _blink_b)
		if _blink_t <= _blink_b and _blink_col != _blink_col_b:
			_blink_col = _blink_col_b
			_tone_refresh()


## True while the hit blink shows its FIRST tone (the frame or two right after a hit).
func struck() -> bool:
	return _blink_on and _blink_t > _blink_b


## True on the very frame a blow landed.
func just_struck() -> bool:
	return _blink_on and _blink_frame == G.frame


## Hold the whole body in one flat tone until tone_clear() (a corpse in flight).
func tone_hold(col: Color) -> void:
	_hold_on = true
	_hold_col = col
	_tone_refresh()


func tone_clear() -> void:
	_hold_on = false
	_tone_refresh()


## Fx only: impact frames paint every body in one tone, above any blink.
func tone_force(on: bool, col: Color = Pal.LIGHT) -> void:
	_force_on = on
	_force_col = col
	_tone_refresh()


## True while the body is drawn in one flat tone (blink, hold or impact frame).
func toned() -> bool:
	return _tone_on


func _tone_refresh() -> void:
	if not (_force_on or _hold_on or _blink_on):
		if _tone_on:
			_tone_on = false
			_tone_key = -1
			material = _tone_base
			_tone_base = null
		return
	# an impact frame paints over everything; the first tone of a fresh hit shows even on a body
	# that is being held (a kill: one white frame, then the dark corpse flies)
	var col := _blink_col
	if _force_on:
		col = _force_col
	elif _hold_on and not struck():
		col = _hold_col
	var key := col.to_rgba32()
	if _tone_on and key == _tone_key:
		return
	if not _tone_on:
		_tone_base = material
		_tone_on = true
	_tone_key = key
	material = flat_mat(col)


## The shared material's twin that paints everything in ONE flat colour (same antialiased edges,
## alpha untouched). One material per colour, cached. It is built from Ink's own shader text, so the
## two can never drift apart; any node that draws with Ink can carry it for a few frames.
static func flat_mat(col: Color) -> ShaderMaterial:
	var key := col.to_rgba32()
	if _flat_cache.has(key):
		return _flat_cache[key]
	if _flat_shader == null:
		var body: String = FLAT_FALLBACK
		var ink_script: Script = Ink
		var consts: Dictionary = ink_script.get_script_constant_map()
		if consts.has("SHADER_BODY") and consts["SHADER_BODY"] is String:
			body = consts["SHADER_BODY"]
		var cut := body.rfind("}")
		if cut > 0:
			# everything goes to the one tone — except strong reds (danger marks, eyes, the HP bar's
			# fill): red is information and stays readable through the blink
			body = body.substr(0, cut) + "\tCOLOR.rgb = mix(tone.rgb, COLOR.rgb, step(0.55, COLOR.r - max(COLOR.g, COLOR.b)) * keep);\n}"
		_flat_shader = Shader.new()
		_flat_shader.code = "shader_type canvas_item;\nuniform vec4 tone : source_color = vec4(1.0);\nuniform float keep = 1.0;\n" + body
	var m := ShaderMaterial.new()
	m.shader = _flat_shader
	m.set_shader_parameter(&"tone", col)
	Brush.join(m)
	# a red tone (the hero's hurt blink) paints everything, reds included
	m.set_shader_parameter(&"keep", 0.0 if col.r - maxf(col.g, col.b) >= 0.55 else 1.0)
	_flat_cache[key] = m
	return m


# --- body physics --------------------------------------------------------------------------------------

## Shared body physics: knockback slide, launch arc, blink / squash recovery, arena clamp.
func tick_body(dt: float) -> void:
	if push != Vector2.ZERO:
		if _kb_throw > 0.0:
			# the first frame it moves: the squash it was held in snaps over into a stretch along
			# its path (the smear), and the squash spring brings it back with its one overshoot
			var a := clampf(_kb_throw / 190.0, 0.14, 0.4)
			if absf(push.x) >= absf(push.y) * 0.8:
				pop_squash(1.0 + a, 1.0 - a * 0.42)
			else:
				pop_squash(1.0 - a * 0.42, 1.0 + a)
			_kb_skid = _kb_throw >= KNOCK_SKID_MIN
			_kb_throw = 0.0
		position += push * dt
		var sp := push.length()
		var ns := maxf(0.0, sp - KNOCK_DECEL * dt)
		push = push * (ns / sp) if sp > 0.001 and ns > 0.0 else Vector2.ZERO
		if push == Vector2.ZERO and _kb_skid:
			_kb_skid = false
			if z <= 0.5 and not dead and G.fx != null:
				_floor_dust(4, 110.0)
	if z > 0.0 or vz > 0.0:
		var fall := vz
		vz -= Cfg.GRAVITY * _grav_k * dt
		z += vz * dt
		if z <= 0.0:
			z = 0.0
			vz = 0.0
			_grav_k = 1.0
			if _launched:
				_launched = false
				var hard := clampf(-fall / 700.0, 0.0, 1.0)
				if _kb_hop:
					# knocked off its feet: it comes down flat and wide, and the floor answers
					_kb_hop = false
					_kb_skid = false
					hard = maxf(hard, 0.75)
					if not dead and G.fx != null:
						_floor_dust(4, 110.0)
				elif hard > 0.45 and G.fx != null:
					_floor_dust(2, 70.0)
				pop_squash(1.0 + 0.3 * hard, 1.0 - 0.28 * hard)
			on_land()
	if flash > 0.0:
		flash -= dt
	if _blink_on and G.frame != _blink_frame:
		_blink_t -= dt
		if _blink_t <= 0.0:
			_blink_on = false
			_tone_refresh()
		elif _blink_t <= _blink_b and _blink_col != _blink_col_b:
			_blink_col = _blink_col_b
			_tone_refresh()
	if jitter > 0.0:
		jitter -= dt
	if stun_t > 0.0:
		stun_t -= dt
	_tick_squash(dt)
	_tick_reel(dt)
	position = Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)


## The squash springs back to ONE with one overshoot. Anything that writes `squash` itself (an
## enemy's own wind-up, pop_squash) simply restarts the spring from that value.
func _tick_squash(dt: float) -> void:
	if squash != _sq_seen:
		_sq_vel = Vector2.ZERO
	var d := squash - Vector2.ONE
	if d.length_squared() < 0.00001 and _sq_vel.length_squared() < 0.0001:
		squash = Vector2.ONE
		_sq_vel = Vector2.ZERO
	else:
		# in equal parts of at most 0.02 s (see _tick_reel): one step at 60 fps, two at 30
		var parts := 1 if dt <= 0.02 else ceili(dt / 0.02)
		var h := dt / float(parts)
		for i in parts:
			_sq_vel += (d * -SQUASH_K - _sq_vel * SQUASH_C) * h
			squash += _sq_vel * h
			squash = Vector2(clampf(squash.x, 0.4, 1.8), clampf(squash.y, 0.4, 1.8))
			d = squash - Vector2.ONE
	_sq_seen = squash


func on_land() -> void:
	pass


## What it kicks up when it skids to a stop or comes down.
func _floor_dust(n: int, speed: float) -> void:
	G.fx.dust(position, n, speed)


## Kept for old content scripts: additive light is no longer drawn (the look has no glow).
func draw_glow(_ci: CanvasItem) -> void:
	pass
