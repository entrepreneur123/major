extends "res://src/test/job_kit.gd"
## Dev tool: proves the numbers in the texts of the 조련사 (his dog, the disc, the pack, his eight augments, his
## three legacies): with the card, without it, and with its condition off.
##   run.sh 170 headless --tool=tamer_check --play --nosave --fixed --stage=5 --job=tamer [--kit-only=dog,pack]
## Own strips (gfx): dog (it runs at somebody and bites), sit (it comes home and sits down), and with
## --kit-cards=hold / guard / legacy:chain:storm: hold (the fourth bite), guard (he is struck), sub (the skill of
## the sub job while the disc is out).

const D := preload("res://src/jobs/tamer.gd")


func job_id() -> StringName:
	return &"tamer"


func rows() -> Array:
	return [["dog", _dog], ["throw", _throw], ["down", _down], ["wide", _wide], ["wait", _wait], ["sub", _sub], ["pack", _pack], ["court", _court], ["master", _master],
		["same", _same], ["hold", _hold], ["far", _far], ["joy", _joy], ["guard", _guard], ["more", _more], ["refund", _refund], ["weak", _weak],
		["leg_dog", _leg_dog], ["leg_disc", _leg_disc], ["leg_pack", _leg_pack], ["texts2", _numbers]]


func begin_strip(what: String) -> void:
	match what:
		"dog", "hold":
			for e: Enemy in w.enemies.duplicate():
				e.position = HOME + Vector2(105.0, 14.0) if e == w.enemies[0] else Vector2(0.0, -2000.0)
			dogs()[0].position = HOME + Vector2(-100.0, 20.0)
			p.job.get(&"_bites")[0] = 3
		"sit":
			w.clear_all()
			p.position = HOME + Vector2(150.0, 0.0)
		"guard":
			struck(5.0)
		"sub":
			p.start_action(p.job.basic(p, 0))
			w.defer(0.24, func() -> void: Pad.press(&"sub"))


# --- helpers ----------------------------------------------------------------------------------------------------------

func away() -> bool:
	return bool(p.job.call(&"_away"))


func disc() -> Node2D:
	return p.job.get(&"_disc") as Node2D


func dogs() -> Array:
	return p.job.get(&"_dogs")


## No teeth in this check: the dog has nobody to go for.
func leash() -> void:
	p.job.call(&"_tick_dogs", p)
	for n: Node2D in dogs():
		n.set("goal_fn", Callable())


func at(tag: StringName) -> Array:
	return hits.filter(func(h: Dictionary) -> bool: return h.tag == tag)


## A basic to its end, and the disc back in his hand.
func throws(step: int) -> void:
	await swing(step)
	while away():
		await run(0.016)


## The forehand disc straight along his aim, whoever stands nearer beside it.
func loose() -> void:
	p.aim = Vector2.RIGHT
	p.job.call(&"_throw_fore", p)
	while away():
		await run(0.016)


## The pack straight to the right, whoever stands beside its way.
func straight() -> void:
	Pad.set_touch_stick(Vector2.RIGHT, true)
	await cast()
	Pad.set_touch_stick(Vector2.ZERO, false)
	p.job.set(&"_way", Vector2.RIGHT)


func whistle() -> void:
	await cast()
	await finish()
	await run(1.6)


# --- trait, basics, skill ---------------------------------------------------------------------------------------------

