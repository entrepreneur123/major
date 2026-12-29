extends "res://src/test/job_kit.gd"
## 메딕's own checks: every number his texts state, with real blows, real swings and real bottles — with the card,
## without it, and with its condition off.
##   run.sh 170 headless --tool=medic_check --play --nosave --fixed --stage=5 --job=medic [--kit-only=care,poison]

const M := preload("res://src/jobs/medic.gd")
const POISON := &"medic_poison"
const DOSE := &"medic_dose"


func job_id() -> StringName:
	return &"medic"


func rows() -> Array:
	return [["care", _care], ["basics", _basics], ["poison", _poison], ["bottle", _bottle], ["awakened", _awakened],
		["more", _more], ["fast", _fast], ["shove", _shove], ["hurry", _hurry], ["spread", _spread], ["last", _last],
		["taint", _taint], ["weak", _weak], ["leg_care", _leg_care], ["leg_poison", _leg_poison], ["leg_bottle", _leg_bottle], ["leg_far", _leg_far], ["all", _all]]


func begin_strip(what: String) -> void:
	match what:
		"care":                              # the wait and the treatment (two blows, then the last bit of the wait)
			hurt(30.0)
			p.job.set(&"_wait", 0.45)
		"shove":
			hurt(30.0)
			p.job.set(&"_wait", 0.2)
		"poison":
			auto()


# --- helpers -------------------------------------------------------------------------------------------------------------

## A blow that stays: his life is not filled up again. Returns what it took.
func hurt(amount: float) -> float:
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	var was := p.hp
	w.hurt_player(amount, p.position + Vector2(60.0, 0.0))
	return was - p.hp


## Seconds from now until his life goes up (0 = never within `most`), and what came back.
func back(most: float) -> Vector2:
	var t0 := G.t
	var was := p.hp
	while G.t - t0 < most:
		await run(0.016)
		if p.hp > was + 0.001:
			return Vector2(G.t - t0, p.hp - was)
	return Vector2.ZERO


## Seconds from now until `e` is free of its slow, and the slow it had at the start.
func slowed(e: Enemy, most: float = 9.0) -> Vector2:
	var t0 := G.t
	var mul := e.speed_mul()
	while G.t - t0 < most and e.speed_mul() < 0.999:
		await run(0.016)
	return Vector2(G.t - t0, mul)


func ticks_on(e: Enemy) -> int:
	var n := 0
	for h in hits:
		n += 1 if h.tag == POISON and h.e == e else 0
	return n


func got_on(e: Enemy, tag: StringName) -> float:
	var sum := 0.0
	for h in hits:
		if h.tag == tag and h.e == e:
			sum += float(h.x)
	return sum


## One bottle, to the burst and a little on.
func throw_one() -> void:
	p.cd_skill.reset()
	await cast()
	await run(1.0)


# --- 응급 치료 -------------------------------------------------------------------------------------------------------------

func _care() -> void:
	fresh()
	var took := hurt(30.0)
	var r: Vector2 = await back(6.0)
	check("care", "seconds without a blow", 4.0, r.x, 0.02)
	check("care", "comes back, share of the %.1f a blow took" % took, 0.50, r.y / took)
	r = await back(6.0)
	check("care", "and nothing more after that", 0.0, r.y)

	fresh()
	took = hurt(20.0)
	await run(3.0)
	took += hurt(20.0)
	r = await back(6.0)
	check("care", "a second blow after 3 s: the wait starts again", 4.0, r.x, 0.02)
	check("care", "both blows count, share", 0.50, r.y / took)

	fresh()
	r = await back(5.0)
	check("care", "unhurt: nothing", 0.0, r.y)
	hurt(30.0)
	p.hp = p.max_hp - 3.0
	r = await back(5.0)
	check("care", "never over his full life", 3.0, r.y)

	fresh()
	p.add_shield(20.0)
	took = hurt(30.0)
	r = await back(5.0)
	check("care", "what a shield ate is not counted: share of the %.1f lost" % took, 0.50, r.y / took)
	fresh()
	p.add_shield(30.0)
	hurt(10.0)
	yes("care", "a blow the shield took whole starts nothing", float(p.job.get(&"_wait")) == 0.0)

	# a run left and taken up again
	fresh()
	took = hurt(30.0)
	await run(1.5)
	var kept := p.pack_keeps()
	var hp_was := p.hp
	fresh()
	p.hp = hp_was
	p.unpack_keeps(kept)
	r = await back(6.0)
	check("care", "saved 1.5 s after the blow: seconds left", 2.5, r.x, 0.02)
	check("care", "saved 1.5 s after the blow: share", 0.50, r.y / took)


