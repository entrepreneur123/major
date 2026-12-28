class_name PerksToys
## THE PLAYTHINGS: ordinary cards one SEES. Each puts a small thing on the floor that somebody slips on, gets
## wet from or falls for. Their cards stand in Perks.CARDS and follow the laws written there; their drawings are
## the book "toys" (tools/fx/toys_cards.py). They are worth about one plain stat card of the same grade, a
## little more to a player who plays with the thing.
##
## HOW ONE IS MADE. A rule is a static function _<id>(p) that hooks the hero (owner &"perk") and puts a Toy into
## the world (World.add_extra): a node on its ground point, sorted among the bodies, ticked by the world, cleared
## when a run begins or goes on. A toy that has to be there is made again by &"update" when it is gone. Its strength is read
## from the sheet every time. What a toy hits for is &"proc" damage and is dealt from its own tick, never from
## inside a hook.

const IDS: Array[StringName] = [&"slip", &"splash", &"snow", &"coins", &"rps", &"scare", &"plane", &"close",
	&"balloon", &"spring", &"star", &"flick", &"pebble", &"giftbox", &"ouch", &"three"]                                       # (from here on: PerksToysMore)
const OWNER := &"perk"
# the tags of their hits (Hit.tag): "toy_" and the card
const T_SPLASH := &"toy_splash"
const T_SLIP := &"toy_slip"
const T_SNOW := &"toy_snow"
const T_PLANE := &"toy_plane"
# 바나나 껍질
const SLIP_MAX := 3                 # peels on the floor; a fourth one takes the place of the oldest
const SLIP_R := 20.0                # px round a peel, + half the body's radius
const SLIP_DOWN := 1.0
const SLIP_MORE := 2                # so many beside him he takes down with him
const SLIP_BIG := 0.3               # elites, big ones and bosses only stumble
const SLIP_SLIDE := 46.0
const SLIP_MULT := 6.0              # what the fall costs him (printed on the card)
const SLIP_GAP := 1.6               # nobody slips again sooner than this
const BANANA := Color("ffe95c")    # a banana is yellow whoever eats it (lemon, well away from the gold of a reward)
const M_SLIP := &"toy_slip"         # enemy meta: it does not slip again before this world time
# 물풍선
const SPLASH_SEE := 460.0
const SPLASH_NEAR := 100.0          # bodies this close to each other are one group
const SPLASH_R := 88.0              # × area
const SPLASH_FLY := 0.46
const SPLASH_SLOW := 0.65           # × speed
const SPLASH_WET := 2.0
const SPLASH_KEEP := 1.5            # s he waits for somebody to throw it at
const WET_MAX := 6                  # so many of them are SEEN dripping
# 눈덩이
const SNOW_FULL := 1.5              # seconds of running for a full one
const SNOW_MIN := 0.3               # a smaller one falls apart
const SNOW_R0 := 5.0
const SNOW_R1 := 26.0
const SNOW_SPEED := 380.0
const SNOW_RANGE := 440.0
const SNOW_HITS := 3
const SNOW_KNOCK := 60.0
# 동전 줍기
const COIN_LIFE := 5.0
const COIN_MAX := 6
const COIN_TAKE := 34.0
const COIN_PULL := 105.0
const COIN_TOSS := 95.0             # it is tossed so far towards him, at most
const COIN_MORE := 2.0              # the blow they buy: a sure crit, and + this (printed on the card)
# 가위바위보
const RPS_SHOW := 1.75              # seconds the hand is up
const RPS_OPEN := 0.72              # ... and when it opens
# 허수아비
const SCARE_ASIDE := 42.0            # px behind the hero it is put
const SCARE_R := 300.0              # px round it: these take it for the hero
const SCARE_TALL := 76.0            # px of its page's radius
const SCARE_HEAD := Vector2(0.0, -1.09)     # its head and its hands, in radii
const SCARE_HAND := Vector2(0.66, -0.74)
# 종이비행기
const PLANE_FLY := 0.95
const PLANE_MULT := 7.5             # (printed on the card)
const PLANE_BEND := 105.0
# 아슬아슬
const CLOSE_WORD := "휴!"

static var A_PEEL := Brush.art(&"toys", &"peel")
static var A_BITE := Brush.art(&"toys", &"bite")
static var A_BUMP := Brush.art(&"toys", &"bump")
static var A_SKID := Brush.art(&"toys", &"skid")
static var A_BAL := Brush.art(&"toys", &"bal")
static var A_WET := Brush.art(&"toys", &"wet")
static var A_DRIP := Brush.art(&"toys", &"drip")
static var A_BALL := Brush.art(&"toys", &"ball")
static var A_POW := Brush.art(&"toys", &"pow")
static var A_COIN := Brush.art(&"toys", &"coin")
static var A_GLINT := Brush.art(&"toys", &"glint")
static var A_HAND := Brush.art(&"toys", &"hand")
static var A_RAYS := Brush.art(&"toys", &"rays")
static var A_CROW := Brush.art(&"toys", &"crow")
static var A_PLANE := Brush.art(&"toys", &"plane")
static var A_FOLD := Brush.art(&"toys", &"fold")
static var A_TRAIL := Brush.art(&"toys", &"trail")
static var A_CRUMP := Brush.art(&"toys", &"crump")
static var A_SWEAT := Brush.art(&"toys", &"sweat")
static var A_PHEW := Brush.art(&"toys", &"phew")


## Switch a plaything on. false = it is none of these.
static func start(id: StringName, p: Player) -> bool:
	match id:
		&"slip": _slip(p)
		&"splash": _splash(p)
		&"snow": _snow(p)
		&"coins": _coins(p)
		&"rps": _rps(p)
		&"scare": _scare(p)
		&"plane": _plane(p)
		&"close": _close(p)
		_:
			return PerksToysMore.start(id, p)
	return true


# --- what they share -----------------------------------------------------------------------------------------

