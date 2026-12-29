extends RefCounted
## 마술사 — his drawings: the top hat, the playing card with its four suits, and what comes out of the hat
## (birds, a huge rabbit, paper streamers). All static: the job, its cards, the sub-job copy and the
## effects draw the same ones.
##
## Every shape is authored once as a smooth outline in its own small space and placed on a basis of two axes,
## so nothing here allocates per frame. White, black, the job's plum; one ink line. The animals are brush drawings.
##
## THE FAN TELLS HIS TRAIT: its front card is the next one to fly. Two small suits on a card = it counts
## double, four = it has all four effects.

const LINE := 2.8

# what is on a card
const SPADE := 0
const CLUB := 1
const DIAMOND := 2
const HEART := 3
const FOUR := 4
const FOUR_ARE: Array[int] = [SPADE, HEART, DIAMOND, CLUB]
const BACK := 5                      # face down: no effect
const NONE := 9                      # a card behind others: nothing on it is seen

# --- the hat: x = forward, y = up along it, (0, 0) = the middle of its brim's lower edge ------------------------
static var BRIM_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-19.6, 4.2), Vector2(-13.0, 0.6), Vector2(-1.0, -1.0), Vector2(11.6, 0.2), Vector2(19.4, 3.0), Vector2(20.4, 5.6),
	Vector2(12.4, 4.6), Vector2(0.0, 3.8), Vector2(-12.6, 5.4), Vector2(-20.0, 7.0),
]), 3)
static var CROWN_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.0, 2.6), Vector2(-11.2, 11.0), Vector2(-12.4, 17.4), Vector2(-13.6, 22.0), Vector2(-6.4, 23.7), Vector2(3.6, 23.9),
	Vector2(12.6, 22.6), Vector2(12.0, 16.6), Vector2(11.0, 10.4), Vector2(10.8, 2.6), Vector2(0.0, 1.0),
]), 3)
static var BAND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.3, 5.4), Vector2(-5.4, 4.5), Vector2(0.4, 4.2), Vector2(6.0, 4.4), Vector2(11.1, 5.2), Vector2(11.6, 11.6),
	Vector2(5.8, 10.7), Vector2(0.0, 10.5), Vector2(-5.8, 10.9), Vector2(-11.7, 12.0),
]), 3)
## Awakened: much taller, and the top of it leans back.
static var TALL_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.2, 2.6), Vector2(-11.0, 14.0), Vector2(-12.6, 23.8), Vector2(-17.6, 34.4), Vector2(-10.8, 37.9), Vector2(-1.0, 38.3),
	Vector2(8.6, 35.8), Vector2(10.6, 24.6), Vector2(11.4, 14.0), Vector2(11.0, 2.6), Vector2(0.0, 1.0),
]), 3)
static var TALL_BAND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.3, 5.6), Vector2(-5.4, 4.7), Vector2(0.4, 4.4), Vector2(6.0, 4.6), Vector2(11.2, 5.4), Vector2(11.4, 16.2),
	Vector2(5.8, 14.8), Vector2(0.0, 14.5), Vector2(-5.8, 15.0), Vector2(-11.4, 16.4),
]), 3)
## Its mouth, seen when he holds it upside down.
static var MOUTH_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.8, 2.6), Vector2(-6.6, -1.2), Vector2(0.4, -2.2), Vector2(7.0, -1.4), Vector2(11.8, 2.0), Vector2(7.4, 5.4),
	Vector2(0.0, 6.4), Vector2(-7.2, 5.8),
]), 3)
const SEAT := 7.4                    # where the brim sits above the middle of his head
const TILT := -0.13                  # ... a little crooked
const HAT_TOP := 23.7
const TALL_TOP := 37.7

