extends Node
## Dev tool (--tool=ui_probe): prints one line whenever the UI's state changes, so a headless run
## driven by --tap can be checked without screenshots:
##   UI t=3.07 screen=pause_screen phase=FIGHT paused=true stage=1 hud=true
## `screen` is the open overlay's script name ("-" when none), `phase` the Director's.
## It can also press what a test cannot reach from the command line:
##   --ui-back=T,T,…   Android back / Esc at those real times (Ui.on_back)
##   --ui-blur=T,T,…   the app loses focus (Ui.on_focus_lost)
##   --ui-hand=N       at 0.6 s open an augment round of N cards (real cards from the deck: legacies,
##                     then stats, then prisms) to check the list with a hand of any size
##   --ui-boss=NAME    at 1.5 s spawn a tough grunt flagged as a boss called NAME (the boss row of the
##                     HUD, in a build whose boss scripts are missing)

var _last: String = ""
var _back: Array[float] = []
var _blur: Array[float] = []
var _hand_n: int = 0
var _boss: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for v: String in String(G.args.get("ui-back", "")).split(",", false):
		_back.append(float(v))
	for v: String in String(G.args.get("ui-blur", "")).split(",", false):
		_blur.append(float(v))
	_hand_n = int(G.args.get("ui-hand", "0"))
	_boss = String(G.args.get("ui-boss", ""))


func _process(_delta: float) -> void:
	var ui: Ui = G.ui as Ui
	if ui == null or G.dir == null or G.world == null:
		return
	while not _back.is_empty() and G.rt >= _back[0]:
		_back.pop_front()
		print("UI t=%.2f back" % G.rt)
		ui.on_back()
	while not _blur.is_empty() and G.rt >= _blur[0]:
		_blur.pop_front()
		print("UI t=%.2f focus lost" % G.rt)
		ui.on_focus_lost()
	if _hand_n > 0 and G.rt >= 0.6 and G.player.job != null:
		_open_hand(ui, _hand_n)
		_hand_n = 0
	if _boss != "" and G.rt >= 1.5 and ui.playing():
		var e: Enemy = G.world.spawn_enemy(&"grunt", Vector2(0.0, -260.0), {"hp": 320.0})
		if e != null:
			e.is_boss = true
			e.title = _boss
		_boss = ""
	var scr := "-"
	if ui.screen != null:
		var src: Script = ui.screen.get_script()
		scr = src.resource_path.get_file().get_basename()
	var hud_on: bool = ui.hud != null and ui.hud.visible
	var line := "screen=%s phase=%s paused=%s stage=%d hud=%s" % [
		scr, Director.Phase.keys()[G.dir.phase], G.world.paused, G.dir.stage, hud_on]
	if line != _last:
		_last = line
		print("UI t=%.2f %s" % [G.rt, line])


func _open_hand(ui: Ui, n: int) -> void:
	var pool: Array = []
	for kind: int in [Cfg.Round.SUBJOB, Cfg.Round.STAT, Cfg.Round.PRISM]:
		pool.append_array(G.dir.deck.hand(kind, 10, G.player))
	var open: Array = []
	for c: Dictionary in pool:
		if not c.get("locked", false):
			open.append(c)
	var cards: Array = []
	for i in n:
		cards.append(open[i % open.size()])
	G.world.paused = true
	ui.open_augment({"title": "부 직업", "cards": cards, "rerolls_left": 1, "can_reroll": true,
		"on_reroll": func() -> Array: return cards},
		func(_card: Dictionary) -> void: G.world.paused = false)
