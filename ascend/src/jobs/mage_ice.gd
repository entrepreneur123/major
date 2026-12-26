extends "res://src/jobs/mage_form.gd"
## 얼음의 마법사 — the mage's ICE form: CONTROL. The safest of the three and the one that hits least.
##
##   basic   every bolt is a shard of ice that leaves 서리 (frost) on the body it hits: one for a small
##           shard, two for the lance (the third throw, which still goes through every body on its way).
##   서리    frost: a stack (up to 4) that lasts 4 s from the last shard. Each one slows the body. The
##           fourth FREEZES it: it stands still for a moment, takes more damage while it does, and no
##           new frost takes on it until a moment after it thaws.
##   깨짐    a body that dies frozen SHATTERS: the bodies round it take a blow and one 서리.
##   trait   메아리's extra bolt is a shard that leaves two 서리: every fourth throw brings the freeze on.
##   skill   얼음 기둥: pillars of ice come up where enemies are thickest; everything among them freezes.
##
## Ice is told by its SHAPES: hard, straight-edged, faceted — the one place a ruler is right. A pale
## cold blue face (Pal.MAGE_ICE_B) inside an ink contour, one white glint; thin lines in Pal.MAGE_ICE.
## Everything lives on the enemy (Enemy.add_stack / add_slow / stun / add_vuln): nothing here keeps a list.

const CHILL := &"mage_chill"
const M_FROZEN := &"mage_frozen"     # meta on the enemy: the game time its freeze ends
const M_THAW := &"mage_thaw"         # ... and the time frost takes on it again (a moment after the thaw)
const CHILL_MAX := 4
const CHILL_DUR := 4.0
const CHILL_SLOW := 0.12             # each 서리 takes this much of the body's speed (3 = -36 %)
const FREEZE_T := 1.2                # seconds a full stack freezes (a boss: 0.3 of it, Enemy.stun)
const FREEZE_VULN := 0.25            # a frozen body takes this much more
const THAW_GRACE := 1.2              # seconds after the thaw before frost takes again
const BOLT_MULT := 0.8               # × the throw: the lowest damage of the three
const SHATTER_R := 80.0              # (× area)
const SHATTER_MULT := 0.8
const SHATTER_DELAY := 0.07          # one shatter sets off the next a beat later: a chain you can see
# ---- skill: 얼음 기둥 -------------------------------------------------------------------------------------------
const SK_DUR := 0.85                 # 51 frames
const SK_T_LAND := 27.0 / 60.0
const SK_T_FREE := 0.66
const SK_RANGE := 440.0
const SK_CLUSTER := 160.0
const SK_AHEAD := 240.0
const SK_R := 160.0
const SK_MULT := 2.2
const SK_FREEZE := 2.2
# ---- cinematic -------------------------------------------------------------------------------------------------
const CINE_DUR := 1.80
const CINE_T_RAISE := 0.30
const CINE_T_TURN := 0.85
const CINE_T_SLAM := 1.00
const CINE_T_TITLE := 1.15
const CINE_T_RAMP := 1.60
const CINE_FREEZE := 2.5

const INK := Pal.DARK

# One-colour straight-edged outlines (unit space: x across, y from the root to the tip). Built once.
const SHARD_C := Vector2(0.0, 0.45)
static var SHARD := PackedVector2Array([
	Vector2(0.04, 1.62), Vector2(0.5, 0.46), Vector2(0.24, -0.3), Vector2(-0.3, -0.22), Vector2(-0.48, 0.52),
])
const LANCE_C := Vector2(0.0, 0.6)
static var LANCE := PackedVector2Array([
	Vector2(0.0, 2.7), Vector2(0.4, 1.25), Vector2(0.66, 0.34), Vector2(0.2, 0.22), Vector2(0.15, -0.5),
	Vector2(-0.15, -0.5), Vector2(-0.2, 0.22), Vector2(-0.6, 0.4), Vector2(-0.42, 1.2),
])
## The block a frozen body stands in (x: half-width units, y: 0 = the floor, 1 = the top of the head).
const BLOCK_C := Vector2(0.0, 0.55)
static var BLOCK := PackedVector2Array([
	Vector2(-0.62, 0.0), Vector2(-1.0, 0.36), Vector2(-0.7, 0.9), Vector2(-0.16, 1.16), Vector2(0.52, 0.96),
	Vector2(1.0, 0.44), Vector2(0.66, 0.0),
])
## A pillar of ice (y: 0 = the floor, 1 = its shoulder; the point stands above that).
const PILLAR_C := Vector2(0.0, 0.5)
static var PILLAR := PackedVector2Array([
	Vector2(-0.4, 0.0), Vector2(0.42, 0.0), Vector2(0.56, 0.7), Vector2(0.08, 1.38), Vector2(-0.52, 0.8),
])
static var _hex := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