# --- the card: x = across, y = down, px from its middle ----------------------------------------------------------
static var CARD_U: PackedVector2Array = _card()
const CARD_H := 10.8                 # half its height
## The suits, half a card high at 1.
static var SPADE_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, -1.0), Vector2(0.3, -0.62), Vector2(0.74, -0.2), Vector2(0.88, 0.22), Vector2(0.62, 0.52), Vector2(0.2, 0.44),
	Vector2(0.2, 0.66), Vector2(0.4, 0.96), Vector2(0.0, 0.94), Vector2(-0.4, 0.98), Vector2(-0.2, 0.66), Vector2(-0.2, 0.44),
	Vector2(-0.64, 0.52), Vector2(-0.88, 0.2), Vector2(-0.72, -0.22), Vector2(-0.28, -0.64),
]), 3)
static var CLUB_U: PackedVector2Array = _club(13)
static var DIAMOND_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, -1.02), Vector2(0.1, -0.9), Vector2(0.36, -0.46), Vector2(0.7, -0.06), Vector2(0.7, 0.06), Vector2(0.36, 0.46), Vector2(0.09, 0.9), Vector2(0.0, 1.0),
	Vector2(-0.1, 0.9), Vector2(-0.37, 0.45), Vector2(-0.7, 0.06), Vector2(-0.7, -0.06), Vector2(-0.35, -0.47), Vector2(-0.09, -0.9),
]), 2)
static var HEART_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.0, -0.46), Vector2(0.2, -0.78), Vector2(0.56, -0.86), Vector2(0.9, -0.56), Vector2(0.88, -0.1), Vector2(0.52, 0.42), Vector2(0.08, 0.92), Vector2(-0.04, 0.92),
	Vector2(-0.52, 0.4), Vector2(-0.88, -0.12), Vector2(-0.9, -0.58), Vector2(-0.55, -0.88), Vector2(-0.19, -0.78),
]), 3)

# --- who lives in the hat (tools/fx/jobs/_magic_beasts.py). A rabbit comes in pieces: a body for each thing it does, a head for each
# face, one ear that is laid along a bent line. All of them are 100 px to the radius at size 1. --------------------------------------
static var A_BODY := Brush.art(&"magic", &"rab_body")
static var A_HEAD := Brush.art(&"magic", &"rab_head")
static var A_EAR := Brush.art(&"magic", &"rab_ear")
static var A_WEAR := Brush.art(&"magic", &"rab_wear")
static var A_BIRDS := Brush.art(&"magic", &"birds")
static var A_HAT := Brush.art(&"magic", &"hat")

enum { B_UP, B_OPEN, B_FALL, B_DROP, B_SPLAT, B_SIT, B_CROUCH, B_LEAP, B_OFF }
enum { H_GLARE, H_SCREAM, H_ASIDE, H_CHEW, H_SPLAT, H_WINK, H_GLAD }
## The breeds: white · coloured with a white belly · lop-eared · spotted · the vain one, with a hat of its own and a bow.
const BREEDS := 5
const LOP := 2
const VAIN := 4
const BREED_BODY: Array[int] = [0, 1, 0, 2, 0]
const BREED_HEAD: Array[int] = [0, 1, 3, 2, 0]
const BREED_EARS: Array[int] = [0, 0, 1, 1, 3, 3, 0, 2, 0, 0]         # the left one, the right one
## Nobody in there has only one coat. (No colour near the enemy's red, none of the reward's gold.)
const BREED_COL: Array[Color] = [
	Pal.MAGIC, Pal.SHOE_SKATE, Pal.SHOE_RUBBER, Pal.BODY_SKY,
	Pal.MAGIC_B, Pal.SHOE_RUBBER_B, Pal.SHOE_LILAC, Pal.MEDIC_B,
	Pal.CARP_B, Pal.MAGIC_B, Pal.HACKER_B, Pal.CHAIN_B,
	Pal.FIREMAN_B, Pal.ARCHER_B, Pal.MAGIC_B, Pal.FISHER_B,
	Pal.MAGIC, Pal.CARP, Pal.PIRATE, Pal.CHAIN,
]
const COATS := 4
const EAR_LEN := 90.0
const EAR_W: Array[float] = [40.0, 40.0, 40.0, 45.0]
const EAR_N := 6                     # points of the line an ear is laid along

## The birds: a dove, a parrot, an owl, a sparrow, a duckling.
const BIRDS := 5
const BIRD_COL: Array[Color] = [
	Pal.MAGIC, Pal.SHOE_SKATE, Pal.PIRATE_B,
	Pal.HACKER_B, Pal.CHAIN_B, Pal.MAGIC_B,
	Pal.MAGIC_B, Pal.TAMER_B, Pal.AXE_B,
	Pal.MAGIC, Pal.FIREMAN, Pal.SHOE_RUBBER,
	Pal.FISHER_B, Pal.SHOE_LILAC, Pal.SHOE_RUBBER_B,
]
const BIRD_COATS := 3
const BIRD_BEAT: Array[float] = [7.0, 6.2, 4.8, 9.5, 11.0]              # beats a second

