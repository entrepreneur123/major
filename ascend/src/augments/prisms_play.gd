class_name PrismsPlay
## Six of the prisms: the RULES of 폭탄 돌리기, 부메랑, 주사위, 돼지 저금통, 그대로 멈춰라, 박치기. Each is
## something to PLAY with: whom to fell first, where to stand, when to press the skill. Their cards stand in
## Prisms.LIST, the laws they follow in the header of prisms.gd, their drawings in prisms_play_look.gd.

const PRISM := &"prism"
const HOLD := Prisms.HOLD

# 폭탄 돌리기
const BOMB_REST := 3.0              # seconds from one blast to the next bomb
const BOMB_FUSE := 3.0
const BOMB_MULT := 9.0
const BOMB_R := 110.0               # × area
const BOMB_GROW := 0.5              # every hand it goes through adds this share of the first blast ...
const BOMB_HANDS := 4               # ... this many times
const BOMB_JUMP := 300.0            # whom it can go over to
const BOMB_LEFT := 0.7              # it never goes off sooner than this after it changed hands
const BOMB_FLY := 0.2
const BOMB_WAIT := 1.5              # it waits this long at most for a bearer nobody can hit right now
const BOMB_KNOCK := 70.0
# 부메랑
const BOOM_SEE := 400.0             # he throws at an enemy this close
const BOOM_PAST := 70.0             # it turns round this far behind the one it was thrown at
const BOOM_MIN := 200.0
const BOOM_WIDE := 40.0            # how far from the straight line it bends: whom he throws it at is struck both ways
const BOOM_FLY := 1.1               # seconds out and back
const BOOM_MULT := 1.35
const BOOM_R := 36.0                # × area
const BOOM_CATCH := 80.0            # px from the spot it comes back to
const BOOM_GROW := 0.15             # every catch in a row adds this much ...
const BOOM_MAX := 5                 # ... this many times
const BOOM_AGAIN := 0.12
const BOOM_MISS := 2.5
# 주사위
const DICE_EVERY := 4
const DICE_SHARE := 1.0
const DICE_ROLL := 0.3              # it tumbles this long
const DICE_GAP := 0.07
const DICE_REACH := 220.0           # the rest go to an enemy this close when the first one is down
const DICE_TOP := 6
# 돼지 저금통
const PIGGY_SAVE := 0.30
const PIGGY_FULL := 10.0            # × 공격력
const PIGGY_BONUS := 2.0            # what a full one pays, against what is in it
const PIGGY_COINS := 5
const PIGGY_RANGE := 480.0
const PIGGY_LAND := 0.3
const PIGGY_BACK := 0.7             # seconds until the next one trots up
# 그대로 멈춰라
const STATUES_TIME := 1.5
const STATUES_DMG := 0.50
const STATUES_GAP := 4.0            # seconds between two of them, however quick the skills are
const M_STATUE := &"prism_statue"   # enemy meta: it stands still until this world time
# 박치기
const BONK_EVERY := 6.0
const BONK_REACH := 240.0           # × area
const BONK_MAX := 6                 # heads, the struck one included
const BONK_PULL := 0.2
const BONK_MULT := 3.0
const BONK_STUN := 1.0
const M_DIZZY := &"prism_dizzy"     # enemy meta: it sees stars until this world time


static func apply(id: StringName, p: Player) -> bool:
	match id:
		&"bomb":
			_bomb(p)
		&"boomerang":
			_boomerang(p)
		&"dice":
			_dice(p)
		&"piggy":
			_piggy(p)
		&"statues":
			_statues(p)
		&"bonk":
			_bonk(p)
		_:
			return false
	return true


# --- 폭탄 돌리기: a bomb sticks to an enemy, and changes hands when that one falls -----------------------------------------

