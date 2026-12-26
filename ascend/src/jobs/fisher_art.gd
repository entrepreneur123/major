extends RefCounted
## 낚시꾼 — his pictures: the skill buttons (SkillIcons) and the cards of his own augments and legacies
## (CardArt). The fish, the net and the hook, in the same outlines as in the fight.

const A := preload("res://src/ui/card_art.gd")
const Look := preload("res://src/jobs/fisher_look.gd")

## The net on its way, seen from the side: x = the way it flies, unit size.
static var _CAST: PackedVector2Array = SkillIcons._cr([
	Vector2(-0.86, -0.05), Vector2(-0.58, -0.22), Vector2(-0.24, -0.52), Vector2(0.06, -0.84), Vector2(0.24, -0.92), Vector2(0.30, -0.72), Vector2(0.46, -0.58),
	Vector2(0.44, -0.36), Vector2(0.58, -0.20), Vector2(0.52, 0.0), Vector2(0.58, 0.20), Vector2(0.44, 0.36), Vector2(0.46, 0.58), Vector2(0.30, 0.72),
	Vector2(0.24, 0.92), Vector2(0.06, 0.84), Vector2(-0.24, 0.52), Vector2(-0.58, 0.22), Vector2(-0.86, 0.05)], true, 3)
const _CAST_L: Array = [
	[Vector2(-0.80, -0.02), Vector2(-0.24, -0.22), Vector2(0.44, -0.40)],
	[Vector2(-0.80, 0.02), Vector2(-0.24, 0.22), Vector2(0.44, 0.40)],
	[Vector2(-0.32, -0.44), Vector2(-0.20, -0.20), Vector2(-0.18, 0.0), Vector2(-0.20, 0.20), Vector2(-0.32, 0.44)],
	[Vector2(-0.02, -0.74), Vector2(0.14, -0.38), Vector2(0.20, 0.0), Vector2(0.14, 0.38), Vector2(-0.02, 0.74)],
]


# --- the skill buttons: a unit square, y down ---------------------------------------------------------------------

static func icons() -> void:
	# 그물 던지기: it opens in the air, the cord runs back to his hand
	SkillIcons._begin()
	_cast_i(Vector2(0.10, 0.10), 0.98, 45.0)
	SkillIcons._end(&"fisher_net", Pal.FISHER)

	# 낚시왕: two of them
	SkillIcons._begin()
	_cast_i(Vector2(0.28, -0.24), 0.70, 22.0)
	_cast_i(Vector2(-0.24, 0.30), 0.70, 68.0)
	SkillIcons._end(&"fisher_net_awake", Pal.FISHER)
	SkillIcons._awake[&"fisher_net"] = &"fisher_net_awake"

	# handed down: it has come down over somebody
	SkillIcons._begin()
	SkillIcons._blob(SkillIcons._cr([Vector2(-0.40, 0.56), Vector2(-0.35, 0.18), Vector2(-0.24, -0.12), Vector2(0.0, -0.22), Vector2(0.22, -0.14), Vector2(0.34, 0.16),
		Vector2(0.42, 0.56), Vector2(0.0, 0.60)], true, 5), SkillIcons.R_PAPER, SkillIcons.R_INK, 0.95)
	for x: float in [0.09, 0.27]:
		SkillIcons._dot(Vector2(x, 0.2), 0.062, SkillIcons.R_INK)
	for l in Look.HEAP_L:
		SkillIcons._line(_put(l, 0.86, -1.5, Vector2(0.0, 0.76)), SkillIcons.R_ACCENT, 0.9)
	SkillIcons._blob(_put(Look.HEAP_U, 0.86, -1.5, Vector2(0.0, 0.76)), SkillIcons.R_NONE, SkillIcons.R_INK, 1.15)
	SkillIcons._end(&"sub_net", Pal.FISHER)


## The net in flight, `deg` = the way it flies (its middle at `c`): the cord, the strings running from its top to
## the rim and two across.
static func _cast_i(c: Vector2, sc: float, deg: float) -> void:
	var r := deg_to_rad(deg)
	SkillIcons._line(SkillIcons._xf(SkillIcons._cr([Vector2(-1.22, 0.10), Vector2(-1.04, -0.02), Vector2(-0.84, 0.0)], false, 6), r, sc, c), SkillIcons.R_INK, 1.0)
	var out := SkillIcons._xf(_CAST, r, sc, c)
	SkillIcons._blob(out, SkillIcons.R_PAPER, SkillIcons.R_NONE)
	for l: Array in _CAST_L:
		SkillIcons._line(SkillIcons._xf(SkillIcons._cr(l, false, 5), r, sc, c), SkillIcons.R_ACCENT, 0.9)
	SkillIcons._blob(out, SkillIcons.R_NONE, SkillIcons.R_INK, 1.15)


