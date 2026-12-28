extends Enemy
## 바나나투수 (monkey): long arms, a cap, and one pitch that he throws again and again. Skill tested: count to TWO.
## Loop: bounds along at 220 to 320 px from the hero, juggles his banana, scratches himself → winds up on one leg like the
## great ones (0.95 s, a lane of 360 x 44 px) → the banana spins out along the lane, slows at its end, turns and COMES BACK
## the same way to his hand: it hurts both ways, once each. Until it is home the lane stays there, pale, stronger where the
## banana is still going to fly. All that time he stands with an empty hand and looks after it: that is the moment to hit him.
## How to beat it: out of the lane and stay out; walk up to him beside it while it is under way.
## Killed while it is out: it falls down and is only a banana skin. Stunned: nobody catches it, he has to pull out another.
## From heat 4 on more and more of his lanes lie across the way of a hero who is running (Enemy.mark).
## Takes one "ranged" slot from the wind-up until the banana is home. plan() / plan_rest() tell the law of both ways.

const HOLD_MIN := 215.0
const HOLD_MAX := 315.0
const THROW_MAX := 335.0
const LANE_LEN := 360.0
const LANE_W := 44.0
const LANE_MIN := 120.0
const WINDUP := 0.95
const OUT_TIME := 0.62          # for a lane of full length; a shorter one takes less
const BACK_TIME := 0.7
const FROM_HAND := 760.0           # px/s it goes at first, for as far as he usually is
const FALL_IN := 0.16           # from the lane's end into his hand, if a blow has moved him
const BAN_R := 15.0             # it touches him where the lane says: LANE_W / 2 + half his radius
const CATCH_TIME := 0.34
const PULL_TIME := 0.75         # ... another one, from behind his back
const COOLDOWN := 2.5           # x Tune.tempo
const PACE := 0.75
const BOUND := 6.4              # his bounding: half steps a second

var _ban: Banana = null
var _has: bool = true           # the banana is in his hand
var _aim: Vector2 = Vector2.RIGHT
var _len: float = LANE_LEN
var _tele: Telegraph = null
var _ready_at: float = 0.0
var _side: float = 1.0
var _bound: float = 0.0         # the phase of his bounding
var _moving: bool = false


func setup() -> void:
	poise = true
	radius = 19.0
	body_h = 74.0
	_side = 1.0 if seed_id % 2 == 0 else -1.0
	_ready_at = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 11) * 0.12


func think(dt: float) -> void:
	if not _moving:
		_bound = 0.0                   # (a bound begins with his feet on the floor)
	_moving = false
	match state:
		&"idle":
			if _out():
				set_state(&"wait")         # a blow made him look away for a moment
			elif not _has:
				_lost()                    # (it was knocked out of the air while he was stunned)
				set_state(&"pull")
			else:
				_think_idle(dt)
		&"wind":
			if _tele == null or _tele.cancelled:
				_tele = null
				release_token()
				set_state(&"idle")
		&"wait":
			if not _out():
				# it was knocked out of the air
				_lost()
				set_state(&"pull")
			intent = &"lane"
		&"catch":
			if st >= CATCH_TIME:
				set_state(&"idle")
		&"pull":
			if st >= PULL_TIME:
				_has = true
				_ready_at = G.t + tempo(COOLDOWN) * 0.5
				set_state(&"idle")


func _out() -> bool:
	return _ban != null and is_instance_valid(_ban) and not _ban.dead and not _ban.lost


func _think_idle(dt: float) -> void:
	var d := dist_to_player()
	if G.t >= _ready_at and not world.player.dead and d <= THROW_MAX and _seen():
		var v := mark(wind_of(WINDUP), FROM_HAND) - position
		_aim = v.normalized() if v.length() > 1.0 else Vector2(facing, 0.0)
		_len = minf(LANE_LEN, _wall(_aim))
		if _len >= minf(LANE_MIN, d) and want_token(true):
			_wind_up()
			return
	# he comes nearer / backs off in bounds, and off a friend's line; otherwise he bounds to and fro along his band
	var from := position
	var beat := 0.35 + 1.3 * absf(sin(_bound))
	keep_range(dt, HOLD_MIN, HOLD_MAX, beat)
	intent = &"lane"
	if position.distance_squared_to(from) < 0.01 and not _resting():
		if not spread_lane(dt, 28.0, PACE * beat):
			_pace(dt, d, beat)
	if position.distance_squared_to(from) > 0.001 or not _resting():
		_moving = true
		_bound += dt * BOUND
	else:
		_bound = 0.0
		intent = &"wait"


## Every few seconds he stays where he is for a moment: to scratch himself.
func _resting() -> bool:
	return fposmod(G.t + float(seed_id % 17) * 0.31, 3.6) < 0.85


