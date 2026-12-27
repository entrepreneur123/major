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
			position += off.limit_length(move_speed() * (1.0 if d < NEAR else 0.8) * dt)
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
	pr.z_index = 40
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
	pr.z_index = 40
	_air.append([pr, tele, null, false])


static func _broke(_landed: bool, at: Vector2) -> void:
	Sfx.play(&"shield_break", 0.4, 1.5)
	G.fx.shards(at + Vector2(0.0, -8.0), 5, Pal.DARK, 210.0, 7.0)
	G.fx.ring(at, 8.0, THROW_R, 0.16, Pal.DARK, 4.0)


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
	G.fx.dust(position, 3)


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
# Two pictures (tools/fx/foes/f_healer.py): the man, and the chest he carries, which swings after him and stands on the floor
# when he sits. His legs are the game's while he walks. The gourd is drawn in his hand while he aims: a white one is medicine,
# a red one is for the hero.

const FEET := 4.0
const CHEST := 0.86
const ON_BACK := Vector2(-15.0, -13.0)
const ON_FLOOR := Vector2(-28.0, 1.0)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var acting := live and stagger_t <= 0.0 and stun_t <= 0.0
	var down := live and G.t < rest_until and stun_t <= 0.0
	var act := Kit.breathe(0.025, 3.0)
	var lean := Kit.recoil(self, 0.35)
	var hand := Kit.boil(2)
	if down:
		var u := Mx.ease(Mx.E.OUT_CUBIC, clampf((G.t - _rest_from) / 0.16, 0.0, 1.0))
		_chest(ON_BACK.lerp(ON_FLOOR, u), lerpf(-0.12, -0.05, u), hand)
		var fan := int(G.t * 5.5) % 2
		Kit.pic(self, A_BODY, 3 + fan, hand, Vector2(-1.0, 0.0), Kit.breathe(0.05, 9.0), lean)
		Kit.eyes_on(self, -5.4, -38.0, 0.0, 3.8, Kit.Eye.SLEEPY, Kit.AUTO if Kit.hurt else Kit.SHUT)
		return
	var f := 0
	var sw := sin(_step) * 7.5
	var bob := absf(cos(_step)) * 1.6
	var tilt := -0.12 - _sway + 0.05 * sin(_step * 2.0)
	var jug := -1
	if acting and (state == &"aim" or state == &"draw"):
		var w := clampf(st / (AIM if state == &"aim" else THROW_AIM), 0.0, 1.0)
		f = 1
		jug = 0 if state == &"aim" else 1
		sw = -4.0
		bob = 0.0
		lean -= 0.08 * w
		act = Kit.stretch(0.05 * w)
		tilt = -0.06
	elif acting and state == &"toss":
		f = 2
		sw = 5.0
		bob = 0.0
		lean += 0.1 * Kit.spring(st, 3.0, 7.0)
		tilt = 0.14 * Kit.spring(st, 2.6, 6.0) - 0.05
	var base := Vector2(0.0, FEET - bob)
	var hip := base + Vector2(-3.0, -18.0)
	_chest(ON_BACK + Vector2(0.0, -bob), tilt, hand)
	Kit.leg(self, hip, Vector2(-7.0 - sw, 0.0), 4.5, 3.0)
	Kit.leg(self, hip, Vector2(4.0 + sw, 0.0), 4.5, 3.0)
	Kit.pic(self, A_BODY, f, hand, base, act, lean)
	match f:
		1:
			Kit.eyes_on(self, 0.0, -51.0, 0.0, 3.8, Kit.Eye.BALL, Kit.AUTO if state == &"draw" else Kit.CALM)
		2:
			Kit.eyes_on(self, 15.8, -45.4, 0.0, 3.8, Kit.Eye.BALL)
		_:
			Kit.eyes_on(self, 9.6, -50.0, 0.0, 3.8, Kit.Eye.SLEEPY)
	if jug >= 0:
		Kit.prop(self, A_JUG, jug, 0, Kit.on(-28.0, -68.0), Mx.dir(-0.35 + 0.12 * sin(st * 26.0)), 1.0, false,
				Pal.DANGER if jug == 1 else Color(0, 0, 0, 0))


func _chest(at: Vector2, tilt: float, hand: int) -> void:
	Kit.prop(self, A_PACK, 0, hand, at, Mx.dir(tilt), CHEST)


## How a gourd in the air is drawn: one callable for all of them, built once. (A lob starts on the floor: the first part of its
## way is lifted to the hand it leaves.)
static func _jug_look(frame: int, col: Color) -> Callable:
	return func(pr: Projectile) -> void:
		var u := 1.0 - clampf(pr.age / maxf(pr.lob_dur, 0.01), 0.0, 1.0)
		Ink.ellipse(pr, Vector2.ZERO, 8.0, 3.4, Pal.COURT_MID)
		Brush.put(pr, A_JUG, frame, 0, Vector2(0.0, -pr.height - 54.0 * u * u), Mx.dir(pr.spin * 0.8), Kit.PIC * 1.08, Kit.GREY_L if col.a <= 0.0 else col)


## Three small crosses going up from whoever drinks it.
static func _fx_plus(e: Enemy, i: int) -> void:
	var c := e.chest()
	var r := e.radius * e.draw_scale + 8.0
	for k in 2:
		var side := -1.0 if (i + k) % 2 == 0 else 1.0
		G.fx.play(A_PLUS, c + Vector2(side * r * (0.7 + 0.25 * float(k)), -10.0 - 13.0 * float(i % 3) - 9.0 * float(k)), Vector2.RIGHT, Kit.PIC * (1.0 - 0.18 * float(k)), 0.42,
				{"follow": e, "hand": (i + k) % 3, "col": Pal.DARK})


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_born", &"_alone"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_rest_from", &"_next_heal", &"_next_throw", &"_tired_at"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
