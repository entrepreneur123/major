extends Enemy
## 두억시니 (boss_ogre) — 철퇴 괴수. The first boss (stage 3, then every 9 stages): the dodge teacher.
## Huge and slow (2.2x the hero), a spiked mace, three attacks. Every one is painted on the floor
## long before it lands, every one has a way out on foot, and every one ends with the ogre stuck:
## dodging is what opens the punish window.
##
##   내려찍기 SLAM    red circle (r 112) where the mace will land, 1.0 s. Walk out of it.
##                   → the mace is stuck in the floor for 1.5 s while the ogre tugs at it.
##   휩쓸기   SWEEP   red fan in front (r 200, ±60°), 0.85 s. Get behind it, or back out of reach.
##                   The mace is swung through the fan itself, whichever way the fan points.
##                   → the mace's weight carries it round: dizzy for 1.35 s.
##   돌진     CHARGE  red lane across the court (as wide as its body), 0.9 s, then it runs the
##                   lane at 600 px/s. Step sideways. → it cannot stop: heels dug in over the last
##                   steps, it goes over backwards onto its seat at the end of the lane and stays
##                   there 1.6 s (hits land 25 % harder). No lane ends in the court's last strip
##                   (LOW_ROOM): that is where the thumb and the buttons are.
##
## ARRIVAL: it drops out of the sky onto the Director's mark (the mark is its shadow), lands in a
## deep squash, holds a beat, then hoists the mace onto its shoulder. It stands a little further
## down the court than the Director's spot, so the mace has the room overhead for a full raise.
##
## ORDER (learnable, no dice): slam → charge → sweep → slam … It only starts a slam or a sweep
## with the hero in reach; a hero who keeps away for 1.6 s is charged instead.
##
## BELOW HALF HP it roars as soon as it is back on its feet (1.15 s, harmless — a free hit) and
## changes the pattern:
##   slam → the crater SWELLS for 0.6 s (a beating red rim, and the reach of what is coming drawn
##   round it) and then lets go a SHOCKWAVE RING (230 px/s, dies at 0.38 of a court width): back
##   off past the drawn edge — there is time — or dash THROUGH the wave;
##   meanwhile, without resting, the mace is ripped out INTO a sweep (its own full warning) → dizzy.
##   Then a charge. Then again.
##
## LATER CYCLES (stage 12, 21, …; EnemyDB.boss_cycle): every warning is 10 % shorter per cycle
## (never under 0.62 s), recoveries 8 % shorter, and one twist: the slam comes TWICE (the second
## aimed again, with its own warning of at least 0.72 s). From the third cycle the ring is there
## from the start.
##
## HP: the Director gives every boss the same base; this one multiplies it by HP_MUL so that the
## fight lasts long enough to show its whole pattern (a stage is 20–40 s; with the base alone it
## was over in 10).
##
## FAIRNESS: the painted shape is the hit area (the mace head is pulled onto the circle's centre
## and through the fan, the charge only hurts on its lane, the ring's reach is drawn before it
## moves). Touching the body never hurts. Everything is authored in the court's own size
## (Cfg.ARENA, read every time): nothing is aimed or run outside it.
## Its feet keep 190 px from the side walls (the figure is wide: no pose is drawn across a wall);
## a charge stops with its horns ON the wall, never through it.
## Stuns work for a third of their time (base class) and never cancel a warning.

const Clips := preload("res://src/enemies/boss_ogre_clips.gd")

const SLAM := 0
const SWEEP := 1
const CHARGE := 2
const ORDER_1: Array[int] = [SLAM, CHARGE, SWEEP]
const ORDER_2: Array[int] = [SLAM, CHARGE]

const HP_MUL := 1.9               # x the Director's boss HP (see the header)
const STAND_ROOM := 390.0         # px under the top line it arrives at: a full overhead raise fits (figure size)
const HERO_ROOM := 330.0          # ... but never nearer the hero than this when it lands
const WIND_MIN := 0.62            # no warning is ever shorter (bosses: 0.55 is the house minimum)
const ENTER_TIME := 1.1           # from the landing to the mace on its shoulder
const FALL_ABOVE := 420.0         # figure size: its feet start this far above the top line (the whole figure is off screen)
const TELL_TIME := 0.1            # its own red cue pops this long when a warning appears
const BETWEEN := 0.7              # end of a recovery → earliest next warning (it walks meanwhile)
const FAR_WAIT := 1.6             # the hero out of reach this long → a charge
const STOP_DIST := 92.0           # how close it walks (centre to centre)
const STEP_LEN := 40.0            # px per footfall
# Figure sizes (px, not court sizes): how far its feet keep from a SIDE wall, so that its head,
# its back and the mace on its shoulder are never drawn outside the court ...
const SIDE_ROOM := 190.0
const MACE_PAD := 46.0            # the spiked ball's own radius: where it lands, it lands inside the court
const SIT_ROOM := 190.0           # ... and from the wall it sits down facing (legs and mace in front)

const SLAM_R := 112.0
const SLAM_WIND := 1.0
const SLAM_REACH := 150.0         # how far from its feet the mace can come down
const SLAM_NEAR := 24.0           # ... and how near: hugging its legs (or hopping round them) is no shelter
const SLAM_UP := 0.6              # ... and never steeper up the court than this (sin of the angle)
const SLAM_SURE := 76.0           # it starts a slam when the hero is this deep inside the planned circle
const SLAM_DMG := 2.0             # x dmg
const SLAM_KNOCK := 120.0
const SLAM_REC := 1.5             # mace stuck: the punish window
const SLAM_AGAIN := 0.9           # x wind-up for the second slam of a double (later cycles) ...
const SLAM_AGAIN_MIN := 0.72      # ... never shorter than this: it is aimed afresh at a hero who has just dodged
const CHAIN_AT := 0.42            # seconds after a slam at which a chained move starts its warning
const CHAIN_WIND := 1.0           # x wind-up of the sweep a slam chains into (a full warning)

const SWEEP_R := 200.0
const SWEEP_HALF := 60.0
const SWEEP_WIND := 0.85
const SWEEP_RANGE := 176.0
const SWEEP_DMG := 1.4
const SWEEP_KNOCK := 170.0
const SWEEP_REC := 1.35
const SWEEP_UP := 0.6             # like the slam: never aimed steeper up the court (the figure would stand in its own fan)

const CHARGE_WIND := 0.9
const CHARGE_W := 92.0            # the lane is as wide as the body
const CHARGE_SPEED := 600.0       # (the bot's lane model covers 380 – 760 px/s)
const CHARGE_DMG := 1.7
const CHARGE_KNOCK := 150.0
const CHARGE_REC := 1.6
const CHARGE_VULN := 0.25
const CHARGE_PAST := 0.30         # of the court's WIDTH: how far past the hero the lane runs
const CHARGE_MAX := 0.95          # of the court's width: the longest lane
const CHARGE_MIN := 0.28          # ... and the shortest worth running
const RAM_ROOM := 132.0           # figure size: a lane ends with its feet this far from a side wall (it has reared up by then)
const SKID_DIST := 96.0           # ... having dug its heels in over the last px of the lane
const LOW_ROOM := 0.14            # of the court's width: no lane ends lower than this above the bottom wall (the thumb's end, the buttons)
const SIT_AT := 0.16              # share of the recovery at which it lands on its seat

const RING_HOLD := 0.6            # the crater swells this long before the wave leaves it: the ring's warning
const RING_HOLD_MIN := 0.55       # ... never shorter (the house minimum for a boss)
const RING_SPEED := 230.0         # slower than the hero walks
const RING_SPEED_UP := 20.0       # ... + this per cycle
const RING_REACH := 0.38          # of the court's width: where the ring dies. Drawn on the floor from the slam on
const RING_R0 := 14.0             # it starts at the mace head, so the wave is seen leaving
const RING_WIDTH := 30.0
const RING_DMG := 0.8
const RING_KNOCK := 80.0

const ROAR_TIME := 1.15
const ROAR_AT := 0.33             # share of it at which the roar breaks out
const DEATH_TIME := 1.12          # the staged fall (world seconds; the Director's clear beat is 1.5)
const DEATH_THUD := 0.58          # shares of it
const DEATH_BONK := 0.90

var _cyc: int = 1
var _tm: float = 1.0              # this cycle's wind-up scale
var _rm: float = 1.0              # ... and recovery scale
var _p2: bool = false
var _turn: int = 0
var _next_at: float = 0.0
var _far_t: float = 0.0
var _aim: Vector2 = Vector2.RIGHT # sweep / charge direction
var _slam_at: Vector2 = Vector2.ZERO
var _wind: float = 1.0            # the running warning's real length
var _rec: float = 1.0             # the running recovery's length
var _slams: int = 0               # slams landed in this attack
var _chain: int = -1              # what the slam's hit goes straight into: -1 nothing, SLAM, SWEEP
var _lane: float = 0.0
var _ran: float = 0.0
var _rammed: bool = false
var _moving: bool = false
var _walked: float = STEP_LEN * 0.5
var _stride: float = STEP_LEN * 0.5
var _entered: bool = false
var _death_t: float = -1.0
var _bounce: float = 0.0          # px along x it is thrown back off a side wall as it sits down
var _bounced: float = 0.0
var _rings: Array[Dictionary] = []    # its shockwaves still on the floor (they go when it does)
var _fan: float = 0.0             # the sweep's direction as an angle in FIGURE space (+x = the way it faces)
var _sweep_rest: Vector2 = Vector2.ZERO   # world: where the mace comes to rest after a sweep


func setup() -> void:
	radius = 44.0
	body_h = 228.0
	poise = true
	if world != null:
		_cyc = maxi(1, EnemyDB.boss_cycle(world.stage))
		max_hp *= HP_MUL              # (setup runs before the World fills its HP)
		hp = max_hp
		_stand()
	_tm = maxf(0.7, 1.0 - 0.1 * float(_cyc - 1))
	_rm = maxf(0.76, 1.0 - 0.08 * float(_cyc - 1))
	_look_setup()


