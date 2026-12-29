extends "res://src/test/job_kit.gd"
## Dev tool: proves the numbers of 집행자 (src/jobs/axe.gd) against his texts: the trait at its line and just
## above it, every card with it, without it and with its condition off, the awakened numbers, and the three
## legacies on another main job. Run with  --tool=axe_check --job=axe  (the rest as in job_kit.gd).

const A := preload("res://src/jobs/axe.gd")
const LIFE := 10000.0             # one of his blows takes under 1 % of it
const CHOP: float = A.MULT[0]
const FLAT: float = A.MULT[1]


func job_id() -> StringName:
	return &"axe"


func rows() -> Array:
	return [["base", _base], ["line", _line], ["hot", _hot], ["slam", _slam], ["early", _early], ["refund", _refund], ["ring", _ring],
		["elite", _elite], ["rush", _rush], ["wide", _wide], ["guard", _guard], ["weak", _weak], ["woken", _woken],
		["leg_line", _leg_line], ["leg_fall", _leg_fall], ["leg_slam", _leg_slam]]


func begin_strip(what: String) -> void:
	match what:
		"fall":                                     # the legacy on the other job, at once
			fresh(["legacy:axe:fall"], false, StringName(host))
			for i in 3:
				dummy(HOME + Vector2(84.0 + 30.0 * float(i), 8.0 - 60.0 * float(i % 2)))
			for i in 4:
				p.begin_swing(&"x")
		"kill":                                     # a chop that executes two, then the marked swing
			for e in w.enemies:
				if e.position.distance_to(HOME) < 125.0:
					e.max_hp = LIFE
					e.hp = LIFE * 0.12
			auto()


# --- the stage --------------------------------------------------------------------------------------------------------------

## One enemy with `share` of its life left, held at `at`.
func worn(share: float, at: Vector2 = HOME + Vector2(74.0, 0.0), kind: StringName = &"grunt") -> Enemy:
	var e := post(at, kind)
	e.max_hp = LIFE
	e.hp = LIFE * share
	return e


## Is it down after the first chop?
func falls(share: float, elite: bool = false, boss: bool = false, main_step: int = 0, champ: bool = false) -> bool:
	for e: Enemy in w.enemies.duplicate():
		e.position = Vector2(-300.0, 500.0)
	pins.clear()
	var e := worn(share)
	e.is_elite = elite
	e.is_boss = boss
	e.is_champ = champ
	await swing(main_step)
	return down(e)


## A dead body is freed after its fall.
func down(e: Variant) -> bool:
	return not is_instance_valid(e) or (e as Enemy).dead


# --- the job ----------------------------------------------------------------------------------------------------------------

func _base() -> void:
	for i in 3:
		fresh()
		var e := post(HOME + Vector2(74.0, 0.0))
		await swing(i)
		check("base", "basic %d" % (i + 1), [CHOP, FLAT, 1.8][i], dealt(StringName("axe_%d" % (i + 1))), 0.02)
		yes("base", "basic %d hits once" % (i + 1), hits.size() == 1 and not down(e))
	fresh()
	for i in 3:
		post(HOME + Vector2(60.0 if i == 1 else 84.0, 0.0).rotated(float(i - 1) * 1.3))      # he turns to the nearest
	await swing(1)
	check("base", "the flat swing takes three spread over 150 degrees", 3.0, float(hits.size()))


func _line() -> void:
	fresh()
	yes("line", "15.05 % falls", await falls(0.1505))
	fresh()
	yes("line", "16 % stands", not await falls(0.16))
	fresh()
	yes("line", "an elite at 3 % stands", not await falls(0.03, true))
	fresh()
	yes("line", "a boss at 3 % stands", not await falls(0.03, false, true))
	fresh()
	yes("line", "the leader of a boss round at 3 % stands", not await falls(0.03, false, false, 0, true))
	fresh()
	var kills: Array[int] = [0]
	p.on(&"kill", func(_a: Variant = null, _b: Variant = null) -> void: kills[0] += 1, &"kit")
	await falls(0.10)
	check("line", "it counts as one kill", 1.0, float(kills[0]))


