class_name Director
extends RefCounted
## Run flow: stages, their DESIGNED FORMATIONS, boss slots, augment rounds, clear / death beats.
##
## Stage N: [augment round if Deck.round_kind(N)] → the formation stands in the top half (stage banner)
##          → it comes alive row by row → later waves of the same design walk / drop in → clear → N+1.
## The job is chosen BEFORE the run, on the home screen (Chars.chosen): stage 1 opens on a hero who has it already, its round of
## cards (Cfg.Round.JOB) is never on the table (_take_job).
## Every stage is the same one-screen court. What stands where is src/stages/formations.gd — the same
## every run of a land (src/game/land.gd). Every fifth stage (Cfg.BOSS_EVERY) is a boss slot: the real boss
## when its script exists (EnemyDB.boss_for), until then the leader the land's book gives for that stage.
## Stage 50 (Land.STAGES) is the last one: clearing it wins the run and finishes the land.
##
## HOW A ROUND STARTS AND ENDS (the picture and its clock are src/game/round_show.gd; the flow is here):
##   THE FACE-OFF   the round opens with wave 1 standing at its posts in the top half and the hero on
##                  his mark below, and it HOLDS while the start beat plays (≤ ~1.2 s, a touch skips it):
##                  the hero's input is locked and he cannot be hurt, the standing enemies cannot be
##                  hit, and neither their release clocks, nor the wave clock, nor the hero's cooldowns,
##                  nor the run's and the stage's time run (_tick_hold). The posts still pop in and
##                  everybody breathes: the world's clock is not stopped. On "go" the thumb has the game.
##   THE CLEAR      the round's last kill gets the heaviest hit beat of the kit (_finisher), the clear
##                  mark shows (the round's time and best combo), the hero leaps home, and the next
##                  round — or its augment cards — opens ≈ 0.9 world seconds after the kill. A touch
##                  cuts it short.
##   DEATH          the field turns flat grey under the fallen hero and the picture holds (slow motion
##                  until the result screen, which follows as before).
## `--noshow` leaves all of it out (no hold, no type): the stage simply opens.
##
## The one thing the Director does to the hero is the LEAP HOME: a hero who ended the stage above
## his mark flips back to it during the clear beat (crouch → tucked back-flip → three-point landing,
## ≤ 0.5 s, invulnerable), so the kill gets its moment, he lands, and THEN the next formation (or the
## augment cards) appears: every stage opens as the picture it was designed as (formation above, hero
## below) and nothing ever pops in on top of him. A hero at his mark's height (or below it) is never
## touched. `--noregroup` turns it off.
##
## UI contract (all optional — without a UI, or in bot mode, picks are automatic):
##   G.ui.open_augment(info: Dictionary, on_pick: Callable)   info: stage, round, title, sub, cards,
##        rerolls_left, can_reroll, on_reroll: Callable() -> Array (the new hand, [] if impossible)
##        → call on_pick.call(card) once.
##   G.ui.open_awaken(job: Job, on_done: Callable)             hold-to-awaken panel → on_done.call()
##   G.ui.banner(kind: StringName, data: Dictionary)
##        &"wave"      {wave, waves}                 wave `wave` of `waves` arrives
##        &"frenzy", &"late"   {}             the two warnings of the round's clock
##        &"over"      {}                         the round is won: neither of them holds any more
##        &"land"      {name, hint, open}         what the next land still asks for, or that it is open
##        (&"stage", &"boss", &"new_enemy" and &"clear" are no longer sent: RoundShow stages those.
##         boss_ref / champ_ref is still the body to hang a boss bar on.)
##   G.ui.toast(text) / G.ui.open_result(stats: Dictionary) / G.ui.on_run_start()
##
## LAND (src/game/land.gd): the rerolls of a run and the moment a stage turns frantic come from there; enemy
## numbers are scaled where they are made (EnemyDB, World, Enemy).
##
## SAVE / RESUME (Save.run, see src/game/save.gd): the run is checkpointed whenever a round opens — its
## cards on the table (_open_round), its pick made (_on_pick), or a round without cards about to stand
## (_begin_stage) — and the fight in progress is stored with it when the run is left and every AUTOSAVE
## seconds (save_on_leave, FightSave). resume_run() rebuilds the hero by taking the saved picks again, in
## order, and goes on where the run was left: in the middle of the fight, or at the same hand of cards.
## The run's save is deleted when the hero falls. There are several places for runs (Save.slot): a run keeps to the one it began in.
##
## WHAT A RUN EARNS: every stage won pays coins at once (_note_progress; Quests has the amounts) and counts for the quests. `coins`
## is this run's sum, for the result page.
##
## REVIVE (once a run): a hero whose health is gone may be stood up again where he fell, for a rewarded ad (Ads). The death beat
## holds, the page asks (Ui.open_revive), and he goes on with REVIVE_HP of his health and REVIVE_SAFE seconds nobody can hurt him
## (_revive). Not when the round's TIME is up: that is the rule that ends a run which only keeps away. While the ad plays, the run is
## on the disk as already revived: a phone that clears the game out of memory for the ad costs nobody a run.
##
## THE END OF A RUN is on the disk in the moment he falls or wins the last stage (_end_run), with what it came to (Save.result_due): the
## app may be closed before the result page is up, and the quests and the ranking get it all the same, at the next start (hand_in).
##
## Test hooks (user args): --stage=N (earlier rounds are auto-picked), --only=kind,kind[,elite],
## --grant=..., --autopick=SEC, --stop-stage=N (bot), --noregroup, --noshow, --nowin (no win gestures).

enum Phase { IDLE, AUGMENT, INTRO, FIGHT, CLEAR, DEAD }

