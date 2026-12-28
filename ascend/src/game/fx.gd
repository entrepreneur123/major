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
##   kill           corpse(e, dir) -> corpse_end(e) -> pop(...)   Enemy.die and Feel only: the body is thrown and
##                                                          tumbles through the air, then bursts where it is DRAWN
##   numbers        number(pos, amount, crit, col, size)    a damage number
##                  number_on(who, pos, ...)                the same, but ONE running number per body (who = instance id):
##                                                          hits inside NUM_JOIN add up and the number pops again
##   small stuff    sparks / ink_burst (a fan of drawn lines) / shards (splinters) / dust / star / text / ghost / custom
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
const MAX_LANES := 12
const MAX_TEXTS := 22
const MAX_GHOSTS := 12
const MAX_CORPSES := 48
const NUM_PER_FRAME := 3           # damage numbers born in one frame (with crits: one more)
const NUM_JOIN := 0.34             # a body's running number takes new hits for this long
const NUM_ALIVE := 7               # numbers on the field at once: past that a plain hit is not written down (two more for crits)
const NUM_QUIET := 2               # ... and burns and side hits only write while there are fewer than this
const BURST_PER_FRAME := 7         # full impact / pop drawings born in one frame; the rest go cheap
const WAKE_PER_FRAME := 2          # thrown bodies that get speed lines in one frame
const OPEN_MAX := 0.085            # a burst stands open this long (real s) once the world moves, then lets go
const SLASH_MAX := 0.11            # a swing's smear older than this (real s) finishes at once when the world moves
const STAR_BOIL := 0.05            # a burst held open is redrawn this often (its long and short points change places)
const CORPSE_FLY := 0.12           # a thrown body is at the top of its arc after this long
const CORPSE_DECEL := 5200.0       # it brakes less than a living body: it is still flying when it pops
const CORPSE_SLAM := 420.0         # faster than this into the court wall and it bursts against the wall

## Camera kick spring (rad/s, damping ratio) and limits in world px.
const CAM_W := 62.0
const CAM_Z := 0.38
const KICK_MAX := 15.0
const KICK_MAX_BIG := 24.0

enum { P_FRAG }
enum { S_SLASH, S_RING, S_THRUST, S_LINE, S_BOLT, S_STAR, S_CUT, S_LINES, S_RIBBON, S_CLOUD, S_WAKE, S_CUSTOM, S_MARK, S_FOOT, S_PLAY, S_PLAY_LINE, S_PLAY_ARC }
## How a two-tone star plays: M_RAYS a hit (punched out too big, settles, its points fly off),
## M_BLOOM a blast (grows from small through its solid beat and keeps growing, then its points fly
## off), M_SHUT the kill pop (three drawings: solid, white, white a size bigger — and gone).
enum { M_RAYS, M_BLOOM, M_SHUT, M_BOOM }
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
	var no: int                   # which splinter drawing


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
	var flip: int                 # (unused: a held burst no longer boils between two drawings)
	var deep: float               # bursts: how far the valleys between the lobes go in (0 = a circle)
	var soft: float               # bursts: 0 = softly pointed lobes (a hit), 1 = round lobes (a puff)
	var heart: bool               # bursts: a second, smaller drawing opens inside the first ...
	var hcol: Color               # ... in this colour
	var wild: float               # bursts: how much further than usual its petals fly (escalation)
	var clear: bool               # bursts: born on the hero — it has no solid ink drawing (he is ink himself)
	var hold: bool                # born during a freeze: not drawn and not aged until the world moves
	var rt: float                 # real seconds alive (the effect clock creeps through a freeze)
	var solid: float              # stars: real seconds they stay one solid tone before they open
	var mode: int                 # stars: M_RAYS / M_BLOOM / M_SHUT
	var follow: Node2D
	var off: Vector2
	var fn: Callable
	var pts: PackedVector2Array
	var art: Brush.Art            # swings, trails, marks: whose drawings (null = the shared book's)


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
	var up: float              # numbers: how far above the hit its place in the fan is
	var at: Vector2            # where the hit that made it landed (numbers on one spot add up)
	var who: int               # numbers: the body it belongs to (instance id; 0 = none)
	var lane: float            # numbers: its sideways place in a crowd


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
	var gpos: Vector2             # where it is over the floor (the node itself is carried round its middle)
	var vel: Vector2              # its flight along the floor (taken over from the knock)
	var mid: Vector2              # where its middle is drawn: the pop happens THERE
	var hc: float                 # half its drawn height
	var rad: float                # its body radius, given back when it pops
	var z0: float                 # how high it already was when the blow landed
	var way: Vector2              # the killing blow (unit; ZERO = there was none)
	var loud: bool                # it leaves as solid ink (the first two of a frame), then its own face shows again
	var wall: Vector2             # it flew into the court wall: the wall's normal (ZERO = it did not)


class Layer extends Node2D:
	var fx: Fx
	var kind: int = L_TOP
	var drew: bool = false        # the drawing it holds shows something (so one more _draw must wipe it)
	func _draw() -> void:
		if Fx.perf_on:
			var t0 := Time.get_ticks_usec()
			fx._draw_layer(self, kind)
			Fx.perf_usec += Time.get_ticks_usec() - t0
		else:
			fx._draw_layer(self, kind)


## Two frames of one dot under the floor, drawn with the flat-tone material: the first hit of a run
## must not be the frame that compiles its shader.
class Warm extends Node2D:
	func _draw() -> void:
		Ink.disc(self, Vector2.ZERO, 2.0, Pal.LIGHT)
		# the figures of a blow, at every size they are rasterised at: the brush letters are rich in points, and the first time
		# each was asked for in a fight cost a frame of its own (7 ms on a computer)
		var none := Color(1, 1, 1, 0)
		for g in TXT_SETS:
			draw_string_outline(G.font_title, Vector2.ZERO, "0123456789-+", HORIZONTAL_ALIGNMENT_LEFT, -1, g.y, g.z, none)
			draw_string(G.font_title, Vector2.ZERO, "0123456789-+", HORIZONTAL_ALIGNMENT_LEFT, -1, g.y, none)


class Screen extends Control:
	var fx: Fx
	func _draw() -> void:
		fx._draw_screen(self)


## Cost meter for the dev tools (off in the game): microseconds the effect layers spent drawing
## since a tool last set it back to 0 (see src/test/fxprobe.gd --fx-budget).
static var perf_on: bool = false
static var perf_usec: int = 0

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
var _lanes: Array[Shape] = []          # red areas of attacks that are under way (lane)
var _shape_pool: Array[Shape] = []
var _texts: Array[Txt] = []
var _ghosts: Array[Ghost] = []
var _corpses: Array[Corpse] = []
# What a hit, a dash and a death leave behind is handed back here when it is over and taken again
# for the next one (like _part_pool / _shape_pool): a fight makes no new objects for them.
var _text_pool: Array[Txt] = []
var _ghost_pool: Array[Ghost] = []
var _corpse_pool: Array[Corpse] = []
var _ground: Layer
var _back: Layer
var _under: Layer
var _top: Layer
var _text: Layer
var _screen_layer: CanvasLayer
var _screen: Screen
var _ground_sig: int = -1         # how many marks the ground layer showed at its last drawing (see _queue_layers)
var _top_marks: bool = false      # the top layer's last drawing showed a real-time mark (flash, bites, rush lines)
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
var _dust_col: Color = Pal.DARK       # whose floor it is (foe_dust)
var _pop_rt: float = -9.0          # kill pops close together share their extras (see pop())
var _pop_n: int = 0
var _corpse_frame: int = -1
var _corpse_new: int = 0         # bodies that died in this frame: the first two are held as solid ink
var _pop_way: Vector2 = Vector2.ZERO    # ... it was flying this way
var _pop_made: StringName = &"soft"     # ... it was made of this (see EnemyDB.made)
var _pop_over: float = 0.0              # ... and was hit this much harder than it took (Actor.overkill)
var _pop_wall: Vector2 = Vector2.ZERO   # the body corpse_end() just handed back burst against this wall (its normal)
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


# the drawn effects (Brush): the shared book, looked up once
static var A_BURST := Brush.art(&"base", &"burst")
static var A_BLOOM := Brush.art(&"base", &"bloom")
static var A_BOOM := Brush.art(&"base", &"boom")
static var A_GUSH := Brush.art(&"base", &"gush")
static var A_KILL := {&"soft": Brush.art(&"base", &"popsoft"), &"hard": Brush.art(&"base", &"pophard"), &"rag": Brush.art(&"base", &"poprag"), &"big": Brush.art(&"base", &"popbig")}
static var A_DUST := Brush.art(&"base", &"dust")
static var A_CHIP := Brush.art(&"base", &"chip")
static var A_SWING := Brush.art(&"base", &"swing")
static var A_STREAK := Brush.art(&"base", &"streak")
static var A_CUT := Brush.art(&"base", &"cut")
static var A_LASH := Brush.art(&"base", &"lash")
static var A_HOOP := Brush.art(&"base", &"hoop")
static var A_PIP := Brush.art(&"base", &"pip")
static var A_LUMP := Brush.art(&"base", &"lump")
static var A_BITE := Brush.art(&"base", &"bite")
static var A_THRUST := Brush.art(&"base", &"thrust")
static var A_BOLT := Brush.art(&"base", &"bolt")
static var A_WAVE := Brush.art(&"base", &"wave")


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
	Actor.flat_mat(Pal.ENEMY)
	Actor.flat_mat(Pal.HURT)


## Layer order (z): ground -5 (World's ground drawing, ground markers) < back -2 (impact-frame
## backdrop) < under -1 (burst bodies) < actors 0 (y-sorted) < top 60 (arcs, lines, fragments,
## after-images) < the hero 61 (Player.HERO_Z) < the enemies' shots and text 62 (numbers).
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
	_free_shapes(_lanes)
	_text_pool.append_array(_texts)
	_texts.clear()
	_ghost_pool.append_array(_ghosts)
	_ghosts.clear()
	for c in _corpses:
		if is_instance_valid(c.e):
			c.e.rotation = 0.0
			if c.t > 0.0:
				c.e.position = c.gpos
				c.e.radius = c.rad
		c.e = null
		_corpse_pool.append(c)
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
	_freeze_bank = 0.0
	_wake_all()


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


## How close to the hero a filled drawing has to be born to go UNDER him instead of on top.
const HERO_CLEAR := 64.0
## Bursts closer together than this fraction of their sizes count as one pile.
const PILE_NEAR := 0.55


## A new filled drawing (spark, pop, one-tone burst) for the top layer — or for the layer under the
## figures when it is born on the hero: the kit never covers the figure the player steers.
func _shape_at(k: int, life: float, pos: Vector2, r: float) -> Shape:
	if world != null and world.player != null and not world.player.dead:
		var c := world.player.chest()
		var reach := HERO_CLEAR + r * 0.6
		if pos.distance_squared_to(c) < reach * reach:
			var s := _shape(k, life, _under_shapes, MAX_UNDER)
			s.clear = true
			return s
	return _shape(k, life, _shapes, MAX_SHAPES)


## True when `cap` young bursts already stand on this spot: one more would only build a pile that
## hides what is under it (a fast, many-armed build hits the same body many times a frame).
func _crowded(pos: Vector2, r: float, cap: int) -> bool:
	var cnt := 0
	for s in _shapes:
		if (s.k == S_STAR or s.k == S_MARK) and s.t < s.life * 0.6:
			var lim := (r + s.r) * PILE_NEAR
			if s.a.distance_squared_to(pos) < lim * lim:
				cnt += 1
	for s in _under_shapes:
		if (s.k == S_STAR or s.k == S_MARK) and s.t < s.life * 0.6:
			var lim2 := (r + s.r) * PILE_NEAR
			if s.a.distance_squared_to(pos) < lim2 * lim2:
				cnt += 1
	return cnt >= cap


# --- particles: splinters -------------------------------------------------------------------------------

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
	p.no = G.rng_fx.randi() % 4
	_parts.append(p)
	_wake(_top)
	return p


## Straight speed lines thrown out in a fan around `dir` (ZERO = all round): ONE drawing of a few
## bold lines that are there at full length on the first frame and whose tails then run after
## their heads — a drawn spray, never a cloud of specks. `speed` sets how far they reach, `n` how
## many (2 to 6 are drawn), `life` is read loosely (they are gone in 4 to 6 frames).
func sparks(pos: Vector2, dir: Vector2, n: int, col: Color = Pal.DARK, speed: float = 420.0, spread: float = 0.6, life: float = 0.2, width: float = 3.0) -> void:
	var full := dir.length_squared() <= 0.001 or spread >= 3.0
	var l := _shape(S_LINES, clampf(life * 0.45, 0.065, 0.1), _shapes, MAX_SHAPES)
	l.a = pos
	l.b = Vector2.RIGHT if full else dir.normalized()
	l.arc = PI if full else clampf(spread, 0.2, 1.4)
	l.r = clampf(speed * 0.07, 14.0, 60.0)
	l.n = clampi(int(ceil(n * 0.5)), 2, 6 if full else 5)
	l.col = col
	l.w = clampf(width + 1.4, 4.2, 7.0)


## A small crown of short ticks thrown out all round (the old ink drops): a cartoon "pop" mark.
func ink_burst(pos: Vector2, n: int, col: Color = Pal.DARK, speed: float = 260.0, size: float = 5.0, life: float = 0.4) -> void:
	var l := _shape(S_LINES, clampf(life * 0.2, 0.065, 0.09), _shapes, MAX_SHAPES)
	l.a = pos
	l.b = Vector2.RIGHT
	l.arc = PI
	l.r = clampf(speed * 0.05 + size, 12.0, 34.0)
	l.n = clampi(int(ceil(n * 0.5)), 4, 6)
	l.col = col
	l.w = clampf(size * 0.9, 4.2, 6.0)


