class_name Fx
extends Node2D
## The effect kit. Every swing, hit, burst and kill in the game is drawn here in ONE cartoon
## language: big FLAT shapes in ink, white and one accent that exist for a few frames and are gone.
## Nothing fades, nothing glows, nothing stays on the floor, and NOTHING THINS TO A HAIRLINE: a shape
## is born bold, is held, and then breaks up, runs out or shrinks at full weight.
##
## It is ANIMATED like a drawn hit, not tweened: a shape is born a size too big (the smear), snaps
## to its size, is held, and leaves along the blow. A hit-stop holds the BODIES, never the effect:
## the burst keeps opening at full speed while the world stands still, and everything a hit draws
## lets go the moment the world moves again. Rings are brush strokes, fragments are splinters,
## dust is a crown of short strokes — there is no ruled circle, rectangle or dot in here.
##
## ---- What a job / enemy author calls ------------------------------------------------------------------
##   swing arc      slash(pos, ang, r, arc_deg, opts)      tapered crescent: crisp head, thinning tail
##                  ribbon(pts, width, col, life)           the same smear along any path (chains, whips)
##   impact         impact(pos, dir, power, col, col2)      starburst + speed lines (+ flank strokes when heavy)
##                  spark(pos, dir, r, col, col2)           the small hit spark: dark star, white heart, on top
##                  backing(pos, dir, r, col)               the solid shape behind the 2nd, 3rd ... body of one strike
##                  cut(pos, dir, length, col, width)       a blade's cut mark through a body
##                  wake(actor, col)                        speed lines behind a body that was thrown
##                  (hits that go through World.strike_* get these by themselves — see Feel)
##   finisher       impact_frame(frames, at, dir)           1–3 graphic frames: black court, white art
##                  kick(dir, px) / zoom_punch(amount)      directional camera kick / zoom punch
##   projectile     trail(a, b, col, width, life)           tapered streak behind a moving thing
##                  thrust(a, b, width, col, life) / line(a, b, col, width, life) / bolt(a, b, ...)
##   area burst     burst(pos, r, col, col2, life)          flat two-tone comic burst that blooms (under the figures)
##                  explosion(pos, r, big, col)             burst + brush strokes + splinters + kick
##                  ring(pos, r0, r1, life, col, width, squash)   two or three brush strokes whipped round the centre
##   buff start     buff(actor, col)                        closing ring, rising lines, a one-tone blink
##   small stuff    sparks / ink_burst / shards / dust / star / number / text / ghost / custom
##
## Positions are world space. Layers: ground (under everything, only World's own ground drawing and
## `custom(..., true)` markers) < under (burst bodies: a blast never hides who it hit) < actors <
## top (arcs, lines, fragments, dust, after-images) < text. `tick(dt, rdt)`: dt is the effect clock
## (it runs at World.STOP_FX of real time during a hit-stop), rdt is real time (camera kick, zoom,
## screen frames, the opening of a burst). Everything is pooled and capped.

const MAX_PARTS := 150
const MAX_SHAPES := 72
const MAX_UNDER := 30
const MAX_GROUND := 20
const MAX_TEXTS := 22
const MAX_GHOSTS := 12
const MAX_CORPSES := 48
const NUM_PER_FRAME := 6           # damage numbers born in one frame (crits get 3 more)
const BURST_PER_FRAME := 7         # full impact / pop drawings born in one frame; the rest go cheap
const WAKE_PER_FRAME := 6          # thrown bodies that get speed lines in one frame
const OPEN_MAX := 0.085            # a burst stands open this long (real s) once the world moves, then lets go

## Camera kick spring (rad/s, damping ratio) and limits in world px.
const CAM_W := 62.0
const CAM_Z := 0.38
const KICK_MAX := 15.0
const KICK_MAX_BIG := 24.0

enum { P_STREAK, P_FRAG }
enum { S_SLASH, S_RING, S_THRUST, S_LINE, S_BOLT, S_STAR, S_CUT, S_LINES, S_RIBBON, S_CLOUD, S_WAKE, S_CUSTOM }
## How a two-tone star plays: M_RAYS a hit (punched out too big, settles, its points fly off),
## M_BLOOM a blast (grows from small through its solid beat and keeps growing, then its points fly
## off), M_SHUT the kill pop (three drawings: too big, full, small — and gone).
enum { M_RAYS, M_BLOOM, M_SHUT }
enum { L_GROUND, L_BACK, L_UNDER, L_TOP, L_TEXT }


class Part:
	var kind: int
	var pos: Vector2
	var vel: Vector2
	var life: float
	var max_life: float
	var size: float
	var len: float
	var col: Color
	var drag: float
	var grav: float
	var rot: float
	var spin: float


class Shape:
	var k: int
	var t: float
	var life: float
	var a: Vector2
	var b: Vector2
	var r: float
	var r2: float
	var w: float
	var ang: float
	var arc: float
	var sweep: float
	var squash: float
	var col: Color
	var col2: Color
	var n: int
	var seed: int
	var two: bool
	var bias: float
	var fat: float
	var hold: bool                # born during a freeze: not drawn and not aged until the world moves
	var rt: float                 # real seconds alive (the effect clock creeps through a freeze)
	var solid: float              # stars: real seconds they stay one solid tone before they open
	var mode: int                 # stars: M_RAYS / M_BLOOM / M_SHUT
	var follow: Node2D
	var off: Vector2
	var fn: Callable
	var pts: PackedVector2Array


class Txt:
	var pos: Vector2
	var vel: Vector2
	var txt: String
	var col: Color
	var out: Color
	var size: int
	var t: float
	var life: float
	var num: bool
	var amount: float
	var crit: bool
	var born: int
	var tilt: float
	var at: Vector2            # where the hit that made it landed (numbers on one spot add up)


class Ghost:
	var j: Rig.Joints
	var pos: Vector2
	var z: float
	var facing: int
	var t: float
	var life: float
	var col: Color
	var weight: float


class Corpse:
	var e: Enemy
	var t: float
	var spin: float               # how fast it keeps turning in flight (rad/s)
	var lie: float                # how far the blow tips it over in its first frames (rad)
	var lift: float               # apex of its flight (px)
	var live: bool


class Layer extends Node2D:
	var fx: Fx
	var kind: int = L_TOP
	func _draw() -> void:
		fx._draw_layer(self, kind)


## Two frames of one dot under the floor, drawn with the flat-tone material: the first hit of a run
## must not be the frame that compiles its shader.
class Warm extends Node2D:
	func _draw() -> void:
		Ink.disc(self, Vector2.ZERO, 2.0, Pal.LIGHT)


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
var _part_pool: Array[Part] = []
var _shapes: Array[Shape] = []
var _under_shapes: Array[Shape] = []
var _ground_shapes: Array[Shape] = []
var _shape_pool: Array[Shape] = []
var _texts: Array[Txt] = []
var _ghosts: Array[Ghost] = []
var _corpses: Array[Corpse] = []
var _ground: Layer
var _back: Layer
var _under: Layer
var _top: Layer
var _text: Layer
var _screen_layer: CanvasLayer
var _screen: Screen
var _seed: int = 1

# camera
var _cam: Vector2 = Vector2.ZERO
var _cam_v: Vector2 = Vector2.ZERO
var _kick_rt: float = -9.0
var _kick_amp: float = 0.0
var _kick_dir: Vector2 = Vector2.DOWN
var _kick_frame: int = -1
var _alt: float = 1.0
var _punch: float = 0.0
# screen
var _flash_col: Color = Pal.LIGHT
var _flash_a: float = 0.0
var _flash_t: float = 0.0
var _edge_t: float = 0.0
var _edge_dur: float = 0.16
var _edge_big: bool = false
var _edge_seed: int = 1
var _speed_t: float = 0.0
var _speed_dur: float = 0.2
# impact frame
var _imp_t: float = 0.0
var _imp_on: bool = false
var _imp_last: float = -9.0
var _imp_at: Vector2 = Vector2.ZERO
var _imp_dir: Vector2 = Vector2.ZERO
var _imp_seed: int = 1
var _imp_n: int = 0                   # frames of the running impact frame drawn so far (each is its own drawing)
var _imp_col: Color = Pal.LIGHT       # colour of its focus lines (Pal.HURT when it is the hero who was hit)
var _imp_auto_at: Vector2 = Vector2.ZERO
var _imp_auto_rt: float = -9.0
var _imp_swapped: Array = []          # [node, material] of non-actor nodes painted for the impact frame
# budgets
var _num_frame: int = -1
var _num_count: int = 0
var _num_crit: int = 0
var _burst_frame: int = -1
var _burst_count: int = 0
var _lines_frame: int = -1         # speed-line sets / impact rings born this frame (a strike that hits
var _lines_count: int = 0          # a crowd draws them for its first victims only)
var _ring_frame: int = -1
var _dust_rt: float = -9.0
var _pop_rt: float = -9.0          # kill pops close together share their extras (see pop())
var _pop_n: int = 0
var _wake_frame: int = -1
var _wake_count: int = 0
var _warm: Node2D = null
var _warm_n: int = 0
var _ghost_last: Actor = null
var _ghost_pos: Vector2 = Vector2.ZERO
var _ghost_rt: float = -9.0

static var _q := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _qc := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
static var _quv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _ready() -> void:
	_ground = _layer(L_GROUND, -5)
	_back = _layer(L_BACK, -2)
	_under = _layer(L_UNDER, -1)
	_screen_layer = CanvasLayer.new()
	_screen_layer.layer = 5
	add_child(_screen_layer)
	_screen = Screen.new()
	_screen.fx = self
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.material = Ink.mat()
	_screen_layer.add_child(_screen)
	_warm = Warm.new()
	_warm.z_index = -6
	_warm.material = Actor.flat_mat(Pal.LIGHT)
	add_child(_warm)
	Actor.flat_mat(Pal.DARK)
	Actor.flat_mat(Pal.HURT)


## Layer order (z): ground -5 (World's ground drawing, ground markers) < back -2 (impact-frame
## backdrop) < under -1 (burst bodies) < actors 0 (y-sorted) < top 60 (arcs, lines, fragments,
## after-images) < text 62 (numbers).
func attach_top(_w: World) -> void:
	_top = _layer(L_TOP, 60)
	_text = _layer(L_TEXT, 62)


func _layer(kind: int, z: int) -> Layer:
	var l := Layer.new()
	l.fx = self
	l.kind = kind
	l.z_index = z
	l.material = Ink.mat()
	add_child(l)
	return l


