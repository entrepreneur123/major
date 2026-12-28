extends Node
## Test autopilot AND balance probe. It plays ONLY through `Pad` (stick + buttons), the way a person
## does, and it models how good that person is, so runs at different skill levels show whether a
## stage really asks for control.
##
## It plays the ONE-THUMB game: there is no attack button. The hero attacks by himself whatever comes
## into reach, so the bot's job is POSITION — walk the target into reach, hold or circle at arm's
## length, step out of warnings, come back. THERE IS NO DODGE: the bot's only defence is where it
## stands, so it KITES — it walks out of every warning it can walk out of and takes the ones it
## cannot. And it has one thumb: to tap a skill button the thumb leaves the stick (the stick reads
## zero while it travels, taps and travels back).
##   --bot-thumbs=2  a second thumb taps the buttons: the stick never lets go (two-handed play)
##
##   --bot-skill=X   0..1 (default 0.7). One number drives the whole human model:
##       reaction delay   0.12 s at 1.0 → 0.50 s at 0.2 (a threat is ignored until then)
##       noticing         chance to register a warning at all (re-rolled every 0.25 s if missed)
##       reading it       chance to know the right answer (else: misjudges its size)
##       timing / aim     error on fire times, stick direction, spacing
##       thumb            travel between the stick and a button: 0.07 s at 1.0 → 0.18 s at 0.2
##       discipline       low skill BRAWLS (runs into the enemy and stays in its face until it is almost
##                        hit, then panics); high skill steps out, comes back and punishes the recovery
##       target choice    high skill follows the kind priorities, low skill hits what is nearest
##   The bot's own RandomNumberGenerator is seeded from the run seed: `--fixed --seed=N` runs repeat.
##   --idle  never touch the pad (the hero still swings at what walks into his reach)
##   --nododge  ignore every threat (pure aggression probe; the name is from when there was a dodge)
##   --stop-stage=N          quit once stage N is cleared
##   --bot-debug             draw what the bot believes (aware threats, plan, target) for screenshots
##   --bot-log               print one "BOTHIT ..." line per damage instance
##   --tune=HP,DMG,TEMPO,SPEED,SLOTS   set the five difficulty dials (Tune.apply) for a soak of a mode
##   --bot-nopick=N          the card screen of round N is closed without a card (for "what is one pick
##                           worth" runs: --stage=N --grant=ID --bot-nopick=N against the same without --grant)
##   --bot-undying           a damage PROFILE run: whenever the hero is under half health he is filled up
##                           again (counted in "refills"), so one run shows what every round costs in
##                           health, whatever the build. Not a balance result: nobody dies in it.
##   --bot-picks=human|random   who chooses the augment cards on the card screens (needs --botui):
##       human (default)  the bot, the way a person would: see _pick_card() — a higher tier, a card
##                        that fits the build and, when hurt, a defensive card are more likely; the
##                        better the player (--bot-skill) the more deliberate the choice
##       random           the Director's own test choice: any card of the hand with the same odds
##
## What it understands (everything the game can show on the ground):
##   Telegraph circles / sectors / strips, strips and circles that TRACK and lock late, telegraphs
##   that follow an enemy, ownerless hazard circles, attacks that live on after their warning
##   (charges down a lane, shots down an aim line), `world.rings` shockwaves (outrun them or take them),
##   enemy projectiles. Every decision scores candidate moves against ALL of them at once, plus the
##   arena walls.
##
## RANGED JOBS. A job whose auto-attack reaches further than RANGED_FROM px (Job.engage_range) is played
## the way a person plays a ranged hero: hold near the far end of the reach and shoot from there, give
## ground to whatever closes in (toward where the room is, never into a corner), step out of a warning
## at once (he shoots on the walk: there is no swing to finish first), and spend the skill on the pack
## around the target, never with something already on him. The sloppy moods (_mash) walk up, stand
## and watch, and only back off from what is in their face.
## Nothing in it names a job: it is driven by the job's ranges only, and a melee job never enters that
## code (every new branch is behind `_ranged`, and none of them draws from the bot's dice).
##
## The bot thinks once per WORLD STEP (not per rendered frame): it rides a tiny entry in
## `world.extras`, so `--fast=N` does not change how it plays.
##
## Prints ONE line when the run ends (death, --stop-stage, --quit-after):  BOT {json}
##   end stage time kills best_combo hp max_hp dmg_taken job awakened picks stage_times frames seed
##   missing_sfx  +  skill dodges hp_min hp_min_pct hits iframe_dodges dmg_by_stage [[stage, dmg]..]
##   (dodges and iframe_dodges are always 0 now: kept so older result tables still parse)
##   dmg_by_stage_kind {"stage": {kind: dmg}}   (what dealt the damage of each round)
##   dmg_by_kind {kind: dmg} (kind = EnemyDB kind of the attacker, "volatile" = elite death blast,
##   "hazard" = ownerless circle of unknown origin, "unknown" = could not tell)  threats
##   {seen, reacted, blind}
##   hp_by_stage [[stage, share of max health when the round opened]..]   killer (the kind that dealt
##   the last blow of a run that ended in death, "" otherwise)   tune [hp, dmg, tempo, speed, slots]
##   healed (health given back during the run, in points)   picker ("human" | "random")

const PLAN_DT := 0.05                    # world seconds between two full plans
const TRAJ_DT := 0.04                    # candidate moves are predicted on this grid ...
const TRAJ_N := 36                       # ... this many samples ahead (1.44 s)
const HORIZON := 1.44
const NDIR := 16                         # walk directions tried
const ACC_LAG := 0.05                    # seconds lost getting up to speed
const BODY := 7.0                        # what Telegraph.contains() adds for the hero (PLAYER_RADIUS / 2)
const MARGIN := 10.0                     # extra px the bot wants between itself and a hit area
const URGENT := 0.28                     # a masher only reacts when it would be hit this soon
const LANE_SLOW := 380.0                 # slowest / fastest thing that comes down a strip after it fires
const LANE_FAST := 760.0
const LUNGE_PAD := 34.0                  # a basic swing can carry the hero about this far (stick idle only)
const TAP_HOLD := 0.05                   # seconds the thumb rests on a button
const TH_STICK := 0                      # the thumb: on the stick ...
const TH_GO := 1                         # ... in the air toward a button (the stick reads zero) ...
const TH_BTN := 2                        # ... on the button ...
const TH_BACK := 3                       # ... in the air back to the stick
const WALL := 150.0                      # closer than this to a wall counts as "cornered"
const RANGED_FROM := 250.0               # Job.engage_range from which a job is played as a RANGED one
const RANGED_HOLD := 0.84                # ... it likes to stand at this share of its reach ...
const RANGED_NEAR := 0.50                # ... and gives ground to anything nearer than this share
const RANGED_PACK := 150.0               # enemies this near its target make a pack worth the skill
const RANGED_STEP := 150.0               # how far ahead it looks for room when it gives ground
const RANGED_PANIC := 0.30               # a sloppy player only backs off from what is nearer than this share
const T_TELE := 0
const T_RING := 1
const T_PROJ := 2

## Target choice: px added to the distance when ranking enemies (negative = hunt it first).
const PRIO := {
	&"bannerman": -700.0, &"mortar": -330.0, &"sniper": -300.0, &"shaman": -280.0, &"slinger": -180.0,
	&"stalker": -60.0, &"mite": 20.0, &"brute": 120.0, &"shield": 220.0,
	&"healer": -500.0, &"chick": -160.0, &"cloud": -260.0, &"squid": -240.0, &"eye": -200.0, &"monkey": -200.0, &"thief": -140.0,
	&"hen": -80.0, &"cactus": 160.0, &"sumo": 120.0,
}
## Kinds worth a skill even when alone.
const TOUGH: Array[StringName] = [&"shield", &"brute", &"splitter", &"charger", &"bannerman", &"mortar",
	&"hen", &"crab", &"drummer", &"cactus", &"roly", &"sumo", &"eye", &"pinwheel"]


## One thing on screen that can hurt, and what the bot knows about it.
class Threat:
	var kind: int = 0
	var tele: Telegraph = null
	var ring: Dictionary = {}
	var proj: Projectile = null
	var src: StringName = &"unknown"     # attacker kind (for dmg_by_kind)
	var vis: bool = false                # has been on screen
	var noticed: bool = false
	var aware_at: float = INF            # world time from which the bot acts on it
	var next_look: float = 0.0           # next chance to notice it
	var ok: bool = true                  # the bot knows the right answer to this one
	var size_k: float = 1.0              # perceived size / true size
	var t_err: float = 0.0               # perceived fire time - true fire time (seconds)
	var mark: int = 0
	var fired_seen: bool = false
	var lock_seen: bool = false
	var fired_at: float = 0.0
	var f_last: Vector2 = Vector2.ZERO   # followed node: last position / velocity estimate
	var f_vel: Vector2 = Vector2.ZERO
	var f_has: bool = false


## Rides in world.extras so the bot is ticked once per world step.
class Ticker extends Node2D:
	var dead: bool = false
	var fn: Callable
	var draw_fn: Callable
	func tick(dt: float) -> void:
		if fn.is_valid():
			fn.call(dt)
		if draw_fn.is_valid():
			queue_redraw()
	func _draw() -> void:
		if draw_fn.is_valid():
			draw_fn.call(self)


