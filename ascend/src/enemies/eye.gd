extends Enemy
## 뭘봐 (eye): one huge eyeball on two short legs, and nothing but a stare. Skill tested: read an ORDER.
## Loop: stalks closer in small steps, never takes its eye off the hero, blinks slowly → stops, its lid flies open: a fan
## of 340 px and 80 degrees before it, in four slices that all lie there from the start and go off one after the other
## from one side to the other (.22 s apart; the ones that come first are further along) → its look sweeps over them →
## it has looked too hard: it waters, blinks and rubs itself with its shoe for 1.2 s, taking a quarter more damage.
## How to beat it: be behind it, or walk TOWARDS the side that goes off first, into the slice that has just gone off.
## The side it begins on changes every time. For a hero who runs the middle of the fan is where he will be as the look gets there
## (Enemy.mark), and the look goes the way he goes: whoever runs on stays in it, whoever stops or turns back is out of it.
## The slices together are one attack on one "ranged" slot; plan() / plan_rest() show all four to the law.

const FAN_R := 340.0
const SLICES := 4
const SLICE_HALF := 10.0        # degrees; four of them side by side are the 80 of the fan
const FIRST := 0.95             # seconds until the first slice goes off ...
const GAP := 0.22               # ... and the next one after it
const REACH := 305.0            # it only starts with the hero this deep inside the fan
const HOLD_MIN := 170.0
const HOLD_MAX := 270.0
const WET_TIME := 1.2
const WET_VULN := 0.25
const COOLDOWN := 4.0           # x Tune.tempo
const PROWL := 0.7              # share of its walk while it goes round him, waiting
const KNOCK := 60.0

var _aim: Vector2 = Vector2.RIGHT      # the middle of the fan
var _turn: float = 1.0                 # which way the look sweeps: +1 clockwise on the screen
var _teles: Array[Telegraph] = []
var _gone: int = 0                     # slices that have gone off
var _ready_at: float = 0.0
var _side: float = 0.0


func setup() -> void:
	poise = true
	radius = 27.0
	body_h = 92.0
	_turn = 1.0 if seed_id % 2 == 0 else -1.0
	_side = _turn
	_ready_at = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 9) * 0.12


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_idle(dt)
		&"glare":
			if _gone < SLICES and telegraphs.is_empty():
				# the warnings were taken away (the hero died, the round is over): it stands down
				_stop()
		&"wet":
			if st >= WET_TIME:
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	var d := dist_to_player()
	var mid := wind_of(FIRST + GAP * 1.5)
	var at := mark(mid) - position
	if G.t >= _ready_at and not world.player.dead and at.length() <= REACH and _seen():
		_aim = at.normalized() if at.length() > 1.0 else Vector2(facing, 0.0)
		if ahead() and on_the_run():
			_turn = 1.0 if at.cross(world.hero_at(mid + 0.1) - world.hero_at(mid)) > 0.0 else -1.0      # (its look goes along with who runs past)
		if want_token(true):
			_open()
			return
	var from := position
	keep_range(dt, HOLD_MIN, HOLD_MAX)
	intent = &"close"
	if position.distance_squared_to(from) < 0.01:
		# near enough: it goes round him with its eye on him, one small step after the other
		intent = &"prowl"
		if not spread_lane(dt, 28.0, PROWL):
			_prowl(dt, d)


func _prowl(dt: float, d: float) -> void:
	if d < 1.0:
		return
	var v := to_player() / d
	var pace := move_speed() * PROWL
	var way := Vector2(-v.y, v.x) * _side
	go(way * pace, dt)
	var to := leashed(Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD + 24.0))
	if to.distance_to(position) > pace * dt * 0.5 and _own_v.dot(way) > 0.0:
		_side = -_side                # the wall, or the end of its leash
	position = to
	separate(dt)


