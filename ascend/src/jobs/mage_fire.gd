extends "res://src/jobs/mage_form.gd"
## 불의 마법사 — the mage's FIRE form: AREA and AFTERBURN. The worked example of a form (see mage.gd).
##
##   basic   every bolt is a flame that BURSTS where it lands: the body it hit takes the bolt, the
##           bodies around it take half, and all of them catch fire. It no longer goes through.
##   화상    burn: a stack (up to 5) that lasts 4 s from the last flame and ticks twice a second.
##           It lives on the enemy (Enemy.add_stack): nothing here remembers who burns.
##   trait   메아리's extra bolt is a flame too: it bursts and burns.
##   skill   불덩이: a ball of fire falls where enemies are thickest. Wider than 마력 폭발, and it
##           leaves everything it touched burning at three stacks.
##
## Fire is told by its SHAPES, not by red: licking tongues (three drawings of one flame, changed
## every few frames), soot-ink contours, a pale core. The colour is a hot amber (Pal.MAGE_FIRE) that
## sits at GOLD's hue, so it is ONLY EVER A FLAME (a tongue in an ink contour) or an ember line:
## never a number, a text, a pip, a ring, a disc or a star. Blasts, impacts and the thin hoop where
## the skill will land are soot (ink) and paper; the flames stand on them.

const BURN := &"mage_burn"
const BURN_MAX := 5
const BURN_DUR := 4.0
const BURN_TICK := 0.5
const BURN_MULT := 0.055             # × ATK per stack per tick (5 stacks = 55 % ATK a second)
const BURST_R := 46.0                # the burst of a small flame (× area)
const BURST_R_BIG := 66.0
const SPLASH := 0.5                  # the bodies around take this share of the bolt
# ---- skill: 불덩이 ---------------------------------------------------------------------------------------------
const SK_DUR := 0.90                 # 54 frames
const SK_T_LAND := 30.0 / 60.0
const SK_T_FREE := 0.70
const SK_RANGE := 440.0
const SK_CLUSTER := 150.0
const SK_AHEAD := 260.0
const SK_R := 150.0
const SK_MULT := 4.4
const SK_BURN := 3
const SK_KNOCK := 110.0
const SK_LAUNCH := 36.0
# ---- cinematic -------------------------------------------------------------------------------------------------
const CINE_DUR := 1.80
const CINE_T_PLANT := 0.25
const CINE_T_LIGHT := 0.90
const CINE_T_BURST := 1.00
const CINE_T_TITLE := 1.15
const CINE_T_RAMP := 1.60

const SOOT := Pal.DARK

## One flame, three drawings (unit space: x across, y up the flame; the root sits on y = 0, the tip
## near y = 2). All are star-convex around FLAME_C. Built once.
const FLAME_C := Vector2(0.0, 0.5)
static var FLAMES: Array[PackedVector2Array] = [
	Ink.closed_curve(PackedVector2Array([
		Vector2(0.0, -0.06), Vector2(0.56, 0.14), Vector2(0.64, 0.58), Vector2(0.32, 0.98), Vector2(0.20, 1.46),
		Vector2(-0.12, 1.96), Vector2(-0.20, 1.34), Vector2(-0.38, 1.0), Vector2(-0.72, 1.2), Vector2(-0.72, 0.58), Vector2(-0.54, 0.12),
	]), 2),
	Ink.closed_curve(PackedVector2Array([
		Vector2(0.0, -0.06), Vector2(0.54, 0.12), Vector2(0.74, 0.56), Vector2(0.72, 1.06), Vector2(0.40, 0.92),
		Vector2(0.24, 1.3), Vector2(0.14, 1.84), Vector2(-0.16, 1.4), Vector2(-0.34, 0.98), Vector2(-0.64, 0.6), Vector2(-0.56, 0.14),
	]), 2),
	Ink.closed_curve(PackedVector2Array([
		Vector2(0.0, -0.06), Vector2(0.50, 0.12), Vector2(0.62, 0.52), Vector2(0.40, 0.96), Vector2(0.30, 1.5),
		Vector2(0.02, 2.1), Vector2(-0.08, 1.52), Vector2(-0.34, 1.12), Vector2(-0.62, 0.84), Vector2(-0.66, 0.44), Vector2(-0.50, 0.1),
	]), 2),
]

