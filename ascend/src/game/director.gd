class_name Director
extends RefCounted
## Run flow: stages, their DESIGNED FORMATIONS, boss slots, augment rounds, clear / death beats.
##
## Stage N: [augment round if Cfg.round_for(N)] → the formation stands in the top half (stage banner)
##          → it comes alive row by row → later waves of the same design walk / drop in → clear → N+1.
## Stage 1 opens with the founder's sketch: the bare figure at the bottom, four weak blobs in the top
## half (one on top, three in a row). Beat them bare-handed, THEN the job choice, then stage 1 proper.
## Every stage is the same one-screen court. What stands where is src/stages/formations.gd — the same
## every run. Stages 3, 6, 9 ... are boss slots: the real boss when its script exists
## (EnemyDB.boss_for), until then the elite formation the table gives for that stage.
## Past the last designed stage (18) the table loops from stage 7 on with more elites, and
## EnemyDB's HP / damage curves steepen: that is where a run is meant to end.
##
## Between stages: the next formation pops in ≈ 1 s after the last kill and holds its posts for a
## beat (Formations.BEAT) while the banner shows. The one thing the Director does to the hero is the
## LEAP HOME: a hero who ended the stage up in the formation's half flips back to his mark during
## the clear beat (crouch → tucked back-flip → three-point landing, ≤ 0.5 s, invulnerable), so the
## kill gets its moment, he lands, and THEN the next formation (or the augment cards) appears: every
## stage opens as the picture it was designed as (formation above, hero below) and nothing ever
## pops in on top of him. A hero already in his own half is never touched. `--noregroup` turns it off.
##
## UI contract (all optional — without a UI, or in bot mode, picks are automatic):
##   G.ui.open_augment(info: Dictionary, on_pick: Callable)   info: stage, round, title, sub, cards,
##        rerolls_left, can_reroll, on_reroll: Callable() -> Array (the new hand, [] if impossible)
##        → call on_pick.call(card) once.
##   G.ui.open_awaken(job: Job, on_done: Callable)             hold-to-awaken panel → on_done.call()
##   G.ui.banner(kind: StringName, data: Dictionary)
##        &"stage"     {stage, sub, idea, waves}     a normal stage opens (`idea` = its one-line design)
##        &"boss"      {stage, name, sub[, kind]}    a boss-slot stage opens (the boss / the champion;
##                                                  boss_ref / champ_ref is the body to hang a bar on)
##        &"new_enemy" {kind, name, hint}            a kind the player has never met stands in this stage
##        &"wave"      {wave, waves}                 wave `wave` of `waves` arrives
##        &"clear"     {stage, boss, heal}
##        &"frenzy"    {}
##   G.ui.toast(text) / G.ui.open_result(stats: Dictionary) / G.ui.on_run_start()
##
## Test hooks (user args): --stage=N (earlier rounds are auto-picked), --only=kind,kind[,elite],
## --grant=..., --autopick=SEC, --stop-stage=N (bot), --noregroup.

enum Phase { IDLE, WARMUP, AUGMENT, INTRO, FIGHT, CLEAR, DEAD }

const CLEAR_HEAL := 0.15
const BOSS_CLEAR_HEAL := 0.30
const FRENZY_AT := 55.0              # a stage that drags on: everything speeds up and leaves its post
const WARMUP_MAX := 20.0
const INTRO_TIME := 0.45             # banner → the stage clock starts (the hero is free the whole time)
const CLEAR_TIME := 0.9              # last kill → the next stage begins (world seconds)
const BOSS_CLEAR_TIME := 1.5
const WAVE_MIN_GAP := 1.2            # never two waves closer together than this (unless the table chains them)
const MIDLINE_Y := -10.0             # "the hero crossed the midline"
const WARMUP_END := 0.95             # last warm-up blob down → the job cards (world seconds)
const HOME_BEFORE := 0.55            # the hero leaps home this long before a clear beat ends
const REGROUP_Y := 70.0              # a hero above this line leaps back to his mark
const REGROUP_X := 200.0             # ... keeping his column, within ± this
const LEAP_CROUCH := 0.07            # the leap home: anticipation ...
const LEAP_LAND := 0.07              # ... and the landing crouch he holds (seconds)
const LEAP_FLY_MIN := 0.2            # flight time of a short hop ...
const LEAP_FLY_MAX := 0.34           # ... and of a leap across the whole court
const LEAP_SPEED := 1500.0           # px/s between those
const LEAP_FLIP_FROM := 150.0        # a leap at least this long is a back-flip, a shorter one a tucked hop

