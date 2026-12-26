extends Enemy
## 졸개 — hollow-headed stick figure with a short blade. The REFERENCE for a rigged enemy.
## Loop: approach to 60 px → windup (front fan) → slash → recover.
## Without a turn it does not circle: it takes ITS OWN place in the ring just outside sword reach
## (Enemy.surround), so a rank of them wraps round the hero, and from there it feints (a half step in
## and back) until its turn comes. From round 4 the places are drawn toward the hero's back, and the one
## that stands behind him gets its turn first (bid_bonus): it strikes while he is busy with the others.

## ONE-SCREEN COURT: in a formation it holds its post (Enemy base), marches in on its own legs
## (on_march) and, once released, closes in; the ones without an attack token keep a ring just
## outside sword reach, so a rank of them wraps round the hero instead of queueing behind each other.
const REACH := 74.0
const HALF_DEG := 55.0
const WINDUP := 0.55
const RECOVER := 0.8
const BLADE := 30.0
const WAIT_RING := 80.0          # its place in the ring round the hero (+ up to 12 px by seed): one step outside its reach
const ASK_R := 96.0              # it asks for its turn only from this close: a turn is never spent on walking up
const BACK_BID := 1.5            # seconds of waiting a place behind the hero is worth (x smart())
const CLOSE_IN := 150.0          # outside this it walks straight at the hero, turn or not

static var STANCE: PackedFloat32Array = Rig.pose({
	"torso": 10, "head": -4, "armF": 40, "elbowF": 70, "weaponF": -60, "armB": -10, "elbowB": 30, "legF": 16, "kneeF": 14, "legB": -14, "kneeB": 10,
})
static var WIND: PackedFloat32Array = Rig.pose({
	"torso": -8, "armF": 170, "elbowF": 40, "weaponF": -50, "armB": 40, "elbowB": 40, "legF": 20, "kneeF": 20, "legB": -20, "rootX": -4,
}, STANCE)
static var SLASH: PackedFloat32Array = Rig.pose({
	"torso": 30, "head": -10, "armF": 50, "elbowF": 6, "weaponF": 10, "armB": -40, "elbowB": 20, "legF": 34, "kneeF": 30, "legB": -30, "kneeB": 4, "rootX": 10,
}, STANCE)

var _run_phase: float = 0.0
var _aim: Vector2 = Vector2.RIGHT
var _target := Rig.new_pose()


func setup() -> void:
	radius = 17.0
	body_h = Rig.BODY_H
	use_rig = true
	Rig.copy(pose, STANCE)


func think(dt: float) -> void:
	match state:
		&"idle":
			var d := dist_to_player()
			if d > 64.0 and (token or d > CLOSE_IN):
				walk_to(world.player.position, dt)
				_run_phase += move_speed() * dt * 0.052
				Rig.run(_target, STANCE, _run_phase)
				intent = &"close"
			elif d <= 76.0 and want_token():
				_aim = to_player().normalized() if d > 2.0 else Vector2(facing, 0)
				face_player()
				warn_sector(position, REACH, _aim, HALF_DEG, WINDUP, dmg, {"then": _slashed})
				set_state(&"windup")
			else:
				var moved := 0.0
				var from := position
				if d <= ASK_R and want_token():
					walk_to(world.player.position, dt)
					intent = &"close"
				elif d <= ASK_R and feint_step(dt):
					intent = &"feint"
				elif surround(dt, WAIT_RING + float(seed_id % 4) * 4.0, 0.9, smart()) > 0.0:
					intent = &"flank"
				moved = position.distance_to(from)
				_run_phase += moved * 0.05
				Rig.run(_target, STANCE, _run_phase)
			Rig.blend(pose, pose, _target, clampf(dt * 18.0, 0.0, 1.0))
		&"windup":
			Rig.blend(pose, pose, WIND, clampf(dt * 14.0, 0.0, 1.0))
		&"slash":
			Rig.blend(pose, pose, SLASH, clampf(dt * 40.0, 0.0, 1.0))
			if st >= 0.15:
				set_state(&"recover")
		&"recover":
			Rig.blend(pose, pose, STANCE, clampf(dt * 6.0, 0.0, 1.0))
			if st >= RECOVER:
				release_token()
				set_state(&"idle")


## The fan it would swing from where it stands (or from where it will have stepped in to).
func plan(c: Telegraph) -> bool:
	var v := to_player()
	var d := v.length()
	var n := v / d if d > 2.0 else Vector2(facing, 0)
	var walk := maxf(d - 66.0, 0.0)
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position + n * walk
	c.r = REACH
	c.dir = n
	c.half = deg_to_rad(HALF_DEG)
	c.dur = WINDUP + walk / maxf(move_speed(), 1.0)
	return true