var _burn_t: float = BURN_TICK
var _scratch: Array[Enemy] = []      # reused every burn tick (never held across a step)
var _clip_skill: Array = []
var _clip_cine: Array = []
var _sk_to: Vector2 = Vector2.ZERO
var _sk_r: float = SK_R
var _cine_t: float = 0.0


func _init() -> void:
	accent = Pal.MAGE_FIRE
	accent_b = Pal.MAGE_FIRE_B
	skill_label = "불덩이"
	skill_icon = &"mage_fire"
	skill_cd = 8.0
	heal = 0.30                       # the hardest hitter of the three gives back the least
	bolt_speed = 0.92                 # the slowest hitter of the three: heavy flames, a late blast
	Enemy.STACK_STYLE[BURN] = {"shape": "tick", "col": SOOT}


func setup(base_stance: PackedFloat32Array) -> void:
	stance = base_stance
	# 불덩이 (54 f): the staff is swung up and held over the head while the fire falls, then cut down.
	_clip_skill = Rig.clip(stance, [
		{"t": 0.0, "p": {"armF": 40, "elbowF": 54, "weaponF": 84}},
		{"t": 9.0 / 54.0, "p": {"armF": 168, "elbowF": 18, "weaponF": -24, "armB": 150, "elbowB": 30, "torso": -12, "spine": -14,
			"head": -16, "rootY": -5, "squash": 0.05, "legF": 8, "kneeF": 2, "legB": -8, "kneeB": 2}, "e": "out_back"},
		{"t": 26.0 / 54.0, "hold": true, "p": {"torso": -16, "armF": 174, "weaponF": -30, "rootY": -6, "spine": -17}},
		{"t": 30.0 / 54.0, "p": {"armF": 62, "elbowF": 6, "weaponF": 14, "strAF": 0.28, "armB": 28, "elbowB": 44, "torso": 28, "spine": 14,
			"twist": 8, "head": 10, "rootY": 6, "rootX": 6, "squash": -0.05, "legF": 28, "kneeF": 32, "legB": -22, "kneeB": 16}, "e": "in_quad", "smear": 1},
		{"t": 31.0 / 54.0, "hold": true, "p": {}},
		{"t": 39.0 / 54.0, "prev": true, "p": {"strAF": 0.04, "armF": 58, "elbowF": 12, "torso": 21, "spine": 8, "rootY": 3, "squash": 0.0}, "e": "out_back"},
		{"t": 44.0 / 54.0, "hold": true, "p": {"torso": 19}},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	], {"lag": {"head": 0.045, "elbowB": 0.03}})
	# The awakening (1.8 s): he plants the staff and bows over it; the fire climbs; he throws it at the sky.
	_clip_cine = Rig.clip(stance, [
		{"t": 0.0, "p": {}},
		{"t": (CINE_T_PLANT - 0.07) / CINE_DUR, "p": {"armF": 150, "elbowF": 30, "weaponF": -10, "torso": -10, "head": -8, "rootY": -4}, "e": "out_quad"},
		{"t": CINE_T_PLANT / CINE_DUR, "p": {"armF": 46, "elbowF": 62, "weaponF": 74, "armB": 64, "elbowB": 64, "torso": 16, "spine": 12, "head": 24,
			"rootY": 8, "legF": 26, "kneeF": 34, "legB": -22, "kneeB": 30}, "e": "in_quad"},
		{"t": 0.80 / CINE_DUR, "p": {"armF": 48, "elbowF": 64, "weaponF": 72, "armB": 66, "elbowB": 66, "torso": 20, "spine": 15, "head": 28,
			"rootY": 10, "legF": 28, "kneeF": 38, "legB": -24, "kneeB": 34}},
		{"t": CINE_T_LIGHT / CINE_DUR, "p": {"armF": 60, "elbowF": 50, "weaponF": 64, "armB": 40, "elbowB": 60, "torso": 6, "spine": 2, "head": -22,
			"rootY": 4, "legF": 20, "kneeF": 20, "legB": -18, "kneeB": 18}, "e": "out_expo"},
		{"t": (CINE_T_BURST - 0.03) / CINE_DUR, "p": {"armF": 80, "elbowF": 40, "weaponF": 40, "torso": 2, "head": -24, "rootY": 3}, "e": "in_quad"},
		{"t": CINE_T_BURST / CINE_DUR, "p": {"armF": 176, "elbowF": 4, "weaponF": 2, "strAF": 0.2, "armB": -34, "elbowB": 12, "torso": -10, "spine": -10,
			"head": -30, "rootY": -6, "squash": 0.06, "legF": 14, "kneeF": 4, "legB": -14, "kneeB": 4}, "e": "out_quad", "smear": 1},
		{"t": 1.5 / CINE_DUR, "p": {"armF": 170, "elbowF": 8, "weaponF": 4, "armB": -30, "elbowB": 14, "torso": -8, "head": -24, "rootY": -3,
			"legF": 14, "kneeF": 4, "legB": -14, "kneeB": 4}, "e": "out_back"},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	], {"lag": {"head": 0.03}})


