extends Enemy
## 약장수 (healer) — "him first". A bent old man under a chest of drawers with a flag on it, selling what is good for you.
## Tests: PICK YOUR TARGET, and be there in time.
##
## Loop: keeps the others between himself and the hero
##   every 4.5 s he takes AIM (0.6 s, the gourd up behind his hat) and LOBS it to whoever is worst off: that one gets 22 % of its
##   health back over 0.8 s (an elite half of that, a champ or a boss next to nothing), with small ink crosses. A hit while he aims
##   and the gourd breaks on the floor: nobody gets anything, and it takes him a while to find another.
##   Is everybody well, the next gourd is for the hero: a red one, with the circle it comes down on (r 50).
##   every 6 s he is OUT OF BREATH: he puts the chest down and sits against it for 1.3 s, fanning himself. That is when you get him.
## He never runs for ever: the chest is heavy (he is half as fast as the hero, slower still when nobody is left to hide behind), he
## tires, and alone he turns and throws. His gourds die with him.

const HEAL_EVERY := 4.5          # x Tune.tempo
const HEAL_FIRST := 1.6
const HEAL := 0.22               # share of the patient's whole health
const HEAL_ELITE := 0.11
const HEAL_BIG := 0.03           # a leader, a boss: next to nothing
const HURT := 0.86               # nobody with more than this left is worth a gourd
const DOSES := 4                 # the drink works in this many sips ...
const SIP := 0.2                 # ... this far apart
const AIM := 0.6
const TOSS := 0.26               # follow-through
const FLY := 0.55
const FUMBLE := 2.2              # after a gourd was knocked out of his hand
const THROW_EVERY := 2.6         # at the hero, x Tune.tempo
const THROW_AIM := 0.45
const THROW_FLY := 0.95
const THROW_R := 50.0
const THROW_KNOCK := 40.0
const THROW_FAR := 460.0
const LEAD := 0.4                # share of the flight it is thrown ahead of a walking hero (x smart())
const LEAD_MAX := 70.0
const TIRE_EVERY := 6.0
const TIRE_ALONE := 4.0
const REST := 1.3
const BEHIND := 84.0             # px behind the friend he hides behind
const NEAR := 190.0              # he wants at least this much between the hero and himself

static var A_BODY := Brush.art(&"foes", &"healer")
static var A_PACK := Brush.art(&"foes", &"healer_pack")
static var A_JUG := Brush.art(&"foes", &"healer_jug")
static var A_PLUS := Brush.art(&"foes", &"healer_plus")
static var _good_look: Callable = Callable()
static var _bad_look: Callable = Callable()

var rest_until: float = 0.0      # sitting on the floor until then (it survives a flinch)
var _rest_from: float = 0.0
var _next_heal: float = 0.0
var _next_throw: float = 0.0
var _tired_at: float = 0.0
var _born: bool = false
var _alone: bool = false
var _patient: Enemy = null
var _air: Array = []             # gourds under way: [the picture, its circle or null, who it is for or null, has it come down]
var _step: float = 0.0
var _turn_at: float = 0.0
var _sway: float = 0.0           # the chest swings after him


func setup() -> void:
	radius = 18.0
	body_h = 72.0


