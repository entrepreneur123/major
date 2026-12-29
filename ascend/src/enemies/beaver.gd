extends Enemy
## 뚝딱비버 (beaver) — it cannot see an open way without building something across it.
##
## Loop: keeps some way off, a log on its shoulder
##   HEAVE   0.6 s: the log goes up over its head,
##   THROW   LOGS logs, one every GAP seconds, in a high arc. They hurt nobody. They come down side by side, the first one in the middle,
##           AHEAD px in front of where the hero will be, right across his way: a dam (Snag, a wall) of up to 210 px. It stands STAND
##           seconds; whoever leans on it for HOLD seconds, or strikes it three times, has it down. A hero who stands still gets it at his
##           back (seen from the beaver),
##   PROUD   0.9 s: it looks at what it has done, hands on its hips. The moment to hit it.
## Whoever comes close: it turns its back, up goes the tail, and a red strip of SLAP px fills in 0.6 s; then 0.8 s in which it sits there.
## No more than DAMS dams stand at a time, whoever has built them.
##
## Tests: src/test/snag_check.gd (the dam comes down, stands, falls), motion_check, resume_check.

const RING := 200.0
const START_R := 420.0
const HEAVE := 0.6
const LOGS := 5
const GAP := 0.09
const FLY := 0.5
const APEX := 60.0
const OVER := 74.0               # px over the floor it lets go of them
const AHEAD := 62.0
const PIECE := 42.0              # px of the dam that are one stack
const OVERHANG := PIECE * 0.42   # px it goes on past the middle of its last one
const ORDER: PackedInt32Array = [2, 1, 3, 0, 4]
const STAND := 6.0
const HOLD := 0.8
const DAMS := 2
const PROUD := 0.9
const TOSS_CD := 5.0             # x Tune.tempo
const SLAP := 88.0
const SLAP_W := 58.0
const WIND := 0.6
const DOWN := 0.12
const REST := 0.8
const SLAP_CD := 1.0             # x Tune.tempo

var _toss_at: float = 0.0        # when it may throw the next ones ...
var _slap_at: float = 0.0        # ... and slap again
var _aim: Vector2 = Vector2.LEFT     # where the tail comes down
var _thrown: int = 0
var _mid: Vector2 = Vector2.ZERO # the middle of the dam that is being thrown ...
var _side: float = 0.0           # ... and which way it lies (radians)
var _first: bool = false         # none of its logs is on its way yet


func setup() -> void:
	radius = 24.0
	body_h = 84.0
	poise = true
	_toss_at = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 9) * 0.2


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			var at := mark(wind_of(WIND)) - position
			if at.length() < SLAP - 4.0 and G.t >= _slap_at and want_token():
				_aim = at.normalized() if at.length() > 2.0 else Vector2(-facing, 0.0)
				face_to(-_aim.x * 100.0)
				_warn()
				set_state(&"wind")
				Sfx.play(&"enemy_leap", 0.35, 0.7)
				return
			var can := G.t >= _toss_at and _dams() < DAMS
			if can and dist_to_player() < START_R:
				face_player()
				set_state(&"heave")
				Sfx.play(&"enemy_leap", 0.4, 0.9)
				return
			if can or G.t < _slap_at:
				intent = &"flank" if surround(dt, RING, 0.9) > 0.0 else &"wait"
			else:
				intent = &"close"
				walk_to(way_in(SLAP * 0.6), dt)
		&"heave":
			face_player()
			if st >= HEAVE:
				_place()
		&"throw":
			while _thrown < LOGS and st >= float(_thrown) * GAP:
				_throw(_thrown)
				_thrown += 1
			if _thrown >= LOGS and st >= float(LOGS) * GAP + 0.1:
				_toss_at = G.t + PROUD + tempo(TOSS_CD) * (0.7 if affix == &"swift" else 1.0)
				set_state(&"proud")
		&"proud":
			if st >= PROUD:
				set_state(&"idle")
		&"down":
			if st >= DOWN:
				set_state(&"rest")
		&"rest":
			if st >= REST:
				release_token()
				set_state(&"idle")


## (Logs that have flown are a dam, short as it may be: after them it waits as after a whole one, or whoever strikes it has more of them to walk round.)
func on_break(was: StringName) -> void:
	match was:
		&"heave":
			_toss_at = maxf(_toss_at, again_at(TOSS_CD))
		&"throw":
			_toss_at = again_at(TOSS_CD, 1.0)
		&"wind":
			_slap_at = maxf(_slap_at, again_at(SLAP_CD))


