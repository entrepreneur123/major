extends Enemy
## 깜빡전구 (bulb) — "now you see it". A light bulb with a stick man's body, worried sick. Tests: WATCH THE FLOOR, not the enemy.
##
## Loop: paces round the hero wringing its hands
##   FLICKER  0.42 s: its light stutters (it can still be hit, and a hit stops it),
##   GONE     0.34 s: nothing of it is there, it cannot be hit,
##   GLOW     it stands somewhere else beside the hero, 88-165 px from him, or beside the place he is running to (Enemy.mark), and its glass fills with light: a circle r 115
##            round itself for 0.7 s — walk out of it,
##   FLASH    a drawn star, two frames (never the whole screen),
##   BURNT    1.5 s: the glass is dark and it feels its way with its hands. This is when you hit it.
## Where it comes out is chosen at that moment: a spot from which the hero can still walk out (World.fair_circle), away from the
## walls and from its friends. Is there none, it comes out without a blow and tries again a little later.
## It is untargetable ONLY while it is gone; whatever ends that state shows it again (tick).

const RING := 172.0
const PACE := 0.75               # x speed while it waits
const COOLDOWN := 1.7            # x Tune.tempo, after it has come to
const FIRST := 0.5
const FLICKER := 0.42
const GONE := 0.34
const NEAR := 88.0               # it never stands on top of him ...
const FAR := 165.0
const WALL := 34.0               # ... nor in the wall
const TRIES := 14
const R := 115.0
const GLOW := 0.7
const KNOCK := 70.0
const FLASH := 0.12
const BURNT := 1.5
const GROPE := 0.3               # x speed, blind
const RETRY := 0.9

var rest_until: float = 0.0      # burnt out until then (it survives a flinch)
var _next_at: float = 0.0
var _gone: bool = false
var _to: Vector2 = Vector2.ZERO
var _tele: Telegraph = null
var _way: Vector2 = Vector2.RIGHT      # where it gropes to
var _step: float = 0.0
var _born: bool = false


func setup() -> void:
	radius = 17.0
	body_h = 68.0
	poise = true


func tick(dt: float) -> void:
	super.tick(dt)
	# a stun, a straw man, anything that throws its state away must not leave it invisible
	if _gone and state != &"gone" and not dead:
		_show()


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_idle(dt)
		&"flicker":
			face_player()
			if world.player.dead:
				_quit(RETRY)
			elif st >= FLICKER:
				_leave()
		&"gone":
			if world.player.dead:
				_quit(RETRY)
			elif st >= GONE:
				_come()
		&"glow":
			if _tele == null or _tele.cancelled:
				_tele = null
				_quit(RETRY)
		&"flash":
			if st >= FLASH:
				set_state(&"burnt")
		&"burnt":
			_think_burnt(dt)


func _think_idle(dt: float) -> void:
	if not _born:
		_born = true
		_next_at = G.t + FIRST + float(seed_id % 5) * 0.14
	if G.t < rest_until:
		set_state(&"burnt")          # a flinch must not end the moment you worked for
		return
	var moved := surround(dt, RING, PACE, 0.3 * smart())
	_step += moved * 0.13
	intent = &"flank" if moved > 0.0 else &"prowl"
	if moved <= 0.0:
		# on its place it goes to and fro there: it cannot stand still for worry
		var v := to_player()
		var side := Vector2(-v.y, v.x).normalized() * (1.0 if fposmod(G.t * 0.62 + float(seed_id % 10) * 0.1, 1.0) < 0.5 else -1.0)
		go(side * move_speed() * 0.4, dt)
		position = Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)
		_step += move_speed() * 0.4 * dt * 0.13
	if G.t >= _next_at and not world.player.dead and want_token(false, true):
		set_state(&"flicker")
		Sfx.play(&"blink", 0.45, 1.5)


func _leave() -> void:
	_gone = true
	targetable = false
	z = 0.0
	vz = 0.0
	push = Vector2.ZERO
	set_state(&"gone")
	Sfx.play(&"blink", 0.6, 0.8)
	_fx_leave()


