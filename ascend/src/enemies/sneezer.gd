extends Enemy
## 코찔찔이 (sneezer) — a lump of a kid with an enormous cold. Skill tested: walk ROUND something instead of away from it.
## Loop: shuffles up in little pushes, a drop growing out of its nose (sniff, and it is gone again) → breathes in, in JERKS jerks,
##   leaning further back each time, while a wide fan (R, +-HALF degrees) fills in front of it. All that time it turns after the hero,
##   but slowly (TURN), and for the last LOCK s not at all → HA-CHOO: a scratch, and whoever stands in the fan flies KNOCK px (into
##   the others, or into the wall); the kid itself is thrown a step back → wipes its nose and sees double for WIPE s.
## To beat it: up close and round behind it while it breathes in; there it cannot turn fast enough, and it is wide open afterwards.
## Far away the fan is long: whoever runs straight back from the middle of it is caught at its edge.

const R := 200.0
const HALF := 38.0
const START_R := 168.0           # it begins to breathe in at a hero this near
const WINDUP := 1.12
const JERKS := 3
const TURN := 0.95               # rad/s: a walking hero goes round it faster than this up to ~260 px
const LOCK := 0.32               # the fan lies still for this long before it goes off
const KNOCK := 225.0
const RECOIL := 26.0             # it is blown back this far itself ...
const RECOIL_T := 0.12
const CHOO := 0.26               # ... and stands there with its mouth open
const WIPE := 1.15
const WIPE_VULN := 0.15
const COOLDOWN := 2.5            # x Tune.tempo, counted from the sneeze
const RING := 116.0              # its place round the hero
const PUSH_LEN := 12.0           # px of ground from push to push of its shuffle (about a step)
const DROP_EVERY := 2.3          # seconds from sniff to sniff

var _dir: Vector2 = Vector2.RIGHT
var _tele: Telegraph = null
var _next_at: float = 0.0
var _weak_until: float = -9.0    # it wipes its nose until then (a blow does not end that)
var _from: Vector2
var _side: float = 1.0           # which way it goes round him
var _swing: float = 0.0          # looks: the drop is a weight on a string: how far it swings (radians) ...
var _swing_v: float = 0.0        # ... how fast ...
var _swing_x: float = 0.0        # ... and how fast the nose went that it hangs from


func setup() -> void:
	radius = 23.0
	body_h = 56.0
	poise = true
	_side = 1.0 if seed_id % 2 == 0 else -1.0
	_next_at = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 7) * 0.13


func think(dt: float) -> void:
	match state:
		&"idle":
			if G.t < _weak_until:
				set_state(&"wipe")
				return
			_think_idle(dt)
		&"inhale":
			if _tele == null or _tele.cancelled:
				# the warning was taken away (the hero fell, the round is over): it breathes out again
				_tele = null
				release_token()
				set_state(&"idle")
				return
			if _tele.t < _tele.dur - LOCK:
				_dir = _dir.rotated(clampf(_dir.angle_to(to_player()), -TURN * dt, TURN * dt))
				_tele.dir = _dir
				_face(_dir)
		&"choo":
			var u := clampf(st / RECOIL_T, 0.0, 1.0)
			position = Mx.clamp_to_rect(_from - _dir * RECOIL * Mx.ease(Mx.E.OUT_QUAD, u), Cfg.ARENA, Cfg.ARENA_PAD)
			if st >= CHOO:
				_weak_until = G.t + WIPE
				add_vuln(&"wipe", WIPE_VULN, WIPE)
				set_state(&"wipe")
		&"wipe":
			if G.t >= _weak_until:
				pop_squash(0.92, 1.1)
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	var v := to_player()
	var d := v.length()
	# it hardly lifts its feet: every step is a push that dies away (counted by the ground it has covered; 1 on average)
	var push := 0.55 + 0.82 * absf(sin(mo.px * PI / PUSH_LEN + float(seed_id % 13)))
	if d > RING + 30.0:
		intent = &"close"
		walk_to(world.player.position, dt, push)
		separate(dt)
	else:
		intent = &"flank"
		if surround(dt, RING, push * 0.8) == 0.0:
			# on its place and not its turn: it shuffles on round him, and turns back at the wall
			go(Vector2(-v.y, v.x) / maxf(d, 1.0) * _side * move_speed() * 0.5 * push, dt)
			var in_court := Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)
			if in_court.distance_squared_to(position) > 0.01:
				_side = -_side
			position = in_court
	face_player()
	if G.t >= _next_at and d <= START_R and not world.player.dead:
		_dir = v / d if d > 1.0 else Vector2(facing, 0.0)
		if want_token():
			_breathe_in()