## A thing on the floor. Its node stands on its ground point; `lift` px above it is where it is drawn.
class Toy extends Node2D:
	var dead: bool = false
	var p: Player
	var age: float = 0.0
	var lift: float = 0.0
	var side: float = 1.0            # the way it looks: -1 = mirrored

	func tick(dt: float) -> void:
		age += dt
		if not is_instance_valid(p):
			dead = true
			return
		run(dt)
		queue_redraw()

	func run(_dt: float) -> void:
		pass

	## Which of `n` drawings of the same thing is up now: what lies about is never quite still.
	func boil(n: int, rate: float = 8.0) -> int:
		return int(age * rate + float(get_instance_id() % 7)) % n

	## The soft mark it makes on the floor, smaller the higher it is.
	func shade(rx: float, high: float = 0.0) -> void:
		var k := 1.0 - 0.45 * clampf(high / 120.0, 0.0, 1.0)
		Brush.shade(self, Vector2.ZERO, rx * k, rx * 0.32 * k, Pal.a(Pal.DARK, 0.14))

	## A drawing standing up, squashed by `sq` (x wide, y tall) about the point it stands on.
	func pic(art: Brush.Art, frame: int, at: Vector2, r: float, sq: Vector2 = Vector2.ONE, turn: float = 0.0, col: Color = Color(0, 0, 0, 0), mode: int = Brush.PLAIN) -> void:
		var ax := Vector2.RIGHT.rotated(turn) * r
		var ay := Vector2.DOWN.rotated(turn) * r
		Brush.stamp(self, art, frame, 0, at, Vector2(ax.x * sq.x, ax.y * sq.y) * side, Vector2(ay.x * sq.x, ay.y * sq.y), col if col.a > 0.0 else p.job_accent(), mode)


static func _put(p: Player, t: Toy, at: Vector2) -> void:
	t.p = p
	t.position = at
	p.world.add_extra(t)


## The toys of one kind that are out now, oldest first.
static func _out(p: Player, kind: Variant) -> Array[Toy]:
	var out: Array[Toy] = []
	for n: Node2D in p.world.extras:
		if is_instance_of(n, kind) and not (n as Toy).dead:
			out.append(n)
	return out


## What of one kind lies about when a run is left lies there again when it is taken up: `lay` makes one for a spot.
static func _keep_out(p: Player, id: StringName, kind: Variant, lay: Callable) -> void:
	p.keep(id, func() -> Array:
		return _out(p, kind).map(func(t: Toy) -> Array: return [t.position.x, Cfg.unplace_y(t.position.y), t.age]),
	func(list: Array) -> void:
		for t in _out(p, kind):
			t.dead = true
		for a: Array in list:
			var at := Vector2(float(a[0]), Cfg.place_y(float(a[1])))
			var t: Toy = lay.call(at)
			t.age = float(a[2])
			_put(p, t, at))


## Too big to be thrown about.
static func _big(e: Enemy) -> bool:
	return e.big()


## Is the round on: he is on his feet and may do things?
static func _playing(p: Player) -> bool:
	return not p.dead and not p.input_locked and not p.winning() and not p.opening()


static func _hit(tag: StringName, mult: float, knock: float) -> Hit:
	var h := Hit.make(&"proc", mult, &"proc").with_knock(knock).with_tag(tag)
	h.melee = false
	return h


static func _sfx(id: StringName, vol: float, pitch: float = 1.0) -> void:
	Sfx.play(id, vol, pitch * (1.0 + 0.06 * (G.rng_fx.randf() - 0.5)))


## Up and over: how far a thrown thing is above its line at `u` (0..1).
static func _arc(u: float, h: float) -> float:
	return 4.0 * h * u * (1.0 - u)


# --- 바나나 껍질: he eats on the run, and somebody finds the peel ---------------------------------------------------------

class Peel extends Toy:
	const FLY := 0.34
	const PEEL_R := 20.0                # of its picture: a banana from across the court, not a dead leaf
	var from: Vector2
	var to: Vector2
	var gone: float = -1.0

	func run(dt: float) -> void:
		if age < FLY:
			var u := age / FLY
			position = from.lerp(to, u)
			lift = lerpf(62.0, 0.0, u) + PerksToys._arc(u, 34.0)
			return
		position = to
		lift = 0.0
		if gone >= 0.0:
			gone += dt
			dead = gone > 0.1
			return
		if age < FLY + 0.12:
			return
		for e: Enemy in p.world.enemies:
			if not PerksToys._may_slip(e):
				continue
			if e.position.distance_to(position) <= PerksToys.SLIP_R + e.radius * 0.5:
				PerksToys._fall(p, e, position)
				dead = true
				return

	func leave() -> void:
		gone = maxf(gone, 0.0)

	func _draw() -> void:
		shade(23.0, lift)
		if age < FLY:
			pic(PerksToys.A_PEEL, 0, Vector2(0.0, -lift - 8.0), PEEL_R, Vector2.ONE, age * -15.0 * side, PerksToys.BANANA)
			return
		var t := age - FLY
		var f := 1 if t < 0.1 else 2 + boil(2, 5.0)
		var sq := Vector2(1.0 + 0.16 * maxf(0.0, 1.0 - t / 0.2), 1.0 - 0.12 * maxf(0.0, 1.0 - t / 0.2))
		if gone >= 0.0:
			sq *= 1.0 - gone / 0.1
		pic(PerksToys.A_PEEL, f, Vector2.ZERO, PEEL_R, sq, 0.0, PerksToys.BANANA)


