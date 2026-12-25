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
	"torso": -22, "spine": -20, "head": 14, "armF": 40, "elbowF": 44, "armB": 62, "elbowB": 40, "legF": 24, "kneeF": 20, "legB": -24, "kneeB": 26,
})
static var DASH_POSE: PackedFloat32Array = Rig.pose({
	"torso": 64, "spine": -10, "head": -36, "armF": -70, "elbowF": 8, "armB": -94, "elbowB": 6, "strAB": 0.18,
	"legF": 60, "kneeF": 92, "legB": -60, "kneeB": 4, "strLB": 0.26, "rootY": 10,
})
static var DOWN_POSE: PackedFloat32Array = Rig.pose({
	"rot": -90, "torso": 9, "spine": 6, "head": 16, "armF": 174, "elbowF": 12, "armB": 14, "elbowB": 10,
	"legF": 6, "kneeF": 4, "legB": 34, "kneeB": 62, "rootY": 40.5, "air": 1,
})

# ---- body animation shared by every job (the figure faces right; see Rig for the channels) ----
const DEATH_LEN := 0.9
const SKID_LEN := 0.34
const LAND_LEN := 0.3

## Struck from the front: SNAP back (squashed, head left behind), hold it a beat, stagger the
## other way. Played over the length of the stun; the stance takes over from the last key.
static var HURT_B: Array = Rig.clip(Rig.STANCE, [
	{"t": 0.0, "p": {"torso": -27, "spine": -30, "head": 30, "armF": 104, "elbowF": 16, "armB": 34, "elbowB": 44, "strAF": 0.12,
		"legF": 26, "kneeF": 10, "legB": -22, "kneeB": 30, "rootX": -5, "squash": -0.1, "headSq": 0.12, "twist": -3}},
	{"t": 0.3, "hold": true, "p": {"torso": -32, "head": 20, "squash": -0.06, "armF": 112, "armB": 40}},
	{"t": 0.66, "p": {"torso": -15, "spine": -8, "head": -16, "armF": -22, "elbowF": 44, "armB": 62, "elbowB": 50,
		"legF": 20, "kneeF": 22, "legB": -26, "kneeB": 20, "rootX": -2, "squash": 0.05, "headSq": -0.06}, "e": "out_back"},
	{"t": 1.0, "p": {"torso": -5, "spine": -2, "head": -6, "armF": 6, "elbowF": 34, "armB": 16, "elbowB": 34,
		"legF": 14, "kneeF": 14, "legB": -16, "kneeB": 14}, "e": "in_out_sine"},
])
## Struck from behind: pitched forward over the front knee.
static var HURT_F: Array = Rig.clip(Rig.STANCE, [
	{"t": 0.0, "p": {"torso": 36, "spine": 30, "head": -34, "armF": -52, "elbowF": 16, "armB": -76, "elbowB": 12, "strAB": 0.12,
		"legF": 34, "kneeF": 34, "legB": -18, "kneeB": 6, "rootX": 5, "squash": -0.1, "headSq": 0.12, "twist": 3}},
	{"t": 0.3, "hold": true, "p": {"torso": 41, "head": -24, "squash": -0.06, "armB": -84}},
	{"t": 0.66, "p": {"torso": 22, "spine": 12, "head": 14, "armF": 34, "elbowF": 40, "armB": -18, "elbowB": 40,
		"legF": 30, "kneeF": 30, "legB": -14, "kneeB": 18, "rootX": 2, "squash": 0.05, "headSq": -0.06}, "e": "out_back"},
	{"t": 1.0, "p": {"torso": 9, "spine": 5, "head": 4, "armF": 20, "elbowF": 32, "armB": -8, "elbowB": 28,
		"legF": 18, "kneeF": 18, "legB": -12, "kneeB": 12}, "e": "in_out_sine"},
])
## Dash: thrown flat and long along the line of travel, gathering into a crouch on arrival.
static var DASH: Array = Rig.clip(Rig.STANCE, [
	{"t": 0.0, "p": {"torso": 60, "spine": -12, "head": -34, "armF": -66, "elbowF": 8, "strAF": 0.1, "armB": -90, "elbowB": 6, "strAB": 0.2,
		"legF": 56, "kneeF": 98, "legB": -58, "kneeB": 2, "strLB": 0.3, "rootY": 9, "twist": 3}},
	{"t": 0.4, "p": {"torso": 68, "spine": -6, "head": -40, "armF": -78, "elbowF": 4, "strAF": 0.14, "armB": -100, "elbowB": 4, "strAB": 0.22,
		"legF": 70, "kneeF": 84, "legB": -64, "kneeB": 6, "strLB": 0.22, "rootY": 11, "twist": 3}, "e": "spline"},
	{"t": 0.78, "p": {"torso": 46, "spine": 12, "head": -24, "armF": -34, "elbowF": 30, "armB": -58, "elbowB": 20,
		"legF": 52, "kneeF": 62, "legB": -34, "kneeB": 30, "rootY": 7}, "e": "spline"},
	{"t": 1.0, "p": {"torso": 28, "spine": 18, "head": -14, "armF": 8, "elbowF": 52, "armB": -40, "elbowB": 32,
		"legF": 36, "kneeF": 46, "legB": -28, "kneeB": 42, "rootY": 3, "squash": -0.13}, "e": "spline"},
])
## Death: knocked off the feet, hangs, lands flat on the back, bounces once, lies still.
static var DEATH: Array = Rig.clip(Rig.STANCE, [
	{"t": 0.0, "p": {"rot": -16, "torso": -14, "spine": -32, "head": 28, "armF": 96, "elbowF": 10, "strAF": 0.15, "armB": 72, "elbowB": 20,
		"legF": 40, "kneeF": 16, "legB": 8, "kneeB": 34, "rootY": -7, "rootX": -2, "air": 1, "squash": 0.12, "headSq": 0.06}},
	{"t": 0.2, "p": {"rot": -58, "torso": -8, "spine": -24, "head": 32, "armF": 124, "elbowF": 22, "armB": 98, "elbowB": 30,
		"legF": 64, "kneeF": 30, "legB": 30, "kneeB": 48, "rootY": -17, "rootX": -11, "air": 1, "squash": 0.04}, "e": "spline"},
	{"t": 0.42, "p": {"rot": -98, "torso": 4, "spine": -8, "head": 20, "armF": 144, "elbowF": 16, "armB": 120, "elbowB": 20,
		"legF": 74, "kneeF": 22, "legB": 46, "kneeB": 40, "rootY": 13, "rootX": -19, "air": 1}, "e": "spline"},
	{"t": 0.5, "p": {"rot": -90, "torso": 2, "spine": 12, "head": 6, "armF": 160, "elbowF": 6, "armB": 150, "elbowB": 8,
		"legF": 52, "kneeF": 40, "legB": 34, "kneeB": 52, "rootY": 41.5, "rootX": -21, "air": 1, "squash": -0.24, "headSq": -0.22}, "e": "in_quad"},
	{"t": 0.62, "p": {"rot": -84, "torso": 8, "spine": -8, "head": 22, "armF": 128, "elbowF": 26, "armB": 104, "elbowB": 30,
		"legF": 82, "kneeF": 34, "legB": 60, "kneeB": 44, "rootY": 33, "rootX": -23, "air": 1, "squash": 0.07}, "e": "out_quad"},
	{"t": 0.8, "p": {"rot": -90, "torso": 9, "spine": 6, "head": 14, "armF": 174, "elbowF": 10, "armB": 14, "elbowB": 10,
		"legF": 8, "kneeF": 6, "legB": 34, "kneeB": 62, "rootY": 40.5, "rootX": -24, "air": 1, "squash": -0.07}, "e": "in_quad"},
	{"t": 1.0, "prev": true, "p": {"squash": 0, "head": 16, "legF": 6, "kneeF": 4, "elbowF": 12}, "e": "settle"},
], {"lag": {"head": 0.03}})
## ADDITIVE layers (offsets on top of whatever the body is doing; rootX / rootY move the hip over planted feet).
static var ZERO: PackedFloat32Array = Rig.new_pose()
## Stopping from a run: the body is thrown back over braced legs, rocks forward past upright, settles.
static var SKID: Array = Rig.clip(ZERO, [
	{"t": 0.0, "p": {"torso": -15, "spine": -12, "head": 12, "armF": 30, "elbowF": -8, "armB": 34, "elbowB": -6, "rootX": -5, "rootY": 3.5, "squash": -0.05}},
	{"t": 0.26, "p": {"torso": -8, "spine": -6, "head": 4, "armF": 14, "armB": 16, "rootX": -3, "rootY": 2}, "e": "out_quad"},
	{"t": 0.58, "p": {"torso": 5, "spine": 4, "head": -4, "armF": -8, "armB": -8, "rootX": 1.6, "rootY": 0.6, "squash": 0.02}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
## Arriving from a dash: sink into the legs, spring back up a little too far, settle.
static var LAND: Array = Rig.clip(ZERO, [
	{"t": 0.0, "p": {"squash": -0.13, "rootY": 5, "torso": 9, "spine": 10, "head": -8, "armF": 16, "armB": -14}},
	{"t": 0.36, "p": {"squash": 0.05, "rootY": -1, "torso": -3, "spine": -3, "head": 3}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "settle"},
])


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
	modulate.a = 0.45 if (G.t < mercy_until and int(G.t * 24.0) % 2 == 0) else 1.0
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
	var sp := vel.length()
	var kind: StringName = act.get("kind", &"") if acting() else &""
	# The thumb asks for movement: the legs "run" from the first frame of the push and all the way
	# through a reversal (the speed passes through zero there) — never an upright frame in between.
	var pushing := kind == &"" and stun_t <= 0.0 and not input_locked and Pad.stick.length() > 0.3
	var moving := sp > 30.0 or pushing
	_note_events(dt, sp, moving, kind)
	var legs_run := false             # the run cycle drives the legs this tick
	var plant := true                 # ... otherwise the feet belong to the ground (see _plant_feet)

	# --- the primary pose ---
	if stun_t > 0.0:
		Rig.sample(HURT_F if _hurt_fwd else HURT_B, _hurt_t / _hurt_len, _target)
		_keep_weapons()
	elif acting():
		var f := act_frac()
		if kind == &"dash":
			Rig.sample(DASH, f, _target)
			_keep_weapons()
			plant = false
		elif act.has("pose_fn"):
			act.pose_fn.call(self, f, _target)
		elif act.has("clip"):
			Rig.sample(act.clip, f, _target)
		var k := float(act.get("aim_pose", 0.75))
		if k > 0.0:
			# Bend the striking limbs / torso toward the vertical part of the aim.
			var pitch := rad_to_deg(asin(clampf(-aim.y, -1.0, 1.0))) * k
			pitch = clampf(pitch, -70.0, 70.0)
			_target[Rig.ARM_F] += pitch
			_target[Rig.ARM_B] += pitch * float(act.get("aim_back", 0.6))
			_target[Rig.LEG_F] += clampf(pitch * float(act.get("aim_leg", 0.0)), -34.0, 42.0)
			_target[Rig.TORSO] -= pitch * 0.18
			_target[Rig.HEAD] -= pitch * 0.2
		if free_legs():
			_overlay_legs(dt)
			legs_run = _leg_run > 0.0
		if kind != &"dash":
			# basics step with their lunges; a skill keeps its authored glide unless it asks
			plant = bool(act.get("plant", kind == &"basic"))
	elif moving:
		legs_run = true
		var gait := _gait(sp)
		job.run_pose(self, _target, _legs_phase(dt))
		if gait < 1.0:
			# a light tilt of the stick: smaller, quicker steps, less lean, less bounce
			job.idle_pose(self, _loco, anim_time)
			if pushing:
				# digging in / pivoting: the body stays LOW over bent legs until the speed is there
				var low := 1.0 - gait
				Rig.plant(_loco, _loco, 0.0, 5.5 * low)
				_loco[Rig.TORSO] += 10.0 * low
				_loco[Rig.SPINE] += 8.0 * low
				_loco[Rig.HEAD] -= 6.0 * low
			Rig.blend(_target, _loco, _target, gait)
		if _start_k > 0.0:
			# the body leans into the first steps
			var e := _start_k * _start_k
			_target[Rig.TORSO] += 13.0 * e
			_target[Rig.SPINE] += 9.0 * e
			_target[Rig.HEAD] -= 7.0 * e
			_target[Rig.SQUASH] -= 0.05 * e
	else:
		job.idle_pose(self, _target, anim_time)
		if _skid_t < SKID_LEN:
			_add_layer(SKID, _skid_t / SKID_LEN, true)
	if _land_t < LAND_LEN and stun_t <= 0.0 and kind != &"dash":
		_add_layer(LAND, _land_t / LAND_LEN, not moving and not acting())

	# --- into the pose: snap on a hit, a short cross-fade into / out of actions, else ease ---
	if stun_t > 0.0:
		_blend_t = 0.0
		Rig.copy(pose, _target)
	elif _blend_t > 0.0:
		_blend_t = maxf(0.0, _blend_t - dt)
		# fast actions get a shorter fade so their anticipation still reads
		var span := minf(BLEND_TIME, act_dur * 0.15) if acting() else BLEND_TIME
		var u := clampf((BLEND_TIME - _blend_t) / maxf(span, 0.001), 0.0, 1.0)
		Rig.blend(pose, _blend_from, _target, u * u * (3.0 - 2.0 * u))
		if u >= 1.0:
			_blend_t = 0.0
	elif acting():
		Rig.copy(pose, _target)
	else:
		var k_in := 1.0 - exp(-dt * 24.0)
		if legs_run:
			# The run cycle is already a smooth curve and its planted foot travels back at exactly
			# the ground's speed. Easing toward it made the pose LAG the cycle: the planted foot
			# crept forward (20 px a step at full speed) and the stride shrank as the cadence rose.
			# At full stride the cycle is shown as authored; the ease only covers getting there.
			var g := _gait(sp)
			k_in = lerpf(k_in, 1.0, g * g)
		Rig.blend(pose, pose, _target, k_in)

	# --- secondary motion on top (head trails, torso rocks, arms / weapons overshoot) ---
	Rig.follow(_mo, pose, _out, dt)
	if legs_run and not acting():
		_out[Rig.ROOT_Y] = pose[Rig.ROOT_Y]       # the cycle's own bounce keeps the planted foot ON the floor
	if stun_t <= 0.0 and kind != &"dash":
		# Actor.squash (a pop on a landing, a recoil) bends the POSE, not the canvas: the line keeps
		# its weight and the head stays a head. Hurt and dash bring their own squash in their clips.
		_out[Rig.SQUASH] += squash.y - 1.0
	_plant_feet(_out, dt, plant and not legs_run, stun_t > 0.0 or (acting() and kind != &"dash"))
	Rig.solve(_out, j, 1.0, dt)


## Edge detection for the body animation: a new hit, starting / stopping, the end of a dash, a
## turn, a respawn. Everything runs on the world dt (hitstop and slow motion included).
func _note_events(dt: float, sp: float, moving: bool, kind: StringName) -> void:
	if _death_t != _death_mark or _dead_open:
		# back from the dead (tick() only advances _death_t while dead): start clean
		_death_mark = _death_t
		_dead_open = false
		_mo.reset()
		j.cut()
		_ft_clear()
		_hurt_t = 9.0
		_skid_t = 9.0
		_land_t = 9.0
		_start_k = 0.0
		_face_prev = facing
	if stun_t > _stun_prev + 0.0001:
		_hurt_begin()
	else:
		_hurt_t += dt
	_stun_prev = stun_t
	if moving and not _was_moving and kind == &"" and stun_t <= 0.0:
		_start_k = 1.0
		_skid_t = 9.0
	elif not moving and _was_moving and _speed_peak > 170.0 and kind == &"" and stun_t <= 0.0:
		_skid_t = 0.0
		Rig.copy(_blend_from, pose)       # 3 frames from the last stride into the braced pose
		_blend_t = BLEND_TIME * 0.6
	else:
		_skid_t += dt
	_speed_peak = maxf(sp, _speed_peak - 900.0 * dt)
	_was_moving = moving
	_start_k = maxf(0.0, _start_k - dt * 7.0)
	if kind == &"dash":
		_was_dash = true
		_land_t = 9.0
	elif _was_dash:
		_was_dash = false
		_land_t = 0.0
	else:
		_land_t += dt
	if facing != _face_prev:
		_face_prev = facing
		if kind == &"" and stun_t <= 0.0:
			# The drawing flips at once (it must: attacks aim that way). What carries over is the
			# weight: a body that leaned one way now leans BACK, and swings through upright.
			pose[Rig.TORSO] = -pose[Rig.TORSO]
			pose[Rig.SPINE] = -pose[Rig.SPINE]
			pose[Rig.HEAD] = -pose[Rig.HEAD]
			pose[Rig.ROOT_X] = -pose[Rig.ROOT_X]


## A hit just landed: SNAP into the reaction (no blend, no smear). Called from the tick, or from
## _draw when the world froze (hitstop) before the next tick: the freeze frame must BE the hit pose.
func _hurt_begin() -> void:
	_hurt_len = clampf(stun_t, 0.12, 0.5)
	_stun_prev = stun_t
	_hurt_t = 0.0
	_hurt_fwd = push.x * facing > absf(push.y) * 0.5      # shoved the way it faces = struck from behind
	_blend_t = 0.0
	Rig.sample(HURT_F if _hurt_fwd else HURT_B, 0.0, _target)
	_keep_weapons()
	Rig.copy(pose, _target)
	Rig.follow(_mo, pose, _out, 0.0)
	_plant_feet(_out, 0.0, true, true)    # the feet stay where they stood: only the body is thrown
	Rig.solve(_out, j, 1.0, 0.0)


## Hurt / dash poses are job-agnostic: keep the way this job holds its weapons.
func _keep_weapons() -> void:
	_target[Rig.WEAPON_F] = job.stance[Rig.WEAPON_F]
	_target[Rig.WEAPON_B] = job.stance[Rig.WEAPON_B]


## Add an ADDITIVE clip to the target pose. `planted`: its rootX / rootY move the hip over the
## feet (the legs follow by IK) instead of sliding the whole figure.
func _add_layer(c: Array, t01: float, planted: bool) -> void:
	Rig.sample(c, t01, _add)
	for ch in Rig.N:
		if ch == Rig.ROOT_X or ch == Rig.ROOT_Y or ch == Rig.SMEAR:
			continue
		_target[ch] += _add[ch]
	if planted:
		Rig.plant(_target, _target, _add[Rig.ROOT_X], _add[Rig.ROOT_Y])


## Run-cycle phase for the legs. It follows run_phase, except that
##   - the cycle plays BACKWARD while the hero backs away from what it is facing (attacking one
##     way, moving the other): no moonwalk;
##   - small steps are QUICK steps: below full speed the stride shrinks with _gait(), so the
##     cadence rises by as much and the planted foot keeps pace with the ground at any speed.
## Call once per tick.
func _legs_phase(dt: float) -> float:
	var sp := vel.length()
	var sgn := -1.0 if vel.x * facing < -0.35 * maxf(sp, 1.0) else 1.0
	var g := _gait(sp)
	if sp > 8.0:
		_ph_legs += sgn * sp * dt * RUN_PHASE_PER_PX / maxf(g, 0.4)
	if sgn > 0.0 and g >= 1.0:
		# at full stride drift back in step with run_phase (footfall effects key on it)
		var off := _ph_legs - run_phase
		_ph_legs += move_toward(off, roundf(off / TAU) * TAU, dt * 1.5) - off
	return _ph_legs


## How much of the run cycle the legs show at this speed (0 = standing, 1 = the full stride).
func _gait(sp: float) -> float:
	return smoothstep(30.0, 150.0, sp)


## PLANTED FEET. Whenever the run cycle is not driving the legs, the feet belong to the GROUND.
## The pose says where each foot stands under the body; when the body is carried along the ground
## (a basic's lunge, a knock-back, the last slide of a stop) or — `hip_shift`, during actions — a
## clip moves the hips (rootX), a foot the pose keeps on the floor stays where it is in the world
## — the leg follows by IK — until its place has moved STEP_REACH px away. Then ONE foot at a time takes a quick step to it; a foot the
## leg can no longer reach is dragged. Authored leg motion is untouched: only what the BODY
## travelled is owed (`_ft_debt`), and a foot that owes nothing is exactly where the clip put it.
const STEP_REACH := 12.0     # px a foot may be left behind before it steps
const STEP_T := 0.085        # seconds a step takes
const STEP_FAST := 0.032     # ... when the body is being thrown forward (a lunge): one in-between
const STEP_HOLD := 0.075     # ... and the foot left behind waits this long before it follows
const STEP_LIFT := 10.0      # px the stepping foot comes off the floor at most

func _plant_feet(ps: PackedFloat32Array, dt: float, active: bool, hip_shift: bool = false) -> void:
	var face := float(facing)
	var moved := position - _ft_body
	_ft_body = position
	if hip_shift:
		moved.x += face * (ps[Rig.ROOT_X] - _ft_rx)       # the clip leans the hips over the feet
	_ft_rx = ps[Rig.ROOT_X]
	if facing != _ft_face:
		# a flip mirrors the drawing: front and back foot trade places, the silhouette stays
		_ft_face = facing
		var d_swap := _ft_debt[0]
		_ft_debt[0] = _ft_debt[1]
		_ft_debt[1] = d_swap
		d_swap = _ft_from[0]
		_ft_from[0] = _ft_from[1]
		_ft_from[1] = d_swap
		var u_swap := _ft_u[0]
		_ft_u[0] = _ft_u[1]
		_ft_u[1] = u_swap
		u_swap = _ft_dur[0]
		_ft_dur[0] = _ft_dur[1]
		_ft_dur[1] = u_swap
		moved = Vector2.ZERO
	if ps[Rig.AIR] > 0.5 or ps[Rig.ROT] != 0.0 or z > 0.5 or moved.length_squared() > 6400.0:
		_ft_clear()                   # off the floor, rolling, or teleported: nothing is owed
		return
	# where the pose puts the feet: figure space relative to the hip centre (x forward, y down)
	var hb := ps[Rig.HIPS]
	var a := deg_to_rad(ps[Rig.LEG_F])
	var l := 1.0 + ps[Rig.STR_LF]
	var ff := Vector2(hb + sin(a) * Rig.L_THIGH * l, cos(a) * Rig.L_THIGH * l)
	a -= deg_to_rad(ps[Rig.KNEE_F])
	ff += Vector2(sin(a), cos(a)) * (Rig.L_SHIN * l)
	a = deg_to_rad(ps[Rig.LEG_B])
	l = 1.0 + ps[Rig.STR_LB]
	var fb := Vector2(-hb + sin(a) * Rig.L_THIGH * l, cos(a) * Rig.L_THIGH * l)
	a -= deg_to_rad(ps[Rig.KNEE_B])
	fb += Vector2(sin(a), cos(a)) * (Rig.L_SHIN * l)
	var low := maxf(ff.y, fb.y)
	var on_f := ff.y > low - 3.5      # the pose keeps this foot on the floor
	var on_b := fb.y > low - 3.5
	for i in 2:
		if not active or not (on_f if i == 0 else on_b):
			_ft_debt[i] *= exp(-dt * 36.0)        # the pose (or the run cycle) owns this foot: let go of it
			_ft_u[i] = -1.0
		elif _ft_u[i] >= 0.0:
			_ft_from[i] -= moved
		else:
			_ft_debt[i] -= moved
	_ft_hold -= dt
	if active and _ft_u[0] < 0.0 and _ft_u[1] < 0.0 and _ft_hold <= 0.0:
		var d0 := _ft_debt[0].length() if on_f else 0.0
		var d1 := _ft_debt[1].length() if on_b else 0.0
		if d0 > STEP_REACH or d1 > STEP_REACH:
			var pick := 0 if d0 > d1 else 1
			if on_f and on_b and absf(d0 - d1) < 3.0:
				# both were left behind by the same move: the foot on the side the body went leads
				pick = 0 if (ff.x - fb.x) * (-_ft_debt[0].x * face) >= 0.0 else 1
			_ft_from[pick] = _ft_debt[pick]
			_ft_u[pick] = 0.0
			# a lunge is over in three frames: the foot that leads it is in the air on the first
			# of them and lands on the next, under the strike
			_ft_dur[pick] = STEP_FAST if dt > 0.0 and moved.length() > 480.0 * dt else STEP_T
	for i in 2:
		if _ft_u[i] < 0.0:
			continue
		_ft_u[i] += dt / _ft_dur[i]
		if _ft_u[i] >= 1.0:
			_ft_u[i] = -1.0
			_ft_debt[i] = Vector2.ZERO
			if _ft_dur[i] < STEP_T:
				_ft_hold = STEP_HOLD              # the lunge is HELD before the other foot follows
		else:
			var u := _ft_u[i]
			_ft_debt[i] = _ft_from[i] * (1.0 - u * u * (3.0 - 2.0 * u))
	if _ft_debt[0].length_squared() < 0.04 and _ft_debt[1].length_squared() < 0.04:
		return                        # nothing is owed: the legs are exactly as authored
	# The feet are apart from where the pose wants them: the hips SINK between them (a lunge is
	# low), which is also what lets a leg reach further back.
	var xf := ff.x - hb + _ft_debt[0].x * face
	var xb := fb.x + hb + _ft_debt[1].x * face
	var far := maxf(absf(xf) if on_f else 0.0, absf(xb) if on_b else 0.0)
	var sink := clampf((far - 24.0) * 0.6, 0.0, 12.0)
	for i in 2:
		var f := ff if i == 0 else fb
		var x := xf if i == 0 else xb
		if not (on_f if i == 0 else on_b):
			# The pose holds this foot in the air (a kick, a raised knee): the leg stays exactly
			# as authored. Only what it still owed when it left the floor fades out over it.
			if _ft_debt[i].length_squared() >= 1.0:
				Rig.leg_ik(ps, i == 0, x, f.y, maxf(0.14, ps[Rig.STR_LF + i]))
			continue
		var y := f.y - sink
		if _ft_u[i] >= 0.0:
			var arc := sin(PI * _ft_u[i])
			if (on_b if i == 0 else on_f):
				y -= arc * clampf(_ft_from[i].length() * 0.3, 2.5, STEP_LIFT)
			else:
				ps[Rig.ROOT_Y] -= arc * 2.5       # the other foot is in the air: a small hop
		var reach := sqrt(maxf(_FT_REACH * _FT_REACH - y * y, 16.0))
		if absf(x) > reach:
			# out of reach: the foot drags along at the end of the leg
			var nx := signf(x) * reach
			if _ft_u[i] < 0.0:
				_ft_debt[i].x += (nx - x) * face
			x = nx
		Rig.leg_ik(ps, i == 0, x, y, 0.0 if _ft_u[i] >= 0.0 else 0.14)     # a foot in the air does not stretch


func _ft_clear() -> void:
	_ft_debt[0] = Vector2.ZERO
	_ft_debt[1] = Vector2.ZERO
	_ft_u[0] = -1.0
	_ft_u[1] = -1.0
	_ft_hold = 0.0
	_ft_body = position
	_ft_face = facing


## FREE LEGS: an action that lets the hero move (`"legs": true`, or by default any action whose
## `move` multiplier is >= 0.5) only owns the UPPER body: the legs keep standing / running under it,
## so auto-attacks never root or slide the figure. `"legs": false` = the clip owns the whole body.
func free_legs() -> bool:
	if not acting():
		return false
	if act.has("legs"):
		return bool(act.legs)
	return float(act.get("move", 0.2)) >= 0.5


## Standing still, a free-legs clip keeps its OWN legs (its step-in, its planted feet). As soon as
## the hero moves, the run cycle takes the legs, the hips and the bounce over.
func _overlay_legs(dt: float) -> void:
	_leg_run = move_toward(_leg_run, _gait(vel.length()), dt * 9.0)
	if _leg_run <= 0.0:
		return
	job.run_pose(self, _loco, _legs_phase(dt))
	var k := _leg_run * _leg_run * (3.0 - 2.0 * _leg_run)
	for ch: int in LEG_CHANNELS:
		_target[ch] += (_loco[ch] - _target[ch]) * k
	_target[Rig.ROOT_Y] += _loco[Rig.ROOT_Y] * k
	_target[Rig.SQUASH] += _loco[Rig.SQUASH] * k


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

# State of the body animation (see _tick_pose). `pose` is the primary pose; `_out` is what is drawn.
const LEG_CHANNELS: Array[int] = [Rig.LEG_F, Rig.KNEE_F, Rig.LEG_B, Rig.KNEE_B, Rig.AIR, Rig.HIPS, Rig.STR_LF, Rig.STR_LB, Rig.BOW_LF, Rig.BOW_LB]
var _mo := Rig.Motion.new()
var _out := Rig.new_pose()
var _add := Rig.new_pose()
var _hurt_t: float = 9.0
var _hurt_len: float = 0.2
var _hurt_fwd: bool = false
var _stun_prev: float = 0.0
var _was_moving: bool = false
var _speed_peak: float = 0.0
var _start_k: float = 0.0
var _skid_t: float = 9.0
var _was_dash: bool = false
var _land_t: float = 9.0
var _face_prev: int = 1
var _ph_legs: float = 0.0
const _FT_REACH := Rig.STAND_H * 1.12
var _ft_debt := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])    # what each planted foot owes the body's travel (world px): front, back
var _ft_from := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])    # ... at the start of its step
var _ft_u := PackedFloat32Array([-1.0, -1.0])                       # step progress 0..1 (-1 = planted)
var _ft_dur := PackedFloat32Array([STEP_T, STEP_T])                 # ... and how long this step takes
var _ft_body: Vector2 = Vector2.ZERO                                # position on the last tick
var _ft_rx: float = 0.0                                             # ... and the pose's rootX
var _ft_hold: float = 0.0
var _ft_face: int = 1
var _death_mark: float = 0.0      # _death_t the last time the hero was seen alive
var _dead_open: bool = false
var _dead_j := Rig.Joints.new()
var _dead_pose := Rig.new_pose()
var _dead_seen: float = 0.0
var _dead_face: int = 1


