extends Enemy
## 옆집꽃게 (crab) — the neighbour who always happens to be standing right beside you. Skill tested: leave a LINE upwards or
## downwards; running away along it does not help.
## Loop: it never walks forwards. A quick scuttle to the side, a stop, a scuttle back, each a little higher or lower, until
## it stands LEVEL with the hero → both claws go up for 0.7 s while a lane fills to its left AND to its right, 190 px each,
## as high as its body → the claws shoot out sideways and snap shut → they stick in the ground there: 0.95 s of tugging,
## open from above and below (the punish window) → they come loose, 1.5 s cooldown.
## How to beat it: a step up or down when the claws go up, then straight in.
## The two lanes are two warnings that go off together; the hero is hit once at most.
## Without a turn it stays level with him and goes on scuttling from one side of him to the other, clacking.

const REACH := 190.0             # how far a claw comes, from its middle to the end of the lane
const LANE_H := 54.0
const WINDUP := 0.7
const LEVEL := 24.0              # px above or below him that still count as level
const NEAR := 150.0              # ... and no further to the side than this
const STUCK := 0.95
const COOLDOWN := 1.5            # x Tune.tempo
const SCUTTLE := 2.1             # x move_speed() while it runs: it is fast, but it stops all the time
const RUN_T := 0.34
const RUN_FAR := 0.62            # ... while it still has a long way up or down to go
const SLANT := 0.56              # of a step, how much may go up or down: the rest goes to the side
const STOP_T := 0.26
const WALL := 54.0               # it stops this far from the wall: its claws are wider than it is

var _cd_until: float = 0.0
var _hand: int = 1               # which side its big claw is on; it is always seen from the front, so it never turns round
var _side: float = 1.0           # which way the next scuttle goes
var _step: Vector2 = Vector2.ZERO
var _run_t: float = RUN_T
var _stop: float = STOP_T
var _walked: float = 0.0
var _left: float = 0.0           # the two lanes' lengths (cut at the walls)
var _right: float = 0.0
var _struck: bool = false        # these two lanes have had him already
var _tug: int = 0
var _loose_at: float = -9.0       # when its claws last came out of the ground


func setup() -> void:
	radius = 32.0
	body_h = 65.0
	_hand = 1 if seed_id % 2 == 0 else -1
	_side = 1.0 if seed_id % 3 == 0 else -1.0
	_stop = STOP_T * (0.8 + 0.05 * float(seed_id % 9))
	facing = _hand
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.4 + float(seed_id % 7) * 0.08


## Seen from the front whatever it does.
func face_player() -> void:
	facing = _hand


func think(dt: float) -> void:
	facing = _hand
	match state:
		&"idle":
			_think_stop(dt)
		&"run":
			intent = &"close" if absf(to_player().y) > LEVEL else &"flank"
			var before := position
			position = Mx.clamp_to_rect(position + _step * dt, Cfg.ARENA, Cfg.ARENA_PAD)
			separate(dt)
			_walked += position.distance_to(before)
			if st >= _run_t or before.distance_squared_to(position) < 0.04:
				_stop = STOP_T * (0.8 + 0.6 * G.rng.randf()) * (1.0 if absf(to_player().y) < 160.0 else 0.6)
				set_state(&"idle")
			elif _level() and G.t >= _cd_until and st > 0.1:
				_ask()                       # it is where it wanted to be: it stops dead
		&"windup":
			if telegraphs.is_empty():
				release_token()              # the warning was taken away: stand down
				set_state(&"idle")
		&"stuck":
			var n := int(st / 0.22)
			if n != _tug and st < STUCK - 0.1:
				_tug = n
				pop_squash(1.1, 0.88)
				G.fx.dust(position + Vector2((74.0 if n % 2 == 0 else -74.0) * draw_scale, 0.0), 2, 70.0)
			if st >= STUCK:
				no_flinch = is_champ
				_cd_until = G.t + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
				_stop = 0.2
				_loose_at = G.t
				pop_squash(0.84, 1.2)
				Sfx.play(&"mark_pop", 0.4, 0.8)
				set_state(&"idle")


func _level() -> bool:
	var v := to_player()
	return absf(v.y) <= LEVEL and absf(v.x) <= NEAR


func _think_stop(dt: float) -> void:
	separate(dt)
	var level := _level()
	intent = &"flank" if level else &"close"
	if level and G.t >= _cd_until and _ask():
		return
	if st < _stop:
		return
	# the next scuttle: always to the side; what is missing in height comes along with it, on a slant
	var v := to_player()
	var speed_now := move_speed() * SCUTTLE
	if absf(v.x) > 140.0:
		_side = signf(v.x)               # too far off: towards him
	elif absf(v.x) < 46.0 and absf(v.y) < 60.0:
		_side = -signf(v.x) if absf(v.x) > 4.0 else _side       # not on top of him: to where it can be seen
	else:
		_side = -_side                   # to and fro
	var lo := Cfg.ARENA.position.x + WALL
	var hi := Cfg.ARENA.end.x - WALL
	if (hi - position.x if _side > 0.0 else position.x - lo) < 60.0:
		_side = -_side
	_run_t = lerpf(RUN_T, RUN_FAR, smoothstep(50.0, 160.0, absf(v.y)))
	var up := clampf(v.y / (speed_now * _run_t), -SLANT, SLANT)
	_step = Vector2(_side * sqrt(1.0 - up * up), up) * speed_now
	_run_t = minf(_run_t, (hi - position.x if _side > 0.0 else position.x - lo) / absf(_step.x))      # it stops at the wall
	Sfx.play(&"level_tick", 0.12, 1.5)
	set_state(&"run")