## Somebody is off his feet: they shoot out in front of him, he sits down hard, lies there with his feet up and
## jumps up again. Whoever he slides into, or runs into him while he lies there, goes down too. Only his picture is turned; the body the rules know stays where it is.
class Fall extends Toy:
	const DROP := 0.24                  # he is on the floor after this
	const UP := 0.2                     # ... and up again within this
	var who: int = 0
	var dur: float = 0.8
	var big: bool = false
	var more: int = 0                   # so many he may still take down with him
	var _sat: bool = false

	func run(_dt: float) -> void:
		var e := instance_from_id(who) as Enemy
		if e == null or e.dead or age >= dur:
			if e != null and not e.dead:
				e.position = e.position       # its own picture again
				if not big:
					e.pop_squash(0.84, 1.2)
			dead = true
			return
		e.hp_bar_until = 0.0
		position = e.position
		if more > 0 and age > 0.08 and age < dur - UP:         # (one after the other)
			for o: Enemy in p.world.enemies:
				if o != e and PerksToys._may_slip(o) and not PerksToys._big(o) and o.position.distance_to(e.position) <= e.radius + o.radius + 8.0:
					more -= 1
					PerksToys._fall(p, o, o.position, 0)
					break
		var way := -float(e.facing)
		var turn := 0.0
		var up := 0.0
		if big:
			# he only throws his weight about
			var k := 1.0 - age / dur
			turn = way * 0.34 * sin(age / dur * TAU) * k
			up = 5.0 * absf(sin(age / dur * PI * 2.0)) * k
		else:
			var flat := e.radius * 0.62 * e.draw_scale
			if age < DROP:
				var u := age / DROP
				turn = way * 1.88 * Mx.ease(Mx.E.OUT_CUBIC, u)
				up = PerksToys._arc(u, 34.0) + flat * u
			elif age < dur - UP:
				var t := age - DROP
				if not _sat:
					_sat = true
					e.pop_squash(1.24, 0.74)
					G.fx.play(PerksToys.A_BUMP, e.position + Vector2(way * e.radius * 0.7, 2.0), Vector2.RIGHT, 30.0, 0.26, {"col": p.job_accent()})
					PerksToys._sfx(&"jump_land", 0.65, 1.25)
				turn = way * (1.72 + 0.2 * exp(-7.0 * t) * cos(t * 26.0))
				up = flat + 7.0 * absf(sin(t * 15.0)) * exp(-9.0 * t)
			else:
				var u := clampf((age - dur + UP) / UP, 0.0, 1.0)
				turn = way * 1.72 * (1.0 - Mx.ease(Mx.E.OUT_BACK, u))
				up = lerpf(flat, 0.0, u) + PerksToys._arc(u, 16.0)
		RenderingServer.canvas_item_set_transform(e.get_canvas_item(), Transform2D(turn, e.position + Vector2(0.0, -up)))


static func _may_slip(e: Enemy) -> bool:
	return not e.dead and e.targetable and e.z <= 1.0 and G.t >= float(e.get_meta(M_SLIP, -1.0))


## He goes down over what lies at `at`, and takes `more` of his friends with him. more = 0: he was run into.
## `hurt` = false: a fall that is not the peel's (PerksToysMore: the flick) costs him nothing.
static func _fall(p: Player, e: Enemy, at: Vector2, more: int = SLIP_MORE, hurt: bool = true) -> void:
	var big := _big(e)
	var sec := SLIP_BIG if big else SLIP_DOWN
	e.set_meta(M_SLIP, G.t + sec + SLIP_GAP)
	var d := Vector2(float(e.facing), 0.0)
	var to := p.position - e.position
	if to.length_squared() > 1.0:
		d = Vector2(d.x, clampf(to.normalized().y, -0.5, 0.5)).normalized()
	e.stun(sec)
	if not big:
		e.knockback(d, SLIP_SLIDE)
	if hurt:
		p.world.hit_one(e, _hit(T_SLIP, SLIP_MULT, 0.0))
	if e.dead:
		return
	var f := Fall.new()
	f.who = e.get_instance_id()
	f.big = big
	f.more = 0 if big else more
	f.dur = 0.42 if big else clampf(e.stun_t, Fall.DROP + Fall.UP, SLIP_DOWN)      # (some are up again sooner)
	_put(p, f, e.position)
	if more == 0:
		return
	G.fx.play_line(A_SKID, at - d * 16.0, at + d * (SLIP_SLIDE + 14.0), 13.0, 0.2, {"ground": true})
	# the peel shoots out behind him
	G.fx.custom(_peel_off.bind(at, -d, BANANA), 0.3)
	_sfx(&"swing_2", 0.35, 1.7)


static func _peel_off(ci: CanvasItem, u: float, at: Vector2, d: Vector2, col: Color) -> void:
	Brush.put(ci, A_PEEL, 0, 0, at + d * 70.0 * u + Vector2(0.0, -10.0 - _arc(u, 46.0)), Vector2.RIGHT.rotated(u * 9.0 * signf(d.x)), 15.0 * (1.0 - 0.5 * u * u), col)


## Its clock runs while he runs. In the second half of it one sees what is coming: a banana in his mouth,
## a bite shorter every time.
static func _slip(p: Player) -> void:
	var s := {"u": 0.0, "bite": -1}
	p.keep_vars(&"slip", s, ["u", "bite"])
	_keep_out(p, &"slip_out", Peel, func(at: Vector2) -> Toy:
		var t := Peel.new()
		t.from = at
		t.to = at
		return t)
	p.on(&"update", func(dt: float) -> void:
		if not _playing(p) or p.vel.length_squared() < Perks.RUN_SPEED * Perks.RUN_SPEED:
			return
		s.u += dt * p.stats.get_stat(&"fx_slip")
		s.bite = clampi(int((float(s.u) - 0.4) / 0.2), 0, 2) if float(s.u) > 0.4 else -1
		if float(s.u) < 1.0:
			return
		s.u = 0.0
		s.bite = -1
		var old := _out(p, Peel)
		if old.size() >= SLIP_MAX:
			(old[0] as Peel).leave()
		var t := Peel.new()
		var back := -p.vel.normalized()
		t.from = p.position + Vector2(float(p.facing) * 6.0, 0.0)
		t.to = Mx.clamp_to_rect(p.position + back * 26.0, Cfg.ARENA, Cfg.ARENA_PAD)
		t.side = float(p.facing)
		_put(p, t, t.from), OWNER)
	p.on(&"draw_front", func(ci: CanvasItem, j: Rig.Joints) -> void:
		if int(s.bite) >= 0 and not p.dead:
			Brush.put(ci, A_BITE, int(s.bite), 0, j.p[Rig.J_HEAD] + Vector2(j.head_r * 0.8, j.head_r * 0.42), Vector2.RIGHT.rotated(0.08 * sin(G.t * 26.0)), 18.0, BANANA), OWNER)


# --- 물풍선: every skill comes with a water balloon ----------------------------------------------------------------------

