class_name PrismsMore
## Fourteen of the prisms: the RULES of 스킬 한 번 더, 튕기는 평타, 작은 새, 뿌리내리기, 볼링, 큰 망치,
## 시작이 반, 주먹세례, 도움닫기, 별 다섯 개, 고기 한 점, 빨대, 외상, 방패 세 개. Their cards stand in Prisms.LIST,
## the laws they follow (no damage inside a hook, no chains, state only in what apply() makes) in the header
## of prisms.gd, their drawings in prisms_look.gd.

const PRISM := &"prism"
const HOLD := Prisms.HOLD

# 스킬 한 번 더
const ENCORE_DELAY := 0.7           # the shade is this far behind the hero
const ENCORE_SHARE := 1.5
const ENCORE_REACH := 150.0         # a repeated hit whose enemy is gone goes to one this close
const ENCORE_KNOCK := 6.0
const ENCORE_FRAMES := 150          # poses the shade remembers
const ENCORE_KEPT: Array[StringName] = [&"src", &"mult", &"flat", &"feel", &"dir", &"origin", &"explosion", &"melee", &"swing_id", &"cast_id",
	&"no_flinch", &"tag", &"accent", &"crit"]     # of a hit that is still to be repeated when the run is left
# 튕기는 평타
const BOUNCE_HOPS := 2
const BOUNCE_SHARE := 0.5
const BOUNCE_RANGE := 230.0         # × area
const BOUNCE_TIME := 0.13
# 작은 새
const BIRD_EVERY := 1.0
const BIRD_FIRST := 0.5               # it pecks no sooner than this after it has come
const BIRD_MULT := 1.8
const BIRD_RANGE := 330.0           # from the hero
const BIRD_DIVE := 0.13
const BIRD_BACK := 0.22
# 뿌리내리기
const ROOTS_STEP := 0.5             # seconds of standing per root
const ROOTS_MAX := 5
const ROOTS_PER := 0.14
const ROOTS_WALK := 66.0            # px of walking that pull one of them out
# 볼링
const BOWL_MULT := 2.0
const BOWL_STUN := 0.4
const BOWL_RADIUS := 32.0           # × area
const BOWL_RANGE := 430.0
const BOWL_SPEED := 620.0
const BOWL_GAP := 0.12              # one ball per this many seconds ...
const BOWL_LOOK := 380.0            # it rolls toward an enemy this close
# 큰 망치
const HAMMER_EVERY := 4.0
const HAMMER_MULT := 9.0
const HAMMER_R := 84.0              # × area
const HAMMER_STUN := 0.6
const HAMMER_KNOCK := 40.0
# 시작이 반
const HEAD_TIME := 10.0
const HEAD_DMG := 0.60
# 주먹세례
const FISTS_NEED := 3
const FISTS_NEAR := 120.0           # px from the hero to an enemy's edge
const FISTS_R := 150.0              # × area
const FISTS_EVERY := 1.0
const FISTS_MULT := 1.9
const FISTS_KNOCK := 26.0
# 도움닫기
const RUN_FULL := 240.0             # px of running for the whole bonus
const RUN_BONUS := 1.5
const RUN_SHOW := 0.35              # from this share of it the blow is drawn
# 별 다섯 개
const STARS_CRIT := 0.15
const STARS_NEED := 5
const STARS_GAP := 0.2
const STARS_DMG := 0.80           # the skill they brought back strikes so much harder
# 고기 한 점
const MEAT_HEAL := 0.03
const MEAT_PER_CAST := 4
const MEAT_FLY := 0.55
# 빨대
const DRAIN_SHARE := 0.02
const DRAIN_PER_SEC := 0.01         # of maximum health, healing and shield together
const DRAIN_SHIELD := 0.10          # the shield it can build, of maximum health
# 외상
const TAB_SHARE := 0.5
const TAB_TIME := 5.0
const TAB_OFF := 0.5                # a takedown strikes this share of the debt
# 방패 세 개
const GUARDS := 3                   # held at once; one comes back every round


static func apply(id: StringName, p: Player) -> bool:
	match id:
		&"encore":
			_encore(p)
		&"bounce":
			_bounce(p)
		&"bird":
			_bird(p)
		&"roots":
			_roots(p)
		&"bowling":
			_bowling(p)
		&"hammer":
			_hammer(p)
		&"headstart":
			_headstart(p)
		&"fists":
			_fists(p)
		&"runup":
			_runup(p)
		&"stars":
			_stars(p)
		&"feast":
			_feast(p)
		&"drain":
			_drain(p)
		&"tab":
			_tab(p)
		&"guards":
			_guards(p)
		_:
			return false
	return true


## What a hit was worth before crit, multipliers and marks, for a repeat that carries it as flat damage.
static func _worth(p: Player, h: Hit) -> float:
	return p.atk() * h.mult + h.flat


# --- 스킬 한 번 더: a shade 0.7 s behind the hero does every skill again, half again as hard ------------------------------

class EncoreState:
	var batch: Array[Hit] = []       # the skill hits of one tick
	var batch_at: float = -1.0
	var due: Array[Array] = []       # what is still to be repeated: [when, the hits of one tick]
	var shade: Shade = null