var _pl: Player = null
var _clip_skill: Array = []
var _clip_cine: Array = []
var _sk_to: Vector2 = Vector2.ZERO
var _sk_r: float = SK_R
var _cine_t: float = 0.0
var _sh_t: float = -1.0              # a chain of shatters: when its current beat began, and how many
var _sh_n: int = 0                   # pieces of it were already drawn in full


func _init() -> void:
	accent = Pal.MAGE_ICE
	accent_b = Pal.MAGE_ICE_B
	skill_label = "얼음 기둥"
	skill_icon = &"mage_ice"
	skill_cd = 9.0
	heal = 0.40                       # the safest form: it gives back the most
	bolt_speed = 1.0
	Enemy.STACK_STYLE[CHILL] = {"shape": "tick", "col": Pal.MAGE_ICE}


func setup(base_stance: PackedFloat32Array) -> void:
	stance = base_stance
	# 얼음 기둥 (51 f): the staff goes up in both hands, UPRIGHT and high above the hat, hangs there, and
	# its butt is driven into the floor (weaponF keeps it upright: armF + elbowF + weaponF stays near 180).
	_clip_skill = Rig.clip(stance, [
		{"t": 0.0, "p": {"armF": 40, "elbowF": 54, "weaponF": 84}},
		{"t": 10.0 / 51.0, "p": {"armF": 164, "elbowF": 14, "weaponF": 4, "armB": 150, "elbowB": 30, "torso": -10, "spine": -10, "head": -10,
			"rootY": -6, "squash": 0.05, "legF": 8, "kneeF": 2, "legB": -8, "kneeB": 2}, "e": "out_back"},
		{"t": 23.0 / 51.0, "hold": true, "p": {"rootY": -7, "torso": -12, "armF": 170, "weaponF": -2}},
		{"t": 27.0 / 51.0, "p": {"armF": 44, "elbowF": 60, "weaponF": 86, "strAF": 0.16, "armB": 62, "elbowB": 62, "torso": 18, "spine": 13, "head": 16,
			"rootY": 9, "squash": -0.06, "legF": 26, "kneeF": 36, "legB": -22, "kneeB": 30}, "e": "in_quad", "smear": 1},
		{"t": 28.0 / 51.0, "hold": true, "p": {}},
		{"t": 36.0 / 51.0, "prev": true, "p": {"strAF": 0.0, "torso": 13, "spine": 8, "rootY": 6, "squash": 0.0, "head": 8}, "e": "out_back"},
		{"t": 42.0 / 51.0, "hold": true, "p": {"torso": 12}},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	], {"lag": {"head": 0.045, "elbowB": 0.03}})
	# The awakening (1.8 s): the staff rises slowly at arm's length; he stands tall and still while the
	# cold gathers; then both hands bring it down and the floor freezes.
	_clip_cine = Rig.clip(stance, [
		{"t": 0.0, "p": {}},
		{"t": CINE_T_RAISE / CINE_DUR, "p": {"armF": 96, "elbowF": 10, "weaponF": 84, "armB": -22, "elbowB": 26, "torso": -4, "head": -6, "rootY": -2}, "e": "out_cubic"},
		{"t": 0.75 / CINE_DUR, "p": {"armF": 128, "elbowF": 14, "weaponF": 40, "armB": -30, "elbowB": 20, "torso": -8, "spine": -6, "head": -16, "rootY": -5,
			"legF": 6, "kneeF": 2, "legB": -6, "kneeB": 2}},
		{"t": CINE_T_TURN / CINE_DUR, "p": {"armF": 166, "elbowF": 14, "weaponF": 2, "armB": 150, "elbowB": 30, "torso": -12, "spine": -11, "head": -20,
			"rootY": -7, "squash": 0.05}, "e": "out_expo"},
		{"t": (CINE_T_SLAM - 0.03) / CINE_DUR, "p": {"armF": 160, "elbowF": 18, "weaponF": 2, "armB": 144, "elbowB": 34, "torso": -10, "rootY": -6}, "e": "in_quad"},
		{"t": CINE_T_SLAM / CINE_DUR, "p": {"armF": 42, "elbowF": 62, "weaponF": 86, "strAF": 0.18, "armB": 60, "elbowB": 64, "torso": 20, "spine": 14, "head": 18,
			"rootY": 10, "squash": -0.07, "legF": 28, "kneeF": 38, "legB": -24, "kneeB": 32}, "e": "out_quad", "smear": 1},
		{"t": 1.5 / CINE_DUR, "p": {"armF": 46, "elbowF": 58, "weaponF": 84, "armB": 58, "elbowB": 60, "torso": 13, "spine": 8, "head": 6, "rootY": 6,
			"legF": 22, "kneeF": 26, "legB": -20, "kneeB": 22}, "e": "out_back"},
		{"t": 1.0, "p": {}, "e": "in_out_quad"},
	], {"lag": {"head": 0.03}})