func _pace(dt: float, d: float, beat: float) -> void:
	if d < 1.0:
		return
	var v := to_player() / d
	var pace := move_speed() * PACE * beat
	var way := Vector2(-v.y, v.x) * _side
	go(way * pace, dt)
	var to := leashed(Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD + 20.0))
	if to.distance_to(position) > pace * dt * 0.5 and _own_v.dot(way) > 0.0:
		_side = -_side                # the wall, or the end of his leash
	position = to
	separate(dt)


func _seen() -> bool:
	return position.y - body_h * draw_scale >= Cfg.FIELD.position.y and position.y <= Cfg.FIELD.end.y and absf(position.x) <= Cfg.FIELD.size.x * 0.5


## From where he stands to the wall along `dir`.
func _wall(dir: Vector2) -> float:
	var a := Cfg.ARENA.grow(-Cfg.ARENA_PAD)
	var t := INF
	if absf(dir.x) > 0.0001:
		t = minf(t, ((a.end.x if dir.x > 0.0 else a.position.x) - position.x) / dir.x)
	if absf(dir.y) > 0.0001:
		t = minf(t, ((a.end.y if dir.y > 0.0 else a.position.y) - position.y) / dir.y)
	return maxf(t, 0.0)


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = _aim
	c.length = _len
	c.width = LANE_W
	c.dur = WINDUP * windup_mul()
	return true


## The way back is a second thing that comes down the same lane.
func plan_rest(also: Array[Telegraph]) -> void:
	var c := Telegraph.new()
	c.owner = self
	c.shape = Telegraph.Shape.STRIP
	c.pos = position + _aim * _len
	c.dir = -_aim
	c.length = _len
	c.width = LANE_W
	c.dur = WINDUP * windup_mul() + _out_time()
	also.append(c)


func lane_speed() -> float:
	return LANE_LEN / ((OUT_TIME + BACK_TIME) * 0.5)


func _out_time() -> float:
	return OUT_TIME * lerpf(0.45, 1.0, _len / LANE_LEN)


func _wind_up() -> void:
	_face(_aim)
	_tele = warn_strip(position, _aim, _len, LANE_W, WINDUP, dmg, {"on_fire": _pitch})
	set_state(&"wind")


func _pitch(t: Telegraph) -> void:
	_tele = null
	if dead or state != &"wind":
		return
	_has = false
	_ban = Banana.new()
	_ban.launch(self, t.pos, t.dir, t.length, _out_time())
	pop_squash(1.2, 0.84)
	G.fx.foe_dust(position + t.dir * 14.0, 3, 90.0, t.dir)
	G.fx.lane(_fx_lane, _ban.out_t + _ban.back_t + 0.3)
	Sfx.play(&"enemy_shot", 0.6, 0.8)
	set_state(&"wait")


## It is back in his hand.
func _caught() -> void:
	_ban = null
	_has = true
	lane_on = false
	_ready_at = G.t + CATCH_TIME + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)      # (now: a blow may end the catch early)
	release_token()
	if stun_t <= 0.0 and stagger_t <= 0.0:
		pop_squash(0.88, 1.12)
		set_state(&"catch")
	Sfx.play(&"ui_tap", 0.4, 0.8)


## It will not come back.
func _lost() -> void:
	_ban = null
	_has = false
	lane_on = false
	release_token()


func _face(v: Vector2) -> void:
	if absf(v.x) > 0.12:
		facing = 1 if v.x > 0.0 else -1


func stun(sec: float) -> void:
	var was := state
	super.stun(sec)
	if state != was and was == &"wind":
		_tele = null
		_ready_at = maxf(_ready_at, G.t + 1.5)


func on_flinch() -> void:
	_tele = null
	_moving = false


func on_death(_h: Hit) -> void:
	if _out():
		_ban.drop()
	_ban = null
	lane_on = false


