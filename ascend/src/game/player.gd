class_name Player
extends Actor
## The stick figure the player controls: stats, hooks, the action system (basic combo, skill,
## sub skill, dash), damage intake and drawing. Job-specific behaviour lives in src/jobs/*.gd.

const ACCEL := 3200.0
const DECEL := 4200.0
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

var cd_skill := Cooldown.new()
var cd_sub := Cooldown.new()
var cd_dash := Cooldown.new()
var sub_skill: Dictionary = {}     # {"label": String, "cd": float, "cast": Callable(p) -> Dictionary}

var invuln_until: float = 0.0
var mercy_until: float = 0.0
var _mercy_tone: bool = false     # the mercy blink currently holds the body in its flat tone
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
	# mercy: the figure blinks flat grey (never see-through), once the red of the blow is off it
	var blink_on := G.t < mercy_until and G.t > mercy_until - Cfg.MERCY_TIME + 0.14 and int(G.t * 24.0) % 2 == 0
	if blink_on != _mercy_tone:
		_mercy_tone = blink_on
		if blink_on:
			tone_hold(Pal.MID)
		else:
			tone_clear()
	queue_redraw()


func _tick_move(dt: float) -> void:
	var mult := 1.0
	if acting():
		mult = float(act.get("move", 0.2))
	if stun_t > 0.0 or input_locked:
		mult = 0.0
	var want := Pad.stick * stats.get_stat(&"move") * mult * speed_mul()
	var rate := ACCEL if want.length_squared() > vel.length_squared() else DECEL
	if want.dot(vel) < 0.0:
		rate *= 1.5
	vel = vel.move_toward(want, rate * dt)
	position += vel * dt
	var sp := vel.length()
	if sp > 8.0:
		run_phase += sp * dt * RUN_PHASE_PER_PX
		if not acting():
			face_dir(vel)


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
	var can_cancel := free or f >= float(act.get("cancel", 0.7))
	var dash_ok := can_cancel
	if not dash_ok and act.get("dash_cancel", act.get("kind", &"") == &"basic"):
		dash_ok = f < float(act.get("strike_t", 0.0))
	if dash_ok and cd_dash.ready() and Pad.take(&"dash", 0.6):
		start_action(_dash_action())
		return
	if not can_cancel:
		return
	if job.skill_label != "" and Pad.peek(&"skill") and cd_skill.ready():
		Pad.take(&"skill")
		var a := job.skill(self)
		if not a.is_empty():
			cast_id += 1
			var cd := job.skill_cooldown(self)
			cd_skill.start(skill_cd_for(cd), maxf(cd * 0.4, 1.5))
			start_action(a)
			emit1(&"skill", &"skill")
			return
	if not sub_skill.is_empty() and Pad.peek(&"sub") and cd_sub.ready():
		Pad.take(&"sub")
		var cast: Callable = sub_skill.cast
		var a2: Dictionary = cast.call(self)
		if not a2.is_empty():
			cast_id += 1
			var cd2: float = sub_skill.cd
			cd_sub.start(skill_cd_for(cd2), maxf(cd2 * 0.4, 1.5))
			start_action(a2)
			emit1(&"skill", &"sub")
			return
	if job.combo_len > 0 and (auto_target() != null or Pad.take(&"attack") or Pad.down(&"attack")):
		if G.t > combo_reset_at:
			combo_step = 0
		var step := combo_step % job.combo_len
		var b := job.basic(self, step)
		if not b.is_empty():
			combo_step = (step + 1) % job.combo_len
			start_action(b)


## AUTO-ATTACK: the nearest live enemy within the job's engage range (null = nothing to hit).
func auto_target() -> Enemy:
	var best: Enemy = null
	var best_d := job.engage_range * maxf(1.0, area())
	for e: Enemy in world.enemies:
		if e.dead or not e.targetable or e.state == &"spawn":
			continue
		var d := position.distance_to(e.position) - e.radius
		if d < best_d:
			best_d = d
			best = e
	return best


func start_action(a: Dictionary) -> void:
	if acting():
		_end_action(true)
	Rig.copy(_blend_from, pose)
	_blend_t = BLEND_TIME
	act = a
	_act_serial += 1
	act_t = 0.0
	_ev_i = 0
	_lunge_prev = 0.0
	var d := float(a.get("dur", 0.3))
	act_dur = maxf(0.05, d / stats.get_stat(&"aspd")) if a.get("aspd", false) else d
	_choose_aim(a)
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
	if a.has("lunge"):
		var l: Dictionary = a.lunge
		var from := float(l.get("from", 0.0))
		var to := float(l.get("to", 0.3))
		var u := Mx.ease(Mx.E.OUT_CUBIC, clampf((f - from) / maxf(to - from, 0.001), 0.0, 1.0))
		var step := (u - _lunge_prev) * float(l.get("dist", 0.0))
		_lunge_prev = u
		if a.get("kind", &"") == &"basic" and Pad.stick.length() > 0.25:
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


