extends Node
## LOOK SHEETS — dev tool for art reviews. The game is stopped and covered by a white sheet.
##   --tool=enemy_sheet [--sheet=enemies|states|kit|tele|pal]
##     enemies  (default) every kind in EnemyDB standing on white in a grid, with its name
##     states   the reference enemies (slime, grunt) through their states: calm, the tell, wind-up,
##              struck, stunned, elite, hurt (HP bar)
##     act      slime and grunt alone on white, looping their whole routine (move, wind-up, attack,
##              recover) with the logic's own timing driven by hand — for judging the acting.
##              --act=slime|grunt shows one of them, larger
##     kit      the Kit's stock outlines, eye moods and a squash-and-stretch strip
##     tele     telegraphs at 5 moments of their wind-up, projectiles of both teams, pickups
##     pal      the palette with each colour's contrast against the ground
##     live     no sheet: the real game, with the hero held still and unhurt, so enemies play their
##              whole routine (approach, wind-up, attack, recover) for a recording. Use with
##              --bot --stage=N --only=kind,kind  (the bot starts the stage; the hero ignores it)
##     bench    script cost of the Kit: draws 300 blobs with eyes a frame and prints the time per blob
##   Add --shots=DIR --shot-at=1 (and RES=720x1600 / 720x1280) to save a PNG.
##   The clock keeps running (G.t), so idles, blinks and the telegraph clocks are live in a --rec clip.

const PAD := 28.0

var _layer: CanvasLayer
var _paint: Painter
var _under: Painter                     # drawn below the actors (telegraphs of the act page)
var _stage: Node2D
var _page: String = "enemies"
var _labels: Array[Dictionary] = []     # {"at": Vector2, "txt": String, "size": int, "col": Color, "mid": bool}
var _actors: Array[Enemy] = []
var _scripted: Array[Dictionary] = []   # {"e": Enemy, "fn": Callable}  per-frame poser for the states page
var _shots: Array[Projectile] = []
var _teles: Array[Dictionary] = []      # {"t": Telegraph, "f": float}  f < 0 = fired


class Painter extends Node2D:
	var tool_node: Node
	var fn: StringName = &"_paint_sheet"
	func _draw() -> void:
		tool_node.call(fn, self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = String(G.args.get("sheet", "enemies"))
	if _page == "live":
		G.cheat_invincible = true
		return
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bg)
	_under = Painter.new()
	_under.tool_node = self
	_under.fn = &"_paint_under"
	_under.material = Ink.mat()
	_layer.add_child(_under)
	_stage = Node2D.new()
	_layer.add_child(_stage)
	_paint = Painter.new()
	_paint.tool_node = self
	_paint.material = Ink.mat()
	_layer.add_child(_paint)
	_stop_game.call_deferred()
	_build.call_deferred()


## The game underneath is frozen; this tool drives the clocks itself.
func _stop_game() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false
	if G.ui != null:
		G.ui.process_mode = Node.PROCESS_MODE_DISABLED
		G.ui.set("visible", false)


func _process(delta: float) -> void:
	if _page == "live":
		if G.world != null and G.world.player != null:
			G.world.player.input_locked = true
		return
	var dt := G.fixed_dt if G.fixed_dt > 0.0 else minf(delta, 0.05)
	G.rt += dt
	G.t += dt
	G.frame += 1
	for rec in _scripted:
		var fn: Callable = rec.fn
		fn.call(rec.e, G.t)
	for e in _actors:
		e.queue_redraw()
	_under.queue_redraw()
	for p in _shots:
		p.queue_redraw()
	_paint.queue_redraw()


func _size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _label(at: Vector2, txt: String, size: int = 20, col: Color = Pal.DARK, mid: bool = true) -> void:
	_labels.append({"at": at, "txt": txt, "size": size, "col": col, "mid": mid})


func _build() -> void:
	match _page:
		"states":
			_build_states()
		"act":
			_build_act()
		"kit":
			_label(Vector2(PAD, 54.0), "KIT — 외곽선 · 눈 · 스쿼시", 22, Pal.DARK, false)
		"tele":
			_build_tele()
		"pal":
			_label(Vector2(PAD, 54.0), "PALETTE — 흰 바탕 대비", 22, Pal.DARK, false)
		_:
			_build_enemies()


