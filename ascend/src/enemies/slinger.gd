extends Enemy
## 투석꾼 (slinger) — the first ranged enemy. Skill tested: sidestep a slow shot, then close in.
## Loop: hold 320–420 px from the hero where the player can SEE it (keep_range, cut to the visible
## part of the portrait view) → back off while the hero is closer than 180 px (1.5 s of running at
## most, then it stands its ground) → aim 0.7 s: a lane that TRACKS the hero for 0.5 s and LOCKS for
## the last 0.2 s → a stone (r 9, 400 px/s, range 700) flies down exactly that lane → reload: 0.3 s
## follow-through + 0.9 s rooted to the spot, and no new stone for 2.6 s (the punish window).
## Specialist (`poise`): the aim cannot be flinched away; a kill or a stun cancels the shot.
## Takes a "ranged" attack slot (World.ranged_limit: one aim line at a time in its first rounds, more later).
## Loaded and not its turn, it does not just stand: it steps off a friend's line of fire (Enemy.spread_lane),
## so two lanes never lie on top of each other. From round 4 the lane LEADS a walking hero a little when
## it locks (aim_lead: never more than LEAD_T_MAX s of his walk) — keep walking and you walk into it.

const HOLD_MIN := 320.0
const HOLD_MAX := 420.0
const SHOOT_MAX := 460.0        # may still throw from a little outside the band (while repositioning)
const VIEW_MARGIN := 36.0       # it only starts to aim this far inside the visible area
const SPREAD := 70.0            # slingers stand further apart than the default 40 px
const FLEE_DIST := 180.0
const FLEE_MAX := 1.5           # seconds of backing off before it has to stand and fight
const FLEE_SPEED := 1.25
const AIM_TIME := 0.7
const AIM_TRACK := 0.5          # the lane follows the hero this long, then locks
const THROW_TIME := 0.3
const ROOT_TIME := 0.9          # rooted while it loads the next stone
const COOLDOWN := 2.6           # x Tune.tempo
const LEAD := 0.6               # share of (lock + flight time) the lane is thrown ahead of a walking hero (x smart())
const LEAD_T_MAX := 0.4
const SIDESTEP := 0.45          # share of its walk speed while it sidesteps for an angle
const STONE_SPEED := 400.0
const STONE_R := 9.0
const STONE_RANGE := 700.0
const STONE_H := 40.0
const STONE_KNOCK := 30.0
const MUZZLE := 18.0
## Drawn lane = what the stone really sweeps: a telegraph tests the hero's ground point with half
## the hero's radius as padding, the stone hits at (its radius + the hero's radius).
const LANE_W := 2.0 * (STONE_R + Cfg.PLAYER_RADIUS * 0.5)

var _aim: Vector2 = Vector2.RIGHT
var _tele: Telegraph = null
var _locked: bool = false
var _ready_at: float = 0.0
var _flee_left: float = FLEE_MAX
var _moving: bool = false
var _side: float = 0.0


func setup() -> void:
	poise = true
	radius = 16.0
	body_h = 72.0
	_ready_at = G.t + spawn_delay + SPAWN_TIME + 0.6 + float(seed_id % 11) * 0.1
	_look_init()


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			_think_idle(dt)
		&"aim":
			if _tele == null or _tele.cancelled:
				# the warning was taken away (hero died, stage ended): stand down
				_tele = null
				release_token()
				set_state(&"idle")
				return
			_aim = _tele.dir
			_tele.length = _lane(_aim)
			_face(_aim)
			if not _locked and _tele.t >= _tele.track_until:
				_locked = true
				var lead := aim_lead()
				if lead > 0.0:
					var av := world.player.position + world.player.vel * lead - _tele.pos
					if av.length() > 1.0:
						_tele.dir = av.normalized()
						_aim = _tele.dir
						_tele.length = _lane(_aim)
				Sfx.play(&"telegraph_tick", 0.6, 1.5)
				_fx_lock()
		&"throw":
			if st >= THROW_TIME:
				release_token()
				set_state(&"reload")
		&"reload":
			if st >= ROOT_TIME:
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	var pl := world.player
	var d := dist_to_player()
	var crowded := d < FLEE_DIST
	# 1) the hero is on top of it: back off — for a limited time, then it has to stand and fight
	if crowded and _flee_left > 0.0:
		_flee_left -= dt
		_hold(dt, FLEE_SPEED)
		return
	if d >= FLEE_DIST + 40.0:
		_flee_left = minf(FLEE_MAX, _flee_left + dt * 0.5)
	# 2) a stone is loaded, the player can see the thrower, and it is this one's turn
	var loaded := G.t >= _ready_at and not pl.dead
	if loaded and d <= SHOOT_MAX and _view(VIEW_MARGIN).has_point(position) and want_token(true):
		_start_aim()
		return
	# 3) keep the range (cornered: no more running) and a line of fire of its own
	if crowded:
		face_player()
	else:
		_hold(dt, 1.0)
		if spread_lane(dt):
			_moving = true
		elif loaded and not _moving and d > 1.0:
			# loaded, in range, not its turn: it sidesteps along its band for another angle
			if _side == 0.0:
				_side = 1.0 if seed_id % 2 == 0 else -1.0
			var sv := to_player()
			var to := Mx.clamp_to_rect(position + Vector2(-sv.y, sv.x) / d * (_side * move_speed() * SIDESTEP * dt), Cfg.ARENA, Cfg.ARENA_PAD + 20.0)
			if not _view(VIEW_MARGIN).has_point(to) or to.distance_to(position) < move_speed() * SIDESTEP * dt * 0.5:
				_side = -_side           # the wall, or out of the player's sight: the other way
			else:
				position = to
				_moving = true
		if _moving:
			intent = &"lane"


