extends "res://src/test/job_kit.gd"
## 야구선수: every number of his texts, by real swings at real bodies and real shots.
## Strips: back (a stone comes and goes home), swat (nobody near: he swings at the stone by himself), shell,
## ball (one jump), crash (a body flies into two others).


const B := preload("res://src/jobs/batter.gd")


func job_id() -> StringName:
	return &"batter"


func rows() -> Array:
	return [
		["base", _base], ["ball", _ball], ["back", _back], ["swat", _swat], ["homer", _homer], ["fan", _fan], ["king", _king],
		["bounce", _t_bounce], ["stun", _t_stun], ["far", _t_far], ["tback", _t_back], ["guard", _t_guard], ["tip", _t_tip],
		["crash", _t_crash], ["streak", _t_streak],
		["l_back", _l_back], ["l_ball", _l_ball], ["l_homer", _l_homer], ["clean", _clean],
	]


## An enemy stone from `from` to the hero (a slinger's: 400 px a second).
func stone(from: Vector2, dmg: float = 20.0) -> Projectile:
	return w.shoot({"team": 1, "pos": from, "vel": (p.position - from).normalized() * 400.0, "radius": 9.0, "amount": dmg, "range": 700.0,
		"style": &"stone", "col": Pal.DANGER, "height": 40.0})


## A mortar's shell on him (its picture and its circle).
func shell(dmg: float = 20.0) -> Projectile:
	w.hazard_circle(p.position, 62.0, 1.15, dmg, {"heavy": true})
	return w.shoot({"team": 1, "pos": p.position + Vector2(0.0, -300.0), "radius": 9.0, "amount": 0.0,
		"lob": {"to": p.position, "dur": 1.15, "h": 250.0}})


# --- the job itself --------------------------------------------------------------------------------------------------

func _base() -> void:
	fresh()
	var e := post(HOME + Vector2(76.0, 0.0))
	hold_hero = true
	for i in 3:
		await swing(i)
	check("base", "swing 1", 0.8, dealt(&"batter_1"))
	check("base", "swing 2", 0.8, dealt(&"batter_2"))
	check("base", "swing 3", 1.2, dealt(&"batter_3"))
	check("base", "its ball", 0.9, dealt(&"batter_ball", true))
	yes("base", "all of it one body", e != null and hits.size() == 4)
	var one := 0
	for h in hits:
		one = int(h.sid) if h.tag == &"batter_3" else one
	for h in hits:
		if h.tag == &"batter_ball":
			yes("base", "the ball belongs to its swing", int(h.sid) == one and h.src == &"basic")


func _ball() -> void:
	for far: float in [370.0, 450.0]:
		fresh()
		p.position = Vector2(-220.0, 120.0)
		post(p.position + Vector2(far + 26.0 + 14.0, 0.0))
		await swing(2)
		await run(0.6)
		check("ball", "one body %d px away" % int(far), 0.9 if far < 400.0 else 0.0, dealt(&"batter_ball", true))
	fresh()
	hold_hero = true
	for x: float in [120.0, 200.0, 280.0]:
		post(HOME + Vector2(x, 0.0))
	await swing(2)
	await run(0.8)
	check("ball", "three in a row: it hits two", 2.0, float(count(&"batter_ball")))
	check("ball", "... for 90 % each", 1.8, dealt(&"batter_ball", true))
	fresh()
	hold_hero = true
	post(HOME + Vector2(120.0, 0.0))
	post(HOME + Vector2(120.0, -270.0))
	await swing(2)
	await run(0.8)
	check("ball", "the next one is too far to jump to", 1.0, float(count(&"batter_ball")))


func _back() -> void:
	for behind: bool in [false, true]:
		fresh()
		hold_hero = true
		post(HOME + Vector2(270.0, 0.0))
		stone(HOME + Vector2(-150.0 if behind else 150.0, 0.0))
		await swing(0)
		await run(0.5)
		check("back", "a stone %s him" % ("behind" if behind else "in front of"), 0.0 if behind else B.BACK_MULT, dealt(&"batter_back", true))
		yes("back", "... and he is %s" % ("hurt" if behind else "not hurt"), (p.hp < p.max_hp) == behind)
	fresh()
	hold_hero = true
	post(HOME + Vector2(270.0, 0.0))
	for i in 3:
		stone(HOME + Vector2(150.0, 0.0).rotated((float(i) - 1.0) * 0.6))
	await swing(0)
	await run(0.5)
	check("back", "three stones in one swing", 3.0 * B.BACK_MULT, dealt(&"batter_back", true))
	for h in hits:
		if h.tag == &"batter_back":
			yes("back", "it is a proc", h.src == &"proc")
	fresh()
	hold_hero = true
	stone(HOME + Vector2(150.0, 0.0))
	await swing(0)
	await run(0.5)
	yes("back", "nobody there: the stone is simply gone", p.hp == p.max_hp and w.projectiles.is_empty())


