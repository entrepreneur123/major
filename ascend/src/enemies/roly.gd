extends Enemy
## 칠전팔기 (roly) — a roly-poly toy, all its weight in its bottom, that takes being knocked down personally. Skill tested:
## finish what lies on the ground.
## Loop: it never walks. It ROCKS towards the hero, a roll to the left, a roll to the right, turning its face about as it goes,
## to a place beside him → leans far BACK for 0.75 s while a circle fills in front of it → its whole body comes down flat →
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
var _rot: float = 0.0            # how far it is tipped in the last picture, and in the last one before this state (looks only)
var _rot0: float = 0.0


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
		_aim = _slam_dir(v)
		# the slam has to land on him, not just near him
		if v.distance_to(_aim * HIT_AT) <= HIT_R * 0.72 and want_token():
			_start()
			return
	# to its place beside him; it changes sides when the other one is nearer by far
	var pp := world.player.position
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
	var s := sin(_rock)
	if there:
		intent = &"flank"
		if G.t > _twirl + 1.5 + float(seed_id % 5) * 0.2:
			_twirl = G.t                     # nothing to do: it turns right round on the spot
	else:
		intent = &"close"
		# it only gets anywhere while it rolls over: a push with every swing, a little to that side
		var push_k := absf(cos(_rock))
		var step := way / far * (0.45 + 0.85 * push_k) + Vector2(cos(_rock) * 0.4, 0.0)
		position += step * minf(move_speed() * quick * dt, far)
	if signf(s) != _last_foot:
		_last_foot = signf(s)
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
	G.fx.dust(at, 6, 150.0)
	G.fx.ring(at, 12.0, HIT_R + 6.0, 0.18, Ink.INK, 4.0)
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
	if h.src != &"dot":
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
	_lie = -signf(d.x) * float(facing) if absf(d.x) > 1.0 else 1.0        # it falls the way the blow went
	z = 0.0
	vz = 0.0
	_rot0 = _rot
	set_state(&"down")
	after(TOPPLE_T, _fx_topple)      # (an execution on the same blow: it is dead by then and nothing is shown)


func _fx_topple() -> void:
	pop_squash(0.8, 1.2)
	G.fx.dust(position, 6, 140.0)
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


func keep() -> Dictionary:
	if not _used:
		return {}
	return {"used": true, "down": maxf(DOWN_T - st, 0.0) if state == &"down" else (0.0 if state == &"up" else -1.0)}


func take_back(d: Dictionary) -> void:
	_used = bool(d.get("used", false))
	var left := float(d.get("down", -1.0))
	if _used and left >= 0.0:
		no_flinch = true
		set_state(&"down")
		st = DOWN_T - minf(left, DOWN_T)


func on_march(_dt: float, px: float) -> void:
	_rock += px * 0.06
	_sway = 1.0


# ======== LOOK ========
# The body is one drawing that turns about the middle of its round bottom (_roll: the bottom rolls, so it never slides and
# never leaves the floor); the face is another one that slides round the head as the toy turns about itself, and is gone while
# it looks the other way. Nothing here follows the hero with its eyes: the face is PAINTED on, only its mood changes.
#   idle     rocks from side to side, the face swinging after; waiting, now and then it turns right round
#   windup   back, further back, trembling there; the last FALL_T it comes down on its face
#   flat     on its face
#   swing    up, and over, and back, less every time
#   down     on its side with crosses for eyes, rocking wider and wider: it is going to get up
#   up       thrown upright, past it, and cross for good

static var A_BODY := Brush.art(&"foes", &"roly")
static var A_FACE := Brush.art(&"foes", &"roly_face")

const ROUND := 24.0              # the round of its bottom, px


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var rot := 0.0
	var turn := 0.42                     # how far the face is turned off the front, radians (+ = the way it looks)
	var act := Vector2.ONE
	var f := 1 if _used or Kit.mood == Kit.ANGRY else 0
	if live:
		match state:
			&"windup":
				var w := _windup() * windup_mul()
				var go := clampf((st - (w - FALL_T)) / FALL_T, 0.0, 1.0)
				var back := -0.95 * Mx.ease(Mx.E.OUT_CUBIC, st / (w - FALL_T - 0.1)) + sin(st * 64.0) * 0.035 * smoothstep(0.25, 0.5, st) + _rot0 * exp(-12.0 * st)
				rot = lerpf(back, _down_angle(), go * go)
			&"flat":
				rot = _down_angle()
				f = 3
			&"swing":
				rot = _down_angle() * exp(-3.6 * st) * cos(TAU * 1.75 * st)
				turn += sin(st * 9.0) * 0.5 * exp(-3.0 * st)
				f = 0 if st > 0.4 and not _used else 3
			&"down":
				var u := clampf(st / TOPPLE_T, 0.0, 1.0)
				var wide := lerpf(0.14, 0.5, pow(clampf(st / DOWN_T, 0.0, 1.0), 2.0))
				if stun_t > 0.0:
					wide = 0.06
				rot = lerpf(_rot0, _lie * DIZZY, u * u) + sin(st * 7.5) * wide * u
				f = 2
			&"up":
				var q := st / UP_T
				rot = _rot0 * exp(-9.0 * q) * cos(q * 7.0)
				act = Kit.stretch(0.2 * sin(clampf(q * 1.6, 0.0, 1.0) * PI))
				f = 1
			_:
				var sway := _sway if not posted or arrival == &"walk" else 0.3
				var ph := _rock if not posted or arrival == &"walk" else Kit.t * 3.4 + Kit.phase
				rot = sin(ph) * 0.34 * sway + Kit.recoil(self) * 1.4
				turn += sin(ph - 0.7) * 0.5 * sway
				if G.t - _twirl < 0.55:
					turn += TAU * smoothstep(0.0, 1.0, (G.t - _twirl) / 0.55)
	else:
		rot = sin(Kit.t * 3.0 + Kit.phase) * 0.12
		turn += sin(Kit.t * 3.0 + Kit.phase - 0.7) * 0.2
	if Kit.mood == Kit.SHUT:
		f = 2
		if state == &"idle":
			rot = sin(G.t * 5.0) * 0.12
	elif Kit.mood == Kit.OUCH and state != &"down":
		f = 3
	_rot = rot
	Kit.pic(self, A_BODY, 0, Kit.boil(3), _roll(rot), act, 0.0, rot)
	if not Kit.solid and cos(turn) > 0.12:
		# the face, round the head: it moves over by the sine and grows narrow by the cosine of the turn
		var o := Kit.on(sin(turn) * 12.0, -55.0)
		var ax := (Kit.on(1.0, 0.0) - Kit.on(0.0, 0.0)) * Kit.PIC
		var ay := (Kit.on(0.0, 1.0) - Kit.on(0.0, 0.0)) * Kit.PIC
		Brush.stamp(self, A_FACE, f, 0, o, ax * lerpf(0.4, 1.0, cos(turn)), ay, Kit.shade)


## How far it is tipped when it lies on its face (figure space): level, or as much up or down as the slam points.
func _down_angle() -> float:
	return 1.42 + asin(clampf(_aim.y, -1.0, 1.0)) * 0.9


## Where its foot is when it is tipped by `rot`: the round bottom has rolled that way and still touches the floor.
func _roll(rot: float) -> Vector2:
	var c := Vector2(ROUND * rot * 0.5, -ROUND)
	return c + Vector2(0.0, ROUND).rotated(rot)
