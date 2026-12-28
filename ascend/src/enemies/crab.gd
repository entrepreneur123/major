extends Enemy
## 옆집꽃게 (crab) — the neighbour who always happens to be standing right beside you. Skill tested: leave a LINE upwards or
## downwards; running away along it does not help.
## Loop: it never walks forwards. A quick scuttle to the side, a stop, a scuttle back, each a little higher or lower, until
## it stands LEVEL with the hero, or with where he will be in a moment when he runs (Enemy.mark) → both claws go up for 0.7 s while a lane fills to its left AND to its right, 190 px each,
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
var _left: float = 0.0           # the two lanes' lengths (cut at the walls)
var _right: float = 0.0
var _struck: bool = false        # these two lanes have had him already
var _tug: int = 0
var _loose_at: float = -9.0       # when its claws last came out of the ground
# looks only, in figure space: how far its shell, its claws and its eyes are from where they belong, and how fast that changes. They are
# all on springs: when it darts off they stay behind, when it stops dead they go on
var _shell: Vector2 = Vector2.ZERO
var _shell_v: Vector2 = Vector2.ZERO
var _big: Vector2 = Vector2.ZERO
var _big_v: Vector2 = Vector2.ZERO
var _small: Vector2 = Vector2.ZERO
var _small_v: Vector2 = Vector2.ZERO
var _eye: Vector2 = Vector2.ZERO
var _eye_v: Vector2 = Vector2.ZERO
var _high: float = 0.0           # how high it stands on its legs just now
var _act: Vector2 = Vector2.ONE
var _lean: float = 0.0
var _dizzy: Vector2 = Vector2.ZERO
var _pose: StringName = &""      # which places its claws have; where they were and how they were turned; what is left of the way over
var _a_was: Vector3 = Vector3.ZERO
var _b_was: Vector3 = Vector3.ZERO
var _a_off: Vector3 = Vector3.ZERO
var _b_off: Vector3 = Vector3.ZERO
var _limp: float = 0.0           # 0..1 how much it has let everything hang
var _seen: float = -9.0          # when it was last drawn, and where it stood then
var _seen_at: Vector2 = Vector2.ZERO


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
				G.fx.foe_dust(position + Vector2((74.0 if n % 2 == 0 else -74.0) * draw_scale, 0.0), 2, 70.0)
			if st >= STUCK:
				no_flinch = is_champ
				_cd_until = G.t + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
				_stop = 0.2
				_loose_at = G.t
				pop_squash(0.84, 1.2)
				Sfx.play(&"mark_pop", 0.4, 0.8)
				set_state(&"idle")


func _level() -> bool:
	var v := mark(wind_of(WINDUP)) - position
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
	var v := way_in(LEVEL) - position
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
		G.fx.star(at, 30.0, 6, Pal.ENEMY, 0.1)
		G.fx.foe_dust(at + Vector2(0.0, 14.0), 3, 110.0, Vector2(d, 0.0))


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


func on_march(_dt: float, _px: float) -> void:
	facing = _hand


## It comes down on all six, and its claws come down after it.
func _fx_land() -> void:
	super._fx_land()
	_big_v.y += 330.0
	_small_v.y += 280.0
	_eye_v.y += 260.0


# ======== LOOK ========
# A shell that hangs on six legs, two claws that are drawings of their own on arms the code bends, two eyes on stalks. It is always
# seen from the front; which side the big claw is on is its own (`_hand`).
# The feet stand on the FLOOR (Kit.foot), three and three, and the shell goes over them; each leg is laid between its hip and its foot. The
# shell, the claws and the eyes are on springs (_springs): the shell is a little late, the eyes later, the big claw last of all.
#   idle     it stops dead and everything it carries goes on, swings back and hangs. The small claw goes clack, clack. While it holds
#            a post it puts its weight from one side to the other, and now and then it says hello with the big claw
#   run      up on its legs, the leading side low, the claws dragged behind
#   windup   both claws high over its head, wide open: clack! Then it draws them in to its sides, elbows back, and sinks, trembling:
#            whoever pulls his fists back like that is going to put them out to both sides
#   stuck    the claws shoot to the ends of the lanes and snap shut there, come half back and stick, tips down. It looks, it heaves at one,
#            at the other, at the first again, gets down on its knees and pulls at both

