class_name Rig
## The stick figure: pose channels, cartoon clip sampling, secondary motion, forward kinematics,
## smears and the drawing routine. One rig for the hero, every job and every stick-bodied enemy.
##
## The figure is always solved FACING RIGHT in a local space whose origin is the ground point
## under the hip (x forward, y down, so the head has a negative y). Callers mirror it with
## draw_set_transform(offset, 0, Vector2(facing, 1)).
##
## ================================ HOW TO AUTHOR A MOVE ==========================================
## 1. A POSE is a PackedFloat32Array built ONCE from a partial dictionary (angles in DEGREES):
##        static var GUARD: PackedFloat32Array = Rig.pose({"torso": 8, "armF": 50, "elbowF": 80}, Rig.STANCE)
##    Classic channels
##      torso        0 = upright, + = leans forward          head     tilt relative to the neck
##      armF / armB  upper arm: 0 = hanging, +90 = forward, 180 = up, - = backward
##      elbowF / B   forearm relative to the upper arm: 0 = straight, + = flexes forward / up
##      legF / legB  thigh: 0 = straight down, + = forward   kneeF/B  0 = straight, + = shin folds back
##      rootX/rootY  hip offset in px (rootY < 0 lifts the body)   rot   whole-body roll about the hip
##      weaponF/B    held item relative to the forearm (0 = continues the forearm)
##      air          0 = lowest foot snaps to the ground, 1 = airborne (hip height = rootY only)
##    Cartoon channels (all 0 = "no change", so old poses look as before)
##      spine        torso CURVE: + = hunch / crunch forward "(", - = arch back ")"  (a line of action)
##      twist        shoulder line, px the FRONT shoulder comes forward (- = the back shoulder leads)
##      hips         hip line, px the FRONT hip comes forward
##      bowAF bowAB bowLF bowLB   limb bow as a fraction of its length (+ bulges to the + angle side)
##      strAF strAB strLF strLB   limb stretch: 0.3 = 30 % longer (a punching arm on its strike frame)
##      headSq       head stretch along the neck: +0.2 = 20 % taller and narrower, - = squashed
##      squash       whole figure about the feet: + = taller and thinner, - = flattened
##      smear        1 = this key is a STRIKE: the limb it stretches (strXX >= 0.26) swells toward its
##                   fist / foot while it flies INTO the key and on the frame it arrives, and a
##                   held blade always shows its sweep; -1 = forbid the blade sweep; 0 = nothing
##    F = front arm / leg (drawn on top, the weapon arm), B = back arm / leg.
##
## 2. A CLIP is a handful of key poses with timing tags. `t` is 0..1 over the action's duration,
##    `e` is the easing INTO that key (so each key says how the figure ARRIVES there):
##        Rig.clip(base, [ {"t": .., "p": {..}, "e": "..", "prev": true, "hold": true}, .. ], {"lag": {..}})
##      "prev": true   missing channels continue from the previous key instead of the base stance
##      "hold": true   same as "prev": the pose stays (list only what drifts — a MOVING hold)
##      "e"            linear · in_/out_/in_out_ quad cubic · in_expo out_expo out_quint in_quart out_quart
##                     in_out_sine · out_back (10 % overshoot) · out_back_big (22 %) · in_back (dips the
##                     other way first) · in_out_back · out_elastic (one clear bounce) · settle (soft
##                     overshoot) · hold (stay, then pop on the key) · spline (pass smoothly THROUGH the
##                     key: use it on a run of in-betweens so the figure does not stop at each one)
##      {"lag": {"head": 0.04, "elbowB": 0.03}}   third argument: those channels arrive that much later
##                     (fraction of the clip; negative = they lead). This is overlap.
##    A strike reads as hand-animated when it has: an anticipation key the opposite way, a strike of
##    2-3 frames into an OVERSHOT key (stretch, "smear": 1), that key HELD for one frame so the
##    stretched drawing is always shown, a settle that takes longer than the strike, and a hold.
##    Put keys on 60 fps frames (t = frame / (dur * 60)) and fire the gameplay event on the frame
##    the fist / blade arrives.
##
##    COMPLETE EXAMPLE — a straight punch of the front arm, 0.30 s = 18 frames, the fist lands on
##    frame 5 (t = 0.27). This is the novice's jab without its leg and weight channels:
##        static var JAB: Array = Rig.clip(STANCE, [
##            {"t": 0.00, "p": {"armF": -48, "elbowF": 118, "torso": -6, "spine": -10, "twist": -5}},           # coil: the elbow back behind the body
##            {"t": 0.16, "hold": true, "p": {"torso": -9, "armF": -54}},                                        # anticipation (a moving hold)
##            {"t": 0.27, "p": {"armF": 93, "elbowF": -3, "strAF": 0.32, "torso": 19, "spine": 11, "twist": 8},
##             "e": "in_quad", "smear": 1},                                                                      # strike: 2 frames, overshot
##            {"t": 0.30, "hold": true, "p": {}},                                                                # show the stretched drawing
##            {"t": 0.40, "prev": true, "p": {"strAF": 0.05, "elbowF": 3, "torso": 15, "spine": 6}, "e": "out_back"},   # settle onto the hit pose
##            {"t": 0.52, "hold": true, "p": {"torso": 13}},                                                     # hold
##            {"t": 0.76, "p": {"armF": 34, "elbowF": 66, "torso": 3}, "e": "in_out_quad"},                      # loose pull-back
##            {"t": 1.00, "p": {}, "e": "settle"},                                                               # the stance again
##        ], {"lag": {"head": 0.03}})
##    and in the job:  return {"id": &"x_jab", "kind": &"basic", "dur": 0.30, "aspd": true, "clip": JAB,
##                             "move": 0.85, "cancel": 0.62, "events": [{"t": 0.27, "fn": _hit}]}
##    ("move" > 0 on a basic = FREE LEGS: the run cycle keeps playing under the clip; add
##    "aim_leg": 1.0 next to "aim_pose" when the kicking leg should follow the aim too.)
##    FEET. On the Player a basic's feet are PLANTED: when its "lunge" (or a knock-back) carries the
##    body, or the clip shifts rootX, a foot the pose keeps on the floor stays where it is in the
##    world and then steps after the body (Player._plant_feet). Key the stance you want to ARRIVE
##    in; do not key leg angles to fake a step. A skill opts in with "plant": true in its action.
##
## 3. You get for free, on every figure:
##      - limbs and the torso drawn as CURVES (rounded elbows / knees, bow from the channels and
##        from drag when a limb whips);
##      - ONE SILHOUETTE: the figure is inked as a single black shape and cut free of whatever is
##        behind it by a halo in the ground colour (Rig.draw's `outline`). Limbs that cross simply
##        cross, as in a line drawing: there are no inner edges, no double lines;
##      - SMEARS, only where a key asks for them ("smear": 1, see above): the striking limb swells
##        for a frame or two, and Rig.draw_blade draws the crescent a fast blade swept that tick.
##        A foot that stands on the floor never smears or bows, however fast the body moves over
##        it. Nothing is drawn across a cut: a figure that was not solved on the previous world
##        tick (spawn, teleport, respawn) starts clean, a frozen world (hitstop) holds the smear
##        frame, and j.cut() forces a clean start. j.smears = false switches them off for a figure;
##      - on the Player: SECONDARY MOTION (Rig.Motion / Rig.follow — the head trails and settles, the
##        torso rocks back after a strike, arms and weapons overshoot). Any figure can opt in:
##            var mo := Rig.Motion.new()     var shown := Rig.new_pose()
##            Rig.follow(mo, pose, shown, dt)     Rig.solve(shown, j)       # instead of Rig.solve(pose, j)
##    Look at the result frame by frame with the motion sheet tool: src/test/motion_sheet.gd.
##
## 4. Locomotion helpers: Rig.idle (breathing, weight shift, planted feet), Rig.run (contact / down /
##    passing / up cycle with planted feet; style from Rig.run_style), Rig.plant, Rig.leg_ik.
##
## COST (script side, per figure; measure with `--tool=motion_sheet --ms=bench`): a limb is 2-6
## quads + caps, and Rig.draw inks every part twice when it has a halo (halo pass, ink pass). No
## allocations.
## =================================================================================================

const TORSO := 0
const HEAD := 1
const ARM_F := 2
const ELBOW_F := 3
const ARM_B := 4
const ELBOW_B := 5
const LEG_F := 6
const KNEE_F := 7
const LEG_B := 8
const KNEE_B := 9
const ROOT_X := 10
const ROOT_Y := 11
const ROT := 12
const WEAPON_F := 13
const WEAPON_B := 14
const AIR := 15
# cartoon channels (0 = no change)
const SPINE := 16
const TWIST := 17
const HIPS := 18
const BOW_AF := 19
const BOW_AB := 20
const BOW_LF := 21
const BOW_LB := 22
const STR_AF := 23
const STR_AB := 24
const STR_LF := 25
const STR_LB := 26
const HEAD_SQ := 27
const SQUASH := 28
const SMEAR := 29
const N := 30

const KEY := {
	"torso": TORSO, "head": HEAD, "armF": ARM_F, "elbowF": ELBOW_F, "armB": ARM_B, "elbowB": ELBOW_B,
	"legF": LEG_F, "kneeF": KNEE_F, "legB": LEG_B, "kneeB": KNEE_B, "rootX": ROOT_X, "rootY": ROOT_Y,
	"rot": ROT, "weaponF": WEAPON_F, "weaponB": WEAPON_B, "air": AIR,
	"spine": SPINE, "twist": TWIST, "hips": HIPS,
	"bowAF": BOW_AF, "bowAB": BOW_AB, "bowLF": BOW_LF, "bowLB": BOW_LB,
	"strAF": STR_AF, "strAB": STR_AB, "strLF": STR_LF, "strLB": STR_LB,
	"headSq": HEAD_SQ, "squash": SQUASH, "smear": SMEAR,
}

# Bone lengths (px at scale 1).
const L_TORSO := 34.0
const L_UPPER := 17.0
const L_FORE := 17.0
const L_THIGH := 22.0
const L_SHIN := 22.0
const HEAD_R := 11.0
const NECK := 3.0
const LW := 3.8            # THE PEN: every contour in the game is drawn with this weight (world px)
const STAND_H := L_THIGH + L_SHIN
const BODY_H := STAND_H + L_TORSO + NECK + HEAD_R * 2.0     # ~103 px to the top of the head

# Joint indices in Joints.p
const J_HIP := 0
const J_NECK := 1
const J_HEAD := 2
const J_SH := 3            # shoulder centre (on the spine)
const J_EL_F := 4
const J_HA_F := 5
const J_EL_B := 6
const J_HA_B := 7
const J_KN_F := 8
const J_FT_F := 9
const J_KN_B := 10
const J_FT_B := 11
const J_SH_F := 12         # where each arm / leg is attached (= J_SH / J_HIP unless twist / hips)
const J_SH_B := 13
const J_HP_F := 14
const J_HP_B := 15
const J_N := 16

