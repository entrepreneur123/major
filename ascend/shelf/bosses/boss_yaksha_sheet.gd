extends Node
## Dev tool for 쌍칼 야차 (src/enemies/boss_yaksha.gd): `--tool=boss_yaksha_sheet --yaksha=PAGE`.
##   states   (default) the figure in every key state, on one sheet
##   strip    one move frame by frame, with the warning it paints:
##            --move=cut|flurry|fan|phase|death|enter|walk
##            [--from=SEC --to=SEC] the part of the move's timeline to show (default: all of it)
##            [--n=24] how many frames (evenly spaced, on 60 fps steps)   [--cols=6] [--sc=1.0]
##   trace    no sheet: the real game runs and every change of the boss's state is printed with the
##            real clock (`YAKSHA rt=… t=… state=… hp=…`), so a recording can be aimed at one move.
##            [--yaksha-hp=0.55] set the boss to that share of its HP when it has arrived (to reach
##            the half-HP beat or the death quickly). Use with --stage=6 --idle --invincible or --bot.
##            [--yaksha-nodash] the hero's dash never comes off cooldown: the bot has to WALK out of
##            everything (the walk-only fairness soak).
## Sheets: add --shots=DIR --shot-at=0.6 (RES=720x1600). The figures are posed by hand through
## Enemy.sheet_pose(), with the same clips and springs the fight uses.

const DT := 1.0 / 60.0
const RUN := Vector2(170.0, 0.0)        # the sheet's dash: this far along x (the fight's is a line across the court)

var _page: String = "states"
var _layer: CanvasLayer
var _labels: Array[Dictionary] = []
var _cells: Array[Dictionary] = []      # {"e": Enemy, "teles": Array, "box": Node2D}
var _paint: Painter
var _last_state: StringName = &""
var _hp_set: bool = false
var _no_dash: bool = false


class Painter extends Node2D:
	var tool_node: Node
	var fn: StringName = &"_paint_labels"
	var arg: int = -1
	func _draw() -> void:
		tool_node.call(fn, self, arg)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = String(G.args.get("yaksha", "states"))
	_no_dash = G.args.has("yaksha-nodash")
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
	if _no_dash and G.world.player != null and G.world.player.cd_dash.left() < 50.0:
		G.world.player.cd_dash.start(99.0)
	var b := G.world.boss()
	if b == null:
		if _last_state != &"" and _last_state != &"gone":
			_last_state = &"gone"
			print("YAKSHA rt=%.3f t=%.3f state=gone" % [G.rt, G.t])
		return
	if not _hp_set and G.args.has("yaksha-hp") and b.state != &"spawn":
		_hp_set = true
		b.hp = b.max_hp * float(G.args["yaksha-hp"])
	if b.state != _last_state:
		_last_state = b.state
		var pl := G.world.player
		print("YAKSHA rt=%.3f t=%.3f state=%s hp=%.0f/%.0f pos=(%.0f, %.0f) hero=%.0f/%.0f at (%.0f, %.0f) teles=%d" % [G.rt, G.t, b.state, b.hp, b.max_hp,
				b.position.x, b.position.y, pl.hp, pl.max_hp, pl.position.x, pl.position.y, G.world.telegraphs.size()])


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
	var list: Array = _cells[i].teles
	for t: Telegraph in list:
		t.paint(ci)


## One yaksha in its own box (scaled), with the warnings painted under it.
func _cell(at: Vector2, sc: float, teles: Array = []) -> Enemy:
	var box := Node2D.new()
	box.position = at
	box.scale = Vector2(sc, sc)
	_layer.add_child(box)
	var e := EnemyDB.make_preview(&"boss_yaksha")
	e.preview = false
	e.targetable = true
	e.seed_id = 7
	_cells.append({"e": e, "teles": teles, "box": box})
	if not teles.is_empty():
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

