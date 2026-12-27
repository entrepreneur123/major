extends Enemy
## 꺽다리 (sniper) — "the red line". All legs and neck, a tiny head, and a straw longer than a man to spit with. Tests: DODGE ON A CUE.
##
## Loop: stands 420-620 px from the hero, above / below them when there is room (portrait view)
##   AIM     a thin strip (20 px) from the sniper to the arena edge TRACKS the hero for 0.9 s,
##   LOCK    then freezes for 0.65 s (the line brightens, three rising beeps),
##   FIRE    an instant piercing shot along the strip (heavy),
##   RELOAD  2.8 s: it only drifts slowly to a new angle. This is the punish window.
## The aim cannot be flinched away (poise); killing or stunning the sniper cancels the shot.
## With the hero inside 160 px it never aims: it backs away at 120 px/s, so reaching it shuts it down.
## Loaded and not its turn, it keeps sliding round the hero for an angle of its own (never on a friend's
## line of fire: Enemy.spread_lane). The line stops where he IS, and there is time to see it stop (about
## 0.3 s) and step off it: walking on across it is always enough. Late in a land he throws it a little ahead
## of a walking hero (LEAD, by World.heat), still short of where walking on takes him. `--tool=dodge_probe` measures it.

const R_MIN := 420.0
const R_MAX := 620.0
const R_MAX_UP := 500.0          # ... but above the hero the view ends ~640 px up: stay low enough to be seen whole
const MAX_DX := 300.0            # how far from the hero's column it may stand (the view is ~400 px to a side)
const AIM_MAX := 660.0           # it never starts to aim from further away than this
const FLEE_R := 160.0
const FLEE_SPEED := 120.0
const TRACK := 0.9
const LOCK := 0.65
const STRIP_W := 20.0
const SHOT_KNOCK := 90.0
const RELOAD := 2.8              # x Tune.tempo
const LEAD := 0.10             # seconds the line is thrown ahead of a walking hero, late in a land ...
const LEAD_FROM := 16.0        # ... from this World.heat on (all of it LEAD_FULL later)
const LEAD_FULL := 8.0
const RELOAD_WALK := 0.55        # speed multiplier while reloading ("repositions slowly")
const RECOIL := 0.3              # rooted after the shot
const BEEPS := 3

var _tele: Telegraph = null
var _aim: Vector2 = Vector2.RIGHT    # where the straw points on the ground plane (unit)
var _aim_from: Vector2 = Vector2.ZERO # where the strip starts (the sniper's feet when it began to aim)
var _aim_len: float = 0.0            # current length of the strip (to the arena edge)
var _locked: bool = false
var _beeps: int = 0
var _ready_at: float = 0.0           # world time the reload ends
var _drift: float = 0.0              # +1 / -1: which way it slides round the hero while reloading
var _cross: float = 0.0              # != 0: walking round the hero to the open side (+1 = below, -1 = above)
var _fleeing: bool = false
var _step: float = 0.0               # walk cycle phase (advances with distance walked)


func setup() -> void:
	radius = 15.0
	body_h = 128.0
	poise = true


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_idle(dt)
		&"aim":
			_think_aim()
		&"recoil":
			if st >= RECOIL:
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	_tele = null
	_locked = false
	_fleeing = false
	if world.player.dead:
		return
	var before := position
	var d := dist_to_player()
	if d < FLEE_R:
		_fleeing = true
		_back_away(dt)
	elif G.t >= _ready_at and d <= AIM_MAX and _in_view() and want_token(true):
		_start_aim()
		return
	else:
		_reposition(dt, RELOAD_WALK if G.t < _ready_at else 1.0)
		spread_lane(dt)
		if position.distance_squared_to(before) > 0.01:
			intent = &"lane"
	_step += position.distance_to(before) * 0.07


## The whole figure is inside the camera view: the player can see who is aiming at them.
func _in_view() -> bool:
	return world.on_screen(position, 24.0) and world.on_screen(position - Vector2(0.0, body_h), 0.0)


