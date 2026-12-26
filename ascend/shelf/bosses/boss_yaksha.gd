extends Enemy
## 쌍칼 야차 (boss_yaksha) — 쌍검 살수. The second boss (stage 6, then every 9 stages): the reaction
## and movement test. Lean, fast (1.6x the hero), a horned mask, a long mane, two swords. It never
## stands still for long, but every attack is painted on the floor before it moves, every one can
## be WALKED out of, and every one ends in a pose it has to hold: that is the punish window.
##
##   일섬 CUT      a red line from its feet THROUGH the hero (as wide as a body), 0.8 s, while it
##                coils with both swords laid back. Then it is at the other end of the line in a
##                tenth of a second. Step off the line.
##                → held on one knee, swords out, for 1.05 s (hits land 20 % harder).
##   난무 FLURRY   only up close: a red tongue of three fans in front of it (r 0.26 court widths,
##                ±40°), painted all at once, falling one after another 0.26 s apart as it steps
##                into each. Get to its side or behind it — it never turns once it has reared up.
##                → spent, hunched over its sword tips, for 1.2 s.
##   비수 FAN      a back somersault AWAY from the hero; thin red lanes fan out from where it will
##                LAND (3, the middle one on the hero) while it is still in the air. It lands,
##                plants both swords, spreads a hand of knives and throws. Stand between two lanes.
##                → empty-handed, it has to go back to its swords and pull them out: 1.1 s.
##
## ORDER (learnable, no dice): cut → flurry → fan → cut … A hero who keeps out of reach for
## 1.3 s is not chased for ever: the flurry's turn is skipped.
##
## BELOW HALF HP it reels, gathers itself behind crossed swords and tears them apart (1.5 s,
## harmless — a free hit): its AFTER-IMAGE is torn out of it, the two stand back to back for half
## a second, and it is drawn back in. From then on
##   cut    → the after-image appears across the court and paints a SECOND line, crossing the
##            first on the hero, a sixth of a second behind it. Walk out of the crossing into
##            one of the four open wedges: 50 – 70 px.
##   fan    → five lanes instead of three.
##   everything is a little quicker, and it prowls faster.
##
## LATER CYCLES (stage 15, 24, …; EnemyDB.boss_cycle): every warning is 10 % shorter per cycle
## (never under 0.62 s), recoveries 8 % shorter, and one twist — ONE MORE AFTER-IMAGE: the crossing
## pair is there from the start and becomes a three-line star below half HP, and the after-image
## repeats the knife fan through the gaps of the first (its own warning, 0.66 s or more).
##
## FAIRNESS: the painted shape is the hit area, and it hurts once, on the tick it fires. Nothing is
## re-aimed after it is painted. Touching the body (or an after-image) never hurts. No attack
## needs a dash: the tightest way out is a 70 px walk with 0.6 s to do it in. Everything is
## authored in shares of the court (Cfg.ARENA, read every time): its feet keep SIDE_ROOM from the
## side walls, stay under the top line and out of the court's last strip (the thumb, the buttons);
## a line may run past where its feet stop, never past the court, and a fan is cut down to the
## room the court leaves it (_fan_fit). It ARRIVES inside the court too: a streak from the top line
## onto its mark, and it is there — no body is ever drawn above the top line.
## Stuns work for a third of their time (base class) and never cancel a warning.
##
## HP: the Director's boss base x HP_MUL, so the fight shows its whole pattern.

const Clips := preload("res://src/enemies/boss_yaksha_clips.gd")

const CUT := 0
const FLURRY := 1
const FAN := 2
const ORDER: Array[int] = [CUT, FLURRY, FAN]

const HP_MUL := 2.0               # x the Director's boss HP (see the header)
const WIND_MIN := 0.62            # no warning is ever shorter (bosses: 0.55 is the house minimum)
const ENTER_TIME := 1.0           # from the landing to en garde
const TELL_TIME := 0.1            # its swords pop this long when a warning appears
const BETWEEN := 0.5              # end of a recovery → earliest next warning (it prowls meanwhile)
const FAR_WAIT := 1.3             # the hero out of the flurry's reach this long → the turn is skipped
# Everything below that says "of W" is a share of the court's WIDTH.
const SIDE_ROOM := 0.13           # of W: its feet keep this far from a side wall
const LOW_ROOM := 0.22            # of W: ... and this far above the bottom wall (the thumb, the buttons: 130 px of a full screen)
const KEEP := 0.36                # of W: the distance it prowls at before a cut or a leap
const FL_REACH := 0.16            # of W: ... and how close it comes for a flurry

const CUT_WIND := 0.8
const CUT_W := 0.1                # of W: the line is as wide as a body
const CUT_PAST := 0.32            # of W: how far past the hero the line runs
const CUT_MAX := 1.15             # of W: the longest line
const CUT_MIN := 0.2              # of W: ... and the shortest worth cutting
const CUT_DMG := 1.7              # x dmg
const CUT_KNOCK := 130.0
const CUT_REC := 1.05
const CUT_VULN := 0.2
const DASH_T := 0.1               # the whole line in six frames
const ECHO_GAP := 0.16            # an after-image's line appears (and falls) this long after the one before
const ECHO_DMG := 0.8             # x the cut
const ECHO_NEAR := 0.3            # of W: an after-image stands at least this far from the hero ...
const ECHO_FAR := 0.5             # ... and at most this far
const ECHO_ANG := 0.56            # radians: two lines never lie closer together than this

const FL_WIND := 0.78
const FL_GAP := 0.26              # between two beats
const FL_R := 0.26                # of W
const FL_HALF := 40.0             # degrees
const FL_STEP := 0.075            # of W: it steps this far into each beat
const FL_RANGE := 0.23            # of W: it rears up with the hero this close
const FL_FIT_MIN := 0.115         # of W: with less room than this before a wall it does not swing at all
const FL_DMG := 1.0
const FL_KNOCK := 70.0
const FL_END_KNOCK := 150.0
const FL_HOLD := 0.3              # the last beat's pose before it sags
const FL_REC := 1.2
const FL_VULN := 0.15

const LEAP_T := 0.46
const LEAP_UP := 0.2              # share of the leap at which it leaves the floor
const LEAP_D := 0.5               # of W: how far it leaps
const LEAP_H := 0.2               # of W: how high
const FAN_WIND := 0.5             # landing → throw (the leap's own time is on top of this warning)
const FAN_WIND_MIN := 0.36
const FAN_STEP := 17.0            # degrees between two lanes ...
const FAN_STEP_2 := 14.0          # ... of the five-lane fan
const FAN_W := 0.04               # of W
const FAN_DMG := 1.1
const FAN_KNOCK := 50.0
const FAN_REC := 1.1
const FAN_ECHO := 0.66            # the after-image's volley: its own warning
const PLANT_AT := 0.2             # share of the aim at which the swords stand in the floor ...
const PULL_AT := 0.74             # ... and of the recovery at which it has them again

const PHASE_TIME := 1.5
const PHASE_AT := 0.38            # share of it at which the after-image breaks out
const SPLIT_OUT := 0.07           # s: the after-image is torn out of it this fast ...
const SPLIT_HOLD := 0.48          # s: ... the two of them stand like that ...
const SPLIT_BACK := 0.12          # s: ... and it is drawn back in
const SPLIT_D := 0.3              # of W: how far from it the after-image stands meanwhile
const DEATH_TIME := 1.3           # the staged fall (world seconds; the Director's clear beat is 1.5)
const DEATH_KNEES := 0.50         # shares of it
const DEATH_FLAT := 0.78

var _cyc: int = 1
var _tm: float = 1.0              # this cycle's wind-up scale
var _rm: float = 1.0              # ... and recovery scale
var _p2: bool = false
var _turn: int = 0
var _next_at: float = 0.0
var _far_t: float = 0.0
var _aim: Vector2 = Vector2.RIGHT
var _wind: float = 1.0            # the running warning's real length
var _rec: float = 1.0             # the running recovery's length
var _lane: float = 0.0            # how far its feet travel down the line
var _from: Vector2 = Vector2.ZERO # where a dash / a step / a leap started ...
var _to: Vector2 = Vector2.ZERO   # ... and where it ends
var _beat: int = 0
var _stride: float = 0.0          # of the flurry
var _fl_r: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])   # each beat's reach: the fan as far as the court lets it go
var _split: float = 0.0           # px (signed): where the after-image stands beside it at the phase change
var _fan_n: int = 3
var _fan_gap: float = 0.3         # radians between two lanes
var _aim_t: float = 0.5           # landing → throw
var _side: float = 1.0            # which way round it circles
var _moving: bool = false
var _walked: float = 0.0
var _entered: bool = false
var _death_t: float = -1.0
var _alt: float = 0.0             # px its feet are off the floor (a leap; drawn, never `z`)
# after-images (two at most; plain arrays, nothing is made while it fights)
var _e_n: int = 0                 # planned for this attack
var _e_i: int = 0                 # ... of which this many have appeared
var _e_kind: PackedInt32Array = PackedInt32Array([0, 0])          # CUT or FAN
var _e_at: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _e_dir: PackedVector2Array = PackedVector2Array([Vector2.RIGHT, Vector2.RIGHT])
var _e_strip: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])   # the painted line ...
var _e_run: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])     # ... and how far its feet go
var _e_born: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0])  # G.t it appeared (< 0: not there)
var _e_went: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0])  # G.t its warning fired
var _e_wind: PackedFloat32Array = PackedFloat32Array([1.0, 1.0])


