class_name Arena
## THE PLACES OF THE LANDS. Every land is somewhere: land 1 an alley, land 2 a zoo the morning after. The home screen shows the
## place, and the hero stands in it. Ink on white, no colour anywhere: a panel of a comic, and clean.
## THE HOME SCREEN ONLY. A fight has nothing under it, in no land: white ground and black ink, and between the lands only the enemies
## differ (the founder's word, 2026-12-29, for good: "그냥 로비의 랜드만 배경해주고 나머지는 전처럼 흑백 대비잘되게 그대로해").
## The pictures are drawn by tools/gen_arena.py (tools/fx/places.py) with the brush of every effect of the game.
##
##   assets/arena/home<n>.png     the scene of land n; home0: the one gate of every land that is not made yet
##
## MEMORY: a scene is 12 MB on the card. It is read by another thread when it is wanted and let go when it is not: the home screen
## holds one (two while one turns into the other), a fight none. The pages that are opened from the home screen come back to it, so the
## scene waits for that (_last) until a run begins: read anew, every way back stood still for it.

const HOME := "res://assets/arena/home%d.png"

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


# --- on the home screen --------------------------------------------------------------------------------------

## The whole place, `mark` = where on the screen the hero's feet are, `k` = how large. It covers whatever screen it is given:
## over its upper and under its lower edge it goes on in sky and floor, and past its sides it is mirrored. A closed land is faint.
## A layer of its own: drawn when it changes, never with the hero.
class Scene extends Control:
	const BOX := Rect2(-540.0, -960.0, 1080.0, 1260.0)      # the picture round the mark, canvas px (places.py: HOME)
	const FADE := 0.22
	const SHADER := """shader_type canvas_item;
render_mode unshaded;
varying vec4 how;                        // r = how faint, a = how much of it
void vertex() { how = COLOR; }
void fragment() {
	COLOR = vec4(mix(texture(TEXTURE, UV).rgb, vec3(1.0), how.r * 0.62), how.a);
}
"""
	static var _mat: ShaderMaterial

	var mark := Vector2.ZERO
	var k := 1.0
	var _pic := Pic.new()
	var _faint := false
	var _was: Texture2D = null           # what it was before, until the new one lies over it
	var _was_faint := false
	var _f := 1.0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		if _mat == null:
			_mat = ShaderMaterial.new()
			_mat.shader = Shader.new()
			_mat.shader.code = SHADER
		material = _mat

	func _exit_tree() -> void:
		Arena._last = _pic.tex if G.world.stage == 0 else null      # (a run began: nobody comes back for it soon)
		_pic.drop()

	## `now`: there is nothing to see yet, so nothing has to turn into it.
	func show_land(n: int, open: bool, now: bool = false) -> void:
		var path := Arena.home_of(n)
		var faint := not open
		if path == _pic.path and faint == _faint:
			return
		if _pic.tex != null:
			_was = _pic.tex
			_was_faint = _faint
		_faint = faint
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
			_put(_was, _was_faint, 1.0)
		if _pic.tex != null:
			_put(_pic.tex, _faint, _f if _was != null else 1.0)

	func _put(tex: Texture2D, faint: bool, a: float) -> void:
		var how := Color(1.0 if faint else 0.0, 0.0, 0.0, a)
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
