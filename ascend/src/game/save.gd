extends Node
## Autoload "Save": everything the game keeps between launches.
##
## user://ascend.cfg — settings and records (small, rewritten whole when one of them changes)
##   [settings] sound (bool), haptic (bool), reduce_fx (bool), btn_scale (0.85 .. 1.15),
##              mode (0 기본 | 1 하드 | 2 챌린지: the mode a new run starts in),
##              saver (bool: 절전 — the game runs at 30 fps instead of 60)
##   [best]     stage (highest round cleared in 기본), time (run seconds when it was cleared),
##              stage1 / time1 (하드), stage2 / time2 (챌린지)
##   [hints]    seen ({id: true})
##   [codex]    enemies ({kind: true} every enemy met), jobs ({id: true} every job played)
##   [skins]    owned ({id: true} every skin of the account), worn ({place: id}). See Skins
##
## user://run.cfg — ONE run in progress (see `run` below). Written when a round opens (its cards on
## the table, or its formation about to stand), when it is left (저장하고 나가기, the app going to the
## background) and every few seconds of a fight, so it is picked up where it was left: in the middle of
## the fight, or at the cards that were on the table.
## It is deleted when the run ends (the hero falls) or a new run replaces it.
##
## `run` (Dictionary, {} = no run saved):
##   v            format version (RUN_VERSION). Older ones back to RUN_OLDEST are still read: fields they
##                lack have defaults and cards the game no longer has are left out. A newer one is not.
##   mode         Mode the run was started in
##   seed         G.seed_base of the run (the deck and the formations continue the same sequence)
##   stage        the round to resume at
##   picks        Array[String] card ids in the order they were taken ("job:chain", "stat:atk:1",
##                "prism:twin", "legacy:pirate:keg", "awaken")
##   pick_stage   Array[int] the round each was taken at
##   hand         Array[String] card ids on the table when the run was left in an augment round ([] = none:
##                the round's pick is already in `picks`, or the round has no cards)
##   picked       true = this round's pick is already made (resume straight into the fight)
##   rerolls      rerolls left
##   hp           the hero's HP as a fraction of his maximum (0 .. 1)
##   time, kills, combo    run seconds, takedowns, best combo so far
##   job          the job's id (shown on the home screen's 이어하기)
##   fight        the fight in progress ({} = none: the round opens from its start). See FightSave
##   spent        Array[String] one-time things of the build that are used up ("undying")
##   keep         {card id: number} what a card has used up or still owes (Player.keep)
##   at           unix time of the save

const PATH := "user://ascend.cfg"
const BAK := ".bak"                    # the account file as it was before the last write
const TMP := ".tmp"                    # a file being written: it takes its real name when it is all there
const RUN_PATH := "user://run.cfg"
const RUN_VERSION := 2
const RUN_OLDEST := 1

var sound: bool = true
var haptic: bool = true
var reduce_fx: bool = false
var btn_scale: float = 1.0
var mode: int = 0
var saver: bool = false
var best_stage: int = 0               # 기본 (kept under its old name: older code reads it)
var best_time: float = 0.0
var best_stages: Array[int] = [0, 0, 0]
var best_times: Array[float] = [0.0, 0.0, 0.0]
var hints: Dictionary = {}
var seen_enemies: Dictionary = {}
var seen_jobs: Dictionary = {}
var run: Dictionary = {}

var stored: bool = true                # the last write of the account is on the disk (false: no room left, no right to write)

var _dirty: bool = false
var _whole: bool = false                 # the file on the disk is known to be a good one (worth keeping as BAK)


func _ready() -> void:
	var cf: ConfigFile = null
	for name: String in [PATH, PATH + TMP, PATH + BAK]:
		# (damaged or gone: what was about to replace it, then the one before it. The account's skins must not be lost with it)
		cf = ConfigFile.new()
		if _read(cf, name):
			_whole = name == PATH
			break
		cf = null
	if cf != null:
		sound = cf.get_value("settings", "sound", true)
		haptic = cf.get_value("settings", "haptic", true)
		reduce_fx = cf.get_value("settings", "reduce_fx", false)
		btn_scale = clampf(float(cf.get_value("settings", "btn_scale", 1.0)), 0.85, 1.15)
		mode = clampi(int(cf.get_value("settings", "mode", 0)), 0, 2)
		saver = cf.get_value("settings", "saver", false)
		best_stages[0] = int(cf.get_value("best", "stage", 0))
		best_times[0] = float(cf.get_value("best", "time", 0.0))
		for m: int in [1, 2]:
			best_stages[m] = int(cf.get_value("best", "stage%d" % m, 0))
			best_times[m] = float(cf.get_value("best", "time%d" % m, 0.0))
		hints = _dict(cf.get_value("hints", "seen", {}))
		seen_enemies = _dict(cf.get_value("codex", "enemies", {}))
		seen_jobs = _dict(cf.get_value("codex", "jobs", {}))
		if not _no_io():              # (a test run plays the plain hero whatever the player's file says)
			Skins.unpack(cf.get_value("skins", "owned", {}), cf.get_value("skins", "worn", {}))
	if G.args.has("skins"):
		Skins.from_args(String(G.args.skins))
	best_stage = best_stages[0]
	best_time = best_times[0]
	_load_run()
	apply_fps()