func clear() -> void:
	for p in _parts:
		_part_pool.append(p)
	_parts.clear()
	_free_shapes(_shapes)
	_free_shapes(_under_shapes)
	_free_shapes(_ground_shapes)
	_texts.clear()
	_ghosts.clear()
	for c in _corpses:
		if is_instance_valid(c.e):
			c.e.rotation = 0.0
	_corpses.clear()
	_imp_t = 0.0
	if _imp_on:
		_imp_end()
	_flash_t = 0.0
	_edge_t = 0.0
	_speed_t = 0.0
	_cam = Vector2.ZERO
	_cam_v = Vector2.ZERO
	_punch = 0.0
	_ghost_last = null


func _free_shapes(list: Array[Shape]) -> void:
	for s in list:
		s.follow = null
		s.fn = Callable()
		_shape_pool.append(s)
	list.clear()


static func _lcg(s: int) -> int:
	return (s * 1103515245 + 12345) & 0x7fffffff


## True when one more full impact / pop drawing may be born this frame (30 enemies dying at once
## get a handful of full drawings and cheap ones for the rest).
func _burst_ok() -> bool:
	if _burst_frame != G.frame:
		_burst_frame = G.frame
		_burst_count = 0
	_burst_count += 1
	return _burst_count <= BURST_PER_FRAME


# --- particles: streaks and line fragments -------------------------------------------------------------------

func _part(kind: int, pos: Vector2, vel: Vector2, life: float, size: float, col: Color, drag: float = 3.0, grav: float = 0.0) -> Part:
	var p: Part
	if _parts.size() >= MAX_PARTS:
		p = _parts[0]
		_parts.remove_at(0)
	elif _part_pool.is_empty():
		p = Part.new()
	else:
		p = _part_pool.pop_back()
	p.kind = kind
	p.pos = pos
	p.vel = vel
	p.life = life
	p.max_life = life
	p.size = size
	p.len = size
	p.col = col
	p.drag = drag
	p.grav = grav
	p.rot = 0.0
	p.spin = 0.0
	_parts.append(p)
	return p


## Straight speed streaks thrown out in a fan around `dir` (ZERO = all round). They are spaced
## evenly across the fan with a little seeded variation — a drawn spray, not a random one — and at
## most 8 are born per call.
func sparks(pos: Vector2, dir: Vector2, n: int, col: Color = Pal.DARK, speed: float = 420.0, spread: float = 0.6, life: float = 0.2, width: float = 3.0) -> void:
	var full := dir.length_squared() <= 0.001 or spread >= 3.0
	var base := 0.0 if dir.length_squared() <= 0.001 else dir.angle()
	var cnt := clampi(int(ceil(n * 0.6)), 1, 8)
	var r := G.rng_fx
	var phase := r.randf()
	for i in cnt:
		var u := (float(i) + 0.5 + (r.randf() - 0.5) * 0.5) / float(cnt)
		var ang := base + (TAU * (u + phase) if full else (u * 2.0 - 1.0) * spread)
		var sp := speed * (0.75 + 0.5 * r.randf()) * 1.25
		_part(P_STREAK, pos, Mx.dir(ang) * sp, minf(life, 0.24) * (0.7 + 0.4 * r.randf()), maxf(width, 3.0) + 1.0, col, 9.0)


## A small crown of short radial ticks (the old ink drops): a cartoon "pop".
func ink_burst(pos: Vector2, n: int, col: Color = Pal.DARK, speed: float = 260.0, size: float = 5.0, life: float = 0.4) -> void:
	var cnt := clampi(int(ceil(n * 0.5)), 3, 6)
	var r := G.rng_fx
	var phase := r.randf() * TAU
	for i in cnt:
		var ang := phase + TAU * float(i) / float(cnt)
		_part(P_STREAK, pos + Mx.dir(ang) * size * 1.6, Mx.dir(ang) * speed * 1.1, minf(life * 0.45, 0.16), clampf(size * 0.7, 2.5, 5.0), col, 10.0)


## Line fragments flung out (breaks, deaths): short thick strokes that tumble and shorten.
func shards(pos: Vector2, n: int, col: Color = Pal.MID, speed: float = 420.0, size: float = 9.0) -> void:
	var cnt := clampi(int(ceil(n * 0.6)), 2, 7)
	var r := G.rng_fx
	var phase := r.randf() * TAU
	for i in cnt:
		var ang := phase + TAU * (float(i) + (r.randf() - 0.5) * 0.6) / float(cnt)
		var p := _part(P_FRAG, pos, Mx.dir(ang) * speed * (0.6 + 0.5 * r.randf()) + Vector2(0.0, -90.0), 0.2 + 0.1 * r.randf(), clampf(size * 0.5, 3.5, 6.0), col, 4.5, 700.0)
		p.len = size * (1.1 + 0.8 * r.randf())
		p.rot = r.randf() * TAU
		p.spin = (12.0 + 10.0 * r.randf()) * (1.0 if i % 2 == 0 else -1.0)


## Dust kicked up off the floor (steps, a dash, a landing, a hard stop): a little crown of short
## strokes that shoot up and out from the spot and run out — the mark a cartoonist puts at the feet,
## never a cloud. Footstep-sized calls are thinned out so a running figure does not leave a trail.
func dust(pos: Vector2, n: int = 4, speed: float = 90.0) -> void:
	var small := n <= 2 and speed <= 70.0
	if small:
		if G.rt - _dust_rt < 0.16:
			return
		_dust_rt = G.rt
	if _shapes.size() > MAX_SHAPES - 20:
		return                    # a full screen: dust is the first thing to go
	var s := _shape(S_CLOUD, 0.085 if small else 0.105, _shapes, MAX_SHAPES)
	s.a = pos + Vector2(0.0, -2.0)
	s.r = (11.0 if small else 15.0) + minf(speed, 200.0) * 0.05
	s.n = 2 if small else (3 if n <= 4 else 4)
	s.w = 4.2 if small else 5.2
	s.col = Pal.DARK


# --- shapes ---------------------------------------------------------------------------------------------

func _shape(k: int, life: float, list: Array[Shape], cap: int) -> Shape:
	var s: Shape
	if list.size() >= cap:
		s = list[0]
		list.remove_at(0)
	elif _shape_pool.is_empty():
		s = Shape.new()
	else:
		s = _shape_pool.pop_back()
	s.k = k
	s.t = 0.0
	s.life = maxf(life, 0.01)
	s.follow = null
	s.off = Vector2.ZERO
	s.fn = Callable()
	s.two = false
	s.squash = 1.0
	s.bias = 0.0
	s.fat = 1.0
	s.hold = false
	s.rt = 0.0
	s.solid = 0.0
	s.mode = M_RAYS
	s.r2 = 0.0
	s.col2 = Pal.LIGHT
	_seed += 1
	s.seed = _seed * 7919
	list.append(s)
	return s


## A swing arc: a solid crescent with a crisp, pointed head and a thinning tail — the smear of a
## weapon's path. `ang` = centre direction (radians), `arc_deg` = total sweep.
## opts: col, thick (px), life, sweep (+1 clockwise / -1), squash (y scale of the arc, <1 = flatter),
##       follow (Node2D: the crescent moves with it), core (bool: a light streak inside the blade)
func slash(pos: Vector2, ang: float, r: float, arc_deg: float, opts: Dictionary = {}) -> void:
	var s := _shape(S_SLASH, float(opts.get("life", 0.14)), _shapes, MAX_SHAPES)
	var follow: Node2D = opts.get("follow", null)
	s.a = pos
	s.ang = ang
	s.r = r
	s.arc = deg_to_rad(arc_deg)
	s.col = opts.get("col", Pal.DARK)
	s.w = float(opts.get("thick", 16.0))
	s.sweep = float(opts.get("sweep", 1.0))
	s.squash = float(opts.get("squash", 1.0))
	s.two = bool(opts.get("core", true))
	s.follow = follow
	s.off = (pos - follow.position) if follow != null else Vector2.ZERO


## The same smear along ANY path (a chain tip, a whip, a thrown blade): pass the recent positions
## oldest first; it is thin at the first point and `width` at the last, and thins out over `life`.
func ribbon(pts: PackedVector2Array, width: float = 14.0, col: Color = Pal.DARK, life: float = 0.1) -> void:
	if pts.size() < 2:
		return
	var s := _shape(S_RIBBON, life, _shapes, MAX_SHAPES)
	s.pts = pts.duplicate()
	s.w = width
	s.col = col


## Thin expanding ring (shockwaves, casts, pops). squash < 1 lays it on the ground; r0 > r1 closes in.
func ring(pos: Vector2, r0: float, r1: float, life: float = 0.22, col: Color = Pal.DARK, width: float = 6.0, squash: float = 0.5) -> void:
	_ring(pos, r0, r1, life, col, width, squash)


func _ring(pos: Vector2, r0: float, r1: float, life: float, col: Color, width: float, squash: float) -> Shape:
	var s := _shape(S_RING, life, _shapes, MAX_SHAPES)
	s.a = pos
	s.r = r0
	s.r2 = r1
	s.col = col
	s.w = width
	s.squash = squash
	s.b = Vector2.ZERO
	return s


## Tapered streak from a to b (thrusts, dashes through a target): fat near the head.
func thrust(a: Vector2, b: Vector2, width: float = 14.0, col: Color = Pal.DARK, life: float = 0.12) -> void:
	var s := _shape(S_THRUST, life, _shapes, MAX_SHAPES)
	s.a = a
	s.b = b
	s.col = col
	s.w = width


## A streak behind something that moves (projectiles): thin at `a` (where it was), `width` at `b`
## (where it is). Call it every few frames with the last and the current position.
func trail(a: Vector2, b: Vector2, col: Color = Pal.DARK, width: float = 6.0, life: float = 0.09) -> void:
	var s := _shape(S_RIBBON, life, _shapes, MAX_SHAPES)
	s.pts = PackedVector2Array([a, a.lerp(b, 0.5), b])
	s.w = width
	s.col = col


## Straight flash line pointed at both ends (cut marks, tracers).
func line(a: Vector2, b: Vector2, col: Color = Pal.DARK, width: float = 4.0, life: float = 0.12) -> void:
	var s := _shape(S_LINE, life, _shapes, MAX_SHAPES)
	s.a = a
	s.b = b
	s.col = col
	s.w = width


## Jagged lightning from a to b: a hard zigzag with a light core, redrawn in a second pose halfway.
func bolt(a: Vector2, b: Vector2, col: Color = Pal.DARK, width: float = 5.0, life: float = 0.18) -> void:
	var s := _shape(S_BOLT, life, _shapes, MAX_SHAPES)
	s.a = a
	s.b = b
	s.col = col
	s.w = width


## A drawn starburst on top of the figures: `n` points, long and short in turn (seeded, so it never
## shimmers). It is born solid, holds for a moment and shrinks to nothing.
func star(pos: Vector2, r: float, n: int = 6, col: Color = Pal.DARK, life: float = 0.12) -> void:
	var s := _shape(S_STAR, life, _shapes, MAX_SHAPES)
	s.a = pos
	s.r = r
	s.n = clampi(n, 5, 14)
	s.col = col
	s.b = Vector2.ZERO
	s.fat = 1.15


