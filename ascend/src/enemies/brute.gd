extends Enemy
## 큰형님 (brute, stage 17) — the big brother, the wall. Huge, slow, never flinches; one alive at a time, never elite.
##
## Two patterns, alternating:
##   1. 지면 강타  0.9 s warning (circle r 120 at its feet) → slam → a SHOCKWAVE RING leaves the slam
##      point at 420 px/s and runs out to r 280. The ring hurts once, at the moment it reaches the
##      hero: walk away as soon as the warning shows, and go on walking.
##   2. 휩쓸기    0.75 s warning (fan r 170, ±70°) → a sweep that throws the hero 180 px.
## After each one it is stuck for 1.4 s (punish window), then walks for at least 1.6 s before the next
## warning.
## Always armored: no flinch, no knockback, but full damage. Stuns work for half their duration and
## break a wind-up, once in FIRM_TIME seconds (Enemy.stun).
## It walks at the hero, or to where it can head him off when he runs (Enemy.way_in), and does not step aside for anyone. It starts
## a slam or a sweep when that will find him: where he is, or where he will be by then (Enemy.mark); a hero who hovers just out of reach for 1.2 s gets the slam anyway (the ring
## reaches), and one who stays away for a while gets it from as far as the ring still reaches him.

const SLAM := 0
const SWEEP := 1

const SLAM_R := 120.0
const SLAM_WINDUP := 0.9
const SLAM_NEAR := 104.0          # starts a slam when the hero is this close: inside the circle
const SLAM_RANGE := 190.0         # ... or has hovered this close for HOVER seconds (the ring does the rest)
const HOVER := 1.2
const SLAM_FAR := 250.0           # ... or is this close FAR_AFTER seconds after the last recovery (the ring has to get there)
const GIVE_WAY := 0.6             # an attack it has asked for in vain this long gives way to the other one
const FAR_AFTER := 3.0
const SLAM_KNOCK := 110.0
const RING_SPEED := 420.0
const RING_MAX := 280.0      # was 520: without a dodge the ring has to be something a walk during the warning clears
const RING_WIDTH := 34.0
const RING_KNOCK := 70.0
const RING_DMG := 10.0 / 16.0     # share of `dmg` (the spec's 16 / 10 / 14 at stage 1)
const SWEEP_R := 170.0
const SWEEP_HALF := 70.0
const SWEEP_WINDUP := 0.75
const SWEEP_RANGE := 145.0
const SWEEP_KNOCK := 180.0
const SWEEP_DMG := 14.0 / 16.0
const RECOVER := 1.4              # punish window after each attack
const BETWEEN := 1.6              # end of a recovery → earliest next wind-up (x Tune.tempo)
const BID := 2.0                  # the wall goes first: seconds of waiting its size is worth to the director
const STUN_MUL := 0.5
const STOP_DIST := 76.0           # how close it walks (centre to centre)

var _pattern: int = SLAM          # whose turn it is
var _last: int = SLAM             # which attack the current recovery belongs to
var _next_at: float = 0.0
var _wait_t: float = 0.0          # seconds in idle since the last recovery ended
var _no_t: float = 0.0            # seconds it has asked for its attack in vain
var _hover_t: float = 0.0         # seconds ready to attack with the hero close but out of reach
var _aim: Vector2 = Vector2.RIGHT
var _moving: bool = false
var _plan_turn: int = SLAM        # the attack it is asking the director for


func setup() -> void:
	radius = 40.0
	body_h = 196.0                # about 1.9x the hero
	armor = true                  # never flinches, never slides
	poise = true
	_never_elite()
	_look_setup()


