extends Enemy
## 뿔났소 (charger) — a bull, and furious ("뿔났다" is both: has horns, is cross). Skill tested: leave a lane on time.
## Loop: take a run-up of 250–450 px from the hero, on a spot the player can SEE (any direction;
## the band is cut to the visible part of the portrait view) → paw the ground 0.8 s while a
## 480 × 44 lane toward the hero fills (locked at the start, cannot be flinched: `poise`) → charge
## down the lane at 690 px/s with armor: the BODY is the hit, once, knockback 160; the part of the
## lane still ahead of it stays lit → skid 1.2 s stunned, taking +30 % damage (the punish window)
## → 4 s cooldown. Takes a "charge" attack slot (World.charge_limit: one charge at a time, two late).
## From heat 4 on the lane more and more often lies across the way of a hero who is running, so that both
## are there at the same time (Enemy.mark): "keep running" is not the answer.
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
		# (then also from below him, where there is no more room in the picture)
		if d >= near and d <= RUN_MAX and (near == 0.0 or _view(VIEW_MARGIN).has_point(position)):
			# the lane crosses where he is going
			var av := mark(wind_of(PAW_TIME) - NOSE / CHARGE_SPEED, CHARGE_SPEED) - position
			var far := av.length()
			if far > 40.0:
				n = av / far
			var lane := _lane(n, far)
			_plan_dir = n
			_plan_len = lane
			if lane >= minf(LANE_MIN, far) and want_token(false, true):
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
# A bull (tools/fx/foes/f_charger.py): hump, forehead, two horns, a ring in his nose. He is cross all day; his body says how cross. His
# head is a drawing of its own on his neck, his tail hangs from him: each of them is a weight on a spring, so whatever the body does, the
# head comes a moment later and the tail last.
#   walk     four hooves that stand on the floor while he goes over them, two at a time; his shoulders roll, his head nods to it
#   stand    glares; the head follows his eye. Now and then he swats a fly, draws breath and snorts, or tries the floor with a hoof
#   paw      his head flies up (what?!), then he goes back on his haunches, the horns go red and down into the lane; three times a hoof
#            is thrown forward and torn back, steam to each; then he draws himself together, lowest of all, and is still
#   charge   a gallop: stretched out, gathered up, one bound for every GALLOP px of floor. A lane that runs up or down the page is drawn
#            from the front or from behind, never as a bull standing on his nose
#   skid     all four hooves against it, head thrown up - and down on his behind, tongue out, eye squeezed shut: hit him now
#   up again he shakes his head clear
# All of it from `state`, `st` and the world's clock.

static var A_STAND := Brush.art(&"foes", &"charger")
static var A_RUN := Brush.art(&"foes", &"charger_run")      # 0 gathered, 1 stretched
static var A_HEAD := Brush.art(&"foes", &"charger_head")
static var A_DAZED := Brush.art(&"foes", &"charger_dazed")
static var A_FRONT := Brush.art(&"foes", &"charger_front")
static var A_REAR := Brush.art(&"foes", &"charger_rear")
static var A_PUFF := Brush.art(&"foes", &"charger_puff")
const STEEP := 0.66            # a lane whose direction is this much up / down is seen end on
const THIN := 0.5              # as narrow as he gets when he turns round
const NECK := Vector2(23.0, -46.0)      # where the head hangs on the body
static var HOOF_X := PackedFloat32Array([-26.0, -16.0, 7.0, 17.0])      # hind, hind, fore, fore
const GALLOP := 165.0          # px of floor to one bound
const SCRAPES := 3.0           # how often he paws ...
const SCRAPE_0 := 0.17         # ... from this share of the wind-up ...
const SCRAPE_1 := 0.8          # ... to this one; then he gathers himself
const BRAKE := 0.17            # seconds of the skid on his hooves, before he sits down

