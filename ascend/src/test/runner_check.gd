extends Node
## Dev tool (--tool=runner_check): WHAT DOES IT COST TO JUST KEEP RUNNING? Somebody who never looks at a warning runs one of four
## dumb ways for as long as the fight lasts, and every attack and every hit is counted:
##   circle  a big circle in the court      walls  a square along the walls      line  left, right, left, right
##   pack    round and round the enemies    (bot   the autopilot, which does read the warnings: the other side of the scales)
##   run.sh 300 --headless -- --bot --nosave --noui --fixed --seed=1 --stage=5 --job=knight --tool=runner_check --rn=kinds
##   --rn=kinds    every kind for itself, a squad of it that cannot fall (--rn-only=grunt,frog  --rn-stage=20: how clever they are)
##   --rn=stages   real rounds: --rn-lands=1,2  --rn-at=6,12,20,30,42   (nobody falls and he does not strike: the whole crowd, for
##                 --rn-sec seconds; "dead" = when the blows he took would have been the end of him)
##   --rn=fights   the same rounds as they are played: he strikes whatever comes into his reach, nobody is healed
##   --rn=aim      how far off World.hero_at is, half a second, one and one and a half ahead (px, the middle one of all and the worst tenth)
##   --rn=leave    OUT AND IN AGAIN: he stands there; then he leaves in the middle of every wind-up and is back before the blow; then he is
##                 back only after it. No warning may be taken back for that, and nobody may have to start all over: as many blows as before
##   --rn=check    what must stay true of all this (CHECK_SUM)
##   --rn-speed=250,300,350   --rn-how=circle,walls,line,pack,bot   --rn-sec=40
## A number of attacks counts warnings that came up together as one, and only those that went off. A hit is a blow that landed
## (a puddle's bites are not counted). Prints RN lines: hits / attacks, and in brackets hits a minute.

const STEP := 1.0 / 60.0
const LEAVE_LEAST := 0.7             # so much of its blows a kind keeps against somebody who walks out of its reach and in again
const HOWS: Array[String] = ["circle", "walls", "line", "pack"]
const SQUAD := {&"slime": 4, &"grunt": 4, &"gnat": 4, &"mite": 5, &"chick": 4, &"train": 5, &"band": 4, &"brute": 1, &"sumo": 1,
	&"charger": 2, &"roller": 2, &"splitter": 2, &"hen": 2, &"shaman": 2, &"drummer": 2, &"sniper": 2, &"thief": 2, &"stalker": 2,
	&"mortar": 2, &"bannerman": 2, &"cloud": 2, &"squid": 2, &"healer": 2, &"pinwheel": 2, &"eye": 2, &"monkey": 2}

