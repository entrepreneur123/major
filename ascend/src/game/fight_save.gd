class_name FightSave
## The fight in progress, as plain data: what a run that is LEFT in the middle of a round needs to go on
## from that very moment (Director.save_on_leave / resume_run; it is the "fight" entry of Save.run).
## Without it a run comes back at the start of its round and every enemy already beaten stands again.
##
## Kept: every enemy still standing (kind, place, health, what makes it an elite or a champion, whether it
## still waits at its post), which wave is next and when, the round's clocks, the hero's place, shield and
## cooldowns. NOT kept: attacks in the air (warnings, stones, craters), half-finished swings, and what wears off
## a foe by itself within seconds (a poison, a slow, a virus, the weaker blows that go with it). Everybody
## comes back standing, and nobody may attack for READY seconds while the world eases in.
##
## Places are stored in authored court coordinates (Cfg.unplace_y), so a run saved on one screen fits
## another. The formation itself is not stored: it is the same for the same stage (Formations.stage), and
## a save whose wave it no longer has is refused — the round then opens from its start.
##
## A real boss (Director.boss_ref) is a foe like the others, marked "boss": it comes back with the health it
## had, from its first stance.
##
##   {"wave", "age" (seconds since it arrived), "squad", "t" (stage_time), "combo", "frenzy", "mid",
##    "hero": {"x", "y", "face", "shield", "cd": [left, total, floor], "cd2": […]},
##    "foes": [{"kind", "x", "y", "hp" (0..1), "face", "o": {spawn opts that shape it}, "squad",
##              "px", "py" (its post), "free" (seconds since it left it)  |  "wait" (seconds until it leaves),
##              "how", "delay" (it has not arrived yet), "plate" (강철 plating left), "own" (Enemy.keep: what its kind has to remember)}]}

const READY := 1.1                      # seconds the world eases in, and nobody may start an attack
const SHAPE: Array[String] = ["elite", "champ", "title", "hp_mul", "size", "hp", "dmg", "row", "wake", "wake_r"]


## {} = there is no fight worth keeping (the round has not begun, or is won): resume at the round's start.
static func pack(dir: Director) -> Dictionary:
	if dir.phase != Director.Phase.FIGHT or dir.form.is_empty() or (dir.wave < 1 and not dir._real_boss):
		return {}
	var w := dir.world
	var p := w.player
	var foes: Array = []
	for e in w.enemies:
		if not e.dead and e.hp > 0.0:
			var d := _pack_foe(e)
			if e == dir.boss_ref:
				d["boss"] = true
			foes.append(d)
	return {
		"wave": dir.wave, "age": G.t - dir._wave_at, "squad": dir._squad, "t": dir.stage_time, "combo": dir._round_combo,
		"frenzy": w.frenzy, "mid": dir._midline_armed, "foes": foes,
		"hero": {"x": p.position.x, "y": Cfg.unplace_y(p.position.y), "face": p.facing, "shield": p.shield,
			"cd": _pack_cd(p.cd_skill), "cd2": _pack_cd(p.cd_sub), "calm": Prisms.barrier_calm(p),
			"leech": p.leeched()},
	}


static func _pack_foe(e: Enemy) -> Dictionary:
	var shape := {}
	for k in SHAPE:
		if e.born.has(k):
			shape[k] = e.born[k]
	var d := {
		"kind": String(e.kind), "x": e.position.x, "y": Cfg.unplace_y(e.position.y), "hp": clampf(e.hp / maxf(e.max_hp, 0.01), 0.0, 1.0),
		"face": e.facing, "o": shape, "squad": e.squad,
	}
	if e.plating > 0:
		d["plate"] = e.plating
	var own := e.keep()
	if not own.is_empty():
		d["own"] = own
	if e.has_post:
		d["px"] = e.post.x
		d["py"] = Cfg.unplace_y(e.post.y)
		if e.posted:
			d["wait"] = maxf(0.0, e.release_at - G.t)
			if e.arrival != &"" or e.state == &"spawn":
				d["how"] = e.born.get("arrive", &"stand")
				d["delay"] = maxf(0.0, e.spawn_delay)
		else:
			d["free"] = maxf(0.0, G.t - e._leash_t0)
	return d


static func _pack_cd(cd: Cooldown) -> Array:
	return [cd.left(), cd.total, maxf(0.0, cd.min_ready_at - G.t)]


