extends "res://src/test/job_kit.gd"
## 소방관: every number of his texts, by real bursts at real bodies, walls and shots.
## Strips: wall (a big jet drives two into the wall), crowd (five in a heap, his whole combo), turn (the held jet
## led round by the stick), sub (the skill of another job), up / down (the thick jet along the court), shots (stones fly into the held jet).

const F := preload("res://src/jobs/fireman.gd")
const WALL := 274.0               # where a body stops at the right edge of the court


func job_id() -> StringName:
	return &"fireman"


func rows() -> Array:
	return [
		["base", _base], ["wet", _wet], ["push", _push], ["slam", _slam], ["proof", _proof], ["hold", _hold], ["turn", _turn],
		["shots", _shots], ["chief", _chief],
		["t_wall", _t_wall], ["t_guard", _t_guard], ["t_far", _t_far], ["t_refund", _t_refund], ["t_soak", _t_soak], ["t_wipe", _t_wipe],
		["t_wetdmg", _t_wetdmg],
		["l_wet", _l_wet], ["l_spurt", _l_spurt], ["l_jet", _l_jet], ["other", _other], ["clean", _clean],
	]


func begin_strip(what: String) -> void:
	Pad.set_touch_stick(Vector2.ZERO, false)
	match what:
		"wall":
			for e: Enemy in w.enemies:
				e.position = Vector2(-280.0, -380.0)
			p.position = Vector2(60.0, 120.0)
			dummy(Vector2(200.0, 112.0), &"grunt", 0.0)
			dummy(Vector2(236.0, 126.0), &"grunt", 0.0)
			p.start_action(p.job.basic(p, 2))
		"crowd":
			for i in w.enemies.size():
				w.enemies[i].position = HOME + Vector2(120.0 + 34.0 * float(i % 3), -34.0 + 34.0 * float(i / 2))
				w.enemies[i].stun_t = 0.0
			auto()
		"sub":                                 # with --kit-cards=legacy:chain:storm
			auto()
			Pad.press(&"sub")
		"turn":
			Pad.press(&"skill")
			Pad.set_touch_stick(Vector2(0.2, 1.0), true)
		"up", "down":
			for i in w.enemies.size():
				w.enemies[i].position = HOME + Vector2(20.0 * float(i - 2), (-90.0 - 30.0 * float(i)) * (1.0 if what == "up" else -1.0))
			p.aim = Vector2(0.1, -1.0 if what == "up" else 1.0).normalized()
			p.start_action(p.job.basic(p, 2))
		"shots":
			Pad.press(&"skill")
			for i in 6:
				stone(HOME + Vector2(420.0 + 90.0 * float(i), 4.0 * float(i % 3)))


## An enemy stone from `from` to the hero.
func stone(from: Vector2) -> Projectile:
	return w.shoot({"team": 1, "pos": from, "vel": (p.position - from).normalized() * 300.0, "radius": 9.0, "amount": 10.0, "range": 1200.0,
		"style": &"stone", "col": Pal.DANGER, "height": 40.0})


func gone(pr: Variant) -> bool:
	return not is_instance_valid(pr) or (pr as Projectile).dead


## Everybody it hit, without counting twice.
func bodies(tag: StringName) -> int:
	var seen := {}
	for h in hits:
		if h.tag == tag:
			seen[h.e] = true
	return seen.size()


# --- basics ---------------------------------------------------------------------------------------------------------------

func _base() -> void:
	fresh()
	for i in 3:
		post(HOME + Vector2(90.0 + 60.0 * float(i), 0.0))
	await swing(0)
	check("base", "the burst", F.MULT[0], dealt(&"fireman_1"))
	check("base", "the burst takes the first two of three", 2.0, float(count(&"fireman_1")))
	var near := true
	for h in hits:
		near = near and (h.e as Enemy).position.x < HOME.x + 160.0
	yes("base", "and they are the near ones", near)
	fresh()
	for i in 5:
		post(HOME + Vector2(120.0 if i == 2 else 134.0, 0.0).rotated(deg_to_rad(36.0) * float(i - 2)))      # he turns to the nearest
	post(HOME + Vector2(-130.0, 0.0))
	await swing(1)
	check("base", "the sweep", F.MULT[1], dealt(&"fireman_2"))
	check("base", "the sweep takes all five in front, once each", 5.0, float(count(&"fireman_2")))
	var ids := {}
	for h in hits:
		ids[h.sid] = true
	check("base", "they belong to one swing", 1.0, float(ids.size()))
	for step in 3:
		fresh()
		var far := dummy(HOME, &"grunt")
		pins[far] = HOME + Vector2(p.engage_reach() - 2.0 + far.radius, 0.0)
		far.position = pins[far]
		await swing(step)
		check("base", "basic %d reaches whoever he starts on" % (step + 1), 1.0, float(hits.size()))
	fresh()
	for i in 4:
		post(HOME + Vector2(80.0 + 65.0 * float(i), 0.0))
	post(HOME + Vector2(345.0, 0.0))
	await swing(2)
	check("base", "the jet", F.MULT[2], dealt(&"fireman_3"))
	check("base", "the jet takes the whole line of 290", 4.0, float(count(&"fireman_3")))