class Balloon extends Toy:
	var from: Vector2
	var to: Vector2
	var high: float = 60.0
	var who: int = 0                 # the middle one of the group: it comes down where he is by then
	var _way := Vector2.RIGHT

	func run(dt: float) -> void:
		var e := instance_from_id(who) as Enemy
		if e == null or e.dead:
			# the skill was quicker: whoever is next to him gets it
			e = p.world.nearest_enemy(to, 280.0)
			who = e.get_instance_id() if e != null else 0
		if e != null:
			to = to.move_toward(e.position, 700.0 * dt)
		var u := minf(age / PerksToys.SPLASH_FLY, 1.0)
		var was := position + Vector2(0.0, -lift)
		position = from.lerp(to, u)
		lift = lerpf(high, 8.0, u) + PerksToys._arc(u, 92.0)
		var v := position + Vector2(0.0, -lift) - was
		if v.length_squared() > 0.5:
			_way = v.normalized()
		if u >= 1.0:
			dead = true
			PerksToys._burst(p, to)

	func _draw() -> void:
		shade(15.0, lift)
		Brush.put(self, PerksToys.A_BAL, int(age * 13.0) % 3, 0, Vector2(0.0, -lift), _way, 17.0, p.job_accent(), Brush.PLAIN, 1.0, _way.x < 0.0)


static func _burst(p: Player, at: Vector2) -> void:
	var r := SPLASH_R * p.area()
	G.fx.play(A_WET, at, Vector2.RIGHT, r * 0.86, 0.36)
	_sfx(&"mark_pop", 0.7, 0.75)
	var who := p.world.enemies_in_circle(at, r)
	var h := _hit(T_SPLASH, p.stats.get_stat(&"fx_splash"), 14.0)
	h.origin = at
	p.world.strike_list(who, h)
	var soaked := _out(p, Wet)
	for e: Enemy in who:
		if e.dead:
			continue
		e.add_slow(SPLASH_SLOW, SPLASH_WET)
		var d: Wet = null
		for o in soaked:
			if (o as Wet).who == e.get_instance_id():
				d = o
		if d != null:
			d.age = 0.0
		elif soaked.size() < WET_MAX:
			d = Wet.new()
			d.who = e.get_instance_id()
			_put(p, d, e.position)
			soaked.append(d)


## Water runs off somebody for as long as he is slow.
class Wet extends Toy:
	var who: int = 0
	var _high: float = 40.0

	func run(_dt: float) -> void:
		var e := instance_from_id(who) as Enemy
		if e == null or e.dead or age >= PerksToys.SPLASH_WET:
			dead = true
			return
		position = e.position + Vector2(0.0, 0.5)
		_high = e.body_h * e.draw_scale + e.z

	func _draw() -> void:
		var u := fposmod(age, 0.42) / 0.42
		pic(PerksToys.A_DRIP, mini(int(u * 3.0), 2), Vector2(0.0, -_high * 0.8), _high * 0.36)


## Who has the most bodies round him, as far as he can throw; the nearer one of two.
static func _thick(p: Player, see: float, near: float) -> Enemy:
	var best: Enemy = null
	var top := -1.0
	var from := p.position
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable or e.position.distance_to(from) > see:
			continue
		var n := 0.0
		for o: Enemy in p.world.enemies:
			if not o.dead and o.targetable and o.position.distance_to(e.position) <= near:
				n += 1.0 - 0.3 * o.position.distance_to(e.position) / near
		var good := n - e.position.distance_to(from) / see * 0.5
		if good > top:
			top = good
			best = e
	return best


## Nobody there yet: he keeps it in his hand a moment.
static func _splash(p: Player) -> void:
	var s := {"wait": INF}
	# (one in the air when the run is left: it is in his hand again)
	p.keep(&"splash", func() -> float: return float(s.wait) if _out(p, Balloon).is_empty() else 0.0, func(v: float) -> void: s.wait = v)
	p.on(&"skill", func(_kind: StringName) -> void: s.wait = 0.12, OWNER)
	p.on(&"update", func(dt: float) -> void:
		if is_inf(s.wait):
			return
		s.wait = float(s.wait) - dt
		if float(s.wait) > 0.0:
			return
		var e := _thick(p, SPLASH_SEE, SPLASH_NEAR)
		if e == null or p.dead:
			if float(s.wait) < -SPLASH_KEEP or p.dead:
				s.wait = INF
			return
		s.wait = INF
		var b := Balloon.new()
		b.from = p.position
		b.to = e.position
		b.who = e.get_instance_id()
		b.high = 74.0 + p.z
		_put(p, b, p.position)
		_sfx(&"swing_1", 0.4, 0.8), OWNER)


# --- 눈덩이: it grows while he runs and goes on without him ----------------------------------------------------------------

class Ball extends Toy:
	var way := Vector2.RIGHT
	var g: float = 0.0               # 0..1: how big it is
	var free: bool = false
	var far: float = 0.0
	var rolled: float = 0.0
	var seen: Array[int] = []

	func r() -> float:
		return lerpf(PerksToys.SNOW_R0, PerksToys.SNOW_R1, g)

	func run(dt: float) -> void:
		var was := position
		if not free:
			var at := p.position + way * (17.0 + r() * 0.9)
			position = position.lerp(at, 1.0 - exp(-24.0 * dt))
			rolled += was.distance_to(position)
			return
		var step := PerksToys.SNOW_SPEED * (1.0 - 0.45 * far / PerksToys.SNOW_RANGE) * dt
		position += way * step
		far += step
		rolled += step
		lift = maxf(0.0, PerksToys._arc(fposmod(far, 90.0) / 90.0, 11.0 * (1.0 - far / PerksToys.SNOW_RANGE)))
		for e: Enemy in p.world.enemies_in_circle(position, r() * 0.9 + 4.0):
			if seen.has(e.get_instance_id()):
				continue
			seen.append(e.get_instance_id())
			var h := PerksToys._hit(PerksToys.T_SNOW, p.stats.get_stat(&"fx_snow") * g, PerksToys.SNOW_KNOCK * g)
			h.origin = position - way * 30.0
			h.dir = way
			p.world.hit_one(e, h)
			if seen.size() >= PerksToys.SNOW_HITS:
				pop()
				return
			G.fx.play(PerksToys.A_POW, position + Vector2(0.0, -r()), way, r() * 0.8, 0.16, {"flip": way.x < 0.0, "from": 1})
		if far >= PerksToys.SNOW_RANGE or not Cfg.ARENA.grow(8.0).has_point(position):
			pop()

	func pop() -> void:
		dead = true
		G.fx.play(PerksToys.A_POW, position + Vector2(0.0, -r()), way, r() * 1.9, 0.26, {"flip": way.x < 0.0})
		PerksToys._sfx(&"hit_light_2", 0.5, 0.7)

	func _draw() -> void:
		var q := r()
		shade(q * 1.05, lift)
		var u := rolled / (q * 1.57)
		var turn := fposmod(u, 1.0) * PI * 0.5 * side
		pic(PerksToys.A_BALL, int(u) % 4, Vector2(0.0, -q - lift), q * 1.03, Vector2.ONE, turn * 0.6)


