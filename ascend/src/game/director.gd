class_name Director
extends RefCounted
## Run flow: stages, waves, bosses, augment rounds, clear / death beats.
##
## Stage N: [augment round if Cfg.round_for(N)] → intro banner → waves (or a boss) → clear → N+1.
## Stage 1 opens with a bare-fist warm-up against three weak slimes, THEN the job choice.
## Every stage is the same fixed arena; enemies rise just inside the border on all four sides.
##
## UI contract (all optional — without a UI, or in bot mode, picks are automatic):
##   G.ui.open_augment(info: Dictionary, on_pick: Callable)   info: stage, round, title, sub, cards,
##        rerolls_left, can_reroll, on_reroll: Callable() -> Array (the new hand, [] if impossible)
##        → call on_pick.call(card) once.
##   G.ui.open_awaken(job: Job, on_done: Callable)             hold-to-awaken panel → on_done.call()
##   G.ui.banner(kind: StringName, data: Dictionary)           &"stage" | &"wave" | &"boss" | &"clear" | &"frenzy"
##   G.ui.toast(text) / G.ui.open_result(stats: Dictionary) / G.ui.on_run_start()

enum Phase { IDLE, WARMUP, AUGMENT, INTRO, FIGHT, CLEAR, DEAD }

const CLEAR_HEAL := 0.15
const BOSS_CLEAR_HEAL := 0.30
const FRENZY_AT := 45.0
const WARMUP_MAX := 12.0

var world: World
var stage: int = 0
var phase: int = Phase.IDLE
var wave: int = 0
var waves: int = 0
var is_boss_stage: bool = false
var boss_ref: Enemy = null
var stage_time: float = 0.0
var run_time: float = 0.0             # seconds of actual play (world clock)
var rerolls_left: int = Cfg.REROLLS_PER_RUN
var picks: Array[Dictionary] = []     # every card chosen this run, in order
var deck: Deck
var rng := RandomNumberGenerator.new()
var start_stage: int = 1
var start_job: StringName = &""

var _plan: Array = []                 # waves → Array[Dictionary{kind, elite}]
var _queue: Array[Dictionary] = []
var _wave_at: float = 0.0
var _spawn_gap: float = 0.0
var _phase_t: float = 0.0
var _warm_spawned: int = 0
var _hand: Array = []
var _round: int = Cfg.Round.NONE
var _auto_at: float = -1.0
var _dead_t: float = 0.0
var _last_debut: StringName = &""


func start_run() -> void:
	_reset()
	if G.ui != null and G.ui.has_method("on_run_start"):
		G.ui.on_run_start()
	if start_stage > 1 or G.args.has("grant"):
		_fast_forward(start_stage, start_job)
	else:
		_begin_stage(1)


## Back to the title: an empty arena with the bare figure idling.
func to_title() -> void:
	_reset()
	phase = Phase.IDLE
	world.set_stage(0)
	world.player.input_locked = true


func _reset() -> void:
	world.player.cancel_action()      # let a running action clean up while its state still exists
	rng.seed = G.seed_base + 1001
	G.rng.seed = G.seed_base + 7
	G.t = 0.0
	world.clear_all()
	world.fx.clear()
	world.fx.dim(0.0)
	world.fx.letterbox(false)
	world.frenzy = false
	world.orbs.clear()
	world.paused = false
	world.time_scale = 1.0
	world.cam_focus = null
	run_time = 0.0
	picks.clear()
	rerolls_left = Cfg.REROLLS_PER_RUN
	deck = Deck.new()
	var p := world.player
	p.dead = false
	p._hooks.clear()
	p.vars.clear()
	p.buffs.clear()
	p.stats = Stats.new()
	p.sub_job = null
	p.legacy = {}
	p.sub_skill = {}
	p.awakened = false
	p.kills = 0
	p.best_combo = 0
	p.combo_hits = 0
	p.shield = 0.0
	p.stun_t = 0.0
	p.push = Vector2.ZERO
	p.z = 0.0
	p.modulate.a = 1.0
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	p.cd_skill.reset()
	p.cd_sub.reset()
	p.cd_dash.reset()
	p.position = Cfg.PLAYER_START
	p.set_job(JobDB.create(&"novice"))
	p.input_locked = false
	world.snap_camera()
	stage = 0
	wave = 0
	waves = 0
	is_boss_stage = false
	boss_ref = null


