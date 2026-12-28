extends Node
## Dev tool: THE LANDS (Land, Save.lands, Director from_stage / won) on the real game. It WRITES the account and the run, so
## it wants a home of its own (check_all.sh gives it one):
##   XDG_DATA_HOME=$(mktemp -d) run.sh 300 --headless -- --play --savetest --fixed --fast=8 --seed=1 --stage=2 --job=chain --tool=land_check
## Prints CHECK ok|FAIL <row> | <what>   and at the end   CHECK_SUM land ok=.. fail=..    (--dc-all: the good ones too)
##   table   the eight rows, the curves only go up, the casts of the lands share nobody, every one of them is in the codex
##   save    what opens a land and what does not; the file written and read back; a broken file; a run and an account from before the lands
##   from13  every job: a card from every round before stage 13 (six screens: the job is chosen before) and no fight, the hero as strong as one who played there; left and picked up in between
##   gate    the third job gets to stage 30: the next land is open, also when he falls right after
##   end     stage 50 won: the result says so, no run is left to go on with, the land may be started at 13; again = the same land from the same stage

var _w: World
var _d: Director
var _p: Player
var _ok := 0
var _fail := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.02"
	_main.call_deferred()


func _main() -> void:
	var own := OS.get_environment("XDG_DATA_HOME")
	if own == "" or not OS.get_user_data_dir().begins_with(own) or G.args.has("nosave"):
		print("CHECK FAIL home | it writes the account: give it an XDG_DATA_HOME of its own, and no --nosave")
		print("CHECK_SUM land ok=0 fail=1")
		get_tree().quit()
		return
	await _fight()
	_w = G.world
	_d = _w.director
	_p = _w.player
	var only := String(G.args.get("dc-only", "")).split(",", false)
	for r: Array in [["table", _table], ["save", _save], ["from13", _from13], ["gate", _gate], ["end", _end]]:
		if only.is_empty() or String(r[0]) in only:
			_blank()
			await (r[1] as Callable).call()
	print("CHECK_SUM land ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _yes(id: String, what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("dc-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", id, what])


## An account that has done nothing yet.
func _blank() -> void:
	for n in Land.COUNT:
		Save.lands[n] = {"jobs": {}, "done": false}
	Save.land = 1
	Save.write()
	Save.clear_run()


func _title() -> void:
	G.ui.go_title()
	_d.start_job = &""
	_d.start_stage = 1
	G.cheat_invincible = true


## Every run that is kept is thrown away. (Leaving one keeps it, and with all places taken a new one does not begin: it asks for a place.)
func _no_runs() -> void:
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)


func _fight(sec: float = 30.0) -> bool:
	var t := G.rt
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
		if G.rt - t > sec:
			return false
	return true


func _phase(ph: int, sec: float = 20.0) -> bool:
	var t := G.rt
	while _d.phase != ph:
		await get_tree().process_frame
		if G.rt - t > sec:
			return false
	return true


## Everybody of the round falls, those who are still to come as well.
func _win_round() -> void:
	_d.wave = _d.waves
	for i in 3:
		for e in _w.enemies.duplicate():
			if not e.dead:
				e.affix = &""
				e.die(null)


# --- the table ------------------------------------------------------------------------------------------------------

