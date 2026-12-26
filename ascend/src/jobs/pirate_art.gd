extends RefCounted
## 해적 — the pictures on the cards of his eight augments (CardArt calls cards() once, while it builds).
## His skill buttons and the three cards he hands down are drawn with the first jobs', in skill_icons.gd
## and card_art.gd; the keg here is that keg. The hand and the roles are CardArt's.


static func icons() -> void:
	pass


## The keg, its fuse lit, its middle at (x, y).
static func _keg(deg: float, sc: float, x: float, y: float, role: int = CardArt.PAL, spark: float = 10.0) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._l([4, -29, 7, -38, 16, -42, 23, -38], [], CardArt.INK, 0.9)
	CardArt._s([-20, -26, 0, -29, 20, -26, 27, 0, 20, 28, 0, 31, -20, 28, -27, 0], role, [0, 2, 4, 6])
	var hoop := CardArt.WHT if role == CardArt.ACC else CardArt.INK
	CardArt._l([-23.5, -12, 0, -14.5, 23.5, -12], [], hoop, 0.9)
	CardArt._l([-23.5, 14, 0, 16.5, 23.5, 14], [], hoop, 0.9)
	CardArt._t()
	var tip := Transform2D(deg_to_rad(deg), Vector2(sc, sc), 0.0, Vector2(x, y)) * Vector2(27, -40)
	CardArt._burst(tip.x, tip.y, spark, spark * 0.46, 6, CardArt.ACC, 4)


## His flintlock, pointing right at 0: barrel, stock with the grip, cock and trigger guard.
static func _gun(deg: float, sc: float, x: float, y: float) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._l([-6, 5, -2, 14, 7, 13, 8, 2], [], CardArt.INK, 0.8)
	CardArt._l([-15, -8, -19, -18, -11, -21], [], CardArt.INK, 1.3)
	CardArt._s([22, -3, 20, 4, 4, 4, -8, 8, -15, 18, -19, 32, -27, 35, -36, 30, -33, 17, -27, 3, -20, -8, -8, -11], CardArt.MID, [0, 1])
	CardArt._s([-14, -12, 12, -12.5, 36, -12, 37, -15, 44, -15, 44.5, 0, 37, 0, 36, -3, 12, -2, -12, -2], CardArt.WHT, [0, 2, 3, 4, 5, 6, 7, 9])
	CardArt._t()


## One of them, leaning by `deg` round its own feet.
static func _foe(x: float, y: float, sc: float, deg: float) -> void:
	var cur := CardArt._cur
	var from := cur.pts.size()
	CardArt._foe(x, y, sc)
	var foot := Vector2(x, y + 20.0 * sc)
	var turn := Transform2D(deg_to_rad(deg), foot) * Transform2D(0.0, -foot)
	for i in range(from, cur.pts.size()):
		cur.pts[i] = turn * cur.pts[i]


## A ball of shot, not quite round.
static func _ball(x: float, y: float, r: float) -> void:
	CardArt._t(0.0, r, x, y)
	CardArt._s([0.02, -1.0, 0.76, -0.68, 1.04, 0.06, 0.7, 0.75, -0.04, 0.98, -0.76, 0.7, -0.97, -0.04, -0.7, -0.73], CardArt.ACC)
	CardArt._t()


static func cards() -> void:
	# 화약통 두 개 — a second, smaller one
	CardArt._begin(&"trait:pirate:twin_keg")
	_keg(-7.0, 0.84, -17.0, 6.0)
	_keg(9.0, 0.62, 23.0, 20.0, CardArt.ACC, 8.0)

	# 두 발 쏘기 — two balls, one behind the other
	CardArt._begin(&"trait:pirate:double_shot")
	_gun(-24.0, 0.84, -21.0, 13.0)
	_ball(24.0, -14.0, 7.0)
	_ball(42.0, -22.0, 7.0)

	# 센 화약 — black powder poured on the fire
	CardArt._begin(&"trait:pirate:strong_powder")
	CardArt._t(24.0, 1.0, 9.0, 18.0)
	CardArt._burst(0, 0, 34, 18, 8, CardArt.ACC, 6)
	CardArt._burst(0, 0, 14, 7, 6, CardArt.WHT, 3)
	CardArt._t(104.0, 0.66, -27.0, -26.0)
	CardArt._s([-20, -8, -8, -15, 8, -15, 20, -8, 26, 14, 16, 31, -16, 31, -26, 14], CardArt.PAL)
	CardArt._s([-11, -17, 0, -14.5, 11, -17, 15, -30, 5, -26, -4, -27, -15, -30], CardArt.WHT, [3, 6])
	CardArt._l([-11, -16, 0, -13, 11, -16], [], CardArt.INK, 1.0)
	CardArt._t()
	for g: Vector2 in [Vector2(0, -23), Vector2(7, -26), Vector2(6, -16), Vector2(13, -19), Vector2(1, -11)]:
		CardArt._oval(g.x, g.y, 2.7, 2.7, CardArt.INK, CardArt.NO)

	# 더 큰 폭발 — the fallen one goes off, and further out than before
	CardArt._begin(&"trait:pirate:wide_pop")
	CardArt._burst(0, 0, 37, 24, 10, CardArt.ACC, 8)
	CardArt._foe(0, 0, 0.8, CardArt.WHT, true)
	for i in 4:
		var a := deg_to_rad(45.0 + 90.0 * float(i))
		CardArt._tip(cos(a) * 49.0, sin(a) * 49.0, 45.0 + 90.0 * float(i), 0.75, CardArt.ACC, CardArt.ACC)

	# 버티며 쏘기 — covered while he shoots
	CardArt._begin(&"trait:pirate:steady")
	CardArt._shield(0.98, -9, 1, false)
	CardArt._burst(38, 2, 12, 6, 6, CardArt.ACC, 2)
	_gun(0.0, 0.8, -4.0, 8.0)

	# 터뜨리고 회복 — the keg that heals
	CardArt._begin(&"trait:pirate:rum")
	_keg(-8.0, 1.02, -5.0, 6.0)
	CardArt._heart(-8.0, 0.5, -5.0, 6.0, CardArt.ACC)

	# 끌어오는 화약통 — a magnet on the keg, and one of them on its way
	CardArt._begin(&"trait:pirate:bait_keg")
	_foe(35, 6, 0.84, -17.0)
	_keg(-5.0, 0.84, -24.0, 8.0)
	CardArt._t(-3.0, 1.12, 1.0, 9.0)
	CardArt._s([13, -17, -2, -17, -14, -11, -18, 0, -14, 11, -2, 17, 13, 17, 13, 7, 1, 7, -6, 4, -8, 0, -6, -4, 1, -7, 13, -7], CardArt.ACC, [0, 6, 7, 13])
	CardArt._s([5, -17, 13, -17, 13, -7, 5, -7], CardArt.PAL, [0, 1, 2, 3])
	CardArt._s([5, 7, 13, 7, 13, 17, 5, 17], CardArt.PAL, [0, 1, 2, 3])
	CardArt._t()

	# 터지면 빨라지기 — off with the blast behind him
	CardArt._begin(&"trait:pirate:blast_run")
	CardArt._burst(-20, 14, 27, 14, 8, CardArt.ACC, 6)
	CardArt._boot(12, -6, 0.86, 16.0)
	CardArt._l([-44, -22, -22, -22], [], CardArt.INK, 0.95)
	CardArt._l([-36, -36, -16, -36], [], CardArt.INK, 0.95)
