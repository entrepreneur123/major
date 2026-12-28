class_name Ui
extends CanvasLayer
## UI root: HUD, touch controls and the overlay screens. Implements the Director's UI contract
## (open_augment, open_awaken, banner, toast, open_result, on_run_start) and the app lifecycle
## hooks main.gd calls (open_title, on_back, on_focus_lost).
##
## Input model: every pointer is a touch. `emulate_touch_from_mouse` turns the mouse into touch
## index 0 on desktop and web, so one code path serves phones, browsers and the editor.
## While an overlay is open it receives every touch; otherwise the pause button, then the touch pad.
##
## Layout facts other UI parts read: `size` (logical canvas), `inset_side / inset_top / inset_bottom`
## (safe area, logical px), `mx / my / bottom` (edge margins including the insets), `ctrl_scale`.
## The UI FLOATS over a full-screen playfield: nothing is reserved for it. The HUD strip (Cfg.HUD_TOP px
## below the top inset) and the buttons' zone (Cfg.ctrl_zone(ctrl_scale) px above the bottom inset) are
## the two soft keep-clear zones; measure() hands the insets and the control size to the World
## (World.set_screen_insets), which lays the playfield out around them (Cfg.FIELD). Resize, rotation
## and a safe area that changes while the game runs are all picked up without a restart.

const HUD := "res://src/ui/hud.gd"
const PAD := "res://src/ui/touch_pad.gd"
const AUGMENT := "res://src/ui/augment_screen.gd"
const AWAKEN := "res://src/ui/awaken_screen.gd"
const TITLE := "res://src/ui/title_screen.gd"
const PAUSE := "res://src/ui/pause_screen.gd"
const RESULT := "res://src/ui/result_screen.gd"
const CODEX := "res://src/ui/codex_screen.gd"
const SKINS := "res://src/ui/skin_screen.gd"
## The pages of the account (open_page): each a UiScreen whose setup(args: Dictionary) is called before it is shown.
const META := {
	&"skins": SKINS,
	&"jobs": "res://src/ui/meta/jobs_page.gd",           # the characters: read about them, unlock, choose. args: {"id"}
	&"quests": "res://src/ui/meta/quests_page.gd",
	&"shop": "res://src/ui/meta/shop_page.gd",           # args: {"tab": &"offers" | &"chars" | &"gems"}
	&"season": "res://src/ui/meta/season_page.gd",
	&"rank": "res://src/ui/meta/rank_page.gd",           # args: {"land"}
	&"account": "res://src/ui/meta/account_page.gd",
	&"slots": "res://src/ui/meta/slots_page.gd",         # the runs that are kept. args: {"from", "land"} = a new run looks for a place
}
const REVIVE := "res://src/ui/meta/revive_screen.gd"
const TEST_AD := "res://src/ui/meta/test_ad.gd"
const TEST_BUY := "res://src/ui/meta/test_buy.gd"

const RESUME_RAMP := 0.45          # leaving the pause menu: the fight eases back in
const PICK_RAMP := 0.0             # after an augment pick: straight back to the fight, at full speed

var size: Vector2 = Vector2(Cfg.VIEW_W, Cfg.VIEW_H)   # logical canvas size
var inset_side: float = 0.0        # safe-area inset used on BOTH sides (thumbs mirror)
var inset_top: float = 0.0
var inset_bottom: float = 0.0
var mx: float = 20.0               # margin from the side edges (includes the inset)
var my: float = 14.0               # margin from the top (includes the status-bar / notch inset)
var bottom: float = 0.0            # margin from the bottom (gesture-bar inset)
var ctrl_scale: float = 1.0        # touch-control size multiplier (settings × tablet factor)

var hud: Control = null             # null until src/ui/hud.gd exists (the game runs without it)
var pad: Control = null             # src/ui/touch_pad.gd (floating stick + skill buttons)
var screen: UiScreen = null
var _page: StringName = &""         # the open one's name, when it is a page of META ...
var _way: Array[Array] = []         # ... and the pages one came through to it, [name, args]: 닫기 and back go there (leave_page)
var tally := TallyStrip.new()        # the round's damage, for the seconds between two fights