func _wet() -> void:
	fresh()
	var e := post(HOME + Vector2(110.0, 0.0))
	await swing(0)
	check("wet", "15 % slower", 0.85, e.speed_mul())
	yes("wet", "marked", e.stack_n(&"fireman_wet") == 1)
	check("wet", "for 4 s", 4.0, e.slow_until - float(hits[0].t))
	await run(4.0)
	yes("wet", "then dry", e.speed_mul() == 1.0 and e.stack_n(&"fireman_wet") == 0)


## How far a free body goes from one swing.
func slid(step: int, kind: StringName = &"grunt") -> float:
	p.position = Vector2(-250.0, 120.0)
	var e := dummy(p.position + Vector2(110.0, 0.0), kind, 0.0)
	var x := e.position.x
	await swing(step)
	await run(0.5)
	return e.position.x - x


func _push() -> void:
	fresh()
	var a := await slid(0)
	fresh()
	var b := await slid(1)
	fresh()
	var c := await slid(2)
	print("KIT pushes %.0f / %.0f / %.0f px" % [a, b, c])
	yes("push", "small, small, big", a > 30.0 and b > 25.0 and c > 2.0 * a and c > 85.0)
	fresh()
	var e := dummy(HOME + Vector2(120.0, 0.0), &"grunt", 0.0)
	var x := e.position.x
	await cast()
	await finish()
	print("KIT the held jet pushes %.0f px" % (e.position.x - x))
	yes("push", "the held jet drives him steadily away", e.position.x - x > 110.0)


func _slam() -> void:
	fresh()
	p.position = Vector2(20.0, 120.0)
	var e := dummy(Vector2(230.0, 120.0), &"grunt", 0.0)
	await swing(2)
	await run(0.4)
	check("slam", "into the wall: 60 %", 0.6, dealt(&"fireman_slam", true))
	check("slam", "once", 1.0, float(count(&"fireman_slam")))
	check("slam", "and stunned 0.5 s", 0.5, _stun(&"fireman_slam"))
	yes("slam", "as a proc", _src(&"fireman_slam") == &"proc" and e != null)
	for champ: bool in [false, true]:
		fresh()
		p.position = Vector2(20.0, 120.0)
		e = dummy(Vector2(230.0, 120.0), &"grunt", 0.0)
		e.is_elite = not champ
		e.is_champ = champ
		await swing(2)
		await run(0.4)
		yes("slam", "%s is slammed but not stunned" % ("a champion" if champ else "an elite"), count(&"fireman_slam") == 1 and e.stun_t <= 0.0 and _stun(&"fireman_slam") == 0.0)
	fresh()
	post(HOME + Vector2(80.0, 0.0))
	dummy(HOME + Vector2(130.0, 0.0), &"grunt", 0.0)
	post(HOME + Vector2(196.0, 0.0))
	await swing(0)
	await run(0.4)
	check("slam", "into another: 60 %", 0.6, dealt(&"fireman_slam", true))
	check("slam", "only the one that was pushed", 1.0, float(count(&"fireman_slam")))
	fresh()
	dummy(HOME + Vector2(110.0, 0.0), &"grunt", 0.0)
	await swing(0)
	await run(0.4)
	check("slam", "into nothing: nothing", 0.0, float(count(&"fireman_slam")))
	fresh()
	p.position = Vector2(100.0, 120.0)
	dummy(Vector2(WALL - 4.0, 120.0), &"grunt", 0.0)
	await cast()
	await finish()
	check("slam", "held against the wall by one skill: once", 1.0, float(count(&"fireman_slam")))
	fresh()
	p.position = Vector2(0.0, Cfg.ARENA.end.y - 220.0)      # (nobody who winds up for a blow is pushed: stay out of its reach)
	dummy(Vector2(0.0, Cfg.ARENA.end.y - 60.0), &"grunt", 0.0)
	p.cancel_action()
	p.aim = Vector2.DOWN
	p.start_action(p.job.basic(p, 2))
	await finish()
	check("slam", "the lower wall counts", 1.0, float(count(&"fireman_slam")))


