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
##        [--tb=power]             how strong is each card: a crowd that is filled up again, 40 s each, next
##                                 to ordinary cards and prisms ([--tb-only=] picks the cards)
##        [--tb=look]              (--gfx, --tb-shots=DIR) every drawn card staged, its moments saved
##        [--tb-resume]            the same checks on a RESUMED run: every situation is rebuilt by
##                                 Director.resume_run() from the picks a save holds
##        [--tb-only=id[,id]]      only these cards
##        [--tb-shots=DIR]         (--gfx) save the moment each drawn card shows
## Prints one line per check, then the sum:
##   CHECK ok|FAIL <card> <what> expected=.. got=..
##   CHECK_SUM job=.. form=.. ok=.. fail=..

const Mage := preload("res://src/jobs/mage.gd")
const Fire := preload("res://src/jobs/mage_fire.gd")
const Ice := preload("res://src/jobs/mage_ice.gd")
const Bolt := preload("res://src/jobs/mage_bolt.gd")
const Pirate := preload("res://src/jobs/pirate.gd")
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
	elif String(G.args.get("tb", "")) == "power":
		await _power()
	elif String(G.args.get("tb", "")) == "look":
		if job_id == "pirate":
			await _look_pirate()
		else:
			await _look_mage()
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
	if G.args.has("tb-resume"):
		_from_save(cards, late, no_awake)
	else:
		_live(cards, late, no_awake)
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


func _live(cards: Array, late: bool, no_awake: bool) -> void:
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


## The same hero out of a save: its list of picks goes through Director.resume_run() (nothing is written).
func _from_save(cards: Array, late: bool, no_awake: bool) -> void:
	var ids: Array = ["job:%s" % job_id]
	var at: Array = [1]
	for cid: String in cards:
		ids.append(cid if cid.contains(":") else "trait:%s:%s" % [job_id, cid])
		at.append(15 if late else 7)
	if awake and not no_awake:
		var k := 1 if late else ids.size()
		ids.insert(k, "awaken:%s" % form if form != "" else "awaken")
		at.insert(k, 13)
	Save.run = {"picks": ids, "pick_stage": at, "stage": 16, "seed": G.seed_base, "hp": 1.0, "picked": true}
	if not d.resume_run():
		check("resume", "the save came back (%s)" % str(ids), 1, 0)
	Save.run = {}
	if p.awakened != (awake and not no_awake) or p.job.traits_on.size() != cards.filter(func(c: String) -> bool: return not c.contains(":")).size():
		check("resume", "awakening and cards came back (%s)" % str(ids), 1, 0)
	d._end_hold()                        # the round's start beat holds him: let him go
	d.phase = Director.Phase.IDLE        # and from here on as above: an empty floor
	if d.round_show != null:
		d.round_show.reset()
	p.cancel_action()
	p.input_locked = false
	p.invuln_until = 0.0
	w.clear_all()
	w.fx.clear()
	w.set_stage(5)


func _take(cards: Array) -> void:
	for cid: String in cards:
		var c := d.deck.debug_card(cid if cid.contains(":") else "trait:%s:%s" % [job_id, cid], p)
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
	check("bug_big", "the big bolt against a small one", Mage.B_MULT[2] / Mage.B_MULT[0], top / low)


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


# ---- how strong is a card ------------------------------------------------------------------------------------

## The same crowd for every card: eight bodies of 6 hero attacks on fixed spots round him, each filled up
## again 0.5 s after it fell; he stands, attacks and casts whenever he can. Prints the damage per second (in
## his own attack before the cards, so a card that raises the attack counts) and the kills.
func _power() -> void:
	var list: Array[String] = [""]
	for t: Dictionary in p.job.traits():
		list.append(String(t.id))
	list.append_array(["stat:atk:2", "stat:aspd:2", "stat:skill:2", "prism:twin", "prism:overload"])
	var base_one := 0.0
	var base_many := 0.0
	for cid in list:
		if cid != "" and not want(cid):
			continue
		var one := await _fight(cid, false)
		var many := await _fight(cid, true)
		if cid == "":
			base_one = one.x
			base_many = many.x
		print("POWER %-16s one %.2f (%+.0f%%)  crowd %.2f (%+.0f%%)  kills %d  %s" % [cid if cid != "" else "none", one.x, (one.x / base_one - 1.0) * 100.0, many.x, (many.x / base_many - 1.0) * 100.0, int(many.y), _by_tag()])


func _by_tag() -> String:
	var by := {}
	for h in hits:
		by[h.tag] = int(by.get(h.tag, 0)) + 1
	return str(by)