func _start_aim() -> void:
	var v := to_player()
	_aim = v.normalized() if v.length() > 1.0 else Vector2(facing, 0.0)
	_aim_from = position
	_aim_len = _edge_len(position, _aim)
	_tele = warn_strip(position, _aim, _aim_len, STRIP_W, TRACK + LOCK, dmg, {
		"track_mode": 2, "track": TRACK, "heavy": true, "knock": SHOT_KNOCK, "then": _fired,
	})
	# whatever shortened the wind-up (신속 affix), the LOCK stays whole
	_tele.track_until = maxf(_tele.dur - LOCK, 0.0)
	_locked = false
	_beeps = 0
	_cross = 0.0
	set_state(&"aim")


func _think_aim() -> void:
	var t := _tele
	if t == null or t.cancelled:
		# the hero died / something cancelled the warning under us
		release_token()
		set_state(&"idle")
		return
	if t.fired:
		return
	var left := t.dur - t.t
	if left > LOCK:
		t.pos = position             # shoved while it tracks: the line still starts at its feet
	_aim = t.dir
	_aim_from = t.pos
	_aim_len = _edge_len(t.pos, t.dir)
	t.length = _aim_len
	if absf(_aim.x) > 0.15:
		facing = 1 if _aim.x > 0.0 else -1
	if left <= LOCK:
		if not _locked:
			_locked = true
			var lead := aim_lead()
			if lead > 0.0:
				var av := world.player.position + world.player.vel * lead - t.pos
				if av.length() > 1.0:
					t.dir = av.normalized()
					_aim = t.dir
					_aim_len = _edge_len(t.pos, t.dir)
					t.length = _aim_len
			_fx_lock()
		# rising tone: three beeps climbing in pitch across the lock
		if _beeps < BEEPS and LOCK - left >= float(_beeps) * LOCK / float(BEEPS):
			Sfx.play(&"level_tick", 0.9, 1.25 + 0.4 * float(_beeps))
			_beeps += 1


## The strip fired (it already hurt the hero if they were still on the line).
func _fired(landed: bool) -> void:
	var from := _aim_from
	var to := _aim_from + _aim * _aim_len
	_tele = null
	_locked = false
	release_token()
	_ready_at = G.t + tempo(RELOAD)
	_drift = 1.0 if G.rng.randf() < 0.5 else -1.0
	knockback(-_aim, 12.0)
	set_state(&"recoil")
	Sfx.play(&"enemy_shot", 1.0, 0.7)
	Sfx.play(&"thrust", 0.7, 1.4)
	_fx_shot(from, to, landed)


## Inside FLEE_R: step back from the hero (sliding along a wall when cornered). Never aims here.
func _back_away(dt: float) -> void:
	var v := position - world.player.position
	var dir := v.normalized() if v.length() > 1.0 else Vector2(-facing, 0.0)
	var stride := FLEE_SPEED * move_speed() / maxf(speed, 1.0) * dt
	var to := position + dir * stride
	var c := Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD)
	if c.distance_to(to) > stride * 0.5:
		var side := dir.orthogonal()
		if side.dot(Cfg.ARENA.get_center() - position) < 0.0:
			side = -side
		c = Mx.clamp_to_rect(position + side * stride, Cfg.ARENA, Cfg.ARENA_PAD)
	position = c
	separate(dt)
	face_player()


