extends Enemy
## 먹구름 무당 (boss_shaman) — 벼락 술사. The third boss (stage 9, then every 9 stages): the
## POSITIONING test. A small hunched caster under a black cloud it wears like a hat, leaning on a
## ringed staff. It never touches the hero: it keeps its distance, shuffles away at a third of his
## pace, and calls lightning down on marks it paints on the floor first. Every mark is a red circle
## that fills; a black bolt lands when it is full. Each cast is a PICTURE with a way through it,
## and all of them can be WALKED:
##
##   가둠 CAGE     seven marks in a ring round the hero — the ring is open on the shaman's side.
##                Then one big mark in the middle of the ring, falling 0.85 s after the ring has.
##                Walk out through the opening, or stand still in the middle and step out over
##                the ring once it has fallen.
##   쓸기 WALL     four rows of marks across the whole court, falling one after another (0.42 s
##                apart) away from the shaman — a wall of bolts that walks over the hero. One
##                column of the wall is missing, always the one next to the hero on the side of
##                the court's middle: a lane. Step into the lane.
##   부름 CALL     no lightning: two paper charms, two 졸개 rise where they land. Never while any
##                of its own are still up (and it never has more than two): they keep the hero
##                moving, they do not fill the court.
##   바둑판 BOARD   the court round the hero as a board of 4 x 4 tiles: every other tile is marked
##                (the one under the hero always is), falls, and the moment it has, the OTHER
##                tiles are marked. Stand on a clear tile, then step onto a burnt one.
##
## ORDER (learnable, no dice): cage → wall → call → board → cage … Every cast ends the same way:
## the shaman hangs on its staff, spent, for more than a second, and takes 25 % more damage.
## That, and the time it stands rooted while its marks fall, is the punish window: REACHING it is
## the reward. It does not stay to be hit a second time: when it has got its breath back and the
## hero is still at its side it HOPS away across the court (it ducks under its hat first — 0.45 s,
## a grey mark shows where it will come down — and it never hops out of a cast or its recovery).
## It hops the same way when the hero stays within arm's reach of it for 1.3 s while it drifts.
## Never twice running: one hop every 7.5 s at most (5.6 s below half HP), so after every other
## cast the hero who reached it may stay on it while it shuffles off. A hop is as high as the
## court's top line allows — its head never leaves the court.
##
## BELOW HALF HP it reels, takes hold of its cloud with both sleeves and throws it up off its head
## (1.7 s, harmless — a free hit). The cloud opens out over the court and from then on drifts after
## the hero at two thirds of his walking pace (faster only while he has left it far behind):
## whenever the shaman casts and the hero is under it, the cloud stops and lets one bolt of its
## own go into the same picture (its own red circle under it, a full second), so two patterns are
## on the floor at once. It never marks a floor the hero is not standing on. And every cast has
## one more beat:
##   cage  → a second ring falls round where the first fell, in its gaps (stand close in round
##           the burnt middle, on the opening's line, or well out);
##   wall  → the wall turns round and comes back, with the lane where the hero is by then;
##   board → the first tiles are struck once more.
## The cloud only lets go when a hero on foot still has a spot to walk to (_refuge_ok), and the
## shaman starts nothing while the cloud's own mark is on the floor.
##
## LATER CYCLES (stage 18, 27, …; EnemyDB.boss_cycle): every warning is 10 % shorter per cycle
## (never under 0.62 s), recoveries 8 % shorter, and one twist — the extra beat of every cast is
## there from the first second of the fight, not only below half HP.
##
## FAIRNESS: the painted circle is the hit area and it hurts once, on the tick it fires. No mark
## is moved after it is painted. Touching the body (or standing under the cloud) never hurts. No
## cast needs a dash: the tightest way out is 133 px with 0.85 s to walk it. Everything is authored
## in shares of the court (Cfg.ARENA, read every time): a mark whose middle would lie off the court
## is not painted at all, the board and the wall are laid out on the court's own width and slid
## along it until they fit, the shaman's feet keep SIDE_ROOM from the side walls, stay under the
## top line and out of the court's last strip, and a hop lands inside that room.
## Stuns work for a third of their time (base class) and never cancel a warning. In the air and
## through the half-HP beat a stun does not take at all (stun()): both are staged, and a stun there
## used to hang the figure in mid-air and could cost the fight its cloud.
## Lightning is drawn on the court only: a bolt comes in over the court's top line, not through
## what is above it.
##
## HP: the Director's boss base x HP_MUL — less than the bosses before it: it is fragile, the
## fight is about getting to it.

const Clips := preload("res://src/enemies/boss_shaman_clips.gd")

const RING := 0
const SWEEP := 1
const CALL := 2
const CHECK := 3
const ORDER: Array[int] = [RING, SWEEP, CALL, CHECK]

const HP_MUL := 1.9               # x the Director's boss HP (see the header)
const WIND_MIN := 0.62            # no warning is ever shorter (bosses: 0.55 is the house minimum)
const ENTER_TIME := 1.0           # from the landing to leaning on its staff
const TELL_TIME := 0.12           # the staff's ring pops this long when marks appear
const BETWEEN := 0.85             # end of a recovery → earliest next cast (it drifts meanwhile)
const P2_PACE := 0.75             # ... x this below half HP
# Everything below that says "of W" is a share of the court's WIDTH.
const SIDE_ROOM := 0.12           # of W: its feet keep this far from a side wall
const LOW_ROOM := 0.22            # of W: ... and this far above the bottom wall (the thumb, the buttons)
const KEEP_MIN := 0.40            # of W: the hero closer than this → it backs away
const KEEP_MAX := 0.62            # of W: ... farther than this → it comes nearer
const EDGE_IN := 0.3              # a mark is painted only if its middle is at least this share of its radius inside the court
const KNOCK := 44.0
const HIT_T := 0.45               # a strike's clip (drive, overshoot, settle)
const HIT_HOLD := 0.34            # the last strike is held this long before it sags
const ANT_T := 0.2                # the breath before every later beat
const REC_T := 1.15               # spent on its staff
const REC_VULN := 0.25

const RING_WIND := 0.95
const RING_N := 8                 # places in the ring (one is left open)
const RING_D := 0.27              # of W: the ring's radius
const RING_R := 0.095             # of W: each mark (they close up: nobody slips between two)
const CRUSH_R := 0.2              # of W: the mark in the middle
const CRUSH_AT := 0.4             # s after the ring is painted the middle is
const CRUSH_GAP := 0.85           # s after the ring falls the middle does
const CRUSH_GAP_MIN := 0.75
const RIPPLE_D := 0.38            # of W: the second ring's radius (it lies round the first, on the court)
const RIPPLE_GAP := 0.7           # s after the middle
const RING_DMG := 1.0             # x dmg
const CRUSH_DMG := 1.5
const RIPPLE_DMG := 0.8

const SW_WIND := 0.95
const SW_COLS := 5
const SW_ROWS := 4
const SW_R := 0.11                # of W
const SW_PITCH := 0.18            # of W: from one row to the next
const SW_GAP := 0.42              # s between two rows
const SW_BACK := 0.8              # the returning wall's own warning
const SW_BACK_MIN := 0.66
const SW_DMG := 1.0

const CH_WIND := 1.0
const CH_N := 4                   # tiles across the court, and rows of them
const CH_R := 0.16                # of W (the corner where four tiles meet is closed to within 3 px: nobody stands the board out there)
const CH_GAP := 0.8               # every later beat's own warning
const CH_GAP_MIN := 0.7
const CH_DMG := 1.0

const CALL_WIND := 0.9
const CALL_REC := 0.9
const CALL_N := 2
const CALL_KIND := &"grunt"
const CALL_D := 0.3               # of W: how far from it they rise
const CALL_CLEAR := 0.26          # of W: ... and never nearer the hero than this
const ADD_CAP := 2                # more bodies than this on the court (its own or not): no call

const FLEE := 0.36                # of W: the hero this close when it has got its breath back → it hops away
const NEAR := 0.24                # of W: "within arm's reach"
const NEAR_T := 1.3
const HOP_TELL_T := 0.45
const HOP_T := 0.36
const HOP_LAND_T := 0.34
const HOP_D := 0.62               # of W: how far it hops
const HOP_MIN := 0.25             # of W: with less room than this to gain it stays
const HOP_H := 0.3                # of W: how high (less where the top line is near: _hop_height)
const HOP_ROOM := 0.1             # of W: its feet stay this far under the line a standing head touches, so that it CAN hop
const HOP_CD := 7.5               # s between two hops, whatever set them off

const PHASE_TIME := 1.7
const PHASE_AT := 0.46            # share of it at which the cloud leaves its head
const DEATH_TIME := 1.25          # the staged fall (world seconds; the Director's clear beat is 1.5)
const DEATH_DROP := 0.48          # shares of it: the staff goes ...
const DEATH_SIT := 0.70           # ... and it sits down

# The loose cloud (below half HP).
const CL_RISE := 0
const CL_FOLLOW := 1
const CL_CHARGE := 2
const CL_REST := 3
const CL_GONE := 4
const CL_R := 0.15                # of W: its mark
const CL_WIND := 1.0
const CL_WIND_MIN := 0.8
const CL_DMG := 0.9
const CL_SPEED := 0.27            # of W per second (the hero walks at about 0.42)
const CL_FAR_SPEED := 0.6         # ... when it has been left behind (farther than CL_FAR), easing down to CL_SPEED at CL_CLOSE
const CL_FAR := 0.6               # of W
const CL_CLOSE := 0.3             # of W
const CL_REACH := 0.15            # of W: it lets go only with the hero this near the floor under it (its mark is CL_R wide)
const CL_ALT := 0.28              # of W: how high it hangs
const CL_JOIN := 0.5              # s after a cast's first marks it adds its own
const CL_ALONE := 3.8             # s without a cast after which it strikes anyway
const CL_REST_T := 0.6            # it hangs still this long after its bolt
const CL_RISE_T := 0.55
const CL_PUFF := 0.3              # share of the rise at which the lump opens out
const CL_GONE_T := 0.45
# A hero on foot, as the cloud reckons with him (slower than he is).
const WALK := 190.0               # px/s
const REACT := 0.25               # s
const REFUGE_STEP := 70.0         # px between the rings of spots it looks at

const MAX_MARKS := 48
const MAX_BEATS := 10
const BOLT_N := 64
const BOLT_LIFE := 0.2

var _cyc: int = 1
var _tm: float = 1.0              # this cycle's wind-up scale
var _rm: float = 1.0              # ... and recovery scale
var _p2: bool = false
var _turn: int = 0
var _next_at: float = 0.0
var _pat: int = RING
var _ct: float = 0.0              # the cast's own clock (it stands still while the shaman is stunned)
var _wind: float = 1.0            # the running first warning's real length
var _rec: float = 1.0             # the running recovery's length
var _from: Vector2 = Vector2.ZERO # where a hop started ...
var _to: Vector2 = Vector2.ZERO   # ... and where it ends
var _hop_u: float = 0.0           # 0..1 through the air (its own clock: `st` runs on while a body is stunned)
var _hop_h: float = 0.0           # px: this hop's height
var _side: float = 1.0            # which way round it drifts
var _moving: bool = false
var _walked: float = 0.0
var _entered: bool = false
var _death_t: float = -1.0
var _alt: float = 0.0             # px its feet are off the floor (the hop; drawn, never `z`)
var _near_t: float = 0.0
var _hop_ready: float = 0.0
var _adds: Array[Enemy] = []
# the cast's picture: every mark, and the beat it belongs to (plain arrays, filled when it starts)
var _mc: PackedVector2Array = PackedVector2Array()
var _mr: PackedFloat32Array = PackedFloat32Array()
var _mk: PackedInt32Array = PackedInt32Array()
var _mn: int = 0
var _b_paint: PackedFloat32Array = PackedFloat32Array()   # cast clock at which a beat's marks appear ...
var _b_fire: PackedFloat32Array = PackedFloat32Array()    # ... and fall (the warning is the difference)
var _b_mul: PackedFloat32Array = PackedFloat32Array()     # x dmg
var _b_heavy: PackedInt32Array = PackedInt32Array()
var _b_st: PackedInt32Array = PackedInt32Array()          # 0 planned, 1 on the floor, 2 fallen
var _b_due: PackedFloat32Array = PackedFloat32Array()     # world time it falls (once it is on the floor)
var _bn: int = 0
var _b_total: int = 0             # how many beats this cast has in all
var _fired: int = 0
var _cast_len: float = 0.0
var _ctr: Vector2 = Vector2.ZERO  # the cage's middle
var _ring_a0: float = 0.0         # ... and the angle of its opening
var _sw_dir: float = 1.0          # which way the wall walks (down the court: +1)
var _sw_y0: float = 0.0           # its first row
var _ch_y0: float = 0.0           # the board's top edge
var _ch_par: int = 0              # which tiles fall first
# the loose cloud
var _hat_on: bool = true
var _cl_on: bool = false
var _cl_state: int = CL_RISE
var _cl_t: float = 0.0
var _cl_pos: Vector2 = Vector2.ZERO   # the floor under it
var _cl_vel: Vector2 = Vector2.ZERO
var _cl_alt: float = 0.0
var _cl_due: float = 0.0
var _cl_tele: Telegraph = null


