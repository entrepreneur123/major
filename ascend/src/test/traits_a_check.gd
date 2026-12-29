extends Node
## Dev tool (--tool=traits_a_check): the job-only augments (전용 증강) of 사슬꾼 and 닌자, one by one, each number of
## its text against what the engine does. Every case is played twice, without the card and with it: a clean hero,
## the card through Deck.debug_card(), real bodies on the court, the job's own action. Usage:
##   --headless -- --tool=traits_a_check --play --nosave --noui --fixed --fast=4 --job=chain|ninja [--tc-only=heavy,long]
## Prints "CHECK ok|FAIL <id> <what>: expected .. got .." and at the end "CHECK_SUM ok=.. fail=..".
## With --gfx and --tc-strip=DIR [--tc-awake] it checks nothing and draws: one PNG per card, the same moments of
## the same action without the card (upper row) and with it (lower row).

const Chain := preload("res://src/jobs/chain.gd")
const Ninja := preload("res://src/jobs/ninja.gd")
const AT := Vector2(0.0, 200.0)       # where the hero stands

var _ok: int = 0
var _fail: int = 0
var _id: String = ""
var _job: StringName = &"chain"
var _hits: Array[Dictionary] = []      # {tag, src, amt (in units of atk), crit, e, t, d}
var _on: bool = false                 # this pass has the card


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	_job = StringName(String(G.args.get("job", "chain")))
	var only := String(G.args.get("tc-only", "")).split(",", false)
	var job := JobDB.create(_job)
	var all := job.traits()
	if G.args.has("tc-strip"):
		CELL = Vector2i.ONE * int(G.args.get("tc-cell", "430"))
		for t: Dictionary in all:
			_id = String(t.id)
			if only.is_empty() or _id in only:
				await _strip(String(G.args["tc-strip"]), G.args.has("tc-awake"))
		get_tree().quit()
		return
	_texts(all)
	for t: Dictionary in all:
		_id = String(t.id)
		if not only.is_empty() and not (_id in only):
			continue
		var fn := "_%s_%s" % [_job, _id]
		if not has_method(fn):
			_check("has a check", 1.0, 0.0, 0.0)
			continue
		for awake: bool in [false, true]:
			await call(fn, awake)
	if only.is_empty() or "resume" in only:
		await _resume_check(all)
	print("CHECK_SUM job=%s ok=%d fail=%d" % [_job, _ok, _fail])
	get_tree().quit()


## A run with three of the cards (one before the awakening, two after it, as they are really dealt) is left and
## picked up again through Director.resume_run(): the same cards, sheet, reach and hooks have to stand there.
func _resume_check(all: Array[Dictionary]) -> void:
	_id = "resume"
	for from in range(0, all.size(), 3):
		G.dir.to_title()
		var p := G.player
		var dir := G.dir
		var ids: Array = ["job:%s" % _job]
		var at: Array = [1]
		for i in 3:
			ids.append("trait:%s:%s" % [_job, all[(from + i) % all.size()].id])
			at.append([7, 15, 23][i])
			if i == 0:
				ids.append("awaken")
				at.append(10)
		for i in ids.size():
			if ids[i] == "awaken":
				p.job.awaken(p)
				p.awakened = true
				p.refresh_stats()
			else:
				dir._apply_card(dir.deck.debug_card(ids[i], p), at[i])
		var was := _state(p)
		dir.to_title()
		_check("%s: clean title in between" % ids[1], 0.0, float(p.job.traits_on.size()) if p.job != null else 0.0, 0.0)
		Save.run = {"land": Land.cur, "seed": G.seed_base, "stage": 24, "picks": ids, "pick_stage": at, "hand": [], "picked": true,
			"rerolls": 0, "hp": 1.0, "time": 100.0, "kills": 5, "combo": 9, "job": String(_job)}
		var back := dir.resume_run()
		_check("%s: the run comes back" % ids[1], 1.0, 1.0 if back else 0.0, 0.0)
		var now := _state(p)
		_check("%s %s %s: same hero" % [ids[1], ids[3], ids[4]], 1.0, 1.0 if was == now else 0.0, 0.0)
		if was != now:
			print("  was %s\n  now %s" % [was, now])
		Save.run = {}
	G.dir.to_title()


