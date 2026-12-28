extends Node
## Autoload "G": shared references, clocks, RNG streams, fonts, command-line options.

var world: World
var player: Player
var fx: Fx
var dir: Director
var ui: Node = null               # src/ui/ui.gd (null in pure headless logic tests)

var t: float = 0.0                # world clock (seconds; frozen by hitstop / pause, scaled by slow-mo)
var rt: float = 0.0               # real seconds since boot
var dt: float = 0.0               # world dt of the current frame
var frame: int = 0
var ticks: int = 0                  # steps the fight has taken: a paused or frozen frame is none (what a body counts its own steps by)

var rng := RandomNumberGenerator.new()      # combat rolls (crit, drops)
var rng_fx := RandomNumberGenerator.new()   # cosmetic only — never use for gameplay
var seed_base: int = 12345

var font_title: Font                   # the brush: big words and numbers
var font_text: Font                    # the pen: everything that is read
var font_head: Font                    # the pen pressed harder: small headings and small numbers

# options (user args after "--")
var args: Dictionary = {}
var bot: bool = false             # autopilot plays the game
var bot_ui: bool = false          # --botui: the bot fights but augment / awakening screens are shown
var ui_rounds: bool = true        # false = the Director resolves augment rounds itself (plain --bot)
var fast: int = 1                 # world steps per frame (headless soak tests)
var fixed_dt: float = 0.0         # > 0: every step uses this dt (deterministic tests)
var dev: bool = false             # dev tools in the pause menu
var cheat_invincible: bool = false
var last_result: Dictionary = {}
var _bot_over: Callable = Callable()
var bot_node: Node = null       # src/test/bot.gd when --bot is on


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var s := a.trim_prefix("--")
		var eq := s.find("=")
		if eq >= 0:
			args[s.substr(0, eq)] = s.substr(eq + 1)
		else:
			args[s] = "1"
	bot = args.has("bot")
	bot_ui = args.has("botui")
	ui_rounds = not bot or bot_ui
	dev = args.has("dev") or OS.is_debug_build()
	fast = maxi(1, int(args.get("fast", "1")))
	if args.has("fixed"):
		fixed_dt = 1.0 / 60.0
	if args.has("seed"):
		seed_base = int(args["seed"])
	else:
		new_seed()
	rng.seed = seed_base + 7
	rng_fx.seed = seed_base + 99
	font_title = _font("res://assets/fonts/Hand-Title.ttf")
	font_text = _font("res://assets/fonts/Hand-Text.ttf")
	var pressed := FontVariation.new()
	pressed.base_font = font_text
	pressed.variation_embolden = 0.55
	font_head = pressed


## A new run rolls its own seed (cards, formations, crits). With --seed=N every run is N: tests repeat.
func new_seed() -> void:
	if args.has("seed"):
		return
	var r := RandomNumberGenerator.new()
	r.randomize()
	seed_base = int(r.randi() % 1000000007)


func _font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var f := load(path) as Font
		if f != null:
			return f
	return ThemeDB.fallback_font


## 0 none | 1 light | 2 medium | 3 heavy
func haptic(level: int) -> void:
	if level <= 0 or not Save.haptic or bot:
		return
	var ms := 10 if level == 1 else (18 if level == 2 else 28)
	Input.vibrate_handheld(ms)


func on_bot_over(fn: Callable) -> void:
	_bot_over = fn


func bot_run_over(res: Dictionary) -> void:
	if _bot_over.is_valid():
		_bot_over.call(res)
