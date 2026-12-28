class_name SkinShoes
## The hero's shoes (Skins: SHOES). Each one is a few smooth outlines authored in px of the figure and laid on the
## foot: x = toward the toe, y = off the ground, (0, 0) = the sole under the ankle; the leg, a line 3.8 px wide,
## comes down to it. Flat fills, one ink contour, one accent.
##
##   draw(…)   one shoe on a foot of the figure (SkinLook.Dress.shoe calls it for each foot)
##   icon(…)   the shoe alone, large, for a tile of the wardrobe: the same drawing
##
## They are a size too big for him on purpose: at the size of the fight a foot is 10 px long, and a shoe has to be
## told by its outline alone. Nothing here allocates per frame: the outlines are built once, _b is written in place.
##
## AN OUTLINE starts where the shoe leaves the front of the leg, goes round the toe, the sole and the heel and ends
## across the opening. So its first points (the number given to _closed) are all that may cut the shoe free of what
## is behind it: the opening never cuts the leg.

const LINE := 2.0                 # the contour (px); the marks inside it are 1.4 - 1.9
const ICON_LINE := 1.5            # ... and of the large drawing on a tile
const FREE := 1.3                 # the white edge outside the contour
const FIT := 0.92                 # how large they sit on him

# --- 운동화: a thick sole, a tongue that stands up, one bold flash --------------------------------------------------
static var SNEAKER: Array[PackedVector2Array] = _closed([
	Vector2(8.2, 7.8), Vector2(11.6, 6.8), Vector2(14.0, 4.5), Vector2(13.4, 1.9), Vector2(10.6, 1.0), Vector2(3.0, 1.0),
	Vector2(-4.6, 1.0), Vector2(-6.3, 3.0), Vector2(-5.3, 6.4), Vector2(-5.9, 10.0), Vector2(-3.8, 10.6), Vector2(-0.6, 8.8),
	Vector2(2.4, 9.6), Vector2(4.8, 12.0), Vector2(6.4, 10.4),
], 9)
static var SNEAKER_SOLE: Array[PackedVector2Array] = _open([
	Vector2(-5.9, 4.6), Vector2(-1.0, 4.0), Vector2(5.0, 4.0), Vector2(9.6, 4.8), Vector2(13.7, 4.5),
])
static var SNEAKER_FLASH: Array[PackedVector2Array] = _closed([
	Vector2(5.4, 9.2), Vector2(7.0, 7.4), Vector2(3.6, 5.2), Vector2(-1.6, 5.2), Vector2(1.6, 7.0),
])

# --- 장화: a wide shaft up the shin, a turned rim, a round toe -------------------------------------------------------
static var RAIN: Array[PackedVector2Array] = _closed([
	Vector2(6.4, 7.7), Vector2(10.6, 7.2), Vector2(13.7, 4.6), Vector2(13.0, 1.8), Vector2(10.2, 1.0), Vector2(3.0, 1.3),
	Vector2(-4.2, 1.0), Vector2(-5.2, 2.6), Vector2(-4.1, 6.4), Vector2(-4.7, 14.6), Vector2(0.0, 14.2), Vector2(4.5, 14.6),
	Vector2(4.2, 9.6),
], 9)
static var RAIN_RIM: Array[PackedVector2Array] = _closed([
	Vector2(5.8, 17.2), Vector2(6.5, 15.4), Vector2(5.8, 13.7), Vector2(0.0, 13.2), Vector2(-6.0, 13.7), Vector2(-6.7, 15.4),
	Vector2(-5.9, 17.2), Vector2(0.0, 16.6),
])
static var RAIN_SHINE: Array[PackedVector2Array] = _open([
	Vector2(7.0, 5.6), Vector2(9.4, 5.2), Vector2(11.2, 3.9),
])

# --- 욕실 슬리퍼: a bare foot on a thick rubber sole, one broad band with holes in it for the water ----------------------------------------------------------
static var FOOT: Array[PackedVector2Array] = _closed([
	Vector2(2.2, 9.2), Vector2(6.6, 7.8), Vector2(9.8, 7.0), Vector2(12.4, 7.7), Vector2(14.7, 6.4), Vector2(14.8, 4.0),
	Vector2(12.0, 2.6), Vector2(4.0, 2.6), Vector2(-3.4, 2.6), Vector2(-5.6, 5.0), Vector2(-4.4, 8.2), Vector2(-1.6, 9.6),
])
static var SLIDE_SOLE: Array[PackedVector2Array] = _closed([
	Vector2(3.0, 2.6), Vector2(11.0, 2.9), Vector2(15.4, 3.3), Vector2(16.4, 1.9), Vector2(14.8, 0.5), Vector2(6.0, 0.4),
	Vector2(-6.4, 0.4), Vector2(-7.8, 1.6), Vector2(-6.6, 2.9),
], 9)
static var SLIDE_BAND: Array[PackedVector2Array] = _closed([
	Vector2(2.8, 11.0), Vector2(6.0, 10.9), Vector2(9.0, 9.0), Vector2(10.2, 6.0), Vector2(10.3, 1.8), Vector2(0.8, 1.8),
	Vector2(0.8, 6.6),
])
const SLIDE_HOLES: Array[Vector2] = [Vector2(3.6, 8.0), Vector2(6.7, 7.5), Vector2(3.4, 4.6), Vector2(6.8, 4.3)]

# --- 토끼 슬리퍼: the toe is the rabbit's head, the heel its tail -------------------------------------------------------
static var BUNNY: Array[PackedVector2Array] = _closed([
	Vector2(7.2, 11.6), Vector2(11.6, 10.2), Vector2(13.9, 6.5), Vector2(13.0, 2.6), Vector2(9.6, 1.0), Vector2(2.0, 1.0),
	Vector2(-4.2, 1.0), Vector2(-6.0, 3.4), Vector2(-5.0, 7.0), Vector2(-2.0, 7.9), Vector2(1.4, 7.6), Vector2(3.4, 9.8),
], 8)
static var BUNNY_TAIL: Array[PackedVector2Array] = _closed([
	Vector2(-4.4, 2.4), Vector2(-7.4, 2.2), Vector2(-9.4, 4.6), Vector2(-7.8, 7.2), Vector2(-4.8, 7.0),
])
## Its ears: up while he stands, thrown back while he runs (the same outline twice).
static var EAR_UP: Array[PackedVector2Array] = _even([
	Vector2(4.4, 9.4), Vector2(2.8, 14.0), Vector2(2.4, 18.6), Vector2(4.0, 21.4), Vector2(6.2, 21.0), Vector2(7.4, 17.6),
	Vector2(7.6, 13.4), Vector2(7.4, 10.0),
])
static var EAR_BACK: Array[PackedVector2Array] = _even([
	Vector2(4.2, 8.8), Vector2(-0.6, 10.4), Vector2(-5.0, 10.6), Vector2(-7.8, 12.0), Vector2(-7.4, 14.2), Vector2(-4.2, 15.2),
	Vector2(1.0, 14.8), Vector2(6.0, 11.6),
])

# --- 롤러스케이트: a high laced boot on a plate and two wheels ---------------------------------------------------------
static var SKATE: Array[PackedVector2Array] = _closed([
	Vector2(6.6, 11.6), Vector2(10.4, 10.9), Vector2(13.2, 8.6), Vector2(12.4, 6.2), Vector2(4.0, 6.1), Vector2(-4.4, 6.1),
	Vector2(-5.0, 8.4), Vector2(-4.1, 11.6), Vector2(-5.0, 16.6), Vector2(-0.4, 16.2), Vector2(4.6, 17.4), Vector2(4.4, 13.6),
], 7)
static var SKATE_CUFF: Array[PackedVector2Array] = _closed([
	Vector2(4.6, 17.4), Vector2(4.6, 14.4), Vector2(0.0, 13.4), Vector2(-4.6, 13.8), Vector2(-5.0, 16.6), Vector2(-0.4, 16.2),
])
const WHEEL := 3.0
const WHEEL_X := [-2.4, 9.4]