## Hold the firing distance. While reloading it also slides sideways round the hero ("a new angle").
func _reposition(dt: float, mult: float) -> void:
	var pp := world.player.position
	var v := position - pp
	var d := v.length()
	if _cross == 0.0 and d < R_MIN - 80.0:
		_cross = _open_side(pp, v)
	if _cross != 0.0:
		# pressed against the top / bottom wall: go round the hero's flank to the roomy side
		var side := signf(v.x) if absf(v.x) > 20.0 else (1.0 if seed_id % 2 == 0 else -1.0)
		var way := Mx.clamp_to_rect(pp + Vector2(side * MAX_DX, _cross * 150.0), Cfg.ARENA, Cfg.ARENA_PAD + 20.0)
		if absf(way.x - pp.x) < 160.0:
			way = Mx.clamp_to_rect(pp + Vector2(-side * MAX_DX, _cross * 150.0), Cfg.ARENA, Cfg.ARENA_PAD + 20.0)
		var left := walk_to(way, dt, mult)
		face_player()
		if left < 16.0 or (signf(v.y) == _cross and absf(v.y) > 110.0):
			_cross = 0.0
		return
	# above the hero the camera shows less: hold a shorter range there
	var inside := keep_range(dt, R_MIN, R_MAX if v.y > 0.0 else R_MAX_UP, mult, MAX_DX)
	if inside and d > 1.0:
		# on a good spot, reloading or waiting for its turn: slide round the hero to a new angle
		var tang := v.orthogonal() / d * _drift
		var nx := v.x + tang.x * 40.0
		if absf(nx) > MAX_DX - 20.0 and absf(nx) > absf(v.x):
			_drift = -_drift             # stay inside the hero's column
			tang = -tang
		position = Mx.clamp_to_rect(position + tang * move_speed() * mult * dt, Cfg.ARENA, Cfg.ARENA_PAD)


func aim_lead() -> float:
	return LEAD * clampf((world.heat - LEAD_FROM) / LEAD_FULL, 0.0, 1.0)


func plan(c: Telegraph) -> bool:
	var v := to_player()
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = v.normalized() if v.length() > 1.0 else Vector2(facing, 0.0)
	c.length = _edge_len(position, c.dir)
	c.width = STRIP_W
	c.dur = maxf((TRACK + LOCK) * windup_mul(), 0.45)
	c.track_mode = 2
	c.track_until = maxf(c.dur - LOCK, 0.0)
	return true


## Is it squeezed between the hero and the top / bottom wall while the other side has room?
## Returns the side to cross to (+1 below the hero, -1 above) or 0.
func _open_side(pp: Vector2, v: Vector2) -> float:
	var top := Cfg.ARENA.position.y + Cfg.ARENA_PAD + 20.0
	var bottom := Cfg.ARENA.end.y - Cfg.ARENA_PAD - 20.0
	if v.y <= 0.0 and pp.y - top < R_MIN - 80.0 and bottom - pp.y > R_MIN:
		return 1.0
	if v.y > 0.0 and bottom - pp.y < R_MIN - 80.0 and pp.y - top > R_MIN:
		return -1.0
	return 0.0


## Distance from `from` along `dir` to the edge of the screen.
static func _edge_len(from: Vector2, dir: Vector2) -> float:
	var a := Cfg.VIEW
	var best := 4000.0
	if dir.x > 0.0001:
		best = minf(best, (a.end.x - from.x) / dir.x)
	elif dir.x < -0.0001:
		best = minf(best, (a.position.x - from.x) / dir.x)
	if dir.y > 0.0001:
		best = minf(best, (a.end.y - from.y) / dir.y)
	elif dir.y < -0.0001:
		best = minf(best, (a.position.y - from.y) / dir.y)
	return maxf(best, 40.0)


# ======== LOOK ========
# A stick man (Man) with legs two and a half times as long as they ought to be, a neck to go with them, and on top of it all a head
# like a pea. He goes like a stork, the straw over his shoulder. To shoot he folds up like a cricket, knees by his ears, the straw in
# his mouth, and his cheeks are the clock of the shot:
#   aim      drops down between his knees, brings the straw round to his mouth; his cheeks fill while the line follows the hero
#   lock     full to bursting: he shakes, the end of the straw is red
#   recoil   it is out: cheeks sucked in, head thrown back, he is shot up off his heels
#   reload   stands there with his head hanging and gasps for a second (the opening), then stalks off to another spot

static var A_HEAD := Brush.art(&"foes", &"sniper_head")
static var A_STRAW := Brush.art(&"foes", &"sniper_straw")

const HIP := 76.0
const FOLDED := 22.0                     # px of his hip over the floor when he is folded up
const STRAW := 94.0                      # from the mouth to its end
const LIPS := Vector2(9.0, 2.6)          # his mouth, from the middle of the head (forward, down)
const RAISE := 0.16                      # seconds the straw takes from the shoulder to the mouth
const GASP := 1.15                       # seconds he stands there after the shot