func _dog() -> void:
	fresh()
	await run(0.05)
	check("dog", "dogs at his side", 1.0, float(dogs().size()))
	var n: Node2D = dogs()[0]
	await run(1.0)
	yes("dog", "nobody there: it sits beside him (%.0f px off)" % n.position.distance_to(p.position), n.position.distance_to(p.position) < 60.0 and hits.is_empty())
	# the nearest within 300 px of him
	var far := post(HOME + Vector2(0.0, -330.0 - 20.0))
	await run(1.5)
	check("dog", "somebody 350 px off: bites", 0.0, float(count(&"tamer_bite")))
	var near := post(HOME + Vector2(180.0, 0.0))
	await run(6.0)
	var b := at(&"tamer_bite")
	yes("dog", "it bites the one within 300 px, only that one", b.size() > 4 and b.all(func(h: Dictionary) -> bool: return h.e == near))
	check("dog", "x attack", 0.35, dealt(&"tamer_bite"))
	check("dog", "a summon's hit, not a basic", 1.0, 1.0 if b[0].src == &"summon" else 0.0)
	check("dog", "seconds between two bites", 0.8, (float(b[4].t) - float(b[0].t)) / 4.0, 0.03)
	check("dog", "speed of the bitten one, x", 0.85, near.speed_mul())
	check("dog", "speed of the other, x", 1.0, far.speed_mul())
	# the one the disc hit comes before the nearest
	fresh()
	leash()
	var a := post(HOME + Vector2(80.0, 60.0))
	var c := post(HOME + Vector2(200.0, 0.0))
	await run(0.05)
	p.job.get(&"_dogs")[0].set("goal_fn", Callable(p.job, &"_dog_goal"))
	await run(1.0)
	yes("dog", "before the throw: the nearest one", at(&"tamer_bite").all(func(h: Dictionary) -> bool: return h.e == a) and count(&"tamer_bite") > 0)
	await loose()
	hits.clear()
	await run(1.5)
	yes("dog", "the disc hit the other one: it runs there", at(&"tamer_bite").all(func(h: Dictionary) -> bool: return h.e == c) and count(&"tamer_bite") > 0)
	yes("dog", "nobody can hit it, it is no enemy", not (dogs()[0] is Enemy))
	# the court swept: it is there again, and there is still only one
	w.clear_all()
	await run(0.1)
	check("dog", "a court swept clean: dogs", 1.0, float(dogs().size()))
	yes("dog", "and it is alive", is_instance_valid(dogs()[0]) and not dogs()[0].dead)


func _throw() -> void:
	for step in 2:
		fresh()
		leash()
		for i in 3:
			post(HOME + Vector2(90.0 + 66.0 * float(i), 0.0))
		await throws(step)
		var t := StringName("tamer_%d" % (step + 1))
		check("throw", "basic %d out, x attack" % (step + 1), D.MULT[step], dealt(t))
		check("throw", "basic %d back, x attack" % (step + 1), D.MULT[step] * 0.5, dealt(&"tamer_back"))
		var once := {}
		for h in hits:
			once["%s:%d" % [h.tag, (h.e as Enemy).get_instance_id()]] = true
		check("throw", "basic %d: nobody struck twice on one way" % (step + 1), float(hits.size()), float(once.size()))
		if step == 0:
			check("throw", "three in a row, out", 3.0, float(count(t)))
			check("throw", "three in a row, back", 3.0, float(count(&"tamer_back")))
		check("throw", "all of one throw share one swing", 1.0, float(hits.map(func(h: Dictionary) -> int: return h.sid).filter(func(x: int) -> bool: return x == int(hits[0].sid)).size()) / float(hits.size()))
	check("throw", "it flies this far", 250.0, await _far_of([]), 0.03)
	# the bow: from every distance it goes through the one he aims at
	for dist: float in [60.0, 110.0, 170.0, 220.0]:
		for side: float in [1.0, -1.0]:
			fresh()
			leash()
			var e := post(HOME + Vector2(dist * side, 0.0))
			p.facing = int(side)
			p.aim = Vector2(side, 0.0)
			p.cancel_action()
			p.start_action(p.job.basic(p, 1))
			await run(0.02)
			while p.acting() or away():
				await run(0.016)
			yes("throw", "backhand, %d px %s: struck on the way out" % [int(dist), "right" if side > 0.0 else "left"], at(&"tamer_2").any(func(h: Dictionary) -> bool: return h.e == e))
	# up, down: the same
	for a: float in [-90.0, 90.0, -45.0, 135.0]:
		for step in 2:
			fresh()
			leash()
			post(HOME + Vector2.from_angle(deg_to_rad(a)) * 170.0)
			p.aim = Vector2.from_angle(deg_to_rad(a))
			p.start_action(p.job.basic(p, step))
			while p.acting() or away():
				await run(0.016)
			check("throw", "basic %d at %d degrees: out and back" % [step + 1, int(a)], 2.0, float(hits.size()))


