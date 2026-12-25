class_name Rig
## Procedural stick-figure rig: forward kinematics from a pose (joint angles in DEGREES),
## keyframe clips, procedural idle / run cycles and the drawing routine.
##
## The figure is always solved FACING RIGHT in a local space whose origin is the ground point
## under the hip (x forward, y down, so the head has a negative y). Callers mirror it with
## draw_set_transform(offset, 0, Vector2(facing, 1)).
##
## A pose is a PackedFloat32Array of N values indexed by the constants below.
##   TORSO        0 = upright, + = leans forward
##   HEAD         tilt relative to the torso
##   ARM_F/ARM_B  upper arm at the shoulder: 0 = hanging down, +90 = forward, 180 = up, - = backward
##   ELBOW_F/B    forearm relative to the upper arm: 0 = straight, + = flexes forward / up
##   LEG_F/LEG_B  thigh: 0 = straight down, + = forward
##   KNEE_F/B     shin relative to the thigh: 0 = straight, + = bends backward
##   ROOT_X/Y     hip offset in px AFTER grounding (ROOT_Y < 0 lifts the body)
##   ROT          whole-body rotation about the hip (+ = forward roll)
##   WEAPON_F/B   held-item angle relative to the forearm (0 = continues the forearm)
##   AIR          0 = feet planted (lowest foot snaps to the ground), 1 = airborne
## F = front arm/leg (drawn on top, the weapon arm), B = back arm/leg.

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
const N := 16

const KEY := {
	"torso": TORSO, "head": HEAD, "armF": ARM_F, "elbowF": ELBOW_F, "armB": ARM_B, "elbowB": ELBOW_B,
	"legF": LEG_F, "kneeF": KNEE_F, "legB": LEG_B, "kneeB": KNEE_B, "rootX": ROOT_X, "rootY": ROOT_Y,
	"rot": ROT, "weaponF": WEAPON_F, "weaponB": WEAPON_B, "air": AIR,
}

# Bone lengths (px at scale 1).
const L_TORSO := 34.0
const L_UPPER := 17.0
const L_FORE := 17.0
const L_THIGH := 22.0
const L_SHIN := 22.0
const HEAD_R := 11.0
const NECK := 3.0
const LW := 6.0
const STAND_H := L_THIGH + L_SHIN
const BODY_H := STAND_H + L_TORSO + NECK + HEAD_R * 2.0     # ~103 px to the top of the head

# Joint indices in Joints.p
const J_HIP := 0
const J_NECK := 1
const J_HEAD := 2
const J_SH := 3
const J_EL_F := 4
const J_HA_F := 5
const J_EL_B := 6
const J_HA_B := 7
const J_KN_F := 8
const J_FT_F := 9
const J_KN_B := 10
const J_FT_B := 11
const J_N := 12


## Solved joint positions (local space, facing right).
class Joints:
	var p := PackedVector2Array()
	var w_f := 0.0          # weapon direction in RADIANS (0 = down, + = forward), front hand
	var w_b := 0.0
	var head_r := HEAD_R
	var s := 1.0

	func _init() -> void:
		p.resize(J_N)

	func copy_from(o: Joints) -> void:
		for i in J_N:
			p[i] = o.p[i]
		w_f = o.w_f
		w_b = o.w_b
		head_r = o.head_r
		s = o.s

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
	if base.size() == N:
		for i in N:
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


# --- clips -------------------------------------------------------------------------------------

## Build a keyframe clip.
##   base: the stance pose missing keys fall back to
##   keys: [{ "t": 0..1, "p": {partial pose}, "e": "out_expo" (easing INTO this key), "prev": true }]
##         "prev": true makes missing keys continue from the previous key instead of the base.
## Returns an Array of { t: float, pose: PackedFloat32Array, e: int } sorted by t.
static func clip(base: PackedFloat32Array, keys: Array) -> Array:
	var out: Array = []
	var prev := base
	for k: Dictionary in keys:
		var b: PackedFloat32Array = prev if k.get("prev", false) else base
		var p := pose(k.get("p", {}), b)
		out.append({"t": float(k.get("t", 0.0)), "pose": p, "e": int(Mx.EASE_NAMES.get(k.get("e", "linear"), Mx.E.LINEAR))})
		prev = p
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.t < y.t)
	return out