var _resume_t: float = -1.0
var _resume_dur: float = RESUME_RAMP
var _pending_banner: Dictionary = {}
var _pending_at: float = -1.0
var _last_rt: float = 0.0
const RUN_LOST := "저장된 게임을 불러오지 못했습니다"
const NO_ROOM := "저장 공간이 부족해 게임을 저장하지 못했습니다"
var _safe_seen := Rect2i()          # the display's safe area at the last measure() (mobile)
var _safe_poll: float = 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = _make(HUD) as Control
	pad = _make(PAD) as Control
	for n: Control in [hud, pad]:
		if n != null:
			n.set("ui", self)
			add_child(n)
	tally.ui = self
	add_child(tally)
	measure()
	get_viewport().size_changed.connect(measure)
	Net.came.connect(_on_cloud)
	CardArt.warm()
	Brush.warm([&"meta", &"home"])       # coins and pictures: on every page (the enemies' book is read by another thread: Director.hero_books)
	Ads.begin(self)                      # the phone's own ads and shop, when it has them


## Instantiate a UI script if it exists (parts of the UI can be absent in tests).
static func _make(path: String) -> Node:
	if not ResourceLoader.exists(path):
		return null
	var scr := load(path) as GDScript
	if scr == null or not scr.can_instantiate():
		push_error("Ui: %s failed to load" % path)
		return null
	return scr.new() as Node


func _open(path: String) -> UiScreen:
	return _make(path) as UiScreen


## Canvas size, safe area and control scale. Runs at start and on every resize / rotation.
func measure() -> void:
	size = G.world.canvas_size() if G.world != null else get_viewport().get_visible_rect().size
	inset_side = 0.0
	inset_top = 0.0
	inset_bottom = 0.0
	if OS.has_feature("mobile"):
		var win := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		_safe_seen = safe
		if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var k := size.x / float(win.x)          # window px → logical px
			var l := maxf(0.0, float(safe.position.x)) * k
			var r := maxf(0.0, float(win.x - safe.end.x)) * k
			inset_side = minf(maxf(l, r), size.x * 0.06)
			inset_top = minf(maxf(0.0, float(safe.position.y)) * k, size.y * 0.07)
			inset_bottom = minf(maxf(0.0, float(win.y - safe.end.y)) * k, size.y * 0.05)
	elif G.args.has("inset"):
		# dev: --inset=TOP,BOTTOM,SIDE (logical px) fakes a notch / gesture bar to check layouts
		var v := String(G.args.inset).split(",")
		inset_top = float(v[0])
		inset_bottom = float(v[1]) if v.size() > 1 else 0.0
		inset_side = float(v[2]) if v.size() > 2 else 0.0
	mx = 20.0 + inset_side
	my = 14.0 + inset_top
	bottom = 10.0 + inset_bottom
	# Controls: sized for a phone. On a large screen (tablet) they would become huge, so they
	# stop growing once the canvas is physically taller than a big phone.
	var tablet := 1.0
	if OS.has_feature("mobile"):
		var dpi := float(DisplayServer.screen_get_dpi())
		var win_w := float(DisplayServer.window_get_size().x)
		if dpi > 60.0 and win_w > 0.0:
			var inches := win_w / dpi               # physical width in portrait
			tablet = clampf(3.3 / inches, 0.6, 1.0)
	ctrl_scale = Save.btn_scale * tablet
	# the playfield is laid out around the HUD strip and the buttons (no-op when nothing changed)
	if G.world != null:
		G.world.set_screen_insets(inset_top, inset_bottom, ctrl_scale)
	for n: Control in [hud, pad]:
		if n != null:
			n.set("_dirty_layout", true)
	tally.place()
	if screen != null:
		screen.layout()
		screen.queue_redraw()
		if screen.over != null:
			screen.over.layout()
			screen.over.queue_redraw()
			if screen.over.over != null:
				screen.over.over.layout()
				screen.over.over.queue_redraw()