## The spec wants no elite brutes. The books never ask for one; this
## undoes World._make_elite if something else does (`--only=brute,elite`, a future affix source).
func _never_elite() -> void:
	if not is_elite:
		return
	is_elite = false
	affix = &""
	affix_name = ""
	plating = 0
	draw_scale = 1.0
	orb_drop = false
	max_hp /= 2.5
	dmg /= 1.3


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			var d := _approach(dt)
			_wait_t += dt
			if G.t < _next_at:
				return
			var turn := _pattern
			var in_reach := position.distance_to(_for(turn)) <= (SLAM_NEAR if turn == SLAM else SWEEP_RANGE)
			if not in_reach:
				# out of arm's reach: the slam's ring is the answer, whoever's turn it is
				_hover_t = _hover_t + dt if d <= SLAM_RANGE else maxf(_hover_t - dt, 0.0)
				if _hover_t >= HOVER or (_wait_t > FAR_AFTER and d <= SLAM_FAR):
					turn = SLAM
					in_reach = true
			_plan_turn = turn
			if _moving:
				intent = &"close"
			var go_on := in_reach and want_token()
			_no_t = _no_t + dt if in_reach and not go_on else 0.0
			if _no_t > GIVE_WAY and d <= SWEEP_RANGE:
				# not this one, not here (with a wall at his back the hero cannot walk out of a slam and its ring): the other
				_no_t = 0.0
				_pattern = SWEEP if turn == SLAM else SLAM
			if go_on:
				_hover_t = 0.0
				if turn == SLAM:
					_start_slam()
				else:
					_start_sweep()
		&"slam_wind", &"sweep_wind":
			# the warning was cancelled from outside (the hero died): do not stay frozen
			if st > wind_of(SLAM_WINDUP) + 0.6 and telegraphs.is_empty():
				release_token()
				_wait_t = 0.0
				set_state(&"idle")
		&"recover":
			if st >= RECOVER:
				release_token()
				_wait_t = 0.0
				_next_at = G.t + tempo(BETWEEN)
				set_state(&"idle")


func plan(c: Telegraph) -> bool:
	c.pos = position
	if _plan_turn == SLAM:
		c.r = SLAM_R
		c.dur = SLAM_WINDUP * windup_mul()
	else:
		var v := _for(SWEEP) - position
		c.shape = Telegraph.Shape.SECTOR
		c.r = SWEEP_R
		c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
		c.half = deg_to_rad(SWEEP_HALF)
		c.dur = SWEEP_WINDUP * windup_mul()
	return true


func bid_bonus() -> float:
	return BID


## Where the hero is, or will be when that attack comes down.
func _for(turn: int) -> Vector2:
	return mark(wind_of(SLAM_WINDUP if turn == SLAM else SWEEP_WINDUP))


## Walk at the hero. No separate(): the wall does not step aside, the others do.
func _approach(dt: float) -> float:
	var d := dist_to_player()
	if d > STOP_DIST:
		var v := way_in(STOP_DIST) - position
		var to_go := maxf(d, v.length()) - STOP_DIST
		go(v.normalized() * minf(minf(move_speed(), 16.0 + to_go * WALK_EASE), to_go / maxf(dt, 0.001)), dt)
		_moving = minf(to_go, move_speed() * dt) > 0.2
	face_player()
	return d


func _start_slam() -> void:
	face_player()
	warn_circle(position, SLAM_R, SLAM_WINDUP, dmg, {"heavy": true, "knock": SLAM_KNOCK, "then": _slammed})
	set_state(&"slam_wind")
	_fx_windup()


## Called by the telegraph when it fires (hit or miss): the ring leaves the slam point now.
func _slammed(landed: bool) -> void:
	_pattern = SWEEP
	_last = SLAM
	world.hazard_ring(position, RING_SPEED, RING_MAX, dmg * RING_DMG, {"width": RING_WIDTH, "knock": RING_KNOCK})
	Sfx.play(&"boss_slam", 0.9, 1.1)
	set_state(&"recover")
	_fx_slam(landed)


func _start_sweep() -> void:
	var v := _for(SWEEP) - position
	_aim = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	face_to(v.x)
	warn_sector(position, SWEEP_R, _aim, SWEEP_HALF, SWEEP_WINDUP, dmg * SWEEP_DMG, {"heavy": true, "knock": SWEEP_KNOCK, "then": _swept})
	set_state(&"sweep_wind")
	_fx_windup()


func _swept(landed: bool) -> void:
	_pattern = SLAM
	_last = SWEEP
	Sfx.play(&"swing_heavy", 0.9, 0.75)
	set_state(&"recover")
	_fx_sweep(landed)


## Stuns land, for half as long. The base cancels the wind-up and drops the token.
func stun(sec: float) -> void:
	super.stun(sec if leads() else sec * STUN_MUL)      # (a leader is hard enough to stun as it is)
	if sec > 0.0 and state == &"idle":
		_wait_t = 0.0
		_next_at = maxf(_next_at, G.t + sec * STUN_MUL + 0.5)


func firm() -> bool:
	return true


func on_death(_h: Hit) -> void:
	Sfx.play(&"kill_big", 0.8, 0.8)
	_fx_death()


func ring_after() -> Vector2:
	return Vector2(RING_SPEED, RING_MAX)