func setup() -> void:
	radius = 26.0
	body_h = 190.0
	poise = true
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
## its own height, and out of the last strip at the bottom.
func _room() -> Rect2:
	var a := Cfg.ARENA
	var m := SIDE_ROOM * a.size.x
	var top := maxf(a.position.y + Cfg.ARENA_PAD, head_line())
	var bot := maxf(a.end.y - LOW_ROOM * a.size.x, top + 1.0)
	return Rect2(a.position.x + m, top, a.size.x - 2.0 * m, bot - top)


## How far a point can go from `at` along `dir` before it leaves `r` (0 if it is not inside).
func _ray(at: Vector2, dir: Vector2, r: Rect2) -> float:
	var t := INF
	if dir.x > 0.001:
		t = minf(t, (r.end.x - at.x) / dir.x)
	elif dir.x < -0.001:
		t = minf(t, (r.position.x - at.x) / dir.x)
	if dir.y > 0.001:
		t = minf(t, (r.end.y - at.y) / dir.y)
	elif dir.y < -0.001:
		t = minf(t, (r.position.y - at.y) / dir.y)
	return maxf(t, 0.0) if t < INF else 0.0


## How many after-images it has right now.
func _twins() -> int:
	return (1 if _p2 else 0) + (1 if _cyc >= 2 else 0)


## The base blinks a whole body red when its warning appears. Its swords do that instead.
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
		_fx_touch(true)
	match state:
		&"enter":
			if _cue(dt, 0.64 * ENTER_TIME):
				_fx_flick()
			if st >= ENTER_TIME:
				_rest(0.25)
		&"idle":
			_think_idle(dt)
		&"cut_wind":
			while _e_i < _e_n and st >= ECHO_GAP * float(_e_i + 1):
				_echo_show(_e_i)
				_e_i += 1
			# the warning was cancelled from outside (the hero died): never stay frozen in a wind-up
			if telegraphs.is_empty() and st > _wind + ECHO_GAP * 2.0 + 0.4:
				_rest(0.4)
		&"cut_dash":
			var u := clampf(st / DASH_T, 0.0, 1.0)
			position = _from.lerp(_to, Mx.ease(Mx.E.OUT_QUAD, u))
			if u >= 1.0:
				_rec = CUT_REC * _rm
				add_vuln(&"open", CUT_VULN, _rec)
				set_state(&"cut_rec")
				_look_land()
				_fx_skid()
		&"cut_rec":
			if _cue(dt, 0.8 * _rec):
				_fx_flick()
			if st >= _rec:
				_rest(BETWEEN)
		&"fl_wind":
			if telegraphs.is_empty() and st > _wind + 0.4:
				_rest(0.4)
		&"fl_hit":
			position = _from.lerp(_to, Mx.ease(Mx.E.OUT_CUBIC, clampf(st / 0.07, 0.0, 1.0)))
			if _beat >= 2:
				if st >= FL_HOLD:
					_rec = FL_REC * _rm
					add_vuln(&"open", FL_VULN, _rec)
					set_state(&"fl_rec")
					_fx_spent()
			elif telegraphs.is_empty() and st > FL_GAP + 0.4:
				_rest(0.4)
		&"fl_rec", &"fan_throw":
			if state == &"fan_throw" and _cue(dt, PULL_AT * _rec):
				_fx_pull()
			if st >= _rec:
				_rest(BETWEEN)
		&"leap":
			var u2 := clampf(st / LEAP_T, 0.0, 1.0)
			var v := clampf((u2 - LEAP_UP) / (1.0 - LEAP_UP), 0.0, 1.0)
			position = _from.lerp(_to, v)
			_alt = 4.0 * LEAP_H * Cfg.ARENA.size.x * v * (1.0 - v)
			if _cue(dt, LEAP_UP * LEAP_T):
				_fx_leap()
			if u2 >= 1.0:
				_alt = 0.0
				position = _to
				set_state(&"fan_aim")
				_look_land()
				_fx_touch(false)
		&"fan_aim":
			if _cue(dt, PLANT_AT * _aim_t):
				_fx_plant()
			if telegraphs.is_empty() and st > _aim_t + 0.4:
				_rest(0.4)
		&"phase":
			if _cue(dt, PHASE_AT * PHASE_TIME):
				_fx_phase()
			if _cue(dt, PHASE_AT * PHASE_TIME + SPLIT_OUT + SPLIT_HOLD + SPLIT_BACK):
				_fx_merge()
			if st >= PHASE_TIME:
				_rest(0.2)


## True on the tick `st` passes `at`.
func _cue(dt: float, at: float) -> bool:
	return st >= at and st - dt < at


func _rest(gap: float) -> void:
	release_token()
	_far_t = 0.0
	_alt = 0.0
	if not _p2 and hp <= max_hp * 0.5 and not world.player.dead:
		_start_phase()            # the phase change waits for nothing but its own recovery
		return
	_next_at = G.t + gap * (0.75 if _p2 else 1.0)
	set_state(&"idle")


func _think_idle(dt: float) -> void:
	var d := _prowl(dt)
	if G.t < _next_at or world.player.dead:
		return
	if not _p2 and hp <= max_hp * 0.5:
		_start_phase()
		return
	var turn: int = ORDER[_turn % ORDER.size()]
	if turn == FLURRY and d > FL_RANGE * Cfg.ARENA.size.x:
		# the hero keeps out of reach: it comes for a while, then goes on to its next move
		_far_t += dt
		if _far_t >= FAR_WAIT:
			_far_t = 0.0
			_turn += 1
		return
	if not want_token():
		return
	_far_t = 0.0
	_turn += 1
	match turn:
		CUT:
			if not _start_cut():
				release_token()       # the hero is against the wall right behind it, or in the strip its feet keep out of
		FLURRY:
			if not _start_flurry():
				release_token()       # jammed against a wall: no room to swing
		FAN:
			_start_fan()


## Never still: it closes to the distance its next move wants and circles there. Returns the
## distance to the hero.
func _prowl(dt: float) -> float:
	var pl := world.player
	var v := pl.position - position
	var d := v.length()
	var wide := Cfg.ARENA.size.x
	var turn: int = ORDER[_turn % ORDER.size()]
	var want := (FL_REACH if turn == FLURRY else KEEP) * wide
	var before := position
	var sp := move_speed() * (1.3 if _p2 else 1.0)
	if not pl.dead and d > 2.0:
		var dir := v / d
		var go := dir.orthogonal() * (_side * 0.7)          # circling
		if d > want + 14.0:
			go = dir
		elif d < want * 0.62:
			go = dir.orthogonal() * _side - dir * 0.6        # too close for what it plans: it slips round him
		position += go.limit_length(1.0) * (sp * dt)
	var q := Mx.clamp_to_rect(position, _room())
	if q.distance_squared_to(position) > 0.0001 and d <= want + 14.0:
		_side = -_side                                       # a wall: it circles back the other way
	position = q if q.distance_squared_to(before) < 100.0 else before.move_toward(q, sp * 2.0 * dt)
	var adv := before.distance_to(position)
	_moving = adv > 0.2
	if _moving:
		_walked += adv
	face_player()
	return d


func _dir_to_player() -> Vector2:
	var v := to_player()
	return v.normalized() if v.length() > 2.0 else Vector2(float(facing), 0.0)


# --- 일섬 -------------------------------------------------------------------------------------------------------

func _start_cut() -> bool:
	var court := Cfg.ARENA
	var wide := court.size.x
	var target := world.player.position
	var dir := _dir_to_player()
	var d := dist_to_player()
	var strip := minf(minf(_ray(position, dir, court) - 2.0, d + CUT_PAST * wide), CUT_MAX * wide)
	var lane := minf(strip, _ray(position, dir, _room()))
	if strip < CUT_MIN * wide or lane < CUT_MIN * wide:
		return false              # no line to cut, or nowhere for its feet to go: a cut is a DASH, never a slash on the spot
	_aim = dir
	_lane = lane
	if absf(dir.x) > 0.12:
		facing = 1 if dir.x > 0.0 else -1
	var w := maxf(CUT_WIND * _tm * (0.92 if _p2 else 1.0), WIND_MIN)
	var t := warn_strip(position, dir, strip, CUT_W * wide, w, dmg * CUT_DMG, {"heavy": true, "knock": CUT_KNOCK, "then": _cut_go})
	_wind = t.dur
	_own_tell()
	_echo_plan(target, dir, d)
	set_state(&"cut_wind")
	_fx_coil()
	return true


## The line fired: it IS at the other end now (six frames), and only the painted line hurt.
func _cut_go(landed: bool) -> void:
	_e_n = _e_i                       # an after-image that has not appeared yet never will
	_from = position
	_to = position + _aim * _lane
	set_state(&"cut_dash")
	_look_land()
	_fx_cut(_from, _to, landed, false)