# --- 날개 신발: a slim shoe, a pair of wings at the ankle ----------------------------------------------------------------
static var WINGED: Array[PackedVector2Array] = _closed([
	Vector2(6.2, 7.2), Vector2(10.4, 5.4), Vector2(14.6, 4.7), Vector2(15.6, 3.2), Vector2(13.0, 1.4), Vector2(8.0, 1.0),
	Vector2(2.0, 1.0), Vector2(-4.2, 1.0), Vector2(-5.4, 3.2), Vector2(-4.4, 6.6), Vector2(-4.0, 9.4), Vector2(-0.4, 7.8),
	Vector2(3.6, 9.4),
], 9)
static var WINGED_SOLE: Array[PackedVector2Array] = _closed([
	Vector2(-4.2, 1.0), Vector2(-5.2, 3.4), Vector2(0.0, 3.2), Vector2(6.0, 2.6), Vector2(11.0, 3.6), Vector2(14.8, 4.6),
	Vector2(15.6, 3.2), Vector2(13.0, 1.4), Vector2(8.0, 1.0), Vector2(2.0, 1.0),
])
static var WINGED_STRAP: Array[PackedVector2Array] = _open([
	Vector2(5.4, 7.6), Vector2(3.6, 6.4), Vector2(2.0, 4.2),
])
## The wing, from where it grows out of the heel (x < 0 = back): the leading edge up to the first feather, then three
## round feather ends with a notch between them, and back under it. Five drawings of it, point for point the same
## wing. They are held one after the other, never turned: a beat is up, out, down, folded in.
static var WING_UP: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.0), Vector2(1.6, 3.4), Vector2(-0.8, 8.8), Vector2(-5.4, 13.4), Vector2(-11.4, 17.2), Vector2(-14.0, 16.6),
	Vector2(-13.2, 13.8), Vector2(-12.2, 11.8), Vector2(-14.8, 11.4), Vector2(-16.2, 9.0), Vector2(-13.8, 7.2), Vector2(-11.7, 5.9),
	Vector2(-13.4, 5.0), Vector2(-13.8, 2.4), Vector2(-10.4, 1.0), Vector2(-4.4, -1.8),
])
static var WING_OUT: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.6), Vector2(1.2, 2.8), Vector2(-4.0, 6.6), Vector2(-10.6, 7.8), Vector2(-17.6, 7.0), Vector2(-19.2, 4.8),
	Vector2(-16.8, 3.4), Vector2(-14.6, 2.9), Vector2(-17.0, 1.6), Vector2(-17.4, -1.0), Vector2(-14.4, -1.4), Vector2(-12.0, -1.2),
	Vector2(-12.8, -2.8), Vector2(-12.0, -5.0), Vector2(-8.6, -4.6), Vector2(-3.4, -3.6),
])
static var WING_DOWN: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.2), Vector2(0.6, 3.0), Vector2(-4.8, 5.0), Vector2(-10.8, 3.4), Vector2(-16.2, -1.4), Vector2(-16.8, -4.0),
	Vector2(-14.0, -4.0), Vector2(-12.0, -2.9), Vector2(-13.0, -4.8), Vector2(-12.2, -7.0), Vector2(-9.4, -6.0), Vector2(-8.1, -4.4),
	Vector2(-8.2, -5.8), Vector2(-6.6, -7.2), Vector2(-4.4, -5.6), Vector2(-1.6, -3.4),
])
static var WING_IN: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.0), Vector2(1.6, 3.6), Vector2(-1.0, 7.8), Vector2(-5.4, 9.4), Vector2(-10.8, 7.8), Vector2(-12.2, 5.6),
	Vector2(-10.0, 4.8), Vector2(-8.8, 4.7), Vector2(-10.4, 3.4), Vector2(-10.8, 1.0), Vector2(-8.4, 0.8), Vector2(-7.1, 1.0),
	Vector2(-8.0, -0.6), Vector2(-7.4, -2.6), Vector2(-5.0, -2.2), Vector2(-2.0, -2.4),
])
static var WING_REST: Array[PackedVector2Array] = _wing_form([
	Vector2(1.4, -1.4), Vector2(1.6, 2.6), Vector2(-0.4, 7.2), Vector2(-4.2, 11.0), Vector2(-9.4, 14.2), Vector2(-11.8, 13.6),
	Vector2(-11.0, 11.0), Vector2(-9.9, 9.2), Vector2(-12.0, 8.8), Vector2(-13.2, 6.6), Vector2(-11.0, 5.0), Vector2(-9.2, 4.1),
	Vector2(-10.4, 3.4), Vector2(-10.6, 1.0), Vector2(-7.8, 0.0), Vector2(-3.4, -2.2),
])
const WING_BEAT := 0.07           # seconds each of them is held
const WING_X := -2.6              # where it grows from
const WING_Y := 6.8

# --- 구멍 난 양말: it has slid down his shin, and his big toe looks out ------------------------------------------------------
static var SOCK: Array[PackedVector2Array] = _closed([
	Vector2(5.0, 8.4), Vector2(9.0, 7.2), Vector2(11.4, 5.6), Vector2(11.6, 2.4), Vector2(9.4, 1.0), Vector2(3.0, 1.3),
	Vector2(-3.8, 1.0), Vector2(-5.6, 3.2), Vector2(-4.4, 6.4), Vector2(-5.4, 9.0), Vector2(-4.2, 11.4), Vector2(-5.0, 15.0),
	Vector2(0.0, 14.4), Vector2(4.6, 15.4), Vector2(4.0, 12.0), Vector2(5.2, 10.2),
], 7)
static var SOCK_BAND: Array[PackedVector2Array] = _closed([
	Vector2(4.4, 14.0), Vector2(4.2, 11.8), Vector2(0.0, 11.0), Vector2(-4.2, 11.4), Vector2(-4.8, 13.6), Vector2(0.0, 13.0),
])
static var SOCK_HEEL: Array[PackedVector2Array] = _closed([
	Vector2(-5.2, 5.0), Vector2(-2.2, 4.4), Vector2(-0.6, 1.3), Vector2(-3.8, 1.0), Vector2(-5.5, 3.0),
])
static var TOE: Array[PackedVector2Array] = _closed([
	Vector2(9.4, 7.0), Vector2(12.6, 8.4), Vector2(15.6, 7.4), Vector2(16.6, 4.8), Vector2(15.2, 2.2), Vector2(12.0, 1.4), Vector2(9.4, 2.4),
], 5)

# --- 고무신: one pull from the heel to a nose that turns up; a padded white sock stands in it -----------------------------------
static var GOMU: Array[PackedVector2Array] = _closed([
	Vector2(8.6, 5.4), Vector2(12.4, 5.6), Vector2(15.8, 9.6), Vector2(17.4, 9.4), Vector2(16.4, 4.8), Vector2(13.0, 1.4), Vector2(7.0, 0.9),
	Vector2(-3.6, 0.9), Vector2(-6.6, 2.8), Vector2(-6.4, 7.0), Vector2(-4.4, 6.9), Vector2(-1.0, 6.0), Vector2(4.0, 5.0),
], 10)
static var GOMU_SOCK: Array[PackedVector2Array] = _closed([
	Vector2(3.6, 9.8), Vector2(7.6, 7.8), Vector2(11.2, 5.6), Vector2(10.0, 3.0), Vector2(-3.0, 3.0), Vector2(-5.2, 6.0), Vector2(-3.8, 9.6),
	Vector2(-4.2, 12.6), Vector2(0.0, 12.0), Vector2(3.8, 13.0),
], 4)
static var GOMU_LINE: Array[PackedVector2Array] = _open([
	Vector2(-5.6, 3.6), Vector2(0.0, 2.8), Vector2(8.0, 2.8), Vector2(13.0, 4.0),
])