# (the moment a stage that drags on turns frantic is Land.FRENZY_AT)
const INTRO_TIME := 0.45             # banner → the stage clock starts (the hero is free the whole time)
const CLEAR_TIME := 0.9              # last kill → the next stage begins (world seconds)
const BOSS_CLEAR_TIME := 1.5
const AUTOSAVE := 3.0                # seconds of a fight between two stores of it (Save.run "fight"): what an app that is killed loses at most
const WAVE_MIN_GAP := 1.2            # never two waves closer together than this (unless the table chains them)
const MIDLINE_Y := -10.0             # "the hero crossed the midline"
const HOME_BEFORE := 0.55            # the hero leaps home this long before a clear beat ends
const REGROUP_Y := 70.0              # (the old rule: only a hero above this line leapt home — see HOME_SLACK)
const HOME_SLACK := 40.0             # "on his mark": no more than this far above it. Higher up, he leaps home
const BAND_FEET := 22.0              # the start beat's band begins this far under wave 1's lowest post ...
const BAND_HEAD := 140.0             # ... and ends this far above the hero's feet (his hat, a raised weapon)
const PICK_WORD := 26                # size of the name of the card he took
const PICK_LEAD := 0.3               # after an augment pick the start beat waits for the pick's own flash
const CLEAR_MARK := 0.95             # real seconds the clear mark's beat may last (it is gone before the next round opens)
const SKIP_TAIL := 0.14              # a skipped clear beat still lasts this long (the mark's way out)
const RESULT_AT := 1.8               # death → the result screen (real seconds)
const REVIVE_AT := 1.2               # ... or, before it, the question whether he shall stand up again
const REVIVE_HP := 0.5               # with this share of his health
const REVIVE_SAFE := 3.0             # ... and nobody can hurt him for so long (seconds)
const REVIVE_STUN := 1.2             # whoever stands around him reels back for a moment
const REVIVE_TIME := 30.0            # the round's clock leaves him at least this long
## THE ROUND'S TIME LIMIT (the player's own rule: without one, a hero who only keeps out of the way wins in the end). The world clock
## of the fight alone runs down (stage_time: not the face-off, not the cards, not a pause; a run taken up again goes on where it was).
## Somebody still standing when it is over, and the run is over, whatever health is left.
const ROUND_LIMIT := 120.0
const LIMIT_NOTE := 30.0             # with this much left the rule is said once, in the line under the clock
const LAST_WAVE_BY := 85.0           # ... and by then the last wave of the slowest fight has walked in (see wave_wait)
const LIMIT_TICKS := 10              # ... and the last seconds are heard
const LIMIT_SKILL := 1.5             # a skill already under way at the end is still carried through, this long at most
const DEAD_SLOW := 0.15              # the world's speed while the death beat holds (the death blow's own slow motion)
const REGROUP_X := 200.0             # ... keeping his column, within ± this
const LEAP_CROUCH := 0.07            # the leap home: anticipation ...
const LEAP_LAND := 0.07              # ... and the landing crouch he holds (seconds)
const LEAP_FLY_MIN := 0.2            # flight time of a short hop ...
const LEAP_FLY_MAX := 0.34           # ... and of a leap across the whole court
const LEAP_SPEED := 1500.0           # px/s between those
const LEAP_FLIP_FROM := 150.0        # a leap at least this long is a back-flip, a shorter one a tucked hop
const WIN_ROOM := 0.3                # s the clear beat is longer for a hero who must leap home (a touch still skips it)
const WIN_STILL := 40.0              # the win gesture (Job.win_clip) waits until he is slower than this (px/s)
const WIN_FAST := 0.5                # ... may be played this much shorter than it was drawn, never more
const WIN_STAND := 0.1               # ... and is left out when its pose could not stand this long before he leaps
const WIN_BEFORE_NEXT := 0.03        # it is over this long before the next round begins
const LEAP_REST := 0.07              # a leap put off for the gesture still lands this long before that
const WIN_LINGER := 0.75             # on a real boss's longer beat its clock runs this much slower while the pose stands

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
var is_boss_stage: bool = false       # a boss SLOT (every fifth), fought as a real boss or as an elite formation
var boss_ref: Enemy = null            # the real boss (a boss script exists), else null
var champ_ref: Enemy = null           # the champion of a boss-slot elite formation, else null (check is_instance_valid)
var stage_time: float = 0.0
var timed_out: bool = false           # this run ended because a round's time was up
var run_time: float = 0.0             # seconds of actual play (world clock)
var rerolls_left: int = Cfg.REROLLS_PER_RUN
var picks: Array[Dictionary] = []     # every card chosen this run, in order
var deck: Deck
var rng := RandomNumberGenerator.new()
var start_stage: int = 1
var from_stage: int = 1               # the stage this run fights first (Land.SKIP: the rounds before it only deal cards)
var began: Dictionary = {}            # how far the land was when this run began: see _land_now (for the result page)
var won: bool = false                 # the land's last stage is won: the run ends with its page
var coins: int = 0                    # what this run has earned so far
var revived: bool = false             # he has been stood up again once: there is no second time
var rid: String = ""                  # the run's own name (the ranking and the cloud tell runs apart by it)
var hurt_n: int = 0                   # blows he took in this stage (quests)
var _offer: bool = false              # the revive page is still to come, or up
var _fallen: Dictionary = {}          # the run as it was stored last, kept while he lies there
var _kills_then: int = 0              # p.kills when the stage began
var start_job: StringName = &""
var form: Dictionary = {}             # the resolved formation being fought (Formations.stage)
var round_show: RoundShow = null      # the staging layer (null with --noshow): start / clear / death beats

var _real_boss: bool = false          # this boss slot has a boss script
var _squad: int = 0                   # formation wave id counter (Enemy.squad)
var _wave_at: float = 0.0
var _phase_t: float = 0.0
var _midline_armed: bool = false
var _home_at: float = -1.0            # >= 0: the phase time at which the hero leaps home
var _leaping: bool = false            # the leap home is running
var _ghost_t: float = 0.0
var _hand: Array = []
var _round: int = Cfg.Round.NONE
var _auto_at: float = -1.0
var _dead_t: float = 0.0
var _hold: bool = false               # the face-off holds: nobody moves, no clock runs (see _tick_hold)
var _show_info: Dictionary = {}       # the start beat waits for the hero to land from his leap home
var _after_pick: bool = false         # this stage opens straight out of an augment pick
var _clear_at: float = CLEAR_TIME     # the phase time at which the clear beat ends
var _round_combo: int = 0             # the best combo of this round
var _fin_stage: int = -1              # the stage whose last kill already got its finisher
var _met: Dictionary = {}             # enemy kinds this run has already introduced
var _kill_at: Vector2 = Vector2.ZERO  # where the round's last enemy fell
var _won: bool = false                # this clear beat's win gesture has been played (or there is none)
var _win_spare: float = 0.0           # seconds its pose may stand longer ...
var _win_stands: Vector2 = Vector2.ZERO  # ... between these fractions of it
var _lock_landing: bool = false       # the hero who leapt home stays on his mark until the next round opens
var _resume: Dictionary = {}          # resume_run(): {"hand": Array[String], "picked": bool} for the round being reopened
var _save_t: float = 0.0              # stage_time at which the fight is stored next (AUTOSAVE)
var _picked: bool = false             # this round's pick is made (what a checkpoint records)


## `from`: 1, or Land.SKIP in a land that was finished before — then the card screens of the stages before it
## come one after the other and the first fight is that stage's.
func start_run(from: int = 1) -> void:
	if Save.has_run():
		Acct.end_run(String(Save.run.get("rid", "")))
	Save.clear_run()                  # a new run takes the place (Save.slot) of what was there
	G.new_seed()                      # every run deals its own cards, also the second one of a session
	_reset()
	from_stage = clampi(from, 1, Land.STAGES)
	began = _land_now()
	rid = Acct.new_id()
	if G.ui != null and G.ui.has_method("on_run_start"):
		G.ui.on_run_start()
	if start_stage > 1 or G.args.has("grant"):
		_fast_forward(start_stage, start_job)
	else:
		_begin_stage(1)
	Net.run_started(rid, Land.cur, from_stage, world.player.job.id if world.player.job != null else &"")


# --- save / resume ---------------------------------------------------------------------------------------

## Pick the saved run up where it was left: in the middle of the fight when it was left there
## (FightSave), else at the start of its round. A card the game no longer has is left out of the build
## (an update must not cost anybody a run). False (and nothing changed) when there is no run, or not even
## its job can be rebuilt: the caller must SAY so, never start over in silence.
func resume_run() -> bool:
	var d := Save.run
	if d.is_empty():
		return false
	var ids: Array = d.get("picks", [])
	var at: Array = d.get("pick_stage", [])
	var to_stage := int(d.get("stage", 0))
	if to_stage < 1 or ids.is_empty() or ids.size() != at.size():
		return false
	Land.set_cur(int(d.get("land", 1)))
	G.seed_base = int(d.get("seed", G.seed_base))
	_reset()
	G.t = maxf(0.0, float(d.get("now", 0.0)))     # the world's clock goes on where it was
	var p := world.player
	for i in ids.size():
		var cid := String(ids[i])
		if cid == "awaken" or cid.begins_with("awaken:"):
			if p.job == null or p.awakened:
				continue
			_set_form(p, cid.get_slice(":", 1) if cid.contains(":") else "")
			p.job.awaken(p)
			p.awakened = true
			p.refresh_stats()
			picks.append(_awaken_pick(p, int(at[i])))
			continue
		var card := deck.debug_card(cid, p)
		if card.is_empty():
			push_warning("resume: unknown card '%s' left out" % cid)
			continue
		_apply_card(card, int(at[i]))
	if p.job == null or p.job.id == &"novice":
		_reset()
		return false                  # a run is only saved once it has a job
	# the deck goes on from a point of its own (not the sequence a fresh run starts with)
	deck.rng.seed = G.seed_base + 4242 + to_stage * 7919
	rerolls_left = clampi(int(d.get("rerolls", 0)), 0, Cfg.REROLLS_PER_RUN)
	from_stage = clampi(int(d.get("from", 1)), 1, Land.STAGES)
	var then: Variant = d.get("began")
	began = then if then is Dictionary else _land_now()
	revived = bool(d.get("revived", false))
	rid = String(d.get("rid", ""))
	if rid == "":
		rid = Acct.new_id()           # (a run from before 0.14: it keeps this name from here on, or a stage could pay it twice)
		Save.patch_run({"rid": rid})
	coins = maxi(maxi(0, int(d.get("coins", 0))), int(Acct.run_paid(rid)[1]))      # (cut off right after a win: paid, but not yet written here)
	run_time = maxf(0.0, float(d.get("time", 0.0)))
	Tally.unpack(d.get("tally", {}))
	p.kills = maxi(0, int(d.get("kills", 0)))
	p.best_combo = maxi(0, int(d.get("combo", 0)))
	FightSave.begin(G.t)              # (no foe is on the floor yet: nothing kept may stand for one)
	FightSave.unpack_hero(p, d.get("hero", {}))
	_give_back(d)
	_resume = d.duplicate()
	if G.args.has("savetest"):
		print("SAVETEST resume stage=%d picked=%s %s" % [to_stage, str(_resume.picked), _digest()])
	if G.ui != null and G.ui.has_method("on_run_start"):
		G.ui.on_run_start()
	phase = Phase.INTRO               # a run is on again: _begin_stage may store its checkpoint (can_save)
	_begin_stage(to_stage)
	return true