## The hero as he was ENCORE_DELAY ago, for as long as a skill of his is being repeated.
class Shade extends Node2D:
	var dead: bool = false
	var p: Player
	var poses: Array[Rig.Joints] = []
	var ats := PackedFloat32Array()
	var spots := PackedVector2Array()
	var zs := PackedFloat32Array()
	var faces := PackedInt32Array()
	var head: int = 0                # the next slot written (a ring)
	var used: int = 0
	var show_i: int = -1

	func setup() -> void:
		for i in PrismsMore.ENCORE_FRAMES:
			poses.append(Rig.Joints.new())
		ats.resize(PrismsMore.ENCORE_FRAMES)
		spots.resize(PrismsMore.ENCORE_FRAMES)
		zs.resize(PrismsMore.ENCORE_FRAMES)
		faces.resize(PrismsMore.ENCORE_FRAMES)

	func note() -> void:
		poses[head].copy_from(p.j)
		ats[head] = G.t
		spots[head] = p.position
		zs[head] = p.z
		faces[head] = p.facing
		head = (head + 1) % PrismsMore.ENCORE_FRAMES
		used = mini(used + 1, PrismsMore.ENCORE_FRAMES)

	func tick(_dt: float) -> void:
		var want := G.t - PrismsMore.ENCORE_DELAY
		var best := -1
		for q in used:
			var i := posmod(head - 1 - q, PrismsMore.ENCORE_FRAMES)
			if ats[i] <= want:
				if want - ats[i] < 0.06:
					best = i
				break
		show_i = best
		visible = best >= 0
		if best >= 0:
			position = spots[best]
			queue_redraw()

	func _draw() -> void:
		if show_i >= 0 and is_instance_valid(p):
			PrismLook.draw_shade(self, poses[show_i], zs[show_i], faces[show_i], p.job_accent())


static func _encore(p: Player) -> void:
	var st := EncoreState.new()
	var on_hit := func(h: Hit, _e: Enemy) -> void:
		if h.echo or (h.src != &"skill" and h.src != &"sub"):
			return
		if st.batch_at != G.t:
			var list: Array[Hit] = []
			st.batch = list
			st.batch_at = G.t
			while not st.due.is_empty() and float(st.due[0][0]) < G.t:
				st.due.pop_front()
			st.due.append([G.t + ENCORE_DELAY, list])
			p.world.defer(ENCORE_DELAY, func() -> void: _encore_again(p, list))
		st.batch.append(h)
	var on_update := func(_dt: float) -> void:
		var busy: bool = p.acting() and (p.act.get("kind", &"") == &"skill" or p.act.get("kind", &"") == &"sub")
		if busy and not p.dead:
			if not is_instance_valid(st.shade) or st.shade.dead:
				st.shade = Shade.new()
				st.shade.p = p
				st.shade.setup()
				p.world.add_extra(st.shade)
			st.shade.note()
	p.on(&"hit", on_hit, PRISM)
	p.on(&"update", on_update, PRISM)
	p.keep(&"encore", func() -> Array:
		var out := []
		for d in st.due:
			if float(d[0]) > G.t:
				out.append([float(d[0]) - G.t, (d[1] as Array).map(func(h: Hit) -> Array:
					return [FightSave.foe_num(h.target.get_instance_id()) if is_instance_valid(h.target) else -1, FightSave.take(h, ENCORE_KEPT)])])
		return out, func(due: Array) -> void:
		for d: Array in due:
			var list: Array[Hit] = []
			for a: Array in d[1]:
				var h := Hit.new()
				FightSave.give(a[1], h, ENCORE_KEPT)
				h.target = FightSave.foe(int(a[0]))
				list.append(h)
			if p.world.alive_count() > 0:
				st.due.append([G.t + float(d[0]), list])
				p.world.defer(float(d[0]), func() -> void: _encore_again(p, list)))


## Every hit of that tick again: same enemies, same crits, ENCORE_SHARE of the damage, no stun and hardly a push.
static func _encore_again(p: Player, list: Array[Hit]) -> void:
	if p.dead:
		return
	var shown := 0
	var struck: Array[Enemy] = []
	for h in list:
		var e: Enemy = null
		var at := h.origin
		if is_instance_valid(h.target):
			e = h.target as Enemy
			at = (h.target as Node2D).position
		if e == null or e.dead or not e.targetable:
			e = Prisms._nearest(p, at, struck, ENCORE_REACH)
		if e == null:
			continue
		struck.append(e)
		var t := h.clone()
		t.flat = _worth(p, h) * ENCORE_SHARE
		t.mult = 0.0
		t.echo = true
		t.can_crit = false
		t.force_crit = h.crit
		t.stun = 0.0
		t.launch = 0.0
		t.knock = ENCORE_KNOCK
		PrismLook.fx_encore_hit(p, e, shown)
		p.world.hit_one(e, t)
		shown += 1
	if shown > 0:
		Prisms._sfx(p, &"hit_blade", 0.5, 0.85)
		Prisms._pulse(p, &"encore")


