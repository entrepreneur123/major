extends Enemy
## 고무줄남매 (band) — "mind the gap between us". A brother and a sister, each with one end of a long rubber band. Two bodies of
## this one kind, which find each other as soon as they are there. Tests: DO NOT STAND BETWEEN TWO OF THEM.
##
## A pair:  they skip to two places with the hero in the middle (or, when he runs, the place he is running to: Enemy.mark), the band
##          hanging loose between them
##          (he runs: they stand across his way before he is there, or where he came through a while ago, and wait: World.haunt)
##   HEELS   0.75 s: both dig in their heels and lean back; the lane between them (46 wide) is what will hurt,
##   SNAP    the band lets fly along the whole line at once and throws the hero out sideways,
##   SAT     1.1 s: both sit on their bottoms. This is when you hit them.
## One alone (an odd one out, or the one that is left):  the band is a slingshot: a short lane (230 px) at the hero, then it sits.
## When one dies the other gets the band in the face: 1 s of stars, and on alone.
##
## THE PAIR: `_mate` on both sides; the one with `_lead` decides for both — where they stand, when they pull; it alone asks for a
## turn, and the warning is its own. If anything happens to either of them while they pull (stunned, dead, frightened), the other
## one sees it in its next step (tick) and lets go. Nobody ever waits for somebody who is not there.

const HALF := 148.0              # how far from the hero each of them wants to stand
const MIN_L := 180.0
const MAX_L := 420.0
const LANE_W := 46.0
const HEELS := 0.75
const HURRY := 1.25              # x its walk, to its place: a skipping child is quick
const BETWEEN := 38.0            # px off the line between them that still count as "in the middle"
const ON_IT := 14.0              # ... for one who is running through: he has to be ON the line as it snaps
const KNOCK := 128.0
const SNAP := 0.2
const SAT := 1.1
const COOLDOWN := 1.5            # x Tune.tempo
const SLING_L := 230.0
const SLING_W := 40.0
const SLING_T := 0.7
const SLING_DMG := 0.75          # share of its damage
const SLING_NEAR := 120.0
const SLING_FAR := 200.0
const SLAPPED := 1.0
const LOOK_EVERY := 0.4          # seconds between two looks for a partner / for better places
const WAIT_MAX := 5.0            # ... that long they wait for him where he came through
const LEAD := HEELS + 0.3        # they set out for where he is going: so many seconds ahead of him (x Enemy.cut)

static var A_BOY := Brush.art(&"foes", &"band")
static var A_GIRL := Brush.art(&"foes", &"band_sis")

var rest_until: float = 0.0      # sitting on the floor until then (it survives a flinch)
var _girl: bool = false
var _mate: Enemy = null
var _lead: bool = false
var _widow: bool = false         # it had one, and goes on alone
var _goal: Vector2 = Vector2.INF # its place (the lead sets both)
var _wait_until: float = 0.0      # they stand across his way and wait for him to come through
var _tight: bool = false         # there is no room for the two of them on either side of him
var _look_at: float = 0.0
var _next_at: float = 0.0
var _tele: Telegraph = null
var _dir: Vector2 = Vector2.RIGHT      # the slingshot's way
var _snap_at: float = -9.0       # when the band last let fly (it still quivers)
var _slap_at: float = -9.0       # ... and when it got it in the face
var _step: float = 0.0
var _hopping: bool = false


func setup() -> void:
	radius = 15.0
	body_h = 50.0
	poise = true
	if not preview and world != null:
		for o: Enemy in world.enemies:
			if o != self and o.kind == kind and not o.dead:
				_girl = not _girl    # brother, sister, brother, sister ...


func tick(dt: float) -> void:
	super.tick(dt)
	if dead or state == &"spawn":
		return
	if _mate != null:
		if not is_instance_valid(_mate) or _mate.dead:
			_lost()
		elif state == &"heels" and _mate.state != &"heels":
			_let_go()                # the other one was knocked out of it
		elif _mate.posted and not posted and _mate.arrival == &"":
			_mate.release()          # one of them has seen the hero: so has the other
	elif not _widow and G.t >= _look_at and state == &"idle":
		_look_at = G.t + LOOK_EVERY
		_find()


## The nearest one of its kind that has nobody, a sister for a brother if there is one.
func _find() -> void:
	var best: Enemy = null
	var bd := INF
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.kind != kind or o.state != &"idle" or o.get(&"_mate") != null or o.get(&"_widow"):
			continue
		var d := o.position.distance_squared_to(position) * (1.0 if o.get(&"_girl") != _girl else 4.0)
		if d < bd:
			bd = d
			best = o
	if best != null:
		_mate = best
		_lead = true
		best.call(&"_taken_by", self)
		Sfx.play(&"sheathe", 0.25, 1.8)


