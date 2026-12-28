extends Enemy
## 씨름꾼 (sumo, round 21; also the leader 천하장사) — a mountain with a belt. Skill tested: never stand right in front
## of him, and hit him when he has missed.
## He comes on in low wide slides, one foot after the other, and nothing pushes him off his line; a hero who runs he heads off
## (Enemy.way_in), and he starts when the hero will be there as it comes down (Enemy.mark). Two attacks:
##   잡기   the hero close: a short fat fan in front of him (r 116). Missed: he stands bent over, hands on his knees, for
##          1.2 s, and only then blows shove him about → step out sideways or backward, come back, hit.
##          Got him: he lifts the hero over his head (HOLD) and throws him across the court, to a clear place at most
##          THROW px away. That costs the hero the blow of the grab and LOST seconds, and nothing else: he cannot be
##          hurt from the grab until a moment after he has landed on his feet. After a throw nobody grabs him for a while.
##   시코   the hero keeps just out of his hands (or has just been thrown): one leg goes up, and comes down: the circle
##          on himself, r 150 → walk out, he needs a moment to find his balance.
## The hero is only ever LENT to him: `_held` is let go by _let_go() on a stun, a stare, a flinch, his death, the hero's
## death, a cut scene or a lure; and should he be taken off the court without a word, gravity and the hero's own stun
## clock (never longer than what is left of the hold) put the hero back on his feet without him.

const GRAB := 0
const STOMP := 1

const GRAB_R := 116.0
const GRAB_HALF := 50.0
const GRAB_WIND := 0.7
const GRAB_NEAR := 98.0          # he reaches for a hero this close
const HOLD := 0.36
const LIFT := 0.13               # ... of it on the way up
const FLIGHT := 0.4
const LOST := HOLD + FLIGHT      # all the hero can lose of his own will: 0.76 s
const SAFE_AFTER := 0.45         # nothing hurts him for this long after he has landed
const THROW: Array[float] = [270.0, 215.0, 160.0]     # the farthest clear place wins
const WALL := 74.0               # no landing closer to the border
const FREE := 6.0                # a hero who has been thrown is left alone by every wrestler's hands this long
const HANDS := 84.0              # height of his palms (x draw_scale)

const STOMP_R := 150.0
const STOMP_WIND := 0.95
const STOMP_NEAR := 172.0
const STOMP_DMG := 0.85          # share of `dmg`
const STOMP_KNOCK := 48.0
const STALL := 1.1               # so long he puts up with a hero just out of his reach

const SPENT := 1.2               # after a missed grab
const AFTER_STOMP := 0.75
const AFTER_THROW := 0.8
const BETWEEN := 1.5             # end of a recovery → earliest next wind-up (x Tune.tempo)
const STOP_DIST := 72.0
const SLIDE_T := 0.62            # one low step
const SLAP_FOR := 0.88           # waiting: two slaps, then a step round him
const FAR := 230.0               # the hero farther than this: longer slides
const STUN_MUL := 0.6

var rest_until: float = 0.0
var _rest_of: StringName = &""   # what he is resting from: &"grab" (spent), &"stomp", &"throw"
var _next: int = GRAB            # the attack he asks the director for
var _next_at: float = 0.0
var _near_t: float = 0.0         # seconds the hero has been close, but not close enough
var _tele: Telegraph = null
var _aim: Vector2 = Vector2.RIGHT
var _walk: float = 0.0          # his walk, in steps
var _moving: bool = false
var _held: Player = null
var _from: Vector2               # where the hero was taken / where the flight began
var _to: Vector2                 # where it ends
var _slap_n: int = -1
var _threw: bool = false         # his last attack was a throw: the next one is the stamp


func setup() -> void:
	radius = 38.0
	body_h = 80.0
	armor = true                 # never flinches, never slides ... but see `spent`
	poise = true


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			if G.t < rest_until:
				set_state(&"rest")
				return
			armor = true
			_think_idle(dt)
		&"grab_wind", &"stomp_wind":
			if _tele == null or _tele.cancelled:
				_tele = null                      # the warning was taken away (the hero died, the round ended)
				release_token()
				set_state(&"idle")
		&"hold":
			_think_hold()
		&"throw":
			_think_throw()
		&"rest":
			if G.t >= rest_until:
				armor = true
				_near_t = 0.0
				_next_at = G.t + tempo(BETWEEN)
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	var p := world.player
	var d := dist_to_player()
	_near_t = _near_t + dt if d <= STOMP_NEAR else maxf(_near_t - dt, 0.0)
	if G.t >= _next_at and not p.dead:
		if position.distance_to(mark(wind_of(GRAB_WIND))) <= GRAB_NEAR and _may_grab(p):
			_next = GRAB
			if want_token():
				_start_grab()
				return
		elif (d <= STOMP_NEAR and (_near_t >= STALL or d <= GRAB_NEAR)) \
				or (on_the_run() and position.distance_to(mark(wind_of(STOMP_WIND))) <= STOMP_R * 0.8):
			_next = STOMP
			if want_token():
				_start_stomp()
				return
	# low, wide, slow, straight at him
	var v := to_player()
	if d > STOP_DIST + 8.0 and (d > GRAB_NEAR or G.t >= _next_at - 0.4):
		intent = &"close"
		_slide_along(dt, (way_in(STOP_DIST) - position).normalized(), 1.55 if d > FAR else 1.0, d - STOP_DIST)
	elif fposmod(st, SLAP_FOR + SLIDE_T) >= SLAP_FOR and d > 1.0:
		# between two slaps he goes round him, one slide at a time, looking for a hold
		intent = &"flank"
		_slide_along(dt, Vector2(-v.y, v.x) / d * (1.0 if seed_id % 2 == 0 else -1.0), 0.8, 99.0)
	else:
		intent = &"wait"
		_slap()
	face_player()