func setup() -> void:
	radius = 24.0
	body_h = 208.0
	poise = true
	if _mc.size() < MAX_MARKS:
		_mc.resize(MAX_MARKS)
		_mr.resize(MAX_MARKS)
		_mk.resize(MAX_MARKS)
		_b_paint.resize(MAX_BEATS)
		_b_fire.resize(MAX_BEATS)
		_b_mul.resize(MAX_BEATS)
		_b_heavy.resize(MAX_BEATS)
		_b_st.resize(MAX_BEATS)
		_b_due.resize(MAX_BEATS)
	if world != null:
		_cyc = maxi(1, EnemyDB.boss_cycle(world.stage))
		max_hp *= HP_MUL              # (setup runs before the World fills its HP)
		hp = max_hp
		position = Mx.clamp_to_rect(position, _room())
		_side = 1.0 if seed_id % 2 == 0 else -1.0
	_tm = maxf(0.7, 1.0 - 0.1 * float(_cyc - 1))
	_rm = maxf(0.76, 1.0 - 0.08 * float(_cyc - 1))
	_look_setup()


## The court's real top line (the base's head_line() is that line plus a body's height).
func _top_line() -> float:
	return head_line() - minf(body_h * draw_scale, HEAD_ROOM_MAX) - HEAD_ROOM_PAD


## Where its feet may stand: the court less a figure's width at the sides, under the top line by
## its own height and the head room a hop needs, and out of the last strip at the bottom.
func _room() -> Rect2:
	var a := Cfg.ARENA
	var m := SIDE_ROOM * a.size.x
	var top := maxf(a.position.y + Cfg.ARENA_PAD, head_line() + HOP_ROOM * a.size.x)
	var bot := maxf(a.end.y - LOW_ROOM * a.size.x, top + 1.0)
	return Rect2(a.position.x + m, top, a.size.x - 2.0 * m, bot - top)


## The extra beat of every cast: below half HP, and from the start in a later cycle.
func _extra() -> bool:
	return _p2 or _cyc >= 2


func _windup(base: float) -> float:
	return maxf(base * _tm * (0.92 if _p2 else 1.0), WIND_MIN)


## The base blinks a whole body red when its warning appears. Its staff does that instead.
func _own_tell() -> void:
	flash = 0.0
	_tell = TELL_TIME


func think(dt: float) -> void:
	_moving = false
	if not _entered:
		_entered = true
		position = Mx.clamp_to_rect(position, _room())
		set_state(&"enter")
		_look_land()
		_fx_touch()
	match state:
		&"enter":
			if _cue(dt, 0.66 * ENTER_TIME):
				_fx_plant(0.5)
			if st >= ENTER_TIME:
				_rest(0.3, false)
		&"idle":
			_think_idle(dt)
		&"cast", &"chan":
			_think_cast(dt)
		&"rec":
			if _cue(dt, 0.8 * _rec):
				_fx_shake_off()
			if st >= _rec:
				_rest(BETWEEN)
		&"call":
			_ct += dt
			if _ct >= _wind:
				_call_go()
		&"call_rec":
			if st >= _rec:
				_rest(BETWEEN)
		&"hop_tell":
			if st >= HOP_TELL_T:
				_hop_u = 0.0
				set_state(&"hop")
				_look_land()
				_fx_hop()
		&"hop":
			_hop_u = minf(1.0, _hop_u + dt / HOP_T)
			var u := _hop_u
			position = _from.lerp(_to, Mx.ease(Mx.E.IN_OUT_QUAD, u))
			_alt = 4.0 * _hop_h * u * (1.0 - u)
			if u >= 1.0:
				_alt = 0.0
				position = _to
				set_state(&"hop_land")
				_look_land()
				_fx_hop_land()
		&"hop_land":
			if st >= HOP_LAND_T:
				_rest_on()
		&"phase":
			if _hat_on and st >= PHASE_AT * PHASE_TIME:
				_cloud_out()          # (not a one-tick cue: whatever holds it up, the cloud leaves its head)
			if st >= PHASE_TIME:
				_rest(0.3)


## A stun stops think() while `st` runs on. In the air that would hang the figure and then put it
## down somewhere else, and through the half-HP beat it would cost the fight its second half: a
## stun does not take there. (Everywhere else it does, for a boss's third of the time.)
func stun(sec: float) -> void:
	if state == &"hop" or state == &"phase":
		return
	super.stun(sec)


## True on the tick `st` passes `at` (effects only: a stunned tick may skip it).
func _cue(dt: float, at: float) -> bool:
	return st >= at and st - dt < at


func _rest(gap: float, flee: bool = true) -> void:
	release_token()
	_alt = 0.0
	if not _p2 and hp <= max_hp * 0.5 and not world.player.dead:
		_start_phase()            # the phase change waits for nothing but its own recovery
		return
	_next_at = G.t + gap * (P2_PACE if _p2 else 1.0)
	set_state(&"idle")
	# it does not stay to be hit every time: the hero at its side when it has got its breath back
	# → away, but never twice running (HOP_CD) — after the next cast he may stay on it
	if flee and not world.player.dead and G.t >= _hop_ready and dist_to_player() < FLEE * Cfg.ARENA.size.x:
		_start_hop()


## Back to drifting without a new pause (after a hop: the cast it was about to make still comes).
func _rest_on() -> void:
	_alt = 0.0
	_next_at = maxf(_next_at, G.t + 0.3)
	set_state(&"idle")


func _think_idle(dt: float) -> void:
	var d := _drift(dt)
	var pl := world.player
	if pl.dead:
		return
	if d < NEAR * Cfg.ARENA.size.x:
		_near_t += dt
	else:
		_near_t = maxf(0.0, _near_t - dt * 1.5)
	if not _p2 and hp <= max_hp * 0.5:
		_start_phase()
		return
	if _near_t >= NEAR_T and G.t >= _hop_ready and _start_hop():
		return
	if G.t < _next_at:
		return
	if _cl_tele != null and not _cl_tele.fired and not _cl_tele.cancelled:
		return                    # its cloud's own mark is on the floor: it starts nothing under it
	if not want_token():
		return
	var turn: int = ORDER[_turn % ORDER.size()]
	_turn += 1
	var ok := false
	match turn:
		RING:
			ok = _start_ring()
		SWEEP:
			ok = _start_sweep()
		CALL:
			ok = _start_call()
		CHECK:
			ok = _start_check()
	if not ok:
		release_token()           # nothing to do there (its own are still up, no room): on to the next


## It keeps its distance: backs away from a hero who comes close (along the wall once its back is
## against one), comes nearer when he is far, and circles slowly in between. A third of his pace:
## he can always catch it. Returns the distance to the hero.
func _drift(dt: float) -> float:
	var pl := world.player
	var v := position - pl.position
	var d := v.length()
	if pl.dead:
		return d
	var wide := Cfg.ARENA.size.x
	var room := _room()
	var away := v / d if d > 2.0 else Vector2(0.0, -1.0)
	var go := away
	var pace := 1.0
	if d < KEEP_MIN * wide:
		var want := position + away * 50.0
		if Mx.clamp_to_rect(want, room).distance_to(want) > 25.0:
			# its back is against a wall: along it, toward the side that has court left
			go = away.orthogonal() * _side
			var along := position + go * 50.0
			if Mx.clamp_to_rect(along, room).distance_to(along) > 25.0:
				_side = -_side
				go = -go
	elif d > KEEP_MAX * wide:
		go = -away
		pace = 0.8
	else:
		go = away.orthogonal() * _side
		pace = 0.45
		var round_to := position + go * 40.0
		if Mx.clamp_to_rect(round_to, room).distance_to(round_to) > 20.0:
			_side = -_side
	var before := position
	var sp := move_speed() * pace * (1.25 if _p2 else 1.0)
	position = Mx.clamp_to_rect(position + go * (sp * dt), room)
	var adv := before.distance_to(position)
	_moving = adv > 0.12
	if _moving:
		_walked += adv
	face_player()
	return d


# --- a cast: marks, beats ---------------------------------------------------------------------------------------

func _plan_reset(total: int) -> void:
	_mn = 0
	_bn = 0
	_b_total = total
	_fired = 0
	_cast_len = 0.0


## A beat: its marks appear at `paint` on the cast's clock and fall at `fire`.
func _beat(paint: float, fire: float, mul: float, heavy: bool) -> int:
	var k := _bn
	if k >= MAX_BEATS:
		return MAX_BEATS - 1
	_b_paint[k] = paint
	_b_fire[k] = fire
	_b_mul[k] = mul
	_b_heavy[k] = 1 if heavy else 0
	_b_st[k] = 0
	_b_due[k] = 0.0
	_bn += 1
	_cast_len = maxf(_cast_len, fire)
	return k


## One mark of beat `k`. Not painted at all if its middle lies off the court (or barely on it).
func _mark(c: Vector2, r: float, k: int) -> bool:
	if _mn >= MAX_MARKS or not Cfg.ARENA.grow(-r * EDGE_IN).has_point(c):
		return false
	_mc[_mn] = c
	_mr[_mn] = r
	_mk[_mn] = k
	_mn += 1
	return true


## The picture is planned: the shaman begins. Every beat that is due at once goes on the floor now.
func _begin(pat: int) -> void:
	_pat = pat
	_ct = 0.0
	face_player()
	set_state(&"cast")
	for k in _bn:
		if _b_st[k] == 0 and _b_paint[k] <= 0.0:
			_paint_beat(k)
	_fx_wind()
	if _cl_on:
		_cl_due = minf(_cl_due, G.t + CL_JOIN)


## Beat `k`'s marks appear: real warnings, each one a circle that hurts where it is drawn.
func _paint_beat(k: int) -> void:
	var wind := _b_fire[k] - _b_paint[k]
	var first := true
	var dur := wind
	for i in _mn:
		if _mk[i] != k:
			continue
		var t := warn_circle(_mc[i], _mr[i], wind, dmg * _b_mul[k],
				{"knock": KNOCK, "heavy": _b_heavy[k] != 0, "then": _mark_fire.bind(i), "silent": not first})
		dur = t.dur
		first = false
	_b_st[k] = 1
	_b_due[k] = G.t + dur
	if k == 0:
		_wind = dur
	_own_tell()


func _think_cast(dt: float) -> void:
	_ct += dt
	for k in _bn:
		if _b_st[k] == 0 and _ct >= _b_paint[k]:
			_paint_beat(k)
	if _fired >= _b_total:
		if st >= HIT_HOLD:
			_rec = REC_T * _rm
			add_vuln(&"open", REC_VULN, _rec)
			set_state(&"rec")
			_fx_spent()
	elif _ct > _cast_len + 0.8 and telegraphs.is_empty():
		_rest(0.4)                # a warning was lost (the hero died): never stay frozen in a cast


## A mark has fallen (the World calls this on the tick it fires).
func _mark_fire(_landed: bool, i: int) -> void:
	var k := _mk[i]
	if _b_st[k] != 2:
		_beat_fire(k)


## The first mark of a beat has fallen — all of them do on this tick: the strike, and what the
## beat brings after it.
func _beat_fire(k: int) -> void:
	_b_st[k] = 2
	_fired += 1
	var casting := state == &"cast" or state == &"chan"
	if casting:
		set_state(&"chan")
		_look_land()
	_bolts_for(k)
	_fx_beat(k)
	if not casting or world.player.dead:
		return
	match _pat:
		RING:
			if k == 0 and _b_total > 2:
				_plan_ripple()
		SWEEP:
			if k == SW_ROWS - 1 and _b_total > SW_ROWS:
				_plan_back()
		CHECK:
			if k + 1 < _b_total:
				_plan_tiles(k + 1)


## World time the next beat on the floor falls (INF if there is none).
func _next_due() -> float:
	var out := INF
	for k in _bn:
		if _b_st[k] == 1:
			out = minf(out, _b_due[k])
	return out


# --- 가둠 -------------------------------------------------------------------------------------------------------

func _start_ring() -> bool:
	var court := Cfg.ARENA
	var wide := court.size.x
	var hero := Mx.clamp_to_rect(world.player.position, court, Cfg.ARENA_PAD)
	var w := _windup(RING_WIND)
	_plan_reset(3 if _extra() else 2)
	var k0 := _beat(0.0, w, RING_DMG, false)
	# the ring is open toward the shaman (toward the court's middle if it stands too close for that)
	var open := position - hero
	if open.length() < RING_D * wide * 1.15:
		open = court.get_center() - hero
	if open.length() < 2.0:
		open = Vector2(0.0, -1.0)
	_ring_a0 = open.angle()
	for i in range(1, RING_N):
		_mark(hero + Mx.dir(_ring_a0 + TAU * float(i) / float(RING_N)) * (RING_D * wide), RING_R * wide, k0)
	if _mn == 0:
		return false
	var k1 := _beat(CRUSH_AT, w + maxf(CRUSH_GAP * _tm, CRUSH_GAP_MIN), CRUSH_DMG, true)
	_mark(hero, CRUSH_R * wide, k1)
	_ctr = hero
	_begin(RING)
	return true