# ======== LOOK ========
# The big brother (tools/fx/foes/f_brute.py): a white shirt over a mountain, a short tie, two tiny legs, a flat-top, dark glasses and
# a toothpick; fists like hams. He is bored - until he strikes. Body, tie, head, sleeve, forearm and leg are drawings hung on the pose.
#   walk      two tiny feet hurry under a mountain: it rolls over the one that stands and comes down on the other; the arms swing after it
#   stands    breathes, shifts his weight, looks who else is there, looks at his fist
#   turns     the head first; then the chest comes round (the tie goes across it) and the arms fly out a little
#   slam      gathers himself down, heaves both fists over his head on tiptoe, strains and roars - and down on the floor with all he has;
#             they stick: he hangs on them and puffs, pulls once in vain, and gets up at last, the arms last
#   sweep     the fist forward first, then far back behind him, he winds up tighter - and goes round with it, too far, trips, hangs
#   struck    it goes through him like through a mattress; he hardly notices
#   stunned   a tower in the wind
# Every joint is a spring (_j, _jv): the states say where it should be and how hard he tries, so nothing stops dead and the arms and the
# head come after the body. Only the blow itself is driven, so that the fists are there ON the frame that hurts. Presentation, all of it.

# figure metrics (px, figure space: origin at the feet, +x = facing, y down)
const HIP_H := 60.0
const TORSO_L := 90.0
const UPPER := 58.0
const FORE := 62.0
const TURN := 0.3                # seconds he takes to come round

enum { LEAN, DROP, FA, FE, BA, BE, FX, BX, SWAY, NOD }
# lean of the back (deg) · px the hip sinks · front arm, its elbow · back arm, its elbow (deg: 0 = hanging down, 90 = forward, 180 = up; the
# elbow adds to the arm) · where on the chest the two shoulders sit · px the hip goes forward · nod of the head (deg)
static var P_IDLE := PackedFloat32Array([4.0, 0.0, -12.0, 14.0, 14.0, 10.0, -44.0, 43.0, 0.0, 2.0])
static var P_LOW := PackedFloat32Array([18.0, 16.0, -42.0, 34.0, -18.0, 30.0, -46.0, 36.0, 2.0, 12.0])
static var P_UP := PackedFloat32Array([-13.0, -7.0, 166.0, -16.0, 196.0, 12.0, -40.0, 26.0, -4.0, -14.0])
static var P_DOWN := PackedFloat32Array([36.0, 20.0, 38.0, -14.0, 64.0, -52.0, -34.0, 10.0, 6.0, 12.0])
static var P_FORE := PackedFloat32Array([11.0, 8.0, 24.0, 34.0, 2.0, 26.0, -34.0, 40.0, 5.0, 8.0])
static var P_BACK := PackedFloat32Array([-13.0, 5.0, -84.0, -38.0, 42.0, 48.0, -54.0, 45.0, -8.0, 4.0])
static var P_HIT := PackedFloat32Array([19.0, 8.0, 70.0, 2.0, -26.0, 18.0, 16.0, -12.0, 8.0, -6.0])
static var P_OVER := PackedFloat32Array([27.0, 13.0, 84.0, 30.0, -56.0, 20.0, 28.0, -26.0, 16.0, 8.0])
static var P_SPENT := PackedFloat32Array([27.0, 15.0, 34.0, 6.0, -12.0, 12.0, 0.0, -4.0, 9.0, 18.0])
static var P_STUN := PackedFloat32Array([13.0, 9.0, 0.0, 8.0, 10.0, 6.0, -42.0, 40.0, 0.0, 22.0])
static var J_K := PackedFloat32Array([90.0, 170.0, 72.0, 58.0, 72.0, 58.0, 90.0, 90.0, 60.0, 120.0])     # how stiff each joint is ...
static var J_C := PackedFloat32Array([12.0, 17.0, 9.0, 7.0, 9.0, 7.0, 14.0, 14.0, 10.0, 13.0])            # ... and how soon it is still
const STUCK_F := Vector2(76.0, -29.0)        # where the fists are in the floor after the slam
const STUCK_B := Vector2(123.0, -22.0)
const STUCK_T := 0.86                        # ... and for how long
const BLOW := 0.09                           # the last of a wind-up is the blow

