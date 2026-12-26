extends RefCounted
## 권투선수 — his pictures: the skill buttons (SkillIcons) and the cards of his own augments and legacies
## (CardArt). One glove, the same few outlines everywhere, and the slime of the first rounds.


# --- the skill buttons: a unit square, y down ---------------------------------------------------------------------

static func icons() -> void:
	# 주먹 소나기: three blows of the fan
	SkillIcons._begin()
	_arm_i(-80.0, 0.92, 0.74)
	_arm_i(-10.0, 0.92, 0.74)
	_arm_i(-45.0, 1.06, 1.06)
	SkillIcons._end(&"boxer_rain", Pal.BOXER)

	# 챔피언: the one great glove that leaves, with the shower behind it
	SkillIcons._begin()
	for k in 3:
		var off := Vector2(-0.5, 0.5) + Vector2(0.707, 0.707) * (float(k) - 1.0) * 0.42
		var d := Vector2(0.707, -0.707)
		SkillIcons._line(PackedVector2Array([off - d * (0.5 - 0.12 * absf(float(k) - 1.0)), off + d * 0.24]), SkillIcons.R_ACCENT, 0.5, 2.0)
	_glove_i(-45.0, 1.62, Vector2(0.17, -0.17), SkillIcons.R_ACCENT)
	SkillIcons._end(&"boxer_rain_awake", Pal.BOXER)
	SkillIcons._awake[&"boxer_rain"] = &"boxer_rain_awake"

	# handed down: two of them
	SkillIcons._begin()
	_arm_i(-73.0, 0.88, 0.9)
	_arm_i(-19.0, 0.94, 1.0)
	SkillIcons._end(&"sub_rain", Pal.BOXER)


## A blow out of the lower left corner: the dart and the glove at its end.
static func _arm_i(deg: float, far: float, sc: float) -> void:
	var o := Vector2(-0.72, 0.72)
	var d := Vector2.from_angle(deg_to_rad(deg))
	var n := d.orthogonal()
	var h := o + d * (far - 0.02)
	SkillIcons._blob(PackedVector2Array([o - n * 0.035, o + n * 0.035, h + n * 0.13 * sc, h - n * 0.13 * sc]), SkillIcons.R_LIGHT, SkillIcons.R_INK, 0.8)
	_glove_i(deg, sc, o + d * (far + 0.3 * sc), SkillIcons.R_ACCENT)


## The glove pointing along `deg` (0 = right, thumb up), its middle at `off`.
static func _glove_i(deg: float, sc: float, off: Vector2, fill: int) -> void:
	var r := deg_to_rad(deg)
	var cuff := SkillIcons._cr([Vector2(-0.6, 0.18), Vector2(-0.47, 0.19), Vector2(-0.31, 0.24), Vector2(-0.26, 0.0), Vector2(-0.31, -0.23), Vector2(-0.47, -0.18),
		Vector2(-0.6, -0.17), Vector2(-0.63, 0.0)], true, 4)
	SkillIcons._blob(SkillIcons._xf(cuff, r, sc, off), SkillIcons.R_PAPER, SkillIcons.R_INK, 0.95)
	var mitt := SkillIcons._cr([Vector2(-0.35, 0.22), Vector2(-0.2, 0.33), Vector2(0.04, 0.365), Vector2(0.27, 0.28), Vector2(0.38, 0.05), Vector2(0.32, -0.19),
		Vector2(0.13, -0.31), Vector2(-0.12, -0.295), Vector2(-0.32, -0.21)], true, 4)
	SkillIcons._blob(SkillIcons._xf(mitt, r, sc, off), fill, SkillIcons.R_INK, 1.05)
	var thumb := SkillIcons._cr([Vector2(-0.28, -0.175), Vector2(-0.2, -0.35), Vector2(-0.02, -0.45), Vector2(0.15, -0.41), Vector2(0.175, -0.295), Vector2(0.05, -0.215),
		Vector2(-0.12, -0.13)], true, 4)
	SkillIcons._blob(SkillIcons._xf(thumb, r, sc, off), fill, SkillIcons.R_INK, 0.95)


# --- the cards: about -45 .. 45, y down ------------------------------------------------------------------------------