# --- the human model ---------------------------------------------------------------------------------
var skill_lv: float = 0.7
var _rng := RandomNumberGenerator.new()
var _react: float = 0.26
var _p_notice: float = 0.9
var _p_correct: float = 0.9
var _aim_sigma: float = 0.2
var _time_sigma: float = 0.04
var _size_sigma: float = 0.05
var _mash_p: float = 0.1
var _thumb_travel: float = 0.1           # seconds between the stick and a button
var _two_thumbs: bool = false
var _prio_p: float = 0.8
var _no_dodge: bool = false
var _idle: bool = false
var _debug: bool = false
var _log: bool = false

# moods, re-rolled every few seconds
var _mood_at: float = -1.0
var _mash: bool = false
var _space_k: float = 1.0
var _orb_minded: bool = true
var _use_prio: bool = true
var _aim_at: float = -1.0
var _aim_err: float = 0.0
var _strafe: float = 1.0
var _strafe_at: float = 0.0
var _hold: bool = false                  # in reach: stand and let the combo work (else circle)

# --- perception ----------------------------------------------------------------------------------------
var _recs: Dictionary = {}               # instance id -> Threat (telegraphs, projectiles)
var _ring_recs: Array[Threat] = []
var _aware: Array[Threat] = []           # what the bot acts on this step
var _fired: Array[Threat] = []           # telegraphs that went off lately (attribution, ring lore)
## "kind:r/10" -> the shockwave that follows that slam. Learned whenever one is seen; the entry below
## is what anyone who has met a brute before already knows (design: r 120 slam, ring 420 px/s to r 520).
var _ring_lore: Dictionary = {
	"brute:12": {"speed": 420.0, "r0": 0.0, "r_max": 520.0, "share": 0.625},
}
var _vol_pos: Array[Vector2] = []        # where volatile elites are dying
var _vol_t: Array[float] = []
var _sweep: int = 0

# --- plan ------------------------------------------------------------------------------------------------
var _ticker: Ticker = null
var _plan_t: float = 0.0
var _target: Enemy = null
var _retarget_at: float = 0.0
var _stand: float = 84.0                 # learned: edge distance from which basic attacks connect
var _job_id: StringName = &""
var _ranged: bool = false                # the job shoots from afar (see RANGED JOBS above)
var _t_keep: Vector2 = Vector2.ZERO       # the way a ranged hero last gave ground (it keeps to it)
var _swing_est: float = 0.35
var _prev_act_t: float = 0.0
var _prev_act_id: StringName = &""
var _in_basic: bool = false
var _sw_edge: float = -1.0
var _sw_conn: int = -1
var _orb_pos: Vector2 = Vector2.ZERO
var _cast_lock: float = 0.0

var _t_dir: Vector2 = Vector2.ZERO       # tactical intent (before the safety layer)
var _t_mag: float = 0.0
var _t_attack: bool = false              # in reach of the target: the hero is (about to be) swinging
var _t_skill: bool = false
var _t_sub: bool = false

var _out_dir: Vector2 = Vector2.ZERO     # what goes to the Pad
var _out_skill: bool = false
var _out_sub: bool = false
var _th: int = TH_STICK                  # where the thumb is
var _th_at: float = 0.0                  # real time its current move ends
var _th_btn: StringName = &""
var _pushed: Vector2 = Vector2.ZERO      # where the stick pointed on the last step it was held
var _esc_dir: Vector2 = Vector2.ZERO
var _esc_t: float = -9.0
var _away: Vector2 = Vector2.ZERO

# candidate motion model (filled by _setup_motion / _eval)
var _dirs: PackedVector2Array = PackedVector2Array()
var _traj: PackedVector2Array = PackedVector2Array()
var _m_p0: Vector2 = Vector2.ZERO
var _m_speed: float = 250.0
var _m_root: float = 0.0                 # seconds still slowed by the running action / stun
var _m_root_mul: float = 0.0             # ... to this share of the speed
var _m_inv: float = 0.0                  # seconds of invulnerability left right now
var _m_drift: Vector2 = Vector2.ZERO     # slide already under way (knockback)
var _m_drift_t: float = 0.0
var _m_pad: float = 0.0                  # extra clearance asked of the candidate being tested
var _e_w: float = 0.0
var _e_first: float = INF
var _e_depth: float = 0.0
var _b_cost: float = 0.0
var _b_score: float = 0.0
var _b_first: float = INF
var _b_dir: Vector2 = Vector2.ZERO

# --- bookkeeping -------------------------------------------------------------------------------------------
var _last_stage: int = 0
var _stop_stage: int = 0
var _done: bool = false
var _hooked: bool = false
var _dmg_taken: float = 0.0
var _stage_dmg: float = 0.0
var _last_hp: float = -1.0
var _last_max: float = -1.0
var _last_shield: float = 0.0
var _hp_min: float = INF
var _hp_min_pct: float = 1.0
var _hits: int = 0
var _dodges: int = 0
var _iframe_dodges: int = 0
var _n_seen: int = 0
var _n_reacted: int = 0
var _n_blind: int = 0
var _by_kind: Dictionary = {}
var _dmg_by_stage: Array = []
var _dmg_stage_kind: Dictionary = {}   # "stage" -> {kind: damage}: what dealt the damage of each round
var last_hurt_kind: StringName = &""   # who dealt the last hit (read by test/aiprobe.gd)
var _stage_times: Array = []
var _stage_start_rt: float = 0.0
var _dead_rt: float = -1.0
var _hp_by_stage: Array = []           # [[stage, hp / max_hp when the round opened]..]
var _healed: float = 0.0               # health that came back during the run (points)
var _picker_human: bool = true         # --bot-picks: the bot chooses its cards itself
var _tune := PackedFloat32Array()      # --tune: the five dials of this run (empty: whatever the game set)
var _undying: bool = false             # --bot-undying
var _nopick: int = -1                  # --bot-nopick
var _refills: int = 0
var _pick_rng := RandomNumberGenerator.new()


## The world clock went back to zero (a tool started another run in the same game): forget what was planned on the old one.
func rewind() -> void:
	_mood_at = -1.0
	_aim_at = -1.0
	_strafe_at = 0.0
	_retarget_at = 0.0
	_cast_lock = 0.0


func _ready() -> void:
	_stop_stage = int(G.args.get("stop-stage", "0"))
	if G.args.has("tune"):
		var tv := String(G.args["tune"]).split(",")
		if tv.size() == 5:
			_tune = PackedFloat32Array([float(tv[0]), float(tv[1]), float(tv[2]), float(tv[3]), float(int(tv[4]))])
			_apply_tune()
		else:
			push_warning("--tune wants five numbers: hp,dmg,tempo,speed,slots")
	_picker_human = String(G.args.get("bot-picks", "human")) != "random"
	_undying = G.args.has("bot-undying")
	_nopick = int(G.args.get("bot-nopick", "-1"))
	_no_dodge = G.args.has("nododge")
	_idle = G.args.has("idle")
	_debug = G.args.has("bot-debug")
	_log = G.args.has("bot-log")
	_two_thumbs = int(G.args.get("bot-thumbs", "1")) >= 2
	_init_skill()
	_traj.resize(TRAJ_N + 1)
	for i in NDIR:
		_dirs.append(Vector2.RIGHT.rotated(TAU * float(i) / float(NDIR)))
	G.on_bot_over(_on_over)
	G.bot_node = self


func _init_skill() -> void:
	skill_lv = clampf(float(G.args.get("bot-skill", "0.7")), 0.0, 1.0)
	var k := 1.0 - skill_lv
	_react = 0.12 + 0.475 * k
	_p_notice = 1.0 - 0.75 * pow(k, 1.5)
	_p_correct = 1.0 - 0.6 * pow(k, 1.3)
	_aim_sigma = deg_to_rad(3.0 + 30.0 * k)
	_time_sigma = 0.012 + 0.09 * k
	_size_sigma = 0.02 + 0.10 * k
	_mash_p = clampf(1.15 - 1.5 * skill_lv, 0.0, 1.0)
	_thumb_travel = 0.07 + 0.11 * minf(k / 0.8, 1.0)
	_prio_p = pow(skill_lv, 0.7)
	_rng.seed = G.seed_base * 2 + 31337
	_pick_rng.seed = G.seed_base * 3 + 777


## --tune wins over whatever a mode set when the run started (asked every frame: five assignments).
func _apply_tune() -> void:
	if _tune.size() == 5:
		Tune.apply(_tune[0], _tune[1], _tune[2], _tune[3], int(_tune[4]))


func _process(_delta: float) -> void:
	_apply_tune()
	var w := G.world
	if w == null or _done:
		return
	if _ticker == null or not is_instance_valid(_ticker) or _ticker.is_queued_for_deletion():
		_ticker = Ticker.new()
		_ticker.fn = bot_tick
		_ticker.z_index = 80
		if _debug:
			_ticker.draw_fn = draw_debug
		w.add_extra(_ticker)
	var p := w.player
	if _picker_human and w.paused and not p.dead:
		_card_screen(w, p)
	if p.dead:
		_neutral()
		# with a UI the Director shows the result screen instead of calling G.bot_run_over()
		if _dead_rt < 0.0:
			_dead_rt = G.rt
		elif G.rt - _dead_rt >= 2.4:
			finish("dead")
	elif w.director.won and w.director.phase == Director.Phase.DEAD:
		finish("won")                     # (the last stage of a land: with a UI the result page is up by now)
	elif w.paused:
		_neutral()


