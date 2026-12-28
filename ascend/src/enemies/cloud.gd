extends Enemy
## 심술구름 (cloud) — round 17, "one, two, three, and never where you think". A small cloud in a sulk that hangs low over the floor.
##
## Loop: drifts to its distance from the hero, slowly, and off its ranged friends' lines
##   STORM   it blows itself up and throws three thunderbolts, GAP 0.45 s apart. Each has a warning circle (r 46), WARN 0.7 s
##           before the bolt, put down where the hero stands AT THAT MOMENT; more and more often from heat 4 on (Enemy.ahead)
##           the first and the third where he will be as they come down: running on is as wrong as turning back,
##   WRUNG   1.1 s: twisted out like a floor cloth, dripping, a hand's breadth over the floor. The moment to hit it,
##   then it fills again and drifts on.
## The first circle passes the director's law with the turn, the other two ask it themselves (World.fair_circle) and are left
## out if they would shut the hero in. The circles are the cloud's: killed or stunned, it takes them with it.
## It is always in the air (z), but no higher than a blade reaches: for a hit only its place on the floor counts.

const R_MIN := 190.0
const R_MAX := 400.0
const MAX_DX := 240.0
const BOLTS := 3
const GAP := 0.45
const WARN := 0.7
const HIT_R := 46.0
const KNOCK := 30.0
const WRUNG := 1.1
const FILL := 0.4
const COOLDOWN := 3.0            # x Tune.tempo
const RETRY := 0.15              # a bolt the law refused asks again after this long ...
const RETRIES := 4               # ... this many times, then it is let go
const LIFT := 38.0               # how high it hangs: at ease,
const LIFT_STORM := 50.0         # ... in a rage,
const LIFT_WRUNG := 9.0          # ... wrung out (and stunned)

var _cd_until: float = 0.0
var _bolts: int = 0              # circles put down in this storm
var _next_bolt: float = 0.0
var _tries: int = 0
var _fired: int = 0              # bolts that have come down: it gets thinner with each
var _kick_at: float = -9.0
var _wrung_from: float = -9.0    # on the clock: a flinch must not end its weak moment
var _wrung_until: float = -9.0
var _lift: float = 0.0


func setup() -> void:
	radius = 25.0
	body_h = 50.0
	poise = true
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.8 + float(seed_id % 9) * 0.14


## It hangs in the air by itself: whatever the base did to its height is put right after every step.
func tick(dt: float) -> void:
	var was := position
	super.tick(dt)
	if dead or state == &"spawn" or arrival == &"drop":
		return
	_sail(position - was, dt)
	var want := LIFT + sin(G.t * 2.1 + float(seed_id % 63) * 0.1) * 4.0
	if stun_t > 0.0 or _spent():
		want = LIFT_WRUNG
	elif state == &"storm":
		want = LIFT_STORM
	var high := _lift
	_lift = lerpf(_lift, want, 1.0 - exp(-8.0 * dt))
	_rise = lerpf(_rise, (_lift - high) / dt, 1.0 - exp(-14.0 * dt)) if dt > 0.0 else _rise
	z = _lift
	vz = 0.0


func on_march(_dt: float, _px: float) -> void:
	pass                         # it drifts in


func think(dt: float) -> void:
	match state:
		&"idle":
			if _spent():
				set_state(&"wrung")
				return
			if world.player.dead:
				return
			_bolts = 0
			if G.t >= _cd_until and world.on_screen(position, 24.0) and dist_to_player() <= R_MAX + 60.0 and want_token(true):
				_fired = 0
				_tries = 0
				_next_bolt = G.t
				set_state(&"storm")
				_think_storm()
				return
			var from := position
			keep_range(dt, R_MIN, R_MAX, 1.0, MAX_DX)
			spread_lane(dt)
			# a cloud is never quite still: it sails to and fro
			position = leashed(Mx.clamp_to_rect(position + Vector2(cos(G.t * 0.9 + float(seed_id % 63) * 0.1) * 26.0 * dt, 0.0), Cfg.ARENA, Cfg.ARENA_PAD + 20.0))
			intent = &"lane" if position.distance_squared_to(from) > 0.04 else &"prowl"
		&"storm":
			face_player()
			_think_storm()
		&"wrung":
			if not _spent():
				set_state(&"fill")
		&"fill":
			if st >= FILL:
				set_state(&"idle")


