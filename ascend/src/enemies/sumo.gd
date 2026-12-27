extends Enemy
## 씨름꾼 (sumo, round 21; also the leader 천하장사) — a mountain with a belt. Skill tested: never stand right in front
## of him, and hit him when he has missed.
## He comes on in low wide slides, one foot after the other, and nothing pushes him off his line. Two attacks:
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
	if d <= STOMP_NEAR:
		_near_t += dt
	else:
		_near_t = 0.0
	if G.t >= _next_at and not p.dead:
		if d <= GRAB_NEAR and _may_grab(p):
			_next = GRAB
			if want_token():
				_start_grab()
				return
		elif d <= STOMP_NEAR and (_near_t >= STALL or d <= GRAB_NEAR):
			_next = STOMP
			if want_token():
				_start_stomp()
				return
	# low, wide, slow, straight at him
	var v := to_player()
	if d > STOP_DIST + 8.0 and (d > GRAB_NEAR or G.t >= _next_at - 0.4):
		intent = &"close"
		_slide_along(dt, v / d, 1.55 if d > FAR else 1.0, d - STOP_DIST)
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
	position = Mx.clamp_to_rect(position + way * minf(move_speed() * k * sin(u * PI) * PI * 0.5 * dt, maxf(most, 0.0)), Cfg.ARENA, Cfg.ARENA_PAD)
	_moving = true
	if floorf(_walk) != floorf(was):
		pop_squash(1.06, 0.93)
		if world.on_screen(position, -30.0):
			G.fx.dust(position + Vector2(-34.0 * float(facing), 2.0) * draw_scale, 2, 70.0)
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
		var v := to_player()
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
	var v := to_player()
	_aim = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	face_player()
	_tele = warn_sector(position, GRAB_R, _aim, GRAB_HALF, GRAB_WIND, dmg, {"heavy": true, "knock": 0.0, "then": _grabbed})
	set_state(&"grab_wind")


func _grabbed(landed: bool) -> void:
	_tele = null
	release_token()
	Sfx.play(&"swing_heavy", 0.6, 0.7)
	G.fx.dust(position + _aim * 40.0, 4, 130.0, _aim)
	var p := world.player
	if landed and not world.fooled and not p.dead and not p.acting() and not p.is_armored() and not p.input_locked:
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
	G.fx.dust(position, 5, 150.0, Vector2(facing, 0.0))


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
	G.fx.dust(p.position, 6, 150.0)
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
	G.fx.dust(position + Vector2(38.0 * float(facing) * draw_scale, 0.0), 9, 220.0)
	G.fx.ring(position, 24.0, STOMP_R, 0.22, Pal.DARK, 7.0, 1.0)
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
	super.stun(sec * STUN_MUL)
	if stun_t > 0.0:
		_broken()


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


func on_march(dt: float, _px: float) -> void:
	var was := _walk
	_walk += dt / (SLIDE_T * 0.8)
	_moving = true
	if floorf(_walk) != floorf(was) and world.on_screen(position, -30.0):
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
# The trunk with its legs is one picture, his arms are pictures of their own.
#   slides   he leans over the foot that goes, one arm forward
#   waits    slaps: a hand up, and down on the thigh
#   grab     sinks, leans back, arms out wide, trembles ... and throws himself forward with both hands open
#   holds    straight up, both palms under the hero
#   stamps   one leg up as high as his chest, he tips over the other one; it is up there most of the warning
#   spent    bent over, hands on his knees, and breathes
# His eyes are two dots: there is not much room for them.

