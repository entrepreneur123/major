class_name PerksToysMore
## THE SECOND BOX OF PLAYTHINGS (see PerksToys for the laws and the helpers: these are made the same way, and
## their ids stand in PerksToys.IDS). These are the ones that have to do with HIM: something hangs on his belt,
## sits under his shoes, falls into his hands, or he makes a fuss.

const OWNER := &"perk"
const T_FLICK := &"toy_flick"
const T_PEBBLE := &"toy_pebble"
const T_SPRING := &"toy_spring"
# 풍선
const AIR_TALL := 23.0              # px of its page's radius
const AIR_ROPE := 88.0              # px of string from his belt to the knot
const AIR_NEAR := 135.0             # px round him: these are pushed off by the bang
const AIR_PUSH := 90.0
const AIR_STUN := 0.4
const AIR_WORD := "펑!"
# 용수철 신발
const SPRING_IN := 0.62             # so straight he has to run at the edge (1 = head-on) ...
const SPRING_SPEED := 130.0         # ... and so fast, px/s into it
const SPRING_HOLD := 0.075          # s it is pressed together
const SPRING_FLY := 0.40
const SPRING_FAR := 205.0
const SPRING_HIGH := 74.0
const SPRING_GAP := 2.5             # s on his feet before the next one: he cannot stay quick and tough by leaning on a wall
const SPRING_TIME := 1.0            # quicker and tougher so long after he landed (and in the air)
const SPRING_R := 120.0             # px round the spot where he comes down (x area): they are trodden on ...
const SPRING_KNOCK := 70.0          # ... and thrown back
const SPRING_WORD := "띠용!"
const FEET: Array[int] = [Rig.J_FT_B, Rig.J_FT_F]
# 별 줍기
const STAR_AT := 3.0                # s of the round before it falls
const STAR_LIFE := 8.0
const STAR_TAKE := 38.0
const STAR_PULL := 80.0
const STAR_FAR := Vector2(200.0, 340.0)     # px from him, at least and at most
# 딱밤
const FLICK_BIG := 48.0             # px of the hand's page radius
const FLICK_WAIT := 0.5             # s of the round before it comes
const FLICK_EVERY := 8.0            # s from one to the next
const FLICK_WORD := "딱!"
const FLICK_TAKES := 2              # so many who stand behind him he bowls over
const FLICK_ELITE := 0.5            # × the time (a boss shakes it off quicker still, see Enemy.stun)
# 돌멩이 줍기
const STONE_SEE := 440.0
const STONE_NEXT := 210.0           # px from the first head to the second
const STONE_KEEP := 6.0             # s after the throw: whoever did not pick it up has found another one
const STONE_TAKE := 36.0
const STONE_PULL := 74.0
const STONE_BACK := 0.62            # it bounces so much of the way back to him
# 깜짝 상자
const BOX_TIME := 10.0
const BOX_WAIT := 4.0               # s of the round: then it opens by itself
const BOX_TAKE := 46.0
const BOX_WORD: Array[String] = ["빠른 발!", "빠른 손!", "센 주먹!", "튼튼한 몸!"]
# 엄살
const OUCH_GAP := 5.0
const OUCH_NEAR := 190.0
const OUCH_MARKS := 6               # so many question marks at most
const OUCH_WORD := "아야!"
# 하나 둘 셋
const THREE_WORD: Array[String] = ["하나", "둘", "셋!"]

static var A_AIR := Brush.art(&"toys", &"air")
static var A_BANG := Brush.art(&"toys", &"bang")
static var A_CORD := Brush.art(&"toys", &"cord")
static var A_COIL := Brush.art(&"toys", &"coil")
static var A_TREAD := Brush.art(&"toys", &"tread")
static var A_BOING := Brush.art(&"toys", &"boing")
static var A_STAR := Brush.art(&"toys", &"star")
static var A_STAIL := Brush.art(&"toys", &"stail")
static var A_FLICK := Brush.art(&"toys", &"flick")
static var A_DAZE := Brush.art(&"toys", &"daze")
static var A_STONE := Brush.art(&"toys", &"stone")
static var A_LUMP := Brush.art(&"toys", &"lump")
static var A_BOX := Brush.art(&"toys", &"box")
static var A_LID := Brush.art(&"toys", &"lid")
static var A_GOODS := Brush.art(&"toys", &"goods")
static var A_CONF := Brush.art(&"toys", &"conf")
static var A_TEARS := Brush.art(&"toys", &"tears")
static var A_HUH := Brush.art(&"toys", &"huh")
static var A_TALLY := Brush.art(&"toys", &"tally")
static var A_STAMP := Brush.art(&"toys", &"stamp")


static func start(id: StringName, p: Player) -> bool:
	match id:
		&"balloon": _balloon(p)
		&"spring": _spring(p)
		&"star": _star(p)
		&"flick": _flick(p)
		&"pebble": _pebble(p)
		&"giftbox": _giftbox(p)
		&"ouch": _ouch(p)
		&"three": _three(p)
		_:
			return false
	return true


## The colour of his things: his job's. Who has none yet gets grey ones, or their faces would be ink on ink.
static func tone(p: Player) -> Color:
	var c := p.job_accent()
	return Pal.MID if c == Pal.HERO else c


# --- 풍선: it hangs on his belt until somebody hits him --------------------------------------------------------------------

