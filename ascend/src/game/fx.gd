class_name Fx
extends Node2D
## All visual effects: pooled ink particles, slash crescents, rings, bolts, decals, damage numbers,
## afterimages, and the screen-level feel (shake, zoom punch, flash, invert "impact frames",
## speed lines, hurt vignette, letterbox). Solid ink shapes that SHRINK rather than fade.
##
## Positions are world space. Effects on the "top" layer draw above every actor; decals and
## telegraphs draw on the ground layer below them. `tick(dt, rdt)`: dt is the effect clock
## (slowed during hitstop), rdt is real time (screen feel).

const MAX_PARTS := 340
const MAX_SHAPES := 90
const MAX_DECALS := 36
const MAX_TEXTS := 28
const MAX_GHOSTS := 16

enum { P_SPARK, P_DOT, P_SHARD, P_PUFF }

class Part:
	var kind: int
	var pos: Vector2
	var vel: Vector2
	var life: float
	var max_life: float
	var size: float
	var col: Color
	var drag: float
	var grav: float
	var rot: float
	var spin: float
	var glow: float = 0.0        # > 0: also drawn on the additive layer, radius = size × glow


enum { L_GROUND, L_GROUND_GLOW, L_TOP, L_GLOW, L_TEXT }

class Layer extends Node2D:
	var fx: Fx
	var kind: int = L_TOP
	func _draw() -> void:
		fx._draw_layer(self, kind)


class Screen extends Control:
	var fx: Fx
	func _draw() -> void:
		fx._draw_screen(self)


var world: World
var shake_offset: Vector2 = Vector2.ZERO
var shake_rot: float = 0.0
var zoom: float = 1.0
var base_zoom: float = 1.0

var _parts: Array[Part] = []
var _shapes: Array[Dictionary] = []
var _decals: Array[Dictionary] = []
var _texts: Array[Dictionary] = []
var _ghosts: Array[Dictionary] = []
var _ground: Layer
var _ground_glow: Layer
var _top: Layer
var _glow: Layer
var _text: Layer
var _screen_layer: CanvasLayer
var _screen: Screen
var _invert: ColorRect
var _trauma: float = 0.0
var _noise_t: float = 0.0
var _noise_a: Vector3 = Vector3.ZERO
var _noise_b: Vector3 = Vector3.ZERO
var _punch: float = 0.0
var _flash_col: Color = Ink.PAPER
var _flash_a: float = 0.0
var _flash_dur: float = 0.1
var _flash_t: float = 0.0
var _invert_frames: int = 0
var _invert_last: float = -9.0
var _vig: float = 0.0
var _vig_decay: float = 2.0
var _speed_t: float = 0.0
var _speed_dur: float = 0.2
var _letterbox: float = 0.0
var _letterbox_on: bool = false
var _dim: float = 0.0
var _dim_target: float = 0.0
var _seed: int = 1

const INVERT_SHADER := "shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	COLOR = vec4(vec3(1.0) - c, 1.0);
}"


func _ready() -> void:
	_ground = _layer(L_GROUND, -5, Ink.mat())
	_ground_glow = _layer(L_GROUND_GLOW, -4, Ink.add_mat())
	_screen_layer = CanvasLayer.new()
	_screen_layer.layer = 5
	add_child(_screen_layer)
	_invert = ColorRect.new()
	_invert.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_invert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = INVERT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_invert.material = mat
	_invert.visible = false
	_screen_layer.add_child(_invert)
	_screen = Screen.new()
	_screen.fx = self
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.material = Ink.mat()
	_screen_layer.add_child(_screen)


## Layer order (z): ground -5 (floor, decals, telegraphs) < ground glow -4 (ADDITIVE light on the
## floor, under every actor) < actors 0 (y-sorted) < top 60 (slashes, particles, afterimages)
## < glow 61 (ADDITIVE: all light, incl. Actor.draw_glow) < text 62 (damage numbers, never washed out).
func attach_top(_w: World) -> void:
	_top = _layer(L_TOP, 60, Ink.mat())
	_glow = _layer(L_GLOW, 61, Ink.add_mat())
	_text = _layer(L_TEXT, 62, Ink.mat())