## The small hit spark, drawn ON TOP of the figures where a quick blow landed: a dark star with a
## white heart (the heart reads on a dark body, the star on the bare floor), held for a frame or
## two, then its points fly off. `dir` leans it along the hit and throws three short lines.
func spark(pos: Vector2, dir: Vector2 = Vector2.ZERO, r: float = 22.0, col: Color = Pal.DARK, col2: Color = Pal.LIGHT) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	var full := _burst_ok()
	_note_impact(pos)
	var s := _shape(S_STAR, 0.07, _shapes, MAX_SHAPES)
	s.a = pos + d * r * 0.15
	s.r = r
	s.r2 = 4.0
	s.n = 8 if full else 6
	s.col = col
	s.col2 = col2
	s.b = d
	s.bias = 0.4 if d != Vector2.ZERO else 0.0
	s.two = true
	s.fat = 1.1
	if full and d != Vector2.ZERO and _lines_ok():
		var l := _shape(S_LINES, 0.075, _shapes, MAX_SHAPES)
		l.a = pos
		l.b = d
		l.arc = 0.5
		l.r = r * 1.25
		l.n = 3
		l.col = col
		l.w = 4.4


## Flat two-tone comic burst UNDER the figures (area skills, shock waves): a spiky body in `col`
## that is solid for two frames, opens into a bold spiky outline filled with `col2`, and then
## breaks into its points, which fly off. squash < 1 lays it on the ground.
func burst(pos: Vector2, r: float, col: Color = Pal.DARK, col2: Color = Pal.LIGHT, life: float = 0.14, squash: float = 1.0) -> void:
	var s := _shape(S_STAR, life, _under_shapes, MAX_UNDER)
	s.a = pos
	s.r = r
	s.r2 = clampf(r * 0.06, 5.0, 8.0)
	s.n = clampi(10 + 2 * int(r / 70.0), 10, 16)
	s.col = col
	s.col2 = col2
	s.b = Vector2.ZERO
	s.two = true
	s.fat = 1.35
	s.solid = 0.036
	s.squash = squash
	s.mode = M_BLOOM


## True when one more set of speed lines may be born this frame (a strike into a crowd draws them
## for its first victims only).
func _lines_ok() -> bool:
	if _lines_frame != G.frame:
		_lines_frame = G.frame
		_lines_count = 0
	_lines_count += 1
	return _lines_count <= 2


## The old "hollow shockwave": now the flat burst (see burst()).
func blast(pos: Vector2, r: float, life: float = 0.3, col: Color = Pal.DARK, squash: float = 0.6) -> void:
	burst(pos, r, col, Pal.LIGHT, clampf(life * 0.55, 0.1, 0.18), squash)


## Custom effect: fn(ci: CanvasItem, t01: float) is called every frame for `life` seconds.
## on_ground = drawn on the ground layer, under every figure (aim markers, blast radii).
func custom(fn: Callable, life: float, on_ground: bool = false) -> void:
	var s := _shape(S_CUSTOM, life, _ground_shapes if on_ground else _shapes, MAX_GROUND if on_ground else MAX_SHAPES)
	s.fn = fn


## Explosion preset: a flat comic burst under the figures, a broken ground ring, a few line
## fragments and a camera kick. Nothing is left on the floor.
func explosion(pos: Vector2, r: float, big: bool = false, col: Color = Pal.DARK) -> void:
	var full := _burst_ok()
	burst(pos + Vector2(0.0, -r * 0.08), r * 1.04, col, Pal.LIGHT, 0.16 if big else 0.13, 0.82)
	_ring(pos, r * 0.6, r * (1.38 if big else 1.24), 0.12 if big else 0.105, col, 7.0 if big else 5.5, 0.6).hold = true
	if full:
		var rr := G.rng_fx
		# debris: born already spread round the blast, so a freeze holds a drawing and not a clump
		var cnt := 7 if big else 5
		var phase := rr.randf() * TAU
		for i in cnt:
			var ang := phase + TAU * (float(i) + (rr.randf() - 0.5) * 0.6) / float(cnt)
			var dv := Vector2(cos(ang), sin(ang) * 0.82)
			var p := _part(P_FRAG, pos + Vector2(0.0, -r * 0.12) + dv * r * (0.62 + 0.3 * rr.randf()), dv * (420.0 if big else 340.0) * (0.7 + 0.5 * rr.randf()) + Vector2(0.0, -110.0), 0.12 + 0.06 * rr.randf(), 5.5 if big else 5.0, col, 4.5, 720.0)
			p.len = (14.0 if big else 11.0) * (0.9 + 0.8 * rr.randf())
			p.rot = ang + rr.randf_range(-0.7, 0.7)
			p.spin = (11.0 + 9.0 * rr.randf()) * (1.0 if i % 2 == 0 else -1.0)
	_note_impact(pos)
	kick(Vector2.ZERO, 11.0 if big else 6.5, big)


# --- the hit language ------------------------------------------------------------------------------------

## THE impact drawing. A quick blow (power < 0.8) is a small white spark on the body (see spark()).
## From medium up it is a starburst BEHIND the victim, leaning along the hit: solid for a frame
## or two (the body stands white on it), then a bold outline held through the freeze, then its
## points fly off — plus straight speed lines along the hit and, from `power` 2, a broken ring.
##   power  0 light · 1 medium · 2 heavy · 3 crit / kill · 4+ finishers (more points, bigger, a ring)
##   min_r  the burst is at least this big (pass about half the victim's height so it backs the body)
func impact(pos: Vector2, dir: Vector2, power: float = 1.0, col: Color = Pal.DARK, col2: Color = Pal.LIGHT, min_r: float = 0.0) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	var pw := clampf(power, 0.0, 5.0)
	if pw < 0.8:
		spark(pos, d, 27.0 + 11.0 * pw, col, col2)
		return
	var full := _burst_ok()
	var r := maxf(40.0 + 17.0 * pw, min_r)
	_note_impact(pos)
	var s := _shape(S_STAR, 0.085 + 0.01 * pw, _under_shapes, MAX_UNDER)
	s.solid = 0.036 if pw >= 1.6 else 0.02
	s.a = pos + d * r * 0.1
	s.r = r
	s.r2 = clampf(r * 0.075, 4.5, 7.5)
	s.n = clampi(8 + 2 * int(pw * 0.8), 8, 14) if full else 6
	s.col = col
	s.col2 = col2
	s.b = d
	s.bias = 0.38 if d != Vector2.ZERO else 0.0
	s.two = true
	s.fat = 1.15
	if not full:
		return
	var lines := d != Vector2.ZERO and _lines_ok()
	if lines:
		var l := _shape(S_LINES, 0.07 + 0.008 * pw, _shapes, MAX_SHAPES)
		l.a = pos
		l.b = d
		l.arc = 0.62
		l.r = r
		l.n = clampi(3 + int(pw), 3, 6)
		l.col = col
		l.w = 4.4 + 0.8 * pw
	if pw >= 2.0 and _ring_frame != G.frame:
		_ring_frame = G.frame
		var rg := _ring(pos, r * 0.75, r * (1.5 + 0.07 * pw), 0.085 + 0.008 * pw, col, 4.5 + 0.5 * pw, 1.0)
		rg.hold = true
		rg.b = d


## A blade's cut mark: one sharp needle through `pos` along `dir` with a light core.
func cut(pos: Vector2, dir: Vector2, length: float = 70.0, col: Color = Pal.DARK, width: float = 7.0) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var s := _shape(S_CUT, 0.1, _shapes, MAX_SHAPES)
	s.a = pos - d * length * 0.5
	s.b = pos + d * length * 0.5
	s.col = col
	s.w = maxf(width, 5.0)
	s.two = true
	_note_impact(pos)


## The kill POP at `pos` for a body of radius `r`: a chunky white "pow" with a bold outline — a
## size too big for one frame, full size for two, small for one, gone — while short lines are
## thrown out all round and a few splinters of the body fly off and fall. The hit's star flies
## apart, the pop shuts, so the two never read as the same drawing twice; all of it is over in a
## tenth of a second.
## level 0 small / cheap, 1 normal, 2 elite / many at once (bigger, plus brush strokes).
## Several bodies popping together share the extras: the first two get lines and splinters, the
## next few lines only, the rest just the shape.
func pop(pos: Vector2, r: float, col: Color = Pal.DARK, level: int = 1) -> void:
	if G.rt - _pop_rt > 0.1:
		_pop_n = 0
	_pop_rt = G.rt
	_pop_n += 1
	var full := _burst_ok() and level > 0 and _pop_n <= 5
	var rr := maxf(r, 14.0)
	var pr := rr * (1.8 + 0.4 * float(level))
	var s := _shape(S_STAR, 0.066, _shapes, MAX_SHAPES)
	s.a = pos
	s.r = pr
	s.r2 = 5.0 + 1.0 * float(level)
	s.n = (7 + level) if full else 6
	s.col = col
	s.col2 = Pal.LIGHT
	s.b = Vector2.ZERO
	s.two = true
	s.fat = 1.5
	s.mode = M_SHUT
	if not full:
		return
	var l := _shape(S_LINES, 0.07, _shapes, MAX_SHAPES)
	l.a = pos
	l.b = Vector2.RIGHT
	l.arc = PI
	l.r = pr * 0.62
	l.n = 5 + level
	l.col = col
	l.w = 6.0 + 1.0 * float(level)
	if _pop_n > 2:
		return
	if level >= 2:
		_ring(pos, pr * 0.7, pr * 1.5, 0.1, col, 5.0, 1.0)
	var g := G.rng_fx
	var cnt := 3
	var phase := g.randf() * TAU
	for i in cnt:
		var ang := phase + TAU * (float(i) + (g.randf() - 0.5) * 0.5) / float(cnt)
		var p := _part(P_FRAG, pos + Mx.dir(ang) * rr * 1.1, Mx.dir(ang) * (560.0 + 200.0 * g.randf() + 90.0 * float(level)) + Vector2(0.0, -150.0), 0.08 + 0.025 * g.randf(), Rig.LW * 1.15, col, 3.4, 1300.0)
		p.len = rr * (0.9 + 0.5 * g.randf())
		p.rot = ang + g.randf_range(-0.5, 0.5)
		p.spin = (9.0 + 9.0 * g.randf()) * (1.0 if i % 2 == 0 else -1.0)


