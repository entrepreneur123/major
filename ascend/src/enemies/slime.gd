extends Enemy
## 슬라임 — the simplest enemy and the REFERENCE for writing one.
## Loop: hop toward the player → squash (telegraph a circle on the player's position) → leap →
## land hit → rest flat.
## Without a turn it does not hop round and round: it hops to ITS OWN place in the ring round the hero
## (Enemy.ring_move), so a rabble of them comes at him from all sides, each ready to leap from there.
## From round 4 the leap is thrown a little ahead of a hero who is walking (never more than LEAD_MAX px:
## the circle on the ground is where it lands, as always).

## ONE-SCREEN COURT: in a formation it waits at its post (Enemy base) and then comes on in hops. No
## two slimes hop alike — pause and hop length are spread by seed, so a row breaks up into a rabble
## as it advances instead of moving like one machine.
const HOP_EVERY := 0.9
const HOP_DIST := 104.0
const ATTACK_RANGE := 140.0
const WINDUP := 0.5
const LEAP_TIME := 0.4
const HIT_R := 34.0
const WAIT_RING := 96.0          # its place in the ring round the hero is about this far from him
const LEAD := 0.6                # share of the wind-up the leap is thrown ahead of a walking hero (x smart())
const LEAD_MAX := 48.0

var _hop_from: Vector2
var _hop_to: Vector2
var _leap_to: Vector2
var _tele: Telegraph
var _pause: float = 0.25         # rest between two hops (by seed)
var _reach: float = 1.0          # hop length multiplier (by seed)
var _hop_why: StringName = &""   # what the running hop is for (Enemy.intent)


func setup() -> void:
	radius = 20.0
	body_h = 30.0
	_pause = 0.16 + float(seed_id % 9) * 0.022
	_reach = 0.86 + float(seed_id % 13) * 0.025


func think(dt: float) -> void:
	match state:
		&"idle":
			intent = _hop_why
			# small pause between hops
			if st >= _pause:
				var d := dist_to_player()
				_leap_to = _leap_point()
				if d <= ATTACK_RANGE and want_token():
					_tele = warn_circle(_leap_to, HIT_R, WINDUP, dmg, {"then": _landed})
					set_state(&"windup")
				else:
					_hop_from = position
					var v := to_player()
					var far := _reach * speed_mul()          # (slowed, it does not get as far)
					var step := minf(HOP_DIST * far, maxf(d - 90.0, 30.0))
					_hop_why = &"close"
					if d < ATTACK_RANGE:
						# no turn yet: hop to its own place round the hero — the others take theirs, so
						# they come at him from all sides — and be ready to leap from there
						v = ring_move(WAIT_RING, smart())
						step = 64.0 * far * v.length()
						_hop_why = &"flank"
					face_player()
					if step > 8.0:
						_hop_to = Mx.clamp_to_rect(position + v.normalized() * step, Cfg.ARENA, Cfg.ARENA_PAD)
						set_state(&"hop")
					else:
						# on its place: it stays crouched there and asks again every step
						_hop_why = &"wait"
		&"hop":
			intent = _hop_why
			var u := clampf(st / (HOP_EVERY * 0.55), 0.0, 1.0)
			position = _hop_from.lerp(_hop_to, u)
			z = sin(u * PI) * 26.0
			_arc = z
			if u >= 1.0:
				z = 0.0
				pop_squash(1.25, 0.75)
				set_state(&"idle")
			separate(dt)
		&"windup":
			# draws back and down while the circle fills, then springs
			face_player()
			if st >= wind_of(WINDUP) - LEAP_TIME * 0.5:
				_hop_from = position
				set_state(&"leap")
		&"leap":
			var u2 := clampf(st / (LEAP_TIME * 0.5), 0.0, 1.0)
			position = _hop_from.lerp(_leap_to, u2)
			z = sin(u2 * PI) * 46.0
			_arc = z
		&"rest":
			if st >= 0.8:
				set_state(&"idle")