## A place beside the hero from which he can still get away, or Vector2.INF.
func _spot() -> Vector2:
	var pp := world.player.position
	var to := mark(wind_of(GLOW))
	var gone := to.distance_to(pp)                               # so far he will have run by then
	var a0 := G.rng.randf() * TAU
	var low := maxf(Cfg.FIELD.end.y - 14.0, pp.y + 20.0)         # not under the buttons, unless he stands there himself
	for i in TRIES:
		var r := lerpf(NEAR + 12.0, FAR, G.rng.randf()) if gone < NEAR else lerpf(24.0, R * 0.75, G.rng.randf())
		var at := to + Mx.dir(a0 + float(i) * 2.4) * r
		at = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD + WALL)
		at.y = maxf(at.y, minf(head_line(), pp.y))
		var d := at.distance_to(pp)
		if d < NEAR or d > FAR + 30.0 + gone or at.y > low or _taken(at):
			continue
		if world.fair_circle(at, R, GLOW * windup_mul(), self):
			return at
	return Vector2.INF


func _taken(at: Vector2) -> bool:
	for o: Enemy in world.enemies:
		if o != self and not o.dead and o.position.distance_squared_to(at) < 46.0 * 46.0:
			return true
	return false


func _come() -> void:
	var at := _spot()
	if at == Vector2.INF:
		_quit(RETRY)                 # nowhere fair: it is back where it was, and has done nothing
		_fx_come()
		return
	position = at
	_show()
	face_player()
	_tele = warn_circle(at, R, GLOW, dmg, {"then": _went, "knock": KNOCK})
	set_state(&"glow")
	Sfx.play(&"fuse", 0.4, 1.7)
	_fx_come()


func _show() -> void:
	_gone = false
	targetable = true


func _quit(sec: float) -> void:
	_show()
	release_token()
	_next_at = G.t + sec
	set_state(&"idle")


func _went(_landed: bool) -> void:
	_tele = null
	release_token()
	rest_until = G.t + FLASH + BURNT
	_next_at = rest_until + tempo(COOLDOWN)
	_way = Mx.dir(G.rng.randf() * TAU)
	set_state(&"flash")
	Sfx.play(&"shield_break", 0.45, 1.7)
	G.fx.play(A_FLASH, position + Vector2(0.0, -8.0), Vector2.RIGHT, R * 1.1, 0.07, {"under": true, "squash": 0.92, "mode": Brush.FOE})
	G.fx.shake(0.08)


## It cannot see its own hands: small steps, and it turns round when it runs into something.
func _think_burnt(dt: float) -> void:
	if G.t >= rest_until:
		set_state(&"idle")
		pop_squash(0.86, 1.16)
		Sfx.play(&"level_tick", 0.35, 0.7)
		return
	var to := position + _way * move_speed() * GROPE * dt
	var in_ := Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD + 6.0)
	if in_.distance_squared_to(to) > 0.001:
		_way = -_way
	position = in_
	_step += move_speed() * GROPE * dt * 0.16
	if absf(_way.x) > 0.2:
		facing = 1 if _way.x > 0.0 else -1
	separate(dt)


## The circle it will light if it gets the turn: beside the hero, as near as it ever stands (the real spot is judged again when
## it comes out).
func plan(c: Telegraph) -> bool:
	var pp := world.player.position
	var v := position - pp
	c.pos = Mx.clamp_to_rect(pp + (v.normalized() if v.length() > 1.0 else Vector2.RIGHT) * NEAR, Cfg.ARENA, Cfg.ARENA_PAD + WALL)
	c.r = R
	c.dur = FLICKER + GONE + GLOW * windup_mul()
	return true


func on_flinch() -> void:
	_tele = null
	_next_at = maxf(_next_at, G.t + 0.35)


func on_death(_h: Hit) -> void:
	_gone = false