func _table() -> void:
	_cards_of_the_land()
	_yes("table", "eight rows, the first two made", Land.LIST.size() == Land.COUNT and Land.COUNT == 8 and Land.last_made() == 2)
	_yes("table", "50 stages, 30 by 3 jobs, start at the awakening", Land.STAGES == 50 and Land.GATE == 30 and Land.GATE_JOBS == 3 and Cfg.round_for(Land.SKIP) == Cfg.Round.AWAKEN)
	var casts: Array[Dictionary] = []
	for n in range(1, Land.last_made() + 1):
		var id := "table/%d" % n
		var up := true
		var fair := true
		for s in range(1, Land.STAGES + 1):
			if s > 1:
				up = up and Land.hp_at(s, n) > Land.hp_at(s - 1, n) and Land.dmg_at(s, n) > Land.dmg_at(s - 1, n) and Land.heat_at(s, n) > Land.heat_at(s - 1, n)
				fair = fair and Land.hp_at(s, n) / Land.hp_at(s - 1, n) < 1.09
			if n > 1:
				up = up and Land.hp_at(s, n) > Land.hp_at(s, n - 1) and Land.dmg_at(s, n) > Land.dmg_at(s, n - 1)
		_yes(id, "every stage is harder than the one before, and than the same one of the land before", up)
		_yes(id, "and by no more than 9 % health at a time", fair)
		_yes(id, "outside the table nothing breaks", Land.hp_at(0, n) == Land.hp_at(1, n) and Land.hp_at(99, n) == Land.hp_at(Land.STAGES, n))
		var bad := Formations.problems(n)
		_yes(id, "the stages keep the rules %s" % str(bad.slice(0, 3)), bad.is_empty())
		_yes(id, "50 of them", Formations.table(n).size() == Land.STAGES)
		var cast: Dictionary = {}
		var ideas: Dictionary = {}
		var names: Dictionary = {}
		var late := 0.0
		for s in range(1, Land.STAGES + 1):
			var f := Formations.stage(s, n)
			_yes(id, "stage %d has a line of its own" % s, String(f.idea) != "" and not ideas.has(f.idea))
			var by := 0.0
			for i in (f.waves as Array).size() - 1:
				by += Director.wave_wait(f.waves, i)
			for u: Dictionary in f.waves[-1].units:
				late = maxf(late, by + float(u.delay))
			ideas[f.idea] = true
			for w: Dictionary in f.waves:
				for u: Dictionary in w.units:
					cast[u.kind] = true
					if u.get("champ", false):
						_yes(id, "stage %d: its leader has a name of his own (%s)" % [s, u.get("title", "")], String(u.get("title", "")) != "" and not names.has(u.title))
						names[u.title] = true
		_yes(id, "the last wave of a stage comes before the clock says to hurry (%.0f s; the fight itself: limit_check)" % late, late < Director.ROUND_LIMIT - Director.LIMIT_NOTE)
		casts.append(cast)
		for k: StringName in cast:
			var at := EnemyDB.first_met(k)
			_yes(id, "%s stands in the codex under this land (%s)" % [k, at], at.x == n and at.y >= 1 and EnemyDB.exists(k))
		_yes(id, "the first of them all is there from the start", int(Formations.debuts(n).get(Land.LIST[n - 1].first, 0)) == 1)
	for k: StringName in casts[0]:
		_yes("table", "%s lives in one land only" % k, not casts[1].has(k))
	_yes("table", "the lands together have everybody (%d + %d)" % [casts[0].size(), casts[1].size()], casts[0].size() + casts[1].size() == _placeable())


## The kinds a stage can ask for (all but the bosses' own and those that only come out of others).
func _placeable() -> int:
	var n := 0
	for k: StringName in EnemyDB.DATA:
		if int(EnemyDB.DATA[k].get("min_stage", 0)) < 99 and not EnemyDB.DATA[k].get("boss", false) and EnemyDB.exists(k):
			n += 1
	return n


# --- the account ------------------------------------------------------------------------------------------------------