static var _hat: PackedVector2Array = PackedVector2Array()
static var _ear: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## Three round leaves (not quite the same size) on a stem.
static func _club(n: int) -> PackedVector2Array:
	var raw := PackedVector2Array([Vector2(0.17, 0.42), Vector2(0.2, 0.7), Vector2(0.4, 0.97), Vector2(0.0, 0.94), Vector2(-0.4, 0.98), Vector2(-0.2, 0.7), Vector2(-0.17, 0.42)])
	var out := Ink.closed_curve(raw, 4)
	out = out.slice(0, out.size() - 4)
	for leaf: Array in [[Vector2(-0.49, 0.13), 0.45, 0.62, 5.05], [Vector2(0.0, -0.52), 0.47, 2.45, 6.98], [Vector2(0.5, 0.12), 0.44, 4.38, 8.8]]:
		var c: Vector2 = leaf[0]
		var a0: float = leaf[2]
		var a1: float = leaf[3]
		for i in n:
			var a := lerpf(a0, a1, float(i) / float(n - 1))
			out.append(c + Vector2(cos(a), sin(a)) * float(leaf[1]))
	return out


## A card: straight sides that give a hair, round corners.
static func _card() -> PackedVector2Array:
	var raw := PackedVector2Array([Vector2(-7.7, -8.4), Vector2(-7.1, -10.2), Vector2(-5.4, -10.8), Vector2(0.0, -11.0), Vector2(5.4, -10.8), Vector2(7.2, -10.1),
		Vector2(7.7, -8.3), Vector2(7.9, 0.0), Vector2(7.6, 8.4), Vector2(7.0, 10.2), Vector2(5.3, 10.8), Vector2(0.0, 10.9), Vector2(-5.4, 10.8), Vector2(-7.2, 10.1),
		Vector2(-7.7, 8.4), Vector2(-7.8, 0.0)])
	return Ink.closed_curve(raw, 2)


## Under a hat that covers all of him: the dark beneath its brim, and two eyes in it. `s` = the hat's size.
static func peek(ci: CanvasItem, o: Vector2, up: Vector2, s: float) -> void:
	var fw := Vector2(-up.y, up.x) * s
	Ink.form(ci, BRIM_U, o - up * 2.6 * s, fw * 0.74, up * s * 2.5, Pal.DARK, Pal.DARK, 1.0 * s, Vector2.ZERO)
	for x: float in [-1.2, 4.6]:
		var c := o + fw * x - up * 2.9 * s
		Ink.disc(ci, c, 2.0 * s, Pal.LIGHT)
		Ink.disc(ci, c + fw * 0.7, 0.9 * s, Pal.DARK)


# --- the hat ------------------------------------------------------------------------------------------------------------

## The hat with the middle of its brim at `o`; `up` = the unit vector its crown points along. `sway` bends its
## upper part, `sq` presses it (+ taller, - flatter).
static func hat(ci: CanvasItem, o: Vector2, up: Vector2, s: float, awake: bool, sway: float = 0.0, sq: float = 0.0) -> void:
	var fw := Vector2(-up.y, up.x) * s * (1.0 - sq * 0.4)
	var uv := up * s * (1.0 + sq)
	var top := TALL_TOP if awake else HAT_TOP
	Ink.form(ci, _bend(TALL_U if awake else CROWN_U, sway, top), o, fw, uv, Pal.DARK, Pal.DARK, 1.6 * s, Vector2(sway * top * 0.2, top * 0.5), 1)
	Ink.form(ci, _bend(TALL_BAND_U if awake else BAND_U, sway, top), o, fw, uv, Pal.MAGIC, Pal.MAGIC, 0.8 * s, Vector2(0.0, 9.0 if awake else 8.0), 1)
	Ink.form(ci, BRIM_U, o, fw, uv, Pal.DARK, Pal.DARK, 1.6 * s, Vector2(0.0, 2.6))
	var open := clampf(up.y * 1.5 - 0.2, 0.0, 1.0)
	if open > 0.05:                  # upside down: we look into it
		Ink.form(ci, MOUTH_U, o, fw, uv * open, Pal.MAGIC_B, Pal.DARK, 2.2 * s, Vector2(0.0, 2.2))


static func _bend(src: PackedVector2Array, sway: float, top: float) -> PackedVector2Array:
	var n := src.size()
	if _hat.size() != n:
		_hat.resize(n)
	for i in n:
		var q := src[i]
		var k := maxf(q.y - 6.0, 0.0) / (top - 6.0)
		_hat[i] = Vector2(q.x + sway * top * k * k, q.y)
	return _hat


# --- the cards ------------------------------------------------------------------------------------------------------------

## One suit, its middle at `c`; `up` = its unit vector up, `r` = half its height.
static func suit(ci: CanvasItem, face: int, c: Vector2, up: Vector2, r: float, col: Color = Color(0, 0, 0, 0)) -> void:
	var by := -up * r
	var bx := Vector2(-up.y, up.x) * r
	if col.a <= 0.0:
		col = suit_col(face)
	Ink.form(ci, outline(face), c, bx, by, col, col, 0.5, Vector2(0.0, 0.1) if face <= CLUB else Vector2.ZERO)