## Splinters flung out (breaks, deaths): a few short THICK strokes that tumble away on an arc and
## are gone while they are still chunky — nothing shrinks to a crumb, nothing reaches the floor.
func shards(pos: Vector2, n: int, col: Color = Pal.MID, speed: float = 420.0, size: float = 9.0) -> void:
	var cnt := clampi(int(ceil(n * 0.5)), 2, 6)
	var r := G.rng_fx
	var phase := r.randf() * TAU
	for i in cnt:
		var ang := phase + TAU * (float(i) + (r.randf() - 0.5) * 0.6) / float(cnt)
		var dv := Mx.dir(ang)
		var p := _part(P_FRAG, pos + dv * size * 0.9, dv * speed * (0.75 + 0.5 * r.randf()) + Vector2(0.0, -120.0), 0.11 + 0.05 * r.randf(), clampf(size * 0.55, 4.5, 7.0), col, 4.0, 1100.0)
		p.len = clampf(size * (1.3 + 0.8 * r.randf()), 11.0, 30.0)
		p.rot = ang + r.randf_range(-0.6, 0.6)
		p.spin = (12.0 + 10.0 * r.randf()) * (1.0 if i % 2 == 0 else -1.0)


## Dust kicked up off the floor (steps, a dash, a landing, a hard stop): flat torn licks of ink and grit that shoot
## away from the feet along the floor, never a cloud. `way` = where it is thrown; ZERO works it out: behind the hero
## when he runs, on along the slide of a body that was just struck, and to both sides under one that comes down.
## Footstep-sized calls are thinned out so a running figure does not leave a trail.
func dust(pos: Vector2, n: int = 4, speed: float = 90.0, way: Vector2 = Vector2.ZERO) -> void:
	var small := n <= 2 and speed <= 70.0
	if small:
		if G.rt - _dust_rt < 0.16:
			return
		_dust_rt = G.rt
	if _under_shapes.size() > MAX_UNDER - 8:
		return                    # a full screen: dust is the first thing to go
	var s := _shape(S_CLOUD, 0.16 if small else 0.22, _under_shapes, MAX_UNDER)      # it lies behind whoever kicked it up
	s.a = pos + Vector2(0.0, -2.0)
	s.r = (11.0 if small else 15.0) + minf(speed, 200.0) * 0.05
	s.n = 2 if small else (3 if n <= 4 else 4)
	s.w = 4.2 if small else 5.2
	s.col = _dust_col
	s.b = way if way != Vector2.ZERO else _dust_way(pos)


## The same, kicked up by an enemy: his dust is drawn in his ink.
func foe_dust(pos: Vector2, n: int = 4, speed: float = 90.0, way: Vector2 = Vector2.ZERO) -> void:
	_dust_col = Pal.ENEMY
	dust(pos, n, speed, way)
	_dust_col = Pal.DARK


## Which way the floor flies at `pos` (ZERO = to both sides).
func _dust_way(pos: Vector2) -> Vector2:
	var p := world.player if world != null else null
	if p != null and pos.distance_squared_to(p.position) < 3600.0:
		return -p.vel if p.vel.length_squared() > 2500.0 else Vector2.ZERO
	if world != null:
		for e in world.enemies:
			if e.position == pos:
				return e.hurt_dir if G.t - e.hurt_until < 0.4 else Vector2.ZERO
	return Vector2.ZERO


## What his feet do to the floor: `name` &"start" (he sets off towards `dir`) or &"stop" (he digs in, still
## pushed towards `dir`). The job's own drawing if its book has one, else the shared one. Three drawings, 0.15 s.
func foot(name: StringName, pos: Vector2, dir: Vector2) -> void:
	var p := world.player
	var art := Brush.own(p.job.id if p.job != null else &"", name)
	if art == null or _under_shapes.size() > MAX_UNDER - 8:
		return
	var s := _shape(S_FOOT, 0.15 if name == &"start" else 0.18, _under_shapes, MAX_UNDER)
	s.art = art
	s.a = pos
	# the drawing lies on the floor: it is turned a little towards the way he goes, never stood on its end
	var side := -1.0 if dir.x < -0.15 or (absf(dir.x) <= 0.15 and p.facing < 0) else 1.0
	s.b = Vector2(side, clampf(dir.y, -0.7, 0.7) * 0.6).normalized()
	s.r = 27.0
	s.col = p.job_accent()


## Something missed him by a hair (Feel.graze): the strokes part round his body, along `dir`, the way it went.
func miss(pos: Vector2, dir: Vector2) -> void:
	var p := world.player
	var s := _shape(S_FOOT, 0.17, _under_shapes, MAX_UNDER)
	s.art = Brush.own(p.job.id if p.job != null else &"", &"miss")
	s.a = pos
	s.b = dir
	s.r = 44.0
	s.col = p.job_accent()


# --- drawn runs: THE way a job shows anything of its own ---------------------------------------------------
# A page of drawings (tools/fx/jobs/<job>.py) is played once, one drawing after the other, evenly over `life`
# (5 drawings = 0.1 to 0.2 s). Pooled, no closure, no draw call.  opts:
#   col (the job's accent)   mode (Brush.PLAIN / GOLD / FLAT / FOE)   hand (-1 = any)   flip (mirrored ACROSS its way: a picture that
#   stands on the floor needs the way (-1, 0) AND flip to face left; flip alone puts it on its head)
#   under (true = behind the bodies: anything big)   ground (true = on the floor, under everything)
#   follow (Node2D it stays with)   squash (< 1 = lying on the floor)   grow (it ends this much bigger, 0)
#   from (the first drawing, 0)

## Whether this very drawing already stands at `pos`, still young and about as big. For what goes off in heaps (a chain of
## blasts, a mark on every body): the second one on the same spot shows nothing new, it only blackens the field.
func piled(art: Brush.Art, pos: Vector2, r: float) -> bool:
	for list: Array[Shape] in [_ground_shapes, _under_shapes, _shapes]:
		for s in list:
			if s.k == S_PLAY and s.art == art and s.t < s.life * 0.6 and s.r >= r * 0.8:
				var near := (r + s.r) * PILE_NEAR
				if s.a.distance_squared_to(pos) < near * near:
					return true
	return false


## On a spot, turned to `dir`, `r` px in radius.
func play(art: Brush.Art, pos: Vector2, dir: Vector2, r: float, life: float, opts: Dictionary = {}) -> void:
	if art == null:
		return
	var s := _run(S_PLAY, art, life, opts)
	s.a = pos
	s.b = dir
	s.r = r


## A stroke page along the straight way from `a` to `b`, `width` px wide.
func play_line(art: Brush.Art, a: Vector2, b: Vector2, width: float, life: float, opts: Dictionary = {}) -> void:
	if art == null:
		return
	var s := _run(S_PLAY_LINE, art, life, opts)
	s.a = a
	s.b = b
	s.w = width


## A stroke page round `pos`, from the angle a0 to a1 (radians, whichever way), its middle `r` px out.
func play_arc(art: Brush.Art, pos: Vector2, r: float, a0: float, a1: float, width: float, life: float, opts: Dictionary = {}) -> void:
	if art == null:
		return
	var s := _run(S_PLAY_ARC, art, life, opts)
	s.a = pos
	s.r = r
	s.ang = a0
	s.arc = a1
	s.w = width


func _run(k: int, art: Brush.Art, life: float, opts: Dictionary) -> Shape:
	var s: Shape
	if opts.get("ground", false):
		s = _shape(k, life, _ground_shapes, MAX_GROUND)
	elif opts.get("under", false):
		s = _shape(k, life, _under_shapes, MAX_UNDER)
	else:
		s = _shape(k, life, _shapes, MAX_SHAPES)
	s.art = art
	s.col = opts.get("col", world.player.job_accent())
	s.mode = int(opts.get("mode", Brush.PLAIN))
	var hand := int(opts.get("hand", -1))
	if hand >= 0:
		s.seed = hand
	s.flip = 1 if opts.get("flip", false) else 0
	s.squash = float(opts.get("squash", 1.0))
	s.wild = float(opts.get("grow", 0.0))
	s.n = int(opts.get("from", 0))
	var f: Node2D = opts.get("follow", null)
	s.follow = f
	s.off = f.position if f != null else Vector2.ZERO        # where it was: the drawing moves by the difference
	return s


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
	s.flip = 0
	s.deep = 0.46
	s.soft = 0.0
	s.heart = false
	s.hcol = Pal.LIGHT
	s.wild = 0.0
	s.art = null
	s.clear = false
	s.hold = false
	s.rt = 0.0
	s.solid = 0.0
	s.mode = M_RAYS
	s.r2 = 0.0
	s.col2 = Pal.LIGHT
	_seed += 1
	s.seed = _seed * 7919
	list.append(s)
	_wake(_top if is_same(list, _shapes) else (_under if is_same(list, _under_shapes) else _ground))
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
	s.art = opts.get("art", null)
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
	if r0 <= 0.0 and r1 >= 100.0:
		# born under someone's feet and thrown far out (a new stage, a level, an awakening): the floor itself is slapped
		burst(pos, r1 * 0.62, col, Pal.LIGHT, clampf(life, 0.18, 0.4), maxf(squash, 0.62))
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


## A small one-tone burst on top of the figures: `n` uneven lobes (seeded, so it never shimmers) —
## solid ink, or the accent inside an ink contour. Born a size too big, held, drawn in and gone.
## Close to the hero it is drawn UNDER him: nothing of the kit ever covers the figure you steer.
func star(pos: Vector2, r: float, n: int = 6, col: Color = Pal.DARK, life: float = 0.12) -> void:
	if _crowded(pos, r, 2):
		return
	var s := _shape_at(S_STAR, life, pos, r)
	s.a = pos
	s.r = r
	s.n = clampi(n, 5, 10)
	s.col = _op(col)
	s.b = Vector2.ZERO
	s.deep = 0.46


## The small hit spark, drawn ON TOP of the figures where a quick blow landed: one frame of a
## small solid shape, then a white splash in its contour (the accent's colour for a job, gold for
## a crit), then its lobes fly off as petals. `dir` leans it along the hit and throws three short
## lines.
func spark(pos: Vector2, dir: Vector2 = Vector2.ZERO, r: float = 22.0, col: Color = Pal.DARK, col2: Color = Pal.LIGHT) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	var full := _burst_ok()
	_note_impact(pos)
	if _crowded(pos, r, 2):
		return
	var s := _shape_at(S_STAR, 0.075, pos, r)
	s.a = pos + d * r * 0.15
	s.r = r * 1.08
	s.n = 7 if full else 5
	s.col = _op(col)
	s.col2 = _op(col2)
	s.b = d
	s.bias = 0.4 if d != Vector2.ZERO else 0.0
	s.two = true
	s.solid = 0.017
	s.deep = 0.47
	s.heart = not _is_ink(s.col) and r >= 26.0
	s.hcol = s.col2
	if full and d != Vector2.ZERO and _lines_ok():
		var l := _shape(S_LINES, 0.075, _shapes, MAX_SHAPES)
		l.a = pos
		l.b = d
		l.arc = 0.5
		l.r = r * 1.25
		l.n = 3
		l.col = Pal.DARK
		l.w = 4.6


## Flat cartoon burst UNDER the figures (area skills, shock waves, blasts): it starts small and
## solid, blooms into its full shape — uneven lobes filled with `col` inside an ink contour, a
## lighter drawing in `col2` opening in its middle — and breaks up into petals that fly off.
## The default (ink, white) is a white burst in an ink contour. squash < 1 lays it on the ground.
func burst(pos: Vector2, r: float, col: Color = Pal.DARK, col2: Color = Pal.LIGHT, life: float = 0.14, squash: float = 1.0) -> void:
	var s := _shape(S_STAR, life, _under_shapes, MAX_UNDER)
	s.a = pos
	s.r = r
	s.n = clampi(9 + int(r / 60.0), 9, 14)
	s.col = _op(col)
	s.col2 = _op(col2)
	s.b = Vector2.ZERO
	s.two = true
	s.solid = 0.036
	s.squash = squash
	s.mode = M_BLOOM
	s.deep = 0.44
	s.soft = 0.2
	s.heart = not _is_ink(s.col) or s.col2 != Pal.LIGHT
	s.hcol = s.col2 if not _is_ink(s.col) else Pal.LIGHT


## True when one more set of speed lines may be born this frame (a strike into a crowd draws them
## for its first victim only).
func _lines_ok() -> bool:
	if _lines_frame != G.frame:
		_lines_frame = G.frame
		_lines_count = 0
	_lines_count += 1
	return _lines_count <= 1


## The old "hollow shockwave": now the flat burst (see burst()).
func blast(pos: Vector2, r: float, life: float = 0.3, col: Color = Pal.DARK, squash: float = 0.6) -> void:
	burst(pos, r, col, Pal.LIGHT, clampf(life * 0.55, 0.1, 0.18), squash)


## Custom effect: fn(ci: CanvasItem, t01: float) is called every frame for `life` seconds.
## on_ground = drawn on the ground layer, under every figure (aim markers, blast radii).
func custom(fn: Callable, life: float, on_ground: bool = false) -> void:
	var s := _shape(S_CUSTOM, life, _ground_shapes if on_ground else _shapes, MAX_GROUND if on_ground else MAX_SHAPES)
	s.fn = fn


## The red area of an enemy's attack that is already under way (what is left of the way he runs): on the floor over
## everything else that is drawn there, over the warnings too: it hurts now, they do not yet.
func lane(fn: Callable, life: float) -> void:
	_shape(S_CUSTOM, life, _lanes, MAX_LANES).fn = fn


## (World.draw_ground, right after its warnings)
func draw_lanes(ci: CanvasItem) -> void:
	for s in _lanes:
		_draw_shape(ci, s)
	if not _lanes.is_empty():
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Explosion preset: a brushed burst under the figures (page boom), what it blows over the floor, a few loose
## pieces and a camera kick. Nothing is left on the floor.
func explosion(pos: Vector2, r: float, big: bool = false, col: Color = Pal.DARK) -> void:
	var full := _burst_ok()
	burst(pos + Vector2(0.0, -r * 0.08), r * 1.04, col, Pal.LIGHT, 0.3 if big else 0.25, 0.82)
	_under_shapes[-1].mode = M_BOOM
	var out := float(_seed % 628) / 100.0
	_dust_col = Pal.ENEMY if _pen(col) == Brush.FOE else Pal.DARK
	for i in 2:
		# what it blows away over the floor: two torn licks, not opposite each other
		var d := Mx.dir(out + (0.0 if i == 0 else 2.6))
		d.y *= 0.6
		dust(pos + d * r * 0.8, 4, 200.0 if big else 150.0, d)
	_dust_col = Pal.DARK
	if full:
		var rr := G.rng_fx
		# debris: born already spread round the blast, so a freeze holds a drawing and not a clump
		var cnt := 5 if big else 3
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