## One world step (called by the Ticker, after the player, enemies, telegraphs and rings moved).
func bot_tick(dt: float) -> void:
	if not can_process():
		return                          # a tool steers (it switched the bot off): two thumbs on one stick is one too many
	var w := G.world
	if w == null or _done:
		return
	var p := w.player
	_book(w, p)
	if _done:
		return
	_sense(w, p, dt)
	if p.dead or p.input_locked or _idle:
		_neutral()
		return
	_watch_self(p)
	_plan_t -= dt
	if _plan_t <= 0.0:
		_plan_t = PLAN_DT
		_decide(w, p)
	_act(p)


func _neutral() -> void:
	Pad.bot_stick = Vector2.ZERO
	Pad.stick = Vector2.ZERO
	if _th == TH_BTN:
		Pad.release(_th_btn)
	_th = TH_STICK
	_pushed = Vector2.ZERO
	_out_skill = false
	_out_sub = false


# --- bookkeeping -----------------------------------------------------------------------------------------

func _book(w: World, p: Player) -> void:
	var d := w.director
	if not _hooked:
		_hooked = true
		p.off_owner(&"bot")
		p.on(&"hurt", _on_hurt, &"bot")
	if d.stage != _last_stage:
		if _last_stage > 0:
			_stage_times.append([_last_stage, snappedf(d.run_time - _stage_start_rt, 0.1)])
			_dmg_by_stage.append([_last_stage, snappedf(_stage_dmg, 0.1)])
		_stage_dmg = 0.0
		_stage_start_rt = d.run_time
		_last_stage = d.stage
		_hp_by_stage.append([d.stage, snappedf(p.hp / maxf(p.max_hp, 1.0), 0.001)])
		if _stop_stage > 0 and d.stage > _stop_stage:
			finish("stop-stage")
			return
	if _last_hp >= 0.0 and p.hp < _last_hp - 0.0001 and is_equal_approx(p.max_hp, _last_max):
		_count_damage(_last_hp - p.hp, &"other")      # hp lost outside take_hit() (not: a job with less health was put on)
	elif _last_hp >= 0.0 and p.hp > _last_hp + 0.0001 and d.stage > 0:
		_healed += p.hp - _last_hp
	if _undying and not p.dead and p.hp < p.max_hp * 0.5:
		p.hp = p.max_hp
		_refills += 1
	_last_hp = p.hp
	_last_max = p.max_hp
	_last_shield = p.shield
	if d.stage > 0:
		_hp_min = minf(_hp_min, p.hp)
		_hp_min_pct = minf(_hp_min_pct, p.hp / maxf(p.max_hp, 1.0))


func _count_damage(amount: float, kind: StringName) -> void:
	if amount <= 0.0:
		return
	_dmg_taken += amount
	_stage_dmg += amount
	_by_kind[kind] = float(_by_kind.get(kind, 0.0)) + amount
	var sk := str(maxi(_last_stage, 0))
	if not _dmg_stage_kind.has(sk):
		_dmg_stage_kind[sk] = {}
	var row: Dictionary = _dmg_stage_kind[sk]
	row[String(kind)] = snappedf(float(row.get(String(kind), 0.0)) + amount, 0.1)


## Player hook "hurt": runs inside take_hit(), i.e. while the world is still resolving the attack.
func _on_hurt(h: Hit) -> void:
	var w := G.world
	var p := w.player
	var lost := maxf(0.0, h.amount - maxf(0.0, _last_shield - p.shield))
	lost = minf(lost, maxf(_last_hp, 0.0))
	_last_hp = p.hp
	_last_shield = p.shield
	_hits += 1
	var kind := _attribute(w, p, h)
	last_hurt_kind = kind
	_count_damage(lost, kind)
	if _log:
		print("BOTHIT t=%.2f stage=%d by=%s dmg=%.1f hp=%.1f | %s" % [G.t, w.director.stage, kind, lost, p.hp, _why(w, p)])


## --bot-log: what the bot knew about the thing that just hit it.
func _why(w: World, p: Player) -> String:
	var rec: Threat = null
	for t in w.telegraphs:
		if t.fired:
			var r: Threat = _recs.get(t.get_instance_id())
			if r != null and not r.fired_seen:
				rec = r
				break
	if rec == null:
		for rr in _ring_recs:
			if bool(rr.ring.get("done", false)):
				rec = rr
	var know := "?"
	if rec != null:
		know = "noticed=%s aware_in=%.2f ok=%s size=%.2f terr=%.2f" % [rec.noticed, rec.aware_at - G.t, rec.ok, rec.size_k, rec.t_err]
	return "%s mash=%s acting=%s out=%s aware:%s" % [
		know, _mash, p.act.get("id", &"-"), _out_dir.snapped(Vector2(0.01, 0.01)), _threat_list()]


func _threat_list() -> String:
	var out := ""
	for rec in _aware:
		if rec.kind == T_TELE:
			out += " %s/%s(%.2f)" % [rec.src, ["circle", "sector", "strip"][rec.tele.shape], rec.tele.dur - rec.tele.t]
		elif rec.kind == T_RING:
			out += " %s/ring(r=%.0f)" % [rec.src, float(rec.ring.r)]
		else:
			out += " %s/shot" % rec.src
	return out


## Which enemy kind just hurt the hero? Exact for warning shapes, projectiles, rings and
## Enemy.hurt_player(); a best guess for body hits that follow a warning (charges).
func _attribute(w: World, p: Player, h: Hit) -> StringName:
	for rec in _ring_recs:
		if bool(rec.ring.get("done", false)) and not rec.fired_seen and (rec.ring.pos as Vector2).distance_squared_to(h.origin) < 4.0:
			rec.fired_seen = true
			return rec.src
	for t in w.telegraphs:
		if not t.fired:
			continue
		var rec: Threat = _recs.get(t.get_instance_id())
		if rec == null or rec.fired_seen:
			continue                       # fired on an earlier step
		if t.on_fire.is_valid() or t.contains(p.position, Cfg.PLAYER_RADIUS):
			return rec.src
	for id: int in _recs:
		var pr_rec: Threat = _recs[id]
		if pr_rec.kind == T_PROJ and is_instance_valid(pr_rec.proj) and pr_rec.proj.position.distance_squared_to(h.origin) < 4.0:
			return pr_rec.src
	for e in w.enemies:
		if e.position.distance_squared_to(h.origin) < 4.0:
			return e.kind
	# a body hit after its warning went off (a charge down its lane)
	for i in range(_fired.size() - 1, -1, -1):
		var fr := _fired[i]
		if G.t - fr.fired_at <= 1.2 and fr.tele.on_fire.is_valid() and fr.tele.contains(p.position, Cfg.PLAYER_RADIUS + 40.0):
			return fr.src
	var near := w.nearest_enemy(h.origin, 90.0)
	if near != null and (near.armored() or near.token):
		return near.kind
	return &"unknown"


# --- perception --------------------------------------------------------------------------------------------

func _mk(kind: int) -> Threat:
	var rec := Threat.new()
	rec.kind = kind
	rec.ok = _rng.randf() < _p_correct
	if rec.ok:
		rec.size_k = clampf(1.0 + _rng.randfn(0.0, _size_sigma), 0.7, 1.3)
	else:
		rec.size_k = _rng.randf_range(0.55, 0.9)      # "I thought I was out of it"
	rec.t_err = clampf(_rng.randfn(0.0, _time_sigma), -0.25, 0.25)
	return rec


## Has the bot registered this threat yet? (notice roll, then the reaction delay)
func _look(rec: Threat, now: float) -> bool:
	if not rec.noticed:
		if now < rec.next_look:
			return false
		var pn := _p_notice * (1.0 - 0.04 * (1.0 - skill_lv) * minf(float(_aware.size()), 6.0))
		if _rng.randf() < pn:
			rec.noticed = true
			rec.aware_at = now + _react * _rng.randf_range(0.85, 1.2) * (0.7 if rec.kind == T_PROJ else 1.0)
		else:
			rec.next_look = now + 0.25
			return false
	return now >= rec.aware_at