func _hot() -> void:
	fresh()
	yes("hot", "the swing before it is plain", not await falls(0.5) and absf(dealt(&"axe_1") - CHOP) < 0.03)
	hits.clear()
	await falls(0.10)
	check("hot", "the blow that executes gets nothing itself", CHOP, dealt(&"axe_1"), 0.02)
	hits.clear()
	await falls(0.9)
	check("hot", "the next swing +30 %", CHOP * 1.3, dealt(&"axe_1"), 0.02)
	hits.clear()
	await falls(0.9)
	check("hot", "and only that one", CHOP, dealt(&"axe_1"), 0.02)


func _slam() -> void:
	fresh()
	post(HOME + Vector2(150.0, 0.0))
	await cast()
	await run(0.7)
	check("slam", "one hit of 380 %", 3.8, dealt(&"axe_slam", true), 0.02)
	yes("slam", "he hopped over to it (%d px)" % int(p.position.x - HOME.x), p.position.x - HOME.x > 70.0)
	await finish()
	var plain := p.cd_skill.left()
	fresh()
	worn(0.1, HOME + Vector2(150.0, 0.0))
	worn(0.1, HOME + Vector2(150.0, 40.0))
	await cast()
	await run(0.7)
	await finish()
	check("slam", "two executed: 4 s off, once", 4.0, plain - p.cd_skill.left(), 0.03)
	fresh()
	worn(0.5, HOME + Vector2(150.0, 0.0))
	await cast()
	await run(0.7)
	await finish()
	check("slam", "nobody executed: nothing off", 0.0, plain - p.cd_skill.left(), 0.12)


# --- his cards ---------------------------------------------------------------------------------------------------------------

func _early() -> void:
	fresh(["early"])
	yes("early", "20.05 % falls", await falls(0.2005))
	fresh(["early"])
	yes("early", "21 % stands", not await falls(0.21))
	fresh()
	yes("early", "without the card 20 % stands", not await falls(0.20))
	fresh(["early"], true)
	yes("early", "awakened 30 % falls", await falls(0.3005))
	fresh(["early"], true)
	yes("early", "awakened 31.5 % stands", not await falls(0.315))


func _refund() -> void:
	for on: bool in [false, true]:
		fresh(["refund"] if on else [])
		p.cd_skill.start(10.0)
		var t := G.t
		await falls(0.10)
		check("refund", "one executed by a basic, %s" % ("with it" if on else "without"), 1.0 if on else 0.0, 10.0 - (G.t - t) - p.cd_skill.left(), 0.06)
	fresh(["refund"])
	p.cd_skill.start(10.0)
	var t1 := G.t
	await falls(0.5)
	check("refund", "nobody executed", 0.0, 10.0 - (G.t - t1) - p.cd_skill.left(), 0.06)
	fresh(["refund"])
	p.cd_skill.start(10.0)
	t1 = G.t
	worn(0.1, HOME + Vector2(74.0, 24.0))
	worn(0.1, HOME + Vector2(74.0, -24.0))
	await swing(0)
	check("refund", "two at once", 2.0, 10.0 - (G.t - t1) - p.cd_skill.left(), 0.06)


func _ring() -> void:
	for on: bool in [false, true]:
		fresh(["ring"] if on else [])
		worn(0.1)
		var by := post(HOME + Vector2(74.0 + 80.0, 0.0))
		post(HOME + Vector2(74.0 + 150.0, 0.0))
		await swing(0)
		await run(0.2)
		var own := 0.0
		for h in hits:
			own += float(h.x) if h.tag == &"axe_ring" and h.e == by else 0.0
		check("ring", "the one 80 px away, %s" % ("with it" if on else "without"), 0.6 if on else 0.0, own, 0.02)
		check("ring", "nobody else, %s" % ("with it" if on else "without"), 1.0 if on else 0.0, float(count(&"axe_ring")))
	fresh(["ring"])
	worn(0.5)
	await swing(0)
	await run(0.2)
	check("ring", "nobody executed", 0.0, float(count(&"axe_ring")))


