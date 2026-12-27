class_name Man
## THE STICK MEN AMONG THE ENEMIES: the hero's Rig moves them, but head, hat, cloth and what they hold are brush drawings laid on its
## joints. One of these belongs to one enemy and lives as long as it does. In draw_body():
##   _m.open(self, state)             # FIRST (it calls Kit.begin): the clock, the feet, and a new `key` starts to take over from the last pose
##   Rig.sample(CLIP, u, _m.want)     # ... the pose of this frame: angles only, `sw` swings what a walk swings
##   _m.close(self, hip)              # the feet on the floor under a hip `hip` px high, loose parts a beat late, the joints solved
##   _m.draw(self)                    # the body in the enemies' line, without a head ...
##   _m.head(self, A_HEAD, frame)     # ... and the drawn one. Then Kit.eyes_on, and Kit.prop for the rest at _m.j's joints
## THE FEET are the Gait's (Kit.foot): each stands on its spot of the floor while the body passes, so he never slides, whichever way he goes.
## A pose with a stance of its own (a lunge) gives close() a hip of 0: then its own legs count.
## Everything is on the world's clock; nothing here is asked by the logic.

var j := Rig.Joints.new()
var want := Rig.new_pose()          # the pose asked for (fill it between open and close)
var shown := Rig.new_pose()         # ... and what is seen of it
var size: float                     # he is this much of the hero's size (the line stays the same)
var legs: float                     # his legs are this much of what they would be then
var spread: float                   # px between his feet when he stands
var stride: float                   # px of a step
var lift: float                     # px a foot is lifted
var loose: float = 1.0              # how much head and arms trail behind and swing on
var chin: float = 0.0               # px from his neck to the middle of the drawn head (0 = where the hero's own head would be)
var frog: bool = false              # the back knee points backwards: he squats between his knees
var foot_f := Vector2.ZERO          # px each foot is held off its place on the floor (one leg drawn up, a stamp, a hop): from open() to close()
var foot_b := Vector2.ZERO
var sw: float = 0.0                 # -1 … 1: the front leg is behind … ahead (arms go the other way)
var up := Vector2.UP                # the head: which way is up, which way it looks, and where its middle is
var fw := Vector2.RIGHT
var hd := Vector2.ZERO
var now: float = 0.0
var dt: float = 0.0                 # the world's time since the last drawing
var since: float = 0.0              # ... and since the pose has changed its `key`

## A blow from the front folds him back over it, one from behind throws him forward: what it adds to any pose (see suffer()).
static var HIT: PackedFloat32Array = _delta({
	"torso": -32, "head": 28, "armF": 64, "elbowF": -26, "weaponF": 26, "armB": 86, "elbowB": -18, "rootX": -6,
})
static var HIT_BACK: PackedFloat32Array = _delta({
	"torso": 24, "head": -30, "armF": -58, "elbowF": -30, "weaponF": -30, "armB": -56, "elbowB": -20, "rootX": 6,
})

var _mo := Rig.Motion.new()
var _from := Rig.new_pose()
var _jolt := Lag.new(4.5, 0.3)
var _hurt_to: float = -9.0
var _key: StringName = &"-"
var _key_at: float = 0.0
var _at: float = -1.0


func _init(size_: float = 1.0, legs_: float = 1.0, spread_: float = 16.0, stride_: float = 40.0, lift_: float = 9.0) -> void:
	size = size_
	legs = legs_
	spread = spread_
	stride = stride_
	lift = lift_


static func _delta(d: Dictionary) -> PackedFloat32Array:
	return Rig.pose(d, Rig.new_pose())