## Where the leap lands: on the hero; from round 4 a little ahead of where he is walking.
func _leap_point() -> Vector2:
	var p := world.player
	var at := p.position
	var k := smart()
	if k > 0.0:
		at += (p.vel * (WINDUP * LEAD * k)).limit_length(LEAD_MAX)
	return Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD)


func plan(c: Telegraph) -> bool:
	c.pos = _leap_to
	c.r = HIT_R
	c.dur = WINDUP * windup_mul()
	return true


## Called by the telegraph when it fires (hit or miss).
func _landed(_hit: bool) -> void:
	z = 0.0
	position = _leap_to
	pop_squash(1.5, 0.5)
	G.fx.foe_dust(position, 5)
	G.fx.ring(position, 10.0, HIT_R + 8.0, 0.18, Pal.ENEMY, 4.0)
	Sfx.play(&"jump_land", 0.6)
	release_token()
	set_state(&"rest")


func on_flinch() -> void:
	z = 0.0


# ======== LOOK ========
# A lump of jelly with two eyes in it (tools/fx/foes/f_slime.py). It has no legs and no bones: everything that happens to its foot
# reaches the rest of it a moment later, and runs out in a wobble (_jelly). Its eyes swim in it and come last of all - or first, when
# it looks where it is going to go.
#   posted   it melts, a little lower and wider with every breath, notices, and pulls itself up again
#   idle     the rest between two hops: runs out of the landing, then draws together for the next
#   hop      its foot sticks to the floor while it is already on its way, comes off, and is tucked in: a drop. It lands on its foot, and
#            then the rest of it lands on that
#   wait     on its place, no turn yet: a cat before the jump, it wiggles its behind, and holds still, and wiggles
#   windup   the eyes go to the mark; it shrinks back from there, sinks into itself, and trembles
#   leap     one long string of jelly
#   rest     splat: flat out with its eyes shut; it shudders, one side after the other gathers itself, and up
# All of it runs on `state`, `st` and the world's clock, so it is exact under hitstop, slow motion and pause.

static var A_BODY := Brush.art(&"foes", &"slime")
static var A_GO := Brush.art(&"foes", &"slime_go")      # 0 pulled long, 1 a drop, 2 splat
const HOP_TIME := HOP_EVERY * 0.55
const UP_AT := 0.4               # of the rest: from here it gathers itself again

var _seen: float = -1.0          # when it was last drawn, where that was, and how fast it went
var _at: Vector2 = Vector2.ZERO
var _vel: Vector2 = Vector2.ZERO
var _alt: float = 0.0
var _arc: float = 0.0            # how high the hop has it
var _rise: float = 0.0
var _j: float = 0.0              # its top, px beside its foot ...
var _jv: float = 0.0
var _w: float = 0.0              # ... how much taller than it should be ...
var _wv: float = 0.0
var _e: float = 0.0              # ... and its eyes, px below their place
var _ev: float = 0.0
var _hf: float = 1.0             # which way the eyes look: round before the body is
var _hurt: bool = false