var _w: World
var _p: Player
var _d: Director
var _ok := 0
var _fail := 0
var _how := "circle"
var _speed := 300.0
var _way := 1.0                      # which way round / which end he is running for
var _corner := 0
var _live: Dictionary = {}           # Telegraph -> [the attack it belongs to]
var _sets: Dictionary = {}           # "owner:tick" -> {"kind", "gone"}: warnings that came up together
var _shots: Dictionary = {}          # kind -> attacks that went off
var _hits: Dictionary = {}           # kind -> blows that landed
var _taken := 0.0                    # what they would have cost him
var _dead_at := -1.0
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _yes(id: String, what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("rn-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", id, what])


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_d = _w.director
	_w.set_process(false)
	for part in String(G.args.get("rn", "check")).split(",", false):
		await call("_rn_" + part)
	if _ok + _fail > 0:
		print("CHECK_SUM runner ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _list(key: String, all: Array) -> Array:
	return Array(String(G.args.get(key, ",".join(PackedStringArray(all.map(func(v: Variant) -> String: return str(v)))))).split(",", false))


# --- the runner --------------------------------------------------------------------------------------------

func _begin(how: String, speed: float) -> void:
	_how = how
	_speed = speed
	_way = 1.0
	_corner = 0
	_live.clear()
	_sets.clear()
	_shots.clear()
	_hits.clear()
	_taken = 0.0
	_dead_at = -1.0
	_t = 0.0
	_pace()
	_p.off_owner(&"runner")
	_p.on(&"pre_hurt", _on_hurt, &"runner")          # (also what the shield of his job catches: it has hit him)
	if G.bot_node != null:
		G.bot_node.process_mode = Node.PROCESS_MODE_ALWAYS if how == "bot" else Node.PROCESS_MODE_DISABLED


## His legs are as fast as the row says, whatever his cards make of them.
func _pace() -> void:
	var now := _p.stats.get_stat(&"move")
	if absf(now - _speed) > 0.5:
		_p.stats.base[&"move"] = float(_p.stats.base[&"move"]) * _speed / maxf(now, 1.0)
		_p.stats._dirty = true


func _steer() -> void:
	var at := _p.position
	var c := Cfg.ARENA.get_center()
	var v := Vector2.ZERO
	match _how:
		"circle":
			v = _round(at, c, 205.0)
		"walls":
			var r := Cfg.ARENA.grow(-62.0)
			var to: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][_corner]
			if at.distance_to(to) < 26.0:
				_corner = (_corner + 1) % 4
			v = to - at
		"line":
			if absf(at.x) > 205.0 and signf(at.x) == _way:
				_way = -_way
			v = Vector2(_way * 300.0, clampf(c.y - at.y, -60.0, 60.0))
		"pack":
			var mid := Vector2.ZERO
			var n := 0
			for e in _w.enemies:
				if not e.dead and e.targetable:
					mid += e.position
					n += 1
			mid = Mx.clamp_to_rect(mid / float(n), Cfg.ARENA, 200.0) if n > 0 else c
			v = _round(at, mid, 165.0)
	Pad.bot_stick = v.normalized()
	Pad.stick = Pad.bot_stick


func _round(at: Vector2, c: Vector2, r: float) -> Vector2:
	var off := at - c
	var d := off.length()
	if d < 1.0:
		return Vector2.UP
	off /= d
	return (off.orthogonal() * -_way + off * clampf((r - d) / 60.0, -1.0, 1.0)).normalized()


func _on_hurt(h: Hit) -> void:
	if h.tag == Player.STING:
		return
	var kind := _whose(h)
	_hits[kind] = int(_hits.get(kind, 0)) + 1


## Whose blow that was: the warning that is going off on him, a body that runs its lane, what flies nearest, a ring.
func _whose(h: Hit) -> StringName:
	for t in _w.telegraphs:
		if t.fired and t.contains(_p.position, Cfg.PLAYER_RADIUS):
			return t.by
	for t: Telegraph in _live:
		if t.fired and t.contains(_p.position, Cfg.PLAYER_RADIUS):
			return t.by
	var best := &"?"
	var bd := 90.0
	for pr in _w.projectiles:
		if pr.team == 1 and not pr.lob and pr.position.distance_to(_p.position) < bd:
			bd = pr.position.distance_to(_p.position)
			best = pr.get_meta(&"rn_of", best)
			var who: Variant = pr.get(&"who")
			if who is Enemy:
				best = (who as Enemy).kind
	for e in _w.enemies:
		if e.lane_on and e.position.distance_to(_p.position) < bd:
			bd = e.position.distance_to(_p.position)
			best = e.kind
	return best if best != &"?" else &"brute" if not _w.rings.is_empty() else &"?"


func _count() -> void:
	for t in _w.telegraphs:
		if not t.fired and not t.cancelled and not _live.has(t):
			var id := "%d:%d" % [t.owner.get_instance_id() if t.owner != null and is_instance_valid(t.owner) else 0, G.ticks]
			if not _sets.has(id):
				_sets[id] = [t.by, false]
			_live[t] = _sets[id]
	for t: Telegraph in _live.keys():
		if t.fired and not _live[t][1]:
			_live[t][1] = true
			_shots[t.by] = int(_shots.get(t.by, 0)) + 1
		if t.fired or t.cancelled:
			_live.erase(t)
	for pr in _w.projectiles:
		if pr.team == 1 and not pr.has_meta(&"rn_of"):
			pr.set_meta(&"rn_of", _thrower(pr))


func _thrower(pr: Projectile) -> StringName:
	var best := &"?"
	var bd := 90.0
	for e in _w.enemies:
		if e.position.distance_to(pr.position) < bd:
			bd = e.position.distance_to(pr.position)
			best = e.kind
	return best


