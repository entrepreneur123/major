extends Node
## Dev tool: the rules of the skins and of the account's own spec (Skins), on the real hero.
##   run.sh 200 --headless -- --play --nosave --fixed --seed=1 --stage=5 --job=chain --tool=skins_check
## Prints CHECK ok|FAIL <row> | <what> expected=.. got=..   and at the end   CHECK_SUM skins ok=.. fail=..
##   list    the catalogue: ids, names, places, grades; two skins of a grade give the same, a higher grade gives more,
##           nothing heals
##   spec    only WORN skins count, every outfit there is adds up; every job gets exactly that much more
##   live    it is on him from the first moment of a run, once, and after a second run once again; his real
##           swing is shorter and his real run faster by that much
##   door    take() and wear(): only what is owned, only in its own place
##   save    what is stored comes back; a damaged file gives a plain hero and never an error
##   trail   it runs dry when he stands, never draws a line over a jump, stays small, and touches no dice of the fight
##   draw    every skin on every job in every mood is drawn without an error

const TOL := 0.0005

var _w: World
var _p: Player
var _d: Director
var _ok := 0
var _fail := 0


class Easel extends Node2D:
	var what := Callable()
	var drawn := 0
	func _draw() -> void:
		if what.is_valid():
			what.call(self)
			drawn += 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_d = _w.director
	var only := String(G.args.get("sc-only", "")).split(",", false)
	var rows: Array = [["list", _list], ["spec", _spec], ["live", _live], ["door", _door], ["save", _save], ["sheet", _own_item], ["trail", _trail], ["draw", _draw_all], ["death", _death]]
	for r: Array in rows:
		if only.is_empty() or String(r[0]) in only:
			await (r[1] as Callable).call()
	print("CHECK_SUM skins ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _say(id: String, what: String, want: float, got: float, tol: float = TOL) -> void:
	var good := absf(want - got) <= tol
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("sc-all"):
		print("CHECK %s %s | %s expected=%s got=%s" % ["ok" if good else "FAIL", id, what, String.num(want, 4), String.num(got, 4)])


func _yes(id: String, what: String, good: bool) -> void:
	_say(id, what, 1.0, 1.0 if good else 0.0)


## An account that owns `ids` and wears the last one of each place (`on` = false: nothing).
func _account(ids: Array, on: bool = true) -> void:
	var own := {}
	var worn := {}
	for id: StringName in ids:
		own[String(id)] = true
		if on:
			worn[Skins.SLOT_ID[int(Skins.row(id).slot)]] = String(id)
	Skins.unpack(own, worn)


func _all_ids() -> Array:
	return Skins.LIST.map(func(r: Dictionary) -> StringName: return r.id)


# --- the catalogue ------------------------------------------------------------------------------------------

func _list() -> void:
	var ids := {}
	var names := {}
	var latin := RegEx.create_from_string("[A-Za-z]")
	for r in Skins.LIST:
		var id := StringName(r.id)
		var slot := int(r.slot)
		_yes("list", "%s: its own id" % id, not ids.has(id))
		_yes("list", "%s: its own Korean name, 8 letters at most (%s)" % [id, r.name], not names.has(r.name) and String(r.name).length() in range(1, 9) and latin.search(String(r.name)) == null)
		_yes("list", "%s: a known place and grade" % id, slot in range(Skins.SLOTS) and int(r.grade) in range(Rarity.COUNT))
		_yes("list", "%s: the id begins with its place" % id, String(id).begins_with(Skins.SLOT_ID[slot] + "_"))
		var g := Skins.gives(id)
		for r2 in Skins.LIST:
			if int(r2.grade) == int(r.grade):
				_yes("list", "%s and %s: one grade, the same stats" % [id, r2.id], g == Skins.gives(r2.id))
		ids[id] = true
		names[r.name] = true
	_say("list", "every grade has its numbers", Rarity.COUNT, Skins.GIVES.size())
	for i in Skins.GIVES.size():
		var g := Skins.GIVES[i]
		_yes("list", "grade %d: exactly the listed stats" % i, g.keys() == Array(Skins.STATS))
		for k: StringName in g:
			_yes("list", "grade %d: %s is no healing" % [i, k], not k in [&"lifesteal", &"regen", &"kill_heal"])
			_say("list", "grade %d: %s is a whole percent" % [i, k], roundf(float(g[k]) * 100.0), float(g[k]) * 100.0, 0.001)
			_yes("list", "grade %d: more %s than the one below" % [i, k], float(g[k]) > (float(Skins.GIVES[i - 1][k]) if i > 0 else 0.0))
	for s in Skins.SLOTS:
		var of := Skins.of(s)
		_yes("list", "%s: plain first" % Skins.SLOT_ID[s], of[0] == &"")
		for i in range(2, of.size()):
			_yes("list", "%s: grade by grade" % Skins.SLOT_ID[s], Skins.grade_of(of[i]) >= Skins.grade_of(of[i - 1]))
		for g in Rarity.COUNT:
			_yes("list", "%s: one of grade %d" % [Skins.SLOT_ID[s], g], of.any(func(id: StringName) -> bool: return id != &"" and Skins.grade_of(id) == g))


# --- the spec ----------------------------------------------------------------------------------------------

func _spec() -> void:
	_account([])
	_say("spec", "nothing owned: nothing given", 0.0, float(Skins.spec().size()))
	_account(_all_ids(), false)
	_say("spec", "all owned, none worn: nothing given", 0.0, float(Skins.spec().size()))
	# every outfit there is, put on piece by piece through the door
	var wrong := 0
	var outfits := 0
	for a in Skins.of(0):
		for b in Skins.of(1):
			for c in Skins.of(2):
				for e in Skins.of(3):
					var on: Array[StringName] = [a, b, c, e]
					for slot in Skins.SLOTS:
						if Skins.worn(slot) != on[slot]:
							Skins.wear(slot, on[slot])
					outfits += 1
					for k: StringName in Skins.STATS:
						var sum := 0.0
						for id in on:
							sum += float(Skins.GIVES[Skins.grade_of(id)][k]) if id != &"" else 0.0
						wrong += 1 if absf(float(Skins.spec().get(k, 0.0)) - sum) > 1e-6 else 0
					wrong += 1 if Skins.worn_count() != 4 - on.count(&"") else 0
	_say("spec", "%d outfits: what is worn, nothing else" % outfits, 0.0, float(wrong))
	_account(_all_ids())
	var s := Skins.spec()
	for k: StringName in Skins.STATS:
		_say("spec", "four 프리즘: %s" % k, 4.0 * float(Skins.GIVES[Rarity.PRISM][k]), float(s.get(k, 0.0)))
		print("SPEC most %s = %s%%" % [k, String.num(float(s.get(k, 0.0)) * 100.0, 2)])
	# the same plus on every job
	var jobs: Array[StringName] = [&"novice"]
	jobs.append_array(JobDB.playable())
	for id in jobs:
		var bare := {}
		for on: bool in [false, true]:
			_account(_all_ids() if on else [])
			_d._reset()
			_d.phase = Director.Phase.IDLE
			if id != &"novice":
				_p.set_job(JobDB.create(id))
			for k: StringName in Skins.STATS:
				var v := _p.stats.get_stat(k)
				if not on:
					bare[k] = v
					continue
				var g := float(s.get(k, 0.0))
				var want := float(bare[k])
				if k in Stats.MUL_STATS or not k in Stats.ADD_STATS:
					want *= 1.0 + g
				else:
					want += g
				_say("spec", "%s: %s" % [id, k], minf(want, Stats.cap_of(k)), v, maxf(TOL, absf(want) * 1e-5))
			if on:
				_say("spec", "%s: full health is the higher one" % id, _p.max_hp, _p.hp)
				_say("spec", "%s: no card is counted" % id, 0.0, _p.stats.card_gain(&"aspd") + _p.stats.card_sum(&"crit") + float(Growth.card_count(_p, &"crit")))
	# a card and the spec multiply, the card is worth what it says
	_account(_all_ids())
	_d._reset()
	_d.phase = Director.Phase.IDLE
	var before := _p.stats.get_stat(&"aspd")
	_p.stats.add(&"card_x", &"aspd", 0.10, "card")
	_say("spec", "a +10 % card on top is worth 10 %", before * 1.10, _p.stats.get_stat(&"aspd"))


# --- on him ------------------------------------------------------------------------------------------------

func _count_mods() -> int:
	var n := 0
	for m in _p.stats.mods:
		n += 1 if m.kind == "skin" else 0
	return n


## px he runs in half a second at full speed, and how long his first basic lasts.
func _measure() -> Vector2:
	_d._reset()
	_d.phase = Director.Phase.IDLE
	_d._apply_card(_d.deck.debug_card("job:chain", _p), 1)
	_p.position = Vector2(-150.0, 200.0)
	_p.start_action(_p.job.basic(_p, 0))
	var dur := _p.act_dur
	_p.cancel_action()
	Pad.set_touch_stick(Vector2.RIGHT, true)
	var to := G.t + 0.4
	while G.t < to:
		await get_tree().process_frame
	var x := _p.position.x
	var t := G.t
	while G.t < t + 0.5:
		await get_tree().process_frame
	var px := (_p.position.x - x) / (G.t - t)
	Pad.set_touch_stick(Vector2.ZERO, false)
	return Vector2(px, dur)


func _live() -> void:
	_account(_all_ids())
	var n := float(Skins.spec().size())
	_d.to_title()
	_say("live", "at the title", n, float(_count_mods()))
	_d.start_run()
	_say("live", "the first moment of a run", n, float(_count_mods()))
	_d.start_run()
	_say("live", "a second run: once, not twice", n, float(_count_mods()))
	_p.set_job(JobDB.create(&"ninja"))
	_say("live", "after the job is chosen", n, float(_count_mods()))
	_account([])
	var a := await _measure()
	_account(_all_ids())
	var b := await _measure()
	var s := Skins.spec()
	_say("live", "he really runs faster by the spec's move", 1.0 + float(s[&"move"]), b.x / maxf(a.x, 1.0), 0.02)
	_say("live", "his swing is really shorter by the spec's aspd", 1.0 / (1.0 + float(s[&"aspd"])), b.y / maxf(a.y, 0.001), 0.005)
	print("LIVE run %.1f -> %.1f px/s, swing %.3f -> %.3f s" % [a.x, b.x, a.y, b.y])


# --- owning and wearing ---------------------------------------------------------------------------------------

func _door() -> void:
	_account([])
	Skins.wear(Skins.FACE, &"face_smile")
	_yes("door", "cannot wear what is not owned", Skins.worn(Skins.FACE) == &"")
	_yes("door", "takes a skin", Skins.take(&"face_smile"))
	_yes("door", "... owns it and has it on", Skins.owns(&"face_smile") and Skins.worn(Skins.FACE) == &"face_smile" and Skins.dress().face == &"face_smile")
	_yes("door", "not a second time", not Skins.take(&"face_smile"))
	_yes("door", "no skin that does not exist", not Skins.take(&"face_nobody") and Skins.pack().owned.size() == 1)
	Skins.wear(Skins.SHOES, &"face_smile")
	_yes("door", "a face is no shoe", Skins.worn(Skins.SHOES) == &"")
	var g := float(Skins.spec()[&"crit"])
	Skins.wear(Skins.FACE, &"")
	_yes("door", "taken off", Skins.worn(Skins.FACE) == &"" and Skins.dress().plain)
	_yes("door", "... counted while it was on, and no more", g == float(Skins.GIVES[Rarity.COMMON][&"crit"]) and Skins.spec().is_empty())
	Skins.wear(Skins.FACE, &"face_smile")
	_say("door", "on again, counted again", g, float(Skins.spec()[&"crit"]))
	Skins.take(&"face_glow")
	_say("door", "a better one instead of it, not on top", float(Skins.GIVES[Rarity.PRISM][&"crit"]), float(Skins.spec()[&"crit"]))


# --- the file --------------------------------------------------------------------------------------------------

func _save() -> void:
	_account(_all_ids().slice(0, 9))
	Skins.wear(Skins.FACE, &"face_shades")
	Skins.wear(Skins.SHOES, &"shoes_slide")
	var pack := Skins.pack()
	var cf := ConfigFile.new()
	cf.set_value("skins", "owned", pack.owned)
	cf.set_value("skins", "worn", pack.worn)
	var back := ConfigFile.new()
	_yes("save", "the file reads", back.parse(cf.encode_to_text()) == OK)
	_account([])
	Skins.unpack(back.get_value("skins", "owned", {}), back.get_value("skins", "worn", {}))
	_say("save", "owned comes back", 9.0, float(Skins.pack().owned.size()))
	_yes("save", "worn comes back", Skins.worn(Skins.FACE) == &"face_shades" and Skins.worn(Skins.SHOES) == &"shoes_slide" and Skins.worn(Skins.BODY) == &"")
	# a skin of a newer version of the game is kept, not worn and not counted
	Skins.unpack({"face_smile": true, "face_future": true}, {"face": "face_future"})
	_yes("save", "an unknown skin stays in the file", Skins.pack().owned.has("face_future") and Skins.pack().owned.size() == 2)
	_yes("save", "... and is not worn and not counted", Skins.worn(Skins.FACE) == &"" and Skins.owned_of(Skins.FACE) == 1 and Skins.spec().is_empty())
	# damaged files
	var bad: Array = [[null, null], [3, "x"], [[], []], [{1: true, "face_smile": "yes", &"face_angry": 1}, {"face": 7, "shoes": [], "body": null}],
		[{"face_smile": false}, {"face": "face_smile"}], [{"face_smile": true}, {"shoes": "face_smile"}], [{}, {"trail": "trail_bolt"}]]
	for i in bad.size():
		Skins.unpack(bad[i][0], bad[i][1])
		var worn := 0
		for s in Skins.SLOTS:
			worn += 1 if Skins.worn(s) != &"" else 0
		_say("save", "damaged file %d: nothing worn" % i, 0.0, float(worn))
		_say("save", "damaged file %d: only what is truly owned" % i, 1.0 if i == 5 else 0.0, float(Skins.pack().owned.size()))
	_file()


## The file on the disk, under a name of its own: it is whole or it does not count, and the one before it is kept.
func _file() -> void:
	const AT := "user://skins_check.cfg"
	var dir := DirAccess.open("user://")
	var cf := ConfigFile.new()
	for n in [1, 2]:
		cf.set_value("file", "v", 2)
		cf.set_value("skins", "n", n)
		cf.set_value("end", "whole", true)
		_yes("save", "file %d is written" % n, Save._save(cf, AT, n == 2))
	var a := ConfigFile.new()
	var b := ConfigFile.new()
	_yes("save", "the newer file is whole", Save._read(a, AT) and int(a.get_value("skins", "n", 0)) == 2)
	_yes("save", "the one before it is kept", Save._read(b, AT + Save.BAK) and int(b.get_value("skins", "n", 0)) == 1)
	var text := FileAccess.get_file_as_string(AT)
	for cut in range(0, text.length() - 1, 7):
		var f := FileAccess.open(AT, FileAccess.WRITE)
		f.store_string(text.left(cut))
		f.close()
		var c := ConfigFile.new()
		_yes("save", "cut off after %d signs it does not count" % cut, not Save._read(c, AT))
	# a write that is not possible leaves what is there alone and says so
	cf.set_value("skins", "n", 3)
	_yes("save", "both are whole again", Save._save(cf, AT) and Save._save(cf, AT, true))
	var was := FileAccess.get_file_as_string(AT)
	cf.set_value("skins", "n", 4)
	dir.make_dir_recursive("skins_check.cfg.tmp/in_the_way")
	_yes("save", "a write that cannot be made says so", not Save._save(cf, AT, true))
	_yes("save", "... and the file is as it was", FileAccess.get_file_as_string(AT) == was)
	dir.remove("skins_check.cfg.tmp/in_the_way")
	dir.remove("skins_check.cfg.tmp")
	_yes("save", "... and it can be made later", Save._save(cf, AT, true) and Save._read(a, AT) and int(a.get_value("skins", "n", 0)) == 4)
	if FileAccess.file_exists("/dev/full"):
		_yes("save", "a full disk is noticed", not Save._put(cf, "/dev/full"))
	for f: String in [AT, AT + Save.BAK, AT + ".tmp"]:
		if FileAccess.file_exists(f):
			dir.remove(f.get_file())


# --- the stat sheet: what the skins give stands first, and only if there is any -------------------------------------------

func _own_item() -> void:
	_account([])
	_yes("sheet", "no skins, no item", StatSheet.owned([], G.player).is_empty())
	_account(_all_ids(), false)
	_yes("sheet", "none worn, no item", StatSheet.owned([], G.player).is_empty())
	_account(_all_ids())
	var got := StatSheet.owned([], G.player)
	_yes("sheet", "one item", got.size() == 1 and got[0].kind == "account")
	var d := StatSheet.describe(got[0], G.player)
	var said := " ".join(PackedStringArray(d.total))
	for k: StringName in Skins.spec():
		var word: String = StatSheet.LABEL[k]
		_yes("sheet", "%s is on it" % k, said.contains("%s +%d%%" % [word, int(round(float(Skins.spec()[k]) * 100.0))]))


# --- the trail ------------------------------------------------------------------------------------------------------

func _trail() -> void:
	var dt := 1.0 / 60.0
	var j := Rig.Joints.new()
	var pose := Rig.new_pose()
	var job := JobDB.create(&"novice")
	for id in Skins.of(Skins.TRAIL):
		if id == &"":
			continue
		var tr := WalkTrail.new(id)
		var dice := G.rng.state
		var x := 0.0
		var seen := false
		for i in 240:
			x += 250.0 * dt
			job.run_pose(null, pose, x * Player.RUN_PHASE_PER_PX)
			Rig.solve(pose, j)
			tr.tick(dt, Vector2(x, 0.0), j, 0.0, 1.0, 1.0, Vector2(250.0, 0.0), true)
			seen = seen or tr.alive()
		_yes("trail", "%s: something is left behind him" % id, seen)
		_yes("trail", "%s: the dice of the fight are not touched" % id, G.rng.state == dice)
		for i in 180:
			tr.tick(dt, Vector2(x, 0.0), j, 0.0, 1.0, 1.0, Vector2.ZERO, true)
		_yes("trail", "%s: three seconds after he stopped nothing is left" % id, not tr.alive())
		for i in 240:
			tr.tick(dt, Vector2(x + float(i) * 4.0, 0.0), j, 0.0, 1.0, 1.0, Vector2(250.0, 0.0), false)
		_yes("trail", "%s: nothing while he is not to be seen" % id, not tr.alive())
		for i in 60:
			x += 250.0 * dt
			job.run_pose(null, pose, x * Player.RUN_PHASE_PER_PX)
			Rig.solve(pose, j)
			tr.tick(dt, Vector2(x, 0.0), j, 0.0, 1.0, 1.0, Vector2(250.0, 0.0), true)
		tr.clear()
		_yes("trail", "%s: cleared" % id, not tr.alive())


## The run ends: nothing he left behind stands beside the fallen man. (Last of all: he is dead after it.)
func _death() -> void:
	_account(_all_ids())
	Skins.wear(Skins.TRAIL, &"trail_paw")
	G.args["skins"] = "trail_paw"            # (a run without a screen leaves no trail unless it is asked to)
	_d.phase = Director.Phase.IDLE
	_p.input_locked = true
	for i in 60:
		_p.position.x += 4.0
		_p.vel = Vector2(250.0, 0.0)
		_p.job.run_pose(_p, _p.pose, _p.position.x * Player.RUN_PHASE_PER_PX)
		Rig.solve(_p.pose, _p.j)
		_p._trail_tick(1.0 / 60.0, 250.0)
	_yes("death", "a trail lies behind him", _p._trail != null and _p._trail.trail.alive())
	_p.invuln_until = 0.0
	_p.mercy_until = 0.0
	_w.hurt_player(1.0e6, _p.position + Vector2(60.0, 0.0))
	_yes("death", "he is dead", _p.dead)
	_yes("death", "and the floor is clean", not _p._trail.trail.alive())


# --- the pictures ------------------------------------------------------------------------------------------------------

func _draw_all() -> void:
	var easel := Easel.new()
	easel.material = Ink.mat()
	add_child(easel)
	var jobs: Array[StringName] = [&"novice"]
	jobs.append_array(JobDB.playable())
	var dice := G.rng.state
	var n := 0
	for id in jobs:
		var job := JobDB.create(id)
		for awake: bool in [false, true]:
			if awake:
				if id == &"novice":
					continue
				CardArt.wake(job)
			for k in 6:
				var worn: Array[StringName] = [&"", &"", &"", &""]
				for s in Skins.SLOTS:
					worn[s] = Skins.of(s)[1 + k]
				var d := SkinLook.Dress.new(worn)
				for mood: int in [SkinLook.CALM, SkinLook.HURT, SkinLook.FALLEN]:
					var j := Rig.Joints.new()
					var pose := Rig.new_pose()
					if mood == SkinLook.FALLEN:
						Rig.sample(Player.DEATH, 1.0, pose)
					elif mood == SkinLook.HURT:
						job.run_pose(null, pose, 1.1 * float(k))
					else:
						job.idle_pose(null, pose, 0.7 * float(k))
					Rig.solve(pose, j)
					var t := -1.0 if k == 0 else 1.37 * float(k)
					easel.what = func(ci: CanvasItem) -> void:
						job.draw_back(ci, j)
						SkinLook.hero(ci, job, j, d, Pal.MID if mood == SkinLook.HURT else SkinLook.NONE, mood, t, 1.0)
						job.draw_front(ci, j)
					easel.queue_redraw()
					await get_tree().process_frame
					n += 1
	easel.what = func(ci: CanvasItem) -> void:
		for r in Skins.LIST:
			var box := Rect2(20.0, 20.0, 120.0, 120.0)
			match int(r.slot):
				Skins.FACE: SkinFaces.icon(ci, r.id, box, 1.0)
				Skins.SHOES: SkinShoes.icon(ci, r.id, box, 1.0)
				Skins.TRAIL: WalkTrail.icon(ci, r.id, box, 1.0)
	easel.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_yes("draw", "everything was drawn (%d of %d)" % [easel.drawn, n + 1], easel.drawn >= n + 1)
	_yes("draw", "the dice of the fight are not touched", G.rng.state == dice)
	easel.queue_free()
