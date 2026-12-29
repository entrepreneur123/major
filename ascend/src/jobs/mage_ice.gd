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
## Ice is told by its DRAWINGS (tools/fx/jobs/mage_ice.py): splinters cut with straight strokes, a white face and
## a cold blue one (Pal.MAGE_ICE) in an ink contour, broken off at the foot. It has a rhythm of its own: it is
## there at once, it STANDS (nothing of it trembles), it cracks in black, it falls to pieces.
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
const SK_R := 170.0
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

static var A_HIT := Brush.art(&"mage_ice", &"hit")
static var A_LANCE := Brush.art(&"mage_ice", &"lance")
static var A_SPIKES := Brush.art(&"mage_ice", &"spikes")
static var A_SHATTER := Brush.art(&"mage_ice", &"shatter")
static var A_FROST := Brush.art(&"mage_ice", &"frost")
static var A_BLOCK := Brush.art(&"mage_ice", &"block")
static var A_CAST := Brush.art(&"mage_ice", &"cast")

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
	gain = {"max_hp": 40.0, "atk": 0.15, "aspd": 0.05, "area": 0.10}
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
	super.awaken_stats(p)
	_pl = p
	p.on(&"kill", _on_kill, &"job")


func facts() -> Array:
	return [["마력탄의 피해", Job.num(BOLT_MULT) + "배"], ["서리 하나에", "이동 속도 -" + Job.pct(CHILL_SLOW)], ["서리 %d개면" % CHILL_MAX, Job.sec(FREEZE_T) + " 얼어붙음"], ["언 적이 받는 피해", "+" + Job.pct(FREEZE_VULN)],
		["언 적이 죽으면 둘레에", Job.pct(SHATTER_MULT)], ["스킬 · " + skill_label, "%s, %s 얼림" % [Job.pct(SK_MULT), Job.sec(SK_FREEZE)]], ["얼리는 넓이", Job.share(SK_R)]]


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
	var t := sec * (0.3 if e.leads() else 1.0)
	e.take_stack(CHILL)
	e.stun(sec)
	e.set_meta(M_FROZEN, G.t + t)
	e.set_meta(M_THAW, G.t + t + THAW_GRACE)
	e.add_vuln(&"mage_ice", FREEZE_VULN, t)
	if e.stun_t > 0.0:                   # (a big one that will not be stopped just now stands in no ice)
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


## What the cold leaves on a body: ice that has grown up round its feet, bigger with every 서리; or, frozen, the
## block it stands in, which cracks when it is about to let go.
func draw_marks(ci: CanvasItem) -> void:
	for e in G.world.enemies:
		if e.dead:
			continue
		var at := e.position + Vector2(0.0, -e.z)
		var flip := e.seed_id % 2 == 0
		if frozen(e):
			var hw := maxf(e.radius * 1.5, 30.0)
			var hh := (e.body_h * e.draw_scale + 16.0) * 0.5
			var left := float(e.get_meta(M_FROZEN, 0.0)) - G.t
			Brush.stamp(ci, A_BLOCK, 1 if left < 0.4 else 0, 0, at + Vector2(0.0, 7.0 - hh), Vector2(-hw if flip else hw, 0.0), Vector2(0.0, hh), Pal.MAGE_ICE)
			continue
		var n := e.stack_n(CHILL)
		if n <= 0:
			continue
		var r := clampf(e.radius * 0.62, 11.0, 24.0)
		_spike(ci, 2, e.seed_id, at + Vector2(-e.radius * 0.5, 6.0), r * (0.62 + 0.14 * float(n)), flip)
		if n >= 2:
			_spike(ci, 2, e.seed_id + 1, at + Vector2(e.radius * 0.62, 5.0), r * (0.42 + 0.14 * float(n)), not flip)


## The ice's drawing `k` standing on `o`.
static func _spike(ci: CanvasItem, k: int, hand: int, o: Vector2, r: float, flip: bool) -> void:
	Brush.stamp(ci, A_SPIKES, k, hand % 2, o, Vector2(-r if flip else r, 0.0), Vector2(0.0, r), Pal.MAGE_ICE)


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
	_pl = p
	return 0 if big else 1            # the lance goes on through, like the plain big bolt


func shove(p: Player, list: Array[Enemy]) -> void:
	_pl = p
	for e in list:
		chill(e, 2)


func fx_shove(p: Player, r: float) -> bool:
	G.fx.play(A_FROST, p.position, Vector2(p.facing, 0.0), r, 0.3, {"col": Pal.MAGE_ICE, "ground": true})
	_fx_pillars(p.position, r * 0.9, 4, 0.36, 0.34)
	return true


## The opening: ice breaks up out of the floor round the staff's foot, stands, cracks and falls.
func fx_open(p: Player, at: Vector2) -> bool:
	G.fx.play(A_SPIKES, at + Vector2(0.0, 3.0), Vector2(p.facing, 0.0), 33.0, 0.5, {"col": Pal.MAGE_ICE, "under": true, "hand": 1, "flip": p.facing < 0})
	Sfx.play(&"shield_up", 0.3, 1.6)
	return true


