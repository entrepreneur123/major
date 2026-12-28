extends Enemy
## 꼬꼬댁 — the hen from upstairs: a fresh perm, an apron, one wing on her hip, and never in a good mood.
## Loop: waddles up to him. Every LAY_EVERY s (each time a little later) she sits down where she is and bears down
## for SIT s → there lies an EGG (chick.gd: it hatches HATCH s later) → gets up, proud. Whoever stands in her reach is
## pecked: she rears up (a small fan, PECK_R) → bangs her beak on the floor → stays there and sees stars (REST). One who runs past
## is pecked at where he will be (Enemy.mark), and she waddles to where he has to come by (Enemy.way_in).
## Beat it: hit her while she sits — struck, she gets up without having laid. An egg on the floor takes one or two
## blows; broken in time nothing comes out. Her eggs hatch without her as well: do not leave them for later.
## The round ends all the same: at most BROOD of hers lie or run about at once, COURT on the whole court, LAID_MAX
## in her whole life.

const RING := 88.0               # she wants to be this near
const PECK_R := 80.0
const PECK_HALF := 36.0
const PECK_FROM := 74.0
const PECK_UP := 0.55
const PECK_LEAD := 0.07          # her head comes down this long before the fan fires
const REST := 0.95
const PECK_CD := 1.7             # x Tune.tempo
const SIT := 0.95
const UP := 0.4
const FIRST_EGG := 1.5
const LAY_EVERY := 5.2           # x Tune.tempo ...
const LAY_MORE := 0.7            # ... and this much more for every one she has laid
const BROOD := 3
const COURT := 8
const LAID_MAX := 7
const EGG_KIND := &"chick"

var rest_until: float = 0.0      # she does not peck before this
var _tele: Telegraph = null
var _dir: Vector2 = Vector2.RIGHT
var _lay_at: float = -1.0
var _laid: int = 0
var _no: int = 0                 # her eggs carry this number


func setup() -> void:
	radius = 27.0
	body_h = 78.0
	_no = seed_id


func think(dt: float) -> void:
	match state:
		&"idle":
			if _lay_at < 0.0:
				_lay_at = G.t + FIRST_EGG + float(seed_id % 13) * 0.12
			var at := mark(wind_of(PECK_UP)) - position
			if at.length() <= PECK_FROM + Cfg.PLAYER_RADIUS * 0.5 and G.t >= rest_until:
				_dir = at.normalized() if at.length() > 1.0 else Vector2(facing, 0.0)
				if want_token():
					_tele = warn_sector(position, PECK_R, _dir, PECK_HALF, PECK_UP, dmg, {"then": _pecked, "knock": 40.0})
					face_to(at.x)
					set_state(&"rear")
					return
			if G.t >= _lay_at:
				if _may_lay():
					face_player()
					Sfx.play(&"telegraph_tick", 0.25, 0.6)
					rest_until = G.t + SIT + UP
					set_state(&"sit")
					return
				_lay_at = G.t + 1.0
			_waddle(dt)
		&"rear":
			if _tele == null or _tele.cancelled:
				_tele = null
				release_token()
				set_state(&"idle")
			elif _tele.dur - _tele.t <= PECK_LEAD:
				rest_until = G.t + PECK_LEAD + REST + tempo(PECK_CD)      # (now: a blow may end the rest early)
				set_state(&"peck")
		&"peck":
			if _tele != null and _tele.cancelled:
				_tele = null
				release_token()
				set_state(&"idle")
			elif st >= PECK_LEAD + REST:
				pop_squash(0.94, 1.08)
				set_state(&"idle")
		&"sit":
			if st >= SIT:
				_lay()
				set_state(&"up")
		&"up":
			if st >= UP:
				set_state(&"idle")


func _waddle(dt: float) -> void:
	if dist_to_player() > RING + 70.0:
		walk_to(way_in(PECK_FROM * 0.6), dt)
		intent = &"close"
	elif surround(dt, RING, 0.85, smart()) > 0.0:
		intent = &"flank"
	elif feint_step(dt):
		intent = &"feint"
	else:
		intent = &"wait"


