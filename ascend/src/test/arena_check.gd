extends Node
## Dev tool: the places of the lands (Arena) and the home screen that stands in them.
##   run.sh 200 --headless -- --play --nosave --fixed --seed=1 --stage=5 --job=knight --tool=arena_check
##   RES=720x1280 run.sh 300 --gfx -- (the same) --ac-only=layout --ac-dir=DIR     ... and saves a picture of every state of the home
##   screen, as large as the window (--ac-states=LIST --ac-jobs=LIST: only of these; --inset=TOP,BOTTOM,SIDE as everywhere)
## Prints CHECK ok|FAIL <what> and at the end CHECK_SUM arena ok=.. fail=..
##   art      a scene and a rim for every land that is made, in the sizes Arena cuts them by; no line of a rim is more than DARK darker
##            than white; at least CLEAN of the floor is plain white; no picture has a colour in it
##   fight    the rim of the land that is played, white floor with 번쩍임 줄이기; drawn once, not
##            every frame
##   seen     (only with a window) the fight as it stands after --ac-sec=SEC (default 3), with the rim and without: nothing on the screen
##            is more than DARK darker for it, and the middle is the same to the last px
##   layout   on every screen (phones, a tablet, with a notch and a gesture bar) and in every state: every button on the screen, none on
##            another, every one UiKit.TOUCH large to a finger, and what is read lies on nothing
##   home     what a tap, a swipe and the back key do; a land that is closed cannot be started; the hero wears the job that is chosen
##   rest     the page and the place are not drawn while only the hero moves; how often he is: every frame after a touch and in a gesture, less
##            once he is left alone, less still with 절전, never under a sheet; he rests while scripts are read; the world behind stands;
##            one scene is held, also over a visit to another page, and none in a fight; the figure of the result has the same rhythm
##   --ac-only=LIST

const DARK := 0.14
const CLEAN := 0.8
const SCREENS: Array[Vector2] = [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1760), Vector2(960, 1280)]
const INSETS: Array[String] = ["0,0,0", "60,30,0", "90,60,20"]
const STATES: Array[StringName] = [&"first", &"two", &"run", &"other", &"runs", &"done", &"shut2", &"shut5", &"settings", &"new"]

var _ok := 0
var _fail := 0
var _dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_dir = String(G.args.get("ac-dir", ""))
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
		RenderingServer.render_loop_enabled = false
	_main.call_deferred()