## Its whole body stands where the player can see it: a look from under the HUD would come out of nowhere.
func _seen() -> bool:
	return position.y - body_h * draw_scale >= Cfg.FIELD.position.y and position.y <= Cfg.FIELD.end.y and absf(position.x) <= Cfg.FIELD.size.x * 0.5


func _dir_of(i: int) -> Vector2:
	return _aim.rotated(deg_to_rad((float(i) - float(SLICES - 1) * 0.5) * SLICE_HALF * 2.0) * _turn)


## Seconds of its warning that slice `i` already has behind it when the fan appears.
func _ahead(i: int) -> float:
	return float(SLICES - 1 - i) * GAP * windup_mul()


func _slice(c: Telegraph, i: int) -> void:
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = FAN_R
	c.dir = _dir_of(i)
	c.half = deg_to_rad(SLICE_HALF)
	c.dur = (FIRST + GAP * float(SLICES - 1)) * windup_mul()
	c.t = _ahead(i)


func plan(c: Telegraph) -> bool:
	_slice(c, 0)
	return true


func plan_rest(also: Array[Telegraph]) -> void:
	for i in range(1, SLICES):
		var c := Telegraph.new()
		c.owner = self
		_slice(c, i)
		also.append(c)


func _open() -> void:
	if absf(_aim.x) > 0.12:
		facing = 1 if _aim.x > 0.0 else -1
	_gone = 0
	for i in SLICES:
		var t := warn_sector(position, FAN_R, _dir_of(i), SLICE_HALF, FIRST + GAP * float(SLICES - 1), dmg,
			{"knock": KNOCK, "silent": i > 0, "then": _gone_off.bind(i)})
		t.t = _ahead(i)
	pop_squash(1.12, 0.86)
	set_state(&"glare")


## Slice `i` has gone off (whether it caught him or not): the look jumps on to the next one.
func _gone_off(_landed: bool, i: int) -> void:
	if dead or state != &"glare":
		return
	_gone = i + 1
	Sfx.play(&"enemy_swing", 0.45, 1.25 + 0.1 * float(i))
	_fx_look(i)
	if _gone < SLICES:
		pop_squash(1.07, 0.94)
		return
	release_token()
	_turn = -_turn
	add_vuln(&"wet", WET_VULN, WET_TIME)
	_ready_at = G.t + WET_TIME + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)      # (now: a blow may end the wet moment early)
	pop_squash(1.16, 0.84)
	set_state(&"wet")


func _stop() -> void:
	release_token()
	_ready_at = maxf(_ready_at, G.t + 1.2)
	set_state(&"idle")


## A stun that goes through ends the stare.
func stun(sec: float) -> void:
	var was := state
	super.stun(sec)
	if state != was and was == &"glare":
		_ready_at = maxf(_ready_at, G.t + 1.5)


# ======== LOOK ========
# A ball that is far too heavy for its two legs, and it knows only one thing: to look. So the look moves first, the ball goes after it,
# and the lid and the torn cord come last. Ball, pupil, lid and cord are four drawings.
#   walks    every step it falls over the foot that stands, sinks into it, and the lid drops a moment later; it never looks at its feet
#   turns    a ball does not get narrow: it blinks, and when the lid is up again it looks the other way
#   waits    its weight on one foot, then on the other; now and then the chin goes up and out: 뭘 봐?
#   glare    the lid is squeezed shut and all of it sinks back ... and is flung open; it bends towards the side that goes off first and
#            bulges more and more; then the pupil jumps from slice to slice and drags the ball along
#   wet      squeezed; it shifts on to one leg, rubs itself with the other shoe, has to hop for its balance, shakes the water off
#   stunned  the ball rolls round on its legs, the pupil the other way round · struck: squeezed, the cord flies

static var A_BALL := Brush.art(&"foes", &"eye_ball")
static var A_IRIS := Brush.art(&"foes", &"eye_iris")
static var A_LID := Brush.art(&"foes", &"eye_lid")
static var A_CORD := Brush.art(&"foes", &"eye_cord")
static var A_SHOE := Brush.art(&"foes", &"eye_shoe")
static var A_TEAR := Brush.art(&"foes", &"eye_tear")