## The second ring (the ring has just fallen): wide, round the same middle, in the gaps of the first.
func _plan_ripple() -> void:
	var wide := Cfg.ARENA.size.x
	var k := _beat(_ct, _ct + maxf(CRUSH_GAP * _tm, CRUSH_GAP_MIN) + RIPPLE_GAP, RIPPLE_DMG, false)
	var n0 := _mn
	for i in RING_N:
		_mark(_ctr + Mx.dir(_ring_a0 + TAU * (float(i) + 0.5) / float(RING_N)) * (RIPPLE_D * wide), RING_R * wide, k)
	if _mn == n0:
		_bn -= 1                  # none of it is on the court: the cast is over with the middle
		_b_total -= 1
		return
	_paint_beat(k)


# --- 쓸기 -------------------------------------------------------------------------------------------------------

## The column left out of the wall: the one next to the hero's, on the side of the court's middle.
func _hole_for(x: float) -> int:
	var court := Cfg.ARENA
	var cell := court.size.x / float(SW_COLS)
	var col := clampi(int((x - court.position.x) / cell), 0, SW_COLS - 1)
	return clampi(col + (1 if x < court.get_center().x else -1), 0, SW_COLS - 1)


func _wall_row(y: float, hole: int, k: int) -> void:
	var court := Cfg.ARENA
	var cell := court.size.x / float(SW_COLS)
	for c in SW_COLS:
		if c != hole:
			_mark(Vector2(court.position.x + (float(c) + 0.5) * cell, y), SW_R * court.size.x, k)


func _start_sweep() -> bool:
	var court := Cfg.ARENA
	var wide := court.size.x
	var hero := world.player.position
	var w := _windup(SW_WIND)
	_plan_reset(SW_ROWS * (2 if _extra() else 1))
	_sw_dir = 1.0 if position.y <= hero.y else -1.0           # away from the shaman
	var pitch := SW_PITCH * wide
	var r := SW_R * wide
	# the first row falls one row before the hero's; the whole band is slid until it lies on the court
	var y0 := hero.y - _sw_dir * pitch
	var y1 := y0 + _sw_dir * pitch * float(SW_ROWS - 1)
	var lo := court.position.y + r * 0.7
	var hi := court.end.y - r * 0.7
	var slide := maxf(lo - minf(y0, y1), 0.0) - maxf(maxf(y0, y1) - hi, 0.0)
	_sw_y0 = y0 + slide
	var hole := _hole_for(hero.x)
	for j in SW_ROWS:
		_wall_row(_sw_y0 + _sw_dir * pitch * float(j), hole, _beat(0.0, w + SW_GAP * float(j), SW_DMG, false))
	if _mn == 0:
		return false
	_begin(SWEEP)
	return true


## The wall turns round (its last row has just fallen): the same rows, back toward the shaman,
## with the lane next to where the hero stands NOW.
func _plan_back() -> void:
	var wide := Cfg.ARENA.size.x
	var w := maxf(SW_BACK * _tm, SW_BACK_MIN)
	var hole := _hole_for(world.player.position.x)
	for j in SW_ROWS:
		var k := _beat(_ct, _ct + w + SW_GAP * float(j), SW_DMG, false)
		_wall_row(_sw_y0 + _sw_dir * SW_PITCH * wide * float(SW_ROWS - 1 - j), hole, k)
		_paint_beat(k)


# --- 바둑판 ------------------------------------------------------------------------------------------------------

func _start_check() -> bool:
	var court := Cfg.ARENA
	var tile := court.size.x / float(CH_N)
	var hero := world.player.position
	_plan_reset(3 if _extra() else 2)
	# the board: CH_N tiles square, round the hero, slid along the court until it lies on it
	_ch_y0 = clampf(hero.y - tile * float(CH_N) * 0.5, court.position.y, maxf(court.position.y, court.end.y - tile * float(CH_N)))
	var hi := clampi(int((hero.x - court.position.x) / tile), 0, CH_N - 1)
	var hj := clampi(int((hero.y - _ch_y0) / tile), 0, CH_N - 1)
	_ch_par = (hi + hj) % 2                                    # the tile under the hero falls first
	var k := _beat(0.0, _windup(CH_WIND), CH_DMG, false)
	_tiles(_ch_par, k)
	if _mn == 0:
		return false
	_begin(CHECK)
	return true


func _tiles(par: int, k: int) -> void:
	var court := Cfg.ARENA
	var tile := court.size.x / float(CH_N)
	for j in CH_N:
		for i in CH_N:
			if (i + j) % 2 == par:
				_mark(Vector2(court.position.x + (float(i) + 0.5) * tile, _ch_y0 + (float(j) + 0.5) * tile), CH_R * court.size.x, k)


## Beat `n` of the board (the beat before it has just fallen): the other tiles.
func _plan_tiles(n: int) -> void:
	var k := _beat(_ct, _ct + maxf(CH_GAP * _tm, CH_GAP_MIN), CH_DMG, false)
	_tiles((_ch_par + n) % 2, k)
	_paint_beat(k)


# --- 부름 -------------------------------------------------------------------------------------------------------

func _adds_alive() -> int:
	var n := 0
	for i in range(_adds.size() - 1, -1, -1):
		var e := _adds[i]
		if not is_instance_valid(e) or e.dead:
			_adds.remove_at(i)
		else:
			n += 1
	return n


func _start_call() -> bool:
	if _adds_alive() > 0 or world.alive_count() - 1 >= ADD_CAP or not EnemyDB.exists(CALL_KIND):
		return false
	face_player()
	_pat = CALL
	_ct = 0.0
	_wind = maxf(CALL_WIND * _tm, WIND_MIN)
	set_state(&"call")
	_fx_wind()
	return true


## Where charm `i` lands: to either side of the line to the hero, on the court, never on top of him.
func _call_spot(i: int) -> Vector2:
	var wide := Cfg.ARENA.size.x
	var v := to_player()
	var dir := v.normalized() if v.length() > 2.0 else Vector2(float(facing), 0.0)
	var at := position + dir.rotated(0.95 * (1.0 if i % 2 == 0 else -1.0)) * (CALL_D * wide)
	at = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD + 30.0)
	return world.clear_of_hero(at, CALL_CLEAR * wide)


func _call_go() -> void:
	for i in CALL_N:
		var at := _call_spot(i)
		var e := world.spawn_enemy(CALL_KIND, at, {"delay": 0.16 + 0.1 * float(i)})
		if e != null:
			_adds.append(e)
		_fx_charm(at)
	_rec = CALL_REC * _rm
	add_vuln(&"open", REC_VULN, _rec)
	set_state(&"call_rec")
	_look_land()
	_fx_call()


# --- the hop --------------------------------------------------------------------------------------------------

## The best landing spot: as far from the hero as a hop goes — straight away from him if the court
## allows, else round to a side, else clean over his head.
func _hop_spot() -> Vector2:
	var room := _room()
	var target := world.player.position
	var v := position - target
	var away := v.normalized() if v.length() > 2.0 else Vector2(0.0, -1.0)
	var far := HOP_D * Cfg.ARENA.size.x
	var best := position
	var best_d := -1.0
	for i in 7:
		var ang := deg_to_rad(55.0) * float((i + 1) / 2) * (_side if i % 2 == 1 else -_side)
		var at := Mx.clamp_to_rect(position + away.rotated(ang) * far, room)
		var score := at.distance_to(target) - 24.0 * float((i + 1) / 2)
		if score > best_d:
			best_d = score
			best = at
	return best


## How high a hop from `a` to `b` may go: HOP_H of the court's width, less wherever that would
## carry its head over the court's top line (the arc is tried at eleven moments of the flight).
func _hop_height(a: Vector2, b: Vector2) -> float:
	var h := HOP_H * Cfg.ARENA.size.x
	var line := head_line()       # where its feet are when its head is just under the top line
	for i in range(1, 12):
		var u := float(i) / 12.0
		var y := lerpf(a.y, b.y, Mx.ease(Mx.E.IN_OUT_QUAD, u))
		h = minf(h, maxf(0.0, y - line) / (4.0 * u * (1.0 - u)))
	return h


func _start_hop() -> bool:
	var spot := _hop_spot()
	var wide := Cfg.ARENA.size.x
	if spot.distance_to(world.player.position) < dist_to_player() + HOP_MIN * wide:
		_hop_ready = G.t + 1.5    # nowhere better to be: it stays and takes it
		return false
	_near_t = 0.0
	_hop_ready = G.t + HOP_CD * (P2_PACE if _p2 else 1.0)
	_from = position
	_to = spot
	_hop_h = _hop_height(_from, _to)
	face_player()
	set_state(&"hop_tell")
	_fx_hop_tell()
	return true


# --- half HP: the cloud ----------------------------------------------------------------------------------------

func _start_phase() -> void:
	_p2 = true
	_turn = 0
	face_player()
	set_state(&"phase")
	_fx_reel()


## The cloud leaves its head.
func _cloud_out() -> void:
	_hat_on = false
	_cl_on = true
	_cl_state = CL_RISE
	_cl_t = 0.0
	_cl_pos = position
	_cl_vel = Vector2.ZERO
	_cl_alt = HAT_AT
	_cl_due = G.t + PHASE_TIME * (1.0 - PHASE_AT) + 1.0
	_cloud_nodes()
	_fx_throw()


## Once per world tick (stunned or not: the cloud is its own thing).
func _cloud_tick(dt: float) -> void:
	if not _cl_on:
		return
	_cl_t += dt
	var wide := Cfg.ARENA.size.x
	var high := CL_ALT * wide
	match _cl_state:
		CL_RISE:
			var u := clampf(_cl_t / CL_RISE_T, 0.0, 1.0)
			_cl_alt = lerpf(HAT_AT, high, Mx.ease(Mx.E.OUT_BACK, u))
			if _cl_t - dt < CL_PUFF * CL_RISE_T and _cl_t >= CL_PUFF * CL_RISE_T:
				_fx_puff()
			if u >= 1.0:
				_cl_state = CL_FOLLOW
				_cl_t = 0.0
		CL_FOLLOW:
			_cl_alt = high + sin(G.t * 2.1) * 5.0
			var pl := world.player
			if not pl.dead:
				var v := pl.position - _cl_pos
				var far := v.length()
				# left behind (he ran after the shaman): it hurries, and slows to its drift as it closes in
				var pace := lerpf(CL_SPEED, CL_FAR_SPEED, clampf((far / wide - CL_CLOSE) / (CL_FAR - CL_CLOSE), 0.0, 1.0)) * wide
				var want := v / far * pace if far > 24.0 else Vector2.ZERO
				_cl_vel = Mx.damp_v(_cl_vel, want, 3.0, dt)
				_cl_pos = Mx.clamp_to_rect(_cl_pos + _cl_vel * dt, Cfg.ARENA, Cfg.ARENA_PAD + 12.0)
				# it lets go over the hero, never over an empty floor: its mark is a question or it is not painted
				if G.t >= _cl_due and far <= CL_REACH * wide and state != &"phase" and state != &"hop" \
						and _refuge_ok(_cl_pos, CL_R * wide, maxf(CL_WIND * _tm, CL_WIND_MIN)):
					_cloud_strike()
		CL_CHARGE:
			_cl_alt = high
			_cl_vel = Vector2.ZERO
			if _cl_tele == null or _cl_tele.cancelled:
				_cl_tele = null
				_cl_state = CL_FOLLOW
				_cl_t = 0.0
				_cl_due = G.t + 1.0
		CL_REST:
			_cl_alt = high
			if _cl_t >= CL_REST_T:
				_cl_state = CL_FOLLOW
				_cl_t = 0.0
		CL_GONE:
			if _cl_t >= CL_GONE_T:
				_cl_on = false
	_cloud_show()


## The cloud's own bolt: one circle under it, where it hangs NOW (it does not move while it fills).
func _cloud_strike() -> void:
	var t := Telegraph.new()
	t.owner = self
	t.shape = Telegraph.Shape.CIRCLE
	t.pos = _cl_pos
	t.r = CL_R * Cfg.ARENA.size.x
	t.dur = maxf(CL_WIND * _tm, CL_WIND_MIN)
	t.amount = dmg * CL_DMG
	t.knock = KNOCK
	t.then = _cloud_fire
	world.add_telegraph(t)
	_cl_tele = t
	_cl_state = CL_CHARGE
	_cl_t = 0.0
	_cl_due = G.t + CL_ALONE
	_fx_cloud_tell()


func _cloud_fire(_landed: bool) -> void:
	var r := CL_R * Cfg.ARENA.size.x
	_cl_tele = null
	if not _cl_on or _cl_state == CL_GONE:
		return
	_cl_state = CL_REST
	_cl_t = 0.0
	_cl_due = G.t + CL_ALONE
	var i0 := _bolt_put(_cl_pos + Vector2(0.0, -_cl_alt + 8.0), _cl_pos, r)
	_bolts_show(i0, 1)
	_fx_cloud_bolt()