func plan(c: Telegraph) -> bool:
	c.pos = _aim()
	c.r = HIT_R
	c.dur = WARN * windup_mul()
	return true


func _aim() -> Vector2:
	return Mx.clamp_to_rect(mark(wind_of(WARN)) if _bolts % 2 == 0 else world.player.position, Cfg.ARENA, Cfg.ARENA_PAD)


func _think_storm() -> void:
	if world.player.dead:
		_bolts = BOLTS
	if _bolts < BOLTS:
		if G.t >= _next_bolt:
			var at := _aim()
			if _bolts == 0 or world.fair_circle(at, HIT_R, WARN * windup_mul(), self):
				warn_circle(at, HIT_R, WARN, dmg, {"on_fire": _strike, "knock": KNOCK})
				_bolts += 1
				_tries = 0
				_next_bolt = G.t + GAP
				if _bolts == 1:
					Sfx.play(&"blink", 0.4, 0.5)
			else:
				_tries += 1
				_next_bolt = G.t + RETRY
				if _tries >= RETRIES:
					_bolts = BOLTS
	elif telegraphs.is_empty():
		_wring()


## A bolt comes down. It throws him away from where it hit, not from the cloud.
func _strike(t: Telegraph) -> void:
	var pl := world.player
	if not pl.dead and t.contains(pl.position, Cfg.PLAYER_RADIUS):
		world.hurt_player(t.amount, t.pos, t.knock, t.heavy)
	_fired += 1
	_kick_at = G.t
	pop_squash(1.15, 0.84)       # it is slammed down by its own bolt
	Sfx.play(&"thunder", 0.5, 1.1)
	_fx_bolt(t.pos)


func _wring() -> void:
	release_token()
	_wrung_from = G.t
	_wrung_until = G.t + WRUNG
	_cd_until = _wrung_until + FILL + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
	set_state(&"wrung")
	pop_squash(1.3, 0.7)


func _spent() -> bool:
	return G.t < _wrung_until and not dead


func on_flinch() -> void:
	if not _spent():
		_cd_until = maxf(_cd_until, G.t + 0.9)


func stun(sec: float) -> void:
	var was := state
	super.stun(sec)
	if was == &"storm" and state != &"storm":
		_cd_until = G.t + tempo(COOLDOWN) * 0.6


## Every blow knocks a little of it loose.
func modify_hit(h: Hit) -> void:
	if h.quiet():
		return
	_bit = (_bit + 1) % BITS
	_bit_at[_bit] = G.t
	var d := h.dir if h.dir != Vector2.ZERO else position - h.origin
	_bit_way[_bit] = d.normalized().rotated((float((seed_id + _bit * 5) % 7) - 3.0) * 0.16) if d.length_squared() > 0.01 else Vector2.UP


# ======== LOOK ========
# Its drawings (tools/fx/foes/f_cloud.py): the cloud and, on a drawing of its own, its face; blown up; wrung out. It weighs nothing: it
# is set in motion slowly, everything that is up there stays behind the way it goes and swings on when it stops (_sail), it is long
# when it climbs and flat when it sinks. The face slides over the cloud after the hero before the cloud itself comes round, and now
# and then it turns away from him with a puff: hmph. Before every bolt it heaves itself up, with the bolt it is slammed down and is
# thinner. Wrung out it spins loose like a twisted cloth, hangs, pants and drips.

