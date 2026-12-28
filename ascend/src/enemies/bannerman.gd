extends Enemy
## 응원단장 (bannerman, stage 16) — the head of the cheering squad, with a flag bigger than he is. He never kills anyone; he makes
## everyone else harder to kill.
##
## Aura (r 230, centred on it): every OTHER enemy inside gets `banner_until` refreshed each tick, which
## the Enemy base turns into +30 % speed, wind-up armor and −20 % damage taken. The flag lingers
## 0.3 s on an ally that walks out of the ring and is wiped the instant the bannerman dies.
## Loop: it stays behind the pack — on the far side of its allies as seen from the hero, never closer
## than 260 px by choice — and only fights when cornered: a weak jab with the butt of the pole
## (fan r 80, 0.6 s warning; a hero who runs past gets it where he will be then, Enemy.mark), then 1.0 s stuck in the lunge (punish).
## Counter: target priority. Go around / through the pack and kill the flag first.

const AURA_R := 230.0
const AURA_LINGER := 0.3          # the buff outlives the ring by this much (the brief's timed flag)
const KEEP := 260.0               # never closer to the hero than this by choice
const HOLD := KEEP + 14.0         # where it settles when the pack is on top of the hero
const BEHIND := 90.0              # how far behind the allies' centroid it stands (seen from the hero)
const NEAR := 460.0               # "nearby allies": the ones it is leading
const ALONE_MAX := 380.0          # with no allies left it stays this close, so it can be hunted on screen
const JAB_R := 80.0
const JAB_HALF := 30.0
const JAB_WINDUP := 0.6
const JAB_RANGE := 96.0           # the hero this close ...
const JAB_PRESS := 0.35           # ... for this long = cornered
const JAB_STRIKE := 0.16
const JAB_RECOVER := 1.0          # punish window: stuck in the lunge
const JAB_CD := 2.4               # x Tune.tempo
const JAB_KNOCK := 60.0

var _aim: Vector2 = Vector2.RIGHT
var _press_t: float = 0.0         # how long the hero has been in its face
var _jab_ready: float = 0.0
var _moving: bool = false         # walked this tick (drives the walk cycle)
var _step_len: float = 0.0        # px walked this tick


func setup() -> void:
	radius = 17.0
	body_h = Rig.BODY_H
	poise = true
	_look_setup()


## The aura and the pose run every tick the bannerman is up — also while it is flinching or stunned
## (think() is skipped then): the banner is still standing, so the buff is too.
func tick(dt: float) -> void:
	if not dead and state != &"spawn":
		_look_tick(dt)
	super.tick(dt)
	if dead or state == &"spawn":
		return
	_aura()
	_fx_aura()


func _aura() -> void:
	var until := G.t + AURA_LINGER
	var r2 := AURA_R * AURA_R
	for o: Enemy in world.enemies:
		if o != self and not o.dead and not o.is_boss and position.distance_squared_to(o.position) <= r2:
			o.banner_until = until


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			_reposition(dt)
			if _moving:
				intent = &"form"        # keeping behind the line it leads
			if dist_to_player() <= JAB_RANGE:
				_press_t = minf(_press_t + dt, 1.0)
			else:
				_press_t = maxf(_press_t - dt * 2.0, 0.0)
			var by := on_the_run() and position.distance_to(mark(wind_of(JAB_WINDUP))) <= JAB_R * 0.8      # (he comes past)
			if (_press_t >= JAB_PRESS or by) and G.t >= _jab_ready and want_token():
				_start_jab()
		&"windup":
			# the warning was cancelled from outside (the hero died): do not stay frozen
			if st > wind_of(JAB_WINDUP) + 0.4 and telegraphs.is_empty():
				release_token()
				set_state(&"idle")
		&"jab":
			if st >= JAB_STRIKE:
				set_state(&"recover")
		&"recover":
			if st >= JAB_RECOVER:
				release_token()
				set_state(&"idle")