# --- page: every enemy --------------------------------------------------------------------------------------

func _build_enemies() -> void:
	var kinds: Array[StringName] = []
	for k: StringName in EnemyDB.DATA:
		if EnemyDB.exists(k):
			kinds.append(k)
	var vs := _size()
	var cols := 4
	var rows := int(ceil(float(kinds.size()) / float(cols)))
	var cw := (vs.x - PAD * 2.0) / float(cols)
	var chh := (vs.y - 110.0 - PAD) / float(maxi(rows, 1))
	var sc := 1.25
	_label(Vector2(PAD, 54.0), "적 %d종" % kinds.size(), 22, Pal.DARK, false)
	for i in kinds.size():
		var e := EnemyDB.make_preview(kinds[i])
		if e == null:
			continue
		var cx := PAD + cw * (float(i % cols) + 0.5)
		var floor_y := 110.0 + chh * float(i / cols) + chh - 62.0
		e.position = Vector2(cx, floor_y)
		e.scale = Vector2(sc, sc)
		e.seed_id = 17 + i * 31
		_stage.add_child(e)
		_actors.append(e)
		_label(Vector2(cx, floor_y + 30.0), e.title, 20)
		_label(Vector2(cx, floor_y + 50.0), String(kinds[i]), 13, Pal.MID)


# --- page: the reference enemies through their states ----------------------------------------------------------

func _build_states() -> void:
	var vs := _size()
	_label(Vector2(PAD, 54.0), "상태 — 꿀렁이 · 냄비머리", 22, Pal.DARK, false)
	var names := ["대기", "예고 깜빡", "공격 준비", "피격", "기절", "정예 · 체력"]
	var cols := 3
	var cw := (vs.x - PAD * 2.0) / float(cols)
	var row_h := minf((vs.y - 110.0 - PAD) / 4.0, 330.0)
	var kinds: Array[StringName] = [&"slime", &"grunt"]
	for ki in kinds.size():
		for i in names.size():
			if not EnemyDB.exists(kinds[ki]):
				continue
			var e := EnemyDB.make_preview(kinds[ki])
			e.preview = false
			e.targetable = true
			e.seed_id = 5 + i * 7 + ki
			var cx := PAD + cw * (float(i % cols) + 0.5)
			var floor_y := 110.0 + row_h * float(ki * 2 + i / cols) + row_h - 64.0
			e.position = Vector2(cx, floor_y)
			e.scale = Vector2(1.6, 1.6)
			_stage.add_child(e)
			_actors.append(e)
			_scripted.append({"e": e, "fn": Callable(self, "_pose_state").bind(i)})
			_label(Vector2(cx, floor_y + 34.0), names[i], 18)


## Hold one enemy in one of the reviewed states (it is never ticked, so everything is set by hand).
func _pose_state(e: Enemy, now: float, which: int) -> void:
	e.state = &"idle"
	e.st = fposmod(now, 0.25)
	e.flash = 0.0
	e.jitter = 0.0
	e.stun_t = 0.0
	e.stagger_t = 0.0
	e.squash = Vector2.ONE
	e.telegraphs.clear()
	e.is_elite = false
	e.draw_scale = 1.0
	e.hp = e.max_hp
	if e.use_rig:
		e.set(&"_run_phase", now * 6.0)
	match which:
		1, 2:
			var t := Telegraph.new()
			t.dur = 0.55
			e.state = &"windup"
			if which == 1:
				t.t = 0.03
				e.st = 0.03
				e.flash = 0.05
				e.squash = Vector2(0.9, 1.1)
			else:
				e.st = fposmod(now, 0.9) * 0.55 / 0.9
				t.t = e.st
				if not e.use_rig:
					var u := minf(e.st / 0.5, 1.0)
					e.squash = Vector2(1.0 + 0.3 * u, 1.0 - 0.35 * u)
			e.telegraphs.append(t)
		3:
			e.stagger_t = 0.2
			e.flash = 0.05 if fposmod(now, 0.5) < 0.25 else 0.0
			e.jitter = e.flash
			e.squash = Vector2(0.84, 1.14)
			e.push = Vector2(-420.0, 0.0)
		4:
			e.stun_t = 1.0
		5:
			e.is_elite = true
			e.draw_scale = 1.3
			e.hp = e.max_hp * 0.55
			e.hp_bar_until = now + 1.0