static var A_STREAK := Brush.art(&"base", &"streak")

const MID := Vector2(0.0, -60.0)       # the middle of the ball, as drawn
const TOP := -92.0                     # ... and where its lid hangs
const CORD := Vector2(-29.0, -46.0)
const LEG_W := 3.7
const HOPS := [0.52, 0.78]             # seconds into its rubbing: it loses its balance
const FEET := 28.0                     # from one shoe to the other
const STRIDE := 27.0                   # a step to the side; one towards us or away is shorter, or a shoe would be up at its belly
const STRIDE_Y := 16.0
const LIFT := 6.0
# How far the lid is down: 0 flung open · 1 as it always is · 2 nearly shut · 3 shut. Between two drawings the nearer one is drawn out.
const LID_AT := [0.0, 0.5, 1.0, 2.0, 3.0]
const LID_ART := [1, 5, 0, 2, 3]
const LID_EDGE := [9.0, 20.0, 32.0, 47.0, 60.0]      # px from the top of the ball to its edge
const SQUEEZED := 4

# What comes late: a place and a speed for each, on a spring (_hang).
enum { LID, CORD_A, BEND, SINK, GAZE_X, GAZE_Y, GIVE, SPRINGS }
var _late := PackedFloat32Array()
var _late_at: float = -9.0
var _late_dt: float = -1.0             # the world's time since the last drawing; < 0 = nothing to come from


