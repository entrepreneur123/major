class_name SkillIcons
extends RefCounted
## The PICTURES on the skill buttons. A button never carries a word: it shows what the skill does.
##
##   SkillIcons.draw(ci, id, rect, ink, accent, fill_a = 1.0)
##       draws picture `id` inside `rect` (its middle is the picture's middle; the picture keeps
##       inside the circle inscribed in `rect`). `ink` is the line colour, `accent` the one colour of
##       the job — motion only (a swoosh, a slash, a spark). The greys are mixed from `ink`, so a
##       caller greys the WHOLE picture by passing a grey for both (a cooling button does).
##       `fill_a` thins the fills only; keep the two colours opaque (see draw()).
##   SkillIcons.has(id) / ids()          what exists. An unknown id draws &"generic" (a cut and its flash).
##   SkillIcons.awake_of(id)             "<id>_awake" when that picture exists, else `id`.
##   SkillIcons.accent(id)               the job colour that belongs to a picture (ink for unknown ones).
##
## Ids: chain_storm, chain_storm_awake, ninja_flurry, ninja_flurry_awake, pirate_keg,
##      pirate_broadside (also pirate_keg_awake), sub_slash, sub_keg, sub_storm, generic,
##      knight_cut, knight_cut_awake, sub_cut.
##
## LOOK (the V5 drawing): smooth outlines of one even weight with round ends, flat fills in white and
## two greys, nothing built from circles and boxes. Every shape is authored once, in a unit square
## (-1 .. 1, y down), as a smooth closed outline or an open stroke; drawing moves the points into one
## shared scratch buffer and hands them to Ink — nothing is allocated per frame.

const R_NONE := -1
const R_PAPER := 0
const R_LIGHT := 1
const R_MID := 2
const R_INK := 3
const R_ACCENT := 4

const K_BLOB := 0          # closed outline: a fan fill (star-convex around `c`) and an even line round it
const K_LINE := 1          # open stroke with round ends, its width running from w0 to w1
const K_DOT := 2

const LINE_K := 0.072      # line weight / half the picture's box (3 px in a 120 px button: UiKit.LINE)
const GREY_LIGHT := 0.13   # how much ink the two greys carry
const GREY_MID := 0.34


class Part:
	var kind: int = 0
	var pts: PackedVector2Array = PackedVector2Array()
	var c: Vector2 = Vector2.ZERO
	var fill: int = -1
	var line: int = 3
	var w0: float = 1.0
	var w1: float = 1.0
	var rad: float = 0.0


static var _icons: Dictionary = {}                    # id -> Array[Part]
static var _accent: Dictionary = {}                   # id -> Color
static var _awake: Dictionary = {}                    # id -> id of its awakened picture
static var _buf: PackedVector2Array = PackedVector2Array()
static var _col: PackedColorArray = PackedColorArray()   # role -> colour of a line / a dot
static var _fill: PackedColorArray = PackedColorArray()  # role -> colour of a fill
static var _cur: Array = []                           # the picture being built
static var _built: bool = false


static func has(id: StringName) -> bool:
	if not _built:
		_build()
	return _icons.has(id)


static func ids() -> Array:
	if not _built:
		_build()
	return _icons.keys()


static func awake_of(id: StringName) -> StringName:
	if not _built:
		_build()
	return _awake.get(id, id)


static func accent(id: StringName) -> Color:
	if not _built:
		_build()
	return _accent.get(id, Pal.DARK)


## `fill_a` thins the FILLS only (a button with a body under it). Keep `ink` and `accent_col` opaque and
## make a quieter picture with a lighter ink instead: strokes cross inside a picture (the middle of a
## cut, the links of a chain), and under a see-through ink every crossing shows as a darker dot.
static func draw(ci: CanvasItem, id: StringName, rect: Rect2, ink: Color, accent_col: Color, fill_a: float = 1.0) -> void:
	if not _built:
		_build()
	var parts: Array = _icons.get(id, _icons[&"generic"])
	var s := minf(rect.size.x, rect.size.y) * 0.5
	if s < 4.0:
		return
	var o := rect.position + rect.size * 0.5
	var lw := maxf(1.5, s * LINE_K)
	var paper := Pal.a(Pal.LIGHT, ink.a)
	_col[R_PAPER] = paper
	_col[R_LIGHT] = paper.lerp(ink, GREY_LIGHT)
	_col[R_MID] = paper.lerp(ink, GREY_MID)
	_col[R_INK] = ink
	_col[R_ACCENT] = accent_col
	for i in 5:
		_fill[i] = _col[i]
		_fill[i].a *= fill_a
	for i in parts.size():
		var p: Part = parts[i]
		if p.kind == K_DOT:
			Ink.disc(ci, o + p.c * s, p.rad * s, _col[p.line])
			continue
		var n := p.pts.size()
		for k in n:
			_buf[k] = o + p.pts[k] * s
		if p.kind == K_BLOB:
			if p.fill != R_NONE:
				Ink.poly(ci, _buf, o + p.c * s, _fill[p.fill], n)
			if p.line != R_NONE:
				Ink.loop(ci, _buf, lw * p.w0, _col[p.line], n)
		else:
			Ink.path(ci, _buf, lw * p.w0, _col[p.line], lw * p.w1, n)