## Read an account file. False = there is none, or it is not all there: a file that was cut off can still be read,
## it just ends early, so its first line says that there must be a last one (files before 0.8 have neither). An
## empty one, what a phone that lost its power leaves behind, reads well too and says nothing.
static func _read(cf: ConfigFile, path: String) -> bool:
	return cf.load(path) == OK and not cf.get_sections().is_empty() and (not cf.has_section("file") or cf.has_section("end"))


## Frame-rate cap. A phone with a 90 / 120 Hz panel would otherwise draw this game two times more
## often than it needs: 60 is the cap, 절전 halves it. Test runs (headless, --fast, the bot) are left alone.
func apply_fps() -> void:
	if G.bot or G.fast > 1 or G.args.has("shots") or DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = 30 if saver else 60


static func _dict(v: Variant) -> Dictionary:
	return (v as Dictionary) if v is Dictionary else {}


## Test runs never touch the player's files, nor does a run that only pretends to own skins (`--savetest` lets them
## on purpose).
func _no_io() -> bool:
	return ((G.bot or G.args.has("skins")) and not G.args.has("savetest")) or G.args.has("nosave")


## Store the account. Returns whether it is on the disk; if not, flush() tries again.
func write() -> bool:
	if _no_io():
		return true
	var cf := ConfigFile.new()
	cf.set_value("file", "v", 2)              # (first and last: see _read)
	cf.set_value("settings", "sound", sound)
	cf.set_value("settings", "haptic", haptic)
	cf.set_value("settings", "reduce_fx", reduce_fx)
	cf.set_value("settings", "btn_scale", btn_scale)
	cf.set_value("settings", "mode", mode)
	cf.set_value("settings", "saver", saver)
	cf.set_value("best", "stage", best_stages[0])
	cf.set_value("best", "time", best_times[0])
	for m: int in [1, 2]:
		cf.set_value("best", "stage%d" % m, best_stages[m])
		cf.set_value("best", "time%d" % m, best_times[m])
	cf.set_value("hints", "seen", hints)
	cf.set_value("codex", "enemies", seen_enemies)
	cf.set_value("codex", "jobs", seen_jobs)
	var skins := Skins.pack()
	cf.set_value("skins", "owned", skins.owned)
	cf.set_value("skins", "worn", skins.worn)
	cf.set_value("end", "whole", true)
	stored = _save(cf, PATH, _whole)
	_whole = stored or (_whole and _read(ConfigFile.new(), PATH))
	_dirty = not stored
	return stored


## Write a file whole or not at all: to a temporary name first, then renamed over the old one, so a
## process killed in the middle of a write (the battery, the system clearing memory) leaves the old
## file intact rather than half a new one. `keep`: a copy of the old file stays beside it (BAK), to fall
## back on. Returns whether it is written; if not (the disk is full), what was there is still there.
static func _save(cf: ConfigFile, path: String, keep: bool = false) -> bool:
	if not _put(cf, path + TMP):
		DirAccess.remove_absolute(path + TMP)
		return false
	if keep:
		DirAccess.copy_absolute(path, path + BAK)
	if DirAccess.rename_absolute(path + TMP, path) == OK:
		return true
	return _put(cf, path)             # the rename is not possible here: a plain write


## Write a file and look whether all of it is there: on a full disk the engine reports no error and leaves an empty one.
static func _put(cf: ConfigFile, path: String) -> bool:
	var data := cf.encode_to_text().to_utf8_buffer()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	f.close()
	f = FileAccess.open(path, FileAccess.READ)
	return f != null and f.get_length() == data.size()


## Write only if something changed since the last write (the app is going to the background).
func flush() -> void:
	if _dirty:
		write()


# --- settings -------------------------------------------------------------------------------------------

## Settings changed from a menu are stored at once.
func set_sound(on: bool) -> void:
	sound = on
	if not on:
		Sfx.bgm(false)
	write()


func set_haptic(on: bool) -> void:
	haptic = on
	write()


func set_mode(m: int) -> void:
	m = clampi(m, 0, 2)
	if m != mode:
		mode = m
		write()


func set_saver(on: bool) -> void:
	saver = on
	apply_fps()
	write()


# --- records ----------------------------------------------------------------------------------------------

func best_of(m: int) -> int:
	return best_stages[clampi(m, 0, 2)]


func best_time_of(m: int) -> float:
	return best_times[clampi(m, 0, 2)]