# --- 하이힐: all of it hangs between a point and a needle (the leg ends inside it: SkinLook.Dress.lift) -------------------------
static var HEEL: Array[PackedVector2Array] = _closed([
	Vector2(4.0, 9.6), Vector2(8.4, 4.8), Vector2(13.6, 3.4), Vector2(17.8, 1.7), Vector2(17.0, 0.6), Vector2(11.4, 0.5), Vector2(7.6, 1.2),
	Vector2(4.4, 4.0), Vector2(0.4, 6.6), Vector2(-3.4, 7.0), Vector2(-4.4, 3.6), Vector2(-4.7, 0.3), Vector2(-6.5, 0.3), Vector2(-7.0, 4.4),
	Vector2(-8.0, 9.4), Vector2(-7.2, 12.4), Vector2(-4.8, 13.0), Vector2(-1.4, 10.6), Vector2(1.6, 9.0),
], 6)
# (an arch is not seen whole from any one point: its fill is the front of it and the cup with the needle)
static var HEEL_FRONT: Array[PackedVector2Array] = _closed([
	Vector2(1.2, 9.0), Vector2(4.0, 9.6), Vector2(8.4, 4.8), Vector2(13.6, 3.4), Vector2(17.8, 1.7), Vector2(17.0, 0.6), Vector2(11.4, 0.5), Vector2(7.6, 1.2),
	Vector2(4.4, 4.0), Vector2(0.4, 6.6),
])
static var HEEL_CUP: Array[PackedVector2Array] = _closed([
	Vector2(1.6, 9.0), Vector2(0.8, 6.6), Vector2(-3.4, 7.0), Vector2(-4.4, 3.6), Vector2(-4.7, 0.3), Vector2(-6.5, 0.3), Vector2(-7.0, 4.4),
	Vector2(-8.0, 9.4), Vector2(-7.2, 12.4), Vector2(-4.8, 13.0), Vector2(-1.4, 10.6),
])
static var HEEL_SHINE: Array[PackedVector2Array] = _open([Vector2(7.6, 3.9), Vector2(10.4, 2.6), Vector2(13.4, 2.2)])
static var BOW_A: Array[PackedVector2Array] = _closed([
	Vector2(8.0, 6.2), Vector2(5.0, 9.8), Vector2(3.0, 9.4), Vector2(3.2, 5.8), Vector2(5.0, 4.6),
])
static var BOW_B: Array[PackedVector2Array] = _closed([
	Vector2(8.0, 6.2), Vector2(10.4, 10.0), Vector2(12.6, 9.0), Vector2(12.8, 5.6), Vector2(10.8, 4.6),
])

# --- 오리발: longer than his shin; the blade slaps down after every step ------------------------------------------------------
static var FIN_FLAT: Array[PackedVector2Array] = _even([
	Vector2(5.4, 7.0), Vector2(11.0, 5.4), Vector2(18.0, 6.2), Vector2(25.6, 8.4), Vector2(28.4, 7.0), Vector2(28.0, 1.6), Vector2(19.0, 0.8),
	Vector2(8.0, 0.8), Vector2(0.0, 0.8), Vector2(3.0, 4.0),
])
static var FIN_BENT: Array[PackedVector2Array] = _even([
	Vector2(5.4, 7.0), Vector2(11.0, 6.6), Vector2(16.4, 10.0), Vector2(20.4, 16.6), Vector2(23.4, 17.2), Vector2(26.2, 12.6), Vector2(21.0, 5.0),
	Vector2(11.0, 1.4), Vector2(0.0, 0.8), Vector2(3.0, 4.0),
])
static var FIN_SHOE: Array[PackedVector2Array] = _closed([
	Vector2(4.6, 8.6), Vector2(9.4, 6.2), Vector2(11.6, 3.4), Vector2(10.4, 1.0), Vector2(-3.8, 0.8), Vector2(-5.6, 2.8), Vector2(-5.0, 6.8),
	Vector2(-3.2, 8.4), Vector2(0.4, 7.6),
], 4)

# --- 휴지 상자: he has stepped into one, and now it is a shoe ----------------------------------------------------------------
static var BOX_U: Array[PackedVector2Array] = _hard([
	Vector2(2.0, 9.7), Vector2(14.8, 9.6), Vector2(15.4, 9.0), Vector2(15.8, 1.4), Vector2(15.2, 0.8), Vector2(-7.0, 0.8), Vector2(-7.6, 1.4), Vector2(-7.0, 9.2), Vector2(-6.4, 9.8),
], 6)
static var BOX_BAND: Array[PackedVector2Array] = _hard([
	Vector2(15.7, 5.2), Vector2(15.8, 2.8), Vector2(-7.5, 2.8), Vector2(-7.3, 5.2),
])
static var TISSUE: Array[PackedVector2Array] = _closed([
	Vector2(8.2, 9.6), Vector2(11.0, 12.6), Vector2(13.4, 14.0), Vector2(11.2, 15.0), Vector2(10.6, 18.6), Vector2(8.0, 16.6), Vector2(5.4, 18.0),
	Vector2(4.8, 14.2), Vector2(3.0, 12.8), Vector2(4.4, 9.6),
], 6)

# --- 축구화: low, light, a flash like a bolt along it, studs ------------------------------------------------------------------
static var CLEAT: Array[PackedVector2Array] = _closed([
	Vector2(5.6, 8.6), Vector2(9.6, 7.0), Vector2(14.2, 5.4), Vector2(15.8, 3.8), Vector2(14.4, 2.6), Vector2(6.0, 2.8), Vector2(-4.4, 2.6),
	Vector2(-5.8, 4.2), Vector2(-5.0, 7.4), Vector2(-5.2, 10.2), Vector2(-3.0, 10.4), Vector2(-0.4, 8.8), Vector2(2.4, 9.4), Vector2(4.0, 10.8),
], 6)
static var CLEAT_FLASH: Array[PackedVector2Array] = _closed([
	Vector2(8.8, 6.9), Vector2(5.6, 3.4), Vector2(2.6, 3.3), Vector2(4.8, 5.4), Vector2(-0.6, 4.6), Vector2(4.0, 8.4),
])
const STUDS: Array[float] = [-3.6, 0.8, 7.4, 12.0]

# --- 용수철 신발: a plate, a spring and a plate (the leg ends on the upper one) ------------------------------------------------
static var HOP: Array[PackedVector2Array] = _closed([
	Vector2(5.4, 8.2), Vector2(9.8, 7.0), Vector2(12.2, 4.2), Vector2(11.2, 1.4), Vector2(4.0, 1.2), Vector2(-4.4, 1.2), Vector2(-5.6, 3.6),
	Vector2(-4.6, 7.4), Vector2(-3.4, 9.2), Vector2(1.6, 8.8),
], 5)

# --- 상어 슬리퍼: it has him by the shin -------------------------------------------------------------------------------------
static var SHARK: Array[PackedVector2Array] = _closed([
	Vector2(5.0, 10.6), Vector2(9.6, 11.0), Vector2(14.4, 9.4), Vector2(18.4, 6.6), Vector2(16.0, 5.4), Vector2(10.0, 4.8), Vector2(13.6, 2.8),
	Vector2(12.4, 1.0), Vector2(6.0, 0.8), Vector2(-3.4, 0.8), Vector2(-5.8, 2.6), Vector2(-5.4, 6.0), Vector2(-3.4, 8.4), Vector2(1.0, 9.6),
], 9)
static var SHARK_TAIL: Array[PackedVector2Array] = _closed([
	Vector2(-4.0, 7.0), Vector2(-7.8, 9.0), Vector2(-12.4, 12.4), Vector2(-10.8, 7.0), Vector2(-12.0, 1.6), Vector2(-7.6, 3.0), Vector2(-4.0, 2.6),
])
static var SHARK_BELLY: Array[PackedVector2Array] = _closed([
	Vector2(9.6, 4.6), Vector2(13.0, 2.8), Vector2(12.2, 1.2), Vector2(6.0, 1.0), Vector2(-3.0, 1.0), Vector2(1.0, 3.4), Vector2(5.6, 4.6),
])
static var SHARK_JAW: Array[PackedVector2Array] = _closed([
	Vector2(17.0, 5.9), Vector2(12.6, 6.4), Vector2(8.4, 5.6), Vector2(6.6, 4.4), Vector2(8.8, 3.6), Vector2(13.0, 3.0), Vector2(10.6, 4.6),
])
static var SHARK_FIN: Array[PackedVector2Array] = _closed([
	Vector2(-0.6, 8.6), Vector2(-3.4, 11.2), Vector2(-6.4, 16.2), Vector2(-1.4, 14.8), Vector2(3.8, 9.6),
])

# --- 스케이트: a slim white boot with a fur edge on one long blade ------------------------------------------------------------
static var ICE: Array[PackedVector2Array] = _closed([
	Vector2(5.0, 11.8), Vector2(9.2, 10.8), Vector2(13.2, 9.0), Vector2(13.6, 6.6), Vector2(8.0, 6.0), Vector2(-3.4, 6.0), Vector2(-4.8, 7.6),
	Vector2(-3.9, 11.4), Vector2(-4.6, 16.6), Vector2(0.0, 16.0), Vector2(4.4, 16.8), Vector2(3.8, 13.6),
], 5)
static var ICE_BLADE: Array[PackedVector2Array] = _closed([
	Vector2(15.0, 3.0), Vector2(17.8, 5.4), Vector2(18.2, 3.6), Vector2(15.4, 0.5), Vector2(4.0, 0.4), Vector2(-7.4, 0.5), Vector2(-7.4, 2.2), Vector2(4.0, 2.4),
])
static var ICE_FUR: Array[PackedVector2Array] = _closed([
	Vector2(6.0, 16.8), Vector2(6.8, 18.8), Vector2(4.4, 20.4), Vector2(1.8, 19.8), Vector2(-0.8, 20.6), Vector2(-3.0, 19.6), Vector2(-5.8, 19.8),
	Vector2(-6.8, 17.6), Vector2(-5.4, 15.6), Vector2(-2.6, 16.0), Vector2(0.0, 15.0), Vector2(3.2, 15.8),
])