# --- page: the reference enemies acting -----------------------------------------------------------------------------

const ACT_SC := 2.0
const SLIME_LOOP := 0.75 + 0.9 * 0.55 * 2.0 + 0.3 + 0.2 + 0.8      # pause hop pause hop pause wind-up leap rest
const GRUNT_LOOP := 3.3

var _act_tele: Array[Dictionary] = []   # {"e": Enemy, "t": Telegraph, "at": Vector2}


func _build_act() -> void:
	var vs := _size()
	var which := String(G.args.get("act", ""))
	var kinds: Array[StringName] = [&"slime", &"grunt"]
	if which != "":
		kinds = [StringName(which)]
	_label(Vector2(PAD, 54.0), "연기 — 이동 · 준비 · 공격 · 회복", 22, Pal.DARK, false)
	for i in kinds.size():
		if not EnemyDB.exists(kinds[i]):
			continue
		var e := EnemyDB.make_preview(kinds[i])
		e.preview = false
		e.targetable = true
		e.seed_id = 11 + i
		var cy := vs.y * (0.5 if kinds.size() == 1 else (0.36 + 0.36 * i))
		e.position = Vector2(vs.x * 0.5, cy)
		e.scale = Vector2(ACT_SC, ACT_SC)
		e.set_meta(&"home", e.position)
		_stage.add_child(e)
		_actors.append(e)
		var t := Telegraph.new()
		_act_tele.append({"e": e, "t": t, "on": false})
		_scripted.append({"e": e, "fn": Callable(self, "_pose_act").bind(i if which == "" else (0 if which == "slime" else 1), _act_tele.size() - 1)})


## What the tick does to Actor.squash after pop_squash(x, y), `since` seconds later.
func _popped(x: float, y: float, since: float) -> Vector2:
	var k := exp(-14.0 * maxf(since, 0.0))
	return Vector2(1.0 + (x - 1.0) * k, 1.0 + (y - 1.0) * k)


