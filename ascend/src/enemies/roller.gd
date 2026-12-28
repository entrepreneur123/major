extends Enemy
## 콩벌레 (roller) — a pill bug that turns itself into a ball. Skill tested: read a whole path, not just its first piece.
## Loop: potter about 150–330 px from the hero, a few steps, a stop, the feelers feel the floor → curl up and spin on
## the spot for 0.9 s while its WHOLE way lies on the ground: a lane through the hero and on to the wall, and what
## the wall makes of it, at most two bounces, 900 px in all → roll down it at 560 px/s: the BALL is the hit, once a
## roll; every piece of the way stays lit until the ball has passed → it comes to rest ON ITS BACK and kicks for
## 1.2 s, taking +50 % damage (the punish window) → flips over, 3.4 s cooldown.
## How to beat it: step off the first lane to the side the second one does not come back through; then go and hit it.
## Each piece is a warning of its own that goes off when the ball gets there (lane_speed: Escape and the bot know when
## that is). From heat 4 on the first lane more and more often goes through the place a running hero will have reached by the time
## the ball is there (Enemy.mark). Takes a "charge" slot like a charger.

const NEAR := 70.0               # closer than this it backs off first: there is no way to lay a lane
const FAR := 430.0
const WINDUP := 0.9
const CURL := 0.2                # of which this much is spent rolling up
const WAY := 900.0               # px it rolls in all
const LEGS := 3                  # pieces of the way: two bounces
const LEG_MIN := 46.0            # a piece shorter than this (a corner) is not worth a bounce: it stops there
const LANE_W := 44.0
const SPEED := 560.0
const KNOCK := 120.0
const NOSE := 18.0               # the hit leads the ball's middle by this much
const NARROW := 0.26             # a way this close to straight up, down or across comes back over itself: it looks for a
const PATIENCE := 1.8            # ... slant first, for this many seconds
const BELLY := 1.2
const BELLY_VULN := 0.5
const FLIP := 0.28
const COOLDOWN := 3.4            # x Tune.tempo
const BALL_R := 19.5

var _cd_until: float = 0.0
var _n: int = 0                  # the pieces of its way: how many, and each one's start, direction, length
var _from: PackedVector2Array = PackedVector2Array()
var _dir: PackedVector2Array = PackedVector2Array()
var _len: PackedFloat32Array = PackedFloat32Array()
var _leg: int = -1               # the piece it is on (-1: it has not left yet)
var _run: float = 0.0            # px along it
var _spun: float = 0.0           # px rolled in all: turns the ball
var _hit_done: bool = false
var _goal: Vector2 = Vector2.ZERO
var _walk_until: float = 0.0
var _stop_until: float = 0.0
var _way_round: float = 1.0
var _fx_t: float = 0.0
# looks only, in figure space (px of the drawing, x forward): its head and the tips of its feelers are on springs
var _head: Vector2 = Vector2.ZERO    # how far its head is from where it hangs, and how fast it goes
var _head_v: Vector2 = Vector2.ZERO
var _tip: PackedVector2Array = PackedVector2Array([Vector2(56, -8), Vector2(50, -30)])
var _tip_v: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _struck: float = -9.0        # when it was last struck; when it last got back on its feet; when it was last drawn, where, in which state
var _up_at: float = -9.0
var _seen: float = -9.0
var _seen_at: Vector2 = Vector2.ZERO
var _was: StringName = &""
var _hop: float = 0.0            # px it is off the floor besides z
var _knock: float = 0.0          # on its back: how far a blow has set it rocking
var _knock_v: float = 0.0
var _mo: Vector2 = Vector2.ZERO      # the drawing's mapping for what is drawn before the shell (_at)
var _mx: Vector2 = Vector2.RIGHT
var _my: Vector2 = Vector2.DOWN