class Air extends PerksToys.Toy:
	const PUFF := 0.26                  # one breath; three of them fill it
	const SIZE: Array[float] = [0.2, 0.48, 0.74, 1.0]
	const FALL := 0.34                  # what is left of it, the string, comes down in this
	var knot := Vector2.ZERO            # in the world, its height counted in
	var v := Vector2.ZERO
	var turn: float = 0.0
	var fear: float = 0.0
	var off: float = -1.0
	var _pts := PackedVector2Array()

	func _init() -> void:
		_pts.resize(7)

	func belt() -> Vector2:
		return p.to_world(p.j.p[Rig.J_HIP] + Vector2(-5.0, -3.0))

	func middle() -> Vector2:
		return knot + Vector2.UP.rotated(turn) * PerksToysMore.AIR_TALL * 0.92

	func run(dt: float) -> void:
		position = p.position + Vector2(0.0, -1.0)
		if off >= 0.0:
			off += dt
			dead = off >= FALL
			return
		var way := float(p.facing)
		if age < PUFF * 3.0:
			# he blows it up ...
			knot = p.to_world(p.j.p[Rig.J_HEAD] + Vector2(p.j.head_r + 3.0, 4.0))
			turn = way * 1.35
			v = Vector2(way * 150.0, -260.0)
			return
		# ... and lets go: it stands over his shoulder on its string and comes after him
		var from := belt()
		var to := from + Vector2(-way * 24.0, -70.0 + 4.0 * sin(age * 2.7))
		v += ((to - knot) * 62.0 - v * 7.5) * dt
		knot += v * dt
		var d := knot - from
		var l := d.length()
		if l > PerksToysMore.AIR_ROPE:
			d /= l
			knot = from + d * PerksToysMore.AIR_ROPE
			v -= d * maxf(v.dot(d), 0.0)
		turn = lerp_angle(turn, (knot - from).angle() + PI * 0.5, 1.0 - exp(-10.0 * dt))
		fear = move_toward(fear, 1.0 if p.world.nearest_enemy(p.position, 120.0) != null else 0.0, dt * 6.0)

	func burst() -> void:
		G.fx.play(PerksToysMore.A_BANG, middle(), Vector2.RIGHT, 50.0, 0.32, {"col": PerksToysMore.tone(p)})
		off = 0.0
		queue_redraw()

	func _draw() -> void:
		var a := belt() - position
		var b := knot - position
		if off >= 0.0:
			var u := off / FALL
			b = b.lerp(a + Vector2(-float(p.facing) * 16.0, 34.0), u * u)
		var r := PerksToysMore.AIR_TALL
		if off >= 0.0 or age >= PUFF * 3.0:
			var slack := maxf(0.0, PerksToysMore.AIR_ROPE - a.distance_to(b)) * 0.55
			var m := (a + b) * 0.5 + Vector2(-float(p.facing) * (4.0 + slack * 0.3), slack)
			for i in 7:
				var u := float(i) / 6.0
				_pts[i] = a.lerp(m, u).lerp(m.lerp(b, u), u)
			Brush.lay(self, PerksToysMore.A_CORD, 0, 0, _pts, 4.6, p.job_accent(), Brush.PLAIN, 0.0)
		if off >= 0.0:
			return
		var sq := Vector2(1.0 + 0.035 * sin(age * 7.0), 1.0 - 0.035 * sin(age * 7.0))
		var f := boil(2, 5.0)
		var t := turn
		if age < PUFF * 3.0:
			var n := int(age / PUFF)
			var u := fposmod(age, PUFF) / PUFF
			r *= lerpf(SIZE[n], SIZE[n + 1], Mx.ease(Mx.E.OUT_BACK, minf(u * 1.6, 1.0)))
		elif fear > 0.5:
			f = 2
			t += 0.05 * sin(age * 55.0)
		pic(PerksToysMore.A_AIR, f, b + Vector2.UP.rotated(t) * r * 0.92, r, sq, t, PerksToysMore.tone(p))


static func _balloon(p: Player) -> void:
	var s := {"gone": false, "t": null}
	p.keep(&"balloon", func() -> float: return float(s.gone), func(v: float) -> void:
		s.gone = v > 0.5
		if s.gone and is_instance_valid(s.t):
			(s.t as Air).dead = true)
	p.on(&"stage_start", func(_stage: int) -> void: s.gone = false, OWNER)
	p.on(&"update", func(_dt: float) -> void:
		if s.gone or p.dead or (is_instance_valid(s.t) and not (s.t as Air).dead):
			return
		var t := Air.new()
		s.t = t
		PerksToys._put(p, t, p.position), OWNER)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if s.gone or h.amount <= 0.0:
			return
		s.gone = true
		h.amount *= 1.0 - p.stats.get_stat(&"fx_balloon")
		if is_instance_valid(s.t):
			(s.t as Air).burst()
			G.fx.text((s.t as Air).middle() + Vector2(0.0, -34.0), AIR_WORD, Pal.DARK, 28, 0.6)
		PerksToys._sfx(&"mark_pop", 0.9, 0.6)
		p.world.defer(0.0, func() -> void:
			for e: Enemy in p.world.enemies_in_circle(p.position, AIR_NEAR):
				if e.dead:
					continue
				var d := e.position - p.position
				if d.length_squared() < 1.0:
					d = Vector2(float(p.facing), 0.0)
				if not e.leads():
					e.knockback(d, AIR_PUSH * (0.4 if PerksToys._big(e) else 1.0), 18.0)
				e.stun(AIR_STUN)), OWNER)


# --- 용수철 신발: the edge of the floor throws him back ---------------------------------------------------------------------

## Which edge he is pushing against (the way out of the floor), ZERO = none.
static func _edge(p: Player, way: Vector2) -> Vector2:
	var lo := Cfg.ARENA.position + Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	var hi := Cfg.ARENA.end - Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	var n := Vector2.ZERO
	if way.x < 0.0 and p.position.x <= lo.x + 0.5:
		n.x = -1.0
	elif way.x > 0.0 and p.position.x >= hi.x - 0.5:
		n.x = 1.0
	if way.y < 0.0 and p.position.y <= lo.y + 0.5:
		n.y = -1.0
	elif way.y > 0.0 and p.position.y >= hi.y - 0.5:
		n.y = 1.0
	if n.x != 0.0 and n.y != 0.0:                       # a corner: the edge he runs at harder
		if absf(way.x) >= absf(way.y):
			n.y = 0.0
		else:
			n.x = 0.0
	return n