func _layer(kind: int, z: int, mat: Material) -> Layer:
	var l := Layer.new()
	l.fx = self
	l.kind = kind
	l.z_index = z
	l.material = mat
	add_child(l)
	return l


func clear() -> void:
	_parts.clear()
	_shapes.clear()
	_decals.clear()
	_texts.clear()
	_ghosts.clear()


# --- particles --------------------------------------------------------------------------------------------

func _part(kind: int, pos: Vector2, vel: Vector2, life: float, size: float, col: Color, drag: float = 3.0, grav: float = 0.0) -> Part:
	var p: Part
	if _parts.size() >= MAX_PARTS:
		p = _parts[0]
		_parts.remove_at(0)
	else:
		p = Part.new()
	p.kind = kind
	p.pos = pos
	p.vel = vel
	p.life = life
	p.max_life = life
	p.size = size
	p.col = col
	p.drag = drag
	p.grav = grav
	p.glow = 0.0
	p.rot = G.rng_fx.randf() * TAU
	p.spin = G.rng_fx.randf_range(-14.0, 14.0)
	_parts.append(p)
	return p


## Ink streaks flying out in a cone around `dir` (hit sparks).
func sparks(pos: Vector2, dir: Vector2, n: int, col: Color = Ink.INK, speed: float = 420.0, spread: float = 0.6, life: float = 0.2, width: float = 3.0) -> void:
	var base := dir.angle() if dir.length_squared() > 0.001 else 0.0
	var full := dir.length_squared() <= 0.001
	var r := G.rng_fx
	for i in n:
		var ang := r.randf() * TAU if full else base + r.randf_range(-spread, spread)
		var sp := speed * r.randf_range(0.5, 1.25)
		_part(P_SPARK, pos, Mx.dir(ang) * sp, life * r.randf_range(0.7, 1.2), width, col, 5.0)


## Round ink drops in every direction.
func ink_burst(pos: Vector2, n: int, col: Color = Ink.INK, speed: float = 260.0, size: float = 5.0, life: float = 0.4) -> void:
	var r := G.rng_fx
	for i in n:
		_part(P_DOT, pos, Mx.dir(r.randf() * TAU) * speed * r.randf_range(0.3, 1.0), life * r.randf_range(0.6, 1.1), size * r.randf_range(0.5, 1.2), col, 4.0, 500.0)


## Angular fragments (deaths, breaks).
func shards(pos: Vector2, n: int, col: Color = Ink.INK_SOFT, speed: float = 420.0, size: float = 9.0) -> void:
	var r := G.rng_fx
	for i in n:
		_part(P_SHARD, pos, Mx.dir(r.randf() * TAU) * speed * r.randf_range(0.45, 1.0) + Vector2(0, -120), r.randf_range(0.35, 0.5), size * r.randf_range(0.6, 1.3), col, 2.5, 900.0)


## Soft ground puffs (footfalls, landings, dashes).
func dust(pos: Vector2, n: int = 4, speed: float = 90.0) -> void:
	var r := G.rng_fx
	for i in n:
		_part(P_PUFF, pos + Vector2(r.randf_range(-8, 8), r.randf_range(-3, 3)), Vector2(r.randf_range(-1, 1) * speed, -r.randf() * speed * 0.5), r.randf_range(0.25, 0.4), r.randf_range(4.0, 7.0), Ink.INK_FAINT, 3.0)


# --- shapes ---------------------------------------------------------------------------------------------

func _shape(d: Dictionary) -> Dictionary:
	if _shapes.size() >= MAX_SHAPES:
		_shapes.remove_at(0)
	d["t"] = 0.0
	if not d.has("ground"):
		d["ground"] = false
	_shapes.append(d)
	return d