## Room for one more?
func _may_lay() -> bool:
	if _laid >= LAID_MAX:
		return false
	var hers := 0
	var all := 0
	for e: Enemy in world.enemies:
		if e.kind == EGG_KIND and not e.dead:
			all += 1
			if e.get(&"hen_no") == _no:
				hers += 1
	return hers < BROOD and all < COURT


func _lay() -> void:
	_laid += 1
	_lay_at = G.t + tempo(LAY_EVERY + LAY_MORE * float(_laid))
	var at := Mx.clamp_to_rect(position + Vector2(-16.0 * facing, 3.0), Cfg.ARENA, Cfg.ARENA_PAD)
	var e := world.spawn_enemy(EGG_KIND, at)
	if e != null and e.has_method(&"lie"):
		e.call(&"lie", _no)
	pop_squash(0.8, 1.25)
	G.fx.foe_dust(at, 3)
	Sfx.play(&"mark_pop", 0.45, 0.75)


func _pecked(_landed: bool) -> void:
	_tele = null
	release_token()
	Sfx.play(&"enemy_swing", 0.4, 1.35)
	G.fx.foe_dust(position + Vector2(44.0 * facing, 2.0), 3)


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = PECK_R
	c.dir = _dir
	c.half = deg_to_rad(PECK_HALF)
	c.dur = PECK_UP * windup_mul()
	return true


## Struck while she sits: nothing comes of it, she has to start again.
func on_flinch() -> void:
	_tele = null
	_lay_at = maxf(_lay_at, G.t + 1.3)


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		on_flinch()


# ======== LOOK ========
# A bowling pin with a perm. She is heavy, and she knows what she thinks of him. Her perm and her tail hang on her loosely (_loose): whatever
# she does, they are the last to hear of it.
#   idle     waddles: her whole weight goes over to the foot that stands, and lands there. Waiting she taps her foot, then heaves a sigh.
#            Turning round she looks you in the face for a moment
#   sit      lowers herself, shuffles on it until it is comfortable, and bears down three times, each harder, tail up, trembling
#   up       out with it: up like a cork, her tail goes, and there she stands: look what I did
#   rear     ducks, then rears up over him, further and further, up on her toes, and shakes
#   peck     all of her behind her beak; it sticks: two tugs, out it comes and she staggers back in rings, and shakes her head
#   struck   gives way from her feet up and catches herself · stunned she rolls round on her ankles, tail down

static var A_BODY := Brush.art(&"foes", &"hen")
static var A_FRONT := Brush.art(&"foes", &"hen_front")
static var A_SIT := Brush.art(&"foes", &"hen_sit")
static var A_BACK := Brush.art(&"foes", &"hen_back")
static var A_PECK := Brush.art(&"foes", &"hen_peck")
static var A_PERM := Brush.art(&"foes", &"hen_perm")
static var A_TAIL := Brush.art(&"foes", &"hen_tail")
const LIFT := Vector2(0.0, -4.0)
const STRIDE := 13.0
enum { STAND, SAT, BACK, DOWN }
# where the middle of her perm and the root of her tail are on each drawing (px of it), and how they are turned
const PERM_AT: Array[Vector2] = [Vector2(2.7, -72.0), Vector2(4.5, -59.4), Vector2(-12.6, -72.0), Vector2(34.2, -42.3)]
const PERM_TURN: Array[float] = [0.0, -0.07, -0.24, 0.7]
const TAIL_AT: Array[Vector2] = [Vector2(-10.8, -23.4), Vector2(-6.5, -19.0), Vector2(-13.0, -21.7), Vector2(-5.8, -20.3)]
const TAIL_TURN: Array[float] = [0.0, 0.1, -0.14, 0.35]
const PERM_LAG := 4.0            # px it is behind her head at the most

var _perm: Vector2 = Vector2.ZERO        # where her perm is (figure space) ...
var _perm_v: Vector2 = Vector2.ZERO      # ... and how fast
var _wag: Vector2 = Vector2.ZERO         # the turn of her tail, and how fast
var _drawn_t: float = -9.0