# ======== LOOK ========
# Only its heads are pictures (tools/fx/foes/f_bulb.py). A head of glass on a neck like a wire: it is always a moment late, nods with every
# step and swings on when the rest of it has stopped (Man.Lag). Neck, arms and legs are the game's.
#   waits     small quick steps, wringing its hands; now and then it looks over its shoulder, or knocks on its own glass: is it still good?
#   flicker   every stutter of the light goes through it like a cramp, and then it is sucked in and out it goes
#   glow      it lands in a huddle and tries to hold it in; it cannot: up it comes, out go the arms, on tiptoe, swelling, shaking harder,
#             and just before the end it stands quite still
#   flash     it is thrown open like a star
#   burnt     its knees give, its head falls on its chest; then hands out in front, a foot that feels before it treads

static var A_BODY := Brush.art(&"foes", &"bulb")
static var A_LIT := Brush.art(&"foes", &"bulb_lit")
static var A_DARK := Brush.art(&"foes", &"bulb_dark")
static var A_HAND := Brush.art(&"foes", &"bulb_hand")
static var A_FLASH := Brush.art(&"foes", &"bulb_flash")
static var _pl := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
const NECK := 26.5               # px from the floor to the end of its screw
const HIP := 12.0
const SPREAD := 11.0             # its feet: how far apart, step, how high it lifts them
const STRIDE := 12.0
const LIFT := 6.0
const LIMB := 3.0

var _l_head := Man.Lag.new(2.3, 0.2)
var _l_nod := Man.Lag.new(4.2, 0.3)
var _l_give := Man.Lag.new(6.5, 0.6)
var _l_lean := Man.Lag.new(5.0, 0.6)
var _l_ax := Man.Lag.new(7.5, 0.55)      # its hands
var _l_ay := Man.Lag.new(7.5, 0.55)
var _l_bx := Man.Lag.new(6.4, 0.5)
var _l_by := Man.Lag.new(6.4, 0.5)
var _hit_seen: float = -9.0
var _dark_at: float = -9.0       # when it was last seen burnt out


func _draw() -> void:
	if _gone and not preview and dying_t < 0.0:
		Kit.begin(self)              # nothing of it: no bar, no crown, no mark. (And where it comes out nothing is remembered: ...
		mo.still(facing)
		_l_give.x = 7.0              # ... it lands in a huddle)
		_l_give.v = 0.0
		_l_nod.x = 7.0
		_l_head.x = 0.0
		return
	super._draw()


## Up and down again between a and b (0 outside).
static func _bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / (b - a), 0.0, 1.0) * PI)