func tick(dt: float) -> void:
	var from := position
	super.tick(dt)
	var vx := (position.x - from.x) / maxf(dt, 0.001) * float(facing)
	_sway = lerpf(_sway, clampf(vx / 240.0, -0.3, 0.3), 1.0 - exp(-8.0 * dt))
	if not _air.is_empty():
		_watch_air()


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_idle(dt)
		&"aim":
			if not _needs(_patient, 0.98):
				_patient = _worst()          # that one is dead or well again: the next one
				if _patient == null:
					_next_heal = G.t + 0.8
					set_state(&"idle")
					return
			_face_x(_patient.position.x)
			if st >= AIM:
				_lob_to(_patient)
		&"draw":
			face_player()
			if world.player.dead:
				release_token()
				set_state(&"idle")
			elif st >= THROW_AIM:
				_throw()
		&"toss":
			if st >= TOSS:
				set_state(&"idle")
		&"rest":
			if G.t >= rest_until:
				pop_squash(0.9, 1.12)
				_tired_at = G.t + (TIRE_ALONE if _alone else TIRE_EVERY)
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	if not _born:
		_born = true
		_next_heal = G.t + HEAL_FIRST
		_next_throw = G.t + 1.0
		_tired_at = G.t + TIRE_EVERY
	if G.t < rest_until:
		set_state(&"rest")           # a flinch must not end the moment you worked for
		return
	var friend := _friend()
	_alone = friend == null
	if _alone:
		_tired_at = minf(_tired_at, G.t + TIRE_ALONE)
	if G.t >= _tired_at:
		_sit()
		return
	if G.t >= _next_heal:
		_patient = _worst()
		if _patient != null and position.distance_squared_to(_patient.position) < 520.0 * 520.0:
			set_state(&"aim")
			Sfx.play(&"sheathe", 0.4, 1.3)
			return
		_next_heal = G.t + 0.3
	if G.t >= _next_throw and _patient == null and not world.player.dead and dist_to_player() <= THROW_FAR \
			and world.on_screen(position, 10.0) and want_token(true):
		set_state(&"draw")
		Sfx.play(&"sheathe", 0.4, 1.0)
		return
	_walk(dt, friend)


## With the others between himself and the hero; alone, at arm's length of a throw.
func _walk(dt: float, friend: Enemy) -> void:
	var pp := world.player.position
	var before := position
	var d := position.distance_to(pp)
	if friend == null:
		intent = &"lane"
		var look_was := facing
		keep_range(dt, 150.0, 250.0, 0.62)
		facing = look_was
	else:
		intent = &"guard"
		var away := friend.position - pp
		var n := away.normalized() if away.length() > 1.0 else Vector2(0.0, -1.0)
		var goal := friend.position + n * BEHIND
		if goal.distance_to(pp) < NEAR:
			goal = pp + n * NEAR
		goal = leashed(Mx.clamp_to_rect(goal, Cfg.ARENA, Cfg.ARENA_PAD + 14.0))
		var off := goal - position
		if off.length() > 12.0:
			go(off.normalized() * move_speed() * (1.0 if d < NEAR else 0.8), dt)
		separate(dt)
	var moved := position - before
	_step += moved.length() * 0.14
	# he looks where he goes, and at the hero when he stands; with that chest on his back he does not turn on the spot
	if G.t >= _turn_at:
		var was := facing
		if absf(moved.x) > 0.5 * move_speed() * dt:
			_face_x(position.x + moved.x * 100.0)
		elif moved.length() < 0.2 * move_speed() * dt:
			face_player()
		if facing != was:
			_turn_at = G.t + 0.5


func _face_x(x: float) -> void:
	if absf(x - position.x) > 4.0:
		facing = 1 if x > position.x else -1


## Somebody to hide behind: the nearest of the others.
func _friend() -> Enemy:
	var best: Enemy = null
	var bd := INF
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.kind == kind:
			continue
		var d := o.position.distance_squared_to(position)
		if d < bd:
			bd = d
			best = o
	return best


static func _needs(e: Enemy, share: float) -> bool:
	return e != null and is_instance_valid(e) and not e.dead and e.targetable and e.hp < e.max_hp * share


## Whoever has the smallest share of its health left (not himself, nor another one of his trade).
func _worst() -> Enemy:
	var best: Enemy = null
	var bs := HURT
	for o: Enemy in world.enemies:
		if o == self or o.kind == kind or not _needs(o, HURT):
			continue
		var s := o.hp / o.max_hp + (0.3 if o.leads() else 0.0)
		if s < bs:
			bs = s
			best = o
	return best


func _hand() -> Vector2:
	return position + Vector2(-26.0 * facing, -60.0) * draw_scale


func _lob_to(e: Enemy) -> void:
	_patient = null
	_next_heal = G.t + tempo(HEAL_EVERY)
	_next_throw = maxf(_next_throw, G.t + 1.0)
	set_state(&"toss")
	Sfx.play(&"enemy_swing", 0.45, 1.3)
	if not _good_look.is_valid():
		_good_look = _jug_look(0, Color(0, 0, 0, 0))
	var row := [null, null, e, false]
	var pr := world.shoot({"team": 1, "pos": Vector2(_hand().x, position.y), "radius": 8.0, "amount": 0.0, "draw_fn": _good_look,
		"lob": {"to": e.position, "dur": FLY, "h": 88.0}, "on_end": func(_at: Vector2, _hit: bool) -> void: row[3] = true})
	pr.z_index = 40                  # (no danger to him: it stays under him)
	row[0] = pr
	_air.append(row)


