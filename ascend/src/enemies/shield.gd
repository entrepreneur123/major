extends Enemy
## 방패병 (S7) — a slow wall behind a tall shield. Tests FLANKING and the GUARD BREAK.
##
## Guard up (the default): a hit whose source lies inside the shield's arc (± FRONT_HALF_DEG around
## the way the shield points — the arc is drawn on the ground) deals 30 %, does not flinch it and
## does not push it. A hit from outside the arc is always full and staggers it. BREAK_HITS blocked
## hits, or ANY skill / legacy-skill hit (from any side), break the guard for BREAK_TIME: full
## damage from everywhere and it flinches on every hit.
## The shield turns toward the hero at TURN_RATE (a half turn takes 0.5 s): dash through it, or hug
## it and out-circle it, to reach the back. A back hit staggers it, and a staggered body cannot turn.
## Loop: advance shield-first → hero inside BASH_RANGE and in front: wind up BASH_WINDUP (sector,
## super armor, shield direction locked) → bash (knockback 120) → shield lowered for DOWN_TIME
## (the punish window: no guard at all).
## It walks IN FRONT OF A RANGED FRIEND: if one fights nearby (WARD_R of the hero), the shield comes at the
## hero along the line from that friend, so it stands between the two all the way in and its guarded arc
## covers the shooter. No ranged friend: straight at the hero, as before.

const FRONT_HALF_DEG := 70.0     # guarded arc: ± this around the shield direction
const BLOCK_MULT := 0.3          # a blocked hit deals 30 % (−70 %)
const BREAK_HITS := 4            # blocked hits that break the guard
const BREAK_TIME := 2.5
const BREAK_REEL := 0.55         # stagger at the moment the guard breaks
const BROKEN_BACKOFF := 0.45     # reels away from the hero at this share of its speed while broken
const HIT_MEMORY := 3.0          # the blocked-hit count is forgotten after this long without a block
const TURN_RATE := TAU           # rad/s: a half turn takes 0.5 s
const ALIGN_DEG := 22.0          # bashes only when the hero is this close to the shield's axis
const BASH_RANGE := 62.0
const BASH_REACH := 75.0
const BASH_HALF_DEG := 60.0
const BASH_WINDUP := 0.65
const BASH_KNOCK := 120.0
const BASH_TIME := 0.14          # the shove itself (after the strike frame)
const DOWN_TIME := 1.0           # shield lowered after a bash
const WARD_R := 560.0            # a ranged friend this close to the hero is one to walk in front of
const COVER := 120.0             # the point on the hero → friend line it makes for first (px from the hero)

var _guard: Vector2 = Vector2(0.8, 0.6)   # WORLD direction the shield points (unit)
var _aim: Vector2 = Vector2.RIGHT         # locked bash direction
var _front_hits: int = 0
var _front_hit_at: float = -99.0
var _down_until: float = 0.0
var _broken_until: float = 0.0
var _shield_up: bool = true
var _tele: Telegraph = null
var _walk: float = 0.0
var _block_until: float = 0.0


func setup() -> void:
	radius = 22.0
	body_h = 88.0
	poise = true
	body_col = Pal.ENEMY_B
	if not preview and world != null and world.player != null:
		var v := to_player()
		if v.length() > 1.0:
			_guard = v.normalized()


func think(dt: float) -> void:
	var up := _guarding()
	armor = up
	if up and not _shield_up:
		_front_hits = 0
		Sfx.play(&"shield_up", 0.45, 1.2)
		_fx_guard_up()
	_shield_up = up
	match state:
		&"idle":
			_think_idle(dt)
		&"windup":
			if _tele == null or _tele.cancelled:
				# the warning was taken away (the hero died): stand down
				_tele = null
				release_token()
				set_state(&"idle")
		&"bash":
			if st >= BASH_TIME:
				set_state(&"idle")


func _think_idle(dt: float) -> void:
	var v := to_player()
	var d := v.length()
	if G.t < _broken_until:
		# guard broken: reels away from the hero, open on every side
		if d > 1.0 and d < 220.0:
			position -= v / d * move_speed() * BROKEN_BACKOFF * dt
		separate(dt)
		face_player()
		return
	if G.t < _down_until:
		return                      # shield lowered after the bash: stands open, does not turn
	_turn(v, dt)
	var ward := _ward() if smart() > 0.0 else null
	if d > BASH_RANGE - 6.0:
		var goal := world.player.position
		intent = &"close"
		if ward != null and d > COVER + 20.0:
			# make for the line between the hero and the friend it covers, then come in along it
			var w := ward.position - goal
			var cover := goal + w.normalized() * minf(COVER, w.length() * 0.5)
			if cover.distance_to(position) > 26.0:
				goal = cover
				intent = &"guard"
		walk_to(goal, dt)
		_walk += move_speed() * dt
	else:
		separate(dt)
		face_player()
		if absf(_guard.angle_to(v)) <= deg_to_rad(ALIGN_DEG) and want_token():
			_start_bash()
		elif ward != null and (ward.position - position).dot(v) < 0.0:
			intent = &"guard"       # no turn yet: it holds the line in front of its shooter