## Work out where the after-images will stand: each one's line goes through the spot the hero is
## on NOW, turned evenly away from the boss's own line and from each other, from inside the room.
func _echo_plan(target: Vector2, dir: Vector2, d: float) -> void:
	_e_n = 0
	_e_i = 0
	var n := mini(_twins(), 2)
	if n <= 0:
		return
	var court := Cfg.ARENA
	var wide := court.size.x
	var room := _room()
	var far := clampf(d, ECHO_NEAR * wide, ECHO_FAR * wide)
	var turn_by := PI / float(n + 1)
	# the side with more court behind it
	var sgn := _side
	var a1 := Mx.clamp_to_rect(target - dir.rotated(turn_by) * far, room)
	var a2 := Mx.clamp_to_rect(target - dir.rotated(-turn_by) * far, room)
	if a2.distance_squared_to(target) > a1.distance_squared_to(target) + 4.0:
		sgn = -1.0
	elif a1.distance_squared_to(target) > a2.distance_squared_to(target) + 4.0:
		sgn = 1.0
	for k in n:
		var at := Mx.clamp_to_rect(target - dir.rotated(sgn * turn_by * float(k + 1)) * far, room)
		var v := target - at
		var ln := v.length()
		if ln < ECHO_NEAR * wide * 0.6:
			continue
		var dk := v / ln
		if _too_close(dk, dir) or (_e_n > 0 and _too_close(dk, _e_dir[0])):
			continue
		var strip := minf(minf(_ray(at, dk, court) - 2.0, ln + CUT_PAST * wide), CUT_MAX * wide)
		_e_kind[_e_n] = CUT
		_e_at[_e_n] = at
		_e_dir[_e_n] = dk
		_e_strip[_e_n] = strip
		_e_run[_e_n] = minf(strip, _ray(at, dk, room))
		_e_born[_e_n] = -1.0
		_e_went[_e_n] = -1.0
		_e_n += 1


## Two lines (not arrows: either way round) lie too close together to leave a wedge between them.
func _too_close(a: Vector2, b: Vector2) -> bool:
	return absf(a.cross(b)) < sin(ECHO_ANG)


## An after-image steps out and paints its own line.
func _echo_show(k: int) -> void:
	var wide := Cfg.ARENA.size.x
	var t := warn_strip(_e_at[k], _e_dir[k], _e_strip[k], CUT_W * wide, _wind, dmg * CUT_DMG * ECHO_DMG,
			{"knock": CUT_KNOCK * 0.7, "then": _echo_go.bind(k), "silent": true})
	flash = 0.0
	_e_wind[k] = t.dur
	_e_born[k] = G.t
	_e_went[k] = -1.0
	_echo_paint(k)
	_fx_echo_in(k)


func _echo_go(landed: bool, k: int) -> void:
	_e_went[k] = G.t
	if _e_kind[k] == CUT:
		_fx_cut(_e_at[k], _e_at[k] + _e_dir[k] * _e_run[k], landed, true)
	else:
		_fx_throw(_e_at[k], _e_dir[k], _fan_n - 1, true)


# --- 난무 -------------------------------------------------------------------------------------------------------

## Three fans, one step apart, painted together: the first falls after the full warning, the
## others a beat behind each other. It is aimed once.
func _start_flurry() -> bool:
	face_player()
	var aim := _dir_to_player()
	var wide := Cfg.ARENA.size.x
	var stride := minf(FL_STEP * wide, _ray(position, aim, _room()) * 0.5)
	for k in 3:
		_fl_r[k] = _fan_fit(position + aim * (stride * float(k)), aim, FL_R * wide)
	if _fl_r[0] < FL_FIT_MIN * wide:
		return false
	_aim = aim
	_stride = stride
	_from = position
	_to = position
	var w := maxf(FL_WIND * _tm * (0.92 if _p2 else 1.0), WIND_MIN)
	for k in 3:
		var t := warn_sector(position + _aim * (_stride * float(k)), _fl_r[k], _aim, FL_HALF, w + FL_GAP * float(k), dmg * FL_DMG,
				{"knock": FL_END_KNOCK if k == 2 else FL_KNOCK, "heavy": k == 2, "then": _fl_beat.bind(k), "silent": k > 0})
		if k == 0:
			_wind = t.dur
	_own_tell()
	set_state(&"fl_wind")
	_fx_rear()
	return true


## The widest fan (up to `r`) from `at` round `dir` that stays on the court: the shortest way to
## a wall anywhere on its arc. Nothing is ever painted (or hurts) past the border.
func _fan_fit(at: Vector2, dir: Vector2, r: float) -> float:
	var court := Cfg.ARENA
	var half := deg_to_rad(FL_HALF)
	for i in 9:
		r = minf(r, _ray(at, dir.rotated(half * (float(i) * 0.25 - 1.0)), court) - 2.0)
	return maxf(r, 1.0)


func _fl_beat(landed: bool, k: int) -> void:
	_beat = k
	_from = position
	_to = position + _aim * (_stride if k > 0 else 0.0)
	set_state(&"fl_hit")
	_look_land()
	_fx_beat(k, landed)


# --- 도약, 비수 ---------------------------------------------------------------------------------------------------

## The best landing spot: as far from the hero as a leap goes, away from him if the court allows,
## else round to the side with the most room.
func _leap_spot() -> Vector2:
	var room := _room()
	var target := world.player.position
	var away := -_dir_to_player()
	var far := LEAP_D * Cfg.ARENA.size.x
	var best := position
	var best_d := -1.0
	for i in 5:
		# straight away first, then 50 and 100 degrees to either side
		var ang := deg_to_rad(50.0) * float((i + 1) / 2) * (_side if i % 2 == 1 else -_side)
		var at := Mx.clamp_to_rect(position + away.rotated(ang) * far, room)
		var score := at.distance_to(target) - (40.0 if i > 0 else 0.0)
		if score > best_d:
			best_d = score
			best = at
	return best


func _start_fan() -> void:
	face_player()
	var court := Cfg.ARENA
	var wide := court.size.x
	_from = position
	_to = _leap_spot()
	var v := world.player.position - _to
	_aim = v.normalized() if v.length() > 2.0 else Vector2(float(facing), 0.0)
	_fan_n = 5 if _p2 else 3
	_fan_gap = deg_to_rad(FAN_STEP_2 if _p2 else FAN_STEP)
	_aim_t = maxf(FAN_WIND * _tm, FAN_WIND_MIN)
	var w := LEAP_T + _aim_t
	_fan_lanes(_to, _aim, _fan_n, w, 1.0, _fan_go)
	_wind = w
	_own_tell()
	_e_n = 0
	_e_i = 0
	set_state(&"leap")
	_fx_coil()


## `n` thin lanes from `at`, fanned round `dir`, each to the court's edge.
func _fan_lanes(at: Vector2, dir: Vector2, n: int, w: float, mul: float, then_fn: Callable) -> void:
	var court := Cfg.ARENA
	for i in n:
		var di := dir.rotated(_fan_gap * (float(i) - float(n - 1) * 0.5))
		var o := {"knock": FAN_KNOCK, "silent": i > 0}
		if i == 0:
			o["then"] = then_fn
		warn_strip(at, di, maxf(_ray(at, di, court), 1.0), FAN_W * court.size.x, w, dmg * FAN_DMG * mul, o)


## The knives are away. With an after-image about, its volley comes through the gaps.
func _fan_go(landed: bool) -> void:
	_alt = 0.0
	position = _to                    # (a stun can have held the leap up: it is on its spot now)
	_rec = FAN_REC * _rm
	set_state(&"fan_throw")
	_look_land()
	_fx_throw(position, _aim, _fan_n, landed)
	if _cyc >= 2 and not world.player.dead:
		_e_kind[0] = FAN
		_e_at[0] = position
		_e_dir[0] = _aim
		_e_born[0] = G.t
		_e_went[0] = -1.0
		_e_wind[0] = maxf(FAN_ECHO * _tm, WIND_MIN)
		_echo_paint(0)
		_fan_lanes(position, _aim, _fan_n - 1, _e_wind[0], ECHO_DMG, _echo_go.bind(0))
		flash = 0.0


# --- half HP, death ------------------------------------------------------------------------------------------------

func _start_phase() -> void:
	_p2 = true
	_turn = 0
	face_player()
	var wide := Cfg.ARENA.size.x
	var f := float(facing)
	var keep := SIDE_ROOM * wide * 0.6
	var behind := _ray(position, Vector2(-f, 0.0), Cfg.ARENA) - keep
	var ahead := _ray(position, Vector2(f, 0.0), Cfg.ARENA) - keep
	# back to back with it if the court has the room there, else in front of it
	_split = -f * minf(SPLIT_D * wide, behind) if behind >= minf(SPLIT_D * wide, ahead) else f * minf(SPLIT_D * wide, ahead)
	set_state(&"phase")
	_sp_gen += 1
	G.fx.custom(_paint_split.bind(_sp_gen), PHASE_TIME + 0.6, true)
	_fx_reel()


func apply_hit(h: Hit) -> void:
	super.apply_hit(h)
	if h.src != &"dot" and not dead:
		_look_hurt(h)


## The base would swell the body and pop it within 0.15 s. A boss falls first: tick() stages the
## fall (DEATH_TIME) and only then hands the body to the World to pop.
func on_death(_h: Hit) -> void:
	for k in 2:
		_e_born[k] = -1.0
	dying_t = -1.0
	_death_t = 0.0
	stun_t = 0.0
	stagger_t = 0.0
	push = Vector2.ZERO
	set_state(&"death")
	_look_land()


