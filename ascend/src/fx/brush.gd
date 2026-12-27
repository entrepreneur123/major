class_name Brush
## DRAWN EFFECTS: puts the brush drawings of assets/fx on the screen (tools/gen_fx.py draws them, the
## books are tools/fx/base.py and tools/fx/jobs/<job>.py). Every effect is a short run of DIFFERENT
## drawings, a cartoon of 3 to 6 frames, never one shape that grows and fades.
##
##   var hit := Brush.art(&"ninja", &"hit")                         # once; keep it (null = there is none)
##   Brush.stamp(ci, hit, frame, hand, at, ax, ay, Pal.NINJA)       # on a spot: ax / ay = where its x and y point, radius long
##   Brush.lay(ci, art, frame, hand, points, width, col)            # a stroke along a path, tail first
##   Brush.arc(ci, art, frame, hand, centre, r, a0, a1, width, col) # a stroke round a centre, from a0 to a1
##   Brush.line(ci, art, frame, hand, from, to, width, col)         # a straight one
##
## COLOUR. A picture holds three flat tones: ink, "the job's colour" and white. `col` is what the middle one
## becomes. `mode`: PLAIN · GOLD (white turns into a crit's gold) · FLAT (everything in `col`, one tone).
##
## COST. The pictures are uniforms of the material every Ink node already carries, and which picture and
## which spot of it is said by the UVs: a stamp is one more quad of the running batch, never a draw call.
## Eight pictures are held at a time: slot 0 is the shared book, the others are the main job, its awakened form,
## the sub job, the playthings, the prisms, the scenes on the cards and the hero's skins; a place is handed over when
## another book is asked for. (Never more than eight at once: a picture that is handed over takes the drawings of this
## frame with it. And never more than eight at all: GLES3 promises 16 texture units, the engine's canvas shader keeps
## unit 0 and the last seven.)

enum { PLAIN, GOLD, FLAT }

const UVB := 40.0                    # brush quads carry UV.x + 40 + 2 x slot, UV.y + 2 x mode (see Ink.SHADER_BODY)
const SLOTS := 8
const PAGE_U: Array[StringName] = [&"fx_page0", &"fx_page1", &"fx_page2", &"fx_page3", &"fx_page4", &"fx_page5", &"fx_page6", &"fx_page7"]


## One run of drawings of one book.
class Art:
	var book: Book
	var frames: int
	var hands: int
	var at: PackedFloat32Array           # 8 numbers per drawing: u0 v0 u1 v1, x0 y0 x1 y1


class Book:
	var id: StringName
	var path: String
	var tex: Texture2D                   # null while the book has no place: a job nobody plays costs no memory
	var slot: int = -1                   # -1 = not on the card just now
	var used: int = 0
	var arts: Dictionary = {}


static var _books: Dictionary = {}       # id -> Book (null = this job has none)
static var _held: Array = [null, null, null, null, null, null, null, null]
static var _mats: Array[ShaderMaterial] = []
static var _tick: int = 1
static var _p := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _uv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _c := PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])


## Every material built from Ink's shader text passes through here once (Ink.mat, Actor.flat_mat):
## it is given the pictures that are held now and the ones that come later.
static func join(m: ShaderMaterial) -> void:
	_mats.append(m)
	if _held[0] == null:
		_hold(book(&"base"))
	for i in SLOTS:
		var b: Book = _held[i]
		if b != null:
			m.set_shader_parameter(PAGE_U[i], b.tex)


## The book `id`. null = no such book. Only its table is read here; the picture itself comes when it gets a
## place (_hold) and goes when it loses it, so eighteen jobs in the codex do not mean eighteen pictures.
static func book(id: StringName) -> Book:
	if _books.has(id):
		return _books[id]
	var b: Book = null
	var path := "res://assets/fx/%s.png" % id
	var map := "res://src/fx/%s.gd" % id
	if ResourceLoader.exists(path) and ResourceLoader.exists(map):
		b = Book.new()
		b.id = id
		b.path = path
		var script: GDScript = load(map)
		var arts: Dictionary = script.get_script_constant_map()["ART"]
		for k: StringName in arts:
			var row: Array = arts[k]
			var a := Art.new()
			a.book = b
			a.frames = row[0]
			a.hands = row[1]
			a.at = PackedFloat32Array(row[2] as Array)
			b.arts[k] = a
	_books[id] = b
	return b