func _far_of(cards: Array) -> float:
	fresh(cards)
	leash()
	p.position.x = -220.0
	p.aim = Vector2.RIGHT
	p.start_action(p.job.basic(p, 0))
	var x0 := p.position.x
	var far := 0.0
	while p.acting() or away():
		await run(0.016)
		if away():
			far = maxf(far, disc().position.x - x0)
	return far


func _down() -> void:
	fresh()
	leash()
	var a := post(HOME + Vector2(150.0, 0.0))
	var b := post(HOME + Vector2(200.0, 90.0))
	var c := post(HOME + Vector2(130.0, -140.0))
	var d2 := post(HOME + Vector2(70.0, 190.0))
	await throws(2)
	check("down", "the one he aims at, x attack", D.MULT[2], dealt(&"tamer_3"))
	check("down", "bounces, x of it", 0.7, dealt(&"tamer_bounce") / D.MULT[2])
	check("down", "bounces", 2.0, float(count(&"tamer_bounce")))
	yes("down", "first him, then the two nearest", hits.size() == 3 and hits[0].e == a and hits[1].e == b and hits[2].e in [c, d2])
	fresh()
	leash()
	post(HOME + Vector2(150.0, 0.0))
	await throws(2)
	check("down", "alone: struck once, no bounce", 1.0, float(hits.size()))


## Whoever is near enough for him to throw at is hit, however far his reach has grown.
func _wide() -> void:
	for area: float in [1.0, 1.3, 1.6, 1.8]:
		for cards: Array in [[], ["far"]]:
			for step in 3:
				fresh(cards)
				leash()
				p.stats.add(&"kit_wide", &"area", area - 1.0, "buff")
				var e := post(HOME)
				p.position = HOME + Vector2(-260.0, 0.0)
				e.position = p.position + Vector2(p.engage_reach() + e.radius - 4.0, 0.0)
				pins[e] = e.position
				await run(0.05)
				p.cancel_action()
				p.start_action(p.job.basic(p, step))
				while p.acting() or away():
					await run(0.016)
				yes("wide", "area x%.1f%s, basic %d: the one %d px off is hit" % [p.area(), " far" if not cards.is_empty() else "", step + 1, int(p.engage_reach())], hits.any(func(h: Dictionary) -> bool: return h.e == e))


## While it is away nothing is thrown; then the next one follows, and the hand is full again whatever happens.
func _wait() -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(150.0, 0.0))
	auto()
	var early := 0
	var order: Array[int] = []
	var last := &""
	var to := G.t + 10.0
	while G.t < to:
		await run(0.016)
		var a: StringName = p.act.get("id", &"")
		if a != last and String(a).begins_with("tamer_"):
			order.append(int(String(a).trim_prefix("tamer_")))
			if away():
				early += 1
		last = a
	check("wait", "swings begun with an empty hand", 0.0, float(early))
	var good := order.size() >= 9
	for i in order.size():
		good = good and order[i] == i % 3 + 1
	yes("wait", "one, two, three, one ... (%d throws in 10 s)" % order.size(), good)
	fresh()
	p.start_action(p.job.basic(p, 0))
	await run(0.35)
	yes("wait", "the disc is out", away())
	w.clear_all()
	await run(0.1)
	yes("wait", "the court is cleared: he has it again", not away())
	# the skill while it is out
	fresh()
	post(HOME + Vector2(150.0, 0.0))
	p.start_action(p.job.basic(p, 0))
	await run(0.35)
	await cast()
	await run(0.2)
	check("wait", "the skill does not wait for it", 1.0, 1.0 if p.act.get("id", &"") == &"tamer_pack" else 0.0)
	await run(2.0)
	yes("wait", "and it has come home", not away())