func _taken_by(o: Enemy) -> void:
	_mate = o
	_lead = false


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_idle(dt)
		&"heels":
			_face_mate()
			if _lead and (_tele == null or _tele.cancelled):
				_let_go()
		&"snap":
			if st >= SNAP:
				_sit()
		&"sling":
			if _tele == null or _tele.cancelled:
				_tele = null
				release_token()
				_next_at = G.t + 0.6
				set_state(&"idle")
		&"sat":
			if G.t >= rest_until:
				pop_squash(0.84, 1.18)
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	if G.t < rest_until:
		set_state(&"sat")            # a flinch must not end the moment you worked for
		return
	_hopping = false
	if world.player.dead:
		return
	if _mate == null:
		_think_alone(dt)
		return
	var ready := _mate.state == &"idle" and not _mate.posted and _mate.stun_t <= 0.0 and _mate.stagger_t <= 0.0
	if _lead:
		if G.t >= _look_at or _goal == Vector2.INF:
			_look_at = G.t + LOOK_EVERY
			_places()
		if _tight and ready and G.t >= _next_at:
			_think_alone(dt)         # he stands in a corner, where they cannot get him between them: the slingshot, then
			return
		if ready and G.t >= _next_at and _caught() and want_token():
			_pull()
			return
	_go(dt)


## To its place, skipping; on it, it hops on the spot and pulls faces.
func _go(dt: float) -> void:
	var before := position
	if _goal == Vector2.INF:
		surround(dt, HALF, 0.8)
		intent = &"flank"
	elif position.distance_squared_to(_goal) > 14.0 * 14.0:
		walk_to(_goal, dt, HURRY)
		intent = &"flank"
	else:
		separate(dt)
		_hopping = true
		intent = &"form"
	var moved := position.distance_to(before)
	_step += moved * 0.15 if not _hopping else dt * 7.0
	face_player()


## A hero who runs: a line ACROSS HIS WAY, at the first place on it where both of them are in time to pull; if there is none, across a
## place he came through a while ago (World.haunt), and there they wait for him. They stay with a line until he has crossed it.
func _across() -> bool:
	if _goal != Vector2.INF and G.t < _wait_until and Mx.seg_dist(world.player.position, _goal, _mate.get(&"_goal")) > BETWEEN:
		return true
	_wait_until = 0.0
	var early := wind_of(HEELS)
	for i in range(3, 11):
		var sec := 0.24 * float(i)
		var at := world.hero_at(sec)
		if _lay_over(at, world.hero_at(sec + 0.1) - at) <= (sec - early) * move_speed() * HURRY:
			_wait_until = G.t + sec + 0.3
			return true
	var best := INF
	var a := Vector2.INF
	var b := Vector2.INF
	for i in range(1, world.haunts(), 2):
		var at := world.haunt(i)
		var far := _lay_over(at, at - world.haunt(i - 1))
		if far < best:
			best = far
			a = _goal
			b = _mate.get(&"_goal")
	if best == INF:
		return false
	_goal = a
	_mate.set(&"_goal", b)
	_wait_until = G.t + WAIT_MAX
	return true


## The two ends of a line through `at` across the way `v`, as much of it in the court as there is room for. Returns how far the one who has
## further to go has to it (INF: no room for a line there).
func _lay_over(at: Vector2, v: Vector2) -> float:
	if v.length_squared() < 1.0:
		return INF
	var n := v.normalized().orthogonal()
	var box := Cfg.ARENA.grow(-Cfg.ARENA_PAD - 6.0)
	if not box.has_point(at):
		return INF
	var one := minf(_room(box, at, n), HALF * 1.6)
	var two := minf(_room(box, at, -n), HALF * 1.6)
	one = minf(one, maxf(HALF, HALF * 2.0 - two))
	two = minf(two, maxf(HALF, HALF * 2.0 - one))
	if one + two < MIN_L + 20.0 or minf(one, two) < (one + two) * 0.13:
		return INF
	var a := at + n * one
	var b := at - n * two
	if maxf(position.distance_to(b), _mate.position.distance_to(a)) < maxf(position.distance_to(a), _mate.position.distance_to(b)):
		var c := a
		a = b
		b = c
	_goal = a
	_mate.set(&"_goal", b)
	return maxf(position.distance_to(a), _mate.position.distance_to(b))


## From `at` along `n` to the edge of `box`.
static func _room(box: Rect2, at: Vector2, n: Vector2) -> float:
	var x := INF if absf(n.x) < 0.001 else ((box.end.x if n.x > 0.0 else box.position.x) - at.x) / n.x
	var y := INF if absf(n.y) < 0.001 else ((box.end.y if n.y > 0.0 else box.position.y) - at.y) / n.y
	return minf(x, y)