static var LEAP_CROUCH_POSE: PackedFloat32Array = Rig.pose({
	"torso": 34, "head": -12, "armF": -58, "elbowF": 26, "armB": -84, "elbowB": 18, "legF": 48, "kneeF": 92, "legB": 10, "kneeB": 76,
})
static var LEAP_TUCK_POSE: PackedFloat32Array = Rig.pose({
	"torso": 26, "head": 14, "armF": 64, "elbowF": 76, "armB": 46, "elbowB": 84, "legF": 82, "kneeF": 128, "legB": 62, "kneeB": 122, "air": 1,
})
static var LEAP_LAND_POSE: PackedFloat32Array = Rig.pose({
	"torso": 44, "head": -26, "armF": 58, "elbowF": 16, "armB": -96, "elbowB": 12, "legF": 64, "kneeF": 104, "legB": -34, "kneeB": 58,
})

var world: World
var stage: int = 0
var phase: int = Phase.IDLE
var wave: int = 0                     # 1-based index of the newest wave on the floor (0 = none yet)
var waves: int = 0
var is_boss_stage: bool = false       # a boss SLOT (3, 6, 9 ...), fought as a real boss or as an elite formation
var boss_ref: Enemy = null            # the real boss (a boss script exists), else null
var champ_ref: Enemy = null           # the champion of a boss-slot elite formation, else null (check is_instance_valid)
var stage_time: float = 0.0
var run_time: float = 0.0             # seconds of actual play (world clock)
var rerolls_left: int = Cfg.REROLLS_PER_RUN
var picks: Array[Dictionary] = []     # every card chosen this run, in order
var deck: Deck
var rng := RandomNumberGenerator.new()
var start_stage: int = 1
var start_job: StringName = &""
var form: Dictionary = {}             # the resolved formation being fought (Formations.stage)

var _real_boss: bool = false          # this boss slot has a boss script
var _squad: int = 0                   # formation wave id counter (Enemy.squad)
var _wave_at: float = 0.0
var _phase_t: float = 0.0
var _midline_armed: bool = false
var _home_at: float = -1.0            # >= 0: the phase time at which the hero leaps home
var _leaping: bool = false            # the leap home is running
var _warm_end_at: float = -1.0        # >= 0: the warm-up is won, the job cards open at this phase time
var _ghost_t: float = 0.0
var _hand: Array = []
var _round: int = Cfg.Round.NONE
var _auto_at: float = -1.0
var _dead_t: float = 0.0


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
	p.vel = Vector2.ZERO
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
	form = {}
	is_boss_stage = false
	boss_ref = null
	champ_ref = null
	_real_boss = false
	_midline_armed = false
	_home_at = -1.0
	_leaping = false
	_warm_end_at = -1.0
	_squad = 0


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
	_home_at = -1.0
	stage = n
	world.set_stage(n)
	world.frenzy = false
	stage_time = 0.0
	is_boss_stage = Cfg.is_boss_stage(n)
	_real_boss = false
	_round = Cfg.round_for(n)
	if n == 1 and world.player.job != null and world.player.job.id == &"novice":
		_begin_warmup()
		return
	if _round != Cfg.Round.NONE:
		_open_round()
	else:
		_intro()


## The founder's sketch: the bare figure at the bottom, four blobs in the top half. The job choice
## opens when they are down.
func _begin_warmup() -> void:
	phase = Phase.WARMUP
	_phase_t = 0.0
	_warm_end_at = -1.0
	form = Formations.warmup()
	waves = (form.waves as Array).size()
	wave = 0
	if G.ui != null:
		G.ui.banner(&"stage", {"stage": 1, "sub": "맨몸으로 버텨라", "idea": form.idea, "waves": waves})
	_leap_home()
	_start_wave(0)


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
		if start_job == &"novice" and c.get("kind", "") == "job":
			return {}                   # test hook: --job=novice turns every job card down (the bare figure stays)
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


