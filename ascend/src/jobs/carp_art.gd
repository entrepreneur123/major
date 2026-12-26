extends RefCounted
## 목수 — his pictures: the button of 못 발사대 (before and after the awakening, and as a sub skill), and one for
## every card. Built with the helpers of SkillIcons and CardArt; the launcher, the hammer and the hat in them are the
## ones of the fight (carp_look.gd).

const Icons := preload("res://src/ui/skill_icons.gd")
const Look := preload("res://src/jobs/carp_look.gd")
const Gun := preload("res://src/jobs/carp_gun.gd")


# === buttons (-1 .. 1, y down) ===================================================================================

static func icons() -> void:
	# it shoots
	Icons._begin()
	_icon_gun(Vector2(-0.34, 0.76), 0.0205, 1.0, 0.8)
	_icon_nail(Vector2(0.68, -0.1), 0.0, 0.0225)
	Icons._end(&"carp_gun", Pal.CARP)

	# awakened: two of them
	Icons._begin()
	_icon_gun(Vector2(-0.34, 0.5), 0.0165, -1.0, 0.9)
	_icon_gun(Vector2(0.3, 0.84), 0.0165, 1.0, 0.9)
	Icons._end(&"carp_gun_awake", Pal.CARP)
	Icons._awake[&"carp_gun"] = &"carp_gun_awake"

	# on another job: the launcher and the hammer that builds it
	Icons._begin()
	_icon_gun(Vector2(0.14, 0.86), 0.019, 1.0, 0.0)
	_icon_hammer(Vector2(-0.88, -0.29), 116.0, 0.0205)
	Icons._end(&"sub_carp", Pal.CARP)


static func _icon_gun(at: Vector2, sc: float, side: float, level: float) -> void:
	for i in 3:
		var a := Gun.HUB
		var b := Gun.FEET[i]
		Icons._line(PackedVector2Array([at + Vector2(a.x * side, a.y) * sc, at + Vector2((a.x + b.x) * 0.5 + (b.x - a.x) * 0.06, (a.y + b.y) * 0.5) * Vector2(side, 1.0) * sc,
			at + Vector2(b.x * side, b.y) * sc]), Icons.R_INK, 1.35 if i > 0 else 1.1)
	var foot := Vector2(0.0, Look.PIVOT.y - 5.0)
	Icons._blob(_part(Look.HOPPER_U, foot, 0.0, side, sc, at), Icons.R_PAPER, Icons.R_NONE, 0.0)
	if level > 0.0:
		Icons._blob(_part(_nails_in(level), foot, 0.0, side, sc, at), Icons.R_ACCENT, Icons.R_NONE, 0.0)
	Icons._blob(_part(Look.HOPPER_U, foot, 0.0, side, sc, at), Icons.R_NONE, Icons.R_INK, 1.0)
	Icons._blob(_part(Look.BARREL_U, Look.PIVOT, 0.0, side, sc, at), Icons.R_PAPER, Icons.R_INK, 1.0)


static func _icon_nail(at: Vector2, deg: float, sc: float) -> void:
	Icons._blob(Icons._xf(_nail_u(), deg_to_rad(deg), sc, at), Icons.R_ACCENT, Icons.R_ACCENT, 0.5)


## The hammer with the end of its handle at `at`; `deg` as in the fight (90 = forward, 180 = up).
static func _icon_hammer(at: Vector2, deg: float, sc: float) -> void:
	var a := deg_to_rad(deg)
	var along := Vector2(sin(a), cos(a)) * sc
	var edge := Vector2(-cos(a), sin(a)) * sc
	var o := at - along * -15.0
	Icons._blob(_on(Look.HANDLE_U, o, along, edge), Icons.R_PAPER, Icons.R_INK, 0.95)
	Icons._blob(_on(Look.HEAD_U, o + along * Look.HEAD, along, edge), Icons.R_ACCENT, Icons.R_INK, 1.05)


# --- shapes both kinds of picture use ------------------------------------------------------------------------------