# --- 괴물 발: fur that stands off in tufts, three claws, no heel anyone could name ----------------------------------------------
static var FUR: Array[PackedVector2Array] = _hard([
	Vector2(4.6, 15.0), Vector2(5.4, 11.8), Vector2(10.6, 11.4), Vector2(14.6, 8.2), Vector2(16.0, 4.0), Vector2(14.4, 1.0), Vector2(4.0, 1.0),
	Vector2(-6.4, 1.0), Vector2(-9.0, 2.6), Vector2(-6.6, 5.0), Vector2(-8.4, 8.4), Vector2(-5.6, 9.4), Vector2(-7.0, 13.6), Vector2(-4.0, 13.4),
	Vector2(-3.8, 16.8), Vector2(-0.8, 14.8), Vector2(2.2, 17.4),
], 7)
static var FUR_SPOT: Array[PackedVector2Array] = _closed([
	Vector2(1.2, 8.6), Vector2(3.8, 8.2), Vector2(4.4, 5.8), Vector2(2.0, 4.6), Vector2(-0.4, 6.0),
])
static var CLAW: Array[PackedVector2Array] = _closed([
	Vector2(-1.8, 3.8), Vector2(1.0, 4.2), Vector2(3.2, 2.2), Vector2(4.4, 0.4), Vector2(1.0, 0.5), Vector2(-1.9, 0.8),
])

# --- 로켓 신발: a round nose, a fin, and what it burns ------------------------------------------------------------------------
static var ROCKET: Array[PackedVector2Array] = _closed([
	Vector2(5.4, 11.4), Vector2(10.4, 10.4), Vector2(15.4, 7.4), Vector2(18.2, 4.6), Vector2(15.4, 2.2), Vector2(10.0, 1.2), Vector2(2.0, 1.2),
	Vector2(-5.0, 1.8), Vector2(-6.4, 4.8), Vector2(-5.4, 9.0), Vector2(-4.0, 13.0), Vector2(0.0, 12.4), Vector2(4.6, 13.4),
], 6)
static var ROCKET_NOSE: Array[PackedVector2Array] = _closed([
	Vector2(11.0, 10.0), Vector2(15.4, 7.4), Vector2(18.2, 4.6), Vector2(15.4, 2.2), Vector2(11.0, 1.4), Vector2(12.4, 5.6),
])
static var ROCKET_FIN: Array[PackedVector2Array] = _closed([
	Vector2(-1.4, 7.4), Vector2(-5.4, 9.6), Vector2(-11.0, 14.6), Vector2(-11.8, 10.4), Vector2(-10.0, 5.6), Vector2(-5.0, 3.6),
])
static var NOZZLE: Array[PackedVector2Array] = _closed([
	Vector2(-4.6, 7.0), Vector2(-8.8, 7.8), Vector2(-9.4, 4.4), Vector2(-8.8, 1.2), Vector2(-4.6, 2.0),
])

# --- 구름 신발: he walks a hand's breadth over the floor -----------------------------------------------------------------------
static var CLOUD: Array[Array] = [
	_closed([
		Vector2(5.0, 11.0), Vector2(7.4, 13.8), Vector2(12.0, 13.2), Vector2(13.2, 9.4), Vector2(17.4, 9.6), Vector2(19.8, 6.0), Vector2(17.8, 2.4), Vector2(13.6, 2.2),
		Vector2(10.0, 0.4), Vector2(5.4, 1.8), Vector2(1.0, 0.4), Vector2(-3.4, 1.8), Vector2(-8.0, 0.8), Vector2(-11.4, 4.0), Vector2(-9.6, 8.0), Vector2(-6.2, 8.4),
		Vector2(-5.8, 12.6), Vector2(-1.6, 13.8), Vector2(1.6, 11.4),
	], 8),
	_closed([
		Vector2(5.4, 11.6), Vector2(8.0, 13.0), Vector2(11.4, 12.8), Vector2(13.6, 10.0), Vector2(17.0, 10.4), Vector2(20.6, 6.8), Vector2(18.2, 2.0), Vector2(13.0, 1.8),
		Vector2(9.4, 0.8), Vector2(5.0, 1.4), Vector2(0.4, 0.8), Vector2(-3.8, 1.4), Vector2(-8.6, 1.4), Vector2(-12.0, 4.8), Vector2(-9.0, 8.6), Vector2(-6.4, 9.0),
		Vector2(-5.2, 13.4), Vector2(-1.2, 13.2), Vector2(1.8, 12.2),
	], 8),
]
static var CLOUD_SHADE: Array[PackedVector2Array] = _closed([
	Vector2(18.8, 5.4), Vector2(17.2, 3.0), Vector2(13.4, 2.8), Vector2(10.0, 1.0), Vector2(5.4, 2.4), Vector2(1.0, 1.0), Vector2(-3.4, 2.4), Vector2(-8.0, 1.6), Vector2(-10.4, 4.6),
	Vector2(-6.4, 4.4), Vector2(-3.0, 5.4), Vector2(1.0, 4.0), Vector2(5.4, 5.6), Vector2(10.0, 4.0), Vector2(14.0, 5.8),
])

## The far side of the opening, seen only on a tile (on him the leg stands in it): x across it, y up.
static var MOUTH: Array[PackedVector2Array] = _closed([
	Vector2(-1.0, 0.0), Vector2(-0.6, 0.8), Vector2(0.0, 1.0), Vector2(0.6, 0.8), Vector2(1.0, 0.0), Vector2(0.6, -0.8), Vector2(0.0, -1.0), Vector2(-0.6, -0.8),
])

## Set by whoever draws the figure several times its own size (UiKit.figure): the finer outlines are used.
static var large := false

# the foot being drawn: its basis, its shin's lean (sine and cosine of the angle), where a shaft starts to follow it,
# the one tone of a hit (alpha 0 = its own colours), the pen
static var _o := Vector2.ZERO
static var _fw := Vector2.RIGHT
static var _up := Vector2.UP
static var _s := 1.0
static var _sn := 0.0
static var _cs := 1.0
static var _hinge := INF
static var _mono := Color(0, 0, 0, 0)
static var _line := LINE
static var _fine := 0              # which density of the outlines (0 on him, 1 large)
static var _tile := false         # drawn alone, without a leg in it
static var _b := PackedVector2Array()


## One shoe. `o` = the point of the sole under the ankle, `fw` / `up` = px axes toward the toe / off the ground;
## `t` seconds (< 0 = a still picture), `run` 0 stands .. 1 runs; `mono` with alpha = a silhouette in that colour.
static func draw(ci: CanvasItem, id: StringName, o: Vector2, fw: Vector2, up: Vector2, front: bool, t: float, run: float, mono: Color) -> void:
	_line = LINE
	_fine = 1 if large else 0
	_tile = false
	pose(ci, id, o, fw * FIT, up * FIT, Rig.shin_lean(front), front, t, run, mono)


## The shoe alone, large, in the middle of `r`: one shoe from the side, its toe to the right.
static func icon(ci: CanvasItem, id: StringName, r: Rect2, t: float) -> void:
	var box: Rect2 = BOX.get(id, BOX_ANY)
	var k := minf(r.size.x * 0.82 / box.size.x, r.size.y * 0.9 / box.size.y)
	var c := box.get_center()
	_line = ICON_LINE
	_fine = 1
	_tile = true
	pose(ci, id, r.get_center() + Vector2(-c.x, c.y) * k, Vector2(k, 0.0), Vector2(0.0, -k), 0.0, true, t, 0.0, Color(0, 0, 0, 0))