func draw_body() -> void:
	Kit.begin(self)
	var act := Vector2.ONE
	var rot := 0.0
	var lean := 0.0
	var base := LIFT
	if not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0:
		match state:
			&"sit":
				_draw_sit()
				return
			&"up":
				var s := Kit.spring(st, 3.2, 6.5)
				_legs()
				_whole(A_BACK, BACK, 0, LIFT, Kit.stretch(0.14 * s), 0.05 * s, 0.05 * s, 0.4 * sin(st * 36.0) * exp(-st * 4.0))
				_eye(1.0, -62.0, Kit.SHUT)
				return
			&"rear":
				_draw_rear()
				return
			&"peck":
				_draw_peck()
				return
			_:
				var g := Kit.gait(2.6, 1.0)          # (y: +1 her hind foot is up, -1 the front one)
				var run := mo.gait
				if run > 0.08 or absf(g.y) > 0.01:
					# all of her goes over to the foot that stands ... and comes down on the next one
					base += Vector2(2.4 * g.y, -g.x)
					rot = 0.075 * g.y
					act = Kit.stretch(0.03 * g.x - 0.035 * run)
				else:
					act = _wait()
				var s := G.t - _flinch_at
				if s < 0.8:
					# she catches herself: one swing back, and it is over
					rot += _blow() * 0.2 * exp(-s * 5.0) * cos(s * 10.0)
	elif not preview and dying_t < 0.0:
		var w := Kit.t * 3.7 + Kit.phase
		if stagger_t > 0.0:
			var s := G.t - _flinch_at
			rot = _blow() * 0.3 * exp(-s * 5.0) * cos(s * 10.0)
			base.x += _blow() * 5.0 * exp(-s * 9.0)
			act = Kit.stretch(-0.12 * exp(-s * 12.0))
		else:
			# round and round over her ankles
			rot = 0.17 * sin(w)
			base += Vector2(5.0 * sin(w), 2.5 + 1.5 * cos(w * 2.0))
			lean = 0.11 * cos(w)
	else:
		act = Kit.breathe(0.03)
	var angry := stun_t <= 0.0 and stagger_t <= 0.0 and dying_t < 0.0
	_legs(_tap() if angry and not preview else 0.0)
	if angry and not preview and absf(mo.face) < 0.62:
		_draw_front(base, act)
		return
	_whole(A_BODY, STAND, Kit.boil(2), base, act, lean, rot, 0.0 if angry else -0.35)
	_eye(15.5, -60.0, Kit.ANGRY if angry else Kit.AUTO)


## Waiting: arms akimbo she breathes, and once in a while all of it goes in, stays there, and comes out as a sigh.
func _wait() -> Vector2:
	var u := fposmod(Kit.t * 0.21 + Kit.phase, 1.0)
	if u < 0.62:
		return Kit.breathe(0.022, 2.6)
	var w := (u - 0.62) / 0.21
	return Kit.stretch(0.075 * smoothstep(0.0, 0.45, w) - 0.125 * smoothstep(0.75, 0.9, w) + 0.05 * smoothstep(1.0, 1.7, w))


## 0..1: how high her front foot is. Four taps, and she waits for the answer.
func _tap() -> float:
	if mo.gait > 0.1:
		return 0.0
	var u := fposmod(Kit.t * 0.21 + Kit.phase, 1.0) / 0.21
	return maxf(0.0, sin(u * TAU * 2.6)) if u < 1.54 else 0.0


## The way she was struck, in figure space: +1 she goes over forward.
func _blow() -> float:
	return 1.0 if hurt_dir.x * Kit.side >= 0.0 else -1.0