func _stun(tag: StringName) -> float:
	var s := 0.0
	for h in hits:
		if h.tag == tag:
			s = maxf(s, float(h.stun))
	return s


func _src(tag: StringName) -> StringName:
	for h in hits:
		if h.tag == tag:
			return h.src
	return &""


## Bosses, and whoever is armoured, are not moved and not slammed.
func _proof() -> void:
	fresh()
	p.position = Vector2(100.0, 120.0)
	var e := dummy(Vector2(WALL - 1.0, 120.0), &"grunt", 0.0)
	e.is_boss = true
	await swing(2)
	await cast()
	await finish()
	yes("proof", "a boss at the wall takes no slam", count(&"fireman_slam") == 0 and hits.size() > 0)
	check("proof", "and stays where it is", WALL - 1.0, e.position.x)


# --- 물대포 -----------------------------------------------------------------------------------------------------------------

func _hold() -> void:
	fresh()
	var e := post(HOME + Vector2(200.0, 0.0))
	post(HOME + Vector2(396.0, 0.0))
	post(HOME + Vector2(440.0, 0.0))
	var t0 := G.t
	await cast()
	await finish()
	var sum := 0.0
	var n := 0
	var first := 0.0
	var last := 0.0
	for h in hits:
		if h.e == e and h.tag == &"fireman_jet":
			sum += float(h.x)
			n += 1
			first = float(h.t) if first == 0.0 else first
			last = float(h.t)
	check("hold", "nine ticks", 9.0, float(n))
	check("hold", "all of it", F.SK_MULT * float(F.SK_TICKS), sum)
	yes("hold", "over about 1.2 s (%.2f)" % (last - first), last - first > 1.0 and last - first < 1.2)
	check("hold", "400 px long", 2.0, float(bodies(&"fireman_jet")))
	check("hold", "9 s", 9.0, p.cd_skill.left() + (G.t - t0), 0.03)
	yes("hold", "no ring without the awakening", count(&"fireman_ring") == 0)


## Degrees the jet has turned when he pulls the stick back.
func turned(stick: Vector2) -> float:
	p.aim = Vector2.RIGHT
	p.facing = 1
	await cast()
	var a := p.aim
	Pad.set_touch_stick(stick, true)
	await finish()
	Pad.set_touch_stick(Vector2.ZERO, false)
	return absf(rad_to_deg(a.angle_to(p.aim)))


func _turn() -> void:
	fresh()
	check("turn", "60 degrees a second", 72.0, await turned(Vector2(-1.0, 0.1)), 0.04)
	fresh(["turn"])
	check("turn", "twice as fast with the card", 144.0, await turned(Vector2(-1.0, 0.1)), 0.04)
	fresh()
	await cast()
	var e := post(HOME + Vector2(200.0, 0.0).rotated(0.5))
	await finish()
	yes("turn", "without the stick it drifts onto the next one", absf(p.aim.angle_to(e.position - p.position)) < 0.05)
	fresh()
	for i in 3:
		post(HOME + Vector2(-100.0 - 60.0 * float(i), 90.0 + 54.0 * float(i)))
	post(HOME + Vector2(90.0, 0.0))
	await cast()
	yes("turn", "it starts along the line with most of them", p.aim.x < -0.5 and p.aim.y > 0.4)
	await finish()


func _shots() -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(200.0, 0.0))
	await cast()
	await run(0.3)
	var a := stone(HOME + Vector2(380.0, 6.0))
	var b := w.shoot({"team": 1, "pos": HOME + Vector2(200.0, 110.0), "vel": Vector2(10.0, 0.0), "radius": 9.0, "amount": 1.0, "range": 600.0})
	await run(0.1)
	yes("shots", "a stone in the jet is gone", gone(a))
	yes("shots", "one beside it is not", not gone(b))
	await finish()


