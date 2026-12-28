extends Enemy
## 코찔찔이 (sneezer) — a lump of a kid with an enormous cold. Skill tested: walk ROUND something instead of away from it.
## Loop: shuffles up in little pushes, a drop growing out of its nose (sniff, and it is gone again) → breathes in, in JERKS jerks,
##   leaning further back each time, while a wide fan (R, +-HALF degrees) fills in front of it. All that time it turns after the hero,
##   but slowly (TURN), and for the last LOCK s not at all → HA-CHOO: a scratch, and whoever stands in the fan flies KNOCK px (into
##   the others, or into the wall); the kid itself is thrown a step back → wipes its nose and sees double for WIPE s.
## To beat it: up close and round behind it while it breathes in; there it cannot turn fast enough, and it is wide open afterwards.
## A hero who runs it does not aim at where he is but at where he will be when it goes off (Enemy.mark), and shuffles into his way.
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
				_dir = _dir.rotated(clampf(_dir.angle_to(mark(_tele.dur - _tele.t) - position), -TURN * dt, TURN * dt))
				_tele.dir = _dir
				_face(_dir)
		&"choo":
			var u := clampf(st / RECOIL_T, 0.0, 1.0)
			position = Mx.clamp_to_rect(_from - _dir * RECOIL * Mx.ease(Mx.E.OUT_QUAD, u), Cfg.ARENA, Cfg.ARENA_PAD)
			if st >= CHOO:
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
		walk_to(way_in(RING), dt, push)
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
	var at := mark(wind_of(WINDUP)) - position
	if G.t >= _next_at and at.length() <= START_R and not world.player.dead:
		_dir = at.normalized() if at.length() > 1.0 else Vector2(facing, 0.0)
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
	_weak_until = G.t + CHOO + WIPE      # (now: whoever strikes at once gets his opening too)
	add_vuln(&"wipe", WIPE_VULN, CHOO + WIPE)
	set_state(&"choo")
	# the wet part: thrown out over the fan, gone before anybody can take it for something that still hurts
	G.fx.play(A_SPRAY, position + _dir * 14.0, _dir, R * 0.9, 0.24, {"col": Pal.LIGHT, "mode": Brush.FOE, "flip": _dir.x < 0.0, "under": true})
	G.fx.foe_dust(position + _dir * 40.0, 5, 220.0, _dir)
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
# One lump on two short feet, sleepy eyes, and a nose that is a character of its own: it hangs on his face by a spring, comes along later
# and swings on (so does his one arm, and the drop under the nose, on a string that code lengthens).
#   shuffles  the whole lump tips over onto the foot that stands
#   sniffs    the nose wrinkles, up goes the drop; every other time the mitten goes under it
#   breathes in, three times, each time further back and up on his toes, and lets a little go again; after the third he stands quite
#             still, then he begins to shake, and the nose gets bigger and bigger
#   HA-CHOO   the nose first, the kid behind it, the arm last; blown back he totters on his heels
#   wipes     sits down with a bump, everything goes round; the mitten rubs the nose to and fro; he pushes himself up again

static var A_IDLE := Brush.art(&"foes", &"sneezer")
static var A_IN := Brush.art(&"foes", &"sneezer_in")
static var A_OUT := Brush.art(&"foes", &"sneezer_out")
static var A_WIPE := Brush.art(&"foes", &"sneezer_wipe")
static var A_NOSE := Brush.art(&"foes", &"sneezer_nose")   # 0 from the side, 1 from below (two holes)
static var A_MITT := Brush.art(&"foes", &"sneezer_mitt")
static var A_DROP := Brush.art(&"foes", &"sneezer_drop")
static var A_SPRAY := Brush.art(&"foes", &"sneezer_spray")
const LIFT := 4.0                # px the lump is carried over the floor: his feet are to be seen
const ARM := 27.0
static var _pt := PackedVector2Array()
var _nx := Man.Lag.new(4.6, 0.34)        # where the nose is, and where the mitten is
var _ny := Man.Lag.new(4.6, 0.34)
var _hx := Man.Lag.new(4.0, 0.5)
var _hy := Man.Lag.new(4.0, 0.5)
var _wob := Man.Lag.new(2.7, 0.26)       # how far a blow has tipped him (radians)
var _late_at: float = -9.0
var _late_dt: float = -1.0
var _hit_seen: float = -9.0
var _blew: float = -9.0                  # the sneeze that has thrown the nose already