func _elite() -> void:
	fresh(["elite"])
	yes("elite", "an elite just above its line falls", await falls(A.TR_ELITE + 0.0005, true))
	fresh(["elite"])
	yes("elite", "an elite a little above it stands", not await falls(A.TR_ELITE + 0.01, true))
	fresh(["elite"])
	yes("elite", "a boss at 3 % stands", not await falls(0.03, true, true))
	fresh(["elite"])
	yes("elite", "the leader of a boss round at the same stands", not await falls(A.TR_ELITE + 0.0005, false, false, 0, true))
	fresh(["elite"])
	yes("elite", "and at 3 % too", not await falls(0.03, false, false, 0, true))
	fresh(["elite"])
	yes("elite", "the others still at 15 %", await falls(0.1505))


func _rush() -> void:
	fresh(["rush"])
	var was := p.stats.get_stat(&"move")
	await falls(0.5)
	check("rush", "nobody executed", 1.0, p.stats.get_stat(&"move") / was)
	await falls(0.10)
	check("rush", "after an execution", 1.2, p.stats.get_stat(&"move") / was)
	await run(1.6)
	check("rush", "gone after 1.5 s", 1.0, p.stats.get_stat(&"move") / was)
	fresh()
	await falls(0.10)
	check("rush", "without the card", 1.0, p.stats.get_stat(&"move") / was)


func _wide() -> void:
	# the slam lands 50 px ahead of him: with nobody in reach of the hop but one, that one is its middle
	for on: bool in [false, true]:
		fresh(["wide"] if on else [])
		var mid := post(HOME + Vector2(150.0, 0.0))
		var out := post(HOME + Vector2(150.0 + 115.0 * 1.12 + mid.radius, 0.0))
		await cast()
		await run(0.7)
		var got := false
		var stun := 0.0
		for h in hits:
			got = got or h.e == out
			stun = maxf(stun, float(h.stun)) if h.e == mid else stun
		yes("wide", "one at 112 %% of the reach is %s" % ("hit" if on else "missed"), got == on)
		check("wide", "stun, %s" % ("with it" if on else "without"), 1.0 if on else 0.6, stun, 0.02)


func _guard() -> void:
	fresh()
	var plain := struck()
	for awake: bool in [false, true]:
		for on: bool in [false, true]:
			fresh(["guard"] if on else [], awake)
			plain = struck()
			post(HOME + Vector2(150.0, 0.0))
			await cast()
			await run(0.12)
			var tag := ("awakened, " if awake else "") + ("with it" if on else "without")
			check("guard", "axe up, %s" % tag, 0.5 if on else 1.0, struck() / plain, 0.03)
			while p.acting() and p.act_frac() < (0.76 if awake else 0.6):
				await run(0.016)
			yes("guard", "still in the move, %s" % tag, p.acting())
			check("guard", "axe in the ground, %s" % tag, 1.0, struck() / plain, 0.03)
	fresh(["guard"])
	plain = struck()
	p.start_action(p.job.basic(p, 0))
	await run(0.1)
	check("guard", "in a basic swing", 1.0, struck() / plain, 0.03)


func _weak() -> void:
	for on: bool in [false, true]:
		fresh(["weak"] if on else [])
		await falls(0.49)
		check("weak", "basic at 49 %%, %s" % ("with it" if on else "without"), CHOP * (1.0 + A.TR_WEAK if on else 1.0), dealt(&"axe_1"), 0.02)
	fresh(["weak"])
	await falls(0.6)
	check("weak", "basic at 60 %", CHOP, dealt(&"axe_1"), 0.02)
	fresh(["weak"])
	await falls(0.49, false, true)
	check("weak", "a boss at 49 %", CHOP * (1.0 + A.TR_WEAK), dealt(&"axe_1"), 0.02)
	fresh(["weak"])
	worn(0.49, HOME + Vector2(150.0, 0.0))
	await cast()
	await run(0.7)
	check("weak", "the skill at 49 %", 3.8 * (1.0 + A.TR_WEAK), dealt(&"axe_slam"), 0.02)


