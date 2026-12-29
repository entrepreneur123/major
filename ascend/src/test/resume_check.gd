extends Node
## Dev tool: A STOPPED GAME GOES ON EXACTLY WHERE IT WAS. It plays, leaves, takes the run up again and compares EVERYTHING it can
## see of the hero, his job, his cards, every enemy and the round (_snap), also with what the same fight is like one step and half a
## second later when it is not left at all. What may differ stands in ALLOW, each with its reason; anything else is a FAIL.
##   HOME=<a folder of its own> run.sh 200 --headless -- --bot --savetest --fixed --seed=1 --stage=8 --job=knight --tool=resume_check --rc=jobs --rc-jobs=knight,axe
## IT WRITES THE SAVED RUN (--savetest): never without a HOME of its own (tools/check_all.sh gives it one).
##   --rc=jobs    each job of --rc-jobs before and after its awakening (the mage in his three forms), with the prisms, rule cards and
##                legacies dealt out among them: left in the middle of a swing, before a skill strikes, between its blows, with
##                something in the air, with warnings on the floor (these at once and a step later: what he was doing himself begins
##                anew in one of them) and when all of that is over (then also half a second later);
##                five leaves in a row give nothing
##   --rc=between left in the clear beat, on the card screen, in the awakening, at the face-off: the next fight begins the same;
##                and while a group walks in from outside: it walks on at the pace it had
##   --rc=pause   the button, a call that comes in and the back key at every kind of moment: nothing moves, everything goes on
##   --rc=old     runs saved before the lands (no word of all this in them) and broken ones load
##   --rc=foes    every kind of enemy (--rc-from, --rc-n: a part of them): left in the middle of its attack, while it recovers from
##                it, and when all is quiet: a wait, an open moment, a full belly, a stolen skill go on as they were
##   --rc=slot    three runs side by side, each left in the middle of a fight, then taken up in another order: each is exactly its own
##   --rc=winds   EVERY ATTACK of every kind (--rc-from, --rc-n, --rc-kinds as above), left halfway through its wind-up, on its way down a
##                lane, with a stone in the air: it goes on from there. The hero stands still and takes it, once in the fight that was
##                never left, once in the one taken up again: the same blows, the same hits, at the same moments (BLOW_TOL)
##                (and once he leaves RUNNING, a warning ahead of him: it swings over to where he then stands, it does not jump)
##   --rc=twice   the same in a second process, as the phone does it; a killed app loses AUTOSAVE seconds at most
## Prints CHECK ok|FAIL <case> | <what> (only the FAILs without --rc-all) and at the end CHECK_SUM resume ok=.. fail=..

const Dog := preload("res://src/jobs/tamer_dog.gd")
const STEP := 1.0 / 60.0
const LATER := 30                    # steps until the second look
const TOL := 0.02                    # seconds, points, px: a step of the world more or less
const HP_TOL := 0.02
const BLOW_TOL := 0.04               # seconds a blow may come sooner or later: two steps and a bit

## path of a value (a pattern), why it may differ, and at which looks (0 = at once, 1 = a step later, 2 = half a second later)
const ALLOW: Array[Array] = [
	# -- what he was in the middle of (class comment of FightSave) --
	["hero\\.(act|act_t|act_dur|act_len|_act_serial|aim_target|auto_tgt|_track|_move_k|_ev_i|_lunge_prev|_clip_f|_clip_s|_strike_f|_hit_f|_blend_t)(\\..*)?",
		"a swing or a gesture begins anew, a skill that had not struck is cast again", "012"],
	["hero\\.facing", "a skill that is cast again aims at who is there now", "0"],
	["hero\\.combo_step", "a swing that had not come down is still the next one", "01"],
	["hero\\.(vel|_speed_peak|_was_moving)(\\..*)?", "he stands until the thumb is on the stick again", "012"],
	["hero\\.invuln_until", "nothing hurts him for the first moment (FightSave.SAFE)", "012"],
	["timer\\..*|n\\.shots", "what HE had in the air or was about to land is gone (a skill's share comes back: Player.owed); the enemy's: _air, and --rc=winds", "01"],
	["hero\\.cd_(skill|sub)\\.(ready_at|min_ready_at)", "the share of what had not landed comes back (_twins looks at the number)", "012"],
	["(hero|keep)\\.(vars\\.)?(barrier_state\\.(last_hurt|up_at))", "(보호막) how long ago he was hurt, once that is long enough", "012"],
	["chip\\.prism_piano\\.stacks", "(피아노) the one that was falling is not lost: it is next again", "012"],
	["keep\\.scare(\\.#|#\\.#|##)", "(허수아비) a skill that is cast again puts up the new one again, and the old one falls: a step sooner or later", "1"],
	["mod\\.buff\\.perk_gift\\..*|keep\\.giftbox(_in\\.(kind|until#))?", "(깜짝 상자) the box that stood there shut stands there anew: it opens later", "2"],
	["keep\\.stones##?", "(징검다리) the same stones come up again", "012"],
	["hero\\.job\\.engage_range", "(cook) worked out with the next step", "0"],
	["hero\\.(big|body_h)", "(거인화) he grows, or is small again, with the next step", "01"],
	# -- what an enemy was in the middle of --
	["foe#\\.(intent|_feint_t|_feint_next)", "what it is about, for those who look at it: said anew with every step", "012"],
	["foe#\\.(_cut_tick|_cut_at)([.].*)?", "where to head him off is looked up anew every few steps", "012"],
	["foe#\\..*\\._seed", "which of its three drawings a warning begins with", "0123"],
	["foe#\\.(z|vz)", "the end of a hop, a step sooner or later", "12"],
	["foe#\\.telegraphs#\\.pos\\.(x|y)", "a mark that goes with him: how he runs is read anew (World._read_hero)", "12"],
	["foe#\\.(state|st)", "what it begins next goes by what HE does, and his own swing began anew", "2"],
	["foe\\d+\\(slime\\)\\.(state|st)", "the end of its rest between two hops, a step sooner or later", "1"],
	["foe\\d+\\(monkey\\)\\.(state|lane_on)", "its banana is struck out of the air a step sooner or later", "1"],
	["foe#\\.no_token_until|world\\._last_token_at", "nobody attacks while the world eases in (READY)", "012"],
	["foe#\\.(spawn_delay|release_at|wake_r|wake_on|row|off_screen_t|_post_hp|_march_from|_march_phase|_drop_h|_drop_t)([.].*)?", "only for one that is still on its way or waits at its post", "012"],
	["foe#\\.banner_until", "the last .3 s of a banner that is gone; one that stands is held up again with the next step", "012"],
	["foe#\\.push\\.(x|y)", "a step more or less of a slide (slow motion is not kept)", "12"],
	["foe\\d+\\((sniper|slinger)\\)\\._(cross|side)", "the way it walks is chosen anew as it begins to walk", "12"],
	["foe#\\.no_flinch", "(crab, roller, roly) it gets up a step sooner or later", "1"],
	["foe#\\.(far_t|refused|_no_t)", "a step more or less out of its reach; it asks again as soon as the world has eased in", "12"],
	["foe#\\._arrived", "one that split off another never arrived: it stands there now as then", "012"],
	["foe#\\.thorn_r", "what of its body burns is worked out with every step of it", "0"],
	["foe#\\.thorn_(at|v)\\.(x|y)", "... and where to: it follows him", "012"],
	# -- looks --
	["foe#\\.(squash|_sq_vel|_sq_seen|draw_sq|draw_at|jitter|flash|_blink_t|_blink_b|_blink_frame|_reel|_reel_vel|hurt_dir|hurt_until|last_hit|_slide_frame|_slide|_moving|shake_kind|facing|_tone_on|_tone_key|_blink_on|_force_on|_solid_until|_kb_\\w+|_run_phase|_step_len|_ring_frame|_fx_ring_at|_fx_mark_at|_lj|_lstate|_lsince|_lrun_seen|_lmoved_at|_faced_at|_own_v|_own_n)([.].*)?",
		"the look of a blow or a step", "012"],
	["hero\\.(squash|_sq_vel|_sq_seen|jitter|_blink_\\w+|_tone_\\w+|_hold_on|_mercy_tone|_reel|_reel_vel|_stun_prev|_hurt_fwd|_hurt_len|_force_on|_hold_\\w+)([.].*)?", "the look of a blow he took", "012"],
	["hero\\.(z|vz|_launched|_kb_\\w+|_grav_k)", "a hop is over: he stands on the floor", "012"],
	["hero\\.(_face_prev|_ft_face|_reach_busy|_foot_rt)|hero\\.job\\.(_pop|_wind|_wind_v|_head_x|_took_back)", "the look of a step or a swing", "012"],
	["hero\\.vars\\.(prism_pulse|prism_count|perk_cue|prism_sfx_at)(\\..*)?", "when a chip last blinked, when a sound was last heard", "012"],
	["round\\.(round_show|_met|_phase_t|_save_t)([.#].*)?", "the show of the round's start; the next store", "012"],
	["extra\\..*", "nodes that draw something: what they stand for is in the keeps, and is compared there", "012"],
	["round\\.champ_ref", "(it is dead)", "012"],
	["hero\\.vars\\.growth\\.(mods_n|fx_frame|fx_n|cue_at)(\\..*)?", "what its levels were worked out for, its last sparks", "012"],
	["hero\\.vars\\.aloft([.#].*)?", "(Player.aloft) what was in the air was given back", "012"],
	["hero\\.vars\\.ls_stage|hero\\._ls_round", "life steal counts for this round alone: 0 healed is 0 healed", "012"],
	["hero\\._ls_t", "the second his life steal is counted by begins anew a step sooner or later", "12"],
	["hero\\._ls_show", "the +N over his head pops up a step sooner or later: he has the health already", "012"],
	["hero\\.stats\\._dirty", "worked out when it is next asked for", "012"],
	["round\\._clear_at", "of the round before: set anew when this one is won", "012"],
	["keep\\.roots\\.n", "(뿌리내리기) he has been standing for a step more or less", "12"],
	["keep\\.orbit\\.ang", "(회전 칼날) a step more or less of its round, when a round begins", "1"],
	["round\\.picks#\\.fit", "how a card was marked when it was offered", "012"],
	["world\\._graze_at", "seconds between two near misses that count: none while the world eases in", "012"],
	["hero\\.vars\\.prism_dice_last", "the last die, for the checks", "012"],
	["keep\\.(giant\\.gone|roots\\.(walked|stood)|perk_halt\\..*)", "px he walked since his last stop: he stands", "12"],
	["hero\\.job\\._block_len", "(knight) the wait that was running when it was last asked: his block is ready", "012"],
	["(hero|keep)\\.(vars\\.)?(growth\\.swings|swing_id|batter\\w+\\._back_until#?|perk_after\\..*|fisher_leg_fish\\._leg_fish_n)|round\\._round_combo", "a swing was just beginning, a skill is over with the leave", "1"],
	["foe#\\.(posted|_leash_t0|arrival|targetable)", "it was just leaving its post", "12"],
	["keep\\.(driver_roll\\.\\w+|runup\\.px|flash\\.px|driver_gear|archer\\._stand_t)|(mod\\.buff|chip)\\.driver_gear\\..*|chip\\.prism_runup\\.stacks", "how long and how far he has been running, how long he has stood: he stands", "12"],
	["keep\\.slip_out##", "(바나나 껍질) one that was still in the air comes straight down there, up to 26 px short of where it was thrown", "1"],
	["keep\\.coins(_out(#+)?(\\.#)?)?", "a coin that rolls to him is there a step sooner or later", "12"],
	["keep\\.tamer_\\w*dogs?#+", "a dog that was running sets out anew", "12"],
	["keep\\.magic_trick", "his trick is drawn when it is shown: the cast that begins anew shows it later", "1"],
	["foe#\\.(dmg|meta\\.hacker_weak)", "(바이러스) weakened anew by the first step: it is compared after that", "0"],
	["keep\\.plane", "(종이비행기) one that had just come down: what flies is folded in his hand again, and waits there for somebody to throw it at", "12"],
	["keep\\.boomerang#|chip\\.prism_boomerang\\.stacks", "(부메랑) the one that was in the air is in his hand again: he has not caught it", "12"],
	["keep\\.splash", "(물풍선) the one that was in the air is in his hand again", "12"],
	["hero\\.cloaked", "not drawn for a moment of a skill: it is over with the leave", "12"],
	["keep\\.(carp_guns#\\._(cool|blow)|snow#\\.x)", "a step more or less of what goes on by itself (half a second later it is the same again)", "1"],
	["keep\\.rocket", "(불꽃놀이) the rocket that was rising stands in the ground again: it has not burst yet", "2"],
	["mod\\.buff\\.prism_laststand\\..*", "worked out from his health with the next step", "0"],
	["keep\\.perk_prompt\\.\\w+([.#].*)?", "(즉답) the skill that came back is ready from now on", "12"],
	["stat\\.(aspd|move|dmg_mul)|(mod\\.buff|chip)\\.(perk_still|perk_escape|prism_roots)\\..*", "(what comes of standing still or of being in the red: he stands, and the warnings are gone)", "012"],
	# -- a pause (_rc_pause): only what is seen, on the clock that never stops --
	["(hero|foe#)\\.(draw_sq|draw_at|_reach_busy|_foot_rt|_blink_frame|_blend_t|_hurt_len|_hurt_fwd|_stun_prev|_solid_until|_slide_frame|_tele|_lj|_lstate|_lsince|_lrun_seen|_lmoved_at)([.].*)?|hero\\.vars\\.(prism_pulse|prism_sfx_at)(\\..*)?|round\\.round_show\\.events.*",
		"set when it is drawn or on the real clock", "3"],
	["round\\.(_kill_at\\.(x|y)|round_show\\._c_\\w+|_ghost_t)", "where the last enemy of the course before fell, what the page of its end said, and his leap home: set anew when a round is won", "3"],
	["hero\\.job\\.(_lead_id|_sk_ents.*)|keep\\.growth\\.boss\\.\\d+", "the number of an enemy or a node, not the thing", "3"],
	# -- it goes on from the same place, not in the same stride --
	["(hero|foe#)\\.at\\.(x|y)|foe#\\._guard\\.(x|y)|hero\\.facing|hero\\.aim\\.(x|y)", "one who was running stands, a swing carries him no further", "12"],
]

