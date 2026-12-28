extends Enemy
## 땅굴김씨 (mole) — round 16, "he comes up where you stand still". A mole past fifty with a lamp helmet and two shovels for hands.
##
## Loop: on top he waddles to his place round the hero and stays there for a good while (TOP_MIN and more), always in reach
##   DIVE   0.32 s: head first into the floor, his seat and two soles kicking. The red circle (r 58) is on the hero from the
##          first moment and goes with him, or, more and more often from heat 4 on, it goes before him on his way
##          (Enemy.ahead, Telegraph.lead: as far as he gets in LOCK seconds),
##   UNDER  1.1 s: only a mound of earth is seen, running for the circle. He cannot be hit,
##          LOCK seconds before he comes up the circle stays where it is,
##   BURST  both shovels up. Who stands in the circle is thrown out of it,
##   STUCK  1.2 s: up to the hips in his own hole, blinking at the light, + 20 % damage. The moment to hit him,
##   then he climbs out and walks on top again.
## A dive takes a "charge" slot of the director (one mound at a time, two late). Whatever ends it early (a stun, the hero's
## death) brings him up at once where he is: tick() sees to it that he is never left under the floor.

const RING := 128.0              # his place round the hero while he walks on top
const REACH := 360.0             # he dives from this near
const DIVE := 0.32
const UNDER := 1.1
const LOCK := 0.5                # the circle stands still for the last of it: 125 px at the hero's base walk, the circle is 58
const HIT_R := 58.0
const KNOCK := 70.0
const MOUND_SPEED := 470.0
const EARLY := 0.12              # the mound is under the circle this long before he comes out
const BURST := 0.18
const STUCK := 1.2
const STUCK_VULN := 0.2
const CLIMB := 0.3
const TOP_MIN := 2.4             # x Tune.tempo: the least time on top between two dives ...
const TOP_MORE := 1.2            # ... and up to this much more

var _next_at: float = 0.0        # earliest next dive
var _gone: bool = false          # under the floor: cannot be hit, only the mound is drawn
var _tele: Telegraph = null
var _burst_at: float = -9.0
var _stuck_until: float = -9.0   # on the clock, not in the state: a flinch must not free him from his hole
var _due: bool = false           # he still has to climb out of it
var _crumb: float = 0.0


func setup() -> void:
	radius = 21.0
	body_h = 70.0
	poise = true
	_next_at = G.t + spawn_delay + SPAWN_TIME + 0.9 + float(seed_id % 11) * 0.13


func tick(dt: float) -> void:
	super.tick(dt)
	if _gone and state != &"under" and not dead:
		_come_up()               # something else took over (a stun, a stare): he is back on top, and can be hit
	if _in_hole():
		push = Vector2.ZERO      # he sits fast
	if dt > 0.0:
		_loose(dt)


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_top(dt)
		&"dive":
			if _called_off():
				return
			if st >= DIVE:
				_gone = true
				targetable = false
				z = 0.0
				vz = 0.0
				push = Vector2.ZERO
				_crumb = 0.0
				set_state(&"under")
				_fx_floor(3)
		&"under":
			if not _called_off():
				_run_under(dt)
		&"burst":
			if st >= BURST:
				set_state(&"stuck")
				pop_squash(1.12, 0.86)       # down on his elbows
		&"stuck":
			if G.t >= _stuck_until:
				_climb()
		&"climb":
			var u := clampf(st / CLIMB, 0.0, 1.0)
			z = sin(u * PI) * 20.0
			if u >= 1.0:
				z = 0.0
				vz = 0.0
				pop_squash(1.24, 0.78)
				_out_at = G.t
				set_state(&"idle")


func _think_top(dt: float) -> void:
	if _in_hole():
		set_state(&"stuck")
		return
	if _due:
		_climb()
		return
	if world.player.dead:
		return
	var d := dist_to_player()
	if G.t >= _next_at and d <= REACH and want_token(false, true):
		_dive()
		return
	var px := surround(dt, RING)
	if px > 0.3:
		intent = &"close" if d > RING + 60.0 else &"flank"
	elif feint_step(dt):
		intent = &"feint"
	else:
		intent = &"wait"


func plan(c: Telegraph) -> bool:
	c.pos = world.player.position
	c.r = HIT_R
	c.dur = (DIVE + UNDER) * windup_mul()
	c.track_mode = 1
	c.track_until = c.dur - LOCK
	return true


