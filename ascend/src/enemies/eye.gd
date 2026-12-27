extends Enemy
## 뭘봐 (eye): one huge eyeball on two short legs, and nothing but a stare. Skill tested: read an ORDER.
## Loop: stalks closer in small steps, never takes its eye off the hero, blinks slowly → stops, its lid flies open: a fan
## of 340 px and 80 degrees before it, in four slices that all lie there from the start and go off one after the other
## from one side to the other (.22 s apart; the ones that come first are further along) → its look sweeps over them →
## it has looked too hard: it waters, blinks and rubs itself with its shoe for 1.2 s, taking a quarter more damage.
## How to beat it: be behind it, or walk TOWARDS the side that goes off first, into the slice that has just gone off.
## The side it begins on changes every time.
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
var _walk: float = 0.0                 # how far it has walked: its steps
var _moving: bool = false


func setup() -> void:
	poise = true
	radius = 27.0
	body_h = 92.0
	_turn = 1.0 if seed_id % 2 == 0 else -1.0
	_side = _turn
	_ready_at = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 9) * 0.12


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			_think_idle(dt)
		&"glare":
			if _gone < SLICES and telegraphs.is_empty():
				# the warnings were taken away (the hero died, the round is over): it stands down
				_stop()
		&"wet":
			if st >= WET_TIME:
				_ready_at = G.t + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	var d := dist_to_player()
	if G.t >= _ready_at and not world.player.dead and d <= REACH and _seen():
		_aim = to_player() / d if d > 1.0 else Vector2(facing, 0.0)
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
	_step(position.distance_to(from))


func _prowl(dt: float, d: float) -> void:
	if d < 1.0:
		return
	var v := to_player() / d
	var px := move_speed() * PROWL * dt
	var to := leashed(Mx.clamp_to_rect(position + Vector2(-v.y, v.x) * _side * px, Cfg.ARENA, Cfg.ARENA_PAD + 24.0))
	if to.distance_to(position) < px * 0.4:
		_side = -_side                # the wall, or the end of its leash
		return
	position = to
	separate(dt)


func _step(px: float) -> void:
	if px > 0.02:
		_walk += px
		_moving = true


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
	pop_squash(0.84, 1.2)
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


func on_flinch() -> void:
	_moving = false


# ======== LOOK ========
# The ball, what looks out of it, and the lid over it are three drawings: the pupil is wherever the hero is, the lid says
# the rest. idle: heavy, half down, a slow blink now and then · glare: flung open, the pupil a pin on the slice that comes next ·
# wet: it swims, blinks fast, and one leg comes up to rub it · stunned: the pupil goes round and round · struck: squeezed.

static var A_BALL := Brush.art(&"foes", &"eye_ball")
static var A_IRIS := Brush.art(&"foes", &"eye_iris")
static var A_LID := Brush.art(&"foes", &"eye_lid")
static var A_SHOE := Brush.art(&"foes", &"eye_shoe")
static var A_TEAR := Brush.art(&"foes", &"eye_tear")

static var A_STREAK := Brush.art(&"base", &"streak")