## The ranged friend to walk in front of: the nearest one to the hero that is in the fight.
func _ward() -> Enemy:
	var pp := world.player.position
	var best: Enemy = null
	var best_d := WARD_R * WARD_R
	for o: Enemy in world.enemies:
		if o.dead or o.posted or EnemyDB.role(o.kind) != &"ranged":
			continue
		var d2 := o.position.distance_squared_to(pp)
		if d2 < best_d:
			best_d = d2
			best = o
	return best


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = BASH_REACH
	c.dir = _guard
	c.half = deg_to_rad(BASH_HALF_DEG)
	c.dur = BASH_WINDUP * windup_mul()
	return true


func _turn(v: Vector2, dt: float) -> void:
	if v.length_squared() < 1.0:
		return
	var lim := TURN_RATE * speed_mul() * dt
	_guard = _guard.rotated(clampf(_guard.angle_to(v), -lim, lim))


func _start_bash() -> void:
	_aim = _guard
	_tele = warn_sector(position, BASH_REACH, _aim, BASH_HALF_DEG, BASH_WINDUP, dmg, {"then": _bashed, "knock": BASH_KNOCK})
	set_state(&"windup")
	_fx_bash_windup()


## The sector fired (hit or miss): shove, then the shield hangs low.
func _bashed(landed: bool) -> void:
	_tele = null
	release_token()
	_down_until = G.t + DOWN_TIME
	set_state(&"bash")
	Sfx.play(&"enemy_swing", 0.8, 0.7)
	_fx_bash(landed)


## True while the shield actually protects the front arc.
func _guarding() -> bool:
	return G.t >= _broken_until and G.t >= _down_until and stun_t <= 0.0 and dying_t < 0.0 and state != &"spawn"


## Called by the world before every hit: decide front / back, block, count, break.
## `armor` is set per hit here (blocked = no flinch, no knockback; open = both).
func modify_hit(h: Hit) -> void:
	if h.src == &"dot":
		return                      # burns and poisons creep under the shield and never flinch anyway
	if not _guarding():
		armor = false
		return
	if h.src == &"skill" or h.src == &"sub":
		_break_guard(true)          # ANY skill hit shatters the guard and lands in full
		return
	var from := h.origin - position
	if from.length() < 6.0:
		from = -h.dir               # struck from on top of it: use the way the blow travels
	if from.length() < 0.01 or absf(_guard.angle_to(from)) > deg_to_rad(FRONT_HALF_DEG):
		armor = false               # flank / back: full damage, and it staggers
		return
	armor = true
	h.amount *= BLOCK_MULT
	h.blocked = true
	_block_until = G.t + 0.1
	_fx_block(from)
	if G.t - _front_hit_at > HIT_MEMORY:
		_front_hits = 0
	_front_hits += 1
	_front_hit_at = G.t
	if _front_hits >= BREAK_HITS:
		_break_guard(false)


## hard = broken by a skill: it interrupts even its own bash wind-up. The 4th blocked hit also
## breaks the guard, but cannot cancel a bash that is already winding up (poise): move first.
func _break_guard(hard: bool) -> void:
	_broken_until = G.t + BREAK_TIME
	_front_hits = 0
	_shield_up = false
	var winding := state == &"windup"
	if hard or not winding:
		if winding:
			cancel_telegraphs()
			release_token()
			_tele = null
		armor_until = 0.0
		armor = false
		stagger_t = maxf(stagger_t, BREAK_REEL)
		no_token_until = G.t + 0.8
		set_state(&"idle")
	Sfx.play(&"shield_break", 0.9)
	_fx_guard_break()


func on_flinch() -> void:
	_tele = null


func stun(sec: float) -> void:
	super.stun(sec)
	if state != &"windup":
		_tele = null


# ======== LOOK ========
# Line art from the Kit: a square outlined torso under a flat helmet, behind a big outlined slab.
# Everything below is presentation. Figure space: origin at the feet, +x = the way the body faces
# (the caller mirrors it), y down. `_guard` is a WORLD direction, so it is mirrored by hand.

## A blocked hit glances off the shield (`from` = direction toward the attacker).
func _fx_block(from: Vector2) -> void:
	var at := chest() + _guard * 26.0
	G.fx.sparks(at, from, 4, Pal.MID, 380.0, 0.8, 0.16, 3.0)
	G.fx.ring(at, 6.0, 26.0, 0.12, Pal.DARK, 3.0, 1.0)