# --- awakened ------------------------------------------------------------------------------------------------------------------

func _woken() -> void:
	fresh([], true)
	yes("woken", "25.05 % falls", await falls(0.2505))
	fresh([], true)
	yes("woken", "26 % stands", not await falls(0.265))
	fresh([], true)
	post(HOME + Vector2(74.0, 0.0))
	await swing(1)
	check("woken", "the flat swing", FLAT, dealt(&"axe_2", true), 0.02)
	check("woken", "and back", 0.9, dealt(&"axe_2b", true), 0.02)
	fresh([], true)
	post(HOME + Vector2(150.0, 0.0))
	await cast()
	await run(1.5)
	check("woken", "three slams on the same enemy", 3.0, float(count(&"axe_slam")))
	check("woken", "what each does", A.SK3_MULT * 3.0, dealt(&"axe_slam", true), 0.02)
	fresh([], true)
	await cast()
	await run(1.6)
	yes("woken", "with nobody there he walks on (%d px)" % int(p.position.x - HOME.x), p.position.x - HOME.x > 150.0)


# --- on another job --------------------------------------------------------------------------------------------------------------

## A plain direct blow of the main job, weak enough not to kill.
func _poke(e: Enemy) -> void:
	w.hit_one(e, Hit.make(&"basic", 0.5, &"light").with_origin(p.position))
	await run(0.05)


func _leg_line() -> void:
	for row: Array in [[0.0803, false, true], [0.09, false, false], [0.03, true, false]]:
		fresh(["legacy:axe:line"], false, StringName(host))
		var e := worn(float(row[0]))
		e.is_elite = bool(row[1])
		await _poke(e)
		yes("leg_line", "%.1f %%%s %s" % [float(row[0]) * 100.0, " elite" if row[1] else "", "falls" if row[2] else "stands"], down(e) == bool(row[2]))
	fresh([], false, StringName(host))
	var e2 := worn(0.0803)
	await _poke(e2)
	yes("leg_line", "without it 8 % stands", not down(e2))
	fresh(["legacy:axe:line"], false, StringName(host))
	var e3 := worn(0.03)
	e3.is_champ = true
	await _poke(e3)
	yes("leg_line", "3.0 % leader of a boss round stands", not down(e3))


func _leg_fall() -> void:
	fresh(["legacy:axe:fall"], false, StringName(host))
	var e := post(HOME + Vector2(78.0, 0.0))
	for i in 8:
		p.begin_swing(&"x")
		await run(0.02)
		if i == 2:
			await run(0.3)
			check("leg_fall", "three swings", 0.0, float(count(&"axe_leg_fall")))
	await run(0.4)
	check("leg_fall", "eight swings", 2.0, float(count(&"axe_leg_fall")))
	check("leg_fall", "90 % each", 1.8, dealt(&"axe_leg_fall", true), 0.02)
	yes("leg_fall", "it stands", not down(e))


func _leg_slam() -> void:
	fresh(["legacy:axe:slam"], false, StringName(host))
	post(HOME + Vector2(150.0, 0.0))
	await cast(&"sub")
	await run(0.7)
	check("leg_slam", "x attack", A.LEG_SK_MULT, dealt(&"axe_sub_slam", true), 0.02)
	await finish()
	check("leg_slam", "cooldown", 12.0, p.cd_sub.total, 0.02)
	fresh(["legacy:axe:slam"], false, StringName(host))
	await cast(&"sub")
	await run(0.3)
	yes("leg_slam", "nobody near: it stays ready", p.cd_sub.left() <= 0.0)