static func _put(pts: PackedVector2Array, kx: float, ky: float, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(Vector2(q.x * kx, q.y * ky) + off)
	return out


# --- the cards: about -45 .. 45, y down ------------------------------------------------------------------------------

static func cards() -> void:
	_traits()
	_legacies()


static func _traits() -> void:
	# 자주 무는 물고기: one on the hook, the next one behind it
	A._begin(&"trait:fisher:often")
	_fish(-62.0, 0.52, 23, 19, A.PAL)
	A._l([-9, -46, -9, -34], [], A.INK, 0.8)
	_fish(-72.0, 0.70, -15, 5, A.ACP)

	# 안 풀리는 그물: tied up, with a knot on top
	A._begin(&"trait:fisher:hold")
	A._l([-4, -26, -22, -38, -15, -45, -2, -27, 12, -45, 21, -37, 3, -26], [], A.INK, 1.0)
	_bag(0, 9, 1.0)
	A._s([-13, -22, 0, -25, 13, -22, 14, -14.5, 0, -12.5, -14, -15], A.ACC)

	# 뾰족한 바늘: nothing but the hook
	A._begin(&"trait:fisher:sharp")
	_hook(0, 0, 1.0, 0.0)
	A._glint(-27, -20, 13, A.ACC)

	# 바늘 두 개: two at the end of one line
	A._begin(&"trait:fisher:second")
	A._l([0, -46, 0, -31], [], A.INK, 0.8)
	A._l([-19, -13, -14, -23, 0, -31, 15, -23, 21, -8], [], A.INK, 0.8)
	_hook(-19, 10, 0.56, 0.0)
	_hook(21, 15, 0.56, 0.0)

	# 그물 속 때리기: it stays where it is, and gets one more
	A._begin(&"trait:fisher:inside")
	A._foe(-5, 15, 1.05, A.WHT, true)
	_heap(-5, 37, 34, 60)
	A._burst(24, -20, 21, 11, 8, A.ACC, 3)

	# 한 번에 많이: a full net
	A._begin(&"trait:fisher:many")
	A._foe(-17, 1, 0.72, A.WHT, true)
	A._foe(17, 3, 0.72, A.WHT, true)
	A._foe(-1, 21, 0.72, A.WHT, true)
	_heap(0, 41, 42, 76)

	# 그물 치고 버티기: the net is his shield
	A._begin(&"trait:fisher:hide")
	A._s(A.SHIELD, A.WHT, [0, 2, 5], A.NO)
	for x: float in [-13.5, 13.5]:
		A._l([x * 0.98, -31.5, x * 1.14, -4, x * 0.72, 30], [], A.ACC, 0.9)
	A._l([0, -34, 0.6, 0, 0, 38], [], A.ACC, 0.9)
	A._l([-30, -14, 0, -17, 30, -14], [], A.ACC, 0.9)
	A._l([-28.5, 5, 0, 3.5, 28.5, 5], [], A.ACC, 0.9)
	A._l([-20, 22, 0, 22, 20, 22], [], A.ACC, 0.9)
	A._s(A.SHIELD, A.NO, [0, 2, 5], A.INK, 1.15)

	# 힘센 물고기: a flick of its tail, and one is gone
	A._begin(&"trait:fisher:flop")
	_fish(150.0, 0.68, -13, 14, A.ACP, true)
	A._foe(29, -29, 0.72, A.WHT, true)
	A._l([26, 0, 36, -6], [], A.ACC, 1.5)
	A._l([28, 12, 41, 9], [], A.ACC, 1.5)


static func _legacies() -> void:
	# 큰 물고기: down on their heads
	A._begin(&"legacy:fisher:fish")
	A._foe(18, 25, 0.86, A.WHT, true)
	_fish(40.0, 0.70, -5, -10, A.ACP)
	A._l([-43, 6, -33, 15], [], A.ACC, 1.5)
	A._l([-31, 22, -23, 29], [], A.ACC, 1.5)

	# 바늘 던지기: hooked and on its way over
	A._begin(&"legacy:fisher:hook")
	A._foe(18, 13, 1.12)
	A._l([-46, -34, -28, -32, -12, -22], [], A.INK, 0.8)
	_float(-13, -21, 7.5, 32.0)
	A._l([-6, -16, 3, -9, 7, -1, 1, 7, -7, 3], [], A.INK, 1.2)
	A._l([-15, 21, -29, 22], [], A.ACC, 1.5)
	A._l([-13, 32, -33, 33], [], A.ACC, 1.5)

	# 그물 던지기: open, and right over one
	A._begin(&"legacy:fisher:net")
	A._foe(20, 25, 0.86)
	var bx := Vector2.from_angle(deg_to_rad(40.0)) * 41.0
	var by := Vector2(-bx.y, bx.x)
	var c := Vector2(-7, -9)
	A._add(_on(SkillIcons._cr([Vector2(-1.1, 0.14), Vector2(-0.98, 0.0), Vector2(-0.84, 0.0)], false, 6), c, bx, by), A.NO, A.INK, 0.9, false)
	A._add(_on(_CAST, c, bx, by), A.WHT, A.NO, 1.0, true)
	for l: Array in _CAST_L:
		A._add(_on(SkillIcons._cr(l, false, 5), c, bx, by), A.NO, A.ACC, 0.9, false)
	A._add(_on(_CAST, c, bx, by), A.NO, A.INK, 1.1, true)


static func _on(pts: PackedVector2Array, c: Vector2, bx: Vector2, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(c + bx * q.x + by * q.y)
	return out


## The fish of the fight, its mouth pointing along `deg` (clockwise on screen); `over` = its back to the other side.
static func _fish(deg: float, sc: float, x: float, y: float, fill: int, over: bool = false) -> void:
	var bx := Vector2.from_angle(deg_to_rad(deg)) * sc
	var by := Vector2(bx.y, -bx.x) * (-1.0 if over else 1.0)
	var c := Vector2(x, y)
	A._t()
	A._add(_on(Look.FISH_U, c, bx, by), fill, A.INK, 1.0, true)
	A._add(_on(Look.GILL_U, c, bx, by), A.NO, A.INK, 0.8, false)
	A._add(_on(Look.MOUTH_U, c, bx, by), A.NO, A.INK, 0.8, false)
	var eye := c + bx * 38.0 + by * 7.6
	A._oval(eye.x, eye.y, 7.6 * sc, 7.6 * sc, A.WHT, A.INK, 0.8)
	A._oval(eye.x + bx.x * 1.8, eye.y + bx.y * 1.8, 3.1 * sc, 3.1 * sc, A.INK, A.NO)


## The hook, its eye up; about 80 high at scale 1.
static func _hook(x: float, y: float, sc: float, deg: float) -> void:
	A._t(deg, sc, x, y)
	var w := 2.4 if sc > 0.8 else 1.7
	A._l([8, -28, 9, 0, 8, 20, -4, 35, -20, 30, -27, 14, -27, -2], [], A.INK, w)
	A._l([-26.5, -4, -15, 9], [], A.INK, w)
	A._oval(8, -36, 7.5, 7.5, A.WHT, A.INK, w * 0.75)
	A._t()


static func _float(x: float, y: float, r: float, deg: float) -> void:
	A._t(deg, r / 10.0, x, y)
	A._oval(0, 0, 11.5, 10, A.WHT, A.NO)
	A._s([-11.5, 0, 0, 1.5, 11.5, 0, 8, 8, 0, 10.2, -8, 8], A.ACC, [0, 2], A.NO)
	A._oval(0, 0, 11.5, 10, A.NO, A.INK, 1.0)
	A._t()


## The net thrown over somebody: `w` to each side of (x, y) on the floor, `h` high.
static func _heap(x: float, y: float, w: float, h: float) -> void:
	A._t()
	var c := Vector2(x, y)
	var bx := Vector2(w, 0)
	var by := Vector2(0, -h)
	for l in Look.HEAP_L:
		A._add(_on(l, c, bx, by), A.NO, A.ACC, 0.9, false)
	A._add(_on(Look.HEAP_U, c, bx, by), A.NO, A.INK, 1.1, true)


## A bag of net, tied at the top.
static func _bag(x: float, y: float, sc: float) -> void:
	A._t(0.0, sc, x, y)
	var out: Array = [-10, -27, -23, -15, -34, 6, -28, 27, -10, 34, 12, 34, 29, 26, 34, 5, 23, -15, 10, -27]
	A._s(out, A.WHT, [], A.NO)
	A._l([-5, -27, -15, -4, -13, 18, -8, 34], [], A.ACC, 0.9)
	A._l([5, -27, 15, -4, 13, 18, 9, 34], [], A.ACC, 0.9)
	A._l([-27, -8, -12, -4, 12, -4, 27, -8], [], A.ACC, 0.9)
	A._l([-33, 12, -14, 16, 14, 16, 33, 11], [], A.ACC, 0.9)
	A._s(out, A.NO, [], A.INK, 1.1)
	A._t()
