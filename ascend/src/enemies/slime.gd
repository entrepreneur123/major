extends Enemy
## 슬라임 — the simplest enemy and the REFERENCE for writing one.
## Loop: hop toward the player → squash (telegraph a circle on the player's position) → leap →
## land hit → rest flat.

const HOP_EVERY := 0.9
const HOP_DIST := 110.0
const ATTACK_RANGE := 150.0
const WINDUP := 0.5
const LEAP_TIME := 0.4
const HIT_R := 34.0

var _hop_from: Vector2
var _hop_to: Vector2
var _leap_to: Vector2
var _tele: Telegraph


func setup() -> void:
	radius = 20.0
	body_h = 30.0


func think(dt: float) -> void:
	match state:
		&"idle":
			# small pause between hops
			if st >= 0.25:
				if dist_to_player() <= ATTACK_RANGE and want_token():
					_leap_to = world.player.position
					_tele = warn_circle(_leap_to, HIT_R, WINDUP, dmg, {"then": _landed})
					set_state(&"windup")
				else:
					_hop_from = position
					var v := to_player()
					var step := minf(HOP_DIST, maxf(v.length() - 90.0, 30.0))
					if not token and dist_to_player() < ATTACK_RANGE:
						# waiting for a turn: hop sideways around the player
						v = v.orthogonal() * (1.0 if seed_id % 2 == 0 else -1.0)
						step = 70.0
					_hop_to = position + v.normalized() * step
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
	# half dome: an ellipse sitting on the ground + flat base
	var w := 24.0
	var h := 30.0
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(Vector2(cos(a) * w, sin(a) * h))
	draw_colored_polygon(pts, c)
	draw_line(Vector2(-w, 0), Vector2(w, 0), c, 6.0, Ink.AA)
	draw_circle(Vector2(-w, 0), 3.0, c, true, -1.0, Ink.AA)
	draw_circle(Vector2(w, 0), 3.0, c, true, -1.0, Ink.AA)
	# eyes
	draw_circle(Vector2(5, -14), 3.2, Ink.PAPER, true, -1.0, Ink.AA)
	draw_circle(Vector2(15, -13), 3.2, Ink.PAPER, true, -1.0, Ink.AA)