## One step of the world with him on the run. `heal`: nothing is ever over.
func _run(heal: bool) -> void:
	if _how == "bot":
		G.bot_node._process(STEP)
	else:
		_steer()
	var hp := _p.hp
	_w._step(STEP)
	_t += G.dt
	_count()
	if not heal:
		return
	_taken += maxf(0.0, hp - _p.hp)
	if _dead_at < 0.0 and _taken >= _p.max_hp:
		_dead_at = _t
	_p.hp = _p.max_hp
	for e in _w.enemies:
		if not e.dead:
			e.hp = e.max_hp


func _sum(d: Dictionary) -> int:
	var n := 0
	for k: StringName in d:
		n += int(d[k])
	return n


func _row(hits: int, shots: int, sec: float) -> String:
	return "%3d/%-3d %.2f (%4.1f)" % [hits, shots, float(hits) / maxf(float(shots), 1.0), float(hits) * 60.0 / maxf(sec, 0.1)]


# --- every kind for itself -----------------------------------------------------------------------------------

func _kinds() -> Array:
	var all: Array = EnemyDB.DATA.keys().filter(func(k: StringName) -> bool: return EnemyDB.exists(k) and not EnemyDB.DATA[k].get("boss", false))
	if G.args.has("rn-only"):
		var some := String(G.args["rn-only"]).split(",")
		all = all.filter(func(k: StringName) -> bool: return String(k) in some)
	return all


## A squad of `kind` round the middle of the court, on its feet and awake.
func _squad(kind: StringName, stage: int) -> void:
	_w.clear_all()
	_d.phase = Director.Phase.IDLE             # nobody else comes, nothing ends
	_d.wave = 0
	_w.set_stage(stage)
	_w.frenzy = false
	_p.job.combo_len = 0
	_p.cd_skill.start(1.0e6)
	_p.position = Vector2(0.0, Cfg.ARENA.get_center().y + 205.0)
	_p.vel = Vector2.ZERO
	_p.push = Vector2.ZERO
	_p.stun_t = 0.0
	_p.invuln_until = 0.0
	_p.mercy_until = 0.0
	_p.input_locked = false
	G.rng.seed = 5
	for i in int(SQUAD.get(kind, 3)):
		_one(kind, i)


func _one(kind: StringName, i: int) -> void:
	var n := int(SQUAD.get(kind, 3))
	var at := Vector2((float(i) - float(n - 1) * 0.5) * 105.0, Cfg.ARENA.get_center().y - 150.0 - 40.0 * float(i % 2))
	var e := _w.spawn_enemy(kind, at, {"instant": true, "hp": 1.0e6, "squad": 1})
	e.seed_id = 11 + i * 7


func _kind_run(kind: StringName, how: String, speed: float, stage: int, sec: float) -> Array:
	_squad(kind, stage)
	_begin(how, speed)
	var t0 := G.t
	var slap := 0.0
	var frames := 0
	while G.t - t0 < sec:
		_run(true)
		frames += 1
		if frames % 240 == 0:
			await get_tree().process_frame
		if kind == &"cactus" and G.t >= slap:          # (it only ever answers blows)
			slap = G.t + 0.45
			for e in _w.enemies:
				if e.position.distance_to(_p.position) < 130.0:
					var h := Hit.make(&"basic", 0.0, &"light")
					h.amount = 1.0
					h.origin = _p.position
					_w.hit_one(e, h)
					break
		var up := 0
		for e in _w.enemies:
			up += 1 if not e.dead and e.kind == kind else 0
		if up < int(SQUAD.get(kind, 3)) and frames % 60 == 0:      # (a bomber blows itself up: the next one)
			_one(kind, up)
	return [_sum(_hits), _sum(_shots)]           # (a hen's with those of her chicks)