## Head styles for Rig.draw (last argument).
const HEAD_AUTO := -1      # legacy: a solid head, or a thin ring when `hollow` has alpha
const HEAD_FILL := 0       # solid head
const HEAD_RING := 1       # THE HERO: an outlined circle (fill = `hollow`, or Pal.LIGHT)
const HEAD_NONE := 2       # no head: the caller draws its own shape at j.p[Rig.J_HEAD]

## Smear thresholds: tip speed in px/s at scale 1 (60 fps: 900 = 15 px per frame).
const BLADE_V0 := 1000.0   # weapon tips (Rig.draw_blade)
const BLADE_V1 := 2100.0

const _ROUND := 0.64       # how far the curve's handles reach toward the elbow / knee (1 = tightest)
const _DRAG_K := 0.0075    # px of bow per px/s of sideways tip speed
const _DRAG_MAX := 0.17    # ... capped at this fraction of the limb length
const _PAD := 1.0          # same conventions as Ink: quads carry a signed distance in UV + 8
const _UVO := 8.0
const _MAXP := 11          # room for the curve samples of a body part (a limb: 3-10, i.e. at most 9 quads; the torso 6)

const _TIP := [J_HA_F, J_HA_B, J_FT_F, J_FT_B]
const _ROOT := [J_SH_F, J_SH_B, J_HP_F, J_HP_B]


## What a skin changes about the drawn figure (see SkinLook, Skins): a colour per part instead of one for all, and
## shoes in place of the drawn-on feet. Handed to draw(); an enemy never has one.
class Dress:
	## back arm, back leg, torso, front leg, front arm, head: the parts in the order they are inked
	var cols := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
	var smear := Color(0, 0, 0, 0)        # what a fast limb smears in (alpha 0 = its own colour)
	var skull := -1.0                     # his head's own line (-1 = as heavy as the rest: a heavy one would leave no room for a face)
	var shod := false                     # shoe() draws the feet ...
	var lift := 0.0                       # ... and the legs end this many px above his ankles, inside it (a skate is open below)

	## One shoe. `o` = the point of the sole under his ankle, `fw` / `up` = toward the toe / off the ground (as long
	## as the figure's scale), so a shoe is authored in px: x forward, y up, y 0 = the ground.
	func shoe(_ci: CanvasItem, _o: Vector2, _fw: Vector2, _up: Vector2, _front: bool) -> void:
		pass

	var marked := false                   # mark() draws a pattern on every part, over its ink and under the next part

	## The pattern of a part (0 back arm, 1 back leg, 2 torso, 3 front leg, 4 front arm): its curve lies in _cp / _cn.
	func mark(_ci: CanvasItem, _part: int, _j: Joints) -> void:
		pass


## Solved joint positions (local space, facing right) plus what the drawing needs.
class Joints:
	var p := PackedVector2Array()
	var w_f := 0.0          # weapon direction in RADIANS (0 = down, + = forward), front hand
	var w_b := 0.0
	var head_r := HEAD_R
	var s := 1.0
	var head_ax := Vector2(0.0, -1.0)     # unit "up" axis of the head
	var head_st := 1.0                    # head stretch along that axis (1 = round)
	var tan0 := Vector2(0.0, -1.0)        # spine direction at the hip / at the neck (unit vectors)
	var tan1 := Vector2(0.0, -1.0)
	var bow := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])   # resolved bow in px: arm F, arm B, leg F, leg B
	# --- motion tracking (smears, drag); filled by Rig.solve ---
	var smears := true                    # false = this figure never smears
	var q := PackedVector2Array()         # the joints one tick ago
	var qw_f := 0.0
	var qw_b := 0.0
	var sm := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # speed of each tip relative to its root on the last tick (px/s at scale 1): hand F, hand B, foot F, foot B
	var sw := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # SMEAR 0..1 of that limb on this tick: it swells toward its fist / foot
	var qs := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # each limb's stretch channel one tick ago
	# the drawn smear of each limb (see Rig._smear): the path its tip has flown since its strike began
	var st := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])   # TAIL: the tip relative to its root when the strike began
	var sa := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # angle the tip has swept about its root since then (radians, signed)
	var sk := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # strength 0..1 (0 = nothing drawn)
	var sf := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # how far the tail has caught up with the tip (1 = gone)
	var sth := PackedByteArray([0, 0, 0, 0])              # 1 = the limb was THROWN (a glove), 0 = it SWUNG (a crescent): decided while it flies
	var sdt := 0.0                        # dt between q and p (0 = q is not a valid previous frame)
	var force := 0                        # 1 = this tick is (the arrival of) a tagged strike, -1 = smears forbidden
	var tag := 0                          # the pose's own "smear" tag on the last solve
	var stamp := -1.0                     # world time of the last solve
	var drag := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

	func _init() -> void:
		p.resize(J_N)
		q.resize(J_N)

	## Copy the POSE of another figure (afterimages). Motion tracking is not copied: a copy never smears.
	func copy_from(o: Joints) -> void:
		for i in J_N:
			p[i] = o.p[i]
		w_f = o.w_f
		w_b = o.w_b
		head_r = o.head_r
		s = o.s
		head_ax = o.head_ax
		head_st = o.head_st
		tan0 = o.tan0
		tan1 = o.tan1
		for i in 4:
			bow[i] = o.bow[i]
			sm[i] = 0.0
			sw[i] = 0.0
			qs[i] = 0.0
			sk[i] = 0.0
			sf[i] = 0.0
			sa[i] = 0.0
			drag[i] = 0.0
		sdt = 0.0
		force = 0
		tag = 0
		stamp = -1.0

	## Copy everything including the smear of that frame (frame-exact replays, contact sheets).
	func snapshot_from(o: Joints) -> void:
		copy_from(o)
		for i in J_N:
			q[i] = o.q[i]
		qw_f = o.qw_f
		qw_b = o.qw_b
		for i in 4:
			sm[i] = o.sm[i]
			sw[i] = o.sw[i]
			qs[i] = o.qs[i]
			st[i] = o.st[i]
			sa[i] = o.sa[i]
			sk[i] = o.sk[i]
			sf[i] = o.sf[i]
			sth[i] = o.sth[i]
		sdt = o.sdt
		force = o.force
		tag = o.tag
		smears = o.smears

	## Forget the previous frame: the next solve starts clean (teleports of the POSE, respawns).
	func cut() -> void:
		sdt = 0.0
		stamp = -1.0
		force = 0
		tag = 0
		for i in 4:
			sm[i] = 0.0
			sw[i] = 0.0
			qs[i] = 0.0
			sk[i] = 0.0
			sf[i] = 0.0
			sa[i] = 0.0
			drag[i] = 0.0

	## Unit vector of the weapon held in the front (or back) hand.
	func weapon_dir(front: bool = true) -> Vector2:
		var ang := w_f if front else w_b
		return Vector2(sin(ang), cos(ang))

	func hand(front: bool = true) -> Vector2:
		return p[J_HA_F] if front else p[J_HA_B]

	func tip(length: float, front: bool = true) -> Vector2:
		return hand(front) + weapon_dir(front) * length


# --- poses -------------------------------------------------------------------------------------

static func new_pose() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(N)
	return out


## Full pose from a partial dictionary ({"torso": 10, "armF": 90, ...}); missing keys come from
## `base` (or 0). Build poses ONCE (at load / in _init), never per frame.
static func pose(partial: Dictionary, base: PackedFloat32Array = PackedFloat32Array()) -> PackedFloat32Array:
	var out := new_pose()
	for i in mini(base.size(), N):
		out[i] = base[i]
	for k in partial:
		assert(KEY.has(k), "Rig.pose: unknown key '%s'" % k)
		out[KEY[k]] = float(partial[k])
	return out


static func copy(out: PackedFloat32Array, src: PackedFloat32Array) -> void:
	for i in N:
		out[i] = src[i]


static func blend(out: PackedFloat32Array, a: PackedFloat32Array, b: PackedFloat32Array, t: float) -> void:
	for i in N:
		out[i] = a[i] + (b[i] - a[i]) * t


## Neutral standing pose every job stance starts from.
static var STANCE: PackedFloat32Array = pose({
	"torso": 4, "armF": 16, "elbowF": 24, "armB": -14, "elbowB": 20, "legF": 10, "kneeF": 8, "legB": -10, "kneeB": 8,
})


# --- easing --------------------------------------------------------------------------------------

const E_HOLD := 100
const E_SPLINE := 101
const E_OUT_ELASTIC := 102
const E_SETTLE := 103
const E_IN_BACK := 104
const E_IN_OUT_BACK := 105
const E_IN_OUT_SINE := 106
const E_OUT_BACK_BIG := 107
const E_IN_QUART := 108
const E_OUT_QUART := 109

## Easing names a clip key may use on top of Mx.EASE_NAMES.
const EASE := {
	"hold": E_HOLD, "spline": E_SPLINE, "out_elastic": E_OUT_ELASTIC, "settle": E_SETTLE, "in_back": E_IN_BACK,
	"in_out_back": E_IN_OUT_BACK, "in_out_sine": E_IN_OUT_SINE, "out_back_big": E_OUT_BACK_BIG,
	"in_quart": E_IN_QUART, "out_quart": E_OUT_QUART,
}


static func ease_id(ename: String) -> int:
	if EASE.has(ename):
		return int(EASE[ename])
	assert(Mx.EASE_NAMES.has(ename), "Rig.clip: unknown easing '%s'" % ename)
	return int(Mx.EASE_NAMES.get(ename, Mx.E.LINEAR))


## Easing curve for an id from ease_id(): 0..1 in, 0..1 out (overshooting ones leave that range).
static func ease_at(e: int, u: float) -> float:
	if e < 100:
		return Mx.ease(e, u)
	u = clampf(u, 0.0, 1.0)
	match e:
		E_HOLD:
			return 1.0 if u >= 1.0 else 0.0
		E_OUT_ELASTIC:
			return 1.0 - exp(-7.0 * u) * cos(10.0 * u) * (1.0 - u)
		E_SETTLE:
			return 1.0 - exp(-5.5 * u) * cos(6.5 * u) * (1.0 - u)
		E_IN_BACK:
			return 2.70158 * u * u * u - 1.70158 * u * u
		E_IN_OUT_BACK:
			var c2 := 2.5949095
			if u < 0.5:
				return (pow(2.0 * u, 2.0) * ((c2 + 1.0) * 2.0 * u - c2)) * 0.5
			return (pow(2.0 * u - 2.0, 2.0) * ((c2 + 1.0) * (u * 2.0 - 2.0) + c2) + 2.0) * 0.5
		E_IN_OUT_SINE:
			return 0.5 - 0.5 * cos(PI * u)
		E_OUT_BACK_BIG:
			var w := u - 1.0
			return 1.0 + 4.2 * w * w * w + 3.2 * w * w
		E_IN_QUART:
			return u * u * u * u
		E_OUT_QUART:
			var v := 1.0 - u
			return 1.0 - v * v * v * v
	return u


# --- clips -------------------------------------------------------------------------------------

