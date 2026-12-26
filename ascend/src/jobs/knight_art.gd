extends RefCounted
## 기사 — the pictures on his cards (CardArt calls cards() once, while it builds). His skill buttons are
## drawn in skill_icons.gd with the first jobs'. The hand and the roles are CardArt's.
##
## HIS SHIELD SAYS THE SAME AS IN THE FIGHT: solid steel blue with a white mark = ready to stop a hit,
## white = used up. A steel blue blade = the harder hit after a block.


static func icons() -> void:
	pass


## His shield, ready, its middle at (x, y).
static func _shield(deg: float, sc: float, x: float, y: float) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._s(CardArt.SHIELD, CardArt.ACC, [0, 2, 5])
	CardArt._l([0.6, -23, -0.8, -7, 0.4, 10, 0, 25], [], CardArt.WHT, 1.5)
	CardArt._l([-18, -8.5, -6, -6.5, 6, -6.5, 18, -8.5], [], CardArt.WHT, 1.5)
	CardArt._t()


## His sword, pointing up at 0: the guard's middle near (ox, oy), the blade `len` long from there.
static func _sword(deg: float, sc: float, ox: float, oy: float, len: float = 44.0, role: int = CardArt.WHT) -> void:
	CardArt._t(deg, sc, ox, oy)
	CardArt._s([0, -len, 6.5, 14 - len, 7.2, -6, 6, 12, 0, 13.5, -6, 12, -7.2, -6, -6.5, 14 - len], role, [0])
	CardArt._l([0, 13 - len, 0.5, -12, 0, 3], [], CardArt.INK if role == CardArt.WHT else CardArt.WHT, 0.55)
	CardArt._s([-18, 10, -9, 13, 0, 12, 9, 13, 18, 10, 19.5, 16, 9, 19.5, 0, 18.5, -9, 19.5, -19.5, 16], CardArt.PAL)
	CardArt._s([-3.6, 19, 3.6, 19, 3.2, 33, -3.2, 33], CardArt.MID, [0, 1, 2, 3])
	CardArt._oval(0, 37.5, 5.4, 5.0, CardArt.WHT)
	CardArt._t()


## One of them, knocked out, leaning by `deg` round its own feet.
static func _foe(x: float, y: float, sc: float, deg: float) -> void:
	var cur := CardArt._cur
	var from := cur.pts.size()
	CardArt._foe(x, y, sc, CardArt.WHT, true)
	var foot := Vector2(x, y + 20.0 * sc)
	var turn := Transform2D(deg_to_rad(deg), foot) * Transform2D(0.0, -foot)
	for i in range(from, cur.pts.size()):
		cur.pts[i] = turn * cur.pts[i]


