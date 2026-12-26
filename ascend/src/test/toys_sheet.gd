extends "res://src/test/cards_check.gd"
## Dev tool (--tool=toys_sheet): every plaything (PerksToys) played on the real court by a real hero against
## real enemies, one sheet of screen frames per card, in one run of the game.
##   --gfx -- --tool=toys_sheet --play --nosave --noui --stage=5 --job=ninja --ts-out=DIR [--ts-only=slip,plane]
##        [--cc-tier=1] [--ts-every=6] [--ts-jobs=chain,mage]        writes DIR/<job>_<card>.png
## A scene is a function in play(): it sets the court up, then calls film(seconds, every, middle, what to do on
## each step). The tool steps the world itself, so a wait costs no frames.

const CROP := Vector2i(400, 320)
const COLS := 6

var _out := ""
var _shots: Array[Image] = []
var _act: Callable


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_job = StringName(G.args.get("job", "ninja"))
	_tier = clampi(int(G.args.get("cc-tier", "1")), 0, 2)
	_out = String(G.args.get("ts-out", "user://toys"))
	DirAccess.make_dir_recursive_absolute(_out)
	_w.set_process(false)
	var only := String(G.args.get("ts-only", "")).split(",", false)
	for job: String in String(G.args.get("ts-jobs", String(_job))).split(",", false):
		_job = StringName(job)
		for id: StringName in PerksToys.IDS:
			if not only.is_empty() and not String(id) in only:
				continue
			_shots.clear()
			_fresh(id, 1)
			_p.input_locked = false
			await play(id)
			_save(id)
	print("TOYS_SHEET done")
	get_tree().quit(0)