func bid_bonus() -> float:
	return BACK_BID * smart() if behind_hero() else 0.0


## Walking to its formation post: the run cycle instead of the base's hop.
func on_march(_dt: float, px: float) -> void:
	_run_phase += px * 0.052
	Rig.run(_target, STANCE, _run_phase)
	Rig.blend(pose, pose, _target, 0.35)


func _slashed(_hit: bool) -> void:
	set_state(&"slash")
	G.fx.slash(position + Vector2(0, -52), _aim.angle(), REACH * 0.8, HALF_DEG * 2.0, {"thick": 12.0, "col": Ink.INK_SOFT, "life": 0.13})
	Sfx.play(&"enemy_swing", 0.7)


func on_flinch() -> void:
	Rig.copy(pose, STANCE)
	pose[Rig.TORSO] = -14.0
	pose[Rig.HEAD] = 10.0


# ======== LOOK ========
# A stick body under a pot helmet, with a short blade: the same line as the hero, but only the hero
# has a bare white head. What is drawn is authored here from `state` + `st` (the poses
# above the banner still drive `pose` for the logic; the look does not read them), so every beat
# is exact under hitstop and slow motion:
#   move     a low hurried run, the blade cocked and bobbing
#   windup   dips, snaps the blade up and back PAST its mark, settles, rises onto its toes while it
#            aims, and pulls back sharply once more just before it goes
#   slash    the frame the warning fires is already the contact pose with the blade's smear behind
#            it (that is the frame a hitstop freezes), then it overshoots and hangs on the follow-through
#   recover  sags, spent, with the blade at the ground, then heaves itself back into its stance
#   struck   folds around the blow, away from where it came from, head and arms trailing

const HEAD_W := 13.0             # half width of the helmet
const HEAD_H := 23.0
## The helmet (px from the head's centre; x = forward, y = up): a pot with a peak over the eyes
## and a guard down the back of the neck.
static var HELM: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(13.5, -3.0), Vector2(8.0, -10.5), Vector2(0.0, -12.0), Vector2(-9.0, -10.5), Vector2(-13.5, -7.0),
	Vector2(-11.5, 2.0), Vector2(-9.5, 9.0), Vector2(-3.0, 12.6), Vector2(4.0, 12.0), Vector2(9.5, 7.6),
	Vector2(10.8, 1.0),
]), 2)
const BLEND_IN := 0.07           # seconds a new state takes to take over from the last drawn pose
const SMEAR_T := 0.05            # seconds the blade's smear lives (3 frames)
const BLADE_L := 40.0            # drawn length of the blade from the fist
const SWING_FROM := 0.93         # share of the wind-up at which the downswing starts (2 frames early)

