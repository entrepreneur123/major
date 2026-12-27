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
			go(-v / d * move_speed() * BROKEN_BACKOFF, dt)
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
	if h.quiet():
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
# IT IS A HEAVY DOOR, and everything he does comes from that:
#   walks         hugs it and shuffles with many small steps; it rocks from corner to corner, and now and then it slips and he hitches it up
#   stands        sets it down, shifts his weight, peeps over the top edge and drops behind it again; seen from behind he scratches himself
#   blocked       the door is knocked into him and rattles, black, with a crack for every blow it took; he ducks, and comes up again slowly
#   windup        sinks, then hauls it back against his chest and leans away from it, trembling, red, the eye cross
#   bash          the whole man goes after it, arms at full stretch
#   lowered       it topples on its face and he nearly goes with it; he hangs there and puffs; at last he bends down and heaves it up
#   guard broken  it is flung behind him and hangs crooked on its chain, dragged along; he covers himself with the free arm
#   stunned       he hangs over the top edge like the washing
# What swings is a spring (_s, _sv): the states only say where it should be, a blow gives it a push. Everything below is presentation.
# The man stands in figure space (origin at the feet, +x = the way he faces, y down); the DOOR in the space of the screen, because it
# points where _guard points while he turns round behind it.

enum { OUT, LIFT, TIP, BOW, DUCK, LUNGE }     # px the door is held out · px its foot is off the floor · its lean over its foot, + = to the right (rad) ·
                                              # his lean toward it · px he sinks behind it (less than 0: up on his toes) · px his hips go after it
const FALL_T := 0.17             # the door topples in this long after the shove ...
const HEAVE := 0.3               # ... and he bends down for it this long before the guard is up again,
const HEAVE_UP := 0.13           # ... the last of it is the heave itself

