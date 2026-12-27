extends Enemy
## 바나나투수 (monkey): long arms, a cap, and one pitch that he throws again and again. Skill tested: count to TWO.
## Loop: bounds along at 220 to 320 px from the hero, juggles his banana, scratches himself → winds up on one leg like the
## great ones (0.95 s, a lane of 360 x 44 px) → the banana spins out along the lane, slows at its end, turns and COMES BACK
## the same way to his hand: it hurts both ways, once each. Until it is home the lane stays there, pale, stronger where the
## banana is still going to fly. All that time he stands with an empty hand and looks after it: that is the moment to hit him.
## How to beat it: out of the lane and stay out; walk up to him beside it while it is under way.
## Killed while it is out: it falls down and is only a banana skin. Stunned: nobody catches it, he has to pull out another.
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
const FALL_IN := 0.16           # from the lane's end into his hand, if a blow has moved him
const BAN_R := 15.0             # it touches him where the lane says: LANE_W / 2 + half his radius
const CATCH_TIME := 0.34
const PULL_TIME := 0.75         # ... another one, from behind his back
const COOLDOWN := 2.5           # x Tune.tempo
const LEAD := 0.35              # share of the wind-up the lane is thrown ahead of a walking hero (x smart())
const LEAD_MAX := 55.0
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
var _near: Vector2 = Vector2(34.0, -26.0)     # where his hands are on the way to where the pose wants them (looks only)
var _far: Vector2 = Vector2(22.0, -7.0)
var _drawn: float = -1.0
var _map: Transform2D = Transform2D.IDENTITY      # his drawing's own px on the screen, for the arms


func setup() -> void:
	poise = true
	radius = 19.0
	body_h = 74.0
	_side = 1.0 if seed_id % 2 == 0 else -1.0
	_ready_at = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 11) * 0.12


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			if _out():
				set_state(&"wait")         # a blow made him look away for a moment
			elif not _has:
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
				_ready_at = G.t + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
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
		var pl := world.player
		var v := pl.position + (pl.vel * (WINDUP * LEAD * smart())).limit_length(LEAD_MAX) - position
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
	if position.distance_squared_to(from) > 0.001:
		_moving = true
		_bound += dt * BOUND
	else:
		_bound = 0.0
		if _resting():
			intent = &"wait"


## Every few seconds he stays where he is for a moment: to scratch himself.
func _resting() -> bool:
	return fposmod(G.t + float(seed_id % 17) * 0.31, 3.6) < 0.85


func _pace(dt: float, d: float, beat: float) -> void:
	if d < 1.0:
		return
	var v := to_player() / d
	var px := move_speed() * PACE * beat * dt
	var to := leashed(Mx.clamp_to_rect(position + Vector2(-v.y, v.x) * _side * px, Cfg.ARENA, Cfg.ARENA_PAD + 20.0))
	if to.distance_to(position) < px * 0.4:
		_side = -_side
		return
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
	G.fx.dust(position + t.dir * 14.0, 3, 90.0, t.dir)
	G.fx.custom(_fx_lane, _ban.out_t + _ban.back_t + 0.3, true)
	Sfx.play(&"enemy_shot", 0.6, 0.8)
	set_state(&"wait")


## It is back in his hand.
func _caught() -> void:
	_ban = null
	_has = true
	lane_on = false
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

	func launch(e: Enemy, p0: Vector2, dir: Vector2, l: float, t_out: float) -> void:
		who = e
		world = e.world
		from = p0
		way = dir
		len = maxf(l - LANE_W * 0.5, 1.0)      # (its round end is the lane's end)
		out_t = t_out
		back_t = t_out * BACK_TIME / OUT_TIME
		team = 1
		amount = e.dmg
		radius = BAN_R
		height = 34.0
		knock = 46.0
		max_range = len
		position = p0
		vel = dir * (len / t_out * 1.5)
		material = Ink.mat()
		world.ents.add_child(self)
		world.projectiles.append(self)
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

	func _draw() -> void:
		if lost and not _home and _end_t >= FALL:
			# what is left of it: a skin
			var k := 1.0 - smoothstep(FALL + LIE - 0.12, FALL + LIE, _end_t)
			Brush.put(self, A_BANANA, 1, 0, Vector2(0.0, -4.0), Vector2.RIGHT, Kit.PIC * k * (1.0 + 0.25 * Kit.spring(_end_t - FALL, 4.0, 9.0)), Kit.GREY_L)
			return
		if not lost:
			Brush.put(self, Projectile.A_DAB, 0, 2, Vector2.ZERO, Vector2.RIGHT, radius * 1.1, Pal.tint(Pal.DANGER, SPOT), Brush.FLAT, 0.42)
		Brush.put(self, A_BANANA, 0, 0, Vector2(0.0, -height), Vector2.RIGHT.rotated(spin), Kit.PIC * (1.12 if not lost else 1.0), Kit.GREY_L if lost else Pal.DANGER)


