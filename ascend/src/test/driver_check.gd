extends "res://src/test/job_kit.gd"
## Dev tool: proves the numbers in the texts of the 드라이버 (gears, rolling tyre, car, his eight augments, his
## three legacies): with the card, without it, and with its condition off.
##   run.sh 170 headless --tool=driver_check --play --nosave --fixed --stage=5 --job=driver [--kit-only=gears,car]

const D := preload("res://src/jobs/driver.gd")


func job_id() -> StringName:
	return &"driver"


func rows() -> Array:
	return [["gears", _gears], ["basics", _basics], ["wait", _wait], ["car", _car], ["court", _court], ["racer", _racer],
		["start", _start], ["keep", _keep], ["firm", _firm], ["six", _six], ["roll", _roll], ["slow", _slow], ["wide", _wide],
		["refund", _refund], ["leg_gear", _leg_gear], ["leg_roll", _leg_roll], ["leg_car", _leg_car], ["texts2", _numbers]]


# --- the stage ------------------------------------------------------------------------------------------------------

func gear() -> int:
	return int(p.job.get(&"_gear"))


## He runs for `sec`, up and down in the middle of the court.
func walk(sec: float) -> void:
	var to := G.t + sec
	var way := 1.0
	while G.t < to:
		if absf(p.position.x) > 90.0:
			way = -signf(p.position.x)
		Pad.set_touch_stick(Vector2(way, 0.0), true)
		await run(0.016)
	Pad.set_touch_stick(Vector2.ZERO, false)


## In the gear `n` at once, standing on HOME.
func geared(n: int) -> void:
	p.job.call(&"_shift", p, n, true)
	p.position = HOME
	p.vel = Vector2.ZERO
	p.facing = 1
	p.aim = Vector2.RIGHT


## Seconds until the gear changes (or `most`), standing still.
func until_shift(most: float) -> float:
	var g := gear()
	var t0 := G.t
	while gear() == g and G.t - t0 < most:
		await run(0.016)
	return G.t - t0


func tyre_out() -> bool:
	return bool(p.job.call(&"_away"))


func most(tag: StringName) -> float:
	var x := 0.0
	for h in hits:
		if h.tag == tag:
			x = maxf(x, float(h.x))
	return x


# --- trait, basics, skill ---------------------------------------------------------------------------------------------

func _gears() -> void:
	fresh()
	check("gears", "he starts in gear", 0.0, float(gear()))
	var move0 := p.stats.get_stat(&"move")
	await walk(0.45)
	check("gears", "after 0.45 s on the move", 0.0, float(gear()))
	await walk(0.30)
	check("gears", "after 0.75 s on the move", 1.0, float(gear()))
	await walk(1.2)
	check("gears", "after 1.95 s", 3.0, float(gear()))
	await walk(2.4)
	check("gears", "after 4.35 s: the top one", 5.0, float(gear()))
	check("gears", "moving in fifth, x", 1.15, p.stats.get_stat(&"move") / move0)
	# standing: 1 s for nothing, then one every 0.5 s
	var t := await until_shift(4.0)
	check("gears", "standing still, seconds to the first one lost", D.GEAR_HOLD + D.GEAR_DOWN, t, 0.12)
	check("gears", "one lost", 4.0, float(gear()))
	t = await until_shift(4.0)
	check("gears", "seconds to the next", 0.5, t, 0.05)
	await run(2.0)
	check("gears", "standing on: none left", 0.0, float(gear()))
	check("gears", "and his speed is his own again, x", 1.0, p.stats.get_stat(&"move") / move0)
	# a hit costs one
	geared(4)
	struck(10.0)
	check("gears", "hit in fourth", 3.0, float(gear()))
	geared(0)
	struck(10.0)
	check("gears", "hit in none", 0.0, float(gear()))
	# damage
	for g: int in [0, 1, 3, 5]:
		fresh()
		post(HOME + Vector2(80.0, 0.0))
		geared(g)
		await swing(0)
		check("gears", "first basic in gear %d, x attack" % g, D.MULT[0] * (1.0 + 0.05 * float(g)), dealt(&"driver_1"))
	# a saved run takes the gear along; a new run starts without
	fresh()
	geared(4)
	var kept := p.pack_keeps()
	fresh()
	check("gears", "a new run", 0.0, float(gear()))
	p.unpack_keeps(kept)
	check("gears", "a run taken up again", 4.0, float(gear()))