func awaken_stats(p: Player) -> void:
	_pl = p
	var s := p.stats
	s.add_base(&"max_hp", 20.0)
	s.add_base(&"atk", float(s.base[&"atk"]) * 0.15)
	s.add_base(&"aspd", 0.05)
	s.add_base(&"area", 0.10)
	p.on(&"kill", _on_kill, &"job")


# ---- 서리, 얼어붙음, 깨짐 ---------------------------------------------------------------------------------------------

## True while `e` stands frozen.
static func frozen(e: Enemy) -> bool:
	return e.stun_t > 0.0 and G.t < float(e.get_meta(M_FROZEN, 0.0))


## `n` more 서리 on `e`. The fourth freezes it.
func chill(e: Enemy, n: int) -> void:
	if e == null or e.dead or G.t < float(e.get_meta(M_THAW, 0.0)):
		return
	var have := e.add_stack(CHILL, n, CHILL_MAX, CHILL_DUR)
	if have >= CHILL_MAX:
		freeze(e, FREEZE_T)
	else:
		e.add_slow(1.0 - CHILL_SLOW * float(have), CHILL_DUR)


## Freeze `e` for `sec` seconds (a boss for 0.3 of that: Enemy.stun's own rule).
func freeze(e: Enemy, sec: float) -> void:
	if e == null or e.dead:
		return
	var t := sec * (0.3 if e.is_boss else 1.0)
	e.take_stack(CHILL)
	e.stun(sec)
	e.set_meta(M_FROZEN, G.t + t)
	e.set_meta(M_THAW, G.t + t + THAW_GRACE)
	e.add_vuln(&"mage_ice", FREEZE_VULN, t)
	_fx_freeze(e)


## A body died: if it was frozen it shatters, a beat later, on the bodies round where it stood (never
## inside the strike that killed it: one shatter sets off the next, and each is its own blow).
func _on_kill(_h: Hit, e: Enemy) -> void:
	if e == null or not frozen(e):
		return
	var at := e.position
	var big := e.radius >= 28.0
	G.world.defer(SHATTER_DELAY, func() -> void: _shatter(at, big))


func _shatter(at: Vector2, big: bool) -> void:
	var p := _pl
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var r := SHATTER_R * p.area() * (1.25 if big else 1.0)
	var list := G.world.enemies_in_circle(at, r)
	if not list.is_empty():
		var h := Hit.make(&"proc", SHATTER_MULT, &"proc").with_tag(&"mage_shatter")
		h.melee = false
		h.origin = at
		h.knock = 26.0
		G.world.strike_list(list, h)
		for o in list:
			chill(o, 1)
	_fx_shatter(at, r)


func has_marks() -> bool:
	for e in G.world.enemies:
		if not e.dead and (e.stack_n(CHILL) > 0 or frozen(e)):
			return true
	return false                      # nobody is cold: the bolt node keeps its last drawing