static func _spring(p: Player) -> void:
	# t: seconds since the edge (-1 = on his feet) · was: how he ran a step ago · on: the edge · way: where he is flung
	var s := {"t": -1.0, "was": Vector2.ZERO, "on": Vector2.ZERO, "way": Vector2.ZERO, "from": Vector2.ZERO, "until": -1.0, "next": 0.0, "puff": 0.0}
	p.keep_vars(&"spring", s, [], ["until", "next"])
	p.on(&"stage_start", func(_stage: int) -> void: s.t = -1.0, OWNER)
	p.on(&"update", func(dt: float) -> void:
		var was: Vector2 = s.was
		s.was = p.vel
		if float(s.t) >= 0.0:
			s.t = float(s.t) + dt
			_spring_fly(p, s)
			return
		if G.t < float(s.until):
			# the wind of it
			s.puff = float(s.puff) + dt
			if float(s.puff) > 0.09 and p.vel.length_squared() > 22500.0:
				s.puff = 0.0
				var d := p.vel.normalized()
				var up := Vector2(0.0, -16.0 - 44.0 * G.rng_fx.randf())
				G.fx.play_line(PerksToys.A_SKID, p.position - d * 62.0 + up, p.position - d * 20.0 + up, 10.0, 0.14, {"under": true})
		if not PerksToys._playing(p) or p.stun_t > 0.0 or G.t < float(s.next) or not Pad.steering() or p.acting() and p.act.get("kind", &"") != &"basic":
			return
		var l := was.length()
		if l < SPRING_SPEED:
			return
		var on := _edge(p, was)
		if on == Vector2.ZERO or was.dot(on) < SPRING_SPEED or was.dot(on) < SPRING_IN * l:
			return
		s.t = 0.0
		s.on = on
		s.from = p.position
		s.way = (was / l).bounce(on)
		s.until = G.t + SPRING_HOLD + SPRING_FLY + SPRING_TIME
		p.pop_squash(1.35, 0.62), OWNER)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if G.t < float(s.until):
			h.amount *= 1.0 - p.stats.get_stat(&"fx_spring"), OWNER)
	p.on(&"draw_front", func(ci: CanvasItem, j: Rig.Joints) -> void:
		if p.dead:
			return
		var col := tone(p)
		for k in FEET:
			var ft := j.p[k]
			var f := 0 if ft.y < -5.0 else 1               # (the one he stands on is pressed together)
			var r := 7.5
			if float(s.t) >= 0.0:
				f = 1 if float(s.t) < SPRING_HOLD else 2
				r = 9.0
			Brush.put(ci, A_TREAD, f, 0, ft + Vector2(1.0, 0.5), Vector2.RIGHT, r, col), OWNER)
	p.on(&"draw_world", func(ci: CanvasItem) -> void:
		var t := float(s.t) - SPRING_HOLD
		if float(s.t) < 0.0 or t > 0.2 or p.dead:
			return
		# the big one: from the edge to the sole of his shoe, and it comes after him
		var on: Vector2 = s.on
		var wall: Vector2 = (s.from as Vector2) + on * Cfg.ARENA_PAD - p.position + Vector2(0.0, p.z - (20.0 if on.x != 0.0 else 0.0))
		var foot := Vector2(0.0, -20.0 if on.x != 0.0 else -4.0)
		var u := clampf((t - 0.09) / 0.11, 0.0, 1.0)
		wall = wall.lerp(foot, u * u)
		if wall.distance_squared_to(foot) > 60.0:
			Brush.line(ci, A_COIL, int(G.t * 14.0) % 2, 0, foot, wall, 30.0, tone(p)), OWNER)


static func _spring_fly(p: Player, s: Dictionary) -> void:
	var t := float(s.t) - SPRING_HOLD
	if p.dead or p.input_locked or p.stun_t > 0.0 or p.acting() and p.act.get("kind", &"") != &"basic":
		s.t = -1.0                                       # struck, or he does something else: he drops
		s.next = G.t + SPRING_GAP
		return
	var way: Vector2 = s.way
	if t < 0.0:
		p.position = s.from
		p.vel = Vector2.ZERO
		return
	if t - G.dt < 0.0:
		var on: Vector2 = s.on
		var at: Vector2 = (s.from as Vector2) + on * (Cfg.ARENA_PAD - 4.0) + Vector2(0.0, -20.0 if on.x != 0.0 else -2.0)
		G.fx.play(A_BOING, at, -on, 62.0, 0.26, {"col": tone(p)})
		G.fx.text(p.position + Vector2(-on.x * 26.0, -128.0), SPRING_WORD, Pal.DARK, 28, 0.6)
		PerksToys._sfx(&"dash", 0.6, 1.5)
		p.pop_squash(0.74, 1.34)
		p.stats.add(&"perk_spring", &"move", p.stats.get_stat(&"fx_spring"), "buff", float(s.until))
	var u := minf(t / SPRING_FLY, 1.0)
	p.position = Mx.clamp_to_rect((s.from as Vector2) + way * SPRING_FAR * (1.0 - pow(1.0 - u, 1.6)), Cfg.ARENA, Cfg.ARENA_PAD)
	p.z = PerksToys._arc(u, SPRING_HIGH)
	p.vz = 0.0
	p.vel = way * p.stats.get_stat(&"move")
	if not p.acting() and absf(way.x) > 0.3:
		p.face_dir(way)
	if u >= 1.0:
		s.t = -1.0
		s.next = G.t + SPRING_GAP
		p.z = 0.0
		p.pop_squash(1.3, 0.7)
		G.fx.dust(p.position, 4, 120.0)
		PerksToys._sfx(&"jump_land", 0.35, 1.3)
		Prisms._nova(p, SPRING_R, p.stats.get_stat(&"fx_spring_dmg"), 0.0, SPRING_KNOCK, T_SPRING)


# --- 별 줍기: one falls every round -----------------------------------------------------------------------------------------

class Fallen extends PerksToys.Toy:
	const DROP := 0.62
	const HIGH := 620.0
	var got: Callable
	var lost: Callable
	var _down: bool = false

	func run(dt: float) -> void:
		if age < DROP:
			var u := age / DROP
			lift = HIGH * (1.0 - u * lerpf(0.75, 1.0, u))
			return
		var t := age - DROP
		if not _down:
			_down = true
			G.fx.play(PerksToys.A_BUMP, position, Vector2.RIGHT, 34.0, 0.24, {"col": PerksToysMore.tone(p)})
			G.fx.play(PerksToys.A_GLINT, position + Vector2(0.0, -20.0), Vector2.UP, 34.0, 0.24, {"mode": Brush.GOLD})
			PerksToys._sfx(&"jump_land", 0.45, 1.6)
		# it bounces, then it cannot lie still
		if t < 0.36:
			lift = PerksToys._arc(t / 0.36, 34.0)
		elif t < 0.58:
			lift = PerksToys._arc((t - 0.36) / 0.22, 13.0)
		else:
			var h := fposmod(t - 0.58, 1.1)
			lift = PerksToys._arc((h - 0.76) / 0.34, 15.0) if h > 0.76 else 0.0
		if p.dead:
			return
		var v := p.position - position
		var l := v.length()
		if t > 0.1 and l <= PerksToysMore.STAR_TAKE:
			dead = true
			got.call(position + Vector2(0.0, -22.0))
			return
		if t > 0.1 and l <= PerksToysMore.STAR_PULL:
			position += v / l * minf(l, 260.0 * dt)
		if t >= PerksToysMore.STAR_LIFE:
			dead = true
			lost.call()
			G.fx.play(PerksToys.A_GLINT, position + Vector2(0.0, -16.0), Vector2.UP, 18.0, 0.2, {"mode": Brush.GOLD})

	func _draw() -> void:
		var r := 21.0
		if age < DROP:
			# it comes down slanting; where it will land one sees its shadow
			var at := Vector2(lift * 0.34, -lift - r)
			Brush.shade(self, Vector2.ZERO, 20.0 * age / DROP, 6.4 * age / DROP, Pal.a(Pal.DARK, 0.14))
			var way := Vector2(-0.34, 1.0).normalized()
			Brush.line(self, PerksToysMore.A_STAIL, int(age * 14.0) % 2, 0, at - way * 150.0, at - way * 4.0, 38.0, Pal.LIGHT, Brush.GOLD)
			pic(PerksToysMore.A_STAR, 0, at, r, Vector2.ONE, age * 13.0, Pal.LIGHT, Brush.GOLD)
			return
		var t := age - DROP
		var left := PerksToysMore.STAR_LIFE - t
		if left < 2.0 and int(left * 8.0) % 2 == 1:
			return
		shade(18.0, lift * 2.0)
		var sq := Vector2.ONE
		if lift < 2.0:
			var k := maxf(0.0, 1.0 - fposmod(t - 0.58, 1.1) / 0.24) if t > 0.58 else maxf(0.0, 1.0 - t / 0.08)
			var low := smoothstep(0.62, 0.76, fposmod(t - 0.58, 1.1)) if t > 0.58 else 0.0
			sq = Vector2(1.0 + 0.24 * k + 0.16 * low, 1.0 - 0.26 * k - 0.2 * low)
		pic(PerksToysMore.A_STAR, boil(2, 4.0), Vector2(0.0, -lift - r * 0.86 * sq.y), r, sq, 0.0, Pal.LIGHT, Brush.GOLD)
		if fposmod(t, 0.9) < 0.24:
			var g := Vector2(15.0, -lift - 32.0).rotated(0.0) if int(t / 0.9) % 2 == 0 else Vector2(-16.0, -lift - 24.0)
			Brush.put(self, PerksToys.A_GLINT, int(fposmod(t, 0.9) / 0.08), 0, g, Vector2.UP, 9.0, Pal.LIGHT, Brush.GOLD)