func _throw() -> void:
	release_token()
	_next_throw = G.t + tempo(THROW_EVERY)
	set_state(&"toss")
	var p := world.player
	var at := Mx.clamp_to_rect(p.position + (p.vel * (THROW_FLY * LEAD * smart())).limit_length(LEAD_MAX), Cfg.ARENA, Cfg.ARENA_PAD)
	if not world.fair_circle(at, THROW_R, THROW_FLY):
		at = p.position
		if not world.fair_circle(at, THROW_R, THROW_FLY):
			_next_throw = G.t + 0.8      # it would close his last way out: he keeps this one
			return
	last_atk_at = G.t
	Sfx.play(&"enemy_swing", 0.5, 1.0)
	if not _bad_look.is_valid():
		_bad_look = _jug_look(1, Pal.DANGER)
	var tele := world.hazard_circle(at, THROW_R, THROW_FLY, dmg, {"by": kind, "knock": THROW_KNOCK, "quiet": true, "then": _broke.bind(at)})
	var pr := world.shoot({"team": 1, "pos": Vector2(_hand().x, position.y), "radius": 8.0, "amount": 0.0, "draw_fn": _bad_look,
		"lob": {"to": at, "dur": THROW_FLY, "h": 150.0}})
	_air.append([pr, tele, null, false])


static func _broke(_landed: bool, at: Vector2) -> void:
	Sfx.play(&"shield_break", 0.4, 1.5)
	G.fx.shards(at + Vector2(0.0, -8.0), 5, Pal.ENEMY, 210.0, 7.0)
	G.fx.ring(at, 8.0, THROW_R, 0.16, Pal.ENEMY, 4.0)


func warning() -> bool:
	return super() or _air.any(func(row: Array) -> bool: return row[1] != null)


## A gourd flies after the one it is for; it is gone when that one is, and a circle and its gourd are one thing.
func _watch_air() -> void:
	var k := _air.size() - 1
	while k >= 0:
		var row: Array = _air[k]
		var up := is_instance_valid(row[0]) and not (row[0] as Projectile).dead
		if row[1] != null:
			var tele: Telegraph = row[1]
			if tele.fired or tele.cancelled:
				_air.remove_at(k)
			elif not up and tele.dur - tele.t > 0.1:
				tele.cancel()
				_air.remove_at(k)
		else:
			var there := is_instance_valid(row[2]) and not (row[2] as Enemy).dead
			if not up:
				_air.remove_at(k)
				if there and row[3]:         # (taken out of the air by something else: nobody drinks it)
					_drink(world, row[2])
			elif there:
				(row[0] as Projectile).lob_to = (row[2] as Enemy).position
			else:
				_dud(row[0])
				_air.remove_at(k)
		k -= 1


## It works slowly: a quarter of it every SIP seconds, each with its crosses.
static func _drink(w: World, e: Enemy) -> void:
	var share := HEAL_BIG if e.leads() else (HEAL_ELITE if e.is_elite else HEAL)
	var part := e.max_hp * share / float(DOSES)
	Sfx.play(&"heal", 0.4, 0.8)
	e.pop_squash(1.16, 0.88)
	G.fx.shards(e.position + Vector2(0.0, -e.body_h * 0.6), 3, Pal.MID, 140.0, 6.0)
	var id := e.get_instance_id()            # (it may be dead and gone before the last sip)
	for i in DOSES:
		w.defer(float(i) * SIP, func() -> void:
			var who := instance_from_id(id) as Enemy
			if who != null and not who.dead:
				who.hp = minf(who.max_hp, who.hp + part)
				who.hp_bar_until = maxf(who.hp_bar_until, G.t + 1.2)
				_fx_plus(who, i))


func _sit() -> void:
	_rest_from = G.t
	rest_until = G.t + REST
	_tired_at = rest_until + TIRE_EVERY      # (a stun that outlasts the rest does not make him sit twice)
	set_state(&"rest")
	Sfx.play(&"jump_land", 0.3, 0.7)
	G.fx.foe_dust(position, 3)


