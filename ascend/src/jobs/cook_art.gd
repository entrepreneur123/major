extends RefCounted
## 요리사 — his pictures: the button of 볶기 (plain, awakened, handed down) for SkillIcons, and the eleven
## card pictures for CardArt. Built once, at the first draw. The pan is always the same two drawings: from
## above (round, a lighter inside) and from the side (a flat black bowl).


# --- the skill button (unit square, -1 .. 1, y down) ---------------------------------------------------------

## 볶기: those who fly over the pan. Awakened: the wok, and a third one higher up.
static func icons() -> void:
	SkillIcons._begin()
	_i_rise(Vector2(-0.12, 0.3), Vector2(-0.3, -0.24), 1.7)
	_i_rise(Vector2(0.4, 0.3), Vector2(0.54, -0.04), 1.7)
	_i_pan(0.6, 0.2, Vector2(0.14, 0.42))
	_i_foe(Vector2(-0.26, -0.5), 0.36, -24.0)
	_i_foe(Vector2(0.44, -0.3), 0.36, 28.0)
	SkillIcons._end(&"cook_toss", Pal.COOK)

	SkillIcons._begin()
	_i_rise(Vector2(-0.26, 0.24), Vector2(-0.46, -0.04), 1.6)
	_i_rise(Vector2(0.12, 0.2), Vector2(0.1, -0.36), 1.6)
	_i_rise(Vector2(0.48, 0.24), Vector2(0.62, 0.0), 1.6)
	_i_pan(0.72, 0.4, Vector2(0.12, 0.38))
	_i_foe(Vector2(-0.46, -0.28), 0.32, -30.0)
	_i_foe(Vector2(0.1, -0.64), 0.32, 8.0)
	_i_foe(Vector2(0.62, -0.24), 0.32, 34.0)
	SkillIcons._end(&"cook_toss_awake", Pal.COOK)
	SkillIcons._awake[&"cook_toss"] = &"cook_toss_awake"

	SkillIcons._begin()
	_i_rise(Vector2(-0.14, 0.26), Vector2(-0.2, -0.1), 2.0)
	_i_rise(Vector2(0.42, 0.26), Vector2(0.48, -0.1), 2.0)
	_i_pan(0.6, 0.2, Vector2(0.14, 0.4))
	_i_foe(Vector2(0.14, -0.38), 0.5, 14.0)
	SkillIcons._end(&"sub_toss", Pal.COOK)


## The pan a little from above: its round opening `r` wide, `deep` below it, the handle going out to the left.
static func _i_pan(r: float, deep: float, c: Vector2) -> void:
	SkillIcons._line(SkillIcons._cr([c + Vector2(-r * 0.9, 0.04), c + Vector2(-r - 0.24, 0.1), c + Vector2(-r - 0.5, 0.05)], false, 5), SkillIcons.R_INK, 2.3, 2.7)
	SkillIcons._blob(SkillIcons._cr([c + Vector2(-r, 0.0), c + Vector2(-r * 0.86, deep * 0.72), c + Vector2(-r * 0.5, deep + 0.1), c + Vector2(0.02, deep + 0.15),
		c + Vector2(r * 0.52, deep + 0.09), c + Vector2(r * 0.87, deep * 0.7), c + Vector2(r, 0.0), c + Vector2(0.0, -0.1)], true, 4), SkillIcons.R_INK, SkillIcons.R_INK, 1.0)
	SkillIcons._blob(SkillIcons._xf(SkillIcons._arc_e(r, r * 0.33, 0.0, 345.0, 28), 0.0, 1.0, c), SkillIcons.R_MID, SkillIcons.R_INK, 1.5)


## One of them, head over heels: the enemies of the cards, turned.
static func _i_foe(c: Vector2, s: float, deg: float) -> void:
	var rot := deg_to_rad(deg)
	SkillIcons._blob(SkillIcons._xf(SkillIcons._cr([Vector2(-0.52, 0.46), Vector2(-0.46, 0.0), Vector2(-0.26, -0.36), Vector2(0.02, -0.47), Vector2(0.3, -0.37),
		Vector2(0.47, 0.02), Vector2(0.54, 0.46), Vector2(0.0, 0.52)], true, 4), rot, s, c), SkillIcons.R_PAPER, SkillIcons.R_INK, 1.05)
	for x: float in [-0.08, 0.24]:
		SkillIcons._dot(c + Vector2(x, 0.08).rotated(rot) * s, 0.12 * s, SkillIcons.R_INK)