## Where "behind the pack" is right now: past the allies' centroid on the hero → centroid line.
func _goal_point(pp: Vector2, bearing: Vector2, d: float) -> Vector2:
	var near := Vector2.ZERO
	var n_near := 0
	var all := Vector2.ZERO
	var n_all := 0
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.kind == kind:
			continue
		all += o.position
		n_all += 1
		if position.distance_squared_to(o.position) <= NEAR * NEAR:
			near += o.position
			n_near += 1
	if n_all == 0:
		# the last one standing: hold its distance on its own bearing
		return pp + bearing * clampf(d, HOLD, ALONE_MAX)
	var c := near / float(n_near) if n_near > 0 else all / float(n_all)
	var u := c - pp
	var l := u.length()
	var dir := u / l if l > 24.0 else bearing
	return Mx.clamp_to_rect(pp + dir * maxf(l + BEHIND, HOLD), Cfg.ARENA, Cfg.ARENA_PAD + 30.0)


## Steer in polar coordinates around the hero: out / in to the goal distance, around to the goal
## bearing. It never cuts through the hero's 260 px bubble to get to the other side of the pack.
func _reposition(dt: float) -> void:
	var pp := world.player.position
	var v := position - pp
	var d := v.length()
	if d < 1.0:
		v = Vector2(-facing, 0.0)
		d = 1.0
	var bearing := v / d
	var gv := _goal_point(pp, bearing, d) - pp
	var goal_r := maxf(gv.length(), HOLD)
	var dir := gv.normalized() if gv.length() > 1.0 else bearing
	var err_r := goal_r - d                                  # + = too close to the hero
	var err_arc := bearing.angle_to(dir) * minf(d, goal_r)   # px along the circle, signed
	if d >= KEEP and absf(err_r) < 12.0 and absf(err_arc) < 26.0:
		separate(dt)
		face_player()
		return
	var radial := clampf(err_r / 50.0, -1.0, 1.0)
	var around := clampf(err_arc / 70.0, -1.0, 1.0)
	if d < KEEP:
		radial = 1.0                                         # the hero is inside the bubble: back off first
	var mv := (bearing * radial + Vector2(-bearing.y, bearing.x) * around * 0.85).limit_length(1.0)
	var from := position
	position = Mx.clamp_to_rect(position + mv * move_speed() * dt, Cfg.ARENA, Cfg.ARENA_PAD)
	separate(dt)
	_step_len = position.distance_to(from)
	_moving = _step_len > 0.2
	if d < 620.0:
		face_player()
	elif absf(mv.x) > 0.2:
		facing = 1 if mv.x > 0.0 else -1


func plan(c: Telegraph) -> bool:
	var v := mark(wind_of(JAB_WINDUP)) - position
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = JAB_R
	c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	c.half = deg_to_rad(JAB_HALF)
	c.dur = JAB_WINDUP * windup_mul()
	return true


func _start_jab() -> void:
	var v := mark(wind_of(JAB_WINDUP)) - position
	_aim = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	face_to(v.x)
	_press_t = 0.0
	warn_sector(position, JAB_R, _aim, JAB_HALF, JAB_WINDUP, dmg, {"then": _jabbed, "knock": JAB_KNOCK})
	set_state(&"windup")


## Called by the telegraph when it fires (hit or miss).
func _jabbed(landed: bool) -> void:
	_jab_ready = G.t + JAB_STRIKE + JAB_RECOVER + tempo(JAB_CD)      # (now: a blow may end the recovery early)
	set_state(&"jab")
	Sfx.play(&"thrust", 0.6, 0.9)
	_fx_jab(landed)


func on_flinch() -> void:
	_press_t = 0.0
	_look_flinch()


## The banner falls: the buff ends NOW, not when the 0.3 s flag would have run out. `_h` is null when
## the stage is skipped or a boss takes its adds with it.
func on_death(_h: Hit) -> void:
	for o: Enemy in world.enemies:
		if o != self:
			o.banner_until = 0.0
	Sfx.play(&"shield_break", 0.8, 0.85)
	_fx_banner_fall()


