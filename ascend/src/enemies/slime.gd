extends Enemy
## 슬라임 — the simplest enemy and the REFERENCE for writing one.
## Loop: hop toward the player → squash (telegraph a circle on the player's position) → leap →
## land hit → rest flat.

## ONE-SCREEN COURT: in a formation it waits at its post (Enemy base) and then comes on in hops. No
## two slimes hop alike — pause and hop length are spread by seed, so a row breaks up into a rabble
## as it advances instead of moving like one machine.
const HOP_EVERY := 0.9
const HOP_DIST := 104.0
const ATTACK_RANGE := 140.0
const WINDUP := 0.5
const LEAP_TIME := 0.4
const HIT_R := 34.0
const WAIT_RING := 96.0          # hops round the hero at about this distance while it waits its turn

var _hop_from: Vector2
var _hop_to: Vector2
var _leap_to: Vector2
var _tele: Telegraph
var _pause: float = 0.25         # rest between two hops (by seed)
var _reach: float = 1.0          # hop length multiplier (by seed)


func setup() -> void:
	radius = 20.0
	body_h = 30.0
	_pause = 0.16 + float(seed_id % 9) * 0.022
	_reach = 0.86 + float(seed_id % 13) * 0.025


func think(dt: float) -> void:
	match state:
		&"idle":
			# small pause between hops
			if st >= _pause:
				var d := dist_to_player()
				if d <= ATTACK_RANGE and want_token():
					_leap_to = world.player.position
					_tele = warn_circle(_leap_to, HIT_R, WINDUP, dmg, {"then": _landed})
					set_state(&"windup")
				else:
					_hop_from = position
					var v := to_player()
					var step := minf(HOP_DIST * _reach, maxf(d - 90.0, 30.0))
					if not token and d < ATTACK_RANGE:
						# waiting for a turn: hop round the hero, drifting back out to the waiting ring
						# so a crowd of them forms a loose circle instead of a pile on his feet
						var side := v.orthogonal() * (1.0 if seed_id % 2 == 0 else -1.0)
						v = side.normalized() - v.normalized() * clampf((WAIT_RING - d) / 60.0, -0.4, 0.8)
						step = 64.0 * _reach
					_hop_to = Mx.clamp_to_rect(position + v.normalized() * step, Cfg.ARENA, Cfg.ARENA_PAD)
					face_player()
					set_state(&"hop")
		&"hop":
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


func draw_body() -> void:
	var c := tint()
	# half dome sitting on the ground: a triangle fan, with an ink rim so the edge is antialiased
	var w := 24.0
	var h := 30.0
	var prev := Vector2(-w, 0.0)
	for i in range(1, 13):
		var a := PI + PI * float(i) / 12.0
		var q := Vector2(cos(a) * w, sin(a) * h)
		Ink.tri(self, Vector2.ZERO, prev, q, c)
		Ink.seg(self, prev, q, 3.0, c)
		prev = q
	Ink.stroke(self, Vector2(-w, 0), Vector2(w, 0), 6.0, c)
	# eyes
	Ink.disc(self, Vector2(5, -14), 3.2, Ink.PAPER)
	Ink.disc(self, Vector2(15, -13), 3.2, Ink.PAPER)