var _j := PackedFloat32Array([4.0, 0.0, -12.0, 14.0, 14.0, 10.0, -44.0, 43.0, 0.0, 2.0])
var _jv := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _to := PackedFloat32Array([4.0, 0.0, -12.0, 14.0, 14.0, 10.0, -44.0, 43.0, 0.0, 2.0])
var _from := PackedFloat32Array([4.0, 0.0, -12.0, 14.0, 14.0, 10.0, -44.0, 43.0, 0.0, 2.0])     # the pose the blow started from
var _blow: bool = false
var _way: float = -1.0           # which way he looks, seen from above: 0 = to the right, PI = to the left; between them, at us ...
var _way_head: float = 0.0       # ... and his head
var _side_now: float = 0.0       # the way his body is drawn
var _flip: bool = false          # it has just changed
var _drift: float = 0.0          # the lean his walk gives him (rad, figure space)
var _wide: float = 0.0           # 0 = feet under him … 1 = planted apart, for a blow
var _hit_seen: float = -9.0
var _trod: int = 0
var _fist_f: Vector2 = Vector2(-60.0, -34.0)                    # last drawn fists (figure space)
var _fist_b: Vector2 = Vector2(60.0, -34.0)


func _look_setup() -> void:
	body_col = Pal.ENEMY


func tick(dt: float) -> void:
	super.tick(dt)
	if dying_t < 0.0 and dt > 0.0:
		_act(dt)


## The walk to his post: on his feet.
func on_march(_dt: float, _px: float) -> void:
	pass


func _aim_at(row: PackedFloat32Array) -> void:
	for i in 10:
		_to[i] = row[i]


## 0..1 through a wind-up (0 outside one): fist heat, glow.
func _charge() -> float:
	match state:
		&"slam_wind":
			return clampf(st / wind_of(SLAM_WINDUP), 0.0, 1.0)
		&"sweep_wind":
			return clampf(st / wind_of(SWEEP_WINDUP), 0.0, 1.0)
	return 0.0


## A little habit of his own: 0..1 through it, or -1.
func _habit(every: float, sec: float, shift: float) -> float:
	var u := fposmod(G.t + float(seed_id % 613) * 0.29 + shift, every) / sec
	return u if u < 1.0 else -1.0


## A breath of somebody who has worked: in fast, out slowly. 0 … 1
static func _puff(t: float) -> float:
	var u := fposmod(t, 1.0)
	return sin(u / 0.35 * PI * 0.5) if u < 0.35 else 1.0 - smoothstep(0.35, 1.0, u)


