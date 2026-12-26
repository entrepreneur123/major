class_name Rarity
## The four grades of the game: 일반 < 희귀 < 영웅 < 프리즘. ONE table for every place a grade is shown
## (augment cards, the list of what the hero owns, both codex pages, the job cards), so a grade always
## has the same word, the same colour and the same small gem.
##
##   COMMON  일반    slate grey      a round pebble
##   RARE    희귀    blue            a diamond
##   EPIC    영웅    violet          a cut gem
##   PRISM   프리즘  cyan → magenta → gold, side by side (never blended into a muddy average)   a prism
##
## What has which grade:
##   stat cards       their tier (0 / 1 / 2 = 일반 / 희귀 / 영웅)
##   prism cards      프리즘
##   inherited cards  희귀 (a trait or a basic-attack change) or 영웅 (a second skill)
##   jobs             JobDB.rarity(id): how unusual the job is, and how seldom its card is dealt once
##                    there are more jobs than card slots
##
## Colours are for FILLS, outlines and chips with white text on them (contrast against white, WCAG:
## 일반 4.0, 희귀 3.9, 영웅 4.4). Use ink(r) for text of a grade on white paper.

enum { COMMON, RARE, EPIC, PRISM }

const COUNT := 4
const NAME: Array[String] = ["일반", "희귀", "영웅", "프리즘"]
const COL: Array[Color] = [Color("7a808b"), Color("2b7cf7"), Color("9347f5"), Color("ef2fc8")]
## The three bands of 프리즘, left to right.
const BANDS: Array[Color] = [Color("00b4e6"), Color("ef2fc8"), Color("ffb800")]
## Chance weight of a job's card when the hand cannot show every job (more jobs than slots).
const JOB_WEIGHT: Array[float] = [10.0, 6.0, 3.0, 1.5]

static var _pts := PackedVector2Array()


static func clampr(r: int) -> int:
	return clampi(r, COMMON, PRISM)


static func name_of(r: int) -> String:
	return NAME[clampr(r)]


## The flat colour of a grade (프리즘: its middle band).
static func col(r: int) -> Color:
	return COL[clampr(r)]


## The colour for words of this grade on white paper (darker than the fill colour: reads as text).
static func ink(r: int) -> Color:
	return COL[clampr(r)].lerp(Pal.DARK, 0.28)


## The pale tile a picture of this grade sits on (`k` = how strong; 0.1 resting, 0.2 chosen).
static func tint(r: int, k: float = 0.1) -> Color:
	return Pal.tint(COL[clampr(r)], k)


## The grade of a card dictionary (see Deck): its "rarity" when the deck wrote one, else worked out
## from its kind, so picks recorded by an older build still get a grade.
static func of_card(card: Dictionary) -> int:
	if card.has("rarity"):
		return clampr(int(card.rarity))
	match String(card.get("kind", "")):
		"stat":
			return clampr(int(card.get("tier", 0)))
		"prism":
			return PRISM
		"legacy":
			return EPIC if String(card.get("head", "")).ends_with("스킬") else RARE
		"trait":
			return RARE                 # a job's own card that names no grade
		"job", "awaken":
			var jid: StringName = card.get("job_id", &"")
			return JobDB.rarity(jid) if jid != &"" else COMMON
	return COMMON


# --- drawing -------------------------------------------------------------------------------------------