## Debug / test entry: apply automatic picks for every round BEFORE `to_stage`, then start
## `to_stage` normally (so --stage=13 shows the awakening, --stage=4 the sub-job choice).
func _fast_forward(to_stage: int, _job_id: StringName) -> void:
	var p := world.player
	for s in range(1, to_stage):
		var r := Cfg.round_for(s)
		if r == Cfg.Round.NONE:
			continue
		if r == Cfg.Round.AWAKEN:
			p.job.awaken(p)
			p.awakened = true
			p.refresh_stats()
			picks.append({"kind": "awaken", "name": p.job.awaken_name, "glyph": "각", "stage": s})
			continue
		var card := _bot_choice(deck.hand(r, s, p))
		if not card.is_empty():
			_apply_card(card, s)
	for cid: String in String(G.args.get("grant", "")).split(",", false):
		var extra := deck.debug_card(cid, p)
		if extra.is_empty():
			push_warning("--grant: unknown card '%s'" % cid)
		else:
			_apply_card(extra, to_stage)
	p.hp = p.max_hp
	_begin_stage(to_stage)


func _begin_stage(n: int) -> void:
	stage = n
	world.set_stage(n)
	world.frenzy = false
	stage_time = 0.0
	is_boss_stage = Cfg.is_boss_stage(n)
	_round = Cfg.round_for(n)
	if n == 1:
		phase = Phase.WARMUP
		_phase_t = 0.0
		_warm_spawned = 0
		if G.ui != null:
			G.ui.banner(&"stage", {"stage": 1, "sub": "맨몸으로 버텨라"})
		return
	if _round != Cfg.Round.NONE:
		_open_round()
	else:
		_intro()


# --- augment rounds -------------------------------------------------------------------------------------

func _open_round() -> void:
	phase = Phase.AUGMENT
	var p := world.player
	if _round == Cfg.Round.AWAKEN:
		world.paused = true
		if G.ui != null and G.ui_rounds and G.ui.has_method("open_awaken"):
			G.ui.open_awaken(p.job, _on_awaken_confirmed)
			_auto_at = G.rt + float(G.args.get("autopick", "0")) if G.args.has("autopick") else -1.0
		else:
			_on_awaken_confirmed()
		return
	_hand = deck.hand(_round, stage, p)
	if _hand.is_empty():
		_intro()
		return
	world.paused = true
	Pad.reset()
	if G.ui != null and G.ui_rounds and G.ui.has_method("open_augment"):
		G.ui.open_augment(_round_info(), _on_pick)
		_auto_at = G.rt + float(G.args.get("autopick", "0")) if G.args.has("autopick") else -1.0
	else:
		_on_pick(_bot_choice(_hand))


func _round_info() -> Dictionary:
	return {
		"stage": stage, "round": _round, "title": Cfg.ROUND_LABEL[_round], "sub": Cfg.ROUND_SUB[_round],
		"cards": _hand, "rerolls_left": rerolls_left, "can_reroll": rerolls_left > 0 and deck.can_reroll(_round, stage, world.player, _hand),
		"on_reroll": _on_reroll,
	}


func _on_reroll() -> Array:
	if rerolls_left <= 0:
		return []
	var fresh := deck.reroll(_round, stage, world.player, _hand)
	if fresh.is_empty():
		return []
	rerolls_left -= 1
	_hand = fresh
	return fresh


func _bot_choice(hand: Array) -> Dictionary:
	var open: Array = []
	for c: Dictionary in hand:
		if c.get("locked", false):
			continue
		if start_job != &"" and c.get("job_id", &"") == start_job and c.get("kind", "") == "job":
			return c
		open.append(c)
	if open.is_empty():
		return {}
	return open[rng.randi() % open.size()]


func _on_pick(card: Dictionary) -> void:
	if card.is_empty() or card.get("locked", false):
		world.paused = false
		_intro()
		return
	_apply_card(card, stage)
	world.paused = false
	var p := world.player
	p.set_invuln(1.0)
	_pick_beat(card)
	_intro()