func _draw_sit() -> void:
	var u := clampf(st / SIT, 0.0, 1.0)
	if st < 0.09:
		# down: her knees go first
		_legs()
		_whole(A_BODY, STAND, 0, LIFT + Vector2(0.0, 7.0 * st / 0.09), Kit.stretch(-0.1 * st / 0.09), 0.0, 0.03, 0.0)
		_eye(15.5, -60.0, Kit.SHUT)
		return
	# that is where the egg will be: left a bit, right a bit
	var w := st - 0.09
	var nest := sin(w * 27.0) * exp(-w * 6.0)
	# three times, and the last one does not end
	var push_ := maxf(maxf(0.45 * _heave(u, 0.36, 0.5), 0.7 * _heave(u, 0.55, 0.7)), _heave(u, 0.75, 1.2))
	var shake := sin(st * 74.0) * push_
	var act := Kit.stretch(0.2 * Kit.spring(w, 5.0, 11.0) * (1.0 - smoothstep(0.2, 0.3, w)) - 0.15 * push_ + 0.03 * (1.0 - push_))
	_whole(A_SIT, SAT, 0, Vector2(5.0 * nest + 1.7 * shake, -1.0), act, -0.05 * push_, 0.05 * nest, 0.55 * push_ + 0.05 * shake)
	_eye(15.5, -44.5, Kit.OUCH if push_ > 0.1 else Kit.SHUT)


static func _heave(u: float, from: float, to: float) -> float:
	return smoothstep(from, from + 0.05, u) * (1.0 - smoothstep(to - 0.05, to, u))


func _draw_rear() -> void:
	var u := clampf(_tele.t / maxf(_tele.dur - PECK_LEAD, 0.05), 0.0, 1.0) if _tele != null else 1.0
	_legs()
	if u < 0.16:
		# down, forward: she takes her run at it
		var d := sin(u / 0.16 * PI * 0.5)
		_whole(A_BODY, STAND, 0, LIFT + Vector2(3.0 * d, 3.0 * d), Kit.stretch(-0.13 * d), 0.0, 0.13 * d, -0.2 * d)
		_eye(15.5, -60.0, Kit.ANGRY)
		return
	var w := (u - 0.16) / 0.84
	var late := smoothstep(0.45, 1.0, w)
	var shake := sin(st * 72.0) * 1.7 * late
	_whole(A_BACK, BACK, 0, LIFT + Vector2(shake, -3.0 * late), Kit.stretch(0.13 * (1.0 - Kit.spring(w * 0.46, 2.6, 7.0)) + 0.05 * late), 0.0,
		-0.1 * smoothstep(0.0, 0.25, w) - 0.15 * late, 0.5 * smoothstep(0.1, 0.8, w) + 0.04 * shake)
	_eye(1.0, -62.0, Kit.ANGRY)


func _draw_peck() -> void:
	var w := st - PECK_LEAD
	if w < 0.5 * REST:
		if w < 0.0:
			# three drawings on the way down; the fan goes off with the last
			_legs()
			var u := smoothstep(0.0, 0.05, st)       # (down with the blow, not after it)
			_whole(A_PECK, DOWN, 0, LIFT + Vector2(-3.0 + 6.0 * u, -1.0 * (1.0 - u)), Kit.stretch(0.12 * (1.0 - u)), 0.0, lerpf(-0.5, 0.1, u), 0.0, true)
			_eye(43.0, -31.0, Kit.ANGRY)
			return
		_legs()
		var hit := Kit.spring(w, 5.5, 8.5)
		# it sticks. A tug; another one, with all she has
		var tug := 0.5 * _heave(w, 0.2, 0.31) + _heave(w, 0.35, 0.6)
		_whole(A_PECK, DOWN, 0, LIFT + Vector2(3.0 - 6.5 * tug + sin(st * 70.0) * tug, 0.0), Vector2(1.0 + 0.16 * hit - 0.05 * tug, 1.0 - 0.18 * hit + 0.05 * tug), 0.0,
			0.08 + 0.05 * hit - 0.14 * tug, 0.45 * hit - 0.25 * tug)
		_eye(43.0, -31.0, Kit.OUCH)
		return
	# out: back on her heels, round it goes in her head, and she shakes it off
	var b := w - 0.5 * REST
	var ring := sin(b * 13.0) * (1.0 - smoothstep(0.24, 0.36, b))
	var off := _heave(b, 0.26, 0.42)
	_legs()
	_whole(A_BODY, STAND, 0, LIFT + Vector2(-5.0 * exp(-b * 9.0) + 3.0 * ring + 3.0 * off * sin(b * 58.0), -5.0 * exp(-b * 13.0)), Kit.stretch(0.16 * Kit.spring(b, 4.0, 9.0)), 0.0,
		-0.3 * exp(-b * 9.0) + 0.12 * ring + 0.03 * off * sin(b * 58.0), 0.0)
	_eye(15.5, -60.0, Kit.SHUT)