## What the cold leaves on a body: small shards of frost at its feet (one for each 서리), or — frozen —
## the block it stands in: a straight-edged outline round it and two glints across.
func draw_marks(ci: CanvasItem) -> void:
	for e in G.world.enemies:
		if e.dead:
			continue
		var at := e.position + Vector2(0.0, -e.z)
		if frozen(e):
			var hw := maxf(e.radius * 1.55, 30.0)
			var hh := e.body_h * e.draw_scale + 12.0
			Ink.form(ci, BLOCK, at + Vector2(0.0, 6.0), Vector2(hw, 0.0), Vector2(0.0, -hh), Color(0, 0, 0, 0), Pal.MAGE_ICE, 4.0, BLOCK_C, 1)
			# three short parallel glints across its upper face (the mark of glass and ice)
			var g0 := at + Vector2(-hw * 0.52, -hh * 0.66)
			var gd := Vector2(hw * 0.3, -hh * 0.2)
			Ink.stroke(ci, g0, g0 + gd, 3.0, Pal.MAGE_ICE)
			Ink.stroke(ci, g0 + Vector2(hw * 0.2, hh * 0.03), g0 + Vector2(hw * 0.2, hh * 0.03) + gd * 0.7, 2.6, Pal.MAGE_ICE)
			Ink.stroke(ci, at + Vector2(hw * 0.34, -hh * 0.2), at + Vector2(hw * 0.56, -hh * 0.34), 2.6, Pal.MAGE_ICE)
			_facet(ci, SHARD, SHARD_C, at + Vector2(-hw * 0.84, 6.0), Vector2(8.0, 0.0), Vector2(-4.0, -13.0), 2.0)
			_facet(ci, SHARD, SHARD_C, at + Vector2(hw * 0.8, 7.0), Vector2(-9.0, 0.0), Vector2(5.0, -16.0), 2.0)
			continue
		var n := e.stack_n(CHILL)
		if n <= 0:
			continue
		var w := e.radius * 0.9
		for i in n:
			var k := float(i) - float(n - 1) * 0.5
			var up := 10.0 + 3.0 * float((i + e.seed_id) % 3)
			_facet(ci, SHARD, SHARD_C, at + Vector2(k * w * 0.7, 5.0), Vector2(6.4, 0.0), Vector2(k * 3.0, -up), 1.8)


## One faceted piece: the pale face in an ink contour and a white glint down it.
static func _facet(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, o: Vector2, bx: Vector2, by: Vector2, lw: float) -> void:
	Ink.form(ci, pts, o, bx, by, Pal.MAGE_ICE_B, INK, lw, c, 1)
	Ink.stroke(ci, o + by * 0.3 - bx * 0.08, o + by * 1.05 - bx * 0.02, maxf(lw * 0.8, 1.4), Pal.LIGHT)


# ---- the bolts ------------------------------------------------------------------------------------------------------

func bolt_hit(p: Player, kind: int, e: Enemy, at: Vector2, dir: Vector2, sid: int, mult: float, src: StringName) -> int:
	var big := kind == K_BIG
	var h := Hit.make(src, mult * BOLT_MULT, &"medium" if big else &"shot").with_tag(&"mage_ice_bolt")
	h.swing_id = sid
	h.melee = false
	h.dir = dir
	h.origin = at - dir * 30.0
	if big:
		h.knock = 16.0
	else:
		h.knock = 0.0
		h.no_flinch = true
	G.world.hit_one(e, h)
	if not e.dead:
		chill(e, 1 if kind == K_SMALL else 2)
	_fx_chip(e.chest(), dir, big)
	_pl = p
	return 0 if big else 1            # the lance goes on through, like the plain big bolt


func shove(p: Player, list: Array[Enemy]) -> void:
	_pl = p
	for e in list:
		chill(e, 2)


func fx_shove(p: Player, r: float) -> bool:
	_fx_hex(p.position, r * 0.25, r, 0.2, 5.0)
	_fx_pieces(p.position + Vector2(0.0, -20.0), r * 1.1, 8, 0.22, 8.0)
	return true


func bolt_end(_kind: int, at: Vector2, _dir: Vector2) -> void:
	_fx_pieces(at + Vector2(0.0, -30.0), 22.0, 3, 0.12, 5.0)