## Nobody is grabbed twice in a row, whoever does it.
func _may_grab(p: Player) -> bool:
	return not _threw and G.t >= float(p.vars.get(&"sumo_free", -99.0)) and not p.input_locked


## One slide: the ground goes by while the foot is on its way, and he sinks into it when it is down.
func _slide_along(dt: float, way: Vector2, k: float, most: float) -> void:
	var was := _walk
	var u := fposmod(_walk, 1.0)
	_walk += dt / SLIDE_T
	_stride = way * minf(move_speed() * k * SLIDE_T, maxf(most, 0.0) * 2.0)
	_even = false
	position = Mx.clamp_to_rect(position + way * minf(move_speed() * k * sin(u * PI) * PI * 0.5 * dt, maxf(most, 0.0)), Cfg.ARENA, Cfg.ARENA_PAD)
	_moving = true
	if floorf(_walk) != floorf(was):
		pop_squash(1.06, 0.93)
		if world.on_screen(position, -30.0):
			G.fx.foe_dust((_ft[_free] if _free >= 0 else position) + Vector2(0.0, 2.0), 2, 70.0)
			Sfx.play(&"jump_land", 0.2, 0.5)


## Waiting, he slaps his thighs.
func _slap() -> void:
	_walk = floorf(_walk)
	var n := int(fposmod(st, SLAP_FOR + SLIDE_T) / 0.44)
	if n != _slap_n:
		_slap_n = n
		if n > 0 and world.on_screen(position, -30.0):
			pop_squash(1.05, 0.95)
			Sfx.play(&"jump_land", 0.14, 1.25)


func plan(c: Telegraph) -> bool:
	c.pos = position
	if _next == GRAB:
		var v := mark(wind_of(GRAB_WIND)) - position
		c.shape = Telegraph.Shape.SECTOR
		c.r = GRAB_R
		c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
		c.half = deg_to_rad(GRAB_HALF)
		c.dur = GRAB_WIND * windup_mul()
	else:
		c.r = STOMP_R
		c.dur = STOMP_WIND * windup_mul()
	return true


func bid_bonus() -> float:
	return 1.5


# --- the grab ---------------------------------------------------------------------------------------------

func _start_grab() -> void:
	var v := mark(wind_of(GRAB_WIND)) - position
	_aim = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	face_to(v.x)
	_tele = warn_sector(position, GRAB_R, _aim, GRAB_HALF, GRAB_WIND, dmg, {"heavy": true, "knock": 0.0, "then": _grabbed})
	set_state(&"grab_wind")


func _grabbed(landed: bool) -> void:
	_tele = null
	release_token()
	Sfx.play(&"swing_heavy", 0.6, 0.7)
	G.fx.foe_dust(position + _aim * 40.0, 4, 130.0, _aim)
	var p := world.player
	if landed and not world.fooled and not p.dead and not p.acting() and not p.is_armored() and not p.input_locked and G.t >= p.held_until():
		_take(p)
	else:
		_rest(&"grab", SPENT)


func _take(p: Player) -> void:
	_held = p
	_threw = true
	_from = p.position
	_to = _clear_place()
	p.vars[&"sumo_free"] = G.t + LOST + FREE
	p.stun_t = HOLD + 0.03
	p.set_invuln(LOST + SAFE_AFTER)
	p.push = Vector2.ZERO
	p.vel = Vector2.ZERO
	p.off_owner(&"sumo")
	p.on(&"pose", _limp, &"sumo")
	_up_at = G.t
	_fly_at = -1.0
	_up_until = G.t + HOLD + 0.05
	armor_until = maxf(armor_until, G.t + LOST + 0.1)
	set_state(&"hold")
	Sfx.play(&"enemy_leap", 0.5, 0.6)


## Up over his head, and there he lies on two big hands for a moment.
func _think_hold() -> void:
	if not _can_carry():
		_let_go()
		_rest(&"throw", AFTER_THROW)
		return
	var p := _held
	if _to.x != position.x:
		facing = 1 if _to.x > position.x else -1
	var u := Mx.ease(Mx.E.OUT_CUBIC, clampf(st / LIFT, 0.0, 1.0))
	# (one px in front of him, so that he is drawn before the wrestler and not behind him)
	p.position = _from.lerp(position + Vector2(0.0, 1.0), u)
	p.z = HANDS * draw_scale * u + 3.0 * sin(st * 30.0) * u
	p.vz = 0.0
	p.push = Vector2.ZERO
	p.facing = -facing           # his head points the way he is going to go
	if st < HOLD:
		return
	_to = _clear_place()         # (things have moved meanwhile)
	if _to.x != position.x:
		facing = 1 if _to.x > position.x else -1
		p.facing = -facing
	_from = position
	p.stun_t = FLIGHT
	_fly_at = G.t
	_up_until = G.t + FLIGHT
	set_state(&"throw")
	pop_squash(0.86, 1.18)
	Sfx.play(&"swing_heavy", 0.7, 1.0)
	G.fx.foe_dust(position, 5, 150.0, Vector2(facing, 0.0))