## Build a keyframe clip (see the header for the full how-to).
##   base: the stance pose missing keys fall back to
##   keys: [{ "t": 0..1, "p": {partial pose}, "e": "out_expo" (easing INTO this key), "prev": true,
##            "hold": true, "smear": 1 | -1 }]
##   opts: {"lag": {"head": 0.04, ...}}  per-channel delay as a fraction of the clip (overlap)
## Returns an Array of { t: float, pose: PackedFloat32Array, e: int } sorted by t.
static func clip(base: PackedFloat32Array, keys: Array, opts: Dictionary = {}) -> Array:
	var out: Array = []
	var prev := base
	for k: Dictionary in keys:
		var part: Dictionary = k.get("p", {})
		var b: PackedFloat32Array = prev if (k.get("prev", false) or k.get("hold", false)) else base
		var p := pose(part, b)
		# a smear tag belongs to ONE key (it is not inherited through "prev") and to the HOLD on
		# that key: the frame the strike is reached on is usually already inside the hold
		if not part.has("smear"):
			p[SMEAR] = float(k.get("smear", prev[SMEAR] if k.get("hold", false) and prev.size() == N else 0.0))
		out.append({"t": float(k.get("t", 0.0)), "pose": p, "e": ease_id(String(k.get("e", "linear")))})
		prev = p
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.t < y.t)
	var lag: Dictionary = opts.get("lag", {})
	if not lag.is_empty() and not out.is_empty():
		# group the lagged channels by their delay: one extra sample per distinct delay
		var vals := PackedFloat32Array()
		var chans: Array = []
		for key in lag:
			assert(KEY.has(key), "Rig.clip: unknown lag channel '%s'" % key)
			var d := float(lag[key])
			var gi := vals.find(d)
			if gi < 0:
				vals.append(d)
				chans.append(PackedInt32Array())
				gi = vals.size() - 1
			var list: PackedInt32Array = chans[gi]
			list.append(int(KEY[key]))
			chans[gi] = list
		var head: Dictionary = out[0]
		head["lagv"] = vals
		head["lagc"] = chans
	return out


static var _tmp := new_pose()


## Sample a clip at t (0..1) into `out`.
static func sample(c: Array, t: float, out: PackedFloat32Array) -> void:
	var n := c.size()
	if n == 0:
		return
	_sample_at(c, n, t, out)
	var head: Dictionary = c[0]
	if head.has("lagv"):
		var vals: PackedFloat32Array = head.lagv
		var chans: Array = head.lagc
		for g in vals.size():
			_sample_at(c, n, t - vals[g], _tmp)
			var list: PackedInt32Array = chans[g]
			for ch in list:
				out[ch] = _tmp[ch]


## Where to sample a clip on a tick that took it from t0 to t1 (0..1): t1 — unless a STRIKE key
## ("smear": 1) lies in between, then that key itself. A fast attack (attack speed, a long frame)
## never steps over its strike drawing: the frame that crosses the key shows it, smear and all.
static func strike_time(c: Array, t0: float, t1: float) -> float:
	var i := 1
	var n := c.size()
	while i < n:
		var k: Dictionary = c[i]
		var tk: float = k.t
		if tk > t1:
			break
		if tk > t0 and int(k.e) != E_HOLD:
			var kp: PackedFloat32Array = k.pose
			if kp[SMEAR] >= 0.5:
				return tk - 0.00001
		i += 1
	return t1


static func _sample_at(c: Array, n: int, t: float, out: PackedFloat32Array) -> void:
	var first: Dictionary = c[0]
	if t <= float(first.t):
		copy(out, first.pose)
		return
	var last: Dictionary = c[n - 1]
	if t >= float(last.t):
		copy(out, last.pose)
		return
	var i := 0
	while i < n - 2 and float(c[i + 1].t) <= t:
		i += 1
	var a: Dictionary = c[i]
	var b: Dictionary = c[i + 1]
	var ta: float = a.t
	var tb: float = b.t
	var span := tb - ta
	var u := (t - ta) / span if span > 0.0 else 1.0
	var e: int = b.e
	var pa: PackedFloat32Array = a.pose
	var pb: PackedFloat32Array = b.pose
	if e == E_HOLD:
		copy(out, pa)
	elif e == E_SPLINE:
		# Hermite through the keys: the velocity is shared with the neighbours wherever the
		# segment before / after is a spline too, so the figure flows THROUGH the in-between.
		var u2 := u * u
		var u3 := u2 * u
		var h00 := 2.0 * u3 - 3.0 * u2 + 1.0
		var h10 := (u3 - 2.0 * u2 + u) * span
		var h01 := -2.0 * u3 + 3.0 * u2
		var h11 := (u3 - u2) * span
		var ka := 0.0
		var kb := 0.0
		var pp := pa
		var pn := pb
		if i >= 1 and int(a.e) == E_SPLINE:
			var z: Dictionary = c[i - 1]
			pp = z.pose
			ka = 1.0 / maxf(tb - float(z.t), 0.0001)
		if i + 2 < n and int(c[i + 2].e) == E_SPLINE:
			var y: Dictionary = c[i + 2]
			pn = y.pose
			kb = 1.0 / maxf(float(y.t) - ta, 0.0001)
		for ch in N:
			out[ch] = h00 * pa[ch] + h10 * (pb[ch] - pp[ch]) * ka + h01 * pb[ch] + h11 * (pn[ch] - pa[ch]) * kb
	else:
		blend(out, pa, pb, ease_at(e, u))
	out[SMEAR] = pa[SMEAR] if e == E_HOLD else pb[SMEAR]       # a key's tag covers the move INTO it


# --- secondary motion (pose-space springs) -----------------------------------------------------------

## Per-figure state of the secondary motion. Keep one next to the figure's pose.
##   var mo := Rig.Motion.new()
##   Rig.follow(mo, target_pose, out_pose, dt)      # every tick, with the WORLD dt
##   Rig.solve(out_pose, j, 1.0, dt)
## `gain` scales all of it (0 = off, 1 = default, heavy / stiff characters ~0.5); call reset()
## when the pose is cut to something unrelated (respawn, a new body).
class Motion:
	var y := PackedFloat32Array()        # spring offset per channel (what the part still has to catch up)
	var v := PackedFloat32Array()
	var last := PackedFloat32Array()     # the target one tick ago
	var ready := false
	var gain := 1.0

	func _init() -> void:
		y.resize(N)
		v.resize(N)
		last.resize(N)

	func reset() -> void:
		ready = false


# Sprung channels: [channel, spring group, gain]. Groups: 0 head, 1 torso, 2 arms, 3 weapons, 4 root.
const _SPR := [
	[HEAD, 0, 0.85], [TORSO, 1, 0.3], [SPINE, 1, 0.55],
	[ARM_F, 2, 0.16], [ELBOW_F, 2, 0.24], [ARM_B, 2, 0.16], [ELBOW_B, 2, 0.24],
	[WEAPON_F, 3, 0.34], [WEAPON_B, 3, 0.34], [ROOT_X, 4, 0.3], [ROOT_Y, 4, 0.45],
]
const _SPR_W := [19.0, 30.0, 36.0, 30.0, 26.0]       # natural frequency (rad/s) per group
const _SPR_Z := [0.36, 0.44, 0.42, 0.4, 0.5]         # damping ratio per group (< 1 = overshoots)
const _SPR_CUT := 70.0                               # a jump bigger than this in one tick is a cut, not motion
static var _spr_k := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])


## Secondary motion: `out` = `target` plus what each sprung part still has to catch up (it trails
## while the pose accelerates and overshoots when the pose stops). Exact for any dt (closed-form
## damped spring), deterministic, and dt = 0 leaves the state untouched.
static func follow(mo: Motion, target: PackedFloat32Array, out: PackedFloat32Array, dt: float) -> void:
	var y := mo.y
	var v := mo.v
	var last := mo.last
	if not mo.ready:
		mo.ready = true
		for i in N:
			y[i] = 0.0
			v[i] = 0.0
			last[i] = target[i]
	if dt > 0.0:
		for g in 5:
			var w: float = _SPR_W[g]
			var z: float = _SPR_Z[g]
			var al := z * w
			var wd := w * sqrt(1.0 - z * z)
			var ex := exp(-al * dt)
			var cs := cos(wd * dt)
			var sn := sin(wd * dt)
			_spr_k[g * 4] = ex * (cs + al / wd * sn)
			_spr_k[g * 4 + 1] = ex * sn / wd
			_spr_k[g * 4 + 2] = -ex * (w * w / wd) * sn
			_spr_k[g * 4 + 3] = ex * (cs - al / wd * sn)
		var d_torso := target[TORSO] - last[TORSO] + (target[SPINE] - last[SPINE]) * 0.5
		var d_af := target[ARM_F] - last[ARM_F]
		var d_ab := target[ARM_B] - last[ARM_B]
		for row: Array in _SPR:
			var ch: int = row[0]
			var g: int = row[1]
			var d := target[ch] - last[ch]
			# overlap down the chain: the head is dragged by the torso, the forearm by the upper arm,
			# the weapon by the whole arm
			match ch:
				HEAD: d += d_torso * 0.6
				ELBOW_F: d += d_af * 0.3
				ELBOW_B: d += d_ab * 0.3
				WEAPON_F: d += (d_af + target[ELBOW_F] - last[ELBOW_F]) * 0.4
				WEAPON_B: d += (d_ab + target[ELBOW_B] - last[ELBOW_B]) * 0.4
			if absf(d) > _SPR_CUT:
				d = 0.0
			var y0 := y[ch] - d
			var v0 := v[ch]
			y[ch] = clampf(_spr_k[g * 4] * y0 + _spr_k[g * 4 + 1] * v0, -80.0, 80.0)
			v[ch] = _spr_k[g * 4 + 2] * y0 + _spr_k[g * 4 + 3] * v0
		for i in N:
			last[i] = target[i]
	for i in N:
		out[i] = target[i]
	var k := mo.gain
	if k != 0.0:
		for row: Array in _SPR:
			var ch: int = row[0]
			out[ch] += y[ch] * float(row[2]) * k


# --- procedural locomotion -----------------------------------------------------------------------

## Two-bone leg IK in pose units (px at scale 1): put a foot at (fx, fy) relative to that leg's hip
## joint (x forward, y down). Writes the thigh / knee angles; a target out of reach stretches the
## leg (up to `max_stretch`) instead of snapping straight — a cartoon stride.
static func leg_ik(out: PackedFloat32Array, front: bool, fx: float, fy: float, max_stretch: float = 0.14) -> void:
	var d := sqrt(fx * fx + fy * fy)
	var st := 0.0
	if d > STAND_H:
		st = minf(d / STAND_H - 1.0, max_stretch)
		d = minf(d, STAND_H * (1.0 + st))
	d = maxf(d, 4.0)
	var l := L_THIGH * (1.0 + st)
	var al := acos(clampf(d / (2.0 * l), -1.0, 1.0))     # equal bones: thigh sits `al` ahead of the hip-foot line
	var leg := rad_to_deg(atan2(fx, fy) + al)
	var knee := rad_to_deg(al * 2.0)
	if front:
		out[LEG_F] = leg
		out[KNEE_F] = knee
		out[STR_LF] = st
	else:
		out[LEG_B] = leg
		out[KNEE_B] = knee
		out[STR_LB] = st