## The gourd for the hero. (Nobody's circle once it flies: he may be struck meanwhile, it comes down all the same.)
func plan(c: Telegraph) -> bool:
	c.pos = world.player.position
	c.r = THROW_R
	c.dur = THROW_AIM + THROW_FLY
	c.owner = null
	return true


## Knocked out of his hand.
func _fumble() -> void:
	if _patient == null:
		return
	_patient = null
	_next_heal = G.t + FUMBLE
	G.fx.shards(_hand(), 5, Pal.MID, 170.0, 7.0)
	Sfx.play(&"shield_break", 0.4, 1.7)


## ANY blow while he aims breaks the gourd, also one that is too soon after the last to make him flinch, and also on an elite:
## it is the one thing his round teaches. (A burn or a poison does not: that would be luck.)
func apply_hit(h: Hit) -> void:
	super.apply_hit(h)
	if state == &"aim" and not dead and not h.quiet():
		_fumble()
		set_state(&"idle")


func on_flinch() -> void:
	_fumble()
	_next_throw = maxf(_next_throw, G.t + 0.8)


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		_fumble()


func stare(sec: float) -> void:
	super.stare(sec)
	if state == &"idle":
		_fumble()


func on_death(_h: Hit) -> void:
	for row: Array in _air:
		if row[1] != null:
			(row[1] as Telegraph).cancel()
		if is_instance_valid(row[0]) and not (row[0] as Projectile).dead:
			_dud(row[0])
	_air.clear()


static func _dud(pr: Projectile) -> void:
	G.fx.shards(pr.position - Vector2(0.0, pr.height), 4, Pal.MID, 180.0, 7.0)
	pr.dead = true


# ======== LOOK ========
# His drawings: tools/fx/foes/f_healer.py. The chest weighs more than he does, and everything he does is done round it: he walks bent, with
# short flat steps, and it comes after him, swings on when he stops and pushes him in the back; every so often he hitches it up.
#   medicine   he digs in a drawer, has the gourd up, and SHAKES it well before use; back with it, and over the hat
#   the other  a red one: no shaking, he leans right back on one leg with it and trembles
#   thrown     he goes with it, and the chest falls on his back a moment later
#   worn out   down on his knees with it, thud; on his bottom; the hat comes off and fans him, slower and slower; hat on, and up with a heave
# His arm, his legs and what hangs on him are the game's; the chest, the arm and his back are each on a spring of their own (Man.Lag).

static var A_ACT := Brush.art(&"foes", &"healer_act")       # 0 aims, 1 thrown, 2 half way down, 3 sits (bald)
static var A_HAT := Brush.art(&"foes", &"healer_hat")
static var A_DROP := Brush.art(&"foes", &"healer_drop")
const FEET := 4.0
const LEG := 15.5                # his legs: length, how far apart, step, how high he lifts a foot
const SPREAD := 10.0
const STRIDE := 15.0
const LIFT := 4.5
const CHEST := 0.86
const ON_BACK := Vector2(-15.0, -13.0)
const ON_FLOOR := Vector2(-28.0, 1.0)
const TILT := -0.11              # how it sits on his back
const THUD := 0.1                # resting: the chest is down after so long, ...
const FLOP := 0.19               # ... and he is
const HAT_OFF := 0.34            # ... the hat leaves his head, ...
const HAT_ON := 1.0              # ... is on its way back, ...
const HEAVE := 1.13              # ... and he gets his knees under him

var _l_tilt := Man.Lag.new(1.9, 0.27)
var _l_up := Man.Lag.new(2.9, 0.3)
var _l_down := Man.Lag.new(2.7, 0.52)    # 0 the chest is on his back … 1 on the floor
var _l_back := Man.Lag.new(4.6, 0.55)
var _l_x := Man.Lag.new(8.5, 0.66)       # his busy hand
var _l_y := Man.Lag.new(8.5, 0.66)
var _hit_seen: float = -9.0
var _dt: float = 0.0