# --- 튕기는 평타: the blow hops on to two more enemies ----------------------------------------------------------------

static func _bounce(p: Player) -> void:
	var on_connect := func(h: Hit, e: Enemy) -> void:
		# once per swing that hits, from the first enemy it hit
		var worth := _worth(p, h)
		if e.big():
			worth /= maxf(p.stats.get_stat(&"big_dmg"), 0.01)      # the one it hops to is weighed again by itself
		var key := e.get_instance_id()
		var at := e.position
		var up := e.chest().y - e.position.y
		var crit := h.crit
		p.world.defer(0.0, func() -> void: _hop(p, key, at, up, worth * BOUNCE_SHARE, crit, BOUNCE_HOPS, key))
	p.on(&"basic_connect", on_connect, PRISM)


## From `at` to the nearest enemy that is neither the one it leaves nor the one the swing hit first.
static func _hop(p: Player, from_id: int, at: Vector2, up: float, worth: float, crit: bool, left: int, first_id: int) -> void:
	if p.dead or left <= 0:
		return
	var reach := BOUNCE_RANGE * p.area()
	var best: Enemy = null
	var bd := reach * reach
	for o: Enemy in p.world.enemies:
		if o.dead or not o.targetable:
			continue
		var oid := o.get_instance_id()
		if oid == from_id or oid == first_id:
			continue
		var dd := o.position.distance_squared_to(at)
		if dd < bd:
			bd = dd
			best = o
	if best == null:
		return
	var key := best.get_instance_id()
	PrismLook.fx_bounce(p, at + Vector2(0.0, up), best.chest(), BOUNCE_TIME)
	p.world.defer(BOUNCE_TIME, func() -> void:
		var e := Prisms._alive(key)
		if e == null or p.dead:
			return
		var spot := e.position
		var rise := e.chest().y - e.position.y
		var h := Hit.make(&"proc", 0.0, &"proc").with_knock(8.0).with_tag(&"prism_bounce")
		h.flat = worth
		h.can_crit = false
		h.force_crit = crit
		h.melee = false
		h.origin = at
		p.world.hit_one(e, h)
		Prisms._sfx(p, &"level_tick", 0.5, 1.3 + 0.2 * (BOUNCE_HOPS - left))
		Prisms._pulse(p, &"bounce")
		_hop(p, key, spot, rise, worth, crit, left - 1, first_id))


# --- 작은 새: it flies along and pecks -----------------------------------------------------------------------------------

## The bird. Its node stands on its ground point (shadow, y-sort); it is drawn `lift` px above it.
class Bird extends Node2D:
	var dead: bool = false
	var p: Player
	var facing: int = 1
	var lift: float = PrismLook.BIRD_LIFT
	var tilt: float = 0.0
	var wing: float = 0.0
	var diving: bool = false
	var t: float = 0.0               # seconds in the current leg (dive / way back); idle: < 0
	var from: Vector2
	var from_lift: float
	var prey: int = 0
	var next_at: float = 0.0
	var back: bool = false

	func tick(dt: float) -> void:
		if not is_instance_valid(p):
			dead = true
			return
		visible = not p.dead
		if p.dead:
			return
		wing += dt * (26.0 if diving or back else 15.0)
		if diving:
			_dive(dt)
		else:
			_follow(dt)
		queue_redraw()

	func _dive(dt: float) -> void:
		var e := Prisms._alive(prey)
		if e == null:
			_turn_back()
			return
		t += dt
		var u := clampf(t / PrismsMore.BIRD_DIVE, 0.0, 1.0)
		var goal_lift := maxf(26.0, -(e.chest().y - e.position.y) + 10.0)
		var to := e.position + (from - e.position).normalized() * (e.radius * 0.6)
		var k := u * u
		var was := position
		position = from.lerp(to, k)
		lift = lerpf(from_lift, goal_lift, k)
		if absf(e.position.x - from.x) > 4.0:
			facing = 1 if e.position.x > from.x else -1
		tilt = 0.55
		if u >= 1.0:
			var dir := (position - was).normalized()
			PrismsMore._peck(p, e, dir)
			_turn_back()

	func _turn_back() -> void:
		diving = false
		back = true
		t = 0.0
		from = position
		from_lift = lift

	func _follow(dt: float) -> void:
		var home := p.position + Vector2(-62.0 * p.facing, -4.0)
		var high := PrismLook.BIRD_LIFT + sin(G.t * 3.1) * 5.0
		if back:
			t += dt
			var u := clampf(t / PrismsMore.BIRD_BACK, 0.0, 1.0)
			position = from.lerp(home, u * (2.0 - u))
			lift = lerpf(from_lift, high, u * (2.0 - u)) + 26.0 * sin(u * PI)
			tilt = -0.35 * (1.0 - u)
			back = u < 1.0
			return
		tilt = 0.0
		position = position.lerp(home, 1.0 - exp(-dt * 9.0))
		lift = high
		facing = p.facing
		if G.t < next_at:
			return
		var e := p.world.nearest_enemy(p.position, PrismsMore.BIRD_RANGE)
		if e == null:
			return
		next_at = G.t + PrismsMore.BIRD_EVERY
		prey = e.get_instance_id()
		diving = true
		t = 0.0
		from = position
		from_lift = lift

	func _draw() -> void:
		if is_instance_valid(p):
			PrismLook.draw_bird(self, p.job_accent())