static var A_BODY := Brush.art(&"foes", &"cloud")
static var A_FACE := Brush.art(&"foes", &"cloud_face")
static var A_PUFFED := Brush.art(&"foes", &"cloud_puffed")
static var A_WRUNG := Brush.art(&"foes", &"cloud_wrung")
static var A_BOLT := Brush.art(&"foes", &"cloud_bolt")
static var A_BIT := Brush.art(&"foes", &"cloud_bit")
const BOLT_K := 1.65             # the bolt's drawing is 104 px tall: it comes from this many times higher
const BOLT_T := 0.13
const BITS := 3
const BIT_T := 0.42
const SWELL := 0.34              # it is blown up in this long: a duck first, then all at once
const HEAVE := 0.2               # it heaves itself up this long before a bolt
const SWAY_K := 58.0             # the swing of what stays behind: stiffness, damping (it is in no hurry)
const SWAY_C := 4.6
const HMPH := 1.5                # seconds it looks away

var _bit: int = 0
var _bit_at := PackedFloat32Array([-9.0, -9.0, -9.0])
var _bit_way := PackedVector2Array([Vector2.UP, Vector2.UP, Vector2.UP])
var _own: Vector2 = Vector2.ZERO # how fast it goes, smoothed
var _sway: float = 0.0           # the lean of all that is up there, + = to the right of the screen
var _sway_v: float = 0.0
var _rise: float = 0.0           # px/s it climbs
var _side: float = 0.0           # where on the cloud its face is: -1 left … 1 right


## What its way does to it (looks only): it hangs behind while it gathers speed and swings past when it slows down.
func _sail(step: Vector2, dt: float) -> void:
	if dt <= 0.0:
		return
	var v := (step / dt).limit_length(420.0)
	var now := _own.lerp(v, 1.0 - exp(-16.0 * dt))
	_sway_v -= (now.x - _own.x) * 0.0125
	_own = now
	_sway_v += (-0.0011 * now.x - _sway) * SWAY_K * dt - _sway_v * SWAY_C * dt
	_sway = clampf(_sway + _sway_v * dt, -0.34, 0.34)
	var to := clampf((world.player.position.x - position.x) / 80.0, -1.0, 1.0)
	if _hmph() > 0.0:
		to = -signf(to)
	_side += (to - _side) * (1.0 - exp(-8.0 * dt))


## > 0: it is offended and looks away, for so long already.
func _hmph() -> float:
	if state != &"idle" or posted or stun_t > 0.0 or _spent():
		return 0.0
	var h := fposmod(G.t + float(seed_id % 97) * 0.07, 5.4 + float(seed_id % 5) * 0.5)
	return h if h < HMPH else 0.0


## A cloud has no edge to turn on: it only draws together a little while it comes round.
func face_w() -> float:
	var w := super.face_w()
	return signf(w) * lerpf(0.72, 1.0, absf(w))


## Seconds until the next of its bolts comes down.
func _due() -> float:
	var d := 9.0
	for t in telegraphs:
		if not t.fired and not t.cancelled:
			d = minf(d, t.dur - t.t)
	return d


## What a blow leaves in it: it is dented the way the blow went and quivers.
func _quiver() -> float:
	var s := G.t - hurt_until + HURT_LOOK
	return Kit.spring(s, 3.6, 5.0) if s >= 0.0 and s < 0.8 else 0.0


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var lean := Kit.recoil(self, 0.3) + _sway * Kit.side
	var m := Kit.CALM if Kit.mood == Kit.ANGRY else Kit.AUTO          # (its brows are drawn: no second pair)
	if not live:
		Kit.pic(self, A_BODY, 0, Kit.boil(3, 3.0), Vector2.ZERO, Kit.breathe(0.035, 2.2))
		Kit.pic(self, A_FACE, 0, 0, Vector2.ZERO, Kit.breathe(0.035, 2.2))
		Kit.eyes_on(self, 11.0, -22.4, 17.5, 4.5, Kit.Eye.SLEEPY, m)
	elif _spent():
		_draw_wrung(G.t - _wrung_from, lean, m)
	elif state == &"storm":
		_draw_storm(lean, m)
	else:
		_draw_sulk(lean, m)
	if live and not Kit.solid:
		for i in BITS:
			var u := (G.t - _bit_at[i]) / BIT_T
			if u >= 0.0 and u < 1.0:
				var w := _bit_way[i] * (22.0 + 44.0 * (1.0 - (1.0 - u) * (1.0 - u)))
				Kit.prop(self, A_BIT, 0 if u < 0.55 else 1, 0, Vector2(w.x * float(facing), w.y - 22.0 - 10.0 * u), Vector2.RIGHT, 1.1 - 0.45 * u)


