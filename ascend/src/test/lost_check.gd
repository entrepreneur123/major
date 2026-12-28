extends Node
## Dev tool: a finger the phone takes away, a stored run that cannot be read or is from before the lands, and a run started
## before everything it needs is there.
##   run.sh 60 --headless -- --play --seed=1 --stage=9 --job=knight --tool=lost_check      (a HOME of its own: it writes)
## Prints CHECK ok|FAIL <what>   and at the end   CHECK_SUM lost ok=.. fail=..

var _ok := 0
var _fail := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main.call_deferred()


func _yes(what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	print("CHECK %s %s" % ["ok" if good else "FAIL", what])


func _touch(at: Vector2, down: bool, gone: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = at
	e.pressed = down
	e.canceled = gone
	G.ui._input(e)


## Opens a page, taps its button `id` twice where it stands, 0.15 s apart: only that button may have fired.
func _twice(what: String, open: Callable, id: StringName) -> void:
	open.call()
	for i in 60:
		await get_tree().process_frame
	var top: UiScreen = G.ui._top()
	var b: UiKit.Btn = null
	for x in top.buttons:
		b = x if x.id == id else b
	var at: Vector2 = b.rect.get_center()
	for i in 2:
		_touch(at, true)
		for k in 3:
			await get_tree().process_frame
		_touch(at, false)
		for k in 6:
			await get_tree().process_frame
	var under := ""
	for x: UiKit.Btn in G.ui._top().buttons:
		under += String(x.id) + " " if x != b and x.hit(at) else ""
	_yes("%s: tapped twice, only %s fires (under it: %s)" % [what, b.id, under if under != "" else "nothing"], UiScreen._fired == b.get_instance_id() and under != "")


## How many jobs and how many enemies of this stage are not read yet.
func _unread(land: int, stage: int) -> Vector2i:
	var foes := 0
	for w: Dictionary in Formations.stage(stage, land).waves:
		foes += (w.units as Array).filter(func(u: Dictionary) -> bool: return not EnemyDB.known(u.kind)).size()
	return Vector2i(JobDB.PLAYABLE.filter(func(j: StringName) -> bool: return not JobDB.known(j)).size(), foes)


## 이어하기 and 시작 tapped the moment the home screen is there: they wait until nothing is left to read. (Looked at while the page
## is still up: the round reads whoever is missing as it opens, and that is the very hitch.)
func _early(d: Dictionary) -> void:
	for id: StringName in [&"go", &"yes"]:
		G.ui.go_title()
		d["land"] = 2
		d["stage"] = 44
		d["from"] = 1
		d["fight"] = {}
		Save.run = d
		G.ui.open_title()
		JobDB._protos.clear()
		EnemyDB._cache.clear()
		var s: UiScreen = G.ui.screen
		if id == &"yes":
			s.pressed_button(&"new")
		s.pressed_button(id)
		var b: UiKit.Btn = s._b_go if id == &"go" else s._b_yes
		_yes("%s, too early: it says that it waits (%s)" % [id, b.label], b.label == "불러오는 중" and G.ui.screen == s)
		s.pressed_button(&"skip")                                 # (a second tap changes nothing)
		G.ui.on_back()
		_yes("... nor does the back key: it still says so", b.label == "불러오는 중" and s._mode == (&"home" if id == &"go" else &"new") and Save.has_run())
		if id == &"go":
			G.ui.on_focus_lost()                                  # (the notification shade)
		var at := Vector2i(2, 44) if id == &"go" else Vector2i(Save.land, 1)
		var first := _unread(at.x, at.y)
		var left := first
		var n := 0
		while is_instance_valid(s) and not s.is_queued_for_deletion() and n < 600:
			n += 1
			left = _unread(at.x, at.y)
			await get_tree().process_frame
		_yes("... for %d frames, then it starts with nothing left to read (%s of %s)" % [n, left, first], n > 5 and n < 600 and first.x > 0 and first.y > 0 and left == Vector2i.ZERO)
		_yes("... the run that was asked for (%d)" % G.dir.stage, G.dir.stage == (44 if id == &"go" else G.dir.start_stage))
		_yes("... and the world is not held", not G.world.paused or G.ui.screen != null)
		if id == &"go":
			_yes("... but paused, since he had put the phone away", G.world.paused and G.ui.screen != null and G.dir.phase != Director.Phase.IDLE)
			G.ui.on_focus_gained()
		else:
			_yes("... beside the one that was kept: that is still there (places %s, this one is %d)" % [Save.saved(), Save.slot], Save.slot == 2 and int(Save.slot_run(1).get("stage", 0)) == 44 and FileAccess.file_exists(Save.RUN_PATH))


## The account is stored as if the app went to the background: does its file still know of old records?
func _best_in_file() -> bool:
	Save.flush()
	var cf := ConfigFile.new()
	return cf.load(Save.PATH) == OK and cf.has_section("best")


## A run stored by 0.10 or older goes on in land 1, at the start of its stage; that is said once, and its stage is no new record.
func _before_lands(d: Dictionary) -> void:
	d.erase("land")
	d.erase("began")
	d["v"] = 2
	d["stage"] = 17
	d["fight"] = {"wave": 1}
	var cf := ConfigFile.new()
	cf.set_value("run", "data", d)
	Save.use_slot(1)                              # (the one place the runs of those builds lie in)
	cf.save(Save.RUN_PATH)
	Save.news.assign([Save.BEST_GONE])
	Save._load_run()
	_yes("from before the lands: it goes on in land 1", int(Save.run.get("land", 0)) == 1 and int(Save.run.stage) == 17 and Save.run.fight == {})
	_yes("... its stage is no record to beat", int((Save.run.began as Dictionary).best) == 17)
	G.ui.go_title()
	_yes("... and the home screen says that the stage begins anew: \"%s\"" % G.ui.screen._note, G.ui.screen._note != "" and G.ui.screen._note != Save.BEST_GONE)
	_yes("... that the old records are gone is still to be said, also after the next write", _best_in_file() and Save.news == ([Save.BEST_GONE] as Array[String]))
	G.ui.go_title()
	_yes("... it is, once: \"%s\"" % G.ui.screen._note, G.ui.screen._note == Save.BEST_GONE and Save.news.is_empty() and not _best_in_file())
	Save.news.assign([Save.BEST_GONE])
	Save.run_stored = false
	G.ui.go_title()
	_yes("no room for the run: that comes first, the news waits: \"%s\"" % G.ui.screen._note, G.ui.screen._note == Ui.NO_ROOM and Save.news.size() == 1)
	Save.run_stored = true
	Save.news.clear()


func _main() -> void:
	while G.dir == null or G.dir.phase != Director.Phase.AUGMENT or not (G.ui.screen is UiScreen):
		await get_tree().process_frame
	for i in 90:
		await get_tree().process_frame
	var s: UiScreen = G.ui.screen
	s.lock_until = 0.0
	var had: int = G.dir.picks.size()
	var rr: UiKit.Btn = null
	for x in s.buttons:
		rr = x if x.id == &"reroll" else rr
	var at: Vector2 = rr.rect.get_center()
	_touch(at, true)
	var held: bool = rr.down
	_touch(at, false, true)
	_yes("a finger taken away lets the button go and does nothing", held and not rr.down and s._down_btn == null and s._left == 1)
	# --- a double tap on what closes a sheet: the page under it does not get the second one ---
	await _twice("the details over the cards", func() -> void: s.pressed_button(&"info"), &"close")
	_yes("and no card was taken by it (%d, were %d)" % [G.dir.picks.size(), had], G.dir.picks.size() == had and G.ui.screen == s)
	# --- the run's file ---
	G.dir._checkpoint(9, true)
	var whole := FileAccess.get_file_as_bytes(Save.RUN_PATH)
	_yes("a run is stored (%d bytes)" % whole.size(), whole.size() > 500 and Save.run_stored)
	for row: Array in [["whole", whole, null, true, false], ["cut in half", whole.slice(0, whole.size() / 2), null, false, true], ["empty", PackedByteArray(), null, false, true],
			["cut, the next one whole beside it", whole.slice(0, 40), whole, true, false], ["none", null, null, false, false], ["none but the next one", null, whole, true, false]]:
		for pair: Array in [[Save.RUN_PATH, row[1]], [Save.RUN_PATH + Save.TMP, row[2]]]:
			if pair[1] == null:
				DirAccess.remove_absolute(pair[0])
			else:
				var f := FileAccess.open(pair[0], FileAccess.WRITE)
				f.store_buffer(pair[1])
				f.close()
		Save._load_run()
		_yes("%s: a run %s, lost %s" % [row[0], Save.has_run(), Save.run_lost], Save.has_run() == row[3] and Save.run_lost == row[4])
		if row[0] == "cut in half":
			G.ui.go_title()
			_yes("the home screen says it: \"%s\"" % G.ui.screen._note, G.ui.screen._note != "" and not Save.run_lost)
			for i in 60:
				await get_tree().process_frame
			await _twice("설정 on the home screen", func() -> void: G.ui.screen._enter(&"settings"), &"close")
	# --- the autosave writes beside the fight: what is on the disk in the end is what was stored last ---
	Save._load_run()
	for i in 5:
		Save.patch_run({"kills": 100 + i, "tally": {"n": i}}, true)
		(Save.run.tally as Dictionary)["later"] = true          # (changed after it was handed over: that is not in the file yet)
	Save.patch_run({"kills": 200})                              # (the app is left: written before this returns)
	var there := ConfigFile.new()
	there.load(Save.RUN_PATH)
	_yes("stored aside five times and once at once: the last one is in the file", int(there.get_value("run", "data").kills) == 200 and Save.run_stored and Save._writing < 0)
	Save.patch_run({"kills": 300}, true)
	Save._wait_run()
	there.load(Save.RUN_PATH)
	_yes("stored aside: it is in the file, whole", int(there.get_value("run", "data").kills) == 300 and there.get_value("run", "data") == Save.run and Save.run_stored)
	Save.patch_run({"kills": 400}, true)
	await _early(Save.run.duplicate(true))
	Save.use_slot(1)                                            # (a new run took an empty slot; the run from before the lands lies in the first)
	_before_lands(Save.run.duplicate(true))
	Save.clear_run()
	_yes("cleared: nothing of it is left", not FileAccess.file_exists(Save.RUN_PATH) and not FileAccess.file_exists(Save.RUN_PATH + Save.TMP) and not Save.has_run())
	print("CHECK_SUM lost ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()