static func _bird(p: Player) -> void:
	var own: Array[Bird] = [null]
	var kept: Array[float] = [-1.0]      # a run taken up again: when it pecks next (it comes a step later, and must not count from there)
	p.keep(&"bird", func() -> float: return own[0].next_at - G.t if is_instance_valid(own[0]) else (BIRD_FIRST if kept[0] < 0.0 else kept[0] - G.t), func(v: float) -> void:
		kept[0] = G.t + maxf(v, 0.0)
		if is_instance_valid(own[0]):
			own[0].next_at = kept[0])
	var on_update := func(_dt: float) -> void:
		# the world frees its extras when a run begins or goes on: the bird comes back by itself
		if is_instance_valid(own[0]) and not own[0].dead:
			kept[0] = -1.0
			return
		var b := Bird.new()
		b.p = p
		b.position = p.position + Vector2(-62.0 * p.facing, -4.0)
		b.next_at = kept[0] if kept[0] >= 0.0 else G.t + BIRD_FIRST
		kept[0] = -1.0
		p.world.add_extra(b)
		own[0] = b
	p.on(&"update", on_update, PRISM)


static func _peck(p: Player, e: Enemy, dir: Vector2) -> void:
	var h := Hit.make(&"summon", BIRD_MULT, &"proc").with_knock(4.0).with_dir(dir).with_tag(&"prism_bird")
	h.melee = false
	h.no_flinch = true
	PrismLook.fx_peck(p, e, dir)
	p.world.hit_one(e, h)
	Prisms._sfx(p, &"level_tick", 0.45, 2.0)
	Prisms._pulse(p, &"bird")


# --- 뿌리내리기: standing still makes him stronger ------------------------------------------------------------------------

class RootState:
	var stood: float = 0.0
	var walked: float = 0.0
	var n: int = 0


static func _roots(p: Player) -> void:
	var st := RootState.new()
	var g := Prisms.glyph_of(&"roots")
	var set_n := func(n: int) -> void:
		st.n = n
		p.stats.add(&"prism_roots", &"dmg_mul", ROOTS_PER * n, "buff")
		p.set_buff(&"prism_roots", g, HOLD, n)
	var on_update := func(dt: float) -> void:
		# only his own steps count: neither the lunge of a blow nor being knocked about tears them out
		if p.vel.length_squared() > 400.0:
			st.walked += p.vel.length() * dt
			if st.walked >= ROOTS_WALK:
				st.walked = 0.0
				st.stood = maxf(st.stood - ROOTS_STEP, 0.0)
				if st.n > int(st.stood / ROOTS_STEP + 0.001):
					set_n.call(st.n - 1)
					if st.n == 0:
						PrismLook.fx_roots_off(p)
			return
		st.walked = 0.0
		if p.dead:
			return
		st.stood = minf(st.stood + dt, ROOTS_STEP * ROOTS_MAX)
		var n := int(st.stood / ROOTS_STEP + 0.001)
		if n != st.n:
			set_n.call(n)
			Prisms._sfx(p, &"level_tick", 0.4, 0.7 + 0.1 * n)
			Prisms._pulse(p, &"roots")
	var on_draw := func(ci: CanvasItem, _j: Rig.Joints) -> void:
		if not p.dead and st.stood > 0.05:
			PrismLook.draw_roots(ci, st.stood / ROOTS_STEP, p.job_accent())
	p.on(&"update", on_update, PRISM)
	p.on(&"draw_back", on_draw, PRISM)
	set_n.call(0)
	p.keep(&"roots", FightSave.take.bind(st, [&"stood", &"walked", &"n"]), func(d: Dictionary) -> void:
		FightSave.give(d, st, [&"stood", &"walked", &"n"])
		set_n.call(st.n))


# --- 볼링: who he strikes down rolls on into the others ----------------------------------------------------------------------

static func _bowling(p: Player) -> void:
	var next: Array[float] = [0.0]
	var on_kill := func(h: Hit, e: Enemy) -> void:
		# his own blows only: what a ball, a blade or a fire kills does not roll
		if h.echo or not h.is_direct() or G.t < next[0]:
			return
		next[0] = G.t + BOWL_GAP
		var at := e.position
		var dir := h.dir if h.dir != Vector2.ZERO else (at - p.position).normalized()
		p.world.defer(0.0, func() -> void: _bowl(p, at, dir))
	p.on(&"kill", on_kill, PRISM)