func _apply_card(card: Dictionary, at_stage: int) -> void:
	var p := world.player
	deck.apply(card, p)
	p.refresh_stats()
	var rec := card.duplicate()
	rec.erase("apply")
	rec["stage"] = at_stage
	picks.append(rec)


func _pick_beat(card: Dictionary) -> void:
	var p := world.player
	var fx := world.fx
	match card.get("kind", ""):
		"job":
			fx.flash(Ink.PAPER, 0.7, 0.14)
			fx.zoom_punch(0.16)
			fx.shake(0.6)
			fx.ring(p.position, 0.0, 260.0, 0.32, Ink.INK, 8.0)
			fx.sparks(p.chest(), Vector2.ZERO, 16, Ink.INK, 520.0, 3.2, 0.3, 3.5)
			fx.impact_frame(3)
			Sfx.play(&"stage_clear")
			G.haptic(3)
		"legacy":
			fx.ring(p.position, 0.0, 180.0, 0.28, Ink.INK, 6.0)
			fx.zoom_punch(0.06)
			Sfx.play(&"ui_confirm")
		"prism":
			fx.ring(p.position, 0.0, 150.0, 0.26, Ink.PRISM[0], 6.0)
			fx.ring(p.position, 0.0, 190.0, 0.32, Ink.PRISM[1], 5.0)
			fx.ring(p.position, 0.0, 230.0, 0.38, Ink.PRISM[2], 4.0)
			Sfx.play(&"prism_get")
		_:
			fx.ring(p.position, 0.0, 140.0, 0.25, Ink.INK, 5.0)
			Sfx.play(&"ui_confirm")
	var label: String = card.get("float", card.get("name", ""))
	if label != "":
		fx.text(p.chest() + Vector2(0, -60), label, Ink.INK, 26, 1.1)


func _on_awaken_confirmed() -> void:
	var p := world.player
	world.paused = false
	p.hp = p.max_hp
	p.set_invuln(3.0)
	p.input_locked = true
	var dur := p.job.awaken_cinematic(p)
	if dur <= 0.0:
		# generic beat when the job has no bespoke cinematic
		dur = 0.9
		world.fx.letterbox(true)
		world.fx.zoom_punch(0.3)
		world.defer(0.5, func() -> void:
			world.fx.impact_frame(4)
			world.fx.shake(0.8)
			world.fx.ring(p.position, 0.0, 420.0, 0.4, Ink.INK, 10.0)
			world.fx.crack(p.position, 160.0, 8)
			Sfx.play(&"awaken_burst")
			G.haptic(3))
	world.defer(dur, func() -> void:
		p.job.awaken(p)
		p.awakened = true
		p.refresh_stats()
		p.hp = p.max_hp
		p.input_locked = false
		p.cd_skill.reset()
		p.cd_dash.reset()
		p.set_invuln(1.5)
		world.fx.letterbox(false)
		picks.append({"kind": "awaken", "name": p.job.awaken_name, "glyph": "각", "stage": stage})
		_intro())
	phase = Phase.INTRO
	_phase_t = -dur            # the stage's own intro (and its wave plan) only starts in _intro(), after the cinematic


# --- stage flow --------------------------------------------------------------------------------------------

func _intro() -> void:
	phase = Phase.INTRO
	_phase_t = 0.0
	_build_plan()
	wave = 0
	if G.ui != null:
		if is_boss_stage:
			var k := EnemyDB.boss_for(stage)
			var d: Dictionary = EnemyDB.DATA[k]
			var cyc := EnemyDB.boss_cycle(stage)
			G.ui.banner(&"boss", {"stage": stage, "name": _boss_name(k, cyc), "sub": d.get("sub", "")})
		else:
			var nr := Cfg.next_round_stage(stage)
			G.ui.banner(&"stage", {"stage": stage, "sub": "다음 증강 · %s (스테이지 %d)" % [Cfg.ROUND_LABEL[Cfg.round_for(nr)], nr]})
			# a threat the player has never met: name it and say how to beat it
			for k2: StringName in EnemyDB.introduced(stage):
				var d2: Dictionary = EnemyDB.DATA[k2]
				G.ui.banner(&"new_enemy", {"kind": k2, "name": d2.name, "hint": d2.get("hint", "")})
	Sfx.play(&"boss_intro" if is_boss_stage else &"stage_start")
	world.fx.zoom_punch(0.08)
	world.player.emit1(&"stage_start", stage)


