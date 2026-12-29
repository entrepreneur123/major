extends "res://src/test/job_kit.gd"
## Dev tool: proves the numbers of 목수 (src/jobs/carp.gd) against his texts: the nail of the third basic, the launcher
## (how long, how fast, how hard), the trait that mends it, every card with it and without it, the awakened numbers,
## what a round's end and a resumed run do to it, and the three legacies on another main job. Run with
## --tool=carp_check --job=carp  (the rest as in job_kit.gd).

const C := preload("res://src/jobs/carp.gd")
const NAIL := C.GUN_MULT
const AT := Vector2(74.0, 0.0)


func job_id() -> StringName:
	return &"carp"


func rows() -> Array:
	return [["base", _base], ["gun", _gun], ["mend", _mend], ["one", _one], ["stay", _stay], ["pierce", _pierce], ["burst", _burst], ["near", _near],
		["stun", _stun], ["guard", _guard], ["refund", _refund], ["big", _big], ["woken", _woken], ["round", _round], ["wall", _wall],
		["leg_nail", _leg_nail], ["leg_fan", _leg_fan], ["leg_gun", _leg_gun]]


func begin_strip(what: String) -> void:
	match what:
		"nails", "a-nails":                          # the launcher at work, seen alone: they stand in a row
			fresh(["pierce", "big"], what == "a-nails")
			for i in 4:
				post(HOME + Vector2(150.0 + 34.0 * float(i % 2), -70.0 + 46.0 * float(i)))
			_ready_gun(Vector2(-60.0, 0.0))
		"mending":                                   # he fights beside it
			fresh()
			post(HOME + AT)
			_ready_gun(Vector2(-64.0, -6.0))
			auto()
		"end":                                       # its last second, and it falls apart
			fresh()
			_ready_gun(Vector2(60.0, 0.0)).left = 0.9
		"bang":
			fresh(["burst"])
			for i in 3:
				post(HOME + Vector2(60.0, 0.0) + Vector2(70.0, 0.0).rotated(TAU * float(i) / 3.0))
			_ready_gun(Vector2(60.0, 0.0)).left = 0.5
		"sub":                                       # the legacy on the other job
			fresh(["legacy:carp:gun"], false, StringName(host))
			post(HOME + Vector2(190.0, 20.0))
			await cast(&"sub")
		"fan":
			fresh(["legacy:carp:fan"], false, StringName(host))
			for i in 3:
				post(HOME + Vector2(150.0, -60.0 + 60.0 * float(i)))
			for i in 5:
				p.begin_swing(&"x")
		"pinned":
			fresh(["legacy:carp:nail"], false, StringName(host))
			post(HOME + AT)
			auto()


# --- the stage --------------------------------------------------------------------------------------------------------------

## A launcher that already stands, `at` from him.
func _ready_gun(at: Vector2 = Vector2(-60.0, 0.0)) -> Node2D:
	var j: Object = p.job if p.job.id == &"carp" else p.vars[&"carp_legacy"]
	var g: Node2D = j.call(&"_place", p, HOME + at, 1.0)
	g.call(&"skip_building")
	return g


func _guns() -> int:
	return int(p.job.guns())


## The stun the third basic leaves in one of them.
func _nailed(kind: String, step: int = 2) -> float:
	var e := post(HOME + AT)
	e.is_elite = kind == "elite"
	e.is_champ = kind == "champ"
	e.is_boss = kind == "boss"
	e.stun_t = 0.0
	p.cancel_action()
	p.start_action(p.job.basic(p, step))
	while hits.is_empty() and p.acting():
		await run(0.004)
	var got := e.stun_t
	await finish()
	return got


# --- the job ----------------------------------------------------------------------------------------------------------------

func _base() -> void:
	for i in 3:
		fresh()
		post(HOME + AT)
		await swing(i)
		check("base", "basic %d" % (i + 1), C.MULT[i], dealt(StringName("carp_%d" % (i + 1))), 0.02)
		yes("base", "basic %d hits once" % (i + 1), hits.size() == 1)
	for row: Array in [["plain", 0.4], ["elite", 0.15], ["champ", 0.0], ["boss", 0.0]]:
		fresh()
		check("base", "the nail holds: %s" % row[0], float(row[1]), await _nailed(row[0]), 0.02)
	for i in 2:
		fresh()
		check("base", "basic %d drives no nail" % (i + 1), 0.0, await _nailed("plain", i), 0.02)


