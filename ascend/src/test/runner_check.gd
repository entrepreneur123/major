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
##                 back only after it; then he goes in and out all the time. No warning may be taken back for that, and nobody may have to start all over: as many blows as before
##   --rn=calm     HOW IT LOOKS that they head him off: in real rounds nobody turns to and fro on his way (quick turns, per body and second), and
##                 a warning that aims ahead of him swings, it never jumps (the most it moved in one step), and lies still before it goes off
##   --rn=look     pictures (--gfx, --rn-out=DIR): six moments of a round (--rn-lands, --rn-at) or of a squad (--rn-only) against a runner,
##                 --rn-at-t=8 seconds in, one every --rn-gap=15 steps
##   --rn=check    what must stay true of all this (CHECK_SUM): --rn=law (what the first rounds teach, how his way is read, and calm), --rn=reach (every
##                 kind gets at somebody who just runs, and at one who reads the warnings far less), --rn=rounds (just running is the end of him)
##   --rn-from=0 --rn-n=10   only some of the kinds, for splitting the long ones
##   --rn-speed=250,300,350   --rn-how=circle,walls,line,pack,bot   --rn-sec=40
## A number of attacks counts warnings that came up together as one, and only those that went off. A hit is a blow that landed
## (a puddle's bites are not counted). Prints RN lines: hits / attacks, and in brackets hits a minute.

const STEP := 1.0 / 60.0
const ALONE := {&"band": 2, &"train": 5}      # --rn=leave looks at one of them at a time, or as few as it takes
const STEP_OUT := 200.0             # so far he goes who goes in and out all the time
const LEAVE_LEAST := 0.7             # so much of its blows a kind keeps against somebody who walks out of its reach and in again
const REACH := 5.0                  # --rn=reach: every kind lands at least one blow in so many on somebody who just runs
const CLOSE: Array[StringName] = [&"cactus", &"bannerman", &"thief"]      # who keeps to the walls hardly ever meets them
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
		"twitch":
			v = Vector2(1.0 if G.ticks % 12 < 6 else -1.0, 0.0)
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
		if (e.lane_on or e.thorn_r > 0.0) and e.position.distance_to(_p.position) < bd:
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


const TOUGH := 1.0e6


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
			e.max_hp = maxf(e.max_hp, TOUGH)          # (an augment of his fells one in a single blow otherwise)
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
	var from := int(G.args.get("rn-from", "0"))
	return all.slice(from, from + int(G.args.get("rn-n", "99")))


## A squad of `kind` round the middle of the court, on its feet and awake.
func _squad(kind: StringName, stage: int, count: int = 0) -> void:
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
	for i in (count if count > 0 else int(SQUAD.get(kind, 3))):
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
## come down ("blow"), or goes in and out all the time ("beat"): [warnings that went off, warnings taken back].
func _strikes(kind: StringName, out: String, sec: float) -> Array:
	var many := int(ALONE.get(kind, 1))
	_squad(kind, 20, many)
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
		if out == "beat":
			gone = G.t if fposmod(G.t - t0, 1.3) > 0.8 else 0.0
		elif out != "" and gone == 0.0 and who != null and not at_it and (up or who.st > 0.1):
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
			_p.position = Mx.clamp_to_rect(Vector2(230.0 if e != null and e.position.x < 0.0 else -230.0, home.y + 330.0 * off), Cfg.ARENA, Cfg.ARENA_PAD)
			if out == "beat":
				_p.position = home + (_p.position - home).normalized() * STEP_OUT
		_p.vel = Vector2.ZERO
		_p.push = Vector2.ZERO
		var put := _p.position
		_run(true)
		if _p.position.distance_to(put) > 60.0:      # (a fox has changed places with him: that is where he stands now)
			home = _p.position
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
		if n < many and frames % 60 == 0:
			_one(kind, n)
	return [_sum(_shots), lost]


