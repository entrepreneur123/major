class_name Player
extends Actor
## The stick figure the player controls: stats, hooks, the action system (basic combo, skill,
## sub skill), damage intake and drawing. Job-specific behaviour lives in src/jobs/*.gd.
##
## THERE IS NO DODGE. Moving is the hero's only defence, so the stick is tuned to be exact: the first
## frame of a push already moves (START_KICK), a reversal keeps nothing of the old direction, a
## release stops within three frames. (`cd_dash` / `dash_cd()` are kept as inert names so older
## callers still compile; no action of kind &"dash" exists any more.)

const ACCEL := 4200.0             # px/s²: full speed two frames after the first-frame kick
const DECEL := 4400.0             # a stop takes about three frames: crisp, with a trace of weight
const TURN_BOOST := 1.6           # × rate while the stick pulls across the current velocity
const START_KICK := 0.6           # share of the wanted speed the hero already has on the first frame
const WALL_SLIDE := 0.6           # how much of a diagonal push into the border is kept along it
const BODY_PUSH := 90.0           # px/s enemy bodies push the hero out of an overlap (far below his own speed)
const BODY_SLOW := 0.55           # speed factor while wading into an enemy body: slowed, never locked
const LUNGE_GUESS := 24.0         # lunge assumed for a combo step that has not been swung yet
const MOVE_K_RATE := 2.5          # per second: how fast the run speed eases between "running" and "swinging on the run"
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
var _connected: PackedInt32Array = [-1, -1, -1, -1, -1, -1, -1, -1]      # the last swings that did
var kills: int = 0
var combo_hits: int = 0            # HUD 연타 counter
var best_combo: int = 0
var combo_until: float = 0.0

var auto_tgt: Enemy = null         # the enemy the auto-attack is locked on (kept until another is clearly closer)
var _strike_f: float = 0.0         # fraction of the running action until which it follows its target
var _hit_f: float = 0.0            # ... and at which its first strike lands ("hit_t" where that is later)
var _track: bool = false           # the running basic still re-aims at its target (until the strike)
var _lunge_memo := PackedFloat32Array()   # per combo step: how far that swing lunges when the stick is idle
var _move_k: float = 1.0           # movement multiplier in use (eased between a free run and a swing on the run)

var cd_skill := Cooldown.new()
var cd_sub := Cooldown.new()
var cd_dash := Cooldown.new()      # INERT (there is no dash): never started, always ready. Kept for old callers.
var sub_skill: Dictionary = {}     # {"label": String, "cd": float, "cast": Callable(p) -> Dictionary, "icon": StringName}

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
var big: float = 1.0              # how large he is drawn (거인): his hands and his chest grow along, the place where he can be hit does not
var wide: float = 1.0             # ... and how much wider his blows are (area())
var anim_time: float = 0.0

var _hooks: Dictionary = {}
var _keeps: Dictionary = {}          # keep(): card id -> [read, write]
var _ev_i: int = 0
var _act_serial: int = 0
var _lunge_prev: float = 0.0
var _clip_f: float = 0.0           # the action clip: where the last tick left it, and where it was drawn
var _clip_s: float = 0.0
var _blend_from := Rig.new_pose()
var _target := Rig.new_pose()
var _loco := Rig.new_pose()        # locomotion pose used for the free-legs layer
var _loco_idle := Rig.new_pose()
var _leg_run: float = 0.0          # 0 = standing legs, 1 = running legs (smoothed)
var _blend_t: float = 0.0
var _blend_len: float = BLEND_TIME # ... out of this many seconds
var _ls_t: float = 0.0
var _ls_healed: float = 0.0
var _death_t: float = 0.0
var _regen_acc: float = 0.0

static var HURT_POSE: PackedFloat32Array = Rig.pose({
	"torso": -22, "spine": -20, "head": 14, "armF": 40, "elbowF": 44, "armB": 62, "elbowB": 40, "legF": 24, "kneeF": 20, "legB": -24, "kneeB": 26,
})
static var DOWN_POSE: PackedFloat32Array = Rig.pose({
	"rot": -90, "torso": 9, "spine": 6, "head": 16, "armF": 174, "elbowF": 12, "armB": 14, "elbowB": 10,
	"legF": 6, "kneeF": 4, "legB": 34, "kneeB": 62, "rootY": 40.5, "air": 1,
})

# ---- body animation shared by every job (the figure faces right; see Rig for the channels) ----
const DEATH_LEN := 0.9
const SKID_LEN := 0.34