## He is as deep as he is wide: turning round he never gets thin as a card.
func face_w() -> float:
	var w := super.face_w()
	return signf(w) * lerpf(0.55, 1.0, absf(w))


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	_late_dt = G.t - _late_at if not preview else -1.0
	if _late_dt > 0.25:
		_late_dt = -1.0
	_late_at = G.t
	if live and hurt_until > _hit_seen + 0.02:
		_hit_seen = hurt_until
		if hurt_until > G.t:
			var way := hurt_dir.x * Kit.side
			_wob.v += 4.6 * way
			_nx.v += 420.0 * way
			_ny.v -= 160.0
			_hy.v -= 520.0
	var free := live and stagger_t <= 0.0 and stun_t <= 0.0
	if live and state != &"choo" and (state == &"wipe" or G.t < _weak_until):
		_draw_wipe()
	elif free and state == &"inhale" and _tele != null:
		_draw_in()
	elif free and state == &"choo":
		_draw_out()
	else:
		_draw_idle(live)


func _draw_idle(live: bool) -> void:
	# the drop grows until it nearly falls, then a sniff: up it goes, and the whole kid with it
	var clock := Kit.t + Kit.phase * 3.0
	var s := fposmod(clock, DROP_EVERY)
	var sniff := 1.0 - clampf(absf(s - 0.12) / 0.12, 0.0, 1.0)
	var grow := smoothstep(0.3, DROP_EVERY, s) if s > 0.3 else 1.0 - clampf(s / 0.12, 0.0, 1.0)
	_feet(0.0)
	var g := Kit.gait(3.4, 0.17)
	var rot := g.y - 0.1 * sniff
	var x := g.y * 16.0
	var act := Kit.breathe(0.03, 2.4) * Kit.stretch(0.1 * sniff)
	var dizzy := live and stun_t > 0.0
	if dizzy:
		rot += 0.17 * sin(G.t * 4.2 + Kit.phase)
		act *= Kit.stretch(-0.06 + 0.04 * cos(G.t * 8.4 + Kit.phase * 2.0))
	Kit.pic(self, A_IDLE, 0, Kit.boil(3), Vector2(x, -LIFT - g.x), act, Kit.recoil(self), rot + _late(_wob, 0.0))
	Kit.eyes_on(self, 6.4, -42.0, 15.6, 5.8, Kit.Eye.SLEEPY)
	var at := _nose(Kit.on(16.4, -28.0) + Vector2(0.0, -3.4 * sniff), 0.07 + rot, Vector2(0.96 + 0.1 * sniff, 0.96 - 0.2 * sniff), 1, 5.5 if stagger_t <= 0.0 else 14.0)
	_drop(at + Vector2(7.0, 6.4), 1.0 + 8.0 * grow, _swing * (0.35 + 0.65 * grow), 0.5 + 0.32 * grow)
	# the arm hangs and is carried along; every other sniff it comes up and does what a handkerchief is for
	var hand := Kit.on(-17.0, -12.0) + Vector2(-5.0 * mo.gait if live else 0.0, 0.0)
	if live and not dizzy and stagger_t <= 0.0 and s > 0.2 and s < 0.78 and int(clock / DROP_EVERY) % 2 == 0:
		hand = at + Vector2(-1.0 + 4.6 * sin((s - 0.2) * 22.0), 9.4)
		_nx.v += 26.0 * cos((s - 0.2) * 22.0)
	_arm(Kit.on(-13.0, -26.5), hand)