static var S_WALK: PackedFloat32Array = Rig.pose({
	"torso": 6, "spine": 6, "head": 4, "armF": 46, "elbowF": 66, "armB": -8, "elbowB": 22,
})
static var S_AIM: PackedFloat32Array = Rig.pose({
	"torso": 24, "spine": 24, "head": 0, "armF": 60, "elbowF": 40, "armB": 50, "elbowB": 40,
})
static var S_GASP: PackedFloat32Array = Rig.pose({
	"torso": 34, "spine": 34, "head": 44, "armF": 30, "elbowF": 60, "armB": 12, "elbowB": 12,
})

var _m := Man.new(0.72, 2.5, 15.0, 62.0, 15.0)
var _hip := Man.Lag.new(3.6, 0.42)
var _up := Man.Lag.new(4.4, 0.75)        # 0 = the straw is on his shoulder, 1 = in his mouth
var _blown_at: float = -9.0              # when he last shot
var _mouth := Vector2(10.0, -118.0)      # figure space: where his mouth was drawn


## The straw's way in figure space (+x = the way the figure faces) while he aims.
func _aim_dir() -> Vector2:
	return Vector2(_aim.x * facing, _aim.y)


func _muzzle_world() -> Vector2:
	var m := _mouth + _aim_dir() * STRAW
	return position + Vector2(m.x * facing, m.y) * draw_scale


func draw_body() -> void:
	var live := dying_t < 0.0 and not preview
	var aiming := live and state == &"aim"
	var shot := live and state == &"recoil"
	var ad := _aim_dir()
	var tired := clampf(1.0 - (G.t - _blown_at - GASP) / 0.25, 0.0, 1.0) if live and not aiming and not shot else 0.0
	var m := _m
	m.chin = 25.0
	m.open(self, state)
	var hip := HIP
	var face := 0
	var puff := 1.0
	m.spread = 15.0
	if aiming:
		Rig.copy(m.want, S_AIM)
		hip = FOLDED if st > 0.05 else HIP + 5.0             # (he stretches before he drops)
		m.spread = lerpf(15.0, 40.0, smoothstep(0.05, 0.22, st))
		# he looks down the straw: the head turns with it, half of the way
		m.want[Rig.HEAD] = clampf(rad_to_deg(atan2(ad.y, maxf(absf(ad.x), 0.25))) * 0.5, -40.0, 46.0) - 36.0
		m.want[Rig.TORSO] -= 16.0 * clampf(-ad.y, 0.0, 1.0)
		var left := _tele.dur - _tele.t if _tele != null else 0.0
		face = 2 if left <= LOCK else (1 if _tele != null and _tele.t > _tele.track_until * 0.42 else 0)
		puff = 1.12 + 0.04 * sin(G.t * 64.0) + 0.14 * (1.0 - left / LOCK) if left <= LOCK else 1.0 + 0.06 * float(face) + 0.03 * sin(st * 9.0)
	elif shot:
		var k := st / RECOIL
		Rig.blend(m.want, S_AIM, S_GASP, k * k)
		m.want[Rig.HEAD] -= 46.0 * Kit.spring(st, 3.0, 6.0) * (1.0 if ad.y > -0.4 else -0.6)
		m.want[Rig.TORSO] -= 26.0 * Kit.spring(st, 3.0, 7.0)
		hip = lerpf(48.0, HIP - 7.0, k)
		m.spread = lerpf(40.0, 15.0, k)
		face = 3
	else:
		var g := 0.0 if Kit.mo == null else Kit.mo.gait
		var slow := sin(m.now * 1.9 + Kit.phase) * (1.0 - g)
		Rig.blend(m.want, S_WALK, S_GASP, tired)
		m.want[Rig.TORSO] += slow * 2.0 + tired * 7.0 * sin(m.now * 13.0) + 5.0 * g
		# the head goes forward with the step and waits for the body, as a stork's does
		m.want[Rig.HEAD] += slow * 3.0 + 13.0 * g * (1.0 - 2.0 * Kit.beat())
		m.want[Rig.ARM_B] -= m.sw * 26.0
		hip = HIP - 7.0 * tired
		face = 4 if tired > 0.1 else 0
	m.suffer(self)
	hip = clampf(_hip.to(hip, m.dt), 16.0, 82.0)
	m.frog = hip < HIP - 14.0                # (from here the knees go to both sides; standing they are straight, so nothing jumps)
	m.close(hip, 2.0, 0.0, 1.0)
	_mouth = m.hd + m.fw * LIPS.x - m.up * LIPS.y
	# the straw: from the shoulder round to the mouth, both hands on it
	var k := clampf(_up.to(1.0 if aiming or (shot and st < 0.16) else 0.0, m.dt), -0.05, 1.0)
	if aiming and st > RAISE:
		k = maxf(k, smoothstep(RAISE, RAISE + 0.08, st))
	var sh := m.j.p[Rig.J_SH]
	var rest := Vector2(-0.95, -0.31).rotated(0.05 * m.sw + 0.12 * tired)
	var dir := Vector2.from_angle(lerp_angle(rest.angle(), ad.angle(), k))
	var at := (sh + Vector2(25.0, 6.0)).lerp(_mouth, k)
	m.reach(true, at + dir * lerpf(5.0, 38.0, k))
	if k > 0.4:
		m.reach(false, at + dir * 24.0, -1.0)
	m.draw(self)
	Kit.prop(self, A_STRAW, 0, 0, at, dir)
	m.head(self, A_HEAD, face, 0, Vector2.ONE * puff)
	Kit.eyes_on(self, 2.6, -2.4, 6.4, 2.7, Kit.Eye.WIDE)
	if aiming and _locked and not Kit.solid:
		Ink.disc(self, at + dir * STRAW, 5.0, Pal.DANGER)
	if aiming:
		_draw_sight()