func _dive() -> void:
	var total := DIVE + UNDER
	_tele = warn_circle(world.player.position, HIT_R, total, dmg,
			{"then": _burst, "knock": KNOCK, "track_mode": 1, "track": total * windup_mul() - LOCK, "lead": LOCK if ahead() else 0.0})
	face_player()
	set_state(&"dive")
	Sfx.play(&"sheathe", 0.6, 0.7)


## The warning was taken away under him (the hero died): back on top.
func _called_off() -> bool:
	if _tele != null and not _tele.cancelled:
		return false
	_tele = null
	release_token()
	set_state(&"idle")
	return true


## The mound runs for the circle, as fast as it needs to be there a moment before he comes out.
func _run_under(dt: float) -> void:
	var v := _tele.pos - position
	var d := v.length()
	if d > 1.0:
		var left := maxf(_tele.dur - _tele.t - EARLY, dt)
		position += v / d * minf(d, clampf(d / left, 110.0, MOUND_SPEED) * dt)
		if absf(v.x) > 6.0:
			facing = 1 if v.x > 0.0 else -1
	_crumb -= dt
	if _crumb <= 0.0:
		_crumb = 0.17
		G.fx.foe_dust(position, 3, 70.0, -v)


## The circle is full (it has hurt the hero by itself if he stood in it).
func _burst(_landed: bool) -> void:
	if _tele != null:
		position = Mx.clamp_to_rect(_tele.pos, Cfg.ARENA, Cfg.ARENA_PAD)
	_tele = null
	_gone = false
	targetable = true
	release_token()
	_burst_at = G.t
	_stuck_until = G.t + BURST + STUCK
	_due = true
	add_vuln(&"stuck", STUCK_VULN, BURST + STUCK)
	face_player()
	set_state(&"burst")
	pop_squash(0.72, 1.34)
	_hat = 62.0
	_hat_v = HAT_FLY
	Sfx.play(&"jump_land", 0.8, 0.7)
	_fx_floor(6)
	G.fx.shake(0.14)


func _climb() -> void:
	_due = false
	_rest()
	set_state(&"climb")
	Sfx.play(&"enemy_leap", 0.3, 0.8)
	G.fx.foe_dust(position, 3)


func _rest() -> void:
	_next_at = G.t + tempo(TOP_MIN + TOP_MORE * G.rng.randf()) * (0.7 if affix == &"swift" else 1.0)


## Up through the floor without a blow.
func _come_up() -> void:
	_gone = false
	targetable = true
	_tele = null
	_rest()
	pop_squash(0.8, 1.22)
	_fx_floor(3)


func _in_hole() -> bool:
	return G.t < _stuck_until and not dead


func on_flinch() -> void:
	if _tele != null:
		_tele = null
		_rest()
	z = 0.0


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle" and _tele != null:
		_tele = null
		_rest()


func on_death(_h: Hit) -> void:
	_gone = false
	_tele = null


func _fx_floor(n: int) -> void:
	G.fx.foe_dust(position, n, 120.0)
	G.fx.shards(position + Vector2(0.0, -8.0), 4, Pal.ENEMY, 300.0, 6.0)


# ======== LOOK ========
# His drawings: tools/fx/foes/f_mole.py. He is fifty, short of leg and heavy in the middle: he rolls from one foot over the other. Two
# things hang on him and go their own way (_loose): the near ARM swings from the shoulder like the sack of coal it is, and the
# HELMET lies on his head without a strap: every step tosses it, it flies when he shoots out of the ground and comes down when it is
# ready. Going down he rears, doubles up in the air and goes in nose first, his boots still kicking; under the floor there is the
# mound and nothing else (no bar, no crown over a body that is not there); stuck, he heaves twice, the second time with all he has.

static var A_BODY := Brush.art(&"foes", &"mole")
static var A_ARM := Brush.art(&"foes", &"mole_arm")
static var A_HAT := Brush.art(&"foes", &"mole_hat")
static var A_LEAP := Brush.art(&"foes", &"mole_leap")
static var A_DIVE := Brush.art(&"foes", &"mole_dive")
static var A_BURST := Brush.art(&"foes", &"mole_burst")
static var A_STUCK := Brush.art(&"foes", &"mole_stuck")
static var A_HEAP := Brush.art(&"foes", &"mole_heap")
const REAR := 0.09               # the first of the dive: he rears up ...
const LEAP := 0.17               # ... and until here he is in the air, bent double; then he goes in
const HIP := 12.0                # his legs: length, how far apart, step, how high he lifts a foot
const SPREAD := 15.0
const STRIDE := 14.0
const HAT_G := 460.0             # px/s²: his helmet falls slower than it should, or nobody would see it
const HAT_FLY := 130.0           # px/s: so fast it leaves his head when he comes out of the ground
const ARM_K := 210.0             # the arm on its shoulder: stiffness, damping
const ARM_C := 10.0
const SHAKE := 0.5               # out of the hole he shakes the earth off for so long ...
const FIX := 1.15                # ... and by then he has pushed his helmet straight