# --- basics and poison ------------------------------------------------------------------------------------------------------

func _basics() -> void:
	for i in 3:
		fresh()
		var e := post(HOME + Vector2(80.0, 0.0))
		await swing(i)
		check("basics", "basic %d" % (i + 1), M.MULT[i], dealt(StringName("medic_%d" % (i + 1))))
		yes("basics", "basic %d %s" % [i + 1, "poisons" if i == 2 else "does not poison"], (e.stack_n(POISON) > 0) == (i == 2))
	# the deep push runs a line through
	fresh()
	hold_hero = true
	var line: Array[Enemy] = []
	for x: float in [60.0, 105.0, 150.0]:
		line.append(post(HOME + Vector2(x, 0.0)))
	var beside := post(HOME + Vector2(90.0, 86.0))
	await swing(2)
	for i in 3:
		check("basics", "deep push, body %d of the line" % (i + 1), M.MULT[2], got_on(line[i], &"medic_3"))
	check("basics", "deep push, a body beside the line", 0.0, got_on(beside, &"medic_3"))
	# he starts to swing at a body this far off: each of the three reaches it, also without the lunge
	for i in 3:
		fresh()
		hold_hero = true
		var far := post(HOME)
		pins[far] = HOME + Vector2(p.engage_reach() + far.radius - 2.0, 0.0)
		await run(0.05)
		await swing(i)
		yes("basics", "basic %d reaches from where he starts to swing" % (i + 1), got_on(far, StringName("medic_%d" % (i + 1))) > 0.0)


func _poison() -> void:
	fresh()
	hold_hero = true
	var e := post(HOME + Vector2(80.0, 0.0))
	p.start_action(p.job.basic(p, 2))
	while e.stack_n(POISON) == 0 and p.acting():
		await run(0.001)
	var r: Vector2 = await slowed(e)
	check("poison", "slowed for (s)", 4.0, r.x, 0.02)
	check("poison", "speed while poisoned", 0.75, r.y)
	await run(1.0)
	check("poison", "ticks in 4 s", 8.0, float(ticks_on(e)))
	check("poison", "a tick", M.POISON_MULT, dealt(POISON))


# --- 약병 던지기 --------------------------------------------------------------------------------------------------------------

## Everything at once: his eight cards, awakened, two cards of other jobs, hands at their limit, a wide area, and
## blows all the while. Afterwards he stands still, holds his needle and nothing of the fight is left on him.
func _all() -> void:
	var cards: Array = ["legacy:knight:block", "legacy:archer:pierce", "legacy:knight:cut"]
	for t: Dictionary in JobDB.create(job_id()).traits():
		cards.append(String(t.id))
	fresh(cards, true)
	p.stats.add(&"kit_fast", &"aspd", 0.9, "buff")          # (short of the limit: what 급한 손 adds shows)
	p.stats.add(&"kit_wide", &"area", 0.6, "buff")
	var hands := p.stats.get_stat(&"aspd")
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
		hurt(3.0)
		p.hp = p.max_hp * 0.5
		await run(0.21)
	p.job.combo_len = 0
	for e: Enemy in w.enemies.duplicate():
		e.dead = true
		e.queue_free()
	w.enemies.clear()
	await run(6.0)
	yes("all", "%d hits, and he can act again" % hits.size(), hits.size() > 100 and not p.acting() and p.job.combo_len == 0)
	check("all", "attack speed after the treatment", hands, p.stats.get_stat(&"aspd"))
	yes("all", "nothing waits any more", p.job.get(&"_wait") == 0.0 and p.job.get(&"_lost") == 0.0)