## The account as the next launch of the game would read it.
func _again() -> Node:
	var s: Node = (load("res://src/game/save.gd") as GDScript).new()
	add_child(s)
	remove_child(s)
	return s


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _save() -> void:
	_yes("save", "at first only land 1 is open", Save.land_open(1) and not Save.land_open(2) and not Save.land_done(1) and Save.reached(1) == 0)
	Save.set_land(2)
	_yes("save", "a closed land cannot be chosen", Save.land == 1)
	Save.note_stage(1, &"chain", 28)
	_yes("save", "28 won = he got to 29, which is not 30", Save.job_reached(1, &"chain") == 29 and Save.gate_jobs(1).is_empty())
	Save.note_stage(1, &"chain", 29)
	Save.note_stage(1, &"chain", 40)
	Save.note_stage(1, &"chain", 3)
	_yes("save", "one job counts once, and never loses what he had", Save.gate_jobs(1) == [&"chain"] and Save.job_reached(1, &"chain") == 41 and not Save.land_open(2))
	Save.note_stage(1, &"novice", 45)
	Save.note_stage(1, &"", 45)
	_yes("save", "the bare hero counts for nothing", Save.gate_jobs(1).size() == 1)
	Save.note_stage(1, &"mage", 29)
	_yes("save", "two are not enough", Save.gate_jobs(1).size() == 2 and not Save.land_open(2))
	Save.note_stage(2, &"ninja", 35)
	_yes("save", "a job of another land does not help", not Save.land_open(2))
	Save.note_stage(1, &"ninja", 29)
	_yes("save", "three open land 2, and only land 2", Save.land_open(2) and not Save.land_open(3) and not Save.land_open(0) and not Save.land_open(9))
	Save.set_land(2)
	_yes("save", "now it can be chosen", Save.land == 2)
	Save.note_stage(1, &"mage", 49)
	_yes("save", "50 reached is not 50 won", Save.job_reached(1, &"mage") == 50 and not Save.land_done(1))
	Save.note_stage(1, &"mage", 50)
	_yes("save", "50 won finishes the land", Save.job_reached(1, &"mage") == 50 and Save.land_done(1) and not Save.land_done(2))
	var s := _again()
	_yes("save", "the next launch knows all of it", s.lands == Save.lands and s.land == 2 and s.land_done(1) and s.land_open(2))
	s.free()
	# a file somebody (or a bad disk) wrote nonsense into
	_put(Save.PATH, "[settings]\n\nland=7\n\n[land1]\n\njobs={\"chain\": 900, \"mage\": -4, \"gone\": 44}\ndone=true\n\n[land2]\n\njobs=5\n")
	s = _again()
	_yes("save", "nonsense in the file: numbers kept in their bounds, a land that is not there is not chosen", s.land == 1 and s.job_reached(1, &"chain") == 50 and s.job_reached(1, &"mage") == 0 and s.reached(2) == 0)
	_yes("save", "a job the game does not have opens nothing", s.gate_jobs(1) == [&"chain"])
	s.free()
	# one value of the wrong kind costs that value and nothing else
	for bad: String in ["[settings]\n\nsound=[1]\nbtn_scale=#1\nland=[2]\n", "[settings]\n\nsound=false\n\n[land2]\n\njobs={3: 4, \"mage\": [30]}\ndone=\"yes\"\n"]:
		_put(Save.PATH, bad + "\n[land1]\n\njobs={\"chain\": 30, \"mage\": &\"x\"}\ndone=true\n\n[codex]\n\nenemies={\"slime\": true}\n")
		s = _again()
		_yes("save", "a value of the wrong kind does not cost the rest of the account", s.land == 1 and s.job_reached(1, &"chain") == 30 and s.job_reached(1, &"mage") == 0
			and s.land_done(1) and not s.land_done(2) and s.enemy_seen(&"slime") and is_equal_approx(s.btn_scale, 1.0))
		s.free()
	# the account and the run of 0.9 / 0.10
	_put(Save.PATH, "[settings]\n\nsound=false\nmode=1\n\n[best]\n\nstage=0\ntime=0.0\nstage1=12\ntime1=235.5\nstage2=0\ntime2=0.0\n\n[codex]\n\nenemies={\"slime\": true}\n")
	_put(Save.RUN_PATH, "[run]\n\ndata={\"v\": 2, \"mode\": 1, \"seed\": 5, \"stage\": 64, \"picks\": [\"job:chain\"], \"pick_stage\": [1], \"hand\": [], \"picked\": true, \"rerolls\": 0, \"hp\": 0.5, \"time\": 9.0, \"kills\": 3, \"combo\": 4, \"job\": \"chain\", \"fight\": {\"foes\": [1, 2]}}\n")
	s = _again()
	_yes("save", "an account from before: settings and codex kept, land 1 open and nothing done", not s.sound and s.enemy_seen(&"slime") and s.reached(1) == 0 and s.land == 1)
	_yes("save", "... and the home screen has two things to say: the fight begins anew, the old best is gone %s" % [s.news], s.news.size() == 2 and s.news[1] == Save.BEST_GONE)
	_yes("save", "a run from before goes on in land 1, at a stage it has, without the old fight", s.has_run() and int(s.run.land) == 1 and int(s.run.stage) == Land.STAGES and (s.run.fight as Dictionary).is_empty())
	Save.run = s.run
	s.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.RUN_PATH))
	for old: Array in [["[best]\n\nstage=9\n", true], ["[best]\n\nstage=0\ntime=0.0\nstage1=0\nstage2=0\n", false], ["", false]]:
		_put(Save.PATH, "[settings]\n\nsound=true\n\n" + String(old[0]))
		s = _again()
		_yes("save", "an account with \"%s\": %s" % [String(old[0]).replace("\n", " "), s.news], s.news == ([Save.BEST_GONE] if old[1] else []))
		s.free()
	_title()
	_yes("save", "... and really does", _d.resume_run() and _d.stage == 50 and _p.job.id == &"chain" and Land.cur == 1 and _d.from_stage == 1)
	await _fight()
	# (fields of a run that make no sense)
	for bad: Dictionary in [{"land": 5}, {"land": 0}, {"stage": 51}, {"stage": 0}, {"v": 9}]:
		var d := {"v": 3, "land": 1, "from": 1, "seed": 5, "stage": 4, "picks": ["job:chain"], "pick_stage": [1], "hand": []}
		d.merge(bad, true)
		_put(Save.RUN_PATH, "[run]\n\ndata=%s\n" % var_to_str(d))
		s = _again()
		_yes("save", "a run with %s is not offered" % str(bad), not s.has_run())
		s.free()


