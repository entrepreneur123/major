extends Enemy
## 돌팔이 (slinger) — a quack with a doctor's mirror and one arm as thick as the rest of him: the first ranged enemy. Skill tested: sidestep a slow shot, then close in.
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
	if loaded and d <= SHOOT_MAX and (crowded or _view(VIEW_MARGIN).has_point(position)) and want_token(true):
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
				go((to - position) / dt, dt)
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
	var from := t.pos + _aim * MUZZLE      # (out of the red lane, also if something has pulled him aside)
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
# A stick man (Man) in a doctor's head mirror, half of him his throwing arm: upper arm and forearm are drawings, twice as thick as
# anything else on him, and he is moved by them. What he does with the arm says where he is in his loop:
#   move     empty: it hangs, nearly to the floor, and pulls him along; loaded: the stone rests at his cheek like a shot-putter's
#            and when he stands he weighs it, a little toss now and then
#   aim      the arm goes round like a windmill, faster and faster, the red stone at its end, while his other hand points down the lane;
#            when the lane locks it STOPS behind his head and the stone is half as big again (the cue to step aside); he leans back
#            under it and his front foot comes up
#   throw    the foot stamps down ahead and the arm comes over the top in two frames, the whole man after it, the hand flung open
#            down the lane; the arm is so heavy that it pulls his back foot off the floor
#   reload   he hangs on his fist like a gorilla and pants (the opening), then hauls himself up, back first and the arm last; half a
#            second before he can throw again he fishes a new stone out from behind his back
# Everything is a function of `state`, `st` and the telegraph's clock: exact under hit-stop.

static var A_HEAD := Brush.art(&"foes", &"slinger_head")
static var A_UPPER := Brush.art(&"foes", &"slinger_upper")
static var A_FORE := Brush.art(&"foes", &"slinger_fore")
static var A_STONE := Brush.art(&"foes", &"slinger_stone")
static var A_SWING := Brush.art(&"base", &"swing")

const HIP := 26.0
const BIG := 0.9                # the arm's drawings are this much of their size
const UPPER := 15.0             # px of the big arm, shoulder to elbow (as drawn) ...
const PALM := 34.0              # ... and elbow to the stone in its fist
const TURNS := 561.0            # degrees the arm goes round before the lock: from the cheek, one and a half times, to behind the head
const FISH := 0.5               # seconds before he may throw again that he goes for a stone
const TOSS := 2.3               # seconds from one toss of the stone to the next
const LUNGE := 12.0             # px his front foot goes ahead in the throw

static var S_EMPTY: PackedFloat32Array = Rig.pose({
	"torso": 15, "spine": 10, "head": -14, "armF": 14, "elbowF": 34, "armB": -14, "elbowB": 34, "strAF": 0.44, "twist": 3,
})
static var S_LOADED: PackedFloat32Array = Rig.pose({
	"torso": 1, "head": -2, "armF": 46, "elbowF": 92, "armB": -12, "elbowB": 30,
}, S_EMPTY)
static var S_AIM: PackedFloat32Array = Rig.pose({
	"torso": -13, "spine": -8, "head": 10, "armF": 205, "elbowF": 46, "armB": 90, "elbowB": 4, "rootX": -4,
}, S_EMPTY)
static var S_THROWN: PackedFloat32Array = Rig.pose({
	"torso": 40, "spine": 16, "head": -26, "armF": 80, "elbowF": 0, "armB": -64, "elbowB": 24, "rootX": 10,
}, S_EMPTY)
static var S_SPENT: PackedFloat32Array = Rig.pose({
	"torso": 50, "spine": 26, "head": -4, "armF": 38, "elbowF": 2, "armB": 34, "elbowB": -30, "rootX": -3,
}, S_EMPTY)

var _m := Man.new(0.62, 1.0, 18.0, 32.0, 7.0)
var _load := Man.Lag.new(3.2, 0.62)


func _look_init() -> void:
	_m.chin = 14.5


## The arm's angle that points down the lane (the Rig's: 0 = hanging, 90 = forward).
func _along() -> float:
	return clampf(rad_to_deg(atan2(maxf(_aim.x * facing, 0.12), _aim.y * 0.7 + 0.2)), 20.0, 150.0)


