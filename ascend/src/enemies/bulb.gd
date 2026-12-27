extends Enemy
## 깜빡전구 (bulb) — "now you see it". A light bulb with a stick man's body, worried sick. Tests: WATCH THE FLOOR, not the enemy.
##
## Loop: paces round the hero wringing its hands
##   FLICKER  0.42 s: its light stutters (it can still be hit, and a hit stops it),
##   GONE     0.34 s: nothing of it is there, it cannot be hit,
##   GLOW     it stands somewhere else beside the hero, 88-165 px from him, and its glass fills with light: a circle r 115
##            round itself for 0.7 s — walk out of it,
##   FLASH    a drawn star, two frames (never the whole screen),
##   BURNT    1.5 s: the glass is black and it feels its way with its hands. This is when you hit it.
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
		position = Mx.clamp_to_rect(position + side * move_speed() * 0.4 * dt, Cfg.ARENA, Cfg.ARENA_PAD)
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
	var ahead := pp + (world.player.vel * (0.35 * smart())).limit_length(60.0)     # a little to where he is walking
	var a0 := G.rng.randf() * TAU
	var low := maxf(Cfg.FIELD.end.y - 14.0, pp.y + 20.0)         # not under the buttons, unless he stands there himself
	for i in TRIES:
		var at := ahead + Mx.dir(a0 + float(i) * 2.4) * lerpf(NEAR + 12.0, FAR, G.rng.randf())
		at = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD + WALL)
		at.y = maxf(at.y, minf(head_line(), pp.y))
		var d := at.distance_to(pp)
		if d < NEAR or d > FAR + 30.0 or at.y > low or _taken(at):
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
	G.fx.play(A_FLASH, position + Vector2(0.0, -8.0), Vector2.RIGHT, R * 1.1, 0.07, {"under": true, "squash": 0.92})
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
# The body is a picture (tools/fx/foes/f_bulb.py); its thin legs are the game's. The glass tells everything:
#   idle / flicker   grey, the worried face; flickering it is lit, grey and not there in turns
#   glow             white, stiff as a poker, the rays grow and it trembles harder
#   burnt            black, a curl of smoke, hands out in front

static var A_BODY := Brush.art(&"foes", &"bulb")
static var A_LIT := Brush.art(&"foes", &"bulb_lit")
static var A_DARK := Brush.art(&"foes", &"bulb_dark")
static var A_FLASH := Brush.art(&"foes", &"bulb_flash")
const FEET := 5.0                # the drawing stands on legs this much shorter than its page says


func _draw() -> void:
	if _gone and not preview and dying_t < 0.0:
		return                       # nothing of it: no bar, no crown, no mark
	super._draw()


func draw_body() -> void:
	if _gone and not preview and dying_t < 0.0:
		return
	Kit.begin(self)
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	var act := Kit.breathe(0.03, 5.2)
	var lean := Kit.recoil(self, 0.35)
	var base := Vector2(0.0, FEET)
	var art := A_BODY
	var f := 0
	var sw := sin(_step) * 6.5
	var knees := 2.5
	var dark := acting and (state == &"burnt" or (state == &"idle" and G.t < rest_until))
	if acting and state == &"flicker":
		# lit, dull, nothing, lit, dull — five beats, the last one long and thin: it is off
		var b := int(st / FLICKER * 5.0)
		if b == 2:
			return
		if b == 0 or b == 3:
			art = A_LIT
		act = Kit.stretch(0.1 * float(b) / 4.0)
	elif acting and state == &"glow":
		var w := clampf(st / maxf(GLOW * windup_mul(), 0.45), 0.0, 1.0)
		art = A_LIT
		f = 1 if w > 0.55 or int(st * 12.0) % 3 == 0 else 0
		base.x += sin(st * 70.0) * lerpf(0.5, 2.2, w)
		act = Kit.stretch(0.03 + 0.09 * w)
		sw = 0.0
		knees = 0.0
	elif acting and state == &"flash":
		art = A_LIT
		f = 1
		act = Kit.stretch(0.16)
		sw = 0.0
	elif dark or (stagger_t > 0.0 and G.t < rest_until and dying_t < 0.0) or (stun_t > 0.0 and dying_t < 0.0):
		art = A_DARK
		f = int(G.t * 3.4 + Kit.phase) % 2
		lean += 0.1 + 0.05 * sin(G.t * 3.1 + Kit.phase)
	elif acting:
		lean += 0.05 * sin(G.t * 2.3 + Kit.phase)
	var hip := Vector2(base.x, base.y - 16.6)
	Kit.leg(self, hip, Vector2(-5.5 - sw, 0.0), 4.5, knees)
	Kit.leg(self, hip, Vector2(5.5 + sw, 0.0), 4.5, knees)
	Kit.pic(self, art, f, Kit.boil(3) if art == A_BODY else 0, base, act, lean)
	if art == A_DARK:
		Kit.eyes_on(self, 4.6, -53.4, 11.0, 4.5, Kit.Eye.WIDE, Kit.AUTO if stun_t > 0.0 or Kit.hurt else Kit.CALM)
	elif art == A_LIT:
		var y := -54.0 - 2.6 * float(f)
		Kit.eyes_on(self, 4.8, y, 11.2, 4.7, Kit.Eye.WIDE, Kit.OUCH if f == 1 else Kit.CALM)
	else:
		Kit.eyes_on(self, 4.6, -53.4, 11.0, 4.5, Kit.Eye.BALL)


func _fx_leave() -> void:
	G.fx.ring(position + Vector2(0.0, -42.0), 26.0, 3.0, 0.16, Pal.DARK, 3.0, 1.0)
	G.fx.dust(position, 3)


func _fx_come() -> void:
	pop_squash(0.7, 1.3)
	G.fx.ring(position + Vector2(0.0, -42.0), 5.0, 34.0, 0.16, Pal.DARK, 3.0, 1.0)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_born", &"_way"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