## What each drawing fills on a tile (px, y up), its contour included.
const BOX_ANY := Rect2(-7.0, 0.0, 22.0, 13.0)
const BOX := {
	&"shoes_sneaker": Rect2(-7.1, 0.0, 21.8, 12.9),
	&"shoes_rain": Rect2(-7.4, 0.0, 21.8, 18.2),
	&"shoes_slide": Rect2(-7.8, 0.0, 24.4, 11.6),
	&"shoes_bunny": Rect2(-10.2, 0.0, 25.0, 22.2),
	&"shoes_roller": Rect2(-5.8, 0.0, 20.0, 18.4),
	&"shoes_wing": Rect2(-17.4, 0.0, 34.2, 26.0),
	&"shoes_sock": Rect2(-6.6, 0.0, 24.2, 16.4),
	&"shoes_gomusin": Rect2(-7.6, 0.0, 26.0, 14.0),
	&"shoes_heel": Rect2(-9.0, -0.6, 28.0, 14.6),
	&"shoes_flipper": Rect2(-6.6, -0.2, 36.2, 10.4),
	&"shoes_tissue": Rect2(-8.6, -0.2, 25.6, 19.8),
	&"shoes_cleats": Rect2(-6.8, -0.4, 23.6, 12.2),
	&"shoes_spring": Rect2(-7.4, -0.8, 21.4, 22.6),
	&"shoes_shark": Rect2(-12.4, -0.2, 31.8, 17.4),
	&"shoes_ice": Rect2(-8.4, -0.6, 27.4, 22.2),
	&"shoes_monster": Rect2(-10.0, -0.6, 29.6, 19.0),
	&"shoes_rocket": Rect2(-22.0, 0.0, 41.2, 15.6),
	&"shoes_cloud": Rect2(-13.0, -0.2, 34.6, 16.6),
}

## The shoes that are open below or stand him on something: his leg ends this many px above his ankle, inside them.
const LIFT := {&"shoes_roller": 9.0, &"shoes_heel": 8.0, &"shoes_ice": 9.0, &"shoes_spring": 13.0}


## The drawing itself. `lean` = how far the shin leans toward the toe for each px it rises: a shaft goes along it.
static func pose(ci: CanvasItem, id: StringName, o: Vector2, fw: Vector2, up: Vector2, lean: float, front: bool, t: float, run: float, mono: Color) -> void:
	_o = o
	_fw = fw
	_up = up
	_s = fw.length()
	_mono = mono
	_hinge = INF
	var k := clampf(lean, -0.5, 0.5)
	_cs = 1.0 / sqrt(1.0 + k * k)
	_sn = k * _cs
	match id:
		&"shoes_sneaker": _sneaker(ci)
		&"shoes_rain": _rain(ci)
		&"shoes_slide": _slide(ci)
		&"shoes_bunny": _bunny(ci, front, t, run)
		&"shoes_roller": _roller(ci, front, t, run)
		&"shoes_wing": _winged(ci, front, t, run)
		&"shoes_sock": _sock(ci, front, t)
		&"shoes_gomusin": _gomusin(ci)
		&"shoes_heel": _heel(ci)
		&"shoes_flipper": _flipper(ci, front, t, run)
		&"shoes_tissue": _tissue(ci, front, t, run)
		&"shoes_cleats": _cleats(ci)
		&"shoes_spring": _spring(ci, front, t, run)
		&"shoes_shark": _shark(ci, front, t)
		&"shoes_ice": _ice(ci)
		&"shoes_monster": _monster(ci)
		&"shoes_rocket": _rocket(ci, front, t, run)
		&"shoes_cloud": _cloud(ci, front, t, run)


## The opening of the shoe between two points of its rim, `h` px deep.
static func _mouth(ci: CanvasItem, x0: float, y0: float, x1: float, y1: float, h: float, col: Color) -> void:
	if not _tile:
		return
	var n := _lay(MOUTH)
	var a := _at(x0, y0)
	var b := _at(x1, y1)
	var x := (b - a) * 0.5
	var y := Vector2(x.y, -x.x).normalized() * (h * _s)
	var pts := MOUTH[1]
	for i in n:
		_b[i] = a + x + x * pts[i].x + y * pts[i].y
	Ink.poly(ci, _b, a + x, col, n)
	Ink.loop(ci, _b, _line * _s, Pal.DARK, n)


static func _sneaker(ci: CanvasItem) -> void:
	_mouth(ci, -4.6, 10.2, 4.2, 11.0, 1.7, Pal.COURT_MID)
	_free(ci, SNEAKER)
	_fill(ci, SNEAKER, 3.0, 4.6, Pal.LIGHT)
	if _mono.a <= 0.0:
		_patch(ci, SNEAKER_FLASH, 2.8, 6.8, Pal.SHOE_BLUE)
		_pen(ci, SNEAKER_SOLE, 1.4, Pal.DARK)
	_edge(ci, SNEAKER)


static func _rain(ci: CanvasItem) -> void:
	_hinge = 6.0
	_mouth(ci, -5.7, 16.9, 5.7, 16.9, 1.9, Pal.COURT_MID)
	_free(ci, RAIN)
	_fill(ci, RAIN, 0.4, 5.0, Pal.SHOE_RUBBER)
	_edge(ci, RAIN)
	if _mono.a <= 0.0:
		_pen(ci, RAIN_SHINE, 1.6, Pal.LIGHT)
	_fill(ci, RAIN_RIM, 0.0, 15.2, Pal.SHOE_RUBBER_B)
	_edge(ci, RAIN_RIM)


static func _slide(ci: CanvasItem) -> void:
	_mouth(ci, 0.4, 2.6, 2.4, 10.7, 2.7, Pal.COURT_MID)
	_free(ci, SLIDE_SOLE)
	if not _tile:
		_fill(ci, FOOT, 3.0, 5.6, Pal.LIGHT)
		_edge(ci, FOOT, 0.8)
	_fill(ci, SLIDE_SOLE, 4.0, 1.7, Pal.SHOE_LILAC)
	_edge(ci, SLIDE_SOLE, 0.8)
	_fill(ci, SLIDE_BAND, 6.0, 5.4, Pal.SHOE_LILAC)
	_edge(ci, SLIDE_BAND, 0.8)
	if _mono.a > 0.0:
		return
	for h in SLIDE_HOLES:
		Ink.disc(ci, _at(h.x, h.y), 0.85 * _s, Pal.DARK)