## The bomb. Its node stands on its ground point; it is drawn `lift` px above it, over its bearer's head.
class Bomb extends Node2D:
	var dead: bool = false
	var p: Player
	var bearer: int = 0
	var fuse: float = PrismsPlay.BOMB_FUSE
	var hands: int = 0
	var lift: float = 60.0
	var from: Vector2
	var from_lift: float
	var fly: float = 0.0             # seconds left in the air
	var stuck: bool = false          # it has reached its first bearer
	var age: float = 0.0

	func tick(dt: float) -> void:
		if not is_instance_valid(p) or p.dead:
			dead = true
			return
		age += dt
		fuse -= dt
		# (one that is only out of reach for a moment, a vanished stalker or a piece in the air, has not fallen)
		var e := instance_from_id(bearer) as Enemy
		if e == null or e.dead:
			e = p.world.nearest_enemy(position, PrismsPlay.BOMB_JUMP)
			if e == null:
				_go_off()
				return
			bearer = e.get_instance_id()
			hands = mini(hands + 1, PrismsPlay.BOMB_HANDS) if stuck else 0      # (the blow that threw it felled the first one)
			fuse = maxf(fuse, PrismsPlay.BOMB_LEFT)
			from = position
			from_lift = lift
			fly = PrismsPlay.BOMB_FLY
			PrismsPlay._bomb_passed(p, hands)
		var high := e.body_h * e.draw_scale + e.z + 16.0
		if fly > 0.0:
			fly = maxf(0.0, fly - dt)
			var u := 1.0 - fly / PrismsPlay.BOMB_FLY
			position = from.lerp(e.position, u)
			lift = lerpf(from_lift, high, u) + 70.0 * sin(u * PI)
		else:
			position = e.position
			lift = high
			stuck = true
			if fuse <= 0.0 and (e.targetable or fuse <= -PrismsPlay.BOMB_WAIT):
				_go_off()
				return
		queue_redraw()

	func _go_off() -> void:
		dead = true
		visible = false
		PrismsPlay._bomb_blast(p, position, hands)

	func _draw() -> void:
		if is_instance_valid(p) and not dead:
			PlayLook.draw_bomb(self, p.job_accent())


static func _bomb(p: Player) -> void:
	var g := Prisms.glyph_of(&"bomb")
	var own: Array[Bomb] = [null]
	var next: Array[float] = [0.0]
	var out: Array[int] = [0]             # 0 = none, 1 = on its way out of his hand, 2 = there
	var on_connect := func(_h: Hit, e: Enemy) -> void:
		if out[0] != 0 or G.t < next[0]:
			return
		out[0] = 1
		var key := e.get_instance_id()
		var at := e.position
		p.world.defer(0.0, func() -> void:
			own[0] = _bomb_new(p, key, at)
			out[0] = 2
			p.set_buff(&"prism_bomb", g, BOMB_FUSE, 1)
			Prisms._sfx(p, &"fuse", 0.6, 1.2, true))
	var over := func() -> void:
		# it went off, or the world cleared its extras (a run that begins or goes on)
		if out[0] == 2 and (not is_instance_valid(own[0]) or own[0].dead):
			out[0] = 0
			own[0] = null
			next[0] = G.t + BOMB_REST
			p.clear_buff(&"prism_bomb")
	var on_update := func(_dt: float) -> void:
		over.call()
	var on_stage := func(_stage: int) -> void:
		# (a blow that ended the round: what it was to throw went with the round)
		out[0] = 0
		p.clear_buff(&"prism_bomb")
	p.on(&"basic_connect", on_connect, PRISM)
	p.on(&"update", on_update, PRISM)
	p.on(&"stage_start", on_stage, PRISM)
	p.keep(&"bomb_out", func() -> Array:
		over.call()                    # (left in the very step it went off in: its rest has begun, see "bomb" below)
		var b := own[0] if out[0] == 2 and is_instance_valid(own[0]) and not own[0].dead else null
		return [FightSave.foe_num(b.bearer), b.fuse, b.hands] if b != null else [], func(a: Array) -> void:
		var e := FightSave.foe(int(a[0])) if a.size() == 3 else null
		if e == null:
			p.clear_buff(&"prism_bomb")
			return
		own[0] = _bomb_new(p, e.get_instance_id(), e.position)
		own[0].fuse = float(a[1])
		own[0].hands = int(a[2])
		own[0].fly = 0.0
		out[0] = 2)
	p.keep_vars(&"bomb", next, [], [0])


