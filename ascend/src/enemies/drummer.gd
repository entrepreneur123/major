extends Enemy
## 윗집쿵쾅이 (drummer, round 12) — the man from the flat upstairs. Skill tested: a RHYTHM, out and back in.
## He does not walk, he thuds: every step comes down on the floor. Close to the hero he plants himself and
## stamps twice, always the same bar of music:
##   쿵   his back foot: the whole circle round him (r 125)            → walk OUT of it
##   쾅   his front foot, a beat (0.75 s) later: the ring round that circle, its middle is safe → walk back IN to him
## Then he scratches his belly for 1.1 s, and whoever followed the beat stands right in front of him.
## The second warning comes up on the frame the first one fires. It asks the law once more on its own (others may have
## put something down meanwhile): no way out = he holds the foot in the air, and after HOLD seconds he just puts it down.
## Somebody who runs he does not trudge after: he makes for where he has to come by (Enemy.way_in) and starts so that one of the two
## stamps comes down on him (Enemy.mark).
## The hero who runs straight away from him gets out of both as well; the one who stands still at 150 px is hit by the 쾅.

const FIRST_R := 125.0
const FIRST_WIND := 0.85
const HOLE := 118.0              # a little smaller than the first circle: nobody can stand between the two
const RING_R := 250.0
const BEAT := 0.75               # from the 쿵 to the 쾅 = the ring's own warning
const RING_DMG := 0.8            # share of `dmg`: it is the bigger area
const KNOCK := 52.0
const HOLD := 0.36               # how long the second foot waits in the air for a fair moment
const SCRATCH := 1.1
const COOLDOWN := 1.9            # end of the scratch → earliest next stamp (x Tune.tempo)
const REACH := 150.0             # he starts with the hero this close
const WAIT_RING := 128.0         # his place while he waits
const STEP_T := 0.46             # seconds from one thud to the next
const HIP := 20.5                # px from his hips to the soles of his slippers

var rest_until: float = 0.0      # he is scratching his belly
var _next_at: float = 0.0
var _tele: Telegraph = null
var _hold_t: float = 0.0
var _step: float = 0.0           # his walk, in steps: the whole number says which foot, the rest how far it is
var _moving: bool = false
var _pace: float = 1.0           # which way round the hero he goes while he waits


func setup() -> void:
	radius = 28.0
	body_h = 88.0
	_pace = 1.0 if seed_id % 2 == 0 else -1.0
	_step = float(seed_id % 10) * 0.1


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			if G.t < rest_until:
				set_state(&"scratch")           # a blow has made him look up: he goes on scratching
				return
			_think_idle(dt)
		&"first":
			if _tele == null or _tele.cancelled:
				_stand_down()                   # the warning was taken away (the hero died, the round ended)
		&"lift":
			_try_second(dt)
		&"second":
			if _tele == null or _tele.cancelled:
				_stand_down()
		&"scratch":
			face_player()
			if G.t >= rest_until:
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	var d := dist_to_player()
	if G.t >= _next_at and _in_time() and not world.player.dead and want_token():
		face_player()
		_tele = warn_circle(position, FIRST_R, FIRST_WIND, dmg, {"heavy": true, "knock": KNOCK, "then": _first})
		set_state(&"first")
		return
	# he comes on, foot by foot; near enough and not his turn he trudges round the hero, thudding
	var v := way_in(FIRST_R * 0.5) - position
	if d > WAIT_RING + 14.0:
		intent = &"close"
	else:
		var n := to_player() / d if d > 1.0 else Vector2(facing, 0.0)
		var mv := ring_move(WAIT_RING)
		v = mv if mv != Vector2.ZERO else Vector2(-n.y, n.x) * _pace * 0.6
		intent = &"flank"
	_thud_along(dt, v.limit_length(1.0) if intent == &"flank" else v.normalized())
	face_player()


## Would one of the two stamps find him if he goes on as he does?
func _in_time() -> bool:
	var one := position.distance_to(mark(wind_of(FIRST_WIND)))
	if one > REACH:
		return false
	var two := position.distance_to(mark(wind_of(FIRST_WIND) + wind_of(BEAT)))
	return one <= FIRST_R or (two >= HOLE and two <= RING_R)


