extends Enemy
## 먹통문어 (squid) — round 19, "the floor gets smaller". An octopus whose head is a bottle of ink.
##
## Loop: shuffles to its distance from the hero on arms that are too short for it
##   SWELL   0.5 s: its head fills with ink, red at the last,
##   SPIT    a mouthful in a high arc at the hero. The circle where it lands (r 62) is on the floor for as long as it flies;
##           where it lands a red puddle stays for 4 s and bites a little whoever stands in it (World.hazard_pool).
##           Every second time two mouthfuls: one on him and one a step ahead of the way he walks. A hero who runs gets the first
##           where he will be as it lands (from heat 4 on more and more often, Enemy.ahead) and the second where he was,
##   EMPTY   1.2 s: the head hangs down like a wet sock. The moment to hit it,
##   then it draws itself up again.
## Never more ink than COVER of the court lies about (all of them together): then it spits one, or waits. Every mouthful asks
## the director's law at the moment it is spat. The ink in the air is not knocked out of it by a blow (it has left the mouth),
## but dies with it, and its puddles dry up at once.

const R_MIN := 210.0
const R_MAX := 430.0
const MAX_DX := 250.0
const SWELL := 0.5
const FLIGHT := 0.9
const APEX := 150.0
const POOL_R := 62.0
const POOL_T := 4.0
const POOL_BITE := 0.35          # one bite of a puddle, as a share of its damage
const COVER := 0.16              # share of the court that may lie under ink
const AHEAD := 118.0             # the second mouthful is this far ahead of him
const KNOCK := 26.0
const SPIT := 0.22
const EMPTY := 1.2
const FILL := 0.35
const COOLDOWN := 2.8            # x Tune.tempo
const RETRY := 0.15
const RETRIES := 4
const DRY := 0.6                 # its puddles are gone this long after its death

var _cd_until: float = 0.0
var _round: int = 0              # how often it has spat
var _tries: int = 0
var _spit_at: float = -9.0
var _empty_from: float = -9.0    # on the clock: a flinch must not end its weak moment
var _empty_until: float = -9.0
var _air: Array = []             # mouthfuls on their way: [Telegraph, Projectile]
var _pools: Array[Dictionary] = []


func setup() -> void:
	radius = 24.0
	body_h = 58.0
	poise = true
	_round = seed_id % 2
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.7 + float(seed_id % 9) * 0.16


func tick(dt: float) -> void:
	super.tick(dt)
	if not _air.is_empty():
		_watch_air()


func think(dt: float) -> void:
	match state:
		&"idle":
			if _drained():
				set_state(&"empty")
				return
			if world.player.dead:
				return
			if G.t >= _cd_until and world.on_screen(position, 24.0) and dist_to_player() <= R_MAX + 60.0 and _room() >= 1 and want_token(true):
				_tries = 0
				# poise: like any specialist's wind-up, it is not flinched away
				armor_until = maxf(armor_until, G.t + SWELL * windup_mul() + 0.05)
				flash = 0.08
				set_state(&"swell")
				Sfx.play(&"card_in", 0.5, 0.6)
				return
			var from := position
			keep_range(dt, R_MIN, R_MAX, 1.0, MAX_DX)
			spread_lane(dt)
			var px := position.distance_to(from)
			if px < 0.2:
				# at its distance: a step to this side, a step to that
				var side := 1.0 if sin(G.t * 1.3 + float(seed_id % 63) * 0.1) > 0.0 else -1.0
				go(Vector2(side * move_speed() * 0.5, 0.0), dt)
				position = leashed(Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD + 20.0))
				px = position.distance_to(from)
			intent = &"lane" if px > 0.05 else &"wait"
		&"swell":
			face_player()
			if world.player.dead:
				release_token()
				set_state(&"idle")
			elif st >= SWELL * windup_mul() + RETRY * float(_tries):
				_spit()
		&"spit":
			if st >= SPIT:
				set_state(&"empty")
		&"empty":
			if not _drained():
				set_state(&"fill")
		&"fill":
			if st >= FILL:
				set_state(&"idle")