func _swat() -> void:
	for deg: float in [0.0, 70.0, 180.0, 250.0]:
		fresh()
		hold_hero = true
		var e := post(HOME + Vector2(270.0, 0.0).rotated(deg_to_rad(deg)))
		auto()
		stone(e.position)
		await run(1.3)
		check("swat", "a stone from %d degrees, nobody near" % int(deg), B.BACK_MULT, dealt(&"batter_back", true))
		yes("swat", "... he is not hurt", p.hp == p.max_hp)
	fresh()
	hold_hero = true
	auto()
	stone(HOME + Vector2(300.0, -120.0))
	w.projectiles[0].vel = Vector2(-400.0, 0.0)
	await run(1.2)
	check("swat", "a stone that would miss him by far: no swing", 0.0, float(p.combo_step) + float(count(&"batter_back")))
	fresh()
	hold_hero = true
	post(HOME + Vector2(0.0, -250.0))
	auto()
	shell()
	await run(1.6)
	check("swat", "a falling shell", B.BACK_MULT, dealt(&"batter_back", true))
	# one that is about to burst is left alone: its blast would hurt him all the same
	for late: bool in [false, true]:
		fresh()
		hold_hero = true
		post(HOME + Vector2(270.0, 0.0))
		shell()
		await run(1.15 - 0.46 * 0.36 - (0.06 if late else 0.24))
		await swing(0)
		await run(0.5)
		check("swat", "a shell %s before it lands" % ("0.06 s" if late else "0.24 s"), 0.0 if late else B.BACK_MULT, dealt(&"batter_back", true))


func _homer() -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(110.0, 0.0))
	await cast()
	await run(0.2)
	var full := 40.0 * (1.0 - p.stats.get_stat(&"def"))
	check("homer", "a blow while he winds up", full * 0.6, struck())
	await finish()
	check("homer", "a blow afterwards", full, struck())
	check("homer", "the swing", 4.0, dealt(&"batter_hr", true))
	for what: String in ["ordinary", "elite", "champion", "boss"]:
		fresh()
		p.position = Vector2(-200.0, 120.0)
		var e := dummy(p.position + Vector2(90.0, 0.0), &"grunt", 0.0)
		e.is_elite = what == "elite"
		e.is_champ = what == "champion"
		e.is_boss = what == "boss"
		await cast()
		var x0 := e.position.x
		var off := 0.0
		for i in 80:
			await run(0.016)
			off = maxf(off, e.stun_t)
		check("homer", "%s: px it flies" % what, {"ordinary": 260.0, "elite": 87.0, "champion": 87.0, "boss": 0.0}[what], e.position.x - x0, 0.12)
		check("homer", "%s: seconds off its feet" % what, {"ordinary": 0.7, "elite": 0.233, "champion": 0.233, "boss": 0.0}[what], off, 0.08)
	fresh()
	p.position = Vector2(-200.0, 120.0)
	dummy(p.position + Vector2(100.0, 0.0), &"grunt", 0.0)
	var far := post(p.position + Vector2(240.0, 6.0))
	var off := post(p.position + Vector2(240.0, 170.0))
	await cast()
	await run(1.3)
	check("homer", "it flies into another, once", B.FLY_MULT, dealt(&"batter_crash", true))
	yes("homer", "... only into the one on its way", hits.any(func(h: Dictionary) -> bool: return h.tag == &"batter_crash" and h.e == far)
		and not hits.any(func(h: Dictionary) -> bool: return h.e == off))
	fresh()
	p.position = Vector2(-200.0, 120.0)
	dummy(p.position + Vector2(100.0, 0.0), &"grunt", 0.0).hp = 1.0
	post(p.position + Vector2(240.0, 6.0))
	await cast()
	await run(1.3)
	check("homer", "one that died of it still hits the next", B.FLY_MULT, dealt(&"batter_crash", true))