## Record a cleared round (in the mode being played). Returns true if it is a new best.
func note_progress(stage: int, time: float) -> bool:
	var m := clampi(Mode.cur, 0, 2)
	if stage <= best_stages[m]:
		return false
	best_stages[m] = stage
	best_times[m] = time
	if m == 0:
		best_stage = stage
		best_time = time
	write()
	return true


func hint_seen(id: String) -> bool:
	return hints.get(id, false)


func mark_hint(id: String) -> void:
	if not hints.get(id, false):
		hints[id] = true
		write()


# --- codex ------------------------------------------------------------------------------------------------

## An enemy kind the player has stood in front of. Stored with the next write (a round's checkpoint
## or its clear follows within seconds), so meeting three new kinds is not three file writes.
func meet_enemy(kind: StringName) -> void:
	var k := String(kind)
	if not seen_enemies.get(k, false):
		seen_enemies[k] = true
		_dirty = true


func enemy_seen(kind: StringName) -> bool:
	if seen_enemies.get(String(kind), false):
		return true
	# a save from before the codex existed: whatever debuts up to the best round was met
	var d: Dictionary = EnemyDB.DATA.get(kind, {})
	if d.is_empty() or d.get("boss", false):
		return false
	var far := maxi(best_stages[0], maxi(best_stages[1], best_stages[2]))
	return int(d.get("min_stage", 99)) <= far


func play_job(id: StringName) -> void:
	var k := String(id)
	if k != "" and not seen_jobs.get(k, false):
		seen_jobs[k] = true
		_dirty = true


func job_seen(id: StringName) -> bool:
	return seen_jobs.get(String(id), false)


# --- the run in progress ----------------------------------------------------------------------------------

func has_run() -> bool:
	return not run.is_empty()


## There was a run on the disk and nothing can be made of it (cut off by a power loss, written by a newer game): the home screen says so.
var run_lost: bool = false


func _load_run() -> void:
	_wait_run()
	run_lost = false
	for name: String in [RUN_PATH, RUN_PATH + TMP]:      # (the second: whole, but the power went before it took its name)
		_take_run(name)
		if not run.is_empty():
			run_lost = false
			return
		run_lost = run_lost or FileAccess.file_exists(name)


func _take_run(name: String) -> void:
	run = {}
	var cf := ConfigFile.new()
	if cf.load(name) != OK:
		return
	var d := _dict(cf.get_value("run", "data", {}))
	var v := int(d.get("v", 0))
	if v < RUN_OLDEST or v > RUN_VERSION or int(d.get("stage", 0)) < 1:
		return
	if not (d.get("picks") is Array) or not (d.get("pick_stage") is Array) or not (d.get("hand") is Array):
		return
	if (d.picks as Array).size() != (d.pick_stage as Array).size():
		return
	run = d


var run_stored: bool = true            # the last write of the run is on the disk


## Writing the file takes a few ms, and in the middle of a fight that is a lost frame: every few seconds, on a slow phone. So the
## autosave (`aside`) hands a copy of the run to another thread. Never two at once, and whoever stores, clears or reads waits for it.
var _writing: int = -1                 # its task
var _written: bool = true              # what came of it (read after the wait only)


func _wait_run() -> void:
	if _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)
		_writing = -1
		run_stored = _written


func _exit_tree() -> void:
	_wait_run()


## Store the run's checkpoint (the Director builds `data`).
func store_run(data: Dictionary, aside: bool = false) -> void:
	if _no_io():
		return
	if aside and _writing >= 0 and not WorkerThreadPool.is_task_completed(_writing):
		run = data                             # (a slow disk: the next one, in a few seconds, has it all)
		return
	_wait_run()
	data["v"] = RUN_VERSION
	data["at"] = int(Time.get_unix_time_from_system())
	run = data
	var cf := ConfigFile.new()
	cf.set_value("run", "data", data.duplicate(true) if aside else data)
	if aside:
		_writing = WorkerThreadPool.add_task(func() -> void: _written = _save(cf, RUN_PATH))
		return
	run_stored = _save(cf, RUN_PATH)
	flush()


## Change a few fields of the stored run (the hero's HP when the app is left mid-fight).
func patch_run(fields: Dictionary, aside: bool = false) -> void:
	if run.is_empty():
		return
	var changed := false
	for k: String in fields:
		if run.get(k) != fields[k]:
			run[k] = fields[k]
			changed = true
	if changed:
		store_run(run, aside)


func clear_run() -> void:
	_wait_run()
	if run.is_empty() and not FileAccess.file_exists(RUN_PATH) and not FileAccess.file_exists(RUN_PATH + TMP):
		return
	run = {}
	run_lost = false
	if _no_io():
		return
	for name: String in [RUN_PATH, RUN_PATH + TMP]:
		if FileAccess.file_exists(name):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
