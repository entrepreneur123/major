extends Node
## Dev tool: one picture of every screen of the game, in one short run (the lettering, the panels, what runs out of its room).
##   RES=1080x2400 run.sh 300 --gfx -- --nosave --fixed --play --bot --botui --invincible --stage=12 --job=knight --seed=3 --tool=screens --sc-dir=DIR
##   --sc-only=LIST    title,title2,title2_shut,title3,settings,terms,crown,skins,foes,foe,jobs,job,cards,card,face,fight,clear,hand,hand_page,pause,page,awaken,result,result_end,
##                     p_jobs,p_job,p_quests,p_quests1,p_quests2,p_shop,p_chars,p_gems,p_season,p_rank,p_account,p_slots
##   --sc-foe=KIND --sc-job=ID    whose page of the codex (default brute, knight)

var _dir := ""
var _only: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dir = String(G.args.get("sc-dir", "user://screens"))
	_only = String(G.args.get("sc-only", "")).split(",", false)
	DirAccess.make_dir_recursive_absolute(_dir)
	RenderingServer.render_loop_enabled = false
	_main.call_deferred()


func _wait(sec: float) -> void:
	var to := G.rt + sec
	while G.rt < to:
		await get_tree().process_frame


func _phase(ph: int) -> void:
	while G.dir == null or G.dir.phase != ph:
		await get_tree().process_frame


func _want(what: String) -> bool:
	return _only.is_empty() or what in _only


## Lets a few frames be drawn (books of drawings load as they are missed) and saves the last.
func _pic(what: String, frames: int = 10) -> void:
	if not _want(what):
		return
	RenderingServer.render_loop_enabled = true
	for i in frames:
		var s: UiScreen = G.ui.screen
		while s != null:
			s.queue_redraw()
			s = s.over
		await get_tree().process_frame
	G.world.queue_redraw()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])
	RenderingServer.render_loop_enabled = false
	print("PIC %s rt=%.2f" % [what, G.rt])


func _fell() -> void:
	for e in G.world.enemies.duplicate():
		if not e.dead:
			G.world.hit_one(e, Hit.make(&"basic", 400.0, &"heavy"))


func _codex(tab: int, list: String, page: String, at: int) -> void:
	if not (_want(list) or _want(page)):
		return
	G.ui.open_codex(tab)
	await _wait(1.0)
	await _pic(list, 24)
	if at >= 0:
		G.ui.screen.call("_open_page", at)
		await _wait(0.5)
		await _pic(page, 16)
	G.ui.close_screen()


func _main() -> void:
	# ---- the fight, from the faces to the cards
	await _phase(Director.Phase.INTRO)
	await _wait(0.5)
	await _pic("face")
	await _phase(Director.Phase.FIGHT)
	await _wait(2.5)
	await _pic("fight")
	var tried := 0
	while G.dir.phase == Director.Phase.FIGHT and tried < 200:
		tried += 1
		_fell()
		await _wait(0.1)
	G.args["autopick"] = "600"
	if G.dir.phase == Director.Phase.CLEAR:
		await _wait(0.5)
		await _pic("clear")
	while G.dir.phase == Director.Phase.CLEAR or G.dir.phase == Director.Phase.INTRO:
		await get_tree().process_frame
	while G.dir.phase != Director.Phase.AUGMENT:
		_fell()
		await _wait(0.1)
	await _wait(0.8)
	await _pic("hand")
	if _want("hand_page"):
		G.ui.screen.pressed_button(&"tally")
		await _wait(0.6)
		await _pic("hand_page")
		if G.ui.screen.over != null:
			G.ui.screen.over.back()
	G.dir.set("_auto_at", G.rt)
	await _phase(Director.Phase.FIGHT)
	await _wait(1.0)
	if _want("page"):
		TallyPage.open(G.ui, null, true)
		await _wait(0.7)
		await _pic("page")
		G.ui.screen.back()
		await _wait(0.4)
	if _want("pause"):
		G.ui.open_pause()
		await _wait(0.6)
		await _pic("pause")
		G.ui.resume()
		await _wait(0.4)
	if _want("awaken"):
		G.world.paused = true
		G.ui.open_awaken(G.player.job, func() -> void: pass)
		await _wait(1.6)
		await _pic("awaken")
		G.ui.close_screen()
		G.world.paused = false
	if _want("result") or _want("result_end"):
		G.cheat_invincible = false
		G.player.hp = 0.0
		G.dir.on_player_dead()
		while G.ui.screen == null:
			await get_tree().process_frame
		await _wait(1.4)
		await _pic("result")
		var r: UiScreen = G.ui.screen
		if r.has_method(&"to_end"):
			r.call(&"to_end")
			await _wait(0.5)
			await _pic("result_end")
	# ---- the home screen and what opens from it
	G.ui.go_title()
	await _wait(1.0)
	await _pic("title")
	for land: Array in [["title2", 2, true], ["title2_shut", 2, false], ["title3", 3, true]]:      # (the lands' places: Arena; every state of the page: arena_check)
		if _want(land[0]):
			Save.lands[0].jobs = {"knight": Land.GATE, "archer": Land.GATE, "mage": Land.GATE} if land[2] else {"knight": Land.GATE}
			G.ui.go_title()
			G.ui.screen.pressed_button(StringName("land%d" % land[1]))
			await _wait(1.0)
			await _pic(land[0])
	if _want("settings") or _want("terms"):
		G.ui.screen.call(&"_enter", &"settings")
		await _wait(0.4)
		await _pic("settings")
		G.ui.screen.pressed_button(&"terms")
		await _wait(0.4)
		await _pic("terms")
		G.ui.screen.over.back()
		G.ui.screen.back()
	var kinds := EnemyDB.DATA.keys()
	for k: StringName in kinds:
		Save.meet_enemy(k)
	for id in JobDB.playable():
		Save.play_job(id)
	G.ui.open_codex(1)
	var foe: int = (G.ui.screen.get("_kinds") as Array).find(StringName(String(G.args.get("sc-foe", "brute"))))
	G.ui.close_screen()
	if _want("crown"):
		G.ui.open_codex(1)
		G.ui.screen.call(&"_step", -1)
		await _wait(1.0)
		await _pic("crown", 24)
		G.ui.close_screen()
	await _codex(1, "foes", "foe", foe)
	await _codex(0, "jobs", "job", JobDB.by_grade().find(StringName(String(G.args.get("sc-job", "knight")))))      # (the order of its list)
	await _codex(2, "cards", "card", 0)
	# (the pages of the account: whose they are is what the save says; --nosave = a new player's)
	for p: Array in [["p_jobs", &"jobs", {}], ["p_job", &"jobs", {"id": StringName(String(G.args.get("sc-job", "medic")))}], ["p_quests", &"quests", {}], ["p_quests1", &"quests", {"tab": 1}],
			["p_quests2", &"quests", {"tab": 2}], ["p_shop", &"shop", {}], ["p_chars", &"shop", {"tab": &"chars"}], ["p_gems", &"shop", {"tab": &"gems"}], ["p_season", &"season", {}],
			["p_rank", &"rank", {}], ["p_account", &"account", {}], ["p_slots", &"slots", {}]]:
		if _want(p[0]):
			G.ui.open_page(p[1], p[2])
			await _wait(0.9)
			await _pic(p[0], 24)
			G.ui.close_screen()
	if _want("skins"):
		G.ui.open_skins()
		await _wait(1.0)
		await _pic("skins", 20)
	print("SC_DONE")
	get_tree().quit()
