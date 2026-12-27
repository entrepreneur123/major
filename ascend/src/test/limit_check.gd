extends Node
## Dev tool: THE ROUND'S TIME LIMIT (Director.ROUND_LIMIT) on the real run.
##   run.sh 300 --headless -- --play --nosave --fixed --seed=1 --stage=14 --job=chain --tool=limit_check
## Prints CHECK ok|FAIL <row> | <what>   and at the end   CHECK_SUM limit ok=.. fail=..
##   clock   it runs in the fight alone: not at the face-off, not while the game is paused; it is kept and given back with the run
##   win     the last enemy's death on the last tick wins the round
##   end     time up with somebody standing: the run is over, whatever health is left; the saved run is gone; the result says so
##   jobs    every job, awakened, in the middle of its skill and of its second skill: carried through (LIMIT_SKILL at most), then he
##           lies on the floor and nothing of him keeps on fighting; the next run starts clean
##   --lc-show=SEC   no checks: every round begins with SEC seconds left (for pictures, with --shots)

const TOL := 0.02

var _w: World
var _p: Player
var _d: Director
var _ok := 0
var _fail := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _main() -> void:
	await _fight()
	_w = G.world
	_p = _w.player
	_d = _w.director
	if G.args.has("lc-show"):
		_d.stage_time = Director.ROUND_LIMIT - float(G.args["lc-show"])
		return
	var only := String(G.args.get("lc-only", "")).split(",", false)
	for r: Array in [["clock", _clock], ["win", _win], ["end", _end], ["jobs", _jobs]]:
		if only.is_empty() or String(r[0]) in only:
			await (r[1] as Callable).call()
	print("CHECK_SUM limit ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _yes(id: String, what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("lc-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", id, what])


func _fight() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## A new run at the fight of round `stage` with this job; nobody can hurt him.
func _run(job: StringName, stage: int = 14) -> void:
	if G.ui != null and G.ui.has_method("go_title"):
		G.ui.go_title()
	_d.start_job = job
	_d.start_stage = stage
	G.cheat_invincible = true
	_d.start_run()
	await _fight()
	# (they must neither die nor run into him: what is looked at is the clock)
	for e in _w.enemies:
		e.max_hp = 1.0e9
		e.hp = 1.0e9


func _until_over(sec: float) -> float:
	var t := G.t
	while _d.phase == Director.Phase.FIGHT and G.t - t < sec:
		await get_tree().process_frame
	return G.t - t


func _clock() -> void:
	await _run(&"chain")
	_yes("clock", "a round begins with the whole time (%.2f)" % _d.time_left(), _d.time_left() > Director.ROUND_LIMIT - 0.2)
	var a := _d.time_left()
	var t := G.t
	await _frames(60)
	_yes("clock", "it runs with the world's clock (%.3f of %.3f)" % [a - _d.time_left(), G.t - t], absf((a - _d.time_left()) - (G.t - t)) < TOL)
	a = _d.time_left()
	_w.pause(&"limit_check") if _w.has_method("pause") else _w.set("paused", true)
	await _frames(60)
	_yes("clock", "it stands while the game is paused", _d.time_left() == a and _w.paused)
	_w.unpause(&"limit_check") if _w.has_method("unpause") else _w.set("paused", false)
	await _frames(5)
	_d.stage_time = 77.5
	var pack := FightSave.pack(_d)
	_yes("clock", "it is stored with the fight", absf(float(pack.get("t", -1.0)) - 77.5) < TOL)
	_d.stage_time = 3.0
	FightSave.unpack(_d, pack)
	_yes("clock", "... and comes back (%.2f)" % _d.stage_time, absf(_d.stage_time - 77.5) < TOL)
	_d.timed_out = true
	await _run(&"chain")
	_yes("clock", "a new run forgets the last one's end", not _d.timed_out)


func _win() -> void:
	await _run(&"chain", 5)
	_d.wave = _d.waves
	_d.stage_time = Director.ROUND_LIMIT - 0.001
	for e in _w.enemies.duplicate():
		if not e.dead:
			e.affix = &""
			e.die(null)
	for e in _w.enemies.duplicate():
		if not e.dead:
			e.die(null)
	await _frames(20)
	_yes("win", "all dead on the last tick: won (phase %d)" % _d.phase, not _p.dead and not _d.timed_out and _d.phase != Director.Phase.DEAD)


func _end() -> void:
	await _run(&"chain")
	var kept: Dictionary = {}
	kept.merge(Save.run)
	_p.cancel_action()
	_d.stage_time = Director.ROUND_LIMIT - 0.3
	_p.hp = _p.max_hp
	_p.shield = 50.0
	var sec := await _until_over(4.0)
	_yes("end", "the run is over (%.2f s later)" % sec, _d.phase == Director.Phase.DEAD and _p.dead and _d.timed_out and sec < 0.45)
	_yes("end", "with the health he had", _p.hp == _p.max_hp)
	_yes("end", "the saved run is gone", not Save.has_run())
	var rt := G.rt
	while G.rt - rt < 3.0:
		await get_tree().process_frame
	_yes("end", "the result is up and says why", bool(G.last_result.get("late", false)) and int(G.last_result.get("stage", 0)) == 14)
	# the prism that refuses death once has nothing to say here
	await _run(&"chain")
	_d._apply_card(_d.deck.debug_card("prism:undying", _p), 5)
	_d.stage_time = Director.ROUND_LIMIT - 0.1
	await _until_over(4.0)
	_yes("end", "the prism against a deadly blow does not help", _p.dead and _d._spent().is_empty())


func _jobs() -> void:
	for job in JobDB.playable():
		for button: StringName in [&"skill", &"sub"]:
			# (the second button is a legacy's: one that goes off with somebody on the screen)
			G.args["grant"] = "" if button == &"skill" else ("legacy:magic:rabbit" if job != &"magic" else "legacy:tamer:pack")
			await _run(job)
			G.args.erase("grant")
			_p.cancel_action()
			_p.cd_skill.reset()
			_p.cd_sub.reset()
			await _frames(2)
			Pad.press(button)
			var tries := 0
			while _p.act.get("kind", &"") != button and tries < 90:
				await get_tree().process_frame
				tries += 1
			Pad.release(button)
			var acting: bool = _p.act.get("kind", &"") == button
			_yes("%s/%s" % [job, button], "a cast is under way", acting)
			await _frames(6)
			var id := "%s/%s" % [job, button]
			_d.stage_time = Director.ROUND_LIMIT - 0.01
			var sec := await _until_over(6.0)
			_yes(id, "over in time (%.2f s, skill of %.2f s)" % [sec, float(_p.act.get("dur", 0.0))], _d.phase == Director.Phase.DEAD and _p.dead and sec <= Director.LIMIT_SKILL + 0.1)
			_yes(id, "no action goes on", not _p.acting())
			var at := _p.position
			var rt := G.rt
			while G.rt - rt < 2.6:
				await get_tree().process_frame
			_yes(id, "he lies on the floor (z %.1f)" % _p.z, absf(_p.z) < 1.0)
			_yes(id, "where he fell (%.0f px)" % at.distance_to(_p.position), at.distance_to(_p.position) < 40.0)
			_yes(id, "he can be seen", _p.visible and _p.modulate.a > 0.95 and not _p.cloaked)
			_yes(id, "the result is up", bool(G.last_result.get("late", false)))
	await _run(&"chain")
	_yes("jobs", "and the next run fights", not _p.dead and _d.phase == Director.Phase.FIGHT)