func awaken_stats(p: Player) -> void:
	var s := p.stats
	s.add_base(&"max_hp", 10.0)
	s.add_base(&"atk", float(s.base[&"atk"]) * 0.20)
	s.add_base(&"aspd", 0.05)
	s.add_base(&"area", 0.15)


# ---- 화상 (burn) ---------------------------------------------------------------------------------------------------

static func burn(e: Enemy, n: int) -> void:
	if e != null and not e.dead:
		e.add_stack(BURN, n, BURN_MAX, BURN_DUR)


func tick(_p: Player, dt: float) -> void:
	_burn_t -= dt
	if _burn_t > 0.0:
		return
	_burn_t += BURN_TICK
	# the list is copied first: a tick may kill, and a kill may change the world's own list
	_scratch.clear()
	for e in G.world.enemies:
		if not e.dead and e.targetable and e.stack_n(BURN) > 0:
			_scratch.append(e)
	for e in _scratch:
		if e.dead:
			continue
		var h := Hit.make(&"dot", BURN_MULT * float(e.stack_n(BURN)), &"dot").with_tag(BURN)
		h.can_crit = false
		h.melee = false
		h.origin = e.position
		G.world.hit_one(e, h)
	_scratch.clear()


func has_marks() -> bool:
	for e in G.world.enemies:
		if not e.dead and e.stack_n(BURN) > 0:
			return true
	return false                      # nobody burns: the bolt node keeps its last drawing


## The flames on whoever burns: one tongue, a second from three stacks. They stand on the body, in
## front of it, and change drawing every 5 frames (each body out of step with the next).
func draw_marks(ci: CanvasItem) -> void:
	var beat := int(G.t * 12.0)
	for e in G.world.enemies:
		if e.dead:
			continue
		var n := e.stack_n(BURN)
		if n <= 0:
			continue
		var k := (beat + e.seed_id) % 3
		var sz := clampf(e.radius * 0.5, 8.0, 20.0) + float(n) * 0.9
		var at := e.position + Vector2(0.0, -e.radius * 0.3 - e.z)
		var lean := 0.12 if (k % 2) == 0 else -0.12
		_flame(ci, k, at + Vector2(-e.radius * 0.35, 0.0), Vector2(sz, 0.0), Vector2(sz * lean, -sz), 2.0)
		if n >= 3:
			var s2 := sz * 0.72
			_flame(ci, (k + 1) % 3, at + Vector2(e.radius * 0.5, e.radius * 0.15), Vector2(-s2, 0.0), Vector2(-s2 * lean, -s2), 2.0)


## One flame drawing `k` rooted at `o`: `bx` across it, `by` from root to tip.
static func _flame(ci: CanvasItem, k: int, o: Vector2, bx: Vector2, by: Vector2, lw: float) -> void:
	Ink.form(ci, FLAMES[k], o, bx, by, Pal.MAGE_FIRE, SOOT, lw, FLAME_C, 2)
	Ink.taper(ci, o + by * 0.22, o + by * 0.92 + bx * 0.04, bx.length() * 0.62, 1.0, Pal.MAGE_FIRE_B)


# ---- the bolts ------------------------------------------------------------------------------------------------------