## One stride of his: the ground goes by while the foot is in the air, and stands still when it comes down.
func _thud_along(dt: float, way: Vector2) -> void:
	var was := _step
	var u := fposmod(_step, 1.0)
	_step += dt / STEP_T
	var from := position
	_stride = way * move_speed() * STEP_T
	_even = false
	position = Mx.clamp_to_rect(position + way * move_speed() * sin(u * PI) * PI * 0.5 * dt, Cfg.ARENA, Cfg.ARENA_PAD)
	if intent == &"flank" and way.length_squared() > 0.1 and position.distance_squared_to(from) < 0.0004 and u > 0.3 and u < 0.7:
		_pace = -_pace                          # the wall: the other way round
	separate(dt)
	_moving = true
	if floorf(_step) != floorf(was):
		_thud()


func _thud() -> void:
	pop_squash(1.09, 0.9)
	_jolt = 1.0
	if world.on_screen(position, -20.0):
		G.fx.foe_dust((_ft[_free] if _free >= 0 else position) + Vector2(0.0, 2.0), 2, 60.0)
		Sfx.play(&"jump_land", 0.16, 0.5)


func plan(c: Telegraph) -> bool:
	c.pos = position
	c.r = FIRST_R
	c.dur = FIRST_WIND * windup_mul()
	return true


func plan_rest(also: Array[Telegraph]) -> void:
	var t := Telegraph.new()
	t.owner = self
	t.pos = position
	t.r = RING_R
	t.hole = HOLE
	t.dur = (FIRST_WIND + BEAT) * windup_mul()
	also.append(t)


## 쿵. The first foot is down (hit or miss): up with the other one.
func _first(_hit: bool) -> void:
	_tele = null
	_stamp_fx(FIRST_R, 0.62, 1.0, -11.0)
	_hold_t = 0.0
	set_state(&"lift")
	_try_second(0.0)


## The ring goes on the ground if the hero has a way out of it as things lie now.
func _try_second(dt: float) -> void:
	_hold_t += dt
	var c := world._cand_reset(self)
	c.pos = position
	c.r = RING_R
	c.hole = HOLE
	c.dur = BEAT * windup_mul()
	if world._fair(true):
		_tele = warn_circle(position, RING_R, BEAT, dmg * RING_DMG, {"heavy": true, "knock": KNOCK * 0.7, "hole": HOLE, "then": _second})
		set_state(&"second")
	elif _hold_t > HOLD:
		_rest(SCRATCH * 0.7)


## 쾅.
func _second(_hit: bool) -> void:
	_tele = null
	_stamp_fx(RING_R, 0.5, 0.78, 12.0)
	_rest(SCRATCH)


func _rest(sec: float) -> void:
	release_token()
	rest_until = G.t + sec
	_next_at = rest_until + tempo(COOLDOWN)
	set_state(&"scratch")


func _stand_down() -> void:
	_tele = null
	release_token()
	set_state(&"idle")


func on_flinch() -> void:
	_drop()


func stun(sec: float) -> void:
	super.stun(sec)
	if stun_t > 0.0 and state == &"idle":
		_drop()


## Knocked out of it: the bar is over, he starts a new one later.
func _drop() -> void:
	if _tele != null:
		_tele = null
		_next_at = maxf(_next_at, G.t + 0.7)


func on_march(dt: float, px: float) -> void:
	# in a hurry: short quick steps, as many as the ground asks for, and every second one of them is heard
	z = 0.0
	_step += dt / (STEP_T * 0.8)
	var was := _tramp
	_tramp += px / (36.0 * draw_scale)
	_stride = (post - position).normalized() * 36.0 * draw_scale
	_even = true
	_moving = true
	if floorf(_tramp * 0.5) != floorf(was * 0.5):
		_thud()


func _stamp_fx(r: float, loud: float, pitch: float, foot: float) -> void:
	pop_squash(1.24, 0.78)
	_jolt = 2.2
	_knee = 0.0
	var at := position + Vector2(foot * float(facing) * draw_scale, 0.0)
	G.fx.foe_dust(at, 7, 190.0)
	G.fx.ring(position, 18.0, r, 0.2, Pal.ENEMY, 6.0, 1.0)
	G.fx.shake(0.2)
	Sfx.play(&"boss_slam", loud, pitch)


