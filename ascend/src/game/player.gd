class_name Player
extends Actor
## The stick figure the player controls: stats, hooks, the action system (basic combo, skill,
## sub skill, dash), damage intake and drawing. Job-specific behaviour lives in src/jobs/*.gd.

const ACCEL := 3600.0             # px/s²: full speed two frames after the first-frame kick
const DECEL := 4400.0             # a stop takes about three frames: crisp, with a trace of weight
const TURN_BOOST := 1.6           # × rate while the stick pulls against the current velocity
const START_KICK := 0.5           # share of the wanted speed the hero already has on the first frame
const WALL_SLIDE := 0.6           # how much of a diagonal push into the border is kept along it
const BODY_PUSH := 90.0           # px/s enemy bodies push the hero out of an overlap (far below his own speed)
const BODY_SLOW := 0.55           # speed factor while wading into an enemy body: slowed, never locked
const LUNGE_GUESS := 24.0         # lunge assumed for a combo step that has not been swung yet
const ESCAPE_DIRS := 12           # directions an idle dash chooses between
const ESCAPE_ROOM := 260.0        # ... more room than this around the landing spot is not worth more
const MOVE_K_RATE := 2.5          # per second: how fast the run speed eases between "running" and "swinging on the run"
const DASH_CARRY := 1.5           # x run speed: the most momentum a dash hands on when it ends or is cut short
const DASH_SKID := 0.6            # x run speed: what is left of it when nobody steers (a short skid)
const SKILL_DASH_WAIT := 1.0      # s a dash tapped during the hero's own skill waits for the skill to let go
const DASH_DIST := 170.0
const DASH_TIME := 0.16
const DASH_IFRAMES := 0.22
const BLEND_TIME := 0.06
const RUN_PHASE_PER_PX := 0.052

var stats := Stats.new()
var job: Job
var sub_job: Job = null            # job whose legacy was inherited (draws its accessory)
var legacy: Dictionary = {}        # the chosen legacy entry
var awakened: bool = false
var vars: Dictionary = {}          # free-form state for jobs / augments

var vel: Vector2 = Vector2.ZERO
var aim: Vector2 = Vector2.RIGHT   # unit vector of the current attack direction
var aim_target: Enemy = null
var act: Dictionary = {}           # current action ({} = none)
var act_t: float = 0.0
var act_dur: float = 0.0
var combo_step: int = 0
var combo_reset_at: float = 0.0
var swing_id: int = 0
var cast_id: int = 0
var connected_swing: int = -1
var kills: int = 0
var combo_hits: int = 0            # HUD 연타 counter
var best_combo: int = 0
var combo_until: float = 0.0

var auto_tgt: Enemy = null         # the enemy the auto-attack is locked on (kept until another is clearly closer)
var _strike_f: float = 0.0         # fraction of the running action at which its first strike lands
var _track: bool = false           # the running basic still re-aims at its target (until the strike)
var _lunge_memo := PackedFloat32Array()   # per combo step: how far that swing lunges when the stick is idle
var _move_k: float = 1.0           # movement multiplier in use (eased between a free run and a swing on the run)
var _dash_f: float = 0.0           # how far the running dash has got (0..1)
var _skill_rt: float = -1.0        # real time the skill that keeps the hero busy started (< 0: none)

var cd_skill := Cooldown.new()
var cd_sub := Cooldown.new()
var cd_dash := Cooldown.new()
var sub_skill: Dictionary = {}     # {"label": String, "cd": float, "cast": Callable(p) -> Dictionary}

var invuln_until: float = 0.0
var mercy_until: float = 0.0
var armor_until: float = 0.0
var shield: float = 0.0
var cloaked: bool = false           # body not drawn (blinks)
var input_locked: bool = false
var buffs: Array[Dictionary] = []  # HUD chips: {"id", "glyph", "until", "dur", "stacks"}

var pose := Rig.new_pose()
var j := Rig.Joints.new()
var run_phase: float = 0.0
var anim_time: float = 0.0

var _hooks: Dictionary = {}
var _ev_i: int = 0
var _act_serial: int = 0
var _lunge_prev: float = 0.0
var _blend_from := Rig.new_pose()
var _target := Rig.new_pose()
var _loco := Rig.new_pose()        # locomotion pose used for the free-legs layer
var _loco_idle := Rig.new_pose()
var _leg_run: float = 0.0          # 0 = standing legs, 1 = running legs (smoothed)
var _blend_t: float = 0.0
var _dash_from: Vector2
var _dash_dir: Vector2
var _ghost_t: float = 0.0
var _ls_t: float = 0.0
var _ls_healed: float = 0.0
var _death_t: float = 0.0
var _regen_acc: float = 0.0

static var HURT_POSE: PackedFloat32Array = Rig.pose({
	"torso": -16, "head": 12, "armF": -40, "elbowF": 50, "armB": 60, "elbowB": 40, "legF": 22, "kneeF": 26, "legB": -24, "kneeB": 20,
})
static var DASH_POSE: PackedFloat32Array = Rig.pose({
	"torso": 58, "head": -34, "armF": -62, "elbowF": 12, "armB": -78, "elbowB": 10, "legF": 62, "kneeF": 70, "legB": -52, "kneeB": 8, "rootY": 12,
})
static var DOWN_POSE: PackedFloat32Array = Rig.pose({
	"torso": 80, "head": 10, "armF": 150, "elbowF": 20, "armB": 100, "elbowB": 30, "legF": 70, "kneeF": 10, "legB": 50, "kneeB": 30, "rot": 8, "rootY": 34,
})