func tick(dt: float) -> void:
	if _death_t < 0.0:
		super.tick(dt)
		if state == &"spawn" and spawn_delay <= 0.0 and not preview and _cue(dt, SPAWN_TIME * POP_FROM):
			_fx_drop()
		_echo_tick()
		_look_tick(dt)
		return
	var before := _death_t
	_death_t += dt
	st += dt
	if _alt > 0.0:
		_alt = maxf(0.0, _alt - Cfg.GRAVITY * (0.25 + 1.6 * _death_t) * dt)     # struck out of a leap: it drops
	if before < DEATH_KNEES * DEATH_TIME and _death_t >= DEATH_KNEES * DEATH_TIME:
		_fx_knees()
	if before < DEATH_FLAT * DEATH_TIME and _death_t >= DEATH_FLAT * DEATH_TIME:
		_fx_flat()
	tick_body(dt)
	_look_tick(dt)
	if _death_t >= DEATH_TIME:
		_fx_gone()
		dying_t = 0.15            # the World pops what is left on this same tick (Feel.enemy_burst)
	queue_redraw()


## After-images that have done their cut (or lost their warning) go.
func _echo_tick() -> void:
	for k in 2:
		if _e_born[k] < 0.0:
			continue
		if _e_went[k] >= 0.0:
			if G.t - _e_went[k] >= DASH_T + 0.04:
				_e_born[k] = -1.0
				_fx_echo_out(k)
		elif G.t - _e_born[k] > _e_wind[k] + 0.3:
			_e_born[k] = -1.0     # its warning was cancelled


# ======== LOOK ========
# Everything below is presentation: the figure, its poses, its effects. Nothing here changes
# what hits whom.
#
# The figure stands on the Rig's skeleton (Rig.solve) at FIG times the hero's size and is inked
# here: solid ink limbs that bend as curves, a white-filled chest, a white horned mask, a long
# mane on a cloth chain, two white swords. RED is only ever the threat: the swords from the moment
# a warning appears until the strike is over, and the knives.

const FIG := 1.55                 # x the hero's skeleton
const RUN_PX := 0.034             # run-cycle phase per px walked
const LW_SHARE := 0.67            # its line, as a share of the house line (Rig.LW): finer, so slim limbs keep a white inside
const BLADE := 76.0               # sword length
const BLADE_W := 12.0
const BLADE_LW := 3.2             # its outline (finer than the body's: a sword is thin)
const KNIFE := 22.0
const HOSE_N := 8
const MANE := 64.0                # how long the ribbon at the back of its head is
const MASK_W := 23.0              # half width
const MASK_H := 50.0
const BLEND_IN := 0.09            # a new move starts from the pose the last one was drawn in
const ECHO_IN := 0.12             # an after-image slides out to its spot this fast
const F_GRIM := 10                # (faces beyond Kit's moods)

## The mask: a shield — a broad flat brow, cheeks, a chin that comes to a point.
static var MASK: PackedVector2Array = Kit.rounded(PackedVector2Array([
	Vector2(0.0, 0.0), Vector2(-0.96, -0.5), Vector2(-0.8, -1.0), Vector2(0.8, -1.0), Vector2(0.96, -0.5)]), 0.34)
## The coat's half widths at its five levels (hem, waist, chest, shoulders, shoulder tops): back, front.
const COAT_B: Array[float] = [19.0, 10.0, 15.0, 21.0, 12.0]
const COAT_F: Array[float] = [22.0, 11.0, 17.0, 21.0, 12.0]
static var _hb: PackedVector2Array = PackedVector2Array()        # scratch: one hose / horn / blade at a time
static var _cb: PackedVector2Array = PackedVector2Array()        # scratch: the coat's corners ...
static var _cs: PackedVector2Array = PackedVector2Array()        # ... and its outline

var _tp := Rig.new_pose()         # target pose: the clip (or the idle / run built in code)
var _sp := Rig.new_pose()         # shown pose: the target plus what the springs still owe it
var _bp := Rig.new_pose()         # the target when the state last changed (blend-in)
var _gp := Rig.new_pose()         # an after-image's pose
var _mo := Rig.Motion.new()
var _jo := Rig.Joints.new()
var _jg := Rig.Joints.new()       # an after-image's joints
var _tail: Vector2 = Vector2.ZERO  # world: the free end of the ribbon at the back of its head (a spring drags it along)
var _tail_v: Vector2 = Vector2.ZERO
var _tail_on: bool = false
var _blend: float = 0.0
var _ouch: float = 0.0            # 0..1.6 a hit's flinch, running out
var _ouch_way: float = -1.0
var _tell: float = 0.0            # > 0: a warning has just appeared, the swords pop
var _posed: bool = false          # dev: posed by hand (sheet_pose), not by a fight
var _planted: bool = false        # the swords stand in the floor (the knife fan)
var _pl_f: Vector2 = Vector2.ZERO # figure space: where their hilts are
var _pl_b: Vector2 = Vector2.ZERO
var _flr: float = 1.0             # figure space: the floor under the figure being drawn (no sword goes below it)
var _g_line: Color = Pal.ENEMY    # the boss's own colours, put away while an after-image is drawn
var _g_fill: Color = Pal.LIGHT
var _g_mark: Color = Pal.DARK
var _g_solid: bool = false
var _ci: CanvasItem = null        # what the figure is being drawn on: this node, or the effects' ground layer (an after-image)
var _org: Vector2 = Vector2.ZERO  # ... and where this node's origin is on it
var _e_gen: PackedInt32Array = PackedInt32Array([0, 0])   # which appearance of an after-image a painter belongs to
var _sp_gen: int = 0


func _look_setup() -> void:
	body_col = Pal.ENEMY
	_ci = self
	_mo.gain = 0.9
	if _hb.size() < 16:
		_hb.resize(16)
		_cb.resize(10)
		_cs.resize(20)
	Rig.sample(Clips.ENTER, 0.0, _tp)
	Rig.copy(_sp, _tp)
	Rig.copy(_bp, _tp)


func set_state(s: StringName) -> void:
	Rig.copy(_bp, _tp)
	_blend = BLEND_IN
	super.set_state(s)


## A strike has just landed (called on the tick the warning fires): show its drawing NOW, not a
## blend toward it — the sword is through on the very frame the area flashes.
func _look_land() -> void:
	_blend = 0.0
	_look_tick(0.0)


func _look_hurt(h: Hit) -> void:
	var big := h.feel == &"heavy" or h.feel == &"blade_heavy" or h.feel == &"skill" or h.feel == &"blast" or h.crit
	_ouch = minf(_ouch + (1.0 if big else 0.55), 1.6)
	var d := h.dir if h.dir != Vector2.ZERO else position - h.origin
	_ouch_way = -1.0 if d.x * float(facing) <= 0.0 else 1.0


## The swords are the threat's colour from the moment a warning appears until the strike is over.
func _hot() -> bool:
	return state == &"cut_wind" or state == &"cut_dash" or state == &"fl_wind" or (state == &"fl_hit" and (_beat < 2 or st < 0.12))


## The knives are in its hands (0 = no, else how far they are spread).
func _knives() -> float:
	if state != &"fan_aim":
		return 0.0
	return clampf((st / maxf(_aim_t, 0.01) - 0.4) / 0.22, 0.0, 1.0)


## Once per world tick: the pose for this instant.
func _look_tick(dt: float) -> void:
	if _tell > 0.0:
		_tell -= dt
	_pose_target()
	if st < _blend and _blend > 0.0:
		Rig.blend(_tp, _bp, _tp, Mx.ease(Mx.E.OUT_CUBIC, st / _blend))
	if _ouch > 0.0:
		# struck: the head snaps away from the blow and the chest gives; the springs do the rest
		var k := _ouch
		_tp[Rig.HEAD] += 16.0 * k * _ouch_way
		_tp[Rig.TORSO] += 7.0 * k * _ouch_way
		_tp[Rig.SPINE] -= 6.0 * k
		_tp[Rig.SQUASH] -= 0.04 * k
		_ouch = maxf(0.0, _ouch - dt * 5.5)
	Rig.follow(_mo, _tp, _sp, dt)
	Rig.solve(_sp, _jo, FIG, dt)
	# the swords: planted from a beat into the aim until it has pulled them out again
	var was := _planted
	_planted = (state == &"fan_aim" and st >= PLANT_AT * _aim_t) or (state == &"fan_throw" and st < PULL_AT * _rec)
	if _planted and not was:
		# they stand where the hands drove them in: upright, most of the blade out of the floor, apart
		_pl_f = _jo.hand(true)
		_pl_b = _jo.hand(false)
		_pl_f.y = minf(_pl_f.y, -BLADE * 0.62)
		_pl_b.y = minf(_pl_b.y, -BLADE * 0.56)
		if _pl_f.x - _pl_b.x < 26.0:
			var mx := (_pl_f.x + _pl_b.x) * 0.5
			_pl_f.x = mx + 13.0
			_pl_b.x = mx - 13.0
	# the ribbon's free end: sprung in the world toward where it would hang, so it streams behind
	# a dash and swings through when the head stops
	var rest := _nape() + Vector2(-float(facing) * (MANE * 0.5 + 6.0 * sin(G.t * 2.3)), MANE * 0.8)
	if not _tail_on or dt <= 0.0 or rest.distance_squared_to(_tail) > 160000.0:
		_tail_on = true
		_tail = rest
		_tail_v = Vector2.ZERO
	else:
		var h := minf(dt, 0.034)
		_tail_v += ((rest - _tail) * 120.0 - _tail_v * 13.0) * h
		_tail += _tail_v * h
		var anchor := _nape()
		var off := _tail - anchor
		if off.length() > MANE * 1.25:
			_tail = anchor + off.normalized() * (MANE * 1.25)     # cloth does not stretch far


