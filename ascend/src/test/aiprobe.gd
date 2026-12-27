extends Node
## Test tool (--tool=aiprobe): HOW DO THE ENEMIES FIGHT? Measured round by round, in a real run
## (use with --bot; the numbers are world seconds, so --fixed --fast=N does not change them).
## Prints one line when a round ends, and one for the running round when the game quits:
##
##   AIP {"stage": N (0 = the warm-up), "job", "seed", "skill",
##     "t"            seconds of fight measured (warm-up / intro / fight phases, the hero alive),
##     "t3"           ... of them with at least three regular enemies IN THE FIGHT (released from their post),
##     "t3r"          ... of them with at least three regular enemies IN REACH (see REACH below),
##     "starts"       attacks started by regular enemies (a new warning shape of theirs; a mortar salvo = 1),
##     "fired"        ... of them that were carried through (the warning ran out and the attack came; the
##                    rest were knocked out of the enemy's hands by a hit, a stun or its death).
##                    A mortar salvo is counted as carried through when it starts,
##     "per10"        ... per 10 s of fight,
##     "per_enemy10"  ... per 10 s of one enemy's time in the fight (starts / enemy-seconds x 10),
##     "gap3r"        seconds between two attack starts while at least three are in reach (t3r / starts in it),
##     "max_wind"     most regular enemies in a wind-up at the same moment,   "wind_t": seconds with 0, 1, .. 6+ of them,
##     "max_warn"     most warnings on the ground at once (telegraphs not yet fired + shockwave rings),
##     "quiet_max"    the longest stretch with NO warning on the ground while at least three are in the fight,
##     "quiet_share"  share of t3 without any warning,
##     "trap_starts"  wind-ups that began with NO walkable way out for the hero (Escape.routes: 16 straight
##                    walks at the base walk speed from where he stood + standing still, everything on the
##                    ground counted),
##     "trap_teles"   warnings that FIRED without the hero ever having had a way out while they were on
##                    (checked when they appear and ten times a second): the unfair ones,
##     "trap_hits"    hits the hero took from such an attack,
##     "noway_share"  share of the 10 Hz samples with a warning on in which there was no way out LEFT
##                    (this one also counts the moments the hero himself stayed too long),
##     "hits", "dmg", "dmg_by_kind" {kind: damage}  (kind as the bot attributes it),
##     "kinds": {kind: {"n" bodies seen, "fight_s", "reach_s" (enemy-seconds), "starts",
##        "atk"   share of reach_s spent attacking (wind-up .. strike),
##        "rec"   share spent in its own recovery / cooldown / flinch,
##        "wait"  share spent READY and not attacking (whatever it does meanwhile),
##        "idle"  share spent ready, not attacking and with no purposeful move going (Enemy.intent, where
##                the build has it; without it idle = wait)  <- THE "idle in reach" number,
##        "still" share spent ready, not attacking and slower than 25 px/s (literally standing),
##        "run_mean", "run_max"  how long one stretch of idle lasts (seconds)}}}
##
## --aip-tune=HP,DMG,TEMPO,SPEED,SLOTS   set the five difficulty dials (Tune.apply) before the run, to
##               see what a harder mode does to the pace (e.g. --aip-tune=1.45,1.25,0.7,1.1,1).
## --aip-bench   the crowd cannot die (every regular enemy is healed each step) and the hero cannot
##               either: a round then never ends, so the pace of a FULL crowd can be read off cleanly.
##               Use with --stage=N --quit-after=SEC (the round turns frantic after 55 s: stop before).
##
## IN REACH = close enough to start its own attack within about half a second (melee: its attack
## range plus a few steps; ranged: inside its firing band and on screen), see REACH / _in_reach().
## READY = not flinching, not stunned, not in its own recovery state and off its own cooldown.