# --- the start at 13 ------------------------------------------------------------------------------------------------

func _from13() -> void:
	var dealt := range(1, Land.SKIP + 1).filter(func(st: int) -> bool: return Cfg.round_for(st) != Cfg.Round.NONE)
	var cards := dealt.size()
	var screens := dealt.filter(func(st: int) -> bool: return Cfg.round_for(st) != Cfg.Round.JOB).size()      # (the job was chosen before the run: its round is a card without a screen)
	_title()
	G.ui.start_game(Land.SKIP, 1)
	_yes("from13", "not in a land that is not finished: it starts at 1", _d.from_stage == 1)
	Save.lands[0].done = true
	for job in JobDB.playable():
		var id := "from13/%s" % job
		_title()
		_no_runs()
		_d.start_job = job
		G.ui.start_game(Land.SKIP, 1)
		var fought := false
		var t := G.rt
		while _d.phase != Director.Phase.FIGHT and G.rt - t < 25.0:
			if _d.stage < Land.SKIP and (not _w.enemies.is_empty() or _d.phase == Director.Phase.INTRO):
				fought = true
			await get_tree().process_frame
		_yes(id, "the first fight is stage 13's (%d)" % _d.stage, _d.phase == Director.Phase.FIGHT and _d.stage == Land.SKIP)
		var at := _d.picks.map(func(r: Dictionary) -> int: return int(r.get("stage", 0)))
		_yes(id, "with a card from every screen before it (%s)" % str(at), at == dealt)
		_yes(id, "nobody to fight before it", not fought)
		_yes(id, "awakened, a job (%s) and all his health" % _p.job.id, _p.job.id == job and _p.awakened and _p.hp == _p.max_hp)
		_yes(id, "the clock of the run begins with the fight (%.1f s), the reroll is there" % _d.run_time, _d.run_time < 6.0 and _d.rerolls_left == Cfg.REROLLS_PER_RUN)
		_yes(id, "nothing counted for the stages he skipped", Save.job_reached(1, job) == 0)
	# left and picked up between two cards, and at the first fight
	_title()
	_no_runs()
	G.args["autopick"] = "9999"
	G.ui.start_game(Land.SKIP, 1)
	for k in screens:
		await _phase(Director.Phase.AUGMENT)
		_yes("from13", "screen %d: he has his job already (%s), and its card is the first of %d" % [k + 1, _p.job.id, _d.picks.size()], _p.job.id != &"novice" and _d.picks.size() == k + 1 and String(_d.picks[0].id) == "job:%s" % _p.job.id)
		if _p.job != null and _p.job.id != &"novice":
			var before := [_d.stage, _d.picks.size(), _d.rerolls_left, _ids(_d._hand)]
			_yes("from13", "the bar says 13 between the cards too", G.ui.hud == null or String(G.ui.hud.get(&"_stage_text")).ends_with(str(Land.SKIP)))
			for i in 60:                        # the back key: there is no pause button on a card screen, nor on the awakening's page
				await get_tree().process_frame
				if _d.phase == Director.Phase.AUGMENT:
					G.ui.on_back()
			_yes("from13", "the back key leaves card screen %d for the home screen" % (k + 1), _d.phase == Director.Phase.IDLE and G.ui.screen != null and Save.has_run())
			var s := _again()
			_yes("from13", "left at screen %d of %d: the run is on the disk" % [k + 1, screens], s.has_run() and int(s.run.from) == Land.SKIP and int(s.run.stage) == before[0])
			Save.run = s.run
			s.free()
			G.ui.resume_game()
			await _phase(Director.Phase.AUGMENT)
			_yes("from13", "... and comes back as it was (%s)" % str(before.slice(0, 3)), [_d.stage, _d.picks.size(), _d.rerolls_left, _ids(_d._hand)] == before and _d.from_stage == Land.SKIP and _d.shown_stage() == Land.SKIP and _w.enemies.is_empty())
		_d._auto_resolve()
		await get_tree().process_frame
	G.args["autopick"] = "0.02"
	await _fight()
	_yes("from13", "after all that the fight is stage 13's, with every card (%d)" % _d.picks.size(), _d.stage == Land.SKIP and _d.picks.size() == cards and _p.awakened)
	G.ui.save_and_quit()
	G.ui.resume_game()
	await _fight()
	_yes("from13", "left in it: back in it, health full", _d.stage == Land.SKIP and _d.from_stage == Land.SKIP and _p.hp == _p.max_hp and not _w.enemies.is_empty())