static var A_BODY := Brush.art(&"foes", &"crab")
static var A_LEG := Brush.art(&"foes", &"crab_leg")
static var A_ARM := Brush.art(&"foes", &"crab_arm")
static var A_CLAW := Brush.art(&"foes", &"crab_claw")
static var A_PINCH := Brush.art(&"foes", &"crab_pinch")

const SHOT := 0.05               # the claws are at the end of the lane this long after it went off ...
const HELD := 0.15               # ... stay there until this ...
const BACK := 0.27               # ... and have come back to where they stick by this
const TUG := 0.22                # seconds between two heaves (think: the dust)

const HIPS: PackedVector2Array = [Vector2(-29, -23), Vector2(-23, -19), Vector2(-17, -15), Vector2(17, -15), Vector2(23, -19), Vector2(29, -23)]
const TOES: PackedVector2Array = [Vector2(-54, -5), Vector2(-42, -3.4), Vector2(-30, -1.6), Vector2(30, -1.6), Vector2(42, -3.4), Vector2(54, -5)]
const KNEES: PackedVector2Array = [Vector2(-13.4, -11.04), Vector2(-12.2, -10.32), Vector2(-11, -9.6), Vector2(11, -9.6), Vector2(12.2, -10.32), Vector2(13.4, -11.04)]