func _think_throw() -> void:
	if not _can_carry():
		_let_go()
		_rest(&"throw", AFTER_THROW)
		return
	var p := _held
	var u := clampf(st / FLIGHT, 0.0, 1.0)
	p.position = _from.lerp(_to, u)
	p.z = maxf(HANDS * draw_scale * (1.0 - u) + 4.0 * 46.0 * u * (1.0 - u), 0.6)
	p.vz = 0.0
	p.push = Vector2.ZERO
	if u < 1.0:
		return
	p.z = 0.0
	p.stun_t = 0.0
	p.pop_squash(1.22, 0.8)
	G.fx.foe_dust(p.position, 6, 150.0)
	Sfx.play(&"jump_land", 0.6, 0.8)
	_let_go()
	_rest(&"throw", AFTER_THROW)


func _can_carry() -> bool:
	return _held != null and is_instance_valid(_held) and not _held.dead and not _held.input_locked and not world.fooled


## However it ends: his hands are off the hero, who falls on his feet (z) and can move again at once.
func _let_go() -> void:
	var p := _held
	_held = null
	if p == null or not is_instance_valid(p):
		return
	_up_until = -1.0
	p.off_owner(&"sumo")
	p.stun_t = minf(p.stun_t, 0.1)
	p._grav_k = 1.0
	if p.z > 0.0 and p.vz == 0.0:
		p.vz = -60.0


## Where he throws: the farthest place that is clear of the border and of every warning and puddle, rather ahead of
## him than behind, rather toward the open middle. Nowhere clear: he sets the hero down in front of his feet.
func _clear_place() -> Vector2:
	var court := Cfg.ARENA.grow(-WALL)
	for far: float in THROW:
		var best := Vector2.INF
		var top := -INF
		for i in 16:
			var dir := Vector2.from_angle(TAU * float(i) / 16.0)
			var at := position + dir * far
			if not court.has_point(at) or not _clear(at):
				continue
			var score := dir.x * float(facing) * 60.0 - at.distance_to(court.get_center()) * 0.25
			if score > top:
				top = score
				best = at
		if top > -INF:
			return best
	return Mx.clamp_to_rect(position + Vector2(66.0 * float(facing), 6.0), Cfg.ARENA, Cfg.ARENA_PAD)


func _clear(at: Vector2) -> bool:
	for t in world.telegraphs:
		if not t.cancelled and not t.fired and t.contains(at, Cfg.PLAYER_RADIUS * 2.0 + 24.0):
			return false
	for pool in world.pools:
		if at.distance_to(pool.pos) < float(pool.r) + Cfg.PLAYER_RADIUS + 12.0:
			return false
	return true


# --- the stamp --------------------------------------------------------------------------------------------

func _start_stomp() -> void:
	face_player()
	_tele = warn_circle(position, STOMP_R, STOMP_WIND, dmg * STOMP_DMG, {"heavy": true, "knock": STOMP_KNOCK, "then": _stomped})
	set_state(&"stomp_wind")


func _stomped(_landed: bool) -> void:
	_tele = null
	_threw = false
	release_token()
	_rest(&"stomp", AFTER_STOMP)
	pop_squash(1.26, 0.76)
	G.fx.foe_dust(position + Vector2(38.0 * float(facing) * draw_scale, 0.0), 9, 220.0)
	G.fx.ring(position, 24.0, STOMP_R, 0.22, Pal.ENEMY, 7.0, 1.0)
	G.fx.shake(0.26)
	Sfx.play(&"boss_slam", 0.75, 0.9)


func _rest(of: StringName, sec: float) -> void:
	_rest_of = of
	rest_until = G.t + sec
	armor = of != &"grab"        # bent over like that he can be shoved about
	if of == &"grab":
		armor_until = minf(armor_until, G.t)
	set_state(&"rest")


# --- how it can end early ---------------------------------------------------------------------------------

func on_flinch() -> void:
	_broken()


func stun(sec: float) -> void:
	super.stun(sec if leads() else sec * STUN_MUL)      # (a leader is hard enough to stun as it is)
	if stun_t > 0.0 and telegraphs.is_empty():      # (else it did not break him: Enemy.firm)
		_broken()


func firm() -> bool:
	return true


func stare(sec: float) -> void:
	super.stare(sec)
	if G.t < stare_until:
		_broken()


## Knocked out of what he was doing: he starts again from the beginning, and not at once.
func _broken() -> void:
	if _held != null or _tele != null:
		_next_at = maxf(_next_at, G.t + 1.0)
	_tele = null
	_let_go()


func on_death(_h: Hit) -> void:
	_let_go()
	Sfx.play(&"kill_big", 0.6, 0.9)


func on_march(dt: float, px: float) -> void:
	# in a hurry: short quick slides, as many as the ground asks for, and every second one of them is heard
	_walk += dt / (SLIDE_T * 0.8)
	var was := _tramp
	_tramp += px / (50.0 * draw_scale)
	_stride = (post - position).normalized() * 50.0 * draw_scale
	_even = true
	_moving = true
	if floorf(_tramp * 0.5) != floorf(was * 0.5) and world.on_screen(position, -30.0):
		pop_squash(1.06, 0.93)
		Sfx.play(&"jump_land", 0.16, 0.5)


