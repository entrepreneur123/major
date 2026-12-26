extends Enemy
## 들이받이 (charger) — a horned battering ram. Skill tested: leave a lane on time.
## Loop: take a run-up of 250–450 px from the hero, on a spot the player can SEE (any direction;
## the band is cut to the visible part of the portrait view) → paw the ground 0.8 s while a
## 480 × 44 lane toward the hero fills (locked at the start, cannot be flinched: `poise`) → charge
## down the lane at 690 px/s with armor: the BODY is the hit, once, knockback 160; the part of the
## lane still ahead of it stays lit → skid 1.2 s stunned, taking +30 % damage (the punish window)
## → 4 s cooldown. Takes a "charge" attack slot (World.charge_limit: one charge at a time, two late).
## The lane is laid a little AHEAD of a hero who is walking (LEAD x the paw time x Enemy.smart(), never
## more than LEAD_MAX px): it crosses where he is going, so "keep walking" is not the answer.
## Loaded and not its turn, it paces along its run-up band to line up another lane instead of standing.
## Portrait: the lane starts on screen and is cut at the arena wall and at the edge of what the
## player can see (never shorter than "through the hero"), so the whole warning is visible when it
## appears, also when the charge runs along the long vertical axis.

const RUN_MIN := 250.0
const RUN_MAX := 450.0
const IMPATIENT := 2.0         # seconds of being crowded before it rams from any distance
const PAW_TIME := 0.8
const LANE_LEN := 480.0
const LANE_W := 44.0
const LANE_MIN := 150.0        # no charge shorter than this unless the hero is nearer than that
const LANE_PAST := 90.0        # a view-cut lane still runs this far past the hero
const CHARGE_SPEED := 690.0
const KNOCK := 160.0
const SKID_TIME := 1.2
const SKID_VULN := 0.3
const COOLDOWN := 4.0          # x Tune.tempo
const LEAD := 0.7              # share of the paw time the lane is laid ahead of a walking hero (x smart())
const LEAD_MAX := 110.0
const PACE := 0.45             # speed share while it paces for another lane
const NOSE := 30.0             # the hit leads the body centre by this much
const VIEW_MARGIN := 30.0      # it only starts to paw this far inside the visible area

var _dir: Vector2 = Vector2.RIGHT
var _from: Vector2 = Vector2.ZERO
var _len: float = 0.0
var _run: float = 0.0
var _hit_done: bool = false
var _wall: bool = false
var _tele: Telegraph = null
var _cd_until: float = 0.0
var _close_t: float = 0.0
var _moving: bool = false
var _plan_dir: Vector2 = Vector2.RIGHT
var _plan_len: float = 0.0
var _pace_dir: float = 0.0     # +1 / -1: which way it paces round the hero while it waits its turn


func setup() -> void:
	poise = true
	radius = 26.0
	body_h = 54.0
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.6 + float(seed_id % 9) * 0.1
	_look_init()


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			_think_idle(dt)
		&"paw":
			if _tele == null or _tele.cancelled:
				# the warning was taken away (hero died, stage ended): stand down
				_tele = null
				release_token()
				set_state(&"idle")
				return
			_fx_paw(dt)
		&"charge":
			_think_charge(dt)
		&"skid":
			# think() only resumes once the stun of the skid has run out
			set_state(&"idle")


func _think_idle(dt: float) -> void:
	var pl := world.player
	var v := pl.position - position
	var d := v.length()
	var n := v / d if d > 1.0 else Vector2(facing, 0)
	var loaded := G.t >= _cd_until and not pl.dead
	if loaded:
		# a hero who hugs it denies the run-up: after a while it rams from wherever it stands
		_close_t = _close_t + dt if d < RUN_MIN else maxf(0.0, _close_t - dt)
		var near := RUN_MIN if _close_t < IMPATIENT else 0.0
		if d >= near and d <= RUN_MAX and _view(VIEW_MARGIN).has_point(position):
			# the lane crosses where he is going
			var ahead := pl.position + (pl.vel * (PAW_TIME * LEAD * smart())).limit_length(LEAD_MAX)
			var av := ahead - position
			if av.length() > 40.0:
				n = av.normalized()
			var lane := _lane(n, d)
			_plan_dir = n
			_plan_len = lane
			if lane >= minf(LANE_MIN, d) and want_token(false, true):
				_start_paw(n, lane)
				return
			# not its turn: pace along the run-up band for another lane
			_pace(dt, v, d)
	_hold(dt, 1.0 if loaded else 0.6)
	if _moving:
		intent = &"lane"