func _dams() -> int:
	var n := 0
	for s in world.snags:
		n += 1 if s.by == kind and s.up() else 0
	for e in world.enemies:
		n += 1 if e != self and e.kind == kind and e.state in [&"heave", &"throw"] and not e.dead else 0
	return n


# --- the dam ----------------------------------------------------------------------------------------------

## Where it comes to stand: across the way he walks now.
func _place() -> void:
	var at := world.hero_at(FLY)
	var way := world.hero_at(FLY + 0.3) - at if on_the_run() else to_player()
	way = way.normalized() if way.length() > 2.0 else Vector2.DOWN
	var mid := at + way * AHEAD
	_mid = mid
	_side = way.orthogonal().angle()
	_first = true
	var side := way.orthogonal() * PIECE
	var spots := PackedVector2Array()
	for i in LOGS:
		spots.append(mid + side * float(i - LOGS / 2))
	if not world.fair_snag(_line(spots, 0, LOGS - 1)):
		_toss_at = G.t + 0.7                       # (it would shut him in with what is coming down already: it waits)
		set_state(&"idle")
		return
	_thrown = 0
	face_to(mid.x - position.x)
	set_state(&"throw")


static func _line(spots: PackedVector2Array, lo: int, hi: int) -> Dictionary:
	var u := (spots[1] - spots[0]).normalized() * OVERHANG
	return {"a": spots[lo] - u, "b": spots[hi] + u, "half": 11.0}


func _throw(i: int) -> void:
	var at := _mid + Mx.dir(_side) * PIECE * float(ORDER[i] - LOGS / 2)
	pop_squash(0.94, 1.07)
	Sfx.play(&"keg_kick", 0.45, 1.1 + 0.05 * float(i))
	if not Cfg.ARENA.has_point(at):
		return
	world.shoot({"team": 1, "pos": position + Vector2(10.0 * float(facing), 0.0) * draw_scale, "radius": 9.0, "amount": 0.0,
		"lob": {"to": at, "dur": FLY, "h": APEX}, "draw_fn": _log_look, "on_end": _landed.bind(_side, _first)})
	_first = false


## A log is down: the first one is a wall as wide as itself, every other lies down at the end of the wall that is there. No wall (it
## has been knocked over already, or something red has come down meanwhile and it would have shut him in): it rolls away.
## (Static: the logs that are in the air come down when the beaver is dead, too.)
static func _landed(at: Vector2, _hit_any: bool, side: float, first: bool) -> void:
	var w := G.world
	var u := Mx.dir(side)
	G.fx.foe_dust(at, 3, 90.0)
	Sfx.play(&"hit_heavy", 0.3, 1.3)
	if first:
		if w.fair_snag({"a": at - u * PIECE * float(LOGS / 2), "b": at + u * PIECE * float(LOGS / 2), "half": 11.0}):
			Snag.put(w, {"a": at - u * OVERHANG, "b": at + u * OVERHANG, "half": 11.0, "kind": Snag.WALL, "by": &"beaver", "hold": HOLD}, STAND, PackedVector2Array([at]))
		return
	for s in w.snags:
		if s.by != &"beaver" or not s.up() or absf((s.b - s.a).normalized().dot(u)) < 0.99:
			continue
		if (s.a - at).length() < PIECE:
			s.a = at - (s.b - s.a).normalized() * OVERHANG
		elif (s.b - at).length() < PIECE:
			s.b = at + (s.b - s.a).normalized() * OVERHANG
		else:
			continue
		s.add_piece(at)
		return


# --- the tail ---------------------------------------------------------------------------------------------

func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	var v := mark(wind_of(WIND)) - position
	c.dir = v.normalized() if v.length() > 2.0 else Vector2(-facing, 0.0)
	c.length = SLAP - SLAP_W * 0.5
	c.width = SLAP_W
	c.dur = WIND * windup_mul()
	return true


func _warn() -> void:
	warn_strip(position, _aim, SLAP - SLAP_W * 0.5, SLAP_W, WIND, dmg, {"knock": 60.0, "then": _slapped})


func _slapped(_landed: bool) -> void:
	_slap_at = G.t + DOWN + REST + tempo(SLAP_CD)
	set_state(&"down")
	pop_squash(1.16, 0.84)
	Sfx.play(&"hit_heavy", 0.6, 0.75)
	G.fx.foe_dust(position + _aim * (SLAP - 18.0), 5, 150.0, _aim)
	G.fx.shake(0.12)