## Put the fight back on the floor. The Director has opened the stage (stage, world.set_stage) and the
## hero is rebuilt. False (and nothing on the floor) when the data does not fit this stage any more.
static func unpack(dir: Director, f: Dictionary) -> bool:
	var w := dir.world
	var p := w.player
	var form := dir._load_form()
	var real := dir.is_boss_stage and EnemyDB.exists(EnemyDB.boss_for(dir.stage))
	var waves := 1 if real else (form.get("waves", []) as Array).size()
	var wave := int(f.get("wave", 0))
	if wave < (0 if real else 1) or wave > waves or not (f.get("foes") is Array) or not (f.get("hero") is Dictionary):
		return false
	var bosses := 0
	for raw: Variant in f.foes:
		if not (raw is Dictionary) or not EnemyDB.exists(StringName(String((raw as Dictionary).get("kind", "")))):
			return false
		bosses += 1 if (raw as Dictionary).has("boss") else 0
	if bosses != (1 if real else 0):
		return false
	dir.form = form
	dir.waves = waves
	dir.wave = wave
	dir.phase = Director.Phase.FIGHT
	dir._phase_t = 0.0
	dir._real_boss = real
	dir.boss_ref = null
	dir.champ_ref = null
	dir._fin_stage = -1
	dir._wave_at = G.t - float(f.get("age", 0.0))
	dir._squad = int(f.get("squad", wave))
	dir.stage_time = maxf(0.0, float(f.get("t", 0.0)))
	dir._save_t = dir.stage_time + Director.AUTOSAVE
	dir._round_combo = int(f.get("combo", 0))
	dir._midline_armed = bool(f.get("mid", false))
	w.frenzy = bool(f.get("frenzy", false))
	var hero: Dictionary = f.hero
	p.position = Mx.clamp_to_rect(Vector2(float(hero.get("x", 0.0)), Cfg.place_y(float(hero.get("y", 0.0)))), Cfg.ARENA, Cfg.ARENA_PAD)
	p.facing = 1 if int(hero.get("face", 1)) >= 0 else -1
	w.snap_camera()
	for d: Dictionary in f.foes:
		_unpack_foe(dir, d)
	# what opens with a round (a prism's shield, a build's stacks) opens here too; the shield and the
	# cooldowns he really had are laid over it
	p.emit1(&"stage_start", dir.stage)
	p.shield = maxf(0.0, float(hero.get("shield", 0.0)))
	_unpack_cd(p.cd_skill, hero.get("cd", []))
	_unpack_cd(p.cd_sub, hero.get("cd2", []))
	Prisms.set_barrier_calm(p, float(hero.get("calm", 0.0)))
	p.set_leeched(float(hero.get("leech", 0.0)))
	p.set_invuln(READY)
	p.input_locked = false
	return true


static func _unpack_foe(dir: Director, d: Dictionary) -> void:
	var w := dir.world
	var opts: Dictionary = (d.get("o", {}) as Dictionary).duplicate()
	var waits := d.has("wait")
	var coming := d.has("how")              # it was still on its way in: it comes in again
	var at := Vector2(float(d.get("x", 0.0)), Cfg.place_y(float(d.get("y", 0.0))))
	var post := Vector2(float(d.get("px", d.get("x", 0.0))), Cfg.place_y(float(d.get("py", d.get("y", 0.0)))))
	if waits:
		opts["post"] = true
		opts["arrive"] = d.get("how", &"stand")
		opts["delay"] = float(d.get("delay", 0.0))
		opts["release_in"] = float(d.wait) + READY * 0.5
		opts["squad"] = int(d.get("squad", 0))
	var e := w.spawn_enemy(StringName(String(d.kind)), post if waits else at, opts)
	if e == null:
		return
	e.hp = maxf(0.01, e.max_hp * clampf(float(d.get("hp", 1.0)), 0.0, 1.0))
	e._post_hp = e.hp
	e.plating = int(d.get("plate", 0))
	if d.has("free"):
		e.has_post = true
		e.post = post
		e.squad = int(d.get("squad", 0))
		e.leash = EnemyDB.leash(e.kind)
		e._leash_t0 = G.t - float(d.free)
	if not coming:
		# it stood there already: no arrival, no puddle, no pop
		e.facing = 1 if int(d.get("face", 1)) >= 0 else -1
		e._arrived = true
		e.targetable = true
		e.set_state(&"idle")
	if d.get("own") is Dictionary:
		e.take_back(d.own)
	e.no_token_until = G.t + READY
	if e.is_champ:
		dir.champ_ref = e
	if d.has("boss"):
		dir.boss_ref = e
		e.title = Director._boss_name(e.kind, EnemyDB.boss_cycle(dir.stage))


static func _unpack_cd(cd: Cooldown, a: Array) -> void:
	if a.size() < 3:
		return
	cd.total = maxf(0.01, float(a[1]))
	cd.ready_at = G.t + maxf(0.0, float(a[0]))
	cd.min_ready_at = G.t + maxf(0.0, float(a[2]))