static func _bowl(p: Player, at: Vector2, dir: Vector2) -> void:
	if p.dead:
		return
	var aim := p.world.nearest_enemy(at, BOWL_LOOK)
	if aim != null and aim.position.distance_squared_to(at) > 16.0:
		dir = (aim.position - at).normalized()
	elif dir == Vector2.ZERO:
		dir = Vector2(p.facing, 0.0)
	var h := Hit.make(&"proc", BOWL_MULT, &"proc").with_knock(56.0).with_stun(BOWL_STUN).with_tag(&"prism_bowling")
	h.melee = false
	var acc := p.job_accent()
	var on_pin := func(target: Actor, _at: Vector2) -> void:
		Prisms._sfx(p, &"hit_heavy", 0.6, 1.25)
		PrismLook.fx_bowl_hit(p, target, dir)
		Prisms._pulse(p, &"bowling")
	p.world.shoot({
		"team": 0, "pos": at, "vel": dir * BOWL_SPEED, "radius": BOWL_RADIUS * p.area(), "hit": h, "range": BOWL_RANGE,
		"pierce": -1, "height": 28.0, "on_hit": on_pin, "col": acc,
		"draw_fn": func(ci: Projectile) -> void: PrismLook.draw_bowl(ci, acc),
	})


# --- 큰 망치: every few seconds (HAMMER_EVERY) a mallet comes down on whoever he is hitting --------------------------------------------------

static func _hammer(p: Player) -> void:
	var g := Prisms.glyph_of(&"hammer")
	var next: Array[float] = [0.0]
	p.keep_vars(&"hammer", next, [], [0])
	var on_connect := func(_h: Hit, e: Enemy) -> void:
		if G.t < next[0]:
			return
		next[0] = G.t + HAMMER_EVERY
		p.set_buff(&"prism_hammer", g, HAMMER_EVERY, 0)
		var at := e.position
		var side := 1.0 if at.x >= p.position.x else -1.0      # the handle points away from him
		p.world.defer(0.0, func() -> void:
			if p.dead:
				return
			var r := HAMMER_R * p.area()
			PrismLook.fx_hammer(p, at, side, r)
			p.world.defer(PrismLook.HAMMER_AT, func() -> void: _hammer_land(p, at, r)))
	p.on(&"basic_connect", on_connect, PRISM)


static func _hammer_land(p: Player, at: Vector2, r: float) -> void:
	if p.dead:
		return
	var h := Hit.make(&"proc", HAMMER_MULT, &"proc").with_knock(HAMMER_KNOCK).with_stun(HAMMER_STUN).with_tag(&"prism_hammer")
	h.melee = false
	h.origin = at
	PrismLook.fx_hammer_land(at, r)
	p.world.add_hitstop(0.06)
	G.haptic(3)
	Prisms._sfx(p, &"hit_heavy", 1.0, 0.7, true)
	p.world.strike_circle(at, r, h)
	Prisms._pulse(p, &"hammer")


# --- 시작이 반: the first ten seconds of every round ----------------------------------------------------------------------------

static func _headstart(p: Player) -> void:
	var g := Prisms.glyph_of(&"headstart")
	var until: Array[float] = [-1.0]      # -1 = the round's first blow has not landed yet
	var begin := func() -> void:
		until[0] = -1.0
		p.stats.add(&"prism_headstart", &"dmg_mul", HEAD_DMG, "buff")
		p.set_buff(&"prism_headstart", g, HOLD, 1)
	var on_stage := func(_stage: int) -> void:
		begin.call()
	var on_hit := func(_h: Hit, _e: Enemy) -> void:
		if until[0] >= 0.0:
			return
		until[0] = G.t + HEAD_TIME
		p.stats.add(&"prism_headstart", &"dmg_mul", HEAD_DMG, "buff", until[0])
		p.set_buff(&"prism_headstart", g, HEAD_TIME, 1)
		Prisms._pulse(p, &"headstart")
	var on_draw := func(ci: CanvasItem, j: Rig.Joints) -> void:
		var left: float = HEAD_TIME if until[0] < 0.0 else until[0] - G.t
		if left > 0.0 and not p.dead:
			PrismLook.draw_headband(ci, j, left, clampf(p.vel.length() / 220.0, 0.0, 1.0), p.job_accent())
	p.on(&"stage_start", on_stage, PRISM)
	p.on(&"hit", on_hit, PRISM)
	p.on(&"draw_front", on_draw, PRISM)
	# seconds left; -1 = the first blow has not landed yet
	p.keep(&"headstart", func() -> float: return -1.0 if until[0] < 0.0 else maxf(until[0] - G.t, 0.0), func(left: float) -> void:
		if left >= 0.0:
			until[0] = G.t + left
			p.stats.remove(&"prism_headstart")
			p.clear_buff(&"prism_headstart")
			if left > 0.0:
				p.stats.add(&"prism_headstart", &"dmg_mul", HEAD_DMG, "buff", until[0])
				p.set_buff(&"prism_headstart", g, HEAD_TIME, 1)
				p.buffs[-1].until = until[0])
	begin.call()


# --- 주먹세례: three around him, and he strikes to every side ----------------------------------------------------------------------