static var A_LOW := Brush.art(&"foes", &"sumo")
static var A_ARM := Brush.art(&"foes", &"sumo_arm")
static var A_GRAB := Brush.art(&"foes", &"sumo_grab")
static var A_STOMP := Brush.art(&"foes", &"sumo_stomp")
static var A_SPENT := Brush.art(&"foes", &"sumo_spent")


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0 and stun_t <= 0.0 and stagger_t <= 0.0
	var resting := not preview and G.t < rest_until and (state == &"rest" or state == &"idle")
	if live:
		match state:
			&"stomp_wind":
				_draw_stomp(_tele.frac() if _tele != null else 1.0)
				return
			&"throw":
				_draw_lunge(st)
				return
			&"grab_wind":
				if _tele != null and _tele.frac() > 0.93:
					_draw_lunge(0.0)
					return
	if resting and _rest_of == &"grab":          # (whatever shakes or stuns him meanwhile: he stays down there)
		var since := SPENT - (rest_until - G.t)
		if since < 0.24:
			_draw_lunge(since)
		else:
			_draw_spent()
		return
	if resting and _rest_of == &"throw" and st < 0.2:
		_draw_lunge(st + FLIGHT)
		return
	# the low stance
	var act := Kit.breathe(0.022, 2.0)
	var rot := 0.0
	var lean := 0.0
	var at := Vector2.ZERO
	var near := 0                # the arm on the side he looks to, and the other one
	var off := 0
	var tip := 0.0               # how far the arms are turned up
	if live and not resting:
		match state:
			&"grab_wind":
				var w := _tele.frac() if _tele != null else 1.0
				act *= Kit.crouch(w / 0.4, 0.15)
				lean = -0.2 * smoothstep(0.0, 0.5, w)
				at.x = sin(st * 70.0) * 1.3 * smoothstep(0.6, 0.9, w)
				near = 1
				off = 1
				tip = 0.35 * smoothstep(0.0, 0.4, w)
			&"hold":
				act *= Kit.stretch(0.1 * smoothstep(0.0, LIFT, st))
				near = 2
				off = 2
			_:
				if _moving or (posted and arrival == &"walk"):
					var u := fposmod(_walk, 1.0)
					var side := 1.0 if int(floorf(_walk)) % 2 == 0 else -1.0
					var h := sin(u * PI)
					rot = 0.05 * side * h
					lean = 0.09 * h
					at.x = 3.0 * h
					act *= Kit.crouch(h, 0.05)
				elif intent == &"wait":
					# up slowly, down at once
					var b := fposmod(st, SLAP_FOR + SLIDE_T) / 0.44
					var other := b >= 1.0
					b = fposmod(b, 1.0)
					if other:
						near = 1 if b > 0.35 else 0
					else:
						off = 1 if b > 0.35 else 0
					tip = 0.25 * b
	elif resting and _rest_of == &"stomp":
		# finding his balance again
		rot = 0.09 * Kit.spring(st, 1.6, 2.6)
	elif stagger_t > 0.0:
		lean = Kit.recoil(self, 0.2)
	var s := Kit.sq * act
	if near == 2:
		_arm(at, s, rot, lean, 1.0, 2, 0.0)
		_arm(at, s, rot, lean, -1.0, 2, 0.0)
	Kit.pic(self, A_LOW, 0, Kit.boil(2, 3.0), at, act, lean, rot)
	Kit.eyes_on(self, 7.2, -56.4, 8.6, 2.5, Kit.Eye.DOT, Kit.AUTO)
	if near != 2:
		_arm(at, s, rot, lean, 1.0, near, tip)
		_arm(at, s, rot, lean, -1.0, off, tip)


## An arm hung on his shoulder (side 1 = where he looks).
func _arm(at: Vector2, s: Vector2, rot: float, lean: float, side: float, frame: int, tip: float) -> void:
	var x := 25.0 * side
	var y := -46.0
	var h := at + Vector2((x - lean * y) * s.x, y * s.y).rotated(rot)
	Kit.prop(self, A_ARM, frame, 0, h, Vector2(side, 0.0).rotated(rot - tip * side), 1.0, side < 0.0)


func _draw_lunge(t: float) -> void:
	var out := Kit.spring(t, 1.8, 7.0)
	Kit.pic(self, A_GRAB, 0, 0, Vector2(9.0 * out + 5.0, 0.0), Kit.stretch(-0.14 * out), 0.12 * out)
	Kit.eyes_on(self, 25.0, -58.5, 8.6, 2.5, Kit.Eye.DOT, Kit.AUTO)


func _draw_stomp(w: float) -> void:
	# up in the first half; there it stays, he sways; down in the last twentieth
	var k := Mx.ease(Mx.E.OUT_CUBIC, w / 0.45)
	var fall := smoothstep(0.93, 1.0, w)
	if k < 0.35 or fall > 0.6:
		var act := Kit.crouch(1.0 - k if fall <= 0.0 else 1.0, 0.16)
		Kit.pic(self, A_LOW, 0, 0, Vector2.ZERO, act, 0.0, -0.1 * k)
		Kit.eyes_on(self, 7.2, -56.4, 8.6, 2.5, Kit.Eye.DOT, Kit.AUTO)
		_arm(Vector2.ZERO, Kit.sq * act, -0.1 * k, 0.0, 1.0, 0, 0.0)
		_arm(Vector2.ZERO, Kit.sq * act, -0.1 * k, 0.0, -1.0, 0, 0.0)
		return
	var rot := -0.13 * k + 0.02 * sin(st * 9.0) + 0.22 * fall
	Kit.pic(self, A_STOMP, 0, 0, Vector2(sin(st * 64.0) * smoothstep(0.6, 0.9, w), 0.0), Kit.stretch(0.07 * k), 0.0, rot)
	Kit.eyes_on(self, -5.8, -61.5, 8.6, 2.5, Kit.Eye.DOT, Kit.AUTO)
	_arm(Vector2(-12.0, -2.0), Kit.sq, rot, 0.0, -1.0, 1, 0.3)


func _draw_spent() -> void:
	var puff := sin(st * 8.5)
	Kit.pic(self, A_SPENT, 0, 0, Vector2.ZERO, Vector2(1.0 - 0.02 * puff, 1.0 + 0.045 * puff), Kit.recoil(self, 0.2) + 0.02 * puff)
	Kit.eyes_on(self, 35.0, -38.0, 7.6, 2.5, Kit.Eye.DOT, Kit.SHUT if Kit.mood != Kit.OUCH else Kit.AUTO)