func draw_body() -> void:
	Kit.begin(self)
	_late_dt = G.t - _late_at if not preview else -1.0
	if _late_dt > 0.25 or _late.is_empty():
		_late.resize(SPRINGS * 2)
		_late_dt = -1.0
	_late_at = G.t
	var live := dying_t < 0.0 and not preview
	var dizzy := live and stun_t > 0.0
	var acting := live and not dizzy and stagger_t <= 0.0
	# how round it stands to us: 1 from the side, 0 in the middle of a turn
	var wide := clampf((absf(mo.face) - Gait.TURN_THIN) / (1.0 - Gait.TURN_THIN), 0.0, 1.0) if not preview else 1.0
	var stride := lerpf(STRIDE, STRIDE_Y, absf(mo.dir.y))
	var fa := Kit.foot(0, 2, FEET, stride, LIFT)
	var fb := Kit.foot(1, 2, FEET, stride, LIFT)
	if dying_t >= 0.0:
		# (thrown off the floor: they hang from it, and kick)
		var k := sin(G.t * 24.0) * 5.0
		fa = Vector2(-FEET * 0.5 + k, 0.0)
		fb = Vector2(FEET * 0.5 - k, 0.0)
	var step := Kit.gait(2.0, 0.13)
	var walk := mo.gait if live else 0.0
	var act := Kit.breathe(0.018, 2.0)
	# what the pose asks for; most of it gets there on a spring
	var lid := 1.0
	var iris := 0
	var pin := 1.0
	var gaze := Vector2(Kit.look.x * 12.0, Kit.look.y * 9.0) if not preview else Vector2(6.0, 3.0)
	var snap := 420.0                      # how fast the pupil is there
	var bend := 0.07                       # it always leans in a little: 뭘 봐?
	var roll := step.y
	var sink := -step.x
	var give := 0.0
	var to_side := 0.0
	var shake := 0.0
	var rub := 0.0
	var hop := 0.0
	var tap := 0.0
	# a slow blink: down, a moment shut, up again
	var b := fposmod(Kit.t + Kit.phase * 3.0, 3.1 + float(seed_id % 11) * 0.13)
	var shut := smoothstep(0.0, 0.12, b) * (1.0 - smoothstep(0.17, 0.42, b)) if live else 0.0
	if Kit.mood == Kit.OUCH:
		give = -0.05
		bend = Kit.recoil(self, 0.2)
	elif dizzy:
		# the ball goes round on its legs like a plate on a stick
		var a := Kit.t * 6.2 + Kit.phase
		lid = 1.5 + 0.5 * sin(Kit.t * 3.1)
		gaze = Vector2(cos(-a * 1.6) * 11.0, 4.0 + sin(-a * 1.6) * 8.0)
		snap = 2000.0
		to_side = cos(a) * 5.0
		sink = 3.5 + sin(a) * 2.5
		roll = cos(a) * 0.13
		bend = 0.0
	elif acting and state == &"glare":
		var w := st / (FIRST * windup_mul())
		iris = 1
		if w < 0.17:
			# it pulls itself together
			lid = 3.0
			give = -0.17
			bend = -0.13
			to_side = -2.0
		else:
			var tense := smoothstep(0.2, 1.0, w)
			var to := _dir_of(mini(_gone, SLICES - 1))
			gaze = Vector2(to.x * Kit.side * 15.0, to.y * 12.0)
			snap = 1500.0
			lid = 0.0
			pin = 1.0 - 0.14 * tense
			give = 0.05 + 0.05 * tense
			bend = (0.05 + 0.15 * tense) * clampf(to.x * Kit.side * 1.7, -1.0, 1.0)
			# towards the slice that is next, and along with the look from there
			roll = 0.3 * ((to.x - _aim.x) * Kit.side + to.y - _aim.y)
			to_side = roll * 14.0
			shake = sin(Kit.t * 70.0) * 1.3 * smoothstep(0.55, 1.0, w)
	elif acting and state == &"wet":
		iris = 2
		gaze = Vector2(3.0, 6.0)
		lid = 3.0
		rub = smoothstep(0.24, 0.42, st) * (1.0 - smoothstep(WET_TIME - 0.3, WET_TIME - 0.14, st))
		# over on to the leg that has to carry it, before the other one leaves the floor
		var over := smoothstep(0.1, 0.26, st) * (1.0 - smoothstep(WET_TIME - 0.24, WET_TIME - 0.08, st))
		to_side = -9.0 * over
		roll = -0.13 * over
		# three good rubs, and two hops because it nearly falls over
		var u := st * 2.6
		roll += (0.09 * sin(u * TAU)) * rub
		for at_t: float in HOPS:
			var j := clampf((st - at_t) / 0.15, 0.0, 1.0)
			hop = maxf(hop, 4.0 * j * (1.0 - j) * 6.0)
			give -= 0.1 * _bump(st, at_t + 0.13, at_t + 0.26)
		if st > WET_TIME - 0.17:
			var left := maxf(WET_TIME - st, 0.0) / 0.17
			roll += 0.2 * sin(left * TAU) * minf(left * 1.5, 1.0)     # the water flies off
			lid = 2.0
	elif acting or live and posted:
		# it stands on one foot for a while, then on the other
		var stand := (1.0 - walk) * smoothstep(0.0, 0.4, st)
		var on := clampf(sin(Kit.t * 1.25 + Kit.phase * 2.0) * 2.6, -1.0, 1.0) * stand
		to_side = on * 4.0
		roll += on * 0.045
		var h := fposmod(Kit.t + Kit.phase * 7.0, 4.4 + float(seed_id % 7) * 0.45)
		if h < 1.2:
			# the chin: up, and out
			bend += 0.16 * _bump(h, 0.3, 1.2) - 0.12 * _bump(h, 0.0, 0.42)
			lid += 0.75 * _bump(h, 0.05, 0.6) - 0.3 * _bump(h, 0.45, 1.2)
			give += 0.06 * _bump(h, 0.2, 1.0)
		elif stand > 0.8 and on < 0.0 and fposmod(h, 2.2) > 1.75:
			tap = _bump(fposmod(h, 0.225), 0.0, 0.19)              # (the front shoe: well?)
	# ---- the springs
	var fell := _late[SINK * 2 + 1]
	var dip := _hang(SINK, sink * 1.6, 330.0, 15.0)
	fell = _late[SINK * 2 + 1] - fell
	_late[LID * 2 + 1] -= fell * 0.035                    # the ball stops, the lid does not
	_late[CORD_A * 2 + 1] += fell * 0.05
	lid = _hang(LID, lid, 700.0, 27.0) if lid > 0.5 else _hang(LID, lid, 1100.0, 24.0)
	bend = _hang(BEND, bend, 260.0, 19.0)
	give = _hang(GIVE, give, 620.0, 26.0)
	var gx := _hang(GAZE_X, gaze.x * Kit.side, snap, sqrt(snap) * 1.25) * Kit.side
	var gy := _hang(GAZE_Y, gaze.y, snap, sqrt(snap) * 1.25)
	var cord := _hang(CORD_A, clampf(mo.vel.x * Kit.side * 0.006, -0.5, 0.5) - roll * 2.2 + 0.22 * _bump(fposmod(Kit.t + Kit.phase * 5.0, 3.7), 0.0, 0.3) if live else 0.0, 150.0, 8.0)
	lid = lerpf(lid, 3.0, maxf(shut if state != &"glare" else 0.0, 1.0 - smoothstep(0.25, 0.9, wide)))
	act *= Kit.stretch(give)
	# ---- the legs, from under the ball down to the shoes
	var at := Vector2(to_side + shake, dip - hop)
	var hip := Vector2(-9.0, -31.0 * Kit.sq.y * act.y).rotated(roll) + at
	fa.y -= hop
	_leg(hip, fa, 0, 0.0)
	hip = Vector2(9.0, -31.0 * Kit.sq.y * act.y).rotated(roll) + at
	if rub <= 0.0:
		_leg(hip, fb, 1, tap)
	# ---- the ball: round, however it stands to us
	draw_set_transform(draw_at, 0.0, Vector2(Kit.side * (0.88 + 0.12 * wide) * draw_scale, draw_scale))
	Kit.pic(self, A_BALL, 0, Kit.boil(2), at, act, bend * wide, roll)
	var ax := Kit._pax.normalized()
	Kit.free = true
	if wide > 0.15:
		Kit.prop(self, A_CORD, 0, 0, Kit.on(CORD.x * wide, CORD.y), ax.rotated(cord), 0.4 + 0.6 * wide)
	var squeezed := Kit.mood == Kit.OUCH or acting and state == &"wet" and st < 0.2
	if lid < 2.8 and not squeezed:
		# (dark, as the eyes of all of them are)
		Brush.put(self, A_IRIS, iris, 0, Kit.on(MID.x + gx, MID.y + gy), ax, Kit.PIC * pin, Kit.line if Kit.solid else Kit.shade,
			Brush.FLAT if Kit.solid else Brush.PLAIN)
	_lid(lid, squeezed)
	if acting and state == &"wet":
		_tears()
	if rub > 0.0:
		# the other shoe goes to and fro in the eye
		var eye := Kit.on(MID.x + 7.0 + sin(st * 2.6 * TAU) * 8.0, MID.y + 5.0 + cos(st * 5.2 * TAU) * 3.0)
		var foot := fb.lerp(eye, rub) + Vector2(12.0, -4.0) * _bump(rub, 0.0, 1.0)
		var knee := (hip + foot) * 0.5 + Vector2(30.0, 8.0) * rub
		Kit.stroke(self, hip, knee, LEG_W)
		Kit.stroke(self, knee, foot + Vector2(-2.0, -9.0).lerp(Vector2(8.0, 2.0), rub), LEG_W)
		Kit.prop(self, A_SHOE, 1, 0, foot, Vector2.RIGHT.rotated(-1.9 * rub))
	Kit.free = false