## THE impact drawing. A quick blow (power < 0.8) is a small spark on the body (see spark()).
## From medium up it is a burst BEHIND the victim, leaning along the hit, in three drawings:
## a small solid one thrown forward (the body stands white on it), the full shape in its contour
## held through the freeze, then its lobes fly off as petals — plus a few drawn speed lines along
## the hit and, from `power` 2, two strokes whipped round it.
##   power  0 light · 1 medium · 2 heavy · 3 crit / kill · 4+ finishers (more lobes, bigger, strokes)
##   col    ink = a white burst in an ink contour · a job's accent = the accent inside the contour
##   col2   what opens in its middle (white; Pal.CRIT for a crit — an ink burst turns gold)
##   min_r  the burst is at least this big (pass about half the victim's height so it backs the body)
## The run's heat (Feel.tier(): how long the combo is) makes the same hit a size bigger, gives it
## more lobes and throws its petals further.
func impact(pos: Vector2, dir: Vector2, power: float = 1.0, col: Color = Pal.DARK, col2: Color = Pal.LIGHT, min_r: float = 0.0) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	var pw := clampf(power, 0.0, 5.0)
	if pw < 0.8:
		spark(pos, d, 27.0 + 11.0 * pw, col, col2)
		return
	var full := _burst_ok()
	var heat := float(Feel.tier())
	var r := maxf(40.0 + 17.0 * pw, min_r) * (1.0 + 0.04 * heat)
	_note_impact(pos)
	if _crowded(pos, r, 3):
		return
	var s := _shape(S_STAR, 0.085 + 0.01 * pw, _under_shapes, MAX_UNDER)
	s.solid = 0.036 if pw >= 1.6 else 0.02
	s.a = pos + d * r * 0.1
	s.r = r
	s.n = clampi(7 + int(pw) + int(heat * 0.67), 7, 13) if full else 6
	s.col = _op(col)
	s.col2 = _op(col2)
	s.b = d
	s.bias = 0.38 if d != Vector2.ZERO else 0.0
	s.two = true
	s.deep = 0.47
	s.heart = full and (not _is_ink(s.col) or s.col2 != Pal.LIGHT)
	s.hcol = s.col2 if not _is_ink(s.col) else Pal.LIGHT
	s.wild = 0.08 * heat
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
		l.col = Pal.DARK
		l.w = 4.6 + 0.8 * pw
	if pw >= 2.0 and _ring_frame != G.frame:
		_ring_frame = G.frame
		var rg := _ring(pos, r * 0.75, r * (1.5 + 0.07 * pw), 0.085 + 0.008 * pw, Pal.DARK, 4.5 + 0.5 * pw, 1.0)
		rg.hold = true
		rg.b = d


## A JOB'S OWN MARK on the body it struck, instead of the burst (Touch: which job has which). Played like
## the burst, on real time through a freeze: the contact, the whole drawing thrown open and redrawn while
## it is held, and it comes apart when the world moves.
##   art    the drawings (null = the plain burst)      under   it stands behind the bodies
##   dir    the way of the blow (never ZERO: the mark points along it)
##   r      its radius (Feel works it out from the power of the hit)         heavy   two contact frames
##   small  a further body of the same swing: it skips the contact and lets go sooner
##   crit   what is white in it turns gold
func mark(art: Brush.Art, under: bool, pos: Vector2, dir: Vector2, r: float, col: Color, heavy: bool = false, small: bool = false, crit: bool = false) -> void:
	_note_impact(pos)
	if _crowded(pos, r, 3):
		return
	var life := 0.1 if small else (0.14 if heavy else 0.12)
	var s: Shape
	if under:
		s = _shape(S_MARK, life, _under_shapes, MAX_UNDER)
	else:
		s = _shape_at(S_MARK, life, pos, r)
	s.solid = 0.0 if small else (0.036 if heavy else 0.02)
	s.art = art if art != null else A_BURST
	s.a = pos
	s.b = dir
	s.r = r
	s.col = _op(col)
	s.two = not small
	s.heart = crit
	s.wild = 0.05 * float(Feel.tier())


const MARK_REL := 0.085            # the last seconds of a mark: it comes apart in the rest of its drawings


## A job's mark: drawing 0 = contact, 1 and 2 = open (redrawn while it is held), the rest = it comes apart.
static func draw_mark(ci: CanvasItem, s: Shape) -> void:
	var art := s.art
	var hand := s.seed % 7
	var flip := s.seed % 2 == 0
	var mode := Brush.GOLD if s.heart else Brush.PLAIN
	if s.solid > 0.0 and s.rt <= s.solid:
		Brush.put(ci, art, 0, hand, s.a, s.b, s.r, s.col, mode, 1.0, flip)
		return
	var rel := minf(MARK_REL, s.life * 0.7)
	var left := s.life - s.t
	if left < rel:
		var q := clampf(1.0 - left / rel, 0.0, 0.999)
		var n := art.frames - 3
		Brush.put(ci, art, 3 + int(q * float(n)), hand, s.a + s.b * (s.r * 0.14 * q), s.b, s.r * (1.02 + 0.12 * q + s.wild), s.col, mode, 1.0, flip)
		return
	var ot := maxf(s.rt - s.solid, 0.0)
	var grow := 0.88 + 0.16 * Mx.ease(Mx.E.OUT_BACK, minf(1.0, ot / 0.05))
	Brush.put(ci, art, 1 + int(ot / STAR_BOIL) % 2, hand, s.a, s.b, s.r * grow, s.col, mode, 1.0, flip)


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


## WHAT AN ENEMY IS MADE OF, which is what it leaves the picture as: &"soft" (wet: licks and drops of it) · &"hard"
## (plates, bone, iron: it breaks) · &"rag" (cloth and paper: torn strips) · &"big" (elites and the heavy ones: lumps).
## Which of them a kind is stands in its row (EnemyDB.made).


## The kill: the thrown body goes off IN FLIGHT and what it was made of flies ON along the blow (corpse_end says which
## way, what of and how hard it was overkilled). Five drawings in 0.2 s: a slap of ink as big as the body, it bursts,
## its pieces turn over in the air, the last of them. Nothing goes all round, nothing stays. level 0 small / cheap,
## 1 normal, 2 elite / many at once (bigger). Several bodies popping together share the extras: the first two throw
## loose pieces that fall. A body that flew into the wall bursts AGAINST it: everything comes back off the wall.
## `col` = the colour inside the pieces: the hero's own (ink = plain paper).
func pop(pos: Vector2, r: float, col: Color = Pal.DARK, level: int = 1) -> void:
	if G.rt - _pop_rt > 0.1:
		_pop_n = 0
	_pop_rt = G.rt
	_pop_n += 1
	var wall := _pop_wall
	var way := _pop_way
	var made := _pop_made
	var over := _pop_over
	_pop_wall = Vector2.ZERO
	_pop_way = Vector2.ZERO
	_pop_made = &"soft"
	_pop_over = 0.0
	var full := _burst_ok() and level > 0 and _pop_n <= 5
	var rr := maxf(r, 14.0)
	var pr := rr * (1.75 + 0.4 * float(level)) * (1.12 if wall != Vector2.ZERO else 1.0) * (1.0 + 0.05 * float(Feel.tier()))
	if _crowded(pos, pr, 4):
		return                       # (a kill keeps its burst in all but the thickest pile)
	var g := G.rng_fx
	if way == Vector2.ZERO:
		way = Vector2(-0.7 if g.randf() < 0.5 else 0.7, -0.7)       # no blow: up and away
	if wall != Vector2.ZERO:
		way = (way.bounce(wall) * 0.6 + wall).normalized() if way.dot(wall) < 0.0 else wall
	var s := _shape_at(S_STAR, 0.2, pos, pr)
	s.a = pos
	s.r = pr
	s.col = _op(col) if not _is_ink(col) else Pal.LIGHT
	s.b = way
	s.two = true
	s.art = A_KILL[made]
	s.wild = over
	s.mode = M_SHUT
	if not full:
		return
	if wall != Vector2.ZERO:
		kick(-wall, 4.5)
	if _pop_n > 2:
		return
	# loose pieces thrown on along the blow that fall: the only ones that know which way is down
	var cnt := 1 + level
	for i in cnt:
		var dv := way.rotated((float(i) - 0.5 * float(cnt - 1)) * 0.62 + g.randf_range(-0.2, 0.2))
		var p := _part(P_FRAG, pos + dv * rr * 0.9, dv * (430.0 + 260.0 * g.randf() + 170.0 * over) + Vector2(0.0, -190.0), 0.13 + 0.05 * g.randf(), Rig.LW * 1.1, s.col, 3.0, 1700.0)
		p.len = rr * (0.42 + 0.34 * g.randf()) * (1.25 if made == &"big" else 1.0)
		p.rot = g.randf() * TAU
		p.spin = (14.0 + 12.0 * g.randf()) * (1.0 if i % 2 == 0 else -1.0)
		if made == &"soft":
			p.no = 4                    # a drop: it points where it flies


## A body that just died: a flat silhouette KNOCKED INTO THE AIR along the killing blow. It is held
## where it was struck for as long as the blow is held; then it leaves stretched along its own
## length (the smear), TUMBLES head over heels about its own middle while it rises on an arc, swells
## for a frame — and World pops it up there, still flying (Feel.enemy_burst → corpse_end). A body
## thrown into the court wall bursts against the wall at once. No two bodies fly alike: how far
## each tips, how fast it turns and how high it goes are its own; a body that was overkilled turns
## faster and goes higher. Called by Enemy.die().
func corpse(e: Enemy, dir: Vector2) -> void:
	if _corpses.size() >= MAX_CORPSES:
		return
	var c: Corpse = Corpse.new() if _corpse_pool.is_empty() else _corpse_pool.pop_back()
	if _corpse_frame != G.frame:
		_corpse_frame = G.frame
		_corpse_new = 0
	var g := G.rng_fx
	c.e = e
	c.t = 0.0
	var sx := dir.x if absf(dir.x) > 0.15 else float(-e.facing) * 0.6
	var side := clampf(absf(dir.x) * 1.4, 0.3, 1.0)       # a blow up or down the court tips it less
	var over := minf(e.overkill, 1.5)
	c.lie = signf(sx) * (0.7 + 0.5 * g.randf()) * side
	c.spin = signf(sx) * (11.0 + 9.0 * g.randf() + 5.0 * over) * (0.55 + 0.45 * side)
	c.lift = 26.0 + 22.0 * g.randf() + 14.0 * side + 14.0 * over
	c.live = false
	c.gpos = e.position
	c.vel = e.push
	e.push = Vector2.ZERO           # the flight is flown here: Enemy only counts the time
	c.way = dir
	c.loud = _corpse_new < 2
	_corpse_new += 1
	c.hc = maxf(e.body_h * 0.5, e.radius * 0.6) * e.draw_scale
	c.rad = e.radius
	c.z0 = e.z
	c.mid = e.position + Vector2(0.0, -c.hc - e.z)
	c.wall = Vector2.ZERO
	_corpses.append(c)


## The body's flight is over (World is about to pop it): hands the node back to the floor — where
## World places whatever the death leaves behind — and returns where its middle was DRAWN, so the
## pop bursts out of the body and not out of the spot it stood on. Called by Feel.enemy_burst.
func corpse_end(e: Enemy) -> Vector2:
	_pop_wall = Vector2.ZERO
	_pop_way = e.hurt_dir
	_pop_over = minf(e.overkill, 1.5)
	_pop_made = &"big" if e.is_elite or e.is_boss else EnemyDB.made(e.kind)
	for i in _corpses.size():
		var c := _corpses[i]
		if c.e != e:
			continue
		_corpses.remove_at(i)
		c.e = null
		_corpse_pool.append(c)      # read to the end of this call; nobody takes it before the next death
		_pop_way = c.way
		if c.t <= 0.0:
			break                   # never flew (popped inside the freeze): it is where it stood
		e.rotation = 0.0
		e.position = c.gpos
		e.radius = c.rad
		_pop_wall = c.wall
		return c.mid
	return e.chest()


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
## small shape leaning along the blow — solid ink, or the accent in its contour — a size too big
## for a frame, then drawn in and gone. No lines, no strokes: one swing, one big drawing, however
## many it hits.
func backing(pos: Vector2, dir: Vector2, r: float, col: Color = Pal.DARK) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	if _crowded(pos, r, 2):
		return
	var s := _shape(S_STAR, 0.075, _under_shapes, MAX_UNDER)
	s.a = pos + d * r * 0.1
	s.r = r * 0.86
	s.n = 7 if _burst_ok() else 5
	s.col = _op(col)
	s.b = d
	s.bias = 0.38 if d != Vector2.ZERO else 0.0
	s.deep = 0.46


## A power-up beat on a figure: a ring closes on it, lines rise, the body blinks once in `col`.
func buff(a: Actor, col: Color = Pal.DARK) -> void:
	if a == null:
		return
	burst(a.position, 78.0, col, Pal.LIGHT, 0.2, 0.62)
	for i in 3:
		# three touches of the brush upwards, none beside the other and none as long
		var x := (-21.0 if i == 0 else (17.0 if i == 1 else 4.0))
		var y0 := (-6.0 if i == 0 else (-22.0 if i == 1 else -58.0))
		line(a.position + Vector2(x, y0), a.position + Vector2(x * 1.3, y0 - (74.0 if i == 0 else (46.0 if i == 1 else 30.0))), col, (6.0 if i == 0 else 4.0), 0.14 + 0.03 * float(i))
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
## next to young ones fan out sideways, a frame gives birth to NUM_PER_FRAME of them and the field
## holds NUM_ALIVE (a crit is let in a little longer) — never a wall of numbers.
func number(pos: Vector2, amount: float, crit: bool = false, col: Color = Pal.DARK, size: int = 24) -> void:
	number_on(0, pos, amount, crit, col, size)