const REACH := {
	&"slime": 150.0, &"grunt": 150.0, &"mite": 150.0, &"bomber": 170.0, &"shield": 125.0, &"splitter": 140.0,
	&"bannerman": 96.0, &"brute": 190.0, &"slinger": 460.0, &"charger": 450.0, &"stalker": 400.0,
	&"sniper": 660.0, &"shaman": 9999.0, &"mortar": 9999.0,
	&"gnat": 150.0, &"pigeon": 255.0, &"hen": 150.0, &"chick": 140.0, &"frog": 246.0, &"sneezer": 168.0, &"thief": 130.0,
	&"roller": 430.0, &"crab": 190.0, &"roly": 150.0, &"drummer": 150.0, &"sumo": 150.0, &"cactus": 150.0, &"mole": 360.0,
	&"cloud": 460.0, &"squid": 460.0, &"bulb": 165.0, &"pinwheel": 205.0, &"healer": 460.0, &"band": 230.0,
	&"eye": 305.0, &"monkey": 460.0, &"train": 365.0,
}
const ATK := {
	&"slime": [&"windup", &"leap"], &"grunt": [&"windup", &"slash"], &"mite": [&"dart", &"windup"],
	&"slinger": [&"aim"], &"charger": [&"paw", &"charge"], &"bomber": [&"fuse"], &"shield": [&"windup", &"bash"],
	&"splitter": [&"swell"], &"shaman": [&"cast"], &"sniper": [&"aim"], &"stalker": [&"vanish", &"windup", &"slash"],
	&"mortar": [&"salvo"], &"bannerman": [&"windup", &"jab"], &"brute": [&"slam_wind", &"sweep_wind"],
	&"gnat": [&"aim", &"dart"], &"pigeon": [&"squat", &"fly"], &"hen": [&"rear", &"peck"], &"chick": [&"windup", &"dart"],
	&"frog": [&"gape"], &"sneezer": [&"inhale", &"choo"], &"thief": [&"windup", &"grab"], &"roller": [&"curl", &"roll"],
	&"crab": [&"windup"], &"roly": [&"windup", &"swing"], &"drummer": [&"lift", &"first", &"second"],
	&"sumo": [&"grab_wind", &"stomp_wind", &"hold", &"throw"], &"cactus": [&"swell"], &"mole": [&"under", &"burst"],
	&"cloud": [&"fill", &"storm"], &"squid": [&"swell", &"spit"], &"bulb": [&"glow", &"flash"], &"pinwheel": [&"blow"],
	&"healer": [&"aim", &"toss"], &"band": [&"heels", &"snap", &"sling"], &"eye": [&"glare"],
	&"monkey": [&"wind", &"wait", &"pull"], &"train": [&"whistle", &"rush", &"trip"],
}
const REC := {
	&"slime": [&"rest"], &"grunt": [&"recover"], &"mite": [&"hop", &"rest", &"thrown"], &"slinger": [&"throw", &"reload"],
	&"charger": [&"skid"], &"splitter": [&"flat"], &"shaman": [&"spent"], &"sniper": [&"recoil"],
	&"stalker": [&"exposed", &"hop"], &"bannerman": [&"recover"], &"brute": [&"recover"],
	&"mortar": [&"walk", &"deploy", &"pack"],
	&"gnat": [&"stuck", &"free"], &"pigeon": [&"pant"], &"hen": [&"sit", &"up"], &"frog": [&"stuck", &"gulp"],
	&"sneezer": [&"wipe"], &"thief": [&"flee", &"flop", &"pant"], &"roller": [&"belly", &"flip"], &"crab": [&"stuck"],
	&"roly": [&"down", &"flat", &"up"], &"drummer": [&"scratch"], &"sumo": [&"rest"], &"cactus": [&"bald"],
	&"mole": [&"stuck", &"climb"], &"cloud": [&"wrung"], &"squid": [&"empty"], &"bulb": [&"burnt", &"gone"],
	&"pinwheel": [&"loose"], &"healer": [&"rest", &"draw"], &"band": [&"sat"], &"eye": [&"wet"], &"monkey": [&"catch"],
	&"train": [&"heap", &"flat"],
}
const CD_VARS := {
	&"slinger": [&"_ready_at"], &"charger": [&"_cd_until"], &"shaman": [&"_cd_until"], &"sniper": [&"_ready_at"],
	&"stalker": [&"_next_at", &"_exposed_until"], &"mortar": [&"_next_salvo"], &"bannerman": [&"_jab_ready"],
	&"brute": [&"_next_at"], &"shield": [&"_down_until", &"_broken_until"],
	&"pigeon": [&"_next"], &"frog": [&"_next_at"], &"sneezer": [&"_next_at"], &"thief": [&"_next_at"], &"roller": [&"_cd_until"],
	&"crab": [&"_cd_until"], &"roly": [&"_cd_until"], &"drummer": [&"_next_at"], &"sumo": [&"_next_at"], &"cactus": [&"_next_at"],
	&"mole": [&"_next_at"], &"cloud": [&"_cd_until"], &"squid": [&"_cd_until"], &"bulb": [&"_next_at"], &"pinwheel": [&"_next_at"],
	&"healer": [&"_next_throw"], &"band": [&"_next_at"], &"eye": [&"_ready_at"], &"monkey": [&"_ready_at"], &"train": [&"_ready_at"],
}
const K_N := 0
const K_FIGHT := 1
const K_REACH := 2
const K_ATK := 3
const K_REC := 4
const K_WAIT := 5
const K_IDLE := 6
const K_STILL := 7
const K_STARTS := 8
const K_RUNS := 9
const K_RUN_SUM := 10
const K_RUN_MAX := 11
const K_FIRED := 12
const K_SIZE := 13
const SAMPLE_DT := 0.1


