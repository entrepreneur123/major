extends Node
## Dev tool: a picture of every page of the shop, the season, the revive question, the result and the two test sheets, in all their states.
##   RES=720x1280 run.sh 200 --gfx -- --nosave --fixed --acct=rich --tool=store_look --sl-dir=DIR [--sl-only=art,shop,…] [--inset=60,40]
## The states are the names in _main. Prints PIC <name> for each, SL_DONE at the end.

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


func _main() -> void:
	while G.ui == null or G.world == null:
		await get_tree().process_frame
	await _wait(0.3)
	if _want("art"):
		G.ui.show_screen(Sheet.new())
		await _wait(0.3)
		await _pic("art")
		G.ui.close_screen()
	print("SL_DONE")
	get_tree().quit()
