extends RefCounted
## 마술사 — his pictures: the skill buttons (SkillIcons) and the cards of his augments and legacies (CardArt).
## Only what the fight shows: the top hat, the playing card with its suits, the rabbit and the birds, cut from
## the very same outlines (magic_look.gd).

const Look := preload("res://src/jobs/magic_look.gd")


# ============================================ the skill buttons ==================================================

static func icons() -> void:
	# --- 모자 마술: the hat, a little crooked
	SkillIcons._begin()
	_hat_i(Vector2(0.03, 0.50), 0.13, 0.0425, false)
	SkillIcons._end(&"magic_hat", Pal.MAGIC)

	# awakened: the tall one
	SkillIcons._begin()
	_hat_i(Vector2(0.05, 0.74), 0.13, 0.0355, true)
	SkillIcons._end(&"magic_hat_awake", Pal.MAGIC)

	# handed down: the rabbit looks out
	SkillIcons._begin()
	var at := Vector2(-0.46, 1.86)
	var k := 0.0144
	_part_i(Look.EAR_B, at, k, 1.1)
	_part_i(Look.EAR_A, at, k, 1.1)
	_part_i(Look.RAB_HEAD, at, k, 1.15)
	SkillIcons._dot(at + Vector2(46.0, -101.0) * k, 0.095)
	SkillIcons._dot(at + Vector2(66.0, -88.0) * k, 0.085, SkillIcons.R_ACCENT)
	SkillIcons._end(&"sub_rabbit", Pal.MAGIC)
	SkillIcons._awake[&"magic_hat"] = &"magic_hat_awake"


static func _part_i(src: PackedVector2Array, at: Vector2, k: float, w: float) -> void:
	SkillIcons._blob(SkillIcons._xf(src, 0.0, k, at), SkillIcons.R_PAPER, SkillIcons.R_INK, w)


static func _hat_i(at: Vector2, rot: float, k: float, tall: bool) -> void:
	SkillIcons._blob(SkillIcons._xf(_flip(Look.TALL_U if tall else Look.CROWN_U), rot, k, at), SkillIcons.R_INK, SkillIcons.R_INK, 0.5)
	SkillIcons._blob(SkillIcons._xf(_flip(Look.TALL_BAND_U if tall else Look.BAND_U), rot, k, at), SkillIcons.R_ACCENT, SkillIcons.R_NONE)
	SkillIcons._blob(SkillIcons._xf(_flip(Look.BRIM_U), rot, k, at), SkillIcons.R_INK, SkillIcons.R_INK, 0.5)