## Where it falls: some way off, never under the buttons.
static func _star_spot(p: Player) -> Vector2:
	var room := Cfg.FIELD.intersection(Cfg.ARENA).grow(-34.0)
	var best := p.position
	var top := -INF
	for i in 10:
		var at := p.position + Vector2.RIGHT.rotated(G.rng.randf() * TAU) * G.rng.randf_range(STAR_FAR.x, STAR_FAR.y)
		var q := Mx.clamp_to_rect(at, room, 0.0)
		var good := -at.distance_to(q) - maxf(0.0, STAR_FAR.x - q.distance_to(p.position)) * 2.0
		if good > top:
			top = good
			best = q
	return best


static func _star(p: Player) -> void:
	# u: seconds of this round · done: 0 it has not come yet, 1 he has it, 2 it is over
	var s := {"u": 0.0, "done": 0, "at": -9.0, "x": 0.0, "y": 0.0}
	var on := func() -> void:
		s.done = 1
		s.at = G.t
		p.stats.add(&"perk_star", &"dmg_mul", p.stats.get_stat(&"fx_star"), "buff")
	var off := func() -> void: p.stats.remove(&"perk_star")
	p.keep(&"star", func() -> float: return float(s.done), func(v: float) -> void:
		off.call()
		s.done = int(v)
		if s.done == 1:
			on.call())
	p.keep_vars(&"star_at", s, ["u"])
	p.on(&"stage_start", func(_stage: int) -> void:
		off.call()
		s.u = 0.0
		s.done = 0, OWNER)
	p.on(&"stage_clear", func(_stage: int) -> void:
		off.call()
		if s.done == 0:
			for t in PerksToys._out(p, Fallen):
				t.dead = true
		s.done = 2, OWNER)
	var got := func(at: Vector2) -> void:
		on.call()
		G.fx.play(PerksToys.A_GLINT, at, Vector2.UP, 44.0, 0.26, {"mode": Brush.GOLD})
		PerksToys._sfx(&"ui_ready", 0.8, 1.35)
	var star := func(_at: Vector2) -> Fallen:
		var t := Fallen.new()
		t.got = got
		t.lost = func() -> void: s.done = 2
		return t
	PerksToys._keep_out(p, &"star_out", Fallen, star)
	p.on(&"update", func(dt: float) -> void:
		if s.done != 0 or not PerksToys._playing(p):
			return
		s.u = float(s.u) + dt
		if float(s.u) < STAR_AT or p.world.nearest_enemy(p.position) == null or not PerksToys._out(p, Fallen).is_empty():
			return
		var at := _star_spot(p)
		PerksToys._put(p, star.call(at), at)
		PerksToys._sfx(&"swing_3", 0.4, 1.9), OWNER)
	# he keeps it: it runs after him at his shoulder
	p.on(&"draw_world", func(ci: CanvasItem) -> void:
		if s.done != 1 or p.dead:
			return
		var t := G.t - float(s.at)
		var to := Vector2(-float(p.facing) * 27.0, -92.0) * p.big
		var k := minf(t / 0.3, 1.0)
		var at := Vector2(to.x * k, to.y - PerksToys._arc(k, 46.0) + 3.0 * sin(t * 4.0))
		if k >= 1.0:
			at = to + Vector2(2.0 * sin(t * 2.3), 3.0 * sin(t * 4.0))
		Brush.put(ci, A_STAR, 2 if fposmod(t, 2.4) < 0.1 else int(t * 4.0) % 2, 0, at, Vector2.RIGHT, 10.5 + 7.0 * (1.0 - k), Pal.LIGHT, Brush.GOLD), OWNER)


# --- 딱밤: somebody big does not like the nearest one ------------------------------------------------------------------------

static func _brow(e: Enemy) -> Vector2:
	return Vector2(0.0, -e.body_h * e.draw_scale * 0.84 - e.z)