func _sense(w: World, p: Player, dt: float) -> void:
	_aware.clear()
	_sweep += 1
	var now := G.t
	var pp := p.position
	# volatile elites leave an ownerless blast where they die: remember where
	for i in range(_vol_t.size() - 1, -1, -1):
		if now - _vol_t[i] > 1.0:
			_vol_t.remove_at(i)
			_vol_pos.remove_at(i)
	for e in w.enemies:
		if e.affix == &"volatile" and e.dying_t >= 0.0:
			var found := false
			for i in _vol_pos.size():
				if _vol_pos[i].distance_squared_to(e.position) < 900.0:
					_vol_pos[i] = e.position
					_vol_t[i] = now
					found = true
					break
			if not found:
				_vol_pos.append(e.position)
				_vol_t.append(now)
	# warning shapes
	for t in w.telegraphs:
		if t.cancelled:
			continue
		var id := t.get_instance_id()
		var rec: Threat = _recs.get(id)
		if rec == null:
			rec = _mk(T_TELE)
			rec.tele = t
			rec.src = _tele_src(w, t)
			_recs[id] = rec
		rec.mark = _sweep
		if t.fired:
			if not rec.fired_seen:
				rec.fired_seen = true
				rec.fired_at = now
				_fired.append(rec)
				if _fired.size() > 12:
					_fired.remove_at(0)
				_n_seen += 1
				if rec.noticed and rec.aware_at <= now:
					_n_reacted += 1
				else:
					_n_blind += 1
			continue
		if t.follow != null and is_instance_valid(t.follow):
			var fp := t.follow.position
			if rec.f_has and dt > 0.0:
				rec.f_vel = rec.f_vel.lerp((fp - rec.f_last) / dt, 0.2)
			rec.f_last = fp
			rec.f_has = true
		if not rec.vis:
			if not _tele_visible(w, t):
				continue
			rec.vis = true
			rec.next_look = now
		if t.track_mode != 0 and not rec.ok:
			# "it is still aiming, I will deal with it later": a bot that does not know the pattern
			# only reacts to the LOCK, one full reaction time after it
			if t.t < t.track_until:
				continue
			if not rec.lock_seen:
				rec.lock_seen = true
				rec.noticed = false
				rec.next_look = now
		if not _no_dodge and _look(rec, now):
			_aware.append(rec)
	# a strip that launched something (a charge, a shot) stays a threat until that has gone by
	if not _no_dodge:
		for fr in _fired:
			var ft := fr.tele
			if ft.shape == Telegraph.Shape.STRIP and ft.on_fire.is_valid() and fr.noticed and fr.aware_at <= now:
				if LANE_SLOW * (now - fr.fired_at) - 70.0 < ft.length:
					_aware.append(fr)
	# shockwave rings
	for ring in w.rings:
		var rr: Threat = null
		for x in _ring_recs:
			if is_same(x.ring, ring):
				rr = x
				break
		if rr == null:
			rr = _mk(T_RING)
			rr.ring = ring
			rr.vis = true
			rr.next_look = now
			_ring_src(w, rr)
			_ring_recs.append(rr)
		rr.mark = _sweep
		if bool(ring.get("done", false)):
			continue
		if not _no_dodge and _look(rr, now):
			_aware.append(rr)
	for i in range(_ring_recs.size() - 1, -1, -1):
		if _ring_recs[i].mark != _sweep:
			_ring_recs.remove_at(i)
	# enemy projectiles (lobbed ones never collide: their landing circle is the threat)
	for pr in w.projectiles:
		if pr.team != 1 or pr.dead or pr.lob:
			continue
		var pid := pr.get_instance_id()
		var prec: Threat = _recs.get(pid)
		if prec == null:
			prec = _mk(T_PROJ)
			prec.proj = pr
			prec.src = _proj_src(w, pr)
			_recs[pid] = prec
		prec.mark = _sweep
		if not prec.vis:
			if not w.on_screen(pr.position, -30.0):
				continue
			prec.vis = true
			prec.next_look = now
		if _no_dodge or not _look(prec, now):
			continue
		# only shots that can come near matter
		var rel := pp - pr.position
		var sp := pr.vel.length()
		if sp < 1.0 or (rel.length() > 60.0 and pr.vel.dot(rel) < 0.0):
			continue
		if absf(rel.cross(pr.vel / sp)) > 280.0 or rel.length() > sp * HORIZON + 300.0:
			continue
		_aware.append(prec)
	if (_sweep & 31) == 0 and not _recs.is_empty():
		for id2: int in _recs.keys():
			if (_recs[id2] as Threat).mark != _sweep:
				_recs.erase(id2)


func _tele_visible(w: World, t: Telegraph) -> bool:
	if t.shape == Telegraph.Shape.STRIP:
		return w.on_screen(t.pos, 0.0) or w.on_screen(t.tip(), 0.0) or Mx.seg_dist(w.cam_pos, t.pos, t.tip()) < 380.0
	return w.on_screen(t.pos, -t.r)


func _tele_src(w: World, t: Telegraph) -> StringName:
	if t.owner != null and is_instance_valid(t.owner):
		return t.owner.kind
	if t.by != &"":
		return t.by
	for i in _vol_pos.size():
		if _vol_pos[i].distance_to(t.pos) < 40.0:
			return &"volatile"
	var b := w.boss()
	if b != null:
		return b.kind
	for e in w.enemies:
		if not e.dead and e.kind == &"mortar":
			return &"mortar"
	return &"hazard"


func _proj_src(w: World, pr: Projectile) -> StringName:
	var e := w.nearest_enemy(pr.position - pr.vel * 0.02, 160.0)
	if e != null:
		return e.kind
	var b := w.boss()
	return b.kind if b != null else &"shot"


## Who threw this ring? Also learns "this attack is followed by a ring" for next time.
func _ring_src(w: World, rr: Threat) -> void:
	var c: Vector2 = rr.ring.pos
	rr.src = &"ring"
	for i in range(_fired.size() - 1, -1, -1):
		var fr := _fired[i]
		if G.t - fr.fired_at <= 0.15 and fr.tele.pos.distance_to(c) < 60.0:
			rr.src = fr.src
			if fr.tele.shape == Telegraph.Shape.CIRCLE:
				var key := _lore_key(fr.src, fr.tele.r)
				if _ring_lore.has(key) and fr.ok and fr.noticed and fr.aware_at <= G.t:
					# the bot was waiting for exactly this ring: no fresh reaction time needed
					rr.noticed = true
					rr.aware_at = G.t
					rr.ok = true
					rr.t_err = fr.t_err
				_ring_lore[key] = {
					"speed": float(rr.ring.speed), "r0": float(rr.ring.r), "r_max": float(rr.ring.r_max),
					"share": float(rr.ring.amount) / maxf(fr.tele.amount, 0.01),
				}
			return
	var e := w.nearest_enemy(c, 200.0)
	if e != null:
		rr.src = e.kind


func _lore_key(src: StringName, r: float) -> String:
	return "%s:%d" % [src, int(r / 10.0)]


# --- watching the own body: swing length, reach ---------------------------------------------------------------

func _watch_self(p: Player) -> void:
	if p.job.id != _job_id:
		_job_id = p.job.id
		_stand = clampf(p.job.aim_range * 0.42, 40.0, 320.0)
		_ranged = p.job.engage_range >= RANGED_FROM
	if _ranged:
		_stand = p.engage_reach() * RANGED_HOLD     # nothing to learn: the reach is the job's own number
	if p.acting():
		var aid: StringName = p.act.get("id", &"")
		if p.act_t < _prev_act_t or aid != _prev_act_id:
			_swing_done(p)
			_in_basic = p.act.get("kind", &"") == &"basic"
			if _in_basic:
				_swing_est = lerpf(_swing_est, p.act_dur, 0.3)
				_sw_conn = p.connected_swing
				_sw_edge = -1.0
				if is_instance_valid(p.aim_target) and not p.aim_target.dead:
					_sw_edge = p.position.distance_to(p.aim_target.position) - p.aim_target.radius
		_prev_act_t = p.act_t
		_prev_act_id = aid
	else:
		_swing_done(p)
		_prev_act_t = 0.0
		_prev_act_id = &""


## A basic swing ended: did it connect from where it started? Learn the reach from that.
func _swing_done(p: Player) -> void:
	if not _in_basic:
		return
	_in_basic = false
	if _sw_edge < 0.0 or _ranged:
		return
	var hi := p.job.aim_range * 0.85
	if p.connected_swing != _sw_conn:
		_stand = clampf(maxf(_stand, _sw_edge - 20.0), 30.0, hi)
	elif _sw_edge <= _stand + 22.0:
		_stand = clampf(lerpf(_stand, minf(_stand, _sw_edge - 26.0), 0.5), 30.0, hi)


# --- tactics: who to hit, where to stand ------------------------------------------------------------------------

func _target_ok() -> bool:
	return _target != null and is_instance_valid(_target) and not _target.dead and _target.targetable


## Winding up to blow itself up (bomber): a circle that follows its own body.
func _fusing(e: Enemy) -> bool:
	for t in e.telegraphs:
		if not t.fired and not t.cancelled and t.shape == Telegraph.Shape.CIRCLE and (t.follow == e or e.kind == &"bomber"):
			return true
	return false


func _recovering(e: Enemy) -> bool:
	if e.stun_t > 0.0:
		return true
	for fr in _fired:
		if G.t - fr.fired_at <= 1.0 and fr.tele.owner == e:
			return true
	return false


func _pick_target(w: World, p: Player) -> void:
	var best: Enemy = null
	var bs := INF
	var pp := p.position
	for e in w.enemies:
		if e.dead or not e.targetable:
			continue
		var edge := e.position.distance_to(pp) - e.radius
		var sc := edge
		if _use_prio and not _mash:
			sc += float(PRIO.get(e.kind, 0.0))
			if e.kind == &"bomber" and edge < 240.0:
				sc -= 120.0                 # cut it down before it gets to light the fuse
			if _fusing(e):
				sc += 3000.0                # never walk into a lit fuse
			elif _recovering(e):
				sc -= 110.0                 # punish window
		if e == _target:
			sc -= 40.0
		if sc < bs:
			bs = sc
			best = e
	_target = best


