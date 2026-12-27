extends Enemy
## 콩벌레 (roller) — a pill bug that turns itself into a ball. Skill tested: read a whole path, not just its first piece.
## Loop: potter about 150–330 px from the hero, a few steps, a stop, the feelers feel the floor → curl up and spin on
## the spot for 0.9 s while its WHOLE way lies on the ground: a lane through the hero and on to the wall, and what
## the wall makes of it, at most two bounces, 900 px in all → roll down it at 560 px/s: the BALL is the hit, once a
## roll; every piece of the way stays lit until the ball has passed → it comes to rest ON ITS BACK and kicks for
## 1.2 s, taking +50 % damage (the punish window) → flips over, 3.4 s cooldown.
## How to beat it: step off the first lane to the side the second one does not come back through; then go and hit it.
## Each piece is a warning of its own that goes off when the ball gets there (lane_speed: Escape and the bot know when
## that is). The way is laid a little ahead of a hero who is walking. Takes a "charge" slot like a charger.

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
const LEAD := 0.6                # share of the wind-up the way is laid ahead of a walking hero (x smart())
const LEAD_MAX := 90.0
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
var _walked: float = 0.0         # px walked in all: moves the feet
var _fx_t: float = 0.0
var _still: float = 1.0          # 0..1 how far it has stopped to feel about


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
					G.fx.dust(position - _dir[0] * 16.0, 2, 120.0, -_dir[0])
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
				G.fx.dust(position, 3)
				set_state(&"idle")


# --- pottering about ----------------------------------------------------------------------------------------

func _think_idle(dt: float) -> void:
	var pl := world.player
	var v := pl.position - position
	var d := v.length()
	if G.t >= _cd_until and not pl.dead and d >= NEAR and d <= FAR:
		var at := pl.position + (pl.vel * (WINDUP * LEAD * smart())).limit_length(LEAD_MAX)
		at = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD)
		if at.distance_to(position) < 40.0:
			at = pl.position
		var n := (at - position).normalized()
		_lay(n)
		if (minf(absf(n.x), absf(n.y)) >= NARROW or G.t > _cd_until + PATIENCE) and want_token(false, true):
			_start()
			return
	intent = &"prowl"
	_still = move_toward(_still, 1.0 if G.t < _stop_until else 0.0, dt * 5.0)
	if G.t < _stop_until:
		face_player()                       # it stands there and feels the floor
		separate(dt)
		return
	if G.t >= _walk_until:
		_pick_goal(d)
	var before := position
	var left := walk_to(_goal, dt, 1.0 if d < FAR else 1.5)
	_walked += position.distance_to(before)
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
func on_march(_dt: float, px: float) -> void:
	_walked += px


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
		G.fx.dust(position, 6, 170.0, -_dir[0])
		G.fx.custom(_fx_way, 3.0, true)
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
		G.fx.dust(position - d * 14.0, 1, 80.0, -d)
	if _run >= _len[_leg] and (_leg + 1 >= _n or telegraphs.is_empty()):
		_come_to_rest(d)


func _ram(pl: Player, d: Vector2) -> void:
	var lat := d.orthogonal()
	if (pl.position - position).dot(lat) < 0.0:
		lat = -lat
	# bowled over: forward and out of the lane
	if world.hurt_player(dmg, pl.position - (d + lat * 0.7).normalized() * 30.0, KNOCK, true):
		G.fx.star(pl.chest(), 62.0, 8, Pal.DARK, 0.14)
		G.fx.shake(0.2)


func _come_to_rest(d: Vector2) -> void:
	_off_the_way()
	knockback(d, 24.0)
	_lie_down(BELLY)
	G.fx.dust(position + d * 14.0, 5, 130.0, d)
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
# A low back of five plates that hardly moves over a row of feet that never stop, one eye, two feelers that are
# always somewhere else than the head. Curled up it is another drawing: a striped ball, turned by the px it has rolled.
#   idle    walking: the feet run by the px walked; stopped: the head comes up, the feelers sweep the floor
#   curl    it shrinks into the ball with a hop of a squash, then spins on the spot, faster and faster
#   roll    the ball
#   belly   on its back, all feet in the air, rocking on the round of it
#   flip    a hop, as a ball, and it stands