class Finger extends PerksToys.Toy:
	const IN := 0.26
	const HOLD := 0.36
	const OUT := 0.42
	var who: int = 0
	var way := Vector2.RIGHT            # to the forehead
	var sec: float = 2.0
	var mult: float = 1.0
	var struck: Callable
	var _hit: bool = false
	var _head := Vector2.ZERO           # in the world
	var _bowl: int = 0

	func run(_dt: float) -> void:
		var e := instance_from_id(who) as Enemy
		var live := e != null and not e.dead
		if not _hit:
			if not live:
				dead = true
				return
			_head = e.position + PerksToysMore._brow(e)
			position = e.position + Vector2(0.0, 2.0)
			if age >= IN + HOLD:
				_hit = true
				_bowl = PerksToysMore.FLICK_TAKES
				struck.call()
				_flick(e)
			return
		if e != null and _bowl > 0 and not PerksToys._big(e) and age < IN + HOLD + 0.24:
			for o: Enemy in p.world.enemies:
				if o != e and PerksToys._may_slip(o) and not PerksToys._big(o) and o.position.distance_to(e.position) <= e.radius + o.radius + 10.0:
					_bowl -= 1
					PerksToys._fall(p, o, o.position, 0, false)
					break
		dead = age >= IN + HOLD + OUT

	func _flick(e: Enemy) -> void:
		var big := PerksToys._big(e)
		var t := sec * (PerksToysMore.FLICK_ELITE if big and not e.leads() else 1.0)
		e.stun(t)
		e.hit_blink(Pal.LIGHT, Pal.STRUCK, 0.034)
		e.hit_squash(way, 0.3)
		e.hit_reel(way, 0.5)
		if not e.leads():
			e.knockback(way, 40.0 if big else 120.0, 24.0)
		var d := PerksToysMore.Dizzy.new()
		d.who = who
		d.life = e.stun_t
		PerksToys._put(p, d, e.position)
		p.world.hit_one(e, PerksToys._hit(PerksToysMore.T_FLICK, mult, 0.0))
		G.fx.play(PerksToys.A_POW, _head, way, 30.0, 0.2, {"flip": way.x < 0.0, "col": PerksToysMore.tone(p)})
		G.fx.text(_head + Vector2(0.0, -40.0), PerksToysMore.FLICK_WORD, Pal.DARK, 38, 0.6)
		G.fx.shake(0.2, 0.4)
		G.fx.hitstop(0.05)
		PerksToys._sfx(&"kill", 0.7, 1.5)

	func _draw() -> void:
		var R := PerksToysMore.FLICK_BIG
		var at := _head - position - way * R * 1.16
		var f := 0
		var turn := 0.0
		if age < IN:
			at -= way * 220.0 * (1.0 - Mx.ease(Mx.E.OUT_BACK, age / IN))
		elif not _hit:
			var u := (age - IN) / HOLD
			f = 0 if u < 0.3 else 1
			at -= way * 12.0 * u
			at += Vector2(sin(age * 90.0), cos(age * 77.0)) * 1.8 * u
		else:
			var t := age - IN - HOLD
			f = 2 if t < 0.13 else 3
			at += way * 9.0 * exp(-14.0 * t)
			if t > 0.24:
				at -= way * 260.0 * Mx.ease(Mx.E.IN_CUBIC, (t - 0.24) / (OUT - 0.24))
			turn = -0.12 * exp(-8.0 * t)
		var sx := signf(way.x)
		var ax := Vector2(sx, 0.0).rotated(turn * sx) * R
		var ay := Vector2.DOWN.rotated(turn * sx) * R
		Brush.stamp(self, PerksToysMore.A_FLICK, f, 0, at, ax, ay, PerksToysMore.tone(p))


## It goes round over his head for as long as he does not know where he is.
class Dizzy extends PerksToys.Toy:
	var who: int = 0
	var life: float = 1.0
	var _top := Vector2.ZERO

	func run(_dt: float) -> void:
		var e := instance_from_id(who) as Enemy
		if e == null or e.dead or age >= life:
			dead = true
			return
		position = e.position + Vector2(0.0, 1.0)
		_top = Vector2(sin(age * 6.0) * 2.5, -e.body_h * e.draw_scale - e.z - 7.0)

	func _draw() -> void:
		var k := minf(1.0, age * 8.0) * minf(1.0, (life - age) * 7.0)
		pic(PerksToysMore.A_DAZE, int(age * 9.0) % 3, _top, 17.0 * k, Vector2.ONE, 0.09 * sin(age * 5.0), PerksToysMore.tone(p))


static func _flick(p: Player) -> void:
	var s := {"due": false, "u": 0.0}
	p.keep(&"flick", func() -> float: return float(s.due), func(v: float) -> void: s.due = v > 0.5)
	p.keep_vars(&"flick_at", s, ["u"])
	p.on(&"stage_start", func(_stage: int) -> void:
		s.due = true
		s.u = 0.0, OWNER)
	p.on(&"stage_clear", func(_stage: int) -> void: s.due = false, OWNER)
	p.on(&"update", func(dt: float) -> void:
		if not PerksToys._playing(p):
			return
		s.u = float(s.u) + dt
		if not s.due and float(s.u) >= FLICK_EVERY:
			s.due = true
		if not s.due or float(s.u) < FLICK_WAIT or not PerksToys._out(p, Finger).is_empty():
			return
		var e := p.world.nearest_enemy(p.position)
		if e == null or not p.world.on_screen(e.position, -20.0):
			return
		var t := Finger.new()
		t.who = e.get_instance_id()
		# from the side he looks to, unless there is no room for it
		var x := float(e.facing)
		if (e.position.x + x * 150.0) * x > Cfg.VIEW.get_center().x * x + Cfg.VIEW.size.x * 0.5:
			x = -x
		t.way = Vector2(-x, 0.0)
		t.sec = p.stats.get_stat(&"fx_flick")
		t.mult = p.stats.get_stat(&"fx_flick_dmg")
		t.struck = func() -> void:
			s.due = false
			s.u = 0.0
		if not e.leads():
			e.stare(Finger.IN + Finger.HOLD)            # he wonders what that is
		PerksToys._put(p, t, e.position)
		PerksToys._sfx(&"swing_2", 0.4, 0.7), OWNER)


# --- 돌멩이 줍기: one pebble, thrown again and again ---------------------------------------------------------------------------