func _fan() -> void:
	for awake: bool in [false, true]:
		fresh([], awake)
		hold_hero = true
		for a: float in [-34.0, -17.0, 0.0, 17.0, 34.0]:
			post(HOME + Vector2(280.0, 0.0).rotated(deg_to_rad(a)))
		p.aim = Vector2.RIGHT
		p.start_action(p.job.skill(p))
		await finish()
		await run(0.5)
		check("fan", "balls that hit (%s)" % ("awakened" if awake else "not yet"), 10.0 if awake else 0.0, float(count(&"batter_ball")))      # each of the five jumps once
		check("fan", "... 80 % each", 8.0 if awake else 0.0, dealt(&"batter_ball", true))


## The bigger bat: 20 % further, 15 % harder, and the home run is there again after 7 s instead of 9.
func _king() -> void:
	for awake: bool in [false, true]:
		var name_ := "awakened" if awake else "not yet"
		fresh([], awake)
		hold_hero = true
		post(HOME + Vector2(76.0, 0.0))
		await swing(0)
		check("king", "a swing (%s)" % name_, 0.92 if awake else 0.8, dealt(&"batter_1"))
		fresh([], awake)
		hold_hero = true
		post(HOME + Vector2(130.0, 0.0))
		await swing(0)
		check("king", "a body 130 px away (%s)" % name_, 1.0 if awake else 0.0, float(count(&"batter_1")))
		fresh([], awake)
		hold_hero = true
		post(HOME + Vector2(110.0, 0.0))
		await cast()
		var cd := p.cd_skill.left()
		await finish()
		check("king", "the home run (%s)" % name_, 4.6 if awake else 4.0, dealt(&"batter_hr", true))
		check("king", "its cooldown (%s)" % name_, 7.0 if awake else 9.0, cd, 0.06)


# --- his own augments: with it, without it ------------------------------------------------------------------------------

func _t_bounce() -> void:
	for on: bool in [false, true]:
		fresh(["bounce"] if on else [])
		hold_hero = true
		for x: float in [110.0, 180.0, 250.0, 320.0]:
			post(HOME + Vector2(x, 0.0) - Vector2(60.0, 0.0))
		await swing(2)
		await run(1.0)
		check("bounce", "bodies one ball hits (%s)" % ("with" if on else "without"), 3.0 if on else 2.0, float(count(&"batter_ball")))


func _t_stun() -> void:
	for on: bool in [false, true]:
		fresh(["stun"] if on else [])
		hold_hero = true
		var e := dummy(HOME + Vector2(170.0, 0.0), &"grunt", 0.0)
		await swing(2)
		check("stun", "stun of the ball (%s)" % ("with" if on else "without"), 0.4 if on else 0.0, float(hits[0].stun) if not hits.is_empty() else -1.0)
		yes("stun", "the body is alive", is_instance_valid(e))


func _t_far() -> void:
	fresh(["far"])
	p.position = Vector2(-280.0, 120.0)
	post(p.position + Vector2(380.0 * 1.4 + 20.0, 0.0))
	await swing(2)
	await run(0.8)
	check("far", "530 px away", 0.9 * 1.25, dealt(&"batter_ball", true))


func _t_back() -> void:
	fresh(["harder"])
	hold_hero = true
	post(HOME + Vector2(270.0, 0.0))
	stone(HOME + Vector2(150.0, 0.0))
	await swing(0)
	await run(0.5)
	check("back+", "a stone sent back", B.TR_BACK, dealt(&"batter_back", true))
	await finish()
	hits.clear()
	await swing(2)
	await run(0.8)
	check("back+", "the ball he hits himself", B.BALL_MULT * (1.0 + B.TR_BACK_BALL), dealt(&"batter_ball"))


func _t_guard() -> void:
	fresh(["guard"])
	hold_hero = true
	post(HOME + Vector2(110.0, 0.0))
	await cast()
	await run(0.2)
	check("guard", "a blow while he winds up", 40.0 * (1.0 - p.stats.get_stat(&"def")) * (1.0 - B.TR_GUARD), struck())
	await finish()
	check("guard", "a blow afterwards", 40.0 * (1.0 - p.stats.get_stat(&"def")), struck())
	check("guard", "the swing", B.HR_MULT * (1.0 + B.TR_GUARD_UP), dealt(&"batter_hr", true))


func _t_tip() -> void:
	for near: bool in [false, true]:
		fresh(["tip"])
		hold_hero = true
		post(HOME + Vector2(40.0 if near else 90.0, 0.0))
		await swing(0)
		check("tip", "%s" % ("close to him" if near else "at the end of the bat"), 0.8 * (1.0 if near else 1.15), dealt(&"batter_1"))
	fresh(["tip"])
	hold_hero = true
	post(HOME + Vector2(130.0, 0.0))
	await cast()
	await finish()
	check("tip", "the home run too", 4.0 * 1.15, dealt(&"batter_hr"))