static func _bunny(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	var back := smoothstep(0.1, 0.8, run)
	var flap := 0.0
	if t >= 0.0:
		flap = back * 0.16 * sin(t * 19.0 + (0.0 if front else 1.7))
	_mouth(ci, -4.4, 7.4, 2.4, 8.4, 1.8, Pal.SHOE_LILAC)
	_free(ci, BUNNY)
	_fill(ci, BUNNY_TAIL, -6.4, 4.8, Pal.LIGHT)
	_edge(ci, BUNNY_TAIL)
	_ear(ci, back * 0.7 - 0.14 - flap, 2.6)
	_ear(ci, back + flap, 0.0)
	_fill(ci, BUNNY, 4.0, 5.0, Pal.LIGHT)
	_edge(ci, BUNNY)
	if _mono.a > 0.0:
		return
	Ink.disc(ci, _at(8.8, 6.9), 1.15 * _s, Pal.DARK)
	Ink.disc(ci, _at(13.4, 6.4), 1.3 * _s, Pal.DARK)


static func _ear(ci: CanvasItem, back: float, dx: float) -> void:
	var n := _mix(EAR_UP, EAR_BACK, back, dx)
	var c := Vector2(5.2, 14.0).lerp(Vector2(-1.0, 12.4), back)
	Ink.poly(ci, _b, _at(c.x + dx, c.y), _tone(Pal.LIGHT), n)
	Ink.loop(ci, _b, _line * _s, _tone(Pal.DARK), n)
	if _mono.a <= 0.0:
		var a := Vector2(5.7, 12.4).lerp(Vector2(1.6, 11.8), back)
		var b := Vector2(4.8, 18.2).lerp(Vector2(-4.4, 13.0), back)
		Ink.stroke(ci, _at(a.x + dx, a.y), _at(b.x + dx, b.y), 1.8 * _s, Pal.SHOE_LILAC)


static func _roller(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	_hinge = 10.0
	_mouth(ci, -4.8, 16.6, 4.4, 17.2, 1.6, Pal.COURT_MID)
	_free(ci, SKATE)
	var turn := 0.5 if t < 0.0 or run < 0.1 else t * 15.0 + (0.0 if front else 1.2)
	var spoke := (_fw * cos(turn) - _up * sin(turn)) * (WHEEL - 1.9)
	for x: float in WHEEL_X:
		var c := _at(x, WHEEL)
		Ink.disc(ci, c, WHEEL * _s, _tone(Pal.DARK))
		if _mono.a <= 0.0:
			Ink.disc(ci, c, (WHEEL - _line * 0.6) * _s, Pal.SHOE_CYAN)
			Ink.stroke(ci, c - spoke, c + spoke, 1.4 * _s, Pal.LIGHT)
	Ink.stroke(ci, _at(-3.8, 5.6), _at(12.0, 5.6), 2.0 * _s, _tone(Pal.DARK))
	Ink.stroke(ci, _at(13.0, 5.6), _at(14.2, 3.4), 2.4 * _s, _tone(Pal.DARK))
	_fill(ci, SKATE, 0.6, 9.0, Pal.SHOE_SKATE)
	if _mono.a <= 0.0:
		_patch(ci, SKATE_CUFF, 0.0, 15.2, Pal.LIGHT)
		Ink.stroke(ci, _at(3.0, 9.6), _at(5.6, 11.0), 1.5 * _s, Pal.LIGHT)
		Ink.stroke(ci, _at(1.2, 11.2), _at(3.8, 12.6), 1.5 * _s, Pal.LIGHT)
	_edge(ci, SKATE)


static func _winged(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	var w := WING_REST
	var sway := 0.0
	if _tile:
		w = WING_UP
	elif run > 0.2 and t >= 0.0:
		match int(t / WING_BEAT + (0.0 if front else 2.0)) % 4:
			0: w = WING_UP
			1: w = WING_OUT
			2: w = WING_DOWN
			3: w = WING_IN
	if t >= 0.0 and run <= 0.2:
		sway = 0.06 * sin(t * 2.4 + (0.0 if front else 0.8))
	_mouth(ci, -3.6, 9.2, 3.2, 9.2, 1.5, Pal.COURT_MID)
	_free(ci, WINGED)
	_wing(ci, w, 1.6, 1.2, 0.2 + sway * 0.6, true)
	_fill(ci, WINGED, 2.0, 4.0, Pal.LIGHT)
	if _mono.a <= 0.0:
		_patch(ci, WINGED_SOLE, 3.0, 2.2, Pal.SHOE_CYAN)
		_pen(ci, WINGED_STRAP, 1.9, Pal.SHOE_SKATE)
	_edge(ci, WINGED)
	_wing(ci, w, 0.0, 0.0, sway, false)


## A wing in one of its drawings, `turn` radians further up. The `far` one of the pair is a violet edge behind it.
static func _wing(ci: CanvasItem, w: Array[PackedVector2Array], dx: float, dy: float, turn: float, far: bool) -> void:
	var o := _o
	var fw := _fw
	var up := _up
	_o = _at(WING_X + dx, WING_Y + dy)
	_fw = fw * cos(turn) - up * sin(turn)
	_up = up * cos(turn) + fw * sin(turn)
	if far:
		# (the near one covers the rest of it)
		_fill(ci, w, WING_MID.x, WING_MID.y, Pal.SHOE_LILAC)
		var m := _lay(w, 0.0, 0.0, LEAD)
		Ink.path(ci, _b, _line * 0.85 * _s, _tone(Pal.DARK), -1.0, m, false)
	else:
		_fill(ci, w, WING_MID.x, WING_MID.y, Pal.LIGHT)
		if _mono.a <= 0.0:
			_patch(ci, w, WING_MID.x * 0.52, WING_MID.y * 0.52, Pal.SHOE_CYAN, COVERT)
			for q in w[NOTCH]:
				Ink.taper(ci, _at(q.x, q.y), _at(q.x * 0.6, q.y * 0.6), 1.5 * _s, 0.8 * _s, Pal.DARK)
		_edge(ci, w, 0.85)
	_o = o
	_fw = fw
	_up = up


static func _sock(ci: CanvasItem, front: bool, t: float) -> void:
	_hinge = 6.0
	_mouth(ci, -4.8, 14.8, 4.4, 15.2, 1.6, Pal.COURT_MID)
	_free(ci, SOCK)
	_fill(ci, SOCK, 0.2, 5.4, Pal.SHOE_SOCK)
	if _mono.a <= 0.0:
		_patch(ci, SOCK_BAND, 0.0, 12.4, Pal.SHOE_BLUE)
		_patch(ci, SOCK_HEEL, -3.6, 2.8, Pal.SHOE_BLUE)
	_edge(ci, SOCK)
	# he wriggles it now and then
	var up := _up
	if t >= 0.0 and fposmod(t + (0.0 if front else 1.1), 2.9) < 0.5:
		_up = up * (1.0 + 0.18 * sin(t * 25.0))
	_fill(ci, TOE, 12.6, 4.8, Pal.LIGHT)
	_edge(ci, TOE)
	if _mono.a <= 0.0:
		Ink.stroke(ci, _at(13.4, 6.3), _at(15.2, 5.2), 1.3 * _s, Pal.DARK)
	_up = up


static func _gomusin(ci: CanvasItem) -> void:
	_mouth(ci, -4.0, 12.4, 3.6, 12.8, 1.3, Pal.COURT_MID)
	_free(ci, GOMU)
	_fill(ci, GOMU_SOCK, 0.0, 6.6, Pal.LIGHT)
	_edge(ci, GOMU_SOCK, 0.8)
	_fill(ci, GOMU, 10.5, 3.0, Pal.SHOE_JADE)
	if _mono.a <= 0.0:
		_pen(ci, GOMU_LINE, 1.4, Pal.SHOE_RUBBER)
	_edge(ci, GOMU)


static func _heel(ci: CanvasItem) -> void:
	_mouth(ci, -5.6, 12.4, 3.0, 8.8, 1.8, Pal.COURT_MID)
	_free(ci, HEEL)
	_patch(ci, HEEL_FRONT, 7.0, 3.4, Pal.SHOE_HEEL)
	_patch(ci, HEEL_CUP, -5.4, 8.6, Pal.SHOE_HEEL)
	_edge(ci, HEEL, 0.85)
	if _mono.a <= 0.0:
		_pen(ci, HEEL_SHINE, 1.2, Pal.LIGHT)
	_fill(ci, BOW_A, 4.8, 7.2, Pal.LIGHT)
	_edge(ci, BOW_A, 0.75)
	_fill(ci, BOW_B, 10.6, 7.2, Pal.LIGHT)
	_edge(ci, BOW_B, 0.75)
	Ink.disc(ci, _at(8.0, 6.2), 1.7 * _s, _tone(Pal.DARK))


static func _flipper(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	_mouth(ci, -4.4, 8.0, 3.8, 8.2, 1.7, Pal.COURT_MID)
	_free(ci, FIN_SHOE)
	# in the air the blade hangs back, on the floor it lies flat, and in between it slaps (from the height of his foot alone)
	var bend := 0.0
	if t >= 0.0 and not _tile:
		bend = 0.9 * run * absf(sin(t * 9.5 + (0.0 if front else PI * 0.5))) + (1.0 - run) * 0.12 * maxf(sin(t * 3.0), 0.0)
	var n := _mix(FIN_FLAT, FIN_BENT, bend, 0.0)
	Ink.poly(ci, _b, _at(11.0, lerpf(3.0, 4.0, bend)), _tone(Pal.SHOE_FIN), n)
	Ink.loop(ci, _b, _line * _s, _tone(Pal.DARK), n)
	if _mono.a <= 0.0:
		for i in 2:
			var y := float(i)
			var a := Vector2(12.6, 2.4 + 1.6 * y)
			var m := Vector2(18.6, 2.6 + 1.9 * y).lerp(Vector2(18.6 - 0.8 * y, 6.2 + 1.8 * y), bend)
			var b := Vector2(25.2, 3.0 + 2.6 * y).lerp(Vector2(23.4 - 1.4 * y, 11.8 + 1.4 * y), bend)
			Ink.bow(ci, _at(a.x, a.y), _at(m.x, m.y), _at(b.x, b.y), 1.0 * _s, Pal.SHOE_FIN_B, -1.0, 6)
	_fill(ci, FIN_SHOE, 2.0, 4.0, Pal.SHOE_FIN_B)
	_edge(ci, FIN_SHOE)


static func _tissue(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	_free(ci, BOX_U)
	# the paper stands behind his shin and waves
	var up := _up
	var o := _o
	if t >= 0.0:
		var k := (0.22 * run + 0.05) * sin(t * (13.0 if run > 0.1 else 2.2) + (0.0 if front else 1.9)) - 0.25 * run
		_up += _fw * k
		_o -= _fw * (k * 9.6)
	_fill(ci, TISSUE, 7.6, 13.0, Pal.LIGHT)
	_edge(ci, TISSUE, 0.85)
	if _mono.a <= 0.0:
		Ink.stroke(ci, _at(7.6, 10.6), _at(8.4, 14.6), 1.1 * _s, Pal.COURT_MID)
	_up = up
	_o = o
	_fill(ci, BOX_U, 4.0, 5.0, Pal.SHOE_CYAN)
	if _mono.a <= 0.0:
		_patch(ci, BOX_BAND, 4.0, 4.0, Pal.LIGHT)
		for i in 4:
			Ink.disc(ci, _at(-4.4 + 5.6 * float(i), 4.0), 0.95 * _s, Pal.SHOE_BLUE)
	_edge(ci, BOX_U)


static func _cleats(ci: CanvasItem) -> void:
	_mouth(ci, -4.2, 10.0, 3.2, 10.2, 1.5, Pal.COURT_MID)
	_free(ci, CLEAT)
	for x in STUDS:
		Ink.taper(ci, _at(x, 2.6), _at(x, -0.2), 3.0 * _s, 1.7 * _s, _tone(Pal.DARK))
	_fill(ci, CLEAT, 2.0, 5.4, Pal.SHOE_CLEAT)
	if _mono.a <= 0.0:
		_patch(ci, CLEAT_FLASH, 4.6, 6.0, Pal.LIGHT)
	_edge(ci, CLEAT)


static func _spring(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	# how far it is pressed together: every step it gives, and he bobs on it a little while he stands
	var h := 10.6
	if t >= 0.0 and not _tile:
		h += 2.0 * run * sin(t * 19.0 + (0.0 if front else PI)) + (1.0 - run) * 0.7 * sin(t * 4.2)
	var steel := _tone(Pal.DARK)
	Ink.stroke(ci, _at(-3.4, 1.0), _at(9.6, 1.0), 3.0 * _s, steel)
	# three turns: the back of each is thin and dark, the front a bright bar in ink
	var dy := (h - 2.6) / 3.0
	for i in 3:
		var y := 2.6 + dy * float(i)
		Ink.seg(ci, _at(7.6, y + dy * 0.5), _at(-1.4, y + dy), 1.4 * _s, steel)
	for i in 3:
		var y := 2.4 + dy * float(i)
		Ink.stroke(ci, _at(-1.8, y), _at(8.0, y + dy * 0.6), 2.9 * _s, steel)
		if _mono.a <= 0.0:
			Ink.stroke(ci, _at(-1.8, y), _at(8.0, y + dy * 0.6), 1.2 * _s, Pal.SHOE_STEEL)
	var o := _o
	_o = _at(0.0, h)
	_mouth(ci, -3.6, 9.0, 4.2, 8.6, 2.4, Pal.COURT_MID)
	_free(ci, HOP)
	_fill(ci, HOP, 2.0, 4.6, Pal.SHOE_SKATE)
	if _mono.a <= 0.0:
		Ink.stroke(ci, _at(-4.0, 3.0), _at(10.6, 3.0), 1.4 * _s, Pal.LIGHT)
		Ink.stroke(ci, _at(4.0, 5.6), _at(6.4, 6.8), 1.4 * _s, Pal.LIGHT)
	_edge(ci, HOP)
	_o = o


static func _shark(ci: CanvasItem, front: bool, t: float) -> void:
	_mouth(ci, -3.6, 8.2, 3.2, 10.0, 1.7, Pal.COURT_MID)
	_fill(ci, SHARK_FIN, -1.6, 11.4, Pal.SHOE_SHARK)
	_edge(ci, SHARK_FIN)
	_fill(ci, SHARK_TAIL, -7.6, 6.0, Pal.SHOE_SHARK)
	_edge(ci, SHARK_TAIL)
	_free(ci, SHARK)
	_fill(ci, SHARK, 6.0, 5.0, Pal.SHOE_SHARK)
	if _mono.a <= 0.0:
		_patch(ci, SHARK_BELLY, 6.0, 2.4, Pal.LIGHT)
	_edge(ci, SHARK)
	if _mono.a > 0.0:
		return
	# the jaws: ink, and teeth in it
	_patch(ci, SHARK_JAW, 9.0, 4.6, Pal.DARK)
	for i in 3:
		var x := 9.4 + 2.5 * float(i)
		Ink.taper(ci, _at(x, 6.2 - 0.1 * float(i)), _at(x + 0.3, 4.3), 1.9 * _s, 0.5 * _s, Pal.LIGHT)
	Ink.disc(ci, _at(11.6, 8.4), 1.25 * _s, Pal.DARK)
	if fposmod(maxf(t, 0.0) + (0.0 if front else 0.4), 3.1) < 2.95:
		Ink.disc(ci, _at(11.9, 8.8), 0.5 * _s, Pal.LIGHT)
	Ink.stroke(ci, _at(4.2, 7.2), _at(3.4, 4.8), 1.1 * _s, Pal.DARK)
	Ink.stroke(ci, _at(6.2, 7.4), _at(5.4, 5.2), 1.1 * _s, Pal.DARK)


static func _ice(ci: CanvasItem) -> void:
	_hinge = 10.0
	_free(ci, ICE)
	Ink.stroke(ci, _at(-2.4, 6.0), _at(-2.8, 1.8), 2.6 * _s, _tone(Pal.DARK))
	Ink.stroke(ci, _at(9.6, 6.0), _at(9.8, 1.8), 2.6 * _s, _tone(Pal.DARK))
	_fill(ci, ICE_BLADE, 14.8, 1.8, Pal.SHOE_STEEL)
	_edge(ci, ICE_BLADE, 0.75)
	_fill(ci, ICE, 0.4, 9.0, Pal.TRAIL_SNOW)
	if _mono.a <= 0.0:
		Ink.stroke(ci, _at(2.6, 9.8), _at(5.2, 11.2), 1.4 * _s, Pal.LIGHT)
		Ink.stroke(ci, _at(1.0, 11.6), _at(3.4, 13.0), 1.4 * _s, Pal.LIGHT)
	_edge(ci, ICE)
	_fill(ci, ICE_FUR, 0.0, 17.8, Pal.LIGHT)
	_edge(ci, ICE_FUR, 0.8)


static func _monster(ci: CanvasItem) -> void:
	_hinge = 9.0
	_free(ci, FUR)
	_fill(ci, FUR, 0.6, 6.4, Pal.SHOE_FUR)
	if _mono.a <= 0.0:
		_patch(ci, FUR_SPOT, 2.0, 6.6, Pal.SHOE_FUR_B)
		Ink.disc(ci, _at(-3.2, 4.0), 1.5 * _s, Pal.SHOE_FUR_B)
		Ink.disc(ci, _at(8.6, 8.2), 1.6 * _s, Pal.SHOE_FUR_B)
	_edge(ci, FUR)
	for i in 3:
		var o := _o
		_o = _at(5.6 + 4.6 * float(i), 0.0)
		_fill(ci, CLAW, 0.6, 2.0, Pal.LIGHT)
		_edge(ci, CLAW, 0.75)
		_o = o


static var _lick: Brush.Art = null

static func _rocket(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	_hinge = 8.0
	if _lick == null:
		_lick = Brush.art(&"cards", &"t_lick")
	# standing it only glimmers, running it burns, longer and shorter from one drawing to the next
	if _mono.a <= 0.0:
		var i := int(maxf(t, 0.0) / 0.07) + (0 if front else 2)
		var l := lerpf(4.0, 8.4, run) if not _tile else 6.6
		l *= 1.0 + 0.16 * float(i % 2)
		var back := -_fw.normalized()
		# (a lick is drawn upright: its tip is turned to the back)
		Brush.put(ci, _lick, i % _lick.frames, 0, _at(-8.6, 4.5) + back * (l * 0.5 * _s), back.rotated(PI * 0.5), l * _s, Pal.BODY_FLAME)
	_mouth(ci, -3.8, 12.7, 4.4, 13.1, 1.6, Pal.COURT_MID)
	_fill(ci, NOZZLE, -7.0, 4.4, Pal.SHOE_STEEL)
	_edge(ci, NOZZLE, 0.85)
	_free(ci, ROCKET)
	_fill(ci, ROCKET, 3.0, 6.0, Pal.LIGHT)
	if _mono.a <= 0.0:
		_patch(ci, ROCKET_NOSE, 14.4, 5.4, Pal.SHOE_BLUE)
	_edge(ci, ROCKET)
	_fill(ci, ROCKET_FIN, -7.0, 8.4, Pal.SHOE_BLUE)
	_edge(ci, ROCKET_FIN)
	if _mono.a <= 0.0:
		Ink.disc(ci, _at(6.6, 6.0), 2.5 * _s, Pal.DARK)
		Ink.disc(ci, _at(6.6, 6.0), 1.2 * _s, Pal.SHOE_CYAN)


static func _cloud(ci: CanvasItem, front: bool, t: float, run: float) -> void:
	var u := maxf(t, 0.0) + (0.0 if front else 0.35)
	var form: Array[PackedVector2Array] = CLOUD[int(u / (0.14 if run > 0.2 else 0.5)) % 2]
	var o := _o
	_o = _at(0.0, 0.7 + 0.7 * sin(u * 3.0))
	# running he leaves little pieces of it behind
	if run > 0.2 and t >= 0.0:
		for i in 2:
			var k := fposmod(u * 2.6 + 0.5 * float(i), 1.0)
			var c := _at(-9.0 - 13.0 * k, 4.0 + 5.0 * k * (1.0 if i == 0 else 0.3))
			var q := (1.0 - k) * 3.4
			Ink.disc(ci, c, (q + 1.0) * _s, _tone(Pal.DARK))
			Ink.disc(ci, c, maxf(q - 0.7, 0.0) * _s, _tone(Pal.LIGHT))
	_free(ci, form)
	_fill(ci, form, 3.6, 7.0, Pal.LIGHT)
	if _mono.a <= 0.0:
		_patch(ci, CLOUD_SHADE, 3.2, 3.2, Pal.SHOE_CLOUD)
	_edge(ci, form)
	_o = o


# --- the kit: points, fills and contours in the foot's own px --------------------------------------------------------------

# A drawing is a list of outlines, built once: how it is on him and how it is on a tile (many more points), then what
# else belongs to it. _fine picks one of the first two.
const EXTRA := 2                  # the part of a shoe's outline its white edge follows (the first control points)
const COVERT := 2                 # a wing: the small feathers over the roots (the wing again, about half as large) ...
const LEAD := 4                   # ... its edge down to the first notch ...
const NOTCH := 6                  # ... and its two notches
const TOL := 0.07                 # px an outline may be off its curve on him ...
const TOL_TILE := 0.012           # ... and on a tile
const WING_MID := Vector2(-4.4, 3.0)     # every wing is seen whole from here


static func _closed(ctrl: PackedVector2Array, free: int = 0) -> Array[PackedVector2Array]:
	var c := Ink.closed_curve(ctrl, 10)
	var out: Array[PackedVector2Array] = [_thin(c, TOL, true), _thin(c, TOL_TILE, true)]
	if free > 0:
		out.append(_thin(c.slice(0, (free - 1) * 10 + 1), 0.25, false))
	return out


## Straight from point to point: a box, a tuft of fur.
static func _hard(ctrl: PackedVector2Array, free: int = 0) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = [ctrl, ctrl]
	if free > 0:
		out.append(ctrl.slice(0, free))
	return out


static func _open(ctrl: PackedVector2Array) -> Array[PackedVector2Array]:
	var c := Ink.open_curve(ctrl, 10)
	return [_thin(c, TOL, false), _thin(c, TOL_TILE, false)]


## Two drawings that are blended need point for point the same outline: evenly spaced.
static func _even(ctrl: PackedVector2Array) -> Array[PackedVector2Array]:
	return [Ink.closed_curve(ctrl, 3), Ink.closed_curve(ctrl, 9)]


static func _wing_form(ctrl: PackedVector2Array) -> Array[PackedVector2Array]:
	var out := _closed(ctrl)
	var c := Ink.closed_curve(ctrl, 10)
	for i in c.size():
		c[i] *= 0.52
	out.append(_thin(c, 0.12, true))
	out.append(_thin(c, TOL_TILE, true))
	var e := Ink.closed_curve(ctrl, 10).slice(0, 7 * 10 + 1)
	out.append(_thin(e, TOL, false))
	out.append(_thin(e, TOL_TILE, false))
	out.append(PackedVector2Array([ctrl[7], ctrl[11]]))
	return out


## The same curve on fewer points: every point the line can do without is left out (straight runs need two, a round
## toe many), so a contour costs a third of what even spacing would and is smoother where it turns.
static func _thin(c: PackedVector2Array, tol: float, closed: bool) -> PackedVector2Array:
	c = c.duplicate()                 # (a packed array comes by reference)
	if closed:
		c.append(c[0])
	var out := PackedVector2Array([c[0]])
	var i := 0
	var last := c.size() - 1
	while i < last:
		var k := i + 1
		while k < last and _runs(c, i, k + 1, tol):
			k += 1
		out.append(c[k])
		i = k
	if closed:
		out.resize(out.size() - 1)
	return out


static func _runs(c: PackedVector2Array, i: int, k: int, tol: float) -> bool:
	for q in range(i + 1, k):
		if Geometry2D.get_closest_point_to_segment(c[q], c[i], c[k]).distance_to(c[q]) > tol:
			return false
	return true


static func _tone(c: Color) -> Color:
	return c if _mono.a <= 0.0 else _mono


## A point of the shoe on the canvas. Above the hinge what stands round the leg turns with it.
static func _at(x: float, y: float) -> Vector2:
	if y > _hinge:
		var k := smoothstep(_hinge, _hinge + 5.0, y)
		if y < _hinge + 4.5:
			k *= 1.0 - smoothstep(4.8, 7.5, x)              # (the instep stays with the foot)
		var h := y - _hinge
		return _o + _fw * lerpf(x, x * _cs + h * _sn, k) + _up * (_hinge + lerpf(h, h * _cs - x * _sn, k))
	return _o + _fw * x + _up * y


## An outline laid on the foot, into _b (`part` > 0: another of the drawing's outlines).
static func _lay(form: Array[PackedVector2Array], dx: float = 0.0, dy: float = 0.0, part: int = 0) -> int:
	var pts := form[part + _fine]
	var n := pts.size()
	if _b.size() < n:
		_b.resize(maxi(n, 200))
	var o := _o + _fw * dx + _up * dy
	var fw := _fw
	var up := _up
	var h := _hinge
	for i in n:
		var u := pts[i]
		_b[i] = o + fw * u.x + up * u.y if u.y <= h else _at(u.x + dx, u.y + dy)
	return n


## Two drawings of one outline, `k` of the way from the first to the second, `dx` px further to the toe.
static func _mix(p: Array[PackedVector2Array], q: Array[PackedVector2Array], k: float, dx: float) -> int:
	var a := p[_fine]
	var b := q[_fine]
	var n := a.size()
	if _b.size() < n:
		_b.resize(maxi(n, 200))
	for i in n:
		var u := a[i].lerp(b[i], k)
		_b[i] = _o + _fw * (u.x + dx) + _up * u.y
	return n


## The white edge that cuts the shoe free of what is behind it.
static func _free(ci: CanvasItem, form: Array[PackedVector2Array]) -> void:
	if not _tile and _mono.a <= 0.0:
		var n := _lay(form, 0.0, 0.0, EXTRA - _fine)
		Ink.path(ci, _b, (_line + FREE * 2.0) * _s, Pal.LIGHT, -1.0, n, false)


## The inside of an outline that gets a contour; it must be seen whole from (cx, cy).
static func _fill(ci: CanvasItem, form: Array[PackedVector2Array], cx: float, cy: float, col: Color) -> void:
	var n := _lay(form)
	Ink.poly(ci, _b, _at(cx, cy), _tone(col), n)


## The contour, over what was laid inside it (`k` times the usual line).
static func _edge(ci: CanvasItem, form: Array[PackedVector2Array], k: float = 1.0) -> void:
	var n := _lay(form)
	Ink.loop(ci, _b, _line * k * _s, _tone(Pal.DARK), n)


## A flat patch without a contour. (The thin line round it is its own colour: a bare fill has a hard edge.)
static func _patch(ci: CanvasItem, form: Array[PackedVector2Array], cx: float, cy: float, col: Color, part: int = 0) -> void:
	var n := _lay(form, 0.0, 0.0, part)
	Ink.poly(ci, _b, _at(cx, cy), _tone(col), n)
	Ink.loop(ci, _b, 0.8 * _s, _tone(col), n)


## A line of the drawing, `w` px wide.
static func _pen(ci: CanvasItem, form: Array[PackedVector2Array], w: float, col: Color, dx: float = 0.0, dy: float = 0.0) -> void:
	var n := _lay(form, dx, dy)
	Ink.path(ci, _b, w * _s, _tone(col), -1.0, n)