## Where every joint wants to be now, how hard he tries, and one step of the springs.
func _act(dt: float) -> void:
	_come_round(dt)
	var body := 1.0              # how hard he tries with his back and legs ...
	var arms := 1.0              # ... and with his arms
	var loose := 1.0             # (less = it swings longer)
	var wide := 0.0
	var stuck := false
	var blow := 0.0
	_aim_at(P_IDLE)
	if stun_t > 0.0:
		_aim_at(P_STUN)
		var w := G.t * 4.6 + float(seed_id % 50)
		_to[LEAN] += 9.0 * sin(w)
		_to[SWAY] += 13.0 * sin(w + 0.5)
		_to[NOD] += 12.0 * sin(w - 0.9)
		body = 0.7
		arms = 0.5
		loose = 0.45
		wide = 1.0
	else:
		match state:
			&"slam_wind":
				wide = 1.0
				if st < 0.17:
					_aim_at(P_LOW)
					body = 1.9
					arms = 1.5
				elif st < wind_of(SLAM_WINDUP) - BLOW:
					_aim_at(P_UP)
					# they are heavy: he gives a little under them, and then goes up on his toes with all he has
					var under := smoothstep(0.4, 0.5, st) * (1.0 - smoothstep(0.52, 0.62, st))
					var more := smoothstep(0.52, 0.76, st)
					_to[DROP] += 15.0 * under - 9.0 * more
					_to[LEAN] += 6.0 * under - 9.0 * more
					_to[FA] += 18.0 * more - 8.0 * under
					_to[BA] += 18.0 * more - 8.0 * under
					_to[NOD] += 8.0 * under - 8.0 * more
					body = 1.4
					arms = 1.7
				else:
					blow = clampf((st - wind_of(SLAM_WINDUP) + BLOW + dt) / BLOW, 0.0, 1.0)
					_drive(P_DOWN, blow * blow)
			&"sweep_wind":
				wide = 1.0
				if st < 0.13:
					_aim_at(P_FORE)
					body = 1.9
					arms = 1.8
				elif st < wind_of(SWEEP_WINDUP) - BLOW:
					_aim_at(P_BACK)
					var more := smoothstep(0.36, 0.66, st)
					_to[LEAN] -= 5.0 * more
					_to[FA] -= 12.0 * more
					_to[SWAY] -= 4.0 * more
					arms = 1.3
				else:
					blow = clampf((st - wind_of(SWEEP_WINDUP) + BLOW + dt) / BLOW, 0.0, 1.0)
					_drive(P_HIT, blow * blow * 0.75)
			&"recover":
				wide = 1.0 if st < RECOVER - 0.3 else 0.0
				var puff := _puff(st * 1.9)
				if _last == SLAM:
					stuck = st < STUCK_T
					if stuck:
						_aim_at(P_DOWN)
						_to[NOD] = 26.0 - 9.0 * puff
						_to[LEAN] -= 2.5 * puff
						_to[DROP] += 3.0 - 4.0 * puff
						if st > 0.56 and st < 0.7:
							# they do not come out
							_to[LEAN] = 29.0
							_to[DROP] = 13.0
							_to[NOD] = -6.0
							body = 2.4
					elif st < STUCK_T + 0.16:
						# out with them
						_to[LEAN] = -4.0
						_to[DROP] = -2.0
						arms = 0.55
						body = 1.2
				elif st < 0.24:
					_aim_at(P_OVER)
					loose = 0.8
				elif st < RECOVER - 0.45:
					_aim_at(P_SPENT)
					_to[LEAN] -= 3.0 * puff
					_to[DROP] -= 3.0 * puff
					_to[NOD] -= 8.0 * puff
					arms = 0.7
					loose = 0.6
				else:
					arms = 0.7
			_:
				_stroll()
	if _blow and blow <= 0.0:
		_blow = false
	_wide = move_toward(_wide, wide, dt / 0.17)
	if hurt_until > _hit_seen + 0.02 and hurt_until > G.t:
		# a blow goes into him like into a mattress
		_hit_seen = hurt_until
		var push_x := hurt_dir.x * mo.face
		_jv[LEAN] = clampf(_jv[LEAN] + 95.0 * push_x, -120.0, 120.0)
		_jv[SWAY] = clampf(_jv[SWAY] + 90.0 * push_x, -110.0, 110.0)
		_jv[NOD] = clampf(_jv[NOD] + 240.0 * push_x, -300.0, 300.0)
		_jv[FA] = clampf(_jv[FA] - 110.0 * push_x, -200.0, 200.0)
		_jv[BA] = clampf(_jv[BA] - 140.0 * push_x, -200.0, 200.0)
	if blow > 0.0:
		return
	for i in 10:
		var try_ := arms if i >= FA and i <= BX else body
		_jv[i] += ((_to[i] - _j[i]) * J_K[i] * try_ - _jv[i] * J_C[i] * sqrt(try_) * loose) * dt
		_j[i] += _jv[i] * dt
	if stuck:
		_hold(FA, _shoulder(_j[FX]), STUCK_F)
		_hold(BA, _shoulder(_j[BX]), STUCK_B)


## Walking and waiting.
func _stroll() -> void:
	var g := mo.gait
	var side := mo.face
	if mo.air.size() == 2 and g > 0.02:
		var a0 := mo.air[0]
		var a1 := mo.air[1]
		# over the foot that stands (0 is the one behind), and down when the other one lands
		_to[LEAN] += (4.0 + 3.5 * (a0 - a1)) * g
		_to[SWAY] = 10.0 * (a0 - a1) * g
		_to[DROP] = -4.0 * maxf(a0, a1) * g + 2.0 * g
		# the arms go the other way than the legs
		var far := (mo._feet[1] - mo._feet[0] - Vector2(39.0 * side * draw_scale, 0.0)).dot(mo.dir) / 60.0
		if absf(mo.dir.x) > 0.3 and signf(mo.dir.x) != side:
			far = -far
		_to[FA] += (24.0 * far - 4.0) * g
		_to[BA] -= (24.0 * far) * g
		_to[FE] += 10.0 * g
		_to[BE] += 14.0 * g * maxf(-far, 0.0)
		var trod := (1 if a0 > 0.0 else 0) | (2 if a1 > 0.0 else 0)
		var down := _trod & ~trod
		_trod = trod
		if down != 0 and g > 0.3:
			_jv[DROP] += 165.0
			_jv[NOD] += 95.0
			_jv[FE] += 70.0
			_jv[BE] += 70.0
			# (the floor feels every other one)
			if down & 2 != 0 and world.on_screen(position, -60.0):
				Sfx.play(&"jump_land", 0.22, 0.55)
				_fx_step(mo._feet[1])
	if g > 0.15:
		return
	_to[DROP] += 2.0 + 2.0 * sin(G.t * 2.0 + float(seed_id % 40))
	_to[FA] += 2.5 * sin(G.t * 2.0 + float(seed_id % 40) + 0.9)
	# he rests on one leg, then on the other
	var leg := clampf(sin(G.t * 0.8 + float(seed_id % 30)) * 5.0, -1.0, 1.0)
	_to[SWAY] += 6.0 * leg
	_to[LEAN] -= 1.5 * leg
	var u := _habit(8.3, 1.7, 0.0)
	if u >= 0.0 and telegraphs.is_empty():
		# still a good fist
		var there := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.78, 0.9, u))
		_to[FA] = lerpf(_to[FA], 6.0 + 4.0 * sin(u * 26.0), there)
		_to[FE] = lerpf(_to[FE], 108.0, there)
		_to[NOD] += 11.0 * there
	else:
		_to[NOD] += 1.2 * sin(G.t * 7.0) * maxf(sin(G.t * 0.9 + float(seed_id % 20)), 0.0)      # he chews