## The rest of what he had when the run was left: health, what is used up, what his job and his cards remember, and the dice.
func _give_back(d: Dictionary) -> void:
	var p := world.player
	_set_spent(d.get("spent", []))
	if (d.get("keep", {}) as Dictionary).has("growth"):
		Growth.attach(p)              # (a card dealt may have woken it, though none taken has)
	p.unpack_keeps(d.get("keep", {}))
	# (never more than he had: no lower bound that could give him health for leaving)
	p.hp = clampf(float(d.get("hp", 1.0)), 0.0001, 1.0) * p.max_hp
	var dice: Array = d.get("rng", [])
	if dice.size() == 3:
		G.rng.state = int(dice[0])
		rng.state = int(dice[1])
		deck.rng.state = int(dice[2])


## The three streams of chance a run draws from: a run taken up again deals the very cards it would have dealt.
func _dice() -> Array:
	return [G.rng.state, rng.state, deck.rng.state]


## Test aid (--savetest): the hero in one line, to compare what was saved with what came back.
func _digest() -> String:
	var p := world.player
	var d := StatSheet.snapshot(p)
	var parts := PackedStringArray()
	for k in StatSheet.KEYS:
		parts.append("%s=%s" % [k, d[k]])
	return "land=%d job=%s awake=%s picks=%d rerolls=%d kills=%d | %s" % [Land.cur, p.job.id, str(p.awakened), picks.size(), rerolls_left, p.kills, " ".join(parts)]


## Is there anything of this run worth keeping? (From the job choice on.)
func can_save() -> bool:
	var p := world.player
	return phase != Phase.IDLE and phase != Phase.DEAD and not won and not p.dead and p.job != null and p.job.id != &"novice" and not picks.is_empty()


func _pick_ids() -> Array:
	var ids: Array = []
	var at: Array = []
	for rec: Dictionary in picks:
		var cid := String(rec.get("id", ""))
		if String(rec.get("kind", "")) == "awaken" and not cid.begins_with("awaken:"):
			cid = "awaken"
		if cid == "":
			continue
		ids.append(cid)
		at.append(int(rec.get("stage", 1)))
	return [ids, at]


## Store the run as it stands at the start of round `at_stage` (`picked`: that round's card is taken). `rest`: the seconds of the
## clear beat still to come when it is left there: his waits would have run on through them.
func _checkpoint(at_stage: int, picked: bool, hand: Array = [], rest: float = 0.0) -> void:
	if not can_save():
		return
	var p := world.player
	FightSave.begin(G.t + rest)
	var both := _pick_ids()
	var hand_ids: Array = []
	for c: Dictionary in hand:
		hand_ids.append(String(c.get("id", "")))
	Save.store_run({
		"land": Land.cur, "from": from_stage, "began": began, "seed": G.seed_base, "stage": at_stage, "picks": both[0], "pick_stage": both[1],
		"hand": hand_ids, "picked": picked, "rerolls": rerolls_left,
		"hp": clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0), "time": run_time, "kills": p.kills, "combo": p.best_combo,
		"job": String(p.job.id), "fight": {}, "spent": _spent(), "keep": p.pack_keeps(),
		"tally": Tally.pack(),
		"hero": FightSave.pack_hero(p), "now": FightSave.now, "rng": _dice(),
		"coins": coins, "revived": revived, "rid": rid,
	})
	if G.args.has("savetest"):
		print("SAVETEST checkpoint stage=%d picked=%s %s" % [at_stage, str(picked), _digest()])


## One-time things of the build that are used up (불사). A rebuilt hero would have them back.
func _spent() -> Array:
	var once: Variant = world.player.vars.get(&"undying_once")
	return ["undying"] if once != null and not once.armed else []


func _set_spent(ids: Variant) -> void:
	var once: Variant = world.player.vars.get(&"undying_once")
	if once != null and ids is Array and "undying" in (ids as Array):
		once.armed = false
		world.player.set_buff(&"prism_undying", Prisms.glyph_of(&"undying"), Prisms.HOLD, 0)


## The run is being left (저장하고 나가기, the app going to the background). In the middle of a fight the
## fight itself is kept (FightSave) and the run goes on from there. Where there is none to keep (the
## face-off, cards on the table) the round opens again from its start, and the hero comes back with the
## LOWER of the HP he had when it opened and now, so leaving can win nothing back.
## `aside`: the fight goes on, so the file is written beside it (Save.store_run).
func save_on_leave(aside: bool = false) -> void:
	if not can_save():
		return
	var p := world.player
	if phase == Phase.CLEAR:
		_checkpoint(stage + 1, false, [], maxf(0.0, _clear_at - _phase_t))     # the round is won: come back at the next one
		return
	if not Save.has_run() or int(Save.run.get("stage", 0)) != stage or bool(Save.run.get("picked", false)) != _picked:
		_checkpoint(stage, _picked)
	var fight := FightSave.pack(self)
	var hp_now := clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0)
	var now := {
		"hp": minf(float(Save.run.get("hp", 1.0)), hp_now) if fight.is_empty() else hp_now, "fight": fight, "spent": _spent(),
		"time": run_time, "kills": p.kills, "combo": p.best_combo,
		"tally": Tally.pack(), "coins": coins, "revived": revived, "hurt": hurt_n, "kills_then": _kills_then,
	}
	if not fight.is_empty():             # (at the face-off the round's start has given its things already: it gives them again)
		now.merge({"keep": p.pack_keeps(), "now": G.t, "rng": _dice()})
	Save.patch_run(now, aside)           # (all in one: every store writes the file)
	if G.args.has("savetest"):
		print("SAVETEST leave stage=%d foes=%d %s" % [stage, (fight.get("foes", []) as Array).size(), _digest()])


## Back to the title: an empty arena with the character he has chosen idling.
func to_title() -> void:
	_reset()
	world.player.set_job(JobDB.create(Chars.chosen()))
	phase = Phase.IDLE
	world.set_stage(0)
	world.player.input_locked = true


func _reset() -> void:
	world.player.cancel_action()      # let a running action clean up while its state still exists
	if round_show == null and not G.args.has("noshow") and world.is_inside_tree():
		round_show = RoundShow.new()
		round_show.world = world
		world.add_child(round_show)
	if round_show != null:
		round_show.reset()
	_hold = false
	_show_info = {}
	_after_pick = false
	_lock_landing = false
	_clear_at = CLEAR_TIME
	_round_combo = 0
	_fin_stage = -1
	_met.clear()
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
	Tally.clear()
	timed_out = false
	picks.clear()
	rerolls_left = Cfg.REROLLS_PER_RUN
	from_stage = 1
	began = {}
	won = false
	coins = 0
	revived = false
	rid = ""
	hurt_n = 0
	_offer = false
	_fallen = {}
	_kills_then = 0
	_resume = {}
	_picked = false
	deck = Deck.new()
	var p := world.player
	p.dead = false
	p._hooks.clear()
	p._keeps.clear()
	p.vars.clear()
	p.buffs.clear()
	p.big = 1.0
	p.wide = 1.0
	p.body_h = Rig.BODY_H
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
	p.body_clear()
	p.modulate.a = 1.0
	# (stamps on the run's clock, which starts over)
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	p.armor_until = 0.0
	p.slow_until = 0.0
	p.combo_reset_at = 0.0
	p.cd_skill.reset()
	p.cd_sub.reset()
	p.cd_dash.reset()
	p.position = Cfg.PLAYER_START
	p.trail_clear()
	p.set_job(JobDB.create(&"novice"))
	_keep_books()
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
	_squad = 0


