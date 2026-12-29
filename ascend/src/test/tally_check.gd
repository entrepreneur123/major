extends Node
## Dev tool: THE DAMAGE REPORT (src/game/tally.gd, src/ui/tally_rows.gd) against the health the enemies really lose.
##   HOME=<a throwaway folder> run.sh 300 --headless -- --savetest --fixed --play --bot --invincible --autopick=0.05 --seed=1 --stage=14 --job=knight --tool=tally_check
## Prints CHECK ok|FAIL <row> | <what>   and at the end   CHECK_SUM tally ok=.. fail=..
##   names    every key a row can have (18 jobs, 54 legacies, 144 traits, all prisms, all stat cards) has a name and a picture
##   hand     cases worked out by hand: +26 % attack alone, two boosters, crits, an execute, more than is left, a bomber
##   resume   a run that was left and taken up again keeps this round, the last one and the run (it goes through the
##            file: --savetest, and never with --nosave)
##   strip    the strip after a won round: a short tap opens the page and the game rests, a thumb that moves or stays walks
##   pages    (with --botui) from the cards and from the pause page into the report, into a card, and all the way back
##   runs     jobs with all their cards, awakened, in a real fight: the report's total = the health lost, to 0.5 %
##   cost     microseconds a hit, with the longest list of boosters
##   --tc-only=LIST   --tc-from=I --tc-n=N (runs: which of the 54 builds; default 0, 6)   --tc-len=SEC (12)   --tc-all (print every ok)
##   --tc-rows        print the rows of every run
##   --tc-build=JOB;CARDS;FORM;STAGE[+JOB;CARDS;FORM;STAGE..]   these builds instead of the 54
##   --tc-hurt        he is hit in them, and is never above 60 % health (what a card does with a blow that lands on him)

var _w: World
var _p: Player
var _d: Director
var _ok := 0
var _fail := 0
var _hp := {}                         # enemy instance id -> health at the end of the last frame
var _lost := 0.0
var _watch := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	_main.call_deferred()


