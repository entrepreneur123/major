class_name PrismsSafe
## THE PRISMS OF THE MOMENT IN WHICH NOTHING HURTS HIM (their rows stand in Prisms.LIST, the look of it in Untouchable).
## Each answers the question "and what do I do with it?" in its own way:
##   비눗방울      it takes one blow for him and bursts: he goes in while it is whole
##   지금은 무적   it comes round like a clock, with somebody near: he runs right through them and they fly
##   죽은 척       a blow lays him flat; they gather and gape, and he picks the moment to jump up among them
## None of them can be on all the time, whatever else he has: each states its turn-over in its detail text.

const PRISM := &"prism"
# 비눗방울
const BUBBLE_WAIT := 7.0            # quiet seconds until the next one (counted from the last blow, a burst is one)
const BUBBLE_SAFE := 1.0            # s nothing hurts him after it burst
const BUBBLE_R := 150.0             # × area
const BUBBLE_MULT := 2.0
const BUBBLE_STUN := 0.5
const BUBBLE_KNOCK := 60.0
# 지금은 무적
const RAM_EVERY := 9.0              # s from one beginning to the next
const RAM_TIME := 2.0
const RAM_NEAR := 200.0             # px to the edge of an enemy: without anybody so near it waits
const RAM_RUN := 0.30
const RAM_TOUCH := 16.0             # px from his edge to theirs
const RAM_MULT := 3.0
const RAM_KNOCK := 150.0
const RAM_GAP := 0.5                # s before the same one can be run over again
const M_RAM := &"prism_ram"         # enemy meta: not again before
# 죽은 척
const POSSUM_EVERY := 8.0
const POSSUM_HALF := 0.5            # what is left of the blow that made him lie down
const POSSUM_MAX := 2.5             # s he can lie there at most ...
const POSSUM_MIN := 0.7             # ... and at least (or the thumb that is running already would pull him up at once)
const POSSUM_SEE := 200.0           # px: who stands so near gapes at him
const POSSUM_R := 160.0             # × area
const POSSUM_MULT := 9.0
const POSSUM_STUN := 1.0
const POSSUM_KNOCK := 90.0
const POSSUM_SAFE := 0.4            # s he is still safe on his feet
const POSSUM_FALL := 0.42           # s to the floor
const POSSUM_WORD := "털썩"
const POSSUM_UP := "까꿍!"


# --- 비눗방울 ------------------------------------------------------------------------------------------------------------

class Bubble:
	var last_hurt: float = -99.0
	var up: bool = false
	var up_at: float = -9.0


static func bubble(p: Player) -> void:
	var st := Bubble.new()
	p.vars[&"barrier_state"] = st
	p.keep_vars(&"barrier", st, [&"up"], [])      # (how long ago he was struck: FightSave "calm")
	Untouchable.wear(p)
	var g := Prisms.glyph_of(&"barrier")
	var blow_it := func() -> void:
		if p.dead or st.up:
			return
		st.up = true
		st.up_at = G.t
		p.set_buff(&"prism_barrier", g, Prisms.HOLD, 1)
		Prisms._sfx(p, &"shield_up", 0.8, 1.0, true)
		PrismLook.fx_barrier_up(p)
		Prisms._pulse(p, &"barrier")
	p.on(&"stage_start", func(_stage: int) -> void: blow_it.call(), PRISM)
	p.on(&"update", func(_dt: float) -> void:
		if not st.up and G.t - st.last_hurt >= BUBBLE_WAIT:
			blow_it.call(), PRISM)
	p.on(&"hurt", func(_h: Hit) -> void:
		st.last_hurt = G.t
		if not st.up:
			p.set_buff(&"prism_barrier", g, BUBBLE_WAIT, 0), PRISM)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if not st.up or h.amount <= 0.0:
			return
		h.amount = 0.0
		st.up = false
		st.last_hurt = G.t
		p.set_buff(&"prism_barrier", g, BUBBLE_WAIT, 0)
		Untouchable.give(p, BUBBLE_SAFE)
		G.haptic(2)
		Prisms._sfx(p, &"shield_break", 0.9, 1.0, true)
		PrismLook.fx_barrier_break(p)
		Prisms._pulse(p, &"barrier")
		Prisms._nova(p, BUBBLE_R, BUBBLE_MULT, BUBBLE_STUN, BUBBLE_KNOCK, &"prism_barrier"), &"prism_barrier")
	p.on(&"draw_back", func(ci: CanvasItem, _fig: Rig.Joints) -> void:       # behind him: his hands and his weapon stay in sight
		if st.up and not p.cloaked and not p.dead:
			PrismLook.draw_barrier(ci, G.t - st.up_at, p.draw_face()), PRISM)