static func _bomb_new(p: Player, bearer: int, at: Vector2) -> Bomb:
	var b := Bomb.new()
	b.p = p
	b.bearer = bearer
	b.position = at
	b.from = p.position
	b.from_lift = 60.0
	b.lift = 60.0
	b.fly = BOMB_FLY
	p.world.add_extra(b)
	return b


static func _bomb_passed(p: Player, hands: int) -> void:
	p.set_buff(&"prism_bomb", Prisms.glyph_of(&"bomb"), HOLD, hands + 1)
	Prisms._sfx(p, &"level_tick", 0.6, 1.0 + 0.12 * hands)


static func _bomb_blast(p: Player, at: Vector2, hands: int) -> void:
	p.world.defer(0.0, func() -> void:
		if p.dead:
			return
		var r := BOMB_R * p.area()
		var h := Hit.make(&"proc", BOMB_MULT * (1.0 + BOMB_GROW * hands), &"proc").with_knock(BOMB_KNOCK).with_tag(&"prism_bomb").as_explosion()
		h.melee = false
		h.origin = at
		PlayLook.fx_blast(p, at, r)
		p.world.add_hitstop(0.05)
		G.haptic(3)
		Prisms._sfx(p, &"explosion_s", 0.9, 1.0 - 0.06 * hands, true)
		p.world.strike_circle(at, r, h)
		Prisms._pulse(p, &"bomb"))


# --- 부메랑: it comes back to where it was thrown; who stands there throws it again at once -------------------------------

## The boomerang on its way. Its node stands on its ground point, PlayLook.BOOM_LIFT px under the wood.
class Boomer extends Node2D:
	var dead: bool = false
	var p: Player
	var home: Vector2
	var dir: Vector2
	var far: float = 300.0
	var wide: float = 40.0
	var side: float = 1.0
	var t: float = 0.0               # seconds in the air; < 0: in his hand
	var next_at: float = 0.0
	var row: int = 0                 # catches in a row
	var struck: Dictionary = {}      # enemies hit on this leg
	var back: bool = false

	func tick(dt: float) -> void:
		if not is_instance_valid(p):
			dead = true
			return
		if t < 0.0:
			visible = false
			if G.t >= next_at and not p.dead and not p.input_locked:
				_throw()
			return
		t += dt
		var u := minf(t / PrismsPlay.BOOM_FLY, 1.0)
		position = home + dir * far * sin(PI * u) + dir.orthogonal() * side * wide * sin(TAU * u)
		if u >= 0.5 and not back:
			back = true
			struck.clear()
		visible = true
		queue_redraw()
		PrismsPlay._boom_strike(self)
		if u >= 1.0:
			_come_back()

	func _throw() -> void:
		var e := p.world.nearest_enemy(p.position, PrismsPlay.BOOM_SEE)
		if e == null:
			return
		home = p.position
		var v := e.position - home
		dir = v.normalized() if v.length_squared() > 1.0 else Vector2(p.facing, 0.0)
		far = maxf(v.length() + PrismsPlay.BOOM_PAST, PrismsPlay.BOOM_MIN)
		wide = minf(far * 0.13, PrismsPlay.BOOM_WIDE)
		side = -side
		t = 0.0
		back = false
		struck.clear()
		position = home
		Prisms._sfx(p, &"swing_2", 0.5, 1.3)

	func _come_back() -> void:
		t = -1.0
		visible = false
		if not p.dead and p.position.distance_to(home) <= PrismsPlay.BOOM_CATCH:
			row = mini(row + 1, PrismsPlay.BOOM_MAX)
			next_at = G.t + PrismsPlay.BOOM_AGAIN
			PlayLook.fx_catch(p)
			Prisms._sfx(p, &"level_tick", 0.6, 1.0 + 0.1 * row, true)
			Prisms._pulse(p, &"boomerang")
		else:
			row = 0
			next_at = G.t + PrismsPlay.BOOM_MISS
		p.set_buff(&"prism_boomerang", Prisms.glyph_of(&"boomerang"), HOLD, row)

	func _draw() -> void:
		if is_instance_valid(p) and t >= 0.0:
			PlayLook.draw_boomerang(self, p.job_accent())