func draw_body() -> void:
	Kit.begin(self)
	_dt = Kit.mo._dt if Kit.mo != null else 0.0
	if hurt_until != _hit_seen:
		_hit_seen = hurt_until
		var way := hurt_dir.x * float(facing)
		_l_tilt.v += 3.4 * way               # a blow: what hangs on him goes on
		_l_x.v += 260.0 * way
		_l_y.v -= 160.0
	if not preview and dying_t < 0.0 and G.t < rest_until and stun_t <= 0.0:
		_draw_rest(G.t - _rest_from)
	else:
		_draw_up(not preview and dying_t < 0.0)


## Up and down again between a and b (0 outside).
static func _bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / (b - a), 0.0, 1.0) * PI)


func _draw_up(live: bool) -> void:
	var acting := live and stagger_t <= 0.0 and stun_t <= 0.0
	var g := mo.gait if live else 0.0
	var art := A_BODY
	var f := 0
	var give := 0.0
	var lean := Kit.recoil(self, 0.35)
	var back := 0.05 + 0.07 * g              # how far he is bent forward
	var rot := 0.0
	var tilt := TILT - clampf(mo.vel.x * Kit.side * 0.0011, -0.12, 0.12) if live else TILT
	var heave := 0.0                         # the chest is thrown up so far
	var a := Kit.foot(0, 2, SPREAD, STRIDE, LIFT)
	var b := Kit.foot(1, 2, SPREAD, STRIDE, LIFT)
	a.y *= 0.8                               # (short legs: up and down the court they are seen shorter still)
	b.y *= 0.8
	var step := Kit.gait(2.6, 0.045)
	var lift := step.x
	rot += step.y
	var hand := Vector2(13.0, -23.0)
	var bend := Vector2(-3.0, 6.0)
	var snap := false                        # the hand is exactly there: it throws
	var behind := false                      # ... and goes round behind his hat
	var jug := -1
	var jug_way := -0.35
	var eye := Kit.Eye.SLEEPY
	var m := Kit.AUTO
	if g > 0.05:
		# the free arm goes against the leg on its side, the chest rolls over the foot that stands
		var sw := clampf((b - a - Vector2(SPREAD, 0.0)).dot(Vector2(mo.dir.x * Kit.side, mo.dir.y)) / STRIDE, -1.0, 1.0) * g
		hand += Vector2(-7.0 * sw, -1.5 * absf(sw))
		tilt += step.y * 1.5
	if stun_t > 0.0 and live:
		# it takes him round and round
		var w := G.t * 4.4 + Kit.phase
		back = 0.14 * cos(w)
		rot += 0.08 * sin(w)
		tilt = TILT - 0.24 * cos(w - 0.9)
		hand = Vector2(15.0 + 5.0 * cos(w - 1.2), -13.0)
	elif acting and state == &"aim":
		# digs for it, up with it, shakes it, back, and over
		art = A_ACT
		eye = Kit.Eye.BALL
		m = Kit.CALM
		jug = 0 if st > 0.07 else -1
		bend = Vector2(-6.0, 5.0)
		if st < 0.09:
			hand = Vector2(-13.0, -26.0)
			give = -0.1
			Kit.look = Vector2(-1.0, 0.3)
		elif st < 0.17:
			hand = Vector2(-25.0, -64.0)
			give = 0.06
		elif st < 0.42:
			var c := sin((st - 0.17) * TAU * 6.4)
			hand = Vector2(-25.0 + 1.5 * c, -58.0 - 8.0 * c)
			jug_way = -0.35 + 0.35 * c
			give = 0.035 * c
			tilt += 0.05 * c
		elif st < 0.545:
			var u := smoothstep(0.42, 0.52, st)
			hand = Vector2(-36.0, -50.0)
			jug_way = -0.35 - 0.6 * u
			back = -0.16 * u
			give = -0.04 * u
			b += Vector2(4.0, -5.0) * u
		else:
			var u := (st - 0.545) / (AIM - 0.545)
			hand = Vector2(-36.0, -50.0).lerp(Vector2(-27.0, -63.0), u * u)
			snap = true
			jug_way = -0.95 + 0.6 * u
			back = 0.0
			b += Vector2(5.0, -4.0 * (1.0 - u))
	elif acting and state == &"draw":
		# this one is not for drinking: right back with it, on one leg, and he trembles
		var w := clampf(st / THROW_AIM, 0.0, 1.0)
		art = A_ACT
		eye = Kit.Eye.BALL
		jug = 1 if st > 0.05 else -1
		bend = Vector2(-7.0, 2.0)
		if w < 0.16:
			hand = Vector2(-13.0, -26.0)
			give = -0.1
		elif w < 0.34:
			hand = Vector2(-27.0, -66.0)
			give = 0.07
		elif w < 0.87:
			var u := smoothstep(0.34, 0.8, w)
			var fear := sin(st * 71.0) * u
			hand = Vector2(-31.0 - 5.0 * u, -57.0 + 7.0 * u + 1.4 * fear)
			jug_way = -0.35 - 0.75 * u + 0.1 * fear
			back = -0.13 - 0.1 * u
			rot -= 0.05 * u
			give = 0.05 * u
			b += Vector2(4.0, -9.5) * u
		else:
			var u := (w - 0.87) / 0.13
			hand = Vector2(-36.0, -50.0).lerp(Vector2(-27.0, -63.0), u * u)
			snap = true
			jug_way = -1.1 + 0.75 * u
			back = -0.23 + 0.17 * u
			rot -= 0.05 * (1.0 - u)
			b += Vector2(4.0 + 3.0 * u, -9.5 * (1.0 - u))
	elif acting and state == &"toss":
		# the arm goes on over the hat and down past his knee, he goes with it, and then the chest falls on his back
		eye = Kit.Eye.BALL
		art = A_ACT
		if st < 0.06:
			var way := lerpf(-2.2, 0.15, st / 0.06)
			hand = Vector2(0.0, -46.0) + Vector2(cos(way) * 32.0, sin(way) * 31.0)
			snap = true
			behind = true
			bend = Vector2(0.0, -3.0)
		else:
			hand = Vector2(33.0, -31.0).lerp(Vector2(25.0, -18.0), smoothstep(0.09, 0.2, st))
			bend = Vector2(0.0, 5.0)
		f = 1 if st > 0.03 else 0
		var u := 1.0 - smoothstep(0.13, TOSS, st)
		back = 0.17 * u
		tilt = TILT + 0.4 * smoothstep(0.04, 0.09, st) * u
		heave = 5.0 * _bump(st, 0.0, 0.12)
		give = -0.09 * _bump(st, 0.07, 0.24)     # (there it is)
		a += Vector2(-5.0, -6.0 * _bump(st, 0.02, 0.24)) * u
		b += Vector2(6.0, 0.0) * u
	elif acting and g < 0.15:
		# waiting: he hitches the chest up, or wipes his brow
		var every := 2.1 + 0.3 * float(seed_id % 5)
		var h := G.t + Kit.phase * 4.0
		var what := (int(h / every) + seed_id) & 1
		h = fposmod(h, every)
		if what == 0:
			give = -0.09 * smoothstep(0.0, 0.14, h) * (1.0 - smoothstep(0.16, 0.22, h)) + 0.06 * _bump(h, 0.18, 0.4)
			heave = 9.0 * _bump(h, 0.17, 0.32)
			back += 0.08 * _bump(h, 0.0, 0.5)
		elif h < 0.62:
			hand = Vector2(3.0, -53.0).lerp(Vector2(21.0, -54.0), smoothstep(0.2, 0.42, h)) if h < 0.46 else Vector2(24.0, -14.0)
			bend = Vector2(9.0, 6.0)
			back -= 0.06 * _bump(h, 0.0, 0.6)
			if h > 0.12 and h < 0.45:
				m = Kit.SHUT
	elif live and stagger_t > 0.0:
		hand = Vector2(24.0, -47.0)
		a += Vector2(-3.0, 0.0)
	# ---- what comes late
	var d := _l_down.to(0.0, _dt)
	var t := _l_tilt.to(tilt + 0.05 * d, _dt)
	var y := _l_up.to(-lift - heave, _dt)
	back = _l_back.to(back + clampf((t - tilt) * 0.3, -0.05, 0.12), _dt)      # (it pushes him, it pulls him)
	if snap:
		_l_x.v = 0.0
		_l_y.v = 0.0
		_l_x.x = hand.x
		_l_y.x = hand.y
	hand = Vector2(_l_x.to(hand.x, _dt), _l_y.to(hand.y, _dt))
	if d > 0.45:
		# on his way up from the floor, the chest first in his arms and then on his back
		art = A_ACT
		f = 2
	var base := Vector2(0.0, FEET - lift)
	_chest(ON_BACK.lerp(ON_FLOOR, d) + Vector2(0.0, y), t)
	if f == 2:
		_squat(d, back, rot, eye, m)
		return
	var hip := base + Vector2(-3.0 - rot * 18.0, -18.0)
	Kit.leg(self, hip, a, 4.5, 1.5 + Kit.knee(hip, a, LEG))
	Kit.leg(self, hip, b, 4.5, 1.5 + Kit.knee(hip, b, LEG))
	if behind:
		var from := base + Vector2(4.0, -29.0)
		Ink.bow(self, from, (from + base + hand) * 0.5 + bend * 1.6, base + hand, 3.1, Kit.line, -1.0, 5)
	Kit.pic(self, art, f, Kit.boil(2) if art == A_BODY else 0, base, Kit.breathe(0.022 * (1.0 - g), 2.1) * Kit.stretch(give), lean + back, rot)
	if art == A_BODY:
		Kit.eyes_on(self, 9.6, -50.0, 0.0, 3.8, eye, m)
	elif f == 0:
		Kit.eyes_on(self, 0.0, -51.0, 0.0, 3.8, eye, m)
	else:
		Kit.eyes_on(self, 15.8, -45.4, 0.0, 3.8, eye, m)
	var sh := Kit.on(1.0, -33.0) if art == A_BODY else (Kit.on(-5.0, -34.0) if f == 0 else Kit.on(4.0, -29.5))
	hand = Kit.on(hand.x, hand.y)
	if not behind:
		Ink.bow(self, sh, (sh + hand) * 0.5 + bend * 1.6, hand, 3.1, Kit.line, -1.0, 5)
	if jug >= 0:
		Kit.free = true
		Kit.prop(self, A_JUG, jug, 0, hand + Vector2(0.0, -9.0).rotated(jug_way * 0.7), Mx.dir(jug_way), 1.0, false,
				Pal.DANGER if jug == 1 else Color(0, 0, 0, 0))
		Kit.free = false


