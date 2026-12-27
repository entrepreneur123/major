extends Enemy
## 저격수 (sniper) — "the red line". Thin and tall with one very long rifle. Tests: DODGE ON A CUE.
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
var _aim: Vector2 = Vector2.RIGHT    # where the rifle points on the ground plane (unit)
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
# Line art from the Kit: two long thin legs, a narrow outlined coat, a small head under a wide brim
# and ONE very long line for the rifle (carried diagonally, levelled along the aim while it tracks).

const SHOULDER := Vector2(4.0, -100.0)
const RIFLE_LEN := 92.0
const RIFLE_BACK := 18.0
const CARRY := Vector2(-0.42, -0.91)     # rifle on the shoulder while it is not aiming (figure space)
const LOWERED := Vector2(0.86, 0.5)      # ... and while it backs away from the hero
const RAISE := 0.16                      # seconds the rifle takes to swing down onto the aim
## The outline: a long narrow coat — small shoulders, and a hem that kicks out behind.
static var COAT: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(0.62, -0.4), Vector2(0.88, -0.06), Vector2(0.4, 0.0), Vector2(-0.3, -0.05), Vector2(-1.0, 0.0),
	Vector2(-0.86, -0.3), Vector2(-0.62, -0.62), Vector2(-0.46, -0.9), Vector2(0.0, -1.0), Vector2(0.42, -0.9),
	Vector2(0.48, -0.66),
]))
## The hat (px from the head's centre; x = forward, y = DOWN): a low crown on a wide brim, all ink.
static var HAT: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-16.0, -7.4), Vector2(-6.0, -6.0), Vector2(4.0, -5.6), Vector2(18.0, -6.4), Vector2(8.0, -10.0),
	Vector2(6.4, -15.4), Vector2(0.0, -17.0), Vector2(-5.6, -15.6), Vector2(-6.8, -10.4),
]), 2)


## Rifle direction in figure space (+x = the way the figure faces).
func _rifle_dir() -> Vector2:
	if state == &"aim" or state == &"recoil":
		var aim := Vector2(_aim.x * facing, _aim.y)
		if state == &"aim" and st < RAISE:
			return Vector2.from_angle(lerp_angle(CARRY.angle(), aim.angle(), st / RAISE))
		return aim
	return LOWERED if _fleeing else CARRY


func _muzzle_world() -> Vector2:
	var rd := _rifle_dir()
	var m := SHOULDER + rd * RIFLE_LEN
	return position + Vector2(m.x * facing, m.y) * draw_scale


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var aiming := live and state == &"aim"
	var sw := sin(_step) * 9.0
	var rd := _rifle_dir()
	var kick := clampf(1.0 - st / RECOIL, 0.0, 1.0) if live and state == &"recoil" else 0.0
	# the whole figure rocks back with the shot and leans into the aim
	var lean := Kit.recoil(self, 0.2) - 0.1 * kick * signf(rd.x) + (0.05 * signf(rd.x) if aiming else 0.0)
	# long thin legs
	Kit.leg(self, Vector2(0.0, -62.0), Vector2(-6.0 + sw, 0.0), 5.0, 1.5)
	Kit.leg(self, Vector2(2.0, -62.0), Vector2(8.0 - sw, 0.0), 5.0, 1.5)
	# a narrow coat in the grey of the look, from the hem up to the collar, with one lapel line
	Kit.part(self, COAT, Vector2(-2.0, -46.0), 16.0, 66.0, Kit.shade, Kit.breathe(0.012, 2.0), lean)
	Kit.tick(self, Kit.at(0.2, -0.86), Kit.at(-0.14, -0.6), Kit.at(0.2, -0.3))
	# small head under a wide brim, one eye
	var head := Kit.at(0.0, -1.0) + Vector2(4.0, -5.0)
	Kit.oval(self, head, Vector2.RIGHT, 9.2, 8.2)
	Kit.thing(self, HAT, head, Vector2.RIGHT, Vector2.DOWN, Kit.line, Vector2(0.0, -10.0))
	Kit.eye_px(self, head + Vector2(3.6, 1.0), 2.1)
	# the rifle: ONE very long line, with a stock and a scope
	var base := SHOULDER + Vector2(-lean * 60.0, 0.0) - rd * (12.0 * kick)
	var up := Vector2(rd.y, -rd.x)
	if up.y > 0.0:
		up = -up
	Ink.stroke(self, base - rd * 4.0, base + rd * RIFLE_LEN, Kit.lw, Kit.line)
	Ink.taper(self, base - rd * RIFLE_BACK - up * 2.0, base + rd * 6.0, 9.0, 4.6, Kit.line)     # the stock
	Ink.stroke(self, base + rd * 20.0 + up * 4.6, base + rd * 36.0 + up * 4.6, 3.4, Kit.line)   # the scope
	if _locked and live and not Kit.solid:
		Ink.disc(self, base + rd * RIFLE_LEN, 5.0, Pal.DANGER)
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


## The shot: a tracer along the whole strip, muzzle flash, grit where it leaves the arena, recoil.
func _fx_shot(from: Vector2, to: Vector2, landed: bool) -> void:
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