## A moment in the past is one like the other for these: it is over, he is ready.
## Variables of a job's or an enemy's own script that may differ: what it draws from, and what is left of a swing, a skill or an
## attack that is over (looked at one by one). What counts is in its keep(), and that is compared strictly.
## One that stands neither here nor in ALLOW is printed as CHECK NEW, not as a FAIL: whoever adds it decides — a picture goes here,
## anything else into the job's Player.keep / the kind's Enemy.keep.
const OWN: Dictionary = {
	&"archer": "_arrow _break_t _carry _lead_id _lead_pos _lead_v _node_ref _sk_dir _sk_paid _snap_t _stand_t _str _tip_live _tip_off _tip_v _tip_w _twang",
	&"axe": "_bx _by _cast_paid _from _grown _hot_from _hot_key _to _was_bow _was_el _was_ha",
	&"batter": "_fly _fly_seen _rest_from _rest_last _toss_from",
	&"boxer": "_fill _leg_i _rn_i _rn_more _rn_n _rn_t _sid",
	&"carp": "_bx _by _guns _made _nails _was_bow _was_el _was_ha",
	&"chain": "_acc_dur _acc_t0 _aim_a _aim_lock _ca _carry_a _carry_ab _carry_e _carry_eb _carry_live _carry_seen _cb _fly_b _fly_id _flying _hat_live _hat_o _hat_seen _hat_v _hit_a _hit_b _hs _lead _now _ph0 _raise0 _raise1 _raise_fall _reach _rh0 _ring _ring_i _slam_at _slam_d _swing _t_seen _touch _win_a0 _win_r0",
	&"cook": "_big_seen _caught _flip _fly _head_was _hop _puff _puff_v _sway _sway_v _up _warm",
	&"driver": "_bob _bob_v _car _car_grow _car_kx _car_spin _car_sq _car_tilt _catch _course _dir _from _gear _hits _kind _leg _mark_at _mark_n _nose _nose_v _pop _rides _riding _roll _run_over _set_spin _steer _steer_v _still_t _tail_k _to _up_t _way_now",
	&"fireman": "_dir _faced _grown _haul _jolt _saved _shoves _slack _slack_v _slammed _step _sweep_id _swept _ticks _vx _was_bow _was_el _was_ha",
	&"fisher": "_bend _bend_v _end _end_v _ln _ln_a _ln_at _ln_e _ln_from _ln_r _ln_t0 _ln_t1 _ln_t2 _out _saved _sway _sway_at _tip_at _up_dur _up_e _up_from _up_h _up_sid _up_t _up_to _w_was",
	&"hacker": "_leg_act _node_ref _pre_n _swing _w_n",
	&"mage": "_bolts _charge _form _push_at _rest_from _rest_last _sk_done _sk_to _tip_live _tip_off _tip_v _tip_w",
	&"magic": "_cast_id _casts _club_at _club_t _h_o _h_up _head_was _jolt_t _last _node_ref _puff _puff_v _sway _sway_v _thrown_t _toss_at _toss_t",
	&"medic": "_hp_was _lobs _rest_from _rest_last _stream _to _to_e _weak",
	&"ninja": "_band_a _band_b _eye_n _leg_seen _shade _sk_blink_t _sk_ents _sk_gap _sk_i _sk_last _sk_origin _sk_over _sk_pin _sk_pool _sk_sheathed _sk_side _star_t _step_i _sub_face _tail_a _tail_b",
	&"pirate": "_big_last _big_seq _chain_stop_rt _keg _keg_done _keg_to _lap _last_step _plume _rest_from _rest_last _rush_fx _s4_sid _sizzle_t _tmp_j",
	&"tamer": "_catch _disc _dogs _mark _mark_sid _steps _way",
	&"bomber": "_by _hb _hf _seen _turn _vb _vf",
	&"brute": "_drift _fist_b _fist_f _flip _hit_seen _side_now _stride _trod _walked _way _way_head _wide",
	&"charger": "_at _cs _down_at _fw _fx_t _glow _hd _hd_v _hf _hurt _ln _mid _pawed _plan_dir _plan_len _rot _seen _sn _sz _ta _ta_v _tilt",
	&"mite": "_seen _wob",
	&"mortar": "_down _flip _hit_seen _trod _way _way_head _kick_at",
	&"slinger": "_load _m",
	&"sniper": "_blown_at _cock _drop _hip _leg _m _mouth _saw _up _step",
	&"splitter": "_hurt _ln _lv _seen _wob",
	&"stalker": "_foot _hark _is _m _tail _step",
	&"band": "_hold _hopping _l_hx _l_hy _l_lean _l_mx _l_my _l_sq _low _step",
	&"bannerman": "_at_x _at_y _cloth _crowd _eyes _lead _lean _m _tie _top",
	&"bulb": "_dark_at _l_ax _l_ay _l_bx _l_by _l_give _l_head _l_lean _l_nod _step",
	&"cactus": "_fat _grown_t _lean _tall _tip _was",
	&"chick": "_crown _drawn_t _lid _lid_tip _tilt _lid_low",
	&"cloud": "_bit _own _rise _side _sway _sway_v",
	&"crab": "_act _big _big_v _eye _eye_v _high _lean _pose _seen _seen_at _shell _shell_v _small _small_v",
	&"drummer": "_arm_b _arm_f _even _free _ft_n _jolt _lift_from _look_w _nod _rock _side_on _sink _stride _tramp _u0 _knee _knee_f",
	&"eye": "_late_at",
	&"frog": "_flew _hit_seen _hung _hung_side _late_at _loll",
	&"gnat": "_belly _drawn_t _straw",
	&"grunt": "_dare _m _pot_a _pot_y _slip",
	&"healer": "_dt _l_back _l_down _l_tilt _l_up _l_x _l_y _sway _step",
	&"hen": "_drawn_t _perm _wag",
	&"knight": "_took",
	&"mole": "_arm _arm_to _arm_v _brow _brow_was _crumb _hat _hat_v _heave _hit_seen _plunged _out_at",
	&"monkey": "_ban _bound _feet _fist _late_at _p _touch _was",
	&"pigeon": "_drawn_t _neck",
	&"pinwheel": "_air _hit_seen _l_face _l_turn _l_x _l_y _was _puffed",
	&"roller": "_fx_t _head _head_v _mo _mx _my _seen _seen_at _was _hop",
	&"roly": "_hop _last_foot _seen _seen_at _twirl _was _went _yaw _yv",
	&"shaman": "_bend _duck _grip_x _hand _look_at _swing _tall _wob",
	&"shield": "_d_at _d_side _d_tip _knob _thud",
	&"slime": "_alt _arc _at _e _ev _hf _hurt _j _jv _rise _seen _vel _w _wv",
	&"sneezer": "_blew _hit_seen _hx _hy _late_at _nx _ny _swing _swing_v _swing_x",
	&"squid": "_fill_at _pools _px0 _way",
	&"sumo": "_arm_f _arm_n _even _ft_n _nod _rock _stride _tramp _was _whole _leg_up",
	&"thief": "_brow _cap_h _cap_v _due _flown _hang _hang_v _hang_x _heel_a _heel_b _hit_seen _late_at _late_dt _toe_a _toe_b",
	&"train": "_back _cap_t _fx_t _late_at _line _look_t _old",
	&"beaver": "_drag _hx _hy",
	&"copycat": "_at _cape _m _next _slip _seen",
	&"drum": "_flap _hold _l_back _m _tip",
	&"fox": "_flap _sway",
	&"mop": "_hand _wet",
	&"porcupine": "_wag",
	&"spider": "_bob _hat _web",
	&"tape": "_arm _belly _wall",
}