static var L_STANCE: PackedFloat32Array = Rig.pose({
	"torso": 14, "head": -8, "armF": 30, "elbowF": 80, "weaponF": 20, "armB": -24, "elbowB": 46,
	"legF": 22, "kneeF": 24, "legB": -20, "kneeB": 18,
})
static var L_RUN: Dictionary = Rig.run_style({"stride": 36.0, "lean": 20.0, "arm_swing": 16.0, "arm_f": 30.0, "arm_b": -12.0, "elbow": 74.0, "knee": 60.0, "bob": 4.0})
static var L_HIT: PackedFloat32Array = Rig.pose({
	"torso": -26, "head": 22, "armF": 118, "elbowF": 30, "weaponF": 46, "armB": 84, "elbowB": 18,
	"legF": 36, "kneeF": 6, "legB": -4, "kneeB": 42, "rootX": -6,
}, L_STANCE)
static var L_HIT_BACK: PackedFloat32Array = Rig.pose({       # struck from behind: thrown forward, head and arms left behind
	"torso": 36, "head": -26, "armF": -46, "elbowF": 24, "weaponF": -30, "armB": -72, "elbowB": 12,
	"legF": 34, "kneeF": 34, "legB": -22, "kneeB": 8, "rootX": 7,
}, L_STANCE)
# t = share of WINDUP. Dip, snap the blade up and back PAST its mark, settle, a slow rise onto the
# toes while it aims, and a last sharp pull into the back leg: the "and…" before the strike.
static var L_WIND: Array = Rig.clip(L_STANCE, [
	{"t": 0.0, "p": {}},
	{"t": 0.09, "e": "out_quad", "p": {"torso": 26, "head": -16, "armF": 4, "elbowF": 60, "weaponF": 40, "armB": -30, "kneeF": 36, "kneeB": 30}},
	{"t": 0.27, "e": "out_cubic", "p": {"torso": -24, "head": 16, "armF": 212, "elbowF": 40, "weaponF": -20, "armB": 80, "elbowB": 20, "legF": 34, "kneeF": 6, "legB": -30, "kneeB": 34, "rootX": -10, "rootY": -3}},
	{"t": 0.42, "e": "in_out_quad", "p": {"torso": -15, "head": 10, "armF": 196, "elbowF": 52, "weaponF": -26, "armB": 66, "elbowB": 34, "legF": 28, "kneeF": 12, "legB": -26, "kneeB": 28, "rootX": -7}},
	{"t": 0.80, "e": "in_out_quad", "p": {"torso": -21, "head": 13, "armF": 204, "elbowF": 60, "weaponF": -34, "armB": 76, "elbowB": 24, "legF": 31, "kneeF": 6, "legB": -28, "kneeB": 30, "rootX": -10, "rootY": -5}},
	{"t": SWING_FROM, "e": "in_quad", "p": {"torso": -28, "head": 19, "armF": 216, "elbowF": 70, "weaponF": -46, "armB": 86, "elbowB": 12, "legF": 35, "kneeF": 16, "legB": -33, "kneeB": 48, "rootX": -14}},
	# the blade is already coming over the top when the warning runs out: the hit lands on the 3rd frame
	{"t": 1.0, "e": "linear", "p": {"torso": 6, "head": -2, "armF": 152, "elbowF": 18, "weaponF": -8, "armB": 6, "elbowB": 20, "legF": 40, "kneeF": 26, "legB": -34, "kneeB": 16, "rootX": 2}},
])
# t = seconds since the warning fired (slash 0.15 s, then the recovery). The first key IS the
# contact pose; it drives through, recoils, then the body sags — spent — before it heaves itself
# upright again. That sag is the opening the player is given.
static var L_SLASH: Array = Rig.clip(L_STANCE, [
	{"t": 0.0, "p": {"torso": 34, "head": -18, "armF": 62, "elbowF": 4, "weaponF": 14, "armB": -48, "elbowB": 12, "legF": 44, "kneeF": 38, "legB": -36, "kneeB": 4, "rootX": 14}},
	{"t": 0.034, "e": "out_quad", "p": {"torso": 46, "head": -22, "armF": 34, "elbowF": 0, "weaponF": 6, "armB": -60, "elbowB": 6, "legF": 48, "kneeF": 46, "legB": -40, "kneeB": 2, "rootX": 18}},
	{"t": 0.13, "e": "out_cubic", "p": {"torso": 38, "head": -12, "armF": 42, "elbowF": 6, "weaponF": 8, "armB": -48, "elbowB": 16, "legF": 44, "kneeF": 40, "legB": -36, "kneeB": 6, "rootX": 14}},
	{"t": 0.44, "e": "in_out_quad", "p": {"torso": 49, "head": 8, "armF": 20, "elbowF": 8, "weaponF": 2, "armB": -28, "elbowB": 32, "legF": 42, "kneeF": 48, "legB": -32, "kneeB": 14, "rootX": 12}},
	{"t": 0.68, "e": "in_out_cubic", "p": {"torso": -7, "head": 7, "armF": 20, "elbowF": 72, "weaponF": 36, "armB": -10, "elbowB": 34, "legF": 14, "kneeF": 6, "legB": -12, "kneeB": 6, "rootY": -3}},
	{"t": 0.88, "e": "in_out_quad", "p": {}},
])

var _lp: PackedFloat32Array = Rig.new_pose()
var _lfrom: PackedFloat32Array = Rig.new_pose()
var _lj: Rig.Joints = Rig.Joints.new()
var _lstate: StringName = &"-"
var _lsince: float = 0.0
var _lidle: PackedFloat32Array = Rig.new_pose()
var _lrun_seen: float = -1.0
var _lmoved_at: float = -9.0