# ======== LOOK ========
# Seven pictures: the trunk, a head too small for it, two legs, two arms. Nothing of it moves at the same time:
#   walk     a foot stands on the floor until the other one is down; the weight goes over to it first, then the free leg comes, late and
#            slow, and drops. Belly, then head, then arms arrive after the foot.
#   stamps   he puts his weight on the foot he is going to lift, throws himself over the other one, the knee goes up at his side, and there he
#            stands on one leg, fighting for his balance, the foot creeping higher ... and it is down in three frames. The shock of the
#            쿵 throws up the other knee.
#   scratch  a sigh, one hand on the belly: three strokes, a rest, three strokes. And he looks over his shoulder: who makes that noise?
#   struck   the pear rolls over its feet, the head after it, the arms fly
# His face never changes: he does not know that anybody lives downstairs.

static var A_BODY := Brush.art(&"foes", &"drummer")
static var A_HEAD := Brush.art(&"foes", &"drummer_head")
static var A_LEG := Brush.art(&"foes", &"drummer_leg")
static var A_ARM := Brush.art(&"foes", &"drummer_arm")

const HOME := 11.75              # px his feet stand from his middle
const REACH_MOST := 19.0         # ... and the longest half step these legs can do
const SOLE: Array[Vector2] = [Vector2(2.0, 20.3), Vector2(7.5, 18.0), Vector2.ZERO, Vector2.ZERO, Vector2(15.0, 20.3), Vector2(-9.0, 19.6)]     # in the leg's drawings: under the slipper
const OUT := 1.75                # the angle of an arm that is thrown up at his side (0 = it hangs)

# (each: x = where it is, y = how fast it goes; _swing)
var _rock := Vector2.ZERO        # the trunk over its feet, radians
var _nod := Vector2.ZERO         # the head on the trunk, radians
var _sink := Vector2.ZERO        # ... and how deep it sits between the shoulders, px
var _arm_b := Vector2.ZERO       # the near arm (his back one), the far one
var _arm_f := Vector2.ZERO
var _knee: float = 0.0           # how far a knee is up, 0 ... 1
var _knee_f: bool = false        # ... the front one
var _look_w: float = 1.0         # his head: 1 = the way he stands, -1 = over his shoulder
var _ft := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])      # his feet on the floor (world): the left one of the picture, the right one
var _lift_from := Vector2.ZERO   # where the free one was
var _free: int = -1              # which of them is on its way
var _u0: float = 0.0
var _ft_n: int = -999            # the step they know
var _stride := Vector2.ZERO      # the ground one step covers
var _even: bool = false          # ... at one pace (he marches in), not by jerks
var _side_on: float = 0.0        # how much he walks across the picture: then one foot passes the other
var _hurt_seen: float = -9.0
var _jolt: float = 0.0           # a foot has just come down, so hard
var _tramp: float = 0.0          # his steps while he marches in


## A thing that hangs on something and comes after it. s.x = where it is, s.y = its speed; k = how hard it is pulled to `to`, c = how soon it is still.
static func _swing(s: Vector2, to: float, k: float, c: float, dt: float) -> Vector2:
	var n := 1 if dt <= 0.017 else ceili(dt / 0.017)
	var h := dt / float(n)
	for i in n:
		s.y += ((to - s.x) * k - s.y * c) * h
		s.x += s.y * h
	return s