## A flying shard: a straight-edged splinter, point first; the lance is long and barbed. It does not
## flicker — ice is still — but two short cold lines trail it.
func draw_bolt(ci: CanvasItem, kind: int, at: Vector2, dir: Vector2, age: float, _id: int) -> bool:
	var n := Vector2(-dir.y, dir.x)
	var grow := minf(1.0, age * 14.0 + 0.4)
	if kind == K_BIG:
		var r := 11.0
		_facet(ci, LANCE, LANCE_C, at - dir * (r * 2.3 * grow), n * r, dir * (r * 1.3 * grow), 2.4)
		Ink.stroke(ci, at - dir * 42.0 + n * 9.0, at - dir * 68.0 + n * 9.0, 2.6, Pal.MAGE_ICE)
		Ink.stroke(ci, at - dir * 36.0 - n * 10.0, at - dir * 54.0 - n * 10.0, 2.6, Pal.MAGE_ICE)
	else:
		var r := 7.0 if kind == K_ECHO else 8.6
		_facet(ci, SHARD, SHARD_C, at - dir * (r * 1.5 * grow), n * r, dir * (r * 1.5 * grow), 2.2)
		Ink.stroke(ci, at - dir * 24.0 + n * 6.0, at - dir * 40.0 + n * 6.0, 2.2, Pal.MAGE_ICE)
		Ink.stroke(ci, at - dir * 20.0 - n * 6.0, at - dir * 30.0 - n * 6.0, 2.2, Pal.MAGE_ICE)
	return true


func fx_cast(_p: Player, kind: int, at: Vector2, dir: Vector2) -> bool:
	# the shard breaks off the crystal: a few chips, and for the lance a crack of ink
	_fx_pieces(at, 30.0 if kind == K_BIG else 20.0, 4 if kind == K_BIG else 3, 0.12, 6.0 if kind == K_BIG else 4.6)
	if kind == K_BIG:
		G.fx.ring(at, 6.0, 30.0, 0.1, INK, 3.0, 1.0)
		G.fx.sparks(at, dir, 3, INK, 380.0, 0.4, 0.14, 2.6)
	return true


# ---- skill: 얼음 기둥 -------------------------------------------------------------------------------------------------

func skill(_p: Player) -> Dictionary:
	return {
		"id": &"mage_ice", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": _clip_skill, "move": walk, "legs": walk > 0.0,
		"aim": "keep", "aim_pose": 0.0, "cancel": SK_T_FREE / SK_DUR,
		"on_start": _sk_start,
		"events": [{"t": SK_T_LAND / SK_DUR, "fn": _sk_land}],
	}


func _sk_start(p: Player) -> void:
	_pl = p
	_sk_to = thickest(p, SK_RANGE, SK_CLUSTER, SK_AHEAD)
	_sk_r = SK_R * p.area()
	var v := _sk_to - p.position
	p.aim = v.normalized() if v.length() > 8.0 else Vector2(p.facing, 0.0)
	p.face_dir(p.aim)
	p.aim_target = null
	if walk <= 0.0:
		p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 0.5, 1.7)
	_fx_sk_begin(p, _sk_to, _sk_r)


func _sk_land(p: Player) -> void:
	var cast := p.cast_id
	_sk_rise(_sk_to, 1.0, cast)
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
			_sk_rise(to, again, cast))


## The pillars come up at `c` with the share `k` of their damage and of their freeze.
func _sk_rise(c: Vector2, k: float, cast: int) -> void:
	var list := G.world.enemies_in_circle(c, _sk_r)
	# frozen first: what the pillars strike is already ice (it takes the frozen body's extra, and what
	# dies of it shatters). A weaker freeze never cuts a longer one short.
	for e in list:
		if k >= 1.0 or not frozen(e) or float(e.get_meta(M_FROZEN, 0.0)) - G.t < SK_FREEZE * k * (0.3 if e.is_boss else 1.0):
			freeze(e, SK_FREEZE * k)
	var h := Hit.make(&"skill", SK_MULT * k, &"blast").with_tag(&"mage_ice").with_knock(0.0, 0.0)
	h.cast_id = cast
	h.melee = false
	h.origin = c
	var n := G.world.strike_list(list, h)
	Sfx.play(&"shield_break", 0.9, 0.8)
	Sfx.play(&"hit_heavy", 0.7, 1.2)
	G.haptic(3)
	_fx_sk_land(c, _sk_r, n, k >= 1.0)