## Two places with the hero in the middle: of eight ways to lay the line through him, the one that costs the two of them the
## fewest steps and has both ends in the court.
func _places() -> void:
	if smart() > 0.0 and on_the_run() and _across():
		_tight = false
		return
	_wait_until = 0.0
	var pp := Mx.clamp_to_rect(world.hero_at(LEAD * cut()), Cfg.ARENA, Cfg.ARENA_PAD)
	var cost := INF
	for i in 16:
		var d := Mx.dir(float(i) * PI / 8.0) * HALF
		var a := pp + d
		var b := pp - d
		var c := position.distance_to(a) + _mate.position.distance_to(b)
		c += _outside(a) + _outside(b) + _taken(a) + _taken(b)
		if c < cost:
			cost = c
			_goal = a
			_mate.set(&"_goal", b)
	_goal = Mx.clamp_to_rect(_goal, Cfg.ARENA, Cfg.ARENA_PAD + 6.0)
	var there := Mx.clamp_to_rect(_mate.get(&"_goal"), Cfg.ARENA, Cfg.ARENA_PAD + 6.0)
	_mate.set(&"_goal", there)
	_tight = _goal.distance_squared_to(there) < MIN_L * MIN_L


## Two pairs do not queue for one place: each takes a line of its own through him.
func _taken(at: Vector2) -> float:
	var c := 0.0
	for o: Enemy in world.enemies:
		if o == self or o == _mate or o.dead or o.kind != kind or o.get(&"_mate") == null:
			continue
		if at.distance_squared_to(o.get(&"_goal")) < 72.0 * 72.0:
			c += 140.0
	return c


## How much a place is worth avoiding: px outside the court, dear, and a little for the strip under the buttons.
func _outside(at: Vector2) -> float:
	var q := Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD + 6.0)
	q.y = maxf(q.y, minf(head_line(), world.player.position.y))
	return at.distance_to(q) * 6.0 + maxf(0.0, at.y - Cfg.FIELD.end.y) * 0.6


## Is he between them, or will he be as it snaps, and are they the right way apart?
func _caught() -> bool:
	var a := position
	var b := _mate.position
	var l := a.distance_to(b)
	if l < MIN_L or l > MAX_L or not world.in_court(b, 4.0):
		return false
	var pp := mark(wind_of(HEELS))
	var u := (pp - a).dot(b - a) / (l * l)
	return u > 0.12 and u < 0.88 and Mx.seg_dist(pp, a, b) <= (ON_IT if on_the_run() else BETWEEN)


func _pull() -> void:
	var v := _mate.position - position
	_tele = warn_strip(position, v, v.length(), LANE_W, HEELS, dmg, {"on_fire": _snap, "heavy": true})
	_brace()
	_mate.call(&"_brace")
	_mate.armor_until = maxf(_mate.armor_until, G.t + _tele.dur)      # (what the warning gives its owner, for both ends)
	Sfx.play(&"fuse", 0.35, 0.7)


## The band between them is the area of both.
func warning() -> bool:
	return super() or (state == &"heels" and is_instance_valid(_mate) and _mate.get(&"_tele") != null)


func _brace() -> void:
	z = 0.0
	vz = 0.0
	_face_mate()
	pop_squash(1.14, 0.88)
	set_state(&"heels")


func _face_mate() -> void:
	if _mate != null and is_instance_valid(_mate) and absf(_mate.position.x - position.x) > 6.0:
		facing = 1 if _mate.position.x > position.x else -1


## The whole line at once. He is thrown out of it, to the side he is nearer to.
func _snap(t: Telegraph) -> void:
	_tele = null
	release_token()
	var p := world.player
	if t.contains(p.position, Cfg.PLAYER_RADIUS):
		var side := t.dir.orthogonal()
		var off := (p.position - t.pos).dot(side)
		if off < 0.0 or (absf(off) < 1.0 and p.vel.dot(side) < 0.0):
			side = -side
		world.hurt_player(dmg, p.position - side * 30.0, KNOCK, true)
	Sfx.play(&"swing_heavy", 0.7, 1.5)
	G.fx.shake(0.1)
	_snap_at = G.t
	_flung()
	if _mate != null and is_instance_valid(_mate) and not _mate.dead:
		_mate.call(&"_flung")


func _flung() -> void:
	set_state(&"snap")
	pop_squash(0.8, 1.22)
	_next_at = G.t + SNAP + SAT + tempo(COOLDOWN)


func _sit() -> void:
	rest_until = G.t + SAT
	set_state(&"sat")
	pop_squash(1.3, 0.7)
	G.fx.foe_dust(position, 3)
	Sfx.play(&"jump_land", 0.3, 1.2)