## Is there still a spot for a hero ON FOOT if the cloud marks `c` (radius `r`, falling in `wind`
## seconds)? It looks at where he stands and at three rings of spots round him, as far as he can
## walk before the first of the shaman's marks falls: one of them must be on the court and clear
## of the cloud's mark and of every mark that falls before it or shortly after. If there is none,
## the cloud waits.
func _refuge_ok(c: Vector2, r: float, wind: float) -> bool:
	var hero := world.player.position
	var court := Cfg.ARENA.grow(-Cfg.ARENA_PAD)
	var pad := Cfg.PLAYER_RADIUS + 10.0
	var soon := wind
	for t: Telegraph in world.telegraphs:
		if t.owner == self and not t.fired and not t.cancelled:
			soon = minf(soon, t.dur - t.t)
	var reach := maxf(0.0, (soon - REACT) * WALK)
	for ring in 4:
		var rho := REFUGE_STEP * float(ring)
		if rho > reach + 0.5:
			break
		var n := 1 if ring == 0 else 12
		for a in n:
			var p := hero + Mx.dir(TAU * float(a) / float(n)) * rho
			if not court.has_point(p) or p.distance_to(c) <= r + pad:
				continue
			var clear := true
			for t: Telegraph in world.telegraphs:
				if t.owner != self or t.fired or t.cancelled or t.dur - t.t > wind + 0.6:
					continue
				if t.contains(p, pad * 2.0):
					clear = false
					break
			if clear:
				return true
	return false


# --- hits, death ----------------------------------------------------------------------------------------------------

func apply_hit(h: Hit) -> void:
	super.apply_hit(h)
	if h.src != &"dot" and not dead:
		_look_hurt(h)


## The base would swell the body and pop it within 0.15 s. A boss falls first: tick() stages the
## fall (DEATH_TIME) and only then hands the body to the World to pop.
func on_death(_h: Hit) -> void:
	if _cl_tele != null:
		_cl_tele.cancel()
		_cl_tele = null
	if _cl_on and _cl_state != CL_GONE:
		_cl_state = CL_GONE
		_cl_t = 0.0
		_fx_cloud_gone()
	dying_t = -1.0
	_death_t = 0.0
	stun_t = 0.0
	stagger_t = 0.0
	push = Vector2.ZERO
	set_state(&"death")
	_look_land()
	_fx_reel()


func tick(dt: float) -> void:
	if _death_t < 0.0:
		super.tick(dt)
		_cloud_tick(dt)
		_look_tick(dt)
		return
	var before := _death_t
	_death_t += dt
	st += dt
	if _alt > 0.0:
		_alt = maxf(0.0, _alt - Cfg.GRAVITY * (0.25 + 1.6 * _death_t) * dt)     # struck out of a hop: it drops
	if before < DEATH_DROP * DEATH_TIME and _death_t >= DEATH_DROP * DEATH_TIME:
		_fx_staff_drop()
	if before < DEATH_SIT * DEATH_TIME and _death_t >= DEATH_SIT * DEATH_TIME:
		_fx_sit()
	tick_body(dt)
	_cloud_tick(dt)
	_look_tick(dt)
	if _death_t >= DEATH_TIME:
		_fx_gone()
		dying_t = 0.15            # the World pops what is left on this same tick (Feel.enemy_burst)
	queue_redraw()


func air_h() -> float:
	return maxf(z, _alt)


# ======== LOOK ========
# Everything below is presentation: the figure, its poses, its effects. Nothing here changes
# what hits whom.
#
# The figure stands on the Rig's skeleton (Rig.solve) at FIG times the hero's size and is inked
# here: a long white robe drawn as ONE closed outline from hem to collar, two bell sleeves with
# hanging cuffs, a small white face with a pointed beard, and over it the CLOUD — a solid ink lump
# it wears like a hat, sprung so that it bobs a beat behind the head. A staff with a ring and two
# paper streamers. RED is only ever the threat: the staff's ring (and a bolt drawn on the cloud)
# from the moment marks appear until the last of them has fallen.

const FIG := 1.42                 # x the hero's skeleton
const RUN_PX := 0.052             # run-cycle phase per px walked
const LW_SHARE := 0.7             # its line, as a share of the house line (Rig.LW)
const HEAD_RAD := 20.0
const HAT_W := 62.0               # the cloud on its head: half width ...
const HAT_H := 60.0               # ... and height
const HAT_SEAT := 0.46            # of the head's radius above its middle: where the hat sits
const HAT_AT := 150.0             # about how high the hat sits (where the loose cloud starts from)
const HAT_SLACK := 15.0           # how far the hat may trail the head
const STAFF_UP := 60.0            # the staff above the fist ...
const STAFF_LOW := 112.0          # ... and below it
const RING_RAD := 14.0
const STREAM := 42.0              # the tassel under the ring
const SLEEVE_W := 15.0            # half a sleeve's mouth
const CUFF := 22.0                # how far its lower corner hangs
const WHISK := 40.0               # the whiskers
const STAFF_LEAN := 30.0          # px its fist may get ahead of the staff's butt before the staff is set down anew
const STAFF_SET_T := 0.14         # ... which takes this long
const HEM_UP := 6.0               # the hem clears the floor by this
const HOSE_N := 8
const BLEND_IN := 0.09            # a new move starts from the pose the last one was drawn in
const CL_HALF := 86.0             # the loose cloud: half width ...
const CL_TALL := 84.0             # ... and height
const CL_LW := 6.5
const F_FLAT := 10                # (a face beyond Kit's moods: two tired lines)
const PART_CLOUD := 0
const PART_SHADE := 1

## The robe's half widths at its six levels (hem, knee, hip, waist, shoulders, collar): back, front.
const ROBE_B: Array[float] = [31.0, 25.0, 16.5, 14.0, 19.0, 10.0]
const ROBE_F: Array[float] = [34.0, 26.0, 17.5, 15.0, 18.0, 10.0]

## The cloud: a lumpy outline (three lobes over a flatter belly), unit size, standing on (0, 0).
static var CLOUD: PackedVector2Array = _cloud_shape()
static var _hb: PackedVector2Array = PackedVector2Array()        # scratch: one hose / streamer / bolt at a time
static var _rb: PackedVector2Array = PackedVector2Array()        # scratch: the robe's corners ...
static var _rs: PackedVector2Array = PackedVector2Array()        # ... its outline, once cut ...
static var _rs2: PackedVector2Array = PackedVector2Array()       # ... and twice
static var _cb: PackedVector2Array = PackedVector2Array()        # scratch: a cloud's outline
static var _sb: PackedVector2Array = PackedVector2Array()        # scratch: a sleeve's corners ...
static var _ss: PackedVector2Array = PackedVector2Array()        # ... and its outline

var _tp := Rig.new_pose()         # target pose: the clip (or the idle / run built in code)
var _sp := Rig.new_pose()         # shown pose: the target plus what the springs still owe it
var _bp := Rig.new_pose()         # the target when the state last changed (blend-in)
var _mo := Rig.Motion.new()
var _jo := Rig.Joints.new()
var _blend: float = 0.0
var _ouch: float = 0.0            # 0..1.6 a hit's flinch, running out
var _ouch_way: float = -1.0
var _tell: float = 0.0            # > 0: marks have just appeared, the staff's ring pops
var _posed: bool = false          # dev: posed by hand (sheet_pose), not by a fight
var _now: float = 0.0             # the figure's own clock (sways, shivers)
var _flr: float = 1.0             # figure space: the floor under the figure being drawn
var _ci: CanvasItem = null        # what is being drawn on
# things that hang and trail: sprung in the WORLD, kept as offsets in figure space for the drawing
var _spr_on: bool = false
var _hat_p: Vector2 = Vector2.ZERO
var _hat_v: Vector2 = Vector2.ZERO
var _hat_o: Vector2 = Vector2.ZERO    # the hat, off its place on the head
var _str_p: Vector2 = Vector2.ZERO
var _str_v: Vector2 = Vector2.ZERO
var _str_o: Vector2 = Vector2.ZERO    # the streamers' free end, off straight down
var _clo_p: Vector2 = Vector2.ZERO
var _clo_v: Vector2 = Vector2.ZERO
var _clo_o: Vector2 = Vector2.ZERO    # cloth (hem, cuffs, beard), off straight down
var _free: float = 1.0            # the staff: 1 = swung by the pose, 0 = a walking stick set down on the floor
var _butt_on: bool = false
var _butt_x: float = 0.0          # world x its butt is set down at ...
var _butt_from: float = 0.0       # ... and where it was lifted from
var _butt_t: float = 1.0          # 0..1 through being set down anew
var _sdir: Vector2 = Vector2(0.0, -1.0)   # figure space: from the fist toward the ring
var _slow: float = 100.0          # ... and how much staff there is below the fist
var _staff_gone: float = -1.0     # death: world seconds since the staff left its fist (< 0: it holds it)
var _staff_way: float = 1.0       # ... and which way it tips: +1 forward, -1 back (never out over a side wall)
var _staff_at: Vector2 = Vector2.ZERO   # figure space: where its butt stood then
# bolts that have fallen: a ring of records, painted by one effect per beat
var _bz_a: PackedVector2Array = PackedVector2Array()
var _bz_b: PackedVector2Array = PackedVector2Array()
var _bz_r: PackedFloat32Array = PackedFloat32Array()
var _bz_i: int = 0
var _hop_gen: int = 0
var _cl_node: Node2D = null
var _cl_shade: Node2D = null
var _cl_sq: Vector2 = Vector2.ONE     # the loose cloud's squash
var _cl_demo: bool = false        # dev: draw the loose cloud beside a posed figure


## A child that is drawn on its own layer (the loose cloud over the figures, its mark under them).
class Part extends Node2D:
	var boss: Node2D = null
	var what: int = 0

	func _draw() -> void:
		if boss != null and is_instance_valid(boss):
			boss.call(&"_paint_part", self, what)


static func _cloud_shape() -> PackedVector2Array:
	# the union of a few discs, walked round from its middle: every point of the outline is seen
	# from there, so it can be filled as a fan
	var cs := [Vector2(0.04, -0.66), Vector2(-0.44, -0.54), Vector2(0.5, -0.56), Vector2(-0.76, -0.33), Vector2(0.8, -0.3),
		Vector2(-0.34, -0.27), Vector2(0.34, -0.27), Vector2(0.0, -0.25)]
	var rs := [0.37, 0.3, 0.29, 0.24, 0.21, 0.27, 0.27, 0.25]
	var mid := Vector2(0.0, -0.46)
	var n := 72
	var out := PackedVector2Array()
	out.resize(n)
	var lo := Vector2(9.0, 9.0)
	var hi := Vector2(-9.0, -9.0)
	for i in n:
		var d := Vector2.RIGHT.rotated(TAU * float(i) / float(n))
		var far := 0.05
		for k in cs.size():
			var c: Vector2 = cs[k]
			var rr: float = rs[k]
			var oc := c - mid
			var b := oc.dot(d)
			var disc := b * b - oc.length_squared() + rr * rr
			if disc >= 0.0:
				far = maxf(far, b + sqrt(disc))
		out[i] = mid + d * far
		lo = Vector2(minf(lo.x, out[i].x), minf(lo.y, out[i].y))
		hi = Vector2(maxf(hi.x, out[i].x), maxf(hi.y, out[i].y))
	# to the unit box Kit.blob wants: x -1..1, y 0 (its base) .. -1 (its top)
	for i in n:
		out[i] = Vector2((out[i].x - (lo.x + hi.x) * 0.5) / ((hi.x - lo.x) * 0.5), (out[i].y - hi.y) / (hi.y - lo.y))
	return out


func _look_setup() -> void:
	body_col = Pal.ENEMY
	_ci = self
	_mo.gain = 0.9
	if _hb.size() < 16:
		_hb.resize(16)
		_rb.resize(12)
		_rs.resize(24)
		_rs2.resize(48)
		_sb.resize(6)
		_ss.resize(12)
	if _cb.size() < CLOUD.size():
		_cb.resize(CLOUD.size())
	if _bz_a.size() < BOLT_N:
		_bz_a.resize(BOLT_N)
		_bz_b.resize(BOLT_N)
		_bz_r.resize(BOLT_N)
	Rig.sample(Clips.ENTER, 0.0, _tp)
	Rig.copy(_sp, _tp)
	Rig.copy(_bp, _tp)


func set_state(s: StringName) -> void:
	Rig.copy(_bp, _tp)
	_blend = BLEND_IN
	super.set_state(s)


## A strike has just landed (called on the tick the marks fall): show its drawing NOW, not a
## blend toward it — the staff is down on the very frame the circles flash.
func _look_land() -> void:
	_blend = 0.0
	_look_tick(0.0)


func _look_hurt(h: Hit) -> void:
	var big := h.feel == &"heavy" or h.feel == &"blade_heavy" or h.feel == &"skill" or h.feel == &"blast" or h.crit
	_ouch = minf(_ouch + (1.0 if big else 0.55), 1.6)
	var d := h.dir if h.dir != Vector2.ZERO else position - h.origin
	_ouch_way = -1.0 if d.x * float(facing) <= 0.0 else 1.0
	_hat_v += Vector2(signf(d.x) * 140.0, -120.0) * (1.0 if big else 0.6)      # the hat jumps


## The staff's ring is the threat's colour while any of the cast's marks is on the floor.
func _hot() -> bool:
	if state != &"cast" and state != &"chan":
		return false
	for k in _bn:
		if _b_st[k] == 1:
			return true
	return false