## On his haunches beside the chest, `d` = how far it is down: on the way there and on the way up.
func _squat(d: float, back: float, rot: float, eye: int, m: int) -> void:
	Kit.pic(self, A_ACT, 2, 0, Vector2(-1.0, 0.0), Kit.stretch(0.22 * (1.0 - d)), Kit.recoil(self, 0.3) + back, rot)
	Kit.eyes_on(self, 7.2, -40.4, 0.0, 3.8, eye, m)


## Worn out.
func _draw_rest(t: float) -> void:
	var d := minf(t / THUD, 1.0)
	d *= d
	d -= 0.12 * _bump(t, THUD, THUD + 0.11)                         # (it is set down, and stands)
	var up := smoothstep(HEAVE, REST, t)
	_l_down.x = d
	_l_down.v = 0.0
	_l_up.to(0.0, _dt)
	var tug := sin(t * 60.0) * 0.012 * up
	_chest(ON_BACK.lerp(ON_FLOOR, d), _l_tilt.to(-0.05 + tug + 0.1 * _bump(t, THUD, 0.2), _dt))
	if t < FLOP or t >= HEAVE:
		_l_back.to(0.12 if t < FLOP else 0.2 - 0.3 * up, _dt)
		_squat(d if t < FLOP else 1.0 - 0.3 * up, _l_back.x, 0.0, Kit.Eye.SLEEPY, Kit.AUTO if t < FLOP or Kit.hurt else Kit.OUCH)
		_l_x.to(13.0, _dt)
		_l_y.to(-23.0, _dt)
		return
	# on his bottom. The fan: quick at first, then his arm gets heavy
	var s := t - FLOP
	var x := maxf(t - HAT_OFF - 0.07, 0.0)
	var on := smoothstep(HAT_ON, HAT_ON + 0.09, t)                  # the hat is on its way back on
	var off := smoothstep(HAT_OFF, HAT_OFF + 0.07, t) - on
	var w := x * TAU * (3.7 - 1.1 * x)
	var wave := cos(w)
	var pant := sin(t * TAU * 2.6) * 0.03
	Kit.pic(self, A_ACT, 3, 0, Vector2(-1.0, 0.0), Kit.stretch(-0.22 * smoothstep(-0.02, 0.05, s) * Kit.spring(s, 3.2, 8.0) + pant), Kit.recoil(self, 0.35) + _l_back.to(-0.05 - 0.05 * wave * off, _dt))
	if Kit.hurt or t > HAT_ON or t < FLOP + 0.06:
		Kit.eyes_on(self, -5.4, -38.0, 0.0, 3.8, Kit.Eye.WIDE if Kit.hurt else Kit.Eye.SLEEPY, Kit.CALM)       # (else it is shut, in the picture)
	var brow := Vector2(-10.6, -47.5)
	var want := Vector2(12.0, -9.0)                                 # first his hand lies on his knee, ...
	if t > HAT_OFF - 0.12:
		want = (brow + Vector2(13.0, 4.0)).lerp(Vector2(12.0 + 2.0 * wave, -21.0 + 6.5 * wave), off)      # ... then it goes for the hat
	var hand := Vector2(_l_x.to(want.x, _dt), _l_y.to(want.y, _dt))
	var late := cos(w - 0.75)
	var at := Kit.on(brow.x, brow.y).lerp(Kit.on(hand.x + 8.0, hand.y - 1.5 + 5.0 * late), off)
	_hat(at, lerpf(-0.24, deg_to_rad(52.0 + 24.0 * late), off))
	var sh := Kit.on(-9.6, -20.0)
	hand = Kit.on(hand.x, hand.y)
	Ink.bow(self, sh, (sh + hand) * 0.5 + Vector2(1.0, 6.0), hand, 3.1, Kit.line, -1.0, 5)
	# (and a drop of sweat)
	var q := (t - HAT_OFF - 0.16) / 0.26
	if q > 0.0 and q < 1.0:
		Kit.free = true
		Kit.prop(self, A_DROP, 0, 0, Kit.on(-1.0 + 15.0 * q, -47.0 - 26.0 * q + 44.0 * q * q), Mx.dir(0.3 + 0.9 * q))
		Kit.free = false


