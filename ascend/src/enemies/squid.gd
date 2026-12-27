extends Enemy
## 먹통문어 (squid) — round 19, "the floor gets smaller". An octopus whose head is a bottle of ink.
##
## Loop: shuffles to its distance from the hero on arms that are too short for it
##   SWELL   0.5 s: its head fills with ink, red at the last,
##   SPIT    a mouthful in a high arc at the hero. The circle where it lands (r 62) is on the floor for as long as it flies;
##           where it lands a red puddle stays for 4 s and bites a little whoever stands in it (World.hazard_pool).
##           Every second time two mouthfuls: one on him and one a step ahead of the way he walks,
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
var _step: float = 0.0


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
				position = leashed(Mx.clamp_to_rect(position + Vector2(side * move_speed() * 0.5 * dt, 0.0), Cfg.ARENA, Cfg.ARENA_PAD + 20.0))
				px = position.distance_to(from)
			_step += px * 0.09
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
	c.pos = _spot(0)
	c.r = POOL_R
	c.dur = SWELL * windup_mul() + FLIGHT
	c.owner = null
	return true


func plan_rest(also: Array[Telegraph]) -> void:
	if _two():
		var t := Telegraph.new()
		t.pos = _spot(1)
		t.r = POOL_R
		t.dur = SWELL * windup_mul() + FLIGHT
		also.append(t)


func _two() -> bool:
	return _round % 2 == 1 and _room() >= 2


## Where mouthful `i` is meant to land: on the hero, and a step ahead of him (beside him if he stands).
func _spot(i: int) -> Vector2:
	var p := world.player
	var at := p.position
	if i > 0:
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
	var at := _spot(0)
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
		var next := _spot(1)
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
	pop_squash(1.28, 0.76)
	Sfx.play(&"enemy_shot", 0.7, 0.6)


## One mouthful: the circle on the floor is the attack, the picture in the air only shows where it comes from.
func _throw(at: Vector2, sec: float) -> void:
	var tele := world.hazard_circle(at, POOL_R, sec, dmg, {"by": kind, "knock": KNOCK, "quiet": true, "then": func(_landed: bool) -> void: _landed_at(at)})
	tele.owner = self                # its mark, and who the blow came from; a flinch does not take it back (it is not in `telegraphs`)
	var from := position + Vector2(44.0 * float(facing), 0.0) * draw_scale
	if not _blob_look.is_valid():
		_blob_look = _look_of_blob()
	var pr := world.shoot({"team": 1, "pos": from, "radius": 11.0, "amount": 0.0, "lob": {"to": at, "dur": sec, "h": APEX}, "draw_fn": _blob_look})
	pr.z_index = 40                  # it flies over everybody's head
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
# Four drawings (tools/fx/foes/f_squid.py): the idle one in two steps of its shuffle, the head full, the spit, the wet sock. The eyes
# sit as far apart as the head allows and move out with it; the ink in the head turns red in the last moment before it is spat.

static var A_BODY := Brush.art(&"foes", &"squid")
static var A_FULL := Brush.art(&"foes", &"squid_full")
static var A_SPIT := Brush.art(&"foes", &"squid_spit")
static var A_EMPTY := Brush.art(&"foes", &"squid_empty")
static var A_BLOB := Brush.art(&"foes", &"squid_blob")
const MOUTH := 46.0              # how high the mouth is when it spits
static var _blob_look: Callable = Callable()


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var act := Kit.breathe(0.045, 2.7)
	var lean := Kit.recoil(self, 0.4)
	if live and state == &"swell":
		# it pumps: three gulps, each leaves it bigger
		var u := clampf(st / (SWELL * windup_mul()), 0.0, 1.0)
		var k := 0.72 + 0.28 * u + 0.05 * sin(u * TAU * 3.0)
		var hot := smoothstep(0.6, 0.95, u)
		var shiver := sin(G.t * 70.0) * 1.8 * hot
		Kit.pic(self, A_FULL, 0, 0, Vector2(shiver, 0.0), Vector2(k, k), -0.1 * u, 0.0, Kit.shade.lerp(Pal.DANGER, hot))
		Kit.eyes_on(self, 1.0, -50.0, 58.0, 7.4, Kit.Eye.WIDE, Kit.CALM if Kit.mood == Kit.ANGRY else Kit.AUTO)
		return
	if live and (state == &"spit" or _drained()):
		if G.t < _empty_from:
			Kit.pic(self, A_SPIT, 0, 0, Vector2.ZERO, Kit.stretch(-0.14 * Kit.spring(G.t - _spit_at, 5.0, 9.0)), 0.06)
			Kit.eyes_on(self, 5.0, -29.0, 28.0, 5.6, Kit.Eye.BALL, Kit.OUCH)
			return
		var t := G.t - _empty_from
		act = Kit.stretch(0.24 * Kit.spring(t, 2.6, 4.5) + 0.04 * sin(t * 7.0))
		Kit.pic(self, A_EMPTY, 0, 0, Vector2.ZERO, act, lean - 0.1 * Kit.spring(t, 1.9, 3.0))
		Kit.eyes_on(self, 2.0, -25.0, 26.0, 5.2, Kit.Eye.SLEEPY)
		return
	var bob := 0.0
	if live and state == &"fill":
		act *= Kit.stretch(-0.34 * (1.0 - Mx.ease(Mx.E.OUT_BACK, clampf(st / FILL, 0.0, 1.0))))
	elif live:
		# the head wobbles after every step
		bob = sin(_step * PI * 2.0)
		act *= Kit.stretch(0.035 * bob)
		lean += 0.07 * cos(_step * PI)
	Kit.pic(self, A_BODY, int(_step) & 1 if live else 0, Kit.boil(2, 3.0), Vector2.ZERO, act, lean)
	Kit.eyes_on(self, 1.0, -36.5, 35.0, 6.2, Kit.Eye.BALL)


## One callable for every mouthful of every octopus (built in a static function, so it does not hold on to the first one).
static func _look_of_blob() -> Callable:
	return func(pr: Projectile) -> void:
		var u := clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
		var g := (pr.lob_to - pr.lob_from) / maxf(pr.lob_dur, 0.01)
		# (it leaves the mouth, not the floor: that much higher at first, nothing more of it where it lands)
		var nose := Vector2(g.x, g.y + (MOUTH - 4.0 * pr.lob_h * (1.0 - 2.0 * u)) / maxf(pr.lob_dur, 0.01)).normalized()
		Brush.put(pr, A_BLOB, int(pr.age * 12.0) & 1, 0, Vector2(0.0, -pr.height - MOUTH * (1.0 - u)), nose, Kit.PIC * (0.8 + 0.5 * sin(minf(u * 1.6, 1.0) * PI * 0.5)), Pal.DANGER)