class Ticker extends Node2D:
	var dead: bool = false
	var fn: Callable
	func tick(dt: float) -> void:
		if fn.is_valid():
			fn.call(dt)


var _ticker: Ticker = null
var _hooked: bool = false
var _stage: int = -99
var _t: float = 0.0
var _t3: float = 0.0
var _t3r: float = 0.0
var _starts: int = 0
var _starts3r: int = 0
var _enemy_s: float = 0.0
var _wind_t := PackedFloat32Array()
var _max_wind: int = 0
var _max_warn: int = 0
var _quiet: float = 0.0
var _quiet_max: float = 0.0
var _quiet_t: float = 0.0
var _samples: int = 0
var _trap_samples: int = 0
var _trap_starts: int = 0
var _trap_hits: int = 0
var _hits: int = 0
var _dmg: float = 0.0
var _dmg_kind: Dictionary = {}
var _kinds: Dictionary = {}          # kind -> PackedFloat64Array (K_*)
var _seen: Dictionary = {}           # telegraph instance id -> 0 no way out so far, 1 it had one, 2 counted as a trap
var _tkind: Dictionary = {}          # telegraph instance id -> kind of the regular enemy that owns it (erased once it fired)
var _fired: int = 0
var _ask0: PackedInt32Array = PackedInt32Array()
var _gate0: int = 0
var _gate1: int = 0
var _trap_teles: int = 0
var _bench: bool = false
var _ebook: Dictionary = {}          # enemy instance id -> [last position, was in salvo, idle run seconds]
var _samp_t: float = 0.0
var _recent := PackedByteArray()     # the last samples: 1 = there was a way out
var _pending: Array = []             # hits waiting for the bot's attribution: [amount, unfair]
var _n_reach_now: int = 0
var _flushed_any: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wind_t.resize(7)
	_bench = G.args.has("aip-bench")
	var dials := String(G.args.get("aip-tune", "")).split(",", false)
	if dials.size() == 5:
		Tune.apply(float(dials[0]), float(dials[1]), float(dials[2]), float(dials[3]), int(dials[4]))
		print("AIP_TUNE hp=%s dmg=%s tempo=%s speed=%s slots=%d" % [Tune.hp, Tune.dmg, Tune.tempo, Tune.speed, Tune.slots])


func _process(_delta: float) -> void:
	var w := G.world
	if w == null:
		return
	if _ticker == null or not is_instance_valid(_ticker) or _ticker.is_queued_for_deletion():
		_ticker = Ticker.new()
		_ticker.fn = _tick
		w.add_extra(_ticker)


func _exit_tree() -> void:
	_flush()


func _reset(stage: int) -> void:
	_stage = stage
	_t = 0.0
	_t3 = 0.0
	_t3r = 0.0
	_starts = 0
	_starts3r = 0
	_enemy_s = 0.0
	_wind_t.fill(0.0)
	_max_wind = 0
	_max_warn = 0
	_quiet = 0.0
	_quiet_max = 0.0
	_quiet_t = 0.0
	_samples = 0
	_trap_samples = 0
	_trap_starts = 0
	_fired = 0
	_tkind = {}
	_trap_teles = 0
	_trap_hits = 0
	_hits = 0
	_dmg = 0.0
	_dmg_kind = {}
	_kinds = {}
	_seen = {}
	_ebook = {}
	_recent.clear()
	_pending.clear()