func bolt_end(_kind: int, at: Vector2, _dir: Vector2) -> void:
	G.fx.play(A_SHATTER, at + Vector2(0.0, -30.0), Vector2.RIGHT, 18.0, 0.13, {"col": Pal.MAGE_ICE, "from": 1})


## A flying splinter, point first. It does not flicker or turn: ice is still; only what it drags behind it changes.
func draw_bolt(ci: CanvasItem, kind: int, at: Vector2, dir: Vector2, age: float, id: int) -> bool:
	var r := 20.0 if kind == K_BIG else (10.5 if kind == K_ECHO else 13.0)
	Brush.put(ci, A_LANCE, (int(age * 14.0) + id) % 3, 0, at, dir, r * minf(1.0, age * 14.0 + 0.5), Pal.MAGE_ICE, Brush.PLAIN, 1.0, id % 2 == 0)
	return true


func fx_cast(_p: Player, kind: int, at: Vector2, dir: Vector2) -> bool:
	# it breaks off the crystal
	G.fx.play(A_CAST, at - dir * 4.0, dir, 46.0 if kind == K_BIG else (24.0 if kind == K_ECHO else 31.0), 0.15 if kind == K_BIG else 0.12, {"col": Pal.MAGE_ICE})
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
			_sk_rise(to, again, cast, &"trait:mage:again"))


## The pillars come up at `c` with the share `k` of their damage and of their freeze.
func _sk_rise(c: Vector2, k: float, cast: int, who: StringName = &"") -> void:
	var list := G.world.enemies_in_circle(c, _sk_r)
	# frozen first: what the pillars strike is already ice (it takes the frozen body's extra, and what
	# dies of it shatters). A weaker freeze never cuts a longer one short.
	for e in list:
		if k >= 1.0 or not frozen(e) or float(e.get_meta(M_FROZEN, 0.0)) - G.t < SK_FREEZE * k * (0.3 if e.leads() else 1.0):
			freeze(e, SK_FREEZE * k)
	var h := Hit.make(&"skill", SK_MULT * k, &"blast").with_tag(&"mage_ice").with_knock(0.0, 0.0).with_by(who)
	h.cast_id = cast
	h.melee = false
	h.origin = c
	var n := G.world.strike_list(list, h)
	Sfx.play(&"shield_break", 0.9, 0.8)
	Sfx.play(&"heavy_mage_ice", 0.7)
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
	G.fx.play(A_FROST, p.position, Vector2(p.facing, 0.0), 120.0, 0.5, {"col": Pal.MAGE_ICE, "ground": true})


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
	# the cold gathers on the staff: splinters shoot out of its head, one way and another
	if t >= CINE_T_RAISE and t < CINE_T_TURN:
		_cine_t -= dt
		if _cine_t <= 0.0:
			_cine_t = 0.09
			var top := staff_top(p)
			var a := G.rng_fx.randf() * TAU
			G.fx.play(A_CAST, top, Vector2(cos(a), sin(a)), G.rng_fx.randf_range(26.0, 44.0), 0.17, {"col": Pal.MAGE_ICE})


func _cine_turn(p: Player) -> void:
	lit = 1.0                         # the costume turns: the band, the crystal on the staff, the icicle
	Sfx.play(&"blink", 0.9, 1.3)
	var top := staff_top(p)
	G.fx.play(A_SHATTER, top, Vector2.UP, 66.0, 0.24, {"col": Pal.MAGE_ICE, "under": true})
	G.fx.impact_frame(2)


func _cine_slam(p: Player) -> void:
	Sfx.play(&"shield_break", 1.0, 0.7)
	Sfx.play(&"awaken_burst", 1.0)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	var fx := G.fx
	# the frost runs from crack to crack over the whole floor: many of its own size, never one blown up
	fx.play(A_FROST, p.position, Vector2(p.facing, 0.0), 190.0, 0.5, {"col": Pal.MAGE_ICE, "ground": true})
	for i in 5:
		var a := TAU * (float(i) + 0.35 + 0.14 * float((i * 3) % 4)) / 5.0
		var out := Vector2(cos(a), sin(a) * 0.72)
		fx.play(A_FROST, p.position + out * (205.0 + 24.0 * float((i * 2) % 3)), out.normalized(), 118.0 + 16.0 * float((i * 2) % 5), 0.44 + 0.03 * float(i % 3), {"col": Pal.MAGE_ICE, "ground": true})
	_fx_pillars(p.position, 170.0, 5, 0.6, 0.5)
	_fx_pillars(p.position, 380.0, 6, 0.7, 0.26)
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
	# three splinters out of one root, the long one in the middle
	var r := (7.4 + 2.2 * charge) * s
	Brush.stamp(ci, A_SPIKES, 2, 0, at - d * (1.0 * s), Vector2(-d.y, d.x) * r, -d * r, Pal.MAGE_ICE)
	return true


