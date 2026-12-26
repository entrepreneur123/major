extends Node
## Dev tool for 두억시니 (src/enemies/boss_ogre.gd): `--tool=boss_ogre_sheet --ogre=PAGE`.
##   states   (default) the figure in every key state, on one sheet
##   strip    one move frame by frame, with the warning it paints: --move=slam|sweep|charge|roar|death|enter|walk
##            [--from=SEC --to=SEC] the part of the move's timeline to show (default: all of it)
##            [--n=24] how many frames (evenly spaced; 60 fps steps are used when the span is short enough)
##            [--cols=6] [--sc=1.0] (figure scale; default fits the cell)
##            [--ceil=240] the court's top edge is that many px above its feet (the mace must stay under it)
##   trace    no sheet: the real game runs and every change of the boss's state is printed with the
##            real clock (`OGRE rt=… t=… state=… hp=…`), so a recording can be aimed at one move.
##            [--ogre-hp=0.55] set the boss to that share of its HP when it has arrived (to reach the
##            half-HP roar or the death quickly). Use with --stage=3 --idle --invincible or --bot.
## Sheets: add --shots=DIR --shot-at=0.6 (RES=720x1600). The figures are posed by hand through
## Enemy.sheet_pose(), with the same clips, springs and smears the fight uses.

const DT := 1.0 / 60.0

var _page: String = "states"
var _layer: CanvasLayer
var _labels: Array[Dictionary] = []
var _cells: Array[Dictionary] = []      # {"e": Enemy, "tele": Telegraph or null, "box": Node2D}
var _paint: Painter
var _last_state: StringName = &""
var _hp_set: bool = false


class Painter extends Node2D:
	var tool_node: Node
	var fn: StringName = &"_paint_labels"
	var arg: int = -1
	func _draw() -> void:
		tool_node.call(fn, self, arg)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = String(G.args.get("ogre", "states"))
	if _page == "trace":
		return
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bg)
	_build.call_deferred()


func _process(_delta: float) -> void:
	if _page == "trace":
		_trace()
		return
	if G.world != null and G.world.process_mode != Node.PROCESS_MODE_DISABLED:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false
		if G.ui != null:
			G.ui.process_mode = Node.PROCESS_MODE_DISABLED
			G.ui.set("visible", false)
	G.rt += DT
	G.frame += 1


func _trace() -> void:
	if G.world == null:
		return
	var b := G.world.boss()
	if b == null:
		if _last_state != &"" and _last_state != &"gone":
			_last_state = &"gone"
			print("OGRE rt=%.3f t=%.3f state=gone" % [G.rt, G.t])
		return
	if not _hp_set and G.args.has("ogre-hp") and b.state != &"spawn":
		_hp_set = true
		b.hp = b.max_hp * float(G.args["ogre-hp"])
	if b.state != _last_state:
		_last_state = b.state
		var pl := G.world.player
		print("OGRE rt=%.3f t=%.3f state=%s hp=%.0f/%.0f pos=(%.0f, %.0f) hero=%.0f/%.0f at (%.0f, %.0f)" % [G.rt, G.t, b.state, b.hp, b.max_hp,
				b.position.x, b.position.y, pl.hp, pl.max_hp, pl.position.x, pl.position.y])


func _size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _label(at: Vector2, txt: String, size: int = 18, col: Color = Pal.DARK) -> void:
	_labels.append({"at": at, "txt": txt, "size": size, "col": col})