## The first mouthful as it will be, if he stays where he is.
func plan(c: Telegraph) -> bool:
	c.pos = _spot(0, SWELL * windup_mul() + FLIGHT)
	c.r = POOL_R
	c.dur = SWELL * windup_mul() + FLIGHT
	c.owner = null
	return true


func plan_rest(also: Array[Telegraph]) -> void:
	if _two():
		var t := Telegraph.new()
		t.pos = _spot(1, SWELL * windup_mul() + FLIGHT)
		t.r = POOL_R
		t.dur = SWELL * windup_mul() + FLIGHT
		also.append(t)


func _two() -> bool:
	return _round % 2 == 1 and _room() >= 2


## Where mouthful `i` is meant to land `sec` seconds from now: on the hero, and a step ahead of him (beside him if he stands). One who
## runs: where he will be, and where he is now.
func _spot(i: int, sec: float) -> Vector2:
	var p := world.player
	var at := p.position
	if on_the_run() and ahead():
		at = world.hero_at(sec if i == 0 else 0.0)
	elif i > 0:
		var way := p.vel.normalized() if p.vel.length() > 40.0 else Vector2(1.0 if seed_id % 2 == 0 else -1.0, 0.0)
		at += way * AHEAD
		if not Cfg.ARENA.grow(-Cfg.ARENA_PAD).has_point(at):
			at = p.position - way * AHEAD
	return Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD)


## How many more puddles may lie on the court (what is still in the air, his friends' too, counts as lying there).
func _room() -> int:
	var wet := 0.0
	for t in world.telegraphs:
		if not t.fired and not t.cancelled and t.owner != null and is_instance_valid(t.owner) and t.owner.kind == kind:
			wet += t.r * t.r
	for pool in world.pools:
		wet += float(pool.r) * float(pool.r)
	return int((Cfg.ARENA.get_area() * COVER / PI - wet) / (POOL_R * POOL_R))


func _spit() -> void:
	var at := _spot(0, FLIGHT)
	if _room() < 1 or not world.fair_circle(at, POOL_R, FLIGHT):
		# it would shut him in, or his friends have used up the floor: hold it a moment, and swallow it if it gets no better
		_tries += 1
		if _tries > RETRIES:
			release_token()
			_cd_until = G.t + 1.0
			set_state(&"fill")
		return
	_throw(at, FLIGHT)
	if _two():
		var next := _spot(1, FLIGHT)
		if world.fair_circle(next, POOL_R, FLIGHT + 0.12):
			_throw(next, FLIGHT + 0.12)
	_round += 1
	release_token()
	last_atk_at = G.t
	_spit_at = G.t
	_empty_from = G.t + SPIT
	_empty_until = _empty_from + EMPTY
	_cd_until = _empty_until + FILL + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
	set_state(&"spit")
	pop_squash(1.12, 0.9)
	Sfx.play(&"enemy_shot", 0.7, 0.6)


## One mouthful: the circle on the floor is the attack, the picture in the air only shows where it comes from.
func _throw(at: Vector2, sec: float) -> void:
	var tele := world.hazard_circle(at, POOL_R, sec, dmg, {"by": kind, "knock": KNOCK, "quiet": true, "then": func(_landed: bool) -> void: _landed_at(at)})
	tele.owner = self                # its mark, and who the blow came from; a flinch does not take it back (it is not in `telegraphs`)
	var from := position + Vector2(44.0 * float(facing), 0.0) * draw_scale
	if not _blob_look.is_valid():
		_blob_look = _look_of_blob()
	var pr := world.shoot({"team": 1, "pos": from, "radius": 11.0, "amount": 0.0, "lob": {"to": at, "dur": sec, "h": APEX}, "draw_fn": _blob_look})
	_air.append([tele, pr])
	G.fx.sparks(from + Vector2(0.0, -MOUTH * draw_scale), Vector2(0.4 * float(facing), -1.0), 5, Pal.DANGER, 330.0, 0.6, 0.2, 4.0)