# ======== LOOK ========
# Everything below is presentation: silhouette, poses, the aura ring, the marks on buffed enemies
# and every effect. The logic above only calls _look_setup / _look_tick / _look_flinch and _fx_*.
# A stick man (Man) with his chest out: headband with long ends, whistle in his mouth, white gloves, and the flag, as tall as two of him.
#   leading  as long as anybody stands in his aura he swings the flag in a big figure of eight over them: his hips go first, then the
#            hands, then the pole, the cloth last; it hangs at the end of every swing and whips through the middle, he stamps on the
#            foot that is free and blows the whistle
#   parade   with nobody there he holds it upright, chest out, taps with his foot, looks along a line that is not there, and knocks the
#            pole on the floor: twice. Under way he marches, knees high
#   windup   the butt of the pole is drawn back, the cloth tips forward, one foot comes off the floor
#   jab      down with the foot, and the butt punches out down the fan in the frame the warning fires; the flag flies back over his
#            shoulder
#   recover  THE OPENING: he hangs on the pole and gasps, the whistle has fallen out of his mouth; he pulls himself up on it

static var A_HEAD := Brush.art(&"foes", &"bannerman_head")
static var A_ENDS := Brush.art(&"foes", &"bannerman_ends")
static var A_GLOVE := Brush.art(&"foes", &"bannerman_glove")
static var A_FLAG := Brush.art(&"foes", &"bannerman_flag")

const POLE_UP := 146.0            # pole above his upper hand (the tallest thing on the field)
const POLE_DOWN := 56.0           # ... and below it (the butt end, the part he jabs with)
const HIP := 41.0
const GRIP := 24.0                # px between his hands
const EIGHT := 1.9                # seconds of one figure of eight ...
const SWEEP := 0.44               # ... and how far the pole leans to either side in it (radians)
const REST := 0.06                # how it leans when he just carries it
const HOLD_AT := Vector2(19.0, -61.0)     # his upper hand, from the floor under him

static var S_PROUD: PackedFloat32Array = Rig.pose({
	"torso": -5, "spine": -16, "head": 15,
})
static var S_WIND: PackedFloat32Array = Rig.pose({
	"torso": -16, "spine": -12, "head": 20, "rootX": -6,
})
static var S_JAB: PackedFloat32Array = Rig.pose({
	"torso": 30, "spine": 10, "head": -22, "rootX": 14,
})
static var S_SPENT: PackedFloat32Array = Rig.pose({
	"torso": 34, "spine": 22, "head": -16, "rootX": 6,
})

static var FLY := PackedInt32Array([0, 1, 0, 2])      # the three drawings of the ends in the order in which cloth beats
static var _mark_frame: int = -1  # the marks are drawn once per rendered frame, whoever draws them

var _m := Man.new(0.94, 1.0, 18.0, 46.0, 13.0)
var _lead := Man.Lag.new(1.6, 0.8)        # 1 = somebody is in the aura: he swings the flag
var _lean := Man.Lag.new(4.0, 0.5)        # the pole: radians it leans forward ...
var _at_x := Man.Lag.new(4.6, 0.6)        # ... and where the upper hand holds it
var _at_y := Man.Lag.new(4.6, 0.6)
var _cloth := Man.Lag.new(2.1, 0.42)      # the cloth: -1 = streams back … 1 = forward; it swings through 0, seen from its edge
var _tie := Man.Lag.new(2.4, 0.3)         # the ends of the headband (radians)
var _eyes := Man.Lag.new(3.2, 0.6)        # where he looks while he waits (degrees he turns his head)
var _beat: float = 0.0                    # how far the ends are in their beating
var _top := Vector2(20.0, -200.0)         # figure space: where the top of the pole was drawn
var _crowd: bool = false                  # somebody stands in the aura
var _ring_frame: int = -1
var _fx_ring_at: float = -1.0     # world time to renew the ground ring effect
var _fx_mark_at: float = -1.0     # ... and the marks over buffed enemies


