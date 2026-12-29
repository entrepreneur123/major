extends Enemy
## 출입금지 (tape) — the man of the neighbourhood watch: a cap, a moustache, a belly in a vest with bands that shine, and a roll of tape
## with which he shuts off whatever he finds.
##
## Loop: keeps some way off
##   WHISTLE 0.55 s: he blows his whistle and holds up his roll,
##   RUN     to a spot on the hero's way (LEAD seconds ahead of him), and from there
##   LAY     round him at a run, tape and cones behind him: a wall (Snag) that is an arc of R px, SWEEP radians long when it is done. It
##           hurts nobody. It stands STAND seconds; whoever leans on it for HOLD seconds, or strikes it twice, has it down in one piece.
##           He begins where the gap comes to lie in the court, OPEN px of it at least: a ring against the wall has its way out, too,
##   and then he stands in the gap he has left, with his baton:
##   SWING   a red fan of BATON px, 0.55 s; whoever comes close is struck, taped in or not. After it he is out of breath for 0.9 s.
## Whoever just stays in the ring is not safe in it: after COMES seconds in the gap he walks in with the baton.
## Only one such ring stands at a time, whoever has laid it.
##
## Tests: src/test/snag_check.gd (the ring is laid and can be broken), motion_check, resume_check.

const RING := 180.0
const START_R := 360.0
const WHISTLE := 0.55
const LEAD := 0.6
const R := 130.0
const SWEEP := 4.7
const LAY := 335.0               # px/s
const TO_MAX := 1.2              # s he runs at most before he begins, wherever he is by then
const STAND := 4.5
const HOLD := 0.55
const CONES := 0.63              # radians from one cone to the next: a piece shorter than this is no fence, it falls when he lets go of it
const OPEN := 90.0               # px of the gap that lie in the court, in one piece
const LAY_CD := 6.0              # x Tune.tempo
const BATON := 88.0
const HALF_DEG := 50.0
const WIND := 0.55
const SWING := 0.14
const REST := 0.9
const COMES := 1.2               # s he waits in the gap for one who does not come out
const SWING_CD := 0.8            # x Tune.tempo

var _lay_at: float = 0.0         # when he may lay the next one ...
var _hit_at: float = 0.0         # ... and swing again
var _aim: Vector2 = Vector2.RIGHT
var _c: Vector2 = Vector2.ZERO   # the middle of his ring
var _turn: float = 1.0           # which way round
var _wall: Snag = null
var _out: float = 0.0            # where the middle of the gap is (radians): what of it lies in the court


func setup() -> void:
	radius = 23.0
	body_h = 92.0
	poise = true
	_lay_at = G.t + spawn_delay + SPAWN_TIME + 0.4 + float(seed_id % 9) * 0.15


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			var d := dist_to_player()
			var at := mark(wind_of(WIND)) - position
			if at.length() < BATON - 6.0 and G.t >= _hit_at and want_token():
				_aim = at.normalized() if at.length() > 2.0 else Vector2(facing, 0.0)
				face_to(at.x)
				_warn()
				set_state(&"wind")
				return
			if G.t >= _lay_at and d < START_R and not _taped():
				face_player()
				set_state(&"whistle")
				pop_squash(0.9, 1.1)
				Sfx.play(&"ui_ready", 0.5, 1.6)
				return
			if _wall != null and is_instance_valid(_wall) and _wall.up() and world.player.position.distance_to(_c) < R + 30.0:
				# in the gap, where the hero has to come out
				var gap := _c + Mx.dir(_out) * (R + 12.0)
				if st > COMES and world.player.position.distance_to(_c) < R:
					intent = &"close"
					if d > BATON * 0.8:
						walk_to(world.player.position, dt, 0.8)
				else:
					intent = &"guard"
					walk_to(gap, dt, 0.9)              # (there he looks at the hero: Enemy.look_ahead)
			elif G.t >= _hit_at and (G.t < _lay_at or _taped()):
				intent = &"close"                      # (he is out of it, or was never in it: then the man heads him off on foot)
				walk_to(way_in(BATON * 0.6), dt)
			else:
				intent = &"flank" if surround(dt, RING, 0.9) > 0.0 else &"wait"
		&"whistle":
			face_player()
			if st >= WHISTLE:
				set_state(&"to")
		&"to":
			# to the place on the ring that lies on the hero's way; a hero who stands is taped in from where he himself stands
			var p := world.player
			_c = world.hero_at(LEAD)
			var a := _start(p.vel.angle() if p.vel.length() > 60.0 else (position - _c).angle())
			var goal := Mx.clamp_to_rect(_c + Mx.dir(a) * R, Cfg.ARENA, Cfg.ARENA_PAD)
			go((goal - position).limit_length(1.0) * LAY, dt)
			face_to(goal.x - position.x)
			if position.distance_to(goal) < 26.0 or st >= TO_MAX:
				_begin()
		&"lay":
			_lay(dt)
		&"swing":
			if st >= SWING:
				set_state(&"rest")
		&"rest":
			if st >= REST:
				release_token()
				set_state(&"idle")