## The guard shatters (4th blocked hit or a skill): the big "now hit it" moment.
func _fx_guard_break() -> void:
	var at := chest() + _guard * 22.0
	G.fx.text(chest() + Vector2(0.0, -64.0), "방패 깨짐", Pal.DARK, 24, 0.9)
	G.fx.shards(at, 9, Pal.DARK, 460.0, 10.0)
	G.fx.star(at, 62.0, 7, Pal.DARK, 0.14)
	G.fx.ring(position, 16.0, 92.0, 0.22, Pal.DARK, 5.0)
	G.fx.shake(0.35)
	G.fx.zoom_punch(0.025)
	G.fx.hitstop(0.06)


## The shield comes back up (after the bash recovery or a guard break).
func _fx_guard_up() -> void:
	pop_squash(0.92, 1.1)
	G.fx.ring(position, 52.0, 34.0, 0.16, Pal.DARK, 3.0)


## Bash anticipation starts: it plants its feet.
func _fx_bash_windup() -> void:
	G.fx.dust(position - _guard * 14.0, 3, 80.0, -_guard)


## The strike frame of the bash: a short, heavy shove along `_aim`.
func _fx_bash(landed: bool) -> void:
	var from := chest() + _aim * 14.0
	G.fx.thrust(from, from + _aim * (BASH_REACH - 8.0), 30.0, Pal.DARK, 0.12)
	G.fx.slash(position + Vector2(0.0, -40.0), _aim.angle(), BASH_REACH * 0.9, BASH_HALF_DEG * 2.0, {"thick": 9.0, "col": Pal.DANGER, "life": 0.12, "core": false})
	G.fx.dust(position + _aim * 30.0, 5, 150.0, _aim)
	pop_squash(1.18, 0.88)
	if not landed:
		G.fx.shake(0.16)


## The helmet: a bell with a flared rim.
static var HELM: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(0.8, -0.38), Vector2(1.0, -0.2), Vector2(0.7, 0.0), Vector2(-0.7, 0.0), Vector2(-1.0, -0.16),
	Vector2(-0.8, -0.36), Vector2(-0.74, -0.7), Vector2(-0.36, -0.96), Vector2(0.04, -1.0), Vector2(0.44, -0.93),
	Vector2(0.76, -0.7),
]))
## The torso: a barrel, a little fuller at the front.
static var TORSO: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(1.0, -0.44), Vector2(0.9, -0.1), Vector2(0.5, 0.0), Vector2(-0.5, 0.0), Vector2(-0.9, -0.1),
	Vector2(-0.95, -0.54), Vector2(-0.84, -0.88), Vector2(-0.4, -1.0), Vector2(0.4, -1.0), Vector2(0.86, -0.86),
]))
## The shield (x across -1..1, y from its foot 0 up to its top -1): a heater.
static var PLATE: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1.0, -0.62), Vector2(0.86, -0.3), Vector2(0.5, -0.08), Vector2(0.0, 0.0), Vector2(-0.5, -0.08),
	Vector2(-0.86, -0.3), Vector2(-1.0, -0.62), Vector2(-0.93, -0.9), Vector2(-0.5, -0.98), Vector2(0.0, -1.0),
	Vector2(0.5, -0.98), Vector2(0.93, -0.9),
]), 2)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var gd := Vector2(_guard.x * float(facing), _guard.y)       # shield direction in figure space
	var broken := live and G.t < _broken_until
	var lowered := live and G.t < _down_until and not broken
	# shield pose: how far out it is held and how much of it stands up
	var out := 24.0
	var hgt := 70.0
	var lean := 0.0
	var lift := 0.0
	var act := Kit.breathe(0.015, 2.2)
	if live and state == &"windup":
		var f := Mx.ease(Mx.E.OUT_CUBIC, clampf(st / BASH_WINDUP, 0.0, 1.0))
		out = lerpf(24.0, 12.0, f)                            # hauled back and up: about to shove
		lift = 20.0 * f
		lean = -6.0 * f
		act *= Kit.crouch(f, 0.1)
	elif live and state == &"bash":
		out = 60.0                                            # fully thrust on the strike frame itself
		lean = 10.0
		act *= Kit.stretch(0.06 * Kit.spring(st, 5.0, 9.0))
	elif lowered:
		out = 46.0
		hgt = 30.0
		lean = 6.0
	var sg := gd * out + Vector2(0.0, -lift)
	var behind := gd.y < -0.05
	# the guarded arc on the ground: exactly the directions the shield blocks
	if live and _guarding():
		var mid := gd.angle()
		var half := deg_to_rad(FRONT_HALF_DEG)
		Ink.ring(self, Vector2.ZERO, 46.0, 3.0, Pal.COURT_MID, 1.0, mid - half, mid + half)
	if broken:
		_draw_shield_flat(gd)
	elif behind:
		_draw_shield(sg, gd, hgt)
	# legs
	var sw := sin(_walk * 0.09) * 5.0
	Kit.leg(self, Vector2(-10.0, -24.0), Vector2(-12.0 + sw, 0.0), 5.0, 1.0)
	Kit.leg(self, Vector2(10.0, -24.0), Vector2(12.0 - sw, 0.0), 5.0, 1.0)
	# a bell helmet sunk into a barrel of a torso: the "block" silhouette
	var lx := lean * gd.x
	var reel := -6.0 if broken else 0.0
	var rock := Kit.recoil(self, 0.18) - (lx + reel) * 0.012
	Kit.part(self, HELM, Vector2(2.0 + lx + reel, -63.0), 16.5, 26.0, Kit.shade, act, rock)
	Kit.eyes(self, 0.3, -0.46, 0.56, 2.5, Kit.OUCH if broken else Kit.AUTO)
	Kit.blob(self, TORSO, Vector2(lx * 0.5 + reel * 0.5, -18.0), 23.0, 52.0, act, rock)
	# a belt
	Kit.tick(self, Kit.at(-0.86, -0.34), Kit.at(0.0, -0.26), Kit.at(0.88, -0.36))
	if not broken:
		# shield arm
		Kit.stroke(self, Vector2(lx * 0.5, -52.0), sg + Vector2(0.0, -40.0))
		if not behind:
			_draw_shield(sg, gd, hgt)


