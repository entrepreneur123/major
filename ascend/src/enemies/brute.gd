extends Enemy
## 큰형님 (brute, stage 17) — the big brother, the wall. Huge, slow, never flinches; one alive at a time, never elite.
##
## Two patterns, alternating:
##   1. 지면 강타  0.9 s warning (circle r 120 at its feet) → slam → a SHOCKWAVE RING leaves the slam
##      point at 420 px/s and runs out to r 520. The ring hurts once, at the moment it crosses the
##      hero, unless the hero is in dash i-frames right then: WALK out of the circle (the dash will
##      not be back in time), then dash THROUGH the ring — toward the brute, not away from it.
##   2. 휩쓸기    0.75 s warning (fan r 170, ±70°) → a sweep that throws the hero 180 px.
## After each one it is stuck for 1.4 s (punish window), then walks for at least 1.6 s before the next
## warning — long enough for a dash spent on one attack to be back for the next (dash cooldown 2.5 s).
## Always armored: no flinch, no knockback, but full damage. Stuns work for half their duration and
## break a wind-up.
## It walks straight at the hero and does not step aside for anyone. It starts a slam with the hero
## inside the circle; a hero who hovers just out of reach for 1.2 s gets the slam anyway (the ring
## reaches), and one who stays away for 4 s gets it from up to 400 px.

const SLAM := 0
const SWEEP := 1

const SLAM_R := 120.0
const SLAM_WINDUP := 0.9
const SLAM_NEAR := 104.0          # starts a slam when the hero is this close: inside the circle
const SLAM_RANGE := 190.0         # ... or has hovered this close for HOVER seconds (the ring does the rest)
const HOVER := 1.2
const SLAM_FAR := 400.0           # ... or is this close FAR_AFTER seconds after the last recovery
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
const STEP_LEN := 54.0            # px per footfall

var _pattern: int = SLAM          # whose turn it is
var _last: int = SLAM             # which attack the current recovery belongs to
var _next_at: float = 0.0
var _wait_t: float = 0.0          # seconds in idle since the last recovery ended
var _hover_t: float = 0.0         # seconds ready to attack with the hero close but out of reach
var _aim: Vector2 = Vector2.RIGHT
var _moving: bool = false
var _walked: float = 0.0          # px walked in total (drives the walk cycle)
var _stride: float = 0.0
var _plan_turn: int = SLAM        # the attack it is asking the director for


func setup() -> void:
	radius = 40.0
	body_h = 196.0                # about 1.9x the hero
	armor = true                  # never flinches, never slides
	poise = true
	_never_elite()
	_look_setup()


## The spec wants no elite brutes. The wave plans never ask for one (it is not in ELITE_KINDS); this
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
			var in_reach := d <= (SLAM_NEAR if turn == SLAM else SWEEP_RANGE)
			if not in_reach:
				# out of arm's reach: the slam's ring is the answer, whoever's turn it is
				_hover_t = _hover_t + dt if d <= SLAM_RANGE else maxf(_hover_t - dt, 0.0)
				if _hover_t >= HOVER or (_wait_t > FAR_AFTER and d <= SLAM_FAR):
					turn = SLAM
					in_reach = true
			_plan_turn = turn
			if _moving:
				intent = &"close"
			if in_reach and want_token():
				_hover_t = 0.0
				if turn == SLAM:
					_start_slam()
				else:
					_start_sweep()
		&"slam_wind", &"sweep_wind":
			# the warning was cancelled from outside (the hero died): do not stay frozen
			if st > SLAM_WINDUP + 0.6 and telegraphs.is_empty():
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
		c.dur = SLAM_WINDUP
	else:
		var v := to_player()
		c.shape = Telegraph.Shape.SECTOR
		c.r = SWEEP_R
		c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
		c.half = deg_to_rad(SWEEP_HALF)
		c.dur = SWEEP_WINDUP
	return true


func bid_bonus() -> float:
	return BID


## Walk straight at the hero. No separate(): the wall does not step aside, the others do.
func _approach(dt: float) -> float:
	var v := to_player()
	var d := v.length()
	if d > STOP_DIST:
		var step_px := minf(d - STOP_DIST, move_speed() * dt)
		position += v / d * step_px
		_moving = step_px > 0.2
		_walked += step_px
		_stride += step_px
		if _stride >= STEP_LEN:
			_stride -= STEP_LEN
			if world.on_screen(position, -60.0):
				Sfx.play(&"jump_land", 0.22, 0.55)
				_fx_step()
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
	var v := to_player()
	_aim = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	face_player()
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
	super.stun(sec * STUN_MUL)
	if sec > 0.0:
		_wait_t = 0.0
		_next_at = maxf(_next_at, G.t + sec * STUN_MUL + 0.5)


