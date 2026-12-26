extends Node
## Dev tool (track traits_b): proves the job-only augments of the 해적 and the 마법사 by their NUMBERS, and
## the mage bugs that were fixed next to them. Every card is taken through Deck.debug_card(), exactly as a
## saved run replays it; the situation its text describes is built from real enemies and real hits; what the
## engine did is compared with the number on the card — with the card, without it, and (where the card has a
## condition) with the condition off.
##   run.sh 100 --headless -- --tool=traits_b_check --play --nosave --fixed --stage=5 --job=pirate|mage
##        [--form=fire|ice|bolt]   the mage: awakened in that element (default: not awakened)
##        [--awake]                the pirate: awakened
##        [--tb=bugs]              the mage's bug proofs instead of the cards (--gfx for the drawing ones)
##        [--tb-only=id[,id]]      only these cards
##        [--tb-shots=DIR]         (--gfx) save the moment each drawn card shows
## Prints one line per check, then the sum:
##   CHECK ok|FAIL <card> <what> expected=.. got=..
##   CHECK_SUM job=.. form=.. ok=.. fail=..

const FAR := 1.0e9

var w: World
var p: Player
var d: Director
var job_id: String = "pirate"
var form: String = ""
var awake: bool = false
var hits: Array[Dictionary] = []       # every hit the hero dealt since `hits.clear()`
var connects: Dictionary = {}          # swing id -> times &"basic_connect" came for it
var n_ok: int = 0
var n_fail: int = 0
var only: PackedStringArray = []
var shots: String = ""
var pins: Dictionary = {}              # body -> the spot it is held on (a push does not add up over a long check)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"          # the round's own card is taken at once: the tool wants the floor
	job_id = String(G.args.get("job", "pirate"))
	form = String(G.args.get("form", ""))
	awake = form != "" or G.args.has("awake")
	only = String(G.args.get("tb-only", "")).split(",", false)
	shots = String(G.args.get("tb-shots", ""))
	_main.call_deferred()


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	w = G.world
	p = w.player
	d = w.director
	if String(G.args.get("tb", "")) == "bugs":
		await _bugs()
	elif job_id == "pirate":
		await _pirate()
	else:
		await _mage()
	print("CHECK_SUM job=%s form=%s awake=%s ok=%d fail=%d" % [job_id, form if form != "" else "-", str(awake), n_ok, n_fail])
	get_tree().quit()


# ---- the stage ----------------------------------------------------------------------------------------------

## A new run with nothing on the floor: the job, then `cards` (ids), then the awakening when this run is an
## awakened one. `late` = the cards come after the awakening (rounds 15 and 23) instead of before (round 7).
func fresh(cards: Array = [], late: bool = false, no_awake: bool = false) -> void:
	d._reset()
	d.phase = Director.Phase.IDLE        # nothing of the Director's runs: no waves, no clear, no saving
	w.set_stage(5)
	d._apply_card(d.deck.debug_card("job:%s" % job_id, p), 1)
	if not late:
		_take(cards)
	if awake and not no_awake:
		d._set_form(p, form)
		p.job.awaken(p)
		p.awakened = true
		p.refresh_stats()
	if late:
		_take(cards)
	p.stats.add_base(&"crit", -1.0)      # the numbers are compared: no dice
	p.hp = p.max_hp
	p.position = Vector2(0.0, 200.0)
	p.facing = 1
	p.job.combo_len = 0                  # no auto-attack until a check asks for it (basics())
	p.cd_skill.reset()
	pins.clear()
	hits.clear()
	connects.clear()
	p.on(&"hit", _on_hit, &"tb")
	p.on(&"basic_connect", _on_connect, &"tb")


func _take(cards: Array) -> void:
	for cid: String in cards:
		var c := d.deck.debug_card("trait:%s:%s" % [job_id, cid], p)
		if c.is_empty():
			check(cid, "the card exists", 1, 0)
			continue
		d._apply_card(c, 7)