## How often a kind strikes while he stands there (`out` = ""), leaves for the middle of each of its attacks ("wind") or until each blow has
## come down ("blow"): [warnings that went off, warnings taken back].
func _strikes(kind: StringName, out: String, sec: float) -> Array:
	_squad(kind, 20)
	_begin("", 250.0)
	var home := Cfg.ARENA.get_center() + Vector2(0.0, 40.0)
	var t0 := G.t
	var slap := 0.0
	var gone := 0.0                              # since when he is away (0: he is there)
	var seen := {}
	var lost := 0
	var at_it := false
	var frames := 0
	while G.t - t0 < sec:
		var who: Enemy = null
		for e in _w.enemies:
			if not e.dead and e.kind == kind and e.state != &"idle" and e.state != &"spawn" and (e.token or e.mid_attack()):
				who = e
		var up := _w.telegraphs.any(func(t: Telegraph) -> bool: return not t.fired and not t.cancelled)
		if out != "" and gone == 0.0 and who != null and not at_it and (up or who.st > 0.1):
			gone = G.t
			at_it = true
		elif gone > 0.0 and (G.t - gone > 0.3 if out == "wind" else not up and G.t - gone > 0.3):
			gone = 0.0
		if who == null and not up:
			at_it = false
		_p.position = home
		if gone > 0.0:
			var e := who if who != null else _w.nearest_enemy(home, 2000.0)
			var off := -1.0 if e != null and e.position.y > home.y else 1.0
			_p.position = Vector2(230.0 if e != null and e.position.x < 0.0 else -230.0, home.y + 330.0 * off)
		_p.vel = Vector2.ZERO
		_p.push = Vector2.ZERO
		_run(true)
		for t in _w.telegraphs:
			if t.cancelled and not seen.has(t):
				seen[t] = true
				lost += 1
		frames += 1
		if frames % 240 == 0:
			await get_tree().process_frame
		if kind == &"cactus" and G.t >= slap:
			slap = G.t + 0.45
			for e in _w.enemies:
				if e.position.distance_to(_p.position) < 130.0:
					var h := Hit.make(&"basic", 0.0, &"light")
					h.amount = 1.0
					h.origin = _p.position
					_w.hit_one(e, h)
					break
		var n := 0
		for e in _w.enemies:
			n += 1 if not e.dead and e.kind == kind else 0
		if n < int(SQUAD.get(kind, 3)) and frames % 60 == 0:
			_one(kind, n)
	return [_sum(_shots), lost]


func _rn_leave() -> void:
	var sec := float(G.args.get("rn-sec", "24"))
	for kind: StringName in _kinds():
		var stays: Array = await _strikes(kind, "", sec)
		var wind: Array = await _strikes(kind, "wind", sec)
		var blow: Array = await _strikes(kind, "blow", sec)
		_yes("leave %s" % kind, "no warning is taken back (%d, %d)" % [wind[1], blow[1]], wind[1] == 0 and blow[1] == 0)
		_yes("leave %s" % kind, "nobody starts all over: %d blows in %.0f s if he stays, %d if he leaves and is back before the blow, %d if after it"
			% [stays[0], sec, wind[0], blow[0]], float(wind[0]) >= float(stays[0]) * LEAVE_LEAST and float(blow[0]) >= float(stays[0]) * LEAVE_LEAST)


## Everything that aims ahead stands on this: where they think he will be, against where he is then.
func _rn_aim() -> void:
	for sp: String in _list("rn-speed", [250, 300, 350]):
		for how: String in _list("rn-how", HOWS):
			_squad(&"slime", 20)
			_begin(how, float(sp))
			var line := "RN aim %s %-6s" % [sp, how]
			var secs := [0.5, 1.0, 1.5]
			var said: Array = [[], [], []]
			var off: Array = [[], [], []]
			for i in 1500:
				_run(true)
				if i == 1:
					for e in _w.enemies:
						e.no_token_until = 1.0e9          # (nobody shoves him)
				for k in 3:
					said[k].append(_w.hero_at(secs[k]))
					var n := int(float(secs[k]) / STEP)
					if i >= 60 + n:
						off[k].append((said[k][i - n] as Vector2).distance_to(_p.position))
			for k in 3:
				(off[k] as Array).sort()
				line += "   %.1f s: %3.0f %3.0f" % [secs[k], off[k][off[k].size() / 2], off[k][off[k].size() * 9 / 10]]
			print(line)
			await get_tree().process_frame


