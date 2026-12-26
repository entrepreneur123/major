extends RefCounted
## 소방관 — his pictures: the three skill buttons and the cards only he has. Everything is built once from the
## few things he works with: the nozzle, its water, a drop, somebody who is pushed.

# the nozzle along +x: its collar at the back, the cone, the ring of the mouth
const CONE: Array = [-15, -11.5, 2, -10, 18, -8, 18.4, 8, 2, 10, -15, 11.5]
const COLLAR: Array = [-28, -11, -15, -13, -14.6, 13, -28, 11]
const RING: Array = [17, -11.5, 28, -11.5, 28.4, 11.5, 17, 11.5]


static func icons() -> void:
	# 물대포: the nozzle low on the left, its water across the whole button
	SkillIcons._begin()
	_stream(-34.0, 1.0, Vector2(-0.02, 0.0))
	_nozzle(-34.0, 1.0, Vector2(-0.44, 0.3))
	SkillIcons._end(&"fireman_jet", Pal.FIREMAN)

	# 소방대장: two of them, and the ring round him
	SkillIcons._begin()
	for q: float in [-1.0, 1.0]:
		var side := Vector2(0.17, 0.25) * q
		_stream(-34.0, 0.72, Vector2(0.06, -0.03) + side, q)
		_nozzle(-34.0, 0.76, Vector2(-0.34, 0.24) + side)
	SkillIcons._line(SkillIcons._arc(Vector2(-0.1, 0.06), 0.98, 100.0, 196.0, 18), SkillIcons.R_ACCENT, 0.7, 1.9)
	SkillIcons._end(&"fireman_jet_awake", Pal.FIREMAN)
	SkillIcons._awake[&"fireman_jet"] = &"fireman_jet_awake"

	# handed down: a short one, straight ahead
	SkillIcons._begin()
	_nozzle(0.0, 0.92, Vector2(-0.46, 0.0))
	SkillIcons._line(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.84, 0.0)]), SkillIcons.R_ACCENT, 2.6, 4.4)
	for q: float in [-1.0, 1.0]:
		SkillIcons._line(PackedVector2Array([Vector2(0.34, 0.34 * q), Vector2(0.78, 0.52 * q)]), SkillIcons.R_ACCENT, 0.9, 2.2)
	SkillIcons._end(&"sub_fireman", Pal.FIREMAN)


## The nozzle in the icon's own square, along +x at `deg` 0.
static func _nozzle(deg: float, sc: float, off: Vector2) -> void:
	var r := deg_to_rad(deg)
	for part: Array in [[[-0.42, -0.2, 0.16, -0.14, 0.16, 0.14, -0.42, 0.2], SkillIcons.R_ACCENT], [[-0.62, -0.22, -0.38, -0.25, -0.38, 0.25, -0.62, 0.22], SkillIcons.R_PAPER],
			[[0.12, -0.21, 0.34, -0.21, 0.34, 0.21, 0.12, 0.21], SkillIcons.R_PAPER]]:
		var xy: Array = part[0]
		var pts := PackedVector2Array()
		for i in range(0, xy.size(), 2):
			pts.append(Vector2(xy[i], xy[i + 1]))
		SkillIcons._blob(SkillIcons._xf(pts, r, sc, off), part[1], SkillIcons.R_INK, 1.2)


## The water of it: one thick stroke that widens, a thin one on each side of its end (`only` = on one side).
static func _stream(deg: float, sc: float, off: Vector2, only: float = 0.0) -> void:
	var r := deg_to_rad(deg)
	SkillIcons._line(SkillIcons._xf(PackedVector2Array([Vector2(-0.2, 0.0), Vector2(1.02, 0.0)]), r, sc, off), SkillIcons.R_ACCENT, 2.6 * sc, 6.0 * sc)
	for q: float in [-1.0, 1.0]:
		if q == -only:
			continue
		SkillIcons._line(SkillIcons._xf(PackedVector2Array([Vector2(0.36, 0.36 * q), Vector2(0.86, 0.5 * q)]), r, sc, off), SkillIcons.R_ACCENT, 0.9 * sc, 2.4 * sc)