func _bottle() -> void:
	fresh()
	check("bottle", "cooldown", 9.0, p.job.skill_cd)
	hold_hero = true
	# three far off beside each other, one near: it goes for the three
	var three: Array[Enemy] = []
	for v: Vector2 in [Vector2(300.0, 0.0), Vector2(330.0, 40.0), Vector2(330.0, -40.0)]:
		three.append(post(HOME + v))
	var near := post(HOME + Vector2(-90.0, 0.0))
	p.cd_skill.reset()
	await cast()
	while three[0].stack_n(DOSE) == 0 and p.job.get(&"_to_e") != null and G.t < FAR:
		await run(0.001)
		if not p.acting() and hits.size() > 0:
			break
	var r: Vector2 = await slowed(three[0])
	for i in 3:
		check("bottle", "body %d of the group" % (i + 1), 2.4, got_on(three[i], &"medic_bottle"))
	check("bottle", "the lone one near him", 0.0, got_on(near, &"medic_bottle"))
	check("bottle", "slowed for (s)", 4.0, r.x, 0.02)
	check("bottle", "speed under the medicine", 0.70, r.y)
	# more damage while it lasts, as before when it is over
	fresh()
	hold_hero = true
	var e := post(HOME + Vector2(80.0, 0.0))
	await throw_one()
	await swing(0)
	check("bottle", "a jab at a body under the medicine", M.MULT[0] * (1.0 + M.DOSE_VULN), dealt(&"medic_1"))
	await run(3.5)
	hits.clear()
	await swing(0)
	check("bottle", "a jab when it has worn off", M.MULT[0], dealt(&"medic_1"))
	yes("bottle", "without the card no poison in it", e.stack_n(POISON) == 0)
	# how wide it splashes, and how far he throws
	fresh()
	hold_hero = true
	var mid := HOME + Vector2(0.0, -180.0)
	for x: float in [-9.0, 0.0, 9.0]:              # it goes for the thickest group: these three
		post(mid + Vector2(0.0, x))
	var rim := post(mid + Vector2(0.0, 0.0))
	pins[rim] = mid + Vector2(114.0 + rim.radius, 0.0)
	var out := post(mid)
	pins[out] = mid + Vector2(-126.0 - out.radius, 0.0)
	await run(0.05)
	await throw_one()
	print("KIT rim %.2f outside %.2f, 114 and 126 px from the middle" % [got_on(rim, &"medic_bottle"), got_on(out, &"medic_bottle")])
	yes("bottle", "a body on its rim is hit, one outside is not", got_on(rim, &"medic_bottle") > 0.0 and got_on(out, &"medic_bottle") == 0.0)
	fresh()
	hold_hero = true
	e = post(HOME + Vector2(376.0 if HOME.x + 376.0 < Cfg.ARENA.end.x - 20.0 else 300.0, 0.0))
	await throw_one()
	yes("bottle", "thrown %d px far" % int(e.position.x - HOME.x), got_on(e, &"medic_bottle") > 0.0)


# --- 구급대장 -------------------------------------------------------------------------------------------------------------------

func _awakened() -> void:
	fresh([], true)
	hold_hero = true
	var at: Array[Vector2] = [Vector2(230.0, 0.0), Vector2(-230.0, 0.0), Vector2(0.0, -260.0)]
	var es: Array[Enemy] = []
	for v in at:
		es.append(post(HOME + v))
	await throw_one()
	await run(0.3)
	for i in 3:
		check("awakened", "three bottles: group %d" % (i + 1), 1.6, got_on(es[i], &"medic_bottle"))
	# the push poisons everyone round the one it went through
	for on: bool in [false, true]:
		fresh([], on)
		hold_hero = true
		post(HOME + Vector2(80.0, 0.0))
		var beside := post(HOME + Vector2(96.0, 92.0))
		var far := post(HOME + Vector2(80.0, 190.0))
		await swing(2)
		yes("awakened", "a body beside the target is %s" % ("poisoned" if on else "not poisoned before the awakening"), (beside.stack_n(POISON) > 0) == on)
		yes("awakened", "a body far from it is not", far.stack_n(POISON) == 0)
		check("awakened", "and the splash it takes", 0.6 if on else 0.0, got_on(beside, &"medic_splash"))
		check("awakened", "not the push itself", 0.0, got_on(beside, &"medic_3"))


# --- the eight of his own -------------------------------------------------------------------------------------------------------

func _more() -> void:
	for on: bool in [false, true]:
		fresh(["more"] if on else [])
		var took := hurt(30.0)
		var r: Vector2 = await back(6.0)
		check("more", "comes back %s" % ("with it" if on else "without it"), 0.70 if on else 0.50, r.y / took)


func _fast() -> void:
	for on: bool in [false, true]:
		fresh(["fast"] if on else [])
		hurt(30.0)
		var r: Vector2 = await back(6.0)
		check("fast", "seconds %s" % ("with it" if on else "without it"), 3.0 if on else 4.0, r.x, 0.02)


func _shove() -> void:
	for on: bool in [false, true]:
		fresh(["shove"] if on else [])
		hold_hero = true
		var e := dummy(HOME + Vector2(90.0, 0.0), &"grunt", 0.0)
		var far := dummy(HOME + Vector2(-190.0, 0.0), &"grunt", 0.0)
		hurt(20.0)
		await run(0.02)
		p.job.set(&"_wait", 0.05)
		e.stun_t = 3.0
		far.stun_t = 3.0
		e.position = HOME + Vector2(90.0, 0.0)
		far.position = HOME + Vector2(-190.0, 0.0)
		var a := p.position.distance_to(e.position)
		var b := p.position.distance_to(far.position)
		var at := p.position
		await run(0.7)
		print("KIT shove %s: %.0f px, one at 190 px: %.0f px" % ["on" if on else "off", at.distance_to(e.position) - a, at.distance_to(far.position) - b])
		check("shove", "pushed off (px) %s" % ("with it" if on else "without it"), 120.0 if on else 0.0, at.distance_to(e.position) - a, 0.05 if on else 8.0)
		check("shove", "a body out of its 130 px", 0.0, at.distance_to(far.position) - b, 8.0)