# ======== LOOK ========
# Three drawings of him (standing, the wind-up on one leg, hanging over after the throw); his long arms are the game's, so
# the banana is always really in a hand.

static var A_BODY := Brush.art(&"foes", &"monkey")

const SHOULDER: Array[Vector2] = [Vector2(1.0, -37.0), Vector2(-8.0, -39.0), Vector2(7.0, -36.0)]
const EYES: Array[Vector2] = [Vector2(6.5, -57.0), Vector2(-3.0, -60.0), Vector2(19.0, -49.5)]
const ARM_W := 4.4


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var acting := live and stun_t <= 0.0 and stagger_t <= 0.0
	var pose := 0
	var act := Kit.breathe(0.03, 3.4)
	var lean := 0.0
	var turn := 0.0
	var up := Vector2.ZERO
	# the hands: far, near, and what the near one does with the banana
	var far := Vector2(22.0, -7.0)
	var near := Vector2(34.0, -26.0)
	var bend := Vector2(-2.0, 13.0)            # which way the near elbow sticks out
	var fend := Vector2(6.0, 4.0)
	var ban := Vector2.INF
	var ban_way := 0.35
	var eye := Kit.AUTO
	if _has:
		ban = near
	if not live:
		pass
	elif acting:
		match state:
			&"wind":
				var w := clampf(st / (WINDUP * windup_mul()), 0.0, 1.0)
				if w < 0.26:
					# he looks over his shoulder and brings both hands together
					var u := smoothstep(0.0, 0.2, w)
					near = near.lerp(Vector2(24.0, -35.0), u)
					far = far.lerp(Vector2(25.0, -32.0), u)
					lean = -0.1 * u
				else:
					# up on one leg, the banana far behind his head; he hangs there, and tips
					pose = 1
					var u := smoothstep(0.26, 0.45, w)
					var tip := smoothstep(0.82, 1.0, w)
					near = Vector2(-2.0, -84.0).lerp(Vector2(-45.0, -60.0), u)
					bend = Vector2(-10.0, -12.0)
					far = Vector2(34.0, -52.0)
					fend = Vector2(2.0, 8.0)
					lean = -0.1 * u + 0.34 * tip
					turn = sin(Kit.t * 26.0) * 0.012 * (1.0 - tip)
					act *= Kit.stretch(0.07 * u)
				ban = near
				ban_way = -0.7
			&"wait":
				if _out():
					var v := (_ban.position - position).limit_length(1.0)
					Kit.look = Vector2(v.x * float(facing), v.y)
				if st < 0.26:
					pose = 2
					near = Vector2(42.0, -20.0).lerp(Vector2(33.0, -6.0), st / 0.26)
					bend = Vector2(8.0, -8.0)
					far = Vector2(-14.0, -42.0)
					fend = Vector2(-4.0, 6.0)
				else:
					# an empty hand held out after it, up on his toes: it must come back, it always does
					near = Vector2(42.0, -42.0 + sin(Kit.t * 9.0) * 3.0)
					bend = Vector2(-2.0, 7.0)
					far = Vector2(-4.0, -6.0)
					fend = Vector2(-10.0, 0.0)
					lean = 0.14
					up.y = -absf(sin(Kit.t * 6.5)) * 3.0
			&"catch":
				var u := smoothstep(0.0, 0.1, st)
				near = Vector2(40.0, -60.0).lerp(Vector2(34.0, -26.0), smoothstep(0.12, CATCH_TIME, st))
				bend = Vector2(4.0, 12.0)
				lean = -0.12 * u * (1.0 - smoothstep(0.15, CATCH_TIME, st))
				ban = near
			&"pull":
				# round behind his back, a moment of digging, and there is another
				near = Vector2(-20.0, -22.0 + sin(Kit.t * 24.0) * 2.0) if st < PULL_TIME * 0.7 else Vector2(34.0, -58.0)
				bend = Vector2(-12.0, 4.0) if st < PULL_TIME * 0.7 else Vector2(4.0, 12.0)
				if st >= PULL_TIME * 0.7:
					ban = near
				lean = 0.08
			_:
				if _moving:
					# bounding: up on both feet, the long arms swing to the floor
					var k := absf(sin(_bound))
					up.y = -k * 9.0
					act *= Kit.stretch(0.16 * (k - 0.45))
					far = Vector2(14.0 + 12.0 * k, -4.0 - 14.0 * k)
					near = Vector2(27.0 + 9.0 * k, -14.0 - 24.0 * k)
					lean = 0.1 * cos(_bound)
					ban = near
				elif _resting():
					# a good long scratch behind the ear
					near = Vector2(-20.0 + sin(Kit.t * 30.0) * 3.5, -62.0 + cos(Kit.t * 30.0) * 2.5)
					bend = Vector2(-22.0, 2.0)
					far = Vector2(31.0, -20.0)
					ban = far
					lean = -0.07
					eye = Kit.SHUT
				else:
					# he throws it up and catches it, and does not even look
					var u := fposmod(Kit.t * 1.55 + Kit.phase, 1.0)
					var h := 4.0 * u * (1.0 - u)
					near.y += (1.0 - h) * 5.0
					ban = near + Vector2(0.0, -5.0 - h * 38.0)
					ban_way = 0.35 + u * TAU
	elif stagger_t > 0.0:
		lean = Kit.recoil(self)
		near = Vector2(32.0, -56.0)
		far = Vector2(-28.0, -50.0)
		ban = near if _has else Vector2.INF
	else:
		lean = sin(Kit.t * 6.0) * 0.12
		near = Vector2(24.0, -7.0)
		far = Vector2(-6.0, -6.0)
		ban = near if _has else Vector2.INF
	# the hands glide to where the pose wants them; what they hold goes with them
	var k := 1.0 - exp(-maxf(Kit.t - _drawn, 0.0) * 26.0) if _drawn >= 0.0 and live else 1.0
	_drawn = Kit.t
	_near = _near.lerp(near, k)
	_far = _far.lerp(far, k)
	var in_far := ban == far
	if ban != Vector2.INF:
		ban += _far - far if in_far else _near - near
	# where the picture is going to be: the far arm hangs on it before it is drawn
	var q := Kit.sq * act
	_map = Transform2D(Vector2(q.x, 0.0).rotated(turn), Vector2(-lean * q.y, q.y).rotated(turn), up)
	var sh := SHOULDER[pose]
	_arm(sh + Vector2(-2.0, 1.0), _far, fend)
	if in_far:
		_hold(ban, ban_way)
	Kit.pic(self, A_BODY, pose, Kit.boil(2), up, act, lean, turn)
	if eye == Kit.SHUT:
		Kit.eyes_on(self, EYES[pose].x, EYES[pose].y, 8.6, 4.4, Kit.Eye.DOT, eye)
	else:
		Kit.eyes_on(self, EYES[pose].x, EYES[pose].y, 8.6, 4.4, Kit.Eye.BALL)
	if ban != Vector2.INF and not in_far:
		_hold(ban, ban_way)
	_arm(sh, _near, bend)


## A long arm from the body's point `a` to `b`, its elbow pushed out by `bend`; a fist at its end.
func _arm(a: Vector2, b: Vector2, bend: Vector2) -> void:
	var m := (a + b) * 0.5 + bend * 1.6
	Kit.curve(self, _map * a, _map * m, _map * b, ARM_W)
	Kit.ball(self, _map * b, 5.6)


func _hold(at: Vector2, way: float) -> void:
	Kit.prop(self, Banana.A_BANANA, 0, 0, _map * Vector2(at.x + 3.0, at.y - 4.0), Vector2.RIGHT.rotated(way), 0.74, false, Kit.fill)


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