const OVER := "(ready_at|until|_until|next|_block_at|sumo_free)$"

## Pictures, joints, what is worked out anew every step, and what only points at something else.
## (mo: what makes it move, Gait; pop_frame: when it was last squashed; rev: the numbers may have changed)
const SKIP: Array[StringName] = [&"mo", &"pop_frame", &"rev", &"pose", &"j", &"world", &"player", &"p", &"fx", &"cam", &"ents", &"script", &"_cache", &"anim_time",
	&"run_phase", &"_ft_body", &"_ft_rx", &"_ft_hold", &"_reach_k", &"_reach_rt", &"_reach_r", &"_leg_run", &"_ph_legs", &"_start_t", &"_skid_t",
	&"_turn_t", &"_hurt_t", &"_walk", &"born", &"_hooks", &"_sfx_at", &"_leg_clip", &"_gait_was", &"mods", &"buffs", &"_next_expiry", &"base", &"clips"]

var _w: World
var _p: Player
var _d: Director
var _ok := 0
var _fail := 0
var _seen := {}                      # what differed and may: pattern -> how often
var _bad := {}                       # what differed and may not: path without numbers -> [how often, an example]
var _objs := {}
var _later := 0
var _border := 0
var _recast := false                 # his skill is cast again: it aims at who is there now


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _main() -> void:
	if not G.args.has("savetest"):
		print("CHECK FAIL resume | needs --savetest and a HOME of its own")
		print("CHECK_SUM resume ok=0 fail=1")
		get_tree().quit()
		return
	_w = G.world
	_p = _w.player
	_d = _w.director
	G.new_seed() if G.seed_base == 0 else null
	for part in String(G.args.get("rc", "jobs")).split(",", false):
		await call("_rc_" + part)
	for k: String in _bad:
		_yes("diff", "%s: %d times, e.g. %s" % [k, _bad[k][0], _bad[k][1]], false)
	for k: String in _new:
		print("CHECK NEW  %s   %s" % [k, _new[k]])
	if G.args.has("rc-all"):
		for k: String in _seen:
			print("CHECK may  | %s (%d)" % [k, _seen[k]])
	if _later > 0:
		_yes("resume", "the same half a second later in %d of %d (else an edge: see _twins)" % [_later - _border, _later], _border <= maxi(1, _later / 12))
	print("CHECK_SUM resume ok=%d fail=%d new=%d" % [_ok, _fail, _new.size()])
	get_tree().quit()


func _yes(id: String, what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("rc-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", id, what])


# --- driving it ------------------------------------------------------------------------------------------

## The world by hand, step by step: no frame of the engine in between, so both ways see the same.
func _go(n: int = 1) -> void:
	for i in n:
		G.bot_node._process(STEP)
		_w._step(STEP)


func _run(job: StringName, stage: int, grant: String = "", form: String = "", slot: int = 0) -> void:
	G.ui.go_title()
	Save.use_slot(slot)                          # (0: it stays where the home page has turned to)
	G.args["grant"] = grant
	if form != "":
		G.args["form"] = form
	_d.start_job = job
	_d.start_stage = stage
	_d.start_run()
	_w.set_process(false)
	_w.time_scale = 1.0
	G.bot_node.set("_idle", false)
	for i in 1200:
		if _d.phase == Director.Phase.FIGHT:
			break
		_go()


## Play until `when` is true in a fight (false = it never was).
func _until(when: Callable, sec: float = 14.0) -> bool:
	for i in int(sec / STEP):
		_go()
		if i % 400 == 399:
			await get_tree().process_frame       # (what was freed goes)
		if _p.hp < _p.max_hp * 0.35 and not _p.dead:
			_p.hp = _p.max_hp * 0.8
		if i % 90 == 89:                         # (his skills come round quickly: it is them we wait for)
			_p.cd_skill.reset()
			_p.cd_sub.reset()
		if _p.dead:
			return false
		if _d.phase == Director.Phase.FIGHT and _d.can_save() and _w.alive_count() > 0 and when.call():
			return true
	return false


func _leave() -> Dictionary:
	_d.save_on_leave()
	Save._load_run()                             # what is really on the disk
	return Save.run.duplicate(true)


func _back(run: Dictionary) -> bool:
	_d.to_title()
	Save.run = run.duplicate(true)
	var ok := _d.resume_run()
	G.ui._resume_t = -1.0                        # (the world eases in: that is looked at in _rc_pause)
	for e in _w.enemies:
		e.set_meta(&"rc_old", true)
	_w.time_scale = 1.0
	return ok


## Nobody starts anything new, so that two ways of the same fight stay comparable: his thumb rests, he sees nobody to strike, no
## enemy gets a turn. What was on its way goes on.
func _quiet() -> void:
	G.bot_node.set("_idle", true)
	Pad.reset()
	for e in _w.enemies:
		e.set_meta(&"rc_old", true)
		if e.targetable:
			e.set_meta(&"rc_seen", true)
			e.targetable = false
		e.no_token_until = 1.0e9


## What decides how long a blow holds the picture is not saved, and part of it goes by the real clock: a frame of hit-stop more or
## less after a return is no harm, but here the two courses are to be the same.
func _even() -> void:
	Feel._frame_rt = -9.0
	Feel._kill_rt = -9.0
	Feel._buzz_rt = -9.0
	Feel._multi_t = -9.0
	Feel._multi_n = 0
	Feel._shave_t = -9.0
	_w._stop_pool = World.STOP_BUDGET
	# what the enemies read of his running begins anew after a return (his thumb is off the glass then): who only waits for him to
	# stand still sees it a few steps sooner
	_w.hero_v = Vector2.ZERO
	_w.hero_w = 0.0
	_w._w_now = 0.0
	_w._w_long = 0.0


func _seen_again() -> void:
	for e in _w.enemies:
		if e.has_meta(&"rc_seen"):
			e.targetable = true
			e.remove_meta(&"rc_seen")


# --- the moments --------------------------------------------------------------------------------------------

func _strikes() -> Array:
	return _p.act.get("strikes", [_p._strike_f])


## Seconds until what he is doing strikes for the first time.
func _to_strike() -> float:
	return (float(_strikes().min()) - _p.act_frac()) * _p.act_dur if not _strikes().is_empty() else INF


func _in_skill() -> bool:
	return _p.acting() and (_p.act.get("kind", &"") == &"skill" or _p.act.get("kind", &"") == &"sub")


func _moment(id: String) -> bool:
	match id:
		"swing": return _p.acting() and _p.act.get("kind", &"") == &"basic" and _p.act_frac() > 0.1 and _to_strike() > 2.5 * STEP
		"windup": return _in_skill() and _p.act_frac() > 0.05 and FightSave._unstruck(_p) != &"" and _to_strike() > 2.5 * STEP
		"between": return _in_skill() and _p.act_frac() > 0.05 and FightSave._unstruck(_p) == &""
		"aloft": return (_p.vars.get(&"aloft", []) as Array).any(func(a: Array) -> bool: return float(a[1]) > G.t + 0.05)
		"still": return not _p.acting() and _w.telegraphs.is_empty() and _w._slow.is_empty() and _w._timers.is_empty() and _w.rings.is_empty() \
			and _w.projectiles.all(func(x: Projectile) -> bool: return x.dead) and _w.enemies.all(func(e: Enemy) -> bool: return e.dead or not (e.airborne() or e.token or e.lane_on or e.mid_attack() or e.stun_t > 0.0)) \
			and _on_its_way() == 0
		"calm": return not _in_skill() and _p.owed(&"skill") + _p.owed(&"sub") == 0.0
		"warned": return _w.telegraphs.size() >= 2 and _w.alive_count() >= 3
	return true


## What goes on by itself, whatever he does, and is lost when the run is left, as is all that flies: (목수) a nail of his launchers,
## (조련사) a dog in the middle of its leap or its bite, which then sets out anew.
func _on_its_way() -> int:
	var nails: Variant = _p.job.get(&"_nails")
	var n: int = (nails as Node2D).call(&"count") if is_instance_valid(nails) else 0
	for dog: Variant in _p.job.get(&"_dogs") if _p.job.id == &"tamer" else []:
		if is_instance_valid(dog) and int(dog.mode) >= Dog.M.LEAP:
			n += 1
	return n


func _rc_jobs() -> void:
	var jobs := String(G.args.get("rc-jobs", String(G.args.get("job", "knight")))).split(",", false)
	var prisms: Array = Prisms.LIST.map(func(c: Dictionary) -> String: return "prism:%s" % c.id)
	var rules: Array = Deck.cards().filter(func(c: Dictionary) -> bool: return c.has("perk")).map(func(c: Dictionary) -> String: return "stat:%s:2" % c.id)
	var all := JobDB.playable()
	for name: String in jobs:
		var no := all.find(StringName(name))
		for form: String in ["", "ice", "bolt", "fire"] if name == "mage" else ["", "awake"]:
			var awake := form != ""
			# every prism, rule and legacy has its turn over the jobs
			var at := no * 2 + (1 if awake else 0)
			var grant := PackedStringArray()
			for k in 3:
				grant.append(prisms[(at * 3 + k) % prisms.size()])
				grant.append(rules[(at * 3 + k) % rules.size()])
			grant.append("legacy:%s:%s" % _legacy_of(all, no, at))
			var id := "%s%s" % [name, " " + form if awake else ""]
			_run(StringName(name), 14 + no % 5 if awake else 8, ",".join(grant), form if name == "mage" and awake else "")
			_yes(id, "the fight begins", _d.phase == Director.Phase.FIGHT)
			_w.hazard_pool(Vector2(200.0, -200.0), 50.0, 90.0, 1.0)     # (no enemy of 0.9 leaves a red puddle; it has to be there again)
			for m: String in ["swing", "windup", "between", "aloft", "warned"]:
				if await _until(_moment.bind(m), 9.0):
					await _twins("%s %s" % [id, m])
				elif _p.dead:
					break
			if not _p.dead and await _until(_moment.bind("calm"), 6.0) and _settle():
				await _twins("%s still" % id)
			await _five("%s five" % id)