# ---- the awakening -----------------------------------------------------------------------------------------------------

func cinematic(p: Player) -> float:
	lit = 0.0
	_pl = p
	p.start_action({
		"id": &"mage_ice_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": _clip_cine, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false,
		"on_start": _cine_start, "on_update": _cine_update, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_TURN / CINE_DUR, "fn": _cine_turn},
			{"t": CINE_T_SLAM / CINE_DUR, "fn": _cine_slam},
			{"t": CINE_T_TITLE / CINE_DUR, "fn": _cine_title},
			{"t": CINE_T_RAMP / CINE_DUR, "fn": _cine_ramp},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	_cine_t = 0.0
	Sfx.play(&"awaken_charge", 1.0, 1.3)
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	_fx_hex(p.position, 170.0, 24.0, 0.3, 3.0)


func _cine_update(p: Player, f: float, dt: float) -> void:
	var t := f * CINE_DUR
	var z := 1.0
	if t < CINE_T_SLAM:
		z = lerpf(1.0, 1.32, Mx.ease(Mx.E.OUT_CUBIC, minf(t / 0.45, 1.0)))
	elif t < CINE_T_SLAM + 0.12:
		z = lerpf(1.32, 0.95, (t - CINE_T_SLAM) / 0.12)
	else:
		z = lerpf(0.95, 1.0, Mx.ease(Mx.E.OUT_QUAD, minf((t - CINE_T_SLAM - 0.12) / 0.35, 1.0)))
	G.fx.base_zoom = z
	# the cold gathers on the staff: splinters drawn in toward its head
	if t >= CINE_T_RAISE and t < CINE_T_TURN:
		_cine_t -= dt
		if _cine_t <= 0.0:
			_cine_t = 0.07
			var top := staff_top(p)
			var a := G.rng_fx.randf() * TAU
			_fx_pieces(top + Vector2(cos(a), sin(a)) * 12.0, 30.0, 3, 0.16, 5.0)


func _cine_turn(p: Player) -> void:
	lit = 1.0                         # the costume turns: the band, the crystal on the staff, the icicle
	Sfx.play(&"blink", 0.9, 1.3)
	var top := staff_top(p)
	_fx_pieces(top, 54.0, 7, 0.2, 8.0)
	G.fx.ring(top, 4.0, 40.0, 0.12, INK, 3.0, 1.0)
	G.fx.impact_frame(2)


func _cine_slam(p: Player) -> void:
	Sfx.play(&"shield_break", 1.0, 0.7)
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	var fx := G.fx
	fx.burst(p.position, 130.0, INK, Pal.LIGHT, 0.16, 0.7)
	_fx_hex(p.position, 20.0, 600.0, 0.36, 6.0)
	_fx_hex(p.position, 10.0, 400.0, 0.42, 3.5)
	_fx_pillars(p.position, 150.0, 7, 0.5, 0.55)
	_fx_pieces(p.chest(), 190.0, 12, 0.3, 13.0)
	fx.shake(1.0)
	fx.flash(Pal.LIGHT, 0.4, 0.2)
	fx.dim(0.0)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		for e in list:
			freeze(e, CINE_FREEZE)
		var h := Hit.make(&"proc", 2.0, &"skill").with_tag(&"mage_awaken").with_knock(0.0)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# The cards named the form when the UI ran the choice; without it (plain bot / headless) it is named here.
	if G.ui == null or not G.ui_rounds:
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성 — 얼음의 마법사", Pal.DARK, 40, 0.7)
		G.fx.text(p.chest() + Vector2(0.0, -76.0), "닿는 것마다 얼어붙는다.", Pal.DARK, 20, 0.7)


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

## The staff's head: a long crystal held in two short claws; it stands a little taller while a throw gathers.
func draw_staff_head(ci: CanvasItem, at: Vector2, d: Vector2, s: float, charge: float) -> bool:
	var n := Vector2(d.y, -d.x)
	var r := (6.4 + 2.0 * charge) * s
	# two small crystals grow from the same root, one each side of the long one
	_facet(ci, SHARD, SHARD_C, at + d * (1.0 * s), n * (r * 0.6) + d * (r * 0.1), (d * 0.8 + n * 0.62) * (r * 0.74), 1.6 * s)
	_facet(ci, SHARD, SHARD_C, at + d * (1.0 * s), n * (r * 0.6) - d * (r * 0.1), (d * 0.8 - n * 0.62) * (r * 0.66), 1.6 * s)
	_facet(ci, SHARD, SHARD_C, at + d * (1.6 * s), n * r, d * (r * 1.5), 2.0 * s)
	return true


## The one extra cue: an icicle hangs from the hat's tip (it hangs straight DOWN, whatever the tip does).
func draw_hat_cue(ci: CanvasItem, tip: Vector2, _back: Vector2, s: float) -> void:
	_facet(ci, SHARD, SHARD_C, tip + Vector2(0.0, -1.6 * s), Vector2(4.0 * s, 0.0), Vector2(0.0, 7.6 * s), 1.7 * s)


func draw_palm(ci: CanvasItem, at: Vector2, k: float) -> bool:
	# a flake: three straight strokes through one point
	for i in 3:
		var a := deg_to_rad(90.0 + 60.0 * float(i))
		var v := Vector2(cos(a), sin(a)) * (9.5 * k)
		Ink.stroke(ci, at - v, at + v, 4.6, INK)
	for i in 3:
		var a := deg_to_rad(90.0 + 60.0 * float(i))
		var v := Vector2(cos(a), sin(a)) * (9.0 * k)
		Ink.stroke(ci, at - v, at + v, 1.8, Pal.MAGE_ICE_B)
	return true


# ---- effects: one function per moment ---------------------------------------------------------------------------------------

## A six-sided outline on the ground (ice never draws a round ring).
static func _hexagon(ci: CanvasItem, c: Vector2, r: float, w: float, col: Color, turn: float) -> void:
	if r < 3.0:
		return
	for i in 6:
		var a := turn + TAU * float(i) / 6.0
		_hex[i] = c + Vector2(cos(a), sin(a)) * r
	Ink.loop(ci, _hex, w, col, 6)


## A six-sided outline that runs from `r0` to `r1` and is gone.
func _fx_hex(c: Vector2, r0: float, r1: float, life: float, w: float) -> void:
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		_hexagon(ci, c, lerpf(r0, r1, Mx.ease(Mx.E.OUT_CUBIC, u)), w * (1.0 - 0.5 * u), INK, 0.52), life, true)


