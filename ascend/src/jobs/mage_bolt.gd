extends "res://src/jobs/mage_form.gd"
## 번개의 마법사 — the mage's LIGHTNING form: TEMPO and CHAINS. The quickest hand of the three; it clears
## a crowd of small bodies and has the least to say to one big one.
##
##   basic   the throws are a quarter faster and each bolt is weaker, but it JUMPS: from the body it
##           hit to the nearest one, and on (three jumps, four for the big bolt), weaker at every jump.
##           Nothing goes through any more: lightning stops in the first body and runs along the rest.
##   trait   메아리's extra bolt does not fly: it comes down from the sky on the target (벼락) and jumps twice.
##   skill   번개 폭풍: for a short time 벼락 falls on what stands near him, body after body. He is free to
##           walk while it lasts; the storm goes with him. The same body is not struck twice in a row.
##
## Lightning is told by its SHAPES: thin, jagged, there for a few frames and gone. A white-blue body
## (Pal.MAGE_BOLT_B) inside an ink line; thin outlines in a deep electric blue (Pal.MAGE_BOLT).
## Nothing here keeps a list of enemies: the storm's "struck a moment ago" is a timer on the enemy.

const M_ZAP := &"mage_zap"           # meta on the enemy: the game time the storm may strike it again
const BOLT_MULT := 0.62              # × the throw: single bolts are the weakest of the three
const TEMPO := 0.78                  # × the length of every throw
const JUMPS := 3
const JUMPS_BIG := 4
const JUMPS_ECHO := 2
const JUMP_R := 150.0                # how far a jump reaches, edge to edge (× area)
const JUMP_FALL := 0.6               # each jump carries this share of the one before
# ---- skill: 번개 폭풍 -------------------------------------------------------------------------------------------
const SK_DUR := 0.60                 # 36 frames: the shortest cast of the three (the storm then runs by itself)
const SK_T_START := 16.0 / 60.0
const SK_T_FREE := 0.42
const STORM_R := 440.0               # the storm's edge round the hero (× area): what he can throw at, it can strike
const STORM_DUR := 2.6
const STORM_GAP := 0.2               # one 벼락 every ...
const STORM_MULT := 0.8
const STORM_JUMPS := 2               # every 벼락 of the storm runs on to two more bodies
const STORM_AGAIN := 0.62            # the same body is not struck again sooner than this
# ---- cinematic -------------------------------------------------------------------------------------------------
const CINE_DUR := 1.70
const CINE_T_UP := 0.52
const CINE_T_HIT := 0.60
const CINE_T_BURST := 1.00
const CINE_T_TITLE := 1.12
const CINE_T_RAMP := 1.50

const TR_SHOVE := 0.8                 # 가까운 적 밀치기: what the arc off a thrown body starts with (× ATK)
const INK := Pal.DARK
const SKY := 620.0                   # px above its target a 벼락 starts (off the top of the screen)

static var _zz := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

var _pl: Player = null
var _seen: Array[Enemy] = []         # one chain's bodies (cleared when the chain is done: never held)
var _storm_t: float = 0.0
var _storm_next: float = 0.0
var _storm_i: int = 0
var _storm_cast: int = 0
var _storm_dry: int = 0
var _clip_skill: Array = []
var _clip_cine: Array = []
var _cine_t: float = 0.0


func _init() -> void:
	accent = Pal.MAGE_BOLT
	accent_b = Pal.MAGE_BOLT_B
	skill_label = "번개 폭풍"
	skill_icon = &"mage_bolt"
	skill_cd = 8.0
	heal = 0.30
	bolt_speed = 2.2                  # there, not on its way
	bolt_turn = 2.5
	basic_tempo = TEMPO