func open(e: Enemy, key: StringName) -> void:
	Kit.begin(e, true)
	Kit.free = true                 # (what hangs on a joint is where the joint is: the poses are eased here, not the pictures)
	now = G.rt if e.preview else G.t
	var gap := now - _at
	if _at < 0.0 or gap > 0.3 or gap < 0.0:
		_key = &"-"                 # not seen for a while: there is no pose to come from
		_mo.reset()
		gap = 0.0
	_at = now
	dt = minf(gap, 0.05)
	if key != _key:
		_key_at = now if _key != &"-" else now - 9.0
		Rig.copy(_from, shown)
		_key = key
	since = now - _key_at
	sw = 0.0
	foot_f = Vector2.ZERO
	foot_b = Vector2.ZERO
	if Kit.mo != null:
		var d := Kit.foot(1, 2, spread, stride, lift) - Kit.foot(0, 2, spread, stride, lift) - Vector2(spread, 0.0)
		sw = clampf(d.dot(Vector2(Kit.mo.dir.x * Kit.side, Kit.mo.dir.y)) / stride, -1.0, 1.0) * Kit.mo.gait


## What is done to him, laid over whatever pose `want` holds (after it is filled, before close): it snaps in with the blow and eases out;
## stunned he sags and his head goes round. Returns how much of a blow is still in him, 0 … 1.
func suffer(e: Enemy) -> float:
	if e.preview or e.dying_t >= 0.0:
		return 0.0
	if e.stun_t > 0.0:
		var u := minf(e.stun_t * 5.0, 1.0)
		want[Rig.TORSO] += (12.0 + 5.0 * sin(now * 4.2)) * u
		want[Rig.HEAD] += (8.0 + 14.0 * cos(now * 4.2)) * u
		want[Rig.ARM_F] = lerpf(want[Rig.ARM_F], 4.0, u)
		want[Rig.ELBOW_F] = lerpf(want[Rig.ELBOW_F], 8.0, u)
		want[Rig.ARM_B] = lerpf(want[Rig.ARM_B], 10.0, u)
		want[Rig.ELBOW_B] = lerpf(want[Rig.ELBOW_B], 8.0, u)
	if e.stagger_t <= 0.0 or e.state != &"idle":
		return 0.0
	var k := Mx.ease(Mx.E.OUT_QUAD, minf(e.stagger_t / Enemy.FLINCH_TIME, 1.0))
	var d := HIT_BACK if e.hurt_dir.x * e.facing > 0.2 else HIT      # (where the blow came from: the push is over before he is)
	for i in Rig.N:
		want[i] += d[i] * k
	return k


## A blow that cannot stop what he is doing (he is aiming, he is winding up) still goes through him: his back gives way to it, the head
## comes after, and both swing back once. After suffer(), which has the flinch and the stun. `most` = degrees.
func jolt(e: Enemy, most: float = 16.0) -> void:
	if e.preview or e.dying_t >= 0.0:
		return
	if e.hurt_until > _hurt_to + 0.001:
		_hurt_to = e.hurt_until
		if e.stagger_t <= 0.0:
			_jolt.v = 42.0 if e.hurt_dir.x * e.facing > 0.2 else -42.0
	var x := _jolt.to(0.0, dt)
	want[Rig.TORSO] += x * most
	want[Rig.HEAD] -= x * most * 1.2