## A crescent slash. `ang` = centre direction (radians), `arc_deg` = total sweep.
## opts: col, thick (px), life, sweep (+1 clockwise / -1), squash (y scale of the arc, <1 = flatter),
##       follow (Node2D: the crescent moves with it), core (bool: paper highlight inside)
func slash(pos: Vector2, ang: float, r: float, arc_deg: float, opts: Dictionary = {}) -> void:
	var follow: Node2D = opts.get("follow", null)
	_shape({
		"k": &"slash", "pos": pos, "ang": ang, "r": r, "arc": deg_to_rad(arc_deg), "life": float(opts.get("life", 0.14)),
		"col": opts.get("col", Ink.INK), "thick": float(opts.get("thick", 16.0)), "sweep": float(opts.get("sweep", 1.0)),
		"squash": float(opts.get("squash", 1.0)), "follow": follow, "off": (pos - follow.position) if follow != null else Vector2.ZERO,
		"core": opts.get("core", true),
	})


## Expanding ring (shockwaves, casts). squash < 1 lays it on the ground.
func ring(pos: Vector2, r0: float, r1: float, life: float = 0.22, col: Color = Ink.INK, width: float = 6.0, squash: float = 0.5) -> void:
	_shape({"k": &"ring", "pos": pos, "r0": r0, "r1": r1, "life": life, "col": col, "w": width, "squash": squash})


## Tapered streak from a to b (thrusts, dashes through a target).
func thrust(a: Vector2, b: Vector2, width: float = 14.0, col: Color = Ink.INK, life: float = 0.12) -> void:
	_shape({"k": &"thrust", "a": a, "b": b, "life": life, "col": col, "w": width})


## Straight flash line (cut marks, tracers).
func line(a: Vector2, b: Vector2, col: Color = Ink.INK, width: float = 4.0, life: float = 0.12) -> void:
	_shape({"k": &"line", "a": a, "b": b, "life": life, "col": col, "w": width})


## Jagged lightning from a to b.
func bolt(a: Vector2, b: Vector2, col: Color = Ink.INK, width: float = 5.0, life: float = 0.18) -> void:
	_seed += 1
	_shape({"k": &"bolt", "a": a, "b": b, "life": life, "col": col, "w": width, "seed": _seed})


## Spiky impact star.
func star(pos: Vector2, r: float, n: int = 6, col: Color = Ink.INK, life: float = 0.12) -> void:
	_seed += 1
	_shape({"k": &"star", "pos": pos, "r": r, "n": n, "life": life, "col": col, "seed": _seed})


## Hollow ink shockwave: a disc that opens into a thinning ring.
func blast(pos: Vector2, r: float, life: float = 0.3, col: Color = Ink.INK, squash: float = 0.6) -> void:
	_shape({"k": &"blast", "pos": pos, "r": r, "life": life, "col": col, "squash": squash})


## Custom effect: fn(ci: CanvasItem, t01: float) is called every frame for `life` seconds.
func custom(fn: Callable, life: float, on_ground: bool = false) -> void:
	var d := {"k": &"custom", "fn": fn, "life": life, "ground": on_ground}
	if on_ground:
		d["t"] = 0.0
		if _decals.size() >= MAX_DECALS:
			_decals.remove_at(0)
		_decals.append(d)
	else:
		_shape(d)