## It comes down before the first moment of a return is over, in which nothing hurts him (FightSave.SAFE).
func _due(t: Telegraph) -> bool:
	return not t.fired and t.dur - t.t < FightSave.SAFE + 2.0 * STEP


## Every kind that fights in the rounds, a crowd of it alone. (What it must not lose stands in its KEPT; see OWN.)
func _rc_foes() -> void:
	var kinds: Array = EnemyDB.DATA.keys().filter(func(k: StringName) -> bool: return EnemyDB.exists(k) and not EnemyDB.DATA[k].get("boss", false))
	var from := int(G.args.get("rc-from", "0"))
	for kind: StringName in kinds.slice(from, from + int(G.args.get("rc-n", "99"))):
		if G.args.has("rc-kinds") and not String(kind) in String(G.args["rc-kinds"]).split(","):
			continue
		var id := "foe %s" % kind
		G.args["only"] = String(kind)
		_run(&"knight", 14)
		_yes(id, "it stands there", _w.enemies.any(func(e: Enemy) -> bool: return not e.dead and e.kind == kind))
		var been := {}
		for i in 6:                              # (in as many of its states as come)
			if not await _until(func() -> bool: return not _w.telegraphs.any(_due) and _w.enemies.any(func(e: Enemy) -> bool:
					return not e.dead and e.arrival == &"" and not e.posted and e.state != &"spawn" and not been.has(e.state)), 6.0):
				break
			for e in _w.enemies:
				if not e.dead and e.arrival == &"" and not e.posted:
					been[e.state] = true
			await _twins("%s %s" % [id, "+".join(been.keys())])
		if not _p.dead and await _until(_moment.bind("calm"), 6.0) and _settle():
			await _twins("%s still" % id)
	G.args.erase("only")


# --- every attack, halfway ---------------------------------------------------------------------------------------

const WINDS := 7                     # so many moments of a kind at most ...
const WAIT := 11.0                   # ... and seconds to wait for a new one


func _rc_winds() -> void:
	var kinds: Array = EnemyDB.DATA.keys().filter(func(k: StringName) -> bool: return EnemyDB.exists(k) and not EnemyDB.DATA[k].get("boss", false))
	var from := int(G.args.get("rc-from", "0"))
	for kind: StringName in kinds.slice(from, from + int(G.args.get("rc-n", "99"))):
		if G.args.has("rc-kinds") and not String(kind) in String(G.args["rc-kinds"]).split(","):
			continue
		G.args["only"] = String(kind)
		_run(&"knight", 14)
		_d.picks.assign(_d.picks.filter(func(rec: Dictionary) -> bool: return String(rec.id).begins_with("awaken") or String(rec.id).begins_with("job:")))
		if not _back(_leave()):                   # (without a card: what one of them throws would knock an enemy out of what is looked at here)
			_yes("wind %s" % kind, "a run without a card is taken up", false)
		G.bot_node.set("_idle", true)
		Pad.reset()
		_p.job.combo_len = 0                      # (he does not strike)
		var been := {}
		for i in WINDS:
			var what := await _halfway(kind, been)
			if what == "":
				break
			been[what] = true
			await _taken("wind %s %s" % [kind, what], kind)
		_yes("wind %s" % kind, "it attacked", not been.is_empty())
		if G.args.has("rc-all"):
			print("   ", kind, ": ", ", ".join(been.keys()))
		if kind in LED:
			await _led(kind)
	G.args.erase("only")


## Who aims ahead of somebody who runs (Telegraph.lead).
const LED: Array[StringName] = [&"slinger", &"sniper", &"mole"]

## He leaves RUNNING, with such a warning ahead of him. When it goes on he stands there: the warning swings over to him, it does not jump.
func _led(kind: StringName) -> void:
	for i in int(WAIT / STEP):
		var off := _p.position - Cfg.ARENA.get_center()
		Pad.bot_stick = (off.orthogonal() + off * clampf((190.0 - off.length()) / 60.0, -1.0, 1.0)).normalized()
		Pad.stick = Pad.bot_stick
		_go()
		if i % 400 == 399:
			await get_tree().process_frame
		_p.hp = _p.max_hp
		if _d.phase != Director.Phase.FIGHT or not _d.can_save():
			continue
		for t in _w.telegraphs:
			if t.by != kind or t.lead <= 0.0 or t.cancelled or absf(t.t / t.track_until - 0.7) > 0.06:
				continue
			var far := t.pos.distance_to(_p.position) if t.track_mode == 1 else rad_to_deg(absf(t.dir.angle_to(_p.position - t.pos)))
			if far < (50.0 if t.track_mode == 1 else 12.0):
				continue
			var no := _w.telegraphs.find(t)
			_back(_leave())
			Pad.reset()
			_yes("wind %s running" % kind, "the warning ahead of him is there again", no < _w.telegraphs.size() and _w.telegraphs[no].by == kind and _w.telegraphs[no].pos.distance_to(t.pos) < 0.5)
			_go()
			var n := _w.telegraphs[no]
			var moved := n.pos.distance_to(t.pos) if t.track_mode == 1 else rad_to_deg(absf(n.dir.angle_to(t.dir)))
			var most := World.SLIDE * STEP if t.track_mode == 1 else rad_to_deg(World.SWING * STEP)
			_yes("wind %s running" % kind, "it lay %.0f %s ahead of him and goes %.1f in the first step (%.1f at most)" % [far, "px" if t.track_mode == 1 else "degrees", moved, most], moved <= most + 0.1)
			return
	_yes("wind %s running" % kind, "it aimed ahead of him", false)


## The world goes on until one of this kind is in the middle of something it has not been left in yet ("" = nothing new comes).
func _halfway(kind: StringName, been: Dictionary) -> String:
	for i in int(WAIT / STEP):
		_go()
		if i % 400 == 399:
			await get_tree().process_frame
		_p.hp = _p.max_hp
		if _d.phase != Director.Phase.FIGHT or not _d.can_save():
			continue
		if i % 300 == 299 and kind == &"bannerman":                        # (it only strikes who stands in its face)
			_p.position = Mx.clamp_to_rect(_w.nearest_enemy(_p.position, 2000.0).position + Vector2(0.0, 30.0), Cfg.ARENA, 40.0)
		if i % 60 == 59 and (kind == &"cactus" or kind == &"healer"):      # (one answers blows; the other heals who has been struck)
			var e := _w.nearest_enemy(_p.position, 2000.0)
			if e != null:
				var h := Hit.make(&"proc", 1.0)
				h.origin = _p.position
				e.apply_hit(h)
		for e in _w.enemies:
			if e.dead or e.posted or e.state == &"spawn" or e.kind != kind:
				continue
			for t in e.telegraphs:
				if not t.fired and absf(t.frac() - 0.5) < 0.06:
					var what := "%s: %s of %d" % [e.state, Telegraph.Shape.keys()[t.shape].to_lower(), int(maxf(t.r if t.shape != Telegraph.Shape.STRIP else t.width, 1.0))]
					if not been.has(what):
						return what
			if e.lane_on and e.st > 0.1 and not been.has("%s: its lane" % e.state):
				return "%s: its lane" % e.state
			if e.token and e.state != &"idle" and e.telegraphs.is_empty() and e.st > 0.1 and not been.has("%s: between" % e.state):
				return "%s: between" % e.state
		for t in _w.telegraphs:
			if not t.fired and not t.cancelled and (t.owner == null or not t in t.owner.telegraphs) and absf(t.frac() - 0.5) < 0.06 and not been.has("what falls"):
				return "what falls"
		if not been.has("a shot") and _w.projectiles.any(func(x: Projectile) -> bool: return x.team == 1 and not x.dead and not x.lob and x.age > 0.15):
			return "a shot"
		if not been.has("a ring") and _w.rings.any(func(r: Dictionary) -> bool: return not r.done and float(r.r) > 40.0):
			return "a ring"
	return ""


## The same second and a half twice from here, the hero standing still: once it just goes on, once it is left and taken up again.
func _taken(id: String, kind: StringName) -> void:
	var air := _warned()
	var ticks := G.ticks
	var run := _leave()
	_alone()
	var a := _blows()
	await get_tree().process_frame
	_yes(id, "the run is taken up again", _back(run))
	var there := _warned()
	_yes(id, "every warning is there again, as full as it was (%s, was %s)" % [there, air], str(there) == str(air))
	for e in _w.enemies:
		e._own_n += ticks - G.ticks
	G.ticks = ticks                              # (bodies take turns by it, which looks round when: Enemy.RING_EVERY)
	_alone()
	var b := _blows()
	var n := mini(a.size(), b.size())
	var off := 0.0
	var same := a.size() == b.size()
	for i in n:
		same = same and a[i][1] == b[i][1]
		off = maxf(off, absf(float(a[i][0]) - float(b[i][0])))
	_yes(id, "the same blows (%s, never left: %s)" % [b, a], same)
	_yes(id, "... at the same moments (%.3f s off at most)" % off, off <= BLOW_TOL)
	for e in _w.enemies:
		e.no_token_until = 0.0
	G.bot_node.set("_idle", true)
	await get_tree().process_frame


## Only what is under way goes on: who has a turn and has not begun with it gives it back.
func _alone() -> void:
	_quiet()
	_seen_again()
	_even()
	_p.job.combo_len = 0
	for e in _w.enemies:
		e._cut_tick = -99                         # (what is looked up every few steps is looked up now)
		e._slide_frame = -99
		if e.state == &"idle":
			e.release_token()


## The warnings on the ground: whose, where, how far.
func _warned() -> Array:
	var out: Array = []
	for t in _w.telegraphs:
		if not t.fired and not t.cancelled:
			out.append("%s %d %.0f %.0f %.2f/%.2f" % [t.by, t.shape, t.pos.x, t.pos.y, t.t, t.dur])
	return out


## What comes of the attacks that are under way, in the next second and a half: [seconds from now, what], by what it is.
func _blows() -> Array:
	var out: Array = []
	var t0 := G.t
	var gone := {}
	for t in _w.telegraphs:
		if t.fired:
			gone[t] = true
	var at_it := {}
	var no := {}
	for e in _w.enemies:
		if not e.dead:
			no[e] = no.size()
		if not e.dead and e.state != &"idle" and (e.mid_attack() or e.token):
			at_it[e] = e.state
	_p.on(&"hurt", func(h: Hit) -> void: out.append([snappedf(G.t - t0, 0.001), "he is hit for %.1f" % h.amount]), &"winds")
	while G.t - t0 < 1.5:
		_go()
		_p.hp = _p.max_hp
		for t in _w.telegraphs:
			if t.fired and not gone.has(t):
				gone[t] = true
				out.append([snappedf(G.t - t0, 0.001), "%s goes off" % t.by])
		for e: Enemy in at_it.keys():
			if not is_instance_valid(e) or e.dead:
				at_it.erase(e)
			elif e.state != at_it[e]:
				at_it[e] = e.state
				out.append([snappedf(G.t - t0, 0.001), "%d is at %s" % [no[e], e.state]])
				if e.state == &"idle":
					at_it.erase(e)               # (what it does with its time after that is its own affair)
	_p.off_owner(&"winds")
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[1] < y[1] if x[1] != y[1] else x[0] < y[0])
	return out