func on_death(_h: Hit) -> void:
	Sfx.play(&"kill_big", 0.8, 0.8)
	_fx_death()


func ring_after() -> Vector2:
	return Vector2(RING_SPEED, RING_MAX)


# ======== LOOK ========
# The big brother (tools/fx/foes/f_brute.py): a white shirt over a mountain, a short tie, two tiny legs, a flat-top, black glasses and
# a toothpick; fists like hams. He is bored - until he strikes. Body, head, sleeve, forearm and leg are drawings hung on the pose.
#   idle/walk   bored, the toothpick wanders from side to side, he looks away now and then
#   wind-up     the fists go red (both for the slam, the front one for the sweep); in the last moment he roars
#   recover     he hangs in his follow-through, glasses down on his nose, panting: his weak moment
# Everything below is presentation: silhouette, poses and every effect. The logic above only calls
# _look_setup and _fx_*; the poses are read straight from `state` / `st`, nothing is stored.

# figure metrics (px, figure space: origin at the feet, +x = facing, y down)
const HIP_H := 60.0
const TORSO_L := 90.0
const UPPER := 58.0
const FORE := 62.0
const FIST_R := 24.0

# pose rows: [lean°, hip drop px, front arm°, front elbow°, back arm°, back elbow°]
# arm angles as in the Rig: 0 = hanging down, 90 = forward, 180 = up; the elbow adds to the arm.
static var P_IDLE := PackedFloat32Array([4.0, 0.0, -12.0, 14.0, 14.0, 10.0])
static var P_SLAM_UP := PackedFloat32Array([-8.0, -6.0, 158.0, -6.0, 202.0, 8.0])
static var P_SLAM_DOWN := PackedFloat32Array([20.0, 12.0, 24.0, 4.0, 32.0, 6.0])
static var P_SWEEP_BACK := PackedFloat32Array([-8.0, 2.0, -70.0, -34.0, 30.0, 44.0])
static var P_SWEEP_HIT := PackedFloat32Array([18.0, 6.0, 100.0, -6.0, -34.0, 20.0])
static var P_SWEEP_REC := PackedFloat32Array([24.0, 12.0, 52.0, 6.0, -20.0, 16.0])
static var P_STUN := PackedFloat32Array([18.0, 10.0, 4.0, 10.0, 16.0, 6.0])

var _p := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])   # the pose being drawn (scratch)
var _fist_f: Vector2 = Vector2(70.0, -22.0)                     # last drawn fists (figure space)
var _fist_b: Vector2 = Vector2(0.0, -20.0)


func _look_setup() -> void:
	body_col = Pal.ENEMY


func _mix(a: PackedFloat32Array, b: PackedFloat32Array, t: float) -> void:
	t = clampf(t, 0.0, 1.0)
	for i in 6:
		_p[i] = a[i] + (b[i] - a[i]) * t


## 0..1 through a wind-up (0 outside one): fist heat, glow.
func _charge() -> float:
	match state:
		&"slam_wind":
			return clampf(st / SLAM_WINDUP, 0.0, 1.0)
		&"sweep_wind":
			return clampf(st / SWEEP_WINDUP, 0.0, 1.0)
	return 0.0