## A body that just died: a flat silhouette THROWN along the killing blow. The blow tips it over in
## its first two frames, it flies stretched along its own length (a smear), rises fast and hangs,
## and World pops it at the top (Feel.enemy_burst). No two bodies fly alike: how far each tips, how
## it turns and how high it goes are its own. Called by Enemy.die().
func corpse(e: Enemy, dir: Vector2) -> void:
	if _corpses.size() >= MAX_CORPSES:
		return
	var c := Corpse.new()
	var g := G.rng_fx
	c.e = e
	c.t = 0.0
	var sx := dir.x if absf(dir.x) > 0.15 else float(-e.facing) * 0.6
	var side := clampf(absf(dir.x) * 1.4, 0.25, 1.0)      # a blow up or down the court tips it less
	c.lie = signf(sx) * (0.95 + 0.6 * g.randf()) * side
	c.spin = signf(sx) * (1.5 + 4.5 * g.randf())
	c.lift = 20.0 + 26.0 * g.randf() + 16.0 * side
	c.live = false
	_corpses.append(c)


## Speed lines behind a body that was just THROWN (a knock-back, a corpse): three straight strokes
## from where it stood to where it is, that follow it and run out. Born when the blow lands, drawn
## from the moment the body moves (they wait out the freeze). Actor.knockback calls this for every
## hard knock; nothing is drawn for a body that hardly moves.
func wake(a: Actor, col: Color = Pal.DARK) -> void:
	if a == null:
		return
	if _wake_frame != G.frame:
		_wake_frame = G.frame
		_wake_count = 0
	_wake_count += 1
	if _wake_count > WAKE_PER_FRAME:
		return                    # a room-wide blow: the first few bodies carry the lines
	var s := _shape(S_WAKE, 0.1, _shapes, MAX_SHAPES)
	s.follow = a
	s.a = a.position
	s.r = a.body_h * ((a as Enemy).draw_scale if a is Enemy else 1.0)
	s.r2 = a.radius
	s.col = col
	s.w = 5.5
	s.hold = true


## The burst behind the OTHER bodies one strike hits (the first one gets the full impact()): one
## solid shape leaning along the blow, a size too big for a frame, then it shrinks to nothing. No
## outline, no lines, no ring — one swing, one big drawing, however many it hits.
func backing(pos: Vector2, dir: Vector2, r: float, col: Color = Pal.DARK) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	var s := _shape(S_STAR, 0.075, _under_shapes, MAX_UNDER)
	s.a = pos + d * r * 0.1
	s.r = r
	s.n = 8 if _burst_ok() else 6
	s.col = col
	s.b = d
	s.bias = 0.38 if d != Vector2.ZERO else 0.0
	s.fat = 1.15


## A power-up beat on a figure: a ring closes on it, lines rise, the body blinks once in `col`.
func buff(a: Actor, col: Color = Pal.DARK) -> void:
	if a == null:
		return
	var c := a.chest()
	ring(a.position, 64.0, 14.0, 0.14, col, 5.0, 0.5)
	for i in 4:
		var x := (float(i) - 1.5) * 15.0
		var y0 := -8.0 - 12.0 * float(i % 2)
		line(a.position + Vector2(x, y0), a.position + Vector2(x, y0 - 62.0 - 14.0 * float((i + 1) % 2)), col, 4.0, 0.14 + 0.02 * float(i))
	star(c + Vector2(0.0, -a.body_h * 0.2), 30.0, 6, col, 0.1)
	a.hit_blink(col, Pal.LIGHT, 0.034, 0.034)


# --- decals: the look has none ------------------------------------------------------------------------------

## Kept so old content keeps running: nothing is ever left on the floor.
func splat(_pos: Vector2, _r: float = 22.0, _col: Color = Pal.DARK, _life: float = 5.0) -> void:
	pass


func crack(_pos: Vector2, _r: float = 60.0, _n: int = 6, _life: float = 4.0) -> void:
	pass


func scorch(_pos: Vector2, _r: float = 50.0, _life: float = 4.0) -> void:
	pass


# --- text ----------------------------------------------------------------------------------------------

## Damage number: bold, pops in with an overshoot, drifts up and snaps shut. Crits are bigger and
## Pal.CRIT. Hits that land on the same spot within a moment add up into one number, numbers born
## next to young ones fan out sideways, and a frame never gives birth to more than a handful —
## never a wall of numbers.
func number(pos: Vector2, amount: float, crit: bool = false, col: Color = Pal.DARK, size: int = 24) -> void:
	var amt := maxf(1.0, amount)
	# 1) add up with a young number on the same spot
	for i in range(_texts.size() - 1, -1, -1):
		var o := _texts[i]
		if o.num and o.crit == crit and o.col == (Pal.CRIT if crit else col) and o.t < 0.11 and o.at.distance_squared_to(pos) < 900.0:
			o.amount += amt
			o.txt = str(int(round(o.amount)))
			o.size = maxi(o.size, _num_size(o.amount, crit, size))
			o.t = minf(o.t, 0.03)
			o.life = maxf(o.life, o.t + (0.6 if crit else 0.46))
			return
	# 2) a frame only gives birth to so many
	if _num_frame != G.frame:
		_num_frame = G.frame
		_num_count = 0
		_num_crit = 0
	if crit:
		_num_crit += 1
		if _num_crit > 3 and _num_count >= NUM_PER_FRAME:
			return
	else:
		_num_count += 1
		if _num_count > NUM_PER_FRAME:
			return
	# 3) numbers born on top of young ones fan out to the sides instead of piling into one column
	var crowd := 0
	for o in _texts:
		if o.num and o.t < 0.3 and o.at.distance_squared_to(pos) < 3600.0:
			crowd += 1
	var lane := 0.0
	if crowd > 0:
		lane = minf(floorf(float(crowd + 1) * 0.5) * 30.0, 90.0) * (1.0 if crowd % 2 == 1 else -1.0)
	var t := _text_new()
	t.num = true
	t.amount = amt
	t.crit = crit
	t.txt = str(int(round(amt)))
	t.col = Pal.CRIT if crit else col
	t.out = Pal.DARK if crit else Pal.LIGHT
	t.size = _num_size(amt, crit, size)
	t.life = 0.62 if crit else 0.46
	var jx := G.rng_fx.randf_range(-10.0, 10.0)
	t.at = pos
	t.pos = pos + Vector2(jx + lane, -16.0 if crit else 0.0)
	t.vel = Vector2(jx * 2.2 + lane * 0.9, -150.0 if crit else -120.0)
	t.tilt = (-0.1 if jx + lane < 0.0 else 0.1) if crit else 0.0


## Bigger damage reads bigger: growth shows in the numbers themselves.
func _num_size(amount: float, crit: bool, base: int) -> int:
	var k := 0.86 + 0.2 * log(maxf(amount, 1.0)) / log(10.0)
	return int(round(float(base) * clampf(k, 0.9, 1.6) * (1.45 if crit else 1.0)))


## Floating label (대폭발!, 처형, 회피 ...): bold, same pop, no plate behind it.
func text(pos: Vector2, txt: String, col: Color = Pal.DARK, size: int = 22, life: float = 0.8) -> void:
	var t := _text_new()
	t.num = false
	t.crit = false
	t.txt = txt
	t.col = col
	t.out = Pal.LIGHT if col.get_luminance() < 0.6 else Pal.DARK
	t.size = size
	t.life = clampf(life, 0.3, 0.9)
	t.pos = pos
	t.at = pos
	t.vel = Vector2(0.0, -70.0)
	t.tilt = 0.0


func _text_new() -> Txt:
	var t: Txt
	if _texts.size() >= MAX_TEXTS:
		t = _texts[0]
		_texts.remove_at(0)
	else:
		t = Txt.new()
	t.t = 0.0
	t.born = G.frame
	_texts.append(t)
	return t


# --- after-images -------------------------------------------------------------------------------------------

## After-image of a rig actor (Player, or an Enemy with use_rig) at its current pose: a clean
## thin-line copy that holds for a moment, gets thinner and is gone. When the same figure leaves
## after-images in a row while moving fast (a dash, a blink) speed lines join them by themselves.
## `alpha` is read as the line weight (1 = a full-weight copy), not as transparency.
func ghost(a: Actor, life: float = 0.22, col: Color = Pal.DARK, alpha: float = 0.38) -> void:
	var src: Rig.Joints = null
	if a is Player:
		src = (a as Player).j
	elif a is Enemy and (a as Enemy).use_rig:
		src = (a as Enemy).j
	if src == null:
		return
	var g: Ghost
	if _ghosts.size() >= MAX_GHOSTS:
		g = _ghosts[0]
		_ghosts.remove_at(0)
	else:
		g = Ghost.new()
		g.j = Rig.Joints.new()
	g.j.copy_from(src)
	g.pos = a.position
	g.z = a.z
	g.facing = a.facing
	g.t = 0.0
	g.life = clampf(life * 0.3, 0.034, 0.067)
	g.col = Color(col.r, col.g, col.b, 1.0)
	g.weight = clampf(0.5 + alpha * 0.5, 0.62, 0.85)
	_ghosts.append(g)
	if a == _ghost_last and G.rt - _ghost_rt < 0.09:
		var mv := a.position - _ghost_pos
		if mv.length() > 14.0:
			var d := mv.normalized()
			var h := a.body_h
			for i in 2:
				var y := -h * (0.78 if i == 0 else 0.3) - a.z
				var back := _ghost_pos + Vector2(0.0, y) - d * (10.0 + 14.0 * float(i))
				line(back, a.position + Vector2(0.0, y) - d * 12.0, g.col, 5.0, 0.08)
	_ghost_last = a
	_ghost_pos = a.position
	_ghost_rt = G.rt


# --- screen feel -------------------------------------------------------------------------------------------

## DIRECTIONAL camera kick: the view is knocked `px` along `dir` in one frame and springs back
## with one small overshoot. Budgeted: the biggest kick of a frame wins, rapid small kicks shrink,
## the total is capped — fast attackers buzz, they never roll the screen.
func kick(dir: Vector2, px: float, big: bool = false) -> void:
	if px <= 0.05:
		return
	if Save.reduce_fx:
		px *= 0.4
	var d: Vector2
	if dir.length_squared() > 0.0001:
		d = dir.normalized()
	elif G.rt - _kick_rt < 0.07:
		d = _kick_dir
	else:
		_alt = -_alt
		d = Vector2(0.28 * _alt, -1.0).normalized()
	if G.frame == _kick_frame:
		if px <= _kick_amp:
			return
		_cam -= _kick_dir * _kick_amp
	elif px < 6.0:
		px *= clampf((G.rt - _kick_rt) / 0.22, 0.3, 1.0)
	_kick_frame = G.frame
	_kick_amp = px
	_kick_dir = d
	_kick_rt = G.rt
	_cam = (_cam + d * px).limit_length(KICK_MAX_BIG if big else KICK_MAX)


## Old omnidirectional shake, now a kick (along the hit that just landed, if there was one):
## trauma 0.15 ≈ 2 px, 0.4 ≈ 6 px, 0.8 ≈ 15 px, 1.0 ≈ 20 px. `cap` limits it the same way.
func shake(trauma: float, cap: float = 1.0) -> void:
	var tr := clampf(minf(trauma, cap), 0.0, 1.0)
	if tr <= 0.0:
		return
	kick(Vector2.ZERO, 20.0 * pow(tr, 1.25), tr >= 0.75)