## The drop swings whatever the kid does: left behind when it starts, carried on when it stops or turns round.
func tick(dt: float) -> void:
	super.tick(dt)
	if dt <= 0.0:
		return
	var vx := mo.vel.x * float(facing)
	_swing_v += (vx - _swing_x) * 0.045 - (_swing * 95.0 + _swing_v * 3.6) * dt
	_swing_x = vx
	_swing = clampf(_swing + _swing_v * dt, -0.9, 0.9)


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = R
	c.dir = _dir
	c.half = deg_to_rad(HALF)
	c.dur = WINDUP * windup_mul()
	return true


func _breathe_in() -> void:
	_face(_dir)
	_tele = warn_sector(position, R, _dir, HALF, WINDUP, dmg, {"knock": KNOCK, "then": _choo})
	_next_at = G.t + WINDUP + tempo(COOLDOWN)
	set_state(&"inhale")


func _face(d: Vector2) -> void:
	if absf(d.x) > 0.12:
		facing = 1 if d.x > 0.0 else -1


func _choo(_landed: bool) -> void:
	_tele = null
	release_token()
	_from = position
	set_state(&"choo")
	# the wet part: thrown out over the fan, gone before anybody can take it for something that still hurts
	G.fx.play(A_SPRAY, position + _dir * 14.0, _dir, R * 0.9, 0.24, {"col": Pal.LIGHT, "mode": Brush.PLAIN, "flip": _dir.x < 0.0, "under": true})
	G.fx.dust(position + _dir * 40.0, 5, 220.0, _dir)
	G.fx.shake(0.16)
	Sfx.play(&"keg_kick", 0.6, 0.8)
	Sfx.play(&"swing_heavy", 0.55, 1.25)


func on_flinch() -> void:
	_tele = null


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		_tele = null


# ======== LOOK ========
# One lump, short legs, sleepy eyes, and a nose that is a character of its own. Four drawings; the drop under the nose is a drawing
# too, on a string that code lengthens and swings. Breathing in it grows and tips back jerk by jerk; the sneeze throws it forward.

static var A_IDLE := Brush.art(&"foes", &"sneezer")
static var A_IN := Brush.art(&"foes", &"sneezer_in")
static var A_OUT := Brush.art(&"foes", &"sneezer_out")
static var A_WIPE := Brush.art(&"foes", &"sneezer_wipe")
static var A_DROP := Brush.art(&"foes", &"sneezer_drop")
static var A_SPRAY := Brush.art(&"foes", &"sneezer_spray")


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var free := live and stagger_t <= 0.0 and stun_t <= 0.0
	if live and (state == &"wipe" or G.t < _weak_until):
		_draw_wipe()
		return
	if free and state == &"inhale" and _tele != null:
		_draw_in()
		return
	if free and state == &"choo":
		var u := clampf(st / CHOO, 0.0, 1.0)
		# (its own sneeze throws it back: it stumbles to keep its feet under it)
		_feet()
		Kit.pic(self, A_OUT, 0, 0, Vector2(2.0 * Kit.spring(st, 2.2, 9.0), 0.0), Kit.stretch(-0.16 * Kit.spring(st, 4.0, 6.0)), 0.0, 0.14 * Kit.spring(st, 1.6, 7.0))
		Kit.eyes_on(self, 6.0, -37.6, 14.0, 5.6, Kit.Eye.BALL, Kit.OUCH)
		return
	# the drop grows until it nearly falls, then a sniff: up it goes, and the whole kid with it
	var s := fposmod(Kit.t + Kit.phase * 3.0, DROP_EVERY)
	var sniff := 1.0 - clampf(absf(s - 0.12) / 0.12, 0.0, 1.0)
	var grow := smoothstep(0.3, DROP_EVERY, s) if s > 0.3 else 1.0 - clampf(s / 0.12, 0.0, 1.0)
	# a heavy lump over two short feet: it tips over to the one that stands, and the other one just gets there
	_feet()
	var g := Kit.gait(2.6, 0.1)
	Kit.pic(self, A_IDLE, 0, Kit.boil(3), Vector2(0.0, -g.x), Kit.breathe(0.03, 2.4) * Kit.stretch(0.07 * sniff), Kit.recoil(self), g.y - 0.07 * sniff)
	Kit.eyes_on(self, 6.4, -42.0, 15.6, 5.8, Kit.Eye.SLEEPY)
	_drop(Kit.on(22.0, -23.0), 1.0 + 8.0 * grow, _swing * (0.35 + 0.65 * grow), 0.5 + 0.32 * grow)