## The screen that touches, keys and back go to: the open one, or the sheet lying over it (a card opened from the
## damage report lies over the report, and that may lie over the page it was opened from).
func _top() -> UiScreen:
	var s := screen
	while s != null and s.over != null:
		s = s.over
	return s


func playing() -> bool:
	if screen != null or G.dir == null:
		return false
	var ph := G.dir.phase
	return ph == Director.Phase.INTRO or ph == Director.Phase.FIGHT or ph == Director.Phase.CLEAR


# --- screens -----------------------------------------------------------------------------------------------

func show_screen(s: UiScreen) -> void:
	close_screen()
	screen = s
	if G.dir != null and G.dir.phase == Director.Phase.AUGMENT:
		tally.drop()                     # the cards' page has the way to it
	s.ui = self
	add_child(s)
	s.layout()
	s.opened()
	s.queue_redraw()
	_release()
	if _resume_t >= 0.0:
		G.world.time_scale = 1.0         # a world still easing in is stopped by the screen now, not left at half its speed
	_resume_t = -1.0


func close_screen() -> void:
	_rests = false
	_at_home = false
	_page = &""
	_way.clear()
	_then = Callable()
	if screen != null:
		screen.queue_free()
		screen = null
	_release()


func _release() -> void:
	Pad.reset()
	if pad != null:
		pad.call("release_all")
	tally.let_go()


func _show_play_ui(on: bool) -> void:
	if hud != null:
		hud.visible = on
	if pad != null:
		pad.visible = on
	if not on:
		tally.visible = false


func open_title() -> void:
	var s := _open(TITLE)
	if s == null:
		start_game()
		return
	# the world behind it is the empty court with the chosen character. It is covered whole (the hero one sees is HomeHero), so it
	# stands: a fight nobody sees must not keep the phone working. Whoever starts a run wakes it (Director._reset)
	if G.dir != null and (G.dir.phase != Director.Phase.IDLE or G.player == null or G.player.job == null or G.player.job.id != Chars.chosen()):
		G.dir.to_title()
	G.world.paused = true
	if not Save.has_run() and not Save.saved().is_empty():
		Save.use_slot(Save.saved()[0])   # (the run that was played is over: the page speaks of the next one that waits)
	_show_play_ui(false)
	s.call("setup")
	show_screen(s)
	_at_home = true
	_warm_at = 0.0                       # (a run ends with "nothing left to read": here there is again)
	_home_form = {}
	if Save.has_run():
		_home_land = int(Save.run.get("land", 1))
		_home_form = Formations.stage(maxi(int(Save.run.get("stage", 1)), int(Save.run.get("from", 1))), _home_land)
	if not Save.stored:
		Save.flush()                     # (what a run brought found no room: he may have made some)
	if Save.run_lost:
		Save.run_lost = false
		s.call("say", RUN_LOST)
	elif not Save.stored or (not Save.run_stored and Save.has_run()):
		s.call("say", NO_ROOM)
	elif not Save.news.is_empty():
		s.call("say", Save.next_news())


## The account's cloud has brought a run or a record from another phone: the home page says so, if he is on it and does nothing yet.
func _on_cloud() -> void:
	if _at_home and screen.over == null and screen.get("_mode") == &"home" and not _then.is_valid():
		open_title()


## A NEW run, in the land chosen on the home screen unless `land` says another. `from`: 1, or Land.SKIP in a land that was
## finished before. It goes into slot `slot` of the saved runs (what lies there is lost), or (0) into an empty one; when there is
## none the page of the slots asks which run is to make room.
func start_game(from: int = 1, land: int = 0, slot: int = 0) -> void:
	if slot == 0:
		slot = Save.free_slot()
		if slot == 0:
			if open_page(&"slots", {"from": from, "land": land}):
				return
			slot = Save.slot
	Save.use_slot(slot)
	close_screen()
	_show_play_ui(true)
	if not G.args.has("land"):
		Land.set_cur(land if land > 0 else Save.land)
	from = from if Save.land_done(Land.cur) or G.args.has("from") else 1
	var main := get_parent()
	if main != null and main.has_method("start_run"):
		main.call("start_run", from)
	else:
		G.dir.start_run(from)