## World: where the ribbon is tied (the back of the head).
func _nape() -> Vector2:
	var up := _jo.head_ax
	var n := _jo.p[Rig.J_HEAD] - up * (MASK_H * 0.06) + Vector2(up.y, -up.x) * (MASK_W * 0.82)
	return position + Vector2(n.x * float(facing), n.y - _lift() - z)


## How far off the floor the figure is drawn (a leap).
func _lift() -> float:
	return _alt


## The mark on the floor stays until it is ON it (the base takes it away when a body sprouts).
func spawn_mark() -> float:
	if not preview and not _entered and spawn_delay <= 0.0 and (state != &"spawn" or st / SPAWN_TIME >= POP_FROM):
		return 1.0
	return super.spawn_mark()


func _pose_target() -> void:
	var out := _tp
	match state:
		&"spawn":
			Rig.sample(Clips.ENTER, 0.0, out)
		&"enter":
			Rig.sample(Clips.ENTER, clampf(st / ENTER_TIME, 0.0, 1.0), out)
		&"cut_wind":
			var u := clampf(st / maxf(_wind, 0.01), 0.0, 1.0)
			Rig.sample(Clips.CUT_WIND, u, out)
			_shiver(out, u)
		&"cut_dash":
			Rig.copy(out, Clips.CUT_FLY)
		&"cut_rec":
			var u2 := clampf(st / maxf(_rec, 0.01), 0.0, 1.0)
			Rig.sample(Clips.CUT_REC, u2, out)
			if u2 > 0.1 and u2 < 0.6:
				_pant(out, 0.6)
		&"fl_wind":
			var u3 := clampf(st / maxf(_wind, 0.01), 0.0, 1.0)
			Rig.sample(Clips.FL_WIND, u3, out)
			_shiver(out, u3)
		&"fl_hit":
			var c: Array = Clips.FL_1 if _beat == 0 else (Clips.FL_2 if _beat == 1 else Clips.FL_3)
			Rig.sample(c, clampf(st / (FL_HOLD if _beat >= 2 else FL_GAP), 0.0, 1.0), out)
		&"fl_rec":
			var u4 := clampf(st / maxf(_rec, 0.01), 0.0, 1.0)
			Rig.sample(Clips.FL_REC, u4, out)
			if u4 > 0.14 and u4 < 0.76:
				_pant(out, 1.0)
		&"leap":
			Rig.sample(Clips.LEAP, clampf(st / LEAP_T, 0.0, 1.0), out)
		&"fan_aim":
			var u5 := clampf(st / maxf(_aim_t, 0.01), 0.0, 1.0)
			Rig.sample(Clips.FAN_AIM, u5, out)
			if u5 > 0.66:
				_shiver(out, u5)
		&"fan_throw":
			Rig.sample(Clips.FAN_THROW, clampf(st / maxf(_rec, 0.01), 0.0, 1.0), out)
		&"phase":
			var u6 := clampf(st / PHASE_TIME, 0.0, 1.0)
			Rig.sample(Clips.PHASE, u6, out)
			if u6 > 0.2 and u6 < PHASE_AT - 0.02:
				_shiver(out, 1.0)
			elif u6 > PHASE_AT + 0.05 and u6 < 0.8:
				_shiver(out, 0.3)         # the held pose is alive
		&"death":
			Rig.sample(Clips.DEATH, clampf(_death_t / DEATH_TIME, 0.0, 1.0), out)
		_:
			if stun_t > 0.0 and not preview:
				Rig.copy(out, Clips.STUN)
				_pant(out, 0.7)
			elif _moving:
				Rig.run(out, Clips.RUN, _walked * RUN_PX, Clips.RUN_STYLE)
			else:
				Rig.idle(out, Clips.STAND, G.t + float(seed_id % 17), 1.3)
				# en garde is alive: the front sword's point draws a slow circle
				out[Rig.WEAPON_F] += sin(G.t * 1.9) * 5.0
				out[Rig.WEAPON_B] += sin(G.t * 1.5 + 1.0) * 4.0


## A held wind-up is never a frozen drawing: it trembles, harder toward the end.
func _shiver(out: PackedFloat32Array, u: float) -> void:
	var k := 0.4 + 1.6 * u * u
	var s1 := sin(G.t * 61.0)
	var s2 := sin(G.t * 47.0 + 1.3)
	out[Rig.ARM_F] += s1 * 1.5 * k
	out[Rig.ARM_B] -= s2 * 1.5 * k
	out[Rig.WEAPON_F] += s2 * 2.2 * k
	out[Rig.WEAPON_B] += s1 * 2.2 * k
	out[Rig.HEAD] += s1 * 0.6 * k


## Out of breath: the back heaves.
func _pant(out: PackedFloat32Array, k: float) -> void:
	var br := sin(G.t * 9.0)
	out[Rig.SPINE] += br * 4.0 * k
	out[Rig.TORSO] += br * 1.6 * k
	out[Rig.HEAD] -= br * 3.0 * k
	out[Rig.SQUASH] += br * 0.012 * k


func _face_now() -> int:
	if _death_t >= 0.0 or _ouch > 0.5:
		return Kit.OUCH
	match state:
		&"cut_rec":
			return Kit.SHUT if st < 0.6 * _rec else Kit.ANGRY
		&"fl_rec":
			return Kit.OUCH if st < 0.76 * _rec else Kit.ANGRY
		&"fan_throw":
			var u := st / maxf(_rec, 0.01)
			return F_GRIM if u > 0.2 and u < PULL_AT else Kit.ANGRY
		&"phase":
			return Kit.OUCH if st < 0.2 * PHASE_TIME else Kit.ANGRY
		&"idle":
			if stun_t > 0.0:
				return Kit.SHUT
			return Kit.ANGRY if _p2 else F_GRIM
	return Kit.ANGRY


func draw_body() -> void:
	if preview:
		_pose_target()
		Rig.copy(_sp, _tp)
		Rig.solve(_sp, _jo, FIG, 0.0)
	if not preview and not _posed and (state == &"spawn" or not _entered):
		return                                # not here yet: only its mark is, until it lands on it (no body off the court)
	var lift := _lift()
	_ci = self
	_org = Vector2.ZERO
	Kit.begin(self, true)
	Kit.lw = Rig.LW * LW_SHARE / maxf(draw_scale, 0.01)
	var sx := float(facing) * draw_scale
	# (in a fight the after-images are painted on the effects' ground layer: _paint_echo, _paint_split)
	if _posed and state == &"phase":
		_draw_split()
	# the mane (it lives in the world, so the figure's flip is taken off for it)
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not preview and _tail_on:
		var a := _nape() - position
		var b := _tail - position
		_curve3(a, a.lerp(b, 0.5) + Vector2(-float(facing) * 12.0, -10.0), b)
		Ink.path(_ci, _hb, 7.5, Kit.line, 2.0, HOSE_N)
	_ci.draw_set_transform(draw_at + Vector2(0.0, -lift), 0.0, Vector2(sx * draw_sq.x, draw_scale * draw_sq.y))
	_flr = lift + 1.0
	_draw_fig(_jo, _hot() and not Kit.solid, _face_now(), _planted, _knives(), preview)


## The figure on joints `jj`, in the colours Kit holds right now.
func _draw_fig(jj: Rig.Joints, hot: bool, face: int, planted: bool, knives: float, tail: bool) -> void:
	var p := jj.p
	var hip := p[Rig.J_HIP]
	var sh := p[Rig.J_SH]
	var pop := 1.5 if _tell > 0.0 and hot else 1.0
	# the far sword and its arm
	if planted:
		_blade(_pl_b, Vector2(-0.1, 1.0).normalized(), false, 1.0)
	else:
		_blade(p[Rig.J_HA_B], jj.weapon_dir(false), hot, pop)
	_limb(p[Rig.J_SH_B], p[Rig.J_EL_B], p[Rig.J_HA_B], 13.0, 10.0 * (1.0 + 0.5 * jj.sw[1]))
	if knives > 0.0:
		_fan_in_hand(p[Rig.J_EL_B], p[Rig.J_HA_B], knives)
	# legs
	_leg(p[Rig.J_HP_B], p[Rig.J_KN_B], p[Rig.J_FT_B], jj.sw[3])
	_leg(p[Rig.J_HP_F], p[Rig.J_KN_F], p[Rig.J_FT_F], jj.sw[2])
	# a short tail for figures that have no cloth chain (the wave card, an after-image)
	if tail:
		var up0 := jj.head_ax
		var root := p[Rig.J_HEAD] - up0 * (MASK_H * 0.06) + Vector2(up0.y, -up0.x) * (MASK_W * 0.82)
		_curve3(root, root + Vector2(-28.0, 14.0), root + Vector2(-MANE * 0.5, MANE * 0.8))
		Ink.path(_ci, _hb, 7.5, Kit.line, 2.0, HOSE_N)
	# the sash: one end hanging behind the hip
	var back := Vector2(jj.tan0.y, -jj.tan0.x)
	var sway := sin(G.t * 3.1) * 4.0
	_curve3(hip + back * 8.0, hip + back * 24.0 + Vector2(0.0, 8.0), hip + back * (22.0 + sway) + Vector2(0.0, 40.0))
	Ink.path(_ci, _hb, 8.0, Kit.line, 2.6, HOSE_N)
	_coat(jj)
	var fwd := Vector2(-jj.tan1.y, jj.tan1.x)
	Ink.stroke(_ci, sh + fwd * 11.0 - jj.tan1 * 2.0, hip.lerp(sh, 0.3) - fwd * 6.0, 3.0, Kit.mark)      # a strap
	Ink.stroke(_ci, hip + back * 8.0 + jj.tan0 * 3.0, hip - back * 8.0 + jj.tan0 * 3.0, 6.0, Kit.mark)   # the sash
	# the head
	_draw_head(jj, face)
	# the near sword and its arm, over everything
	if planted:
		_blade(_pl_f, Vector2(0.12, 1.0).normalized(), false, 1.0)
	else:
		_blade(p[Rig.J_HA_F], jj.weapon_dir(true), hot, pop)
	_limb(p[Rig.J_SH_F], p[Rig.J_EL_F], p[Rig.J_HA_F], 14.0, 10.5 * (1.0 + 0.5 * jj.sw[0]))
	if knives > 0.0:
		_fan_in_hand(p[Rig.J_EL_F], p[Rig.J_HA_F], knives)