func _fight(cid: String, crowd: bool) -> Vector2:
	fresh([cid] if cid != "" else [], awake)
	seed(5)
	G.rng.seed = 77
	var atk0 := float(p.stats.base[&"atk"])
	p.position = Vector2(0.0, 100.0)
	var spots: Array[Vector2] = []
	if crowd:
		for k in 8:
			spots.append(p.position + Vector2.from_angle(TAU * (float(k) + 0.3) / 8.0) * (80.0 if k % 2 == 0 else 180.0))
	else:
		spots.append(p.position + Vector2(80.0, 0.0))
	var who: Array[Enemy] = []
	var back: Array[float] = []
	for q in spots:
		who.append(dummy(q, 6.0 if crowd else FAR))
		back.append(0.0)
		pins[who[-1]] = q
	basics(true)
	var to := G.t + 40.0
	var fell := 0
	while G.t < to:
		await get_tree().process_frame
		p.hp = p.max_hp
		if p.cd_skill.ready():
			Pad.press(&"skill")
		else:
			Pad.release(&"skill")
		for k in who.size():
			var e: Variant = who[k]
			var gone: bool = not is_instance_valid(e) or e.dead
			if gone and back[k] == 0.0:
				fell += 1
				back[k] = G.t + 0.5
				pins.erase(e)
			elif gone and G.t >= back[k]:
				back[k] = 0.0
				who[k] = dummy(spots[k], 6.0)
				pins[who[k]] = spots[k]
			elif not gone:
				e.position = spots[k]
				e.push = Vector2.ZERO
	Pad.release(&"skill")
	basics(false)
	var sum := 0.0
	for h in hits:
		sum += float(h.amount)
	return Vector2(sum / atk0 / 40.0, fell)


# ---- 해적 ----------------------------------------------------------------------------------------------------

## The combo's step `step` (0..3), once, at whatever stands there.
func swing(step: int) -> void:
	p.start_action(p.job.basic(p, step))
	await get_tree().process_frame


func _pirate() -> void:
	for late in ([false, true] if awake else [false]):
		print("--- cards taken %s the awakening" % ("after" if late else "before") if awake else "--- not awakened")
		if want("twin_keg"):
			await _p_twin_keg(late)
		if want("double_shot"):
			await _p_double_shot(late)
		if want("strong_powder"):
			await _p_strong_powder(late)
		if want("wide_pop"):
			await _p_wide_pop(late)
		if want("steady"):
			await _p_steady(late)
		if want("rum"):
			await _p_rum(late)
		if want("bait_keg"):
			await _p_bait_keg(late)
		if want("blast_run"):
			await _p_blast_run(late)


func _p_twin_keg(late: bool) -> void:
	var full := 5.0 if awake else 4.2
	for on in [true, false]:
		fresh(["twin_keg"] if on else [], late)
		var a := dummy(p.position + Vector2(200.0, 0.0))
		dummy(p.position + Vector2(230.0, 30.0))
		dummy(p.position + Vector2(230.0, -30.0))
		var b := dummy(p.position + Vector2(-180.0, -150.0))
		await cast()
		await run(0.50)
		check("twin_keg", "%s: powder on the other group when the keg lands" % on, 2 if on else 0, b.stack_n(&"powder"))
		await run(0.40)
		check("twin_keg", "%s: the first keg on the big group" % on, full, mult_of(&"pirate_keg"))
		check("twin_keg", "%s: the first keg hits (bodies)" % on, 3, count(&"pirate_keg"))
		check("twin_keg", "%s: the second keg on the other group" % on, full * 0.7 if on else 0.0, mult_of(&"pirate_keg2"))
		check("twin_keg", "%s: ... hits that body once" % on, 1 if on else 0, count(&"pirate_keg2", b.seed_id))
		check("twin_keg", "%s: ... and nobody of the first group" % on, 0, count(&"pirate_keg2", a.seed_id))
		check("twin_keg", "%s: no keg is left lying there" % on, 0, _kegs())
	fresh(["twin_keg"], late)
	var c := dummy(p.position + Vector2(200.0, 0.0))
	await cast()
	await run(0.95)
	check("twin_keg", "nobody else there: both kegs hit the one body", 2, count(&"pirate_keg", c.seed_id) + count(&"pirate_keg2", c.seed_id))
	fresh(["twin_keg"], late)
	await cast()
	await run(0.95)
	check("twin_keg", "an empty floor: no keg is left lying there", 0, _kegs())


func _kegs() -> int:
	var n := 0
	for x: Node in w.find_children("*", "Node2D", true, false):
		if x.get_script() == load("res://src/jobs/pirate_keg.gd") and not bool(x.get(&"dead")):
			n += 1
	return n


func _p_double_shot(late: bool) -> void:
	for on in [true, false]:
		fresh(["double_shot"] if on else [], late)
		var e := dummy(p.position + Vector2(150.0, 0.0))
		await swing(3)
		await run(1.2)
		check("double_shot", "%s: bullets on one body in one shot of the combo" % on, 2 if on else 1, count(&"pirate_s4", e.seed_id))
		check("double_shot", "%s: ... the first" % on, Pirate.B_MULT[3], mult_of(&"pirate_s4", 0))
		check("double_shot", "%s: ... the second (80 %%)" % on, Pirate.B_MULT[3] * Pirate.TR_SHOT2 if on else 0.0, mult_of(&"pirate_s4", 1))
		check("double_shot", "%s: ... the second's blast (80 %%)" % on, 0.48 if on else 0.0, mult_of(&"pirate_s4_blast", 1))
		var most := 0
		for sid: int in connects:
			most = maxi(most, int(connects[sid]))
		check("double_shot", "%s: still one connect" % on, 1, most)
	fresh(["double_shot"], late)
	dummy(p.position + Vector2(120.0, 0.0), 0.5)
	var far := dummy(p.position + Vector2(-60.0, -220.0))
	await swing(3)
	await run(1.2)
	check("double_shot", "the target fell to the first: the second goes to the next enemy", Pirate.B_MULT[3] * Pirate.TR_SHOT2, mult_of(&"pirate_s4", 1))
	check("double_shot", "... and hits it", 1, count(&"pirate_s4", far.seed_id))
	fresh(["double_shot"], late)
	await swing(3)
	await run(1.2)
	check("double_shot", "nobody there: nothing is shot at, no error", 0, hits.size())