## Debug / test entry: apply automatic picks for every round BEFORE `to_stage`, then start
## `to_stage` normally (so --stage=13 shows the awakening, --stage=4 the sub-job choice).
func _fast_forward(to_stage: int, _job_id: StringName) -> void:
	var p := world.player
	for s in range(1, to_stage):
		var r := deck.round_kind(s)
		if r == Cfg.Round.NONE:
			continue
		if r == Cfg.Round.AWAKEN:
			_set_form(p, "")
			p.job.awaken(p)
			p.awakened = true
			p.refresh_stats()
			picks.append(_awaken_pick(p, s))
			continue
		var card := _job_card() if r == Cfg.Round.JOB else _bot_choice(deck.hand(r, s, p))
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
	world.player.stop_win()
	if round_show != null:
		round_show.cut()
	stage = n
	world.set_stage(n)
	world.frenzy = false
	stage_time = 0.0
	_save_t = AUTOSAVE
	is_boss_stage = Cfg.is_boss_stage(n)
	_real_boss = false
	_round = deck.round_kind(n)
	_picked = false
	hurt_n = int(_resume.get("hurt", 0))      # (a stage taken up again goes on with the blows he had taken in it and the enemies he had beaten)
	_kills_then = int(_resume.get("kills_then", world.player.kills))
	if _round == Cfg.Round.JOB and not _resume.get("picked", false):
		_take_job()
		return
	if n < from_stage and (_round == Cfg.Round.NONE or _resume.get("picked", false)):
		_resume = {}
		_begin_stage(n + 1)               # before the run's first fight a stage is its cards and nothing else
		return
	if _resume.get("picked", false):
		# a resumed run whose pick for this round is already among its picks: straight to the fight —
		# into the middle of it, when that is where it was left
		var fight: Dictionary = _resume.get("fight", {})
		var left := _resume
		_resume = {}
		_picked = true
		if not fight.is_empty() and FightSave.unpack(self, fight):
			FightSave.cast_again(world.player, fight)
			_give_back(left)                    # after the round's start, which gives some of them anew, and after the cast, which had used some up
			if G.ui != null and G.ui.has_method("ease_in_world"):
				G.ui.ease_in_world(FightSave.READY)
			return
		_intro()
		return
	if _round != Cfg.Round.NONE:
		_open_round()
	else:
		_resume = {}                      # cards saved for a round that deals none any more
		_picked = true
		_checkpoint(n, true)
		_intro()


## The run's first round: the job he was given on the home screen, at once and without a card. The books of the job are read by
## then (Ui.when_read).
func _take_job() -> void:
	_resume = {}
	var card := _job_card()
	if not card.is_empty():
		_apply_card(card, stage)
		_keep_books()
	_picked = true
	_checkpoint(stage, true)
	_after_cards()


## ... and its card. Tests say which (--job=ID; --job=novice: none, the bare figure stays), a bot without one takes any.
func _job_card() -> Dictionary:
	var id := start_job
	if id == &"novice":
		return {}
	if id == &"" and G.bot:
		var all := JobDB.playable()
		id = all[rng.randi() % all.size()]
	if id == &"" or not JobDB.exists(id):
		id = Chars.chosen()
	return deck.debug_card("job:" + String(id), world.player)


# --- augment rounds -------------------------------------------------------------------------------------

func _open_round() -> void:
	phase = Phase.AUGMENT
	var p := world.player
	if _round == Cfg.Round.AWAKEN:
		_resume = {}
		_checkpoint(stage, false)
		world.paused = true
		var forms := _form_cards(p.job)
		if not forms.is_empty():
			# The awakening is a CHOICE (Job.awaken_forms): its forms are dealt as cards on the augment
			# screen. No reroll for this hand; a run saved here comes back to the same cards.
			_hand = forms
			Pad.reset()
			if G.ui != null and G.ui_rounds and G.ui.has_method("open_augment"):
				G.ui.open_augment({
					"stage": stage, "round": _round, "title": Cfg.ROUND_LABEL[_round], "sub": Cfg.ROUND_SUB[_round], "cards": _hand,
					"step": _draft_step(), "rerolls_left": maxi(rerolls_left, 1), "can_reroll": false, "on_reroll": func() -> Array: return [],
				}, _on_form_pick)
				_auto_at = G.rt + float(G.args.get("autopick", "0")) if G.args.has("autopick") else -1.0
			else:
				_on_form_pick(_form_choice(forms))
			return
		if G.ui != null and G.ui_rounds and G.ui.has_method("open_awaken"):
			G.ui.open_awaken(p.job, _on_awaken_confirmed)
			_auto_at = G.rt + float(G.args.get("autopick", "0")) if G.args.has("autopick") else -1.0
		else:
			_on_awaken_confirmed()
		return
	_hand = _saved_hand()
	if _hand.is_empty():
		_hand = deck.hand(_round, stage, p)
	if _hand.is_empty():
		_picked = true
		_checkpoint(stage, true)
		_after_cards()
		return
	_checkpoint(stage, false, _hand)
	if G.args.has("savetest"):
		var shown := PackedStringArray()
		for c: Dictionary in _hand:
			shown.append(String(c.get("id", "")))
		print("SAVETEST hand stage=%d %s" % [stage, ",".join(shown)])
	world.paused = true
	Pad.reset()
	if G.ui != null and G.ui_rounds and G.ui.has_method("open_augment"):
		G.ui.open_augment(_round_info(), _on_pick)
		_auto_at = G.rt + float(G.args.get("autopick", "0")) if G.args.has("autopick") else -1.0
	else:
		_on_pick(_bot_choice(_hand))


## The hand a resumed run had on the table ([] when there is none, or a card of it is gone).
func _saved_hand() -> Array:
	var ids: Array = _resume.get("hand", [])
	_resume = {}
	var out: Array = []
	for cid: Variant in ids:
		var card := deck.debug_card(String(cid), world.player)
		if card.is_empty():
			return []
		out.append(card)
	return out


func _round_info() -> Dictionary:
	return {
		"stage": stage, "round": _round, "title": Cfg.ROUND_LABEL[_round], "sub": Cfg.ROUND_SUB[_round],
		"cards": _hand, "rerolls_left": rerolls_left, "can_reroll": rerolls_left > 0 and deck.can_reroll(_round, stage, world.player, _hand),
		"on_reroll": _on_reroll, "step": _draft_step(),
	}


## The cards of this round are done: on to its fight — or, before the run's first fight, to the next cards.
func _after_cards() -> void:
	if stage < from_stage:
		world.player.hp = world.player.max_hp      # nobody has hurt him yet
		_begin_stage(stage + 1)
	else:
		_intro()


## How far the land is by now: its record, the jobs that count for the next one, and whether it was ever finished.
static func _land_now() -> Dictionary:
	return {"best": Save.reached(Land.cur), "gate": Save.gate_jobs(Land.cur).size(), "done": Save.land_done(Land.cur)}


## Which of the card screens before the run's first fight this is: [2, 7] ([] = a round like any other).
func _draft_step() -> Array:
	if from_stage <= 1 or stage > from_stage:
		return []
	var at := 0
	var all := 0
	for s in range(1, from_stage + 1):
		if Cfg.round_for(s) != Cfg.Round.NONE:
			all += 1
			at += 1 if s <= stage else 0
	return [at, all]


## Is this one of the card screens in front of a run that starts further on?
func before_first_fight() -> bool:
	return from_stage > 1 and stage <= from_stage and phase == Phase.AUGMENT