# --- the hero in his hands (a hook on the hero's finished pose; static, so it needs no wrestler to be there) ------------

static var _up_at: float = 0.0
static var _fly_at: float = -1.0
static var _up_until: float = -1.0
static var LYING: PackedFloat32Array = Rig.pose({
	"rot": -90, "torso": 6, "spine": -26, "head": -20, "armF": 150, "elbowF": 24, "armB": 110, "elbowB": 40,
	"legF": -12, "kneeF": 34, "legB": 26, "kneeB": 20, "rootY": 40.5, "air": 1,
})


## On his back on two palms, kicking; then head over heels, once, and down on his feet.
static func _limp(out: PackedFloat32Array) -> bool:
	if G.t >= _up_until:
		return false
	var k := clampf((G.t - _up_at) / LIFT, 0.0, 1.0)
	var fly := clampf((G.t - _fly_at) / FLIGHT, 0.0, 1.0) if _fly_at >= 0.0 else 0.0
	Rig.blend(out, out, LYING, k)
	var kick := sin(G.t * 34.0) * k
	out[Rig.LEG_F] += 24.0 * kick
	out[Rig.LEG_B] -= 24.0 * kick
	out[Rig.ARM_F] += 22.0 * kick
	out[Rig.ARM_B] -= 22.0 * kick
	if fly > 0.0:
		out[Rig.ROT] = lerpf(-90.0, -360.0, fly)
		out[Rig.ROOT_Y] = lerpf(40.5, 0.0, smoothstep(0.3, 1.0, fly))
		out[Rig.KNEE_F] += 50.0 * sin(fly * PI)
		out[Rig.KNEE_B] += 60.0 * sin(fly * PI)
	return true


# ======== LOOK ========
# A trunk, a head, two legs, two arms; a whole picture only where he throws himself forward, and where he is out of breath.
#   slides   one foot stands on the floor, the other one is pushed over it, never lifted: wide and low, then drawn together and high. First his
#            weight goes over to the foot that stays; the belly arrives after the foot, his head after the belly
#   waits    slaps: a hand up, slowly, and down on the thigh, and the whole mountain shivers
#   grab     away from the hero first: hands off the knees, back, down, arms wide open, trembling ... and he throws himself forward
#   holds    straight up, both palms under the hero; leans back; and throws
#   stamps   a dip, all of him over one leg, the other one comes up at his side by way of the knee, and there he stands, swaying, the leg creeping higher;
#            down in three pictures; the belly is still going when everything else has stopped
#   spent    bent over, hands on his knees; a gasp, a long breath, a gasp; then he pushes himself up
#   struck   he does not give way. The fat does.
# His eyes are drawings too, on the pages of his head.

static var A_BODY := Brush.art(&"foes", &"sumo")
static var A_HEAD := Brush.art(&"foes", &"sumo_head")
static var A_EYES := Brush.art(&"foes", &"sumo_eyes")
static var A_LEG := Brush.art(&"foes", &"sumo_leg")
static var A_ARM := Brush.art(&"foes", &"sumo_arm")
static var A_GRAB := Brush.art(&"foes", &"sumo_grab")
static var A_SPENT := Brush.art(&"foes", &"sumo_spent")

enum Face { PLAIN, SHUT, CROSS, OUCH, ROAR, PUFF }

const HOME := 40.5               # px his feet stand from his middle
const REACH_MOST := 23.0         # ... and the longest half slide these legs can do
const HIP := Vector2(14.1, -29.9)
const SHOULDER := Vector2(25.0, -46.0)
const NECK := Vector2(3.5, -50.2)
const SOLE := Vector2(26.4, 29.9)          # the drawings of the leg, from the hip: under the foot (of the one for a wide slide: ...
const SOLE_FAR := 47.0                     # ... so much farther out),
const GRIP: Array[Vector2] = [Vector2(24.9, 3.3), Vector2(20.0, -12.0), Vector2(20.0, -17.0), Vector2(33.0, 1.0)]      # and where his hand rests on it
const ON_KNEE := 0.94            # the angle of an arm whose hand is on the knee (0 = level, minus = up)
const WIDE := -0.283
const OVERHEAD := -1.373
const ARM := 24.0                # shoulder to palm