static var _pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var dt := 0.0
	if live:
		dt = clampf(G.t - _seen, 0.0, 0.05)
		if G.t - _seen > 0.25:
			_at_rest()
		_seen = G.t
	var act := Vector2.ONE
	var lean := 0.0
	var high := 0.0
	var limp := 0.0
	var eyes := -1
	var wide := 0.0                      # its feet, further apart
	var face := 0
	# the claws, in figure space: wrist, the way it points, open or shut
	var a := Vector2(47.0, -37.0)
	var b := Vector2(-45.0, -36.0)
	var a_dir := Vector2(0.42, -0.9)
	var b_dir := Vector2(-0.4, -0.92)
	var a_shut := false
	var b_shut := false
	var hold := 1.0                      # how much of their swing the claws have (none where they are thrown or stuck)
	if live and state == &"windup":
		var full := WINDUP * windup_mul()
		# up, a little too high, back ...
		var u := 1.0 - exp(-13.0 * st) * cos(17.0 * st)
		# ... and in, as far back as they go, for longer than one likes
		var c := smoothstep(0.3, 0.5, st / full)
		var last := smoothstep(0.55, 0.98, st / full)
		var tr := Vector2(sin(st * 71.0), cos(st * 59.0)) * (0.5 * u * (1.0 - c) + 1.5 * last)
		act = Kit.stretch(0.1 * u * (1.0 - c) - 0.11 * c - 0.05 * last)
		high = 7.0 * u * (1.0 - c) - 3.0 * c
		wide = 5.0 * c
		a = a.lerp(Vector2(40.0, -68.0), u).lerp(Vector2(41.0 - 9.0 * last, -34.0 + 3.0 * last), c) + tr
		b = b.lerp(Vector2(-38.0, -64.0), u).lerp(Vector2(-40.0 + 9.0 * last, -31.0 + 3.0 * last), c) - tr
		a_dir = _to(_to(a_dir, Vector2(-0.15, -1.0), u), Vector2(1.0, -0.22), c)
		b_dir = _to(_to(b_dir, Vector2(0.15, -1.0), u), Vector2(-1.0, -0.22), c)
		# clack!
		var s := st / full
		a_shut = s > 0.2 and s < 0.27
		b_shut = s > 0.24 and s < 0.31
		hold = 1.0 - u
	elif live and state == &"stuck":
		face = 1
		var k := 1.0 / draw_scale
		var far_a := ((_right if facing > 0 else _left) + LANE_H * 0.5) * k - 48.0
		var far_b := ((_left if facing > 0 else _right) + LANE_H * 0.5) * k - 28.0
		var out := 1.0 - pow(1.0 - clampf((st + 0.012) / SHOT, 0.0, 1.0), 2.0)
		var home := smoothstep(HELD, BACK, st)
		var hum := 5.0 * sin(st * 95.0) * exp(-22.0 * st)      # (they quiver where they have hit)
		a = Vector2(lerpf(32.0, maxf(far_a, 40.0), out) + hum, -22.0).lerp(Vector2(58.0, -26.0), home)
		b = Vector2(-lerpf(31.0, maxf(far_b, 40.0), out) - hum, -21.0).lerp(Vector2(-60.0, -22.0), home)
		# (they come back in the air and go into the ground from above)
		var lift := 15.0 * sin(home * PI)
		a.y -= lift
		b.y -= lift
		a_dir = _to(Vector2.RIGHT, Vector2(0.62, 0.78), home)
		b_dir = _to(Vector2.LEFT, Vector2(-0.62, 0.78), home)
		a_shut = st > SHOT * 0.6
		b_shut = a_shut
		hold = 0.0
		wide = 7.0
		high = -1.0
		act = Kit.crouch(1.0, 0.07)
		if st > BACK:
			var h := _heave(st)
			_shell_v = Vector2.ZERO
			_shell = Vector2(h.x, 0.0)
			lean = h.x * 0.016
			a.x += minf(h.x, 0.0) * 0.32        # the one it heaves at gives a hair
			b.x += maxf(h.x, 0.0) * 0.32
			high += h.y
			if absf(h.x) > 8.0 or st > STUCK - 0.14:
				eyes = Kit.OUCH
			_draw_all(_shell, act, lean, high, wide, a, b, a_dir, b_dir, a_shut, b_shut, eyes, face, dt)
			return
	elif Kit.mood == Kit.SHUT:
		# it lets everything hang: the claws on the floor, the belly too, the eyes over the edge
		a = Vector2(50.0, -15.0)
		b = Vector2(-48.0, -13.0)
		a_dir = Vector2(0.8, 0.6)
		b_dir = Vector2(-0.8, 0.6)
		high = -4.0
		wide = 8.0
		limp = 1.0
		lean = 0.11 * sin(G.t * 7.0 + Kit.phase)
		hold = -0.001                        # (they lie there)
		_dizzy = Vector2(6.0 * sin(G.t * 7.0 + Kit.phase - 0.5), 1.8 * cos(G.t * 14.0 + 2.0 * Kit.phase))
		a -= _dizzy
		b -= _dizzy
	else:
		var going := mo.gait if live else 0.0
		high = 4.5 * going
		# clack, clack: the small one, whatever the rest of it does
		var c := fposmod(Kit.t + Kit.phase, 1.7)
		b_shut = c < 0.1 or absf(c - 0.25) < 0.06
		b_dir = b_dir.rotated(-0.16 * exp(-14.0 * c) - 0.12 * exp(-14.0 * maxf(c - 0.19, 0.0)) * (1.0 if c > 0.19 else 0.0))
		a += Vector2(5.0, 2.0) * going
		b.y += 2.0 * going
		if not live or going < 0.2:
			# it breathes, and puts its weight on the other side now and then
			var way := sin(Kit.t * 0.9 + Kit.phase * 4.0)
			way = clampf(way * 2.4, -1.0, 1.0)
			act = Kit.breathe(0.022, 2.6)
			if live and posted:
				lean = 0.045 * way
				_shell.x = lerpf(_shell.x, 3.0 * way, 0.08)
				_hello(a, a_dir)
				a = _pts[0]
				a_dir = _pts[1]
		if G.t - _loose_at < 0.5 and live:
			# come loose: they fly up over its head and it nearly goes over backwards
			var q := G.t - _loose_at
			var up := 1.0 - exp(-10.0 * q) * cos(15.0 * q)
			a = Vector2(58.0, -26.0).lerp(a, up)
			b = Vector2(-60.0, -22.0).lerp(b, up)
			a_dir = _to(Vector2(0.62, 0.78), a_dir, up)
			b_dir = _to(Vector2(-0.62, 0.78), b_dir, up)
			high += 9.0 * exp(-9.0 * q) * sin(minf(q * 14.0, PI))
	if live:
		_springs(dt, limp)
		a += Vector2(maxf(_big.x, -5.0 + _big.x * 0.2), _big.y) * hold       # (not in front of its eyes)
		b += _small * hold
		a_dir = a_dir.rotated(clampf(_big.x * 0.022, -0.5, 0.5) * hold)
		b_dir = b_dir.rotated(clampf(_small.x * 0.022, -0.5, 0.5) * hold)
		lean += clampf(_shell.x * 0.016, -0.16, 0.16) + clampf(mo.vel.x * float(facing), -300.0, 300.0) * 0.0002
	_draw_all(_shell + _dizzy * _limp, act, lean, high, wide, a, b, a_dir, b_dir, a_shut, b_shut, eyes, face, dt, hold)


