extends Enemy
## 고무줄남매 (band) — "mind the gap between us". A brother and a sister, each with one end of a long rubber band. Two bodies of
## this one kind, which find each other as soon as they are there. Tests: DO NOT STAND BETWEEN TWO OF THEM.
##
## A pair:  they skip to two places with the hero in the middle, the band hanging loose between them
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
const LEAD := 0.35               # they set out for where he is going (seconds of his walk, x smart())

static var A_BOY := Brush.art(&"foes", &"band")
static var A_GIRL := Brush.art(&"foes", &"band_sis")

var rest_until: float = 0.0      # sitting on the floor until then (it survives a flinch)
var _girl: bool = false
var _mate: Enemy = null
var _lead: bool = false
var _widow: bool = false         # it had one, and goes on alone
var _goal: Vector2 = Vector2.INF # its place (the lead sets both)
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


## Two places with the hero in the middle: of eight ways to lay the line through him, the one that costs the two of them the
## fewest steps and has both ends in the court.
func _places() -> void:
	var p := world.player
	var pp := Mx.clamp_to_rect(p.position + p.vel * (LEAD * smart()), Cfg.ARENA, Cfg.ARENA_PAD)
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
	_mate.set(&"_goal", Mx.clamp_to_rect(_mate.get(&"_goal"), Cfg.ARENA, Cfg.ARENA_PAD + 6.0))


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


## Is he between them, and are they the right way apart?
func _caught() -> bool:
	var a := position
	var b := _mate.position
	var l := a.distance_to(b)
	if l < MIN_L or l > MAX_L or not world.in_court(b, 4.0):
		return false
	var pp := world.player.position
	var u := (pp - a).dot(b - a) / (l * l)
	return u > 0.12 and u < 0.88 and Mx.seg_dist(pp, a, b) <= BETWEEN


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
	G.fx.dust(position, 3)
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
	G.fx.star(chest() + Vector2(0.0, -14.0), 24.0, 6, Pal.DARK, 0.12)
	Sfx.play(&"hit_light", 0.6, 1.4)


# alone ..................................................................................................

func _think_alone(dt: float) -> void:
	var before := position
	var v := to_player()
	var d := v.length()
	if d <= SLING_L - 14.0 and G.t >= _next_at and d > 1.0:
		_dir = v / d
		if want_token():
			facing = 1 if _dir.x >= 0.0 else -1
			_tele = warn_strip(position, _dir, SLING_L, SLING_W, SLING_T, dmg * SLING_DMG, {"on_fire": _shot})
			set_state(&"sling")
			Sfx.play(&"fuse", 0.3, 1.1)
			return
	intent = &"close"
	if d > SLING_FAR:
		walk_to(world.player.position, dt, 0.9)
	elif d < SLING_NEAR:
		position -= v / maxf(d, 1.0) * move_speed() * 0.5 * dt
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
	G.fx.line(position + Vector2(0.0, -8.0) + t.dir * 26.0, position + Vector2(0.0, -8.0) + t.dir * SLING_L, Pal.DARK, 7.0, 0.12)
	Sfx.play(&"enemy_shot", 0.5, 1.4)
	_snap_at = G.t
	_flung()


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	if _mate != null:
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
# Two sets of pictures (tools/fx/foes/f_band.py), the same child with a cap and with a pigtail. Their legs are the game's while
# they skip. The band is a loop of two lines, drawn once, by the one that leads: slack and swinging while they walk, straight and
# shivering while they pull, and when it lets fly it swings across the whole lane.

const HAND := [Vector2(11.0, -19.0), Vector2(9.0, -19.0), Vector2(6.0, -7.0), Vector2(18.5, -25.5)]
static var _pts := PackedVector2Array()


func _pose() -> int:
	if dying_t >= 0.0 or preview:
		return 0
	if stagger_t > 0.0:
		return 2 if G.t < rest_until else 0
	if stun_t > 0.0:
		return 2 if G.t - _slap_at < SLAPPED + 0.1 else 0
	match state:
		&"heels":
			return 1
		&"snap":
			return 1 if st < 0.06 and _mate != null else 2
		&"sat":
			return 2
		&"sling":
			return 3
	return 0


## Where its end of the band is, in the world, from its feet.
func _end() -> Vector2:
	var h: Vector2 = HAND[_pose()]
	return Vector2(h.x * facing, h.y) * draw_scale - Vector2(0.0, z)


func _draw() -> void:
	if _lead and not preview and dying_t < 0.0 and state != &"spawn" and _mate != null and is_instance_valid(_mate) and not _mate.dead \
			and _mate.state != &"spawn":
		var b: Vector2 = _mate.call(&"_end")
		_draw_band(_end(), _mate.position - position + b)
	super._draw()


func _draw_band(a: Vector2, b: Vector2) -> void:
	var v := b - a
	var l := maxf(v.length(), 1.0)
	var n := Vector2(-v.y, v.x) / l
	var since := G.t - _snap_at
	if since < 0.34:
		# it lets fly: it swings from one edge of the lane to the other, dying away
		var amp := 26.0 * exp(-since * 6.0) * cos(since * 52.0)
		for k in 2:
			_wave(a, b, n * (amp + (3.0 if k == 0 else -3.0)), 0.0)
		return
	if state == &"heels":
		var w := clampf(st / maxf(HEELS * windup_mul(), 0.45), 0.0, 1.0)
		var shiver := sin(G.t * 80.0) * 2.4 * w
		_wave(a, b, n * (2.6 + shiver), 0.0)
		_wave(a, b, n * (-2.6 + shiver), 0.0)
		return
	# slack: it hangs as far as there is too much of it, and swings
	var slack := clampf((430.0 - l) * 0.16, 6.0, 46.0) * (1.0 if _pose() != 2 else 0.35)
	var swing := sin(G.t * 3.3 + float(seed_id % 7)) * 5.0
	_wave(a, b, n * (swing + 2.2), slack)
	_wave(a, b, n * (swing - 2.2), slack + 5.0)