## The same, for a hit on a BODY (`who` = its instance id): every body has ONE running number (and
## one for its crits). A new hit within NUM_JOIN is added to it — it jumps back to its place over the
## body, pops again and counts up — so a fast or many-armed build shows one number per enemy that
## keeps growing, not a column of small ones. Feel.hit uses this.
## The look: the brush (G.font_title), white inside a thin ink outline (a job's accent keeps its colour),
## a crit gold and clearly bigger. Numbers born on one spot FAN OUT round it — straight up, then
## 30°, 60°, 90° to either side, each a step further out — so a stack opens like a hand of cards.
## `quiet` = a burn or a side hit: it is added to a number that is there, but never makes it jump or live longer, and it
## hardly ever writes its own.
func number_on(who: int, pos: Vector2, amount: float, crit: bool = false, col: Color = Pal.DARK, size: int = 24, quiet: bool = false) -> void:
	var amt := maxf(1.0, amount)
	var ink := Pal.CRIT if crit else (Pal.LIGHT if _is_ink(col) else _op(col))
	var speed := 150.0 if crit else 120.0
	# 1) add up: with the body's own running number, or with a young number on the same spot
	for i in range(_texts.size() - 1, -1, -1):
		var o := _texts[i]
		if not o.num or o.crit != crit or o.col != ink:
			continue
		var same := (who != 0 and o.who == who and o.t < NUM_JOIN) or (o.t < 0.11 and o.at.distance_squared_to(pos) < 900.0)
		if not same:
			continue
		o.amount += amt
		o.txt = str(int(round(o.amount)))
		o.size = maxi(o.size, _num_size(o.amount, crit, size))
		if o.t > 0.05 and not quiet:
			# it has settled: it comes back to its place over the body and pops again
			o.pos = Vector2(pos.x + o.lane, pos.y - o.up)
			if _on_hero(o.pos, _num_w(o), float(o.size)):
				var to := _num_place(pos, _num_w(o), float(o.size), crit, o)
				o.lane = to.x
				o.up = -to.y
				o.pos = pos + to
			o.vel = Vector2(o.lane * 1.3, -speed)
			o.t = 0.017
		o.at = pos
		if not quiet:
			o.life = maxf(o.life, o.t + (0.52 if crit else 0.4))
		return
	# 2) a frame only gives birth to so many
	if _num_frame != G.frame:
		_num_frame = G.frame
		_num_count = 0
		_num_crit = 0
	var there := 0
	for o in _texts:
		if o.num:
			there += 1
	if crit:
		_num_crit += 1
		if _num_crit + _num_count > NUM_PER_FRAME + 1 or there >= NUM_ALIVE + 2:
			return
	else:
		if there >= (NUM_QUIET if quiet else NUM_ALIVE):
			return
		if _num_count >= NUM_PER_FRAME:
			return
		_num_count += 1
	# 3) the fan: the first free place round the hit — straight up, then a step to either side,
	#    then further out — where it stands on no number that is already there, and not on the hero
	var fsize := _num_size(amt, crit, size)
	var off := _num_place(pos, float(str(int(round(amt))).length()) * float(fsize) * 0.6, float(fsize), crit)
	var reach := off.length()
	var dv := off / reach if reach > 0.5 else Vector2.UP
	var t := _text_new()
	t.num = true
	t.who = who
	t.amount = amt
	t.crit = crit
	t.txt = str(int(round(amt)))
	t.col = ink
	t.out = Pal.DARK
	t.size = fsize
	t.life = 0.54 if crit else 0.4
	t.at = pos
	t.lane = dv.x * reach
	t.up = -dv.y * reach
	t.pos = pos + dv * reach
	t.vel = dv * speed
	t.tilt = (-0.1 if dv.x < 0.0 else 0.1) if crit else dv.x * 0.12


## Where a new number goes: the first of the fan's places (0°, ±32°, ±62°, ±88° from straight up,
## then the same ring further out) whose box touches no young number's box and not the hero. `w`, `h`: its size;
## `but` = a number that is looking for a new place itself.
func _num_place(pos: Vector2, w: float, h: float, crit: bool, but: Txt = null) -> Vector2:
	var best := Vector2(0.0, -(18.0 if crit else 4.0))
	for ring in 2:
		for k in 7:
			var slot := int(float(k + 1) * 0.5)
			var ang := 0.54 * float(slot) * (1.0 if k % 2 == 1 else -1.0)
			var reach := (18.0 if crit else 4.0) + (30.0 + h * 0.35) * float(slot) + (h * 1.25 + 20.0) * float(ring)
			var c := Vector2(sin(ang), -cos(ang)) * reach
			if ring == 0 and k == 0:
				best = c
			if _on_hero(pos + c, w, h):
				continue
			var free := true
			for o in _texts:
				if not o.num or o.t > 0.34 or o == but:
					continue
				var ow := _num_w(o)
				var dx := absf(o.pos.x - (pos.x + c.x))
				var dy := absf(o.pos.y - (pos.y + c.y))
				if dx < (w + ow) * 0.5 and dy < (h + float(o.size)) * 0.42:
					free = false
					break
			if free:
				return c
	return best


static func _num_w(o: Txt) -> float:
	return float(o.txt.length()) * float(o.size) * 0.6


## Whether a number that stands at `at` (the middle of its foot) would be written across the hero.
func _on_hero(at: Vector2, w: float, h: float) -> bool:
	if world == null or world.player == null or world.player.dead:
		return false
	var hc := world.player.chest()
	var hx := world.player.to_world(world.player.j.p[Rig.J_HEAD]).x       # (he leans into a blow: his head is not over his chest)
	var side := 24.0 + w * 0.5
	return at.x > minf(hc.x, hx) - side and at.x < maxf(hc.x, hx) + side and at.y > hc.y - 72.0 and at.y - h * 0.75 < hc.y + 44.0


## Bigger damage reads bigger: growth shows in the numbers themselves. A crit is a third bigger
## again and gold. No number is ever as tall as the hero's head and hat: they are the small print of a hit.
func _num_size(amount: float, crit: bool, base: int) -> int:
	var k := 0.72 + 0.14 * log(maxf(amount, 1.0)) / log(10.0)
	return int(round(float(base) * clampf(k, 0.84, 1.2) * (1.34 if crit else 1.0) / 2.0)) * 2


## Floating label (막힘 ...): the brush, the same pop, solid ink (or its colour)
## with a thin light edge, no plate behind it. A label born on a young one stands
## clear above it instead of on top of it.
func text(pos: Vector2, txt: String, col: Color = Pal.DARK, size: int = 22, life: float = 0.8) -> void:
	# the same word said again on the same spot is the same word held a little longer — not a ladder of copies
	var same: Txt = null
	for o in _texts:
		if not o.num and o.t < o.life - 0.08 and absf(o.pos.x - pos.x) < 120.0 and absf(o.pos.y - pos.y) < 200.0 and o.txt == txt:
			same = o
			break
	var x := pos.x if same == null else same.pos.x
	var y := pos.y if same == null else same.pos.y
	var gap := float(size) * 1.25
	# never on the hero's body: a word over him stands above his head ...
	if world != null and world.player != null and not world.player.dead:
		var hc := world.player.chest()
		if absf(x - hc.x) < 84.0 and y > hc.y - 78.0 and y < hc.y + 56.0:
			y = hc.y - 88.0
	# ... and clear of the other young words and numbers: it stands above them
	for o in _texts:
		if o == same or o.t >= 0.45 or absf(o.pos.x - x) >= 120.0:
			continue
		var g := gap if not o.num else float(size + o.size) * 0.9
		if absf(o.pos.y - y) < g:
			y = o.pos.y - g
	# under the HUD strip there is no room to stack upward: there the words stack downward
	var top := Cfg.FIELD.position.y + float(size) * 1.3 + 6.0
	if y < top:
		y = maxf(pos.y, top)
		for o in _texts:
			if o != same and not o.num and o.t < 0.45 and absf(o.pos.x - x) < 120.0 and absf(maxf(o.pos.y, top) - y) < gap:
				y = maxf(o.pos.y, top) + gap
	if same != null:
		same.t = minf(same.t, 0.14)      # past its pop: it is held, not popped again
		same.vel = Vector2.ZERO
		same.pos.y = y
		return
	var t := _text_new()
	t.num = false
	t.crit = false
	t.txt = txt
	t.col = _op(col)
	t.out = Pal.LIGHT if col.get_luminance() < 0.6 else Pal.DARK
	t.size = size
	t.life = clampf(life, 0.3, 0.9)
	t.pos = Vector2(pos.x, y)
	t.at = t.pos
	t.vel = Vector2(0.0, -70.0)
	if y < top + 96.0:
		t.vel = Vector2.ZERO         # right under the HUD strip a word stands still: floating up, it would run into the others held at the line
	t.tilt = 0.0


func _text_new() -> Txt:
	var t: Txt
	if _texts.size() >= MAX_TEXTS:
		t = _texts[0]
		_texts.remove_at(0)
	elif _text_pool.is_empty():
		t = Txt.new()
	else:
		# as blank as a new one: whoever asked for it sets only what it needs
		t = _text_pool.pop_back()
		t.pos = Vector2.ZERO
		t.vel = Vector2.ZERO
		t.txt = ""
		t.col = Color()
		t.out = Color()
		t.size = 0
		t.life = 0.0
		t.num = false
		t.amount = 0.0
		t.crit = false
		t.tilt = 0.0
		t.at = Vector2.ZERO
	t.t = 0.0
	t.born = G.frame
	t.who = 0
	t.lane = 0.0
	t.up = 0.0
	_texts.append(t)
	_wake(_text)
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
	elif not _ghost_pool.is_empty():
		g = _ghost_pool.pop_back()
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
	_wake(_top)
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


## THE BUDGET OF FROZEN TIME. A freeze is what makes one hit land — and what makes a crowd fight
## feel like wading when every hit asks for one. So the kit keeps a bank: every frozen frame is
## paid into it, and it drains at FREEZE_PER_SEC. While it stands above FREEZE_BANK a new freeze is
## refused (a heavy one, >= 0.05 s, may overdraw to 1.6 x: light hits give way first). In a long
## crowd fight the picture therefore stands still for about FREEZE_PER_SEC of the time — five
## frames in sixty — while a single big hit after a quiet moment still gets every frame it asks
## for. `bypass` (a boss's death, the finisher, the hero's own hurt) is never refused.
const FREEZE_PER_SEC := 0.085
const FREEZE_BANK := 0.1
var _freeze_bank: float = 0.0


func hitstop(sec: float, bypass: bool = false) -> void:
	if not bypass:
		var room := FREEZE_BANK * (1.6 if sec >= 0.05 else 1.0) - _freeze_bank
		if room <= 0.0:
			return
		sec = minf(sec, room + 0.017)
	world.add_hitstop(sec, bypass)


## THE FINISHER — the heaviest beat of the kit, for the blow that ends a round (the round track
## calls it for a round's last kill). Everything the kit has, once: a hard freeze outside the
## budget, the graphic frame, slow motion out of it, the biggest burst there is (white in its
## contour with a gold heart, thrown along `dir`), two strokes whipped round it, lines all round,
## marks in from the edge of the field, the camera thrown and punched in.
func finisher(pos: Vector2, dir: Vector2) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	# its heart stays inside the field: a last kill at the very edge is drawn a step inward
	var fr := Cfg.FIELD.grow(-140.0)
	if fr.size.x > 0.0 and fr.size.y > 0.0:
		pos = Vector2(clampf(pos.x, fr.position.x, fr.end.x), clampf(pos.y, fr.position.y, fr.end.y))
	_imp_last = -9.0                     # the finisher always gets its frame ...
	Feel._frame_rt = G.rt                # ... and the skill that is still landing none on top of it
	impact_frame(3, pos, d)
	hitstop(0.2, true)
	slowmo(0.3, 0.34)
	kick(d if d != Vector2.ZERO else Vector2.DOWN, 24.0, true)
	zoom_punch(0.09)
	_note_impact(pos)
	var s := _shape(S_STAR, 0.17, _under_shapes, MAX_UNDER)
	s.a = pos + d * 16.0
	s.r = 168.0
	s.n = 13
	s.col = Pal.DARK
	s.col2 = Pal.LIGHT
	s.b = d
	s.bias = 0.34 if d != Vector2.ZERO else 0.0
	s.two = true
	s.solid = 0.05
	s.deep = 0.46
	s.heart = true
	s.hcol = Pal.CRIT
	s.wild = 0.55
	var rg := _ring(pos, 120.0, 285.0, 0.17, Pal.DARK, 9.0, 1.0)
	rg.hold = true
	rg.b = d
	var l := _shape(S_LINES, 0.15, _shapes, MAX_SHAPES)
	l.a = pos
	l.b = d if d != Vector2.ZERO else Vector2.RIGHT
	l.arc = PI
	l.r = 176.0
	l.n = 11
	l.col = Pal.DARK
	l.w = 9.0
	_flash_col = Pal.DARK
	_flash_a = 1.0
	_flash_t = 3.0 / 60.0
	_wake(_top)
	shards(pos, 9, Pal.DARK, 620.0, 13.0)
	Sfx.play(&"kill_big", 1.0, 0.86)
	Feel.buzz(34, true)


func slowmo(scale: float, real_sec: float) -> void:
	world.add_slowmo(scale, real_sec)


func zoom_punch(amount: float = 0.04) -> void:
	_punch = maxf(_punch, amount)


## A hard one-beat accent for a big moment (1–4 frames, no fade): short fat marks drawn in from
## the edge of the field in `col` (white reads as ink on the white field), and a small punch of the
## camera. It used to be a see-through sheet over the whole picture; the kit draws nothing
## see-through and nothing over the fight any more.
func flash(col: Color = Pal.LIGHT, alpha: float = 0.6, dur: float = 0.1) -> void:
	if Save.reduce_fx:
		return
	_flash_col = Pal.DARK if col.get_luminance() > 0.8 else _op(col)
	_flash_a = clampf(alpha, 0.0, 1.0)
	_flash_t = clampf(round(dur * 60.0 * 0.4), 1.0, 4.0) / 60.0
	_wake(_top)
	zoom_punch(0.012 + 0.02 * _flash_a)


