extends RefCounted
## 드라이버 — his pictures: the skill buttons (SkillIcons) and the eleven cards (CardArt). They are built
## from the same few things he is drawn with: the tyre, the little car, the racer.

const A := preload("res://src/ui/card_art.gd")


# === the buttons ==========================================================================================

static func icons() -> void:
	# 자동차 돌진: the little car at full speed
	SkillIcons._begin()
	for i in 3:
		var y := -0.2 + 0.26 * float(i)
		SkillIcons._line(PackedVector2Array([Vector2(-1.02 + 0.08 * float(i % 2), y), Vector2(-0.74, y)]), SkillIcons.R_ACCENT, 0.7, 1.5)
	_icon_car(0.0, 0.86, Vector2(0.16, 0.02))
	SkillIcons._end(&"driver_car", Pal.DRIVER)

	# 레이서: the low one, there and back
	SkillIcons._begin()
	SkillIcons._swoosh(SkillIcons._cr([Vector2(-0.86, -0.42), Vector2(-0.2, -0.72), Vector2(0.5, -0.7), Vector2(0.92, -0.36)], false, 8), SkillIcons.R_ACCENT, 3.4)
	SkillIcons._swoosh(SkillIcons._cr([Vector2(0.86, 0.66), Vector2(0.3, 0.86), Vector2(-0.4, 0.86), Vector2(-0.9, 0.62)], false, 8), SkillIcons.R_ACCENT, 3.4)
	var body := SkillIcons._cr([Vector2(-0.78, 0.34), Vector2(-0.92, 0.12), Vector2(-0.98, -0.3), Vector2(-0.78, -0.3), Vector2(-0.5, -0.06),
		Vector2(-0.16, -0.02), Vector2(0.06, -0.26), Vector2(0.26, -0.2), Vector2(0.62, 0.06), Vector2(1.02, 0.26), Vector2(0.8, 0.38), Vector2(0.0, 0.4)], true, 5)
	SkillIcons._blob(body, SkillIcons.R_PAPER, SkillIcons.R_INK, 1.15)
	SkillIcons._line(PackedVector2Array([Vector2(-0.78, 0.12), Vector2(-0.2, 0.16), Vector2(0.4, 0.17), Vector2(0.78, 0.24)]), SkillIcons.R_ACCENT, 1.7)
	_icon_wheel(Vector2(-0.56, 0.32), 0.26)
	_icon_wheel(Vector2(0.52, 0.35), 0.23)
	SkillIcons._end(&"driver_car_awake", Pal.DRIVER)
	SkillIcons._awake[&"driver_car"] = &"driver_car_awake"

	# as a sub job: the same little car, its nose up
	SkillIcons._begin()
	SkillIcons._swoosh(SkillIcons._cr([Vector2(-0.94, 0.62), Vector2(-0.3, 0.78), Vector2(0.4, 0.66), Vector2(0.94, 0.34)], false, 8), SkillIcons.R_ACCENT, 3.6)
	_icon_car(-0.26, 0.9, Vector2(0.02, -0.06))
	SkillIcons._end(&"sub_car", Pal.DRIVER)


