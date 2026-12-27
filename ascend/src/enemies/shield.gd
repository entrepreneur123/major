extends Enemy
## 문단속 (S7) — "locking up": a man in his underpants behind the front door he carries before him. A slow wall.
## Tests FLANKING and the GUARD BREAK. ("The shield" below is that door.)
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
# He has locked up so well that he took the door along (tools/fx/foes/f_shield.py). From the front there is only the door, a bald
# head behind its top edge, and one eye in the peephole; from behind a bare back and underpants - which says where to hit him.
#   guard up      the door stands where he guards: wide from the front, a plank from the side, behind him when he guards upward
#   blocked       the door goes black, and gets a crack for every blow it took
#   windup        hauled back, red, the eye cross
#   bash          the door thrust out at arm's length
#   lowered       it has fallen flat on its face; he stands there and puffs
#   guard broken  it hangs crooked on its chain behind him, he is startled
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
	G.fx.text(chest() + Vector2(0.0, -64.0), "문짝 깨짐", Pal.DARK, 24, 0.9)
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


static var A_MAN := Brush.art(&"foes", &"shield")              # 0 seen from the front, 1 from behind
static var A_DOOR := Brush.art(&"foes", &"shield_door")        # 0 outside, 1 half turned, 2 edge on, 3 inside
static var A_FLAT := Brush.art(&"foes", &"shield_flat")
static var A_CRACK := Brush.art(&"foes", &"shield_crack")
static var A_CHAIN := Brush.art(&"foes", &"shield_chain")
# where the cracks go on the door: x, y, turn
static var CRACKS := PackedFloat32Array([-9.0, -84.0, 0.2, 9.0, -24.0, 1.9, -10.0, -34.0, -0.7])


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var gd := Vector2(_guard.x * float(facing), _guard.y)       # shield direction in figure space
	if preview:
		gd = Vector2(0.95, 0.31)                              # (on a card: held to the side, so that he can be seen too)
	var broken := live and G.t < _broken_until
	var lowered := live and G.t < _down_until and not broken and state != &"bash"
	# how far out he holds it
	var out := 24.0 if not preview else 27.0
	var lean := 0.0
	var lift := 0.0
	var act := Kit.breathe(0.015, 2.2)
	var step := sin(_walk * 0.09)
	if live and state == &"windup":
		var f := Mx.ease(Mx.E.OUT_CUBIC, clampf(st / BASH_WINDUP, 0.0, 1.0))
		out = lerpf(24.0, 12.0, f)                            # hauled back and up: about to shove
		lift = 16.0 * f
		lean = -0.1 * f
		act *= Kit.crouch(f, 0.1)
	elif live and state == &"bash":
		out = 60.0                                            # fully thrust on the strike frame itself
		lean = 0.16
		act *= Kit.stretch(0.06 * Kit.spring(st, 5.0, 9.0))
	elif lowered:
		out = 44.0
		lean = 0.07
		act *= Kit.stretch(0.035 * sin(G.t * 12.0))           # he puffs
	else:
		lift = absf(step) * 2.0
	var sg := gd * out + Vector2(0.0, -4.0 - lift)
	var behind := gd.y < -0.05
	# the guarded arc on the ground: exactly the directions the shield blocks
	if live and _guarding():
		var mid := gd.angle()
		var half := deg_to_rad(FRONT_HALF_DEG)
		Ink.ring(self, Vector2.ZERO, 46.0, 3.0, Pal.COURT_MID, 1.0, mid - half, mid + half)
	if broken:
		_hanging()
	elif behind:
		_door(sg, gd, lowered)
	# two thin legs in underpants
	Kit.leg(self, Vector2(-9.0, -18.0), Vector2(-10.0 + step * 5.0, 0.0), 5.0, 1.0)
	Kit.leg(self, Vector2(10.0, -18.0), Vector2(11.0 - step * 5.0, 0.0), 5.0, 1.0)
	var reel := -5.0 if broken else 0.0
	var turned := gd.y < -0.45 and not broken                 # he guards upward: we see his back
	Kit.pic(self, A_MAN, 1 if turned else 0, 0, Vector2(reel, 0.0), act, lean * (gd.x if not broken else 0.0) + Kit.recoil(self, 0.18) + reel * 0.02, step * 0.02)
	if not turned and (broken or lowered or gd.y < 0.72 or state == &"bash"):      # (behind the closed door only his crown shows)
		if broken:
			Kit.eyes_on(self, 6.0, -73.0, 11.0, 5.2, Kit.Eye.WIDE)
		else:
			Kit.eyes_on(self, 6.0, -73.0, 11.0, 4.6, Kit.Eye.SLEEPY if lowered else Kit.Eye.BALL)
	if broken:
		return
	# his arms, to the back of the door - or hanging, when it lies on the floor
	var sh_f := Kit.on(14.0, -47.0)
	var sh_b := Kit.on(-14.0, -47.0)
	if lowered:
		var sway := 2.0 * sin(G.t * 12.0)
		Kit.curve(self, Kit.on(20.0, -46.0), Kit.on(29.0, -34.0), Kit.on(27.0, -19.0 + sway), 3.6)
		Kit.curve(self, Kit.on(-19.0, -46.0), Kit.on(-29.0, -34.0), Kit.on(-26.0, -19.0 + sway), 3.6)
	elif not behind:
		var grip := sg + Vector2(-5.0 * gd.x, -50.0)
		Kit.curve(self, sh_b, (sh_b + grip) * 0.5 + Vector2(0.0, 9.0), grip + Vector2(0.0, 9.0), 3.6)
		Kit.curve(self, sh_f, (sh_f + grip) * 0.5 + Vector2(0.0, 8.0), grip, 3.6)
	if not behind:
		_door(sg, gd, lowered)