static func _boss_name(kind: StringName, cycle: int) -> String:
	var nm: String = EnemyDB.DATA[kind].name
	if cycle >= 2:
		nm += " " + ["", "", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"][mini(cycle, 10)]
	return nm


## Test hook `--only=kind,kind[,elite]`: every normal stage is three waves made of just these enemy
## kinds (unlock stages ignored), e.g. `--only=sniper` or `--only=charger,slime`. Adding the word
## `elite` makes the last wave's first enemy an elite with a random affix.
func _build_only_plan() -> bool:
	var only: String = G.args.get("only", "")
	if only == "":
		return false
	var kinds: Array[StringName] = []
	var want_elite := false
	for part in only.split(",", false):
		var k := StringName(part.strip_edges())
		if k == &"elite":
			want_elite = true
		elif EnemyDB.DATA.has(k) and EnemyDB.exists(k) and not EnemyDB.DATA[k].get("boss", false):
			kinds.append(k)
	if kinds.is_empty():
		return false
	var budget := 520.0 + 38.0 * float(stage - 1)
	waves = 3
	for wi in waves:
		var left := budget / 3.0
		var list: Array = []
		var i := 0
		while left > 0.0 and list.size() < 14:
			var kind: StringName = kinds[i % kinds.size()]
			var entry := {"kind": kind}
			if want_elite and wi == waves - 1 and i == 0:
				entry["elite"] = EnemyDB.AFFIXES[rng.randi() % EnemyDB.AFFIXES.size()]
			list.append(entry)
			left -= float(EnemyDB.DATA[kind].hp)
			i += 1
		_plan.append(list)
	return true


func _build_plan() -> void:
	_plan.clear()
	_queue.clear()
	if is_boss_stage:
		waves = 1
		return
	if _build_only_plan():
		return
	if stage == 1:
		_plan = [_fixed(&"slime", 4) + _fixed(&"grunt", 3), _fixed(&"slime", 4) + _fixed(&"grunt", 5)]
		waves = 2
		return
	var kinds := EnemyDB.unlocked(stage)
	var budget := minf(1500.0, (520.0 + 38.0 * (stage - 1)) * (1.2 if stage >= 13 else 1.0))
	var split: Array = [0.25, 0.35, 0.40] if stage < 10 else [0.20, 0.25, 0.25, 0.30]
	waves = split.size()
	var debut: StringName = &""
	for k in kinds:
		if int(EnemyDB.DATA[k].min_stage) == stage:
			debut = k
	var elites := 0
	if stage >= 8:
		elites = mini(4, 1 + (stage - 8) / 6)
	for wi in waves:
		var left: float = budget * float(split[wi])
		var list: Array = []
		if wi == 0 and debut != &"":
			# lesson wave: two of the new type, slimes for the rest
			for i in 2:
				list.append({"kind": debut})
				left -= float(EnemyDB.DATA[debut].hp)
			while left >= 16.0:
				list.append({"kind": &"slime"})
				left -= 16.0
		else:
			var guard := 0
			while left >= 16.0 and guard < 200:
				guard += 1
				var weights: Array = []
				for k in kinds:
					var d: Dictionary = EnemyDB.DATA[k]
					var w := float(d.weight)
					# Later stages lean on the specialists: fodder thins out and whatever was
					# introduced in the last three stages shows up more often.
					if k == &"slime" and stage >= 7:
						w = 1.0
					elif k == &"grunt":
						w = maxf(2.0, w - 0.3 * float(stage - 1))
					var age := stage - int(d.min_stage)
					if age <= 3 and int(d.min_stage) > 1:
						w *= 1.7 - 0.2 * float(age)
					weights.append(w if float(d.hp) <= left + 12.0 else 0.0)
				var idx := Mx.weighted(rng, weights)
				if idx < 0:
					break
				var kind: StringName = kinds[idx]
				var cost := float(EnemyDB.DATA[kind].hp)
				var entry := {"kind": kind}
				if wi == waves - 1 and elites > 0 and kind in EnemyDB.ELITE_KINDS and cost * 2.5 <= left + 20.0:
					entry["elite"] = EnemyDB.AFFIXES[rng.randi() % EnemyDB.AFFIXES.size()]
					cost *= 2.5
					elites -= 1
				list.append(entry)
				left -= cost
		_plan.append(list)


func _fixed(kind: StringName, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"kind": kind})
	return out