# ======== LOOK ========
# A pear of fur on two feet with a belt and two teeth; arms and legs are lines, the tail is a drawing of its own that hangs behind it.
#   idle     a log on its shoulder, the tail drags and wags after the hips
#   heave    down on its knees with the log, up over its head with both hands, and it bends back under it
#   throw    one after the other: the belly goes with every one
#   proud    hands on its hips, chin up, the tail beats the floor: pat, pat
#   wind     its back to him: the tail goes up, and up, red
#   down     flat on the floor, twice as long as it was, and the whole beaver hops
#   rest     it sits on its tail and wheezes

static var A_BODY := Brush.art(&"foes", &"beaver")
static var A_TAIL := Brush.art(&"foes", &"beaver_tail")
static var A_LOG := Brush.art(&"foes", &"beaver_log")
static var A_STACK := Brush.art(&"foes", &"beaver_stack")
const LEG := 11.0

var _drag := Man.Lag.new(3.0, 0.22)      # the tail, late behind the hips
var _hx := Man.Lag.new(7.5, 0.6)         # the front hand
var _hy := Man.Lag.new(7.5, 0.6)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var act := state if live else &"idle"
	var dt := 0.0 if Kit.mo == null else Kit.mo._dt
	var t := G.rt if preview else G.t
	var sits := act == &"rest"
	var base := Vector2.ZERO
	var rot := 0.0
	if not sits:
		Kit.walk(self, 2, LEG, 21.0, 17.0, 5.0, 6.0, 1.5)
		var g := Kit.gait(2.6, 0.06)
		base.y = -g.x
		rot = g.y
	var pose := 0
	var lean := Kit.recoil(self, 0.3)
	var sq2 := Kit.breathe(0.022, 2.5)
	var hand := Vector2(15.0, -30.0)         # the front hand, and the one behind (figure space)
	var back := Vector2(-15.0, -31.0)
	var log_at := Vector2(-15.0, -47.0)      # over its shoulder, behind the head
	var log_dir := Vector2(0.62, -0.78)
	var has_log := act == &"idle" and (preview or G.t >= _toss_at - 1.2)
	var snap := false
	var tail := 0.35                         # radians it hangs down behind (- = up), its size, and which drawing
	var tail_k := 1.0
	var flat := 0
	var tail_dir := Vector2.ZERO
	var heat := 0.0
	match act:
		&"heave":
			var u := clampf(st / HEAVE, 0.0, 1.0)
			var down := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.3, 0.6, u))
			var up := smoothstep(0.3, 0.62, u)
			sq2 = Kit.crouch(down, 0.16) if up < 0.5 else Kit.stretch(0.06 * up)
			lean -= 0.16 * up
			has_log = true
			log_at = Vector2(4.0, -34.0).lerp(Vector2(-6.0, -84.0), up) + Vector2(0.0, 6.0 * down) + Vector2(sin(st * 63.0), 0.0) * 1.2 * up
			log_dir = Vector2.RIGHT.rotated(lerpf(-0.2, 0.06, up))
			hand = log_at + Vector2(12.0, 6.0)
			back = log_at + Vector2(-9.0, 6.0)
			snap = true
			tail = 0.35 - 0.3 * up
		&"throw":
			var f := fposmod(st, GAP) / GAP
			pose = 1
			lean += 0.1 - 0.16 * f
			has_log = _thrown < LOGS and f > 0.45
			log_at = Vector2(-2.0, -80.0)
			log_dir = Vector2.RIGHT
			hand = Vector2(26.0, -60.0).lerp(Vector2(8.0, -76.0), f)
			back = Vector2(20.0, -66.0).lerp(Vector2(-10.0, -76.0), f)
			snap = true
			base.x += 4.0 * (1.0 - f)
		&"proud":
			hand = Vector2(17.0, -17.0)
			back = Vector2(-12.0, -19.0)
			lean -= 0.07
			sq2 = Kit.stretch(0.03 + 0.02 * sin(st * 6.0))
			tail = 0.3 - 0.55 * absf(sin(st * 8.0))
		&"wind":
			var u := clampf(st / wind_of(WIND), 0.0, 1.0)
			heat = smoothstep(0.15, 0.7, u)
			flat = 1 if u > 0.2 else 0
			tail = lerpf(0.35, -1.5, Mx.ease(Mx.E.OUT_CUBIC, minf(u * 1.6, 1.0))) + 0.05 * sin(st * 58.0) * smoothstep(0.5, 1.0, u)
			tail_k = 1.0 + 0.35 * u
			lean += 0.2 * smoothstep(0.0, 0.6, u)
			hand = Vector2(24.0, -14.0)
			back = Vector2(15.0, -13.0)
			sq2 = Kit.stretch(0.05 * u)
		&"down":
			var u := clampf(st / DOWN, 0.0, 1.0)
			heat = 1.0 - 0.6 * u
			flat = 1
			tail_dir = Vector2(_aim.x * float(facing), _aim.y)
			tail_k = 1.85
			base.y -= 9.0 * sin(u * PI)
			lean -= 0.08
			hand = Vector2(22.0, -40.0)
			back = Vector2(-16.0, -42.0)
		&"rest":
			var pant := sin(st * 11.0)
			pose = 2
			flat = 1
			tail = 0.12
			sq2 = Vector2(1.0 + 0.02 * pant, 1.0 - 0.045 * pant)
			hand = Vector2(19.0, -8.0)
			back = Vector2(-15.0, -8.0)
	if live and stun_t > 0.0:
		rot += 0.09 * sin(t * 4.2)
		has_log = false
	var vx := 0.0 if Kit.mo == null else Kit.mo.vel.x * Kit.side
	tail += _drag.to(clampf(vx * 0.0024, -0.3, 0.3) - rot * 2.0, dt)
	var sh_y := -28.0 if sits else -39.0
	# behind the body: the tail, the far arm, the log on the shoulder
	var hip := base + Vector2(-15.0, -9.0 if not sits else -4.0)
	var dir := -tail_dir if tail_dir != Vector2.ZERO else Vector2.from_angle(-tail)
	Kit.prop(self, A_TAIL, flat, 0, hip, dir, tail_k, false, Kit.shade.lerp(Pal.DANGER, heat))
	if has_log and act == &"idle":
		Kit.prop(self, A_LOG, 0, 0, base + log_at, log_dir, 0.98)
	if act == &"wind" or act == &"proud" or act == &"rest":
		Ink.bow(self, base + Vector2(-8.0, sh_y), base + Vector2(-20.0, sh_y * 0.72), base + back, Kit.lw, Kit.line, -1.0, 5)
	Kit.pic(self, A_BODY, pose, 0, base, sq2, lean, rot)
	var top := Kit.on(0.0, sh_y)
	if has_log and act != &"idle":
		Kit.prop(self, A_LOG, 0, 0, base + log_at, log_dir, 0.98)
	if act != &"wind" and act != &"proud" and act != &"rest":
		var b := base + back
		Ink.bow(self, top + Vector2(-6.0, 1.0), (top + b) * 0.5 + Vector2(-8.0, 3.0), b, Kit.lw, Kit.line, -1.0, 5)
	var h := base + hand
	if not snap and live:
		h = Vector2(_hx.to(h.x, dt), _hy.to(h.y, dt))
	else:
		_hx.x = h.x
		_hy.x = h.y
	Ink.bow(self, top + Vector2(7.0, 1.0), (top + h) * 0.5 + Vector2(7.0, 5.0), h, Kit.lw, Kit.line, -1.0, 5)
	var eye := Vector2(12.0, -51.0) if pose != 2 else Vector2(13.0, -36.0)
	if pose == 1:
		eye.x += 3.0
	Kit.eyes_on(self, eye.x, eye.y, 7.4, 3.2, Kit.Eye.BALL, Kit.SHUT if act == &"proud" or sits and sin(st * 11.0) > 0.0 else Kit.AUTO)


