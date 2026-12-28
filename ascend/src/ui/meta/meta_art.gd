class_name MetaArt
## The two currencies and a price, the one way they are drawn on every page of the account.

const COIN_COL := Color("ffb400")
const GEM_COL := Color("2bb7e8")


## A coin / a gem in a box of `s` px round `c`.
static func cur(ci: CanvasItem, which: StringName, c: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	if which == Acct.COIN:
		for i in 22:
			pts.append(c + Vector2.from_angle(TAU * float(i) / 22.0) * s * 0.42)
	else:
		for v: Vector2 in [Vector2(-0.26, -0.36), Vector2(0.26, -0.36), Vector2(0.46, -0.1), Vector2(0.0, 0.42), Vector2(-0.46, -0.1)]:
			pts.append(c + v * s)
	ci.draw_colored_polygon(pts, COIN_COL if which == Acct.COIN else GEM_COL)
	pts.append(pts[0])
	ci.draw_polyline(pts, UiKit.INK, maxf(2.0, s * 0.08), true)


## How wide "● 1,200" is.
static func price_w(n: int, size: int) -> float:
	return float(size) * 1.3 + UiKit.tw(TallyRows.num(n), size)


## A price or a sum: picture and number. `x` = left / centre / right edge, `y` = top of the line box.
static func price(ci: CanvasItem, x: float, y: float, which: StringName, n: int, size: int, col: Color = UiKit.INK, align: int = UiKit.L) -> void:
	var w := price_w(n, size)
	x -= 0.0 if align == UiKit.L else (w * 0.5 if align == UiKit.C else w)
	cur(ci, which, Vector2(x + float(size) * 0.55, y + float(size) * 0.5), float(size) * 1.1)
	UiKit.text(ci, x + float(size) * 1.3, y, TallyRows.num(n), size, col)