# --- authoring ---------------------------------------------------------------------------------------
# Build time only (once, at the first draw): these may allocate.

## 기사 · 크게 베기: his shield in front, the sword behind it, and the wide cut going round them. Awakened:
## the shield with its rim, and the cut goes round twice. Handed down (sub_cut): sword and cut.
static func _build_knight() -> void:
	_begin()
	_swoosh(_arc(Vector2(0.0, 0.02), 0.9, -100.0, 72.0, 26), R_ACCENT, 4.6)
	_knight_sword(deg_to_rad(-47.0), 1.12, Vector2(-0.02, 0.04))
	_knight_shield(Vector2(-0.02, 0.02), 0.54, false)
	_end(&"knight_cut", Pal.KNIGHT)

	_begin()
	_swoosh(_arc(Vector2.ZERO, 0.94, -104.0, 50.0, 24), R_ACCENT, 4.4)
	_swoosh(_arc(Vector2.ZERO, 0.94, 76.0, 230.0, 24), R_ACCENT, 4.4)
	_knight_sword(deg_to_rad(-47.0), 1.12, Vector2(0.0, 0.02))
	_knight_shield(Vector2.ZERO, 0.6, true)
	_end(&"knight_cut_awake", Pal.KNIGHT)
	_awake[&"knight_cut"] = &"knight_cut_awake"

	_begin()
	_swoosh(_arc(Vector2(-0.3, 0.34), 1.02, -96.0, 22.0, 22), R_ACCENT, 5.0)
	_knight_sword(deg_to_rad(-38.0), 1.1, Vector2(-0.06, 0.1))
	_end(&"sub_cut", Pal.KNIGHT)


## A straight sword along +x, its middle at `off`: point, fist, guard and pommel.
static func _knight_sword(rot: float, sc: float, off: Vector2) -> void:
	_line(_xf(PackedVector2Array([Vector2(-0.8, 0.0), Vector2(-0.5, 0.0)]), rot, sc, off), R_INK, 1.9)
	_dot(Vector2(-0.84, 0.0).rotated(rot) * sc + off, 0.085 * sc, R_INK)
	var blade := PackedVector2Array([Vector2(-0.46, -0.105), Vector2(0.1, -0.11), Vector2(0.62, -0.1), Vector2(0.9, 0.0),
		Vector2(0.62, 0.1), Vector2(0.1, 0.11), Vector2(-0.46, 0.105)])
	_blob(_xf(blade, rot, sc, off), R_PAPER, R_INK, 1.0)
	_line(_xf(_cr([Vector2(-0.4, -0.29), Vector2(-0.47, -0.12), Vector2(-0.47, 0.12), Vector2(-0.4, 0.29)], false, 4), rot, sc, off), R_INK, 1.9)


## His shield (the outline and the cross of knight_look.gd), `r` = about half its height. `rim`: the
## awakened one, with a line inside its edge.
static func _knight_shield(c: Vector2, r: float, rim: bool) -> void:
	var out := _cr([Vector2(-0.7, -0.74), Vector2(-0.34, -0.81), Vector2(0.0, -0.93), Vector2(0.34, -0.81), Vector2(0.7, -0.74),
		Vector2(0.77, -0.21), Vector2(0.62, 0.35), Vector2(0.32, 0.77), Vector2(0.0, 1.02), Vector2(-0.32, 0.77), Vector2(-0.62, 0.35),
		Vector2(-0.77, -0.21)], true, 4)
	_blob(_xf(out, 0.0, r, c), R_ACCENT, R_INK, 1.15)
	if rim:
		_blob(_xf(out, 0.0, r * 0.76, c), R_ACCENT, R_PAPER, 0.8)
	_line(_xf(_cr([Vector2(0.02, -0.6), Vector2(-0.02, -0.18), Vector2(0.01, 0.24), Vector2(0.0, 0.64)], false, 4), 0.0, r, c), R_PAPER, 1.3)
	_line(_xf(_cr([Vector2(-0.46, -0.22), Vector2(-0.16, -0.16), Vector2(0.16, -0.16), Vector2(0.46, -0.22)], false, 4), 0.0, r, c), R_PAPER, 1.3)


