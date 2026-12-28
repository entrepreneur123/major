class_name Arena
## THE PLACES OF THE LANDS. Every land is somewhere: land 1 an alley, land 2 a zoo the morning after. The home screen shows the place
## in colour, the hero stands in it (Scene); a fight has its rim, so pale that nothing which matters loses by it (Ground).
## The pictures are drawn by tools/gen_arena.py (tools/fx/places.py) with the brush of every effect of the game.
##
##   assets/arena/home<n>.png     the scene of land n; home0: the one gate of every land that is not made yet
##   assets/arena/ground<n>.png   the pieces of its rim
##
## MEMORY: a scene is 12 MB on the card, a rim 4. Each is read by another thread when it is wanted and let go when it is not: the
## home screen holds one scene (two while one turns into the other), a fight one rim. The pages that are opened from the home screen
## come back to it, so the scene waits for that (_last) until a run begins: read anew, every way back stood still for it.

const HOME := "res://assets/arena/home%d.png"
const GROUND := "res://assets/arena/ground%d.png"

static var _last: Texture2D = null       # the scene of the home screen while another page is up
static var _early := ""                  # the one another thread reads before there is a home screen


## Which scene stands for land `n`.
static func home_of(n: int) -> String:
	return HOME % (n if Land.made(n) and ResourceLoader.exists(HOME % n) else 0)


## The app starts: the scene of land `n` is read beside everything else that has to be done until the first picture.
static func ahead(n: int) -> void:
	if ResourceLoader.load_threaded_request(home_of(n)) == OK:
		_early = home_of(n)


# --- one picture that is read by another thread --------------------------------------------------------------

class Pic:
	var path := ""                       # what is wanted
	var tex: Texture2D = null            # ... once it is there
	var _on := ""                        # what the thread reads: one at a time, and always fetched (what is not stays in memory)

	## From now on this one ("" = none). `now`: wait for it (nobody would see it come).
	func want(p: String, now: bool = false) -> void:
		if p == path:
			return
		path = p
		tex = null
		if p == "" or not ResourceLoader.exists(p):
			return
		if now:
			if Arena._early != "":           # (asked for once, it has to be fetched, or it stays in memory for good)
				tex = ResourceLoader.load_threaded_get(Arena._early) as Texture2D
				Arena._early = ""
			if tex == null or tex.resource_path != p:
				tex = load(p)
		elif _on == "":
			_read()

	func _read() -> void:
		if ResourceLoader.load_threaded_request(path) == OK:
			_on = path

	## Asked every frame: true, once, when what is wanted has come.
	func came() -> bool:
		if _on == "" or ResourceLoader.load_threaded_get_status(_on) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		var got := ResourceLoader.load_threaded_get(_on) as Texture2D
		var right := _on == path
		_on = ""
		if right:
			tex = got
			return tex != null
		if path != "" and tex == null and ResourceLoader.exists(path):      # (he has gone on to another one meanwhile)
			_read()
		return false

	## Its owner goes.
	func drop() -> void:
		if _on != "":
			ResourceLoader.load_threaded_get(_on)
			_on = ""
		tex = null
		path = ""


# --- under a fight -------------------------------------------------------------------------------------------

## The rim of the place, at the edge of the screen and nowhere else: what stands at the far end over the line nobody's feet get
## past, a kerb left and right that is narrower than the way they keep off the edge, and a mark on the floor in the two lower
## corners. Every line is at most 8 % darker than the white it lies on (tools/fx/places.py; src/test/arena_check.gd measures it).
## The middle has nothing at all, not even an empty picture: it costs the phone nothing.
## A static layer of its own (Z of the floor): drawn again only when the screen or the land changes. "번쩍임·흔들림 줄이기" = plain white.
class Ground extends Node2D:
	const K := 1.25                      # px of the picture per world px (gen_arena.py: K_GROUND)
	const TOP := Rect2(-460.0, -330.0, 920.0, 338.0)      # the far end, round the middle of its foot line
	const SIDE := Vector2(36.0, 420.0)   # a length of kerb; each side has three
	const MARK := Vector2(220.0, 160.0)
	const GAP := 4.0
	const FEET := 14.0                   # the foot line is so far above the highest place of anybody's feet
	const EVENING := Color(1.0, 0.988, 0.968)     # the light of a stage with a big one
	const COME := 0.35                   # it does not jump in: seconds
	const EDGE: Array[Color] = [Color(0.988, 0.969, 0.937), Color(0.953, 0.98, 0.941)]     # what goes on past the screen when it shakes

	var land := 0                        # whose place lies here (0 = nobody's)
	var _pic := Pic.new()
	var _calm := false
	var _in := 0.0

	func lay(n: int, big: bool) -> void:
		land = n
		_calm = Save.reduce_fx
		self_modulate = Color(EVENING if big else Color.WHITE, self_modulate.a)
		_pic.want("" if land == 0 or _calm else GROUND % land)
		queue_redraw()

	func _exit_tree() -> void:
		_pic.drop()

	func _process(delta: float) -> void:
		if Save.reduce_fx != _calm:          # (the switch lies on the pause page)
			lay(land, self_modulate.g < 1.0)
		if _pic.came():
			_in = 0.0
			queue_redraw()
		if _in < 1.0:
			_in = minf(1.0, _in + delta / COME)
			self_modulate.a = _in

	func _piece(at: Rect2, src: Vector2) -> void:
		draw_texture_rect_region(_pic.tex, at, Rect2(src * K, at.size * K))

	func _draw() -> void:
		if _pic.tex == null:
			return
		var st := Cfg.STAGE
		var over := Cfg.VIEW_BLEED if st.size.x >= Cfg.VIEW.size.x - 0.5 else 0.0     # (on a wide window the place ends where the arena ends)
		var foot := Cfg.ARENA.position.y + Cfg.ARENA_PAD - FEET
		var low := st.end.y + over
		var row := TOP.size.y + GAP
		var edge: Color = EDGE[mini(land, EDGE.size()) - 1]
		for r in 2:
			if over > 0.0:
				draw_rect(Rect2(st.position.x - over if r == 0 else st.end.x, foot, over, low - foot), edge)
			var y := foot
			var i := 0
			while y < low:
				var h := minf(SIDE.y, low - y)
				_piece(Rect2(st.position.x if r == 0 else st.end.x - SIDE.x, y, SIDE.x, h), Vector2((SIDE.x + GAP) * (r * 3 + (i if i < 3 else 2 - i % 2)), row))
				y += h
				i += 1
		var x0 := maxf(TOP.position.x, st.position.x - over)
		var x1 := minf(TOP.end.x, st.end.x + over)
		var top := maxf(foot + TOP.position.y, st.position.y - over)
		_piece(Rect2(x0, top, x1 - x0, foot + TOP.end.y - top), Vector2(x0 - TOP.position.x, top - foot - TOP.position.y))
		var my := st.end.y - Cfg.CTRL_GAP - MARK.y
		for r in 2:
			_piece(Rect2(Vector2(st.position.x + 6.0 if r == 0 else st.end.x - MARK.x - 6.0, my), MARK), Vector2((SIDE.x + GAP) * 6.0, row + (MARK.y + GAP) * r))