## Up and down again between a and b (0 outside).
static func _bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / (b - a), 0.0, 1.0) * PI)


## Part `i` of what comes late: pulled to `to` by a spring (`k` stiff, `c` damped), it goes past it and settles. The world's clock.
func _hang(i: int, to: float, k: float, c: float) -> float:
	var a := i * 2
	if _late_dt < 0.0:
		_late[a] = to
		_late[a + 1] = 0.0
		return to
	var x := _late[a]
	var v := _late[a + 1]
	var n := 1 if _late_dt <= 0.018 else ceili(_late_dt / 0.018)
	var h := _late_dt / float(n)
	for q in n:
		v += ((to - x) * k - v * c) * h
		x += v * h
	_late[a] = x
	_late[a + 1] = v
	return x


## Foot `i` in its shoe: the heel comes up first and lands first. `tap` 0..1: its toe is up.
func _leg(hip: Vector2, foot: Vector2, i: int, tap: float) -> void:
	var turn := -0.32 * tap
	var up := 0.0
	if not preview and i < mo.air.size():
		up = mo.air[i]
		var u := mo._step[i]
		if u >= 0.0:
			turn += (0.5 * _bump(u, 0.0, 0.55) - 0.34 * _bump(u, 0.45, 1.0)) * clampf(mo.dir.x * Kit.side * 1.6, -1.0, 1.0) * mo.gait
	var ankle := foot + Vector2(-2.0, -9.0).rotated(turn)
	Kit.leg(self, hip, ankle, 0.0, 1.0 + Kit.knee(hip, ankle, 24.0))
	Kit.free = true
	Kit.prop(self, A_SHOE, 1 if up > 0.2 else 0, 0, foot, Vector2.RIGHT.rotated(turn))
	Kit.free = false