## 이어하기: the saved run, where it was left. A run that cannot be rebuilt is never replaced by a new one
## in silence: the home screen stays and says so. `slot`: which of the saved runs (0 = the one that was left last).
func resume_game(slot: int = 0) -> void:
	var all := Save.saved()
	Save.use_slot(slot if slot > 0 else all[0] if not all.is_empty() else Save.slot)
	close_screen()
	_show_play_ui(true)
	if G.dir.resume_run():
		return
	Save.clear_run()
	Save.run_lost = true                 # (the home screen says so)
	G.dir.to_title()
	open_title()


## 저장하고 나가기 (pause): keep the run, back to the home screen.
func save_and_quit() -> void:
	if G.dir != null:
		G.dir.save_on_leave()
	go_title()                           # (it says so if there was no room for it)


func open_codex(tab: int = 0) -> void:
	var s := _open(CODEX)
	if s == null:
		return
	G.world.paused = true                # (it covers the court whole)
	s.call("setup", tab)
	show_screen(s)


func open_skins() -> void:
	open_page(&"skins")


## A page of the account (META) from the home screen or from another page: then 닫기 there leads back to that one. It covers the court
## like the codex, so the world rests under it too. False = there is no such page.
func open_page(name: StringName, args: Dictionary = {}) -> bool:
	var way: Array[Array] = _way.filter(func(p: Array) -> bool: return p[0] != name)      # (no page twice: a way in a circle would never end)
	if _page != &"" and _page != name:
		way.append([_page, screen.place()])
	return _show_page(name, args, way)


## 닫기 and Android back on a page: to the page it was opened from, as that was left, or home.
func leave_page() -> void:
	var way := _way.duplicate()
	var to: Array = way.pop_back() if not way.is_empty() else []
	if to.is_empty() or not _show_page(to[0], to[1], way):
		open_title()


func _show_page(name: StringName, args: Dictionary, way: Array[Array]) -> bool:
	var s := _open(String(META.get(name, "")))
	if s == null:
		return false
	G.world.paused = true
	s.call("setup", args)
	show_screen(s)
	_page = name
	_way = way
	return true


## A sheet over whatever is on the screen: it gets every touch until it calls lift().
func lay(s: UiScreen) -> void:
	var host := _top()
	s.ui = self
	s.set_meta(&"host", host)
	if host != null:
		host.release_all()
		host.over = s
		host.add_child(s)
	else:
		show_screen(s)
	s.layout()
	s.opened()
	s.queue_redraw()


func lift(s: UiScreen) -> void:
	var host: UiScreen = s.get_meta(&"host")
	if host == null:
		if screen == s:
			close_screen()
		return
	if host.over == s:
		host.over = null
	s.queue_free()
	host.touch_anim(0.3)


## Director contract: the hero has fallen, may he be stood up for an ad? on_done.call(true / false), once.
func open_revive(info: Dictionary, on_done: Callable) -> void:
	var s := _open(REVIVE)
	if s == null:
		on_done.call(false)
		return
	s.call("setup", info, on_done)
	show_screen(s)


## A test build's stand-in for an ad (Ads) and for the store's own sheet (Iap). Both say that they are one.
func open_test_ad(kind: StringName, done: Callable) -> void:
	_test_sheet(TEST_AD, kind, done)


func open_test_buy(id: String, done: Callable) -> void:
	_test_sheet(TEST_BUY, id, done)


func _test_sheet(path: String, what: Variant, done: Callable) -> void:
	var s := _open(path)
	if s == null:
		done.call(false)
		return
	s.call("setup", what, done)
	lay(s)


func go_title() -> void:
	G.world.paused = false
	G.world.time_scale = 1.0
	G.dir.to_title()
	open_title()


