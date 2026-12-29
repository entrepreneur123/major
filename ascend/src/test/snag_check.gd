extends Node
## Dev tool: WHAT STANDS IN HIS WAY AND WHAT HURTS BY TOUCH, on the real world: Snag, Enemy.thorn_*, and the eight kinds that live by them.
##   run.sh 200 --headless -- --play --nosave --fixed --seed=1 --stage=5 --job=chain --tool=snag_check [--sc=fox,web] [--sc-all]
## Prints CHECK ok|FAIL <row> | <what>   and at the end   CHECK_SUM snag ok=.. fail=..
##   wall    he stops at it, leans on it and it falls after `hold` seconds of pushing; let go it forgets; three swings bring it down, however
##           slowly they come and wherever on it they land
##   blow    whatever his job, his own blows at somebody behind it bring it down at the second or the third (what the 도감 says)
##   web     he walks at SLOW of his pace in it and tears it by walking, not by standing
##   wet     on a wet floor he starts and stops late, and nothing else
##   touch   what hurts by touch hurts once every THORN_GAP seconds at most, holds nobody, and never more than THORNS_MOST are about
##   law     Escape knows all of it: a wall takes ways out, a body that burns takes ways out, a ring with something coming down in it is refused
##   save    what stands there is there again, as far gone as it was
##   big     every one of them as a 두목 (1.5 times as big) and as a 강철 elite: it goes through its whole routine, and what burns of it grows with it
##   break   stunned in the middle of its work it does not begin again at once, and what it has put down it does not put down again sooner
##   still   who only stands there is hurt by each of them, and who sticks to one does not keep it from what it does
##   and each kind by its name: that it does what its text in the 도감 says, with the numbers that stand there

const DT := 1.0 / 60.0