func setup(base_stance: PackedFloat32Array) -> void:
	stance = base_stance
	# 번개 폭풍 (36 f): a short dip, and the staff is thrown straight up at the sky and held there.
	_clip_skill = Rig.clip(stance, [
		{"t": 0.0, "p": {"armF": 40, "elbowF": 54, "weaponF": 84}},
		{"t": 7.0 / 36.0, "p": {"armF": 22, "elbowF": 70, "weaponF": 96, "armB": -20, "elbowB": 40, "torso": 12, "spine": 8, "head": 10,
			"rootY": 7, "legF": 22, "kneeF": 28, "legB": -18, "kneeB": 24}, "e": "out_cubic"},
		{"t": 13.0 / 36.0, "hold": true, "p": {"rootY": 8, "torso": 14}},
		{"t": 16.0 / 36.0, "p": {"armF": 178, "elbowF": 2, "weaponF": 0, "strAF": 0.3, "armB": -40, "elbowB": 10, "torso": -8, "spine": -10,
			"head": -18, "rootY": -8, "squash": 0.08, "legF": 6, "kneeF": 0, "legB": -8, "kneeB": 0}, "e": "in_quad", "smear": 1},
		{"t": 17.0 / 36.0, "hold": true, "p": {}},
		{"t": 24.0 / 36.0, "prev": true, "p": {"strAF": 0.05, "armF": 170, "torso": -5, "rootY": -3, "squash": 0.0}, "e": "out_back"},
		{"t": 29.0 / 36.0, "hold": true, "p": {"torso": -4}},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	], {"lag": {"head": 0.04}})
	# The awakening (1.7 s): he gathers himself low; the staff goes up; the sky answers it; he stands in
	# the light with the staff still raised, then lets it fall on everything at once.
	_clip_cine = Rig.clip(stance, [
		{"t": 0.0, "p": {}},
		{"t": 0.30 / CINE_DUR, "p": {"armF": 20, "elbowF": 74, "weaponF": 98, "armB": -24, "elbowB": 44, "torso": 16, "spine": 10, "head": 14,
			"rootY": 9, "legF": 24, "kneeF": 32, "legB": -20, "kneeB": 28}, "e": "out_cubic"},
		{"t": (CINE_T_UP - 0.06) / CINE_DUR, "hold": true, "p": {"rootY": 10, "torso": 18}},
		{"t": CINE_T_UP / CINE_DUR, "p": {"armF": 178, "elbowF": 2, "weaponF": 0, "strAF": 0.3, "armB": -44, "elbowB": 8, "torso": -8, "spine": -12,
			"head": -26, "rootY": -9, "squash": 0.08, "legF": 6, "kneeF": 0, "legB": -8, "kneeB": 0}, "e": "in_quad", "smear": 1},
		{"t": CINE_T_HIT / CINE_DUR, "p": {"strAF": 0.0, "armF": 170, "elbowF": 16, "weaponF": 4, "torso": 4, "spine": 4, "head": -10, "rootY": 5,
			"squash": -0.06, "armB": -30, "elbowB": 30, "legF": 18, "kneeF": 22, "legB": -18, "kneeB": 20}, "e": "out_quad"},
		{"t": 0.92 / CINE_DUR, "p": {"armF": 174, "elbowF": 8, "weaponF": 2, "torso": -4, "spine": -6, "head": -22, "rootY": -3, "squash": 0.0,
			"armB": -36, "elbowB": 16, "legF": 10, "kneeF": 6, "legB": -12, "kneeB": 6}, "e": "out_back"},
		{"t": CINE_T_BURST / CINE_DUR, "p": {"armF": 70, "elbowF": 8, "weaponF": 12, "strAF": 0.26, "armB": 30, "elbowB": 40, "torso": 22, "spine": 12,
			"head": 8, "rootY": 5, "rootX": 5, "squash": -0.05, "legF": 26, "kneeF": 28, "legB": -22, "kneeB": 16}, "e": "in_quad", "smear": 1},
		{"t": 1.4 / CINE_DUR, "p": {"strAF": 0.04, "armF": 66, "elbowF": 14, "torso": 16, "spine": 7, "rootY": 3, "squash": 0.0}, "e": "out_back"},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	], {"lag": {"head": 0.03}})


func awaken_stats(p: Player) -> void:
	_pl = p
	var s := p.stats
	s.add_base(&"max_hp", 10.0)
	s.add_base(&"atk", float(s.base[&"atk"]) * 0.10)
	s.add_base(&"aspd", 0.15)
	s.add_base(&"move", float(s.base[&"move"]) * 0.05)


# ---- the jumps --------------------------------------------------------------------------------------------------------

