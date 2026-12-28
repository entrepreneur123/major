extends Node
## Autoload "Save": everything the game keeps between launches.
##
## user://ascend.cfg — settings and records (small, rewritten whole when one of them changes)
##   [settings] sound (bool), quiet (bool: heard, but softly), haptic (bool), reduce_fx (bool), btn_scale (0.85 .. 1.15),
##              land (1 …: the land chosen on the home screen, where a new run starts),
##              saver (bool: 절전 — the game runs at 30 fps instead of 60)
##   [land1], [land2] …   what was done in that land (see Land for what it is good for):
##              jobs ({job id: the highest stage it got to}), done (bool: its last stage was won once)
##   (Files before 0.11 have a [best] of the three difficulty modes instead. Those rounds were fought against
##   other enemies and nobody wrote down by which job, so they count for no land and are left behind.)
##   [hints]    seen ({id: true})
##   [codex]    enemies ({kind: true} every enemy met), jobs ({id: true} every job played)
##   [skins]    owned ({id: true} every skin of the account), worn ({place: id}). See Skins
##   [acct]     dev, doc: what the account has earned, bought and unlocked. See Acct
##   [over]     result: what a run that is over came to, until its result page has been up (result_due)
##
## THE RUNS IN PROGRESS: SLOTS places, one run in each: user://run.cfg, run_2.cfg, run_3.cfg. `slot` is the place the run that is
## played keeps to (use_slot, before Director.start_run / resume_run), and `run`, store_run, clear_run … all mean that one. A run
## that is left stays in its place until it is taken up again, ends, or the player gives its place to a new one.
## A run's file (see `run` below) is written when a round opens (its cards on
## the table, or its formation about to stand), when it is left (저장하고 나가기, the app going to the
## background) and every few seconds of a fight, so it is picked up where it was left: in the middle of
## the fight, or at the cards that were on the table.
## It is deleted when the run ends (the hero falls) or a new run takes its place.
##
## `run` (Dictionary, {} = no run saved):
##   v            format version (RUN_VERSION). Older ones back to RUN_OLDEST are still read: fields they
##                lack have defaults and cards the game no longer has are left out. A newer one is not.
##   land         the land it is played in (a run from before the lands goes on in land 1, from the start of its stage)
##   from         the stage it began at: 1, or Land.SKIP (then the stages before it only deal their cards)
##   began        {"best", "gate", "done"}: how far the land was when the run began (Director._land_now)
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
##   at           unix time of the save (Cal.now)
##   coins        what the run has earned so far (paid already: for its result page)
##   hurt, kills_then   the blows he has taken in this stage, and the enemies beaten before it (left in a fight: the quests count on)
##   revived      he was stood up again once (Director)
##   rid          the run's own name: Acct.d.ended says which are over, so no copy of it is taken up anywhere

const PATH := "user://ascend.cfg"
const BAK := ".bak"                    # the account file as it was before the last write
const TMP := ".tmp"                    # a file being written: it takes its real name when it is all there
const RUN_PATH := "user://run.cfg"      # slot 1 (where the one run of the builds before 0.14 lies)
const SLOTS := 3
const RUN_VERSION := 3
const RUN_OLDEST := 1

var sound: bool = true
var quiet: bool = false
var haptic: bool = true
var reduce_fx: bool = false
var btn_scale: float = 1.0
var land: int = 1                     # the land a new run starts in
var saver: bool = false
var lands: Array[Dictionary] = []      # one for every land (Land.COUNT): {"jobs": {id: stage}, "done": bool}
var hints: Dictionary = {}
var seen_enemies: Dictionary = {}
var seen_jobs: Dictionary = {}
var acct_raw: Dictionary = {}          # the account's page of the file as it was read (Acct takes it over at the start)

var result_due: Dictionary = {}        # a run that is over and whose result nobody has got yet (Director._end_run, hand_in)

var slot: int = 1
var run: Dictionary:                   # the run in the current slot ({} = none)
	get:
		return _runs[slot - 1]
	set(v):
		_runs[slot - 1] = v
var _runs: Array[Dictionary] = [{}, {}, {}]

var stored: bool = true                # the last write of the account is on the disk (false: no room left, no right to write)

var _dirty: bool = false
var _whole: bool = false                 # the file on the disk is known to be a good one (worth keeping as BAK)