## `hip` px of the floor to his hip (0 = the pose's own legs), `rise` px the walk lifts it in the middle of a step, `fade` seconds a new
## pose takes, `lean` how much the walk's lean goes into his back.
func close(hip: float, rise: float = 3.0, fade: float = 0.08, lean: float = 1.5) -> void:
	want[Rig.TORSO] += rad_to_deg(Kit.tilt) * lean
	Kit.tilt = 0.0                  # (used up: the pictures on him lean with their joints)
	_mo.gain = loose
	if since <= 0.0:                # (an arm that has gone round a few times comes back the short way)
		for ch: int in [Rig.ARM_F, Rig.ARM_B]:
			_from[ch] += 360.0 * roundf((want[ch] - _from[ch]) / 360.0)
	Rig.follow(_mo, want, shown, dt)
	shown[Rig.ROOT_X] = want[Rig.ROOT_X]
	shown[Rig.ROOT_Y] = want[Rig.ROOT_Y]
	if hip > 0.0:
		var h := (hip + Kit.gait(rise, 0.0).x) / size
		shown[Rig.AIR] = 1.0
		shown[Rig.ROOT_Y] = Rig.STAND_H - h
		for i in 2:
			var f := Kit.foot(1 - i, 2, spread, stride, lift) / size
			f += (foot_f if i == 0 else foot_b) / size
			var hx := shown[Rig.ROOT_X] + (shown[Rig.HIPS] if i == 0 else -shown[Rig.HIPS])
			var turn := -1.0 if frog and i == 1 else 1.0
			Rig.leg_ik(shown, i == 0, (f.x - hx) / legs * turn, (h + f.y) / legs, 0.2)
			shown[Rig.LEG_F + i * 2] *= turn
			shown[Rig.KNEE_F + i * 2] *= turn
			shown[Rig.STR_LF + i] = (1.0 + shown[Rig.STR_LF + i]) * legs - 1.0
	else:
		shown[Rig.STR_LF] = (1.0 + want[Rig.STR_LF]) * legs - 1.0
		shown[Rig.STR_LB] = (1.0 + want[Rig.STR_LB]) * legs - 1.0
	if since < fade:
		Rig.blend(shown, _from, shown, Mx.ease(Mx.E.OUT_QUAD, since / fade))
	Rig.solve(shown, j, size)
	up = j.head_ax
	fw = Vector2(-up.y, up.x)
	hd = j.p[Rig.J_HEAD] if chin <= 0.0 else j.p[Rig.J_NECK] + up * chin


## Puts a hand on a spot (figure space, after close): the elbow gives way, `bend` = which way (1 = forward and down, as arms hang).
func reach(front: bool, at: Vector2, bend: float = 1.0) -> void:
	var a := Rig.J_SH_F if front else Rig.J_SH_B
	var sh := j.p[a]
	var l := Rig.L_UPPER * size * (1.0 + shown[Rig.STR_AF if front else Rig.STR_AB])
	var v := at - sh
	var d := clampf(v.length(), 1.0, l * 2.3)
	var half := d * 0.5
	var dir := v.normalized()
	j.p[Rig.J_EL_F if front else Rig.J_EL_B] = sh + dir * half + Vector2(-dir.y, dir.x) * bend * sqrt(maxf(l * l - half * half, 0.0))
	j.p[Rig.J_HA_F if front else Rig.J_HA_B] = sh + dir * d


## His body in the enemies' line, cut free of what is behind him.
func draw(ci: CanvasItem) -> void:
	Rig.draw(ci, j, Kit.line, Pal.LIGHT, 2.0, Color(0, 0, 0, 0), Kit.lw * (1.4 if Kit.solid else 1.0), Rig.HEAD_NONE)


## The drawn head on his neck; Kit.eyes_on then lies on it.
func head(ci: CanvasItem, a: Brush.Art, frame: int = 0, hand: int = 0, sq: Vector2 = Vector2.ONE) -> void:
	var nk := j.p[Rig.J_NECK]
	Ink.bow(ci, nk, nk + (nk - j.p[Rig.J_SH]).normalized() * maxf(chin, 1.0) * 0.6, hd, Kit.lw, Kit.line)
	Kit.pic(ci, a, frame, hand, hd, sq, 0.0, atan2(up.x, -up.y))


## A thing that hangs, sits loose or is dragged: it follows the value it is given on a spring (`hz` swings a second, `damp` < 1 swings on).
class Lag:
	var x: float = 0.0
	var v: float = 0.0
	var hz: float
	var damp: float
	var _on: bool = false

	func _init(hz_: float = 3.0, damp_: float = 0.35) -> void:
		hz = hz_
		damp = damp_

	func to(goal: float, dt_: float) -> float:
		if not _on:
			_on = true
			x = goal
			return x
		var w := TAU * hz
		var parts := maxi(ceili(dt_ / 0.017), 1)
		var h := dt_ / float(parts)
		for i in parts:
			v += ((goal - x) * w - v * 2.0 * damp) * w * h
			x += v * h
		return x
