extends Node
## Dev tool: a finger the phone takes away, and a stored run that cannot be read.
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
	Save.clear_run()
	_yes("cleared: nothing of it is left", not FileAccess.file_exists(Save.RUN_PATH) and not FileAccess.file_exists(Save.RUN_PATH + Save.TMP) and not Save.has_run())
	print("CHECK_SUM lost ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()