## Is there a ring already?
func _taped() -> bool:
	for s in world.snags:
		if s.by == kind and s.up():
			return true
	for o in world.enemies:
		if o != self and o.kind == kind and o.state in [&"whistle", &"to", &"lay"] and not o.dead:
			return true
	return false


## The place on the ring nearest to `a` (radians) that he can stand on and from which, one way round or the other, the gap lies in the court.
func _start(a: float) -> float:
	for i in 64:                                   # (once round, now to this side of it, now to that)
		var q := a + 0.1 * float((i + 1) / 2) * (1.0 if i % 2 == 0 else -1.0)
		if _in_court(q) and maxf(_open(q), _open(q - SWEEP)) >= OPEN:
			return q
	return a


func _in_court(a: float) -> bool:
	return Cfg.ARENA.grow(0.5 - Cfg.ARENA_PAD).has_point(_c + Mx.dir(a) * R)


## How many px of the gap lie in the court, in one piece, if the tape goes from a0 over `sweep` radians; _out = the middle of that piece.
func _open(a0: float, sweep: float = SWEEP) -> float:
	var step := (TAU - sweep) / 16.0
	var run := 0
	var best := 0
	for i in 17:
		run = run + 1 if _in_court(a0 + sweep + step * float(i)) else 0
		if run > best:
			best = run
			_out = a0 + sweep + step * (float(i) - float(run - 1) * 0.5)
	return float(maxi(best - 1, 0)) * step * R


func _begin() -> void:
	var v := position - _c
	if v.length() < 60.0 or _taped():              # (the hero has come to him: there is nothing to go round)
		_lay_at = G.t + 1.0
		set_state(&"idle")
		return
	# round the side the hero is walking to first
	var a := v.angle()
	var way := world.player.vel.angle() if world.player.vel.length() > 60.0 else (world.player.position - position).angle() + 1.0
	_turn = 1.0 if angle_difference(a, way) >= 0.0 else -1.0
	if _open(a if _turn > 0.0 else a - SWEEP) < OPEN and _open(a - SWEEP if _turn > 0.0 else a) >= OPEN:
		_turn = -_turn                             # (that way the gap would lie beyond the edge of the court)
	if not world.fair_snag({"c": _c, "r": R, "a0": a - (0.0 if _turn > 0.0 else SWEEP), "sweep": SWEEP, "half": 6.0}):
		_lay_at = G.t + 0.6                         # (it would shut him in with what is coming down already)
		set_state(&"idle")
		return
	_wall = Snag.put(world, {"kind": Snag.WALL, "by": kind, "c": _c, "r": R, "a0": a, "sweep": 0.02, "half": 6.0, "hold": HOLD, "grow": _turn},
		STAND + SWEEP * R / LAY, PackedVector2Array([_c + Mx.dir(a) * R]))
	set_state(&"lay")
	Sfx.play(&"ui_flip", 0.6, 1.2)