## The coat: ONE closed outline from the hem of a short skirt, in at the waist, out to the
## shoulders and over them — five levels up the (curved) spine, a back and a front edge each,
## corners cut round. Filled level by level, then inked once all the way round.
func _coat(jj: Rig.Joints) -> void:
	var hip := jj.p[Rig.J_HIP]
	var sh := jj.p[Rig.J_SH]
	var t0 := jj.tan0
	var t1 := jj.tan1
	var mid := hip.lerp(hip + t0 * (hip.distance_to(sh) * 0.5), 0.55).lerp((hip + t0 * (hip.distance_to(sh) * 0.5)).lerp(sh, 0.55), 0.55)
	var tm := (t0 + t1).normalized()
	for i in 5:
		var c := mid
		var t := tm
		match i:
			0:
				c = hip - t0 * 24.0
				t = t0
			1:
				c = hip + t0 * 5.0
				t = t0
			3:
				c = sh - t1 * 2.0
				t = t1
			4:
				c = sh + t1 * 9.0
				t = t1
		var n := Vector2(-t.y, t.x)           # forward
		# the fill first, a little inside the corners (the outline cuts them round)
		var ci := c + t * (3.0 if i == 0 else (-3.0 if i == 4 else 0.0))
		_cb[i] = ci - n * (COAT_B[i] - 3.0)
		_cb[9 - i] = ci + n * (COAT_F[i] - 3.0)
		_cs[i] = c - n * COAT_B[i]
		_cs[9 - i] = c + n * COAT_F[i]
	for i in 4:
		Ink.quad(_ci, _cb[i], _cb[i + 1], _cb[8 - i], _cb[9 - i], Kit.fill)
	for i in 10:
		_cb[i] = _cs[i]
	# cut every corner once (Chaikin): 10 corners → 20 points of a soft outline
	for i in 10:
		var a := _cb[i]
		var b := _cb[(i + 1) % 10]
		_cs[i * 2] = a.lerp(b, 0.25)
		_cs[i * 2 + 1] = a.lerp(b, 0.75)
	Ink.loop(_ci, _cs, Kit.lw, Kit.line, 20)


## A quadratic curve a → b bent by `ctrl`: fills the scratch buffer (HOSE_N points).
func _curve3(a: Vector2, ctrl: Vector2, b: Vector2) -> void:
	for i in HOSE_N:
		var u := float(i) / float(HOSE_N - 1)
		_hb[i] = a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)


## The scratch curve as a sleeve: outlined, white inside.
func _hose(w0: float, w1: float) -> void:
	Ink.path(_ci, _hb, w0, Kit.line, w1, HOSE_N)
	Ink.path(_ci, _hb, w0 - Kit.lw * 2.0, Kit.fill, maxf(w1 - Kit.lw * 2.0, 0.6), HOSE_N)


## An arm: one sleeve bending through the elbow, a dark fist.
func _limb(a: Vector2, e: Vector2, b: Vector2, w0: float, w1: float) -> void:
	_curve3(a, e * 2.0 - (a + b) * 0.5, b)
	_hose(w0, w1)
	Ink.disc(_ci, b, maxf(w1 * 0.5 + 0.5, 6.0), Kit.line)


func _leg(a: Vector2, kn: Vector2, ft: Vector2, swell: float) -> void:
	_curve3(a, kn * 2.0 - (a + ft) * 0.5, ft)
	_hose(17.0, 11.0 * (1.0 + 0.5 * swell))
	# the foot: a dark slipper, flat and forward on the floor, hanging off the shin in the air
	var toe := Vector2(1.0, 0.0)
	if ft.y < _flr - 6.0:
		var shin := (ft - kn).normalized()
		toe = (shin * 0.8 + Vector2(0.6, 0.3)).normalized()
	Ink.taper(_ci, ft - toe * 3.0, ft + toe * 15.0, 11.0, 5.0, Kit.line)


## A sword from `hand` along `dir`: a slim curved blade, white with a fine outline — or the one
## red, all of it, while it is the threat. It never goes below the floor (a planted sword, a
## tip resting on the ground: the rest is IN the ground).
func _blade(hand: Vector2, dir: Vector2, hot: bool, pop: float) -> void:
	var ln := BLADE
	if dir.y > 0.05:
		ln = clampf((_flr - hand.y) / dir.y, 6.0, BLADE)
	var side := Vector2(dir.y, -dir.x)
	if side.y > 0.0:
		side = -side                                  # the back of the blade is its upper edge
	for i in 6:
		var u := float(i) / 5.0
		_hb[i] = hand + dir * (ln * u) + side * (BLADE * 0.07 * u * u)
	var edge := Pal.DANGER if hot else Kit.line
	var core := Pal.DANGER if hot else Kit.fill
	var w := BLADE_W * pop
	Ink.path(_ci, _hb, w, edge, 2.4, 6)
	Ink.path(_ci, _hb, w - BLADE_LW * 2.0, core, 0.5, 5)
	Ink.stroke(_ci, hand - dir * 9.0, hand, 5.0, Kit.line)                          # the grip
	Ink.stroke(_ci, hand - side * 6.5, hand + side * 6.5, 4.0, Kit.line)            # the guard


## Three knives spread like cards in a fist (the threat: red).
func _fan_in_hand(el: Vector2, hand: Vector2, spread: float) -> void:
	var d := (hand - el).normalized()
	for i in 3:
		var dd := d.rotated(deg_to_rad(26.0) * (float(i) - 1.0) * spread)
		Ink.taper(_ci, hand, hand + dd * (KNIFE * (0.5 + 0.5 * spread)), 5.0, 1.2, Pal.DANGER)


## The mask: a long white face, two horns (the near one longer), slit eyes, a fanged grin.
func _draw_head(jj: Rig.Joints, face: int) -> void:
	var up := jj.head_ax
	var fwd := Vector2(-up.y, up.x)
	var c := jj.p[Rig.J_HEAD]
	var st2 := jj.head_st
	var chin := c - up * (MASK_H * 0.5 * st2)
	var rot := atan2(up.x, -up.y)
	# the far horn, behind the mask
	var top := c + up * (MASK_H * 0.36 * st2)
	_curve3(top - fwd * 9.0, top - fwd * 22.0 + up * 16.0, top - fwd * 14.0 + up * 36.0)
	Ink.path(_ci, _hb, 9.0, Kit.line, 1.6, HOSE_N)
	Kit.blob(_ci, MASK, chin, MASK_W, MASK_H, Vector2(1.0 / sqrt(st2), st2), 0.0, 0.0, rot)
	# the near horn, over its brow
	_curve3(top + fwd * 7.0, top + fwd * 24.0 + up * 14.0, top + fwd * 15.0 + up * 42.0)
	Ink.path(_ci, _hb, 10.0, Kit.line, 1.8, HOSE_N)
	# the face
	var eye := Kit.at(0.36, -0.6)
	if face == F_GRIM:
		Ink.stroke(_ci, eye - fwd * 6.5 - up * 1.0, eye + fwd * 6.5 + up * 2.0, 4.2, Kit.mark)
	else:
		Kit.eye_px(_ci, eye, 4.6, face)
	Kit.curve(_ci, Kit.at(-0.3, -0.84), Kit.at(0.3, -0.8), Kit.at(0.84, -0.66), Kit.lw * 0.7, 2.4)        # the brow
	var m0 := Kit.at(0.06, -0.3)
	var m1 := Kit.at(0.8, -0.36)
	Kit.curve(_ci, m0, Kit.at(0.46, -0.2), m1, Kit.lw * 0.6, 2.2)                                            # the grin
	Ink.taper(_ci, m0.lerp(m1, 0.28) - up * 1.0, m0.lerp(m1, 0.28) + up * 9.0, 4.4, 1.0, Kit.mark)        # fangs
	Ink.taper(_ci, m0.lerp(m1, 0.74) - up * 1.0, m0.lerp(m1, 0.74) + up * 8.0, 4.0, 1.0, Kit.mark)


