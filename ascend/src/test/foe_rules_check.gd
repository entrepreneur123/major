extends Node
## Dev tool: the shared rules the enemies' attacks stand on, on the real world.
##   run.sh 120 --headless -- --play --nosave --fixed --seed=1 --stage=5 --job=chain --tool=foe_rules_check
## Prints CHECK ok|FAIL <row> | <what>   and at the end   CHECK_SUM foe_rules ok=.. fail=..
##   hole    a ring-shaped warning: safe in its middle, deadly between, safe outside; the law counts the way in as a way out
##   pool    a puddle: no bite at once, then one every POOL_BITE however many lie there; no push, no stun, no shield; it dries up
##   rest    an attack of several shapes is judged as a whole, its later parts for themselves
##   stun    who is hard to stun: a leader for .3 of the time, the big ones for their own share, never both shares at once
##   warn    who throws what falls on his circle is "attacking" until it is down (Enemy.warning)
##   share   a share of a blow already dealt is not weighed again by plates and guards (Hit.settled)
##   again   a blow into the open moment after an attack does not bring the next one nearer (--fc-again=kinds: these alone, with times)
##   later   what an enemy put off (Enemy.after) is done if it lives, and by nobody else once it is dead or freed
##   db      every kind on the list has its script, its name (its own, in Korean), its hint and its picture

var _w: World
var _p: Player
var _d: Director
var _ok := 0
var _fail := 0