## Keep the feet where `base` has them and move the hip by (dx, dy) px (dy > 0 sinks): weight
## shifts, breathing, crouches and recoils with PLANTED feet.
static func plant(out: PackedFloat32Array, base: PackedFloat32Array, dx: float, dy: float) -> void:
	var hb := base[HIPS]
	var a := deg_to_rad(base[LEG_F])
	var l := 1.0 + base[STR_LF]
	var fx := hb + sin(a) * L_THIGH * l
	var fy := cos(a) * L_THIGH * l
	a -= deg_to_rad(base[KNEE_F])
	fx += sin(a) * L_SHIN * l
	fy += cos(a) * L_SHIN * l
	leg_ik(out, true, fx - dx - out[HIPS], fy - dy)
	a = deg_to_rad(base[LEG_B])
	l = 1.0 + base[STR_LB]
	fx = -hb + sin(a) * L_THIGH * l
	fy = cos(a) * L_THIGH * l
	a -= deg_to_rad(base[KNEE_B])
	fx += sin(a) * L_SHIN * l
	fy += cos(a) * L_SHIN * l
	leg_ik(out, false, fx - dx + out[HIPS], fy - dy)
	out[ROOT_X] = base[ROOT_X] + dx


## Living idle on top of a stance: breathing, a slow weight shift over planted feet, arms and head
## that follow a beat late. Never a frozen frame, never a visible loop.
static func idle(out: PackedFloat32Array, base: PackedFloat32Array, time: float, amp: float = 1.0) -> void:
	copy(out, base)
	var br := sin(time * 2.5)                    # breath
	var late := sin(time * 2.5 - 0.9)            # arms follow the chest
	var sway := sin(time * 0.83 + 0.4)           # weight shift
	var drift := sin(time * 0.47 + 1.7)
	out[TORSO] += (br * 1.0 + sway * 1.5) * amp
	out[SPINE] += (2.0 + br * 3.4) * amp
	out[HEAD] += (-br * 1.4 - sway * 1.1 + drift * 2.0) * amp
	out[ARM_F] += (late * 4.2 + sway * 1.6) * amp
	out[ARM_B] -= (late * 4.2 - sway * 1.6) * amp
	out[ELBOW_F] += (late * 3.0 + 1.0) * amp
	out[ELBOW_B] += (late * 2.6 + 1.0) * amp
	out[TWIST] += sway * 0.9 * amp
	out[SQUASH] += br * 0.02 * amp
	# the breath is in the knees too: the hips sink a hair as the chest empties
	plant(out, base, sway * 2.2 * amp, (0.9 - br * 0.9) * amp)


## Run style: build once with run_style({...}) and reuse.
##   stride   leg swing in degrees (42 = no foot sliding at Player.RUN_PHASE_PER_PX; scales the step)
##   cycle_px > 0: the ground covered per full cycle — the stance is then sized so the planted foot
##            does not slide at all, whatever `stride` says (pass TAU / (phase per px))
##   lean, arm_swing, arm_f, arm_b, elbow   torso lean and the arm carriage (degrees)
##   knee     how high the heel kicks up behind and the knee drives in front (62 = a run, 30 = a shuffle)
##   bob      vertical bounce in px     twist  shoulder counter-rotation in px     spine  hunch in degrees
##   sq       squash on the down beat / stretch on the push-off (fraction)
##   sink     px the hips ride lower than a standing figure's (deeper knees: a heavier, springier run)
const RUN_DEFAULT := {"stride": 42.0, "lean": 14.0, "arm_swing": 46.0, "arm_f": 0.0, "arm_b": 0.0, "elbow": 62.0, "knee": 62.0, "bob": 3.0,
	"cycle_px": 0.0, "twist": 3.0, "spine": 6.0, "sq": 0.03, "sink": 1.5}

static func run_style(o: Dictionary) -> Dictionary:
	var d := RUN_DEFAULT.duplicate()
	d.merge(o, true)
	return d


const _RUN_FS := 0.4          # fraction of the cycle a foot spends on the ground (< 0.5 = a flight phase)

# THE SWING of a running leg, keyed the way it is drawn: where the foot is at seven moments
# between toe-off (u = 0) and the next contact (u = 1).
#   x  fraction of the way from the toe-off point to the contact point (< 0 = still going back)
#   h  height off the floor, fraction of the style's lift
# toe-off -> the heel flicks up BEHIND and hangs there while the other foot lands and the body
# sinks (the leg is tucked behind the standing leg, not knotted around it) -> the knee DRIVES
# through and up as the standing leg pushes off -> the shin swings out, reaches a little too
# far and comes back onto the floor already travelling with it.
static var _SW_U := PackedFloat32Array([0.0, 0.14, 0.34, 0.54, 0.74, 0.9, 1.0])
static var _SW_X := PackedFloat32Array([0.0, -0.1, -0.02, 0.26, 0.74, 1.035, 1.0])
static var _SW_H := PackedFloat32Array([0.0, 0.5, 0.96, 1.0, 0.72, 0.32, 0.0])


## A smooth curve through keys (us ascending from 0 to 1): Hermite with the tangents of the
## neighbours, so it flows through every key without stopping on it.
## A smooth curve through a few keys (us ascending, vs the values): what a hand-timed beat is
## made of — a bounce, a foot's path. No allocation.
static func keyed(us: PackedFloat32Array, vs: PackedFloat32Array, u: float) -> float:
	return _keyed(us, vs, u)


static func _keyed(us: PackedFloat32Array, vs: PackedFloat32Array, u: float) -> float:
	var n := us.size()
	if u <= us[0]:
		return vs[0]
	if u >= us[n - 1]:
		return vs[n - 1]
	var i := 0
	while i < n - 2 and us[i + 1] <= u:
		i += 1
	var u0 := us[i]
	var u1 := us[i + 1]
	var span := u1 - u0
	var m0 := (vs[i + 1] - vs[i]) / span
	var m1 := m0
	if i > 0:
		m0 = (vs[i + 1] - vs[i - 1]) / (u1 - us[i - 1])
	if i + 2 < n:
		m1 = (vs[i + 2] - vs[i]) / (us[i + 2] - u0)
	var t := (u - u0) / span
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * vs[i] + (t3 - 2.0 * t2 + t) * span * m0 \
		+ (-2.0 * t3 + 3.0 * t2) * vs[i + 1] + (t3 - t2) * span * m1


## Run cycle. `phase` advances with distance travelled (radians, TAU = two steps). The front foot
## touches down at phase 0, the back foot at PI. Each step is the four drawings of a run:
##   CONTACT  the lead leg reaches, the other trails behind, the body is coming down;
##   DOWN     the weight lands: the hips sink, the knee gives, the chest drops, the heel behind is UP;
##   PASS     quick — the trailing knee comes through under the body;
##   UP       the standing leg pushes off long and straight behind, the other knee is driven high,
##            the body is at the top of its bounce and leaves the floor.
## The planted foot travels straight back under the hip at exactly the ground's speed (no slide).
## Arms and shoulders counter the legs; the forearms and the head arrive a beat late.
static func run(out: PackedFloat32Array, base: PackedFloat32Array, phase: float, o: Dictionary = RUN_DEFAULT) -> void:
	copy(out, base)
	var cyc := phase / TAU
	var pf := cyc - floorf(cyc)
	var pb := pf + 0.5
	if pb >= 1.0:
		pb -= 1.0
	var travel := float(o.stride) * (48.3 / 42.0)
	var cpx := float(o.get("cycle_px", 0.0))
	if cpx > 0.0:
		travel = cpx * _RUN_FS
	var reach := travel * 0.5                                   # contact point ahead of the hip
	var lift := 5.0 + float(o.knee) * 0.27
	var bob: float = o.bob
	var hip := minf(41.5, sqrt(maxf(900.0, 2400.0 - reach * reach))) - float(o.get("sink", 1.5))    # hip height: the stride must be reachable
	var beat := cos(2.0 * TAU * (pf - 0.15))                     # +1 on the DOWN pose, -1 on the UP pose
	var hip_h := hip - bob * beat
	var hsw := 2.2 * cos(TAU * pf)
	out[HIPS] = base[HIPS] + hsw
	_run_leg(out, true, pf, travel, reach, lift, hip_h, hsw)
	_run_leg(out, false, pb, travel, reach, lift, hip_h, -hsw)
	var lean: float = o.lean
	var hunch := float(o.get("spine", 6.0))
	var late := cos(2.0 * TAU * (pf - 0.2))                      # the chest and the head follow the hips
	out[TORSO] = lean + late * 3.0
	out[SPINE] = base[SPINE] + hunch * (0.6 + 0.4 * late)
	out[HEAD] = -lean * 0.45 - hunch * 0.3 - cos(2.0 * TAU * (pf - 0.26)) * 2.6
	var sw := cos(TAU * (pf + 0.035))                           # +1 = front leg forward -> front arm back
	sw = signf(sw) * pow(absf(sw), 0.72)                        # quick through the middle (where they cross the body), slow at the ends
	var swl := cos(TAU * (pf - 0.03))                           # the forearms swing a beat behind the upper arms
	var swing: float = o.arm_swing
	var el: float = o.elbow
	out[ARM_F] = float(o.arm_f) - sw * swing
	out[ARM_B] = float(o.arm_b) + sw * swing
	out[ELBOW_F] = el * (1.0 - 0.42 * swl)                     # the arm opens on the back swing, folds in front
	out[ELBOW_B] = el * (1.0 + 0.42 * swl)
	out[TWIST] = base[TWIST] - float(o.get("twist", 3.0)) * sw * minf(1.0, swing / 30.0)
	out[SQUASH] = base[SQUASH] - float(o.get("sq", 0.03)) * cos(2.0 * TAU * (pf - 0.17))
	out[ROOT_Y] = base[ROOT_Y] + STAND_H - hip_h
	out[AIR] = 1.0


static func _run_leg(out: PackedFloat32Array, front: bool, ph: float, travel: float, reach: float, lift: float,
		hip_h: float, hip_x: float) -> void:
	var x: float
	var up := 0.0
	if ph < _RUN_FS:
		x = reach - travel * (ph / _RUN_FS)                     # planted: straight back at ground speed
	else:
		var u := (ph - _RUN_FS) / (1.0 - _RUN_FS)
		x = reach - travel + travel * _keyed(_SW_U, _SW_X, u)
		up = lift * maxf(_keyed(_SW_U, _SW_H, u), 0.0)
	leg_ik(out, front, x - hip_x, hip_h - up)


# --- forward kinematics --------------------------------------------------------------------------