func _pose_act(e: Enemy, now: float, which: int, ti: int) -> void:
	var rec: Dictionary = _act_tele[ti]
	var tele: Telegraph = rec.t
	var home: Vector2 = e.get_meta(&"home")
	e.flash = 0.0
	e.stun_t = 0.0
	e.stagger_t = 0.0
	e.squash = Vector2.ONE
	e.z = 0.0
	e.telegraphs.clear()
	e.facing = 1.0
	rec.on = false
	if which == 0:
		# slime: pause, hop, pause, hop, pause, wind-up, leap, rest
		var t := fposmod(now, SLIME_LOOP)
		var hop_t := 0.9 * 0.55
		var x0 := -150.0
		var hop_d := 75.0
		var marks := [0.25, 0.25 + hop_t, 0.5 + hop_t, 0.5 + hop_t * 2.0, 0.75 + hop_t * 2.0]
		var wind_end: float = marks[4] + 0.3
		var leap_end: float = wind_end + 0.2
		var rest_end: float = leap_end + 0.8
		var x := x0
		if t < marks[0]:
			e.state = &"idle"
			e.st = t
			e.squash = _popped(0.8, 1.2, t + 0.3)
		elif t < marks[1]:
			var u := (t - float(marks[0])) / hop_t
			e.state = &"hop"
			e.st = t - float(marks[0])
			e.z = sin(u * PI) * 26.0
			x = x0 + hop_d * u
		elif t < marks[2]:
			e.state = &"idle"
			e.st = t - float(marks[1])
			e.squash = _popped(1.25, 0.75, e.st)
			x = x0 + hop_d
		elif t < marks[3]:
			var u2 := (t - float(marks[2])) / hop_t
			e.state = &"hop"
			e.st = t - float(marks[2])
			e.z = sin(u2 * PI) * 26.0
			x = x0 + hop_d * (1.0 + u2)
		elif t < marks[4]:
			e.state = &"idle"
			e.st = t - float(marks[3])
			e.squash = _popped(1.25, 0.75, e.st)
			x = x0 + hop_d * 2.0
		elif t < leap_end:
			var ws := t - float(marks[4])
			x = x0 + hop_d * 2.0
			tele.shape = Telegraph.Shape.CIRCLE
			tele.pos = Vector2(x0 + hop_d * 2.0 + 120.0, 0.0)
			tele.r = 34.0
			tele.dur = 0.5
			tele.t = ws
			tele.fired = false
			rec.on = true
			e.telegraphs.append(tele)
			if ws < 0.08:
				e.flash = 0.08 - ws
			if t < wind_end:
				e.state = &"windup"
				e.st = ws
				var wu := minf(ws / 0.5, 1.0)
				e.squash = Vector2(1.0 + 0.3 * wu, 1.0 - 0.35 * wu)
			else:
				var lu := (t - wind_end) / 0.2
				e.state = &"leap"
				e.st = t - wind_end
				e.z = sin(lu * PI) * 46.0
				e.squash = Vector2(0.85, 1.25)
				x += 120.0 * lu
		elif t < rest_end:
			e.state = &"rest"
			e.st = t - leap_end
			e.squash = _popped(1.5, 0.5, e.st)
			x = x0 + hop_d * 2.0 + 120.0
			if e.st <= 0.03:
				tele.fired = true
				tele.after_t = e.st
				rec.on = true
		else:
			e.state = &"idle"
			e.st = minf(t - rest_end, 0.24)
			x = x0 + hop_d * 2.0 + 120.0
		e.set(&"_hop_from", Vector2.ZERO)
		e.set(&"_hop_to", Vector2(1.0, 0.0))
		e.set(&"_leap_to", Vector2(1.0, 0.0))
		e.position = home + Vector2(x * ACT_SC * 0.5, 0.0)
	else:
		# grunt: run in, wind up, slash, recover, back off
		var t2 := fposmod(now, GRUNT_LOOP)
		var x2 := -110.0
		if t2 < 0.9:
			e.state = &"idle"
			e.st = t2 + 0.2
			x2 = -110.0 + 110.0 * t2 / 0.9
			e.set(&"_run_phase", t2 * 122.0 * 0.052)
		elif t2 < 0.9 + 0.55:
			e.state = &"windup"
			e.st = t2 - 0.9
			x2 = 0.0
			if e.st < 0.08:
				e.flash = 0.08 - e.st
				e.squash = _popped(0.9, 1.1, e.st)
			tele.shape = Telegraph.Shape.SECTOR
			tele.pos = Vector2.ZERO
			tele.r = 74.0
			tele.dir = Vector2.RIGHT
			tele.half = deg_to_rad(55.0)
			tele.dur = 0.55
			tele.t = e.st
			tele.fired = false
			rec.on = true
			e.telegraphs.append(tele)
		elif t2 < 0.9 + 0.55 + 0.15:
			e.state = &"slash"
			e.st = t2 - 1.45
			x2 = 0.0
			if e.st <= 0.03:
				tele.fired = true
				tele.after_t = e.st
				rec.on = true
		elif t2 < 0.9 + 0.55 + 0.15 + 0.8:
			e.state = &"recover"
			e.st = t2 - 1.6
			x2 = 0.0
		else:
			e.state = &"idle"
			e.st = t2 - 2.4
			x2 = 0.0
			e.set(&"_run_phase", (t2 - 2.4) * 60.0 * 0.03)
		e.position = home + Vector2(x2 * ACT_SC * 0.5, 0.0)