static func _fists(p: Player) -> void:
	var next: Array[float] = [0.0]
	p.keep_vars(&"fists", next, [], [0])
	var on_update := func(_dt: float) -> void:
		if G.t < next[0] or p.dead or p.input_locked:
			return
		var n := 0
		for e: Enemy in p.world.enemies:
			if e.dead or not e.targetable:
				continue
			var reach := FISTS_NEAR + e.radius
			if e.position.distance_squared_to(p.position) <= reach * reach:
				n += 1
				if n >= FISTS_NEED:
					break
		if n < FISTS_NEED:
			return
		next[0] = G.t + FISTS_EVERY
		p.world.defer(0.0, func() -> void: _fists_go(p))
	p.on(&"update", on_update, PRISM)


static func _fists_go(p: Player) -> void:
	if p.dead:
		return
	var r := FISTS_R * p.area()
	var h := Hit.make(&"proc", FISTS_MULT, &"proc").with_knock(FISTS_KNOCK).with_tag(&"prism_fists")
	h.origin = p.position
	PrismLook.fx_fists(p, r)
	p.world.strike_circle(p.position, r, h)
	Prisms._sfx(p, &"flurry_end", 0.6, 1.1)
	Prisms._pulse(p, &"fists")


# --- 도움닫기: the way he ran goes into the next blow --------------------------------------------------------------------------------

class RunState:
	var px: float = 0.0
	var swings := PackedInt32Array([-1, -1, -1, -1])      # the last swings and the run that went into each (one arrow may
	var ks := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # still fly through bodies when the next one strikes)
	var at: int = 0


static func _runup(p: Player) -> void:
	var st := RunState.new()
	p.keep_vars(&"runup", st, [&"px"])
	var g := Prisms.glyph_of(&"runup")
	var shown: Array[int] = [-1]
	var on_update := func(dt: float) -> void:
		if not p.dead and p.vel.length_squared() > 1600.0:
			st.px = minf(RUN_FULL, st.px + p.vel.length() * dt)
		var pct := int(st.px / RUN_FULL * RUN_BONUS * 10.0) * 10
		if pct != shown[0]:
			shown[0] = pct
			p.set_buff(&"prism_runup", g, HOLD, pct)
	var on_pre := func(h: Hit, e: Enemy) -> void:
		if h.src != &"basic" or h.echo:
			return
		var i := st.swings.find(h.swing_id)
		if i < 0:
			i = st.at
			st.at = (st.at + 1) % st.swings.size()
			st.swings[i] = h.swing_id
			st.ks[i] = st.px / RUN_FULL
			st.px = 0.0
			if st.ks[i] >= RUN_SHOW:
				var dir := (e.position - p.position).normalized()
				PrismLook.fx_runup_hit(p, e, dir if dir != Vector2.ZERO else Vector2(p.facing, 0.0), st.ks[i])
				Prisms._sfx(p, &"hit_heavy", 0.4 + 0.4 * st.ks[i], 1.1)
				Prisms._pulse(p, &"runup")
		var m := 1.0 + RUN_BONUS * st.ks[i]
		h.mult *= m
		h.flat *= m
		Tally.more(h, &"prism:runup", m)
	var on_draw := func(ci: CanvasItem, _j: Rig.Joints) -> void:
		if not p.dead:
			PrismLook.draw_runup(ci, st.px / RUN_FULL, clampf(p.vel.length() / 200.0, 0.0, 1.0))
	p.on(&"update", on_update, PRISM)
	p.on(&"pre_hit", on_pre, PRISM)
	p.on(&"draw_back", on_draw, PRISM)


# --- 별 다섯 개: five crits bring the skill back ------------------------------------------------------------------------------------------

class StarState:
	var n: int = 0
	var at: float = -99.0
	var swing: int = 0
	var hot: bool = false            # a skill came back and has not been used yet
	var cast: int = -1               # ... and this is the use of it


