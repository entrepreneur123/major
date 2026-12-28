extends "res://src/test/job_kit.gd"
## 해커: every number of the job measured in the real fight. Run: jkit hacker hacker_check

const H := preload("res://src/jobs/hacker.gd")
const V := &"hacker_virus"
const FROM := Vector2(210.0, 0.0)          # where the body of a check stands, seen from him


func job_id() -> StringName:
	return &"hacker"


func rows() -> Array:
	return [["base", _base], ["trait", _trait], ["skill", _skill], ["form", _form], ["spread", _spread], ["more", _more], ["stop", _stop],
		["double", _double], ["weak", _weak], ["haste", _haste], ["bounce", _bounce], ["run", _run_card], ["legs", _legs], ["again", _again], ["all", _all]]


func virus(e: Enemy, n: int, most: int = 5) -> void:
	e.add_stack(V, n, most, 6.0)


## He kills it with a plain blow.
func fell(e: Enemy) -> void:
	w.hit_one(e, Hit.make(&"basic", 1.0e12, &"light").with_origin(p.position))


func word(on: bool) -> String:
	return "with it" if on else "without it"


# ---- the job itself --------------------------------------------------------------------------------------------------

func _base() -> void:
	fresh()
	hold_hero = true
	var e := post(HOME + FROM)
	var by := post(HOME + FROM + Vector2(50.0, 0.0))
	var off := post(HOME + FROM + Vector2(0.0, 160.0))
	await swing(0)
	await run(0.3)
	check("base", "cursor 1", 1.05, dealt(&"hacker_b1"))
	check("base", "one body, one hit", 1.0, float(count(&"hacker_b1")))
	check("base", "it leaves a virus", 1.0, float(e.stack_n(V)))
	await swing(1)
	await run(0.3)
	check("base", "cursor 2, one virus there: +4%", 1.05 * 1.04, dealt(&"hacker_b2"))
	hits.clear()
	await swing(2)
	await run(0.3)
	check("base", "double click: two hits on the body", 2.0, float(count(&"hacker_b3")))
	check("base", "0.75 with two viruses, 1.0 with three", 0.75 * 1.08 + 1.0 * 1.12, dealt(&"hacker_b3", true))
	check("base", "viruses after four cursors", 4.0, float(e.stack_n(V)))
	check("base", "its window strikes the one beside", H.WIN_MULT * 1.04, dealt(&"hacker_win", true))
	check("base", "... and leaves it one", 1.0, float(by.stack_n(V)))
	check("base", "nothing for the one 160 px off", 0.0, float(off.stack_n(V)))
	fresh()
	hold_hero = true
	var far := post(HOME + Vector2(p.engage_reach() + 10.0, 0.0))
	auto()
	await run(1.0)
	yes("base", "he starts to type at %d px" % int(p.engage_reach()), far.stack_n(V) > 0 or not hits.is_empty())


func _trait() -> void:
	fresh()
	hold_hero = true
	var e := post(HOME + FROM)
	for i in 7:
		await swing(i % 2)
	await run(0.3)
	check("trait", "seven cursors: no more than 5", 5.0, float(e.stack_n(V)))
	hits.clear()
	await swing(0)
	await run(0.3)
	check("trait", "five viruses: +20%", 1.05 * 1.2, dealt(&"hacker_b1"))
	await run(5.2)
	yes("trait", "still there after 5.6 s", e.stack_n(V) == 5)
	await run(0.8)
	check("trait", "gone after 6 s", 0.0, float(e.stack_n(V)))
	fresh()
	hold_hero = true
	var a := post(HOME + FROM)
	var b := post(HOME + FROM + Vector2(70.0, 0.0))
	var c := post(HOME + FROM + Vector2(0.0, 110.0))
	var d3 := post(HOME + FROM + Vector2(0.0, -170.0))
	virus(a, 3)
	fell(a)
	await run(0.5)
	check("trait", "it falls with 3: the nearest gets 3", 3.0, float(b.stack_n(V)))
	check("trait", "the second nearest too", 3.0, float(c.stack_n(V)))
	check("trait", "the third gets none", 0.0, float(d3.stack_n(V)))
	fresh()
	hold_hero = true
	var clean := post(HOME + FROM)
	var other := post(HOME + FROM + Vector2(70.0, 0.0))
	fell(clean)
	await run(0.4)
	check("trait", "one without a virus passes nothing on", 0.0, float(other.stack_n(V)))