## Two short feet that stay where they are put, as long as the legs reach: blown back it skids on them.
func _feet() -> void:
	for i in 2:
		var home := Vector2(19.0 * (float(i) - 0.5), 0.0)
		var at := home + (Kit.foot(i, 2, 19.0, 14.0, 4.5) - home).limit_length(8.5)
		Kit.leg(self, Vector2(home.x * 0.75, -9.0), at, 6.0, 1.5)


## What hangs from its nose: `long` px of string, turned `a` rad out of the plumb line, and a drop at the end.
func _drop(p: Vector2, long: float, a: float, k: float) -> void:
	var d := Vector2(-sin(a), cos(a))
	var e := p + d * long
	if long > 4.0:
		Ink.stroke(self, p, e, 6.4 * k, Kit.line)
		Ink.stroke(self, p, e + d * 2.0, 2.4 * k, Kit.shade)
	Kit.prop(self, A_DROP, 0, 0, e, d.orthogonal(), k)


## Three breaths, each one deeper than the last, and none let out again.
func _draw_in() -> void:
	var w := _tele.frac() * float(JERKS)
	var i := minf(floorf(w), float(JERKS - 1))
	var j := w - i
	var full := (i + smoothstep(0.0, 0.3, j) - 0.16 * smoothstep(0.45, 0.95, j) * (1.0 if i < float(JERKS - 1) else 0.0)) / float(JERKS)
	var shiver := smoothstep(0.72, 1.0, _tele.frac())
	_feet()
	Kit.pic(self, A_IN, 0, 0, Vector2(sin(G.t * 80.0) * 1.6 * shiver, 0.0), Vector2(0.9 + 0.26 * full, 0.88 + 0.28 * full), 0.0, 0.2 - 0.42 * full)
	Kit.eyes_on(self, -14.4, -41.0, 14.6, 5.6, Kit.Eye.SLEEPY, Kit.SHUT if shiver > 0.0 else Kit.CALM)
	if j < 0.5 and not Kit.solid:
		# the air goes in: three strokes that run to its nose
		var n := Kit.on(4.0, -64.0)
		var u := j * 2.0
		for q in 3:
			var o := Vector2.from_angle(-0.95 + 0.5 * float(q))
			var far := lerpf(46.0, 14.0, u)
			Ink.stroke(self, n + o * far, n + o * (far + 15.0 * (1.0 - u * 0.6)), 3.4 * (1.0 - u * 0.5), Kit.line)


## On its bottom, the sleeve goes to and fro under the nose, and it sees two of everything.
func _draw_wipe() -> void:
	var s := WIPE - (_weak_until - G.t)
	# twice to and fro, a rest, and again
	var rub := sin(s * 19.0) * smoothstep(0.1, 0.7, 0.5 - 0.5 * cos(s * TAU / 0.56))
	Kit.pic(self, A_WIPE, 0, 0, Vector2(rub * 2.6, 0.0), Kit.stretch(-0.2 * Kit.spring(s, 3.2, 5.5) + 0.025 * absf(rub)), Kit.recoil(self), 0.12 * Kit.spring(s, 1.5, 3.2) + 0.03 * rub)
	if Kit.mood == Kit.OUCH or Kit.mood == Kit.SHUT or Kit.solid:
		Kit.eyes_on(self, 1.6, -34.6, 14.6, 5.8)
		return
	for i in 2:
		var p := Kit.on(1.6 + 14.6 * (float(i) - 0.5), -34.6)
		Brush.stamp(self, Kit.A_EYE, 0, i, p, Vector2(Kit.PIC * 5.8 / 9.9, 0.0), Vector2(0.0, Kit.PIC * 5.8 / 9.9), Kit.mark)
		Ink.disc(self, p + Vector2.from_angle(s * 9.0 * (1.0 if i == 0 else -1.0) + 1.5) * 2.7, 1.8, Kit.mark)