class Stone extends PerksToys.Toy:
	const HOP: Array[float] = [0.2, 0.32, 0.46]
	const UP: Array[float] = [6.0, 52.0, 74.0]
	var who: int = 0
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var h0: float = 60.0
	var h1: float = 50.0
	var leg: int = 0                    # 0 to the first head, 1 to the second, 2 back to him, 3 it lies there
	var t: float = 0.0
	var got: Callable
	var _spin: float = 0.0

	func run(dt: float) -> void:
		t += dt
		if leg == 3:
			_lie(dt)
			return
		var e := instance_from_id(who) as Enemy if leg < 2 else null
		if e != null and not e.dead:
			to = e.position + Vector2(0.0, 1.0)
			h1 = -PerksToysMore._brow(e).y + 6.0
		var u := minf(t / HOP[leg], 1.0)
		position = from.lerp(to, u)
		lift = lerpf(h0, h1, u) + PerksToys._arc(u, UP[leg])
		_spin += dt * (17.0 if leg < 2 else 11.0)
		if u < 1.0:
			return
		if leg == 2:
			leg = 3
			t = 0.0
			G.fx.dust(position, 2, 60.0)
			PerksToys._sfx(&"hit_light_1", 0.25, 1.9)
			return
		var next: Enemy = null
		if e != null and not e.dead and e.targetable:
			_knock(e)
			if leg == 0:
				next = p.world.nearest_enemy(e.position, PerksToysMore.STONE_NEXT, e)
				if next == null and not e.dead:
					next = e                      # nobody near: it comes down on the same head
		elif leg == 0:
			next = p.world.nearest_enemy(position, PerksToysMore.STONE_NEXT)
		from = position
		h0 = lift
		t = 0.0
		if next != null:
			leg = 1
			who = next.get_instance_id()
			return
		leg = 2
		h1 = 0.0
		var side_ := Vector2(0.0, (G.rng.randf() - 0.5) * 70.0)      # (he walks there for it: no die of the looks)
		to = Mx.clamp_to_rect(position.lerp(p.position, PerksToysMore.STONE_BACK) + side_, Cfg.ARENA, Cfg.ARENA_PAD)

	func _knock(e: Enemy) -> void:
		var h := PerksToys._hit(PerksToysMore.T_PEBBLE, p.stats.get_stat(&"fx_pebble"), 12.0)
		h.origin = from
		p.world.hit_one(e, h)
		PerksToys._sfx(&"hit_light_2", 0.5, 1.35 if leg == 0 else 1.7)
		if not e.dead:
			G.fx.play(PerksToysMore.A_LUMP, e.position + Vector2(0.0, -e.body_h * e.draw_scale - e.z + 3.0), Vector2.RIGHT, 17.0, 0.7, {"follow": e, "col": PerksToysMore.tone(p)})

	func _lie(dt: float) -> void:
		lift = PerksToys._arc(t / 0.2, 11.0) if t < 0.2 else 0.0
		if t < 0.2:
			_spin += dt * 9.0
		if p.dead or t < 0.05:
			return
		var v := p.position - position
		var l := v.length()
		if l <= PerksToysMore.STONE_TAKE:
			dead = true
			got.call(true)
		elif l <= PerksToysMore.STONE_PULL:
			position += v / l * minf(l, 300.0 * dt)
			_spin += dt * 14.0
		elif age >= PerksToysMore.STONE_KEEP:
			dead = true
			got.call(false)

	func _draw() -> void:
		var r := 10.5
		shade(10.0, lift)
		if leg == 3 and t > 0.3 and fposmod(t, 1.0) < 0.2:
			Brush.put(self, PerksToys.A_GLINT, int(fposmod(t, 1.0) / 0.07), 0, Vector2(8.0, -21.0), Vector2.UP, 9.0, PerksToysMore.tone(p))
		pic(PerksToysMore.A_STONE, int(_spin) % 3, Vector2(0.0, -lift - r * 0.8), r, Vector2.ONE, 0.0, PerksToysMore.tone(p))


static func _pebble(p: Player) -> void:
	var s := {"have": true, "at": 0.0, "stone": null}
	var got := func(picked: bool) -> void:
		s.have = true
		s.at = G.t
		if picked:
			PerksToys._sfx(&"orb_pickup", 0.4, 0.8)
	p.on(&"basic_swing", func(_swing: int, _tag: StringName) -> void:
		if not s.have or p.dead:
			return
		var e := p.aim_target
		if e == null or not p.world.enemies.has(e) or e.dead or not e.targetable:
			e = p.world.nearest_enemy(p.position, STONE_SEE)
		if e == null:
			return
		s.have = false
		var t := Stone.new()
		s.stone = t
		t.who = e.get_instance_id()
		t.from = p.position
		t.to = e.position
		t.h0 = 62.0 + p.z
		t.got = got
		PerksToys._put(p, t, p.position), OWNER)
	p.on(&"update", func(_dt: float) -> void:
		if not s.have and not (is_instance_valid(s.stone) and not (s.stone as Stone).dead):
			got.call(false), OWNER)                      # (the round took it)
	# ready to throw: he plays with it, up and down over his free hand
	p.on(&"draw_front", func(ci: CanvasItem, j: Rig.Joints) -> void:
		if not s.have or p.dead:
			return
		var u := fposmod(G.t - float(s.at), 0.62) / 0.62
		Brush.put(ci, A_STONE, int(G.t * 7.0) % 3, 0, j.p[Rig.J_HA_B] + Vector2(1.0, -7.0 - PerksToys._arc(u, 19.0)), Vector2.RIGHT, 6.5, tone(p)), OWNER)


# --- 깜짝 상자: what is in it? ------------------------------------------------------------------------------------------------

## What is in the parcel of a round belongs to the round, not to the moment.
static func gift_of(stage: int) -> int:
	return absi(hash([G.seed_base, stage, &"giftbox"])) % 4


class Parcel extends PerksToys.Toy:
	const DROP := 0.42
	const SHUT := 0.62                  # an open one stands there so long
	var opened: Callable                # nobody = it is only left behind, for the next round
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var high: float = 420.0
	var wait: float = 0.0               # s of the round it has stood there
	var open: float = -1.0
	var _down: bool = false

	func run(dt: float) -> void:
		if age < DROP:
			var u := age / DROP
			position = from.lerp(to, u)
			lift = high * (1.0 - u * u) if from == to else PerksToys._arc(u, 74.0)
			return
		position = to
		lift = 0.0
		if not _down:
			_down = true
			G.fx.dust(position, 4, 110.0)
			PerksToys._sfx(&"jump_land", 0.5, 1.15)
		if open >= 0.0:
			open += dt
			dead = open >= SHUT
			return
		if not opened.is_valid() or not PerksToys._playing(p):
			return
		wait += dt
		if wait >= PerksToysMore.BOX_WAIT or wait > 0.1 and p.position.distance_to(position) <= PerksToysMore.BOX_TAKE:
			open = 0.0
			G.fx.play(PerksToysMore.A_CONF, position + Vector2(0.0, -26.0), Vector2.RIGHT, 52.0, 0.5, {"col": PerksToysMore.tone(p)})
			G.fx.custom(PerksToysMore._lid_off.bind(position + Vector2(0.0, -46.0), PerksToysMore.tone(p)), 0.5)
			opened.call(position)

	func _draw() -> void:
		var r := 27.0
		var col := PerksToysMore.tone(p)
		shade(24.0, lift)
		if age < DROP:
			pic(PerksToysMore.A_BOX, 0, Vector2(0.0, -lift), r, Vector2(0.92, 1.1), 0.12 * sin(age * 20.0), col)
			return
		var t := age - DROP
		if open < 0.0:
			var k := exp(-11.0 * t) * cos(t * 34.0)
			var sq := Vector2(1.0 + 0.24 * k, 1.0 - 0.28 * k)
			# something in it wants out: it jerks, rests, jerks
			var b := fposmod(t, 1.15)
			var f := 0
			var turn := 0.0
			var hop := 0.0
			if t > 0.35 and b > 0.55:
				f = 1 if int(b * 13.0) % 2 == 0 else 0
				turn = 0.1 * sin(b * 40.0)
				hop = 5.0 * absf(sin(b * 21.0))
			pic(PerksToysMore.A_BOX, f, Vector2(0.0, -hop), r, sq, turn, col)
			return
		var o := exp(-9.0 * open) * cos(open * 30.0)
		var out := 1.0 - smoothstep(SHUT - 0.12, SHUT, open)
		pic(PerksToysMore.A_BOX, 2, Vector2.ZERO, r, Vector2(1.0 + 0.3 * o, 1.0 - 0.34 * o) * maxf(out, 0.02), 0.0, col)