func _basics() -> void:
	for step in 2:
		fresh()
		for i in 3:
			post(HOME + Vector2(76.0 if i == 1 else 86.0, 0.0).rotated(float(i - 1) * 0.7))
		await swing(step)
		check("basics", "basic %d, x attack" % (step + 1), D.MULT[step], dealt(StringName("driver_%d" % (step + 1))))
		check("basics", "basic %d: bodies in front of him struck" % (step + 1), 3.0, float(count(StringName("driver_%d" % (step + 1)))))
	fresh()
	post(HOME + Vector2(60.0, 0.0))
	var behind := post(HOME + Vector2(-80.0, 0.0))
	await swing(0)
	yes("basics", "nobody behind him is struck", hits.filter(func(h: Dictionary) -> bool: return h.e == behind).is_empty())
	# the tyre: everyone on its way, once out and once back
	fresh()
	for i in 3:
		post(HOME + Vector2(90.0 + 70.0 * float(i), 0.0))
	await swing(2)
	await run(1.5)
	check("basics", "rolled out, x attack", D.MULT[2], dealt(&"driver_3"))
	check("basics", "bodies on its way, once each", 3.0, float(count(&"driver_3")))
	check("basics", "rolling back, x attack", D.MULT[2] * 0.5, dealt(&"driver_back"))
	check("basics", "bodies on its way back, once each", 3.0, float(count(&"driver_back")))
	yes("basics", "and he has it again", not tyre_out())
	# a small turn that takes more of them: he kicks it that way (and still through the one he aims at)
	fresh()
	var first := post(HOME + Vector2(80.0, 0.0))
	for i in 2:
		post(HOME + Vector2(150.0 + 50.0 * float(i), 0.0).rotated(deg_to_rad(22.0)))
	await swing(2)
	await run(1.0)
	check("basics", "two more stand 22 degrees aside: struck on the way out", 3.0, float(count(&"driver_3")))
	yes("basics", "the one he aimed at is one of them", not hits.filter(func(h: Dictionary) -> bool: return h.e == first).is_empty())
	# how far
	check("basics", "it rolls this far", D.ROLL_LEN, await _roll_far([]), 0.03)
	# kicked on the run his legs run on (he may not glide along in a lunge), but for the kick itself
	fresh()
	p.position.x = -200.0
	Pad.set_touch_stick(Vector2.RIGHT, true)
	await run(0.3)
	p.start_action(p.job.basic(p, 2))
	var down := 0.0
	while p.act_frac() < D.T_LEG:
		await run(0.016)
		down = p._leg_run if p.act_frac() < D.T_LEG else down
	while p.act_frac() < D.STRIKE[2]:
		await run(0.016)
	var kick: float = p._leg_run
	await finish()
	Pad.set_touch_stick(Vector2.ZERO, false)
	check("basics", "on the run, the tyre on the floor: running legs", 1.0, down)
	check("basics", "at the kick", 0.0, kick, 0.2)


func _roll_far(cards: Array) -> float:
	fresh(cards)
	p.cancel_action()
	p.position.x = -180.0                # the border turns it back early
	p.aim = Vector2.RIGHT
	p.start_action(p.job.basic(p, 2))
	var x0 := -180.0 + D.SET_AT.x
	var far := 0.0
	while p.acting() or tyre_out():
		await run(0.016)
		if tyre_out():
			var x: float = (p.job.get(&"_roll") as Node2D).position.x
			far = maxf(far, x - x0)
	return far


## While it is away nothing is swung; then the first basic follows.
func _wait() -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(80.0, 0.0))
	auto()
	var early := 0
	var order: Array[int] = []
	var last := &""
	var to := G.t + 8.0
	while G.t < to:
		await run(0.016)
		var a: StringName = p.act.get("id", &"")
		if a != last and String(a).begins_with("driver_"):
			order.append(int(String(a).trim_prefix("driver_")))
			if a != &"driver_3" and tyre_out():
				early += 1
		last = a
	check("wait", "swings begun with empty hands", 0.0, float(early))
	var good := order.size() >= 9
	for i in order.size():
		good = good and order[i] == i % 3 + 1
	yes("wait", "one, two, three, one ... (%d swings in 8 s)" % order.size(), good)
	# the skill with the tyre away, a round cleared with the tyre away: it is simply back
	fresh()
	p.start_action(p.job.basic(p, 2))
	await run(0.5)
	yes("wait", "the tyre is out", tyre_out())
	w.clear_all()
	await run(0.1)
	yes("wait", "the court is cleared: he has it again", not tyre_out())