# --- on the home screen --------------------------------------------------------------------------------------

## The whole place in colour, `mark` = where on the screen the hero's feet are, `k` = how large. It covers whatever screen it is given:
## over its upper and under its lower edge it goes on in sky and floor, and past its sides it is mirrored. A closed land is grey.
## A layer of its own: drawn when it changes, never with the hero.
class Scene extends Control:
	const BOX := Rect2(-540.0, -960.0, 1080.0, 1260.0)      # the picture round the mark, canvas px (places.py: HOME)
	const FADE := 0.22
	const SHADER := """shader_type canvas_item;
render_mode unshaded;
varying vec4 how;                        // r = how grey, a = how much of it
void vertex() { how = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(c.rgb, vec3(l * 0.9 + 0.09), how.r), how.a);
}
"""
	static var _mat: ShaderMaterial

	var mark := Vector2.ZERO
	var k := 1.0
	var _pic := Pic.new()
	var _grey := false
	var _was: Texture2D = null           # what it was before, until the new one lies over it
	var _was_grey := false
	var _f := 1.0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		if _mat == null:
			_mat = ShaderMaterial.new()
			_mat.shader = Shader.new()
			_mat.shader.code = SHADER
		material = _mat

	func _exit_tree() -> void:
		Arena._last = _pic.tex if G.world.ground.land == 0 else null      # (a run began: nobody comes back for it soon)
		_pic.drop()

	## `now`: there is nothing to see yet, so nothing has to turn into it.
	func show_land(n: int, open: bool, now: bool = false) -> void:
		var path := Arena.home_of(n)
		var grey := not open and path != HOME % 0
		if path == _pic.path and grey == _grey:
			return
		if _pic.tex != null:
			_was = _pic.tex
			_was_grey = _grey
		_grey = grey
		if path == _pic.path:                # (the same place, but open now)
			_f = 0.0
		else:
			_f = 1.0 if now else 0.0
			_pic.want(path, now)
		if now:
			_was = null
		Arena._last = null                   # (the engine hands out a picture that is still held: it is ours by now, or not wanted)
		queue_redraw()

	func put(at: Vector2, large: float) -> void:
		if at != mark or large != k:
			mark = at
			k = large
			queue_redraw()

	## True while something of it still moves.
	func moving() -> bool:
		return _f < 1.0

	func _process(delta: float) -> void:
		if _pic.came():
			queue_redraw()
		if _f < 1.0 and _pic.tex != null:
			_f = minf(1.0, _f + delta / FADE)
			if _f >= 1.0:
				_was = null
			queue_redraw()

	func _draw() -> void:
		if _was != null:
			_put(_was, _was_grey, 1.0)
		if _pic.tex != null:
			_put(_pic.tex, _grey, _f if _was != null else 1.0)

	func _put(tex: Texture2D, grey: bool, a: float) -> void:
		var how := Color(1.0 if grey else 0.0, 0.0, 0.0, a)
		var r := Rect2(mark + BOX.position * k, BOX.size * k)
		var px := tex.get_size()
		var n := ceili(maxf(r.position.x, size.x - r.end.x) / r.size.x)
		for i in range(-n, n + 1):
			var x := r.position.x + r.size.x * i
			if x >= size.x or x + r.size.x <= 0.0:
				continue
			var w := r.size.x if posmod(i, 2) == 0 else -r.size.x      # (below zero: mirrored)
			draw_texture_rect_region(tex, Rect2(x, r.position.y, w, r.size.y), Rect2(Vector2.ZERO, px), how)
			if r.position.y > 0.0:
				draw_texture_rect_region(tex, Rect2(x, 0.0, w, r.position.y), Rect2(0.0, 0.0, px.x, 1.0), how)
			if r.end.y < size.y:
				draw_texture_rect_region(tex, Rect2(x, r.end.y, w, size.y - r.end.y), Rect2(0.0, px.y - 1.0, px.x, 1.0), how)