## It came to nothing: both stand up straight again.
func _let_go() -> void:
	if _tele != null and not _tele.fired:
		_tele.cancel()
		telegraphs.erase(_tele)
	_tele = null
	release_token()
	_next_at = G.t + 0.6
	set_state(&"idle")


## The other one is dead: its end comes flying back.
func _lost() -> void:
	_let_go()
	_mate = null
	_lead = false
	_widow = true
	_goal = Vector2.INF
	if posted:
		return
	_slap_at = G.t
	_next_at = G.t + SLAPPED + 0.8
	stun(SLAPPED)
	pop_squash(0.76, 1.2)
	G.fx.star(chest() + Vector2(0.0, -14.0), 24.0, 6, Pal.ENEMY, 0.12)
	Sfx.play(&"hit_light", 0.6, 1.4)


# alone ..................................................................................................

func _think_alone(dt: float) -> void:
	var before := position
	var v := to_player()
	var d := v.length()
	var at := mark(wind_of(SLING_T)) - position
	if at.length() <= SLING_L - 14.0 and G.t >= _next_at and d > 1.0:
		_dir = at.normalized() if at.length() > 1.0 else v / d
		if want_token():
			facing = 1 if _dir.x >= 0.0 else -1
			_tele = warn_strip(position, _dir, SLING_L, SLING_W, SLING_T, dmg * SLING_DMG, {"on_fire": _shot})
			set_state(&"sling")
			Sfx.play(&"fuse", 0.3, 1.1)
			return
	intent = &"close"
	if d > SLING_FAR:
		walk_to(way_in(SLING_L * 0.5), dt, 0.9)
	elif d < SLING_NEAR:
		go(-v / maxf(d, 1.0) * move_speed() * 0.5, dt)
		separate(dt)
	else:
		intent = &"flank"
		circle_player(d, dt, 0.5)
	_step += position.distance_to(before) * 0.15
	face_player()


func _shot(t: Telegraph) -> void:
	_tele = null
	release_token()
	if t.contains(world.player.position, Cfg.PLAYER_RADIUS):
		world.hurt_player(t.amount, world.player.position - t.dir * 30.0, 44.0)
	G.fx.line(position + Vector2(0.0, -8.0) + t.dir * 26.0, position + Vector2(0.0, -8.0) + t.dir * SLING_L, Pal.ENEMY, 7.0, 0.12)
	Sfx.play(&"enemy_shot", 0.5, 1.4)
	_snap_at = G.t
	_flung()


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	if _mate != null and not _tight:
		var v := _mate.position - position
		c.dir = v.normalized() if v.length() > 1.0 else Vector2.RIGHT
		c.length = v.length()
		c.width = LANE_W
		c.dur = HEELS * windup_mul()
	else:
		c.dir = _dir
		c.length = SLING_L
		c.width = SLING_W
		c.dur = SLING_T * windup_mul()
	return true


func on_flinch() -> void:
	_tele = null
	_next_at = maxf(_next_at, G.t + 0.3)


func on_death(_h: Hit) -> void:
	_tele = null


# ======== LOOK ========
# Two sets of pictures (tools/fx/foes/f_band.py), the same child with a cap and with a pigtail. While it stands its legs are the game's, and
# so is the arm that holds the band. The band is a loop of two lines, drawn once, by the one that leads.
#   skips     long bouncing steps, up with every one of them; the band is a weight of its own that comes after them and swings (Man.Lag)
#   waits     jumps on the spot, one up when the other is down, its arm turning the band; then a face: its tongue out, wagging
#   heels     takes hold, throws itself back, and pulls: three tugs, further back with each, its heels slip; before it lets fly it is still
#   snap      off its feet, over backwards and on its bottom, a bounce
#   sat       sees stars, shakes its head, rocks back for a swing, and is up with a hop
#   alone     the rest of the band trails from its hand; the sling is drawn in two pulls, right behind its ear

static var A_BOY_ACT := Brush.art(&"foes", &"band_act")        # 0 heels, 1 sat, 2 the sling, 3 flung over, 4 its tongue out
static var A_GIRL_ACT := Brush.art(&"foes", &"band_sis_act")
static var _pts := PackedVector2Array()
const SPREAD := 9.0
const STRIDE := 20.0
const LIFT := 9.0
const HIP := 11.0
const JUMP := 0.44               # seconds of one jump on the spot, ...
const JUMPS := 5                 # ... so many, ...
const FACE := 0.95               # ... then a face for so long
const SHY := -7.0                # px: it sits so far behind where it stood
const UP_T := 0.24               # seconds it takes to be on its feet again