## 궁수: &"archer_<skill>" and its awakened picture.
static func _build_archer() -> void:
	# --- 궁수 · 꿰뚫는 화살: the bow at full draw, the arrow on its string ------------------------------------
	_begin()
	var r := deg_to_rad(-42.0)
	var o := Vector2(-0.06, 0.05)
	var nock := Vector2(-0.74, 0.0)
	for q: float in [-1.0, 1.0]:
		_line(_xf(PackedVector2Array([nock, Vector2(-0.24, 0.8 * q)]), r, 1.0, o), R_INK, 0.6)
	for q: float in [-1.0, 1.0]:
		_line(_xf(_cr([Vector2(0.4, 0.0), Vector2(0.34, 0.3 * q), Vector2(0.08, 0.64 * q), Vector2(-0.26, 0.82 * q), Vector2(-0.3, 0.94 * q)], false, 6), r, 1.0, o), R_INK, 2.0, 0.9)
	_line(_xf(PackedVector2Array([Vector2(0.4, -0.13), Vector2(0.4, 0.13)]), r, 1.0, o), R_INK, 3.0)
	_line(_xf(PackedVector2Array([Vector2(0.4, -0.1), Vector2(0.4, 0.1)]), r, 1.0, o), R_ACCENT, 1.4)
	_shaft(r, 1.0, o, -0.74, 1.06, 1.0)
	_end(&"archer_pierce", Pal.ARCHER)

	# 명사수: three great arrows, one after the other
	_begin()
	for k in 3:
		var side := float(k) - 1.0
		var at := Vector2(-0.16 * absf(side), 0.54 * side)
		_shaft(r, 0.92, at.rotated(r) * 0.92, -0.82, 0.98, 1.12)
	_end(&"archer_pierce_awake", Pal.ARCHER)

	# handed down · 꿰뚫는 화살: one arrow through two at once
	_begin()
	for x: float in [-0.3, 0.3]:
		_blob(_xf(_squircle(Vector2.ZERO, 0.17, 0.46, 2.0, 0.0, 24), r, 1.0, Vector2(x, 0.0).rotated(r)), R_LIGHT, R_INK, 1.0)
	_shaft(r, 1.0, Vector2.ZERO, -0.92, 1.06, 1.12)
	# the near rim of each closes over the shaft again: it went THROUGH
	for x: float in [-0.3, 0.3]:
		_line(_xf(_arc_e(0.17, 0.46, 92.0, 268.0, 12), r, 1.0, Vector2(x, 0.0).rotated(r)), R_INK, 1.0)
	_end(&"sub_pierce", Pal.ARCHER)
	_awake[&"archer_pierce"] = &"archer_pierce_awake"


## 궁수: an arrow along +x of the frame (rot, sc, off), from its nock `x0` to its point `x1`; `k` = how fat.
static func _shaft(rot: float, sc: float, off: Vector2, x0: float, x1: float, k: float) -> void:
	_line(_xf(PackedVector2Array([Vector2(x0, 0.0), Vector2(x1 - 0.3 * k, 0.0)]), rot, sc, off), R_INK, 1.35 * k)
	for q: float in [-1.0, 1.0]:
		_line(_xf(PackedVector2Array([Vector2(x0 + 0.26 * k, 0.0), Vector2(x0 + 0.02, 0.19 * q * k)]), rot, sc, off), R_ACCENT, 1.5 * k, 2.1 * k)
	var hd := _cr([Vector2(x1, 0.0), Vector2(x1 - 0.16 * k, -0.13 * k), Vector2(x1 - 0.34 * k, -0.17 * k), Vector2(x1 - 0.42 * k, 0.0),
		Vector2(x1 - 0.34 * k, 0.17 * k), Vector2(x1 - 0.16 * k, 0.13 * k)], true, 5)
	_blob(_xf(hd, rot, sc, off), R_ACCENT, R_INK, 1.0)


