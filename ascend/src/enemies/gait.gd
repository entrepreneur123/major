class_name Gait
## WHAT MAKES A DRAWN BODY MOVE LIKE A LIVING ONE. Every enemy has one (Enemy.mo); it is fed by the tick and read by the Kit, so a kind
## gets all of this for free as long as it walks with the Enemy helpers and draws with Kit.pic / Kit.prop / Kit.walk:
##   turning    it turns ROUND in a few frames (narrow, across, wide again) instead of being mirrored from one frame to the next
##   weight     the top of the body is left behind when it starts, leans into the walk, and swings on when it stops: a pendulum on its feet
##   steps      every foot has a place on the FLOOR and stays there while the body passes over it; when it is left behind it is lifted and set
##              down ahead (walk). So nothing slides, whichever way it goes, and standing still, backing off, being shoved all look right
##   no pops    a pose never jumps to the next one: what a picture was doing when the state changed runs out in a few frames under the new pose
##              (Slot). A blow and a landing are let through at once: those must be hard.
## All of it runs on the world's clock (hit-stop, slow motion and pause hold it) and is looks only: nothing here moves the body itself.

const TURN_T := 0.13             # seconds of a turn (a big body takes longer: x its draw_scale)
const TURN_THIN := 0.2           # how narrow it gets on the way
const LEAN_WALK := 0.00085       # lean (px per px of height) for each px/s it walks sideways
const LEAN_MAX := 0.16
const LEAN_K := 190.0            # the pendulum: stiffness, damping (one clear swing past upright)
const LEAN_C := 11.5
const LEAN_KICK := 0.011         # ... and how hard a change of speed knocks it
const LEAN_FAST := 420.0         # px/s: faster than this it leaps or is thrown, which is its own pose's business
const GAIT_IN := 11.0            # per second: how fast it falls into step, and out of it
const GAIT_FULL := 46.0          # px/s from which it walks with its whole step
const POP_TAU := 0.036           # seconds: how fast the old pose runs out under the new one
const SLOTS := 8
const JOLT_GAP := 0.18           # seconds: drawings that change faster than this are one movement (wings, a wheel), not new poses

var face: float = 1.0            # the signed width it is drawn with: +1 to the right, -1 to the left, narrow in between
var lean: float = 0.0            # of the whole body, + = to the RIGHT of the screen
var px: float = 0.0              # ground covered on its own feet
var gait: float = 0.0            # how much it walks: 0 stands … 1 walks
var dir: Vector2 = Vector2.RIGHT # the way it walks (unit)
var air := PackedFloat32Array()  # per foot: how high it is just now, 0 on the floor … 1 in the middle of its step
var vel: Vector2 = Vector2.ZERO  # ... and how fast, as seen

var slow: float = 1.0            # x TURN_T: a kind that is long (somebody with a cart) takes more time to turn round

var _side: int = 0
var _turn: float = 9.0
var _turn_t: float = TURN_T
var _lean_v: float = 0.0
var _slots: Array[Slot] = []
var _next: int = 0               # the slot the next picture of this drawing most likely has
var _drawn: float = -1.0
var _nth: int = 0                # how many pictures of the body this drawing has shown so far
var _hard: int = 0               # what this drawing lets through at once: 1 = the squash, 2 = everything
var _k: float = 0.0              # what is left of an old pose since the last drawing
var _dt: float = 0.0             # the world's time since the last drawing
var _count: int = 0
var _feet := PackedVector2Array()    # per foot: where it stands (world) ...
var _from := PackedVector2Array()    # ... where it was lifted ...
var _step := PackedFloat32Array()    # ... and how far its step is (0 … 1; < 0: it stands)
var _walked_at: int = -9
var _flip: bool = false


## One picture of the body and what it still has to forget.
class Slot:
	var art: Object
	var frame: int = -1
	var jolt_at: float = -9.0    # when its drawing last changed
	var seen: int = -1           # the drawing it was last part of
	var nth: int = 0             # ... and its place in it
	var raw := PackedFloat32Array([1.0, 1.0, 0.0, 0.0, 0.0, 0.0])      # width, height, lean, turn, x, y: as the pose asks for it
	var step := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])     # how it changed at the last drawing (a steady turn is no pop)
	var off := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])      # what is still shown of the pose before
	var live: bool = false       # off is not zero


