extends "res://src/test/job_kit.gd"
## Dev tool: every number in the texts of the 요리사, proved on real enemies with real swings: with the card,
## without it, and with its condition off. See job_kit.gd for how to run it.
## Own strips: hot (a combo with the hot pan), spread, air, reach, drag, smack (handed down), skill-hot.

const K := preload("res://src/jobs/cook.gd")
const NEAR := HOME + Vector2(70.0, 0.0)


func job_id() -> StringName:
	return &"cook"


func rows() -> Array:
	return [["base", _base], ["heat", _heat], ["toss", _toss], ["awakened", _awakened], ["quick", _quick], ["long", _long], ["spread", _spread],
		["air", _air], ["bonk", _bonk], ["guard", _guard], ["reach", _reach], ["drag", _drag],
		["leg_heat", _leg_heat], ["leg_smack", _leg_smack], ["leg_toss", _leg_toss], ["keep", _keep], ["hand", _hand]]


func begin_strip(what: String) -> void:
	match what:
		"hot":
			p.job._set_heat(104.0)
			auto()
		"skill-hot":
			p.job._set_heat(104.0)
			Pad.press(&"skill")
		"spread":
			for e: Enemy in w.enemies:
				p.job._ignite(e)
				break
			w.hit_one(w.enemies[0], Hit.make(&"basic", 1.0e12, &"heavy").with_origin(p.position))
		"air":
			for e: Enemy in w.enemies:
				e.stun_t = 0.4
			auto()
		"drag":
			Pad.press(&"skill")
		"smack":
			fresh(["legacy:cook:smack"], false, StringName(host))
			for i in 5:
				dummy(HOME + Vector2([84.0, 118.0, 104.0, -96.0, 168.0][i], [8.0, -52.0, 62.0, 30.0, 4.0][i]))
			(p.vars[&"cook_legacy"] as Object).set(&"_leg_n", 3)
			p.start_action(p.job.basic(p, 0))


func _word(on: bool) -> String:
	return "with it" if on else "without it"


# --- the job itself -----------------------------------------------------------------------------------------------

func _base() -> void:
	fresh()
	hold_hero = true
	var e := post(NEAR)
	for i in 3:
		await swing(i)
	check("base", "smack 1", 0.95, dealt(&"cook_1"))
	check("base", "smack 2", 0.95, dealt(&"cook_2"))
	check("base", "the bonk", 1.4, dealt(&"cook_3"))
	p.armor_until = G.t + 9.0            # (it is awake now, and a blow of its own must not break his swing)
	e.stun_t = 0.0
	hits.clear()
	await swing(2)
	check("base", "its stun (s)", 0.4, float(hits[0].stunned) if not hits.is_empty() else -1.0)
	for i in 2:
		e.stun_t = 0.0
		hits.clear()
		await swing(i)
		check("base", "smack %d does not stun (s)" % (i + 1), 0.0, float(hits[0].stunned) if not hits.is_empty() else -1.0)


## The bodies it takes to heat the pan, one swing after the other (0 = never).
func _bodies_to_hot(limit: int) -> int:
	hits.clear()
	for i in limit:
		await swing(i % 2)
		if p.job.hot():
			return hits.size()
	return 0


func _heat() -> void:
	fresh()
	hold_hero = true
	post(NEAR)
	check("heat", "blows until the pan is hot", 6.0, float(await _bodies_to_hot(12)))
	var t0 := float(hits[-1].t)
	while p.job.hot():
		await run(0.016)
	check("heat", "it stays hot (s)", 4.0, G.t - t0, 0.02)
	fresh()
	hold_hero = true
	post(NEAR)
	post(NEAR + Vector2(8.0, 22.0))
	await swing(0)
	await swing(1)
	yes("heat", "two at once: 4 of 6 after two swings, still cold", not p.job.hot() and p.job._heat == 4)
	await swing(0)
	yes("heat", "two at once: hot after three swings", p.job.hot())
	fresh()
	hold_hero = true
	var e := post(NEAR)
	p.job._set_heat(104.0)
	await swing(0)
	check("heat", "hot: smack 1 +15%", 0.95 * 1.15, dealt(&"cook_1"))
	await swing(2)
	check("heat", "hot: the bonk +15%", 1.4 * 1.15, dealt(&"cook_3"))
	var last := G.t - 0.0
	while p.job._burns.any(func(b: RefCounted) -> bool: return b.e == e):
		await run(0.016)
	var burn := 0.0
	var after := 0.0
	for h in hits:
		if h.tag == &"cook_3":
			last = float(h.t)
		if h.tag == &"cook_burn":
			burn += float(h.x)
			after = maxf(after, float(h.t))
	yes("heat", "touched again it burns on, not twice (%.0f%% in all)" % (burn * 100.0), burn > 0.449 and burn < 0.6)
	yes("heat", "3 s from the last blow (%.2f)" % (after - last), after - last > 2.4 and after - last < 3.05)
	fresh()
	hold_hero = true
	post(NEAR)
	p.job._set_heat(100.05)
	await run(0.0)
	p.job._ignite(w.enemies[0])
	await run(3.4)
	check("heat", "one fire: 45% in 3 s", 0.45, dealt(&"cook_burn", true))
	check("heat", "in six small ticks", 6.0, float(count(&"cook_burn")))
	hits.clear()
	await swing(0)
	check("heat", "cold: plain again", 0.95, dealt(&"cook_1"))
	await run(1.0)
	check("heat", "cold: nothing burns", 0.0, dealt(&"cook_burn", true))
	fresh()
	post(NEAR)
	await cast()
	await finish()
	check("heat", "볶기 does not warm the pan", 0.0, float(p.job._heat))