func _paint_labels(ci: CanvasItem, _arg: int) -> void:
	for l in _labels:
		var txt: String = l.txt
		var size: int = l.size
		var at: Vector2 = l.at
		var w := G.font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		ci.draw_string(G.font_bold, at - Vector2(w * 0.5, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, l.col)


func _paint_tele(ci: CanvasItem, i: int) -> void:
	var t: Telegraph = _cells[i].tele
	if t != null:
		t.paint(ci)


## One ogre in its own box (scaled), with an optional warning painted under it.
func _cell(at: Vector2, sc: float, tele: Telegraph = null) -> Enemy:
	var box := Node2D.new()
	box.position = at
	box.scale = Vector2(sc, sc)
	_layer.add_child(box)
	var e := EnemyDB.make_preview(&"boss_ogre")
	e.preview = false
	e.targetable = true
	e.seed_id = 7
	_cells.append({"e": e, "tele": tele, "box": box})
	if tele != null:
		var g := Painter.new()
		g.tool_node = self
		g.fn = &"_paint_tele"
		g.arg = _cells.size() - 1
		g.material = Ink.mat()
		box.add_child(g)
	box.add_child(e)
	return e


func _build() -> void:
	if _page == "strip":
		_build_strip()
	else:
		_build_states()
	_paint = Painter.new()
	_paint.tool_node = self
	_layer.add_child(_paint)


# --- timelines: [state, seconds, opts] ---------------------------------------------------------------------

const AIM := Vector2(128.0, 0.0)

func _timeline(move: String) -> Array:
	match move:
		"slam":
			return [[&"idle", 0.2, {}], [&"slam_wind", 1.0, {"wind": 1.0, "aim": AIM}], [&"slam_hit", 1.5, {"rec": 1.5, "aim": AIM}], [&"idle", 0.2, {}]]
		"sweep":
			return [[&"idle", 0.2, {}], [&"sweep_wind", 0.85, {"wind": 0.85}], [&"sweep_hit", 1.35, {"rec": 1.35, "aim": Vector2(-104.0, 6.0)}], [&"idle", 0.2, {}]]
		"charge":
			return [[&"idle", 0.2, {}], [&"charge_wind", 0.9, {"wind": 0.9}], [&"charge", 0.7, {"run": 600.0}],
				[&"sit", 1.6, {"rec": 1.6, "aim": Vector2(96.0, 10.0)}], [&"idle", 0.2, {}]]
		"roar":
			return [[&"idle", 0.2, {}], [&"roar", 1.15, {}], [&"idle", 0.3, {"p2": true}]]
		"death":
			return [[&"idle", 0.1, {}], [&"death", 1.12, {"death": true}]]
		"enter":
			return [[&"spawn", 0.05, {}], [&"enter", 0.9, {}], [&"idle", 0.4, {}]]
		"walk":
			return [[&"idle", 1.4, {"run": 85.0, "moving": true}]]
	return [[&"idle", 1.0, {}]]


func _total(tl: Array) -> float:
	var s := 0.0
	for seg: Array in tl:
		s += float(seg[1])
	return s


## Put `e` at time `t` of the timeline, advancing its springs by one tick (dt) or snapping (dt 0).
## Returns [state, seconds into it].
func _put(e: Enemy, tl: Array, t: float, dt: float) -> Array:
	var acc := 0.0
	var walked := 20.0
	for i in tl.size():
		var seg: Array = tl[i]
		var dur: float = seg[1]
		var o: Dictionary = (seg[2] as Dictionary).duplicate()
		var local := t - acc
		var last := i == tl.size() - 1
		if o.has("run"):
			walked += float(o.run) * clampf(local, 0.0, dur)
		if local < dur or last:
			o["walked"] = walked
			o["dt"] = dt
			if G.args.has("ceil"):
				o["ceil"] = -float(G.args["ceil"])
			if o.has("death"):
				o["death"] = local
			if o.has("run") and not o.has("moving"):
				o["moving"] = true
			e.call(&"sheet_pose", seg[0], local, o)
			return [seg[0], local]
		acc += dur
	return [&"idle", 0.0]


## The warning a move paints, at time `t` of its timeline (null = none on screen).
func _tele_at(move: String, tl: Array, t: float) -> Telegraph:
	var acc := 0.0
	for seg: Array in tl:
		var dur: float = seg[1]
		var local := t - acc
		var s: StringName = seg[0]
		var wind := s == &"slam_wind" or s == &"sweep_wind" or s == &"charge_wind"
		var fired := local >= 0.0 and local <= 0.034 and (s == &"slam_hit" or s == &"sweep_hit" or s == &"charge")
		if (wind and local >= 0.0 and local < dur) or fired:
			var tele := Telegraph.new()
			tele.dur = dur if wind else 1.0
			tele.t = local if wind else 1.0
			tele.fired = fired
			tele.after_t = local if fired else 0.0
			match move:
				"slam":
					tele.shape = Telegraph.Shape.CIRCLE
					tele.pos = AIM
					tele.r = 112.0
				"sweep":
					tele.shape = Telegraph.Shape.SECTOR
					tele.pos = Vector2.ZERO
					tele.r = 200.0
					tele.dir = Vector2.RIGHT
					tele.half = deg_to_rad(60.0)
				_:
					tele.shape = Telegraph.Shape.STRIP
					tele.pos = Vector2.ZERO
					tele.dir = Vector2.RIGHT
					tele.length = 420.0
					tele.width = 92.0
			return tele
		acc += dur
	return null


# --- page: one move, frame by frame -----------------------------------------------------------------------------

func _build_strip() -> void:
	var vs := _size()
	var move := String(G.args.get("move", "slam"))
	var tl := _timeline(move)
	var t0 := float(G.args.get("from", "0"))
	var t1 := float(G.args.get("to", str(_total(tl))))
	var n := int(G.args.get("n", "24"))
	var cols := int(G.args.get("cols", "6"))
	var rows := int(ceil(float(n) / float(cols)))
	var cw := vs.x / float(cols)
	var ch := (vs.y - 70.0) / float(rows)
	var sc := float(G.args.get("sc", str(minf(cw / 470.0, ch / 400.0))))
	_label(Vector2(vs.x * 0.5, 40.0), "두억시니 — %s  %.2f s → %.2f s" % [move, t0, t1], 24)
	for k in n:
		var t := t0 + (t1 - t0) * float(k) / float(maxi(n - 1, 1))
		t = roundf(t / DT) * DT
		var at := Vector2(cw * (float(k % cols) + 0.36), 70.0 + ch * float(k / cols) + ch - 34.0)
		var e := _cell(at, sc, _tele_at(move, tl, t))
		# walk the springs up to this frame: the same ticks the fight would have run
		_put(e, tl, 0.0, 0.0)
		var steps := int(round(t / DT))
		var where: Array = [&"idle", 0.0]
		for i in range(1, steps + 1):
			where = _put(e, tl, float(i) * DT, DT)
		_label(at + Vector2(cw * 0.14, 26.0), "%.2f  %s %.2f" % [t, where[0], where[1]], 12, Pal.MID)


# --- page: every key state ---------------------------------------------------------------------------------------

func _build_states() -> void:
	var vs := _size()
	_label(Vector2(vs.x * 0.5, 44.0), "두억시니 — 상태", 26)
	# [label, move, time on that move's timeline]
	var shots := [
		["대기", "walk", -1.0], ["걷기", "walk", 0.35], ["등장", "enter", 0.2],
		["내려찍기 예고", "slam", 0.85], ["내려찍기", "slam", 1.2], ["박힌 철퇴 당기기", "slam", 1.9],
		["휩쓸기 예고", "sweep", 0.85], ["휩쓸기", "sweep", 1.05], ["어질어질", "sweep", 1.7],
		["돌진 예고", "charge", 0.95], ["돌진", "charge", 1.4], ["주저앉음", "charge", 2.5],
		["포효", "roar", 0.8], ["피격", "hurt", 0.0], ["쓰러짐", "death", 1.0],
	]
	var cols := 3
	var rows := int(ceil(float(shots.size()) / float(cols)))
	var cw := vs.x / float(cols)
	var ch := (vs.y - 80.0) / float(rows)
	var sc := minf(cw / 560.0, ch / 470.0)
	for k in shots.size():
		var rec: Array = shots[k]
		var move: String = rec[1]
		var t: float = rec[2]
		var at := Vector2(cw * (float(k % cols) + 0.4), 80.0 + ch * float(k / cols) + ch - 52.0)
		var e: Enemy
		if move == "hurt":
			e = _cell(at, sc)
			e.call(&"sheet_pose", &"idle", 0.0, {})
			e.set(&"_ouch", 1.3)
			e.call(&"sheet_pose", &"idle", 0.02, {"dt": DT})
			e.squash = Vector2(0.9, 1.08)
		elif t < 0.0:
			e = _cell(at, sc)
			e.call(&"sheet_pose", &"idle", 0.0, {})
		else:
			var tl := _timeline(move)
			e = _cell(at, sc, _tele_at(move, tl, t))
			_put(e, tl, 0.0, 0.0)
			for i in range(1, int(round(t / DT)) + 1):
				_put(e, tl, float(i) * DT, DT)
		_label(Vector2(cw * (float(k % cols) + 0.5), at.y + 40.0), rec[0], 18)