## The hat is written with y up; pictures have y down.
static func _flip(src: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in src:
		out.append(Vector2(q.x, -q.y))
	return out


# ================================================ the cards =======================================================

static func cards() -> void:
	# --- his own augments ---------------------------------------------------------------------------------
	# 똑같은 카드: the same one twice
	CardArt._begin(&"trait:magic:twice")
	_card(-15.0, -3.0, -14.0, 2.5, Look.DIAMOND)
	_card(15.0, 4.0, 9.0, 2.5, Look.DIAMOND)

	# 줄줄이 스페이드: on through all of them, stronger each time
	CardArt._begin(&"trait:magic:line")
	CardArt._l([-32, 12, -8, 7, 24, -2], [], CardArt.INK, 1.6)
	_suit(Look.SPADE, -32.0, 10.0, -8.0, 11.0, CardArt.INK)
	_suit(Look.SPADE, -8.0, 4.0, -8.0, 16.0, CardArt.INK)
	_suit(Look.SPADE, 24.0, -4.0, -8.0, 24.0, CardArt.INK)

	# 커다란 클로버: a small one opens into a great one
	CardArt._begin(&"trait:magic:club")
	_suit(Look.CLUB, 0.0, -1.0, 0.0, 41.0, CardArt.ACP)
	_suit(Look.CLUB, 0.0, 2.0, 0.0, 17.0, CardArt.INK, CardArt.NO)

	# 하트는 둘에게: two of them asleep on their feet, a heart over each
	CardArt._begin(&"trait:magic:heart")
	CardArt._foe(-20.0, 19.0, 0.98, CardArt.PAL, true)
	CardArt._foe(20.0, 19.0, 0.98, CardArt.PAL, true)
	_suit(Look.HEART, -20.0, -18.0, -8.0, 13.5, CardArt.ACC)
	_suit(Look.HEART, 21.0, -18.0, 8.0, 13.5, CardArt.ACC)

	# 네 무늬 카드: one card, all four
	CardArt._begin(&"trait:magic:four")
	CardArt._t(7.0, 3.7)
	CardArt._add(Look.CARD_U, CardArt.WHT, CardArt.INK, 1.0, true)
	for q: Array in [[Look.SPADE, -3.4, -4.7], [Look.HEART, 3.4, -4.6], [Look.DIAMOND, -3.4, 4.6], [Look.CLUB, 3.4, 4.7]]:
		var c := Vector2(float(q[1]), float(q[2])).rotated(deg_to_rad(7.0)) * 3.7
		_suit(int(q[0]), c.x, c.y, 7.0, 12.5, _ink_of(int(q[0])), CardArt.NO)

	# 가득 찬 모자: two ears and a bird look out of it
	CardArt._begin(&"trait:magic:more")
	_ear(-13.0, 6.0, -14.0)
	_ear(4.0, 6.0, 10.0)
	_bird(26.0, -20.0, -28.0, 1.15)
	_hat_up(0.0, 3.0, 1.36)

	# 모자 밑에 숨기: he stands under it, it hangs in the air
	CardArt._begin(&"trait:magic:hide")
	CardArt._man(0.0, 15.0, 0.92)
	CardArt._t()
	_hat(1.0, -17.0, 7.0, 1.05)
	CardArt._l([-35, -6, -30, 10], [], CardArt.INK, 1.0)
	CardArt._l([35, -6, 30, 10], [], CardArt.INK, 1.0)

	# 일곱 번째 카드: the seventh, and the one that follows it
	CardArt._begin(&"trait:magic:seven")
	_card(-13.0, 6.0, -16.0, 2.45, Look.NONE)
	CardArt._t(8.0, 2.75, 11.0, -2.0)
	CardArt._add(Look.CARD_U, CardArt.ACP, CardArt.INK, 1.0, true)
	CardArt._l([-3.6, -5.6, 0.2, -5.9, 3.9, -5.7, 1.2, -0.8, -0.8, 5.8], [0, 2], CardArt.INK, 2.1)
	CardArt._t()

	# --- what another job inherits ---------------------------------------------------------------------------
	# 카드 뽑기: his hand of cards
	CardArt._begin(&"legacy:magic:face")
	for i in 3:
		var a := deg_to_rad([26.0, 0.0, -26.0][i])
		var v := Vector2(sin(a), -cos(a)) * 27.0
		_card(v.x, 26.0 + v.y, rad_to_deg(a), 2.2, [Look.NONE, Look.NONE, Look.HEART][i])

	# 카드 던지기: one on its way
	CardArt._begin(&"legacy:magic:card")
	CardArt._l([-42, 32, -30, 16, -12, 6], [], CardArt.INK, 2.0)
	CardArt._l([-26, 38, -16, 25, -2, 17], [], CardArt.INK, 1.3)
	_card(14.0, -8.0, 24.0, 2.75, Look.SPADE)

	# 토끼 꺼내기: the rabbit
	CardArt._begin(&"legacy:magic:rabbit")
	CardArt._t(0.0, 0.455, 2.0, 41.0)
	for part: PackedVector2Array in [Look.EAR_B, Look.RAB_TAIL, Look.RAB_BODY]:
		CardArt._add(part, CardArt.WHT, CardArt.INK, 1.0, true)
	CardArt._add(Look.RAB_LEG, CardArt.NO, CardArt.INK, 0.9, false)
	CardArt._add(Look.EAR_A, CardArt.WHT, CardArt.INK, 1.0, true)
	CardArt._add(Look.RAB_HEAD, CardArt.WHT, CardArt.INK, 1.0, true)
	CardArt._oval(47.0, -101.0, 5.2, 6.2, CardArt.INK, CardArt.NO)
	CardArt._oval(66.0, -88.0, 5.0, 4.4, CardArt.ACC, CardArt.NO)
	CardArt._t()


static func _ink_of(face: int) -> int:
	return CardArt.INK if face == Look.SPADE or face == Look.CLUB else CardArt.ACC


static func _suit(face: int, x: float, y: float, deg: float, r: float, fill: int, line: int = CardArt.INK) -> void:
	CardArt._t(deg, r, x, y)
	CardArt._add(Look.outline(face), fill, line, 1.0, true)
	CardArt._t()


static func _card(x: float, y: float, deg: float, sc: float, face: int) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._add(Look.CARD_U, CardArt.WHT, CardArt.INK, 1.0, true)
	CardArt._t()
	if face != Look.NONE:
		_suit(face, x, y, deg, sc * 6.9, _ink_of(face), CardArt.NO)


## The hat, its brim at (x, y).
static func _hat(x: float, y: float, deg: float, sc: float) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._add(_flip(Look.CROWN_U), CardArt.INK, CardArt.INK, 0.5, true)
	CardArt._add(_flip(Look.BAND_U), CardArt.ACC, CardArt.NO, 1.0, true)
	CardArt._add(_flip(Look.BRIM_U), CardArt.INK, CardArt.INK, 0.5, true)
	CardArt._t()


## ... standing on its crown, open at the top.
static func _hat_up(x: float, y: float, sc: float) -> void:
	CardArt._t(0.0, sc, x, y)
	CardArt._add(Look.CROWN_U, CardArt.INK, CardArt.INK, 0.5, true)
	CardArt._add(Look.BAND_U, CardArt.ACC, CardArt.NO, 1.0, true)
	CardArt._add(Look.BRIM_U, CardArt.INK, CardArt.INK, 0.5, true)
	CardArt._t()


## A rabbit's ear that stands on (x, y).
static func _ear(x: float, y: float, deg: float) -> void:
	CardArt._t(deg, 1.0, x, y)
	CardArt._s([-6, 0, -8.6, -18, -6, -38, 0, -46, 6.4, -37, 8.4, -18, 6, 0], CardArt.WHT, [0, 6])
	CardArt._t()


static func _bird(x: float, y: float, deg: float, sc: float) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._add(Look.BIRD_U, CardArt.WHT, CardArt.INK, 0.8, true)
	CardArt._add(Look.WING_UP, CardArt.WHT, CardArt.INK, 0.8, true)
	CardArt._oval(12.2, -3.0, 1.5, 1.6, CardArt.INK, CardArt.NO)
	CardArt._t()
