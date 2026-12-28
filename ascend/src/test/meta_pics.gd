extends Node
## Dev tool: pictures of the account's pages in every state they have (jobs_page, quests_page, slots_page).
##   RES=720x1600 run.sh 200 --gfx -- --play --nosave --fixed --tool=meta_pics --mp-dir=DIR [--mp-only=jobs,job_quest,...] [--inset=60,40]
##   --mp-only=LIST   jobs jobs_end job_his job_on job_quest job_poor job_won job_party job_buy job_shop
##                    moves (every job in the middle of each blow and of his skill)
##                    quests_new quests_day quests_paid quests_got quests_week quests_jobs quests_feats
##                    slots_one slots_full slots_pick slots_ask slots_drop slots_empty

var _dir := ""
var _only: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dir = String(G.args.get("mp-dir", "user://pics"))
	_only = String(G.args.get("mp-only", "")).split(",", false)
	DirAccess.make_dir_recursive_absolute(_dir)
	RenderingServer.render_loop_enabled = false
	_main.call_deferred()


func _want(what: String) -> bool:
	return _only.is_empty() or what in _only


func _wait(sec: float) -> void:
	var to := G.rt + sec
	while G.rt < to:
		await get_tree().process_frame


func _pic(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:                          # (books of drawings load as they are missed)
		var s: UiScreen = G.ui.screen
		while s != null:
			s.queue_redraw()
			s = s.over
		await get_tree().process_frame
	G.world.queue_redraw()                # (a page that stands still is not drawn again by itself)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])
	RenderingServer.render_loop_enabled = false
	print("PIC ", what)


## An account that has played for some days.
func _some(coins: int = 1760, gems: int = 85) -> void:
	Acct.d = Acct._clean({})
	Acct.give(Acct.COIN, coins)
	Acct.give(Acct.GEM, gems)
	for pair: Array in [["stage", 143], ["kill", 1260], ["boss", 23], ["clean", 7], ["fast", 11], ["low", 1], ["prism", 9], ["run", 14]]:
		Acct.add_stat(pair[0], pair[1])
	Acct.raise_best("reach1", 24)
	Acct.d.chars["pirate"] = 1
	Acct.d.job = "boxer"
	Save.lands[0].jobs = {"boxer": 24, "knight": 13, "pirate": 7}


func _jobs(what: String, id: String, then: Callable = Callable()) -> void:
	if not _want(what):
		return
	G.ui.open_page(&"jobs", {"id": id} if id != "" else {})
	await _wait(0.4 if id != "" else 1.6)
	if then.is_valid():
		then.call()
		await _wait(0.25)
	await _pic(what)


func _main() -> void:
	for i in 30:
		await get_tree().process_frame
	_some()
	await _jobs("jobs", "")
	await _jobs("jobs_end", "", func() -> void: G.ui.screen._list.to_end())
	await _jobs("job_his", "knight")
	await _jobs("job_on", "boxer")
	await _jobs("job_poor", "archer")
	await _jobs("job_shop", "chain")
	await _jobs("job_won", "fisher")
	await _jobs("job_party", "fisher", func() -> void: G.ui.screen._act())
	_some(12480, 1200)
	await _jobs("job_quest", "ninja")
	await _jobs("job_buy", "ninja", func() -> void: G.ui.screen._act())
	await _quests()
	await _slots()
	if "moves" in _only:
		await _moves()
	get_tree().quit()


## Every job in the middle of each of his moves, one strip a job (what reaches out of the picture, a prop that is not in his hand).
func _moves() -> void:
	for id in JobDB.playable():
		G.ui.open_page(&"jobs", {"id": String(id)})
		var pg: UiScreen = G.ui.screen
		await _wait(0.2)
		RenderingServer.render_loop_enabled = true
		var strip: Image = null
		var n: int = pg._moves.size()
		for i in n:
			pg._move = i
			pg._move_t = float(pg._moves[i].rest) + float(pg._moves[i].dur) * 0.4
			for k in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var cut: Image = get_viewport().get_texture().get_image().get_region(Rect2i(pg._stage_r))
			if strip == null:
				strip = Image.create(cut.get_width() * n, cut.get_height(), false, cut.get_format())
			strip.blit_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), Vector2i(cut.get_width() * i, 0))
		RenderingServer.render_loop_enabled = false
		if strip != null:
			strip.save_png("%s/moves_%s.png" % [_dir, id])
		print("PIC moves_%s %d" % [id, n])


func _quest_pic(what: String, tab: int, then: Callable = Callable()) -> void:
	if not _want(what):
		return
	G.ui.open_page(&"quests", {"tab": tab})
	await _wait(1.6 if tab == 2 else 0.4)
	if then.is_valid():
		then.call()
		await _wait(0.22)
	await _pic(what)


func _quests() -> void:
	Acct.d = Acct._clean({})
	await _quest_pic("quests_new", 0)
	_some()
	for q in Quests.daily().slice(0, 2) + Quests.weekly().slice(0, 1):          # two of the day's are done and one of the week's, the rest is on its way
		for pool: Dictionary in Quests.DAILY + Quests.WEEKLY:
			if pool.text == q.text:
				Quests.note(StringName(pool.ev), int(q.of))
	for ev: StringName in [&"stage", &"kill", &"boss", &"clean", &"prism"]:
		Quests.note(ev, 1)
	await _quest_pic("quests_day", 0)
	await _quest_pic("quests_paid", 0, func() -> void: G.ui.screen.pressed_button(&"all"))
	await _quest_pic("quests_got", 0)
	await _quest_pic("quests_week", 1)
	await _quest_pic("quests_jobs", 2)
	await _quest_pic("quests_feats", 3)


static func _a_run(job: String, land: int, stage: int, hp: float, sec: float, ago: int, prisms: Array) -> Dictionary:
	var picks: Array = ["job:" + job]
	for p: String in prisms:
		picks.append("prism:" + p)
	return {"v": Save.RUN_VERSION, "job": job, "land": land, "from": 1, "stage": stage, "hp": hp, "time": sec, "at": Cal.now() - ago, "picks": picks, "pick_stage": range(picks.size()), "hand": [], "rid": job}


func _slots() -> void:
	var ids: Array = []
	for c: Dictionary in Prisms.LIST:
		ids.append(String(c.id))
	Save._runs[1] = _a_run("knight", 1, 14, 0.62, 754.0, 7200, ids.slice(0, 3))
	await _slot_pic("slots_one", {})
	Save._runs[0] = _a_run("fireman", 8, 30, 1.0, 5025.0, 90000, ids.slice(3, 12))
	Save._runs[2] = _a_run("chain", 2, 3, 0.04, 65.0, 86400 * 12, [])
	await _slot_pic("slots_full", {})
	await _slot_pic("slots_pick", {"from": 1, "land": 1})
	await _slot_pic("slots_ask", {"from": 1, "land": 1}, func() -> void: G.ui.screen._tap_place(2))
	await _slot_pic("slots_drop", {}, func() -> void: G.ui.screen.pressed_button(&"del1"))
	for i in Save.SLOTS:
		Save._runs[i] = {}
	await _slot_pic("slots_empty", {})


func _slot_pic(what: String, args: Dictionary, then: Callable = Callable()) -> void:
	if not _want(what):
		return
	G.ui.open_page(&"slots", args)
	await _wait(0.6)
	if then.is_valid():
		then.call()
		await _wait(0.4)
	await _pic(what)