## Lightning runs on from `from` (already struck): to the nearest body within reach that this chain has
## not touched, and on from there, `jumps` times. The first jump carries `mult` × JUMP_FALL.
func chain(p: Player, from: Enemy, mult: float, jumps: int) -> void:
	_seen.clear()
	_seen.append(from)
	var ground := from.position
	var chest := from.chest()
	var reach := JUMP_R * p.area()
	var m := mult
	var list := G.world.enemies
	for _i in jumps:
		var nxt: Enemy = null
		var best := INF
		for e in list:
			if e.dead or not e.targetable or _seen.has(e):
				continue
			var lim := reach + e.radius
			var d := e.position.distance_squared_to(ground)
			if d > lim * lim or d >= best:
				continue
			best = d
			nxt = e
		if nxt == null:
			break
		m *= JUMP_FALL
		var to := nxt.chest()
		G.fx.bolt(chest, to, Pal.MAGE_BOLT_B, 2.4, 0.1)
		var h := Hit.make(&"proc", m, &"proc").with_tag(&"mage_bolt_jump")
		h.melee = false
		h.origin = ground
		h.knock = 0.0
		h.no_flinch = true
		_seen.append(nxt)
		ground = nxt.position
		chest = to
		G.world.hit_one(nxt, h)
	_seen.clear()


## Short jagged forks thrown off `at` (`n` of them, `len` px): what lightning leaves where it lands.
func _fx_forks(at: Vector2, len: float, n: int) -> void:
	var a0 := G.rng_fx.randf() * TAU
	for i in n:
		var a := a0 + TAU * float(i) / float(n) + G.rng_fx.randf_range(-0.4, 0.4)
		G.fx.bolt(at, at + Vector2(cos(a), sin(a) * 0.8) * len * G.rng_fx.randf_range(0.8, 1.3), Pal.MAGE_BOLT_B, 1.4, 0.08)


## One 벼락 from the sky on `e`.
func _fx_strike(e: Enemy, big: bool) -> void:
	var fx := G.fx
	var to := e.chest()
	var side := 70.0 if (e.seed_id + int(G.t * 7.0)) % 2 == 0 else -70.0
	fx.bolt(to + Vector2(side, -SKY), to, Pal.MAGE_BOLT_B, 5.5 if big else 3.6, 0.16 if big else 0.13)
	fx.ring(e.position, 6.0, 44.0 if big else 34.0, 0.12, INK, 3.0, 0.5)
	_fx_forks(to, 30.0 if big else 22.0, 2)


# ---- the bolts ------------------------------------------------------------------------------------------------------

func bolt_hit(p: Player, kind: int, e: Enemy, at: Vector2, dir: Vector2, sid: int, mult: float, src: StringName) -> int:
	_pl = p
	var big := kind == K_BIG
	var m := mult * BOLT_MULT
	var h := Hit.make(src, m, &"medium" if big else &"shot").with_tag(&"mage_bolt")
	h.swing_id = sid
	h.melee = false
	h.dir = dir
	h.origin = at - dir * 30.0
	if big:
		h.knock = 18.0
	else:
		h.knock = 0.0
		h.no_flinch = true
	G.world.hit_one(e, h)
	chain(p, e, m, JUMPS_BIG if big else JUMPS)
	if big:
		G.fx.ring(e.position, 6.0, 40.0, 0.1, INK, 3.0, 0.5)
	return 1


func shove(p: Player, list: Array[Enemy]) -> void:
	_pl = p
	for e in list:
		if not e.dead:
			chain(p, e, TR_SHOVE, JUMPS_ECHO)
			return                     # one arc off the first of them


func fx_shove(p: Player, r: float) -> bool:
	G.fx.ring(p.position, r * 0.25, r, 0.18, INK, 4.0, 0.62)
	_fx_forks(p.chest(), r * 0.8, 6)
	return true


func bolt_end(_kind: int, at: Vector2, _dir: Vector2) -> void:
	_fx_forks(at + Vector2(0.0, -30.0), 20.0, 2)


## 메아리 in this form: the extra bolt is a 벼락 on the target, and it jumps on twice.
func echo(p: Player, tgt: Enemy, mult: float) -> bool:
	if tgt == null or tgt.dead or not tgt.targetable:
		return true
	_pl = p
	var m := mult * BOLT_MULT
	_fx_strike(tgt, false)
	Sfx.play(&"thunder", 0.35, 1.5)
	var h := Hit.make(&"proc", m, &"shot").with_tag(&"mage_echo")
	h.melee = false
	h.origin = tgt.position + Vector2(0.0, -40.0)
	h.knock = 0.0
	h.no_flinch = true
	G.world.hit_one(tgt, h)
	chain(p, tgt, m, JUMPS_ECHO)
	return true


