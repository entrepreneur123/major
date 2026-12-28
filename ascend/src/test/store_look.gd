extends Node
## Dev tool: a picture of every page of the shop, the season, the revive question, the result and the two test sheets, in all their states.
##   RES=720x1280 run.sh 200 --gfx -- --nosave --fixed --acct=rich --tool=store_look --sl-dir=DIR [--sl-only=art,shop,…] [--inset=60,40]
## The states are the names in _main; each group (shop, shopask, shopfull, shopoff, shopsold, about, season, test, revive) can be asked for alone. Prints PIC <name> for each, SL_DONE at the end.

var _dir := ""
var _only: PackedStringArray = []


class Sheet extends UiScreen:
	func _draw() -> void:
		wash()
		var y := 60.0
		for s: float in [24.0, 32.0, 44.0, 64.0, 96.0, 140.0]:
			MetaArt.cur(self, Acct.COIN, Vector2(90.0, y + s * 0.5), s)
			MetaArt.cur(self, Acct.GEM, Vector2(260.0, y + s * 0.5), s)
			MetaArt.cur(self, Acct.GEM, Vector2(400.0, y + s * 0.5), s, 0.45)
			MetaArt.price(self, 500.0, y, Acct.COIN, 12500, int(clampf(s, 22.0, 60.0)))
			y += s + 14.0
		for i in 5:
			MetaArt.pack(self, i, Vector2(80.0 + 135.0 * i, y + 65.0), 124.0)
		y += 150.0
		for i in MetaArt.ICONS.size():
			var at := Vector2(60.0 + 96.0 * float(i % 7), y + 40.0 + 96.0 * float(i / 7))
			MetaArt.icon(self, MetaArt.ICONS[i], at, 80.0)
		y += 200.0
		for i in MetaArt.ICONS.size():
			MetaArt.icon(self, MetaArt.ICONS[i], Vector2(40.0 + 49.0 * float(i), y + 20.0), 40.0)
			MetaArt.icon(self, MetaArt.ICONS[i], Vector2(40.0 + 49.0 * float(i), y + 70.0), 44.0, UiKit.PAPER)
			MetaArt.icon(self, MetaArt.ICONS[i], Vector2(40.0 + 49.0 * float(i), y + 120.0), 44.0, Color(0, 0, 0, 0), 0.4)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dir = String(G.args.get("sl-dir", "user://looks"))
	_only = String(G.args.get("sl-only", "")).split(",", false)
	DirAccess.make_dir_recursive_absolute(_dir)
	RenderingServer.render_loop_enabled = false
	_main.call_deferred()


func _want(what: String) -> bool:
	return _only.is_empty() or what in _only or what.get_slice("_", 0) in _only


func _wait(sec: float) -> void:
	var to := G.rt + sec
	while G.rt < to:
		await get_tree().process_frame


## Lets a few frames be drawn and saves the last.
func _pic(what: String, frames: int = 8) -> void:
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
	print("PIC %s" % what)


## Skins of the shop and of a season as they will be (this build may have none yet): so many of the free ones are said to be for sale.
static func dress_shop(own: bool = false) -> void:
	if Skins.season_skins(1).size() >= 6:
		return
	Skins.row(&"")
	var from: Array[StringName] = [&"shop", &"shop", &"season", &"shop", &"season", &"shop"]
	for i in Skins.LIST.size():
		var r: Dictionary = Skins.LIST[i].duplicate()
		r["from"] = from[i % 6]
		r["season"] = 1
		Skins._row[r.id] = r
		if not own:
			Skins._owned.erase(r.id)


func _page(name: StringName, args: Dictionary, pic: String, down: float = 0.0) -> SheetPage:
	G.ui.open_page(name, args)
	await _wait(0.5)
	var p := G.ui.screen as SheetPage
	if down > 0.0:
		p.sheet._put(clampf(down, 0.0, p.sheet.x_max))
	await _pic(pic)
	return p