## Nobody starts anything new until everything that was on its way is over.
func _settle() -> bool:
	_quiet()
	for i in 900:                                 # (목수: two launchers side by side stop only when their time is over)
		if _moment("still"):
			return true
		_go()
	return false


func _legacy_of(all: Array[StringName], no: int, at: int) -> Array:
	var other: StringName = all[(no + 1 + at % (all.size() - 1)) % all.size()]
	var list: Array = JobDB.proto(other).legacies()
	return [other, list[at % list.size()].id]


var _left_at := INF


## The same fight twice from here: once it just goes on, once it is left and taken up again.
func _twins(id: String) -> void:
	var settled := _moment("still")
	_seen_again()
	var was := _snap()
	# what a skill of his did not come to do comes back as a share of its wait; one that had not begun to strike is cast again
	var again := FightSave._unstruck(_p)
	_recast = again != &""
	var waits := [maxf(0.0, _p.cd_skill.left() - (0.0 if again == &"skill" else _p.owed(&"skill") * _p.cd_skill.total)),
		maxf(0.0, _p.cd_sub.left() - (0.0 if again == &"sub" else _p.owed(&"sub") * _p.cd_sub.total))]
	var run := _leave()
	_quiet()
	_even()
	_left_at = G.t                               # (a pool that spreads after this fell from what was in the air: that is gone)
	_go()
	while _w.frozen:                             # (a run left in the middle of a hit-stop goes on after it)
		_go()
	var a1 := _snap()
	_go(LATER - 1)
	var a2 := _snap()
	var on := _d.phase == Director.Phase.FIGHT and not _p.dead
	await get_tree().process_frame
	_yes(id, "the run is taken up again", _back(run))
	for i in 2:
		var cd: Cooldown = [_p.cd_skill, _p.cd_sub][i]
		_yes(id, "the wait of his %s skill: %.3f, wanted %.3f" % [["first", "second"][i], cd.left(), waits[i]], absf(cd.left() - waits[i]) < TOL)
	var now := _snap()
	_same(id + " at once", was, now, 0)
	_quiet()
	_even()
	_left_at = G.t
	_go()
	while _w.frozen:                             # (as above: what the fight before left of a hit-stop)
		_go()
	if was["hero.swing_id"] == a1["hero.swing_id"]:          # (else a swing began in that very step: it is counted there and not here)
		_same(id + " a step later", a1, _snap(), 1)
	_go(LATER - 1)
	if on and settled and not _w.pools.any(func(q: Dictionary) -> bool: return _p.position.distance_to(q.pos) < float(q.r) + 40.0):   # (it does not bite him at first)
		var b2 := _snap()
		_later += 1
		# not the same fight any more, and all that follows differs: he struck a step sooner or later (somebody stood right at the edge
		# of his reach); time held its breath in one of them (missed by a hair); a boomerang that was in the air had been caught in one
		# (the same swing begun a few steps later shows in the time of his last blow alone)
		var struck := absf(float(a2["hero.combo_until"]) - float(a2._t) - float(b2["hero.combo_until"]) + float(b2._t)) > 1.5 * STEP
		var edge := "a swing" if a2["hero.swing_id"] != b2["hero.swing_id"] or struck else "a slow moment" if absf(float(a2._t) - float(b2._t)) > 1.5 * STEP \
			else "a boomerang" if str(a2.get("chip.prism_boomerang.stacks")) != str(b2.get("chip.prism_boomerang.stacks")) else ""
		if edge == "":
			_same(id + " half a second later", a2, b2, 2)
		else:
			_border += 1
			print("   edge ", id, ": ", edge)
	_left_at = INF
	_seen_again()
	for e in _w.enemies:
		e.no_token_until = 0.0
	G.bot_node.set("_idle", false)
	await get_tree().process_frame


## Left five times, at once and with a third of a second between: he never has more than if he had stayed.
func _five(id: String) -> void:
	if not await _until(_moment.bind("calm"), 6.0) or not _settle():
		return
	_seen_again()
	_p.shield = maxf(_p.shield, 7.5)
	_p.cd_skill.start(9.0)
	_w.pools.clear()                  # (he may stand in one, and nothing hurts him in the moment after a return)
	var run := _leave()
	_pass(101)
	var stay := _worth()
	_back(run)
	for i in 5:
		_back(_leave())
	for i in 5:
		_pass(20)
		_back(_leave())
	_pass(1)
	var left := _worth()
	for k: String in stay:
		_yes(id, "%s: stayed %.3f, left ten times %.3f" % [k, stay[k], left[k]], absf(left[k] - stay[k]) < 0.05)
	G.bot_node.set("_idle", false)
	await get_tree().process_frame


## `n` steps of the world's own clock (a hit-stop holds it, and is not kept), nobody starting anything (also who arrives meanwhile).
func _pass(n: int) -> void:
	for i in n:
		_quiet()
		_go()
		while _w.frozen:
			_go()


func _worth() -> Dictionary:
	return {"health": _p.hp, "shield": _p.shield, "skill wait": _p.cd_skill.left(), "second wait": _p.cd_sub.left(), "enemies": float(_w.alive_count()),
		"round clock": _d.stage_time, "attack": _p.stats.get_stat(&"dmg_mul"), "speed": _p.stats.get_stat(&"aspd")}


# --- leaving between two fights --------------------------------------------------------------------------------

## Left in the clear beat, on the card screen, at the face-off, in the awakening: what he has when the next fight begins is what he
## has when he had stayed (his waits run on through the clear beat and the face-off), five leaves in a row change nothing, and the
## cards on the table are the same ones.
func _rc_between() -> void:
	G.ui_rounds = true                           # (the bot takes its cards without a screen)
	for at: Array in [["clear", 9], ["cards", 8], ["face-off", 8], ["awakening", 12]]:
		var id := "between %s" % at[0]
		_run(&"knight", int(at[1]), "stat:shell:2,prism:headstart,prism:barrier")
		await _until(_moment.bind("calm"))
		_p.hp = _p.max_hp * 0.5
		for e in _w.enemies.duplicate():
			if not e.dead:
				e.affix = &""
				e.die(null)
		_d.wave = _d.waves
		G.args.erase("autopick")                 # (the cards stay on the table until they are taken by hand)
		_quiet()
		var there := func() -> bool:
			match at[0]:
				"clear": return _d.phase == Director.Phase.CLEAR and _d._phase_t > 0.3
				"cards": return _d.phase == Director.Phase.AUGMENT
				"face-off": return _d.phase == Director.Phase.INTRO and _d._hold and _d.stage == int(at[1]) + 1
			return _d.phase == Director.Phase.INTRO and _d.form.is_empty() and not _p.awakened
		var reached := await _on_to(there)
		_yes(id, "it is reached", reached)
		_p.shield = 33.0
		_p.cd_skill.start(12.0)
		_p.cd_sub.start(11.0)
		if at[0] != "clear":
			_d._checkpoint(_d.stage, _d._picked, _d._hand if at[0] == "cards" else [])     # (as if he had come here with that)
		var hand := str(_d._hand.map(func(c: Dictionary) -> Variant: return c.id)) if at[0] == "cards" else ""
		var run := _leave()
		await _on_to(_fighting)
		var stay := _worth()
		_back(run)
		for i in 5:
			_back(_leave())
		if at[0] == "cards":
			_yes(id, "the same cards", str(_d._hand.map(func(c: Dictionary) -> Variant: return c.id)) == hand)
		await _on_to(_fighting)
		var left := _worth()
		for k: String in stay:
			var good := absf(left[k] - stay[k]) < 0.08
			if k == "health":
				good = left[k] <= stay[k] + HP_TOL
			_yes(id, "%s: stayed %.3f, left six times %.3f" % [k, stay[k], left[k]], good)
		G.args["autopick"] = "0.05"
	await _marching()


## Left while a group walks in from outside: it goes on at the pace it had, it does not set out anew.
func _marching() -> void:
	_run(&"knight", 9)
	var pace := func() -> Array:
		return _w.enemies.filter(func(e: Enemy) -> bool: return e.posted and e.arrival == &"walk" and G.ticks - e._own_n <= 1 and e._own_v.length() > 100.0)
	var came := await _until(func() -> bool: return pace.call().size() >= 2, 40.0)
	_yes("between marching", "somebody walks in", came)
	if not came:
		return
	var was: Array = _w.enemies.filter(func(e: Enemy) -> bool: return not e.dead).map(func(e: Enemy) -> Array: return [e in pace.call(), e.position, e._own_v])
	_back(_leave())
	_go()
	for i in was.size():
		if was[i][0]:
			var px := _w.enemies[i].position.distance_to(was[i][1])
			var want := (was[i][2] as Vector2).length() * STEP
			_yes("between marching", "%s goes on by %.2f px in the first step (its pace: %.2f)" % [_w.enemies[i].kind, px, want], px > want * 0.85)


func _fighting() -> bool:
	return _d.phase == Director.Phase.FIGHT


## The world goes on (cards are taken: the first one) until `there`.
func _on_to(there: Callable) -> bool:
	for i in 1500:
		if there.call():
			return true
		if _d.phase == Director.Phase.AUGMENT:
			await get_tree().process_frame
			_d._auto_resolve()
			_quiet()
		_go()
	return false


# --- the pause -----------------------------------------------------------------------------------------------

## One course (a fight, its clear beat, the cards, the awakening or not, the next face-off, the next fight) played twice by the same
## thumb: once straight on, once stopped at every kind of moment, by the button, by a call that comes in and by the back key. While
## it stands NOTHING moves; and half a second after each stop, and at the end, everything is where it is in the course that was never
## stopped. (The world eases in over some tenths of a second after a pause: that ramp is looked at by itself, and left out here.)
const MOMENTS: Array[String] = ["fight", "skill", "strikes", "hit-stop", "warned", "air", "hurt", "slow", "clear", "cards", "awakening", "face-off", "next fight"]