static func cards() -> void:
	# 빠른 방패 — it fills up again, and the clock runs shorter
	CardArt._begin(&"trait:knight:quick")
	CardArt._t(0.0, 1.0, -8.0, -2.0)
	CardArt._s(CardArt.SHIELD, CardArt.WHT, [0, 2, 5], CardArt.NO)
	CardArt._s([-31, -7, -16, -11, 2, -5, 17, -4, 31, -9, 30.5, 2, 21, 23, 0, 40, -21, 23, -30.5, 2], CardArt.ACC, [0, 4, 7], CardArt.NO)
	CardArt._l([-31, -7, -16, -11, 2, -5, 17, -4, 31, -9], [], CardArt.INK, 0.7)
	CardArt._s(CardArt.SHIELD, CardArt.NO, [0, 2, 5])
	CardArt._t()
	CardArt._oval(26, 24, 16, 16, CardArt.WHT)
	CardArt._l([26, 14.5, 26, 24.5, 33, 27], [1], CardArt.INK, 0.9)

	# 더 센 반격 — out from behind the shield, the blade in the colour of the harder hit
	CardArt._begin(&"trait:knight:counter")
	CardArt._t(-7.0, 0.76, -16.0, 11.0)
	CardArt._s(CardArt.SHIELD, CardArt.WHT, [0, 2, 5])
	CardArt._t()
	CardArt._burst(29, -27, 19, 9, 7, CardArt.WHT, 3)
	_sword(46.0, 0.92, 0.0, 1.0, 44.0, CardArt.ACC)

	# 방패로 밀치기 — both sides slide away, knocked silly
	CardArt._begin(&"trait:knight:push")
	_foe(-33, 17, 0.7, -15.0)
	_foe(33, 17, 0.7, 15.0)
	_shield(0.0, 0.66, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		CardArt._l([side * 25.0, -16, side * 38.0, -16], [], CardArt.ACC, 1.5)
		CardArt._tip(side * 41.0, -16, 0.0 if side > 0.0 else 180.0, 0.85, CardArt.ACC, CardArt.ACC)

	# 무거운 방패 — it comes down on one of them
	CardArt._begin(&"trait:knight:bash")
	CardArt._s([-42, 40, -40, 30, -28, 23, -13, 25, 0, 31, 13, 25, 28, 23, 40, 30, 42, 40, 0, 42], CardArt.WHT, [0, 8])
	for ex: float in [-25.0, 25.0]:
		CardArt._l([ex - 3.6, 28.5, ex + 3.6, 35.5], [], CardArt.INK, 0.8)
		CardArt._l([ex + 3.6, 28.5, ex - 3.6, 35.5], [], CardArt.INK, 0.8)
	_shield(0.0, 0.98, 0.0, -9.0)
	CardArt._l([-37, 14, -43, 5], [], CardArt.ACC, 1.3)
	CardArt._l([37, 14, 43, 5], [], CardArt.ACC, 1.3)

	# 긴 칼 — the part that is new is steel blue, and measured
	CardArt._begin(&"trait:knight:long")
	_sword(45.0, 0.84, -21.0, 17.0, 94.0)
	CardArt._t(45.0, 0.84, -21.0, 17.0)
	CardArt._s([0, -94, 6.5, -80, 7.0, -58, 0, -56.5, -7.0, -58, -6.5, -80], CardArt.ACC, [0, 2, 4])
	CardArt._l([20, -91, 20, -59], [], CardArt.ACC, 1.3)
	CardArt._l([14, -91, 26, -91], [], CardArt.ACC, 1.3)
	CardArt._l([14, -59, 26, -59], [], CardArt.ACC, 1.3)
	CardArt._t()

	# 방패 고쳐 들기 — the sword is down again, the shield is up and shines
	CardArt._begin(&"trait:knight:ready")
	_sword(-138.0, 0.52, -35.0, 18.0)
	CardArt._l([-12, -10, -23, -3, -27, 8], [], CardArt.INK, 1.1)
	CardArt._l([-12, -15, -13, 0, -12, 13], [], CardArt.INK, 1.25)
	CardArt._l([-23, 41, -17, 26, -12, 13, -3, 25, 0, 41], [2], CardArt.INK, 1.2)
	CardArt._l([-12, -10, 0, -3, 12, -4], [], CardArt.INK, 1.1)
	CardArt._oval(-13, -26, 10.0, 10.0, CardArt.WHT)
	_shield(4.0, 0.66, 20.0, 1.0)
	CardArt._l([15, -31, 13, -42], [], CardArt.ACC, 1.5)
	CardArt._l([31, -30, 35, -40], [], CardArt.ACC, 1.5)
	CardArt._l([45, -21, 51, -28], [], CardArt.ACC, 1.5)

	# 막고 바로 베기 — a blocked hit winds the cut back
	CardArt._begin(&"trait:knight:refund")
	CardArt._turn(0, 0, 38, 285, 510, CardArt.ACC)
	_sword(40.0, 0.72, 3.0, 3.0)
	_shield(-8.0, 0.52, -25.0, -23.0)

	# 한 명만 베기 — one alone, cut clean through
	CardArt._begin(&"trait:knight:single")
	CardArt._t(-11.0, 1.55, -9.0, 10.0)
	CardArt._s([-20, 19, -17.5, 5, -12, -9, 0, -13.5, 3.5, -12.8, -12.5, 20.4], CardArt.WHT, [0, 4, 5])
	CardArt._t(5.0, 1.55, 9.0, 7.0)
	CardArt._s([7, -12, 11.5, -9.5, 16.5, 3, 20.5, 19, 5, 21, -8.5, 20.5], CardArt.WHT, [0, 3, 5])
	CardArt._oval(4.5, 1, 2.7, 3.3, CardArt.INK, CardArt.NO)
	CardArt._oval(12, 1, 2.4, 3.2, CardArt.INK, CardArt.NO)
	CardArt._t()
	CardArt._leaf(-23, 48, 27, -48, 8, 0, CardArt.ACC)

	# (handed down) 방패 막기 — one blow stops at it
	CardArt._begin(&"legacy:knight:block")
	_shield(6.0, 0.98, 11.0, 2.0)
	CardArt._burst(-20, -8, 19, 9, 7, CardArt.WHT, 3)
	CardArt._l([-46, -22, -38, -18], [], CardArt.INK, 0.95)
	CardArt._l([-47, -5, -41, -5], [], CardArt.INK, 0.95)
	CardArt._l([-46, 12, -38, 8], [], CardArt.INK, 0.95)

	# 방패 치기 — the shield goes into its face
	CardArt._begin(&"legacy:knight:bash")
	_foe(24, 14, 1.0, 16.0)
	_shield(10.0, 0.74, -10.0, 1.0)
	CardArt._l([-46, -14, -38, -14], [], CardArt.INK, 0.95)
	CardArt._l([-46, 2, -37, 2], [], CardArt.INK, 0.95)
	CardArt._l([-42, 18, -33, 18], [], CardArt.INK, 0.95)

	# 크게 베기 — one wide sweep
	CardArt._begin(&"legacy:knight:cut")
	CardArt._cres(-26, 22, 58, -118, 14, 24, CardArt.ACC)
	_sword(108.0, 0.8, 1.0, 31.0)