func _lay(dt: float) -> void:
	if _wall == null or not is_instance_valid(_wall) or not _wall.up():        # (torn down behind him)
		_done()
		return
	var from := _wall.sweep
	var next := minf(from + LAY / R * dt, SWEEP)
	_wall.sweep = next
	if _turn < 0.0:
		_wall.a0 -= next - from
	var a := _wall.a0 + (next if _turn > 0.0 else 0.0)
	var at := _c + Mx.dir(a) * (R + 10.0)
	go((at - position) / maxf(dt, 0.001) * 0.35, dt)
	face_to(-sin(a) * _turn * 100.0)
	if int(next / CONES) > int(from / CONES):
		_wall.add_piece(_wall.tip())
		Sfx.play(&"ui_tap", 0.35, 0.8)
	_wall.redraw()
	if next >= SWEEP:
		_wall.add_piece(_wall.tip())
		_done()


func _done() -> void:
	if _wall != null and is_instance_valid(_wall):
		_leave()
	_lay_at = G.t + tempo(LAY_CD) * (0.7 if affix == &"swift" else 1.0)
	set_state(&"idle")


func plan(c: Telegraph) -> bool:
	var v := mark(wind_of(WIND)) - position
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = BATON
	c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	c.half = deg_to_rad(HALF_DEG)
	c.dur = WIND * windup_mul()
	return true


func _warn() -> void:
	warn_sector(position, BATON, _aim, HALF_DEG, WIND, dmg, {"then": _swung})


func _swung(_landed: bool) -> void:
	_hit_at = G.t + SWING + REST + tempo(SWING_CD)
	set_state(&"swing")
	G.fx.slash(position + Vector2(0.0, -40.0), _aim.angle(), BATON * 0.8, HALF_DEG * 2.0, {"thick": 13.0, "col": Pal.DANGER, "life": 0.12})
	Sfx.play(&"enemy_swing", 0.7, 0.9)


## Struck or stunned on the way: what is up stays up for its time, and nobody lays on. (Tape that is out is a fence, short as it may be:
## after it he waits as after a whole one.)
func on_break(was: StringName) -> void:
	match was:
		&"whistle", &"to":
			_lay_at = maxf(_lay_at, again_at(LAY_CD))
		&"lay":
			_let_go()
			_lay_at = again_at(LAY_CD, 1.0)
		&"wind":
			_hit_at = maxf(_hit_at, again_at(SWING_CD))


func on_death(_h: Hit) -> void:
	_let_go()


func _let_go() -> void:
	if _wall == null or not is_instance_valid(_wall) or _wall.grow == 0.0:
		return
	if _wall.sweep < CONES:
		_wall.go(Vector2.ZERO)
	else:
		_wall.add_piece(_wall.tip())
	_leave()


## It is as long as it will be, and stands STAND seconds from now.
func _leave() -> void:
	_wall.grow = 0.0
	_wall.until = G.t + STAND
	_wall.redraw()
	_open(_wall.a0, _wall.sweep)


# ======== LOOK ========
# A belly on two thin legs (the picture is the belly in its vest; legs and arms are lines). At a run the belly is there first and he comes
# after it; when he stops it goes on for a moment.
#   whistle  up on his toes, cheeks like balls, the roll held high
#   lay      bent back from his own belly, the roll in front of it, going round
#   wind     the baton goes up behind his cap, red, and he with it
#   swing    everything comes round, the belly last
#   rest     hands on his knees

static var A_BODY := Brush.art(&"foes", &"tape")
static var A_HEAD := Brush.art(&"foes", &"tape_head")
static var A_ROD := Brush.art(&"foes", &"tape_rod")
static var A_ROLL := Brush.art(&"foes", &"tape_roll")
static var A_CONE := Brush.art(&"foes", &"tape_cone")
static var A_BAND := Brush.art(&"foes", &"tape_band")
const LEG := 14.0

var _belly := Man.Lag.new(3.2, 0.24)
var _arm := Man.Lag.new(7.0, 0.55)


