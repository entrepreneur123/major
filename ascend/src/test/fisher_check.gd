extends "res://src/test/job_kit.gd"
## Dev tool: proves the numbers in the texts of the 낚시꾼 (hook, sweep, heave, big fish, net, awakening, his
## eight augments, his three legacies): with the card, without it, and with its condition off.
##   run.sh 170 headless --tool=fisher_check --play --nosave --fixed --stage=5 --job=fisher [--kit-only=fish,net]

const F := preload("res://src/jobs/fisher.gd")


func job_id() -> StringName:
	return &"fisher"


func rows() -> Array:
	return [["hook", _hook], ["sweep", _sweep], ["heave", _heave], ["fish", _fish], ["net", _net], ["rod", _rod], ["king", _king], ["court", _court],
		["often", _often], ["hold", _hold], ["sharp", _sharp], ["second", _second], ["inside", _inside], ["many", _many], ["hide", _hide], ["flop", _flop],
		["leg_fish", _leg_fish], ["leg_hook", _leg_hook], ["leg_net", _leg_net], ["texts2", _numbers]]


# --- the stage ------------------------------------------------------------------------------------------------------

## A body that can be pushed, stunned and thrown. It does nothing of its own for `still` s.
func loose(at: Vector2, what: String = "", still: float = 0.0) -> Enemy:
	var e := dummy(at, &"grunt", still)
	e.is_elite = what == "elite"
	e.is_boss = what == "boss"
	e.is_champ = what == "champ"
	return e


## The next basic is the fish.
func full() -> void:
	p.job.set(&"_n", F.FISH_EVERY)


func near(e: Enemy) -> float:
	return e.position.distance_to(p.position)


func hits_on(e: Enemy, tag: StringName) -> int:
	return hits.filter(func(h: Dictionary) -> bool: return h.e == e and h.tag == tag).size()


## x attack of the first hit `tag` on `e`.
func on(e: Enemy, tag: StringName) -> float:
	for h in hits:
		if h.e == e and h.tag == tag:
			return float(h.x)
	return 0.0


## Runs until somebody carries a hit with `tag`, or for `most` seconds.
func until_hit(tag: StringName, most: float = 2.5) -> void:
	var t0 := G.t
	while count(tag) == 0 and G.t - t0 < most:
		await run(0.016)


# --- basics ------------------------------------------------------------------------------------------------------------

func _hook() -> void:
	for what: String in ["", "elite", "boss", "champ"]:
		fresh()
		var e := loose(HOME + Vector2(230.0, 0.0), what, 3.0)
		var was := near(e)
		await swing(0)
		await run(0.35)
		var want := {"": F.HOOK_PULL, "elite": F.HOOK_PULL / 3.0}.get(what, 0.0) as float
		check("hook", "%s: x attack" % (what if what != "" else "a common one"), F.HOOK_MULT, dealt(&"fisher_1"))
		check("hook", "%s: px nearer to him, in tens" % (what if what != "" else "a common one"), want / 10.0, (was - near(e)) / 10.0, 0.23)      # a slide of the engine is some px long
	fresh()
	var near_one := loose(HOME + Vector2(84.0, 0.0), "", 3.0)
	loose(HOME + Vector2(150.0, 30.0), "", 3.0)
	await swing(0)
	await run(0.35)
	check("hook", "only the one on the hook is hurt", 1.0, float(hits.size()))
	yes("hook", "nobody is pulled into him (%.0f px)" % near(near_one), near(near_one) > F.PULL_KEEP - 8.0)
	fresh()
	var far := loose(HOME + Vector2(F.HOOK_REACH - 4.0, 0.0))
	await swing(0)
	check("hook", "it reaches this far", 1.0, float(hits_on(far, &"fisher_1")))
	fresh()
	p.position = HOME - Vector2(150.0, 0.0)
	loose(p.position + Vector2(F.HOOK_REACH + 40.0, 0.0), "", 3.0)
	await swing(0)
	check("hook", "and no further", 0.0, float(hits.size()))


