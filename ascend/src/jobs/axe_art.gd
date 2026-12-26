extends RefCounted
## 집행자 — his pictures: the button of 내려찍기 (before and after the awakening, and as a sub skill), and one
## for every card. Built with the helpers of SkillIcons and CardArt; the axe in them is the axe he holds.

const Icons := preload("res://src/ui/skill_icons.gd")
const Look := preload("res://src/jobs/axe_look.gd")


# === buttons (−1 .. 1, y down) ==================================================================================

static func icons() -> void:
	# coming down: the axe at the end of its arc, the ground flying up
	Icons._begin()
	_crescent(Vector2(-0.6, 0.36), 1.27, -96.0, -20.0, 4.6)
	_icon_axe(Vector2(-0.96, -0.14), 10.0, 0.0235, false)
	_ground([Vector2(-0.6, 0.84), Vector2(-0.42, 0.62), Vector2(0.86, 0.84), Vector2(0.68, 0.62)])
	Icons._end(&"axe_slam", Pal.AXE)

	# awakened: two blades
	Icons._begin()
	_crescent(Vector2(-0.22, 0.4), 1.2, -140.0, -62.0, 4.2)
	_icon_axe(Vector2(-0.88, 0.1), 5.0, 0.0205, true)
	_ground([Vector2(-0.6, 0.86), Vector2(-0.42, 0.64), Vector2(0.84, 0.86), Vector2(0.66, 0.64)])
	Icons._end(&"axe_slam_awake", Pal.AXE)
	Icons._awake[&"axe_slam"] = &"axe_slam_awake"

	# on another job: the axe alone, falling
	Icons._begin()
	_icon_axe(Vector2(-0.34, -0.86), 62.0, 0.0215, false)
	for x: float in [-0.62, 0.12]:
		Icons._line(PackedVector2Array([Vector2(x, -0.94), Vector2(x + 0.02, -0.5 if x < 0.0 else -0.6)]), Icons.R_ACCENT, 1.7, 0.9)
	_ground([Vector2(-0.62, 0.92), Vector2(-0.44, 0.7), Vector2(0.72, 0.94), Vector2(0.54, 0.74)])
	Icons._end(&"sub_axe", Pal.AXE)


## The way the axe came: thickest a little before its end, pointed at both ends.
static func _crescent(c: Vector2, r: float, a0: float, a1: float, w: float) -> void:
	var n := 14
	for i in n:
		var u := float(i) / float(n)
		var v := float(i + 1) / float(n)
		Icons._line(Icons._arc(c, r, lerpf(a0, a1, u), lerpf(a0, a1, v), 2), Icons.R_ACCENT, _belly(u) * w, _belly(v) * w)


static func _belly(u: float) -> float:
	return maxf(0.12, pow(sin(PI * pow(u, 1.3)), 0.9))


## The axe of axe_look.gd: its leading fist at `at`, the handle pointing `deg` below level to the right.
static func _icon_axe(at: Vector2, deg: float, sc: float, twin: bool) -> void:
	var rot := deg_to_rad(deg)
	Icons._line(Icons._xf(PackedVector2Array([Vector2(-6.0, 0.0), Vector2(Look.TOP, 0.0)]), rot, sc, at), Icons.R_INK, 1.9)
	var blade := Look.BLADE_U
	if twin:
		var other := PackedVector2Array()
		for q in blade:
			other.append(Vector2(q.x, -q.y))
		Icons._blob(Icons._xf(other, rot, sc, at), Icons.R_PAPER, Icons.R_INK, 1.05)
	Icons._blob(Icons._xf(blade, rot, sc, at), Icons.R_PAPER, Icons.R_INK, 1.05)


## Two short strokes thrown up from the ground: pairs of points, foot first.
static func _ground(p: Array) -> void:
	for i in range(0, p.size(), 2):
		Icons._line(PackedVector2Array([p[i], p[i + 1]]), Icons.R_INK, 0.7, 1.5)


# === cards (100 x 100, y down) ====================================================================================