## The sight line down the middle of the warning strip: a hairline while it tracks, a solid bar once
## it has locked. Drawn in plain node space (un-mirrored, on the ground), so it lies exactly on the strip.
func _draw_sight() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var o := _aim_from - position
	var a := o + _aim * 20.0
	var b := o + _aim * _aim_len
	Ink.seg(self, a, b, 5.0 if _locked else 2.0, Pal.DANGER)


## The aim stops moving: flash the body and pinch a ring on the muzzle.
func _fx_lock() -> void:
	flash = 0.1
	G.fx.ring(_muzzle_world(), 30.0, 6.0, 0.2, Pal.DANGER, 4.0, 1.0)


## The shot: a tracer along the whole strip, a splash at the end of the straw, grit where it leaves the arena, recoil.
func _fx_shot(from: Vector2, to: Vector2, landed: bool) -> void:
	_blown_at = G.t
	var m := _muzzle_world()
	G.fx.custom(_beam_look(from, to), 0.22)
	G.fx.star(m, 36.0, 6, Pal.DANGER, 0.1)
	G.fx.sparks(m, _aim, 7, Pal.DARK, 520.0, 0.4, 0.18, 3.0)
	G.fx.sparks(to, -_aim, 6, Pal.MID, 300.0, 1.0, 0.25, 3.0)
	G.fx.dust(position, 3)
	G.fx.shake(0.12 if landed else 0.22)
	pop_squash(0.86, 1.12)


## The tracer: one stroke of the brush over the whole strip. Built in a static function so
## the callable does not depend on this sniper (it may die while the beam is still fading).
static func _beam_look(from: Vector2, to: Vector2) -> Callable:
	var art := Brush.art(&"base", &"thrust")
	return func(ci: CanvasItem, u: float) -> void:
		# one stroke of a full brush over the whole strip; it dries, tears and is gone: four drawings
		var f := 0 if u < 0.24 else (1 if u < 0.5 else (2 if u < 0.76 else 3))
		Brush.line(ci, art, f, 0, from, to, 46.0 if f == 0 else 38.0, Pal.DANGER)