## The court's real top line (the base's head_line() is that line plus a body's height).
func _top_line() -> float:
	return head_line() - minf(body_h * draw_scale, HEAD_ROOM_MAX) - HEAD_ROOM_PAD


## The Director's spot is close under the top line. It lands further down the court, where the
## raised mace has room overhead — never nearer the hero than HERO_ROOM, never further up.
func _stand() -> void:
	var pl := world.player
	if pl == null:
		return
	position.y = maxf(position.y, minf(_top_line() + STAND_ROOM, pl.position.y - HERO_ROOM))


## The base blinks a whole body red when its warning appears. On a body this size that is a red
## screen: its own cue pops instead (the mace head; the horns for a charge).
func _own_tell() -> void:
	flash = 0.0
	_tell = TELL_TIME


func think(dt: float) -> void:
	_moving = false
	if not _entered:
		_entered = true
		set_state(&"enter")
		_look_land()
		_fx_enter()
	match state:
		&"enter":
			if st >= ENTER_TIME:
				_rest(0.3)
		&"idle":
			_think_idle(dt)
		&"slam_wind", &"sweep_wind", &"charge_wind":
			if state == &"charge_wind" and (_cue(dt, 0.30 * _wind) or _cue(dt, 0.58 * _wind)):
				_fx_stamp()
			# the warning was cancelled from outside (the hero died): never stay frozen in a wind-up
			if telegraphs.is_empty() and st > _wind + 0.4:
				_rest(0.4)
		&"slam_hit":
			if _chain >= 0 and not world.player.dead:
				if st >= CHAIN_AT:
					if _chain == SLAM:
						_start_slam(false)
					else:
						_start_sweep(true)
			else:
				if _cue(dt, 0.45 * _rec) or _cue(dt, 0.70 * _rec):
					_fx_tug(st >= 0.6 * _rec)
				if st >= _rec:
					_rest(BETWEEN)
		&"sweep_hit":
			if st >= _rec:
				_rest(BETWEEN)
		&"charge":
			_think_charge(dt)
		&"sit":
			if _bounced != _bounce:
				# off the wall: it lands on its seat with its legs (and its mace) inside the court
				var to := _bounce * Mx.ease(Mx.E.OUT_CUBIC, clampf(st / (SIT_AT * _rec), 0.0, 1.0))
				position.x += to - _bounced
				_bounced = to
			if _cue(dt, SIT_AT * _rec):
				_fx_sit()
			if st >= _rec:
				_rest(BETWEEN)
		&"roar":
			if _cue(dt, ROAR_AT * ROAR_TIME):
				_fx_roar()
			if st >= ROAR_TIME:
				_rest(0.2)


## True on the tick `st` passes `at`.
func _cue(dt: float, at: float) -> bool:
	return st >= at and st - dt < at


func _rest(gap: float) -> void:
	release_token()
	_far_t = 0.0
	_chain = -1
	if not _p2 and hp <= max_hp * 0.5 and not world.player.dead:
		_start_roar()             # the phase change waits for nothing but its own recovery
		return
	_next_at = G.t + gap * (0.75 if _p2 else 1.0)
	set_state(&"idle")


func _think_idle(dt: float) -> void:
	var d := _approach(dt)
	if G.t < _next_at or world.player.dead:
		return
	if not _p2 and hp <= max_hp * 0.5:
		_start_roar()
		return
	var order: Array[int] = ORDER_2 if _p2 else ORDER_1
	var turn: int = order[_turn % order.size()]
	var lane := _lane_len(_dir_to_player())
	var lane_ok := lane >= CHARGE_MIN * Cfg.ARENA.size.x
	var ok := false
	match turn:
		SLAM:
			ok = _slam_point().distance_to(world.player.position) <= SLAM_SURE
		SWEEP:
			ok = d <= SWEEP_RANGE
		CHARGE:
			if not lane_ok:
				_turn += 1                # the wall is too close behind the hero: no room to run
				return
			ok = true
	if not ok:
		# the hero keeps out of reach: after a while it comes for him (the turn stays what it was)
		_far_t += dt
		if _far_t < FAR_WAIT:
			return
		if not lane_ok:
			_turn += 1                    # no room to run at him either: on to its next move, never a stall
			_far_t = 0.0
			return
		turn = CHARGE
	else:
		_turn += 1
	if not want_token():
		return
	_far_t = 0.0
	match turn:
		SLAM:
			_slams = 0
			_start_slam(true)
		SWEEP:
			_start_sweep(false)
		CHARGE:
			_start_charge(lane)


## Walk straight at the hero, heavily. Returns the distance to him.
func _approach(dt: float) -> float:
	var v := to_player()
	var d := v.length()
	var a := Cfg.ARENA
	var lo := a.position.x + SIDE_ROOM
	var hi := a.end.x - SIDE_ROOM
	var from := position
	var sp := move_speed() * (1.25 if _p2 else 1.0)
	if d > STOP_DIST and not world.player.dead:
		position += v / d * minf(d - STOP_DIST, sp * dt)
	# never further toward a side wall than it is; if it stands too near one, it shuffles back in
	position.x = clampf(position.x, minf(lo, from.x), maxf(hi, from.x))
	position.x = move_toward(position.x, clampf(position.x, lo, hi), sp * dt)
	var adv := from.distance_to(position)
	_moving = adv > 0.2
	if _moving:
		_walked += adv
		_stride += adv
		if _stride >= STEP_LEN:
			_stride -= STEP_LEN
			_fx_step()
	face_player()
	return d


func _dir_to_player() -> Vector2:
	var v := to_player()
	return v.normalized() if v.length() > 2.0 else Vector2(float(facing), 0.0)


# --- 내려찍기 -------------------------------------------------------------------------------------------------

## Where the mace would come down right now: on the hero if he is in reach, else as far toward
## him as the arm goes. Never steep up the court (the figure would hide its own strike), never
## outside the court.
func _slam_point() -> Vector2:
	var v := to_player()
	var d := v.length()
	var dir := v / d if d > 2.0 else Vector2(float(facing), 0.0)
	if dir.y < -SLAM_UP:
		var sx := signf(dir.x) if absf(dir.x) > 0.02 else float(facing)
		dir = Vector2(sx * sqrt(1.0 - SLAM_UP * SLAM_UP), -SLAM_UP)
	var c := position + dir * clampf(d, SLAM_NEAR, SLAM_REACH)
	return Mx.clamp_to_rect(c, Cfg.ARENA, MACE_PAD)


func _start_slam(first: bool) -> void:
	face_player()
	_slam_at = _slam_point()
	var w := maxf(SLAM_WIND * _tm, WIND_MIN)
	if not first:
		w = maxf(w * SLAM_AGAIN, SLAM_AGAIN_MIN)
	var t := warn_circle(_slam_at, SLAM_R, w, dmg * SLAM_DMG, {"heavy": true, "knock": SLAM_KNOCK, "then": _slammed})
	_wind = t.dur
	_own_tell()
	set_state(&"slam_wind")
	_look_aim(_slam_at)
	_fx_windup()


## The circle fired (hit or miss). The mace is in the floor now.
func _slammed(landed: bool) -> void:
	_slams += 1
	_chain = -1
	if _cyc >= 2 and _slams < 2:
		_chain = SLAM
	elif _p2:
		_chain = SWEEP
	var ring := (_p2 or _cyc >= 3) and (_chain != SLAM or (_p2 and _cyc >= 3))
	if ring:
		_ring_start()
	_rec = SLAM_REC * _rm
	set_state(&"slam_hit")
	_look_land()
	_fx_slam(landed, ring)


## The shockwave. It does not leave at once: the crater swells first (RING_HOLD), and the floor
## shows how far the wave will go. The World's ring is started "inside" the mace head (r < 0: it
## hurts nobody and is not drawn until it comes out), so the bot sees it from the same moment the
## player sees the warning, and it comes out on the exact tick the warning ends.
func _ring_start() -> void:
	for i in range(_rings.size() - 1, -1, -1):
		if bool(_rings[i].done) or float(_rings[i].r) >= float(_rings[i].r_max):
			_rings.remove_at(i)
	var sp := RING_SPEED + RING_SPEED_UP * float(_cyc - 1)
	var hold := maxf(RING_HOLD * _tm, RING_HOLD_MIN)
	var ring := world.hazard_ring(_slam_at, sp, RING_REACH * Cfg.ARENA.size.x, dmg * RING_DMG,
			{"r0": RING_R0 - sp * hold, "width": RING_WIDTH, "knock": RING_KNOCK})
	_rings.append(ring)
	_fx_ring_warn(ring, hold)


# --- 휩쓸기 ---------------------------------------------------------------------------------------------------

func _start_sweep(chained: bool) -> void:
	face_player()
	_aim = _dir_to_player()
	if _aim.y < -SWEEP_UP:
		var sx := signf(_aim.x) if absf(_aim.x) > 0.02 else float(facing)
		_aim = Vector2(sx * sqrt(1.0 - SWEEP_UP * SWEEP_UP), -SWEEP_UP)
	_fan = atan2(_aim.y, _aim.x * float(facing))
	var w := maxf(SWEEP_WIND * _tm * (CHAIN_WIND if chained else 1.0), WIND_MIN)
	var t := warn_sector(position, SWEEP_R, _aim, SWEEP_HALF, w, dmg * SWEEP_DMG, {"heavy": true, "knock": SWEEP_KNOCK, "then": _swept})
	_wind = t.dur
	_own_tell()
	set_state(&"sweep_wind")
	_fx_windup()


func _swept(landed: bool) -> void:
	_rec = SWEEP_REC * _rm
	set_state(&"sweep_hit")
	# where the mace comes to rest: on the floor behind it (never outside the court)
	_sweep_rest = Mx.clamp_to_rect(position + Vector2(-float(facing) * 104.0, 6.0), Cfg.ARENA, MACE_PAD)
	_look_land()
	_fx_sweep(landed)


# --- 돌진 -----------------------------------------------------------------------------------------------------