## Fill `_p` for this instant. Anticipation → the swing starts in the last 10 % of the warning so
## the fists arrive ON the strike frame → the follow-through is held through the punish window.
func _pose() -> void:
	if stun_t > 0.0:
		_mix(P_STUN, P_STUN, 0.0)
		return
	var back := RECOVER - 0.45              # when it starts getting up again
	match state:
		&"slam_wind":
			var u := st / SLAM_WINDUP
			if u < 0.9:
				_mix(P_IDLE, P_SLAM_UP, Mx.ease(Mx.E.OUT_CUBIC, u / 0.5))
				var shiver := sin(st * 46.0) * 2.2 * clampf((u - 0.4) / 0.3, 0.0, 1.0)
				_p[2] += shiver
				_p[4] -= shiver
			else:
				_mix(P_SLAM_UP, P_SLAM_DOWN, Mx.ease(Mx.E.IN_QUAD, (u - 0.9) / 0.1))
		&"sweep_wind":
			var u2 := st / SWEEP_WINDUP
			if u2 < 0.9:
				_mix(P_IDLE, P_SWEEP_BACK, Mx.ease(Mx.E.OUT_CUBIC, u2 / 0.55))
				_p[2] += sin(st * 46.0) * 2.0 * clampf((u2 - 0.45) / 0.3, 0.0, 1.0)
			else:
				_mix(P_SWEEP_BACK, P_SWEEP_HIT, 0.7 * (u2 - 0.9) / 0.1)
		&"recover":
			if _last == SLAM:
				if st < back:
					_mix(P_SLAM_DOWN, P_SLAM_DOWN, 0.0)
				else:
					_mix(P_SLAM_DOWN, P_IDLE, Mx.ease(Mx.E.IN_OUT_QUAD, (st - back) / 0.45))
			elif st < 0.06:
				_mix(P_SWEEP_BACK, P_SWEEP_HIT, 0.7 + 0.3 * st / 0.06)
			elif st < 0.4:
				_mix(P_SWEEP_HIT, P_SWEEP_REC, Mx.ease(Mx.E.OUT_CUBIC, (st - 0.06) / 0.34))
			elif st < back:
				_mix(P_SWEEP_REC, P_SWEEP_REC, 0.0)
			else:
				_mix(P_SWEEP_REC, P_IDLE, Mx.ease(Mx.E.IN_OUT_QUAD, (st - back) / 0.45))
		_:
			_mix(P_IDLE, P_IDLE, 0.0)
			var tt := G.rt if preview else G.t
			if _moving:
				var s := sin(_walked * 0.058)
				_p[0] += 4.0
				_p[1] += absf(cos(_walked * 0.058)) * 4.0
				_p[2] += s * 16.0
				_p[4] -= s * 16.0
			else:
				_p[1] += (sin(tt * 2.2) + 1.0) * 1.6
				_p[2] += sin(tt * 2.2 + 0.8) * 2.5


static func _arm_dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), cos(a))


static var A_BODY := Brush.art(&"foes", &"brute")
static var A_HEAD := Brush.art(&"foes", &"brute_head")         # 0 bored, 1 roaring, 2 his glasses have slipped
static var A_SLEEVE := Brush.art(&"foes", &"brute_sleeve")
static var A_FIST := Brush.art(&"foes", &"brute_fist")         # the forearm with its ham; the fist is the middle tone
static var A_LEG := Brush.art(&"foes", &"brute_leg")


func draw_body() -> void:
	_pose()
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var lean := deg_to_rad(_p[0])
	var up := Vector2(sin(lean), -cos(lean))        # along the spine
	var fw := Vector2(cos(lean), sin(lean))         # out of the chest
	var hip := Vector2(0.0, -HIP_H + _p[1])
	var sh := hip + up * TORSO_L
	# an arm on each side of the chest; the shoulder comes round with the arm that swings across
	var over := smoothstep(30.0, 80.0, _p[2]) * (1.0 - smoothstep(110.0, 150.0, _p[2]))
	var sh_f := sh + fw * lerpf(-44.0, 22.0, over) - up * 6.0
	var sh_b := sh + fw * lerpf(-30.0, 43.0, smoothstep(-40.0, -10.0, _p[4])) - up * 6.0
	var el_f := sh_f + _arm_dir(_p[2]) * UPPER
	var ha_f := el_f + _arm_dir(_p[2] + _p[3]) * FORE
	var el_b := sh_b + _arm_dir(_p[4]) * UPPER
	var ha_b := el_b + _arm_dir(_p[4] + _p[5]) * FORE
	_fist_f = ha_f
	_fist_b = ha_b
	var ch := _charge() if live else 0.0
	var spent := live and state == &"recover" and st > 0.12 and st < RECOVER - 0.45
	var pant := sin(G.t * 11.0) if spent else 0.0
	# the arm behind him, and two tiny legs that do their best
	_arm(sh_b, el_b, ha_b, 0.9, ch > 0.0 and state == &"slam_wind")
	var sw := sin(_walked * 0.058) if _moving and live else 0.0
	var lift := cos(_walked * 0.058) if _moving and live else 0.0
	_foot(hip + Vector2(-17.0, 21.0), Vector2(-20.0 - sw * 12.0, -maxf(-lift, 0.0) * 8.0))
	_foot(hip + Vector2(17.0, 21.0), Vector2(19.0 + sw * 12.0, -maxf(lift, 0.0) * 8.0))
	Kit.pic(self, A_BODY, 0, 0, hip, Kit.breathe(0.012, 2.2) * Kit.stretch(0.02 * pant), 0.0, lean + Kit.recoil(self, 0.05) + 0.02 * sw)
	_head(ch, spent, pant, live)
	_arm(sh_f, el_f, ha_f, 1.04, ch > 0.0)