func _hurry() -> void:
	for on: bool in [false, true]:
		fresh(["hurry"] if on else [])
		var base := p.stats.get_stat(&"aspd")
		hurt(30.0)
		check("hurry", "attack speed while he waits, %s" % ("with it" if on else "without it"), 1.20 if on else 1.0, p.stats.get_stat(&"aspd") / base)
		await run(3.9)
		check("hurry", "... still at 3.9 s", 1.20 if on else 1.0, p.stats.get_stat(&"aspd") / base)
		await run(0.3)
		check("hurry", "... after the treatment", 1.0, p.stats.get_stat(&"aspd") / base)


func _spread() -> void:
	for on: bool in [false, true]:
		fresh(["spread"] if on else [])
		hold_hero = true
		var e := post(HOME + Vector2(80.0, 0.0))
		await swing(2)
		var next := post(HOME + Vector2(80.0, -150.0))
		var third := post(HOME + Vector2(80.0, 230.0))
		await run(0.02)
		yes("spread", "not before it is struck again", next.stack_n(POISON) == 0)
		w.hit_one(e, Hit.make(&"basic", 1.0, &"light").with_origin(p.position))
		await run(0.02)
		yes("spread", "the nearest is %s" % ("poisoned" if on else "not poisoned without it"), (next.stack_n(POISON) > 0) == on)
		yes("spread", "only the nearest", third.stack_n(POISON) == 0)
		if on:
			var r: Vector2 = await slowed(next)
			check("spread", "for (s)", 4.0, r.x, 0.02)
	fresh(["spread"])
	hold_hero = true
	var clean := post(HOME + Vector2(80.0, 0.0))
	var other := post(HOME + Vector2(80.0, -150.0))
	w.hit_one(clean, Hit.make(&"basic", 1.0, &"light").with_origin(p.position))
	await run(0.02)
	yes("spread", "one that has no poison hands nothing on", other.stack_n(POISON) == 0)
	clean.add_stack(POISON, 1, 1, 4.0)
	w.hit_one(clean, Hit.make(&"skill", 1.0, &"skill").with_origin(p.position))
	await run(0.02)
	yes("spread", "the skill carries nothing over", other.stack_n(POISON) == 0)


func _last() -> void:
	for on: bool in [false, true]:
		fresh(["last"] if on else [])
		hold_hero = true
		var e := post(HOME + Vector2(80.0, 0.0))
		p.start_action(p.job.basic(p, 2))
		while e.stack_n(POISON) == 0 and p.acting():
			await run(0.001)
		var r: Vector2 = await slowed(e)
		await run(0.6)
		check("last", "slowed for (s) %s" % ("with it" if on else "without it"), M.POISON_DUR + (M.TR_LAST if on else 0.0), r.x, 0.02)
		check("last", "ticks %s" % ("with it" if on else "without it"), (M.POISON_DUR + (M.TR_LAST if on else 0.0)) / M.POISON_TICK, float(ticks_on(e)))
		check("last", "a tick %s" % ("with it" if on else "without it"), M.POISON_MULT * (M.TR_LAST_K if on else 1.0), dealt(POISON))


func _taint() -> void:
	for on: bool in [false, true]:
		fresh(["taint"] if on else [])
		hold_hero = true
		var e := post(HOME + Vector2(200.0, 0.0))
		await throw_one()
		yes("taint", "poison from the bottle %s" % ("with it" if on else "without it"), (e.stack_n(POISON) > 0) == on)
		await run(4.5)
		check("taint", "ticks", 8.0 if on else 0.0, float(ticks_on(e)))
		for ill: bool in [false, true]:
			fresh(["taint"] if on else [])
			hold_hero = true
			var o := post(HOME + Vector2(200.0, 0.0))
			if ill:
				o.add_stack(POISON, 1, 1, 60.0)
			hits.clear()
			await throw_one()
			check("taint", "the bottle on somebody %s, %s" % ["poisoned" if ill else "well", "with it" if on else "without it"], M.SK_MULT * (1.0 + M.TR_TAINT if on and ill else 1.0), dealt(&"medic_bottle"))