func play(id: StringName) -> void:
	var at := Vector2(-150, 120)
	match id:
		&"slip":
			# he eats, drops it and stands still; three of them come after him
			_pace(1.0 / _p.stats.get_stat(&"fx_slip") - 1.0)
			_p.position = Vector2(-300, 120)
			var s := {"at": 99.0}
			await film(3.6, 8, Vector2(-20, 70), func(t: float) -> void:
				if s.at > 90.0 and not PerksToys._out(_p, PerksToys.Peel).is_empty():
					s.at = t
					var q := PerksToys._out(_p, PerksToys.Peel)[0].position
					_grunt(q + Vector2(-120, 0))
					_grunt(q + Vector2(-158, -6))
				_p.input_locked = t > s.at + 0.45
				Pad.stick = Vector2(1.0, 0.0) if t < s.at + 0.45 else Vector2.ZERO)
		&"splash":
			_p.position = Vector2(-120, 150)
			for q: Vector2 in [Vector2(80, -40), Vector2(130, 0), Vector2(100, 40)]:
				_dummy(q + Vector2(0, 60))
			_p.cd_skill.reset()
			await film(1.7, 5, Vector2(20, 40), func(t: float) -> void:
				if t == 0.0:
					Pad.press(&"skill")
				elif t > 0.05:
					Pad.release(&"skill"))
		&"snow":
			_p.position = Vector2(-300, 160)
			_dummy(Vector2(60, 170))
			_dummy(Vector2(140, 170))
			await film(2.3, 7, Vector2(0, 110), func(t: float) -> void:
				Pad.stick = Vector2(0.55, 0.0) if t < 1.0 else Vector2.ZERO)
		&"coins":
			_p.position = Vector2(-230, 160)
			var foes: Array[Enemy] = []
			for i in 6:
				foes.append(_dummy(Vector2(-120 + 52 * i, 160 + 26 * (i % 2)), {"hp": 1.0}))
			var last := _dummy(Vector2(290, 150))
			await film(3.4, 9, Vector2.INF, func(t: float) -> void:
				if t == 0.0:
					for e in foes:
						_hit(e, &"skill", 5.0)
				Pad.stick = Vector2.ZERO if t < 0.7 or last.position.x - _p.position.x < 60.0 else (last.position - _p.position).normalized())
		&"rps":
			_p.position = Vector2(0, 160)
			_p.emit1(&"stage_start", int(G.args.get("ts-stage", "5")))
			await film(2.1, 7, Vector2(0, 20), func(_t: float) -> void: pass)
		&"scare":
			_p.position = Vector2(-60, 120)
			for q: Vector2 in [Vector2(60, 40), Vector2(80, 130), Vector2(-20, 0)]:
				_grunt(q)
			_w.spawn_enemy(&"slinger", Vector2(120, -80), {"instant": true, "hp": 100000.0})
			_run(0.3)
			_p.cd_skill.reset()
			await film(3.0, 8, Vector2(-30, 110), func(t: float) -> void:
				if t == 0.0:
					Pad.press(&"skill")
				elif t > 0.05:
					Pad.release(&"skill")
				Pad.stick = Vector2(-0.8, 0.45) if t > 0.45 and t < 1.0 else Vector2.ZERO)
		&"plane":
			_p.position = Vector2(-120, 190)
			_dummy(Vector2(-60, 250))
			_dummy(Vector2(120, 0))
			_run(1.0 / _p.stats.get_stat(&"fx_plane") - 1.0)
			_p.position = Vector2(-120, 190)
			await film(2.3, 7, Vector2(0, 50), func(_t: float) -> void: pass)
		&"close":
			_p.position = Vector2(-60, 140)
			var e := _dummy(Vector2(140, 20))
			e.warn_circle(Vector2(-60, 140), 62.0, 0.75, 5.0)
			await film(1.7, 5, Vector2.INF, func(t: float) -> void:
				Pad.stick = Vector2(-0.9, 0.25) if t > 0.38 and t < 0.95 else Vector2.ZERO)
		&"balloon":
			_p.position = Vector2(-200, 150)
			_p.emit1(&"stage_start", 5)
			var struck := {"at": 99.0}
			await film(3.4, 8, Vector2.INF, func(t: float) -> void:
				if t == 0.0:
					_grunt(Vector2(290, 90))
					_grunt(Vector2(290, 170))
				Pad.stick = Vector2(0.9, 0.0) if t > 1.0 and t < 1.6 else Vector2.ZERO
				_p.input_locked = t > 1.62 and t < 2.9
				var e := _w.nearest_enemy(_p.position, 78.0)
				if struck.at > 90.0 and t > 1.8 and e != null:
					struck.at = t
					_w.hurt_player(8.0, e.position))
		&"spring":
			_p.position = Vector2(110, 160)
			_dummy(Vector2(30, 60))
			_run(0.4)
			await film(2.0, 4, Vector2(110, 40), func(t: float) -> void:
				_p.input_locked = t < 0.1
				Pad.stick = Vector2(0.95, -0.2) if t > 0.12 and t < 1.2 else (Vector2(-0.8, 0.1) if t >= 1.2 and t < 2.0 else Vector2.ZERO))
		&"star":
			_p.position = Vector2(-60, 200)
			var foe := _dummy(Vector2(150, -120))
			_p.emit1(&"stage_start", 5)
			_run(PerksToysMore.STAR_AT - 0.1)
			_p.position = Vector2(-60, 200)
			_p.input_locked = false
			for i in 30:
				if not PerksToys._out(_p, PerksToysMore.Fallen).is_empty():
					break
				_run(DT)
			var there := PerksToys._out(_p, PerksToysMore.Fallen)[0].position
			await film(3.6, 7, (there + _p.position) * 0.5 + Vector2(0, -60), func(t: float) -> void:
				var out := PerksToys._out(_p, PerksToysMore.Fallen)
				if t > 1.7 and not out.is_empty():
					Pad.stick = (out[0].position - _p.position).normalized() * 0.9
				elif t > 1.7 and _p.position.distance_to(foe.position) > 90.0:
					Pad.stick = (foe.position - _p.position).normalized() * 0.9
				else:
					Pad.stick = Vector2.ZERO)
		&"flick":
			_p.position = Vector2(-90, 170)
			for q: Vector2 in [Vector2(70, 60), Vector2(118, 52), Vector2(150, 78)]:
				_grunt(q)
			_run(0.6)
			_p.input_locked = true
			_run(0.1)
			_p.emit1(&"stage_start", 5)
			_p.position = Vector2(-90, 170)
			_p.stats.base[&"aspd"] = 0.01
			_p.stats._dirty = true
			await film(3.2, 6, Vector2(60, -10), func(t: float) -> void: _p.input_locked = t < 0.1)
		&"pebble":
			_p.position = Vector2(-150, 170)
			_dummy(Vector2(-90, 110))
			_dummy(Vector2(50, 60))
			_run(1.0)
			await film(3.6, 6, Vector2(-40, 40), func(t: float) -> void:
				var out := PerksToys._out(_p, PerksToysMore.Stone)
				Pad.stick = Vector2.ZERO
				if t > 1.4 and not out.is_empty() and (out[0] as PerksToysMore.Stone).leg == 3:
					Pad.stick = (out[0].position - _p.position).normalized() * 0.8)
		&"giftbox":
			_p.position = Vector2(-60, 170)
			_grunt(Vector2(130, -160))
			var st := int(G.args.get("ts-stage", "5"))
			_p.emit1(&"stage_start", st)
			await film(4.0, 8, Vector2.INF, func(t: float) -> void:
				var out := PerksToys._out(_p, PerksToysMore.Parcel)
				Pad.stick = Vector2.ZERO
				if t > 1.7 and not out.is_empty() and (out[0] as PerksToysMore.Parcel).open < 0.0:
					Pad.stick = (out[0].position - _p.position).normalized() * 0.5)
		&"ouch":
			_p.position = Vector2(0, 150)
			for q: Vector2 in [Vector2(100, 90), Vector2(-120, 110), Vector2(20, 10)]:
				_grunt(q)
			_p.input_locked = true
			_run(0.1)
			await film(2.0, 5, Vector2(0, 50), func(t: float) -> void:
				_p.input_locked = t < 0.75
				if absf(t - 0.1) < 0.005:
					_w.hurt_player(8.0, _p.position + Vector2(40, -10))
				Pad.stick = Vector2(-0.8, 0.3) if t > 0.75 else Vector2.ZERO)
		&"three":
			_p.position = Vector2(-90, 170)
			for q: Vector2 in [Vector2(30, 110), Vector2(70, 60), Vector2(90, 140)]:
				_dummy(q)
			_run(0.4)
			await film(6.0, 9, Vector2(-20, 20), func(t: float) -> void:
				if fposmod(t, 2.0) < 0.01:
					_p.cd_skill.reset()
					Pad.press(&"skill")
				else:
					Pad.release(&"skill"))


