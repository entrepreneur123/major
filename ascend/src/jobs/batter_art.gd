extends RefCounted
## 야구선수 — his pictures: the skill buttons (SkillIcons) and the cards of his own augments and legacies
## (CardArt). A bat, a ball and the slime of the first rounds, in the same few hand-drawn outlines everywhere.


# --- the skill buttons: a unit square, y down ---------------------------------------------------------------------

static func icons() -> void:
	# 홈런: the ball leaves the bat
	SkillIcons._begin()
	SkillIcons._line(SkillIcons._arc(Vector2(-0.5, -0.5), 1.36, -2.0, 74.0, 24), SkillIcons.R_ACCENT, 4.6, 0.3)
	_bat_i(deg_to_rad(-46.0), 1.0, Vector2(-0.2, 0.2), SkillIcons.R_PAPER)
	_ball_i(Vector2(0.56, -0.58), 0.29, 0.5)
	SkillIcons._end(&"batter_homer", Pal.BATTER)

	# 홈런왕: the bigger bat, and the balls go out in a fan
	SkillIcons._begin()
	for k in 5:
		var d := Vector2.from_angle(deg_to_rad(-45.0 + 34.0 * float(k - 2)))
		var far := 0.88 if k == 2 else 0.84
		SkillIcons._line(PackedVector2Array([Vector2(-0.3, 0.32) + d * 0.46, Vector2(-0.3, 0.32) + d * (far + 0.1)]), SkillIcons.R_ACCENT, 0.4, 2.2)
	for k in 5:
		var d := Vector2.from_angle(deg_to_rad(-45.0 + 34.0 * float(k - 2)))
		_ball_i(Vector2(-0.3, 0.32) + d * 1.1, 0.165, 0.5 + float(k), 0.8)
	_bat_i(deg_to_rad(-45.0), 0.76, Vector2(-0.34, 0.36), SkillIcons.R_PAPER, 1.3)
	SkillIcons._end(&"batter_homer_awake", Pal.BATTER)
	SkillIcons._awake[&"batter_homer"] = &"batter_homer_awake"

	# handed down: the bat and its cut
	SkillIcons._begin()
	SkillIcons._line(SkillIcons._arc(Vector2(-0.72, 0.62), 1.62, -24.0, 13.0, 18), SkillIcons.R_ACCENT, 3.4, 0.4)
	SkillIcons._line(SkillIcons._arc(Vector2(-0.72, 0.62), 1.2, -19.0, 13.0, 16), SkillIcons.R_ACCENT, 2.6, 0.4)
	_bat_i(deg_to_rad(-47.0), 1.0, Vector2(-0.1, 0.0), SkillIcons.R_PAPER)
	SkillIcons._end(&"sub_homer", Pal.BATTER)


## The bat along +x, its middle at `off`; `fat` = how thick.
static func _bat_i(rot: float, sc: float, off: Vector2, fill: int, fat: float = 1.0) -> void:
	var out := SkillIcons._cr([Vector2(-0.88, -0.1), Vector2(-0.8, -0.1), Vector2(-0.7, -0.062), Vector2(-0.2, -0.075), Vector2(0.08, -0.13), Vector2(0.4, -0.185),
		Vector2(0.74, -0.18), Vector2(0.88, -0.11), Vector2(0.92, 0.01), Vector2(0.87, 0.12), Vector2(0.74, 0.18), Vector2(0.4, 0.18), Vector2(0.08, 0.125),
		Vector2(-0.2, 0.07), Vector2(-0.7, 0.062), Vector2(-0.8, 0.1), Vector2(-0.88, 0.1)], true, 4)
	for i in out.size():
		out[i].y *= fat
	SkillIcons._blob(SkillIcons._xf(out, rot, sc, off), fill, SkillIcons.R_INK, 1.05)
	var tape := PackedVector2Array([Vector2(-0.72, -0.062 * fat), Vector2(-0.24, -0.072 * fat), Vector2(-0.24, 0.072 * fat), Vector2(-0.72, 0.062 * fat)])
	SkillIcons._blob(SkillIcons._xf(tape, rot, sc, off), SkillIcons.R_ACCENT, SkillIcons.R_INK, 0.8)