## Horizontal draw scale of the figure (+1 faces right): the facing, or the side a dead hero fell to.
func draw_face() -> float:
	return float(_dead_face) if dead else float(facing)


func _draw() -> void:
	if cloaked:
		return
	if not dead and stun_t > _stun_prev + 0.0001:
		_hurt_begin()             # struck since the last tick, and the world may be frozen: show it NOW
	var fig := _dead_figure() if dead else j
	var face := draw_face()
	var jx := sin(G.rt * 90.0) * 3.0 if jitter > 0.0 else 0.0
	draw_set_transform(Vector2(jx, -z), 0.0, Vector2(face, 1.0))      # squash lives in the pose (see _tick_pose)
	var col := flash_col if flash > 0.0 else Pal.DARK
	if job != null:
		job.draw_back(self, fig)
	var list: Array = _hooks.get(&"draw_back", [])
	for entry in list:
		entry[1].call(self, fig)
	Rig.draw(self, fig, col, Pal.LIGHT, 2.0, Pal.LIGHT, -1.0, Rig.HEAD_RING)
	if job != null:
		job.draw_front(self, fig)
	if sub_job != null:
		sub_job.draw_accessory(self, fig)
	list = _hooks.get(&"draw_front", [])
	for entry in list:
		entry[1].call(self, fig)
	draw_set_transform(Vector2(0.0, -z), 0.0, Vector2.ONE)
	if job != null:
		job.draw_world(self, self)
	list = _hooks.get(&"draw_world", [])
	for entry in list:
		entry[1].call(self)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The fallen hero. tick() only advances _death_t for a dead player, so the fall is posed here:
## sampled on the world clock (it holds through hitstop and stretches in slow motion).
func _dead_figure() -> Rig.Joints:
	if not _dead_open:
		_dead_open = true
		_dead_seen = 0.0
		_dead_j.cut()
		# always fall AWAY from the blow
		_dead_face = -facing if push.x * facing > absf(push.y) * 0.5 else facing
	var t := _death_t - _death_mark
	Rig.sample(DEATH, t / DEATH_LEN, _dead_pose)
	_dead_pose[Rig.WEAPON_F] = job.stance[Rig.WEAPON_F] if job != null else 0.0
	_dead_pose[Rig.WEAPON_B] = job.stance[Rig.WEAPON_B] if job != null else 0.0
	Rig.solve(_dead_pose, _dead_j, 1.0, maxf(t - _dead_seen, 0.0))
	_dead_seen = t
	return _dead_j
