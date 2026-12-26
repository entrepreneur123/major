extends RefCounted
## 조련사 — his pictures: the skill buttons (SkillIcons) and the eleven cards (CardArt). They are built from the
## same few things he is drawn with: the disc and the dog, in the very poses it has on the court (tamer_look.gd).

const A := preload("res://src/ui/card_art.gd")
const Look := preload("res://src/jobs/tamer_look.gd")

static var _ps: PackedFloat32Array = Look.row()


# === the buttons ==========================================================================================

static func icons() -> void:
	# 모두 달려: two of them side by side at full stretch
	SkillIcons._begin()
	_icon_dog(0.25, Vector2(0.2, -0.06), 0.0205, true, -5.0)
	_icon_dog(-0.45, Vector2(-0.14, 0.82), 0.0236, false, -5.0)
	for i in 2:
		SkillIcons._line(PackedVector2Array([Vector2(-0.9 + 0.1 * float(i), -0.5 + 0.2 * float(i)), Vector2(-0.6 + 0.06 * float(i), -0.53 + 0.2 * float(i))]), SkillIcons.R_ACCENT, 0.8, 1.6)
	SkillIcons._end(&"tamer_pack", Pal.TAMER)

	# 훈련 대장: there and back
	SkillIcons._begin()
	SkillIcons._swoosh(SkillIcons._cr([Vector2(-0.84, -0.52), Vector2(-0.3, -0.84), Vector2(0.4, -0.86), Vector2(0.88, -0.5)], false, 8), SkillIcons.R_ACCENT, 3.4)
	_icon_dog(0.25, Vector2(0.2, 0.02), 0.0176, true, -4.0)
	_icon_dog(-0.45, Vector2(-0.1, 0.72), 0.0196, false, -4.0)
	SkillIcons._swoosh(SkillIcons._cr([Vector2(0.8, 0.74), Vector2(0.34, 0.98), Vector2(-0.4, 1.0), Vector2(-0.84, 0.72)], false, 8), SkillIcons.R_ACCENT, 3.0)
	SkillIcons._end(&"tamer_pack_awake", Pal.TAMER)
	SkillIcons._awake[&"tamer_pack"] = &"tamer_pack_awake"

	# as a sub job: one of them
	SkillIcons._begin()
	SkillIcons._swoosh(SkillIcons._cr([Vector2(-0.96, 0.66), Vector2(-0.3, 0.84), Vector2(0.4, 0.8), Vector2(0.94, 0.56)], false, 8), SkillIcons.R_ACCENT, 3.4)
	_icon_dog(-0.45, Vector2(-0.04, 0.5), 0.0262, false, -4.0)
	SkillIcons._end(&"sub_pack", Pal.TAMER)


static func _icon_dog(ph: float, at: Vector2, sc: float, dark: bool, deg: float) -> void:
	_runs(ph)
	_dog(true, _ps, at, sc, dark, deg)


# === the cards ============================================================================================

static func cards() -> void:
	_traits()
	_legacies()


static func _traits() -> void:
	# 맞힌 적 물기: the disc has struck him, and the teeth come after it
	A._begin(&"trait:tamer:same")
	A._foe(21, 8, 1.15, A.WHT, true)
	_disc(16, -29, 15, -16.0, 0.5)
	_head(-22, 14, 1.75, -8.0, false, 1.0)

	# 꽉 물기: it has a bone and does not let go
	A._begin(&"trait:tamer:hold")
	_bone(19, 12, 1.0, -78.0)
	_head(-9, 0, 2.5, 12.0, false, 0.0)

	# 멀리 던지기: a long way out
	A._begin(&"trait:tamer:far")
	A._s([-45, 38, -20, 24, 2, 3, 16, -11, 24, -4, 8, 12, -14, 31], A.ACC, [0, 3, 4])
	_disc(24, -17, 20, -28.0, 0.56)
	A._l([-20, 40, -8, 33], [], A.INK, 1.0)
	A._l([4, 25, 14, 16], [], A.INK, 1.0)

	# 신나서 달리기: a leap for joy
	A._begin(&"trait:tamer:joy")
	Look.dog_copy(_ps, Look.D_LEAP)
	_ps[Look.D_LIFT] = 0.0
	_dog(false, _ps, Vector2(-3, 16), 1.5, false, -14.0)
	A._l([-30, 36, -6, 38, 18, 36], [], A.ACC, 1.7)
	A._l([-15, 43, 3, 44], [], A.ACC, 1.7)

	# 주인 지키기: in front of the shield
	A._begin(&"trait:tamer:guard")
	A._t(0.0, 1.06, -6, 0)
	A._s(A.SHIELD, A.ACP)
	A._t()
	_head(2, 6, 2.0, -6.0, false, 0.9)

	# 세 마리 더: three heads, one behind the other
	A._begin(&"trait:tamer:more")
	_head(-19, -22, 1.75, -4.0, false, 0.0)
	_head(-2, 3, 1.75, -4.0, true, 0.0)
	_head(15, 28, 1.75, -4.0, false, 0.0)

	# 많이 넘어뜨리기: flat on his back, the marks of their paws all over him
	A._begin(&"trait:tamer:refund")
	A._l([-12, 24, 8, 21, 25, 25, 42, 33], [], A.INK, 1.5)
	A._l([24, 25, 34, 13, 43, 17], [], A.INK, 1.5)
	A._foe(-25, 21, 0.95, A.WHT, true)
	_paw(-26, -19, 0.95, 20.0)
	_paw(1, -4, 0.95, 32.0)
	_paw(27, -20, 0.95, 20.0)

	# 겁먹은 적: he shakes and sweats
	A._begin(&"trait:tamer:weak")
	A._foe(-13, -9, 1.3, A.WHT, false)
	for q: float in [-1.0, 1.0]:
		A._l([-13 + q * 27, -26, -13 + q * 31, -17, -13 + q * 27, -8, -13 + q * 31, 1], [], A.ACC, 1.4)
	_head(17, 28, 1.35, 188.0, false, 0.9, true)