## The turn: the head, then the chest. When he is seen from the front his near arm becomes the far one: same place, same swing.
func _come_round(dt: float) -> void:
	var to := 0.0 if facing > 0 else PI
	if _way < 0.0:
		_way = to
		_way_head = to
	var see := to
	var u := _habit(6.1, 1.25, 2.4)
	if u >= 0.0 and state == &"idle" and mo.gait < 0.15 and stun_t <= 0.0 and _way == to:
		see = PI - to            # who else is there?
	_way_head = move_toward(_way_head, see, dt * PI / TURN * 1.5)
	if absf(_way - to) < 3.0 or absf(_way_head - to) < 1.7:
		if _way == to - PI or _way == to + PI:
			# the arms stay behind
			_jv[FA] -= 60.0
			_jv[BA] -= 60.0
		_way = move_toward(_way, to, dt * PI / TURN)
	var side := 1.0 if cos(_way) >= 0.0 else -1.0
	if side != _side_now:
		if _side_now != 0.0:
			_swap(_j)
			_swap(_jv)
		_side_now = side
		_flip = true
	mo.face = side


static func _swap(a: PackedFloat32Array) -> void:
	for i: int in [LEAN, SWAY, NOD]:
		a[i] = -a[i]
	for i: int in [FA, FE, FX]:
		var o := i + 2 if i < FX else BX
		var keep := a[i]
		a[i] = -a[o]
		a[o] = -keep


## The blow itself: `f` of the way from the pose it started in to `row`, no springs.
func _drive(row: PackedFloat32Array, f: float) -> void:
	if not _blow:
		_blow = true
		for i in 10:
			_from[i] = _j[i]
	for i in 10:
		_j[i] = lerpf(_from[i], row[i], f)
		_jv[i] = 0.0


func _strike(row: PackedFloat32Array) -> void:
	for i in 10:
		_j[i] = row[i]
		_jv[i] = 0.0
	_blow = false


static func _arm_dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), cos(a))


## A shoulder, `x` px across the chest, for the back and the hip as they are now.
func _shoulder(x: float) -> Vector2:
	var lean := deg_to_rad(_j[LEAN]) + _drift
	var up := Vector2(sin(lean), -cos(lean))
	return Vector2(_j[SWAY], _j[DROP] - HIP_H) + up * (TORSO_L - 6.0) + Vector2(cos(lean), sin(lean)) * x


## Bend the arm whose first joint is `arm` so that its fist is at `at`.
func _hold(arm: int, sh: Vector2, at: Vector2) -> void:
	var v := at - sh
	var d := clampf(v.length(), 30.0, UPPER + FORE - 0.5)
	var open := rad_to_deg(acos(clampf((UPPER * UPPER + d * d - FORE * FORE) / (2.0 * UPPER * d), -1.0, 1.0)))
	var way := rad_to_deg(atan2(v.x, v.y))
	var el := _arm_dir(way + open) * UPPER
	var fo := v.normalized() * d - el
	_j[arm] = way + open
	_j[arm + 1] = wrapf(rad_to_deg(atan2(fo.x, fo.y)) - _j[arm], -180.0, 180.0)
	_jv[arm] = 0.0
	_jv[arm + 1] = 0.0