func _yes(what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("ac-all"):
		print("CHECK %s %s" % ["ok" if good else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	var only := String(G.args.get("ac-only", "")).split(",", false)
	for r: Array in [["art", _art], ["fight", _fight], ["seen", _seen], ["layout", _layouts], ["home", _home], ["rest", _rest]]:
		if only.is_empty() or String(r[0]) in only:
			await (r[1] as Callable).call()
	print("CHECK_SUM arena ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


# --- the pictures --------------------------------------------------------------------------------------------

func _art() -> void:
	_yes("the gate of the closed lands is there", ResourceLoader.exists(Arena.HOME % 0))
	for n in range(0, Land.last_made() + 1):
		for path: String in [Arena.HOME % n] + ([Arena.GROUND % n] if n > 0 else []):
			_yes("%s: ink on white, no colour" % path.get_file(), ResourceLoader.exists(path) and _colour(load(path)) < 0.02)
	for n in range(1, Land.last_made() + 1):
		_yes("land %d: a scene of its own" % n, Arena.home_of(n) == Arena.HOME % n)
		var home := (load(Arena.HOME % n) as Texture2D).get_size() if ResourceLoader.exists(Arena.HOME % n) else Vector2.ZERO
		_yes("land %d: the scene has the form Arena.Scene lays it out in (%s)" % [n, home], home.x > 0.0 and absf(home.x / home.y - Arena.Scene.BOX.size.x / Arena.Scene.BOX.size.y) < 0.001)
		var tex := load(Arena.GROUND % n) as Texture2D
		_yes("land %d: a rim" % n, tex != null)
		if tex == null:
			continue
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		var side := Arena.Ground.SIDE
		var gap := Arena.Ground.GAP
		var want := Vector2((side.x + gap) * 6.0 + Arena.Ground.MARK.x, Arena.Ground.TOP.size.y + gap + side.y)
		_yes("land %d: the rim holds every piece (%s px, needs %s)" % [n, img.get_size(), want * Arena.Ground.K], img.get_width() >= int(want.x * Arena.Ground.K) and img.get_height() >= int(want.y * Arena.Ground.K))
		var low := 1.0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.0:
					low = minf(low, Color(1, 1, 1).lerp(Color(c.r, c.g, c.b), c.a).get_luminance())
		# what is left white of the floor: the kerbs (each piece once a side, three to a side) and the two marks
		var k := Arena.Ground.K
		var row := Arena.Ground.TOP.size.y + gap
		var foot_y := Cfg.ARENA.position.y + Cfg.ARENA_PAD - Arena.Ground.FEET
		var kerb := _inked(img, Rect2i(Vector2(0.0, row) * k, Vector2((side.x + gap) * 6.0, side.y) * k)) / (k * k) * (Cfg.ARENA.end.y - foot_y) / (side.y * 3.0)
		var mark := _inked(img, Rect2i(Vector2((side.x + gap) * 6.0, row) * k, Vector2(Arena.Ground.MARK.x, Arena.Ground.MARK.y * 2.0 + gap) * k)) / (k * k)
		var clean := 1.0 - (kerb + mark) / Cfg.ARENA.get_area()
		_yes("land %d: %.0f %% of the floor is plain white" % [n, clean * 100.0], clean >= CLEAN)
		_yes("land %d: its darkest line is %.3f of white" % [n, low], low >= 1.0 - DARK)
	var foot := Cfg.ARENA.position.y + Cfg.ARENA_PAD - Arena.Ground.FEET
	_yes("nothing on the middle %.0f %% of the floor's width, but for the two lower corners" % (100.0 - 200.0 * Arena.Ground.SIDE.x / Cfg.ARENA.size.x), Arena.Ground.SIDE.x * 2.0 <= Cfg.ARENA.size.x * (1.0 - CLEAN))
	_yes("the far end lies behind everybody's feet", foot + Arena.Ground.TOP.end.y < Cfg.ARENA.position.y + Cfg.ARENA_PAD and Cfg.STAGE.has_point(Vector2(0.0, foot)))


## The most that red, green and blue differ in any px of it (every third one is looked at).
func _colour(tex: Texture2D) -> float:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var most := 0.0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				most = maxf(most, maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)))
	return most


## How many px of `r` are not white to the eye (1 % is none).
func _inked(img: Image, r: Rect2i) -> float:
	var n := 0
	for y in range(r.position.y, mini(r.end.y, img.get_height())):
		for x in range(r.position.x, mini(r.end.x, img.get_width())):
			var c := img.get_pixel(x, y)
			n += 1 if (1.0 - c.get_luminance()) * c.a > 0.01 else 0
	return n


# --- under a fight -------------------------------------------------------------------------------------------

func _fight() -> void:
	var g := G.world.ground
	await _frames(60)
	_yes("stage %d of land %d: its rim lies there" % [G.dir.stage, Land.cur], g.land == Land.cur and g._pic.tex != null and g._pic.path == Arena.GROUND % Land.cur)
	var drawn := [0]
	var count := func() -> void: drawn[0] += 1
	g.draw.connect(count)
	await _frames(60)
	_yes("not drawn again in 60 frames of the fight (%d)" % drawn[0], drawn[0] == 0)
	g.draw.disconnect(count)
	Save.reduce_fx = true
	await _frames(3)
	_yes("번쩍임 줄이기: a white floor", g._pic.tex == null and g._pic.path == "")
	Save.reduce_fx = false
	await _frames(60)
	_yes("... and back again", g._pic.tex != null)


func _shot() -> Image:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _seen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	while G.dir.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	var to := G.rt + float(G.args.get("ac-sec", "3"))
	while G.rt < to and G.dir.phase == Director.Phase.FIGHT:
		await get_tree().process_frame
	var g := G.world.ground
	get_tree().paused = true                                   # (the world's own pause lets the effects and the shaking run out)
	G.ui.process_mode = Node.PROCESS_MODE_DISABLED             # (a button that is ready again has a pulse of its own)
	await _frames(2)
	var on := await _shot()
	g.visible = false
	var off := await _shot()
	g.visible = true
	G.ui.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var name := "fight_%d_%d" % [Land.cur, G.dir.stage]
	if _dir != "":
		on.save_png("%s/%s.png" % [_dir, name])
		off.save_png("%s/%s_white.png" % [_dir, name])
		RenderingServer.render_loop_enabled = false
	var most := 0.0
	var touched := 0
	var inside := 0
	var w := on.get_width()
	var h := on.get_height()
	for y in h:
		for x in w:
			var d := off.get_pixel(x, y).get_luminance() - on.get_pixel(x, y).get_luminance()
			if absf(d) < 0.004:
				continue
			most = maxf(most, d)
			touched += 1
			# the middle: between the kerbs, under the far end and over the marks in the two lower corners
			if x > w * 0.1 and x < w * 0.9 and y > h * 0.2 and y < h * 0.6:
				inside += 1
	_yes("%s: at most %.1f %% darker, on %.1f %% of the screen, nowhere in the middle (%d px)" % [name, most * 100.0, 100.0 * touched / float(w * h), inside], most <= DARK and most > 0.01 and inside == 0)


# --- the home screen -----------------------------------------------------------------------------------------

func _run(stage: int, land: int, job: String, at: int) -> Dictionary:
	return {"stage": stage, "from": 1, "land": land, "job": job, "fight": {}, "at": at}


## The account as a player has it who ...
func _state(s: StringName) -> void:
	for n in range(1, Save.SLOTS + 1):
		Save.use_slot(n)
		Save.run = {}
	Save.use_slot(1)
	for n in Land.COUNT:
		Save.lands[n] = {"jobs": {}, "done": false}
	Save.land = 1
	Acct.d["coins"] = 0
	if s != &"first":                                         # ... never played
		Save.lands[0].jobs = {"knight": 34, "archer": 31, "mage": 30, "chain": 12}
		Save.lands[1].jobs = {"knight": 7}
		Save.land = 2
	match s:
		&"run":
			Save.run = _run(17, 2, "archer", 5)
		&"other":                                             # (the run was left in the other land)
			Save.run = _run(17, 1, "fireman", 5)
		&"runs":
			Save.run = _run(17, 2, "archer", 5)
			Save.use_slot(2)
			Save.run = _run(31, 1, "knight", 9)
		&"done", &"new":
			Save.lands[0].done = true
			Save.lands[0].jobs["knight"] = Land.STAGES
			Save.land = 1
			if s == &"new":
				Save.run = _run(17, 2, "archer", 5)
		&"shut2":
			Save.lands[0].jobs = {"knight": 34, "archer": 12}
			Save.land = 1


func _open(s: StringName) -> UiScreen:
	_state(s)
	G.ui.go_title()
	var p: UiScreen = G.ui.screen
	if s == &"settings":
		p.pressed_button(&"settings")
	elif s == &"new":
		p.pressed_button(&"new")
	elif s == &"shut2" or s == &"shut5":
		p.pressed_button(&"land2" if s == &"shut2" else &"land5")
	return p


func _layouts() -> void:
	var was := G.world._canvas_arg
	var inset := String(G.args.get("inset", INSETS[0]))
	for id in JobDB.playable():
		Acct.d.chars[String(id)] = 1
	for job: String in String(G.args.get("ac-jobs", "knight,fireman")).split(","):
		Chars.choose(StringName(job))
		for cv in SCREENS if _dir == "" else [Vector2.ZERO] as Array[Vector2]:
			for ins in INSETS:
				if _dir != "":
					if ins != INSETS[0]:
						continue
					ins = inset
				if cv != Vector2.ZERO:
					G.world._canvas_arg = cv
				G.args["inset"] = ins
				for s in STATES:
					if G.args.has("ac-states") and not String(s) in String(G.args["ac-states"]).split(","):
						continue
					var p := _open(s)
					G.ui.measure()
					await _frames(2)
					_one("%s %dx%d inset %s" % [s, G.ui.size.x, G.ui.size.y, ins], p)
					if _dir != "":
						await _pic("%s_%s" % [s, job])
	G.world._canvas_arg = was
	G.args.erase("inset")
	G.ui.measure()


func _pic(what: String) -> void:
	while G.ui.screen.t < 1.6:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 10:                                               # (books of drawings load as they are missed)
		G.ui.screen.queue_redraw()
		await get_tree().process_frame
	G.ui.screen.queue_redraw()                                 # (a page that stands still is not drawn at all: Ui)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])
	RenderingServer.render_loop_enabled = false


func _one(where: String, p: UiScreen) -> void:
	var bad: Array[String] = []
	var side: float = G.ui.inset_side
	var top: float = G.ui.inset_top
	var all := Rect2(side, top, G.ui.size.x - side * 2.0, G.ui.size.y - top - G.ui.inset_bottom)
	var up := p.buttons.filter(func(b: UiKit.Btn) -> bool: return b.shown)
	# what is read: the land's line, the line under the lands, the name; and the hero from his feet to his hat
	var read: Array[Rect2] = []
	if p._mode == &"home":
		var x: float = p._col.x
		var w: float = p._col.y
		var hero := Rect2(p._feet.x - 60.0, p._feet.y - 118.0 * p._hero.s, 120.0, 118.0 * p._hero.s)
		read = [Rect2(x, p._land_y, w, UiKit.T_BODY + 2), Rect2(x, p._goal_y, w, UiKit.T_CAP), hero]
		if p._name_fs > 0:
			var nw := UiKit.tracked_w(p.NAME, p._name_fs, p._name_fs * p.TRACK)
			read.append(Rect2(p._name_at.x - nw * 0.5, p._name_at.y - p._name_fs * p.NAME_CAP, nw, p._name_fs * p.NAME_CAP))
		if UiKit.tw(p._land, UiKit.T_BODY + 2, true) + UiKit.tw(p._best, UiKit.T_CAP, false) > w - 40.0:
			bad.append("the land and the record do not fit beside each other")
		if UiKit.fit(p._goal, UiKit.T_CAP, w, false, 14) < 17:
			bad.append("too small to read: " + p._goal)
		if hero.size.y < G.ui.size.y * 0.25:
			bad.append("the hero is small (%d px)" % hero.size.y)
		if p._b_go.rect.position.y < G.ui.size.y * 0.6:
			bad.append("the way in is out of reach of the thumb")
	for b: UiKit.Btn in up:
		if not all.encloses(b.rect):
			bad.append("%s is not on the screen" % b.id)
		for o: UiKit.Btn in up:
			if o != b and b.rect.intersects(o.rect):
				bad.append("%s lies on %s" % [b.id, o.id])
			# to a finger a button is UiKit.TOUCH large (Btn.hit): of its neighbour that may take a hair, never more
			if o != b and _grown(b).intersection(o.rect).get_area() > o.rect.get_area() * 0.06:
				bad.append("the touches of %s reach into %s" % [b.id, o.id])
		for i in read.size():
			if read[i].intersects(b.rect):
				bad.append("%s lies on line %d" % [b.id, i])
	for i in read.size():
		for k in i:
			if read[i].intersects(read[k]):
				bad.append("line %d lies on line %d" % [i, k])
	_yes("%s: %s" % [where, "in order (%d buttons)" % up.size() if bad.is_empty() else ", ".join(bad)], bad.is_empty())


func _grown(b: UiKit.Btn) -> Rect2:
	var g := (Vector2.ONE * UiKit.TOUCH - b.rect.size).max(Vector2.ZERO) * 0.5
	return b.rect.grow_individual(g.x, g.y, g.x, g.y)


func _swipe(p: UiScreen, from: Vector2, by: Vector2, finger: int = 0) -> void:
	p.touch(finger, from, true)
	p.touch(finger, from + by, false)


func _home() -> void:
	Chars.choose(&"archer")
	var p := _open(&"two")
	_yes("the hero wears the job that is chosen", p._hero.job.id == Chars.chosen())
	_yes("the world under the page is not drawn", not G.world.visible)
	_yes("land 2 is looked at, open", p._scene._pic.path == Arena.HOME % 2 and not p._scene._faint)
	p.t = 1.0
	var mid: Vector2 = p._feet + Vector2(150.0, -500.0)
	_swipe(p, mid, Vector2(120.0, 8.0))
	_yes("a swipe to the right: the land before", Save.land == 1 and p._asked == 0 and p._scene._pic.path == Arena.HOME % 1)
	_swipe(p, mid, Vector2(120.0, 8.0))
	_yes("... at the first one it stays", Save.land == 1 and p._asked == 0)
	_swipe(p, mid, Vector2(-120.0, 8.0), 2)
	_yes("a swipe to the left, with the third finger too: the next", Save.land == 2)
	_swipe(p, mid, Vector2(-30.0, 90.0))
	_yes("one that goes down is none", Save.land == 2 and p._asked == 0)
	_swipe(p, mid, Vector2(-120.0, 8.0))
	_yes("on to a closed one: the gate, and what it waits for (%s)" % p._goal, Save.land == 2 and p._asked == 3 and p._scene._pic.path == Arena.HOME % 0 and p._goal != "")
	_yes("... no run starts there", not p._b_go.enabled)
	p.key(KEY_ENTER)
	p.pressed_button(&"go")
	_yes("... with a key neither", G.ui.screen == p and not p._started)
	p = _open(&"shut2")
	_yes("land 2, still closed: its own place, faint, and what opens it (%s)" % p._goal, p._scene._pic.path == Arena.HOME % 2 and p._scene._faint and str(Land.GATE) in p._goal)
	p.pressed_button(&"land1")
	_yes("back in the open one: in full ink, and it can be started", not p._scene._faint and p._b_go.enabled and p._asked == 0)
	await _frames(3)
	_yes("the page opened anew over itself: the world stays hidden", not G.world.visible and G.ui.screen == p)
	# the ways in
	p = _open(&"first")
	_yes("a first start: one button (%s), no goal, no record" % p._b_go.label, p._b_go.label == "시작" and not p._b_new.shown and not p._b_skip.shown and p._goal == "" and p._best == "")
	p = _open(&"done")
	_yes("a finished land: from 1 or from %d" % Land.SKIP, p._b_go.shown and p._b_skip.shown and not p._b_new.shown)
	p = _open(&"other")
	_yes("a run from the other land says so (%s)" % p._saved, p._b_go.label == "이어하기" and Land.label(1) in p._saved and p._b_new.shown)
	p = _open(&"runs")
	_yes("two runs: their number (%s)" % p._saved, "2" in p._saved)
	p.pressed_button(&"go")
	_yes("... and the page of the slots, or the one left last", G.ui.screen != p if ResourceLoader.exists(String(Ui.META[&"slots"])) else p._started or G.ui.screen != p)
	G.ui.go_title()
	# a new run lies in a free slot: the one that is saved stays
	p = _open(&"run")
	p.pressed_button(&"new")
	await _go()
	_yes("새 게임 beside a saved run: it starts at once, and the saved one stays (slot %d)" % Save.slot, G.dir.phase != Director.Phase.IDLE and Save.slot == 2 and int(Save.slot_run(1).get("stage", 0)) == 17)
	_yes("... and the world is seen again", G.world.visible)
	p = _open(&"new")
	_yes("새 게임 in a finished land asks from where", p._mode == &"new" and p._b_yes.shown and p._b_yes_skip.shown)
	G.ui.on_back()
	_yes("... the back key: no", p._mode == &"home" and G.ui.screen == p)
	# taps
	p.t = 0.2
	p.lock_until = 0.0
	var tile: UiKit.Btn = p._b_lands[1]
	p.touch(0, tile.rect.get_center(), true)
	p.touch(0, tile.rect.get_center(), false)
	_yes("the second tap of a double tap changes no land", Save.land == 1)
	var door: UiKit.Btn = p._b_doors[5]
	p.touch(0, door.rect.get_center(), true)
	p.touch(0, door.rect.get_center(), false)
	_yes("... and opens no page", G.ui.screen == p)
	p.t = 1.0
	p.touch(0, door.rect.get_center(), true)
	p.touch(0, door.rect.get_center(), false)
	_yes("도감 opens", G.ui.screen != p)
	p = _open(&"two")
	p.t = 1.0
	_swipe(p, p._feet - Vector2(0.0, 150.0), Vector2(3.0, 2.0))
	_yes("a tap on the hero: his jobs", G.ui.screen != p if ResourceLoader.exists(String(Ui.META[&"jobs"])) else G.ui.screen == p)
	G.ui.go_title()


## Until the run is there that was asked for.
func _go() -> void:
	for i in 900:
		await get_tree().process_frame
		if G.dir.phase != Director.Phase.IDLE:
			return


## `sec` seconds of the figure `h`: [the frames in which he makes a gesture (or comes out of one), how many of them drew him, the frames in
## which he only breathes, how many drew him, and how often a second that is].
func _drawn(h: CanvasItem, sec: float, touched: bool) -> Array:
	var f := [0, 0]
	var n := [0, 0]
	var busy := [0]
	var count := func() -> void: n[busy[0]] += 1
	h.draw.connect(count)
	var calm := 0.0
	while sec > 0.0:
		G.ui._stir_at = G.rt if touched else -99.0
		busy[0] = 0 if h is HomeHero and (not h.act.is_empty() or h._blend < HomeHero.INTO) else 1
		var rt := G.rt
		await get_tree().process_frame
		var dt := h.get_process_delta_time() if h is HomeHero else G.rt - rt      # (with --fixed the pages have a clock of their own)
		f[busy[0]] += 1
		calm += dt * busy[0]
		sec -= dt
	h.draw.disconnect(count)
	return [f[0], n[0], f[1], n[1], snappedf(n[1] / maxf(calm, 0.001), 0.1)]


func _rest() -> void:
	Chars.choose(&"knight")
	var p := _open(&"two")
	for i in 900:
		await get_tree().process_frame
		if not G.ui.reading() and G.rt < G.ui._warm_at - 0.1 and p.t > 1.0:
			break
	var paths := (Ui.META.values() as Array) + [Ui.SKINS, Ui.PAUSE, Ui.AUGMENT, Ui.RESULT, Ui.REVIVE, Ui.AWAKEN]
	var left := paths.filter(func(f: String) -> bool: return not ResourceLoader.has_cached(f))
	_yes("left alone for a moment: every page a tap opens and those of a run are read (left: %s)" % [left], paths.size() > 12 and left.is_empty())
	var n := [0, 0]
	var on: Array[CanvasItem] = [p, p._scene]
	for i in 2:
		on[i].draw.connect(func() -> void: n[i] += 1)
	var at := G.t
	var d := await _drawn(p._hero, 5.0, true)
	_yes("touched a moment ago: he is drawn every frame (%s)" % [d], absi(d[0] - d[1]) <= 2 and absi(d[2] - d[3]) <= 2 and d[2] > 60)
	d = await _drawn(p._hero, 20.0, false)
	_yes("left alone: every frame of a gesture, some 15 times a second while he only breathes (%s)" % [d], d[0] > 20 and absi(d[0] - d[1]) <= 6 and d[4] > 12.0 and d[4] < 18.0)
	Save.saver = true
	d = await _drawn(p._hero, 12.0, false)
	Save.saver = false
	_yes("... some 10 times with 절전 (%s)" % [d], d[2] > 60 and d[4] > 8.0 and d[4] < 11.5)
	_yes("... in all that time the page is drawn %d times, the place %d, and the world behind stands" % n, n[0] == 0 and n[1] == 0 and G.t == at and G.world.paused)
	p._enter(&"settings")
	await _frames(40)
	d = await _drawn(p._hero, 2.0, true)
	_yes("under 설정 he is not drawn (%s)" % [d], d[1] + d[3] == 0)
	AppInfo.open(G.ui, p)
	await _frames(40)
	d = await _drawn(p._hero, 2.0, true)
	_yes("... nor under 앱 정보 (%s)" % [d], d[1] + d[3] == 0)
	p.over.close()
	p._enter(&"home")
	await _frames(4)
	d = await _drawn(p._hero, 2.0, true)
	_yes("... and goes on when they are closed (%s)" % [d], d[1] + d[3] >= d[0] + d[2] - 2)
	# away to another page and back: the same picture, not read again; a fight has none of it
	var tex: Texture2D = p._scene._pic.tex
	G.ui.open_page(&"quests")
	await _frames(3)
	_yes("another page: the scene is kept", Arena._last == tex)
	p = _open(&"two")
	_yes("back again: it is that one, and nothing else is held beside it", p._scene._pic.tex == tex and Arena._last == null)
	p = _open(&"two")
	JobDB._protos.clear()
	EnemyDB._cache.clear()
	await _frames(12)                                         # (the page has come)
	var moved := [0, 0]
	p._hero.draw.connect(func() -> void: moved[0 if G.ui.reading() else 1] += 1)
	var read := 0
	for i in 600:
		G.ui._stir_at = G.rt
		await get_tree().process_frame
		read += 1 if G.ui.reading() else 0
	_yes("he rests while scripts are read (%d frames, moved in %d), and goes on after" % [read, moved[0]], read > 5 and moved[0] <= 1 and moved[1] > 100)
	p.pressed_button(&"land1")
	p.pressed_button(&"land2")
	p.pressed_button(&"land1")
	await _frames(120)
	_yes("three taps on the lands: the last one counts, and one scene is held", p._scene._pic.tex != null and p._scene._pic.path == Arena.HOME % 1 and p._scene._was == null and p._scene._pic._on == "" and not p._scene.moving() and Arena._last == null)
	tex = null
	G.ui.start_game(1, 0, 1)
	await _frames(3)
	_yes("a fight: no scene is held", G.dir.phase != Director.Phase.IDLE and Arena._last == null and not ResourceLoader.has_cached(Arena.HOME % 1))
	G.dir._show_result()
	await _frames(60)
	d = await _drawn(G.ui.screen._fig, 2.0, true)
	_yes("the result of a run: his figure moves (%s)" % [d], d[2] > 20 and absi(d[2] - d[3]) <= 2)
	d = await _drawn(G.ui.screen._fig, 6.0, false)
	_yes("... and is drawn some 15 times a second when it is left lying there (%s)" % [d], d[2] > 60 and d[4] > 12.0 and d[4] < 18.0)
	G.ui.open_awaken(JobDB.create(&"knight"), func() -> void: pass)
	await _frames(90)
	d = await _drawn(G.ui.screen, 6.0, false)
	_yes("... so is the page that awakens him (%s)" % [d], d[2] > 60 and d[4] > 12.0 and d[4] < 18.0)
	G.ui.go_title()