func setup() -> void:
	radius = 23.0
	body_h = 42.0
	poise = true
	_from.resize(LEGS)
	_dir.resize(LEGS)
	_len.resize(LEGS)
	_way_round = 1.0 if seed_id % 2 == 0 else -1.0
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 9) * 0.1


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_idle(dt)
		&"curl":
			if telegraphs.is_empty():
				# the warning was taken away (the hero died, the stage ended): stand down
				_stand_down()
				return
			if st > CURL:
				_fx_t -= dt
				if _fx_t <= 0.0:
					_fx_t = 0.14
					G.fx.foe_dust(position - _dir[0] * 16.0, 2, 120.0, -_dir[0])
		&"roll":
			_think_roll(dt)
		&"belly":
			if st >= BELLY:
				no_flinch = is_champ
				_cd_until = G.t + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
				Sfx.play(&"enemy_leap", 0.4, 1.2)
				set_state(&"flip")
		&"flip":
			var u := clampf(st / FLIP, 0.0, 1.0)
			z = sin(u * PI) * 26.0
			if u >= 1.0:
				z = 0.0
				pop_squash(1.25, 0.78)
				G.fx.foe_dust(position, 3)
				set_state(&"idle")


# --- pottering about ----------------------------------------------------------------------------------------

func _think_idle(dt: float) -> void:
	var pl := world.player
	var v := pl.position - position
	var d := v.length()
	if G.t >= _cd_until and not pl.dead and d >= NEAR and d <= FAR:
		var at := Mx.clamp_to_rect(mark(wind_of(WINDUP) - NOSE / SPEED, SPEED), Cfg.ARENA, Cfg.ARENA_PAD)
		if at.distance_to(position) < 40.0:
			at = pl.position
		var n := (at - position).normalized()
		_lay(n)
		if (minf(absf(n.x), absf(n.y)) >= NARROW or G.t > _cd_until + PATIENCE) and want_token(false, true):
			_start()
			return
	intent = &"prowl"
	if G.t < _stop_until:
		face_player()                       # it stands there and feels the floor
		separate(dt)
		return
	if G.t >= _walk_until:
		_pick_goal(d)
	var left := walk_to(_goal, dt, 1.0 if d < FAR else 1.5)
	if left < 10.0:
		_walk_until = G.t
	if G.t >= _walk_until and d < FAR:
		_stop_until = G.t + 0.4 + 0.3 * G.rng.randf()


## The next few steps: a place round the hero, some way on, neither under his feet nor out of his sight.
func _pick_goal(d: float) -> void:
	var pp := world.player.position
	var v := (position - pp) / maxf(d, 1.0)
	if G.rng.randf() < 0.25:
		_way_round = -_way_round
	var a := v.angle() + _way_round * (0.35 + 0.4 * G.rng.randf())
	a = lerpf(a, (floorf(a / (PI * 0.5)) + 0.5) * PI * 0.5, 0.6)        # rather on a slant from him than straight above or beside
	var to := pp + Mx.dir(a) * clampf(d, 170.0, 300.0)
	var box := Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD + 24.0)
	if box.distance_squared_to(to) > 900.0:
		_way_round = -_way_round            # the wall: the other way round next time
	_goal = box
	_walk_until = G.t + 0.9 + 0.6 * G.rng.randf()


## A walk-in to its post: on its feet, no hopping.
func on_march(_dt: float, _px: float) -> void:
	pass


# --- the way ------------------------------------------------------------------------------------------------

## Lays the whole way from here along `d`: through the hero to the wall, and what the walls make of it.
func _lay(d: Vector2) -> void:
	var lo := Cfg.ARENA.position + Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	var hi := Cfg.ARENA.end - Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	var p := position
	var left := WAY
	_n = 0
	while _n < LEGS and left >= LEG_MIN:
		var tx := INF
		var ty := INF
		if absf(d.x) > 0.0001:
			tx = ((hi.x if d.x > 0.0 else lo.x) - p.x) / d.x
		if absf(d.y) > 0.0001:
			ty = ((hi.y if d.y > 0.0 else lo.y) - p.y) / d.y
		var to_wall := maxf(minf(tx, ty), 0.0)
		var l := minf(left, to_wall)
		if l < LEG_MIN and _n > 0:
			break
		_from[_n] = p
		_dir[_n] = d
		_len[_n] = l
		_n += 1
		p += d * l
		left -= l
		if tx <= to_wall + 0.5:
			d.x = -d.x
		if ty <= to_wall + 0.5:
			d.y = -d.y