func draw_body() -> void:
	if _gone and not preview and dying_t < 0.0:
		return
	Kit.begin(self)
	var dt := Kit.mo._dt if Kit.mo != null else 0.0
	var live := not preview and dying_t < 0.0
	var acting := live and stagger_t <= 0.0 and stun_t <= 0.0
	var g := mo.gait if live else 0.0
	if hurt_until != _hit_seen:
		_hit_seen = hurt_until
		_l_head.v += 6.5 * hurt_dir.x * float(facing)        # a blow: the head goes on
		_l_nod.v -= 60.0
	var art := A_BODY
	var f := 0
	var give := 0.0                          # how far its knees give (- it rises)
	var lean := Kit.recoil(self, 0.35)
	var head := 0.0                          # the way its head wants to hang
	var grow := 1.0
	var shake := 0.0
	var up := 0.0
	var tip := 0.0                           # 1 = on tiptoe
	var hands := false
	var a := Kit.foot(0, 2, SPREAD, STRIDE, LIFT)
	var b := Kit.foot(1, 2, SPREAD, STRIDE, LIFT)
	a.y *= 0.7                               # (short legs: up and down the court they are seen shorter still)
	b.y *= 0.7
	var step := Kit.gait(2.2, 0.03)
	# wringing its hands: they go round each other, in fits
	var wr := Kit.t * 8.5 + 1.6 * sin(Kit.t * 1.7 + Kit.phase)
	var ha := Vector2(5.0 + 3.2 * cos(wr), -18.6 + 2.2 * sin(wr))
	var hb := Vector2(6.0 - 3.2 * cos(wr), -17.4 - 2.2 * sin(wr))
	var dark := acting and (state == &"burnt" or (state == &"idle" and G.t < rest_until))
	if acting and state == &"flicker":
		# lit, dull, nothing, lit, dull: five beats, the last one long and thin: it is off
		var n := int(st / FLICKER * 5.0)
		if n == 2:
			return
		if n == 0 or n == 3:
			art = A_LIT
			give = -2.4 - 0.8 * float(n)
			tip = 0.6
			ha = Vector2(-13.0, -27.0)
			hb = Vector2(14.0, -29.0)
			_l_ax.v -= 200.0 * dt * 60.0
			shake = 1.2
			head = 0.1 if n == 0 else -0.12
		else:
			# it takes its head in its hands
			ha = Vector2(-13.0, -40.0)
			hb = Vector2(18.0, -40.0)
			give = 3.0
			head = 0.12
			shake = 0.6
		if n >= 4:
			var u := clampf((st / FLICKER * 5.0 - 4.0) * 1.1, 0.0, 1.0)
			u *= u
			Kit.sq *= Vector2(1.0 - 0.7 * u, 1.0 + 0.16 * u)
			ha = Vector2(-3.0, -14.0)
			hb = Vector2(4.0, -14.0)
	elif acting and state == &"glow":
		var w := clampf(st / maxf(GLOW * windup_mul(), 0.45), 0.0, 1.0)
		var out := smoothstep(0.26, 0.82, w)
		var hush := smoothstep(0.88, 0.95, w)
		art = A_LIT
		f = 1 if w > 0.52 or (w > 0.2 and w < 0.27) or (w > 0.36 and w < 0.44) else 0
		give = lerpf(5.2, -2.6, out) * smoothstep(0.0, 0.12, w) + 1.8 * hush
		grow = lerpf(0.93, 1.13, out) - 0.06 * hush
		tip = out
		shake = lerpf(0.5, 2.4, w * w) * (1.0 - hush)
		# hugging itself, then the arms are pushed out and up
		ha = Vector2(8.0, -20.0).lerp(Vector2(-19.0, -30.0), out)
		hb = Vector2(-7.0, -19.0).lerp(Vector2(20.0, -30.0), out)
		head = 0.1 * (1.0 - out)
		if f == 1 and w < 0.5:
			give -= 1.6
	elif acting and state == &"flash":
		var u := clampf(st / FLASH, 0.0, 1.0)
		art = A_LIT
		f = 1
		grow = 1.2 - 0.06 * u
		give = -4.0
		up = 8.0 * sqrt(u)
		tip = 1.0
		ha = Vector2(-22.0, -39.0)
		hb = Vector2(23.0, -39.0)
		a = Vector2(-13.0, 0.0)
		b = Vector2(13.0, 0.0)
	elif dark or (stagger_t > 0.0 and G.t < rest_until and live) or (stun_t > 0.0 and live):
		art = A_DARK
		f = int(G.t * 3.4 + Kit.phase) % 2
		_dark_at = G.t
		var s := BURNT - (rest_until - G.t)              # since it went out
		if stun_t > 0.0:
			# its head rolls round on its neck
			var w := G.t * 5.0 + Kit.phase
			head = 0.3 * cos(w)
			give = 1.6 + 1.2 * sin(w)
			lean += 0.07 * cos(w - 1.0)
			Kit.look = Vector2(cos(w * 1.7), sin(w * 1.7))
			ha = Vector2(-6.0 + 2.0 * cos(w - 1.6), -9.0)
			hb = Vector2(8.0 + 2.0 * cos(w - 1.6), -9.0)
		elif s < 0.3 and acting:
			# down it comes: all the strings are cut
			give = 7.5
			head = 0.36
			up = 8.0 * (1.0 - smoothstep(0.0, 0.09, s))
			grow = lerpf(1.14, 1.0, smoothstep(0.0, 0.09, s))
			ha = Vector2(-4.0, -12.0)
			hb = Vector2(12.0, -12.0)
		else:
			# where is everybody? one hand feels ahead, holds, pats; then the other
			var w := fposmod((G.t + Kit.phase) * 1.15, 2.0)
			var far := _bump(w, 0.0, 1.05)
			var fbr := _bump(w, 1.0, 2.05)
			ha = Vector2(15.0 + 11.0 * far, -26.0 - 5.0 * far + 2.6 * sin(G.t * 21.0) * smoothstep(0.5, 0.8, far))
			hb = Vector2(15.0 + 11.0 * fbr, -17.0 - 6.0 * fbr + 2.6 * sin(G.t * 21.0) * smoothstep(0.5, 0.8, fbr))
			hands = maxf(far, fbr) > 0.8            # (it spreads its fingers where it feels for something)
			head = -0.1 + 0.2 * smoothstep(0.2, 0.8, far) - 0.06 * fbr      # (it listens to one side and the other)
			lean += 0.1
			give = 1.2
	elif live and stagger_t > 0.0:
		ha = Vector2(17.0, -33.0)
		hb = Vector2(-13.0, -30.0)
		give = 1.0
	elif acting:
		var woke := G.t - _dark_at
		if woke < 0.42:
			# it has light again: it shakes the soot off
			var s := 1.0 - smoothstep(0.2, 0.42, woke)
			head = sin(woke * TAU * 7.5) * 0.3 * s
			ha = Vector2(-12.0, -21.0)
			hb = Vector2(13.0, -21.0)
			give = 2.0 * s
		else:
			var every := 2.3 + 0.27 * float(seed_id % 6)
			var h := G.t + Kit.phase * 4.0
			var what := (int(h / every) + seed_id) & 1
			h = fposmod(h, every)
			if what == 0 and h < 0.7:
				# knock, knock
				var k := _bump(h, 0.16, 0.3) + _bump(h, 0.32, 0.46)
				hb = Vector2(21.0 - 4.5 * k, -43.0)
				ha = Vector2(4.0, -17.0)
				head = 0.12 - 0.13 * k
				Kit.look = Vector2(0.8, -0.8)
			elif what == 1 and h < 0.6:
				# was there somebody?
				var u := smoothstep(0.0, 0.08, h) * (1.0 - smoothstep(0.5, 0.6, h))
				Kit.look = Vector2(-1.0, 0.1)
				head = -0.17 * u
				give = -1.5 * u
				ha = Vector2(2.0, -21.0)
				hb = Vector2(6.0, -20.0)
	# ---- what comes late
	if live:
		head -= clampf(mo.vel.x * Kit.side * 0.0016, -0.2, 0.2)
	give = _l_give.to(give, dt)
	lean = _l_lean.to(lean + 0.05 * g, dt)
	var h2 := _l_head.to(head, dt)
	var nod := _l_nod.to(give - step.x, dt)
	ha = Vector2(_l_ax.to(ha.x, dt), _l_ay.to(ha.y, dt))
	hb = Vector2(_l_bx.to(hb.x, dt), _l_by.to(hb.y, dt))
	# ---- the body: feet, hip, neck, one over the other
	var s := Kit.sq
	var ln_ := lean + Kit.tilt
	var bx := sin(st * 74.0) * shake + (a.x + b.x) * 0.12
	var lift := step.x - give + up + 2.0 * tip
	var hip := Vector2(bx + ln_ * HIP, -(HIP + lift) * s.y)
	var top := Vector2(bx * 1.2 + ln_ * NECK, -NECK * s.y + nod * 1.15 - up - 2.0 * tip)
	var ga := a - Vector2(0.0, up * 0.7)
	var gb := b - Vector2(0.0, up * 0.7)
	_leg(top + Vector2(0.0, -2.0), hip, ga, tip)
	_leg(hip, hip, gb, tip)
	ha = Vector2(ha.x * s.x + hip.x, ha.y * s.y - lift)
	hb = Vector2(hb.x * s.x + hip.x, hb.y * s.y - lift)
	var over := art == A_BODY and minf(ha.y, hb.y) < top.y - 6.0          # (a hand on its glass is in front of it)
	if not over and Kit.sq.x > 0.45:         # (drawn out thin, they lie on it)
		_arms(top + Vector2(0.0, 1.0), ha, hb)
	if hands:
		# the hand that reaches spreads its fingers
		var h := ha if ha.x > hb.x else hb
		Kit.free = true
		Kit.prop(self, A_HAND, 0, 0, h, Mx.dir(clampf((h.y - top.y) * 0.03, -0.5, 0.5)))
		Kit.free = false
	Kit.pic(self, art, f, Kit.boil(3) if art == A_BODY else 0, top, Vector2(grow, grow), 0.0, h2 + step.y)
	if over:
		_arms(top + Vector2(0.0, 1.0), ha, hb)
	if art == A_DARK:
		Kit.eyes_on(self, 4.6, -22.4, 11.0, 4.5, Kit.Eye.LIGHT, Kit.CALM)     # (dark ones would not show)
	elif art == A_LIT:
		Kit.eyes_on(self, 4.8, -23.0 - 2.6 * float(f), 11.2, 4.7, Kit.Eye.WIDE, Kit.OUCH if f == 1 else Kit.CALM)
	else:
		Kit.eyes_on(self, 4.6, -22.4, 11.0, 4.5, Kit.Eye.BALL)