func _ids(hand: Array) -> Array:
	return hand.map(func(c: Dictionary) -> String: return String(c.get("id", "")))


## The cards about enemies that attack from a distance wait for the first of them; a reroll never takes the last job-only
## cards off the table.
func _cards_of_the_land() -> void:
	var was := [Land.cur, _d.stage, _p.job]
	for n in range(1, Land.last_made() + 1):
		Land.set_cur(n)
		var first := Formations.first_far()
		var there := 0
		for w: Dictionary in Formations.stage(first).waves:
			for u: Dictionary in w.units:
				there += 1 if EnemyDB.DATA[u.kind].get("ranged", false) else 0
		_yes("table/%d" % n, "stage %d has the first one who attacks from a distance" % first, there > 0)
		for c: Dictionary in Perks.CARDS:
			if String(c.get("needs", "")) != "far":
				continue
			_d.stage = first - 1
			var early := Perks.allowed(c, _p)
			_d.stage = first
			_yes("table/%d" % n, "%s is dealt from there on, not before" % c.name, not early and Perks.allowed(c, _p))
	Land.set_cur(int(was[0]))
	_d.stage = int(was[1])
	var deck := _d.deck
	var own: Array = deck._trait_cards(_p)
	var all := own.size()
	_yes("table", "a job has a card of its own for every job-only round of a land (%d)" % all, all >= range(1, Land.STAGES + 1).filter(func(st: int) -> bool: return Cfg.round_for(st) == Cfg.Round.TRAIT).size())
	var stats: Array = [{"kind": "stat", "id": "a"}, {"kind": "stat", "id": "b"}]
	_yes("table", "his last job-only cards stay on the table", not deck.can_reroll(Cfg.Round.TRAIT, 47, _p, own + stats))
	_yes("table", "with others left the hand may be dealt anew", deck.can_reroll(Cfg.Round.TRAIT, 7, _p, own.slice(0, all - 2) + stats))