func plan(c: Telegraph) -> bool:
	_shape(c, 0, WINDUP * windup_mul())
	return true


func plan_rest(also: Array[Telegraph]) -> void:
	var t := WINDUP * windup_mul()
	for i in range(1, _n):
		t += _len[i - 1] / SPEED
		var c := Telegraph.new()
		c.owner = self
		_shape(c, i, t)
		also.append(c)


func _shape(c: Telegraph, i: int, sec: float) -> void:
	c.shape = Telegraph.Shape.STRIP
	c.pos = _from[i]
	c.dir = _dir[i]
	c.length = _len[i]
	c.width = LANE_W
	c.dur = sec


func lane_speed() -> float:
	return SPEED


func _start() -> void:
	_leg = -1
	_hit_done = false
	_fx_t = 0.0
	_face(_dir[0])
	var sec := 0.0
	for i in _n:
		var t := warn_strip(_from[i], _dir[i], _len[i], LANE_W, WINDUP, dmg, {"on_fire": _next_leg, "heavy": true, "silent": i > 0})
		t.dur += sec                        # it goes off when the ball gets there
		sec += _len[i] / SPEED
	set_state(&"curl")
	Sfx.play(&"shield_up", 0.35, 1.3)


## A piece of the way goes off: the ball is at its start. From here on the ball is the hit, not the strip.
func _next_leg(_t: Telegraph) -> void:
	if dead or (state != &"curl" and state != &"roll") or _leg + 1 >= _n:
		return
	_leg += 1
	_run = 0.0
	position = _from[_leg]
	_face(_dir[_leg])
	armor = true
	push = Vector2.ZERO
	lane_on = true
	lane_from = _from[_leg]
	lane_dir = _dir[_leg]
	lane_len = _len[_leg]
	lane_w = LANE_W
	lane_t0 = G.t
	if _leg == 0:
		_spun = 0.0
		set_state(&"roll")
		Sfx.play(&"charger_rush", 0.6, 1.25)
		pop_squash(1.3, 0.76)
		G.fx.foe_dust(position, 6, 170.0, -_dir[0])
		G.fx.lane(_fx_way, 3.0)
	else:
		_fx_bounce()


func _think_roll(dt: float) -> void:
	var prev := _run
	_run = minf(_len[_leg], _run + SPEED * dt)
	_spun += _run - prev
	var d := _dir[_leg]
	position = _from[_leg] + d * _run
	var pl := world.player
	if not _hit_done and not pl.dead:
		# the area the strip showed (a warning pads its shape by half the hero's radius), swept by the ball
		var a := _from[_leg] + d * maxf(prev - 8.0, 0.0)
		var b := _from[_leg] + d * minf(_run + NOSE, _len[_leg])
		if Mx.seg_dist(pl.position, a, b) <= LANE_W * 0.5 + Cfg.PLAYER_RADIUS * 0.5:
			_hit_done = true
			_ram(pl, d)
	_fx_t -= dt
	if _fx_t <= 0.0:
		_fx_t = 0.05
		G.fx.foe_dust(position - d * 14.0, 1, 80.0, -d)
	if _run >= _len[_leg] and (_leg + 1 >= _n or telegraphs.is_empty()):
		_come_to_rest(d)


func _ram(pl: Player, d: Vector2) -> void:
	var lat := d.orthogonal()
	if (pl.position - position).dot(lat) < 0.0:
		lat = -lat
	# bowled over: forward and out of the lane
	if world.hurt_player(dmg, pl.position - (d + lat * 0.7).normalized() * 30.0, KNOCK, true):
		G.fx.star(pl.chest(), 62.0, 8, Pal.ENEMY, 0.14)
		G.fx.shake(0.2)


func _come_to_rest(d: Vector2) -> void:
	_off_the_way()
	knockback(d, 24.0)
	_lie_down(BELLY)
	G.fx.foe_dust(position + d * 14.0, 5, 130.0, d)
	Sfx.play(&"jump_land", 0.6, 1.15)


## On its back. Struck there it slides, but it does not get its feet under it any sooner.
func _lie_down(sec: float) -> void:
	no_flinch = true
	add_vuln(&"belly", BELLY_VULN, sec)
	set_state(&"belly")
	pop_squash(1.3, 0.7)