## The hero was hurt: red TEETH bite in from all four edges of the screen on the frame of the
## blow, are held for two frames and pull back out — a jagged comic frame round the whole picture,
## flat red, no tint over the play field. Bigger teeth for a big hit.
func hurt_wash(big: bool = false) -> void:
	_edge_big = big
	_edge_dur = 0.22 if big else 0.16
	_edge_t = _edge_dur
	_wake(_top)
	_seed += 1
	_edge_seed = _seed * 7919


## The hero's own impact frame (a big hit taken): the same graphic frame as impact_frame(), with
## the focus lines in Pal.HURT instead of white.
func hurt_frame(frames: int = 2, at: Vector2 = Vector2.INF, dir: Vector2 = Vector2.ZERO) -> void:
	_imp_start(frames, at, dir, Pal.HURT)


## IMPACT FRAME — 1 to 3 frames where the picture goes graphic: the court turns black, every
## figure and effect turns white, the bodies that were just struck turn black inside their white
## bursts, and focus lines close in on the hit. Every one of its frames is its own drawing: the
## lines are redrawn and stand closer to the hit each time, so even two frames MOVE. A cast that clears
## a group and an elite's death get one (Feel.auto_frame, never closer than Feel.FRAME_GAP to the last); called
## directly only for a scene that comes once: the last blow of a round (finisher), an awakening, a boss, his own death.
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
	_wake(_top)


## Kept so old content keeps running: the look has no vignette, no letterbox bars and no dim haze.
func vignette(_amount: float = 0.35, _decay: float = 2.5) -> void:
	pass


func letterbox(_on: bool) -> void:
	pass


func dim(_amount: float) -> void:
	pass


# --- update --------------------------------------------------------------------------------------------

func tick(dt: float, rdt: float) -> void:
	Feel.buzz_tick()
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
		_age(_lanes, dt, rdt)
		_tick_texts(dt, rdt)
		for i in range(_ghosts.size() - 1, -1, -1):
			var g := _ghosts[i]
			g.t += dt
			if g.t >= g.life:
				_ghosts.remove_at(i)
				_ghost_pool.append(g)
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
	if world.frozen:
		_freeze_bank = minf(_freeze_bank + rdt, FREEZE_BANK * 2.2)
	if not world.paused:
		_freeze_bank = maxf(0.0, _freeze_bank - FREEZE_PER_SEC * rdt)
	_tick_impact_frame(rdt)
	_queue_layers()


## WHICH LAYERS NEED A NEW DRAWING. A layer keeps its last drawing for free, so it is drawn again
## only when what it shows can have changed:
##   live      the world is not paused (pause menu, cards), or one of the real-time marks is up
##             (flash, bites, rush lines, impact frame). On a paused sheet nothing moves, so nothing
##             is drawn again.
##   content   a live layer with nothing on it is not drawn either — after one last drawing that
##             wipes what it showed (Layer.drew).
## The ground layer also shows the world's own marks (warnings, shockwaves, pickups, the marks under
## airborne and arriving bodies): it is drawn on every live frame, and when their number changed.
## Whatever adds to a layer outside this tick (an emitter called by the UI, clear()) wakes it itself:
## see _wake().
func _queue_layers() -> void:
	var mark := _flash_t > 0.0 or _edge_t > 0.0 or _speed_t > 0.0
	var live := not world.paused or mark or _imp_on
	var gsig := world.telegraphs.size() + 31 * world.rings.size() + 977 * world.orbs.size() + 6151 * world.pools.size() \
		+ 7919 * (_ground_shapes.size() + _lanes.size()) + 104729 * world.enemies.size()
	if live or gsig != _ground_sig:
		_ground.queue_redraw()
	_ground_sig = gsig
	if _imp_on or _back.drew:
		_back.queue_redraw()
	if live and (_under.drew or not _under_shapes.is_empty()):
		_under.queue_redraw()
	if _top == null:
		return
	if live and (_top.drew or mark or not (_shapes.is_empty() and _parts.is_empty() and _ghosts.is_empty())):
		_top.queue_redraw()
	elif _top_marks:
		# paused, and the flash / bites / rush lines of its last drawing have run out since (their
		# clocks are real time): one more drawing takes them off the held picture
		_top.queue_redraw()
	if live and (_text.drew or not _texts.is_empty()):
		_text.queue_redraw()


## Something was put on (or taken off) a layer outside tick(): draw it this frame.
func _wake(l: Layer) -> void:
	if l != null:
		l.queue_redraw()


func _wake_all() -> void:
	_wake(_ground)
	_wake(_back)
	_wake(_under)
	_wake(_top)
	_wake(_text)


## True when no real-time screen feel is running (shake, zoom punch, flash, edge, speed lines, the
## impact frame).
func still() -> bool:
	return _cam == Vector2.ZERO and _cam_v == Vector2.ZERO and _punch == 0.0 and _flash_t <= 0.0 \
		and _edge_t <= 0.0 and _speed_t <= 0.0 and _imp_t <= 0.0 and not _imp_on and _warm == null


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
		if s.k == S_MARK:
			if not frozen and s.rt - s.solid > OPEN_MAX:
				s.t = maxf(s.t, s.life - MARK_REL)
		elif s.k == S_STAR and s.two and s.mode != M_SHUT and not frozen and s.rt - s.solid > OPEN_MAX:
			# a burst that has stood open long enough lets go as soon as the world moves: however
			# long the hold was, the release comes with the first moving frame, never frames later
			s.t = maxf(s.t, s.life - minf(0.05, s.life * 0.45))
		elif s.k == S_SLASH and not frozen and s.rt > SLASH_MAX:
			# the same for a swing's smear: a freeze holds it, and when the world moves it is gone
			# in two drawings — it does not thin away behind the action
			s.t = maxf(s.t, s.life * 0.72)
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


func _tick_texts(dt: float, rdt: float) -> void:
	var hx := 0.0
	var hy := INF
	if world != null and world.player != null and not world.player.dead:
		var hc := world.player.chest()
		hx = hc.x
		hy = hc.y
	for i in range(_texts.size() - 1, -1, -1):
		var t := _texts[i]
		t.t += dt
		t.pos += t.vel * dt
		t.vel *= maxf(0.0, 1.0 - 6.0 * dt)
		# a word never rests on the hero: when he walks into one, it lifts clear above his head
		if not t.num and absf(t.pos.x - hx) < 84.0 and t.pos.y > hy - 78.0 and t.pos.y < hy + 56.0:
			t.pos.y = maxf(hy - 88.0, t.pos.y - 900.0 * dt)
		elif t.num and _on_hero(t.pos, _num_w(t), float(t.size)):
			t.pos.x += (700.0 if t.pos.x >= hx else -700.0) * rdt       # (a number slips off him to the side it is on, through a freeze too)
		if t.t >= t.life:
			_texts.remove_at(i)
			_text_pool.append(t)


func _tick_corpses(dt: float, rdt: float) -> void:
	for i in range(_corpses.size() - 1, -1, -1):
		var c := _corpses[i]
		if not is_instance_valid(c.e) or c.e.is_queued_for_deletion():
			_corpses.remove_at(i)
			c.e = null
			_corpse_pool.append(c)
			continue
		if not c.live:
			c.live = true
			if c.loud:
				c.e.tone_hold(Pal.ENEMY)
			else:
				c.e.tone_off()
		if world.frozen:
			continue                # the killing blow holds the body where it was struck
		var e := c.e
		if c.t <= 0.0:
			# it leaves: no more shiver, no ground mark under a node that is about to be carried,
			# and it is drawn over the bodies still standing
			e.jitter = 0.0
			e.radius = 0.0
			e.z_index = 1
		e.blink_step(rdt)           # a dying body no longer runs its own blink clock
		c.t += dt
		if c.loud and c.t > 0.03:
			# it leaves as a slap of its own ink; then you see who it was: his face squeezed shut, his line thick and torn
			c.loud = false
			e.tone_off()
		# along the floor: it leaves at the speed of the knock and is still moving when it pops
		var sp := c.vel.length()
		if sp > 0.001:
			c.gpos += c.vel * dt
			c.vel *= maxf(0.0, sp - CORPSE_DECEL * dt) / sp
			var inside := Mx.clamp_to_rect(c.gpos, Cfg.ARENA, Cfg.ARENA_PAD)
			if inside != c.gpos:
				if sp > CORPSE_SLAM and c.wall == Vector2.ZERO:
					# into the wall: it bursts against it, now
					c.wall = (inside - c.gpos).normalized()
					e.dying_t = maxf(e.dying_t, 1.0)
				c.gpos = inside
				c.vel = Vector2.ZERO
		var k := minf(c.t / CORPSE_FLY, 1.0)
		var fast := 1.0 - k
		var th := c.lie * Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, c.t / 0.04)) + c.spin * c.t
		var lift := c.z0 + c.lift * (1.0 - fast * fast)
		# the smear: long and thin while it is fast, back to its own shape as it slows ...
		var sq := Vector2(1.0 - 0.24 * fast, 1.0 + 0.5 * fast)
		if e.dying_t >= 0.15 - 0.036:
			sq = Vector2(1.3, 1.3)  # ... and its last two frames it SWELLS: the pop is coming
		var a := c.hc * sq.y
		c.mid = c.gpos + Vector2(0.0, -c.hc - lift)
		e.squash = sq
		e.z = 0.0
		e.rotation = th
		# the node turns about its feet; carried like this, the body turns about its own middle
		e.position = c.mid + Vector2(-a * sin(th), a * cos(th))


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
	_wake(_back)
	_imp_swapped.clear()
	var white := Actor.flat_mat(Pal.LIGHT)
	_under.material = white
	if _top != null:
		_top.material = white
	if world != null and world.player != null:
		world.player.stand_show(false)
	_imp_paint()


## Paint every body on the sheet for the graphic frame: white, and black for the ones in the first
## beat of their hit blink (the struck ones, inside their white bursts). A body outside the sheet
## (under the buttons) keeps its own colours: the field outside the sheet is still white.
func _imp_paint() -> void:
	if world == null or world.ents == null:
		return
	var white := Actor.flat_mat(Pal.LIGHT)
	var sh := _sheet().grow(24.0)
	for n in world.ents.get_children():
		if n is Actor:
			var a := n as Actor
			if not a._force_on and sh.has_point(a.position):
				a.tone_force(true, Pal.DARK if a.struck() else Pal.LIGHT)
		elif n is Node2D:
			var ci := n as Node2D
			if ci.material != white and sh.has_point(ci.position):
				_imp_swapped.append([ci, ci.material])
				ci.material = white


func _imp_end() -> void:
	_imp_on = false
	var base := Ink.mat()
	_under.material = base
	if _top != null:
		_top.material = base
	if world != null and world.player != null:
		world.player.stand_show(world.stage > 0)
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
			for s in _ground_shapes:
				_draw_shape(ci, s)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			world.draw_ground(ci)                # last: nobody's drawing on the floor may lie over a red warning
		L_BACK:
			_back.drew = _imp_on
			if _imp_on:
				_draw_impact_backdrop(ci)
		L_UNDER:
			_under.drew = not _under_shapes.is_empty()
			for s in _under_shapes:
				_draw_shape(ci, s)
		L_TOP:
			_top_marks = _flash_t > 0.0 or _edge_t > 0.0 or _speed_t > 0.0
			_top.drew = _top_marks or not (_shapes.is_empty() and _parts.is_empty() and _ghosts.is_empty())
			_draw_top(ci)
		L_TEXT:
			_text.drew = not _texts.is_empty()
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
			P_FRAG:
				# a broken bit of it, paper on its face and a black edge (one is in its colour, one all ink). It keeps
				# its size and its weight to its last frame — it is there, and then it is not
				Brush.put(ci, A_CHIP, p.no, 0, p.pos, Mx.dir(p.rot) if p.no < 4 else p.vel.normalized(), (p.len + p.size) * 0.5, _op(p.col), _pen(p.col))
	if _speed_t > 0.0:
		_draw_rush(ci, Pal.DARK, 96.0 * minf(1.0, _speed_t / _speed_dur * 3.0), 10.0)
	if _flash_t > 0.0:
		_draw_rush(ci, _flash_col, 60.0 + 70.0 * _flash_a, 13.0)
	if _edge_t > 0.0:
		_draw_bites(ci)


## The wake of a thrown body (see wake()).
func _draw_wake(ci: CanvasItem, s: Shape, u: float) -> void:
	if s.follow == null or not is_instance_valid(s.follow):
		return
	var body := s.follow as Actor
	var cur := body.position
	var mid := Vector2(0.0, -s.r * 0.5 - body.z)
	if body.dead:
		# a body in flight is carried about its middle (see _tick_corpses): the lines follow the flight
		for c in _corpses:
			if c.e == body and c.t > 0.0:
				cur = c.gpos
				mid = c.mid - c.gpos
				break
	var mv := cur - s.a
	var dist := mv.length()
	if dist < 16.0:
		return
	var d := mv / dist
	var nr := d.orthogonal()
	var gap := lerpf(s.r2 * 0.95, s.r * 0.3, absf(d.x))      # stacked up the body for a side throw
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
		Brush.line(ci, A_STREAK, i, 0, p0, p1, s.w * (1.5 if i == 1 else 1.15) * (1.0 - 0.2 * u), s.col, Brush.FLAT)