func draw_body() -> void:
	var live := not preview and dying_t < 0.0
	var aiming := live and state == &"aim" and _tele != null
	var throwing := live and state == &"throw"
	var rooted := live and state == &"reload"
	var fish := G.t - (_ready_at - FISH)                 # how long he has been going for the next stone
	var has := preview or (fish > 0.18 and not rooted)
	var m := _m
	m.open(self, state)
	var hip := HIP
	var eye := Kit.AUTO
	var face := 0
	var stone := 1.0             # its size, 0 = none
	var toss := 0.0              # px it is over his hand
	var trail := 0.0             # radians of the arm's way that are still to be seen
	var up := _load.to(1.0 if has or aiming else 0.0, m.dt)
	var front := Vector2.ZERO    # px his feet are away from where the walk has put them
	var back := Vector2.ZERO
	if aiming:
		var u := clampf(_tele.t / maxf(_tele.track_until, 0.01), 0.0, 1.0)
		Rig.blend(m.want, S_LOADED, S_AIM, Mx.ease(Mx.E.OUT_CUBIC, minf(u * 2.4, 1.0)))
		var w := u * (0.35 + 0.65 * u)
		m.want[Rig.ARM_F] = S_AIM[Rig.ARM_F] + TURNS * (1.0 - w)
		m.want[Rig.ELBOW_F] = lerpf(lerpf(92.0, 16.0, minf(u * 5.0, 1.0)), S_AIM[Rig.ELBOW_F], smoothstep(0.5, 0.9, u))
		m.want[Rig.ARM_B] = lerpf(m.want[Rig.ARM_B], _along(), minf(u * 4.0, 1.0))
		m.want[Rig.ROOT_X] += sin(deg_to_rad(m.want[Rig.ARM_F])) * 3.0 * (1.0 - u)       # (its weight pulls him about)
		trail = 1.7 * smoothstep(0.1, 0.8, u) if u < 1.0 else 0.0
		var hold := _tele.t - _tele.track_until
		if hold > -0.002:
			# the stop: it swings past the mark and settles, then he leans back into the throw
			hold = maxf(hold, 0.0)
			# (it runs into the stop with the speed it has)
			m.want[Rig.ARM_F] -= 40.0 * exp(-13.0 * hold) * sin(hold * 46.0)
			var lean := smoothstep(0.02, 0.2, hold)
			m.want[Rig.TORSO] -= 13.0 * lean
			m.want[Rig.HEAD] += 6.0 * lean
			m.want[Rig.ROOT_X] -= 6.0 * lean
			m.want[Rig.ARM_F] += 9.0 * lean + 2.5 * sin(hold * 75.0) * lean
			front = Vector2(3.0, -9.0) * lean
			if _locked:
				stone = 1.0 + 0.45 * smoothstep(0.0, 0.05, hold)
				face = 1
	elif throwing:
		var k := clampf(st / 0.04, 0.0, 1.0)
		Rig.blend(m.want, S_AIM, S_THROWN, Mx.ease(Mx.E.OUT_QUAD, k))
		m.want[Rig.ARM_F] = lerpf(150.0, _along() - 16.0 * Kit.spring(maxf(st - 0.04, 0.0), 4.0, 9.0), k)
		m.want[Rig.ELBOW_F] = 24.0 * (1.0 - k)
		hip = HIP - 4.0 * k
		front = Vector2(3.0, -9.0).lerp(Vector2(LUNGE, 0.0), k)
		back = Vector2(4.0, -7.0) * sin(PI * clampf((st - 0.04) / 0.24, 0.0, 1.0))
		trail = 1.9 * (1.0 - smoothstep(0.03, 0.1, st))
		stone = 0.0
		face = 1
	elif rooted:
		var down := Mx.ease(Mx.E.IN_OUT_QUAD, clampf(st / 0.2, 0.0, 1.0))
		var rise := Mx.ease(Mx.E.IN_OUT_QUAD, clampf((st - ROOT_TIME + 0.26) / 0.26, 0.0, 1.0))
		Rig.blend(m.want, S_THROWN, S_SPENT, down)
		m.want[Rig.ARM_F] = lerpf(_along(), S_SPENT[Rig.ARM_F], down)
		m.want[Rig.TORSO] += 6.0 * sin(st * 15.0) * down * (1.0 - rise)                  # he pants
		var arm := m.want[Rig.ARM_F]
		Rig.blend(m.want, m.want, S_EMPTY, rise)
		# (the arm is hauled up last: he is nearly upright before it leaves the floor, and it swings on past his knee)
		m.want[Rig.ARM_F] = lerpf(arm, S_EMPTY[Rig.ARM_F], rise * rise) - 16.0 * sin(PI * smoothstep(0.55, 1.0, rise))
		hip = lerpf(HIP - 4.0 - 1.5 * sin(st * 15.0) * down, HIP, rise)
		front = Vector2(LUNGE * (1.0 - rise), -6.0 * sin(PI * rise))
		stone = 0.0
		face = 2
		if st < 0.45:
			eye = Kit.SHUT
	else:
		var g := 0.0 if Kit.mo == null else Kit.mo.gait
		Rig.blend(m.want, S_EMPTY, S_LOADED, up)
		m.want[Rig.TORSO] += 2.0 * sin(m.now * 2.6 + Kit.phase) * (1.0 - g) + 5.0 * g
		m.want[Rig.ARM_F] += m.sw * lerpf(20.0, 6.0, up)
		m.want[Rig.ELBOW_F] += m.sw * 8.0
		m.want[Rig.ARM_B] -= m.sw * 34.0
		m.want[Rig.TWIST] += m.sw * 2.0
		if fish > 0.0 and fish < FISH and live:
			# behind his back, and out with it
			var d := sin(PI * clampf(fish / 0.36, 0.0, 1.0))
			m.want[Rig.ARM_F] -= 66.0 * d
			m.want[Rig.TORSO] += 14.0 * d
		if has:
			var v := fposmod(m.now + Kit.phase, TOSS) if fish > 0.9 or preview else 9.0
			m.want[Rig.ELBOW_F] -= 12.0 * sin(PI * clampf(v / 0.18, 0.0, 1.0)) - 9.0 * sin(PI * clampf((v - 0.58) / 0.2, 0.0, 1.0))
			toss = 15.0 * sin(PI * clampf((v - 0.14) / 0.46, 0.0, 1.0)) * (1.0 - g)
		else:
			stone = 0.0
	m.suffer(self)
	if front != Vector2.ZERO or back != Vector2.ZERO:
		hip = _plant(m, hip, front, back)
	m.close(hip, 2.5, 0.0 if throwing or aiming else 0.09)
	m.draw(self)
	m.head(self, A_HEAD, 2 if Kit.mood == Kit.OUCH else face)
	Kit.eyes_on(self, 4.4, 0.8, 8.4, 3.0, Kit.Eye.SLEEPY, eye)
	_arm(m, stone, toss, aiming, trail)