func hitstop(sec: float, bypass: bool = false) -> void:
	world.add_hitstop(sec, bypass)


func slowmo(scale: float, real_sec: float) -> void:
	world.add_slowmo(scale, real_sec)


func zoom_punch(amount: float = 0.04) -> void:
	_punch = maxf(_punch, amount)


## Full-screen flat flash: a HARD blink of 1–4 frames (no fade).
func flash(col: Color = Pal.LIGHT, alpha: float = 0.6, dur: float = 0.1) -> void:
	if Save.reduce_fx:
		return
	_flash_col = col
	_flash_a = clampf(alpha, 0.0, 1.0)
	_flash_t = clampf(round(dur * 60.0 * 0.4), 1.0, 4.0) / 60.0


## The hero was hurt: red TEETH bite in from all four edges of the screen on the frame of the
## blow, are held for two frames and pull back out — a jagged comic frame round the whole picture,
## flat red, no tint over the play field. Bigger teeth for a big hit.
func hurt_wash(big: bool = false) -> void:
	_edge_big = big
	_edge_dur = 0.22 if big else 0.16
	_edge_t = _edge_dur
	_seed += 1
	_edge_seed = _seed * 7919


## The hero's own impact frame (a big hit taken): the same graphic frame as impact_frame(), with
## the focus lines in Pal.HURT instead of white.
func hurt_frame(frames: int = 2, at: Vector2 = Vector2.INF, dir: Vector2 = Vector2.ZERO) -> void:
	_imp_start(frames, at, dir, Pal.HURT)


## IMPACT FRAME — 1 to 3 frames where the picture goes graphic: the court turns black, every
## figure and effect turns white, the bodies that were just struck turn black inside their white
## bursts, and focus lines close in on the hit. Every one of its frames is its own drawing: the
## lines are redrawn and stand closer to the hit each time, so even two frames MOVE. Heavy hits, crits on a kill, multi-kills and skill
## finishers get one by themselves (Feel); jobs may call it for their own big moments.
##   at / dir   where the focus lines point (default: the last impact drawn, else the hero)
## Dropped if another one ran within the last 0.45 s (and when effects are reduced).
func impact_frame(frames: int = 3, at: Vector2 = Vector2.INF, dir: Vector2 = Vector2.ZERO) -> void:
	_imp_start(frames, at, dir, Pal.LIGHT)


func _imp_start(frames: int, at: Vector2, dir: Vector2, col: Color) -> void:
	if Save.reduce_fx or G.rt - _imp_last < 0.45 or frames <= 0:
		return
	_imp_last = G.rt
	_imp_col = col
	_imp_n = 0
	_imp_t = float(clampi(frames, 1, 3)) / 60.0 - 0.004
	if at != Vector2.INF:
		_imp_at = at
	elif G.rt - _imp_auto_rt < 0.12:
		_imp_at = _imp_auto_at
	elif world != null and world.player != null:
		_imp_at = world.player.chest()
	_imp_dir = dir
	_seed += 1
	_imp_seed = _seed * 104729


func _note_impact(pos: Vector2) -> void:
	_imp_auto_at = pos
	_imp_auto_rt = G.rt


## Radial speed lines around the screen edge for `dur` seconds (rushes, charges).
func speed_lines(dur: float = 0.22) -> void:
	_speed_t = dur
	_speed_dur = maxf(dur, 0.01)


## Kept so old content keeps running: the look has no vignette, no letterbox bars and no dim haze.
func vignette(_amount: float = 0.35, _decay: float = 2.5) -> void:
	pass


func letterbox(_on: bool) -> void:
	pass


func dim(_amount: float) -> void:
	pass


# --- update --------------------------------------------------------------------------------------------

func tick(dt: float, rdt: float) -> void:
	if _warm != null:
		_warm_n += 1
		if _warm_n > 3:
			_warm.queue_free()
			_warm = null
	if dt > 0.0:
		_tick_parts(dt)
		_age(_shapes, dt, rdt)
		_age(_under_shapes, dt, rdt)
		_age(_ground_shapes, dt, rdt)
		_tick_texts(dt)
		for i in range(_ghosts.size() - 1, -1, -1):
			var g := _ghosts[i]
			g.t += dt
			if g.t >= g.life:
				_ghosts.remove_at(i)
		_tick_corpses(dt, rdt)
	# screen feel runs on real time
	_cam_step(rdt)
	shake_offset = _cam
	shake_rot = 0.0
	_punch *= exp(-13.0 * rdt)
	if _punch < 0.0005:
		_punch = 0.0
	zoom = base_zoom * (1.0 + _punch)
	if _flash_t > 0.0:
		_flash_t -= rdt
	if _edge_t > 0.0:
		_edge_t -= rdt
	if _speed_t > 0.0:
		_speed_t -= rdt
	_tick_impact_frame(rdt)
	_ground.queue_redraw()
	_back.queue_redraw()
	_under.queue_redraw()
	if _top != null:
		_top.queue_redraw()
		_text.queue_redraw()
	_screen.queue_redraw()


func _age(list: Array[Shape], dt: float, rdt: float) -> void:
	var frozen := world.frozen or world.hitstop > 0.0
	for i in range(list.size() - 1, -1, -1):
		var s := list[i]
		if s.hold:
			if frozen:
				continue
			s.hold = false
		s.rt += rdt
		if s.solid > 0.0 and s.rt <= s.solid:
			continue                  # the solid beat of a burst comes on top of its life
		s.t += dt
		if s.k == S_STAR and s.two and s.mode != M_SHUT and not frozen and s.rt - s.solid > OPEN_MAX:
			# a burst that has stood open long enough lets go as soon as the world moves: however
			# long the hold was, the release comes with the first moving frame, never frames later
			s.t = maxf(s.t, s.life - minf(0.05, s.life * 0.45))
		if s.t >= s.life:
			list.remove_at(i)
			s.follow = null
			s.fn = Callable()
			_shape_pool.append(s)


func _tick_parts(dt: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var p := _parts[i]
		p.life -= dt
		if p.life <= 0.0:
			_parts[i] = _parts[_parts.size() - 1]
			_parts.pop_back()
			_part_pool.append(p)
			continue
		p.vel *= maxf(0.0, 1.0 - p.drag * dt)
		p.vel.y += p.grav * dt
		p.pos += p.vel * dt
		p.rot += p.spin * dt


func _tick_texts(dt: float) -> void:
	for i in range(_texts.size() - 1, -1, -1):
		var t := _texts[i]
		t.t += dt
		t.pos += t.vel * dt
		t.vel *= maxf(0.0, 1.0 - 6.0 * dt)
		if t.t >= t.life:
			_texts.remove_at(i)


func _tick_corpses(dt: float, rdt: float) -> void:
	for i in range(_corpses.size() - 1, -1, -1):
		var c := _corpses[i]
		if not is_instance_valid(c.e) or c.e.is_queued_for_deletion():
			_corpses.remove_at(i)
			continue
		if not c.live:
			c.live = true
			c.e.tone_hold(Pal.DARK)
		if world.frozen:
			continue                # the killing blow holds the body where it was struck
		c.e.blink_step(rdt)         # a dying body no longer runs its own blink clock
		c.t += dt
		var k := minf(c.t / 0.15, 1.0)
		var fast := 1.0 - k
		c.e.rotation = c.lie * Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, c.t / 0.05)) + c.spin * c.t
		c.e.z = maxf(c.e.z, c.lift * (1.0 - fast * fast))
		# the smear: long and thin while it is fast, back to its own shape as it slows
		c.e.squash = Vector2(1.0 - 0.2 * fast, 1.0 + 0.42 * fast)


## Exact step of the damped spring that brings the camera back after a kick.
func _cam_step(h: float) -> void:
	if _cam == Vector2.ZERO and _cam_v == Vector2.ZERO:
		return
	var sg := CAM_Z * CAM_W
	var wd := CAM_W * sqrt(1.0 - CAM_Z * CAM_Z)
	var e := exp(-sg * h)
	var c := cos(wd * h)
	var s := sin(wd * h)
	var x0 := _cam
	var bb := (_cam_v + x0 * sg) / wd
	_cam = (x0 * c + bb * s) * e
	_cam_v = ((bb * wd - x0 * sg) * c - (x0 * wd + bb * sg) * s) * e
	if _cam.length_squared() < 0.02 and _cam_v.length_squared() < 9.0:
		_cam = Vector2.ZERO
		_cam_v = Vector2.ZERO


# --- impact frame ------------------------------------------------------------------------------------------

func _tick_impact_frame(rdt: float) -> void:
	if _imp_t > 0.0:
		if not _imp_on:
			_imp_begin()
		else:
			_imp_paint()
		_imp_t -= rdt
	elif _imp_on:
		_imp_end()


func _imp_begin() -> void:
	_imp_on = true
	_imp_swapped.clear()
	var white := Actor.flat_mat(Pal.LIGHT)
	_under.material = white
	if _top != null:
		_top.material = white
	_imp_paint()


## Paint every body on the court for the graphic frame: white, and black for the ones in the first
## beat of their hit blink (the struck ones, inside their white bursts).
func _imp_paint() -> void:
	if world == null or world.ents == null:
		return
	var white := Actor.flat_mat(Pal.LIGHT)
	for n in world.ents.get_children():
		if n is Actor:
			var a := n as Actor
			if not a._force_on:
				a.tone_force(true, Pal.DARK if a.struck() else Pal.LIGHT)
		elif n is CanvasItem:
			var ci := n as CanvasItem
			if ci.material != white:
				_imp_swapped.append([ci, ci.material])
				ci.material = white


func _imp_end() -> void:
	_imp_on = false
	var base := Ink.mat()
	_under.material = base
	if _top != null:
		_top.material = base
	if world != null and world.ents != null:
		for n in world.ents.get_children():
			if n is Actor:
				(n as Actor).tone_force(false)
	for pair: Array in _imp_swapped:
		var node: Variant = pair[0]
		if is_instance_valid(node):
			(node as CanvasItem).material = pair[1]
	_imp_swapped.clear()


# --- drawing ---------------------------------------------------------------------------------------------

func _draw_layer(ci: CanvasItem, kind: int) -> void:
	match kind:
		L_GROUND:
			world.draw_ground(ci)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for s in _ground_shapes:
				_draw_shape(ci, s)
		L_BACK:
			if _imp_on:
				_draw_impact_backdrop(ci)
		L_UNDER:
			for s in _under_shapes:
				_draw_shape(ci, s)
		L_TOP:
			_draw_top(ci)
		L_TEXT:
			_draw_texts(ci)