static func _i_rise(a: Vector2, b: Vector2, w: float) -> void:
	SkillIcons._line(PackedVector2Array([a, a.lerp(b, 0.5), b]), SkillIcons.R_ACCENT, w * 0.5, w)


# --- the cards (-50 .. 50, y down) -------------------------------------------------------------------------------

const INK := CardArt.INK
const WHT := CardArt.WHT
const PAL := CardArt.PAL
const MID := CardArt.MID
const ACC := CardArt.ACC
const ACP := CardArt.ACP
const NO := CardArt.NO


static func cards() -> void:
	# --- his own ---
	# 빨리 달구기: four blows, and it is hot
	CardArt._begin(&"trait:cook:quick")
	_pan(-38.0, 1.0, 9, 13, ACC)
	CardArt._l([-33, -17, -25, -9], [], ACC, 1.6)
	CardArt._l([-19, -35, -14, -24], [], ACC, 1.6)
	CardArt._l([3, -43, 3, -31], [], ACC, 1.6)
	CardArt._l([26, -39, 21, -28], [], ACC, 1.6)

	# 오래 뜨거운 팬: it steams on and on
	CardArt._begin(&"trait:cook:long")
	_bowl(0.0, 1.05, 4, 26)
	_steam(-15, 10, 1.0)
	_steam(4, 8, 1.36)
	_steam(24, 10, 1.0)

	# 옮겨붙는 불: from the one that fell to two others
	CardArt._begin(&"trait:cook:spread")
	CardArt._l([-20, 4, -10, -20, 10, -27], [], ACC, 1.7)
	CardArt._tip(13, -27.5, -4.0, 0.7, ACC, ACC)
	CardArt._l([-4, 22, 4, 26, 14, 25], [], ACC, 1.7)
	CardArt._tip(17, 24.5, -8.0, 0.7, ACC, ACC)
	CardArt._foe(-25, 17, 1.0, PAL, true)
	CardArt._foe(33, -25, 0.72)
	CardArt._foe(36, 23, 0.72)

	# 띄워서 치기: it hangs in the air, and there comes the pan
	CardArt._begin(&"trait:cook:air")
	CardArt._foe(16, -14, 1.05)
	CardArt._l([6, 15, 6, 29], [], ACC, 1.5)
	CardArt._l([17, 18, 17, 40], [], ACC, 1.5)
	CardArt._l([28, 15, 28, 29], [], ACC, 1.5)
	_pan(-52.0, 0.74, -21, -8, MID)

	# 무거운 팬: down on its head
	CardArt._begin(&"trait:cook:bonk")
	CardArt._foe(5, 23, 1.25, WHT, true)
	_t_bowl_over(4, 2, 1.0)
	CardArt._l([-28, -16, -21, -27], [], ACC, 1.4)
	CardArt._l([4, -22, 4, -36], [], ACC, 1.4)
	CardArt._l([34, -16, 28, -27], [], ACC, 1.4)

	# 팬 뒤에 숨기: he is small behind it
	CardArt._begin(&"trait:cook:guard")
	CardArt._man(-24, 6, 1.12)
	_pan(-90.0, 0.98, 8, 0, MID)
	CardArt._l([37, -20, 46, -26], [], ACC, 1.5)
	CardArt._l([40, 0, 49, 0], [], ACC, 1.5)
	CardArt._l([37, 20, 46, 26], [], ACC, 1.5)

	# 긴 손잡이: a piece more of it
	CardArt._begin(&"trait:cook:reach")
	CardArt._l([-42, 38, -12, 11, 4, -3], [], INK, 2.5)
	CardArt._l([-26, 24, -10, 9.4], [], ACC, 1.5)
	CardArt._oval(20, -18, 22, 22, INK, INK, 0.4)
	CardArt._oval(20, -18, 14.5, 14.5, MID, MID, 0.4)

	# 끌어 담기: whoever stands too far is pulled in
	CardArt._begin(&"trait:cook:drag")
	_bowl(0.0, 0.8, -13, 25)
	CardArt._foe(32, -15, 0.95)
	CardArt._l([12, -23, -4, -21, -12, -9], [], ACC, 1.7)
	CardArt._tip(-13.5, -3, 104.0, 0.85, ACC, ACC)

	# --- handed down ---
	# 달군 팬
	CardArt._begin(&"legacy:cook:heat")
	_pan(-24.0, 1.02, 5, 19, ACC, 0.62)
	_steam(-10, -2, 1.0)
	_steam(6, -6, 1.16)
	_steam(22, -8, 1.0)

	# 팬으로 치기
	CardArt._begin(&"legacy:cook:smack")
	CardArt._cres(-14, 14, 52, -118, 14, 17, ACC)
	_pan(-46.0, 0.96, 1, -1, MID)

	# 볶기
	CardArt._begin(&"legacy:cook:toss")
	CardArt._l([-8, 11, -13, -3], [], ACC, 1.5)
	CardArt._l([20, 11, 25, 1], [], ACC, 1.5)
	_bowl(0.0, 1.0, 5, 28)
	CardArt._t(-24.0, 1.0, -15, -23)
	_tumbler()
	CardArt._t(26.0, 1.0, 27, -15)
	_tumbler()
	CardArt._t()