## It lands: the puddle lies where the circle was.
func _landed_at(at: Vector2) -> void:
	if dead:
		return
	for i in range(_pools.size() - 1, -1, -1):
		if G.t >= float(_pools[i].until):
			_pools.remove_at(i)
	_pools.append(world.hazard_pool(at, POOL_R, POOL_T, dmg * POOL_BITE))
	G.fx.ink_burst(at + Vector2(0.0, -6.0), 7, Pal.DANGER, 250.0, 6.0, 0.3)
	Sfx.play(&"hit_shot", 0.5, 0.6)


func warning() -> bool:
	return super() or not _air.is_empty()


## A circle and what falls on it are one thing: if something takes the ink out of the air, its circle goes too.
func _watch_air() -> void:
	for i in range(_air.size() - 1, -1, -1):
		var tele: Telegraph = _air[i][0]
		if tele.fired or tele.cancelled:
			_air.remove_at(i)
		elif tele.dur - tele.t > 0.1 and not _flying(_air[i][1]):
			tele.cancel()
			_air.remove_at(i)


static func _flying(pr: Variant) -> bool:
	return is_instance_valid(pr) and not (pr as Projectile).dead


func _drained() -> bool:
	return G.t < _empty_until and not dead


func stun(sec: float) -> void:
	var was := state
	super.stun(sec)
	if was == &"swell" and state != &"swell":
		armor_until = minf(armor_until, G.t)
		_cd_until = G.t + tempo(COOLDOWN) * 0.5


## Nothing of it stays behind: the ink in the air is gone, the puddles dry up.
func on_death(_h: Hit) -> void:
	for pair: Array in _air:
		var tele: Telegraph = pair[0]
		if tele.fired or tele.cancelled:
			continue
		tele.cancel()
		if _flying(pair[1]):
			var pr: Projectile = pair[1]
			G.fx.ink_burst(pr.position - Vector2(0.0, pr.height), 4, Pal.DANGER, 180.0, 5.0, 0.25)
			pr.dead = true
	_air.clear()
	for pool in _pools:
		pool.until = minf(float(pool.until), G.t + DRY)
	_pools.clear()


# ======== LOOK ========
# The arms and the head are two drawings (tools/fx/foes/f_squid.py), for they never do the same thing. It CREEPS: an arm feels its way
# ahead and holds on, then the whole of it is hauled after in one pull while the hind arms are drawn out long; between two pulls it
# lies still on the floor. The head is a bag of water on top: left behind by every pull, thrown forward when it ends, a wobble
# after every blow. It gulps itself full in three gulps, spits, falls over backwards like a wet sock and pumps itself up again.

static var A_ARMS := Brush.art(&"foes", &"squid_arms")
static var A_BODY := Brush.art(&"foes", &"squid")
static var A_FULL := Brush.art(&"foes", &"squid_full")
static var A_SPIT := Brush.art(&"foes", &"squid_spit")
static var A_EMPTY := Brush.art(&"foes", &"squid_empty")
static var A_BLOB := Brush.art(&"foes", &"squid_blob")
const MOUTH := 46.0              # how high the mouth is when it spits
const PULL := 30.0               # px it gets on with one pull of its arms ...
const HOLD := 0.85               # ... and how still it lies between two (1 = quite still)
enum Arms { STAND, REACH, HAUL, DRAWN, LIMP }
static var _blob_look: Callable = Callable()

var _way: float = 1.0            # the side of the screen it creeps to: the arms point there, wherever it looks
var _px0: float = 0.0            # Gait.px where this creep began
var _fill_at: float = -9.0       # when it last pumped itself up ...
var _gulped: bool = false        # ... and whether it had only swallowed its mouthful (then it was full, not empty)