func alive_cap() -> int:
	if stage <= 3:
		return 6
	if stage <= 6:
		return 9
	if stage <= 9:
		return 11
	return 12 if stage <= 12 else 14


## Real-time tick (runs even while the world is paused / frozen).
## --autopick=SEC (tests): resolve an open augment / awakening screen after SEC real seconds.
func _auto_resolve() -> void:
	_auto_at = -1.0
	if phase != Phase.AUGMENT:
		return
	if G.ui != null and G.ui.has_method("close_screen"):
		G.ui.call("close_screen")
	if _round == Cfg.Round.AWAKEN:
		_on_awaken_confirmed()
	else:
		_on_pick(_bot_choice(_hand))


func tick_real(rdt: float) -> void:
	if _auto_at >= 0.0 and G.rt >= _auto_at:
		_auto_resolve()
	if phase == Phase.DEAD:
		_dead_t += rdt
		if _dead_t >= 1.8 and _dead_t - rdt < 1.8:
			_show_result()


func tick(dt: float) -> void:
	_phase_t += dt
	if phase != Phase.DEAD and phase != Phase.IDLE:
		run_time += dt
	match phase:
		Phase.WARMUP:
			_tick_warmup(dt)
		Phase.INTRO:
			if _phase_t >= 0.7:
				phase = Phase.FIGHT
				_phase_t = 0.0
				if is_boss_stage:
					_spawn_boss()
				else:
					_start_wave(0)
		Phase.FIGHT:
			stage_time += dt
			_tick_fight(dt)
		Phase.CLEAR:
			if _phase_t >= 1.7:
				_begin_stage(stage + 1)


func _tick_warmup(_dt: float) -> void:
	# three weak slimes, 1.5 s apart, from different sides
	if _warm_spawned < 3 and _phase_t >= 0.6 + _warm_spawned * 1.5:
		var e := world.spawn_enemy(&"slime", world.edge_point(rng, 300.0, 200.0, 320.0), {"hp": 12.0, "dmg": 3.0})
		if e != null:
			e.no_token_until = G.t + 3.0
		_warm_spawned += 1
	var done := _warm_spawned >= 3 and world.alive_count() == 0 and world.enemies.is_empty()
	if done or _phase_t >= WARMUP_MAX:
		for e in world.enemies:
			if not e.dead:
				e.die(null)
		world.orbs.clear()
		_open_round()


func _start_wave(i: int) -> void:
	wave = i + 1
	_wave_at = G.t
	_spawn_gap = 0.0
	for entry: Dictionary in _plan[i]:
		_queue.append(entry)
	if G.ui != null and waves > 1:
		G.ui.banner(&"wave", {"wave": wave, "waves": waves})
	Sfx.play(&"wave_start", 0.7)