func draw_body() -> void:
	Kit.begin(self)
	var dt := Kit.mo._dt if Kit.mo != null else 0.0
	var act := Kit.breathe(0.018, 2.1)
	var live := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var walks := live and (arrival == &"walk" if posted else _moving)
	var flies := z > 1.0
	var rock := 0.0                  # what the trunk, the arms and the head want to do
	var out_b := 0.1
	var out_f := 0.1
	var nod := 0.0
	var turn := 1.0
	var stiff := 150.0
	var base := Vector2.ZERO
	var knee := 0.0                  # > 0: he holds a knee up
	var hand := 0                    # the near hand on the belly: 1 up, 2 down
	var u := 1.0
	if dt > 0.0:
		_side_on = lerpf(_side_on, absf(_stride.normalized().x) if walks else 0.0, 1.0 - exp(-9.0 * dt))
	if not preview:
		_feet(walks, flies, dt)
	if walks:
		u = fposmod(_tramp if posted else _step, 1.0)
		var on_f := _free == (0 if Kit.side > 0.0 else 1)      # he stands on the front one
		var over := sin(clampf(u * 1.25 + 0.12, 0.0, 1.0) * PI)
		rock = (0.13 if on_f else -0.13) * over
		base = Vector2((3.5 if on_f else -3.5) * over, 1.6 - 3.8 * sin(clampf(u * 1.08, 0.0, 1.0) * PI))
		var s := 1.0 if on_f else -1.0
		out_b = 0.2 - 0.2 * s * over
		out_f = 0.2 + 0.2 * s * over
		nod = -rock * 0.55
	elif live and (state == &"first" or state == &"second"):
		var w := _tele.frac() if _tele != null else 1.0
		var two := state == &"second"
		_knee_f = two
		var a := 0.17 if two else 0.13             # up to here the weight goes over ...
		var b := 0.5                               # ... and here the knee is up
		var f := 1.0 if two else -1.0              # (the side of the knee)
		knee = smoothstep(a, b, w) + 0.16 * smoothstep(b, 0.9, w)
		var held := smoothstep(b - 0.08, b + 0.1, w)
		var down := clampf((w - 0.93) / 0.07, 0.0, 1.0)
		if w < a:
			rock = f * 0.09 * sin(w / a * PI)
			act *= Kit.crouch(sin(w / a * PI), 0.09)
			nod = f * 0.12
		else:
			rock = -f * (0.19 * smoothstep(a - 0.05, b, w) - 0.09 * down)
			# on one leg: he tips, catches himself, tips, and it does not get better
			var tip := sin((st - 0.2) * 9.0 + Kit.phase) * held * (0.6 + 0.7 * w)
			rock += 0.028 * tip
			nod = -rock * 0.7
			out_b = OUT * smoothstep(a, b * 0.8, w) + 0.28 * tip
			out_f = OUT * smoothstep(a, b * 0.8, w) - 0.28 * tip
			base.x = -f * 5.5 * smoothstep(a, b, w) + sin(st * 58.0) * 0.6 * smoothstep(0.6, 0.92, w)
			act *= Kit.stretch(0.05 * knee * (1.0 - down))
		stiff = 190.0
		knee *= 1.0 - down * down
	elif live and state == &"lift":
		# no room for the 쾅 yet: the foot hangs there
		_knee_f = true
		knee = 0.55 * smoothstep(0.08, 0.2, st)
		rock = -0.12 + 0.02 * sin(st * 11.0)
		out_b = 1.2
		out_f = 1.2
	elif live and state == &"scratch":
		var t := SCRATCH - (rest_until - G.t)
		act *= Kit.stretch(-0.05 * smoothstep(0.1, 0.3, t) * (1.0 - smoothstep(0.35, 0.6, t)))      # (the sigh)
		rock = -0.045 * smoothstep(0.15, 0.5, t)
		base.x = -2.5 * smoothstep(0.1, 0.45, t)
		if t > 0.24:
			var c := fposmod(t - 0.24, 0.72)
			var stroke := fposmod(c * 6.2, 1.0)
			var at_it := c < 0.48
			hand = 2 if at_it and stroke < 0.45 else 1
			if at_it:
				act *= Kit.stretch(0.018 * sin(c * 6.2 * TAU))
				out_b = -0.1 + 0.16 * stroke
				nod = 0.07
			else:
				out_b = 0.0
		if t > 0.46 and t < 0.92:
			turn = -1.0
	elif live or preview:
		# he stands: on one foot, for a while, then on the other
		var over := clampf(sin(Kit.t * 1.2 + Kit.phase * 3.0) * 1.9, -1.0, 1.0) if not preview else 0.0
		rock = 0.05 * over
		base.x = 4.0 * over
		nod = -0.07 * over
		if not preview:
			var c := fposmod(Kit.t + Kit.phase * 2.0, 6.0 + float(seed_id % 5) * 0.7)
			if c < 0.62 and c > 0.1:
				hand = 1 + int(c * 11.0) % 2          # an itch
				out_b = 0.0
				nod = 0.05
			elif c > 3.0 and c < 3.8:
				turn = -1.0
	elif stun_t > 0.0 and dying_t < 0.0:
		# stars: he goes round and round on his feet, his head last
		var a := Kit.t * 3.4 + Kit.phase
		rock = 0.11 * sin(a)
		base.x = 2.5 * sin(a)
		act *= Kit.stretch(0.03 * cos(a * 2.0))
		nod = 0.26 * sin(a - 1.1)
		out_b = 0.34 + 0.32 * sin(a - 0.8)
		out_f = 0.34 - 0.32 * sin(a - 0.8)
		stiff = 60.0
	elif stagger_t > 0.0:
		out_b = 1.2
		out_f = 1.2
	if flies and arrival == &"drop":
		out_b = 2.3
		out_f = 2.3
	# what hangs on him comes after him
	if dt > 0.0:
		if G.t < hurt_until and hurt_until != _hurt_seen and dying_t < 0.0:
			_hurt_seen = hurt_until
			var d := clampf(hurt_dir.x * Kit.side * 1.4, -1.0, 1.0)
			_rock.y += 2.3 * d
			_nod.y -= 5.0 * d
			_arm_b.y += 11.0
			_arm_f.y += 11.0
			_sink.y += 40.0
		if _jolt > 0.0:
			_sink.y += 62.0 * _jolt
			_arm_b.y += 2.4 * _jolt
			_arm_f.y += 2.4 * _jolt
			_jolt = 0.0
		_rock = _swing(_rock, rock, stiff, 15.0, dt)
		_nod = _swing(_nod, nod, 210.0, 13.0, dt)
		_sink = _swing(_sink, 0.0, 420.0, 17.0, dt)
		_arm_b = _swing(_arm_b, out_b, 95.0, 9.0, dt)
		_arm_f = _swing(_arm_f, out_f, 95.0, 9.0, dt)
		_look_w = move_toward(_look_w, turn, dt * 13.0)
		if knee >= _knee or state == &"first" or state == &"second":
			_knee = lerpf(_knee, knee, 1.0 - exp(-55.0 * dt))
		else:
			_knee = move_toward(_knee, knee, dt * 7.0)
	var r := _rock.x if not preview else rock
	var s := Kit.sq * act
	# the far arm hangs behind the pear, the legs under it
	Kit.free = true
	_arm(_pt(base, s, r, 15.0, -55.0), r, _arm_f.x, true, 0)
	var hips := lerpf(11.75, 7.0, _side_on)
	_leg(false, _pt(base, s, r, 0.25 - hips, -HIP), r, u, flies)
	_leg(true, _pt(base, s, r, 0.25 + hips, -HIP), r, u, flies)
	Kit.free = false
	Kit.pic(self, A_BODY, 0, Kit.boil(3), base, act, 0.0, r)
	Kit.free = true
	var neck := Kit.on(1.5, -66.0) + Vector2(0.0, maxf(_sink.x, -2.0))
	var hw := lerpf(0.5, 1.0, absf(_look_w)) * (1.0 if _look_w >= 0.0 else -1.0)
	Kit.pic(self, A_HEAD, 0, 0, neck, Vector2(hw, 1.0), 0.0, r * 0.6 + _nod.x)
	Kit.eyes_on(self, 2.9, -10.2, 8.4, 3.9, Kit.Eye.SLEEPY, Kit.CALM if Kit.mood == Kit.ANGRY else Kit.AUTO)
	_arm(_pt(base, s, r, -16.0, -55.0), r, _arm_b.x, false, hand)
	Kit.free = false