# --- 지금은 무적 ----------------------------------------------------------------------------------------------------------

static func ram(p: Player) -> void:
	var s := {"until": -1.0, "ready": 0.0, "puff": 0.0}
	p.keep_vars(&"prism_ram", s, [], ["until", "ready"])
	Untouchable.wear(p)
	var g := Prisms.glyph_of(&"ram")
	p.on(&"update", func(dt: float) -> void:
		if p.dead:
			return
		if G.t < float(s.until):
			_run_over(p)
			s.puff = float(s.puff) + dt
			if float(s.puff) > 0.06 and p.vel.length_squared() > 22500.0:
				s.puff = 0.0
				var d := p.vel.normalized()
				var up := Vector2(0.0, -14.0 - 78.0 * G.rng_fx.randf()) * p.big
				G.fx.play_line(PerksToys.A_SKID, p.position - d * 78.0 + up, p.position - d * 24.0 + up, 13.0, 0.16, {"under": true})
			return
		if G.t < float(s.ready):
			return
		if not PerksToys._playing(p) or not _somebody(p, RAM_NEAR):
			return
		s.until = G.t + RAM_TIME
		s.ready = G.t + RAM_EVERY
		Untouchable.give(p, RAM_TIME)
		p.stats.add(&"prism_ram", &"move", RAM_RUN, "buff", float(s.until))
		p.set_buff(&"prism_ram", g, RAM_EVERY, 1)
		p.pop_squash(0.8, 1.24)
		G.fx.play(PerksToys.A_GLINT, p.position + Vector2(0.0, -62.0) * p.big, Vector2.UP, 74.0, 0.26, {"mode": Brush.GOLD, "follow": p})
		Prisms._sfx(p, &"ui_ready", 0.9, 1.5, true)
		Prisms._pulse(p, &"ram"), PRISM)


static func _somebody(p: Player, near: float) -> bool:
	for e: Enemy in p.world.enemies:
		if not e.dead and e.targetable and Perks.gap(p, e) <= near:
			return true
	return false


static func _run_over(p: Player) -> void:
	var hit: Array[Enemy] = []
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable or Perks.gap(p, e) > Cfg.PLAYER_RADIUS + RAM_TOUCH or G.t < float(e.get_meta(M_RAM, -1.0)):
			continue
		e.set_meta(M_RAM, G.t + RAM_GAP)
		hit.append(e)
	if hit.is_empty():
		return
	var h := Hit.make(&"proc", RAM_MULT, &"proc").with_knock(RAM_KNOCK).with_tag(&"prism_ram")
	h.origin = p.position - p.vel.normalized() * 30.0       # (they fly the way he runs)
	p.world.defer(0.0, func() -> void:
		var there: Array[Enemy] = []
		for e: Variant in hit:
			if is_instance_valid(e) and not (e as Enemy).dead:
				there.append(e)
				G.fx.play(PerksToys.A_BUMP, (e as Enemy).chest(), Vector2.RIGHT, 40.0, 0.24, {"mode": Brush.GOLD, "col": Pal.GOLD})
		p.world.strike_list(there, h)
		G.fx.shake(0.3)
		Prisms._sfx(p, &"hit_heavy", 0.6, 1.2))


# --- 죽은 척 -------------------------------------------------------------------------------------------------------------