func draw_body() -> void:
	Kit.begin(self, true)
	_look_pose()
	Rig.solve(_lp, _lj, rig_scale)
	var c := Kit.line
	var hd := _lj.p[Rig.J_HEAD]
	var up := (hd - _lj.p[Rig.J_NECK]).normalized()
	var tilt := atan2(up.x, -up.y)
	# the blade's smear: the arc it has come through, on the frames of the downswing and just after
	var smear := 0.0             # radians of arc behind the blade
	var smear_w := 0.0
	if not preview and state == &"slash" and st < SMEAR_T:
		smear = 2.9 * (1.0 - st / SMEAR_T)
		smear_w = 20.0 * (1.0 - st / SMEAR_T)
	elif not preview and state == &"windup" and st > WINDUP * windup_mul() * SWING_FROM:
		smear = 1.5 * (st / (WINDUP * windup_mul()) - SWING_FROM) / (1.0 - SWING_FROM)
		smear_w = 14.0
	if smear > 0.05:
		var sh := _lj.p[Rig.J_SH]
		var tip := _lj.tip(BLADE_L)
		var a1 := (tip - sh).angle()
		Ink.crescent(self, sh, sh.distance_to(tip) + 3.0, a1 - smear, a1 + 0.05, smear_w, c, 0.86, 22)
	Kit.figure(self, _lj, Rig.HEAD_NONE)
	# the blade: a paper-white edge inside one ink contour, with a short guard across the fist
	var grip := _lj.hand(true)
	var along := _lj.weapon_dir(true)
	var across := Vector2(-along.y, along.x)
	Ink.taper(self, grip - along * 5.0, grip + along * BLADE_L, 8.2, 2.8, c)
	if not Kit.solid:
		Ink.taper(self, grip + along * 6.5, grip + along * (BLADE_L - 3.5), 3.4, 0.6, Kit.fill)
	Ink.stroke(self, grip + along * 3.0 - across * 6.0, grip + along * 3.0 + across * 6.0, Kit.lw, c)
	# the helmet: the grey of the look, one rim line over the eyes
	var fw := Vector2(-up.y, up.x)
	Ink.stroke(self, _lj.p[Rig.J_NECK], hd - up * 9.0, Kit.lw, c)
	Kit.thing(self, HELM, hd, fw, up, Kit.shade)
	Kit.tick(self, hd - fw * 10.6 + up * 4.6, hd + up * 6.6, hd + fw * 9.8 + up * 3.6)
	var eye := Kit.AUTO
	if not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0:
		if state == &"slash":
			eye = Kit.ANGRY
		elif state == &"recover" and st > 0.1 and st < 0.5:
			eye = Kit.SHUT             # spent
	Kit.eyes_px(self, hd + Vector2(3.5, 1.5).rotated(tilt), 8.4, 2.3, eye)


## Fill _lp with the pose for this frame.
func _look_pose() -> void:
	var now := state if stagger_t <= 0.0 or state != &"idle" else &"struck"
	if now != _lstate:
		Rig.copy(_lfrom, _lp if _lstate != &"-" else L_STANCE)
		_lstate = now
		_lsince = G.t
	var blend_in := BLEND_IN
	match now:
		&"windup":
			var w := st / (WINDUP * windup_mul())
			Rig.sample(L_WIND, w, _lp)
			# the last of the hold: the blade shakes with the strain
			_lp[Rig.WEAPON_F] += sin(st * 80.0) * 4.0 * smoothstep(0.55, 1.0, w)
		&"slash":
			Rig.sample(L_SLASH, st, _lp)
			blend_in = 0.0
		&"recover":
			Rig.sample(L_SLASH, 0.15 + st, _lp)
			blend_in = 0.0
		&"struck":
			# snaps into the hit pose, eases out of it as the stagger ends
			var hit_pose := L_HIT_BACK if push.x * facing > 40.0 else L_HIT
			Rig.blend(_lp, L_STANCE, hit_pose, Mx.ease(Mx.E.OUT_QUAD, stagger_t / FLINCH_TIME))
			blend_in = 0.0
		_:
			if stun_t > 0.0 and not preview:
				Rig.idle(_lp, L_STANCE, G.t * 1.6 + float(seed_id % 7), 3.0)
			elif preview or state == &"spawn":
				Rig.idle(_lp, L_STANCE, G.t + float(seed_id % 7))
			else:
				Rig.run(_lp, L_STANCE, _run_phase, L_RUN)
				_lp[Rig.WEAPON_F] = 20.0 + sin(_run_phase * 2.0) * 9.0       # the blade bobs a beat behind the hand
				# standing (holding a post, waiting its turn): settle out of the stride into the
				# guard instead of freezing mid-step. Judged on the world clock, so a hit-stop
				# never counts as "stopped".
				if _run_phase != _lrun_seen:
					_lrun_seen = _run_phase
					_lmoved_at = G.t
				var still := smoothstep(0.08, 0.3, G.t - _lmoved_at)
				if still > 0.0:
					Rig.idle(_lidle, L_STANCE, G.t * 1.2 + float(seed_id % 7))
					Rig.blend(_lp, _lp, _lidle, still)
	var since := G.t - _lsince
	if blend_in > 0.0 and since < blend_in:
		Rig.blend(_lp, _lfrom, _lp, Mx.ease(Mx.E.OUT_QUAD, since / blend_in))