## An enemy that asks for two circles at once.
class Twin extends Enemy:
	var second: Vector2
	var both := true
	func plan(c: Telegraph) -> bool:
		c.pos = position
		c.r = 60.0
		c.dur = 0.5
		return true
	func plan_rest(also: Array[Telegraph]) -> void:
		if not both:
			return
		var t := Telegraph.new()
		t.owner = self
		t.pos = second
		t.r = 400.0
		t.dur = 0.45
		also.append(t)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _yes(id: String, what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("fc-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", id, what])


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_d = _w.director
	_d.phase = Director.Phase.IDLE             # nobody comes, nothing ends: the floor is ours
	_w.clear_all()
	_p.job.combo_len = 0
	await get_tree().process_frame
	_hole()
	await _pool()
	_rest()
	await _stun()
	await _warn()
	await _share()
	await _again()
	await _firm()
	await _reach()
	await _seeds()
	await _last_ring()
	await _later()
	_db()
	print("CHECK_SUM foe_rules ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


const ONCE: Array[StringName] = [&"bomber", &"cactus"]      # (one blows itself up, the other only answers blows)
const PLAIN: Array[StringName] = [&"slime", &"grunt", &"splitter", &"mite"]      # (the small ones just answer when they are on their feet again: Enemy.flinch_lock)


## Every kind alone with the hero: seconds between the starts of its attacks, left alone and struck once right after each of them.
func _again() -> void:
	var some := String(G.args.get("fc-again", ""))
	for kind: StringName in EnemyDB.DATA:
		if not EnemyDB.exists(kind) or EnemyDB.DATA[kind].get("boss", false) or (some != "" and not String(kind) in some.split(",")):
			continue
		var alone: Array = []
		var from := 0.0
		for far: float in [0.0, 70.0, 190.0, 300.0]:      # (0: he stands about where he is; the others keep that far away from it)
			from = far
			alone = await _starts(kind, false, far)
			if not alone.is_empty():
				break
		if alone.is_empty():
			_yes("again", "%s: it never attacks twice" % kind, kind in ONCE)
			continue
		var struck := await _starts(kind, true, from)
		var a: float = alone.min()
		var b: float = struck.min() if not struck.is_empty() else INF
		_yes("again", "%s: alone every %.2f s, struck after it %.2f s" % [kind, a, b], b > a * 0.8 - 0.1 or kind == &"healer" or kind in PLAIN and b > 0.7)      # (healer: struck he mends himself, that is no attack)


func _starts(kind: StringName, strike: bool, far: float) -> Array:
	_w.clear_all()
	await get_tree().process_frame
	_p.job.combo_len = 0
	G.rng.seed = 5
	_at(0.0, 100.0)
	var e := _w.spawn_enemy(kind, Vector2(120.0, -60.0))
	e.max_hp = 1.0e9
	e.hp = 1.0e9
	var out := []
	var last := -1.0
	var was := false
	var hit_at := INF
	var asked := e.last_atk_at
	for i in 60 * 26:
		if i % 60 == 0:
			await get_tree().process_frame
		_p.position = Vector2(cos(G.t * 0.5) * 30.0, 100.0 + sin(G.t * 0.5) * 30.0)
		if far > 0.0:
			_p.position = Mx.clamp_to_rect(e.position + (_p.position - e.position).normalized() * far, Cfg.ARENA, Cfg.ARENA_PAD)
		_p.hp = _p.max_hp
		_w._step(1.0 / 60.0)
		if not is_instance_valid(e) or e.dead:
			break
		var on := not e.telegraphs.is_empty() or e.lane_on or e.last_atk_at > asked + 0.01 and G.t - e.last_atk_at < 0.1
		if on and not was and (last < 0.0 or G.t - last > 0.7):      # (the turn, then the warning: one start)
			if last >= 0.0:
				out.append(snappedf(G.t - last, 0.01))
			last = G.t
			asked = e.last_atk_at
			hit_at = INF
		elif was and not on:
			hit_at = G.t + 0.2
		was = on
		if strike and G.t >= hit_at and not on and e.targetable:
			hit_at = INF
			var h := Hit.make(&"basic", 0.01, &"medium").with_knock(6.0)
			h.origin = _p.position
			h.can_crit = false
			_w.hit_one(e, h)
	return out


func _at(x: float, y: float) -> void:
	_p.position = Vector2(x, y)
	_p.vel = Vector2.ZERO
	_p.push = Vector2.ZERO


func _hole() -> void:
	var t := Telegraph.new()
	t.pos = Vector2(0.0, 100.0)
	t.r = 210.0
	t.hole = 90.0
	t.dur = 0.8
	for row: Array in [[0.0, false], [60.0, false], [130.0, true], [205.0, true], [240.0, false]]:
		_at(float(row[0]), 100.0)
		_yes("hole", "%.0f px from the middle: %s" % [row[0], "struck" if row[1] else "safe"], t.contains(_p.position, 14.0) == bool(row[1]))
	_at(120.0, 100.0)
	var n := Escape.routes(_w, t, Escape.WALK, World.GATE_REACT, World.GATE_PAD)
	t.hole = 0.0
	var full := Escape.routes(_w, t, Escape.WALK, World.GATE_REACT, World.GATE_PAD)
	_yes("hole", "the way in counts as a way out (%d ways, %d without the hole)" % [n, full], n > full)


func _pool() -> void:
	G.cheat_invincible = false
	_p.stats.add_base(&"def", 0.0)
	_at(0.0, 100.0)
	_p.hp = _p.max_hp
	_p.invuln_until = 0.0
	_p.mercy_until = 0.0
	await get_tree().process_frame
	_w.hazard_pool(_p.position, 60.0, 3.0, 2.0)
	_w.hazard_pool(_p.position + Vector2(10.0, 0.0), 60.0, 3.0, 2.0)
	var t0 := G.t
	var bites: Array[float] = []
	var hp := _p.hp
	var at := _p.position
	var stunned := false
	while G.t - t0 < 3.4:
		await get_tree().process_frame
		if _p.hp < hp - 0.01:
			bites.append(G.t - t0)
			hp = _p.hp
			stunned = stunned or _p.stun_t > 0.0
			if bites.size() == 1:
				_yes("pool", "a bite is no shield against a blow", not _p.is_invuln())
	_yes("pool", "the first bite comes after a moment (%s)" % str(bites), not bites.is_empty() and bites[0] >= World.POOL_BITE - 0.001)
	_yes("pool", "two puddles bite like one: %d in 3 s" % bites.size(), bites.size() in [4, 5])
	_yes("pool", "no push (%.1f px) and no stun" % at.distance_to(_p.position), at.distance_to(_p.position) < 0.5 and not stunned)
	_yes("pool", "they dry up", _w.pools.is_empty())
	_w.hazard_pool(_p.position, 60.0, 9.0, 1.0e6)
	t0 = G.t
	while not _p.dead and G.t - t0 < 2.0:
		await get_tree().process_frame
	_yes("pool", "a deadly bite is deadly", _p.dead)
	for i in World.POOL_MAX + 4:
		_w.hazard_pool(Vector2(float(i), 0.0), 40.0, 9.0, 1.0)
	_yes("pool", "never more than %d" % World.POOL_MAX, _w.pools.size() == World.POOL_MAX)
	_w.pools.clear()


func _rest() -> void:
	_d._reset()
	_d.phase = Director.Phase.IDLE
	_w.clear_all()
	_at(0.0, 100.0)
	var e := Twin.new()
	e.world = _w
	e.position = Vector2(0.0, 20.0)
	e.second = _p.position
	_yes("rest", "the first shape alone leaves a way out", _alone(e, false))
	_yes("rest", "both together do not", not _alone(e, true))
	_yes("rest", "nothing of it is left for the next one who asks", Escape.also.is_empty() and _w.fair_circle(_p.position, 40.0, 0.6, e))
	e.free()


func _alone(e: Twin, both: bool) -> bool:
	e.both = both
	return _w._fair(_w._planned(e))


func _one(kind: StringName, opts: Dictionary = {}) -> Enemy:
	_w.clear_all()
	_at(0.0, 220.0)
	var o := {"hp": 1.0e6, "instant": true}
	o.merge(opts, true)
	var e := _w.spawn_enemy(kind, Vector2(0.0, -120.0), o)
	for i in 12:
		await get_tree().process_frame
	return e


func _stun() -> void:
	for row: Array in [[&"grunt", 1.0, 0.3], [&"brute", 0.5, 0.3], [&"sumo", 0.6, 0.3]]:
		for boss: bool in [false, true]:
			var e: Enemy = await _one(row[0], {"champ": true} if boss else {})
			e.stun_t = 0.0
			e.stun(1.0)
			var want: float = row[2] if boss else row[1]
			_yes("stun", "%s%s 1 s -> %.2f, wanted %.2f" % [row[0], " (leader)" if boss else "", e.stun_t, want], absf(e.stun_t - want) < 0.03 and e.leads() == boss)


## Somebody who throws: from the first red circle until the last thing is down he is attacking, without a gap, and then no more.
func _warn() -> void:
	for kind: StringName in [&"mortar", &"squid"]:
		var e: Enemy = await _one(kind)
		var seen := false
		var gap := 0
		var left := 60.0 * 20.0
		while left > 0.0:
			await get_tree().process_frame
			left -= 1.0
			_p.hp = _p.max_hp
			var red := _w.telegraphs.any(func(t: Telegraph) -> bool: return not t.fired and not t.cancelled)
			seen = seen or red
			gap += 1 if red and not e.warning() else 0
			if seen and not red and not e.warning():
				break
		_yes("warn", "%s: threw, %d frames of a red circle without him being taken for one who attacks" % [kind, gap], seen and gap == 0 and left > 0.0)


func _share() -> void:
	var got := []
	for settled: bool in [false, true]:
		var e: Enemy = await _one(&"grunt", {"elite": &"steel"})
		var before := e.hp
		var h := Hit.make(&"proc", 1.0, &"light")
		h.settled = settled
		_w.hit_one(e, h)
		await get_tree().process_frame
		got.append([before - e.hp, e.plating])
	_yes("share", "steel plates: a blow %.2f (plates %d), the share of a blow %.2f (plates %d)" % [got[0][0], got[0][1], got[1][0], got[1][1]],
		got[1][0] > got[0][0] + 0.01 and got[1][1] == 6 and got[0][1] == 5)
	_w.clear_all()


## Stunned again and again, as knight, axe, boxer and cook do with every third plain blow: the big ones still carry blows through.
func _firm() -> void:
	for row: Array in [[&"brute", {}], [&"sumo", {}], [&"brute", {"champ": true}], [&"roly", {"champ": true}]]:
		var e: Enemy = await _one(row[0], row[1])
		var n := 0
		var next := G.t + 1.0
		var seen := {}
		for i in 60 * 30:
			if i % 60 == 0:
				await get_tree().process_frame
			_p.position = Vector2(e.position.x * 0.9, clampf(e.position.y + 70.0, -300.0, 400.0))
			_p.hp = _p.max_hp
			for t in _w.telegraphs:
				if t.owner == e:
					seen[t] = true
			_w._step(1.0 / 60.0)
			for t: Telegraph in seen.keys():
				if t.fired or t.cancelled:
					n += 1 if t.fired else 0
					seen.erase(t)
			if not is_instance_valid(e) or e.dead:
				break
			if G.t >= next:
				next = G.t + 0.7
				e.stun(0.5)
		_yes("firm", "%s%s stunned every 0.7 s for 30 s: %d blows carried through" % [row[0], " (leader)" if not row[1].is_empty() else "", n], n >= 4)


## No corner and no wall is a safe place: every kind that comes for him gets to a hero who stands there.
func _reach() -> void:
	var c := Cfg.ARENA.grow(-Cfg.PLAYER_RADIUS - 12.0)
	for row: Array in [[&"brute", [Vector2(0, -258)]], [&"pinwheel", [Vector2(0, -240)]], [&"band", [Vector2(-235, -60), Vector2(235, -60)]],
			[&"eye", [Vector2(0, -330)]], [&"squid", [Vector2(-200, -390)]], [&"monkey", [Vector2(-225, -190)]], [&"cloud", [Vector2(-200, -260)]],
			[&"healer", [Vector2(0, -350)]], [&"mortar", [Vector2(-175, -405)]], [&"shaman", [Vector2(0, -330)]], [&"slinger", [Vector2(0, -300)]],
			[&"sniper", [Vector2(0, -390)]], [&"charger", [Vector2(0, -250)]], [&"grunt", [Vector2(0, -200)]], [&"splitter", [Vector2(0, -200)]],
			[&"stalker", [Vector2(0, -250)]], [&"thief", [Vector2(0, -250)]], [&"sneezer", [Vector2(0, -200)]], [&"drummer", [Vector2(0, -250)]],
			[&"slime", [Vector2(0, -200)]], [&"gnat", [Vector2(0, -250)]], [&"frog", [Vector2(0, -250)]], [&"pigeon", [Vector2(0, -250)]],
			[&"hen", [Vector2(0, -250)]], [&"crab", [Vector2(0, -250)]], [&"roller", [Vector2(0, -250)]], [&"shield", [Vector2(0, -250)]],
			[&"roly", [Vector2(0, -290)]], [&"mole", [Vector2(-232, -40)]], [&"bulb", [Vector2(-232, -130)]], [&"sumo", [Vector2(0, -250)]],
			[&"train", [Vector2(-84, -130), Vector2(0, -130), Vector2(84, -130)]]]:
		var never := PackedStringArray()
		var worst := 0.0
		for at: Vector2 in [c.position, Vector2(0.0, c.position.y), Vector2(c.end.x, c.position.y), Vector2(0.0, 400.0), Vector2(c.position.x, c.end.y), Vector2(0.0, c.end.y), c.end]:
			_w.clear_all()
			_w.set_stage(maxi(_w.stage, 20))
			await get_tree().process_frame
			G.rng.seed = 5
			_at(at.x, at.y)
			for post: Vector2 in row[1]:
				_w.spawn_enemy(row[0], Cfg.place(post), {"post": true, "arrive": &"stand", "delay": 0.0, "release_in": 0.0, "squad": 1, "row": 0, "wake": &"auto", "wake_r": 120.0, "hp": 1.0e9})
			var from := G.t
			while not _w.enemies.any(func(o: Enemy) -> bool: return o.last_atk_at > from) and G.t - from < 30.0:
				_p.position = at
				_p.hp = _p.max_hp
				_w._step(1.0 / 60.0)
			if G.t - from >= 30.0:
				var o: Enemy = _w.enemies[0]
				never.append("%s (it stands %s from him, %s)" % [at.round(), (o.position - at).round(), o.state])
			worst = maxf(worst, G.t - from)
		_yes("reach", "%s: comes for him wherever he stands, %.1f s at most%s" % [row[0], worst, "; never at " + ", ".join(never) if not never.is_empty() else ""], never.is_empty())


## Whatever place in the ring round him a grunt is given, it asks for its turn from there.
func _seeds() -> void:
	for i in 4:
		var e: Enemy = await _one(&"grunt")
		e.seed_id = 40 + i
		e.position = Vector2(0.0, -60.0)
		var from := G.t
		while e.last_atk_at <= from and G.t - from < 20.0:
			_at(0.0, 220.0)
			_p.hp = _p.max_hp
			_w._step(1.0 / 60.0)
		_yes("seeds", "grunt, place %d of 4: attacks a hero who stands still after %.1f s" % [i, G.t - from], G.t - from < 20.0)


## What the last one left behind does not hurt him after the round is won.
func _last_ring() -> void:
	_w.clear_all()
	_w.hazard_ring(Vector2.ZERO, 420.0, 280.0, 10.0, {"width": 34.0, "knock": 0.0})
	var there := _w.rings.size()
	var was := _d.phase
	_d._stage_clear()
	_yes("ring", "a shockwave on its way when the round is won is gone (%d -> %d)" % [there, _w.rings.size()], there == 1 and _w.rings.is_empty())
	_d.phase = was


func _db() -> void:
	var names := {}
	var latin := RegEx.create_from_string("[A-Za-z]")
	var order := RegEx.create_from_string("(라|마라|세요|십시오)[.!]")
	for r: Dictionary in Prisms.LIST:
		names[String(r.name)] = "the prism"
	for kind: StringName in EnemyDB.DATA:
		var d: Dictionary = EnemyDB.DATA[kind]
		if StringName(d.get("role", &"")) == &"boss" or not d.has("hint"):
			continue                              # (a boss that was never made)
		var n := String(d.name)
		_yes("db", "%s: its script is there" % kind, EnemyDB.exists(kind))
		_yes("db", "%s: a name of its own in Korean (%s%s)" % [kind, n, ", also " + String(names[n]) if names.has(n) else ""], not names.has(n) and latin.search(n) == null and n.length() in range(2, 9))
		_yes("db", "%s: a hint that fits (%s)" % [kind, d.hint], String(d.hint).length() in range(6, 25) and latin.search(String(d.hint)) == null)
		var how: Dictionary = EnemyDB.HOW.get(kind, {})
		for part: String in ["attack", "trait"]:
			var said := String(how.get(part, ""))
			_yes("db", "%s: its %s is told in whole sentences, and tells no one what to do" % [kind, part], said.length() in range(20, 110) and said.ends_with(".") and latin.search(said) == null and order.search(said) == null)
		names[n] = String(kind)


## The memory of a freed enemy is the next one's: what the dead one had put off is not to be done by it, or by whatever lies there.
func _later() -> void:
	_w.clear_all()
	var gone: Array[Enemy] = []
	for i in 40:
		gone.append(_w.spawn_enemy(&"roly", Vector2(100.0 + i * 12.0, 400.0), {"instant": true}))
	for e in gone:
		e.after(0.1, e._fx_topple)
	var put_off := _w._timers.slice(-gone.size())
	for e in gone:
		_w.enemies.erase(e)
		e.free()
	for i in 40:
		_w.spawn_enemy(&"roly", Vector2(100.0 + i * 12.0, 500.0), {"instant": true})
	var left := put_off.filter(func(t: Dictionary) -> bool: return (t.fn as Callable).is_valid()).size()
	_yes("later", "%d of 40 freed enemies still had something to do" % left, left == 0)
	var a: Enemy = _w.enemies[0]
	var b: Enemy = _w.enemies[1]
	var did: Array = []
	a.after(0.1, did.append.bind("a"))
	b.after(0.1, did.append.bind("b"))
	b.dead = true
	var t := G.t
	while G.t - t < 0.3:
		await get_tree().process_frame
	_yes("later", "the living one does it once, the dead one not (%s)" % [did], did == ["a"])
	_w.clear_all()