func _rn_leave() -> void:
	var sec := float(G.args.get("rn-sec", "24"))
	for kind: StringName in _kinds():
		var stays: Array = await _strikes(kind, "", sec)
		var long := sec
		if int(stays[0]) < 10:                  # (too few to tell anything)
			long = sec * 2.0
			stays = await _strikes(kind, "", long)
		var wind: Array = await _strikes(kind, "wind", long)
		var blow: Array = await _strikes(kind, "blow", long)
		var beat: Array = await _strikes(kind, "beat", long)
		_yes("leave %s" % kind, "no warning is taken back (%d, %d, %d)" % [wind[1], blow[1], beat[1]], wind[1] + blow[1] + beat[1] == 0)
		_yes("leave %s" % kind, "nobody starts all over: %d blows in %.0f s if he stays, %d if he leaves and is back before the blow, %d if after it, %d if he goes in and out"
			% [stays[0], long, wind[0], blow[0], beat[0]], float(mini(wind[0], mini(blow[0], beat[0]))) >= float(stays[0]) * LEAVE_LEAST)


func _rn_check() -> void:
	await _rn_law()
	await _rn_reach()
	await _rn_rounds()


func _rn_law() -> void:
	# how many blows go ahead of him, by heat; and how much of the way over to him is cut off
	_squad(&"grunt", 20)
	var e: Enemy = _w.enemies[0]
	var heat := _w.heat
	for row: Array in [[1.0, 0.0, 0.0], [Enemy.SMART_FROM - 0.1, 0.0, 0.0], [Enemy.SMART_FROM, 0.28, 0.4], [7.0, 0.5, 0.7], [Enemy.AHEAD_FULL, 0.8, 0.9], [40.0, 0.8, 0.9]]:
		_w.heat = row[0]
		var n := 0
		for i in 200:
			e.turns = i
			n += 1 if e.ahead() else 0
		_yes("law", "at heat %.1f %d of 200 blows go ahead of him" % [row[0], n], n >= int(200.0 * float(row[1])) and n <= int(200.0 * float(row[2])))
	_w.heat = 1.0
	_yes("law", "in the first round only %.0f %% of the way over to him is cut off" % (100.0 * e.cut()), is_equal_approx(e.cut(), Enemy.CUT_FEW))
	_w.heat = heat
	_yes("law", "later all of it", is_equal_approx(e.cut(), 1.0))
	# where they think he will be: standing or twitching he is where he is, on a round he is waited for on it
	for row: Array in [["stand", 0.0, 2.0], ["twitch", 300.0, 40.0], ["circle", 250.0, 45.0], ["circle", 350.0, 60.0], ["walls", 300.0, 90.0]]:
		_squad(&"slime", 20)
		_w.clear_all()                       # (nobody is there to shove him)
		_begin(row[0], maxf(float(row[1]), 200.0))
		var said: Array[Vector2] = []
		var off: Array[float] = []
		for i in 700:
			_run(true)
			said.append(_w.hero_at(1.0))
			if i >= 120:
				off.append(said[i - 60].distance_to(_p.position))
		off.sort()
		_yes("law", "%s at %.0f px/s: a second ahead they are %.0f px off (at most %.0f)" % [row[0], row[1], off[off.size() / 2], row[2]], off[off.size() / 2] <= float(row[2]))
	await _rn_calm()


const NEARER: Array[StringName] = [&"drum", &"copycat", &"porcupine", &"tape", &"beaver", &"spider"]


