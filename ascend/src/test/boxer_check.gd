extends "res://src/test/job_kit.gd"
## 권투선수: every number of his texts, by real blows at real bodies.
## Strips: full (the blow that fills his gloves), hurt (he was struck: 맞받아치기), fly (글러브 날리기), shock (the last
## straight of the awakened shower, from its start), left, left-skill (the same moves the other way round).


const B := preload("res://src/jobs/boxer.gd")
func job_id() -> StringName:
	return &"boxer"


func rows() -> Array:
	return [
		["base", _base], ["count", _count], ["up", _up], ["rain", _rain], ["great", _great],
		["more", _t_more], ["slow", _t_slow], ["third", _t_third], ["guard", _t_guard], ["air", _t_air], ["counter", _t_counter],
		["reach", _t_reach], ["extra", _t_extra],
		["l_count", _l_count], ["l_fly", _l_fly], ["l_rain", _l_rain], ["clean", _clean],
	]


func aspd() -> float:
	return p.stats.get_stat(&"aspd") / float(p.stats.base[&"aspd"])


## Fills his count: `n` blows that land.
func fill(n: int) -> void:
	for i in n:
		p.job.call(&"_landed", p)


# --- the job itself --------------------------------------------------------------------------------------------------

func _base() -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(66.0, 0.0))
	for i in 3:
		await swing(i)
	check("base", "one-two: blows", 2.0, float(count(&"boxer_1")))
	check("base", "one-two: 55 % each", 1.1, dealt(&"boxer_1", true))
	check("base", "the hook", B.MULT[1], dealt(&"boxer_2", true))
	check("base", "the uppercut", B.MULT[2], dealt(&"boxer_3", true))
	check("base", "... holds him, s", 0.4, float(hits[-1].stun))
	yes("base", "the one-two is one swing", hits.size() == 4 and int(hits[0].sid) == int(hits[1].sid) and int(hits[1].sid) != int(hits[2].sid))


func _count() -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(66.0, 0.0))
	post(HOME + Vector2(66.0, 30.0))
	await swing(0)
	check("count", "attack speed after the one-two (two bodies)", 1.06, aspd())
	await swing(1)
	await swing(2)
	check("count", "... after the three of them", 1.12, aspd())
	for i in 9:
		await swing(i % 3)
	check("count", "... after sixteen blows", 1.3, aspd())
	await run(2.1)
	check("count", "2.2 s later", 1.3, aspd())
	await run(0.4)
	check("count", "2.6 s later", 1.0, aspd())
	pins.clear()
	for e: Enemy in w.enemies:
		e.position = HOME + Vector2(300.0, 0.0)
	await swing(0)
	check("count", "a miss", 1.0, aspd())


func _up() -> void:
	for what: String in ["ordinary", "elite", "boss"]:
		fresh()
		hold_hero = true
		var e := dummy(HOME + Vector2(60.0, 0.0), &"grunt", 1.0)      # (one that is about to strike cannot be moved)
		e.is_elite = what == "elite"
		e.is_boss = what == "boss"
		check("up", "%s: px it goes up" % what, 44.0 if what == "ordinary" else 0.0, await _top(e, 2), 0.1)


func _top(e: Enemy, step: int) -> float:
	var top := 0.0
	p.cancel_action()
	p.aim = Vector2.RIGHT
	p.start_action(p.job.basic(p, step))
	for i in 60:
		await run(0.016)
		top = maxf(top, e.z)
	return top