static func _icon_car(rot: float, sc: float, off: Vector2) -> void:
	var glass := SkillIcons._cr([Vector2(0.2, -0.22), Vector2(0.14, -0.46), Vector2(-0.02, -0.66), Vector2(-0.14, -0.62), Vector2(-0.06, -0.4), Vector2(0.0, -0.22)], true, 4)
	SkillIcons._blob(SkillIcons._xf(glass, rot, sc, off), SkillIcons.R_PAPER, SkillIcons.R_INK, 0.9)
	var body := SkillIcons._cr([Vector2(-0.82, 0.36), Vector2(-0.96, 0.18), Vector2(-0.9, -0.12), Vector2(-0.62, -0.28), Vector2(-0.38, -0.24), Vector2(-0.22, -0.1),
		Vector2(0.0, -0.1), Vector2(0.2, -0.22), Vector2(0.54, -0.18), Vector2(0.86, -0.02), Vector2(0.98, 0.22), Vector2(0.86, 0.38), Vector2(0.0, 0.42)], true, 5)
	SkillIcons._blob(SkillIcons._xf(body, rot, sc, off), SkillIcons.R_PAPER, SkillIcons.R_INK, 1.15)
	SkillIcons._line(SkillIcons._xf(PackedVector2Array([Vector2(-0.78, 0.1), Vector2(-0.2, 0.13), Vector2(0.3, 0.12), Vector2(0.8, 0.13)]), rot, sc, off), SkillIcons.R_ACCENT, 1.6)
	_icon_wheel(Vector2(-0.54, 0.38).rotated(rot) * sc + off, 0.24 * sc)
	_icon_wheel(Vector2(0.56, 0.38).rotated(rot) * sc + off, 0.24 * sc)


static func _icon_wheel(c: Vector2, r: float) -> void:
	SkillIcons._dot(c, r, SkillIcons.R_INK)
	SkillIcons._dot(c, r * 0.44, SkillIcons.R_PAPER)


# === the cards ============================================================================================

static func cards() -> void:
	_traits()
	_legacies()


static func _traits() -> void:
	# 3단 출발: off the line, three strokes behind it
	A._begin(&"trait:driver:start")
	A._l([-34, 36, -34, -34], [], A.INK, 1.0)
	A._s([-34, -34, -20, -38, -8, -31, 4, -35, 4, -17, -8, -13, -20, -20, -34, -16], A.ACC, [0, 3, 4, 7])
	_tyre(18, 14, 23)
	for i in 3:
		A._l([-27 + 4 * (i % 2), 2 + 12 * i, -11, 2 + 12 * i], [], A.ACC, 1.4)

	# 천천히 멈추기: down a long gentle slope
	A._begin(&"trait:driver:keep")
	A._l([-44, 2, -14, 16, 16, 26, 45, 30], [], A.INK, 1.2)
	_tyre(-13, -9, 20)
	A._l([14, -4, 24, 0], [], A.ACC, 1.5)
	A._l([22, 8, 34, 12], [], A.ACC, 1.5)
	A._l([18, -18, 34, -11], [], A.ACC, 1.5)

	# 맞아도 달리기: struck, and it rolls on
	A._begin(&"trait:driver:firm")
	A._burst(17, -10, 29, 15, 8, A.WHT, 3)
	_tyre(-8, 12, 25)
	A._l([-44, 38, 0, 39, 40, 38], [], A.ACC, 1.5)

	# 6단 기어: the shift lever in the sixth slot
	A._begin(&"trait:driver:six")
	for i in 3:
		A._l([-28 + 28 * i, -26, -28 + 28 * i, 30], [], A.INK, 1.5)
	A._l([-28, 2, 28, 2], [], A.INK, 1.5)
	for i in 5:
		A._oval(-28 + 28 * (i / 2), -29 if i % 2 == 0 else 32, 5.6, 5.6, A.WHT)
	A._oval(28, 29, 13.5, 13, A.ACC)
	A._l([22, 25, 26, 21], [], A.WHT, 0.8)

	# 멀리 굴리기: a long way ahead of it
	A._begin(&"trait:driver:roll")
	_tyre(-24, 6, 18)
	A._l([-2, 6, 14, 6], [], A.ACC, 1.6)
	A._l([20, 6, 30, 6], [], A.ACC, 1.6)
	A._tip(37, 6, 0.0, 1.1, A.ACC, A.ACC)
	A._l([-44, 27, 0, 28, 44, 27], [], A.INK, 1.1)

	# 느림보 만들기: a snail on the tyre's track
	A._begin(&"trait:driver:slow")
	A._s([-38, 22, -24, 14, 6, 15, 20, 10, 24, -6, 33, -9, 38, -1, 34, 12, 25, 23, 0, 25, -26, 25], A.WHT)
	A._l([29, -8, 25, -22], [], A.INK, 0.9)
	A._l([35, -7, 38, -20], [], A.INK, 0.9)
	A._oval(-8, -3, 20, 19, A.ACP)
	A._l([-9, 13, -21, 4, -18, -10, -5, -13, 3, -4, -2, 4, -9, 1], [], A.INK, 1.0)
	for i in 5:
		A._l([-38 + 17 * i, 33, -30 + 17 * i, 40], [], A.ACC, 1.5)

	# 힘껏 휘두르기: the whole width of a swing
	A._begin(&"trait:driver:wide")
	A._cres(-10, 12, 42, -128, 30, 19, A.ACC)
	_tyre(17, 24, 17)

	# 많이 치기: four of them in the air over the car
	A._begin(&"trait:driver:refund")
	_car(-1, 24, 1.0, 0.0)
	A._foe(-34, -8, 0.5, A.WHT, true)
	A._foe(-14, -28, 0.5, A.WHT, true)
	A._foe(12, -30, 0.5, A.WHT, true)
	A._foe(33, -11, 0.5, A.WHT, true)


