extends Enemy
## 칠전팔기 (roly) — a roly-poly toy, all its weight in its bottom, that takes being knocked down personally. Skill tested:
## finish what lies on the ground.
## Loop: it never walks. It ROCKS towards the hero, a roll to the left, a roll to the right, turning its face about as it goes,
## to a place beside him, or beside where it can head him off when he runs (Enemy.way_in, Enemy.mark) → leans far BACK for 0.75 s while a circle fills in front of it → its whole body comes down flat →
## it lies on its face, then swings up and has to swing itself out: 1.1 s in all (the punish window) → 1.6 s cooldown.
## THE SECOND LIFE: the first time its health is gone it does not die. It falls over and lies there rocking for 1.6 s with
## SLIVER of its health, wider and wider: strike it now and it is over. Else it stands up again with UP_HP of its health, once,
## and from then on it is cross: quicker, a shorter lean.
## How the life is kept honest: apply_hit() cuts the blow that would kill it down to what leaves the sliver, so for the rest of
## the game that blow was a hit and not a kill (no kill event, no loot, no combo mark, no finisher); the bar shows the sliver, and
## fills while it stands up. The next blow kills it like anybody else, once. What kills OUTRIGHT (an execution, the director clearing
## the floor) goes straight to die() and is final: an executioner does not wait until he is asked twice.
## The life stays used when the player leaves and comes back (keep).

const HIT_R := 50.0
const HIT_AT := 56.0             # the circle's middle is this far in front of its foot
const LURCH := 26.0              # px the foot goes along as it comes down
const WINDUP := 0.75
const WINDUP_CROSS := 0.6
const FALL_T := 0.12             # the last part of the wind-up: it comes down in this long
const TILT_MAX := 0.75           # radians up or down from level the slam may point: it falls to the side, it is a side view
const BESIDE := 66.0             # the place it wants: this far to one side of him
const FLAT_T := 0.34
const SWING_T := 0.76
const COOLDOWN := 1.6            # x Tune.tempo
const COOLDOWN_CROSS := 0.9
const ROCK := 7.6                # radians a second of its rocking
const SLIVER := 0.05             # share of its health left when it falls the first time
const UP_HP := 0.45
const DOWN_T := 1.6
const TOPPLE_T := 0.14           # of which this much is the falling over
const UP_T := 0.4
const DIZZY := -1.62             # the angle it lies at (radians, towards its back)

var _cd_until: float = 0.0
var _side: float = 1.0           # which side of the hero it makes for
var _rock: float = 0.0           # phase of its rocking
var _sway: float = 0.0           # 0..1 how much it rocks right now
var _aim: Vector2 = Vector2.RIGHT
var _foot: Vector2 = Vector2.ZERO
var _used: bool = false          # it has had its second life
var _lie: float = 1.0            # which way it fell (figure space, +1 on its back)
var _twirl: float = -9.0         # when it last began to turn right round
var _last_foot: float = 1.0
# looks only, all in the angles and px of the SCREEN (+ = to the right), whichever way it faces:
var _rot: float = 0.0            # how far it is tipped in the last picture, how fast it is tipping, and how far it was before this state
var _rv: float = 0.0
var _rot0: float = 0.0
var _w: float = 0.0              # the toy as a pendulum: what every knock, stop and landing leaves in it, swinging out
var _wv: float = 0.0
var _yaw: float = 0.0            # how far it is turned about itself (its face is at the sine of it), and how fast
var _yv: float = 0.0
var _hair: float = 0.0           # the hair on its head: -1 blown to the left ... 1 to the right
var _hv: float = 0.0
var _seen: float = -9.0          # when it was last drawn, where it stood then and in which state
var _seen_at: Vector2 = Vector2.ZERO
var _was: StringName = &""
var _slip: Vector2 = Vector2.ZERO    # how far the picture stays behind while its bottom stands on the floor
var _hop: float = 0.0            # how high it is just now, between one side and the other
var _went: float = 0.0           # how much it is under way
var _sore: float = -9.0          # when it was last struck: it takes that personally