func _init() -> void:
	radius = Cfg.PLAYER_RADIUS
	body_h = Rig.BODY_H
	flash_col = Ink.RED


# --- setup ----------------------------------------------------------------------------------------

func set_job(new_job: Job) -> void:
	off_owner(&"job")
	job = new_job
	var b: Dictionary = Stats.DEFAULT_BASE.duplicate()
	for k in new_job.base_stats:
		b[StringName(k)] = float(new_job.base_stats[k])
	stats.base = b
	stats._dirty = true
	max_hp = stats.get_stat(&"max_hp")
	hp = max_hp
	combo_step = 0
	act = {}
	auto_tgt = null
	_track = false
	_lunge_memo.resize(maxi(new_job.combo_len, 0))
	_lunge_memo.fill(LUNGE_GUESS)
	new_job.equip(self)
	Rig.copy(pose, new_job.stance)


func set_legacy(from_job: Job, entry: Dictionary) -> void:
	sub_job = from_job
	legacy = entry
	var fn: Callable = entry.get("apply", Callable())
	if fn.is_valid():
		fn.call(self)


func set_sub_skill(label: String, cd: float, cast: Callable) -> void:
	sub_skill = {"label": label, "cd": cd, "cast": cast}


## Re-read max HP after stat changes. A higher max heals by the gain.
func refresh_stats(heal_gain: bool = true) -> void:
	var m := stats.get_stat(&"max_hp")
	if m > max_hp and heal_gain:
		hp += m - max_hp
	max_hp = m
	hp = minf(hp, max_hp)


func atk() -> float:
	return stats.get_stat(&"atk")


func area() -> float:
	return stats.get_stat(&"area")


func dash_cd() -> float:
	return maxf(Cfg.DASH_CD_FLOOR, Cfg.DASH_CD * (1.0 - stats.get_stat(&"dash_cdr")))


func skill_cd_for(base_cd: float) -> float:
	return base_cd * stats.get_stat(&"cd_mul") / (1.0 + stats.get_stat(&"haste"))


# --- hooks ----------------------------------------------------------------------------------------

func on(ev: StringName, fn: Callable, owner_id: StringName = &"") -> void:
	if not _hooks.has(ev):
		_hooks[ev] = []
	_hooks[ev].append([owner_id, fn])


func off_owner(owner_id: StringName) -> void:
	for ev in _hooks:
		var list: Array = _hooks[ev]
		for i in range(list.size() - 1, -1, -1):
			if list[i][0] == owner_id:
				list.remove_at(i)


func emit0(ev: StringName) -> void:
	var list: Array = _hooks.get(ev, [])
	var i := 0
	while i < list.size():
		list[i][1].call()
		i += 1


func emit1(ev: StringName, a: Variant) -> void:
	var list: Array = _hooks.get(ev, [])
	var i := 0
	while i < list.size():
		list[i][1].call(a)
		i += 1


func emit2(ev: StringName, a: Variant, b: Variant) -> void:
	var list: Array = _hooks.get(ev, [])
	var i := 0
	while i < list.size():
		list[i][1].call(a, b)
		i += 1


func _emit_fatal(h: Hit) -> bool:
	var list: Array = _hooks.get(&"fatal", [])
	for entry in list:
		if entry[1].call(h):
			return true
	return false


# --- buffs (HUD chips) ------------------------------------------------------------------------------

func set_buff(id: StringName, glyph: String, dur: float, stacks: int = 1) -> void:
	for b in buffs:
		if b.id == id:
			b.until = G.t + dur
			b.dur = dur
			b.stacks = stacks
			return
	buffs.append({"id": id, "glyph": glyph, "until": G.t + dur, "dur": dur, "stacks": stacks})


func clear_buff(id: StringName) -> void:
	for i in range(buffs.size() - 1, -1, -1):
		if buffs[i].id == id:
			buffs.remove_at(i)


func has_buff(id: StringName) -> bool:
	for b in buffs:
		if b.id == id and b.until > G.t:
			return true
	return false


# --- state queries ------------------------------------------------------------------------------------

func acting() -> bool:
	return not act.is_empty()


func act_frac() -> float:
	return clampf(act_t / act_dur, 0.0, 1.0) if acting() and act_dur > 0.0 else 1.0


func _in_window(key: String) -> bool:
	if not acting() or not act.has(key):
		return false
	var w: Array = act[key]
	var f := act_frac()
	return f >= float(w[0]) and f <= float(w[1])


func is_invuln() -> bool:
	return G.t < invuln_until or _in_window("iframes")


func is_armored() -> bool:
	return G.t < armor_until or _in_window("armor")


func set_invuln(sec: float) -> void:
	invuln_until = maxf(invuln_until, G.t + sec)


## Local figure-space point -> world space (accounts for facing and height).
func to_world(local: Vector2) -> Vector2:
	return position + Vector2(local.x * facing, local.y - z)


func hand_world(front: bool = true) -> Vector2:
	return to_world(j.hand(front))


func teleport(to: Vector2) -> void:
	position = Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD)
	vel = Vector2.ZERO


func face_dir(d: Vector2) -> void:
	if absf(d.x) > 0.12:
		facing = 1 if d.x > 0.0 else -1