static func _boomerang(p: Player) -> void:
	var own: Array[Boomer] = [null]
	var next := [0, 0.4]                 # the one he takes out next: catches in a row, seconds until he throws it
	p.set_buff(&"prism_boomerang", Prisms.glyph_of(&"boomerang"), HOLD, 0)
	# (one in the air when the run is left counts as caught)
	p.keep(&"boomerang", func() -> Array:
		var b := own[0]
		if not is_instance_valid(b):
			return next.duplicate()
		return [b.row, b.next_at - G.t if b.t < 0.0 else BOOM_FLY - b.t + BOOM_AGAIN], func(a: Array) -> void:
		if is_instance_valid(own[0]):
			own[0].dead = true
		next[0] = int(a[0])
		next[1] = maxf(float(a[1]), 0.0))
	var on_update := func(_dt: float) -> void:
		# the world frees its extras when a run begins or goes on: he takes out another one
		if is_instance_valid(own[0]) and not own[0].dead:
			return
		var b := Boomer.new()
		b.p = p
		b.t = -1.0
		b.row = next[0]
		b.next_at = G.t + float(next[1])
		b.visible = false
		p.world.add_extra(b)
		own[0] = b
		p.set_buff(&"prism_boomerang", Prisms.glyph_of(&"boomerang"), HOLD, b.row)
		next[0] = 0
		next[1] = 0.4
	p.on(&"update", on_update, PRISM)


static func _boom_strike(b: Boomer) -> void:
	var p := b.p
	if p.dead:
		return
	var r := BOOM_R * p.area()
	for e in p.world.enemies_in_circle(b.position, r):
		var key := e.get_instance_id()
		if b.struck.has(key):
			continue
		b.struck[key] = true
		var h := Hit.make(&"proc", BOOM_MULT * (1.0 + BOOM_GROW * b.row), &"proc").with_knock(10.0).with_tag(&"prism_boomerang")
		h.melee = false
		h.origin = b.position
		h.with_dir((b.dir if not b.back else -b.dir))
		PlayLook.fx_boom_hit(p, e, h.dir)
		p.world.hit_one(e, h)


# --- 주사위: every so many basic attacks that hit (DICE_EVERY) throw a die -----------------------------------------------------------------

static func _dice(p: Player) -> void:
	var st := Prisms.SwingCount.new()
	p.keep_vars(&"dice", st, [&"n"])
	var g := Prisms.glyph_of(&"dice")
	p.set_buff(&"prism_dice", g, HOLD, 0)
	var on_connect := func(h: Hit, e: Enemy) -> void:
		st.n += 1
		if st.n < DICE_EVERY:
			p.set_buff(&"prism_dice", g, HOLD, st.n)
			return
		st.n = 0
		p.set_buff(&"prism_dice", g, HOLD, 0)
		var worth := PrismsMore._worth(p, h)
		if e.big():
			worth /= maxf(p.stats.get_stat(&"big_dmg"), 0.01)      # every blow is weighed again by whom it hits
		var key := e.get_instance_id()
		var at := e.position
		var crit := h.crit
		var n := G.rng.randi_range(1, DICE_TOP)
		p.vars[&"prism_dice_last"] = n
		PlayLook.fx_die(p, n)
		Prisms._sfx(p, &"ui_flip", 0.6, 1.3, true)
		p.world.defer(DICE_ROLL, func() -> void: _dice_pay(p, key, at, worth * DICE_SHARE, crit, n))
	p.on(&"basic_connect", on_connect, PRISM)


static func _dice_pay(p: Player, key: int, at: Vector2, worth: float, crit: bool, n: int) -> void:
	if p.dead:
		return
	Prisms._pulse(p, &"dice")
	if n == DICE_TOP:
		p.cd_skill.refund(p.cd_skill.total)
		if not p.sub_skill.is_empty():
			p.cd_sub.refund(p.cd_sub.total)
		Prisms._sfx(p, &"ui_ready", 0.7, 1.4, true)
		PrismLook.fx_overload_cast(p)
	var spot: Array[Vector2] = [at]
	for i in n:
		p.world.defer(DICE_GAP * i, func() -> void: _dice_blow(p, key, spot, worth, crit, i))