func _gun() -> void:
	fresh()
	var e := post(HOME + Vector2(200.0, 0.0))
	var t0 := G.t
	await cast()
	await run(0.3)
	yes("gun", "not yet after 0.3 s", _guns() == 1 and not p.job.gun(0).stands())
	await run(0.24)
	yes("gun", "it stands after about 0.5 s", _guns() == 1 and p.job.gun(0).stands())
	var g: Node2D = p.job.gun(0)
	yes("gun", "on the other side of him (%d px)" % int(g.position.x - HOME.x), g.position.x < HOME.x - 40.0)
	hits.clear()
	var t1 := G.t
	await run(4.0)
	check("gun", "a nail every 0.5 s", 8.0, float(count(&"carp_nail")), 1.01)
	check("gun", "each", NAIL, dealt(&"carp_nail"), 0.01)
	yes("gun", "as the skill's blows", not hits.is_empty() and hits[0].src == &"skill")
	while _guns() > 0 and G.t < t0 + 20.0:
		await run(0.03)
	check("gun", "it stands 9 s", 9.0, G.t - t0 - 0.5, 0.12)
	yes("gun", "it never counted more than it could (%.1f s)" % (G.t - t1), count(&"carp_nail") <= 19)
	fresh()
	e = post(HOME + Vector2(200.0, 0.0))
	_ready_gun(Vector2(-200.0, 0.0))
	await run(1.0)
	check("gun", "nobody within 380 px: it waits", 0.0, float(count(&"carp_nail")))
	pins[e] = HOME + Vector2(150.0, 0.0)
	await run(1.0)
	yes("gun", "one comes nearer: it shoots", count(&"carp_nail") > 0)
	check("gun", "the wait", 11.0, _full_cd(), 0.1)


func _full_cd() -> float:
	return p.job.skill_cd


func _mend() -> void:
	fresh()
	post(HOME + AT)
	var g := _ready_gun()
	var was: float = g.left
	var t := G.t
	await swing(0)
	check("mend", "a basic beside it", 0.6, g.left + (G.t - t) - was, 0.03)
	fresh()
	g = _ready_gun()
	was = g.left
	t = G.t
	await swing(0)
	check("mend", "a miss gives nothing", 0.0, g.left + (G.t - t) - was, 0.03)
	fresh()
	post(HOME + AT)
	g = _ready_gun(Vector2(-215.0, 0.0))
	was = g.left
	t = G.t
	await swing(0)
	check("mend", "too far away", 0.0, g.left + (G.t - t) - was, 0.03)
	fresh()
	g = _ready_gun()
	var sum := 0.0
	for i in 12:
		sum += float(g.mend(0.6, 5.0))
	check("mend", "5 s at the most", 5.0, sum, 0.001)
	# how fast it shoots while he works on it
	fresh()
	post(HOME + AT)
	g = _ready_gun()
	g.left = 60.0
	await run(3.0)
	var slow := count(&"carp_nail")
	hits.clear()
	t = G.t
	while G.t < t + 3.0:
		g.hurry_until = G.t + 0.5
		await run(0.05)
	check("mend", "30 % faster", 1.3, float(count(&"carp_nail")) / float(slow), 0.22)
	fresh()
	post(HOME + AT)
	g = _ready_gun()
	await swing(0)
	yes("mend", "for a second after the blow", g.hurry_until > G.t + 0.3 and g.hurry_until < G.t + 1.01)


func _one() -> void:
	fresh()
	post(HOME + Vector2(150.0, 0.0))
	var a := _ready_gun(Vector2(-60.0, 40.0))
	await cast()
	await run(0.7)
	check("one", "one at a time", 1.0, float(_guns()))
	yes("one", "the old one fell apart", not is_instance_valid(a) or not a.alive())
	fresh([], true)
	post(HOME + Vector2(150.0, 0.0))
	_ready_gun(Vector2(-60.0, 40.0))
	await cast()
	await run(0.7)
	check("one", "awakened: two", 2.0, float(_guns()))
	p.cd_skill.reset()
	await finish()
	await cast()
	await run(0.7)
	check("one", "never three", 2.0, float(_guns()))


# --- his cards ---------------------------------------------------------------------------------------------------------------

func _stay() -> void:
	for on: bool in [false, true]:
		fresh(["stay"] if on else [])
		check("stay", "it stands, %s" % ("with it" if on else "without"), 13.0 if on else 9.0, _ready_gun().left, 0.01)


func _pierce() -> void:
	for on: bool in [false, true]:
		fresh(["pierce"] if on else [])
		var first := post(HOME + Vector2(60.0, 0.0))
		var next := post(HOME + Vector2(130.0, 0.0))
		var last := post(HOME + Vector2(200.0, 0.0))
		var g := _ready_gun(Vector2(-40.0, 0.0))
		while int(g.shots) < 1:
			await run(0.02)
		await run(0.4)
		var got: Array[int] = [0, 0, 0]
		for h in hits:
			var i := [first, next, last].find(h.e)
			got[i] += 1
		var tag := "with it" if on else "without"
		yes("pierce", "the first, %s" % tag, got[0] >= 1)
		yes("pierce", "the one behind him, %s" % tag, (got[1] >= 1) == on)
		yes("pierce", "never the third, %s" % tag, got[2] == 0)