var _l_lean := Man.Lag.new(3.4, 0.28)
var _l_sq := Man.Lag.new(5.0, 0.3)
var _l_hx := Man.Lag.new(6.5, 0.5)       # the hand with the band
var _l_hy := Man.Lag.new(6.5, 0.5)
var _l_mx := Man.Lag.new(1.7, 0.2)       # the middle of the band, in the world (alone: its loose end)
var _l_my := Man.Lag.new(2.2, 0.2)
var _hold := Vector2(11.0, -19.0)        # where its hand is, world px from its feet
var _hit_seen: float = -9.0
var _low: bool = false           # it sat, the last time it was drawn
var _up_at: float = -9.0


## Up and down again between a and b (0 outside).
static func _bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / (b - a), 0.0, 1.0) * PI)


func _draw() -> void:
	if _lead and not preview and dying_t < 0.0 and state != &"spawn" and state != &"sling" and _mate != null and is_instance_valid(_mate) and not _mate.dead \
			and _mate.state != &"spawn":
		var b: Vector2 = _mate.get(&"_hold")
		_draw_band(_hold, _mate.position - position + b)
	super._draw()


func _draw_band(a: Vector2, b: Vector2) -> void:
	var dt := mo._dt
	var v := b - a
	var l := maxf(v.length(), 1.0)
	var n := Vector2(-v.y, v.x) / l
	var mid := position + (a + b) * 0.5
	var since := G.t - _snap_at
	if since < 0.34 or state == &"heels":
		var off := 0.0
		var gap := 3.0
		if since < 0.34:
			# it lets fly: it swings from one edge of the lane to the other, dying away
			off = 26.0 * exp(-since * 6.0) * cos(since * 52.0)
		else:
			# straight, and it hums; louder after every tug
			var w := clampf(st / maxf(HEELS * windup_mul(), 0.45), 0.0, 1.0)
			off = sin(G.t * 80.0) * (0.5 + 2.6 * w * (1.0 - 0.75 * _tug(w).y))
			gap = lerpf(3.0, 1.9, w)
		_wave(a, b, n * (off + gap))
		_wave(a, b, n * (off - gap))
		_l_mx.x = mid.x + n.x * off
		_l_my.x = mid.y + n.y * off
		_l_mx.v = 0.0
		_l_my.v = 0.0
		return
	# slack: it hangs as far as there is too much of it, and what they do reaches it late
	var slack := clampf((430.0 - l) * 0.16, 6.0, 46.0) * (0.35 if state == &"sat" or state == &"snap" else 1.0)
	var m := Vector2(_l_mx.to(mid.x, dt), _l_my.to(mid.y + slack, dt)) - mid
	m = m.limit_length(slack + 34.0)
	_wave(a, b, m + n * 2.2)
	_wave(a, b, m - n * 2.2 + Vector2(0.0, 4.0))


## One line of the loop from `a` to `b`, its middle `off` from the straight way.
func _wave(a: Vector2, b: Vector2, off: Vector2) -> void:
	var m := 13
	if _pts.size() < m:
		_pts.resize(m)
	for i in m:
		var u := float(i) / float(m - 1)
		_pts[i] = a.lerp(b, u) + off * sin(u * PI)
	Ink.path(self, _pts, 2.6, Pal.ENEMY, -1.0, m)


## Pulling at `w` of the time: x = how far back it hangs (0 … 1), three tugs, and a little lost after each; y = how much it is holding on between them (1 = it is still).
static func _tug(w: float) -> Vector2:
	var u := clampf((w - 0.2) / 0.62, 0.0, 1.0) * 3.0
	var n := minf(floorf(u), 2.0)
	var part := u - n
	return Vector2((n + smoothstep(0.0, 0.3, part) - 0.3 * _bump(part, 0.3, 1.0) * float(n < 2.0)) / 3.0, smoothstep(0.93, 0.97, w))