static func possum(p: Player) -> void:
	# t: how long he has been lying (-1 = he is on his feet) · to: when he gets up at the latest · ready: not again before
	# falls: the blow that is landing right now lays him down
	var s := {"t": -1.0, "to": 0.0, "ready": 0.0, "falls": false}
	var kept := [["t"], ["to", "ready"]]
	p.keep(&"prism_possum", FightSave.take.bindv([s] + kept), func(d: Variant) -> void:
		FightSave.give(d, s, kept[0], kept[1])
		if float(s.t) >= 0.0:
			Untouchable.hold(p, float(s.to)))
	Untouchable.wear(p)
	var g := Prisms.glyph_of(&"possum")
	var flat := Rig.new_pose()
	var rise := func(boo: bool) -> void:
		s.t = -1.0
		Untouchable.let_go(p)
		p.stun_t = 0.0
		p.pop_squash(0.72, 1.36)
		if not boo:
			return
		p.vz = 260.0
		Untouchable.give(p, POSSUM_SAFE)
		G.fx.text(p.position + Vector2(0.0, -146.0), POSSUM_UP, Pal.DARK, 32, 0.7)
		Prisms._sfx(p, &"dash", 0.9, 1.4, true)
		Prisms._nova(p, POSSUM_R, POSSUM_MULT, POSSUM_STUN, POSSUM_KNOCK, &"prism_possum")
	p.on(&"stage_start", func(_stage: int) -> void:
		s.t = -1.0
		Untouchable.let_go(p), PRISM)
	p.on(&"stage_clear", func(_stage: int) -> void:
		if float(s.t) >= 0.0:
			rise.call(false), PRISM)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		s.falls = h.amount > 0.0 and h.tag != Player.STING and G.t >= float(s.ready) and not Perks._casting(p)
		if s.falls:
			h.amount *= POSSUM_HALF, PRISM)
	p.on(&"hurt", func(_h: Hit) -> void:
		if p.dead or p.hp <= 0.0 or not s.falls:
			return
		s.falls = false
		s.t = 0.0
		s.to = G.t + POSSUM_MAX
		s.ready = G.t + POSSUM_EVERY
		p.cancel_action()                        # (a swing no blow could stop: from the floor he strikes nobody)
		p.push = Vector2.ZERO
		p.stun_t = maxf(p.stun_t, POSSUM_MAX + 0.1)
		Untouchable.hold(p, float(s.to))
		p.set_buff(&"prism_possum", g, POSSUM_EVERY, 0)
		Prisms._pulse(p, &"possum"), PRISM)
	p.on(&"update", func(dt: float) -> void:
		var was := float(s.t)
		if was < 0.0:
			return
		s.t = was + dt
		if p.dead:
			s.t = -1.0
			Untouchable.let_go(p)
		elif float(s.t) >= POSSUM_MAX or float(s.t) >= POSSUM_MIN and Pad.steering():
			rise.call(true)
		elif was < POSSUM_FALL and float(s.t) >= POSSUM_FALL:
			G.fx.dust(p.position, 5, 120.0)
			G.fx.text(p.position + Vector2(0.0, -74.0), POSSUM_WORD, Pal.DARK, 26, 0.7)
			Prisms._sfx(p, &"jump_land", 0.8, 0.8, true)
			for e: Enemy in p.world.enemies_in_circle(p.position, POSSUM_SEE):
				if not e.dead and e.targetable:
					e.stare(POSSUM_MAX - POSSUM_FALL), PRISM)
	p.on(&"pose", func(out: PackedFloat32Array) -> bool:
		if float(s.t) < 0.0:
			return false
		Rig.sample(Player.DEATH, minf(float(s.t) / POSSUM_FALL * 0.86, 1.0), flat)
		var w := out[Rig.WEAPON_F]
		var v := out[Rig.WEAPON_B]
		for c in out.size():
			out[c] = flat[c]
		out[Rig.WEAPON_F] = w
		out[Rig.WEAPON_B] = v
		out[Rig.ROOT_X] *= 0.2                   # (he falls where he stood: on his ring)
		return true, PRISM)