func _skill() -> void:
	fresh()
	hold_hero = true
	var a := post(HOME + Vector2(150.0, 0.0))
	var b := post(HOME + Vector2(-170.0, 40.0))
	var clean := post(HOME + Vector2(60.0, 80.0))
	a.stun_t = 0.0
	b.stun_t = 0.0
	virus(a, 3)
	virus(b, 1)
	await cast()
	await finish()
	var got := {}
	var still := {}
	for h in hits:
		if h.tag == &"hacker_quit":
			got[h.e] = h.x
			still[h.e] = h.stunned
	check("skill", "three viruses", H.SK_MULT + H.SK_PER * 3.0, float(got.get(a, 0.0)))
	check("skill", "one virus", H.SK_MULT + H.SK_PER, float(got.get(b, 0.0)))
	yes("skill", "the clean one is left alone", not got.has(clean))
	check("skill", "they stand still for (s)", 1.5, float(still.get(a, 0.0)), 0.02)
	check("skill", "the viruses are used up", 0.0, float(a.stack_n(V) + b.stack_n(V)))
	check("skill", "cooldown (s)", 9.0, p.cd_skill.left(), 0.12)
	fresh()
	hold_hero = true
	for i in 4:
		post(HOME + Vector2(120.0 + 45.0 * float(i), 0.0))
	await cast()
	await finish()
	check("skill", "nobody infected: the 3 nearest", 3.0, float(count(&"hacker_quit")))
	check("skill", "what it does", H.SK_MULT, dealt(&"hacker_quit"))
	fresh()
	hold_hero = true
	var boss := post(HOME + Vector2(150.0, 0.0))
	boss.is_boss = true
	boss.stun_t = 0.0
	virus(boss, 5)
	await cast()
	await finish()
	check("skill", "a boss with five of them", H.SK_MULT + H.SK_PER * 5.0, dealt(&"hacker_quit"))
	var held := 0.0
	for h in hits:
		if h.tag == &"hacker_quit":
			held = maxf(held, h.stunned)
	check("skill", "... and stands still for 0.3 of the time", 0.45, held, 0.02)
	fresh()
	await cast()
	await run(0.3)
	check("skill", "nobody there: it is not spent", 0.0, p.cd_skill.left())


func _form() -> void:
	for awake: bool in [true, false]:
		fresh([], awake)
		hold_hero = true
		var n := "awakened" if awake else "before it"
		var a := post(HOME + Vector2(150.0, 0.0))
		a.stun_t = 0.0
		var by := post(HOME + Vector2(210.0, 0.0))
		virus(a, 1)
		await cast()
		await finish()
		var still := 0.0
		for h in hits:
			if h.tag == &"hacker_quit":
				still = h.stunned
		check("form", "%s: they stand still for (s)" % n, 2.2 if awake else 1.5, still, 0.02)
		fell(a)
		await run(0.3)
		check("form", "%s: it falls while stopped: burst on the one beside" % n, H.AW_BURST if awake else 0.0, dealt(&"hacker_burst"))
		check("form", "%s: the burst counts once" % n, 1.0 if awake else 0.0, float(count(&"hacker_burst")))
		hits.clear()
		await run(2.4)
		fell(by)
		await run(0.3)
		check("form", "%s: one that is free again does not burst" % n, 0.0, float(count(&"hacker_burst")))
		fresh([], awake)
		hold_hero = true
		post(HOME + FROM)
		var second := post(HOME + FROM + Vector2(60.0, 60.0))
		await swing(0)
		await run(0.3)
		check("form", "%s: the second screen sends one to somebody else" % n, 1.05 * 0.45 if awake else 0.0, dealt(&"hacker_side"))
		check("form", "%s: with a virus" % n, 1.0 if awake else 0.0, float(second.stack_n(V)))
		await swing(1)
		await run(0.3)
		check("form", "%s: the second basic too" % n, 2.0 if awake else 0.0, float(count(&"hacker_side")))


# ---- the eight job-only augments ----------------------------------------------------------------------------------------

