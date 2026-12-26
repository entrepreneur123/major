extends RefCounted
## 마법사 — the pictures on the cards of his eight augments (CardArt calls cards() once, while it builds).
## His own skill buttons and the first card he hands down are drawn with the first jobs', in skill_icons.gd and
## card_art.gd; the blast he hands down is here. A bolt is what it is in the fight: a round head with a waving tail; an echo is rings.
## The hand and the roles are CardArt's.


static func icons() -> void:
	# 마력 폭발, handed down: no staff here, so it is the hand that has let go of it, and the orb going down
	SkillIcons._begin()
	for q: Array in [[-0.52, -0.92, -0.3, -0.5], [-0.1, -0.98, -0.04, -0.6], [0.32, -0.9, 0.22, -0.52]]:
		SkillIcons._line(PackedVector2Array([Vector2(q[0], q[1]), Vector2(q[2], q[3])]), SkillIcons.R_ACCENT, 1.9, 0.5)
	SkillIcons._blob(SkillIcons._squircle(Vector2(0.0, 0.02), 0.44, 0.44, 2.0, 0.0, 28), SkillIcons.R_ACCENT, SkillIcons.R_INK, 1.0)
	SkillIcons._dot(Vector2(0.14, -0.14), 0.11, SkillIcons.R_PAPER)
	for q: Array in [[-0.3, 0.66, -0.84, 0.5], [-0.14, 0.78, -0.5, 0.94], [0.3, 0.66, 0.84, 0.5], [0.14, 0.78, 0.5, 0.94]]:
		SkillIcons._line(PackedVector2Array([Vector2(q[0], q[1]), Vector2(q[2], q[3])]), SkillIcons.R_INK, 1.6, 3.0)
	SkillIcons._end(&"sub_mage_blast", Pal.MAGE)


## A bolt flying along `deg`: its head at (x, y) with radius `r`, white in the middle, its tail `tail` long.
static func _bolt(x: float, y: float, deg: float, r: float, tail: float) -> void:
	CardArt._t(deg, 1.0, x, y)
	CardArt._s([r, 0, r * 0.66, -r * 0.76, -r * 0.1, -r, -r * 0.95, -r * 0.62, -tail * 0.6, -r * 0.42, -tail, r * 0.2,
		-tail * 0.55, r * 0.28, -r * 0.95, r * 0.7, -r * 0.1, r * 1.02, r * 0.68, r * 0.76], CardArt.ACC, [5])
	CardArt._oval(r * 0.05, 0, r * 0.52, r * 0.52, CardArt.WHT, CardArt.NO)
	CardArt._t()


## The orb of his staff, with its one glint.
static func _orb(x: float, y: float, r: float) -> void:
	CardArt._oval(x, y, r, r, CardArt.ACC)
	CardArt._oval(x - r * 0.33, y - r * 0.33, r * 0.25, r * 0.25, CardArt.WHT, CardArt.NO)


## The staff from (x0, y0) up to its orb at (x1, y1).
static func _staff(x0: float, y0: float, x1: float, y1: float, r: float) -> void:
	CardArt._l([x0, y0, x1, y1], [], CardArt.INK, 1.7)
	_orb(x1, y1, r)


## One of them, leaning by `deg` round its own feet.
static func _foe(x: float, y: float, sc: float, deg: float) -> void:
	var cur := CardArt._cur
	var from := cur.pts.size()
	CardArt._foe(x, y, sc)
	var foot := Vector2(x, y + 20.0 * sc)
	var turn := Transform2D(deg_to_rad(deg), foot) * Transform2D(0.0, -foot)
	for i in range(from, cur.pts.size()):
		cur.pts[i] = turn * cur.pts[i]