# --- the gate -------------------------------------------------------------------------------------------------------------

func _gate() -> void:
	Save.note_stage(1, &"chain", 29)
	Save.note_stage(1, &"mage", 33)
	_title()
	_d.start_job = &"ninja"
	_d.start_stage = 29
	_d.start_run()
	await _fight()
	_yes("gate", "stage 29 with the third job: still closed", _d.stage == 29 and not Save.land_open(2))
	_win_round()
	await _phase(Director.Phase.CLEAR)
	_yes("gate", "29 won, he is at 30: land 2 is open", Save.job_reached(1, &"ninja") == 30 and Save.land_open(2))
	await _fight()
	_yes("gate", "the run goes on", _d.stage == 30 and not _d.won)
	_yes("gate", "stage 30 has a leader", _d.champ_ref != null and is_instance_valid(_d.champ_ref))
	G.cheat_invincible = false
	_p.hp = 0.0
	_p._die()
	await _phase(Director.Phase.DEAD)
	var t := G.rt
	while G.rt - t < 4.0:
		await get_tree().process_frame
		if G.ui.screen != null and G.ui.screen.get("_b_up") != null and G.ui.screen.t > 0.6:
			G.ui.screen.pressed_button(&"end")       # (부활? he does not want to)
	_yes("gate", "he falls: the result knows that a land was opened", int(G.last_result.get("land", 0)) == 1 and int((G.last_result.began as Dictionary).gate) == 2 and Save.gate_jobs(1).size() == 3 and not G.last_result.won)
	_yes("gate", "and land 2 stays open", Save.land_open(2) and not Save.has_run())
	_yes("gate", "the page says so (%s)" % G.ui.screen.get("_news"), String(G.ui.screen.get("_news")) == "랜드 2 열림")


# --- the end of a land -----------------------------------------------------------------------------------------------------------