## THE BANANA. A shot of the enemies' that goes out, turns and comes home: it moves by itself, so whatever happens to him it
## never stops in the air. Red while it hurts; grey as soon as it does not.
class Banana extends Projectile:
	const FALL := 0.34
	const LIE := 0.9
	static var A_BANANA := Brush.art(&"foes", &"monkey_banana")
	var who: Enemy = null
	var from: Vector2
	var way: Vector2
	var len: float = 0.0
	var out_t: float = 0.6
	var back_t: float = 0.7
	var at: float = 0.0                # how far down the lane it is
	var back: bool = false
	var lost: bool = false             # it only falls down, or drops into his hand: it cannot hurt any more
	var _hit_way: bool = false         # it has caught him on this way already
	var _end_t: float = 0.0
	var _home: bool = false            # ... into his hand
	var _end_from: Vector2

	const KEPT: Array[StringName] = [&"way", &"len", &"out_t", &"back_t", &"at", &"back", &"_hit_way", &"age", &"spin", &"vel", &"max_range"]
	const KEPT_P: Array[StringName] = [&"from", &"position"]

	func keep() -> Dictionary:
		var d := FightSave.take(self, KEPT)
		FightSave.take_more(self, d, KEPT_P)
		return d

	func take_back(e: Enemy, d: Dictionary) -> void:
		_fly_up(e)
		FightSave.give(d, self, KEPT)
		FightSave.give_more(d, self, KEPT_P)

	func _fly_up(e: Enemy) -> void:
		who = e
		world = e.world
		team = 1
		amount = e.dmg
		radius = BAN_R
		height = 34.0
		knock = 46.0
		material = Ink.mat()
		z_index = Player.HERO_Z + 1            # seen until it hits, like every shot (World.shoot)
		world.ents.add_child(self)
		world.projectiles.append(self)

	func launch(e: Enemy, p0: Vector2, dir: Vector2, l: float, t_out: float) -> void:
		_fly_up(e)
		from = p0
		way = dir
		len = maxf(l - LANE_W * 0.5, 1.0)      # (its round end is the lane's end)
		out_t = t_out
		back_t = t_out * BACK_TIME / OUT_TIME
		max_range = len
		position = p0
		vel = dir * (len / t_out * 1.5)
		# what is still to come is told to whoever asks whether the hero can walk out (Escape): the way back
		e.lane_on = true
		e.lane_from = p0 + dir * len
		e.lane_dir = -dir
		e.lane_len = len
		e.lane_w = LANE_W
		e.lane_t0 = G.t + t_out

	func tick(dt: float) -> void:
		if dead:
			return
		age += dt
		queue_redraw()
		if lost:
			_fall(dt)
			return
		spin += dt * (15.0 if not back else 18.0)
		if not back:
			# fast from the hand, slow at the end
			var u := minf(age / out_t, 1.0)
			at = len * (1.5 * u - 0.5 * u * u)
			vel = way * (len / out_t * (1.5 - u))
			if u >= 1.0:
				back = true
				_hit_way = false
				age = 0.0
		else:
			var u := minf(age / back_t, 1.0)
			at = len * (1.0 - 0.5 * u - 0.5 * u * u)
			vel = -way * (len / back_t * (0.5 + u))
			if u >= 1.0:
				_come_home()
				return
		travelled = at if not back else len - at
		position = from + way * at
		_touch()

	func _touch() -> void:
		var p := world.player
		if p.dead or _hit_way:
			return
		var d := p.position.distance_to(position)
		if d <= radius + Cfg.PLAYER_RADIUS:
			_hit_way = true
			# he is knocked out of the lane, not along it: it is coming back
			var side := way.orthogonal()
			if (p.position - position).dot(side) < 0.0:
				side = -side
			var h := Hit.make(&"enemy", 0.0)
			h.amount = amount
			h.dir = (vel.normalized() * 0.5 + side).normalized()
			h.origin = position
			h.knock = knock
			if p.take_hit(h):
				G.fx.star(p.chest(), 44.0, 7, Pal.DANGER, 0.12)

	## The lane is over. He has it, or he is not there, or he is seeing stars.
	func _come_home() -> void:
		position = from
		lost = true
		z_index = 0
		lob = true                         # (nobody has to fear it or strike at it any more)
		lob_dur = 0.0
		_end_t = 0.0
		_end_from = position
		if who == null or not is_instance_valid(who) or who.dead:
			return
		who.lane_on = false
		if who.stun_t > 0.0:
			who.pop_squash(1.2, 0.8)           # on the head
			who.call(&"_lost")
			return
		_home = true

	## He is gone: it falls out of the air where it is.
	func drop() -> void:
		if lost or dead:
			return
		lost = true
		z_index = 0
		lob = true
		lob_dur = 0.0
		_end_t = 0.0
		_end_from = position

	func _fall(dt: float) -> void:
		_end_t += dt
		if _home:
			if who == null or not is_instance_valid(who) or who.dead:
				_home = false
				_end_t = 0.0
				_end_from = position
				return
			var u := 1.0 if _end_from.distance_squared_to(who.position) < 400.0 else clampf(_end_t / FALL_IN, 0.0, 1.0)
			position = _end_from.lerp(who.position, u)
			spin += dt * 18.0
			if u >= 1.0:
				dead = true
				who.call(&"_caught")
			return
		if _end_t < FALL:
			var u := _end_t / FALL
			position = _end_from + vel * 0.1 * u
			height = maxf(34.0 * (1.0 - u * u) + sin(u * PI) * 14.0, 4.0)
			spin += dt * 9.0 * (1.0 - u)
		elif _end_t >= FALL + LIE:
			dead = true

	func paint_spot(ci: CanvasItem, at: Vector2) -> void:
		if not lost:
			super.paint_spot(ci, at)

	func _draw() -> void:
		if lost and not _home and _end_t >= FALL:
			# what is left of it: a skin
			var k := 1.0 - smoothstep(FALL + LIE - 0.12, FALL + LIE, _end_t)
			Brush.put(self, A_BANANA, 1, 0, Vector2(0.0, -4.0), Vector2.RIGHT, Kit.PIC * k * (1.0 + 0.25 * Kit.spring(_end_t - FALL, 4.0, 9.0)), Kit.GREY_L, Brush.FOE)
			return
		Brush.put(self, A_BANANA, 0, 0, Vector2(0.0, -height), Vector2.RIGHT.rotated(spin), Kit.PIC * (1.12 if not lost else 1.0), Kit.GREY_L if lost else Pal.DANGER,
				Brush.FOE)