func _burst() -> void:
	for on: bool in [false, true]:
		fresh(["burst"] if on else [])
		var g := _ready_gun(Vector2(60.0, 0.0))
		var near := post(HOME + Vector2(60.0 + 100.0, 0.0))
		post(HOME + Vector2(60.0 + 175.0, 0.0))
		g.left = 0.1
		await run(0.3)
		var tag := "with it" if on else "without"
		check("burst", "to the one 100 px away, %s" % tag, C.TR_BURST if on else 0.0, dealt(&"carp_burst", true), 0.02)
		yes("burst", "only to him, %s" % tag, count(&"carp_burst") == (1 if on else 0) and is_instance_valid(near))
	fresh(["burst"])
	post(HOME + Vector2(60.0, 0.0))
	_ready_gun(Vector2(60.0, 0.0)).fold_up()
	await run(0.3)
	check("burst", "taken down before its time", 0.0, float(count(&"carp_burst")))


func _near() -> void:
	for on: bool in [false, true]:
		fresh(["near"] if on else [])
		var plain := struck()
		_ready_gun(Vector2(-150.0, 0.0))
		check("near", "150 px from it, %s" % ("with it" if on else "without"), 1.0 - C.TR_NEAR if on else 1.0, struck() / plain, 0.03)
	fresh(["near"])
	var plain2 := struck()
	_ready_gun(Vector2(-175.0, 0.0))
	check("near", "175 px from it", 1.0, struck() / plain2, 0.03)


func _stun() -> void:
	for row: Array in [["plain", 0.7], ["elite", 0.3], ["champ", 0.0], ["boss", 0.0]]:
		fresh(["stun"])
		check("stun", String(row[0]), float(row[1]), await _nailed(row[0]), 0.02)


func _guard() -> void:
	for on: bool in [false, true]:
		fresh(["guard"] if on else [])
		var plain := struck()
		var tag := "with it" if on else "without"
		await cast()
		await run(0.1)
		check("guard", "while he builds, %s" % tag, 0.5 if on else 1.0, struck() / plain, 0.03)
		await run(1.6)
		check("guard", "1.2 s after it, %s" % tag, 0.5 if on else 1.0, struck() / plain, 0.03)
		await run(0.6)
		check("guard", "2 s after it, %s" % tag, 1.0, struck() / plain, 0.03)


func _refund() -> void:
	for on: bool in [false, true]:
		fresh(["refund"] if on else [])
		p.cd_skill.start(10.0)
		var t := G.t
		var e := post(HOME + Vector2(60.0, 0.0))
		e.hp = 0.5
		_ready_gun()
		await run(0.6)
		check("refund", "one of them felled, %s" % ("with it" if on else "without"), C.TR_REFUND if on else 0.0, 10.0 - (G.t - t) - p.cd_skill.left(), 0.06)
	fresh(["refund"])
	p.cd_skill.start(10.0)
	var t2 := G.t
	post(HOME + AT).hp = 0.5
	await swing(0)
	check("refund", "felled by himself", 0.0, 10.0 - (G.t - t2) - p.cd_skill.left(), 0.06)


func _big() -> void:
	for on: bool in [false, true]:
		fresh(["big"] if on else [])
		post(HOME + Vector2(150.0, 0.0))
		var g := _ready_gun()
		while int(g.shots) < 10:
			await run(0.03)
		await run(0.3)
		var tag := "with it" if on else "without"
		check("big", "two of ten, %s" % tag, 2.0 if on else 0.0, float(count(&"carp_big")))
		check("big", "the others, %s" % tag, 8.0 if on else 10.0, float(count(&"carp_nail")))
		check("big", "100 %%, %s" % tag, 1.0 if on else 0.0, dealt(&"carp_big"), 0.02)


# --- awakened ------------------------------------------------------------------------------------------------------------------

func _woken() -> void:
	for on: bool in [false, true]:
		fresh([], on)
		post(HOME + Vector2(60.0, 0.0))
		post(HOME + Vector2(-68.0, 60.0))
		await cast()
		await run(0.6)
		var tag := "awakened" if on else "before"
		check("woken", "160 %% to those around, %s" % tag, 1.6 if on else 0.0, dealt(&"carp_wake"), 0.02)
		yes("woken", "once each, %s" % tag, count(&"carp_wake") <= 2 and (count(&"carp_wake") > 0) == on)
	for on: bool in [false, true]:
		fresh([], on)
		post(HOME + Vector2(118.0, 0.0))
		p.start_action(p.job.basic(p, 0))
		var from := p.position.x
		await finish()
		yes("woken", "he reaches further (%s, %d px walked)" % ["awakened" if on else "before", int(p.position.x - from)], hits.size() == 1)