func _spread() -> void:
	for on: bool in [true, false]:
		fresh(["spread"] if on else [])
		hold_hero = true
		var a := post(HOME + FROM)
		var got: Array[Enemy] = []
		for v: Vector2 in [Vector2(70.0, 0.0), Vector2(0.0, 100.0), Vector2(0.0, -130.0), Vector2(-150.0, 90.0)]:
			got.append(post(HOME + FROM + v))
		virus(a, 2)
		fell(a)
		await run(0.5)
		var n := 0
		for e in got:
			n += 1 if e.stack_n(V) == 2 else 0
		check("spread", "%s: bodies that got its viruses" % word(on), 3.0 if on else 2.0, float(n))


func _more() -> void:
	for on: bool in [true, false]:
		fresh(["more"] if on else [])
		hold_hero = true
		var e := post(HOME + FROM)
		for i in 9:
			await swing(i % 2)
		await run(0.3)
		check("more", "%s: the most on one body" % word(on), 7.0 if on else 5.0, float(e.stack_n(V)))
		hits.clear()
		await swing(0)
		await run(0.3)
		check("more", "%s: the next cursor" % word(on), 1.05 * (1.28 if on else 1.2), dealt(&"hacker_b1"))


func _stop() -> void:
	for awake: bool in [false, true]:
		for on: bool in [true, false]:
			fresh(["stop"] if on else [], awake)
			hold_hero = true
			post(HOME + Vector2(150.0, 0.0)).stun_t = 0.0
			await cast()
			await finish()
			var still := 0.0
			for h in hits:
				if h.tag == &"hacker_quit":
					still = h.stunned
			check("stop", "%s%s: they stand still for (s)" % [word(on), ", awakened" if awake else ""], (2.2 if awake else 1.5) + (0.6 if on else 0.0), still, 0.02)


func _double() -> void:
	for on: bool in [true, false]:
		fresh(["double"] if on else [])
		hold_hero = true
		var e := post(HOME + FROM)
		var by := post(HOME + FROM + Vector2(50.0, 0.0))
		await swing(2)
		await run(0.3)
		check("double", "%s: viruses after one double click" % word(on), 4.0 if on else 2.0, float(e.stack_n(V)))
		check("double", "%s: on the one its window struck" % word(on), 2.0 if on else 1.0, float(by.stack_n(V)))
		await run(6.2)
		await swing(0)
		await run(0.3)
		check("double", "%s: a plain cursor leaves" % word(on), 1.0, float(e.stack_n(V)))


func _weak() -> void:
	for on: bool in [true, false]:
		fresh(["weak"] if on else [])
		hold_hero = true
		var e := post(HOME + FROM)
		var was := e.dmg
		await run(0.05)
		check("weak", "%s: a clean one strikes with" % word(on), 1.0, e.dmg / was)
		virus(e, 1)
		await run(0.05)
		check("weak", "%s: an infected one with" % word(on), 0.88 if on else 1.0, e.dmg / was)
		virus(e, 3)
		await run(0.05)
		check("weak", "%s: more viruses change nothing" % word(on), 0.88 if on else 1.0, e.dmg / was)
		await run(6.2)
		check("weak", "%s: healthy again" % word(on), 1.0, e.dmg / was)


func _haste() -> void:
	for on: bool in [true, false]:
		fresh(["haste"] if on else [])
		hold_hero = true
		var a := post(HOME + Vector2(-190.0, 0.0))
		post(HOME + Vector2(150.0, 0.0))
		post(HOME + Vector2(150.0, 60.0))
		post(HOME + Vector2(150.0, -60.0))
		await cast()
		await finish()
		virus(a, 2)
		var t0 := G.t
		var left := p.cd_skill.left()
		fell(a)
		await run(0.6)
		check("haste", "%s: two jumps take off the skill (s)" % word(on), 0.6 if on else 0.0, left - p.cd_skill.left() - (G.t - t0), 0.03)


func _bounce() -> void:
	for on: bool in [true, false]:
		fresh(["bounce"] if on else [])
		hold_hero = true
		post(HOME + FROM)
		var by := post(HOME + FROM + Vector2(120.0, 0.0))
		await swing(0)
		await run(0.5)
		check("bounce", "%s: the next one" % word(on), 1.05 * 0.5 if on else 0.0, dealt(&"hacker_bounce"))
		check("bounce", "%s: gets a virus too" % word(on), 1.0 if on else 0.0, float(by.stack_n(V)))
		await swing(1)
		await run(0.5)
		check("bounce", "%s: only the first cursor bounces" % word(on), 1.0 if on else 0.0, float(count(&"hacker_bounce")))
		fresh(["bounce"] if on else [])
		hold_hero = true
		post(HOME + FROM)
		await swing(0)
		await run(0.5)
		check("bounce", "%s: alone it does not come back" % word(on), 0.0, float(count(&"hacker_bounce")))