func _rc_pause() -> void:
	G.ui_rounds = true
	var way := 0
	var been := {}
	for at: Array in [["knight", 8, "prism:orbit,prism:bomb"], ["archer", 12, "prism:bird"], ["cook", 9, "legacy:fireman:jet"], ["ninja", 11, "prism:twin"]]:
		var id := "pause %s" % at[0]
		G.bot_node.process_mode = Node.PROCESS_MODE_INHERIT
		_run(StringName(at[0]), at[1], at[2])
		var run := _leave()                      # (both courses begin with this one: the cards are dealt anew for every run)
		for i in 2:
			await _course(run, {}, 0)            # (for nothing: what a run leaves behind is then the same for both)
		var on := await _course(run, {}, 0)
		var cut := await _course(run, on, way)
		way += 1
		for m: String in on:
			been[m] = true
			_yes("%s %s" % [id, m], "while it stands nothing moves", cut[m].stood == "" if cut.has(m) else false)
			if cut.has(m) and cut[m].stood != "":
				print("   ", cut[m].stood)
			if cut.has(m) and on[m].has("later") and cut[m].has("later"):
				_same("%s %s" % [id, m], on[m].later, cut[m].later, 3)
	_yes("pause", "stopped at every kind of moment (not at: %s)" % str(MOMENTS.filter(func(m: String) -> bool: return not been.has(m))), been.size() == MOMENTS.size())
	_ease_in()


## `stops` = {}: straight on; it says at which step each kind of moment came. Else it is stopped at those steps.
func _course(run: Dictionary, stops: Dictionary, way: int) -> Dictionary:
	G.bot_node.process_mode = Node.PROCESS_MODE_DISABLED
	Pad.reset()
	Pad.stick = Vector2.ZERO
	_back(run.duplicate(true))
	G.bot_node.set("_idle", true)
	G.args.erase("autopick")
	for r: RandomNumberGenerator in [G.rng, _d.rng, _d.deck.rng]:
		r.seed = 5
	G.rt = 5000.0
	G.frame = 0
	G.ticks = 0
	# what the last run left: nothing of it matters to a run, but it would make the two courses differ
	_even()
	_w.hitstop = 0.0
	_p._foot_rt = -9.0
	for k in ["swing_id", "cast_id", "_act_serial", "combo_until", "_ls_t", "_ls_show", "_ls_healed", "_ls_round", "_regen_acc", "combo_hits"]:
		_p.set(k, 0)
	_p.connected_swing = -1
	for e in _w.enemies:
		e.seed_id = 77 + _w.enemies.find(e)
	var out := {}
	var looks := {}
	var ended := false
	for i in 2600:
		for m in MOMENTS:
			if stops.is_empty() and not out.has(m) and _pausable(m, i):
				out[m] = {"step": i}
			elif stops.has(m) and stops[m].step == i:
				out[m] = {"step": i, "stood": await _stand(way + MOMENTS.find(m))}
			if out.has(m) and i == int(out[m].step) + 30:
				out[m]["later"] = _snap()
		if out.has("next fight") and i > int(out["next fight"].step) + 31:
			break
		if _d.phase == Director.Phase.FIGHT and i > 420 and not ended:
			ended = true
			_d.wave = _d.waves
			for e in _w.enemies.duplicate():
				if not e.dead:
					e.affix = &""
					e.die(null)
		if _d.phase == Director.Phase.AUGMENT:
			if out.has("cards") and i < int(out["cards"].step) + 6:
				pass
			else:
				_d._auto_resolve()
		_thumb(i)
		_w._step(STEP)
		if _p.hp < _p.max_hp * 0.5 and not _p.dead:
			_p.hp = _p.max_hp
	G.bot_node.process_mode = Node.PROCESS_MODE_INHERIT
	G.args["autopick"] = "0.05"
	return out


func _pausable(m: String, i: int) -> bool:
	var fight := _d.phase == Director.Phase.FIGHT
	match m:
		"fight": return fight and i > 60
		"skill": return fight and _moment("windup")
		"strikes": return fight and _moment("between")
		"hit-stop": return fight and _w.hitstop > 0.03
		"warned": return fight and not _w.telegraphs.is_empty()
		"air": return fight and not _w.projectiles.is_empty()
		"hurt": return fight and _p.is_invuln() and _p.push != Vector2.ZERO
		"slow": return not _w._slow.is_empty()
		"clear": return _d.phase == Director.Phase.CLEAR and _d._phase_t > 0.3
		"cards": return _d.phase == Director.Phase.AUGMENT
		"awakening": return _d.phase == Director.Phase.INTRO and _d.form.is_empty() and _d._phase_t > -1.5
		"face-off": return _d.phase == Director.Phase.INTRO and _d._hold and not _d.form.is_empty() and i > 420
		"next fight": return fight and i > 421 and _d.stage_time < 1.0
	return false


## A thumb that knows only the world: towards the nearest enemy, now and then away from it, a skill now and then.
func _thumb(i: int) -> void:
	var e := _w.nearest_enemy(_p.position, 2000.0)
	var v := Vector2.ZERO if e == null or _d.phase != Director.Phase.FIGHT else (e.position - _p.position).normalized()
	Pad.bot_stick = -v if i % 100 > 80 else v
	Pad.stick = Pad.bot_stick
	if i % 150 == 40 or i % 150 == 110:
		Pad.press(&"skill" if i % 150 == 40 else &"sub")
	elif i % 150 == 44 or i % 150 == 114:
		Pad.release(&"skill" if i % 150 == 44 else &"sub")


## Stopped here (0 the button, 1 a call comes in, 2 the back key), for 40 frames, and on again. "" = nothing moved, else what did.
func _stand(way: int) -> String:
	var main := G.ui.get_parent()
	var cards := _d.phase == Director.Phase.AUGMENT
	for i in 2:
		await get_tree().process_frame           # (it is drawn as it stands: drawing sets some of what is seen)
	var down := [Pad.stick, Pad._down.duplicate(), Pad._pressed_at.duplicate()]
	var a := _snap()
	match way % 3:
		0: G.ui.open_pause()
		1:
			G.bot = false                        # (a test run is not stopped by a window that loses its focus)
			main.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			G.bot = true
		2: main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var said := "" if _w.paused else "the world is not stopped; "
	for i in 40:                                 # (a multiple of Enemy.RING_EVERY: the bodies take turns by the frame)
		_w._step(STEP)
		G.ui._process(STEP)
		if i % 10 == 0:
			await get_tree().process_frame
	var b := _snap()
	for k: String in b:
		var moved: bool = str(a.get(k)) != str(b[k])
		if moved and k != "hero._reach_busy" and k != "round._save_t" and not k.contains("_force_on") and not k.contains("_tone_"):
			# (the clock of the last frame drawn; the store as he leaves; a white frame goes out under the menu)
			said += "%s %s -> %s; " % [k, a.get(k), b[k]]
	if not cards:
		if way % 2 == 0:
			G.ui.resume()
		else:
			main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		if _w.paused:
			said += "it does not go on; "
		G.ui._resume_t = -1.0                    # (without the ramp: see _ease_in)
		_w.time_scale = 1.0
	Pad.stick = down[0]                          # (the thumb comes back to where it was)
	Pad._down = down[1]
	Pad._pressed_at = down[2]
	# how often a white frame, or a slow moment for a near miss, may come goes by the real clock: one more after a rest is no harm,
	# but here the two courses are to be the same
	Feel._frame_rt += 40 * STEP
	Feel._kill_rt += 40 * STEP
	Feel._buzz_rt += 40 * STEP
	return said


## After a pause the world eases in: from still to its full pace, never backwards, and then it stays there.
func _ease_in() -> void:
	_run(&"knight", 8)
	G.ui.open_pause()
	G.ui.resume()
	var last := -1.0
	var up := true
	var t0 := G.t
	var sec := 0.0
	for i in 240:
		G.ui._process(STEP)
		up = up and _w.time_scale >= last
		last = _w.time_scale
		_w._step(STEP)
		sec += STEP if last < 1.0 else 0.0
	_yes("pause", "the world eases in (%.2f s, then %.2f)" % [sec, last], up and last == 1.0 and G.t > t0 and sec < 1.5)


# --- a run saved before 0.10, a broken one ---------------------------------------------------------------------

## OLD: what 0.9.x really wrote (the unchanged game left at these moments). All of it loads, at the round it was in, with the health
## it had, and the fight with its enemies. A run whose job or fight is gone never crashes: it says no, or opens the round anew.
func _rc_old() -> void:
	var old: Array = str_to_var(FileAccess.get_file_as_string("res://src/test/old_runs.txt"))
	for o: Array in old:
		var id := "old %s" % o[0]
		var d: Dictionary = o[1]
		_yes(id, "it is taken up", _reload(d))
		if _d.phase == Director.Phase.IDLE:
			continue
		_yes(id, "round %d" % _d.stage, _d.stage == int(d.stage))
		_yes(id, "his health (%.3f, was %.3f)" % [_p.hp / _p.max_hp, d.hp], absf(_p.hp / _p.max_hp - float(d.hp)) < 0.01)
		_yes(id, "land 1, from its first stage", Land.cur == 1 and _d.from_stage == 1)
		if not (d.fight as Dictionary).is_empty():      # (the enemies he fought are not that stage's any more)
			_yes(id, "the stage opens from its start", _d.phase == Director.Phase.INTRO and _d.stage_time == 0.0 and _p.cd_skill.ready())
		if not (d.hand as Array).is_empty() and not d.picked:
			_yes(id, "the cards on the table", str(_d._hand.map(func(c: Dictionary) -> String: return c.id)) == str(d.hand))
		G.bot_node.set("_idle", false)
		await _on_to(func() -> bool: return _d.phase == Director.Phase.FIGHT and _d.stage_time > 2.0)
		_yes(id, "and it is played on", _d.phase == Director.Phase.FIGHT or _p.dead)
		var again := _leave()
		_yes(id, "left again, it is taken up again", _p.dead or _reload(again))
	# fights left in 0.10, which did not keep the attacks: they go on, and whoever was at one asks for its turn first
	for o: Array in str_to_var(FileAccess.get_file_as_string("res://src/test/old_fights.txt")):
		_yes(o[0], "the fight goes on", _reload(o[1]) and _d.phase == Director.Phase.FIGHT)
		await _at_it_again(o[0])
	var late: Dictionary = (old[0][1] as Dictionary).duplicate(true)
	late.fight.t = 130.0
	_yes("a round of 130 s, from before the limit", "it is taken up", _reload(late))
	_go(60)
	_yes("a round of 130 s, from before the limit", "and is not over at once (%s, %.0f s left)" % [Director.Phase.keys()[_d.phase], _d.time_left()], not _p.dead and _d.time_left() > 115.0)
	var broken: Dictionary = (old[0][1] as Dictionary).duplicate(true)
	broken.picks[0] = "job:gone"
	_yes("no such job", "it says no", not _reload(broken))
	# what 0.10 adds may be missing one by one, or be nonsense
	_run(&"mage", 14, "prism:orbit,prism:bomb", "ice")
	await _until(_moment.bind("calm"))
	var good := _leave()
	_yes("a fight", "it is taken up", _reload(good.duplicate(true)) and _d.phase == Director.Phase.FIGHT)
	broken = good.duplicate(true)
	broken.fight.foes[0].kind = "gone_kind"
	_yes("broken fight", "the round opens from its start", _reload(broken) and _d.phase == Director.Phase.INTRO)
	broken = good.duplicate(true)
	broken.land = Land.COUNT
	_yes("a land that is not made", "it says no", not _reload(broken))
	for k: String in ["hero", "keep", "now", "rng", "from", "began"]:
		var less := good.duplicate(true)
		less.erase(k)
		_yes("without %s" % k, "it is taken up", _reload(less) and _d.phase == Director.Phase.FIGHT)
		_go(3)
	for k: String in ["self", "mods", "chips"]:
		var less := good.duplicate(true)
		less.fight.hero.erase(k)
		_yes("without %s" % k, "it is taken up", _reload(less) and _d.phase == Director.Phase.FIGHT)
		_go(3)
	for k: String in ["s", "own"]:
		var less := good.duplicate(true)
		for f: Dictionary in less.fight.foes:
			f.erase(k)
		_yes("without an enemy's %s" % k, "it is taken up", _reload(less) and _d.phase == Director.Phase.FIGHT)
		_go(3)
	# the attacks: without one of their lists, and written down in a way this version does not know
	G.args["only"] = "charger,mortar,squid,train"
	_run(&"knight", 14)
	await _until(func() -> bool: return _w.enemies.any(func(e: Enemy) -> bool: return e.lane_on) and _w.telegraphs.size() >= 2, 30.0)
	G.args.erase("only")
	good = _leave()
	for k: String in ["air", "warn", "shots", "rings", "later"]:
		var less := good.duplicate(true)
		less.fight.erase(k)
		_yes("without %s" % k, "it is taken up", _reload(less) and _d.phase == Director.Phase.FIGHT)
		await _at_it_again("without %s" % k)
	broken = good.duplicate(true)
	broken.fight.air = 99
	_yes("attacks of another version", "it is taken up", _reload(broken) and _d.phase == Director.Phase.FIGHT)
	_yes("attacks of another version", "and they are left out of it", _w.telegraphs.is_empty() and not _w.enemies.any(func(e: Enemy) -> bool: return e.token))
	await _at_it_again("attacks of another version")