## A horizontal run of the three 프리즘 bands inside `r` (a flat rectangle: the straight part of a
## frame's edge, a bar, the body of a chip).
static func bands(ci: CanvasItem, r: Rect2, alpha: float = 1.0) -> void:
	if r.size.x <= 0.5 or r.size.y <= 0.5:
		return
	var a := Pal.a(BANDS[0], alpha)
	var b := Pal.a(BANDS[1], alpha)
	var c := Pal.a(BANDS[2], alpha)
	var mx := r.position.x + r.size.x * 0.5
	Ink.grad_quad(ci, r.position, Vector2(mx, r.position.y), Vector2(mx, r.end.y), Vector2(r.position.x, r.end.y), a, b, b, a)
	Ink.grad_quad(ci, Vector2(mx, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(mx, r.end.y), b, c, c, b)


## The outline of a card / panel of this grade, `w` px wide, drawn INSIDE `r` (like UiKit.panel).
## 일반 keeps the plain ink line of every other panel; 희귀 and 영웅 take their colour; 프리즘 runs
## through its three bands from the left edge to the right one.
static func frame(ci: CanvasItem, r: Rect2, rarity: int, w: float, radius: float, alpha: float = 1.0) -> void:
	rarity = clampr(rarity)
	var box := r.grow(-w * 0.5)
	var rad := maxf(minf(radius - w * 0.5, minf(box.size.x, box.size.y) * 0.5), 1.0)
	if rarity != PRISM:
		var c := Pal.DARK if rarity == COMMON else COL[rarity]
		Ink.rrect_line(ci, box, rad, w, Pal.a(c, alpha))
		return
	var x0 := box.position.x
	var y0 := box.position.y
	var x1 := box.end.x
	var y1 := box.end.y
	var ca := Pal.a(BANDS[0], alpha)
	var cc := Pal.a(BANDS[2], alpha)
	var n := clampi(int(rad * 0.5), 4, 12)
	# the two ends, each in its own band
	if box.size.y > rad * 2.0:
		Ink.seg(ci, Vector2(x0, y0 + rad), Vector2(x0, y1 - rad), w, ca)
		Ink.seg(ci, Vector2(x1, y0 + rad), Vector2(x1, y1 - rad), w, cc)
	Ink.ring(ci, Vector2(x0 + rad, y0 + rad), rad, w, ca, 1.0, PI, PI * 1.5, n)
	Ink.ring(ci, Vector2(x0 + rad, y1 - rad), rad, w, ca, 1.0, PI * 0.5, PI, n)
	Ink.ring(ci, Vector2(x1 - rad, y0 + rad), rad, w, cc, 1.0, PI * 1.5, TAU, n)
	Ink.ring(ci, Vector2(x1 - rad, y1 - rad), rad, w, cc, 1.0, 0.0, PI * 0.5, n)
	# the long edges run through all three
	if box.size.x > rad * 2.0:
		bands(ci, Rect2(x0 + rad, y0 - w * 0.5, box.size.x - rad * 2.0, w), alpha)
		bands(ci, Rect2(x0 + rad, y1 - w * 0.5, box.size.x - rad * 2.0, w), alpha)


## A solid capsule in the grade's colour (the body of a chip, a thin spine, a bar).
static func pill(ci: CanvasItem, r: Rect2, rarity: int, alpha: float = 1.0) -> void:
	rarity = clampr(rarity)
	var rad := minf(r.size.x, r.size.y) * 0.5
	if rarity != PRISM:
		Ink.rrect(ci, r, rad, Pal.a(COL[rarity], alpha))
		return
	Ink.rrect(ci, Rect2(r.position, Vector2(rad * 2.0, r.size.y)), rad, Pal.a(BANDS[0], alpha))
	Ink.rrect(ci, Rect2(r.end.x - rad * 2.0, r.position.y, rad * 2.0, r.size.y), rad, Pal.a(BANDS[2], alpha))
	bands(ci, Rect2(r.position.x + rad, r.position.y, r.size.x - rad * 2.0, r.size.y), alpha)


## The small gem of a grade, centred on `c`, about `size` px across, with the game's ink outline.
static func gem(ci: CanvasItem, c: Vector2, size: float, rarity: int, alpha: float = 1.0) -> void:
	rarity = clampr(rarity)
	var s := size * 0.5
	var lw := clampf(size * 0.1, 1.6, 3.0)
	var edge := Pal.a(Pal.DARK, alpha)
	match rarity:
		COMMON:
			Ink.disc(ci, c, s * 0.78, edge)
			Ink.disc(ci, c, s * 0.78 - lw, Pal.a(COL[COMMON], alpha))
		RARE:
			_shape(c, s, [0.0, -1.0, 0.78, 0.0, 0.0, 1.0, -0.78, 0.0])
			Ink.poly(ci, _pts, c, Pal.a(COL[RARE], alpha))
			Ink.loop(ci, _pts, lw, edge)
		EPIC:
			_shape(c, s, [-0.56, -0.86, 0.56, -0.86, 1.0, -0.2, 0.0, 1.0, -1.0, -0.2])
			Ink.poly(ci, _pts, c, Pal.a(COL[EPIC], alpha))
			Ink.loop(ci, _pts, lw, edge)
		_:
			# a prism seen from its end: one triangle, one band per face
			_shape(c, s, [0.0, -0.96, 1.0, 0.78, -1.0, 0.78])
			var mid := c + Vector2(0.0, s * 0.2)
			Ink.tri(ci, _pts[0], mid, _pts[2], Pal.a(BANDS[0], alpha))
			Ink.tri(ci, _pts[0], _pts[1], mid, Pal.a(BANDS[1], alpha))
			Ink.tri(ci, mid, _pts[1], _pts[2], Pal.a(BANDS[2], alpha))
			Ink.loop(ci, _pts, lw, edge)


static func _shape(c: Vector2, s: float, xy: Array) -> void:
	var n := xy.size() / 2
	_pts.resize(n)
	for i in n:
		_pts[i] = c + Vector2(float(xy[i * 2]), float(xy[i * 2 + 1])) * s


## Width of chip() for this grade at text size `fs`.
static func chip_w(rarity: int, fs: int = UiKit.T_CAP) -> float:
	return UiKit.tw(NAME[clampr(rarity)], fs, false) + float(fs) * 1.1


## The grade as a chip: a capsule in its colour with its word in white. `x` = its LEFT edge
## (`right` = true: its right edge), `y` = its top; it is fs + 12 px tall.
static func chip(ci: CanvasItem, x: float, y: float, rarity: int, fs: int = UiKit.T_CAP, right: bool = false, alpha: float = 1.0) -> float:
	rarity = clampr(rarity)
	var w := chip_w(rarity, fs)
	var h := float(fs) + 12.0
	if right:
		x -= w
	pill(ci, Rect2(x, y, w, h), rarity, alpha)
	UiKit.text(ci, x + w * 0.5, y + 6.0, NAME[rarity], fs, Pal.a(Pal.LIGHT, alpha), false, UiKit.C)
	return w