## The standing slab: wide when it faces the camera, a thin plank when seen edge-on. Outlined like
## the body; it shows solid on the frames it blocks a hit and red while it is hauled back to bash.
func _draw_shield(sg: Vector2, gd: Vector2, hgt: float) -> void:
	var w := 18.0 + 30.0 * absf(gd.y)
	var r := Rect2(sg.x - w * 0.5, sg.y - 4.0 - hgt, w, hgt)
	var plain := Kit.shade
	var face := plain
	var live := dying_t < 0.0 and not preview
	if not Kit.solid and live:
		if state == &"windup":
			face = Pal.DANGER
		elif G.t < _block_until:
			face = Kit.line
	var on_face := Kit.line if face == plain else Pal.LIGHT
	# a heater shield: an arched top, bellied sides, a soft point at the foot
	Kit.thing(self, PLATE, Vector2(sg.x, sg.y - 4.0), Vector2(w * 0.5 - Kit.lw * 0.5, 0.0), Vector2(0.0, hgt - Kit.lw * 0.5), face, Vector2(0.0, -0.5))
	if w > 26.0:
		Ink.disc(self, r.get_center(), 4.0, on_face)
		Ink.bow(self, Vector2(r.position.x + w * 0.24, r.position.y + 11.0), Vector2(sg.x, r.position.y + 15.0), Vector2(r.end.x - w * 0.24, r.position.y + 11.0), 2.6, on_face)
	# one crack per blocked hit: the guard is giving way
	if live and G.t - _front_hit_at <= HIT_MEMORY:
		for i in _front_hits:
			var y := r.position.y + 14.0 + 14.0 * float(i)
			Ink.stroke(self, Vector2(r.position.x + 3.0, y), Vector2(r.end.x - 3.0, y + 6.0), 3.0, on_face)


## Guard broken: the shield hangs flat at its side.
func _draw_shield_flat(gd: Vector2) -> void:
	var side := Vector2(-gd.y, gd.x) * 30.0 - gd * 6.0
	Kit.thing(self, PLATE, Vector2(side.x, side.y + 5.0), Vector2(26.0, 0.0), Vector2(0.0, 16.0), Kit.shade, Vector2(0.0, -0.5))
	Ink.stroke(self, side + Vector2(-14.0, -7.0), side + Vector2(-4.0, 1.0), 2.5, Kit.line)
	Ink.stroke(self, side + Vector2(3.0, -7.0), side + Vector2(12.0, 1.0), 2.5, Kit.line)


func draw_glow(ci: CanvasItem) -> void:
	if dying_t >= 0.0:
		return
	if state == &"windup":
		var f := clampf(st / BASH_WINDUP, 0.0, 1.0)
		Ink.glow(ci, _guard * 12.0 + Vector2(0.0, -40.0), 50.0, Pal.a(Pal.DANGER, 0.4 * f))
	elif G.t < _block_until:
		Ink.glow(ci, _guard * 24.0 + Vector2(0.0, -40.0), 44.0, Pal.a(Pal.LIGHT, 0.5))