func _run_card() -> void:
	for on: bool in [true, false]:
		fresh(["run"] if on else [])
		hold_hero = true
		post(HOME + Vector2(150.0, 0.0))
		var was := p.stats.get_stat(&"move")
		await cast()
		await run(0.6)
		check("run", "%s: speed after the lid is shut" % word(on), 1.2 if on else 1.0, p.stats.get_stat(&"move") / was)
		await run(2.1)
		check("run", "%s: two seconds later" % word(on), 1.0, p.stats.get_stat(&"move") / was)


# ---- what another job inherits -------------------------------------------------------------------------------------------

func _legs() -> void:
	for on: bool in [true, false]:
		fresh(["legacy:hacker:virus"] if on else [], false, &"chain")
		hold_hero = true
		var e := post(HOME + Vector2(70.0, 0.0))
		for i in 5:
			w.hit_one(e, Hit.make(&"basic", 1.0, &"light").with_tag(&"probe").with_origin(p.position))
		var xs: Array[float] = []
		for h in hits:
			if h.tag == &"probe":
				xs.append(float(h.x))
		check("legs", "virus %s: on it after five basics" % word(on), 3.0 if on else 0.0, float(e.stack_n(V)))
		check("legs", "virus %s: the second blow" % word(on), 1.03 if on else 1.0, xs[1] / xs[0])
		check("legs", "virus %s: the fifth" % word(on), 1.09 if on else 1.0, xs[4] / xs[0])
		var b := post(HOME + Vector2(130.0, 0.0))
		var c := post(HOME + Vector2(190.0, 0.0))
		fell(e)
		await run(0.4)
		check("legs", "virus %s: it falls, the nearest gets them" % word(on), 3.0 if on else 0.0, float(b.stack_n(V)))
		check("legs", "virus %s: only one does" % word(on), 0.0, float(c.stack_n(V)))
	for on: bool in [true, false]:
		fresh(["legacy:hacker:cursor"] if on else [], false, &"chain")
		hold_hero = true
		post(HOME + Vector2(80.0, 0.0))
		for i in 6:
			await swing(i % 3)
		await run(0.5)
		check("legs", "cursor %s: six basics" % word(on), 2.0 if on else 0.0, float(count(&"hacker_leg")))
		check("legs", "cursor %s: each for 60%%" % word(on), 0.6 if on else 0.0, dealt(&"hacker_leg"))
	fresh(["legacy:hacker:quit"], false, &"chain")
	hold_hero = true
	for i in 6:
		post(HOME + Vector2(90.0 + 30.0 * float(i), 0.0)).stun_t = 0.0
	await cast(&"sub")
	await finish()
	var still := 0.0
	for h in hits:
		if h.tag == &"hacker_sub_quit":
			still = h.stunned
	check("legs", "quit: the five nearest", 5.0, float(count(&"hacker_sub_quit")))
	check("legs", "quit: x attack", H.LEG_SK_MULT, dealt(&"hacker_sub_quit"))
	check("legs", "quit: they stand still for (s)", 1.0, still, 0.02)
	check("legs", "quit: cooldown (s)", 12.0, p.cd_sub.left(), 0.12)
	fresh(["legacy:hacker:quit"], false, &"chain")
	hold_hero = true
	var boss := post(HOME + Vector2(110.0, 0.0))
	boss.is_boss = true
	boss.stun_t = 0.0
	await cast(&"sub")
	await finish()
	var held := 0.0
	for h in hits:
		if h.tag == &"hacker_sub_quit":
			held = maxf(held, h.stunned)
	check("legs", "quit: a boss stands still for 0.3 s", 0.3, held, 0.02)