static var A_WALK := Brush.art(&"foes", &"roller")
static var A_BALL := Brush.art(&"foes", &"roller_ball")
static var A_BELLY := Brush.art(&"foes", &"roller_belly")


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	if live and (state == &"roll" or state == &"flip" or (state == &"curl" and st >= CURL)):
		_draw_ball()
		return
	if live and state == &"belly":
		_draw_belly()
		return
	var stopped := preview or posted or G.t < _stop_until
	var up := 0.0                          # the head comes up to feel about
	var act := Vector2.ONE
	if live and state == &"curl":
		var u := clampf(st / CURL, 0.0, 1.0)
		act = Vector2(1.0 - 0.42 * u * u, 1.0 + 0.16 * sin(u * PI))
		stopped = false
	else:
		var still := 1.0 if preview or posted else _still
		act = Kit.breathe(0.03 * still, 3.4)
		up = still * (0.5 + 0.5 * sin(Kit.t * 2.1 + Kit.phase))
	var step := int(_walked / 5.0) if not stopped else int(Kit.t * 2.0 + Kit.phase)
	Kit.pic(self, A_WALK, step % 3, 0, Vector2(-7.0, 0.0), act, Kit.recoil(self), -0.05 * up)
	_feeler(0.0, -1.0, up)
	_feeler(-6.0, 1.0, up)
	Kit.eyes_on(self, 32.0, -20.5, 0.0, 5.6, Kit.Eye.BALL)


## One feeler: rooted on the head, its tip wandering over the floor in front by a path of its own.
func _feeler(x: float, side: float, up: float) -> void:
	if Kit.solid:
		return
	var a := Kit.t * (5.0 - side) + Kit.phase * 3.0 + side * 1.3
	var tip := Vector2(56.0 + x + 5.0 * sin(a), -30.0 - 10.0 * up - side * 5.0 + 7.0 * cos(a * 0.8))
	if Kit.mood >= Kit.SHUT:
		tip = Vector2(52.0 + x, -14.0 - side * 5.0)
	var root := Kit.on(35.0 + x * 0.8, -28.0)
	Kit.curve(self, root, Kit.on(43.0 + x, -44.0), Kit.on(tip.x, tip.y), Kit.lw * 0.8, Kit.lw * 0.55)


func _draw_ball() -> void:
	var ang := 0.0
	if state == &"roll":
		ang = _spun / BALL_R
	elif state == &"curl":
		var s := st - CURL
		ang = s * 9.0 + s * s * 34.0
	else:
		ang = -TAU * clampf(st / FLIP, 0.0, 1.0)
	var c := Vector2(0.0, -BALL_R - 1.5)
	if state == &"curl":
		c.x = sin(st * 80.0) * 1.2
	var ax := Vector2(cos(ang), sin(ang)) * Kit.PIC
	var ay := Vector2(-ax.y, ax.x)
	# the squash is the ball's, not the drawing's: it is laid on after the turn
	var s2 := Kit.sq
	c.y *= s2.y
	var hand := Kit.boil(3, 12.0)
	Brush.stamp(self, A_BALL, 0, hand, c, Vector2(ax.x * s2.x, ax.y * s2.y), Vector2(ay.x * s2.x, ay.y * s2.y),
			Kit.line if Kit.solid else Kit.shade, Brush.FLAT if Kit.solid else Brush.PLAIN)


func _draw_belly() -> void:
	var rock := sin(st * 8.0) * 0.13 * (1.0 if stun_t <= 0.0 else 0.4)
	# it rocks on the round of its back
	Kit.pic(self, A_BELLY, int(st * 11.0) % 2, Kit.boil(2), Vector2(rock * 26.0, -absf(rock) * 9.0), Vector2.ONE, 0.0, rock)
	if not Kit.solid:
		Kit.curve(self, Kit.on(40.0, -21.0), Kit.on(50.0, -27.0), Kit.on(53.0, -8.0 - 5.0 * sin(st * 9.0)), Kit.lw * 0.8, Kit.lw * 0.55)
	Kit.eyes_on(self, 32.5, -14.5, 0.0, 5.4, Kit.Eye.BALL, Kit.OUCH if Kit.mood == Kit.OUCH or stun_t <= 0.0 else Kit.SHUT)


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
	G.fx.star(position + before * 16.0 + Vector2(0.0, -BALL_R), 40.0, 7, Pal.DARK, 0.12)
	G.fx.dust(position + before * 14.0, 5, 140.0, _dir[_leg])
	G.fx.shake(0.12)
	Sfx.play(&"jump_land", 0.8, 1.3)