func _look_setup() -> void:
	body_col = Pal.ENEMY
	_m.chin = 15.0


## Is there anybody to cheer for?
func _look_tick(_dt: float) -> void:
	_crowd = false
	for o: Enemy in world.enemies:
		if o != self and not o.dead and not o.is_boss and o.state != &"spawn" and position.distance_squared_to(o.position) <= AURA_R * AURA_R:
			_crowd = true
			return


func _look_flinch() -> void:
	_lead.v = 0.0


## The way the butt goes: down the fan, as far as a pole held in two hands can.
func _butt_dir() -> Vector2:
	return Vector2(maxf(_aim.x * facing, 0.5), clampf(_aim.y, -0.25, 0.8)).normalized()


func draw_body() -> void:
	var live := not preview and dying_t < 0.0
	var m := _m
	m.lift = lerpf(8.0, 21.0, mo.gait)
	m.open(self, state)
	var hip := HIP
	var face := 0
	var eye := Kit.AUTO
	var lean := REST                 # the pole ...
	var hold := HOLD_AT
	var bump := 0.0                  # px it is lifted just now (his step, a knock on the floor): not on its way there, there
	var cloth := -1.0
	var snap := false                # this frame the pole is where it must be
	var blow := 0.0                  # how hard he blows
	var down := live and (stun_t > 0.0 or stagger_t > 0.0)
	var lead := _lead.to(1.0 if (_crowd or preview) and live and state == &"idle" and not down else 0.0, m.dt)
	if live and state == &"windup":
		var w := clampf(st / (JAB_WINDUP * windup_mul()), 0.0, 1.0)
		var b := _butt_dir()
		var back := smoothstep(0.35, 0.75, w) + 0.8 * smoothstep(0.8, 1.0, w)
		Rig.blend(m.want, S_PROUD, S_WIND, Mx.ease(Mx.E.OUT_BACK, minf(w * 2.4, 1.0)))
		m.want[Rig.ROOT_X] -= 5.0 * back
		m.want[Rig.TORSO] -= 6.0 * back
		m.want[Rig.HEAD] += 5.0 * back
		m.foot_f = Vector2(5.0, -13.0) * smoothstep(0.4, 0.8, w)
		hip -= 2.0 * back
		lean = lerp_angle(REST, (-b).angle() + PI * 0.5, 0.45) + 0.045 * sin(st * 60.0) * w * w
		hold += Vector2(-9.0, 8.0) - b * 11.0 * back         # (drawn back along its own way, further and further)
		cloth = -0.8
	elif live and state == &"jab":
		var b2 := _butt_dir()
		# (however far behind him the hero stands, the top never goes so low that the flag would hang into the floor)
		b2 = Vector2(maxf(b2.x, 0.3), maxf(b2.y, 0.25)).normalized()
		var over := Kit.spring(st, 5.0, 12.0)
		Rig.copy(m.want, S_JAB)
		m.want[Rig.ROOT_X] += 7.0 * over
		m.want[Rig.TORSO] += 12.0 * over
		m.foot_f.x = 17.0
		lean = (-b2).angle() + PI * 0.5
		hold = Vector2(24.0, -52.0) + b2 * (18.0 + 9.0 * over)
		snap = true
		face = 1
		hip = 31.0
	elif live and state == &"recover":
		var gone := maxf(JAB_RECOVER - st, 0.0)
		var up := Mx.ease(Mx.E.OUT_BACK, clampf(1.0 - gone / 0.3, 0.0, 1.0))
		var weak := 1.0 - clampf(up, 0.0, 1.0)
		var heave := sin(st * lerpf(14.0, 11.0, st)) * weak
		Rig.blend(m.want, S_SPENT, S_PROUD, up)
		m.want[Rig.TORSO] += 7.0 * heave + 9.0 * smoothstep(0.0, 0.25, st) * weak
		m.want[Rig.HEAD] += 6.0 * sin(st * 12.0 - 1.0) * weak + 12.0 * smoothstep(0.0, 0.3, st) * weak
		m.foot_f.x = 17.0 * (1.0 - smoothstep(0.0, 0.5, st))
		# he leans on the pole, its butt on the floor in front of him; it gives under his weight
		lean = lerpf(-0.42 + 0.05 * sin(st * 3.6), REST, up)
		hold = Vector2(45.0, -47.0 + 2.5 * heave).lerp(HOLD_AT, up)
		hip = lerpf(34.0, HIP, up) + 2.0 * heave
		face = 2 if up < 0.7 else 0
		if st < 0.5:
			eye = Kit.SHUT
	else:
		var g := mo.gait if live else 0.0
		var s0 := (1.0 - g) * (1.0 - lead)       # how much he only stands
		Rig.copy(m.want, S_PROUD)
		m.want[Rig.TORSO] += 5.0 * g
		m.want[Rig.SPINE] -= 3.0 * sin(m.now * 2.4 + Kit.phase) * s0
		m.want[Rig.TWIST] = m.sw * 2.0
		# --- on parade: his foot counts, his eyes go along the line, the pole knocks on the floor, twice
		var turn := fposmod(m.now + Kit.phase * 4.0, 5.2)
		m.want[Rig.HEAD] += _eyes.to((-13.0 if turn < 1.3 else (10.0 if turn < 2.6 else 0.0)) * s0, m.dt)
		if turn > 0.6 and turn < 2.5:
			m.foot_f.y -= 6.0 * maxf(0.0, sin((turn - 0.6) * TAU * 1.9)) * s0
		if turn > 3.3 and turn < 4.06:
			var q := fposmod(turn - 3.3, 0.38) / 0.38
			var high := sin(PI * minf(q / 0.8, 1.0)) * sqrt(minf(q / 0.8, 1.0)) * s0       # (up slowly, down hard)
			bump = 13.0 * high
			m.want[Rig.TORSO] -= 6.0 * high
			hip += 2.0 * high
			cloth = -1.0 + 0.5 * high
		bump += Kit.gait(5.0, 0.0).x * g
		# --- the figure of eight: once to each side while it goes down and up twice; it hangs at the ends and whips through the middle
		var a := TAU * (m.now / EIGHT) + Kit.phase
		a += 0.34 * sin(a * 2.0)
		var s := sin(a)
		lean = lerpf(REST, SWEEP * s, lead)
		hold += Vector2(10.0 * sin(a + 0.35), -7.0 * cos(a * 2.0 + 0.3)) * lead
		m.want[Rig.TORSO] += 14.0 * sin(a + 0.55) * lead
		m.want[Rig.HEAD] -= 9.0 * sin(a + 0.2) * lead
		m.want[Rig.ROOT_X] += 7.0 * sin(a + 0.7) * lead
		hip -= 3.0 * (1.0 + cos(a * 2.0 + 0.6)) * lead
		m.foot_b.y -= 11.0 * smoothstep(0.45, 0.95, s) * lead * (1.0 - g)
		m.foot_f.y -= 11.0 * smoothstep(0.45, 0.95, -s) * lead * (1.0 - g)
		cloth = lerpf(cloth, -signf(cos(a)), clampf(lead * 1.4, 0.0, 1.0))
		blow = smoothstep(0.7, 0.92, absf(s)) * smoothstep(0.4, 0.6, lead)
		if blow > 0.3:
			face = 1
			m.want[Rig.HEAD] -= 9.0 * blow
		if down:
			face = 2
			blow = 0.0
			lean = 0.3 + 0.16 * sin(m.now * 4.2)
			hold = Vector2(20.0, -56.0)
			if stun_t > 0.0:
				# he hangs on the pole, and the pole does not stand either
				hip -= 8.0
				m.want[Rig.TORSO] += 12.0 + 7.0 * sin(m.now * 4.2 + 0.7)
				m.want[Rig.HEAD] += 10.0
				m.want[Rig.ROOT_X] += 5.0 * sin(m.now * 4.2 + 0.4)
				cloth = -0.7
	m.suffer(self)
	m.jolt(self, 14.0)
	m.close(hip, 4.0, 0.0 if state == &"jab" else 0.1)
	# --- the pole ---
	if snap:
		_lean.x = lean
		_at_x.x = hold.x
		_at_y.x = hold.y
	lean = _lean.to(lean, m.dt)
	hold = Vector2(_at_x.to(hold.x, m.dt), _at_y.to(hold.y, m.dt) - bump)
	var d := Vector2.UP.rotated(lean)
	_top = hold + d * POLE_UP
	var butt := hold - d * POLE_DOWN
	m.reach(true, hold)
	m.reach(false, hold - d * GRIP)
	var k := clampf(_cloth.to(cloth, m.dt), -1.0, 1.0)
	if dying_t < 0.0:                # (dead, he has let go: _fx_banner_fall has it)
		_flag(self, _top, d, k, int(m.now * 9.0 + Kit.phase) & 3, Kit.shade)
		Ink.stroke(self, butt, _top + d * 4.0, Kit.lw + 4.0, Pal.LIGHT)
		Ink.stroke(self, butt, _top + d * 4.0, Kit.lw, Kit.line)
		Ink.disc(self, _top + d * 7.0, 5.4, Kit.line)
		Ink.disc(self, butt, 4.6, Kit.line)
	# --- him ---
	var v := 0.0 if Kit.mo == null else Kit.mo.gait * Kit.mo.dir.x * Kit.side
	var tie := _tie.to(clampf(0.3 * v + 0.35 * k * lead - 0.35 * (1.0 - absf(v)), -0.9, 0.9), m.dt)
	_beat += m.dt * (3.5 + 6.0 * maxf(absf(v), lead))
	m.draw(self)
	Kit.prop(self, A_ENDS, FLY[int(_beat + Kit.phase) & 3], 0, m.hd - m.fw * 12.0 + m.up * 5.0, m.fw.rotated(tie), 0.9)
	m.head(self, A_HEAD, face, 0, Vector2.ONE * (1.0 + 0.08 * blow))
	Kit.eyes_on(self, 4.6, 1.4, 9.4, 3.6, Kit.Eye.BALL, eye)
	var cross := Vector2(-d.y, d.x)
	Kit.prop(self, A_GLOVE, 0, 0, hold - d * GRIP, cross)
	Kit.prop(self, A_GLOVE, 0, 0, hold, cross)