## A log in the air turns over and over; where it will come down lies its shadow. (Static: it outlives him who threw.)
static func _log_look(p: Projectile) -> void:
	var u := clampf(p.age / p.lob_dur, 0.0, 1.0)
	Ink.disc(p, p.lob_to - p.position, 5.0 + 9.0 * u, Pal.TRACK)
	Brush.put(p, A_LOG, 0, 0, Vector2(0.0, -p.height - OVER * (1.0 - u)), Vector2.from_angle(p.age * 13.0 * signf(p.lob_to.x - p.lob_from.x + 0.01)), Kit.PIC, Kit.GREY_L, Brush.FOE)


## One stack of the dam. It drops the last bit and shakes, and it rolls over when it goes.
static func snag_draw(ci: CanvasItem, s: Snag, no: int) -> void:
	var down := s.gone()
	var off := s.give()
	var turn := (s.way.x if absf(s.way.x) > 0.3 else (1.0 if no % 2 == 0 else -1.0)) * down * 1.1
	Brush.put(ci, A_STACK, 0, (no + s.seed_id) % 3, off + s.way * 16.0 * down + Vector2(0.0, 7.0 * down), Vector2.from_angle(turn), Kit.PIC * (1.0 - 0.45 * down * down), Kit.GREY_L, Brush.FOE)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_aim", &"_thrown", &"_side", &"_first"]
const KEPT_T: Array[StringName] = [&"_toss_at", &"_slap_at"]            # (moments)
const KEPT_P: Array[StringName] = [&"_mid"]            # (places)


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P)