var _seen: float = -1.0        # when he was last drawn
var _hd: float = 0.0           # his head: how far it is turned down on the neck (- = thrown up) ...
var _hd_v: float = 0.0
var _fw: float = 1.0           # how wide he is drawn just now, and which way round (face_w(), but never thinner than THIN)
var _hf: float = 1.0           # ... and which way it looks: it is round before the body is
var _ta: float = 0.3           # his tail: how far it stands off behind, radians from hanging straight down
var _ta_v: float = 0.0
var _hurt: bool = false
var _down_at: float = -9.0     # when he sat down
var _up_at: float = -9.0       # when he got up again
var _pawed: int = 0            # hooves thrown so far in this wind-up (their dust)
var _fx_t: float = 0.0
# the body's place, turn, size and lean, for what hangs on it (_b)
var _at: Vector2 = Vector2.ZERO
var _rot: float = 0.0
var _sz: Vector2 = Vector2.ONE
var _ln: float = 0.0
var _glow: Vector2 = Vector2(38.0, -54.0)      # where his horns are


func _look_init() -> void:
	body_col = Pal.ENEMY


## A point of the body, in the px it was drawn with, before it is drawn: hips and the root of the tail.
func _b(x: float, y: float) -> Vector2:
	return _at + Vector2(x * _sz.x - _ln * _sz.y * y, y * _sz.y).rotated(_rot)


## A leg with a hoof on it.
func _leg(hip: Vector2, foot: Vector2, bow: float) -> void:
	Kit.leg(self, hip, foot + Vector2(0.0, -4.0), 0.0, bow)
	Ink.taper(self, foot + Vector2(0.4, -5.5), foot + Vector2(1.4, -2.4), 5.0, 7.6, Kit.line)


## Steam from the nostril at `at`, blown along `dir`: a puff that opens and is gone. `u` = how far it is, 0 … 1.
func _steam(at: Vector2, dir: Vector2, u: float) -> void:
	var o := 1.0 - (1.0 - u) * (1.0 - u)
	Kit.free = true
	Kit.prop(self, A_PUFF, int(u * 3.0), 0, at + dir * (5.0 + 19.0 * o) + Vector2(0.0, -5.0 * u * u), dir, 0.7 + 0.4 * o)
	Kit.free = false


## Head and tail go after what they are asked for: `head` = the turn of the neck, `tail` = how far the tail stands off.
func _follow(dt: float, head: float, tail: float, stiff: float = 190.0) -> void:
	if dt <= 0.0:
		return
	_hd_v += ((head - _hd) * stiff - _hd_v * 15.0) * dt
	_hd = clampf(_hd + _hd_v * dt, -0.8, 0.8)
	_ta_v += ((tail - _ta) * 95.0 - _ta_v * 8.5) * dt
	_ta = clampf(_ta + _ta_v * dt, -0.5, 2.6)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	_fw = face_w()
	if live and absf(_fw) < THIN:
		# turning round: seen from the front a bull is half as long, but he is no sheet of paper
		_fw = THIN if _fw > 0.0 else -THIN
		draw_set_transform(draw_at, 0.0, Vector2(_fw * draw_scale, draw_scale))
	var dt := clampf(G.t - _seen, 0.0, 0.05)
	if G.t - _seen > 0.3 or G.t < _seen:
		_hd = 0.0
		_hd_v = 0.0
		_hf = float(facing)
		dt = 0.0
	_seen = G.t
	_hf = move_toward(_hf, float(facing), dt * 26.0)
	if Kit.hurt and not _hurt and live:
		# struck: the body goes, the head stays where it was, and then flies after it
		_hd_v -= Kit._hdir.x * 9.0
		_ta_v += 14.0
	_hurt = Kit.hurt
	_at = Vector2.ZERO
	_rot = 0.0
	_sz = Vector2.ONE
	_ln = 0.0
	var dizzy := live and stun_t > 0.0
	if dizzy and _down_at <= _up_at:
		_down_at = G.t + (BRAKE if state == &"skid" else 0.0)
	elif not dizzy and _up_at < _down_at and live:
		_up_at = maxf(G.t, _down_at)
	if dizzy:
		if G.t < _down_at:
			_brake(dt)
		else:
			_sat(dt)
	elif live and (state == &"paw" or state == &"charge"):
		if absf(_dir.y) >= STEEP:
			_end_on(state == &"paw", dt)
		elif state == &"paw":
			_paw(dt)
		else:
			_gallop(dt)
	else:
		_stand(live, dt)