# (each: x = where it is, y = how fast it goes; _swing)
var _rock := Vector2.ZERO        # the trunk over his feet, radians
var _fat := Vector2.ZERO         # the trunk, taller than it is (minus: flat)
var _nod := Vector2.ZERO         # his head, radians
var _sink := Vector2.ZERO        # ... and how deep it sits between the shoulders, px
var _arm_n := Vector2(ON_KNEE, 0.0)        # the arm on the side he looks to, the other one
var _arm_f := Vector2(ON_KNEE, 0.0)
var _leg_up: float = 0.0         # how far the leg is up, 0 ... 1
var _ft := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])      # his feet on the floor (world): the left one of the picture, the right one
var _lift_from := Vector2.ZERO   # where the one on its way was
var _free: int = -1              # which of them that is
var _u0: float = 0.0
var _ft_n: int = -999            # the slide they know
var _stride := Vector2.ZERO      # the ground one slide covers
var _even: bool = false          # ... at one pace (he marches in)
var _tramp: float = 0.0          # his slides while he marches in
var _hurt_seen: float = -9.0
var _was: StringName = &""       # the state he was drawn in last
var _whole: bool = false         # ... as one of the whole pictures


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
	var alive := not preview and dying_t < 0.0
	var live := alive and stun_t <= 0.0 and stagger_t <= 0.0
	var resting := not preview and G.t < rest_until and (state == &"rest" or state == &"idle")
	var walks := live and (arrival == &"walk" if posted else _moving)
	var face := Face.PLAIN
	match Kit.mood:
		Kit.OUCH: face = Face.OUCH
		Kit.SHUT: face = Face.SHUT
		Kit.ANGRY: face = Face.CROSS
		_: face = Face.SHUT if Kit.blink else Face.PLAIN
	if not preview:
		_feet(walks, z > 1.0, dt)
	# the whole pictures
	var w := _tele.frac() if _tele != null else 1.0
	if resting and _rest_of == &"grab":          # (whatever shakes or stuns him meanwhile: he stays down there)
		var since := SPENT - (rest_until - G.t)
		_whole = true
		if since < 0.24:
			_draw_lunge(since, 1.0, true)
		else:
			_draw_spent(since - 0.24, rest_until - G.t, face)
		return
	if live and (state == &"throw" or (state == &"grab_wind" and w > 0.93) or (resting and _rest_of == &"throw" and st < 0.2)):
		_whole = true
		_draw_lunge(0.0 if state == &"grab_wind" else (st if state == &"throw" else st + FLIGHT), w if state == &"grab_wind" else 1.0, false)
		return
	# --- what the trunk, his head and his arms want to do
	var near := _foot(true)
	var far := _foot(false)
	var base := Vector2((near.x + far.x) * 0.24, clampf((near.x - far.x - HOME * 2.0) * 0.1, -2.5, 3.5))
	var act := Kit.breathe(0.022, 2.0)
	var rock := 0.0
	var nod := 0.0
	var a_n := ON_KNEE
	var a_f := ON_KNEE
	var quick := 170.0                   # how fast his arms are
	var up := 0.0
	if live and not resting:
		match state:
			&"grab_wind":
				var back := smoothstep(0.0, 0.42, w)
				act *= Kit.crouch(w / 0.45, 0.13)
				rock = -0.15 * back - 0.05 * smoothstep(0.7, 0.92, w)
				base.x -= 8.0 * back - sin(st * 70.0) * 1.2 * smoothstep(0.5, 0.9, w)
				nod = 0.2 * back
				a_n = lerpf(ON_KNEE, -0.32 - 0.2 * w, smoothstep(0.1, 0.5, w))
				a_f = lerpf(ON_KNEE, -0.32 - 0.2 * w, smoothstep(0.04, 0.44, w))
				quick = 260.0
			&"stomp_wind":
				# a dip to the side of the leg that is going to be lifted, and over the other one with all of him
				var over := smoothstep(0.1, 0.36, w)
				var down := clampf((w - 0.92) / 0.08, 0.0, 1.0)
				var held := smoothstep(0.42, 0.6, w)
				var tip := sin((st - 0.4) * 6.4 + Kit.phase) * held * (0.5 + 0.8 * w)
				up = (smoothstep(0.15, 0.56, w) + 0.1 * smoothstep(0.56, 0.9, w)) * (1.0 - down * down)
				act *= Kit.crouch(sin(clampf(w / 0.2, 0.0, 1.0) * PI), 0.08) * Kit.stretch(0.06 * over * (1.0 - down))
				rock = 0.08 * sin(clampf(w / 0.16, 0.0, 1.0) * PI) - (0.17 * over + 0.03 * tip) * (1.0 - down) + 0.05 * down
				base.x += (-19.0 * over - 1.6 * tip) * (1.0 - down * down) + sin(st * 64.0) * 0.8 * smoothstep(0.62, 0.9, w)
				nod = -rock * 0.8
				a_f = lerpf(ON_KNEE, -0.2 + 0.24 * tip, smoothstep(0.12, 0.45, w))
				if down > 0.0:
					face = Face.ROAR
			&"hold":
				act *= Kit.stretch(-0.13 * (1.0 - smoothstep(0.0, 0.07, st)) + 0.1 * smoothstep(0.03, LIFT, st))
				base.x += sin(st * 58.0) * 0.8 + 4.0 * smoothstep(0.24, HOLD, st)
				rock = -0.07 * smoothstep(0.24, HOLD, st)
				a_n = OVERHEAD
				a_f = OVERHEAD
				quick = 900.0
				face = Face.ROAR
			_:
				if _free >= 0 and walks:
					# (s: which side the sliding foot is on)
					var u := fposmod(_tramp if posted else _walk, 1.0)
					var s := 1.0 if (_free == 1) == (Kit.side > 0.0) else -1.0
					rock = s * (0.1 * sin(clampf((u - 0.2) / 0.8, 0.0, 1.0) * PI) - 0.07 * sin(clampf(u / 0.32, 0.0, 1.0) * PI)) + 0.03
					nod = -rock * 0.7
					var push := 0.5 * sin(clampf(u * 1.15, 0.0, 1.0) * PI)
					if s > 0.0:
						a_n -= push
					else:
						a_f -= push
				elif intent == &"wait" and not posted:
					var b := fposmod(st, SLAP_FOR + SLIDE_T) / 0.44
					var hand := _slap_arm(fposmod(b, 1.0))
					quick = 480.0
					if b >= 1.0:
						a_n = hand
					else:
						a_f = hand
					rock = 0.05 * (ON_KNEE - hand) * (-1.0 if b >= 1.0 else 1.0)
				else:
					# he stands: his weight on one leg, for a while, then on the other; now and then a slap
					var over := clampf(sin(Kit.t * 1.35 + Kit.phase * 3.0) * 1.7, -1.0, 1.0)
					if not preview:
						base.x += 7.5 * over
						base.y += 1.5 * absf(over)
						rock = 0.075 * over
						nod = -0.13 * over
						act = Kit.breathe(0.032, 2.3)
						var c := fposmod(Kit.t + Kit.phase * 2.0, 5.2 + float(seed_id % 5) * 0.7)
						if c < 0.5:
							a_n = _slap_arm(c / 0.5)
							quick = 480.0
	elif resting:
		# back in his stance after the stamp, or the throw: he lets his breath go
		act *= Kit.stretch(0.035 * sin(clampf(st / 0.7, 0.0, 1.0) * PI))
		if _rest_of == &"stomp":
			# ... and has to find his balance again
			var over := sin(st * 8.5) * exp(-st * 1.7) * smoothstep(0.05, 0.2, st)
			rock = 0.24 * over
			base.x += 11.0 * over
			nod = -0.3 * over
			if st < 0.3:
				face = Face.ROAR
		elif _rest_of == &"throw":
			# pleased with himself: one on the thigh
			a_n = _slap_arm(clampf((st - 0.3) / 0.44, 0.0, 1.0))
			quick = 480.0
	elif alive and stun_t > 0.0:
		var a := Kit.t * 3.0 + Kit.phase
		rock = 0.1 * sin(a)
		base.x += 5.0 * sin(a)
		nod = 0.32 * sin(a - 1.0)
		a_n = 0.62 + 0.22 * sin(a - 0.8)
		a_f = 0.62 - 0.22 * sin(a - 0.8)
	elif alive:
		rock = Kit.recoil(self, 0.12)
		a_n = 0.3
		a_f = 0.3
	if z > 1.0 and arrival == &"drop":
		a_n = -1.1
		a_f = -1.1
	# --- and what comes of it
	if dt > 0.0:
		if _whole:
			# (out of a whole picture: up from there)
			_rock = Vector2(0.17, 0.0)
			_fat = Vector2(-0.14, 0.0)
			_nod = Vector2(0.4, 0.0)
			_arm_n = Vector2(0.75, 0.0)
			_arm_f = Vector2(0.75, 0.0)
		if state != _was:
			_was = state
			if state == &"rest" and _rest_of == &"stomp":
				_fat.y -= 3.6
				_sink.y += 130.0
				_arm_n.y -= 9.0
				_arm_f.y -= 5.0
		if G.t < hurt_until and hurt_until != _hurt_seen and dying_t < 0.0:
			_hurt_seen = hurt_until
			var d := clampf(hurt_dir.x * Kit.side * 1.4, -1.0, 1.0)
			_rock.y += 1.1 * d
			_nod.y -= 5.5 * d
			_fat.y -= 2.9
		var n0 := _arm_n.x
		var f0 := _arm_f.x
		_rock = _swing(_rock, rock, 150.0, 14.0, dt)
		_fat = _swing(_fat, 0.0, 300.0, 8.0, dt)
		_nod = _swing(_nod, nod, 190.0, 12.0, dt)
		_sink = _swing(_sink, 0.0, 380.0, 14.0, dt)
		_arm_n = _swing(_arm_n, a_n, quick, sqrt(quick) * 1.25, dt)
		_arm_f = _swing(_arm_f, a_f, quick, sqrt(quick) * 1.25, dt)
		if live and quick == 480.0 and ((n0 < 0.72 and _arm_n.x >= 0.72) or (f0 < 0.72 and _arm_f.x >= 0.72)):
			_fat.y -= 1.5                          # 찰싹
			_sink.y += 30.0
		_leg_up = lerpf(_leg_up, up, 1.0 - exp(-60.0 * dt)) if state == &"stomp_wind" else move_toward(_leg_up, 0.0, dt * 8.0)
	_whole = false
	var r := _rock.x if not preview else 0.0
	act *= Kit.stretch(clampf(_fat.x, -0.24, 0.2))
	var s2 := Kit.sq * act
	Kit.free = true
	var g_f := _leg(false, _pt(base, s2, r, -HIP.x, HIP.y), far)
	var g_n := _leg(true, _pt(base, s2, r, HIP.x, HIP.y), near) if _leg_up < 0.24 else _leg_high(_pt(base, s2, r, HIP.x, HIP.y), r)
	var high := _arm_n.x < -0.9 and _arm_f.x < -0.9
	if high:
		_arm(true, _pt(base, s2, r, SHOULDER.x, SHOULDER.y), r, _arm_n.x, g_n)
		_arm(false, _pt(base, s2, r, -SHOULDER.x, SHOULDER.y), r, _arm_f.x, g_f)
	Kit.free = false
	Kit.pic(self, A_BODY, 0, 0, base, act, 0.0, r)
	Kit.free = true
	_head(face, Kit.on(NECK.x, NECK.y) + Vector2(0.0, clampf(_sink.x, -3.0, 9.0)), r * 0.5 + _nod.x)
	if not high:
		_arm(true, _pt(base, s2, r, SHOULDER.x, SHOULDER.y), r, _arm_n.x, g_n)
		_arm(false, _pt(base, s2, r, -SHOULDER.x, SHOULDER.y), r, _arm_f.x, g_f)
	Kit.free = false