## Round as it is, it is never seen as thin as a card while it turns.
func face_w() -> float:
	var w := super.face_w()
	return signf(w) * lerpf(0.5, 1.0, absf(w))


func draw_body() -> void:
	Kit.begin(self)
	if dying_t >= 0.0 or preview:
		_arms(Arms.STAND)
		Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), Vector2.ZERO, Kit.breathe(0.045, 2.7))
		Kit.eyes_on(self, 1.0, -36.5, 35.0, 6.2, Kit.Eye.BALL)
		return
	if state == &"swell":
		_draw_swell()
	elif G.t < _empty_from and state == &"spit":
		_draw_spit(G.t - _spit_at)
	elif _drained():
		_draw_empty(G.t - _empty_from)
	else:
		_draw_idle()


## The arms, under everything: they keep their place on the floor whatever the body above them does (squashed, turning round).
func _arms(which: int, base: Vector2 = Vector2.ZERO, wide: float = 1.0) -> void:
	var keep := Vector2.ONE.lerp(Vector2.ONE / Kit.sq, 0.6)
	Kit.free = true              # (they change hands at once: a settled mirror would fold them through the middle)
	Kit.pic(self, A_ARMS, which, 0, base, Vector2(keep.x * wide * _way / face_w(), keep.y))
	Kit.free = false


## What a blow leaves in the bag of water: thrown the way it went, then three wobbles.
func _wobble() -> float:
	var s := G.t - hurt_until + HURT_LOOK
	if s < 0.0 or s > 0.9:
		return 0.0
	return hurt_dir.x * Kit.side * 0.2 * Kit.spring(s, 3.1, 4.6)


func _draw_idle() -> void:
	var lean := Kit.recoil(self, 0.3) + _wobble()
	var act := Vector2.ONE
	var base := Vector2.ZERO
	var which: int = Arms.STAND
	var g := mo.gait
	if stun_t > 0.0:
		# the arms give way and the head rolls round on them
		_arms(Arms.LIMP)
		var a := G.t * 3.4 + Kit.phase
		Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), Vector2.ZERO, Kit.stretch(-0.08 + 0.06 * sin(a)), lean + 0.24 * cos(a))
		Kit.eyes_on(self, 1.0, -36.5, 35.0, 6.2, Kit.Eye.BALL)
		return
	if absf(mo.dir.x) > 0.35 and g > 0.2 and signf(mo.dir.x) != _way:
		_way = signf(mo.dir.x)
		_px0 = mo.px             # another way: it begins with a new grip
	if g < 0.1:
		_px0 = mo.px
	else:
		# p = how far this pull is. The floor under it goes by evenly, so what is drawn runs behind and catches up: it lies still
		# round p = .1 and has twice its pace round p = .6
		var p := fposmod((mo.px - _px0) / PULL, 1.0)
		var w := TAU * (p - 0.1)
		var v := mo.dir * (-HOLD * PULL / TAU * g * sin(w) / draw_scale)
		var up := (0.5 - 0.5 * cos(w)) * g
		base = Vector2(v.x / face_w(), v.y - 2.4 * up)
		lean -= _way * Kit.side * 0.17 * g * sin(w - 0.8)
		act = Kit.stretch(0.1 * up - 0.06 * g)
		if g > 0.3:
			which = Arms.REACH if p < 0.3 or p > 0.92 else (Arms.HAUL if p < 0.55 else (Arms.DRAWN if p < 0.76 else Arms.STAND))
	if g < 0.3:
		act *= Kit.breathe(0.03, 2.1)
		# tired of waiting: it drums on the floor with an arm, twice
		var d := fposmod(G.t + Kit.phase * 3.0, 4.6 + 0.3 * float(seed_id % 7))
		if d < 0.44 and fposmod(d, 0.22) < 0.11:
			_way = Kit.side
			which = Arms.REACH
	var s := G.t - _fill_at
	if state == &"fill":
		_fill_at = G.t - st
		s = st
		if st < 0.02:
			_gulped = G.t - _empty_until > 0.3
	if s < 0.9:
		if _gulped:
			# swallowed again: the bag runs down to its own size
			var k := 1.0 + 0.32 * Kit.spring(s, 2.8, 6.0)
			act *= Vector2(k, k)
		elif s < SUCK:
			# the sock is pumped up from the neck: it stands up ...
			var u := s / SUCK
			_arms(Arms.LIMP)
			Kit.free = true          # (it lies on its side, the head stands: the one is not turned into the other)
			Kit.pic(self, A_EMPTY, 0, 0, Vector2.ZERO, Vector2(1.1 - 0.12 * u, 0.86 + 0.16 * u), lean, 0.6 * u * u)
			Kit.free = false
			Kit.eyes_on(self, 2.0, -25.0, 26.0, 5.2, Kit.Eye.SLEEPY, Kit.SHUT)
			return
		else:
			# ... is a head again, hangs over backwards, swings up past the middle and wobbles to rest
			var t := s - SUCK
			lean -= 0.44 * Kit.spring(t, 1.9, 5.2)
			act *= Kit.stretch(-0.26 * Kit.spring(t, 2.6, 6.5))
	_arms(which, base)
	Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), base, act, lean)
	_look_round(1.0, -36.5, 35.0, 6.2)