## The big claw while it stands at its post: up it goes, over to one side, to the other, and down again (_pts 0 and 1: where, which way).
func _hello(a: Vector2, d: Vector2) -> void:
	var every := 4.4 + float(seed_id % 7) * 0.5
	var q := fposmod(G.t + Kit.phase * 3.0, every) / 1.25
	if q < 1.0 and arrival == &"":
		var up := smoothstep(0.0, 0.2, q) * (1.0 - smoothstep(0.78, 1.0, q))
		var sway := sin(clampf((q - 0.18) / 0.6, 0.0, 1.0) * TAU * 2.0)
		a += Vector2(5.0 * sway, -17.0) * up
		d = _to(d, Vector2(0.1, -1.0), up).rotated(0.42 * sway * up)
	_pts[0] = a
	_pts[1] = d


## From one direction to another by turning (0 is the first, 1 the second, more is past it).
func _to(from: Vector2, to: Vector2, k: float) -> Vector2:
	return from.rotated(from.angle_to(to) * k)


## Stuck: where the shell is (x) and how it rises (y). Every TUG it throws itself away from one claw, having gone up to it first; the
## last time it gets down and pulls at both.
func _heave(s: float) -> Vector2:
	var n := int(s / TUG)
	var way := (1.0 if n % 2 == 1 else -1.0) * float(facing)       # (the dust flies at the left one on the odd beats: it goes to the right)
	if s > 3.0 * TUG + 0.12:
		# down, and further down, all of it shaking
		var u := clampf((s - 3.0 * TUG - 0.12) / 0.12, 0.0, 1.0)
		return Vector2(way * 11.0 * (1.0 - u) + sin(s * 74.0) * 1.6 * u, -3.4 * u)
	var q := (s - float(n) * TUG) / TUG
	if n == 1 and s < TUG + 0.06:
		q = (s - TUG) / TUG
	# there in two or three frames, held by the claw like a dog by its lead, and already on the way to the other one
	var pull := 1.0 - exp(-26.0 * q) * cos(9.0 * q)
	return Vector2(way * (15.0 * pull - 6.0 * smoothstep(0.35, 1.0, q)) - way * 9.0 * exp(-26.0 * q) * (1.0 if n > 1 else 0.0), 2.0 * sin(clampf(q * 1.6, 0.0, 1.0) * PI))


## Drawn again after a while: nothing swings.
func _at_rest() -> void:
	_pose = &""
	_shell = Vector2.ZERO
	_shell_v = Vector2.ZERO
	_big = Vector2.ZERO
	_big_v = Vector2.ZERO
	_small = Vector2.ZERO
	_small_v = Vector2.ZERO
	_eye = Vector2.ZERO
	_eye_v = Vector2.ZERO
	_seen_at = position