## His head on the body just drawn, `_hd` round its neck, with his eye in it. It is round before the body is.
func _head(horns: Color, eye: int = Kit.AUTO, turn: float = 0.0) -> void:
	var at := Kit.on(NECK.x, NECK.y)
	var w := maxf(absf(_hf), THIN) * (1.0 if _hf > 0.0 else -1.0)
	var ahead := w / _fw if absf(w - _fw) > 0.02 and not preview else 1.0
	Kit.free = true
	Kit.pic(self, A_HEAD, 0, 0, at, Vector2(ahead, 1.0) / Kit.sq, -Kit.tilt, _hd + turn, horns)
	Kit.free = false
	_glow = Kit.on(6.0, -16.0)
	# he is never NOT cross
	Kit.eyes_on(self, 13.5, 9.0, 0.0, 4.6, Kit.Eye.BALL, Kit.ANGRY if eye == Kit.AUTO and Kit.mood == Kit.CALM else eye)


## The tail: out of his rump, over and down; `_ta` = how far its end stands off, the bow in it comes from how fast it is swung.
func _tail(root: Vector2) -> void:
	var a := _ta
	var bow := clampf(_ta_v * 0.035, -0.7, 0.7)
	var over := root + Vector2(-9.0 - 4.0 * sin(a), -5.0 - 6.0 * maxf(0.0, a - 0.9))
	var tip := over + Vector2(-sin(a - bow), cos(a - bow)) * 21.0
	Kit.curve(self, root, over + Vector2(-2.0, -1.0), tip, 3.4)
	var d := Vector2(-sin(a - bow * 1.7), cos(a - bow * 1.7))
	Ink.taper(self, tip, tip + d * 5.0, 5.0, 8.4, Kit.line)
	Ink.taper(self, tip + d * 5.0, tip + d * 12.0, 8.4, 1.6, Kit.line)


## 0 … 1 … 0 while `u` goes from a to b, else 0.
static func _bump(u: float, a: float, b: float) -> float:
	return sin((u - a) / (b - a) * PI) if u > a and u < b else 0.0


## On his feet: he walks or stands, glares and swishes.
func _stand(live: bool, dt: float) -> void:
	var still := (1.0 - clampf(mo.gait * 1.6, 0.0, 1.0)) if live else 1.0
	var clock := Kit.t + Kit.phase * 7.0
	# his little habits, each on a clock of its own
	var puff := fposmod(clock, 3.3 + Kit.phase * 0.25)                 # draws breath, and snorts
	var swat := fposmod(clock * 0.9 + 1.7, 2.3 + Kit.phase * 0.2)      # a fly
	var hoof := fposmod(clock + 2.9, 5.2 + Kit.phase * 0.5)            # tries the floor
	if not live or stagger_t > 0.0:
		puff = 9.0
		swat = 9.0
		hoof = 9.0
	var side := smoothstep(-0.5, 0.5, sin(clock * 0.8)) * 2.0 - 1.0     # the leg his weight is on
	if _feet.size() != 4:
		_feet.resize(4)
	# (up and down the page his steps are shorter: his legs would have to grow)
	var stride := 17.0 - 10.0 * absf(mo.dir.y)
	for i in 4:
		var f := Kit.foot(i, 4, 43.0, stride, 5.0)
		f.x *= face_w() / _fw              # (foot() goes by the width he would have)
		_feet[i] = Vector2(f.x + HOOF_X[i] - (float(i) / 3.0 - 0.5) * 43.0, clampf(f.y, -12.0, 7.0))
	var step := Vector2.ZERO
	if live:
		step = Kit.gait(1.7, 0.034)
	var scrape := 0.0
	if hoof < 0.75 and still > 0.5:
		# lifted forward, set down, drawn back
		scrape = _bump(hoof, 0.0, 0.75)
		_feet[3] += Vector2(lerpf(9.0, -8.0, smoothstep(0.3, 0.62, hoof)) * scrape, -7.0 * _bump(hoof, 0.0, 0.34))
	var breath := smoothstep(0.0, 0.42, puff) * (1.0 - smoothstep(0.5, 0.57, puff)) if puff < 0.6 else 0.0
	var act := Kit.breathe(0.016, 2.3) * Kit.stretch(0.05 * breath)
	_at = Vector2(side * 1.3 * still, -step.x)
	_rot = step.y - 0.035 * breath
	_sz = Kit.sq * act
	var lean := Kit.recoil(self, 0.3)
	_ln = lean + Kit.tilt
	# the head: after his eye; up with the breath and down with the snort; a nod to every step of a fore leg
	var air := mo.air if live else PackedFloat32Array()
	var nod := (0.1 * (air[3] - air[2])) if air.size() == 4 else 0.0
	var head := Kit.look.y * 0.13 * still + nod - 0.2 * breath + 0.16 * _bump(puff, 0.52, 0.8) + 0.08 * scrape
	var shake := G.t - _up_at
	if shake < 0.6 and live:
		head += 0.42 * sin(shake * 34.0) * (1.0 - shake / 0.6)        # clears it
	var sp := absf(mo.vel.x) if live else 0.0
	_follow(dt, head, 0.22 + sp * 0.0035 + (1.35 * (_bump(swat, 0.0, 0.16) + 0.8 * _bump(swat, 0.3, 0.46))))
	_tail(_b(-34.0, -38.0))
	for i in 4:
		_leg(_b(HOOF_X[i], -18.0), _feet[i], -1.5 if i < 2 else 1.5)
	Kit.pic(self, A_STAND, 0, Kit.boil(2), _at, act, lean, _rot)
	_head(Kit.shade)
	if live and puff > 0.52 and puff < 0.92 and not Kit.hurt:
		_steam(Kit.on(35.0, 29.0), Vector2(0.94, 0.34), (puff - 0.52) / 0.4)


