extends Node
## Test tool: saves screenshots at given real times and/or quits after a while.
##   --shots=DIR --shot-at=1.5,4,9     PNGs named shot_<n>.png (or --shot-name=prefix)
##   --quit-after=SEC
##   --rec=DIR --rec-at=T [--rec-len=1.0] [--rec-every=1]
##       record consecutive frames from real time T for LEN seconds as DIR/f_0001.png … (use with
##       --fixed: one frame = 1/60 s). Turn them into a clip with tools/clip.sh.

var _times: Array[float] = []
var _dir: String = ""
var _prefix: String = "shot"
var _i: int = 0
var _quit_at: float = -1.0
var _busy: bool = false
var _rec_dir: String = ""
var _rec_at: float = -1.0
var _rec_end: float = -1.0
var _rec_every: int = 1
var _rec_n: int = 0
var _rec_tick: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lazy = G.fixed_dt > 0.0 and not G.args.has("draw-all")
	_dir = G.args.get("shots", "")
	_prefix = G.args.get("shot-name", "shot")
	for s: String in String(G.args.get("shot-at", "")).split(",", false):
		_times.append(float(s))
	_times.sort()
	if G.args.has("quit-after"):
		_quit_at = float(G.args["quit-after"])
	elif not _times.is_empty():
		_quit_at = _times[_times.size() - 1] + 0.3
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
	_rec_dir = G.args.get("rec", "")
	if _rec_dir != "":
		DirAccess.make_dir_recursive_absolute(_rec_dir)
		_rec_at = float(G.args.get("rec-at", "1.0"))
		_rec_end = _rec_at + float(G.args.get("rec-len", "1.0"))
		_rec_every = maxi(1, int(G.args.get("rec-every", "1")))
		if not G.args.has("quit-after"):
			_quit_at = maxf(_quit_at, _rec_end + 0.2)


## A screen that stands still is not drawn (Ui._process): ask for the frame the shot waits for.
func _poke() -> void:
	if G.world != null:
		G.world.queue_redraw()


## With --fixed only the frames that are saved (and the few before each) are drawn: there is no GPU on a
## test machine and drawing is nearly all of a run's time. Scripts, _draw() included, still run on every
## frame. Remove this if the game ever gets GPU particles or shaders that read TIME: they advance on drawn
## frames only. --draw-all switches it off.
const LEAD := 6                       # frames drawn before a saved one

var _lazy: bool = false


func _lazy_draw() -> void:
	var want := not _lazy
	if not want:
		var lead := G.fixed_dt * float(LEAD)
		want = (_i < _times.size() and G.rt >= _times[_i] - lead) or (_rec_dir != "" and G.rt >= _rec_at - lead and G.rt < _rec_end)
	if RenderingServer.render_loop_enabled != want:
		RenderingServer.render_loop_enabled = want


func _process(_delta: float) -> void:
	if _busy:
		return
	_lazy_draw()
	if _rec_dir != "" and G.rt >= _rec_at and G.rt < _rec_end:
		_rec_tick += 1
		if (_rec_tick - 1) % _rec_every == 0:
			_busy = true
			_poke()
			await RenderingServer.frame_post_draw
			_rec_n += 1
			get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [_rec_dir, _rec_n])
			_busy = false
	if _dir != "" and _i < _times.size() and G.rt >= _times[_i]:
		_busy = true
		_poke()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := "%s/%s_%d.png" % [_dir, _prefix, _i + 1]
		var err := img.save_png(path)
		print("SHOT %s t=%.2f stage=%d err=%d" % [path, G.rt, G.world.stage if G.world != null else 0, err])
		_i += 1
		_busy = false
		return
	if _quit_at >= 0.0 and G.rt >= _quit_at and _i >= _times.size() and (_rec_dir == "" or G.rt >= _rec_end):
		if G.bot_node != null:
			G.bot_node.call(&"finish", "quit")
		print("QUIT t=%.2f frame=%d" % [G.rt, G.frame])
		get_tree().quit()