func _toss() -> void:
	fresh()
	var a := dummy(HOME + Vector2(120.0, 10.0), &"grunt", 0.0)
	var b := dummy(HOME + Vector2(60.0, -50.0), &"grunt", 0.0)
	a.armor_until = G.t + 9.0            # in the middle of a blow of its own: that is no help
	var boss := dummy(HOME + Vector2(95.0, 40.0), &"grunt", 0.0)
	boss.is_boss = true
	var elite := dummy(HOME + Vector2(100.0, -20.0), &"grunt", 0.0)
	elite.is_elite = true
	var far := dummy(HOME + Vector2(190.0, 0.0), &"grunt", 0.0)
	var behind := dummy(HOME + Vector2(-120.0, 0.0), &"grunt", 0.0)
	var at := {boss: boss.position, elite: elite.position}
	await cast()
	var top := {a: 0.0, b: 0.0, boss: 0.0, elite: 0.0}
	var up := 0.0
	var acts := false
	while p.acting():
		await run(0.016)
		for e: Enemy in top:
			top[e] = maxf(float(top[e]), e.z)
		if a.z > 0.5:
			up += 0.0167
			acts = acts or a.state != &"idle" and a.stagger_t <= 0.0 and a.stun_t <= 0.0
	var heap := p.position + p.aim * 78.0
	check("toss", "up: 200%", 2.0, dealt(&"cook_toss_up"))
	check("toss", "down: 180%", 1.8, dealt(&"cook_toss_down"))
	check("toss", "four in front are hit by both", 8.0, float(count(&"cook_toss_up") + count(&"cook_toss_down")))
	yes("toss", "they fly %d and %d px high" % [int(top[a]), int(top[b])], float(top[a]) > 90.0 and float(top[b]) > 90.0)
	yes("toss", "for %.2f s, and cannot act" % up, up > 0.7 and up < 1.0 and not acts)
	yes("toss", "a boss stays on the floor (%d px), an elite hops (%d px)" % [int(top[boss]), int(top[elite])], float(top[boss]) < 1.0 and float(top[elite]) > 15.0 and float(top[elite]) < 40.0)
	yes("toss", "the two come down together (%d px apart, was %d)" % [int(a.position.distance_to(b.position)), 85], a.position.distance_to(b.position) < 60.0)
	yes("toss", "in front of him (%d px from the heap)" % int(a.position.distance_to(heap)), a.position.distance_to(heap) < 60.0)
	yes("toss", "everybody stands on the floor again", a.z <= 0.0 and b.z <= 0.0 and elite.z <= 0.0)
	yes("toss", "nobody behind or too far was touched", _hits_on(far) == 0 and _hits_on(behind) == 0)
	yes("toss", "elite and boss were not carried", (elite.position - Vector2(at[elite])).length() < 60.0 and (boss.position - Vector2(at[boss])).length() < 60.0)


func _hits_on(e: Enemy) -> int:
	var n := 0
	for h in hits:
		n += 1 if h.e == e else 0
	return n