static var A_BODY := Brush.art(&"foes", &"brute")
static var A_TIE := Brush.art(&"foes", &"brute_tie")
static var A_HEAD := Brush.art(&"foes", &"brute_head")         # 0 bored, 1 roaring, 2 his glasses have slipped
static var A_EYES := Brush.art(&"foes", &"brute_eyes")         # ... and his eyes show
static var A_SLEEVE := Brush.art(&"foes", &"brute_sleeve")
static var A_FIST := Brush.art(&"foes", &"brute_fist")         # the forearm with its ham; the fist is the middle tone
static var A_LEG := Brush.art(&"foes", &"brute_leg")


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	Kit.free = live                                 # (his springs do the easing)
	_drift = Kit.tilt * 0.8
	var ch := _charge() if live else 0.0
	var way := cos(_way) if live else Kit.side
	var turn := absf(way)
	# straining he trembles, more and more
	var strain := smoothstep(0.42, 0.85, ch) * (1.0 - smoothstep(0.88, 0.92, ch))
	var shake := sin(G.t * 74.0) * strain
	var lean := deg_to_rad(_j[LEAN] + 0.5 * shake) + _drift
	var hip := Vector2(_j[SWAY] + 0.8 * shake, -HIP_H + _j[DROP])
	var arm_f := _j[FA] + 1.8 * shake
	var arm_b := _j[BA] - 1.8 * shake
	var sh_f := _shoulder(_j[FX])
	var sh_b := _shoulder(_j[BX])
	var el_f := sh_f + _arm_dir(arm_f) * UPPER
	var ha_f := el_f + _arm_dir(arm_f + _j[FE]) * FORE
	var el_b := sh_b + _arm_dir(arm_b) * UPPER
	var ha_b := el_b + _arm_dir(arm_b + _j[BE]) * FORE
	_fist_f = ha_f
	_fist_b = ha_b
	var spent := live and state == &"recover" and st > 0.14 and st < RECOVER - 0.4
	# the arm behind him, and two tiny legs that do their best
	_arm(sh_b, el_b, ha_b, lerpf(0.97, 0.9, turn), ch > 0.0 and state == &"slam_wind")
	_legs(hip, live)
	# (the turn goes over on one picture, and a blow is as hard as it is)
	Kit.free = live and (_flip or _blow or (state == &"recover" and st < 0.08))
	_flip = false
	Kit.pic(self, A_BODY, 0, 0, hip, Kit.breathe(0.012, 2.0), -Kit.tilt, lean)
	Kit.free = live
	Kit.prop(self, A_TIE, 0, 0, Kit.on(17.0 * way * Kit.side, -92.0), Vector2.from_angle(lean * 0.8 - 0.006 * _j[SWAY]), 1.0)
	_head(ch, spent, live)
	_arm(sh_f, el_f, ha_f, lerpf(0.97, 1.04, turn), ch > 0.0)


## Shoulder - elbow - fist, the sleeve over the forearm.
func _arm(sh: Vector2, el: Vector2, ha: Vector2, k: float, red: bool) -> void:
	Kit.prop(self, A_FIST, 0, 0, el, (ha - el).normalized(), k, false, Pal.DANGER if red else Pal.LIGHT)
	Kit.prop(self, A_SLEEVE, 0, 0, sh, (el - sh).normalized(), k)


## The feet stand on the floor; the legs go up from there into his trousers.
func _legs(hip: Vector2, live: bool) -> void:
	var stride := 60.0 + clampf((mo.vel.length() - 80.0) * 0.12, 0.0, 16.0) if live else 60.0
	var round_ := sin(_way) if live else 0.0                  # half way round he steps from one foot to the other
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var foot := Kit.foot(i, 2, 39.0, stride, 9.0)
		# planted apart for a blow: one foot, then the other
		var out := smoothstep(0.0, 0.6, _wide) if i == 0 else smoothstep(0.4, 1.0, _wide)
		foot.x += s * 11.0 * out
		foot.y -= sin(out * PI) * 7.0 + (5.0 * maxf(sin(_way * 2.0) * s, 0.0) if round_ > 0.01 else 0.0)
		if live and state == &"recover" and _last == SWEEP and st > 0.06 and i == 1:
			# his own swing takes him along: a step to catch it
			var trip := smoothstep(0.06, 0.22, st) * (1.0 - smoothstep(RECOVER - 0.4, RECOVER - 0.22, st))
			foot.x += 15.0 * trip
			foot.y -= sin(trip * PI) * 8.0
		if live and i == 1 and state == &"sweep_wind":
			# all of him on the other foot
			foot.y -= 11.0 * smoothstep(0.3, 0.55, st) * (1.0 - smoothstep(wind_of(SWEEP_WINDUP) - 0.07, wind_of(SWEEP_WINDUP), st))
		foot.y = clampf(foot.y, -16.0, 16.0)
		var d := foot - (hip + Vector2(17.0 * s, 21.0))
		var k := clampf(d.length() / 40.0, 0.82, 1.22)
		var down := Vector2(d.x * 0.62, maxf(d.y, 12.0)).normalized()
		Kit.prop(self, A_LEG, 0, 0, foot - down * 40.0 * k, Vector2(down.y, -down.x), k)