## The skill of a sub job while the disc is out: both go their way, and the throws go on after it.
func _sub() -> void:
	for id: String in ["legacy:chain:storm", "legacy:knight:cut", "legacy:ninja:slash", "legacy:driver:car"]:
		fresh([id])
		if p.sub_skill.is_empty():
			print("  (no such skill: %s)" % id)
			continue
		post(HOME + Vector2(150.0, 0.0))
		p.start_action(p.job.basic(p, 0))
		await run(0.24)
		yes("sub", "%s: the disc is out" % id, away())
		await cast(&"sub")
		yes("sub", "%s: it was used while the hand is empty" % id, p.cd_sub.left() > 1.0)
		await finish()
		await run(1.0)
		yes("sub", "%s: he has the disc again" % id, not away())
		hits.clear()
		auto()
		await run(3.0)
		yes("sub", "%s: and throws on (%d hits)" % [id, count(&"tamer_1") + count(&"tamer_2")], count(&"tamer_1") > 0 and count(&"tamer_2") > 0)


func _pack() -> void:
	fresh()
	leash()
	var on: Array[Enemy] = []
	for i in 5:
		on.append(post(HOME + Vector2(-60.0 + 70.0 * float(i), [0.0, -80.0, 84.0, 40.0, -20.0][i])))
	var off := post(HOME + Vector2(80.0, -190.0))
	Pad.set_touch_stick(Vector2.RIGHT, true)
	yes("pack", "ready", p.cd_skill.left() <= 0.0)
	Pad.press(&"skill")
	await run(0.03)
	Pad.release(&"skill")
	Pad.set_touch_stick(Vector2.ZERO, false)
	check("pack", "cooldown", 10.0, p.cd_skill.left() + 0.03, 0.02)
	await finish()
	await run(1.2)
	check("pack", "x attack", 2.8, dealt(&"tamer_pack"))
	check("pack", "knocked down, seconds", 0.6, float(at(&"tamer_pack")[0].stun))
	check("pack", "bodies on the band, once each", 5.0, float(count(&"tamer_pack")))
	yes("pack", "also the one behind him", at(&"tamer_pack").any(func(h: Dictionary) -> bool: return h.e == on[0]))
	yes("pack", "nobody beside it", at(&"tamer_pack").all(func(h: Dictionary) -> bool: return h.e != off))
	# how wide
	for y: float in [105.0, 150.0]:
		fresh()
		leash()
		post(HOME + Vector2(120.0, y))
		await straight()
		await finish()
		await run(1.0)
		check("pack", "somebody %d px beside the middle" % int(y), 1.0 if y < 126.0 else 0.0, float(count(&"tamer_pack")))
	# without the stick: through the thickest group
	fresh()
	leash()
	post(HOME + Vector2(150.0, 0.0))
	for i in 4:
		post(HOME + Vector2(-20.0 + 14.0 * float(i % 2), 90.0 + 60.0 * float(i)))
	await whistle()
	yes("pack", "no stick: the four in a row are run over (%d)" % count(&"tamer_pack"), count(&"tamer_pack") >= 4)


## From every place, every way: every dog of it stays on the court's width, and the pack ends.
func _court() -> void:
	var a := Cfg.ARENA.grow(-Cfg.ARENA_PAD + 1.0)
	var missed := 0
	var stuck := 0
	for awake: bool in [false, true]:
		fresh(["more"], awake)
		for from: Vector2 in [a.position + Vector2.ONE * 4.0, a.end - Vector2.ONE * 4.0, HOME]:
			for i in 4:
				for e: Enemy in w.enemies.duplicate():
					e.queue_free()
				w.enemies.clear()
				pins.clear()
				p.cd_skill.reset()
				p.position = from
				var d2 := Vector2.from_angle(TAU * float(i) / 4.0)
				var v := Mx.clamp_to_rect(from + d2 * 90.0, a, 0.0)
				post(v)
				hits.clear()
				leash()
				Pad.set_touch_stick(d2, true)
				await run(0.02)
				p.position = from
				Pad.press(&"skill")
				await run(0.03)
				Pad.release(&"skill")
				Pad.set_touch_stick(Vector2.ZERO, false)
				await finish()
				await run(3.2 if awake else 1.6)
				missed += 0 if count(&"tamer_pack") == (2 if awake else 1) else 1
				stuck += w.extras.filter(func(n: Node) -> bool: return n.get_script() == D.Pack).size()
	check("court", "runs that missed the one beside him", 0.0, float(missed))
	check("court", "packs that never left", 0.0, float(stuck))