func _rain() -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(110.0, 0.0))
	await cast()
	var cd := p.cd_skill.left()
	var t0 := G.t
	await run(0.3)
	var full := 40.0 * (1.0 - p.stats.get_stat(&"def"))
	check("rain", "a blow during it", full, struck())
	await finish()
	print("KIT the whole of 주먹 소나기: %.2f s" % (G.t - t0))
	check("rain", "blows", 10.0, float(count(&"boxer_rain")))
	check("rain", "... all of it", B.RAIN_MULT * 10.0, dealt(&"boxer_rain", true))
	var held := 9.0
	for h in hits:
		held = minf(held, float(h.stun)) if h.tag == &"boxer_rain" else held
	check("rain", "... holds him to the next one, s", 0.25, held)
	check("rain", "the straight", 1.5, dealt(&"boxer_straight", true))
	check("rain", "cooldown", 9.0, cd, 0.06)
	for what: String in ["ordinary", "elite", "boss"]:
		fresh()
		hold_hero = true
		var e := dummy(HOME + Vector2(70.0, 0.0), &"grunt", 0.0)
		e.is_elite = what == "elite"
		e.is_boss = what == "boss"
		await cast()
		await run(0.6)
		yes("rain", "%s: %s" % [what, "held still" if what == "ordinary" else "not held"], (e.stun_t > 0.0) == (what == "ordinary"))
		await finish()
		await run(0.5)
		var n := count(&"boxer_rain")
		print("KIT %s, free to move: %d blows, ends %d px away" % [what, n, int(e.position.x - HOME.x)])
		yes("rain", "%s: every blow and the straight land on a free body" % what, n == 10 and count(&"boxer_straight") == 1)
	# he turns to the next one
	fresh()
	hold_hero = true
	dummy(HOME + Vector2(80.0, 0.0), &"grunt", 0.0).hp = 1.0
	post(HOME + Vector2(-90.0, 10.0))
	await cast()
	await finish()
	yes("rain", "the first one is dead: %d blows go to the one behind him" % (count(&"boxer_rain") - 1), count(&"boxer_rain") >= 7)


func _great() -> void:
	for awake: bool in [false, true]:
		var name_ := "awakened" if awake else "not yet"
		fresh([], awake)
		hold_hero = true
		var near := post(HOME + Vector2(80.0, 0.0))
		var far := post(HOME + Vector2(310.0, 0.0))
		post(HOME + Vector2(420.0, 0.0))
		await cast()
		await finish()
		await run(0.4)
		check("great", "blows (%s)" % name_, 14.0 if awake else 10.0, float(count(&"boxer_rain")))
		var a := 0.0
		var b := 0.0
		for h in hits:
			if h.tag in [&"boxer_straight", &"boxer_shock"]:
				a += float(h.x) if h.e == near else 0.0
				b += float(h.x) if h.e == far else 0.0
		check("great", "the straight on a body near him (%s)" % name_, 1.5, a)
		check("great", "... on one 310 px away (%s)" % name_, 1.5 if awake else 0.0, b)
		check("great", "bodies it hits (%s)" % name_, 2.0 if awake else 1.0, float(count(&"boxer_straight") + count(&"boxer_shock")))
		fresh([], awake)
		hold_hero = true
		post(HOME + Vector2(112.0, 0.0))
		await swing(0)
		check("great", "a body 112 px away (%s)" % name_, 2.0 if awake else 0.0, float(count(&"boxer_1")))


# --- his own augments ------------------------------------------------------------------------------------------------------

func _t_more() -> void:
	fresh(["more"])
	fill(20)
	check("more", "attack speed at the end", 1.0 + B.COUNT_ASPD * float(B.TR_MORE), aspd())


func _t_slow() -> void:
	fresh(["slow"])
	fill(10)
	await run(B.COUNT_KEEP + 5.0)
	check("slow", "long after the last blow", 1.0 + B.COUNT_ASPD * float(B.COUNT_MAX), aspd())
	p.job.call(&"_on_stage", 6)
	check("slow", "the next stage begins with it", 1.0 + B.COUNT_ASPD * float(B.COUNT_MAX), aspd())
	fresh()
	fill(10)
	await run(B.COUNT_KEEP + 0.2)
	check("slow", "without the card it is gone", 1.0, aspd())
	fill(10)
	p.job.call(&"_on_stage", 6)
	check("slow", "... and the next stage begins without it", 1.0, aspd())


func _t_third() -> void:
	for on: bool in [false, true]:
		fresh(["third"] if on else [])
		hold_hero = true
		post(HOME + Vector2(66.0, 0.0))
		for i in 3:
			await swing(i)
		await swing(0)
		var k := 1.4 if on else 1.0
		check("third", "blow 3 (%s)" % ("with" if on else "without"), B.MULT[1] * k, dealt(&"boxer_2"))
		check("third", "blow 4", B.MULT[2], dealt(&"boxer_3"))
		check("third", "blows 1, 2, 5 and 6", B.MULT[0] * (3.0 + k), dealt(&"boxer_1", true))
	fresh(["third"])
	hold_hero = true
	post(HOME + Vector2(110.0, 0.0))
	await cast()
	await finish()
	check("third", "the shower: three of ten", B.RAIN_MULT * (7.0 + 3.0 * 1.4), dealt(&"boxer_rain", true))