## keep_range() with the band cut to what the player can really see: under the HUD and above the
## thumbs the view is shorter than the 320–420 px band, so there the slinger comes closer.
func _hold(dt: float, mult: float) -> void:
	var pp := world.player.position
	var v := position - pp
	var far := HOLD_MAX
	if v.length() > 1.0:
		far = minf(far, _reach(_view(VIEW_MARGIN + 8.0), pp, v.normalized()))
	far = maxf(far, 130.0)
	var near := maxf(minf(HOLD_MIN, far - 50.0), 80.0)
	var before := position
	keep_range(dt, near, far, mult)
	separate(dt, SPREAD)
	_moving = position.distance_squared_to(before) > 0.01


## The part of the screen where this whole figure is visible: inside the view, below the HUD,
## above the control zone under the thumbs. World space.
func _view(margin: float) -> Rect2:
	# The field is the screen; the part of it that neither the HUD strip nor the buttons cover is Cfg.FIELD.
	var a := Cfg.FIELD
	var top := a.position.y + body_h * draw_scale + margin
	var bottom := a.end.y - margin
	var half_w := maxf(a.size.x * 0.5 - radius * draw_scale - margin, 1.0)
	return Rect2(a.get_center().x - half_w, top, half_w * 2.0, maxf(bottom - top, 1.0))


## Distance from `from` along the unit vector `dir` to the border of `box` (0 if already outside).
static func _reach(box: Rect2, from: Vector2, dir: Vector2) -> float:
	var t := INF
	if dir.x > 0.0001:
		t = minf(t, (box.end.x - from.x) / dir.x)
	elif dir.x < -0.0001:
		t = minf(t, (box.position.x - from.x) / dir.x)
	if dir.y > 0.0001:
		t = minf(t, (box.end.y - from.y) / dir.y)
	elif dir.y < -0.0001:
		t = minf(t, (box.position.y - from.y) / dir.y)
	return maxf(t, 0.0)


## Length of the stone's lane from here along `dir`: muzzle + range, cut at the edge of the screen.
func _lane(dir: Vector2) -> float:
	return clampf(_reach(Cfg.VIEW, position, dir), 60.0, MUZZLE + STONE_RANGE)


func _start_aim() -> void:
	var v := to_player()
	_aim = v.normalized() if v.length() > 1.0 else Vector2(facing, 0)
	_face(_aim)
	_locked = false
	_tele = warn_strip(position, _aim, _lane(_aim), LANE_W, AIM_TIME, dmg, {
		"track": AIM_TRACK * windup_mul(), "track_mode": 2, "on_fire": _release, "knock": STONE_KNOCK,
	})
	set_state(&"aim")


## The lane is full: the stone leaves along it. (on_fire replaces the strip's own damage — the
## stone is the hit.)
func _release(t: Telegraph) -> void:
	_tele = null
	if dead or state != &"aim":
		return
	_aim = t.dir
	_face(_aim)
	var from := position + _aim * MUZZLE
	var stone := shoot(from, _aim, STONE_SPEED, STONE_R, dmg, maxf(t.length - MUZZLE, 30.0), {
		"style": &"stone", "knock": STONE_KNOCK, "height": STONE_H, "on_end": _fx_stone_end,
	})
	_ready_at = G.t + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
	release_token()                 # the stone is in the air: the next one may aim
	set_state(&"throw")
	Sfx.play(&"enemy_shot", 0.8)
	_fx_throw(stone, from)