func _row(kind: StringName) -> PackedFloat64Array:
	if not _kinds.has(kind):
		var a := PackedFloat64Array()
		a.resize(K_SIZE)
		_kinds[kind] = a
	return _kinds[kind]


func _add(kind: StringName, col: int, v: float) -> void:
	var a := _row(kind)
	a[col] += v
	_kinds[kind] = a


func _tick(dt: float) -> void:
	var w := G.world
	var d := w.director
	var p := w.player
	if not _hooked:
		_hooked = true
		p.off_owner(&"aiprobe")
		p.on(&"hurt", _on_hurt, &"aiprobe")
	_settle_hits()
	var key := 0 if d.phase == Director.Phase.WARMUP else d.stage
	var fighting := d.phase == Director.Phase.WARMUP or d.phase == Director.Phase.INTRO or d.phase == Director.Phase.FIGHT
	if not fighting:
		return
	if key != _stage:
		_flush()
		_reset(key)
	if p.dead:
		return
	if _bench:
		p.hp = p.max_hp
		for b in w.enemies:
			if not b.dead and b.dying_t < 0.0 and not b.is_boss:
				b.hp = b.max_hp
	_t += dt
	# --- the bodies -------------------------------------------------------------------------------------
	var n_fight := 0
	var n_reach := 0
	var n_wind := 0
	var pp := p.position
	for e in w.enemies:
		if e.is_boss or e.dead or e.dying_t >= 0.0:
			continue
		var id := e.get_instance_id()
		var book: Array = _ebook.get(id, [])
		if book.is_empty():
			book = [e.position, false, 0.0]
			_ebook[id] = book
			_add(e.kind, K_N, 1.0)
		var last: Vector2 = book[0]
		var sp := e.position.distance_to(last) / maxf(dt, 0.0001)
		book[0] = e.position
		var winding := false
		for t in e.telegraphs:
			if not t.fired and not t.cancelled:
				winding = true
				break
		var salvo := e.kind == &"mortar" and e.state == &"salvo"
		if salvo and not bool(book[1]):
			_note_start(w, e.kind)
			_fired += 1
			_add(e.kind, K_FIRED, 1.0)
		book[1] = salvo
		if winding or salvo:
			n_wind += 1
		if e.state == &"spawn" or e.posted:
			continue
		n_fight += 1
		_add(e.kind, K_FIGHT, dt)
		var dist := e.position.distance_to(pp)
		if not _in_reach(w, e, dist):
			book[2] = 0.0
			continue
		n_reach += 1
		_add(e.kind, K_REACH, dt)
		var atk_states: Array = ATK.get(e.kind, [])
		if winding or salvo or e.state in atk_states:
			_add(e.kind, K_ATK, dt)
			_end_run(e.kind, book)
		elif _recovering(e):
			_add(e.kind, K_REC, dt)
			_end_run(e.kind, book)
		else:
			_add(e.kind, K_WAIT, dt)
			if sp < 25.0:
				_add(e.kind, K_STILL, dt)
			var intent: Variant = e.get(&"intent")
			if intent != null and StringName(intent) != &"" and StringName(intent) != &"wait":
				_end_run(e.kind, book)
			else:
				_add(e.kind, K_IDLE, dt)
				book[2] = float(book[2]) + dt
	_n_reach_now = n_reach
	_enemy_s += float(n_fight) * dt
	_wind_t[mini(n_wind, 6)] += dt
	_max_wind = maxi(_max_wind, n_wind)
	# --- the warnings -----------------------------------------------------------------------------------
	var warn := 0
	var danger := not w.rings.is_empty()
	for t in w.telegraphs:
		var tid := t.get_instance_id()
		if t.cancelled or t.fired:
			if t.fired and int(_seen.get(tid, 1)) == 0:
				_seen[tid] = 2
				_trap_teles += 1
			if t.fired and _tkind.has(tid):
				_fired += 1
				_add(_tkind[tid], K_FIRED, 1.0)
				_tkind.erase(tid)
			continue
		warn += 1
		if not _seen.has(tid):
			var ok := _way_out(w)
			_seen[tid] = 1 if ok else 0
			if t.owner != null and is_instance_valid(t.owner) and not t.owner.is_boss:
				_note_start(w, t.owner.kind)
				_tkind[tid] = t.owner.kind
				if not ok:
					_trap_starts += 1
	for ring in w.rings:
		if not bool(ring.done):
			warn += 1
	_max_warn = maxi(_max_warn, warn)
	if not danger:
		for pr in w.projectiles:
			if pr.team == 1 and not pr.dead and not pr.lob:
				danger = true
				break
	if not danger:
		for e2 in w.enemies:
			if e2.lane_on and not e2.dead:
				danger = true
				break
	if n_fight >= 3:
		_t3 += dt
		if warn == 0:
			_quiet += dt
			_quiet_t += dt
			_quiet_max = maxf(_quiet_max, _quiet)
		else:
			_quiet = 0.0
	else:
		_quiet = 0.0
	if n_reach >= 3:
		_t3r += dt
	_samp_t -= dt
	if _samp_t <= 0.0:
		_samp_t = SAMPLE_DT
		if warn > 0 or danger:
			var ok2 := _way_out(w)
			_samples += 1
			if not ok2:
				_trap_samples += 1
			else:
				for t2 in w.telegraphs:
					if not t2.cancelled and not t2.fired:
						_seen[t2.get_instance_id()] = 1
			_recent.append(1 if ok2 else 0)
			if _recent.size() > 16:
				_recent.remove_at(0)
		else:
			_recent.clear()