## Struck from the front: the blow lifts the hero onto the back foot — chest and head thrown
## back in one bow, the front knee jerked up, one arm flung high and the other out behind. That
## drawing is held (hitstop freezes it), then the weight comes down HARD on the front foot, folded
## over it with the head whipping down, and rocks back up. Played over the length of the stun;
## the stance takes over from the last key.
static var HURT_B: Array = Rig.clip(Rig.STANCE, [
	{"t": 0.0, "p": {"torso": -24, "spine": -36, "head": -18, "armF": 128, "elbowF": 36, "strAF": 0.1, "armB": -42, "elbowB": 26,
		"legF": 56, "kneeF": 82, "legB": -13, "kneeB": 7, "rootX": -6, "squash": 0.07, "headSq": 0.1, "twist": -4}},
	{"t": 0.24, "hold": true, "p": {"torso": -30, "spine": -40, "head": -26, "armF": 140, "armB": -52, "legF": 62, "squash": 0.04}},
	{"t": 0.6, "p": {"torso": 15, "spine": 15, "head": 20, "armF": 20, "elbowF": 26, "armB": 30, "elbowB": 36,
		"legF": 26, "kneeF": 36, "legB": -24, "kneeB": 28, "rootX": -2, "squash": -0.11, "headSq": -0.07}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": 3, "spine": 3, "head": 2, "armF": 16, "elbowF": 28, "armB": -12, "elbowB": 28,
		"legF": 17, "kneeF": 12, "legB": -17, "kneeB": 12}, "e": "in_out_sine"},
], {"lag": {"head": 0.04, "armF": 0.03}})
## Struck from behind: the back hollows, chest and hips shoved forward, head snapped back, both
## arms left behind and the rear heel kicked up; then a stumble forward onto the front foot.
static var HURT_F: Array = Rig.clip(Rig.STANCE, [
	{"t": 0.0, "p": {"torso": 26, "spine": -34, "head": -30, "armF": -44, "elbowF": 64, "armB": -112, "elbowB": 12, "strAB": 0.1,
		"legF": 24, "kneeF": 26, "legB": -34, "kneeB": 84, "rootX": 6, "squash": 0.07, "headSq": 0.1, "twist": 4}},
	{"t": 0.24, "hold": true, "p": {"torso": 31, "spine": -38, "head": -36, "armB": -122, "armF": -52, "legB": -40, "squash": 0.04}},
	{"t": 0.6, "p": {"torso": 38, "spine": 20, "head": 20, "armF": 54, "elbowF": 34, "armB": 26, "elbowB": 30,
		"legF": 38, "kneeF": 48, "legB": -28, "kneeB": 14, "rootX": 3, "squash": -0.11, "headSq": -0.07}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": 10, "spine": 5, "head": 2, "armF": 22, "elbowF": 32, "armB": -8, "elbowB": 28,
		"legF": 18, "kneeF": 16, "legB": -14, "kneeB": 12}, "e": "in_out_sine"},
], {"lag": {"head": 0.04, "armB": 0.03}})
## Death: BLASTED off the feet. No two limbs ever do the same thing:
##   the BLOW   (the frame hitstop and the slow motion hold) the hips are punched away and
##              everything else is left behind: a "<" — chest, head, arms and legs all thrown
##              toward the blow, one arm and one leg long, the others folded;
##   OPEN       at the top of the arc it has whipped the other way — arched, face to the sky, one
##              arm over the head, the legs split;
##   FALLING    it keeps turning: head first, the limbs trailing above it;
##   the FLOOR  on the SHOULDERS, squashed, the legs still up in the air over it;
##   it TIPS    back onto the floor, bounces once, and the legs flop down one after the other.
## From the top of the arc to the floor is one in_quad: it falls like a thing with weight.
static var DEATH: Array = Rig.clip(Rig.STANCE, [
	{"t": 0.0, "p": {"rot": -12, "torso": 46, "spine": 30, "head": 26, "armF": 98, "elbowF": 6, "strAF": 0.16, "armB": 58, "elbowB": 44,
		"legF": 84, "kneeF": 8, "strLF": 0.1, "legB": 50, "kneeB": 56, "rootY": -8, "rootX": -2, "air": 1, "squash": 0.08, "headSq": 0.1}},
	{"t": 0.15, "p": {"rot": -76, "torso": -6, "spine": -24, "head": -22, "armF": 152, "elbowF": 22, "strAF": 0, "armB": 92, "elbowB": 38,
		"legF": 100, "kneeF": 34, "strLF": 0, "legB": 46, "kneeB": 14, "rootY": -34, "rootX": -18, "air": 1, "squash": 0.03, "headSq": 0}, "e": "out_quad"},
	{"t": 0.39, "p": {"rot": -132, "torso": 6, "spine": 16, "head": 26, "armF": 128, "elbowF": 10, "armB": 60, "elbowB": 34,
		"legF": 96, "kneeF": 12, "legB": 58, "kneeB": 50, "rootY": 12, "rootX": -40, "air": 1, "squash": 0.06, "headSq": 0.04}, "e": "in_quad"},
	{"t": 0.43, "p": {"rot": -126, "torso": 8, "spine": 22, "head": 44, "armF": 134, "elbowF": 4, "armB": 78, "elbowB": 30,
		"legF": 122, "kneeF": 10, "legB": 88, "kneeB": 36, "rootY": 21, "rootX": -43, "air": 1, "squash": -0.24, "headSq": -0.2}},
	{"t": 0.48, "hold": true, "p": {"squash": -0.12, "legF": 130, "legB": 98, "kneeB": 24, "headSq": -0.08}},
	{"t": 0.58, "p": {"rot": -90, "torso": 6, "spine": 2, "head": 8, "armF": 168, "elbowF": 10, "armB": 40, "elbowB": 26,
		"legF": 84, "kneeF": 20, "legB": 62, "kneeB": 50, "rootY": 40.5, "rootX": -47, "air": 1, "squash": -0.16, "headSq": -0.1}, "e": "in_quad"},
	{"t": 0.66, "p": {"rot": -87, "torso": 7, "spine": -6, "head": 16, "armF": 164, "elbowF": 16, "armB": 34, "elbowB": 30,
		"legF": 66, "kneeF": 30, "legB": 80, "kneeB": 30, "rootY": 36.5, "rootX": -48, "air": 1, "squash": 0.05, "headSq": 0.03}, "e": "out_quad"},
	{"t": 0.74, "p": {"rot": -90, "torso": 8, "spine": 4, "head": 10, "armF": 172, "elbowF": 8, "armB": 22, "elbowB": 16,
		"legF": 30, "kneeF": 18, "legB": 60, "kneeB": 60, "rootY": 40.5, "rootX": -48, "air": 1, "squash": -0.08, "headSq": -0.04}, "e": "in_quad"},
	{"t": 0.86, "p": {"rot": -90, "torso": 9, "spine": 6, "head": 14, "armF": 174, "elbowF": 10, "armB": 14, "elbowB": 10,
		"legF": 4, "kneeF": 2, "legB": 40, "kneeB": 68, "rootY": 40.5, "rootX": -48, "air": 1, "squash": -0.03}, "e": "in_quad"},
	{"t": 1.0, "prev": true, "p": {"squash": 0, "head": 16, "legF": 6, "kneeF": 4, "elbowF": 12, "legB": 34, "kneeB": 62}, "e": "out_quad"},
], {"lag": {"head": 0.03, "armB": 0.03, "legB": 0.035}})
## ADDITIVE layers (offsets on top of whatever the body is doing; rootX / rootY move the hip over planted feet).
static var ZERO: PackedFloat32Array = Rig.new_pose()
## Stopping from a run: the heels dig in — hips dropped and back, the chest thrown back over them,
## the lead hand thrown up in front, elbow bent (a straight arm out ahead read as a sleepwalker), the other caught at the hip (never two arms doing the same
## thing) — a short brace, then the body ROCKS: forward past upright with the arms swinging
## through behind it, back a little, and still.
static var SKID: Array = Rig.clip(ZERO, [
	{"t": 0.0, "p": {"torso": -25, "spine": -15, "head": 13, "armF": 30, "elbowF": 78, "armB": 44, "elbowB": 46, "rootX": -10, "rootY": 9,
		"squash": -0.09, "twist": 4}},
	{"t": 0.13, "p": {"torso": -20, "spine": -12, "head": 9, "armF": 24, "elbowF": 62, "armB": 50, "elbowB": 36, "rootX": -8, "rootY": 7.5, "squash": -0.07, "twist": 3},
		"e": "out_quad"},
	{"t": 0.37, "p": {"torso": 15, "spine": 9, "head": -9, "armF": -34, "elbowF": 12, "armB": -20, "elbowB": 10, "rootX": 4, "rootY": -1.5,
		"squash": 0.05, "twist": -2}, "e": "in_out_sine"},
	{"t": 0.64, "p": {"torso": -4, "spine": -2.5, "head": 3, "armF": 9, "armB": 6, "rootX": -1.2, "rootY": 0.6, "squash": -0.015}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armB": 0.04, "head": 0.03}})
## Turning on the run: the feet are still sliding the old way, so the body drops a little and
## pitches into the new direction, arms wide; it drives up out of that. (The run's own start —
## low hips, chest down — is already under this layer: it only adds the turn's extra.)
static var TURN: Array = Rig.clip(ZERO, [
	{"t": 0.0, "p": {"torso": 9, "spine": 5, "head": -6, "armF": 22, "armB": -26, "rootY": 1.5, "squash": -0.04}},
	{"t": 0.3, "hold": true, "p": {"torso": 11, "rootY": 2}},
	{"t": 0.68, "p": {"torso": -2, "spine": -1.5, "head": 2, "armF": -5, "armB": 5, "rootY": -0.8, "squash": 0.03}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
])
const TURN_LEN := 0.26
## The first steps from standing: the body THROWS itself into them — chest down, arms pumping wide.
static var START: Array = Rig.clip(ZERO, [
	{"t": 0.0, "p": {"torso": 21, "spine": 12, "head": -11, "armF": 14, "armB": -14, "squash": -0.08}},
	{"t": 0.36, "p": {"torso": 9, "spine": 5, "head": -4.5, "armF": 6, "armB": -6, "squash": -0.03}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "out_quad"},
])
const START_LEN := 0.143
const START_PHASE := 0.2 * TAU      # where in the run cycle a start from standing begins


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
	_read_moves()
	Brush.warm([new_job.id])
	new_job.equip(self)
	Rig.copy(pose, new_job.stance)


func set_legacy(from_job: Job, entry: Dictionary) -> void:
	sub_job = from_job
	legacy = entry
	Brush.warm([from_job.id])
	var fn: Callable = entry.get("apply", Callable())
	if fn.is_valid():
		fn.call(self)


## `icon`: the id of the button's picture (src/ui/skill_icons.gd). &"" = the pad picks one from the
## sub-job (and a plain burst when it knows none): a button never shows text.
func set_sub_skill(label: String, cd: float, cast: Callable, icon: StringName = &"") -> void:
	sub_skill = {"label": label, "cd": cd, "cast": cast, "icon": icon}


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
	return stats.get_stat(&"area") * wide


## INERT: there is no dash. Kept (with `cd_dash`) so callers written before it was removed still compile.
func dash_cd() -> float:
	return 0.0


func skill_cd_for(base_cd: float) -> float:
	return base_cd * stats.get_stat(&"cd_mul") / (1.0 + stats.get_stat(&"haste"))


# --- hooks ----------------------------------------------------------------------------------------

## Whoever may stop a blow WHOLE is asked before all the others (&"pre_hurt"), in this order, whenever he was hung up: the job, then
## what costs nothing, what comes back by itself, and last what is counted. A blow that was stopped was never one for the cards that make
## it smaller, break on it or put it on the slate.
const STOPPERS: Array[StringName] = [&"job", &"prism_umbrella", &"legacy_knight_block", &"prism_barrier", &"prism_guards"]


func on(ev: StringName, fn: Callable, owner_id: StringName = &"") -> void:
	if not _hooks.has(ev):
		_hooks[ev] = []
	var list: Array = _hooks[ev]
	var at := list.size()
	var turn := STOPPERS.find(owner_id) if ev == &"pre_hurt" else -1
	if turn >= 0:
		at = 0
		while at < list.size() and STOPPERS.find(list[at][0]) in range(turn + 1):
			at += 1
	list.insert(at, [owner_id, fn])


## What a card or a job has used up, built up or still owes, and a run taken up again has to go on with (Save.run "keep"): `read`
## returns it as plain data, `write` puts it back on the freshly rebuilt hero.
func keep(id: StringName, read: Callable, write: Callable) -> void:
	_keeps[id] = [read, write]


## The same for plain variables of `o` (an object, a dictionary, an array), by name: `as_is` stay what they are, `clocks` are
## moments of the world's clock and are kept as the seconds from now to them.
func keep_vars(id: StringName, o: Variant, as_is: Array, clocks: Array = []) -> void:
	keep(id, FightSave.take.bind(o, as_is, clocks), FightSave.give.bind(o, as_is, clocks))


## What this cast has just thrown is on its way for `sec` seconds and is `share` of what the skill does (`kind`: &"skill" or &"sub").
func aloft(kind: StringName, sec: float, share: float = 1.0) -> void:
	var list: Array = vars.get(&"aloft", []).filter(func(a: Array) -> bool: return a[1] > G.t)
	list.append([kind, G.t + sec, share])
	vars[&"aloft"] = list


## A run is left while a cast is still going on: the share of it (0..1) that has come to nothing, for what he threw does not come back
## with him and what he had not finished he does not finish. That much of the wait is his again (FightSave).
func owed(kind: StringName) -> float:
	var out := 0.0
	for a: Array in vars.get(&"aloft", []):
		if a[0] == kind and a[1] > G.t:
			out += float(a[2])
	if acting() and act.get("kind", &"") == kind:
		out += _unstruck_share()
	return minf(out, 1.0)


## Is this the first body that swing meets? (An arrow or a bolt still flies through bodies when the next one has struck.)
func connects(swing: int) -> bool:
	if has_connected(swing):
		return false
	connected_swing = swing
	_connected[posmod(swing, _connected.size())] = swing
	return true


## Has that swing met a body already?
func has_connected(swing: int) -> bool:
	return connected_swing == swing or _connected.has(swing)


## The share (0..1) of the running cast that has not struck yet.
func _unstruck_share() -> float:
	var strikes: Array = act.get("strikes", [_hit_f])
	var left := strikes.filter(func(t: float) -> bool: return act_frac() < t).size()
	return float(act.get("share", 1.0)) * float(left) / float(strikes.size()) if left > 0 else 0.0


func pack_keeps() -> Dictionary:
	var out := {}
	for id: StringName in _keeps:
		out[String(id)] = (_keeps[id][0] as Callable).call()
	return out


func unpack_keeps(d: Variant) -> void:
	if not (d is Dictionary):
		return
	for id: StringName in _keeps:
		if (d as Dictionary).has(String(id)):
			(_keeps[id][1] as Callable).call((d as Dictionary)[String(id)])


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
	return G.t < invuln_until or _in_window("iframes") or G.t < held_until()


## Until when nothing hurts him because he lies there (죽은 척: Untouchable.hold). A moment of its own beside invuln_until: he may end it
## himself, and what anything else has given him meanwhile goes on.
func held_until() -> float:
	return vars.get(&"held_until", -1.0)


func is_armored() -> bool:
	return G.t < armor_until or _in_window("armor")


func set_invuln(sec: float) -> void:
	invuln_until = maxf(invuln_until, G.t + sec)


## Local figure-space point -> world space (accounts for facing and height).
func to_world(local: Vector2) -> Vector2:
	return position + Vector2(local.x * facing * big, local.y * big - z)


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
		if _ls_show >= maxf(2.0, max_hp * LS_SHOW):
			G.fx.text(chest() + Vector2(0, -34), "+%d" % int(_ls_show), job_accent(), 20)
			_ls_show -= floorf(_ls_show)
	if combo_hits > 0 and G.t > combo_until:
		combo_hits = 0
	for i in range(buffs.size() - 1, -1, -1):
		if buffs[i].until <= G.t:
			buffs.remove_at(i)

	if winning() and (Pad.steering() or (input_locked and not opening()) or stun_t > 0.0 or vel.length_squared() > 900.0):
		cancel_action()                # the thumb, a hit, a cut scene: a gesture never stands in their way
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
	# mercy: the figure blinks flat in his job's colour (never see-through; grey is what enemies are drawn in), once the red of
	# the blow is off it
	var blink_on := G.t < mercy_until and G.t > mercy_until - Cfg.MERCY_TIME + 0.14 and int(G.t * 24.0) % 2 == 0
	if blink_on != _mercy_tone:
		_mercy_tone = blink_on
		if blink_on:
			tone_hold(job_accent())
		else:
			tone_clear()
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
	var w2 := want.length_squared()
	var grip := 1.0 if world.snags.is_empty() else Snag.grip(world, position)       # (a wet floor: he starts, turns and stops late)
	if w2 > 0.0 and vel.dot(want) < 0.0 and grip >= 1.0:
		# REVERSAL: nothing of the old direction is kept. The part of the speed that runs against the
		# thumb is dropped on this very frame (what is left is sideways, and the kick below takes over
		# from a standstill) — the hero never slides on the way he was told to leave.
		var wn := want / sqrt(w2)
		vel -= wn * vel.dot(wn)
	var v2 := vel.length_squared()
	if w2 > 0.0 and v2 < top * top * 0.04 and w2 * _kick * _kick > v2 and grip >= 1.0:
		vel = want * _kick                  # from rest: the very first frame already moves
		v2 = vel.length_squared()
	var rate := _accel if w2 > v2 else _decel
	if w2 > 0.0 and v2 > 0.0 and want.dot(vel) < 0.3 * sqrt(w2 * v2):
		rate *= TURN_BOOST                  # a sharp turn (the sideways rest of a reversal too) is shed faster
	vel = vel.move_toward(want, rate * grip * dt)
	# Enemy bodies: wading into one slows the hero, overlapping ones push him out gently.
	var wade := 1.0
	var shove := Vector2.ZERO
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
	if not world.snags.is_empty():
		Snag.meet(self, want, dt)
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
		run_phase += sp * dt * RUN_PHASE_PER_PX / big * (-1.0 if back else 1.0)
		if not acting() and absf(vel.x) > sp * 0.3:
			face_dir(vel)                   # (a near-vertical run keeps the facing: no left/right flicker)


func _tick_pose(dt: float) -> void:
	anim_time += dt
	var sp := vel.length()
	var kind: StringName = act.get("kind", &"") if acting() else &""
	# The thumb asks for movement: the legs "run" from the first frame of the push and all the way
	# through a reversal (the speed passes through zero there) — never an upright frame in between.
	var pushing := kind == &"" and stun_t <= 0.0 and not input_locked and Pad.stick.length() > 0.3
	var moving := sp > 30.0 or pushing
	var gait_was := _gait_was         # lives from one running frame to the next, never through anything else
	_gait_was = 0.0
	_note_events(dt, sp, moving, kind)
	var legs_run := false             # the run cycle drives the legs this tick
	var plant := true                 # ... otherwise the feet belong to the ground (see _plant_feet)

	# --- the primary pose ---
	if stun_t > 0.0:
		Rig.sample(_hurt_f if _hurt_fwd else _hurt_b, _hurt_t / _hurt_len, _target)
		if not _own_hurt:
			_keep_weapons()
	elif acting():
		var f := act_frac()
		if act.has("pose_fn"):
			act.pose_fn.call(self, f, _target)
		elif act.has("clip"):
			# never step over a strike key: the tick that crosses it draws it (and a frozen tick keeps it)
			if dt > 0.0:
				_clip_s = Rig.strike_time(act.clip, _clip_f, f)
				_clip_f = f
			Rig.sample(act.clip, _clip_s, _target)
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
		# basics step with their lunges; a skill keeps its authored glide unless it asks
		plant = bool(act.get("plant", kind == &"basic"))
	elif moving:
		legs_run = true
		# the thumb is off the stick: for the two or three frames in which the speed runs out he keeps the stride he
		# had. It used to shrink with the speed, so every stop began with one frame of him standing straight up.
		var gait := _gait(sp)
		if not pushing and Pad.stick.length() < 0.05:
			gait = maxf(gait, gait_was)
		_gait_was = gait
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
		if _start_t < _start_len:
			_add_run_layer(_start_clip, _start_t / _start_len)
		if _turn_t < _turn_len:
			_add_run_layer(_turn_clip, _turn_t / _turn_len)
	else:
		job.idle_pose(self, _target, anim_time)
		if _skid_t < _stop_len:
			_add_layer(_stop_clip, _skid_t / _stop_len, true)

	# --- into the pose: snap on a hit, a short cross-fade into / out of actions, else ease ---
	if stun_t > 0.0:
		_blend_t = 0.0
		Rig.copy(pose, _target)
	elif _blend_t > 0.0:
		_blend_t = maxf(0.0, _blend_t - dt)
		# Into an action the figure SNAPS to the first key (its wind-up) and eases out of the snap:
		# two frames, most of the way on the first, so the anticipation is a drawing the eye gets
		# to read. An action can name the time itself ("blend": seconds). Out of an action it is
		# a plain cross-fade.
		var span := BLEND_TIME
		var u := 0.0
		if acting():
			span = float(act.get("blend", minf(BLEND_TIME, act_dur * 0.15)))
			u = clampf((_blend_len - _blend_t) / maxf(span, 0.001), 0.0, 1.0)
			u = 1.0 - (1.0 - u) * (1.0 - u)
		else:
			u = clampf((_blend_len - _blend_t) / span, 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
		Rig.blend(pose, _blend_from, _target, u)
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
			var g := _gait_was if not acting() else _gait(sp)
			k_in = lerpf(k_in, 1.0, g * g)
		Rig.blend(pose, pose, _target, k_in)

	# --- secondary motion on top (head trails, torso rocks, arms / weapons overshoot) ---
	Rig.follow(_mo, pose, _out, dt)
	if legs_run and not acting():
		_out[Rig.ROOT_Y] = pose[Rig.ROOT_Y]       # the cycle's own bounce keeps the planted foot ON the floor
	if stun_t <= 0.0:
		# Actor.squash (a pop on a landing, a recoil) bends the POSE, not the canvas: the line keeps
		# its weight and the head stays a head. A hurt brings its own squash in its clip.
		_out[Rig.SQUASH] += squash.y - 1.0
	# what a card does to the finished figure (hook "pose": fn(pose) -> bool, true = the feet are its own now)
	var held := false
	for entry in _hooks.get(&"pose", []):
		held = bool(entry[1].call(_out)) or held
	_plant_feet(_out, dt, plant and not legs_run and not held, stun_t > 0.0 or acting())
	Rig.solve(_out, j, 1.0, dt)
	_trail_tick(dt, sp)


## Edge detection for the body animation: a new hit, starting / stopping, a turn, a respawn.
## Everything runs on the world dt (hitstop and slow motion included).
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
		_turn_t = 9.0
		_start_t = 9.0
		_face_prev = facing
	if stun_t > _stun_prev + 0.0001:
		_hurt_begin()
	else:
		_hurt_t += dt
	_stun_prev = stun_t
	if moving and not _was_moving and kind == &"" and stun_t <= 0.0:
		_start_t = 0.0
		_skid_t = 9.0
		# From a standstill the first stride is always the same drawing: the lead foot is under
		# the body and PUSHES, the rear heel comes up and its knee drives through. (The cycle
		# used to start wherever the last run had left it: sometimes mid-air, sometimes a knot.)
		run_phase = START_PHASE
		_ph_legs = START_PHASE
		if G.rt - _foot_rt > 0.35 and sp > 60.0:
			_foot_rt = G.rt
			G.fx.foot(&"start", position - vel / sp * 9.0, vel / sp)
	elif not moving and _was_moving and _speed_peak > 170.0 and kind == &"" and stun_t <= 0.0:
		_skid_t = 0.0
		if G.rt - _foot_rt > 0.35:
			_foot_rt = G.rt
			G.fx.foot(&"stop", position + _go * 10.0, _go)
		Rig.copy(_blend_from, pose)       # 3 frames from the last stride into the braced pose
		_blend_t = BLEND_TIME * 0.6
		_blend_len = BLEND_TIME
	else:
		_skid_t += dt
	_speed_peak = maxf(sp, _speed_peak - 900.0 * dt)
	if sp > 60.0:
		_go = vel / sp
	_was_moving = moving
	_start_t += dt
	_turn_t += dt
	if facing != _face_prev:
		_face_prev = facing
		if kind == &"" and stun_t <= 0.0 and moving and _speed_peak > 170.0:
			_turn_t = 0.0
			if G.rt - _foot_rt > 0.35 and sp > 60.0:
				_foot_rt = G.rt
				G.fx.foot(&"start", position - vel / sp * 9.0, vel / sp)
			# the new direction starts like any start: off the lead foot (the drawing has just
			# been mirrored, so nothing is seen to jump)
			run_phase = START_PHASE
			_ph_legs = START_PHASE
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
	Rig.sample(_hurt_f if _hurt_fwd else _hurt_b, 0.0, _target)
	if not _own_hurt:
		_keep_weapons()
	Rig.copy(pose, _target)
	Rig.follow(_mo, pose, _out, 0.0)
	_plant_feet(_out, 0.0, true, true)    # the feet stay where they stood: only the body is thrown
	Rig.solve(_out, j, 1.0, 0.0)


## The hurt poses are job-agnostic: keep the way this job holds its weapons.
func _keep_weapons() -> void:
	_target[Rig.WEAPON_F] = job.stance[Rig.WEAPON_F]
	_target[Rig.WEAPON_B] = job.stance[Rig.WEAPON_B]


## An ADDITIVE clip over the run cycle. The cycle keeps its feet on the floor (it is posed in the air, hip by
## hip), so the layer's rootY sinks the hips over them; its rootX is nothing here.
func _add_run_layer(c: Array, t01: float) -> void:
	Rig.sample(c, t01, _add)
	for ch in Rig.N:
		if ch != Rig.ROOT_X and ch != Rig.ROOT_Y and ch != Rig.SMEAR:
			_target[ch] += _add[ch]
	Rig.plant(_target, _target, 0.0, _add[Rig.ROOT_Y])
	_target[Rig.ROOT_Y] += _add[Rig.ROOT_Y]


# How the hero of this job moves (Job.moves / Job.handling), read once when he takes it.
var _start_clip: Array = START
var _start_len: float = START_LEN
var _stop_clip: Array = SKID
var _stop_len: float = SKID_LEN
var _turn_clip: Array = TURN
var _turn_len: float = TURN_LEN
var _hurt_b: Array = HURT_B
var _hurt_f: Array = HURT_F
var _own_hurt := false             # his own clips say where his weapon is; the plain ones know nothing of it
var _kick: float = START_KICK
var _accel: float = ACCEL
var _decel: float = DECEL


## For Job.run_pose / idle_pose: how far he is into setting off, braking, having turned round (0 .. 1), -1 when he is
## not. A weapon held in both hands answers here (it is posed by the job, no additive clip can hold it together).
func start_frac() -> float:
	return _start_t / _start_len if _start_t < _start_len else -1.0


func stop_frac() -> float:
	return _skid_t / _stop_len if _skid_t < _stop_len else -1.0


func turn_frac() -> float:
	return _turn_t / _turn_len if _turn_t < _turn_len else -1.0


func _read_moves() -> void:
	var m := job.moves
	_start_clip = m[&"start"][0] if m.has(&"start") else START
	_start_len = m[&"start"][1] if m.has(&"start") else START_LEN
	_stop_clip = m[&"stop"][0] if m.has(&"stop") else SKID
	_stop_len = m[&"stop"][1] if m.has(&"stop") else SKID_LEN
	_turn_clip = m[&"turn"][0] if m.has(&"turn") else TURN
	_turn_len = m[&"turn"][1] if m.has(&"turn") else TURN_LEN
	_hurt_b = m.get(&"hurt_b", HURT_B)
	_hurt_f = m.get(&"hurt_f", HURT_F)
	_own_hurt = m.has(&"hurt_b") and m.has(&"hurt_f")
	# nobody is ever slow to obey: full speed (about 250) within 5 frames, standing within 6
	_kick = clampf(float(job.handling.get("kick", START_KICK)), 0.45, 1.0)
	_accel = ACCEL * clampf(float(job.handling.get("accel", 1.0)), 0.45, 2.0)
	_decel = DECEL * clampf(float(job.handling.get("stop", 1.0)), 0.6, 2.0)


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
		_ph_legs += sgn * sp * dt * RUN_PHASE_PER_PX / (maxf(g, 0.4) * big)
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
	var moved := (position - _ft_body) / big              # (in the figure's own px)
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
			var thrown := dt > 0.0 and moved.length() > 480.0 * dt
			if on_f and on_b and (thrown or absf(d0 - d1) < 3.0):
				# both were left behind by the same move, or the body is being THROWN (a lunge):
				# the foot on the side the body goes leads, whatever each one owes
				pick = 0 if (ff.x - fb.x) * (-(_ft_debt[0].x + _ft_debt[1].x) * face) >= 0.0 else 1
			_ft_from[pick] = _ft_debt[pick]
			_ft_u[pick] = 0.0
			# a lunge is over in two or three frames: the foot that leads it is in the air on the
			# first of them and lands on the next, under the strike
			_ft_dur[pick] = STEP_FAST if thrown else STEP_T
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
			if _ft_dur[i] < STEP_T:
				# the lead foot of a lunge REACHES: on its one in-between it is most of the way there
				_ft_debt[i] = _ft_from[i] * ((1.0 - u) * (1.0 - u))
			else:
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
	var no_act := not acting()
	var f := act_frac()
	var auto: bool = not no_act and act.get("kind", &"") == &"basic"
	var chain_ok: bool = no_act or f >= float(act.get("cancel", 0.7))
	# SKILLS, the player's only buttons. They interrupt an auto-attack at once — unless its hit lands
	# within the next few frames: then the hit lands first (never felt, and never a lost hit).
	var cast_ok: bool = chain_ok
	if auto and not cast_ok:
		cast_ok = f >= _hit_f or (_hit_f - f) * act_dur > Cfg.STRIKE_GRACE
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
	# (the clock of the combo only runs while no basic does: a slow one is longer than that)
	if not auto and G.t > combo_reset_at:
		combo_step = 0
	var cs := combo_step % job.combo_len
	var reach := engage_reach()
	if Pad.steering() and cs < _lunge_memo.size():
		reach = maxf(reach - _lunge_memo[cs], reach * 0.4)    # no lunge while the thumb steers: come closer first
	# (the old attack key still swings by hand, also at the air: desktop / dev only)
	if auto_target(reach) == null and not (Pad.take(&"attack") or Pad.down(&"attack")):
		# WALK-CANCEL. Past its cancel point an action is only recovery: the thumb pushing the stick
		# ends it, so the hero never stands waiting for an animation to finish.
		if not no_act and Pad.steering() and float(act.get("move", 0.2)) < 1.0:
			cancel_action()
		return
	var b := job.basic(self, cs)
	if not b.is_empty():
		combo_step = (cs + 1) % job.combo_len
		start_action(b)
		if cs < _lunge_memo.size():
			var l: Dictionary = b.get("lunge", {})
			_lunge_memo[cs] = maxf(0.0, float(l.get("dist", 0.0)))


## How close (edge distance, px) an enemy must be for the auto-attack to start.
func engage_reach() -> float:
	return job.engage() * maxf(1.0, area())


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
	_blend_t = maxf(BLEND_TIME, float(a.get("blend", 0.0)))
	_blend_len = _blend_t
	act = a
	_act_serial += 1
	act_t = 0.0
	_ev_i = 0
	_lunge_prev = 0.0
	_clip_f = 0.0
	_clip_s = 0.0
	var d := float(a.get("dur", 0.3))
	act_dur = maxf(0.05, d / stats.get_stat(&"aspd")) if a.get("aspd", false) else d
	var evs: Array = a.get("events", [])
	_in_time_order(evs)
	_strike_f = float(a.get("strike_t", float(evs[0].t) if not evs.is_empty() else 0.0))
	_hit_f = float(a.get("hit_t", _strike_f))
	_choose_aim(a)
	# A basic keeps re-aiming at its target until the strike, so a swing started on the move still
	# lands on the enemy it was meant for ("aim_track": false turns that off for one action).
	_track = aim_target != null and a.get("kind", &"") == &"basic" and bool(a.get("aim_track", true))
	if a.has("on_start"):
		a.on_start.call(self)


## The events of an action fire in the order of their list, so an entry behind a later one would wait for it:
## put them in order of time (in place, equal times keep their order; nothing moves in a list that is in order).
static func _in_time_order(evs: Array) -> void:
	for i in range(1, evs.size()):
		var j := i
		while j > 0 and float(evs[j].t) < float(evs[j - 1].t):
			var swap: Variant = evs[j]
			evs[j] = evs[j - 1]
			evs[j - 1] = swap
			j -= 1


# THE WIN GESTURE (Job.win_clip; the Director says when). It is an action that asks for nothing: the hero
# walks at full speed under it (and it is over the moment he does), every skill and swing may cut in at once
# ("cancel" 0), and tick() ends it on the stick, a lock of the input or a stun.

## The hero is making his job's win gesture.
func winning() -> bool:
	return acting() and act.get("kind", &"") == &"win"


## ... or the one he opens a round with (Job.open_clip): the same thing, but it is played while the input is locked.
func opening() -> bool:
	return acting() and act.get("beat", &"") == &"open"


## Start the gesture `a` (a table made by Job.win(), one per call), `k` times as long as it was authored.
func start_win(a: Dictionary, k: float = 1.0) -> void:
	if a.is_empty() or dead:
		return
	a["dur"] = float(a.get("dur", 0.7)) * k
	start_action(a)


## Cut it short (a skipped clear beat, the next round).
func stop_win() -> void:
	if winning():
		_end_action(true)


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
	_blend_len = BLEND_TIME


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
		var adv := (u - _lunge_prev) * float(l.get("dist", 0.0))
		_lunge_prev = u
		if a.get("kind", &"") == &"basic" and Pad.steering():
			adv = 0.0                  # an auto-attack never drags the hero against the thumb
		if adv > 0.0:
			var stop := float(l.get("stop", 38.0))
			if is_instance_valid(aim_target) and not aim_target.dead:
				var gap := position.distance_to(aim_target.position) - stop - aim_target.radius
				adv = clampf(adv, 0.0, maxf(gap, 0.0))
			position += aim * adv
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
	if kind == &"skill" or kind == &"sub":
		var at_press := Pad.press_dir(kind)
		if at_press != Vector2.ZERO:
			return at_press
	return Pad.recent_dir()


# --- damage intake --------------------------------------------------------------------------------------

## The tag of a hit that only stings (a puddle he stands in): he is neither pushed nor stopped, and nothing shields him afterwards from
## a real blow.
const STING := &"sting"


## Called by the world when an enemy attack lands on the player. Returns true if damage was taken.
func take_hit(h: Hit) -> bool:
	if dead or G.cheat_invincible:
		return false
	if is_invuln():
		job.warded(self, h)             # (a skill's own cast, the beat after a hit, a cinematic: only a job whose guard is up shows it)
		return false
	stop_win()                          # (even one that his shield will catch)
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
	world.director.hurt_n += 1
	if h.tag == STING:
		hit_blink(Pal.LIGHT, Pal.HURT, 0.0, 0.05)
		Feel.player_sting(self, h)
		emit1(&"hurt", h)
		if hp <= 0.0:
			_fall(h)
		return true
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
			# a legacy skill that is knocked out of his hands costs him only what of it had struck
			var lost := _unstruck_share() if act.get("kind", &"") == &"sub" else 0.0
			_end_action(true)
			if lost >= 1.0:
				cd_sub.reset()
			elif lost > 0.0:
				cd_sub.refund(cd_sub.total * lost)
		stun_t = 0.3 if big else 0.2
		knockback(d, maxf(h.knock, 60.0 if big else 36.0), 12.0 if big else 6.0)
	Feel.player_hurt(self, h, big)
	emit1(&"hurt", h)
	if hp <= 0.0:
		_fall(h)
	return true


## No health is left: unless something of his says no, that was it.
func _fall(h: Hit) -> void:
	if _emit_fatal(h):
		hp = maxf(hp, 1.0)
	else:
		hp = 0.0
		_die()


func _die() -> void:
	dead = true
	trail_clear()                     # (the death scene is too slow for it to run out, and copies would stand beside the fallen man)
	act = {}
	vel = Vector2.ZERO
	cloaked = false                   # (a blink is broken off: he lies there to be seen)
	modulate.a = 1.0
	if _mercy_tone:
		_mercy_tone = false
		tone_clear()
	world.on_player_dead()


## The round's time is up (Director.ROUND_LIMIT): he goes down as he stands, whatever health he has. No blow, so nothing that
## answers a blow is asked (불사, a shield). A skill that is still running is broken off first: its own end puts everything back.
func time_up() -> void:
	if dead:
		return
	if acting():
		_end_action(true)
	push = Vector2.ZERO
	_die()


## Up again where he fell (Director._revive), with `share` of his health. The cards that answer a death had their turn then.
func revive(share: float) -> void:
	dead = false
	hp = maxf(1.0, max_hp * share)
	act = {}
	vel = Vector2.ZERO
	push = Vector2.ZERO
	z = 0.0
	stun_t = 0.0
	slow_until = 0.0
	combo_hits = 0
	modulate.a = 1.0
	tone_clear()
	flash = 0.0
	trail_clear()


func heal(n: float, show: bool = true) -> float:
	if dead or n <= 0.0:
		return 0.0
	var got := minf(n, max_hp - hp)
	hp += got
	if show and got >= 1.0:
		G.fx.text(chest() + Vector2(0, -34), "+%d" % int(round(got)), Pal.DARK, 22)
	return got


## LIFE STEAL. In a game without free healing this is one budget: every life-steal card pays into it
## through leech(), so copies and kinds of cards add up only as far as it goes. Measured over whole rounds
## (--tool=cards_leech): one 희귀 card gives back about 6 to 10 % of max health a round, never more than LS_ROUND.
const LS_SEC := 0.04              # ... of max health in one second at most (a skill in a crowd is not a full heal)
const LS_ROUND := 0.24            # ... and in one round
const LS_SHOW := 0.03             # healed since the last "+n" before the next one comes up (never a number a second)


func lifesteal(dmg: float) -> void:
	var ls := stats.get_stat(&"lifesteal")
	if ls > 0.0:
		leech(dmg * ls)


## Give back `n` health out of the life-steal budget. Returns what was really healed.
func leech(n: float) -> float:
	if n <= 0.0 or dead or hp >= max_hp:
		return 0.0
	if int(vars.get(&"ls_stage", -1)) != world.stage:          # (vars: a new or a resumed run starts clean)
		vars[&"ls_stage"] = world.stage
		_ls_round = 0.0
	var got := heal(minf(n, minf(max_hp * LS_SEC - _ls_healed, max_hp * LS_ROUND - _ls_round)), false)
	_ls_healed += got
	_ls_round += got
	_ls_show += got
	if _ls_round >= max_hp * LS_ROUND - 0.01 and int(vars.get(&"ls_told", -1)) != world.stage:
		# spent: said once, or a hero whose health stops rising looks like a bug
		vars[&"ls_told"] = world.stage
		G.fx.text(chest() + Vector2(0, -62), "흡혈은 여기까지", Pal.DARK, 24, 1.2)
	return got


## What life steal gave back this round, as a share of max health (FightSave: leaving and resuming must not
## fill the round's budget up again).
func leeched() -> float:
	return _ls_round / maxf(max_hp, 1.0) if int(vars.get(&"ls_stage", -1)) == world.stage else 0.0


func set_leeched(share: float) -> void:
	vars[&"ls_stage"] = world.stage
	_ls_round = max_hp * clampf(share, 0.0, LS_ROUND)


var _ls_round: float = 0.0        # healed by life steal this round
var _ls_show: float = 0.0         # ... and not yet shown (LS_SHOW)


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
var _gait_was: float = 1.0      # how full the stride of the last running frame was (see _tick_pose)
var _speed_peak: float = 0.0
var _start_t: float = 9.0
var _foot_rt: float = -9.0         # when a foot last scuffed the floor (Fx.foot)
var _go := Vector2.RIGHT           # the way he last ran
var _skid_t: float = 9.0
var _turn_t: float = 9.0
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
	_reach_update()
	if _stand != null:
		_stand.queue_redraw()
	if cloaked:
		return
	if not dead and stun_t > _stun_prev + 0.0001:
		_hurt_begin()             # struck since the last tick, and the world may be frozen: show it NOW
	var fig := _dead_figure() if dead else j
	var face := draw_face()
	var jx := sin(G.rt * 90.0) * 3.0 if jitter > 0.0 else 0.0
	var size := 1.0 if dead else big
	var dress := Skins.dress()
	SkinLook.now = dress
	draw_set_transform(Vector2(jx, -z), 0.0, Vector2(face * size, size))      # squash lives in the pose (see _tick_pose)
	if job != null:
		job.draw_back(self, fig)
	var list: Array = _hooks.get(&"draw_back", [])
	for entry in list:
		entry[1].call(self, fig)
	var mood := SkinLook.FALLEN if dead else (SkinLook.HURT if stun_t > 0.0 or flash > 0.0 else SkinLook.CALM)
	SkinLook.hero(self, job, fig, dress, flash_col if flash > 0.0 else SkinLook.NONE, mood, anim_time, clampf(vel.length() / 250.0, 0.0, 1.0))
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


# --- where he is (drawing only) ------------------------------------------------------------------------
# WHOEVER HOLDS THE PHONE MUST FIND HIM AT A GLANCE, in the thickest crowd too. Three things say it:
#   · he stands on the top of the pile: over every body and every blow (HERO_Z). Only the numbers are higher, and what an
#     enemy shoots or throws: that must be seen to the last pixel before it hits him
#   · he is cut free: a white edge round his whole figure, so that nothing dark touches his line. On the bare floor it
#     cannot be seen, and it covers no more of a red warning than its own width
#   · a ring lies under his feet, always: a bright blue band between two black lines, the same whatever his job is. Nobody
#     else has one: learned once, it holds for every job (some jobs leave blue on their enemies: goo, ice, water. It
#     has no such shape and no white edge)
# They are on a node of their own behind him: the blink of a blow paints HIM one tone, never his edge.

const HERO_Z := 61              # over Fx top (60), under the numbers (62)
const EDGE := 5.0               # px of white round his line (more would hide the red he stands in)
const FOOT_R := 37.0            # the ring under his feet: half its width ...
const FOOT_SQ := 0.38           # ... how flat it lies
const FOOT_W := 13.0            # ... how wide its band is laid ...
const FOOT_LINE := 7.0          # ... and what its black outline adds to that

static var A_FOOT := Brush.art(&"base", &"rim")


class Stand extends Node2D:
	var host: Player

	func _draw() -> void:
		if host != null and is_instance_valid(host):
			host.stand_paint(self)


var _stand: Stand = null


## Only on the field: a hero shown in a menu stands alone and keeps the place his menu gave him.
func _ready() -> void:
	if world == null:
		return
	z_index = HERO_Z
	_stand = Stand.new()
	_stand.host = self
	_stand.show_behind_parent = true
	_stand.material = Ink.mat()
	add_child(_stand)


## The graphic frame of a big blow paints him white on black: there he needs none of it (Fx).
func stand_show(on: bool) -> void:
	if _stand != null:
		_stand.visible = on


func stand_paint(ci: CanvasItem) -> void:
	if dead or world == null:
		return
	if not cloaked:
		# (as wide on a giant: the edge is there to part two lines)
		ci.draw_set_transform(Vector2(0.0, -z), 0.0, Vector2(draw_face() * big, big))
		Rig.draw_flat(ci, j, Pal.LIGHT, Rig.LW * j.s + EDGE * 2.0 / big, Rig.HEAD_AUTO)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the ring last: his own white edge must not bite pieces out of it
	var r := FOOT_R * sqrt(big)
	Brush.arc(ci, A_FOOT, 0, 0, Vector2.ZERO, r, 0.4, 0.4 + TAU + 0.3, FOOT_W + FOOT_LINE + 5.0, Pal.LIGHT, FOOT_SQ, Brush.FLAT)
	Brush.arc(ci, A_FOOT, 0, 0, Vector2.ZERO, r, 0.4, 0.4 + TAU + 0.3, FOOT_W + FOOT_LINE, Pal.DARK, FOOT_SQ, Brush.FLAT)
	Brush.arc(ci, A_FOOT, 0, 0, Vector2.ZERO, r, 0.4, 0.4 + TAU + 0.3, FOOT_W, Pal.HERE, FOOT_SQ, Brush.FLAT)


# --- what he leaves behind as he walks (drawing only) -------------------------------------------------
# The skin of that place (Skins.TRAIL, WalkTrail). It lies UNDER everything that matters: over the bare floor, under
# the red warnings and under every body, like the reach mark. Without such a skin none of this exists.

class TrailMark extends Node2D:
	var trail: WalkTrail
	var drew := false

	func _draw() -> void:
		drew = trail != null and trail.alive()
		if drew:
			trail.paint(self, Vector2.ZERO)


var _trail: TrailMark = null


func _trail_tick(dt: float, sp: float) -> void:
	var id := Skins.worn(Skins.TRAIL)
	if _trail == null:
		if id == &"" or DisplayServer.get_name() == "headless" and not G.args.has("skins"):
			return
		_trail = TrailMark.new()
		_trail.top_level = true            # it lies on the floor: a blow holds the picture and lets his feet go on, it stays put
		_trail.z_as_relative = false
		_trail.z_index = REACH_Z
		_trail.material = Ink.mat()
		add_child(_trail)
	if _trail.trail == null or _trail.trail.id != id:
		_trail.trail = WalkTrail.new(id) if id != &"" else null
	if _trail.trail != null:
		_trail.trail.tick(dt, position, j, z, float(facing), big, vel, not cloaked and not dead)
	if _trail.drew or (_trail.trail != null and _trail.trail.alive()):
		_trail.queue_redraw()


## A new run stands on a clean floor.
func trail_clear() -> void:
	if _trail != null and _trail.trail != null:
		_trail.trail.clear()
		_trail.queue_redraw()


# --- the reach mark (drawing only) -----------------------------------------------------------------
# The auto attack starts when an enemy's EDGE comes within engage_reach() of the hero. This is that
# distance, shown the hero's way: a thin, BROKEN ring of black strokes on the ground under
# everything (under the enemies' red warnings too). Never red, never filled, never solid: it cannot
# be read as a warning. Each job breaks it in its own hand:
#   chain   links: a bar, a rivet, a bar ...       ninja   thin slanted cuts
#   pirate  short heavy stubs                      no job  plain dots
# It is there WHEN IT MATTERS and gone when the fight itself says it:
#   an enemy is coming up to the edge of the reach  ->  all of it ("one more step and I strike")
#   he stands still with enemies on the field       ->  most of it
#   he is swinging, or somebody is already in reach ->  nothing (no node is redrawn, it costs nothing)
#   he swung a moment ago (REACH_CALM)              ->  nothing yet: between two swings of a fight the
#                                                       next enemy is always "coming up to the edge", and
#                                                       a ring that blinks for 0.1 s tells nobody anything
# Its marks GROW out and run back in; nothing fades see-through.
# All of it hangs off _draw(): a headless run never executes it, so it cannot touch a fight's outcome.

const REACH_Z := -6            # under the ground layer (-5: warnings, ground marks), over the floor
const REACH_NEAR := 90.0       # px outside the reach at which a coming enemy brings the mark out
const REACH_STILL := 0.7       # how much of it is out while he just stands
const REACH_IN := 5.0          # per second: out in 0.2 s ...
const REACH_OUT := 9.0         # ... back in a little faster
const REACH_CALM := 0.5        # real seconds after his last swing / stun before the mark may come out again


class ReachMark extends Node2D:
	var host: Player

	func _draw() -> void:
		if host != null and is_instance_valid(host):
			host.reach_paint(self, host._reach_k)


var _reach_node: ReachMark = null
var _reach_k: float = 0.0        # how far the marks are out (0 = nothing is drawn)
var _reach_rt: float = 0.0       # real time of the last update
var _reach_r: float = 0.0        # the radius it was last drawn at
var _reach_busy: float = -10.0   # real time he was last seen swinging or stunned


## The colour of the hero's job (plain ink without one). A job script that is not one of the three
## below says its own by declaring `var accent: Color` (read with get(): nothing else is needed).
func job_accent() -> Color:
	if job != null:
		match job.id:
			&"chain": return Pal.CHAIN
			&"ninja": return Pal.NINJA
			&"pirate": return Pal.PIRATE
		var own: Variant = job.get(&"accent")
		if own is Color:
			var c: Color = own
			return c
	return Pal.HERO


## How much of the mark the moment calls for (0..1).
func _reach_want() -> float:
	if acting() or stun_t > 0.0:
		_reach_busy = G.rt
		return 0.0
	if dead or cloaked or input_locked or job == null or world == null or G.rt - _reach_busy < REACH_CALM:
		return 0.0
	var reach := engage_reach()
	var best := INF
	for e: Enemy in world.enemies:
		if e.dead or not e.targetable or e.state == &"spawn":
			continue
		var d := position.distance_to(e.position) - e.radius
		if d < best:
			best = d
	if best <= reach or best == INF:
		return 0.0
	if best <= reach + REACH_NEAR:
		return 1.0
	return REACH_STILL if vel.length_squared() < 36.0 else 0.0


func _reach_update() -> void:
	if _reach_node == null:
		_reach_node = ReachMark.new()
		_reach_node.host = self
		_reach_node.z_as_relative = false
		_reach_node.z_index = REACH_Z
		_reach_node.material = Ink.mat()
		add_child.call_deferred(_reach_node)
		_reach_rt = G.rt
		return
	var dt := clampf(G.rt - _reach_rt, 0.0, 0.1)
	_reach_rt = G.rt
	var want := _reach_want()
	var k := move_toward(_reach_k, want, (REACH_IN if want > _reach_k else REACH_OUT) * dt)
	var r := engage_reach() if job != null else 0.0
	if k == _reach_k and (k <= 0.0 or is_equal_approx(r, _reach_r)):
		return
	_reach_k = k
	_reach_r = r
	_reach_node.queue_redraw()


## Paint the reach mark round the origin of `ci` with `k` (0..1) of it out.
func reach_paint(ci: CanvasItem, k: float) -> void:
	if k <= 0.01 or job == null:
		return
	var r := engage_reach()
	Reach.paint(ci, job.id, r, Mx.ease(Mx.E.OUT_CUBIC, k), Pal.DARK)