func _draw_sulk(lean: float, m: int) -> void:
	# climbing it is long, sinking it is flat; a sigh every now and then
	var act := Kit.stretch(clampf(_rise * 0.0022, -0.12, 0.16) + 0.07 * _quiver() + 0.018 * sin(G.t * 1.9 + Kit.phase))
	var h := _hmph()
	var out := smoothstep(0.38, 0.5, h) * (1.0 - smoothstep(0.62, 0.95, h))        # it blows
	if h > 0.0:
		act *= Kit.stretch(0.085 * smoothstep(0.05, 0.36, h) * (1.0 - smoothstep(0.38, 0.5, h)) - 0.09 * out)
	if stun_t > 0.0:
		act *= Kit.stretch(-0.1 + 0.04 * sin(G.t * 5.0))
		lean += 0.16 * sin(G.t * 2.5 + Kit.phase)
	if state == &"fill":
		# it draws a long breath: out of the rag it gets round again from the top
		var u := clampf(st / FILL, 0.0, 1.0)
		var k := 0.7 + 0.3 * Mx.ease(Mx.E.OUT_BACK, u)
		act *= Vector2(k, k) * Kit.stretch(0.06 * sin(u * PI))
	Kit.pic(self, A_BODY, 0, Kit.boil(3, 3.0), Vector2.ZERO, act, lean)
	var x := clampf(13.0 * _side * Kit.side - 11.0, -14.0, 3.0)
	var y := clampf(-_rise * 0.03, -2.0, 2.0) + Kit.look.y * 1.2 - 2.4 * smoothstep(0.05, 0.3, h) * (1.0 - smoothstep(1.2, 1.5, h))
	Kit.pic(self, A_FACE, 1 if h > 0.3 and h < 0.95 else 0, 0, Vector2(x, y), act, lean)
	Kit.eyes_on(self, 11.0, -22.4, 17.5, 4.5, Kit.Eye.SLEEPY, Kit.SHUT if h > 0.06 and h < 1.02 and m == Kit.AUTO and Kit.mood == Kit.CALM else m)
	if h > 0.42 and h < 0.98 and not Kit.solid:
		# the puff
		var u := (h - 0.42) / 0.56
		var go_on := 1.0 - (1.0 - u) * (1.0 - u)
		var way := 1.0 if _side * Kit.side > 0.0 else -1.0
		Kit.free = true
		Kit.prop(self, A_BIT, 0 if u < 0.6 else 1, 0, Kit.on(12.0 + way * 6.0, -10.0) + Vector2(way * 30.0 * go_on, -5.0 * u), Vector2.RIGHT, 0.45 + 0.5 * go_on - 0.35 * u * u)
		Kit.free = false