func _master() -> void:
	fresh([], true)
	await run(0.1)
	check("master", "dogs", 2.0, float(dogs().size()))
	leash()
	for i in 3:
		post(HOME + Vector2(60.0 + 80.0 * float(i), 20.0))
	await whistle()
	await run(1.4)
	check("master", "x attack, each way", 2.0, dealt(&"tamer_pack"))
	check("master", "three bodies, there and back", 6.0, float(count(&"tamer_pack")))
	# both dogs bite, each its own
	fresh([], true)
	var a := post(HOME + Vector2(100.0, 0.0))
	var b := post(HOME + Vector2(-120.0, 40.0))
	await run(6.0)
	var na := at(&"tamer_bite").filter(func(h: Dictionary) -> bool: return h.e == a).size()
	var nb := at(&"tamer_bite").filter(func(h: Dictionary) -> bool: return h.e == b).size()
	yes("master", "two enemies: each has a dog at it (%d, %d)" % [na, nb], na > 4 and nb > 4)
	fresh([], true)
	leash()
	post(HOME + Vector2(150.0, D.DISC_R + 21.0))
	await loose()
	yes("master", "the larger disc hits what the small one passes", count(&"tamer_1") == 1)
	fresh()
	leash()
	post(HOME + Vector2(150.0, D.DISC_R + 21.0))
	await loose()
	check("master", "the small one", 0.0, float(count(&"tamer_1")))


# --- his own augments ----------------------------------------------------------------------------------------------------

func _same() -> void:
	for with: bool in [false, true]:
		fresh(["same"] if with else [])
		post(HOME + Vector2(150.0, 0.0))
		await run(1.2)
		check("same", "not hit by the disc: a bite, x attack", 0.35, dealt(&"tamer_bite"))
		await throws(0)
		hits.clear()
		await run(0.9)
		check("same", "hit by it a moment ago%s" % ("" if with else ", without the card"), 0.525 if with else 0.35, dealt(&"tamer_bite"))
		await run(1.8)
		hits.clear()
		await run(0.9)
		check("same", "longer than 2 s ago", 0.35, dealt(&"tamer_bite"))


func _hold() -> void:
	for with: bool in [false, true]:
		fresh(["hold"] if with else [])
		post(HOME + Vector2(120.0, 0.0))
		await run(7.5)
		var b := at(&"tamer_bite")
		yes("hold", "eight bites", b.size() >= 8)
		for i: int in [2, 3, 6, 7]:
			check("hold", "bite %d%s: holds, seconds" % [i + 1, "" if with else ", without the card"], 0.5 if with and i % 4 == 3 else 0.0, float(b[i].stun))


func _far() -> void:
	var a := await _far_of([])
	var b := await _far_of(["far"])
	check("far", "how far it flies, x", 1.25, b / a, 0.02)
	fresh()
	var r0 := p.engage_reach()
	fresh(["far"])
	check("far", "he throws from further away, x", 1.25, p.engage_reach() / r0)


func _joy() -> void:
	for with: bool in [false, true]:
		fresh(["joy"] if with else [])
		var m0 := p.stats.get_stat(&"move")
		var e := post(HOME + Vector2(120.0, 0.0))
		await run(0.6)
		e.hp = 0.01
		while not e.dead:
			await run(0.016)
		await run(0.03)
		check("joy", "the dog felled one%s: his speed, x" % ("" if with else ", without the card"), 1.0 + D.TR_JOY if with else 1.0, p.stats.get_stat(&"move") / m0)
		check("joy", "... and his arms, x", 1.0 + D.TR_JOY_ASPD if with else 1.0, p.stats.get_stat(&"aspd") / p.stats.base[&"aspd"])
		await run(D.TR_JOY_T - 0.2)
		check("joy", "shortly before its end", 1.0 + D.TR_JOY if with else 1.0, p.stats.get_stat(&"move") / m0)
		await run(0.3)
		check("joy", "shortly after it", 1.0, p.stats.get_stat(&"move") / m0)
	fresh(["joy"])
	leash()
	var m1 := p.stats.get_stat(&"move")
	var f := post(HOME + Vector2(120.0, 0.0))
	f.hp = 0.01
	await throws(0)
	check("joy", "the disc felled one: nothing", 1.0, p.stats.get_stat(&"move") / m1)