func _p_strong_powder(late: bool) -> void:
	for on in [true, false]:
		var k := Pirate.TR_POWDER if on else 1.0
		fresh(["strong_powder"] if on else [], late)
		var e := dummy(p.position + Vector2(200.0, 0.0))
		e.add_stack(&"powder", 2, 5, 6.0)
		await swing(3)                     # the bullet makes it three, the blast sets it off
		await run(1.0)
		check("strong_powder", "%s: three powders flash off for" % on, 0.6 * k, mult_of(&"pirate_ignite"), 0.001)
		fresh(["strong_powder"] if on else [], late)
		e = dummy(p.position + Vector2(200.0, 0.0))
		e.add_stack(&"powder", 4, 5, 6.0)
		var r := (120.0 if awake else 90.0) * p.area()
		var near := dummy(e.position + Vector2(0.0, r * 1.25 + e.radius))
		pins[e] = e.position
		pins[near] = near.position
		await swing(3)
		await run(1.0)
		check("strong_powder", "%s: five make a big blast of" % on, 1.5 * k, mult_of(&"pirate_big"), 0.001)
		check("strong_powder", "%s: ... that reaches a body 25 %% further out" % on, 1 if on else 0, count(&"pirate_big", near.seed_id))


func _p_wide_pop(late: bool) -> void:
	var r0 := (110.0 if awake else 80.0)
	for on in [true, false]:
		fresh(["wide_pop"] if on else [], late)
		var at := p.position + Vector2(0.0, -260.0)
		var first := dummy(at, 0.3)
		var near: Array[Enemy] = []
		for k in 3:
			near.append(dummy(at + Vector2.from_angle(TAU * float(k) / 3.0) * (r0 * p.area() * [0.95, 1.35, 1.45][k] + first.radius)))
		var h := Hit.make(&"proc", 1.0, &"proc").with_tag(&"tb")
		h.origin = at
		w.hit_one(first, h)
		await run(0.5)
		check("wide_pop", "%s: a body inside the ordinary reach is hit" % on, 1, count(&"pirate_yupok", near[0].seed_id))
		check("wide_pop", "%s: ... for" % on, (1.0 if awake else 0.7) * (1.4 if on else 1.0), mult_of(&"pirate_yupok"))
		check("wide_pop", "%s: a body 35 %% further out" % on, 1 if on else 0, count(&"pirate_yupok", near[1].seed_id))
		check("wide_pop", "%s: a body 45 %% further out" % on, 0, count(&"pirate_yupok", near[2].seed_id))


func _hurt(amount: float) -> float:
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	var before := p.hp
	w.hurt_player(amount, p.position + Vector2(60.0, 0.0))
	return before - p.hp


func _p_steady(late: bool) -> void:
	for on in [true, false]:
		for step in 4:
			fresh(["steady"] if on else [], late)
			dummy(p.position + Vector2(60.0, 0.0))
			await swing(step)
			await run(0.05)
			var lost := _hurt(20.0)
			var whole := 20.0 * (1.0 - p.stats.get_stat(&"def")) * p.stats.get_stat(&"taken_mul")
			check("steady", "%s: a blow of 20 during step %d of the combo" % [on, step + 1], whole * (0.6 if on and step >= 2 else 1.0), lost)
	fresh(["steady"], late)
	check("steady", "a blow while he only stands", 20.0 * (1.0 - p.stats.get_stat(&"def")) * p.stats.get_stat(&"taken_mul"), _hurt(20.0))


func _p_rum(late: bool) -> void:
	for n in [0, 3, 8]:
		for on in [true, false]:
			fresh(["rum"] if on else [], late)
			p.hp = p.max_hp * 0.5
			for k in n:
				dummy(p.position + Vector2(200.0, 0.0) + Vector2.from_angle(TAU * float(k) / maxf(float(n), 1.0)) * 40.0)
			await cast()
			await run(3.0)
			check("rum", "%s: %d bodies hit: health back (%% of the maximum)" % [on, n], minf(float(n), 5.0) * 100.0 * Pirate.TR_RUM if on else 0.0, (p.hp / p.max_hp - 0.5) * 100.0)
	fresh(["rum", "twin_keg"], late)
	p.hp = p.max_hp * 0.5
	for k in 6:
		dummy(p.position + Vector2(200.0, 0.0) + Vector2.from_angle(TAU * float(k) / 6.0) * 40.0)
	await cast()
	await run(3.0)
	check("rum", "with two kegs: still five bodies a cast", 500.0 * Pirate.TR_RUM, (p.hp / p.max_hp - 0.5) * 100.0)