const SUCK := 0.12               # of FILL: so long it is still a sock

## Its eyes have never met: now and then one of them goes for a walk of its own while the other stays on the hero.
func _look_round(x: float, y: float, gap: float, r: float) -> void:
	var h := fposmod(G.t * 0.9 + Kit.phase * 5.0, 5.2)
	if h > 1.1 or Kit.mood != Kit.CALM or Kit.solid:
		Kit.eyes_on(self, x, y, gap, r, Kit.Eye.BALL)
		return
	var far := gap * (0.5 if seed_id % 2 == 0 else -0.5)
	Kit.eyes_on(self, x - far, y, 0.0, r, Kit.Eye.BALL)
	var hero := Kit.look
	Kit.look = hero.lerp(Vector2.from_angle(-PI * 0.5 - 4.4 * smoothstep(0.15, 0.95, h)) * 1.25, smoothstep(0.0, 0.15, h) * (1.0 - smoothstep(0.95, 1.1, h)))
	Kit.eyes_on(self, x + far, y, 0.0, r, Kit.Eye.BALL)
	Kit.look = hero


## Three gulps. Each is taken with a duck and leaves it a size bigger; then it is full, leans back and can hardly hold it.
func _draw_swell() -> void:
	var u := st / (SWELL * windup_mul())
	var n := mini(int(u * 3.0), 2)
	var f := minf(u * 3.0 - float(n), 1.0)
	var up := Mx.ease(Mx.E.OUT_BACK, clampf((f - 0.12) / 0.5, 0.0, 1.0))
	var duck := sin(clampf(f / 0.3, 0.0, 1.0) * PI) * 0.05
	var k := 1.0
	match n:
		0: k = lerpf(1.0, 0.85, smoothstep(0.0, 0.08, st)) + 0.13 * up
		1: k = 0.98 + 0.1 * up
		2: k = 0.95 + 0.08 * up
	var hot := smoothstep(0.55, 0.95, u)
	var shiver := Vector2(sin(G.t * 71.0) * 1.9 * hot * hot, 0.0)
	_arms(Arms.STAND, Vector2.ZERO, 1.0 + 0.07 * hot)
	Kit.pic(self, A_FULL, 0 if n < 2 else 1, 0, shiver, Vector2(k * (1.0 + duck), k * (1.0 - duck * 1.6)), -0.05 * minf(u, 1.0) - 0.13 * hot + _wobble(), 0.0,
			Kit.shade.lerp(Pal.DANGER, hot))
	var m := Kit.CALM if Kit.mood == Kit.ANGRY else Kit.AUTO
	if n < 2:
		Kit.eyes_on(self, 1.0, -43.0, 47.0, 6.8, Kit.Eye.WIDE, m)
	else:
		Kit.eyes_on(self, 1.0, -50.0, 58.0, 7.4, Kit.Eye.WIDE, m)