func _paint_under(ci: CanvasItem) -> void:
	for rec in _act_tele:
		if not rec.on:
			continue
		var e: Enemy = rec.e
		var t: Telegraph = rec.t
		var home: Vector2 = e.get_meta(&"home")
		var origin := home if t.shape == Telegraph.Shape.CIRCLE else e.position
		var at := t.pos
		if t.shape == Telegraph.Shape.CIRCLE:
			# the circle's centre is in the slime's loop coordinates (x in world px from home)
			ci.draw_set_transform(origin + Vector2(at.x * ACT_SC * 0.5, 0.0), 0.0, Vector2(ACT_SC, ACT_SC))
			t.pos = Vector2.ZERO
			t.paint(ci)
			t.pos = at
		else:
			ci.draw_set_transform(origin, 0.0, Vector2(ACT_SC, ACT_SC))
			t.paint(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the ground line the actors stand on
	for e2 in _actors:
		if _page == "act":
			var home2: Vector2 = e2.get_meta(&"home")
			Ink.seg(ci, home2 + Vector2(-300.0, 0.0), home2 + Vector2(300.0, 0.0), 2.0, Pal.COURT_MID)


# --- page: telegraphs, projectiles, pickups ----------------------------------------------------------------------

func _build_tele() -> void:
	var vs := _size()
	_label(Vector2(PAD, 54.0), "경고 · 탄 · 구슬", 22, Pal.DARK, false)
	var fr := [0.06, 0.38, 0.72, 0.97, -1.0]
	var tags := ["시작", "38%", "72%", "직전", "발동"]
	var cw := (vs.x - PAD * 2.0) / 5.0
	for i in 5:
		var cx := PAD + cw * (float(i) + 0.5)
		_label(Vector2(cx, 96.0), tags[i], 16, Pal.MID)
		for row in 3:
			var t := Telegraph.new()
			t.dur = 0.8
			var cy := 190.0 + 190.0 * row
			match row:
				0:
					t.shape = Telegraph.Shape.CIRCLE
					t.pos = Vector2(cx, cy)
					t.r = 52.0
				1:
					t.shape = Telegraph.Shape.SECTOR
					t.pos = Vector2(cx - 40.0, cy + 30.0)
					t.r = 96.0
					t.dir = Vector2(1.0, -0.5).normalized()
					t.half = deg_to_rad(42.0)
				2:
					t.shape = Telegraph.Shape.STRIP
					t.pos = Vector2(cx - 52.0, cy + 34.0)
					t.dir = Vector2(1.0, -0.55).normalized()
					t.length = 118.0
					t.width = 44.0
			_teles.append({"t": t, "f": fr[i]})
	# projectiles: the enemy's (always the danger red), then the hero's (ink, job accents)
	var styles: Array[StringName] = [&"bullet", &"stone", &"blade", &"orb", &"wave"]
	var hero_cols: Array[Color] = [Pal.DARK, Pal.DARK, Pal.NINJA, Pal.CHAIN, Pal.PIRATE]
	for team in 2:
		var y := 720.0 + 90.0 * team
		_label(Vector2(PAD, y - 34.0), "적의 탄" if team == 0 else "주인공의 탄", 16, Pal.MID, false)
		for i in styles.size():
			var p := Projectile.new()
			p.team = 1 if team == 0 else 0
			p.style = styles[i]
			p.col = Pal.DARK if team == 0 else hero_cols[i]
			p.radius = 7.0 if styles[i] != &"wave" else 12.0
			p.vel = Vector2(520.0, -90.0)
			p.travelled = 300.0
			p.height = 0.0
			p.position = Vector2(PAD + cw * (float(i) + 0.5), y)
			p.scale = Vector2(1.5, 1.5)
			p.material = Ink.mat()
			_stage.add_child(p)
			_shots.append(p)
	# a slow shot (no tail) and a lobbed one (the flat mark under it)
	var slow := Projectile.new()
	slow.team = 1
	slow.style = &"stone"
	slow.radius = 8.0
	slow.vel = Vector2(140.0, 0.0)
	slow.height = 0.0
	slow.position = Vector2(PAD + cw * 0.5, 900.0)
	slow.scale = Vector2(1.5, 1.5)
	var lobbed := Projectile.new()
	lobbed.team = 1
	lobbed.style = &"stone"
	lobbed.radius = 9.0
	lobbed.lob = true
	lobbed.lob_h = 80.0
	lobbed.height = 62.0
	lobbed.position = Vector2(PAD + cw * 1.5, 940.0)
	lobbed.scale = Vector2(1.5, 1.5)
	for p: Projectile in [slow, lobbed]:
		p.material = Ink.mat()
		_stage.add_child(p)
		_shots.append(p)
	_label(Vector2(PAD + cw * 0.5, 960.0), "느린 탄", 14, Pal.MID)
	_label(Vector2(PAD + cw * 1.5, 980.0), "곡사", 14, Pal.MID)
	_label(Vector2(PAD + cw * 2.5, 960.0), "회복", 14, Pal.MID)
	_label(Vector2(PAD + cw * 3.5, 960.0), "금", 14, Pal.MID)
	_label(Vector2(PAD + cw * 4.5, 960.0), "충격파", 14, Pal.MID)


# --- painting ----------------------------------------------------------------------------------------------------

func _paint_sheet(ci: CanvasItem) -> void:
	match _page:
		"bench":
			_paint_bench(ci)
		"kit":
			_paint_kit(ci)
		"tele":
			_paint_tele(ci)
		"pal":
			_paint_pal(ci)
	for l in _labels:
		_text(ci, l.at, l.txt, l.size, l.col, l.mid)


func _paint_bench(ci: CanvasItem) -> void:
	var vs := _size()
	var count := 300
	var t0 := Time.get_ticks_usec()
	for i in count:
		ci.draw_set_transform(Vector2(40.0 + fposmod(i * 61.0, vs.x - 80.0), 120.0 + fposmod(i * 97.0, vs.y - 200.0)), 0.0, Vector2.ONE)
		_kit_reset()
		Kit.phase = float(i)
		Kit.blob(ci, Kit.DOME, Vector2.ZERO, 25.0, 36.0, Kit.breathe(), 0.1, 1.0)
		Kit.eyes(ci, 0.34, -0.5, 0.46, 3.2)
	var us := float(Time.get_ticks_usec() - t0) / float(count)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if G.frame % 30 == 0:
		print("BENCH kit blob+eyes: %.1f us each (%d points)" % [us, Kit.DOME.size()])


func _text(ci: CanvasItem, at: Vector2, txt: String, size: int, col: Color, mid: bool = true) -> void:
	var font := G.font_text
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if mid else 0.0
	ci.draw_string(font, at - Vector2(w * 0.5, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _paint_tele(ci: CanvasItem) -> void:
	for rec in _teles:
		var t: Telegraph = rec.t
		var f: float = rec.f
		if f < 0.0:
			t.fired = true
			t.after_t = 0.0
		else:
			# the first column replays the stamp-in, the rest sit at their moment
			t.t = t.dur * f if f > 0.1 else fposmod(G.t, 0.8) * 0.2
		t.paint(ci)
	if G.world == null:
		return
	var vs := _size()
	var cw := (vs.x - PAD * 2.0) / 5.0
	ci.draw_set_transform(Vector2(PAD + cw * 2.5, 915.0), 0.0, Vector2(1.5, 1.5))
	G.world._draw_orb(ci, {"pos": Vector2.ZERO, "t": 1.0 + fposmod(G.t, 4.0), "fly": false})
	ci.draw_set_transform(Vector2(PAD + cw * 3.5, 915.0), 0.0, Vector2(1.5, 1.5))
	G.world._draw_orb(ci, {"pos": Vector2.ZERO, "t": 1.0 + fposmod(G.t, 4.0), "fly": false, "kind": &"gold"})
	ci.draw_set_transform(Vector2(PAD + cw * 4.5, 900.0), 0.0, Vector2(1.0, 1.0))
	G.world._draw_ring(ci, {"pos": Vector2.ZERO, "r": 30.0 + fposmod(G.t, 1.0) * 30.0, "r_max": 200.0, "width": 30.0})
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _kit_reset(squash: Vector2 = Vector2.ONE) -> void:
	Kit.sq = squash
	Kit.lw = Rig.LW
	Kit.line = Pal.ENEMY
	Kit.fill = Pal.LIGHT
	Kit.mark = Pal.DARK
	Kit.solid = false
	Kit.mood = Kit.CALM
	Kit.blink = false
	Kit.look = Vector2.ZERO
	Kit.t = G.t
	Kit.phase = 0.0


func _paint_kit(ci: CanvasItem) -> void:
	var vs := _size()
	var sc := 1.5
	# 1. the stock outlines
	var shapes: Array[PackedVector2Array] = [Kit.DOME, Kit.OVAL, Kit.EGG, Kit.BOX, Kit.DROP, Kit.TRI, Kit.KITE]
	var names := ["DOME", "OVAL", "EGG", "BOX", "DROP", "TRI", "KITE"]
	var sizes: Array[Vector2] = [Vector2(25, 36), Vector2(22, 36), Vector2(21, 40), Vector2(20, 36), Vector2(20, 42), Vector2(24, 40), Vector2(22, 44)]
	var eye_at: Array[Vector2] = [Vector2(0.3, -0.5), Vector2(0.3, -0.5), Vector2(0.28, -0.52), Vector2(0.3, -0.52), Vector2(0.12, -0.34), Vector2(0.06, -0.3), Vector2(0.1, -0.48)]
	var cw := (vs.x - PAD * 2.0) / float(shapes.size())
	for i in shapes.size():
		var at := Vector2(PAD + cw * (float(i) + 0.5), 190.0)
		ci.draw_set_transform(at, 0.0, Vector2(sc, sc))
		_kit_reset()
		Kit.phase = float(i)
		Kit.blob(ci, shapes[i], Vector2.ZERO, sizes[i].x, sizes[i].y, Kit.breathe())
		Kit.eyes(ci, eye_at[i].x, eye_at[i].y, 0.44 if i < 4 else 0.36)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_text(ci, at + Vector2(0.0, 30.0), names[i], 14, Pal.MID)
	# 2. moods and the two solid frames
	var moods := [Kit.CALM, Kit.CALM, Kit.ANGRY, Kit.SHUT, Kit.OUCH, Kit.OUCH, Kit.ANGRY]
	var mnames := ["CALM", "blink", "ANGRY", "SHUT", "OUCH", "struck", "tell"]
	for i in moods.size():
		var at := Vector2(PAD + cw * (float(i) + 0.5), 340.0)
		ci.draw_set_transform(at, 0.0, Vector2(sc, sc))
		_kit_reset()
		Kit.blink = i == 1
		if i >= 5:
			Kit.solid = true
			Kit.fill = Pal.ENEMY if i == 5 else Pal.DANGER
			Kit.line = Kit.fill
			Kit.mark = Pal.LIGHT
		Kit.blob(ci, Kit.DOME, Vector2.ZERO, 25.0, 36.0)
		Kit.eyes(ci, 0.34, -0.5, 0.46, 3.2, moods[i])
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_text(ci, at + Vector2(0.0, 30.0), mnames[i], 14, Pal.MID)
	# 3. a hop, pose by pose: crouch, spring, rise, apex, fall, land, flat, settle
	var hop_n := 8
	var hw := (vs.x - PAD * 2.0) / float(hop_n)
	var poses: Array[Vector2] = [Kit.crouch(1.0, 0.2), Kit.hop(0.0, 0.36), Kit.hop(0.25, 0.36), Kit.hop(0.5, 0.36), Kit.hop(0.85, 0.36), Vector2(1.42, 0.58), Kit.stretch(-0.3), Kit.stretch(0.09)]
	var lift := [0.0, 5.0, 20.0, 26.0, 10.0, 0.0, 0.0, 0.0]
	var leans := [0.0, -0.26, -0.18, 0.0, 0.22, 0.2, 0.0, 0.0]
	var hnames := ["웅크림", "도약", "상승", "정점", "낙하", "착지", "납작", "복원"]
	for i in hop_n:
		var at := Vector2(PAD + hw * (float(i) + 0.5), 520.0)
		Ink.seg(ci, at + Vector2(-hw * 0.4, 0.0), at + Vector2(hw * 0.4, 0.0), 1.5, Pal.COURT_MID)
		ci.draw_set_transform(at + Vector2(0.0, -float(lift[i]) * 1.05), 0.0, Vector2(1.05, 1.05))
		_kit_reset()
		Kit.mood = Kit.SHUT if i == 6 else Kit.CALM
		Kit.blob(ci, Kit.DOME, Vector2.ZERO, 25.0, 36.0, poses[i], float(leans[i]), float(leans[i]) * 9.0)
		Kit.eyes(ci, 0.34, -0.5, 0.46, 3.2)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_text(ci, at + Vector2(0.0, 28.0), hnames[i], 14, Pal.MID)
	# 4. legs, a curve, a lean + bend, a solid shape with light eyes
	var at4 := Vector2(PAD + cw * 0.5, 700.0)
	ci.draw_set_transform(at4, 0.0, Vector2(sc, sc))
	_kit_reset()
	Kit.legs(ci, 9.0, 9.0, G.t * 7.0)
	Kit.blob(ci, Kit.EGG, Vector2(0.0, -9.0), 20.0, 34.0, Kit.breathe())
	Kit.eyes(ci, 0.3, -0.52)
	ci.draw_set_transform(at4 + Vector2(cw * 1.5, 0.0), 0.0, Vector2(sc, sc))
	_kit_reset()
	Kit.curve(ci, Vector2(-16.0, -14.0), Vector2(-40.0, -22.0 + sin(G.t * 4.0) * 10.0), Vector2(-46.0, -44.0), -1.0, 1.5)
	Kit.blob(ci, Kit.OVAL, Vector2.ZERO, 22.0, 34.0)
	Kit.eyes(ci, 0.3, -0.52)
	ci.draw_set_transform(at4 + Vector2(cw * 3.0, 0.0), 0.0, Vector2(sc, sc))
	_kit_reset()
	var sway := sin(G.t * 3.0) * 0.3
	Kit.blob(ci, Kit.DROP, Vector2.ZERO, 20.0, 44.0, Vector2.ONE, sway, sway * 12.0)
	Kit.eyes(ci, 0.2, -0.36, 0.5, 2.6)
	ci.draw_set_transform(at4 + Vector2(cw * 4.5, 0.0), 0.0, Vector2(sc, sc))
	_kit_reset()
	Kit.solid_blob(ci, Kit.BOX, Vector2.ZERO, 20.0, 34.0)
	Kit.eyes(ci, 0.3, -0.55, 0.5, 2.7, Kit.AUTO, Pal.LIGHT)
	ci.draw_set_transform(at4 + Vector2(cw * 6.0, 0.0), 0.0, Vector2(sc, sc))
	_kit_reset()
	Kit.blob(ci, Kit.KITE, Vector2.ZERO, 22.0, 46.0, Kit.stretch(sin(G.t * 5.0) * 0.12))
	Kit.dot(ci, Kit.at(0.0, -0.55), 4.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var n4 := ["legs()", "curve()", "lean + bend", "solid_blob()", "dot()"]
	for i in n4.size():
		_text(ci, at4 + Vector2(cw * 1.5 * float(i), 30.0), n4[i], 14, Pal.MID)


func _paint_pal(ci: CanvasItem) -> void:
	var vs := _size()
	var rows: Array = [
		["DARK", Pal.DARK], ["MID", Pal.MID], ["DANGER", Pal.DANGER], ["GOLD / CRIT / ELITE", Pal.GOLD],
		["CHAIN", Pal.CHAIN], ["CHAIN_B", Pal.CHAIN_B], ["NINJA", Pal.NINJA], ["NINJA_B", Pal.NINJA_B],
		["PIRATE", Pal.PIRATE], ["PIRATE_B", Pal.PIRATE_B], ["AWAKEN", Pal.AWAKEN], ["HEAL", Pal.HEAL],
		["SHIELD", Pal.SHIELD], ["PRISM 0", Pal.PRISM[0]], ["PRISM 1", Pal.PRISM[1]], ["PRISM 2", Pal.PRISM[2]],
		["COURT_MID", Pal.COURT_MID], ["TRACK", Pal.TRACK],
	]
	var rh := minf((vs.y - 120.0) / float(rows.size()), 66.0)
	for i in rows.size():
		var c: Color = rows[i][1]
		var y := 100.0 + rh * float(i)
		var mid := y + rh * 0.5
		# a flat shape, a thin line, a slash, on white — then the same over a telegraph wash and next to ink
		Ink.rrect(ci, Rect2(PAD, y + 8.0, 70.0, rh - 16.0), 6.0, c)
		Ink.stroke(ci, Vector2(PAD + 90.0, mid), Vector2(PAD + 150.0, mid), 3.0, c)
		Ink.crescent(ci, Vector2(PAD + 196.0, mid + 16.0), 34.0, -2.4, -0.7, 12.0, c, 0.6, 16)
		Ink.rect(ci, Rect2(PAD + 250.0, y + 8.0, 84.0, rh - 16.0), Pal.tint(Pal.DANGER, 0.34))
		Ink.disc(ci, Vector2(PAD + 278.0, mid), 9.0, c)
		Ink.stroke(ci, Vector2(PAD + 296.0, mid), Vector2(PAD + 326.0, mid), 3.0, c)
		Ink.rect(ci, Rect2(PAD + 346.0, y + 8.0, 60.0, rh - 16.0), Pal.DARK)
		Ink.disc(ci, Vector2(PAD + 376.0, mid), 9.0, c)
		_text(ci, Vector2(PAD + 424.0, mid + 2.0), String(rows[i][0]), 17, Pal.DARK, false)
		_text(ci, Vector2(PAD + 424.0, mid + 20.0), "#%s   %.1f : 1" % [c.to_html(false), Pal.contrast(c, Pal.LIGHT)], 14, Pal.MID, false)