func _t_guard() -> void:
	fresh(["guard"])
	hold_hero = true
	post(HOME + Vector2(110.0, 0.0))
	var full := 40.0 * (1.0 - p.stats.get_stat(&"def"))
	await cast()
	await run(0.3)
	check("guard", "a blow during the shower, with health left: all of it", full, struck())
	await finish()
	p.hp = p.max_hp * 0.35 + full + 1.0
	struck()
	check("guard", "a blow that leaves a little more than 35 %: the next one hurts too", full, struck())
	p.hp = p.max_hp * 0.35 + full - 1.0
	struck()
	await run(0.7)                        # (past the beat every blow gives him)
	check("guard", "under 35 %: nothing hurts him", 0.0, struck_now())
	await run(0.7)
	check("guard", "... 1.4 s later still", 0.0, struck_now())
	await run(0.2)
	check("guard", "... 1.6 s later it is over", full, struck_now())
	await run(9.5)
	p.hp = p.max_hp * 0.3
	struck()
	await run(0.7)
	check("guard", "within 12 s it does not come again", full, struck_now())
	await run(1.0)
	p.hp = p.max_hp * 0.3
	struck()
	await run(0.7)
	check("guard", "after 12 s it does", 0.0, struck_now())


func _t_air() -> void:
	for on: bool in [false, true]:
		fresh(["air"] if on else [])
		hold_hero = true
		var e := dummy(HOME + Vector2(60.0, 0.0), &"grunt", 1.0)
		check("air", "px an ordinary one goes up (%s)" % ("with" if on else "without"), 88.0 if on else 44.0, await _top(e, 2), 0.1)
		fresh(["air"] if on else [])
		hold_hero = true
		e = post(HOME + Vector2(66.0, 0.0))
		e.z = 60.0
		p.start_action(p.job.basic(p, 0))
		while p.acting() and hits.is_empty():
			e.z = 60.0
			await run(0.016)
		check("air", "a blow at one in the air (%s)" % ("with" if on else "without"), B.MULT[0] * (1.0 + B.TR_AIR if on else 1.0), dealt(&"boxer_1"))


func _t_counter() -> void:
	fresh(["counter"])
	hold_hero = true
	post(HOME + Vector2(66.0, 0.0))
	struck()
	await swing(1)
	await swing(1)
	check("counter", "the next basic after a blow, and the one after it", B.MULT[1] * (2.0 + B.TR_COUNTER), dealt(&"boxer_2", true))
	struck()
	await swing(0)
	check("counter", "the one-two: both of its blows", 1.1 * (1.0 + B.TR_COUNTER), dealt(&"boxer_1", true))
	hits.clear()
	struck()
	await run(3.1)
	await swing(1)
	check("counter", "3.1 s later", B.MULT[1], dealt(&"boxer_2", true))


func _t_reach() -> void:
	for on: bool in [false, true]:
		for full: bool in [false, true]:
			fresh(["reach"] if on else [])
			hold_hero = true
			post(HOME + Vector2(119.0, 0.0))
			if full:
				fill(10)
			await swing(0)
			check("reach", "a body 119 px away, gloves %s (%s)" % ["full" if full else "not full", "with" if on else "without"], 2.0 if on and full else 0.0, float(count(&"boxer_1")))


func _t_extra() -> void:
	for kills: int in [0, 1, 4]:
		fresh(["extra"])
		hold_hero = true
		var e := post(HOME + Vector2(110.0, 0.0))
		for i in kills:
			dummy(HOME + Vector2(90.0, -30.0 + 16.0 * float(i)), &"grunt", 0.0).hp = 1.0
		await cast()
		await finish()
		var n := 0
		for h in hits:
			n += 1 if h.e == e and h.tag == &"boxer_rain" else 0
		check("extra", "blows with %d kills" % kills, [12.0, 14.0, 16.0, 16.0, 16.0][kills], float(n))