## Legs to the feet he stands on, each `front` / `back` px away from where the walk has put it, under a hip `hip` px high. Returns the hip
## close() wants: none, the legs are in the pose now.
func _plant(m: Man, hip: float, front: Vector2, back: Vector2) -> float:
	var w := m.want
	var h := hip / m.size
	for i in 2:
		var f := (Kit.foot(1 - i, 2, m.spread, m.stride, m.lift) + (front if i == 0 else back)) / m.size
		Rig.leg_ik(w, i == 0, f.x - w[Rig.ROOT_X] - (w[Rig.HIPS] if i == 0 else -w[Rig.HIPS]), h + f.y, 0.2)
	w[Rig.AIR] = 1.0
	w[Rig.ROOT_Y] = Rig.STAND_H - h
	return 0.0


## The big arm over all of him: the way it has come, the stone, the upper arm, the forearm with the fist round the stone.
func _arm(m: Man, stone: float, toss: float, hot: bool, trail: float) -> void:
	var sh := m.j.p[Rig.J_SH_F]
	var el := m.j.p[Rig.J_EL_F]
	var ua := (el - sh).normalized()
	var fa := (m.j.p[Rig.J_HA_F] - el).normalized()
	el = sh + ua * UPPER
	if trail > 0.05:
		var v := el + fa * PALM - sh
		Brush.arc(self, A_SWING, 0 if trail > 1.0 else 1, seed_id, sh, v.length() - 4.0, v.angle() + trail, v.angle(), 26.0, Kit.shade, 1.0, Brush.FOE)
	Kit.prop(self, A_UPPER, 0, 0, sh, ua, BIG)
	if stone > 0.0:
		Kit.prop(self, A_STONE, 0, seed_id & 1, el + fa * PALM + Vector2(0.0, -toss), fa, stone, false, Pal.DANGER if hot and not Kit.solid else Kit.shade)
	Kit.prop(self, A_FORE, 0 if stone > 0.0 or state != &"throw" else 1, 0, el, fa, BIG, fa.x < 0.0)


## The lane stopped tracking: this is the cue to step aside.
func _fx_lock() -> void:
	pop_squash(0.92, 1.1)
	G.fx.ring(position + Vector2(-30.0 * facing, -body_h - 4.0) * draw_scale, 4.0, 26.0, 0.14, Pal.DANGER, 3.0, 1.0)


## The stone leaves his hand.
func _fx_throw(stone: Projectile, from: Vector2) -> void:
	pop_squash(1.14, 0.9)
	if stone != null:
		stone.col = Pal.DANGER
	var at := from + Vector2(0.0, -STONE_H)
	G.fx.line(at - _aim * 24.0, at + _aim * 30.0, Pal.ENEMY, 5.0, 0.1)
	G.fx.foe_dust(position, 2, 60.0, -_aim)


## The stone hit something or ran out of lane. Static: the slinger may be gone by then.
static func _fx_stone_end(at: Vector2, hit_something: bool) -> void:
	G.fx.ink_burst(at + Vector2(0.0, -STONE_H), 4, Pal.ENEMY, 170.0, 4.0, 0.25)
	if not hit_something:
		G.fx.foe_dust(at, 3, 70.0)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_flee_left", &"_side"]
const KEPT_T: Array[StringName] = [&"_ready_at"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	if state == &"throw" or state == &"reload":
		d["_ready_at"] = 0.0             # its stone was in the air, and is gone with the fight he left: it throws again
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
