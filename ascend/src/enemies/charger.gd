extends Enemy
## 뿔났소 (charger) — a bull, and furious ("뿔났다" is both: has horns, is cross). Skill tested: leave a lane on time.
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
# A bull (tools/fx/foes/f_charger.py): hump, forehead, two horns, a ring in his nose. He is cross all day; his body says how cross:
#   idle     glares, swishes his tail, snorts every couple of seconds
#   paw      the head goes down, the horns go red and point down the lane, one hoof scrapes, steam in puffs
#   charge   flat out behind his horns. A lane that runs up or down the page is drawn from the front or from behind, never as a
#            bull standing on his nose
#   skid     sat down on his brakes, tongue out, eye squeezed shut: hit him now
# All of it from `state`, `st` and the clock.

static var A_STAND := Brush.art(&"foes", &"charger")
static var A_LOW := Brush.art(&"foes", &"charger_low")
static var A_DAZED := Brush.art(&"foes", &"charger_dazed")
static var A_FRONT := Brush.art(&"foes", &"charger_front")
static var A_REAR := Brush.art(&"foes", &"charger_rear")
static var A_PUFF := Brush.art(&"foes", &"charger_puff")
const STEEP := 0.66            # a lane whose direction is this much up / down is seen end on
const MID_Y := -30.0           # his body turns about this height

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


## A leg with a hoof on it.
func _leg(hip: Vector2, foot: Vector2, bow: float) -> void:
	Kit.leg(self, hip, foot + Vector2(0.0, -4.0), 0.0, bow)
	Ink.taper(self, foot + Vector2(0.4, -5.5), foot + Vector2(1.4, -2.4), 5.0, 7.6, Kit.line)


## Steam from the nostril at `at`, blown along `dir`: a puff that opens and is gone, `every` seconds apart. `t` = how long it has blown.
func _steam(at: Vector2, dir: Vector2, t: float, every: float) -> void:
	var u := fposmod(t, every) / every
	Kit.prop(self, A_PUFF, int(u * 3.0), 0, at + dir * (5.0 + 17.0 * u) + Vector2(0.0, -4.0 * u), dir, 0.75 + 0.35 * u)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var paw := live and state == &"paw"
	var run := live and state == &"charge"
	var hot := paw or run
	var dizzy := live and stun_t > 0.0
	_tilt = 0.0
	_cs = 1.0
	_sn = 0.0
	_mid = Vector2(0.0, MID_Y)
	var act := Kit.breathe(0.025, 2.8)
	var horns := Pal.DANGER if hot else Kit.shade
	if hot and absf(_dir.y) >= STEEP:
		_end_on(paw, act, horns)
		return
	if dizzy:
		# sat down, swaying; the tail lies on the ground
		var sway := sin(G.t * 11.0) * 0.045
		_tail(Vector2(-33.0, -8.0), Vector2(-44.0, -9.0), Vector2(-50.0, -3.0 + 2.0 * sin(G.t * 11.0)))
		Kit.pic(self, A_DAZED, 0, 0, Vector2.ZERO, act, sway, sway)
		Kit.eyes_on(self, 28.0, -34.0, 0.0, 4.6, Kit.Eye.BALL, Kit.OUCH)
		return
	if not hot:
		_stand(live, act)
		return
	# head down, along the lane
	_tilt = _lean(_dir) * (1.0 if run else smoothstep(0.0, 0.18, st))
	var scrape := 0.0
	var rear := 0.0
	if paw:
		# back on the haunches, one hoof scraping, then he leans in as the lane fills
		var w := _tele.frac() if _tele != null else 1.0
		rear = -9.0 * sin(w * PI) + sin(G.t * 46.0) * 1.2
		scrape = G.t * 15.0
		act *= Kit.crouch(sin(w * PI), 0.14)
		_tilt -= 0.14 * sin(w * PI)
	_cs = cos(_tilt)
	_sn = sin(_tilt)
	_mid = Vector2(rear * _cs, MID_Y + rear * _sn)
	if paw:
		for i in 3:
			var hx: float = [-27.0, -18.0, 7.0][i]
			var hip := _bp(hx, 13.0)
			_leg(hip, Vector2(hx - (3.0 if i < 2 else -2.0), 0.0), -1.5 if i < 2 else 1.5)
		# the near foreleg scrapes back and swings forward again
		var hip4 := _bp(17.0, 14.0)
		_leg(hip4, Vector2(hip4.x + 4.0 + 8.0 * cos(scrape), minf(0.0, 7.0 * sin(scrape))), 3.0)
	else:
		# a gallop: gathered, stretched, gathered, and off the ground in between. (The squash of his run is more than a bull can bear:
		# half of it is taken back, or he turns into a sausage and his legs are gone.) His legs belong to the tilted body
		act *= Vector2(0.86, 1.16)
		var g := sin(G.t * 34.0)
		_mid.y -= 7.0 + 3.0 * g
		for i in 4:
			var hx: float = [-27.0, -19.0, 6.0, 14.0][i]
			var out := (10.0 + 13.0 * g) * (-1.0 if i < 2 else 1.0)
			var foot := _bp(hx * 1.1 + out + 4.0 * float(i % 2), 35.0 - 9.0 * absf(g))
			Kit.leg(self, _bp(hx, 6.0), foot, 0.0, -1.5 if i < 2 else 1.5)
			Ink.disc(self, foot, 3.5, Kit.line)
	var fly := 1.0 if run else 0.0
	_tail(_bp(-36.0, -8.0), _bp(-46.0, -18.0), _bp(-54.0 - 5.0 * fly, -12.0 + 4.0 * sin(G.t * 23.0)))
	Kit.pic(self, A_LOW, 0, 0, _bp(0.0, -MID_Y * act.y * Kit.sq.y if run else -MID_Y), act, 0.0, _tilt, horns)
	Kit.eyes_on(self, 33.5, -31.5, 0.0, 4.6, Kit.Eye.BALL, Kit.ANGRY if Kit.mood == Kit.CALM else Kit.AUTO)
	if paw:
		_steam(Kit.on(45.0, -13.0), Vector2(0.94, 0.34).rotated(_tilt * 0.6), st, 0.34)