## The cloth on a pole whose top is `top`, `d` = the way up it. `k` -1 … 1: it streams out behind … in front, and is narrow in between,
## as cloth is that swings round its pole.
static func _flag(ci: CanvasItem, top: Vector2, d: Vector2, k: float, frame: int, col: Color) -> void:
	var w := signf(k) * maxf(absf(k), 0.1)
	# square to the pole, but its weight pulls the far edge down
	var out := (Vector2(-d.y, d.x) * w + Vector2(0.0, 0.12 * absf(w))) * Kit.PIC
	Brush.stamp(ci, A_FLAG, frame, 0, top, -out, -d * Kit.PIC, col, Brush.FLAT if ci == Kit.who and Kit.solid else Brush.FOE)


## A soft light around the flag (additive layer; origin = the ground point, not mirrored).
func draw_glow(ci: CanvasItem) -> void:
	if dead or state == &"spawn":
		return
	var at := (_top + Vector2(-14.0, 22.0)) * draw_scale
	Ink.glow(ci, Vector2(at.x * float(facing), at.y - z), 78.0, Pal.a(Pal.DANGER, 0.22))


## Keeps two long-lived custom effects alive: the aura ring on the ground layer (under every actor)
## and the marks over buffed enemies on the top layer (over every actor). Effects are capped lists
## that recycle their oldest entry, so each is renewed before it can run out or be pushed out.
func _fx_aura() -> void:
	if G.t >= _fx_ring_at:
		_fx_ring_at = G.t + 0.6
		G.fx.custom(_draw_aura_ring, 1.2, true)
	if G.t >= _fx_mark_at:
		_fx_mark_at = G.t + 0.3
		G.fx.custom(_draw_marks, 0.6)