static func cards() -> void:
	var c := CardArt

	# 빠른 처형 — the axe is already on a life bar that still has some left
	c._begin(&"trait:axe:early")
	_bar(0, 30, 41, 0.42)
	_axe(-120, 0.86, 9, -14, c.WHT, -1.0)

	# 다시 찍을 힘 — round again
	c._begin(&"trait:axe:refund")
	c._arc(0, 2, 39, 38, -40, 252, c.ACC, 2.3)
	c._tip(-7, -36, -14, 1.35, c.ACC, c.INK)
	_axe(28, 0.74, -7, 4, c.WHT)

	# 퍼지는 도끼질 — it goes on into the ones around
	c._begin(&"trait:axe:ring")
	c._arc(0, 4, 40, 33, 150, 212, c.ACC, 2.0)
	c._arc(0, 4, 40, 33, -32, 30, c.ACC, 2.0)
	c._arc(0, 4, 40, 33, 62, 118, c.ACC, 2.0)
	c._foe(-3, 15, 0.86)
	_axe(126, 0.66, -7, -21, c.WHT)

	# 정예도 처형 — even the one with the crown
	c._begin(&"trait:axe:elite")
	c._foe(-17, 19, 1.12)
	c._s([-35, -4, -37, -23, -26, -13, -17, -28, -8, -13, 3, -23, 1, -4, -17, -7], c.WHT, [0, 1, 2, 3, 4, 5, 6])
	_axe(20, 0.86, 28, 9, c.ACC, -1.0)

	# 다음 적에게 — his hood, running
	c._begin(&"trait:axe:rush")
	_hood(1.75, 12, 2)
	c._l([-46, -14, -26, -15], [], c.INK, 1.2)
	c._l([-42, 4, -22, 3], [], c.INK, 1.2)
	c._l([-46, 22, -20, 21], [], c.INK, 1.2)

	# 넓게 내려찍기 — the blade in the ground, the strokes far out
	c._begin(&"trait:axe:wide")
	c._arc(0, 32, 45, 14, 20, 74, c.ACC, 2.2)
	c._arc(0, 32, 45, 14, 106, 160, c.ACC, 2.2)
	c._arc(0, 32, 45, 14, 188, 226, c.ACC, 2.2)
	c._arc(0, 32, 45, 14, 314, 352, c.ACC, 2.2)
	_axe(118, 0.94, -10, -6, c.WHT)

	# 버티며 찍기 — behind a shield while it is up
	c._begin(&"trait:axe:guard")
	c._t(0, 0.98, -8, 10)
	c._s(c.SHIELD, c.ACC, [0, 2, 5])
	c._t()
	_axe(26, 0.98, 6, -2, c.WHT)

	# 약해진 적 노리기 — a heart half empty
	c._begin(&"trait:axe:weak")
	c._heart(0, 1.0, 2, 13, c.WHT)
	c._t(0, 1.0, 2, 13)
	c._s([-31, 0, -14, 4, 4, -2, 30, 2, 14, 22, 0, 36, -15, 22], c.ACC, [0, 3, 5])
	c._t()
	_axe(126, 0.68, -3, -27, c.WHT)

	# --- on another job ---

	# 처형 — one stroke down through him
	c._begin(&"legacy:axe:line")
	c._foe(0, 8, 1.35)
	c._leaf(12, -46, -10, 46, 15, 0, c.ACC)

	# 떨어지는 도끼 — out of the air
	c._begin(&"legacy:axe:fall")
	_axe(150, 0.86, -2, -2, c.WHT)
	c._l([-30, -44, -28, -20], [], c.ACC, 1.8)
	c._l([-8, -46, -7, -34], [], c.ACC, 1.8)
	c._l([26, -44, 25, -14], [], c.ACC, 1.8)

	# 내려찍기 — the leap's arc and the axe at its end
	c._begin(&"legacy:axe:slam")
	c._cres(-12, 24, 48, -112, -8, 15, c.ACC)
	_axe(96, 0.86, -8, 16, c.WHT)
	c._l([-18, 45, -11, 37], [], c.INK, 1.2)
	c._l([49, 45, 44, 37], [], c.INK, 1.2)


## The axe, standing: `deg` turns it clockwise, (ox, oy) = the middle of the handle, `flip` = -1: its blade
## on the other side.
static func _axe(deg: float, sc: float, ox: float, oy: float, fill: int, flip: float = 1.0) -> void:
	var c := CardArt
	c._t(deg, sc, ox, oy)
	c._l([0, 44, 0.6, 10, 0, -44], [], c.INK, 2.1)
	c._s(_side([-5.6, -23, -6.4, -31, -5.6, -39, 4, -39.4, 14.6, -43, 24.6, -51, 31.4, -43.6, 34, -32, 32.4, -21, 27.6, -12.4, 17, -19.4, 6, -22.8], flip),
		fill, [0, 2, 5, 9])
	if fill == c.WHT:
		c._l(_side([21.4, -45, 25.6, -39, 27, -32, 25.6, -24, 22.4, -18], flip), [], c.MID, 0.7)
	c._t()


static func _side(xy: Array, flip: float) -> Array:
	var out := xy.duplicate()
	for i in range(0, out.size(), 2):
		out[i] = float(out[i]) * flip
	return out


## A life bar with `left` of it still there.
static func _bar(ox: float, oy: float, half: float, left: float) -> void:
	var c := CardArt
	c._t(0, 1.0, ox, oy)
	c._s([-half, -9, 0, -9.6, half, -9, half + 3, 0, half, 9, 0, 9.4, -half, 9, -half - 3, 0], c.WHT)
	var x := -half + 2.0 * half * left
	c._s([-half, -9, (x - half) * 0.5, -9.4, x, -9, x + 2.0, 0, x, 9, (x - half) * 0.5, 9.3, -half, 9, -half - 3, 0], c.ACC, [2, 4])
	c._t()


## His hood from the side, empty of anything but the head.
static func _hood(sc: float, ox: float, oy: float) -> void:
	var c := CardArt
	c._t(6, sc, ox, oy)
	c._oval(0, 0, 10.4, 10.8, c.WHT)
	var xy: Array = []
	for i in range(0, Look.HOOD_B.size(), 3):
		xy.append(Look.HOOD_B[i].x)
		xy.append(-Look.HOOD_B[i].y)
	c._s(xy, c.ACC, [6])
	c._t()