func _pace(dt: float, v: Vector2, d: float) -> void:
	if d < 1.0:
		return
	if _pace_dir == 0.0:
		_pace_dir = 1.0 if seed_id % 2 == 0 else -1.0
	var tang := Vector2(-v.y, v.x) / d * _pace_dir
	var to := Mx.clamp_to_rect(position + tang * move_speed() * PACE * dt, Cfg.ARENA, Cfg.ARENA_PAD + 20.0)
	if not _view(VIEW_MARGIN).has_point(to) or to.distance_to(position) < move_speed() * PACE * dt * 0.5:
		_pace_dir = -_pace_dir       # the wall, or out of the player's sight: turn round
		return
	position = to
	_moving = true


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = _plan_dir
	c.length = _plan_len
	c.width = LANE_W
	c.dur = PAW_TIME * windup_mul()
	return true


## keep_range() with the run-up band cut to what the player can really see (under the HUD and above
## the thumbs the view is shorter than 450 px, so there the run-up is shorter).
func _hold(dt: float, mult: float) -> void:
	var pp := world.player.position
	var v := position - pp
	var far := RUN_MAX - 40.0
	if v.length() > 1.0:
		far = minf(far, _reach(_view(VIEW_MARGIN + 10.0), pp, v.normalized()))
	far = maxf(far, 150.0)
	var near := maxf(minf(RUN_MIN + 20.0, far - 50.0), 90.0)
	var before := position
	keep_range(dt, near, far, mult)
	_moving = position.distance_squared_to(before) > 0.01


## The part of the screen where this whole body is visible: inside the view, below the HUD, above
## the control zone under the thumbs. World space.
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


## How far a charge from here along `dir` runs: the full lane, cut at the arena wall and at the
## edge of what the player can see — but always through the hero (`d` away) and a bit beyond.
## Also notes whether the lane ends in the wall.
func _lane(dir: Vector2, d: float) -> float:
	var wall := _reach(Cfg.ARENA.grow(-Cfg.ARENA_PAD), position, dir)
	var seen := maxf(_reach(_view(0.0), position, dir), d + LANE_PAST)
	var lane := minf(LANE_LEN, minf(wall, seen))
	_wall = wall <= lane + 0.5
	return lane


func _start_paw(n: Vector2, lane: float) -> void:
	_dir = n
	_face(n)
	_close_t = 0.0
	_tele = warn_strip(position, _dir, lane, LANE_W, PAW_TIME, dmg, {"on_fire": _launch, "heavy": true, "knock": KNOCK})
	set_state(&"paw")
	_fx_paw_start()


## The lane is full: go. From here on the body is the hit, not the strip (on_fire replaces the
## strip's own damage).
func _launch(t: Telegraph) -> void:
	_tele = null
	if dead or state != &"paw":
		return
	_dir = t.dir
	_from = t.pos
	position = t.pos
	_len = maxf(t.length, 1.0)
	_run = 0.0
	_hit_done = false
	armor = true
	push = Vector2.ZERO
	_face(_dir)
	lane_on = true
	lane_from = _from
	lane_dir = _dir
	lane_len = _len
	lane_w = LANE_W
	lane_t0 = G.t
	set_state(&"charge")
	Sfx.play(&"charger_rush", 0.9)
	_fx_launch()


func _think_charge(dt: float) -> void:
	var prev := _run
	_run = minf(_len, _run + CHARGE_SPEED * dt)
	position = _from + _dir * _run
	var pl := world.player
	if not _hit_done and not pl.dead:
		# the same area the strip showed (a telegraph pads its shape by half the hero's radius),
		# swept by the nose as it goes
		var a := _from + _dir * maxf(prev - 10.0, 0.0)
		var b := _from + _dir * minf(_run + NOSE, _len)
		if Mx.seg_dist(pl.position, a, b) <= LANE_W * 0.5 + Cfg.PLAYER_RADIUS * 0.5:
			_hit_done = true                 # one attempt: dashing through it is a clean dodge
			_ram(pl)
	_fx_charge(dt)
	if _run >= _len:
		_end_charge()


func _ram(pl: Player) -> void:
	var lat := _dir.orthogonal()
	if (pl.position - position).dot(lat) < 0.0:
		lat = -lat
	# thrown forward and out of the lane
	var origin := pl.position - (_dir + lat * 0.55).normalized() * 30.0
	if world.hurt_player(dmg, origin, KNOCK, true):
		_fx_ram(pl)


func _end_charge() -> void:
	armor = false
	lane_on = false
	release_token()
	_cd_until = G.t + SKID_TIME + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
	add_vuln(&"skid", SKID_VULN, SKID_TIME)
	stun_t = maxf(stun_t, SKID_TIME)        # set directly: stun() would throw the skid state away
	set_state(&"skid")
	if _wall:
		knockback(-_dir, 30.0)
		Sfx.play(&"boss_slam", 0.6, 1.35)
	else:
		knockback(_dir, 46.0)
		Sfx.play(&"jump_land", 0.7, 0.8)
	_fx_skid(_wall)