static func cards() -> void:
	# 더 이어 치기: one after the other after the other
	CardArt._begin(&"trait:boxer:more")
	_glove(0.0, 0.8, -17, -21, CardArt.WHT)
	_glove(0.0, 0.92, -4, 0, CardArt.ACP)
	_glove(0.0, 1.06, 13, 23, CardArt.ACC)

	# 천천히 식기: still half full, and it goes down step by step
	CardArt._begin(&"trait:boxer:slow")
	_glove(-90.0, 1.42, -10, -5, CardArt.WHT, 0.52)
	CardArt._l([27, -22, 27, -8], [], CardArt.INK, 1.3)
	CardArt._l([27, 0, 27, 12], [], CardArt.INK, 1.3)
	CardArt._tip(27, 25, 90.0, 1.1, CardArt.ACC)

	# 세 번째 주먹: one, two, THREE
	CardArt._begin(&"trait:boxer:third")
	CardArt._foe(23, 20, 1.02, CardArt.WHT, true)
	CardArt._l([-30, -41, -31, -26], [], CardArt.INK, 1.5)
	CardArt._l([-17, -41, -18, -26], [], CardArt.INK, 1.5)
	CardArt._l([-3, -45, -4, -22], [], CardArt.ACC, 2.6)
	_glove(-6.0, 1.06, -11, 14, CardArt.ACC)

	# 맞으면서 치기: the blow goes out past the shield
	CardArt._begin(&"trait:boxer:guard")
	CardArt._shield(0.94, -12, -3, false)
	_glove(-8.0, 1.06, 15, 14, CardArt.ACC)

	# 높이 올려치기: up it goes
	CardArt._begin(&"trait:boxer:air")
	CardArt._foe(3, -26, 0.94, CardArt.WHT, true)
	_glove(-90.0, 1.06, 3, 21, CardArt.ACC)
	CardArt._l([-30, 32, -30, 8], [], CardArt.INK, 1.1)
	CardArt._l([33, 32, 33, 8], [], CardArt.INK, 1.1)

	# 맞받아치기: one comes in, and his goes out
	CardArt._begin(&"trait:boxer:counter")
	CardArt._l([44, -31, 12, -31, -14, -31], [], CardArt.INK, 1.7)
	CardArt._tip(-28, -31, 180.0, 1.25, CardArt.WHT)
	_glove(0.0, 1.22, 9, 15, CardArt.ACC)

	# 쭉 뻗기: a long arm
	CardArt._begin(&"trait:boxer:reach")
	CardArt._l([-45, 9, -22, 3, -2, 1], [], CardArt.INK, 2.2)
	_glove(-2.0, 1.06, 20, 0, CardArt.ACC)
	CardArt._l([-34, 28, 34, 28], [], CardArt.INK, 1.0)
	CardArt._l([-34, 22, -34, 34], [], CardArt.INK, 1.0)
	CardArt._l([34, 22, 34, 34], [], CardArt.INK, 1.0)

	# 두 대 더: one is down, two more go out
	CardArt._begin(&"trait:boxer:extra")
	CardArt._foe(-16, 24, 1.0, CardArt.WHT, true)
	_glove(-38.0, 0.8, -12, -17, CardArt.ACP)
	_glove(-20.0, 0.98, 20, 1, CardArt.ACC)

	# --- handed down
	# 연속 주먹: left, right
	CardArt._begin(&"legacy:boxer:count")
	CardArt._l([-45, -19, -28, -19], [], CardArt.INK, 1.0)
	CardArt._l([-45, 23, -14, 23], [], CardArt.INK, 1.0)
	_glove(0.0, 0.98, -2, -18, CardArt.ACP)
	_glove(0.0, 0.98, 18, 21, CardArt.ACC)

	# 글러브 날리기: it is on its way by itself
	CardArt._begin(&"legacy:boxer:fly")
	CardArt._l([-36, 30, -21, 21], [], CardArt.ACC, 1.7)
	CardArt._l([-45, 14, -26, 6], [], CardArt.ACC, 1.7)
	CardArt._l([-40, -4, -29, -8], [], CardArt.ACC, 1.7)
	_glove(-24.0, 1.4, 11, -3, CardArt.ACC)

	# 주먹 소나기: the fan
	CardArt._begin(&"legacy:boxer:rain")
	_arm(-76.0, 46, 0.66)
	_arm(4.0, 50, 0.66)
	_arm(-36.0, 56, 0.98)


## The glove pointing along `deg` (0 = right, thumb up), the middle of the mitt at (x, y). `level` 0 .. 1 = only
## that much of it, from the wrist, is in the accent.
static func _glove(deg: float, sc: float, x: float, y: float, fill: int, level: float = 0.0) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._s([-34, 10, -26, 10.8, -17.6, 13.6, -14.8, 0, -17.6, -13.2, -26, -10.4, -34, -9.6, -35.6, 0], CardArt.WHT)
	CardArt._s([-20, 12.4, -11.2, 18.8, 2, 20.8, 15.2, 16, 21.6, 2.8, 18.4, -10.8, 7.2, -17.6, -6.8, -16.8, -18, -12], fill)
	if level > 0.0:
		var at := lerpf(-20.0, 21.6, level)
		CardArt._s([-20, 12.4, -11.2, 18.8, at, 20.8, at + 1.5, 2, at, -17.4, -6.8, -16.8, -18, -12], CardArt.ACC, [2, 4])
	CardArt._s([-16, -10, -11.2, -20, -1.2, -25.6, 8.4, -23.6, 10, -16.8, 2.8, -12.4, -6.8, -7.6], CardArt.ACC if level > 0.0 else fill, [], CardArt.INK, 0.9)
	CardArt._t()


## A blow out of the lower left corner.
static func _arm(deg: float, far: float, sc: float) -> void:
	var o := Vector2(-38.0, 34.0)
	var d := Vector2.from_angle(deg_to_rad(deg))
	var n := d.orthogonal() * 7.0 * sc
	var h := o + d * (far - 12.0 * sc)
	var m := n * 0.3                       # (not down to a point: the line would grow a spike there)
	CardArt._s([o.x - m.x, o.y - m.y, o.x + m.x, o.y + m.y, h.x + n.x, h.y + n.y, h.x - n.x, h.y - n.y], CardArt.ACP, [0, 1, 2, 3], CardArt.INK, 0.8)
	var c := o + d * (far + 8.0 * sc)
	_glove(deg, sc, c.x, c.y, CardArt.ACC)