func _note_start(_w: World, kind: StringName) -> void:
	_starts += 1
	_add(kind, K_STARTS, 1.0)
	if _n_reach_now >= 3:
		_starts3r += 1


func _end_run(kind: StringName, book: Array) -> void:
	var run: float = book[2]
	if run <= 0.0:
		return
	book[2] = 0.0
	var a := _row(kind)
	a[K_RUNS] += 1.0
	a[K_RUN_SUM] += run
	a[K_RUN_MAX] = maxf(a[K_RUN_MAX], run)
	_kinds[kind] = a


## The truth, not the director's cautious version of it: the base walk speed, no reaction time, no margin.
func _way_out(w: World) -> bool:
	return Escape.routes(w, null, Escape.WALK, 0.0, 0.0) > 0 or Escape.stay


func _in_reach(w: World, e: Enemy, dist: float) -> bool:
	match e.kind:
		&"slinger":
			return dist <= 460.0 and w.on_screen(e.position, 30.0)
		&"charger":
			return dist <= 450.0 and w.on_screen(e.position, 30.0)
		&"shaman":
			return w.on_screen(e.position, 30.0)
		&"sniper":
			return dist >= 160.0 and dist <= 660.0 and w.on_screen(e.position, 24.0)
		&"mortar":
			return e.get(&"_deployed") == true and dist >= 170.0
	return dist <= float(REACH.get(e.kind, 150.0))


func _recovering(e: Enemy) -> bool:
	if e.stagger_t > 0.0 or e.stun_t > 0.0 or G.t < e.no_token_until:
		return true
	var rest: Variant = e.get(&"rest_until")
	if rest != null and G.t < float(rest):
		return true
	var rec_states: Array = REC.get(e.kind, [])
	if e.state in rec_states:
		return true
	var vars: Array = CD_VARS.get(e.kind, [])
	for v: StringName in vars:
		var until: Variant = e.get(v)
		if until != null and G.t < float(until):
			return true
	return false


## Player hook "hurt" (runs inside take_hit, while the world is still resolving the attack).
func _on_hurt(h: Hit) -> void:
	var w := G.world
	var unfair := false
	var found := false
	for t in w.telegraphs:
		if t.fired and t.after_t <= 0.0:
			var tid := t.get_instance_id()
			if _seen.has(tid):
				found = true
				if int(_seen[tid]) != 1:
					unfair = true
	if not found and _recent.size() >= 6:
		# a stone, a body down its lane, a shockwave: no warning shape to ask — was there a way out at any
		# moment of the last 1.6 s (a shockwave has to be left while its slam still winds up)?
		unfair = true
		for i in _recent.size():
			if _recent[i] == 1:
				unfair = false
				break
	_pending.append([h.amount, unfair])


