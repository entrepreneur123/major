extends Node
## Dev tool: what every job must do whatever their attack speed and the frame time, and what a card handed
## down from another job must do on every body. Real enemies, real swings; one line per check, then the sum:
##   JOBS ok|FAIL <case> ...      JOBS_SUM ok=.. fail=..
##
##   run.sh 110 --headless -- --tool=jobs_check --play --nosave --fixed --seed=1 --stage=5 --job=archer --jc=combo
##     --jc=combo      the basic combo goes 1-2-3 at every attack speed, on 60 fps, 30 fps and uneven frames
##     --jc-jobs=a,b   only these jobs

const HOME := Vector2(0.0, 150.0)

var _w: World
var _p: Player
var _held: Array[Enemy] = []
var _at := PackedVector2Array()
var _pin_hero: bool = true
var _on: bool = false
var _dts := PackedFloat32Array([1.0 / 60.0])
var _dt_i: int = 0
var _serial: int = -1
var _steps := PackedInt32Array()       # the combo step of every basic that started
var _hits: Array[Dictionary] = []
var _ok: int = 0
var _fail: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _process(_dt: float) -> void:
	if not _on:
		return
	_watch()
	G.fixed_dt = _dts[_dt_i % _dts.size()]
	_dt_i += 1
	_p.input_locked = false
	_w.paused = false
	if _pin_hero:
		_p.position = HOME
	for i in _held.size():
		var e := _held[i]
		if is_instance_valid(e) and not e.dead:
			e.position = _at[i]


func _watch() -> void:
	if _p._act_serial == _serial:
		return
	_serial = _p._act_serial
	if _p.acting() and _p.act.get("kind", &"") == &"basic":
		_steps.append(posmod(_p.combo_step - 1, _p.job.combo_len))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _sec(s: float) -> void:
	var t := G.t + s
	while G.t < t:
		await get_tree().process_frame


func _fresh(job_id: StringName, form: String = "", awake: bool = false) -> void:
	Pad.set_touch_stick(Vector2.ZERO, false)
	Pad.release(&"skill")
	Pad.release(&"sub")
	_pin_hero = true
	G.dir.phase = Director.Phase.IDLE
	G.dir._auto_at = -1.0
	_w.clear_all()
	_held.clear()
	_at.clear()
	G.fx.clear()
	_w.hitstop = 0.0
	_w.time_scale = 1.0
	_w._slow.clear()
	_p.cancel_action()
	_p._hooks.clear()
	_p._keeps.clear()
	_p.stats.mods.clear()
	_p.vars.clear()
	_p.sub_skill = {}
	_p.sub_job = null
	_p.awakened = false
	_p.set_job(JobDB.create(job_id))
	if awake or form != "":
		if form != "":
			_p.job.set_awaken_form(StringName(form))
		_p.job.awaken(_p)
		_p.awakened = true
	_p.stats._dirty = true
	_p.vel = Vector2.ZERO
	_p.position = HOME
	_p.cd_skill.reset()
	_p.cd_sub.reset()
	_p.on(&"hit", _rec, &"check")
	_on = true
	await _frames(2)


func _rec(h: Hit, e: Enemy) -> void:
	_hits.append({"tag": h.tag, "src": h.src, "amount": h.amount, "e": e, "t": G.t})


func _body(at: Vector2) -> void:
	var e := _w.spawn_enemy(&"grunt", at, {"stage": 5, "hp_mul": 40000.0})
	_held.append(e)
	_at.append(at)


func _ck(good: bool, what: String) -> void:
	if good:
		_ok += 1
	else:
		_fail += 1
	print("JOBS %s %s" % ["ok  " if good else "FAIL", what])


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_w = G.world
	_p = _w.player
	G.cheat_invincible = true
	await _sec(0.5)
	var only := String(G.args.get("jc-jobs", "")).split(",", false)
	for part in String(G.args.get("jc", "combo")).split(",", false):
		for j in JobDB.playable():
			if only.is_empty() or String(j) in only:
				await call("_%s" % part, j)
	if _ok + _fail == 0:
		_ck(false, "nothing was checked: --jc-jobs=%s is no job of the list" % String(G.args.get("jc-jobs", "")))
	print("JOBS_SUM ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


# ---- the combo ------------------------------------------------------------------------------------------------

func _combo(j: StringName) -> void:
	for awake: bool in [false, true]:
		for steer: bool in [false, true]:
			for sp: float in [0.0, 1.0, 1.25, 1.6, 2.2]:
				for mode in 3:
					await _fresh(j, "", awake)
					var base := float(_p.stats.base[&"aspd"])
					if sp > 0.0:
						_p.stats.base[&"aspd"] = sp
					else:
						sp = base
					_p.stats._dirty = true
					_dts = [PackedFloat32Array([1.0 / 60.0]), PackedFloat32Array([1.0 / 30.0]), PackedFloat32Array([0.0167, 0.021, 0.0167, 0.034, 0.012, 0.05])][mode]
					_body(HOME + Vector2(0.0, -70.0))
					await _sec(0.9)
					if steer:
						Pad.set_touch_stick(Vector2(0.0, -1.0), true)
					await _sec(0.5)
					_steps.clear()
					await _sec(3.4)
					var bad := 0
					for i in range(1, _steps.size()):
						if _steps[i] != (_steps[i - 1] + 1) % _p.job.combo_len:
							bad += 1
					var s := ""
					for i in mini(_steps.size(), 16):
						s += str(_steps[i] + 1)
					var line := "combo %s%s %s aspd=%.2f dt=%s swings=%d broken=%d %s" % [j, " awake" if awake else "", "walk" if steer else "stand", sp,
						["1/60", "1/30", "uneven"][mode], _steps.size(), bad, s]
					if bad > 0 or _steps.size() < 4:
						_ck(false, line)
					else:
						_ok += 1
	_dts = PackedFloat32Array([1.0 / 60.0])
