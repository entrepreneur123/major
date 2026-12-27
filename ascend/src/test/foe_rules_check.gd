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
	_db()
	print("CHECK_SUM foe_rules ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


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


func _db() -> void:
	var names := {}
	var latin := RegEx.create_from_string("[A-Za-z]")
	for r: Dictionary in Prisms.LIST:
		names[String(r.name)] = "the prism"
	for kind: StringName in EnemyDB.DATA:
		var d: Dictionary = EnemyDB.DATA[kind]
		if StringName(d.get("role", &"")) == &"boss" or not d.has("hint"):
			continue                              # (a boss that was never made)
		var n := String(d.name)
		_yes("db", "%s: its script is there" % kind, EnemyDB.exists(kind))
		_yes("db", "%s: a name of its own in Korean (%s%s)" % [kind, n, ", also " + String(names[n]) if names.has(n) else ""], not names.has(n) and latin.search(n) == null and n.length() in range(2, 9))
		_yes("db", "%s: a hint that fits (%s)" % [kind, d.hint], int(d.min_stage) >= 99 or String(d.hint).length() in range(6, 40) and latin.search(String(d.hint)) == null)
		names[n] = String(kind)