func _p_bait_keg(late: bool) -> void:
	for on in [true, false]:
		fresh(["bait_keg"] if on else [], late)
		var at := p.position + Vector2(0.0, -200.0)
		dummy(at)
		dummy(at + Vector2(12.0, 0.0))
		var reach := 240.0 * p.area()
		var e := dummy(at + Vector2(140.0 * p.area() + 60.0, 0.0))
		var out := dummy(at + Vector2(0.0, reach + 40.0))
		var arm := dummy(at + Vector2(0.0, -140.0 * p.area() - 60.0))
		arm.armor = true
		var x0 := e.position.x
		var ax := out.position
		var ay := arm.position
		await cast()
		await run(0.565)                   # landed at 0.48, not shot yet (0.58)
		print("TB bait on=%s pulled=%.1f px in %.3f s" % [on, x0 - e.position.x, 0.085])
		check("bait_keg", "%s: a body outside the blast is dragged (60..120 px)" % on, 1 if on else 0, 1 if x0 - e.position.x > 60.0 and x0 - e.position.x <= 121.0 else 0)
		check("bait_keg", "%s: one out of reach stays" % on, 0, ax.distance_to(out.position), 0.5)
		check("bait_keg", "%s: an armoured one stays" % on, 0, ay.distance_to(arm.position), 0.5)
		await run(0.15)
		check("bait_keg", "%s: the keg hits the dragged body" % on, 1 if on else 0, count(&"pirate_keg", e.seed_id))
	fresh(["bait_keg"], late)
	dummy(p.position + Vector2(0.0, -200.0))
	var boss := dummy(p.position + Vector2(150.0, -200.0))
	boss.is_boss = true
	var b0 := boss.position
	await cast()
	await run(0.565)
	check("bait_keg", "a boss stays", 0, b0.distance_to(boss.position), 0.5)


## How fast he runs with the stick pushed (his own velocity: he keeps running through a hit-stop).
func _speed() -> float:
	Pad.bot_stick = Vector2(0.0, -1.0) if p.position.y > 0.0 else Vector2(0.0, 1.0)
	await run(0.25)
	var v := p.vel.length()
	Pad.bot_stick = Vector2.ZERO
	return v


func _p_blast_run(late: bool) -> void:
	for on in [true, false]:
		fresh(["blast_run"] if on else [], late)
		G.bot = true
		var walk := await _speed()
		var at := Vector2(200.0, -300.0)
		var h := Hit.make(&"proc", 1.0, &"proc").with_tag(&"tb")
		h.origin = at
		w.hit_one(dummy(at, 0.3), h)
		await run(0.25)                    # the body goes up 0.15 s after it fell
		check("blast_run", "%s: running speed after a body blew up (x)" % on, 1.3 if on else 1.0, await _speed() / walk, 0.02)
		await run(1.6)
		check("blast_run", "%s: ... 2.1 s after it" % on, 1.0, await _speed() / walk, 0.02)
		var e := dummy(Vector2(-200.0, -300.0))
		e.add_stack(&"powder", 5, 5, 6.0)
		w.hit_one(e, Hit.make(&"proc", 0.1, &"proc").with_tag(&"tb").as_explosion())
		await run(0.1)
		check("blast_run", "%s: ... after a big blast" % on, 1.3 if on else 1.0, await _speed() / walk, 0.02)
		await run(2.2)
		await cast()
		await run(0.95)
		check("blast_run", "%s: ... after the keg" % on, 1.3 if on else 1.0, await _speed() / walk, 0.02)
		G.bot = false


## Save the picture at each of `at` (seconds of game time from now, rising).
func film(label: String, at: Array) -> void:
	var t0 := G.t
	for k in at.size():
		while G.t < t0 + float(at[k]) - 0.0001:
			await get_tree().process_frame
		await snap("%s_%d" % [label, k])


func crowd(at: Vector2, n: int, r: float, hp: float = FAR) -> void:
	for k in n:
		dummy(at + (Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * float(k) / float(n - 1) + 0.4) * r), hp, [&"grunt", &"slime", &"charger"][k % 3])