func _state(p: Player) -> String:
	var d := StatSheet.snapshot(p)
	var out := "awake=%s traits=%s reach=%.2f/%.2f hooks=" % [p.awakened, p.job.traits_on, p.job.engage_range, p.job.aim_range]
	var evs: Array = p._hooks.keys()
	evs.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))      # (which one was hooked first is not the hero's)
	for ev: StringName in evs:
		if not p._hooks[ev].is_empty():          # (what was hooked and taken off again leaves an empty list: nobody is called)
			out += "%s:%d " % [ev, p._hooks[ev].size()]
	for k in StatSheet.KEYS:
		out += "%s=%s " % [k, d[k]]
	return out


# --- tools ------------------------------------------------------------------------------------------------

func _check(what: String, want: float, got: float, tol: float = 0.01) -> void:
	var good := absf(want - got) <= tol
	if good:
		_ok += 1
	else:
		_fail += 1
	print("CHECK %s %s %s: expected %s got %s" % ["ok" if good else "FAIL", _id, what, snappedf(want, 0.001), snappedf(got, 0.001)])


func _texts(all: Array[Dictionary]) -> void:
	_id = "texts"
	_check("eight cards", 8.0, float(all.size()), 0.0)
	for t: Dictionary in all:
		if String(t.desc).length() > 30 or String(t.detail).length() > 170:
			_check("%s fits (%d / %d)" % [t.id, String(t.desc).length(), String(t.detail).length()], 1.0, 0.0, 0.0)
		if not (String(t.group) in ["공", "방", "유"]):
			_check("%s group" % t.id, 1.0, 0.0, 0.0)


## A clean hero with the job (and the card, when `on`), alone on an empty court. No crits unless asked for.
func _fresh(on: bool, awake: bool, locked: bool = true) -> Player:
	_on = on
	G.dir.to_title()
	var p := G.player
	G.dir.deck.debug_card("job:%s" % _job, p).apply.call(p)
	if on:
		# exactly what a resumed run does: the card again, by its id
		G.dir.deck.debug_card("trait:%s:%s" % [_job, _id], p).apply.call(p)
	if awake:
		var forms := p.job.awaken_forms()
		if not forms.is_empty():
			p.job.set_awaken_form(forms[0].id)
		p.job.awaken(p)
		p.awakened = true
	p.stats.add_base(&"crit", -float(p.stats.base[&"crit"]))
	p.refresh_stats()
	p.hp = p.max_hp
	p.position = AT
	p.facing = 1
	p.input_locked = locked
	Pad.reset()
	_hits.clear()
	p.on(&"hit", _note, &"check")
	return p


func _note(h: Hit, e: Enemy) -> void:
	_hits.append({"tag": h.tag, "src": h.src, "amt": h.amount / G.player.atk(), "crit": h.crit, "e": e, "t": G.t,
		"d": G.player.position.distance_to(e.position)})


## A body that stands there: `hp` far more than anything here deals unless given.
func _dummy(off: Vector2, hp: float = 900000.0, still: bool = true) -> Enemy:
	var e := G.world.spawn_enemy(&"grunt", AT + off, {"hp": 1.0, "instant": true})
	e.max_hp = hp
	e.hp = hp
	e.targetable = true
	e.set_state(&"idle")
	if still:
		e.stun_t = 999.0
	return e


func _wait(sec: float) -> void:
	var to := G.t + sec
	var guard := 0
	while G.t < to and guard < 20000:
		guard += 1
		await get_tree().process_frame


func _act(a: Dictionary) -> void:
	var p := G.player
	p.start_action(a)
	var guard := 0
	while p.acting() and guard < 20000:
		guard += 1
		await get_tree().process_frame


func _until(f: float) -> void:
	while G.player.acting() and G.player.act_frac() < f:
		await get_tree().process_frame


func _sum(tag: StringName, e: Enemy = null) -> float:
	var s := 0.0
	for h in _hits:
		if h.tag == tag and (e == null or h.e == e):
			s += float(h.amt)
	return s


func _count(tag: StringName, e: Enemy = null) -> int:
	var n := 0
	for h in _hits:
		if h.tag == tag and (e == null or h.e == e):
			n += 1
	return n


func _one(tag: StringName, e: Enemy) -> float:
	for h in _hits:
		if h.tag == tag and h.e == e:
			return float(h.amt)
	return 0.0


func _hurt(amount: float) -> float:
	var p := G.player
	p.invuln_until = 0.0
	p.shield = 0.0
	var before := p.hp
	var h := Hit.make(&"enemy", 0.0, &"medium")
	h.amount = amount
	h.origin = p.position + Vector2(40.0, 0.0)
	p.take_hit(h)
	return before - p.hp


func _tag(awake: bool) -> String:
	return " (awakened)" if awake else ""


# --- 사슬꾼 -------------------------------------------------------------------------------------------------