func bolt_hit(p: Player, kind: int, e: Enemy, at: Vector2, dir: Vector2, sid: int, mult: float, src: StringName) -> int:
	var big := kind == K_BIG
	var c := e.position
	var r := (BURST_R_BIG if big else BURST_R) * p.area()
	var h := Hit.make(src, mult, &"medium" if big else &"shot").with_tag(&"mage_fire_bolt")
	h.swing_id = sid
	h.melee = false
	h.dir = dir
	h.origin = at - dir * 30.0
	if big:
		h.knock = 22.0
	else:
		h.knock = 0.0
		h.no_flinch = true
	G.world.hit_one(e, h)
	burn(e, 2 if big else 1)
	# ... and it bursts: the bodies around take a share and catch fire (no flinch, no push)
	var list := G.world.enemies_in_circle(c, r)
	list.erase(e)
	if not list.is_empty():
		var s := Hit.make(&"proc", mult * SPLASH, &"proc").with_tag(&"mage_fire_burst")
		s.melee = false
		s.origin = c
		s.knock = 0.0
		s.no_flinch = true
		G.world.strike_list(list, s)
		for o in list:
			burn(o, 1)
	_fx_burst(c, r, big)
	return 1


func shove(_p: Player, list: Array[Enemy]) -> void:
	for e in list:
		burn(e, 2)


func fx_shove(p: Player, r: float) -> bool:
	G.fx.ring(p.position, r * 0.25, r, 0.2, SOOT, 5.0, 0.62)
	_fx_tongues(p.position, r * 1.3, 8, 0.22)
	return true


func bolt_end(_kind: int, at: Vector2, _dir: Vector2) -> void:
	_fx_puff(at + Vector2(0.0, -30.0))


## A flying flame: the head leads, the tongue trails behind it and flickers.
func draw_bolt(ci: CanvasItem, kind: int, at: Vector2, dir: Vector2, age: float, id: int) -> bool:
	var r := 10.5 if kind == K_BIG else (6.0 if kind == K_ECHO else 7.5)
	var k := (int(age * 20.0) + id) % 3
	var n := Vector2(-dir.y, dir.x)
	var grow := minf(1.0, age * 12.0 + 0.35)
	_flame(ci, k, at + dir * (r * 0.55), n * r, dir * (-r * 1.7 * grow), 2.2)
	return true


func fx_cast(_p: Player, kind: int, at: Vector2, dir: Vector2) -> bool:
	# the flame leaves the fork: a soot puff and embers (the flame itself is the bolt)
	var fx := G.fx
	if kind == K_BIG:
		fx.ring(at, 6.0, 34.0, 0.12, SOOT, 3.5, 1.0)
		fx.sparks(at, Vector2.UP, 3, Pal.MAGE_FIRE, 300.0, 0.7, 0.2, 3.0)
	else:
		fx.ring(at, 3.0, 15.0 if kind == K_ECHO else 19.0, 0.08, SOOT, 2.5, 1.0)
		fx.sparks(at, dir, 1, Pal.MAGE_FIRE, 260.0, 0.9, 0.14, 2.5)
	return true


# ---- skill: 불덩이 ---------------------------------------------------------------------------------------------------

func skill(_p: Player) -> Dictionary:
	return {
		"id": &"mage_fire", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": _clip_skill, "move": walk, "legs": walk > 0.0,
		"aim": "keep", "aim_pose": 0.0, "cancel": SK_T_FREE / SK_DUR,
		"on_start": _sk_start,
		"events": [{"t": SK_T_LAND / SK_DUR, "fn": _sk_land}],
	}


func _sk_start(p: Player) -> void:
	_sk_to = thickest(p, SK_RANGE, SK_CLUSTER, SK_AHEAD)
	_sk_r = SK_R * p.area()
	var v := _sk_to - p.position
	p.aim = v.normalized() if v.length() > 8.0 else Vector2(p.facing, 0.0)
	p.face_dir(p.aim)
	p.aim_target = null
	if walk <= 0.0:
		p.vel = Vector2.ZERO
	Sfx.play(&"fuse", 0.7, 0.8)
	Sfx.play(&"awaken_charge", 0.5, 1.3)
	_fx_sk_begin(p, _sk_to, _sk_r)


func _sk_land(p: Player) -> void:
	var cast := p.cast_id
	_sk_fall(_sk_to, 1.0, cast)
	if again > 0.0:
		G.world.defer(AGAIN_WAIT, func() -> void: _sk_second(p, cast))