var _w: World
var _p: Player
var _ok := 0
var _fail := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _yes(id: String, what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("sc-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", id, what])


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_w.director.phase = Director.Phase.IDLE             # nobody comes, nothing ends: the floor is ours
	_p.job.combo_len = 0
	var only := String(G.args.get("sc", ""))
	for row: Array in [["wall", _wall], ["web", _web], ["wet", _wet], ["touch", _touch], ["law", _law], ["save", _save], ["drum", _drum],
			["mop", _mop], ["copycat", _copycat], ["tape", _tape], ["porcupine", _porcupine], ["beaver", _beaver], ["spider", _spider], ["fox", _fox],
			["break", _break], ["still", _still], ["big", _big], ["blow", _blow]]:
		if only != "" and not String(row[0]) in only.split(","):
			continue
		await _clean()
		await (row[1] as Callable).call()
	Pad.set_touch_stick(Vector2.ZERO, false)
	print("CHECK_SUM snag ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _clean() -> void:
	Pad.set_touch_stick(Vector2.ZERO, false)
	_w.clear_all()
	_p.invuln_until = 0.0
	_p.mercy_until = 0.0
	_p.stun_t = 0.0
	_p.hp = _p.max_hp
	await get_tree().process_frame
	_at(0.0, 160.0)


func _at(x: float, y: float) -> void:
	_p.position = Vector2(x, y)
	_p.vel = Vector2.ZERO
	_p.push = Vector2.ZERO


func _go(sec: float, each: Callable = Callable()) -> void:
	for i in int(roundf(sec / DT)):
		await get_tree().process_frame
		_p.hp = maxf(_p.hp, _p.max_hp * 0.5)
		if each.is_valid():
			each.call()


## The world goes on until `cond` is so; how long that took (INF = it never was).
func _until(cond: Callable, sec: float, each: Callable = Callable()) -> float:
	var t0 := G.t
	while G.t - t0 < sec:
		if cond.call():
			return G.t - t0
		await get_tree().process_frame
		_p.hp = maxf(_p.hp, _p.max_hp * 0.5)
		if each.is_valid():
			each.call()
	return INF


## It stands. (What has fallen is freed soon after.)
func _stands(s: Variant) -> bool:
	return is_instance_valid(s) and (s as Snag).up()


func _stick(dir: Vector2) -> void:
	Pad.set_touch_stick(dir, dir != Vector2.ZERO)


## One of a kind, alone with him and hard to kill.
func _one(kind: StringName, at: Vector2) -> Enemy:
	var e := _w.spawn_enemy(kind, at, {"hp": 1.0e6, "instant": true})
	e.no_token_until = 0.0
	return e


func _bar(sec: float = 60.0, hold: float = 0.7) -> Snag:
	return Snag.put(_w, {"kind": Snag.WALL, "by": &"beaver", "a": Vector2(-120.0, 60.0), "b": Vector2(120.0, 60.0), "half": 9.0, "hold": hold}, sec, PackedVector2Array([Vector2(0.0, 60.0)]))


# ---- the things themselves ----

func _wall() -> void:
	var s := _bar()
	_stick(Vector2.UP)
	var t := await _until(func() -> bool: return _p.position.y < 60.0 + 9.0 + Snag.BODY + 1.0, 2.0)
	_yes("wall", "he comes to it", t < 2.0)
	var y := [INF]
	var fell := await _until(func() -> bool: return not _stands(s), 3.0, func() -> void: y[0] = minf(y[0], _p.position.y) if _stands(s) else y[0])
	_yes("wall", "he does not get through it (his feet %.1f px from its middle)" % (y[0] - 60.0), y[0] - 60.0 > 9.0 + Snag.BODY - 1.0)
	_yes("wall", "it falls after %.2f s of pushing, wanted %.2f" % [fell, s.hold], absf(fell - s.hold) < 0.12)
	t = await _until(func() -> bool: return _p.position.y < 20.0, 2.0)
	_yes("wall", "and then the way is free", t < 2.0)
	await _clean()
	s = _bar()
	_at(0.0, 84.0)
	_stick(Vector2.UP)
	await _go(0.4)
	_stick(Vector2.ZERO)
	await _go(2.0)
	_yes("wall", "let go it stands as before (%.2f s left in it)" % s.leant, s.up() and s.leant < 0.05)
	_at(170.0, 160.0)
	_stick(Vector2.UP)
	t = await _until(func() -> bool: return _p.position.y < 20.0, 2.0)
	_yes("wall", "he walks round its end", t < 2.0 and s.up())
	await _clean()
	s = _bar(60.0, 0.8)
	var n := 0
	while _stands(s) and n < 9:
		n += 1
		_w.strike_circle(Vector2(0.0, 90.0), 60.0, Hit.make(&"basic", 1.0))
		await _go(0.6)
	_yes("wall", "one that holds .8 s falls at the third swing (%d)" % n, n == 3)
	await _clean()
	s = _bar(60.0, 0.55)
	_w.strike_circle(Vector2(0.0, 90.0), 60.0, Hit.make(&"basic", 1.0))
	await _go(4.0)
	var once := _stands(s)
	_w.strike_circle(Vector2(0.0, 90.0), 60.0, Hit.make(&"basic", 1.0))
	_yes("wall", "what a blow has done stays: the second, 4 s later, brings one that holds .55 s down", once and not _stands(s))
	await _clean()
	s = _bar(60.0, 0.55)
	var one := Hit.make(&"basic", 1.0)
	one.swing_id = 7
	for i in 4:
		_w.strike_circle(Vector2(0.0, 90.0), 60.0, one)
		await _go(0.15)
	_yes("wall", "one swing is one blow, however often it strikes on its way (%.1f)" % s.beaten, _stands(s) and is_equal_approx(s.beaten, Snag.BLOW))
	var missed := 0
	for i in 40:
		await _clean()
		s = Snag.put(_w, {"kind": Snag.WALL, "by": &"tape", "c": Vector2.ZERO, "r": 130.0, "a0": 0.4, "sweep": 4.7, "half": 6.0, "hold": 0.1}, 60.0, PackedVector2Array([Vector2.ZERO]))
		_w.strike_circle(Mx.dir(0.4 + 4.7 * float(i) / 39.0) * 122.0, 16.0, Hit.make(&"basic", 1.0))
		missed += 1 if _stands(s) else 0
	_yes("wall", "a small swing finds a ring wherever it lands on it (%d of 40 did not)" % missed, missed == 0)
	await _clean()
	s = _bar(1.0)
	t = await _until(func() -> bool: return _w.snags.is_empty(), 3.0)
	_yes("wall", "nobody touches it: it goes by itself after its time (%.2f s)" % t, t > 0.95 and t < 1.0 + Snag.FALL + 0.1)
	for i in Snag.MOST + 4:
		_bar()
	_yes("wall", "never more than %d stand" % Snag.MOST, _w.snags.filter(func(o: Snag) -> bool: return o.up()).size() == Snag.MOST)


func _web() -> void:
	var s := Snag.put(_w, {"kind": Snag.WEB, "by": &"spider", "a": Vector2(0.0, 300.0), "b": Vector2(0.0, -300.0), "half": 8.0, "hold": 0.6}, 60.0, PackedVector2Array([Vector2.ZERO]))
	await _go(1.0)
	_yes("web", "standing in it tears nothing", s.up() and s.leant < 0.01)
	_stick(Vector2.UP)
	await _go(0.25)
	var from := _p.position.y
	await _go(0.2)
	var v := (from - _p.position.y) / 0.2
	var full := _p.stats.get_stat(&"move")
	_yes("web", "in it he walks at %.2f of his pace, wanted %.2f" % [v / full, Snag.SLOW], absf(v / full - Snag.SLOW) < 0.05)
	var t := await _until(func() -> bool: return not _stands(s), 2.0)
	_yes("web", "it is torn after %.2f s of walking, wanted %.2f" % [t + 0.45, s.hold], absf(t + 0.45 - s.hold) < 0.1)
	await _go(Snag.CLING + 0.35)
	from = _p.position.y
	await _go(0.2)
	_yes("web", "and he has his pace again", (from - _p.position.y) / 0.2 > full * 0.95)


func _wet() -> void:
	var run := func() -> Array:
		_at(-150.0, 160.0)
		_stick(Vector2.RIGHT)
		await _go(0.15)
		var early := _p.vel.length()
		await _go(0.75)
		var fast := _p.vel.length()
		_stick(Vector2.ZERO)
		var x := _p.position.x
		await _go(0.6)
		return [early, fast, _p.position.x - x]
	var dry: Array = await run.call()
	Snag.put(_w, {"kind": Snag.WET, "by": &"mop", "a": Vector2(-280.0, 160.0), "b": Vector2(280.0, 160.0), "half": 40.0, "hold": 1.0}, 60.0, PackedVector2Array([Vector2(0.0, 160.0)]))
	var wet: Array = await run.call()
	_yes("wet", "after .15 s he goes %.0f px/s, on a dry floor %.0f" % [wet[0], dry[0]], float(wet[0]) < float(dry[0]) * 0.6)
	_yes("wet", "he gets as fast as elsewhere (%.0f, %.0f)" % [wet[1], dry[1]], float(wet[1]) > float(dry[1]) * 0.9)
	_yes("wet", "and slides on for %.0f px, on a dry floor %.0f" % [wet[2], dry[2]], float(wet[2]) > float(dry[2]) + 25.0)


func _touch() -> void:
	_w.director.phase = Director.Phase.IDLE
	for kind: StringName in [&"drum", &"copycat", &"porcupine"]:
		await _clean()
		var foes: Array[Enemy] = []
		for i in 5:
			foes.append(_one(kind, Vector2(-200.0 + 100.0 * i, -60.0)))
		var hits: Array[float] = []
		var most := [0]
		var far := [0.0]
		var hp := [_p.hp]
		var was := _w._thorn_next
		for i in 60 * 16:
			await get_tree().process_frame
			if _w._thorn_next != was:
				was = _w._thorn_next
				hits.append(G.t)
				_yes("touch", "%s: a touch is one blow of its damage" % kind, _p.hp < hp[0])
			_p.hp = _p.max_hp
			hp[0] = _p.hp
			most[0] = maxi(most[0], foes.filter(func(e: Enemy) -> bool: return e.thorny()).size())
			_p.position = Vector2(sin(G.t * 1.7) * 130.0, 60.0)      # (to and fro, as somebody does who thinks that is enough)
			far[0] = maxf(far[0], _p.stun_t)
		var gap := INF
		for i in range(1, hits.size()):
			gap = minf(gap, hits[i] - hits[i - 1])
		_yes("touch", "%s: he is touched (%d times in 16 s)" % [kind, hits.size()], not hits.is_empty())
		_yes("touch", "%s: never sooner than %.1f s after the last (%.2f)" % [kind, World.THORN_GAP, gap], gap >= World.THORN_GAP - 0.001)
		_yes("touch", "%s: five of them, never more than %d hot at once (%d)" % [kind, World.THORNS_MOST, most[0]], most[0] in [1, World.THORNS_MOST])
		_yes("touch", "%s: a touch never holds him (%.2f s)" % [kind, far[0]], float(far[0]) <= 0.35)


func _law() -> void:
	var ways := func() -> int:
		var t := Telegraph.new()
		t.pos = _p.position
		t.r = 90.0
		t.dur = 0.8
		return Escape.routes(_w, t, Escape.WALK, World.GATE_REACT, World.GATE_PAD)
	_at(0.0, 100.0)
	var free: int = ways.call()
	var s := _bar()
	var cut: int = ways.call()
	_yes("law", "a wall beside him takes ways out (%d, without it %d)" % [cut, free], cut < free and cut > 0)
	s.gone_at = G.t
	_yes("law", "one that is falling does not (%d)" % ways.call(), ways.call() == free)
	await _clean()
	_at(0.0, 100.0)
	var ring := {"kind": Snag.WALL, "by": &"tape", "c": _p.position, "r": 70.0, "a0": 0.0, "sweep": TAU - 0.01, "half": 6.0, "hold": 0.5}
	_yes("law", "a ring round him is allowed while nothing comes", _w.fair_snag(ring))
	_w.hazard_circle(_p.position, 110.0, 0.7, 1.0)
	_yes("law", "but not when something comes down in it", not _w.fair_snag(ring))
	_yes("law", "and asking leaves nothing behind", _w.snags.is_empty())
	await _clean()
	_at(0.0, 100.0)
	_stick(Vector2.ZERO)
	var e := _one(&"slime", Vector2(70.0, 100.0))
	free = ways.call()
	e.thorn_r = 40.0
	cut = ways.call()
	_yes("law", "a body that burns takes ways out (%d, without it %d)" % [cut, free], cut < free)
	e.thorn_v = Vector2(-150.0, 0.0)
	_yes("law", "more of them as it comes at him (%d)" % ways.call(), ways.call() < cut)
	await _clean()
	_at(0.0, 100.0)
	free = ways.call()
	Snag.put(_w, {"kind": Snag.WET, "by": &"mop", "a": Vector2(-280.0, 100.0), "b": Vector2(280.0, 100.0), "half": 60.0, "hold": 1.0}, 60.0, PackedVector2Array([Vector2(0.0, 100.0)]))
	_yes("law", "on a wet floor he is counted slower (%d ways, dry %d)" % [ways.call(), free], ways.call() < free)


func _save() -> void:
	var a := _bar(9.0, 0.8)
	a.leant = 0.5
	a.beaten = 0.3
	var b := Snag.put(_w, {"kind": Snag.WALL, "by": &"tape", "c": Vector2(40.0, 90.0), "r": 130.0, "a0": 1.0, "sweep": 3.0, "half": 6.0, "hold": 0.5}, 4.0, PackedVector2Array([Vector2(40.0, 220.0)]))
	var c := Snag.put(_w, {"kind": Snag.WEB, "by": &"spider", "a": Vector2(-90.0, 0.0), "b": Vector2(200.0, 80.0), "half": 8.0, "hold": 0.6}, 6.0, PackedVector2Array([Vector2.ZERO]))
	var was := [a, b, c].map(_told)
	var list: Variant = JSON.parse_string(JSON.stringify(Snag.pack(_w)))
	await _clean()
	Snag.unpack(_w, list)
	var now := _w.snags.map(_told)
	_yes("save", "three stand there again as they were: %s" % str(now), str(was) == str(now))


func _told(s: Snag) -> String:
	return "%d %s %.1v %.1v %.1v %.1f %.2f %.2f %.1f %.2f left %.1f leant %.1f beaten %.1f pieces %d" % [s.kind, s.by, s.a, s.b, s.c, s.r, s.a0, s.sweep, s.half, s.hold, s.until - G.t, s.leant, s.beaten, s.get_child_count()]


# ---- the kinds ----

func _drum() -> void:
	var e := _one(&"drum", Vector2(0.0, -200.0))
	var t := await _until(func() -> bool: return e.state == &"stoke", 5.0)
	_yes("drum", "it stokes", t < 5.0)
	t = await _until(func() -> bool: return e.thorn_r > 0.0, 3.0)
	_yes("drum", "it is hot after %.2f s of fanning" % t, absf(t - 0.9) < 0.1)
	var pace := [0.0]
	var last := [e.position]
	t = await _until(func() -> bool: return e.thorn_r <= 0.0, 8.0, func() -> void:
		pace[0] = maxf(pace[0], e.position.distance_to(last[0]) / DT)
		last[0] = e.position)
	_yes("drum", "and burns for %.1f s, never faster than he walks (%.0f px/s)" % [t, pace[0]], absf(t - 3.4) < 0.7 and pace[0] < 250.0)
	_w.pools.clear()
	e.hp = 1.0
	_w.hit_one(e, Hit.make(&"basic", 50.0))
	t = await _until(func() -> bool: return not _w.pools.is_empty(), 3.0)
	_yes("drum", "dead it spills its coals, %.2f s after a warning" % t, t < 1.2 and t > 0.6)


func _mop() -> void:
	var e := _one(&"mop", Vector2(200.0, -120.0))
	_stick(Vector2.ZERO)
	var t := await _until(func() -> bool: return e.state == &"mop", 6.0)
	_yes("mop", "she mops", t < 6.0)
	await _until(func() -> bool: return e.state != &"mop", 4.0)
	var wet := _w.snags.filter(func(s: Snag) -> bool: return s.kind == Snag.WET)
	_yes("mop", "a wet stroke lies there, %.0f px long" % (0.0 if wet.is_empty() else (wet[0].b - wet[0].a).length()), wet.size() == 1 and (wet[0].b - wet[0].a).length() > 120.0)
	_yes("mop", "its edge lies under its water, that under its lights: strokes that cross are one floor", not wet.is_empty() and wet[0].get_children().map(func(c: Node2D) -> int: return c.z_index) == [-2, -1, 0])
	_p.position = e.position + Vector2(-60.0, 0.0)
	t = await _until(func() -> bool: return e.state == &"wind", 8.0, func() -> void: _p.position = e.position + Vector2(-60.0, 0.0) if e.state == &"idle" else _p.position)
	_yes("mop", "who stands in her way gets the mop", t < 8.0)
	var at := _p.position
	await _until(func() -> bool: return e.state == &"idle", 4.0)
	_yes("mop", "and is pushed %.0f px" % at.distance_to(_p.position), at.distance_to(_p.position) > 60.0)
	for i in 5:
		_one(&"mop", Vector2(-240.0 + 110.0 * i, -200.0))
	var most := [0]
	await _go(12.0, func() -> void:
		_p.position = Vector2(cos(G.t) * 150.0, 60.0 + sin(G.t) * 150.0)
		most[0] = maxi(most[0], _w.snags.filter(func(s: Snag) -> bool: return s.up()).size()))
	_yes("mop", "six of them, never more than 4 wet strokes (%d)" % most[0], most[0] <= 4 and most[0] > 1)


func _copycat() -> void:
	var e := _one(&"copycat", Vector2(-160.0, -60.0))
	var trail: Array[Vector2] = []
	var walk := func() -> void:
		var a := G.t * 1.3
		_p.position = Vector2(cos(a) * 170.0, 60.0 + sin(a) * 150.0)
		trail.append(_p.position)
	var t := await _until(func() -> bool: return e.state == &"copy", 8.0, walk)
	_yes("copycat", "he copies", t < 8.0)
	await _go(3.0, walk)
	var best := INF
	for q in trail:
		best = minf(best, q.distance_to(e.position))
	_yes("copycat", "he is on the way the hero has walked (%.0f px off it), and %.0f px behind him" % [best, e.position.distance_to(_p.position)], best < 30.0 and e.position.distance_to(_p.position) > 60.0)
	t = await _until(func() -> bool: return e.state != &"copy", 5.0, walk)
	_yes("copycat", "his star burns out", t < 5.0 and e.thorn_r <= 0.0)


func _tape() -> void:
	var e := _one(&"tape", Vector2(0.0, -120.0))
	e.set("_hit_at", INF)                      # (his baton hurts: only the ring now)
	_stick(Vector2.ZERO)
	var mark := _w.snags
	var laid := func() -> bool: return not mark.is_empty() and mark[0].grow == 0.0
	var t := await _until(laid, 9.0)
	_yes("tape", "the ring is laid (%.1f s)" % t, t < 9.0)
	if mark.is_empty():
		return
	var s := mark[0]
	_yes("tape", "%.0f degrees of a circle round him, a gap in it" % rad_to_deg(s.sweep), s.sweep > 4.5 and s.sweep < TAU - 1.0 and _p.position.distance_to(s.c) < s.r)
	_yes("tape", "it hurts nobody", _p.hp >= _p.max_hp - 0.01)
	var mid := s.a0 + s.sweep * 0.5
	_stick(Mx.dir(mid))
	t = await _until(func() -> bool: return _p.position.distance_to(s.c) > s.r - s.half - Snag.BODY - 1.0 or not _stands(s), 3.0)
	t = await _until(func() -> bool: return not _stands(s), 3.0)
	_yes("tape", "he pushes it over in %.2f s" % t, t < 0.75 and t > 0.4)
	_stick(Vector2.ZERO)
	await _until(func() -> bool: return mark.is_empty(), 3.0)
	await _until(laid, 14.0)
	e.set("_hit_at", 0.0)
	t = await _until(func() -> bool: return e.state == &"wind", 4.4)
	_yes("tape", "who stays in the next one is fetched while it stands (%.1f s)" % t, t < 4.4 and not mark.is_empty() and _stands(mark[0]))
	# struck from his hands: a piece shorter than from cone to cone is no fence, a longer one stands as long as a whole ring does
	for sweep: float in [0.3, 2.0]:
		await _clean()
		e = _one(&"tape", Vector2(0.0, -120.0))
		await _until(func() -> bool: return not mark.is_empty() and mark[0].sweep >= sweep, 9.0)
		e.stun(0.5)
		var stub := mark[0]
		var long := stub.sweep
		t = await _until(func() -> bool: return not _stands(stub), 9.0)
		var wanted: float = 0.0 if sweep < 0.6 else 4.5
		_yes("tape", "torn from his hands after %.1f radians it stands for %.1f s, wanted %.1f" % [long, t, wanted], absf(t - wanted) < 0.1)
	# wherever the hero stands, there is a way out of the ring in the court
	var box := Cfg.ARENA.grow(-Cfg.ARENA_PAD)
	await _clean()
	e = _one(&"tape", Vector2(0.0, -120.0))
	var shut := 0
	for i in 81:
		e.set("_c", box.position + box.size * Vector2(float(i % 9), float(i / 9)) / 8.0)
		for k in 24:
			var a: float = e.call("_start", TAU * float(k) / 24.0)
			shut += 0 if e.call("_in_court", a) and maxf(e.call("_open", a), e.call("_open", a - 4.7)) > 80.0 else 1
	_yes("tape", "81 places in the court, 24 ways to come at him: %d without 80 px of the gap in it" % shut, shut == 0)
	for u: Vector2 in [Vector2(0.0, 0.5), Vector2.DOWN]:
		for from: Vector2 in [Vector2.ZERO, Vector2(200.0, -150.0)]:
			await _clean()
			_p.position = box.position + box.size * u
			e = _one(&"tape", _p.position + from)
			e.set("_hit_at", INF)
			t = await _until(laid, 14.0, func() -> void: _p.position = box.position + box.size * u)
			var n := 0
			if not mark.is_empty():
				for i in 100:
					n += 1 if box.grow(1.0).has_point(mark[0].c + Mx.dir(mark[0].a0 + mark[0].sweep + (TAU - mark[0].sweep) * (float(i) + 0.5) / 100.0) * mark[0].r) else 0
			_yes("tape", "he stands at %.1v of the court, the man %.0f px off: %d %% of the gap lie in it" % [u, from.length(), n], n > 38)


func _porcupine() -> void:
	var e := _one(&"porcupine", Vector2(0.0, -160.0))
	_stick(Vector2.ZERO)
	var bursts := [0]                          # (one that would shut him in it lets go: then they are fewer than its goes)
	var was := [e.state]
	var count := func() -> void:
		if e.state != was[0]:
			bursts[0] += 1 if e.state == &"back" else 0
			was[0] = e.state
		_p.position = Vector2(cos(G.t) * 100.0, 120.0 + sin(G.t) * 100.0)
	var t := await _until(func() -> bool: return e.state == &"flat", 14.0, count)
	_yes("porcupine", "three goes (%d of them bursts), then it lies flat" % bursts[0], t < 14.0 and int(e.get("_n")) == 3 and bursts[0] == 3)
	_yes("porcupine", "and hurts nobody then", e.thorn_r <= 0.0)
	t = await _until(func() -> bool: return e.state != &"flat", 4.0)
	_yes("porcupine", "for %.2f s" % t, absf(t - 1.3) < 0.1)
	# who stands right behind it is seen to have the time: he goes when it does not turn any more, World.GATE_REACT later, and is not touched
	for from: float in [62.0, 75.0, 90.0, 150.0]:
		await _clean()
		e = _one(&"porcupine", Vector2(0.0, -20.0))
		await _until(func() -> bool: return e.state == &"aim", 6.0)
		_p.position = e.position + (e.get("_dir") as Vector2) * from
		var since := [0.0, 0.0]              # (since it does not turn any more; how much of that before it went)
		var hp := _p.hp
		var step := func() -> void:
			if float(e.get("_lock")) < 0.0:
				return
			since[0] += DT
			since[1] += DT if e.state == &"aim" else 0.0
			if since[0] > World.GATE_REACT:
				_stick((e.get("_dir") as Vector2).orthogonal())
		t = await _until(func() -> bool: return e.state == &"back", 6.0, step)
		t += await _until(func() -> bool: return e.state != &"back", 2.0, step)
		_yes("porcupine", "%.0f px behind it: it stands %.2f s before it goes, he steps aside and has nothing in him" % [from, since[1]], t < 6.0 and _p.hp >= hp)
		_stick(Vector2.ZERO)


func _beaver() -> void:
	var e := _one(&"beaver", Vector2(0.0, -170.0))
	_stick(Vector2.RIGHT)
	_at(-200.0, 120.0)
	var hp := _p.max_hp
	var t := await _until(func() -> bool: return not _w.snags.is_empty() and _w.snags[0].get_child_count() == 5, 7.0, func() -> void:
		_p.position = Vector2(clampf(_p.position.x, -200.0, 60.0), 120.0))
	_yes("beaver", "five logs make a dam (%.1f s)" % t, t < 7.0)
	if _w.snags.is_empty():
		return
	var s := _w.snags[0]
	var along := (s.b - s.a).normalized()
	_yes("beaver", "across the way he walks, %.0f px long" % (s.b - s.a).length(), absf(along.x) < 0.5 and (s.b - s.a).length() > 150.0)
	_yes("beaver", "a log hurts nobody", _p.hp >= hp - 0.01)
	_stick(Vector2.ZERO)
	_at(-240.0, 300.0)
	e.no_token_until = INF
	t = await _until(func() -> bool: return not _stands(s), 9.0)
	_yes("beaver", "it stands for about 6 s (%.1f)" % t, t > 5.0 and t < 6.2)


func _spider() -> void:
	var e := _one(&"spider", Vector2(0.0, -200.0))
	_stick(Vector2.ZERO)
	var t := await _until(func() -> bool: return not _w.snags.is_empty() and _w.snags[0].grow == 0.0, 7.0)
	_yes("spider", "a thread lies there (%.1f s)" % t, t < 7.0)
	if _w.snags.is_empty():
		return
	var s := _w.snags[0]
	_yes("spider", "it goes past him (%.0f px long)" % (s.b - s.a).length(), (s.b - s.a).length() > 200.0)
	_at(280.0, 380.0)
	await _until(func() -> bool: return e.state == &"idle", 3.0)
	await _go(0.4)
	_p.position = s.a.lerp(s.b, 0.75)
	t = await _until(func() -> bool: return e.state == &"rush", 2.0, func() -> void: _p.position = s.a.lerp(s.b, 0.75) if _stands(s) else _p.position)
	_yes("spider", "he treads on it and she comes (%.2f s)" % t, t < 1.0)
	t = await _until(func() -> bool: return e.state == &"wind", 2.0)
	_yes("spider", "she is there after %.2f s and opens her mouth" % t, t <= 0.95)
	var hp := _p.hp
	t = await _until(func() -> bool: return e.state == &"snap", 2.0)
	_yes("spider", "%.2f s later she bites" % t, absf(t - 0.5) < 0.1 and _p.hp < hp)


func _fox() -> void:
	for how: String in ["walks out", "is far", "is in the air", "kills it"]:
		await _clean()
		_stick(Vector2.ZERO)
		var e := _one(&"fox", Vector2(0.0, -120.0))
		var t := await _until(func() -> bool: return e.state == &"trick", 6.0)
		_yes("fox", "he %s: the parcel is down" % how, t < 6.0 and e.telegraphs.size() == 1)
		if e.telegraphs.is_empty():
			continue
		var tele := e.telegraphs[0]
		var spot := tele.pos
		var hers := e.position
		match how:
			"walks out":
				var his := _p.position
				t = await _until(func() -> bool: return e.state != &"trick", 3.0, func() -> void: his = _p.position if e.state == &"trick" else his)
				_yes("fox", "they have changed places", e.state == &"gloat" and _p.position.distance_to(hers) < 6.0 and e.position.distance_to(his) < 6.0)
				var left := tele.dur - tele.t
				_yes("fox", "%.2f s are left to walk out" % left, left >= 0.9 and left <= 1.05)
				await _go(0.25)                            # (he has to see it first)
				_stick(Vector2.DOWN)
				var hp := _p.hp
				await _until(func() -> bool: return tele.fired, 2.0)
				_yes("fox", "a man who starts .25 s later is out in time (%.0f px off, it reaches %.0f)" % [_p.position.distance_to(spot), tele.r], _p.hp >= hp and tele.fired)
			"is far", "is in the air":
				var hp := e.hp
				if how == "is far":
					_at(280.0, 420.0)
				await _until(func() -> bool: return tele.fired or tele.cancelled, 4.0, func() -> void:
					if how == "is in the air":
						_p.z = 60.0)
				await _go(0.1)
				_yes("fox", "he %s: it stays where it is" % how, e.position.distance_to(hers) < 30.0 and e.state == &"oops")
				_yes("fox", "and its own parcel costs it %.0f %% of its life" % ((hp - e.hp) / e.max_hp * 100.0), absf((hp - e.hp) / e.max_hp - 0.25) < 0.01)
			"kills it":
				e.hp = 1.0
				_w.hit_one(e, Hit.make(&"basic", 50.0))
				var hp := _p.hp
				_p.position = spot
				await _go(2.5)
				_yes("fox", "dead before, its parcel does not go off", tele.cancelled and not tele.fired and _p.hp >= hp)


## BROKEN OFF: whoever is stunned in the middle of his work does not begin it again the moment he can: half of the pause he takes after a
## whole one is the least. What is already on the ground counts as a whole one. (kind, what it is at, how long it lets it be at it, its pause, whole)
const BROKEN := [[&"drum", &"stoke", 0.3, &"COOLDOWN", false], [&"copycat", &"light", 0.3, &"COOLDOWN", false], [&"porcupine", &"bristle", 0.2, &"COOLDOWN", false],
	[&"fox", &"trick", 0.3, &"COOLDOWN", false], [&"tape", &"whistle", 0.2, &"LAY_CD", false], [&"beaver", &"heave", 0.2, &"TOSS_CD", false], [&"spider", &"spin", 0.2, &"SPIN_CD", false],
	[&"tape", &"lay", 0.4, &"LAY_CD", true], [&"beaver", &"throw", 0.4, &"TOSS_CD", true], [&"spider", &"shoot", 0.1, &"SPIN_CD", true], [&"mop", &"mop", 0.3, &"MOP_CD", true]]

func _break() -> void:
	for row: Array in BROKEN:
		await _clean()
		_stick(Vector2.ZERO)
		var e := _one(row[0], Vector2(0.0, -110.0))
		e.set("_hit_at", INF)                  # (only this)
		e.set("_slap_at", INF)
		e.set("_bite_at", INF)
		e.set("_shove_at", INF)
		var t := await _until(func() -> bool: return e.state == row[1], 9.0)
		await _go(row[2])
		var there: bool = e.state == row[1]
		e.stun(0.5)
		var pause := e.tempo(float((e.get_script() as Script).get_script_constant_map()[row[3]])) * (1.0 if row[4] else Enemy.BROKEN) + 0.5
		var before: Array[StringName] = [&"whistle", &"heave", &"spin", row[1]]
		t = await _until(func() -> bool: return e.state in before, 16.0)
		_yes("break", "%s stunned at its %s begins again after %.1f s, not before %.1f" % [row[0], row[1], t, pause], there and t > pause - 0.05 and t < 16.0)


## WHAT THE 도감 SAYS IN BLOWS IS TRUE FOR EVERY JOB: one who strikes, one who shoots, one who throws: somebody stands behind the wall, he
## fights him with nothing but his plain blows.
func _blow() -> void:
	for id in JobDB.playable():
		_p.set_job(JobDB.create(id))
		for want: Array in [[0.55, 2], [0.8, 3]]:
			await _clean()
			var s := _bar(60.0, want[0])
			_at(0.0, 81.0)
			var foe := _one(&"slime", Vector2(0.0, 30.0))
			var from := _p.swing_id
			var n := [0]
			await _until(func() -> bool: return not _stands(s), 9.0, func() -> void:
				_p.position = Vector2(0.0, 81.0)
				foe.position = Vector2(0.0, 30.0)
				foe.stun_t = 1.0
				n[0] = _p.swing_id - from)
			_yes("blow", "%s: what holds %.2f s falls at blow %d, wanted %d" % [id, want[0], n[0], want[1]], not _stands(s) and n[0] == want[1])


## STANDING THERE IS NO WAY TO LIVE: whoever does not go is hurt by each of them before long; and who sticks to one (50 px beside it, wherever
## it goes) does not keep it from doing what it does.
const STILL_MOST := 16.0
const CLING := 50.0

func _still() -> void:
	for kind: StringName in ROUTINE:
		await _clean()
		var e := _one(kind, Vector2(-60.0, -60.0))
		var hit := [false]
		var hp := [_p.hp]
		var look := func() -> void:
			hit[0] = hit[0] or _p.hp < hp[0]
			hp[0] = _p.hp
		var t := await _until(func() -> bool: return hit[0], STILL_MOST, look)
		_yes("still", "%s: who stands there is hurt after %.1f s" % [kind, t], t < STILL_MOST)
		await _clean()
		e = _one(kind, Vector2(-60.0, -60.0))
		var acts := [0]
		var was := [e.state]
		await _go(STILL_MOST, func() -> void:
			if e.state != was[0]:
				acts[0] += 1 if e.state in ROUTINE[kind] else 0
				was[0] = e.state
			_p.position = _p.position.move_toward(e.position + Vector2(CLING if e.position.x < 0.0 else -CLING, 0.0), Escape.WALK * DT))
		_yes("still", "%s: who sticks to it does not stop it (%d times in %.0f s)" % [kind, acts[0], STILL_MOST], acts[0] >= 2)


## What each of them does, by its states: all of them have to come round.
const ROUTINE := {&"drum": [&"hot", &"cool"], &"mop": [&"mop", &"wring", &"shove"], &"copycat": [&"copy", &"burnt"], &"tape": [&"lay", &"swing"],
	&"porcupine": [&"back", &"flat"], &"beaver": [&"throw", &"proud", &"down"], &"spider": [&"shoot", &"snap"], &"fox": [&"trick", &"gloat"]}

func _big() -> void:
	for kind: StringName in ROUTINE:
		var small := 0.0
		for how: String in ["plain", "champ", "elite"]:
			await _clean()
			_stick(Vector2.ZERO)
			var with: Dictionary = {"champ": {"champ": true, "size": 1.5}, "elite": {"elite": &"steel"}}.get(how, {})
			var e := _w.spawn_enemy(kind, Vector2(0.0, -60.0), with.merged({"hp": 1.0e6, "instant": true}))
			var seen := {}
			var burns := [0.0]
			var t := await _until(func() -> bool: return (ROUTINE[kind] as Array).all(func(s: StringName) -> bool: return seen.has(s)), 26.0, func() -> void:
				seen[e.state] = true
				burns[0] = maxf(burns[0], e.thorn_r)
				if fposmod(G.t, 7.0) < 0.02:                  # (some of it needs him near, some of it not)
					_at(0.0, 160.0 if fposmod(G.t, 14.0) < 7.0 else e.position.y + 60.0))
			if how == "plain":
				small = burns[0]
			_yes("big", "%s, %s: %s all come round (%.1f s; %s)" % [kind, how, ROUTINE[kind], t, seen.keys()], t < 26.0)
			if small > 0.0 and how != "plain":
				_yes("big", "%s, %s: what burns is %.0f px wide, not %.0f" % [kind, how, burns[0], small], absf(burns[0] / small - e.draw_scale) < 0.02)
