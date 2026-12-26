extends Node
## Dev tool for 먹구름 무당 (src/enemies/boss_shaman.gd): `--tool=boss_shaman_sheet --shaman=PAGE`.
##   states   (default) the figure in every key state, on one sheet
##   strip    one move frame by frame, with (some of) the marks it paints:
##            --move=ring|sweep|check|call|hop|phase|death|enter|walk
##            [--from=SEC --to=SEC] the part of the move's timeline to show (default: all of it)
##            [--shaman-staff=back] death: the staff tips backward (what it does next to a side wall)
##            [--n=24] how many frames (evenly spaced, on 60 fps steps)   [--cols=6] [--sc=1.0]
##   trace    no sheet: the real game runs and every change of the boss's state is printed with the
##            real clock (`SHAMAN rt=… t=… state=… hp=…`), so a recording can be aimed at one move.
##            [--shaman-hp=0.55] set the boss to that share of its HP when it has arrived (to reach
##            the half-HP beat or the death quickly). Use with --stage=9 --idle --invincible or --bot.
##            [--shaman-nodash] the hero's dash never comes off cooldown: the bot has to WALK out of
##            everything (the walk-only fairness soak).
##            [--shaman-stun=STATE:AT:SEC] stun the boss once, AT seconds into its first STATE (the
##            base gives a boss 30 % of SEC) — a staged beat must survive it.
##            Also printed: `CLOUD t=… mark=(x, y) hero_d=…` whenever the loose cloud paints its own
##            mark (hero_d = how far the hero stands from the middle of it at that moment),
##            `HOPTOP t=… head=…` when a hop carries its head over the top line, and
##            `STAFF t=… way=… lies from x=… to x=…` when the dying shaman lets go of its staff.
## Sheets: add --shots=DIR --shot-at=0.6 (RES=720x1600). The figures are posed by hand through
## Enemy.sheet_pose(), with the same clips and springs the fight uses. The marks on a strip are
## only the ones next to the figure (the whole picture is the fight's: record that).

const DT := 1.0 / 60.0
const HOP := Vector2(-230.0, 0.0)       # the sheet's hop: this far back
const HERO := Vector2(250.0, 0.0)       # where the sheet's hero stands

var _page: String = "states"
var _layer: CanvasLayer
var _labels: Array[Dictionary] = []
var _cells: Array[Dictionary] = []      # {"e": Enemy, "teles": Array, "box": Node2D}
var _paint: Painter
var _last_state: StringName = &""
var _hp_set: bool = false
var _no_dash: bool = false
var _stun_state: StringName = &""
var _stun_at: float = 0.0
var _stun_sec: float = 0.0
var _cl_seen: Telegraph = null
var _top_said: bool = false
var _seen_boss: Node2D = null
var _staff_said: bool = false