## Nobody is left hanging in the middle of something: within these seconds everybody has been about his own business again.
func _at_it_again(id: String) -> void:
	var stuck := {}
	for e in _w.enemies:
		if not e.dead and not e.posted:
			stuck[e] = e.state
	var struck := false
	for i in 900:
		_go()
		_p.hp = _p.max_hp
		if i % 300 == 299:
			await get_tree().process_frame
		struck = struck or not _w.telegraphs.is_empty()
		for e: Variant in stuck.keys():
			if not is_instance_valid(e) or e.dead or e.state != stuck[e] or e.state == &"idle":
				stuck.erase(e)
	_yes(id, "nobody is stuck (%s) and they attack" % [stuck.values()], stuck.is_empty() and (struck or _d.phase != Director.Phase.FIGHT))


## `d` written as the file and read from it, as the game does at its start.
func _reload(d: Dictionary) -> bool:
	_d.to_title()
	var cf := ConfigFile.new()
	cf.set_value("run", "data", d)
	cf.save(Save.RUN_PATH)
	Save._load_run()
	G.bot_node.set("_idle", true)
	if Save.run.is_empty():
		return false
	var ok := _d.resume_run()
	G.ui._resume_t = -1.0
	_w.time_scale = 1.0
	_w.set_process(false)
	return ok


# --- a second process -------------------------------------------------------------------------------------------

## The fight is left, and a program that has never seen it takes it up from the disk. Then the same with an app that was killed:
## what the last store of the fight lost is AUTOSAVE seconds at most.
func _rc_twice() -> void:
	for at: Array in [["mage", 15, "fire", "prism:orbit,prism:stones"], ["hacker", 14, "", "legacy:pirate:keg,prism:bomb"], ["tamer", 16, "", "stat:shell:2,prism:piano"]]:
		var id := "twice %s" % at[0]
		_run(StringName(at[0]), at[1], at[3], at[2])
		await _until(_moment.bind("between"))
		_seen_again()
		var was := _snap()
		_leave()
		_second(id, {"id": id, "was": was})
	_run(&"archer", 14)
	_d._save_t = 0.0
	for i in 1500:
		_go()
		_p.hp = _p.max_hp * 0.8
		if _d.stage_time > Director.AUTOSAVE * 2.0 - 0.1:
			break
	_second("killed", {"id": "killed", "t": _d.stage_time})


## What a run leaves behind in a game that stays open, and nobody reads: it is another one's here, or nobody's.
func _drop_rests(a: Dictionary, b: Dictionary) -> void:
	for k: String in a.keys() + b.keys():
		if k.begins_with("round._hand") or k.begins_with("round.start_") or k.begins_with("hero._go.") or k in ["hero._foot_rt", "hero._mo.ready"]:
			a.erase(k)
			b.erase(k)


func _rc_slot() -> void:
	for n in range(1, Save.SLOTS + 1):
		Save.drop_slot(n)
	var rows: Array = [["mage", 15, "fire", "prism:orbit,prism:stones"], ["hacker", 14, "", "legacy:pirate:keg,prism:bomb"], ["tamer", 16, "", "stat:shell:2,prism:piano"]]
	var was: Array[Dictionary] = []
	for i in rows.size():
		var at: Array = rows[i]
		_run(StringName(at[0]), at[1], at[3], at[2], i + 1)
		_yes("slot %d" % (i + 1), "%s is in the middle of a fight" % at[0], await _until(_moment.bind("between")))
		_seen_again()
		was.append(_snap())
		_leave()
	for n: int in [2, 3, 1]:
		_d.to_title()
		Save.use_slot(n)
		Save._load_run()
		var id := "slot %d %s" % [n, rows[n - 1][0]]
		_yes(id, "it is taken up again", _d.resume_run())
		G.ui._resume_t = -1.0
		_w.time_scale = 1.0
		var now := _snap()
		_drop_rests(was[n - 1], now)
		_same(id, was[n - 1], now, 0)
		G.bot_node.set("_idle", false)
		_go(120)
		_yes(id, "and goes on", _p.dead or _d.stage_time > 0.0)


func _second(id: String, d: Dictionary) -> void:
	var f := FileAccess.open("user://rc_second.txt", FileAccess.WRITE)
	f.store_string(var_to_str(d))
	f.close()
	var said: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--bot", "--savetest", "--fixed",
		"--resume", "--tool=resume_check", "--rc=second"], said, true)
	var sum := ""
	for line: String in "\n".join(said).split("\n"):
		if line.begins_with("CHECK FAIL") or line.begins_with("CHECK NEW") or line.contains("SCRIPT ERROR"):
			print(line)
		if line.begins_with("CHECK_SUM"):
			sum = line
	_yes(id, "in a second process (%s)" % sum, sum.contains(" fail=0"))


func _rc_second() -> void:
	_w.set_process(false)
	_w.time_scale = 1.0
	var d: Dictionary = str_to_var(FileAccess.get_file_as_string("user://rc_second.txt"))
	_yes(d.id, "it stands in the fight", _d.phase == Director.Phase.FIGHT)
	if d.has("was"):
		var now := _snap()
		_drop_rests(d.was, now)
		# (the world eases in on the real clock: on a busy machine a step or two of it are over before this looks)
		_same(d.id, d.was, now, 0 if is_equal_approx(_d.stage_time, float(d.was.get("round.stage_time", -1.0))) else 1)
	else:
		_yes(d.id, "the clock was at %.2f, now %.2f" % [d.t, _d.stage_time], _d.stage_time <= d.t and d.t - _d.stage_time <= Director.AUTOSAVE + STEP)
	G.ui._resume_t = -1.0
	_go(120)
	_yes(d.id, "and goes on", _p.dead or _d.stage_time > 0.0)


# --- what one can see ---------------------------------------------------------------------------------------

func _snap() -> Dictionary:
	_p.pack_keeps()                              # (first of all: a bomb that went off in this very step takes its chip along there)
	var d := {"_t": G.t}
	_objs = {}
	_vars(d, "hero", _p, 0)
	for k in _p.stats.base:
		d["stat." + String(k)] = _p.stats.get_stat(k)
	for m: Dictionary in _p.stats.mods:
		if m.until < 0.0 or m.until > G.t:
			_put(d, "mod.%s.%s.%s" % [m.kind, m.id, m.stat], [m.value, m.until], 0)
	for b: Dictionary in _p.buffs:
		if b.until > G.t:
			_put(d, "chip.%s" % b.id, {"until": b.until, "stacks": b.stacks, "dur": b.dur, "glyph": b.glyph}, 0)
	FightSave.begin(G.t)                         # (with no fight on, pack() does not set the moment the keeps count from)
	FightSave.pack(_d)                           # (it numbers the enemies for what the cards remember of them)
	var keeps := _p.pack_keeps()
	for k: String in keeps:
		_put(d, "keep." + k, keeps[k], 0)
	var i := 0
	for e in _w.enemies:
		if not e.dead and _left_at < INF and not e.has_meta(&"rc_old"):
			d["n.came"] = str(int(d.get("n.came", "0")) + 1)       # (one of the next wave: it is born with dice of its own)
		elif not e.dead:
			_vars(d, "foe%d(%s)" % [i, e.kind], e, 0)
			for m in e.get_meta_list():
				if m != &"rc_seen" and m != &"rc_old":
					_put(d, "foe%d(%s).meta.%s" % [i, e.kind, m], e.get_meta(m), 0)
			i += 1
	d["n.shots"] = str(_w.projectiles.filter(func(x: Projectile) -> bool: return not x.dead).size())
	d["n.warnings"] = str(_w.telegraphs.filter(func(x: Telegraph) -> bool: return not x.fired and not x.cancelled).size())
	d["n.rings"] = str(_w.rings.size())
	d["n.orbs"] = str(_w.orbs.size())
	for q: Dictionary in _w._timers:
		var fn: Callable = q.fn
		var tk := "timer.%s.%s" % [_cls(fn.get_object()) if fn.get_object() != null else "static", fn.get_method()]
		d[tk] = str(int(d.get(tk, "0")) + 1)
	d["n.lure"] = str(_w.lure != null)
	_put(d, "world.pools", _w.pools.filter(func(q: Variant) -> bool: return float(q.from) <= _left_at).map(func(q: Variant) -> Dictionary: return FightSave.take(q, ["pos", "r", "amount", "from", "until"])), 0)
	var ex := {}
	for x in _w.extras:
		if is_instance_valid(x) and not x.dead:
			ex[_cls(x)] = int(ex.get(_cls(x), 0)) + 1
	for k: String in ex:
		d["extra." + k] = str(ex[k])
	for k in ["frenzy", "_last_token_at", "_graze_at", "stage", "_pool_next"]:
		_put(d, "world." + k, _w.get(k), 0)
	_vars(d, "round", _d, 0)
	d["round.picks"] = str(_d.picks.map(func(r: Dictionary) -> String: return "%s@%s" % [r.get("id", ""), r.get("stage", "")]))
	d["dice"] = str(_d._dice())
	_vars(d, "deck", _d.deck, 1)
	return d