func setup() -> void:
	radius = 25.0
	body_h = 72.0
	_side = 1.0 if seed_id % 2 == 0 else -1.0
	_rock = float(seed_id % 628) * 0.01
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.4 + float(seed_id % 7) * 0.08


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_rock(dt)
		&"windup":
			if telegraphs.is_empty():
				release_token()              # the warning was taken away: stand down
				set_state(&"idle")
				return
			var t := telegraphs[0]
			var u := clampf((t.t - (t.dur - FALL_T)) / FALL_T, 0.0, 1.0)
			position = Mx.clamp_to_rect(_foot + _aim * LURCH * u * u, Cfg.ARENA, Cfg.ARENA_PAD)
		&"flat":
			if st >= FLAT_T:
				set_state(&"swing")
		&"swing":
			if st >= SWING_T:
				no_flinch = is_champ
				_cd_until = G.t + tempo(COOLDOWN_CROSS if _used else COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
				_rock = 0.0
				_sway = 0.0
				set_state(&"idle")
		&"down":
			if st >= DOWN_T:
				_rot0 = _rot
				set_state(&"up")
				Sfx.play(&"enemy_leap", 0.6, 0.8)
		&"up":
			# what the bar shows is what it has: it fills as the toy comes up
			hp = maxf(hp, max_hp * lerpf(SLIVER, UP_HP, clampf(st / UP_T, 0.0, 1.0)))
			hp_bar_until = maxf(hp_bar_until, G.t + 2.5)
			if st >= UP_T:
				no_flinch = is_champ
				_cd_until = G.t + 0.35
				_rock = 0.0
				_sway = 1.0
				set_state(&"idle")


func _think_rock(dt: float) -> void:
	var v := to_player()
	face_player()
	if G.t >= _cd_until and not world.player.dead:
		var at := mark(wind_of(_windup())) - position
		_aim = _slam_dir(at)
		# the slam has to land on him, not just near him
		if at.distance_to(_aim * HIT_AT) <= HIT_R * 0.72 and want_token():
			_start()
			return
	# to its place beside him; it changes sides when the other one is nearer by far
	var pp := way_in(HIT_AT)
	if absf(v.x) > 40.0:
		_side = -signf(v.x)
	var goal := pp + Vector2(_side * BESIDE, 0.0)
	if goal.x < Cfg.ARENA.position.x + Cfg.ARENA_PAD or goal.x > Cfg.ARENA.end.x - Cfg.ARENA_PAD:
		_side = -_side                       # the wall is there
		goal.x = pp.x + _side * BESIDE
	var way := goal - position
	var far := way.length()
	var there := far < 16.0
	_sway = move_toward(_sway, 0.45 if there else 1.0, dt * 4.0)
	var quick := 1.3 if _used else 1.0
	_rock += ROCK * quick * dt
	var c := cos(_rock)
	if there:
		intent = &"flank"
		if G.t > _twirl + 1.5 + float(seed_id % 5) * 0.2:
			_twirl = G.t                     # nothing to do: it turns right round on the spot
	else:
		intent = &"close"
		# it only gets anywhere while it rolls over: a push with every swing, a little to that side
		var push_k := absf(c)
		var step := way / far * (0.45 + 0.85 * push_k) + Vector2(c * 0.4, 0.0)
		position += step * minf(move_speed() * quick * dt, far)
	if signf(c) != _last_foot:
		_last_foot = signf(c)            # it comes down at the end of a swing
		if world.on_screen(position, -40.0):
			Sfx.play(&"jump_land", 0.1, 1.5)
	separate(dt)


## It can only come down to its side (we look at it from the side), a little up or down at most.
func _slam_dir(v: Vector2) -> Vector2:
	var sx := signf(v.x) if absf(v.x) > 2.0 else float(facing)
	var a := clampf(atan2(v.y, maxf(absf(v.x), 1.0)), -TILT_MAX, TILT_MAX)
	return Vector2(cos(a) * sx, sin(a))


func _windup() -> float:
	return WINDUP_CROSS if _used else WINDUP


func _start() -> void:
	facing = 1 if _aim.x > 0.0 else -1
	_foot = position
	warn_circle(position + _aim * HIT_AT, HIT_R, _windup(), dmg, {"then": _landed, "knock": 60.0})
	_rot0 = _rot
	set_state(&"windup")


func plan(c: Telegraph) -> bool:
	c.pos = position + _aim * HIT_AT
	c.r = HIT_R
	c.dur = _windup() * windup_mul()
	return true


## The circle goes off: it is down (hit or miss).
func _landed(_hit: bool) -> void:
	if dead or state != &"windup":
		return
	release_token()
	no_flinch = true                 # flat on its face, or swinging: no blow stands it up any sooner
	set_state(&"flat")
	pop_squash(0.76, 1.24)           # (its own height lies along the floor now)
	var at := _foot + _aim * HIT_AT
	G.fx.foe_dust(at, 6, 150.0)
	G.fx.ring(at, 12.0, HIT_R + 6.0, 0.18, Pal.ENEMY, 4.0)
	G.fx.shake(0.14)
	Sfx.play(&"jump_land", 0.8, 0.7)


# --- the second life ----------------------------------------------------------------------------------------------

## The blow that would be its first death is cut down to what leaves it the sliver, before anything is made of it (the 강철
## plating and the banner still take their share off afterwards: that is reckoned with here).
func apply_hit(h: Hit) -> void:
	if _used or dead:
		super.apply_hit(h)
		return
	var k := 1.0
	if h.src != &"dot" and not h.settled:
		if plating > 0:
			k *= 0.6
		if banner_buffed():
			k *= 0.8
	var last := h.amount * k >= hp
	if last:
		h.amount = maxf(hp - max_hp * SLIVER, minf(1.0, hp * 0.5)) / k
	super.apply_hit(h)
	if last and not dead:
		_topple(h)


func _topple(h: Hit) -> void:
	_used = true
	hp = max_hp * SLIVER
	hp_bar_until = G.t + DOWN_T + 3.0
	if token:
		world.token_wasted(self)
	cancel_telegraphs()
	release_token()
	no_flinch = true                 # struck again it is done for; nothing sets it on its feet before its time
	var d := h.dir if h.dir != Vector2.ZERO else position - h.origin
	_lie = -signf(d.x) * float(facing) if absf(d.x) > 0.1 else 1.0        # it falls the way the blow went
	z = 0.0
	vz = 0.0
	_rot0 = _rot
	set_state(&"down")
	after(TOPPLE_T, _fx_topple)      # (an execution on the same blow: it is dead by then and nothing is shown)


func _fx_topple() -> void:
	pop_squash(0.8, 1.2)
	G.fx.foe_dust(position, 6, 140.0)
	G.fx.shake(0.12)
	Sfx.play(&"shield_break", 0.45, 1.3)


## What a stun does not put it back on its feet from: that is time won by the hero, not by the toy.
func _off_its_feet() -> bool:
	return state == &"down" or state == &"up" or state == &"flat" or state == &"swing"


func stun(sec: float) -> void:
	var was := state
	var t := st
	var held := _off_its_feet() and not is_boss
	super.stun(sec)
	if held:
		set_state(&"down" if was == &"up" else was)
		st = DOWN_T if was == &"up" else t


func stare(sec: float) -> void:
	if not _off_its_feet():
		super.stare(sec)


func on_march(_dt: float, px: float) -> void:
	_rock += px * 0.06
	_sway = 1.0


# ======== LOOK ========
# The body is one drawing that turns about the middle of its round bottom (_roll: the bottom rolls, it never slides and never
# leaves the floor). It is as round as it looks, so it is never mirrored: turned about itself (_yaw) its face and its buttons go round
# it and are gone while it looks the other way. Nothing here follows the hero with its eyes: the face is PAINTED on.
# It is a PENDULUM (_w): a knock, a landing, the end of a walk set it swinging, at its one own pace (ROCK), and that dies away by itself.
#   idle     under way: like a toy walked across a table by a child, over to one side, a hop, over to the other. There: it swings out,
#            stands still, gives itself a push now and then; now and then it turns right round
#   windup   a nod, then back, further back, and trembling on the edge; the last FALL_T it comes down on its face
#   flat     its head comes off the floor once more
#   swing    up, slowly at first, and over, and back, less every time
#   down     on its side with crosses for eyes. Nothing. Then its head comes up a little; then a lot; then it gathers itself
#   up       thrown upright, past it, and cross for good

static var A_BODY := Brush.art(&"foes", &"roly")
static var A_FACE := Brush.art(&"foes", &"roly_face")

const ROUND := 24.0              # the round of its bottom, px
const TIP := 0.34                # radians it goes over to each side when it is under way
const HOP := 9.0                 # px it leaves the floor in between
const CALM := 1.25               # how fast its swinging dies away (a share per second)
const HAIR: PackedInt32Array = [4, 3, 0, 5, 6]


## It has no left and no right, so it is never mirrored: turning is its face going round (_yaw).
func tick(dt: float) -> void:
	super.tick(dt)
	mo.face = 1.0


## The world puts its flat mark on the floor under a hop.
func air_h() -> float:
	return maxf(z, _hop)


func _fx_land() -> void:
	super._fx_land()
	_wv += 3.4 if seed_id % 2 == 0 else -3.4


func draw_body() -> void:
	Kit.begin(self)
	if preview or dying_t >= 0.0:
		var t := sin(Kit.t * 3.0 + Kit.phase)
		_show(t * 0.12 if preview else _rot, 0.42 + 0.2 * sin(Kit.t * 3.0 + Kit.phase - 0.7) if preview else _yaw, Vector2.ZERO, Vector2.ONE, 0.0,
				3 if dying_t >= 0.0 else (1 if _used else 0))
		return
	var dt := minf(G.t - _seen, 0.05)
	var now := G.t
	var fresh := now - _seen > 0.25
	_seen = now
	var twirling := now - _twirl < 0.7
	var way := float(facing)
	var act := Vector2.ONE
	var up := 0.0                        # px off the floor
	var yaw := 0.42 * way                # where it wants to look
	var f := 1 if _used or Kit.mood == Kit.ANGRY or now - _sore < 1.1 else 0
	if fresh:
		_was = state
		_seen_at = position
		_yaw = yaw
		_yv = 0.0
	if just_struck():
		_sore = G.t
		if state != &"down":
			# over with the blow, and back, and over
			var k := hurt_dir.x if absf(hurt_dir.x) > 0.3 else (0.45 if _w >= 0.0 else -0.45)
			_wv = clampf(_wv + k * (4.2 if state == &"idle" else 1.6), -5.0, 5.0)
	if dt > 0.0:
		var p := ROCK * (1.3 if _used else 1.0)
		_wv -= (p * p * _w + 2.0 * CALM * _wv) * dt
		_w = clampf(_w + _wv * dt, -0.7, 0.7)
	var rot := 0.0
	var plant := false                   # its bottom stands on the floor just now and does not slide
	if state == &"idle" and _was != &"idle" and not fresh:
		_w = _rot                        # what was left of the swing goes on
		_wv = clampf(_rv, -4.0, 4.0)
	_was = state
	match state:
		&"windup":
			var w := _windup() * windup_mul()
			var fall := w - FALL_T
			var go := clampf((st - fall) / FALL_T, 0.0, 1.0)
			# a nod, back in one swing and a little too far, then further, a hair at a time, all of it trembling
			var b := maxf(st - 0.05, 0.0)
			var a := 1.0 - exp(-8.0 * b) * (cos(12.5 * b) + 0.64 * sin(12.5 * b))
			var over := clampf((st - 0.33) / (fall - 0.33), 0.0, 1.0)
			var tense := over * clampf((fall - st) / 0.05, 0.0, 1.0)
			var back := 0.1 * sin(minf(st / 0.05, 1.0) * PI * 0.5) * maxf(1.0 - a, 0.0) - 0.92 * a - 0.25 * over * over
			back += (sin(st * 58.0) * 0.055 + sin(st * 17.0) * 0.05) * tense
			rot = lerpf(back * way + _rot0 * exp(-12.0 * st), _down_angle() * way, go * go)
			act = Kit.stretch(0.07 * a - 0.09 * over + 0.12 * go)
			yaw = way * lerpf(0.5, 1.05, go)
			Kit.free = go > 0.0          # it comes down as fast as it does: it is there when the circle goes off
		&"flat":
			# its head jumps off the floor once, not far
			rot = (_down_angle() - 0.34 * exp(-7.5 * st) * absf(sin(st * 13.0))) * way
			f = 3
			yaw = 1.05 * way
		&"swing":
			# it has to get its weight going first: slow, then up and over
			var s := st * st / (st + 0.09)
			rot = _down_angle() * exp(-3.3 * s) * cos(TAU * 1.72 * s) * way
			yaw = way * (0.45 + 0.6 * exp(-5.0 * st))
			f = 0 if st > 0.45 and not _used else 3
		&"down":
			rot = _lying() * way
			f = 2 if st < DOWN_T * 0.62 or stun_t > 0.0 else 3
			yaw = 0.3 * way
		&"up":
			var q := clampf(st / UP_T, 0.0, 1.0)
			rot = _rot0 * exp(-3.4 * q) * cos(q * 8.6)
			act = Kit.stretch(0.24 * sin(clampf(q * 2.4, 0.0, 1.0) * PI) - 0.13 * sin(clampf(q * 3.4 - 1.5, 0.0, 1.0) * PI))
			up = 13.0 * sin(clampf(q * 2.0, 0.0, 1.0) * PI)
			f = 1
		_:
			var going := mo.gait if stun_t <= 0.0 else 0.0
			if _went > 0.5 and going <= 0.5:
				_wv += cos(_rock) * TIP * ROCK * 0.7          # it stops: the swing it had goes on in it
			_went = going
			var a := TIP * maxf(_sway, 0.6) * going
			var c := cos(_rock)
			var x := sin(_rock)
			rot = (1.25 * x - 0.25 * x * x * x) * a       # (it stays over there for a moment)
			up = HOP * maxf(0.0, (c * c - 0.3) / 0.7) * going
			plant = up <= 0.0
			var tall := 0.05 * up / HOP - 0.1 * going * maxf(0.0, 1.0 - c * c / 0.3)
			act = Vector2(1.0 - tall * 0.8, 1.0 + tall)
			yaw += sin(_rock - 0.7) * 0.42 * going
			if going < 0.2 and stun_t <= 0.0 and stagger_t <= 0.0:
				_stand()
			if twirling:
				# a turn right round: a little the other way first, then it goes, too far, and back
				var q := (now - _twirl) / 0.7
				yaw += _round(q) * TAU * way
				up = maxf(up, 6.0 * sin(clampf((q - 0.25) / 0.45, 0.0, 1.0) * PI))
			if stun_t > 0.0:
				# out of its wits: its head goes round and its face after it
				rot += 0.2 * sin(now * 7.4)
				yaw = 0.95 * sin(now * 7.4 - 1.2)
	if Kit.mood == Kit.SHUT:
		f = 2
	elif Kit.mood == Kit.OUCH and state != &"down":
		f = 3
	rot += _w * (1.0 if state == &"idle" else 0.4)
	# its face goes where it wants to look like something heavy on a pin: late, a little too far, back
	if twirling:
		_yaw = yaw                       # (the turn right round has its own way of starting and stopping)
		_yv = 0.0
	else:
		yaw += TAU * roundf((_yaw - yaw) / TAU)
		_yv += ((yaw - _yaw) * 210.0 - _yv * 17.0) * dt
		_yaw += _yv * dt
	if dt > 0.0:
		_rv = (rot - _rot) / dt if not fresh else 0.0
	_rot = rot
	# its bottom stands on the floor until it leaves it: what the body has gone meanwhile it makes good in the air
	var gone := position - _seen_at
	_seen_at = position
	if plant and gone.length_squared() < 100.0:
		_slip = (_slip - gone).limit_length(9.0)
	else:
		_slip *= exp(-14.0 * dt)
	_hop = up
	# the hair is dragged behind its head and whips over when that stops
	_hv += ((clampf(-_rv * 0.32, -1.3, 1.3) - _hair) * 320.0 - _hv * 11.0) * dt
	_hair += _hv * dt
	_show(rot, _yaw, _slip / draw_scale - Vector2(0.0, up), act, clampf(-_rv * 0.012, -0.07, 0.07) - Kit.tilt, f)


## Standing with nothing to do it stands still; every few seconds, each by its own clock, it gives itself a push.
func _stand() -> void:
	var every := 2.6 + float(seed_id % 11) * 0.23
	if fposmod(G.t + Kit.phase * 2.0, every) < 0.05 and absf(_wv) < 0.6:
		_wv += 1.7 if int((G.t + Kit.phase * 2.0) / every) % 2 == 0 else -2.0


## 0 ... 1 for a turn right round: back a little, round, past it, back.
func _round(q: float) -> float:
	var x := clampf(q, 0.0, 1.0)
	const S := 1.9
	if x < 0.5:
		return 0.5 * (4.0 * x * x * ((S + 1.0) * 2.0 * x - S))
	x = 2.0 * x - 2.0
	return 0.5 * (x * x * ((S * 0.5 + 1.0) * x + S * 0.5) + 2.0)


## How it lies there (figure space): it hits the floor and jumps once, lies still, then its head comes up, a little, then a lot, and goes
## down again to gather itself. The last one ends just as it stands up.
func _lying() -> float:
	var u := clampf(st / TOPPLE_T, 0.0, 1.0)
	var lie := _lie * DIZZY
	var r := lerpf(_rot0 * float(facing), lie, u * u)
	if u < 1.0:
		return r
	var s := st - TOPPLE_T
	r -= signf(lie) * 0.3 * exp(-7.0 * s) * absf(sin(s * 12.0))
	if stun_t > 0.0:
		return r
	var left := minf(st - DOWN_T, 0.0)
	var wide := 0.92 * pow(clampf((st - 0.3) / (DOWN_T - 0.55), 0.0, 1.0), 1.7)
	return r - signf(lie) * wide * (0.5 - 0.5 * cos(left * TAU * 1.72)) + signf(lie) * 0.1 * smoothstep(-0.12, 0.0, left)


## One picture: tipped by `rot`, turned about itself by `turn`, `off` from where it stands.
func _show(rot: float, turn: float, off: Vector2, act: Vector2, lean: float, f: int) -> void:
	var hair := clampi(roundi(_hair * 2.0), -2, 2)
	Kit.pic(self, A_BODY, 0, HAIR[hair + 2] if hair != 0 else Kit.boil(3), _roll(rot) + off, act, lean, rot)
	Kit.free = false
	if Kit.solid or cos(turn) < 0.1:
		return
	# what is painted on it moves over by the sine and grows narrow by the cosine of the turn; its belly is rounder than its head,
	# so the buttons go further than the face: the drawing is laid slanted. (Its eyes are in it: so it stays in the dark ink all eyes have)
	var s := sin(turn)
	var o := Kit.on(0.0, 0.0)
	var x := Kit.on(1.0, 0.0) - o
	var y := Kit.on(0.0, 1.0) - o
	Brush.stamp(self, A_FACE, f, 0, o + x * (s * 12.0) - y * 55.0, x * (Kit.PIC * lerpf(0.4, 1.0, cos(turn))), (y + x * (s * 0.23)) * Kit.PIC, Kit.shade)


## How far it is tipped when it lies on its face (figure space): level, or as much up or down as the slam points.
func _down_angle() -> float:
	return 1.42 + asin(clampf(_aim.y, -1.0, 1.0)) * 0.9


## Where its foot is when it is tipped by `rot`: the round bottom has rolled that way, as far as it is round, and still touches the floor.
func _roll(rot: float) -> Vector2:
	var c := Vector2(ROUND * 0.8 * tanh(rot * 1.25), -ROUND)
	return c + Vector2(0.0, ROUND).rotated(rot)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_side", &"_used", &"_lie", &"_rot", &"_rot0", &"_aim"]
const KEPT_T: Array[StringName] = [&"_cd_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"flat", &"swing", &"down", &"up"])
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
	if _off_its_feet():
		no_flinch = true