## Full explosion preset: blast wave, ink drops, embers, smoke, scorch, shake.
func explosion(pos: Vector2, r: float, big: bool = false) -> void:
	blast(pos, r, 0.34 if big else 0.26)
	ring(pos, r * 0.9, r * 1.45, 0.3, Ink.INK, 5.0, 0.6)
	star(pos + Vector2(0, -20), r * 0.9, 8, Ink.INK, 0.12)
	sparks(pos + Vector2(0, -24), Vector2.ZERO, 14 if big else 9, Ink.INK, 620.0, 3.2, 0.32, 3.5)
	sparks(pos + Vector2(0, -24), Vector2.ZERO, 4, Ink.RED, 520.0, 3.2, 0.26, 3.0)
	ink_burst(pos + Vector2(0, -18), 10 if big else 6, Ink.INK, 340.0, 7.0, 0.5)
	var rr := G.rng_fx
	for i in (8 if big else 5):
		_part(P_PUFF, pos + Vector2(rr.randf_range(-r, r) * 0.5, rr.randf_range(-r, r) * 0.3 - 10.0), Vector2(rr.randf_range(-40, 40), -rr.randf_range(30, 90)), rr.randf_range(0.5, 0.8), rr.randf_range(9.0, 16.0), Ink.INK_FAINT, 1.5)
	scorch(pos, r * 0.7)
	crack(pos, r * 0.8, 5)
	shake(0.5 if big else 0.3)


# --- decals (ground) -----------------------------------------------------------------------------------------

func _decal(d: Dictionary) -> void:
	if _decals.size() >= MAX_DECALS:
		_decals.remove_at(0)
	d["t"] = 0.0
	_seed += 1
	d["seed"] = _seed
	_decals.append(d)


func splat(pos: Vector2, r: float = 22.0, col: Color = Ink.INK, life: float = 5.0) -> void:
	_decal({"k": &"splat", "pos": pos, "r": r, "col": col, "life": life})


func crack(pos: Vector2, r: float = 60.0, n: int = 6, life: float = 4.0) -> void:
	_decal({"k": &"crack", "pos": pos, "r": r, "n": n, "life": life, "col": Ink.INK})


func scorch(pos: Vector2, r: float = 50.0, life: float = 4.0) -> void:
	_decal({"k": &"splat", "pos": pos, "r": r, "col": Ink.a(Ink.INK_SOFT, 0.35), "life": life})


# --- text ----------------------------------------------------------------------------------------------

## Damage number. Crits are vermilion, bigger, and end with "!".
func number(pos: Vector2, amount: float, crit: bool = false, col: Color = Ink.INK, size: int = 24) -> void:
	var txt := str(maxi(1, int(round(amount))))
	if crit:
		txt += "!"
		col = Ink.RED
		size = 38
	_text_push(pos + Vector2(G.rng_fx.randf_range(-12, 12), 0), txt, col, size, 0.75 if crit else 0.55, Vector2(G.rng_fx.randf_range(-20, 20), -70))


## Floating label (대폭발!, 처형, 회피 ...).
func text(pos: Vector2, txt: String, col: Color = Ink.INK, size: int = 22, life: float = 0.8) -> void:
	_text_push(pos, txt, col, size, life, Vector2(0, -50))


func _text_push(pos: Vector2, txt: String, col: Color, size: int, life: float, vel: Vector2) -> void:
	if _texts.size() >= MAX_TEXTS:
		_texts.remove_at(0)
	_texts.append({"pos": pos, "txt": txt, "col": col, "size": size, "life": life, "t": 0.0, "vel": vel})


# --- afterimages -------------------------------------------------------------------------------------------

## Ink afterimage of a rig actor (Player, or an Enemy with use_rig) at its current pose.
func ghost(a: Actor, life: float = 0.22, col: Color = Ink.INK, alpha: float = 0.38) -> void:
	var src: Rig.Joints = null
	if a is Player:
		src = (a as Player).j
	elif a is Enemy and (a as Enemy).use_rig:
		src = (a as Enemy).j
	if src == null:
		return
	var jj := Rig.Joints.new()
	jj.copy_from(src)
	if _ghosts.size() >= MAX_GHOSTS:
		_ghosts.remove_at(0)
	_ghosts.append({"j": jj, "pos": a.position, "z": a.z, "facing": a.facing, "t": 0.0, "life": life, "col": col, "a": alpha})


# --- screen feel -------------------------------------------------------------------------------------------