func _rn_kinds() -> void:
	var stage := int(G.args.get("rn-stage", "20"))
	var sec := float(G.args.get("rn-sec", "40"))
	var hows := _list("rn-how", HOWS)
	var speeds := _list("rn-speed", [250, 300, 350])
	print("RN kinds at stage %d (heat %.0f), %.0f s each: hits/attacks share (hits a minute)" % [stage, Land.heat_at(stage), sec])
	for kind: StringName in _kinds():
		for sp: String in speeds:
			var line := "RN %-9s %s" % [kind, sp]
			var h := 0
			var s := 0
			for how: String in hows:
				var r: Array = await _kind_run(kind, how, float(sp), stage, sec)
				h += int(r[0])
				s += int(r[1])
				line += "  %s %s" % [how, _row(r[0], r[1], sec)]
			print(line, "  ALL ", _row(h, s, sec * float(hows.size())))


# --- real rounds -----------------------------------------------------------------------------------------------

func _open(land: int, stage: int) -> void:
	Land.set_cur(land)
	G.args["autopick"] = "0.05"
	_d.start_job = StringName(String(G.args.get("job", "knight")))
	_d.start_stage = stage
	_d.start_run()
	_w.set_process(false)
	_w.time_scale = 1.0
	if G.bot_node != null:
		G.bot_node.process_mode = Node.PROCESS_MODE_DISABLED
		G.bot_node.call(&"rewind")
	for i in 1500:
		if _d.phase == Director.Phase.FIGHT:
			break
		_w._step(STEP)


## The whole crowd of a round, one wave after the other whether or not anybody fell, against somebody who only runs.
func _stage_run(land: int, stage: int, how: String, speed: float, sec: float) -> void:
	_open(land, stage)
	_p.job.combo_len = 0
	_p.cd_skill.start(1.0e6)
	_begin(how, speed)
	var frames := 0
	while _t < sec:
		_run(true)
		_p.input_locked = false
		frames += 1
		if frames % 240 == 0:
			await get_tree().process_frame


func _rn_stages() -> void:
	var sec := float(G.args.get("rn-sec", "60"))
	print("RN rounds, nobody falls, %.0f s each: hits/attacks share (hits a minute), dead = when that would have been the end" % sec)
	for land: String in _list("rn-lands", [1, 2]):
		for stage: String in _list("rn-at", [6, 12, 20, 30, 42]):
			for sp: String in _list("rn-speed", [300]):
				for how: String in _list("rn-how", HOWS):
					await _stage_run(int(land), int(stage), how, float(sp), sec)
					print("RN land %s stage %2s %s %-6s %s  dead %s  %s" % [land, stage, sp, how, _row(_sum(_hits), _sum(_shots), _t),
						"%.0f s" % _dead_at if _dead_at >= 0.0 else "never", _per_kind()])


func _per_kind() -> String:
	var out := PackedStringArray()
	for k: StringName in _shots:
		out.append("%s %d/%d" % [k, int(_hits.get(k, 0)), int(_shots[k])])
	for k: StringName in _hits:
		if not _shots.has(k):
			out.append("%s %d/-" % [k, int(_hits[k])])
	return ", ".join(out)


## As it is played: he strikes what comes into his reach while he runs, and nobody is healed.
func _rn_fights() -> void:
	print("RN rounds as they are played: hits/attacks share (hits a minute), and how it ended")
	for land: String in _list("rn-lands", [1, 2]):
		for stage: String in _list("rn-at", [6, 12, 20, 30, 42]):
			for sp: String in _list("rn-speed", [300]):
				for how: String in _list("rn-how", HOWS):
					_open(int(land), int(stage))
					_begin(how, float(sp))
					var frames := 0
					while not _p.dead and _d.phase == Director.Phase.FIGHT and _t < 125.0:
						_run(false)
						_pace()
						frames += 1
						if frames % 240 == 0:
							await get_tree().process_frame
					print("RN land %s stage %2s %s %-6s %s  %s after %.0f s, %.0f%% health" % [land, stage, sp, how, _row(_sum(_hits), _sum(_shots), _t),
						"fell" if _p.dead else "won", _t, 100.0 * _p.hp / _p.max_hp])