## The stage the player is told he is in: while the cards before the first fight are dealt, that fight's.
func shown_stage() -> int:
	return maxi(stage, from_stage)


func _on_reroll() -> Array:
	if rerolls_left <= 0:
		return []
	var fresh := deck.reroll(_round, stage, world.player, _hand)
	if fresh.is_empty():
		return []
	rerolls_left -= 1
	_hand = fresh
	_checkpoint(stage, false, _hand)
	return fresh


func _bot_choice(hand: Array) -> Dictionary:
	var open: Array = []
	for c: Dictionary in hand:
		if c.get("locked", false):
			continue
		open.append(c)
	if open.is_empty():
		return {}
	return open[rng.randi() % open.size()]


func _on_pick(card: Dictionary) -> void:
	_picked = true
	if card.is_empty() or card.get("locked", false):
		world.paused = false
		_checkpoint(stage, true)
		_after_cards()
		return
	_apply_card(card, stage)
	_keep_books()
	_checkpoint(stage, true)
	world.paused = false
	if stage < from_stage:
		_after_cards()
		return
	var p := world.player
	p.set_invuln(1.0)
	_pick_beat(card)
	_after_pick = true
	_intro()


func _apply_card(card: Dictionary, at_stage: int) -> void:
	var p := world.player
	deck.apply(card, p)
	p.refresh_stats()
	var rec := card.duplicate()
	rec.erase("apply")
	rec["stage"] = at_stage
	picks.append(rec)
	var kind := String(card.get("kind", ""))
	if kind == "job" and p.job != null:
		Save.play_job(p.job.id)
	elif kind == "prism" and phase == Phase.AUGMENT and stage > from_stage:
		Quests.note(&"prism", 1)          # (chosen now, not dealt again to a run that is taken up. Before the first fight: _note_progress)


## A hand of cards is over: the books it brought in (five foreign jobs, three forms) make room again.
func _keep_books() -> void:
	Brush.keep(hero_books())


## The books of drawings this hero and his field need in a fight, the most needed first.
func hero_books() -> Array[StringName]:
	var p := world.player
	var ids: Array[StringName] = []
	if p.job != null:
		ids.append(p.job.id)
		if p.job.awaken_form != &"":
			ids.append(StringName("%s_%s" % [p.job.id, p.job.awaken_form]))
	if p.sub_job != null:
		ids.append(p.sub_job.id)
	ids.append_array([&"foes", &"toys", &"prisms", &"cards"] as Array[StringName])       # (foes: the enemies, and what he leaves as he walks)
	return ids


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
		"legacy", "trait":
			fx.ring(p.position, 0.0, 180.0, 0.28, Pal.DARK, 6.0)
			fx.zoom_punch(0.06)
			Sfx.play(&"ui_confirm")
		"prism":
			PrismLook.fx_pick(p)
			Sfx.play(&"prism_get")
		_:
			fx.ring(p.position, 0.0, 140.0, 0.25, Pal.DARK, 5.0)
			Sfx.play(&"ui_confirm")
	var label: String = card.get("float", card.get("name", ""))
	if label != "":
		fx.text(_pick_word_at(label), label, Pal.DARK, PICK_WORD, 1.1)


## Where the name of the card he took is written: under the spot he is going to stand on (the round's words come in over his
## head, and he may have a leap home before him). So low on the floor that it would run under the buttons: beside him.
func _pick_word_at(label: String) -> Vector2:
	var at := _home_spot() if _wants_home() else world.player.position
	if at.y + 52.0 + PICK_WORD * 0.5 <= Cfg.FIELD.end.y:
		return at + Vector2(0.0, 52.0)
	var half := G.font_black.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, PICK_WORD).x * 0.5
	return Vector2(at.x + (-1.0 if at.x > 0.0 else 1.0) * (half + 60.0), minf(at.y - 30.0, Cfg.FIELD.end.y - PICK_WORD))


# --- awakening forms (Job.awaken_forms) ---------------------------------------------------------------------

## The cards of an awakening that is a choice ([] = the job has ONE awakening: the hold panel).
func _form_cards(job: Job) -> Array:
	var out: Array = []
	if job == null:
		return out
	for f: Dictionary in job.awaken_forms():
		var fid := String(f.get("id", ""))
		var nm := String(f.get("name", job.awaken_name))
		out.append({
			"id": "awaken:%s" % fid, "kind": "awaken", "form": StringName(fid), "job_id": job.id, "name": nm, "glyph": "각",
			"head": String(f.get("tags", "")), "tier": 0, "value": "", "rarity": JobDB.rarity(job.id),
			"title": String(f.get("title", "")), "line": String(f.get("tagline", "")), "lines": f.get("lines", []), "delta": "",
			"detail": String(f.get("tagline", "")), "group": "", "count": 0, "build": "", "fit": false, "float": nm,
			"accent": f.get("accent", Pal.AWAKEN), "icon": f.get("icon", &""),
		})
	return out


## The form card a test asks for (`--form=<id>`), else the first.
func _form_choice(cards: Array) -> Dictionary:
	var want := "awaken:%s" % String(G.args.get("form", ""))
	for c: Dictionary in cards:
		if String(c.get("id", "")) == want:
			return c
	return {} if cards.is_empty() else cards[0]


## Before awaken(): a job with forms takes the form `fid` ("" or one it no longer has: --form, else the first).
func _set_form(p: Player, fid: String) -> void:
	var cards := _form_cards(p.job)
	if cards.is_empty():
		return
	var pick: Dictionary = {}
	for c: Dictionary in cards:
		if String(c.form) == fid:
			pick = c
	if pick.is_empty():
		pick = _form_choice(cards)
	p.job.set_awaken_form(pick.form)
	_keep_books()                     # the pictures of the forms he did not take were loaded for the cards


## What an awakening leaves in the run's picks: id "awaken", or "awaken:<form>" for a job with forms.
func _awaken_pick(p: Player, at_stage: int) -> Dictionary:
	var rec := {"id": "awaken", "kind": "awaken", "name": p.job.awaken_name, "glyph": "각", "job_id": p.job.id, "stage": at_stage}
	if p.job.awaken_form != &"":
		rec["id"] = "awaken:%s" % p.job.awaken_form
		rec["form"] = String(p.job.awaken_form)
	return rec


## A form card was taken: the job is told, and the awakening goes on as it always does.
func _on_form_pick(card: Dictionary) -> void:
	var p := world.player
	_set_form(p, String(card.get("form", "")))
	_on_awaken_confirmed()


func _on_awaken_confirmed() -> void:
	var p := world.player
	world.paused = false
	# No free full heal here (the founder's rule): what an awakening gives back is the job's own number,
	# inside its awaken() (a part of max health, once).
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
		p.hp = minf(p.hp, p.max_hp)
		p.input_locked = false
		p.cd_skill.reset()
		p.cd_dash.reset()
		p.set_invuln(1.5)
		world.fx.letterbox(false)
		picks.append(_awaken_pick(p, stage))
		_picked = true
		_checkpoint(stage, true)
		_intro())
	phase = Phase.INTRO
	form = {}                  # the stage's own intro (and its formation) only starts in _intro(), after the cinematic
	_phase_t = -dur - 1.0


# --- stage flow --------------------------------------------------------------------------------------------

## The stage opens: its formation appears at once and the face-off holds while the start beat names
## the round (RoundShow). With `--noshow` the hero is in control the whole time, as before.
func _intro() -> void:
	Tally.begin(stage)
	phase = Phase.INTRO
	_phase_t = 0.0
	wave = 0
	boss_ref = null
	champ_ref = null
	_real_boss = is_boss_stage and EnemyDB.exists(EnemyDB.boss_for(stage))
	form = _load_form()
	EnemyDB.read_all(form)
	waves = 1 if _real_boss else (form.waves as Array).size()
	_round_combo = 0
	_fin_stage = -1
	Sfx.play(&"boss_intro" if is_boss_stage else &"stage_start")
	if round_show == null:
		world.fx.zoom_punch(0.08)
	_leap_home()                # safety net: he walked back up after the clear-beat leap (or there was none)
	if not _real_boss:
		_start_wave(0)
	_face_off(&"boss" if is_boss_stage else &"stage")
	world.player.emit1(&"stage_start", stage)