## The door, standing with its foot on `at` and its outside toward `gd` (or lying there on its face).
func _door(at: Vector2, gd: Vector2, lowered: bool) -> void:
	if lowered:
		Kit.pic(self, A_FLAT, 0, 0, at + Vector2(0.0, 6.0), Kit.stretch(0.3 * Kit.spring(G.t - _down_until + DOWN_TIME - BASH_TIME, 5.0, 10.0)))
		return
	var live := dying_t < 0.0 and not preview
	var col := Kit.shade
	if live:
		if state == &"windup":
			col = Pal.DANGER
		elif G.t < _block_until:
			col = Kit.line
	var w := absf(gd.y)
	var side := -1.0 if gd.x < 0.0 else 1.0
	if w < 0.3:
		Kit.pic(self, A_DOOR, 2, 0, at, Vector2(side, 1.0), 0.0, 0.0, col)
	elif gd.y < 0.0:
		Kit.pic(self, A_DOOR, 3, 0, at, Vector2(side * remap(w, 0.3, 1.0, 0.6, 1.0), 0.88), 0.0, 0.0, col)
		return
	else:
		var full := w > 0.72
		Kit.pic(self, A_DOOR, 0 if full else 1, 0, at, Vector2(side * (remap(w, 0.72, 1.0, 0.84, 1.0) if full else remap(w, 0.3, 0.72, 0.8, 1.1)), 1.0), 0.0, 0.0, col)
		_peep(Kit.on(0.0, -69.0) if full else Kit.on(4.0, -68.6))
	# one crack per blocked hit: the guard is giving way
	if live and G.t - _front_hit_at <= HIT_MEMORY:
		for i in mini(_front_hits, 3):
			var x := CRACKS[i * 3] * (1.0 if w > 0.72 else (0.5 if w > 0.3 else 0.0))
			Kit.prop(self, A_CRACK, 0, 0, Kit.on(x, CRACKS[i * 3 + 1]), Vector2.from_angle(CRACKS[i * 3 + 2]), 1.0 if w > 0.3 else 0.55)


## The eye behind the peephole.
func _peep(c: Vector2) -> void:
	if Kit.solid:
		return
	if Kit.mood == Kit.CALM and not Kit.blink:
		Ink.disc(self, c + Kit.look * 3.0, 3.6, Kit.mark)
		return
	if Kit.mood == Kit.ANGRY:
		# a lid as heavy as a bolt
		Ink.disc(self, c + Vector2(Kit.look.x * 2.4, 2.6), 3.4, Kit.mark)
		Ink.stroke(self, c + Vector2(-8.0, -6.0), c + Vector2(8.0, -1.6), 6.4, Kit.mark)
		return
	var k := Kit.PIC * 7.0 / 9.9
	Brush.stamp(self, Kit.A_EYE, 3 if Kit.mood == Kit.OUCH else 2, 0, c, Vector2(k, 0.0), Vector2(0.0, k), Kit.mark)


## Guard broken: the door hangs crooked behind him, by its chain.
func _hanging() -> void:
	var swing := 0.05 * Kit.spring(BREAK_TIME - (_broken_until - G.t), 1.6, 1.4)
	var hand := Vector2(-31.0, -72.0)
	Kit.curve(self, Vector2(-16.0, -46.0), Vector2(-34.0, -48.0), hand, 3.6)
	Kit.pic(self, A_DOOR, 0, 0, Vector2(-40.0, 0.0), Vector2(0.84, 0.84), 0.0, -0.34 + swing)
	for i in 3:
		Kit.prop(self, A_CRACK, 0, 0, Kit.on(CRACKS[i * 3], CRACKS[i * 3 + 1]), Vector2.from_angle(CRACKS[i * 3 + 2]), 1.1)
	var hook := Kit.on(16.0, -88.0)
	Kit.prop(self, A_CHAIN, 0, 0, (hook + hand) * 0.5, (hand - hook).normalized(), 1.0)


func draw_glow(ci: CanvasItem) -> void:
	if dying_t >= 0.0:
		return
	if state == &"windup":
		var f := clampf(st / BASH_WINDUP, 0.0, 1.0)
		Ink.glow(ci, _guard * 12.0 + Vector2(0.0, -40.0), 50.0, Pal.a(Pal.DANGER, 0.4 * f))
	elif G.t < _block_until:
		Ink.glow(ci, _guard * 24.0 + Vector2(0.0, -40.0), 44.0, Pal.a(Pal.LIGHT, 0.5))