static func _lid_off(ci: CanvasItem, u: float, at: Vector2, col: Color) -> void:
	Brush.put(ci, A_LID, 0, 0, at + Vector2(54.0 * u, -PerksToys._arc(u * 0.86, 96.0) + 40.0 * u * u), Vector2.RIGHT.rotated(u * 7.0), 25.0 * (1.0 - 0.3 * u), col)


static func _giftbox(p: Player) -> void:
	# kind: what works now (-1 = nothing) · until · spent: this round's is open · at / from: when and where it jumped out
	var s := {"kind": -1, "until": -1.0, "spent": false, "at": -9.0, "from": Vector2.ZERO, "stage": 0, "last": Vector2.ZERO}
	var off := func() -> void:
		s.kind = -1
		p.stats.remove(&"perk_gift")
	p.keep(&"giftbox", func() -> float: return float(s.spent), func(v: float) -> void:
		s.spent = v > 0.5
		if s.spent:
			for t in PerksToys._out(p, Parcel):
				t.dead = true)
	p.keep_vars(&"giftbox_in", s, ["kind"], ["until"])
	var opened := func(at: Vector2) -> void:
		s.spent = true
		s.kind = gift_of(int(s.stage))
		s.at = G.t
		s.from = at
		s.until = G.t + BOX_TIME
		var v := p.stats.get_stat(&"fx_giftbox")
		match int(s.kind):
			0: p.stats.add(&"perk_gift", &"move", v, "buff", s.until)
			1: p.stats.add(&"perk_gift", &"aspd", v, "buff", s.until)
			2: p.stats.add(&"perk_gift", &"dmg_mul", v, "buff", s.until)
		G.fx.text(at + Vector2(0.0, -150.0), BOX_WORD[int(s.kind)], Pal.DARK, 26, 0.9)
		PerksToys._sfx(&"ui_confirm", 0.7, 1.2)
	p.on(&"stage_start", func(stage: int) -> void:
		off.call()
		s.spent = false
		s.stage = stage
		for old in PerksToys._out(p, Parcel):
			old.dead = true                              # (the one the last round left behind)
		p.world.defer(0.15, func() -> void:
			if p.dead or s.spent or int(s.stage) != stage:
				return
			var t := Parcel.new()
			t.opened = opened
			var x := 84.0 if stage % 2 == 0 else -84.0
			t.to = Mx.clamp_to_rect(p.position + Vector2(x, 14.0), Cfg.ARENA, Cfg.ARENA_PAD + 8.0)
			t.from = t.to
			PerksToys._put(p, t, t.to)), OWNER)
	p.on(&"kill", func(_h: Hit, e: Enemy) -> void: s.last = e.position, OWNER)
	p.on(&"stage_clear", func(_stage: int) -> void:
		off.call()
		# the last one leaves the next one behind
		var at: Vector2 = s.last
		p.world.defer(0.1, func() -> void:
			var t := Parcel.new()
			t.from = at
			t.to = Mx.clamp_to_rect(at + Vector2(26.0, 10.0), Cfg.ARENA, Cfg.ARENA_PAD + 8.0)
			PerksToys._put(p, t, at)), OWNER)
	p.on(&"update", func(_dt: float) -> void:
		if int(s.kind) >= 0 and G.t >= float(s.until):
			off.call(), OWNER)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if int(s.kind) == 3:
			h.amount *= 1.0 - p.stats.get_stat(&"fx_giftbox"), OWNER)
	p.on(&"draw_world", func(ci: CanvasItem) -> void:
		if int(s.kind) < 0 or p.dead:
			return
		var left := float(s.until) - G.t
		if left < 1.6 and int(left * 8.0) % 2 == 1:
			return
		var t := G.t - float(s.at)
		var col := tone(p)
		var home := Vector2(0.0, -138.0 * p.big + 2.5 * sin(t * 3.6))
		var r := 18.0
		var at := home
		var sq := Vector2.ONE
		if t < 0.62:
			# out of the box on a spring, and from there over to him
			var box: Vector2 = (s.from as Vector2) - p.position + Vector2(0.0, p.z - 30.0)
			var up := Mx.ease(Mx.E.OUT_BACK, minf(t / 0.26, 1.0)) * 74.0
			at = box + Vector2(0.0, -up)
			r = 21.0
			if t < 0.44:
				Brush.line(ci, A_COIL, int(t * 14.0) % 2, 0, at + Vector2(0.0, 12.0), box, 24.0, col)
				var k := exp(-7.0 * maxf(t - 0.12, 0.0)) * sin(t * 34.0)
				sq = Vector2(1.0 - 0.16 * k, 1.0 + 0.2 * k)
			else:
				var u := (t - 0.44) / 0.18
				at = at.lerp(home, u) + Vector2(0.0, -PerksToys._arc(u, 24.0))
				r = lerpf(21.0, 18.0, u)
		else:
			sq = Vector2.ONE * (1.0 + 0.18 * maxf(0.0, 1.0 - (t - 0.62) / 0.16))
		Brush.stamp(ci, A_GOODS, int(s.kind), 0, at, Vector2(r * sq.x, 0.0), Vector2(0.0, r * sq.y), col), OWNER)


# --- 엄살: he makes a fuss ---------------------------------------------------------------------------------------------------