func _chief() -> void:
	fresh([], true)
	post(HOME + Vector2(0.0, 150.0))
	post(HOME + Vector2(-140.0, -60.0))
	post(HOME + Vector2(200.0, 0.0))
	await cast()
	await finish()
	check("chief", "the ring", F.RING_MULT, dealt(&"fireman_ring"))
	check("chief", "all round him, 170 px", 2.0, float(count(&"fireman_ring")))
	for awake: bool in [false, true]:
		fresh([], awake)
		post(HOME + Vector2(80.0, 0.0))
		var e := post(HOME + Vector2(200.0, 0.0))
		pins[e] = HOME + Vector2(200.0, e.radius + 28.0)
		e.position = pins[e]
		await swing(2)
		check("chief", "a body 28 px off the line: %s" % ("hit, the water is wider" if awake else "missed"), 2.0 if awake else 1.0, float(count(&"fireman_3")))


# --- his cards ----------------------------------------------------------------------------------------------------------------

func _t_wall() -> void:
	fresh(["wall"])
	p.position = Vector2(20.0, 120.0)
	dummy(Vector2(230.0, 120.0), &"grunt", 0.0)
	await swing(2)
	await run(0.4)
	check("wall", "into the wall: 120 %", 1.2, dealt(&"fireman_slam", true))
	fresh(["wall"])
	dummy(HOME + Vector2(130.0, 0.0), &"grunt", 0.0)
	post(HOME + Vector2(196.0, 0.0))
	post(HOME + Vector2(80.0, 0.0))
	await swing(0)
	await run(0.4)
	check("wall", "into another: still 60 %", 0.6, dealt(&"fireman_slam", true))


func _t_guard() -> void:
	fresh(["guard"])
	post(HOME + Vector2(200.0, 0.0))
	var full := struck()
	await cast()
	await run(0.10)
	check("guard", "before the water comes: all of it", full, struck())
	await run(0.4)
	check("guard", "while the jet runs: nothing", 0.0, struck())
	await run(0.75)
	check("guard", "... to its end", 0.0, struck())
	await finish()
	check("guard", "after it: all of it", full, struck())
	fresh()
	post(HOME + Vector2(200.0, 0.0))
	await cast()
	await run(0.5)
	check("guard", "without the card: all of it", full, struck())
	await finish()


func _t_far() -> void:
	fresh()
	var a := await slid(2)
	fresh(["far"])
	var b := await slid(2)
	check("far", "the third basic pushes half as far again (%.0f, %.0f px)" % [a, b], 1.5, b / maxf(a, 1.0), 0.06)
	fresh()
	a = await slid(0)
	fresh(["far"])
	check("far", "the first as before", a, await slid(0), 0.06)


func _t_refund() -> void:
	fresh(["refund"])
	p.position = Vector2(20.0, 120.0)
	await cast()
	await finish()
	hits.clear()
	dummy(Vector2(230.0, 120.0), &"grunt", 0.0)
	var left := p.cd_skill.left()
	var t0 := G.t
	await swing(2)
	await run(0.4)
	check("refund", "one slam: half a second", 0.5, left - p.cd_skill.left() - (G.t - t0), 0.04)
	for i in 8:
		for e: Enemy in w.enemies.duplicate():
			e.position = Vector2(-280.0, -380.0)
		dummy(Vector2(230.0, 120.0), &"grunt", 0.0)
		p.position = Vector2(20.0, 120.0)
		await swing(2)
	check("refund", "at most 3 s a use (%d slams)" % count(&"fireman_slam"), 3.0, float(p.job.get(&"_saved")))


func _t_soak() -> void:
	fresh(["soak"])
	var e := post(HOME + Vector2(110.0, 0.0))
	await swing(0)
	check("soak", "slower by its share", 1.0 - F.TR_SOAK, e.speed_mul())
	check("soak", "for 7 s", 7.0, e.slow_until - float(hits[0].t))


func _t_wipe() -> void:
	for on: bool in [false, true]:
		fresh(["wipe"] if on else [])
		hold_hero = true
		post(HOME + Vector2(150.0, 0.0))
		var a := w.shoot({"team": 1, "pos": HOME + Vector2(120.0, -60.0), "vel": Vector2(1.0, 0.0), "radius": 9.0, "amount": 1.0, "range": 600.0})
		var b := w.shoot({"team": 1, "pos": HOME + Vector2(-120.0, 0.0), "vel": Vector2(-1.0, 0.0), "radius": 9.0, "amount": 1.0, "range": 600.0})
		p.cd_skill.start(9.0, 0.0)
		var was := p.cd_skill.left() + G.t
		await swing(1)
		check("wipe", "s off the skill for one stone, %s" % ("with it" if on else "without it"), F.TR_WIPE if on else 0.0, was - p.cd_skill.left() - G.t, 0.02)
		yes("wipe", "a stone in the sweep is %s" % ("gone" if on else "still there"), gone(a) == on)
		yes("wipe", "one behind him is still there", not gone(b))