static func _snow(p: Player) -> void:
	var s := {"b": null, "g": 0.0, "still": 0.0}
	p.keep(&"snow", func() -> Array:
		return [float(s.g), (s.b as Ball).way] if is_instance_valid(s.b) and not (s.b as Ball).dead else [], func(a: Array) -> void:
		if is_instance_valid(s.b):
			(s.b as Ball).dead = true
		s.b = null
		s.g = 0.0
		if a.is_empty():
			return
		var b := Ball.new()                # (he stands there: it rolls off by itself)
		b.way = a[1]
		b.g = float(a[0])
		s.b = b
		s.g = b.g
		_put(p, b, p.position + b.way * 18.0))
	p.on(&"update", func(dt: float) -> void:
		var b: Ball = s.b if is_instance_valid(s.b) and not (s.b as Ball).dead else null
		if b == null and s.b != null:
			s.b = null                     # the round took it
			s.g = 0.0
		if not _playing(p):
			if b != null:
				b.pop()
			s.b = null
			s.g = 0.0
			return
		var sp := p.vel.length()
		if sp >= Perks.RUN_SPEED:
			s.still = 0.0
			var d := p.vel / sp
			if b != null and d.dot(b.way) < -0.3 and float(s.g) >= SNOW_MIN * 2.0:
				_roll(p, b)                # he turned on his heel: the ball does not
				s.b = null
				s.g = 0.0
				return
			s.g = minf(float(s.g) + dt / SNOW_FULL, 1.0)
			if b == null and float(s.g) > 0.1:
				b = Ball.new()
				s.b = b
				b.way = d
				_put(p, b, p.position + d * 18.0)
			if b != null:
				b.way = b.way.slerp(d, 1.0 - exp(-14.0 * dt)) if b.way.dot(d) > -0.9 else d
				b.side = -1.0 if b.way.x < 0.0 else 1.0
				b.g = float(s.g)
			return
		s.still = float(s.still) + dt
		if float(s.still) < 0.07:
			return
		if b != null:
			if float(s.g) >= SNOW_MIN:
				_roll(p, b)
			else:
				b.pop()
		s.b = null
		s.g = 0.0, OWNER)


## It goes on the way he was running, to whoever stands there. Nobody there: he kicks it at the nearest one.
static func _roll(p: Player, b: Ball) -> void:
	b.free = true
	var best := -INF
	var way := b.way
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var v := e.position - b.position
		var l := v.length()
		if l > SNOW_RANGE or l < 1.0:
			continue
		var k := way.dot(v / l) - 0.55 * l / SNOW_RANGE
		if k > best:
			best = k
			b.way = v / l
	b.side = -1.0 if b.way.x < 0.0 else 1.0
	G.fx.dust(b.position, 3, 90.0)
	_sfx(&"dash", 0.35, 0.8)


# --- 동전 줍기: who falls loses a coin ------------------------------------------------------------------------------------

class Coin extends Toy:
	var from: Vector2
	var to: Vector2
	var seed_t: float = 0.0
	var got: Callable

	func run(dt: float) -> void:
		var hop := 0.0
		if age < 0.62:
			var u := age / 0.62
			position = from.lerp(to, Mx.ease(Mx.E.OUT_QUAD, u))
			# up, and twice off the floor
			if u < 0.5:
				hop = lerpf(24.0, 0.0, u / 0.5) + PerksToys._arc(u / 0.5, 46.0)
			elif u < 0.8:
				hop = PerksToys._arc((u - 0.5) / 0.3, 17.0)
			else:
				hop = PerksToys._arc((u - 0.8) / 0.2, 6.0)
		lift = hop
		if age < 0.3 or p.dead:
			return
		var v := p.position - position
		var l := v.length()
		if l <= PerksToys.COIN_TAKE:
			dead = true
			got.call(position + Vector2(0.0, -16.0))
			return
		if l <= PerksToys.COIN_PULL:
			position += v / l * minf(l, 380.0 * (1.15 - l / PerksToys.COIN_PULL) * dt)
			to = position
		if age >= PerksToys.COIN_LIFE:
			dead = true

	func _draw() -> void:
		var left := PerksToys.COIN_LIFE - age
		if left < 1.0 and int(left * 9.0) % 2 == 1:
			return
		shade(11.0, lift)
		var rate := 16.0 if age < 0.62 else 7.0
		pic(PerksToys.A_COIN, int((age + seed_t) * rate) % 4, Vector2(0.0, -lift - 13.0), 11.5, Vector2.ONE, 0.0, Pal.LIGHT, Brush.GOLD)