func draw_body() -> void:
	Kit.begin(self)
	if preview:
		_child(A_GIRL, 0, 0, Vector2(20.0, -3.0), 0.0, 0.0, Vector2(-9.0, -16.0))
		_child(A_BOY, 0, 0, Vector2(-17.0, 0.0), 0.0, 0.0, Vector2(12.0, -18.0))
		Kit.curve(self, Vector2(-5.0, -18.0), Vector2(2.0, -4.0), Vector2(11.0, -19.0), 2.6)
		return
	var dt := Kit.mo._dt if Kit.mo != null else 0.0
	var live := dying_t < 0.0
	var acting := live and stagger_t <= 0.0 and stun_t <= 0.0
	if hurt_until != _hit_seen:
		_hit_seen = hurt_until
		_l_lean.v += 4.5 * hurt_dir.x * float(facing)
		_l_hy.v -= 260.0
	var slapped := live and G.t - _slap_at < SLAPPED
	var low := live and (G.t < rest_until and (state == &"sat" or stagger_t > 0.0) or slapped and stun_t > 0.0)
	if _low and not low and acting:
		_up_at = G.t
	_low = low
	var pose := 0                            # 0 on its feet, 1 … 5: the act pictures
	var base := Vector2.ZERO
	var lean := Kit.recoil(self, 0.35)
	var rot := 0.0
	var give := 0.0
	var rise := 0.0                          # px off the ground, its feet with it
	var tuck := 0.0
	var hand := Vector2(11.0, -19.0)
	var loose := false                       # its hand goes where it is told at once
	if _mate != null and is_instance_valid(_mate) and (_mate.position.x - position.x) * float(facing) < -20.0:
		hand.x = -11.0                       # the band goes off behind it
	if slapped and stun_t > 0.0:
		var s := G.t - _slap_at
		pose = 4 if s < 0.17 else 2
		_over(s, 0.17)
		base = Vector2(SHY * smoothstep(0.0, 0.17, s), -15.0 * _bump(s, 0.0, 0.17) - 5.0 * _bump(s, 0.2, 0.33))
		if pose == 2:
			var w := s * 6.0
			rot = -0.1 + 0.13 * sin(w)
			lean += 0.06 * cos(w)
	elif live and stun_t > 0.0:
		# round and round, its arms hanging
		var w := G.t * 5.0 + Kit.phase
		lean += 0.17 * cos(w)
		give = -0.07 + 0.05 * sin(w)
		hand = Vector2(9.0 + 4.0 * cos(w - 1.1), -11.0)
	elif acting and state == &"heels":
		var w := clampf(st / maxf(HEELS * windup_mul(), 0.45), 0.0, 1.0)
		if w < 0.11:
			# takes a good hold, forward
			lean += 0.24
			give = -0.13
			hand = Vector2(16.0, -21.0)
		else:
			var t := _tug(w)
			pose = 1
			rot = lerpf(0.45, 0.22, smoothstep(0.11, 0.22, w)) - 0.45 * t.x
			base.x = 3.5 * smoothstep(0.38, 0.44, w) + 3.0 * smoothstep(0.6, 0.66, w)      # (its heels slip)
			base.x += sin(st * 74.0 + float(seed_id % 3)) * 1.5 * w * (1.0 - t.y)
			give = -0.06 * t.x
	elif acting and state == &"snap":
		if _mate == null and st < 0.05:
			pose = 3
			lean += 0.2
		else:
			pose = 4
			rot = lerpf(0.25, -0.12, smoothstep(0.0, SNAP, st))
			base = Vector2(SHY * smoothstep(0.0, SNAP, st), -17.0 * _bump(st, -0.03, SNAP + 0.01))
	elif low:
		var s := SAT - (rest_until - G.t)
		pose = 2
		base = Vector2(SHY, -6.0 * _bump(s, 0.02, 0.15) - 2.0 * _bump(s, 0.15, 0.24))
		rot = -0.2 * Kit.spring(s, 2.6, 6.0)
		if s > 0.25 and s < 0.6:
			var w := (s - 0.25) * TAU * 2.2          # stars
			rot += 0.09 * sin(w)
			give = 0.04 * cos(w)
		elif s >= 0.6 and s < 0.8:
			lean += 0.13 * sin((s - 0.6) * TAU * 9.0) * (1.0 - (s - 0.6) / 0.2)      # no
		elif s >= 0.84:
			rot -= 0.3 * _bump(s, 0.84, 1.1) * float(s < 0.97)
			if s >= 0.97:
				rot += lerpf(-0.3, 0.22, smoothstep(0.97, SAT, s))
				give = -0.14 * smoothstep(1.0, SAT, s)
	elif acting and state == &"sling":
		pose = 3
	elif acting and G.t - _up_at < UP_T:
		var u := (G.t - _up_at) / UP_T
		base.x = SHY * (1.0 - smoothstep(0.0, 0.7, u))
		rise = 13.0 * _bump(u, -0.1, 0.8)
		tuck = 5.0 * _bump(u, -0.2, 0.7)
		give = 0.1 * cos(u * TAU)
		hand = Vector2(hand.x, -30.0 + 12.0 * u)
	elif acting and _hopping:
		var round := JUMP * float(JUMPS) + FACE
		var h := fposmod(G.t + (0.0 if _lead else JUMP * 0.5) + float(seed_id % 4) * 0.02, round)
		if h < JUMP * float(JUMPS):
			# knees, up, and down on its toes
			var u := fposmod(h, JUMP) / JUMP
			var fly := clampf((u - 0.26) / 0.6, 0.0, 1.0)
			rise = 15.0 * 4.0 * fly * (1.0 - fly)
			tuck = rise * 0.28
			give = -0.15 * _bump(u, 0.0, 0.27) + 0.09 * _bump(u, 0.24, 0.5) - 0.13 * _bump(u, 0.86, 1.13)
			hand += Vector2((3.0 + 3.0 * sin(u * TAU)) * signf(hand.x), 1.0 - 5.0 * cos(u * TAU))
		else:
			var u := (h - JUMP * float(JUMPS)) / FACE
			pose = 5
			var s := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.9, 1.0, u))
			lean += (0.12 + 0.1 * sin(u * TAU * 3.0)) * s
			give = -0.05 * s * (0.5 + 0.5 * sin(u * TAU * 6.0))
			hand.y = -15.0
	elif live and stagger_t > 0.0:
		hand = Vector2(12.0, -31.0)
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var on_feet := pose == 0 or pose == 3 or pose == 5
	if on_feet:
		a = Kit.foot(0, 2, SPREAD, STRIDE, LIFT)
		b = Kit.foot(1, 2, SPREAD, STRIDE, LIFT)
		a.y *= 0.6                           # (short legs: up and down the court they are seen shorter still)
		b.y *= 0.6
		var step := Kit.gait(5.5, 0.07)
		var g := mo.gait if live else 0.0
		base.y -= step.x
		rot += step.y
		if acting and pose == 0 and rise <= 0.0:
			give += (0.09 * step.x / 5.5 - 0.035) * g
			lean += 0.07 * g
			hand += Vector2(2.0 * signf(hand.x), -2.0 + step.x * 0.9) * g
		if pose == 3:
			a.x -= 4.0
			b.x += 3.0
		a += Vector2(base.x, -rise - (tuck if a.x < b.x else tuck * 0.4))
		b += Vector2(base.x, -rise - (tuck if a.x >= b.x else tuck * 0.4))
		base.y -= rise
	# ---- what comes late
	var jump := absf(rise) > 0.0
	lean = _l_lean.to(lean, dt) if on_feet else lean + _l_lean.to(0.0, dt) * 0.5
	give = _l_sq.to(give, dt) if not jump else give
	if jump:
		_l_sq.x = give
	hand = Vector2(_l_hx.to(hand.x, dt), _l_hy.to(hand.y, dt))
	var art := (A_GIRL if _girl else A_BOY) if pose == 0 else (A_GIRL_ACT if _girl else A_BOY_ACT)
	if pose == 3:
		_sling(art, base, lean, a, b, acting)
	else:
		if on_feet:
			var hip := base + Vector2(-0.5 + lean * HIP, -HIP)
			Kit.leg(self, hip, a, 4.0, 1.4 + Kit.knee(hip, a, HIP + 1.5))
			Kit.leg(self, hip, b, 4.0, 1.4 + Kit.knee(hip, b, HIP + 1.5))
		_child(art, pose, Kit.boil(2) if pose == 0 else 0, base, lean, rot, hand, Kit.stretch(give) * Kit.breathe(0.025, 4.0), slapped)
	if slapped:
		# what is left of the band sits round its head
		var c := Kit.on(-9.4, -27.0) if pose == 2 else Kit.on(-18.0, -28.0)
		Kit.curve(self, c + Vector2(-13.0, 2.0), c + Vector2(-2.0, 11.0), c + Vector2(14.0, -3.0), 2.6)
		Kit.curve(self, c + Vector2(-13.0, 2.0), c + Vector2(-19.0, 10.0), c + Vector2(-23.0, 4.0), 2.6, 1.2)
	elif live and _mate == null and _widow and on_feet and pose != 3:
		# ... or trails from its hand
		var grip := Kit.on(hand.x, hand.y)
		var end := position + Vector2(grip.x * mo.face, grip.y) * draw_scale + Vector2(-6.0 * float(facing), 17.0)
		var e := (Vector2(_l_mx.to(end.x, dt), _l_my.to(end.y, dt)) - position) / draw_scale
		e.x = clampf(e.x / (mo.face if absf(mo.face) > 0.3 else 0.3), -34.0, 34.0)
		e.y = minf(e.y, 1.0)
		Kit.curve(self, grip, grip + Vector2(3.0, 12.0), e, 2.4)