static func _on(pts: PackedVector2Array, o: Vector2, bx: Vector2, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(o + bx * q.x + by * q.y)
	return out


## A part of the launcher at `o` (its own space), turned by `deg`, the whole mirrored by `side`, scaled and moved.
static func _part(pts: PackedVector2Array, o: Vector2, deg: float, side: float, sc: float, at: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		var v := o + q.rotated(deg_to_rad(deg))
		out.append(at + Vector2(v.x * side, v.y) * sc)
	return out


## The filled part of the hopper (every point once: the cards draw a line round it).
static func _nails_in(level: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var top := lerpf(Look.HOP_FOOT, Look.HOP_TOP, level)
	var cut := PackedVector2Array()
	for q in Look.filled(level):
		if q.y > top + 0.1:
			out.append(q)
		else:
			cut.append(q)
	if cut.size() > 1:
		var lo := INF
		var hi := -INF
		for q in cut:
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
		# (the outline starts at the foot, on the left)
		var at := 0
		while at < out.size() and out[at].x < 0.0:
			at += 1
		out.insert(at, Vector2(hi, top))
		out.insert(at, Vector2(lo, top))
	return out


## A nail pointing right, its middle at 0.
static func _nail_u() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-13.0, -5.6), Vector2(-9.6, -5.6), Vector2(-9.4, -2.3), Vector2(6.0, -1.9), Vector2(13.0, 0.0), Vector2(6.0, 1.9),
		Vector2(-9.4, 2.3), Vector2(-9.6, 5.6), Vector2(-13.0, 5.6)])


# === cards (100 x 100, y down) ====================================================================================

static func cards() -> void:
	var c := CardArt

	# 튼튼한 발사대 — full to the brim, and time on the clock
	c._begin(&"trait:carp:stay")
	_gun(-9, 43, 1.18, 0, 1.0)
	c._oval(29, -23, 16, 16, c.WHT)
	c._l([29, -33, 29, -23, 37, -19], [1], c.ACC, 1.5)

	# 뚫고 가는 못 — through the first, at the second
	c._begin(&"trait:carp:pierce")
	c._foe(-20, 4, 1.12)
	c._foe(31, 4, 1.0)
	_nail(-9, 17, 0, 1.95, c.ACC)
	c._l([-46, 11, -41, 11], [], c.INK, 1.2)
	c._l([-47, 27, -41, 27], [], c.INK, 1.2)

	# 와르르 — it flies to pieces
	c._begin(&"trait:carp:burst")
	c._burst(0, 3, 37, 19, 8, c.ACC, 4)
	_plank(-29, -29, 42, 1.0)
	_plank(31, -26, -38, 1.0)
	_plank(29, 32, 36, 1.0)
	_plank(-30, 31, -44, 1.0)

	# 발사대 곁에서 — a shield beside it
	c._begin(&"trait:carp:near")
	_gun(-14, 43, 1.18, 0, 0.7)
	c._t(0, 0.66, 24, 16)
	c._s(c.SHIELD, c.ACC, [0, 2, 5])
	c._t()

	# 더 긴 못 — a long one, right through him
	c._begin(&"trait:carp:stun")
	c._foe(-2, 20, 1.36, c.WHT, true)
	_long_nail(-15, -34, 1.45, 72)

	# 짓는 동안 버티기 — the hat over the shield
	c._begin(&"trait:carp:guard")
	c._t(0, 0.86, 0, 14)
	c._s(c.SHIELD, c.WHT, [0, 2, 5])
	c._t()
	_hammer(0, 18, 38, 0.72, c.MID)
	_hat(-3, -14, 1.75)

	# 다음 발사대 — round again
	c._begin(&"trait:carp:refund")
	c._arc(0, 2, 41, 40, -46, 250, c.ACC, 2.3)
	c._tip(-9, -36, -16, 1.35, c.ACC, c.INK)
	_gun(-5, 28, 0.62, 0, 0.6)

	# 큰 못 — one of them is big
	c._begin(&"trait:carp:big")
	_nail(4, 2, -24, 3.1, c.ACC)
	_nail(-24, -28, -24, 1.35, c.WHT)
	_nail(26, 32, -24, 1.35, c.WHT)

	# --- on another job ---

	# 못 박기 — the hammer on its way down
	c._begin(&"legacy:carp:nail")
	_long_nail(-19, 12, 1.35, 30)
	c._l([-44, 41, -20, 42, 20, 40.5, 44, 42], [], c.INK, 1.3)
	_hammer(10, -12, 96, 0.98, c.ACC)
	c._l([-40, 2, -34, 7], [], c.INK, 1.2)
	c._l([2, 7, -4, 11], [], c.INK, 1.2)

	# 못 뿌리기 — three at once
	c._begin(&"legacy:carp:fan")
	_nail(-4, -29, -30, 1.85, c.ACC)
	_nail(16, 2, 0, 1.85, c.ACC)
	_nail(-4, 33, 30, 1.85, c.ACC)

	# 못 발사대 — it shoots
	c._begin(&"legacy:carp:gun")
	_gun(-19, 43, 1.2, 0, 0.8)
	_nail(35, -7.5, 0, 1.0, c.ACC)


