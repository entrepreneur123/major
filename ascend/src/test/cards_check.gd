extends Node
## Dev tool (--tool=cards_check): proves the numbers of the ordinary cards. Every rule card of Perks (and
## every plain card of the deck) is taken through Deck.debug_card(), the way a pick and a resumed run take
## it, on an empty court; its situation is set up with real enemies, real hits, real swings and a real skill
## cast, and what the engine did is compared with the number printed on the card:
##   on    the card's condition holds        must equal the card's number
##   (px of a slide are compared loosely: the engine's brake works in whole frames, a few px either way)
##   off   the condition does not hold       must equal nothing at all
##   x2    two copies                        must equal both together (or the cap)
##   xN    more copies than the cap holds    must equal the cap of the card (Perks.CAPS)
##   --headless -- --tool=cards_check --play --nosave --stage=5 --job=ninja [--cc-only=near,far] [--cc-tier=1]
## Prints CHECK ok|FAIL <id> <what> expected .. got ..   and CHECK_SUM ok=.. fail=..
## The tool steps the world itself: nothing here depends on the frame rate.

const DT := 1.0 / 60.0
const FAR_OFF := Vector2(0, -330)
const CRIT_ROLLS := 5000

var _w: World
var _p: Player
var _job: StringName = &"chain"
var _tier := 1
var _ok := 0
var _fail := 0
var _basics: Array[float] = []         # what every real basic swing dealt per hit, in order (first target only)
var _last_swing := -1
var _skill_hits: Dictionary = {}
var _extra := 0.0                       # what the small extra hits of 치명타 덤 dealt


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_job = StringName(G.args.get("job", "chain"))
	_tier = clampi(int(G.args.get("cc-tier", "1")), 0, 2)
	_w.set_process(false)
	var only := String(G.args.get("cc-only", "")).split(",", false)
	for c in Perks.CARDS:
		if only.is_empty() or String(c.id) in only:
			_rule(c)
			_plain(c)
			await get_tree().process_frame
	for c in Deck.STAT_CARDS:
		if only.is_empty() or String(c.id) in only:
			_plain(c)
	_say(&"sound", "one nobody has: %s" % str(Sfx.missing_ids()), 0.0, Sfx.missing_ids().size())
	print("CHECK_SUM job=%s tier=%d ok=%d fail=%d" % [_job, _tier, _ok, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


# --- helpers -----------------------------------------------------------------------------------------------

func _say(id: StringName, what: String, want: float, got: float, tol: float = 0.004) -> void:
	var good := absf(want - got) <= tol
	if good:
		_ok += 1
	else:
		_fail += 1
	print("CHECK %s %s %s expected %.4f got %.4f" % ["ok" if good else "FAIL", id, what, want, got])


## An empty court, the job alone, `n` copies of the card, no crits of his own.
func _fresh(id: StringName, n: int) -> void:
	Pad.reset()
	Pad.stick = Vector2.ZERO
	G.dir._reset()
	if G.dir.round_show != null:
		G.dir.round_show.cut()
	G.dir.phase = Director.Phase.IDLE
	G.dir.stage = 5
	_w.set_stage(5)
	_w.hitstop = 0.0
	_p.set_job(JobDB.create(_job))
	Growth.attach(_p)
	_p.stats.base[&"crit"] = 0.0
	_p.stats._dirty = true
	for i in n:
		var c := G.dir.deck.debug_card("stat:%s:%d" % [id, _tier], _p)
		(c.apply as Callable).call(_p)
	_p.refresh_stats()
	_p.hp = _p.max_hp
	quiet_job(_p)
	_p.on(&"basic_hit", _note_basic, &"check")
	_p.on(&"hit", _note_skill, &"check")
	_basics.clear()
	_skill_hits.clear()
	_last_swing = -1
	_extra = 0.0
	_run(0.5)
	_p.input_locked = true                  # he stands still and swings only where a scene lets him


## A puddle he stands in: it only stings.
func _sting() -> void:
	var h := Hit.make(&"enemy", 0.0)
	h.amount = 1.0
	h.tag = Player.STING
	_p.take_hit(h)


## What a job does by itself would be read into the card's number: the knight's shield (it stops a blow every
## few seconds, and his next one is harder), the archer's standing speed, the driver's gears, and what the
## hacker's viruses and the cook's hot pan add to a blow are switched off, the fireman's water does not slow and
## the trainer's dog does not bite. (The hacker's skill IS his viruses: that one keeps its damage.)
static func quiet_job(p: Player) -> void:
	var knight := p.job.id == &"knight"
	var tamer := p.job.id == &"tamer"
	p.on(&"update", func(_dt: float) -> void:
		p.stats.remove(&"archer_steady")
		p.stats.remove(&"driver_gear")
		if knight:
			p.job.set(&"_block_at", G.t + 99.0)
		if tamer:
			for dog: Variant in p.job.get(&"_dogs"):
				if is_instance_valid(dog):
					dog.wait = 9.0, &"check")
	if p.job.id == &"fireman":
		p._hooks[&"hit"] = (p._hooks.get(&"hit", []) as Array).filter(func(a: Array) -> bool: return a[0] != &"job")
	if knight:
		p.job.set(&"_block_at", G.t + 99.0)
	if p.job.id == &"hacker" or p.job.id == &"cook":
		for entry: Array in p._hooks.get(&"pre_hit", []):
			if entry[0] == &"job":
				var own: Callable = entry[1]
				entry[1] = func(h: Hit, e: Enemy) -> void:
					var m := h.mult
					var f := h.flat
					own.call(h, e)
					if h.tag != &"hacker_quit":
						h.mult = m
						h.flat = f


func _note_basic(h: Hit, _e: Enemy) -> void:
	if not h.echo and h.swing_id != _last_swing:
		_last_swing = h.swing_id
		_basics.append(h.amount)


func _note_skill(h: Hit, e: Enemy) -> void:
	if h.tag == Perks.TAG:
		_extra += h.amount
	if h.src == &"skill":
		_skill_hits[e.get_instance_id()] = true


func _run(sec: float) -> void:
	for i in int(round(sec / DT)):
		_w._step(DT)


## The same in WORLD seconds: the freeze of a heavy blow does not count.
func _wait(sec: float) -> void:
	var to := G.t + sec
	while G.t < to:
		_w._step(DT)


## A dummy: a real enemy, stunned for good, with health to spare.
func _dummy(at: Vector2, opts: Dictionary = {}) -> Enemy:
	var o := {"instant": true, "hp": 100000.0}
	o.merge(opts, true)
	var kind: StringName = o.get("kind", &"grunt")
	o.erase("kind")
	var e := _w.spawn_enemy(kind, at, o)
	e.no_orbs = true
	while not e.targetable or e.state == &"spawn":
		_w._step(DT)
	e.stun_t = 9999.0
	e.position = at
	e.push = Vector2.ZERO
	return e


## One real hit through World.hit_one (hooks, crit roll, armour: everything). Returns what it dealt.
func _hit(e: Enemy, src: StringName = &"basic", mult: float = 1.0, crit: bool = false) -> float:
	var h := Hit.make(src, mult, &"light")
	h.origin = _p.position
	h.force_crit = crit
	h.can_crit = crit
	h.swing_id = _p.begin_swing() if src == &"basic" else 0
	h.cast_id = _p.cast_id
	_w.hit_one(e, h)
	return h.amount


## A hit as 주사위, 돼지 저금통, 튕기는 평타 and 터지는 치명타 deal it: its worth is flat, its mult is 0.
func _coin(e: Enemy) -> float:
	var h := Hit.make(&"proc", 0.0, &"light")
	h.flat = 50.0
	h.origin = _p.position
	h.can_crit = false
	_w.hit_one(e, h)
	return h.amount


## Hurt the hero for `share` of his max health; returns the health he lost (his shield counts as health).
func _hurt(share: float) -> float:
	_p.invuln_until = 0.0
	_p.mercy_until = 0.0
	_p.armor_until = 0.0
	var was := _p.hp + _p.shield
	_w.hurt_player(share * _p.max_hp / (1.0 - _p.stats.get_stat(&"def")) / _p.stats.get_stat(&"taken_mul"), _p.position + Vector2(0, -40))
	return was - _p.hp - _p.shield


func _walk(on: bool) -> void:
	_p.input_locked = false
	Pad.stick = Vector2.RIGHT if on else Vector2.ZERO
	_run(0.25)


## Press the skill button for real and wait until the cast is over. Returns the time of the cast.
func _cast(fresh: bool = true) -> float:
	if fresh:
		_p.cd_skill.reset()
	_p.input_locked = false
	_run(DT)
	Pad.press(&"skill")
	var at := -1.0
	for i in 60:
		_w._step(DT)
		if _p.acting() and _p.act.get("kind", &"") == &"skill":
			at = G.t
			break
	Pad.release(&"skill")
	return at


func _cast_end() -> void:
	for i in 400:
		if not Perks._casting(_p):
			return
		_w._step(DT)


## The number as it is PRINTED on the card (its {0}), as a fraction ("n" units: as it is).
func _printed(c: Dictionary) -> float:
	var card: Dictionary = G.dir.deck.debug_card("stat:%s:%d" % [c.id, _tier], _p)
	var line := String(card.lines[0])
	var parts := String(c.lines[0]).split("{0}")
	var rest := line.trim_prefix(parts[0])
	var tail := parts[1].split("{1}")[0]            # (a second number may stand behind it)
	var num := rest if tail == "" else rest.substr(0, rest.find(tail))
	assert(num.is_valid_float())
	var unit := String((c.get("units", [""]) as Array)[0])
	if unit == "every":
		return 1.0 / num.to_float()              # (the key is a rate)
	return num.to_float() * (1.0 if unit == "n" else 0.01)


# --- one card ----------------------------------------------------------------------------------------------

func _rule(c: Dictionary) -> void:
	var id: StringName = c.id
	_fresh(id, 0)
	var x := _printed(c)
	var cap: float = Perks.CAPS.get(c.mods[0][0], 99.0)
	var x2 := minf(x * 2.0, cap)
	if id in PerksToys.IDS:
		_check_toy(id, x, x2)
		return
	match id:
		&"recast":
			_check_recast(x, x2)
			return
		&"prompt":
			_check_prompt(x, x2)
			return
		&"extra":
			for n: int in [1, 2]:
				_fresh(id, n)
				var e := _dummy(_p.position + Vector2(60, 0))
				_run(0.05)
				var one := _hit(e, &"basic", 1.0, true)
				_run(0.3)
				_say(id, "on x%d" % n, x if n == 1 else x2, _extra / one)
			_fresh(id, 1)
			var e2 := _dummy(_p.position + Vector2(60, 0))
			_run(0.05)
			_hit(e2)
			_run(0.3)
			_say(id, "off (no crit)", 0.0, _extra)
			return
		&"weak":
			var base := _crits(id, 0, true)
			_say(id, "on", x, _crits(id, 1, true) - base, 0.025)
			_say(id, "x2", minf(x2, 1.0 - base), _crits(id, 2, true) - base, 0.025)
			_say(id, "off (healthy enemy)", 0.0, _crits(id, 1, false) - base, 0.025)
			return
		&"leech", &"leech_skill", &"leech_low":
			_say(id, "on", x, _leech(id, 1, true), 0.0004)
			_say(id, "x2", x2, _leech(id, 2, true), 0.0004)
			_say(id, "off", 0.0, _leech(id, 1, false), 0.0004)
			_leech_caps(id)
			return
		&"shell":
			_say(id, "without the card", 0.0, _shell(0, 1))
			_say(id, "on", x, _shell(1, 1))
			_say(id, "x2", x2, _shell(2, 1))
			_say(id, "second round, first shield unused", x, _shell(1, 2))
			_say(id, "on top of a shield he has", 0.08 + x, _shell(1, 1, 1.0))
			_say(id, "... next round, part of both left", (0.08 + x) * 0.6, _shell(1, 2, 0.6))
			return
		&"rest", &"fifth", &"after":
			_real_swings(id, x, x2)
			return
		&"mercy":
			for n: int in [0, 1, 2]:
				_fresh(id, n)
				_hurt(0.05)
				_say(id, "safe after a blow x%d" % n, Cfg.MERCY_TIME + [0.0, x, x2][n], _safe_for())
			_fresh(id, 1)
			_sting()
			_say(id, "off (a puddle)", 0.0, _safe_for())
			return
		&"timeout":
			for n: int in [1, 2]:
				_fresh(id, n)
				_p.hp = _p.max_hp * 0.4
				_hurt(0.05)
				_say(id, "off (35 %% left) x%d" % n, Cfg.MERCY_TIME, _safe_for())
				_wait(1.0)
				_hurt(0.1)
				_say(id, "on (25 %% left) x%d" % n, x if n == 1 else x2, _safe_for())
				_wait(x2 + 0.1)
				_hurt(0.05)
				_say(id, "once a round x%d" % n, Cfg.MERCY_TIME, _safe_for())
				_wait(1.0)
				_p.emit1(&"stage_start", 6)
				_hurt(0.05)
				_say(id, "the next round has its own x%d" % n, x if n == 1 else x2, _safe_for())
			_fresh(id, 1)
			_p.hp = _p.max_hp * 0.29
			_sting()
			_say(id, "off (a puddle)", 0.0, _safe_for())
			_hurt(0.05)
			_say(id, "... and the next blow finds it ready", x, _safe_for())
			_fresh(id, 1)
			_p.hp = _p.max_hp * 0.05
			_hurt(0.2)
			_say(id, "off (the blow that ends him)", 1.0, float(_p.dead))
			return
		&"hush":
			for n: int in [1, 2]:
				_fresh(id, n)
				_p.emit1(&"skill", &"skill")
				_say(id, "on x%d" % n, x if n == 1 else x2, _safe_for())
				_wait(Perks.HUSH_GAP - 0.1)
				_p.emit1(&"skill", &"skill")
				_say(id, "off (3.9 s later) x%d" % n, 0.0, _safe_for())
				_wait(0.2)
				_p.emit1(&"skill", &"sub")
				_say(id, "on (4.1 s later, the other skill) x%d" % n, x if n == 1 else x2, _safe_for())
				# a skill that keeps him safe by itself for part of it: that first, and then all the card says
				_fresh(id, n)
				_p.start_action({"id": &"check", "kind": &"skill", "dur": 1.0, "iframes": [0.1, 0.8]})
				_p.emit1(&"skill", &"skill")
				var safe := 0
				for i in 150:
					safe += int(_p.is_invuln())
					_w._step(DT)
				_say(id, "after a skill's own 0.8 s x%d" % n, 0.8 + (x if n == 1 else x2), safe * DT, 0.035)
			return
	if id == &"stand":
		_fresh(id, 1)
		_hurt(0.05)
		_say(id, "standing: not shoved", 0.0, _p.push.length())
		_fresh(id, 1)
		_walk(true)
		_hurt(0.05)
		_say(id, "walking: shoved as ever", 1.0, float(_p.push.length() > 1.0))
	if id == &"dodge":
		_scene(id, 0, "on just out")
		var plain := _p.stats.get_stat(&"move")
		_scene(id, 1, "on just out")
		_say(id, "quicker as well", x, _p.stats.get_stat(&"move") / plain - 1.0, 0.004)
	if id == &"slow" or id == &"killrun":
		_check_second(c)
	# everything else: the same scene without and with the card. gain = with / without - 1 (or 1 - with / without)
	var less := id in [&"stand", &"cover", &"slow", &"crowd"]
	for scene: String in _scenes(id):
		var off := scene.begins_with("off")
		var zero := _scene(id, 0, scene)
		var one := _scene(id, 1, scene)
		var two := _scene(id, 2, scene)
		var s := -1.0 if less else 1.0
		var k := 1.0
		if id == &"long":
			k = float(scene.get_slice(" ", 1).to_int())         # "on 2 steps"
		_say(id, scene, 0.0 if off else x * k, s * (one / zero - 1.0), 0.004)
		if off:
			continue
		if id == &"killrun":
			x2 = minf(x2, float(Stats.CAPS[&"move"]) / zero - 1.0)      # (nobody runs faster than that)
		_say(id, scene + " x2", x2 * k, s * (two / zero - 1.0), 0.004)
		if scene == _scenes(id)[0] and Perks.CAPS.has(c.mods[0][0]):
			# as many copies as it takes to get past the cap of the card
			var n := int(ceil(cap / x)) + 1
			var most := cap
			if id == &"killrun" or id == &"still":                      # (... or past what a hero can have of it)
				most = minf(cap, float(Stats.CAPS[&"move" if id == &"killrun" else &"aspd"]) / zero - 1.0)
			_say(id, "%s x%d: the cap" % [scene, n], most * k, s * (_scene(id, n, scene) / zero - 1.0), 0.004)


func _scenes(id: StringName) -> Array[String]:
	match id:
		&"near": return ["on close", "off far"]
		&"far": return ["on far", "off close"]
		&"run", &"still", &"stand": return ["on", "off"]
		&"opener": return ["on full health", "off scratched"]
		&"bunch": return ["on three together", "off two together, one away"]
		&"last": return ["on 3 left", "on 1 left", "off 4 left"]
		&"windup": return ["on winding up", "off calm"]
		&"mark": return ["on just marked", "on after 2.9 s", "off never marked", "off after 3.1 s"]
		&"streak": return ["on 31st hit", "off 30th hit", "off hurt, then hits"]
		&"long": return ["on 1 step (5.1 s)", "on 2 steps (12 s)", "on 5 steps (26 s)", "on 5 steps (90 s)", "off (4.9 s)"]
		&"revenge": return ["on just hurt", "on after 5.9 s", "off never hurt", "off after 6.1 s"]
		&"cover": return ["on after 2.9 s", "off before any cast", "off after 3.1 s"]
		&"killrun": return ["on just killed", "on after 1.9 s", "off after 2.1 s"]
		&"slow": return ["on just hit", "on after 1.9 s", "off after 2.1 s"]
		&"lone": return ["on alone", "on the next one 140 px away", "off the next one 120 px away"]
		&"wall": return ["on 80 px from the left", "on 80 px from the top", "off 100 px from the left"]
		&"follow": return ["on after 0.5 s", "on after 4.9 s", "on a coin of the pig after 0.5 s", "on a dash after 0.5 s", "off before any cast", "off after 5.1 s", "off own blow after 0.5 s"]
		&"dodge": return ["on just out", "on after 2.9 s", "off after 3.1 s", "off never in one", "off it went off over him", "off its enemy fell"]
		&"halt": return ["on just stopped", "on after 1.9 s", "off after 2.1 s", "off after a run of 0.8 s", "off still running"]
		&"crowd": return ["on three near", "off two near, one away"]
	push_error("cards_check: no scene for %s" % id)
	return []


## Play one scene with `n` copies of the card; the number it is about.
func _scene(id: StringName, n: int, scene: String) -> float:
	_fresh(id, n)
	var here := _p.position
	var step := Vector2(0, -1)
	match id:
		&"near", &"far":
			var d := 40.0 if scene.ends_with("close") else maxf(_p.engage_reach() * 0.9, 100.0)
			var e := _dummy(here + step * d)
			e.position = here + step * (d + e.radius)
			return _hit(e)
		&"run":
			var e := _dummy(here + FAR_OFF)
			_walk(scene == "on")
			return _hit(e)
		&"still":
			_walk(scene == "off")
			return _p.stats.get_stat(&"aspd")
		&"stand":
			_walk(scene == "off")
			return _hurt(0.05)
		&"opener":
			var e := _dummy(here + step * 90.0)
			_run(0.05)
			if scene.begins_with("off"):
				e.hp -= 1.0
			return _hit(e)
		&"bunch":
			var e := _dummy(here + step * 150.0)
			var e2 := _dummy(e.position + Vector2(70, 0))
			var e3 := _dummy(e.position + (Vector2(-70, 0) if scene.begins_with("on") else Vector2(-190, 0)))
			_run(0.02)
			assert(not e2.dead and not e3.dead)
			return _hit(e)
		&"last":
			var e: Enemy = null
			for i in scene.get_slice(" ", 1).to_int():
				e = _dummy(here + Vector2(-200 + i * 120, -250))
			assert(_w.alive_count() == scene.get_slice(" ", 1).to_int())
			return _hit(e)
		&"windup":
			var e := _dummy(here + step * 150.0)
			if scene.begins_with("on"):
				e.warn_circle(here + Vector2(400, 0), 40.0, 1.0, 5.0)
			return _hit(e)
		&"mark":
			var e := _dummy(here + step * 150.0)
			if not scene.contains("never"):
				_hit(e, &"proc", 0.1)
			if scene.contains(" s"):
				_wait(scene.get_slice("after ", 1).to_float())
			return _hit(e)
		&"streak":
			var e := _dummy(here + step * 150.0)
			for i in (30 if scene.begins_with("on") else 29 if scene.contains("30th") else 40):
				_hit(e)
				if scene.contains("hurt") and i == 20:
					_hurt(0.03)
			return _hit(e)
		&"long":
			var e := _dummy(here + step * 150.0)
			G.dir.stage_time = scene.get_slice("(", 1).to_float()
			return _hit(e)
		&"revenge":
			var e := _dummy(here + step * 400.0)
			if not scene.contains("never"):
				_hurt(0.03)
			if scene.contains(" s"):
				_wait(scene.get_slice("after ", 1).to_float())
			return _hit(e)
		&"cover":
			if scene.contains("before"):
				return _hurt(0.05)
			_dummy(here + step * 120.0)
			var at := _cast()
			assert(at >= 0.0)
			while G.t - at < scene.get_slice("after ", 1).to_float():
				_w._step(DT)
			_p.cancel_action()
			_p.input_locked = true
			return _hurt(0.05)
		&"killrun":
			_dummy(here + FAR_OFF)
			var e := _dummy(here + step * 200.0, {"hp": 0.1})
			_hit(e)
			assert(e.dead)
			if scene.contains(" s"):
				_wait(scene.get_slice("after ", 1).to_float())
			_p.stats.tick(G.t)
			return _p.stats.get_stat(&"move")
		&"slow":
			var e := _dummy(here + step * 400.0)
			_hit(e)
			if scene.contains(" s"):
				_wait(scene.get_slice("after ", 1).to_float())
			return e.speed_mul()
		&"lone":
			var e := _dummy(here + step * 150.0)
			_dummy(e.position + Vector2(140.0 if scene.contains("140") else 120.0 if scene.contains("120") else 260.0, 0))
			return _hit(e)
		&"wall":
			var e := _dummy(here)
			var d := scene.get_slice(" ", 1).to_float() + e.radius
			e.position = Vector2(Cfg.ARENA.position.x + d, Cfg.ARENA.get_center().y) if scene.ends_with("left") else Vector2(Cfg.ARENA.get_center().x, Cfg.ARENA.position.y + d)
			return _hit(e)
		&"follow":
			var e := _dummy(here + step * 120.0)
			if not scene.contains("before"):
				var at := _cast()
				assert(at >= 0.0)
				while G.t - at < _after(scene):
					_w._step(DT)
			if scene.contains("coin"):
				return _coin(e)
			return _hit(e, &"basic" if scene.contains("own") else (&"dash" if scene.contains("dash") else &"proc"))
		&"dodge":
			var e := _dummy(here + step * 400.0)
			var foe := _dummy(here + Vector2(200, 0))
			foe.warn_circle(here + (Vector2(150, 0) if scene.contains("never") else Vector2.ZERO), 60.0, 0.5, 3.0)
			_run(0.2)
			if scene.contains("went off"):
				_run(0.5)
			elif scene.contains("fell"):
				foe.cancel_telegraphs()
				_run(0.05)
			else:
				_p.position = here + Vector2(-90, 0)
				_run(2.0 * DT)
			if scene.contains(" s"):
				_wait(_after(scene))
			return _hit(e)
		&"halt":
			var e := _dummy(here + FAR_OFF)
			_p.position = here + Vector2(-220, 200)
			_p.input_locked = false
			Pad.stick = Vector2.RIGHT
			_run(0.8 if scene.contains("0.8") else 1.15)
			if not scene.contains("still"):
				Pad.stick = Vector2.ZERO
				while _p.vel.length() >= Perks.STAND_SPEED:
					_w._step(DT)
				_w._step(DT)
				if scene.contains("after 1") or scene.contains("after 2"):
					_wait(_after(scene) - DT)
			return _hit(e)
		&"crowd":
			for i in 3:
				var e := _dummy(here)
				var d := 200.0 if i == 2 and scene.begins_with("off") else 110.0
				e.position = here + Vector2.from_angle(TAU * i / 3.0) * (d + e.radius)
			return _hurt(0.05)
	return 0.0


static func _after(scene: String) -> float:
	return scene.get_slice("after ", 1).to_float()


## For how long from now nothing can hurt him: struck at every step until it goes through.
func _safe_for() -> float:
	var from := G.t
	var end := maxf(_p.invuln_until, G.t)
	if end > G.t:
		_w.hurt_player(_p.max_hp * 0.01, _p.position)
		assert(_p.invuln_until == end)                     # (it did not land)
	return end - from


## Share of crits among many hits on an enemy below (above) half health. His own chance here: 10 %.
func _crits(id: StringName, n: int, wounded: bool) -> float:
	_fresh(id, n)
	_p.stats.base[&"crit"] = 0.10
	_p.stats._dirty = true
	_p._hooks.erase(&"crit")                 # (the jobs' own crit effects would only cost time here)
	var e := _dummy(_p.position + Vector2(0, -150))
	var crits := 0
	for i in CRIT_ROLLS:
		e.hp = e.max_hp * (0.4 if wounded else 0.8)
		var h := Hit.make(&"basic", 0.01, &"light")
		h.silent = true
		_w.hit_one(e, h)
		crits += int(h.crit)
	return float(crits) / CRIT_ROLLS


## Health given back per point of damage of one small hit.
func _leech(id: StringName, n: int, on: bool) -> float:
	_fresh(id, n)
	var e := _dummy(_p.position + Vector2(0, -300))
	_p.hp = _p.max_hp * (0.6 if id == &"leech_low" and not on else 0.4)
	var src: StringName = &"basic"
	if id == &"leech_skill" and on:
		src = &"skill"
	elif id == &"leech" and not on:
		src = &"proc"
	var was := _p.hp
	var dealt := _hit(e, src, 0.5)
	return (_p.hp - was) / dealt


func _leech_caps(id: StringName) -> void:
	_fresh(id, 3)
	var e := _dummy(_p.position + Vector2(0, -330), {"elite": &"swift", "hp": 9000000.0})
	_p.input_locked = true
	_p.hp = 1.0
	_run(1.1)
	var was := _p.hp
	_hit(e, &"skill", 400.0)
	_hit(e, &"skill", 400.0)
	_say(id, "one huge second", Player.LS_SEC, (_p.hp - was) / _p.max_hp)
	for i in 40:
		_run(1.02)
		_hit(e, &"skill", 400.0)
	_say(id, "a whole round of them", Player.LS_ROUND, (_p.hp - was) / _p.max_hp)
	_say(id, "the end of it is told", float(_w.stage), float(_p.vars.get(&"ls_told", -1)))
	var said := false
	for c in Perks.CARDS:
		if c.id == id:
			said = String((c.lines as Array)[-1]).contains("%s%%" % CardNotes.num(Player.LS_ROUND * 100.0))
	_say(id, "the card says the limit", 1.0, float(said))
	_w.set_stage(6)
	_hit(e, &"skill", 400.0)
	_run(1.25)                               # (more than a second: the hit's freeze stops his clock too)
	was = _p.hp
	_hit(e, &"skill", 400.0)
	_say(id, "the next round pays again", Player.LS_SEC, (_p.hp - was) / _p.max_hp)


## `rest` > 0: he has a shield of 8 % from somewhere else as well, and this share of the two is left when the next round
## opens. (A blow takes the other one first: what is left of the card's own is replaced.)
func _shell(n: int, rounds: int, rest: float = 0.0) -> float:
	_fresh(&"shell", n)
	for i in rounds:
		if rest > 0.0:
			_p.shield = _p.max_hp * 0.08 if i == 0 else _p.shield * rest
			_p.emit1(&"hurt", Hit.make(&"enemy", 0.0))          # (the card looks how much of its own is left at every blow)
		_p.emit1(&"stage_start", 5 + i)
		_run(0.05)
	return _p.shield / _p.max_hp


## Real auto-attacks at one dummy. Every swing with the card against the same swing without it.
func _real_swings(id: StringName, x: float, x2: float) -> void:
	var runs: Array = []
	for k in 4:                              # (the first round only settles his combo; it is thrown away)
		var n := maxi(k - 1, 0)
		_fresh(id, n)
		_p._hooks[&"pre_hit"] = (_p._hooks.get(&"pre_hit", []) as Array).filter(func(a: Array) -> bool: return a[0] == Perks.OWNER or a[0] == Growth.OWNER)
		var e := _dummy(_p.position + Vector2(0, -90))
		if id == &"after":
			assert(_cast() >= 0.0)
			_cast_end()
			_basics.clear()
			_last_swing = -1
		elif id == &"rest":
			e.position = _p.position + Vector2(0, -900)
			_run(2.2)
			e.position = _p.position + Vector2(0, -70)
			_basics.clear()
			_last_swing = -1
		_p.input_locked = false
		var t0 := G.t
		var at: Array[float] = []
		while _basics.size() < 12 and G.t - t0 < 14.0:
			var had := _basics.size()
			e.position = _p.position + Vector2(0, -70)
			e.push = Vector2.ZERO
			_w._step(DT)
			if _basics.size() > had:
				at.append(G.t - t0)
		if k > 0:
			runs.append([_basics.duplicate(), at])
	var a: Array = runs[0][0]
	for n in [1, 2]:
		var b: Array = runs[n][0]
		var want := x if n == 1 else x2
		var bad := 0
		var hot := 0
		var seen := ""
		for i in mini(a.size(), b.size()):
			var gain := float(b[i]) / float(a[i]) - 1.0
			var on := false
			if id == &"after" and absf(float(runs[n][1][i]) - Perks.AFTER_TIME) < 0.05:
				continue                      # it lands on the very last frame of the time: either answer is right
			match id:
				&"rest": on = i == 0
				&"fifth": on = i % 5 == 4
				&"after": on = float(runs[n][1][i]) < Perks.AFTER_TIME - 0.02
			seen += " %.1f/%.1f@%.2f" % [b[i], a[i], float(runs[n][1][i])]
			hot += int(on)
			if absf(gain - (want if on else 0.0)) > 0.004:
				bad += 1
		_say(id, "%d real swings, %d strong (x%d):%s wrong swings" % [mini(a.size(), b.size()), hot, n, seen], 0.0, float(bad))
		if hot == 0:
			_say(id, "a strong swing was seen", 1.0, 0.0)


## 발목 잡기 and 잡고 달리기 make the hero's own blows harder as well: on whom is slow, and as long as he runs.
func _check_second(c: Dictionary) -> void:
	var id: StringName = c.id
	var stat: StringName = c.mods[1][0]
	var x := float(c.mods[1][1 + _tier])
	var cap: float = Perks.CAPS[stat]
	var got: Array[Array] = []
	var copies: Array[int] = [0, 1, 2, int(ceil(cap / x)) + 1]
	for n: int in copies:
		_fresh(id, n)
		var e := _dummy(_p.position + Vector2(0, -90))
		var first := _hit(e)
		if id == &"killrun":
			var weak := _dummy(_p.position + Vector2(60, -90), {"hp": 0.1})
			_hit(weak)
			assert(weak.dead)
		var then := _hit(e)
		_wait(2.2)
		e.slow_until = 0.0
		got.append([first, then, _hit(e)])
	for i in range(1, copies.size()):
		var want := minf(cap, x * copies[i])
		_say(id, "the blow before x%d" % copies[i], 0.0, float(got[i][0]) / float(got[0][0]) - 1.0)
		_say(id, "the blow while it lasts x%d" % copies[i], want, float(got[i][1]) / float(got[0][1]) - 1.0)
		_say(id, "2.2 s later x%d" % copies[i], 0.0, float(got[i][2]) / float(got[0][2]) - 1.0)


## A real cast into a crowd: how much sooner the button is back, per enemy it hit.
func _check_recast(x: float, x2: float) -> void:
	for crowd: int in [3, 7]:
		var left: Array[float] = []
		var hits := 0
		var most := 0.0                      # (a cooldown never ends before its floor)
		for n in 3:
			_fresh(&"recast", n)
			for i in crowd:
				_dummy(_p.position + Vector2(-60 + 40 * (i % 4), -60 - 40 * (i / 4)))
			_run(0.05)
			var at := _cast()
			assert(at >= 0.0)
			while G.t - at < 3.0:
				_w._step(DT)
			left.append(_p.cd_skill.ready_at - at)
			most = _p.cd_skill.total - (_p.cd_skill.min_ready_at - at)
			hits = _skill_hits.size()
		var paid := mini(hits, Perks.RECAST_MAX)
		_say(&"recast", "%d in the crowd, %d hit" % [crowd, hits], x * paid, left[0] - left[1], 0.02)
		_say(&"recast", "%d in the crowd, %d hit x2" % [crowd, hits], minf(x2 * paid, most), left[0] - left[2], 0.02)


## The skill comes back; how much sooner is it back again when it is used at once, and when it is used later?
func _check_prompt(x: float, x2: float) -> void:
	for wait: float in [0.0, 0.9, 1.1]:
		var left: Array[float] = []
		var most := 0.0                      # (a cooldown never ends before its floor)
		for n in 3:
			_fresh(&"prompt", n)
			_dummy(_p.position + Vector2(0, -90))
			_p.cd_skill.start(0.3)
			_run(0.3 + wait)
			var at := _cast(false)
			assert(at >= 0.0)
			left.append(_p.cd_skill.ready_at - at)
			most = _p.cd_skill.total - (_p.cd_skill.min_ready_at - at)
		var on := 1.0 if wait < 1.0 else 0.0
		_say(&"prompt", "%s used %.1f s after it came back" % ["on" if on > 0.0 else "off", wait], x * on, left[0] - left[1], 0.02)
		_say(&"prompt", "%s used %.1f s after it came back x2" % ["on" if on > 0.0 else "off", wait], minf(x2, most) * on, left[0] - left[2], 0.02)
	var cap: float = Perks.CAPS[&"fx_prompt"]
	_fresh(&"prompt", int(ceil(cap / x)) + 1)
	_dummy(_p.position + Vector2(0, -90))
	_p.cd_skill.start(0.3)
	_run(0.3)
	var at := _cast(false)
	# (a cooldown never ends before its floor)
	_say(&"prompt", "on x%d: the cap" % (int(ceil(cap / x)) + 1), minf(cap, _p.cd_skill.total - (_p.cd_skill.min_ready_at - at)), at + _p.cd_skill.total - _p.cd_skill.ready_at, 0.03)


## Every plain stat a card moves (all of a stat card, the second line of some others): by what the card prints.
func _plain(c: Dictionary) -> void:
	for m: Array in c.mods:
		var stat: StringName = m[0]
		if Stats.is_fx(stat):
			continue
		_fresh(&"", 0)
		var before := _p.stats.get_stat(stat)
		var value := float(m[1 + _tier])
		var card := G.dir.deck.debug_card("stat:%s:%d" % [c.id, _tier], _p)
		(card.apply as Callable).call(_p)
		var after := _p.stats.get_stat(stat)
		var got := after - before
		if stat == &"def":
			got = 1.0 - (1.0 - after) / (1.0 - before)      # armour from two places: each takes its share of what is left
		elif absf(got - value) > 0.0005 and before > 0.0:
			got = after / before - 1.0                      # a multiplying stat
		_say(c.id, "%s (printed: %s)" % [stat, " · ".join(PackedStringArray(card.lines))], value, got, 0.002)


# --- the playthings (PerksToys) ------------------------------------------------------------------------------------------

var _toy_dealt: Array[float] = []        # what the playthings dealt since the last _toys_fresh, hit by hit
var _toy_who: Array[int] = []


func _toys_fresh(id: StringName, n: int) -> void:
	_fresh(id, n)
	_toy_dealt.clear()
	_toy_who.clear()
	_p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if String(h.tag).begins_with("toy_"):
			_toy_dealt.append(h.amount)
			_toy_who.append(e.get_instance_id()), &"check")


## The second number of a card (the first comes with every scene).
func _second(id: StringName) -> float:
	for c in Perks.CARDS:
		if c.id == id:
			return float(c.mods[1][1 + _tier])
	return 0.0


func _toys(kind: Variant) -> int:
	return PerksToys._out(_p, kind).size()


## Runs left and right (never out of the court) until `until` says so. Returns the seconds it took.
func _pace_until(until: Callable, most: float) -> float:
	_p.input_locked = false
	var t := 0.0
	while t < most and not until.call():
		Pad.stick = Vector2.RIGHT if int(t / 0.7) % 2 == 0 else Vector2.LEFT
		_w._step(DT)
		t += DT
	Pad.stick = Vector2.ZERO
	return t


func _check_toy(id: StringName, x: float, x2: float) -> void:
	if id in [&"splash", &"scare", &"close", &"three"] and _p.job.skill_label == "":
		return                                            # (no skill: the deck never deals him these)
	match id:
		&"slip":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				_say(id, "seconds of running for one peel x%d" % n, 1.0 / (x if n == 1 else x2), _pace_until(func() -> bool: return _toys(PerksToys.Peel) > 0, 20.0), 0.35)
			_toys_fresh(id, 1)
			_p.input_locked = false
			_run(8.0)
			_say(id, "peels after standing 8 s", 0.0, _toys(PerksToys.Peel))
			_toys_fresh(id, 1)
			_pace_until(func() -> bool: return false, 6.0 / x)
			_run(0.2)                             # (the oldest is taken away a moment after the new one)
			_say(id, "peels on the floor after running for six", PerksToys.SLIP_MAX, _toys(PerksToys.Peel))
			for big: bool in [false, true]:
				_toys_fresh(id, 1)
				_pace_until(func() -> bool: return _toys(PerksToys.Peel) > 0, 20.0)
				_p.input_locked = true                # (his own blows would freeze the clock)
				_run(1.0)
				var peel: Node2D = PerksToys._out(_p, PerksToys.Peel)[0]
				var e := _w.spawn_enemy(&"grunt", peel.position + Vector2(0, -160), {"instant": true, "hp": 100000.0, "elite": &"swift"} if big else {"instant": true, "hp": 100000.0})
				while not e.targetable or e.state == &"spawn":
					_w._step(DT)
				e.position = peel.position
				_w._step(DT)
				_w._step(DT)
				var down := 0.0
				while e.stun_t > 0.0 and down < 3.0:
					_w._step(DT)
					down += DT
				_say(id, "%s down for" % ("an elite" if big else "a grunt"), PerksToys.SLIP_BIG if big else PerksToys.SLIP_DOWN, down, 0.05)
				_run(0.2)
				_say(id, "the peel is gone, and he stands upright", 0.0, _toys(PerksToys.Peel) + absf(e.rotation))
			for elite: bool in [false, true]:             # four in a row, shoulder to shoulder
				_toys_fresh(id, 1)
				_p.input_locked = true
				_run(0.05)
				var row: Array[Enemy] = []
				for i in 4:
					row.append(_dummy(_p.position + Vector2(-60 + 40 * i, -200), {"elite": &"swift"} if elite else {}))
				var one := _hit(row[0], &"proc", 1.0)
				_toy_dealt.clear()
				PerksToys._fall(_p, row[0], row[0].position)
				_run(0.6)
				_say(id, "%s: everybody who falls is hurt" % ("an elite" if elite else "a grunt"), PerksToys.SLIP_MULT * (1.0 if elite else 1.0 + PerksToys.SLIP_MORE), _toy_dealt.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / one, 0.02)
				_say(id, "%s takes with him" % ("an elite" if elite else "a grunt"), 0.0 if elite else PerksToys.SLIP_MORE, _toys(PerksToys.Fall) - (0 if elite else 1))
		&"splash":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				var e := _dummy(_p.position + Vector2(0, -160))
				var e2 := _dummy(_p.position + Vector2(40, -170))
				_run(0.05)
				var one := _hit(e, &"proc", 1.0)
				_cast()
				var thrown := 0
				var at1 := e.position
				var at2 := e2.position
				for i in 150:
					e.position = at1                      # (his skill itself must not throw the two apart)
					e2.position = at2
					_w._step(DT)
					thrown = maxi(thrown, _toys(PerksToys.Balloon))
				_say(id, "damage x%d" % n, x if n == 1 else x2, _toy_dealt[0] / one if not _toy_dealt.is_empty() else 0.0)
				_say(id, "balloons per cast", 1.0, thrown)
				_say(id, "both are hit, once", 2.0, _toy_dealt.size())
				if n == 1:
					_toys_fresh(id, 1)                 # (without his own skill: some of them slow by themselves)
					e = _dummy(_p.position + Vector2(0, -160))
					e2 = _dummy(_p.position + Vector2(40, -170))
					_p.emit1(&"skill", &"skill")
					_run(1.0)
					_say(id, "wet: speed", PerksToys.SPLASH_SLOW, minf(e.slow_mul, e2.slow_mul))
					var left := 0.0
					while minf(e.speed_mul(), e2.speed_mul()) < 1.0 and left < 5.0:
						_w._step(DT)
						left += DT
					_say(id, "wet: over by itself", 1.0, float(left < PerksToys.SPLASH_WET))
			_toys_fresh(id, 1)
			_cast()
			_run(0.6)
			_say(id, "nobody there: no balloon", 0.0, _toys(PerksToys.Balloon) + _toy_dealt.size())
		&"snow":
			for n: int in [1, 2]:
				for sec: float in [1.7, 0.75]:
					_toys_fresh(id, n)
					_p.position = Vector2(-300, 100)
					var at := Vector2(-300 + _p.stats.get_stat(&"move") * sec + 190.0, 100)
					var e := _dummy(at)
					var one := _hit(e, &"proc", 1.0)
					_p.input_locked = false
					Pad.stick = Vector2.RIGHT
					var ran := 0.0
					var t := 0.0
					while t < sec:
						_w._step(DT)
						t += DT
						e.position = at
						ran += DT * float(_p.vel.length() >= Perks.RUN_SPEED)
					Pad.stick = Vector2.ZERO
					for i in 100:
						_w._step(DT)
					_say(id, "%.1f s of running x%d" % [sec, n], (x if n == 1 else x2) * minf(ran / PerksToys.SNOW_FULL, 1.0), _toy_dealt[0] / one if not _toy_dealt.is_empty() else 0.0, 0.09)
			_toys_fresh(id, 1)
			_dummy(_p.position + Vector2(0, -90))
			_p.input_locked = false
			_run(4.0)
			_say(id, "standing: no ball", 0.0, _toys(PerksToys.Ball) + _toy_dealt.size())
			_toys_fresh(id, 1)                      # he runs away from the only one there is
			_p.position = Vector2(-150, 100)
			_dummy(Vector2(-260, 60))
			_p.input_locked = false
			Pad.stick = Vector2.RIGHT
			_run(0.8)
			Pad.stick = Vector2.ZERO
			_run(1.4)
			_say(id, "nobody ahead: it goes for the one behind", 1.0, _toy_dealt.size())
		&"coins":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				var need := roundi(1.0 / (x if n == 1 else x2))
				var e := _dummy(_p.position + Vector2(0, -90))
				for i in need:
					_say(id, "before coin %d of %d (x%d): crit" % [i + 1, need, n], 0.0, float(_crit_now(e)))
					_dummy(_p.position + Vector2(20, 0), {"hp": 0.1})
					_hit(_w.enemies[-1], &"skill", 1.0)
					_run(0.9)
					_say(id, "it is picked up", 0.0, _toys(PerksToys.Coin))
				if n == 1:
					var kept := _p.pack_keeps()
					_toys_fresh(id, 1)
					_p.unpack_keeps(kept)
					e = _dummy(_p.position + Vector2(0, -90))
					_say(id, "resumed: the next basic is a sure crit", 1.0, float(_crit_now(e)))
				else:
					var hot := 1.3 if _p.job.id == &"axe" else 1.0      # (his own trait: the swing after a kill)
					var full := e.hp
					_say(id, "the next basic is a sure crit", 1.0, float(_crit_now(e)))
					full -= e.hp
					var plain := e.hp
					_crit_now(e)
					plain -= e.hp
					_say(id, "... and worth so many plain ones", _p.stats.get_stat(&"crit_dmg") * (1.0 + PerksToys.COIN_MORE) * hot, full / plain, 0.02)
				_say(id, "the one after it is not", 0.0, float(_crit_now(e)))
			_toys_fresh(id, 1)
			var foe := _dummy(_p.position + Vector2(0, -250), {"hp": 0.1})
			_hit(foe, &"skill", 1.0)
			_run(PerksToys.COIN_LIFE - 0.3)
			_say(id, "a coin still lies there after 3.7 s", 1.0, _toys(PerksToys.Coin))
			_run(0.5)
			_say(id, "gone after 4.2 s", 0.0, _toys(PerksToys.Coin))
			for i in 9:
				_dummy(_p.position + Vector2(-160 + 40 * i, -250), {"hp": 0.1})
			for e3: Enemy in _w.enemies.duplicate():
				_hit(e3, &"skill", 1.0)
			_run(0.5)                             # (a heavy hitter stops the world for a moment)
			_say(id, "at most so many lie about", PerksToys.COIN_MAX, _toys(PerksToys.Coin))
		&"rps":
			var stages := [-1, -1, -1]
			for st in range(1, 60):
				if stages[PerksToys.rps_of(_p, st)] < 0:
					stages[PerksToys.rps_of(_p, st)] = st
			_say(id, "all three hands come up", 0.0, float(stages.count(-1)) if _p.job.skill_label != "" else 0.0)
			for k in 3:
				if stages[k] < 0:
					continue
				var got: Array[float] = []
				for n: int in [0, 1, 2]:
					_toys_fresh(id, n)
					_p.emit1(&"stage_start", stages[k])
					_run(1.2)
					got.append(_rps_value(k))
					if n == 1:
						_p.emit1(&"stage_clear", stages[k])
						_run(0.1)
						_say(id, "%s: over with the round" % ["rock", "scissors", "paper"][k], got[0], _rps_value(k))
				for n: int in [1, 2]:
					var gain := 1.0 - got[n] / got[0] if k == 0 else got[n] / got[0] - 1.0
					_say(id, "%s x%d" % [["rock: less taken", "scissors: attack speed", "paper: skill speed"][k], n], x if n == 1 else x2, gain)
		&"scare":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				_dummy(_p.position + Vector2(0, -170))    # (one of them does not cast with nobody in sight)
				_cast()
				var t := 0.0
				var stood := 0.0
				while t < 6.0:
					var before := G.t
					_w._step(DT)
					t += DT
					stood += (G.t - before) * float(_w.lure != null)      # (the world's clock: it stops for a heavy blow)
				_say(id, "seconds it stands x%d" % n, x if n == 1 else x2, stood, 0.1)
			_toys_fresh(id, 2)
			var foes: Array[Enemy] = []
			for q: Vector2 in [Vector2(80, -60), Vector2(-80, -60)]:
				foes.append(_w.spawn_enemy(&"grunt", _p.position + q, {"instant": true, "hp": 100000.0}))
			_run(0.2)
			_cast()
			_cast_end()
			_run(0.1)
			var there: Vector2 = _w.lure.position
			_p.position = there + Vector2(0, 230)
			_p.input_locked = true
			var hp := _p.hp
			var near := 0.0
			var n_steps := 0
			while _w.lure != null:
				_w._step(DT)
				n_steps += 1
				for e in foes:
					near += float(e.position.distance_to(there) < e.position.distance_to(_p.position)) * 0.5
			_say(id, "they stay with it while it stands", 1.0, near / maxf(n_steps, 1.0), 0.02)
			_say(id, "health he lost meanwhile", 0.0, hp - _p.hp)
			var away := foes[0].position.distance_to(_p.position)
			_run(3.0)
			_say(id, "afterwards they come for him", 1.0, float(foes[0].position.distance_to(_p.position) < away - 50.0))
		&"plane":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				var near_one := _dummy(_p.position + Vector2(0, -80))
				var far_one := _dummy(_p.position + Vector2(100, -330))
				var near_at := near_one.position
				var far_at := far_one.position
				var one := _hit(near_one, &"proc", 1.0)
				_p.input_locked = false
				_p.stats.base[&"aspd"] = 0.01
				var at: Array[float] = []
				var t0 := G.t
				while at.size() < 3 and G.t - t0 < 30.0:
					var had := _toy_dealt.size()
					near_one.position = near_at            # (his own blows push them about)
					far_one.position = far_at
					_w._step(DT)
					if _toy_dealt.size() > had:
						at.append(G.t)
				_say(id, "seconds from one to the next x%d" % n, 1.0 / (x if n == 1 else x2), at[2] - at[1] if at.size() > 2 else 0.0, 0.06)
				_say(id, "damage", PerksToys.PLANE_MULT, _toy_dealt[0] / one)
				_say(id, "the farthest one is hit", 0.0, float(_toy_who.count(near_one.get_instance_id())) + float(far_one.dead))
		&"close":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				_p.cd_skill.start(9.0)
				_run(0.5)
				var was := _p.cd_skill.ready_at
				var foe2 := _dummy(_p.position + Vector2(200, 0))
				foe2.warn_circle(_p.position + Vector2(40, 0), 60.0, 0.6, 3.0)
				var tele: Telegraph = _w.telegraphs[-1]
				while tele.dur - tele.t > 0.22:
					_w._step(DT)
				_p.input_locked = false
				Pad.stick = Vector2.LEFT
				var hp2 := _p.hp
				_run(0.5)
				Pad.stick = Vector2.ZERO
				_say(id, "x%d" % n, x if n == 1 else x2, was - _p.cd_skill.ready_at, 0.02)
				_say(id, "(and he was not hit)", 0.0, hp2 - _p.hp)
		_:
			_check_toy_more(id, x, x2)


# --- ... and the second box (PerksToysMore) ---

func _check_toy_more(id: StringName, x: float, x2: float) -> void:
	match id:
		&"balloon":
			var plain := 0.0
			for n: int in [0, 1, 2]:
				_toys_fresh(id, n)
				if n == 0:
					plain = _hurt(0.05)
					continue
				_p.emit1(&"stage_start", 5)
				_run(1.2)
				_say(id, "it hangs there x%d" % n, 1.0, _toys(PerksToysMore.Air))
				var near_one := _dummy(_p.position + Vector2(70, 0))
				var far_one := _dummy(_p.position + Vector2(0, -230))
				var at := near_one.position
				var at2 := far_one.position
				_say(id, "the first blow x%d" % n, x if n == 1 else x2, 1.0 - _hurt(0.05) / plain, 0.01)
				_run(0.6)
				_say(id, "who stood near is pushed", 1.0, float(near_one.position.distance_to(at) > 50.0))
				_say(id, "who stood far is not", 0.0, far_one.position.distance_to(at2))
				_say(id, "the balloon is gone", 0.0, _toys(PerksToysMore.Air))
				_say(id, "the second blow", 0.0, 1.0 - _hurt(0.05) / plain, 0.01)
				var kept := _p.pack_keeps()
				_p.emit1(&"stage_start", 6)
				_run(1.2)
				_say(id, "the next round has a new one", x if n == 1 else x2, 1.0 - _hurt(0.05) / plain, 0.01)
				_toys_fresh(id, n)
				_p.emit1(&"stage_start", 5)
				_p.unpack_keeps(kept)
				_run(0.2)
				_say(id, "resumed after it burst: none", 0.0, _toys(PerksToysMore.Air) + absf(1.0 - _hurt(0.05) / plain), 0.01)
		&"spring":
			for n: int in [0, 1, 2]:
				_toys_fresh(id, n)
				_p.input_locked = true
				_p.position = Vector2(Cfg.ARENA.end.x - Cfg.ARENA_PAD - 60.0, Cfg.ARENA.get_center().y)
				_run(0.1)
				var pace := _p.stats.get_stat(&"move")
				var plain := _hurt(0.05)
				_run(0.6)
				_p.position = Vector2(Cfg.ARENA.end.x - Cfg.ARENA_PAD - 60.0, Cfg.ARENA.get_center().y)
				_p.input_locked = false
				Pad.stick = Vector2.RIGHT
				var t := 0.0
				var top := 0.0
				var gone := 0.0
				while t < 0.9 and gone < PerksToysMore.SPRING_FAR - 5.0:
					_w._step(DT)
					t += DT
					top = maxf(top, _p.z)
					gone = Cfg.ARENA.end.x - Cfg.ARENA_PAD - _p.position.x if t > 0.3 else 0.0
				Pad.stick = Vector2.ZERO
				if n == 0:
					_say(id, "without the card the edge is an edge", 0.0, gone + top)
					continue
				_say(id, "flung so far, so high x%d" % n, 1.0, float(gone >= PerksToysMore.SPRING_FAR - 5.0 and top > 60.0))
				_say(id, "quicker x%d" % n, minf(x if n == 1 else x2, Stats.CAPS[&"move"] / pace - 1.0), _p.stats.get_stat(&"move") / pace - 1.0)
				_say(id, "takes less x%d" % n, x if n == 1 else x2, 1.0 - _hurt(0.05) / plain, 0.01)
				_wait(PerksToysMore.SPRING_TIME + 0.1)
				_say(id, "over: as quick as before", pace, _p.stats.get_stat(&"move"))
				_say(id, "over: takes what he took", 0.0, 1.0 - _hurt(0.05) / plain, 0.01)
			for n: int in [1, 2]:                   # where he comes down they are trodden on
				_toys_fresh(id, n)
				_p.input_locked = false
				_p.position = Vector2(Cfg.ARENA.end.x - Cfg.ARENA_PAD - 60.0, Cfg.ARENA.get_center().y)
				Pad.stick = Vector2.RIGHT
				for i in 60:                             # (they come when he is in the air: a shooter would stop for them)
					if _p.z > 5.0:
						break
					_w._step(DT)
				var under := _dummy(Vector2(Cfg.ARENA.end.x - Cfg.ARENA_PAD - PerksToysMore.SPRING_FAR, _p.position.y + 60.0))
				var off := _dummy(under.position + Vector2(-200.0, 0.0))
				var spot := under.position
				for i in 42:
					if _toy_dealt.is_empty():
						under.position = spot            # (a pistol would push it away)
					_w._step(DT)
				Pad.stick = Vector2.ZERO
				_say(id, "comes down on one, in ATK x%d" % n, _second(id) * n, (_toy_dealt[0] if not _toy_dealt.is_empty() else 0.0) / _p.atk(), 0.01)
				_say(id, "... and on nobody else x%d" % n, 1.0, float(_toy_who == [under.get_instance_id()] and off.hp == off.max_hp))
			_toys_fresh(id, 1)                      # along the edge, and leaning on it: nothing
			_p.input_locked = false
			_p.position = Vector2(Cfg.ARENA.end.x - Cfg.ARENA_PAD, Cfg.ARENA.get_center().y)
			_dummy(_p.position + Vector2(-60, -60))
			var high := 0.0
			for i in 90:
				Pad.stick = Vector2(0.25, -0.95) if i < 45 else Vector2.RIGHT
				_w._step(DT)
				if i < 45 or i > 60:
					high = maxf(high, _p.z)
			Pad.stick = Vector2.ZERO
			_say(id, "along the edge nothing happens", 0.0, high)
		&"star":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				var e := _dummy(_p.position + Vector2(0, -250))
				var one := _hit(e, &"proc", 1.0)
				_p.emit1(&"stage_start", 5)
				_p.input_locked = false
				_wait(PerksToysMore.STAR_AT - 0.3)
				_say(id, "not yet", 0.0, _toys(PerksToysMore.Fallen))
				_wait(1.6)
				_say(id, "one lies there", 1.0, _toys(PerksToysMore.Fallen))
				_say(id, "nothing for looking at it", one, _hit(e, &"proc", 1.0))
				var star := PerksToys._out(_p, PerksToysMore.Fallen)[0]
				_say(id, "it is on the floor, and not at his feet", 1.0, float(Cfg.ARENA.grow(-Cfg.ARENA_PAD).has_point(star.position) and star.position.distance_to(_p.position) > 150.0))
				_p.position = star.position + Vector2(20, 0)
				_run(0.1)
				_say(id, "picked up x%d" % n, x if n == 1 else x2, _hit(e, &"proc", 1.0) / one - 1.0)
				_wait(9.0)
				_say(id, "it stays, and there is no second one", x if n == 1 else x2, _hit(e, &"proc", 1.0) / one - 1.0 + _toys(PerksToysMore.Fallen))
				var kept := _p.pack_keeps()
				_p.emit1(&"stage_clear", 5)
				_say(id, "over with the round", one, _hit(e, &"proc", 1.0))
				_toys_fresh(id, n)
				e = _dummy(_p.position + Vector2(0, -250))
				_p.emit1(&"stage_start", 5)
				_p.unpack_keeps(kept)
				_say(id, "resumed: he still has it", x if n == 1 else x2, _hit(e, &"proc", 1.0) / one - 1.0)
			_toys_fresh(id, 1)
			_dummy(_p.position + Vector2(0, -250))
			_p.emit1(&"stage_start", 5)
			_p.input_locked = false
			_wait(PerksToysMore.STAR_AT + 1.0)
			_p.stats.base[&"move"] = 0.0
			_p.stats._dirty = true
			var lies := PerksToys._out(_p, PerksToysMore.Fallen)[0].position        # (200 px away, on the side with room)
			_p.position = lies + Vector2(0, 200.0 if lies.y < Cfg.ARENA.get_center().y else -200.0)
			_wait(6.6)
			_say(id, "it lies there for eight seconds", 1.0, _toys(PerksToysMore.Fallen))
			_wait(1.4)
			_say(id, "then it is gone, and none comes after it", 0.0, _toys(PerksToysMore.Fallen))
			_wait(4.0)
			_say(id, "none comes after it", 0.0, _toys(PerksToysMore.Fallen))
		&"flick":
			for n: int in [1, 2]:
				for kind: String in ["a grunt", "an elite", "a boss"]:
					_toys_fresh(id, n)
					var o := {"instant": true, "hp": 100000.0}
					if kind == "an elite":
						o["elite"] = &"swift"
					var e := _w.spawn_enemy(&"grunt", _p.position + Vector2(40, -170), o)
					var far_one := _w.spawn_enemy(&"grunt", _p.position + Vector2(-200, -330), {"instant": true, "hp": 100000.0})
					while not e.targetable or e.state == &"spawn":
						_w._step(DT)
					e.is_boss = kind == "a boss"
					e.position = _p.position + Vector2(40, -170)
					var one := _hit(e, &"proc", 1.0)
					var sure := float(Perks.CARDS.filter(func(c: Dictionary) -> bool: return c.id == id)[0].mods[1][1 + _tier])
					_p.stats.base[&"aspd"] = 0.01                # (his own blows would throw them about)
					_p.stats._dirty = true
					_p.input_locked = false
					_p.emit1(&"stage_start", 5)
					var t := 0.0
					while e.stun_t <= 0.0 and t < 4.0:
						_w._step(DT)
						t += DT
					var want := (x if n == 1 else x2) * (1.0 if kind == "a grunt" else (PerksToysMore.FLICK_ELITE if kind == "an elite" else 0.3))
					_say(id, "%s sees stars x%d" % [kind, n], want, e.stun_t, 0.06)
					_say(id, "the other one does not", 0.0, far_one.stun_t)
					_say(id, "%s: damage, once x%d" % [kind, n], sure * n, _toy_dealt[0] / one if _toy_dealt.size() == 1 else -1.0, 0.02)
					_run(0.1)
					_say(id, "it goes round over his head", 1.0, _toys(PerksToysMore.Dizzy))
					var kept := _p.pack_keeps()
					_wait(want + 1.2)
					_say(id, "%s: over" % kind, 0.0, maxf(e.stun_t, 0.0) + maxf(far_one.stun_t, 0.0) + _toys(PerksToysMore.Dizzy) + _toys(PerksToysMore.Finger))
					if kind == "a grunt":
						_p.emit1(&"stage_start", 5)
						_p.unpack_keeps(kept)
						_wait(2.0)
						_say(id, "resumed after it: no second one", 0.0, maxf(e.stun_t, 0.0) + maxf(far_one.stun_t, 0.0))
						_p.emit1(&"stage_start", 6)
						_wait(1.4)
						_say(id, "the next round has one", 1.0, float(maxf(e.stun_t, far_one.stun_t) > 0.0))
						_toy_dealt.clear()
						_wait(PerksToysMore.FLICK_EVERY - 1.6)
						_say(id, "not again before 8 s are over", 0.0, _toy_dealt.size())
						_wait(2.4)
						_say(id, "... then again", 1.0, float(_toy_dealt.size() > 0))
			# whom he is thrown into goes down for a second too, and that is all: the words promise no damage
			_toys_fresh(id, 1)
			var hit := _w.spawn_enemy(&"grunt", _p.position + Vector2(40, -170), {"instant": true, "hp": 100000.0})
			var beside := _w.spawn_enemy(&"grunt", _p.position + Vector2(50, -214), {"instant": true, "hp": 100000.0})
			while not hit.targetable or hit.state == &"spawn" or not beside.targetable or beside.state == &"spawn":
				_w._step(DT)
			hit.position = _p.position + Vector2(40, -170)
			beside.position = _p.position + Vector2(50, -214)
			_p.stats.base[&"aspd"] = 0.01
			_p.stats._dirty = true
			_p.input_locked = false
			_p.emit1(&"stage_start", 5)
			var fell := 0.0
			for _i in int(3.0 / DT):
				_w._step(DT)
				fell = maxf(fell, beside.stun_t)
			_say(id, "the one he is thrown into falls", PerksToys.SLIP_DOWN, fell, 0.06)
			_say(id, "... and is not hurt", 0.0, beside.max_hp - beside.hp)
		&"pebble":
			for n: int in [1, 2]:
				for two: bool in [true, false]:
					_toys_fresh(id, n)
					var e := _dummy(_p.position + Vector2(0, -90))
					if two:
						_dummy(_p.position + Vector2(90, -190))
					var one := _hit(e, &"proc", 1.0)
					var spot := _p.position
					_p.input_locked = false
					_p.emit2(&"basic_swing", 1, &"")
					var most := 0
					for i in 75:
						_w._step(DT)
						_p.position = spot
						most = maxi(most, _toys(PerksToysMore.Stone))
					_say(id, "%s: blows of one throw" % ("two there" if two else "one there"), 2.0, _toy_dealt.size())
					if _toy_dealt.size() == 2:
						_say(id, "damage x%d" % n, x if n == 1 else x2, _toy_dealt[0] / one)
						_say(id, "damage, the second x%d" % n, x if n == 1 else x2, _toy_dealt[1] / one)
						_say(id, "on %s" % ("two heads" if two else "the same head"), float(two), float(_toy_who[0] != _toy_who[1]))
					_say(id, "one pebble, whatever he swings", 1.0, most)
			_toys_fresh(id, 1)
			var foe := _dummy(_p.position + Vector2(0, -300))
			_p.stats.base[&"aspd"] = 0.01
			_p.stats._dirty = true
			_p.emit2(&"basic_swing", 1, &"")
			_run(1.6)
			_say(id, "it came back and lies there", 1.0, _toys(PerksToysMore.Stone))
			_p.emit2(&"basic_swing", 2, &"")
			_run(0.6)
			_say(id, "not in his hand: no throw", 2.0, _toy_dealt.size())
			_p.position = PerksToys._out(_p, PerksToysMore.Stone)[0].position
			_run(0.1)
			_say(id, "picked up", 0.0, _toys(PerksToysMore.Stone))
			_p.position = foe.position + Vector2(0, 300)
			_p.emit2(&"basic_swing", 3, &"")
			_run(0.8)
			_say(id, "thrown again at once", 4.0, _toy_dealt.size())
			_wait(PerksToysMore.STONE_KEEP)
			_say(id, "left there: gone, he has another", 0.0, _toys(PerksToysMore.Stone))
			_p.emit2(&"basic_swing", 4, &"")
			_run(0.8)
			_say(id, "... and throws it", 6.0, _toy_dealt.size())
		&"giftbox":
			var stages := [-1, -1, -1, -1]
			for st in range(1, 80):
				if stages[PerksToysMore.gift_of(st)] < 0:
					stages[PerksToysMore.gift_of(st)] = st
			_say(id, "all four things come up", 0.0, float(stages.count(-1)))
			for k in 4:
				if stages[k] < 0:
					continue
				for n: int in [1, 2]:
					_toys_fresh(id, n)
					var e := _dummy(_p.position + Vector2(0, -400))
					var was := _gift_value(k, e)
					_run(0.6)
					_p.stats.base[&"aspd"] = 0.01
					_p.stats._dirty = true
					var was2 := _p.stats.get_stat(&"aspd")
					_p.input_locked = false
					_p.emit1(&"stage_start", stages[k])
					_wait(2.0)
					_say(id, "a box stands there", 1.0, _toys(PerksToysMore.Parcel))
					_wait(1.0)
					if n == 2:                                   # he goes and opens it; or he waits
						_p.position = PerksToys._out(_p, PerksToysMore.Parcel)[0].position
						_wait(0.1)
					else:
						_wait(PerksToysMore.BOX_WAIT - 2.2)
					var now := _gift_value(k, e)
					var gain := _p.stats.get_stat(&"aspd") / was2 - 1.0 if k == 1 else (1.0 - now / was if k == 3 else now / was - 1.0)
					var due := x if n == 1 else x2
					if k == 0:
						due = minf(due, Stats.CAPS[&"move"] / was - 1.0)
					_say(id, "%s x%d" % [["quicker", "strikes more often", "strikes harder", "takes less"][k], n], due, gain, 0.01)
					_say(id, "... and only that", 1.0, float(is_equal_approx(_p.stats.get_stat(&"move"), _p.stats.base[&"move"])) if k != 0 else 1.0)
					var kept := _p.pack_keeps()
					_wait(PerksToysMore.BOX_TIME + 0.2)
					_say(id, "over after ten seconds; the box is gone", 0.0, absf(_gift_value(k, e) / was - 1.0) * float(k != 1) + absf(_p.stats.get_stat(&"aspd") / was2 - 1.0) + _toys(PerksToysMore.Parcel), 0.01)
					if n == 1:
						_p.emit1(&"stage_start", stages[k])
						_p.unpack_keeps(kept)
						_wait(PerksToysMore.BOX_WAIT + 2.0)
						_say(id, "resumed after it: no second box", 0.0, _toys(PerksToysMore.Parcel) + float(_p.stats.has(&"perk_gift")))
						_p.emit1(&"stage_clear", stages[k])
						_wait(1.0)
						_say(id, "the last one of a round leaves a box behind", 1.0, _toys(PerksToysMore.Parcel))
						_wait(PerksToysMore.BOX_WAIT + 1.0)
						_say(id, "it stays shut", 0.0, float(_p.stats.has(&"perk_gift")))
						_p.emit1(&"stage_start", stages[0])
						_wait(PerksToysMore.BOX_WAIT + 1.4)
						_say(id, "and the next round has one that opens", 1.0, float(_p.stats.has(&"perk_gift")))
		&"ouch":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				var foes: Array[Enemy] = []
				for q: Vector2 in [Vector2(90, -90), Vector2(-120, -60), Vector2(0, -330)]:
					var e := _w.spawn_enemy(&"grunt", _p.position + q, {"instant": true, "hp": 100000.0})
					while not e.targetable or e.state == &"spawn":
						_w._step(DT)
					foes.append(e)
				for i in 3:
					foes[i].position = _p.position + [Vector2(90, -90), Vector2(-120, -60), Vector2(0, -330)][i]
				_hurt(0.05)
				while foes[0].stare_until < 0.0 and _p.hp > 0.0:      # (the blow itself stops the world for a moment)
					_w._step(DT)
				var at := foes[0].position
				var until := foes[0].stare_until - G.t
				_say(id, "they stare for x%d" % n, x if n == 1 else x2, until, 0.05)
				_say(id, "the far one does not", 1.0, float(foes[2].stare_until < 0.0))
				_wait(maxf(until - 0.1, 0.0))
				_say(id, "and do not come nearer meanwhile", 0.0, float(foes[0].position.distance_to(at) > 12.0))
				_wait(1.0)
				_say(id, "then they do", 1.0, float(foes[0].position.distance_to(at) > 12.0 or foes[0].state != &"idle"))
				var before := foes[0].stare_until
				_hurt(0.05)
				_run(0.3)
				_say(id, "struck again within 5 s: nothing", before, foes[0].stare_until)
				_p.invuln_until = G.t + 99.0
				_wait(PerksToysMore.OUCH_GAP)
				foes[0].position = _p.position + Vector2(60, 0)
				_hurt(0.05)
				_run(0.3)
				_say(id, "5 s later: again", 1.0, float(foes[0].stare_until > G.t))
				_p.invuln_until = G.t + 99.0
				_run(1.6 + x2)
				_say(id, "both feet on the ground again", 0.0, _p.z)
		&"three":
			for n: int in [1, 2]:
				_toys_fresh(id, n)
				var e := _dummy(_p.position + Vector2(0, -250))
				var one := _hit(e, &"skill", 1.0)
				var plain := _hit(e, &"basic", 1.0)
				for i in 7:
					_p.cast_id += 1
					var early := _hit(e, &"skill", 1.0) / one - 1.0        # (some land before the cast is told)
					_p.emit1(&"skill", &"skill")
					var on := (x if n == 1 else x2) * float(i % 3 == 2)
					_say(id, "cast %d x%d" % [i + 1, n], on, _hit(e, &"skill", 1.0) / one - 1.0)
					_say(id, "cast %d, a hit before the count" % (i + 1), on, early)
					_say(id, "basics do not care", plain, _hit(e, &"basic", 1.0))
					_run(0.3)
			_toys_fresh(id, 1)
			_p.emit1(&"skill", &"skill")
			_p.cast_id += 1
			_p.emit1(&"skill", &"skill")
			var kept := _p.pack_keeps()
			_toys_fresh(id, 1)
			_p.unpack_keeps(kept)
			var e := _dummy(_p.position + Vector2(0, -250))
			_p.cast_id += 5
			_p.emit1(&"skill", &"skill")
			var third := _hit(e, &"skill", 1.0)
			_p.cast_id += 1
			_p.emit1(&"skill", &"skill")
			_say(id, "resumed at two: the next one is the third", x, third / _hit(e, &"skill", 1.0) - 1.0)


func _gift_value(k: int, e: Enemy) -> float:
	match k:
		0: return _p.stats.get_stat(&"move")
		2: return _hit(e, &"proc", 1.0)
		3: return _hurt(0.05)
	return 1.0


func _rps_value(k: int) -> float:
	match k:
		0: return _hurt(0.05)
		1: return _p.stats.get_stat(&"aspd")
	return 1.0 / _p.skill_cd_for(10.0)


## One basic hit that could not crit by itself: did it?
func _crit_now(e: Enemy) -> bool:
	var h := Hit.make(&"basic", 0.1, &"light")
	h.origin = _p.position
	h.can_crit = false
	h.swing_id = _p.begin_swing()
	_w.hit_one(e, h)
	return h.crit
