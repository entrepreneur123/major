extends Node
## Dev tool: the hero's skins on paper, drawn by the game's own calls.
##   --sk=face | shoes | body    every skin of that place: large, and at the size of the fight; standing, running, hurt, fallen
##   --sk=heads                  every face: the head alone, large, in five moments; and on the figure in every body colour
##   --sk=hats                   every face under eight jobs' hats
##   --sk=trailicon              the wardrobe's pictures of the trails (WalkTrail.icon)
##   --sk=trail                  every trail behind a hero who runs (large at the top, at the size of the fight below)
##   --sk=trailways              every trail at the size of the fight, behind one who goes up, down and across the court
##   --sk=jobs                   every job of the game in the skins of --skins=… (standing and running)
##   --sk=page                   the wardrobe (without --noui; --sk-tab=0..3, --sk-pick=ID tries one on, --sk-mine = only what he owns)
##   --sk=shoebox                each pair alone: the wardrobe's drawing, five moments of a run, the silhouette of a hit
##   --sk=shoetime               prints what each pair costs to draw (microseconds a foot, and the bare figure)
##   --sk=one                    the worn skins of --skins=… very large (six moments of a run, and standing; --sk-job=ID, --sk-awake; --sk-flash = the hit one in the red of the hit)
##   RES=1080x1920 tools/run.sh 60 --gfx -- --noui --nosave --fixed --tool=skins_sheet --sk=face --shots=DIR --shot-at=1.0
##   --sk-per=N --sk-page=K      only that page of the list, N skins to a page (from 0; there are about twenty to a place) ...
##   --sk-only=a,b               ... or only these
## (`--shot-at` is the moment: blinks, flapping, a trail behind him. Give several: --shot-at=0.4,1.0,1.6)

var _paint: Painter
var _what := "face"
var _t := 0.0
var _jobs: Dictionary = {}
var _trails: Array[WalkTrail] = []
var _ways: Array[WalkTrail] = []         # --sk=trailways: the trails once for every one of WAYS
var _run_j := Rig.Joints.new()
var _run_p := Rig.new_pose()
var _x := 0.0

const SPEED := 250.0
const WAYS: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(0.7071, -0.7071)]


class Painter extends Node2D:
	var tool_node: Node
	func _draw() -> void:
		tool_node.call(&"_paint_sheet", self)


func _ready() -> void:
	if String(G.args.get("sk", "")) == "page":
		set_process(false)
		_open_page.call_deferred()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_what = String(G.args.get("sk", "face"))
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	_paint = Painter.new()
	_paint.tool_node = self
	_paint.material = Ink.mat()
	layer.add_child(_paint)
	for id in _some(Skins.TRAIL):
		_trails.append(WalkTrail.new(id))
	if _what == "trailways":
		for i in _trails.size() * WAYS.size():
			_ways.append(WalkTrail.new(_trails[i % _trails.size()].id))
	_stop_game.call_deferred()


## The skins of a place this sheet shows (nothing on is not among them).
func _some(slot: int) -> Array[StringName]:
	var all := Skins.of(slot).slice(1)
	var only := String(G.args.get("sk-only", ""))
	if only != "":
		return all.filter(func(id: StringName) -> bool: return String(id) in only.split(","))
	var per := int(String(G.args.get("sk-per", "99")))
	var from := per * int(String(G.args.get("sk-page", "0")))
	return all.slice(from, from + per)


## The wardrobe itself, with a tab open, a skin tried on, or only what is owned shown.
func _open_page() -> void:
	for i in 3:
		await get_tree().process_frame
	G.ui.open_skins()
	var page: Node = G.ui.screen
	page._mine = G.args.has("sk-mine")
	page._b_mine.set_toggle(page._mine)
	page._open_tab(int(String(G.args.get("sk-tab", "0"))))
	page.layout()
	if G.args.has("sk-pick"):
		page._choose(StringName(String(G.args["sk-pick"])))
	page._seek()


func _stop_game() -> void:
	if G.world != null:
		G.world.process_mode = Node.PROCESS_MODE_DISABLED
		G.world.visible = false


func _process(delta: float) -> void:
	var dt := G.fixed_dt if G.fixed_dt > 0.0 else minf(delta, 0.05)
	G.rt += dt
	G.t += dt
	G.frame += 1
	_t += dt
	_x += SPEED * dt
	_job(&"novice").run_pose(null, _run_p, _x * Player.RUN_PHASE_PER_PX)
	Rig.solve(_run_p, _run_j)
	for tr in _trails:
		tr.tick(dt, Vector2(_x, 0.0), _run_j, 0.0, 1.0, 1.0, Vector2(SPEED, 0.0), true)
	for i in _ways.size():
		var w := WAYS[i / _trails.size()]
		_ways[i].tick(dt, w * _x, _run_j, 0.0, 1.0, 1.0, w * SPEED, true)
	_paint.queue_redraw()


func _job(id: StringName) -> Job:
	if not _jobs.has(id):
		_jobs[id] = JobDB.create(id)
	return _jobs[id]