## His head with its eyes.
func _head(face: int, at: Vector2, rot: float) -> void:
	Kit.pic(self, A_HEAD, face, 0, at, Vector2.ONE, 0.0, rot)
	Kit.pic_eyes(self, A_EYES, face)


## The arm of a slap, `b` = 0 ... 1: up slowly, there it hangs a moment, down at once.
static func _slap_arm(b: float) -> float:
	return lerpf(ON_KNEE, -0.42, smoothstep(0.08, 0.56, b) * (1.0 - smoothstep(0.78, 0.9, b)))


## A point of the trunk in figure space, before the trunk itself is drawn.
static func _pt(base: Vector2, s: Vector2, rot: float, x: float, y: float) -> Vector2:
	return base + Vector2((x - Kit.tilt * y) * s.x, y * s.y).rotated(rot)


## Where his foot is in figure space.
func _foot(front: bool) -> Vector2:
	if preview or z > 1.0:
		return Vector2(HOME if front else -HOME, 4.0 if z > 1.0 else 0.0)
	var v := _ft[1 if front == (Kit.side > 0.0) else 0] - position
	# (a slide up or down the sheet is drawn half as long as it is: his legs are as short as that)
	return Vector2(v.x / (face_w() * draw_scale), v.y / draw_scale * 0.5)