## `spot` = where the last of them landed: when that enemy is down, the rest look for the next one from there.
static func _dice_blow(p: Player, key: int, spot: Array[Vector2], worth: float, crit: bool, i: int) -> void:
	if p.dead:
		return
	var e := Prisms._alive(key)
	if e == null:
		e = p.world.nearest_enemy(spot[0], DICE_REACH)
	if e == null:
		return
	spot[0] = e.position
	var h := Hit.make(&"proc", 0.0, &"proc").with_knock(5.0).with_tag(&"prism_dice")
	h.flat = worth
	h.can_crit = false
	h.force_crit = crit
	h.melee = false
	h.origin = p.position
	PlayLook.fx_dice_blow(p, e, i)
	p.world.hit_one(e, h)
	Prisms._sfx(p, &"hit_light_1", 0.6, 1.0 + 0.08 * i, true)


# --- 돼지 저금통: a share of what he deals is saved, and the skill breaks it open ----------------------------------------------

class PiggyState:
	var saved: float = 0.0           # damage, as it was dealt
	var share: float = 0.0           # of what fits in it
	var pig: Pig = null
	var gone_until: float = 0.0


## The pig trots after him and grows fat. Its node stands on its ground point.
class Pig extends Node2D:
	var dead: bool = false
	var p: Player
	var st: PiggyState
	var facing: int = 1
	var walk: float = 0.0            # its legs: 0 = standing
	var step: float = 0.0
	var fed_at: float = -9.0

	func tick(dt: float) -> void:
		if not is_instance_valid(p):
			dead = true
			return
		visible = not p.dead and G.t >= st.gone_until
		if not visible:
			position = p.position + Vector2(-90.0 * p.facing, 8.0)
			return
		var home := p.position + Vector2(-58.0 * p.facing, 10.0)
		var was := position
		position = position.lerp(home, 1.0 - exp(-dt * 5.0))
		var v := (position - was).length() / maxf(dt, 0.001)
		walk = lerpf(walk, clampf(v / 120.0, 0.0, 1.0), 1.0 - exp(-dt * 12.0))
		step += dt * (6.0 + 12.0 * walk)
		if absf(position.x - was.x) > 0.4:
			facing = 1 if position.x > was.x else -1
		queue_redraw()

	func _draw() -> void:
		if is_instance_valid(p):
			PlayLook.draw_pig(self, st.share, p.job_accent())


static func _piggy(p: Player) -> void:
	var st := PiggyState.new()
	var g := Prisms.glyph_of(&"piggy")
	var shown: Array[int] = [-1]
	var show := func() -> void:
		st.share = clampf(st.saved / maxf(PIGGY_FULL * p.atk(), 0.01), 0.0, 1.0)
		var pct := int(st.share * 10.0) * 10
		if pct != shown[0]:
			if pct == 100 and shown[0] >= 0:
				Prisms._sfx(p, &"ui_ready", 0.6, 0.9, true)
			shown[0] = pct
			p.set_buff(&"prism_piggy", g, HOLD, pct)
	var on_hit := func(h: Hit, _e: Enemy) -> void:
		if h.echo or not h.is_direct():
			return
		st.saved = minf(st.saved + h.amount * PIGGY_SAVE, PIGGY_FULL * p.atk())
		if is_instance_valid(st.pig):
			st.pig.fed_at = G.t
		show.call()
	var on_skill := func(_kind: StringName) -> void:
		if st.saved <= 0.0:
			return
		var pay := st.saved * (PIGGY_BONUS if st.share >= 0.999 else 1.0)
		var full := st.share >= 0.999
		st.saved = 0.0
		show.call()
		st.gone_until = G.t + PIGGY_BACK
		var at := p.position + Vector2(-58.0 * p.facing, 10.0)
		if is_instance_valid(st.pig) and st.pig.visible:
			at = st.pig.position
		p.world.defer(0.0, func() -> void: _piggy_break(p, at, pay, full))
	var on_update := func(_dt: float) -> void:
		if is_instance_valid(st.pig) and not st.pig.dead:
			return
		var pig := Pig.new()
		pig.p = p
		pig.st = st
		pig.position = p.position + Vector2(-90.0 * p.facing, 8.0)
		p.world.add_extra(pig)
		st.pig = pig
	p.on(&"hit", on_hit, PRISM)
	p.on(&"skill", on_skill, PRISM)
	p.on(&"update", on_update, PRISM)
	p.keep(&"piggy", func() -> float: return st.share, func(share: float) -> void:
		st.saved = clampf(share, 0.0, 1.0) * PIGGY_FULL * p.atk()
		show.call())
	show.call()