## A leg, in one line with what is above the hip.
func _leg(from: Vector2, hip: Vector2, foot: Vector2, tip: float) -> void:
	var n := 0
	if from != hip:
		_pl[0] = from
		n = 1
	_pl[n] = hip
	_pl[n + 1] = (hip + foot) * 0.5 + Vector2(1.0 + Kit.knee(hip, foot, HIP + 2.0), 0.0)
	_pl[n + 2] = foot
	Ink.path(self, _pl, Kit.lw, Kit.line, -1.0, n + 3, false)
	var toe := foot + Vector2(4.5 * (1.0 - 0.5 * tip), 0.0)
	Ink.disc(self, foot, Kit.lw * 0.5, Kit.line)
	Ink.seg(self, foot, toe, Kit.lw, Kit.line)
	Ink.disc(self, toe, Kit.lw * 0.5, Kit.line)


## Both arms in one line, from hand to hand behind the screw; an elbow hangs out as far as its arm is too long.
func _arms(sh: Vector2, ha: Vector2, hb: Vector2) -> void:
	for i in 2:
		var h := ha if i == 0 else hb
		var way := -1.0 if (i == 0 and h.x < sh.x + 8.0) or h.x < sh.x - 2.0 else 1.0
		var slack := maxf(0.0, 25.0 - sh.distance_to(h))
		_pl[i * 5] = h
		_pl[1 + i * 3] = (sh + h) * 0.5 + Vector2(way * slack * 0.2, slack * 0.1)
		_pl[2 + i] = sh + Vector2(-1.2 if i == 0 else 1.2, 0.0)
	Ink.path(self, _pl, LIMB, Kit.line, -1.0, 6)


func _fx_leave() -> void:
	G.fx.ring(position + Vector2(0.0, -42.0), 26.0, 3.0, 0.16, Pal.ENEMY, 3.0, 1.0)
	G.fx.foe_dust(position, 3)


func _fx_come() -> void:
	pop_squash(0.7, 1.3)
	G.fx.ring(position + Vector2(0.0, -42.0), 5.0, 34.0, 0.16, Pal.ENEMY, 3.0, 1.0)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_gone", &"_born", &"_way"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at"]          # moments
const KEPT_P: Array[StringName] = [&"_to"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
