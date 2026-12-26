extends Node
## Dev tool of the "ranges" pass: what the enemies' warnings look like, and what they cost to draw.
##   --tool=range_sheet --sheet=warn   every circle and fan warning in the game (its real shape, size
##                                      and owner kind) at five moments of its wind-up: stamp, 30 %,
##                                      70 %, hot, fired. Run it at RES=1440x3200 (true proportions at
##                                      about the game's zoom on a 2x canvas).
##   --tool=range_sheet --sheet=lanes  the three lanes the same way (RES=1440x900).
##   --tool=range_sheet --sheet=hero   the hero's side next to it: every job's reach ring (all of it
##                                      out / as it stands while he waits), its area mark, and a hero
##                                      shot beside an enemy shot (RES=1440x2200; needs --play).
##   --tool=range_sheet --sheet=rings  the edge of the reach of every job (src/game/reach.gd), all at one size,
##                                      with the hero's height beside it (RES=1440x2560; needs --play).
##   --tool=range_sheet --sheet=crowd  the REAL game (nothing frozen, nobody at the stick): at 0.5 s
##                                      (--crowd-at=T) twenty enemies sprout in a ring round the hero and walk in. For
##                                      looking at the reach mark while he waits, as they reach its
##                                      edge, and in the thick of twenty (--play --invincible --rec=..).
##   --tool=range_sheet --sheet=cost   the same 16 warnings + 4 more = 20 on one canvas, painted REPS
##                                      times a frame inside one _draw and timed: prints
##                                      "RANGECOST warn20_us=<median microseconds for ONE pass of 20>
##                                      ... reach_us=<the hero's reach mark, fully out, once>
##                                      hoop_us=<one hoop of the kit> link_ring_us=<the chain's link
##                                      ring> spot_us=<the pirate's spot>" (each painted once).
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
var _cells: Array[Dictionary] = []     # {"t": Telegraph, "at": canvas px, "z": zoom}
var _us := PackedFloat32Array()
var _rus := PackedFloat32Array()
var _frames: int = 0
var _done: bool = false