static func _stars(p: Player) -> void:
	p.stats.add(&"prism_stars", &"crit", STARS_CRIT, "card")
	var st := StarState.new()
	p.keep_vars(&"stars", st, [&"n", &"swing", &"hot", &"cast"], [&"at"])
	var g := Prisms.glyph_of(&"stars")
	p.set_buff(&"prism_stars", g, HOLD, 0)
	var on_crit := func(h: Hit, _e: Enemy) -> void:
		# one star per blow of his own, however many enemies it hit
		if h.echo or not h.is_direct() or st.n >= STARS_NEED or G.t - st.at < STARS_GAP:
			return
		if h.src == &"basic" and h.swing_id == st.swing:
			return
		st.swing = h.swing_id
		st.at = G.t
		st.n += 1
		p.set_buff(&"prism_stars", g, HOLD, st.n)
		Prisms._sfx(p, &"level_tick", 0.5, 1.0 + 0.15 * st.n)
	var on_update := func(_dt: float) -> void:
		if st.n < STARS_NEED or p.dead or G.t - st.at < 0.2:
			return
		# they wait until there is something to bring back, and until a cooldown may end (its floor)
		var a := not p.cd_skill.ready() and G.t >= p.cd_skill.min_ready_at and p.job != null and p.job.skill_label != ""
		var b := not p.sub_skill.is_empty() and not p.cd_sub.ready() and G.t >= p.cd_sub.min_ready_at
		if not a and not b:
			return
		if a:
			p.cd_skill.reset()
		if b:
			p.cd_sub.reset()
		st.n = 0
		st.hot = true
		p.set_buff(&"prism_stars", g, HOLD, 0)
		PrismLook.fx_stars_spent(p)
		Prisms._sfx(p, &"ui_ready", 0.7, 1.4, true)
		G.haptic(2)
		Prisms._pulse(p, &"stars")
	var on_draw := func(ci: CanvasItem) -> void:
		if st.n > 0 and not p.dead and not p.cloaked:
			p.draw_set_transform(Vector2(0.0, -p.z), 0.0, Vector2.ONE * p.big)      # the giant wears them over his hat too
			PrismLook.draw_stars(ci, st.n, G.t - st.at)
			p.draw_set_transform(Vector2(0.0, -p.z), 0.0, Vector2.ONE)
	var on_cast := func(_kind: StringName) -> void:
		if st.hot:
			st.hot = false
			st.cast = p.cast_id
	var on_pre := func(h: Hit, _e: Enemy) -> void:
		if h.src != &"skill" and h.src != &"sub":
			return
		var id := h.cast_id if h.cast_id != 0 else p.cast_id
		if id == st.cast or (st.hot and id > st.cast and p.acting()):      # (a skill may land before it is counted)
			Perks._boost(h, STARS_DMG, &"prism:stars")
	p.on(&"crit", on_crit, PRISM)
	p.on(&"skill", on_cast, PRISM)
	p.on(&"pre_hit", on_pre, PRISM)
	p.on(&"update", on_update, PRISM)
	p.on(&"draw_world", on_draw, PRISM)


# --- 고기 한 점: who falls to a skill leaves a bite -------------------------------------------------------------------------------------------

class MeatState:
	var casts := Perks.Casts.new()   # per cast: "n" = pieces so far
	var acc: float = 0.0             # skill damage on a boss toward its next 8 %
	var who: int = 0


static func _feast(p: Player) -> void:
	var st := MeatState.new()
	p.keep(&"feast", func() -> Array: return [FightSave.foe_num(st.who), st.acc if FightSave.foe_num(st.who) >= 0 else 0.0], func(a: Array) -> void:
		var e := FightSave.foe(int(a[0]))
		if e != null:
			st.who = e.get_instance_id()
			st.acc = float(a[1]))
	var drop := func(h: Hit, e: Enemy, pieces: int) -> void:
		var had := st.casts.of(h, p)
		for i in pieces:
			var n := int(had.get(&"n", 0)) + 1
			if n > MEAT_PER_CAST:
				return
			had[&"n"] = n
			PrismLook.fx_meat(p, e.position, n, MEAT_FLY)
			p.world.defer(MEAT_FLY, func() -> void:
				if p.dead:
					return
				p.heal(p.max_hp * MEAT_HEAL)
				Prisms._sfx(p, &"heal", 0.6, 1.1)
				Prisms._pulse(p, &"feast"))
	var on_hit := func(h: Hit, e: Enemy) -> void:
		if h.killed or not e.leads() or (h.src != &"skill" and h.src != &"sub"):
			return
		# a boss does not fall: every 8 % of its health a skill takes counts as one
		if e.get_instance_id() != st.who:
			st.who = e.get_instance_id()
			st.acc = 0.0
		st.acc += h.amount
		var step := maxf(e.max_hp * Growth.BOSS_STEP, 1.0)
		var pieces := int(st.acc / step)
		st.acc -= step * float(pieces)
		if pieces > 0:
			drop.call(h, e, pieces)
	var on_kill := func(h: Hit, e: Enemy) -> void:      # (also one that 마무리 finished: that is decided after the blow)
		if h.src == &"skill" or h.src == &"sub":
			drop.call(h, e, 1)
	p.on(&"hit", on_hit, PRISM)
	p.on(&"kill", on_kill, PRISM)


# --- 빨대: what he deals comes back; what is too much becomes a shield ---------------------------------------------------------------------------

class DrainState:
	var room: float = 0.0            # what may still come back now (refills to one second's worth)
	var drop_at: float = 0.0


static func _drain(p: Player) -> void:
	var st := DrainState.new()
	p.keep_vars(&"drain", st, [&"room"], [&"drop_at"])
	var on_update := func(dt: float) -> void:
		var most := p.max_hp * DRAIN_PER_SEC
		st.room = minf(most, st.room + most * dt)
	var on_hit := func(h: Hit, e: Enemy) -> void:
		if not h.is_direct() or p.dead:
			return
		var n := minf(h.amount * DRAIN_SHARE, st.room)
		if n <= 0.0:
			return
		var got := p.heal(n, false)
		var over := n - got
		var top := p.max_hp * DRAIN_SHIELD
		if over > 0.0 and p.shield < top:
			var put := minf(over, top - p.shield)
			p.shield += put
			got += put
		if got <= 0.0:
			return
		st.room -= got
		if G.t >= st.drop_at:
			st.drop_at = G.t + 0.5
			PrismLook.fx_straw(p, e.chest(), over > n * 0.5)
			Prisms._pulse(p, &"drain")
	p.on(&"update", on_update, PRISM)
	p.on(&"hit", on_hit, PRISM)