## The part of the court its feet may run in: the court minus its own body, under the head line.
func _room() -> Rect2:
	var a := Cfg.ARENA.grow(-(Cfg.ARENA_PAD + radius * 0.5))
	var top := minf(maxf(a.position.y, head_line()), position.y)
	return Rect2(a.position.x, top, a.size.x, a.end.y - top)


## How long a lane from its feet along `dir` may be: a little past the hero, never through a wall.
func _lane_len(dir: Vector2) -> float:
	var r := _room()
	var court := Cfg.ARENA
	var reach := INF
	# toward a side wall it stops with room for its horns; down the court it stops short of the last strip
	if dir.x > 0.001:
		reach = minf(reach, (maxf(court.end.x - RAM_ROOM, position.x) - position.x) / dir.x)
	elif dir.x < -0.001:
		reach = minf(reach, (minf(court.position.x + RAM_ROOM, position.x) - position.x) / dir.x)
	if dir.y > 0.001:
		reach = minf(reach, (maxf(r.end.y - LOW_ROOM * court.size.x, position.y) - position.y) / dir.y)
	elif dir.y < -0.001:
		reach = minf(reach, (r.position.y - position.y) / dir.y)
	var wide := Cfg.ARENA.size.x
	return maxf(0.0, minf(minf(reach, dist_to_player() + CHARGE_PAST * wide), CHARGE_MAX * wide))


func _start_charge(lane: float) -> void:
	_aim = _dir_to_player()
	_lane = lane
	if absf(_aim.x) > 0.12:
		facing = 1 if _aim.x > 0.0 else -1
	var w := maxf(CHARGE_WIND * _tm, WIND_MIN)
	var t := warn_strip(position, _aim, _lane, CHARGE_W, w, dmg * CHARGE_DMG, {"heavy": true, "knock": CHARGE_KNOCK, "on_fire": _launch})
	_wind = t.dur
	_own_tell()
	set_state(&"charge_wind")
	_fx_windup()


## The lane fired: the body IS the attack now, and only on the lane.
func _launch(_t: Telegraph) -> void:
	_ran = 0.0
	_rammed = false
	set_state(&"charge")
	_fx_launch()


func _think_charge(dt: float) -> void:
	var sp := CHARGE_SPEED * clampf(0.5 + st * 5.0, 0.5, 1.0)
	var adv := minf(sp * dt, _lane - _ran)
	var a := position
	var b := a + _aim * adv
	position = b
	_ran += adv
	_walked += adv
	_moving = true
	var pl := world.player
	if not _rammed and not pl.dead and Mx.seg_dist(pl.position, a, b) <= CHARGE_W * 0.5 + Cfg.PLAYER_RADIUS * 0.5:
		_rammed = true
		# thrown sideways, out of the lane
		var side := _aim.orthogonal()
		if side.dot(pl.position - position) < 0.0:
			side = -side
		world.hurt_player(dmg * CHARGE_DMG, pl.position - (side * 0.8 + _aim * 0.6).normalized() * 30.0, CHARGE_KNOCK, true)
	_stride += adv
	if _stride >= 110.0:
		_stride = 0.0
		_fx_run_step()
	if _lane - _ran < SKID_DIST and _lane - _ran + adv >= SKID_DIST:
		_fx_skid()
	if _ran >= _lane - 0.5:
		_rec = CHARGE_REC * _rm
		add_vuln(&"down", CHARGE_VULN, _rec)
		var court := Cfg.ARENA
		_bounce = clampf(position.x, court.position.x + (SIT_ROOM if facing < 0 else SIDE_ROOM),
				court.end.x - (SIT_ROOM if facing > 0 else SIDE_ROOM)) - position.x
		_bounced = 0.0
		set_state(&"sit")
		_look_aim(position + Vector2(float(facing) * 96.0, 10.0))
		_fx_stop()


# --- 포효, death ------------------------------------------------------------------------------------------------

func _start_roar() -> void:
	_p2 = true
	_turn = 0
	face_player()
	set_state(&"roar")
	_fx_roar_in()


func apply_hit(h: Hit) -> void:
	super.apply_hit(h)
	if h.src != &"dot" and not dead:
		_look_hurt(h)


## The base would swell the body and pop it within 0.15 s. A boss falls first: tick() stages the
## fall (DEATH_TIME) and only then hands the body to the World to pop.
func on_death(_h: Hit) -> void:
	for ring in _rings:
		ring.done = true          # its shockwaves die with it
		ring.r = ring.r_max
	_rings.clear()
	dying_t = -1.0
	_death_t = 0.0
	stun_t = 0.0
	stagger_t = 0.0
	push = Vector2.ZERO
	set_state(&"death")
	_look_fall()


func tick(dt: float) -> void:
	if _death_t < 0.0:
		super.tick(dt)
		_look_tick(dt)
		return
	var before := _death_t
	_death_t += dt
	st += dt
	if before < DEATH_THUD * DEATH_TIME and _death_t >= DEATH_THUD * DEATH_TIME:
		_fx_thud()
	if before < DEATH_BONK * DEATH_TIME and _death_t >= DEATH_BONK * DEATH_TIME:
		_fx_bonk()
	tick_body(dt)
	_look_tick(dt)
	if _death_t >= DEATH_TIME:
		_fx_gone()
		dying_t = 0.15            # the World pops what is left on this same tick (Feel.enemy_burst)
	queue_redraw()


# ======== LOOK ========
# A white-filled ink drawing built from Kit shapes: a pear of a body, a big head sunk into it with
# two horns and an underbite with tusks, stubby legs, rubber-hose arms and the spiked mace — the
# only thing on it that ever turns red (and the horns, while it charges).
# Motion: key poses in boss_ogre_clips.gd, sampled every world tick (_look_tick) and passed
# through the Rig's springs, so the head, the arms and the mace drag and overshoot by themselves.
# The logic above only calls _look_* and _fx_*.

# pose channels (see boss_ogre_clips.gd)
const C_LEAN := Rig.TORSO
const C_CURL := Rig.SPINE
const C_HEAD := Rig.HEAD
const C_HEAD_SQ := Rig.HEAD_SQ
const C_JAW := Rig.BOW_AF
const C_ARM := Rig.ARM_F
const C_ELBOW := Rig.ELBOW_F
const C_MACE := Rig.WEAPON_F
const C_ARM_B := Rig.ARM_B
const C_ELBOW_B := Rig.ELBOW_B
const C_GRIP := Rig.BOW_AB
const C_REACH := Rig.STR_AF
const C_AIM := Rig.STR_LF
const C_BEHIND := Rig.HIPS
const C_FOOT_F := Rig.LEG_F
const C_LIFT_F := Rig.KNEE_F
const C_FOOT_B := Rig.LEG_B
const C_LIFT_B := Rig.KNEE_B
const C_X := Rig.ROOT_X
const C_Y := Rig.ROOT_Y
const C_HOP := Rig.AIR
const C_ROT := Rig.ROT
const C_SQ := Rig.SQUASH
const C_SMEAR := Rig.SMEAR

# figure metrics (px, figure space: origin at the feet, +x = facing, y down)
const HIP_H := 44.0
const BELLY_DROP := 14.0          # the belly hangs below the hip line
const BODY_W := 66.0              # half width
const BODY_HT := 140.0
const HEAD_W := 46.0
const HEAD_HT := 72.0
const FOOT_X := 28.0
const LEG_W := 36.0
const UPPER := 48.0
const FORE := 46.0
const ARM_W := 30.0
const HAND_R := 17.5
const SHAFT := 104.0
const SHAFT_W := 13.0
const BUTT := 20.0
const BALL_R := 30.0
const SPIKE := 15.0
const SPIKES := 8
const HOSE_N := 10
const SW_N := 16                  # points of a smear / a swoosh
const FAN_SWING := 149.0          # the mace head goes round the feet at this radius: its spikes reach the fan's rim
const FAN_USE := 0.72             # ... through this share of the fan's angle (the ball itself fills the rest)
const FAN_FROM := 0.91            # share of the sweep's warning at which the swing starts (the clip's hold ends)
const FAN_LET_GO := 0.12          # share of its recovery at which the mace has left the floor again
const BLEND_IN := 0.1             # a new move starts from the pose the last one was drawn in
const CEIL_PAD := 8.0             # the mace stays this far under the court's top edge
const LIE_HEAD := Vector2(-171.0, -100.0)     # figure space: its face, once it lies on its back
const LIE_MID := -110.0           # ... and the middle of the lying body

# faces (the Kit's moods, plus two of its own)
const F_WIDE := 10
const F_DIZZY := 11

static var BODY: PackedVector2Array = Kit.round_shape(0.36, 2.3, 2.7)
static var SKULL: PackedVector2Array = Kit.round_shape(0.4, 2.5, 3.6)
static var _hb: PackedVector2Array = PackedVector2Array()        # scratch: one hose / horn / smear at a time

var _tp := Rig.new_pose()         # target pose: the clip (or the idle / walk built in code)
var _sp := Rig.new_pose()         # shown pose: the target plus what the springs still owe it
var _from := Rig.new_pose()       # the target when the state last changed (blend-in)
var _mo := Rig.Motion.new()
var _blend: float = 0.0
var _aim_fig: Vector2 = Vector2(120.0, 0.0)   # figure space: where the mace head comes down
var _ouch: float = 0.0            # 0..1.6 a hit's flinch, running out
var _ouch_way: float = -1.0
var _lie: float = 0.0             # a lying body is slid this far along x so it stays on the court
var _slide: float = 0.0           # ... how much of that the figure has slid so far
var _ceil: float = -100000.0      # figure space: the court's top line. The mace is never drawn above it
var _floor: float = 100000.0      # ... its bottom edge and its side walls (smears are kept inside them)
var _lo: float = -100000.0
var _hi: float = 100000.0
var _tell: float = 0.0            # > 0: a warning has just appeared, its red cue pops
var _fan_s: float = -1.0          # 0..1 through the sweep's swing (−1 = not swinging), this tick and the one before
var _fs_prev: float = -1.0
var _posed: bool = false          # dev: posed by hand (sheet_pose), not by a fight
var _m_now: Vector2 = Vector2.ZERO            # mace head, this tick and the one before (the smear)
var _m_prev: Vector2 = Vector2.ZERO
var _smear: bool = false