var _hat: float = 44.0           # how high his helmet is over the floor (px of the figure), and how fast it rises
var _hat_v: float = 0.0
var _brow: float = 44.0          # how high his head is under it (from the last drawing)
var _brow_was: float = 44.0
var _arm: float = 0.0            # how far the arm has swung out: + back, - forward and up; 0 it hangs
var _arm_v: float = 0.0
var _arm_to: float = 0.0
var _out_at: float = -9.0        # when he last came down beside his hole
var _hit_seen: float = -9.0
var _plunged: bool = false


## What hangs on him loosely, one step (looks only).
func _loose(dt: float) -> void:
	_arm_v += ((_arm_to - _arm) * ARM_K - _arm_v * ARM_C) * minf(dt, 0.033)
	_arm += _arm_v * minf(dt, 0.033)
	if state != &"dive":
		_plunged = false
	elif st >= LEAP and not _plunged:
		_plunged = true
		pop_squash(1.16, 0.84)               # nose first into the floor
	if hurt_until != _hit_seen:
		_hit_seen = hurt_until
		_hat_v = maxf(_hat_v, 95.0)          # a blow: the helmet hops, the arm is flung after it
		_arm_v += 9.0 * signf(-hurt_dir.x * float(facing))
	_hat_v -= HAT_G * dt
	_hat += _hat_v * dt
	if _hat <= _brow:
		# it lies on his head: it is lifted with it, and goes on when the head stops
		_hat_v = clampf((_brow - _brow_was) / dt, 0.0, 52.0)
		_hat = _brow
	_brow_was = _brow


func _draw() -> void:
	if not _gone or preview or dying_t >= 0.0:
		super._draw()
		return
	draw_sq = Vector2.ONE
	draw_at = Vector2.ZERO
	Kit.begin(self)
	_draw_mound()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Earth has no other side: the mound never turns round. And he is as thick as he is long: turning, he never gets as thin as a card.
func face_w() -> float:
	var w := super.face_w()
	return signf(w) * (1.0 if _gone else lerpf(0.5, 1.0, absf(w)))


## The ground he runs under: a low wave that leans back while he is quick; under the circle it swells and trembles, sinks once more,
## and out he comes.
func _draw_mound() -> void:
	var left := 9.0
	var quick := 0.0
	if _tele != null:
		left = _tele.dur - _tele.t
		quick = clampf(_tele.pos.distance_to(position) / 60.0, 0.0, 1.0)
	_heave = lerpf(_heave, 1.0 - quick, 0.16)
	var up := Mx.ease(Mx.E.OUT_BACK, clampf(st / 0.16, 0.0, 1.0))
	var near := _heave * smoothstep(0.42, 0.1, left)
	var gulp := smoothstep(0.075, 0.03, left)
	var shake := near * (1.0 - gulp)
	Kit.pic(self, A_HEAP, int(G.t * lerpf(14.0, 22.0, near)) % 3, 0, Vector2(sin(G.t * 58.0) * 2.0 * shake, 0.0),
			Kit.stretch(-0.14 * (1.0 - _heave) + 0.3 * near - 0.5 * gulp) * Vector2(1.0, maxf(up, 0.1)), -0.3 * (1.0 - _heave))


var _heave: float = 0.0          # 0 the mound runs … 1 it stands


## His helmet, on (or over) the point of the last picture where it belongs; `turn` = how it sits there. To be drawn last.
func _helmet(x: float, y: float, turn: float) -> void:
	var at := Kit.on(x, y)
	_brow = -at.y + z / draw_scale
	var gap := maxf(_hat - _brow, 0.0)
	Kit.free = true
	Kit.prop(self, A_HAT, 0, 0, at - Vector2(gap * 0.12, gap), Vector2.from_angle(turn - gap * 0.02))
	Kit.free = false