func _ask() -> bool:
	var a := Cfg.ARENA
	var full := REACH - LANE_H * 0.5
	_left = clampf(position.x - a.position.x - LANE_H * 0.5, 4.0, full)
	_right = clampf(a.end.x - position.x - LANE_H * 0.5, 4.0, full)
	if not want_token():
		return false
	warn_strip(position, Vector2.LEFT, _left, LANE_H, WINDUP, dmg, {"on_fire": _pinch})
	warn_strip(position, Vector2.RIGHT, _right, LANE_H, WINDUP, dmg, {"on_fire": _pinch, "silent": true})
	_struck = false
	_step = Vector2.ZERO
	set_state(&"windup")
	Sfx.play(&"shield_up", 0.35, 0.9)
	return true


func plan(c: Telegraph) -> bool:
	_shape(c, Vector2.LEFT, _left)
	return true


func plan_rest(also: Array[Telegraph]) -> void:
	var c := Telegraph.new()
	c.owner = self
	_shape(c, Vector2.RIGHT, _right)
	also.append(c)


func _shape(c: Telegraph, d: Vector2, l: float) -> void:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = d
	c.length = l
	c.width = LANE_H
	c.dur = WINDUP * windup_mul()


## A lane goes off. In the middle, under the crab, they overlap: whoever stands there is hit by one of them, not by both.
func _pinch(t: Telegraph) -> void:
	var pl := world.player
	if not _struck and not pl.dead and t.contains(pl.position, Cfg.PLAYER_RADIUS):
		_struck = true
		world.hurt_player(t.amount, pl.position - t.dir * 30.0, t.knock, t.heavy)
	if telegraphs.is_empty():
		_snapped()


## Both have gone off, hit or miss.
func _snapped() -> void:
	if dead or state != &"windup":
		return
	_tug = 0
	release_token()
	no_flinch = true                 # its claws are in the ground: no blow pulls them out any sooner
	set_state(&"stuck")
	pop_squash(1.35, 0.7)
	Sfx.play(&"slash", 0.7, 0.8)
	G.fx.shake(0.12)
	for d: float in [-1.0, 1.0]:
		var at := position + Vector2(d * ((_left if d < 0.0 else _right) + 6.0), -16.0)
		G.fx.star(at, 30.0, 6, Pal.DARK, 0.1)
		G.fx.dust(at + Vector2(0.0, 14.0), 3, 110.0, Vector2(d, 0.0))


## Stunned or made to stare while it is stuck, it is still stuck.
func stun(sec: float) -> void:
	var was := state
	var t := st
	super.stun(sec)
	if was == &"stuck" and not is_boss:
		set_state(was)
		st = t


func stare(sec: float) -> void:
	if state != &"stuck":
		super.stare(sec)


func on_march(_dt: float, px: float) -> void:
	facing = _hand
	_walked += px


# ======== LOOK ========
# One drawing of the body for every step of its legs, two claws that are drawings of their own on arms the code bends,
# two eyes on stalks. It is always seen from the front; which side the big claw is on is its own (`_hand`).
#   idle     claws up beside its head, the small one opens and shuts, the eyes go sideways to the hero, half shut
#   run      the legs go, the body leans the way it runs, the claws stay behind
#   windup   both claws high over its head, wide open, trembling; the last moment they swing out
#   stuck    the claws shoot to the ends of the lanes, shut, come half back and stick, tips down; it tugs left, right, left

static var A_BODY := Brush.art(&"foes", &"crab")
static var A_CLAW := Brush.art(&"foes", &"crab_claw")
static var A_PINCH := Brush.art(&"foes", &"crab_pinch")