func _rn_reach() -> void:
	var sec := float(G.args.get("rn-sec", "24"))
	var ran := [0, 0]
	var read := [0, 0]
	for kind: StringName in _kinds():
		var a: Array = await _kind_run(kind, "circle", 300.0, 20, sec)
		var b: Array = await _kind_run(kind, "pack" if kind in CLOSE else "walls", 300.0, 20, sec)
		var c: Array = await _kind_run(kind, "bot", 300.0, 20, sec)
		var hits: int = a[0] + b[0]
		var shots: int = a[1] + b[1]
		ran = [ran[0] + hits, ran[1] + shots]
		read = [read[0] + int(c[0]), read[1] + int(c[1])]
		_yes("reach %s" % kind, "it gets at somebody who just runs: %d of %d blows landed in %.0f s (one in %.0f at least)" % [hits, shots, sec * 2.0, REACH],
			shots >= 2 and float(hits) * REACH >= float(shots))
	# (those that burn by touch or put something in his way are there to get at who is careful, too: two thirds as often at most)
	var least := 1.5 if _kinds().any(func(k: StringName) -> bool: return k in NEARER) else 2.0
	_yes("reach", "who runs is hit by %d of %d, who reads the warnings by %d of %d: 1 / %.1f as often at most" % [ran[0], ran[1], read[0], read[1], least],
		least * float(read[0]) / maxf(float(read[1]), 1.0) <= float(ran[0]) / maxf(float(ran[1]), 1.0))


const QUICK := 0.25                 # seconds: whoever turns round again within that turns to and fro
const QUICK_MOST := 0.12            # so many of those per second a kind may make (when they turned to wherever they walked: shield .66, grunt .30)
const LIES_STILL := {&"slinger": 0.2, &"sniper": 0.65, &"mole": 0.5}      # seconds from its lock to the blow, as their scripts and texts have it


func _rn_calm() -> void:
	var by := {}                        # kind -> [seconds of its bodies, quick turns]
	var led := {}                       # kind -> [warnings that aimed ahead, the most one moved in a step (degrees or px), the shortest it lay still, ... that went back onto him]
	var backs := 0
	# (the last word: every now and then the read of his pace is gone, as it is when he comes back into a run he left)
	for row: Array in [[1, 9, "walls", 0], [1, 14, "line", 0], [1, 29, "circle", 40], [1, 40, "walls", 0], [1, 44, "line", 0], [2, 34, "walls", 50], [2, 14, "circle", 0]]:
		await _open(row[0], row[1])
		_p.job.combo_len = 0
		_p.cd_skill.start(1.0e6)
		_begin(row[2], 300.0)
		var face := {}                  # instance id -> [facing, when it last turned]
		var aim := {}                   # Telegraph -> [dir, pos, since when it has lain still, whether it went back]
		var frames := 0
		while _t < float(G.args.get("rn-sec", "30")):
			_run(true)
			_p.input_locked = false
			frames += 1
			if int(row[3]) > 0 and frames % int(row[3]) == 0:
				_w.hero_v = Vector2.ZERO
				_w.hero_w = 0.0
			if frames % 240 == 0:
				await get_tree().process_frame
			for e in _w.enemies:
				if e.dead or e.posted or e.state == &"spawn":
					continue
				var r: Array = by.get_or_add(e.kind, [0.0, 0])
				r[0] += G.dt
				var a: Array = face.get_or_add(e.get_instance_id(), [e.facing, -9.0])
				if int(a[0]) != e.facing:
					r[1] += 1 if G.t - float(a[1]) < QUICK else 0
					a[0] = e.facing
					a[1] = G.t
			for t in _w.telegraphs:
				if t.cancelled or (t.lead <= 0.0 and not aim.has(t)):
					continue
				if not aim.has(t):
					aim[t] = [t.dir, t.pos, G.t, false]
					var n: Array = led.get_or_add(t.by, [0, 0.0, INF, 0])
					n[0] += 1
				var a: Array = aim[t]
				var r: Array = led[t.by]
				var moved := rad_to_deg(absf((a[0] as Vector2).angle_to(t.dir))) if t.track_mode == 2 else t.pos.distance_to(a[1])
				if not t.fired and moved > 0.01:
					r[1] = maxf(r[1], moved)
					a[2] = G.t
				if t.back > 0.0 and not a[3]:
					a[3] = true
					r[3] += 1
				if t.fired:
					r[2] = minf(r[2], G.t - float(a[2]))
					aim.erase(t)
				else:
					a[0] = t.dir
					a[1] = t.pos
	for k: StringName in by:
		if float(by[k][0]) >= 30.0:
			_yes("calm %s" % k, "%.2f times a second it turns round and back again at once (%.2f at most)" % [by[k][1] / by[k][0], QUICK_MOST], by[k][1] / by[k][0] <= QUICK_MOST)
	for k: StringName in LIES_STILL:
		var r: Array = led.get(k, [0, 0.0, 0.0, 0])
		backs += int(r[3])
		_yes("calm %s" % k, "%d warnings ahead of him, %d of them went back onto him: %.0f %s in one step at most, still for %.2f s at least"
			% [r[0], r[3], r[1], "px" if k == &"mole" else "degrees", r[2]], r[0] >= 5 and r[1] <= (60.0 if k == &"mole" else 17.0) and r[2] >= LIES_STILL[k] - 0.035)
	_yes("calm", "%d of them had to go back onto him (3 at least, or this has not looked at them)" % backs, backs >= 3)