static func _legacies() -> void:
	# 속도 붙이기: the needle far over
	A._begin(&"legacy:driver:gear")
	A._s([-40, 24, -39, 2, -26, -20, -1, -29, 25, -21, 39, 1, 40, 24, 0, 26], A.WHT, [0, 6])
	A._arc(0, 22, 28, 38, -58, -8, A.ACC, 2.6)
	for a: float in [-172.0, -138.0, -104.0]:
		var d := Vector2.from_angle(deg_to_rad(a))
		A._l([d.x * 25, 22 + d.y * 34, d.x * 31, 22 + d.y * 41], [], A.INK, 1.0)
	A._l([0, 18, 19, -6], [], A.INK, 1.9)
	A._oval(0, 19, 6, 6, A.INK)

	# 타이어 굴리기: it bowls one over
	A._begin(&"legacy:driver:tyre")
	A._foe(25, 6, 0.95, A.WHT, true)
	_tyre(-12, 6, 21)
	for i in 3:
		A._l([-45 + 3 * (i % 2), -6 + 12 * i, -36, -6 + 12 * i], [], A.ACC, 1.5)
	A._l([-40, 30, 0, 31, 42, 30], [], A.INK, 1.0)

	# 자동차 돌진: into them
	A._begin(&"legacy:driver:car")
	A._burst(29, -2, 19, 10, 8, A.ACC, 5)
	_car(-6, 7, 1.0, -9.0)
	A._l([-44, 34, -20, 35], [], A.ACC, 1.4)
	A._l([-34, 42, -4, 42], [], A.ACC, 1.4)


## The tyre: a thick ring and the broken line on its wall.
static func _tyre(x: float, y: float, r: float) -> void:
	A._oval(x, y, r, r, A.INK)
	A._arc(x, y, r * 0.75, r * 0.75, 200, 292, A.WHT, 0.75)
	A._arc(x, y, r * 0.75, r * 0.75, 20, 112, A.WHT, 0.75)
	A._oval(x, y, r * 0.5, r * 0.5, A.WHT)


static func _car(x: float, y: float, sc: float, deg: float) -> void:
	A._t(deg, sc, x, y)
	A._s([12, -10, 10, -18, 5, -24, 0, -23, 3, -16, 5, -9], A.WHT, [], A.INK, 0.8)
	A._s([-34, 14, -39, 7, -37, -4, -26, -9, -15, -7, -9, -2, 1, -2, 8, -7, 22, -6, 35, 0, 40, 8, 35, 14, 0, 15], A.WHT)
	A._l([-33, 4, -10, 5, 12, 4.5, 34, 5], [], A.ACC, 1.2)
	for wx: float in [-22.0, 23.0]:
		A._oval(wx, 14, 9.4, 9.4, A.INK)
		A._oval(wx, 14, 3.8, 3.8, A.WHT)
	A._t()