## Unit-ish vector pointing into the arena when `q` is near a wall (ZERO in the open).
func _inward(q: Vector2) -> Vector2:
	var a := Cfg.ARENA
	var v := Vector2.ZERO
	var dl := q.x - a.position.x
	var dr := a.end.x - q.x
	var du := q.y - a.position.y
	var dd := a.end.y - q.y
	if dl < WALL:
		v.x += 1.0 - dl / WALL
	if dr < WALL:
		v.x -= 1.0 - dr / WALL
	if du < WALL:
		v.y += 1.0 - du / WALL
	if dd < WALL:
		v.y -= 1.0 - dd / WALL
	return v


func _orb_wanted(w: World, p: Player, hp_frac: float, idle_now: bool) -> bool:
	if w.orbs.is_empty() or hp_frac >= 0.92:
		return false
	var bd := INF
	for o in w.orbs:
		if bool(o.fly):
			continue
		var op: Vector2 = o.pos
		var d := op.distance_to(p.position)
		if d < bd:
			bd = d
			_orb_pos = op
	if bd == INF:
		return false
	if not _orb_minded:
		return bd < 150.0
	return idle_now or hp_frac < 0.55 or bd < 260.0


func _tactic(w: World, p: Player) -> void:
	_t_dir = Vector2.ZERO
	_t_mag = 0.0
	_t_attack = false
	_t_skill = false
	_t_sub = false
	var now := G.t
	if now >= _mood_at:
		_mood_at = now + 2.5
		_mash = _rng.randf() < _mash_p
		_space_k = 1.0 - (1.0 - skill_lv) * _rng.randf_range(0.0, 0.6)
		_orb_minded = _rng.randf() < 0.35 + 0.65 * skill_lv
		_use_prio = _rng.randf() < _prio_p
	if now >= _aim_at:
		_aim_at = now + 0.35
		_aim_err = _rng.randfn(0.0, _aim_sigma)
	if now >= _strafe_at:
		_strafe_at = now + _rng.randf_range(0.8, 1.8)
		_strafe = -_strafe
		_hold = _rng.randf() < 0.75 - 0.45 * skill_lv     # the better the player, the less he stands still
	if now >= _retarget_at or not _target_ok():
		_retarget_at = now + 0.3
		_pick_target(w, p)
	var e := _target
	var pp := p.position
	var hp_frac := p.hp / maxf(p.max_hp, 1.0)
	var edge := INF
	var n := Vector2(p.facing, 0)
	if e != null:
		var to := e.position - pp
		var dist := to.length()
		edge = dist - e.radius
		if dist > 1.0:
			n = to / dist
	var stand := _stand * _space_k
	var reach_at := _stand + 20.0
	if _orb_wanted(w, p, hp_frac, e == null):
		var ov := _orb_pos - pp
		if ov.length() > 12.0:
			_t_dir = ov.normalized()
			_t_mag = 1.0
		_t_attack = e != null and edge <= reach_at * 0.7      # only swat what stands in the way
		return
	if e == null:
		# between waves: back toward the middle, never wait in a corner
		if pp.length() > 90.0:
			_t_dir = -pp.normalized()
			_t_mag = 0.7
		return
	if _ranged:
		_tactic_ranged(w, p, n, edge)
	elif _mash:
		# the sloppy way: straight into the nearest one and stay in its face
		_t_dir = n
		_t_mag = 1.0 if edge > 26.0 else 0.6
		_t_attack = edge <= p.engage_reach()
	else:
		var in_reach := edge <= reach_at
		var cur := -n                              # from the enemy to me
		var off := cur                             # where I would like to stand, seen from the enemy
		var inw := _inward(e.position)
		if inw != Vector2.ZERO:
			off = (cur + inw * 1.2).normalized()       # keep the enemy between me and the wall
		var ang := cur.angle_to(off)
		if absf(ang) > 0.6 and stand < 170.0 and edge < stand + 150.0:
			# go round it at arm's length
			var tang := cur.rotated(signf(ang) * PI * 0.5)
			var radial := clampf((edge - stand) / 50.0, -1.0, 1.0)
			_t_dir = (tang + n * radial * 0.8).normalized()
			_t_mag = 1.0
			_t_attack = in_reach and absf(ang) < 1.25
			if _t_attack:
				_t_mag = 0.75                      # keeps circling: the hero swings on the move
		elif edge > stand:
			_t_dir = n
			_t_mag = 1.0
			_t_attack = in_reach
		else:
			# In reach: the hero swings by himself (and aims by himself). What is left to do is footwork.
			_t_attack = true
			if stand > 130.0 and edge < stand * 0.45:
				_t_dir = -n                        # a ranged job backs off
				_t_mag = 0.45
			elif edge < stand * 0.45 and stand > 50.0:
				_t_dir = (-n + n.orthogonal() * (0.7 * _strafe)).normalized()    # too close: back to arm's length
				_t_mag = 0.6
			elif _hold:
				_t_dir = n                         # stand: an idle stick lets every swing lunge and land
				_t_mag = 0.0
			else:
				var radial2 := clampf((edge - stand * 0.8) / 40.0, -1.0, 1.0)
				_t_dir = (n.orthogonal() * _strafe + n * (radial2 * 0.6)).normalized()   # circle at arm's length
				_t_mag = 0.6
		if not in_reach:
			var inp := _inward(pp)
			if inp != Vector2.ZERO:
				_t_dir = (_t_dir + inp * 0.8).normalized()
	# casts
	if now < _cast_lock or edge > maxf(200.0, p.job.aim_range):
		return
	if p.job.skill_label != "" and p.cd_skill.ready():
		_t_skill = _worth_casting(w, p, e, edge)
	elif not p.sub_skill.is_empty() and p.cd_sub.ready():
		_t_sub = _worth_casting(w, p, e, edge)


## A RANGED job's footwork (see the header). `n` points at the target, `edge` is its distance.
func _tactic_ranged(w: World, p: Player, n: Vector2, edge: float) -> void:
	var reach := p.engage_reach()
	var want := _stand * _space_k                    # the sloppy stand nearer than they should
	_t_attack = edge <= reach
	if _mash:
		# the sloppy way: walk up until it fires, then stand there and watch. Only something right in
		# his face moves him, and then straight back, wall or no wall.
		if edge > reach * 0.7:
			_t_dir = n
			_t_mag = 1.0
			return
		var face: Enemy = null
		var fd := reach * RANGED_PANIC
		for o in w.enemies:
			if o.dead or not o.targetable:
				continue
			var d := o.position.distance_to(p.position) - o.radius
			if d < fd:
				fd = d
				face = o
		if face != null and face.position.distance_to(p.position) > 1.0:
			_t_dir = (p.position - face.position).normalized()
			_t_mag = 1.0
		return
	# Where the room is: of the ways he could walk, the one that ends furthest from every enemy and
	# off the walls (so he goes ROUND a pack along the open side, never into a corner).
	var pp := p.position
	var near := reach * RANGED_NEAR
	var gap0 := _room_at(w, pp)
	var best := Vector2.ZERO
	var best_s := -INF
	for i in NDIR:
		var d := Vector2.RIGHT.rotated(TAU * float(i) / float(NDIR))
		var q := pp + d * RANGED_STEP
		var sc := minf(_room_at(w, q), _room_at(w, pp + d * (RANGED_STEP * 0.5)) + 40.0)
		if _target_ok():
			sc -= maxf(0.0, q.distance_to(_target.position) - _target.radius - reach)    # ... and still in reach
		sc += d.dot(_t_keep) * 12.0                  # no dithering between two equal ways
		if sc > best_s:
			best_s = sc
			best = d
	if gap0 < near:
		_t_dir = best                                # something is on him: go, now
		_t_mag = 1.0
		_t_keep = best
	elif edge > reach - 14.0:
		_t_dir = n                                   # walk it into reach
		_t_mag = 1.0
	elif gap0 < want and best_s > gap0 + 24.0:
		_t_dir = best                                # nearer than he likes: drift to where there is room
		_t_mag = 0.8
		_t_keep = best
	else:
		_t_dir = n                                   # in the band: stand and shoot
		_t_mag = 0.0


## How much room a ranged hero has at `q`: the gap to the nearest enemy (capped at his reach), less
## what the walls take (a spot outside the court is worth nothing).
func _room_at(w: World, q: Vector2) -> float:
	var a := Cfg.ARENA
	var room := 420.0
	for o in w.enemies:
		if o.dead or not o.targetable:
			continue
		room = minf(room, q.distance_to(o.position) - o.radius)
	var wall := minf(minf(q.x - a.position.x, a.end.x - q.x), minf(q.y - a.position.y, a.end.y - q.y))
	if wall < Cfg.ARENA_PAD:
		return -1000.0
	if wall < WALL:
		room -= (WALL - wall) * 0.9
	return room


func _worth_casting(w: World, p: Player, e: Enemy, edge: float) -> bool:
	if _ranged:
		# the blast lands on the pack round the target, not round the hero
		var pack := 0
		var close := 0
		var near := p.engage_reach() * RANGED_NEAR
		for o in w.enemies:
			if o.dead or not o.targetable:
				continue
			if o.position.distance_to(e.position) - o.radius < RANGED_PACK:
				pack += 1
			if o.position.distance_to(p.position) - o.radius < near:
				close += 1
		if _mash:
			return pack >= 1 and edge < p.engage_reach()
		if close > 0:
			return false                 # a cast roots him: never with something already on him
		if pack >= 3 or e.is_boss or e.is_elite or e.kind in TOUGH:
			return true
		return pack >= 2 and e.hp > p.atk() * 1.5
	if _mash:
		return edge < 190.0
	var near := 0
	for o in w.enemies:
		if not o.dead and o.targetable and o.position.distance_to(p.position) - o.radius < 210.0:
			near += 1
	if near >= 2 or e.is_boss or e.is_elite or e.kind in TOUGH:
		return true
	return e.hp > p.atk() * 2.5          # a lone, nearly dead fodder is not worth a cooldown