## The growth moment: short and punchy, then straight back to play.
func _pick_beat(card: Dictionary) -> void:
	var p := world.player
	var fx := world.fx
	match card.get("kind", ""):
		"job":
			fx.flash(Pal.LIGHT, 0.7, 0.14)
			fx.zoom_punch(0.16)
			fx.shake(0.6)
			fx.ring(p.position, 0.0, 260.0, 0.32, Pal.DARK, 8.0)
			fx.sparks(p.chest(), Vector2.ZERO, 16, Pal.DARK, 520.0, 3.2, 0.3, 3.5)
			fx.impact_frame(3)
			Sfx.play(&"stage_clear")
			G.haptic(3)
		"legacy":
			fx.ring(p.position, 0.0, 180.0, 0.28, Pal.DARK, 6.0)
			fx.zoom_punch(0.06)
			Sfx.play(&"ui_confirm")
		"prism":
			fx.ring(p.position, 0.0, 150.0, 0.26, Pal.PRISM[0], 6.0)
			fx.ring(p.position, 0.0, 190.0, 0.32, Pal.PRISM[1], 5.0)
			fx.ring(p.position, 0.0, 230.0, 0.38, Pal.PRISM[2], 4.0)
			Sfx.play(&"prism_get")
		_:
			fx.ring(p.position, 0.0, 140.0, 0.25, Pal.DARK, 5.0)
			Sfx.play(&"ui_confirm")
	var label: String = card.get("float", card.get("name", ""))
	if label != "":
		fx.text(p.chest() + Vector2(0, -60), label, Pal.DARK, 26, 1.1)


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
		world.fx.zoom_punch(0.3)
		world.defer(0.5, func() -> void:
			world.fx.impact_frame(4)
			world.fx.shake(0.8)
			world.fx.ring(p.position, 0.0, 420.0, 0.4, Pal.AWAKEN, 10.0)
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
	form = {}                  # the stage's own intro (and its formation) only starts in _intro(), after the cinematic
	_phase_t = -dur - 1.0


# --- stage flow --------------------------------------------------------------------------------------------

## The stage opens: its formation appears at once (it holds its posts for a beat), the banner names
## it, and the hero is in control the whole time.
func _intro() -> void:
	phase = Phase.INTRO
	_phase_t = 0.0
	wave = 0
	boss_ref = null
	champ_ref = null
	_real_boss = is_boss_stage and EnemyDB.exists(EnemyDB.boss_for(stage))
	form = _load_form()
	waves = 1 if _real_boss else (form.waves as Array).size()
	if G.ui != null:
		if is_boss_stage:
			G.ui.banner(&"boss", _boss_banner())
		else:
			var nr := Cfg.next_round_stage(stage)
			G.ui.banner(&"stage", {
				"stage": stage, "sub": "다음 증강 · %s (스테이지 %d)" % [Cfg.ROUND_LABEL[Cfg.round_for(nr)], nr],
				"idea": form.idea, "waves": waves,
			})
		# a threat the player has never met: name it and say how to beat it
		if not _real_boss and not G.args.has("only"):
			for k: StringName in EnemyDB.introduced(stage):
				var d: Dictionary = EnemyDB.DATA[k]
				G.ui.banner(&"new_enemy", {"kind": k, "name": d.name, "hint": d.get("hint", "")})
	Sfx.play(&"boss_intro" if is_boss_stage else &"stage_start")
	world.fx.zoom_punch(0.08)
	_leap_home()                # safety net: he walked back up after the clear-beat leap (or there was none)
	if not _real_boss:
		_start_wave(0)
	world.player.emit1(&"stage_start", stage)


func _load_form() -> Dictionary:
	var only := _only_form()
	if not only.is_empty():
		return only
	return Formations.stage(stage)


## Test hook `--only=kind,kind[,elite]`: every stage is three waves made of just these enemy kinds
## (unlock stages ignored), e.g. `--only=sniper` or `--only=charger,slime`. Adding the word `elite`
## makes one enemy of the last wave an elite.
func _only_form() -> Dictionary:
	var only: String = G.args.get("only", "")
	if only == "":
		return {}
	var kinds: Array[StringName] = []
	var want_elite := false
	for part in only.split(",", false):
		var k := StringName(part.strip_edges())
		if k == &"elite":
			want_elite = true
		elif EnemyDB.DATA.has(k) and EnemyDB.exists(k) and not EnemyDB.DATA[k].get("boss", false):
			kinds.append(k)
	if kinds.is_empty():
		return {}
	return Formations.only(kinds, want_elite, stage)


func _boss_banner() -> Dictionary:
	if _real_boss:
		var k := EnemyDB.boss_for(stage)
		var d: Dictionary = EnemyDB.DATA[k]
		return {"stage": stage, "name": _boss_name(k, EnemyDB.boss_cycle(stage)), "sub": d.get("sub", "")}
	# the elite formation's champion
	var f_waves: Array = form.waves
	for w: Dictionary in f_waves:
		var units: Array = w.units
		for u: Dictionary in units:
			if u.get("champ", false):
				var nm: String = u.get("title", EnemyDB.DATA[u.kind].name)
				return {"stage": stage, "name": nm, "sub": form.idea, "kind": u.kind}
	return {"stage": stage, "name": "정예 진형", "sub": form.idea}


static func _boss_name(kind: StringName, cycle: int) -> String:
	var nm: String = EnemyDB.DATA[kind].name
	if cycle >= 2:
		nm += " " + ["", "", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"][mini(cycle, 10)]
	return nm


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
	if _home_at >= 0.0 and _phase_t >= _home_at:
		_home_at = -1.0
		_leap_home()
	match phase:
		Phase.WARMUP:
			_tick_formation()
			_tick_warmup()
		Phase.INTRO:
			if not form.is_empty():
				_tick_formation()
				if _phase_t >= INTRO_TIME:
					phase = Phase.FIGHT
					_phase_t = 0.0
					if _real_boss:
						_spawn_boss()
		Phase.FIGHT:
			stage_time += dt
			_tick_fight()
		Phase.CLEAR:
			if _phase_t >= (BOSS_CLEAR_TIME if is_boss_stage else CLEAR_TIME):
				_begin_stage(stage + 1)


## The warm-up is won when the last blob is down. It gets the same beat a stage clear gets (the kill
## lands, the hero flips home) and only then do the job cards open — on a hero standing at his mark.
func _tick_warmup() -> void:
	if _warm_end_at >= 0.0:
		if _phase_t >= _warm_end_at:
			_warm_end_at = -1.0
			world.orbs.clear()
			_open_round()
		return
	if (wave >= waves and _floor_empty()) or _phase_t >= WARMUP_MAX:
		for e in world.enemies:
			if not e.dead:
				e.die(null)
		_warm_end_at = _phase_t + WARMUP_END
		_home_at = _warm_end_at - HOME_BEFORE
		world.fx.slowmo(0.3, 0.3)
		world.fx.zoom_punch(0.06)


## Put wave `i` (0-based) of the current formation on the floor: every unit gets its post, the way it
## arrives there and the moment it leaves it (Enemy.hold_post). Nothing here is random.
func _start_wave(i: int) -> void:
	wave = i + 1
	_wave_at = G.t
	_squad += 1
	var f_waves: Array = form.waves
	var w: Dictionary = f_waves[i]
	var units: Array = w.units
	for u: Dictionary in units:
		var opts := {
			"post": true, "arrive": u.arrive, "delay": float(u.delay), "release_in": float(u.rel),
			"squad": _squad, "row": int(u.row), "wake": u.wake, "wake_r": float(u.wake_r),
		}
		for key: String in ["elite", "champ", "title", "hp_mul", "size", "face", "hp", "dmg"]:
			if u.has(key):
				opts[key] = u[key]
		# the post is laid onto the screen as it is NOW (the formation was resolved when the stage
		# opened; the window may have changed since — a rotation lock, a fold, a new safe area)
		var e := world.spawn_enemy(u.kind, Cfg.place(Vector2(float(u.ax), float(u.ay))), opts)
		if e != null and e.is_champ:
			champ_ref = e
		if u.wake == Formations.MIDLINE:
			_midline_armed = true
	if G.ui != null and waves > 1:
		G.ui.banner(&"wave", {"wave": wave, "waves": waves})
	if i > 0:
		Sfx.play(&"wave_start", 0.7)      # the first wave arrives under the stage's own sting


## Formation upkeep shared by the warm-up, the intro beat and the fight: the next wave, and the
## "pincer closes when you cross the midline" cue.
func _tick_formation() -> void:
	if _real_boss or form.is_empty():
		return
	if _midline_armed and world.player.position.y < MIDLINE_Y:
		_midline_armed = false
		world.release_posts(Formations.MIDLINE, 0.25)
	if wave >= 1 and wave < waves:
		var f_waves: Array = form.waves
		var w: Dictionary = f_waves[wave - 1]
		var since := G.t - _wave_at
		var chained := float(w.time) < WAVE_MIN_GAP          # the table asks for "right after"
		if since >= float(w.time) or (not chained and since >= WAVE_MIN_GAP and world.alive_count() <= int(w.left)):
			_start_wave(wave)


func _tick_fight() -> void:
	if _real_boss:
		if boss_ref == null or not is_instance_valid(boss_ref) or boss_ref.dead:
			if boss_ref != null:
				_stage_clear()
		return
	_tick_formation()
	if wave >= waves and _floor_empty():
		_stage_clear()
		return
	if not world.frenzy and stage_time >= FRENZY_AT:
		world.frenzy = true
		world.release_posts(&"", 0.1)
		if G.ui != null:
			G.ui.banner(&"frenzy", {})
		Sfx.play(&"boss_roar", 0.7)


## Nobody left to fight — and nobody who is about to leave something behind (the 분열 elite splits
## into slimes a moment after it dies).
func _floor_empty() -> bool:
	for e in world.enemies:
		if not e.dead or e.affix == &"split":
			return false
	return true


func _spawn_boss() -> void:
	var kind := EnemyDB.boss_for(stage)
	if not EnemyDB.exists(kind):
		# should not happen (_real_boss was checked): fight the stage's elite formation instead
		_real_boss = false
		form = Formations.stage(stage)
		waves = (form.waves as Array).size()
		_start_wave(0)
		return
	# top half, centred: the boss stands where a formation would (authored court coordinates)
	var at := Cfg.place(Vector2(0.0, -260.0))
	var base_hp := 320.0 if stage < 13 else 385.0
	boss_ref = world.spawn_enemy(kind, world.clear_of_hero(at, 300.0), {"hp": base_hp})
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
	champ_ref = null
	var p := world.player
	var was_boss := Cfg.is_boss_stage(stage)
	_home_at = (BOSS_CLEAR_TIME if is_boss_stage else CLEAR_TIME) - HOME_BEFORE
	if not _real_boss:
		world.fx.slowmo(0.3, 0.35)
		world.fx.zoom_punch(0.08)
	world.frenzy = false
	_midline_armed = false
	world.collect_orbs()
	world.clear_enemy_projectiles()
	var heal := p.max_hp * (BOSS_CLEAR_HEAL if was_boss else CLEAR_HEAL)
	var got := p.heal(heal, false)
	p.emit1(&"stage_clear", stage)
	if G.ui != null:
		G.ui.banner(&"clear", {"stage": stage, "boss": was_boss, "heal": int(round(got))})
	Sfx.play(&"stage_clear")
	Save.note_progress(stage, run_time)


# --- the leap home -----------------------------------------------------------------------------------------------

## A hero standing up in the formation's half flips back to his mark (his own column, the mark's
## height). It is one authored Player action — anticipation crouch, tucked back-flip along an arc
## with a trail, three-point landing with dust and a thump — not a slide: 0.34–0.48 s, invulnerable,
## and the only moment the Director takes the stick. Returns true when he leaps.
func _leap_home() -> bool:
	var p := world.player
	if _leaping or p.dead or G.args.has("noregroup") or p.position.y >= Cfg.place_y(REGROUP_Y):
		return false
	var from := p.position
	var to := Vector2(clampf(from.x, -REGROUP_X, REGROUP_X), Cfg.PLAYER_START.y)
	var dist := from.distance_to(to)
	var fly := clampf(dist / LEAP_SPEED, LEAP_FLY_MIN, LEAP_FLY_MAX)
	var dur := LEAP_CROUCH + fly + LEAP_LAND
	var f_up := LEAP_CROUCH / dur
	var f_down := (LEAP_CROUCH + fly) / dur
	var apex := clampf(dist * 0.24, 44.0, 116.0)
	var flip := -360.0 if dist >= LEAP_FLIP_FROM else 0.0
	var fx := world.fx
	_leaping = true
	_ghost_t = 0.0
	p.start_action({
		"id": &"leap_home", "kind": &"other", "dur": dur, "move": 0.0, "legs": false, "aim": "keep", "aim_pose": 0.0,
		"cancel": 1.0, "dash_cancel": false, "iframes": [0.0, 1.0], "armor": [0.0, 1.0],
		"pose_fn": func(q: Player, f: float, out: PackedFloat32Array) -> void:
			if f < f_up:
				Rig.blend(out, q.job.stance, LEAP_CROUCH_POSE, Mx.ease(Mx.E.OUT_CUBIC, f / f_up))
			elif f < f_down:
				var u := (f - f_up) / (f_down - f_up)
				Rig.blend(out, LEAP_CROUCH_POSE, LEAP_TUCK_POSE, minf(u * 5.0, 1.0))
				if u > 0.82:
					Rig.blend(out, out, LEAP_LAND_POSE, (u - 0.82) / 0.18)      # opens up to land
				out[Rig.ROT] = flip * Mx.ease(Mx.E.IN_OUT_QUAD, u)
			else:
				Rig.copy(out, LEAP_LAND_POSE),
		"on_start": func(q: Player) -> void:
			q.vel = Vector2.ZERO
			q.push = Vector2.ZERO
			q.pop_squash(1.24, 0.78),
		"events": [
			{"t": f_up, "fn": func(q: Player) -> void:
				q.pop_squash(0.8, 1.26)
				fx.dust(from, 6, 120.0)
				Sfx.play(&"dash", 0.6, 1.25)},
			{"t": f_down, "fn": func(q: Player) -> void:
				q.position = to
				q.z = 0.0
				q.vz = 0.0
				q.pop_squash(1.34, 0.7)
				fx.dust(to, 8, 150.0)
				fx.ring(to, 12.0, 46.0 + apex * 0.5, 0.18, Pal.DARK, 4.0)
				fx.shake(0.16, 0.4)
				Sfx.play(&"jump_land", 0.6, 1.0)
				G.haptic(1)},
		],
		"on_update": func(q: Player, f: float, dt: float) -> void:
			if f < f_up or f >= f_down:
				return
			var u := (f - f_up) / (f_down - f_up)
			q.position = from.lerp(to, lerpf(u, Mx.ease(Mx.E.OUT_QUAD, u), 0.5))
			q.z = maxf(apex * 4.0 * u * (1.0 - u), 0.6)
			q.vz = 0.0
			_ghost_t -= dt
			if _ghost_t <= 0.0:
				_ghost_t = 0.04
				fx.ghost(q, 0.2),
		"on_end": func(q: Player, _interrupted: bool) -> void:
			_leaping = false
			q.z = 0.0
			q.vz = 0.0,
	})
	return true


# --- death / result ---------------------------------------------------------------------------------------------

func on_player_dead() -> void:
	phase = Phase.DEAD
	_dead_t = 0.0
	_home_at = -1.0
	_warm_end_at = -1.0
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
		for e in world.enemies:
			if not e.dead:
				e.die(null)
		if phase == Phase.WARMUP:
			wave = waves
			return
		if form.is_empty():
			return                    # an awakening cinematic is still running
		wave = waves
		_real_boss = false
		phase = Phase.FIGHT