# --- the round ends, the run is left and taken up again -----------------------------------------------------------------------

func _round() -> void:
	fresh([], true)
	_ready_gun(Vector2(-60.0, 0.0))
	_ready_gun(Vector2(60.0, 0.0)).left = 4.0
	var kept := p.pack_keeps()
	fresh([], true)
	p.unpack_keeps(kept)
	check("round", "both stand again", 2.0, float(_guns()))
	var at := [p.job.gun(0).position.x - HOME.x, p.job.gun(1).position.x - HOME.x]
	yes("round", "where they stood (%d, %d)" % at, absf(at[0] + 60.0) < 1.0 and absf(at[1] - 60.0) < 1.0)
	check("round", "with the time they had", 4.0, p.job.gun(1).left, 0.02)
	p.emit1(&"stage_clear", 5)
	await run(0.1)
	check("round", "a won round takes them down", 0.0, float(_guns()))
	fresh()
	_ready_gun()
	w.clear_all()
	await run(0.1)
	check("round", "a cleared floor", 0.0, float(_guns()))
	fresh()
	kept = p.pack_keeps()
	fresh()
	p.unpack_keeps(kept)
	check("round", "none stood: none comes back", 0.0, float(_guns()))


func _wall() -> void:
	for x: float in [Cfg.ARENA.position.x + 20.0, Cfg.ARENA.end.x - 20.0]:
		fresh()
		p.position = Vector2(x, HOME.y)
		p.facing = -1 if x < 0.0 else 1
		post(Vector2(x - signf(x) * 150.0, HOME.y))
		await cast()
		await run(0.6)
		var g: Node2D = p.job.gun(0)
		yes("wall", "it stands inside (%d)" % int(g.position.x), Cfg.ARENA.has_point(g.position) and absf(g.position.x - p.position.x) > 40.0)


# --- on another job --------------------------------------------------------------------------------------------------------------

func _other(which: String) -> void:
	fresh(["legacy:carp:" + which], false, StringName(host))


func _leg_nail() -> void:
	_other("nail")
	var e := post(HOME + AT)
	for i in 8:
		e.stun_t = 0.0
		var sid := p.begin_swing(&"x")
		var h := Hit.make(&"basic", 0.2, &"light").with_origin(p.position)
		h.swing_id = sid
		w.hit_one(e, h)
		var want := 0.3 if (i + 1) % 4 == 0 else 0.0
		check("leg_nail", "swing %d" % (i + 1), want, e.stun_t, 0.01)
		await run(0.05)
	_other("nail")
	for row: Array in [["elite", 0.1], ["champ", 0.0], ["boss", 0.0]]:
		_other("nail")
		e = post(HOME + AT)
		e.is_elite = row[0] == "elite"
		e.is_champ = row[0] == "champ"
		e.is_boss = row[0] == "boss"
		e.stun_t = 0.0
		var sid := -1
		for i in 4:
			sid = p.begin_swing(&"x")
		p.begin_swing(&"x")                      # the next swing has begun, the shot of the marked one lands now
		var h := Hit.make(&"basic", 0.2, &"light").with_origin(p.position)
		h.swing_id = sid
		w.hit_one(e, h)
		check("leg_nail", "%s, landing late" % row[0], float(row[1]), e.stun_t, 0.01)


func _leg_fan() -> void:
	_other("fan")
	for i in 3:
		post(HOME + Vector2(150.0 if i == 1 else 175.0, 0.0).rotated((float(i) - 1.0) * 0.24))
	for i in 4:
		p.begin_swing(&"x")
	await run(0.4)
	check("leg_fan", "four swings: nothing", 0.0, float(count(&"carp_fan")))
	p.begin_swing(&"x")
	await run(0.4)
	check("leg_fan", "the fifth: three nails", 3.0, float(count(&"carp_fan")))
	check("leg_fan", "each", 3.0 * C.LEG_FAN, dealt(&"carp_fan", true), 0.02)


func _leg_gun() -> void:
	_other("gun")
	post(HOME + Vector2(200.0, 0.0))
	var j: Object = p.vars[&"carp_legacy"]
	var t := G.t
	await cast(&"sub")
	await run(0.6)
	check("leg_gun", "it stands", 1.0, float(j.guns()))
	check("leg_gun", "the wait", 14.0, p.cd_sub.left() + (G.t - t), 0.1)
	await run(1.5)
	check("leg_gun", "each", NAIL, dealt(&"carp_nail"), 0.01)
	while int(j.guns()) > 0 and G.t < t + 15.0:
		await run(0.03)
	check("leg_gun", "for its time", C.LEG_GUN_T, G.t - t - 0.5, 0.15)
	_other("gun")
	await cast(&"sub")
	await run(0.3)
	check("leg_gun", "nobody there: he does not build", 0.0, float(p.vars[&"carp_legacy"].guns()))