func _main() -> void:
	await _fight()
	_w = G.world
	_p = _w.player
	_d = _w.director
	var only := String(G.args.get("tc-only", "")).split(",", false)
	for r: Array in [["names", _names], ["hand", _hand], ["resume", _resume], ["strip", _strip], ["pages", _pages], ["runs", _runs], ["cost", _cost]]:
		if only.is_empty() or String(r[0]) in only:
			await (r[1] as Callable).call()
	print("CHECK_SUM tally ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _yes(id: String, what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("tc-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", id, what])


func _near(id: String, what: String, got: float, want: float, tol: float = 0.002) -> void:
	_yes(id, "%s: %.4f, wanted %.4f" % [what, got, want], absf(got - want) <= tol)


func _fight() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame


func _start(job: StringName, grant: String, form: String = "", stage: int = 14) -> void:
	G.args["grant"] = grant
	if form != "":
		G.args["form"] = form
	else:
		G.args.erase("form")
	_d.start_job = job
	_d.start_stage = stage
	_d.start_run()
	if G.bot_node != null:
		G.bot_node.call(&"rewind")


# --- names -------------------------------------------------------------------------------------------------------

func _names() -> void:
	var keys: Array[String] = []
	for j: StringName in JobDB.PLAYABLE:
		for d: Dictionary in JobDB.proto(j).traits():
			keys.append("trait:%s:%s" % [j, d.id])
		for d: Dictionary in JobDB.proto(j).legacies():
			keys.append("legacy:%s:%s" % [j, d.id])
	for d: Dictionary in Prisms.LIST:
		keys.append("prism:%s" % d.id)
	for c: Dictionary in Deck.cards():
		keys.append("stat:%s" % c.id)
	keys.append("bomber")
	keys.append("awaken")
	var n := {}
	for k in keys:
		var it := TallyRows.item(StringName(k))
		n[it.kind] = int(n.get(it.kind, 0)) + 1
		if it.name == "" or not TallyRows.has_pic(it):
			_yes("names", "%s name='%s' picture=%s" % [k, it.name, TallyRows.has_pic(it)], false)
	_yes("names", "cards and marks that can have a row: %s" % str(n), n.get("trait") == 144 and n.get("legacy") == 54)
	for k: String in TallyRows.UNTOLD:
		_yes("names", "%s is a card (no number is given for it)" % k, k in keys)
	for d: Dictionary in [Tally.TAGS, Tally.MODS]:
		for t: StringName in d:
			var k := String(d[t])
			_yes("names", "%s -> %s" % [t, k], k in keys or k in ["basic", "skill", "own", "awaken"])
	var was := _p.job
	for j: StringName in JobDB.PLAYABLE:
		_p.job = JobDB.create(j)
		var said := PackedStringArray()
		var good := true
		for k: StringName in [Tally.BASIC, Tally.SKILL, Tally.OWN, Tally.AWAKEN]:
			var it := TallyRows.item(k)
			said.append(it.name)
			good = good and it.name != "" and it.name != "특성" and it.name != "스킬" and it.name != "각성" and TallyRows.has_pic(it)
		_yes("names", "%s: %s" % [j, ", ".join(said)], good)
	_p.job = was
	for r: Array in [[7.4, "7"], [999.6, "1,000"], [12345.0, "12,345"], [99999.0, "99,999"], [123456.0, "12.3만"], [12345678.0, "1235만"], [2.5e8, "2.5억"]]:
		_yes("names", "%s is written %s" % [r[0], TallyRows.num(r[0])], TallyRows.num(r[0]) == r[1])


# --- by hand -----------------------------------------------------------------------------------------------------

## One enemy with that much health, all others gone; the bot rests.
func _dummy(hp: float) -> Enemy:
	for e in _w.enemies.duplicate():
		if not e.dead:
			e.max_hp = 1.0e9
			e.hp = 1.0e9
			e.position = Vector2(4000.0, 4000.0)
	var e: Enemy = _w.spawn_enemy(&"slime", _p.position + Vector2(0.0, -300.0), {"instant": true})
	e.max_hp = 1.0e9 if hp <= 0.0 else hp
	e.hp = e.max_hp
	e.targetable = true
	return e


func _share(key: StringName) -> float:
	var all := Tally.total(Tally.now)
	return float(Tally.now.get(key, 0.0)) / all if all > 0.0 else 0.0


func _blow(e: Enemy, h: Hit) -> float:
	Tally.now.clear()
	var had := e.hp
	_w.hit_one(e, h)
	var all := Tally.total(Tally.now)
	return all - (had - maxf(e.hp, 0.0))


func _quiet_start(job: StringName, grant: String) -> void:
	_start(job, grant, "", 2)             # (round 2: nothing is his but the job and what is granted)
	await _fight()
	_w.paused = true                      # nothing moves: only the blows of the check land


func _hand() -> void:
	# +26 % attack alone: 26 / 126 of the damage
	await _quiet_start(&"knight", "")
	_p.stats.add(&"card_atk", &"atk", 0.26, "card")
	var e := _dummy(0.0)
	var h := Hit.make(&"basic", 1.0).with_tag(&"knight_1")
	h.can_crit = false
	_near("hand", "sum = health lost", _blow(e, h), 0.0, 0.01)
	_near("hand", "+26 % attack", _share(&"stat:atk"), 0.26 / 1.26)
	_near("hand", "the rest is the basic attack", _share(&"basic"), 1.0 / 1.26)
	# two boosters of one blow share by their logarithms, and whole it stays
	h = Hit.make(&"skill", 1.0).with_tag(&"knight_big")
	h.can_crit = false
	_p.stats.add(&"card_skill", &"skill_dmg", 0.4, "card")
	_blow(e, h)
	var extra := 1.0 - 1.0 / (1.26 * 1.4)
	_near("hand", "attack with skill damage", _share(&"stat:atk"), extra * log(1.26) / log(1.26 * 1.4))
	_near("hand", "skill damage with attack", _share(&"stat:skill"), extra * log(1.4) / log(1.26 * 1.4))
	_near("hand", "the skill's own", _share(&"skill"), 1.0 / (1.26 * 1.4))
	# a crit without a card for it is the basic attack's own; a crit damage card has what it adds
	h = Hit.make(&"basic", 1.0).with_tag(&"knight_1")
	h.force_crit = true
	_p.stats.remove(&"card_atk")
	_blow(e, h)
	_near("hand", "a crit of his own", _share(&"basic"), 1.0)
	_p.stats.add(&"card_x", &"crit_dmg", 0.5, "card")
	_blow(e, h.clone())
	var base := float(_p.stats.base.get(&"crit_dmg", 1.5))
	_near("hand", "+50 % crit damage", _share(&"stat:x"), (1.0 - 1.0 / (base + 0.5)) * log((base + 0.5) / base) / log(base + 0.5))
	_p.stats.remove(&"card_x")
	# more than is left is not damage
	e = _dummy(5.0)
	h = Hit.make(&"basic", 50.0).with_tag(&"knight_1")
	Tally.now.clear()
	_w.hit_one(e, h)
	_near("hand", "a blow of hundreds on 5 health", Tally.total(Tally.now), 5.0, 0.001)
	# a mark on the enemy (낚시꾼's sharp hook), the bomber
	e = _dummy(0.0)
	h = Hit.make(&"proc", 0.0, &"blast")
	h.amount = 30.0
	h.tag = &"bomber_blast"
	Tally.now.clear()
	e.apply_hit(h)
	_near("hand", "the bomber's blast is a row of its own", _share(&"bomber"), 1.0)
	_w.paused = false
	# an execute: what is left goes to the card that ends it
	await _quiet_start(&"knight", "prism:execute")
	e = _dummy(1000.0)
	e.hp = 60.0
	h = Hit.make(&"basic", 0.0).with_tag(&"knight_1")
	h.flat = 5.0
	h.can_crit = false
	Tally.now.clear()
	_w.hit_one(e, h)
	_yes("hand", "it fell", e.dead)
	_near("hand", "the prism that finishes: 55 of 60", _share(&"prism:execute"), 55.0 / 60.0)
	_near("hand", "all of the 60", Tally.total(Tally.now), 60.0, 0.001)
	_w.paused = false


	# the headsman's line: 15 % of its life, 20 % with the card
	await _quiet_start(&"axe", "trait:axe:early,trait:axe:elite")
	for r: Array in [[0.10, &"own"], [0.18, &"trait:axe:early"], [0.07, &"trait:axe:elite"]]:
		e = _dummy(1000.0)
		e.is_elite = r[1] == &"trait:axe:elite"
		e.hp = 1000.0 * float(r[0]) + 5.0
		h = Hit.make(&"basic", 0.0).with_tag(&"axe_1")
		h.flat = 5.0
		h.can_crit = false
		Tally.now.clear()
		_w.hit_one(e, h)
		_near("hand", "at %d %% it falls to %s" % [int(r[0] * 100.0), r[1]], Tally.now.get(r[1], 0.0), 1000.0 * float(r[0]), 0.1)
	_w.paused = false
	# a crit that is certain only because of a card: the card's, as far as it would not have been one anyway
	await _quiet_start(&"ninja", "trait:ninja:smoke")
	e = _dummy(0.0)
	_p.job.call("_on_hurt_smoke", null)
	h = Hit.make(&"basic", 1.0).with_tag(&"ninja_b1")
	h.swing_id = _p.begin_swing(h.tag)
	_blow(e, h)
	var luck := _p.stats.get_stat(&"crit")
	var x := _p.stats.get_stat(&"crit_dmg")
	_near("hand", "연막's crit (his chance is %.2f, crits x %.2f)" % [luck, x], _share(&"trait:ninja:smoke"), (1.0 - 1.0 / x) * (1.0 - luck))
	_w.paused = false


# --- leaving and coming back ----------------------------------------------------------------------------------------

func _resume() -> void:
	_start(&"chain", "trait:chain:heavy,stat:atk:1,prism:thunder,legacy:ninja:mark", "", 8)
	await _fight()
	# one whole round, so that there is a last one
	var n := _d.stage
	while _d.stage == n:
		if _d.phase == Director.Phase.FIGHT and _d.stage_time > 4.0:
			for e in _w.enemies.duplicate():
				if not e.dead:
					_w.hit_one(e, Hit.make(&"basic", 400.0).with_tag(&"chain_1"))
		await get_tree().process_frame
	_yes("resume", "the round that ended is the one shown until the next blow", Tally.round_now() == n and Tally.total(Tally.of_round()) > 0.0)
	await _fight()
	var till := G.t + 3.0
	while G.t < till and _d.phase == Director.Phase.FIGHT:
		await get_tree().process_frame
	var a := [Tally.stage, Tally.pack(), Tally.total(Tally.now), Tally.total(Tally.of_run()), _d.phase]
	_yes("resume", "something is in every part: now %.0f, last %.0f, run %.0f" % [a[2], Tally.total(Tally.last), a[3]], a[2] > 0.0 and Tally.total(Tally.last) > 0.0 and a[3] > a[2])
	_d.save_on_leave()
	_d.to_title()
	Save._load_run()                      # what a fresh start of the app reads
	_yes("resume", "the title holds nothing", Tally.total(Tally.of_run()) == 0.0)
	_yes("resume", "the run is taken up again", _d.resume_run())
	_yes("resume", "in the fight it was left in", _d.phase == Director.Phase.FIGHT and Tally.stage == a[0])
	_yes("resume", "this round, the last and the run are what they were", Tally.pack() == a[1])
	# left again when the round is won: the next one opens, and this one has gone into the run
	while _d.phase == Director.Phase.FIGHT:
		for e in _w.enemies.duplicate():
			if not e.dead:
				_w.hit_one(e, Hit.make(&"basic", 400.0).with_tag(&"chain_1"))
		await get_tree().process_frame
	var round_sum := Tally.total(Tally.now)
	var run_sum := Tally.total(Tally.of_run())
	n = _d.stage
	_d.save_on_leave()
	_d.to_title()
	Save._load_run()
	_yes("resume", "left in the clear beat, taken up at the next round", _d.resume_run() and _d.stage == n + 1)
	_near("resume", "the last round is there", Tally.total(Tally.of_round()), round_sum, 0.2)
	_near("resume", "and the run", Tally.total(Tally.of_run()), run_sum, 0.5)
	_yes("resume", "it is shown as round %d" % n, Tally.round_now() == n)
	# a run from before some cards were taken out: their rows stand under the cards that took their place, as those cards do
	Tally.unpack({"stage": n, "now": {"stat:combo": 5.0, "basic": 1.0}, "past": {"stat:leech_big": 2.0, "stat:leech": 1.0, "stat:ranged": 6.0, "prism:rift": 4.0}})
	_yes("resume", "rows of cards that are gone: %s" % str(Tally.of_run()),
		Tally.of_run() == {&"basic": 1.0, &"stat:skill": 5.0, &"stat:leech": 3.0, &"stat:windup": 6.0, &"prism:focus": 4.0})
	for old: Dictionary in [Perks.RENAMED, Prisms.RENAMED]:
		for id: StringName in old:
			Tally.unpack({"stage": n, "now": {("stat:" if old == Perks.RENAMED else "prism:") + String(id): 5.0}})
			for k: StringName in Tally.now:
				_yes("resume", "%s has a name now: %s" % [id, k], TallyRows.item(k).name != "" and TallyRows.has_pic(TallyRows.item(k)))
	_d.to_title()
	Save.clear_run()


# --- the strip and the finger ----------------------------------------------------------------------------------------

func _finger(at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.position = at
	ev.pressed = down
	G.ui._input(ev)
	G.ui.pad._input(ev)


func _slide(at: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 3
	ev.position = at
	G.ui._input(ev)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## A round is won; the hero stands well away from the strip.
func _won() -> TallyStrip:
	_start(&"knight", "", "", 3)           # (an odd round: no cards after it)
	await _fight()
	_p.position = Vector2(0.0, -300.0)
	while _d.phase == Director.Phase.FIGHT:
		for e in _w.enemies.duplicate():
			if not e.dead:
				_w.hit_one(e, Hit.make(&"basic", 400.0).with_tag(&"knight_1"))
		await get_tree().process_frame
	var s: TallyStrip = G.ui.tally
	var n := 0
	while s._k < 1.0 and n < 90:
		_p.position = Vector2(0.0, -300.0)
		await get_tree().process_frame
		n += 1
	_yes("strip", "it is there %d frames after the last blow" % n, s._k >= 1.0 and s.visible)
	return s


func _strip() -> void:
	var pad: Control = G.ui.pad
	var s := await _won()
	var at := s._rect.get_center()
	_yes("strip", "%s: over the buttons, not on them" % s._rect, s._rect.end.y <= (pad.call("buttons_rect") as Rect2).position.y + 1.0)
	# a short tap
	_finger(at, true)
	await _frames(3)
	_finger(at, false)
	await _frames(2)
	_yes("strip", "a tap opens the page", G.ui.screen is TallyPage)
	_yes("strip", "the world rests under it", _w.paused)
	_yes("strip", "the thumb walks nowhere", not pad.call("stick_active"))
	var ph := _d.phase
	var t := G.t
	await _frames(40)
	_yes("strip", "nothing goes on under it", _d.phase == ph and G.t == t)
	if G.ui.screen is TallyPage:
		G.ui.screen.pressed_button(&"close")
	await _frames(30)
	_yes("strip", "closed: the game goes on", G.ui.screen == null and not _w.paused and G.t > t)
	# a thumb that moves
	s = await _won()
	_finger(at, true)
	await _frames(2)
	_yes("strip", "a finger just down is not yet the stick's", not pad.call("stick_active"))
	_slide(at + Vector2(9.0, 0.0))
	_slide(at + Vector2(70.0, 0.0))
	await _frames(2)
	_yes("strip", "a finger that slides is the stick's, from where it came down", pad.call("stick_active") and Pad.touch_stick.x > 0.5)
	_finger(at + Vector2(70.0, 0.0), false)
	await _frames(2)
	_yes("strip", "... and opens nothing", G.ui.screen == null and not pad.call("stick_active"))
	# a thumb that rests
	s = await _won()
	_finger(at, true)
	await _frames(20)
	_yes("strip", "a finger that stays is the stick's", pad.call("stick_active"))
	_finger(at, false)
	await _frames(2)
	_yes("strip", "... and opens nothing", G.ui.screen == null)
	# a finger that comes down in its last moment
	s = await _won()
	_finger(at, true)
	s._on = false
	await _frames(9)
	_yes("strip", "it goes while a finger is on it: the finger is the stick's", not s.visible and pad.call("stick_active"))
	_finger(at, false)
	await _frames(2)
	_yes("strip", "... and opens nothing", G.ui.screen == null)
	# the hero walks where it is
	s = await _won()
	_p.position = Cfg.to_world(s._rect.get_center() + Vector2(0.0, 30.0))
	var seen := 0
	for i in 12:
		await get_tree().process_frame
		seen += 1 if i > 7 and s._k > 0.0 else 0
	_yes("strip", "it is away where he stands", seen == 0)


# --- in and out of the page ------------------------------------------------------------------------------------------

func _tap(at: Vector2) -> void:
	_finger(at, true)
	await _frames(2)
	_finger(at, false)
	await _frames(20)


## From the open screen: its 딜량 button, a card's row, back, back.
func _round_trip(id: String) -> void:
	var host: UiScreen = G.ui.screen
	var b: UiKit.Btn = null
	for x: UiKit.Btn in host.buttons:
		if x.id == &"tally":
			b = x
	_yes(id, "the button is there", b != null and b.shown)
	await _tap(b.rect.get_center())
	var page := G.ui._top() as TallyPage
	_yes(id, "the report lies over it", page != null and page != host and G.ui.screen == host)
	if page == null:
		return
	await _tap(page._b_run.rect.get_center())
	_yes(id, "the whole run", page._run)
	var i := 0
	while i < page._rows.size() and not page._rows[i].owned:
		i += 1
	if i < page._rows.size() and TallyPage.ROW * (i + 1) < page._list.size.y:
		await _tap(page._list.position + Vector2(200.0, TallyPage.ROW * (i + 0.5)))
		_yes(id, "a tap on %s opens the card" % page._rows[i].it.name, G.ui._top() is PickDetail)
		G.ui.on_back()
		await _frames(20)
	else:
		_yes(id, "a card's row to tap", false)
	_yes(id, "back at the report", G.ui._top() == page)
	await _tap(page._b_close.rect.get_center())
	_yes(id, "back where it was opened", G.ui._top() == host)


func _pages() -> void:
	G.args["autopick"] = "600"
	_start(&"mage", "trait:mage:hop,stat:atk:2,stat:crit:1", "fire", 14)
	await _fight()
	var till := G.t + 4.0
	while G.t < till and _d.phase == Director.Phase.FIGHT:
		await get_tree().process_frame
	G.ui.open_pause()
	await _frames(40)
	await _round_trip("pause")
	G.ui.resume()
	await _frames(20)
	while _d.phase != Director.Phase.AUGMENT:
		for e in _w.enemies.duplicate():
			if not e.dead:
				_w.hit_one(e, Hit.make(&"basic", 400.0).with_tag(&"mage_b1"))
		await get_tree().process_frame
	while G.ui.screen == null:
		await get_tree().process_frame
	await _frames(60)
	await _round_trip("cards")
	_d.set("_auto_at", G.rt)
	var n := 0
	while _d.phase != Director.Phase.FIGHT and n < 600:
		await get_tree().process_frame
		n += 1
	_yes("cards", "a card is taken and the next round is fought", _d.phase == Director.Phase.FIGHT and _d.stage == 15)


# --- real fights ----------------------------------------------------------------------------------------------------

func _process(_dt: float) -> void:
	if not _watch or _w == null:
		return
	if G.args.has("tc-hurt") and not _p.dead:
		_p.hp = _p.max_hp * 0.6
	var seen := {}
	for e in _w.enemies:
		var id := e.get_instance_id()
		seen[id] = true
		var had: float = _hp.get(id, e.max_hp)
		if had <= 0.0:
			continue
		# (a bomber that goes off by itself takes its own health with it: nobody's damage)
		if e.dead and e.kind == &"bomber" and e.state == &"boom" and (e.last_hit == null or not e.last_hit.killed):
			_hp[id] = 0.0
			continue
		_lost += had - maxf(e.hp, 0.0)
		_hp[id] = maxf(e.hp, 0.0)
	for id: int in _hp:
		if not seen.has(id) and float(_hp[id]) > 0.0:
			_lost += float(_hp[id])          # felled and gone within one frame
			_hp[id] = 0.0


func _builds() -> Array:
	var out := []
	var toys: Array[String] = []
	for c: Dictionary in Deck.cards():
		toys.append("stat:%s:1" % c.id)
	var jobs: Array = JobDB.PLAYABLE
	var k := 0
	for a in 3:
		for ji in jobs.size():
			var j: StringName = jobs[ji]
			var other: StringName = jobs[(ji + 1 + a * 5) % jobs.size()]
			var g := PackedStringArray()
			for t: Dictionary in JobDB.proto(j).traits():
				g.append("trait:%s:%s" % [j, t.id])
			g.append("legacy:%s:%s" % [other, (JobDB.proto(other).legacies()[a] as Dictionary).id])
			for q in 3:
				g.append("prism:%s" % Prisms.LIST[(k * 3 + q) % Prisms.LIST.size()].id)
			for q in 6:
				g.append(toys[(k * 6 + q) % toys.size()])
			g.append("stat:atk:1")
			g.append("stat:crit:1")
			var forms: Array = JobDB.proto(j).awaken_forms()
			out.append([j, ",".join(g), "" if forms.is_empty() else String(forms[a % forms.size()].id), 9 if a == 1 else 14])
			k += 1
	return out


func _runs() -> void:
	var all := _builds()
	if G.args.has("tc-build"):
		all = []
		for s in String(G.args["tc-build"]).split("+"):
			var b := s.split(";")
			all.append([StringName(b[0]), b[1], b[2], int(b[3])])
	var from := int(G.args.get("tc-from", "0"))
	var till := mini(from + int(G.args.get("tc-n", "6")), all.size())
	var worst := 0.0
	var had := {}
	for i in range(from, till):
		var b: Array = all[i]
		_watch = false
		_start(b[0], b[1], b[2], b[3])
		_hp.clear()
		_lost = 0.0
		_watch = true
		var end := G.t + float(G.args.get("tc-len", "12"))
		while G.t < end and _d.phase != Director.Phase.DEAD:
			await get_tree().process_frame
		_watch = false
		var rows := Tally.of_run()
		var sum := Tally.total(rows)
		var off := absf(sum - _lost) / maxf(_lost, 1.0)
		worst = maxf(worst, off)
		_yes("runs", "%d %s stage %d%s: report %.1f, lost %.1f (%.3f %%), %d rows" % [i, b[0], b[3], " awakened" if _p.awakened else "", sum, _lost, off * 100.0, rows.size()],
			_lost > 100.0 and off <= 0.005)
		var parts := 0.0
		var good := true
		var said := PackedStringArray()
		for r in TallyRows.of(rows):
			parts += r.part
			good = good and r.dmg >= 0.0 and r.it.name != "" and TallyRows.has_pic(r.it)
			if not (String(r.key) in ["basic", "skill", "own", "awaken", "bomber"]) and not r.owned:
				good = false
				said.append("(NOT OWNED %s)" % r.key)
			had[String(r.key)] = float(had.get(String(r.key), 0.0)) + r.dmg
			said.append("%s %.1f" % [r.key, r.part * 100.0])
		_yes("runs", "%d %s: the shares make %.3f %%, every row has a name, a picture and an owner %s" % [i, b[0], parts * 100.0, "" if good else str(said)], absf(parts - 1.0) < 0.0005 and good)
		if G.args.has("tc-rows"):
			print("ROWS %d %s%s | %s" % [i, b[0], " " + b[2] if b[2] != "" else "", ", ".join(said)])
	print("RUNS %d builds, the worst is %.4f %% off, %d different rows seen" % [till - from, worst * 100.0, had.size()])


# --- cost -----------------------------------------------------------------------------------------------------------

func _cost() -> void:
	await _quiet_start(&"knight", "prism:finisher,stat:near:1,stat:atk:1,stat:crit:1,stat:crit:1,stat:rps:1,stat:three:1,trait:knight:counter")
	var e := _dummy(0.0)
	e.add_vuln(&"fisher_hook", 0.2, 1000.0) if e.has_method(&"add_vuln") else null
	const N := 4000
	var h := Hit.make(&"basic", 1.0).with_tag(&"knight_1")
	h.amount = 20.0
	h.crit = true
	Tally.made(h, &"trait:knight:bash", 1.5)
	var t0 := Time.get_ticks_usec()
	for i in N:
		Tally.more(h, &"stat:near", 1.2)
		Tally.more(h, &"stat:three", 1.3)
		Tally.hit(h, e, 20.0)
	var rich := float(Time.get_ticks_usec() - t0) / N
	h = Hit.make(&"basic", 1.0).with_tag(&"knight_1")
	h.amount = 20.0
	t0 = Time.get_ticks_usec()
	for i in N:
		Tally.hit(h, e, 20.0)
	var plain := float(Time.get_ticks_usec() - t0) / N
	h = Hit.make(&"basic", 1.0).with_tag(&"knight_1")
	h.can_crit = false
	t0 = Time.get_ticks_usec()
	for i in 200:
		_w._resolve(e, h, 1)
	var whole := float(Time.get_ticks_usec() - t0) / 200.0
	print("COST a hit with every kind of booster %.1f us, a plain one %.1f us, the whole of World._resolve %.0f us; 22 hits a second = %.2f ms a second" % [rich, plain, whole, rich * 22.0 / 1000.0])
	_yes("cost", "under 0.1 ms a hit on this machine", rich < 100.0)
	_w.paused = false
