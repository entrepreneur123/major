extends Enemy
## 미끄덩 (mop) — a stout lady in flowered trousers who cleans the alley. She has nothing against the hero as long as he does not walk on it.
##
## Loop: keeps some way off, the mop over her shoulder
##   MOP     she runs a straight stroke with the mop on the floor, across the way the hero is going (LEAD seconds ahead of him). What she
##           has mopped stays wet for WET seconds: nobody is hurt by it, but on it he starts, turns and stops late (Snag.WET),
##   WRING   0.7 s: she wrings the mop out,
##   and when he comes close to her, up to twice between two strokes (she goes to where he has to come by for it):
##   SHOVE   0.6 s: a red strip, then the wet end of the mop into his belly: it hurts little and pushes him KNOCK px. After it she stands
##           there with the mop at the end of her arms for 0.8 s.
##
## Tests: src/test/snag_check.gd (the wet floor), motion_check, resume_check.

const RING := 200.0
const START_R := 400.0
const LEAD := 0.75
const PAST := 110.0              # px she goes on past the hero's way
const LEN_MIN := 150.0
const LEN_MAX := 360.0
const PACE := 235.0
const HALF := 30.0               # the stroke is twice as wide
const WET := 6.5
const WETS := 4                  # so many strokes are wet at a time, whoever has mopped them: then she waits
const WRING := 0.7
const MOP_CD := 3.0              # x Tune.tempo
const SHOVE_R := 104.0           # nearer than this he is in her way
const SHOVE_L := 134.0
const SHOVE_W := 46.0
const WIND := 0.6
const KNOCK := 105.0
const OUT := 0.14
const STUCK := 0.8
const SHOVE_CD := 1.0            # x Tune.tempo
const LINGER := 3.0
const BY := 1.0                  # so long ago he was in her way: he will be again, she does not run off

var _mop_at: float = 0.0
var _shove_at: float = 0.0
var _aim: Vector2 = Vector2.RIGHT
var _from: Vector2 = Vector2.ZERO
var _len: float = 0.0
var _shoves: int = 0             # since she mopped last
var _by_at: float = -9.0         # when he was in her way last
var _wet: Snag = null


func setup() -> void:
	radius = 21.0
	body_h = 80.0
	poise = true
	_mop_at = G.t + spawn_delay + SPAWN_TIME + 0.3 + float(seed_id % 9) * 0.15


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			var d := dist_to_player()
			var at := mark(wind_of(WIND)) - position
			if d < SHOVE_R:
				_by_at = G.t
			# (she has shoved him once: from when she could do it again she waits LINGER seconds for him to come back. After two she mops all the same, under his feet)
			if G.t >= (maxf(_mop_at, _shove_at + LINGER) if _shoves == 1 else _mop_at) and d < START_R and (_shoves > 1 or G.t > _by_at + BY) and _dry():
				_begin()
				return
			if at.length() < SHOVE_R and G.t >= _shove_at and want_token():
				_aim = at.normalized() if at.length() > 2.0 else Vector2(facing, 0.0)
				face_to(at.x)
				_warn()
				set_state(&"wind")
				return
			if G.t >= _shove_at and (G.t < _mop_at or _shoves == 1 or G.t < _by_at + BY or not _dry()):
				intent = &"close"                      # (while the bucket fills she goes where he has to come by)
				walk_to(way_in(SHOVE_R * 0.6), dt)
			else:
				intent = &"flank" if surround(dt, RING, 0.9) > 0.0 else &"wait"
		&"mop":
			_mop(dt)
		&"wring":
			face_player()
			if st >= WRING:
				set_state(&"idle")
		&"shove":
			if st >= OUT:
				set_state(&"stuck")
		&"stuck":
			if st >= STUCK:
				release_token()
				set_state(&"idle")


func _dry() -> bool:
	var n := 0
	for s in world.snags:
		n += 1 if s.kind == Snag.WET and s.up() else 0
	return n < WETS


## Across his way: from where she stands to the place where he will be, and on.
func _begin() -> void:
	var to := world.hero_at(LEAD) - position
	var d := to.length()
	_shoves = 0
	_from = position
	_aim = to / d if d > 4.0 else Vector2(facing, 0.0)
	_len = clampf(d + PAST, LEN_MIN, LEN_MAX)
	_wet = Snag.put(world, {"kind": Snag.WET, "by": kind, "a": _from, "b": _from + _aim, "half": HALF, "hold": 1.0}, WET + _len / PACE, PackedVector2Array([_from]))
	face_to(_aim.x * 100.0)
	set_state(&"mop")
	Sfx.play(&"dash", 0.35, 0.7)


func _mop(dt: float) -> void:
	go(_aim * PACE, dt)
	var far := (position - _from).dot(_aim)
	var end := far >= _len or st > LEN_MAX / PACE + 0.4 or not Cfg.ARENA.grow(-Cfg.ARENA_PAD - 4.0).has_point(position + _aim * 6.0)
	if is_instance_valid(_wet) and _wet.up():
		_wet.b = _from + _aim * maxf(far, 1.0)
		_wet.redraw()
	if end:
		_stop()
		set_state(&"wring")
		Sfx.play(&"orb_pickup", 0.3, 0.6)