# solved figure (figure space), filled by _solve()
var _hip: Vector2
var _hp_f: Vector2
var _hp_b: Vector2
var _ft_f: Vector2
var _ft_b: Vector2
var _toe: Vector2                 # which way a foot points
var _b_base: Vector2
var _b_rot: float = 0.0
var _b_c: float = 1.0
var _b_s: float = 0.0
var _b_w: float = 1.0
var _b_h: float = 1.0
var _b_bend: float = 0.0
var _b_sq: Vector2 = Vector2.ONE
var _lw: float = Rig.LW
var _neck: Vector2
var _h_rot: float = 0.0
var _sh_f: Vector2
var _sh_b: Vector2
var _el_f: Vector2
var _ha_f: Vector2
var _el_b: Vector2
var _ha_b: Vector2
var _m_dir: Vector2 = Vector2.UP
var _m_head: Vector2


func _look_setup() -> void:
	body_col = Pal.ENEMY
	_mo.gain = 0.85
	if _hb.size() < SW_N:
		_hb.resize(SW_N)
	Rig.copy(_tp, Clips.ENTER[0].pose)
	Rig.copy(_sp, _tp)
	Rig.copy(_from, _tp)


func set_state(s: StringName) -> void:
	Rig.copy(_from, _tp)
	_blend = BLEND_IN
	super.set_state(s)


## The mace will come down on this world point.
func _look_aim(at: Vector2) -> void:
	var v := at - position
	_aim_fig = Vector2(v.x * float(facing), v.y)


## A strike has just landed (called on the tick the warning fires): show its last drawing NOW,
## not a blend toward it — the mace is on the painted spot on the very frame the area flashes.
func _look_land() -> void:
	_blend = 0.0
	_look_tick(0.0)


func _look_hurt(h: Hit) -> void:
	var big := h.feel == &"heavy" or h.feel == &"blade_heavy" or h.feel == &"skill" or h.feel == &"blast" or h.crit
	_ouch = minf(_ouch + (1.0 if big else 0.55), 1.6)
	var d := h.dir if h.dir != Vector2.ZERO else position - h.origin
	_ouch_way = -1.0 if d.x * float(facing) <= 0.0 else 1.0


## It falls on its back: slide the fall along x if it would otherwise lie across the court's edge.
func _look_fall() -> void:
	var a := Cfg.ARENA
	var back := position.x - float(facing) * (body_h + 14.0)       # where the horns will come to rest
	var over := 0.0
	if back < a.position.x + 10.0:
		over = a.position.x + 10.0 - back
	elif back > a.end.x - 10.0:
		over = a.end.x - 10.0 - back
	_lie = over * float(facing)
	_aim_fig = LIE_HEAD + Vector2(0.0, BALL_R * 0.85)          # where its own mace will come down


## 0..1 through a warning that ends in the mace (0 outside one): how full of red its head is.
func _heat() -> float:
	if state == &"slam_wind" or state == &"sweep_wind":
		return clampf(st / maxf(_wind, 0.01), 0.0, 1.0)
	return 0.0


## The horns are red from the charge's warning until the lane has been run.
func _horns_hot() -> bool:
	return state == &"charge_wind" or state == &"charge"


## Once per world tick: the pose for this instant.
func _look_tick(dt: float) -> void:
	if not _posed:
		var court := Cfg.ARENA
		var sc := maxf(draw_scale, 0.01)
		# (falling in, it comes from above the top line)
		_ceil = -100000.0 if state == &"spawn" else (_top_line() + CEIL_PAD - position.y) / sc
		_floor = (court.end.y - position.y) / sc
		var wl := (court.position.x - position.x) / sc
		var wr := (court.end.x - position.x) / sc
		_lo = wl if facing > 0 else -wr
		_hi = wr if facing > 0 else -wl
	if _tell > 0.0:
		_tell -= dt
	var fs_was := _fan_s
	_pose_target()
	if st < _blend and _blend > 0.0:
		Rig.blend(_tp, _from, _tp, Mx.ease(Mx.E.OUT_CUBIC, st / _blend))
	if _ouch > 0.0:
		# struck: the head snaps away from the blow and the belly gives; the springs do the rest
		var k := _ouch
		_tp[C_HEAD] += 15.0 * k * _ouch_way
		_tp[C_LEAN] += 6.0 * k * _ouch_way
		_tp[C_SQ] -= 0.05 * k
		_tp[C_JAW] = maxf(_tp[C_JAW], minf(k, 1.0) * 0.5)
		_ouch = maxf(0.0, _ouch - dt * 5.5)
	Rig.follow(_mo, _tp, _sp, dt)
	_solve(squash)
	if dt > 0.0:
		_m_prev = _m_now
		_fs_prev = fs_was
	_m_now = _m_head
	if state == &"sweep_wind" or state == &"sweep_hit":
		_smear = _fs_prev >= 0.0 and _fan_s > _fs_prev + 0.03       # the swing: its path through the fan
	else:
		_smear = _sp[C_SMEAR] > 0.5 and _m_prev.distance_squared_to(_m_now) > 34.0 * 34.0


## How high its feet start the fall: the whole figure is above the top line.
func _fall_h() -> float:
	return maxf(position.y - _top_line(), 0.0) + FALL_ABOVE


## 0..1 through the fall (the last beat of the base's spawn; before that there is only its mark).
func _fall_u() -> float:
	return clampf((st / SPAWN_TIME - POP_FROM) / (1.0 - POP_FROM), 0.0, 1.0)


## The mark on the floor stays while it falls onto it (the base takes it away when a body sprouts).
func spawn_mark() -> float:
	if state == &"spawn" and spawn_delay <= 0.0 and not preview and st / SPAWN_TIME >= POP_FROM:
		return 1.0
	return super.spawn_mark()


## Where the mace head is `s` (0..1) of the way through the sweep: on the floor, going round the
## feet from one edge of the painted fan to the other (figure space).
func _fan_point(s: float) -> Vector2:
	var half := deg_to_rad(SWEEP_HALF) * FAN_USE
	var a := _fan - half + 2.0 * half * s
	return Vector2(cos(a), sin(a)) * FAN_SWING


## The sweep's strike, `w` = how firmly the head is held on its path: the swing is IN the fan,
## whichever way the fan points (the arm follows the mace).
func _fan_pose(w: float) -> void:
	_aim_fig = _fan_point(_fan_s)
	_tp[C_AIM] = maxf(_tp[C_AIM], w)
	if w > 0.5:
		_tp[C_BEHIND] = 1.0 if _aim_fig.y < -30.0 else 0.0     # on the far side of its feet = behind it


## Fill `_tp` from the state and its clock. Wind-ups run on the share of the warning, so the
## strike is the same drawing whatever the warning's length.
func _pose_target() -> void:
	var tt := G.rt if preview else G.t
	_fan_s = -1.0
	if _death_t >= 0.0:
		Rig.sample(Clips.DEATH, _death_t / DEATH_TIME, _tp)
		_slide = _lie * Mx.ease(Mx.E.IN_OUT_QUAD, clampf(_death_t / (DEATH_THUD * DEATH_TIME), 0.0, 1.0))
		return
	if state == &"spawn" and not preview:
		# out of the sky, stretched, the mace trailing above it
		Rig.copy(_tp, Clips.FALL)
		var v := _fall_u()
		_tp[C_HOP] = _fall_h() * (1.0 - v * v)
		return
	if not _entered and not preview:
		Rig.sample(Clips.ENTER, 0.0, _tp)             # the tick it touches down, before it first thinks
		return
	match state:
		&"spawn":
			Rig.sample(Clips.ENTER, 0.0, _tp)
		&"enter":
			Rig.sample(Clips.ENTER, st / ENTER_TIME, _tp)
		&"slam_wind":
			var u := st / _wind
			Rig.sample(Clips.SLAM_WIND, u, _tp)
			# held high: the strain shows
			var sh := sin(st * 52.0) * clampf((u - 0.4) / 0.3, 0.0, 1.0) * (1.0 if u < 0.9 else 0.0)
			_tp[C_ARM] += sh * 3.2
			_tp[C_MACE] -= sh * 4.6
			_tp[C_LEAN] += sh * 0.8
			_tp[C_HEAD] -= sh * 1.6
		&"slam_hit":
			Rig.sample(Clips.SLAM_HIT, st / _rec, _tp)
		&"sweep_wind":
			var u2 := st / _wind
			Rig.sample(Clips.SWEEP_WIND, u2, _tp)
			var sh2 := sin(st * 52.0) * clampf((u2 - 0.45) / 0.3, 0.0, 1.0) * (1.0 if u2 < 0.91 else 0.0)
			_tp[C_ARM] += sh2 * 2.0
			_tp[C_MACE] += sh2 * 3.0
			var k2 := clampf((u2 - FAN_FROM) / (1.0 - FAN_FROM), 0.0, 1.0)
			if k2 > 0.0:
				_fan_s = k2 * k2
				_fan_pose(minf(k2 * 3.0, 1.0))
		&"sweep_hit":
			var u3 := st / _rec
			Rig.sample(Clips.SWEEP_HIT, u3, _tp)
			if u3 < FAN_LET_GO:
				_fan_s = 1.0              # the far edge of the fan on the frame it fires, then up and over
				_fan_pose(1.0 - smoothstep(0.03, FAN_LET_GO, u3))
			else:
				_look_aim(_sweep_rest)
			# seeing stars: the whole body swims over the planted mace
			var env := clampf((u3 - 0.2) / 0.08, 0.0, 1.0) * clampf((0.8 - u3) / 0.08, 0.0, 1.0)
			_tp[C_ROT] += sin(st * 6.4) * 5.0 * env
			_tp[C_X] += sin(st * 6.4 + 1.2) * 7.0 * env
			_tp[C_HEAD] += sin(st * 4.9) * 12.0 * env
			_tp[C_Y] += (1.0 - cos(st * 12.8)) * 2.0 * env
		&"charge_wind":
			Rig.sample(Clips.CHARGE_WIND, st / _wind, _tp)
		&"charge":
			_pose_run()
		&"sit":
			var u4 := st / _rec
			Rig.sample(Clips.SIT, u4, _tp)
			var env2 := clampf((u4 - 0.3) / 0.06, 0.0, 1.0) * clampf((0.72 - u4) / 0.06, 0.0, 1.0)
			_tp[C_HEAD] += sin(st * 5.2) * 13.0 * env2
			_tp[C_LEAN] += sin(st * 2.6) * 4.0 * env2
		&"roar":
			var u5 := st / ROAR_TIME
			Rig.sample(Clips.ROAR, u5, _tp)
			if u5 > ROAR_AT and u5 < 0.82:
				var rr := sin(st * 60.0)
				_tp[C_HEAD] += rr * 2.4
				_tp[C_SQ] += rr * 0.014
				_tp[C_ARM] += rr * 1.8
				_tp[C_ARM_B] -= rr * 1.8
		_:
			if stun_t > 0.0:
				_aim_fig = Vector2(104.0, 6.0)        # the mace head drops to the floor in front of it
				Rig.copy(_tp, Clips.STUN)
				_tp[C_HEAD] += sin(tt * 4.0) * 5.0
			elif _moving:
				_pose_walk()
			else:
				_pose_idle(tt)