static func _ouch(p: Player) -> void:
	# t: how long he has been hopping (-1 = he does not) · dur · next: not again before
	var s := {"t": -1.0, "dur": 0.0, "next": 0.0, "z": false}
	p.keep_vars(&"ouch", s, ["t", "dur", "z"], ["next"])
	p.on(&"stage_start", func(_stage: int) -> void: s.t = -1.0, OWNER)
	p.on(&"hurt", func(_h: Hit) -> void:
		if G.t < float(s.next) or p.dead or p.hp <= 0.0:
			return
		s.next = G.t + OUCH_GAP
		s.dur = p.stats.get_stat(&"fx_ouch")
		s.t = 0.0
		p.world.defer(0.0, func() -> void:
			if p.dead:
				return
			G.fx.text(p.position + Vector2(0.0, -138.0), OUCH_WORD, Pal.DARK, 30, 0.7)
			var n := 0
			for e: Enemy in p.world.enemies_in_circle(p.position, OUCH_NEAR):
				if e.dead or not e.targetable:
					continue
				e.stare(float(s.dur))
				if G.t >= e.stare_until - 0.05:
					continue
				e.pop_squash(0.9, 1.12)
				n += 1
				if n <= OUCH_MARKS:
					G.fx.play(A_HUH, e.position + Vector2(float(e.facing) * 5.0, -e.body_h * e.draw_scale - e.z - 19.0), Vector2.RIGHT, 14.0, e.stare_until - G.t, {"follow": e})), OWNER)
	p.on(&"update", func(dt: float) -> void:
		if float(s.t) < 0.0:
			return
		if p.acting() and p.act.get("kind", &"") != &"basic":
			s.dur = 0.0                              # (he has something better to do)
		elif p.stun_t <= 0.0:                        # (first he is thrown back like anybody else)
			s.t = float(s.t) + dt
			if p.z <= 0.01 or s.z:
				s.z = true
				p.z = 12.0 * absf(sin(float(s.t) * PI / 0.24))
				p.vz = 0.0
		if float(s.t) >= float(s.dur) or p.dead:
			s.t = -1.0
			if s.z:
				p.z = 0.0
			s.z = false, OWNER)
	p.on(&"pose", func(out: PackedFloat32Array) -> bool:
		if float(s.t) < 0.0 or p.stun_t > 0.0:
			return false
		# on one leg; the other foot is held in front of him in both hands
		var k := minf(1.0, float(s.t) / 0.07) * clampf((float(s.dur) - float(s.t)) / 0.08, 0.0, 1.0)
		var b := absf(sin(float(s.t) * PI / 0.24))
		var to := {Rig.LEG_F: 84.0, Rig.KNEE_F: 112.0, Rig.LEG_B: 6.0 - 10.0 * b, Rig.KNEE_B: 26.0 * (1.0 - b), Rig.AIR: 0.0}
		if not p.acting():
			to.merge({Rig.TORSO: 13.0, Rig.SPINE: 16.0, Rig.HEAD: -16.0, Rig.ARM_B: 44.0, Rig.ELBOW_B: 26.0, Rig.ARM_F: 38.0, Rig.ELBOW_F: 22.0})
		for c: int in to:
			out[c] = lerpf(out[c], float(to[c]), k)
		return true, OWNER)
	# (they blink grey together with him while nothing can hurt him: single drops, or the blot looks like ears)
	p.on(&"draw_world", func(ci: CanvasItem) -> void:
		if float(s.t) < 0.0 or p.dead:
			return
		var h := p.j.p[Rig.J_HEAD]
		Brush.put(ci, A_TEARS, int(G.t * 13.0) % 3, 0, Vector2(h.x * float(p.facing), h.y) * p.big, Vector2.RIGHT, 27.0 * p.big, tone(p)), OWNER)


# --- 하나 둘 셋: he counts his skills ------------------------------------------------------------------------------------------

static func _three(p: Player) -> void:
	# n: counted so far (0..2) · seen: the last cast that was counted · big: the cast that is a third one · at: when
	var s := {"n": 0, "seen": 0, "big": -1, "at": -9.0, "mark": 0}
	p.keep(&"three", func() -> float: return float(s.n), func(v: float) -> void: s.n = clampi(int(v), 0, 2))
	p.keep_vars(&"three_big", s, ["seen", "big", "mark"])
	p.on(&"skill", func(_kind: StringName) -> void:
		s.n = int(s.n) + 1
		s.seen = p.cast_id
		s.at = G.t
		var word := THREE_WORD[clampi(int(s.n) - 1, 0, 2)]
		var third := int(s.n) >= 3
		if third:
			s.n = 0
			s.big = p.cast_id
			s.mark = 0
			G.fx.play(A_STAMP, p.position + Vector2(0.0, -158.0), Vector2.RIGHT, 34.0, 0.6, {"follow": p, "col": tone(p)})
			PerksToys._sfx(&"hit_heavy", 0.4, 1.3)
		else:
			PerksToys._sfx(&"ui_tap", 0.6, 0.9 + 0.2 * float(s.n))
		G.fx.text(p.position + Vector2(0.0, -204.0 if third else -150.0), word, Pal.DARK, 34 if third else 24, 0.6), OWNER)
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if h.src != &"skill" and h.src != &"sub":
			return
		var id := h.cast_id if h.cast_id != 0 else p.cast_id
		if id != int(s.big) and not (int(s.n) == 2 and id > int(s.seen)):      # (a skill may land before it is counted)
			return
		Perks._boost(h, p.stats.get_stat(&"fx_three"), &"stat:three")
		h.extra[&"three"] = p.stats.get_stat(&"fx_three")            # (for whoever counts: toys_meter)
		if int(s.mark) < 3 and h.mult > 0.0:
			s.mark = int(s.mark) + 1
			G.fx.play(A_STAMP, e.chest() + Vector2(0.0, -8.0), Vector2.RIGHT, 21.0, 0.42, {"follow": e, "col": tone(p)}), OWNER)
	p.on(&"draw_world", func(ci: CanvasItem) -> void:
		var n := int(s.n)
		if n <= 0 or p.dead:
			return
		var t := G.t - float(s.at)
		for i in n:
			var k := 1.0
			if i == n - 1 and t < 0.16:
				k = 1.0 + 1.1 * (1.0 - t / 0.16)
			var at := Vector2(26.0 + 11.0 * float(i), -122.0) * p.big
			if n == 2:
				at += Vector2(sin(G.t * 31.0 + float(i) * 2.0), cos(G.t * 27.0)) * 0.7      # the next one is it
			Brush.put(ci, A_TALLY, i, int(G.t * 4.0) % 2, at, Vector2.RIGHT, 16.0 * k, tone(p)), OWNER)