## Two short feet that stay where they are put, as long as the legs reach: blown back it skids on them. `heel` 0..1 = up on his toes,
## < 0 = back on his heels. `up` px the lump is higher than usual.
func _feet(heel: float, up: float = 0.0) -> void:
	for i in 2:
		var home := Vector2(20.0 * (float(i) - 0.5), 0.0)
		var at := home + (Kit.foot(i, 2, 20.0, 16.0, 7.0) - home).limit_length(11.0)
		var h := maxf(heel, clampf(-at.y / 7.0, 0.0, 1.0) * 0.8) if heel >= 0.0 else heel
		var ankle := at + Vector2(-1.0, -5.4 * maxf(h, 0.0))
		var hip := Vector2(home.x * 0.75, -9.0 - LIFT - up)
		var toe := at + Vector2(6.6, minf(h, 0.0) * 5.0)
		_line(hip, (hip + ankle) * 0.5 + Vector2(1.6, 0.0), ankle, toe)
		Ink.disc(self, toe, Kit.lw * 0.5, Kit.line)


## The nose, on its spring round the place it belongs to (never further from it than `loose` px); whichever way it flies it gets longer.
## Returns where it is.
func _nose(at: Vector2, a: float, k: Vector2, holes: int = 1, loose: float = 14.0) -> Vector2:
	var p := Vector2(_late(_nx, at.x), _late(_ny, at.y))
	var off := (p - at).limit_length(loose)
	_nx.x = at.x + off.x
	_ny.x = at.y + off.y
	p = at + off + Vector2(-4.0 * _swing, 0.0)
	var v := Vector2(_nx.v, _ny.v)
	var far := minf(v.length() / 1000.0, 0.34)
	var ax := Vector2.from_angle(a + 0.45 * _swing) * k.x
	var ay := Vector2.from_angle(a + 0.45 * _swing + PI * 0.5) * k.y
	if far > 0.02:
		var d := v.normalized()
		var n := d.orthogonal()
		ax += d * d.dot(ax) * far - n * n.dot(ax) * far * 0.5
		ay += d * d.dot(ay) * far - n * n.dot(ay) * far * 0.5
	Brush.stamp(self, A_NOSE, holes - 1, 0, p, ax * Kit.PIC, ay * Kit.PIC, Kit.line if Kit.solid else Kit.shade, Brush.FLAT if Kit.solid else Brush.FOE)
	return p


## His arm: a string with a mitten at its end that wants to be at `to`.
func _arm(a: Vector2, to: Vector2) -> void:
	var v := (Vector2(_late(_hx, to.x), _late(_hy, to.y)) - a).limit_length(ARM + 9.0)
	var l := v.length()
	var b := a + v
	var c := a + v * 0.5 + Vector2(-0.6, 0.8) * sqrt(maxf(0.0, ARM * ARM - l * l)) * 0.55
	var m := a.lerp(b, 0.5).lerp(c, 0.5)
	_line(a, a.lerp(c, 0.5).lerp(m, 0.34), b.lerp(c, 0.5).lerp(m, 0.34), b)
	Ink.disc(self, a, Kit.lw * 0.5, Kit.line)
	Kit.free = true
	Kit.prop(self, A_MITT, 0, 0, b, (b - c).normalized() if l > 1.0 else Vector2.DOWN)
	Kit.free = false