# --- the face-off ------------------------------------------------------------------------------------------

## The round's first picture: formation above, hero below, and nobody moves until the start beat is
## over. `kind`: &"stage" | &"boss".
func _face_off(kind: StringName) -> void:
	var lead := PICK_LEAD if _after_pick else RoundShow.T_LEAD
	_after_pick = false
	_lock_landing = false
	if round_show == null:
		return
	var p := world.player
	var info := {"stage": stage, "kind": kind, "lead": lead}
	if kind == &"boss":
		info["name"] = _boss_title()
	# a threat the player has never met: its figure, its name and how to beat it
	if not _real_boss and not G.args.has("only"):
		var news: Array[StringName] = []
		for k: StringName in EnemyDB.introduced(stage):
			if not _met.has(k):
				_met[k] = true
				news.append(k)
		info["new"] = news
	_hold = true
	_show_info = info
	p.input_locked = true
	p.vel = Vector2.ZERO
	if not _leaping:
		_start_show()


func _start_show() -> void:
	var p := world.player
	var info := _show_info
	_show_info = {}
	info["band"] = _band()
	# he looks at them
	var cx := _formation_x()
	if absf(cx - p.position.x) > 24.0:
		p.facing = 1 if cx > p.position.x else -1
	round_show.start(info)
	p.start_win(p.job.open_clip())        # his own way of taking his place (Job.open_clip; {} = he just stands there)


## The empty band between the two sides (world px): from under the lowest post of wave 1 to over the
## hero's head. The start beat's type lives in it and nowhere else.
func _band() -> Rect2:
	var low := Cfg.place(Vector2(0.0, -260.0)).y           # a real boss stands there (_spawn_boss)
	if not _real_boss and not form.is_empty():
		low = -INF
		var f_waves: Array = form.waves
		var units: Array = (f_waves[0] as Dictionary).units
		for u: Dictionary in units:
			low = maxf(low, float(u.y))
	var y0 := low + BAND_FEET
	var y1 := world.player.position.y - BAND_HEAD
	return Rect2(Cfg.VIEW.position.x, y0, Cfg.VIEW.size.x, maxf(y1 - y0, 0.0))


## The two sides only look at each other: the round's words stand between them.
func facing_off() -> bool:
	return _hold


func _formation_x() -> float:
	if _real_boss or form.is_empty():
		return 0.0
	var f_waves: Array = form.waves
	var units: Array = (f_waves[0] as Dictionary).units
	if units.is_empty():
		return 0.0
	var sum := 0.0
	for u: Dictionary in units:
		sum += float(u.x)
	return sum / float(units.size())


## One world tick of the face-off. The world's clock runs (posts pop in, everybody breathes) but
## nothing that decides the fight does: every clock a fight depends on is pushed back by `dt`.
func _tick_hold(dt: float) -> void:
	var p := world.player
	if not _show_info.is_empty() and not _leaping:
		_start_show()                 # he has landed: the start beat begins
	if p.dead or round_show == null or (_show_info.is_empty() and not round_show.holding()):
		_end_hold()
		return
	p.input_locked = true
	p.invuln_until = maxf(p.invuln_until, G.t + 0.1)
	_wave_at += dt
	_hold_cd(p.cd_skill, dt)
	_hold_cd(p.cd_sub, dt)
	_hold_cd(p.cd_dash, dt)
	for e in world.enemies:
		if e.dead or not e.posted:
			continue
		e.release_at += dt
		if e.arrival == &"" and e.state != &"spawn":
			e.targetable = false


static func _hold_cd(cd: Cooldown, dt: float) -> void:
	if cd != null and cd.ready_at > G.t - dt:
		cd.ready_at += dt
		cd.min_ready_at += dt


## "Go": the thumb has the game, the formation can be hit, the clocks run.
func _end_hold() -> void:
	if not _hold:
		return
	_hold = false
	_show_info = {}
	var p := world.player
	if not p.dead and phase != Phase.IDLE:
		p.input_locked = false
	for e in world.enemies:
		if not e.dead and e.posted and e.arrival == &"" and e.state != &"spawn":
			e.targetable = true
	if phase == Phase.INTRO:
		_phase_t = maxf(_phase_t, INTRO_TIME)      # the fight's clock starts with the first free frame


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


## Who leads this stage, by name.
func _boss_title() -> String:
	if _real_boss:
		var k := EnemyDB.boss_for(stage)
		return _boss_name(k, EnemyDB.boss_cycle(stage))
	# the elite formation's champion
	var f_waves: Array = form.waves
	for w: Dictionary in f_waves:
		var units: Array = w.units
		for u: Dictionary in units:
			if u.get("champ", false):
				return u.get("title", EnemyDB.DATA[u.kind].name)
	return "정예 진형"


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
		var forms := _form_cards(world.player.job)
		if forms.is_empty():
			_on_awaken_confirmed()
		else:
			_on_form_pick(_form_choice(forms))
	else:
		_on_pick(_bot_choice(_hand))


func tick_real(rdt: float) -> void:
	Brush.settle()
	if _auto_at >= 0.0 and G.rt >= _auto_at:
		_auto_resolve()
	if round_show != null and not world.paused:
		round_show.tick(rdt)
		if phase == Phase.CLEAR and round_show.take_skip():
			_skip_clear()
	if phase == Phase.DEAD:
		_dead_t += rdt
		var at := REVIVE_AT if _offer else RESULT_AT
		if _dead_t >= at and _dead_t - rdt < at:
			if _offer:
				_ask_revive()
			else:
				_show_result()


func tick(dt: float) -> void:
	if _hold:
		_tick_hold(dt)
		if _hold:
			return
	_phase_t += dt
	if phase != Phase.DEAD and phase != Phase.IDLE:
		run_time += dt
	if _home_at >= 0.0 and _phase_t >= _home_at and not _win_holds_leap():
		_home_at = -1.0
		# he stays where he lands until the next round opens: its first picture has him on his mark
		_lock_landing = round_show != null
		_leap_home()
	match phase:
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
			_round_combo = maxi(_round_combo, world.player.combo_hits)
			if stage_time >= _save_t:
				_save_t = stage_time + AUTOSAVE
				save_on_leave(true)
			_tick_fight()
			if phase == Phase.FIGHT:
				_tick_limit(dt)
		Phase.CLEAR:
			world.player.invuln_until = maxf(world.player.invuln_until, G.t + 0.1)      # won is won: nothing takes it back
			if _phase_t >= _clear_at and not _leaping:
				if won:
					phase = Phase.DEAD        # the run is over, and it was won: its page comes up at once
					_dead_t = RESULT_AT + 1.0      # (past the moment a fall opens it)
					_show_result()
				else:
					_begin_stage(stage + 1)
			else:
				_tick_win(dt)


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
		Save.meet_enemy(u.kind)
		if e != null and e.is_champ:
			champ_ref = e
		elif e != null and e.is_elite and G.ui != null and not _met.has(e.affix):
			_met[e.affix] = true               # (a leader has the row under the clock to himself: nothing could be said there)
			G.ui.banner(&"new_enemy", {"name": "왕관", "hint": String(EnemyDB.CROWN[e.affix])})
		if u.wake == Formations.MIDLINE:
			_midline_armed = true
	if G.ui != null and waves > 1:
		G.ui.banner(&"wave", {"wave": wave, "waves": waves})
	if i > 0:
		Sfx.play(&"wave_start", 0.7)      # the first wave arrives under the stage's own sting


## Seconds until the wave after wave `i` of a round comes whatever is left of this one: the book's time, a little less in a round
## whose times add up to so much that the last wave would come when the clock already says to hurry.
static func wave_wait(f_waves: Array, i: int) -> float:
	var sum := 0.0
	for k in f_waves.size() - 1:
		sum += float(f_waves[k].time)
	return float(f_waves[i].time) * minf(1.0, LAST_WAVE_BY / maxf(sum, 1.0))