## (thrown over: nothing of its stand is left in the springs)
func _over(s: float, till: float) -> void:
	if s < till:
		_l_lean.x = 0.0
		_l_lean.v = 0.0


## One child, its feet at `base` (the picture that stands gets its arm: the hand at `hand`, in the picture's own px).
func _child(art: Brush.Art, pose: int, wob: int, base: Vector2, lean: float, rot: float, hand: Vector2, sq2: Vector2 = Vector2.ONE,
		dizzy: bool = false) -> void:
	if preview:
		for i in 2:
			Kit.leg(self, base + Vector2(-0.5, -HIP), base + Vector2(-4.5 + 9.0 * float(i), 0.0), 4.0, 2.0)
	Kit.pic(self, art, maxi(pose - 1, 0), wob, base, sq2, lean, rot)
	var at := Vector2.ZERO
	match pose:
		1:
			Kit.eyes_on(self, -16.0, -31.2, 8.4, 1.9, Kit.Eye.DOT, Kit.ANGRY)
			at = Kit.on(9.0, -19.0)
		2:
			Kit.eyes_on(self, -7.4, -26.4, 8.4, 1.9, Kit.Eye.DOT, Kit.AUTO if stun_t > 0.0 or Kit.hurt or dizzy else Kit.CALM)
			at = Kit.on(6.0, -7.0)
		4:
			Kit.eyes_on(self, -17.6, -29.4, 8.0, 1.9, Kit.Eye.DOT, Kit.OUCH)
			at = Kit.on(5.0, -32.0)
		5:
			Kit.eyes_on(self, -0.4, -34.6, 8.4, 1.9, Kit.Eye.DOT, Kit.OUCH)
		_:
			Kit.eyes_on(self, 2.4, -34.2, 8.4, 1.9, Kit.Eye.DOT)
	if pose == 0 or pose == 5:
		var sh := Kit.on(1.0, -20.0)
		at = Kit.on(hand.x, hand.y)
		Ink.bow(self, sh, (sh + at) * 0.5 + Vector2(0.0, 5.0), at, 3.0, Kit.line, -1.0, 5)
	_note(at)