## The coins fly to the enemies nearest to him, one after the other and round again; each carries its share.
static func _piggy_break(p: Player, at: Vector2, pay: float, full: bool) -> void:
	if p.dead:
		return
	PlayLook.fx_pig_break(p, at, full)
	Prisms._sfx(p, &"shield_break", 0.8, 1.1, true)
	Prisms._pulse(p, &"piggy")
	# what was saved was dealt with his own bonus already in it: that one is not counted a second time
	var each := pay / float(PIGGY_COINS) / maxf(p.stats.get_stat(&"dmg_mul"), 0.01)
	var near: Array[Enemy] = []
	for i in PIGGY_COINS:
		var e := Prisms._nearest(p, p.position, near, PIGGY_RANGE)
		if e == null:
			break
		near.append(e)
	if near.is_empty():
		return
	for i in PIGGY_COINS:
		var e := near[i % near.size()]
		var key := e.get_instance_id()
		var sec := PIGGY_LAND + 0.05 * i
		PlayLook.fx_coin(p, at, e, sec, i)
		p.world.defer(sec, func() -> void: _coin_lands(p, key, each, at))


static func _coin_lands(p: Player, key: int, worth: float, from: Vector2) -> void:
	if p.dead:
		return
	var e := Prisms._alive(key)
	if e == null:
		e = p.world.nearest_enemy(p.position, PIGGY_RANGE)
	if e == null:
		return
	var h := Hit.make(&"proc", 0.0, &"proc").with_knock(12.0).with_tag(&"prism_piggy")
	# (it was weighed by whom it hit when it was dealt: an elite or a boss is not weighed a second time)
	h.flat = worth / (maxf(p.stats.get_stat(&"big_dmg"), 0.01) if e.big() else 1.0)
	h.can_crit = false
	h.melee = false
	h.origin = from
	p.world.hit_one(e, h)
	Prisms._sfx(p, &"orb_pickup", 0.6, 1.2)


# --- 그대로 멈춰라: the skill, and everybody stands still -------------------------------------------------------------------------

## Those who still wear one of the two marks below, for a run that is left (how long it lasts stands on the enemy itself) ...
static func _marked(p: Player, meta: StringName) -> Array:
	return p.world.enemies.filter(func(e: Enemy) -> bool: return not e.dead and float(e.get_meta(meta, -1.0)) > G.t).map(func(e: Enemy) -> int:
		return FightSave.foe_num(e.get_instance_id()))


## ... and back into the list that draws them.
static func _mark_again(on: Array[Enemy], list: Array) -> void:
	on.clear()
	for n: int in list:
		if FightSave.foe(n) != null:
			on.append(FightSave.foe(n))


static func _statues(p: Player) -> void:
	var marked: Array[Enemy] = []
	var g := Prisms.glyph_of(&"statues")
	var next: Array[float] = [0.0]
	p.keep_vars(&"statues", next, [], [0])
	p.keep(&"statues_on", _marked.bind(p, M_STATUE), func(list: Array) -> void: _mark_again(marked, list))
	var on_skill := func(_kind: StringName) -> void:
		if G.t < next[0]:
			return
		next[0] = G.t + STATUES_GAP
		p.set_buff(&"prism_statues", g, STATUES_GAP, 0)
		p.world.defer(0.0, func() -> void:
			if p.dead:
				return
			marked.clear()
			for e: Enemy in p.world.enemies:
				if e.dead or not e.targetable:
					continue
				e.stun(STATUES_TIME)
				var sec := minf(e.stun_t, STATUES_TIME)       # (a boss, and a brute, stand still for less)
				if sec <= 0.0:
					continue
				e.set_meta(M_STATUE, G.t + sec)
				e.add_vuln(&"prism_statues", STATUES_DMG, sec)      # (the shared bucket: at most +50 % in all)
				marked.append(e)
			PlayLook.fx_statues(p)
			Prisms._sfx(p, &"telegraph_tick", 0.9, 0.6, true)
			Prisms._pulse(p, &"statues"))
	var on_draw := func(ci: CanvasItem) -> void:
		for i in range(marked.size() - 1, -1, -1):
			if not is_instance_valid(marked[i]) or marked[i].dead:
				marked.remove_at(i)
				continue
			var left := float(marked[i].get_meta(M_STATUE, -1.0)) - G.t
			if left <= 0.0:
				marked.remove_at(i)
				continue
			PlayLook.draw_statue(ci, p, marked[i], left)
	p.on(&"skill", on_skill, PRISM)
	p.on(&"draw_world", on_draw, PRISM)