## Standing: never a frozen frame. The belly breathes, the weight shifts, the mace rides the shoulder.
func _pose_idle(tt: float) -> void:
	Rig.copy(_tp, Clips.STAND)
	var ph := float(seed_id % 628) * 0.01
	var br := sin(tt * 2.3 + ph)
	var late := sin(tt * 2.3 + ph - 0.9)
	var sway := sin(tt * 0.9 + ph)
	_tp[C_SQ] += br * 0.022
	_tp[C_Y] += 2.0 - br * 2.0
	_tp[C_LEAN] += sway * 1.6
	_tp[C_X] += sway * 3.0
	_tp[C_HEAD] += -br * 2.0 + sin(tt * 0.53 + ph) * 3.0
	_tp[C_ARM] += late * 2.0
	_tp[C_MACE] += late * 3.0
	_tp[C_ARM_B] += late * 4.0 - sway * 3.0
	_tp[C_ELBOW_B] += 3.0 + late * 3.0


## The walk: a waddle. Each foot is lifted, carried and set down flat — the body drops onto it
## (the footfall is where the logic puts the dust and the thump).
func _pose_walk() -> void:
	Rig.copy(_tp, Clips.STAND)
	var ph := _walked * (PI / STEP_LEN)
	var s := sin(ph)
	var c := cos(ph)
	_tp[C_FOOT_F] += s * 20.0
	_tp[C_LIFT_F] += maxf(c, 0.0) * 17.0
	_tp[C_FOOT_B] -= s * 20.0
	_tp[C_LIFT_B] += maxf(-c, 0.0) * 17.0
	var down := absf(s)                      # 1 on a footfall
	_tp[C_Y] += 9.0 * down * down - 5.0
	_tp[C_SQ] -= 0.06 * down * down * down - 0.02
	_tp[C_ROT] += c * 3.2
	_tp[C_X] += c * 5.0
	_tp[C_LEAN] += 7.0 + down * 2.0
	_tp[C_HEAD] += -3.0 + down * 6.0
	_tp[C_ARM_B] += s * 26.0
	_tp[C_ELBOW_B] += 14.0
	_tp[C_ARM] += -c * 3.0
	_tp[C_MACE] += down * 5.0


## The charge: a scramble. Horns down, legs a wheel, the mace bouncing behind.
func _pose_run() -> void:
	Rig.copy(_tp, Clips.RUN)
	var ph := _walked * (PI / 78.0)
	var s := sin(ph)
	var c := cos(ph)
	_tp[C_FOOT_F] += s * 40.0 - 6.0
	_tp[C_LIFT_F] += maxf(c, 0.0) * 30.0
	_tp[C_FOOT_B] -= s * 40.0 + 6.0
	_tp[C_LIFT_B] += maxf(-c, 0.0) * 30.0
	var down := absf(s)
	_tp[C_Y] += 10.0 * down - 4.0
	_tp[C_SQ] += 0.06 - 0.1 * down * down
	_tp[C_LEAN] += down * 4.0
	_tp[C_HEAD] += down * 5.0
	_tp[C_ARM_B] += s * 46.0
	_tp[C_MACE] += c * 12.0
	_tp[C_ARM] += c * 8.0
	# the lane is running out: heels in, rearing up (its horns are off the wall before it gets there)
	var left := _lane - _ran
	if state == &"charge" and left < SKID_DIST:
		Rig.blend(_tp, _tp, Clips.SKID, smoothstep(0.0, 1.0, 1.0 - left / SKID_DIST))


static func _dirv(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), cos(a))


## The elbow of a two-bone arm from `a` to `b`: the bend that points back (or, failing that, down).
## When `b` is out of reach the arm simply straightens — the hose stretches.
static func _elbow(a: Vector2, b: Vector2, l1: float, l2: float) -> Vector2:
	var d := b - a
	var dist := d.length()
	if dist < 0.001:
		return a + Vector2(0.0, l1)
	var n := d / dist
	if dist >= l1 + l2:
		return a + d * (l1 / (l1 + l2))
	var along := clampf((dist * dist + l1 * l1 - l2 * l2) / (2.0 * dist), -l1, l1)
	var off := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var side := Vector2(-n.y, n.x)
	if side.y * 0.35 - side.x < 0.0:
		side = -side
	return a + n * along + side * off


func _place(x: float, y: float, cr: float, sr: float, sv: Vector2, off: Vector2) -> Vector2:
	return Vector2((x * cr - y * sr) * sv.x, (x * sr + y * cr) * sv.y) + off


## A point of the body blob in its unit coords — the same mapping Kit.blob uses, known before it
## is drawn (the back arm hangs from it and is drawn first).
func _bp(ux: float, uy: float) -> Vector2:
	var x := ux * _b_w + _b_bend * uy * uy
	var y := -_lw * 0.5 + uy * _b_h
	return _b_base + Vector2(x * _b_c - y * _b_s, x * _b_s + y * _b_c)


## Forward kinematics: the shown pose → joints in figure space. `sv` = the squash the body is
## drawn with (Actor.squash on a tick, Kit.sq in the draw).
func _solve(sv: Vector2) -> void:
	var p := _sp
	var lw := Rig.LW / maxf(draw_scale, 0.01)
	_lw = lw
	var rot := deg_to_rad(p[C_ROT])
	var cr := cos(rot)
	var sr := sin(rot)
	var off := Vector2(_slide, -p[C_HOP])
	var hx := p[C_X]
	var hy := -HIP_H + p[C_Y]
	_hip = _place(hx, hy, cr, sr, sv, off)
	_hp_f = _place(hx + 20.0, hy + 2.0, cr, sr, sv, off)
	_hp_b = _place(hx - 22.0, hy + 2.0, cr, sr, sv, off)
	_ft_f = _place(FOOT_X + p[C_FOOT_F], -10.0 - p[C_LIFT_F], cr, sr, sv, off)
	_ft_b = _place(-FOOT_X + p[C_FOOT_B], -10.0 - p[C_LIFT_B], cr, sr, sv, off)
	_toe = Vector2(cr, sr)
	# the body: a blob standing on the bottom of the belly, tilted about it
	_b_sq = Kit.stretch(p[C_SQ])
	_b_base = _place(hx, minf(hy + BELLY_DROP, 4.0), cr, sr, sv, off)
	_b_rot = rot + deg_to_rad(p[C_LEAN])
	_b_c = cos(_b_rot)
	_b_s = sin(_b_rot)
	_b_w = maxf(BODY_W * sv.x * _b_sq.x - lw * 0.5, 1.0)
	_b_h = maxf(BODY_HT * sv.y * _b_sq.y - lw, 1.0)
	_b_bend = p[C_CURL]
	_neck = _bp(0.2, -0.75)
	_h_rot = _b_rot + deg_to_rad(p[C_HEAD])
	_sh_f = _bp(0.5, -0.78)
	_sh_b = _bp(-0.58, -0.76)
	# the mace arm
	var reach := 1.0 + p[C_REACH]
	var af := p[C_ARM] - p[C_ROT]          # (arm angles turn the other way round from `rot`)
	var ff := af + p[C_ELBOW]
	_el_f = _sh_f + _dirv(af) * (UPPER * reach)
	_ha_f = _el_f + _dirv(ff) * (FORE * reach)
	_m_dir = _dirv(ff + p[C_MACE])
	_m_head = _ha_f + _m_dir * SHAFT
	var k := clampf(p[C_AIM], 0.0, 1.0)
	if k > 0.001:
		# the head goes to the aim point and rests on the floor there; the hand follows the shaft
		var want := Vector2(_aim_fig.x + _slide, _aim_fig.y - BALL_R * 0.85)
		var head := _m_head.lerp(want, k)
		var rest := _sh_f + Vector2(4.0, 30.0)          # the hand stays as near its shoulder as the shaft lets it
		var d := rest - head
		var back := d.normalized() if d.length_squared() > 1.0 else Vector2.UP
		_ha_f = _ha_f.lerp(head + back * SHAFT, k)
		d = head - _ha_f
		_m_dir = d.normalized() if d.length_squared() > 1.0 else -back
		_m_head = _ha_f + _m_dir * SHAFT
		_el_f = _el_f.lerp(_elbow(_sh_f, _ha_f, UPPER, FORE), k)
	# The side walls are walls: a mace swung far out next to one is held steeper instead.
	var pad := BALL_R + SPIKE
	if _m_head.x < _lo + pad or _m_head.x > _hi - pad:
		var wx := clampf(clampf(_m_head.x, _lo + pad, maxf(_hi - pad, _lo + pad)) - _ha_f.x, -SHAFT, SHAFT)
		var wy := sqrt(maxf(SHAFT * SHAFT - wx * wx, 0.0)) * (1.0 if _m_dir.y >= 0.0 else -1.0)
		_m_dir = Vector2(wx, wy) / SHAFT
		_m_head = _ha_f + _m_dir * SHAFT
	# The court's top edge is a ceiling: a mace raised right under it is held lower and further
	# back instead (cocked behind the head), so it never pokes out of the court.
	var top := _ceil + BALL_R + SPIKE
	if _m_head.y < top:
		var hand_top := _ceil + 22.0
		if _ha_f.y < hand_top:
			_ha_f.y = hand_top
			_el_f = _elbow(_sh_f, _ha_f, UPPER, FORE)
		var dy := clampf(top - _ha_f.y, -SHAFT, SHAFT)
		var dx := sqrt(maxf(SHAFT * SHAFT - dy * dy, 0.0)) * (1.0 if _m_dir.x > 0.3 else -1.0)
		_m_dir = Vector2(dx, dy) / SHAFT
		_m_head = _ha_f + _m_dir * SHAFT
	# the other arm
	var ab := p[C_ARM_B] - p[C_ROT]
	_el_b = _sh_b + _dirv(ab) * UPPER
	_ha_b = _el_b + _dirv(ab + p[C_ELBOW_B]) * FORE
	var g := clampf(p[C_GRIP], 0.0, 1.0)
	if g > 0.001:
		_ha_b = _ha_b.lerp(_ha_f + _m_dir * 30.0, g)
		_el_b = _el_b.lerp(_elbow(_sh_b, _ha_b, UPPER, FORE), g)


