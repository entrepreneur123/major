extends Node
## Dev tool of the "ranges" pass: what the enemies' warnings look like, and what they cost to draw.
##   --tool=range_sheet --sheet=warn [--page=0|1]   every warning in the game (its real shape, size and
##                                      owner kind) at five moments of its wind-up: stamp, 30 %, 70 %,
##                                      hot, fired. Two pages of eight rows.
##   --tool=range_sheet --sheet=cost   the same 16 warnings + 4 more = 20 on one canvas, painted REPS
##                                      times a frame inside one _draw and timed: prints
##                                      "RANGECOST warn20_us=<median microseconds for ONE pass of 20>".
##                                      Needs --gfx (headless never runs _draw).
## The game underneath is frozen. It only uses what Telegraph, EnemyDB and Ink offer in v6/base, so
## the very same file measures the build before and after the restyle.

const REPS := 10
const FROM_FRAME := 40
const SAMPLES := 180

# what each kind's warning is in its script (shape 0 circle / 1 sector / 2 strip; sizes in world px)
const WARN: Array[Dictionary] = [
	{"kind": &"slime", "label": "slime: landing spot", "shape": 0, "r": 34.0, "dur": 0.5},
	{"kind": &"grunt", "label": "grunt: forward swing", "shape": 1, "r": 74.0, "half": 55.0, "dur": 0.55},
	{"kind": &"slinger", "label": "slinger: aim line", "shape": 2, "len": 420.0, "w": 32.0, "dur": 0.7, "track": 2},
	{"kind": &"charger", "label": "charger: lane", "shape": 2, "len": 420.0, "w": 44.0, "dur": 0.8, "heavy": true},
	{"kind": &"bomber", "label": "bomber: fuse", "shape": 0, "r": 85.0, "dur": 0.9, "heavy": true, "follow": true},
	{"kind": &"shield", "label": "shield: bash", "shape": 1, "r": 75.0, "half": 60.0, "dur": 0.65},
	{"kind": &"splitter", "label": "splitter: swell", "shape": 0, "r": 70.0, "dur": 0.7, "follow": true},
	{"kind": &"mite", "label": "mite: bite", "shape": 0, "r": 26.0, "dur": 0.45, "follow": true},
	{"kind": &"shaman", "label": "shaman: curse", "shape": 0, "r": 80.0, "dur": 1.0},
	{"kind": &"sniper", "label": "sniper: locking line", "shape": 2, "len": 420.0, "w": 26.0, "dur": 1.25, "heavy": true, "track": 2},
	{"kind": &"stalker", "label": "stalker: back slash", "shape": 1, "r": 95.0, "half": 55.0, "dur": 0.45},
	{"kind": &"", "label": "mortar: shell target", "shape": 0, "r": 62.0, "dur": 1.15, "heavy": true},
	{"kind": &"bannerman", "label": "bannerman: jab", "shape": 1, "r": 80.0, "half": 30.0, "dur": 0.6},
	{"kind": &"brute", "label": "brute: slam ring", "shape": 0, "r": 120.0, "dur": 0.9, "heavy": true},
	{"kind": &"brute", "label": "brute: sweep", "shape": 1, "r": 170.0, "half": 70.0, "dur": 0.75, "heavy": true},
	{"kind": &"", "label": "death blast (volatile)", "shape": 0, "r": 90.0, "dur": 0.8, "heavy": true},
]
const MOMENTS: Array[float] = [0.04, 0.3, 0.7, 0.97, 2.0]          # share of the wind-up; 2 = fired

var _page: String = "warn"
var _layer: CanvasLayer
var _paint: Painter
var _owners: Dictionary = {}
var _teles: Array[Telegraph] = []
var _labels: Array[Dictionary] = []
var _us := PackedFloat32Array()
var _frames: int = 0
var _done: bool = false


class Painter extends Node2D:
	var host: Node
	func _draw() -> void:
		host.call(&"_paint_all", self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = String(G.args.get("sheet", "warn"))
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bg)
	_paint = Painter.new()
	_paint.host = self
	_paint.material = Ink.mat()
	_layer.add_child(_paint)
	_build.call_deferred()


func _owner(kind: StringName) -> Enemy:
	if kind == &"":
		return null
	if not _owners.has(kind):
		_owners[kind] = EnemyDB.make_preview(kind)
	return _owners[kind]