static func _ball_i(c: Vector2, r: float, turn: float, w: float = 1.05) -> void:
	SkillIcons._blob(SkillIcons._squircle(c, r, r * 0.98, 2.0, turn, 22), SkillIcons.R_PAPER, SkillIcons.R_INK, w)
	for q: float in [-1.0, 1.0]:
		var st := SkillIcons._cr([Vector2(0.56 * q, -0.66), Vector2(0.24 * q, -0.25), Vector2(0.24 * q, 0.25), Vector2(0.56 * q, 0.66)], false, 5)
		SkillIcons._line(SkillIcons._xf(st, turn, r, c), SkillIcons.R_ACCENT, w * 0.75)


# --- the cards: about -45 .. 45, y down ------------------------------------------------------------------------------

static func cards() -> void:
	# 한 번 더 튕기기: off one head, on to the next
	CardArt._begin(&"trait:batter:bounce")
	CardArt._foe(-24, 20, 0.94)
	CardArt._foe(23, 20, 0.94)
	CardArt._l([-45, -26, -36, -14, -27, 1], [], CardArt.ACC, 1.5)
	CardArt._l([-23, 1, -14, -25, 0, -36, 12, -31, 18, -21], [], CardArt.ACC, 1.5)
	_ball(21, -9, 11.5, 0.5)

	# 단단한 공: right on the head, out cold
	CardArt._begin(&"trait:batter:stun")
	CardArt._foe(-6, 11, 1.55, CardArt.WHT, true)
	_ball(16, -21, 15, 0.7)
	CardArt._l([33, -34, 42, -41], [], CardArt.ACC, 1.5)
	CardArt._l([36, -19, 46, -18], [], CardArt.ACC, 1.5)
	CardArt._l([18, -40, 20, -48], [], CardArt.ACC, 1.5)

	# 쭉 뻗는 공: one long flight
	CardArt._begin(&"trait:batter:far")
	CardArt._leaf(-45, 38, 20, -14, 15, -3, CardArt.ACC)
	CardArt._l([-30, 4, -6, -14], [], CardArt.INK, 0.95)
	CardArt._l([-8, 38, 18, 19], [], CardArt.INK, 0.95)
	_ball(22, -18, 18.5, 0.5)

	# 더 센 받아치기: the shot goes back fatter than it came
	CardArt._begin(&"trait:batter:harder")
	CardArt._l([-2, 6, 18, -2, 41, -7], [], CardArt.INK, 0.95)
	CardArt._leaf(-10, 12, 26, 26, 13, 2, CardArt.ACC)
	CardArt._oval(29, 27, 13, 12.5, CardArt.ACC)
	CardArt._oval(30, 27, 5, 4.8, CardArt.WHT, CardArt.NO)
	CardArt._oval(38, -8, 5.5, 5.5, CardArt.INK)
	_bat(-14.0, 0.98, -20, -1)

	# 참았다가 치기: he stands behind it until the swing comes
	CardArt._begin(&"trait:batter:guard")
	CardArt._shield(1.0, -5, 1, false)
	_bat(44.0, 0.98, 4, -1)

	# 방망이 끝으로: the far end of it
	CardArt._begin(&"trait:batter:tip")
	_bat(45.0, 1.1, -7, 7, true)
	CardArt._l([35, -8, 45, -5], [], CardArt.ACC, 1.5)
	CardArt._l([4, -36, 1, -46], [], CardArt.ACC, 1.5)
	CardArt._l([36, -36, 44, -44], [], CardArt.ACC, 1.5)

	# 더 세게 부딪히기: one flies into the other
	CardArt._begin(&"trait:batter:crash")
	CardArt._burst(4, -4, 27, 14, 9, CardArt.ACC, 4)
	CardArt._foe(-17, -7, 0.98)
	CardArt._foe(25, 18, 0.98)
	CardArt._l([-45, -22, -36, -19], [], CardArt.INK, 0.95)
	CardArt._l([-46, -6, -38, -4], [], CardArt.INK, 0.95)
	CardArt._l([-45, 10, -34, 11], [], CardArt.INK, 0.95)

	# 세 번 다 맞히기: one swing after the other, quicker and quicker
	CardArt._begin(&"trait:batter:streak")
	_bat(-64.0, 0.8, -15, 14, false, CardArt.PAL)
	_bat(-16.0, 0.8, -5, 0, false, CardArt.PAL)
	_bat(34.0, 0.8, 12, 4)
	CardArt._l([-45, -24, -34, -35, -19, -42], [], CardArt.ACC, 1.5)
	CardArt._l([-6, -45, 6, -45, 19, -42], [], CardArt.ACC, 1.5)

	# --- handed down
	# 받아치기: in, and out again
	CardArt._begin(&"legacy:batter:back")
	CardArt._l([44, -30, 20, -14, -3, 0], [], CardArt.INK, 0.95)
	CardArt._l([-3, 2, 14, 14, 30, 24], [], CardArt.ACC, 2.0)
	CardArt._tip(35, 27, 32.0, 1.15, CardArt.ACC)
	CardArt._oval(41, -29, 7, 7, CardArt.INK)
	_bat(0.0, 0.98, -20, 0)

	# 공 치기: thrown up in front of the bat
	CardArt._begin(&"legacy:batter:ball")
	_bat(-60.0, 0.94, -11, 3)
	CardArt._l([34, 43, 32, 28, 31, 13], [], CardArt.ACC, 1.5)
	_ball(29, -9, 15.5, 0.4)

	# 홈런: gone
	CardArt._begin(&"legacy:batter:homer")
	_bat(22.0, 0.94, -24, 6)
	CardArt._l([-2, 14, 8, 5], [], CardArt.ACC, 1.6)
	CardArt._l([8, 25, 22, 12], [], CardArt.ACC, 1.6)
	CardArt._l([28, 28, 35, 18], [], CardArt.ACC, 1.6)
	CardArt._foe(24, -17, 1.0, CardArt.WHT, true)