func _stop() -> void:
	_wet = null
	_mop_at = G.t + WRING + tempo(MOP_CD) * (0.7 if affix == &"swift" else 1.0)


func plan(c: Telegraph) -> bool:
	var v := mark(wind_of(WIND)) - position
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	c.length = SHOVE_L
	c.width = SHOVE_W
	c.dur = WIND * windup_mul()
	return true


func _warn() -> void:
	warn_strip(position, _aim, SHOVE_L, SHOVE_W, WIND, dmg, {"knock": KNOCK, "then": _shoved})


func _shoved(landed: bool) -> void:
	_shove_at = G.t + OUT + STUCK + tempo(SHOVE_CD)
	_shoves += 1
	set_state(&"shove")
	G.fx.sparks(position + _aim * SHOVE_L * 0.8 + Vector2(0.0, -20.0), _aim, 6 if landed else 4, Pal.ENEMY, 260.0, 0.7, 0.2, 4.0)
	Sfx.play(&"swing_heavy", 0.6, 1.1)


func on_flinch() -> void:
	_wet = null


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle" and _wet != null:
		_stop()


# ======== LOOK ========
# Head, blouse and trousers are one picture in three attitudes; the boots under it, the arms and the mop are the game's. She trots: the
# trousers sway from one side to the other and the mop nods over her shoulder.
#   mop     bent over it at a run, the strands to the left, to the right
#   wring   the mop upright before her, both hands turn it
#   wind    she pulls it back past her hip, the wet end red, and rises to her full height (it is not much)
#   shove   everything goes forward on one foot, the mop as long as her arms will let it
#   stuck   and there she stands

static var A_BODY := Brush.art(&"foes", &"mop")
static var A_MOP := Brush.art(&"foes", &"mop_mop")
static var A_GLOVE := Brush.art(&"foes", &"mop_glove")
static var A_SHINE := Brush.art(&"foes", &"mop_shine")
const LEG := 11.0
const PIECE := 62.0              # px of wet floor from one light on it to the next
const STEP := 17.0               # ... and from one point of its edge to the next
const EDGE := 0.2
static var WIPE: Color = Pal.TRACK.lerp(Pal.COURT_MID, 0.14)

var _hand := [Man.Lag.new(6.0, 0.6), Man.Lag.new(6.0, 0.6), Man.Lag.new(5.0, 0.5)]        # where the upper hand is (x, y) and how the mop points


func draw_body() -> void:
	Kit.begin(self)
	var t := G.rt if preview else G.t
	var dt := Kit.mo._dt if Kit.mo != null else 0.0
	var live := not preview and dying_t < 0.0
	var act := state if live else &"idle"
	var mopping := act == &"mop"
	Kit.walk(self, 2, LEG, 20.0, 34.0 if mopping else 24.0, 7.0, 7.0, 1.0)
	var g := Kit.gait(3.0, 0.075)
	var base := Vector2(0.0, -g.x)
	var lean := Kit.recoil(self, 0.3)
	var rot := g.y
	var pose := 0
	var sq2 := Kit.breathe(0.022, 2.3)
	var hx := 11.0                 # the upper hand ...
	var hy := -40.0
	var a := -2.15                 # ... and the way the mop points from it: over her shoulder
	var hang := 1
	var hot := 0.0
	match act:
		&"mop":
			pose = 1
			hx = 24.0
			hy = -33.0
			a = 0.66 + 0.2 * sin(t * 17.0)
			hang = 0
			rot += 0.03 * sin(t * 17.0)
		&"wring":
			hx = 25.0
			hy = -58.0 + 2.0 * sin(st * 26.0)
			a = 1.52
			sq2 = Kit.stretch(0.04 * sin(st * 13.0))
			lean += 0.05 * sin(st * 26.0)
		&"wind":
			var u := clampf(st / wind_of(WIND), 0.0, 1.0)
			pose = 2
			var pull := Mx.ease(Mx.E.OUT_CUBIC, minf(u * 1.6, 1.0))
			hx = lerpf(11.0, -20.0, pull)
			hy = -34.0
			a = clampf(asin(clampf(_aim.y, -0.7, 0.7)), -0.6, 0.6)
			hot = smoothstep(0.2, 0.75, u)
			lean -= 0.13 * pull
			base.x -= 4.0 * pull
			hx += 1.2 * sin(st * 70.0) * smoothstep(0.6, 1.0, u)
		&"shove", &"stuck":
			pose = 1
			var u := st if act == &"shove" else OUT + st
			var out := 1.0 - 0.25 * smoothstep(0.3, OUT + STUCK, u)
			hx = 34.0 * out
			hy = -34.0
			a = clampf(asin(clampf(_aim.y, -0.7, 0.7)), -0.6, 0.6) + 0.3 * smoothstep(0.2, 0.5, u)
			base.x += 12.0 * out
			lean += 0.1 * out
			sq2 = Kit.stretch(0.03 * sin(u * 12.0) * smoothstep(0.2, 0.4, u))
			hot = 1.0 - smoothstep(0.03, 0.12, u)
	if live and stun_t > 0.0:
		rot += 0.1 * sin(t * 4.2)
		lean += 0.12 * cos(t * 4.2)
	if act == &"shove":              # (a strike is there at once)
		_hand[0].x = hx
		_hand[0].v = 0.0
	var hand := base + Vector2(_hand[0].to(hx, dt), _hand[1].to(hy, dt)) + Vector2(0.0, 1.6 * sin(t * 3.0))
	var dir := Vector2.from_angle(_hand[2].to(a, dt))
	var low := hand + dir * (17.0 if act != &"wind" else 20.0)
	var behind := act == &"idle"
	if behind:
		Kit.prop(self, A_MOP, hang, 0, hand + dir * 4.0, dir, 1.0)
	Kit.pic(self, A_BODY, pose, 0, base, sq2, lean, rot)
	if pose == 1:
		Kit.eyes_on(self, 25.0, -56.0, 7.0, 3.0, Kit.Eye.BALL)
	elif pose == 2:
		Kit.eyes_on(self, 4.6, -66.0, 7.4, 3.2, Kit.Eye.BALL)
	else:
		Kit.eyes_on(self, 9.0, -63.0, 7.4, 3.2, Kit.Eye.BALL)
	var sh := Kit.on(16.0, -42.0) if pose == 1 else Kit.on(7.0, -45.0)
	if not behind:
		Kit.prop(self, A_MOP, hang, 0, hand, dir, 1.0, false, Kit.shade.lerp(Pal.DANGER, hot))
		_arm(sh, low)
		Kit.prop(self, A_GLOVE, 0, 0, low, dir, 0.9)
	_arm(sh + Vector2(-5.0, 2.0), hand)
	Kit.prop(self, A_GLOVE, 0, 0, hand, dir, 0.9)