func _main() -> void:
	while G.ui == null or G.world == null:
		await get_tree().process_frame
	await _wait(0.3)
	if _want("art"):
		G.ui.show_screen(Sheet.new())
		await _wait(0.3)
		await _pic("art")
	dress_shop()
	if _want("shop"):
		await _page(&"shop", {}, "shop_offers")
		await _page(&"shop", {"tab": &"chars"}, "shop_chars")
		await _page(&"shop", {"tab": &"gems"}, "shop_gems")
		await _page(&"shop", {"tab": &"gems"}, "shop_gems2", 700.0)
		await _page(&"shop", {"tab": &"gems"}, "shop_gems3", 9999.0)
	if _want("shopask"):
		var p := await _page(&"shop", {}, "shopask_offers")
		p.call(&"_skin", Shop.offers()[0])
		await _wait(0.5)
		await _pic("shopask_skin")
		G.ui.screen.over.back()
		p.call(&"_short", Acct.COIN, 1350)
		await _wait(0.5)
		await _pic("shopask_short_coin")
		G.ui.screen.over.back()
		p.call(&"_open", &"chars")
		p.call(&"_char", &"hacker")
		await _wait(0.5)
		await _pic("shopask_job")
		G.ui.screen.over.pressed_button(&"yes")
		await _wait(0.5)
		await _pic("shopask_welcome")
		G.ui.screen.over.pressed_button(&"yes")
		await _wait(0.7)
		await _pic("shopask_chosen")
		p.call(&"_short", Acct.GEM, 560)
		await _wait(0.5)
		await _pic("shopask_short_gem")
		G.ui.screen.over.back()
	if _want("shopfull"):
		# all sorts of things owned: the monthly gems with three days waiting, no ads, everything of the day bought, the gifts taken
		Acct.d.noads = 1
		Iap.grant("moon", "look_moon")
		Acct.d.moon.buys["look_moon"] = Cal.today() - 2
		for id in Shop.offers().slice(0, 2):
			Skins.take(id, false)
		for i in 3:
			Ads.take_gift()
		Acct.give(Acct.COIN, 1234567)
		Acct.give(Acct.GEM, 123456)
		await _page(&"shop", {}, "shopfull_offers", 9999.0)
		await _page(&"shop", {"tab": &"gems"}, "shopfull_gems", 560.0)
		await _page(&"season", {}, "shopfull_season")
	if _want("shopoff"):
		Iap.use(Silent.new())
		Ads.use(Silent.new())
		await _page(&"shop", {}, "shopoff_offers", 9999.0)
		await _page(&"shop", {"tab": &"gems"}, "shopoff_gems")
		await _page(&"season", {}, "shopoff_season", 560.0)
		Iap.use(null)
		Ads.use(null)
	if _want("shopsold"):
		Ads.as_sold = true                 # (the build for the store, without the plugins)
		var p := await _page(&"shop", {}, "shopsold_offers", 9999.0)
		p.call(&"_open", &"chars")
		p.call(&"_short", Acct.GEM, 560)
		await _wait(0.5)
		await _pic("shopsold_short_gem")
		G.ui.screen.over.back()
		await _page(&"season", {}, "shopsold_season")
		await _page(&"season", {}, "shopsold_season2", 700.0)
		Ads.as_sold = false
	if _want("about"):
		Ads.use(Silent.new())              # (with ads and a shop in the build there is most to say)
		Iap.use(Silent.new())
		G.ui.open_title()
		G.ui.screen.pressed_button(&"settings")
		await _wait(0.5)
		await _pic("about_settings")
		AppInfo.open(G.ui, G.ui.screen)
		await _wait(0.4)
		for i in 4:
			await _pic("about_%d" % (i + 1))
			(G.ui.screen.over as AppInfo)._turn(1)
		G.ui.screen.over.back()
		Iap.use(null)
		Ads.use(null)
	if _want("season"):
		await _page(&"season", {}, "season_new")
		Season.gain(Season.LEVEL_XP * 11 + Season.LEVEL_XP / 2)
		Season.claim(1, false)
		await _page(&"season", {}, "season_rows", 700.0)
		Iap.grant("season", "look_season")
		Season.claim(1, true)
		await _page(&"season", {}, "season_paid", 560.0)
		Season.gain(99999)
		Season.claim_all()
		await _page(&"season", {}, "season_end", 9999.0)
	if _want("test"):
		await _page(&"shop", {"tab": &"gems"}, "test_under")
		G.ui.open_test_buy("moon", func(_ok: bool) -> void: pass)
		await _wait(0.5)
		await _pic("test_buy")
		G.ui.screen.over.back()
		G.ui.open_test_ad(Ads.DOUBLE, func(_ok: bool) -> void: pass)
		await _wait(1.6)
		await _pic("test_ad")
		G.ui.screen.over.back()
	if _want("revive") or _want("result"):
		await _fall()
	print("SL_DONE")
	get_tree().quit()


## A shop and ads that never answer: the phone is offline.
class Silent extends RefCounted:
	func ready(_kind: StringName = &"") -> bool:
		return false

	func price(_id: String) -> String:
		return ""

	func look(_now: bool = false) -> void:
		pass

	func has_choice() -> bool:
		return true

	func trying() -> bool:
		return false


## A run at stage 12 that ends: the question, what a broken-off ad leaves of it, what no-ads makes of it, and the result page.
func _fall() -> void:
	Acct.d.noads = 0
	G.args["revive"] = "1"
	G.ui.close_screen()
	G.dir.start_stage = 12
	G.dir.start_job = &"ninja"
	G.dir.start_run()
	G.cheat_invincible = true
	while G.dir.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	await _wait(3.0)
	G.dir.coins = 412
	G.cheat_invincible = false
	while not G.player.dead:                # (a blow as an enemy gives it; again if something of his stood in between)
		G.player.invuln_until = 0.0
		G.world.hurt_player(99999.0, G.player.position + Vector2(20.0, 0.0))
		await get_tree().process_frame
	while G.ui.screen == null:
		await get_tree().process_frame
	await _wait(0.7)
	await _pic("revive")
	var r: UiScreen = G.ui.screen
	r.pressed_button(&"up")
	await _wait(1.0)
	r.over.back()
	await _wait(0.6)
	await _pic("revive_broken")
	r.pressed_button(&"end")
	await _wait(1.4)
	await _pic("result")
	r = G.ui.screen
	r.pressed_button(&"double")
	await _wait(3.4)
	r.over.pressed_button(&"take")
	await _wait(0.8)
	await _pic("result_twice")
	Acct.d.noads = 1
	var res: Dictionary = G.last_result.duplicate(true)
	res["rid"] = "another"
	res["coins"] = 1204567
	G.ui.open_result(res)
	await _wait(1.2)
	await _pic("result_noads")