func _look_pirate() -> void:
	if want("twin_keg"):
		fresh(["twin_keg"], awake)
		crowd(p.position + Vector2(150.0, -120.0), 4, 60.0)
		crowd(p.position + Vector2(-150.0, -260.0), 3, 50.0)
		await cast()
		await film("twin_keg", [0.08, 0.28, 0.50, 0.60, 0.76, 0.82])
	if want("bait_keg"):
		fresh(["bait_keg"], awake)
		crowd(p.position + Vector2(0.0, -220.0), 6, 170.0)
		await cast()
		await film("bait_keg", [0.45, 0.48, 0.515, 0.55, 0.60])
	if want("double_shot"):
		for k in 2:
			fresh(["double_shot"] if k == 0 else [], awake)
			dummy(p.position + Vector2(170.0, -60.0))
			var dur := 0.70 / p.stats.get_stat(&"aspd")
			p.start_action(p.job.basic(p, 3))
			await film("double_shot%d" % k, [dur * 0.30, dur * 0.345, dur * 0.42, dur * 0.47, dur * 0.52, dur * 0.60])
	if want("strong_powder"):
		for k in 2:
			fresh(["strong_powder"] if k == 0 else [], awake)
			var a := dummy(p.position + Vector2(110.0, -150.0))
			var b := dummy(p.position + Vector2(-130.0, -150.0))
			dummy(p.position + Vector2(-190.0, -230.0))
			a.add_stack(&"powder", 3, 5, 6.0)
			b.add_stack(&"powder", 5, 5, 6.0)
			await run(0.05)
			for e in [a, b]:
				w.hit_one(e, Hit.make(&"proc", 0.1, &"proc").with_tag(&"tb").as_explosion())
			await film("strong_powder%d" % k, [0.02, 0.05, 0.09])
	if want("wide_pop"):
		for k in 2:
			fresh(["wide_pop"] if k == 0 else [], awake)
			var a := dummy(p.position + Vector2(0.0, -190.0), 0.3)
			crowd(p.position + Vector2(0.0, -190.0) + Vector2(110.0, 0.0), 1, 0.0)
			crowd(p.position + Vector2(0.0, -190.0) + Vector2(-90.0, -60.0), 1, 0.0)
			w.hit_one(a, Hit.make(&"proc", 1.0, &"proc").with_tag(&"tb"))
			await film("wide_pop%d" % k, [0.10, 0.17, 0.20, 0.25])
	if want("steady"):
		fresh(["steady"], awake)
		dummy(p.position + Vector2(80.0, 0.0))
		p.start_action(p.job.basic(p, 3))
		await run(0.06)
		w.hurt_player(20.0, p.position + Vector2(80.0, 0.0))
		await film("steady", [0.0, 0.02, 0.05])
	if want("rum"):
		fresh(["rum"], awake)
		p.hp = p.max_hp * 0.4
		crowd(p.position + Vector2(140.0, -160.0), 5, 60.0)
		await cast()
		await film("rum", [0.60, 0.66, 0.75])
	if want("blast_run"):
		fresh(["blast_run"], awake)
		G.bot = true
		dummy(p.position + Vector2(120.0, -120.0), 0.3)
		for e: Enemy in w.enemies:
			w.hit_one(e, Hit.make(&"proc", 1.0, &"proc").with_tag(&"tb"))
		Pad.bot_stick = Vector2(-0.8, -0.6)
		await film("blast_run", [0.17, 0.25, 0.40, 0.55])
		G.bot = false


func _look_mage() -> void:
	if want("echo_three"):
		fresh(["echo_three"], awake)
		var a := dummy(p.position + Vector2(0.0, -260.0))
		dummy(p.position + Vector2(160.0, -200.0), FAR, &"slime")
		dummy(p.position + Vector2(-160.0, -200.0), FAR, &"charger")
		p.job.call(&"_on_connect", null, a)
		p.job.call(&"_on_connect", null, a)
		p.job.call(&"_on_connect", null, a)
		p.job.call(&"_on_connect", null, a)
		await film("echo_three", [0.12, 0.22, 0.32, 0.42])
	if want("split"):
		fresh(["split"], awake)
		dummy(p.position + Vector2(0.0, -300.0))
		dummy(p.position + Vector2(170.0, -240.0), FAR, &"slime")
		dummy(p.position + Vector2(-170.0, -240.0), FAR, &"charger")
		var dur := float(p.job.basic(p, 2).dur) / p.stats.get_stat(&"aspd")
		p.start_action(p.job.basic(p, 2))
		var at := dur * 19.0 / 39.0
		await film("split", [at + 0.02, at + 0.07, at + 0.13, at + 0.22, at + 0.32])
	if want("hop"):
		fresh(["hop"], awake)
		dummy(p.position + Vector2(-60.0, -170.0), 0.2)
		dummy(p.position + Vector2(130.0, -240.0), 0.2)
		dummy(p.position + Vector2(-40.0, -390.0), FAR, &"charger")
		var dur := float(p.job.basic(p, 0).dur) / p.stats.get_stat(&"aspd")
		p.start_action(p.job.basic(p, 0))
		var at := dur * 14.0 / 33.0
		await film("hop", [at + 0.05, at + 0.17, at + 0.25, at + 0.33, at + 0.43, at + 0.55])
	if want("again"):
		fresh(["again"], awake)
		crowd(p.position + Vector2(110.0, -170.0), 4, 60.0)
		crowd(p.position + Vector2(-140.0, -330.0), 5, 60.0)
		await cast()
		await film("again", [0.30, 0.52, 0.75, 1.00, 1.14, 1.20] if form != "bolt" else [0.30, 1.0, 2.0, 3.5, 4.3])
	if want("echo_shield"):
		fresh(["echo_shield"], awake)
		dummy(p.position + Vector2(0.0, -260.0))
		await throws(4)
		await film("echo_shield", [0.0, 0.04, 0.08])
		fresh(["echo_shield"], awake)
		var a := dummy(p.position + Vector2(0.0, -260.0))
		p.job.call(&"_echo", a.get_instance_id())
		await film("echo_shield_b", [0.02, 0.07, 0.12])
	if want("push"):
		fresh(["push"], awake)
		dummy(p.position + Vector2(70.0, 10.0))
		dummy(p.position + Vector2(-50.0, 60.0), FAR, &"slime")
		dummy(p.position + Vector2(-60.0, -60.0))
		await film("push", [0.03, 0.06, 0.10, 0.16, 0.24])
	if want("walk_cast"):
		fresh(["walk_cast"], awake)
		G.bot = true
		dummy(p.position + Vector2(120.0, -240.0))
		p.position = Vector2(150.0, 200.0)
		Pad.bot_stick = Vector2(-1.0, 0.0)
		await cast()
		await film("walk_cast", [0.10, 0.18, 0.26, 0.34, 0.42, 0.50])
		Pad.bot_stick = Vector2.ZERO
		G.bot = false
	if want("echo_cd"):
		fresh(["echo_cd"], awake)
		var a := dummy(p.position + Vector2(0.0, -260.0))
		await cast()
		await run(1.2)
		p.job.call(&"_echo", a.get_instance_id())
		await film("echo_cd", [0.02, 0.06, 0.10])