# ======== LOOK ========
# Six drawings of him; his long arms and his tail are the game's, so the banana is always really in a hand.
#   bounds    he sinks, pushes off, sets one long arm on the floor like a crutch and swings through beside it, feet first; the other hand
#             carries the banana like a waiter. While his feet are down they stay where they are, and he goes over them
#   waits     tosses the banana and does not look; or squats down and has a good scratch, in two goes
#   wind-up   hands together, up over the cap, he rocks back, one knee under his chin, the arm further and further behind him; he tips,
#             the body goes first, and the arm comes over last of all
#   thrown    hangs over the front leg, hops back on both feet, looks after it from under his hand, waves it home
#   catches   it tears his hand back over his shoulder, and he goes with it; none there: he rummages behind his back
# The hands and the tail hang on springs (_hang): they come late and swing on.

static var A_BODY := Brush.art(&"foes", &"monkey")
static var A_ACT := Brush.art(&"foes", &"monkey_act")
enum { STAND, WIND, PITCHED, LEAP, REACH, SQUAT }         # A_BODY, then the drawings of A_ACT

const SHOULDER: Array[Vector2] = [Vector2(1.0, -37.0), Vector2(-8.0, -39.0), Vector2(7.0, -36.0), Vector2(5.0, -37.0), Vector2(-4.0, -37.0), Vector2(2.0, -27.0)]
const EYES: Array[Vector2] = [Vector2(6.5, -57.0), Vector2(-3.0, -60.0), Vector2(19.0, -49.5), Vector2(21.2, -51.9), Vector2(1.8, -57.8), Vector2(8.8, -46.7)]
const SEAT: Array[Vector2] = [Vector2(-8.0, -19.0), Vector2(-15.0, -21.0), Vector2(-14.0, -26.0), Vector2(-14.0, -25.0), Vector2(-13.0, -21.0), Vector2(-10.0, -9.0)]
const TAIL_AT := [2.7, 2.8, 3.3, 3.45, 2.9, 3.0]         # which way it leaves him, for each pose ...
const TAIL_CURL := [1.0, 0.92, 1.05, 0.66, 0.85, 1.0]    # ... and how much it is rolled up
const TAIL_N := 11
const TAIL_W := 3.8
const ARM_W := 4.4
# a bound, 0 … 1 from one coming down to the next
const PUSH := 0.14              # until here his feet stand ...
const DOWN := 0.88              # ... and from here on again
const HOP_H := 13.0
const TREAD := 4.5              # px: his feet come down this far ahead of him

enum { NEAR_X, NEAR_Y, FAR_X, FAR_Y, TAIL, TIP, GIVE, LEAN, TURN, SPRINGS }
static var _tl := PackedVector2Array()
var _late := PackedFloat32Array()
var _late_at: float = -9.0
var _late_dt: float = -1.0
var _map: Transform2D = Transform2D.IDENTITY      # his drawing's own px on the screen, for the arms
var _p: float = -1.0            # where he is in his bound; < 0 = he stands
var _down: bool = true
var _touch: Vector2             # where his feet are down (world)
var _feet: Vector2              # ... and as px from where he is
var _left: Vector2
var _palm: Vector2              # where the crutch stands (world)
var _high: float = 0.0
var _fist: int = 0              # which hand had the banana last
var _was: StringName = &""      # the state he was last drawn in ...
var _threw: bool = false        # ... and whether he waits because he has just thrown (not because a blow made him look away)