## Solve joint positions for a pose. `s` scales the whole figure.
## `dt`: world time since this Joints was last solved. Leave it out and the rig works it out from
## the world clock (G.t / G.dt): that is what makes limb drag and smears automatic for every figure
## that is solved once per tick. Pass 0 to re-solve without advancing (the smear frame holds).
static func solve(ps: PackedFloat32Array, j: Joints, s: float = 1.0, dt: float = -1.0) -> void:
	var p := j.p
	var was_strike := j.force > 0
	# --- what happened since the last solve? ---
	var track := false
	var hold := false
	if dt < 0.0:
		var now: float = G.t
		if j.stamp >= 0.0 and now == j.stamp:
			hold = true
		elif j.stamp >= 0.0 and G.dt > 0.0 and absf(now - G.dt - j.stamp) < 0.0006:
			track = true
			dt = G.dt
		j.stamp = now
	elif dt == 0.0:
		hold = true
	else:
		track = j.stamp >= 0.0
		j.stamp = maxf(j.stamp, 0.0) + dt
	if not hold:
		var q := j.q
		for i in J_N:
			q[i] = p[i]
		j.qw_f = j.w_f
		j.qw_b = j.w_b

	var t_len := L_TORSO * s
	var hr := HEAD_R * s
	j.head_r = hr
	j.s = s

	# --- spine: an arc of length t_len whose direction turns by `spine` from hip to neck ---
	var ta := deg_to_rad(ps[TORSO])
	var sp := deg_to_rad(ps[SPINE])
	var a0 := ta - sp * 0.5
	var a1 := ta + sp * 0.5
	var neck: Vector2
	var sh: Vector2
	if absf(sp) < 0.02:
		var tdir := Vector2(sin(ta), -cos(ta))
		neck = tdir * t_len
		sh = tdir * (t_len - 4.0 * s)
	else:
		var rr := t_len / sp
		var ca := cos(a0)
		var sa := sin(a0)
		neck = Vector2(ca - cos(a1), sa - sin(a1)) * rr
		var am := a0 + sp * (1.0 - 4.0 / L_TORSO)
		sh = Vector2(ca - cos(am), sa - sin(am)) * rr
	var tan0 := Vector2(sin(a0), -cos(a0))
	var tan1 := Vector2(sin(a1), -cos(a1))
	p[J_HIP] = Vector2.ZERO
	p[J_NECK] = neck
	p[J_SH] = sh
	var ha := a1 + deg_to_rad(ps[HEAD])
	var hax := Vector2(sin(ha), -cos(ha))
	p[J_HEAD] = neck + hax * (hr + NECK * s)

	# --- shoulders and arms ---
	var tw := ps[TWIST] * s
	var across := Vector2(-tan1.y, tan1.x)                     # forward, square to the upper spine
	var sh_f := sh + across * tw
	var sh_b := sh - across * tw
	p[J_SH_F] = sh_f
	p[J_SH_B] = sh_b
	var l := L_UPPER * s * (1.0 + ps[STR_AF])
	var a := deg_to_rad(ps[ARM_F])
	p[J_EL_F] = sh_f + Vector2(sin(a), cos(a)) * l
	a += deg_to_rad(ps[ELBOW_F])
	p[J_HA_F] = p[J_EL_F] + Vector2(sin(a), cos(a)) * l
	j.w_f = a + deg_to_rad(ps[WEAPON_F])

	l = L_UPPER * s * (1.0 + ps[STR_AB])
	a = deg_to_rad(ps[ARM_B])
	p[J_EL_B] = sh_b + Vector2(sin(a), cos(a)) * l
	a += deg_to_rad(ps[ELBOW_B])
	p[J_HA_B] = p[J_EL_B] + Vector2(sin(a), cos(a)) * l
	j.w_b = a + deg_to_rad(ps[WEAPON_B])

	# --- hips and legs ---
	var hp := Vector2(ps[HIPS] * s, 0.0)
	p[J_HP_F] = hp
	p[J_HP_B] = -hp
	l = L_THIGH * s * (1.0 + ps[STR_LF])
	a = deg_to_rad(ps[LEG_F])
	p[J_KN_F] = hp + Vector2(sin(a), cos(a)) * l
	a -= deg_to_rad(ps[KNEE_F])
	p[J_FT_F] = p[J_KN_F] + Vector2(sin(a), cos(a)) * l

	l = L_THIGH * s * (1.0 + ps[STR_LB])
	a = deg_to_rad(ps[LEG_B])
	p[J_KN_B] = -hp + Vector2(sin(a), cos(a)) * l
	a -= deg_to_rad(ps[KNEE_B])
	p[J_FT_B] = p[J_KN_B] + Vector2(sin(a), cos(a)) * l

	# Whole-body rotation about the hip.
	if ps[ROT] != 0.0:
		var r := deg_to_rad(ps[ROT])
		var cr := cos(r)
		var sr := sin(r)
		for i in range(1, J_N):
			var v := p[i]
			p[i] = Vector2(v.x * cr - v.y * sr, v.x * sr + v.y * cr)
		tan0 = Vector2(tan0.x * cr - tan0.y * sr, tan0.x * sr + tan0.y * cr)
		tan1 = Vector2(tan1.x * cr - tan1.y * sr, tan1.x * sr + tan1.y * cr)
		hax = Vector2(hax.x * cr - hax.y * sr, hax.x * sr + hax.y * cr)
		j.w_f -= r
		j.w_b -= r
	j.tan0 = tan0
	j.tan1 = tan1
	j.head_ax = hax

	# Grounding: plant the lowest foot on y = 0 unless the pose is airborne.
	var lowest := maxf(p[J_FT_F].y, p[J_FT_B].y)
	var air := ps[AIR]
	var stand := STAND_H * s
	var rx := ps[ROOT_X] * s
	var shift := Vector2(rx, -(lowest + (stand - lowest) * air) + ps[ROOT_Y] * s)
	# Whole-figure squash and stretch about the feet (area kept).
	var sq := ps[SQUASH]
	if sq != 0.0:
		var sy := clampf(1.0 + sq, 0.5, 1.6)
		var sx := 1.0 / sy
		for i in J_N:
			var v2 := p[i] + shift
			p[i] = Vector2(rx + (v2.x - rx) * sx, v2.y * sy)
	else:
		for i in J_N:
			p[i] += shift
	j.head_st = clampf(1.0 + ps[HEAD_SQ] + sq * 0.6, 0.55, 1.7)

	# --- limb bow, drag and smears ---
	if not hold:
		# A strike key's tag covers the frames moving INTO it and the frame it is REACHED on (the
		# clip is already past the key then): that arrival frame is the one hitstop freezes.
		var now_tag := 1 if ps[SMEAR] >= 0.5 else (-1 if ps[SMEAR] <= -0.5 else 0)
		j.force = now_tag if now_tag != 0 else (1 if j.tag > 0 else 0)
		j.tag = now_tag
	var bow := j.bow
	var drag := j.drag
	var sm := j.sm
	var sw := j.sw
	if track:
		j.sdt = dt
		var inv := 1.0 / dt
		var q2 := j.q
		var keep := exp(-dt * 38.0)
		for k in 4:
			var ti: int = _TIP[k]
			var ri: int = _ROOT[k]
			var rel := p[ti] - p[ri]
			var ln := rel.length()
			var d := rel - (q2[ti] - q2[ri])
			var want := 0.0
			# A foot that stays on the floor is not swinging — the BODY moves over it: it neither
			# bows nor smears, however fast the hip travels.
			var stands := k >= 2 and p[ti].y > -4.0 * s and q2[ti].y > -4.0 * s
			if ln > 1.0 and not stands:
				# the middle of a limb leads, its tip drags: bow toward where the tip is going
				want = (d.x * rel.y - d.y * rel.x) / ln * inv * _DRAG_K
				want = clampf(want, -_DRAG_MAX * ln, _DRAG_MAX * ln)
			drag[k] = want + (drag[k] - want) * keep
			# speed of the tip RELATIVE to its root: the limb's own move, not the body carrying it
			var speed := 0.0 if stands else d.length() * inv / s
			sm[k] = speed
			# THE SMEAR. Only where the animator asks for it: on a strike key ("smear": 1), the limb
			# that key STRETCHES (strAF / strAB / strLF / strLB) swells toward its fist / foot while
			# it flies there and on the frame it arrives. One fat frame or two, then the line is
			# its plain weight again. Nothing else smears: no shapes on recoveries, blends, hits.
			# (Only while the limb is still going OUT: the recoil of a fast attack is as quick as
			# its strike and must not swell again. The small stretch leg IK gives a long stride
			# does not count.)
			var swell := 0.0
			var st := ps[STR_AF + k]
			if j.force > 0:
				var relq := q2[ti] - q2[ri]
				if not was_strike:
					j.st[k] = relq                  # the strike begins: this is where its smear will start
					j.sa[k] = 0.0
				if ln > 1.0 and relq.length_squared() > 1.0:
					j.sa[k] += relq.angle_to(rel)
				if speed > 260.0 and st >= j.qs[k] - 0.0005:
					swell = smoothstep(260.0, 620.0, speed) * smoothstep(_SWELL_ST, _SWELL_ST + 0.1, st)
			sw[k] = swell
			j.qs[k] = st
			if swell > 0.02:
				j.sk[k] = maxf(j.sk[k], swell)
				j.sf[k] = 0.0
				j.sth[k] = 1 if j.st[k].length_squared() < ln * ln * 0.25 else 0
			elif j.sk[k] > 0.0:
				# the limb has arrived: the tail catches up with the tip, and two frames later the
				# line is its plain weight again
				j.sf[k] += (1.0 - j.sf[k]) * (1.0 - exp(-dt * 42.0))
				if j.sf[k] > 0.7:
					j.sk[k] = 0.0
	elif not hold:
		j.sdt = 0.0
		for k in 4:
			sm[k] = 0.0
			sw[k] = 0.0
			j.sk[k] = 0.0
			drag[k] *= 0.5
	bow[0] = ps[BOW_AF] * (L_UPPER + L_FORE) * s + drag[0]
	bow[1] = ps[BOW_AB] * (L_UPPER + L_FORE) * s + drag[1]
	bow[2] = ps[BOW_LF] * STAND_H * s + drag[2]
	bow[3] = ps[BOW_LB] * STAND_H * s + drag[3]
	j.p = p


# --- drawing -------------------------------------------------------------------------------------

static func _vbuf(n: int) -> PackedVector2Array:
	var b := PackedVector2Array()
	b.resize(n)
	return b


static func _fbuf(n: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n)
	return b


static var _toe := _vbuf(4)              # where each foot points (2 front, 3 back), set by _tips ...
static var _sole := 0.0                 # ... and how far below the ankle's point its sole lies
static var _cp := _vbuf(_MAXP * 5)      # curve samples of the 5 body parts
static var _cn := _vbuf(_MAXP * 5)      # unit normals at those samples
static var _cnt := PackedInt32Array([0, 0, 0, 0, 0])
static var _hw := _fbuf(_MAXP + 2)      # half widths along a strip
static var _qp := _vbuf(4)
static var _quv := _vbuf(4)
static var _luv := _vbuf(4)             # a limb stroke's UVs ...
static var _lhw := -1.0                 # ... for this half width (see _ink) ...
static var _lpad := -1.0                # ... and this fringe
static var _qc := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])

