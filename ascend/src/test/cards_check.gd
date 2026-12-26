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
			await get_tree().process_frame
	for c in Deck.STAT_CARDS:
		if only.is_empty() or String(c.id) in only:
			_plain(c)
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

## What a job does by itself would be read into the card's number: the knight's shield (it stops a blow every
## few seconds, and his next one is harder), the archer's standing speed, the driver's gears, and what the
## hacker's viruses and the cook's hot pan add to a blow are switched off. (The hacker's skill IS his viruses:
## that one keeps its damage.)
static func quiet_job(p: Player) -> void:
	var knight := p.job.id == &"knight"
	p.on(&"update", func(_dt: float) -> void:
		p.stats.remove(&"archer_steady")
		p.stats.remove(&"driver_gear")
		if knight:
			p.job.set(&"_block_at", G.t + 99.0), &"check")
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
	var num := line.trim_prefix(parts[0]).trim_suffix(parts[1])
	assert(num.is_valid_float())
	return num.to_float() * (1.0 if (c.get("units", [""]) as Array)[0] == "n" else 0.01)


# --- one card ----------------------------------------------------------------------------------------------

func _rule(c: Dictionary) -> void:
	var id: StringName = c.id
	_fresh(id, 0)
	var x := _printed(c)
	var cap: float = Perks.CAPS.get(c.mods[0][0], 99.0)
	var x2 := minf(x * 2.0, cap)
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
			_say(id, "x2", x2, _crits(id, 2, true) - base, 0.025)
			_say(id, "off (healthy enemy)", 0.0, _crits(id, 1, false) - base, 0.025)
			return
		&"leech", &"leech_skill", &"leech_low", &"leech_big":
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
			return
		&"rest", &"fifth", &"after":
			_real_swings(id, x, x2)
			return
	# everything else: the same scene without and with the card. gain = with / without - 1 (or 1 - with / without)
	var less := id in [&"stand", &"shots", &"heavy", &"cover", &"slow", &"steady", &"hold", &"crowd", &"brace", &"rare"]
	for scene: String in _scenes(id):
		var off := scene.begins_with("off")
		var zero := _scene(id, 0, scene)
		var one := _scene(id, 1, scene)
		var two := _scene(id, 2, scene)
		var s := -1.0 if less else 1.0
		var k := 1.0
		if id == &"long":
			k = float(scene.get_slice(" ", 1).to_int())         # "on 2 steps"
		_say(id, scene, 0.0 if off else x * k, s * (one / zero - 1.0), maxf(0.05, x * 0.08) if scene.contains("slide") else 0.004)
		if off:
			continue
		if id in [&"escape", &"killrun"]:
			x2 = minf(x2, float(Stats.CAPS[&"move"]) / zero - 1.0)      # (nobody runs faster than that)
		_say(id, scene + " x2", x2 * k, s * (two / zero - 1.0), maxf(0.09, x2 * 0.08) if scene.contains("slide") else 0.004)
		if scene == _scenes(id)[0] and Perks.CAPS.has(c.mods[0][0]) and not scene.contains("slide"):
			# as many copies as it takes to get past the cap of the card
			var n := int(ceil(cap / x)) + 1
			var most := cap if not id in [&"escape", &"killrun"] else minf(cap, float(Stats.CAPS[&"move"]) / zero - 1.0)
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
		&"revenge": return ["on just hurt", "on after 3.9 s", "off never hurt", "off after 4.1 s"]
		&"shots": return ["on stone", "on slinger", "on sniper", "on shaman", "on mortar", "off grunt", "off blow"]
		&"heavy": return ["on 11 % blow", "off 9 % blow"]
		&"cover": return ["on after 2.9 s", "off before any cast", "off after 3.1 s"]
		&"push": return ["on basic", "on basic, px of the slide", "off skill hit"]
		&"killrun": return ["on just killed", "on after 1.9 s", "off after 2.1 s"]
		&"slow": return ["on just hit", "on after 1.9 s", "off after 2.1 s"]
		&"steady": return ["on stun", "on push", "on px of the slide"]
		&"lone": return ["on alone", "on the next one 140 px away", "off the next one 120 px away"]
		&"ranged": return ["on slinger", "on shaman", "on sniper", "on mortar", "off grunt"]
		&"wall": return ["on 80 px from the left", "on 80 px from the top", "off 100 px from the left"]
		&"combo": return ["on just struck", "on after 2.9 s", "off never struck", "off after 3.1 s", "off another basic"]
		&"follow": return ["on after 0.5 s", "on after 4.9 s", "on a coin of the pig after 0.5 s", "off before any cast", "off after 5.1 s", "off own blow after 0.5 s"]
		&"fresh": return ["on first", "on first of the next enemy", "on first, a coin of the pig", "off second", "off own blow"]
		&"dodge": return ["on just out", "on after 2.9 s", "off after 3.1 s", "off never in one", "off it went off over him", "off its enemy fell"]
		&"halt": return ["on just stopped", "on after 1.9 s", "off after 2.1 s", "off after a run of 0.8 s", "off still running"]
		&"hold": return ["on ready", "off running"]
		&"crowd": return ["on three near", "off two near, one away"]
		&"brace": return ["on just hurt", "on after 2.9 s", "off never hurt", "off after 3.1 s"]
		&"rare": return ["on never hurt", "on after 10.1 s", "off after 9.8 s"]
		&"escape": return ["on in the red", "off beside it", "off it went off"]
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
		&"shots":
			return _shot_scene(scene.get_slice(" ", 1))
		&"heavy":
			return _hurt(scene.get_slice(" ", 1).to_float() * 0.01)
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
		&"push":
			var e := _dummy(here + step * 150.0)
			_run(0.05)
			var from := e.position
			var h := Hit.make(&"basic" if scene.begins_with("on") else &"skill", 1.0, &"heavy")
			h.can_crit = false
			h.origin = here
			_w.hit_one(e, h)
			if not scene.contains("slide"):
				return e.push.length_squared()              # (the ordered distance: Actor.knockback)
			_run(0.8)
			return e.position.distance_to(from)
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
		&"steady":
			_hurt(0.05)
			if scene == "on stun":
				return _p.stun_t
			if scene == "on push":
				return _p.push.length_squared()
			var from := _p.position
			_run(0.6)
			return _p.position.distance_to(from)
		&"lone":
			var e := _dummy(here + step * 150.0)
			_dummy(e.position + Vector2(140.0 if scene.contains("140") else 120.0 if scene.contains("120") else 260.0, 0))
			return _hit(e)
		&"ranged":
			return _hit(_dummy(here + step * 150.0, {"kind": StringName(scene.get_slice(" ", 1))}))
		&"wall":
			var e := _dummy(here)
			var d := scene.get_slice(" ", 1).to_float() + e.radius
			e.position = Vector2(Cfg.ARENA.position.x + d, Cfg.ARENA.get_center().y) if scene.ends_with("left") else Vector2(Cfg.ARENA.get_center().x, Cfg.ARENA.position.y + d)
			return _hit(e)
		&"combo":
			var e := _dummy(here + step * 150.0)
			if not scene.contains("never"):
				_hit(e)
			if scene.contains(" s"):
				_wait(_after(scene))
			return _hit(e, &"basic" if scene.contains("basic") else &"skill")
		&"follow":
			var e := _dummy(here + step * 120.0)
			if not scene.contains("before"):
				var at := _cast()
				assert(at >= 0.0)
				while G.t - at < _after(scene):
					_w._step(DT)
			if scene.contains("coin"):
				return _coin(e)
			return _hit(e, &"basic" if scene.contains("own") else &"proc")
		&"fresh":
			var e := _dummy(here + step * 150.0)
			if scene.contains("next") or scene.contains("second"):
				_hit(e, &"proc")
			if scene.contains("next"):
				e = _dummy(here + step * 150.0 + Vector2(60, 0))
			if scene.contains("coin"):
				return _coin(e)
			return _hit(e, &"basic" if scene.contains("own") else &"proc")
		&"dodge", &"escape":
			var e := _dummy(here + step * 400.0)
			var foe := _dummy(here + Vector2(200, 0))
			foe.warn_circle(here + (Vector2(150, 0) if scene.contains("never") or scene.contains("beside") else Vector2.ZERO), 60.0, 0.5, 3.0)
			_run(0.2)
			if id == &"escape":
				if scene.contains("went off"):
					_run(0.5)
				return _p.stats.get_stat(&"move")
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
		&"hold":
			if scene == "on ready":
				_p.cd_skill.reset()
			else:
				_p.cd_skill.start(5.0)
			return _hurt(0.05)
		&"crowd":
			for i in 3:
				var e := _dummy(here)
				var d := 200.0 if i == 2 and scene.begins_with("off") else 110.0
				e.position = here + Vector2.from_angle(TAU * i / 3.0) * (d + e.radius)
			return _hurt(0.05)
		&"brace", &"rare":
			if not scene.contains("never"):
				_hurt(0.03)
			if scene.contains(" s"):
				_wait(_after(scene))
			return _hurt(0.05)
	return 0.0