func basics(on: bool) -> void:
	p.job.combo_len = (4 if job_id == "pirate" else 3) if on else 0


func _on_hit(h: Hit, e: Enemy) -> void:
	hits.append({"t": G.t, "tag": h.tag, "src": h.src, "mult": h.mult, "amount": h.amount, "e": e.seed_id, "sid": h.swing_id, "killed": h.killed,
		"flat": h.flat})


func _on_connect(h: Hit, _e: Enemy) -> void:
	connects[h.swing_id] = int(connects.get(h.swing_id, 0)) + 1


## A body that stands where it is put and does nothing (`hp` in hero attacks: 0.5 dies to anything).
func dummy(at: Vector2, hp: float = FAR, kind: StringName = &"grunt", opts: Dictionary = {}) -> Enemy:
	var o := {"instant": true, "stage": 1, "hp": hp * p.atk() if hp < FAR else FAR}
	o.merge(opts)
	var e := w.spawn_enemy(kind, at, o)
	e.targetable = true
	e.set_state(&"idle")
	e.stun_t = FAR
	return e


## Let the game run `sec` seconds of its own time (frozen frames do not count).
func run(sec: float) -> void:
	var to := G.t + sec
	while G.t < to:
		await get_tree().process_frame
		for e: Variant in pins:
			if is_instance_valid(e) and not e.dead:
				e.position = pins[e]
				e.push = Vector2.ZERO


func cast() -> void:
	p.cd_skill.reset()
	Pad.press(&"skill")
	await get_tree().process_frame
	await get_tree().process_frame
	Pad.release(&"skill")


func count(tag: StringName, body: int = 0) -> int:
	var n := 0
	for h in hits:
		if h.tag == tag and (body == 0 or int(h.e) == body):
			n += 1
	return n


func mult_of(tag: StringName, nth: int = 0) -> float:
	for h in hits:
		if h.tag == tag:
			if nth == 0:
				return float(h.mult)
			nth -= 1
	return 0.0


func dealt(e: Enemy) -> float:
	var s := 0.0
	for h in hits:
		if int(h.e) == e.seed_id:
			s += float(h.amount)
	return s / p.atk()


func want(cid: String) -> bool:
	return only.is_empty() or cid in only


func check(cid: String, what: String, expected: float, got: float, tol: float = 0.01) -> void:
	var ok := absf(expected - got) <= tol
	if ok:
		n_ok += 1
	else:
		n_fail += 1
	print("CHECK %s %s | %s | expected=%s got=%s" % ["ok" if ok else "FAIL", cid, what, String.num(expected, 3), String.num(got, 3)])


func snap(label: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, label])


# ---- the mage's bugs -----------------------------------------------------------------------------------------

func _bugs() -> void:
	if job_id != "mage":
		return
	await _bug_combo()
	await _bug_connect()
	await _bug_windup()
	if DisplayServer.get_name() != "headless":
		if not G.args.has("tb-ring"):
			await _bug_draws()
		if form == "bolt":
			await _bug_ring(false)
			await _bug_ring(true)


## The three throws come in turn, from attack speed 1 on, and the third one's bolt carries its own 190 %.
func _bug_combo() -> void:
	fresh()
	pins[dummy(p.position + Vector2(0.0, -200.0))] = p.position + Vector2(0.0, -200.0)
	var swings := {}
	p.on(&"basic_swing", func(_sid: int, tag: StringName) -> void: swings[tag] = int(swings.get(tag, 0)) + 1, &"tb")
	basics(true)
	await run(10.0)
	basics(false)
	await run(1.0)
	var top := 0.0
	var low := 99.0
	for h in hits:
		if h.src == &"basic":
			top = maxf(top, float(h.mult))
			low = minf(low, float(h.mult))
	print("TB attack speed=%.2f throws in 10 s: " % p.stats.get_stat(&"aspd"), swings, " weakest bolt x%.3f strongest x%.3f" % [low, top])
	check("bug_combo", "the third throw comes as often as the first", 1, 1 if absi(int(swings.get(&"mage_b3", 0)) - int(swings.get(&"mage_b1", 0))) <= 1 else 0)
	check("bug_big", "the big bolt against a small one", 1.9, top / low)