func _sweep() -> void:
	fresh()
	for i in 5:
		post(HOME + Vector2(130.0 if i == 2 else 150.0, 0.0).rotated(deg_to_rad(-66.0 + 33.0 * float(i))))
	var behind := post(HOME + Vector2(-176.0, 0.0))
	var far := post(HOME + Vector2(F.SWEEP_REACH + 80.0, 0.0))
	await swing(1)
	check("sweep", "x attack", F.SWEEP_MULT, dealt(&"fisher_2"))
	check("sweep", "all five in front of him", 5.0, float(count(&"fisher_2")))
	check("sweep", "nobody behind him or too far away", 0.0, float(hits_on(behind, &"fisher_2") + hits_on(far, &"fisher_2")))


func _heave() -> void:
	fresh()
	var e := loose(HOME + Vector2(120.0, 0.0))
	var o := post(HOME + Vector2(200.0, 0.0))
	var o2 := post(HOME + Vector2(230.0, 40.0))
	var off := post(HOME + Vector2(60.0, -150.0))
	p.cancel_action()
	p.aim = Vector2.RIGHT
	p.start_action(p.job.basic(p, 2))
	var top := 0.0
	while p.acting():
		await run(0.016)
		top = maxf(top, e.z)
	await run(0.15)
	yes("heave", "he lifts it off the floor (%.0f px)" % top, top > F.LIFT_H * 0.8)
	yes("heave", "and it stands on the floor again", e.z <= 0.01)
	check("heave", "the one on the hook, x attack", F.LIFT_MULT, on(e, &"fisher_3"))
	check("heave", "those it falls on, x attack", F.LIFT_AROUND, on(o, &"fisher_3"))
	check("heave", "both of them", 2.0, float(hits_on(o, &"fisher_3") + hits_on(o2, &"fisher_3")))
	check("heave", "nobody else", 0.0, float(hits_on(off, &"fisher_3")))
	yes("heave", "dropped beside its neighbour (%.0f px away)" % e.position.distance_to(o.position), e.position.distance_to(o.position) < 60.0)
	for what: String in ["boss", "champ"]:
		fresh()
		var b := loose(HOME + Vector2(120.0, 0.0), what)
		p.start_action(p.job.basic(p, 2))
		top = 0.0
		while p.acting():
			await run(0.016)
			top = maxf(top, b.z)
		await run(0.1)
		yes("heave", "a %s stays on the floor, about where it was (%.0f px)" % [what, absf(b.position.x - HOME.x - 120.0)], top <= 0.0 and absf(b.position.x - HOME.x - 120.0) < 16.0)
		check("heave", "a %s is hurt all the same, x attack" % what, F.LIFT_MULT, on(b, &"fisher_3"))
	# it dies in the air: it still comes down on the others
	fresh()
	var frail := loose(HOME + Vector2(120.0, 0.0))
	var under := post(HOME + Vector2(180.0, 0.0))
	p.start_action(p.job.basic(p, 2))
	while float(p.job.get(&"_up_t")) < 0.0 and p.acting():
		await run(0.016)
	await run(0.05)
	w.hit_one(frail, Hit.make(&"proc", 1.0e12))
	await finish()
	check("heave", "it died on the way: the others are hurt", 1.0, float(hits_on(under, &"fisher_3")))


# --- the trait --------------------------------------------------------------------------------------------------------------