class Painter extends Node2D:
	var tool_node: Node
	var fn: StringName = &"_paint_labels"
	var arg: int = -1
	func _draw() -> void:
		tool_node.call(fn, self, arg)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = String(G.args.get("shaman", "states"))
	_no_dash = G.args.has("shaman-nodash")
	if _page == "trace":
		var sp := String(G.args.get("shaman-stun", "")).split(":", false)
		if sp.size() == 3:
			_stun_state = StringName(sp[0])
			_stun_at = float(sp[1])
			_stun_sec = float(sp[2])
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
	if b != null:
		_seen_boss = b
	elif is_instance_valid(_seen_boss) and not _staff_said and float(_seen_boss.get(&"_staff_gone")) >= 0.0:
		# (a dead body is no longer the World's boss: the staged fall is read off the body itself)
		_staff_said = true
		var way := float(_seen_boss.get(&"_staff_way"))
		var at: Vector2 = _seen_boss.get(&"_staff_at")
		var face := float(_seen_boss.get(&"facing"))
		var butt := _seen_boss.position.x + at.x * face
		print("STAFF t=%.3f body_x=%.0f facing=%.0f way=%.0f lies from x=%.0f to x=%.0f court x=%.0f..%.0f" % [G.t, _seen_boss.position.x, face, way,
				butt, butt + way * face * 200.0, Cfg.ARENA.position.x, Cfg.ARENA.end.x])
	if b == null:
		if _last_state != &"" and _last_state != &"gone":
			_last_state = &"gone"
			print("SHAMAN rt=%.3f t=%.3f state=gone" % [G.rt, G.t])
		return
	if not _hp_set and G.args.has("shaman-hp") and b.state != &"spawn" and b.state != &"enter":
		_hp_set = true
		b.hp = b.max_hp * float(G.args["shaman-hp"])
	if _stun_state != &"" and b.state == _stun_state and b.st >= _stun_at:
		_stun_state = &""
		b.stun(_stun_sec)
		print("SHAMAN rt=%.3f t=%.3f stunned %.2f s in %s at st=%.3f pos=(%.0f, %.0f)" % [G.rt, G.t, b.stun_t, b.state, b.st, b.position.x, b.position.y])
	var ct: Telegraph = b.get(&"_cl_tele")
	if ct != _cl_seen:
		_cl_seen = ct
		if ct != null:
			print("CLOUD t=%.3f mark=(%.0f, %.0f) r=%.0f hero_d=%.0f state=%s" % [G.t, ct.pos.x, ct.pos.y, ct.r, ct.pos.distance_to(G.world.player.position), b.state])
	if b.state == &"hop":
		if G.args.has("shaman-stun"):
			print("HOPTICK t=%.3f st=%.3f pos=(%.0f, %.0f) alt=%.0f stun=%.2f" % [G.t, b.st, b.position.x, b.position.y, b.air_h(), b.stun_t])
		var head := b.position.y - b.air_h() - b.body_h
		var top := float(b.call(&"_top_line"))       # (the court's top line, wherever this build's layout puts it)
		if head < top and not _top_said:
			_top_said = true
			print("HOPTOP t=%.3f head=%.0f top=%.0f" % [G.t, head, top])
	else:
		_top_said = false
	if b.state != _last_state:
		_last_state = b.state
		var pl := G.world.player
		print("SHAMAN rt=%.3f t=%.3f state=%s hp=%.0f/%.0f pos=(%.0f, %.0f) hero=%.0f/%.0f at (%.0f, %.0f) teles=%d alive=%d cloud=%s" % [G.rt, G.t, b.state, b.hp, b.max_hp,
				b.position.x, b.position.y, pl.hp, pl.max_hp, pl.position.x, pl.position.y, G.world.telegraphs.size(), G.world.alive_count(), str(b.get(&"_cl_on"))])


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