# --- 외상: half of every blow is paid later --------------------------------------------------------------------------------------------------------

class TabState:
	var owed: float = 0.0
	var rate: float = 0.0            # health per second
	var shown: int = 0


static func _tab(p: Player) -> void:
	Growth.attach(p)                 # &"takedown" comes from there
	var st := TabState.new()
	var g := Prisms.glyph_of(&"tab")
	var on_pre := func(h: Hit) -> void:
		if h.amount <= 0.0:
			return
		var later := h.amount * TAB_SHARE
		h.amount -= later
		st.owed += later
		st.rate = st.owed / TAB_TIME
		p.set_buff(&"prism_tab", g, TAB_TIME, 1)
		Prisms._pulse(p, &"tab")
	var on_update := func(dt: float) -> void:
		if st.owed <= 0.0 or p.dead:
			return
		var pay := minf(st.owed, st.rate * dt)
		st.owed -= pay
		if p.shield > 0.0:
			var s := minf(p.shield, pay)
			p.shield -= s
			pay -= s
			if p.shield <= 0.0:
				p.emit1(&"shield_break", Hit.make(&"dot", 0.0, &"prism_tab"))     # worn off or struck off: broken is broken
		p.hp = maxf(minf(p.hp, 1.0), p.hp - pay)        # the debt itself never brings him down
		if st.owed < 0.01:
			st.owed = 0.0
	var on_take := func(_e: Enemy) -> void:
		if st.owed <= 0.0:
			return
		st.owed *= 1.0 - TAB_OFF
		st.rate = maxf(st.rate * (1.0 - TAB_OFF), st.owed / TAB_TIME)
		PrismLook.fx_tab_off(p)
	var on_draw := func(ci: CanvasItem) -> void:
		if st.owed > 0.0 and not p.dead and not p.cloaked:
			p.draw_set_transform(Vector2(0.0, -p.z), 0.0, Vector2.ONE * p.big)
			PrismLook.draw_tab(ci, clampi(int(ceil(st.owed / maxf(p.max_hp * 0.02, 0.01))), 1, 15))
			p.draw_set_transform(Vector2(0.0, -p.z), 0.0, Vector2.ONE)
	p.on(&"pre_hurt", on_pre, PRISM)
	p.on(&"update", on_update, PRISM)
	p.on(&"takedown", on_take, PRISM)
	p.on(&"draw_world", on_draw, PRISM)
	p.keep(&"tab", func() -> float: return st.owed / maxf(p.max_hp, 1.0), func(share: float) -> void:
		st.owed = p.max_hp * maxf(share, 0.0)
		st.rate = st.owed / TAB_TIME
		if st.owed > 0.0 and not p.has_buff(&"prism_tab"):      # (else the chip is back already, with what was left of it)
			p.set_buff(&"prism_tab", g, TAB_TIME, 1))
	p.keep_vars(&"tab_rate", st, [&"rate"])      # (after it: he pays as fast as he did)


# --- 방패 세 개: three blows are simply stopped, and every round gives one back --------------------------------------------------------------------------------------------------

static func _guards(p: Player) -> void:
	var g := Prisms.glyph_of(&"guards")
	var left: Array[int] = [GUARDS]
	p.vars[&"prism_guards_left"] = GUARDS
	p.set_buff(&"prism_guards", g, HOLD, GUARDS)
	var on_stage := func(_stage: int) -> void:
		left[0] = mini(GUARDS, left[0] + 1)
		p.vars[&"prism_guards_left"] = left[0]
		p.set_buff(&"prism_guards", g, HOLD, left[0])
	var on_pre := func(h: Hit) -> void:
		if left[0] <= 0 or h.amount <= 0.0:
			return
		left[0] -= 1
		p.vars[&"prism_guards_left"] = left[0]
		h.amount = 0.0
		# the same pause after a blow as when it had landed, or one blow would cost several shields
		p.mercy_until = G.t + Cfg.MERCY_TIME
		p.invuln_until = maxf(p.invuln_until, p.mercy_until)
		p.set_buff(&"prism_guards", g, HOLD, left[0])
		PrismLook.fx_guard(p, h.origin)
		Prisms._sfx(p, &"shield_break", 0.7, 1.3, true)
		G.haptic(2)
		Prisms._pulse(p, &"guards")
	var on_draw := func(ci: CanvasItem, _j: Rig.Joints) -> void:
		if left[0] > 0 and not p.dead:
			PrismLook.draw_guards(ci, left[0], p.job_accent())
	p.on(&"stage_start", on_stage, PRISM)
	p.on(&"pre_hurt", on_pre, &"prism_guards")
	p.on(&"draw_back", on_draw, PRISM)
	p.keep(&"guards", func() -> float: return float(left[0]), func(n: float) -> void:
		left[0] = clampi(int(n), 0, GUARDS)
		p.vars[&"prism_guards_left"] = left[0]
		p.set_buff(&"prism_guards", g, HOLD, left[0]))