func _draw_top(ci: CanvasItem) -> void:
	for g in _ghosts:
		# one clean line copy at a steady weight: it is held, then it is gone (no thinning away)
		ci.draw_set_transform(g.pos + Vector2(0.0, -g.z), 0.0, Vector2(float(g.facing), 1.0))
		Rig.draw_flat(ci, g.j, g.col, Rig.LW * g.weight)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in _shapes:
		_draw_shape(ci, s)
	for p in _parts:
		match p.kind:
			P_STREAK:
				var f2 := p.life / p.max_life
				var sp := p.vel.length()
				if sp > 1.0:
					var tail := p.vel / sp * clampf(sp * 0.05, 7.0, 54.0) * (0.3 + 0.7 * f2)
					_needle(ci, p.pos - tail, p.pos, maxf(p.size * (0.5 + 0.5 * f2), 2.0), 0.72, p.col)
			P_FRAG:
				# a splinter: pointed at both ends, fat off-centre; it shortens, it never thins away
				var f3 := p.life / p.max_life
				var hl := Mx.dir(p.rot) * p.len * 0.5 * (0.45 + 0.55 * f3)
				if f3 > 0.14:             # its last frame is not drawn: no crumb is left hanging
					_needle(ci, p.pos - hl, p.pos + hl, p.size * 1.3 * (0.7 + 0.3 * f3), 0.36, p.col)


## The wake of a thrown body (see wake()).
func _draw_wake(ci: CanvasItem, s: Shape, u: float) -> void:
	if s.follow == null or not is_instance_valid(s.follow):
		return
	var body := s.follow as Actor
	var cur := body.position
	var mv := cur - s.a
	var dist := mv.length()
	if dist < 16.0:
		return
	var d := mv / dist
	var nr := d.orthogonal()
	var gap := lerpf(s.r2 * 0.95, s.r * 0.3, absf(d.x))      # stacked up the body for a side throw
	var mid := Vector2(0.0, -s.r * 0.5 - body.z)
	var tail := minf(1.0, u * 1.15)
	var sd := s.seed
	for i in 3:
		sd = _lcg(sd)
		var off := mid + nr * gap * (float(i) - 1.0)
		var jit := float(sd % 100) / 100.0
		var p1 := cur + off - d * s.r2 * (1.0 + 0.5 * jit)
		var p0 := (s.a + off - d * s.r2 * (1.2 if i == 1 else 0.3 + 0.6 * jit)).lerp(p1, tail)
		if (p1 - p0).dot(d) < 12.0:
			continue
		_needle(ci, p0, p1, s.w * (1.0 if i == 1 else 0.78) * (1.0 - 0.25 * u), 0.82, s.col)


## Kicked-up dust: `n` short strokes fanned up and out from one spot on the floor (the outer ones
## lower and longer). They are born already a little way out, shoot to their full length in two
## frames and then their tails run up to their heads.
func _draw_cloud(ci: CanvasItem, s: Shape, u: float) -> void:
	var out := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.3))
	var tail := clampf((u - 0.15) / 0.85, 0.0, 1.0)
	var sd := s.seed
	for i in s.n:
		var side := (float(i) + 0.5) / float(s.n) * 2.0 - 1.0          # -1 .. 1 across the fan
		sd = _lcg(sd)
		var ang := -PI * 0.5 + side * 1.12 + (float(sd % 100) / 100.0 - 0.5) * 0.22
		sd = _lcg(sd)
		var ln := s.r * (1.5 + 0.9 * absf(side) + 0.5 * float(sd % 100) / 100.0)
		var d := Vector2(cos(ang), sin(ang) * 0.8)
		var r0 := s.r * 0.55
		var p1 := s.a + d * (r0 + ln * (0.35 + 0.65 * out))
		var p0 := (s.a + d * r0).lerp(p1, tail)
		if p0.distance_squared_to(p1) < 81.0:
			continue
		_needle(ci, p0, p1, s.w, 0.7, s.col)


func _draw_texts(ci: CanvasItem) -> void:
	var font := G.font_black
	for t in _texts:
		var pop := 0.55 + 0.75 * Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, t.t / 0.05))
		if t.t > 0.05:
			pop = 1.3 - 0.3 * Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, (t.t - 0.05) / 0.08))
		var shut := clampf((t.life - t.t) / 0.07, 0.0, 1.0)
		var w := font.get_string_size(t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size).x
		ci.draw_set_transform(t.pos, t.tilt, Vector2(pop * (0.6 + 0.4 * shut), pop * shut))
		ci.draw_string_outline(font, Vector2(-w * 0.5, 0.0), t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size, 8 if t.crit else 6, t.out)
		ci.draw_string(font, Vector2(-w * 0.5, 0.0), t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size, t.col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_shape(ci: CanvasItem, s: Shape) -> void:
	if s.hold:
		return
	var u := clampf(s.t / s.life, 0.0, 1.0)
	match s.k:
		S_SLASH:
			var pos := s.a
			if s.follow != null and is_instance_valid(s.follow):
				pos = s.follow.position + s.off
			var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, (u + 0.1) / 0.42))
			var tail := Mx.ease(Mx.E.IN_QUAD, maxf(0.0, (u - 0.12) / 0.88))
			var a0 := s.ang - s.arc * 0.5 * s.sweep
			var from := a0 + s.arc * tail * s.sweep
			var to := a0 + s.arc * head * s.sweep
			# a size too fat and too wide on its first frames (the smear), then it settles and runs out
			var punch := 1.0 - minf(1.0, u / 0.3)
			var thick := s.w * (1.0 + 0.4 * punch - 0.45 * u * u)
			var rad := s.r * (1.0 + 0.06 * punch)
			_crescent(ci, pos, rad, from, to, thick, s.col, s.squash)
			if s.two and thick > 7.0 and absf(to - from) * rad > thick * 4.0:
				_crescent(ci, pos, rad - thick * 0.22, lerpf(from, to, 0.26), lerpf(from, to, 0.84), thick * 0.3, Pal.LIGHT, s.squash)
		S_RIBBON:
			_draw_ribbon(ci, s, u)
		S_RING:
			_draw_ring(ci, s, u)
		S_THRUST:
			var grow := lerpf(0.5, 1.0, minf(1.0, u / 0.2))
			var tip := s.a.lerp(s.b, grow)
			var back := s.a.lerp(tip, Mx.ease(Mx.E.IN_QUAD, u))
			_needle(ci, back, tip, maxf(s.w * (1.0 - 0.6 * u), minf(s.w, 2.6)), 0.72, s.col)
		S_LINE:
			# held, then the tail runs up to the head: it gets shorter, never thinner than a line
			var k := 0.0 if u < 0.3 else Mx.ease(Mx.E.IN_QUAD, (u - 0.3) / 0.7)
			_needle(ci, s.a.lerp(s.b, k), s.b, maxf(s.w * (1.0 - 0.3 * k), minf(s.w, 2.4)), 0.5, s.col)
		S_CUT:
			# the cut is THERE on its first frame, a size too long and too fat (the flash of the
			# blade), settles, is held, then zips shut toward its far end
			var flash_k := 1.0 - minf(1.0, u / 0.25)
			var k2 := 0.0 if u < 0.45 else Mx.ease(Mx.E.IN_QUAD, (u - 0.45) / 0.55)
			var mid := s.a.lerp(s.b, 0.5)
			var half := (s.b - s.a) * 0.5 * (1.0 + 0.3 * flash_k)
			var c1 := mid + half
			var c0 := (mid - half).lerp(c1, k2)
			var cw := s.w * (1.0 + 0.5 * flash_k) * (1.0 - 0.25 * k2)
			_needle(ci, c0, c1, cw, 0.5, s.col)
			if s.two and k2 < 0.7:
				_needle(ci, c0.lerp(c1, 0.1), c0.lerp(c1, 0.9), cw * 0.42, 0.5, s.col2)
		S_BOLT:
			_draw_bolt(ci, s, u)
		S_STAR:
			_draw_star(ci, s, u)
		S_LINES:
			_draw_speed_lines(ci, s, u)
		S_CLOUD:
			_draw_cloud(ci, s, u)
		S_WAKE:
			_draw_wake(ci, s, u)
		S_CUSTOM:
			if s.fn.is_valid():
				s.fn.call(ci, u)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Starburst. One tone (star()): born a size too big, snaps to size, then shrinks to nothing.
## Two tones (impacts, bursts, sparks, pops) play three beats, and none of them is ever a thin line:
##   SOLID    a frame or two of one flat shape a size too big (real time, on top of the life) — the
##            frame the struck body stands white on;
##   OPEN     the burst PUNCHES out past its size and settles while its light heart opens from the
##            middle: a bold spiky outline in `col` round a growing `col2` — it keeps moving through
##            a freeze (effects run slow there, bodies hold), so a held hit is never a dead still;
##   END      M_RAYS: the outline is gone and its long points fly off as fat needles, thrown along
##            the blow (the far side flies furthest, the near side is gone first);
##            M_SHUT: the kill pop — the whole shape snaps shut on its middle at full weight.
func _draw_star(ci: CanvasItem, s: Shape, u: float) -> void:
	if not s.two:
		var k := 1.0 if u < 0.35 else 1.0 - Mx.ease(Mx.E.IN_QUAD, (u - 0.35) / 0.65)
		if u < 0.18:
			k = 1.22 - 0.22 * (u / 0.18)
		if k > 0.05:
			_star_body(ci, s.a, s.r * k, s.n, s.seed, s.col, s.b, s.bias, s.fat, s.squash)
		return
	var bloom := s.mode == M_BLOOM
	if s.solid > 0.0 and s.rt <= s.solid:
		var ks := lerpf(0.6, 1.0, s.rt / s.solid) if bloom else 1.22
		_star_body(ci, s.a, s.r * ks, s.n, s.seed, s.col, s.b, s.bias, s.fat, s.squash)
		return
	var edge := s.r2 if s.r2 > 0.0 else 5.0
	if s.mode == M_SHUT:
		# three drawings, no in-betweens: a size too big, full size (held), small — and it is gone.
		# The outline keeps its weight, so the small one is nearly solid.
		var k2 := 1.16
		if s.t >= 0.05:
			k2 = 0.56
		elif s.t >= 0.016:
			k2 = 1.0
		_star_body(ci, s.a, s.r * k2, s.n, s.seed, s.col, s.b, s.bias, s.fat, s.squash)
		_star_body(ci, s.a, s.r * k2, s.n, s.seed, s.col2, s.b, s.bias, s.fat, s.squash, edge)
		return
	var rel := minf(0.05, s.life * 0.45)
	var left := s.life - s.t
	if left < rel:
		_star_rays(ci, s, clampf(1.0 - left / rel, 0.0, 1.0), 1.16 if bloom else 1.06)
		return
	# the punch and the opening heart run on REAL time: they play at full speed through a freeze
	# (four new drawings while the bodies are held), and a long hold ends on the open outline
	var ot := maxf(s.rt - s.solid, 0.0)
	var grow := 0.86 + 0.2 * Mx.ease(Mx.E.OUT_BACK, minf(1.0, ot / 0.06))
	if bloom:
		grow = 1.0 + 0.16 * Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, ot / 0.1))
	var heart := Mx.ease(Mx.E.OUT_QUAD, minf(1.0, ot / 0.075))
	_star_body(ci, s.a, s.r * grow, s.n, s.seed, s.col, s.b, s.bias, s.fat, s.squash)
	_star_body(ci, s.a, s.r * grow, s.n, s.seed, s.col2, s.b, s.bias, s.fat, s.squash, edge + s.r * 0.26 * (1.0 - heart))