func _car() -> void:
	fresh()
	var line: Array[Enemy] = []
	for i in 4:
		line.append(post(HOME + Vector2(-90.0 + 90.0 * float(i) if i > 0 else 80.0, 0.0 if i % 2 == 0 else 26.0)))
	var off := post(HOME + Vector2(60.0, -150.0))
	p.position = Vector2(-220.0, HOME.y)
	Pad.set_touch_stick(Vector2.RIGHT, true)
	var from := p.position
	hits.clear()
	yes("car", "ready", p.cd_skill.left() <= 0.0)
	Pad.press(&"skill")
	await run(0.03)
	Pad.release(&"skill")
	Pad.set_touch_stick(Vector2.ZERO, false)
	check("car", "cooldown", 10.0, p.cd_skill.left() + 0.03, 0.02)
	var safe := 0
	var bare := 0
	var t0 := G.t
	while p.acting():
		await run(0.016)
		if bool(p.job.get(&"_riding")):
			if p.is_invuln():
				safe += 1
			else:
				bare += 1
	yes("car", "nothing can hurt him while he drives (%d frames)" % safe, safe > 15 and bare == 0)
	yes("car", "and it can again afterwards", not p.is_invuln())
	yes("car", "%.2f s in all" % (G.t - t0), G.t - t0 < 1.3)
	check("car", "he drove this far", 430.0, from.distance_to(p.position), 0.03)
	check("car", "x attack", D.SK_MULT, dealt(&"driver_car"))
	check("car", "bodies on the way, once each", 4.0, float(count(&"driver_car")))
	yes("car", "nobody off the way", hits.filter(func(h: Dictionary) -> bool: return h.e == off).is_empty())
	check("car", "he gets out in gear", 5.0, float(gear()))
	# without the stick it goes through the thickest group; they are thrown aside
	fresh()
	dummy(HOME + Vector2(150.0, 0.0))
	var crowd: Array[Enemy] = []
	for i in 4:
		crowd.append(dummy(HOME + Vector2(-20.0 + 14.0 * float(i % 2), 90.0 + 60.0 * float(i))))
	await cast()
	await finish()
	check("car", "no stick: struck of the four in a row", 4.0, float(count(&"driver_car")))
	await run(0.3)
	var aside := 0.0
	for e in crowd:
		aside += absf(e.position.x - HOME.x)
	yes("car", "thrown aside: %.0f px on average" % (aside / 4.0), aside / 4.0 > 45.0)


## From every place, every way: he ends inside the court.
func _court() -> void:
	var a := Cfg.ARENA.grow(-Cfg.ARENA_PAD + 1.0)
	var out := 0
	var short := 0
	for awake: bool in [false, true]:
		fresh([], awake)
		for at: Vector2 in [a.position + Vector2.ONE * 4.0, a.end - Vector2.ONE * 4.0, Vector2(a.end.x - 4.0, a.position.y + 4.0), HOME]:
			for i in 4:
				p.cd_skill.reset()
				p.position = at
				Pad.set_touch_stick(Vector2.from_angle(TAU * float(i) / 4.0 + 0.3), true)
				await run(0.02)
				p.position = at
				Pad.press(&"skill")
				await run(0.03)
				Pad.release(&"skill")
				Pad.set_touch_stick(Vector2.ZERO, false)
				var far := 0.0
				while p.acting():
					await run(0.016)
					far = maxf(far, p.position.distance_to(at))
					out += 0 if a.has_point(p.position) else 1
				short += 0 if far > 140.0 else 1
	check("court", "frames outside the court", 0.0, float(out))
	check("court", "drives that went nowhere", 0.0, float(short))