func _t_wetdmg() -> void:
	fresh(["wetdmg"])
	post(HOME + Vector2(110.0, 0.0))
	await swing(0)
	check("wetdmg", "dry: the plain blow", F.MULT[0], dealt(&"fireman_1"))
	hits.clear()
	await swing(0)
	check("wetdmg", "wet: +15 %", F.MULT[0] * 1.15, dealt(&"fireman_1"))


# --- on another job ------------------------------------------------------------------------------------------------------------

func _l_wet() -> void:
	fresh(["legacy:fireman:wet"], false, StringName(host))
	var e := post(HOME + Vector2(80.0, 0.0))
	await swing(0)
	check("l_wet", "slower by its share", 1.0 - F.LEG_SLOW, e.speed_mul())
	check("l_wet", "for 4 s", 4.0, e.slow_until - float(hits[0].t), 0.05)


func _l_spurt() -> void:
	fresh(["legacy:fireman:spurt"], false, StringName(host))
	post(HOME + Vector2(80.0, 0.0))
	post(HOME + Vector2(190.0, 0.0))
	for i in 3:
		p.begin_swing(&"x")
	await run(0.2)
	check("l_spurt", "three: nothing", 0.0, float(count(&"fireman_leg_spurt")))
	p.begin_swing(&"x")
	await run(0.2)
	check("l_spurt", "the fourth: 70 %", 0.7, dealt(&"fireman_leg_spurt"))
	check("l_spurt", "everybody on 200 px", 2.0, float(count(&"fireman_leg_spurt")))
	yes("l_spurt", "as a proc", _src(&"fireman_leg_spurt") == &"proc")


func _l_jet() -> void:
	fresh(["legacy:fireman:jet"], false, StringName(host))
	hold_hero = true
	var e := post(HOME + Vector2(200.0, 0.0))
	await cast(&"sub")
	await run(0.4)
	var a := stone(HOME + Vector2(300.0, 0.0))
	await run(0.1)
	yes("l_jet", "a stone in it is gone", gone(a))
	await finish()
	check("l_jet", "five ticks", 5.0, float(count(&"fireman_jet")))
	check("l_jet", "all of it", F.LEG_MULT * float(F.LEG_TICKS), dealt(&"fireman_jet", true))
	yes("l_jet", "as a sub skill, 12 s", _src(&"fireman_jet") == &"sub" and absf(p.cd_sub.left() - 10.7) < 0.4 and e != null)


## The skill of another job, asked for in the middle of his jet: both strike, and he goes on with his own.
func _other() -> void:
	fresh(["legacy:chain:storm"])
	hold_hero = true
	post(HOME + Vector2(80.0, 0.0))
	await cast()
	await run(0.95)
	Pad.press(&"sub")                          # held down while the jet still runs (a held press lives for Cfg.HOLD_BUFFER)
	await run(1.4)
	Pad.release(&"sub")
	await run(1.4)
	var ticks := count(&"fireman_jet")
	var theirs := 0
	for h in hits:
		theirs += 1 if h.src == &"sub" else 0
	yes("other", "his jet: %d ticks, the storm: %d hits" % [ticks, theirs], ticks > 2 and theirs > 0)
	hits.clear()
	auto()
	await run(2.2)
	yes("other", "his three basics come round again", count(&"fireman_1") > 0 and count(&"fireman_2") > 0 and count(&"fireman_3") > 0)


## Nothing of him is left behind: not after a cut-off jet, not after his death, not in the next round.
func _clean() -> void:
	fresh(["guard"])
	post(HOME + Vector2(200.0, 0.0))
	await cast()
	await run(0.5)
	p.cancel_action()
	var n := hits.size()
	await run(0.5)
	yes("clean", "a jet that is cut off stops", hits.size() == n)
	fresh()
	dummy(HOME + Vector2(120.0, 0.0), &"grunt", 0.0)
	p.start_action(p.job.basic(p, 2))
	while hits.is_empty():
		await run(0.016)
	p.emit1(&"stage_start", 6)
	var left := 0
	for s: Object in p.job.get(&"_shoves"):
		left += 1 if s.get(&"e") != null else 0
	check("clean", "a new round forgets who was sliding", 0.0, float(left))
	await finish()