func draw_body() -> void:
	Kit.begin(self)
	_late_dt = G.t - _late_at if not preview else -1.0
	if _late_dt > 0.25 or _late.is_empty():
		_late.resize(SPRINGS * 2)
		_late_dt = -1.0
		_p = -1.0
	_late_at = G.t
	var live := dying_t < 0.0 and not preview
	if state != _was:
		_threw = _was == &"wind"
		_was = state
	var acting := live and stun_t <= 0.0 and stagger_t <= 0.0
	var pose := STAND
	var act := Kit.breathe(0.02, 2.6)
	var lean := 0.0
	var turn := 0.0
	var give := 0.0
	var tail := 0.0
	var curl := 0.0
	# the hands: far, near, and what the near one does with the banana
	var far := Vector2(22.0, -7.0)
	var near := Vector2(34.0, -26.0)
	var bend := Vector2(-2.0, 13.0)            # which way the near elbow sticks out
	var fend := Vector2(6.0, 4.0)
	var quick := 460.0
	var ban := 0                               # 0 in no hand, 1 in the near one, 2 in the far one, 3 in the air over the near one
	var ban_way := 0.35
	var ban_up := 0.0
	var crutch := false
	var shut := false
	if _has:
		ban = 1
	var p := _bounding() if live else -1.0
	var up := Vector2(_feet.x * Kit.side, _feet.y) / draw_scale - Vector2(0.0, _high)
	lean -= up.x / 44.0                        # (his feet stay behind, his head goes on)
	if not live:
		pass
	elif acting:
		match state:
			&"wind":
				var w := clampf(st / (WINDUP * windup_mul()), 0.0, 1.0)
				ban_way = -0.7
				if w < 0.13:
					# both hands to the chest, and down a little
					near = Vector2(23.0, -36.0)
					far = Vector2(25.0, -32.0)
					give = -0.1
				elif w < 0.27:
					# up over the cap, and back
					near = Vector2(5.0, -84.0)
					far = Vector2(15.0, -80.0)
					bend = Vector2(9.0, 4.0)
					fend = Vector2(12.0, 6.0)
					give = 0.07
					lean -= 0.13
				elif w < 0.93:
					# on one leg, all his weight behind it; the arm goes on creeping back until he tips
					pose = WIND
					var u := smoothstep(0.27, 0.8, w)
					var tip := smoothstep(0.8, 0.93, w)
					near = Vector2(-44.0, -64.0).lerp(Vector2(-50.0, -46.0), u)
					bend = Vector2(-10.0, -12.0)
					far = Vector2(33.0, -50.0).lerp(Vector2(38.0, -60.0), u)
					fend = Vector2(2.0, 8.0)
					turn = -0.09 - 0.12 * u + sin(st * 11.0) * 0.03 * u * (1.0 - tip) + 0.44 * tip * tip
					give = 0.05 + 0.05 * u
					tail = 0.25 * u - 0.5 * tip
				else:
					# over: the arm is the last to come, and the fastest
					pose = PITCHED
					var u := (w - 0.93) / 0.07
					near = Vector2(-26.0, -78.0).lerp(Vector2(46.0, -62.0), u) + Vector2(0.0, -26.0) * _bump(u, 0.0, 1.0)
					bend = Vector2(4.0, -8.0)
					far = Vector2(4.0, -20.0)
					quick = 9000.0
					turn = -0.03
					lean -= 0.08
			&"wait":
				if _out():
					var v := (_ban.position - position).limit_length(1.0)
					Kit.look = Vector2(v.x * Kit.side, v.y)
				if _threw and st < 0.3:
					# the arm swings through, past his knee
					pose = PITCHED
					var u := st / 0.3
					near = Vector2(46.0, -18.0) if st < 0.05 else Vector2(38.0, -4.0).lerp(Vector2(4.0, -10.0), smoothstep(0.1, 0.8, u))
					bend = Vector2(8.0, 2.0)
					far = Vector2(-20.0, -48.0).lerp(Vector2(-14.0, -38.0), u)
					fend = Vector2(-4.0, 6.0)
					quick = 2600.0
					turn = 0.1 * (1.0 - u)
					tail = 0.4 * (1.0 - u)
				elif _threw and st < 0.46:
					# back on both feet
					var u := (st - 0.3) / 0.16
					pose = REACH if u < 0.7 else SQUAT
					up.y -= 6.0 * _bump(u, 0.0, 1.0)
					near = Vector2(26.0, -30.0)
					far = Vector2(14.0, -34.0)
				elif _out() and not _ban.back:
					# where is it going? from under his hand
					far = Vector2(25.0, -61.0)
					fend = Vector2(8.0, 9.0)
					near = Vector2(26.0, -14.0)
					lean += 0.11
					give = 0.04
				else:
					# come back! an empty hand waves it home; the nearer it is, the higher he stands for it
					var u := smoothstep(0.0, 1.0, 1.0 - _ban.at / maxf(_ban.len, 1.0)) if _out() else 0.0
					var wave := sin(st * 15.0)
					var joy := _bump(_ban.age, 0.02, 0.24) if _out() else 0.0      # there it comes!
					up.y -= 7.0 * joy
					if joy > 0.4:
						pose = SQUAT
						up.y -= 5.0 * joy
					near = Vector2(36.0 + 7.0 * u, -42.0 - 8.0 * u + wave * 7.0 * (1.0 - u))
					bend = Vector2(-2.0, 8.0)
					far = Vector2(20.0, -30.0 - 8.0 * u)
					lean += 0.06 + 0.05 * wave * (1.0 - u) + 0.05 * u
					give = 0.03 + 0.06 * u + 0.05 * absf(wave) * (1.0 - u)
					tail = 0.4 * joy
			&"catch":
				# it tears the hand back over his shoulder, and him with it
				if st < 0.09:
					near = Vector2(-6.0, -70.0)
					quick = 2600.0
					lean -= 0.2
				else:
					near = Vector2(34.0, -30.0)
				bend = Vector2(4.0, 12.0)
				far = Vector2(28.0, -34.0)
				ban_way = -0.5
			&"pull":
				if st < 0.13:
					# nothing in it
					near = Vector2(24.0, -40.0)
					bend = Vector2(4.0, 14.0)
					Kit.look = Vector2(0.9, 0.6)
				elif st < PULL_TIME * 0.7:
					# round behind his back, and a dig, and another
					var u := (st - 0.13) / (PULL_TIME * 0.7 - 0.13)
					var dig := absf(sin(u * PI * 3.0))
					near = Vector2(-19.0 - 5.0 * dig, -14.0 - 13.0 * dig)
					bend = Vector2(-12.0, 4.0)
					far = Vector2(26.0, -20.0)
					lean += 0.1 + 0.07 * dig
					give = -0.05 - 0.05 * dig
					Kit.look = Vector2(-0.3, -1.0)
				else:
					near = Vector2(31.0, -62.0)
					bend = Vector2(4.0, 12.0)
					ban = 1
					give = 0.08
					quick = 1500.0
			_:
				if p >= 0.0:
					# the crutch and the waiter
					var fw := clampf(mo.dir.x * Kit.side * 1.6, -1.0, 1.0)
					near = Vector2(29.0, -34.0)
					bend = Vector2(0.0, 14.0)
					ban_way = 0.2
					if p < PUSH or p > DOWN:
						var c := (p - DOWN if p > DOWN else p + 1.0 - DOWN) / (PUSH + 1.0 - DOWN)
						pose = SQUAT if c > 0.12 and c < 0.7 else STAND
						give = -0.07 if c < 0.5 else 0.1
						far = Vector2(-14.0, -16.0).lerp(Vector2(26.0, -24.0), smoothstep(0.0, 1.0, c))
						if fw < 0.0:
							far.x = 8.0 - far.x
						lean += 0.1 * fw * c
					else:
						var q := (p - PUSH) / (DOWN - PUSH)
						if fw > 0.35:
							pose = LEAP if q < 0.52 else REACH
							near.x += 13.0 if q < 0.45 else 0.0       # (clear of his face)
						elif fw < -0.35:
							pose = REACH if q < 0.68 else STAND
						elif q > 0.2 and q < 0.8:
							pose = SQUAT              # (towards us or away: knees up)
							up.y -= 8.0
						give = 0.1 - 0.1 * q
						crutch = q > 0.06 and q < 0.8
						far = Vector2(20.0 * fw, -10.0) if q < 0.5 else Vector2(-14.0 * fw, -14.0)
						fend = Vector2(-5.0 * fw, 2.0)
						lean += (0.09 - 0.13 * q) * fw
				elif _resting():
					# down on his haunches; behind the ear, there, and once more
					var u := fposmod(G.t + float(seed_id % 17) * 0.31, 3.6)
					pose = SQUAT if u > 0.05 and u < 0.8 else STAND
					var go_ := maxf(_bump(u, 0.12, 0.44), _bump(u, 0.46, 0.76))
					near = Vector2(-18.0, -50.0) + Vector2(sin(Kit.t * 46.0) * 4.5, cos(Kit.t * 46.0) * 3.0) * minf(go_ * 1.6, 1.0)
					bend = Vector2(-20.0, 4.0)
					quick = 1400.0
					far = Vector2(31.0, -13.0)
					fend = Vector2(4.0, 6.0)
					ban = 2
					turn = -0.09 * go_
					tail = -0.25 * go_
					shut = go_ > 0.15
				else:
					# he throws it up and catches it, and does not even look; and shifts from one foot to the other
					var u := fposmod(Kit.t * 1.55 + Kit.phase, 1.0)
					var h := 4.0 * u * (1.0 - u)
					near.y += 6.0 * _bump(u, 0.82, 1.25) + 6.0 * _bump(u, -0.18, 0.25) - 3.0 * _bump(u, 0.05, 0.4)
					ban = 3
					ban_up = 5.0 + h * 38.0
					ban_way = 0.35 + u * TAU
					give = -0.05 * (_bump(u, 0.85, 1.2) + _bump(u, -0.15, 0.2))
					turn = clampf(sin(Kit.t * 1.2 + Kit.phase * 3.0) * 2.4, -1.0, 1.0) * 0.035
	elif stagger_t > 0.0:
		pose = REACH if z > 2.0 else STAND
		lean += Kit.recoil(self)
		near = Vector2(32.0, -56.0)
		far = Vector2(-28.0, -50.0)
		quick = 2600.0
		tail = 0.6
	else:
		# he sits, his hands on the floor, and his head goes round
		pose = SQUAT
		var a := Kit.t * 5.4
		lean += sin(a) * 0.17
		give = cos(a * 2.0) * 0.03
		near = Vector2(25.0, -5.0)
		far = Vector2(-20.0, -5.0)
		curl = -0.3
	# ---- what comes late
	near = Vector2(_hang(NEAR_X, near.x, quick, sqrt(quick) * 1.35), _hang(NEAR_Y, near.y, quick, sqrt(quick) * 1.35))
	far = Vector2(_hang(FAR_X, far.x, quick, sqrt(quick) * 1.35), _hang(FAR_Y, far.y, quick, sqrt(quick) * 1.35))
	if _fist == 2 and ban != 2 and ban != 0 and state == &"idle" and near.distance_squared_to(far) > 26.0 * 26.0:
		ban = 2                        # (it goes from hand to hand when they meet)
	_fist = ban
	give = _hang(GIVE, give, 900.0, 32.0)
	lean = _hang(LEAN, lean, 700.0, 36.0)
	turn = _hang(TURN, turn, 520.0, 27.0)
	act *= Kit.stretch(give)
	var ds := _hang(TAIL, tail - turn * 1.5 + clampf(mo.vel.x * Kit.side * 0.0022, -0.3, 0.3) + (0.0 if p < 0.0 else 0.5 * cos(p * TAU - 0.9)), 210.0, 12.0)
	var tip := _hang(TIP, ds * 1.7, 160.0, 9.0)
	# ---- where the picture is going to be: the far arm hangs on it before it is drawn
	var q2 := Kit.sq * act
	var ln_ := lean + Kit.tilt
	_map = Transform2D(Vector2(q2.x, 0.0).rotated(turn), Vector2(-ln_ * q2.y, q2.y).rotated(turn), up)
	if crutch:
		# (a hand that stands on the floor stands on the floor)
		var v := (_palm - position) / draw_scale
		far = _map.affine_inverse() * Vector2(v.x * Kit.side, v.y - 4.0)
		_late[FAR_X * 2] = far.x
		_late[FAR_Y * 2] = far.y
	var sh := SHOULDER[pose]
	_draw_tail(SEAT[pose], float(TAIL_AT[pose]), float(TAIL_CURL[pose]) + curl, ds, tip)
	_arm(sh + Vector2(-2.0, 1.0), far, fend)
	if ban == 2:
		_hold(far, ban_way)
	Kit.pic(self, A_BODY if pose == STAND else A_ACT, maxi(pose - 1, 0), Kit.boil(2) if pose == STAND else 0, up, act, lean, turn)
	_map = Transform2D(Kit._pax, Kit._pay, Kit._po)
	if shut:
		Kit.eyes_on(self, EYES[pose].x, EYES[pose].y, 8.6, 4.4, Kit.Eye.DOT, Kit.SHUT)
	else:
		Kit.eyes_on(self, EYES[pose].x, EYES[pose].y, 8.6, 4.4, Kit.Eye.BALL)
	if ban == 1 or ban == 3:
		_hold(near - Vector2(0.0, ban_up), ban_way)
	_arm(sh, near, bend)


