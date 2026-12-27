extends Enemy
## 윗집쿵쾅이 (drummer, round 12) — the man from the flat upstairs. Skill tested: a RHYTHM, out and back in.
## He does not walk, he thuds: every step comes down on the floor. Close to the hero he plants himself and
## stamps twice, always the same bar of music:
##   쿵   his back foot: the whole circle round him (r 125)            → walk OUT of it
##   쾅   his front foot, a beat (0.75 s) later: the ring round that circle, its middle is safe → walk back IN to him
## Then he scratches his belly for 1.1 s, and whoever followed the beat stands right in front of him.
## The second warning comes up on the frame the first one fires. It asks the law once more on its own (others may have
## put something down meanwhile): no way out = he holds the foot in the air, and after HOLD seconds he just puts it down.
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
	if d <= REACH and G.t >= _next_at and not world.player.dead and want_token():
		face_player()
		_tele = warn_circle(position, FIRST_R, FIRST_WIND, dmg, {"heavy": true, "knock": KNOCK, "then": _first})
		set_state(&"first")
		return
	# he comes on, foot by foot; near enough and not his turn he trudges round the hero, thudding
	var v := to_player()
	if d > WAIT_RING + 14.0:
		intent = &"close"
	else:
		var n := v / d if d > 1.0 else Vector2(facing, 0.0)
		var mv := ring_move(WAIT_RING)
		v = mv if mv != Vector2.ZERO else Vector2(-n.y, n.x) * _pace * 0.6
		intent = &"flank"
	_thud_along(dt, v.limit_length(1.0) if intent == &"flank" else v.normalized())
	face_player()


## One stride of his: the ground goes by while the foot is in the air, and stands still when it comes down.
func _thud_along(dt: float, way: Vector2) -> void:
	var was := _step
	var u := fposmod(_step, 1.0)
	_step += dt / STEP_T
	var from := position
	position = Mx.clamp_to_rect(position + way * move_speed() * sin(u * PI) * PI * 0.5 * dt, Cfg.ARENA, Cfg.ARENA_PAD)
	if intent == &"flank" and way.length_squared() > 0.1 and position.distance_squared_to(from) < 0.0004 and u > 0.3 and u < 0.7:
		_pace = -_pace                          # the wall: the other way round
	separate(dt)
	_moving = true
	if floorf(_step) != floorf(was):
		_thud()


func _thud() -> void:
	pop_squash(1.09, 0.9)
	if world.on_screen(position, -20.0):
		G.fx.dust(position + Vector2(_foot_x() * float(facing) * draw_scale, 2.0), 2, 60.0)
		Sfx.play(&"jump_land", 0.16, 0.5)


## The x of the foot that has just come down (figure space).
func _foot_x() -> float:
	return -11.0 if int(floorf(_step)) % 2 == 0 else 12.0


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
	if stun_t > 0.0:
		_drop()


## Knocked out of it: the bar is over, he starts a new one later.
func _drop() -> void:
	if _tele != null:
		_tele = null
		_next_at = maxf(_next_at, G.t + 0.7)


func on_march(dt: float, _px: float) -> void:
	z = 0.0
	var was := _step
	_step += dt / (STEP_T * 0.8)
	_moving = true
	if floorf(_step) != floorf(was):
		_thud()


func _stamp_fx(r: float, loud: float, pitch: float, foot: float) -> void:
	pop_squash(1.24, 0.78)
	var at := position + Vector2(foot * float(facing) * draw_scale, 0.0)
	G.fx.dust(at, 7, 190.0)
	G.fx.ring(position, 18.0, r, 0.2, Pal.DARK, 6.0, 1.0)
	G.fx.shake(0.2)
	Sfx.play(&"boss_slam", loud, pitch)


# ======== LOOK ========
# The trunk is one picture; his two legs and his two arms are pictures of their own, hung on it, so that a foot
# really stands on the ground while the pear above it rocks over it.
#   walk     the weight goes from foot to foot, the free one a hand's breadth up, the belly comes after
#   stamps   the knee goes up slowly to the belly, he balances with his arms, it trembles there … and it is down
#   scratch  one hand on the belly, up and down; the undershirt does not mind
# His face never changes: he does not know that anybody lives downstairs.

