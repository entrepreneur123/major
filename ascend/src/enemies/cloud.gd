extends Enemy
## 심술구름 (cloud) — round 17, "keep going the way you go". A small cloud in a sulk that hangs low over the floor.
##
## Loop: drifts to its distance from the hero, slowly, and off its ranged friends' lines
##   STORM   it blows itself up and throws three thunderbolts, GAP 0.45 s apart. Each has a warning circle (r 46) put down where
##           the hero stands AT THAT MOMENT, WARN 0.7 s before the bolt: who walks on in one way is never hit, who turns
##           back walks into the one before,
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
	super.tick(dt)
	if dead or state == &"spawn" or arrival == &"drop":
		return
	var want := LIFT + sin(G.t * 2.1 + float(seed_id % 63) * 0.1) * 4.0
	if stun_t > 0.0 or _spent():
		want = LIFT_WRUNG
	elif state == &"storm":
		want = LIFT_STORM
	_lift = lerpf(_lift, want, 1.0 - exp(-8.0 * dt))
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
			if G.t >= _cd_until and world.on_screen(position, 24.0) and dist_to_player() <= R_MAX + 60.0 and want_token(true):
				_bolts = 0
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
	return Mx.clamp_to_rect(world.player.position, Cfg.ARENA, Cfg.ARENA_PAD)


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
	if h.src == &"dot":
		return
	_bit = (_bit + 1) % BITS
	_bit_at[_bit] = G.t
	var d := h.dir if h.dir != Vector2.ZERO else position - h.origin
	_bit_way[_bit] = d.normalized().rotated((float((seed_id + _bit * 5) % 7) - 3.0) * 0.16) if d.length_squared() > 0.01 else Vector2.UP


# ======== LOOK ========
# Three drawings (tools/fx/foes/f_cloud.py): sulking, blown up, wrung out. The brows and the lip are part of them; the eyes under
# the brows follow the hero. It hangs a little behind its own way, jerks at every bolt and is thinner after each; wrung out it
# swings and drips. What a blow knocks loose flies on for a moment as a puff.

static var A_BODY := Brush.art(&"foes", &"cloud")
static var A_PUFFED := Brush.art(&"foes", &"cloud_puffed")
static var A_WRUNG := Brush.art(&"foes", &"cloud_wrung")
static var A_BOLT := Brush.art(&"foes", &"cloud_bolt")
static var A_BIT := Brush.art(&"foes", &"cloud_bit")
const BOLT_K := 1.65             # the bolt's drawing is 104 px tall: it comes from this many times higher
const BOLT_T := 0.13
const BITS := 3
const BIT_T := 0.42
const SWELL := 0.22              # it is blown up in this long

var _bit: int = 0
var _bit_at := PackedFloat32Array([-9.0, -9.0, -9.0])
var _bit_way := PackedVector2Array([Vector2.UP, Vector2.UP, Vector2.UP])


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var sway := sin(G.t * 1.7 + Kit.phase)
	var act := Kit.breathe(0.035, 2.2)
	var lean := Kit.recoil(self, 0.3) + sway * 0.05
	var m := Kit.CALM if Kit.mood == Kit.ANGRY else Kit.AUTO          # (its brows are drawn: no second pair)
	if live and _spent():
		var t := G.t - _wrung_from
		act = Kit.stretch(0.26 * Kit.spring(t, 3.2, 5.0) + 0.05 * sin(t * 8.0))
		var turn := 0.2 * Kit.spring(t, 1.8, 2.6) + sway * 0.06
		Kit.pic(self, A_WRUNG, 0, Kit.boil(2, 5.0), Vector2.ZERO, act, lean, turn)
		Kit.eyes_on(self, 5.0, -34.0, 14.0, 3.5, Kit.Eye.SLEEPY, m)
		if not Kit.solid:
			var tip := Kit.on(-6.0, 7.0)
			for i in 2:
				var u := fposmod(t * 1.9 + 0.5 * float(i), 1.0)
				if tip.y + 40.0 * u * u < _lift:
					Kit.prop(self, A_BIT, 2, 0, tip + Vector2(float(i) * 5.0 - 2.0, 40.0 * u * u), Vector2.RIGHT, 0.7)
	elif live and state == &"storm":
		var g := Mx.ease(Mx.E.OUT_BACK, clampf(st / SWELL, 0.0, 1.0))
		var k := (0.74 + 0.26 * g) * (1.0 - 0.07 * float(_fired))
		var hit := clampf(1.0 - (G.t - _kick_at) / 0.16, 0.0, 1.0)
		act = Vector2(k, k) * Kit.stretch(-0.2 * hit)
		var shiver := Vector2(sin(G.t * 61.0), sin(G.t * 47.0)) * 1.3
		Kit.pic(self, A_PUFFED, 0, 0, shiver, act, lean)
		Kit.eyes_on(self, 9.0, -28.0, 21.0, 4.8, Kit.Eye.BALL, m)
	else:
		if live and state == &"fill":
			var u := clampf(st / FILL, 0.0, 1.0)
			act *= Vector2(0.72 + 0.28 * u, 0.72 + 0.28 * u) * Kit.stretch(0.16 * sin(u * PI))
		Kit.pic(self, A_BODY, 0, Kit.boil(3, 3.0), Vector2.ZERO, act, lean)
		Kit.eyes_on(self, 11.0, -22.4, 17.5, 4.5, Kit.Eye.SLEEPY, m)
	if live and not Kit.solid:
		for i in BITS:
			var u := (G.t - _bit_at[i]) / BIT_T
			if u >= 0.0 and u < 1.0:
				var w := _bit_way[i] * (22.0 + 44.0 * (1.0 - (1.0 - u) * (1.0 - u)))
				Kit.prop(self, A_BIT, 0 if u < 0.55 else 1, 0, Vector2(w.x * float(facing), w.y - 22.0 - 10.0 * u), Vector2.RIGHT, 1.1 - 0.45 * u)


func _fx_bolt(at: Vector2) -> void:
	var left := _fired % 2 == 0
	G.fx.play(A_BOLT, at, Vector2.LEFT if left else Vector2.RIGHT, Kit.PIC * BOLT_K, BOLT_T, {"col": Pal.DANGER, "flip": left, "hand": 0})
	G.fx.ring(at, 12.0, HIT_R + 6.0, 0.16, Pal.DARK, 4.0)
	G.fx.dust(at, 4, 120.0)
	G.fx.shake(0.12)