class Painter extends Node2D:
	var host: Node
	func _draw() -> void:
		host.call(&"_paint_all", self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = String(G.args.get("sheet", "warn"))
	if _page == "crowd":
		return                      # the game itself runs: this page only adds the crowd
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
	# TRUE proportions: every warning is built in world px at its real size and painted through a
	# transform at about the game's zoom (1.15 on a 1440 px wide canvas = what a 720 px phone shows
	# at 2x). --sheet=warn: the circles and the fans; --sheet=lanes: the three lanes.
	var k := sz.x / 1440.0
	if _page == "hero":
		_build_hero(k)
		return
	if _page == "rings":
		_build_rings(k)
		return
	var heads: Array[String] = ["lands", "30 %", "70 %", "hot (last 0.08 s)", "fired"]
	if _page == "lanes":
		var zl := 1.0 * k
		var cw := sz.x / 3.0
		var col := 0
		for w in WARN:
			if int(w.shape) != 2:
				continue
			_labels.append({"at": Vector2(cw * float(col) + 20.0 * k, 44.0 * k), "txt": String(w.label), "size": int(30.0 * k), "left": true})
			for c in 5:
				var y := (150.0 + 150.0 * float(c)) * k
				_labels.append({"at": Vector2(cw * float(col) + 20.0 * k, y - 46.0 * k), "txt": heads[c], "size": int(20.0 * k), "left": true, "soft": true})
				var t := _make(w, Vector2.ZERO, Vector2.RIGHT, MOMENTS[c], 1.0)
				_cells.append({"t": t, "at": Vector2(cw * float(col) + 36.0 * k, y), "z": zl})
			col += 1
		return
	var z := 1.15 * k
	var cw2 := sz.x / 5.0
	for c in 5:
		_labels.append({"at": Vector2(cw2 * (float(c) + 0.5), 40.0 * k), "txt": heads[c], "size": int(26.0 * k)})
	var y0 := 70.0 * k
	for w in WARN:
		if int(w.shape) == 2:
			continue
		var rad: float = w.r
		var tall := 2.0 * rad * z
		var shift := 0.0
		if int(w.shape) == 1:
			tall = 2.0 * rad * sin(minf(deg_to_rad(float(w.half)), PI * 0.5)) * z
			shift = -rad * 0.5 * z
		var row_h := tall + 62.0 * k
		_labels.append({"at": Vector2(14.0 * k, y0 + 26.0 * k), "txt": String(w.label), "size": int(24.0 * k), "left": true})
		for c in 5:
			var t2 := _make(w, Vector2.ZERO, Vector2.RIGHT, MOMENTS[c], 1.0)
			_cells.append({"t": t2, "at": Vector2(cw2 * (float(c) + 0.5) + shift, y0 + 40.0 * k + tall * 0.5), "z": z})
		y0 += row_h


func _process(delta: float) -> void:
	if _page == "crowd":
		_crowd_tick()
		return
	# the world is frozen: this tool drives the clocks (the shot / quit tool reads G.rt)
	var dt := G.fixed_dt if G.fixed_dt > 0.0 else minf(delta, 0.05)
	G.rt += dt
	G.t += dt
	G.frame += 1
	_frames += 1
	_paint.queue_redraw()
	if _page == "cost" and not _done and _us.size() >= SAMPLES:
		_done = true
		var s := _us.duplicate()
		s.sort()
		var rs := _rus.duplicate()
		rs.sort()
		_hus.sort()
		_lus.sort()
		_sus.sort()
		print("RANGECOST warn20_us=%.1f p20=%.1f p80=%.1f mean=%.1f samples=%d reps=%d reach_us=%.1f hoop_us=%.1f link_ring_us=%.1f spot_us=%.1f" % [
			s[s.size() / 2], s[s.size() / 5], s[s.size() * 4 / 5], _mean(s), s.size(), REPS, rs[rs.size() / 2],
			_hus[_hus.size() / 2], _lus[_lus.size() / 2], _sus[_sus.size() / 2]])


var _hus := PackedFloat32Array()   # one Fx.hoop
var _lus := PackedFloat32Array()   # the chain's link ring
var _sus := PackedFloat32Array()   # the pirate's spot
var _mark_gd: Array = []           # [chain script, pirate script, this build has the marks]


func _mean(a: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in a:
		sum += v
	return sum / maxf(float(a.size()), 1.0)


## Does this job still draw that mark itself? (Most were handed over to the brush books.)
static func _has(sc: GDScript, fn: String) -> bool:
	for m: Dictionary in sc.get_script_method_list():
		if m.name == fn:
			return true
	return false


func _paint_all(ci: CanvasItem) -> void:
	if _page == "cost":
		var t0 := Time.get_ticks_usec()
		for rep in REPS:
			for t in _teles:
				t.paint(ci)
		var us := float(Time.get_ticks_usec() - t0) / float(REPS)
		# the hero's reach mark, fully out, the same way (a build without it prints 0)
		var rus := 0.0
		if G.player != null and G.player.has_method(&"reach_paint"):
			ci.draw_set_transform(Vector2(360.0, 800.0), 0.0, Vector2.ONE)
			var t1 := Time.get_ticks_usec()
			for rep in REPS:
				G.player.call(&"reach_paint", ci, 1.0)
			rus = float(Time.get_ticks_usec() - t1) / float(REPS)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# the jobs' own area marks beside ONE hoop of the kit, which is what each of them replaced
		# (a build without the marks prints 0 for them)
		var at := Vector2(360.0, 800.0)
		var t2 := Time.get_ticks_usec()
		for rep in REPS:
			Fx.hoop(ci, at, 120.0, 4.0, Pal.PIRATE, 7)
		var hus := float(Time.get_ticks_usec() - t2) / float(REPS)
		var lus := 0.0
		var sus := 0.0
		if _mark_gd.is_empty():
			_mark_gd = [load("res://src/jobs/chain.gd"), load("res://src/jobs/pirate.gd"), _has(load("res://src/jobs/chain.gd"), "_link_ring") and _has(load("res://src/jobs/pirate.gd"), "_spot")]
		if _mark_gd[2]:
			var chain: GDScript = _mark_gd[0]
			var pirate: GDScript = _mark_gd[1]
			var t3 := Time.get_ticks_usec()
			for rep in REPS:
				chain.call(&"_link_ring", ci, at, 110.0, 4.0, Pal.CHAIN)
			lus = float(Time.get_ticks_usec() - t3) / float(REPS)
			var t4 := Time.get_ticks_usec()
			for rep in REPS:
				pirate.call(&"_spot", ci, at, 120.0, 3.2, 9.0)
			sus = float(Time.get_ticks_usec() - t4) / float(REPS)
		if _frames >= FROM_FRAME and _us.size() < SAMPLES:
			_us.append(us)
			_rus.append(rus)
			_hus.append(hus)
			_lus.append(lus)
			_sus.append(sus)
		return
	if _page == "rings":
		_paint_rings(ci)
	if _page == "hero":
		_paint_hero(ci)
	for cell in _cells:
		var zz: float = cell.z
		ci.draw_set_transform(cell.at, 0.0, Vector2(zz, zz))
		var tt: Telegraph = cell.t
		tt.paint(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for l in _labels:
		var txt: String = l.txt
		var size: int = l.size
		var at: Vector2 = l.at
		if not l.get("left", false):
			at.x -= G.font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
		ci.draw_string(G.font_bold, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Pal.MID if l.get("soft", false) else Pal.DARK)


# --- the hero's side ------------------------------------------------------------------------------------

const HERO_JOBS: Array[String] = ["chain", "ninja", "pirate", "novice"]
const HERO_NOTE: Array[String] = ["links: a bar, a rivet", "thin leaning cuts", "short heavy stubs", "plain dots"]

var _jobs: Array = []
var _hz: float = 1.0


func _build_rings(k: float) -> void:
	_hz = k
	var i := 0
	for id: StringName in Reach.ROWS:
		_labels.append({"at": Vector2((180.0 + 360.0 * float(i % 4)) * k, (24.0 + 372.0 * float(i / 4)) * k), "txt": String(id), "size": int(24.0 * k)})
		i += 1


func _paint_rings(ci: CanvasItem) -> void:
	var p: Player = G.player
	if p == null:
		return
	var keep: Job = p.job
	var i := 0
	for id: StringName in Reach.ROWS:
		var j: Job = (load("res://src/jobs/%s.gd" % id) as GDScript).new()
		p.job = j
		var col := Pal.tint(p.job_accent(), 0.3 if p.job_accent() == Pal.HERO else Player.REACH_TINT)
		ci.draw_set_transform(Vector2(180.0 + 360.0 * float(i % 4), 215.0 + 372.0 * float(i / 4)) * _hz, 0.0, Vector2(_hz, _hz))
		Reach.paint(ci, id, 150.0, 1.0, col)
		Ink.stroke(ci, Vector2(0.0, 0.0), Vector2(0.0, -76.0), 4.0, Pal.DARK)
		i += 1
	p.job = keep


func _build_hero(k: float) -> void:
	_hz = 1.15 * k
	for id in HERO_JOBS:
		var sc: GDScript = load("res://src/jobs/%s.gd" % id)
		_jobs.append(sc.new())
	var heads: Array[String] = ["reach: an enemy comes up to its edge", "reach: he stands and waits", "an area of his own, before it lands"]
	for c in 3:
		_labels.append({"at": Vector2((250.0 + 470.0 * float(c)) * k, 44.0 * k), "txt": heads[c], "size": int(22.0 * k)})
	for i in HERO_JOBS.size():
		_labels.append({"at": Vector2(16.0 * k, (96.0 + 400.0 * float(i)) * k), "txt": "%s — %s" % [HERO_JOBS[i], HERO_NOTE[i]], "size": int(24.0 * k), "left": true})
	_labels.append({"at": Vector2(16.0 * k, 1716.0 * k), "txt": "the same size on the enemy's side, and the two shots", "size": int(24.0 * k), "left": true})
	_labels.append({"at": Vector2(250.0 * k, 2150.0 * k), "txt": "enemy: red, filled, a clock", "size": int(22.0 * k), "soft": true})
	_labels.append({"at": Vector2(720.0 * k, 2150.0 * k), "txt": "enemy shot: solid, on its ground mark", "size": int(22.0 * k), "soft": true})
	_labels.append({"at": Vector2(1190.0 * k, 2150.0 * k), "txt": "hero shot: hollow, job colour (both drawn 2x)", "size": int(22.0 * k), "soft": true})
	var w := {"kind": &"bomber", "shape": 0, "r": 85.0, "dur": 0.9, "heavy": true}
	_cells.append({"t": _make(w, Vector2.ZERO, Vector2.RIGHT, 0.6, 1.0), "at": Vector2(250.0 * k, 1930.0 * k), "z": _hz})
	for team in 2:
		var pr := Projectile.new()
		pr.team = 1 - team
		pr.vel = Vector2(520.0, 0.0)
		pr.radius = 9.0
		pr.height = 40.0
		pr.travelled = 200.0
		pr.style = &"stone"
		pr.col = Pal.CHAIN
		pr.material = Ink.mat()
		pr.position = Vector2((720.0 + 470.0 * float(team)) * k, 1960.0 * k)
		pr.scale = Vector2(_hz * 2.0, _hz * 2.0)
		_layer.add_child(pr)


func _paint_hero(ci: CanvasItem) -> void:
	var p: Player = G.player
	if p == null or not p.has_method(&"reach_paint"):
		return
	var k := _hz / 1.15
	var keep: Job = p.job
	var pirate: GDScript = load("res://src/jobs/pirate.gd")
	var chain: GDScript = load("res://src/jobs/chain.gd")
	for i in _jobs.size():
		p.job = _jobs[i]
		var y := (290.0 + 400.0 * float(i)) * k
		ci.draw_set_transform(Vector2(250.0 * k, y), 0.0, Vector2(_hz, _hz))
		p.call(&"reach_paint", ci, 1.0)
		Ink.disc(ci, Vector2.ZERO, 3.0, Pal.DARK)
		ci.draw_set_transform(Vector2(720.0 * k, y), 0.0, Vector2(_hz, _hz))
		p.call(&"reach_paint", ci, 0.7)
		Ink.disc(ci, Vector2.ZERO, 3.0, Pal.DARK)
		ci.draw_set_transform(Vector2(1190.0 * k, y), 0.0, Vector2(_hz, _hz))
		match HERO_JOBS[i]:
			"chain":
				if _has(chain, "_link_ring"):
					chain.call(&"_link_ring", ci, Vector2.ZERO, 110.0, 4.0, Pal.CHAIN)
			"pirate":
				if _has(pirate, "_spot"):
					pirate.call(&"_spot", ci, Vector2.ZERO, 120.0, 3.2, 9.0)
				Fx.hoop(ci, Vector2.ZERO, 120.0 * 0.55, 2.0, Pal.PIRATE, 7)
	p.job = keep
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- a crowd of twenty round the hero (the real game) -------------------------------------------------------

const CROWD: Array[StringName] = [&"grunt", &"grunt", &"slime", &"grunt", &"shield", &"grunt", &"slime", &"grunt", &"mite", &"grunt"]

var _crowded: bool = false


func _crowd_tick() -> void:
	var w := G.world
	var p := G.player
	if _crowded or w == null or p == null or G.rt < float(G.args.get("crowd-at", "0.5")):
		return
	_crowded = true
	for i in 20:
		var a := TAU * (float(i) + 0.35) / 20.0
		var at := p.position + Vector2.from_angle(a) * (285.0 + 45.0 * float(i % 3))
		w.spawn_enemy(CROWD[i % CROWD.size()], Mx.clamp_to_rect(at, Cfg.ARENA, 40.0))
	print("RANGECROWD spawned=20 enemies=%d" % w.enemies.size())