## The aura's true radius as a thin dashed ring that turns slowly: ink, never filled, so it can not be mistaken for an
## attack warning (those are solid DANGER shapes). It starts with the fight: before that it would cross the round's words.
func _draw_aura_ring(ci: CanvasItem, _u: float) -> void:
	if dead or state == &"spawn" or (G.dir != null and G.dir.facing_off()):
		return
	var f := Engine.get_frames_drawn()
	if f == _ring_frame:
		return
	_ring_frame = f
	var spin := G.t * 0.22
	var dashes := 40
	var arc := TAU / float(dashes)
	for i in dashes:
		var a0 := spin + float(i) * arc
		Ink.ring(ci, position, AURA_R, 2.5, Pal.DARK, 1.0, a0, a0 + arc * 0.55, 3)


## A small pennant at the upper left of every buffed enemy.
func _draw_marks(ci: CanvasItem, _u: float) -> void:
	if dead:
		return
	var f := Engine.get_frames_drawn()
	if f == _mark_frame:
		return
	_mark_frame = f
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.state == &"spawn" or not o.banner_buffed():
			continue
		var s := o.draw_scale
		_draw_pennant(ci, o.position + Vector2(-(o.radius * s + 9.0), -(o.body_h * s) - o.z + 8.0))


static func _draw_pennant(ci: CanvasItem, at: Vector2) -> void:
	var top := at + Vector2(0.0, -18.0)
	Ink.stroke(ci, at, top, 6.0, Pal.LIGHT)
	Ink.taper(ci, top + Vector2(0.0, 5.0), top + Vector2(-15.0, 5.6), 15.0, 2.4, Pal.LIGHT)
	Ink.stroke(ci, at, top, 2.6, Pal.ENEMY)
	Ink.taper(ci, top + Vector2(-1.0, 5.0), top + Vector2(-12.5, 5.6), 10.0, 0.8, Pal.ENEMY)