## Rounds, as they stand, against somebody who runs a circle and strikes nobody: they are the end of him long before the time is up,
## and one of four or five of their blows finds him (measured: .25 to .37).
func _rn_rounds() -> void:
	for row: Array in [[1, 12, 90.0], [1, 20, 80.0], [1, 30, 60.0], [2, 12, 90.0], [2, 20, 80.0]]:
		await _stage_run(row[0], row[1], "circle", 300.0, float(row[2]))
		_yes("rounds", "land %d stage %d: %d of %d blows land on who just runs (one in 5 at least), after %.0f s they would have been the end of him (%.0f at most)"
			% [row[0], row[1], _sum(_hits), _sum(_shots), _dead_at, row[2]], _dead_at >= 0.0 and 5 * _sum(_hits) >= _sum(_shots))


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
	_w.clear_all()
	await get_tree().process_frame             # (nobody of the round before is drawn once more by the new clock)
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
	await _open(land, stage)
	_p.job.combo_len = 0
	_p.cd_skill.start(1.0e6)
	_begin(how, speed)
	var frames := 0
	while _t < sec:
		_run(true)
		_p.input_locked = false
		frames += 1
		if frames % 600 == 0 and G.args.has("rn-ask"):
			var st := {}
			for e in _w.enemies:
				var k := "%s:%s%s" % [e.kind, e.state, "" if not e.token else "*"]
				st[k] = int(st.get(k, 0)) + 1
			print("ASK %.0f s alive %d out %d gap %.2f heat %.0f ask %s  %s" % [_t, _w.alive_count(), _w._out, _w.token_gap(), _w.heat, _w.ask_stats, st])
			_w.ask_stats.fill(0)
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


func _rn_look() -> void:
	RenderingServer.render_loop_enabled = false
	var kinds := _kinds() if G.args.has("rn-only") else [&""]
	for how: String in _list("rn-how", ["circle"]):
		for land: String in _list("rn-lands", [1]):
			for stage: String in _list("rn-at", [20]):
				for kind: StringName in kinds:
					if kind == &"":
						await _open(int(land), int(stage))
						_p.job.combo_len = 0
						_p.cd_skill.start(1.0e6)
					else:
						_squad(kind, int(stage))
					_begin(how, 300.0)
					while _t < float(G.args.get("rn-at-t", "8")):
						_run(true)
						_p.input_locked = false
					var sheet: Image = null
					for i in 6:
						for k in int(G.args.get("rn-gap", "15")):
							_run(true)
						RenderingServer.render_loop_enabled = true
						await RenderingServer.frame_post_draw
						RenderingServer.render_loop_enabled = false
						var img := get_viewport().get_texture().get_image()
						img.convert(Image.FORMAT_RGB8)
						if sheet == null:
							sheet = Image.create(img.get_width() * 3, img.get_height() * 2, false, Image.FORMAT_RGB8)
						sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(img.get_width() * (i % 3), img.get_height() * (i / 3)))
					var to := "%s/look_%s_%s_%s.png" % [String(G.args.get("rn-out", "user://")), kind if kind != &"" else StringName("land" + land), stage, how]
					print("RN look %s err=%d" % [to, sheet.save_png(to)])
	RenderingServer.render_loop_enabled = true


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
					await _open(int(land), int(stage))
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