# --- main tick ----------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	if dead:
		_death_t += dt
		tick_body(dt)
		Rig.blend(pose, pose, DOWN_POSE, clampf(dt * 9.0, 0.0, 1.0))
		Rig.solve(pose, j)
		queue_redraw()
		return
	stats.tick(G.t)
	var regen := stats.get_stat(&"regen")
	if regen > 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + regen * max_hp * dt)
	_ls_t -= dt
	if _ls_t <= 0.0:
		_ls_t = 1.0
		_ls_healed = 0.0
	if combo_hits > 0 and G.t > combo_until:
		combo_hits = 0
	for i in range(buffs.size() - 1, -1, -1):
		if buffs[i].until <= G.t:
			buffs.remove_at(i)

	if stun_t <= 0.0 and not input_locked:
		_try_start()
	if acting():
		_tick_action(dt)
	_tick_move(dt)
	tick_body(dt)
	cloaked = _in_window("hide")
	if job != null:
		job.update(self, dt)
	emit1(&"update", dt)
	_tick_pose(dt)
	modulate.a = 0.45 if (G.t < mercy_until and int(G.t * 24.0) % 2 == 0) else 1.0
	queue_redraw()


## Movement. The thumb is the only authority: the first frame of a push already moves the hero
## (START_KICK), an auto-attack never slows him below Cfg.BASIC_MOVE_MIN while the thumb steers, the
## court border is slid along, and enemy bodies slow and push but can never hold him.
func _tick_move(dt: float) -> void:
	var steer := Pad.steering()
	var mult := 1.0
	if acting():
		mult = float(act.get("move", 0.2))
		if steer and mult < Cfg.BASIC_MOVE_MIN and act.get("kind", &"") == &"basic":
			# The player did not choose this swing, so it may not take the stick away: from the moment
			# the thumb steers, the swing only owns the upper body (free legs) and the hero keeps moving.
			mult = Cfg.BASIC_MOVE_MIN
			if not act.has("legs"):
				act = act.duplicate()       # job action tables can be shared: never write into them
				act["legs"] = true
		# ... and its recoil (a gun's kick is a knockback the job gives its own hero) may not slide
		# him against the thumb either. A HIT's knockback always comes with a stun: left alone.
		if steer and stun_t <= 0.0 and push != Vector2.ZERO and act.get("kind", &"") == &"basic":
			push = Vector2.ZERO
	if stun_t > 0.0 or input_locked:
		mult = 0.0
	# Running <-> swinging on the run is eased (a swing nobody asked for must not jolt the run);
	# everything else (a skill that roots, a stun, the first step) applies at once.
	if mult >= Cfg.BASIC_MOVE_MIN and _move_k >= Cfg.BASIC_MOVE_MIN:
		_move_k = move_toward(_move_k, mult, MOVE_K_RATE * dt)
	else:
		_move_k = mult
	var top := stats.get_stat(&"move") * _move_k * speed_mul()
	var want := Pad.stick * top
	# The border: a stick pushed diagonally into it keeps most of its speed ALONG it.
	var lo := Cfg.ARENA.position + Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	var hi := Cfg.ARENA.end - Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	var wall_x := (want.x < 0.0 and position.x <= lo.x + 0.5) or (want.x > 0.0 and position.x >= hi.x - 0.5)
	var wall_y := (want.y < 0.0 and position.y <= lo.y + 0.5) or (want.y > 0.0 and position.y >= hi.y - 0.5)
	if wall_x or wall_y:
		var full := want.length()
		if wall_x:
			want.x = 0.0
		if wall_y:
			want.y = 0.0
		var along := want.length()
		if along > full * 0.25:
			want *= lerpf(along, full, WALL_SLIDE) / along
	var v2 := vel.length_squared()
	var w2 := want.length_squared()
	if w2 > 0.0 and v2 < top * top * 0.04 and w2 * START_KICK * START_KICK > v2:
		vel = want * START_KICK             # from rest: the very first frame already moves
		v2 = vel.length_squared()
	var rate := ACCEL if w2 > v2 else DECEL
	if want.dot(vel) < 0.0:
		rate *= TURN_BOOST
	vel = vel.move_toward(want, rate * dt)
	# Enemy bodies: wading into one slows the hero, overlapping ones push him out gently.
	var wade := 1.0
	var shove := Vector2.ZERO
	if not (acting() and act.get("kind", &"") == &"dash"):
		for e: Enemy in world.enemies:
			if e.dead or not e.targetable:
				continue
			var off := position - e.position
			var lim := radius + e.radius
			var d2 := off.length_squared()
			if d2 >= lim * lim:
				continue
			var d := sqrt(d2)
			var n := off / d if d > 0.5 else Vector2(-float(facing), 0.0)
			var depth := 1.0 - d / lim              # 0 at the rim, 1 at the centre
			shove += n * depth
			if vel.dot(n) < 0.0:
				wade = minf(wade, lerpf(1.0, BODY_SLOW, minf(depth * 3.0, 1.0)))
	position += vel * (dt * wade)
	if shove != Vector2.ZERO:
		position += shove.limit_length(1.0) * (BODY_PUSH * dt)
	# Stopped by the border: drop the speed into it, or the next push away from it would lag.
	if position.x < lo.x or position.x > hi.x:
		position.x = clampf(position.x, lo.x, hi.x)
		vel.x = 0.0
	if position.y < lo.y or position.y > hi.y:
		position.y = clampf(position.y, lo.y, hi.y)
		vel.y = 0.0
	var sp := vel.length()
	if sp > 8.0:
		# An attack keeps the figure turned to its target: running the other way is a backpedal.
		var back: bool = acting() and vel.x * float(facing) < -0.35 * sp
		run_phase += sp * dt * RUN_PHASE_PER_PX * (-1.0 if back else 1.0)
		if not acting() and absf(vel.x) > sp * 0.3:
			face_dir(vel)                   # (a near-vertical run keeps the facing: no left/right flicker)