# --- the plan: tactics first, then the safety layer -----------------------------------------------------------------

func _decide(w: World, p: Player) -> void:
	_tactic(w, p)
	_out_dir = _t_dir.rotated(_aim_err) * _t_mag
	_out_skill = _t_skill
	_out_sub = _t_sub
	if _aware.is_empty() and w.pools.is_empty() and not _thorns_about(w, p):
		return
	_safety(p)


func _setup_motion(p: Player) -> void:
	_m_p0 = p.position
	_m_speed = p.stats.get_stat(&"move") * p.speed_mul()
	_m_inv = maxf(0.0, p.invuln_until - G.t)
	_m_root = 0.0
	_m_root_mul = 0.0
	_m_drift = Vector2.ZERO
	_m_drift_t = 0.0
	if p.push != Vector2.ZERO:
		var sp := p.push.length()
		_m_drift = p.push / sp * (sp * sp / (2.0 * Actor.KNOCK_DECEL))
		_m_drift_t = sp / Actor.KNOCK_DECEL
	if p.stun_t > 0.0:
		_m_root = p.stun_t
	elif p.acting():
		_m_root = maxf(0.0, p.act_dur - p.act_t)
		_m_root_mul = float(p.act.get("move", 0.2))
		if p.act.get("kind", &"") == &"basic":
			_m_root_mul = maxf(_m_root_mul, Cfg.BASIC_MOVE_MIN)      # an auto-attack never holds the hero


func _safety(p: Player) -> void:
	_setup_motion(p)
	# what the tactics want to do, as a candidate: swinging = more or less rooted on the spot
	var tv := Vector2.ZERO
	var shift := Vector2.ZERO
	var c0 := 0.0
	var first0 := INF
	if _t_attack and _t_mag < 0.3:
		# Standing in reach with the stick idle: every swing lunges at whatever the hero picked, so the
		# spot is only safe with room to spare around it.
		if _target_ok() and not _ranged:
			var to := _target.position - p.position
			shift = to.normalized() * clampf(to.length() - _target.radius - 36.0, 0.0, 54.0)
		_m_pad = 0.0 if _ranged else LUNGE_PAD       # (a shot from afar carries nobody anywhere)
		c0 = _eval(Vector2.ZERO, 0.0)
		first0 = _e_first
		_m_pad = 0.0
		_m_p0 += shift
	else:
		tv = _t_dir * (_t_mag * _m_speed)
		c0 = _eval(tv, 0.0)
		first0 = _e_first
		if c0 <= 0.0 and _eval(Vector2.ZERO, 0.0) > 0.0 and _e_first < 0.8:
			# the wandering tactical path happens to lead out of it: not good enough, leave on a straight line
			c0 = 1.0e9
			first0 = _e_first
	if c0 <= 0.0:
		return
	if _mash and first0 > URGENT:
		return                                       # keeps mashing until it is almost too late
	if _t_attack and not _mash and not _ranged and first0 > _swing_est + 0.2:
		# (a ranged hero shoots on the walk: he has nothing to wait for and leaves at once)
		_out_skill = false                           # no long casts with something on the way
		_out_sub = false
		_best_walk(_swing_est + 0.08)
		if _b_cost <= 0.0:
			return                                   # still time for one more swing before walking out
	_m_p0 -= shift
	_out_skill = false
	_out_sub = false
	# the most pressing threat: where "away" is (the sloppy escape direction)
	_away = Vector2.ZERO
	var soonest := INF
	for rec in _aware:
		var tt := 0.0
		var c := p.position
		if rec.kind == T_TELE:
			tt = rec.tele.dur - rec.tele.t
			c = rec.tele.pos
		elif rec.kind == T_RING:
			c = rec.ring.pos
			tt = (c.distance_to(p.position) - float(rec.ring.r)) / maxf(float(rec.ring.speed), 1.0)
		elif is_instance_valid(rec.proj):
			c = rec.proj.position
			tt = c.distance_to(p.position) / maxf(rec.proj.vel.length(), 1.0)
		if tt < soonest and c.distance_to(p.position) > 1.0:
			soonest = tt
			_away = (p.position - c).normalized()
	_best_walk(0.0)
	var wc := _b_cost
	var wfirst := _b_first
	var wdir := _b_dir
	if wc <= 0.0:
		_escape(wdir)
		return
	# Walking does not get out of everything, and there is nothing else: no dodge. If it does not even
	# make things less bad (a shockwave that cannot be outrun, a corner with no way out) the hero
	# carries on with what he was doing and takes it; otherwise he takes the least bad way out.
	if wc >= c0 - 0.01:
		return
	_escape(wdir)                                    # least bad: buys time


func _escape(dir: Vector2) -> void:
	_out_dir = dir.rotated(_aim_err * 0.5)
	_esc_dir = dir
	_esc_t = G.t


## Try standing still and walking in NDIR directions, starting `w` seconds from now.
func _best_walk(w: float) -> void:
	_b_cost = INF
	_b_score = -INF
	_b_first = INF
	_b_dir = Vector2.ZERO
	if w <= 0.0 and G.t - _esc_t < 0.3 and _esc_dir != Vector2.ZERO:
		# already on the way out: keep to that line while it still works (no dithering)
		if _eval(_esc_dir * _m_speed, 0.0) <= 0.0:
			_b_cost = 0.0
			_b_dir = _esc_dir
			return
	for i in NDIR + 1:
		var dir := Vector2.ZERO if i == NDIR else _dirs[i]
		var c := _eval(dir * _m_speed, w)
		var sc := _score(dir, 0.5)
		if c > 0.0:
			sc += _e_first * 2.0 - _e_depth * 0.02       # among losers: buy time, end near the edge
		if c < _b_cost - 0.01 or (c <= _b_cost + 0.01 and sc > _b_score):
			_b_cost = c
			_b_score = sc
			_b_first = _e_first
			_b_dir = dir


## How much the bot LIKES where a candidate takes it (used between equally safe candidates).
func _score(dir: Vector2, at: float) -> float:
	var q := _traj_at(at)
	var sc := 0.0
	if _target_ok():
		sc -= absf(q.distance_to(_target.position) - _target.radius - _stand) * 0.008 * skill_lv   # stay in reach to punish
	else:
		sc -= q.length() * 0.0008
	sc -= _inward(q).length() * 0.9                      # not into a wall, never into a corner
	sc += dir.dot(_t_dir) * 0.25
	sc += dir.dot(_away) * (1.0 - skill_lv)              # the sloppy just run straight away
	if G.t - _esc_t < 0.25:
		sc += dir.dot(_esc_dir) * 0.35                   # do not dither
	return sc


# --- candidate prediction --------------------------------------------------------------------------------------------

## Predicted damage if the hero moves like this: waits `w` seconds, then walks with velocity `v`.
## Fills _e_first (time of the first hit) and _e_depth.
func _eval(v: Vector2, w: float) -> float:
	_build_traj(v, w)
	_e_w = w
	_e_first = INF
	_e_depth = 0.0
	var cost := 0.0
	for rec in _aware:
		if rec.kind == T_TELE:
			cost += _cost_tele(rec)
		elif rec.kind == T_RING:
			cost += _cost_ring(rec)
		else:
			cost += _cost_proj(rec)
	if not G.world.pools.is_empty():
		cost += _cost_pools()
	return cost + _cost_thorns()


func _build_traj(v: Vector2, w: float) -> void:
	var a := Cfg.ARENA
	var x0 := a.position.x + Cfg.ARENA_PAD
	var x1 := a.end.x - Cfg.ARENA_PAD
	var y0 := a.position.y + Cfg.ARENA_PAD
	var y1 := a.end.y - Cfg.ARENA_PAD
	var root := maxf(0.0, _m_root - w)
	var held := _held_up(v)
	for k in TRAJ_N + 1:
		var t := k * TRAJ_DT
		var q := _m_p0
		if _m_drift_t > 0.0:
			q += _m_drift * minf(t / _m_drift_t, 1.0)
		var tm := t - w
		if tm > 0.0:
			if tm > held.x:
				tm = maxf(held.x, tm - held.y)
			q += v * (minf(tm, root) * _m_root_mul + maxf(0.0, tm - root - ACC_LAG))
		_traj[k] = Vector2(clampf(q.x, x0, x1), clampf(q.y, y0, y1))


func _traj_at(t: float) -> Vector2:
	var f := clampf(t / TRAJ_DT, 0.0, float(TRAJ_N))
	var k := int(f)
	if k >= TRAJ_N:
		return _traj[TRAJ_N]
	return _traj[k].lerp(_traj[k + 1], f - float(k))


## Is the hero invulnerable `ts` seconds from now? (Only what is already running: the beat after a
## hit, a skill's own cast. Nothing the bot could decide to do makes him so.)
func _inv_at(ts: float) -> bool:
	return ts < _m_inv