## Loads these books NOW (a job is taken, a run begins), so that no first blow has to wait for its picture.
static func warm(ids: Array[StringName]) -> void:
	for id in ids:
		var b := book(id)
		if b != null:
			if b.slot < 0:
				_hold(b)
			_tick += 1
			b.used = _tick


## These books are not needed any more: they are the first to give up their places.
static func rest(ids: Array[StringName]) -> void:
	for id in ids:
		var b := book(id)
		if b != null and b.slot > 0:
			b.used = 0


## The drawings `name` of a book. null = it has none of that name.
static func art(id: StringName, name: StringName) -> Art:
	var b := book(id)
	return b.arts.get(name) if b != null else null


## The job's own version if it has one, else the shared one.
static func own(job: StringName, name: StringName) -> Art:
	var a := art(job, name) if job != &"" else null
	return a if a != null else art(&"base", name)


## Gives a book a place among the held pictures (the shared one always has slot 0).
static func _hold(b: Book) -> void:
	var s := 0
	if b.id != &"base":
		s = 1
		for i in range(1, SLOTS):
			var h: Book = _held[i]
			if h == null:
				s = i
				break
			if h.used < (_held[s] as Book).used:
				s = i
		var old: Book = _held[s]
		if old != null:
			old.slot = -1
			old.tex = null
	if b.tex == null:
		b.tex = load(b.path)
	_held[s] = b
	b.slot = s
	b.used = _tick
	for m in _mats:
		m.set_shader_parameter(PAGE_U[s], b.tex)


## The game is closing: the pictures are let go before the renderer goes (see G).
static func let_go() -> void:
	for m in _mats:
		for u in PAGE_U:
			m.set_shader_parameter(u, null)
	for b: Book in _books.values():
		if b != null:
			b.tex = null


static func _slot(a: Art) -> float:
	var b := a.book
	if b.slot < 0:
		_hold(b)
	_tick += 1
	b.used = _tick
	return UVB + 2.0 * float(b.slot)


static func _col(col: Color) -> void:
	_c[0] = col
	_c[1] = col
	_c[2] = col
	_c[3] = col


## A picture on the spot `pos`. ax = where its right goes, ay = where its down goes; their length is the
## radius (so squash = a shorter ay, a mirrored drawing = -ay).
static func stamp(ci: CanvasItem, a: Art, frame: int, hand: int, pos: Vector2, ax: Vector2, ay: Vector2, col: Color, mode: int = PLAIN) -> void:
	if a == null:
		return
	var k := (posmod(hand, a.hands) * a.frames + clampi(frame, 0, a.frames - 1)) * 8
	var at := a.at
	var su := _slot(a)
	var sv := 2.0 * float(mode)
	var u0 := su + at[k]
	var v0 := sv + at[k + 1]
	var u1 := su + at[k + 2]
	var v1 := sv + at[k + 3]
	var l := pos + ax * at[k + 4]
	var r := pos + ax * at[k + 6]
	var t := ay * at[k + 5]
	var b := ay * at[k + 7]
	_p[0] = l + t
	_p[1] = r + t
	_p[2] = r + b
	_p[3] = l + b
	_uv[0] = Vector2(u0, v0)
	_uv[1] = Vector2(u1, v0)
	_uv[2] = Vector2(u1, v1)
	_uv[3] = Vector2(u0, v1)
	_col(col)
	ci.draw_primitive(_p, _c, _uv)


## The same, turned to `dir` and `r` in radius: the everyday call. flip mirrors it across its way.
static func put(ci: CanvasItem, a: Art, frame: int, hand: int, pos: Vector2, dir: Vector2, r: float, col: Color, mode: int = PLAIN, squash: float = 1.0, flip: bool = false) -> void:
	var ay := Vector2(-dir.y, dir.x) * (-r if flip else r)
	stamp(ci, a, frame, hand, pos, Vector2(dir.x * r, dir.y * r * squash), Vector2(ay.x, ay.y * squash), col, mode)


static var _su := 0.0
static var _sv := 0.0
static var _u0 := 0.0
static var _u1 := 0.0
static var _v0 := 0.0
static var _v1 := 0.0
static var _a := Vector2.ZERO
static var _b := Vector2.ZERO
static var _k := 0.0