func _racer() -> void:
	fresh([], true)
	for i in 3:
		post(HOME + Vector2(90.0 + 110.0 * float(i), 0.0))
	var at := p.position
	await cast()
	await finish()
	check("racer", "x attack, each way", D.SK2_MULT, dealt(&"driver_car"))
	check("racer", "three bodies, there and back", 6.0, float(count(&"driver_car")))
	check("racer", "he is back where he was", 0.0, at.distance_to(p.position) / 100.0, 0.05)
	check("racer", "he gets out in gear", 5.0, float(gear()))
	fresh([], true)
	post(HOME + Vector2(90.0, 0.0))
	await swing(2)
	await run(1.2)
	check("racer", "the tyre out, x attack", D.MULT[2], dealt(&"driver_3"))
	check("racer", "the tyre back, x attack", D.MULT[2], dealt(&"driver_back"))
	fresh()
	var r0: float = p.job.call(&"_reach", 0)
	fresh([], true)
	yes("racer", "the wider tyre reaches further", float(p.job.call(&"_reach", 0)) > r0 * 1.1)


# --- his own augments ----------------------------------------------------------------------------------------------------

func _start() -> void:
	for with: bool in [false, true]:
		fresh(["start"] if with else [])
		p.emit1(&"stage_start", 6)
		check("start", "gear when the round starts%s" % ("" if with else ", without the card"), float(D.TR_START) if with else 0.0, float(gear()))
	geared(5)
	p.emit1(&"stage_start", 7)
	check("start", "already in fifth: he keeps it", 5.0, float(gear()))
	# the opening of a round holds him still: it may not cost him the gear he starts it with
	fresh(["start"])
	p.input_locked = true
	p.emit1(&"stage_start", 6)
	await run(2.5)
	p.input_locked = false
	await run(0.05)
	check("start", "gear when he may move, 2.5 s later", float(D.TR_START), float(gear()))
	check("start", "his arms are quicker, x", 1.0 + D.TR_START_ASPD, p.stats.get_stat(&"aspd") / p.stats.base[&"aspd"])
	check("start", "standing on: seconds to the first one lost", D.GEAR_HOLD + D.GEAR_DOWN, 0.05 + await until_shift(4.0), 0.12)
	await run(D.TR_START_T - 1.0)
	check("start", "... and no longer when that time is over, x", 1.0, p.stats.get_stat(&"aspd") / p.stats.base[&"aspd"])


func _keep() -> void:
	for with: bool in [false, true]:
		fresh(["keep"] if with else [])
		geared(5)
		await run(D.GEAR_HOLD + D.GEAR_DOWN * 2.0 + 0.1)
		check("keep", "gear after standing for a while%s" % ("" if with else ", without the card"), 5.0 if with else 3.0, float(gear()))
		geared(4)
		check("keep", "all he does in fourth gear%s, x" % ("" if with else ", without the card"), 1.0 + 4.0 * (D.TR_KEEP if with else D.GEAR_DMG), p.stats.get_stat(&"dmg_mul"))


func _firm() -> void:
	for with: bool in [false, true]:
		fresh(["firm"] if with else [])
		geared(5)
		var lost := struck(10.0)
		check("firm", "gear after a hit%s" % ("" if with else ", without the card"), 5.0 if with else 4.0, float(gear()))
		geared(4)
		check("firm", "what a blow does at full speed%s, x" % ("" if with else ", without the card"), 1.0 - D.TR_FIRM if with else 1.0, lost / struck(10.0))


func _six() -> void:
	fresh(["six"])
	var move0 := p.stats.get_stat(&"move")
	await walk(D.GEAR_UP * float(D.GEAR_TOP + D.TR_SIX) + 0.2)
	check("six", "top gear", float(D.GEAR_TOP + D.TR_SIX), float(gear()))
	check("six", "moving, x", 1.0 + D.GEAR_MOVE * float(D.GEAR_TOP + D.TR_SIX), p.stats.get_stat(&"move") / move0)
	post(HOME + Vector2(80.0, 0.0))
	geared(D.GEAR_TOP + D.TR_SIX)
	hits.clear()
	await swing(0)
	check("six", "first basic, x attack", D.MULT[0] * (1.0 + D.GEAR_DMG * float(D.GEAR_TOP + D.TR_SIX)), dealt(&"driver_1"))


func _roll() -> void:
	var a := await _roll_far([])
	var b := await _roll_far(["roll"])
	check("roll", "how far it rolls, x", 1.3, b / a, 0.02)