func draw_body() -> void:
	Kit.begin(self)
	if dying_t >= 0.0 or preview:
		Kit.walk(self, 2, HIP, SPREAD, STRIDE, 5.0, 5.0, 1.0)
		Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), Vector2(0.0, -4.5), Kit.breathe(0.03, 2.6))
		Kit.eyes_on(self, 14.5, -39.5, 8.5, 2.3, Kit.Eye.DOT)
		Kit.prop(self, A_ARM, 0, 0, Kit.on(-6.0, -36.0))
		var top := Kit.on(-3.4, -46.6)
		Kit.prop(self, A_HAT, 0, 0, top, Vector2.from_angle(-0.21))
		return
	if _in_hole():
		_draw_hole(G.t - _burst_at)
	elif state == &"dive" and st >= REAR:
		_draw_dive()
	else:
		_draw_up()


## On his feet: standing, walking, about to dive, climbing out, stunned.
func _draw_up() -> void:
	var g := mo.gait
	var act := Kit.breathe(0.022 * (1.0 - g), 2.0)
	var lean := Kit.recoil(self, 0.3)
	var out := G.t - _out_at
	var crooked := 0.4 * (1.0 - smoothstep(SHAKE + 0.2, SHAKE + 0.32, out))      # his helmet, since he came out of the ground
	var down := 0.0                          # ... and how far it has slipped over his eyes
	var arm := 0.0                           # where his arm wants to be
	Kit.walk(self, 2, HIP, SPREAD, STRIDE, 5.0, 5.0, 1.0)
	var step := Kit.gait(3.4, 0.115)
	var lift := step.x
	var rot := step.y
	if g > 0.05:
		# the arm goes against the leg on its side, the belly comes down after the foot
		var a := Kit.foot(0, 2, SPREAD, STRIDE, 5.0)
		var b := Kit.foot(1, 2, SPREAD, STRIDE, 5.0)
		arm = clampf((b - a - Vector2(SPREAD, 0.0)).dot(Vector2(mo.dir.x * Kit.side, mo.dir.y)) / STRIDE, -1.0, 1.0) * 0.75 * g
		act *= Kit.stretch(0.035 * g * (lift * 0.6 - 1.0))
	if stun_t > 0.0:
		# he goes round and round under his helmet
		var w := G.t * 3.0 + Kit.phase
		rot += 0.1 * sin(w)
		lean += 0.1 * cos(w)
		arm = 0.4 + 0.35 * sin(w - 1.0)
		down = 1.0
		crooked = 0.0
	elif state == &"dive":
		# up on his toes, a shovel over his head: down there he wants to go
		var c := Mx.ease(Mx.E.OUT_CUBIC, clampf(st / REAR, 0.0, 1.0))
		act *= Kit.stretch(0.13 * c)
		lean -= 0.2 * c
		arm = -2.7
	elif state == &"climb":
		# he swings himself over the edge and comes down on both feet
		var u := clampf(st / CLIMB, 0.0, 1.0)
		act *= Kit.hop(u, 0.2)
		rot += 0.42 * sin(u * PI) * (1.0 - u) * (1.0 - u) - 0.05 * sin(u * PI)
		arm = lerpf(-1.5, 0.7, u)
		crooked = 0.4
	elif out < SHAKE:
		# first he shakes the earth out of his fur ...
		var w := out * TAU * 7.0
		var s := smoothstep(0.08, 0.16, out) * (1.0 - smoothstep(0.24, SHAKE, out))
		rot = lerpf(rot, sin(w) * 0.1, s)
		lift *= 1.0 - 0.6 * s
		lean += sin(w - 1.3) * 0.09 * s
		arm += sin(w - 2.0) * 0.5 * s
	elif out < FIX:
		# ... then he pushes his helmet straight
		arm = -2.35 if out < FIX - 0.25 else 0.0
		lift -= 1.6 * sin(clampf((out - SHAKE - 0.2) / 0.16, 0.0, 1.0) * PI)
	elif intent == &"feint":
		arm = -2.3                           # just you wait
		lean += 0.1
	elif g < 0.15:
		# waiting: he scratches his belly, or lifts his helmet to see who is there
		var every := 3.4 + 0.4 * float(seed_id % 6)
		var h := G.t + Kit.phase * 4.0
		var what := (int(h / every) + seed_id) & 1
		h = fposmod(h, every)
		if h < 0.8 and what == 0:
			arm = -0.5 + 0.3 * sin(h * TAU * 5.0)
			lean -= 0.05 * smoothstep(0.0, 0.2, h) * (1.0 - smoothstep(0.6, 0.8, h))
		elif h < 0.8:
			arm = -2.35 if h < 0.6 else 0.0
			crooked = 0.3 * smoothstep(0.2, 0.3, h) * (1.0 - smoothstep(0.62, 0.78, h))
	_arm_to = arm
	Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), Vector2(0.0, -4.5 - lift), act, lean, rot)
	Kit.eyes_on(self, 14.5, -39.5, 8.5, 2.3, Kit.Eye.DOT)
	Kit.prop(self, A_ARM, 0, 0, Kit.on(-6.0, -36.0), Vector2.from_angle(_arm + rot))
	_helmet(-3.4 + 6.0 * down, -46.6 + 6.5 * down, -0.21 + rot - crooked + 0.4 * down)