func _fish() -> void:
	fresh()
	for i in 3:
		post(HOME + Vector2(120.0, 0.0).rotated(float(i - 1) * 0.4))
	var off := post(HOME + Vector2(-160.0, 0.0))
	var order: Array[StringName] = []
	for i in 12:
		order.append(p.job.basic(p, i % 3).id)
		await swing(i % 3)
		await run(0.2)
	var at: Array[int] = []
	for i in order.size():
		if order[i] == &"fisher_fish":
			at.append(i + 1)
	yes("fish", "it comes with the basics no. 6 and 12 (%s)" % str(at), at.size() == 2 and at[0] == 6 and at[1] == 12)
	check("fish", "x attack", F.FISH_MULT, dealt(&"fisher_fish"))
	check("fish", "three bodies, twice", 6.0, float(count(&"fisher_fish")))
	check("fish", "nobody behind him", 0.0, float(hits_on(off, &"fisher_fish")))
	# stun and radius
	fresh()
	var e := loose(HOME + Vector2(140.0, 0.0))
	var edge := loose(HOME + Vector2(140.0 + F.FISH_R + 4.0, 0.0))
	var out := post(HOME + Vector2(140.0, F.FISH_R + 60.0))
	full()
	p.start_action(p.job.basic(p, 0))
	await until_hit(&"fisher_fish")
	check("fish", "seconds of stun", F.FISH_STUN, e.stun_t, 0.05)
	check("fish", "a body at the edge of it is struck", 1.0, float(hits_on(edge, &"fisher_fish")))
	check("fish", "one further away is not", 0.0, float(hits_on(out, &"fisher_fish")))
	# it comes down though he was stopped
	fresh()
	post(HOME + Vector2(120.0, 0.0))
	full()
	p.start_action(p.job.basic(p, 0))
	await run(F.FISH_T_OUT * p.act_dur + 0.06)
	p.cancel_action()
	await run(0.8)
	check("fish", "he is stopped with the fish in the air: it still lands", 1.0, float(count(&"fisher_fish")))
	check("fish", "and the next one is six basics away", 0.0, float(p.job.get(&"_n")))
	# a saved run
	p.job.set(&"_n", 4)
	var kept := p.pack_keeps()
	fresh()
	check("fish", "a new run", 0.0, float(p.job.get(&"_n")))
	p.unpack_keeps(kept)
	check("fish", "a run taken up again", 4.0, float(p.job.get(&"_n")))


# --- the skill -----------------------------------------------------------------------------------------------------------------