func _off_the_way() -> void:
	armor = false
	lane_on = false
	release_token()


func _stand_down() -> void:
	_off_the_way()
	_cd_until = maxf(_cd_until, G.t + 1.0)
	set_state(&"idle")


func _face(d: Vector2) -> void:
	if absf(d.x) > 0.05:
		facing = 1 if d.x > 0.0 else -1


## A stun that goes through a rolling ball leaves it on its back; on its back it stays there.
func stun(sec: float) -> void:
	var was := state
	var t := st
	super.stun(sec)
	if state == was or is_boss:
		return
	z = 0.0
	if was == &"roll":
		_off_the_way()
		_lie_down(BELLY)
	elif was == &"belly":
		set_state(&"belly")
		st = t
	else:
		_stand_down()


func stare(sec: float) -> void:
	if state != &"belly" and state != &"flip":
		super.stare(sec)


func on_flinch() -> void:
	_off_the_way()
	z = 0.0


# ======== LOOK ========
# A low back of plates that glides; under its hem a row of feet runs in a wave, moved by the ground it covers (mo.px: four beats of six a
# foot stands and goes back with the floor); in front a head that comes out from under the first plate and goes back in, and two feelers
# whose tips are always somewhere else than the head (_springs).
#   idle    walking: the head goes ahead of it, nose low, the feelers tap the floor by turns. Stopped: the head comes out and up and looks
#           here and there, the feelers after it. Turning: half-way round it looks at us. Struck: the head goes in, and comes out again when
#           it thinks it is safe
#   curl    it starts, bends, shuts with a hop: a ball. The ball rolls back a little way from its lane, digs in and spins up until
#           its plates are only streaks
#   roll    the ball, jumping a little on the floor, and further off a wall
#   belly   it falls open on its back; all its legs shoot out stiff. They kick; it looks at them; they kick for all they are worth, it rocks,
#           further and further, and
#   flip    over, rolled up in the air, and down on its feet. It shakes itself

static var A_BODY := Brush.art(&"foes", &"roller")
static var A_HEAD := Brush.art(&"foes", &"roller_head")
static var A_FEET := Brush.art(&"foes", &"roller_feet")
static var A_FRONT := Brush.art(&"foes", &"roller_front")
static var A_CURL := Brush.art(&"foes", &"roller_curl")
static var A_BALL := Brush.art(&"foes", &"roller_ball")
static var A_BELLY := Brush.art(&"foes", &"roller_belly")
static var A_LINE := Brush.art(&"foes", &"roller_line")

const BEAT := 1.78               # px of the floor under one beat of its feet (as they are drawn)
const NECK := Vector2(28.0, -20.0)
const START := 0.06              # curl: it starts at the thought ...
const BEND := 0.12               # ... bends until this, and is shut at CURL
const DRAW_BACK := 14.0          # px the ball rolls back before it goes
const OPEN := 0.13               # belly: it has fallen open
const ROCK := 13.0

# where its head and its feelers go while it stands and feels about, one after the other in no order anybody would see
const PEER: PackedVector2Array = [Vector2(4, -6), Vector2(6, -1), Vector2(2, -8), Vector2(5, 3), Vector2(3, -5)]
const FEEL: PackedVector2Array = [Vector2(60, -4), Vector2(49, -2), Vector2(64, -24), Vector2(54, -47), Vector2(41, -55), Vector2(62, -37), Vector2(56, -3)]
const HIPS: PackedFloat32Array = [-25.0, -15.5, -6.0, 3.5, 13.0, 21.5]


## The world puts its flat mark on the floor under a hop.
func air_h() -> float:
	return maxf(z, _hop * draw_scale)