## One line through four points: a limb.
func _line(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	var u := (b - a).normalized()
	var v := (c - b).normalized()
	if u.dot(v) < -0.35 or v.dot((d - c).normalized()) < -0.35:
		# (folded together: with a round joint, a mitre would be a thorn)
		Ink.seg(self, a, b, Kit.lw, Kit.line)
		Ink.disc(self, b, Kit.lw * 0.5, Kit.line)
		Ink.seg(self, b, c, Kit.lw, Kit.line)
		Ink.disc(self, c, Kit.lw * 0.5, Kit.line)
		Ink.seg(self, c, d, Kit.lw, Kit.line)
		return
	if _pt.size() != 4:
		_pt.resize(4)
	_pt[0] = a
	_pt[1] = b
	_pt[2] = c
	_pt[3] = d
	Ink.path(self, _pt, Kit.lw, Kit.line, -1.0, 4, false)


func _late(l: Man.Lag, to: float) -> float:
	if _late_dt < 0.0:
		l.x = to
		l.v = 0.0
		return to
	return l.to(to, _late_dt)


## What hangs from its nose: `long` px of string, turned `a` rad out of the plumb line, and a drop at the end.
func _drop(p: Vector2, long: float, a: float, k: float) -> void:
	var d := Vector2(-sin(a), cos(a))
	var e := p + d * long
	if long > 4.0:
		Ink.disc(self, p, 3.2 * k, Kit.line)
		Ink.seg(self, p, e, 6.4 * k, Kit.line)
		Ink.seg(self, p, e + d * 2.0, 2.4 * k, Kit.shade)
	Kit.prop(self, A_DROP, 0, 0, e, d.orthogonal(), k)


## Three breaths, each one deeper than the last, and hardly any of it let out again.
func _draw_in() -> void:
	var f := _tele.frac()
	var w := f * float(JERKS)
	var i := minf(floorf(w), float(JERKS - 1))
	var j := w - i
	var last := i >= float(JERKS - 1)
	# a jerk goes a little too far; then half of it is lost again, only the last one is kept
	var u := clampf(j / 0.3, 0.0, 1.0)
	var got := u * u * (3.0 - 2.0 * u) + 0.3 * sin(u * PI) * u
	var full := (i + got - (0.0 if last else 0.34 * smoothstep(0.4, 0.98, j))) / float(JERKS)
	var shake := smoothstep(0.83, 1.0, f)
	var itch := sin(G.t * 82.0) * shake
	var up := 6.0 * full
	_feet(clampf(full * 1.1, 0.0, 1.0), up)
	var act := Vector2(0.92 + 0.2 * full, 0.86 + 0.28 * full) * Kit.stretch(0.03 * shake)
	Kit.pic(self, A_IN, 0, 0, Vector2(2.0 + 4.0 * full + itch * 1.7, -LIFT - up), act, 0.0, 0.34 - 0.6 * full - 0.03 * shake + _late(_wob, 0.0))
	Kit.eyes_on(self, -14.4, -41.0, 14.6, 5.6, Kit.Eye.SLEEPY, Kit.OUCH if shake > 0.3 else (Kit.SHUT if j < 0.3 or last else Kit.CALM))
	var big := 0.94 + 0.12 * full + 0.36 * shake
	_nose(Kit.on(-2.0, -56.6) + Vector2(-itch, itch) * 1.2, -0.75 - 0.3 * full, Vector2(big * (1.0 + 0.1 * itch), big * (1.0 - 0.1 * itch)), 2)
	_arm(Kit.on(-17.0, -30.0), Kit.on(-30.0 - 8.0 * full, -13.0 - 20.0 * full) + Vector2(0.0, 2.4 * itch))
	if j < 0.4 and not Kit.solid:
		# the air goes in: three strokes that run to its nose
		var n := Kit.on(4.0, -64.0)
		var q0 := j * 2.5
		for q in 3:
			var o := Vector2.from_angle(-0.95 + 0.5 * float(q))
			var far := lerpf(48.0, 16.0, q0)
			Ink.stroke(self, n + o * far, n + o * (far + 15.0 * (1.0 - q0 * 0.6)), 3.4 * (1.0 - q0 * 0.5), Kit.line)


## All of it out at once: he is behind his nose, then under it, and then he has to see where his feet are.
func _draw_out() -> void:
	if _blew < G.t - st - 0.02:
		_blew = G.t
		_nx.v = 1100.0
		_ny.v = 260.0
		_hx.v = -500.0
		_hy.v = -300.0
	var back := smoothstep(0.13, CHOO, st)
	_feet(-1.0 if st > 0.05 else 0.5)
	var shot := 1.0 - smoothstep(0.02, 0.09, st)
	var act := Vector2(1.06 + 0.3 * shot, 0.94 - 0.2 * shot) * Kit.stretch(0.1 * back)
	Kit.free = st < 0.05                     # (no half-way picture: it is a sneeze)
	Kit.pic(self, A_OUT, 0, 0, Vector2(5.0 + 5.0 * shot - 8.0 * back, -LIFT - 1.5), act, 0.0, 0.2 + 0.1 * shot - 0.44 * back)
	Kit.free = false
	Kit.eyes_on(self, 6.0, -37.6, 14.0, 5.6, Kit.Eye.BALL, Kit.OUCH)
	_nose(Kit.on(29.0, -39.6), -0.24 + 0.2 * shot, Vector2(1.04 + 0.22 * shot, 1.0 - 0.1 * shot))
	_arm(Kit.on(-15.0, -30.0), Kit.on(-36.0, -40.0 + 22.0 * back))


## On its bottom; the mitten goes to and fro under the nose and takes it along, and he sees two of everything.
func _draw_wipe() -> void:
	var s := maxf(WIPE - (_weak_until - G.t), 0.0)
	var down := clampf(s / 0.09, 0.0, 1.0)
	var y := -6.0 * (1.0 - down * down) - 4.0 * maxf(0.0, sin(clampf((s - 0.09) / 0.15, 0.0, 1.0) * PI))
	var act := Kit.stretch(-0.24 * Kit.spring(maxf(s - 0.09, 0.0), 3.6, 6.5) * down)
	# round and round, less and less
	var rot := 0.15 * exp(-1.6 * s) * sin(s * 7.5 + 2.6) - 0.28 * (1.0 - down)
	var on := smoothstep(0.26, 0.36, s) * (1.0 - smoothstep(0.76, 0.84, s))
	var rub := sin((s - 0.26) * 25.0) * on
	# the last of it: he leans on it and gets up
	var rise := smoothstep(WIPE - 0.17, WIPE, s)
	Kit.pic(self, A_WIPE, 0, 0, Vector2(rub * 0.9 + 3.0 * rise - 3.0 * (1.0 - down), y - 3.0 * rise), act * Kit.stretch(-0.12 * sin(rise * PI) + 0.06 * rise), Kit.recoil(self),
			rot + 0.045 * rub + 0.22 * rise + _late(_wob, 0.0))
	if Kit.mood == Kit.OUCH or Kit.mood == Kit.SHUT or Kit.solid:
		Kit.eyes_on(self, 1.6, -34.6, 14.6, 5.8)
	elif on > 0.5:
		Kit.eyes_on(self, 1.6, -34.6, 14.6, 5.8, Kit.Eye.SLEEPY, Kit.SHUT)
	else:
		for i in 2:
			var p := Kit.on(1.6 + 14.6 * (float(i) - 0.5), -34.6)
			p += Vector2.from_angle(s * 9.0 * (1.0 if i == 0 else -1.0) + 1.5) * 2.4
			Brush.stamp(self, Kit.A_EYE, 5, i, p, Vector2(Kit.PIC * 5.8 / 9.9, 0.0), Vector2(0.0, Kit.PIC * 5.8 / 9.9), Kit.mark)
	var at := _nose(Kit.on(14.0, -26.0) + Vector2(5.0 * rub, -1.6 * on), 0.14 + rot + 0.24 * rub, Vector2(1.0 - 0.06 * on, 1.0 - 0.1 * on))
	var hand := Kit.on(-21.0, -6.0)
	if on > 0.0:
		hand = hand.lerp(at + Vector2(1.0 + 4.0 * rub, 7.0), on)
	elif rise > 0.0:
		hand = Kit.on(-12.0, -2.0)
	_arm(Kit.on(-14.0, -24.0), hand)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_side", &"_dir"]
const KEPT_T: Array[StringName] = [&"_next_at", &"_weak_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"choo"])
	if mid_attack():
		d["_next_at"] = 0.0               # (its wait began with the warning that is gone: it asks at once)
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
	if state == &"choo":
		_from = position + _dir * RECOIL * Mx.ease(Mx.E.OUT_QUAD, clampf(st / RECOIL_T, 0.0, 1.0))