func _ring(at: Vector2, n: int, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in n:
		out.append(loose(at + Vector2.from_angle(TAU * float(i) / float(n)) * r))
	return out


func _spread(list: Array[Enemy]) -> float:
	var mid := Vector2.ZERO
	for e in list:
		mid += e.position / float(list.size())
	var far := 0.0
	for e in list:
		far = maxf(far, e.position.distance_to(mid))
	return far


func _net() -> void:
	fresh()
	var ring := _ring(HOME + Vector2(200.0, 0.0), 5, 95.0)
	var alone := loose(HOME + Vector2(-170.0, 0.0))
	yes("net", "ready", p.cd_skill.left() <= 0.0)
	await cast()
	check("net", "cooldown", 9.0, p.cd_skill.left() + 0.03, 0.02)
	await until_hit(&"fisher_net")
	check("net", "x attack", F.NET_MULT, dealt(&"fisher_net"))
	check("net", "all five of the group", 5.0, float(count(&"fisher_net")))
	check("net", "not the lonely one on the other side", 0.0, float(hits_on(alone, &"fisher_net")))
	check("net", "seconds they are held", F.NET_HOLD, ring[0].stun_t, 0.04)
	await run(0.45)
	yes("net", "drawn together: %.0f px from their middle" % _spread(ring), _spread(ring) < 48.0)
	await run(F.NET_HOLD - 0.55)
	yes("net", "still held after 1.4 s", ring[0].stun_t > 0.0)
	await run(0.2)
	yes("net", "and free after 1.6 s", ring[0].stun_t <= 0.0)
	fresh()
	ring = _ring(HOME, 5, 80.0)
	await cast()
	await until_hit(&"fisher_net")
	await run(0.45)
	var mid := Vector2.ZERO
	for e in ring:
		mid += e.position / 5.0
	yes("net", "all round him: heaped up beside him (%.0f px), not on him" % mid.distance_to(p.position), mid.distance_to(p.position) > 80.0)
	for what: String in ["boss", "champ"]:
		for still: float in [0.0, 3.0]:            # free to act, and standing where it is
			fresh()
			var b := loose(HOME + Vector2(200.0, 0.0), what, still)
			loose(HOME + Vector2(200.0, 110.0))
			var was := b.position
			await cast()
			await until_hit(&"fisher_net")
			await run(0.3)
			check("net", "a %s takes the damage, x attack" % what, F.NET_MULT, on(b, &"fisher_net"))
			if still > 0.0:
				yes("net", "a %s is not drawn (%.0f px)" % [what, b.position.distance_to(was)], b.position.distance_to(was) < 6.0)
			else:
				yes("net", "a %s is not held (%.2f s)" % [what, b.stun_t], b.stun_t <= 0.0)


## The rod comes to rest on a slow screen too.
func _rod() -> void:
	for fps: float in [60.0, 30.0, 20.0]:
		fresh()
		await swing(1)
		await finish()
		G.fixed_dt = 1.0 / fps
		await run(1.0)
		var most := 0.0
		for k in 10:
			await run(0.03)
			most = maxf(most, absf(float(p.job.get(&"_bend_v"))))
		G.fixed_dt = 1.0 / 60.0
		yes("rod", "it is still again a second after a sweep at %d pictures a second (%.2f)" % [fps, most], most < 1.0)


func _king() -> void:
	fresh([], true)
	var far := loose(HOME + Vector2(F.AW_HOOK - 4.0, 0.0))
	await swing(0)
	check("king", "the hook reaches further", 1.0, float(hits_on(far, &"fisher_1")))
	fresh([], true)
	var wide := post(HOME + Vector2(F.AW_SWEEP - 4.0, 0.0))
	await swing(1)
	check("king", "the sweep reaches further", 1.0, float(hits_on(wide, &"fisher_2")))
	fresh([], true)
	var under := post(HOME + Vector2(120.0, 0.0))
	var edge := post(HOME + Vector2(120.0, F.AW_FISH_R + 4.0))
	var next := post(HOME + Vector2(120.0 + F.AW_FISH_R + 70.0, 0.0))
	full()
	p.start_action(p.job.basic(p, 0))
	await run(2.2)
	check("king", "the fish, x attack", F.FISH_MULT, on(under, &"fisher_fish"))
	check("king", "it is bigger: a body at its edge", F.FISH_MULT, on(edge, &"fisher_fish"))
	check("king", "it slides into the next one, x attack", F.AW_SLIDE_MULT, on(next, &"fisher_fish"))
	check("king", "everybody once", 3.0, float(count(&"fisher_fish")))
	# two nets, two groups
	fresh([], true)
	_ring(HOME + Vector2(200.0, 0.0), 4, 60.0)
	_ring(HOME + Vector2(-190.0, 0.0), 3, 50.0)
	await cast()
	await run(1.2)
	check("king", "two nets, two groups: all seven, once", 7.0, float(count(&"fisher_net")))
	fresh([], true)
	_ring(HOME + Vector2(200.0, 0.0), 3, 40.0)
	await cast()
	await run(1.2)
	check("king", "one group: both nets on it", 6.0, float(count(&"fisher_net")))


## From every corner: nothing of his leaves the court, and nobody is thrown out of it.
func _court() -> void:
	var a := Cfg.ARENA.grow(-Cfg.ARENA_PAD + 2.0)
	var out := 0
	for awake: bool in [false, true]:
		for at: Vector2 in [a.position + Vector2.ONE * 6.0, a.end - Vector2.ONE * 6.0, Vector2(a.end.x - 6.0, a.position.y + 6.0), Vector2(a.position.x + 6.0, a.end.y - 6.0)]:
			fresh([], awake)
			p.position = at
			var in_way := (HOME - at).normalized()
			var list: Array[Enemy] = [loose(at + in_way * 90.0), loose(at + in_way.rotated(0.8) * 60.0), loose(at + in_way.rotated(-0.8) * 60.0)]
			for step in 5:
				if step == 3:
					full()
				if step == 4:
					await cast()
				else:
					p.aim = in_way
					p.start_action(p.job.basic(p, step % 3))
				var t0 := G.t
				while G.t - t0 < 1.7:
					await run(0.05)
					for e in list:
						out += 0 if a.has_point(e.position) else 1
					for x: Node2D in w.extras:
						if is_instance_valid(x) and x.get_script() == F.Catch:
							out += 0 if Cfg.ARENA.has_point(x.position) else 1
	check("court", "looks outside the court", 0.0, float(out))


# --- his own augments ----------------------------------------------------------------------------------------------------------

func _often() -> void:
	for with: bool in [false, true]:
		fresh(["often"] if with else [])
		post(HOME + Vector2(110.0, 0.0))
		var first := 0
		for i in 7:
			if p.job.basic(p, i % 3).id == &"fisher_fish" and first == 0:
				first = i + 1
			await swing(i % 3)
		check("often", "the fish comes with basic no.%s" % ("" if with else " (without the card)"), float(F.TR_OFTEN if with else F.FISH_EVERY), float(first))


func _hold() -> void:
	for with: bool in [false, true]:
		fresh(["hold"] if with else [])
		var e := loose(HOME + Vector2(200.0, 0.0))
		await cast()
		await until_hit(&"fisher_net")
		check("hold", "seconds held%s" % ("" if with else ", without the card"), F.NET_HOLD + (F.TR_HOLD if with else 0.0), e.stun_t, 0.03)


## Damage of a plain blow on `e`, x attack.
func _blow(e: Enemy) -> float:
	hits.clear()
	w.hit_one(e, Hit.make(&"proc", 1.0).with_tag(&"probe"))
	return dealt(&"probe")


func _sharp() -> void:
	for with: bool in [false, true]:
		for step: int in [0, 1, 2]:
			fresh(["sharp"] if with else [])
			var e := post(HOME + Vector2(120.0, 0.0))
			var o := post(HOME + Vector2(170.0, 20.0))
			await swing(step)
			var up := with and step != 1
			check("sharp", "after basic %d%s, a blow on the hooked one, x" % [step + 1, "" if with else " without the card"], 1.15 if up else 1.0, _blow(e))
			check("sharp", "and on its neighbour, x", 1.0, _blow(o))
			if up:
				await run(2.1)
				check("sharp", "2 s later, x", 1.0, _blow(e))


func _second() -> void:
	for with: bool in [false, true]:
		fresh(["second"] if with else [])
		var e := loose(HOME + Vector2(170.0, 0.0))
		var o := loose(HOME + Vector2(240.0, 60.0))
		var was := near(o)
		await swing(0)
		await run(0.5)
		check("second", "the first, x attack", F.HOOK_MULT, on(e, &"fisher_1"))
		check("second", "the one beside it%s, x attack" % ("" if with else ", without the card"), 0.7 if with else 0.0, on(o, &"fisher_1"))
		yes("second", "it is %s (%.0f px)" % ["pulled too" if with else "left where it was", was - near(o)], (was - near(o) > 45.0) == with)
	fresh(["second"])
	loose(HOME + Vector2(170.0, 0.0))
	await swing(0)
	await run(0.4)
	check("second", "nobody else near: one hit", 1.0, float(count(&"fisher_1")))


func _inside() -> void:
	for with: bool in [false, true]:
		fresh(["inside"] if with else [])
		var e := loose(HOME + Vector2(200.0, 0.0))
		await cast()
		await until_hit(&"fisher_net")
		await run(0.1)
		check("inside", "a blow on one in the net%s, x" % ("" if with else ", without the card"), 1.0 + F.TR_INSIDE if with else 1.0, _blow(e))
		await run(1.6)
		check("inside", "and when it is free again, x", 1.0, _blow(e))


func _many() -> void:
	for with: bool in [false, true]:
		for n: int in [1, 5, 9]:
			fresh(["many"] if with else [])
			_ring(HOME + Vector2(200.0, 0.0), n, 40.0)
			await cast()
			var t0 := G.t
			var left0 := p.cd_skill.left()
			await finish()
			await run(0.2)
			check("many", "%d in the net%s: seconds taken off" % [n, "" if with else ", without the card"], minf(0.4 * float(n), 3.0) if with else 0.0,
				left0 - (G.t - t0) - p.cd_skill.left(), 0.03)
	fresh(["many"], true)
	_ring(HOME + Vector2(200.0, 0.0), 6, 40.0)
	await cast()
	await finish()
	await run(0.3)
	check("many", "two nets over the same six: 3 s and no more", 3.0, float(p.job.get(&"_saved")))


func _hide() -> void:
	for with: bool in [false, true]:
		fresh(["hide"] if with else [])
		_ring(HOME + Vector2(200.0, 0.0), 3, 40.0)
		var bare := struck(20.0)
		await cast()
		await run(0.15)
		check("hide", "a blow while he throws%s, x" % ("" if with else ", without the card"), 1.0 - F.TR_HIDE if with else 1.0, struck(20.0) / bare)
		await until_hit(&"fisher_net")
		await run(1.2)
		check("hide", "and with the net on them, x", 1.0 - F.TR_HIDE if with else 1.0, struck(20.0) / bare)
		await run(0.6)
		check("hide", "and when it is gone, x", 1.0, struck(20.0) / bare)


func _flop() -> void:
	for with: bool in [false, true]:
		fresh(["flop"] if with else [])
		var e := loose(HOME + Vector2(150.0, 0.0))
		var o := loose(HOME + Vector2(190.0, 0.0))
		full()
		p.start_action(p.job.basic(p, 0))
		await until_hit(&"fisher_fish")
		check("flop", "seconds of stun%s" % ("" if with else ", without the card"), F.TR_FLOP_STUN if with else F.FISH_STUN, e.stun_t, 0.05)
		check("flop", "the fish, x attack%s" % ("" if with else ", without the card"), F.FISH_MULT * (1.0 + F.TR_FLOP_DMG if with else 1.0), on(e, &"fisher_fish"))
		var was := o.position
		await run(0.5)
		var px := o.position.distance_to(was)
		yes("flop", "pushed %.0f px%s" % [px, "" if with else ", without the card"], px > 60.0 if with else px < 30.0)


# --- handed down -------------------------------------------------------------------------------------------------------------------

func _swings_on_host(tag: StringName, every: int, bodies: int, mult: float) -> void:
	var made := [0]
	p.on(&"basic_swing", func(_id: int, _tag: StringName) -> void: made[0] += 1, &"kit2")
	auto()
	while int(made[0]) < every - 1:
		await run(0.016)
	await run(0.1)
	check(String(tag), "after %d basics of the %s" % [every - 1, host], 0.0, float(count(tag)))
	while int(made[0]) < every:
		await run(0.016)
	p.job.combo_len = 0
	await run(1.2)
	check(String(tag), "with the next one: bodies struck", float(bodies), float(count(tag)))
	check(String(tag), "x attack", mult, dealt(tag))


func _leg_fish() -> void:
	fresh(["legacy:fisher:fish"], false, StringName(host))
	hold_hero = true
	for i in 3:
		post(HOME + Vector2(90.0, 0.0).rotated(float(i - 1) * 0.6))
	await _swings_on_host(&"fisher_fish", 10, 3, 1.3)
	for h in hits:
		if h.tag == &"fisher_fish":
			check("leg_fish", "seconds of stun it brings", 0.4, float(h.stun))
			break


func _leg_hook() -> void:
	fresh(["legacy:fisher:hook"], false, StringName(host))
	hold_hero = true
	for i in 2:
		post(HOME + Vector2(80.0, 0.0).rotated(float(i) * 0.8))
	var far := loose(HOME + Vector2(-260.0, 0.0))
	var was := near(far)
	await _swings_on_host(&"fisher_leg_hook", 4, 1, 0.7)
	check("leg_hook", "it is the farthest one", 1.0, float(hits_on(far, &"fisher_leg_hook")))
	yes("leg_hook", "it comes nearer (%.0f px)" % (was - near(far)), was - near(far) > 80.0)


func _leg_net() -> void:
	fresh(["legacy:fisher:net"], false, StringName(host))
	var ring := _ring(HOME + Vector2(190.0, 0.0), 4, 90.0)
	await cast(&"sub")
	check("leg_net", "cooldown", 12.0, p.cd_sub.left() + 0.03, 0.02)
	await until_hit(&"fisher_sub_net")
	check("leg_net", "x attack", F.LEG_NET_MULT, dealt(&"fisher_sub_net"))
	check("leg_net", "all four", 4.0, float(count(&"fisher_sub_net")))
	check("leg_net", "seconds held", 1.0, ring[0].stun_t, 0.04)
	await run(0.45)
	yes("leg_net", "drawn together: %.0f px from their middle" % _spread(ring), _spread(ring) < 48.0)
	# nobody there: the press costs nothing
	fresh(["legacy:fisher:net"], false, StringName(host))
	await cast(&"sub")
	check("leg_net", "nobody near: cooldown", 0.0, p.cd_sub.left())


## The numbers in the texts are the ones in the rules.
func _numbers() -> void:
	var j := JobDB.create(&"fisher")
	var pc := func(x: float) -> String: return "%d%%" % roundi(x * 100.0)
	var lines := j.card_lines()
	yes("texts2", "job card", ("%d번째" % F.FISH_EVERY) in lines[1] and pc.call(F.FISH_MULT) in lines[1] and pc.call(F.NET_MULT) in lines[2])
	var want := {
		"often": [["4번째", F.TR_OFTEN == 4], ["여섯 번째", F.FISH_EVERY == 6]],
		"hold": [[F.sec(F.TR_HOLD), true], [F.sec(F.NET_HOLD), true], [F.sec(F.NET_HOLD + F.TR_HOLD), true]],
		"sharp": [["+" + pc.call(F.TR_SHARP), true], ["%d초" % roundi(F.TR_SHARP_T), true]],
		"second": [[pc.call(F.TR_SECOND), true]],
		"inside": [["+" + pc.call(F.TR_INSIDE), true]],
		"many": [[F.sec(F.TR_MANY), true], ["%d초까지" % roundi(F.TR_MANY_MAX), true]],
		"hide": [["-" + pc.call(F.TR_HIDE), true]],
		"flop": [["+" + pc.call(F.TR_FLOP_DMG), true], [F.sec(F.TR_FLOP_STUN), true], [F.sec(F.FISH_STUN), true]],
		"fish": [[pc.call(F.LEG_FISH_MULT), true], ["%d번" % F.LEG_FISH_EVERY, true], [F.sec(F.FISH_STUN), true]],
		"hook": [[pc.call(F.LEG_HOOK_MULT), true], ["%d번" % F.LEG_HOOK_EVERY, true]],
		"net": [[pc.call(F.LEG_NET_MULT), true], ["쿨타임 %d초" % roundi(F.LEG_NET_CD), true], [" %d초 동안" % roundi(F.LEG_NET_HOLD), true]],
	}
	for t: Dictionary in j.traits() + j.legacies():
		var s := " ".join([String(t.desc), String(t.detail)] + CardLimits.of("trait:fisher:%s" % t.id) + CardLimits.of("legacy:fisher:%s" % t.id))
		for w2: Array in want[String(t.id)]:
			yes("texts2", "%s says %s" % [t.name, w2[0]], String(w2[0]) in s and bool(w2[1]))


# --- its own moments for --kit-strips ------------------------------------------------------------------------------------------------

func begin_strip(what: String) -> void:
	match what:
		"fish":
			full()
			p.start_action(p.job.basic(p, 0))
		"combo":
			auto()
		"legfish":                       # the tenth basic of another main job, without the nine before it
			fresh(["legacy:fisher:fish"], false, StringName(host))
			for i in 4:
				dummy(HOME + Vector2(110.0 + 30.0 * float(i % 2), 50.0 * float(i) - 70.0))
			var h: Object = p.vars.get(&"fisher_legacy", null)
			h.set(&"_leg_fish_n", 9)
			h.call(&"_leg_fish", 0, &"")
		"storm", "stormhook":            # the skill of a sub job while his fish is in the air / while his hook is out
			fresh(["legacy:chain:storm"])
			for i in 4:
				dummy(HOME + Vector2(120.0 + 30.0 * float(i % 2), 50.0 * float(i) - 70.0))
			if what == "storm":
				full()
			p.start_action(p.job.basic(p, 0))
			await run((0.45 if what == "storm" else 0.36) * p.act_dur)
			Pad.press(&"sub")
			await run(0.03)
			Pad.release(&"sub")