# --- the drawn figure: the cartoon's proportions, px at scale 1 --------------------------------------
const HAND_A := 3.5        # the mitt: half length along the forearm ...
const HAND_B := 2.9        # ... and half width
const FOOT_L := 10.2       # the shoe: heel to toe ...
const FOOT_HEEL := 2.2     # ... its radius at the heel ...
const FOOT_TOE := 3.1      # ... and at the toe (the round cartoon toe is the bigger end)
const _TORSO_N := 6        # samples along the spine
const _HEAD_N := 16        # points of the head's outline ...
const _HEAD_FINE := 48     # ... and where he is drawn large (`fine`)
const _JAW := 1.15         # where the jaw points, radians from "forward" toward "down"
## Half width of the torso along the spine, hip -> neck: fullest at the chest.
static var _TP := PackedFloat32Array([2.7, 2.6, 3.0, 3.7, 3.6, 2.1])
static var _TP_FINE := PackedFloat32Array([2.7, 2.6, 2.6, 2.76, 3.0, 3.36, 3.7, 3.82, 3.6, 2.96, 2.1])
static var _HEAD_U: PackedVector2Array = _head_outline(_HEAD_N)
static var _HEAD_UF: PackedVector2Array = _head_outline(_HEAD_FINE)
static var _hb := _vbuf(_HEAD_FINE)
## True while a figure is drawn at more than about twice its size (UiKit.figure sets it): the same curves with more
## points on them, so that none of them shows its corners. The fight never pays for it.
static var fine := false
const _PAD_FINE := 0.4    # its quads carry a thinner fringe: at that size the wide one shows as kinks in the edge
static var _tc := _vbuf(4)
static var _tx := _vbuf(4)


## The four corners' colour: written only when it changes (a figure is one colour, halo aside).
static var _qcc := Color(-1.0, -1.0, -1.0, -1.0)
static func _col(c: Color) -> void:
	if c == _qcc:
		return
	_qcc = c
	_qc[0] = c
	_qc[1] = c
	_qc[2] = c
	_qc[3] = c


## Where along a limb's curve its samples sit, per segment count (row = count, _MAXP per row):
## a little denser around the joint in the middle, where the curve turns.
static var _ts: PackedFloat32Array = _sample_table()

static func _sample_table() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_MAXP * _MAXP)
	for n in range(1, _MAXP):
		for i in n + 1:
			var x := 2.0 * float(i) / float(n) - 1.0
			out[n * _MAXP + i] = 0.5 + 0.5 * signf(x) * pow(absf(x), 1.3)
	return out


## Sample a limb (root a, joint b, tip c) as ONE smooth curve into part slot `part`: a rounded
## elbow / knee instead of a hinge, plus `bow` px of sideways bulge.
static func _curve(part: int, a: Vector2, b: Vector2, c: Vector2, bow: float) -> void:
	var off := part * _MAXP
	var ab := b - a
	var bc := c - b
	var ac := c - a
	var ln := ac.length()
	var bend := absf(atan2(ab.x * bc.y - ab.y * bc.x, ab.dot(bc)))
	var total := bend + absf(bow) / maxf(ln, 1.0) * 5.0
	if total < 0.03 or ln < 0.5:
		var d := ab if ab.length_squared() > 0.01 else Vector2(0.0, 1.0)
		var nn := Vector2(-d.y, d.x).normalized()
		_cp[off] = a
		_cp[off + 1] = b
		_cp[off + 2] = c
		_cn[off] = nn
		_cn[off + 1] = nn
		_cn[off + 2] = nn
		_cnt[part] = 3
		return
	var p1 := a + ab * _ROUND
	var p2 := c - bc * _ROUND
	if bow != 0.0:
		var side := Vector2(ac.y, -ac.x) * (bow * 1.3333 / ln)
		p1 += side
		p2 += side
	var c1 := (p1 - a) * 3.0
	var c2 := (a - p1 * 2.0 + p2) * 3.0
	var c3 := ac + (p1 - p2) * 3.0
	var nseg := clampi(2 + int(total / (0.07 if fine else 0.24)), 2, _MAXP - 2)
	var row := nseg * _MAXP
	for i in nseg + 1:
		var t := _ts[row + i]
		_cp[off + i] = ((c3 * t + c2) * t + c1) * t + a
		var tg := (c3 * (3.0 * t) + c2 * 2.0) * t + c1
		if tg.length_squared() < 0.0001:
			tg = ac
		_cn[off + i] = Vector2(-tg.y, tg.x).normalized()
	_cnt[part] = nseg + 1


## The torso: a curve from the hip to the neck that leaves and arrives along the spine tangents.
## Always _TORSO_N samples (or all there is room for, see `fine`): the torso is a small FORM whose width changes along it (_TP).
static func _spine(part: int, j: Joints) -> void:
	var off := part * _MAXP
	var a := j.p[J_HIP]
	var c := j.p[J_NECK]
	var ac := c - a
	var ln := ac.length()
	var cnt := _MAXP if fine else _TORSO_N
	_cnt[part] = cnt
	if ln < 0.5:
		for i in cnt:
			_cp[off + i] = a
			_cn[off + i] = Vector2(1.0, 0.0)
		return
	var p1 := a + j.tan0 * (ln * 0.34)
	var p2 := c - j.tan1 * (ln * 0.34)
	var c1 := (p1 - a) * 3.0
	var c2 := (a - p1 * 2.0 + p2) * 3.0
	var c3 := ac + (p1 - p2) * 3.0
	var inv := 1.0 / float(cnt - 1)
	for i in cnt:
		var t := float(i) * inv
		_cp[off + i] = ((c3 * t + c2) * t + c1) * t + a
		var tg := (c3 * (3.0 * t) + c2 * 2.0) * t + c1
		if tg.length_squared() < 0.0001:
			tg = ac
		_cn[off + i] = Vector2(-tg.y, tg.x).normalized()


## Quad strip along sampled points with the half widths in _hw (antialiased on both sides).
static func _strip(ci: CanvasItem, pts: PackedVector2Array, nrm: PackedVector2Array, off: int, n: int) -> void:
	var hws := _hw               # by local name: a local is read far faster than a static
	var qp := _qp
	var qc := _qc
	var qu := _quv
	var pad := _PAD_FINE if fine else _PAD
	for i in n - 1:
		var ha := maxf(hws[i], 0.36)
		var hb := maxf(hws[i + 1], 0.36)
		var a := pts[off + i]
		var b := pts[off + i + 1]
		var na := nrm[off + i] * (ha + pad)
		var nb := nrm[off + i + 1] * (hb + pad)
		var ka := (ha + pad) / ha
		var kb := (hb + pad) / hb
		qp[0] = a - na
		qp[1] = b - nb
		qp[2] = b + nb
		qp[3] = a + na
		qu[0] = Vector2(_UVO, _UVO - ka)
		qu[1] = Vector2(_UVO, _UVO - kb)
		qu[2] = Vector2(_UVO, _UVO + kb)
		qu[3] = Vector2(_UVO, _UVO + ka)
		ci.draw_primitive(qp, qc, qu)


const _SWELL_ST := 0.16     # a limb smears only when its strike key stretches it more than this (leg_ik stretches up to 0.14)
const _SMEAR_HEAD := 0.9    # the foot at the head of a swing's smear is drawn this much bigger than the shoe (x strength)
const _SMEAR_FIST := 1.45   # ... and the fist of a thrown punch than the mitt: a cartoon fist, big enough to read at game size
const _SMEAR_SPAN := 1.25   # radians of arc a swing's crescent trails its tip by at most
const _SMEAR_IN := 0.5      # the crescent reaches this far in from the tip toward the root (fraction of the limb)
const _SMEAR_N := 13        # samples along a crescent
const _PART_OF := [4, 0, 3, 1]      # limb k (arm F, arm B, leg F, leg B) -> its body part slot in Rig.draw

static var _uvr := PackedVector2Array([Vector2(_UVO, _UVO - 1.0), Vector2(_UVO, _UVO - 1.0), Vector2(_UVO, _UVO + 1.0), Vector2(_UVO, _UVO + 1.0)])


## THE SMEAR of limb k (0 arm F, 1 arm B, 2 leg F, 3 leg B): ONE solid ink shape, part of the
## figure, never a mark beside it.
##   a limb that is THROWN (a punch: it starts folded at its root, the tip leaves along the limb)
##       -> a GLOVE: the arm keeps the line's weight and only its last third flares into a big
##          round fist (a cone from the shoulder read as a bat, most of all frozen in a hitstop);
##   a limb that SWINGS (a kick, a hook: it starts far out and its tip circles the root)
##       -> a CRESCENT behind the limb along the arc it flew: a point at the tail, and where it
##          meets the limb its leading edge IS the outer half of the limb, the foot big at its head.
## It is whole on the frame the strike ARRIVES (the frame hitstop freezes); on the next frame it
## is half as long and half as thick, then the line is its plain weight again.
static func _smear(ci: CanvasItem, j: Joints, k: int, hw: float, col: Color) -> void:
	var amt := j.sk[k]
	var fade := 1.0 - j.sf[k]
	var root := j.p[_ROOT[k]]
	var t1 := j.p[_TIP[k]] - root
	var t0 := j.st[k]
	var r1 := t1.length()
	var r0 := t0.length()
	var da := j.sa[k]
	var tip_r := maxf((HAND_B if k < 2 else FOOT_TOE) * j.s, hw)      # the limb ends in a hand / a shoe: the smear grows out of THAT
	var head := tip_r * (1.0 + _SMEAR_HEAD * amt * fade)
	var off: int = _PART_OF[k] * _MAXP
	var n: int = _cnt[_PART_OF[k]]
	_col(col)
	if r1 < 4.0 or j.sth[k] == 1:
		# THROWN: widen the limb's own curve by how far along it each sample really is
		head = tip_r * (1.0 + _SMEAR_FIST * amt * fade)
		var total := 0.0
		for i in range(1, n):
			total += _cp[off + i].distance_to(_cp[off + i - 1])
		if total < 1.0:
			return
		var along := 0.0
		_hw[0] = hw
		for i in range(1, n):
			along += _cp[off + i].distance_to(_cp[off + i - 1])
			var s := along / total
			_hw[i] = lerpf(hw, head, smoothstep(0.58, 0.96, s))
		_strip(ci, _cp, _cn, off, n)
		Ink.disc(ci, _cp[off + n - 1], head, col)
		return
	# SWUNG: the outer half of the limb (its middle -> its tip), turned back along the arc
	var span := minf(absf(da), _SMEAR_SPAN) * fade
	if span * r1 < 8.0 * j.s:
		return
	var sgn := signf(da)
	var mid := (_cp[off + (n - 1) / 2] + _cp[off + n / 2]) * 0.5 - root
	var f_lo := 1.0 - span / absf(da)             # where along the whole path the drawn part starts
	var m := _SMEAR_N - 1
	var inv := 1.0 / float(m)
	var deep := _SMEAR_IN * (0.4 + 0.6 * fade)
	var over := 1.0 + hw / r1                     # the outer edge runs along the outside of the foot
	var po := Vector2.ZERO
	var pi := Vector2.ZERO
	for i in m + 1:
		var g := float(i) * inv                   # 0 = the point of the tail, 1 = on the limb
		var ang := -sgn * span * (1.0 - g)
		var sc := lerpf(r0, r1, lerpf(f_lo, 1.0, g)) / r1     # the limb was that much shorter back there
		var cs := cos(ang) * sc
		var sn := sin(ang) * sc
		var q := mid.lerp(t1, 1.0 - 2.0 * deep * g * sqrt(g))
		var e := t1 * lerpf(1.0, over, g)
		var o := root + Vector2(e.x * cs - e.y * sn, e.x * sn + e.y * cs)
		var inn := root + Vector2(q.x * cs - q.y * sn, q.x * sn + q.y * cs)
		if i > 0:
			_qp[0] = po
			_qp[1] = o
			_qp[2] = inn
			_qp[3] = pi
			ci.draw_primitive(_qp, _qc, _uvr)
		po = o
		pi = inn
	Ink.disc(ci, root + t1, head, col)