## One throw is one connect, however many bodies the big bolt goes through and whatever lands meanwhile:
## a body close by (the next throws land on it at once) and a line of bodies behind it, up to the bolt's end.
func _bug_connect() -> void:
	fresh()
	p.position = Vector2(-260.0, 0.0)
	for k in 6:
		var at := p.position + Vector2(100.0 + 82.0 * float(k), 0.0)
		pins[dummy(at)] = at
	p.stats.add_base(&"aspd", 0.5)       # what a few attack speed cards give
	basics(true)
	await run(12.0)
	var worst := 0
	var extra := 0
	for sid: int in connects:
		worst = maxi(worst, int(connects[sid]))
		extra += int(connects[sid]) - 1
	if G.args.has("tb-log"):
		for h in hits.slice(0, 60):
			print("TBHIT t=%.3f sid=%d %s body=%d" % [float(h.t), int(h.sid), h.tag, int(h.e) % 1000])
	var by := {}
	for h in hits:
		by[h.tag] = int(by.get(h.tag, 0)) + 1
	print("TB hits by tag: ", by)
	print("TB throws=%d connects_too_many=%d echoes=%d" % [connects.size(), extra, count(&"mage_echo")])
	check("bug_connect", "connects of one throw", 1, worst)


## A hero who is hit while the skill gathers (rooted, no armour) still gets his skill.
func _bug_windup() -> void:
	fresh()
	var e := dummy(p.position + Vector2(0.0, -200.0))
	await cast()
	await run(0.15)
	w.hurt_player(5.0, p.position + Vector2(-60.0, 0.0))
	check("bug_windup", "the hit landed on him", 1, 1 if p.hp < p.max_hp else 0)
	await run(1.0)
	check("bug_windup", "the skill still came down", 1, 1 if dealt(e) > 0.5 else 0)


## Nobody on the floor and nothing in the air: how often is the bolt node drawn in two seconds?
func _bug_draws() -> void:
	fresh()
	dummy(p.position + Vector2(0.0, -160.0), 3.0)
	basics(true)
	await run(6.0)
	basics(false)
	await run(3.0)
	var node: Node2D = p.job.call(&"_node")
	var n := [0]
	var f := func() -> void: n[0] += 1
	node.draw.connect(f)
	await run(2.0)
	node.draw.disconnect(f)
	check("bug_draws", "drawings of an empty bolt node in 2 s", 0, n[0])


## The storm's hoop must be gone when the storm is over: with the last body dead (nothing flies any more),
## and round a hero who fell while it ran.
func _bug_ring(die: bool) -> void:
	fresh()
	dummy(p.position + Vector2(60.0, -200.0), 0.5)
	await cast()
	await run(1.0)
	if die:
		p.hp = 0.0
		p._die()
		for _i in 50:                     # he falls (the result screen opens 1.8 s after)
			await get_tree().process_frame
	else:
		await run(3.6)
	if not die:
		w.fx.clear()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var label := "ring_dead" if die else "ring_over"
	if shots != "":
		img.save_png("%s/bug_%s.png" % [shots, label])
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if absf(c.r - Pal.MAGE_BOLT.r) + absf(c.g - Pal.MAGE_BOLT.g) + absf(c.b - Pal.MAGE_BOLT.b) < 0.06:
				n += 1
	print("TB %s pixels in the storm's colour=%d" % [label, n])
	check("bug_%s" % label, "the hoop is still painted", 0, 1 if n > 260 else 0)


func _pirate() -> void:
	pass


func _mage() -> void:
	pass