## The jelly follows its foot: every change of speed goes through it as a wobble.
func _jelly(dt: float, high: float) -> void:
	var v := (position - _at) / dt
	var rise := (high - _alt) / dt
	_at = position
	_alt = high
	_jv = clampf(_jv - (v.x - _vel.x) * 0.75, -420.0, 420.0)
	_ev = clampf(_ev + (rise - _rise) * 0.22, -90.0, 90.0)
	if _rise < -20.0 and rise > _rise:
		_wv -= (rise - _rise) * 0.016              # (it has landed)
	_vel = v
	_rise = rise
	var n := ceili(dt / 0.011)
	var h := dt / float(n)
	for i in n:
		_jv += (_j * -430.0 - _jv * 8.5) * h
		_j += _jv * h
		_wv += (_w * -620.0 - _wv * 8.0) * h
		_w += _wv * h
		_ev += (_e * -520.0 - _ev * 11.0) * h
		_e += _ev * h
	_j = clampf(_j, -15.0, 15.0)
	_w = clampf(_w, -0.32, 0.32)
	_e = clampf(_e, -4.0, 4.0)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var dt := G.t - _seen
	# (the fall of the base pulls at z while the hop sets it, and lands it a little early, again and again: what is shown is the arc)
	var high := _arc if live and stagger_t <= 0.0 and stun_t <= 0.0 and (state == &"hop" or state == &"leap") else z
	if dt > 0.3 or dt < 0.0:
		_at = position
		_alt = high
		_vel = Vector2.ZERO
		_rise = 0.0
		_j = 0.0
		_jv = 0.0
		_w = 0.0
		_wv = 0.0
		_hf = float(facing)
	elif dt > 0.0 and live:
		_jelly(dt, high)
		_hf = move_toward(_hf, float(facing), dt * 24.0)
	_seen = G.t
	if Kit.hurt and not _hurt and live:
		# struck: it is dented, and quakes
		_wv -= 5.5
		_jv += hurt_dir.x * 190.0
	_hurt = Kit.hurt
	var act := Vector2.ONE
	var lean := _j * float(facing) / 34.0
	var art := A_BODY
	var pose := 0
	var hand := Kit.boil(3)
	var base := Vector2.ZERO
	var eye := Kit.AUTO
	var at := Vector2(7.0, -18.5)          # its eyes ...
	var gap := 12.5
	var own := false                       # (true: the pose is the whole shape, the squash of the logic is in it already)
	if live and stun_t > 0.0:
		# half a puddle, going round and round
		var s := sin(Kit.t * 4.4 + Kit.phase * 5.0)
		act = Kit.crouch(1.0, 0.27) * Kit.stretch(0.03 * sin(Kit.t * 8.8 + Kit.phase * 10.0))
		lean += 0.13 * s
		at.x += 2.6 * s
	elif live and stagger_t <= 0.0 and not posted and state != &"spawn":
		match state:
			&"idle":
				var wait := st - _pause - 0.06
				if _hop_why == &"wait" and wait > 0.0:
					var on := smoothstep(0.0, 0.22, wait)
					var c := fposmod(wait + Kit.phase, 1.25)
					var wig := sin(c * 27.0) * smoothstep(0.0, 0.1, c) * (1.0 - smoothstep(0.42, 0.56, c))
					act = Kit.crouch(on, 0.2 + 0.05 * absf(wig))
					lean += (0.1 - 0.18 * wig) * on
					base.x = 3.4 * wig * on
				else:
					# (timed against the rest the logic really takes: it is lowest on the tick the hop starts)
					act = Kit.crouch((st - _pause * 0.45) / (_pause * 0.55), 0.26)
					lean -= _ahead(_hop_to - _hop_from) * 0.12 * smoothstep(_pause * 0.45, _pause, st)
			&"hop":
				var u := clampf(st / HOP_TIME, 0.0, 1.0)
				var way := _ahead(_hop_to - _hop_from)
				art = A_GO
				hand = 0
				if u < 0.3:
					act = Kit.stretch(lerpf(-0.16, 0.06, smoothstep(0.0, 0.16, u)))
					at = Vector2(4.0, -28.0)
					gap = 10.5
					lean += 0.3 * way
				else:
					pose = 1
					act = Kit.stretch(0.04 - 0.1 * sin(clampf((u - 0.3) / 0.5, 0.0, 1.0) * PI) + 0.17 * smoothstep(0.72, 1.0, u))
					at = Vector2(6.5, -19.5)
					gap = 12.0
					lean += lerpf(0.2, -0.24, smoothstep(0.3, 0.95, u)) * way
			&"windup":
				var w := clampf(st / (wind_of(WINDUP) - LEAP_TIME * 0.5), 0.0, 1.0)
				var way := _ahead(_leap_to - position)
				var back := Mx.ease(Mx.E.OUT_BACK, w / 0.6)
				own = true
				act = Kit.stretch(0.1 * smoothstep(0.0, 0.12, w) * (1.0 - smoothstep(0.12, 0.34, w))) * Kit.crouch(smoothstep(0.14, 0.72, w), 0.42)
				lean += -0.42 * way * back
				base.x = -5.0 * way * back + sin(st * 82.0) * 1.7 * smoothstep(0.6, 1.0, w)
				at += Vector2(1.5 * way, 1.0) * smoothstep(0.0, 0.2, w)
			&"leap":
				var u := clampf(st / (LEAP_TIME * 0.5), 0.0, 1.0)
				var way := _ahead(_leap_to - _hop_from)
				art = A_GO
				hand = 0
				own = true
				if u < 0.62:
					act = Kit.stretch(lerpf(-0.12, 0.24 * (1.0 - u), smoothstep(0.0, 0.3, u)))
					at = Vector2(4.0, -29.0)
					gap = 10.0
					lean = lerpf(-0.2, 0.6, smoothstep(0.0, 0.55, u)) * way      # (its foot is off before the rest of it knows)
				else:
					pose = 1
					act = Kit.stretch(-0.04 + 0.16 * smoothstep(0.7, 1.0, u))
					at = Vector2(7.5, -17.5)
					gap = 12.0
					lean = lerpf(0.3, -0.26, smoothstep(0.62, 1.0, u)) * way
			&"rest":
				own = true
				if st < UP_AT:
					art = A_GO
					pose = 2
					hand = 0
					at = Vector2(10.0, -10.0)
					gap = 14.5
					eye = Kit.SHUT
					# wider than it can be, and back; then a shudder that means to become something
					var s := smoothstep(0.24, UP_AT, st)
					act = Kit.stretch(-0.26 * Kit.spring(st, 4.6, 11.0) + 0.2 * s * s)
					lean *= 0.4
					base.x = sin(st * 60.0) * 1.3 * s
				else:
					var t := st - UP_AT
					act = Kit.stretch(-0.42 * Kit.spring(t, 2.7, 6.4))
					lean = lean * 0.6 + 0.2 * Kit.spring(t + 0.08, 2.0, 5.0) * smoothstep(0.0, 0.07, t)
					if t < 0.06:
						eye = Kit.SHUT
	elif live and not Kit.hurt:
		# at its post. It melts - and pulls itself together
		var len := 2.3 + Kit.phase * 0.33
		var c := fposmod(Kit.t + Kit.phase * 9.0, len)
		var sag := smoothstep(0.3, len - 0.5, c)
		var up := smoothstep(len - 0.2, len, c)
		act = Kit.stretch(lerpf(-0.21 * sag, 0.13, up) + 0.13 * Kit.spring(c, 2.9, 5.2) * float(c < 1.2)) * Kit.breathe(0.012)
		lean += 0.05 * sag * (1.0 - up) * (1.0 if seed_id % 2 == 0 else -1.0)
		at.y += 1.6 * sag * (1.0 - up)
		if sag > 0.8 and up <= 0.0:
			eye = Kit.SHUT if fposmod(c, 0.5) < 0.12 else Kit.AUTO
	elif not live:
		act = Kit.breathe()
	act *= Kit.stretch(_w * (0.35 if own else 1.0))
	if own and not Kit.hurt:
		act /= Kit.sq
	base.y += (z - high) / draw_scale
	# it has no side to turn: it stays a lump, and its eyes go round it, before the rest does. (They swim: they lag behind the jelly.)
	var fw := face_w()
	if live and absf(fw) < 0.99:
		var wide := maxf(0.68 / absf(fw), 1.0)
		act.x *= wide
		at.x *= clampf(_hf / (fw * wide), -1.5, 1.5)
		Kit.free = true
	Kit.pic(self, art, pose, hand, base, act, lean)
	Kit.free = false
	at.x -= clampf(_j * 0.16, -2.5, 2.5) * float(facing)
	at.y += _e
	Kit.eyes_on(self, at.x, at.y, gap, 5.2, Kit.Eye.BALL, eye)


## How much of a ground move runs along the way it faces (-1 backward … +1 forward).
func _ahead(v: Vector2) -> float:
	return v.normalized().x * float(facing)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_pause", &"_reach"]
const KEPT_T: Array[StringName] = []            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"rest"])
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