func _tick_pose(dt: float) -> void:
	anim_time += dt
	if stun_t > 0.0:
		Rig.copy(_target, HURT_POSE)
	elif acting():
		var f := act_frac()
		if act.has("pose_fn"):
			act.pose_fn.call(self, f, _target)
		elif act.has("clip"):
			Rig.sample(act.clip, f, _target)
		var k := float(act.get("aim_pose", 0.75))
		if k > 0.0:
			# Bend the weapon arm / torso toward the vertical part of the aim.
			var pitch := rad_to_deg(asin(clampf(-aim.y, -1.0, 1.0))) * k
			pitch = clampf(pitch, -70.0, 70.0)
			_target[Rig.ARM_F] += pitch
			_target[Rig.ARM_B] += pitch * 0.6
			_target[Rig.TORSO] -= pitch * 0.18
			_target[Rig.HEAD] -= pitch * 0.2
		if free_legs():
			_overlay_legs(dt)
	elif vel.length() > 30.0:
		job.run_pose(self, _target, run_phase)
	else:
		job.idle_pose(self, _target, anim_time)
	if _blend_t > 0.0:
		_blend_t = maxf(0.0, _blend_t - dt)
		Rig.blend(pose, _blend_from, _target, 1.0 - _blend_t / BLEND_TIME)
	elif acting() or stun_t > 0.0:
		Rig.copy(pose, _target)
	else:
		Rig.blend(pose, pose, _target, clampf(dt * 26.0, 0.0, 1.0))
	Rig.solve(pose, j)


## FREE LEGS: an action that lets the hero move (`"legs": true`, or by default any action whose
## `move` multiplier is >= 0.5) only owns the UPPER body: the legs keep standing / running under it,
## so auto-attacks never root or slide the figure. `"legs": false` = the clip owns the whole body.
func free_legs() -> bool:
	if not acting():
		return false
	if act.has("legs"):
		return bool(act.legs)
	return float(act.get("move", 0.2)) >= 0.5


func _overlay_legs(dt: float) -> void:
	var running := vel.length() > 30.0
	_leg_run = move_toward(_leg_run, 1.0 if running else 0.0, dt * 10.0)
	job.idle_pose(self, _loco_idle, anim_time)
	if _leg_run > 0.0:
		job.run_pose(self, _loco, run_phase)
		Rig.blend(_loco, _loco_idle, _loco, _leg_run)
	else:
		Rig.copy(_loco, _loco_idle)
	_target[Rig.LEG_F] = _loco[Rig.LEG_F]
	_target[Rig.KNEE_F] = _loco[Rig.KNEE_F]
	_target[Rig.LEG_B] = _loco[Rig.LEG_B]
	_target[Rig.KNEE_B] = _loco[Rig.KNEE_B]
	_target[Rig.ROOT_Y] += _loco[Rig.ROOT_Y]


# --- actions --------------------------------------------------------------------------------------------