## One leg from the hip `h` to the foot: the thigh gets longer, the shin leans. Returns where a hand on its knee would be.
func _leg(front: bool, h: Vector2, foot: Vector2) -> Vector2:
	var m := 1.0 if front else -1.0
	if front and _leg_up > 0.0:
		foot += Vector2(7.0, -14.0) * _leg_up / 0.24
	var d := Vector2((foot.x - h.x) * m, foot.y - h.y)
	var f := 0 if d.x < 36.0 else 3
	var out := SOLE.x if f == 0 else SOLE_FAR
	var ky := clampf(d.y / SOLE.y, 0.35, 1.6)
	var kx := clampf(1.0 + 0.55 * (d.x - out) / out, 0.7, 1.5)
	var lean := -(d.x - out * kx) / (SOLE.y * ky)
	Brush.stamp(self, A_LEG, f, 0, h, Vector2(Kit.PIC * kx * m, 0.0), Vector2(-lean * Kit.PIC * ky * m, Kit.PIC * ky),
			Kit.line if Kit.solid else Kit.shade, Brush.FLAT if Kit.solid else Brush.FOE)
	return h + Vector2((GRIP[f].x * kx - lean * ky * GRIP[f].y) * m, GRIP[f].y * ky)


## The leg in the air: by way of the knee, then out and up.
func _leg_high(h: Vector2, rot: float) -> Vector2:
	var f := 1 if _leg_up < 0.6 else 2
	var turn := rot * 0.4 + (lerpf(0.28, -0.3, (_leg_up - 0.24) / 0.36) if f == 1 else (1.0 - _leg_up) * 1.3)
	Kit.prop(self, A_LEG, f, 0, h, Vector2.RIGHT.rotated(turn))
	return h + GRIP[f].rotated(turn)


## An arm on its shoulder `h`, its palm in the direction `a`. Low enough, it is on the knee (`grip`), wherever that has gone.
func _arm(front: bool, h: Vector2, rot: float, a: float, grip: Vector2) -> void:
	var k := 1.0
	var m := 1.0 if front else -1.0
	var w := smoothstep(0.55, 0.88, a)
	if w > 0.0:
		var v := Vector2((grip.x - h.x) * m, grip.y - h.y)
		a = lerpf(a, v.angle() - rot * m, w)
		k = lerpf(1.0, clampf(v.length() / ARM, 0.8, 1.3), w)
	var f := 0
	var turn := a - ON_KNEE
	if a < -0.95:
		f = 2
		turn = a - OVERHEAD
	elif a < 0.45:
		f = 1
		turn = a - WIDE
	Kit.prop(self, A_ARM, f, 0, h, Vector2(m, 0.0).rotated(rot + turn * m), k, not front)