## His bound, as far as his feet and the crutch go. Taken from the pace he really makes; stopped in the air he comes down first.
func _bounding() -> float:
	var dt := maxf(_late_dt, 0.0)
	var pace := fposmod(_bound / PI, 1.0)
	if _moving and (absf(wrapf(pace - _p, -0.5, 0.5)) < 0.12 or _p < PUSH and pace < PUSH):
		_p = pace
	elif _moving and _p < PUSH:
		_p = 0.02                # (his feet are down: he waits for the next push)
	elif _p >= PUSH:
		_p += dt * BOUND / PI    # (it was stopped, or thrown out of step, in the air: he comes down first)
		if _p >= 1.0:
			_p = -1.0
	else:
		_p = -1.0
	_high = 0.0
	if _p < 0.0:
		_feet *= exp(-14.0 * dt)
		_touch = position + _feet
		_down = true
	elif _p < PUSH or _p > DOWN:
		if not _down:
			_down = true
			_touch = position + _feet
			_late[GIVE * 2 + 1] -= 3.4                     # his weight comes down on them
		_feet = (_touch - position).limit_length(12.0 * draw_scale)
	else:
		var q := (_p - PUSH) / (DOWN - PUSH)
		if _down:
			_down = false
			_left = _feet
			_palm = position + (mo.dir * 18.0 + Vector2(4.0 * Kit.side, -2.0)) * draw_scale
		_feet = _left.lerp(mo.dir * TREAD * draw_scale, smoothstep(0.0, 1.0, q))
		_high = HOP_H * 4.0 * q * (1.0 - q)
	return _p