# ---- 마법사 --------------------------------------------------------------------------------------------------

const M_TAGS: Dictionary = {"": &"mage_blast", "fire": &"mage_fire", "ice": &"mage_ice", "bolt": &"mage_storm"}
const M_SHARE: Dictionary = {"": 1.0, "fire": 1.0, "ice": Ice.BOLT_MULT, "bolt": Bolt.BOLT_MULT}      # what a throw carries in each element
const M_BOLTS: Array[StringName] = [&"mage_b1", &"mage_b2", &"mage_b3", &"mage_echo", &"mage_fire_bolt", &"mage_ice_bolt", &"mage_bolt"]


func _mage() -> void:
	for late in ([false, true] if awake else [false]):
		print("--- cards taken %s the awakening" % ("after" if late else "before") if awake else "--- not awakened")
		for cid: String in ["echo_three", "split", "hop", "again", "echo_shield", "push", "walk_cast", "echo_cd"]:
			if want(cid):
				await call("_m_" + cid, late)


## The hits a bolt of his dealt itself (no splash, no jump): `src` = &"basic" for a throw, &"proc" for a 메아리.
func bolts(src: StringName, body: int = 0) -> Array:
	return hits.filter(func(h: Dictionary) -> bool: return h.src == src and h.tag in M_BOLTS and (body == 0 or int(h.e) == body))


func throws(n: int, step: int = 0) -> void:
	for _i in n:
		await swing(step)
		await run(0.75)


func _m_echo_three(late: bool) -> void:
	var k: float = Mage.ECHO_MULT * M_SHARE[form]
	for on in [true, false]:
		for others in 3:
			fresh(["echo_three"] if on else [], late)
			var a := dummy(p.position + Vector2(0.0, -200.0))
			var b := dummy(p.position + Vector2(180.0, -160.0)) if others > 0 else null
			var c := dummy(p.position + Vector2(-180.0, -160.0)) if others > 1 else null
			await throws(4)
			await run(0.7)
			check("echo_three", "%s: 메아리 after four throws, %d others there" % [on, others], 3 if on else 1, bolts(&"proc").size())
			check("echo_three", "%s: ... on the target" % on, [3, 2, 1][others] if on else 1, bolts(&"proc", a.seed_id).size())
			if b != null:
				check("echo_three", "%s: ... on the one beside it" % on, 1 if on else 0, bolts(&"proc", b.seed_id).size())
			if c != null:
				check("echo_three", "%s: ... on the other one" % on, 1 if on else 0, bolts(&"proc", c.seed_id).size())
			var low := 9.0
			for h: Dictionary in bolts(&"proc"):
				low = minf(low, float(h.mult))
			check("echo_three", "%s: ... the weakest carries" % on, k * (Mage.TR_THREE if on else 1.0), low)