func draw_body() -> void:
	Kit.begin(self)
	_hop = 0.0
	if dying_t >= 0.0:
		_turned(A_CURL, 1, 0, 0.0, Vector2(0.0, -BALL_R), Kit.sq)        # it dies as it lived: rolled up
		return
	var dt := clampf(Kit.t - _seen, 0.0, 0.05)
	if Kit.t - _seen > 0.25:
		_was = state
		_seen_at = position
	_seen = Kit.t
	if not preview:
		if just_struck():
			_struck = G.t
			_knock_v += 3.4 * (hurt_dir.x * float(facing) if absf(hurt_dir.x) > 0.3 else 1.0)
		if state != _was:
			if state == &"idle":
				# out of the ball: the head comes out last
				_up_at = G.t
				_head = Vector2(-13.0, 3.0)
				_tip[0] = Vector2(16.0, -46.0)
				_tip[1] = Vector2(8.0, -44.0)
			elif state == &"belly":
				_knock = 0.0
				_knock_v = 0.0
				_head = Vector2(-9.0, 0.0)
				_tip[0] = Vector2(30.0, -24.0)
				_tip[1] = Vector2(30.0, -20.0)
			_was = state
		match state:
			&"curl":
				if st >= START:
					_draw_curl()
					return
			&"roll":
				_draw_roll()
				return
			&"belly":
				_draw_belly(dt)
				return
			&"flip":
				# from its back over its nose: open, shut, open
				var q := clampf(st / FLIP, 0.0, 1.0)
				_turned(A_CURL, 1 if q > 0.24 and q < 0.72 else 0, 0, lerpf(PI - 0.26, TAU, Mx.ease(Mx.E.IN_OUT_QUAD, q)), Vector2(0.0, -21.0), Kit.sq)
				return
	_draw_walk(dt)


func _draw_walk(dt: float) -> void:
	var live := not preview
	var going := mo.gait if live else 0.0
	var px := mo.px / draw_scale if live else 0.0
	var act := Vector2.ONE
	var lean := 0.0
	var rot := 0.0
	var head := Vector2.ZERO
	var t0 := Vector2.ZERO
	var t1 := Vector2.ZERO
	var alarm := live and state == &"curl"
	var hurt := clampf((0.62 - (G.t - _struck)) / 0.34, 0.0, 1.0) if live else 0.0
	if Kit.mood == Kit.SHUT:
		# out of its wits: flat on the floor, chin and feelers too
		act = Vector2(1.07, 0.86 + 0.03 * sin(G.t * 6.5 + 1.0))
		head = Vector2(2.0 + 2.5 * sin(G.t * 6.5 - 1.0), 7.0)
		t0 = Vector2(57.0, -1.0)
		t1 = Vector2(50.0, -1.0)
		rot = 0.05 * sin(G.t * 6.5)
	elif alarm:
		act = Vector2(1.1, 0.84)
		head = Vector2(-5.0, 1.0)
		t0 = Vector2(38.0, -64.0)
		t1 = Vector2(26.0, -62.0)
	elif hurt > 0.0:
		# the head goes in, the back up; the feelers lie down along it
		act = Vector2(1.0 - 0.13 * hurt, 1.0 + 0.1 * hurt)
		head = Vector2(-12.0 * hurt + 2.0, 2.0)
		t0 = Vector2(18.0, -47.0)
		t1 = Vector2(10.0, -45.0)
	elif going > 0.3:
		# the head goes first, the back is drawn after it; one feeler is on the floor while the other one goes forward
		var a := px * 0.17
		head = Vector2(3.0 + 2.2 * sin(a), 1.6 + 1.2 * cos(a))
		act = Vector2(1.0 + 0.035 * sin(a - 1.1), 1.0 - 0.03 * sin(a - 1.1))
		var b := px * 0.105
		t0 = Vector2(57.0 + 7.0 * sin(b), -2.0 - 22.0 * maxf(0.0, cos(b)))
		t1 = Vector2(53.0 - 7.0 * sin(b), -2.0 - 22.0 * maxf(0.0, -cos(b)))
	else:
		var now := Kit.t + Kit.phase * 2.0
		var slow := 1.15 if not live or posted else 0.42
		var n := int(now / slow) + seed_id
		head = PEER[(n * 3) % 5]
		t0 = FEEL[(int(now / (slow * 0.71)) * 4 + seed_id) % 7]
		t1 = FEEL[(int(now / (slow * 0.93)) * 5 + seed_id + 3) % 7] - Vector2(5.0, 0.0)
		act = Kit.breathe(0.028, 3.4)
	var shook := G.t - _up_at
	if live and shook < 0.5:
		lean = 0.2 * sin(shook * 38.0) * exp(-7.0 * shook) * smoothstep(0.03, 0.1, shook)
	if dt > 0.0:
		_springs(head, t0, t1, dt)
	rot -= 0.006 * clampf(-_head.y, 0.0, 8.0)
	var w := absf(mo.face) if live else 1.0
	if w < 0.62:
		# half-way round it looks at us. (The world makes it narrow: this drawing is as wide as it is)
		Kit.free = true
		Kit.pic(self, A_FRONT, 0, 0, Vector2.ZERO, act * Vector2(1.0 / maxf(w, 0.1), 1.0))
		Kit.free = false
		return
	var base := Vector2(-7.0, 0.0)
	_map(base, act, lean + Kit.tilt, rot)
	Brush.stamp(self, A_FEET, posmod(int(px / BEAT), 6), 0, base, Vector2(_mx.x * Kit.PIC, 0.0), Vector2(0.0, Kit.PIC * Kit.sq.y), Kit.line, Brush.FLAT)
	_draw_head(1.0)
	Kit.pic(self, A_BODY, 0, 0, base, act, lean, rot)
	if _head.x > -4.0:
		Kit.eyes_on(self, 32.0 + _head.x, -20.5 + _head.y, 0.0, 5.6, Kit.Eye.BALL)