## On his feet: he walks, glares and swishes.
func _stand(live: bool, act: Vector2) -> void:
	var walk := 1.0 if _moving and live else 0.0
	var s := sin(G.t * 9.0 + float(seed_id % 7)) * walk
	var c := cos(G.t * 9.0 + float(seed_id % 7)) * walk
	var bob := absf(c) * -1.6
	for i in 4:
		var hx: float = [-26.0, -17.0, 8.0, 17.0][i]
		var k := s if i == 0 or i == 3 else -s
		var up := maxf(0.0, c if i == 0 or i == 3 else -c)
		_leg(Vector2(hx, -17.0 + bob), Vector2(hx + (-1.0 if i < 2 else 1.0) + k * 6.0, -4.0 * up), -1.5 if i < 2 else 1.5)
	# the tail: a lazy swish, then a quick one
	var sw := sin(Kit.t * 2.3 + Kit.phase) + 0.6 * sin(Kit.t * 7.0 + Kit.phase * 2.0)
	_tail(Vector2(-35.0, -38.0 + bob), Vector2(-47.0, -43.0), Vector2(-48.0 - 4.0 * sw, -21.0 - 3.0 * absf(sw)))
	# every couple of seconds he snorts and tosses his head
	var snort := fposmod(Kit.t + Kit.phase * 5.0, 2.6)
	var toss := sin(clampf(snort / 0.3, 0.0, 1.0) * PI) if live else 0.0
	var lean := Kit.recoil(self, 0.25)
	Kit.pic(self, A_STAND, 0, Kit.boil(2), Vector2(0.0, bob), act, lean, -0.06 * toss)
	# he is never NOT cross
	Kit.eyes_on(self, 36.5, -37.0, 0.0, 4.6, Kit.Eye.BALL, Kit.ANGRY if Kit.mood == Kit.CALM else Kit.AUTO)
	if live and snort < 0.42:
		_steam(Kit.on(54.0, -14.0), Vector2(0.94, 0.34), snort, 0.42)


func _tail(root: Vector2, ctrl: Vector2, tip: Vector2) -> void:
	Kit.curve(self, root, ctrl, tip, 3.4)
	var d := (tip - ctrl).normalized()
	Ink.taper(self, tip, tip + d * 5.0, 5.0, 8.4, Kit.line)
	Ink.taper(self, tip + d * 5.0, tip + d * 12.0, 8.4, 1.6, Kit.line)


## The lane runs up or down the page: he is seen from the front or from behind.
func _end_on(paw: bool, act: Vector2, horns: Color) -> void:
	var down := _dir.y > 0.0
	var off := Vector2.ZERO
	var rot := (_dir.x * float(facing)) * (-0.5 if down else 0.5)
	var step := 0.0
	if paw:
		var w := _tele.frac() if _tele != null else 1.0
		act *= Kit.crouch(sin(w * PI), 0.16)
		off = Vector2(sin(G.t * 46.0) * 1.2, (-7.0 if down else 5.0) * sin(w * PI))
	else:
		# (his launch and his run squash him along x: here his way is up and down)
		act = Vector2(Kit.sq.y / Kit.sq.x, Kit.sq.x / Kit.sq.y).lerp(Vector2.ONE, 0.35) * act
		step = sin(G.t * 40.0)
		off = Vector2(2.0 * step, -4.0 * absf(step))
		rot += 0.05 * step
	_mid = Vector2(0.0, MID_Y) + off
	for i in 2:
		var sd := -1.0 if i == 0 else 1.0
		var up := maxf(0.0, sd * step) * 8.0
		var hoof := Vector2(sd * 19.0, -up)
		if paw and i == 1:
			# the scraping hoof
			hoof += Vector2(3.0 * cos(G.t * 15.0), minf(0.0, 7.0 * sin(G.t * 15.0)))
		_leg(Vector2(sd * 17.0, -20.0) + off, hoof, 0.0)
	Kit.pic(self, A_FRONT if down else A_REAR, 0, 0, off, act, 0.0, rot, horns)
	if down:
		Kit.eyes_on(self, 0.0, -32.5, 14.0, 4.6, Kit.Eye.BALL, Kit.ANGRY if Kit.mood == Kit.CALM else Kit.AUTO)
		if paw:
			_steam(Kit.on(-8.0, -9.0), Vector2(-0.8, 0.6), st, 0.34)
			_steam(Kit.on(8.0, -9.0), Vector2(0.8, 0.6), st, 0.34)


func draw_glow(ci: CanvasItem) -> void:
	if dying_t >= 0.0 or not (state == &"paw" or state == &"charge"):
		return
	var h := (_mid + Vector2(0.0, -24.0) if absf(_dir.y) >= STEEP else _bp(38.0, -24.0)) * draw_scale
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