func restart() -> void:
	close_screen()
	G.world.paused = false
	G.world.time_scale = 1.0
	# the same land from the same stage, whatever the home screen shows by now, and in the same place. (Unless another run has come to lie
	# there: this one is over, and the account's cloud has brought one from his other phone.)
	var here: bool = not Save.has_run() or String(Save.run.get("rid", "")) == G.dir.rid
	start_game(G.dir.from_stage, Land.cur, Save.slot if here else 0)


## Director contract. If the screen script is missing the round resolves itself (first open card).
func open_augment(info: Dictionary, on_pick: Callable) -> void:
	var s := _open(AUGMENT)
	if s == null:
		var cards: Array = info.get("cards", [])
		for c: Dictionary in cards:
			if not c.get("locked", false):
				on_pick.call(c)
				return
		on_pick.call({})
		return
	s.call("setup", info, on_pick)
	show_screen(s)


func open_awaken(job: Job, on_done: Callable) -> void:
	var s := _open(AWAKEN)
	if s == null:
		on_done.call()
		return
	s.call("setup", job, on_done)
	show_screen(s)


func open_result(res: Dictionary) -> void:
	var s := _open(RESULT)
	if s == null:
		return
	s.call("setup", res)
	# the result is a page of its own: no HUD and no buttons over it. Its white sheet covers the field
	# whole, so the fight under it rests: enemies nobody sees must not keep the phone working.
	# (restart() and go_title() wake it.)
	_show_play_ui(false)
	G.world.paused = true
	show_screen(s)


## The pause menu. Only while a fight is running (the argument is kept for old callers).
func open_pause(_settings_only: bool = false) -> void:
	if not playing():
		return
	var s := _open(PAUSE)
	if s == null:
		return
	G.world.paused = true
	s.call("setup")
	show_screen(s)


func resume() -> void:
	close_screen()
	G.world.paused = false
	ease_in_world(RESUME_RAMP)


## The world eases back in over `ramp` seconds (a screen calls this when it hands the game back).
func ease_in_world(ramp: float = PICK_RAMP) -> void:
	if ramp <= 0.0:
		G.world.time_scale = 1.0
		_resume_t = -1.0
		return
	G.world.time_scale = 0.0
	_resume_dur = ramp
	_resume_t = 0.0


func banner(kind: StringName, data: Dictionary) -> void:
	if hud != null:
		hud.call("banner", kind, data)


## Show a banner `delay` real seconds from now (kept for content that times a notice to a cinematic).
func banner_later(kind: StringName, data: Dictionary, delay: float) -> void:
	_pending_banner = {"kind": kind, "data": data}
	_pending_at = G.rt + delay


func toast(text: String) -> void:
	if hud != null:
		hud.call("toast", text)


func on_run_start() -> void:
	close_screen()
	_show_play_ui(true)
	if hud != null:
		hud.call("reset")
	_resume_t = -1.0
	G.world.time_scale = 1.0


# --- app lifecycle ---------------------------------------------------------------------------------------------

## Android back / Esc: an open screen decides; in a fight it pauses (a run is never lost to it).
func on_back() -> void:
	if screen != null:
		_top().back()
		return
	if playing():
		open_pause()


## Back from the background: the screen that was standing still is drawn again for a moment (its
## surface may have been thrown away while the app was hidden).
func on_focus_gained() -> void:
	_away = false
	if screen != null:
		screen.touch_anim(0.6)


func on_focus_lost() -> void:
	_away = true
	_release()
	if screen != null:
		_top().release_all()
		screen.release_all()
	if playing() and not G.bot:
		open_pause()
	Net.leave()


# --- frame ------------------------------------------------------------------------------------------------------

var _warm_at: float = 0.0
var _warm_job: bool = false
var _at_home: bool = false
var _rests: bool = false               # the figure on the home page stands still while the jobs are read
## False in test runs that must not be slowed (headless, --fast): see _process.
var _lazy_ok: bool = DisplayServer.get_name() != "headless" and G.fast <= 1