func _ready() -> void:
	for n in Land.COUNT:
		lands.append({"jobs": {}, "done": false})
	var cf: ConfigFile = null
	for name: String in [PATH, PATH + TMP, PATH + BAK]:
		# (damaged or gone: what was about to replace it, then the one before it. The account's skins must not be lost with it)
		cf = ConfigFile.new()
		if _read(cf, name):
			_whole = name == PATH
			break
		cf = null
	if cf != null:
		# (every value is asked for its kind first: one that is not what it should be must not cost the rest of the account)
		sound = _flag(cf.get_value("settings", "sound", true), true)
		quiet = _flag(cf.get_value("settings", "quiet", false), false)
		haptic = _flag(cf.get_value("settings", "haptic", true), true)
		reduce_fx = _flag(cf.get_value("settings", "reduce_fx", false), false)
		btn_scale = clampf(_num(cf.get_value("settings", "btn_scale", 1.0), 1.0), 0.85, 1.15)
		saver = _flag(cf.get_value("settings", "saver", false), false)
		for n in range(1, Land.COUNT + 1):
			var jobs := _dict(cf.get_value("land%d" % n, "jobs", {}))
			for id: Variant in jobs:
				if id is String or id is StringName:
					(lands[n - 1].jobs as Dictionary)[String(id)] = clampi(int(_num(jobs[id], 0.0)), 0, Land.STAGES)
			lands[n - 1].done = _flag(cf.get_value("land%d" % n, "done", false), false)
		land = int(_num(cf.get_value("settings", "land", 1), 1.0))
		if cf.has_section("best"):
			for key in cf.get_section_keys("best"):
				if key.begins_with("stage") and _num(cf.get_value("best", key), 0.0) > 0.0:
					news.append(BEST_GONE)
					break
		hints = _dict(cf.get_value("hints", "seen", {}))
		seen_enemies = _dict(cf.get_value("codex", "enemies", {}))
		seen_jobs = _dict(cf.get_value("codex", "jobs", {}))
		if not _no_io():              # (a test run plays the plain hero whatever the player's file says)
			Skins.unpack(cf.get_value("skins", "owned", {}), cf.get_value("skins", "worn", {}))
		acct_raw = _dict(cf.get_value("acct", "a", {}))
		result_due = _sound_result(_dict(cf.get_value("over", "result", {}))) if not _no_io() else {}
	if G.args.has("skins"):
		Skins.from_args(String(G.args.skins))
	if not land_open(land):
		land = 1
	_load_runs()
	apply_fps()
	apply_sound()


## Read an account file. False = there is none, or it is not all there: a file that was cut off can still be read,
## it just ends early, so its first line says that there must be a last one (files before 0.8 have neither). An
## empty one, what a phone that lost its power leaves behind, reads well too and says nothing.
static func _read(cf: ConfigFile, path: String) -> bool:
	return _load(cf, path) and not cf.get_sections().is_empty() \
		and (not cf.has_section("file") or cf.has_section("end") and (cf.has_section("sum") or _num(cf.get_value("file", "v"), 0.0) < 3.0))


## ... any file of ours. The power can also take a piece out of the middle (a block of nothing), and what is left may still read well, as
## an account that owns nothing: the last lines say what all before them adds up to (files before 0.14 have no such lines).
const SUM := "[sum]\n\nall=\"%s\"\n"

static func _load(cf: ConfigFile, path: String) -> bool:
	var data := FileAccess.get_file_as_bytes(path)
	var at := data.size() - (SUM % "".rpad(64)).length()
	if at > 0 and data.slice(at, at + 5).get_string_from_ascii() == SUM.left(5) and data.slice(at) != _sum(data.slice(0, at)):
		return false
	return cf.load(path) == OK