func _arm(sh: Vector2, hand: Vector2) -> void:
	var v := hand - sh
	Ink.bow(self, sh, sh + v * 0.5 + Vector2(-v.y, v.x).normalized() * 6.0 * signf(v.x + 0.1), hand, Kit.lw, Kit.line, -1.0, 5)


## Wet floor: what a mop leaves, no ruled strip: its edge runs in and out as the hand went, light standing on it.
## (The edge swings EDGE of the width to either side of the true one, which is what Snag.covers measures. One drawing, laid anew
## while she is still at it: a bend belongs to its place on the floor, so nothing crawls while the strip gets longer.)
static func snag_draw(ci: CanvasItem, s: Snag, _no: int) -> void:
	var k := 1.0 - s.gone()
	var hw := s.half * (0.4 + 0.6 * k)
	var to := s.b - s.a
	var l := to.length()
	if k <= 0.1 or l < 2.0:
		return
	var d := to / l
	var o := d.orthogonal()
	var hand := s.seed_id % 3
	var ph := float(s.seed_id % 97)
	var run := PackedVector2Array()
	var n := maxi(int(l / STEP), 1)
	for side: float in [1.0, -1.0]:
		for i in n + 1:
			var x := (float(i) if side > 0.0 else float(n - i)) * l / float(n)
			run.append(d * x + o * side * hw * (1.0 + EDGE * _bend(x * 0.045 + ph + side * 2.0)))
		var end := to if side > 0.0 else Vector2.ZERO
		for i in range(1, 6):
			var u := PI * float(i) / 6.0
			run.append(end + (o * side * cos(u) + d * side * sin(u)) * hw * (1.0 + EDGE * _bend(ph + side * 3.0 + u * 1.7)))
	run.append(run[0])
	Ink.poly(ci, run, to * 0.5, Pal.TRACK)
	Brush.line(ci, Telegraph.A_GUST, hand, 0, d * -hw * 0.5, to + d * hw * 0.7, hw * 1.8, WIPE, Brush.FLAT)
	Brush.lay(ci, Telegraph.A_RIM, hand, 0, run, 6.0, Pal.COURT_MID, Brush.FLAT)
	if k < 0.7:
		return
	for i in maxi(int(l / PIECE), 1):
		var j := i * 7 + s.seed_id
		Brush.put(ci, A_SHINE, 0, j % 3, d * (PIECE * (float(i) + 0.5)) + o * (float((j * 5) % 21) - 10.0), Vector2.RIGHT, Kit.PIC * 1.15, Pal.LIGHT, Brush.FLAT)


static func _bend(x: float) -> float:
	return sin(x) * 0.6 + sin(x * 2.3 + 1.0) * 0.4


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_aim", &"_len", &"_shoves"]
const KEPT_T: Array[StringName] = [&"_mop_at", &"_shove_at", &"_by_at"]            # (moments)
const KEPT_P: Array[StringName] = [&"_from"]            # (places)


func keep() -> Dictionary:
	var d := go_on(KEPT, KEPT_T, KEPT_P)
	d["snag"] = Snag.number(world, _wet)
	return d


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P)
	_wet = Snag.numbered(world, int(d.get("snag", -1)))
