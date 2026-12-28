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
## Fire is told by its DRAWINGS, not by red (tools/fx/jobs/mage_fire.py): licking tongues that boil (six
## drawings of one flame, twelve a second), torn off at their ends, soot-ink contours, a pale core. The colour is a hot amber (Pal.MAGE_FIRE) that
## sits at GOLD's hue, so it is ONLY EVER A FLAME (a tongue in an ink contour) or an ember line:
## never a number, a text, a pip, a ring, a disc or a star. The circle written where the skill will
## land is soot; the flames stand on it.

const BURN := &"mage_burn"
const BURN_MAX := 5
const BURN_DUR := 4.0
const BURN_TICK := 0.5
const BURN_MULT := 0.045             # × ATK per stack per tick (5 stacks = 45 % ATK a second)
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
const SK_MULT := 4.0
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

const BOIL := 12.0                   # drawings a second of a flame that stays
static var A_FLAME := Brush.art(&"mage_fire", &"flame")
static var A_BALL := Brush.art(&"mage_fire", &"ball")
static var A_CAST := Brush.art(&"mage_fire", &"cast")
static var A_BURST := Brush.art(&"mage_fire", &"burst")
static var A_LICKS := Brush.art(&"mage_fire", &"hit")
static var A_RING := Brush.art(&"mage", &"ring")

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
	gain = {"max_hp": 10.0, "atk": 0.20, "aspd": 0.05, "area": 0.15}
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
		{"t": CINE_T_PLANT / CINE_DUR, "p": {"armF": 46, "elbowF": 62, "weaponF": 74, "armB": 64, "elbowB": 64, "torso": 16, "spine": 12, "head": -4,
			"rootY": 8, "legF": 26, "kneeF": 34, "legB": -22, "kneeB": 30}, "e": "in_quad"},
		{"t": 0.80 / CINE_DUR, "p": {"armF": 48, "elbowF": 64, "weaponF": 72, "armB": 66, "elbowB": 66, "torso": 20, "spine": 15, "head": -10,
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


func facts() -> Array:
	return [["평타가 터지면 둘레에", "그 피해의 " + Job.pct(SPLASH)], ["화상 하나에", "%s마다 %s" % [Job.sec(BURN_TICK), Job.pct(BURN_MULT)]], ["화상", "%d개까지, %s" % [BURN_MAX, Job.sec(BURN_DUR)]],
		["스킬 · " + skill_label, "%s, 화상 %d개" % [Job.pct(SK_MULT), SK_BURN]], ["터지는 넓이", Job.share(SK_R)]]


# ---- 화상 (burn) ---------------------------------------------------------------------------------------------------

static func burn(e: Enemy, n: int) -> void:
	if e != null and not e.dead:
		e.add_stack(BURN, n, BURN_MAX, BURN_DUR)


func keep() -> Dictionary:
	return FightSave.take(self, [&"_burn_t"])


func take_back(d: Variant) -> void:
	FightSave.give(d, self, [&"_burn_t"])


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


## The flames on whoever burns: one that grows with the burn, a second beside it from three stacks. They stand on
## the body, in front of it, and boil (each body out of step with the next).
func draw_marks(ci: CanvasItem) -> void:
	var beat := int(G.t * BOIL)
	for e in G.world.enemies:
		if e.dead:
			continue
		var n := e.stack_n(BURN)
		if n <= 0:
			continue
		var k := beat + e.seed_id
		var sz := clampf(e.radius * 0.5, 8.0, 20.0) + float(n) * 1.1
		var at := e.position + Vector2(-e.radius * 0.35, -e.radius * 0.3 - e.z)
		_flame(ci, k, at, Vector2.UP, sz * 0.72)
		if n >= 3:
			_flame(ci, k + 2, at + Vector2(e.radius * 0.85, e.radius * 0.15), Vector2.UP, -sz * 0.5)


## The flame's drawing `k` standing on `o`, its tip toward `up`; r < 0 = mirrored.
static func _flame(ci: CanvasItem, k: int, o: Vector2, up: Vector2, r: float) -> void:
	Brush.stamp(ci, A_FLAME, k % 6, 0, o, Vector2(-up.y, up.x) * r, up * -absf(r), Pal.MAGE_FIRE)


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
	G.fx.play(A_BURST, p.position + Vector2(0.0, 6.0), _way(p.facing < 0), r * 0.82, 0.3, {"col": Pal.MAGE_FIRE, "under": true, "flip": p.facing < 0})
	_fx_tongues(p.position, r * 1.15, 5, 0.26)
	return true


## The opening: the fire comes up out of the floor round the staff's foot.
func fx_open(p: Player, at: Vector2) -> bool:
	G.fx.play(A_BURST, at + Vector2(0.0, 4.0), _way(p.facing < 0), 46.0, 0.42, {"col": Pal.MAGE_FIRE, "under": true, "flip": p.facing < 0})
	Sfx.play(&"fuse", 0.3, 1.2)
	return true


func bolt_end(_kind: int, at: Vector2, _dir: Vector2) -> void:
	# a flame that found nobody goes out: a rag of it goes up
	G.fx.play(A_LICKS, at + Vector2(0.0, -30.0), Vector2.RIGHT, 24.0, 0.14, {"col": Pal.MAGE_FIRE, "from": 3})


## A flying flame: the head leads, what it is made of is torn off behind it.
func draw_bolt(ci: CanvasItem, kind: int, at: Vector2, dir: Vector2, age: float, id: int) -> bool:
	var r := 18.0 if kind == K_BIG else (10.0 if kind == K_ECHO else 12.5)
	Brush.put(ci, A_BALL, (int(age * 16.0) + id) % 3, 0, at, dir, r * minf(1.0, age * 12.0 + 0.4), Pal.MAGE_FIRE, Brush.PLAIN, 1.0, id % 2 == 0)
	return true


func fx_cast(_p: Player, kind: int, at: Vector2, dir: Vector2) -> bool:
	# it leaves the fork with a spurt; the big one spits embers
	var big := kind == K_BIG
	G.fx.play(A_CAST, at - dir * 4.0, dir, 48.0 if big else (24.0 if kind == K_ECHO else 31.0), 0.15 if big else 0.11, {"col": Pal.MAGE_FIRE})
	if big:
		G.fx.sparks(at, Vector2.UP, 3, Pal.MAGE_FIRE, 300.0, 0.7, 0.2, 3.0)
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
		p.aloft(&"skill", AGAIN_WAIT + SK_T_LAND, again / (1.0 + again))
		G.world.defer(AGAIN_WAIT, func() -> void: _sk_second(p, cast))


## 전용 증강 마법 한 번 더: a second, weaker one where they are thickest once the first has struck.
func _sk_second(p: Player, cast: int) -> void:
	if p.dead:
		return
	var to := thickest(p, SK_RANGE, SK_CLUSTER, SK_AHEAD)
	_fx_sk_begin(p, to, _sk_r)
	G.world.defer(SK_T_LAND, func() -> void:
		if not p.dead:
			_sk_fall(to, again, cast, &"trait:mage:again"))


## The ball comes down on `c` with the share `k` of its damage and of its fire.
func _sk_fall(c: Vector2, k: float, cast: int, who: StringName = &"") -> void:
	var list := G.world.enemies_in_circle(c, _sk_r)
	var h := Hit.make(&"skill", SK_MULT * k, &"blast").with_tag(&"mage_fire").with_knock(SK_KNOCK, SK_LAUNCH).as_explosion().with_by(who)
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
	G.fx.play(A_RING, p.position, Vector2.RIGHT, 74.0, 0.3, {"col": Pal.MAGE_FIRE, "ground": true})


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
	# the fire climbs him, behind him: one flame above the other, left and right of him by turns, each bigger
	if t >= CINE_T_PLANT and t < CINE_T_LIGHT:
		_cine_t -= dt
		if _cine_t <= 0.0:
			_cine_t = 0.075
			var u := (t - CINE_T_PLANT) / (CINE_T_LIGHT - CINE_T_PLANT)
			var k := int(u * 9.0)
			var sd := -1.0 if k % 2 == 0 else 1.0
			var at := p.position + Vector2(sd * (15.0 + G.rng_fx.randf_range(0.0, 9.0)), 4.0 - Rig.BODY_H * 0.92 * u)
			G.fx.play(A_FLAME, at, _way(sd < 0.0), 13.0 + 13.0 * u, 0.26, {"col": Pal.MAGE_FIRE, "under": true, "from": k * 2, "flip": sd < 0.0})


func _cine_plant(p: Player) -> void:
	Sfx.play(&"hit_heavy", 0.8)
	Sfx.play(&"fuse", 0.9, 0.7)
	G.haptic(2)
	var at := p.position + Vector2(p.facing * 26.0, 0.0)
	G.fx.play(A_BURST, at, Vector2.RIGHT, 62.0, 0.34, {"col": Pal.MAGE_FIRE, "under": true})
	_fx_tongues(at, 90.0, 4, 0.34)
	G.fx.dust(at, 6, 150.0)
	G.fx.shake(0.45)


func _cine_light(p: Player) -> void:
	lit = 1.0                         # the costume turns: the band, the staff's head, the flame on the hat
	Sfx.play(&"blink", 0.9, 0.8)
	var top := staff_top(p)
	G.fx.play(A_BURST, top + Vector2(0.0, 10.0), Vector2.RIGHT, 46.0, 0.24, {"col": Pal.MAGE_FIRE, "under": true})
	G.fx.sparks(top, Vector2.UP, 8, Pal.MAGE_FIRE, 320.0, 1.6, 0.28, 3.0)
	G.fx.impact_frame(2)


func _cine_burst(p: Player) -> void:
	Sfx.play(&"explosion_l", 1.0, 0.8)
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	var fx := G.fx
	var top := staff_top(p)
	fx.play(A_BURST, p.position + Vector2(0.0, 10.0), _way(p.facing < 0), 215.0, 0.42, {"col": Pal.MAGE_FIRE, "under": true, "flip": p.facing < 0})
	fx.play(A_CAST, top, Vector2.UP, 60.0, 0.2, {"col": Pal.MAGE_FIRE})
	_fx_tongues(p.position, 190.0, 5, 0.34)
	_fx_tongues(p.position, 380.0, 8, 0.42)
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
	_flame(ci, int(G.t * BOIL), at + d * (1.0 * s), up, (6.6 + 4.2 * charge) * s)
	return true


## The one extra cue: the hat's tip is alight.
func draw_hat_cue(ci: CanvasItem, tip: Vector2, back: Vector2, s: float) -> void:
	var up := (back * 0.35 + Vector2(0.0, -0.65)).normalized()
	_flame(ci, int(G.t * BOIL) + 3, tip - up * (1.0 * s), up, -4.2 * s)


func draw_palm(ci: CanvasItem, at: Vector2, k: float) -> bool:
	_flame(ci, int(G.t * BOIL), at + Vector2(0.0, 6.0), Vector2.UP, 8.6 * k)
	return true


# ---- effects: one function per moment ---------------------------------------------------------------------------------

## Flames that leap up out of the floor round `c` and are gone (`n` of them): never evenly, never one size.
func _fx_tongues(c: Vector2, r: float, n: int, life: float) -> void:
	var sd := absi(int(c.x * 7.0 + c.y * 3.0))
	for i in n:
		var k := (sd + i * 5) % 7
		var a := TAU * (float(i) + 0.09 * float(k)) / float(n) + 0.4
		var far := r * (0.62 + 0.06 * float((k * 3) % 7))
		var o := c + Vector2(cos(a) * far, sin(a) * far * 0.55)
		G.fx.play(A_FLAME, o, _way(cos(a) < 0.0), clampf(r * 0.11, 9.0, 26.0) * (0.7 + 0.11 * float(k)), life * (0.75 + 0.05 * float(k)),
			{"col": Pal.MAGE_FIRE, "under": true, "from": k % 3, "flip": cos(a) < 0.0})


## A bolt has burst at ground point `c` (radius `r`): it opens low along the floor, stands up and is torn to rags.
func _fx_burst(c: Vector2, r: float, big: bool) -> void:
	var fx := G.fx
	fx.play(A_BURST, c + Vector2(0.0, 6.0), _way(_pl_left(c)), r * (0.98 if big else 0.8), 0.3 if big else 0.22,
		{"col": Pal.MAGE_FIRE, "under": true, "flip": _pl_left(c)})
	if big:
		fx.sparks(c + Vector2(0.0, -16.0), Vector2.UP, 3, Pal.MAGE_FIRE, 300.0, 1.1, 0.24, 3.0)
		fx.shake(0.14)


## `c` is on the hero's left: his fire leans away from him.
static func _pl_left(c: Vector2) -> bool:
	return c.x < G.world.player.position.x


## Skill 0.00: the ball of fire is called down on `c` (radius `r`). On the ground its reach is written with a burning
## stick: soot with embers in it, one thin line that winds inwards and never closes, and small flames come up along it;
## the ball itself is in the AIR, falling in from the side.
func _fx_sk_begin(p: Player, c: Vector2, r: float) -> void:
	var fx := G.fx
	fx.play(A_RING, c, Vector2.RIGHT, r, SK_T_LAND, {"col": Pal.MAGE_FIRE, "ground": true})
	var sd := absi(int(c.x * 3.0 + c.y))
	for i in 6:
		var k := (sd + i * 5) % 7
		var a := TAU * (float(i) + 0.13 * float(k)) / 6.0
		fx.play(A_FLAME, c + Vector2(cos(a), sin(a)) * r, _way(k % 2 == 0), 7.5 + 1.3 * float(k), SK_T_LAND - 0.02 * float(k),
			{"col": Pal.MAGE_FIRE, "under": true, "from": k % 3, "flip": k % 2 == 0})
	var from := c + Vector2(-140.0 * float(p.facing), -660.0)
	var dir := (c - from).normalized()
	fx.custom(func(ci: CanvasItem, u: float) -> void:
		Brush.put(ci, A_BALL, int(u * SK_T_LAND * 16.0) % 3, 0, from.lerp(c + Vector2(0.0, -14.0), u * u), dir, lerpf(26.0, 44.0, u), Pal.MAGE_FIRE), SK_T_LAND, false)
	fx.play(A_CAST, p.position + Vector2(0.0, 2.0), Vector2.UP, 40.0, 0.24, {"col": Pal.MAGE_FIRE, "under": true})
	fx.zoom_punch(0.02)


## Skill 0.50: it lands on `c`, hitting `hits` enemies.
func _fx_sk_land(c: Vector2, r: float, hits: int, full: bool = true) -> void:
	var fx := G.fx
	var left := _pl_left(c)
	fx.play(A_BURST, c + Vector2(0.0, 12.0), _way(left), r * (1.0 if full else 0.78), 0.4, {"col": Pal.MAGE_FIRE, "under": true, "flip": left})
	fx.play(A_BURST, c + Vector2(-r * 0.74 if left else r * 0.74, r * 0.2), _way(not left), r * 0.42, 0.46, {"col": Pal.MAGE_FIRE, "under": true, "flip": not left})
	fx.play(A_BURST, c + Vector2(r * 0.7 if left else -r * 0.7, -r * 0.16), _way(left), r * 0.33, 0.36, {"col": Pal.MAGE_FIRE, "under": true, "flip": left})
	_fx_tongues(c, r * 1.1, 5, 0.42)
	fx.sparks(c + Vector2(0.0, -18.0), Vector2.UP, 8, Pal.MAGE_FIRE, 520.0, 1.8, 0.34, 3.5)
	fx.dust(c, 6, 190.0)
	fx.shake(0.75 if full else 0.4)
	if not full:                       # the second one of 마법 한 번 더: no black frame, no flash
		return
	fx.zoom_punch(0.06)
	Feel.auto_frame(2, c)
	if hits > 0:
		fx.flash(Pal.LIGHT, 0.14, 0.08)