static func _sum(data: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return (SUM % h.finish().hex_encode()).to_ascii_buffer()


## Frame-rate cap. A phone with a 90 / 120 Hz panel would otherwise draw this game two times more
## often than it needs: 60 is the cap, 절전 halves it. Test runs (headless, --fast, the bot) are left alone.
func apply_fps() -> void:
	if G.bot or G.fast > 1 or G.args.has("shots") or DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = 30 if saver else 60


static func _dict(v: Variant) -> Dictionary:
	return (v as Dictionary) if v is Dictionary else {}


## A stored result as Quests and Net can take it ({} = there is none, or it is damaged).
static func _sound_result(d: Dictionary) -> Dictionary:
	var name: Variant = d.get("rid", "")
	var job: Variant = d.get("job_id", "")
	var in_land := int(_num(d.get("land", 0), 0.0))
	if not name is String or name == "" or not (job is String or job is StringName) or in_land < 1 or in_land > Land.COUNT:
		return {}
	return {"rid": name, "land": in_land, "from": clampi(int(_num(d.get("from", 1), 1.0)), 1, Land.STAGES), "stage": clampi(int(_num(d.get("stage", 1), 1.0)), 1, Land.STAGES),
		"time": maxf(0.0, _num(d.get("time", 0.0), 0.0)), "job_id": StringName(job), "won": _flag(d.get("won", false), false), "revived": _flag(d.get("revived", false), false),
		"rest": clampi(int(_num(d.get("rest", 0), 0.0)), 0, 9999)}


static func _num(v: Variant, other: float) -> float:
	return float(v) if v is int or (v is float and is_finite(v)) else other


static func _flag(v: Variant, other: bool) -> bool:
	return bool(v) if v is bool else other


## Test runs never touch the player's files, nor does a run that only pretends to own skins (`--savetest` lets them
## on purpose).
func _no_io() -> bool:
	return ((G.bot or G.args.has("skins")) and not G.args.has("savetest")) or G.args.has("nosave")


## Store the account. Returns whether it is on the disk; if not, flush() tries again.
func write() -> bool:
	if _no_io():
		return true
	var cf := ConfigFile.new()
	cf.set_value("file", "v", 3)              # (first and last: see _read)
	cf.set_value("settings", "sound", sound)
	cf.set_value("settings", "quiet", quiet)
	cf.set_value("settings", "haptic", haptic)
	cf.set_value("settings", "reduce_fx", reduce_fx)
	cf.set_value("settings", "btn_scale", btn_scale)
	cf.set_value("settings", "land", land)
	cf.set_value("settings", "saver", saver)
	for n in range(1, Land.COUNT + 1):
		if not (lands[n - 1].jobs as Dictionary).is_empty():
			cf.set_value("land%d" % n, "jobs", lands[n - 1].jobs)
			cf.set_value("land%d" % n, "done", lands[n - 1].done)
	cf.set_value("hints", "seen", hints)
	cf.set_value("codex", "enemies", seen_enemies)
	cf.set_value("codex", "jobs", seen_jobs)
	if BEST_GONE in news:
		cf.set_value("best", "stage", 1)      # (not said yet: the next start still has to know)
	var skins := Skins.pack()
	cf.set_value("skins", "owned", skins.owned)
	cf.set_value("skins", "worn", skins.worn)
	cf.set_value("acct", "a", Acct.pack() if Acct.is_node_ready() else acct_raw)
	if not result_due.is_empty():
		cf.set_value("over", "result", result_due)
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
	data.append_array(_sum(data))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	f.close()
	f = FileAccess.open(path, FileAccess.READ)
	return f != null and f.get_length() == data.size()


## Something of the account changed that need not be on the disk this very moment (the next write takes it along).
func soil() -> void:
	_dirty = true


## Write only if something changed since the last write (the app is going to the background).
func flush() -> void:
	if _dirty:
		write()


# --- settings -------------------------------------------------------------------------------------------

## Settings changed from a menu are stored at once.
const QUIET_DB := -11.0
const SOUND_WORD: Array[String] = ["끔", "작게", "크게"]


## How loud the game is: 0 = 끔, 1 = 작게, 2 = 크게.
func sound_step() -> int:
	return 0 if not sound else 1 if quiet else 2


func set_sound_step(step: int) -> void:
	sound = step > 0
	quiet = step == 1
	apply_sound()
	if not sound:
		Sfx.bgm(false)
	write()


func apply_sound() -> void:
	AudioServer.set_bus_volume_db(0, QUIET_DB if quiet else 0.0)


func set_haptic(on: bool) -> void:
	haptic = on
	write()


func set_land(n: int) -> void:
	if n != land and land_open(n):
		land = n
		write()


## Fewer flashes and a steadier picture (no black frames, a third of the shaking: Fx).
func set_calm(on: bool) -> void:
	reduce_fx = on
	write()


func set_saver(on: bool) -> void:
	saver = on
	apply_fps()
	write()


# --- the lands -------------------------------------------------------------------------------------------------

## The highest stage `job` got to in land `n` (0 = never played there past the first one).
func job_reached(n: int, job: StringName) -> int:
	return int((lands[n - 1].jobs as Dictionary).get(String(job), 0)) if n >= 1 and n <= Land.COUNT else 0


## ... and the highest any job got to.
func reached(n: int) -> int:
	var far := 0
	if n >= 1 and n <= Land.COUNT:
		for id: String in lands[n - 1].jobs:
			far = maxi(far, int(lands[n - 1].jobs[id]))
	return far


## The jobs that got to stage Land.GATE in land `n`, in the order the game lists its jobs. Land.GATE_JOBS of them open the next land.
func gate_jobs(n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in JobDB.playable():
		if job_reached(n, id) >= Land.GATE:
			out.append(id)
	return out


## May a run start in land `n`?
func land_open(n: int) -> bool:
	return Land.made(n) and (n == 1 or gate_jobs(n - 1).size() >= Land.GATE_JOBS)


## Was the last stage of land `n` won once? (Then it may be started at Land.SKIP.)
func land_done(n: int) -> bool:
	return n >= 1 and n <= Land.COUNT and bool(lands[n - 1].done)


## `job` won `stage` of land `n`: he has got to the next one. Returns true when that is further than he ever was.
func note_stage(n: int, job: StringName, stage: int) -> bool:
	if n < 1 or n > Land.COUNT or job == &"" or job == &"novice":
		return false
	var row := lands[n - 1]
	var won := stage >= Land.STAGES
	var to := mini(stage + 1, Land.STAGES)
	if to <= job_reached(n, job) and (not won or bool(row.done)):
		return false
	row.jobs[String(job)] = maxi(to, job_reached(n, job))
	row.done = bool(row.done) or won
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
	return seen_enemies.get(String(kind), false)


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


static func run_path(n: int) -> String:
	return RUN_PATH if n == 1 else "user://run_%d.cfg" % n


## What lies in slot `n` ({} = nothing).
func slot_run(n: int) -> Dictionary:
	return _runs[n - 1] if n >= 1 and n <= SLOTS else {}


## The slots that hold a run, the one left last first.
func saved() -> Array[int]:
	var out: Array[int] = []
	for n in range(1, SLOTS + 1):
		if not _runs[n - 1].is_empty():
			out.append(n)
	out.sort_custom(func(a: int, b: int) -> bool:
		var at := int(_runs[a - 1].get("at", 0))
		var bt := int(_runs[b - 1].get("at", 0))
		return at > bt or (at == bt and a < b))
	return out


## A slot with nothing in it (0 = all are taken).
func free_slot() -> int:
	for n in range(1, SLOTS + 1):
		if _runs[n - 1].is_empty():
			return n
	return 0


## From now on `run` is the one in slot `n`.
func use_slot(n: int) -> void:
	if n < 1 or n > SLOTS or n == slot:
		return
	_wait_run()
	slot = n
	run_stored = true


## Give a slot free (the player throws a run away).
func drop_slot(n: int) -> void:
	var was := slot
	use_slot(n)
	if has_run():
		Acct.end_run(String(run.get("rid", "")))
	clear_run()
	use_slot(was)
	flush()


## What the home screen has to say once: what an update could not take along.
var news: Array[String] = []
const BEST_GONE := "랜드가 새로 생겨 예전 최고 기록은 이어지지 않습니다"


func next_news() -> String:
	_dirty = true                         # (said: the next write leaves it out)
	return news.pop_front()


## There was a run on the disk and nothing can be made of it (cut off by a power loss, written by a newer game): the home screen says so.
var run_lost: bool = false


func _load_runs() -> void:
	var lost := false
	for n in range(1, SLOTS + 1):
		use_slot(n)
		_load_run()
		lost = lost or run_lost
	run_lost = lost
	var all := saved()
	use_slot(all[0] if not all.is_empty() else 1)


## Reads the run of the current slot.
func _load_run() -> void:
	_wait_run()
	run_lost = false
	for name: String in [run_path(slot), run_path(slot) + TMP]:      # (the second: whole, but the power went before it took its name)
		_take_run(name)
		if not run.is_empty():
			run_lost = false
			return
		if FileAccess.file_exists(name):
			run_lost = true
			if not _no_io():              # (laid aside: it is said once, not at every start from now on)
				DirAccess.rename_absolute(name, name + ".bad")


func _take_run(name: String) -> void:
	run = {}
	var cf := ConfigFile.new()
	if _load(cf, name):
		run = sound_run(_dict(cf.get_value("run", "data", {})))


## A stored run as this build goes on with it ({} = it cannot): from a file, or from the account's cloud (Cloud).
func sound_run(d: Dictionary) -> Dictionary:
	var v := int(_num(d.get("v", 0), 0.0))
	if v < RUN_OLDEST or v > RUN_VERSION or int(_num(d.get("stage", 0), 0.0)) < 1:
		return {}
	if not (d.get("picks") is Array) or not (d.get("pick_stage") is Array) or not (d.get("hand") is Array):
		return {}
	if (d.picks as Array).size() != (d.pick_stage as Array).size():
		return {}
	if v < 3:
		# from before the lands: the same hero goes on in land 1. The fight he was in is not one of land 1's, so
		# the stage opens from its start.
		if not _dict(d.get("fight", {})).is_empty():
			news.push_front("새 버전이라 스테이지 처음부터 이어집니다")
		d.erase("mode")
		d["land"] = 1
		d["from"] = 1
		d["fight"] = {}
		d["stage"] = mini(int(d.stage), Land.STAGES)
		# (the stage he stands in counts as reached: falling there is no record)
		d["began"] = {"best": maxi(int(d.stage), reached(1)), "gate": gate_jobs(1).size(), "done": land_done(1)}
		d["v"] = RUN_VERSION
	if not Land.made(int(_num(d.get("land", 0), 0.0))) or int(d.stage) > Land.STAGES:
		return {}
	if not (d.get("fight", {}) is Dictionary):
		d["fight"] = {}                   # the stage opens from its start
	if String(d.get("rid", "")) == "":
		# (a run from before 0.14 has no name yet. Made from what it is, so that it gets the same one at every start until it is stored)
		d["rid"] = ("%s %s %s" % [d.get("seed", 0), d.get("at", 0), d.picks]).sha256_text().left(16)
	return d


## A run of the account's cloud into slot `n` ({}: what lies there is over). It keeps its own time (`at`): the later one wins everywhere.
func put_run(n: int, d: Dictionary) -> void:
	_wait_run()
	_runs[n - 1] = d
	if _no_io():
		return
	var path := run_path(n)
	if not d.is_empty():
		var cf := ConfigFile.new()
		cf.set_value("run", "data", d)
		_save(cf, path)
		return
	for name: String in [path, path + TMP]:
		if FileAccess.file_exists(name):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(name))


var run_stored: bool = true            # the last write of the run is on the disk


## The run could not be written the last time it was tried: there is no room left on the phone.
func run_unsaved() -> bool:
	if _writing >= 0 and WorkerThreadPool.is_task_completed(_writing):
		_wait_run()
	return not run_stored and has_run()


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
	# (the server's time when it is known: two phones have to agree which copy is the later one. The copy before it may have been left while
	# the phone's clock stood ahead: this one is later all the same)
	var last := maxi(int(data.get("at", 0)), int(run.get("at", 0)) if run.get("rid", "") == data.get("rid", "") else 0)
	data["at"] = Cal.now() if Cal.now() >= last else last + 1
	run = data
	var cf := ConfigFile.new()
	cf.set_value("run", "data", data.duplicate(true) if aside else data)
	var path := run_path(slot)
	if aside:
		_writing = WorkerThreadPool.add_task(func() -> void: _written = _save(cf, path))
		return
	# (the account first: what the run has earned is on the disk before the run says that it is past it. Cut off between the two, he
	# fights the stage again and it does not pay twice: Acct "paid". And once more, if there was no room and the run has made some.)
	flush()
	run_stored = _save(cf, path)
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
	var path := run_path(slot)
	if run.is_empty() and not FileAccess.file_exists(path) and not FileAccess.file_exists(path + TMP):
		return
	run = {}
	run_lost = false
	if _no_io():
		return
	for name: String in [path, path + TMP]:
		if FileAccess.file_exists(name):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