static func _open(a: Art, frame: int, hand: int, col: Color, mode: int) -> void:
	var k := (posmod(hand, a.hands) * a.frames + clampi(frame, 0, a.frames - 1)) * 8
	_su = _slot(a)
	_sv = 2.0 * float(mode)
	_u0 = _su + a.at[k]
	_v0 = _sv + a.at[k + 1]
	_u1 = _su + a.at[k + 2]
	_v1 = _sv + a.at[k + 3]
	_col(col)


## One station of a stroke: `l` / `r` = its left and right edge there, `t` = how far along (0..1).
static func _to(ci: CanvasItem, l: Vector2, r: Vector2, t: float, first: bool) -> void:
	if not first:
		_p[0] = _a
		_p[1] = l
		_p[2] = r
		_p[3] = _b
		var ua := lerpf(_u0, _u1, _k)
		var ub := lerpf(_u0, _u1, t)
		_uv[0] = Vector2(ua, _v0)
		_uv[1] = Vector2(ub, _v0)
		_uv[2] = Vector2(ub, _v1)
		_uv[3] = Vector2(ua, _v1)
		ci.draw_primitive(_p, _c, _uv)
	_a = l
	_b = r
	_k = t


## A straight stroke from `p0` (its tail) to `p1` (its head), `w` wide over all.
static func line(ci: CanvasItem, a: Art, frame: int, hand: int, p0: Vector2, p1: Vector2, w: float, col: Color, mode: int = PLAIN) -> void:
	var d := p1 - p0
	var l := d.length()
	if a == null or l < 0.5:
		return
	var n := Vector2(d.y, -d.x) / l * w * 0.5
	_open(a, frame, hand, col, mode)
	_to(ci, p0 + n, p0 - n, 0.0, true)
	_to(ci, p1 + n, p1 - n, 1.0, false)


## A stroke along the points, oldest (tail) first. `from` 0..1 = how much of its tail is already gone.
static func lay(ci: CanvasItem, a: Art, frame: int, hand: int, pts: PackedVector2Array, w: float, col: Color, mode: int = PLAIN, from: float = 0.0) -> void:
	var n := pts.size()
	if a == null or n < 2:
		return
	var start := clampf(from, 0.0, 0.95) * float(n - 1)
	var i0 := int(start)
	_open(a, frame, hand, col, mode)
	var len := 0.0
	var q := pts[i0].lerp(pts[i0 + 1], start - float(i0))
	var last := q
	for i in range(i0 + 1, n):
		len += last.distance_to(pts[i])
		last = pts[i]
	if len < 1.0:
		return
	var run := 0.0
	last = q
	var first := true
	for i in range(i0, n):
		var p := q if i == i0 else pts[i]
		var tg: Vector2
		if i == i0:
			tg = pts[i0 + 1] - q
		elif i == n - 1:
			tg = p - last
		else:
			tg = (pts[i + 1] - p).normalized() + (p - last).normalized()
		run += last.distance_to(p)
		if tg.length_squared() < 0.0001:
			continue
		tg = tg.normalized()
		var nr := Vector2(tg.y, -tg.x) * w * 0.5
		_to(ci, p + nr, p - nr, run / len, first)
		first = false
		last = p


## A stroke round `c`: its tail at a0, its head at a1 (radians), `r` = the radius of its middle line. The
## outer edge of the drawing lies outward whichever way it runs. sq < 1 lays the circle down.
static func arc(ci: CanvasItem, a: Art, frame: int, hand: int, c: Vector2, r: float, a0: float, a1: float, w: float, col: Color, sq: float = 1.0, mode: int = PLAIN) -> void:
	var span := absf(a1 - a0)
	if a == null or span < 0.03 or r < 1.0:
		return
	var segs := clampi(int(span * (r + w) / 13.0), 3, 26)
	_open(a, frame, hand, col, mode)
	var h := w * 0.5
	for i in segs + 1:
		var t := float(i) / float(segs)
		var ang := lerpf(a0, a1, t)
		var dv := Vector2(cos(ang), sin(ang) * sq)
		_to(ci, c + dv * (r + h), c + dv * maxf(r - h, 0.0), t, i == 0)