## Its hand is there (figure px): the band hangs on it.
func _note(at: Vector2) -> void:
	if not preview:
		_hold = Vector2(at.x * mo.face, at.y) * draw_scale - Vector2(0.0, z)


## Alone: the band round two fingers. A hand to it, a first pull, a second one up to its ear, and it trembles; at the last moment it does not.
func _sling(art: Brush.Art, base: Vector2, lean: float, a: Vector2, b: Vector2, acting: bool) -> void:
	var shot := state == &"snap"
	var w := clampf(st / maxf(SLING_T * windup_mul(), 0.45), 0.0, 1.0) if acting and not shot else 1.0
	var pull := 0.55 * smoothstep(0.14, 0.36, w) + 0.45 * smoothstep(0.5, 0.72, w)
	var fear := w * w * (1.0 - smoothstep(0.92, 0.96, w)) if not shot else 0.0
	var up := clampf(-_dir.y, -1.0, 1.0)
	if not shot:
		lean += -0.17 * pull + 0.1 * _bump(w, 0.0, 0.2) + 0.05 * _bump(w, 0.36, 0.52)
		base.x += sin(st * 70.0) * 1.3 * fear
		b.y -= 3.0 * pull * float(w < 0.9)       # (its front foot comes up with it)
	var hip := base + Vector2(-1.5 + lean * HIP, -HIP)
	Kit.leg(self, hip, a, 4.0, 1.4 + Kit.knee(hip, a, HIP + 1.5))
	Kit.leg(self, hip, b, 4.0, 1.4 + Kit.knee(hip, b, HIP + 1.5))
	Kit.pic(self, art, 2, 0, base, Kit.stretch(-0.07 * pull if not shot else 0.06), lean, -0.12 * up)
	Kit.eyes_on(self, -2.0, -34.4, 8.4, 1.9, Kit.Eye.DOT, Kit.AUTO if not shot else Kit.CALM)
	var sh := Kit.on(-3.0, -20.0)
	var back := Kit.on(16.0, -24.0).lerp(Kit.on(-16.0, -27.0), pull) if not shot else Kit.on(27.0, -25.0)
	var hand := back if not shot else Kit.on(-17.0, -31.0)
	Ink.bow(self, sh, (sh + hand) * 0.5 + Vector2(-5.0 * pull, 7.0), hand, 3.0, Kit.line, -1.0, 5)
	Kit.stroke(self, Kit.on(19.4, -28.6), back, 2.4)
	Kit.stroke(self, Kit.on(20.6, -22.0), back, 2.4)
	if not shot:
		Ink.disc(self, back, 4.2, Pal.DANGER if not Kit.solid else Kit.line)
	_note(back)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_widow", &"_girl", &"_lead", &"_tight", &"_dir"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_look_at", &"_next_at", &"_wait_until", &"_snap_at", &"_slap_at"]          # moments
const KEPT_P: Array[StringName] = [&"_goal"]          # places
const KEPT_W: Array[StringName] = [&"_mate", &"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