## The pan from above, its middle at (x, y), the handle going out to the left before it is turned by `deg`.
## `flat` < 1 = seen at a slant. (Every patch is lined in its own colour: a bare fill has a stepped edge.)
static func _pan(deg: float, sc: float, x: float, y: float, inside: int, flat: float = 1.0) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._l([-19, 0, -32, 1.5, -46, 0], [], INK, 2.4)
	CardArt._s([24, 0.6, 17.6, 17 * flat, 0.4, 24.6 * flat, -17, 17.2 * flat, -23.6, -0.4, -17.4, -16.6 * flat, 0, -23.4 * flat, 17.2, -17 * flat], INK, [], INK, 0.4)
	if inside == ACC:                      # hot: pale metal round the brown (see cook_look.gd)
		CardArt._s([17.4, 0.4, 12.4, 12 * flat, 0.2, 17.2 * flat, -12.2, 12.2 * flat, -17.2, 0, -12.2, -12 * flat, 0, -16.8 * flat, 12.4, -12 * flat], ACP, [], ACP, 0.4)
		CardArt._s([13, 0.4, 9.2, 8.6 * flat, 0.4, 12.4 * flat, -8.6, 8.8 * flat, -12, 0.4, -8.6, -8.4 * flat, 0.2, -12 * flat, 9.2, -8.6 * flat], ACC, [], ACC, 0.4)
		CardArt._t()
		return
	CardArt._s([16, 0.4, 11.4, 11 * flat, 0.2, 15.8 * flat, -11.2, 11.2 * flat, -15.8, 0, -11.2, -11 * flat, 0, -15.4 * flat, 11.4, -11 * flat], inside, [], inside, 0.4)
	CardArt._t()


## ... and from the side: flat, a little wider at the top. (x, y) = the middle of its rim.
static func _bowl(deg: float, sc: float, x: float, y: float) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._l([-26, 3, -37, -1, -49, -5], [], INK, 2.3)
	CardArt._s([-30, -3.4, -26, 9, -19, 13.6, 0, 14.6, 19, 13.6, 26, 9, 30, -3.4, 0, -2], INK, [0, 6], INK, 0.7)
	CardArt._t()


## The bowl turned over: it lies on somebody's head.
static func _t_bowl_over(x: float, y: float, sc: float) -> void:
	CardArt._t(0.0, sc, x, y)
	CardArt._l([-24, -4, -36, -1, -48, 3], [], INK, 2.3)
	CardArt._s([-30, 3.4, -26, -9, -19, -13.6, 0, -14.6, 19, -13.6, 26, -9, 30, 3.4, 0, 2], INK, [0, 6], INK, 0.7)
	CardArt._t()


static func _steam(x: float, y: float, sc: float) -> void:
	CardArt._t(0.0, sc, x, y)
	CardArt._l([-1, 0, 4, -7, -2, -15, 3, -24, 0, -31], [], ACC, 1.3)
	CardArt._t()


static func _tumbler() -> void:
	CardArt._s([-14, 13, -12.4, 3, -8.4, -6.4, 0, -9.6, 7, -7.4, 11.4, 2, 14.4, 13, 0, 14.6], WHT, [0, 6])
	CardArt._oval(0, 2.6, 2.0, 2.4, INK, NO)
	CardArt._oval(7, 2.6, 2.0, 2.4, INK, NO)