func _weak() -> void:
	for on: bool in [false, true]:
		fresh(["weak"] if on else [])
		hold_hero = true
		var e := post(HOME + Vector2(200.0, 0.0))
		var was := e.dmg
		await throw_one()
		check("weak", "its damage under the medicine, %s" % ("with it" if on else "without it"), 0.85 if on else 1.0, e.dmg / was)
		await throw_one()
		check("weak", "a second bottle does not add up", 0.85 if on else 1.0, e.dmg / was)
		await run(4.2)
		check("weak", "when it has worn off", 1.0, e.dmg / was)
	# a real blow of a real body, and one it was already winding up when the bottle came
	var took: Array[float] = []
	for how in 3:
		fresh(["weak"])
		hold_hero = true
		var e := w.spawn_enemy(&"grunt", HOME + Vector2(66.0, 0.0), {"instant": true, "stage": 5, "hp": FAR})
		e.targetable = true
		if how == 1:
			p.job.call(&"_dose", e)
		var was := p.hp
		var t0 := G.t
		while p.hp >= was and G.t - t0 < 20.0:
			await run(0.016)
			if how == 1:
				p.job.call(&"_dose", e)
			elif how == 2 and e.stack_n(DOSE) == 0 and not e.telegraphs.is_empty():
				p.job.call(&"_dose", e)
		took.append(was - p.hp)
	check("weak", "a real blow of %.2f under the medicine" % took[0], 0.85, took[1] / maxf(took[0], 0.01))
	check("weak", "the blow it was winding up", 0.85, took[2] / maxf(took[0], 0.01))


# --- handed down ------------------------------------------------------------------------------------------------------------------

func _leg_care() -> void:
	fresh(["legacy:medic:care"], false, StringName(host))
	var took := hurt(30.0)
	var r: Vector2 = await back(7.0)
	check("leg_care", "seconds without a blow on %s" % host, 5.0, r.x, 0.02)
	check("leg_care", "comes back, share", 0.25, r.y / took)
	fresh([], false, StringName(host))
	hurt(30.0)
	r = await back(6.0)
	check("leg_care", "without it", 0.0, r.y)


func _leg_poison() -> void:
	for on: bool in [false, true]:
		fresh(["legacy:medic:poison"] if on else [], false, StringName(host))
		hold_hero = true
		var e := post(HOME + Vector2(80.0, 0.0))
		var first := 0
		for i in 8:
			await swing(i % 3)
			if e.stack_n(POISON) > 0 and first == 0:
				first = i + 1
		check("leg_poison", "poisoned first by basic no.", float(M.LEG_POISON_EVERY) if on else 0.0, float(first))
		if on:
			check("leg_poison", "a tick", M.POISON_MULT, dealt(POISON))
			check("leg_poison", "speed", 0.75, e.speed_mul())


## A shot is still on its way when the next one leaves: the fourth poisons all the same.
func _leg_far() -> void:
	for main: StringName in [&"archer", &"mage"]:
		fresh(["legacy:medic:poison"], false, main)
		hold_hero = true
		p.stats.add(&"kit_fast", &"aspd", 1.2, "buff")
		var e := post(HOME + Vector2(330.0, 0.0))
		var seen := [0, 0]
		p.on(&"basic_swing", func(_id: int, _tag: StringName) -> void: seen[0] += 1, &"kit_far")
		p.on(&"basic_hit", func(_h: Hit, b: Enemy) -> void:
			if b.stack_n(POISON) > 0:
				seen[1] += 1
				b.take_stack(POISON), &"kit_far")
		auto()
		await run(12.0)
		p.job.combo_len = 0
		await run(1.0)
		check("leg_far", "%s: poisoned, of %d swings" % [main, seen[0]], floorf(seen[0] / float(M.LEG_POISON_EVERY)), float(seen[1]))
		p.stats.remove(&"kit_fast")


func _leg_bottle() -> void:
	fresh(["legacy:medic:bottle"], false, StringName(host))
	hold_hero = true
	var e := post(HOME + Vector2(200.0, 0.0))
	await cast(&"sub")
	check("leg_bottle", "cooldown", 12.0, p.cd_sub.left(), 0.02)
	await run(1.0)
	check("leg_bottle", "the burst", M.LEG_SK_MULT, got_on(e, &"medic_bottle"))
	check("leg_bottle", "damage it takes", 1.15, e.vuln_mul())
	check("leg_bottle", "speed", 0.70, e.speed_mul())
	await run(3.9)
	check("leg_bottle", "after 4 s", 1.0, e.vuln_mul())