## Which face it makes right now.
func _face_now() -> int:
	if _death_t >= 0.0:
		return F_DIZZY if _death_t > DEATH_THUD * DEATH_TIME else Kit.OUCH
	if Kit.solid and Kit.mood == Kit.OUCH or _ouch > 0.5:
		return Kit.OUCH
	match state:
		&"slam_wind", &"sweep_wind", &"charge_wind", &"charge", &"enter", &"spawn":
			return Kit.ANGRY
		&"slam_hit":
			var u := st / _rec
			if _sp[C_REACH] > 0.1:
				return Kit.OUCH
			return Kit.ANGRY if u < 0.26 else F_WIDE
		&"sweep_hit":
			var u2 := st / _rec
			return F_DIZZY if u2 > 0.1 and u2 < 0.86 else Kit.ANGRY
		&"sit":
			var u3 := st / _rec
			if u3 < SIT_AT:
				return F_WIDE
			return F_DIZZY if u3 < 0.78 else Kit.ANGRY
		&"roar":
			return Kit.OUCH if st / ROAR_TIME > ROAR_AT - 0.02 and st / ROAR_TIME < 0.86 else Kit.ANGRY
	if stun_t > 0.0:
		return Kit.SHUT
	return Kit.ANGRY if _p2 else Kit.CALM


func draw_body() -> void:
	if preview:
		_pose_target()
		Rig.copy(_sp, _tp)
	if state == &"spawn" and not preview:
		draw_sq = Vector2(0.9, 1.14)          # (the base's sprout is not for a body this size: it falls in, stretched)
	Kit.begin(self)
	_solve(Kit.sq)
	var layer := _sp[C_BEHIND]          # 1 behind the figure · 0.5 behind the head only · 0 in front
	if layer >= 0.75:
		_draw_mace()
	# the far arm
	_hose(_sh_b, _el_b, _ha_b)
	Ink.path(self, _hb, ARM_W - 2.0, Kit.line, ARM_W - 5.0, HOSE_N)
	Kit.ball_line(self, _ha_b, HAND_R - 1.5)
	Ink.path(self, _hb, ARM_W - 2.0 - Kit.lw * 2.0, Kit.fill, ARM_W - 5.0 - Kit.lw * 2.0, HOSE_N)
	Kit.ball_fill(self, _ha_b, HAND_R - 1.5)
	# stubby legs (the belly hangs over their tops)
	_draw_leg(_hp_b, _ft_b, -1.0)
	_draw_leg(_hp_f, _ft_f, 1.0)
	# the body
	Kit.blob(self, BODY, _b_base, BODY_W, BODY_HT, _b_sq, 0.0, _b_bend, _b_rot)
	Kit.dot(self, Kit.at(0.36, -0.3), 3.2)
	Kit.curve(self, Kit.at(-0.9, -0.2), Kit.at(0.0, -0.09), Kit.at(0.95, -0.2), Kit.lw * 0.8)
	Kit.curve(self, Kit.at(0.2, -0.58), Kit.at(0.5, -0.52), Kit.at(0.78, -0.6), Kit.lw * 0.7, 2.0)
	if layer < 0.75 and layer >= 0.25:
		_draw_mace()
	_draw_head()
	if layer < 0.25:
		_draw_mace()
	# the mace arm, over everything
	_hose(_sh_f, _el_f, _ha_f)
	Ink.path(self, _hb, ARM_W, Kit.line, ARM_W - 4.0, HOSE_N)
	Kit.ball_line(self, _ha_f, HAND_R)
	Ink.path(self, _hb, ARM_W - Kit.lw * 2.0, Kit.fill, ARM_W - 4.0 - Kit.lw * 2.0, HOSE_N)
	Kit.ball_fill(self, _ha_f, HAND_R)
	# knuckles
	var across := Vector2(-_m_dir.y, _m_dir.x)
	Ink.seg(self, _ha_f - across * 6.0 - _m_dir * 5.0, _ha_f - across * 6.0 + _m_dir * 5.0, 2.6, Kit.mark)


## A rubber hose from `a` to `b` through the elbow `e`: fills the scratch buffer.
func _hose(a: Vector2, e: Vector2, b: Vector2) -> void:
	var ctrl := e * 2.0 - (a + b) * 0.5
	for i in HOSE_N:
		var u := float(i) / float(HOSE_N - 1)
		_hb[i] = a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)


func _draw_leg(hipj: Vector2, foot: Vector2, side: float) -> void:
	var knee := (hipj + foot) * 0.5 + Vector2(side * 7.0, 0.0)
	var tip := foot + _toe * 20.0
	_hose(hipj, knee, foot)
	Ink.path(self, _hb, LEG_W, Kit.line, LEG_W - 9.0, HOSE_N)
	Kit.tube_line(self, foot, tip, 23.0, 19.0)
	Ink.path(self, _hb, LEG_W - Kit.lw * 2.0, Kit.fill, LEG_W - 9.0 - Kit.lw * 2.0, HOSE_N)
	Kit.tube_fill(self, foot, tip, 23.0, 19.0)


func _draw_head() -> void:
	var p := _sp
	var jaw := clampf(p[C_JAW], 0.0, 1.0)
	var hsq := Kit.stretch(p[C_HEAD_SQ] + jaw * 0.1)
	# horns first: their roots sit behind the skull
	var hw := HEAD_W * Kit.sq.x * hsq.x
	var hh := HEAD_HT * Kit.sq.y * hsq.y
	var c := cos(_h_rot)
	var s := sin(_h_rot)
	var hot := _horns_hot() and not Kit.solid
	var hcol := Pal.DANGER if hot else Kit.line
	_horn(Vector2(0.52, -0.86), Vector2(1.08, -1.04), Vector2(0.86, -1.42), hw, hh, c, s, hcol)
	_horn(Vector2(-0.5, -0.86), Vector2(-1.12, -1.0), Vector2(-1.0, -1.38), hw, hh, c, s, hcol)
	# an ear on the far side
	Kit.tube(self, _hpt(-0.86, -0.56, hw, hh, c, s), _hpt(-1.34, -0.74, hw, hh, c, s), 17.0, 5.0)
	Kit.blob(self, SKULL, _neck, HEAD_W, HEAD_HT, hsq, 0.0, 0.0, _h_rot)
	var face := _face_now()
	# the mouth: an underbite with two tusks; it opens downward
	var m0 := Kit.at(0.0, -0.27)
	var m1 := Kit.at(0.95, -0.31)
	var mid := Kit.at(0.48, -0.24)
	if jaw > 0.08:
		var drop := Kit.at(0.48, -0.24 + 0.24 * jaw)
		_hb[0] = m0
		_hb[1] = Kit.at(0.22, -0.31)
		_hb[2] = Kit.at(0.72, -0.33)
		_hb[3] = m1
		_hb[4] = Kit.at(0.82, -0.26 + 0.18 * jaw)
		_hb[5] = drop
		_hb[6] = Kit.at(0.14, -0.24 + 0.18 * jaw)
		Ink.poly(self, _hb, (m0 + m1) * 0.5 + (drop - mid) * 0.5, Kit.mark, 7)
		Ink.loop(self, _hb, 3.0, Kit.mark, 7)
		_tusk(Kit.at(0.25, -0.23 + 0.15 * jaw), Kit.at(0.21, -0.43 + 0.14 * jaw))
		_tusk(Kit.at(0.74, -0.25 + 0.15 * jaw), Kit.at(0.78, -0.46 + 0.14 * jaw))
	else:
		var sag := -0.2 if face == Kit.OUCH or face == F_DIZZY else -0.24
		Kit.curve(self, m0, Kit.at(0.48, sag), m1, Kit.lw * 0.85)
		_tusk(Kit.at(0.25, -0.26), Kit.at(0.21, -0.45))
		_tusk(Kit.at(0.74, -0.28), Kit.at(0.78, -0.48))
	# the brow: one heavy line
	var b0 := Kit.at(-0.02, -0.8)
	var b1 := Kit.at(0.97, -0.69)
	var bm := Kit.at(0.46, -0.77)
	match face:
		Kit.ANGRY:
			b0 = Kit.at(-0.02, -0.86)
			b1 = Kit.at(0.97, -0.63)
			bm = Kit.at(0.5, -0.7)
		F_WIDE, F_DIZZY:
			b0 = Kit.at(0.0, -0.84)
			b1 = Kit.at(0.95, -0.84)
			bm = Kit.at(0.46, -0.94)
		Kit.OUCH, Kit.SHUT:
			b0 = Kit.at(0.0, -0.78)
			b1 = Kit.at(0.95, -0.72)
			bm = Kit.at(0.46, -0.7)
	Kit.curve(self, b0, bm, b1, Kit.lw * 1.25)
	# the eyes
	var e0 := Kit.at(0.24, -0.63)
	var e1 := Kit.at(0.72, -0.6)
	match face:
		F_WIDE:
			for i in 2:
				var e := e0 if i == 0 else e1
				Ink.disc(self, e, 7.6, Kit.mark)
				Ink.disc(self, e, 5.2, Kit.fill)
				Ink.disc(self, e + Kit.look * 1.6, 2.2, Kit.mark)
		F_DIZZY:
			var a := G.t * 9.0
			for i in 2:
				var e := e0 if i == 0 else e1
				Ink.ring(self, e, 6.4, 2.2, Kit.mark, 1.0, a, a + 4.4, 10)
				Ink.ring(self, e, 2.6, 2.2, Kit.mark, 1.0, a + PI, a + PI + 4.4, 6)
				a = -a + 1.0
		_:
			Kit.eye_px(self, e0, 4.2, face, Pal.a(Kit.mark, 0.0), -1.0)      # (alpha 0 = "the Kit's own mark colour")
			Kit.eye_px(self, e1, 4.2, face, Pal.a(Kit.mark, 0.0), 1.0)
	if face == F_DIZZY:
		_stars(Kit.at(0.1, -1.36))