## Once per world tick: the pose for this instant, and everything that hangs from it.
func _look_tick(dt: float) -> void:
	_now += dt
	if _tell > 0.0:
		_tell -= dt
	if _staff_gone >= 0.0:
		_staff_gone += dt
	_pose_target()
	if st < _blend and _blend > 0.0:
		Rig.blend(_tp, _bp, _tp, Mx.ease(Mx.E.OUT_CUBIC, st / _blend))
	if _ouch > 0.0:
		# struck: the head snaps away from the blow and the chest gives; the springs do the rest
		var k := _ouch
		_tp[Rig.HEAD] += 16.0 * k * _ouch_way
		_tp[Rig.TORSO] += 7.0 * k * _ouch_way
		_tp[Rig.SPINE] -= 6.0 * k
		_tp[Rig.SQUASH] -= 0.05 * k
		_ouch = maxf(0.0, _ouch - dt * 5.5)
	Rig.follow(_mo, _tp, _sp, dt)
	Rig.solve(_sp, _jo, FIG, dt)
	_staff_tick(dt)
	_springs(dt)


## Figure space (facing right, feet at the origin) → world.
func _out(p: Vector2) -> Vector2:
	return position + Vector2(p.x * float(facing), p.y - _alt - z)


## ... and back.
func _in(p: Vector2) -> Vector2:
	var d := p - position
	return Vector2(d.x * float(facing), d.y + _alt + z)


## Figure space: where the hat sits on the head.
func _hat_seat() -> Vector2:
	return _jo.p[Rig.J_HEAD] + _jo.head_ax * (HEAD_RAD * HAT_SEAT)


## Figure space: the middle of the staff's ring.
func _ring_mid() -> Vector2:
	return _jo.hand(true) + _sdir * (STAFF_UP + RING_RAD - 2.0)


## The staff. In a cast it is swung by the pose (the fist's own angle). Standing and walking it is
## a WALKING STICK: its butt stays where it was set down on the floor while the body moves past it,
## and when the fist has got too far from it, it is lifted and set down again a step on.
func _staff_tick(dt: float) -> void:
	var hand := _jo.hand(true)
	var posed := _jo.weapon_dir(true)
	var reach := STAFF_LOW
	if posed.y < -0.05:
		reach = clampf((_alt - hand.y) / -posed.y, 8.0, STAFF_LOW)
	var to := 0.0 if state == &"idle" and _death_t < 0.0 and not preview else 1.0
	_free = to if dt <= 0.0 else Mx.damp(_free, to, 16.0, dt)
	var hand_x := position.x + hand.x * float(facing)
	if to > 0.5 or not _butt_on or dt <= 0.0:
		# carried: remember where its butt is, for when it is set down
		_butt_on = true
		_butt_x = position.x + (hand.x - posed.x * reach) * float(facing)
		_butt_from = _butt_x
		_butt_t = 1.0
	elif _butt_t < 1.0:
		_butt_t = minf(1.0, _butt_t + dt / STAFF_SET_T)
	elif absf(hand_x - _butt_x) > STAFF_LEAN:
		_butt_from = _butt_x
		_butt_x = hand_x + signf(hand_x - _butt_x) * STAFF_LEAN * 0.7
		_butt_t = 0.0
	var k := Mx.ease(Mx.E.OUT_CUBIC, _butt_t)
	var butt := Vector2((lerpf(_butt_from, _butt_x, k) - position.x) * float(facing), _alt - sin(PI * _butt_t) * 10.0)
	var v := hand - butt
	var plen := v.length()
	var pdir := v / plen if plen > 4.0 else Vector2(0.0, -1.0)
	_sdir = Vector2.from_angle(lerp_angle(pdir.angle(), posed.angle(), _free))
	_slow = lerpf(clampf(plen, 40.0, STAFF_LOW + 26.0), reach, _free)


## The hat, the streamers and the cloth are dragged along by three springs that live in the world:
## they trail when the body moves, swing through when it stops, and bob a beat behind every pose.
func _springs(dt: float) -> void:
	var hat_rest := _out(_hat_seat())
	var ring := _ring_mid()
	var str_rest := _out(ring + Vector2(0.0, STREAM))
	var clo_rest := _out(Vector2.ZERO)
	if not _spr_on or dt <= 0.0 or hat_rest.distance_squared_to(_hat_p) > 250000.0:
		if not _spr_on or dt > 0.0 or _posed:
			_spr_on = true
			_hat_p = hat_rest
			_hat_v = Vector2.ZERO
			_str_p = str_rest
			_str_v = Vector2.ZERO
			_clo_p = clo_rest
			_clo_v = Vector2.ZERO
	else:
		var h := minf(dt, 0.034)
		_hat_v += ((hat_rest - _hat_p) * 560.0 - _hat_v * 15.0) * h
		_hat_p += _hat_v * h
		var off := _hat_p - hat_rest
		if off.length() > HAT_SLACK:
			_hat_p = hat_rest + off.normalized() * HAT_SLACK
		_str_v += ((str_rest - _str_p) * 150.0 - _str_v * 8.0) * h
		_str_p += _str_v * h
		var hang := _str_p - _out(ring)
		if hang.length() > STREAM * 1.3:
			_str_p = _out(ring) + hang.normalized() * (STREAM * 1.3)      # paper does not stretch
		_clo_v += ((clo_rest - _clo_p) * 190.0 - _clo_v * 11.0) * h
		_clo_p += _clo_v * h
		var lag := _clo_p - clo_rest
		if lag.length() > 20.0:
			_clo_p = clo_rest + lag.normalized() * 20.0
	_hat_o = _in(_hat_p) - _hat_seat()
	_str_o = _in(_str_p) - (ring + Vector2(0.0, STREAM))
	_clo_o = _in(_clo_p)


## The mark on the floor stays until it is ON it (the base takes it away when a body sprouts).
func spawn_mark() -> float:
	if not preview and not _entered and spawn_delay <= 0.0 and (state != &"spawn" or st / SPAWN_TIME >= POP_FROM):
		return 1.0
	return super.spawn_mark()


func _wind_clip() -> Array:
	return Clips.RING_WIND if _pat == RING else (Clips.SWEEP_WIND if _pat == SWEEP else Clips.CHECK_WIND)


func _hit_clip() -> Array:
	return Clips.RING_HIT if _pat == RING else (Clips.SWEEP_HIT if _pat == SWEEP else Clips.CHECK_HIT)


func _pose_target() -> void:
	var out := _tp
	match state:
		&"spawn":
			Rig.sample(Clips.ENTER, 0.0, out)
		&"enter":
			Rig.sample(Clips.ENTER, clampf(st / ENTER_TIME, 0.0, 1.0), out)
		&"cast":
			var u := clampf(_ct / maxf(_wind, 0.01), 0.0, 1.0)
			Rig.sample(_wind_clip(), u, out)
			if _pat == RING:
				_stir(out, u)
			_shiver(out, u)
		&"chan":
			Rig.sample(_hit_clip(), clampf(st / HIT_T, 0.0, 1.0), out)
			# the breath before the next beat: the staff comes up off the floor
			var tn := _next_due() - G.t
			if tn < ANT_T and _fired < _b_total:
				var k := Mx.ease(Mx.E.OUT_CUBIC, clampf(1.0 - tn / ANT_T, 0.0, 1.0))
				Rig.blend(out, out, Clips.SWEEP_UP if _pat == SWEEP else Clips.BEAT_UP, k)
		&"rec":
			var u2 := clampf(st / maxf(_rec, 0.01), 0.0, 1.0)
			Rig.sample(Clips.REC, u2, out)
			if u2 > 0.08 and u2 < 0.66:
				_pant(out, 1.0)
		&"call":
			var u3 := clampf(_ct / maxf(_wind, 0.01), 0.0, 1.0)
			Rig.sample(Clips.CALL_WIND, u3, out)
			_shiver(out, u3)
		&"call_rec":
			Rig.sample(Clips.CALL_HIT, clampf(st / maxf(_rec, 0.01), 0.0, 1.0), out)
		&"hop_tell":
			var u4 := clampf(st / HOP_TELL_T, 0.0, 1.0)
			Rig.sample(Clips.HOP_TELL, u4, out)
			_shiver(out, u4)
		&"hop":
			Rig.sample(Clips.HOP_AIR, clampf(st / HOP_T, 0.0, 1.0), out)
		&"hop_land":
			Rig.sample(Clips.HOP_LAND, clampf(st / HOP_LAND_T, 0.0, 1.0), out)
		&"phase":
			var u5 := clampf(st / PHASE_TIME, 0.0, 1.0)
			Rig.sample(Clips.PHASE, u5, out)
			if u5 > 0.26 and u5 < PHASE_AT - 0.02:
				_shiver(out, 1.0)
			elif u5 > PHASE_AT + 0.06 and u5 < 0.86:
				_shiver(out, 0.25)        # the held pose is alive
		&"death":
			var u6 := clampf(_death_t / DEATH_TIME, 0.0, 1.0)
			Rig.sample(Clips.DEATH, u6, out)
			if u6 > 0.36 and u6 < DEATH_DROP:
				_pant(out, 1.4)
		_:
			if stun_t > 0.0 and not preview:
				Rig.copy(out, Clips.STUN)
				_pant(out, 0.7)
			elif _moving:
				Rig.run(out, Clips.RUN, _walked * RUN_PX, Clips.RUN_STYLE)
			else:
				Rig.idle(out, Clips.STAND, _now + float(seed_id % 17), 1.25)
				out[Rig.WEAPON_F] += sin(_now * 1.3) * 2.5


## A held wind-up is never a frozen drawing: it trembles, harder toward the end.
func _shiver(out: PackedFloat32Array, u: float) -> void:
	var k := 0.4 + 1.6 * u * u
	var s1 := sin(_now * 61.0)
	var s2 := sin(_now * 47.0 + 1.3)
	out[Rig.ARM_F] += s1 * 1.4 * k
	out[Rig.ARM_B] -= s2 * 1.4 * k
	out[Rig.WEAPON_F] += s2 * 2.0 * k
	out[Rig.HEAD] += s1 * 0.6 * k


## 가둠: the staff is stirred round over its head, faster as the marks fill.
func _stir(out: PackedFloat32Array, u: float) -> void:
	var k := clampf((u - 0.2) * 4.0, 0.0, 1.0)
	var a := _now * 11.0
	out[Rig.WEAPON_F] += sin(a) * 26.0 * k
	out[Rig.ARM_F] += cos(a) * 7.0 * k
	out[Rig.ARM_B] += cos(a + 0.6) * 6.0 * k
	out[Rig.TORSO] += sin(a) * 2.0 * k


## Out of breath: the back heaves.
func _pant(out: PackedFloat32Array, k: float) -> void:
	var br := sin(_now * 9.0)
	out[Rig.SPINE] += br * 4.0 * k
	out[Rig.TORSO] += br * 1.6 * k
	out[Rig.HEAD] -= br * 3.0 * k
	out[Rig.SQUASH] += br * 0.014 * k


func _face_now() -> int:
	if _death_t >= 0.0 or _ouch > 0.5:
		return Kit.OUCH
	match state:
		&"rec":
			return F_FLAT if st < 0.66 * _rec else Kit.ANGRY
		&"call_rec":
			return Kit.ANGRY
		&"hop_tell", &"hop_land":
			return Kit.SHUT
		&"hop":
			return Kit.OUCH
		&"phase":
			var u := st / PHASE_TIME
			return Kit.OUCH if u < 0.26 else (Kit.SHUT if u < PHASE_AT else Kit.ANGRY)
		&"idle":
			if stun_t > 0.0:
				return Kit.SHUT
			return Kit.ANGRY if _p2 else Kit.CALM
	return Kit.ANGRY


func draw_body() -> void:
	if preview:
		_pose_target()
		Rig.copy(_sp, _tp)
		Rig.solve(_sp, _jo, FIG, 0.0)
		_staff_tick(0.0)
	if not preview and not _posed and (state == &"spawn" or not _entered):
		return                                # not here yet: only its mark is, until it lands on it
	_ci = self
	if _posed and _cl_demo:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_draw_cloud(self, _cl_pos - position)
	Kit.begin(self, true)
	Kit.lw = Rig.LW * LW_SHARE / maxf(draw_scale, 0.01)
	draw_set_transform(draw_at + Vector2(0.0, -_alt), 0.0, Vector2(float(facing) * draw_scale * draw_sq.x, draw_scale * draw_sq.y))
	_flr = _alt + 1.0
	_draw_fig(_jo, _hot() and not Kit.solid, _face_now())


## The figure on joints `jj`, in the colours Kit holds right now.
func _draw_fig(jj: Rig.Joints, hot: bool, face: int) -> void:
	var p := jj.p
	var pop := 1.4 if _tell > 0.0 and hot else 1.0
	var air := clampf(_alt / 70.0, 0.0, 1.0)
	# the far sleeve
	_sleeve(p[Rig.J_SH_B], p[Rig.J_EL_B], p[Rig.J_HA_B], jj.sw[1])
	if state == &"call":
		_charms(p[Rig.J_EL_B], p[Rig.J_HA_B])
	# the feet: two slippers under the hem
	_foot(p[Rig.J_KN_B], p[Rig.J_FT_B])
	_foot(p[Rig.J_KN_F], p[Rig.J_FT_F])
	_robe(jj, air)
	_head(jj, face, hot, pop)
	# the staff, and over it the sleeve that holds it
	if _staff_gone < 0.0:
		_staff(p[Rig.J_HA_F], _sdir, _slow, hot, pop)
	else:
		_staff_fall()
	_sleeve(p[Rig.J_SH_F], p[Rig.J_EL_F], p[Rig.J_HA_F], jj.sw[0])


