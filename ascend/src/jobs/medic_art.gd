extends RefCounted
## 메딕 — his pictures: the three skill buttons and the cards only he has. Everything is built once from the
## same few things he carries: the bottle, the syringe, the plus, a drop.

const PLUS: Array = [-12, -34, 0, -35.5, 13, -33, 12.6, -12.6, 33.5, -12, 35, 0, 33.6, 13, 12.8, 12.6, 12, 34, -1, 35.4, -13, 33.4, -12.6, 13, -33.4, 12.4, -35.2, -0.6, -33, -13, -12.8, -12.4]
const PLUS_SHARP: Array = [0, 2, 3, 4, 6, 7, 8, 10, 11, 12, 14, 15]
const BOTTLE: Array = [-11, -40, 12, -41, 11, -20, 28, -5, 32, 19, 20, 36, 1, 41, -19, 37, -32, 20, -28, -5, -10.5, -20]
const LIQUID: Array = [-31, 6, -14, 3.4, 2, 7, 18, 4, 31.4, 6.6, 31, 21, 20, 36, 1, 41, -19, 37, -32, 20]


static func icons() -> void:
	# 약병 던지기: a bottle on its way, end over end
	SkillIcons._begin()
	SkillIcons._line(SkillIcons._arc(Vector2(0.52, 0.98), 1.42, 203.0, 172.0, 14), SkillIcons.R_ACCENT, 2.6, 0.4)
	SkillIcons._line(SkillIcons._arc(Vector2(0.52, 0.98), 1.06, 196.0, 170.0, 10), SkillIcons.R_ACCENT, 2.2, 0.4)
	_flask(34.0, 0.96, Vector2(0.16, -0.08))
	SkillIcons._end(&"medic_bottle", Pal.MEDIC)

	# 구급대장: three at once, out of one hand
	SkillIcons._begin()
	_flask(-46.0, 0.72, Vector2(-0.5, 0.1))
	_flask(46.0, 0.72, Vector2(0.5, 0.1))
	_flask(0.0, 0.8, Vector2(0.0, -0.12))
	SkillIcons._end(&"medic_bottle_awake", Pal.MEDIC)
	SkillIcons._awake[&"medic_bottle"] = &"medic_bottle_awake"

	# handed down: it comes down on its neck and splashes
	SkillIcons._begin()
	_flask(152.0, 0.84, Vector2(0.02, -0.24))
	for q: Array in [[-0.34, 0.6, -0.86, 0.36], [0.34, 0.62, 0.86, 0.4], [-0.16, 0.74, -0.42, 0.94], [0.2, 0.74, 0.46, 0.94]]:
		SkillIcons._line(PackedVector2Array([Vector2(q[0], q[1]), Vector2(q[2], q[3])]), SkillIcons.R_ACCENT, 1.5, 3.0)
	SkillIcons._end(&"sub_medic_bottle", Pal.MEDIC)


## The bottle in the icon's own square; `deg` 0 = upright.
static func _flask(deg: float, sc: float, off: Vector2) -> void:
	var r := deg_to_rad(deg)
	var glass := SkillIcons._cr([Vector2(-0.2, -0.76), Vector2(0.21, -0.77), Vector2(0.2, -0.38), Vector2(0.52, -0.08), Vector2(0.59, 0.36),
		Vector2(0.36, 0.7), Vector2(0.01, 0.78), Vector2(-0.36, 0.71), Vector2(-0.6, 0.38), Vector2(-0.51, -0.09), Vector2(-0.19, -0.38)], true, 5)
	SkillIcons._blob(SkillIcons._xf(glass, r, sc, off), SkillIcons.R_PAPER, SkillIcons.R_PAPER, 0.4)
	var wet := SkillIcons._cr([Vector2(-0.56, 0.1), Vector2(-0.2, 0.05), Vector2(0.2, 0.12), Vector2(0.55, 0.08), Vector2(0.58, 0.38),
		Vector2(0.36, 0.7), Vector2(0.01, 0.78), Vector2(-0.36, 0.71), Vector2(-0.59, 0.38)], true, 5)
	SkillIcons._blob(SkillIcons._xf(wet, r, sc, off), SkillIcons.R_ACCENT, SkillIcons.R_ACCENT, 0.3)
	# the outline last, so the liquid never runs over it
	var ring := SkillIcons._xf(glass, r, sc, off)
	ring.append(ring[0])
	SkillIcons._line(ring, SkillIcons.R_INK, 1.3)
	SkillIcons._line(SkillIcons._xf(PackedVector2Array([Vector2(-0.19, -0.86), Vector2(0.2, -0.87)]), r, sc, off), SkillIcons.R_INK, 3.0)