var _feet: PackedVector2Array = PackedVector2Array()       # where his hooves are in this drawing


## The hoof that is thrown forward and torn back, `u` = how far this one is (0 … 1): x ahead of its place, y up.
static func _scrape(u: float) -> Vector2:
	if u < 0.46:
		var v := u / 0.46
		return Vector2(lerpf(-10.0, 20.0, smoothstep(0.1, 1.0, v)), -21.0 * sin(sqrt(v) * PI))
	var w := (u - 0.46) / 0.54
	return Vector2(lerpf(20.0, -10.0, 1.0 - (1.0 - w) * (1.0 - w)), 0.0)


## The lane is laid: what?! - back on his haunches - the hoof, three times: up with it and with his whole front, and torn back - and
## small and still, as low as he gets.
func _paw(dt: float) -> void:
	var w := _tele.frac() if _tele != null else 1.0
	var what := 1.0 - smoothstep(0.05, 0.16, w)                         # the head is still up
	var back := Mx.ease(Mx.E.OUT_BACK, (w - 0.04) / 0.24)
	var coil := smoothstep(0.78, 0.92, w)
	var u := (w - SCRAPE_0) / (SCRAPE_1 - SCRAPE_0) * SCRAPES
	var pawing := u > 0.0 and u < SCRAPES
	var f := u - floorf(u) if pawing else 0.0
	var lift := _bump(f, 0.0, 0.5)                                      # up in front with the hoof ...
	var torn := _bump(f, 0.44, 0.9)                                     # ... and down into it, tearing at the floor
	var along := _lean(_dir) * 0.5
	var tremble := sin(st * 88.0) * 0.8 * coil
	_rot = along * smoothstep(0.05, 0.3, w) - 0.04 * back - 0.11 * lift + 0.06 * torn + 0.05 * coil
	var haunch := Vector2(-22.0, 0.0)                                   # (he turns about his hind hooves)
	_at = haunch - haunch.rotated(_rot) + Vector2(-8.0 * back + 4.0 * torn - 8.0 * coil + tremble, 0.0)
	var act := Kit.crouch(back, 0.06) * Kit.crouch(coil, 0.17) * Kit.stretch(0.06 * what + 0.03 * lift)
	_sz = Kit.sq * act
	_ln = Kit.tilt
	_follow(dt, lerpf(-0.42, 0.16 - 0.1 * lift + 0.16 * torn + 0.16 * coil, 1.0 - what), lerpf(0.5 + 1.2 * lift, 1.8, coil), 260.0)
	_tail(_b(-34.0, -38.0))
	for i in 4:
		# (his hooves stay where they were: he has gone back over them)
		if i != 3:
			_leg(_b(HOOF_X[i], -18.0), Vector2(HOOF_X[i] + (0.0 if i < 2 else 3.0), 0.0), (-2.5 - 3.0 * coil) if i < 2 else 2.0)
	Kit.pic(self, A_STAND, 0, 0, _at, act, 0.0, _rot)
	_head(Pal.DANGER, Kit.AUTO, along * 0.4 * smoothstep(0.1, 0.4, w))
	if pawing and f > 0.44:
		_steam(Kit.on(35.0, 29.0), Vector2(0.86, 0.5).rotated(_rot), (f - 0.44) / 0.56)
	# the hoof he paws with is the near one: in front of everything
	var hoof := Vector2(HOOF_X[3] + 4.0, 0.0) + (_scrape(f) if pawing else Vector2(-3.0 * coil, 0.0))
	_leg(_b(HOOF_X[3] - 2.0, -17.0), hoof, 2.0 + 5.0 * lift)