# --- 박치기: they are pulled together and knock their heads -----------------------------------------------------------------------

static func _bonk(p: Player) -> void:
	var g := Prisms.glyph_of(&"bonk")
	var next: Array[float] = [0.0]
	var dizzy: Array[Enemy] = []
	p.keep_vars(&"bonk", next, [], [0])
	p.keep(&"bonk_on", _marked.bind(p, M_DIZZY), func(list: Array) -> void: _mark_again(dizzy, list))
	var on_connect := func(_h: Hit, e: Enemy) -> void:
		if G.t < next[0]:
			return
		next[0] = G.t + BONK_EVERY
		p.set_buff(&"prism_bonk", g, BONK_EVERY, 0)
		var at := e.position
		var key := e.get_instance_id()
		p.world.defer(0.0, func() -> void: _bonk_pull(p, key, at, dizzy))
	var on_draw := func(ci: CanvasItem) -> void:
		for i in range(dizzy.size() - 1, -1, -1):
			if not is_instance_valid(dizzy[i]) or dizzy[i].dead or G.t >= float(dizzy[i].get_meta(M_DIZZY, -1.0)):
				dizzy.remove_at(i)
				continue
			PlayLook.draw_dizzy(ci, p, dizzy[i])
	p.on(&"basic_connect", on_connect, PRISM)
	p.on(&"draw_world", on_draw, PRISM)


static func _bonk_pull(p: Player, key: int, at: Vector2, dizzy: Array[Enemy]) -> void:
	if p.dead:
		return
	var heads: Array[Enemy] = []
	var first := Prisms._alive(key)
	if first != null:
		at = first.position
		heads.append(first)
	while heads.size() < BONK_MAX:
		var e := Prisms._nearest(p, at, heads, BONK_REACH * p.area())
		if e == null:
			break
		heads.append(e)
	if heads.is_empty():
		return
	for e in heads:
		var v := at - e.position
		var way := v.length() - e.radius - (first.radius if first != null else 0.0)
		if e == first or e.leads() or way <= 4.0:
			continue
		e.knockback(v, way, 14.0)
		PlayLook.fx_pull(p, e, v.normalized())
	p.world.defer(BONK_PULL, func() -> void: _bonk_heads(p, heads, at, dizzy))


static func _bonk_heads(p: Player, heads: Array[Enemy], at: Vector2, dizzy: Array[Enemy]) -> void:
	if p.dead:
		return
	var live: Array[Enemy] = []
	for e: Variant in heads:
		if is_instance_valid(e) and not (e as Enemy).dead and (e as Enemy).targetable:
			live.append(e as Enemy)
	if live.is_empty():
		return
	var h := Hit.make(&"proc", BONK_MULT, &"proc").with_knock(8.0).with_stun(BONK_STUN).with_tag(&"prism_bonk")
	h.melee = false
	h.origin = at
	PlayLook.fx_bonk(p, at, live[0])
	p.world.add_hitstop(0.05)
	G.haptic(2)
	Prisms._sfx(p, &"hit_heavy", 0.9, 1.35, true)
	p.world.strike_list(live, h)
	for e in live:
		if not e.dead:
			e.set_meta(M_DIZZY, G.t + minf(e.stun_t, BONK_STUN))
			if not e in dizzy:
				dizzy.append(e)
	Prisms._pulse(p, &"bonk")