func _end() -> void:
	for n in range(1, Land.last_made() + 1):
		var id := "end/%d" % n
		Land.set_cur(n)
		_title()
		_d.start_job = &"knight"
		_d.start_stage = Land.STAGES
		_d.start_run()
		await _fight()
		_d.save_on_leave()                  # (a run begun in the middle by the test tools has stored nothing yet)
		_yes(id, "the last stage, a run is stored", _d.stage == Land.STAGES and Save.has_run() and int(Save.run.land) == n)
		_yes(id, "they are as clever as this land makes them", is_equal_approx(_w.heat, Land.heat_at(Land.STAGES, n)))
		var plain: Enemy = null
		for e: Enemy in _w.enemies:
			if not e.dead and not e.is_elite and not e.is_champ and (plain == null or e.max_hp < plain.max_hp):
				plain = e
		var row: Dictionary = EnemyDB.DATA[plain.kind]
		_yes(id, "... and as strong (%s: health %.1f, damage %.2f)" % [plain.kind, plain.max_hp, plain.dmg], absf(plain.max_hp - float(row.hp) * Land.hp_at(Land.STAGES, n) * Tune.hp) < 0.6
			and absf(plain.dmg - float(row.dmg) * Land.dmg_at(Land.STAGES, n) * Tune.dmg) < 0.05)
		_win_round()
		await _phase(Director.Phase.CLEAR)
		_yes(id, "won: the land is finished at once, also if the app is closed now", Save.land_done(n) and _d.won and not Save.has_run())
		_d.save_on_leave()
		_yes(id, "leaving now stores no stage 51", not Save.has_run())
		await _phase(Director.Phase.DEAD)
		await get_tree().process_frame
		var r := G.last_result
		_yes(id, "the page says won, stage 50, and that it is the first time", bool(r.won) and int(r.stage) == Land.STAGES and int(r.land) == n and not bool((r.began as Dictionary).done) and not bool(r.late))
		_yes(id, "it is on the screen, the hero stands", G.ui.screen != null and not _p.dead)
		_yes(id, "what it was worth (%s)" % G.ui.screen.get("_news"), String(G.ui.screen.get("_news")) == ("랜드 1 완료 · 스테이지 13부터 시작 · 랜드 2까지 직업 1 / 3" if n == 1 else "랜드 2 완료 · 스테이지 13부터 시작"))
		G.ui.restart()
		await _fight()
		_yes(id, "again: the same land", Land.cur == n and _d.from_stage == 1 and not _d.won)
	await _won_is_won()
	Save.land = 1
	_title()
	_d.start_job = &"mage"
	G.ui.start_game(Land.SKIP, 2)
	await _fight()
	_yes("end", "land 2 from 13", Land.cur == 2 and _d.stage == Land.SKIP)
	G.ui.restart()
	await _fight()
	_yes("end", "again: from 13 again, whatever the home screen shows", Land.cur == 2 and _d.stage == Land.SKIP and _d.from_stage == Land.SKIP)


## Once the last enemy is down nothing he left behind may take the win back: he blows up beside the hero, his shockwave is on its way, a
## warning is about to go off, and the hero has 1 health.
func _won_is_won() -> void:
	for n: int in [4, Land.STAGES]:
		var id := "end/won%d" % n
		Land.set_cur(1)
		_title()
		_d.start_job = &"archer"             # (not the knight: his shield would catch the blow)
		_d.start_stage = n
		_d.start_run()
		await _fight()
		G.cheat_invincible = false
		_p.hp = 1.0
		_p.shield = 0.0
		_p.invuln_until = 0.0
		var last: Enemy = null
		for e: Enemy in _w.enemies:
			if not e.dead:
				last = e
		_win_round_but(last)
		last.affix = &"volatile"
		last.position = _p.position + Vector2(0.0, -50.0)
		_w.hazard_circle(_p.position, 120.0, 0.36, 50.0)      # (both before he leaps home: in the air he cannot be hit anyway)
		_w.hazard_ring(_p.position + Vector2(0.0, -150.0), 420.0, 600.0, 50.0)
		_w.hazard_pool(_p.position, 90.0, 20.0, 50.0)
		last.die(null)
		await _phase(Director.Phase.CLEAR)
		var t := G.rt
		if n < Land.STAGES:
			while _d.stage == n and not _p.dead and G.rt - t < 20.0:
				await get_tree().process_frame
			await _fight()
			_yes(id, "the next stage opens on the same hero", _d.stage == n + 1 and not _p.dead and _p.hp >= 1.0)
		else:
			await _phase(Director.Phase.DEAD)
			await get_tree().process_frame
			var page: Object = G.ui.screen
			t = G.rt
			while G.rt - t < Director.RESULT_AT + 1.2:
				await get_tree().process_frame
			_yes(id, "the hero stands, and the page is opened once", _d.won and not _p.dead and page != null and G.ui.screen == page)
		G.cheat_invincible = true


func _win_round_but(one: Enemy) -> void:
	_d.wave = _d.waves
	for i in 3:
		for e: Enemy in _w.enemies.duplicate():
			if e != one and not e.dead:
				e.affix = &""
				e.die(null)