## Formation upkeep shared by the intro beat and the fight: the next wave, and the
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
		if since >= wave_wait(f_waves, wave - 1) or (not chained and since >= WAVE_MIN_GAP and world.alive_count() <= int(w.left)):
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
	if not world.frenzy and stage_time >= Land.FRENZY_AT:
		world.frenzy = true
		world.release_posts(&"", 0.1)
		if G.ui != null:
			G.ui.banner(&"frenzy", {})
		Sfx.play(&"boss_roar", 0.7)


## Seconds of the round that are left.
func time_left() -> float:
	return maxf(0.0, ROUND_LIMIT - stage_time)


## (The round was not won on this tick: _tick_fight() is asked first, so a last blow on the last tick counts.)
func _tick_limit(dt: float) -> void:
	var left := ROUND_LIMIT - stage_time
	if left > LIMIT_NOTE:
		return
	if left + dt > LIMIT_NOTE and G.ui != null:
		G.ui.banner(&"late", {})
	if left > 0.0:
		if left <= float(LIMIT_TICKS) and ceilf(left) != ceilf(left + dt):
			Sfx.play(&"clock_tick", 0.6 if left > 3.0 else 0.9, 1.0 if left > 3.0 else 1.12)
		return
	var p := world.player
	if p.dead or (left > -LIMIT_SKILL and p.act.get("kind", &"") in [&"skill", &"sub"]):
		return
	timed_out = true
	p.time_up()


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
	if _is_last_kill(e):
		_finisher(e)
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


## Is `e`, who just died, the round's last enemy? (Nobody else stands, no wave is still to come, and
## nothing is about to split.)
func _is_last_kill(e: Enemy) -> bool:
	if (phase != Phase.FIGHT and phase != Phase.INTRO) or _real_boss or form.is_empty():
		return false
	if wave < waves or _fin_stage == stage or e.kind == &"splitter" or e.affix == &"split":
		return false
	for o in world.enemies:
		if o != e and (not o.dead or o.affix == &"split"):
			return false
	return true


## The round's last kill: the heaviest hit beat the kit has. Fx.finisher(pos, dir) when the kit has
## one; until then a hard freeze, one graphic frame, a kick along the blow and a breath of slow motion.
func _finisher(e: Enemy) -> void:
	_fin_stage = stage
	_kill_at = e.position
	var p := world.player
	var fx := world.fx
	var at := e.chest()
	var dir := e.position - p.position
	dir = dir.normalized() if dir.length_squared() > 1.0 else Vector2.UP
	if round_show != null:
		round_show.note("kill", stage)
	if fx.has_method(&"finisher"):
		fx.call(&"finisher", at, dir)
		return
	fx.hitstop(0.12, true)
	fx.impact_frame(2, at, dir)
	fx.kick(dir, 16.0, true)
	fx.zoom_punch(0.1)
	fx.slowmo(0.3, 0.3)
	fx.ring(at, 20.0, 190.0, 0.26, Pal.DARK, 7.0)
	G.haptic(3)


func _stage_clear() -> void:
	phase = Phase.CLEAR
	_phase_t = 0.0
	boss_ref = null
	champ_ref = null
	var p := world.player
	var was_boss := Cfg.is_boss_stage(stage)
	# a formation's clear beat is the same short beat on every stage; only a real boss's death takes longer
	_clear_at = BOSS_CLEAR_TIME if _real_boss else CLEAR_TIME
	if not _real_boss and _wants_home():
		_clear_at += WIN_ROOM             # he fought high up and has to leap home first: his gesture needs the time
	_home_at = _clear_at - HOME_BEFORE
	_won = G.args.has("nowin")
	if not _real_boss and _fin_stage != stage:
		world.fx.slowmo(0.3, 0.35)          # the round ended without a last blow (a burn, the frenzy): the old soft beat
		world.fx.zoom_punch(0.08)
	world.frenzy = false
	_midline_armed = false
	world.collect_orbs()
	world.clear_enemy_projectiles()
	world.clear_floor()                 # (nothing they left on the floor outlives them)
	p.invuln_until = maxf(p.invuln_until, G.t + 0.1)      # (and what lands in this very step: see Phase.CLEAR in tick())
	p.emit1(&"stage_clear", stage)
	if round_show != null:
		var home := p.position
		if _wants_home():
			home = _home_spot()
		round_show.clear({
			"stage": stage, "boss": was_boss, "time": stage_time, "combo": _round_combo,
			"hero": p.position, "home": home, "kill": _kill_at if _fin_stage == stage else p.position, "life": CLEAR_MARK,
		})
	Sfx.play(&"stage_clear")
	if G.ui != null and G.ui.has_method("banner"):
		G.ui.banner(&"over", {})
	_note_progress()


## The stage is won: how far this job has got in this land, and what that opens. The founder's rule: no health for it.
func _note_progress() -> void:
	var p := world.player
	var id: StringName = p.job.id if p.job != null else &""
	var had := Save.gate_jobs(Land.cur).size()
	coins += Quests.stage_won({
		"land": Land.cur, "stage": stage, "job": id, "boss": Cfg.is_boss_stage(stage), "time": stage_time, "hurt": hurt_n,
		"hp": p.hp / maxf(p.max_hp, 1.0), "kills": p.kills - _kills_then, "combo": _round_combo, "rid": rid,
		"best": Save.reached(Land.cur) + (1 if Save.land_done(Land.cur) else 0),      # (now, not when the run began: there may be another run beside it)
		# (what he chose before his first fight counts when that is won: a run that starts at Land.SKIP deals a 프리즘 card every time, and
		# starting over again and again must not be how one gets them)
		"prism": picks.filter(func(rec: Dictionary) -> bool: return String(rec.get("kind", "")) == "prism").size() if stage == from_stage else 0,
	})
	Save.note_stage(Land.cur, id, stage)
	var now := Save.gate_jobs(Land.cur).size()
	if stage >= Land.STAGES:
		won = true
		_end_run()                        # there is no stage after this one to come back to
	elif now > had and now <= Land.GATE_JOBS and Land.made(Land.cur + 1) and G.ui != null and G.ui.has_method("banner"):
		G.ui.banner(&"land", {"name": Land.label(Land.cur + 1), "hint": Land.gate_word(now), "open": now >= Land.GATE_JOBS})


## A touch during the clear beat: the mark leaves, the hero leaps home now (if he has to) and the next
## round opens as soon as he has landed.
func _skip_clear() -> void:
	if phase != Phase.CLEAR:
		return
	_won = true
	world.player.stop_win()
	if _home_at >= 0.0:
		_home_at = _phase_t
		_clear_at = minf(_clear_at, _phase_t + (HOME_BEFORE if _wants_home() else SKIP_TAIL))
	else:
		_clear_at = minf(_clear_at, _phase_t + SKIP_TAIL)


# --- the win gesture -------------------------------------------------------------------------------------------------

## His job's gesture (Job.win_clip), once per clear beat: as soon as the last swing is over (a basic past the
## point where the next one may begin counts as over) and he stands still. It lives inside the beat as it was:
## the next round begins when it always did. A hero who has to leap home does so no later than lets him land
## LEAP_REST before that — out of the pose, if it still stands. Too little time for the pose = no gesture.
func _tick_win(dt: float) -> void:
	var p := world.player
	if _won:
		if _win_spare > 0.0 and p.winning():
			if p.act_frac() >= _win_stands.x and p.act_frac() < _win_stands.y:
				var more := minf(dt * WIN_LINGER, _win_spare)
				p.act_t -= more
				_win_spare -= more
		return
	if p.dead or _leaping or p.input_locked or p.stun_t > 0.0 or p.z > 0.5 or Pad.steering() \
			or p.vel.length_squared() > WIN_STILL * WIN_STILL:
		return
	if p.acting() and (p.act.get("kind", &"") != &"basic" or p.act_frac() < float(p.act.get("cancel", 0.7))):
		return
	if not p.job.win_ready():
		return
	_won = true
	var a := p.job.win_clip()
	if a.is_empty():
		return
	var dur := float(a.get("dur", 0.7))
	var stands: Array = a.get("hold", [0.35, 0.72])
	var k := 1.0
	_win_spare = 0.0
	_win_stands = Vector2(float(stands[0]), float(stands[1]))
	if _home_at >= 0.0 and _wants_home():
		# until the leap: the pose has to be reached and stand for a moment
		k = (_leap_latest() - _phase_t - WIN_STAND) / (dur * _win_stands.x)
	else:
		k = (_clear_at - WIN_BEFORE_NEXT - _phase_t) / dur
		if _real_boss:
			_win_spare = maxf(dur * (k - 1.0), 0.0)
	if k >= WIN_FAST:
		p.start_win(a, minf(k, 1.0))