## An after-image: the same drawing in grey line, in the wind-up (or the cut) of its own.
func _draw_echo(k: int) -> void:
	var age := G.t - _e_born[k]
	var at := _e_at[k]
	var dir := _e_dir[k]
	var hot := true
	var knives := 0.0
	if _e_kind[k] == CUT:
		if _e_went[k] >= 0.0:
			var u := clampf((G.t - _e_went[k]) / DASH_T, 0.0, 1.0)
			at = at + dir * (_e_run[k] * Mx.ease(Mx.E.OUT_QUAD, u))
			Rig.copy(_gp, Clips.CUT_FLY)
		else:
			# it steps out of the boss to its spot, coiling as it goes
			var boss_was := position if state == &"cut_wind" else at
			at = boss_was.lerp(at, Mx.ease(Mx.E.OUT_CUBIC, clampf(age / ECHO_IN, 0.0, 1.0)))
			Rig.sample(Clips.CUT_WIND, clampf(0.12 + age / maxf(_e_wind[k], 0.01), 0.0, 1.0), _gp)
	else:
		hot = false
		at += Vector2(-dir.x, -dir.y) * 22.0
		if _e_went[k] >= 0.0:
			Rig.sample(Clips.FAN_THROW, 0.05, _gp)
		else:
			var ua := clampf(age / maxf(_e_wind[k], 0.01), 0.0, 1.0)
			Rig.sample(Clips.FAN_AIM, 0.45 + 0.55 * ua, _gp)
			knives = clampf(ua * 4.0, 0.0, 1.0)
	Rig.solve(_gp, _jg, FIG, 0.0)
	var face_x := 1.0 if dir.x >= 0.0 else -1.0
	if absf(dir.x) <= 0.12:
		face_x = float(facing)
	_ghost_begin(at - position, face_x)
	_draw_fig(_jg, hot, Kit.ANGRY, false, knives, true)
	_ghost_end()


## Half HP: the after-image is torn out of the figure, the two of them stand in the same pose for
## a beat (back to back where the court has the room), and it is drawn back in.
func _draw_split() -> void:
	var t := st - PHASE_AT * PHASE_TIME
	if t <= 0.0 or t >= SPLIT_OUT + SPLIT_HOLD + SPLIT_BACK:
		return
	var u := 1.0
	if t < SPLIT_OUT:
		u = Mx.ease(Mx.E.OUT_BACK, t / SPLIT_OUT)
	elif t > SPLIT_OUT + SPLIT_HOLD:
		u = 1.0 - Mx.ease(Mx.E.IN_CUBIC, (t - SPLIT_OUT - SPLIT_HOLD) / SPLIT_BACK)
	_ghost_begin(Vector2(_split * u, 0.0), 1.0 if _split > 0.0 else -1.0)
	_draw_fig(_jo, false, Kit.ANGRY, false, 0.0, true)
	_ghost_end()


## An after-image is grey line art whatever is happening to the boss itself: the boss's own
## colours are put away while it is drawn.
func _ghost_begin(off: Vector2, face_x: float) -> void:
	_ci.draw_set_transform(_org + off, 0.0, Vector2(face_x * draw_scale, draw_scale))
	_flr = 1.0
	_g_line = Kit.line
	_g_fill = Kit.fill
	_g_mark = Kit.mark
	_g_solid = Kit.solid
	Kit.solid = false
	Kit.line = Pal.MID
	Kit.fill = Pal.LIGHT
	Kit.mark = Pal.MID


func _ghost_end() -> void:
	Kit.line = _g_line
	Kit.fill = _g_fill
	Kit.mark = _g_mark
	Kit.solid = _g_solid


# After-images are NOT drawn by this node. A hit turns every pixel a struck body draws one flat
# tone (Actor.hit_blink swaps the node's material), and an after-image is not the body that was
# hit. They are painted on the effects' ground layer instead: under every figure, never blinking.

## After-image `k` has appeared: hand it a painter for as long as it can last.
func _echo_paint(k: int) -> void:
	_e_gen[k] += 1
	G.fx.custom(_paint_echo.bind(k, _e_gen[k]), _e_wind[k] + 1.5, true)


func _paint_echo(ci: CanvasItem, _u: float, k: int, gen: int) -> void:
	if _e_born[k] < 0.0 or _e_gen[k] != gen:
		return
	_paint_begin(ci)
	_draw_echo(k)
	_paint_end()


func _paint_split(ci: CanvasItem, _u: float, gen: int) -> void:
	if state != &"phase" or _sp_gen != gen:
		return
	_paint_begin(ci)
	_draw_split()
	_paint_end()


func _paint_begin(ci: CanvasItem) -> void:
	_ci = ci
	_org = position
	Kit.begin(self, true)
	Kit.lw = Rig.LW * LW_SHARE / maxf(draw_scale, 0.01)


func _paint_end() -> void:
	_ci = self
	_org = Vector2.ZERO


# --- effects (pooled; nothing is left on the court) ---------------------------------------------------------

func _seen() -> bool:
	return world.on_screen(position, -200.0)


## It lands (the arrival, or a leap).
func _fx_touch(first: bool) -> void:
	pop_squash(1.28, 0.76)
	for i in 4:
		G.fx.dust(position + Vector2((float(i) - 1.5) * 26.0, 0.0), 4, 170.0)
	G.fx.ring(position, 20.0, 150.0 if first else 110.0, 0.24, Pal.DARK, 5.0, 0.45)
	Sfx.play(&"jump_land", 0.8 if first else 0.6, 1.1)
	if first:
		# it comes down the way it cuts: one streak from the court's top line onto its mark
		var top := Vector2(position.x, _top_line())
		G.fx.thrust(top, position + Vector2(0.0, -30.0), 30.0, Pal.DARK, 0.14)
		G.fx.thrust(top + Vector2(-22.0, 0.0), position + Vector2(-22.0, -96.0), 6.0, Pal.DARK, 0.12)
		G.fx.thrust(top + Vector2(24.0, 0.0), position + Vector2(24.0, -70.0), 6.0, Pal.DARK, 0.12)
		Sfx.play(&"dash", 0.6, 0.9)
	if _seen():
		G.fx.shake(0.45 if first else 0.22)
		if first:
			G.fx.zoom_punch(0.04)
			G.fx.hitstop(0.05)


## A beat before it lands: a thin line drops from the court's top line onto the mark.
func _fx_drop() -> void:
	G.fx.line(Vector2(position.x, _top_line()), position, Pal.MID, 3.0, SPAWN_TIME * (1.0 - POP_FROM))


## A flick of both swords (the arrival, standing up after a cut).
func _fx_flick() -> void:
	var c := position + Vector2(0.0, -78.0)
	var f := float(facing)
	G.fx.slash(c + Vector2(f * 34.0, 0.0), 0.3 if f > 0.0 else PI - 0.3, 62.0, 80.0, {"thick": 9.0, "life": 0.1, "sweep": f})
	Sfx.play(&"slash_2", 0.5, 1.3)


func _fx_coil() -> void:
	G.fx.dust(position - _aim * 18.0, 4, 120.0)
	Sfx.play(&"sheathe", 0.7, 1.1)


## The cut: the body's streak down the line, one needle through all of it, and it is over.
func _fx_cut(a: Vector2, b: Vector2, landed: bool, grey: bool) -> void:
	var col := Pal.MID if grey else Pal.DARK
	var d := (b - a).normalized() if a.distance_squared_to(b) > 1.0 else _aim
	var ln := a.distance_to(b)
	G.fx.thrust(a + Vector2(0.0, -40.0), b + Vector2(0.0, -40.0), 34.0, col, 0.14)
	G.fx.thrust(a + Vector2(0.0, -96.0), b + Vector2(0.0, -84.0), 9.0, col, 0.12)
	G.fx.thrust(a + Vector2(0.0, -6.0), b + Vector2(0.0, -8.0), 7.0, col, 0.12)
	G.fx.cut((a + b) * 0.5 + Vector2(0.0, -44.0), d, ln + 150.0, col, 8.0 if grey else 11.0)
	G.fx.dust(a, 4, 200.0)
	if grey:
		Sfx.play(&"slash_1", 0.6, 1.25)
		return
	Sfx.play(&"dash", 0.8, 1.15)
	Sfx.play(&"slash_3", 0.85, 1.0)
	if _seen():
		G.fx.shake(0.42)
		G.fx.zoom_punch(0.035)
		G.fx.speed_lines(0.2)
		if not landed:
			G.fx.hitstop(0.05)        # a hit freezes the frame already (Feel.player_hurt)


## It stops at the end of the line: heels in.
func _fx_skid() -> void:
	pop_squash(1.16, 0.86)
	for i in 3:
		G.fx.dust(position + _aim * (10.0 + 14.0 * float(i)), 4, 190.0)
	Sfx.play(&"jump_land", 0.4, 1.4)


func _fx_echo_in(k: int) -> void:
	G.fx.line(position + Vector2(0.0, -70.0), _e_at[k] + Vector2(0.0, -70.0), Pal.MID, 5.0, 0.14)
	G.fx.ring(_e_at[k], 60.0, 16.0, 0.16, Pal.MID, 4.0, 0.45)
	Sfx.play(&"blink", 0.45, 1.4)