## A gallop: every GALLOP px he stretches out over the floor and gathers his legs under him again.
func _gallop(dt: float) -> void:
	var ph := _run / GALLOP * TAU + 0.5
	var s := sin(ph)
	var c := cos(ph)
	var long := s > -0.1
	var off := smoothstep(0.0, 0.1, st)                                 # out of the blocks: longer than he ever is again
	var along := _lean(_dir) * 0.5
	var want := Kit.stretch(-0.16 * (1.0 - off) - 0.05 * s)
	_at = Vector2(0.0, -4.0 - 6.0 * s * s)
	_rot = along + 0.1 * c - 0.05 * (1.0 - off)
	_sz = want
	_ln = 0.0
	_follow(dt, 0.2 - 0.14 * s - 0.08 * c, 1.62 + 0.3 * c, 300.0)
	_tail(_b(-38.0 if long else -32.0, -36.0))
	for i in 4:
		var lag := ph - (0.55 if i % 2 == 1 else 0.0)
		var k := sin(lag)
		var up := cos(lag)
		var fore := i >= 2
		var hip := _b(HOOF_X[i] * (1.15 if long else 0.9), -20.0)
		# fore legs reach out as he stretches and are drawn in under him, hind legs push off behind
		var foot := Vector2(hip.x + (26.0 * k + 5.0 if fore else -21.0 * k + 2.0), -11.0 * maxf(0.0, up if fore else -up))
		foot.y += _at.y * 0.55 + (foot.x - hip.x) * tan(along) * 0.5
		_leg(hip, foot, 2.0 if fore else -2.5)
	# (the run's own squash is taken back out: he stretches with his legs, not like a sausage)
	Kit.pic(self, A_RUN, 1 if long else 0, 0, _at, want / Kit.sq, 0.0, _rot)
	_head(Pal.DANGER, Kit.AUTO, along * 0.4)


## The end of the lane: against it with all four hooves, his head thrown up.
func _brake(dt: float) -> void:
	var u := clampf(1.0 - (_down_at - G.t) / BRAKE, 0.0, 1.0)
	var k := Mx.ease(Mx.E.OUT_CUBIC, u / 0.45)
	_rot = -0.34 * k
	_at = Vector2(-20.0, 0.0) - Vector2(-20.0, 0.0).rotated(_rot) + Vector2(-5.0 * k, 5.0 * u)      # (he turns about his hind hooves)
	var act := Kit.stretch(0.05 * k)
	_sz = Kit.sq * act
	_ln = Kit.tilt
	_follow(dt, -0.5, 1.2, 420.0)
	_tail(_b(-34.0, -38.0))
	for i in 4:
		var foot := Vector2((HOOF_X[i] + 15.0 * k) if i < 2 else (HOOF_X[i] + 21.0 * k), 0.0)
		_leg(_b(HOOF_X[i], -18.0), foot, -1.0 if i < 2 else 0.5)
	Kit.pic(self, A_STAND, 0, 0, _at, act, 0.0, _rot)
	_head(Kit.shade, Kit.OUCH)