func _m_split(late: bool) -> void:
	var k: float = M_SHARE[form]
	for on in [true, false]:
		fresh(["split"] if on else [], late)
		var a := dummy(p.position + Vector2(0.0, -200.0))
		await swing(2)
		await run(1.0)
		var got := bolts(&"basic", a.seed_id)
		check("split", "%s: bolts of the third throw on the only body" % on, 3 if on else 1, got.size())
		check("split", "%s: ... all together (x attack)" % on, (Mage.B_MULT[2] + (1.0 if on else 0.0)) * k, got.reduce(func(s: float, h: Dictionary) -> float: return s + float(h.mult), 0.0))
		check("split", "%s: ... still one connect" % on, 1, int(connects.values().max()) if not connects.is_empty() else 0)
		fresh(["split"] if on else [], late)
		a = dummy(p.position + Vector2(0.0, -200.0))
		var b := dummy(p.position + Vector2(-190.0, -170.0))
		var c := dummy(p.position + Vector2(190.0, -170.0))
		await swing(2)
		await run(1.0)
		check("split", "%s: with two more there: one bolt on the target" % on, 1, bolts(&"basic", a.seed_id).size())
		check("split", "%s: ... one on the left one" % on, 1 if on else 0, bolts(&"basic", b.seed_id).size())
		check("split", "%s: ... one on the right one" % on, 1 if on else 0, bolts(&"basic", c.seed_id).size())
	fresh(["split"], late)
	var d2 := dummy(p.position + Vector2(0.0, -200.0))
	await swing(0)
	await run(0.8)
	check("split", "the first throw stays one bolt", 1, bolts(&"basic", d2.seed_id).size())


func _m_hop(late: bool) -> void:
	for on in [true, false]:
		fresh(["hop"] if on else [], late)
		dummy(p.position + Vector2(0.0, -160.0), 0.2)
		dummy(p.position + Vector2(170.0, -260.0), 0.2)
		var last := dummy(p.position + Vector2(-20.0, -390.0))
		await swing(0)
		await run(1.4)
		var got := bolts(&"basic")
		check("hop", "%s: one throw, two weak bodies in a row: bodies it hit" % on, 3 if on else 1, got.size())
		check("hop", "%s: ... the one that stays up is hit" % on, 1 if on else 0, bolts(&"basic", last.seed_id).size())
		var even := 1
		for h: Dictionary in got:
			if absf(float(h.mult) - M_SHARE[form]) > 0.001:
				even = 0
		check("hop", "%s: ... each for the whole bolt" % on, 1, even)
		check("hop", "%s: ... one connect" % on, 1, int(connects.values().max()) if not connects.is_empty() else 0)
	fresh(["hop"], late)
	dummy(p.position + Vector2(0.0, -200.0))
	var other := dummy(p.position + Vector2(170.0, -260.0))
	await swing(0)
	await run(1.0)
	check("hop", "the body stays up: the bolt is spent on it", 0, bolts(&"basic", other.seed_id).size())
	fresh(["hop"], late)
	dummy(p.position + Vector2(0.0, -200.0), 0.2)
	await swing(0)
	await run(1.5)
	check("hop", "nobody else there: no bolt goes on flying", 0, int(p.job.call(&"_node").call(&"count")))


func _m_again(late: bool) -> void:
	var tag: StringName = M_TAGS[form]
	var full: float = {"": Mage.SK_MULT, "fire": Fire.SK_MULT, "ice": Ice.SK_MULT, "bolt": Bolt.STORM_MULT}[form]
	for on in [true, false]:
		fresh(["again"] if on else [], late)
		var a := dummy(p.position + Vector2(0.0, -220.0))
		pins[a] = a.position
		await cast()
		if form == "bolt":
			for k in 7:                    # the same body is not struck twice within 0.62 s: a crowd shows the storm's length
				dummy(p.position + Vector2.from_angle(TAU * float(k) / 7.0) * 230.0)
			await run(6.0)
			var from := INF
			var to := 0.0
			for h in hits:
				if h.tag == tag:
					from = minf(from, float(h.t))
					to = maxf(to, float(h.t))
			check("again", "%s: strikes of the storm" % on, 21 if on else 13, count(tag), 1.0)
			check("again", "%s: seconds from the first strike to the last" % on, 4.1 if on else 2.5, to - from, 0.11)
			continue
		await run(1.5)
		check("again", "%s: blasts on the body" % on, 2 if on else 1, count(tag))
		check("again", "%s: ... the first" % on, full, mult_of(tag, 0))
		check("again", "%s: ... the second" % on, full * 0.6 if on else 0.0, mult_of(tag, 1))
		if on:
			var ts: Array = hits.filter(func(h: Dictionary) -> bool: return h.tag == tag)
			check("again", "seconds between the two", 0.7 if form == "fire" else 0.65, float(ts[1].t) - float(ts[0].t), 0.03)
	if form == "fire":
		fresh(["again"], late)
		dummy(p.position + Vector2(0.0, -220.0))
		await cast()
		await run(0.6)
		for e: Enemy in w.enemies:
			e.take_stack(&"mage_burn")
		await run(0.75)
		check("again", "fire: the second leaves this many burns", 2, w.enemies[0].stack_n(&"mage_burn"))
	elif form == "ice":
		fresh(["again"], late)
		var e := dummy(p.position + Vector2(0.0, -220.0))
		await cast()
		await run(0.60)
		var until := float(e.get_meta(&"mage_frozen", 0.0))
		var late_one := dummy(p.position + Vector2(40.0, -220.0))
		await run(0.55)
		check("again", "ice: a body the first froze stays frozen as long", until, float(e.get_meta(&"mage_frozen", 0.0)))
		check("again", "ice: one that came later is frozen for 60 % of the time", 1.32, float(late_one.get_meta(&"mage_frozen", 0.0)) - G.t, 0.1)
	fresh(["again"], late)
	await cast()
	await run(1.5)
	check("again", "an empty floor: nothing is hit, no error", 0, hits.size())