## 전용 증강 마법 한 번 더: a second, weaker one where they are thickest once the first has struck.
func _sk_second(p: Player, cast: int) -> void:
	if p.dead:
		return
	var to := thickest(p, SK_RANGE, SK_CLUSTER, SK_AHEAD)
	_fx_sk_begin(p, to, _sk_r)
	G.world.defer(SK_T_LAND, func() -> void:
		if not p.dead:
			_sk_fall(to, again, cast))


## The ball comes down on `c` with the share `k` of its damage and of its fire.
func _sk_fall(c: Vector2, k: float, cast: int) -> void:
	var list := G.world.enemies_in_circle(c, _sk_r)
	var h := Hit.make(&"skill", SK_MULT * k, &"blast").with_tag(&"mage_fire").with_knock(SK_KNOCK, SK_LAUNCH).as_explosion()
	h.cast_id = cast
	h.melee = false
	h.origin = c
	var n := G.world.strike_list(list, h)
	for e in list:
		burn(e, roundi(SK_BURN * k))
	Sfx.play(&"explosion_l", 1.0, 0.9)
	G.haptic(3)
	_fx_sk_land(c, _sk_r, n, k >= 1.0)


# ---- the awakening ---------------------------------------------------------------------------------------------------

func cinematic(p: Player) -> float:
	lit = 0.0
	p.start_action({
		"id": &"mage_fire_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": _clip_cine, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false,
		"on_start": _cine_start, "on_update": _cine_update, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_PLANT / CINE_DUR, "fn": _cine_plant},
			{"t": CINE_T_LIGHT / CINE_DUR, "fn": _cine_light},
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
	Sfx.play(&"awaken_charge", 1.0)
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.ring(p.position, 160.0, 20.0, 0.25, SOOT, 4.0)


func _cine_update(p: Player, f: float, dt: float) -> void:
	var t := f * CINE_DUR
	# camera: in, held, and out with the burst
	var z := 1.0
	if t < CINE_T_BURST:
		z = lerpf(1.0, 1.35, Mx.ease(Mx.E.OUT_CUBIC, minf(t / CINE_T_PLANT, 1.0)))
	elif t < CINE_T_BURST + 0.12:
		z = lerpf(1.35, 0.95, (t - CINE_T_BURST) / 0.12)
	else:
		z = lerpf(0.95, 1.0, Mx.ease(Mx.E.OUT_QUAD, minf((t - CINE_T_BURST - 0.12) / 0.35, 1.0)))
	G.fx.base_zoom = z
	# the fire climbs him: tongues of spark from the ground to the hat
	if t >= CINE_T_PLANT and t < CINE_T_LIGHT:
		_cine_t -= dt
		if _cine_t <= 0.0:
			_cine_t = 0.05
			var u := (t - CINE_T_PLANT) / (CINE_T_LIGHT - CINE_T_PLANT)
			var y := lerpf(0.0, -Rig.BODY_H, u)
			G.fx.sparks(p.position + Vector2(G.rng_fx.randf_range(-22.0, 22.0), y), Vector2.UP, 2, Pal.MAGE_FIRE, 260.0, 0.5, 0.3, 3.0)


func _cine_plant(p: Player) -> void:
	Sfx.play(&"hit_heavy", 0.8)
	Sfx.play(&"fuse", 0.9, 0.7)
	G.haptic(2)
	var at := p.position + Vector2(p.facing * 26.0, 0.0)
	G.fx.ring(at, 10.0, 150.0, 0.3, SOOT, 6.0)
	_fx_tongues(at, 60.0, 5, 0.3)
	G.fx.dust(at, 6, 150.0)
	G.fx.shake(0.45)


func _cine_light(p: Player) -> void:
	lit = 1.0                         # the costume turns: the band, the staff's head, the flame on the hat
	Sfx.play(&"blink", 0.9, 0.8)
	var top := staff_top(p)
	_fx_tongues(top + Vector2(0.0, 14.0), 44.0, 5, 0.22)
	G.fx.sparks(top, Vector2.UP, 8, Pal.MAGE_FIRE, 320.0, 1.6, 0.28, 3.0)
	G.fx.impact_frame(2)


func _cine_burst(p: Player) -> void:
	Sfx.play(&"explosion_l", 1.0, 0.8)
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	var fx := G.fx
	var top := staff_top(p)
	fx.burst(p.position, 150.0, SOOT, Pal.LIGHT, 0.16, 0.7)
	fx.ring(p.position, 0.0, 600.0, 0.35, SOOT, 9.0, 1.0)
	fx.ring(p.position, 0.0, 420.0, 0.42, SOOT, 5.0, 1.0)
	_fx_tongues(top + Vector2(0.0, 14.0), 50.0, 5, 0.2)
	_fx_tongues(p.position, 170.0, 9, 0.3)
	_fx_tongues(p.position, 330.0, 12, 0.36)
	fx.sparks(p.chest(), Vector2.UP, 16, Pal.MAGE_FIRE, 620.0, 3.2, 0.4, 3.5)
	fx.shake(1.0)
	fx.flash(Pal.LIGHT, 0.4, 0.2)
	fx.dim(0.0)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"mage_awaken").with_knock(300.0).with_stun(1.0)
		h.origin = p.position
		G.world.strike_list(list, h)
		for e in list:
			burn(e, SK_BURN)


