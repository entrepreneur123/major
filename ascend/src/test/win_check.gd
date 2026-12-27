extends Node
## WIN CHECK — the win gesture (Job.win_clip, played by Director._tick_win) and everything that must end it.
##   run.sh 120 headless --tool=win_check --play --nosave --fixed --seed=1 --stage=5 --autopick=0.05 --job=ID [--wc-awake]
##     stages one clear beat after another with the real Director and prints WC lines, then "WIN_CHECK n ok, m bad".
##   ... --tool=win_check --wc-log --bot --fixed --seed=1 --job=ID --stop-stage=8
##     only watches a bot run: one WINLOG line per cleared round (did he have to leap home, when was his last swing
##     over, when did the gesture start, how fast was it, how long did its pose stand, what ended it).
##     The bot never lets go of the stick, so it plays no gesture; --wc-rest rests its thumb in every clear beat
##     (use it in the run with --nowin too: the two must then reach the same stage times).

var p: Player
var d: Director
var _ok := 0
var _bad := 0
var _log := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_log = G.args.has("wc-log")
	if not _log:
		_main.call_deferred()


func _frame(n: int = 1) -> void:
	for i in n:
		await get_tree().process_frame


func _check(what: String, good: bool, note: String = "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print("WC %s %s %s%s" % ["ok  " if good else "BAD ", p.job.id, what, "  (" + note + ")" if note != "" else ""])


## An empty fight of round `n`, the hero standing at `at`, nothing running — and its clear beat begins.
func _clear(at: Vector2, n: int = 6, steer: Vector2 = Vector2.ZERO) -> void:
	_stick(Vector2.ZERO)
	for i in 900:
		if d.phase == Director.Phase.FIGHT and not d._hold and not G.world.paused:
			break
		await _frame()
	d.stage = n
	G.world.clear_all()
	p.cancel_action()
	p.dead = false
	p.hp = p.max_hp
	p.stun_t = 0.0
	p.input_locked = false
	p.position = at
	p.vel = Vector2.ZERO
	p.facing = 1
	p.aim = Vector2.RIGHT
	d.phase = Director.Phase.IDLE
	await _frame(20)
	_stick(steer)
	if steer != Vector2.ZERO:
		await _frame(6)
	d._fin_stage = n                     # (as after a last blow: no slow motion of its own)
	d._stage_clear()


func _stick(v: Vector2) -> void:
	Pad.set_touch_stick(v, true)
	Pad.bot_stick = v


## Roll until the next round begins (or `most` frames). Returns what was seen.
func _roll(most: int = 200, each: Callable = Callable()) -> Dictionary:
	var r := {"start": -1.0, "len": 0.0, "stood": 0.0, "end": -1.0, "next": -1.0, "leap": -1.0, "land": -1.0, "cut": "", "lock": false, "lift": 0.0}
	var t0 := G.t
	var st := d.stage
	var hold := Vector2.ZERO
	for i in most:
		await _frame()
		var now := G.t - t0
		if p.winning():
			if float(r.start) < 0.0:
				r.start = now
				r.len = p.act_dur
				hold = Vector2(float(p.act.hold[0]), float(p.act.hold[1]))
			if p.act_frac() >= hold.x - 0.001 and p.act_frac() <= hold.y:
				r.stood += G.dt
				if p.act_frac() >= hold.x + 0.08:
					r.lift = maxf(float(r.lift), absf(p.j.p[Rig.J_FT_F].y - p.j.p[Rig.J_FT_B].y))
			if d._leaping or d.phase != Director.Phase.CLEAR:
				r.lock = true                 # it plays where it must not
		elif float(r.start) >= 0.0 and float(r.end) < 0.0:
			r.end = now
			r.cut = String(p.act.get("id", &"-")) if p.acting() else "-"
		if d._leaping and float(r.leap) < 0.0:
			r.leap = now
		if not d._leaping and float(r.leap) >= 0.0 and float(r.land) < 0.0:
			r.land = now
		if each.is_valid():
			each.call(now)
		if d.stage != st:
			r.next = now
			break
	return r


func _main() -> void:
	await _frame(4)
	p = G.world.player
	d = G.dir
	if G.args.has("wc-awake") and not p.awakened:
		p.job.awaken(p)
		p.awakened = true
		await _frame(2)
	G.cheat_invincible = true
	var home := Vector2(0.0, 270.0)
	var near := Vector2(40.0, 180.0)
	var far := Vector2(-60.0, -230.0)
	var a := p.job.win_clip()
	_check("has a gesture", not a.is_empty())
	if a.is_empty():
		_done()
		return
	var dur: float = a.dur
	_check("0.6 - 0.8 s long, its pose stands about 0.25 s", dur >= 0.6 and dur <= 0.8 and (float(a.hold[1]) - float(a.hold[0])) * dur >= 0.19,
		"%.2f s, stands %.2f s" % [dur, (float(a.hold[1]) - float(a.hold[0])) * dur])

	# --- the round's flow with and without it ---------------------------------------------------------------
	for spot: Array in [["at home", home], ["a short leap", near], ["a long leap", far]]:
		var got: Array = []
		for off in 2:
			if off == 1:
				G.args["nowin"] = "1"
			await _clear(spot[1])
			var s0 := G.rng.state
			var hp0 := p.hp
			var r: Dictionary = await _roll()
			r["rng"] = G.rng.state == s0
			r["hp"] = p.hp == hp0
			r["pos"] = p.position
			got.append(r)
			G.args.erase("nowin")
		var w: Dictionary = got[0]
		var o: Dictionary = got[1]
		# (a pose that comes late in a long gesture cannot be reached before a long leap: then none is played)
		if float(w.start) < 0.0 and spot[1] == far and 0.02 + float(a.hold[0]) * dur * Director.WIN_FAST > float(o.leap) - Director.WIN_STAND:
			_check("%s: no time for its pose, so it is left out" % spot[0], true, "the pose comes after %.2f s" % (float(a.hold[0]) * dur))
		else:
			_check("%s: it plays, and its pose stands" % spot[0], float(w.start) >= 0.0 and float(w.stood) >= 0.08,
				"starts %.3f, %.2f s long, stands %.3f, ends %.3f by %s" % [w.start, w.len, w.stood, w.end, w.cut])
		_check("%s: the next round begins when it did" % spot[0], absf(float(w.next) - float(o.next)) < 0.0005, "%.3f / %.3f" % [w.next, o.next])
		_check("%s: he stands where he stood" % spot[0], (w.pos as Vector2).distance_to(o.pos) < 0.01 and bool(w.rng) == bool(o.rng))
		_check("%s: never over the next round or in the leap" % spot[0], not w.lock)
		if spot[1] == home:
			_check("at home: both feet on the floor while the pose stands", float(w.lift) < 2.6, "%.1f px apart at most" % w.lift)
		else:
			_check("%s: he leaps and lands in time" % spot[0], float(w.leap) >= 0.0 and float(w.next) - float(w.land) > 0.04,
				"leaps %.3f (without it %.3f), lands %.3f before the next round" % [w.leap, o.leap, float(w.next) - float(w.land)])

	# --- the stick -----------------------------------------------------------------------------------------------
	await _clear(home)
	await _until(0.4)
	var x0 := p.position.x
	_stick(Vector2.RIGHT)
	await _frame()
	_check("the stick ends it on the next frame", not p.winning() and p.position.x > x0, "moved %.2f px" % (p.position.x - x0))
	await _frame(9)
	var went := p.position.x - x0
	var pace := p.stats.get_stat(&"move")
	await _roll()
	G.args["nowin"] = "1"
	await _clear(home)
	await _frame(30)
	x0 = p.position.x
	_stick(Vector2.RIGHT)
	await _frame(10)
	went *= p.stats.get_stat(&"move") / pace       # (a card of --autopick may have made him faster in between)
	_check("he walks as far as without it", absf(p.position.x - x0 - went) < 0.05, "%.2f / %.2f px in 10 frames" % [went, p.position.x - x0])
	G.args.erase("nowin")
	await _roll()
	await _clear(home, 6, Vector2(0.3, 1.0))
	var held: Dictionary = await _roll()
	_check("with the thumb down it never starts", float(held.start) < 0.0)

	# --- a skill -------------------------------------------------------------------------------------------------
	await _clear(home)
	p.cd_skill.reset()
	await _until(0.4)
	Pad.press(&"skill")
	await _frame()
	Pad.release(&"skill")
	if p.cd_skill.ready():
		_check("a skill with nobody to cast it at is not spent; the touch ends the gesture", not p.acting() and p.job.skill(p).is_empty())
	else:
		_check("a skill cuts in at once", p.acting() and p.act.get("kind", &"") == &"skill", String(p.act.get("id", &"-")) if p.acting() else "-")
	await _roll(400)

	# --- a hit, a stun, a lock, death --------------------------------------------------------------------------
	await _clear(home)
	await _until(0.4)
	G.cheat_invincible = false
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	G.world.hurt_player(3.0, p.position + Vector2(60.0, 0.0), 60.0, false)
	await _frame(2)
	_check("a hit ends it", not p.winning())
	G.cheat_invincible = true
	await _roll()
	await _clear(home)
	await _until(0.4)
	p.input_locked = true
	await _frame()
	_check("a lock of the input ends it", not p.winning())
	p.input_locked = false
	await _roll()

	# --- the beat is skipped ------------------------------------------------------------------------------------
	var skipped: Array[float] = []
	for off in 2:
		if off == 1:
			G.args["nowin"] = "1"
		await _clear(home)
		if off == 0:
			await _until(0.4)
			skipped.append(d._phase_t)
		else:
			while d._phase_t < skipped[0] - 0.0005:
				await _frame()
		d._skip_clear()
		if off == 0:
			_check("a skipped beat ends it", not p.winning())
		var t1 := G.t
		await _roll()
		skipped.append(G.t - t1)
		G.args.erase("nowin")
	_check("... and the next round comes as soon as without it", absf(skipped[1] - skipped[2]) < 0.0005, "%.3f / %.3f" % [skipped[1], skipped[2]])

	# --- a real boss's longer beat ----------------------------------------------------------------------------
	await _clear(home)
	d._clear_at = Director.BOSS_CLEAR_TIME
	d._home_at = Director.BOSS_CLEAR_TIME - Director.HOME_BEFORE
	d._real_boss = true
	var b: Dictionary = await _roll()
	_check("a boss: the pose stands longer, the beat is as long as ever", float(b.stood) > (float(a.hold[1]) - float(a.hold[0])) * dur * 1.6
		and absf(float(b.next) - Director.BOSS_CLEAR_TIME) < 0.034, "stands %.2f s, next round at %.3f" % [b.stood, b.next])

	# --- the hero falls (last: the run is over) ---------------------------------------------------------------
	await _clear(home)
	await _until(0.4)
	G.cheat_invincible = false
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	for i in 12:                          # (a second life, an armour of some card may stand in the way)
		if p.dead:
			break
		p.invuln_until = 0.0
		p.mercy_until = 0.0
		G.world.hurt_player(999999.0, p.position + Vector2(60.0, 0.0), 60.0, true)
		await _frame()
	await _frame(4)
	_check("death ends it", p.dead and not p.winning() and not p.acting())
	_done()


## Until the running gesture is `f` of the way through.
func _until(f: float) -> void:
	for i in 120:
		if p.winning() and p.act_frac() >= f:
			return
		await _frame()
	_check("a gesture to interrupt", false)


func _done() -> void:
	print("WIN_CHECK %s%s  %d ok, %d bad" % [p.job.id, " awake" if p.awakened else "", _ok, _bad])
	get_tree().quit()


# --- watching a bot run -----------------------------------------------------------------------------------------

var _c: Dictionary = {}
var _all: Array[Dictionary] = []


func _process(_delta: float) -> void:
	if not _log or G.world == null:
		return
	p = G.world.player
	d = G.dir
	if G.bot_node != null and G.args.has("wc-rest"):
		G.bot_node.set(&"_idle", d.phase == Director.Phase.CLEAR)
	if d.phase == Director.Phase.CLEAR and not G.world.paused:
		if _c.is_empty() or int(_c.stage) != d.stage:
			_c = {"stage": d.stage, "home": d._wants_home(), "act": String(p.act.get("id", &"-")) if p.acting() else "-", "rt": G.rt, "over": -1.0,
				"start": -1.0, "dur": 0.0, "stood": 0, "leap": -1.0, "move": 0, "n": 0, "up": Cfg.PLAYER_START.y - p.position.y}
		_c.n += 1
		if Pad.steering():
			_c.move += 1
		if float(_c.over) < 0.0 and (not p.acting() or p.winning()):
			_c.over = d._phase_t
		if p.winning():
			if float(_c.start) < 0.0:
				_c.start = d._phase_t
				_c.dur = p.act_dur
			if p.act_frac() >= float(p.act.hold[0]) - 0.001 and p.act_frac() <= float(p.act.hold[1]):
				_c.stood += 1
		if d._leaping and float(_c.leap) < 0.0:
			_c.leap = d._phase_t
	elif not _c.is_empty():
		print("WINLOG round %d  home %s  up %d  last %s over %.2f  steered %d/%d  gesture at %.2f for %.2f stood %d frames  leap %.2f" % [
			_c.stage, "yes" if _c.home else "no ", int(_c.up), _c.act, _c.over, _c.move, _c.n, _c.start, _c.dur, _c.stood, _c.leap])
		_all.append(_c)
		_c = {}