## Ink one limb along its curve, with a round filler where the curve turns hard.
## It has no end caps: its root lies inside the torso form and its tip inside
## the mitt / the shoe, both at least as wide as the pen. `coarse` takes every second sample — for
## the halo, which is wider than the ink by more than the chord error.
static func _ink(ci: CanvasItem, part: int, hw: float, col: Color, coarse: bool = false) -> void:
	var off := part * _MAXP
	var n: int = _cnt[part]
	if col != _qcc:
		_col(col)
	var pad := _PAD_FINE if fine else _PAD
	if hw != _lhw or pad != _lpad:
		# the four limbs of a figure share one pen: its UVs are written once, not per limb
		_lhw = hw
		_lpad = pad
		var k := (hw + pad) / hw
		_luv[0] = Vector2(_UVO, _UVO - k)
		_luv[1] = Vector2(_UVO, _UVO - k)
		_luv[2] = Vector2(_UVO, _UVO + k)
		_luv[3] = Vector2(_UVO, _UVO + k)
	var h := hw + pad
	var cp := _cp                # by local name: a local is read far faster than a static
	var cn := _cn
	var qp := _qp
	var qc := _qc
	var qu := _luv
	var a := cp[off]
	var na := cn[off] * h
	var i := 1
	var last := n - 1
	var step := 2 if coarse and n > 3 and not fine else 1
	if step == 2:
		i = 2 if last % 2 == 0 else 1
	i += off
	last += off
	while i <= last:
		var b := cp[i]
		var nb := cn[i] * h
		qp[0] = a - na
		qp[1] = b - nb
		qp[2] = b + nb
		qp[3] = a + na
		ci.draw_primitive(qp, qc, qu)
		a = b
		na = nb
		i += step
	if coarse:
		return
	for q in range(1, n - 1):
		if _cn[off + q - 1].dot(_cn[off + q + 1]) < 0.72:
			Ink.disc(ci, _cp[off + q], hw, col)


static func _ellipse(ci: CanvasItem, c: Vector2, ax: Vector2, r_along: float, r_across: float, col: Color) -> void:
	if r_along < 0.36 or r_across < 0.36:
		return
	var u := ax * (r_along + _PAD)
	var v := Vector2(-ax.y, ax.x) * (r_across + _PAD)
	var ku := (r_along + _PAD) / r_along
	var kv := (r_across + _PAD) / r_across
	_qp[0] = c - v + u
	_qp[1] = c + v + u
	_qp[2] = c + v - u
	_qp[3] = c - v - u
	_quv[0] = Vector2(_UVO - kv, _UVO - ku)
	_quv[1] = Vector2(_UVO + kv, _UVO - ku)
	_quv[2] = Vector2(_UVO + kv, _UVO + ku)
	_quv[3] = Vector2(_UVO - kv, _UVO + ku)
	_col(col)
	ci.draw_primitive(_qp, _qc, _quv)


static func _head_shape(ci: CanvasItem, j: Joints, r: float, col: Color) -> void:
	if absf(j.head_st - 1.0) < 0.015:
		Ink.disc(ci, j.p[J_HEAD], r, col)
	else:
		var st := j.head_st
		_ellipse(ci, j.p[J_HEAD], j.head_ax, r * st, r / sqrt(st), col)