## Pillars of ice come up out of the floor inside `r` of `c` (`n` of them, the tallest `tall` × r)
## and break off again. They shoot up in three frames, stand, and drop as they crack.
func _fx_pillars(c: Vector2, r: float, n: int, life: float, tall: float) -> void:
	var sd := int(c.x * 5.0 + c.y * 3.0)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var up := Mx.ease(Mx.E.OUT_BACK, minf(u / 0.12, 1.0))
		var down := 1.0 - Mx.ease(Mx.E.IN_QUAD, clampf((u - 0.7) / 0.3, 0.0, 1.0))
		# back row first: the ones nearest the camera are drawn last
		for pass_i in 2:
			for i in n:
				var a := TAU * (float(i) + 0.31 * float((sd + i * 7) % 3)) / float(n)
				var back := sin(a) < 0.0
				if back != (pass_i == 0):
					continue
				var k := 0.45 + 0.4 * float((sd + i * 3) % 4) / 3.0
				var o := c + Vector2(cos(a) * r * k, sin(a) * r * k * 0.8)
				var h := r * tall * (0.62 + 0.38 * float((sd + i * 5) % 3) / 2.0) * up * down
				if h < 4.0:
					continue
				var w := h * 0.3
				var lean := cos(a) * 0.22
				_facet(ci, PILLAR, PILLAR_C, o, Vector2(w, 0.0), Vector2(h * lean, -h), 2.6)
		if n >= 5:
			var hm := r * tall * 1.2 * up * down
			if hm >= 4.0:
				_facet(ci, PILLAR, PILLAR_C, c + Vector2(0.0, r * 0.1), Vector2(hm * 0.3, 0.0), Vector2(hm * 0.06, -hm), 2.8), life, false)