func _face(d: Vector2) -> void:
	if absf(d.x) > 0.12:
		facing = 1 if d.x > 0.0 else -1


## A stun that goes through ends whatever it was doing (also a charge in full flight).
func stun(sec: float) -> void:
	var was := state
	super.stun(sec)
	if state != was:
		if was == &"charge" or was == &"paw":
			_cd_until = maxf(_cd_until, G.t + 1.5)
		armor = false
		lane_on = false
		_tele = null


func on_flinch() -> void:
	_tele = null
	armor = false
	lane_on = false
	_moving = false


func lane_speed() -> float:
	return CHARGE_SPEED


# ======== LOOK ========
# Line art from the Kit: a low, wide beast that is all shoulder, with two horns, on short legs. The body tilts to
# point down its lane (also straight up / down the screen), the horns turn red while it means
# business, and it hangs its head with its eye squeezed shut while it skids.

## The outline: a heavy hump behind, the back falling away to a low, square muzzle.
static var WEDGE: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(1.0, -0.46), Vector2(0.98, -0.2), Vector2(0.72, -0.03), Vector2(0.3, 0.0), Vector2(-0.6, 0.0),
	Vector2(-0.96, -0.14), Vector2(-1.0, -0.56), Vector2(-0.82, -0.9), Vector2(-0.5, -1.0), Vector2(-0.1, -0.85),
	Vector2(0.3, -0.66), Vector2(0.72, -0.6),
]), 26)

var _fx_t: float = 0.0
var _tilt: float = 0.0
var _cs: float = 1.0
var _sn: float = 0.0
var _mid: Vector2 = Vector2.ZERO


func _look_init() -> void:
	body_col = Pal.ENEMY


## Body tilt (figure space, already mirrored by `facing`) that points the nose along `d`.
func _lean(d: Vector2) -> float:
	return atan2(d.y, maxf(absf(d.x), 0.02))


## Body point (x forward, y down, relative to the body centre) → figure space, tilted.
func _bp(x: float, y: float) -> Vector2:
	return _mid + Vector2(x * _cs - y * _sn, x * _sn + y * _cs)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var hot := live and (state == &"paw" or state == &"charge")
	var dizzy := live and stun_t > 0.0
	# pose (stateless: everything comes from the state, its age and the clock)
	_tilt = 0.0
	if hot:
		_tilt = _lean(_dir) * (1.0 if state == &"charge" else smoothstep(0.0, 0.18, st))
	elif dizzy:
		_tilt = 0.2 + sin(G.t * 11.0) * 0.07
	var swing := sin(G.t * 9.0 + float(seed_id % 7)) if _moving and live else 0.0
	var rear := 0.0
	var act := Kit.breathe(0.025, 2.8)
	if live and state == &"paw" and _tele != null:
		# coil back on the haunches, hooves scraping, then lean in as the lane fills
		var w := _tele.frac()
		rear = -9.0 * sin(w * PI) + sin(G.t * 46.0) * 1.5
		swing = sin(G.t * 26.0)
		act *= Kit.crouch(sin(w * PI), 0.16)
		_tilt -= 0.16 * sin(w * PI)                       # the nose lifts as it rears
	_cs = cos(_tilt)
	_sn = sin(_tilt)
	_mid = Vector2(rear * _cs, -30.0 + rear * _sn)
	# stub legs (tucked in while it flies down the lane)
	if not (live and state == &"charge"):
		var hind := _bp(-22.0, 12.0)
		var fore := _bp(12.0, 12.0)
		Kit.leg(self, hind, Vector2(hind.x - swing * 5.0, minf(0.0, -maxf(swing, 0.0) * 4.0)), 4.5, -1.5)
		Kit.leg(self, fore, Vector2(fore.x + swing * 5.0, minf(0.0, -maxf(-swing, 0.0) * 4.0)), 4.5, 1.5)
	# the horns are the dangerous bit: red while it means business
	var horn := Pal.DANGER if hot and not Kit.solid else Kit.line
	# both horns grow from behind the top edge (drawn first: the body's line covers their roots).
	# Rooted in the body's own squashed coords so they never come loose in the charge's stretch.
	var sx := 40.0 * Kit.sq.x * act.x
	var sy := 46.0 * Kit.sq.y * act.y
	var along := Vector2(_cs, _sn)
	Ink.crescent(self, _bp(-0.08 * sx, 20.0 - 0.64 * sy) + along * 17.0, 17.0, PI + _tilt, PI * 1.62 + _tilt, 7.0, horn, 0.04, 10)
	Ink.crescent(self, _bp(0.3 * sx, 20.0 - 0.5 * sy) + along * 22.0, 22.0, PI + _tilt, PI * 1.6 + _tilt, 10.0, horn, 0.04, 12)
	# the body: nose down, hump behind
	Kit.blob(self, WEDGE, _bp(0.0, 20.0), 40.0, 46.0, act, 0.0, 0.0, _tilt)
	# the line of the haunch, the mouth, a nostril, and one eye (side view)
	Kit.tick(self, Kit.at(-0.36, -0.74), Kit.at(-0.14, -0.46), Kit.at(-0.36, -0.2))
	Kit.tick(self, Kit.at(0.97, -0.2), Kit.at(0.8, -0.17), Kit.at(0.66, -0.25))
	Kit.dot(self, Kit.at(0.86, -0.4), 1.9)
	Kit.eye_px(self, Kit.at(0.4, -0.42), 3.2, Kit.OUCH if dizzy else Kit.AUTO)