func _awakened() -> void:
	fresh([], true)
	dummy(HOME + Vector2(80.0, 0.0), &"grunt", 0.0)
	var top := 0.0
	var flights := 0
	var was := 0.0
	var e := w.enemies[0]
	await cast()
	while p.acting():
		await run(0.016)
		top = maxf(top, e.z)
		flights += 1 if was <= 50.0 and e.z > 50.0 else 0
		was = e.z
	check("awakened", "볶기: up 200%", 2.0, dealt(&"cook_toss_up"))
	check("awakened", "and again 200%", 2.0, dealt(&"cook_toss_mid"))
	check("awakened", "down 260%", 2.6, dealt(&"cook_toss_down"))
	yes("awakened", "it flew twice (%d times, %d px)" % [flights, int(top)], flights == 2)
	fresh([], true)
	hold_hero = true
	post(NEAR)
	for i in 3:
		await swing(i)
	check("awakened", "smack 1 +30%", 0.95 * 1.3, dealt(&"cook_1"))
	check("awakened", "smack 2 +30%", 0.95 * 1.3, dealt(&"cook_2"))
	check("awakened", "the bonk +30%", 1.4 * 1.3, dealt(&"cook_3"))
	yes("awakened", "hot for 5 s", absf(p.job.hot_time() - 5.0) < 0.001)
	for i in 3:
		await _far_edge(i, "awakened", "reach of basic %d +12%%" % (i + 1), [98.0, 94.0, 92.0][i] * 1.12)


# --- the eight -----------------------------------------------------------------------------------------------------

func _quick() -> void:
	for on: bool in [true, false]:
		fresh(["quick"] if on else [])
		hold_hero = true
		post(NEAR)
		check("quick", "%s: blows until the pan is hot" % _word(on), float(K.TR_QUICK if on else K.HEAT_NEED), float(await _bodies_to_hot(12)))


func _long() -> void:
	for on: bool in [true, false]:
		for awake: bool in [false, true]:
			fresh(["long"] if on else [], awake)
			hold_hero = true
			post(NEAR)
			await _bodies_to_hot(12)
			var t0 := float(hits[-1].t)
			while p.job.hot():
				await run(0.016)
			check("long", "%s%s: hot (s)" % [_word(on), ", awakened" if awake else ""], (K.HOT_TIME_AWAKE if awake else K.HOT_TIME) + (K.TR_LONG if on else 0.0), G.t - t0, 0.02)


func _spread() -> void:
	for mode: String in ["with it", "without it", "it did not burn"]:
		fresh([] if mode == "without it" else ["spread"])
		var a := dummy(HOME + Vector2(80.0, 0.0))
		var near := [dummy(HOME + Vector2(150.0, 0.0)), dummy(HOME + Vector2(90.0, -90.0)), dummy(HOME + Vector2(80.0, 120.0))]
		dummy(HOME + Vector2(80.0, 170.0))
		dummy(HOME + Vector2(-190.0, 0.0))
		if mode != "it did not burn":
			p.job._ignite(a)
			p.job._ignite(near[0])           # (a plain flame on him: the big one takes its place)
		await run(0.05)
		w.hit_one(a, Hit.make(&"basic", 1.0e12, &"heavy").with_origin(p.position))
		hits.clear()
		await run(3.4)
		var plain := K.BURN_MULT * K.BURN_TICKS
		var want := plain * K.TR_SPREAD_K if mode == "with it" else 0.0
		var got: Array[float] = [0.0, 0.0, 0.0]
		var other := 0.0
		for h in hits:
			if h.tag == &"cook_burn":
				var i := near.find(h.e)
				if i >= 0:
					got[i] += float(h.x)
				else:
					other += float(h.x)
		check("spread", "%s: the nearest burns" % mode, want if want > 0.0 or mode == "it did not burn" else plain, got[0])
		check("spread", "%s: and the next" % mode, want, got[1])
		check("spread", "%s: and the third" % mode, want, got[2])
		check("spread", "%s: no fourth" % mode, 0.0, other)


func _air() -> void:
	for on: bool in [true, false]:
		fresh(["air"] if on else [])
		hold_hero = true
		var e := post(NEAR)
		await swing(0)
		check("air", "%s: on the floor plain" % _word(on), 0.95, dealt(&"cook_1"))
		hits.clear()
		e.z = 40.0
		e.vz = 300.0
		p.job._fore_hit(p)
		check("air", "%s: in the air" % _word(on), K.MULT[0] * (1.0 + K.TR_AIR if on else 1.0), dealt(&"cook_1"))
		await run(1.0)
		p.start_action(p.job.basic(p, 1))
		var top := 0.0
		var up := 0.0
		for i in 80:
			await run(0.016)
			top = maxf(top, e.z)
			up += 0.0167 if e.z > 0.5 else 0.0
		yes("air", "%s: the backhand throws it %d px high for %.2f s" % [_word(on), int(top), up], up > 0.42 and up < 0.62 and top > 45.0 if on else up < 0.4)
		fresh(["air"] if on else [])
		dummy(NEAR, &"grunt", 0.0)
		auto()
		await run(2.6)
		var best := 0.0
		for h in hits:
			if h.tag == &"cook_3":
				best = maxf(best, float(h.x))
		check("air", "%s: in a real combo the bonk catches it up there" % _word(on), K.MULT[2] * (1.0 + K.TR_AIR if on else 1.0), best)
		# whoever comes down with the pan was in the air, whichever of the two came first in that step
		for awake: bool in [false, true]:
			fresh(["air"] if on else [], awake)
			dummy(HOME + Vector2(80.0, 0.0), &"grunt", 0.0)
			await cast()
			while p.acting():
				await run(0.016)
			var k := 1.0 + K.TR_AIR if on else 1.0
			if awake:
				check("air", "%s: caught once more" % _word(on), 2.0 * k, dealt(&"cook_toss_mid"))
			check("air", "%s: %s comes down with the pan" % [_word(on), "awakened, it" if awake else "it"], (2.6 if awake else 1.8) * k, dealt(&"cook_toss_down"))