## Once a tick. `step` = what it has walked in it (no knock-back), `scale` = its draw_scale.
func tick(step: Vector2, facing: int, on_ground: bool, scale: float, dt: float) -> void:
	if dt <= 0.0:
		return
	if _side == 0:
		_side = facing
	var v := step / dt
	var sp := v.length()
	var fast := sp > LEAN_FAST or not on_ground
	if fast:
		v = Vector2.ZERO
		sp = 0.0
	# the pendulum on its feet: knocked by every change of speed, pulled to the lean of its walk
	_lean_v -= (v.x - vel.x) * LEAN_KICK
	vel = v
	var to := clampf(v.x * LEAN_WALK, -LEAN_MAX, LEAN_MAX)
	var parts := 1 if dt <= 0.02 else ceili(dt / 0.02)
	var h := dt / float(parts)
	for i in parts:
		_lean_v += ((to - lean) * LEAN_K - _lean_v * LEAN_C) * h
		lean = clampf(lean + _lean_v * h, -LEAN_MAX * 1.6, LEAN_MAX * 1.6)
	# the steps
	gait += (clampf(sp / GAIT_FULL, 0.0, 1.0) - gait) * (1.0 - exp(-GAIT_IN * dt))
	if sp > 4.0:
		px += sp * dt
		dir = v / sp
	# the turn
	if facing != _side:
		_side = facing
		_turn_t = TURN_T * clampf(scale, 1.0, 1.6) * slow
		# (turned back half way: it goes on from the width it has)
		_turn = _turn_t * (1.0 - clampf(_turn / _turn_t, 0.0, 1.0)) if _turn < _turn_t else 0.0
	if _turn < _turn_t:
		_turn += dt
		var u := clampf(_turn / _turn_t, 0.0, 1.0)
		var w := -cos(u * PI)
		face = (signf(w) if w != 0.0 else 1.0) * lerpf(TURN_THIN, 1.0, absf(w)) * float(_side)
	else:
		face = float(_side)


## The body was put somewhere (it appears, it comes back from a save): nothing swings and nothing is remembered.
func still(facing: int) -> void:
	_side = facing
	_turn = 9.0
	face = float(facing)
	lean = 0.0
	_lean_v = 0.0
	vel = Vector2.ZERO
	gait = 0.0
	_drawn = -1.0


## A new drawing begins (Kit.begin). `hard`: 0 · 1 the squash is a landing's · 2 it has just been struck: everything as it is.
func begin(now: float, hard: int) -> void:
	_next = 0
	_nth = 0
	_hard = hard
	var dt := now - _drawn
	if _drawn < 0.0 or dt > 0.25 or dt < 0.0:
		_hard = 2                # not drawn for a while: there is no pose to come from
	_drawn = now
	_dt = clampf(dt, 0.0, 0.1)
	_k = exp(-_dt / POP_TAU)
	_count += 1


const STEP_SHARE := 0.8          # a step takes this much of the time the other foot can stand
const STEP_MIN := 0.075          # seconds of a step
const STEP_MAX := 0.2
const STEP_REST := 3.5           # px: standing still, a foot further than this from its place is set right

## `n` feet under a body at `at` (world), side by side over `spread` px, that take steps of `stride` px. Once per drawing; then `_feet`
## (Kit.foot) and `air` hold. `k` = its size on the screen, `flying`: they hang under it.
func walk(at: Vector2, n: int, spread: float, stride: float, k: float, flying: bool) -> void:
	if _walked_at == _count:
		return
	var fresh := _walked_at != _count - 1 or _feet.size() != n or _hard == 2 and _dt == 0.0
	_walked_at = _count
	if _feet.size() != n:
		_feet.resize(n)
		_from.resize(n)
		_step.resize(n)
		air.resize(n)
	# (turned round, its left foot is the right one: they change names, not places)
	var flip := face < 0.0
	if flip != _flip:
		_flip = flip
		for i in n / 2:
			var o := n - 1 - i
			var a := _feet[i]
			_feet[i] = _feet[o]
			_feet[o] = a
			a = _from[i]
			_from[i] = _from[o]
			_from[o] = a
			var s := _step[i]
			_step[i] = _step[o]
			_step[o] = s
	var sp := vel.length()
	var reach := stride * k * clampf(sp / 60.0, 0.4, 1.0)
	var dur := clampf(STEP_SHARE * reach / maxf(sp, 1.0), STEP_MIN, STEP_MAX)
	var ahead := dir * reach * 0.5 if sp > 6.0 else Vector2.ZERO
	var side := -k if flip else k
	for i in n:
		var home := at + Vector2(((float(i) / float(n - 1) - 0.5) if n > 1 else 0.0) * spread * side, 0.0)
		if fresh or flying:
			_feet[i] = home
			_step[i] = -1.0
			air[i] = 0.0
			continue
		var off := home - _feet[i]
		if _step[i] < 0.0:
			# it stands, until the body has left it behind (or, standing still, it is not where it belongs)
			var due := off.dot(dir) > reach * 0.5 if sp > 6.0 else off.length() > STEP_REST * k
			due = due or off.length_squared() > reach * reach * 0.6
			if due and (i == 0 or _step[i - 1] < 0.0) and (i == n - 1 or _step[i + 1] < 0.0):
				_step[i] = 0.0
				_from[i] = _feet[i]
			elif off.length_squared() > reach * reach * 1.7:
				_feet[i] = home - off.limit_length(reach * 1.3)      # (shoved: it is dragged along)
		if _step[i] >= 0.0:
			_step[i] += _dt / dur
			if _step[i] >= 1.0:
				_feet[i] = home + ahead
				_step[i] = -1.0
			else:
				_feet[i] = _from[i].lerp(home + ahead, smoothstep(0.0, 1.0, _step[i]))
		air[i] = sin(_step[i] * PI) if _step[i] > 0.0 else 0.0