static func _coins(p: Player) -> void:
	var s := {"n": 0.0, "armed": false, "swing": 0, "at": -9.0, "run": 0}
	p.keep(&"coins", func() -> float: return float(s.n) + (10.0 if s.armed else 0.0), func(v: float) -> void:
		s.armed = v >= 10.0
		s.n = v - (10.0 if s.armed else 0.0))
	var got := func(at: Vector2) -> void:
		s.n = float(s.n) + p.stats.get_stat(&"fx_coins")
		s.run = int(s.run) % 5 + 1
		G.fx.play(A_GLINT, at, Vector2.UP, 17.0, 0.18, {"mode": Brush.GOLD})
		if float(s.n) >= 0.999 and not s.armed:
			s.n = maxf(float(s.n) - 1.0, 0.0)
			s.armed = true
			s.at = G.t
			s.run = 0
			_sfx(&"ui_ready", 0.7, 1.2)
		else:
			s.n = minf(float(s.n), 1.0)
			Sfx.play(&"orb_pickup", 0.45, 0.95 + 0.09 * float(s.run))
	_keep_out(p, &"coins_out", Coin, func(at: Vector2) -> Toy:
		var c := Coin.new()
		c.from = at
		c.to = at
		c.got = got
		return c)
	p.on(&"kill", func(_h: Hit, e: Enemy) -> void:
		var at := e.position
		p.world.defer(0.0, func() -> void:
			if _out(p, Coin).size() >= COIN_MAX:
				return
			var c := Coin.new()
			c.from = at
			var off := Vector2(30.0, 0.0).rotated(G.rng.randf() * TAU) * Vector2(1.0, 0.6)
			c.to = Mx.clamp_to_rect(at.move_toward(p.position, minf(COIN_TOSS, at.distance_to(p.position) * 0.4)) + off, Cfg.ARENA, Cfg.ARENA_PAD)
			c.seed_t = G.rng_fx.randf()
			c.got = got
			_put(p, c, at)), OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if h.src != &"basic" or h.echo:
			return
		if h.swing_id != 0 and h.swing_id == int(s.swing):
			h.force_crit = true                # (all of one swing; the glint is on the first)
			Tally.forced(h, &"stat:coins")
			h.extra[&"coin"] = false
			Perks._boost(h, COIN_MORE, &"stat:coins")
		elif s.armed:
			s.swing = h.swing_id
			h.force_crit = true
			Tally.forced(h, &"stat:coins")
			h.extra[&"coin"] = true
			Perks._boost(h, COIN_MORE, &"stat:coins")
			s.armed = float(s.n) >= 0.999      # (the full set that waited behind it is next)
			if s.armed:
				s.n = maxf(float(s.n) - 1.0, 0.0)
				s.at = G.t, OWNER)
	p.on(&"crit", func(h: Hit, e: Enemy) -> void:
		if h.extra.get(&"coin", false):
			G.fx.play(A_GLINT, e.chest(), Vector2.UP, 34.0, 0.22, {"mode": Brush.GOLD}), OWNER)
	# the lucky one: tossed up when it is full, spinning over his head until he spends it
	p.on(&"draw_world", func(ci: CanvasItem) -> void:
		if not s.armed or p.dead:
			return
		var t := G.t - float(s.at)
		var up := _arc(minf(t / 0.4, 1.0), 40.0)
		var k := 1.0 + 0.5 * maxf(0.0, 1.0 - t / 0.25)
		Brush.put(ci, A_COIN, int(G.t * (18.0 if t < 0.4 else 9.0)) % 4, 0, Vector2(0.0, -132.0 * p.big - up + 2.0 * sin(G.t * 5.0)), Vector2.RIGHT, 12.5 * k, Pal.LIGHT, Brush.GOLD), OWNER)


# --- 가위바위보: a hand is thrown at the start of the round -----------------------------------------------------------------

const RPS_WORD: Array[String] = ["바위! 방어", "가위! 공격 속도", "보! 스킬 충전"]


class Hand extends Toy:
	var kind: int = 0                # 0 rock, 1 scissors, 2 paper
	var opened: Callable
	var _open: bool = false
	var _beat: int = 0

	func run(_dt: float) -> void:
		position = p.position + Vector2(0.0, 1.0)
		if age >= PerksToys.RPS_OPEN and not _open:
			_open = true
			opened.call()
			G.fx.play(PerksToys.A_RAYS, position + Vector2(0.0, -176.0), Vector2.RIGHT, 40.0, 0.24)
			PerksToys._sfx(&"ui_ready", 0.7)
		var b := int(age / 0.24)
		if b != _beat and age < PerksToys.RPS_OPEN - 0.05:
			_beat = b
			PerksToys._sfx(&"ui_tap", 0.6, 0.8 + 0.1 * float(b))
		if age >= PerksToys.RPS_SHOW or p.dead:
			dead = true

	func _draw() -> void:
		var r := 34.0
		var at := Vector2(0.0, -166.0)            # (clear of the cook's hat)
		var turn := 0.0
		var sq := Vector2.ONE
		var f := 0
		if not _open:
			# it comes up out of nothing and is shaken: down on every beat
			var u := fposmod(age, 0.24) / 0.24
			var down := 1.0 - absf(1.0 - 2.0 * u)
			at.y += 22.0 * down
			turn = 0.42 * down
			r *= minf(1.0, 0.3 + age * 7.0)
			sq = Vector2(1.0 + 0.1 * down, 1.0 - 0.1 * down)
		else:
			f = kind
			var t := age - PerksToys.RPS_OPEN
			var k := exp(-9.0 * t) * cos(t * 30.0)
			sq = Vector2(1.0 - 0.22 * k, 1.0 + 0.3 * k)
			turn = 0.07 * sin(t * 9.0)
			var out := PerksToys.RPS_SHOW - age
			if out < 0.12:
				r *= out / 0.12
				at.y += 60.0 * (1.0 - out / 0.12)
		Brush.stamp(self, PerksToys.A_HAND, f, int(age * 8.0) % 2, at, Vector2.RIGHT.rotated(turn) * r * sq.x, Vector2.DOWN.rotated(turn) * r * sq.y, p.job_accent())


## Which hand it is belongs to the round, not to the moment: a resumed round shows the same one.
static func rps_of(p: Player, stage: int) -> int:
	var n := 3 if p.job != null and p.job.skill_label != "" else 2          # nothing to charge: rock or scissors
	return absi(hash([G.seed_base, stage, &"rps"])) % n


static func _rps(p: Player) -> void:
	var s := {"kind": -1}
	var off := func() -> void:
		s.kind = -1
		p.stats.remove(&"perk_rps")
	var play := func(kind: int) -> void:
		var v := p.stats.get_stat(&"fx_rps")
		s.kind = kind
		match kind:
			1: p.stats.add(&"perk_rps", &"aspd", v, "buff")
			2: p.stats.add(&"perk_rps", &"haste", v, "buff")
	p.keep(&"rps", func() -> int: return s.kind, func(kind: int) -> void:
		off.call()
		play.call(kind))
	p.on(&"stage_start", func(stage: int) -> void:
		off.call()
		p.world.defer(0.12, func() -> void:
			if p.dead or int(s.kind) >= 0 or not _out(p, Hand).is_empty():      # (a run that goes on: he has played already)
				return
			var h := Hand.new()
			h.kind = rps_of(p, stage)
			h.opened = func() -> void:
				play.call(h.kind)
				G.fx.text(p.position + Vector2(0.0, -234.0), RPS_WORD[h.kind], Pal.DARK, 24, 0.9)
			_put(p, h, p.position)), OWNER)
	p.on(&"stage_clear", func(_stage: int) -> void: off.call(), OWNER)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if int(s.kind) == 0:
			h.amount *= 1.0 - p.stats.get_stat(&"fx_rps"), OWNER)