## Up and down again between a and b (0 outside).
static func _bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / (b - a), 0.0, 1.0) * PI)


## Part `i` of what comes late: pulled to `to` by a spring (`k` stiff, `c` damped). The world's clock.
func _hang(i: int, to: float, k: float, c: float) -> float:
	var a := i * 2
	if _late_dt < 0.0:
		_late[a] = to
		_late[a + 1] = 0.0
		return to
	var x := _late[a]
	var v := _late[a + 1]
	var n := maxi(1, ceili(_late_dt * maxf(55.0, sqrt(k) * 1.1)))
	var h := _late_dt / float(n)
	for q in n:
		v += ((to - x) * k - v * c) * h
		x += v * h
	_late[a] = x
	_late[a + 1] = v
	return x


## A long arm from the body's point `a` to `b`, its elbow pushed out by `bend`; a fist at its end.
func _arm(a: Vector2, b: Vector2, bend: Vector2) -> void:
	var m := (a + b) * 0.5 + bend * 1.6
	Kit.curve(self, _map * a, _map * m, _map * b, ARM_W)
	Kit.ball(self, _map * b, 5.6)


## The tail: it leaves him at `root` going `way` and rolls up towards its end; `swing` lifts it, `tip` its end, a moment later.
func _draw_tail(root: Vector2, way: float, curl: float, swing: float, tip: float) -> void:
	if _tl.size() < TAIL_N:
		_tl.resize(TAIL_N)
	var at := root
	var idle := sin(Kit.t * 2.1 + Kit.phase * 4.0) * 0.16
	for i in TAIL_N:
		_tl[i] = _map * at
		var s := (float(i) + 0.5) / float(TAIL_N - 1)
		var a := way + (3.0 * s + 4.7 * s * s * s) * curl + lerpf(swing, tip, s) + idle * s
		var l := 7.6 - 3.2 * s
		at += Vector2(cos(a) * l, sin(a) * l)
	Ink.path(self, _tl, TAIL_W, Kit.line, -1.0, TAIL_N)