## Down on his behind: it goes through him once, then he sways, and comes to.
func _sat(_dt: float) -> void:
	var t := G.t - _down_at
	var plop := sin(t * 22.0) * exp(-7.0 * t)                           # (it goes through him from below)
	var rock := 0.3 * Kit.spring(t, 1.7, 5.0)                           # over backwards, and forward again
	var daze := smoothstep(0.3, 0.7, t)
	var left := stun_t
	var gather := 1.0 - smoothstep(0.0, 0.2, left)                      # about to get up: down first
	var sway := sin(t * 5.2) * 0.05 * daze * (1.0 - gather)
	var act := Kit.stretch(-0.34 * plop) * Kit.crouch(gather, 0.14)
	_tail_flat(Vector2(-33.0, -8.0), t)
	Kit.pic(self, A_DAZED, 0, 0, Vector2(sway * 26.0, 0.0), act, sway * 1.4, sway * 0.5 - rock)
	_glow = Kit.on(28.0, -60.0)
	Kit.eyes_on(self, 28.0, -34.0, 0.0, 4.6, Kit.Eye.BALL, Kit.OUCH)
	_hd = 0.25                                                          # (his head hangs when he gets up)
	_hd_v = 0.0
	_ta = 0.9


## The tail of one who sits: on the floor; its end twitches.
func _tail_flat(root: Vector2, t: float) -> void:
	var tw := _bump(fposmod(t, 0.9), 0.0, 0.25)
	var tip := Vector2(-50.0, -3.0 - 7.0 * tw)
	Kit.curve(self, root, Vector2(-44.0, -9.0), tip, 3.4)
	var d := Vector2(-1.0, 0.25 - 0.5 * tw).normalized()
	Ink.taper(self, tip, tip + d * 5.0, 5.0, 8.4, Kit.line)
	Ink.taper(self, tip + d * 5.0, tip + d * 12.0, 8.4, 1.6, Kit.line)


## The lane runs up or down the page: he is seen from the front or from behind.
func _end_on(paw: bool, dt: float) -> void:
	var down := _dir.y > 0.0
	var way := 1.0 if down else -1.0                                    # which way on the page is AHEAD
	var turn := (_dir.x * float(facing)) * (-0.5 if down else 0.5)
	var act := Vector2.ONE
	var hoof := Vector2.ZERO
	var step := 0.0
	var f := 0.0
	_follow(dt, 0.0, 0.5)
	if paw:
		var w := _tele.frac() if _tele != null else 1.0
		var what := 1.0 - smoothstep(0.05, 0.16, w)
		var back := Mx.ease(Mx.E.OUT_BACK, (w - 0.04) / 0.24)
		var coil := smoothstep(0.78, 0.93, w)
		var u := (w - SCRAPE_0) / (SCRAPE_1 - SCRAPE_0) * SCRAPES
		if u > 0.0 and u < SCRAPES:
			f = u - float(int(u))
			var h := _scrape(f)
			hoof = Vector2(h.x * 0.22, h.x * 0.2 * way + h.y)
		var torn := _bump(f, 0.42, 0.86)
		_at = Vector2(2.4 * torn + sin(st * 88.0) * 0.9 * coil, (-6.0 * back + 4.0 * torn - 3.0 * coil) * way - 3.0 * _bump(f, 0.0, 0.5))
		act = Kit.crouch(back, 0.09) * Kit.crouch(coil, 0.16) * Kit.stretch(0.1 * what)
		_rot = turn * back + 0.07 * torn - 0.05 * _bump(f, 0.0, 0.5)
	else:
		# (his launch and his run squash him along x: here his way is up and down)
		var ph := _run / GALLOP * TAU + 0.5
		step = sin(ph)
		var off := smoothstep(0.0, 0.1, st)
		act = Kit.stretch(0.16 * (1.0 - off) + 0.1 * absf(step) - 0.06) / Kit.sq
		_at = Vector2(2.6 * step, -8.0 * step * step)
		_rot = turn + 0.075 * step
	_sz = Kit.sq * act
	for i in 2:
		var sd := -1.0 if i == 0 else 1.0
		var foot := Vector2(sd * 19.0, -11.0 * maxf(0.0, sd * step))
		if i == 1:
			foot += hoof
		_leg(_b(sd * 17.0, -20.0), foot, 0.0)
	Kit.pic(self, A_FRONT if down else A_REAR, 0, 0, _at, act, 0.0, _rot, Pal.DANGER)
	_glow = Kit.on(0.0, -54.0)
	if down:
		Kit.eyes_on(self, 0.0, -32.5, 14.0, 4.6, Kit.Eye.BALL, Kit.ANGRY if Kit.mood == Kit.CALM else Kit.AUTO)
		if f > 0.4:
			_steam(Kit.on(-8.0, -9.0), Vector2(-0.8, 0.6), (f - 0.4) / 0.6)
			_steam(Kit.on(8.0, -9.0), Vector2(0.8, 0.6), (f - 0.4) / 0.6)