func _t_crash() -> void:
	fresh(["crash"])
	p.position = Vector2(-200.0, 120.0)
	dummy(p.position + Vector2(100.0, 0.0), &"grunt", 0.0)
	post(p.position + Vector2(240.0, 6.0))
	await cast()
	await run(1.3)
	check("crash", "a flying body", B.FLY_MULT * (1.0 + B.TR_CRASH), dealt(&"batter_crash", true))


func _t_streak() -> void:
	for miss: bool in [false, true]:
		fresh(["streak"])
		hold_hero = true
		var e := post(HOME + Vector2(76.0, 0.0))
		var was := p.stats.get_stat(&"aspd")
		await swing(0)
		if miss:
			pins[e] = HOME + Vector2(300.0, 0.0)
			await run(0.05)
		await swing(1)
		pins[e] = HOME + Vector2(76.0, 0.0)
		await run(0.05)
		await swing(2)
		check("streak", "attack speed after three %s" % ("with a miss" if miss else "hits"), 1.0 if miss else 1.1, p.stats.get_stat(&"aspd") / was)
		if not miss:
			await run(3.1)
			check("streak", "... three seconds later", 1.0, p.stats.get_stat(&"aspd") / was)


# --- handed down ----------------------------------------------------------------------------------------------------------

func _l_back() -> void:
	for main: StringName in [&"chain", &"knight", &"archer", &"mage", &"ninja", &"pirate"]:
		fresh(["legacy:batter:back"], false, main)
		hold_hero = true
		post(HOME + Vector2(70.0, 0.0))
		auto()
		for i in 20:
			stone(HOME + Vector2(0.0, 220.0 if i % 2 == 0 else -220.0), 1.0)
			await run(0.23)
		var n := count(&"batter_back")
		yes("l_back", "the %s sends %d of 20 stones back" % [main, n], n >= 4)
		check("l_back", "... damage of each", B.LEG_BACK_MULT * float(n), dealt(&"batter_back", true))


func _l_ball() -> void:
	fresh(["legacy:batter:ball"], false, &"knight")
	hold_hero = true
	post(HOME + Vector2(76.0, 0.0))
	for i in 8:
		await swing(i % 3)
	await run(0.3)
	check("l_ball", "balls in eight basics", 2.0, float(count(&"batter_ball")))
	check("l_ball", "... 80 % each", 1.6, dealt(&"batter_ball", true))


func _l_homer() -> void:
	fresh(["legacy:batter:homer"], false, &"knight")
	p.position = Vector2(-200.0, 120.0)
	dummy(p.position + Vector2(100.0, 0.0), &"grunt", 0.0)
	post(p.position + Vector2(240.0, 6.0))
	await cast(&"sub")
	await run(1.3)
	check("l_homer", "the swing", B.LEG_HR_MULT, dealt(&"batter_sub_homer", true))
	check("l_homer", "a flying body", B.FLY_MULT, dealt(&"batter_crash", true))
	yes("l_homer", "cooldown of about 12 s", p.cd_sub.left() > 9.5 and p.cd_sub.left() < 11.5)


## Nothing of a stage is left for the next one.
func _clean() -> void:
	fresh()
	dummy(HOME + Vector2(100.0, 0.0), &"grunt", 0.0)
	await cast()
	await run(0.5)
	p.emit1(&"stage_start", 6)
	yes("clean", "a new stage: no body is counted as flying", (p.job.get("_fly") as Array).is_empty())
	await finish()


# --- strips -----------------------------------------------------------------------------------------------------------------

func begin_strip(what: String) -> void:
	match what:
		"back":
			stone(HOME + Vector2(165.0, 0.0))
			p.start_action(p.job.basic(p, 0))
		"swat", "shell":
			for e: Enemy in w.enemies:
				e.position += Vector2(60.0, -210.0) if e.position.x > HOME.x else Vector2(-60.0, 200.0)
			auto()
			if what == "shell":
				shell()
			else:
				stone(HOME + Vector2(250.0, -60.0))
		"ball":
			for e: Enemy in w.enemies:
				e.position.x += 45.0
			p.start_action(p.job.basic(p, 2))
		"crash":
			for e: Enemy in w.enemies:
				e.stun_t = 0.0
			Pad.press(&"skill")