func _m_echo_shield(late: bool) -> void:
	for on in [true, false]:
		fresh(["echo_shield"] if on else [], late)
		dummy(p.position + Vector2(0.0, -200.0))
		await throws(3)
		check("echo_shield", "%s: three throws: shield (%% of the maximum)" % on, 0.0, p.shield / p.max_hp * 100.0)
		await throws(1)
		await run(0.2)
		check("echo_shield", "%s: four throws" % on, 100.0 * Mage.TR_SHIELD if on else 0.0, p.shield / p.max_hp * 100.0)
		await throws(20)
		check("echo_shield", "%s: twenty more" % on, 100.0 * minf(6.0 * Mage.TR_SHIELD, Mage.TR_SHIELD_MAX) if on else 0.0, p.shield / p.max_hp * 100.0)
	fresh(["echo_shield"], late)
	dummy(p.position + Vector2(0.0, -200.0))
	p.shield = p.max_hp * 0.3
	await throws(4)
	await run(0.2)
	check("echo_shield", "a bigger shield from elsewhere is not cut down", 30.0, p.shield / p.max_hp * 100.0)


func _m_push(late: bool) -> void:
	for on in [true, false]:
		fresh(["push"] if on else [], late)
		var far := dummy(p.position + Vector2(0.0, -260.0))
		await run(0.4)
		check("push", "%s: nobody near: nothing happens" % on, 0, count(&"mage_push"))
		var a := dummy(p.position + Vector2(75.0, 0.0))
		var b := dummy(p.position + Vector2(-20.0, 95.0))
		await run(0.05)
		var burn := a.stack_n(&"mage_burn")
		var cold := a.stack_n(&"mage_chill")
		await run(0.40)
		check("push", "%s: both near bodies are hit once" % on, 2 if on else 0, count(&"mage_push"))
		check("push", "%s: ... for" % on, Mage.TR_PUSH_MULT if on else 0.0, mult_of(&"mage_push"))
		check("push", "%s: ... and end up at least 120 px further out" % on, 1 if on else 0, 1 if a.position.distance_to(p.position) > 195.0 and b.position.distance_to(p.position) > 210.0 else 0)
		check("push", "%s: ... the far one stays" % on, 0, count(&"mage_push", far.seed_id))
		if form == "fire":
			check("push", "%s: fire: burns left on them" % on, 2 if on else 0, burn)
		elif form == "ice":
			check("push", "%s: ice: frost left on them" % on, 2 if on else 0, cold)
		elif form == "bolt":
			check("push", "%s: lightning: an arc runs on" % on, 1 if on else 0, mini(1, count(&"mage_bolt_jump")))
		a.position = p.position + Vector2(75.0, 0.0)
		await run(Mage.TR_PUSH_EVERY - 0.8)
		check("push", "%s: near again before its time: not yet" % on, 2 if on else 0, count(&"mage_push"))
		await run(0.8)
		check("push", "%s: ... when it is over" % on, 3 if on else 0, count(&"mage_push"))


func _m_walk_cast(late: bool) -> void:
	for on in [true, false]:
		fresh(["walk_cast"] if on else [], late)
		G.bot = true
		var e := dummy(p.position + Vector2(0.0, -300.0))
		Pad.bot_stick = Vector2(0.0, 1.0)
		await cast()
		Pad.bot_stick = Vector2(0.0, 1.0)
		await run(0.25)
		check("walk_cast", "%s: he casts" % on, 1, 1 if p.acting() and p.act.get("kind", &"") == &"skill" else 0)
		check("walk_cast", "%s: share of the walking speed" % on, 0.65 if on else 0.0, p.vel.length() / p.stats.get_stat(&"move"), 0.02)
		await run(1.0)
		Pad.bot_stick = Vector2.ZERO
		check("walk_cast", "%s: the skill comes down all the same" % on, 1, mini(1, count(M_TAGS[form], e.seed_id)))
		G.bot = false


func _m_echo_cd(late: bool) -> void:
	for on in [true, false]:
		fresh(["echo_cd"] if on else [], late)
		dummy(p.position + Vector2(0.0, -200.0))
		await cast()
		await run(1.0)
		var at := p.cd_skill.ready_at
		await throws(3)
		check("echo_cd", "%s: three throws: seconds off the cooldown" % on, 0.0, at - p.cd_skill.ready_at)
		await throws(1)
		await run(0.2)
		check("echo_cd", "%s: four throws (one 메아리)" % on, 1.0 if on else 0.0, at - p.cd_skill.ready_at)
	if job_id == "mage":
		fresh(["echo_cd", "echo_three"], late)
		dummy(p.position + Vector2(0.0, -200.0))
		await cast()
		await run(1.0)
		var at2 := p.cd_skill.ready_at
		await throws(4)
		await run(0.3)
		check("echo_cd", "with 메아리 세 발: still once a 메아리", 1.0, at2 - p.cd_skill.ready_at)
