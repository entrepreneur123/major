class_name MetaArt
## The two currencies, a price, and one small picture for every page and thing of the account: the one way they are drawn everywhere.
## The pictures are drawn by the game's brush (tools/fx/meta.py, book "meta"): a page says where and how large, nothing else.
##
##   MetaArt.cur(ci, Acct.COIN, centre, size)              a coin / a gem. Three drawings of each: the small one has fewer, fatter lines
##   MetaArt.price(ci, x, y, Acct.GEM, 900, UiKit.T_BODY)  picture and number, one line box `size` tall (price_w = how wide)
##   MetaArt.icon(ci, &"shop", centre, size)               ICONS
##   MetaArt.pack(ci, 0 .. 4, centre, size)                what the shop sells for money: more is more. &"coins" is an icon
##
## `size` is the box the picture fills, in px. `alpha` below 1 is for what cannot be had just now.

const COIN_COL := Color("ffb400")
const GEM_COL := Color("2bb7e8")
const ICONS: Array[StringName] = [&"quests", &"shop", &"season", &"rank", &"account", &"slots", &"jobs", &"ad", &"gift", &"noads", &"moon",
	&"lock", &"swords", &"coins"]
const FILLS := 0.475                 # a drawing's radius, as a part of its box
const SMALL := 36.0                  # up to here the smallest drawing
const LARGE := 84.0                  # ... and from here the one with everything on it
const PIC := 1.3                     # a price's picture takes this much of its line, a gap with it

static var _arts: Dictionary = {}
static var _shirt: Brush.Art = null


static func art(name: StringName) -> Brush.Art:
	if not _arts.has(name):
		_arts[name] = Brush.art(&"meta", name)
	return _arts[name]


static func _put(ci: CanvasItem, name: StringName, c: Vector2, s: float, col: Color, alpha: float) -> void:
	var r := s * FILLS
	var off := alpha < 0.999           # (what cannot be had: the lines alone, in grey)
	Brush.stamp(ci, art(name), 0, 0, c, Vector2(r, 0.0), Vector2(0.0, r), UiKit.a(UiKit.PAPER.lerp(UiKit.INK, alpha), alpha) if off else col, Brush.OWN if off else Brush.PLAIN)


## A coin / a gem in a box of `s` px round `c`.
static func cur(ci: CanvasItem, which: StringName, c: Vector2, s: float, alpha: float = 1.0) -> void:
	var gem := which == Acct.GEM
	var name := (&"gem_s" if gem else &"coin_s") if s <= SMALL else ((&"gem_l" if gem else &"coin_l") if s >= LARGE else (&"gem" if gem else &"coin"))
	_put(ci, name, c, s, GEM_COL if gem else COIN_COL, alpha)


## One of ICONS in a box of `s` px round `c`. `col`: its one colour (else gold; blue for what is a gem).
static func icon(ci: CanvasItem, name: StringName, c: Vector2, s: float, col: Color = Color(0, 0, 0, 0), alpha: float = 1.0) -> void:
	if name == &"ad" and s <= SMALL + 12.0:
		name = &"ad_s"
	_put(ci, name, c, s, col if col.a > 0.0 else (GEM_COL if name == &"moon" else COIN_COL), alpha)


## The shirt on its hanger that stands for a skin (the home page's picture of the wardrobe).
static func shirt(ci: CanvasItem, c: Vector2, s: float) -> void:
	if _shirt == null:
		_shirt = Brush.art(&"home", &"skins")
	Brush.stamp(ci, _shirt, 0, 0, c, Vector2(s * 0.5, 0.0), Vector2(0.0, s * 0.5), Color("3ca0eb"))


## The gem packs of the shop, `i` = 0 (one stone) .. 4 (a chest).
static func pack(ci: CanvasItem, i: int, c: Vector2, s: float) -> void:
	_put(ci, StringName("pack%d" % (clampi(i, 0, 4) + 1)), c, s, GEM_COL, 1.0)


## A sum of money, to the last coin (12,500 · 1,234,567); only what no line has room for is shortened.
static func num(n: int) -> String:
	if n >= 10000000:
		return TallyRows.num(n)
	var s := str(n)
	var at := s.length() - 3
	while at > 0:
		s = s.insert(at, ",")
		at -= 3
	return s


## How wide a price is.
static func price_w(n: int, size: int) -> float:
	return float(size) * PIC + UiKit.tw(num(n), size)


## A price or a sum: picture and number. `x` = left / centre / right edge, `y` = top of the line box.
static func price(ci: CanvasItem, x: float, y: float, which: StringName, n: int, size: int, col: Color = UiKit.INK, align: int = UiKit.L) -> void:
	var w := price_w(n, size)
	x -= 0.0 if align == UiKit.L else (w * 0.5 if align == UiKit.C else w)
	cur(ci, which, Vector2(x + float(size) * 0.55, y + float(size) * 0.5), float(size) * 1.16)
	UiKit.text(ci, x + float(size) * PIC, y, num(n), size, col)