## Kicked-up dust: a torn lick along the floor the way it is thrown and a short one the other way; without a way
## of its own two unlike ones, to both sides. Three drawings: thrown, torn, hairs and grit.
func _draw_cloud(ci: CanvasItem, s: Shape, u: float) -> void:
	var f := 0 if u < 0.3 else (1 if u < 0.68 else 2)
	var r := s.r * 0.86
	var side := (1.0 if s.b.x > 0.0 else -1.0) if absf(s.b.x) > 0.01 else (1.0 if s.seed % 2 == 0 else -1.0)
	var one := s.b != Vector2.ZERO
	# it lies on the floor: thrown up or down the court it leans that way, it is never stood on its end
	var ax := Vector2(side, clampf(s.b.normalized().y, -0.7, 0.7) * 0.6).normalized() if one else Vector2(side, 0.0)
	var pen := _pen(s.col)
	Brush.stamp(ci, A_DUST, f, s.seed % 5, s.a, ax * r, Vector2(0.0, r), Pal.LIGHT, pen)
	if s.n > 2 and (not one or f < 2):
		var q := r * (0.46 if one else 0.78)
		Brush.stamp(ci, A_DUST, f, s.seed % 5 + 1, s.a - ax * r * 0.3, ax * -q, Vector2(0.0, q), Pal.LIGHT, pen)


## Numbers and labels are rasterised about twice as big as they are and drawn back down: the camera shows the field enlarged, and a
## glyph rasterised at its nominal size came out soft. Only at these three sizes: every size is a set of glyph pages of its own
## (1-2 MB, and a hitch when it is first used). [up to this size, rasterised at, its edge]
const TXT_SETS: Array[Vector3i] = [Vector3i(22, 40, 10), Vector3i(34, 64, 12), Vector3i(999, 112, 15)]


func _draw_texts(ci: CanvasItem) -> void:
	var font := G.font_title
	var f := Cfg.FIELD
	for t in _texts:
		var g := TXT_SETS[0] if t.size <= TXT_SETS[0].x else (TXT_SETS[1] if t.size <= TXT_SETS[1].x else TXT_SETS[2])
		var fs := g.y
		var inv := float(t.size) / float(fs)
		var pop := 0.55 + 0.75 * Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, t.t / 0.05))
		if t.t > 0.05:
			pop = 1.3 - 0.3 * Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, (t.t - 0.05) / 0.08))
		var shut := clampf((t.life - t.t) / 0.07, 0.0, 1.0)
		var w := font.get_string_size(t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var half := w * inv * 0.5 + 8.0
		# numbers and labels stay inside the keep-clear field: under the HUD strip, off the edges
		var at := Vector2(clampf(t.pos.x, f.position.x + half, maxf(f.end.x - half, f.position.x + half)), maxf(t.pos.y, f.position.y + float(t.size) * 1.3 + 6.0))
		ci.draw_set_transform(at, t.tilt, Vector2(pop * (0.6 + 0.4 * shut), pop * shut) * inv)
		ci.draw_string_outline(font, Vector2(-w * 0.5, 0.0), t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, g.z, t.out)
		ci.draw_string(font, Vector2(-w * 0.5, 0.0), t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, t.col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_shape(ci: CanvasItem, s: Shape) -> void:
	if s.hold:
		return
	var u := clampf(s.t / s.life, 0.0, 1.0)
	if s.col.a < 1.0:
		s.col.a = 1.0            # the kit draws nothing see-through
	match s.k:
		S_SLASH:
			var pos := s.a
			if s.follow != null and is_instance_valid(s.follow):
				pos = s.follow.position + s.off
			var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, (u + 0.1) / 0.42))
			# the tail is eaten up to the head by 0.85 of the life: the last drawings are a short FAT
			# piece at the head, never a long sliver along the whole path
			var tail := 0.62 * pow(clampf((u - 0.3) / 0.7, 0.0, 1.0), 1.3)
			var a0 := s.ang - s.arc * 0.5 * s.sweep
			var from := a0 + s.arc * tail * s.sweep
			var to := a0 + s.arc * head * s.sweep
			# four drawings: the loaded brush, its inside dry, split into hairs, wisps. A size too fat
			# on its first frames (the smear), then it settles
			var punch := 1.0 - minf(1.0, u / 0.3)
			var thick := s.w * (1.0 + 0.4 * punch - 0.12 * u * u)
			var rad := s.r * (1.0 + 0.06 * punch)
			var f := 0 if u < 0.3 else (1 if u < 0.55 else (2 if u < 0.8 else 3))
			var over := thick * 1.22
			Brush.arc(ci, s.art if s.art != null else A_SWING, f, s.seed % 5, pos, rad - thick * 0.44, from, to, over, s.col, s.squash, _pen(s.col))
		S_RIBBON:
			_draw_ribbon(ci, s, u)
		S_RING:
			_draw_ring(ci, s, u)
		S_THRUST:
			var grow := lerpf(0.5, 1.0, minf(1.0, u / 0.2))
			var tip := s.a.lerp(s.b, grow)
			var back := s.a.lerp(tip, Mx.ease(Mx.E.IN_QUAD, u))
			if s.art != null:
				Brush.line(ci, s.art, 0 if u < 0.45 else 1, s.seed % 5, back, tip, s.w * 1.35 * (1.0 - 0.25 * u), s.col)
			else:
				# four drawings: the wedge, split down its middle, torn lengths, the point flies on
				Brush.line(ci, A_THRUST, 0 if u < 0.42 else (1 if u < 0.64 else (2 if u < 0.84 else 3)), s.seed % 5, s.a.lerp(back, 0.7), tip, s.w * 1.7, s.col, _pen(s.col))
		S_LINE:
			# held, then the tail runs up to the head: it gets shorter, never thinner than a line
			var k := 0.0 if u < 0.3 else Mx.ease(Mx.E.IN_QUAD, (u - 0.3) / 0.7)
			Brush.line(ci, A_STREAK, s.seed % 3, 0, s.a.lerp(s.b, k), s.b, maxf(s.w * 1.5 * (1.0 - 0.3 * k), 3.4), s.col, Brush.FLAT)
		S_CUT:
			# the flash of the blade a size too long and too fat, the wound, then it closes
			var flash_k := 1.0 - minf(1.0, u / 0.3)
			var mid := s.a.lerp(s.b, 0.5)
			var half := (s.b - s.a) * 0.5 * (1.0 + 0.3 * flash_k)
			var cw := maxf(s.w, 7.0) * (2.0 + 0.7 * flash_k)
			Brush.line(ci, s.art if s.art != null else A_CUT, 0 if u < 0.34 else (1 if u < 0.68 else 2), s.seed % 5, mid - half, mid + half, cw, s.col)
		S_BOLT:
			_draw_bolt(ci, s, u)
		S_STAR:
			_draw_star(ci, s, u)
		S_MARK:
			draw_mark(ci, s)
		S_LINES:
			_draw_speed_lines(ci, s, u)
		S_CLOUD:
			_draw_cloud(ci, s, u)
		S_PLAY, S_PLAY_LINE, S_PLAY_ARC:
			var fr := mini(s.n + int(u * float(s.art.frames - s.n)), s.art.frames - 1)
			var big := 1.0 + s.wild * u
			var by := s.follow.position - s.off if s.follow != null and is_instance_valid(s.follow) else Vector2.ZERO
			if s.k == S_PLAY:
				Brush.put(ci, s.art, fr, s.seed, s.a + by, s.b, s.r * big, s.col, s.mode, s.squash, s.flip == 1)
			elif s.k == S_PLAY_LINE:
				Brush.line(ci, s.art, fr, s.seed, s.a + by, s.b + by, s.w * big, s.col, s.mode)
			else:
				Brush.arc(ci, s.art, fr, s.seed, s.a + by, s.r * big, s.ang, s.arc, s.w, s.col, s.squash, s.mode)
		S_FOOT:
			if s.art != null:
				Brush.put(ci, s.art, 0 if u < 0.28 else (1 if u < 0.68 else 2), s.seed, s.a, s.b, s.r, s.col, Brush.PLAIN, 1.0, s.b.x < 0.0)
		S_WAKE:
			_draw_wake(ci, s, u)
		S_CUSTOM:
			if s.fn.is_valid():
				s.fn.call(ci, u)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A burst — the kit's one impact drawing, in three DIFFERENT drawings and gone (never one shape
## scaling). The contour is always ink; the inside is white, a crit's gold or the job's accent:
##   CONTACT   a frame or two of one small, tight shape thrown forward (real time, on top of the
##             life) — solid ink, or the accent inside its contour: the frame the struck body
##             stands white on;
##   FULL      the whole shape: uneven lobes inside an even contour, punched out a little too big
##             and settling; an accent (or a crit) opens a second, lighter drawing in its middle.
##             It keeps opening through a freeze — bodies hold, the drawing does not;
##   BREAK-UP  the shape is gone and its long lobes leave as separate petals along the blow.
## One-tone shapes (star(), backing()) are a single drawing: too big, to size, held, drawn in.
## M_SHUT is the kill puff (see _draw_puff).
func _draw_star(ci: CanvasItem, s: Shape, u: float) -> void:
	var pen := _pen(s.col)
	var ink := Pal.ENEMY if pen == Brush.FOE else Pal.DARK
	var accent := not _is_ink(s.col)
	var way := s.b if s.b != Vector2.ZERO else Mx.dir(float(s.seed % 628) / 100.0)
	var hand := s.seed % 7
	var flip := s.seed % 2 == 0
	if not s.two:
		# one small tone: a size too big, held, drawn in
		var k := 1.0 if u < 0.4 else 1.0 - 0.5 * Mx.ease(Mx.E.IN_QUAD, (u - 0.4) / 0.6)
		if u < 0.18:
			k = 1.2 - 0.2 * (u / 0.18)
		# four drawings: a dab, it bites open, it is dragged apart, crumbs (a white one keeps its ink contour)
		var fr := 0 if u < 0.2 else (1 if u < 0.58 else (2 if u < 0.82 else 3))
		var pale := s.clear and not accent
		Brush.put(ci, A_PIP, fr, hand, s.a, way, s.r * 0.92 * lerpf(1.0, k, 0.5), Pal.LIGHT if pale else s.col, pen if accent or pale else Brush.FLAT, s.squash, flip)
		return
	if s.mode == M_SHUT:
		_draw_puff(ci, s)
		return
	if s.mode == M_BOOM:
		_draw_boom(ci, s, u)
		return
	var bloom := s.mode == M_BLOOM
	var art := A_BLOOM if bloom else A_BURST
	var fill := s.col if accent else s.col2
	var mode := Brush.GOLD if s.hcol == Pal.CRIT else pen
	if s.solid > 0.0 and s.rt <= s.solid and not (s.clear and not accent):
		Brush.put(ci, art, 0, hand, s.a, way, s.r * (1.0 if bloom else 1.12), s.col if accent else ink, pen if accent else Brush.FLAT, s.squash, flip)
		return
	var rel := minf(0.066, s.life * 0.6)
	var left := s.life - s.t
	if left < rel:
		# it is gone; its points fly on along the blow, first as torn strokes, then as scraps
		var q := clampf(1.0 - left / rel, 0.0, 1.0)
		Brush.put(ci, art, 3 if q < 0.5 else 4, hand, s.a + s.b * (s.r * 0.16 * q), way, s.r * (1.02 + 0.16 * q + s.wild), fill if accent else ink, pen, s.squash, flip)
		return
	# the punch runs on REAL time: it plays at full speed through a freeze, and a burst that is held
	# open is drawn anew every STAR_BOIL seconds
	var ot := maxf(s.rt - s.solid, 0.0)
	var grow := 0.86 + 0.2 * Mx.ease(Mx.E.OUT_BACK, minf(1.0, ot / 0.05))
	Brush.put(ci, art, 1 + int(ot / STAR_BOIL) % 2, hand, s.a, way, s.r * grow, fill, mode, s.squash, flip)


## An explosion: flash, fire, smoke closing round the fire, the smoke parts, the last puffs.
func _draw_boom(ci: CanvasItem, s: Shape, u: float) -> void:
	var f := 0
	if s.rt > s.solid:
		f = 1 if s.rt < s.solid + 0.05 and u < 0.3 else (2 if u < 0.46 else (3 if u < 0.74 else 4))
	var pen := _pen(s.col)
	var col := s.col if not _is_ink(s.col) else ((Pal.ENEMY if pen == Brush.FOE else Pal.DARK) if f == 0 else Pal.LIGHT)
	var k := (0.9 + 0.1 * minf(1.0, s.rt / 0.05)) * (1.0 + 0.1 * Mx.ease(Mx.E.OUT_QUAD, u))
	Brush.put(ci, A_BOOM, f, s.seed % 7, s.a + Vector2(0.0, -s.r * 0.14 * u), Vector2.RIGHT, s.r * 0.86 * k, col, pen, lerpf(1.0, s.squash, 0.6), false)


## The kill (see pop()): a slap of ink, it bursts, the pieces turn over, further, the last of them. Every drawing is
## put further along the blow, the more so the harder the body was overkilled. Born on the hero it has no black slap.
func _draw_puff(ci: CanvasItem, s: Shape) -> void:
	var u := s.t / maxf(s.life, 0.001)
	var f := 0 if u < 0.12 else (1 if u < 0.34 else (2 if u < 0.56 else (3 if u < 0.79 else 4)))
	if s.clear and f == 0:
		f = 1
	var on := s.r * (-0.12 + (0.34 + 0.4 * s.wild) * (1.0 - (1.0 - u) * (1.0 - u)))
	Brush.put(ci, s.art, f, s.seed % 6, s.a + s.b * on, s.b, s.r * (0.72 + 0.1 * u), s.col)


## Legacy name: one flat burst shape (kept for content that draws its own; `fat` > 1.3 = round lobes).
func _star_body(ci: CanvasItem, c: Vector2, r: float, n: int, sd: int, col: Color, dir: Vector2, bias: float, fat: float, sq: float, _inset: float = 0.0, _flip: int = 0) -> void:
	_blob(ci, c, r, n, sd, 0.5, 1.0 if fat > 1.3 else 0.0, dir, bias, sq, col, col, 0.0)