func shake(trauma: float, cap: float = 1.0) -> void:
	if Save.reduce_fx:
		trauma *= 0.4
	_trauma = minf(maxf(_trauma, minf(_trauma + trauma, cap)), 1.0)


func hitstop(sec: float, bypass: bool = false) -> void:
	world.add_hitstop(sec, bypass)


func slowmo(scale: float, real_sec: float) -> void:
	world.add_slowmo(scale, real_sec)


func zoom_punch(amount: float = 0.04) -> void:
	_punch = maxf(_punch, amount)


func flash(col: Color = Ink.PAPER, alpha: float = 0.6, dur: float = 0.1) -> void:
	if Save.reduce_fx:
		return
	_flash_col = col
	_flash_a = alpha
	_flash_dur = dur
	_flash_t = dur


## Manga-style negative frames. Dropped if another one ran within the last 0.5 s.
func impact_frame(frames: int = 3) -> void:
	if Save.reduce_fx or G.rt - _invert_last < 0.5:
		return
	_invert_last = G.rt
	_invert_frames = frames


func vignette(amount: float = 0.35, decay: float = 2.5) -> void:
	_vig = maxf(_vig, amount)
	_vig_decay = decay


func speed_lines(dur: float = 0.22) -> void:
	_speed_t = dur
	_speed_dur = dur


func letterbox(on: bool) -> void:
	_letterbox_on = on


func dim(amount: float) -> void:
	_dim_target = amount


# --- update --------------------------------------------------------------------------------------------

func tick(dt: float, rdt: float) -> void:
	if dt > 0.0:
		_tick_parts(dt)
		_age(_shapes, dt)
		_age(_decals, dt)
		_age(_ghosts, dt)
		for i in range(_texts.size() - 1, -1, -1):
			var t := _texts[i]
			t.t = float(t.t) + dt
			t.pos = (t.pos as Vector2) + (t.vel as Vector2) * dt
			t.vel = (t.vel as Vector2) * maxf(0.0, 1.0 - 3.5 * dt)
			if float(t.t) >= float(t.life):
				_texts.remove_at(i)
	# screen feel runs on real time
	_trauma = maxf(0.0, _trauma - 1.8 * rdt)
	_noise_t += rdt * 30.0
	if _noise_t >= 1.0:
		_noise_t = fmod(_noise_t, 1.0)
		_noise_a = _noise_b
		_noise_b = Vector3(G.rng_fx.randf_range(-1, 1), G.rng_fx.randf_range(-1, 1), G.rng_fx.randf_range(-1, 1))
	var nz := _noise_a.lerp(_noise_b, _noise_t)
	var amp := pow(_trauma, 1.5)
	shake_offset = Vector2(nz.x * 18.0, nz.y * 12.0) * amp
	shake_rot = deg_to_rad(nz.z * 1.0 * amp)
	_punch = _punch * exp(-10.0 * rdt)
	if _punch < 0.0005:
		_punch = 0.0
	zoom = base_zoom * (1.0 + _punch)
	if _flash_t > 0.0:
		_flash_t -= rdt
	_vig = maxf(0.0, _vig - _vig_decay * rdt)
	if _speed_t > 0.0:
		_speed_t -= rdt
	_letterbox = move_toward(_letterbox, 1.0 if _letterbox_on else 0.0, rdt * 5.0)
	_dim = move_toward(_dim, _dim_target, rdt * 3.0)
	_invert.visible = _invert_frames > 0
	if _invert_frames > 0:
		_invert_frames -= 1
	_ground.queue_redraw()
	_ground_glow.queue_redraw()
	if _top != null:
		_top.queue_redraw()
		_glow.queue_redraw()
		_text.queue_redraw()
	_screen.queue_redraw()