func draw_body() -> void:
	Kit.begin(self)
	var dt := Kit.mo._dt if Kit.mo != null else 0.0
	var live := not preview and dying_t < 0.0
	var act := state if live else &"idle"
	var run := act == &"lay" or act == &"to"
	Kit.walk(self, 2, LEG, 17.0, 27.0 if run else 24.0, 9.0 if run else 6.0, 6.0, 1.5)
	var g := Kit.gait(3.0, 0.05)
	var t := G.rt if preview else G.t
	var base := Vector2(0.0, -g.x)
	var lean := Kit.recoil(self, 0.3)
	var sq2 := Kit.breathe(0.02, 2.4)
	var arm := 0.5                 # where the front arm points (radians; 0 = ahead, minus = up)
	var hot := 0.0
	var face := 0
	var nod := 0.0
	match act:
		&"whistle":
			var u := clampf(st / WHISTLE, 0.0, 1.0)
			base.y -= 4.0 * sin(PI * minf(u * 1.4, 1.0))
			sq2 = Kit.stretch(0.07 * sin(PI * u))
			arm = -1.3 + 0.12 * sin(st * 50.0)
			face = 1
			nod = -0.12
		&"to", &"lay":
			arm = 0.15 + 0.1 * sin(t * 20.0)
			lean -= 0.12
		&"wind":
			var u := clampf(st / wind_of(WIND), 0.0, 1.0)
			arm = lerpf(0.3, -2.5, Mx.ease(Mx.E.OUT_CUBIC, minf(u * 1.8, 1.0))) + 0.05 * sin(st * 60.0) * smoothstep(0.6, 1.0, u)
			hot = smoothstep(0.15, 0.7, u)
			lean -= 0.16 * smoothstep(0.0, 0.7, u)
			base.x -= 5.0 * smoothstep(0.0, 0.7, u)
			sq2 = Kit.stretch(0.05 * u)
		&"swing":
			var u := clampf(st / SWING, 0.0, 1.0)
			arm = lerpf(-1.2, 1.0, Mx.ease(Mx.E.OUT_CUBIC, u))
			hot = 1.0 - u
			lean += 0.22
			base.x += 8.0
		&"rest":
			var u := clampf(st / REST, 0.0, 1.0)
			var bent := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.82, 1.0, u))
			lean += 0.2 * bent
			sq2 = Vector2(1.0 + 0.04 * bent, 1.0 - 0.07 * bent + 0.035 * sin(st * 11.0) * bent)
			arm = 1.35
			nod = 0.16 * bent + 0.05 * sin(st * 11.0)
			face = 1 if bent > 0.5 and sin(st * 11.0) > 0.0 else 0
	if live and stun_t > 0.0:
		lean += 0.1 * sin(t * 4.0)
		nod += 0.2 * cos(t * 4.0)
	var ahead := _belly.to((6.0 if run else 0.0) * (0.0 if Kit.mo == null else Kit.mo.gait), dt)
	Kit.pic(self, A_BODY, 1 if run else 0, Kit.boil(2, 3.0), base + Vector2(ahead * 0.5, 0.0), sq2, lean, g.y)
	var neck := Kit.on(-3.0, -47.0)
	var sh := Kit.on(4.0, -42.0)
	var hd := neck + Vector2(4.0 + 14.0 * lean, -14.0)
	# the arm behind: it holds the roll before the belly when he lays, else it rests on it
	var back_hand := sh + Vector2(30.0, 12.0) if run else (Kit.on(-3.0, -17.0) if act == &"rest" else Kit.on(20.0, -24.0))
	var a := _arm.to(arm, dt) if act != &"swing" else arm
	if act == &"swing":
		_arm.x = arm
		_arm.v = 0.0
	var dir := Vector2.from_angle(a)
	var hand := sh + dir * (27.0 if act != &"rest" else 24.0)
	Kit.pic(self, A_HEAD, face, 0, hd, Vector2.ONE, 0.0, nod + lean * 0.6)
	Kit.eyes_on(self, 5.4, -1.0, 7.6, 3.2, Kit.Eye.BALL, Kit.SHUT if act == &"rest" and face == 1 else Kit.AUTO)
	var roll := run or act == &"whistle"
	if run:
		Ink.bow(self, sh + Vector2(-10.0, 1.0), sh + Vector2(6.0, 14.0), back_hand, Kit.lw, Kit.line, -1.0, 5)
		Kit.prop(self, A_ROLL, 0, 0, back_hand, Vector2.from_angle(t * 14.0), 0.95)
	elif act != &"whistle":
		Ink.bow(self, sh + Vector2(-14.0, 2.0), sh + Vector2(-20.0, 16.0), back_hand, Kit.lw, Kit.line, -1.0, 5)
	Ink.bow(self, sh, sh + dir * 13.0 + Vector2(-5.0, 6.0), hand, Kit.lw, Kit.line, -1.0, 5)
	if roll and not run:
		Kit.prop(self, A_ROLL, 0, 0, hand + dir * 8.0, dir, 0.95)
	elif not run:
		Kit.prop(self, A_ROD, 0, 0, hand, Vector2.from_angle(a - 0.35 if act == &"idle" else a), 1.0, false, Kit.shade.lerp(Pal.DANGER, hot))