const MID := Vector2(0.0, -60.0)       # the middle of the ball, as drawn
const LEG_W := 3.7
enum Lid { HEAVY, OPEN, LOW, SHUT, SQUEEZED }


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var dizzy := live and stun_t > 0.0
	var acting := live and not dizzy and stagger_t <= 0.0
	var act := Kit.breathe(0.022, 2.2)
	var lean := 0.07                                   # it always leans in a little: 뭘 봐?
	var shake := 0.0
	var bob := 0.0
	var lid := Lid.HEAVY
	var iris := 0
	var gaze := Vector2(Kit.look.x * 12.0, Kit.look.y * 9.0) if not preview else Vector2(6.0, 3.0)
	var rub := 0.0
	var ph := _walk * 0.13
	var swing := sin(ph) if _moving and acting else 0.0
	if _moving and acting:
		bob = absf(cos(ph)) * 2.4
		lean += sin(ph) * 0.03
	# a slow blink: down, a moment shut, up again (half a second of it)
	var b := fposmod(Kit.t + Kit.phase * 3.0, 3.1 + float(seed_id % 11) * 0.13)
	if b < 0.46 and live:
		lid = Lid.SHUT if b > 0.14 and b < 0.28 else Lid.LOW
	if Kit.mood == Kit.OUCH:
		lid = Lid.SQUEEZED
	elif dizzy:
		lid = Lid.HEAVY
		gaze = Vector2(cos(Kit.t * 9.0) * 11.0, 4.0 + sin(Kit.t * 9.0) * 8.0)
		lean = sin(Kit.t * 5.0) * 0.12
	elif acting and state == &"glare":
		lid = Lid.OPEN
		iris = 1
		gaze = _glare_at()
		var w := clampf(st / (FIRST * windup_mul()), 0.0, 1.0)
		lean = lerpf(0.07, 0.2, smoothstep(0.0, 0.5, w))
		shake = sin(Kit.t * 70.0) * 1.3 * smoothstep(0.5, 1.0, w)
		act *= Kit.stretch(0.05 * smoothstep(0.0, 0.3, w))
	elif acting and state == &"wet":
		iris = 2
		rub = smoothstep(0.12, 0.3, st) * (1.0 - smoothstep(WET_TIME - 0.16, WET_TIME, st))
		var quick := int(st * 11.0) % 3
		lid = Lid.SHUT if rub > 0.5 else (Lid.LOW if quick == 0 else (Lid.SHUT if quick == 1 else Lid.HEAVY))
		gaze = Vector2(3.0, 6.0)
		lean = -0.05 + sin(st * 13.0) * 0.05
		act *= Kit.stretch(sin(st * 13.0) * 0.035)
	elif stagger_t > 0.0:
		lean = Kit.recoil(self, 0.3)
	# the legs, from under the ball down to the shoes
	var up := Vector2(shake, -bob)
	var hip := Vector2(-9.0, -30.0 * Kit.sq.y) + up
	_leg(hip, Vector2(-14.0 + swing * 6.0, -maxf(0.0, -cos(ph)) * 5.0 if swing != 0.0 else 0.0), swing != 0.0 and cos(ph) < 0.0)
	hip.x = 9.0 + up.x
	if rub <= 0.0:
		_leg(hip, Vector2(14.0 - swing * 6.0, -maxf(0.0, cos(ph)) * 5.0 if swing != 0.0 else 0.0), swing != 0.0 and cos(ph) > 0.0)
	Kit.pic(self, A_BALL, 0, Kit.boil(2), up, act, lean)
	if lid != Lid.SHUT and lid != Lid.SQUEEZED:
		Kit.prop(self, A_IRIS, iris, 0, Kit.on(MID.x + gaze.x, MID.y + gaze.y), Vector2.RIGHT)
	Kit.pic(self, A_LID, lid, 0, up, act, lean)
	if acting and state == &"wet":
		_tears()
	if rub > 0.0:
		# on one leg, the other shoe goes round in the eye
		var at := Kit.on(MID.x + 6.0 + cos(st * 15.0) * 6.0, MID.y + 5.0 + sin(st * 15.0) * 5.0)
		var foot := Vector2(14.0, 0.0).lerp(at, rub)
		var knee := (hip + foot) * 0.5 + Vector2(32.0, 6.0) * rub
		Kit.stroke(self, hip, knee, LEG_W)
		Kit.stroke(self, knee, foot + Vector2(-2.0, -9.0).lerp(Vector2(8.0, 2.0), rub), LEG_W)
		Kit.prop(self, A_SHOE, 1, 0, foot, Vector2.RIGHT.rotated(-1.9 * rub))


func _leg(hip: Vector2, foot: Vector2, lifted: bool) -> void:
	Kit.stroke(self, hip, foot + Vector2(-2.0, -9.0), LEG_W)
	Kit.prop(self, A_SHOE, 1 if lifted else 0, 0, foot, Vector2.RIGHT.rotated(-0.16 if lifted else 0.0))


## While it glares: on the slice that is next, there in a snap.
func _glare_at() -> Vector2:
	var to := _dir_of(mini(_gone, SLICES - 1))
	return Vector2(to.x * facing * 15.0, to.y * 12.0)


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