## The world moves its feet; the shell comes after, and what hangs on the shell after the shell. All in px of the figure.
func _springs(dt: float, limp: float) -> void:
	if dt <= 0.0:
		return
	var d := (position - _seen_at) / draw_scale
	_seen_at = position
	d.x *= float(facing)
	if d.length_squared() > 1600.0:
		return                               # (put somewhere else)
	if just_struck():
		# its arms fly up, away from the blow
		var h := Vector2(hurt_dir.x * float(facing), hurt_dir.y)
		_big_v += Vector2(h.x * 200.0 + 60.0, -330.0)
		_small_v += Vector2(h.x * 240.0 - 60.0, -380.0)
		_eye_v += Vector2(h.x * -260.0, 40.0)
	var was := _shell
	_shell -= d
	_shell_v += _shell * (-400.0 * dt) - _shell_v * (17.0 * dt) + d * 17.0
	_shell = (_shell + _shell_v * dt).limit_length(12.0)
	var m := d + _shell - was                    # what the shell has really gone
	_big_v += _big * (-130.0 * dt) - _big_v * (8.0 * dt) - m * 5.0
	_big = (_big + _big_v * dt).limit_length(17.0)
	_small_v += _small * (-240.0 * dt) - _small_v * (10.0 * dt) - m * 8.0
	_small = (_small + _small_v * dt).limit_length(15.0)
	_eye_v += _eye * (-330.0 * dt) - _eye_v * (9.0 * dt) - m * 9.0
	_eye = (_eye + _eye_v * dt).limit_length(8.0)
	_limp = move_toward(_limp, limp, dt * 5.0)