func _head(ch: float, spent: bool, live: bool) -> void:
	var f := 0
	var tilt := _j[NOD]
	if Kit.hurt or stun_t > 0.0 or spent:
		f = 2
	elif ch > 0.5 or (live and state == &"recover" and st <= 0.14):
		f = 1
		tilt += 1.6 * sin(G.t * 60.0)
	var way := (cos(_way_head) if live else Kit.side) * Kit.side
	var w := (1.0 if way >= 0.0 else -1.0) * lerpf(0.62, 1.0, minf(absf(way) * 1.3, 1.0))
	Kit.pic(self, A_HEAD, f, 0, Kit.on(14.0 * way, -102.0), Vector2(w, 1.0) / Kit.sq, -Kit.tilt, deg_to_rad(tilt) + _drift)
	if f == 2:
		Kit.pic_eyes(self, A_EYES, 0)


## Heat around the fists while it winds up (additive layer; origin = the ground point, not mirrored).
func draw_glow(ci: CanvasItem) -> void:
	var ch := _charge()
	if ch <= 0.0 or dead:
		return
	var f := mo.face
	Ink.glow(ci, Vector2(_fist_f.x * f, _fist_f.y - z), 36.0 + 54.0 * ch, Pal.a(Pal.DANGER, 0.55 * ch))
	if state == &"slam_wind":
		Ink.glow(ci, Vector2(_fist_b.x * f, _fist_b.y - z), 36.0 + 54.0 * ch, Pal.a(Pal.DANGER, 0.55 * ch))


func _fx_step(at: Vector2) -> void:
	G.fx.foe_dust(at, 3, 70.0)
	G.fx.shake(0.07, 0.25)


func _fx_windup() -> void:
	G.fx.foe_dust(position, 6, 150.0)


## The slam lands: the whole circle flashes, the floor cracks, the screen takes it.
func _fx_slam(landed: bool) -> void:
	pop_squash(1.12, 0.9)
	# the fists are in the floor; what is behind them comes after
	_strike(P_DOWN)
	_jv[DROP] = 170.0
	_jv[LEAN] = 60.0
	_jv[NOD] = 260.0
	# the floor of the circle it just hit is slapped to pieces: red over ink, no further than the circle was
	G.fx.burst(position, SLAM_R * 0.66, Pal.DANGER, Pal.LIGHT, 0.24, 1.0)
	G.fx.crack(position, SLAM_R * 0.95, 8, 4.5)
	G.fx.shards(position + Vector2(float(facing) * 60.0, -8.0), 10, Pal.MID, 560.0, 12.0)
	for i in 5:
		# in heaps, and all of it away from the fist
		var d := Mx.dir(float([0.2, 0.75, 2.5, 3.3, 4.9][i]) + 0.01 * float(seed_id % 60))
		G.fx.foe_dust(position + d * (SLAM_R * 0.8), 3, 150.0, d)
	if world.on_screen(position, -160.0):
		G.fx.shake(0.7)
		G.fx.zoom_punch(0.05)
		if not landed:
			G.fx.hitstop(0.06)      # a hit already freezes the frame (Feel.player_hurt)


## The sweep: one fat crescent over the fan it just hit.
func _fx_sweep(_landed: bool) -> void:
	pop_squash(1.08, 0.95)
	_strike(P_HIT)
	_jv[FA] = 300.0
	_jv[FE] = 420.0
	_jv[LEAN] = 90.0
	_jv[SWAY] = 60.0
	_jv[BA] = -260.0
	_jv[NOD] = -120.0
	G.fx.slash(position, _aim.angle(), SWEEP_R * 0.94, SWEEP_HALF * 2.0, {"thick": 40.0, "col": Pal.ENEMY, "life": 0.2, "sweep": float(facing), "squash": 1.0})
	G.fx.foe_dust(position + _aim * 100.0, 5, 170.0, _aim)
	if world.on_screen(position, -160.0):
		G.fx.shake(0.34)


func _fx_death() -> void:
	G.fx.crack(position, 100.0, 7, 4.0)
	G.fx.foe_dust(position, 8, 170.0)
	G.fx.shake(0.5)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_pattern", &"_last", &"_wait_t", &"_hover_t", &"_no_t"]
const KEPT_T: Array[StringName] = [&"_next_at"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"recover"])
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