static var A_BODY := Brush.art(&"foes", &"drummer")
static var A_LEG := Brush.art(&"foes", &"drummer_leg")
static var A_ARM := Brush.art(&"foes", &"drummer_arm")


func draw_body() -> void:
	Kit.begin(self)
	var act := Kit.breathe(0.02, 2.1)
	var rock := 0.0                  # the trunk turned over the foot that stands (radians)
	var up_b := 0.0                  # how high the back / the front foot is, px
	var up_f := 0.0
	var bob := 0.0
	var arm := 0
	var swing := sin(G.t * 2.1 + Kit.phase) * 0.05
	var live := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	if live:
		match state:
			&"first", &"second":
				var w := _tele.frac() if _tele != null else 1.0
				# up in the first half, held trembling, down in the last twentieth
				var k := Mx.ease(Mx.E.OUT_CUBIC, w / 0.55) * (1.0 - smoothstep(0.94, 1.0, w))
				var tremble := sin(st * 62.0) * 0.9 * smoothstep(0.55, 0.9, w)
				if state == &"first":
					up_b = 29.0 * k + tremble
					rock = 0.17 * k
				else:
					up_f = 29.0 * k + tremble
					rock = -0.17 * k
				bob = -3.0 * k
				act *= Kit.stretch(0.08 * k)
				arm = 3 if k > 0.3 else 0
				swing = 0.0
			&"lift":
				up_f = 16.0
				rock = -0.08
				arm = 3
			&"scratch":
				arm = 1 + int(G.t * 9.0) % 2
				act *= Kit.stretch(0.03 * sin(G.t * 28.0))
				rock = -0.05
			_:
				if _moving or (posted and arrival == &"walk"):
					var u := fposmod(_step, 1.0)
					var h := sin(u * PI)
					if int(floorf(_step)) % 2 == 0:
						up_f = 11.0 * h
						rock = -0.11 * h
					else:
						up_b = 11.0 * h
						rock = 0.11 * h
					bob = -2.0 * h
					swing = rock * 1.8
	elif stagger_t > 0.0 and dying_t < 0.0:
		rock = clampf(push.x * facing / 2600.0, -0.2, 0.2)
		arm = 3
	var s := Kit.sq * act
	var base := Vector2(0.0, bob)
	# the far arm hangs behind the pear, the legs under it
	Kit.prop(self, A_ARM, 3 if arm == 3 else 0, 0, _pt(base, s, rock, 15.0, -55.0), Vector2.LEFT.rotated(rock - swing), 1.0, true)
	_leg(_pt(base, s, rock, -11.5, -HIP), up_b, rock)
	_leg(_pt(base, s, rock, 12.0, -HIP), up_f, rock)
	Kit.pic(self, A_BODY, 0, Kit.boil(3), base, act, 0.0, rock)
	Kit.eyes_on(self, 4.4, -76.2, 8.4, 3.9, Kit.Eye.SLEEPY, Kit.CALM if Kit.mood == Kit.ANGRY else Kit.AUTO)
	Kit.prop(self, A_ARM, arm, 0, _pt(base, s, rock, -16.0, -55.0), Vector2.RIGHT.rotated(rock + swing))


## A point of the trunk in figure space, before the trunk itself is drawn.
static func _pt(base: Vector2, s: Vector2, rot: float, x: float, y: float) -> Vector2:
	return base + Vector2(x * s.x, y * s.y).rotated(rot)


## A leg hung on the hip `h`. The one that stands stays upright on the ground; the free one swings a hand's breadth over
## it, and for a stamp the knee goes out at his side with the slipper up in the air, where everybody can see it.
func _leg(h: Vector2, up: float, rock: float) -> void:
	if up > 13.0:
		var side := Vector2.LEFT if h.x < 0.0 else Vector2.RIGHT
		Kit.prop(self, A_LEG, 2, 0, Vector2(h.x, -HIP - up + 13.0), side.rotated(rock * 0.6), 1.0, h.x < 0.0)
	else:
		Kit.prop(self, A_LEG, 1 if up > 5.0 else 0, 0, Vector2(h.x, -HIP - up), Vector2.RIGHT.rotated(rock * 0.5))