## The launcher, its feet at (x, y); `deg` = where the barrel points (0 = right), `level` = how full it is.
static func _gun(x: float, y: float, sc: float, deg: float, level: float) -> void:
	var c := CardArt
	var at := Vector2(x, y)
	for i in 3:
		var a := Gun.HUB * sc + at
		var b := Gun.FEET[i] * sc + at
		c._l([a.x, a.y, (a.x + b.x) * 0.5 + (b.x - a.x) * 0.08, (a.y + b.y) * 0.5, b.x, b.y], [], c.INK, 1.5 if i > 0 else 1.2)
	var foot := Vector2(0.0, Look.PIVOT.y - 5.0)
	c._add(_part(Look.HOPPER_U, foot, 0.0, 1.0, sc, at), c.WHT, c.NO, 1.0, true)
	if level > 0.0:
		c._add(_part(_nails_in(level), foot, 0.0, 1.0, sc, at), c.ACC, c.ACC, 0.4, true)
	c._add(_part(Look.HOPPER_U, foot, 0.0, 1.0, sc, at), c.NO, c.INK, 1.0, true)
	c._add(_part(Look.BARREL_U, Look.PIVOT, deg, 1.0, sc, at), c.WHT, c.INK, 1.0, true)


## The hammer, its middle at (x, y); `deg` as in the fight (90 = forward, 180 = up).
static func _hammer(x: float, y: float, deg: float, sc: float, role: int) -> void:
	var c := CardArt
	var a := deg_to_rad(deg)
	var along := Vector2(sin(a), cos(a)) * sc
	var edge := Vector2(-cos(a), sin(a)) * sc
	var o := Vector2(x, y) - along * 12.0
	c._add(_on(Look.HANDLE_U, o, along, edge), c.WHT, c.INK, 0.95, true)
	c._add(_on(Look.HEAD_U, o + along * Look.HEAD, along, edge), role, c.INK, 1.0, true)


## The hard hat, the middle of the head it sits on at (x, y).
static func _hat(x: float, y: float, sc: float) -> void:
	var c := CardArt
	var o := Vector2(x, y)
	var fw := Vector2(sc, 0.0)
	var up := Vector2(0.0, -sc)
	c._add(_on(Look.SHELL_U, o, fw, up), c.ACC, c.INK, 1.0, true)
	c._add(_on(Look.RIB_U, o, fw, up), c.ACC, c.INK, 0.9, true)
	c._add(_on(Look.BRIM_U, o, fw, up), c.ACC, c.INK, 1.0, true)


static func _nail(x: float, y: float, deg: float, sc: float, role: int) -> void:
	CardArt._add(Icons._xf(_nail_u(), deg_to_rad(deg), sc, Vector2(x, y)), role, CardArt.INK, 0.9, true)


## A nail standing on its point, its head at (x, y).
static func _long_nail(x: float, y: float, sc: float, long: float) -> void:
	var w := 2.4 * sc
	CardArt._s([x - 8.0 * sc, y - 4.0 * sc, x + 8.0 * sc, y - 4.0 * sc, x + 8.0 * sc, y, x + w, y + 0.4, x + w * 0.9, y + long - 8.0, x, y + long, x - w * 0.9, y + long - 8.0, x - w, y + 0.4,
		x - 8.0 * sc, y], CardArt.ACC, [0, 1, 2, 3, 4, 5, 6, 7, 8], CardArt.INK, 0.9)


static func _plank(x: float, y: float, deg: float, sc: float) -> void:
	var c := CardArt
	c._t(deg, sc, x, y)
	c._s([-14, -5, 13, -5.6, 14.4, -1, 13.4, 5, -13.4, 5.4, -14.6, 1], c.WHT, [0, 1, 3, 4])
	c._t()