static func cards() -> void:
	# 마력탄 세 발 — three of them, each its own way
	CardArt._begin(&"legacy:mage:fan")
	_bolt(18, -30, -30.0, 11.0, 44.0)
	_bolt(31, 0, 0.0, 11.0, 48.0)
	_bolt(18, 30, 30.0, 11.0, 44.0)

	# 마력 폭발 — it comes down in the middle of them
	CardArt._begin(&"legacy:mage:blast")
	_foe(-33, 22, 0.62, -26.0)
	_foe(33, 22, 0.62, 26.0)
	CardArt._l([-12, -44, -7, -29], [], CardArt.INK, 1.1)
	CardArt._l([12, -45, 8, -29], [], CardArt.INK, 1.1)
	_orb(0, 4, 20.0)

	# 메아리 세 발 — the rings send out three
	CardArt._begin(&"trait:mage:echo_three")
	CardArt._arc(-40, 40, 20, 20, -88, -2, CardArt.INK, 0.8)
	CardArt._arc(-40, 40, 35, 35, -86, -4, CardArt.INK, 0.9)
	CardArt._arc(-40, 40, 50, 50, -84, -6, CardArt.INK, 1.0)
	_orb(-24, -29, 12.0)
	_orb(18, -18, 14.0)
	_orb(29, 24, 12.0)

	# 세 갈래 마법 — a big one, and a small one to each side
	CardArt._begin(&"trait:mage:split")
	_bolt(19, -31, -37.0, 9.5, 40.0)
	_bolt(22, 30, 34.0, 9.5, 40.0)
	_bolt(29, -1, -2.0, 15.0, 70.0)

	# 이어서 맞히기 — one is down, on to the next
	CardArt._begin(&"trait:mage:hop")
	CardArt._foe(-25, 23, 0.86, CardArt.PAL, true)
	CardArt._foe(27, 23, 0.86)
	CardArt._l([-37, 3, -34, -18, -22, -33, -6, -38], [], CardArt.ACC, 1.5)
	_bolt(17, -20, 48.0, 11.0, 30.0)

	# 마법 한 번 더 — the blast, and again a little smaller
	CardArt._begin(&"trait:mage:again")
	CardArt._t(0.0, 1.0, -12.0, -10.0)
	CardArt._burst(0, 0, 37, 20, 7, CardArt.WHT, 5)
	CardArt._t(0.0, 0.6, 27.0, 25.0)
	CardArt._burst(0, 0, 37, 20, 7, CardArt.ACC, 5)
	CardArt._t()
	_orb(-12, -9, 11.0)
	CardArt._oval(27, 25.5, 6.0, 6.0, CardArt.WHT, CardArt.NO)

	# 메아리 보호막 — the echo becomes a shield
	CardArt._begin(&"trait:mage:echo_shield")
	CardArt._shield(0.9, 9, 0, false)
	_orb(9, -3, 12.0)
	CardArt._arc(9, -2, 38, 38, 152, 208, CardArt.INK, 1.0)
	CardArt._arc(9, -2, 50, 50, 155, 205, CardArt.INK, 0.85)

	# 가까운 적 밀치기 — too close: off it goes
	CardArt._begin(&"trait:mage:push")
	_staff(-38, 40, -32, -22, 11.0)
	CardArt._cres(-36, 6, 29, -50, 50, 9, CardArt.WHT)
	CardArt._cres(-36, 6, 48, -43, 43, 11, CardArt.ACC)
	_foe(33, 11, 0.86, 20.0)

	# 걸으면서 스킬 — in the middle of a step, the staff alight
	CardArt._begin(&"trait:mage:walk_cast")
	CardArt._l([-10, 12, -14, 25, -26, 36], [1], CardArt.INK, 1.2)
	CardArt._l([-10, 12, 2, 23, 4, 39], [1], CardArt.INK, 1.2)
	CardArt._l([-9, -14, -11, 0, -10, 12], [], CardArt.INK, 1.25)
	CardArt._l([-9, -9, 7, -1, 24, 4], [], CardArt.INK, 1.1)
	CardArt._l([-9, -9, -21, 0, -20, 10], [], CardArt.INK, 1.1)
	CardArt._oval(-7, -21, 8.6, 8.6, CardArt.WHT)
	CardArt._s([-24, -25, -15, -28, -17, -40, -26, -45, -10, -46, -1, -38, 3, -29, 13, -26, -5, -24], CardArt.INK, [0, 3, 7])
	CardArt._l([-15, -30, -7, -31, 1, -32], [], CardArt.ACC, 1.3)
	_staff(23, 33, 28, -16, 10.0)
	CardArt._l([27, -32, 26, -42], [], CardArt.ACC, 1.3)
	CardArt._l([39, -28, 45, -35], [], CardArt.ACC, 1.3)
	CardArt._l([43, -15, 51, -15], [], CardArt.ACC, 1.3)

	# 메아리 충전 — every echo winds the skill back
	CardArt._begin(&"trait:mage:echo_cd")
	CardArt._turn(0, 0, 38, 285, 510, CardArt.ACC)
	_orb(9, -6, 11.0)
	CardArt._arc(9, -6, 20, 20, 105, 195, CardArt.INK, 1.0)
	CardArt._arc(9, -6, 30, 30, 110, 190, CardArt.INK, 0.85)