## > 0: point q is that many px INSIDE the shape (grown by `pad`); <= 0: outside.
func _depth(shape: int, q: Vector2, pos: Vector2, dir: Vector2, r: float, half: float, length: float, width: float, pad: float, hole: float = 0.0) -> float:
	if shape == Telegraph.Shape.CIRCLE:
		var dc := q.distance_to(pos)
		return r + pad - dc if hole <= 0.0 else minf(r + pad - dc, dc - maxf(hole - pad, 4.0))
	if shape == Telegraph.Shape.SECTOR:
		var v := q - pos
		var d := v.length()
		var rad := r + pad - d
		if rad <= 0.0 or d < pad + 6.0 or half >= PI - 0.001:
			return rad
		var lim := half + asin(clampf(pad / d, 0.0, 1.0))
		return minf(rad, (lim - absf(dir.angle_to(v))) * d)
	return width * 0.5 + pad - Mx.seg_dist(q, pos, pos + dir * length)


func _cost_tele(rec: Threat) -> float:
	var t := rec.tele
	if t.fired:
		# the warning is gone, the attack it started is still coming down the lane
		if _lane_hit(rec, t.pos, t.dir, rec.fired_at - G.t):
			return t.amount if t.amount > 0.0 else 8.0
		return 0.0
	var tf := maxf(0.0, t.dur - t.t + rec.t_err)
	if tf > HORIZON:
		return 0.0
	var pos := t.pos
	var dir := t.dir
	var pad := BODY + MARGIN + _m_pad
	if t.follow != null and is_instance_valid(t.follow):
		# it moves with its owner (a lit bomber, a leaping boss): lead it, and keep a wider berth
		pos = t.follow.position + t.follow_offset + rec.f_vel * (tf * 0.7)
		pad += 6.0 + rec.f_vel.length() * tf * 0.3
	if t.track_mode != 0 and t.t < t.track_until:
		# still re-aiming at the hero: it will lock onto wherever this candidate is by then
		var t_lock := minf(t.track_until - t.t, tf)
		var pl := _traj_at(t_lock)
		if t.owner != null and is_instance_valid(t.owner) and t.owner is Enemy:
			# a shooter that leads its target (Enemy.aim_lead): the line is thrown ahead of this walk
			var lead: float = (t.owner as Enemy).aim_lead()
			if lead > 0.0:
				pl += (_traj_at(t_lock + TRAJ_DT) - pl) * (lead / TRAJ_DT)
		if t.track_mode == 1:
			pos = pl
		else:
			var av := pl - pos
			if av.length() > 1.0:
				dir = av.normalized()
	var r := t.r * rec.size_k
	var wd := t.width * rec.size_k
	var hit := false
	var depth := 0.0
	if not _inv_at(tf):
		depth = _depth(t.shape, _traj_at(tf), pos, dir, r, t.half, t.length, wd, pad, t.hole)
		hit = depth > 0.0
	if not hit and t.on_fire.is_valid():
		# a custom attack may live on after its warning: a charge down the lane, a shot down the line
		if t.shape == Telegraph.Shape.STRIP:
			hit = _lane_hit(rec, pos, dir, tf)
		else:
			for j in 2:
				var ts := tf + (0.06 if j == 0 else 0.12)
				if not _inv_at(ts):
					depth = _depth(t.shape, _traj_at(ts), pos, dir, r, t.half, t.length, wd, pad, t.hole)
					if depth > 0.0:
						hit = true
						break
	var cost := 0.0
	if hit:
		cost = t.amount if t.amount > 0.0 else 8.0
		_e_first = minf(_e_first, tf)
		_e_depth += depth
	if rec.ok and t.shape == Telegraph.Shape.CIRCLE:
		# known: this slam throws a shockwave when it lands
		var key := _lore_key(rec.src, t.r)
		if _ring_lore.has(key):
			var lore: Dictionary = _ring_lore[key]
			cost += _ring_scan(pos, float(lore.r0), float(lore.speed), float(lore.r_max), maxf(t.amount, 1.0) * float(lore.share), tf, true)
	return cost


## A strip whose attack travels down it once it fires (`tf` seconds from now; negative = it already
## did): a body or a shot moving at LANE_SLOW .. LANE_FAST px/s. Is the candidate in its way?
func _lane_hit(rec: Threat, pos: Vector2, dir: Vector2, tf: float) -> bool:
	var t := rec.tele
	var half := t.width * rec.size_k * 0.5 + BODY + MARGIN + _m_pad
	for k in range(maxi(0, int(ceil(tf / TRAJ_DT))), TRAJ_N + 1):
		var ts := k * TRAJ_DT
		var tau := ts - tf                       # seconds since the launch
		var s0 := LANE_SLOW * tau - 70.0
		if s0 > t.length:
			break
		var rel := _traj[k] - pos
		var along := rel.dot(dir)
		if along < s0 or along > minf(LANE_FAST * tau + 70.0, t.length + half):
			continue
		if absf(rel.cross(dir)) > half or _inv_at(ts):
			continue
		_e_first = minf(_e_first, ts)
		_e_depth += half - absf(rel.cross(dir))
		return true
	return false


## The red puddles that lie there (World.pools): what standing or wading in them would cost on this walk. They are in plain
## sight from the moment they are there, so there is no reaction time on top.
func _cost_pools() -> float:
	var cost := 0.0
	for pool: Dictionary in G.world.pools:
		var c: Vector2 = pool.pos
		var rr := float(pool.r) + BODY + _m_pad
		var n := 0
		var last := mini(TRAJ_N, int((float(pool.until) - G.t) / TRAJ_DT))
		for k in range(0, last + 1):
			if _traj[k].distance_squared_to(c) <= rr * rr and not _inv_at(k * TRAJ_DT):
				if n == 0:
					_e_first = minf(_e_first, k * TRAJ_DT)
				n += 1
		if n > 0:
			_e_depth += rr - _traj[last if last >= 0 else 0].distance_to(c)
			cost += float(pool.amount) * minf(float(n) * TRAJ_DT / World.POOL_BITE, 2.0)
	return cost


## Bodies that hurt by touch (Enemy.thorn_r): each goes on as it goes now. Nobody needs a warning to see a glowing drum.
const THORN_LOOK := 0.9

func _thorns_about(w: World, p: Player) -> bool:
	for e in w.enemies:
		if e.thorny() and not e.dead and e.position.distance_to(p.position) < e.thorn_r + 300.0:
			return true
	return false


func _cost_thorns() -> float:
	var cost := 0.0
	for e in G.world.enemies:
		if not e.thorny() or e.dead:
			continue
		var c := e.thorn_spot()
		var rr := e.thorn_r + Cfg.PLAYER_RADIUS * 0.5 + 5.0 + _m_pad
		for k in range(0, int(THORN_LOOK / TRAJ_DT) + 1):
			var ts := k * TRAJ_DT
			var far := _traj[k].distance_to(c + e.thorn_v * ts)
			if far <= rr and not _inv_at(ts):
				_e_first = minf(_e_first, ts)
				_e_depth += rr - far
				cost += e.thorn_dmg if e.thorn_dmg > 0.0 else e.dmg
				break
	return cost


## The first wall or web on a straight walk: after how many seconds he is at it, and how long it holds him up.
func _held_up(v: Vector2) -> Vector2:
	var out := Vector2(INF, 0.0)
	for s in G.world.snags:
		if s.kind == Snag.WET or not s.up():
			continue
		var t := s.meets(_m_p0, v)
		if t < out.x:
			out = Vector2(t, maxf(0.0, s.hold - s.leant) if s.kind == Snag.WALL else Snag.WEB_COST)
	return out


func _cost_ring(rec: Threat) -> float:
	var ring := rec.ring
	var sp := float(ring.speed)
	return _ring_scan(ring.pos, float(ring.r) - sp * rec.t_err, sp, float(ring.r_max), float(ring.amount), 0.0, rec.ok)


## A ring growing from `c` (radius r0 at time t0, `sp` px/s) hurts once, when its edge reaches the
## hero — unless they are invulnerable at that instant.
func _ring_scan(c: Vector2, r0: float, sp: float, rmax: float, amount: float, t0: float, _knows: bool) -> float:
	var k0 := maxi(0, int(ceil(t0 / TRAJ_DT)))
	var rr := r0
	for k in range(k0, TRAJ_N + 1):
		var ts := k * TRAJ_DT
		rr = r0 + sp * (ts - t0)
		if rr > rmax + 30.0:
			return 0.0                      # (the ring dies at r_max; a little slack so outrunning it is never a coin flip)
		if _traj[k].distance_to(c) <= rr + BODY + 12.0:
			if _inv_at(ts):
				return 0.0
			_e_first = minf(_e_first, ts)
			return amount
	# Not there yet when the prediction ends. It still arrives unless the hero gets out of its range:
	# running away only postpones a ring (it is faster than the hero).
	var de := _traj[TRAJ_N].distance_to(c)
	var vr := (de - _traj[TRAJ_N - 1].distance_to(c)) / TRAJ_DT
	if sp <= vr + 1.0:
		return 0.0
	var tc := maxf(0.0, de - rr) / (sp - vr)
	if de + vr * tc > rmax + 30.0:
		return 0.0
	_e_first = minf(_e_first, HORIZON + tc)
	return amount


