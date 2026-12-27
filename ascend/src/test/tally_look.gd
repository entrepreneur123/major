extends Node
## Dev tool: pictures of the damage report where the player meets it, in one short run.
##   RES=720x1280 run.sh 120 --gfx -- --nosave --fixed --play --bot --botui --invincible --stage=8 --job=knight --seed=3 --tool=tally_look --tl-dir=DIR
##   --tl-fight=SEC    how long the bot fights before the round's last enemies are felled (default 4)
##   --tl-rounds=N     how many rounds (default 2)
##   --tl-only=LIST    strip,cards,page,pause,result (default all)

var _dir := ""
var _only: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dir = String(G.args.get("tl-dir", "user://tally"))
	_only = String(G.args.get("tl-only", "strip,cards,page,pause,result")).split(",", false)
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


## Lets a few frames be drawn (books of drawings load as they are missed) and saves the last.
func _pic(what: String, frames: int = 8) -> void:
	RenderingServer.render_loop_enabled = true
	for i in frames:
		if G.ui.screen != null:
			G.ui.screen.queue_redraw()
			if G.ui.screen.over != null:
				G.ui.screen.over.queue_redraw()
		await get_tree().process_frame
	G.world.queue_redraw()                # (a screen that stands still is not drawn: shots.gd)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])
	RenderingServer.render_loop_enabled = false
	print("PIC %s rt=%.2f" % [what, G.rt])


func _fell() -> void:
	for e in G.world.enemies.duplicate():
		if not e.dead:
			G.world.hit_one(e, Hit.make(&"basic", 400.0, &"heavy"))


## The four pictures the report has of its own for each job: --tl-only=tiles
class Tiles extends Control:
	var from := 0

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 720, 1280), Color.WHITE)
		for i in 6:
			var job := JobDB.proto(JobDB.PLAYABLE[from + i])
			var y := 20.0 + 205.0 * i
			for k in 2:
				var a := Rect2(20.0 + 90.0 * k, y, 64.0 if k == 0 else 54.0, 64.0 if k == 0 else 54.0)
				var it := StatSheet.Item.new()
				StatSheet.draw_tile(self, a, it)
				TallyRows.strike(self, a, job.id, false)
			var big := Rect2(210.0, y, 180.0, 180.0)
			StatSheet.draw_tile(self, big, StatSheet.Item.new())
			TallyRows.strike(self, big, job.id, false)
			var own := StatSheet.Item.new()
			own.art = TallyRows.own_art(job)
			own.accent = CardArt.accent_of(job.id)
			StatSheet.draw_tile(self, Rect2(410.0, y, 64.0, 64.0), own)
			UiKit.text(self, 410.0, y + 70.0, TallyRows.own_name(job), 22, Pal.DARK, false)
			var j := 0
			for id: StringName in [&"stat:aspd", &"stat:atk"]:
				var o := StatSheet.Item.new()
				o.art = id
				StatSheet.draw_tile(self, Rect2(560.0 + 74.0 * j, y, 64.0, 64.0), o)
				j += 1


func _tiles() -> void:
	var c := Tiles.new()
	c.material = Ink.mat()
	G.ui.add_child(c)
	for n in 3:
		c.from = n * 6
		c.queue_redraw()
		for k in 3:
			c.queue_redraw()
			await _pic("tiles_%d" % n, 10)
	print("TL_DONE")
	get_tree().quit()


func _main() -> void:
	if "tiles" in _only:
		await _phase(Director.Phase.FIGHT)
		await _tiles()
		return
	for r in int(G.args.get("tl-rounds", "2")):
		await _phase(Director.Phase.FIGHT)
		var to := G.rt + float(G.args.get("tl-fight", "4"))
		while G.rt < to and G.dir.phase == Director.Phase.FIGHT:
			await get_tree().process_frame
		if "cards" in _only:
			G.args["autopick"] = "600"
		while G.dir.phase == Director.Phase.FIGHT:
			_fell()
			await _wait(0.2)
		var n := G.dir.stage
		if "strip" in _only and G.dir.phase == Director.Phase.CLEAR:
			await _wait(0.45)
			await _pic("clear_%d" % n)
			while G.dir.phase == Director.Phase.CLEAR:
				await get_tree().process_frame
			if G.dir.phase == Director.Phase.INTRO:
				await _wait(0.35)
				await _pic("face_%d_a" % n)
				await _wait(0.4)
				await _pic("face_%d_b" % n)
		while G.dir.phase == Director.Phase.CLEAR:
			await get_tree().process_frame
		if G.dir.phase == Director.Phase.AUGMENT and "cards" in _only and G.ui.screen != null:
			await _wait(0.3)
			await _pic("cards_%d" % n, 4)
			G.ui.screen.pressed_button(&"tally")
			await _wait(0.6)
			await _pic("cards_%d_page" % n)
			if G.ui.screen != null and G.ui.screen.over != null:
				G.ui.screen.over.back()
			G.dir.set("_auto_at", G.rt)
	await _phase(Director.Phase.FIGHT)
	await _wait(1.0)
	if "page" in _only:
		TallyPage.open(G.ui)
		await _wait(0.7)
		await _pic("page_round")
		G.ui.screen.pressed_button(&"run")
		await _wait(0.7)
		await _pic("page_run")
		var page: TallyPage = G.ui.screen
		if page._sheet.x_max > 0.0:
			page.touch(0, page._list.get_center(), true)
			for i in 30:
				page.drag(0, page._list.get_center() - Vector2(0.0, 30.0 * float(i)))
				await get_tree().process_frame
			page.touch(0, Vector2.ZERO, false)
			await _wait(0.5)
			await _pic("page_run_end")
		page._sheet.to_top()
		for i in page._rows.size():
			if page._rows[i].owned:
				page._tap_row(i)
				break
		await _wait(0.4)
		await _pic("page_card")
		if page.over != null:
			page.over.back()
		page.back()
		await _wait(0.5)
	if "pause" in _only:
		G.ui.open_pause()
		await _wait(0.6)
		await _pic("pause")
		G.ui.resume()
		await _wait(0.5)
	if "result" in _only:
		G.cheat_invincible = false
		G.player.hp = 0.0
		G.dir.on_player_dead()
		while G.ui.screen == null:
			await get_tree().process_frame
		await _wait(1.2)
		await _pic("result")
		G.ui.screen.tapped(G.ui.screen._dealt_at.get_center())
		await _wait(0.6)
		await _pic("result_page")
	print("TL_DONE")
	get_tree().quit()