func _guard() -> void:
	for with: bool in [false, true]:
		fresh(["guard"] if with else [])
		var e := post(HOME + Vector2(70.0, 0.0))
		await run(0.6)
		struck(5.0)
		var t0 := G.t
		while count(&"tamer_guard") == 0 and G.t - t0 < 1.0:
			await run(0.016)
		check("guard", "struck%s: x attack" % ("" if with else ", without the card"), D.TR_GUARD if with else 0.0, dealt(&"tamer_guard"))
		if with:
			yes("guard", "at once (%.2f s), at him who struck" % (G.t - t0), G.t - t0 < 0.3 and at(&"tamer_guard")[0].e == e)
			await run(D.TR_GUARD_CD - 2.0)
			struck(5.0)
			await run(0.5)
			check("guard", "struck again before its time: leaps in all", 1.0, float(count(&"tamer_guard")))
			await run(1.8)
			struck(5.0)
			await run(0.5)
			check("guard", "after its time: leaps in all", 2.0, float(count(&"tamer_guard")))


func _more() -> void:
	for with: bool in [false, true]:
		for y: float in [100.0, 150.0]:
			fresh(["more"] if with else [])
			leash()
			post(HOME + Vector2(120.0, y))
			await straight()
			await run(0.4)
			if y == 100.0:
				var n := 0
				for q: Node in w.get_tree().root.find_children("*", "Node2D", true, false):
					if q.get_script() == D.Pack:
						n = int(q.get("n"))
				check("more", "dogs in the pack%s" % ("" if with else ", without the card"), 9.0 if with else 6.0, float(n))
			await finish()
			await run(1.0)
			check("more", "somebody %d px beside the middle%s" % [int(y), "" if with else ", without the card"], 1.0 if with or y < 126.0 else 0.0, float(count(&"tamer_pack")))


func _refund() -> void:
	for with: bool in [false, true]:
		for n: int in [3, 8]:
			fresh(["refund"] if with else [])
			leash()
			for i in n:
				post(HOME + Vector2(30.0 + 36.0 * float(i % 4), -40.0 if i < 4 else 50.0))
			await straight()
			var t0 := G.t
			var left0 := p.cd_skill.left()
			await finish()
			await run(1.0)
			check("refund", "%d run over%s: seconds taken off" % [n, "" if with else ", without the card"], minf(0.5 * float(n), 3.0) if with else 0.0,
				left0 - (G.t - t0) - p.cd_skill.left(), 0.03)


func _weak() -> void:
	for with: bool in [false, true]:
		fresh(["weak"] if with else [])
		var e := post(HOME + Vector2(100.0, 0.0))
		var was := e.dmg
		await run(1.2)
		check("weak", "a bitten one deals%s, x" % ("" if with else ", without the card"), 0.88 if with else 1.0, e.dmg / was)
		await run(2.0)
		check("weak", "bitten again and again: still", 0.88 if with else 1.0, e.dmg / was)
		leash()
		await run(2.2)
		check("weak", "no bite for 2 s: his own again", 1.0, e.dmg / was)


# --- the legacies ---------------------------------------------------------------------------------------------------------

func _leg_dog() -> void:
	fresh(["legacy:tamer:dog"], false, StringName(host))
	var e := post(HOME + Vector2(200.0, 0.0))
	await run(7.0)
	var b := at(&"tamer_bite")
	yes("leg_dog", "it bites", b.size() > 4)
	check("leg_dog", "x attack", D.LEG_BITE, dealt(&"tamer_bite"))
	check("leg_dog", "seconds between two bites", 1.2, (float(b[4].t) - float(b[0].t)) / 4.0, 0.03)
	check("leg_dog", "it slows nobody", 1.0, e.speed_mul())