## Out with it: the whole head goes after the mouthful, is thrown back by it, and hangs there for a moment.
func _draw_spit(t: float) -> void:
	_arms(Arms.STAND, Vector2.ZERO, 1.0 + 0.1 * exp(-t * 20.0))
	Kit.free = true              # (a strike is there at once)
	var out := exp(-t * 30.0)
	var back := smoothstep(0.02, 0.09, t)
	Kit.pic(self, A_SPIT, 0, 0, Vector2(4.0 * out - 5.0 * back, 0.0), Vector2(1.0 + 0.1 * out - 0.06 * back, 1.0 - 0.05 * out + 0.07 * back), 0.24 * out - 0.2 * back)
	Kit.eyes_on(self, 5.0, -29.0, 28.0, 5.6, Kit.Eye.BALL, Kit.OUCH)
	Kit.free = false


## Nothing left: the head falls over backwards, slaps on the floor, and it lies there and pants.
func _draw_empty(t: float) -> void:
	var fall := absf(cos(t * TAU * 1.8)) * exp(-7.0 * t)
	var flat := Kit.spring(t - 0.14, 3.2, 6.0) if t > 0.14 else 0.0
	var pant := sin((t - 0.45) * TAU * 1.55)
	var lie := smoothstep(0.4, 0.6, t)
	var end := smoothstep(EMPTY - 0.18, EMPTY, t)
	_arms(Arms.LIMP if t > 0.06 else Arms.STAND)
	var act := Kit.stretch(-0.16 * flat + 0.075 * pant * lie * (1.0 - end) - 0.12 * end)
	Kit.pic(self, A_EMPTY, 0, 0, Vector2.ZERO, act, _wobble() - 0.045 * pant * lie, 0.6 * fall + 0.06 * maxf(0.0, sin((t - 0.6) * TAU * 1.55)) * lie * (1.0 - end))
	Kit.eyes_on(self, 2.0, -25.0, 26.0, 5.2, Kit.Eye.SLEEPY)


## One callable for every mouthful of every octopus (built in a static function, so it does not hold on to the first one).
static func _look_of_blob() -> Callable:
	return func(pr: Projectile) -> void:
		var u := clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
		var g := (pr.lob_to - pr.lob_from) / maxf(pr.lob_dur, 0.01)
		# (it leaves the mouth, not the floor: that much higher at first, nothing more of it where it lands)
		var nose := Vector2(g.x, g.y + (MOUTH - 4.0 * pr.lob_h * (1.0 - 2.0 * u)) / maxf(pr.lob_dur, 0.01)).normalized()
		Brush.put(pr, A_BLOB, int(pr.age * 12.0) & 1, 0, Vector2(0.0, -pr.height - MOUTH * (1.0 - u)), nose, Kit.PIC * (0.8 + 0.5 * sin(minf(u * 1.6, 1.0) * PI * 0.5)), Pal.DANGER, Brush.FOE)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_round"]
const KEPT_T: Array[StringName] = [&"_cd_until", &"_empty_from", &"_empty_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	if not _air.is_empty():                  # what it has spat is still in the air: it spits it again
		d.merge({"_round": _round - 1, "_cd_until": 0.0, "_empty_from": -9.0, "_empty_until": -9.0}, true)
	d["pools"] = _pools.map(func(q: Dictionary) -> int: return world.pools.find(q)).filter(func(i: int) -> bool: return i >= 0)
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	for i: int in d.get("pools", []):
		if i < world.pools.size():
			_pools.append(world.pools[i])


func mid_attack() -> bool:
	return super.mid_attack() or not _air.is_empty()