func _draw_storm(lean: float, m: int) -> void:
	var u := clampf(st / SWELL, 0.0, 1.0)
	var k := 0.72 + 0.28 * Mx.ease(Mx.E.OUT_BACK, clampf((u - 0.24) / 0.76, 0.0, 1.0))
	var duck := 1.0 - smoothstep(0.0, 0.5, u)
	# (with every bolt it is a size thinner)
	var since := G.t - _kick_at
	k *= 1.0 - 0.075 * (float(_fired) - (1.0 - smoothstep(0.0, 0.2, since) if _fired > 0 else 0.0))
	var wind := 1.0 - clampf(_due() / HEAVE, 0.0, 1.0)
	wind *= wind
	var slam := Kit.spring(since, 3.4, 7.5) if since < 0.7 and _fired > 0 else 0.0
	var act := Vector2(k, k) * Kit.stretch(-0.2 * duck + 0.15 * wind - 0.2 * slam + 0.06 * _quiver() + clampf(_rise * 0.001, -0.05, 0.08))
	var shiver := Vector2(sin(G.t * 61.0), sin(G.t * 47.0)) * (0.5 + 1.9 * wind)
	Kit.pic(self, A_PUFFED, 0, 0, shiver + Vector2(0.0, 9.0 * maxf(slam, 0.0) - 8.0 * wind), act, lean)
	Kit.eyes_on(self, 9.0, -28.0, 21.0, 4.8, Kit.Eye.BALL, m)


func _draw_wrung(t: float, lean: float, m: int) -> void:
	# it spins loose, thinner and wider with each half turn; then it hangs there, and every breath is deeper than it should be
	var spin := exp(-4.2 * t)
	var wide := 1.0 - 0.42 * spin * (0.5 + 0.5 * cos(t * TAU * 4.4))
	var limp := smoothstep(0.35, 0.6, t)
	var pant := sin((t - 0.35) * TAU * 1.5) * limp
	var act := Vector2(wide, 1.0) * Kit.stretch(0.24 * spin + 0.055 * pant - 0.05 * limp + 0.07 * _quiver())
	var turn := 0.22 * Kit.spring(t, 1.5, 2.2) + 0.03 * sin(t * TAU * 0.75) * limp
	Kit.pic(self, A_WRUNG, 0, Kit.boil(2, 5.0), Vector2(0.0, -2.5 * pant), act, lean + 0.5 * _sway * Kit.side, turn)
	Kit.eyes_on(self, 5.0, -34.0, 14.0, 3.5, Kit.Eye.SLEEPY, Kit.SHUT if t < 0.32 and Kit.mood == Kit.CALM else m)
	if Kit.solid:
		return
	# the last of the rain: a gush while it is wrung, then a drop now and again
	var tip := Kit.on(-6.0, 7.0)
	var beat := t * 4.6 if t < 0.44 else 2.0 + (t - 0.44) * 1.7
	Kit.free = true
	for i in 2:
		var u := fposmod(beat + 0.5 * float(i), 1.0)
		var f := u if t < 0.44 else maxf(0.0, (u - 0.45) / 0.55)     # (it hangs on, then it goes)
		var y := 54.0 * f * f
		if tip.y + y < _lift and (t > 0.44 or beat > 0.5 * float(i)):
			Kit.prop(self, A_BIT, 2, 0, tip + Vector2((float(i) * 5.0 - 2.0) * (1.0 + 2.0 * spin * f), y), Vector2.RIGHT, minf(0.72, 0.3 + 1.4 * u))
	Kit.free = false


func _fx_bolt(at: Vector2) -> void:
	var left := _fired % 2 == 0
	G.fx.play(A_BOLT, at, Vector2.LEFT if left else Vector2.RIGHT, Kit.PIC * BOLT_K, BOLT_T, {"col": Pal.DANGER, "flip": left, "hand": 0, "mode": Brush.FOE})
	G.fx.ring(at, 12.0, HIT_R + 6.0, 0.16, Pal.ENEMY, 4.0)
	G.fx.foe_dust(at, 4, 120.0)
	G.fx.shake(0.12)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_bolts", &"_tries", &"_fired", &"_lift"]
const KEPT_T: Array[StringName] = [&"_cd_until", &"_next_bolt", &"_kick_at", &"_wrung_from", &"_wrung_until"]          # moments


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T)


## A storm that is not over is begun anew.
func mid_attack() -> bool:
	return super.mid_attack() or state == &"storm"