const LIT := 60.0                      # seconds a page is read before the phone may put its display out
var _lit: bool = true
var _home_form: Dictionary = {}        # the stage of the saved run: whoever stands in it is met the moment it goes on
var _home_land: int = 1
var _then: Callable = Callable()       # what a tap on the home page asked for: it waits for the last of the reading
var _pages: Array[Resource] = []       # the page scripts that were read ahead: held, so that they stay read
var _books: int = 0                    # ... and how many lands' stages
var _stir_at: float = 0.0              # G.rt of the last touch
const ALONE := 6.0                     # seconds after it nobody plays with the page any more ...
const STEP := 1.0 / 15.0               # ... and between two pictures of a figure that only breathes (stale)
const STEP_SAVER := 1.0 / 10.0
var _away: bool = false                # the app is not in front (a call, the notification shade)


## The script of a job, an enemy or a page takes long enough to read to be seen: one of them at a time, a few times a second. On the
## home page the figure moves under the buttons, so he rests meanwhile (reading), and only what comes at once is read there
## (_read_home). The others come while the later cards lie on the table.
func _warm() -> void:
	if _at_home:
		_warm_at = G.rt + (0.04 if _read_home() or _read_pages() else 0.5)
		return
	_warm_job = not _warm_job
	var land := Save.land if G.dir == null or G.dir.phase == Director.Phase.IDLE else Land.cur
	var more := _read_pages() or (JobDB.warm() or EnemyDB.warm(land) if _warm_job else EnemyDB.warm(land) or JobDB.warm())
	_warm_at = G.rt + (0.2 if more else 1e9)


## Reads one of what a run needs at once: the enemies of the saved stage, the jobs (the first cards show five of them) and the
## enemies of the first stages. False = it is all there.
func _read_home() -> bool:
	_rests = EnemyDB.read_next(_home_form, _home_land) if not _home_form.is_empty() else false
	_rests = _rests or JobDB.warm() or EnemyDB.warm(Save.land, 4)
	return _rests


## Must a figure that only breathes be drawn again, `age` seconds after its last picture? Each is a picture of the whole screen, for
## as long as the phone lies there with this page on it. So: every frame while there was a finger on it a moment ago; once it is left
## alone, STEP seconds pass between two (절전: from the start, and then STEP_SAVER).
func stale(age: float) -> bool:
	var alone := G.rt - _stir_at > ALONE
	var step := (STEP_SAVER if alone else STEP) if Save.saver else STEP if alone else 0.0
	return age >= step - 0.01            # (a frame comes a little early or late)


## Something is being read on the home page: the figure on it stands still.
func reading() -> bool:
	return _rests


## ... and, after all that, every page a tap opens from here and those a run brings, one at a time, the likeliest first, with the books
## of the other lands that the codex looks into: read when it is wanted, each stood still for as long as that took. No run waits for
## these (when_read): what is left then is read as soon as his first cards lie on the table (_warm).
func _read_pages() -> bool:
	const PAGES: Array[String] = [META[&"jobs"], META[&"shop"], META[&"quests"], AUGMENT, CODEX, SKINS, META[&"slots"], META[&"season"],
		META[&"account"], META[&"rank"], PAUSE, RESULT, REVIVE, AWAKEN]
	var more := _pages.size() < PAGES.size()
	if more:
		_pages.append(load(PAGES[_pages.size()]))
	elif _books < Land.last_made():
		_books += 1
		Formations.debuts(_books)
		more = true
	_rests = more
	return more


## Does `then` once that is all there: now, or (false) in a moment, one script a frame. A run that began without it would stand
## still for as long as all of it takes, in the middle of the first fight.
func when_read(then: Callable) -> bool:
	if not _at_home or not _read_home():
		then.call()
		return true
	_then = then
	return false