## Ring: never a ruled circle. Two or three BRUSH STROKES thrown round the centre — each one thin
## at its tail and fat at its head, no two the same length — that whip outward fast (nearly all the
## way in the first third of the life), swirl a little, and then run out tail first. Bold to the
## last frame.
func _draw_ring(ci: CanvasItem, s: Shape, u: float) -> void:
	var e := Mx.ease(Mx.E.OUT_QUINT, u)
	var rr := lerpf(s.r, s.r2, e)
	if rr < 1.5:
		return
	# the bigger it gets the more pieces it breaks into, none as long as the next, some missing, none quite where the
	# circle would be: a wave that runs out over the floor, four drawings of it, and never a circle
	var big := maxf(s.r, s.r2)
	var n := 3 if big < 60.0 else (4 if big < 170.0 else (6 if big < 320.0 else 8))
	var w := maxf(s.w, 3.6) * 2.9 * (1.0 - 0.25 * u)
	var fr := 0 if u < 0.34 else (1 if u < 0.62 else (2 if u < 0.84 else 3))
	var run := clampf((u - 0.12) / 0.88, 0.0, 1.0)
	var mode := Brush.FLAT if _is_ink(s.col) else _pen(s.col)
	var sd := s.seed
	var ph := float(sd % 628) / 100.0 + 0.8 * e
	var lean := s.b != Vector2.ZERO
	var dang := s.b.angle() if lean else 0.0
	for i in n:
		sd = _lcg(sd)
		var f := 0.5 + 0.9 * float(sd % 100) / 100.0
		sd = _lcg(sd)
		var jit := float(sd % 100) / 100.0 - 0.5
		if not lean and i > 0 and sd % 4 == 0:
			continue                     # here it did not reach the paper
		var span := minf(TAU / float(n) * 0.7 * f, 0.92) * (1.0 - 0.72 * run) if not lean else TAU / 3.0 * 0.66 * f * (1.0 - 0.72 * run)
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
			Brush.arc(ci, A_WAVE, fr, sd % 3, s.a, rr, mid - sp * 0.55 * way, mid + sp * 0.45 * way, w * (1.0 + 0.4 * f), s.col, s.squash, mode)
		else:
			var head := ph + TAU * (float(i) + 0.55 * jit) / float(n)
			# not all of it is equally far
			Brush.arc(ci, A_WAVE, fr, sd % 3, s.a, rr * (0.96 + 0.2 * jit), head - span, head, w * (1.0 + 0.4 * f), s.col, s.squash, mode)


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
	var sh := _sheet()                   # the field as it stands on screen now, shake and punch included
	var at := base
	for i in s.n:
		sd = _lcg(sd)
		var slot := (float(i) + 0.5) / float(s.n) * 2.0 - 1.0
		var ang := base + slot * s.arc + (float(sd % 100) / 100.0 - 0.5) * 0.16
		var fat := 1.0
		if round:
			# all round they come in heaps of three off one brush, close together, then a wide gap: the first of a heap is the
			# long fat one, the others are what ran beside it
			var j := float(sd % 100) / 100.0
			at += TAU / float(s.n) * (0.3 + 0.3 * j if i % 3 != 0 else 1.65 + 0.7 * j)
			ang = at
			fat = 1.75 if i % 3 == 0 else (0.95 if i % 3 == 1 else 0.6)
		sd = _lcg(sd)
		var ln := s.r * (1.25 + 1.05 * float(sd % 100) / 100.0) * ((1.15 if i % 3 == 0 else 0.7) if round else 1.0 - 0.35 * absf(slot))
		sd = _lcg(sd)
		var r0 := s.r * (0.55 + 0.35 * float(sd % 100) / 100.0)
		var d := Mx.dir(ang)
		# a line ends inside the field: it never runs under the HUD strip or onto the buttons
		var far := _ray_rect(s.a, d, sh) - s.w * 0.5 - 2.0
		var p0 := s.a + d * minf(r0 + ln * (tail * 0.92 + fly), far)
		var p1 := s.a + d * minf(r0 + ln * (1.0 + fly), far)
		if p0.distance_squared_to(p1) < 36.0:
			continue
		if round and i % 3 == 0:
			Brush.line(ci, A_GUSH, sd % 3, 0, p1, p0, s.w * 4.2 * (1.0 - 0.15 * u), s.col, Brush.FLAT)      # wide where it leaves the edge, torn towards the blow
		else:
			Brush.line(ci, A_STREAK, sd % 3, 0, p0, p1, s.w * 1.6 * fat * (1.0 - 0.15 * u), s.col, Brush.FLAT)


func _draw_bolt(ci: CanvasItem, s: Shape, u: float) -> void:
	# links of drawn lightning laid end to end, every one another hand; a second way through the same air
	# halfway, then it breaks up, first where it began
	var w := (s.w + 3.0) * 5.6
	var n := maxi(1, int(round(s.a.distance_to(s.b) / maxf(w * 3.6, 60.0))))
	var mode := Brush.FLAT if _is_ink(s.col) else _pen(s.col)
	for i in n:
		var f := 0 if u < 0.36 else 1
		var gone := (u - 0.6) / 0.4 - 0.4 * float(i) / float(n)
		if gone > 0.0:
			f = 2 if gone < 0.36 else 3
		Brush.line(ci, A_BOLT, f, s.seed % 97 + i * 2, s.a.lerp(s.b, float(i) / float(n)), s.a.lerp(s.b, float(i + 1) / float(n)), w, s.col, mode)


## Smear along a path: thin at the first point, widest near the last. Over its life the tail runs up
## to the head and the brush runs dry.
func _draw_ribbon(ci: CanvasItem, s: Shape, u: float) -> void:
	Brush.lay(ci, s.art if s.art != null else A_LASH, 0 if u < 0.5 else 1, s.seed % 5, s.pts, s.w * 1.3 * (1.0 - 0.3 * u), s.col, Brush.PLAIN, Mx.ease(Mx.E.IN_QUAD, u))


## Where the SCREEN-sized drawings of the kit live (the impact frame's black sheet, rush lines,
## the bites of a blow taken): the keep-clear field between the HUD strip and the skill buttons,
## in WORLD space — and pinned to the screen, so a camera kick or a zoom punch does not slide it
## over the HP bar or under a button. The kit draws nothing outside it and nothing in a screen
## layer: the player's information is never covered, tinted or greyed.
func _sheet() -> Rect2:
	var a := _pin(Cfg.FIELD.position)
	return Rect2(a, _pin(Cfg.FIELD.end) - a)


## The world point that is on screen where `q` is when the camera is at rest.
func _pin(q: Vector2) -> Vector2:
	var c := world.cam_pos
	return c + shake_offset + (q - c) / (1.0 + _punch)


## How far the ray from `c` (inside `r`) along the unit `d` runs before it leaves `r`.
static func _ray_rect(c: Vector2, d: Vector2, r: Rect2) -> float:
	var far := 1.0e9
	if d.x > 0.0001:
		far = minf(far, (r.end.x - c.x) / d.x)
	elif d.x < -0.0001:
		far = minf(far, (r.position.x - c.x) / d.x)
	if d.y > 0.0001:
		far = minf(far, (r.end.y - c.y) / d.y)
	elif d.y < -0.0001:
		far = minf(far, (r.position.y - c.y) / d.y)
	return maxf(far, 0.0)


## The backdrop of an impact frame: the FIELD goes black — one flat sheet between the HUD strip and
## the buttons, which stay exactly as they are — and a few bold drawn lines close in on the hit
## from the sheet's edge. Each of its frames is its own drawing: the lines are redrawn and stand
## closer every time.
func _draw_impact_backdrop(ci: CanvasItem) -> void:
	var sh := _sheet()
	Ink.rect(ci, sh, Pal.DARK)
	var inset := Vector2(60.0, 60.0)
	var c := _imp_at.clamp(sh.position + inset, sh.end - inset)
	var sd := _imp_seed + _imp_n * 7919
	var close := 1.0 - 0.2 * float(mini(_imp_n, 2))
	_imp_n += 1
	var lean := _imp_dir.angle() if _imp_dir != Vector2.ZERO else 0.0
	var ang := float(_imp_seed % 628) / 100.0
	var end := ang + TAU - 0.24
	while ang < end:
		# heaps of two or three off one brush, a wide one first, then a gap: they are torn, and none is as long as the next
		sd = _lcg(sd)
		for i in 1 + sd % 3:
			sd = _lcg(sd)
			var k := float(sd % 100) / 100.0
			var near := (150.0 + 190.0 * k * k + 60.0 * float(i)) * close
			if _imp_dir != Vector2.ZERO:
				near *= 1.0 - 0.3 * maxf(0.0, cos(ang - lean))
			var d := Mx.dir(ang)
			var far := _ray_rect(c, d, sh)
			if far > near + 40.0:
				Brush.line(ci, A_GUSH, sd % 3, 0, c + d * far, c + d * near, (58.0 if i == 0 else 30.0) * (0.7 + 0.7 * k), _imp_col, Brush.FLAT)
			ang += 0.12 + 0.12 * k
		sd = _lcg(sd)
		ang += 0.16 + 0.5 * float(sd % 100) / 100.0


## Short fat marks drawn in from the edge of the field, all round it, redrawn 20 times a second:
## the rush lines of speed_lines() (ink) and the one-frame accent of flash() (its colour). Both
## ends of every mark are inside the field.
func _draw_rush(ci: CanvasItem, col: Color, reach: float, w: float) -> void:
	# torn tongues of ink off the edge of the sheet, in heaps with paper between them: never a wreath of even marks
	var sh := _sheet()
	var c := sh.get_center()
	var sd := int(G.rt * 20.0) * 7919 + 13
	var ang := float(sd % 628) / 100.0
	var end := ang + TAU - 0.3
	while ang < end:
		sd = _lcg(sd)
		var heap := 1 + sd % 3
		for i in heap:
			sd = _lcg(sd)
			var k := float(sd % 100) / 100.0
			var d := Mx.dir(ang)
			var far := _ray_rect(c, d, sh) + 4.0
			var ln := reach * (1.5 if i == 0 else 0.7) * (0.7 + 0.8 * k)
			var tip := c + (d * (far - ln)).rotated((k - 0.5) * 0.12)
			Brush.line(ci, A_GUSH, sd % 3, 0, c + d * far, tip, w * (4.6 if i == 0 else 2.6) * (0.8 + 0.5 * k), col, Brush.FLAT)
			ang += 0.1 + 0.09 * k
		sd = _lcg(sd)
		ang += 0.34 + 0.62 * float(sd % 100) / 100.0


## The hurt frame: flat red lobes bite into the field from its left and right edges on the frame
## of the blow, hold, and pull back out (they get shorter, never thinner). Seeded per hit. Never
## over the HUD strip, never over a button.
func _draw_bites(ci: CanvasItem) -> void:
	var left := clampf(_edge_t / _edge_dur, 0.0, 1.0)
	var k := 1.0 if left > 0.62 else Mx.ease(Mx.E.OUT_QUAD, left / 0.62)
	var deep := (64.0 if _edge_big else 40.0) * k
	if deep < 4.0:
		return
	var sh := _sheet()
	var sd := _edge_seed
	var cnt := maxi(3, int(round(sh.size.y / 230.0)))
	var slot := sh.size.y / float(cnt)
	var hx := 0.0
	var hy := INF
	if world != null and world.player != null:
		var hc := world.player.chest()
		hx = hc.x
		hy = hc.y
	for side in 2:
		var sgn := 1.0 if side == 0 else -1.0
		var x0 := (sh.position.x if side == 0 else sh.end.x) - sgn * 20.0
		for i in cnt:
			sd = _lcg(sd)
			var wd := slot * (0.42 + 0.22 * float(sd % 100) / 100.0)
			sd = _lcg(sd)
			var y := sh.position.y + slot * (float(i) + 0.5 + (float(sd % 100) / 100.0 - 0.5) * 0.4)
			y = clampf(y, sh.position.y + wd * 0.5 + 4.0, sh.end.y - wd * 0.5 - 4.0)
			sd = _lcg(sd)
			var dp := deep * (0.5 + 0.7 * float(sd % 100) / 100.0)
			if absf(y - hy) < wd * 0.5 + 70.0 and absf(hx - x0) < dp + 110.0:
				continue                 # a bite never closes over the hero: the one beside him stays out
			var tilt := float(sd % 21 - 10) / maxf(20.0 + dp, 1.0)
			var ax := Vector2(sgn, tilt) * ((20.0 + dp) / 1.28)
			Brush.stamp(ci, A_BITE, 0 if left > 0.5 else (1 if left > 0.2 else 2), sd % 2, Vector2(x0, y), ax, Vector2(0.0, wd / 0.92), Pal.HURT, Brush.FLAT)


## The kit draws NOTHING in a screen layer any more: rush lines, the bites of a blow taken and
## the accent of flash() are world drawings inside the field (see _draw_top / _sheet).
func _draw_screen(_ci: Control) -> void:
	pass


## Legacy name (see _draw_bites).
func _draw_teeth(_ci: Control, _sz: Vector2) -> void:
	pass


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


## A drawn stroke between p0 and p1, `w` wide where it is fattest (`peak`: 0 = at p0 … 1 = at p1)
## and ROUND at both ends: speed lines, ticks, splinters, cut marks. Nothing here ends in a razor
## point.
static func _needle(ci: CanvasItem, p0: Vector2, p1: Vector2, w: float, peak: float, col: Color) -> void:
	if w < 0.3:
		return
	var thin := maxf(w * 0.3, 1.6)
	if peak >= 0.6:
		Ink.taper(ci, p0, p1, thin, w, col)
	elif peak <= 0.4:
		Ink.taper(ci, p1, p0, thin, w, col)
	else:
		var m := p0.lerp(p1, peak)
		Ink.taper(ci, p0, m, thin, w, col)
		Ink.taper(ci, p1, m, thin, w, col)


static var _sw := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## The same stroke with a slight bow, the way a hand draws a speed line: thin and round at p0, `w`
## wide and round at p1; `bow` is how far its middle stands off the straight line, as a fraction of
## its length (+ = to the left of p0 → p1).
static func _swish(ci: CanvasItem, p0: Vector2, p1: Vector2, w: float, bow: float, col: Color) -> void:
	var d := p1 - p0
	if d.length_squared() < 28900.0 or absf(bow) < 0.01:      # a short line is drawn straight: nobody sees a 2 px bow
		Ink.taper(ci, p0, p1, maxf(w * 0.3, 1.6), w, col)
		return
	var nr := Vector2(-d.y, d.x) * bow
	for i in 5:
		var t := float(i) * 0.25
		_sw[i] = p0 + d * t + nr * (4.0 * t * (1.0 - t))
	Ink.path(ci, _sw, maxf(w * 0.3, 1.6), col, w, 5)