func _hold(at: Vector2, way: float) -> void:
	Kit.free = true
	Kit.prop(self, Banana.A_BANANA, 0, 0, _map * Vector2(at.x + 3.0, at.y - 4.0), Vector2.RIGHT.rotated(way), 0.74, false, Kit.fill)
	Kit.free = false


## The lane while the banana is under way: the part it flies over next as it is in the last moment of a warning; the part it
## has flown over and will come back to stays pale; on the way home what is behind it is free.
func _fx_lane(ci: CanvasItem, _u: float) -> void:
	if not _out():
		return
	var a := _ban.from + _ban.way * 12.0
	var b := _ban.from + _ban.way * _ban.len
	if not _ban.back:
		Ink.seg(ci, a, b, LANE_W, Pal.tint(Pal.DANGER, 0.5))
		Ink.disc(ci, a, LANE_W * 0.5, Pal.tint(Pal.DANGER, 0.5))
		Ink.seg(ci, a, b, LANE_W - 5.0, Pal.tint(Pal.DANGER, 0.14))
		Ink.disc(ci, a, LANE_W * 0.5 - 2.5, Pal.tint(Pal.DANGER, 0.14))
	Telegraph.paint_run(ci, _ban.position, a if _ban.back else b, LANE_W)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_side", &"_has", &"_aim", &"_len"]
const KEPT_T: Array[StringName] = [&"_ready_at"]          # moments
const KEPT_P: Array[StringName] = []          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	var d := go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)
	if _out():
		d["banana"] = _ban.keep()
	return d


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
	if d.has("banana") and state == &"wait":
		_ban = Banana.new()
		_ban.take_back(self, d.banana)
		G.fx.lane(_fx_lane, _ban.out_t + _ban.back_t + 0.3)


func mid_attack() -> bool:
	return super.mid_attack() or _out()
