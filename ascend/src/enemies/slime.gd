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
					var step := minf(HOP_DIST * _reach, maxf(d - 90.0, 30.0))
					_hop_why = &"close"
					if d < ATTACK_RANGE:
						# no turn yet: hop to its own place round the hero — the others take theirs, so
						# they come at him from all sides — and be ready to leap from there
						v = ring_move(WAIT_RING, smart())
						step = 64.0 * _reach * v.length()
						_hop_why = &"flank"
					face_player()
					if step > 8.0:
						_hop_to = Mx.clamp_to_rect(position + v.normalized() * step, Cfg.ARENA, Cfg.ARENA_PAD)
						set_state(&"hop")
					else:
						# on its place: it stays crouched there and asks again every step
						_hop_why = &"wait"
						squash = Vector2(1.0 + 0.06 * sin(G.t * 9.0 + float(seed_id % 7)), 1.0 - 0.06 * sin(G.t * 9.0 + float(seed_id % 7)))
		&"hop":
			intent = _hop_why
			var u := clampf(st / (HOP_EVERY * 0.55), 0.0, 1.0)
			position = _hop_from.lerp(_hop_to, u)
			z = sin(u * PI) * 26.0
			if u >= 1.0:
				z = 0.0
				pop_squash(1.25, 0.75)
				set_state(&"idle")
			separate(dt)
		&"windup":
			# squash down while the circle fills, then spring
			squash = Vector2(1.0 + 0.3 * minf(st / WINDUP, 1.0), 1.0 - 0.35 * minf(st / WINDUP, 1.0))
			face_player()
			if st >= WINDUP - LEAP_TIME * 0.5:
				_hop_from = position
				set_state(&"leap")
		&"leap":
			var u2 := clampf(st / (LEAP_TIME * 0.5), 0.0, 1.0)
			position = _hop_from.lerp(_leap_to, u2)
			z = sin(u2 * PI) * 46.0
			squash = Vector2(0.85, 1.25)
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
	c.dur = WINDUP
	return true


## Called by the telegraph when it fires (hit or miss).
func _landed(_hit: bool) -> void:
	z = 0.0
	position = _leap_to
	pop_squash(1.5, 0.5)
	G.fx.dust(position, 5)
	G.fx.ring(position, 10.0, HIT_R + 8.0, 0.18, Ink.INK, 4.0)
	Sfx.play(&"jump_land", 0.6)
	release_token()
	set_state(&"rest")


func on_flinch() -> void:
	z = 0.0


# ======== LOOK ========
# A gumdrop that has settled, with two eyes, drawn with the Kit. Its body says what it will do
# before it does it:
#   idle     the quarter second between moves: rebounds out of the landing, then sinks (anticipation)
#   hop      springs up long and thin, rounds off at the top, stretches again coming down — the top
#            of the body trails behind the feet and tips forward as it lands
#   windup   sinks low and wide over its warning circle, glaring, and shivers just before it goes
#   leap     a long thin body leaning into the jump
#   rest     pancaked with its eyes shut, then it reinflates with a wobble
# All of it is a function of `state` and `st`, so it is exact under hitstop, slow motion and pause.

const BODY_W := 25.0             # half width at rest (outer edge of the line; the hit radius is 20)
const BODY_H := 36.0
const IDLE_PAUSE := 0.25         # the pause think() takes before each move (see _look_pause)
## The outline: the crown sits a little behind the middle, the front is fuller, and the foot
## spreads where the body meets the ground.
static var BODY: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(0.9, -0.36), Vector2(1.0, -0.1), Vector2(0.62, 0.0), Vector2(-0.6, 0.0), Vector2(-1.0, -0.08),
	Vector2(-0.86, -0.3), Vector2(-0.8, -0.62), Vector2(-0.5, -0.92), Vector2(-0.1, -1.0), Vector2(0.42, -0.9),
	Vector2(0.8, -0.64),
]))
const HOP_TIME := HOP_EVERY * 0.55


func draw_body() -> void:
	Kit.begin(self)
	var act := Kit.breathe()
	var lean := 0.0
	var shake := 0.0
	var eye := Kit.AUTO
	var acting := not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0
	if acting:
		match state:
			&"idle":
				# the pause between moves: up out of the landing, then down into the next one. The
				# crouch is timed against the pause the logic really takes, so it is deepest on the
				# frame the hop starts however long this slime rests.
				var pause := _look_pause()
				act *= Kit.stretch(0.13 * sin(clampf((st - 0.03) / (pause * 0.5), 0.0, 1.0) * PI))
				act *= Kit.crouch((st - pause * 0.55) / (pause * 0.45), 0.22)
				# what is left of the last landing: the top tips on over the feet and swings back
				lean = _travel_x(_hop_to - _hop_from) * 0.22 * Kit.spring(st, 3.4, 9.0)
			&"hop":
				var u := clampf(st / HOP_TIME, 0.0, 1.0)
				var go := smoothstep(0.0, 0.045, st)          # two frames from the crouch into the spring
				act *= Kit.crouch(1.0, 0.22).lerp(Kit.hop(u, 0.36), go)
				lean = -_travel_x(_hop_to - _hop_from) * 0.26 * cos(u * PI) * go
			&"windup":
				var w := clampf(st / (WINDUP - LEAP_TIME * 0.5), 0.0, 1.0)
				shake = sin(st * 75.0) * 1.5 * smoothstep(0.55, 1.0, w)
			&"leap":
				act *= Kit.stretch(0.14)
				lean = _travel_x(_leap_to - _hop_from) * 0.34
			&"rest":
				# flat while the landing squash wears off, held there, then back up with a wobble
				var flat := -0.3 * smoothstep(0.0, 0.12, st)
				if st > 0.34:
					flat = -0.3 * Kit.spring(st - 0.34, 2.5, 6.5)
				act *= Kit.stretch(flat)
				if st < 0.42:
					eye = Kit.SHUT
	elif stagger_t > 0.0 and dying_t < 0.0:
		# struck: the top of the body is left behind by the knock-back
		lean = clampf(-push.x * facing / 1100.0, -0.4, 0.4)
	Kit.blob(self, BODY, Vector2(shake, 0.0), BODY_W, BODY_H, act, lean, lean * 9.0)
	# two marks: the shine on its back, and the crease where it sags over its foot
	Kit.tick(self, Kit.at(-0.44, -0.8), Kit.at(-0.66, -0.66), Kit.at(-0.66, -0.44))
	Kit.tick(self, Kit.at(-0.8, -0.2), Kit.at(-0.6, -0.1), Kit.at(-0.34, -0.13))
	Kit.eyes(self, 0.34, -0.52, 0.46, 3.2, eye)


## Seconds think() rests between two moves: the logic's own per-slime value when it has one
## (`_pause`), else the fixed quarter second.
func _look_pause() -> float:
	var v: Variant = get(&"_pause")
	return maxf(float(v), 0.08) if v != null else IDLE_PAUSE


## How much of a ground move runs along the way the body faces (-1 backward … +1 forward).
func _travel_x(v: Vector2) -> float:
	if v.length_squared() < 1.0:
		return 0.0
	return v.normalized().x * facing