func _bonk() -> void:
	for on: bool in [true, false]:
		fresh(["bonk"] if on else [])
		hold_hero = true
		var e := post(NEAR)
		e.stun_t = 0.0
		await swing(2)
		check("bonk", "%s: stun (s)" % _word(on), K.BONK_STUN + (K.TR_BONK if on else 0.0), float(hits[0].stunned) if not hits.is_empty() else -1.0)


func _guard() -> void:
	for on: bool in [true, false]:
		fresh(["guard"] if on else [])
		var full := struck()
		p.start_action(p.job.basic(p, 0))
		await run(0.1)
		check("guard", "%s: before a toss in full" % _word(on), full, struck())
		await finish()
		dummy(p.position + Vector2(90.0, 0.0))
		await cast()
		await run(0.4)
		check("guard", "%s: nothing touches him while they fly" % _word(on), 0.0, struck())
		while count(&"cook_toss_down") == 0 and p.acting():
			await run(0.016)
		var t0 := G.t
		await run(0.2)
		check("guard", "%s: right after the landing" % _word(on), full * (0.5 if on else 1.0), struck())
		while G.t - t0 < 2.8:
			await run(0.016)
		check("guard", "%s: 2.8 s later" % _word(on), full * (0.5 if on else 1.0), struck())
		while G.t - t0 < 3.1:
			await run(0.016)
		check("guard", "%s: 3.1 s later in full" % _word(on), full, struck())


## The furthest edge blow `i` still touches, in 2 px steps.
func _far_edge(i: int, id: String, what: String, want: float) -> void:
	var e: Enemy = pins.keys()[0]
	var far := 0.0
	for gap in range(66, 150, 2):
		var at := HOME + Vector2(e.radius + float(gap), 0.0)
		e.position = at
		pins[e] = at
		hits.clear()
		p.job._heat = 0
		p.aim = Vector2.RIGHT
		[p.job._fore_hit, p.job._back_hit, p.job._bonk_hit][i].call(p)
		if not hits.is_empty():
			far = float(gap)
	check(id, what, want, far, 0.026)
	await run(0.1)


func _reach() -> void:
	for on: bool in [true, false]:
		for hot: bool in [true, false]:
			fresh(["reach"] if on else [])
			hold_hero = true
			post(NEAR)
			p.job._set_heat(160.0 if hot else 0.0)
			for i in 3:
				p.job._heat = 0
				await _far_edge(i, "reach", "%s, %s: basic %d (px)" % [_word(on), "hot" if hot else "cold", i + 1], K.REACH[i] * (1.0 + K.TR_REACH if on and hot else 1.0))
				if not hot:
					p.job._set_heat(0.0)


func _drag() -> void:
	for on: bool in [true, false]:
		fresh(["drag"] if on else [])
		var a := dummy(HOME + Vector2(205.0, 0.0), &"grunt", 0.0)
		var boss := dummy(HOME + Vector2(190.0, 60.0), &"grunt", 0.0)
		boss.is_boss = true
		var out := dummy(HOME + Vector2(260.0, 0.0), &"grunt", 0.0)
		await cast()
		await finish()
		check("drag", "%s: one at 205 px is tossed" % _word(on), 3.8 if on else 0.0, dealt(&"cook_toss_up") + dealt(&"cook_toss_down"))
		yes("drag", "%s: a boss is not pulled" % _word(on), _hits_on(boss) == 0)
		yes("drag", "%s: at 260 px nobody is" % _word(on), _hits_on(out) == 0 and _hits_on(a) == (2 if on else 0))


# --- handed down -----------------------------------------------------------------------------------------------------