## Head and feelers, behind the shell. `side` 1 = on its feet, -1 = on its back.
func _draw_head(side: float) -> void:
	if not Kit.solid:
		var root := _at(34.0 + _head.x, (-29.0 if side > 0.0 else -8.0) + _head.y)
		if side > 0.0:
			_line(root - Vector2(4.0, 0.0), _at(_tip[1].x, _tip[1].y), 1, 15.0)      # (on its back it lies on this one)
		_line(root, _at(_tip[0].x, _tip[0].y), 1, 15.0)
	Kit.free = true
	Kit.prop(self, A_HEAD, 0, 0, _at(NECK.x + _head.x, (NECK.y if side > 0.0 else -15.0) + _head.y), _mx.rotated(_head.y * 0.03).normalized(), 1.0, side < 0.0)
	Kit.free = false


func _map(base: Vector2, act: Vector2, lean: float, rot: float) -> void:
	var s := Kit.sq * act
	_mo = base
	_mx = Vector2(s.x, 0.0).rotated(rot)
	_my = Vector2(-lean * s.y, s.y).rotated(rot)


func _at(x: float, y: float) -> Vector2:
	return _mo + _mx * x + _my * y


## A leg (0) or a feeler (1) from one point to another: `half` is half of what its drawing is long. It stays as thick as it is.
func _line(from: Vector2, to: Vector2, f: int, half: float) -> void:
	var d := to - from
	var up := d.orthogonal().normalized() * Kit.PIC
	if up.y < 0.0:
		up = -up
	Brush.stamp(self, A_LINE, f, 0, from + d * 0.5, d * (Kit.PIC * 0.5 / half), up, Kit.line, Brush.FLAT)


## The head and the two tips go where they are wanted, each like the thing it is: the head soft, the feelers like wires that whip.
func _springs(head: Vector2, t0: Vector2, t1: Vector2, dt: float) -> void:
	var d := (position - _seen_at) / draw_scale
	_seen_at = position
	d.x *= float(facing)
	if d.length_squared() > 900.0:
		d = Vector2.ZERO
	_tip[0] -= d * 0.7
	_tip[1] -= d * 0.7
	_head_v += ((head - _head) * 300.0 - _head_v * 21.0) * dt
	_head += _head_v * dt
	_tip_v[0] += ((t0 - _tip[0]) * 380.0 - _tip_v[0] * 17.0) * dt
	_tip[0] += _tip_v[0] * dt
	_tip_v[1] += ((t1 - _tip[1]) * 300.0 - _tip_v[1] * 15.0) * dt
	_tip[1] += _tip_v[1] * dt