## A flying bolt: one jagged line, its head on the bolt and its tail thinning behind it. It is drawn
## anew every other frame (lightning never holds a shape).
func draw_bolt(ci: CanvasItem, kind: int, at: Vector2, dir: Vector2, age: float, id: int) -> bool:
	var big := kind == K_BIG
	var n := Vector2(-dir.y, dir.x)
	var step := (22.0 if big else 15.0) * minf(1.0, age * 16.0 + 0.4)
	var amp := 9.0 if big else 6.0
	var sd := (int(age * 30.0) + id * 7) & 1023
	_zz[0] = at + dir * (amp * 0.8)
	for i in range(1, 6):
		sd = (sd * 73 + 41) & 1023
		var side := 1.0 if i % 2 == 0 else -1.0
		_zz[i] = at - dir * (step * float(i)) + n * (side * amp * (0.55 + 0.45 * float(sd % 100) / 100.0))
	var w := 5.6 if big else 3.8
	Ink.path(ci, _zz, w + 3.6, INK, 2.4, 6)
	Ink.path(ci, _zz, w, Pal.MAGE_BOLT_B, 0.8, 6)
	return true


func fx_cast(_p: Player, kind: int, at: Vector2, dir: Vector2) -> bool:
	if kind == K_BIG:
		_fx_forks(at, 26.0, 3)
		G.fx.ring(at, 6.0, 30.0, 0.1, INK, 3.0, 1.0)
	else:
		G.fx.bolt(at, at + dir.rotated(0.7) * 20.0, Pal.MAGE_BOLT_B, 1.4, 0.06)
	return true


# ---- skill: 번개 폭풍 -------------------------------------------------------------------------------------------------

func skill(_p: Player) -> Dictionary:
	return {
		"id": &"mage_bolt", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": _clip_skill, "move": walk, "legs": walk > 0.0,
		"aim": "keep", "aim_pose": 0.0, "cancel": SK_T_FREE / SK_DUR,
		"on_start": _sk_start,
		"events": [{"t": SK_T_START / SK_DUR, "fn": _sk_begin}],
	}


func _sk_start(p: Player) -> void:
	_pl = p
	if walk <= 0.0:
		p.vel = Vector2.ZERO
	p.aim_target = null
	Sfx.play(&"awaken_charge", 0.5, 1.9)
	G.fx.ring(p.position, 110.0, 18.0, 0.24, INK, 3.0, 0.5)
	G.fx.zoom_punch(0.02)


## The staff is up: the storm begins (it runs in tick() from here, with or without him standing still).
func _sk_begin(p: Player) -> void:
	_storm_t = STORM_DUR * (1.0 + again)   # 마법 한 번 더: this skill goes on for that much longer
	_storm_next = 0.0
	_storm_cast = p.cast_id
	_storm_dry = 0
	var top := staff_top(p)
	G.fx.bolt(top + Vector2(-50.0, -SKY), top, Pal.MAGE_BOLT_B, 6.0, 0.18)
	G.fx.ring(p.position, 30.0, STORM_R * p.area(), 0.22, INK, 4.0, 1.0)
	G.fx.shake(0.4)
	G.fx.flash(Pal.LIGHT, 0.12, 0.07)
	Sfx.play(&"thunder", 0.9, 1.0)
	G.haptic(2)


func tick(p: Player, dt: float) -> void:
	if _storm_t <= 0.0:
		return
	if p.dead:
		_storm_t = 0.0
		return
	_storm_t -= dt
	_storm_next -= dt
	while _storm_next <= 0.0:
		_storm_next += STORM_GAP
		_storm_strike(p)


## The storm's next 벼락: on the next body inside its edge that was not struck a moment ago (the bodies
## are taken in turn, so a crowd is swept and one big body is only struck every STORM_AGAIN seconds).
func _storm_strike(p: Player) -> void:
	var list := G.world.enemies
	var n := list.size()
	var reach := STORM_R * p.area()
	var tgt: Enemy = null
	for k in n:
		var e := list[(_storm_i + k) % n]
		if e.dead or not e.targetable or G.t < float(e.get_meta(M_ZAP, 0.0)):
			continue
		var lim := reach + e.radius
		if e.position.distance_squared_to(p.position) > lim * lim:
			continue
		tgt = e
		_storm_i = (_storm_i + k + 1) % n
		break
	if tgt == null:
		# nobody to strike: every third beat one falls on the bare floor, so the storm is still seen
		_storm_dry += 1
		if _storm_dry % 3 == 1:
			var a := G.rng_fx.randf() * TAU
			var at := p.position + Vector2(cos(a), sin(a) * 0.8) * reach * (0.35 + 0.5 * G.rng_fx.randf())
			G.fx.bolt(at + Vector2(40.0, -SKY), at, Pal.MAGE_BOLT_B, 3.0, 0.12)
			G.fx.ring(at, 4.0, 26.0, 0.1, INK, 2.5, 0.5)
		return
	tgt.set_meta(M_ZAP, G.t + STORM_AGAIN)
	_fx_strike(tgt, true)
	Sfx.play(&"thunder", 0.4, 1.3 + 0.1 * float(_storm_i % 3))
	var h := Hit.make(&"skill", STORM_MULT, &"shot").with_tag(&"mage_storm")
	h.cast_id = _storm_cast
	h.melee = false
	h.origin = tgt.position + Vector2(0.0, -40.0)
	h.knock = 0.0
	G.world.hit_one(tgt, h)
	chain(p, tgt, STORM_MULT, STORM_JUMPS)