func _leg_heat() -> void:
	for on: bool in [true, false]:
		fresh(["legacy:cook:heat"] if on else [], false, StringName(host))
		hold_hero = true
		post(HOME + Vector2(80.0, 0.0))
		var n := [0, 0.0]
		p.on(&"basic_hit", func(h: Hit, _e: Enemy) -> void: n[0] += 0 if h.echo else 1, &"kit2")
		auto()
		var t0 := G.t
		var h0: Object = p.vars.get(&"cook_legacy", null)
		while G.t - t0 < 14.0 and not (h0 != null and h0.hot()):
			await run(0.016)
		if not on:
			check("leg_heat", "without it nothing burns", 0.0, dealt(&"cook_burn", true))
			continue
		check("leg_heat", "blows until it is hot", float(K.LEG_HEAT_NEED), float(n[0]))
		var t1 := G.t
		var plain: Array[float] = []
		while h0.hot():
			await run(0.016)
		check("leg_heat", "hot (s)", 3.0, G.t - t1, 0.02)
		yes("leg_heat", "it burns: ticks of 7.5%", count(&"cook_burn") > 2 and absf(dealt(&"cook_burn") - 0.075) < 0.002)
		plain.clear()


func _leg_smack() -> void:
	for on: bool in [true, false]:
		fresh(["legacy:cook:smack"] if on else [], false, StringName(host))
		hold_hero = true
		var e := post(HOME + Vector2(66.0, 0.0))
		e.stun_t = 0.0
		var swings := [0]
		p.on(&"basic_swing", func(_id: int, _tag: StringName) -> void: swings[0] += 1, &"kit2")
		auto()
		var guard := 0
		while swings[0] < 8 and guard < 1500:
			guard += 1
			await run(0.016)
		p.job.combo_len = 0
		await finish()
		await run(0.3)
		check("leg_smack", "%s: pan blows in %d basics" % [_word(on), swings[0]], float(swings[0] / 4) if on else 0.0, float(count(&"cook_leg_smack")))
		if on:
			check("leg_smack", "damage", 0.8, dealt(&"cook_leg_smack"))
			for h in hits:
				if h.tag == &"cook_leg_smack":
					check("leg_smack", "stun (s)", 0.4, float(h.stun))
					break


func _leg_toss() -> void:
	fresh(["legacy:cook:toss"], false, StringName(host))
	var a := dummy(HOME + Vector2(100.0, 0.0), &"grunt", 0.0)
	await cast(&"sub")
	check("leg_toss", "its wait (s)", 12.0, p.cd_sub.total)
	var top := 0.0
	while p.acting():
		await run(0.016)
		top = maxf(top, a.z)
	check("leg_toss", "up, x attack", K.LEG_TOSS_MULT1, dealt(&"cook_sub_up"))
	check("leg_toss", "down, x attack", K.LEG_TOSS_MULT2, dealt(&"cook_sub_down"))
	yes("leg_toss", "it flies (%d px) and stands again" % int(top), top > 80.0 and a.z <= 0.0)
	fresh(["legacy:cook:toss", "legacy:cook:heat", "legacy:cook:smack"], false, StringName(host))
	post(HOME + Vector2(66.0, 0.0))
	hold_hero = true
	auto()
	await cast(&"sub")
	await run(8.0)
	yes("leg_toss", "all three together: toss, smack and fire", count(&"cook_sub_up") == 1 and count(&"cook_leg_smack") > 0 and count(&"cook_burn") > 0)


## A run left and taken up again: the pan is as warm as it was.
func _keep() -> void:
	fresh()
	p.job._set_heat(4.0)
	check("keep", "warm: 4 of 6", 4.0, p.job._pack_heat())
	p.job._set_heat(102.5)
	yes("keep", "hot for 2.5 s more", p.job.hot() and absf(p.job._pack_heat() - 102.5) < 0.05)
	p.job._set_heat(0.0)
	yes("keep", "cold", not p.job.hot() and p.job._heat == 0)


## What the pictures rest on, when a cast does not end the way it should.
func _hand() -> void:
	fresh()
	dummy(NEAR)
	await cast()
	p.job._big_f = 1.0
	G.fx.clear()                         # the effect that carries the great pan is thrown away
	await finish()
	await run(0.3)
	yes("hand", "after 볶기 he holds his own pan again", p.job._big_f == 0.0)
	fresh()
	p.position = Vector2(Cfg.ARENA.end.x - 10.0, HOME.y)
	p.aim = Vector2.RIGHT
	yes("hand", "at a wall the great pan stays inside", Cfg.ARENA.has_point(p.job._big_at(p) - Vector2(0.0, 6.0)))