## A quadratic curve a → b bent by `ctrl`: fills the scratch buffer (HOSE_N points).
func _curve3(a: Vector2, ctrl: Vector2, b: Vector2) -> void:
	for i in HOSE_N:
		var u := float(i) / float(HOSE_N - 1)
		_hb[i] = a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)


## The scratch curve as cloth: outlined, white inside.
func _hose(w0: float, w1: float) -> void:
	Ink.path(_ci, _hb, w0, Kit.line, w1, HOSE_N)
	Ink.path(_ci, _hb, maxf(w0 - Kit.lw * 2.0, 0.6), Kit.fill, maxf(w1 - Kit.lw * 2.0, 0.6), HOSE_N)


## An arm: a wide sleeve, ONE outline from the shoulder out to its mouth — narrow at the shoulder,
## open at the wrist, its lower corner hanging (and swinging a beat behind the arm) — and a dark fist.
func _sleeve(a: Vector2, e: Vector2, b: Vector2, swell: float) -> void:
	var du := (e - a).normalized()
	var df := (b - e).normalized()
	if df == Vector2.ZERO:
		df = Vector2(0.0, 1.0)
	if du == Vector2.ZERO:
		du = df
	var nu := Vector2(-du.y, du.x)
	var nf := Vector2(-df.y, df.x)
	var s := 1.0 if nf.y >= 0.0 else -1.0                  # the side of the forearm that faces the floor
	var ne := nu + nf
	ne = ne.normalized() if ne.length() > 0.3 else nf
	var mouth := SLEEVE_W * (1.0 + 0.35 * swell)
	var hang := CUFF * (0.2 + 0.8 * absf(df.x))
	var tip := b + nf * (s * mouth) + Vector2(_clo_o.x * 0.8, hang - absf(_clo_o.x) * 0.2)
	tip.y = minf(tip.y, _flr - 3.0)                        # a cuff lies on the floor rather than hang through it
	_sb[0] = a - nu * (s * 7.0) - du * 3.0
	_sb[1] = e - ne * (s * 8.0)
	_sb[2] = b - nf * (s * mouth * 0.75) + df * 3.0
	_sb[3] = tip
	_sb[4] = e + ne * (s * 9.0) + Vector2(0.0, hang * 0.15)
	_sb[5] = a + nu * (s * 7.0) - du * 3.0
	Ink.quad(_ci, _sb[0], _sb[1], _sb[4], _sb[5], Kit.fill)
	Ink.quad(_ci, _sb[1], _sb[2], _sb[3], _sb[4], Kit.fill)
	# cut every corner twice: a soft outline (the mouth's two corners stay the sharpest)
	for i in 6:
		var p0 := _sb[i]
		var p1 := _sb[(i + 1) % 6]
		_ss[i * 2] = p0.lerp(p1, 0.25)
		_ss[i * 2 + 1] = p0.lerp(p1, 0.75)
	for i in 12:
		var q0 := _ss[i]
		var q1 := _ss[(i + 1) % 12]
		_rs2[i * 2] = q0.lerp(q1, 0.25)
		_rs2[i * 2 + 1] = q0.lerp(q1, 0.75)
	Ink.loop(_ci, _rs2, Kit.lw, Kit.line, 24)
	Ink.disc(_ci, b + df * 6.5, 6.5, Kit.line)


func _foot(kn: Vector2, ft: Vector2) -> void:
	var toe := Vector2(1.0, 0.0)
	if ft.y < _flr - 6.0:
		toe = ((ft - kn).normalized() * 0.8 + Vector2(0.6, 0.3)).normalized()      # off the floor: it hangs from the shin
	Ink.taper(_ci, ft - toe * 4.0, ft + toe * 15.0, 11.0, 5.0, Kit.line)


## The robe: ONE closed outline — a wide hem, in at the hip, out to the shoulders, a collar. Six
## levels up the (curved) body, a back and a front edge each, the corners cut round twice. The hem
## hangs over the feet, trails behind the body when it moves and flares when it is in the air.
func _robe(jj: Rig.Joints, air: float) -> void:
	var p := jj.p
	var hip := p[Rig.J_HIP]
	var sh := p[Rig.J_SH]
	var t0 := jj.tan0
	var t1 := jj.tan1
	var feet := (p[Rig.J_FT_F] + p[Rig.J_FT_B]) * 0.5
	var low := minf(maxf(p[Rig.J_FT_F].y, p[Rig.J_FT_B].y), _flr)
	var hem := Vector2(lerpf(hip.x, feet.x, 0.62) + _clo_o.x * 0.9, maxf(low - HEM_UP, hip.y + 12.0))
	var rise := (hip - hem).normalized() if hip.distance_squared_to(hem) > 4.0 else Vector2(0.0, -1.0)
	var mid := (hip + sh) * 0.5 + (t0 - t1) * (hip.distance_to(sh) * 0.125)
	for i in 6:
		var c := hem
		var t := Vector2(0.0, -1.0)
		match i:
			1:
				c = hem.lerp(hip, 0.5) + Vector2(_clo_o.x * 0.35, 0.0)
				t = rise
			2:
				c = hip + t0 * 3.0
				t = t0
			3:
				c = mid
				t = (t0 + t1).normalized()
			4:
				c = sh - t1 * 2.0
				t = t1
			5:
				c = sh + t1 * 9.0
				t = t1
		var n := Vector2(-t.y, t.x)           # forward
		var wide := 1.0 + (0.26 if i == 0 else (0.12 if i == 1 else 0.0)) * air
		# the fill first, a little inside the corners (the outline cuts them round)
		var ci := c + t * (3.0 if i == 0 else (-3.0 if i == 5 else 0.0))
		_rs[i] = ci - n * (ROBE_B[i] * wide - 3.0)
		_rs[11 - i] = ci + n * (ROBE_F[i] * wide - 3.0)
		_rb[i] = c - n * (ROBE_B[i] * wide)
		_rb[11 - i] = c + n * (ROBE_F[i] * wide)
	for i in 5:
		Ink.quad(_ci, _rs[i], _rs[i + 1], _rs[10 - i], _rs[11 - i], Kit.fill)
	# cut every corner twice (Chaikin): 12 corners → 48 points of a soft outline
	for i in 12:
		var a := _rb[i]
		var b := _rb[(i + 1) % 12]
		_rs[i * 2] = a.lerp(b, 0.25)
		_rs[i * 2 + 1] = a.lerp(b, 0.75)
	for i in 24:
		var a2 := _rs[i]
		var b2 := _rs[(i + 1) % 24]
		_rs2[i * 2] = a2.lerp(b2, 0.25)
		_rs2[i * 2 + 1] = a2.lerp(b2, 0.75)
	Ink.loop(_ci, _rs2, Kit.lw, Kit.line, 48)
	# the hem's band
	Ink.stroke(_ci, _rb[0].lerp(_rb[1], 0.32), _rb[11].lerp(_rb[10], 0.32), 2.6, Kit.mark)
	# the sash, its end hanging in front, and the fold of the collar
	var back := Vector2(t0.y, -t0.x)
	Ink.stroke(_ci, hip + back * 13.0 + t0 * 4.0, hip - back * 14.0 + t0 * 4.0, 5.5, Kit.mark)
	_curve3(hip - back * 12.0 + t0 * 3.0, hip - back * 19.0 - t0 * 12.0, hip - back * (17.0 - _clo_o.x * 0.5) - t0 * 30.0)
	Ink.path(_ci, _hb, 6.0, Kit.mark, 2.4, HOSE_N)
	var fwd := Vector2(-t1.y, t1.x)
	Ink.stroke(_ci, sh + t1 * 7.0 + fwd * 9.0, mid + fwd * 2.0 + t1 * 6.0, 2.8, Kit.mark)


## The head: a white face low under the hat — two eyes, two long whiskers down over its chest, a
## tuft of beard — and the cloud on top of it (or, once that is gone, a bare crown with a topknot).
func _head(jj: Rig.Joints, face: int, hot: bool, pop: float) -> void:
	var up := jj.head_ax
	var fwd := Vector2(-up.y, up.x)
	var c := jj.p[Rig.J_HEAD]
	var st2 := jj.head_st
	var rot := atan2(up.x, -up.y)
	var chin := c - up * (HEAD_RAD * st2)
	var sway := Vector2(_clo_o.x, 0.0)
	# the beard: a tuft that swings a beat behind the chin
	var g0 := chin + fwd * 5.0 + up * 6.0
	_curve3(g0, g0 - up * 13.0 + fwd * 2.0 + sway * 0.3, g0 - up * 26.0 + sway * 0.8)
	Ink.path(_ci, _hb, 10.0, Kit.line, 1.6, HOSE_N)
	Kit.blob(_ci, Kit.OVAL, chin, HEAD_RAD / sqrt(st2), HEAD_RAD * 2.0 * st2, Vector2.ONE, 0.0, 0.0, rot)
	if face == F_FLAT:
		Ink.stroke(_ci, Kit.at(0.04, -0.46), Kit.at(0.32, -0.42), 3.0, Kit.mark)
		Ink.stroke(_ci, Kit.at(0.52, -0.42), Kit.at(0.8, -0.46), 3.0, Kit.mark)
	else:
		Kit.eyes(_ci, 0.42, -0.54, 0.5, 3.6, face)
	# the whiskers: a moustache that goes out to either side and then hangs down over its chest
	for q in 2:
		var w0 := Kit.at(0.36 + 0.24 * float(q), -0.25)
		var out := fwd * (-13.0 + 28.0 * float(q))
		_curve3(w0, w0 + out + up * 2.0 + sway * 0.2, w0 + out * 1.15 - up * WHISK + sway * 1.1)
		Ink.path(_ci, _hb, 5.0, Kit.mark, 1.3, HOSE_N)
	if not _hat_on:
		# the bare crown: a topknot on a pin
		Ink.stroke(_ci, c + up * (HEAD_RAD * st2 - 2.0), c + up * (HEAD_RAD * st2 + 5.0), 5.0, Kit.line)
		Ink.disc(_ci, c + up * (HEAD_RAD * st2 + 9.0), 6.5, Kit.line)
		Ink.stroke(_ci, c + up * (HEAD_RAD * st2 + 8.0) - fwd * 11.0, c + up * (HEAD_RAD * st2 + 10.0) + fwd * 11.0, 2.6, Kit.line)
		return
	# the hat: it lags the head, flattens when the head comes up under it and stretches when it is left behind
	var sy := clampf(1.0 - _hat_o.y * 0.013, 0.78, 1.26)
	var seat := c + up * (HEAD_RAD * st2 * HAT_SEAT) + _hat_o
	var hr := rot * 0.6 + _hat_o.x * 0.012
	var hx := Vector2(cos(hr), sin(hr)) * (HAT_W / sy)
	var hy := Vector2(-sin(hr), cos(hr)) * (HAT_H * sy)
	var n := CLOUD.size()
	for i in n:
		_cb[i] = seat + hx * CLOUD[i].x + hy * CLOUD[i].y
	Ink.poly(_ci, _cb, seat - hy * 0.46, Kit.line, n)
	Ink.loop(_ci, _cb, Kit.lw, Kit.line, n)
	# two strokes of light on its lobes
	_curve3(seat - hx * 0.62 - hy * 0.56, seat - hx * 0.55 - hy * 0.82, seat - hx * 0.3 - hy * 0.84)
	Ink.path(_ci, _hb, 3.2, Kit.fill, 2.0, HOSE_N)
	_curve3(seat + hx * 0.1 - hy * 0.86, seat + hx * 0.32 - hy * 0.9, seat + hx * 0.46 - hy * 0.78)
	Ink.path(_ci, _hb, 3.0, Kit.fill, 1.8, HOSE_N)
	if hot:
		_glyph(seat + hx * 0.12 - hy * 0.74, seat - hx * 0.1 - hy * 0.24, 5.0 * pop)


## A small red bolt (on the cloud: the one it is about to throw).
func _glyph(a: Vector2, b: Vector2, w: float) -> void:
	var side := (b - a).orthogonal().normalized() * (a.distance_to(b) * 0.24)
	var m1 := a.lerp(b, 0.42) - side
	var m2 := a.lerp(b, 0.5) + side
	Ink.stroke(_ci, a, m1, w, Pal.DANGER)
	Ink.stroke(_ci, m1, m2, w, Pal.DANGER)
	Ink.taper(_ci, m2, b, w, 1.2, Pal.DANGER)