func _cls(x: Object) -> String:
	var s: Script = x.get_script()
	if s == null:
		return x.get_class()
	if s.get_global_name() != &"":
		return String(s.get_global_name())
	if s.resource_path != "":
		return s.resource_path.get_file()
	var vs := PackedStringArray()                # an inner class has no name: its variables say which
	for v in s.get_script_property_list():
		if v.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			vs.append(String(v.name))
	return "(" + ",".join(vs).left(60) + ")"


func _vars(d: Dictionary, pre: String, o: Object, depth: int) -> void:
	var own := _own(o)
	for v in o.get_property_list():
		var n := StringName(v.name)
		if v.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not n in SKIP:
			_put(d, pre + ("~" if own.has(n) else ".") + String(n), o.get(n), depth + 1)
	if o is Node2D:
		_put(d, pre + ".at", (o as Node2D).position, 0)


## The variables a kind of enemy or a job has for itself: their paths are written with a "~" (see NEW in _same).
func _own(o: Object) -> Dictionary:
	if not (o is Enemy or o is Job):
		return {}
	var s: Script = o.get_script()
	if not _owns.has(s):
		var names := {}
		for v in s.get_script_property_list():
			names[StringName(v.name)] = true
		while s.get_base_script() != null:
			s = s.get_base_script()
			if s.get_global_name() in [&"Enemy", &"Job"]:
				break
		for v in s.get_script_property_list():
			names.erase(StringName(v.name))
		_owns[o.get_script()] = names
	return _owns[o.get_script()]


var _owns: Dictionary = {}


func _who(e: Enemy) -> String:
	var i := 0
	for x in _w.enemies:
		if x == e:
			if x.dead:
				break
			return "E%d" % i
		if not x.dead:
			i += 1
	return str(null)


func _put(d: Dictionary, path: String, v: Variant, depth: int) -> void:
	match typeof(v):
		TYPE_FLOAT:
			d[path] = v
		TYPE_INT, TYPE_BOOL, TYPE_STRING, TYPE_STRING_NAME, TYPE_NIL:
			d[path] = str(v)
		TYPE_VECTOR2:
			d[path + ".x"] = float(v.x)
			d[path + ".y"] = float(v.y)
		TYPE_DICTIONARY:
			if depth > 5 or v.get("until") is float and float(v.until) >= 0.0 and float(v.until) <= G.t or v.get("n") is int and v.has("max") and v.n == 0:
				return                           # (it has run out, or nothing has been counted yet)
			for k: Variant in v:
				var kk := str(k)
				if k is Object:
					kk = _who(k) if k is Enemy else "obj"
				elif k is int and k > 1000000 and is_instance_id_valid(k):
					kk = _who(instance_from_id(k)) if instance_from_id(k) is Enemy else "id"
					if kk == str(null):
						continue
				elif k is int and k > 1000000:
					continue                         # (one that is gone)
				_put(d, path + "." + kk, v[k], depth + 1)
		TYPE_ARRAY:
			d[path + ".#"] = str(v.size())
			for i in mini(v.size(), 12) if depth <= 5 else 0:
				_put(d, path + "[%d]" % i, v[i], depth + 1)
		TYPE_OBJECT:
			if not is_instance_valid(v):
				d[path] = str(null)
			elif v is Enemy:
				d[path] = _who(v)
			elif v is Telegraph and (v.fired or v.cancelled):
				d[path] = "one that is over"
			elif v is Projectile and v.dead:
				d[path] = str(null)
			elif v is Player or v is World or v is Fx or v is Script or v is Resource and v.get_script() == null:
				pass
			elif depth > 4 or _objs.has(v.get_instance_id()):
				d[path] = _cls(v)
			else:
				_objs[v.get_instance_id()] = true
				d[path + ".cls"] = _cls(v)
				_vars(d, path, v, depth)


# --- and whether it is the same ------------------------------------------------------------------------------

## `when`: 0 = at once, 1 = a step later, 2 = half a second later.
func _same(id: String, a: Dictionary, b: Dictionary, when: int) -> void:
	var good := true
	var ta := float(a._t)
	var tb := float(b._t)
	var keys := {}
	keys.merge(a)
	keys.merge(b)
	for k: String in keys:
		if k == "_t":
			continue
		var x: Variant = a.get(k)
		var y: Variant = b.get(k)
		if x is float and y is float:
			if absf(x - y) < TOL or k.begins_with("foe") and k.contains(").at.") and absf(x - y) < 1.0 or _recast and (k == "hero.aim.x" or k == "hero.aim.y") or absf((x - ta) - (y - tb)) < TOL or x == y:
				continue
			if x <= ta + TOL and y <= tb + TOL and _over.search(k) != null or x <= 0.0 and y <= 0.0 and k.begins_with("keep."):
				continue
			if x - ta > 9000.0 and y - tb > 9000.0:          # (for the rest of the fight)
				continue
		elif k == "dice" and when > 0 and x is String and y is String and str(x).get_slice(",", 1) == str(y).get_slice(",", 1) and str(x).get_slice(",", 2) == str(y).get_slice(",", 2):
			continue                                 # (an enemy that chooses its way threw the world's die: the round's and the cards' lie as they lay)
		elif str(x) == str(y) or x == null and y is float and y == 0.0 or y == null and x is float and x == 0.0:
			continue
		if (x == null and y is float and y <= tb + TOL or y == null and x is float and x <= ta + TOL) and _over.search(k) != null:
			continue                                 # (a time that is over is not kept)
		if k == "hero.combo_step" and minf(float(a.get("hero.combo_reset_at", ta + 9.0)) - ta, float(b.get("hero.combo_reset_at", tb + 9.0)) - tb) <= STEP:
			continue                                 # (the clock of the combo has run out: his next swing is the first, whichever stands here)
		if when > 0 and k.ends_with(").st") and str(a.get(k.trim_suffix("st") + "posted")) != str(b.get(k.trim_suffix("st") + "posted")):
			continue                                 # (it left its post in that very step, in one of the two)
		var why := _may(k, when)
		if why != "":
			_seen[why] = int(_seen.get(why, 0)) + 1
			continue
		if k.contains("~"):                              # NEW: a variable of a job or a kind nobody has decided about yet
			var head := k.get_slice("~", 0)
			var whose := k.get_slice("(", 1).get_slice(")", 0) if k.begins_with("foe") else String(_p.job.id) if head == "hero.job" else head.get_slice("vars.", 1).get_slice("_legacy", 0)
			var what := _first.sub(k.get_slice("~", 1), "$1", true)
			# what its keep() names has to be there again at once, whatever stands above
			var kept: bool = when == 0 and k.begins_with("foe") and _kept(StringName(whose)).has(what) \
				and not (x is float and y is float and x <= ta + TOL and y <= tb + TOL)
			if not kept and when > 0 and _kept(StringName(whose)).has(what):
				continue                             # (it was there at once; from then on it goes by what HE does, and his own swing began anew)
			if not kept and what in String(OWN.get(StringName(whose), "")).split(" "):
				continue
			if kept:
				good = false
				var kk := "KEPT %s %s" % [whose, what]
				if not _bad.has(kk):
					_bad[kk] = [0, "%s: %s %s -> %s" % [id, k, _fmt(x, ta), _fmt(y, tb)]]
				_bad[kk][0] += 1
				continue
			var nk := "%s %s" % [whose, what]
			_new[nk] = "%s: %s %s -> %s" % [id, k, _fmt(x, ta), _fmt(y, tb)]
			if G.args.get("rc-show", "") == nk.replace(" ", "."):
				print("SHOW %s %s: %s -> %s" % [id, k, _fmt(x, ta), _fmt(y, tb)])
			continue
		good = false
		var plain := _plain(k)
		if not _bad.has(plain):
			_bad[plain] = [0, "%s: %s %s -> %s" % [id, k, _fmt(x, ta), _fmt(y, tb)]]
		_bad[plain][0] += 1
	if good:
		_yes(id, "the same", true)


var _kept_of := {}


func _kept(kind: StringName) -> Dictionary:
	if not _kept_of.has(kind):
		var d := {}
		for e in _w.enemies:
			if e.kind == kind:
				var c: Dictionary = (e.get_script() as Script).get_script_constant_map()
				for n in (c.get("KEPT", []) as Array) + (c.get("KEPT_T", []) as Array) + (c.get("KEPT_P", []) as Array) + (c.get("KEPT_W", []) as Array):
					d[String(n)] = true
		_kept_of[kind] = d
	return _kept_of[kind]


func _fmt(v: Variant, t: float) -> String:
	return "%.3f (now %+.3f)" % [v, float(v) - t] if v is float else str(v).left(90)


var _new: Dictionary = {}
var _re: Array = []
var _no := RegEx.create_from_string("(?<=^foe)\\d+\\(\\w+\\)|\\[\\d+\\]|E\\d+")
var _first := RegEx.create_from_string("^(\\w+).*$")
var _over := RegEx.create_from_string(OVER)


func _may(path: String, when: int) -> String:
	if when == 2 and _p.job.id == &"tamer" and _plain(path).trim_prefix("hero.vars.").trim_prefix("keep.") in ["growth.proc", "growth.total", "foe#.hp", "foe#.hp_bar_until"]:
		return "(tamer) a dog that was running sets out anew: a bite more or less in half a second"
	if _re.is_empty():
		for a in ALLOW:
			_re.append(RegEx.create_from_string("^(?:%s)$" % a[0]))
	for i in ALLOW.size():
		if String(ALLOW[i][2]).contains(str(when)) and (_re[i].search(_plain(path).replace("~", ".")) != null or _re[i].search(path.replace("~", ".")) != null):
			return "%s: %s" % [ALLOW[i][0], ALLOW[i][1]]
	return ""


func _plain(k: String) -> String:
	return _no.sub(k, "#", true)