## One flat comic burst: a zigzag polygon with `n` points, long and short in turn, each a little
## off its slot and its length (all from `sd`, so the same star is drawn every frame).
## `dir` + `bias` make the points on that side longer: the burst leans along the hit. `fat` is how
## deep the valleys between the points are (1 = sharp star, 1.4 = a fat "pow" body).
## `inset` > 0 draws the same star pulled in by that many px on every edge (the fill inside an
## outline of even weight — scaling the star down would leave hairlines along its points).
func _star_body(ci: CanvasItem, c: Vector2, r: float, n: int, sd: int, col: Color, dir: Vector2, bias: float, fat: float, sq: float, inset: float = 0.0) -> void:
	var th0 := float(sd % 628) / 100.0
	var dang := dir.angle() if dir != Vector2.ZERO else 0.0
	var valley0 := r * clampf(0.36 * fat, 0.2, 0.66)
	var valley := valley0
	var sn := sin(PI / float(n))
	var cs := cos(PI / float(n))
	if inset > 0.0:
		# a valley corner moves in along its radius by inset / sin(angle between edge and radius)
		var rm := r * 0.84
		valley = maxf(valley0 - inset / maxf(sin(atan2(rm * sn, rm * cs - valley0)), 0.2), valley0 * 0.3)
	var first_tip := Vector2.ZERO
	var first_th := 0.0
	var prev_tip := Vector2.ZERO
	var prev_th := 0.0
	for i in n + 1:
		var tip := first_tip
		var th := first_th + TAU
		if i < n:
			sd = _lcg(sd)
			var jit := (float(sd % 1000) / 1000.0 - 0.5) * 0.34
			th = th0 + TAU * (float(i) + jit) / float(n)
			sd = _lcg(sd)
			var ln := (1.0 if i % 2 == 0 else 0.68) * (0.88 + 0.24 * float(sd % 1000) / 1000.0)
			if bias > 0.0:
				var along := cos(th - dang)
				ln *= 1.0 + bias * maxf(0.0, along) - 0.25 * bias * maxf(0.0, -along)
			var tr := r * ln
			if inset > 0.0:
				# ... and a point by inset / sin(half its angle); a point thinner than the outline is all outline
				tr = maxf(tr - inset / maxf(sin(atan2(valley0 * sn, tr - valley0 * cs)), 0.06), valley * 1.04)
			tip = c + Vector2(cos(th), sin(th) * sq) * tr
		if i == 0:
			first_tip = tip
			first_th = th
		else:
			var mid := (prev_th + th) * 0.5
			var v := c + Vector2(cos(mid), sin(mid) * sq) * valley
			_wedge(ci, c, prev_tip, v, col)
			_wedge(ci, c, v, tip, col)
		prev_tip = tip
		prev_th = th


## The last beat of a star: the long points of _star_body (same seed, same angles and lengths) as
## fat needles that leave along their own direction while their tails run up to their heads; the
## short points are simply gone. With a hit direction the blow carries them: points on the far side
## fly furthest and last longest, points on the near side are gone in half the time. q = 0..1.
func _star_rays(ci: CanvasItem, s: Shape, q: float, size: float = 1.0) -> void:
	var sd := s.seed
	var n := s.n
	var th0 := float(sd % 628) / 100.0
	var dang := s.b.angle() if s.b != Vector2.ZERO else 0.0
	var rs := s.r * size
	var valley := rs * clampf(0.36 * s.fat, 0.2, 0.66)
	var w0 := clampf(2.0 * valley * sin(PI / float(n)) * 0.9, 5.0, 24.0)
	var thin := n > 6
	for i in n:
		sd = _lcg(sd)
		var jit := (float(sd % 1000) / 1000.0 - 0.5) * 0.34
		var th := th0 + TAU * (float(i) + jit) / float(n)
		sd = _lcg(sd)
		if thin and i % 2 == 1:
			continue
		var ln := 0.88 + 0.24 * float(sd % 1000) / 1000.0
		var along := 0.0
		if s.bias > 0.0:
			along = cos(th - dang)
			ln *= 1.0 + s.bias * maxf(0.0, along) - 0.25 * s.bias * maxf(0.0, -along)
		if along < -0.3:
			continue                 # the near side has nothing to carry it: it is simply gone
		var qq := minf(1.0, q * (1.0 + 0.7 * maxf(0.0, -along)))
		if qq >= 1.0:
			continue
		var out := Mx.ease(Mx.E.OUT_QUAD, qq)
		var tail := Mx.ease(Mx.E.IN_QUAD, qq)
		var d := Vector2(cos(th), sin(th) * s.squash)
		var r1 := rs * ln * (1.02 + (0.5 + 0.6 * maxf(0.0, along)) * out)
		var r0 := lerpf(valley * 0.9, r1, 0.16 + 0.84 * tail)
		# a streak: fat at its head, a long thin tail — it shortens as it runs out, it never thins away
		_needle(ci, s.a + d * r0, s.a + d * r1, minf(w0 * (1.0 - 0.35 * qq), (r1 - r0) * 0.3), 0.8, s.col)


## Ring: never a ruled circle. Two or three BRUSH STROKES thrown round the centre — each one thin
## at its tail and fat at its head, no two the same length — that whip outward fast (nearly all the
## way in the first third of the life), swirl a little, and then run out tail first. Bold to the
## last frame.
func _draw_ring(ci: CanvasItem, s: Shape, u: float) -> void:
	var e := Mx.ease(Mx.E.OUT_QUINT, u)
	var rr := lerpf(s.r, s.r2, e)
	if rr < 1.5:
		return
	var n := 2 if maxf(s.r, s.r2) < 60.0 else 3
	var w := maxf(s.w, 3.6) * 2.3 * (1.0 - 0.3 * u)
	var run := clampf((u - 0.12) / 0.88, 0.0, 1.0)
	var sd := s.seed
	var ph := float(sd % 628) / 100.0 + 0.8 * e
	var lean := s.b != Vector2.ZERO
	var dang := s.b.angle() if lean else 0.0
	for i in n:
		sd = _lcg(sd)
		var f := 0.66 + 0.6 * float(sd % 100) / 100.0
		sd = _lcg(sd)
		var jit := float(sd % 100) / 100.0 - 0.5
		var span := TAU / float(n) * 0.64 * f * (1.0 - run)
		if span * rr < 7.0:
			continue
		if lean:
			# thrown by a blow: one stroke on each flank of its path, fat end forward — a bow wave
			# the struck body flies through; nothing lies across its path or comes back at the hitter
			if i >= 2:
				continue
			var way := 1.0 if i == 0 else -1.0
			var mid := dang - way * (1.12 + jit * 0.2)
			var sp := minf(span * 1.25, 1.5)
			_arc(ci, s.a, rr, mid - sp * 0.55 * way, mid + sp * 0.45 * way, w * (0.82 + 0.3 * f), s.col, s.squash, true)
		else:
			var head := ph + TAU * (float(i) + 0.3 * jit) / float(n)
			_arc(ci, s.a, rr, head - span, head, w * (0.82 + 0.3 * f), s.col, s.squash, true)


## Straight speed lines thrown along a hit (s.arc = half spread; PI = all round): born full
## length, then the tails run after the heads.
func _draw_speed_lines(ci: CanvasItem, s: Shape, u: float) -> void:
	var sd := s.seed
	var base := s.b.angle()
	var tail := Mx.ease(Mx.E.IN_QUAD, u)
	var fly := 0.35 * Mx.ease(Mx.E.OUT_QUAD, u)
	var round := s.arc >= 3.0
	if round:
		base += float(sd % 628) / 100.0
	for i in s.n:
		sd = _lcg(sd)
		var slot := (float(i) + 0.5) / float(s.n) * 2.0 - 1.0
		var ang := base + slot * s.arc + (float(sd % 100) / 100.0 - 0.5) * (0.3 if round else 0.16)
		sd = _lcg(sd)
		var ln := s.r * (1.25 + 1.05 * float(sd % 100) / 100.0) * (1.0 if round else 1.0 - 0.35 * absf(slot))
		sd = _lcg(sd)
		var r0 := s.r * (0.55 + 0.35 * float(sd % 100) / 100.0)
		var d := Mx.dir(ang)
		var p0 := s.a + d * (r0 + ln * (tail * 0.92 + fly))
		var p1 := s.a + d * (r0 + ln * (1.0 + fly))
		if p0.distance_squared_to(p1) < 36.0:
			continue
		_needle(ci, p0, p1, s.w * (1.0 - 0.2 * u), 0.7, s.col)


func _draw_bolt(ci: CanvasItem, s: Shape, u: float) -> void:
	var n := maxi(3, int(s.a.distance_to(s.b) / 34.0))
	var nrm := (s.b - s.a).normalized().orthogonal()
	var sd := s.seed + (7 if u > 0.45 else 0)
	# full weight to the end: in its last third the bolt is eaten from its start, link by link
	var first := 0 if u < 0.66 else int(ceil((u - 0.66) / 0.34 * float(n)))
	var w := s.w
	var prev := s.a
	for i in range(1, n + 1):
		var q := s.b
		if i < n:
			sd = _lcg(sd)
			var side := 1.0 if i % 2 == 0 else -1.0
			q = s.a.lerp(s.b, float(i) / float(n)) + nrm * side * (8.0 + float(sd % 100) / 100.0 * 14.0)
		if i > first:
			Ink.stroke(ci, prev, q, w + 3.0, s.col)
			if w > 2.5:
				Ink.stroke(ci, prev, q, w * 0.4, Pal.LIGHT)
		prev = q