func _tick_fight(dt: float) -> void:
	if is_boss_stage:
		if boss_ref == null or not is_instance_valid(boss_ref) or boss_ref.dead:
			if boss_ref != null:
				_stage_clear()
		return
	# spawn from the queue, respecting the alive cap and per-type caps
	_spawn_gap -= dt
	if not _queue.is_empty() and _spawn_gap <= 0.0 and world.alive_count() < alive_cap():
		for qi in _queue.size():
			var entry: Dictionary = _queue[qi]
			var kind: StringName = entry.kind
			var cap := int(EnemyDB.DATA[kind].cap)
			var have := 0
			for e in world.enemies:
				if e.kind == kind and not e.dead:
					have += 1
			if have >= cap:
				continue
			_queue.remove_at(qi)
			var d: Dictionary = EnemyDB.DATA[kind]
			var far: bool = d.get("ranged", false) or kind == &"bomber"
			var at := world.edge_point(rng, 380.0 if far else 300.0)
			var opts := {}
			if entry.has("elite"):
				opts["elite"] = entry.elite
			world.spawn_enemy(kind, at, opts)
			_spawn_gap = 0.15
			break
	var alive := world.alive_count()
	if _queue.is_empty():
		if wave < waves:
			if alive <= 2 or G.t - _wave_at >= 9.0:
				_start_wave(wave)
		elif alive == 0:
			_stage_clear()
	if not world.frenzy and stage_time >= FRENZY_AT:
		world.frenzy = true
		if G.ui != null:
			G.ui.banner(&"frenzy", {})
		Sfx.play(&"boss_roar", 0.7)


func _spawn_boss() -> void:
	var kind := EnemyDB.boss_for(stage)
	if not EnemyDB.exists(kind):
		# boss script not available: fall back to an elite pack so the run can continue
		is_boss_stage = false
		_plan = [_fixed(&"grunt", 6), _fixed(&"grunt", 8)]
		waves = 2
		_start_wave(0)
		return
	var p := world.player
	var toward := (Vector2.ZERO - p.position)
	var dir := toward.normalized() if toward.length() > 60.0 else Vector2.RIGHT
	var at := Mx.clamp_to_rect(p.position + dir * 380.0, Cfg.ARENA, 140.0)
	var base_hp := 320.0 if stage < 13 else 385.0
	boss_ref = world.spawn_enemy(kind, at, {"hp": base_hp})
	if boss_ref != null:
		boss_ref.title = _boss_name(kind, EnemyDB.boss_cycle(stage))


func on_enemy_dead(e: Enemy) -> void:
	if e.is_boss:
		# adds die with the boss, 60 ms apart; enemy shots vanish
		world.clear_enemy_projectiles()
		var i := 0
		for o in world.enemies:
			if o != e and not o.dead:
				i += 1
				var ref := o
				world.defer(0.06 * i, func() -> void:
					if is_instance_valid(ref) and not ref.dead:
						ref.die(null))
		world.player.set_invuln(2.0)


func _stage_clear() -> void:
	phase = Phase.CLEAR
	_phase_t = 0.0
	boss_ref = null
	var p := world.player
	var was_boss := Cfg.is_boss_stage(stage)
	if not was_boss:
		world.fx.slowmo(0.3, 0.35)
		world.fx.zoom_punch(0.08)
	world.frenzy = false
	world.collect_orbs()
	world.clear_enemy_projectiles()
	var heal := p.max_hp * (BOSS_CLEAR_HEAL if was_boss else CLEAR_HEAL)
	var got := p.heal(heal, false)
	p.emit1(&"stage_clear", stage)
	if G.ui != null:
		G.ui.banner(&"clear", {"stage": stage, "boss": was_boss, "heal": int(round(got))})
	Sfx.play(&"stage_clear")
	Save.note_progress(stage, run_time)


func on_player_dead() -> void:
	phase = Phase.DEAD
	_dead_t = 0.0
	for e in world.enemies:
		e.cancel_telegraphs()


func _show_result() -> void:
	var p := world.player
	var res := {
		"stage": stage, "time": run_time, "kills": p.kills, "best_combo": p.best_combo, "picks": picks,
		"job": p.job.name if p.job != null else "", "new_record": Save.note_progress(stage - 1, run_time),
	}
	G.last_result = res
	if G.ui != null and G.ui.has_method("open_result"):
		G.ui.open_result(res)
	elif G.bot:
		G.bot_run_over(res)


## Test tool (pause menu, dev only): finish the current stage immediately.
func skip_stage() -> void:
	if phase == Phase.FIGHT or phase == Phase.INTRO or phase == Phase.WARMUP:
		_queue.clear()
		for e in world.enemies:
			if not e.dead:
				e.die(null)
		if phase == Phase.WARMUP:
			return
		wave = waves
		is_boss_stage = false
		phase = Phase.FIGHT