func _try_start() -> void:
	var free := not acting()
	var f := act_frac()
	var auto: bool = not free and act.get("kind", &"") == &"basic"
	var chain_ok: bool = free or f >= float(act.get("cancel", 0.7))
	# DASH, the reflex. It cuts an auto-attack at ANY moment (the player never chose that swing); it
	# cuts a skill from its cancel point, or before its first strike when the skill allows that.
	var dash_ok: bool = chain_ok or auto
	if not dash_ok and act.get("dash_cancel", false):
		dash_ok = f < float(act.get("strike_t", 0.0))
	# A dash tapped while the hero is busy with his own skill is not lost (the tap used to expire
	# long before the skill's cancel point): it comes out the moment the skill lets go.
	var dash_buf := Cfg.DASH_BUFFER
	if _skill_rt >= 0.0:
		dash_buf = clampf(G.rt - _skill_rt, dash_buf, SKILL_DASH_WAIT)
		if free:
			_skill_rt = -1.0            # the skill is over: the press's last chance
	if dash_ok and cd_dash.ready() and Pad.take(&"dash", dash_buf, Cfg.HOLD_BUFFER):
		start_action(_dash_action())
		return
	# SKILLS, the player's own taps. They interrupt an auto-attack at once too — unless its hit lands
	# within the next few frames: then the hit lands first (never felt, and never a lost hit).
	var cast_ok: bool = chain_ok
	if auto and not cast_ok:
		cast_ok = f >= _strike_f or (_strike_f - f) * act_dur > Cfg.STRIKE_GRACE
	if cast_ok and job.skill_label != "" and cd_skill.ready() and Pad.take(&"skill", Cfg.SKILL_BUFFER, Cfg.HOLD_BUFFER):
		var a := job.skill(self)
		if not a.is_empty():
			cast_id += 1
			var cd := job.skill_cooldown(self)
			cd_skill.start(skill_cd_for(cd), maxf(cd * 0.4, 1.5))
			start_action(a)
			emit1(&"skill", &"skill")
			return
	if cast_ok and not sub_skill.is_empty() and cd_sub.ready() and Pad.take(&"sub", Cfg.SKILL_BUFFER, Cfg.HOLD_BUFFER):
		var cast: Callable = sub_skill.cast
		var a2: Dictionary = cast.call(self)
		if not a2.is_empty():
			cast_id += 1
			var cd2: float = sub_skill.cd
			cd_sub.start(skill_cd_for(cd2), maxf(cd2 * 0.4, 1.5))
			start_action(a2)
			emit1(&"skill", &"sub")
			return
	# AUTO-ATTACK: the basic combo runs by itself while an enemy is in reach, and only then.
	if not chain_ok or job.combo_len <= 0:
		return
	if G.t > combo_reset_at:
		combo_step = 0
	var step := combo_step % job.combo_len
	var reach := engage_reach()
	if Pad.steering() and step < _lunge_memo.size():
		reach = maxf(reach - _lunge_memo[step], reach * 0.4)    # no lunge while the thumb steers: come closer first
	# (the old attack key still swings by hand, also at the air: desktop / dev only)
	if auto_target(reach) == null and not (Pad.take(&"attack") or Pad.down(&"attack")):
		# WALK-CANCEL. Past its cancel point an action is only recovery: the thumb pushing the stick
		# ends it, so the hero never stands waiting for an animation to finish.
		if not free and Pad.steering() and act.get("kind", &"") != &"dash" and float(act.get("move", 0.2)) < 1.0:
			cancel_action()
		return
	var b := job.basic(self, step)
	if not b.is_empty():
		combo_step = (step + 1) % job.combo_len
		start_action(b)
		if step < _lunge_memo.size():
			var l: Dictionary = b.get("lunge", {})
			_lunge_memo[step] = maxf(0.0, float(l.get("dist", 0.0)))


## How close (edge distance, px) an enemy must be for the auto-attack to start.
func engage_reach() -> float:
	return job.engage_range * maxf(1.0, area())


## AUTO-ATTACK target: the nearest live enemy whose edge is within `reach` px (default: the job's
## engage range × area), or null. Spawning and untargetable enemies never count. The choice is
## STICKY: the enemy already being attacked stays the target until another one is closer by more
## than Cfg.TARGET_STICKY px, so two enemies at the same distance never make the hero flip-flop.
func auto_target(reach: float = -1.0) -> Enemy:
	if reach < 0.0:
		reach = engage_reach()
	if not is_instance_valid(auto_tgt) or auto_tgt.dead:
		auto_tgt = null
	var best: Enemy = null
	var best_d := reach
	var held_d := INF
	for e: Enemy in world.enemies:
		if e.dead or not e.targetable or e.state == &"spawn":
			continue
		var d := position.distance_to(e.position) - e.radius
		if e == auto_tgt:
			held_d = d
		if d < best_d:
			best_d = d
			best = e
	if best != null and auto_tgt != null and best != auto_tgt and held_d <= reach and held_d - best_d < Cfg.TARGET_STICKY:
		best = auto_tgt
	auto_tgt = best
	return best


func start_action(a: Dictionary) -> void:
	if acting():
		_end_action(true)
	Rig.copy(_blend_from, pose)
	_blend_t = BLEND_TIME
	act = a
	_act_serial += 1
	act_t = 0.0
	if a.get("kind", &"") != &"skill":
		_skill_rt = -1.0
	elif _skill_rt < 0.0:
		_skill_rt = G.rt                # (a skill made of several actions counts from its first)
	_ev_i = 0
	_lunge_prev = 0.0
	var d := float(a.get("dur", 0.3))
	act_dur = maxf(0.05, d / stats.get_stat(&"aspd")) if a.get("aspd", false) else d
	var evs: Array = a.get("events", [])
	_strike_f = float(a.get("strike_t", float(evs[0].t) if not evs.is_empty() else 0.0))
	_choose_aim(a)
	# A basic keeps re-aiming at its target until the strike, so a swing started on the move still
	# lands on the enemy it was meant for ("aim_track": false turns that off for one action).
	_track = aim_target != null and a.get("kind", &"") == &"basic" and bool(a.get("aim_track", true))
	if a.has("on_start"):
		a.on_start.call(self)


func cancel_action() -> void:
	if acting():
		_end_action(true)


func _end_action(interrupted: bool) -> void:
	var a := act
	act = {}
	if a.get("kind", &"") == &"basic":
		combo_reset_at = G.t + 0.4
	if a.has("on_end"):
		a.on_end.call(self, interrupted)
	Rig.copy(_blend_from, pose)
	_blend_t = BLEND_TIME