func _settle_hits() -> void:
	if _pending.is_empty():
		return
	var kind := &"unknown"
	if G.bot_node != null:
		var k: Variant = G.bot_node.get(&"last_hurt_kind")
		if k != null:
			kind = StringName(k)
	for hit: Array in _pending:
		_hits += 1
		_dmg += float(hit[0])
		_dmg_kind[kind] = float(_dmg_kind.get(kind, 0.0)) + float(hit[0])
		if bool(hit[1]):
			_trap_hits += 1
	_pending.clear()


func _flush() -> void:
	if _stage < 0 or _t < 0.5:
		return
	_settle_hits()
	var kinds := {}
	for k: StringName in _kinds:
		var a: PackedFloat64Array = _kinds[k]
		var reach := maxf(a[K_REACH], 0.0001)
		kinds[String(k)] = {
			"n": int(a[K_N]), "fight_s": snappedf(a[K_FIGHT], 0.1), "reach_s": snappedf(a[K_REACH], 0.1), "starts": int(a[K_STARTS]), "fired": int(a[K_FIRED]),
			"atk": snappedf(a[K_ATK] / reach, 0.001), "rec": snappedf(a[K_REC] / reach, 0.001),
			"wait": snappedf(a[K_WAIT] / reach, 0.001), "idle": snappedf(a[K_IDLE] / reach, 0.001),
			"still": snappedf(a[K_STILL] / reach, 0.001),
			"run_mean": snappedf(a[K_RUN_SUM] / maxf(a[K_RUNS], 1.0), 0.01), "run_max": snappedf(a[K_RUN_MAX], 0.01),
		}
	var by_kind := {}
	for k2: StringName in _dmg_kind:
		by_kind[String(k2)] = snappedf(float(_dmg_kind[k2]), 0.1)
	var wind: Array = []
	for v in _wind_t:
		wind.append(snappedf(v, 0.1))
	var p := G.world.player
	var out := {
		"stage": _stage, "job": String(p.job.id) if p.job != null else "", "seed": G.seed_base,
		"skill": float(G.args.get("bot-skill", "0.7")),
		"t": snappedf(_t, 0.1), "t3": snappedf(_t3, 0.1), "t3r": snappedf(_t3r, 0.1),
		"starts": _starts, "fired": _fired, "per10": snappedf(float(_starts) / maxf(_t, 0.1) * 10.0, 0.01),
		"per_enemy10": snappedf(float(_starts) / maxf(_enemy_s, 0.1) * 10.0, 0.001),
		"gap3r": snappedf(_t3r / float(_starts3r), 0.01) if _starts3r > 0 else -1.0, "starts3r": _starts3r,
		"max_wind": _max_wind, "wind_t": wind, "max_warn": _max_warn,
		"quiet_max": snappedf(_quiet_max, 0.01), "quiet_share": snappedf(_quiet_t / maxf(_t3, 0.1), 0.001),
		"trap_starts": _trap_starts, "trap_teles": _trap_teles, "trap_hits": _trap_hits,
		"noway_share": snappedf(float(_trap_samples) / maxf(float(_samples), 1.0), 0.0001), "samples": _samples,
		"hits": _hits, "dmg": snappedf(_dmg, 0.1), "dmg_by_kind": by_kind, "kinds": kinds,
	}
	var asked: Variant = G.world.get(&"gate_asked")
	if asked != null:
		# the director's law (builds that have it): fairness checks made / refused since the last line
		out["gate_asked"] = int(asked) - _gate0
		out["gate_refused"] = int(G.world.get(&"gate_refused")) - _gate1
		_gate0 = int(asked)
		_gate1 = int(G.world.get(&"gate_refused"))
		var st: PackedInt32Array = G.world.get(&"ask_stats")
		var row: Array = []
		for i in st.size():
			row.append(st[i] - (_ask0[i] if i < _ask0.size() else 0))
		out["asks"] = row          # World.ask_stats since the last line
		_ask0 = st.duplicate()
	print("AIP ", JSON.stringify(out))
	_flushed_any = true
	_stage = -99