func _fx_jab(_landed: bool) -> void:
	var from := position + Vector2(0.0, -20.0)
	G.fx.thrust(from, from + _aim * JAB_R, 12.0, Pal.ENEMY, 0.12)
	G.fx.foe_dust(position + _aim * (JAB_R * 0.8), 3, 90.0, _aim)


## The banner falls. The lambda captures plain values only: this node is freed 0.15 s after death and
## the toppling pole has to outlive it.
func _fx_banner_fall() -> void:
	var at := position
	var f := float(facing)
	var pole := (POLE_UP + POLE_DOWN) * draw_scale
	var base := at + Vector2(f * 24.0, 0.0)
	G.fx.ring(at, AURA_R, AURA_R * 0.12, 0.34, Pal.ENEMY, 5.0, 1.0)       # the aura collapses
	G.fx.shards(at + Vector2(f * 30.0, -190.0), 6, Pal.DANGER, 300.0, 9.0)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var fall := Mx.ease(Mx.E.IN_QUAD, minf(u / 0.55, 1.0))
		var ang := deg_to_rad(86.0) * fall                    # 0 = upright, 86° = flat on the ground
		var d := Vector2(-f * sin(ang), -cos(ang))            # falls away from the facing side
		var tip := base + d * pole
		var left := clampf((1.0 - u) / 0.3, 0.0, 1.0)         # shrinks away at the end
		if left < 0.06:
			return
		# the cloth is thrown over to the other side of the pole as it goes down
		_flag(ci, tip, d, f * lerpf(-1.0, 0.4, fall) * left, int(u * 7.0) & 3, Kit.GREY_L)
		Ink.stroke(ci, base, tip, 5.0 * left, Pal.ENEMY)
	, 0.75)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_press_t"]
const KEPT_T: Array[StringName] = [&"_jab_ready"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"jab", &"recover"])
	if state == &"windup":
		d["_press_t"] = 1.0              # he stood in its face for long enough already
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