## Sample a clip at t (0..1) into `out`.
static func sample(c: Array, t: float, out: PackedFloat32Array) -> void:
	var n := c.size()
	if n == 0:
		return
	if t <= c[0].t:
		copy(out, c[0].pose)
		return
	if t >= c[n - 1].t:
		copy(out, c[n - 1].pose)
		return
	var i := 0
	while i < n - 2 and c[i + 1].t <= t:
		i += 1
	var a: Dictionary = c[i]
	var b: Dictionary = c[i + 1]
	var span: float = b.t - a.t
	var u: float = (t - a.t) / span if span > 0.0 else 1.0
	blend(out, a.pose, b.pose, Mx.ease(b.e, u))


# --- procedural locomotion -----------------------------------------------------------------------

## Breathing idle on top of a stance.
static func idle(out: PackedFloat32Array, base: PackedFloat32Array, time: float, amp: float = 1.0) -> void:
	copy(out, base)
	var s := sin(time * 2.6)
	var c := sin(time * 2.6 + 1.1)
	out[TORSO] += s * 1.6 * amp
	out[ARM_F] += c * 3.0 * amp
	out[ARM_B] -= c * 3.0 * amp
	out[ELBOW_F] += s * 2.0 * amp
	out[KNEE_F] += (s + 1.0) * 2.5 * amp
	out[KNEE_B] += (s + 1.0) * 2.5 * amp
	out[LEG_F] += (s + 1.0) * 1.2 * amp
	out[LEG_B] -= (s + 1.0) * 1.2 * amp


## Run style: build once with run_style({...}) and reuse.
const RUN_DEFAULT := {"stride": 42.0, "lean": 14.0, "arm_swing": 46.0, "arm_f": 0.0, "arm_b": 0.0, "elbow": 62.0, "knee": 62.0, "bob": 3.0}

static func run_style(o: Dictionary) -> Dictionary:
	var d := RUN_DEFAULT.duplicate()
	d.merge(o, true)
	return d


## Run cycle. `phase` advances with distance travelled (radians, TAU = two steps).
static func run(out: PackedFloat32Array, base: PackedFloat32Array, phase: float, o: Dictionary = RUN_DEFAULT) -> void:
	var s := sin(phase)
	var c := cos(phase)
	copy(out, base)
	var lean: float = o.lean
	out[TORSO] = lean + sin(phase * 2.0) * 2.0
	out[HEAD] = -lean * 0.45
	out[LEG_F] = s * float(o.stride) + 6.0
	out[LEG_B] = -s * float(o.stride) + 6.0
	# The knee folds while a leg swings forward (recovery) and is nearly straight on contact.
	out[KNEE_F] = 10.0 + maxf(0.0, c) * float(o.knee)
	out[KNEE_B] = 10.0 + maxf(0.0, -c) * float(o.knee)
	out[ARM_F] = float(o.arm_f) - s * float(o.arm_swing)
	out[ARM_B] = float(o.arm_b) + s * float(o.arm_swing)
	out[ELBOW_F] = o.elbow
	out[ELBOW_B] = o.elbow
	out[ROOT_Y] = -absf(c) * float(o.bob)


# --- forward kinematics --------------------------------------------------------------------------

## Solve joint positions for a pose. `s` scales the whole figure.
static func solve(ps: PackedFloat32Array, j: Joints, s: float = 1.0) -> void:
	var t_len := L_TORSO * s
	var ua := L_UPPER * s
	var fa := L_FORE * s
	var th := L_THIGH * s
	var sh := L_SHIN * s
	var hr := HEAD_R * s
	j.head_r = hr
	j.s = s
	var p := j.p

	var ta := deg_to_rad(ps[TORSO])
	var tdir := Vector2(sin(ta), -cos(ta))
	p[J_HIP] = Vector2.ZERO
	p[J_NECK] = tdir * t_len
	p[J_SH] = tdir * (t_len - 4.0 * s)
	var ha := deg_to_rad(ps[TORSO] + ps[HEAD])
	p[J_HEAD] = p[J_NECK] + Vector2(sin(ha), -cos(ha)) * (hr + NECK * s)

	var a := deg_to_rad(ps[ARM_F])
	p[J_EL_F] = p[J_SH] + Vector2(sin(a), cos(a)) * ua
	a += deg_to_rad(ps[ELBOW_F])
	p[J_HA_F] = p[J_EL_F] + Vector2(sin(a), cos(a)) * fa
	j.w_f = a + deg_to_rad(ps[WEAPON_F])

	a = deg_to_rad(ps[ARM_B])
	p[J_EL_B] = p[J_SH] + Vector2(sin(a), cos(a)) * ua
	a += deg_to_rad(ps[ELBOW_B])
	p[J_HA_B] = p[J_EL_B] + Vector2(sin(a), cos(a)) * fa
	j.w_b = a + deg_to_rad(ps[WEAPON_B])

	a = deg_to_rad(ps[LEG_F])
	p[J_KN_F] = Vector2(sin(a), cos(a)) * th
	a -= deg_to_rad(ps[KNEE_F])
	p[J_FT_F] = p[J_KN_F] + Vector2(sin(a), cos(a)) * sh

	a = deg_to_rad(ps[LEG_B])
	p[J_KN_B] = Vector2(sin(a), cos(a)) * th
	a -= deg_to_rad(ps[KNEE_B])
	p[J_FT_B] = p[J_KN_B] + Vector2(sin(a), cos(a)) * sh

	# Whole-body rotation about the hip.
	if ps[ROT] != 0.0:
		var r := deg_to_rad(ps[ROT])
		var cr := cos(r)
		var sr := sin(r)
		for i in range(1, J_N):
			var q := p[i]
			p[i] = Vector2(q.x * cr - q.y * sr, q.x * sr + q.y * cr)
		j.w_f -= r
		j.w_b -= r

	# Grounding: plant the lowest foot on y = 0 unless the pose is airborne.
	var lowest := maxf(p[J_FT_F].y, p[J_FT_B].y)
	var air := ps[AIR]
	var shift := Vector2(ps[ROOT_X] * s, -(lowest + ((th + sh) - lowest) * air) + ps[ROOT_Y] * s)
	for i in J_N:
		p[i] += shift
	j.p = p