func _chain_brace(awake: bool) -> void:
	var lost := [0.0, 0.0, 0.0, 0.0]
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		p.start_action(p.job.skill(p))
		await _until(0.3)
		lost[2 if on else 0] = _hurt(20.0)
		await _until(0.66)
		lost[3 if on else 1] = _hurt(20.0)
		p.cancel_action()
	_check("damage taken while it winds up, share" + _tag(awake), 0.5, lost[2] / lost[0])
	_check("after the slam, share" + _tag(awake), 1.0, lost[3] / lost[1])


func _chain_long(awake: bool) -> void:
	var far := [0.0, 0.0]
	var storm := [0.0, 0.0]
	var starts := [0.0, 0.0]
	for on: bool in [false, true]:
		var k := 1 if on else 0
		var bodies: Array[Enemy] = []
		var p := _fresh(on, awake)
		p.position = Vector2(0.0, 420.0)          # (up the court: the only way with room for the long ones)
		_dummy(p.position + Vector2(0.0, -100.0) - AT)
		for i in 40:
			var a := deg_to_rad(-90.0 - 25.0 + 50.0 * float((i * 17) % 40) / 39.0)
			bodies.append(_dummy(p.position - AT + Vector2.from_angle(a) * (150.0 + 4.0 * float(i))))
		await _act(p.job.basic(p, 0))
		for h in _hits:
			if h.tag == &"chain_sweep":
				far[k] = maxf(far[k], float(h.d) - bodies[0].radius)
		p = _fresh(on, awake)
		bodies.clear()
		p.position = Vector2(0.0, 420.0)
		_dummy(p.position + Vector2(0.0, -100.0) - AT)
		for i in 60:
			bodies.append(_dummy(p.position - AT + Vector2.from_angle(deg_to_rad(-90.0 - 25.0 + 50.0 * float((i * 17) % 60) / 59.0)) * (210.0 + 4.0 * float(i))))
			bodies[i].is_boss = true          # the whirl pulls everybody else in before the slam: these stay where they are
		await _act(p.job.skill(p))
		for h in _hits:
			if h.tag == &"chain_storm":
				storm[k] = maxf(storm[k], float(h.d) - bodies[0].radius)
		p = _fresh(on, awake, false)
		var e := _dummy(Vector2(0.0, 0.0))
		e.position = p.position + Vector2(170.0 * maxf(1.0, p.area()) + e.radius, 0.0)
		await _wait(0.2)
		starts[k] = 1.0 if p.acting() else 0.0
	_check("reach of the basic, ratio" + _tag(awake), 1.25, far[1] / far[0], 0.035)
	_check("reach of the storm, ratio" + _tag(awake), 1.25, storm[1] / storm[0], 0.035)
	_check("starts to swing at 170 px without" + _tag(awake), 0.0, starts[0], 0.0)
	_check("starts to swing at 170 px with" + _tag(awake), 1.0, starts[1], 0.0)