static func cards() -> void:
	# 꼼꼼한 치료 — more of the life comes back
	CardArt._begin(&"trait:medic:more")
	CardArt._t(-4.0, 1.12, -2.0, 1.0)
	CardArt._s(CardArt.HEART, CardArt.WHT, [0, 5])
	_plus(4.0, 0.56, -2.0, -2.0, CardArt.ACC)

	# 빠른 치료 — the clock runs a shorter way
	CardArt._begin(&"trait:medic:fast")
	CardArt._oval(-6, 5, 33, 34, CardArt.WHT)
	CardArt._s([-6, 5, -5, -26, 12, -21, 24, -8, 27, 6], CardArt.ACP, [0, 1, 4], CardArt.NO)
	CardArt._l([-6, -20, -6, 5, 17, 6], [1], CardArt.INK, 1.3)
	CardArt._l([-13, -37, 1, -37.6], [], CardArt.INK, 1.7)
	_plus(6.0, 0.5, 28.0, -27.0, CardArt.ACC)

	# 치료하고 밀치기 — it works, and they go
	CardArt._begin(&"trait:medic:shove")
	_plus(0.0, 0.6, 0.0, -1.0, CardArt.ACC)
	CardArt._foe(-36, 10, 0.62)
	CardArt._foe(36, 10, 0.62)
	for q: float in [-1.0, 1.0]:
		CardArt._l([15.0 * q, -31, 31.0 * q, -31], [], CardArt.INK, 1.3)
		CardArt._tip(36.0 * q, -31, 0.0 if q > 0.0 else 180.0, 0.85, CardArt.INK, CardArt.INK)

	# 급한 손 — jab, jab, jab
	CardArt._begin(&"trait:medic:hurry")
	_syringe(0.0, 0.92, 8.0, 1.0, 15.0)
	CardArt._l([-24, -26, 14, -27], [], CardArt.ACC, 1.4)
	CardArt._l([-38, 27, 2, 28], [], CardArt.ACC, 1.4)
	CardArt._l([-10, 39, 20, 38.6], [], CardArt.ACC, 1.1)

	# 옮는 독 — from the one that fell to the next
	CardArt._begin(&"trait:medic:spread")
	CardArt._foe(-26, 20, 0.92, CardArt.PAL, true)
	CardArt._foe(24, 20, 0.92)
	CardArt._l([-26, -4, -20, -24, -6, -32, 6, -28], [], CardArt.ACC, 1.3)
	CardArt._tip(9, -25, 44.0, 0.85, CardArt.ACC, CardArt.ACC)
	CardArt._drop(27, -9, 0.4)

	# 오래가는 독 — a drop with a long time to go
	CardArt._begin(&"trait:medic:last")
	CardArt._t(0.0, 1.12, 0.0, 1.0)
	CardArt._s(CardArt.DROP, CardArt.ACC, [0])
	CardArt._t()
	CardArt._oval(0, 13, 16.5, 17, CardArt.WHT)
	CardArt._l([0, 2, 0, 13, 9, 17], [1], CardArt.INK, 1.1)

	# 독 탄 약병 — a drop of the other stuff goes in as well
	CardArt._begin(&"trait:medic:taint")
	_bottle(0.0, 0.8, -4.0, 14.0)
	CardArt._t(0.0, 0.44, -4.0, -36.0)
	CardArt._s(CardArt.DROP, CardArt.ACC, [0])
	for q: Array in [[24, -20, 5.0], [33, -5, 3.6]]:
		CardArt._t()
		CardArt._oval(q[0], q[1], q[2], q[2], CardArt.WHT)

	# 힘 빠지는 약 — its blade hangs
	CardArt._begin(&"trait:medic:weak")
	CardArt._s([-21, 17, -22, -8, -17, -27, -2, -37, 15, -34, 25, -20, 30, 5, 17, -6, 12, -17, 5, -23, -3, -20, -8, -8, -8, 17], CardArt.WHT, [0, 6, 12])
	CardArt._s([-33, 15, -24, 18, -15, 17, -6, 18, 3, 15, 4.5, 21, -6, 24.5, -15, 23.5, -24, 24.5, -34.5, 21], CardArt.PAL)
	CardArt._s([-18.6, 24, -11.4, 24, -11.8, 37, -18.2, 37], CardArt.MID, [0, 1, 2, 3])
	CardArt._oval(-15, 41, 5.4, 5.0, CardArt.WHT)
	CardArt._drop(31, 22, 0.36)
	CardArt._drop(20, 39, 0.24)

	# handed down · 응급 치료 — the bag
	CardArt._begin(&"legacy:medic:care")
	CardArt._l([-15, -22, -13, -38, 0, -41, 13, -38, 15, -22], [], CardArt.INK, 1.7)
	CardArt._s([-38, -20, -20, -24, 0, -25, 20, -24, 37, -20.6, 41, 6, 37, 33, 0, 37, -37, 33.6, -41, 6], CardArt.WHT)
	_plus(0.0, 0.58, 0.0, 6.0, CardArt.ACC)

	# handed down · 독 묻히기 — the blade is wet
	CardArt._begin(&"legacy:medic:poison")
	CardArt._sword(38.0, 1.04, -3.0, 1.0)
	CardArt._t(38.0, 1.04, -3.0, 1.0)
	CardArt._s([0, -44, 6.5, -30, 7.1, -9, 3, -15, -1, -8, -5, -16, -7, -11, -6.5, -30], CardArt.ACC, [0])
	CardArt._t()
	CardArt._drop(34, 0, 0.34)
	CardArt._drop(20, 22, 0.24)

	# handed down · 약병 던지기 — it bursts
	CardArt._begin(&"legacy:medic:bottle")
	CardArt._s([-44, 20, -30, 9, -33, -9, -16, -4, -4, -17, 7, -4, 25, -11, 27, 8, 44, 19, 27, 27, 21, 41, 3, 34, -15, 42, -23, 30], CardArt.ACP, [], CardArt.ACC, 1.3)
	_bottle(142.0, 0.66, 5.0, -8.0)