func _age(list: Array[Dictionary], dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var d := list[i]
		d.t = float(d.t) + dt
		if float(d.t) >= float(d.life):
			list.remove_at(i)


func _tick_parts(dt: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var p := _parts[i]
		p.life -= dt
		if p.life <= 0.0:
			_parts.remove_at(i)
			continue
		p.vel *= maxf(0.0, 1.0 - p.drag * dt)
		p.vel.y += p.grav * dt
		p.pos += p.vel * dt
		p.rot += p.spin * dt


# --- drawing ---------------------------------------------------------------------------------------------

func _draw_layer(ci: CanvasItem, kind: int) -> void:
	match kind:
		L_GROUND:
			for d in _decals:
				_draw_decal(ci, d)
			world.draw_ground(ci)
		L_GROUND_GLOW:
			world.draw_ground_glow(ci)
			for s in _shapes:
				if s.ground:
					_draw_shape_glow(ci, s)
		L_TOP:
			_draw_top(ci)
		L_GLOW:
			_draw_glow(ci)
		L_TEXT:
			_draw_texts(ci)


## Everything that ADDS light above the actors: each actor's own glow, then effect glows.
func _draw_glow(ci: CanvasItem) -> void:
	world.draw_actor_glows(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in _shapes:
		if not s.ground:
			_draw_shape_glow(ci, s)
	for p in _parts:
		if p.glow > 0.0:
			var f := p.life / p.max_life
			Ink.glow(ci, p.pos, p.size * p.glow * (0.5 + 0.5 * f), Ink.a(p.col, 0.55 * f))


## Additive counterpart of a shape (see _draw_shape). Filled in by the art pass.
func _draw_shape_glow(_ci: CanvasItem, _s: Dictionary) -> void:
	pass


func _draw_top(ci: CanvasItem) -> void:
	for g in _ghosts:
		var f := 1.0 - float(g.t) / float(g.life)
		ci.draw_set_transform((g.pos as Vector2) + Vector2(0, -float(g.z)), 0.0, Vector2(float(g.facing), 1.0))
		Rig.draw_flat(ci, g.j, Ink.a(g.col, float(g.a) * f))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in _shapes:
		_draw_shape(ci, s)
	for p in _parts:
		var f2 := p.life / p.max_life
		match p.kind:
			P_SPARK:
				var sp := p.vel.length()
				if sp > 1.0:
					var tail := p.vel / sp * clampf(sp * 0.04, 5.0, 46.0) * (0.4 + 0.6 * f2)
					Ink.taper(ci, p.pos - tail, p.pos, 0.6, p.size * (0.35 + 0.65 * f2), p.col)
			P_DOT:
				Ink.disc(ci, p.pos, maxf(0.6, p.size * f2), p.col)
			P_SHARD:
				var s2 := p.size * (0.3 + 0.7 * f2)
				var a := Mx.dir(p.rot) * s2
				var b := Mx.dir(p.rot + 2.3) * s2 * 0.8
				var c := Mx.dir(p.rot + 4.1) * s2 * 0.7
				Ink.tri(ci, p.pos + a, p.pos + b, p.pos + c, p.col)
			P_PUFF:
				Ink.disc(ci, p.pos, p.size * (1.0 + (1.0 - f2) * 1.6), Ink.a(p.col, 0.42 * f2))


func _draw_texts(ci: CanvasItem) -> void:
	var font := G.font_black
	for t in _texts:
		var age := float(t.t)
		var life := float(t.life)
		var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - age / 0.09)
		var shrink := clampf((life - age) / 0.16, 0.0, 1.0)
		var sc := pop * (0.4 + 0.6 * shrink)
		var txt: String = t.txt
		var size: int = t.size
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		ci.draw_set_transform(t.pos, 0.0, Vector2(sc, sc))
		ci.draw_string_outline(font, Vector2(-w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Ink.PAPER)
		ci.draw_string(font, Vector2(-w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, t.col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_shape(ci: CanvasItem, s: Dictionary) -> void:
	var u := clampf(float(s.t) / float(s.life), 0.0, 1.0)
	match s.k:
		&"slash":
			var pos: Vector2 = s.pos
			var follow: Node2D = s.follow
			if follow != null and is_instance_valid(follow):
				pos = follow.position + (s.off as Vector2)
			var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.45))
			var tail := Mx.ease(Mx.E.IN_QUAD, u)
			var arc: float = s.arc
			var sweep: float = s.sweep
			var a0 := float(s.ang) - arc * 0.5 * sweep
			var from := a0 + arc * tail * sweep
			var to := a0 + arc * head * sweep
			var thick := float(s.thick) * (1.0 - u * 0.35)
			Ink.crescent(ci, pos, s.r, from, to, thick, s.col, 0.7, 18, s.squash)
			if s.core and thick > 8.0:
				Ink.crescent(ci, pos, float(s.r) - thick * 0.3, lerpf(from, to, 0.25), lerpf(from, to, 0.95), thick * 0.3, Ink.PAPER, 0.7, 12, s.squash)
		&"ring":
			var e := Mx.ease(Mx.E.OUT_CUBIC, u)
			var r := lerpf(s.r0, s.r1, e)
			var w := maxf(0.8, float(s.w) * (1.0 - u))
			Ink.ring(ci, s.pos, r, w, s.col, s.squash)
		&"thrust":
			var a: Vector2 = s.a
			var b: Vector2 = s.b
			var grow := lerpf(0.4, 1.0, minf(1.0, u / 0.25))
			var tip := a.lerp(b, grow)
			var back := a.lerp(tip, Mx.ease(Mx.E.IN_QUAD, u))
			var mid := back.lerp(tip, 0.7)
			var w2 := float(s.w) * (1.0 - u * 0.8)
			Ink.taper(ci, back, mid, 0.6, w2, s.col)
			Ink.taper(ci, mid, tip, w2, 0.6, s.col)
		&"line":
			var w3 := maxf(0.6, float(s.w) * (1.0 - u))
			var a2: Vector2 = s.a
			var b2: Vector2 = s.b
			var mid2 := a2.lerp(b2, 0.5)
			Ink.taper(ci, a2, mid2, 0.6, w3, s.col)
			Ink.taper(ci, mid2, b2, w3, 0.6, s.col)
		&"bolt":
			var a3: Vector2 = s.a
			var b3: Vector2 = s.b
			var n := maxi(3, int(a3.distance_to(b3) / 36.0))
			var nrm := (b3 - a3).normalized().orthogonal()
			var sd := int(s.seed) * 7919 + int(float(s.t) * 30.0) * 31
			var w4 := maxf(1.0, float(s.w) * (1.0 - u))
			var prev := a3
			for i in range(1, n + 1):
				var q := b3
				if i < n:
					sd = (sd * 1103515245 + 12345) & 0x7fffffff
					q = a3.lerp(b3, float(i) / n) + nrm * (float(sd % 200) / 100.0 - 1.0) * 16.0
				Ink.stroke(ci, prev, q, w4, s.col)
				prev = q
		&"star":
			var sd2 := int(s.seed) * 104729
			var n2: int = s.n
			var rr := float(s.r) * (0.5 + 0.5 * Mx.ease(Mx.E.OUT_CUBIC, u))
			for i in n2:
				sd2 = (sd2 * 1103515245 + 12345) & 0x7fffffff
				var ang := TAU * float(i) / n2 + float(sd2 % 60) / 100.0
				sd2 = (sd2 * 1103515245 + 12345) & 0x7fffffff
				var len := rr * (0.6 + float(sd2 % 50) / 100.0)
				var d := Mx.dir(ang)
				Ink.taper(ci, (s.pos as Vector2) + d * len * 0.25 * u, (s.pos as Vector2) + d * len, 7.0 * (1.0 - u), 0.5, s.col)
		&"blast":
			var outer := float(s.r) * Mx.ease(Mx.E.OUT_QUINT, minf(1.0, u * 1.6))
			var inner := outer * pow(u, 0.55)
			var sq: float = s.squash
			Ink.ellipse(ci, s.pos, outer, outer * sq, s.col)
			if inner > 1.0:
				Ink.ellipse(ci, s.pos, inner, inner * sq, Ink.PAPER)
		&"custom":
			var fn: Callable = s.fn
			if fn.is_valid():
				fn.call(ci, u)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_decal(ci: CanvasItem, d: Dictionary) -> void:
	var life := float(d.life)
	var age := float(d.t)
	var grow := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, age / 0.12))
	var out := clampf((life - age) / 0.8, 0.0, 1.0)
	match d.k:
		&"splat":
			Ink.blot(ci, d.pos, float(d.r) * grow * (0.3 + 0.7 * out), d.col, d.seed)
		&"crack":
			var sd := int(d.seed) * 7919
			var n: int = d.n
			for i in n:
				sd = (sd * 1103515245 + 12345) & 0x7fffffff
				var ang := TAU * float(i) / n + float(sd % 80) / 100.0
				sd = (sd * 1103515245 + 12345) & 0x7fffffff
				var len := float(d.r) * (0.55 + float(sd % 45) / 100.0) * grow
				var dir := Vector2(cos(ang), sin(ang) * 0.5)
				var mid := (d.pos as Vector2) + dir * len * 0.5 + dir.orthogonal() * (float(sd % 14) - 7.0)
				var w := 4.0 * out
				if w > 0.3:
					Ink.taper(ci, d.pos, mid, w, w * 0.6, d.col)
					Ink.taper(ci, mid, (d.pos as Vector2) + dir * len, w * 0.6, 0.4, d.col)
		&"custom":
			var fn: Callable = d.fn
			if fn.is_valid():
				fn.call(ci, clampf(age / life, 0.0, 1.0))
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_screen(ci: Control) -> void:
	var sz := ci.size
	if _dim > 0.01:
		ci.draw_rect(Rect2(Vector2.ZERO, sz), Ink.a(Ink.INK, _dim))
	if _speed_t > 0.0:
		var f := _speed_t / _speed_dur
		var c := sz * 0.5
		var sd := int(G.rt * 30.0) * 7919 + 13
		for i in 26:
			sd = (sd * 1103515245 + 12345) & 0x7fffffff
			var ang := TAU * float(i) / 26.0 + float(sd % 20) / 100.0
			sd = (sd * 1103515245 + 12345) & 0x7fffffff
			var d := Mx.dir(ang)
			var far := c + d * sz.length() * 0.6
			var near := c + d * sz.length() * (0.30 + float(sd % 16) / 100.0)
			Ink.taper(ci, far, near, 16.0 * f, 0.5, Ink.INK)
	if _vig > 0.01:
		for i in 4:
			var inset := 18.0 * i
			var a := _vig * (1.0 - i * 0.24)
			var th := 18.0
			var col := Ink.a(Ink.RED, a)
			ci.draw_rect(Rect2(inset, inset, sz.x - inset * 2.0, th), col)
			ci.draw_rect(Rect2(inset, sz.y - inset - th, sz.x - inset * 2.0, th), col)
			ci.draw_rect(Rect2(inset, inset + th, th, sz.y - inset * 2.0 - th * 2.0), col)
			ci.draw_rect(Rect2(sz.x - inset - th, inset + th, th, sz.y - inset * 2.0 - th * 2.0), col)
	if _flash_t > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, sz), Ink.a(_flash_col, _flash_a * clampf(_flash_t / _flash_dur, 0.0, 1.0)))
	if _letterbox > 0.01:
		var h := sz.y * 0.11 * Mx.ease(Mx.E.OUT_CUBIC, _letterbox)
		ci.draw_rect(Rect2(0, 0, sz.x, h), Ink.INK)
		ci.draw_rect(Rect2(0, sz.y - h, sz.x, h), Ink.INK)