var _s := PackedFloat32Array([24.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _sv := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _knob: float = 1.0           # which way round the door was last turned (it does not change hands while it is seen from the front)
var _thud: bool = false          # it has hit the floor
var _d_at: Vector2 = Vector2.ZERO    # the door just being drawn: its foot, its lean, mirrored or not
var _d_tip: float = 0.0
var _d_side: float = 1.0


func tick(dt: float) -> void:
	super.tick(dt)
	if dying_t < 0.0 and dt > 0.0:
		_act(dt)
		# he goes round with his back or his whole front to us, never edge-on: he does not get thin
		if absf(mo.face) < 0.55 and absf(_guard.y) > 0.5:
			mo.face = 0.55 if mo.face >= 0.0 else -0.55


## The walk to his post: he carries it in on his feet, like everywhere.
func on_march(_dt: float, _px: float) -> void:
	pass


## Seconds since the shove (its strike frame), since the guard broke.
func _since_bash() -> float:
	return G.t - _down_until + DOWN_TIME


func _since_break() -> float:
	return G.t - _broken_until + BREAK_TIME


## A little habit of his own: 0..1 through it, or -1. Rare, and every one of them at another time.
func _habit(every: float, sec: float, shift: float) -> float:
	var gap := every + float(seed_id % 7) * 0.4
	var u := fposmod(G.t + float(seed_id % 613) * 0.31 + shift, gap) / sec
	return u if u < 1.0 else -1.0


func _swing(i: int, to: float, k: float, c: float, dt: float) -> void:
	_sv[i] += ((to - _s[i]) * k - _sv[i] * c) * dt
	_s[i] += _sv[i] * dt


## Where everything wants to be now, and one step of the springs toward it.
func _act(dt: float) -> void:
	var gx := _guard.x
	var side := 1.0 if mo.face >= 0.0 else -1.0
	var up := 0.0                # the step he is taking: how high the foot is, and which foot
	var roll := 0.0
	if mo.air.size() == 2:
		up = mo.air[0] + mo.air[1]
		roll = (mo.air[0] - mo.air[1]) * side
	var hold := 210.0            # how stiffly he holds it
	var damp := 15.0
	# carried: hugged to the chest, he leans away from its weight; it jumps with every step and rocks from corner to corner
	var out := lerpf(25.0, 22.0, mo.gait)
	var lift := mo.gait * (2.0 + 4.0 * up)
	var tip := -0.05 * gx + roll * (0.03 + 0.045 * absf(_guard.y)) * mo.gait
	var bow := -0.09 * mo.gait - 0.02
	var duck := 2.0 * mo.gait
	var lunge := 0.0
	if G.t < _broken_until:
		var tb := _since_break()
		out = -40.0
		lift = 0.0
		tip = -0.34 * side + roll * 0.09
		bow = -0.12 if tb < 0.5 else 0.05
		duck = 2.0
		hold = 170.0
		damp = 11.0
		if tb > 0.95 and fposmod(tb - 0.95, 0.62) < 0.2 and tb < BREAK_TIME - 0.4:
			# he tugs at the chain: once, twice. It does not want to
			out = -31.0
			tip = -0.16 * side
			bow = -0.3
			lunge = 6.0
			duck = 6.0
			hold = 300.0
			damp = 17.0
		if tb > BREAK_TIME - 0.3:
			# he has had enough of this: down, and round with it
			out = -44.0
			duck = 9.0
			bow = -0.16
			if tb > BREAK_TIME - 0.15:
				out = 26.0
				lift = 15.0
				tip = 0.0
				duck = -3.0
				bow = 0.1
				hold = 420.0
				damp = 24.0
	elif stun_t > 0.0:
		var lull := sin(G.t * 3.3 + float(seed_id % 50))
		out = 20.0
		lift = 0.0
		tip = 0.08 * gx + 0.05 * lull
		bow = 0.12 + 0.05 * lull
		duck = -7.0 if _guard.y > 0.45 else 7.0
	elif state == &"windup" and _tele != null:
		var left := _tele.dur - _tele.t
		if _tele.t < 0.11:
			out = 27.0
			lift = 0.0
			bow = 0.1
			duck = 8.0
		elif left > 0.055:
			out = 5.0
			lift = 15.0
			tip = -0.17 * gx
			bow = -0.24
			duck = 5.0
			lunge = -7.0
			hold = 110.0
			damp = 13.0
		else:
			out = 34.0
			lift = 9.0
			tip = 0.05 * gx
			bow = 0.16
			duck = 2.0
			lunge = 6.0
			hold = 1100.0
			damp = 34.0
	elif G.t < _down_until:
		var td := _since_bash()
		if td < BASH_TIME:
			out = 58.0
			lift = 2.0
			tip = 0.07 * gx
			bow = 0.3
			duck = 5.0
			lunge = 13.0
		elif td < DOWN_TIME - HEAVE:
			# pulled along by it, he catches himself and stands there puffing
			out = 44.0
			lift = 0.0
			tip = 0.0
			bow = 0.34 if td < BASH_TIME + 0.12 else 0.12
			duck = 5.0
			lunge = 8.0 if td < BASH_TIME + 0.12 else 0.0
			hold = 120.0
			damp = 9.5
		else:
			out = 40.0
			lift = 0.0
			bow = 0.5
			duck = 17.0
			lunge = 9.0
			hold = 260.0
			damp = 22.0
			if td > DOWN_TIME - HEAVE_UP:
				out = 24.0
				lift = 12.0
				bow = -0.2
				duck = -2.0
				lunge = -3.0
		if not _thud and td > BASH_TIME + FALL_T:
			_thud = true
			G.fx.dust(position + _guard * 46.0 + Vector2(0.0, 8.0), 4, 90.0, _guard)
	else:
		_thud = false
		if G.t < _block_until + 0.3:
			duck = 13.0
			hold = 320.0
			damp = 19.0
		elif mo.gait > 0.5:
			# it slips through his fingers, and he hitches it up again
			var u := _habit(4.2, 0.55, 0.0)
			if u >= 0.0:
				lift = -1.0 if u < 0.45 else 15.0
				duck = 9.0 if u < 0.45 else -5.0
				hold = 90.0 if u < 0.45 else 420.0
		elif mo.gait < 0.15 and _guard.y > 0.55 and _habit(5.1, 1.15, 2.0) >= 0.0:
			duck = -15.0         # who is there?
			hold = 260.0
	if stagger_t > 0.0:
		bow += clampf(-push.x * side * (1.0 if gx * side >= 0.0 else -1.0) / 1500.0, -0.3, 0.3)
	_swing(OUT, out, hold, damp * 1.5, dt)
	_swing(LIFT, lift, hold, damp * 1.3, dt)
	_swing(TIP, tip, hold * 0.62, damp * 0.7, dt)
	_swing(BOW, bow, hold * 0.8, damp, dt)
	_swing(DUCK, duck, hold * (1.0 if duck > _s[DUCK] or hold > 230.0 else 0.35), damp * (1.1 if duck > _s[DUCK] else 0.8), dt)
	_swing(LUNGE, lunge, hold, damp * 1.4, dt)


## A blocked hit glances off the shield (`from` = direction toward the attacker).
func _fx_block(from: Vector2) -> void:
	# it is driven into him, and rattles
	_sv[OUT] -= 330.0
	_sv[TIP] += -2.6 * _guard.x + (1.7 if _front_hits % 2 == 0 else -1.7) * absf(_guard.y)
	_sv[BOW] -= 1.5
	var at := chest() + _guard * 26.0
	G.fx.sparks(at, from, 4, Pal.MID, 380.0, 0.8, 0.16, 3.0)
	G.fx.ring(at, 6.0, 26.0, 0.12, Pal.DARK, 3.0, 1.0)


## The guard shatters (4th blocked hit or a skill): the big "now hit it" moment.
func _fx_guard_break() -> void:
	var side := 1.0 if mo.face >= 0.0 else -1.0
	_s[OUT] = _guard.x * side * 20.0          # (from now on it is counted from him, not from the guard)
	_sv[OUT] = -760.0
	_sv[LIFT] = 260.0
	_sv[TIP] = -7.0 * side
	_sv[BOW] = -4.0
	_sv[DUCK] = -170.0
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
	pop_squash(0.94, 1.08)
	_sv[LIFT] = 0.0
	G.fx.ring(position, 52.0, 34.0, 0.16, Pal.DARK, 3.0)


## Bash anticipation starts: it plants its feet.
func _fx_bash_windup() -> void:
	G.fx.dust(position - _guard * 14.0, 3, 80.0, -_guard)


## The strike frame of the bash: a short, heavy shove along `_aim`.
func _fx_bash(landed: bool) -> void:
	_s[OUT] = maxf(_s[OUT], 50.0)
	_sv[OUT] = 520.0
	_s[LUNGE] = maxf(_s[LUNGE], 9.0)
	_sv[BOW] = 3.0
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
	var gd := _guard                                          # the way the door points, as seen on the screen ...
	if preview:
		gd = Vector2(0.95 * float(facing), 0.31)              # (on a card: held to the side, so that he can be seen too)
	var fw := face_w()
	var gx := gd.x * Kit.side                                 # ... and from him: is it before him or behind
	var broken := live and G.t < _broken_until
	var lowered := live and G.t < _down_until and not broken and state != &"bash"
	var behind := gd.y < -0.05
	if live and (state == &"bash" or state == &"windup" and _tele != null and _tele.dur - _tele.t < 0.06):
		Kit.free = true                                       # the shove is as fast as it is
	var out := _s[OUT] if not preview else 27.0
	var duck := _s[DUCK]
	# the guarded arc on the ground: exactly the directions the shield blocks
	if live and _guarding():
		var mid := gd.angle()
		var half := deg_to_rad(FRONT_HALF_DEG)
		_on_screen(true)
		Ink.ring(self, Vector2.ZERO, 46.0, 3.0, Pal.COURT_MID, 1.0, mid - half, mid + half)
		_on_screen(false)
	# where the door is
	var hang := 0.0
	if broken:
		_d_at = Vector2(out * Kit.side, -maxf(_s[LIFT], 0.0))
		_d_side = Kit.side
		hang = clampf((24.0 - out) / 64.0, 0.0, 1.0)
	else:
		_d_at = gd * out + Vector2(0.0, -maxf(_s[LIFT], -1.0) - absf(_s[TIP]) * 20.0 * absf(gd.y))
		if absf(gd.y) < 0.72 or preview:
			_knob = -1.0 if gd.x < 0.0 else 1.0
		_d_side = _knob
	_d_tip = _s[TIP] if not preview else 0.0
	if live and state == &"windup" and _tele != null:
		# (it trembles in his hands, more and more)
		var strain := smoothstep(0.35, 0.95, _tele.t / _tele.dur)
		_d_at.x += sin(G.t * 88.0) * 1.3 * strain
		_d_tip += sin(G.t * 71.0) * 0.012 * strain
	if broken and out < 6.0:
		_hanging(hang)
	elif behind:
		_on_screen(true)
		_door(gd, lowered)
		_on_screen(false)
	# two thin legs in underpants; the hips are where the body is, the feet stand on the floor
	var sp := mo.vel.length() if not preview else 0.0
	var stride := 19.0 + clampf((sp - 80.0) * 0.12, 0.0, 14.0)
	var f0 := Kit.foot(0, 2, 21.0, stride, 5.0)
	var f1 := Kit.foot(1, 2, 21.0, stride, 5.0)
	f0.y = minf(f0.y, 17.0)                                   # (setting off upward a foot stays behind: not longer than a leg)
	f1.y = minf(f1.y, 17.0)
	var st_ep := Kit.gait(2.4, 0.045)
	var puff := 0.0
	if lowered and _since_bash() > BASH_TIME + 0.2:
		# breath: in fast, out slowly
		var u := fposmod((_since_bash() - 0.3) * 2.3, 1.0)
		puff = sin(minf(u / 0.32, 1.0) * PI * 0.5) - smoothstep(0.32, 1.0, u)
	var shake := 0.0
	if live and state == &"windup" and _tele != null:
		shake = sin(G.t * 88.0) * 1.3 * smoothstep(0.35, 0.95, _tele.t / _tele.dur)
	elif broken and _since_break() > 0.6:
		shake = sin(G.t * 70.0) * 0.8 * smoothstep(0.35, 0.8, sin(G.t * 2.1 + float(seed_id % 40)))      # it is cold without it
	var hip := Vector2(_s[LUNGE] * gx + shake, minf(duck, 0.0) * 0.75 + _s[LUNGE] * maxf(gd.y, 0.0) * 0.4)
	if preview:
		hip = Vector2.ZERO
	Kit.leg(self, Vector2(-8.5, -18.0 + maxf(duck, 0.0) * 0.3) + hip, f0, 5.0, 1.0 + maxf(duck, 0.0) * 0.25)
	Kit.leg(self, Vector2(9.5, -18.0 + maxf(duck, 0.0) * 0.3) + hip, f1, 5.0, 1.0 + maxf(duck, 0.0) * 0.25)
	var low := maxf(duck, 0.0) * 0.017
	var act := Kit.breathe(0.015, 2.2) * Vector2(1.0 + low * 0.8, 1.0 - low) * Kit.stretch(0.085 * puff - minf(duck, 0.0) * 0.004)
	var turned := gd.y < -0.45 and not broken                 # he guards upward: we see his back
	var shift := 0.0                                          # standing, he rests on one leg, then on the other
	if live and not broken and not lowered:
		shift = 0.03 * (1.0 - mo.gait) * clampf(sin(G.t * 0.9 + Kit.phase * 3.0) * 4.0, -1.0, 1.0)
	var lean := _s[BOW] * (gx if not broken else -1.0) if live else 0.0
	Kit.pic(self, A_MAN, 1 if turned else 0, 0, hip - Vector2(0.0, st_ep.x), act, lean, st_ep.y + shift)
	var out_there := duck < -5.0 and gd.y >= 0.45             # his face is over the top edge of it
	if not turned and (broken or lowered or gd.y < 0.72 or state == &"bash" or out_there):      # (behind the closed door only his crown shows)
		if broken:
			Kit.eyes_on(self, 6.0, -73.0, 11.0, 5.2, Kit.Eye.WIDE)
		else:
			Kit.eyes_on(self, 6.0, -73.0, 11.0, 4.6, Kit.Eye.SLEEPY if lowered else Kit.Eye.BALL)
	# his arms: round the door, or hanging when it lies on the floor
	if broken:
		# (the free one covers what there is to cover)
		var q := sin(G.t * 9.0) * 1.2
		Kit.curve(self, Kit.on(17.0, -47.0), Kit.on(33.0, -33.0 + q), Kit.on(6.0, -21.0 + q), 3.6)
		if out >= 6.0:
			_on_screen(true)
			_door(Vector2(Kit.side, 0.05), false)
			_on_screen(false)
		return
	var grab := lowered and _since_bash() > DOWN_TIME - HEAVE + 0.06
	if lowered and not grab:
		var sway := 3.0 * puff + 26.0 * (_s[BOW] - 0.12)
		Kit.curve(self, Kit.on(20.0, -46.0), Kit.on(29.0, -34.0), Kit.on(27.0 + sway, -19.0 + 2.0 * puff), 3.6)
		Kit.curve(self, Kit.on(-19.0, -46.0), Kit.on(-29.0, -34.0), Kit.on(-26.0 + sway, -19.0 + 2.0 * puff), 3.6)
	elif not behind or grab:
		var sh_f := Kit.on(14.0, -47.0)
		var sh_b := Kit.on(-14.0, -47.0)
		var fall := _fallen()
		var grip := _at_door(-5.0 * absf(gd.x), -50.0, fw)
		var apart := 0.0
		if fall >= 0.3:
			grip = _lying(gd) + Vector2(-20.0 * gd.x, -16.0 - 40.0 * (1.0 - fall))      # by its near edge
			grip.x /= fw
			apart = 9.0
		var slack := 9.0 * (1.0 - clampf((sh_f.distance_to(grip) - 18.0) / 26.0, 0.0, 0.8))
		Kit.curve(self, sh_b, (sh_b + grip) * 0.5 + Vector2(-apart, slack), grip + Vector2(-apart, 9.0 - apart), 3.6)
		Kit.curve(self, sh_f, (sh_f + grip) * 0.5 + Vector2(apart, slack), grip + Vector2(apart, 0.0), 3.6)
	elif turned and mo.gait < 0.15 and live:
		var u := _habit(5.7, 1.1, 1.0)
		if u >= 0.0:
			# nobody is looking
			var there := sin(clampf(minf(u, 1.0 - u) * 5.0, 0.0, 1.0) * PI * 0.5)
			var rub := sin(u * 38.0) * 2.4 * there
			Kit.curve(self, Kit.on(17.0, -46.0), Kit.on(17.0 + 17.0 * there, -34.0), Kit.on(18.0 - 6.0 * there, -34.0 + 13.0 * there + rub), 3.6)
	if not behind:
		_on_screen(true)
		_door(gd, lowered)
		if live and stun_t > 0.0 and gd.y > 0.45 and not Kit.solid:
			# he hangs over it: his arms on this side of it
			for x: float in [-11.0, 11.0]:
				var top := Kit.on(x, -92.0)
				Kit.curve(self, top + Vector2(0.0, -2.0), top + Vector2(x * 0.25, 7.0), top + Vector2(x * 0.1 - 20.0 * _d_tip, 19.0), 3.8)
		_on_screen(false)


## The door is drawn as the screen sees it (not mirrored, not narrowed with him while he turns); then back to the man.
func _on_screen(yes: bool) -> void:
	draw_set_transform(draw_at, 0.0, Vector2(draw_scale if yes else face_w() * draw_scale, draw_scale))


## The point (x, y) of the door, x toward its front edge, from him.
func _at_door(x: float, y: float, fw: float) -> Vector2:
	var p := _d_at + Vector2(x * _d_side, y).rotated(_d_tip)
	return Vector2(p.x / fw, p.y)


## 0 = it stands … 1 = it lies on its face. It topples faster and faster; he heaves it up at one go.
func _fallen() -> float:
	if preview or dying_t >= 0.0 or G.t >= _down_until or G.t < _broken_until or state == &"bash":
		return 0.0
	var td := _since_bash()
	var u := clampf((td - BASH_TIME) / FALL_T, 0.0, 1.0)
	return minf(u * u, 1.0 - smoothstep(0.0, 1.0, (td - DOWN_TIME + HEAVE_UP) / HEAVE_UP))


## Where it lies then.
static func _lying(gd: Vector2) -> Vector2:
	return gd * (44.0 - 8.0 * maxf(gd.y, 0.0)) + Vector2(0.0, 6.0)


## The door, standing with its foot on _d_at and its outside toward `gd` (or on its way to the floor, or lying there on its face).
func _door(gd: Vector2, lowered: bool) -> void:
	Kit.free = true                      # (its springs do the easing)
	_door_as(gd, _fallen() if lowered else 0.0)
	Kit.free = false


func _door_as(gd: Vector2, fall: float) -> void:
	# (wood does not breathe with him)
	var stiff := Vector2.ONE.lerp(Kit.sq, 0.4) / Kit.sq
	var lean := -Kit.tilt
	var flat := _lying(gd)
	if fall >= 0.96:
		var t := _since_bash() - BASH_TIME - FALL_T
		var hop := 9.0 * absf(sin(clampf(t / 0.16, 0.0, 1.0) * PI)) + 2.0 * absf(sin(clampf((t - 0.16) / 0.09, 0.0, 1.0) * PI))
		Kit.pic(self, A_FLAT, 0, 0, flat - Vector2(0.0, hop), stiff * Kit.stretch(-0.16 * Kit.spring(t, 6.0, 14.0)), lean, 0.012 * hop * _d_side)
		return
	var live := dying_t < 0.0 and not preview
	var col := Kit.shade
	if live:
		if state == &"windup":
			col = Pal.DANGER
		elif G.t < _block_until:
			col = Kit.line
	var w := absf(gd.y)
	var at := _d_at
	var tip := _d_tip
	var tall := 1.0
	if fall > 0.0:
		if w < 0.72:
			tip += fall * 1.5 * _d_side
			at = at.lerp(flat - Vector2(33.0 * _d_side, 0.0), fall)
			tall = lerpf(1.0, 0.74, fall)
		else:
			at = at.lerp(flat + Vector2(0.0, 6.0), fall)
			tall = cos(fall * 1.25)
	# coming at us it grows
	var near := 1.0 + clampf((_s[OUT] - 24.0) * 0.0028, -0.05, 0.12) * gd.y if live else 1.0
	stiff *= near
	if w < 0.22:
		Kit.pic(self, A_DOOR, 2, 0, at, stiff * Vector2(_d_side * (1.0 + w * 1.4), tall), lean, tip, col)
	elif gd.y < 0.0:
		Kit.pic(self, A_DOOR, 3, 0, at, stiff * Vector2(_d_side * remap(w, 0.22, 1.0, 0.52, 1.0), 0.88 * tall), lean, tip, col)
		return
	else:
		var full := w > 0.72
		Kit.pic(self, A_DOOR, 0 if full else 1, 0, at, stiff * Vector2(_d_side * (remap(w, 0.72, 1.0, 0.84, 1.0) if full else remap(w, 0.22, 0.72, 0.68, 1.15)), tall), lean, tip, col)
		if fall < 0.4:
			_peep(Kit.on(0.0, -69.0) if full else Kit.on(4.0, -68.6))
	# one crack per blocked hit: the guard is giving way
	if live and G.t - _front_hit_at <= HIT_MEMORY:
		for i in mini(_front_hits, 3):
			var x := CRACKS[i * 3] * (1.0 if w > 0.72 else (0.5 if w > 0.22 else 0.0))
			Kit.prop(self, A_CRACK, 0, 0, Kit.on(x, CRACKS[i * 3 + 1]), Vector2.from_angle(CRACKS[i * 3 + 2] + tip), 1.0 if w > 0.22 else 0.55)


## The eye behind the peephole.
func _peep(c: Vector2) -> void:
	if Kit.solid or stun_t > 0.0 or _s[DUCK] < -5.0 and not preview:
		return                           # (nobody behind it: he hangs over the top, he looks over the top)
	var look := Vector2(Kit.look.x * Kit.side, Kit.look.y)
	if Kit.mood == Kit.CALM and not Kit.blink:
		Ink.disc(self, c + look * 3.0, 3.6, Kit.mark)
		return
	if Kit.mood == Kit.ANGRY:
		# a lid as heavy as a bolt
		Ink.disc(self, c + Vector2(look.x * 2.4, 2.6), 3.4, Kit.mark)
		Ink.stroke(self, c + Vector2(-8.0, -6.0), c + Vector2(8.0, -1.6), 6.4, Kit.mark)
		return
	var k := Kit.PIC * 7.0 / 9.9
	Brush.stamp(self, Kit.A_EYE, 3 if Kit.mood == Kit.OUCH else 2, 0, c, Vector2(k, 0.0), Vector2(0.0, k), Kit.mark)


## Guard broken: the door hangs crooked behind him, by its chain. `k` = how far it has got there.
func _hanging(k: float) -> void:
	var fw := face_w()
	_on_screen(true)
	Kit.free = true
	var size := lerpf(1.0, 0.84, k)
	Kit.pic(self, A_DOOR, 0, 0, _d_at, Vector2(size * _d_side, size), -Kit.tilt, _d_tip)
	for i in 3:
		Kit.prop(self, A_CRACK, 0, 0, Kit.on(CRACKS[i * 3], CRACKS[i * 3 + 1]), Vector2.from_angle(CRACKS[i * 3 + 2] + _d_tip), 1.1)
	var hook := Kit.on(16.0, -88.0)
	# his hand holds the other end of the chain: it is where he is, and the door swings under it
	var hand := Vector2(-31.0 * Kit.side, -72.0 + _s[DUCK] * 0.5)
	hand = hand.lerp(hook, 0.12) if hook.distance_to(hand) < 26.0 else hook + (hand - hook).limit_length(26.0)
	Kit.prop(self, A_CHAIN, 0, 0, (hook + hand) * 0.5, (hand - hook).normalized(), 1.0)
	Kit.free = false
	_on_screen(false)
	hand.x /= fw
	Kit.curve(self, Vector2(-16.0, -46.0 + maxf(_s[DUCK], 0.0) * 0.5), Vector2(-34.0, -48.0), hand, 3.6)


func draw_glow(ci: CanvasItem) -> void:
	if dying_t >= 0.0:
		return
	if state == &"windup":
		var f := clampf(st / wind_of(BASH_WINDUP), 0.0, 1.0)
		Ink.glow(ci, _guard * 12.0 + Vector2(0.0, -40.0), 50.0, Pal.a(Pal.DANGER, 0.4 * f))
	elif G.t < _block_until:
		Ink.glow(ci, _guard * 24.0 + Vector2(0.0, -40.0), 44.0, Pal.a(Pal.LIGHT, 0.5))


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_guard", &"_front_hits", &"_shield_up"]
const KEPT_T: Array[StringName] = [&"_front_hit_at", &"_down_until", &"_broken_until", &"_block_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"bash"])
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