static func _legacies() -> void:
	# 강아지: it sits and waits
	A._begin(&"legacy:tamer:dog")
	Look.dog_copy(_ps, Look.D_SIT)
	_dog(false, _ps, Vector2(-4, 38), 1.72, false, 0.0)

	# 원반 던지기: out, round and back
	A._begin(&"legacy:tamer:disc")
	A._l([-40, 12, -20, -20, 14, -32, 36, -16, 32, 8, 8, 24, -18, 27], [], A.ACC, 2.2)
	A._tip(-27, 27, 180.0, 1.3, A.ACC, A.ACC)
	_disc(14, -24, 18, -10.0, 0.52)

	# 모두 달려: three of them
	A._begin(&"legacy:tamer:pack")
	_runs(0.25)
	_dog(false, _ps, Vector2(12, -10), 0.86, false, -3.0)
	_runs(-0.45)
	_dog(false, _ps, Vector2(-9, 13), 0.86, true, -3.0)
	_runs(0.6)
	_dog(false, _ps, Vector2(12, 38), 0.86, false, -3.0)
	for i in 3:
		A._l([-46 + 15 * (1 - i % 2), -26 + 25 * i, -36 + 15 * (1 - i % 2), -26 + 25 * i], [], A.ACC, 1.5)


# --- parts --------------------------------------------------------------------------------------------------

static func _runs(ph: float) -> void:
	Look.dog_run(_ps, ph, 1.0)
	_ps[Look.D_LIFT] = 0.0


## The disc: its edge, the plate, the ring on it.
static func _disc(x: float, y: float, r: float, deg: float, k: float) -> void:
	var m := Transform2D(deg_to_rad(deg), Vector2(r, r * k), 0.0, Vector2(x, y))
	A._t()
	A._add(Transform2D(0.0, Vector2(0.0, r * 0.17)) * (m * Look.RIM_U), A.INK, A.INK, 1.0, true)
	A._add(m * Look.RIM_U, A.WHT, A.INK, 1.0, true)
	A._add(m * Look.RING_A, A.NO, A.ACC, 1.1, false)
	A._add(m * Look.RING_B, A.NO, A.ACC, 1.1, false)


## Its head alone, `sc` × as on the court. `flip` = it looks to the left (turn it by 180 more).
static func _head(x: float, y: float, sc: float, deg: float, dark: bool, jaw: float, flip: bool = false) -> void:
	var m := Transform2D(deg_to_rad(deg), Vector2(sc, -sc if flip else sc), 0.0, Vector2(x, y))
	A._t()
	_head_on(false, m, dark, jaw, 1.0)


static func _head_on(icon: bool, m: Transform2D, dark: bool, jaw: float, w: float) -> void:
	if jaw > 0.05:
		_form(icon, m * (Transform2D(deg_to_rad(38.0) * jaw, Vector2(2.4, 4.4)) * Look.JAW_U), dark, false, w)
	_form(icon, m * Look.HEAD_U, dark, false, w)
	var s := m.get_scale().x
	_dot(icon, m * Vector2(13.8, -1.2), 2.7 * s, false)
	_dot(icon, m * Vector2(4.6, -2.6), 1.6 * s, dark)
	_form(icon, m * (Transform2D(0.0, Vector2(-2.6, -5.6)) * Look.EAR_U), dark, true, w * 0.9)