## A grunt with its own head on: it walks and hits.
func _grunt(at: Vector2) -> Enemy:
	var e := _w.spawn_enemy(&"grunt", at, {"instant": true, "hp": 100000.0})
	e.no_orbs = true
	return e


## He runs up and down for `sec` seconds, unseen.
func _pace(sec: float) -> void:
	for i in int(sec / DT):
		Pad.stick = Vector2.RIGHT if (i / 40) % 2 == 0 else Vector2.LEFT
		_w._step(DT)
	Pad.stick = Vector2.ZERO


## Films `sec` seconds, one picture every `every` steps, round `mid` (INF = round the hero).
func film(sec: float, every: int, mid: Vector2, act: Callable) -> void:
	every = int(G.args.get("ts-every", str(every)))
	for i in int(sec / DT):
		act.call(float(i) * DT)
		_w._step(DT)
		if i % every != 0:
			continue
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var c := get_viewport().get_canvas_transform() * (mid if mid != Vector2.INF else _p.position + Vector2(0, -50))
		var k := float(img.get_width()) / get_viewport().get_visible_rect().size.x
		var crop := G.args.get("ts-crop", "%dx%d" % [CROP.x, CROP.y]) as String
		var size := Vector2i(Vector2(float(crop.get_slice("x", 0)), float(crop.get_slice("x", 1))) * k)
		var from := Vector2i(c * k) - size / 2
		from = from.clamp(Vector2i.ZERO, img.get_size() - size)
		_shots.append(img.get_region(Rect2i(from, size)))
	Pad.reset()


func _save(id: StringName) -> void:
	if _shots.is_empty():
		return
	var s := _shots[0].get_size()
	var rows := int(ceil(float(_shots.size()) / COLS))
	var sheet := Image.create(COLS * (s.x + 4), rows * (s.y + 4), false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.6, 0.6, 0.6))
	for i in _shots.size():
		sheet.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, s), Vector2i((i % COLS) * (s.x + 4), (i / COLS) * (s.y + 4)))
	sheet.save_png("%s/%s_%s.png" % [_out, _job, id])
	print("TOYS_SHEET %s %d frames" % [id, _shots.size()])