func _tick_action(dt: float) -> void:
	var a := act
	var serial := _act_serial
	act_t += dt
	var f := minf(act_t / act_dur, 1.0)
	if _track:
		_track_aim()
		if f >= _strike_f:
			_track = false
	if a.has("lunge"):
		var l: Dictionary = a.lunge
		var from := float(l.get("from", 0.0))
		var to := float(l.get("to", 0.3))
		var u := Mx.ease(Mx.E.OUT_CUBIC, clampf((f - from) / maxf(to - from, 0.001), 0.0, 1.0))
		var step := (u - _lunge_prev) * float(l.get("dist", 0.0))
		_lunge_prev = u
		if a.get("kind", &"") == &"basic" and Pad.steering():
			step = 0.0                  # an auto-attack never drags the hero against the thumb
		if step > 0.0:
			var stop := float(l.get("stop", 38.0))
			if is_instance_valid(aim_target) and not aim_target.dead:
				var gap := position.distance_to(aim_target.position) - stop - aim_target.radius
				step = clampf(step, 0.0, maxf(gap, 0.0))
			position += aim * step
	var evs: Array = a.get("events", [])
	while _ev_i < evs.size() and float(evs[_ev_i].t) <= f:
		var ev: Dictionary = evs[_ev_i]
		_ev_i += 1
		ev.fn.call(self)
		if _act_serial != serial:
			return                      # the event started another action
	if a.has("on_update"):
		a.on_update.call(self, f, dt)
		if _act_serial != serial:
			return
	if f >= 1.0:
		_end_action(false)


## Pre-strike aim of a basic: follow the target; if it died before the swing landed, turn the swing
## onto the next enemy in reach instead of cutting the air.
func _track_aim() -> void:
	var t := aim_target
	if not is_instance_valid(t) or t.dead or not t.targetable:
		t = auto_target()
		aim_target = t
		if t == null:
			_track = false
			return
	var v := t.position - position
	if v.length_squared() > 16.0:
		aim = v.normalized()
		face_dir(aim)


## Where an action points. ONE THUMB: the stick is busy moving the hero (and is zero at the moment a
## button is tapped), so aiming never depends on it being held.
##   "auto"   the enemy the auto-attack is locked on if it is within the action's aim range, else the
##            nearest enemy in that range; nobody in range → like "stick"
##   "stick"  the stick if it is held, else where it was pushed within the last Cfg.DASH_DIR_MEMORY
##            seconds, else toward the nearest enemy anywhere on the court, else the old aim / facing
##   "keep"   untouched
func _choose_aim(a: Dictionary) -> void:
	var mode: String = a.get("aim", "auto")
	if mode == "keep":
		return
	aim_target = null
	if mode == "auto":
		var rng := float(a.get("aim_range", job.aim_range))
		if a.get("kind", &"") == &"basic":
			rng = maxf(rng, engage_reach())
		var best: Enemy = null
		var best_score := INF
		for e: Enemy in world.enemies:
			if e.dead or not e.targetable:
				continue
			var dist := position.distance_to(e.position) - e.radius
			if dist > rng:
				continue
			var score := dist
			if e == auto_tgt:
				score -= 2.0 * Cfg.TARGET_STICKY    # skills go where the basic attacks already go
			if score < best_score:
				best_score = score
				best = e
		if best != null:
			aim_target = best
			var v2 := best.position - position
			aim = v2.normalized() if v2.length() > 4.0 else Vector2(facing, 0)
			face_dir(aim)
			return
	var stick := Pad.stick
	var pushed := _pushed_dir(a.get("kind", &""))
	if stick.length() > 0.5:
		aim = stick.normalized()
	elif pushed != Vector2.ZERO:
		aim = pushed
	else:
		var near := world.nearest_enemy(position)
		if near != null and near.position.distance_squared_to(position) > 16.0:
			aim = (near.position - position).normalized()
		elif vel.length() > 40.0:
			aim = vel.normalized()
		elif aim.x * float(facing) <= 0.0:
			aim = Vector2(facing, 0)        # (else: keep the last aim, it already agrees with the facing)
	face_dir(aim)


## Allocate a new basic swing id and fire the "basic_swing" hook. Call once per swing.
func begin_swing(tag: StringName = &"") -> int:
	swing_id += 1
	emit2(&"basic_swing", swing_id, tag)
	return swing_id


## Sector strike in the aim direction. reach is scaled by the area stat. Returns the hit count.
func melee(h: Hit, reach: float, half_deg: float, forward: float = 0.0) -> int:
	if h.src == &"basic" and h.swing_id == 0:
		h.swing_id = begin_swing(h.tag)
	if h.src == &"skill" or h.src == &"sub":
		h.cast_id = cast_id
	h.origin = position
	if h.dir == Vector2.ZERO:
		h.dir = aim
	return world.strike_sector(position + aim * forward, reach * area(), aim, deg_to_rad(half_deg), h)


## Where the thumb was pushing when it left the stick for the button that started this action:
## captured at the press (a buffered tap keeps its direction however late it comes out), else the
## last push if it is still fresh. ZERO: nowhere.
func _pushed_dir(kind: StringName) -> Vector2:
	if kind == &"dash" or kind == &"skill" or kind == &"sub":
		var at_press := Pad.press_dir(kind)
		if at_press != Vector2.ZERO:
			return at_press
	return Pad.recent_dir()


func _dash_action() -> Dictionary:
	return {
		"id": &"dash", "kind": &"dash", "dur": DASH_TIME, "move": 0.0, "aim": "keep", "cancel": 0.75, "aim_pose": 0.0,
		"pose_fn": func(_p: Player, _f: float, out: PackedFloat32Array) -> void: Rig.copy(out, DASH_POSE),
		"on_start": _dash_start, "on_update": _dash_update, "on_end": _dash_end,
	}