static func _after(scene: String) -> float:
	return scene.get_slice("after ", 1).to_float()


## A real shooter (its own AI) against a hero who stands still; the first blow that lands. "blow": a plain
## hit without a shooter; "stone": a thrown stone by itself.
func _shot_scene(kind: String) -> float:
	_p.input_locked = true
	if kind == "blow":
		return _hurt(0.05)
	var hp := _p.hp
	if kind == "stone":
		_w.shoot({"team": 1, "pos": _p.position + Vector2(0, -200), "vel": Vector2(0, 500), "amount": 5.0, "range": 600.0})
	else:
		_w.spawn_enemy(StringName(kind), _p.position + Vector2(0, -90.0 if kind == "grunt" else -330.0), {"instant": true, "hp": 100000.0})
	for i in 900:
		_w._step(DT)
		if _p.hp < hp:
			return hp - _p.hp
	push_error("cards_check: nothing landed (%s)" % kind)
	return NAN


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
	var big := id == &"leech_big" and on
	var e := _dummy(_p.position + Vector2(0, -300), {"elite": &"swift"} if big else {})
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
	_w.set_stage(6)
	_hit(e, &"skill", 400.0)
	_run(1.25)                               # (more than a second: the hit's freeze stops his clock too)
	was = _p.hp
	_hit(e, &"skill", 400.0)
	_say(id, "the next round pays again", Player.LS_SEC, (_p.hp - was) / _p.max_hp)