func _draw_all(at: Vector2, act: Vector2, lean: float, high: float, wide: float, a: Vector2, b: Vector2, a_dir: Vector2, b_dir: Vector2,
		a_shut: bool, b_shut: bool, eyes: int, face: int, dt: float, hold: float = 0.0) -> void:
	# (one hand smooths all of it: legs, arms and stalks are lines that have to end at the shell)
	var k := 1.0 - exp(-30.0 * dt)
	_act = act if dt <= 0.0 else _act.lerp(act, k)
	_lean = lean if dt <= 0.0 else lerpf(_lean, lean, k)
	act = _act
	lean = _lean
	Kit.free = not preview and state == &"stuck"     # what it does there is as sudden as it looks
	_high = high if dt <= 0.0 and preview else lerpf(_high, high, 1.0 - exp(-24.0 * dt))
	var sq := Kit.sq
	var g := Vector2.ZERO
	# the legs, behind everything. The drawing (hip 0, 0 · knee 16, -5 · foot 12, 15) is laid on three points: hip, knee, foot. The knee is out
	# and up, and goes higher when the foot does:  16 X - 5 Y = knee,  12 X + 15 Y = to
	var feet := Kit.mo
	if feet != null:
		Kit.foot(0, 6, 108.0, 27.0, 8.0)     # (has all six of them walk)
		g = Kit.gait(2.0, 0.035)
	var base := at - Vector2(0.0, _high + g.x)
	var hx := act.x * sq.x
	var hy := act.y * sq.y
	var fy := 1.0 / draw_scale
	var fx := fy / feet.face if feet != null else fy
	for i in 6:
		var toe := TOES[i]
		toe.x += -wide if i < 3 else wide
		if dying_t >= 0.0:
			toe += Vector2(sin(G.t * 34.0 + float(i) * 2.1), cos(G.t * 34.0 + float(i) * 2.1)) * 7.0      # (nothing to stand on)
		elif feet != null:
			var v := feet._feet[i] - position
			toe += Vector2(v.x * fx - float(i) * 21.6 + 54.0, v.y * fy - feet.air[i] * 8.0)
		var hip := HIPS[i]
		hip = base + Vector2(hip.x * hx - lean * hip.y, hip.y * hy)
		var to := (toe - hip).limit_length(58.0)      # (thrown or carried off, it takes its feet with it)
		var knee := KNEES[i] + Vector2(to.x * 0.28, to.y * 0.42)
		Brush.stamp(self, A_LEG, 0, i, hip, (knee * 15.0 + to * 5.0) * (Kit.PIC / 300.0), (to * 16.0 - knee * 12.0) * (Kit.PIC / 300.0), Kit.line, Brush.FLAT)
	# arms, shell, eyes, and the claws in front of it all
	var tip := lean + Kit.tilt
	a.x -= tip * a.y * hold                  # (its arms are part of what leans)
	b.x -= tip * b.y * hold
	a = a * act + base
	b = b * act + base
	tip *= 27.0
	# another state, other places for the claws: they swing over from where they were (thrown, they fly)
	var pose := &"limp" if hold < 0.0 else (&"idle" if state == &"run" else state)
	if dt > 0.0:
		if pose != _pose:
			_a_off = Vector3.ZERO
			_b_off = Vector3.ZERO
			if pose != &"stuck" and _pose != &"":
				_a_off = Vector3(_a_was.x - a.x, _a_was.y - a.y, wrapf(_a_was.z - a_dir.angle(), -PI, PI))
				_b_off = Vector3(_b_was.x - b.x, _b_was.y - b.y, wrapf(_b_was.z - b_dir.angle(), -PI, PI))
			_pose = pose
		a += Vector2(_a_off.x, _a_off.y)
		b += Vector2(_b_off.x, _b_off.y)
		a_dir = a_dir.rotated(_a_off.z)
		b_dir = b_dir.rotated(_b_off.z)
		_a_was = Vector3(a.x, a.y, a_dir.angle())
		_b_was = Vector3(b.x, b.y, b_dir.angle())
		_a_off *= exp(-13.0 * dt)
		_b_off *= exp(-18.0 * dt)
	_line(Vector2(25.0 + tip, -27.0) * act * sq + base, a, 0, 1.0)
	_line(Vector2(-25.0 + tip, -27.0) * act * sq + base, b, 0, -1.0)
	var e := _eye + Vector2(0.0, 6.0 * _limp)
	var gap := 20.5 + 21.0 * _limp
	_stalks(base, act, lean, e, gap)
	Kit.pic(self, A_BODY, face, 0, base, act, lean, g.y)
	Kit.eyes_on(self, e.x, -58.0 + e.y + e.x * e.x * 0.03, gap, 8.4, Kit.Eye.BALL, eyes)
	Kit.free = true                          # (they stay on their arms)
	Kit.prop(self, A_CLAW, 1 if a_shut else 0, 0, a, a_dir)
	Kit.prop(self, A_PINCH, 1 if b_shut else 0, 0, b, b_dir, 1.0, true)
	Kit.free = false


## What its eyes stand on: from the shell to the ball, as far as that has swung.
func _stalks(base: Vector2, act: Vector2, lean: float, e: Vector2, gap: float) -> void:
	var s := Kit.sq * act
	var tip := lean + Kit.tilt
	var y := -58.0 + e.y + e.x * e.x * 0.03
	var foot := base + Vector2(tip * 35.0, -35.0) * s
	var top := base + Vector2(e.x - tip * y, y) * s
	var half := Vector2(gap * 0.5 * s.x, 0.0)
	var in_ := Vector2(9.5 * s.x, 0.0)
	_line(foot - in_, top - half, 1, 1.0)
	_line(foot + in_, top + half, 1, 1.0)


## A line of the drawing `f` from one point to another; however long, it stays as thick as it is.
func _line(from: Vector2, to: Vector2, f: int, side: float) -> void:
	var d := to - from
	Brush.stamp(self, A_ARM, f, 0, from + d * 0.5, d * (Kit.PIC / 30.0), d.orthogonal().normalized() * (-Kit.PIC * side), Kit.line, Brush.FLAT)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_hand", &"_side", &"_stop", &"_tug", &"no_flinch"]
const KEPT_T: Array[StringName] = [&"_cd_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"stuck"])
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