static func suit_col(face: int) -> Color:
	return Pal.DARK if face == SPADE or face == CLUB else Pal.MAGIC


static func outline(face: int) -> PackedVector2Array:
	match face:
		SPADE: return SPADE_U
		CLUB: return CLUB_U
		DIAMOND: return DIAMOND_U
	return HEART_U


## A card with its middle at `c`; `up` = the unit vector of its upper end. `twice`: two suits, it counts double;
## `tinted`: it will be thrown twice.
static func card(ci: CanvasItem, c: Vector2, up: Vector2, s: float, face: int, twice: bool = false, tinted: bool = false, lw: float = 2.4) -> void:
	var by := -up * s
	var bx := Vector2(-up.y, up.x) * s
	if face == BACK:
		Ink.form(ci, CARD_U, c, bx, by, Pal.MAGIC, Pal.DARK, lw)
		Ink.form(ci, CARD_U, c, bx * 0.66, by * 0.74, Color(0, 0, 0, 0), Pal.LIGHT, 1.1 * s)
		return
	Ink.form(ci, CARD_U, c, bx, by, Pal.MAGIC_B if tinted else Pal.LIGHT, Pal.DARK, lw)
	if face == NONE:
		return
	if face == FOUR:
		for f in 4:
			var q := Vector2(-3.3 if f % 2 == 0 else 3.3, -4.6 if f < 2 else 4.6)
			suit(ci, FOUR_ARE[f], c + bx * q.x + by * q.y, up, 3.3 * s)
	elif twice:
		suit(ci, face, c - bx * 2.5 - by * 4.5, up, 4.2 * s)
		suit(ci, face, c + bx * 2.5 + by * 4.5, up, 4.2 * s)
	else:
		suit(ci, face, c, up, 6.8 * s)


## His hand of cards at `h`, spread round the unit vector `d`. `open` 1 = spread, 0 = one packet. The front
## one shows `face`.
static func fan(ci: CanvasItem, h: Vector2, d: Vector2, s: float, n: int, open: float, face: int, twice: bool, tinted: bool) -> void:
	var step := (0.40 if n <= 3 else 0.26) * open
	for i in n:
		var v := d.rotated((float(n - 1) * 0.5 - float(i)) * step)
		var front := i == n - 1
		card(ci, h + v * ((CARD_H + 1.0) * s), v, s, face if front else NONE, twice and front, tinted and front, 2.2 * s)


# --- the birds --------------------------------------------------------------------------------------------------------------

## One of them at `c`, on its way along the unit vector `d`. `roll` 1 = upright flying right, -1 = upright flying left,
## between = it rolls over. `t` = its own clock (s), `dive` 0 = it beats its wings, .. 1 = it drops like a stone.
static func bird(ci: CanvasItem, kind: int, col: Color, c: Vector2, d: Vector2, s: float, roll: float, t: float, dive: float) -> void:
	var up := Vector2(-d.y, d.x) * (maxf(absf(roll), 0.42) * (1.0 if roll >= 0.0 else -1.0))      # (never edge on: that is no bird)
	if dive > 0.0:
		Brush.stamp(ci, A_BIRDS, 4 if dive < 0.45 else 5, kind, c, d * (100.0 * s * (1.0 + 0.2 * dive)), up * (100.0 * s * (1.0 - 0.14 * dive)), col)
		return
	# down hard, up folded and slower; it is the stroke down that lifts the body
	var b := fposmod(t * BIRD_BEAT[kind], 1.0)
	var f := 0 if b < 0.26 else (1 if b < 0.40 else (2 if b < 0.66 else 3))
	Brush.stamp(ci, A_BIRDS, f, kind, c + up * (3.4 * s * cos(TAU * (b - 0.2))), d * (100.0 * s), up * (100.0 * s), col)


# --- the rabbit -----------------------------------------------------------------------------------------------------------

## One ear from `root`: it leaves the head along the angle `rest` (0 = up, + = to the right) and bends on towards `a`.
static func ear(ci: CanvasItem, hand: int, root: Vector2, rest: float, a: float, s: float, col: Color) -> void:
	var bend := wrapf(a - rest, -PI, PI)
	var p := root
	_ear[0] = p
	for i in range(1, EAR_N):
		var w := rest + bend * (0.30 + 0.95 * (float(i) - 0.5) / float(EAR_N - 1))
		p += Vector2(sin(w), -cos(w)) * (EAR_LEN * s / float(EAR_N - 1))
		_ear[i] = p
	Brush.lay(ci, A_EAR, 0, hand, _ear, EAR_W[hand] * s, col)