func _slow() -> void:
	for with: bool in [false, true]:
		fresh(["slow"] if with else [])
		var e := post(HOME + Vector2(110.0, 0.0))
		await cast()
		while count(&"driver_car") == 0 and p.acting():
			await run(0.016)
		check("slow", "speed of the one run over%s, x" % ("" if with else ", without the card"), 1.0 - D.TR_SLOW if with else 1.0, e.speed_mul())
		if with:
			await run(D.TR_SLOW_T - 0.15)
			check("slow", "shortly before its end", 1.0 - D.TR_SLOW, e.speed_mul())
			await run(0.3)
			check("slow", "shortly after it", 1.0, e.speed_mul())
	fresh(["slow"])
	var boss := post(HOME + Vector2(110.0, 0.0))
	boss.is_boss = true
	await cast()
	while count(&"driver_car") == 0 and p.acting():
		await run(0.016)
	check("slow", "speed of a boss run over, x", 1.0 - D.TR_SLOW_BOSS, boss.speed_mul())
	fresh(["slow"])
	var f := post(HOME + Vector2(80.0, 0.0))
	await swing(0)
	check("slow", "a basic slows nobody", 1.0, f.speed_mul())


func _wide() -> void:
	for with: bool in [false, true]:
		for g: int in [4, 5]:
			fresh(["wide"] if with else [])
			geared(g)
			var on := with and g == 5
			check("wide", "reach in gear %d%s, x" % [g, "" if with else " without the card"], 1.15 if on else 1.0,
				float(p.job.call(&"_reach", 0)) / D.REACH[0])
			var e := post(HOME + Vector2(D.REACH[0] * 1.08 + 34.0, 0.0))
			e.position.x = HOME.x + D.REACH[0] * 1.10 + e.radius
			pins[e] = e.position
			p.cancel_action()
			p.job.call(&"_across_hit", p)
			await run(0.05)
			check("wide", "a body just out of reach is struck, gear %d%s" % [g, "" if with else " without the card"], 1.0 if on else 0.0, float(count(&"driver_1")))


func _refund() -> void:
	for with: bool in [false, true]:
		for n: int in [D.TR_EVERY - 1, D.TR_EVERY]:
			fresh(["refund"] if with else [])
			for i in n:
				post(HOME + Vector2(70.0 + 80.0 * float(i), 0.0))
			await cast()
			var t0 := G.t
			var left0 := p.cd_skill.left()
			await finish()
			check("refund", "%d run over%s: seconds taken off" % [n, "" if with else ", without the card"], D.TR_REFUND if with and n == D.TR_EVERY else 0.0,
				left0 - (G.t - t0) - p.cd_skill.left(), 0.03)
			if with and n < D.TR_EVERY:
				# the count goes on in the next drive
				p.position = HOME
				p.cd_skill.reset()
				await cast()
				t0 = G.t
				left0 = p.cd_skill.left()
				await finish()
				check("refund", "as many more in the next drive: seconds taken off", D.TR_REFUND, left0 - (G.t - t0) - p.cd_skill.left(), 0.03)


# --- handed down -------------------------------------------------------------------------------------------------------------

func _host() -> Object:
	return p.vars.get(&"driver_legacy", null)


func _leg_gear() -> void:
	fresh(["legacy:driver:gear"], false, StringName(host))
	var h := _host()
	var move0 := p.stats.get_stat(&"move")
	await walk(1.3)
	check("leg_gear", "after 1.3 s on the move", 2.0, float(h.get(&"_gear")))
	await walk(2.4)
	check("leg_gear", "the top one", 3.0, float(h.get(&"_gear")))
	check("leg_gear", "moving, x", 1.09, p.stats.get_stat(&"move") / move0)
	check("leg_gear", "damage, x", 1.15, p.stats.get_stat(&"dmg_mul"))
	struck(10.0)
	check("leg_gear", "after a hit", 2.0, float(h.get(&"_gear")))
	await run(3.0)
	check("leg_gear", "after standing", 0.0, float(h.get(&"_gear")))
	check("leg_gear", "damage, x", 1.0, p.stats.get_stat(&"dmg_mul"))
	h.call(&"_shift", p, 3, true)
	var kept := p.pack_keeps()
	fresh(["legacy:driver:gear"], false, StringName(host))
	p.unpack_keeps(kept)
	check("leg_gear", "a run taken up again", 3.0, float(_host().get(&"_gear")))