func _cost_proj(rec: Threat) -> float:
	var pr := rec.proj
	if not is_instance_valid(pr) or pr.dead:
		return 0.0
	var u := pr.vel
	var sp := u.length()
	if sp < 1.0:
		return 0.0
	var q0 := pr.position
	var rad := (pr.radius + Cfg.PLAYER_RADIUS) * maxf(rec.size_k, 0.8) + 6.0 + _m_pad
	var n := mini(TRAJ_N, int((pr.max_range - pr.travelled) / sp / TRAJ_DT) + 1)
	var prev := _traj[0] - q0
	for k in range(1, n + 1):
		var ts := k * TRAJ_DT
		var rel := _traj[k] - (q0 + u * ts)
		if Mx.seg_dist(Vector2.ZERO, prev, rel) <= rad and not _inv_at(ts - TRAJ_DT * 0.5):
			_e_first = minf(_e_first, ts - TRAJ_DT)
			return pr.amount if pr.amount > 0.0 else 6.0
		prev = rel
	return 0.0


# --- output: the only place that touches the Pad ------------------------------------------------------------------------

## The ONLY place that touches the Pad. One thumb: stick OR button, never both.
func _act(_p: Player) -> void:
	var now := G.rt
	var stick := _out_dir
	if _th == TH_STICK:
		var want: StringName = &""
		if _out_skill:
			want = &"skill"
		elif _out_sub:
			want = &"sub"
		if want != &"":
			_th = TH_GO
			_th_btn = want
			_th_at = now + (0.0 if _two_thumbs else _thumb_travel)
	if _th == TH_GO and now >= _th_at:
		Pad.press(_th_btn)
		_th = TH_BTN
		_th_at = now + TAP_HOLD
		_out_skill = false
		_out_sub = false
		_cast_lock = G.t + 0.45
	elif _th == TH_BTN and now >= _th_at:
		Pad.release(_th_btn)
		_th = TH_BACK
		_th_at = now + (0.0 if _two_thumbs else _thumb_travel)
	elif _th == TH_BACK and now >= _th_at:
		_th = TH_STICK
	if _th != TH_STICK:
		# the thumb is off the stick (two thumbs: the other one keeps steering)
		if not _two_thumbs:
			stick = Vector2.ZERO
	stick = stick.limit_length(1.0)
	_pushed = stick.normalized() if stick.length() >= Pad.MEMO_MIN else Vector2.ZERO
	Pad.bot_stick = stick
	Pad.stick = stick


# --- the card screens --------------------------------------------------------------------------------------------------

## A card screen is open (--botui): the bot chooses just before the Director's own --autopick would
## choose at random. The job round and the awakening stay the Director's (--job decides the job).
func _card_screen(w: World, p: Player) -> void:
	var d := w.director
	if d.phase != Director.Phase.AUGMENT or d._round == Cfg.Round.AWAKEN or d._round == Cfg.Round.JOB:
		return
	if d._auto_at < 0.0 or G.rt < d._auto_at - 0.1 or d._hand.is_empty():
		return
	var card := {} if d.stage == _nopick else _pick_card(d._hand, p)
	if card.is_empty() and d.stage != _nopick:
		return
	d._auto_at = -1.0
	if G.ui != null and G.ui.has_method("close_screen"):
		G.ui.call("close_screen")
	d._on_pick(card)


## The model of a person choosing one card of a hand. Nobody picks blind: a rarer card looks better, a
## card marked as fitting the build looks better, a new tool (a legacy) beats a filler stat card, and a
## hero who is hurt looks at the defensive cards. How strictly that is followed grows with the skill:
## a careless player (0.35) is close to random, an expert (0.95) nearly always takes the best-looking
## card. The roll uses its own seeded generator, so a `--seed` run repeats.
func _pick_card(hand: Array, p: Player) -> Dictionary:
	var hurt := 1.0 - clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0)
	var sharp := lerpf(0.25, 1.7, clampf((skill_lv - 0.2) / 0.75, 0.0, 1.0))
	var weights: Array[float] = []
	var total := 0.0
	for c: Dictionary in hand:
		var wt := 0.0
		if not c.get("locked", false):
			wt = 1.0
			var kind := String(c.get("kind", ""))
			var group := String(c.get("group", ""))
			if kind == "legacy":
				wt = 3.0
			elif kind == "stat":
				wt = [1.0, 1.7, 3.0][clampi(int(c.get("tier", 0)), 0, 2)]
			if bool(c.get("fit", false)):
				wt *= 1.5
			if group == "방":
				wt *= 0.55 + 1.9 * hurt
			elif group == "유":
				wt *= 0.75
			wt = pow(wt, sharp)
		weights.append(wt)
		total += wt
	if total <= 0.0:
		return {}
	var roll := _pick_rng.randf() * total
	for i in hand.size():
		roll -= weights[i]
		if roll <= 0.0 and weights[i] > 0.0:
			return hand[i]
	for i2 in range(hand.size() - 1, -1, -1):
		if weights[i2] > 0.0:
			return hand[i2]
	return {}


# --- the end ---------------------------------------------------------------------------------------------------------------

func _on_over(res: Dictionary) -> void:
	finish("dead", res)


func finish(why: String, _res: Dictionary = {}) -> void:
	if _done:
		return
	_done = true
	var w := G.world
	var p := w.player
	var names: Array = []
	for c: Dictionary in w.director.picks:
		names.append("%d:%s" % [int(c.get("stage", 0)), c.get("name", "?")])
	var by_stage := _dmg_by_stage.duplicate()
	if _last_stage > 0 and (why != "stop-stage" or _stage_dmg > 0.0):
		by_stage.append([_last_stage, snappedf(_stage_dmg, 0.1)])
	var by_kind := {}
	for k: StringName in _by_kind:
		by_kind[String(k)] = snappedf(float(_by_kind[k]), 0.1)
	var out := {
		"end": why, "stage": w.director.stage, "time": snappedf(w.director.run_time, 0.1), "kills": p.kills,
		"best_combo": p.best_combo, "hp": snappedf(p.hp, 0.1), "max_hp": snappedf(p.max_hp, 0.1), "dmg_taken": snappedf(_dmg_taken, 1.0),
		"job": p.job.id if p.job != null else &"", "awakened": p.awakened, "picks": names, "stage_times": _stage_times,
		"frames": G.frame, "seed": G.seed_base, "missing_sfx": Sfx.missing_ids(),
		"skill": snappedf(skill_lv, 0.01), "dodges": _dodges, "hp_min": snappedf(_hp_min if _hp_min < INF else p.hp, 0.1),
		"hp_min_pct": snappedf(_hp_min_pct, 0.001), "hits": _hits, "iframe_dodges": _iframe_dodges,
		"dmg_by_stage": by_stage, "dmg_by_kind": by_kind, "dmg_by_stage_kind": _dmg_stage_kind,
		"threats": {"seen": _n_seen, "reacted": _n_reacted, "blind": _n_blind},
		"hp_by_stage": _hp_by_stage, "killer": String(last_hurt_kind) if p.dead else "", "healed": snappedf(_healed, 0.1),
		"tune": [Tune.hp, Tune.dmg, Tune.tempo, Tune.speed, Tune.slots], "picker": "human" if _picker_human else "random",
		"refills": _refills,
	}
	print("BOT ", JSON.stringify(out))
	if not G.args.has("shots") and why != "quit":
		get_tree().quit()


# ======== LOOK ========
# Nothing here is gameplay: `--bot-debug` draws what the bot believes so screenshots can be checked
# against the real warnings. (The bot spawns no effects, so there are no _fx_* helpers.)

func draw_debug(ci: CanvasItem) -> void:
	var w := G.world
	if w == null:
		return
	var p := w.player
	var pp := p.position
	# threats the bot is acting on (ring = aware), with its perceived size
	for rec in _aware:
		if rec.kind == T_TELE:
			var t := rec.tele
			if t.shape == Telegraph.Shape.STRIP:
				var nrm := t.dir.orthogonal() * (t.width * rec.size_k * 0.5 + BODY + MARGIN)
				Ink.stroke(ci, t.pos + nrm, t.tip() + nrm, 2.0, Pal.SHIELD)
				Ink.stroke(ci, t.pos - nrm, t.tip() - nrm, 2.0, Pal.SHIELD)
			else:
				Ink.ring(ci, t.pos, t.r * rec.size_k + BODY + MARGIN, 2.0, Pal.SHIELD)
		elif rec.kind == T_RING:
			Ink.ring(ci, rec.ring.pos, float(rec.ring.r) + BODY + 4.0, 2.0, Pal.SHIELD)
		elif is_instance_valid(rec.proj):
			Ink.ring(ci, rec.proj.position, rec.proj.radius + Cfg.PLAYER_RADIUS + 6.0, 2.0, Pal.SHIELD)
	# the plan: stick (green), target (elite colour)
	if _out_dir.length() > 0.05:
		Ink.stroke(ci, pp, pp + _out_dir * 70.0, 4.0, Pal.HEAL)
	if _target_ok():
		Ink.ring(ci, _target.position, _target.radius + 8.0, 2.0, Pal.ELITE)
	var label := "skill %.2f  %s  aware %d" % [skill_lv, "MASH" if _mash else "calm", _aware.size()]
	ci.draw_string(G.font_bold, pp + Vector2(-70.0, 34.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.DARK)