## The staff from `hand` along `dir` (toward its ring), `low` px of it below the fist: an ink pole,
## a white ring with two bells, a tassel that hangs from it and swings. The ring — all of it — is
## the one red while the cast's marks are on the floor.
func _staff(hand: Vector2, dir: Vector2, low: float, hot: bool, pop: float) -> void:
	var top := hand + dir * STAFF_UP
	Ink.stroke(_ci, hand - dir * low, top, 6.0, Kit.line)
	var rc := top + dir * (RING_RAD - 2.0)
	var side := Vector2(-dir.y, dir.x)
	var edge := Pal.DANGER if hot else Kit.line
	var core := Pal.DANGER if hot else Kit.fill
	# the tassel: a cord that swells into a brush
	var t0 := top - dir * 3.0
	var t1 := rc + Vector2(0.0, STREAM) + _str_o
	_curve3(t0, t0.lerp(t1, 0.45) + Vector2(_str_o.x * -0.25, 5.0), t1)
	Ink.path(_ci, _hb, 2.6, edge, 8.5, HOSE_N)
	Ink.disc(_ci, rc + side * (RING_RAD + 2.5), 4.6, edge)
	Ink.disc(_ci, rc - side * (RING_RAD + 2.5), 4.6, edge)
	Ink.disc(_ci, rc, RING_RAD * pop, edge)
	Ink.disc(_ci, rc, maxf(RING_RAD * pop - Kit.lw, 1.0), core)
	if not hot:
		Ink.disc(_ci, rc, 3.6, Kit.line)


## Death: the staff has left its fist — it tips over forward and lies on the floor.
func _staff_fall() -> void:
	var u := clampf(_staff_gone / 0.3, 0.0, 1.0)
	var ang := lerpf(-PI * 0.5, 0.0, Mx.ease(Mx.E.IN_QUAD, u))
	if u >= 1.0:
		ang = -0.1 * maxf(0.0, 1.0 - (_staff_gone - 0.3) / 0.12)          # one small bounce
	var dir := Vector2(cos(ang) * _staff_way, sin(ang))
	var butt := Vector2(_staff_at.x, _flr - 4.0)
	var top := butt + dir * (STAFF_LOW + STAFF_UP)
	Ink.stroke(_ci, butt, top, 6.0, Kit.line)
	var rc := top + dir * (RING_RAD - 2.0)
	Ink.disc(_ci, rc, RING_RAD, Kit.line)
	Ink.disc(_ci, rc, RING_RAD - Kit.lw, Kit.fill)
	Ink.disc(_ci, rc, 3.6, Kit.line)


## 부름: the paper charms in its raised fist.
func _charms(el: Vector2, hand: Vector2) -> void:
	var d := (hand - el).normalized()
	for i in CALL_N:
		var dd := d.rotated(deg_to_rad(22.0) * (float(i) - 0.5))
		var a := hand + dd * 6.0
		var b := hand + dd * 26.0
		Ink.stroke(_ci, a, b, 11.0, Kit.line)
		Ink.stroke(_ci, a + dd * 1.5, b - dd * 1.5, 11.0 - Kit.lw * 1.3, Kit.fill)
		Ink.stroke(_ci, a.lerp(b, 0.3), a.lerp(b, 0.7), 2.4, Kit.mark)


# --- the loose cloud ---------------------------------------------------------------------------------------------

## The two children the loose cloud is drawn on: one over the figures, one flat on the floor.
func _cloud_nodes() -> void:
	if _cl_node != null and is_instance_valid(_cl_node):
		return
	_cl_node = _part(PART_CLOUD, 30)
	_cl_shade = _part(PART_SHADE, -4)


func _part(what: int, layer: int) -> Node2D:
	var n := Part.new()
	n.boss = self
	n.what = what
	n.top_level = true
	n.z_index = layer
	n.z_as_relative = false
	n.material = Ink.mat()
	add_child(n)
	return n


## Once per tick: put the children where the cloud is and have them drawn again.
func _cloud_show() -> void:
	var target := Vector2.ONE
	if _cl_state == CL_CHARGE and _cl_tele != null:
		var f := _cl_tele.frac()
		target = Vector2(1.08 + 0.14 * f, 0.94 - 0.14 * f)        # it flattens as it fills
	_cl_sq = Mx.damp_v(_cl_sq, target, 14.0, G.dt)
	if _cl_node == null or not is_instance_valid(_cl_node):
		return
	_cl_node.visible = _cl_on
	_cl_shade.visible = _cl_on
	_cl_node.position = _cl_pos
	_cl_shade.position = _cl_pos
	_cl_node.queue_redraw()
	_cl_shade.queue_redraw()


func _paint_part(ci: CanvasItem, what: int) -> void:
	if not _cl_on:
		return
	if what == PART_SHADE:
		var k := clampf(1.0 - _cl_alt / 520.0, 0.5, 1.0) * _cloud_size()
		Ink.ellipse(ci, Vector2.ZERO, CL_HALF * 0.6 * k, CL_HALF * 0.6 * k * 0.38, Pal.TRACK)
	else:
		_draw_cloud(ci, Vector2.ZERO)


## How big the loose cloud is right now (1 = full): a lump while it rises, nothing when it has rained out.
func _cloud_size() -> float:
	if _cl_state == CL_RISE:
		var u := clampf(_cl_t / CL_RISE_T, 0.0, 1.0)
		return 0.7 if u < CL_PUFF else lerpf(0.7, 1.0, Mx.ease(Mx.E.OUT_BACK, (u - CL_PUFF) / (1.0 - CL_PUFF)))
	if _cl_state == CL_GONE:
		return 1.0 - Mx.ease(Mx.E.IN_QUAD, clampf(_cl_t / CL_GONE_T, 0.0, 1.0))
	return 1.0


## The loose cloud over the floor point `at` (in `ci`'s space): an OPEN outline — whatever is
## painted on the floor behind it stays readable — with a face that watches the hero, a few drops
## of rain under it, and its own red bolt showing while its mark fills.
func _draw_cloud(ci: CanvasItem, at: Vector2) -> void:
	var size := _cloud_size()
	if size <= 0.02:
		return
	var lump := _cl_state == CL_RISE and _cl_t < CL_PUFF * CL_RISE_T
	var charging := _cl_state == CL_CHARGE and _cl_tele != null
	var jit := sin(_now * 71.0) * 2.2 if charging else 0.0
	var base := at + Vector2(jit, -_cl_alt)
	var hw := CL_HALF * size * _cl_sq.x
	var tall := CL_TALL * size * _cl_sq.y
	var n := CLOUD.size()
	for i in n:
		_cb[i] = base + Vector2(CLOUD[i].x * hw, CLOUD[i].y * tall)
	var mid := base + Vector2(0.0, -tall * 0.5)
	if lump:
		Ink.poly(ci, _cb, mid, Pal.ENEMY, n)
		Ink.loop(ci, _cb, CL_LW, Pal.ENEMY, n)
		return
	Ink.loop(ci, _cb, CL_LW, Pal.ENEMY, n)
	if size < 0.6:
		return
	# its lobes, from inside
	_hb[0] = base + Vector2(-0.5 * hw, -0.62 * tall)
	_hb[1] = base + Vector2(-0.36 * hw, -0.8 * tall)
	_hb[2] = base + Vector2(-0.14 * hw, -0.74 * tall)
	Ink.path(ci, _hb, 3.6, Pal.ENEMY, 2.0, 3)
	_hb[0] = base + Vector2(0.3 * hw, -0.82 * tall)
	_hb[1] = base + Vector2(0.5 * hw, -0.76 * tall)
	_hb[2] = base + Vector2(0.6 * hw, -0.58 * tall)
	Ink.path(ci, _hb, 3.6, Pal.ENEMY, 2.0, 3)
	# the face: two slit eyes under one heavy brow, turned toward the hero
	var look := 0.0
	if world != null and world.player != null and not _posed:
		look = clampf((world.player.position.x - _cl_pos.x) / 120.0, -1.0, 1.0) * 7.0
	var eye := base + Vector2(look, -0.4 * tall)
	for q in 2:
		var s := -1.0 if q == 0 else 1.0
		var e := eye + Vector2(s * 0.2 * hw, 0.0)
		Ink.disc(ci, e, 4.6, Pal.ENEMY)
		Ink.stroke(ci, e + Vector2(-s * 9.0, -5.0), e + Vector2(s * 9.0, -11.0), 3.8, Pal.ENEMY)
	if charging:
		# the bolt it is about to let go, growing out of its belly
		var f := _cl_tele.frac()
		var a := base + Vector2(look * 0.5, -0.2 * tall)
		_ci = ci
		_glyph(a, a + Vector2(-4.0, 16.0 + 26.0 * f), 5.5)
		_ci = self
	else:
		# rain: three short strokes falling from the belly
		for q in 3:
			var ph := fposmod(_now * 1.7 + float(q) * 0.37, 1.0)
			var x := (float(q) - 1.0) * 0.4 * hw
			var y := 6.0 + ph * 30.0
			Ink.stroke(ci, base + Vector2(x, y), base + Vector2(x - 3.0, y + 9.0), 3.0 * (1.0 - ph * 0.6), Pal.ENEMY)


# --- bolts --------------------------------------------------------------------------------------------------------

## Where a bolt comes from: the court's top line (above it is not the fight's to draw on), or
## the top of the screen where that is lower.
func _sky(c: Vector2, i: int) -> Vector2:
	var lean := (float((i * 37 + seed_id) % 100) / 100.0 - 0.5) * 90.0
	var court := Cfg.ARENA
	var x := clampf(c.x + lean, court.position.x + 6.0, court.end.x - 6.0)
	return Vector2(x, maxf(_top_line(), world.cam_pos.y - world.view_half.y - 40.0))


func _bolt_put(a: Vector2, b: Vector2, r: float) -> int:
	var i := _bz_i
	_bz_a[i] = a
	_bz_b[i] = b
	_bz_r[i] = r
	_bz_i = (_bz_i + 1) % BOLT_N
	return i


func _bolts_show(i0: int, n: int) -> void:
	G.fx.custom(_paint_bolts.bind(i0, n), BOLT_LIFE, false)


## One bolt for every mark of beat `k`: they all fall on this tick.
func _bolts_for(k: int) -> void:
	var i0 := _bz_i
	var n := 0
	for i in _mn:
		if _mk[i] == k:
			_bolt_put(_sky(_mc[i], i), _mc[i], _mr[i])
			n += 1
	if n > 0:
		_bolts_show(i0, n)


func _paint_bolts(ci: CanvasItem, u: float, i0: int, n: int) -> void:
	for q in n:
		var i := (i0 + q) % BOLT_N
		_bolt(ci, _bz_a[i], _bz_b[i], _bz_r[i], u, i)


## A bolt from `a` down to `b`, two drawings over its life: a bold black zigzag with a white core
## and the floor torn up round its foot, then the same bolt in a second pose — its afterimage,
## which thins out and lets go of the sky first (it is eaten from the top down, so what is left at
## the end is a short tail on the mark, not sticks all over the court). A flat ring runs out to the
## edge of the mark it fell on — as far as it hurt.
func _bolt(ci: CanvasItem, a: Vector2, b: Vector2, r: float, u: float, sid: int) -> void:
	var draw_i := 0 if u < 0.32 else 1
	var v := b - a
	var ln := v.length()
	if ln < 2.0:
		return
	var nrm := v.orthogonal() / ln
	var links := clampi(int(ln / 64.0) + sid % 3 - 1, 3, 10)
	var fade := clampf((u - 0.32) / 0.68, 0.0, 1.0)
	var w := 14.0 if draw_i == 0 else lerpf(9.0, 3.0, fade)
	var gone := int(floor(Mx.ease(Mx.E.IN_QUAD, fade) * float(links)))       # links already let go, from the sky down
	var sd := sid * 7919 + draw_i * 131 + 17
	var prev := a
	for i in range(1, links + 1):
		var q := b
		if i < links:
			sd = (sd * 1103515245 + 12345) & 0x7fffffff
			var side := 1.0 if (i + draw_i + sid) % 2 == 0 else -1.0
			# no two bolts alike: every corner sits a little off its place, and juts out more or less
			var along := (float(i) + (float((sd >> 8) % 100) * 0.01 - 0.5) * 0.5) / float(links)
			q = a.lerp(b, along) + nrm * side * (10.0 + float(sd % 100) * 0.34)
		if i > gone:
			if i == links:
				Ink.taper(ci, prev, q, w, 2.0, Pal.DARK)
			elif i == gone + 1 and draw_i == 1:
				Ink.taper(ci, q, prev, w, 1.2, Pal.DARK)      # the torn end, thin toward the sky
			else:
				Ink.stroke(ci, prev, q, w, Pal.DARK)
			if draw_i == 0:
				Ink.stroke(ci, prev, q, w * 0.34, Pal.LIGHT)
		prev = q
	# the floor: a crown of splinters thrown up round the foot, and the ring
	if u < 0.62:
		for i in 5:
			var d := Mx.dir(-PI * (0.14 + 0.18 * float(i)))
			var reach := r * (0.5 + 0.22 * float((sid + i * 3) % 3)) * (1.0 if draw_i == 0 else 1.25)
			Ink.taper(ci, b + d * (r * 0.22), b + Vector2(d.x * reach, d.y * reach * 0.8), 7.5 if draw_i == 0 else 5.0, 1.4, Pal.DARK)
	var e := Mx.ease(Mx.E.OUT_CUBIC, u)
	Ink.ring(ci, b, r * (0.5 + 0.5 * e), 6.0 * (1.0 - u) + 1.0, Pal.DARK)


# --- effects (pooled; nothing is left on the court) ---------------------------------------------------------

func _seen() -> bool:
	return world.on_screen(position, -200.0)