static func _arc_e(rx: float, ry: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / float(n)))
		out.append(Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _begin() -> void:
	_cur = []


static func _end(id: StringName, tint: Color) -> void:
	_icons[id] = _cur
	_accent[id] = tint
	for q in _cur:
		var p: Part = q
		if p.pts.size() > _buf.size():
			_buf.resize(p.pts.size())
	_cur = []


static func _blob(pts: PackedVector2Array, fill: int, line: int = R_INK, w: float = 1.0) -> void:
	var p := Part.new()
	p.kind = K_BLOB
	p.pts = pts
	var sum := Vector2.ZERO
	for q in pts:
		sum += q
	p.c = sum / float(maxi(pts.size(), 1))
	p.fill = fill
	p.line = line
	p.w0 = w
	_cur.append(p)


static func _line(pts: PackedVector2Array, role: int = R_INK, w0: float = 1.0, w1: float = -1.0) -> void:
	var p := Part.new()
	p.kind = K_LINE
	p.pts = pts
	p.line = role
	p.w0 = w0
	p.w1 = w0 if w1 < 0.0 else w1
	_cur.append(p)


## A cut / a swing: fat in the middle, a point at each end (two tapered strokes from the middle).
static func _swoosh(pts: PackedVector2Array, role: int, w: float, tip: float = 0.25) -> void:
	var n := pts.size()
	var m := n / 2
	var a := PackedVector2Array()
	for i in range(m, -1, -1):
		a.append(pts[i])
	_line(a, role, w, tip)
	_line(pts.slice(m), role, w, tip)


static func _dot(c: Vector2, rad: float, role: int = R_INK) -> void:
	var p := Part.new()
	p.kind = K_DOT
	p.c = c
	p.rad = rad
	p.line = role
	_cur.append(p)


## A smooth curve through `ctrl` (Catmull-Rom), `per` points a span.
static func _cr(ctrl: Array, closed: bool, per: int = 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ctrl.size()
	var spans := n if closed else n - 1
	for i in spans:
		var p0: Vector2 = ctrl[(i - 1 + n) % n] if closed else ctrl[maxi(i - 1, 0)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[(i + 1) % n] if closed else ctrl[mini(i + 1, n - 1)]
		var p3: Vector2 = ctrl[(i + 2) % n] if closed else ctrl[mini(i + 2, n - 1)]
		for k in per:
			var t := float(k) / float(per)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
	if not closed:
		out.append(ctrl[n - 1])
	return out


static func _arc(c: Vector2, r: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var ang := deg_to_rad(lerpf(a0, a1, float(i) / float(n)))
		out.append(c + Vector2(cos(ang), sin(ang)) * r)
	return out


## Rounded-square outline (a superellipse), `sq` = 2 a circle .. 5 nearly a box.
static func _squircle(c: Vector2, rx: float, ry: float, sq: float, rot: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var e := 2.0 / sq
	for i in n:
		var ang := TAU * float(i) / float(n)
		var cx := cos(ang)
		var sy := sin(ang)
		var v := Vector2(signf(cx) * pow(absf(cx), e) * rx, signf(sy) * pow(absf(sy), e) * ry)
		out.append(c + v.rotated(rot))
	return out


## Soft star: `points` tips at `r1`, valleys at `r0`, rounded.
static func _star(c: Vector2, r1: float, r0: float, points: int, rot: float, per: int = 3) -> PackedVector2Array:
	var ctrl: Array = []
	for i in points * 2:
		var ang := rot + PI * float(i) / float(points)
		ctrl.append(c + Vector2(cos(ang), sin(ang)) * (r1 if i % 2 == 0 else r0))
	return _cr(ctrl, true, per)


static func _xf(pts: PackedVector2Array, rot: float, sc: float, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(q.rotated(rot) * sc + off)
	return out


## Point and direction at fraction `u` of a polyline's length.
static func _at(pts: PackedVector2Array, u: float) -> Array:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var want := total * clampf(u, 0.0, 1.0)
	var run := 0.0
	for i in range(1, pts.size()):
		var d := pts[i].distance_to(pts[i - 1])
		if run + d >= want or i == pts.size() - 1:
			var t := clampf((want - run) / maxf(d, 0.0001), 0.0, 1.0)
			return [pts[i - 1].lerp(pts[i], t), (pts[i] - pts[i - 1]).normalized()]
		run += d
	return [pts[0], Vector2.RIGHT]


## A chain along `path`: `n` links, a ring seen flat and a ring seen edge-on in turn.
static func _chain(path: PackedVector2Array, n: int, rx: float, ry: float) -> void:
	for i in n:
		var at: Array = _at(path, (float(i) + 0.5) / float(n))
		var c: Vector2 = at[0]
		var d: Vector2 = at[1]
		if i % 2 == 0:
			_blob(_squircle(c, rx, ry, 2.6, d.angle(), 12), R_PAPER, R_INK, 0.8)
		else:
			_line(PackedVector2Array([c - d * rx * 0.95, c + d * rx * 0.95]), R_INK, 1.1)


## The chain's weight: a forged block with soft corners, turned along `dir`.
static func _weight(c: Vector2, r: float, dir: Vector2) -> void:
	_blob(_squircle(c, r, r * 0.92, 3.4, dir.angle(), 28), R_MID, R_INK, 1.0)
	# the lug the chain is tied to, toward the hand
	_blob(_squircle(c - dir * r * 1.02, r * 0.26, r * 0.3, 2.4, dir.angle(), 10), R_PAPER, R_INK, 0.8)


## A short blade, authored along +x (pommel at -0.55, point at 0.98), then turned and placed.
static func _blade(rot: float, sc: float, off: Vector2) -> void:
	# grip
	_blob(_xf(_squircle(Vector2(-0.34, 0.0), 0.22, 0.085, 3.2, 0.0, 16), rot, sc, off), R_MID, R_INK, 0.9)
	# blade: a straight back, a belly that runs out into the point (the corner at the point stays sharp)
	var edge := PackedVector2Array([Vector2(-0.10, -0.105), Vector2(0.30, -0.11), Vector2(0.66, -0.105), Vector2(0.98, -0.04)])
	var belly := _cr([Vector2(0.98, -0.04), Vector2(0.80, 0.085), Vector2(0.50, 0.135), Vector2(0.18, 0.13), Vector2(-0.10, 0.115)], false, 4)
	for i in range(1, belly.size()):
		edge.append(belly[i])
	_blob(_xf(edge, rot, sc, off), R_PAPER, R_INK, 1.0)
	# guard
	_line(_xf(PackedVector2Array([Vector2(-0.11, -0.2), Vector2(-0.11, 0.21)]), rot, sc, off), R_INK, 1.8)


## A powder keg, authored upright around (0, 0) (0.5 wide at the belly, 0.56 to the lid), with its fuse.
static func _keg(rot: float, sc: float, off: Vector2, fuse: bool) -> void:
	var body := PackedVector2Array()
	var right := _cr([Vector2(0.36, -0.54), Vector2(0.47, -0.3), Vector2(0.51, 0.0), Vector2(0.47, 0.3), Vector2(0.36, 0.54)], false, 4)
	var lid := _cr([Vector2(-0.36, -0.54), Vector2(-0.12, -0.585), Vector2(0.12, -0.585), Vector2(0.36, -0.54)], false, 3)
	for i in lid.size() - 1:
		body.append(lid[i])
	for q in right:
		body.append(q)
	var base := _cr([Vector2(0.36, 0.54), Vector2(0.12, 0.585), Vector2(-0.12, 0.585), Vector2(-0.36, 0.54)], false, 3)
	for i in range(1, base.size() - 1):
		body.append(base[i])
	for i in range(right.size() - 1, -1, -1):
		body.append(Vector2(-right[i].x, right[i].y))
	_blob(_xf(body, rot, sc, off), R_LIGHT, R_INK, 1.0)
	# two hoops, bowed like the lid
	_line(_xf(_cr([Vector2(-0.46, -0.27), Vector2(-0.16, -0.225), Vector2(0.16, -0.225), Vector2(0.46, -0.27)], false, 4), rot, sc, off), R_INK, 0.9)
	_line(_xf(_cr([Vector2(-0.47, 0.25), Vector2(-0.16, 0.3), Vector2(0.16, 0.3), Vector2(0.47, 0.25)], false, 4), rot, sc, off), R_INK, 0.9)
	if fuse:
		_line(_xf(_cr([Vector2(0.0, -0.585), Vector2(0.03, -0.76), Vector2(0.17, -0.86), Vector2(0.31, -0.8)], false, 5), rot, sc, off), R_INK, 0.9)


## The lit end of a fuse / the flash at a muzzle: a small FLAME, drawn by hand — a round foot, a tall
## tongue that leans and a short second lick. `rot` = 0 burns straight up; `r` is about its height / 2.
## (Never a regular star: evenly spaced, equal points are the first thing that reads as machine-made.)
static func _spark(c: Vector2, r: float, rot: float = 0.0) -> void:
	var ctrl: Array = [
		Vector2(0.02, 0.86), Vector2(-0.52, 0.62), Vector2(-0.74, 0.08), Vector2(-0.42, -0.42),
		Vector2(-0.5, -1.18), Vector2(0.06, -0.52), Vector2(0.5, -0.86), Vector2(0.56, -0.2),
		Vector2(0.72, 0.3), Vector2(0.44, 0.72),
	]
	var pts := _cr(ctrl, true, 3)
	_blob(_xf(pts, rot, r, c), R_ACCENT, R_ACCENT, 0.6)


static func _build() -> void:
	_built = true
	_col.resize(5)
	_fill.resize(5)
	_buf.resize(64)

	# --- 사슬꾼 · 쇠사슬 폭풍: the weight whirled round on its chain -------------------------------------
	_begin()
	_storm(false)
	_end(&"chain_storm", Pal.CHAIN)
	_begin()
	_storm(true)
	_end(&"chain_storm_awake", Pal.CHAIN)
	# handed down · 사슬 휩쓸기: one sweep, not the whirl
	_begin()
	_storm(false, 176.0)
	_end(&"sub_storm", Pal.CHAIN)

	# --- 닌자 · 그림자 베기: a blade and the cuts it has just made ---------------------------------------------
	# The cuts sweep BESIDE the blade, never across it (cuts laid across a blade read as a fishbone).
	_begin()
	var rot := deg_to_rad(-45.0)
	var sc := 1.08
	var mid := Vector2(-0.13, -0.13)
	var off := mid - Vector2(0.215, 0.0).rotated(rot) * sc
	_swoosh(_arc(mid, 0.9, -24.0, 114.0, 20), R_ACCENT, 2.8)
	_swoosh(_arc(mid + Vector2(0.03, 0.03), 0.56, -2.0, 92.0, 14), R_ACCENT, 2.0)
	_blade(rot, sc, off)
	_end(&"ninja_flurry", Pal.NINJA)

	# 그림자 베기 (awakened): two blades crossed inside two sweeping cuts
	_begin()
	_swoosh(_arc(Vector2(0.0, 0.1), 0.86, 205.0, 335.0, 16), R_ACCENT, 2.6)
	_swoosh(_arc(Vector2(0.0, -0.1), 0.86, 25.0, 155.0, 16), R_ACCENT, 2.6)
	var rb := deg_to_rad(-135.0)
	_blade(rb, 0.92, -Vector2(0.215, 0.0).rotated(rb) * 0.92)
	var ra := deg_to_rad(-45.0)
	_blade(ra, 0.92, -Vector2(0.215, 0.0).rotated(ra) * 0.92)
	_end(&"ninja_flurry_awake", Pal.NINJA)

	# handed down · 베기: one great cut and its two echoes
	_begin()
	var pv := Vector2(0.66, 0.9)
	_swoosh(_arc(pv, 0.74, 184.0, 266.0, 14), R_INK, 1.6)
	_swoosh(_arc(pv, 1.2, 188.0, 262.0, 18), R_ACCENT, 3.6)
	_swoosh(_arc(pv, 1.64, 197.0, 253.0, 18), R_INK, 1.6)
	_end(&"sub_slash", Pal.NINJA)

	# --- 해적 · 화약통: the keg, its fuse lit ---------------------------------------------------------
	_begin()
	var kr := deg_to_rad(-9.0)
	var ko := Vector2(-0.08, 0.2)
	_keg(kr, 1.0, ko, true)
	_spark(Vector2(0.31, -0.8).rotated(kr) + ko + Vector2(0.12, -0.1), 0.25, 0.5)
	_end(&"pirate_keg", Pal.PIRATE)

	# 일제 포격: the gun, firing
	_begin()
	var gr := deg_to_rad(-33.0)
	var go := Vector2(-0.1, -0.02)
	var tube := PackedVector2Array()
	var top := _cr([Vector2(-0.62, 0.0), Vector2(-0.56, -0.2), Vector2(-0.36, -0.27), Vector2(0.1, -0.22), Vector2(0.5, -0.18), Vector2(0.52, -0.23), Vector2(0.66, -0.23)], false, 4)
	for q in top:
		tube.append(q)
	for i in range(top.size() - 1, -1, -1):
		tube.append(Vector2(top[i].x, -top[i].y))
	_blob(_xf(tube, gr, 1.0, go), R_MID, R_INK, 1.0)
	_line(_xf(PackedVector2Array([Vector2(-0.3, -0.26), Vector2(-0.3, 0.26)]), gr, 1.0, go), R_INK, 0.9)
	_line(_xf(PackedVector2Array([Vector2(0.5, -0.2), Vector2(0.5, 0.2)]), gr, 1.0, go), R_INK, 0.9)
	# the wheel, in front
	var wc := Vector2(-0.22, 0.42)
	_blob(_squircle(wc, 0.31, 0.31, 2.0, 0.0, 28), R_PAPER, R_INK, 1.0)
	for i in 4:
		var d := Vector2.RIGHT.rotated(deg_to_rad(20.0 + 45.0 * float(i)))
		_line(PackedVector2Array([wc - d * 0.29, wc + d * 0.29]), R_INK, 0.6)
	_dot(wc, 0.085, R_INK)
	# the shot
	var mz := Vector2(0.66, 0.0).rotated(gr) + go
	var md := Vector2.RIGHT.rotated(gr)
	_spark(mz + md * 0.2, 0.26, gr + PI * 0.5)
	_end(&"pirate_broadside", Pal.PIRATE)
	_icons[&"pirate_keg_awake"] = _icons[&"pirate_broadside"]
	_accent[&"pirate_keg_awake"] = Pal.PIRATE

	# handed down · 화약통: the keg thrown
	_begin()
	_swoosh(_cr([Vector2(-0.74, 0.34), Vector2(-0.64, -0.16), Vector2(-0.36, -0.54), Vector2(0.02, -0.66)], false, 6), R_ACCENT, 2.4)
	var tr := deg_to_rad(24.0)
	var to := Vector2(0.2, 0.2)
	_keg(tr, 0.74, to, true)
	_spark(Vector2(0.31, -0.8).rotated(tr) * 0.74 + to + Vector2(0.08, -0.1), 0.2, 0.7)
	_end(&"sub_keg", Pal.PIRATE)

	# --- 마법사 · 마력 폭발: the staff, and its orb going off ------------------------------------------------
	_begin()
	var oc := Vector2(0.2, -0.26)
	_swoosh(_arc(oc, 0.7, -128.0, -52.0, 12), R_ACCENT, 2.2)
	_swoosh(_arc(oc, 0.7, -20.0, 52.0, 12), R_ACCENT, 2.2)
	_swoosh(_arc(oc, 0.7, 158.0, 226.0, 12), R_ACCENT, 2.2)
	_line(PackedVector2Array([Vector2(-0.7, 0.86), Vector2(-0.06, 0.04)]), R_INK, 1.7)
	_blob(_squircle(oc, 0.36, 0.36, 2.0, 0.0, 28), R_ACCENT, R_INK, 1.0)
	_dot(oc + Vector2(0.11, -0.12), 0.09, R_PAPER)
	_end(&"mage_blast", Pal.MAGE)

	# 불의 마법사 · 불덩이: a ball of fire coming down (its tongues trail up behind it)
	_begin()
	var f_up := Vector2(0.52, -0.854)                       # the way the tongues point: up and back
	var f_ax := Vector2(-f_up.y, f_up.x)
	var f_ctrl: Array = [
		Vector2(0.0, -0.52), Vector2(0.48, -0.32), Vector2(0.66, 0.16), Vector2(0.52, 0.62), Vector2(0.62, 1.1), Vector2(0.26, 0.86),
		Vector2(0.1, 1.72), Vector2(-0.14, 0.98), Vector2(-0.52, 1.34), Vector2(-0.5, 0.66), Vector2(-0.66, 0.16), Vector2(-0.48, -0.32),
	]
	var f_out := PackedVector2Array()
	var f_in := PackedVector2Array()
	var f_at := Vector2(-0.24, 0.3)
	for q in _cr(f_ctrl, true, 4):
		f_out.append(f_at + (f_ax * q.x + f_up * q.y) * 0.7)
		f_in.append(f_at + (f_ax * q.x * 0.9 + f_up * (q.y * 0.62 - 0.06)) * 0.4)
	_blob(f_out, R_ACCENT, R_INK, 1.0)
	_blob(f_in, R_PAPER, R_NONE, 1.0)
	_line(PackedVector2Array([Vector2(0.5, -0.1), Vector2(0.8, -0.6)]), R_INK, 0.9, 0.3)
	_line(PackedVector2Array([Vector2(-0.3, -0.62), Vector2(-0.06, -0.98)]), R_INK, 0.9, 0.3)
	_end(&"mage_fire", Pal.MAGE_FIRE)

	# 얼음의 마법사 · 얼음 기둥: three pillars of ice standing out of the floor (straight edges only)
	_begin()
	_blob(PackedVector2Array([Vector2(-0.74, 0.8), Vector2(-0.36, 0.8), Vector2(-0.4, 0.14), Vector2(-0.7, -0.34), Vector2(-0.9, 0.2)]), R_ACCENT, R_INK, 1.0)
	_blob(PackedVector2Array([Vector2(0.4, 0.8), Vector2(0.78, 0.8), Vector2(0.92, 0.3), Vector2(0.74, -0.18), Vector2(0.44, 0.22)]), R_ACCENT, R_INK, 1.0)
	_blob(PackedVector2Array([Vector2(-0.24, 0.8), Vector2(0.26, 0.8), Vector2(0.34, -0.3), Vector2(0.04, -0.94), Vector2(-0.32, -0.36)]), R_ACCENT, R_INK, 1.0)
	_line(PackedVector2Array([Vector2(-0.08, -0.52), Vector2(-0.1, 0.44)]), R_PAPER, 0.8)
	_line(PackedVector2Array([Vector2(-0.68, -0.02), Vector2(-0.64, 0.46)]), R_PAPER, 0.6)
	_line(PackedVector2Array([Vector2(0.7, 0.12), Vector2(0.62, 0.52)]), R_PAPER, 0.6)
	_line(PackedVector2Array([Vector2(-0.96, 0.82), Vector2(0.96, 0.82)]), R_INK, 1.0)
	_end(&"mage_ice", Pal.MAGE_ICE)

	# 번개의 마법사 · 번개 폭풍: one bolt coming down, two more beside it (jagged lines only)
	_begin()
	_line(PackedVector2Array([Vector2(-0.6, -0.9), Vector2(-0.84, -0.38), Vector2(-0.58, -0.4), Vector2(-0.8, 0.12)]), R_INK, 1.0, 0.5)
	_line(PackedVector2Array([Vector2(0.86, -0.5), Vector2(0.66, 0.02), Vector2(0.9, 0.0), Vector2(0.7, 0.56)]), R_INK, 1.0, 0.5)
	_blob(PackedVector2Array([Vector2(0.06, -0.96), Vector2(0.54, -0.96), Vector2(0.16, -0.14), Vector2(0.5, -0.14), Vector2(-0.3, 0.96),
		Vector2(-0.08, 0.1), Vector2(-0.46, 0.1)]), R_ACCENT, R_INK, 1.0)
	_line(PackedVector2Array([Vector2(0.24, -0.78), Vector2(-0.1, -0.08)]), R_PAPER, 0.6)
	_end(&"mage_bolt", Pal.MAGE_BOLT)

	_build_knight()
	_build_archer()
	for scr in JobDB.art_scripts():          # jobs that bring their own pictures
		scr.call(&"icons")

	# --- unknown skill: one cut and the flash where it lands (no id uses it today) -----------------------
	_begin()
	_swoosh(_arc(Vector2(0.5, 0.86), 1.16, 190.0, 268.0, 18), R_INK, 3.2)
	_spark(Vector2(0.36, 0.3), 0.36, 0.45)
	_end(&"generic", Pal.DARK)

	_awake[&"chain_storm"] = &"chain_storm_awake"
	_awake[&"ninja_flurry"] = &"ninja_flurry_awake"
	_awake[&"pirate_keg"] = &"pirate_broadside"


## The whirl. One weight flying round the hand on its chain (and the trail it leaves), or — awakened —
## a weight on each end of the chain, both flying.
static func _storm(both: bool, trail: float = 262.0) -> void:
	var c := Vector2.ZERO if both else Vector2(-0.04, 0.06)
	var reach := 0.58 if both else 0.64
	var wr := 0.225 if both else 0.25
	var ends := 2 if both else 1
	for e in ends:
		# it swings anticlockwise, so the trail hangs behind it clockwise, fat at the weight
		var base := -52.0 + 180.0 * float(e)
		_line(_arc(c, reach + wr * 0.25, base + 18.0, base + 18.0 + (128.0 if both else trail), 30), R_ACCENT, 3.0, 0.3)
	var d0 := Vector2.RIGHT.rotated(deg_to_rad(-52.0))
	if both:
		var path := PackedVector2Array([c - d0 * (reach - wr * 1.3), c + d0 * (reach - wr * 1.3)])
		_chain(path, 5, 0.078, 0.052)
		_weight(c + d0 * reach, wr, d0)
		_weight(c - d0 * reach, wr, -d0)
	else:
		var path := PackedVector2Array([c + d0 * 0.03, c + d0 * (reach - wr * 1.3)])
		_chain(path, 3, 0.078, 0.052)
		_weight(c + d0 * reach, wr, d0)
		_dot(c, 0.085, R_INK)