## A cone with the tape to the one before it; the last one, while he still lays, has the tape to his roll on it too. What would stand beyond
## the edge of the court is not there: the tape ends at the edge.
static func snag_draw(ci: CanvasItem, s: Snag, no: int) -> void:
	var down := s.gone()
	var at := s.get_child(no) as Node2D
	var off := s.give() * (0.5 if no == 0 else 1.0)
	var up := Vector2(0.0, -20.0 * (1.0 - down))
	var here := Cfg.ARENA.has_point(at.position)
	if no > 0:
		var before := (s.get_child(no - 1) as Node2D).position
		if here or Cfg.ARENA.has_point(before):
			_tape(ci, _within(at.position, before) - at.position + up + off, _within(before, at.position) - at.position + up + off, 1.0 - down)
	if not here:
		return
	if s.grow != 0.0 and no == s.get_child_count() - 1:
		_tape(ci, up, _within(at.position, s.tip()) - at.position + Vector2(0.0, -30.0), 1.0)
	var fall := (s.way.x if absf(s.way.x) > 0.3 else 1.0) * down * 1.5
	Brush.put(ci, A_CONE, 0, (no + s.seed_id) & 1, off * 0.4, Vector2.from_angle(fall), Kit.PIC * (1.0 - 0.5 * down * down), Kit.GREY_L, Brush.FOE)


## `q`, or where the way to it from `p` leaves the court.
static func _within(p: Vector2, q: Vector2) -> Vector2:
	var box := Cfg.ARENA
	if box.has_point(q):
		return q
	var v := q - p
	var u := 1.0
	if absf(v.x) > 0.01:
		u = minf(u, ((box.end.x if v.x > 0.0 else box.position.x) - p.x) / v.x)
	if absf(v.y) > 0.01:
		u = minf(u, ((box.end.y if v.y > 0.0 else box.position.y) - p.y) / v.y)
	return p + v * maxf(u, 0.0)


static func _tape(ci: CanvasItem, a: Vector2, b: Vector2, k: float) -> void:
	var half := (b - a) * 0.5
	if half.length() < 3.0 or k <= 0.1:
		return
	var n := half.normalized().orthogonal() * Kit.PIC * k
	Brush.stamp(ci, A_BAND, 0, 0, a + half, half, n if n.y > 0.0 else -n, Kit.GREY_L, Brush.FOE)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_aim", &"_turn", &"_out"]
const KEPT_T: Array[StringName] = [&"_lay_at", &"_hit_at"]            # (moments)
const KEPT_P: Array[StringName] = [&"_c"]            # (places)


func keep() -> Dictionary:
	var d := go_on(KEPT, KEPT_T, KEPT_P)
	d["snag"] = Snag.number(world, _wall)
	return d


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P)
	_wall = Snag.numbered(world, int(d.get("snag", -1)))
	if _wall != null and state == &"lay":
		_wall.grow = _turn                  # (he is not round yet)