func _dash_start(_p: Player) -> void:
	# One thumb: the tap that dashes is the thumb LEAVING the stick. So: the stick if it is held,
	# else where it was pushed a moment ago, else the way out of trouble.
	var stick := Pad.stick
	_dash_dir = stick.normalized() if stick.length() > 0.3 else _pushed_dir(&"dash")
	if _dash_dir == Vector2.ZERO:
		_dash_dir = _escape_dir()
	_dash_from = position
	_dash_f = 0.0
	face_dir(_dash_dir)
	vel = Vector2.ZERO
	set_invuln(DASH_IFRAMES)
	cd_dash.start(dash_cd(), Cfg.DASH_CD_FLOOR)
	_ghost_t = 0.0
	Sfx.play(&"dash")
	G.fx.dust(position, 5)
	G.fx.ghost(self, 0.24)
	pop_squash(1.22, 0.82)
	emit1(&"dash_start", _dash_dir)


func _dash_update(_p: Player, f: float, dt: float) -> void:
	# The burst is over once the dash is no faster than a run: a thumb that is steering takes over
	# right there, so a dash flows into the run without the dip of its last frames.
	if f > 0.5 and Pad.steering() and _dash_speed(f) <= stats.get_stat(&"move") * speed_mul():
		_end_action(false)
		return
	_dash_f = f
	var u := Mx.ease(Mx.E.OUT_QUAD, f)
	position = Mx.clamp_to_rect(_dash_from + _dash_dir * DASH_DIST * u, Cfg.ARENA, Cfg.ARENA_PAD)
	_ghost_t += dt
	if _ghost_t >= 0.035:
		_ghost_t = 0.0
		G.fx.ghost(self, 0.22)


## Speed of the dash (px/s) at fraction `f`: the slope of its ease-out curve.
func _dash_speed(f: float) -> float:
	return 2.0 * (1.0 - clampf(f, 0.0, 1.0)) * DASH_DIST / DASH_TIME


## The dash hands its momentum on: it ends (or is cut by an attack) at the speed it has, never at a
## dead stop followed by a restart. Steering: along the stick, at least at run speed. Nobody
## steering: a short skid along the dash.
func _dash_end(_p: Player, _interrupted: bool) -> void:
	var top := stats.get_stat(&"move") * speed_mul()
	var carry := minf(_dash_speed(_dash_f), top * DASH_CARRY)
	if Pad.steering():
		var sd := Pad.stick.normalized()
		vel = sd * maxf(top, carry * maxf(0.0, sd.dot(_dash_dir)))
	else:
		vel = _dash_dir * minf(carry, top * DASH_SKID)
	emit2(&"dash", _dash_from, position)


## A dash tapped while standing (nothing held, nothing remembered) means "get me OUT":
##   1. out of the warning the hero stands in, by the shortest way (the most urgent warning first);
##   2. THROUGH a shockwave that is about to arrive (the i-frames carry him across its edge);
##   3. to the most open spot a dash can reach: far from every enemy, not into another warning, not
##      into the border — which, with a single enemy near, is simply "away from it";
##   4. with nobody on the court: the way he faces.
func _escape_dir() -> Vector2:
	var out := Vector2.ZERO
	var soonest := INF
	for t: Telegraph in world.telegraphs:
		if t.fired or t.cancelled:
			continue
		var left := t.dur - t.t
		if left < soonest and t.contains(position, radius * 2.0 + 16.0):
			soonest = left
			out = _way_out(t)
	if out != Vector2.ZERO:
		return _open_dir(out)
	for ring: Dictionary in world.rings:
		if bool(ring.done):
			continue
		var c: Vector2 = ring.pos
		var dist := position.distance_to(c)
		var gap := dist - float(ring.r)
		if gap > 0.0 and gap < float(ring.speed) * 0.35 and dist > 1.0:
			return (c - position) / dist
	var near := world.nearest_enemy(position)
	if near == null:
		return Vector2(facing, 0)
	var away := position - near.position
	away = away.normalized() if away.length_squared() > 1.0 else Vector2(-facing, 0)
	var best := away
	var best_score := -INF
	for k in ESCAPE_DIRS:
		var d := away.rotated(TAU * float(k) / float(ESCAPE_DIRS))
		var land := Mx.clamp_to_rect(position + d * DASH_DIST, Cfg.ARENA, Cfg.ARENA_PAD)
		var room := ESCAPE_ROOM                 # px to the nearest enemy from where the dash lands
		for e: Enemy in world.enemies:
			if not e.dead and e.targetable:
				room = minf(room, land.distance_to(e.position) - e.radius)
		var score := room + land.distance_to(position) * 0.5 + d.dot(away) * 24.0
		for t: Telegraph in world.telegraphs:
			if not t.fired and not t.cancelled and t.contains(land, radius * 2.0):
				score -= 400.0
		if score > best_score:
			best_score = score
			best = d
	return best