func _shell(n: int, rounds: int) -> float:
	_fresh(&"shell", n)
	for i in rounds:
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


## A real cast into a crowd: how much sooner the button is back, per enemy it hit.
func _check_recast(x: float, x2: float) -> void:
	for crowd: int in [3, 7]:
		var left: Array[float] = []
		var hits := 0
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
			hits = _skill_hits.size()
		var paid := mini(hits, Perks.RECAST_MAX)
		_say(&"recast", "%d in the crowd, %d hit" % [crowd, hits], x * paid, left[0] - left[1], 0.02)
		_say(&"recast", "%d in the crowd, %d hit x2" % [crowd, hits], x2 * paid, left[0] - left[2], 0.02)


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


## A plain stat card: the stat moves by what the card prints.
func _plain(c: Dictionary) -> void:
	_fresh(&"", 0)
	var stat: StringName = c.mods[0][0]
	var before := _p.stats.get_stat(stat)
	var value := float(c.mods[0][1 + _tier])
	var card := G.dir.deck.debug_card("stat:%s:%d" % [c.id, _tier], _p)
	(card.apply as Callable).call(_p)
	var after := _p.stats.get_stat(stat)
	var got := after - before
	if stat == &"def":
		got = 1.0 - (1.0 - after) / (1.0 - before)      # armour from two places: each takes its share of what is left
	elif absf(got - value) > 0.0005 and before > 0.0:
		got = after / before - 1.0                      # a multiplying stat
	_say(c.id, "%s (printed: %s)" % [stat, card.value], value, got, 0.002)