static func _form(icon: bool, pts: PackedVector2Array, dark: bool, ear: bool, w: float) -> void:
	if icon:
		SkillIcons._blob(pts, SkillIcons.R_ACCENT if ear else (SkillIcons.R_INK if dark else SkillIcons.R_PAPER), SkillIcons.R_PAPER if ear and dark else SkillIcons.R_INK, w)
	else:
		A._add(pts, A.ACC if ear else (A.INK if dark else A.WHT), A.WHT if ear and dark else A.INK, w, true)


static func _dot(icon: bool, at: Vector2, r: float, light: bool) -> void:
	if icon:
		SkillIcons._dot(at, r, SkillIcons.R_PAPER if light else SkillIcons.R_INK)
	else:
		A._oval(at.x, at.y, r, r, A.WHT if light else A.INK, A.WHT if light else A.INK, 0.2)


static func _stroke(icon: bool, pts: PackedVector2Array, w: float) -> void:
	if icon:
		SkillIcons._line(pts, SkillIcons.R_INK, w)
	else:
		A._add(pts, A.NO, A.INK, w, false)


## The whole dog in the pose `ps`, as Look.dog() draws it: `at` = the ground under its middle.
static func _dog(icon: bool, ps: PackedFloat32Array, at: Vector2, sc: float, dark: bool, deg: float) -> void:
	A._t()
	var m := Transform2D(deg_to_rad(deg), Vector2(sc, sc), 0.0, at)
	var hip := Vector2(ps[Look.D_HX], ps[Look.D_HY])
	var sh := Vector2(ps[Look.D_SX], ps[Look.D_SY])
	var bend := Vector2(ps[Look.D_KX], ps[Look.D_KY])
	var ta := deg_to_rad(ps[Look.D_TAIL])
	var td := Vector2(-cos(ta), -sin(ta)) * 15.0
	_stroke(icon, m * _bow(hip, hip + td * 0.6, hip + td - Vector2(0.0, ps[Look.D_CURL])), 1.2)
	_leg(icon, m, hip, Vector2(ps[Look.D_H2X], ps[Look.D_H2Y]), bend)
	_leg(icon, m, sh, Vector2(ps[Look.D_F2X], ps[Look.D_F2Y]), -bend * 0.25)
	_leg(icon, m, hip, Vector2(ps[Look.D_H1X], ps[Look.D_H1Y]), bend)
	_leg(icon, m, sh, Vector2(ps[Look.D_F1X], ps[Look.D_F1Y]), -bend * 0.25)
	_stroke(icon, m * _bow(hip, (hip + sh) * 0.5 - Vector2(0.0, ps[Look.D_BOW] * 2.0), sh), 2.4)
	var c := sh + Vector2(ps[Look.D_NX], ps[Look.D_NY])
	_stroke(icon, m * PackedVector2Array([sh, c]), 1.9)
	_head_on(icon, m * Transform2D(deg_to_rad(ps[Look.D_NR]), c), dark, ps[Look.D_JAW], 1.0)


static func _leg(icon: bool, m: Transform2D, a: Vector2, b: Vector2, bend: Vector2) -> void:
	var pts := _bow(a, (a + b) * 0.5 + bend * 2.0, b)
	pts.append(b + Vector2(3.4, 0.0))
	_stroke(icon, m * pts, 1.25)


static func _bow(a: Vector2, ctrl: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 9:
		var u := float(i) / 8.0
		out.append(a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u))
	return out


static func _bone(x: float, y: float, sc: float, deg: float) -> void:
	A._t(deg, sc, x, y)
	A._s([-22, -5, 0, -4.4, 22, -5, 25, -13, 34, -13, 36, -4, 32, 0, 37, 5, 34, 13, 25, 13, 21, 5.4, 0, 5, -22, 5.4, -25, 13, -34, 13, -37, 4,
		-32, 0, -36, -5, -33, -13, -25, -13], A.WHT, [6, 16])
	A._t()


static func _paw(x: float, y: float, sc: float, deg: float) -> void:
	A._t(deg, sc, x, y)
	A._s([-8, 8, -6, 1, 0, -2.4, 6.4, 1, 8.4, 8, 4, 11, 0, 9.4, -4.4, 11], A.ACC, [], A.ACC, 0.4)
	for i in 3:
		A._s([-9 + 9 * i - 3, -8 - 4 * (i % 2), -9 + 9 * i, -13 - 4 * (i % 2), -9 + 9 * i + 3.2, -8 - 4 * (i % 2), -9 + 9 * i, -4.4 - 4 * (i % 2)], A.ACC, [], A.ACC, 0.4)
	A._t()