# --- drawing -------------------------------------------------------------------------------------

## Draw the figure with the current draw transform.
##   col      stroke / head colour
##   outline  colour drawn underneath, `ow` px wider on each side (keeps the figure readable
##            over effects and other figures); pass a transparent colour to skip
##   hollow   if its alpha > 0 the head is filled with it and ringed with `col` (enemy look)
static func draw(ci: CanvasItem, j: Joints, col: Color, outline: Color = Ink.PAPER, ow: float = 2.5,
		hollow: Color = Color(0, 0, 0, 0), lw: float = -1.0) -> void:
	var p := j.p
	if lw <= 0.0:
		lw = LW * j.s
	if outline.a > 0.0:
		var w2 := lw + ow * 2.0
		Ink.limb(ci, p[J_SH], p[J_EL_B], p[J_HA_B], w2, outline)
		Ink.limb(ci, p[J_HIP], p[J_KN_B], p[J_FT_B], w2, outline)
		Ink.stroke(ci, p[J_HIP], p[J_NECK], w2, outline)
		Ink.limb(ci, p[J_HIP], p[J_KN_F], p[J_FT_F], w2, outline)
		Ink.limb(ci, p[J_SH], p[J_EL_F], p[J_HA_F], w2, outline)
		ci.draw_circle(p[J_HEAD], j.head_r + ow, outline, true, -1.0, Ink.AA)
	Ink.limb(ci, p[J_SH], p[J_EL_B], p[J_HA_B], lw, col)
	Ink.limb(ci, p[J_HIP], p[J_KN_B], p[J_FT_B], lw, col)
	Ink.stroke(ci, p[J_HIP], p[J_NECK], lw, col)
	Ink.limb(ci, p[J_HIP], p[J_KN_F], p[J_FT_F], lw, col)
	Ink.limb(ci, p[J_SH], p[J_EL_F], p[J_HA_F], lw, col)
	if hollow.a > 0.0:
		ci.draw_circle(p[J_HEAD], j.head_r, col, true, -1.0, Ink.AA)
		ci.draw_circle(p[J_HEAD], j.head_r - maxf(2.0, lw * 0.55), hollow, true, -1.0, Ink.AA)
	else:
		ci.draw_circle(p[J_HEAD], j.head_r, col, true, -1.0, Ink.AA)


## Draw only the silhouette (afterimages / shadows of the pose): no outline, single colour.
static func draw_flat(ci: CanvasItem, j: Joints, col: Color, lw: float = -1.0) -> void:
	draw(ci, j, col, Color(0, 0, 0, 0), 0.0, Color(0, 0, 0, 0), lw)


## A straight held item (blade, staff, barrel) from a hand along the weapon angle.
static func draw_blade(ci: CanvasItem, j: Joints, length: float, width: float, col: Color,
		front: bool = true, back_len: float = 0.0, tip_w: float = -1.0) -> void:
	var h := j.hand(front)
	var d := j.weapon_dir(front)
	if tip_w < 0.0:
		Ink.stroke(ci, h - d * back_len, h + d * length, width, col)
	else:
		Ink.taper(ci, h - d * back_len, h + d * length, width, tip_w, col)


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