func has_marks() -> bool:
	return _storm_t > 0.0


## The storm's edge: one thin line round him for as long as it lasts (it trembles; it is never filled).
func draw_marks(ci: CanvasItem) -> void:
	var p := _pl
	if _storm_t <= 0.0 or p == null or not is_instance_valid(p) or p.dead:
		return                        # (a fallen hero's job is not ticked any more: the storm ends with him)
	Fx.hoop(ci, p.position, STORM_R * p.area(), 2.5, Pal.MAGE_BOLT, 3 + (int(G.t * 12.0) & 1))


# ---- the awakening -----------------------------------------------------------------------------------------------------

func cinematic(p: Player) -> float:
	lit = 0.0
	_pl = p
	p.start_action({
		"id": &"mage_bolt_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": _clip_cine, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false,
		"on_start": _cine_start, "on_update": _cine_update, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_HIT / CINE_DUR, "fn": _cine_hit},
			{"t": CINE_T_BURST / CINE_DUR, "fn": _cine_burst},
			{"t": CINE_T_TITLE / CINE_DUR, "fn": _cine_title},
			{"t": CINE_T_RAMP / CINE_DUR, "fn": _cine_ramp},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	_cine_t = 0.0
	Sfx.play(&"awaken_charge", 1.0, 1.6)
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.ring(p.position, 160.0, 20.0, 0.25, INK, 4.0)


func _cine_update(p: Player, f: float, dt: float) -> void:
	var t := f * CINE_DUR
	var z := 1.0
	if t < CINE_T_BURST:
		z = lerpf(1.0, 1.35, Mx.ease(Mx.E.OUT_CUBIC, minf(t / 0.3, 1.0)))
	elif t < CINE_T_BURST + 0.12:
		z = lerpf(1.35, 0.95, (t - CINE_T_BURST) / 0.12)
	else:
		z = lerpf(0.95, 1.0, Mx.ease(Mx.E.OUT_QUAD, minf((t - CINE_T_BURST - 0.12) / 0.35, 1.0)))
	G.fx.base_zoom = z
	# he stands in it: short arcs jump off the staff's head until he lets it go
	if t >= CINE_T_HIT and t < CINE_T_BURST:
		_cine_t -= dt
		if _cine_t <= 0.0:
			_cine_t = 0.06
			var top := staff_top(p)
			var a := G.rng_fx.randf() * TAU
			G.fx.bolt(top, top + Vector2(cos(a), sin(a) * 0.7) * G.rng_fx.randf_range(50.0, 110.0), Pal.MAGE_BOLT_B, 2.2, 0.08)


func _cine_hit(p: Player) -> void:
	lit = 1.0                         # the costume turns: the band, the rod on the staff, the spark on the hat
	Sfx.play(&"thunder", 1.0, 0.9)
	G.haptic(2)
	var top := staff_top(p)
	G.fx.bolt(top + Vector2(-90.0, -SKY), top, Pal.MAGE_BOLT_B, 9.0, 0.22)
	G.fx.bolt(top + Vector2(60.0, -SKY), top, Pal.MAGE_BOLT_B, 4.0, 0.14)
	G.fx.ring(p.position, 10.0, 150.0, 0.25, INK, 5.0)
	_fx_forks(top, 60.0, 5)
	G.fx.shake(0.6)
	G.fx.flash(Pal.LIGHT, 0.3, 0.1)
	G.fx.impact_frame(2)


func _cine_burst(p: Player) -> void:
	Sfx.play(&"thunder", 1.0, 0.7)
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	var fx := G.fx
	fx.burst(p.position, 130.0, INK, Pal.LIGHT, 0.16, 0.7)
	fx.ring(p.position, 0.0, 600.0, 0.35, INK, 8.0, 1.0)
	fx.ring(p.position, 0.0, 420.0, 0.42, INK, 4.0, 1.0)
	for i in 6:
		var a := TAU * (float(i) + 0.3) / 6.0
		var at := p.position + Vector2(cos(a), sin(a) * 0.7) * 230.0
		fx.bolt(at + Vector2(50.0 if i % 2 == 0 else -50.0, -SKY), at, Pal.MAGE_BOLT_B, 4.0, 0.16)
	fx.shake(1.0)
	fx.flash(Pal.LIGHT, 0.4, 0.2)
	fx.dim(0.0)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		for e in list:
			_fx_strike(e, true)
		var h := Hit.make(&"proc", 2.5, &"skill").with_tag(&"mage_awaken").with_knock(120.0).with_stun(0.6)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# The cards named the form when the UI ran the choice; without it (plain bot / headless) it is named here.
	if G.ui == null or not G.ui_rounds:
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성 — 번개의 마법사", Pal.DARK, 40, 0.7)
		G.fx.text(p.chest() + Vector2(0.0, -76.0), "한 번 치면 옆으로 번진다.", Pal.DARK, 20, 0.7)


func _cine_ramp(_p: Player) -> void:
	G.world.add_slowmo(0.3, 0.07)
	G.world.add_slowmo(0.6, 0.14)
	G.world.add_slowmo(0.85, 0.20)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	lit = 1.0
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# ---- costume --------------------------------------------------------------------------------------------------------------

## The staff's head: a bare rod bent into a zigzag (a bolt cut out of iron). While a throw gathers a
## thin arc jumps off its point, drawn anew every few frames.
func draw_staff_head(ci: CanvasItem, at: Vector2, d: Vector2, s: float, charge: float) -> bool:
	var n := Vector2(d.y, -d.x)
	_zz[0] = at - d * (2.0 * s)
	_zz[1] = at + d * (4.6 * s) + n * (4.4 * s)
	_zz[2] = at + d * (6.4 * s) - n * (3.4 * s)
	_zz[3] = at + d * (14.0 * s) + n * (1.4 * s)
	Ink.path(ci, _zz, 3.6 * s, INK, 1.6 * s, 4)
	var k := int(G.t * 14.0)
	if charge > 0.05 or k % 5 == 0:
		var tip := _zz[3]
		var len := (7.0 + 9.0 * charge) * s
		var side := 1.0 if k % 2 == 0 else -1.0
		_zz[0] = tip
		_zz[1] = tip + d * (len * 0.4) + n * (side * len * 0.45)
		_zz[2] = tip + d * (len * 0.6) - n * (side * len * 0.3)
		_zz[3] = tip + d * len + n * (side * len * 0.2)
		Ink.path(ci, _zz, 2.6 * s + 2.0, INK, 1.6, 4)
		Ink.path(ci, _zz, 2.6 * s, Pal.MAGE_BOLT_B, 0.6, 4)
	return true


func draw_palm(ci: CanvasItem, at: Vector2, k: float) -> bool:
	# a small bolt that jumps from side to side
	var side := 1.0 if int(G.t * 12.0) % 2 == 0 else -1.0
	_zz[0] = at + Vector2(2.0 * side, 8.0) * k
	_zz[1] = at + Vector2(-5.0 * side, 1.0) * k
	_zz[2] = at + Vector2(4.5 * side, -2.5) * k
	_zz[3] = at + Vector2(-1.5 * side, -12.0) * k
	Ink.path(ci, _zz, 6.2, INK, 3.4, 4)
	Ink.path(ci, _zz, 3.0, Pal.MAGE_BOLT_B, 1.0, 4)
	return true


## The one extra cue: the hat's tip ends in a short jagged spark (two drawings, changed every few frames).
func draw_hat_cue(ci: CanvasItem, tip: Vector2, back: Vector2, s: float) -> void:
	var n := Vector2(-back.y, back.x)
	var side := 1.0 if int(G.t * 9.0) % 2 == 0 else -1.0
	_zz[0] = tip
	_zz[1] = tip + back * (3.2 * s) + n * (side * 2.6 * s)
	_zz[2] = tip + back * (5.0 * s) - n * (side * 2.2 * s)
	_zz[3] = tip + back * (8.6 * s) + n * (side * 1.0 * s)
	Ink.path(ci, _zz, 2.0 * s + 1.8, INK, 1.4, 4)
	Ink.path(ci, _zz, 2.0 * s, Pal.MAGE_BOLT_B, 0.6, 4)