# --- 허수아비: they take it for him ----------------------------------------------------------------------------------------

## It wears his hat and holds his weapon: the job's own drawings, hung on a stuffed shirt. World.lure points at it
## while it stands (the enemies round it aim at it, see World.lure_for).
class Crow extends Toy:
	const POP := 0.16
	var life: float = 1.6
	var fig: CardArt.Fig = null
	var _hit_t: float = -1.0
	var _down: float = -1.0
	var _j := Rig.Joints.new()
	var _jy: float = 0.0

	func run(dt: float) -> void:
		if _down >= 0.0:
			_down += dt
			dead = _down > 0.26
			return
		if _hit_t >= 0.0:
			_hit_t += dt
			if _hit_t > 0.5:
				_hit_t = -1.0
		if age >= life or p.dead:
			fall()
			return
		# what is thrown at him sticks in the straw
		for q: Projectile in p.world.projectiles:
			if q.team == 1 and not q.dead and not q.lob and q.position.distance_to(position) <= q.radius + 17.0:
				q.dead = true
				struck(q.vel)

	## A blow meant for him landed here.
	func struck(way: Vector2) -> void:
		if _down >= 0.0:
			return
		_hit_t = 0.0
		if absf(way.x) > 0.1:
			side = -1.0 if way.x < 0.0 else 1.0
		G.fx.play(PerksToys.A_CROW, position + Vector2(0.0, 18.0), Vector2.RIGHT, 60.0, 0.12, {"from": 4})
		PerksToys._sfx(&"hit_light_1", 0.5, 0.75)

	func fall() -> void:
		_down = maxf(_down, 0.0)
		if p.world.lure == self:
			p.world.lure = null

	func _draw() -> void:
		var R := PerksToys.SCARE_TALL
		shade(20.0)
		if _down >= 0.0:
			pic(PerksToys.A_CROW, 3 if _down < 0.11 else 4, Vector2.ZERO, R)
			return
		# it shoots up out of the ground, too tall, and settles; struck, it swings about its foot
		var up := minf(age / PerksToys.Crow.POP, 1.0)
		var over := exp(-8.0 * age) * cos(age * 32.0)
		var sq := Vector2(1.0 - 0.3 * over, (0.25 + 0.75 * up) * (1.0 + 0.34 * over * up))
		var turn := 0.035 * sin(age * 5.0)
		var f := boil(2, 5.0)
		if _hit_t >= 0.0:
			turn = side * 0.62 * exp(-5.5 * _hit_t) * cos(_hit_t * 21.0)
			f = 2 if _hit_t < 0.3 else f
		elif life - age < 0.35:
			turn += 0.09 * sin(age * 46.0)               # it will not hold much longer
		var ax := Vector2.RIGHT.rotated(turn)
		var ay := Vector2.DOWN.rotated(turn)
		var way := float(p.facing) if _hit_t < 0.0 else 1.0
		if _hit_t < 0.0:
			side = way
		var m := Transform2D(ax * sq.x * way, ay * sq.y, Vector2.ZERO)
		if fig != null:
			_wear(f)
			draw_set_transform_matrix(m)
			fig.job.draw_back(self, _j)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		Brush.stamp(self, PerksToys.A_CROW, f, 0, Vector2.ZERO, ax * sq.x * R * way, ay * sq.y * R, p.job_accent())
		if fig != null:
			draw_set_transform_matrix(m)
			fig.job.draw_front(self, _j)
			draw_set_transform_matrix(Transform2D.IDENTITY)

	## The joints of a figure, moved to where the straw man has them.
	func _wear(f: int) -> void:
		_j.copy_from(fig.j)
		var R := PerksToys.SCARE_TALL
		var hd := PerksToys.SCARE_HEAD * R + Vector2(0.0, 1.0 if f == 1 else 0.0)
		var nk := hd + Vector2(0.0, 15.0)
		var hp := Vector2(0.0, -38.0)
		var hand := PerksToys.SCARE_HAND * R
		_j.head_r = 13.0
		_j.head_ax = Vector2.UP
		_j.head_st = 1.0
		_j.w_f = 0.5
		_j.w_b = -0.4
		_j.p[Rig.J_HEAD] = hd
		_j.p[Rig.J_NECK] = nk
		_j.p[Rig.J_HIP] = hp
		_j.p[Rig.J_HP_F] = hp
		_j.p[Rig.J_HP_B] = hp
		for k: int in [Rig.J_SH, Rig.J_SH_F, Rig.J_SH_B]:
			_j.p[k] = nk + Vector2(0.0, 5.0)
		_j.p[Rig.J_HA_F] = hand
		_j.p[Rig.J_HA_B] = Vector2(-hand.x, hand.y)
		_j.p[Rig.J_EL_F] = (hand + nk) * 0.5
		_j.p[Rig.J_EL_B] = (Vector2(-hand.x, hand.y) + nk) * 0.5


static func _scare(p: Player) -> void:
	var crow := func(_at: Vector2) -> Toy:
		var c := Crow.new()
		c.life = p.stats.get_stat(&"fx_scare")
		c.fig = CardArt.fig_of(p.job.id, p.awakened) if p.job != null else null
		p.world.lure = c
		return c
	_keep_out(p, &"scare", Crow, crow)
	p.on(&"skill", func(_kind: StringName) -> void:
		# beside him and a little behind: it wears his hat and his face, and must not hide him while he stands and fights
		var at := Mx.clamp_to_rect(p.position + Vector2(-SCARE_ASIDE * float(p.facing), -8.0), Cfg.ARENA, Cfg.ARENA_PAD)
		p.world.defer(0.06, func() -> void:
			if p.dead:
				return
			for o in _out(p, Crow):
				(o as Crow).fall()
			_put(p, crow.call(at), at)
			G.fx.dust(at, 4, 110.0)
			_sfx(&"jump_land", 0.5, 1.5)), OWNER)


# --- 종이비행기 --------------------------------------------------------------------------------------------------------