## A point of the head before its blob is drawn (unit coords, like Kit.at).
func _hpt(ux: float, uy: float, hw: float, hh: float, c: float, s: float) -> Vector2:
	var x := ux * hw
	var y := uy * hh
	return _neck + Vector2(x * c - y * s, x * s + y * c)


func _horn(root: Vector2, ctrl: Vector2, tip: Vector2, hw: float, hh: float, c: float, s: float, col: Color) -> void:
	var a := _hpt(root.x, root.y, hw, hh, c, s)
	var k := _hpt(ctrl.x, ctrl.y, hw, hh, c, s)
	var b := _hpt(tip.x, tip.y, hw, hh, c, s)
	for i in HOSE_N:
		var u := float(i) / float(HOSE_N - 1)
		_hb[i] = a.lerp(k, u).lerp(k.lerp(b, u), u)
	Ink.path(self, _hb, 20.0, col, 3.0, HOSE_N)


func _tusk(root: Vector2, tip: Vector2) -> void:
	Kit.tube_line(self, root, tip, 14.0, 6.0)
	Kit.tube_fill(self, root, tip, 14.0, 6.0)


## Little stars going round over a dazed head.
func _stars(c: Vector2) -> void:
	for i in 3:
		var a := G.t * 5.0 + float(i) * TAU / 3.0
		var q := c + Vector2(cos(a) * 30.0, sin(a) * 9.0)
		var r := 6.5 if sin(a) > 0.0 else 5.0
		Ink.seg(self, q - Vector2(r, 0.0), q + Vector2(r, 0.0), 3.0, Kit.mark)
		Ink.seg(self, q - Vector2(0.0, r), q + Vector2(0.0, r), 3.0, Kit.mark)


func _draw_mace() -> void:
	var head := _m_head
	var butt := _ha_f - _m_dir * BUTT
	if _smear:
		_draw_smear()
	# spikes behind the ball: solid ink teeth all round
	var a0 := _m_dir.angle()
	for i in SPIKES:
		var a := a0 + (float(i) + 0.5) * TAU / float(SPIKES)
		var out := Vector2(cos(a), sin(a))
		var side := Vector2(-out.y, out.x) * 8.5
		Ink.tri(self, head + out * (BALL_R + SPIKE), head + out * (BALL_R - 3.0) + side, head + out * (BALL_R - 3.0) - side, Kit.line)
	Kit.tube_line(self, butt, head, SHAFT_W)
	Kit.ball_line(self, butt, 9.5)
	Kit.ball_line(self, head, BALL_R)
	Kit.tube_fill(self, butt, head, SHAFT_W)
	Kit.ball_fill(self, butt, 9.5)
	Kit.ball_fill(self, head, BALL_R)
	# the dangerous bit: the head fills with red through a warning
	var heat := _heat()
	if heat > 0.0 and not Kit.solid:
		# the warning has just appeared: the whole head blinks red once, then fills up again
		var full := 1.0 if _tell > 0.0 else 0.3 + 0.7 * heat
		Ink.disc(self, head, (BALL_R - Kit.lw) * full, Pal.DANGER)
	# a band where the head meets the shaft, and studs
	var across := Vector2(-_m_dir.y, _m_dir.x)
	var neck := head - _m_dir * (BALL_R + 3.0)
	Ink.seg(self, neck - across * 9.0, neck + across * 9.0, 5.0, Kit.line)
	var stud := Pal.LIGHT if (heat > 0.55 or (heat > 0.0 and _tell > 0.0)) and not Kit.solid else Kit.mark
	Ink.disc(self, head + _m_dir * 4.0, 3.4, stud)
	Ink.disc(self, head - _m_dir * 10.0 + across * 11.0, 2.8, stud)
	Ink.disc(self, head - _m_dir * 10.0 - across * 11.0, 2.8, stud)


## A point kept inside the court (figure space), `m` px in from its lines.
func _in_court(p: Vector2, m: float) -> Vector2:
	return Vector2(clampf(p.x, _lo + m, maxf(_hi - m, _lo + m)), clampf(p.y, _ceil + m, maxf(_floor - m, _ceil + m)))


## The path the mace head swept since the last tick, as one fat tapering stroke of ink. A slam
## arcs about the shoulder; a sweep goes round the feet, and only through the fan that was
## painted for it. No smear is drawn across a line of the court.
func _draw_smear() -> void:
	var n := SW_N
	var m := BALL_R + SPIKE * 0.5
	if state == &"sweep_wind" or state == &"sweep_hit":
		var up := Vector2(0.0, -BALL_R * 0.85)
		for i in n:
			var u := float(i) / float(n - 1)
			_hb[i] = _in_court(_fan_point(lerpf(_fs_prev, _fan_s, u)) + up, m)
	else:
		var pv := _sh_f
		var v0 := _m_prev - pv
		var v1 := _m_head - pv
		var ang0 := v0.angle()
		var ang1 := ang0 + wrapf(v1.angle() - ang0, -PI, PI)
		if _death_t < 0.0:
			ang1 = ang0 + fposmod(v1.angle() - ang0, TAU)          # a slam always comes over the top
		var r0 := v0.length()
		var r1 := v1.length()
		for i in n:
			var u := float(i) / float(n - 1)
			var ang := lerpf(ang0, ang1, u)
			_hb[i] = _in_court(pv + Vector2(cos(ang), sin(ang)) * lerpf(r0, r1, u), m)
	Ink.path(self, _hb, 4.0, Kit.line, BALL_R * 2.0 + SPIKE, n)


# --- effects (pooled; nothing is left on the court) ---------------------------------------------------------

func _seen() -> bool:
	return world.on_screen(position, -200.0)


## It lands: the floor takes all of it.
func _fx_enter() -> void:
	pop_squash(1.3, 0.72)
	for i in 6:
		G.fx.dust(position + Vector2((float(i) - 2.5) * 34.0, 0.0), 5, 210.0)
	G.fx.burst(position, 130.0, Pal.DARK, Pal.LIGHT, 0.13, 0.42)
	G.fx.ring(position, 50.0, 280.0, 0.32, Pal.DARK, 8.0, 0.45)
	G.fx.shards(position + Vector2(0.0, -8.0), 10, Pal.DARK, 560.0, 13.0)
	Sfx.play(&"boss_slam", 1.0, 0.8)
	if _seen():
		G.fx.shake(0.95)
		G.fx.zoom_punch(0.06)
		G.fx.hitstop(0.07)


func _fx_step() -> void:
	if not _seen():
		return
	var ph := _walked * (PI / STEP_LEN)
	var side := 1.0 if sin(ph) > 0.0 else -1.0
	G.fx.dust(position + Vector2(float(facing) * side * 44.0, 0.0), 3, 80.0)
	G.fx.shake(0.07, 0.25)
	Sfx.play(&"jump_land", 0.24, 0.5)


func _fx_windup() -> void:
	G.fx.dust(position, 5, 130.0)


func _fx_stamp() -> void:
	pop_squash(1.12, 0.9)
	G.fx.dust(position + Vector2(float(facing) * 46.0, 0.0), 5, 150.0)
	G.fx.shake(0.16, 0.4)
	Sfx.play(&"jump_land", 0.5, 0.6)


## The slam lands: the painted circle flashes once, the floor jumps, the screen takes it.
func _fx_slam(landed: bool, ring: bool) -> void:
	pop_squash(1.2, 0.84)
	var at := _slam_at
	var r := SLAM_R
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		Ink.disc(ci, at, r, Pal.a(Pal.DANGER, 0.5 * (1.0 - u)))
	, 0.14, true)
	G.fx.burst(at, 92.0, Pal.DARK, Pal.LIGHT, 0.13, 0.55)
	G.fx.shards(at + Vector2(0.0, -10.0), 10, Pal.DARK, 600.0, 13.0)
	for i in 6:
		G.fx.dust(at + Mx.dir(TAU * (float(i) + 0.5) / 6.0) * (SLAM_R * 0.72), 3, 160.0)
	Sfx.play(&"boss_slam", 0.95, 1.0 if not ring else 0.9)
	if _seen():
		G.fx.shake(0.8)
		G.fx.zoom_punch(0.055)
		if not landed:
			G.fx.hitstop(0.07)        # a hit freezes the frame already (Feel.player_hurt)