func _cine_title(p: Player) -> void:
	# The HUD shows the title when the UI ran the round; without it (bot / headless) the beat is drawn here.
	if G.ui == null or not G.ui_rounds:
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성 — 불의 마법사", Pal.DARK, 40, 0.7)
		G.fx.text(p.chest() + Vector2(0.0, -76.0), "닿는 것마다 타오른다.", Pal.DARK, 20, 0.7)


func _cine_ramp(_p: Player) -> void:
	G.world.add_slowmo(0.3, 0.07)
	G.world.add_slowmo(0.6, 0.14)
	G.world.add_slowmo(0.85, 0.20)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	lit = 1.0
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# ---- costume --------------------------------------------------------------------------------------------------------

## The staff's head: an open iron fork with a flame standing in it (it leans with the staff, but a
## flame goes UP), bigger while a throw gathers.
func draw_staff_head(ci: CanvasItem, at: Vector2, d: Vector2, s: float, charge: float) -> bool:
	var n := Vector2(d.y, -d.x)
	var cup := 5.6 * s
	Ink.taper(ci, at - d * (2.0 * s), at + n * cup + d * (4.6 * s), 3.4 * s, 1.8 * s, SOOT)
	Ink.taper(ci, at - d * (2.0 * s), at - n * cup + d * (4.6 * s), 3.4 * s, 1.8 * s, SOOT)
	var up := (d * 0.55 + Vector2(0.0, -0.45)).normalized()
	var across := Vector2(-up.y, up.x)
	var sz := (7.2 + 4.6 * charge) * s
	_flame(ci, int(G.t * 10.0) % 3, at + d * (1.2 * s), across * sz, up * sz, 1.9 * s)
	return true


## The one extra cue: the hat's tip is alight.
func draw_hat_cue(ci: CanvasItem, tip: Vector2, back: Vector2, s: float) -> void:
	var up := (back * 0.35 + Vector2(0.0, -0.65)).normalized()
	var across := Vector2(-up.y, up.x)
	var sz := 4.6 * s
	_flame(ci, (int(G.t * 10.0) + 1) % 3, tip - up * (1.0 * s), across * sz, up * sz, 1.6 * s)


func draw_palm(ci: CanvasItem, at: Vector2, k: float) -> bool:
	_flame(ci, int(G.t * 10.0) % 3, at + Vector2(0.0, 6.0), Vector2(9.0 * k, 0.0), Vector2(0.0, -11.5 * k), 1.9)
	return true


# ---- effects: one function per moment ---------------------------------------------------------------------------------

## A ring of flame tongues that leap up from the ground round `c` and are gone (`n` of them).
func _fx_tongues(c: Vector2, r: float, n: int, life: float) -> void:
	var sd := int(c.x * 7.0 + c.y * 3.0)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var grow := sin(minf(u * 1.25, 1.0) * PI) * 0.6 + 0.4 * (1.0 - u)
		var k0 := int(u * 4.0) + sd
		for i in n:
			var a := TAU * (float(i) + 0.37 * float((sd + i * 5) % 3)) / float(n)
			var o := c + Vector2(cos(a) * r * (0.35 + 0.5 * u), sin(a) * r * 0.5 * (0.35 + 0.5 * u))
			var sz := r * 0.2 * grow * (0.8 + 0.2 * float((i + sd) % 3))
			if sz < 2.0:
				continue
			var flip := -1.0 if cos(a) < 0.0 else 1.0
			_flame(ci, absi(k0 + i) % 3, o, Vector2(sz * flip, 0.0), Vector2(sz * 0.16 * flip, -sz), 2.2), life, false)