static func cards() -> void:
	# 벽에 밀어붙이기 — flat against the wall, the water still on him
	CardArt._begin(&"trait:fireman:wall")
	_jet(-46.0, 4.0, 52.0, 12.0)
	CardArt._l([37, -44, 38, 0, 37, 44], [], CardArt.INK, 3.0)
	CardArt._foe(20, 6, 0.98)
	for q: Array in [[27, -28, 21, -43], [16, -29, 4, -41], [28, 40, 22, 47]]:
		CardArt._l(q, [], CardArt.INK, 1.2)

	# 빠른 물대포 — round it goes
	CardArt._begin(&"trait:fireman:turn")
	_noz(-20.0, 0.98, -8.0, 12.0)
	CardArt._arc(-12, 16, 48, 48, -96, -26, CardArt.ACC, 1.7)
	CardArt._tip(32.5, -2.0, 70.0, 1.15, CardArt.ACC, CardArt.ACC)

	# 물의 벽 — a shield that is half water
	CardArt._begin(&"trait:fireman:guard")
	CardArt._t(0.0, 1.08, 0.0, 0.0)
	CardArt._s(CardArt.SHIELD, CardArt.WHT, [0, 2], CardArt.NO)
	CardArt._s([-30.6, -2, -20, -8, -8, -1, 4, -8, 16, -1, 31, -7, 30, 6, 21, 23, 0, 40, -21, 23], CardArt.ACC, [0, 5], CardArt.ACC, 0.4)
	CardArt._s(CardArt.SHIELD, CardArt.NO, [0, 2])
	CardArt._t()
	CardArt._drop(0, -19, 0.3)

	# 더 센 물줄기 — thicker, and a long way
	CardArt._begin(&"trait:fireman:far")
	_jet(-20.0, 0.0, 40.0, 15.0)
	_noz(0.0, 0.7, -29.0, 0.0)
	CardArt._foe(35, 2, 0.6)
	CardArt._l([10, -32, 34, -32], [], CardArt.INK, 1.5)
	CardArt._tip(40, -32, 0.0, 0.95, CardArt.INK, CardArt.INK)
	CardArt._l([-12, -32, 0, -32], [], CardArt.INK, 1.5)

	# 부딪칠수록 빨리 — two of them knock together, and the clock jumps
	CardArt._begin(&"trait:fireman:refund")
	CardArt._foe(-21, 20, 0.8)
	CardArt._foe(21, 20, 0.8)
	CardArt._burst(0, 4, 13, 6, 7, CardArt.ACC, 3)
	CardArt._arc(0, -27, 15, 15, -60, 200, CardArt.INK, 1.5)
	CardArt._tip(9.5, -40.0, 214.0, 0.8, CardArt.INK, CardArt.INK)

	# 흠뻑 젖은 적 — water runs off him
	CardArt._begin(&"trait:fireman:soak")
	CardArt._foe(0, 4, 1.12)
	CardArt._drop(-30, -20, 0.42)
	CardArt._drop(31, -12, 0.42)
	CardArt._drop(-25, 24, 0.3)
	CardArt._drop(27, 27, 0.3)
	CardArt._drop(4, -43, 0.26)

	# 물로 씻어내기 — the fan goes through what they shoot
	CardArt._begin(&"trait:fireman:wipe")
	CardArt._cres(-20, 24, 52, -92, 14, 19, CardArt.ACC)
	CardArt._oval(29, -21, 8.5, 8.5, CardArt.MID)
	for q: Array in [[39, -31, 48, -40], [30, -36, 35, -45], [44, -21, 51, -26]]:
		CardArt._l(q, [], CardArt.INK, 1.4)
	for q: Array in [[-24, 0, 6.0], [-12, 21, 4.4]]:
		CardArt._drop(q[0], q[1], q[2] * 0.05)

	# 젖은 적 노리기 — the drop is the mark
	CardArt._begin(&"trait:fireman:wetdmg")
	CardArt._t(0.0, 1.14, 0.0, 1.0)
	CardArt._s(CardArt.DROP, CardArt.ACC, [0])
	CardArt._t()
	CardArt._oval(0, 13, 16.5, 16.5, CardArt.WHT)
	CardArt._oval(0, 13, 5.5, 5.5, CardArt.INK)

	# handed down · 적시기 — wet feet are slow feet
	CardArt._begin(&"legacy:fireman:wet")
	CardArt._s([-45, 30, -26, 24, 0, 27, 24, 23, 45, 30, 30, 39, 0, 41, -30, 39], CardArt.ACP, [], CardArt.ACC, 1.2)
	CardArt._boot(-2, -2, 1.0)
	CardArt._drop(34, 4, 0.34)
	CardArt._drop(-34, 6, 0.26)

	# handed down · 물벼락 — one slap of water
	CardArt._begin(&"legacy:fireman:spurt")
	CardArt._drop(22, -41, 0.24)
	CardArt._drop(43, 14, 0.24)
	CardArt._t(-28.0, 1.0, 0.0, 0.0)
	_jet(-46.0, 0.0, 78.0, 24.0)
	for q: Array in [[-34, -26, -6, -31], [-34, 26, -6, 31]]:
		CardArt._l(q, [], CardArt.ACC, 1.4)
	CardArt._t()

	# handed down · 물대포 — the nozzle and its water
	CardArt._begin(&"legacy:fireman:jet")
	_jet(-10.0, 0.0, 54.0, 17.0)
	_noz(0.0, 0.92, -22.0, 0.0)
	CardArt._drop(33, -33, 0.26)
	CardArt._drop(37, 34, 0.26)


## The nozzle on a card.
static func _noz(deg: float, sc: float, ox: float, oy: float) -> void:
	CardArt._t(deg, sc, ox, oy)
	CardArt._s(CONE, CardArt.ACC, [0, 2, 3, 5])
	CardArt._s(COLLAR, CardArt.WHT, [0, 1, 2, 3])
	CardArt._s(RING, CardArt.WHT, [0, 1, 2, 3])
	CardArt._t()


## Water along +x from (x, y), `far` long, `half` thick at its end, breaking into three tongues.
static func _jet(x: float, y: float, far: float, half: float) -> void:
	var e := x + far
	CardArt._s([x, y - half * 0.5, x + far * 0.5, y - half * 0.85, e, y - half * 1.15, e - 7.0, y - half * 0.45, e + 3.0, y, e - 7.0, y + half * 0.45,
		e, y + half * 1.15, x + far * 0.5, y + half * 0.85, x, y + half * 0.5], CardArt.ACP, [0, 2, 4, 6, 8], CardArt.ACC, 1.2)
	CardArt._l([x + far * 0.18, y, x + far * 0.72, y], [], CardArt.ACC, 1.1)