func _make(w: Dictionary, at: Vector2, dir: Vector2, f: float, k: float) -> Telegraph:
	var t := Telegraph.new()
	t.shape = int(w.shape)
	t.pos = at
	t.dir = dir
	t.r = float(w.get("r", 60.0)) * k
	t.half = deg_to_rad(float(w.get("half", 40.0)))
	t.length = float(w.get("len", 300.0)) * k
	t.width = float(w.get("w", 44.0)) * k
	t.dur = float(w.dur)
	t.heavy = bool(w.get("heavy", false))
	t.track_mode = int(w.get("track", 0))
	t.track_until = t.dur * 0.7 if t.track_mode != 0 else 0.0
	t.owner = _owner(w.kind)
	if bool(w.get("follow", false)) and t.owner != null:
		t.follow = t.owner
	if f > 1.5:
		t.t = t.dur
		t.fired = true
		t.after_t = 0.01
	else:
		t.t = f * t.dur
	return t


func _build() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false
	if G.ui != null:
		G.ui.process_mode = Node.PROCESS_MODE_DISABLED
		G.ui.set("visible", false)
	var sz := get_viewport().get_visible_rect().size
	if _page == "cost":
		# 20 warnings spread over the screen, at mixed moments of their wind-up
		for i in 20:
			var w: Dictionary = WARN[i % WARN.size()]
			var at := Vector2(90.0 + 180.0 * float(i % 4), 160.0 + 290.0 * float(i / 4))
			var f: float = [0.12, 0.35, 0.6, 0.85, 0.97][i % 5]
			_teles.append(_make(w, at, Vector2.from_angle(0.5 + 0.9 * float(i)), f, 0.8))
		return
	var page := int(G.args.get("page", "0"))
	var rows := 8
	var col_w := (sz.x - 20.0) / 5.0
	var row_h := (sz.y - 60.0) / float(rows)
	var heads: Array[String] = ["lands", "30 %", "70 %", "hot", "fired"]
	for c in 5:
		_labels.append({"at": Vector2(10.0 + col_w * (float(c) + 0.5), 30.0), "txt": heads[c], "size": 18})
	for r in rows:
		var idx := page * rows + r
		if idx >= WARN.size():
			break
		var w: Dictionary = WARN[idx]
		var cy := 60.0 + row_h * (float(r) + 0.5)
		_labels.append({"at": Vector2(12.0, 60.0 + row_h * float(r) + 16.0), "txt": String(w.label), "size": 17, "left": true})
		for c in 5:
			var cx := 10.0 + col_w * (float(c) + 0.5)
			# everything is shown at the same scale: the biggest shape of the page fits its cell
			var k := 0.56
			var at := Vector2(cx, cy + 10.0)
			var dir := Vector2.RIGHT
			if int(w.shape) == 2:
				at = Vector2(cx - col_w * 0.42, cy + 26.0)
				dir = Vector2(1.0, -0.38).normalized()
				k = (col_w * 0.86) / float(w.len)
			elif int(w.shape) == 1:
				at = Vector2(cx - float(w.r) * k * 0.45, cy + 10.0)
			var t := _make(w, at, dir, MOMENTS[c], 1.0)
			# scale the copy, not the truth: sizes are world px x k
			t.r *= k
			t.length *= k
			t.width *= (k if int(w.shape) != 2 else 1.0)
			_teles.append(t)


func _process(_dt: float) -> void:
	_frames += 1
	_paint.queue_redraw()
	if _page == "cost" and not _done and _us.size() >= SAMPLES:
		_done = true
		var s := _us.duplicate()
		s.sort()
		print("RANGECOST warn20_us=%.1f p20=%.1f p80=%.1f mean=%.1f samples=%d reps=%d" % [
			s[s.size() / 2], s[s.size() / 5], s[s.size() * 4 / 5], _mean(s), s.size(), REPS])


func _mean(a: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in a:
		sum += v
	return sum / maxf(float(a.size()), 1.0)


func _paint_all(ci: CanvasItem) -> void:
	if _page == "cost":
		var t0 := Time.get_ticks_usec()
		for rep in REPS:
			for t in _teles:
				t.paint(ci)
		var us := float(Time.get_ticks_usec() - t0) / float(REPS)
		if _frames >= FROM_FRAME and _us.size() < SAMPLES:
			_us.append(us)
		return
	for t in _teles:
		t.paint(ci)
	for l in _labels:
		var txt: String = l.txt
		var size: int = l.size
		var at: Vector2 = l.at
		if not l.get("left", false):
			at.x -= G.font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
		ci.draw_string(G.font_bold, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Pal.DARK)