## Where his feet are on the floor. Sliding, one stands where it stands while the other is pushed to the place where he will want it
## a slide later; standing, a foot that is not under him is put right, one after the other.
func _feet(walks: bool, flies: bool, dt: float) -> void:
	var k := draw_scale
	var home_l := position + Vector2(-HOME * k, 0.0)
	var home_r := position + Vector2(HOME * k, 0.0)
	if flies or _ft_n == -999 or _ft[0].distance_squared_to(home_l) > 8100.0 * k * k or _ft[1].distance_squared_to(home_r) > 8100.0 * k * k:
		_ft[0] = home_l
		_ft[1] = home_r
		_free = -1
		_ft_n = -998
		return
	if walks:
		var at := _tramp if posted else _walk
		var n := int(floorf(at))
		var u := fposmod(at, 1.0)
		if n != _ft_n:
			if _ft_n >= 0 and not _even:
				_fat.y -= 1.1                      # (the foot is there; now the belly)
				_sink.y += 26.0
			_u0 = u if _ft_n < 0 else 0.0          # (knocked out of it, he goes on in the middle)
			_ft_n = n
			_free = 1 if (n % 2 == 0) == (Kit.side > 0.0) else 0
			_lift_from = _ft[_free]
		var half := (_stride * 0.5).limit_length(REACH_MOST * k)
		var left := _stride * ((1.0 - u) if _even else (1.0 + cos(u * PI)) * 0.5)
		var goal := (home_r if _free == 1 else home_l) + left + half
		_ft[_free] = _lift_from.lerp(goal, smoothstep(0.08, 0.9, (u - _u0) / maxf(1.0 - _u0, 0.2)))
		var o := 1 - _free
		var off := _ft[o] - (home_r if o == 1 else home_l)
		if off.length() > REACH_MOST * k + 5.0:
			_ft[o] = (home_r if o == 1 else home_l) + off.limit_length(REACH_MOST * k + 5.0)
		return
	_ft_n = -998
	for i in 2:
		var home := home_r if i == 1 else home_l
		var off := _ft[i] - home
		if i == _free or (_free < 0 and off.length_squared() > 12.0 * k * k):
			_free = i
			_ft[i] = home + off * exp(-13.0 * dt)
			if off.length_squared() < 0.6 * k:
				_free = -1


## He throws himself forward: `t` seconds since then (`w` < 1: he is on his way). Missed: he falls after his own hands.
func _draw_lunge(t: float, w: float, missed: bool) -> void:
	var x := 12.0 + 5.0 * Kit.spring(t, 2.0, 6.0)
	var rot := 0.1 + 0.05 * Kit.spring(t, 1.8, 5.0)
	var k := -0.09 - 0.07 * Kit.spring(t, 2.6, 8.0)
	var watch := 0.0
	if w < 1.0:
		var q := clampf((w - 0.93) / 0.07, 0.0, 1.0)
		x = lerpf(-3.0, 17.0, q)
		rot = 0.15 * q
		k = -0.16 * q
	elif missed:
		var sag := smoothstep(0.09, 0.24, t)
		x += 5.0 * sag
		rot += 0.12 * sag
		k -= 0.08 * sag
	else:
		# he looks after him
		watch = smoothstep(0.14, 0.5, t)
		x -= 8.0 * watch
		rot -= 0.08 * watch
		k += 0.1 * watch
	Kit.pic(self, A_GRAB, 0, 0, Vector2(x, 0.0), Kit.stretch(k), 0.0, rot)
	Kit.free = true
	_head((Face.PLAIN if watch > 0.6 else Face.ROAR) if not missed or t < 0.14 else Face.OUCH, Kit.on(19.4, -52.1), rot + 0.24 - 0.26 * watch - 0.3 * Kit.spring(t, 2.2, 9.0) * (1.0 if w >= 1.0 else 0.0))
	Kit.free = false


## Out of breath: he falls onto his knees with both hands, gasps, breathes out, gasps ... `t` = how long already, `left` = how long yet.
func _draw_spent(t: float, left: float, face: int) -> void:
	var c := fposmod(t * 1.45, 1.0)
	var puff := smoothstep(0.0, 0.3, c) - smoothstep(0.34, 0.95, c)
	var k := 0.11 * puff - 0.04 - 0.17 * Kit.spring(t, 2.4, 7.0)
	var rise := smoothstep(0.2, 0.0, left)
	k += -0.07 * sin(rise * PI) + 0.06 * rise
	var hit := Kit.recoil(self, 0.2)
	Kit.pic(self, A_SPENT, 0, 0, Vector2(3.0 * sin(rise * PI), 0.0), Kit.stretch(k), hit, 0.02 * puff - 0.06 * rise)
	Kit.free = true
	var head := 0.66 - 0.2 * puff - 0.45 * rise + 0.35 * Kit.spring(t, 2.0, 6.0) + hit
	_head(Face.PUFF if face != Face.OUCH else Face.OUCH, Kit.on(29.1, -29.7) + Vector2(0.0, -2.5 * puff), head)
	Kit.free = false


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_rest_of", &"_next", &"_near_t", &"_threw", &"_aim", &"_walk", &"_slap_n"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at"]          # moments
const KEPT_P: Array[StringName] = [&"_from", &"_to"]          # places
const KEPT_W: Array[StringName] = [&"_tele", &"_held"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	var d := go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)
	if _held != null:
		d["up"] = [_up_at - FightSave.now, _fly_at - FightSave.now if _fly_at >= 0.0 else -1.0, _up_until - FightSave.now]
	return d


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
	if _held != null and d.has("up"):
		_up_at = G.t + float(d.up[0])
		_fly_at = G.t + float(d.up[1]) if state == &"throw" else -1.0
		_up_until = G.t + float(d.up[2])
		_held.on(&"pose", _limp, &"sumo")


## The hero in his arms is let go with the run: he takes hold of him again.
func mid_attack() -> bool:
	return super.mid_attack() or state == &"hold" or state == &"throw"