func draw_glow(ci: CanvasItem) -> void:
	if dying_t >= 0.0 or not (state == &"paw" or state == &"charge"):
		return
	var h := _bp(34.0, -22.0) * draw_scale
	var f := _tele.frac() if _tele != null else 1.0
	Ink.glow(ci, Vector2(h.x * facing, h.y), 20.0 + 16.0 * f, Pal.a(Pal.DANGER, 0.25 + 0.45 * f))


## The lane just appeared: it rears up.
func _fx_paw_start() -> void:
	_fx_t = 0.0
	G.fx.dust(position, 3, 90.0)


## Hooves scraping while the lane fills.
func _fx_paw(dt: float) -> void:
	_fx_t -= dt
	if _fx_t <= 0.0:
		_fx_t = 0.19
		G.fx.dust(position - _dir * 28.0, 3, 130.0, -_dir)


## It leaves the mark: a kick of dust, a ring, and the rest of the lane lit until it has passed.
func _fx_launch() -> void:
	_fx_t = 0.0
	pop_squash(1.45, 0.68)
	G.fx.dust(position - _dir * 24.0, 7, 170.0, -_dir)
	G.fx.ring(position, 12.0, 70.0, 0.18, Pal.DARK, 5.0)
	G.fx.shake(0.12)
	G.fx.custom(_fx_lane, _len / CHARGE_SPEED + 0.05, true)


## Speed streaks behind the body.
func _fx_charge(dt: float) -> void:
	squash = Vector2(1.34, 0.76)
	_fx_t -= dt
	if _fx_t <= 0.0:
		_fx_t = 0.04
		var lat := _dir.orthogonal() * (float((G.frame * 7) % 5) - 2.0) * 7.0
		var tail := position + Vector2(0.0, -30.0) - _dir * 36.0 + lat
		G.fx.line(tail - _dir * 80.0, tail, Pal.MID, 5.0, 0.13)
		G.fx.dust(position - _dir * 30.0, 1, 70.0, -_dir)


## Ground decal during the charge: the part of the lane the body has not reached yet stays lit.
func _fx_lane(ci: CanvasItem, _u: float) -> void:
	if dead or state != &"charge":
		return
	var a := _from + _dir * minf(_run + NOSE, _len)
	var b := _from + _dir * _len
	if a.distance_squared_to(b) < 9.0:
		return
	Telegraph.paint_run(ci, a, b, LANE_W)          # v6/ranges: the one red hand (flat, round far end)


## The ram connected.
func _fx_ram(pl: Player) -> void:
	var at := pl.chest()
	G.fx.star(at, 76.0, 8, Pal.DARK, 0.14)
	G.fx.sparks(at, _dir, 9, Pal.DARK, 680.0, 0.7, 0.26, 3.5)
	G.fx.ring(pl.position, 14.0, 96.0, 0.2, Pal.DANGER, 6.0)
	G.fx.zoom_punch(0.04)
	G.fx.shake(0.25)


## End of the lane: it slides to a stop (or cracks its head on the arena wall) and sits there dazed.
func _fx_skid(into_wall: bool) -> void:
	if into_wall:
		var nose := position + _dir * 30.0
		pop_squash(0.66, 1.34)
		G.fx.shake(0.4)
		G.fx.star(nose + Vector2(0.0, -30.0), 70.0, 8, Pal.DARK, 0.14)
		G.fx.crack(nose, 50.0, 5, 3.0)
		G.fx.dust(nose, 8, 170.0, -_dir)
	else:
		pop_squash(1.3, 0.72)
		G.fx.dust(position + _dir * 22.0, 7, 150.0, _dir)