func _leg_disc() -> void:
	fresh(["legacy:tamer:disc"], false, StringName(host))
	for i in 2:
		post(HOME + Vector2(70.0 + 90.0 * float(i), 0.0))
	for i in 8:
		p.emit2(&"basic_swing", 1000 + i, &"x")
		await run(0.02)
		if i == 2:
			await run(1.2)
			check("leg_disc", "three basics: nothing", 0.0, float(count(&"tamer_leg_disc")))
	await run(1.5)
	check("leg_disc", "eight basics, two bodies: struck on the way out", 4.0, float(count(&"tamer_leg_disc")))
	check("leg_disc", "and back", 4.0, float(count(&"tamer_leg_back")))
	check("leg_disc", "out, x attack", 0.6, dealt(&"tamer_leg_disc"))
	check("leg_disc", "back, x attack", 0.3, dealt(&"tamer_leg_back"))


func _leg_pack() -> void:
	fresh(["legacy:tamer:pack"], false, StringName(host))
	for i in 3:
		post(HOME + Vector2(80.0 + 70.0 * float(i), 10.0))
	await cast(&"sub")
	check("leg_pack", "cooldown", 13.0, p.cd_sub.left() + 0.03, 0.02)
	await finish()
	await run(1.2)
	check("leg_pack", "x attack", D.LEG_SK_MULT, dealt(&"tamer_sub_pack"))
	check("leg_pack", "three bodies, once each", 3.0, float(count(&"tamer_sub_pack")))
	check("leg_pack", "knocked down, seconds", 0.6, float(at(&"tamer_sub_pack")[0].stun))
	fresh(["legacy:tamer:pack"], false, StringName(host))
	await cast(&"sub")
	yes("leg_pack", "nobody there: it is not spent", p.cd_sub.left() <= 0.0)


## The numbers the texts say are the ones the code uses.
func _numbers() -> void:
	var j := JobDB.create(job_id())
	var all := ""
	for t: Dictionary in j.traits() + j.legacies():
		all += "%s | %s | %s\n" % [t.name, t.desc, t.detail]
	for k: String in CardLimits.TEXT:
		if k.contains("tamer"):
			all += "\n".join(CardLimits.of(k)) + "\n"
	for l: String in j.card_lines() + j.awaken_lines():
		all += l + "\n"
	for say: String in ["%s초마다 %d%%" % [String.num(D.BITE_EVERY), roundi(D.BITE * 100.0)], "물린 적 %d%% 느려짐" % roundi(D.BITE_SLOW * 100.0), "%d%%" % roundi(D.SK_MULT * 100.0),
			"지나갈 때마다 %d%%" % roundi(D.SK2_MULT * 100.0), "%d%% 세게" % roundi(D.TR_SAME * 100.0), "원반이 %d%% 더" % roundi(D.TR_FAR * 100.0),
			"이동 속도 +%d%%, 공격 속도 +%d%%" % [roundi(D.TR_JOY * 100.0), roundi(D.TR_JOY_ASPD * 100.0)], "바로 달려든다. %d%%" % roundi(D.TR_GUARD * 100.0), "4초에 한 번",
			"주는 피해가 %d%% 준다" % roundi(D.TR_WEAK * 100.0), "적을 문다. %d%%" % roundi(D.LEG_BITE * 100.0), "원반을 던진다. %d%%" % roundi(D.LEG_DISC * 100.0), "올 때는 공격력 %d%%" % roundi(D.LEG_DISC_BACK * 100.0),
			"지나간다. %d%%" % roundi(D.LEG_SK_MULT * 100.0), "0.6초 기절", "쿨타임 %d초" % int(D.LEG_SK_CD)]:
		yes("texts2", "the texts say '%s'" % say, say in all)
	# (the widths of the pack's road, told as shares of the screen: 600 px of floor)
	yes("texts2", "a third of the screen, half of it", "화면 폭의 1/3쯤에서 절반쯤으로" in all and absf(D.SK_WIDE / 600.0 - 1.0 / 3.0) < 0.06 and absf(D.TR_MORE_WIDE / 600.0 - 0.5) < 0.06)