## The latest phase time at which the leap home may start.
func _leap_latest() -> float:
	return maxf(_clear_at - LEAP_REST - _leap_dur(world.player.position.distance_to(_home_spot())), _clear_at - HOME_BEFORE)


func _win_holds_leap() -> bool:
	return phase == Phase.CLEAR and world.player.winning() and _wants_home() and _phase_t < _leap_latest()


# --- the leap home -----------------------------------------------------------------------------------------------

## A hero standing up in the formation's half flips back to his mark (his own column, the mark's
## height). It is one authored Player action — anticipation crouch, tucked back-flip along an arc
## with a trail, three-point landing with dust and a thump — not a slide: 0.34–0.48 s, invulnerable,
## and the only moment the Director takes the stick. Returns true when he leaps.
## Does the hero stand too far above his mark for the next round's opening picture?
func _wants_home() -> bool:
	var p := world.player
	return not p.dead and not G.args.has("noregroup") and p.position.y < Cfg.PLAYER_START.y - HOME_SLACK


func _home_spot() -> Vector2:
	return Vector2(clampf(world.player.position.x, -REGROUP_X, REGROUP_X), Cfg.PLAYER_START.y)


## How long a leap over `dist` px takes, crouch and landing included.
static func _leap_dur(dist: float) -> float:
	return LEAP_CROUCH + clampf(dist / LEAP_SPEED, LEAP_FLY_MIN, LEAP_FLY_MAX) + LEAP_LAND


func _leap_home() -> bool:
	var p := world.player
	if _leaping or not _wants_home():
		return false
	var from := p.position
	var to := _home_spot()
	var dist := from.distance_to(to)
	var dur := _leap_dur(dist)
	var fly := dur - LEAP_CROUCH - LEAP_LAND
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
			q.vz = 0.0
			if _lock_landing and not q.dead:
				q.input_locked = true,
	})
	return true


# --- death / result ---------------------------------------------------------------------------------------------

## The run is over: nothing to come back to (unless he stands up again: revive_paid). At once and on the disk: whoever closes the app now
## must not get it back from his other phone, nor lose what it came to.
func _end_run() -> void:
	Acct.end_run(rid)
	Save.result_due = _result()
	Save.flush()
	Save.clear_run()
	Save.flush()                      # (if the disk was full: the run's file has just made room)


## What the run comes to, for the quests and the ranking.
func _result() -> Dictionary:
	var p := world.player
	return {"rid": rid, "land": Land.cur, "from": from_stage, "stage": stage, "time": run_time, "job_id": p.job.id if p.job != null else &"",
		"won": won, "revived": revived, "rest": 0 if won else p.kills - _kills_then}


## The app starts: a run that ended when it was closed, before its result page was up. Is its file still there, then either he had pressed
## for the ad that stands him up (the file says revived, the result does not) and it goes on, or the app was cut off before the file went.
func hand_in() -> void:
	var res := Save.result_due
	if res.is_empty():
		return
	Save.result_due = {}
	Save.soil()
	for n in range(1, Save.SLOTS + 1):
		var d := Save.slot_run(n)
		if String(d.get("rid", "")) == String(res.rid):
			if bool(d.get("revived", false)) and not bool(res.revived):
				Acct.d.ended.erase(res.rid)
				Save.flush()
				return
			Save.put_run(n, {})
	Quests.run_over(res)
	Net.run_over(res)
	Save.news.append("지난 판은 %s %s. 기록은 남아 있습니다" % [Land.label(int(res.land)),
		"마지막 스테이지까지 깼습니다" if bool(res.won) else "스테이지 %d에서 끝났습니다" % int(res.stage)])
	Save.flush()


func on_player_dead() -> void:
	_offer = can_revive()
	_fallen = Save.run.duplicate(true) if _offer else {}
	_end_run()
	_end_hold()
	phase = Phase.DEAD
	_dead_t = 0.0
	_home_at = -1.0
	for e in world.enemies:
		e.cancel_telegraphs()
	if round_show != null:
		# the picture HOLDS until the result screen is up: the blow's own slow motion would end 0.6 s
		# before it and let the formation walk in over the fallen hero at full speed
		world.fx.slowmo(DEAD_SLOW, RESULT_AT + 0.3)
		round_show.death({"hero": world.player.position, "late": timed_out, "left": world.alive_count() if wave >= waves else 0})


## May he be stood up again? His health is gone (not the round's time), it is the first time, and there is a way to pay for it.
func can_revive() -> bool:
	return not timed_out and not revived and (phase == Phase.FIGHT or phase == Phase.INTRO) and not form.is_empty() \
		and (not G.bot or G.args.has("revive")) and G.ui != null and G.ui.has_method("open_revive") and Ads.ready(Ads.REVIVE)


## The page that asks is up: the world rests under it.
func _ask_revive() -> void:
	world.paused = true
	G.ui.open_revive({"stage": stage, "land": Land.cur, "left": world.alive_count(), "hp": REVIVE_HP, "safe": REVIVE_SAFE}, _on_revive)


## The ad is about to play (true) or came to nothing (false): see REVIVE in the header.
func revive_paid(on: bool) -> void:
	if not _offer or _fallen.is_empty():
		return
	if on:
		var d := _fallen.duplicate(true)
		d["hp"] = REVIVE_HP
		d["revived"] = true
		Acct.d.ended.erase(rid)
		Save.soil()
		Save.store_run(d)
		if Save.run_stored:           # (only now: between the two writes, or with no room for the run, one of them says what became of him)
			Save.result_due = {}
			Save.write()
	else:
		_end_run()


## The answer. False: it is over, the result comes as it would have come.
func _on_revive(yes: bool) -> void:
	if not _offer:
		return
	_offer = false
	world.paused = false
	if not yes:
		_fallen = {}
		_show_result()
		return
	_revive()


func _revive() -> void:
	_fallen = {}
	revived = true
	var p := world.player
	world.end_slowmo()
	world.clear_enemy_projectiles()
	world.clear_floor()
	p.revive(REVIVE_HP)
	p.set_invuln(REVIVE_SAFE)
	p.input_locked = false
	for e in world.enemies:
		if not e.dead:
			e.stun(REVIVE_STUN)
	if round_show != null:
		round_show.death_done()
	phase = Phase.FIGHT
	_phase_t = 0.0
	stage_time = minf(stage_time, ROUND_LIMIT - REVIVE_TIME)
	_save_t = stage_time              # (stored at once: he is up, and that is no longer to be had twice)
	Feel.player_revive(p)


func _show_result() -> void:
	var p := world.player
	var res := _result()
	res.merge({
		"kills": p.kills, "best_combo": p.best_combo, "picks": picks, "job": p.job.name if p.job != null else "",
		"began": began, "late": timed_out, "coins": coins,
	})
	Quests.run_over(res)
	Net.run_over(res)
	Save.result_due = {}              # (last: cut off before this write, both get it again at the next start. The server takes a run once)
	Save.write()
	G.last_result = res
	if round_show != null:
		round_show.death_done()
	if G.ui != null and G.ui.has_method("open_result"):
		G.ui.open_result(res)
	elif G.bot:
		G.bot_run_over(res)


## Test tool (pause menu, dev only): finish the current stage immediately.
func skip_stage() -> void:
	if phase == Phase.FIGHT or phase == Phase.INTRO:
		for e in world.enemies:
			if not e.dead:
				e.die(null)
		if form.is_empty():
			return                    # an awakening cinematic is still running
		wave = waves
		_real_boss = false
		phase = Phase.FIGHT
