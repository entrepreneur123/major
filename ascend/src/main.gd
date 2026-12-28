extends Node
## Entry point: builds the world and the UI, wires app lifecycle (back button, focus loss) and
## the command-line test tools.
##
## User args (after "--"):
##   --bot                 autopilot plays (also auto-picks augments)
##   --play                skip the title screen
##   --stage=N --job=id    start at stage N (earlier rounds are auto-picked; job = ninja | pirate)
##   --seed=N              fixed RNG seed
##   --land=N              play in land N, whether it is open or not (default: the land chosen on the home screen)
##   --from=13             start the way a finished land may be started: the cards first, then this stage
##   --resume              pick the saved run up (Save.run) instead of starting a new one
##   --savetest            let a --bot run read and write the save files (resume tests)
##   --nosave              never write a save file
##   --fast=N --fixed      N world steps per frame at a fixed 1/60 dt (headless soak tests)
##   --invincible          the player takes no damage
##   --grant=ID,ID         give cards at run start (prism:<id>, stat:<id>:<tier 0-2>, legacy:<job>:<id>)
##   --shots=DIR --shot-at=1.5,4,9   save PNG screenshots at those real times (seconds), then quit
##   --quit-after=SEC      quit after SEC real seconds
##   --stop-stage=N        (bot) quit once stage N is cleared
##   --tool=name[,name]    add dev tools: res://src/test/<name>.gd (each a Node script)

var world: World
var ui: Node = null


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	RenderingServer.set_default_clear_color(Pal.LIGHT)
	var skip_title: bool = G.bot or G.args.has("play") or G.args.has("stage") or G.args.has("job")
	if not skip_title:
		Arena.ahead(Save.land)
	world = World.new()
	world.name = "World"
	add_child(world)
	var d := world.director
	d.start_stage = maxi(1, int(G.args.get("stage", "1")))
	d.start_job = StringName(G.args.get("job", ""))
	# the land of the next run: the one chosen on the home screen (tests: --land=N)
	Land.set_cur(int(G.args.get("land", str(Save.land))))
	Formations.table()                  # (its book, while the start picture is still up; a saved run's: Ui.open_title)
	G.cheat_invincible = G.args.has("invincible")
	if not G.args.has("noui") and ResourceLoader.exists("res://src/ui/ui.gd"):
		var scr: GDScript = load("res://src/ui/ui.gd")
		ui = scr.new()
		ui.name = "UI"
		add_child(ui)
		G.ui = ui
	if G.bot:
		_add_tool("res://src/test/bot.gd")
	if G.args.has("tap") or G.args.has("drag"):
		_add_tool("res://src/test/uidrive.gd")
	# --tool=name[,name]: load res://src/test/<name>.gd (sheets, probes and other dev tools).
	for t: String in String(G.args.get("tool", "")).split(",", false):
		_add_tool("res://src/test/%s.gd" % t)
	if G.args.has("shots") or G.args.has("quit-after") or G.args.has("rec"):
		_add_tool("res://src/test/shots.gd")
	d.hand_in()
	if G.args.has("resume") and world.director.resume_run():
		world.player.input_locked = false
	elif skip_title or ui == null or not ui.has_method("open_title"):
		start_run(int(G.args.get("from", "1")))
	else:
		world.player.input_locked = true
		ui.open_title()


func _add_tool(path: String) -> void:
	if ResourceLoader.exists(path):
		var scr: GDScript = load(path)
		var n: Node = scr.new()
		add_child(n)


func start_run(from: int = 1) -> void:
	world.player.input_locked = false
	world.director.start_run(from)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			if world != null and world.director != null:
				world.director.save_on_leave()
			Save.write()
			get_tree().quit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if ui != null and ui.has_method("on_back"):
				ui.on_back()
			else:
				get_tree().quit()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			if ui != null and ui.has_method("on_focus_gained"):
				ui.on_focus_gained()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			Pad.reset()
			# the app may never come back from the background: keep the run and the records
			if world != null and world.director != null:
				world.director.save_on_leave()
			Save.flush()
			if ui != null and ui.has_method("on_focus_lost") and not G.bot:
				ui.on_focus_lost()