# --- handed down ----------------------------------------------------------------------------------------------------------

func _l_count() -> void:
	fresh(["legacy:boxer:count"], false, &"knight")
	hold_hero = true
	post(HOME + Vector2(76.0, 0.0))
	var was := aspd()
	await swing(0)
	check("l_count", "attack speed after one basic", was + 0.02, aspd())
	for i in 9:
		await swing(i % 3)
	check("l_count", "... after ten", was + 0.12, aspd())
	await run(2.7)
	check("l_count", "... 2.7 s later", was, aspd())


func _l_fly() -> void:
	fresh(["legacy:boxer:fly"], false, &"knight")
	hold_hero = true
	post(HOME + Vector2(76.0, 0.0))
	post(HOME + Vector2(200.0, 0.0))
	for i in 8:
		await swing(i % 3)
	await run(0.3)
	check("l_fly", "gloves in eight basics, two bodies each", 4.0, float(count(&"boxer_leg_fly")))
	check("l_fly", "... 80 % each", 3.2, dealt(&"boxer_leg_fly", true))
	fresh(["legacy:boxer:fly"], false, &"knight")
	hold_hero = true
	var e := dummy(HOME + Vector2(120.0, 0.0), &"grunt", 0.0)
	for i in 4:
		p.emit2(&"basic_swing", 100 + i, &"x")
	await run(0.8)
	print("KIT the glove pushes a free body %d px" % int(e.position.x - HOME.x - 120.0))


func _l_rain() -> void:
	fresh(["legacy:boxer:rain"], false, &"knight")
	hold_hero = true
	post(HOME + Vector2(100.0, 0.0))
	await cast(&"sub")
	var cd := p.cd_sub.left()
	await finish()
	check("l_rain", "blows", 7.0, float(count(&"boxer_sub_rain")))
	check("l_rain", "all of it", B.LEG_RAIN_MULT * float(B.LEG_RAIN_N) + B.LEG_RAIN_LAST, dealt(&"boxer_sub_rain", true) + dealt(&"boxer_sub_last", true))
	check("l_rain", "cooldown", 12.0, cd, 0.06)
	for elite: bool in [false, true]:
		fresh(["legacy:boxer:rain"], false, &"knight")
		hold_hero = true
		var e := dummy(HOME + Vector2(80.0, 0.0), &"grunt", 0.0)
		e.is_elite = elite
		await cast(&"sub")
		await run(0.5)
		yes("l_rain", "an elite is not held" if elite else "an ordinary one is held still", (e.stun_t > 0.0) != elite)
		await finish()


## Nothing of a stage is left for the next one, nothing of a run for the next run.
func _clean() -> void:
	fresh(["third"])
	hold_hero = true
	post(HOME + Vector2(66.0, 0.0))
	await swing(0)
	yes("clean", "he remembers whom he hit", not (p.job.get(&"_third") as Dictionary).is_empty())
	p.emit1(&"stage_start", 6)
	yes("clean", "a new stage: forgotten", (p.job.get(&"_third") as Dictionary).is_empty())
	fresh()
	check("clean", "a new run: his own speed", 1.0, aspd())
	# interrupted in the middle of the shower: nothing goes on by itself
	hold_hero = true
	post(HOME + Vector2(110.0, 0.0))
	await cast()
	await run(0.5)
	p.cancel_action()
	hits.clear()
	await run(1.0)
	check("clean", "blows after the shower was cut off", 0.0, float(hits.size()))


# --- strips -----------------------------------------------------------------------------------------------------------------

func begin_strip(what: String) -> void:
	match what:
		"full":
			fill(9)
			p.start_action(p.job.basic(p, 0))
		"left", "left-skill":
			for e: Enemy in w.enemies:
				e.position.x = 2.0 * p.position.x - e.position.x
			p.aim = Vector2.LEFT
			if what == "left":
				p.start_action(p.job.basic(p, 0))
			else:
				p.start_action(p.job.skill(p))
		"fly":
			p.job.call(&"_leg_fly", p)
		"shock":
			p.job.awaken(p)
			p.aim = Vector2.RIGHT
			p.start_action(p.job.get(&"_act_str"))
		"hurt":
			struck(30.0)
			p.start_action(p.job.basic(p, 1))