## A flame burst at ground point `c` (radius `r`): a paper flash in a soot contour under the feet, a
## soot ring, and the tongues that leap out of it (the only amber in it).
func _fx_burst(c: Vector2, r: float, big: bool) -> void:
	var fx := G.fx
	fx.burst(c, r * 0.9, SOOT, Pal.LIGHT, 0.1, 0.62)
	fx.ring(c, r * 0.45, r * 1.05, 0.16, SOOT, 3.5 if big else 2.5, 0.62)
	_fx_tongues(c, r * (1.25 if big else 1.1), 5 if big else 3, 0.16 if big else 0.13)
	if big:
		fx.sparks(c + Vector2(0.0, -16.0), Vector2.UP, 3, Pal.MAGE_FIRE, 300.0, 1.1, 0.24, 3.0)
		fx.shake(0.14)


## A flame that found nobody goes out at `at`.
func _fx_puff(at: Vector2) -> void:
	G.fx.ring(at, 3.0, 16.0, 0.1, SOOT, 2.5, 1.0)
	G.fx.sparks(at, Vector2.UP, 2, Pal.MAGE_FIRE, 200.0, 0.8, 0.16, 2.5)


## Skill 0.00: the ball of fire is called down on `c` (radius `r`). What waits on the ground is a thin
## soot hoop with a second one closing on it and small flames standing on its edge (an amber ring
## would be gold's mark); the ball itself is in the AIR, falling in from the side.
func _fx_sk_begin(p: Player, c: Vector2, r: float) -> void:
	var fx := G.fx
	var sd := int(c.x * 3.0 + c.y)
	fx.custom(func(ci: CanvasItem, u: float) -> void:
		Fx.hoop(ci, c, r, 2.5, SOOT, sd)
		Fx.hoop(ci, c, maxf(r * (1.0 - u) + 4.0, 4.0), 2.0, SOOT, sd + 7)
		var k0 := int(u * 6.0) + sd
		var sz := 13.0 + 5.0 * u
		for i in 8:
			var a := TAU * (float(i) + 0.5) / 8.0
			var flip := -1.0 if cos(a) < 0.0 else 1.0
			_flame(ci, absi(k0 + i) % 3, c + Vector2(cos(a), sin(a)) * r, Vector2(sz * flip, 0.0), Vector2(sz * 0.14 * flip, -sz), 2.0), SK_T_LAND, true)
	var side := -140.0 * float(p.facing)
	var from := c + Vector2(side, -660.0)
	fx.custom(func(ci: CanvasItem, u: float) -> void:
		var q := u * u
		var at := from.lerp(c + Vector2(0.0, -14.0), q)
		var dir := (c - from).normalized()
		var nn := Vector2(-dir.y, dir.x)
		var sz := lerpf(20.0, 34.0, u)
		_flame(ci, int(u * 9.0) % 3, at + dir * (sz * 0.5), nn * sz, dir * (-sz * 2.1), 2.6), SK_T_LAND, false)
	fx.ring(p.position, 96.0, 16.0, 0.3, SOOT, 3.0, 0.5)
	fx.zoom_punch(0.02)


## Skill 0.50: it lands on `c`, hitting `hits` enemies.
func _fx_sk_land(c: Vector2, r: float, hits: int, full: bool = true) -> void:
	var fx := G.fx
	fx.burst(c, r * 0.96, SOOT, Pal.LIGHT, 0.17, 0.7)
	fx.ring(c, r * 0.4, r * 1.45, 0.3, SOOT, 7.0, 0.7)
	_fx_tongues(c, r * 0.55, 6, 0.3)
	_fx_tongues(c, r * 1.15, 10, 0.34)
	fx.sparks(c + Vector2(0.0, -18.0), Vector2.UP, 10, Pal.MAGE_FIRE, 520.0, 1.8, 0.34, 3.5)
	fx.dust(c, 6, 190.0)
	fx.shake(0.75 if full else 0.4)
	if not full:                       # the second one of 마법 한 번 더: no black frame, no flash
		return
	fx.zoom_punch(0.06)
	fx.impact_frame(2)
	if hits > 0:
		fx.flash(Pal.LIGHT, 0.14, 0.08)