# --- the cartoon contour -------------------------------------------------------------------------------------
# Every burst, spark and puff is ONE closed curve round a centre: a handful of uneven lobes, each a
# little off its slot and its own length, drawn as a flat fill inside a contour of even weight.
# `soft` picks the hand: 0 = softly pointed lobes with hollow sides (a hit), 1 = round lobes pinched
# between them (the puff of a kill). Nothing in it is straight and no two lobes are alike.

const LINE := 4.6                  # weight of an effect's contour, world px (a body's line is Rig.LW)
const PTS_MAX := 200
const LOBES_MAX := 16

static var _cp := PackedVector2Array()
static var _cang := PackedFloat32Array()
static var _clen := PackedFloat32Array()
static var _cval := PackedFloat32Array()


## One of the two inks (his black, their slate): it is drawn as a line and never fills a shape.
static func _is_ink(c: Color) -> bool:
	return c.r + c.g + c.b < 0.36 or c == Pal.ENEMY


## The mode a two-tone drawing is laid in: what an enemy makes (their ink, their red) and what glances off him has its lines
## in the enemies' ink.
static func _pen(c: Color) -> int:
	return Brush.FOE if c == Pal.ENEMY or c == Pal.DANGER or c == Pal.MID else Brush.PLAIN


## Opaque: the kit draws nothing see-through (a colour that comes in with alpha is drawn solid).
static func _op(c: Color) -> Color:
	return c if c.a >= 1.0 else Color(c.r, c.g, c.b, 1.0)


## Step 1 of a contour: where each of the `n` lobes points (_cang), how long it is (_clen, of r)
## and how far out the valley after it stays (_cval, of r). All from `sd`: the same shape every
## frame. `dir` + `bias` make the lobes on that side longer and the ones facing back shorter.
static func _lobe_plan(n: int, sd: int, deep: float, dir: Vector2, bias: float) -> void:
	if _cp.size() < PTS_MAX:
		_cp.resize(PTS_MAX)
	if _cang.size() < LOBES_MAX:
		# sized on their own: a hoop or a bolt can size _cp before the first lobed shape is drawn
		_cang.resize(LOBES_MAX)
		_clen.resize(LOBES_MAX)
		_cval.resize(LOBES_MAX)
	var th0 := float(sd % 628) / 100.0
	var dang := dir.angle() if dir != Vector2.ZERO else 0.0
	for i in n:
		sd = _lcg(sd)
		var jit := (float(sd % 1000) / 1000.0 - 0.5) * 0.46
		var th := th0 + TAU * (float(i) + jit) / float(n)
		sd = _lcg(sd)
		var ln := (1.0 if i % 2 == 0 else 0.72) * (0.86 + 0.28 * float(sd % 1000) / 1000.0)
		if bias > 0.0:
			var along := cos(th - dang)
			ln *= 1.0 + bias * maxf(0.0, along) - 0.3 * bias * maxf(0.0, -along)
		sd = _lcg(sd)
		_cang[i] = th
		_clen[i] = ln
		_cval[i] = (1.0 - deep) * (0.88 + 0.24 * float(sd % 1000) / 1000.0)
	for i in n:
		# a valley never stands further out than the shorter of the two lobes it lies between
		_cval[i] = minf(_cval[i], 0.78 * minf(_clen[i], _clen[(i + 1) % n]))


# THE OUTLINE OF A BURST IS WORKED OUT ONCE. While a burst lives only its size and its place change
# (it punches a size bigger, a lane squashes it): the angle of every point of its outline and how
# far out it stands, as a share of the radius, follow from its plan alone (lobes, seed, depth,
# roundness, lean, points per lobe). They used to be worked out again for every drawing of every
# burst (per point: a pow, two sqrt, a sin, a cos, three lerps); now a burst's first drawing keeps
# them (cos, sin, share: in doubles, so a later drawing multiplies the very same numbers in the very
# same order and lands on the very same pixels) and every later drawing only scales them.
# LOBE_SLOTS plans are kept, found by the seed (every shape has its own); a new plan takes the slot
# of an older one.
const LOBE_SLOTS := 64
const _LOBE_PTS := 192                          # LOBES_MAX lobes x 12 points at most
static var _lk_sd := PackedInt64Array()         # per slot: the plan it holds ...
static var _lk_n := PackedInt32Array()
static var _lk_m := PackedInt32Array()
static var _lk_par := PackedFloat64Array()      # ... deep, soft, bias, dir.x, dir.y (5 per slot)
static var _lk_cs := PackedFloat64Array()       # per slot, per point: cos of its angle ...
static var _lk_sn := PackedFloat64Array()       # ... sin ...
static var _lk_k := PackedFloat64Array()        # ... and how far out it stands (x the radius)
static var lobe_cache: bool = true              # false = work every outline out again (the probe's A/B switch)


## Step 2: the closed curve round `c` into the scratch buffer; returns how many points it has.
## A lobe is sampled more densely near its tip, where the curve turns.
static func _lobes(c: Vector2, r: float, n: int, sd: int, deep: float, soft: float, dir: Vector2, bias: float, sq: float) -> int:
	n = clampi(n, 3, LOBES_MAX)
	# points per lobe: as few as the size lets the eye get away with (every point is a quad of the
	# contour and half a quad of the fill); a round lobe needs two more than a pointed one
	var m := 4 if r < 48.0 else (8 if r < 150.0 else 10)
	if soft > 0.5:
		m += 2
	var cnt := n * m
	if _lk_sd.is_empty():
		_lk_sd.resize(LOBE_SLOTS)
		_lk_sd.fill(-1)
		_lk_n.resize(LOBE_SLOTS)
		_lk_m.resize(LOBE_SLOTS)
		_lk_par.resize(LOBE_SLOTS * 5)
		_lk_cs.resize(LOBE_SLOTS * _LOBE_PTS)
		_lk_sn.resize(LOBE_SLOTS * _LOBE_PTS)
		_lk_k.resize(LOBE_SLOTS * _LOBE_PTS)
	var slot := (sd ^ (sd >> 7) ^ (n * 31 + m)) & (LOBE_SLOTS - 1)
	var o := slot * _LOBE_PTS
	var q5 := slot * 5
	if not (lobe_cache and _lk_sd[slot] == sd and _lk_n[slot] == n and _lk_m[slot] == m and _lk_par[q5] == deep
			and _lk_par[q5 + 1] == soft and _lk_par[q5 + 2] == bias and _lk_par[q5 + 3] == dir.x and _lk_par[q5 + 4] == dir.y):
		_lobe_plan(n, sd, deep, dir, bias)
		_lk_sd[slot] = sd
		_lk_n[slot] = n
		_lk_m[slot] = m
		_lk_par[q5] = deep
		_lk_par[q5 + 1] = soft
		_lk_par[q5 + 2] = bias
		_lk_par[q5 + 3] = dir.x
		_lk_par[q5 + 4] = dir.y
		var w := o
		for i in n:
			var a := _cang[i]
			var lo := (_cang[(i + n - 1) % n] - (TAU if i == 0 else 0.0) + a) * 0.5
			var hi := (a + _cang[(i + 1) % n] + (TAU if i == n - 1 else 0.0)) * 0.5
			var v0 := _cval[(i + n - 1) % n]
			var v1 := _cval[i]
			var tip := _clen[i]
			for k in m:
				var q := float(k) / float(m) * 2.0 - 1.0
				var t := absf(q)
				# pointed: the points crowd at the tip · round: they are spread evenly along the bump, so
				# its sides are as round as its top (no long straight chord down into the valley)
				var u := t * sqrt(t)
				if soft > 0.0:
					u = lerpf(u, sin(t * (PI * 0.5)), soft)
				var ang := lerpf(a, lo if q < 0.0 else hi, u)
				var val := v0 if q < 0.0 else v1
				# pointed: hollow sides running up to a soft tip · round: a bump pinched at its valleys
				var f := pow(maxf(1.0 - (sqrt(u * u + 0.0676) - 0.26) * 1.2932, 0.0), 1.2)
				if soft > 0.0:
					f = lerpf(f, sqrt(maxf(1.0 - u * u, 0.0)), soft)
				_lk_cs[w] = cos(ang)
				_lk_sn[w] = sin(ang)
				_lk_k[w] = val + (tip - val) * f
				w += 1
	var cx := c.x
	var cy := c.y
	for i in cnt:
		var rad := r * _lk_k[o + i]
		_cp[i] = Vector2(cx + _lk_cs[o + i] * rad, cy + _lk_sn[o + i] * rad * sq)
	return cnt


## One cartoon shape: flat `fill` inside a contour `line` that is `lw` px wide. lw = 0: one solid
## shape in `fill` with a soft edge; lw < 0: the same without the edge pass (a drawing that stands
## for a frame or two). See _lobes for the rest.
static func _blob(ci: CanvasItem, c: Vector2, r: float, n: int, sd: int, deep: float, soft: float, dir: Vector2, bias: float, sq: float, fill: Color, line: Color, lw: float) -> void:
	if r < 3.0:
		return
	var cnt := _lobes(c, r, n, sd, deep, soft, dir, bias, sq)
	Ink.poly(ci, _cp, c, fill, cnt)
	if lw > 0.0:
		Ink.loop(ci, _cp, lw, line, cnt)
	elif lw == 0.0:
		Ink.loop(ci, _cp, 2.0, fill, cnt)


## For a job's own effect code (inside G.fx.custom): one burst shape in the kit's hand — uneven
## lobes, a flat fill, an even ink contour.
##   soft    0 = softly pointed lobes (a hit, a blast) … 1 = round lobes (a puff, smoke)
##   lw      contour weight (0 = one solid shape in `fill`)       deep  how far the valleys go in
static func blob(ci: CanvasItem, c: Vector2, r: float, fill: Color, n: int = 8, seed_id: int = 1, soft: float = 0.0, squash: float = 1.0, lw: float = LINE, line: Color = Pal.DARK, deep: float = 0.5) -> void:
	if r < 1.5:
		return
	if line == Pal.DARK or lw <= 0.0:
		# drawn: a roll of smoke or fire; no contour = one flat tone
		Brush.put(ci, A_LUMP, 0, seed_id, c, Vector2.RIGHT, r * 1.02, fill, Brush.PLAIN if lw > 0.0 else Brush.FLAT, squash)
		return
	_blob(ci, c, r, n, seed_id * 7919 + 13, deep, soft, Vector2.ZERO, 0.0, squash, fill, line, lw)


## For a job's own effect code (inside G.fx.custom): a HOOP in the kit's hand — three pulls of the brush
## that do not quite meet (seeded: it never shimmers), where a compass would have ruled a perfect circle.
## `fill.a` > 0: one closed line round a flat fill.
static func hoop(ci: CanvasItem, c: Vector2, r: float, w: float, col: Color, seed_id: int = 1, squash: float = 1.0, fill: Color = Color(0, 0, 0, 0)) -> void:
	if r < 2.0:
		return
	var ph := float((seed_id * 7919 + 13) % 628) / 100.0
	if fill.a > 0.0:
		if _cp.size() < PTS_MAX:
			_cp.resize(PTS_MAX)
		var n := clampi(int(r * 0.2) + 14, 16, 64)
		var amp := clampf(4.0 / r + 0.012, 0.012, 0.05)
		for i in n:
			var a := TAU * float(i) / float(n)
			var k := 1.0 + amp * (0.6 * sin(a * 2.0 + ph) + 0.45 * sin(a * 3.0 + ph * 2.3) + 0.25 * sin(a * 5.0 + ph * 1.7))
			_cp[i] = Vector2(c.x + cos(a) * r * k, c.y + sin(a) * r * k * squash)
		Ink.poly(ci, _cp, c, fill, n)
		Ink.loop(ci, _cp, w, col, n)
		return
	# drawn round in three pulls of the brush, none as long as the next; where one ends the next has already begun,
	# a little further in or out
	var a0 := ph
	for i in 3:
		var span := TAU * (0.43 if i == 0 else (0.25 if i == 1 else 0.36))
		var off := (0.6 if i == 0 else (-1.1 if i == 1 else 0.3)) * minf(w, r * 0.12)
		Brush.arc(ci, A_HOOP, 0, 0, c, r + off, a0, a0 + span, w * (2.2 if i != 1 else 1.7), col, squash, Brush.FLAT)
		a0 += span - 0.05


## A piece that has come off a burst: round and fat at its head, thinning to its tail, inside the
## contour (lw <= 0: no contour).
static func _petal(ci: CanvasItem, tail: Vector2, head: Vector2, w: float, fill: Color, line: Color, lw: float) -> void:
	var d := head - tail
	var l := d.length()
	if l < 5.0 or w < 2.5:
		return
	if lw > 0.0:
		d /= l
		Ink.taper(ci, tail - d * (lw * 1.5), head, lw * 1.7, w + lw * 2.0, line)
	Ink.taper(ci, tail, head, 1.2, w, fill)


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


## The slash crescent: outer edge on the arc of radius `r` from angle a0 (tail) to a1 (head). One
## smooth curve: the blade swells from nothing at the tail to `thick` two thirds of the way and
## rounds off into its head — no corner anywhere along it. Both edges are antialiased.
static func _crescent(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, thick: float, col: Color, sq: float) -> void:
	var span := absf(a1 - a0)
	if span < 0.02 or thick <= 0.3:
		return
	var segs := clampi(int(span * r / 9.0), 8, 28)
	_fill(col)
	for i in segs + 1:
		var t := float(i) / float(segs)
		# stations stand closer together toward the head, where the outline turns fastest
		var u := 1.0 - (1.0 - t) * (1.0 - t * 0.45)
		var w: float
		if u < 0.68:
			w = pow(u / 0.68, 0.8)
		else:
			w = pow(maxf(cos((u - 0.68) / 0.32 * PI * 0.5), 0.0), 0.7)
		w *= thick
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