## Pieces of ice flung from `c` as far as `r`: `n` small facets (the same drawing as every shard),
## tumbling, gone while they are still whole. The one loose effect of the form.
func _fx_pieces(c: Vector2, r: float, n: int, life: float, size: float) -> void:
	var sd := int(c.x * 3.0 + c.y * 7.0) + G.frame
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var out := Mx.ease(Mx.E.OUT_CUBIC, u)
		var sz := size * (1.0 - 0.3 * u)
		for i in n:
			var k := (sd + i * 37) % 7
			var a := TAU * (float(i) + 0.13 * float(k)) / float(n)
			var dv := Vector2(cos(a), sin(a))
			var o := c + dv * (r * (0.25 + 0.75 * out) * (0.7 + 0.05 * float(k))) + Vector2(0.0, r * 0.35 * u * u)
			var spin := a + (1.6 + 0.4 * float(k)) * u * (1.0 if i % 2 == 0 else -1.0)
			var up := Vector2(cos(spin), sin(spin))
			_facet(ci, SHARD, SHARD_C, o, Vector2(-up.y, up.x) * sz, up * sz, 1.8), life, false)


## A shard struck a body at `at`.
func _fx_chip(at: Vector2, dir: Vector2, big: bool) -> void:
	_fx_pieces(at - dir * 6.0, 38.0 if big else 28.0, 4 if big else 3, 0.14, 7.0 if big else 5.4)


## `e` has just frozen: the block snaps shut round it.
func _fx_freeze(e: Enemy) -> void:
	_fx_hex(e.position, e.radius * 2.6 + 20.0, e.radius * 1.2, 0.1, 3.0)
	Sfx.play(&"shield_up", 0.45, 1.6)


## A frozen body broke at `at`: its pieces fly `r` px.
func _fx_shatter(at: Vector2, r: float) -> void:
	var fx := G.fx
	# A whole block going off is one event to the eye: the first three of a beat are drawn in full,
	# the rest of that beat only run their ring (and the frame stays cheap).
	if G.t - _sh_t > 0.12:
		_sh_t = G.t
		_sh_n = 0
	_sh_n += 1
	if _sh_n > 3:
		_fx_hex(at, r * 0.3, r, 0.14, 3.0)
		return
	fx.burst(at, r * 0.8, INK, Pal.LIGHT, 0.1, 0.62)
	_fx_hex(at, r * 0.3, r, 0.14, 3.0)
	_fx_pieces(at + Vector2(0.0, -26.0), r * 1.05, 8, 0.24, 10.0)
	fx.shake(0.16)
	Sfx.play(&"shield_break", 0.6, 1.25)


## Skill 0.00: the pillars are called up at `c` (radius `r`). What waits on the ground is a thin
## six-sided outline with a second one closing on it — straight edges, never a filled area.
func _fx_sk_begin(p: Player, c: Vector2, r: float) -> void:
	var fx := G.fx
	fx.custom(func(ci: CanvasItem, u: float) -> void:
		_hexagon(ci, c, r, 3.0, Pal.MAGE_ICE, 0.52)
		_hexagon(ci, c, maxf(r * (1.0 - u) + 4.0, 4.0), 2.0, Pal.MAGE_ICE, 0.52 + u * 0.5), SK_T_LAND, true)
	_fx_hex(p.position, 90.0, 18.0, 0.3, 3.0)
	fx.zoom_punch(0.02)


## Skill 0.45: the pillars come up at `c`, freezing `hits` enemies.
func _fx_sk_land(c: Vector2, r: float, hits: int, full: bool = true) -> void:
	var fx := G.fx
	fx.burst(c, r * 0.9, INK, Pal.LIGHT, 0.14, 0.7)
	_fx_hex(c, r * 0.5, r * 1.35, 0.26, 5.0)
	_fx_pillars(c, r * 0.92, 7, 0.55, 0.5)
	_fx_pieces(c + Vector2(0.0, -20.0), r * 1.2, 10, 0.3, 11.0)
	fx.dust(c, 5, 170.0)
	fx.shake(0.7 if full else 0.4)
	if not full:                       # the second one of 마법 한 번 더: no black frame, no flash
		return
	fx.zoom_punch(0.05)
	fx.impact_frame(2)
	if hits > 0:
		fx.flash(Pal.LIGHT, 0.12, 0.08)