## One shaman in its own box (scaled), with the marks painted under it.
func _cell(at: Vector2, sc: float, teles: Array = []) -> Enemy:
	var box := Node2D.new()
	box.position = at
	box.scale = Vector2(sc, sc)
	_layer.add_child(box)
	var e := EnemyDB.make_preview(&"boss_shaman")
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
		"ring":
			return [[&"idle", 0.2, {}], [&"cast", 0.95, {"pat": 0, "wind": 0.95}], [&"chan", 0.85, {"pat": 0, "to_next": true, "land": true}],
				[&"chan", 0.34, {"pat": 0, "land": true}], [&"rec", 1.15, {"rec": 1.15}], [&"idle", 0.2, {}]]
		"sweep":
			return [[&"idle", 0.2, {}], [&"cast", 0.95, {"pat": 1, "wind": 0.95}], [&"chan", 0.42, {"pat": 1, "to_next": true, "land": true}],
				[&"chan", 0.42, {"pat": 1, "to_next": true, "land": true}], [&"chan", 0.42, {"pat": 1, "to_next": true, "land": true}],
				[&"chan", 0.34, {"pat": 1, "land": true}], [&"rec", 1.15, {"rec": 1.15}], [&"idle", 0.2, {}]]
		"check":
			return [[&"idle", 0.2, {}], [&"cast", 1.0, {"pat": 3, "wind": 1.0}], [&"chan", 0.8, {"pat": 3, "to_next": true, "land": true}],
				[&"chan", 0.34, {"pat": 3, "land": true}], [&"rec", 1.15, {"rec": 1.15}], [&"idle", 0.2, {}]]
		"call":
			return [[&"idle", 0.2, {}], [&"call", 0.9, {"pat": 2, "wind": 0.9}], [&"call_rec", 0.9, {"rec": 0.9, "land": true}], [&"idle", 0.2, {}]]
		"hop":
			return [[&"idle", 0.2, {}], [&"hop_tell", 0.45, {}], [&"hop", 0.36, {"hop": true, "land": true}],
				[&"hop_land", 0.34, {"far": true, "land": true}], [&"idle", 0.3, {"far": true}]]
		"phase":
			return [[&"idle", 0.2, {}], [&"phase", 1.7, {"phase": true}], [&"idle", 0.4, {"p2": true, "cloud": Vector2.ZERO, "cl_t": 9.0}]]
		"death":
			return [[&"idle", 0.1, {}], [&"death", 1.25, {"death": true, "land": true,
					"staff_way": -1.0 if String(G.args.get("shaman-staff", "")) == "back" else 1.0}]]
		"enter":
			return [[&"enter", 1.0, {}], [&"idle", 0.4, {}]]
		"walk":
			return [[&"idle", 1.4, {"run": 90.0, "moving": true}]]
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
			if local < DT * 0.999 and i > 0:
				o["fresh"] = true
			else:
				o.erase("land")
			if o.has("death"):
				o["death"] = local
			if o.has("to_next"):
				o["next"] = dur - local
			if o.has("hop"):
				var u := clampf(local / dur, 0.0, 1.0)
				o["alt"] = 4.0 * 180.0 * u * (1.0 - u)
				e.position = HOP * Mx.ease(Mx.E.IN_OUT_QUAD, u)
			if o.has("far"):
				e.position = HOP
			if o.has("run"):
				e.position = Vector2(walked - 20.0, 0.0)
			if o.has("phase"):
				var thrown := local - 0.46 * dur
				o["hat"] = thrown < 0.0
				if thrown >= 0.0:
					o["cloud"] = Vector2.ZERO
					o["cl_t"] = thrown
			e.call(&"sheet_pose", seg[0], local, o)
			return [seg[0], local]
		acc += dur
	return [&"idle", 0.0]


func _tele(at: Vector2, r: float, dur: float, local: float) -> Telegraph:
	var tele := Telegraph.new()
	tele.shape = Telegraph.Shape.CIRCLE
	tele.pos = at
	tele.r = r
	tele.dur = dur
	tele.t = clampf(local, 0.0, dur)
	tele.fired = local >= dur
	tele.after_t = maxf(local - dur, 0.0)
	return tele


## A mark that appears at `from` (seconds after the cast began) and falls at `to`.
func _add(out: Array, local: float, from: float, to: float, at: Vector2, r: float) -> void:
	if local >= from and local <= to + 0.034:
		out.append(_tele(at, r, to - from, local - from))


## The marks next to the figure, at time `t` of a move's timeline.
func _teles_at(move: String, t: float) -> Array:
	var out: Array = []
	var local := t - 0.2            # every cast's timeline starts with 0.2 s of idle
	if local < 0.0:
		return out
	match move:
		"ring":
			# the two marks of the ring beside its opening, and the middle
			_add(out, local, 0.0, 0.95, HERO + Vector2(-115.0, -115.0), 57.0)
			_add(out, local, 0.0, 0.95, HERO + Vector2(-115.0, 115.0), 57.0)
			_add(out, local, 0.4, 1.8, HERO, 120.0)
		"sweep":
			for j in 4:
				_add(out, local, 0.0, 0.95 + 0.42 * float(j), Vector2(150.0, -60.0 + 108.0 * float(j)), 66.0)
				_add(out, local, 0.0, 0.95 + 0.42 * float(j), Vector2(390.0, -60.0 + 108.0 * float(j)), 66.0)
		"check":
			_add(out, local, 0.0, 1.0, Vector2(175.0, -30.0), 73.0)
			_add(out, local, 0.0, 1.0, Vector2(325.0, 120.0), 73.0)
			_add(out, local, 1.0, 1.8, Vector2(325.0, -30.0), 73.0)
			_add(out, local, 1.0, 1.8, Vector2(175.0, 120.0), 73.0)
	return out


# --- page: one move, frame by frame -----------------------------------------------------------------------------