func _timeline(move: String) -> Array:
	match move:
		"cut":
			return [[&"idle", 0.2, {}], [&"cut_wind", 0.8, {"wind": 0.8}], [&"cut_dash", 0.1, {"dash": true}],
				[&"cut_rec", 1.05, {"rec": 1.05, "far": true}], [&"idle", 0.2, {"far": true}]]
		"flurry":
			return [[&"idle", 0.2, {}], [&"fl_wind", 0.78, {"wind": 0.78}], [&"fl_hit", 0.26, {"beat": 0}], [&"fl_hit", 0.26, {"beat": 1}],
				[&"fl_hit", 0.3, {"beat": 2}], [&"fl_rec", 1.2, {"rec": 1.2}], [&"idle", 0.2, {}]]
		"fan":
			return [[&"idle", 0.2, {}], [&"leap", 0.46, {"leap": true}], [&"fan_aim", 0.5, {"aim_t": 0.5}],
				[&"fan_throw", 1.1, {"rec": 1.1, "aim_t": 0.5}], [&"idle", 0.2, {}]]
		"phase":
			return [[&"idle", 0.2, {}], [&"phase", 1.5, {}], [&"idle", 0.3, {"p2": true}]]
		"death":
			return [[&"idle", 0.1, {}], [&"death", 1.3, {"death": true}]]
		"enter":
			return [[&"enter", 1.0, {}], [&"idle", 0.4, {}]]
		"walk":
			return [[&"idle", 1.4, {"run": 170.0, "moving": true}]]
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
			e.position = Vector2.ZERO
			if o.has("death"):
				o["death"] = local
			if o.has("dash"):
				e.position = RUN * (1.0 - pow(1.0 - clampf(local / dur, 0.0, 1.0), 2.0))
			if o.has("far"):
				e.position = RUN
			if o.has("leap"):
				var v := clampf((local / dur - 0.2) / 0.8, 0.0, 1.0)
				o["alt"] = 480.0 * v * (1.0 - v)
				e.position = Vector2(-150.0 * v, 0.0)
			if seg[0] == &"fan_aim" or seg[0] == &"fan_throw":
				e.position = Vector2(-150.0, 0.0)
			e.call(&"sheet_pose", seg[0], local, o)
			return [seg[0], local]
		acc += dur
	return [&"idle", 0.0]


func _tele(shape: int, at: Vector2, dir: Vector2, dur: float, local: float, fired: bool) -> Telegraph:
	var tele := Telegraph.new()
	tele.shape = shape
	tele.pos = at
	tele.dir = dir
	tele.dur = dur
	tele.t = minf(local, dur)
	tele.fired = fired
	tele.after_t = maxf(local - dur, 0.0) if fired else 0.0
	return tele


## The warnings a move paints, at time `t` of its timeline.
func _teles_at(move: String, t: float) -> Array:
	var out: Array = []
	var local := t - 0.2            # every attack's timeline starts with 0.2 s of idle
	if local < 0.0:
		return out
	match move:
		"cut":
			if local <= 0.8 + 0.034:
				var tele := _tele(Telegraph.Shape.STRIP, Vector2.ZERO, Vector2.RIGHT, 0.8, local, local >= 0.8)
				tele.length = RUN.x + 130.0
				tele.width = 60.0
				out.append(tele)
		"flurry":
			for k in 3:
				var dur := 0.78 + 0.26 * float(k)
				if local <= dur + 0.034:
					var tele := _tele(Telegraph.Shape.SECTOR, Vector2(45.0 * float(k), 0.0), Vector2.RIGHT, dur, local, local >= dur)
					tele.r = 156.0
					tele.half = deg_to_rad(40.0)
					out.append(tele)
		"fan":
			if local <= 0.96 + 0.034:
				for i in 3:
					var tele := _tele(Telegraph.Shape.STRIP, Vector2(-150.0, 0.0), Vector2.RIGHT.rotated(deg_to_rad(17.0) * float(i - 1)), 0.96, local, local >= 0.96)
					tele.length = 300.0
					tele.width = 24.0
					out.append(tele)
	return out