func _process(delta: float) -> void:
	# The UI runs on the game's real clock (G.rt: unscaled, keeps running while the world is paused),
	# so the test tools' times (--tap, --autopick, --shot-at) and the UI's own agree even with --fast.
	var dt := G.rt - _last_rt
	_last_rt = G.rt
	if dt <= 0.0:
		dt = minf(delta, 0.05)
	if _resume_t >= 0.0:
		_resume_t += dt
		var f := clampf(_resume_t / _resume_dur, 0.0, 1.0)
		G.world.time_scale = f
		if f >= 1.0:
			_resume_t = -1.0
	if _pending_at >= 0.0 and G.rt >= _pending_at:
		_pending_at = -1.0
		banner(_pending_banner.kind, _pending_banner.data)
	# a safe area that changes without a resize (system bars, a fold): look twice a second
	_safe_poll -= dt
	if _safe_poll <= 0.0:
		_safe_poll = 0.5
		if OS.has_feature("mobile") and DisplayServer.get_display_safe_area() != _safe_seen:
			measure()
	# A screen that stands still is not drawn again: the engine skips the frames in which nothing
	# changed, so a paused game left on the table stops working the phone. Never during the fight
	# (every frame changes there, and the mode's sleep between frames would only cost).
	var still := screen != null and _lazy_ok
	if OS.low_processor_usage_mode != still:
		OS.low_processor_usage_mode = still
	# ... and a page on which only a figure breathes is drawn 30 times a second: five of them in their skins cost as much as a fight,
	# for as long as somebody reads. 60 again with the finger that touches it, and for whatever moves.
	if _lazy_ok and not Save.saver:
		var top := _top() if screen != null else null
		var calm := top != null and not top.runs and top.t > top.anim_until + 0.4 and G.rt > _stir_at + 0.6
		_pace(30 if calm else 60)
	# ... and one that was left lying does not keep the display lit for ever: the phone's own time-out counts again
	var lit := not still or screen.t < LIT
	if lit != _lit:
		_lit = lit
		DisplayServer.screen_set_keep_on(lit)
	# ... and while it stands still nobody sees a frame that takes long
	if _then.is_valid():
		if not _read_home():
			var then := _then
			_then = Callable()
			then.call()
	elif screen != null and not screen.live and not screen.stirs and screen.over == null and screen.t > screen.anim_until + 0.4 and G.rt >= _warm_at:
		_warm()
	# Put away while a page was still closing (a card just picked, the jobs being read): the round it let go of waits as well.
	if _away and playing() and not G.bot:
		open_pause()
	if Pad.take(&"pause", 0.3):
		on_back()
	var play_ui := hud != null and hud.visible
	if pad != null:
		pad.visible = screen == null and (hud == null or hud.visible)
		if pad.visible:
			pad.call("tick", dt)
	if play_ui:
		hud.call("tick", dt)
	if screen != null:
		screen.tick(dt)
		if screen != null and screen.over != null:
			var sheet := screen.over
			sheet.tick(dt)
			if sheet.over != null:
				sheet.over.tick(dt)
	elif play_ui:
		tally.tick(dt)


func _pace(fps: int) -> void:
	if Engine.max_fps != fps:
		Engine.max_fps = fps


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		_stir_at = G.rt
		if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
			_away = false                # (whoever puts a finger on it is there, whether the phone has said so or not)
		if _lazy_ok and not Save.saver:
			_pace(60)
	if ev is InputEventScreenTouch:
		var e := ev as InputEventScreenTouch
		if e.canceled and not e.pressed and (screen != null or tally.holds(e.index)):
			# the phone has taken the finger (a swipe home, a window of its own): nothing was meant by it
			if screen != null:
				_top().release_all()
			tally.let_go()
		elif screen != null:
			_top().touch(e.index, e.position, e.pressed)
		elif e.pressed and hud != null and hud.visible and playing() and bool(hud.call("pause_hit", e.position)):
			Sfx.play(&"ui_tap", 0.6)
			open_pause()
		elif tally.touch(e.index, e.position, e.pressed):
			pass
		elif pad != null and pad.visible:
			pad.call("touch", e.index, e.position, e.pressed)
		get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		if screen != null:
			_top().drag(d.index, d.position)
		elif tally.drag(d.index, d.position):
			pass
		elif pad != null and pad.visible:
			pad.call("drag", d.index, d.position)
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey:
		var k := ev as InputEventKey
		if k.pressed and not k.echo and screen != null:
			_top().key(k.physical_keycode)