## It arrives: a bolt strikes its mark and it is standing there, ducked under its hat.
func _fx_touch() -> void:
	pop_squash(1.3, 0.74)
	var i0 := _bolt_put(_sky(position, 3), position, 78.0)
	_bolts_show(i0, 1)
	for i in 4:
		G.fx.dust(position + Vector2((float(i) - 1.5) * 28.0, 0.0), 4, 170.0)
	Sfx.play(&"thunder", 0.8, 1.0)
	Sfx.play(&"jump_land", 0.6, 0.9)
	if _seen():
		G.fx.shake(0.5)
		G.fx.zoom_punch(0.04)
		G.fx.hitstop(0.05)


## The staff's butt comes down on the floor.
func _fx_plant(power: float) -> void:
	pop_squash(1.0 + 0.16 * power, 1.0 - 0.14 * power)
	var at := position + Vector2(float(facing) * 46.0, 0.0)
	G.fx.dust(at, 4, 120.0 + 80.0 * power)
	G.fx.ring(at, 8.0, 40.0 + 50.0 * power, 0.18, Pal.DARK, 4.0, 0.45)
	Sfx.play(&"jump_land", 0.3 + 0.3 * power, 1.3)


## A cast begins: the staff goes up.
func _fx_wind() -> void:
	G.fx.dust(position, 3, 110.0)
	Sfx.play(&"swing_heavy", 0.45, 1.25 if _pat != CALL else 1.5)
	Sfx.play(&"sheathe", 0.5, 0.8)


## A beat's bolts have fallen.
func _fx_beat(k: int) -> void:
	var n := 0
	for i in _mn:
		if _mk[i] == k:
			n += 1
	var big := _b_heavy[k] != 0
	Sfx.play(&"thunder", clampf(0.5 + 0.05 * float(n), 0.5, 0.9) + (0.1 if big else 0.0), 0.8 if big else 1.0 + 0.04 * float(k % 4))
	if state == &"chan":
		_fx_plant(1.0 if big else 0.6)
		if _pat == SWEEP:
			var c := position + Vector2(0.0, -74.0)
			G.fx.slash(c, 0.25 if facing > 0 else PI - 0.25, 96.0, 110.0, {"thick": 14.0, "life": 0.1, "sweep": float(facing)})
			Sfx.play(&"swing_2", 0.5, 0.9)
	if _seen():
		G.fx.shake(clampf(0.2 + 0.03 * float(n), 0.2, 0.45) + (0.2 if big else 0.0))
		if big:
			G.fx.zoom_punch(0.04)
			G.fx.hitstop(0.045)


## Spent: it sags onto its staff.
func _fx_spent() -> void:
	Sfx.play(&"flurry_end", 0.55, 0.85)
	G.fx.dust(position + Vector2(float(facing) * 24.0, 0.0), 3, 90.0)


## ... and shakes itself awake.
func _fx_shake_off() -> void:
	pop_squash(0.92, 1.1)
	_hat_v += Vector2(0.0, -150.0)
	Sfx.play(&"sheathe", 0.4, 1.3)


## A paper charm flies to where a body will rise.
func _fx_charm(at: Vector2) -> void:
	var hand := position + Vector2(-float(facing) * 10.0, -150.0)
	G.fx.thrust(hand, at + Vector2(0.0, -8.0), 7.0, Pal.DARK, 0.14)
	G.fx.ring(at, 54.0, 14.0, 0.2, Pal.DARK, 4.0, 0.45)
	G.fx.dust(at, 3, 120.0)


func _fx_call() -> void:
	pop_squash(1.12, 0.9)
	Sfx.play(&"thrust", 0.6, 1.2)
	Sfx.play(&"wave_start", 0.5, 1.2)
	if _seen():
		G.fx.shake(0.18)


## It ducks: a grey mark shows where it will come down (harmless — grey, never red).
func _fx_hop_tell() -> void:
	pop_squash(1.14, 0.86)
	_hop_gen += 1
	G.fx.custom(_paint_hop_mark.bind(_hop_gen), HOP_TELL_T + HOP_T, true)
	G.fx.dust(position, 4, 130.0)
	Sfx.play(&"blink", 0.5, 0.75)


func _paint_hop_mark(ci: CanvasItem, u: float, gen: int) -> void:
	if gen != _hop_gen or dead or (state != &"hop_tell" and state != &"hop"):
		return
	var r := radius * 1.5
	var grow := Mx.ease(Mx.E.OUT_CUBIC, clampf(u * 3.0, 0.0, 1.0))
	# a broken ring: eight short arcs
	for i in 8:
		var a := TAU * float(i) / 8.0 + _now * 1.2
		Ink.ring(ci, _to, r * grow, 3.4, Pal.MID, 1.0, a, a + 0.42)
	Ink.disc(ci, _to, 3.5, Pal.MID)


func _fx_hop() -> void:
	pop_squash(0.8, 1.26)
	G.fx.dust(_from, 5, 220.0)
	G.fx.ring(_from, 14.0, 90.0, 0.2, Pal.DARK, 4.0, 0.45)
	Sfx.play(&"enemy_leap", 0.8, 1.1)


func _fx_hop_land() -> void:
	pop_squash(1.3, 0.74)
	_hat_v += Vector2(0.0, 220.0)
	for i in 4:
		G.fx.dust(position + Vector2((float(i) - 1.5) * 26.0, 0.0), 4, 170.0)
	G.fx.ring(position, 18.0, 110.0, 0.22, Pal.DARK, 5.0, 0.45)
	Sfx.play(&"jump_land", 0.6, 1.0)
	if _seen():
		G.fx.shake(0.22)


## Struck hard (half HP, the killing blow).
func _fx_reel() -> void:
	G.fx.dust(position, 5, 140.0)
	Sfx.play(&"hit_heavy", 0.5, 0.8)


## Half HP: the cloud is thrown up off its head. It hurts nobody.
func _fx_throw() -> void:
	pop_squash(0.82, 1.24)
	var c := position + Vector2(0.0, -HAT_AT)
	G.fx.thrust(c, c + Vector2(0.0, -150.0), 26.0, Pal.DARK, 0.14)
	G.fx.ring(position, 30.0, 240.0, 0.34, Pal.DARK, 7.0, 0.45)
	for i in 6:
		G.fx.dust(position + Mx.dir(TAU * (float(i) + 0.5) / 6.0) * 54.0, 4, 200.0)
	Sfx.play(&"boss_roar", 0.8, 1.2)
	Sfx.play(&"enemy_leap", 0.6, 0.8)
	if _seen():
		G.fx.shake(0.6)
		G.fx.zoom_punch(0.05)
		G.fx.speed_lines(0.4)
		G.fx.hitstop(0.07)


## ... and the lump opens out into a storm cloud.
func _fx_puff() -> void:
	var c := _cl_pos + Vector2(0.0, -_cl_alt - CL_TALL * 0.4)
	G.fx.star(c, 120.0, 9, Pal.DARK, 0.12)
	G.fx.ring(c, 40.0, 150.0, 0.22, Pal.DARK, 6.0, 0.8)
	_cl_sq = Vector2(1.35, 0.7)
	Sfx.play(&"thunder", 0.7, 1.3)
	if _seen():
		G.fx.shake(0.4)
		G.fx.impact_frame(2, c)


func _fx_cloud_tell() -> void:
	_cl_sq = Vector2(0.9, 1.14)
	Sfx.play(&"blink", 0.35, 0.6)


func _fx_cloud_bolt() -> void:
	_cl_sq = Vector2(0.78, 1.32)
	G.fx.dust(_cl_pos, 4, 180.0)
	Sfx.play(&"thunder", 0.7, 1.15)
	if world.on_screen(_cl_pos, -200.0):
		G.fx.shake(0.26)


## The cloud rains itself out.
func _fx_cloud_gone() -> void:
	var c := _cl_pos + Vector2(0.0, -_cl_alt)
	for i in 6:
		var x := (float(i) - 2.5) * 26.0
		G.fx.line(c + Vector2(x, 0.0), c + Vector2(x - 12.0, 70.0 + 14.0 * float(i % 3)), Pal.MID, 3.0, 0.26)
	G.fx.shards(c + Vector2(0.0, -30.0), 8, Pal.MID, 260.0, 10.0)


## Death: the staff slips out of its fist.
func _fx_staff_drop() -> void:
	_staff_at = Vector2(_jo.hand(true).x, 0.0)
	_staff_gone = 0.0
	# forward, unless it would come to lie across a side wall: then back, onto the court
	var court := Cfg.ARENA
	var tip := position.x + (_staff_at.x + STAFF_LOW + STAFF_UP + RING_RAD * 2.0) * float(facing)
	_staff_way = 1.0 if tip > court.position.x + 8.0 and tip < court.end.x - 8.0 else -1.0
	Sfx.play(&"swing_1", 0.4, 0.7)


## ... and it sits down hard.
func _fx_sit() -> void:
	pop_squash(1.24, 0.8)
	_hat_v += Vector2(0.0, 260.0)
	for i in 4:
		G.fx.dust(position + Vector2((float(i) - 1.5) * 30.0, 0.0), 5, 180.0)
	G.fx.ring(position, 20.0, 130.0, 0.24, Pal.DARK, 5.0, 0.45)
	Sfx.play(&"boss_slam", 0.7, 1.25)
	if _seen():
		G.fx.shake(0.5)


## The act is over: what the World pops is a body sitting on the floor.
func _fx_gone() -> void:
	body_h = 90.0
	G.fx.shards(chest(), 12, Pal.DARK, 520.0, 14.0)
	G.fx.ring(position, 30.0, 240.0, 0.34, Pal.DARK, 7.0, 0.45)
	for i in 5:
		G.fx.dust(position + Vector2((float(i) - 2.0) * 40.0, 0.0), 5, 200.0)
	Sfx.play(&"kill_big", 0.8, 0.95)
	if _seen():
		G.fx.shake(0.5)


## Dev (src/test/boss_shaman_sheet.gd): put the figure `time` seconds into `s` by hand.
##   o: wind, rec (lengths), pat (RING / SWEEP / CHECK / CALL), ct (the cast's clock), alt (px off the
##      floor), moving, walked, death (seconds into the fall), p2, hat (false = the bare crown),
##      hot (the staff's ring is red), next (seconds until the next beat falls), stun,
##      cloud (Vector2: draw the loose cloud over that spot, relative to its feet), cl_t (seconds since
##      the cloud was thrown), cl_f (0..1: its own mark is filling),
##      dt (> 0: advance the springs by one tick instead of snapping), land (with dt, on the first
##      tick of a state: show the new drawing at once, as a strike does in the fight)
func sheet_pose(s: StringName, time: float, o: Dictionary = {}) -> void:
	var fresh := s != state or bool(o.get("fresh", false))
	if fresh:
		Rig.copy(_bp, _tp)
	state = s
	st = time
	_wind = float(o.get("wind", 0.95))
	_rec = float(o.get("rec", REC_T))
	_pat = int(o.get("pat", RING))
	_ct = float(o.get("ct", time))
	_alt = float(o.get("alt", 0.0))
	_moving = bool(o.get("moving", false))
	_walked = float(o.get("walked", _walked))
	_death_t = float(o.get("death", -1.0))
	_p2 = bool(o.get("p2", false))
	_hat_on = bool(o.get("hat", not _p2))
	stun_t = float(o.get("stun", 0.0))
	_entered = true
	_posed = true
	# one beat stands for the cast's marks: on the floor (the staff is hot), or fallen
	var hot := bool(o.get("hot", s == &"cast" or o.has("next")))
	_bn = 1
	_b_total = 2
	_fired = 1
	_b_st[0] = 1 if hot else 2
	_b_due[0] = G.t + float(o.next) if o.has("next") else INF
	_staff_gone = -1.0
	_staff_way = float(o.get("staff_way", 1.0))
	if _death_t >= DEATH_DROP * DEATH_TIME:
		_staff_gone = _death_t - DEATH_DROP * DEATH_TIME
		_staff_at = Vector2(52.0, 0.0)
	_cl_demo = o.has("cloud")
	_cl_tele = null
	if _cl_demo:
		var off: Vector2 = o.cloud
		var high := CL_ALT * Cfg.ARENA.size.x
		_cl_on = true
		_cl_pos = position + off
		_cl_state = CL_FOLLOW
		_cl_alt = high
		_cl_sq = Vector2.ONE
		if o.has("cl_t"):
			_cl_t = float(o.cl_t)
			if _cl_t < CL_RISE_T:
				_cl_state = CL_RISE
				_cl_alt = lerpf(HAT_AT, high, Mx.ease(Mx.E.OUT_BACK, _cl_t / CL_RISE_T))
		if o.has("cl_f"):
			_cl_state = CL_CHARGE
			_cl_tele = Telegraph.new()
			_cl_tele.dur = 1.0
			_cl_tele.t = float(o.cl_f)
			_cl_sq = Vector2(1.08 + 0.14 * _cl_tele.t, 0.94 - 0.14 * _cl_tele.t)
	var dt := float(o.get("dt", 0.0))
	if dt > 0.0:
		_blend = BLEND_IN if fresh else _blend
		if fresh and bool(o.get("land", false)):
			_blend = 0.0
			_look_tick(0.0)
		else:
			_look_tick(dt)
	else:
		_blend = 0.0
		_mo.reset()
		_jo.cut()
		_spr_on = false
		_look_tick(0.0)