# --- page: one move, frame by frame -----------------------------------------------------------------------------

func _build_strip() -> void:
	var vs := _size()
	var move := String(G.args.get("move", "cut"))
	var tl := _timeline(move)
	var t0 := float(G.args.get("from", "0"))
	var t1 := float(G.args.get("to", str(_total(tl))))
	var n := int(G.args.get("n", "24"))
	var cols := int(G.args.get("cols", "6"))
	var rows := int(ceil(float(n) / float(cols)))
	var cw := vs.x / float(cols)
	var ch := (vs.y - 70.0) / float(rows)
	var sc := float(G.args.get("sc", str(minf(cw / 520.0, ch / 330.0))))
	_label(Vector2(vs.x * 0.5, 40.0), "쌍칼 야차 — %s  %.2f s → %.2f s" % [move, t0, t1], 24)
	for k in n:
		var t := t0 + (t1 - t0) * float(k) / float(maxi(n - 1, 1))
		t = roundf(t / DT) * DT
		var at := Vector2(cw * (float(k % cols) + 0.42), 70.0 + ch * float(k / cols) + ch - 34.0)
		var e := _cell(at, sc, _teles_at(move, t))
		# walk the springs up to this frame: the same ticks the fight would have run
		_put(e, tl, 0.0, 0.0)
		var steps := int(round(t / DT))
		var where: Array = [&"idle", 0.0]
		for i in range(1, steps + 1):
			where = _put(e, tl, float(i) * DT, DT)
		if e.position.x < 0.0:
			var box: Node2D = _cells[_cells.size() - 1].box
			box.position.x -= e.position.x * sc * 0.8      # (it leapt back inside its cell: keep it in view)
		_label(at + Vector2(cw * 0.08, 26.0), "%.2f  %s %.2f" % [t, where[0], where[1]], 12, Pal.MID)


# --- page: every key state ---------------------------------------------------------------------------------------

func _build_states() -> void:
	var vs := _size()
	_label(Vector2(vs.x * 0.5, 44.0), "쌍칼 야차 — 상태", 26)
	# [label, move, time on that move's timeline]
	var shots := [
		["대기", "walk", -1.0], ["질주", "walk", 0.35], ["등장", "enter", 0.2],
		["일섬 예고", "cut", 0.9], ["일섬", "cut", 1.05], ["베고 난 뒤", "cut", 1.5],
		["난무 예고", "flurry", 0.9], ["난무 1", "flurry", 1.0], ["난무 3", "flurry", 1.52],
		["숨 고르기", "flurry", 2.3], ["도약", "fan", 0.48], ["비수 예고", "fan", 1.1],
		["비수", "fan", 1.2], ["칼 뽑기", "fan", 1.95], ["분신", "phase", 1.05],
		["피격", "hurt", 0.0], ["무릎", "death", 0.86], ["쓰러짐", "death", 1.3],
	]
	var cols := 3
	var rows := int(ceil(float(shots.size()) / float(cols)))
	var cw := vs.x / float(cols)
	var ch := (vs.y - 80.0) / float(rows)
	var sc := minf(cw / 430.0, ch / 300.0)
	for k in shots.size():
		var rec: Array = shots[k]
		var move: String = rec[1]
		var t: float = rec[2]
		var at := Vector2(cw * (float(k % cols) + 0.45), 80.0 + ch * float(k / cols) + ch - 46.0)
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
			e = _cell(at, sc, _teles_at(move, t))
			_put(e, tl, 0.0, 0.0)
			for i in range(1, int(round(t / DT)) + 1):
				_put(e, tl, float(i) * DT, DT)
		var box: Node2D = _cells[_cells.size() - 1].box
		box.position.x -= e.position.x * sc * 0.8       # (a figure that has moved inside its cell: keep it in view)
		_label(Vector2(cw * (float(k % cols) + 0.5), at.y + 36.0), rec[0], 18)