## A point of the trunk in figure space, before the trunk itself is drawn.
static func _pt(base: Vector2, s: Vector2, rot: float, x: float, y: float) -> Vector2:
	return base + Vector2((x - Kit.tilt * y) * s.x, y * s.y).rotated(rot)


## An arm on its shoulder, turned out by `a` (0 hangs, OUT = up at his side). Which of its drawings is up follows from that.
func _arm(at: Vector2, rot: float, a: float, far: bool, hand: int) -> void:
	var f := hand
	var turn := a
	if hand == 0 and a > 0.95:
		f = 3
		turn = a - OUT
	if far:
		Kit.prop(self, A_ARM, f, 0, at, Vector2.LEFT.rotated(rot - turn), 1.0, true)
	else:
		Kit.prop(self, A_ARM, f, 0, at, Vector2.RIGHT.rotated(rot + turn))


## One leg, hung on the hip `h`. A foot on the floor is where the floor has it: the leg reaches for it. A knee held up goes out at his side.
func _leg(front: bool, h: Vector2, rot: float, u: float, flies: bool) -> void:
	var f := 0
	var foot := Vector2(HOME if front else -HOME, 0.0)
	if _knee > 0.06 and front == _knee_f and not preview:
		var up := 25.0 * _knee
		if _knee > 0.36:
			# (half way it is another drawing, turned down a little)
			var top := _knee > 0.72
			var side := Vector2.RIGHT if front else Vector2.LEFT
			var turn := (0.34 * (1.0 - _knee) if top else 0.5 * (0.72 - _knee)) * (1.0 if front else -1.0)
			Kit.prop(self, A_LEG, 2 if top else 3, 0, Vector2(h.x, -HIP + (9.0 if top else 7.0) - up), side.rotated(rot * 0.6 + turn), 1.0, not front)
			return
		f = 1
		foot = Vector2(foot.x + (7.0 if front else -7.0) * _knee / 0.36, -up)
	elif flies:
		foot = h + Vector2(0.0, HIP + 1.0)
	elif not preview:
		var i := (1 if front else 0) if Kit.side > 0.0 else (0 if front else 1)
		var v := _ft[i] - position
		# (a step up or down the sheet is drawn half as long as it is: these legs are as short as that)
		foot = Vector2(v.x / (face_w() * draw_scale), v.y / draw_scale * (0.5 if v.y > 0.0 else 0.22))
		if i == _free and u < 1.0:
			# lifted late, carried, dropped
			var up := smoothstep(0.02, 0.42, u) * (1.0 - smoothstep(0.7, 1.0, u))
			foot.y -= 9.5 * up
			f = 1 if up > 0.3 else 0
		var dx := foot.x - h.x
		if dx > 9.0:
			f = 4
		elif dx < -6.0:
			f = 5
	var p := SOLE[f]
	var tall := clampf((foot.y - h.y) / p.y, 0.45, 1.7)
	var lean := -(foot.x - h.x - p.x) / (p.y * tall)
	var ax := Vector2(Kit.PIC, 0.0)
	var ay := Vector2(-lean * Kit.PIC * tall, Kit.PIC * tall)
	Brush.stamp(self, A_LEG, f, 0, h, ax, ay, Kit.line if Kit.solid else Kit.shade, Brush.FLAT if Kit.solid else Brush.FOE)