func _face(d: Vector2) -> void:
	if absf(d.x) > 0.12:
		facing = 1 if d.x > 0.0 else -1


func on_flinch() -> void:
	_tele = null
	_locked = false
	_moving = false


func lane_speed() -> float:
	return STONE_SPEED


func aim_lead() -> float:
	var k := LEAD * smart()
	if k <= 0.0:
		return 0.0
	return minf(k * ((AIM_TIME - AIM_TRACK) * windup_mul() + dist_to_player() / STONE_SPEED), LEAD_T_MAX)


func plan(c: Telegraph) -> bool:
	var v := to_player()
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = v.normalized() if v.length() > 1.0 else Vector2(facing, 0)
	c.length = _lane(c.dir)
	c.width = LANE_W
	c.dur = AIM_TIME * windup_mul()
	c.track_mode = 2
	c.track_until = AIM_TRACK * windup_mul()
	return true


# ======== LOOK ========
# A tall thin kite on two stick legs with a sling: "thin, upright, something whirling over its
# head". Line art from the Kit; the only red on it is the stone once it whirls.
#   move     legs scissor, the body tips into the walk, the loaded sling sways under the hand
#   aim      rocks back onto its heels and grows taller while the stone whirls faster and faster
#            on its cord; when the lane locks the stone doubles in size (the cue to step aside)
#   throw    snaps forward over the front leg in two frames, arm flung down the lane, cord trailing
#   reload   hunched over the empty sling with its eyes shut, then it straightens as a stone drops in
# Everything is a function of `state`, `st` and the telegraph's clock: exact under hit-stop.

const SLING := 22.0
const WHIRL_R := 24.0
const HEM := 12.0               # the kite's lower point stands this high on the legs
const BODY_HW := 21.0
const BODY_TALL := 60.0         # hem to the top of the hood (hem + this = body_h)
## The outline: a short cloak with the hood up — the hood's tip flops over backward, the cloak is
## fullest low down and hangs to a round hem.
static var CLOAK: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(0.96, -0.3), Vector2(0.68, -0.05), Vector2(0.0, 0.0), Vector2(-0.62, -0.05), Vector2(-0.98, -0.27),
	Vector2(-0.84, -0.56), Vector2(-0.6, -0.78), Vector2(-0.42, -1.0), Vector2(-0.02, -0.86), Vector2(0.5, -0.74),
	Vector2(0.84, -0.54),
]))


func _look_init() -> void:
	body_col = Pal.ENEMY


## Figure-space hub of the whirl (above the raised hand) and the stone on it while aiming.
func _whirl_hub() -> Vector2:
	return Vector2(4.0, -body_h - 12.0)


func _whirl_angle() -> float:
	if _tele == null:
		return 0.0
	# accelerates over the wind-up: 9 rad/s → 30 rad/s (integrated, so it needs no state)
	var u := _tele.t
	return 9.0 * u + 21.0 * u * u / (2.0 * maxf(_tele.dur, 0.01))