## In the air over the spot, bent double; then nose first into the floor: his seat sticks for a moment, his boots help, and it is gone.
func _draw_dive() -> void:
	_arm_to = 0.0
	if st < LEAP:
		var u := (st - REAR) / (LEAP - REAR)
		var turn := -0.5 * (1.0 - u)
		Kit.free = true          # (his seat is where his head was: the one pose is not eased into the other)
		Kit.pic(self, A_LEAP, 0, 0, Vector2(11.0 * (1.0 - u), -4.0 * (1.0 - u) - 11.0 * sin(u * PI)), Kit.stretch(0.1 * u), 0.0, turn)
		_helmet(22.0, -30.0, 1.36 + turn)
		Kit.free = false
		return
	var u := clampf((st - LEAP) / (DIVE - LEAP), 0.0, 1.0)
	var kick := sin(u * TAU * 2.5) * (1.0 - 0.4 * u)
	var stay := 1.0 - 0.22 * u - 0.6 * u * u * u * u
	Kit.pic(self, A_DIVE, 0, 0, Vector2(kick * 1.5, 0.0), Vector2(1.0 + 0.1 * (1.0 - stay), stay * (1.0 + 0.12 * Kit.spring(st - LEAP, 6.0, 12.0))), -kick * 0.08, kick * 0.12)


## Out of the ground with everything he has; down on his elbows; and there he sits. He heaves once, his helmet comes down on him, he
## gets his breath and heaves again until he is out.
func _draw_hole(t: float) -> void:
	_arm_to = 0.0
	if t < BURST:
		Kit.pic(self, A_BURST, 0, 0, Vector2.ZERO, Kit.stretch(0.16 * Kit.spring(t, 5.0, 9.0)))
		Kit.eyes_on(self, 15.0, -46.0, 9.0, 2.6, Kit.Eye.DOT)
		_helmet(-4.0, -45.6, -0.56)
		return
	t -= BURST
	var pull := 0.65 * smoothstep(0.36, 0.5, t) * (1.0 - smoothstep(0.55, 0.62, t)) + smoothstep(0.78, 1.1, t)
	var slump := Kit.spring(t - 0.6, 3.6, 7.0) if t > 0.6 else 0.0
	var pant := sin((t - 0.6) * TAU * 3.2) * smoothstep(0.62, 0.7, t) * (1.0 - pull)
	var act := Kit.stretch(-0.17 * Kit.spring(t, 3.4, 7.0) + 0.2 * pull - 0.1 * slump + 0.05 * pant)
	Kit.pic(self, A_STUCK, 0, Kit.boil(2, 5.0), Vector2(sin(G.t * 57.0) * 1.3 * pull * pull, 0.0), act, Kit.recoil(self, 0.2) - 0.1 * pull)
	# the light hurts: shut, half open, shut; and squeezed while he heaves
	var m := Kit.AUTO
	if Kit.mood == Kit.CALM:
		m = Kit.OUCH if pull > 0.3 else (Kit.SHUT if fposmod(t, 0.42) < 0.22 else Kit.CALM)
	Kit.eyes_on(self, 14.0, -27.5, 11.0, 4.6, Kit.Eye.SLEEPY, m)
	_helmet(-9.0, -36.0, -0.42 - 0.15 * smoothstep(0.5, 0.6, t))


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_gone", &"_due"]
const KEPT_T: Array[StringName] = [&"_next_at", &"_burst_at", &"_stuck_until"]          # moments
const KEPT_P: Array[StringName] = []          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