## Smear along a path: a strip that is thin at the first point and widest near the last one,
## antialiased on both edges. Over its life the tail runs up to the head.
func _draw_ribbon(ci: CanvasItem, s: Shape, u: float) -> void:
	var n := s.pts.size()
	var start := Mx.ease(Mx.E.IN_QUAD, u) * float(n - 1)
	var w := s.w * (1.0 - 0.5 * u)
	var first := true
	_fill(s.col)
	for i in n:
		var fi := float(i)
		if fi < start - 1.0:
			continue
		var p := s.pts[i]
		if fi < start and i + 1 < n:
			p = s.pts[i].lerp(s.pts[i + 1], start - fi)
			fi = start
		var tg: Vector2
		if i == 0:
			tg = s.pts[1] - s.pts[0]
		elif i == n - 1:
			tg = s.pts[n - 1] - s.pts[n - 2]
		else:
			tg = s.pts[i + 1] - s.pts[i - 1]
		if tg.length_squared() < 0.0001:
			continue
		var k := clampf((fi - start) / maxf(float(n - 1) - start, 0.001), 0.0, 1.0)
		var shape := pow(k, 0.8) if k < 0.9 else pow(0.9, 0.8) * (1.0 - pow((k - 0.9) / 0.1, 2.0) * 0.75)
		_strip(ci, p, tg.normalized().orthogonal(), w * 0.5 * shape, first)
		first = false


## The backdrop of an impact frame: the court (and everything around it) goes black and white
## focus lines close in on the hit.
func _draw_impact_backdrop(ci: CanvasItem) -> void:
	var half := world.view_half * 1.3 + Vector2(40.0, 40.0)
	Ink.rect(ci, Rect2(world.cam_pos - half, half * 2.0), Pal.DARK)
	var c := _imp_at
	var far := half.length() * 2.0
	var sd := _imp_seed + _imp_n * 7919
	var close := 1.0 - 0.22 * float(mini(_imp_n, 2))
	_imp_n += 1
	var n := 26
	var lean := _imp_dir.angle() if _imp_dir != Vector2.ZERO else 0.0
	for i in n:
		sd = _lcg(sd)
		var ang := TAU * (float(i) + float(sd % 100) / 100.0 * 0.7) / float(n)
		sd = _lcg(sd)
		var near := (150.0 + float(sd % 100) * 1.5) * close
		if _imp_dir != Vector2.ZERO:
			near *= 1.0 - 0.3 * maxf(0.0, cos(ang - lean))
		sd = _lcg(sd)
		var w := 10.0 + float(sd % 100) * 0.34
		var d := Mx.dir(ang)
		_spike(ci, c + d * far, c + d * near, w * far / 420.0, _imp_col)


func _draw_screen(ci: Control) -> void:
	var sz := ci.size
	if _speed_t > 0.0:
		var f := clampf(_speed_t / _speed_dur, 0.0, 1.0)
		var c := sz * 0.5
		var sd := int(G.rt * 20.0) * 7919 + 13
		var reach := sz.length() * 0.5
		for i in 20:
			sd = _lcg(sd)
			var ang := TAU * (float(i) + float(sd % 100) / 100.0 * 0.6) / 20.0
			sd = _lcg(sd)
			var d := Mx.dir(ang)
			var near := reach * (0.74 + float(sd % 18) / 100.0)
			_spike(ci, c + d * reach * 1.15, c + d * near, 20.0 * minf(1.0, f * 3.0), Pal.DARK)
	if _edge_t > 0.0:
		_draw_teeth(ci, sz)
	if _flash_t > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, sz), Pal.a(_flash_col, _flash_a))


## The hurt frame: red teeth along all four screen edges, full depth while the blow is fresh, then
## they pull back out (they get shorter, never thinner). Seeded per hit: no two hits bite alike.
func _draw_teeth(ci: Control, sz: Vector2) -> void:
	var left := clampf(_edge_t / _edge_dur, 0.0, 1.0)
	var k := 1.0 if left > 0.62 else Mx.ease(Mx.E.OUT_QUAD, left / 0.62)
	var deep := (132.0 if _edge_big else 84.0) * k
	if deep < 3.0:
		return
	var sd := _edge_seed
	var col := Pal.HURT
	for side in 4:
		var horiz := side < 2
		var run := sz.x if horiz else sz.y
		var cnt := maxi(3, int(round(run / 118.0)))
		for i in cnt:
			sd = _lcg(sd)
			var at := run * (float(i) + 0.5 + (float(sd % 100) / 100.0 - 0.5) * 0.5) / float(cnt)
			sd = _lcg(sd)
			var dp := deep * (0.5 + 0.7 * float(sd % 100) / 100.0)
			sd = _lcg(sd)
			var wd := run / float(cnt) * (0.75 + 0.5 * float(sd % 100) / 100.0)
			var base: Vector2
			var tip: Vector2
			match side:
				0:
					base = Vector2(at, -6.0)
					tip = Vector2(at, dp)
				1:
					base = Vector2(at, sz.y + 6.0)
					tip = Vector2(at, sz.y - dp)
				2:
					base = Vector2(-6.0, at)
					tip = Vector2(dp * 0.8, at)
				_:
					base = Vector2(sz.x + 6.0, at)
					tip = Vector2(sz.x - dp * 0.8, at)
			_spike(ci, base, tip, wd, col)


# --- flat primitives (Ink's edge encoding: UV - Ink.UVO, |uv.y| = 1 is the antialiased edge) -----------------

static var _t := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _tc := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK])
static var _tuv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


static func _fill(col: Color) -> void:
	_qc[0] = col
	_qc[1] = col
	_qc[2] = col
	_qc[3] = col


## The building block of every pointed shape here: the filled triangle (c0, a, b) whose edge a→b
## is antialiased. The two edges that meet at c0 are hard, so c0 always sits INSIDE the drawing
## (the centre of a star, the middle of a needle) where neighbours cover them.
static func _wedge(ci: CanvasItem, c0: Vector2, a: Vector2, b: Vector2, col: Color) -> void:
	var e := b - a
	var l := e.length()
	if l < 0.01:
		return
	e /= l
	var h := absf((a - c0).dot(Vector2(-e.y, e.x)))
	if h < 0.04:
		return
	# Grown about c0 so the antialiased edge has room for its fringe: the two inner edges stay on
	# the same rays from c0, so wedges that share a ray share it exactly (plus a hair of overlap).
	var k := (h + Ink.PAD) / h
	_t[0] = c0
	_t[1] = c0 + (a - c0) * k - e * 0.4
	_t[2] = c0 + (b - c0) * k + e * 0.4
	_tuv[0] = Vector2(Ink.UVO, Ink.UVO)
	_tuv[1] = Vector2(Ink.UVO, Ink.UVO + k)
	_tuv[2] = Vector2(Ink.UVO, Ink.UVO + k)
	_tc[0] = col
	_tc[1] = col
	_tc[2] = col
	ci.draw_primitive(_t, _tc, _tuv)


## A spike: `w0` wide at p0 (a hard, flat base — keep it inside another shape or off screen), a
## point at p1.
static func _spike(ci: CanvasItem, p0: Vector2, p1: Vector2, w0: float, col: Color) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.01:
		return
	var n := Vector2(-d.y, d.x) / l * maxf(w0 * 0.5, 0.3)
	_wedge(ci, p0, p0 - n, p1, col)
	_wedge(ci, p0, p1, p0 + n, col)


## A needle: pointed at both ends, `w` wide at `peak` (0..1 from p0 to p1).
static func _needle(ci: CanvasItem, p0: Vector2, p1: Vector2, w: float, peak: float, col: Color) -> void:
	if w < 0.3:
		return
	var d := p1 - p0
	var l := d.length()
	if l < 0.01:
		return
	var m := p0.lerp(p1, peak)
	var n := Vector2(-d.y, d.x) / l * (w * 0.5)
	_wedge(ci, m, m - n, p0, col)
	_wedge(ci, m, p0, m + n, col)
	_wedge(ci, m, m - n, p1, col)
	_wedge(ci, m, p1, m + n, col)


## One station of an antialiased strip: fills the quad between the previous station (pl, pr) and
## this one, where `mid` is the strip's centre here, `nr` its unit normal and `hw` its half width.
static func _strip(ci: CanvasItem, mid: Vector2, nr: Vector2, hw: float, first: bool) -> void:
	var h := maxf(hw, 0.5)
	var k := (h + Ink.PAD) / h
	var l := mid + nr * (h + Ink.PAD)
	var r := mid - nr * (h + Ink.PAD)
	if not first:
		_q[0] = _strip_l
		_q[1] = l
		_q[2] = r
		_q[3] = _strip_r
		_quv[0] = Vector2(Ink.UVO, Ink.UVO - _strip_k)
		_quv[1] = Vector2(Ink.UVO, Ink.UVO - k)
		_quv[2] = Vector2(Ink.UVO, Ink.UVO + k)
		_quv[3] = Vector2(Ink.UVO, Ink.UVO + _strip_k)
		ci.draw_primitive(_q, _qc, _quv)
	_strip_l = l
	_strip_r = r
	_strip_k = k

static var _strip_l := Vector2.ZERO
static var _strip_r := Vector2.ZERO
static var _strip_k := 1.0


## The slash crescent: outer edge on the arc of radius `r` from angle a0 (tail) to a1 (head); the
## blade grows from nothing at the tail to `thick` near the head and closes to a point ON the outer
## arc — a crisp leading tip. Both edges are antialiased.
static func _crescent(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, thick: float, col: Color, sq: float) -> void:
	var span := absf(a1 - a0)
	if span < 0.02 or thick <= 0.3:
		return
	var segs := clampi(int(span * r / 9.0), 8, 30)
	_fill(col)
	for i in segs + 1:
		var u := float(i) / float(segs)
		var w: float
		if u < 0.84:
			w = pow(u / 0.84, 0.7)
		else:
			w = 1.0 - pow((u - 0.84) / 0.16, 1.7)
		w = maxf(w, 0.0) * thick
		var ang := lerpf(a0, a1, u)
		var dv := Vector2(cos(ang), sin(ang) * sq)
		_strip(ci, c + dv * (r - w * 0.5), dv.normalized(), w * 0.5, i == 0)


## One arc centred on radius `r`, tapered to a point at both ends. `brush`: thin at a0 and
## fattest near a1, like one stroke of a loaded brush (the head leads, the tail trails).
static func _arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, thick: float, col: Color, sq: float, brush: bool = false) -> void:
	var span := absf(a1 - a0)
	if span < 0.02 or thick <= 0.3:
		return
	var segs := clampi(int(span * r / 11.0), 6, 22)
	_fill(col)
	for i in segs + 1:
		var u := float(i) / float(segs)
		var w: float
		if not brush:
			w = pow(clampf(minf(u, 1.0 - u) / 0.3, 0.0, 1.0), 0.75) * thick
		elif u < 0.8:
			w = pow(u / 0.8, 0.85) * thick
		else:
			w = (1.0 - pow((u - 0.8) / 0.2, 1.8)) * thick
		var ang := lerpf(a0, a1, u)
		var dv := Vector2(cos(ang), sin(ang) * sq)
		_strip(ci, c + dv * r, dv.normalized(), w * 0.5, i == 0)