class Dart extends Toy:
	const N := 16
	var who: int = 0
	var from: Vector2
	var to: Vector2
	var bend: Vector2
	var high: float = 60.0
	var _way := Vector2.RIGHT
	var _tail := PackedVector2Array()       # where it came by, in the world, oldest first
	var _pts := PackedVector2Array()

	func _init() -> void:
		_tail.resize(N)
		_pts.resize(N)

	func run(dt: float) -> void:
		var e := instance_from_id(who) as Enemy
		if e != null and not e.dead and e.targetable:
			to = e.position
			high = lerpf(high, e.body_h * 0.55 * e.draw_scale + e.z, 1.0 - exp(-5.0 * dt))
		var u := minf(age / PerksToys.PLANE_FLY, 1.0)
		u = lerpf(u, u * u, 0.35)
		var was := position + Vector2(0.0, -lift)
		position = from.lerp(to, u) + bend * sin(u * PI) + bend.orthogonal() * 0.12 * sin(u * TAU)
		lift = high + 26.0 * sin(u * PI) + 7.0 * sin(age * 9.0)
		var now := position + Vector2(0.0, -lift)
		if age <= 0.03:
			for i in N:
				_tail[i] = now
		elif G.frame % 2 == 0:
			for i in N - 1:
				_tail[i] = _tail[i + 1]
		_tail[N - 1] = now
		if now.distance_squared_to(was) > 0.3:
			_way = _way.slerp((now - was).normalized(), 1.0 - exp(-26.0 * dt)) if _way.dot(now - was) > -0.9 * now.distance_to(was) else (now - was).normalized()
		if u >= 1.0:
			dead = true
			G.fx.play(PerksToys.A_CRUMP, now, _way, 19.0, 0.24, {"flip": _way.x < 0.0})
			if e != null and not e.dead and e.targetable:
				var h := PerksToys._hit(PerksToys.T_PLANE, PerksToys.PLANE_MULT, 16.0)
				h.origin = now - _way * 30.0
				p.world.hit_one(e, h)

	func _draw() -> void:
		shade(12.0, lift)
		for i in N:
			_pts[i] = _tail[i] - position
		Brush.lay(self, PerksToys.A_TRAIL, int(age * 10.0) % 2, 0, _pts, 6.0, p.job_accent(), Brush.PLAIN, 0.0)
		Brush.put(self, PerksToys.A_PLANE, int(age * 9.0) % 3, 0, Vector2(0.0, -lift), _way, 21.0, p.job_accent(), Brush.PLAIN, 1.0, _way.x < 0.0)


## The last half second before it flies one sees him fold it.
static func _plane(p: Player) -> void:
	const FOLD := 0.5
	var s := {"u": 0.0, "fold": -1.0}
	# (one in the air when the run is left: the next one is folded already)
	p.keep(&"plane", func() -> float: return float(s.u) if _out(p, Dart).is_empty() else 1.0, func(v: float) -> void: s.u = v)
	p.on(&"update", func(dt: float) -> void:
		if not _playing(p):
			return
		s.u = float(s.u) + dt * p.stats.get_stat(&"fx_plane")
		var rate := maxf(p.stats.get_stat(&"fx_plane"), 0.01)
		var left := (1.0 - float(s.u)) / rate
		if left > FOLD:
			s.fold = -1.0
			return
		var e := _farthest(p)
		if e == null:
			s.u = 1.0 - FOLD * rate          # nobody there: it is not folded yet
			s.fold = -1.0
			return
		s.fold = 1.0 - left / FOLD
		if left > 0.0:
			return
		s.u = 0.0
		s.fold = -1.0
		var t := Dart.new()
		t.who = e.get_instance_id()
		t.from = p.position
		t.to = e.position
		t.high = 78.0
		var d := e.position - p.position
		t.bend = d.normalized().orthogonal() * PLANE_BEND * (1.0 if G.rng.randf() < 0.5 else -1.0) * clampf(d.length() / 320.0, 0.4, 1.0)
		# round by the side where there is more room
		if not Cfg.ARENA.has_point(p.position + d * 0.5 + t.bend):
			t.bend = -t.bend
		_put(p, t, p.position)
		_sfx(&"swing_3", 0.35, 1.6), OWNER)
	p.on(&"draw_world", func(ci: CanvasItem) -> void:
		var k := float(s.fold)
		if k >= 0.0 and not p.dead:
			var pop := 1.0 + 0.25 * maxf(0.0, 1.0 - fposmod(k * 3.0, 1.0) * 3.0)
			Brush.put(ci, A_FOLD, mini(int(k * 3.0), 2), 0, Vector2(float(p.facing) * 15.0, -122.0) * p.big, Vector2.RIGHT.rotated(0.1 * sin(k * 30.0)), 15.0 * pop, p.job_accent(), Brush.PLAIN), OWNER)


static func _farthest(p: Player) -> Enemy:
	var best: Enemy = null
	var top := 0.0
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable or not p.world.on_screen(e.position, -20.0):
			continue
		var d := e.position.distance_squared_to(p.position)
		if d > top:
			top = d
			best = e
	return best


# --- 아슬아슬: missed by a hair ---------------------------------------------------------------------------------------------

static func _close(p: Player) -> void:
	p.on(&"graze", func(_along: Vector2) -> void:
		var give := p.stats.get_stat(&"fx_close")
		p.cd_skill.refund(give)
		if not p.sub_skill.is_empty():
			p.cd_sub.refund(give)
		var hd := p.j.p[Rig.J_HEAD]
		var at := p.position + Vector2(hd.x * float(p.facing), hd.y - p.z)
		G.fx.play(A_SWEAT, at, Vector2.RIGHT, 29.0, 0.52, {"follow": p})
		p.world.defer(0.42, func() -> void:
			if p.dead:
				return
			var h2 := p.j.p[Rig.J_HEAD]
			var d := Vector2(float(p.facing), 0.0)
			G.fx.play(A_PHEW, p.position + Vector2(h2.x * d.x, h2.y + 5.0 - p.z) + d * 9.0, d, 27.0, 0.5, {"follow": p, "flip": d.x < 0.0})
			G.fx.text(p.position + Vector2(0.0, -136.0), CLOSE_WORD, Pal.DARK, 24, 0.7)), OWNER)