static func _plus(deg: float, sc: float, ox: float, oy: float, fill: int) -> void:
	CardArt._t(deg, sc, ox, oy)
	CardArt._s(PLUS, fill, PLUS_SHARP)
	CardArt._t()


## The bottle, `deg` 0 = upright.
static func _bottle(deg: float, sc: float, ox: float, oy: float) -> void:
	CardArt._t(deg, sc, ox, oy)
	CardArt._s(BOTTLE, CardArt.WHT, [], CardArt.NO)
	CardArt._s(LIQUID, CardArt.ACC, [], CardArt.NO)
	CardArt._s(BOTTLE, CardArt.NO)
	CardArt._l([-11, -44, 12, -45], [], CardArt.INK, 2.4)
	CardArt._t()


## The syringe along +x, the middle of its glass at (ox, oy); `pull` = how far the plunger is out.
static func _syringe(deg: float, sc: float, ox: float, oy: float, pull: float) -> void:
	CardArt._t(deg, sc, ox, oy)
	CardArt._l([-24.0 - pull, 0, -22, 0], [], CardArt.INK, 1.7)
	CardArt._l([25, 0, 44, 0.2], [], CardArt.INK, 0.9)
	CardArt._s([-22, -11.6, 0, -12.4, 19, -11, 24, -5, 24.4, 5, 19, 11.4, 0, 12.2, -22, 11.8], CardArt.WHT, [0, 7])
	CardArt._s([-3, -11.8, 8, -12, 19, -10.6, 23.4, -5, 23.8, 5, 19, 11, 8, 11.8, -3, 11.6], CardArt.ACC, [0, 7])
	CardArt._l([-22, -19, -23, 0, -22, 19], [], CardArt.INK, 1.6)
	CardArt._l([-24.0 - pull, -12, -25.4 - pull, 0, -24.0 - pull, 12], [], CardArt.INK, 1.8)
	CardArt._t()