## The slope of the lane as seen from the side he faces.
func _lean(d: Vector2) -> float:
	return atan2(d.y, maxf(absf(d.x), 0.02))


func draw_glow(ci: CanvasItem) -> void:
	if dying_t >= 0.0 or not (state == &"paw" or state == &"charge"):
		return
	var h := _glow * draw_scale
	var f := _tele.frac() if _tele != null else 1.0
	Ink.glow(ci, Vector2(h.x * facing, h.y), 20.0 + 16.0 * f, Pal.a(Pal.DANGER, 0.25 + 0.45 * f))


## The lane just appeared: it rears up.
func _fx_paw_start() -> void:
	_fx_t = 0.0
	_pawed = 0
	G.fx.foe_dust(position, 3, 90.0)


## Dust from under every hoof he tears back.
func _fx_paw(_dt: float) -> void:
	var w := _tele.frac() if _tele != null else 1.0
	var n := int((w - SCRAPE_0) / (SCRAPE_1 - SCRAPE_0) * SCRAPES + 0.5)
	if n > _pawed and w > SCRAPE_0 and w < SCRAPE_1:
		_pawed = n
		G.fx.foe_dust(position - _dir * 6.0, 4, 150.0, -_dir)


## It leaves the mark: a kick of dust, a ring, and the rest of the lane lit until it has passed.
func _fx_launch() -> void:
	_fx_t = 0.0
	pop_squash(1.45, 0.68)
	G.fx.foe_dust(position - _dir * 24.0, 7, 170.0, -_dir)
	G.fx.ring(position, 12.0, 70.0, 0.18, Pal.ENEMY, 5.0)
	G.fx.shake(0.12)
	G.fx.lane(_fx_lane, _len / CHARGE_SPEED + 0.05)


## Speed streaks behind the body.
func _fx_charge(dt: float) -> void:
	squash = Vector2(1.34, 0.76)
	_fx_t -= dt
	if _fx_t <= 0.0:
		_fx_t = 0.04
		var lat := _dir.orthogonal() * (float((G.frame * 7) % 5) - 2.0) * 7.0
		var tail := position + Vector2(0.0, -30.0) - _dir * 36.0 + lat
		G.fx.line(tail - _dir * 80.0, tail, Pal.MID, 5.0, 0.13)
		G.fx.foe_dust(position - _dir * 30.0, 1, 70.0, -_dir)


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
	G.fx.star(at, 76.0, 8, Pal.ENEMY, 0.14)
	G.fx.sparks(at, _dir, 9, Pal.ENEMY, 680.0, 0.7, 0.26, 3.5)
	G.fx.ring(pl.position, 14.0, 96.0, 0.2, Pal.DANGER, 6.0)
	G.fx.zoom_punch(0.04)
	G.fx.shake(0.25)


## End of the lane: it slides to a stop (or cracks its head on the arena wall) and sits there dazed.
func _fx_skid(into_wall: bool) -> void:
	if into_wall:
		var nose := position + _dir * 30.0
		pop_squash(0.66, 1.34)
		G.fx.shake(0.4)
		G.fx.star(nose + Vector2(0.0, -30.0), 70.0, 8, Pal.ENEMY, 0.14)
		G.fx.crack(nose, 50.0, 5, 3.0)
		G.fx.foe_dust(nose, 8, 170.0, -_dir)
	else:
		pop_squash(1.3, 0.72)
		G.fx.foe_dust(position + _dir * 22.0, 7, 150.0, _dir)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_dir", &"_len", &"_run", &"_hit_done", &"_wall", &"_close_t", &"_pace_dir"]
const KEPT_T: Array[StringName] = [&"_cd_until"]          # moments
const KEPT_P: Array[StringName] = [&"_from"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
	if state == &"charge":
		G.fx.lane(_fx_lane, (_len - _run) / CHARGE_SPEED + 0.05)
