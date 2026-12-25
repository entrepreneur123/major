extends Node
## Test autopilot: plays the game through Pad exactly like a (decent) human would — approaches the
## nearest enemy, attacks, casts skills when they are up, and dashes out of telegraphs.
## Prints one "BOT {...}" JSON line when the run ends (death, --stop-stage, or --quit-after).

var _dodge_until: float = 0.0
var _strafe: float = 1.0
var _strafe_t: float = 0.0
var _last_stage: int = 0
var _stop_stage: int = 0
var _done: bool = false
var _dmg_taken: float = 0.0
var _last_hp: float = -1.0
var _stage_times: Array = []
var _stage_start_rt: float = 0.0


func _ready() -> void:
	_stop_stage = int(G.args.get("stop-stage", "0"))
	G.on_bot_over(_on_over)
	G.bot_node = self


func _process(_delta: float) -> void:
	var w := G.world
	if w == null or _done:
		return
	var p := w.player
	var d := w.director
	if d.stage != _last_stage:
		if _last_stage > 0:
			_stage_times.append([_last_stage, snappedf(d.run_time - _stage_start_rt, 0.1)])
		_stage_start_rt = d.run_time
		_last_stage = d.stage
		if _stop_stage > 0 and d.stage > _stop_stage:
			finish("stop-stage")
			return
	if _last_hp >= 0.0 and p.hp < _last_hp:
		_dmg_taken += _last_hp - p.hp
	_last_hp = p.hp
	if p.dead or w.paused:
		Pad.bot_stick = Vector2.ZERO
		Pad.release(&"attack")
		return
	_think(w, p)


func _think(w: World, p: Player) -> void:
	if G.args.has("idle"):
		Pad.bot_stick = Vector2.ZERO
		return
	# 1) danger: a telegraph that covers us and is about to fire
	var danger: Telegraph = null
	for t in w.telegraphs:
		if t.fired or t.cancelled or t.amount <= 0.0:
			continue
		if t.dur - t.t < 0.45 and t.contains(p.position, Cfg.PLAYER_RADIUS + 10.0):
			danger = t
			break
	if danger != null and not G.args.has("nododge"):
		var away := p.position - danger.pos
		if danger.shape == Telegraph.Shape.STRIP:
			away = danger.dir.orthogonal()
			if away.dot(p.position - danger.pos) < 0.0:
				away = -away
		if away.length() < 1.0:
			away = Vector2.RIGHT.rotated(G.rt * 3.0)
		Pad.bot_stick = away.normalized()
		if p.cd_dash.ready() and G.rt > _dodge_until:
			Pad.press(&"dash")
			Pad.release(&"dash")
			_dodge_until = G.rt + 0.25
		Pad.release(&"attack")
		return
	# 2) enemy projectiles heading at us: sidestep
	for pr in w.projectiles:
		if pr.team == 1 and not pr.dead:
			var to_me := p.position - pr.position
			if to_me.length() < 150.0 and pr.vel.dot(to_me) > 0.0:
				Pad.bot_stick = pr.vel.orthogonal().normalized() * _strafe
				Pad.release(&"attack")
				return
	# 3) fight
	var e := w.nearest_enemy(p.position)
	if e == null:
		# walk back toward the centre between waves, pick up orbs
		var goal := Vector2.ZERO
		if not w.orbs.is_empty():
			goal = w.orbs[0].pos
		var v := goal - p.position
		Pad.bot_stick = v.normalized() if v.length() > 40.0 else Vector2.ZERO
		Pad.release(&"attack")
		return
	var to := e.position - p.position
	var dist := to.length() - e.radius
	var reach := p.job.aim_range * 0.42
	_strafe_t -= get_process_delta_time()
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(0.8, 1.8)
		_strafe = -_strafe
	if dist > reach:
		Pad.bot_stick = to.normalized()
	else:
		Pad.bot_stick = to.orthogonal().normalized() * _strafe * 0.35
	if dist < p.job.aim_range * 0.9:
		Pad.press(&"attack")
	else:
		Pad.release(&"attack")
	if p.job.skill_label != "" and p.cd_skill.ready() and dist < 190.0:
		Pad.press(&"skill")
		Pad.release(&"skill")
	if not p.sub_skill.is_empty() and p.cd_sub.ready() and dist < 190.0:
		Pad.press(&"sub")
		Pad.release(&"sub")


func _on_over(res: Dictionary) -> void:
	finish("dead", res)


func finish(why: String, res: Dictionary = {}) -> void:
	if _done:
		return
	_done = true
	var w := G.world
	var p := w.player
	var names: Array = []
	for c: Dictionary in w.director.picks:
		names.append("%d:%s" % [int(c.get("stage", 0)), c.get("name", "?")])
	var out := {
		"end": why, "stage": w.director.stage, "time": snappedf(w.director.run_time, 0.1), "kills": p.kills,
		"best_combo": p.best_combo, "hp": snappedf(p.hp, 0.1), "max_hp": snappedf(p.max_hp, 0.1), "dmg_taken": snappedf(_dmg_taken, 1.0),
		"job": p.job.id if p.job != null else &"", "awakened": p.awakened, "picks": names, "stage_times": _stage_times,
		"frames": G.frame, "seed": G.seed_base, "missing_sfx": Sfx.missing_ids(),
	}
	print("BOT ", JSON.stringify(out))
	if not G.args.has("shots") and why != "quit":
		get_tree().quit()