## His bat, the thick end up at 0 degrees, its middle at (x, y).
static func _bat(deg: float, sc: float, x: float, y: float, hot: bool = false, fill: int = CardArt.WHT) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._s([-6.0, 43.5, -5.6, 39, -3.4, 34, -3.8, 12, -6.2, -2, -9.0, -18, -8.8, -34, -5.6, -42.5, 0.4, -44.5, 6.0, -42, 8.9, -33.5, 8.8, -18, 6.2, -2, 3.8, 12,
		3.4, 34, 5.6, 39, 6.0, 43.5, 0, 45], fill)
	if hot:
		CardArt._s([-9.0, -20, -8.8, -34, -5.6, -42.5, 0.4, -44.5, 6.0, -42, 8.9, -33.5, 8.8, -20, 0, -18.6], CardArt.ACC, [0, 6])
	CardArt._s([-3.4, 34, -3.8, 13, 0, 12, 3.8, 13, 3.4, 34, 0, 35], CardArt.ACC, [0, 1, 3, 4], CardArt.INK, 0.8)
	CardArt._t()


static func _ball(x: float, y: float, r: float, turn: float) -> void:
	CardArt._oval(x, y, r, r * 0.98, CardArt.WHT)
	CardArt._t(rad_to_deg(turn), r / 10.0, x, y)
	CardArt._l([-5.4, -6.4, -2.4, -2.4, -2.4, 2.4, -5.4, 6.4], [], CardArt.ACC, 0.75)
	CardArt._l([5.4, -6.4, 2.4, -2.4, 2.4, 2.4, 5.4, 6.4], [], CardArt.ACC, 0.75)
	CardArt._t()