func _leg_roll() -> void:
	fresh(["legacy:driver:tyre"], false, StringName(host))
	hold_hero = true
	for i in 2:
		post(HOME + Vector2(75.0 + 90.0 * float(i), 0.0))
	var swings := [0]
	p.on(&"basic_swing", func(_id: int, _tag: StringName) -> void: swings[0] += 1, &"kit2")
	auto()
	while int(swings[0]) < 4:
		await run(0.016)
	await run(0.12)
	check("leg_roll", "tyres after four basics", 0.0, float(count(&"driver_leg_roll")))
	while int(swings[0]) < 5:
		await run(0.016)
	p.job.combo_len = 0
	await run(1.2)
	check("leg_roll", "the fifth: both bodies on its way, once", 2.0, float(count(&"driver_leg_roll")))
	check("leg_roll", "x attack", 0.9, dealt(&"driver_leg_roll"))


func _leg_car() -> void:
	fresh(["legacy:driver:car"], false, StringName(host))
	for i in 3:
		post(HOME + Vector2(90.0 + 90.0 * float(i), 0.0))
	await cast(&"sub")
	check("leg_car", "cooldown", 13.0, p.cd_sub.left() + 0.03, 0.02)
	await finish()
	check("leg_car", "x attack", D.LEG_SK_MULT, dealt(&"driver_sub_car"))
	check("leg_car", "bodies on the way, once each", 3.0, float(count(&"driver_sub_car")))
	check("leg_car", "no gears without that card: damage, x", 1.0, p.stats.get_stat(&"dmg_mul"))
	fresh(["legacy:driver:gear", "legacy:driver:car"], false, StringName(host))
	post(HOME + Vector2(90.0, 0.0))
	await cast(&"sub")
	await finish()
	check("leg_car", "with the gears too: out of the car in gear", 3.0, float(_host().get(&"_gear")))
	# nobody there: the press costs nothing
	fresh(["legacy:driver:car"], false, StringName(host))
	await cast(&"sub")
	check("leg_car", "nobody near: cooldown", 0.0, p.cd_sub.left())


## The numbers in the texts are the ones in the rules.
func _numbers() -> void:
	var j := JobDB.create(&"driver")
	var all := " ".join(j.card_lines()) + " " + " ".join(j.awaken_lines())
	yes("texts2", "skill on the card: %d%%" % roundi(D.SK_MULT * 100.0), ("%d%%" % roundi(D.SK_MULT * 100.0)) in j.card_lines()[2])
	yes("texts2", "racer: %d%% each way" % roundi(D.SK2_MULT * 100.0), ("%d%%" % roundi(D.SK2_MULT * 100.0)) in all)
	for l: Dictionary in j.legacies():
		var t := String(l.desc) + String(l.detail)
		match String(l.id):
			"gear":
				yes("texts2", "legacy gear", "3단" in t and "+3%" in t and "+5%" in t and "0.6초" in t and D.LEG_TOP == 3)
			"tyre":
				yes("texts2", "legacy tyre", ("%d%%" % roundi(D.LEG_ROLL_MULT * 100.0)) in t and "5번" in t)
			"car":
				yes("texts2", "legacy car", ("%d%%" % roundi(D.LEG_SK_MULT * 100.0)) in t and ("%d초" % roundi(D.LEG_SK_CD)) in t)


# --- its own moments for --kit-strips -----------------------------------------------------------------------------------------

func begin_strip(what: String) -> void:
	match what:
		"run4", "run5":
			geared(5)
			Pad.set_touch_stick(Vector2.RIGHT, true)
		"skillup":
			Pad.set_touch_stick(Vector2(0.45, -0.9), true)
			Pad.press(&"skill")
		"combo":
			auto()
		"legtyre":                       # the fifth basic of another main job, without the four before it
			fresh(["legacy:driver:tyre"], false, StringName(host))
			for i in 3:
				dummy(HOME + Vector2(110.0 + 70.0 * float(i), 10.0 * float(i)))
			_host().call(&"_leg_roll", p)
		"wait":
			geared(5)