func _build_strip() -> void:
	var vs := _size()
	var move := String(G.args.get("move", "ring"))
	var tl := _timeline(move)
	var t0 := float(G.args.get("from", "0"))
	var t1 := float(G.args.get("to", str(_total(tl))))
	var n := int(G.args.get("n", "24"))
	var cols := int(G.args.get("cols", "6"))
	var rows := int(ceil(float(n) / float(cols)))
	var cw := vs.x / float(cols)
	var ch := (vs.y - 70.0) / float(rows)
	var sc := float(G.args.get("sc", str(minf(cw / 520.0, ch / 400.0))))
	_label(Vector2(vs.x * 0.5, 40.0), "먹구름 무당 — %s  %.2f s → %.2f s" % [move, t0, t1], 24)
	for k in n:
		var t := t0 + (t1 - t0) * float(k) / float(maxi(n - 1, 1))
		t = roundf(t / DT) * DT
		var at := Vector2(cw * (float(k % cols) + 0.3), 70.0 + ch * float(k / cols) + ch - 60.0)
		var e := _cell(at, sc, _teles_at(move, t))
		# walk the springs up to this frame: the same ticks the fight would have run
		_put(e, tl, 0.0, 0.0)
		var steps := int(round(t / DT))
		var where: Array = [&"idle", 0.0]
		for i in range(1, steps + 1):
			where = _put(e, tl, float(i) * DT, DT)
		var box: Node2D = _cells[_cells.size() - 1].box
		if move == "walk":
			box.position.x -= e.position.x * sc            # (it walks on the spot)
		elif e.position.x < 0.0:
			box.position.x -= e.position.x * sc * 0.6      # (it hopped back inside its cell: keep it in view)
		_label(at + Vector2(cw * 0.2, 46.0), "%.2f  %s %.2f" % [t, where[0], where[1]], 12, Pal.MID)


# --- page: every key state ---------------------------------------------------------------------------------------

func _build_states() -> void:
	var vs := _size()
	_label(Vector2(vs.x * 0.5, 44.0), "먹구름 무당 — 상태", 26)
	# [label, move, time on that move's timeline]
	var shots := [
		["대기", "walk", -1.0], ["걸음", "walk", 0.35], ["등장", "enter", 0.2],
		["가둠 예고", "ring", 0.95], ["가둠 낙뢰", "ring", 1.17], ["한가운데", "ring", 2.02],
		["쓸기 예고", "sweep", 0.95], ["쓸기", "sweep", 1.17], ["쓸기 사이", "sweep", 1.53],
		["바둑판 예고", "check", 1.0], ["바둑판", "check", 1.22], ["지침", "ring", 2.9],
		["부름 예고", "call", 0.9], ["부름", "call", 1.14], ["도약 예고", "hop", 0.55],
		["도약", "hop", 0.69], ["구름 던지기", "phase", 1.02], ["구름 (절반 이하)", "cloud", 0.0],
		["피격", "hurt", 0.0], ["주저앉음", "death", 1.0], ["쓰러짐", "death", 1.33],
	]
	var cols := 3
	var rows := int(ceil(float(shots.size()) / float(cols)))
	var cw := vs.x / float(cols)
	var ch := (vs.y - 80.0) / float(rows)
	var sc := minf(cw / 430.0, ch / 330.0)
	for k in shots.size():
		var rec: Array = shots[k]
		var move: String = rec[1]
		var t: float = rec[2]
		var at := Vector2(cw * (float(k % cols) + 0.4), 80.0 + ch * float(k / cols) + ch - 40.0)
		var e: Enemy
		if move == "hurt":
			e = _cell(at, sc)
			e.call(&"sheet_pose", &"idle", 0.0, {})
			e.set(&"_ouch", 1.3)
			e.call(&"sheet_pose", &"idle", 0.02, {"dt": DT})
			e.squash = Vector2(0.9, 1.08)
		elif move == "cloud":
			e = _cell(at, sc * 0.72)
			e.call(&"sheet_pose", &"idle", 0.0, {"p2": true, "cloud": Vector2(150.0, 30.0), "cl_f": 0.6})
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
		box.position.x -= e.position.x * sc * (1.0 if move == "walk" else 0.8)       # (a figure that has moved inside its cell: keep it in view)
		_label(Vector2(cw * (float(k % cols) + 0.5), at.y + 30.0), rec[0], 18)