## A round drawing turned by `ang` about its middle `c`. The squash is the body's, not the drawing's: it is laid on after the turn.
func _turned(a: Brush.Art, frame: int, hand: int, ang: float, c: Vector2, s2: Vector2) -> void:
	var sx := s2.x / (maxf(absf(mo.face), 0.2) if not preview else 1.0)      # (a ball does not get narrow when it turns)
	var ax := Vector2(cos(ang), sin(ang)) * Kit.PIC
	c.y *= s2.y
	Brush.stamp(self, a, frame, hand, c, Vector2(ax.x * sx, ax.y * s2.y), Vector2(-ax.y * sx, ax.x * s2.y),
			Kit.line if Kit.solid else Kit.shade, Brush.FLAT if Kit.solid else Brush.FOE)


func _draw_curl() -> void:
	var full := WINDUP * windup_mul()
	var c := Vector2(0.0, -BALL_R - 1.5)
	_hop = 11.0 * sin(clampf((st - START) / 0.17, 0.0, 1.0) * PI)
	c.y -= _hop
	if st < CURL:
		var u := (st - START) / (CURL - START)
		_turned(A_CURL, 0 if st < BEND else 1, 0, 0.5 * u * u, c, Kit.sq * Kit.stretch(0.08 * sin(u * PI)))
		return
	# down it comes; back from the lane; and there it spins, digging in, until it is let go
	var land := st - START - 0.17
	var s2 := Kit.sq
	if land > 0.0:
		s2 *= Kit.stretch(-0.2 * exp(-13.0 * land) * cos(land * 30.0))
	var back := DRAW_BACK * (smoothstep(CURL + 0.05, CURL + 0.26, st) - smoothstep(full - 0.07, full, st))
	var s := maxf(st - CURL - 0.2, 0.0)
	var ang := 0.5 - back / BALL_R + s * 3.0 + s * s * 46.0
	var hard := clampf(s / 0.35, 0.0, 1.0)
	s2 *= Kit.stretch(-0.07 * hard + 0.03 * sin(st * 71.0) * hard)
	c += Vector2(_dir[0].x * float(facing), _dir[0].y) * (-back / draw_scale)
	c.x += sin(st * 83.0) * 1.3 * hard
	var fast := s * 92.0 > 13.0
	_turned(A_BALL, 1 if fast else 0, int(st * 22.0) % 2 if fast else 0, ang, c, s2)


func _draw_roll() -> void:
	# it jumps on every knot of the floor, and off a wall in one bound
	_hop = 4.0 * absf(sin(_spun / 47.0))
	if _leg > 0:
		_hop = maxf(_hop, 14.0 * sin(clampf(_run / 85.0, 0.0, 1.0) * PI))
	var d := _dir[_leg] if _leg >= 0 else Vector2.RIGHT
	var along := absf(d.x) - absf(d.y)
	_turned(A_BALL, 1, int(_spun / 34.0) % 2, _spun / BALL_R, Vector2(0.0, -BALL_R - 1.5 - _hop), Kit.sq * Kit.stretch(-0.05 * along))