## A repeat (쌍격, 여파 ...) brings the damage of the first blow as a flat amount: what the viruses add is in it already.
func _again() -> void:
	for leg: bool in [false, true]:
		var who := "handed down" if leg else "his own"
		fresh(["legacy:hacker:virus"] if leg else [], false, &"chain" if leg else &"")
		hold_hero = true
		var e := post(HOME + FROM)
		virus(e, 3)
		var h := Hit.make(&"basic", 0.0, &"light").with_tag(&"probe").with_origin(p.position)
		h.flat = p.atk()
		h.echo = true
		w.hit_one(e, h)
		check("again", "%s: a repeat of 100%% on three viruses" % who, 1.0, dealt(&"probe"))
	fresh()
	hold_hero = true
	var late := post(HOME + FROM)
	virus(late, 2)
	var q := Hit.make(&"skill", 0.0, &"medium").with_tag(&"hacker_quit").with_origin(p.position)
	q.flat = p.atk()
	q.echo = true
	w.hit_one(late, q)
	check("again", "a repeat of the skill", 1.0, dealt(&"hacker_quit"))
	check("again", "... leaves new viruses alone", 2.0, float(late.stack_n(V)))


## Everything at once: his eight cards, awakened, three cards of other jobs, hands at their limit, a wide area, and
## blows all the while. Afterwards he stands still and no cursor, no window and no slowed fist is left.
func _all() -> void:
	var cards: Array = ["legacy:knight:block", "legacy:archer:pierce", "legacy:knight:cut"]
	for t: Dictionary in JobDB.create(job_id()).traits():
		cards.append(String(t.id))
	fresh(cards, true)
	p.stats.add(&"kit_fast", &"aspd", 1.2, "buff")
	p.stats.add(&"kit_wide", &"area", 0.6, "buff")
	var speed := p.stats.get_stat(&"move")
	for i in 9:
		dummy(HOME + Vector2(90.0 + 25.0 * float(i % 3), 0.0).rotated(float(i) * TAU / 9.0), &"grunt", 0.0)
	auto()
	var to := G.t + 15.0
	while G.t < to:
		p.cd_skill.reset()
		p.cd_sub.reset()
		Pad.press(&"skill" if int(G.t * 2.0) % 2 == 0 else &"sub")
		await run(0.05)
		Pad.release(&"skill")
		Pad.release(&"sub")
		p.invuln_until = 0.0
		p.mercy_until = 0.0
		w.hurt_player(3.0, p.position + Vector2(60.0, 0.0))
		p.hp = p.max_hp * 0.5
		await run(0.21)
	p.job.combo_len = 0
	for e: Enemy in w.enemies.duplicate():
		e.dead = true
		e.queue_free()
	w.enemies.clear()
	await run(6.0)
	yes("all", "he struck all the while (%d hits)" % hits.size(), hits.size() > 40)
	yes("all", "and he can act again", not p.acting())
	var node: Node2D = p.job.get(&"_node_ref")
	check("all", "cursors on their way", 0.0, float(node.count()) if is_instance_valid(node) else 0.0)
	check("all", "windows left", 0.0, float(p.job.get(&"_w_n")))
	check("all", "his speed", speed, p.stats.get_stat(&"move"))


# ---- strips -----------------------------------------------------------------------------------------------------------------

## Own moments for --kit-strips: the same moves with the bodies at HIS distance.
##   far0, far1, far2, farskill (infected first), farkill (one falls, its viruses jump), fight (ten that walk
##   up to him while he does what he does)
func begin_strip(what: String) -> void:
	for e: Enemy in w.enemies.duplicate():
		e.position = HOME + Vector2(0.0, -4000.0)
		e.targetable = false
	var at: Array[Vector2] = [Vector2(196.0, 6.0), Vector2(232.0, -70.0), Vector2(262.0, 58.0), Vector2(168.0, -128.0), Vector2(150.0, 120.0)]
	var them: Array[Enemy] = []
	if what == "fight":
		for i in 10:
			var e := w.spawn_enemy(&"grunt", HOME + Vector2(230.0 + 34.0 * float(i % 3), 0.0).rotated(float(i) * 0.33 - 1.4), {"instant": true, "stage": 5})
			e.targetable = true
		auto()
		return
	for v in at:
		them.append(dummy(HOME + v))
	match what:
		"farskill":
			for i in 4:
				virus(them[i], i + 1)
			Pad.press(&"skill")
		"farkill":
			virus(them[4], 3)
			them[4].hp = 1.0
			p.start_action(p.job.basic(p, 0))
		_:
			p.start_action(p.job.basic(p, int(what.trim_prefix("far"))))