## The crater is about to let a shockwave go: it beats, faster and faster, and the floor shows
## how far the wave will run (the drawn edge is where it dies). Gone the moment the wave is out
## — the World draws the wave itself.
func _fx_ring_warn(ring: Dictionary, hold: float) -> void:
	var r_out := RING_R0
	var life := hold + (float(ring.r_max) - r_out) / float(ring.speed)
	# (the closure reads the ring only: it may outlive the ogre)
	G.fx.custom(func(ci: CanvasItem, _u: float) -> void:
		if bool(ring.done) and float(ring.r) >= float(ring.r_max):
			return                    # cancelled (it died)
		var at: Vector2 = ring.pos
		var reach: float = ring.r_max
		var r: float = ring.r
		if r < r_out:
			var u := clampf(1.0 - (r_out - r) / maxf(float(ring.speed) * hold, 1.0), 0.0, 1.0)
			var beat := 0.5 + 0.5 * sin(u * u * 40.0)
			Ink.disc(ci, at, reach, Pal.a(Pal.DANGER, 0.05 + 0.07 * u))
			Ink.ring(ci, at, reach - 2.0, 4.0, Pal.a(Pal.DANGER, 0.35 + 0.5 * u))
			Ink.disc(ci, at, r_out + 24.0 * u + 7.0 * beat, Pal.a(Pal.DANGER, 0.45 + 0.35 * beat))
		elif not bool(ring.done):
			# on its way: the edge it will die at stays until it gets there
			Ink.ring(ci, at, reach - 2.0, 3.0, Pal.a(Pal.DANGER, 0.5 * clampf((reach - r) / 70.0, 0.0, 1.0)))
	, life, true)


func _fx_tug(free: bool) -> void:
	var at := _slam_at
	G.fx.dust(at, 4, 120.0)
	if free:
		G.fx.shards(at + Vector2(0.0, -8.0), 6, Pal.DARK, 380.0, 10.0)
		G.fx.shake(0.22, 0.5)
		Sfx.play(&"swing_1", 0.6, 0.7)
	else:
		Sfx.play(&"enemy_swing", 0.35, 0.6)


## The sweep: the cut it left on the floor — an ink swoosh round the feet through the fan it was
## painted for, thick where the mace is, gone from the tail on. Kept inside the court.
func _fx_sweep(_landed: bool) -> void:
	pop_squash(1.16, 0.9)
	var c := position
	var f := float(facing)
	var fan := _fan
	var court := Cfg.ARENA.grow(-(BALL_R + 4.0))
	var half := deg_to_rad(SWEEP_HALF) * 0.92
	var rad := FAN_SWING + 6.0
	var fat := BALL_R * 2.0 + SPIKE
	var n := SW_N
	# (the closure keeps to its own copies: it may outlive the ogre)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		# a crescent: pointed at both ends, fattest past its middle; it thins where it lies
		var from := lerpf(-half, half * 0.3, Mx.ease(Mx.E.OUT_CUBIC, u))
		var w := fat * 0.8 * (1.0 - u)
		var q0 := Vector2.ZERO
		var w0 := 1.5
		for i in n + 1:
			var k := float(i) / float(n)
			var a := fan + lerpf(from, half, k)
			var q := c + Vector2(cos(a) * f, sin(a)) * rad
			q = Vector2(clampf(q.x, court.position.x, court.end.x), clampf(q.y, court.position.y, court.end.y))
			var w1 := maxf(w * sin(PI * pow(k, 1.5)), 1.5)
			if i > 0:
				Ink.taper(ci, q0, q, w0, w1, Pal.DARK)
			q0 = q
			w0 = w1
	, 0.2, true)
	G.fx.dust(position + _aim * 110.0, 5, 170.0)
	G.fx.dust(position + _aim * 170.0, 4, 150.0)
	Sfx.play(&"swing_heavy", 0.95, 0.72)
	if _seen():
		G.fx.shake(0.4)


func _fx_launch() -> void:
	pop_squash(0.84, 1.18)
	G.fx.dust(position - _aim * 30.0, 8, 200.0)
	G.fx.shake(0.3)
	Sfx.play(&"charger_rush", 0.9, 0.72)


func _fx_run_step() -> void:
	if not _seen():
		return
	G.fx.dust(position - _aim * 36.0, 4, 150.0)
	G.fx.shake(0.12, 0.4)
	Sfx.play(&"jump_land", 0.4, 0.75)


## Heels in: it will not stop in time.
func _fx_skid() -> void:
	G.fx.dust(position + _aim * 40.0, 7, 190.0)
	Sfx.play(&"enemy_leap", 0.5, 0.6)


## The lane is over: it stops dead and goes over backwards.
func _fx_stop() -> void:
	G.fx.dust(position + _aim * 54.0, 6, 220.0)
	G.fx.dust(position + _aim * 20.0, 4, 150.0)
	if _seen():
		G.fx.shake(0.3, 0.6)


func _fx_sit() -> void:
	pop_squash(1.24, 0.8)
	G.fx.dust(position + Vector2(-40.0, 0.0), 6, 170.0)
	G.fx.dust(position + Vector2(40.0, 0.0), 6, 170.0)
	G.fx.burst(position, 70.0, Pal.DARK, Pal.LIGHT, 0.11, 0.5)
	Sfx.play(&"boss_slam", 0.7, 0.75)
	if _seen():
		G.fx.shake(0.55)


func _fx_roar_in() -> void:
	G.fx.dust(position, 5, 120.0)


## The roar: fat ink arcs out of its open mouth, the word after them, the whole court shakes.
## It hurts nobody.
func _fx_roar() -> void:
	var f := float(facing)
	# the mouth, from the drawn figure (head back, jaw wide)
	var c := cos(_h_rot)
	var s := sin(_h_rot)
	var mx := 0.5 * HEAD_W
	var my := -0.3 * HEAD_HT
	var mfig := _neck + Vector2(mx * c - my * s, mx * s + my * c)
	var mouth := position + Vector2(mfig.x * f, mfig.y)
	var out := Vector2(c * f, s)                              # the way the mouth points
	var mid := out.angle()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		for i in 4:
			var k := u * 1.35 - 0.16 * float(i)
			if k <= 0.0 or k >= 1.0:
				continue
			Ink.ring(ci, mouth, 40.0 + 190.0 * k, 16.0 * (1.0 - k) + 2.0, Pal.DARK, 1.0, mid - 0.7, mid + 0.7)
	, 0.7)
	G.fx.text(mouth + out * 150.0 + Vector2(0.0, -26.0), "크아아!", Pal.DARK, 54, 1.0)
	for i in 6:
		G.fx.dust(position + Mx.dir(TAU * (float(i) + 0.5) / 6.0) * 80.0, 4, 220.0)
	G.fx.ring(position, 60.0, 340.0, 0.42, Pal.DARK, 9.0, 0.45)
	G.fx.ring(position, 30.0, 240.0, 0.5, Pal.DARK, 5.0, 0.45)
	Sfx.play(&"boss_roar", 0.95)
	if _seen():
		G.fx.shake(0.95)
		G.fx.zoom_punch(0.07)
		G.fx.speed_lines(0.6)
		G.fx.hitstop(0.05)


## It hits the floor.
func _fx_thud() -> void:
	pop_squash(1.18, 0.86)
	var mid := position + Vector2(float(facing) * (LIE_MID + _lie), 0.0)
	for i in 5:
		G.fx.dust(mid + Vector2((float(i) - 2.0) * 56.0, 0.0), 5, 190.0)
	G.fx.burst(mid, 120.0, Pal.DARK, Pal.LIGHT, 0.12, 0.4)
	G.fx.shake(0.85)
	Sfx.play(&"boss_slam", 0.9, 0.8)


## ... and its own mace comes down on its head.
func _fx_bonk() -> void:
	var at := position + Vector2(float(facing) * (LIE_HEAD.x + _lie), LIE_HEAD.y)
	G.fx.star(at, 46.0, 7, Pal.DARK, 0.12)
	G.fx.shake(0.3)
	Sfx.play(&"hit_heavy", 0.8, 0.8)


## The act is over: what the World pops is a body lying on its back.
func _fx_gone() -> void:
	var mid := position.x + float(facing) * (LIE_MID + _lie)
	position.x = clampf(mid, Cfg.ARENA.position.x + Cfg.ARENA_PAD, Cfg.ARENA.end.x - Cfg.ARENA_PAD)
	body_h = 96.0
	G.fx.shards(chest(), 14, Pal.DARK, 600.0, 15.0)
	G.fx.ring(position, 40.0, 300.0, 0.36, Pal.DARK, 8.0, 0.45)
	G.fx.ring(position, 20.0, 190.0, 0.44, Pal.DARK, 5.0, 0.45)
	for i in 6:
		G.fx.dust(position + Vector2((float(i) - 2.5) * 52.0, 0.0), 5, 200.0)
	G.fx.shake(0.6)
	Sfx.play(&"kill_big", 0.8, 0.8)


## Dev (src/test/boss_ogre_sheet.gd): put the figure `time` seconds into `s` by hand.
##   o: wind, rec (lengths), aim (figure space), fan (the sweep's direction, radians in figure space),
##      left (px of lane still to run, for the skid), moving, walked, death (seconds into the fall),
##      p2, stun, dt (> 0: advance the springs and the smear by one tick instead of snapping)
func sheet_pose(s: StringName, time: float, o: Dictionary = {}) -> void:
	state = s
	st = time
	_wind = float(o.get("wind", 1.0))
	_rec = float(o.get("rec", 1.5))
	_aim_fig = o.get("aim", Vector2(128.0, 0.0))
	_sweep_rest = position + Vector2(_aim_fig.x * float(facing), _aim_fig.y)
	_fan = float(o.get("fan", 0.3))
	_lane = float(o.get("left", 100000.0))
	_ran = 0.0
	_moving = bool(o.get("moving", false))
	_walked = float(o.get("walked", _walked))
	_death_t = float(o.get("death", -1.0))
	if _death_t >= 0.0:
		_aim_fig = LIE_HEAD + Vector2(0.0, BALL_R * 0.85)
	_p2 = bool(o.get("p2", false))
	stun_t = float(o.get("stun", 0.0))
	_entered = true
	_posed = true
	_ceil = float(o.get("ceil", -100000.0))
	_blend = 0.0
	var dt := float(o.get("dt", 0.0))
	if dt > 0.0:
		_look_tick(dt)
	else:
		_mo.reset()
		_look_tick(0.0)
		_m_prev = _m_now
		_smear = false