## Shortest way out of a warning shape for a body standing in it.
func _way_out(t: Telegraph) -> Vector2:
	var v := position - t.pos
	var d := v.length()
	match t.shape:
		Telegraph.Shape.SECTOR:
			if d < 6.0:
				return -t.dir                      # at the apex: step behind the swing
			var ang := t.dir.angle_to(v)
			var side := t.half - absf(ang)
			if t.half < PI * 0.5 - 0.05 and side >= 0.0 and d * sin(side) < t.r - d:
				var sgn := 1.0 if ang >= 0.0 else -1.0
				return t.dir.rotated(sgn * (t.half + PI * 0.5))    # across the nearer edge of the fan
			return v / d
		Telegraph.Shape.STRIP:
			var along := v.dot(t.dir)
			var lat := t.dir.cross(v)
			if t.length - along < t.width * 0.5 - absf(lat):
				return t.dir                       # the far end is the nearest edge
			var nrm := t.dir.orthogonal()
			if absf(lat) > 1.0:
				return nrm * (-1.0 if lat > 0.0 else 1.0)
			return nrm if (position + nrm * 100.0).length_squared() < (position - nrm * 100.0).length_squared() else -nrm
	if d > 3.0:
		return v / d
	if t.owner != null and is_instance_valid(t.owner) and t.owner.position.distance_squared_to(position) > 9.0:
		return (position - t.owner.position).normalized()
	return Vector2(-facing, 0)


## `d`, or a neighbouring direction when `d` would spend most of the dash against the border.
func _open_dir(d: Vector2) -> Vector2:
	var best := d
	var best_run := _dash_run(d)
	if best_run >= DASH_DIST * 0.6:
		return d
	for k: float in [0.5, -0.5, 1.0, -1.0]:
		var c := d.rotated(k * PI * 0.5)
		var run := _dash_run(c)
		if run > best_run + 20.0:
			best_run = run
			best = c
	return best


func _dash_run(d: Vector2) -> float:
	return Mx.clamp_to_rect(position + d * DASH_DIST, Cfg.ARENA, Cfg.ARENA_PAD).distance_to(position)


# --- damage intake --------------------------------------------------------------------------------------

## Called by the world when an enemy attack lands on the player. Returns true if damage was taken.
func take_hit(h: Hit) -> bool:
	if dead or G.cheat_invincible:
		return false
	if is_invuln():
		if acting() and act.get("kind", &"") == &"dash" or G.t < invuln_until and G.t >= mercy_until:
			emit1(&"dodge", h)
			G.fx.text(chest() + Vector2(0, -40), "회피", Ink.INK, 22)
			Sfx.play(&"ui_ready", 0.7, 1.5)
		return false
	h.amount = h.amount * (1.0 - stats.get_stat(&"def")) * stats.get_stat(&"taken_mul")
	emit1(&"pre_hurt", h)
	if h.amount <= 0.0:
		return false
	var dmg := h.amount
	if shield > 0.0:
		var absorbed := minf(shield, dmg)
		shield -= absorbed
		dmg -= absorbed
		if shield <= 0.0:
			emit1(&"shield_break", h)
	hp -= dmg
	mercy_until = G.t + Cfg.MERCY_TIME
	invuln_until = maxf(invuln_until, mercy_until)
	flash = 0.1
	pop_squash(0.85, 1.12)
	var big := h.amount >= max_hp * 0.2
	if not is_armored():
		if acting() and act.get("kind", &"") != &"skill":
			_end_action(true)
		stun_t = 0.3 if big else 0.2
		var d := h.dir if h.dir != Vector2.ZERO else (position - h.origin)
		knockback(d, maxf(h.knock, 60.0 if big else 36.0))
	Feel.player_hurt(self, h, big)
	emit1(&"hurt", h)
	if hp <= 0.0:
		if _emit_fatal(h):
			hp = maxf(hp, 1.0)
		else:
			hp = 0.0
			_die()
	return true


func _die() -> void:
	dead = true
	act = {}
	vel = Vector2.ZERO
	modulate.a = 1.0
	world.on_player_dead()


func heal(n: float, show: bool = true) -> float:
	if dead or n <= 0.0:
		return 0.0
	var got := minf(n, max_hp - hp)
	hp += got
	if show and got >= 1.0:
		G.fx.text(chest() + Vector2(0, -34), "+%d" % int(round(got)), Ink.INK, 22)
	return got


## Lifesteal with the 5%-of-max-HP-per-second cap.
func lifesteal(dmg: float) -> void:
	var ls := stats.get_stat(&"lifesteal")
	if ls <= 0.0:
		return
	var room := max_hp * 0.05 - _ls_healed
	var got := heal(minf(dmg * ls, room), false)
	_ls_healed += got


func add_shield(n: float) -> void:
	shield = minf(maxf(shield, n), max_hp * 0.4)


func note_hit() -> void:
	combo_hits += 1
	best_combo = maxi(best_combo, combo_hits)
	combo_until = G.t + Cfg.COMBO_TIMEOUT


# --- drawing --------------------------------------------------------------------------------------------

func _draw() -> void:
	if cloaked:
		return
	var jx := sin(G.rt * 90.0) * 3.0 if jitter > 0.0 else 0.0
	draw_set_transform(Vector2(jx, -z), 0.0, Vector2(facing * squash.x, squash.y))
	var col := flash_col if flash > 0.0 else Ink.INK
	if job != null:
		job.draw_back(self, j)
	var list: Array = _hooks.get(&"draw_back", [])
	for entry in list:
		entry[1].call(self, j)
	Rig.draw(self, j, col)
	if job != null:
		job.draw_front(self, j)
	if sub_job != null:
		sub_job.draw_accessory(self, j)
	list = _hooks.get(&"draw_front", [])
	for entry in list:
		entry[1].call(self, j)
	draw_set_transform(Vector2(0.0, -z), 0.0, Vector2.ONE)
	if job != null:
		job.draw_world(self, self)
	list = _hooks.get(&"draw_world", [])
	for entry in list:
		entry[1].call(self)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