func _hat(at: Vector2, way: float) -> void:
	Kit.free = true
	Kit.prop(self, A_HAT, 0, 0, at, Mx.dir(way))
	Kit.free = false


## The chest, its foot on `at`. Its flag hangs while it is still, and flies when it is carried or thrown about.
func _chest(at: Vector2, tilt: float) -> void:
	var wind := absf(_l_tilt.v) * 34.0 + (mo.vel.length() if not preview else 60.0)
	Kit.free = true
	Kit.prop(self, A_PACK, int(Kit.t * 5.0 + Kit.phase) % 2 if wind > 30.0 else 2, 0, at, Mx.dir(tilt), CHEST)
	Kit.free = false


## How a gourd in the air is drawn: one callable for all of them, built once. (A lob starts on the floor: the first part of its
## way is lifted to the hand it leaves.)
static func _jug_look(frame: int, col: Color) -> Callable:
	return func(pr: Projectile) -> void:
		var u := 1.0 - clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
		Ink.ellipse(pr, Vector2.ZERO, 8.0, 3.4, Pal.COURT_MID)
		Brush.put(pr, A_JUG, frame, 0, Vector2(0.0, -pr.height - 54.0 * u * u), Mx.dir(pr.spin * 0.8), Kit.PIC * 1.08, Kit.GREY_L if col.a <= 0.0 else col, Brush.FOE)


## Three small crosses going up from whoever drinks it.
static func _fx_plus(e: Enemy, i: int) -> void:
	var c := e.chest()
	var r := e.radius * e.draw_scale + 8.0
	for k in 2:
		var side := -1.0 if (i + k) % 2 == 0 else 1.0
		G.fx.play(A_PLUS, c + Vector2(side * r * (0.7 + 0.25 * float(k)), -10.0 - 13.0 * float(i % 3) - 9.0 * float(k)), Vector2.RIGHT, Kit.PIC * (1.0 - 0.18 * float(k)), 0.42,
				{"follow": e, "hand": (i + k) % 3, "col": Pal.ENEMY, "mode": Brush.FOE})


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_born", &"_alone"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_rest_from", &"_next_heal", &"_next_throw", &"_tired_at"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