## The lid lies on the ball exactly as that was drawn last, `down` as in LID_AT.
func _lid(down: float, squeezed: bool) -> void:
	var f := SQUEEZED
	var k := 1.0
	if not squeezed:
		var d := clampf(down, -0.4, 3.15)
		var n := 0
		while n < 4 and d > (LID_AT[n] + LID_AT[n + 1]) * 0.5:
			n += 1
		var m := clampi(int(d) + 1 if d >= 1.0 else int(maxf(d, 0.0) * 2.0), 0, 3)
		var edge := lerpf(LID_EDGE[m], LID_EDGE[m + 1], (d - LID_AT[m]) / (LID_AT[m + 1] - LID_AT[m]))
		f = LID_ART[n]
		k = maxf(edge, 5.0) / float(LID_EDGE[n])
	Brush.stamp(self, A_LID, f, 0, Kit.on(0.0, TOP * (1.0 - k)), Kit._pax * Kit.PIC, Kit._pay * (Kit.PIC * k), Kit.line if Kit.solid else Kit.shade,
		Brush.FLAT if Kit.solid else Brush.FOE)


## Two that run down over it and one that flies.
func _tears() -> void:
	for i in 3:
		var u := fposmod(st * 1.9 + float(i) * 0.37, 1.0)
		var x := -12.0 + float(i) * 13.0
		var at := Kit.on(x + u * (float(i) - 0.6) * 7.0, -46.0 + u * u * 38.0)
		Kit.prop(self, A_TEAR, 0, 0, at, Vector2.RIGHT, smoothstep(0.0, 0.25, u))


## The look goes over a slice: a dry red stroke across it, the way it sweeps.
func _fx_look(i: int) -> void:
	var a := _dir_of(i).angle()
	var h := deg_to_rad(SLICE_HALF) * _turn
	G.fx.play_arc(A_STREAK, position, FAN_R * 0.72, a - h * 0.95, a + h * 0.95, 54.0, 0.11, {"col": Pal.DANGER, "mode": Brush.FLAT})


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_aim", &"_turn", &"_gone", &"_side"]
const KEPT_T: Array[StringName] = [&"_ready_at"]          # moments
const KEPT_P: Array[StringName] = []          # places
const KEPT_W: Array[StringName] = [&"_teles"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)


## Slices of its look that have not gone off yet are looked again.
func mid_attack() -> bool:
	return super.mid_attack() or state == &"glare"