func _choose_aim(a: Dictionary) -> void:
	var mode: String = a.get("aim", "auto")
	if mode == "keep":
		return
	var stick := Pad.stick
	var has_stick := stick.length() > 0.5
	aim_target = null
	if mode == "auto":
		var rng := float(a.get("aim_range", job.aim_range))
		var best: Enemy = null
		var best_score := INF
		for e: Enemy in world.enemies:
			if e.dead or not e.targetable:
				continue
			var v := e.position - position
			var dist := v.length() - e.radius
			if dist > rng:
				continue
			if has_stick and absf(stick.angle_to(v)) > deg_to_rad(65.0) and dist > 40.0:
				continue
			var score := dist
			if v.x * facing > 0.0:
				score -= 30.0
			if score < best_score:
				best_score = score
				best = e
		if best != null:
			aim_target = best
			var v2 := best.position - position
			aim = v2.normalized() if v2.length() > 4.0 else Vector2(facing, 0)
			face_dir(aim)
			return
	if has_stick:
		aim = stick.normalized()
	elif vel.length() > 40.0:
		aim = vel.normalized()
	else:
		aim = Vector2(facing, 0)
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


func _dash_action() -> Dictionary:
	return {
		"id": &"dash", "kind": &"dash", "dur": DASH_TIME, "move": 0.0, "aim": "keep", "cancel": 0.75, "aim_pose": 0.0,
		"pose_fn": func(_p: Player, _f: float, out: PackedFloat32Array) -> void: Rig.copy(out, DASH_POSE),
		"on_start": _dash_start, "on_update": _dash_update, "on_end": _dash_end,
	}


func _dash_start(_p: Player) -> void:
	var stick := Pad.stick
	_dash_dir = stick.normalized() if stick.length() > 0.3 else Vector2(facing, 0)
	_dash_from = position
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
	var u := Mx.ease(Mx.E.OUT_QUAD, f)
	position = Mx.clamp_to_rect(_dash_from + _dash_dir * DASH_DIST * u, Cfg.ARENA, Cfg.ARENA_PAD)
	_ghost_t += dt
	if _ghost_t >= 0.035:
		_ghost_t = 0.0
		G.fx.ghost(self, 0.22)


func _dash_end(_p: Player, _interrupted: bool) -> void:
	vel = _dash_dir * stats.get_stat(&"move") * 0.6
	emit2(&"dash", _dash_from, position)


# --- damage intake --------------------------------------------------------------------------------------

## Called by the world when an enemy attack lands on the player. Returns true if damage was taken.
func take_hit(h: Hit) -> bool:
	if dead or G.cheat_invincible:
		return false
	if is_invuln():
		if acting() and act.get("kind", &"") == &"dash" or G.t < invuln_until and G.t >= mercy_until:
			emit1(&"dodge", h)
			G.fx.text(chest() + Vector2(0, -40), "회피", Pal.DARK, 22)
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
	var big := h.amount >= max_hp * 0.2
	var d := h.dir if h.dir != Vector2.ZERO else (position - h.origin)
	if d.length_squared() < 0.0001:
		d = Vector2(-facing, 0.0)
	# the whole figure blinks: two frames of white, then flat red for as long as the freeze holds
	hit_blink(Pal.LIGHT, Pal.HURT, 0.017, 0.05)
	jitter = 0.05
	hit_squash(d, 0.3 if big else 0.22)
	hit_reel(d, 0.34 if big else 0.24)
	if not is_armored():
		if acting() and act.get("kind", &"") != &"skill":
			_end_action(true)
		stun_t = 0.3 if big else 0.2
		knockback(d, maxf(h.knock, 60.0 if big else 36.0), 12.0 if big else 6.0)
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
	if _mercy_tone:
		_mercy_tone = false
		tone_clear()
	world.on_player_dead()


func heal(n: float, show: bool = true) -> float:
	if dead or n <= 0.0:
		return 0.0
	var got := minf(n, max_hp - hp)
	hp += got
	if show and got >= 1.0:
		G.fx.text(chest() + Vector2(0, -34), "+%d" % int(round(got)), Pal.DARK, 22)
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