## Half way round: for these few frames she is not a narrow picture of her side but her front, in its full width.
func _draw_front(base: Vector2, act: Vector2) -> void:
	draw_set_transform(draw_at, 0.0, Vector2(draw_scale if mo.face >= 0.0 else -draw_scale, draw_scale))
	_drawn_t = -9.0                      # (her perm starts from here again)
	Kit.free = true
	Kit.prop(self, A_PERM, 0, 0, base + Vector2(0.0, PERM_AT[STAND].y - 1.0))
	Kit.pic(self, A_FRONT, 0, 0, base, act)
	Kit.free = false
	Kit.eyes_on(self, 0.0, -61.0, 17.0, 4.4, Kit.Eye.BALL, Kit.ANGRY)


## Her tail, her perm and her body, `how` = which drawing it is. `up` = how far she lifts her tail, `sharp` = exactly so,
## at once: nothing of the pose before is left.
func _whole(art: Brush.Art, how: int, hand: int, base: Vector2, act: Vector2, lean: float, rot: float, up: float, sharp: bool = false) -> void:
	var s := Kit.sq * act
	var tilt := lean + Kit.tilt
	var p := PERM_AT[how]
	var q := TAIL_AT[how]
	_loose(base + Vector2(p.x * s.x - tilt * p.y * s.y, p.y * s.y).rotated(rot), TAIL_TURN[how] + rot + up)
	Kit.free = true                      # (they have their own way of moving)
	Kit.prop(self, A_TAIL, 0, 0, base + Vector2(q.x * s.x - tilt * q.y * s.y, q.y * s.y).rotated(rot), Vector2.from_angle(_wag.x))
	Kit.prop(self, A_PERM, 0, 0, _perm, Vector2.from_angle(PERM_TURN[how] + rot + (_perm.x - base.x - (p.x * s.x - tilt * p.y * s.y)) * 0.012))
	Kit.free = sharp
	Kit.pic(self, art, 0, hand, base, act, lean, rot)
	Kit.free = false


## Her perm wants to be at `at`, her tail turned by `turn`: both get there late, and too far.
func _loose(at: Vector2, turn: float) -> void:
	var gap := Kit.t - _drawn_t
	_drawn_t = Kit.t
	if preview or gap > 0.25 or gap < 0.0:
		_perm = at
		_perm_v = Vector2.ZERO
		_wag = Vector2(turn, 0.0)
		return
	if gap == 0.0:
		return
	var dt := minf(gap, 0.034)
	_perm_v += ((at - _perm) * 780.0 - _perm_v * 21.0) * dt
	_perm += _perm_v * dt
	_perm = at + (_perm - at).limit_length(PERM_LAG)
	var v := _wag.y + ((turn - _wag.x) * 420.0 - _wag.y * 15.0) * dt
	_wag = Vector2(_wag.x + v * dt, v)


func _eye(x: float, y: float, mood: int) -> void:
	Kit.eyes_on(self, x, y, 0.0, 5.4, Kit.Eye.BALL, mood)


## `tap` 0..1: how high the front foot is.
func _legs(tap: float = 0.0) -> void:
	for i in 2:
		var at := Kit.foot(i, 2, 16.0, STRIDE, 5.0)
		if i == 1:
			at.y -= 4.0 * tap
		var top := Vector2(-6.0 + 12.0 * float(i), -15.0)
		Kit.leg(self, top, at, 7.0, -0.5 - Kit.knee(top, at, 15.0))


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_laid", &"_no", &"_dir"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_lay_at"]          # moments
const KEPT_P: Array[StringName] = []          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