## The one extra cue: an icicle hangs from the hat's tip (it hangs straight DOWN, whatever the tip does).
func draw_hat_cue(ci: CanvasItem, tip: Vector2, _back: Vector2, s: float) -> void:
	Brush.stamp(ci, A_CAST, 0, 0, tip, Vector2(0.0, 11.0 * s), Vector2(-9.0 * s, 0.0), Pal.MAGE_ICE)


func draw_palm(ci: CanvasItem, at: Vector2, k: float) -> bool:
	# it stands up out of his hand, and stands
	_spike(ci, 2, 1, at + Vector2(0.0, 9.0), 8.6 * k, false)
	return true


# ---- effects: one function per moment ---------------------------------------------------------------------------------------

## Ice comes up out of the floor inside `r` of `c`: `n` clumps of it, the tallest `tall` × r high. Up in one
## drawing, it stands, cracks and breaks. The biggest stands nearest the middle, the rest anywhere.
func _fx_pillars(c: Vector2, r: float, n: int, life: float, tall: float) -> void:
	var sd := absi(int(c.x * 5.0 + c.y * 3.0))
	var big := r * tall / 2.4            # (a clump is 2.4 times as high as its radius)
	for i in n:
		var k := (sd + i * 5) % 7
		var a := TAU * (float(i) + 0.1 * float(k)) / float(n) + 0.7
		var far := r * (0.5 + 0.075 * float((k * 3) % 7))
		var o := c + Vector2(cos(a) * far, sin(a) * far * 0.72)
		G.fx.play(A_SPIKES, o, _way(cos(a) < 0.0), big * (0.5 + 0.075 * float(k)), life * (0.72 + 0.045 * float(k)),
			{"col": Pal.MAGE_ICE, "under": true, "hand": i % 2, "flip": cos(a) < 0.0})


## `e` has just frozen: the ice cracks shut round it.
func _fx_freeze(e: Enemy) -> void:
	G.fx.play(A_FROST, e.position + Vector2(0.0, 4.0), Vector2.RIGHT, e.radius * 1.3 + 18.0, 0.22, {"col": Pal.MAGE_ICE, "ground": true, "squash": 0.6, "flip": e.seed_id % 2 == 0})
	Sfx.play(&"shield_up", 0.45, 1.6)


## A frozen body broke at `at`: its pieces fly `r` px.
func _fx_shatter(at: Vector2, r: float) -> void:
	var fx := G.fx
	# A whole block going off is one event to the eye: the first three of a beat are drawn in full,
	# the rest of that beat only come apart small (and the frame stays cheap).
	if G.t - _sh_t > 0.12:
		_sh_t = G.t
		_sh_n = 0
	_sh_n += 1
	fx.play(A_SHATTER, at + Vector2(0.0, -26.0), _way(_sh_n % 2 == 0), r * (0.92 if _sh_n <= 3 else 0.55), 0.22 if _sh_n <= 3 else 0.14,
		{"col": Pal.MAGE_ICE, "flip": _sh_n % 2 == 0, "from": 1})
	if _sh_n > 3:
		return
	fx.shake(0.16)
	Sfx.play(&"shield_break", 0.6, 1.25)


## Skill 0.00: the pillars are called up at `c` (radius `r`). While they wait the floor freezes over: cracks run out
## from the middle as far as it will reach, and the rim closes. Lines only, never a filled area.
func _fx_sk_begin(p: Player, c: Vector2, r: float) -> void:
	var fx := G.fx
	fx.play(A_FROST, c, Vector2(p.facing, 0.0), r, SK_T_LAND, {"col": Pal.MAGE_ICE, "ground": true})
	fx.play(A_CAST, staff_top(p), Vector2.UP, 38.0, 0.18, {"col": Pal.MAGE_ICE, "follow": p})
	fx.zoom_punch(0.02)


## Skill 0.45: the pillars come up at `c`, freezing `hits` enemies.
func _fx_sk_land(c: Vector2, r: float, hits: int, full: bool = true) -> void:
	var fx := G.fx
	fx.play(A_SPIKES, c + Vector2(0.0, r * 0.16), _way(c.x < G.world.player.position.x), r * (0.4 if full else 0.3), 0.62, {"col": Pal.MAGE_ICE, "under": true, "hand": 0, "flip": c.x < G.world.player.position.x})
	_fx_pillars(c, r * 0.95, 6 if full else 4, 0.62, 0.62)
	fx.play(A_FROST, c, Vector2.LEFT, r * 1.04, 0.3, {"col": Pal.MAGE_ICE, "ground": true, "from": 3})
	fx.dust(c, 5, 170.0)
	fx.shake(0.7 if full else 0.4)
	if not full:                       # the second one of 마법 한 번 더: no black frame, no flash
		return
	fx.zoom_punch(0.05)
	Feel.auto_frame(2, c)
	if hits > 0:
		fx.flash(Pal.LIGHT, 0.12, 0.08)