## One line of the loop from `a` to `b`: thrown out by `side` in its middle, sagging by `sag`.
func _wave(a: Vector2, b: Vector2, side: Vector2, sag: float) -> void:
	var m := 13
	if _pts.size() < m:
		_pts.resize(m)
	for i in m:
		var u := float(i) / float(m - 1)
		var k := sin(u * PI)
		_pts[i] = a.lerp(b, u) + side * k + Vector2(0.0, sag * k)
	Ink.path(self, _pts, 2.6, Pal.ENEMY, -1.0, m)


func draw_body() -> void:
	Kit.begin(self)
	if preview:
		_child(A_GIRL, 0, Vector2(20.0, -3.0), 0.0, true, false)
		_child(A_BOY, 0, Vector2(-17.0, 0.0), 0.0, true, false)
		Kit.curve(self, Vector2(-6.0, -19.0), Vector2(2.0, -4.0), Vector2(11.0, -15.0), 2.6)
		return
	var f := _pose()
	var acting := dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var base := Vector2.ZERO
	var lean := Kit.recoil(self, 0.35)
	if acting and state == &"heels":
		var w := clampf(st / maxf(HEELS * windup_mul(), 0.45), 0.0, 1.0)
		base.x = -4.0 * w + sin(st * 74.0 + float(seed_id % 3)) * 1.3 * w
		lean -= 0.12 * w
	elif acting and state == &"sling":
		var w := clampf(st / maxf(SLING_T * windup_mul(), 0.45), 0.0, 1.0)
		base.x = sin(st * 70.0) * 1.1 * w
		lean -= 0.1 * w
	elif acting and state == &"sat":
		lean += 0.09 * sin(G.t * 5.0 + Kit.phase)
	elif acting:
		lean += 0.07 * sin(_step)
	_child(A_GIRL if _girl else A_BOY, f, base, lean, f == 0 or f == 3, acting)
	if state == &"sling" and acting:
		_draw_sling()
	if G.t - _slap_at < SLAPPED and dying_t < 0.0:
		# what is left of the band sits round its head
		var c := Kit.on(-9.4, -27.0)
		Kit.curve(self, c + Vector2(-13.0, 2.0), c + Vector2(-2.0, 11.0), c + Vector2(14.0, -3.0), 2.6)
		Kit.curve(self, c + Vector2(-13.0, 2.0), c + Vector2(-19.0, 10.0), c + Vector2(-23.0, 4.0), 2.6, 1.2)


## One child: legs if the picture has none, the body, two dabs for eyes.
func _child(art: Brush.Art, f: int, base: Vector2, lean: float, legs: bool, live: bool) -> void:
	var up := 0.0
	if legs:
		var sw := sin(_step) * 6.0 if live and not _hopping else 0.0
		up = absf(cos(_step)) * (3.0 if not _hopping else 9.0) if live and f == 0 else 0.0
		var feet := base.y - (up * 0.8 if _hopping else 0.0)
		var hip := base + Vector2(-0.5, -11.0 - up)
		Kit.leg(self, hip, Vector2(base.x - 4.2 - sw, feet), 4.0, 2.0)
		Kit.leg(self, hip, Vector2(base.x + 4.2 + sw, feet), 4.0, 2.0)
	Kit.pic(self, art, f, Kit.boil(2), base - Vector2(0.0, up), Kit.breathe(0.03, 4.4), lean)
	match f:
		1:
			Kit.eyes_on(self, -16.0, -31.2, 8.4, 1.9, Kit.Eye.DOT, Kit.ANGRY)
		2:
			Kit.eyes_on(self, -7.4, -26.4, 8.4, 1.9, Kit.Eye.DOT, Kit.AUTO if stun_t > 0.0 or Kit.hurt else Kit.CALM)
		3:
			Kit.eyes_on(self, -2.0, -34.4, 8.4, 1.9, Kit.Eye.DOT)
		_:
			Kit.eyes_on(self, 2.4, -34.2, 8.4, 1.9, Kit.Eye.DOT)


## The band round two fingers, pulled back behind its ear.
func _draw_sling() -> void:
	var w := Mx.ease(Mx.E.OUT_QUAD, clampf(st / maxf(SLING_T * windup_mul(), 0.45), 0.0, 1.0))
	var back := Kit.on(-14.0, -25.0).lerp(Kit.on(8.0, -25.0), 0.6 * (1.0 - w))
	Kit.stroke(self, Kit.on(19.4, -28.6), back, 2.4)
	Kit.stroke(self, Kit.on(20.6, -22.0), back, 2.4)
	Ink.disc(self, back, 4.2, Pal.DANGER if not Kit.solid else Kit.line)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_widow", &"_girl"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	if state == &"snap":
		d["rest_until"] = [SNAP - st + SAT]      # it is about to sit down
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