## Where his feet are on the floor. Walking, one stands where it stands while the other is carried to the place where the body will want it
## a step later; standing, a foot that is not under him is put right, one after the other.
func _feet(walks: bool, flies: bool, dt: float) -> void:
	var k := draw_scale
	var apart := lerpf(HOME, 4.0, _side_on) * k
	var home_l := position + Vector2(-apart, 0.0)
	var home_r := position + Vector2(apart, 0.0)
	if flies or _ft_n == -999 or _ft[0].distance_squared_to(home_l) > 3600.0 * k * k or _ft[1].distance_squared_to(home_r) > 3600.0 * k * k:
		_ft[0] = home_l
		_ft[1] = home_r
		_free = -1
		_ft_n = -998
		return
	if walks:
		var at := _tramp if posted else _step
		var n := int(floorf(at))
		var u := fposmod(at, 1.0)
		if n != _ft_n:
			_u0 = u if _ft_n < 0 else 0.0          # (knocked out of it, he goes on in the middle)
			_ft_n = n
			_free = 1 if (n % 2 == 0) == (Kit.side > 0.0) else 0
			_lift_from = _ft[_free]
		var half := (_stride * 0.5).limit_length(REACH_MOST * k)
		var left := _stride * ((1.0 - u) if _even else (1.0 + cos(u * PI)) * 0.5)
		var goal := (home_r if _free == 1 else home_l) + left + half
		_ft[_free] = _lift_from.lerp(goal, smoothstep(0.06, 0.92, (u - _u0) / maxf(1.0 - _u0, 0.2)))
		var o := 1 - _free
		var off := _ft[o] - (home_r if o == 1 else home_l)
		if off.length_squared() > (REACH_MOST * k + 5.0) * (REACH_MOST * k + 5.0):
			_ft[o] = (home_r if o == 1 else home_l) + off.limit_length(REACH_MOST * k + 5.0)
		return
	_ft_n = -998
	for i in 2:
		var home := home_r if i == 1 else home_l
		var off := _ft[i] - home
		if i == _free or (_free < 0 and off.length_squared() > 12.0 * k * k):
			_free = i
			_ft[i] = home + off * exp(-24.0 * dt)
			if off.length_squared() < 0.6 * k:
				_free = -1


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_hold_t", &"_step", &"_pace"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at"]          # moments
const KEPT_P: Array[StringName] = []          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)


## Between his two stamps he owes the second one.
func mid_attack() -> bool:
	return super.mid_attack() or state == &"lift" or state == &"second"