func _stone_at() -> Vector2:
	var a := _whirl_angle()
	return _whirl_hub() + Vector2(cos(a) * WHIRL_R, sin(a) * WHIRL_R * 0.34)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var aiming := live and state == &"aim" and _tele != null
	var throwing := live and state == &"throw"
	var rooted := live and state == &"reload"
	var swing := sin(G.t * 11.0 + float(seed_id % 7)) if _moving and live else 0.0
	var act := Kit.breathe(0.025, 2.6)
	var lean := Kit.recoil(self, 0.3)
	var sink := 0.0
	var eye := Kit.AUTO
	if aiming:
		var w := _tele.frac()
		lean = -0.08 - 0.07 * w
		act *= Kit.stretch(0.07 * w)
	elif throwing:
		var k := Mx.ease(Mx.E.OUT_CUBIC, clampf(st / 0.04, 0.0, 1.0))
		lean = lerpf(-0.15, 0.34, k) - 0.08 * smoothstep(0.1, THROW_TIME, st)
		act *= Kit.stretch(-0.1 * k)
		sink = 3.0 * k
	elif rooted:
		var k2 := 1.0 - smoothstep(ROOT_TIME - 0.28, ROOT_TIME, st)
		lean = 0.26 * k2
		sink = 3.0 + 6.0 * k2
		act *= Kit.stretch(-0.1 * k2)
		if st < 0.4:
			eye = Kit.SHUT
	elif _moving and live:
		lean += 0.07
	# legs (the cloak hides where they join)
	Kit.leg(self, Vector2(-6.0, -HEM - 8.0 + sink), Vector2(-8.0 + swing * 6.0, 0.0), 4.0, 1.0)
	Kit.leg(self, Vector2(6.0, -HEM - 8.0 + sink), Vector2(8.0 - swing * 6.0, 0.0), 4.0, 1.0)
	# the cloak: hood up, its tip flopped back; fullest low down
	Kit.blob(self, CLOAK, Vector2(0.0, -HEM + sink), BODY_HW, BODY_TALL, act, lean)
	# the face is a grey hollow in the hood, and one fold hangs from the shoulder
	Ink.oval(self, Kit.at(0.12, -0.56), Vector2.RIGHT, 10.5 * Kit.sq.x, 7.6 * Kit.sq.y, Kit.shade)
	Kit.tick(self, Kit.at(-0.56, -0.4), Kit.at(-0.3, -0.24), Kit.at(-0.34, -0.08))
	Kit.eyes(self, 0.12, -0.57, 0.36, 2.5, eye)
	# arm + sling; the stone is the dangerous bit once it whirls
	var shoulder := Kit.at(0.66, -0.34)
	var hot := Kit.line if Kit.solid else Pal.DANGER
	if aiming:
		var hub := _whirl_hub()
		var stone := _stone_at()
		var a := _whirl_angle()
		Kit.stroke(self, shoulder, hub + Vector2(0.0, 10.0))
		Ink.crescent(self, hub, WHIRL_R + 4.0, a - 1.2 - 1.3 * _tele.frac(), a, 6.0, hot, 0.92, 10, 0.34)
		Ink.stroke(self, hub + Vector2(0.0, 10.0), stone, 2.5, Kit.line)
		Ink.disc(self, stone, 9.5 if _locked else 6.0, hot)
	elif throwing:
		# arm flung along the throw, the empty cord trailing after it
		var fwd := Vector2(_aim.x * facing, _aim.y * 0.6 + 0.25).normalized()
		var hand := shoulder + fwd * 24.0
		Kit.stroke(self, shoulder, hand)
		Ink.stroke(self, hand, hand + fwd.rotated(-0.5 * Kit.spring(st, 5.0, 9.0)) * SLING, 2.5, Kit.line)
	else:
		var hand2 := shoulder + Vector2(11.0, 13.0 + sink * 0.5)
		var sway := sin(G.t * 3.1 + float(seed_id % 7)) * 3.0 - swing * 3.0
		var tip := hand2 + Vector2(sway, SLING * (0.5 if rooted else 0.9))
		Kit.stroke(self, shoulder, hand2)
		Ink.stroke(self, hand2, tip, 2.5, Kit.line)
		if preview or (G.t >= _ready_at - 0.5 and not rooted):
			# a stone sits in the pouch again
			Ink.disc(self, tip, 4.6, Kit.line)


## The lane stopped tracking: this is the cue to step aside.
func _fx_lock() -> void:
	pop_squash(0.92, 1.1)
	G.fx.ring(position + Vector2(0.0, -body_h * draw_scale), 4.0, 26.0, 0.14, Pal.DANGER, 3.0, 1.0)


## The stone leaves the sling.
func _fx_throw(stone: Projectile, from: Vector2) -> void:
	pop_squash(1.14, 0.9)
	if stone != null:
		stone.col = Pal.DANGER
	var at := from + Vector2(0.0, -STONE_H)
	G.fx.line(at - _aim * 24.0, at + _aim * 30.0, Pal.DARK, 5.0, 0.1)
	G.fx.dust(position, 2, 60.0, -_aim)


## The stone hit something or ran out of lane. Static: the slinger may be gone by then.
static func _fx_stone_end(at: Vector2, hit_something: bool) -> void:
	G.fx.ink_burst(at + Vector2(0.0, -STONE_H), 4, Pal.DARK, 170.0, 4.0, 0.25)
	if not hit_something:
		G.fx.dust(at, 3, 70.0)