func _chain_heavy(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var tip := _dummy(Vector2(150.0, 0.0))
		var near := _dummy(Vector2(60.0, 20.0))
		await _act(p.job.basic(p, 0))
		_check("tip, x the plain hit, %s" % ("with" if on else "without") + _tag(awake), Chain.TR_HEAVY if on else Chain.TIP_MULT, _one(&"chain_sweep", tip) / _one(&"chain_sweep", near))


func _chain_bind(awake: bool) -> void:
	var ways := [0.0, 0.0]
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var tip := _dummy(Vector2(150.0, 0.0))
		var near := _dummy(Vector2(60.0, 20.0))
		var boss := _dummy(Vector2(140.0, 60.0))
		boss.is_boss = true
		p.start_action(p.job.basic(p, 0))
		var t0 := -1.0
		while p.acting():
			await get_tree().process_frame
			if t0 < 0.0 and _count(&"chain_sweep", tip) > 0:
				t0 = G.t
				_check("speed of a tip-hit body, %s" % ("with" if on else "without") + _tag(awake), 0.6 if on else 1.0, tip.speed_mul())
				_check("speed of a boss, %s" % ("with" if on else "without") + _tag(awake), 0.8 if on else 1.0, boss.speed_mul())
				_check("speed of a near-hit body, %s" % ("with" if on else "without") + _tag(awake), 1.0, near.speed_mul())
		if on:
			while tip.speed_mul() < 0.99:
				await get_tree().process_frame
			_check("seconds it lasts" + _tag(awake), 1.5, G.t - t0, 0.08)
		# ... and on the walk itself: a live body that comes at him from far away
		p = _fresh(on, awake)
		G.cheat_invincible = true
		var w := _dummy(Vector2(150.0, 0.0), 900000.0, false)
		p.start_action(p.job.basic(p, 0))
		while _count(&"chain_sweep", w) == 0 and p.acting():
			await get_tree().process_frame
		p.cancel_action()
		w.position = AT + Vector2(330.0, 0.0)
		p.position = AT - Vector2(260.0, 0.0)
		await _wait(0.5)
		var x0 := w.position
		await _wait(0.5)
		ways[1 if on else 0] = x0.distance_to(w.position)
		G.cheat_invincible = false
	_check("walk in half a second, share" + _tag(awake), 0.6, ways[1] / maxf(ways[0], 0.001), 0.06)


func _chain_gather(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var mid := _dummy(Vector2(110.0, 0.0))
		var a := _dummy(Vector2(0.0, 140.0))
		var b := _dummy(Vector2(10.0, -140.0))
		var el := _dummy(Vector2(40.0, 148.0))
		el.is_elite = true
		var boss := _dummy(Vector2(-6.0, -150.0))
		boss.is_boss = true
		var pa := a.position
		var pb := b.position
		var pe := el.position
		var pboss := boss.position
		await _act(p.job.basic(p, 2))
		await _wait(0.3)
		var da := pa.distance_to(mid.position) - a.position.distance_to(mid.position)
		var db := pb.distance_to(mid.position) - b.position.distance_to(mid.position)
		if on:
			_check("px nearer to the aimed body (a)" + _tag(awake), 80.0, da, 16.0)
			_check("px nearer to the aimed body (b)" + _tag(awake), 80.0, db, 16.0)
			_check("elite, px moved" + _tag(awake), 40.0, pe.distance_to(el.position), 10.0)
			# the boss only has the blow's own small knock, away from the middle
			_check("boss comes no nearer" + _tag(awake), 0.0, maxf(0.0, pboss.distance_to(mid.position) - boss.position.distance_to(mid.position) - 30.0), 1.0)
		else:
			_check("without: nobody comes nearer than the knock carries" + _tag(awake), 1.0, 1.0 if da < 45.0 and db < 45.0 else 0.0, 0.0)
			print("  note gather off: a %.0f b %.0f px" % [da, db])


func _chain_haul(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var far := _dummy(Vector2(100.0, 0.0))
		await _act(p.job.basic(p, 3))
		_check("hits of the way back, %s" % ("with" if on else "without") + _tag(awake), 1.0 if on else 0.0, float(_count(&"chain_haul", far)), 0.0)
		_check("its damage, x atk, %s" % ("with" if on else "without") + _tag(awake), 0.7 if on else 0.0, _sum(&"chain_haul", far))
		if on:
			var d0 := 0.0
			for h in _hits:
				if h.tag == &"chain_haul":
					d0 = float(h.d)
			await _wait(0.4)
			_check("px it comes along" + _tag(awake), minf(40.0, d0 - 62.0), d0 - far.position.distance_to(p.position), 8.0)     # (a knock slides one tick further)


func _chain_pile(awake: bool) -> void:
	for n: int in [0, 1, 3, 7]:
		for on: bool in [false, true]:
			var p := _fresh(on, awake)
			# the measured one walks in only for the slam when nobody is to be counted
			var bodies: Array[Enemy] = []
			for i in maxi(n, 1):
				bodies.append(_dummy(Vector2.from_angle(TAU * float(i) / 7.0) * (120.0 if n > 0 else 1.0) + (Vector2.ZERO if n > 0 else Vector2(0.0, -560.0))))
			p.start_action(p.job.skill(p))
			if n == 0:
				await _until(0.615)
				bodies[0].position = AT + Vector2(120.0, 0.0)
			while p.acting():
				await get_tree().process_frame
			var ticks := _count(&"chain_storm_tick")
			var want := 3.2
			if on:
				want *= 1.0 + minf(Chain.TR_PILE * float(n), Chain.TR_PILE_MAX)
			_check("slam x atk with %d caught, %s (ticks %d)" % [n, "with" if on else "without", ticks] + _tag(awake), want, _one(&"chain_storm", bodies[0]), 0.02)
			if awake:
				_check("second slam with %d caught, %s" % [n, "with" if on else "without"], 1.2 * want / 3.2, _one(&"chain_storm_b", bodies[0]), 0.02)


func _chain_roam(awake: bool) -> void:
	var way := [0.0, 0.0]
	var after := [0.0, 0.0]
	for on: bool in [false, true]:
		var p := _fresh(on, awake, false)
		p.position = AT - Vector2(250.0, 0.0)
		Pad.keyboard_enabled = false
		Pad.set_touch_stick(Vector2.RIGHT, true)
		p.start_action(p.job.skill(p))
		await _until(0.2)
		var x0 := p.position.x
		var t0 := G.t
		await _until(0.6)
		way[1 if on else 0] = (p.position.x - x0) / (G.t - t0)
		await _until(0.72)
		x0 = p.position.x
		t0 = G.t
		await _until(0.79)
		after[1 if on else 0] = (p.position.x - x0) / (G.t - t0)
		if on:
			_check("px/s while it whirls = full running speed" + _tag(awake), p.stats.get_stat(&"move"), way[1], 6.0)
		Pad.set_touch_stick(Vector2.ZERO, false)
	_check("speed without, share of full" + _tag(awake), 0.4, way[0] / way[1], 0.02)
	_check("after the slam, both the same" + _tag(awake), after[0], after[1], 8.0)


# --- 닌자 ---------------------------------------------------------------------------------------------------

func _ninja_left(awake: bool) -> void:
	for on: bool in [false, true]:
		for step: int in [0, 1]:
			var p := _fresh(on, awake)
			var e := _dummy(Vector2(60.0, 0.0))
			await _act(p.job.basic(p, step))
			_check("extra cuts of step %d, %s" % [step + 1, "with" if on else "without"] + _tag(awake), 1.0 if on else 0.0, float(_count(&"ninja_left", e)), 0.0)
			_check("their damage, x atk, step %d, %s" % [step + 1, "with" if on else "without"] + _tag(awake), Ninja.TR_LEFT if on else 0.0, _sum(&"ninja_left", e))
			if not awake:
				_check("marks after step %d, %s" % [step + 1, "with" if on else "without"], 2.0 if on else 1.0, float(e.stack_n(&"nakin")), 0.0)


func _ninja_quick(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var e := _dummy(Vector2(60.0, 0.0))
		var need := 0
		while _pops() == 0 and need < 8:
			var h := Hit.make(&"basic", 0.1, &"light")
			h.echo = true
			G.world.hit_one(e, h)
			need += 1
			await _wait(0.2)
		_check("marks a pop needs, %s" % ("with" if on else "without") + _tag(awake), 2.0 if on else 3.0, float(need), 0.0)
		# a critical hit puts two
		p = _fresh(on, awake)
		e = _dummy(Vector2(60.0, 0.0))
		var hc := Hit.make(&"basic", 0.1, &"light")
		hc.force_crit = true
		G.world.hit_one(e, hc)
		await _wait(0.2)
		_check("one critical hit pops it, %s" % ("with" if on else "without") + _tag(awake), 1.0 if on else 0.0, float(mini(_pops(), 1)), 0.0)


func _pops() -> int:
	var n := 0
	for h in _hits:
		if String(h.tag).begins_with("ninja_mark") or String(h.tag).contains("nakin") or String(h.tag).contains("pop"):
			n += 1
	return n


func _ninja_more(awake: bool) -> void:
	var boom := [0.0, 0.0]
	var end_f := [0.0, 0.0]
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var e := _dummy(Vector2(90.0, 0.0))
		await _act(p.job.skill(p))
		await _wait(0.3)
		var cuts := 0
		var last := 0.0
		for h in _hits:
			if h.src == &"skill" and h.e == e:
				cuts += 1
				last = float(h.amt)
		boom[1 if on else 0] = last
		end_f[1 if on else 0] = float(cuts - 1)
	var n0 := 9.0 if awake else 6.0
	_check("cuts without" + _tag(awake), n0, end_f[0], 0.0)
	_check("cuts with" + _tag(awake), n0 + 3.0, end_f[1], 0.0)
	_check("last blast, ratio" + _tag(awake), (n0 + 3.0) / n0, boom[1] / boom[0], 0.02)


func _ninja_relay(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake, false)
		G.cheat_invincible = true
		_dummy(Vector2(60.0, 0.0), 1.0)
		_dummy(Vector2(60.0 + 60.0 + 150.0, 30.0), 1.0)
		_dummy(Vector2(60.0 + 60.0 + 150.0 + 60.0 - 180.0, 190.0), 1.0)
		p.combo_step = 3
		p.combo_reset_at = G.t + 0.5
		var ids: Array[StringName] = []
		var at: Array[float] = []
		var serial := -1
		var t0 := G.t
		while G.t < t0 + 1.7:
			if p.acting() and p._act_serial != serial:
				serial = p._act_serial
				ids.append(p.act.get("id", &""))
				at.append(G.t - t0)
			await get_tree().process_frame
		var run := 0
		for id in ids:
			if id != &"ninja_b4":
				break
			run += 1
		print("  note relay %s%s: %s at %s, kills %d, engage %.0f" % ["with" if on else "without", _tag(awake), ids, at, p.kills, p.job.engage_range])
		_check("dash cuts in a row, %s" % ("with" if on else "without") + _tag(awake), 3.0 if on else 1.0, float(run), 0.0)
		await _wait(1.0)
		_check("engage range is back" + _tag(awake), 110.0, p.job.engage_range, 0.01)
		G.cheat_invincible = false


func _ninja_star(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake, false)
		var e := _dummy(Vector2(330.0, 0.0))
		await _wait(3.2)
		var n := _count(&"ninja_star", e)
		if on:
			_check("stars landed in 3.2 s (one per half second, 0.36 s in flight)" + _tag(awake), 5.0, float(n), 0.0)
			_check("damage of one, x atk x proc" + _tag(awake), Ninja.TR_STAR * (p.stats.get_stat(&"proc_dmg") if p.stats.base.has(&"proc_dmg") else 1.0), _one(&"ninja_star", e))
			_check("their marks pop, times" + _tag(awake), floorf(float(n) / 3.0), float(_pops()), 0.0)
		else:
			_check("without: none" + _tag(awake), 0.0, float(n), 0.0)
		p = _fresh(on, awake, false)
		e = _dummy(Vector2(60.0, 0.0))
		_dummy(Vector2(300.0, 40.0))
		await _wait(1.5)
		_check("none while the blade reaches somebody, %s" % ("with" if on else "without") + _tag(awake), 0.0, float(_count(&"ninja_star")), 0.0)
		p = _fresh(on, awake, false)
		e = _dummy(Vector2(0.0, -380.0 - 40.0))
		await _wait(1.5)
		_check("none beyond 380 px, %s" % ("with" if on else "without") + _tag(awake), 0.0, float(_count(&"ninja_star")), 0.0)


func _ninja_recharge(awake: bool) -> void:
	for dead: int in [0, 1, 2, 5]:
		for on: bool in [false, true]:
			var p := _fresh(on, awake)
			for i in dead:
				_dummy(Vector2(70.0 + 6.0 * float(i), -30.0 + 15.0 * float(i)), 1.0)
			_dummy(Vector2(110.0, 60.0))
			p.kills = 0
			var cd := 8.0
			p.cd_skill.start(cd, cd * 0.4)
			var back0 := p.cd_skill.ready_at
			p.start_action(p.job.skill(p))
			while p.acting():
				await get_tree().process_frame
			var got := back0 - p.cd_skill.ready_at
			var want := minf(3.0 * float(p.kills), cd * 0.6) if on else 0.0
			if awake:
				print("  note recharge awakened, %d felled, %s: %.2f s back (its own refund included)" % [p.kills, "with" if on else "without", got])
				_check("awakened: at least the kills, never under the floor", 1.0, 1.0 if got >= want - 0.01 and got <= cd * 0.6 + 0.01 else 0.0, 0.0)
			else:
				_check("seconds back with %d felled, %s (kills %d)" % [dead, "with" if on else "without", p.kills], want, got, 0.02)


func _ninja_smoke(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var near := _dummy(Vector2(100.0, 0.0))
		var far := _dummy(Vector2(190.0 * p.area(), 0.0))
		var boss := _dummy(Vector2(0.0, 90.0))
		boss.is_boss = true
		for e: Enemy in [near, far, boss]:
			e.stun_t = 0.0
		_hurt(5.0)
		_check("stun of a near body, %s" % ("with" if on else "without") + _tag(awake), Ninja.TR_SMOKE_STUN if on else 0.0, near.stun_t, 0.02)
		_check("stun of a boss, %s" % ("with" if on else "without") + _tag(awake), Ninja.TR_SMOKE_STUN * 0.3 if on else 0.0, boss.stun_t, 0.02)
		_check("stun beyond 120 px, %s" % ("with" if on else "without") + _tag(awake), 0.0, far.stun_t, 0.02)
		near.stun_t = 999.0
		far.stun_t = 999.0
		boss.stun_t = 999.0
		await _wait(0.35)
		_hits.clear()
		p.position = AT
		near.position = AT + Vector2(60.0, 0.0)
		await _act(p.job.basic(p, 0))
		var crit := 0.0
		for h in _hits:
			if h.tag == &"ninja_b1" and h.crit:
				crit = 1.0
		_check("the next basic is critical, %s" % ("with" if on else "without") + _tag(awake), 1.0 if on else 0.0, crit, 0.0)
		if on:
			near.stun_t = 0.0
			_hurt(5.0)
			_check("again too soon: nothing" + _tag(awake), 0.0, near.stun_t, 0.02)
			near.stun_t = 999.0
			await _wait(Ninja.TR_SMOKE_CD)
			near.stun_t = 0.0
			near.position = p.position + Vector2(60.0, 0.0)
			_hurt(5.0)
			_check("after its wait: again" + _tag(awake), Ninja.TR_SMOKE_STUN, near.stun_t, 0.02)


func _ninja_mend(awake: bool) -> void:
	for on: bool in [false, true]:
		var p := _fresh(on, awake)
		var e := _dummy(Vector2(60.0, 0.0))
		p.hp = p.max_hp * 0.4
		while fmod(G.t, 1.0) > 0.1:
			await get_tree().process_frame
		var hp0 := p.hp
		_marks(e, 3)
		await _wait(0.3)
		_check("one pop, %% of max HP, %s" % ("with" if on else "without") + _tag(awake), Ninja.TR_MEND * 100.0 if on else 0.0, (p.hp - hp0) / p.max_hp * 100.0, 0.01)
		while fmod(G.t, 1.0) > 0.1:
			await get_tree().process_frame
		hp0 = p.hp
		for i in 7:
			_marks(e, 3)
			await _wait(0.05)
		await _wait(0.2)
		_check("seven pops in one second, %% of max HP, %s" % ("with" if on else "without") + _tag(awake), Ninja.TR_MEND_SEC * 100.0 if on else 0.0, (p.hp - hp0) / p.max_hp * 100.0, 0.01)


func _marks(e: Enemy, n: int) -> void:
	for i in n:
		var h := Hit.make(&"basic", 0.01, &"light")
		h.echo = true
		G.world.hit_one(e, h)


# --- pictures -----------------------------------------------------------------------------------------------

static var CELL := Vector2i(430, 430)      # --tc-cell=N

var _cells: Array[Image] = []


## The picture of this frame, cut out round where the hero started.
func _snap(about: Vector2 = AT) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var c := Vector2i(get_viewport().get_canvas_transform() * (about + Vector2(0.0, -40.0)))
	_cells.append(img.get_region(Rect2i(c - CELL / 2, CELL)))


func _snaps(fracs: Array, about: Vector2 = AT) -> void:
	for f: float in fracs:
		await _until(f)
		await _snap(about)


func _strip(dir: String, awake: bool) -> void:
	var rows: Array = []
	for on: bool in [false, true]:
		_cells = []
		await _scene(_fresh(on, awake), awake)
		rows.append(_cells)
	var cols := maxi(rows[0].size(), rows[1].size())
	if cols == 0:
		return
	var out := Image.create(cols * CELL.x, 2 * CELL.y + 6, false, Image.FORMAT_RGBA8)
	out.fill(Color.WHITE)
	for r in 2:
		for i in rows[r].size():
			out.blit_rect(rows[r][i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, r * (CELL.y + 6)))
	for x in out.get_width():
		for y in 3:
			out.set_pixel(x, CELL.y + 1 + y, Color.BLACK)
	DirAccess.make_dir_recursive_absolute(dir)
	var path := "%s/%s_%s%s.png" % [dir, _job, _id, "_awake" if awake else ""]
	out.save_png(path)
	print("STRIP ", path)


func _scene(p: Player, _awake: bool) -> void:
	await _wait(0.4)
	match String("%s_%s" % [_job, _id]):
		"chain_brace":
			_dummy(Vector2(120.0, 0.0))
			p.start_action(p.job.skill(p))
			await _snaps([0.06, 0.2, 0.35, 0.5, 0.62, 0.7])
		"chain_long":
			_dummy(Vector2(160.0, 0.0))
			await _snap()
			p.start_action(p.job.basic(p, 0))
			await _snaps([0.3, 0.37, 0.43])
			await _wait(0.6)
			p.start_action(p.job.skill(p))
			await _snaps([0.45, 0.66])
		"chain_heavy":
			_dummy(Vector2(150.0, 0.0))
			await _snap()
			p.start_action(p.job.basic(p, 0))
			await _snaps([0.33, 0.38, 0.45])
			await _wait(0.6)
			p.start_action(p.job.basic(p, 3))
			await _snaps([0.42, 0.55])
		"chain_bind":
			_dummy(Vector2(150.0, 0.0))
			_dummy(Vector2(130.0, 70.0))
			_dummy(Vector2(60.0, 40.0))
			p.start_action(p.job.basic(p, 0))
			await _snaps([0.38, 0.45, 0.9])
			await _wait(0.6)
			await _snap()
			await _wait(0.45)
			await _snap()
			await _wait(0.4)
			await _snap()
		"chain_gather":
			_dummy(Vector2(110.0, 0.0))
			_dummy(Vector2(0.0, 140.0))
			_dummy(Vector2(10.0, -140.0))
			_dummy(Vector2(90.0, 110.0))
			await _snap()
			p.start_action(p.job.basic(p, 2))
			await _snaps([0.36, 0.45, 0.53, 0.7, 0.95])
		"chain_haul":
			_dummy(Vector2(140.0, 0.0))
			_dummy(Vector2(150.0, 40.0))
			p.start_action(p.job.basic(p, 3))
			await _snaps([0.44, 0.65, 0.72, 0.75, 0.78, 0.84])
		"chain_pile":
			for i in 5:
				_dummy(Vector2.from_angle(TAU * float(i) / 5.0 + 0.3) * 135.0)
			p.start_action(p.job.skill(p))
			await _snaps([0.12, 0.3, 0.5, 0.62, 0.66, 0.7])
		"chain_roam":
			p.input_locked = false
			Pad.keyboard_enabled = false
			p.position = AT - Vector2(90.0, 0.0)
			Pad.set_touch_stick(Vector2.RIGHT, true)
			p.start_action(p.job.skill(p))
			await _snaps([0.1, 0.22, 0.3, 0.4, 0.5, 0.66])
			Pad.set_touch_stick(Vector2.ZERO, false)
		"ninja_left":
			p.input_locked = false
			Pad.keyboard_enabled = false
			p.position = AT - Vector2(110.0, 0.0)
			Pad.set_touch_stick(Vector2.RIGHT, true)
			await _wait(0.3)
			await _snap()
			await _wait(0.12)
			await _snap()
			Pad.set_touch_stick(Vector2.ZERO, false)
			p.input_locked = true
			p.position = AT
			await _wait(0.8)
			await _snap()
			_dummy(Vector2(72.0, 0.0))
			p.start_action(p.job.basic(p, 0))
			await _snaps([0.2, 0.32, 0.42, 0.52])
			await _wait(0.4)
			p.start_action(p.job.basic(p, 1))
			await _snaps([0.22, 0.42, 0.52])
		"ninja_more":
			_dummy(Vector2(80.0, 0.0))
			p.start_action(p.job.skill(p))
			await _snaps([0.12, 0.3, 0.5, 0.62, 0.72, 0.93])
		"ninja_relay":
			_dummy(Vector2(60.0, 0.0), 1.0)
			_dummy(Vector2(-60.0, 110.0), 1.0)
			p.input_locked = false
			p.combo_step = 3
			p.combo_reset_at = G.t + 0.5
			for i in 7:
				await _wait(0.1)
				await _snap()
		"ninja_star":
			p.position = AT - Vector2(170.0, 0.0)
			_dummy(Vector2(170.0, 0.0))
			p.input_locked = false
			await _wait(0.45)
			for i in 7:
				await _wait(0.05)
				await _snap()
		"ninja_smoke":
			_dummy(Vector2(80.0, 0.0)).stun_t = 0.3
			_dummy(Vector2(-60.0, 70.0)).stun_t = 0.3
			_dummy(Vector2(-150.0, -60.0)).stun_t = 0.3
			_hurt(8.0)
			for i in 7:
				await _snap()
				await _wait(0.07)
		"ninja_mend":
			var e := _dummy(Vector2(70.0, 0.0))
			p.hp = p.max_hp * 0.4
			_marks(e, 3)
			for i in 7:
				await _wait(0.04)
				await _snap()
		"ninja_quick", "ninja_recharge":
			_dummy(Vector2(70.0, 0.0), 1.0 if _id == "recharge" else 900000.0)
			_dummy(Vector2(90.0, 40.0))
			if _id == "recharge":
				p.cd_skill.start(8.0, 3.2)
				p.start_action(p.job.skill(p))
				await _snaps([0.12, 0.2, 0.3, 0.6, 0.93])
			else:
				p.start_action(p.job.basic(p, 0))
				await _snaps([0.22, 0.6, 0.98])
				p.start_action(p.job.basic(p, 1))
				await _snaps([0.24, 0.5, 0.7, 0.9])