## Put one skin on (or the look of --skins when slot < 0).
func _dress(slot: int, id: StringName) -> SkinLook.Dress:
	var w: Array[StringName] = [Skins.worn(0), Skins.worn(1), Skins.worn(2), Skins.worn(3)]
	if slot >= 0:
		w[slot] = id
	return SkinLook.Dress.new(w)


func _man(ci: CanvasItem, d: SkinLook.Dress, job: StringName, at: Vector2, s: float, how: String, phase: float = -1.0) -> void:
	var jb := _job(job)
	var j := Rig.Joints.new()
	var pose := Rig.new_pose()
	var run := 0.0
	if how == "run":
		jb.run_pose(null, pose, phase if phase >= 0.0 else _x * Player.RUN_PHASE_PER_PX)
		run = 1.0
	elif how == "fallen":
		Rig.sample(Player.DEATH, 1.0, pose)
	else:
		jb.idle_pose(null, pose, _t)
	Rig.solve(pose, j)
	ci.draw_set_transform(at, 0.0, Vector2(s, s))
	SkinLook.now = d
	jb.draw_back(ci, j)
	var mood := SkinLook.HURT if how == "hurt" else (SkinLook.FALLEN if how == "fallen" else SkinLook.CALM)
	Rig.fine = s > 1.6
	SkinShoes.large = s > 1.8
	SkinLook.hero(ci, jb, j, d, Pal.HURT if how == "hurt" and G.args.has("sk-flash") else SkinLook.NONE, mood, _t, run)
	jb.draw_front(ci, j)
	SkinShoes.large = false
	Rig.fine = false
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_sheet(ci: CanvasItem) -> void:
	var sz := get_viewport().get_visible_rect().size
	match _what:
		"jobs":
			var ids: Array[StringName] = [&"novice"]
			ids.append_array(JobDB.playable())
			var cols := 4
			var rows := int(ceil(float(ids.size()) / float(cols)))
			for i in ids.size():
				var c := Vector2(sz.x * (0.02 + 0.98 * (float(i % cols) + 0.5) / float(cols)), sz.y * (float(i / cols) + 0.86) / float(rows))
				_man(ci, _dress(-1, &""), ids[i], c + Vector2(-46.0, 0.0), 1.5, "idle")
				_man(ci, _dress(-1, &""), ids[i], c + Vector2(48.0, 0.0), 1.0, "run")
				UiKit.text(ci, c.x, c.y + 6.0, String(ids[i]), 16, Pal.DARK, false, UiKit.C)
		"heads":
			# every face: large in five moments (calm, a blink, a nod, hit, down), under it the fight's size in every body colour
			var faces := _some(Skins.FACE)
			var bodies: Array[StringName] = [&"", &"body_violet", &"body_white", &"body_dots", &"body_gold", &"body_flame"]
			var at_t: Array[float] = [_t, 2.45, 3.7, -1.0, -1.0]
			for i in faces.size():
				var y := sz.y * float(i) / float(faces.size())
				for q in 5:
					var mood := SkinLook.CALM if q < 3 else (SkinLook.HURT if q == 3 else SkinLook.FALLEN)
					var at := Vector2(sz.x * (float(q) + 0.5) / 5.0, y + 52.0)
					if q == 0:
						SkinFaces.icon(ci, faces[i], Rect2(at - Vector2(58.0, 58.0), Vector2(116.0, 116.0)), at_t[q])
					else:
						SkinFaces.head(ci, faces[i], at, 4.2, mood, at_t[q])
				for q in bodies.size():
					var w: Array[StringName] = [faces[i], &"", bodies[q], &""]
					var d := SkinLook.Dress.new(w)
					_man(ci, d, &"novice", Vector2(sz.x * (float(q) + 0.5) / float(bodies.size()), y + 210.0), 1.0, "run" if q % 2 == 1 else "idle")
		"hats":
			# every face under the hats that sit lowest, at the fight's size and half as large again
			var faces := _some(Skins.FACE)
			var jobs: Array[StringName] = [&"chain", &"mage", &"archer", &"cook", &"boxer", &"fisher", &"axe", &"medic"]
			for i in faces.size():
				for q in jobs.size():
					var w: Array[StringName] = [faces[i], &"", &"", &""]
					var c := Vector2(sz.x * (float(q) + 0.5) / float(jobs.size()), sz.y * (float(i) + 0.94) / float(faces.size()))
					_man(ci, SkinLook.Dress.new(w), jobs[q], c + Vector2(-20.0, 0.0), 1.5 if q % 2 == 0 else 1.0, "idle")
		"one":
			var who := StringName(String(G.args.get("sk-job", "novice")))
			if G.args.has("sk-awake") and not _jobs.has(who):
				CardArt.wake(_job(who))
			for i in 6:
				_man(ci, _dress(-1, &""), who, Vector2(sz.x * (0.17 + 0.33 * float(i % 3)), sz.y * (0.3 + 0.3 * float(i / 3))), 3.2, "run", 0.9 * float(i))
			_man(ci, _dress(-1, &""), who, Vector2(sz.x * 0.3, sz.y * 0.95), 4.0, "idle")
			_man(ci, _dress(-1, &""), who, Vector2(sz.x * 0.7, sz.y * 0.95), 4.0, "hurt")
		"shoetime":
			# what each pair costs to draw: microseconds for one foot
			for id in Skins.of(Skins.SHOES):
				var best := INF
				for rep in 12:
					var t0 := Time.get_ticks_usec()
					for k in 25:
						SkinShoes.pose(ci, id, Vector2(200.0, 200.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), 0.2, k % 2 == 0, _t, 1.0, SkinLook.NONE)
					best = minf(best, float(Time.get_ticks_usec() - t0) / 25.0)
				print("shoetime ", id, " ", best)
			var jj := Rig.Joints.new()
			var pp := Rig.new_pose()
			_job(&"novice").idle_pose(null, pp, _t)
			Rig.solve(pp, jj)
			var least := INF
			for rep in 12:
				var t1 := Time.get_ticks_usec()
				for k in 25:
					Rig.draw(ci, jj, Pal.DARK, Pal.LIGHT, 2.0, Pal.LIGHT, -1.0, Rig.HEAD_RING)
				least = minf(least, float(Time.get_ticks_usec() - t1) / 25.0)
			print("shoetime figure ", least)
		"shoebox":
			# the shoes alone: the wardrobe's drawing, then five moments of a run, then the silhouette of a hit
			var ids := _some(Skins.SHOES)
			for i in ids.size():
				var y := sz.y * (float(i) + 0.5) / float(ids.size())
				SkinShoes.icon(ci, ids[i], Rect2(6.0, y - 96.0, 250.0, 192.0), _t)
				SkinShoes._fine = 1
				SkinShoes._tile = false
				SkinShoes._line = SkinShoes.LINE
				for k in 6:
					var o := Vector2(320.0 + 76.0 * float(k), y + 34.0)
					var lean := 0.0 if k > 0 else 0.35
					Ink.stroke(ci, o + Vector2(0.0, -7.0), o + Vector2(46.0 * lean, -53.0), 3.8 * 2.9, Pal.DARK)
					SkinShoes.pose(ci, ids[i], o, Vector2(2.9, 0.0), Vector2(0.0, -2.9), lean, k % 2 == 0, _t + 0.075 * float(k), 0.0 if k == 0 else 1.0,
						Pal.SHIELD if k == 5 else SkinLook.NONE)
		"trailicon":
			# the wardrobe's pictures of the trails, large and as small as a tile gets
			var ids := _some(Skins.TRAIL)
			for i in ids.size():
				var y := sz.y * float(i) / float(ids.size()) + 6.0
				for k in 4:
					var u: float = [196.0, 196.0, 120.0, 84.0][k]
					var r := Rect2(Vector2([8.0, 214.0, 430.0, 580.0][k], y), Vector2(u, u))
					Ink.rrect_line(ci, r, 14.0, 1.5, Pal.TRACK)
					WalkTrail.icon(ci, ids[i], r, -1.0 if k == 0 else _t)
		"trailways":
			for i in _ways.size():
				var n := _trails.size()
				var w := WAYS[i / n]
				var at := Vector2(sz.x * (float(i % n) + (0.5 if w.x == 0.0 else 0.62)) / float(n), sz.y * float(i / n) / 3.0 + (180.0 if w.y < 0.0 else 380.0))
				_ways[i].paint(ci, at - w * _x, 1.0)
				_man(ci, _dress(Skins.TRAIL, _ways[i].id), &"novice", at, 1.0, "run")
		"trail":
			for i in _trails.size():
				var y := sz.y * (float(i) + 0.86) / float(_trails.size())
				var s := 1.7
				var at := Vector2(sz.x * 0.42, y)
				_trails[i].paint(ci, at - Vector2(_x, 0.0) * s, s)
				_man(ci, _dress(Skins.TRAIL, _trails[i].id), &"novice", at, s, "run")
				at = Vector2(sz.x * 0.86, y)
				_trails[i].paint(ci, at - Vector2(_x, 0.0), 1.0)
				_man(ci, _dress(Skins.TRAIL, _trails[i].id), &"novice", at, 1.0, "run")
				UiKit.text(ci, 12.0, y - 24.0, Skins.name_of(_trails[i].id), 20, Pal.DARK, false)
		_:
			var slot := Skins.SLOT_ID.find(_what)
			var list := _some(slot)
			for i in list.size():
				var d := _dress(slot, list[i])
				var y := sz.y * (float(i) + 0.88) / float(list.size())
				_man(ci, d, &"novice", Vector2(sz.x * 0.24, y), 1.6, "idle")
				_man(ci, d, &"novice", Vector2(sz.x * 0.43, y), 1.6, "run")
				_man(ci, d, &"novice", Vector2(sz.x * 0.56, y), 1.0, "idle")
				_man(ci, d, &"novice", Vector2(sz.x * 0.66, y), 1.0, "run")
				_man(ci, d, &"novice", Vector2(sz.x * 0.77, y), 1.0, "hurt")
				_man(ci, d, &"novice", Vector2(sz.x * 0.93, y), 1.0, "fallen")
				UiKit.text(ci, 8.0, y - 40.0, Skins.name_of(list[i]), 18, Pal.DARK, false)