## Shoulder - elbow - fist, the sleeve over the forearm.
func _arm(sh: Vector2, el: Vector2, ha: Vector2, k: float, red: bool) -> void:
	Kit.prop(self, A_FIST, 0, 0, el, (ha - el).normalized(), k, false, Pal.DANGER if red else Pal.LIGHT)
	Kit.prop(self, A_SLEEVE, 0, 0, sh, (el - sh).normalized(), k)


func _foot(top: Vector2, foot: Vector2) -> void:
	var d := foot - top
	Kit.prop(self, A_LEG, 0, 0, top, Vector2(d.y, -d.x).normalized() if d.y > 1.0 else Vector2.RIGHT, clampf(d.length() / 40.0, 0.8, 1.15))


func _head(ch: float, spent: bool, pant: float, live: bool) -> void:
	var f := 0
	var tilt := deg_to_rad(_p[0]) * 0.5
	var side := 1.0
	if Kit.hurt or stun_t > 0.0 or spent:
		f = 2
		tilt += 0.12 + 0.05 * pant
	elif ch > 0.62 or (live and state == &"recover" and st <= 0.12):
		f = 1
		tilt += 0.03 * sin(G.t * 60.0)
	else:
		# bored: he chews, and looks who else is there
		tilt += 0.035 * sin(Kit.t * 1.7 + Kit.phase)
		if ch <= 0.0 and not _moving and fposmod(Kit.t * 0.21 + Kit.phase, 1.0) > 0.8:
			side = -1.0
	var at := Kit.on(14.0, -102.0 - 1.5 * pant)
	Kit.prop(self, A_HEAD, f, 0, at, Vector2.from_angle(tilt) * side, 1.0, side < 0.0)


## Heat around the fists while it winds up (additive layer; origin = the ground point, not mirrored).
func draw_glow(ci: CanvasItem) -> void:
	var ch := _charge()
	if ch <= 0.0 or dead:
		return
	var f := float(facing)
	Ink.glow(ci, Vector2(_fist_f.x * f, _fist_f.y - z), 36.0 + 54.0 * ch, Pal.a(Pal.DANGER, 0.55 * ch))
	if state == &"slam_wind":
		Ink.glow(ci, Vector2(_fist_b.x * f, _fist_b.y - z), 36.0 + 54.0 * ch, Pal.a(Pal.DANGER, 0.55 * ch))


func _fx_step() -> void:
	G.fx.dust(position + Vector2(float(facing) * 12.0, 0.0), 3, 70.0)
	G.fx.shake(0.07, 0.25)


func _fx_windup() -> void:
	G.fx.dust(position, 6, 150.0)


## The slam lands: the whole circle flashes, the floor cracks, the screen takes it.
func _fx_slam(landed: bool) -> void:
	pop_squash(1.22, 0.82)
	# the floor of the circle it just hit is slapped to pieces: red over ink, no further than the circle was
	G.fx.burst(position, SLAM_R * 0.66, Pal.DANGER, Pal.LIGHT, 0.24, 1.0)
	G.fx.crack(position, SLAM_R * 0.95, 8, 4.5)
	G.fx.shards(position + Vector2(float(facing) * 60.0, -8.0), 10, Pal.MID, 560.0, 12.0)
	for i in 5:
		# in heaps, and all of it away from the fist
		var d := Mx.dir(float([0.2, 0.75, 2.5, 3.3, 4.9][i]) + 0.01 * float(seed_id % 60))
		G.fx.dust(position + d * (SLAM_R * 0.8), 3, 150.0, d)
	if world.on_screen(position, -160.0):
		G.fx.shake(0.7)
		G.fx.zoom_punch(0.05)
		if not landed:
			G.fx.hitstop(0.06)      # a hit already freezes the frame (Feel.player_hurt)


## The sweep: one fat crescent over the fan it just hit.
func _fx_sweep(_landed: bool) -> void:
	pop_squash(1.15, 0.9)
	G.fx.slash(position, _aim.angle(), SWEEP_R * 0.94, SWEEP_HALF * 2.0, {"thick": 40.0, "col": Pal.DARK, "life": 0.2, "sweep": float(facing), "squash": 1.0})
	G.fx.dust(position + _aim * 100.0, 5, 170.0, _aim)
	if world.on_screen(position, -160.0):
		G.fx.shake(0.34)


func _fx_death() -> void:
	G.fx.crack(position, 100.0, 7, 4.0)
	G.fx.dust(position, 8, 170.0)
	G.fx.shake(0.5)