## THE HEAD AS IT IS DRAWN: not a compass circle but a closed curve a hand would draw — a little
## taller than wide, the skull full at the back, a soft jaw low in front. Unit coords: x = the way
## the figure faces, y = down; about 1 from the centre.
static func _head_outline(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		var a := TAU * float(i) / float(n)
		var r := 1.0 + 0.05 * cos(2.0 * (a - _JAW)) + 0.032 * cos(3.0 * (a - _JAW))
		out[i] = Vector2(cos(a) * r, sin(a) * r)
	return out


## The head's outline for this frame into _hb (it tilts with the neck and takes the head's squash); returns how many
## points it has.
static func _head_pts(j: Joints, r: float) -> int:
	var c := j.p[J_HEAD]
	var ax := j.head_ax
	var st := j.head_st
	var dn := ax * (-r * st)
	var fw := Vector2(-ax.y, ax.x) * (r / sqrt(st))
	var pts := _HEAD_UF if fine else _HEAD_U
	var n := pts.size()
	for i in n:
		var u := pts[i]
		_hb[i] = c + fw * u.x + dn * u.y
	return n


## Where the hands and the feet are drawn this frame (after the limb curves were sampled).
##   hand k (0 front, 1 back): _tc = its centre, _tx = the unit direction of the forearm
##   foot k (2 front, 3 back): _tc = the heel, _tx = the toe (two round ends of a small shoe)
## A foot near the floor under an upright shin lies flat; in the air it turns with the shin.
static func _tips(j: Joints, s: float, hw: float) -> void:
	_sole = hw
	for k in 4:
		var part: int = _PART_OF[k]
		var off := part * _MAXP + _cnt[part] - 1
		var nrm := _cn[off]
		var tg := Vector2(nrm.y, -nrm.x)                 # the way the limb arrives at its tip
		var tip := _cp[off]
		if k < 2:
			_tc[k] = tip + tg * (HAND_A * 0.42 * s)
			_tx[k] = tg
			continue
		var toe := Vector2(tg.y, -tg.x)
		var flat := (1.0 - smoothstep(1.0, 7.0, -tip.y / s)) * smoothstep(0.3, 0.8, tg.y)
		if flat > 0.0:
			toe = toe.lerp(Vector2(1.0, 0.0), flat)
			var tl := toe.length()
			toe = toe / tl if tl > 0.05 else Vector2(1.0, 0.0)
		var up := Vector2(toe.y, -toe.x)
		_toe[k] = toe
		var heel := tip - toe * (0.6 * s)
		_tc[k] = heel + up * (FOOT_HEEL * s - hw)        # the sole sits where the line's round end did
		_tx[k] = heel + toe * ((FOOT_L - FOOT_HEEL - FOOT_TOE) * s) + up * (FOOT_TOE * s - hw)


## A foot in the dress's shoe: on the same sole, under the same ankle as the drawn-on foot.
static func _shoe(ci: CanvasItem, k: int, j: Joints, dress: Dress) -> void:
	var fw := _toe[k]
	var up := Vector2(fw.y, -fw.x)
	dress.shoe(ci, j.p[_TIP[k]] - up * _sole, fw * j.s, up * j.s, k == 2)


## How far the shin leans toward the toe for each px it rises, as it arrives at that foot (0 = square to the sole).
## Only while the figure is being drawn: a boot asks, so its shaft goes up along the leg (SkinShoes).
static func shin_lean(front: bool) -> float:
	var part: int = _PART_OF[2 if front else 3]
	var nrm := _cn[part * _MAXP + _cnt[part] - 1]
	var leg := Vector2(-nrm.y, nrm.x)                # from the foot up the leg
	var fw := _toe[2 if front else 3]
	return leg.dot(fw) / maxf(leg.dot(Vector2(fw.y, -fw.x)), 0.5)


## One hand or foot (see _tips); `g` grows it (the halo, a fat silhouette pen).
static func _tip(ci: CanvasItem, k: int, s: float, g: float, col: Color) -> void:
	if k < 2:
		_ellipse(ci, _tc[k], _tx[k], HAND_A * s + g, HAND_B * s + g, col)
	else:
		Ink.taper(ci, _tc[k], _tx[k], (FOOT_HEEL * s + g) * 2.0, (FOOT_TOE * s + g) * 2.0, col)


## The torso: a small filled form along the spine, fullest at the chest (_TP), round at both ends.
## The shoulder line and the hip line widen it when the chest or the hips turn (twist / hips).
static func _torso(ci: CanvasItem, j: Joints, s: float, g: float, col: Color, bars: bool = true) -> void:
	var off := 2 * _MAXP
	var n: int = _cnt[2]
	var prof := _TP_FINE if n == _MAXP else _TP
	for i in n:
		_hw[i] = maxf(prof[i] * s + g, 0.4)
	_col(col)
	_strip(ci, _cp, _cn, off, n)
	Ink.disc(ci, _cp[off], _hw[0], col)
	Ink.disc(ci, _cp[off + n - 1], _hw[n - 1], col)
	if not bars:
		return
	var p := j.p
	if p[J_SH_F].distance_squared_to(p[J_SH_B]) > 0.6:
		Ink.stroke(ci, p[J_SH_B], p[J_SH_F], _hw[n - 2 if n == _TORSO_N else n - 3] * 1.5, col)
	if p[J_HP_F].distance_squared_to(p[J_HP_B]) > 0.6:
		Ink.stroke(ci, p[J_HP_B], p[J_HP_F], _hw[0] * 1.6, col)


## Draw the figure with the current draw transform.
##   col      line colour (one colour for the whole figure)
##   outline  the HALO: the whole figure is cut free of whatever is BEHIND it (an enemy, a floor
##            line, an effect) by `ow` px of this colour — pass the ground colour; a transparent
##            colour skips it. It never cuts into the figure itself: limbs that cross simply cross,
##            as in a line drawing.
##   hollow   what the head is filled with (HEAD_RING; or HEAD_AUTO: any alpha = an outlined head)
##   lw       the pen (default Rig.LW at the figure's scale). A fatter pen grows hands, feet and
##            torso with it (silhouettes, rims).
##   head     HEAD_AUTO (solid, or outlined when `hollow` has alpha) | HEAD_FILL (solid) |
##            HEAD_RING (the hero: outlined, filled with `hollow` or Pal.LIGHT) | HEAD_NONE
##   dress    the hero's skins (see Dress): its colours take the place of `col`, its shoes that of the feet
## WHAT IS DRAWN. Limbs: one flowing stroke each, shoulder to hand and hip to foot, ending in a
## small mitt / a small round-toed shoe. Torso: a small filled form along the spine. Head: a
## closed hand-drawn curve (never a compass circle).
## Order: the halo of all parts, the smears, then the ink back to front (back arm, back leg,
## torso, front leg, front arm, head).
static func draw(ci: CanvasItem, j: Joints, col: Color, outline: Color = Pal.LIGHT, ow: float = 2.5,
		hollow: Color = Color(0, 0, 0, 0), lw: float = -1.0, head: int = HEAD_AUTO, dress: Dress = null) -> void:
	var c0 := col                         # a colour for each part, in the order they are inked
	var c1 := col
	var c2 := col
	var c3 := col
	var c4 := col
	var shod := false
	if dress != null:
		c0 = dress.cols[0]
		c1 = dress.cols[1]
		c2 = dress.cols[2]
		c3 = dress.cols[3]
		c4 = dress.cols[4]
		col = dress.cols[5]
		shod = dress.shod
	var p := j.p
	var s := j.s
	var ftb := p[J_FT_B]
	var ftf := p[J_FT_F]
	if shod and dress.lift > 0.0:
		ftb = ftb.move_toward(p[J_KN_B], dress.lift * s)
		ftf = ftf.move_toward(p[J_KN_F], dress.lift * s)
	if lw <= 0.0:
		lw = LW * s
	var hw := lw * 0.5
	var g := hw - LW * s * 0.5
	var edge := outline.a > 0.0 and ow > 0.0
	_curve(0, p[J_SH_B], p[J_EL_B], p[J_HA_B], j.bow[1])
	_curve(1, p[J_HP_B], p[J_KN_B], ftb, j.bow[3])
	_spine(2, j)
	_curve(3, p[J_HP_F], p[J_KN_F], ftf, j.bow[2])
	_curve(4, p[J_SH_F], p[J_EL_F], p[J_HA_F], j.bow[0])
	_tips(j, s, LW * s * 0.5)
	var hr := j.head_r
	if edge:
		var he := hw + ow
		var ge := g + ow
		_ink(ci, 0, he, outline, true)
		_ink(ci, 1, he, outline, true)
		_torso(ci, j, s, ge, outline, outline == Pal.DARK)      # (an ink outline has to close round the shoulders and hips too)
		_ink(ci, 3, he, outline, true)
		_ink(ci, 4, he, outline, true)
		_tip(ci, 0, s, ge, outline)
		_tip(ci, 1, s, ge, outline)
		if not shod:                      # a shoe brings its own edge
			_tip(ci, 2, s, ge, outline)
			_tip(ci, 3, s, ge, outline)
		if head != HEAD_NONE:
			_ellipse(ci, p[J_HEAD] - j.head_ax * (hr * 0.03), j.head_ax, (hr * 1.09 + ow) * j.head_st, (hr * 1.04 + ow) / sqrt(j.head_st), outline)
	if j.smears and j.sdt > 0.0:
		for k in 4:
			if j.sk[k] > 0.0:
				var sc := col
				if dress != null:
					sc = dress.smear if dress.smear.a > 0.0 else dress.cols[_PART_OF[k]]
				_smear(ci, j, k, hw, sc)
	var marked := dress != null and dress.marked
	_ink(ci, 0, hw, c0)
	_tip(ci, 1, s, g, c0)
	if marked:
		dress.mark(ci, 0, j)
	_ink(ci, 1, hw, c1)
	if marked:
		dress.mark(ci, 1, j)
	if shod:
		_shoe(ci, 3, j, dress)
	else:
		_tip(ci, 3, s, g, c1)
	_torso(ci, j, s, g, c2)
	if marked:
		dress.mark(ci, 2, j)
	if c3 != c2:                         # in a colour of its own its square end at the hip would show: a round one
		Ink.disc(ci, _cp[3 * _MAXP], hw, c3)
	_ink(ci, 3, hw, c3)
	if marked:
		dress.mark(ci, 3, j)
	if shod:
		_shoe(ci, 2, j, dress)
	else:
		_tip(ci, 2, s, g, c3)
	if c4 != c2:
		Ink.disc(ci, _cp[4 * _MAXP], hw, c4)
	_ink(ci, 4, hw, c4)
	_tip(ci, 0, s, g, c4)
	if marked:
		dress.mark(ci, 4, j)
	if head == HEAD_NONE:
		return
	Ink.seg(ci, p[J_NECK], p[J_HEAD], lw, col)               # the neck stays joined when the head tilts
	if dress != null and dress.skull > 0.0:
		lw = dress.skull * s
		hw = lw * 0.5
	if head == HEAD_RING or (head == HEAD_AUTO and hollow.a > 0.0):
		var rr := maxf(hr - hw, 1.0)
		var hn := _head_pts(j, rr)
		# the fill is one oval under the contour (the line is wider than the contour's bumps)
		_ellipse(ci, p[J_HEAD], j.head_ax, rr * j.head_st, rr / sqrt(j.head_st), hollow if hollow.a > 0.0 else Pal.LIGHT)
		Ink.loop(ci, _hb, lw, col, hn)
	else:
		# a solid head (silhouettes, afterimages): one shape, so a translucent one has no darker rim
		_ellipse(ci, p[J_HEAD] - j.head_ax * (hr * 0.03), j.head_ax, (hr * 1.06 + g) * j.head_st, (hr * 0.99 + g) / sqrt(j.head_st), col)


## Draw only the silhouette (afterimages / shadows of the pose): no edge, single colour.
## `head`: HEAD_RING draws the hero's open head (the outline, nothing inside), anything else a solid head.
static func draw_flat(ci: CanvasItem, j: Joints, col: Color, lw: float = -1.0, head: int = HEAD_AUTO) -> void:
	if head == HEAD_RING:
		draw(ci, j, col, Color(0, 0, 0, 0), 0.0, Color(0, 0, 0, 0), lw, HEAD_NONE)
		var w := lw if lw > 0.0 else LW * j.s
		Ink.seg(ci, j.p[J_NECK], j.p[J_HEAD] - j.head_ax * (j.head_r * 0.9), w, col)
		var hn := _head_pts(j, maxf(j.head_r - w * 0.5, 1.0))
		Ink.loop(ci, _hb, w, col, hn)
	else:
		draw(ci, j, col, Color(0, 0, 0, 0), 0.0, Color(0, 0, 0, 0), lw, head)


## A straight held item (blade, staff, barrel) from a hand along the weapon angle. When the tip
## moved fast this tick the blade's sweep is drawn too (a crescent from where it was to where it
## is), so every swing gets its smear frames without the job doing anything.
static func draw_blade(ci: CanvasItem, j: Joints, length: float, width: float, col: Color,
		front: bool = true, back_len: float = 0.0, tip_w: float = -1.0) -> void:
	var h := j.hand(front)
	var d := j.weapon_dir(front)
	if j.smears and j.sdt > 0.0 and j.force >= 0:
		_sweep(ci, j, length, col, front)
	if tip_w < 0.0:
		Ink.stroke(ci, h - d * back_len, h + d * length, width, col)
	else:
		Ink.taper(ci, h - d * back_len, h + d * length, width, tip_w, col)


static func _sweep(ci: CanvasItem, j: Joints, length: float, col: Color, front: bool) -> void:
	var h1 := j.p[J_HA_F] if front else j.p[J_HA_B]
	var h0 := j.q[J_HA_F] if front else j.q[J_HA_B]
	var a1 := j.w_f if front else j.w_b
	var a0 := j.qw_f if front else j.qw_b
	var da := wrapf(a1 - a0, -PI, PI)
	var tip0 := h0 + Vector2(sin(a0), cos(a0)) * length
	var tip1 := h1 + Vector2(sin(a1), cos(a1)) * length
	var speed := tip0.distance_to(tip1) / j.sdt / j.s
	var w := smoothstep(BLADE_V0, BLADE_V1, speed)
	if j.force > 0 and speed > 300.0:
		w = 1.0
	if w < 0.04:
		return
	var m := 6
	var u0 := 1.0 - w
	var po := Vector2.ZERO
	var pi := Vector2.ZERO
	_col(col)
	_quv[0] = Vector2(_UVO, _UVO - 1.0)
	_quv[1] = Vector2(_UVO, _UVO - 1.0)
	_quv[2] = Vector2(_UVO, _UVO + 1.0)
	_quv[3] = Vector2(_UVO, _UVO + 1.0)
	for i in m + 1:
		var f := float(i) / float(m)
		var u := lerpf(u0, 1.0, f)
		var ang := a0 + da * u
		var dir := Vector2(sin(ang), cos(ang))
		var hh := h0.lerp(h1, u)
		var outer := hh + dir * length
		var inner := hh + dir * (length * lerpf(0.9, 0.2, f * f))     # a sliver at the tail, most of the blade at the head
		if i > 0:
			_qp[0] = po
			_qp[1] = outer
			_qp[2] = inner
			_qp[3] = pi
			ci.draw_primitive(_qp, _qc, _quv)
		po = outer
		pi = inner


# --- simple cloth chain (headband tails, coat tails, scarves) ---------------------------------------

## A short verlet chain that trails behind an anchor. Positions are in WORLD space.
class Chain:
	var n: int
	var seg: float
	var pts := PackedVector2Array()
	var old := PackedVector2Array()
	var ready := false

	func _init(count: int = 5, seg_len: float = 7.0) -> void:
		n = count
		seg = seg_len
		pts.resize(n)
		old.resize(n)

	func reset(at: Vector2) -> void:
		for i in n:
			pts[i] = at + Vector2(0.0, i * seg * 0.5)
			old[i] = pts[i]
		ready = true

	## Step the chain. `anchor` is where it is pinned; `wind` pushes it sideways (px/s^2).
	func update(anchor: Vector2, dt: float, wind: Vector2 = Vector2.ZERO, gravity: float = 260.0) -> void:
		if not ready or anchor.distance_squared_to(pts[0]) > 40000.0:
			reset(anchor)
		if dt <= 0.0:
			pts[0] = anchor
			return
		var d2 := dt * dt
		pts[0] = anchor
		for i in range(1, n):
			var v := (pts[i] - old[i]) * 0.9
			old[i] = pts[i]
			pts[i] += v + (wind + Vector2(0.0, gravity)) * d2
		for _k in 2:
			for i in range(1, n):
				var d := pts[i] - pts[i - 1]
				var l := maxf(d.length(), 0.0001)
				pts[i] -= d * ((l - seg) / l)

	## Stroke the chain as a tapered ribbon. `origin` is subtracted so it can be drawn from a
	## node whose draw transform is at `origin` (pass the actor's global position).
	func draw(ci: CanvasItem, origin: Vector2, col: Color, width: float = 4.0, tip: float = 1.0) -> void:
		if not ready:
			return
		for i in range(1, n):
			var w0 := lerpf(width, tip, float(i - 1) / float(n - 1))
			var w1 := lerpf(width, tip, float(i) / float(n - 1))
			Ink.taper(ci, pts[i - 1] - origin, pts[i] - origin, w0, w1, col)