func _draw_belly(dt: float) -> void:
	if st < OPEN:
		# the ball falls open on its back
		var u := st / OPEN
		_turned(A_CURL, 1 if u < 0.5 else 0, 0, lerpf(PI - 1.5, PI, 1.0 - (1.0 - u) * (1.0 - u)), Vector2(0.0, -21.0), Kit.sq)
		_seen_at = position
		return
	var limp := stun_t > 0.0
	# they kick, it stops to look, they kick again, and it goes further over each time; the last time back is where it takes off from
	var one := smoothstep(0.3, 0.38, st) * (1.0 - smoothstep(0.6, 0.68, st))
	var two := smoothstep(0.82, 0.9, st)
	var kick := 0.0 if limp else maxf(maxf(one, two), clampf((0.4 - (G.t - _struck)) * 5.0, 0.0, 1.0))
	var rock := 0.0 if limp else -cos((st - BELLY) * ROCK) * (0.15 * one + 0.26 * two * smoothstep(0.8, 1.15, st))
	if not limp:
		rock += 0.1 * sin((st - OPEN) * 20.0) * exp(-9.0 * (st - OPEN))
	if dt > 0.0:
		_knock_v += (-90.0 * _knock - 3.5 * _knock_v) * dt
		_knock = clampf(_knock + _knock_v * dt, -0.4, 0.4)
	else:
		rock += 0.07 * sin(G.t * 6.0)
	rock += _knock
	var out := 1.0 - exp(-24.0 * (st - OPEN)) * cos((st - OPEN) * 34.0)      # how far its legs are out: they shoot out, too far, back
	var rest := smoothstep(0.24, 0.32, st) * (1.0 - kick)                      # they have had enough for the moment
	if limp:
		rest = 1.0
	var head := Vector2(2.5 * sin(st * 31.0) * kick, 1.0) if not limp else Vector2(2.0, 5.0)
	if rest > 0.6 and not limp:
		head = Vector2(3.0, -7.0)                # it lifts its head and looks along itself
	_springs(head, Vector2(58.0, -3.0 - 16.0 * absf(sin(st * 15.0)) * kick), Vector2(53.0, -2.0 - 13.0 * absf(cos(st * 13.0)) * kick), dt)
	var base := Vector2(rock * 26.0, -absf(rock) * 9.0)
	_map(base, Vector2.ONE, Kit.tilt, rock)
	# the legs, each on its own beat
	for i in 6:
		var x := HIPS[i]
		var a := st * 27.0 + float(i) * 2.2
		var lean := (float(i) - 2.5) * (0.13 + 0.12 * rest) + 0.7 * sin(a) * kick
		var l := (16.5 - 6.5 * rest + 3.5 * sin(a + 1.4) * kick) * out
		if rest > 0.9 and not limp and i == (seed_id + 2) % 6:
			lean += 0.4 * sin(st * 40.0) * maxf(0.0, sin(st * 11.0))      # (one of them still twitches)
		# (from its hip to its foot, its knee to the outside)
		var leg := _mx * (sin(lean) * l) - _my * (cos(lean) * l)
		Brush.stamp(self, A_LINE, 0, 0, _mo + _mx * x - _my * 19.0 + leg * 0.5, leg * (Kit.PIC / 14.0),
				leg.orthogonal() * ((-Kit.PIC if i > 2 else Kit.PIC) / maxf(absf(l), 1.0)), Kit.line, Brush.FLAT)
	_draw_head(-1.0)
	Kit.pic(self, A_BELLY, 0, 0, base, Vector2.ONE, 0.0, rock)
	var m := Kit.OUCH
	if limp:
		m = Kit.SHUT
	elif rest > 0.6 and Kit.mood != Kit.OUCH:
		m = Kit.AUTO
	if _head.x > -4.0:
		Kit.eyes_on(self, 32.5 + _head.x, -14.5 + _head.y, 0.0, 5.4, Kit.Eye.BALL, m)


## On the floor while it rolls: what is left of the piece it is on (the pieces to come are warnings of their own).
func _fx_way(ci: CanvasItem, _u: float) -> void:
	if dead or state != &"roll" or _leg < 0:
		return
	var a := _from[_leg] + _dir[_leg] * minf(_run + NOSE, _len[_leg])
	var b := _from[_leg] + _dir[_leg] * _len[_leg]
	if a.distance_squared_to(b) >= 9.0:
		Telegraph.paint_run(ci, a, b, LANE_W)


## Off the wall: flat against it for a moment, a puff, a knock.
func _fx_bounce() -> void:
	var before := _dir[_leg - 1]
	if absf(before.x - _dir[_leg].x) > 0.01:
		pop_squash(0.62, 1.3)
	else:
		pop_squash(1.3, 0.62)
	G.fx.star(position + before * 16.0 + Vector2(0.0, -BALL_R), 40.0, 7, Pal.ENEMY, 0.12)
	G.fx.foe_dust(position + before * 14.0, 5, 140.0, _dir[_leg])
	G.fx.shake(0.12)
	Sfx.play(&"jump_land", 0.8, 1.3)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_n", &"_dir", &"_len", &"_leg", &"_run", &"_spun", &"_hit_done", &"_way_round"]
const KEPT_T: Array[StringName] = [&"_cd_until", &"_walk_until", &"_stop_until"]          # moments
const KEPT_P: Array[StringName] = [&"_from", &"_goal"]          # places


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P)
	if state == &"roll":
		G.fx.lane(_fx_way, 3.0)