## The pose picture `art` is shown in, when the kind asks for `p` (Slot.raw's six numbers): p itself, or on its way there.
## `frame`: another drawing of it is a small jolt of its own. Returns the slot; its `raw` plus `off` is what to draw.
func settle(art: Object, frame: int, p0: float, p1: float, p2: float, p3: float, p4: float, p5: float) -> Slot:
	var s := _slot(art)
	if s == null:
		return null
	var r := s.raw
	var fresh := s.seen != _count - 1
	s.seen = _count
	s.nth = _nth
	_nth += 1
	if fresh and _hard != 2:
		fresh = not _heir(s, p4, p5)
	if _hard == 2 or fresh:
		s.live = false
		s.off.fill(0.0)
		s.step.fill(0.0)
	else:
		_ease(s, 0, p0 - r[0], 0.09, _hard == 1)
		_ease(s, 1, p1 - r[1], 0.09, _hard == 1)
		_ease(s, 2, p2 - r[2], 0.07, false)
		_ease(s, 3, wrapf(p3 - r[3], -PI, PI), 0.12, false)
		_ease(s, 4, p4 - r[4], 3.0, false)
		_ease(s, 5, p5 - r[5], 3.0, false)
		if frame != s.frame and s.frame >= 0:
			# another drawing: the body gives a little as it changes, and springs back
			if _drawn - s.jolt_at > JOLT_GAP:
				s.off[0] += 0.05
				s.off[1] -= 0.06
				s.live = true
			s.jolt_at = _drawn
	s.frame = frame
	r[0] = p0
	r[1] = p1
	r[2] = p2
	r[3] = p3
	r[4] = p4
	r[5] = p5
	return s


## One of the six: what was left of the last jump runs out; a jump (a change the last one did not announce) is taken over.
func _ease(s: Slot, i: int, d: float, most: float, hard: bool) -> void:
	var o := 0.0
	if not hard:
		o = s.off[i]
		if absf(d) > most and absf(d - s.step[i]) > most:
			o -= d
		o *= _k
	s.step[i] = d
	if absf(o) < most * 0.02:
		o = 0.0
	if o != 0.0:
		s.live = true
	s.off[i] = o


## A body that is another picture altogether from one drawing to the next (it sits down, it curls up) goes on from where the last
## one was: slot `s` takes over from the one that had its place.
func _heir(s: Slot, x: float, y: float) -> bool:
	for o in _slots:
		if o != s and o.seen == _count - 1 and o.nth == s.nth:
			if absf(o.raw[4] - x) + absf(o.raw[5] - y) > 40.0:
				return false     # (something else)
			for i in 6:
				s.raw[i] = o.raw[i]
				s.step[i] = o.step[i]
				s.off[i] = o.off[i]
			s.frame = 99         # (never the same drawing)
			s.jolt_at = o.jolt_at
			return true
	return false


func _slot(art: Object) -> Slot:
	var n := _slots.size()
	for i in n:
		var s := _slots[(_next + i) % n]
		if s.art == art and s.seen != _count:
			_next = (_next + i + 1) % n
			return s
	if n >= SLOTS:
		return null
	var s2 := Slot.new()
	s2.art = art
	s2.seen = _count - 2
	_slots.append(s2)
	_next = 0
	return s2