const SHOT := 0.05               # the claws are at the end of the lane this long after it went off ...
const HELD := 0.13               # ... stay there until this ...
const BACK := 0.24               # ... and have come back to where they stick by this


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var run := live and state == &"run"
	var leg := int(_walked / 9.0) % 3 if run or (posted and arrival == &"walk") else int(Kit.t * 1.6 + Kit.phase) % 2
	var act := Kit.breathe(0.03, 2.6)
	var lean := Kit.recoil(self)
	var base := Vector2.ZERO
	# the claws, in figure space: wrist, the way it points, open or shut
	var bob := sin(Kit.t * 2.6 + Kit.phase) * 2.0
	var a := Vector2(47.0, -37.0 + bob)
	var b := Vector2(-45.0, -36.0 - bob)
	var a_dir := Vector2(0.42, -0.9)
	var b_dir := Vector2(-0.4, -0.92)
	var a_shut := false
	var eyes := -1
	var b_shut := fposmod(Kit.t + Kit.phase, 1.7) < 0.12 or absf(fposmod(Kit.t + Kit.phase, 1.7) - 0.26) < 0.07      # clack, clack
	var way := _step.x * float(facing) / maxf(_step.length(), 1.0)
	if live and state == &"idle":
		# it stops dead; what it carries goes on, and comes back
		var on := exp(-9.0 * st) * cos(st * 17.0)
		lean += 0.2 * way * on
		a.x += 9.0 * way * (1.0 - on) * exp(-7.0 * st)
		b.x += 9.0 * way * (1.0 - on) * exp(-7.0 * st)
	elif run:
		way *= smoothstep(0.0, 0.09, st)
		lean += 0.2 * way
		base.y = -absf(sin(_walked * 0.17)) * 3.0
		a += Vector2(-7.0 * way, 3.0)
		b += Vector2(-7.0 * way, 3.0)
	elif live and state == &"windup":
		var full := WINDUP * windup_mul()
		var u := smoothstep(0.0, 0.2, st)
		var go := smoothstep(full - 0.09, full, st)
		var tr := sin(st * 70.0) * 1.4 * smoothstep(0.3, 0.6, st)
		act = Kit.stretch(0.12 * u - 0.24 * go)
		a = a.lerp(Vector2(40.0 + tr, -66.0), u).lerp(Vector2(66.0, -26.0), go)
		b = b.lerp(Vector2(-38.0 + tr, -62.0), u).lerp(Vector2(-62.0, -24.0), go)
		a_dir = a_dir.lerp(Vector2(-0.15, -1.0), u).lerp(Vector2(1.0, 0.1), go)
		b_dir = b_dir.lerp(Vector2(0.15, -1.0), u).lerp(Vector2(-1.0, 0.1), go)
		b_shut = false
	elif live and state == &"stuck":
		leg = 3
		var k := 1.0 / draw_scale
		var far_a := ((_right if facing > 0 else _left) + LANE_H * 0.5) * k - 48.0
		var far_b := ((_left if facing > 0 else _right) + LANE_H * 0.5) * k - 28.0
		var out := smoothstep(0.0, SHOT, st)
		var home := smoothstep(HELD, BACK, st)
		var pull := 0.0
		if st > BACK:
			# tug left, tug right: the body goes, the claws do not
			pull = sin((st - BACK) * 14.3) * 10.0
			if absf(pull) > 6.0:
				eyes = Kit.OUCH              # heave
			base.x = pull
			lean += pull * 0.018
			act = Kit.crouch(1.0, 0.1)
		a = Vector2(lerpf(66.0, maxf(far_a, 40.0), out), -20.0).lerp(Vector2(58.0, -26.0), home)
		b = Vector2(-lerpf(62.0, maxf(far_b, 40.0), out), -19.0).lerp(Vector2(-60.0, -22.0), home)
		a_dir = Vector2(1.0, 0.0).lerp(Vector2(0.62, 0.78), home)
		b_dir = Vector2(-1.0, 0.0).lerp(Vector2(-0.62, 0.78), home)
		a_shut = true
		b_shut = true
	elif Kit.mood == Kit.SHUT:
		a = Vector2(50.0, -16.0)
		b = Vector2(-48.0, -14.0)
		a_dir = Vector2(0.8, 0.6)
		b_dir = Vector2(-0.8, 0.6)
	var up := clampf((G.t - _loose_at) / 0.18, 0.0, 1.0)
	if live and up < 1.0 and state != &"stuck":
		# just come loose: they fly up from where they stuck, a little past where they belong
		up = Mx.ease(Mx.E.OUT_BACK, up)
		a = Vector2(58.0, -26.0).lerp(a, up)
		b = Vector2(-60.0, -22.0).lerp(b, up)
		a_dir = Vector2(0.62, 0.78).slerp(a_dir.normalized(), clampf(up, 0.0, 1.0))
		b_dir = Vector2(-0.62, 0.78).slerp(b_dir.normalized(), clampf(up, 0.0, 1.0))
	# arms behind, then the body, then the claws in front of everything
	a *= act
	b *= act
	_arm(Vector2(25.0, -27.0) * act + base, a, 1.0)
	_arm(Vector2(-25.0, -27.0) * act + base, b, -1.0)
	Kit.pic(self, A_BODY, leg, 0, base, act, lean)
	Kit.eyes_on(self, 0.0, -58.0, 20.5, 7.0, Kit.Eye.SLEEPY, eyes)
	Kit.prop(self, A_CLAW, 1 if a_shut else 0, 0, a, a_dir)
	Kit.prop(self, A_PINCH, 1 if b_shut else 0, 0, b, b_dir, 1.0, true)


func _arm(from: Vector2, to: Vector2, side: float) -> void:
	var d := to - from
	Kit.curve(self, from, from + d * 0.5 + Vector2(side * 5.0, 9.0) * clampf(40.0 / maxf(d.length(), 1.0), 0.0, 1.0), to, Kit.lw * 1.25)