## An after-image is used up: it comes apart into a few lines.
func _fx_echo_out(k: int) -> void:
	var at := _e_at[k] + (_e_dir[k] * _e_run[k] if _e_kind[k] == CUT else Vector2.ZERO)
	G.fx.shards(at + Vector2(0.0, -70.0), 7, Pal.MID, 300.0, 11.0)


func _fx_rear() -> void:
	pop_squash(0.88, 1.14)
	G.fx.dust(position, 4, 120.0)
	Sfx.play(&"swing_heavy", 0.5, 1.3)


## One beat of the flurry: the sword's sweep through the fan it just hit.
func _fx_beat(k: int, landed: bool) -> void:
	var c := _to + Vector2(0.0, -62.0)
	var ang := _aim.angle()
	var sweep := -1.0 if k == 1 else 1.0
	var reach := _fl_r[clampi(k, 0, 2)]
	G.fx.slash(c, ang, reach * 0.82, FL_HALF * 2.0, {"thick": 17.0 if k < 2 else 23.0, "life": 0.11, "sweep": sweep, "core": true})
	if k == 2:
		G.fx.slash(c, ang, reach * 0.6, FL_HALF * 2.0, {"thick": 15.0, "life": 0.11, "sweep": -1.0})
	G.fx.dust(_to + _aim * 20.0, 3, 160.0)
	Sfx.play(&"swing_1" if k == 0 else (&"swing_2" if k == 1 else &"swing_3"), 0.7, 1.15)
	Sfx.play(&"slash_1" if k < 2 else &"slash_3", 0.6, 1.1 + 0.08 * float(k))
	if _seen():
		G.fx.shake(0.2 if k < 2 else 0.4)
		if k == 2:
			G.fx.zoom_punch(0.03)
			if not landed:
				G.fx.hitstop(0.045)


func _fx_spent() -> void:
	Sfx.play(&"flurry_end", 0.6, 0.9)
	G.fx.dust(position + Vector2(float(facing) * 30.0, 0.0), 3, 90.0)


func _fx_leap() -> void:
	G.fx.dust(_from, 5, 220.0)
	G.fx.ring(_from, 14.0, 90.0, 0.2, Pal.DARK, 4.0, 0.45)
	Sfx.play(&"enemy_leap", 0.8, 1.2)


## Both swords go into the floor.
func _fx_plant() -> void:
	pop_squash(1.1, 0.92)
	G.fx.dust(position + Vector2(float(facing) * 30.0, 0.0), 3, 130.0)
	G.fx.dust(position - Vector2(float(facing) * 26.0, 0.0), 3, 130.0)
	Sfx.play(&"thrust", 0.5, 0.8)


## The knives: one red streak down every lane, a spark where each one hits the wall.
func _fx_throw(at: Vector2, dir: Vector2, n: int, landed: bool) -> void:
	var court := Cfg.ARENA
	var hand := at + Vector2(0.0, -84.0)
	for i in n:
		var di := dir.rotated(_fan_gap * (float(i) - float(n - 1) * 0.5))
		var tip := at + di * maxf(_ray(at, di, court), 1.0)
		G.fx.thrust(hand, tip + Vector2(0.0, -30.0), 7.0, Pal.DANGER, 0.13)
		G.fx.sparks(tip + Vector2(0.0, -30.0), -di, 3, Pal.DARK, 300.0, 0.7, 0.16)
	Sfx.play(&"thrust", 0.8, 1.3)
	Sfx.play(&"slash_2", 0.5, 1.4)
	if _seen():
		G.fx.shake(0.24)
		if not landed:
			G.fx.hitstop(0.03)


## It has its swords again.
func _fx_pull() -> void:
	pop_squash(0.9, 1.12)
	G.fx.dust(position + Vector2(float(facing) * 30.0, 0.0), 3, 150.0)
	G.fx.dust(position - Vector2(float(facing) * 26.0, 0.0), 3, 150.0)
	Sfx.play(&"sheathe", 0.7, 1.4)


func _fx_reel() -> void:
	G.fx.dust(position, 5, 140.0)
	Sfx.play(&"hit_heavy", 0.5, 0.8)


## Half HP: the swords are torn apart, the after-image breaks out. It hurts nobody.
func _fx_phase() -> void:
	pop_squash(0.84, 1.2)
	var c := position + Vector2(0.0, -80.0)
	G.fx.line(c, c + Vector2(_split, 0.0), Pal.MID, 6.0, 0.16)
	G.fx.ring(position + Vector2(_split, 0.0), 70.0, 18.0, 0.18, Pal.MID, 4.0, 0.45)
	var f := float(facing)
	G.fx.slash(c, 0.0 if f > 0.0 else PI, 96.0, 150.0, {"thick": 20.0, "life": 0.13, "sweep": f, "core": true})
	G.fx.slash(c, PI if f > 0.0 else 0.0, 96.0, 150.0, {"thick": 20.0, "life": 0.13, "sweep": f, "core": true})
	G.fx.ring(position, 40.0, 300.0, 0.36, Pal.DARK, 8.0, 0.45)
	G.fx.ring(position, 20.0, 200.0, 0.44, Pal.DARK, 5.0, 0.45)
	for i in 6:
		G.fx.dust(position + Mx.dir(TAU * (float(i) + 0.5) / 6.0) * 60.0, 4, 220.0)
	Sfx.play(&"boss_roar", 0.8, 1.35)
	Sfx.play(&"blink", 0.7, 0.8)
	if _seen():
		G.fx.shake(0.8)
		G.fx.zoom_punch(0.06)
		G.fx.speed_lines(0.5)
		G.fx.impact_frame(2, c)
		G.fx.hitstop(0.09)


## ... and the after-image is back inside it.
func _fx_merge() -> void:
	pop_squash(1.12, 0.9)
	var c := position + Vector2(0.0, -80.0)
	G.fx.line(c + Vector2(_split, 0.0), c, Pal.MID, 6.0, 0.12)
	G.fx.ring(position, 120.0, 26.0, 0.16, Pal.MID, 4.0, 0.45)
	G.fx.dust(position, 4, 150.0)
	Sfx.play(&"blink", 0.5, 1.2)
	Sfx.play(&"sheathe", 0.6, 0.9)


## Down on its knees.
func _fx_knees() -> void:
	pop_squash(1.14, 0.88)
	G.fx.dust(position + Vector2(float(facing) * 18.0, 0.0), 5, 170.0)
	G.fx.dust(position - Vector2(float(facing) * 18.0, 0.0), 4, 150.0)
	Sfx.play(&"jump_land", 0.7, 0.7)
	if _seen():
		G.fx.shake(0.35)


## ... and over onto its mask.
func _fx_flat() -> void:
	pop_squash(1.2, 0.84)
	var mid := position + Vector2(float(facing) * 60.0, 0.0)
	for i in 4:
		G.fx.dust(mid + Vector2((float(i) - 1.5) * 40.0, 0.0), 5, 190.0)
	G.fx.burst(mid, 90.0, Pal.DARK, Pal.LIGHT, 0.12, 0.4)
	Sfx.play(&"boss_slam", 0.7, 1.2)
	if _seen():
		G.fx.shake(0.6)


## The act is over: what the World pops is a body lying on its face.
func _fx_gone() -> void:
	var a := Cfg.ARENA
	position.x = clampf(position.x + float(facing) * 60.0, a.position.x + Cfg.ARENA_PAD, a.end.x - Cfg.ARENA_PAD)
	body_h = 70.0
	G.fx.shards(chest(), 12, Pal.DARK, 560.0, 14.0)
	G.fx.ring(position, 30.0, 260.0, 0.34, Pal.DARK, 7.0, 0.45)
	for i in 5:
		G.fx.dust(position + Vector2((float(i) - 2.0) * 44.0, 0.0), 5, 200.0)
	Sfx.play(&"kill_big", 0.8, 0.9)
	if _seen():
		G.fx.shake(0.5)


## Dev (src/test/boss_yaksha_sheet.gd): put the figure `time` seconds into `s` by hand.
##   o: wind, rec, aim_t (lengths), beat, alt (px off the floor), moving, walked, death (seconds into
##      the fall), p2, stun, dt (> 0: advance the springs and the mane by one tick instead of snapping)
func sheet_pose(s: StringName, time: float, o: Dictionary = {}) -> void:
	state = s
	st = time
	_wind = float(o.get("wind", 0.8))
	_rec = float(o.get("rec", 1.05))
	_aim_t = float(o.get("aim_t", 0.5))
	_beat = int(o.get("beat", 0))
	_alt = float(o.get("alt", 0.0))
	_moving = bool(o.get("moving", false))
	_walked = float(o.get("walked", _walked))
	_death_t = float(o.get("death", -1.0))
	_p2 = bool(o.get("p2", false))
	stun_t = float(o.get("stun", 0.0))
	_entered = true
	_posed = true
	_split = -float(facing) * SPLIT_D * Cfg.ARENA.size.x
	_blend = 0.0
	var dt := float(o.get("dt", 0.0))
	if dt > 0.0:
		_look_tick(dt)
	else:
		_mo.reset()
		_jo.cut()
		_tail_on = false
		_look_tick(0.0)
