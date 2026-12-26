class_name CardArt
## The small pictures on the augment cards (and wherever the UI shows a pick): one clean drawing per
## stat, per prism and per inherited trait, the hero's own figure for a job and for an awakening.
##
## THE HAND. Every picture is a few closed contours and strokes drawn the way the game's figures are:
## one dark outline of even weight with round ends, smooth slightly organic curves, flat fills —
## white for the main form, a light grey and a mid grey for secondary forms, the job's ONE accent on
## the part that carries the idea. No gradients, no hatching, no glow.
##
## HOW. A picture is authored once in a 100 x 100 box (x, y in -50 .. 50, y down) from control points:
## a contour is a closed Catmull-Rom curve through them (corners listed in `sharp` stay hard), and is
## triangulated once. paint() then only walks cached arrays — nothing is allocated per frame.
##
## API
##   CardArt.draw(ci, rect, card, selected, t, accent)   the picture of a card dictionary (see Deck), centred in rect
##   CardArt.paint(ci, id, at, size, accent, rot, lw)    one picture by id: &"stat:atk", &"prism:twin",
##                                                       &"legacy:ninja:mark", &"tier1", &"tier2", &"generic"
##   CardArt.id_of(card) -> StringName                   which picture a card gets (&"" = it shows a figure)
##   CardArt.has(id) -> bool
##   CardArt.warm()                                      build all of them now (once, while the app starts)
##   CardArt.figure(ci, job_id, at, s, t, awakened)      the hero idling in that job's hat and weapon (cached job)
##   CardArt.accent_of(job_id) -> Color                  the job's one accent

# colour roles of a layer (resolved when it is painted, so the accent can be the job's)
enum { NO = -1, INK, WHT, PAL, MID, ACC, ACP, GLD }

const PER := 6                       # samples per control segment
const ACCENTS: Dictionary = {&"chain": Pal.CHAIN, &"ninja": Pal.NINJA, &"pirate": Pal.PIRATE, &"mage": Pal.MAGE,
	&"knight": Pal.KNIGHT, &"archer": Pal.ARCHER, &"axe": Pal.AXE, &"medic": Pal.MEDIC, &"hacker": Pal.HACKER,
	&"driver": Pal.DRIVER, &"batter": Pal.BATTER, &"cook": Pal.COOK,
	&"boxer": Pal.BOXER, &"fireman": Pal.FIREMAN, &"fisher": Pal.FISHER, &"carp": Pal.CARP, &"magic": Pal.MAGIC,
	&"tamer": Pal.TAMER}
## A card with no picture of its own borrows the picture of the build it feeds (Deck's "build"), so a
## new card is never a blank: it reads as "one of the 치명 cards" until its own picture is drawn.
const BUILD_ART: Dictionary = {
	"평타": &"stat:aspd", "치명": &"stat:crit", "스킬": &"stat:skill", "특성": &"stat:proc",
	"강적": &"stat:hunt", "생존": &"stat:hp", "기동": &"stat:move",
}


class Pic:
	var pts: Array[PackedVector2Array] = []
	var tris: Array[PackedInt32Array] = []
	var fills := PackedInt32Array()
	var lines := PackedInt32Array()
	var ws := PackedFloat32Array()
	var shut := PackedByteArray()
	var toys: Array = []                    # drawings of the book "toys" put on top: [art, frame, hand, at, ax, ay, mode, its own colour or clear]
	var brush: Dictionary = {}           # layer -> [Brush.Art, frame, hand, at, ax, ay] or [Art, frame, hand, points, width]: see _b, _bl


class Fig:
	var job: Job = null
	var pose := Rig.new_pose()
	var j := Rig.Joints.new()


static var _pics: Dictionary = {}          # StringName -> Pic
static var _built: bool = false
static var _cur: Pic = null
static var _m := Transform2D.IDENTITY
static var _figs: Dictionary = {}          # "ninja" / "ninja+" -> Fig


# === public ===========================================================================================

## Build every picture now (the app calls it once while it starts, so that the first hand of cards opens
## without a hitch).
static func warm() -> void:
	_ensure()


static func has(id: StringName) -> bool:
	_ensure()
	return _pics.has(id)


## Which picture a card gets. &"" for a card that shows the hero's figure (a job, an awakening).
static func id_of(card: Dictionary) -> StringName:
	_ensure()
	var kind := String(card.get("kind", ""))
	var id := &""
	match kind:
		"stat":
			id = StringName("stat:%s" % String(card.get("stat_id", "")))
		"prism":
			id = StringName("prism:%s" % String(card.get("prism_id", "")))
		"legacy", "trait":
			id = StringName(String(card.get("id", "")))
		"job", "awaken":
			return &""
	if not _pics.has(id) and String(card.get("id", "")) != "":
		# picks recorded by the Director keep the card's id ("stat:atk:1"): cut the tier off
		var parts := String(card.get("id", "")).split(":")
		if parts.size() >= 2:
			id = StringName("%s:%s" % [parts[0], parts[1]])
	if _pics.has(id):
		return id
	var by_build: StringName = BUILD_ART.get(String(card.get("build", "")), &"")
	return by_build if _pics.has(by_build) else &"generic"


## A job's one accent. A job outside the table says its own with `var accent: Color` on its script
## (the same rule the fight reads: Player.job_accent).
static func accent_of(job_id: StringName) -> Color:
	if ACCENTS.has(job_id):
		return ACCENTS[job_id]
	var job := JobDB.proto(job_id)
	var own: Variant = job.get(&"accent") if job != null else null
	if own is Color:
		var c: Color = own
		return c
	return Pal.DARK


## The picture of a card, centred in `r` (a square reads best).
static func draw(ci: CanvasItem, r: Rect2, card: Dictionary, _selected: bool = false, t: float = 0.0, accent: Color = Pal.DARK) -> void:
	var kind := String(card.get("kind", ""))
	var job_id: StringName = card.get("job_id", &"")
	var side := minf(r.size.x, r.size.y)
	if (kind == "job" or kind == "awaken") and job_id != &"" and JobDB.exists(job_id):
		var s := side / 150.0
		figure(ci, job_id, Vector2(r.get_center().x - 4.0 * s, r.end.y - side * 0.12), s, t, kind == "awaken")
		return
	if (kind == "legacy" or kind == "trait") and job_id != &"":
		accent = accent_of(job_id)
	paint(ci, id_of(card), r.get_center(), side * 0.86, accent)


## One picture. `at` = its centre, `size` = the side of its box in canvas px, `lw` = line weight in
## canvas px (default: scaled with the size, 2.5 .. 5).
static func paint(ci: CanvasItem, id: StringName, at: Vector2, size: float, accent: Color = Pal.DARK, rot: float = 0.0, lw: float = -1.0) -> void:
	_ensure()
	var pic: Pic = _pics.get(id)
	if pic == null:
		pic = _pics[&"generic"]
	var s := size / 100.0
	if s <= 0.001:
		return
	var w := (lw if lw > 0.0 else clampf(size * 0.03, 2.5, 5.0)) / s
	ci.draw_set_transform(at, rot, Vector2(s, s))
	for i in pic.pts.size():
		if pic.brush.has(i):
			var b: Array = pic.brush[i]
			if b.size() == 5:
				Brush.lay(ci, b[0], b[1], b[2], b[3], b[4], accent)
			else:
				Brush.stamp(ci, b[0], b[1], b[2], b[3], b[4], b[5], accent)
			continue
		var pts := pic.pts[i]
		var f := pic.fills[i]
		if f != NO:
			var col := _role(f, accent)
			var idx := pic.tris[i]
			var k := 0
			var n := idx.size()
			while k + 2 < n:
				Ink.tri(ci, pts[idx[k]], pts[idx[k + 1]], pts[idx[k + 2]], col)
				k += 3
		var l := pic.lines[i]
		if l != NO:
			if pic.shut[i] != 0:
				Ink.loop(ci, pts, w * pic.ws[i], _role(l, accent))
			else:
				Ink.path(ci, pts, w * pic.ws[i], _role(l, accent))
	for t: Array in pic.toys:
		Brush.stamp(ci, t[0], t[1], t[2], t[3], t[4], t[5], t[7] if t[7].a > 0.0 else (Pal.LIGHT if t[6] == Brush.GOLD else accent), t[6])
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The hero idling in a job's hat and weapon, feet at `at`, `s` = scale (1 = the size he has in the
## fight at zoom 1). Drawn through the rig and the job's own draw hooks, so it is the game's figure.
static func figure(ci: CanvasItem, job_id: StringName, at: Vector2, s: float, t: float = 0.0, awakened: bool = false, facing: float = 1.0) -> void:
	var f := fig_of(job_id, awakened)
	if f == null:
		return
	Rig.idle(f.pose, f.job.stance, t)
	Rig.solve(f.pose, f.j)
	UiKit.figure(ci, f.job, f.j, at, s, facing)


## The cached job instance (and its pose buffers) the figure of `job_id` is drawn with.
static func fig_of(job_id: StringName, awakened: bool = false) -> Fig:
	# A job whose awakening is a choice (Job.awaken_forms) is shown in the form the hero took, and in
	# its first form where nobody has chosen (the codex).
	var form := &""
	if awakened and G.player != null and is_instance_valid(G.player) and G.player.job != null and G.player.job.id == job_id:
		form = G.player.job.awaken_form
	var key := String(job_id) + ("+" + String(form) if awakened else "")
	if _figs.has(key):
		return _figs[key]
	var f: Fig = null
	if JobDB.exists(job_id):
		var job := JobDB.create(job_id)
		if job != null:
			f = Fig.new()
			f.job = job
			if awakened:
				if form == &"":
					var forms := job.awaken_forms()
					if not forms.is_empty():
						form = StringName(String(forms[0].get("id", "")))    # nobody chose: the first form
				if form != &"":
					job.set_awaken_form(form)
				wake(job)
			Rig.copy(f.pose, job.stance)
			Rig.solve(f.pose, f.j)
	_figs[key] = f
	return f


## Put a job instance that nobody plays into its awakened LOOK (for a picture: no stats, no effects).
static func wake(job: Job) -> void:
	job.awakened = true
	for prop: StringName in [&"_look_awake"]:
		if prop in job:
			job.set(prop, true)
	if &"_look" in job and typeof(job.get(&"_look")) == TYPE_FLOAT:
		job.set(&"_look", 1.0)


static func _role(r: int, accent: Color) -> Color:
	match r:
		WHT: return Pal.LIGHT
		PAL: return Pal.TRACK
		MID: return Pal.COURT_MID
		ACC: return accent
		ACP: return Pal.tint(accent, 0.22)
		GLD: return Pal.GOLD
	return Pal.DARK


# === the builder =======================================================================================

static func _ensure() -> void:
	if _built:
		return
	_built = true
	_build_stats()
	_build_toys()
	_build_prisms()
	_build_legacies()
	_build_traits()
	for scr in JobDB.art_scripts():          # jobs that bring their own pictures
		scr.call(&"cards")
	_build_marks()
	_cur = null


static func _begin(id: StringName) -> void:
	_cur = Pic.new()
	_pics[id] = _cur
	_m = Transform2D.IDENTITY


## A plaything as it lies in the round (book "toys", tools/fx/toys_cards.py), `r` = its page's radius, turned by
## `deg`. It lies on top of everything drawn with the lines of this file. GOLD ones are a coin's.
static func _toy(name: StringName, frame: int, hand: int, x: float, y: float, r: float, deg: float = 0.0, mode: int = Brush.PLAIN, mirrored: bool = false, col: Color = Color(0, 0, 0, 0)) -> void:
	var a := deg_to_rad(deg)
	_cur.toys.append([Brush.art(&"toys", name), frame, hand, Vector2(x, y), Vector2.RIGHT.rotated(a) * (-r if mirrored else r), Vector2.DOWN.rotated(a) * r, mode, col])


## Everything added from here on is turned by `deg`, scaled by `sc` and moved to (ox, oy).
static func _t(deg: float = 0.0, sc: float = 1.0, ox: float = 0.0, oy: float = 0.0) -> void:
	_m = Transform2D(deg_to_rad(deg), Vector2(sc, sc), 0.0, Vector2(ox, oy))


static func _pv(xy: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var i := 0
	while i + 1 < xy.size():
		out.append(Vector2(float(xy[i]), float(xy[i + 1])))
		i += 2
	return out


static func _add(src: PackedVector2Array, fill_role: int, line_role: int, w: float, closed: bool) -> void:
	var q := PackedVector2Array()
	q.resize(src.size())
	for i in src.size():
		q[i] = _m * src[i]
	var idx := PackedInt32Array()
	if fill_role != NO and closed and q.size() >= 3:
		idx = Geometry2D.triangulate_polygon(q)
		if idx.is_empty():
			for i in range(1, q.size() - 1):
				idx.append(0)
				idx.append(i)
				idx.append(i + 1)
	_cur.pts.append(q)
	_cur.tris.append(idx)
	_cur.fills.append(fill_role if closed else NO)
	_cur.lines.append(line_role)
	_cur.ws.append(w)
	_cur.shut.append(1 if closed else 0)


## A drawing of the brush books (tools/fx), so that the card shows the very thing the fight does: its spot at
## (x, y), `r` = its radius 1, turned by `deg`; flip mirrors it, sq presses it flat.
static func _b(book: StringName, art: StringName, frame: int, hand: int, x: float, y: float, r: float, deg: float = 0.0, flip: bool = false, sq: float = 1.0) -> void:
	var a := Brush.art(book, art)
	if a == null:
		return
	var ax := _m.basis_xform(Vector2.from_angle(deg_to_rad(deg)) * (-r if flip else r))
	var ay := _m.basis_xform(Vector2.from_angle(deg_to_rad(deg) + PI * 0.5) * r * sq)
	_cur.brush[_cur.pts.size()] = [a, frame, hand, _m * Vector2(x, y), ax, ay]
	_add(PackedVector2Array(), NO, NO, 0.0, false)


## A stroke of the brush books along a smooth way through the points, tail first, `w` wide.
static func _bl(book: StringName, art: StringName, frame: int, hand: int, xy: Array, w: float, closed: bool = false) -> void:
	var a := Brush.art(book, art)
	if a == null:
		return
	_cur.brush[_cur.pts.size()] = [a, frame, hand, _m * _spline(_pv(xy), closed, []), w]
	_add(PackedVector2Array(), NO, NO, 0.0, false)


## Catmull-Rom through the control points; a point listed in `sharp` is a hard corner.
static func _spline(c: PackedVector2Array, closed: bool, sharp: Array) -> PackedVector2Array:
	var n := c.size()
	var out := PackedVector2Array()
	var segs := n if closed else n - 1
	for i in segs:
		var i2 := (i + 1) % n
		var p1 := c[i]
		var p2 := c[i2]
		var p0 := c[(i - 1 + n) % n] if (closed or i > 0) else p1
		var p3 := c[(i + 2) % n] if (closed or i + 2 < n) else p2
		if i in sharp:
			p0 = p1
		if i2 in sharp:
			p3 = p2
		for k in PER:
			var u := float(k) / float(PER)
			var u2 := u * u
			var u3 := u2 * u
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u3))
	if not closed:
		out.append(c[n - 1])
	return out


## A closed smooth contour.
static func _s(xy: Array, fill_role: int, sharp: Array = [], line_role: int = INK, w: float = 1.0) -> void:
	_add(_spline(_pv(xy), true, sharp), fill_role, line_role, w, true)


## An open stroke with round ends.
static func _l(xy: Array, sharp: Array = [], line_role: int = INK, w: float = 1.0) -> void:
	_add(_spline(_pv(xy), false, sharp), NO, line_role, w, false)


## A round form drawn by hand: a touch egg-shaped, never a compass circle.
static func _oval(cx: float, cy: float, rx: float, ry: float, fill_role: int, line_role: int = INK, w: float = 1.0) -> void:
	var out := PackedVector2Array()
	var n := maxi(10, int((rx + ry) * 0.9))
	for i in n:
		var a := TAU * float(i) / float(n)
		var k := 1.0 + 0.045 * sin(a * 2.0 + 0.7) + 0.03 * cos(a - 0.4)
		out.append(Vector2(cx + cos(a) * rx * k, cy + sin(a) * ry * k))
	_add(out, fill_role, line_role, w, true)


## Part of a round line (degrees, clockwise on screen).
static func _arc(cx: float, cy: float, rx: float, ry: float, a0: float, a1: float, line_role: int = INK, w: float = 1.0) -> void:
	var out := PackedVector2Array()
	var n := maxi(5, int(absf(a1 - a0) * (rx + ry) * 0.5 / 240.0))
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / float(n)))
		out.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	_add(out, NO, line_role, w, false)


## A slash: a crescent between two angles, thickest a little past its middle, pointed at both ends.
static func _cres(cx: float, cy: float, r: float, a0: float, a1: float, thick: float, fill_role: int, line_role: int = INK, w: float = 1.0) -> void:
	var out := PackedVector2Array()
	var n := maxi(8, int(absf(a1 - a0) * r / 300.0))
	for i in n + 1:
		var u := float(i) / float(n)
		var a := deg_to_rad(lerpf(a0, a1, u))
		var th := thick * pow(sin(PI * pow(u, 0.85)), 0.8)
		out.append(Vector2(cx + cos(a) * (r + th * 0.4), cy + sin(a) * (r + th * 0.4)))
	for i in range(n - 1, 0, -1):
		var u2 := float(i) / float(n)
		var a2 := deg_to_rad(lerpf(a0, a1, u2))
		var th2 := thick * pow(sin(PI * pow(u2, 0.85)), 0.8)
		out.append(Vector2(cx + cos(a2) * (r - th2 * 0.6), cy + sin(a2) * (r - th2 * 0.6)))
	_add(out, fill_role, line_role, w, true)


## A leaf: a tapered form from one point to another, `width` at its belly, its spine bowed by `bend`.
static func _leaf(x0: float, y0: float, x1: float, y1: float, width: float, bend: float, fill_role: int, line_role: int = INK, w: float = 1.0) -> void:
	var p0 := Vector2(x0, y0)
	var p1 := Vector2(x1, y1)
	var d := p1 - p0
	var nrm := Vector2(-d.y, d.x).normalized()
	var out := PackedVector2Array()
	var n := maxi(8, int(d.length() / 6.0))
	out.append(p0)
	for i in range(1, n):
		var u := float(i) / float(n)
		out.append(p0 + d * u + nrm * (bend * sin(PI * u) + width * 0.5 * pow(sin(PI * u), 0.7)))
	out.append(p1)
	for i in range(n - 1, 0, -1):
		var u2 := float(i) / float(n)
		out.append(p0 + d * u2 + nrm * (bend * sin(PI * u2) - width * 0.5 * pow(sin(PI * u2), 0.7)))
	_add(out, fill_role, line_role, w, true)


static func _hash(i: int, seed: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(seed) * 78.233) * 43758.5453, 1.0)


## A comic burst: uneven points, hard at the tips, scooped between them.
static func _burst(cx: float, cy: float, r_out: float, r_in: float, n: int, fill_role: int, seed: int = 1, line_role: int = INK) -> void:
	var xy: Array = []
	var sharp: Array = []
	for i in n * 2:
		var a := TAU * (float(i) + (_hash(i, seed) - 0.5) * 0.45) / float(n * 2) - PI * 0.5
		var rr := r_out * (0.8 + 0.28 * _hash(i, seed + 7)) if (i & 1) == 0 else r_in * (0.88 + 0.24 * _hash(i, seed + 3))
		if (i & 1) == 0:
			sharp.append(i)
		xy.append(cx + cos(a) * rr)
		xy.append(cy + sin(a) * rr)
	_s(xy, fill_role, sharp, line_role)


## A puff of smoke: round bumps of uneven size.
static func _puff(cx: float, cy: float, r: float, n: int, fill_role: int, seed: int = 1) -> void:
	var xy: Array = []
	var sharp: Array = []
	for i in n * 2:
		var a := TAU * float(i) / float(n * 2) + 0.3
		var rr := r * (0.98 + 0.16 * _hash(i, seed)) if (i & 1) == 0 else r * 0.76
		if (i & 1) == 1:
			sharp.append(i)
		xy.append(cx + cos(a) * rr)
		xy.append(cy + sin(a) * rr * 0.94)
	_s(xy, fill_role, sharp)


## A four-point glint, taller than wide.
static func _glint(cx: float, cy: float, r: float, fill_role: int, line_role: int = INK) -> void:
	var k := r * 0.2
	var rx := r * 0.74
	_s([cx, cy - r, cx + k, cy - k, cx + rx, cy, cx + k, cy + k, cx, cy + r, cx - k, cy + k, cx - rx, cy, cx - k, cy - k],
		fill_role, [0, 2, 4, 6], line_role)


# --- parts used by more than one picture ---------------------------------------------------------------

static func _sword(deg: float, sc: float, ox: float, oy: float) -> void:
	_t(deg, sc, ox, oy)
	_s([0, -44, 6.5, -30, 7.2, -6, 6, 12, 0, 13.5, -6, 12, -7.2, -6, -6.5, -30], WHT, [0])
	_l([0, -31, 0.5, -12, 0, 3], [], INK, 0.55)
	_s([-18, 10, -9, 13, 0, 12, 9, 13, 18, 10, 19.5, 16, 9, 19.5, 0, 18.5, -9, 19.5, -19.5, 16], PAL)
	_s([-3.6, 19, 3.6, 19, 3.2, 33, -3.2, 33], MID, [0, 1, 2, 3])
	_oval(0, 37.5, 5.4, 5.0, WHT)
	_t()


const HEART: Array = [0, 36, 14, 22, 31, 2, 30, -20, 15, -31, 0, -19, -14, -31, -30, -21, -32, 1, -15, 22]
const SHIELD: Array = [-30, -30, 0, -36, 30, -30, 31, -2, 21, 23, 0, 40, -21, 23, -31, -2]
const BOLT: Array = [10, -44, -18, 2, -3, 3, -12, 44, 19, -9, 4, -9, 20, -42]
const DROP: Array = [0, -40, 15, -12, 24, 10, 14, 31, 0, 36, -14, 31, -24, 10, -15, -12]
const GEM: Array = [-21, -31, 21, -31, 39, -8, 0, 38, -39, -8]


static func _heart(deg: float, sc: float, ox: float, oy: float, fill_role: int) -> void:
	_t(deg, sc, ox, oy)
	_s(HEART, fill_role, [0, 5])
	_t()


static func _bolt(deg: float, sc: float, ox: float, oy: float, fill_role: int, line_role: int = INK) -> void:
	_t(deg, sc, ox, oy)
	_s(BOLT, fill_role, [0, 1, 2, 3, 4, 5, 6], line_role)
	_t()


## One link of the chain as the fight draws it: a drawn oval ring, its long side along the chain
## (`deg` = the chain's direction there).
static func _link(x: float, y: float, deg: float, sc: float = 1.0) -> void:
	_t(deg, sc, x, y)
	_oval(0, 0, 7.4, 5.0, WHT)
	_t()


## The chain's weight as the fight draws it: a small iron bell, solid, with one paper glint — narrow
## where the chain holds it, round and heavy at the far end (`deg` = the way the chain runs into it).
static func _weight(x: float, y: float, deg: float, sc: float = 1.0) -> void:
	_t(deg, sc, x, y)
	_s([-11.6, 0, -9.7, -5.3, -1, -8.6, 7.4, -9.1, 11.8, -4.8, 12.4, 1.1, 9.7, 8, 1.9, 9.3, -8, 6.3], INK)
	_l([-1, -4.4, 4, -4.9, 7.4, -2.5], [], WHT, 0.6)
	_t()


## One of them: the slime of the first rounds as the fight draws it, feet on y = 20 at scale 1.
static func _foe(x: float, y: float, sc: float = 1.0, fill_role: int = WHT, out_cold: bool = false) -> void:
	_t(0.0, sc, x, y)
	_s([-20, 19, -17.5, 5, -12, -9, 0, -13.5, 10, -10.5, 16, 3, 20.5, 19, 0, 21], fill_role, [0, 6])
	if out_cold:
		for ex: float in [-4.0, 8.0]:
			_l([ex - 3.2, 0.8, ex + 3.2, 7.2], [], INK, 0.8)
			_l([ex + 3.2, 0.8, ex - 3.2, 7.2], [], INK, 0.8)
	else:
		_oval(0, 3, 2.7, 3.3, INK, NO)
		_oval(10, 3, 2.7, 3.3, INK, NO)
		_l([-13, 8, -11, 0, -7, -5], [], INK, 0.55)
	_t()


## The hero, bare: head, body, arms and legs in single strokes, standing on y = 28 at scale 1.
static func _man(x: float, y: float, sc: float = 1.0) -> void:
	_t(0.0, sc, x, y)
	_l([0, -9, 0.6, 2, 0, 10], [], INK, 1.15)
	_l([-11, 8, -5, -1, 0, -5, 6, -1, 11, 7], [], INK, 1.0)
	_l([-8, 28, -4, 18, 0, 10, 5, 18, 8, 28], [2], INK, 1.1)
	_oval(0, -18, 8.6, 8.6, WHT)
	_t()


## A straight arrow head at (x, y), pointing along `deg`.
static func _tip(x: float, y: float, deg: float, sc: float, role: int, line_role: int = INK) -> void:
	_t(deg, sc, x, y)
	_s([13, 0, -7, -10, -3, 0, -7, 10], role, [0, 1, 2, 3], line_role, 0.8)
	_t()


## The archer's arrow, `len` long, its middle at (x, y), flying along `deg`.
static func _shaft(x: float, y: float, deg: float, len: float, sc: float = 1.0, role: int = ACC) -> void:
	var h := len * 0.5
	_t(deg, sc, x, y)
	_l([-h, 0, h - 8.0, 0], [], INK, 1.25)
	_s([-h - 4.0, -7.5, -h + 9.0, -7.0, -h + 13.0, 0, -h, 0], role, [0, 1, 2, 3], INK, 0.7)
	_s([-h - 4.0, 7.5, -h + 9.0, 7.0, -h + 13.0, 0, -h, 0], role, [0, 1, 2, 3], INK, 0.7)
	_s([h + 5.0, 0, h - 11.0, -8.5, -11.0 + h + 4.0, 0, h - 11.0, 8.5], WHT, [0, 1, 2, 3], INK, 0.9)
	_t()


## The archer's bow, drawn towards `deg`, its grip at (x, y).
static func _bow(x: float, y: float, deg: float, sc: float = 1.0, pull: float = 0.0) -> void:
	_t(deg, sc, x, y)
	_l([-13, -35, -13.0 - pull, 0, -13, 35], [1], INK, 0.55)
	_s([-15, -38, -4, -30, 5, -14, 6, 0, 5, 14, -4, 30, -15, 38, -9, 27, -1.5, 13, -1, 0, -1.5, -13, -9, -27], WHT, [0, 6], INK, 0.9)
	_s([-2.5, -7.5, 7.5, -7.5, 7.5, 7.5, -2.5, 7.5], ACC, [0, 1, 2, 3], INK, 0.8)
	_t()


static func _shield(sc: float, x: float, y: float, dot: bool = true) -> void:
	_t(0.0, sc, x, y)
	_s(SHIELD, WHT, [0, 2, 5], NO)
	_s([-30, -30, 0, -36, 0, 40, -21, 23, -31, -2], PAL, [0, 1, 2], NO)
	_s(SHIELD, NO, [0, 2, 5])
	if dot:
		_oval(0, -4, 6.5, 6.5, ACC)
	_t()


## The scroll that stands for the skill (stat:skill), small: two rolled ends and the seal.
static func _scroll(x: float, y: float, sc: float, deg: float = -9.0, seal: bool = true) -> void:
	_t(deg, sc, x, y)
	_s([-23, -27, 0, -29, 23, -27, 24, 0, 23, 27, 0, 29, -23, 27, -24, 0], WHT, [0, 2, 4, 6])
	_s([-29, -36, 0, -38, 29, -36, 32.5, -31, 29, -26, 0, -27.5, -29, -26, -32.5, -31], PAL)
	_s([-29, 26, 0, 27.5, 29, 26, 32.5, 31, 29, 36, 0, 38, -29, 36, -32.5, 31], PAL)
	_l([-12, -13, 0, -14, 12, -13], [], INK, 0.6)
	_l([-12, -2, -4, -3, 5, -2], [], INK, 0.6)
	if seal:
		_oval(6, 13, 7.5, 7.5, ACC)
	_t()


static func _drop(x: float, y: float, sc: float, role: int = ACC) -> void:
	_t(0.0, sc, x, y)
	_s(DROP, role, [0])
	_t()


## A walking boot seen from the side, its sole on y = 28 at scale 1.
static func _boot(x: float, y: float, sc: float, deg: float = 0.0) -> void:
	_t(deg, sc, x, y)
	_s([-20, -40, -2, -41.5, 12, -40, 12, -14, 15, -3, 30, 3, 36, 12, 36, 21, 8, 22, -21, 21, -20, -4], WHT, [0, 2, 7, 9])
	_s([-22, 21, 8, 22, 37, 21, 37, 28, 8, 29, -22, 28], INK, [0, 2, 3, 5])
	_l([-19.5, -30, -4, -31, 12, -30], [], INK, 0.6)
	_t()


## A throwing star with a hole in its middle.
static func _star(x: float, y: float, r: float, deg: float, role: int) -> void:
	_t(deg, r / 36.0, x, y)
	_s([0, -36, 8, -8, 36, 0, 8, 8, 0, 36, -8, 8, -36, 0, -8, -8], role, [0, 2, 4, 6])
	_oval(0, 0, 5.5, 5.5, PAL)
	_t()


## A five-pointed star.
static func _five(x: float, y: float, r: float, deg: float) -> void:
	_t(deg, r / 10.0, x, y)
	_s([0, -10, 2.9, -3.8, 9.5, -3.1, 4.6, 1.5, 5.9, 8.1, 0, 4.8, -5.9, 8.1, -4.6, 1.5, -9.5, -3.1, -2.9, -3.8],
		ACC, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], INK, 0.85)
	_t()


## A short straight blade with a wrapped grip (the ninja's), its middle at (x, y), pointing up at 0.
static func _blade(x: float, y: float, deg: float, sc: float, role: int) -> void:
	_t(deg, sc, x, y)
	_s([-4.5, 12, -5, -30, 1, -43, 5, -34, 4.5, 12], role, [0, 1, 2, 4])
	_s([-10, 11, 10, 11, 10, 16, -10, 16], INK, [0, 1, 2, 3], INK, 0.6)
	_s([-3.8, 16, 3.8, 16, 3.8, 38, -3.8, 38], MID, [0, 1, 2, 3])
	_t()


# --- stats ---------------------------------------------------------------------------------------------

static func _build_stats() -> void:
	# 강격 — attack: a sword, and the sparks of its blow
	_begin(&"stat:atk")
	_sword(38.0, 1.0, -8.0, 8.0)
	_l([26, -35, 31, -43], [], ACC, 1.15)
	_l([30, -25, 40, -27], [], ACC, 1.15)
	_l([17, -37, 15, -46], [], ACC, 1.15)

	# 신속 — attack speed: a wing
	_begin(&"stat:aspd")
	_leaf(-30, 18, 36, -34, 17, -9, ACC)
	_leaf(-28, 22, 40, -10, 16, -7, WHT)
	_leaf(-24, 26, 32, 12, 14, -5, WHT)
	_s([-36, 14, -26, 10, -18, 20, -22, 32, -34, 30], PAL)

	# 예리 — crit: a glint
	_begin(&"stat:crit")
	_glint(-6, 4, 40, WHT)
	_glint(27, -26, 15, ACC)
	_oval(-30, -30, 3.2, 3.2, INK, NO)

	# 비전 — skill damage: the scroll of the secret art
	_begin(&"stat:skill")
	_t(-9.0)
	_s([-23, -27, 0, -29, 23, -27, 24, 0, 23, 27, 0, 29, -23, 27, -24, 0], WHT, [0, 2, 4, 6])
	_s([-29, -36, 0, -38, 29, -36, 32.5, -31, 29, -26, 0, -27.5, -29, -26, -32.5, -31], PAL)
	_s([-29, 26, 0, 27.5, 29, 26, 32.5, 31, 29, 36, 0, 38, -29, 36, -32.5, 31], PAL)
	_l([-13, -15, 0, -16, 13, -15], [], INK, 0.6)
	_l([-13, -6, -2, -7, 8, -6], [], INK, 0.6)
	_l([-13, 3, -5, 2.4, 2, 3], [], INK, 0.6)
	_oval(10, 14, 6.4, 6.4, ACC)
	_t()

	# 여파 — trait / prism damage: the echo of a hit
	_begin(&"stat:proc")
	_burst(0, 0, 15, 7, 6, ACC, 4)
	_arc(0, 0, 25, 24, 205, 325)
	_arc(0, 0, 25, 24, 25, 150)
	_arc(0, 0, 40, 38, -55, 35)
	_arc(0, 0, 40, 38, 125, 225)

	# 사냥 — against elites and bosses: the crown
	_begin(&"stat:hunt")
	_t(-8.0, 1.0, 0.0, 2.0)
	_s([-30, 24, -35, -14, -17, 5, 0, -28, 17, 5, 35, -14, 30, 24, 0, 27], WHT, [0, 1, 3, 5, 6])
	_l([-31, 13, 0, 16.5, 31, 13], [], INK, 0.7)
	_oval(-35, -18, 4.6, 4.6, WHT)
	_oval(35, -18, 4.6, 4.6, WHT)
	_oval(0, -33, 5.4, 5.4, ACC)
	_t()

	# 파동 — area: the swing reaches further
	_begin(&"stat:wave")
	_cres(-36, 36, 24, -96, 6, 10, WHT)
	_cres(-36, 36, 45, -93, 3, 11, WHT)
	_cres(-36, 36, 67, -89, -1, 12, ACC)

	# 강골 — max HP: a heart
	_begin(&"stat:hp")
	_heart(0.0, 1.0, -3.0, 3.0, WHT)
	_l([-25, -13, -21, -21, -13, -23], [], INK, 0.6)
	_l([22, -31, 38, -31], [], ACC, 1.6)
	_l([30, -39, 30, -23], [], ACC, 1.6)

	# 철갑 — defence: a shield
	_begin(&"stat:def")
	_s(SHIELD, WHT, [0, 2, 5], NO)
	_s([-30, -30, 0, -36, 0, 40, -21, 23, -31, -2], PAL, [0, 1, 2], NO)
	_s(SHIELD, NO, [0, 2, 5])
	_l([0, -36, 0.6, 0, 0, 40], [], INK, 0.6)
	_oval(0, -4, 6, 6, ACC)

	# 흡혈 — heal on kill: a drop, and what it gives back
	_begin(&"stat:ls")
	_t(0.0, 1.0, -7.0, 0.0)
	_s(DROP, WHT, [0])
	_l([-13, 8, -12, 18, -6, 25], [], INK, 0.6)
	_t()
	_heart(0.0, 0.4, 26.0, 20.0, ACC)

	# 질풍 — move speed: the wind
	_begin(&"stat:move")
	_l([-40, -16, -14, -17, 10, -16, 24, -20, 27, -30, 19, -36, 11, -31, 14, -24], [], INK, 1.15)
	_l([-32, 3, -4, 2, 22, 3, 36, 9, 37, 20, 28, 25, 21, 19, 25, 12], [], INK, 1.15)
	_l([-40, 21, -22, 20, -6, 21, 2, 26, 0, 33, -6, 33], [], ACC, 1.15)

	# 순환 — a kill winds the skill back
	_begin(&"stat:chain")
	_turn(0, 0, 29, 198, 318, INK)
	_turn(0, 0, 29, 18, 138, INK)
	_bolt(6.0, 0.36, 0.0, 0.0, ACC)

	_build_rules()


## The rule cards (Perks.CARDS): each shows WHEN it helps.
static func _build_rules() -> void:
	# 흡혈 — part of the damage comes back: a bite, and what it draws
	_begin(&"stat:leech")
	_s([-34, -30, -12, -35, 0, -31, 12, -35, 34, -30, 30, -14, 12, -12, 0, -10, -12, -12, -30, -14], PAL, [0, 4])
	_s([-25, -14, -8, -12.5, -11, 3, -17.5, 17, -23, 3], WHT, [0, 1, 3])
	_s([25, -14, 8, -12.5, 11, 3, 17.5, 17, 23, 3], WHT, [0, 1, 3])
	_t(0.0, 0.5, 0.0, 23.0)
	_s(DROP, ACC, [0])
	_t()

	# 첫 타격 — against an enemy whose health is still full: a full bar, struck
	_begin(&"stat:opener")
	_s([-41, 4, 0, 3, 41, 4, 41, 29, 0, 30, -41, 29], WHT, [0, 2, 3, 5])
	_s([-34, 11, 0, 10.4, 34, 11, 34, 22, 0, 22.6, -34, 22], ACC, [0, 2, 3, 5], NO)
	_burst(14, -12, 25, 11, 7, WHT, 3)

	# 버티기 — standing still: a boot planted on the ground
	_begin(&"stat:stand")
	_s([-20, -40, -2, -41.5, 12, -40, 12, -14, 15, -3, 30, 3, 36, 12, 36, 21, 8, 22, -21, 21, -20, -4], WHT, [0, 2, 7, 9])
	_s([-22, 21, 8, 22, 37, 21, 37, 28, 8, 29, -22, 28], INK, [0, 2, 3, 5])
	_l([-19.5, -30, -4, -31, 12, -30], [], INK, 0.6)
	_l([14, -5, 5, -1.5], [], INK, 0.6)
	_l([17, -0.5, 9, 4.5], [], INK, 0.6)
	_l([-42, 38, -10, 37.5, 42, 38], [], ACC, 1.25)

	# 되갚기 — the blow that came in goes back out
	_begin(&"stat:revenge")
	_l([38, -22, 8, -23, -18, -20, -31, -4, -20, 13, 2, 17, 20, 16], [], INK, 1.5)
	_s([42, 16, 20, 29, 20, 3], ACC, [0, 1, 2])
	_burst(-27, -5, 15, 7, 6, ACC, 4)

	# 스킬 흡혈 — the skill gives health back
	_begin(&"stat:leech_skill")
	_scroll(-9, -5, 0.86, -9.0, false)
	_drop(20, 19, 0.52)

	# 위급할 때 흡혈 — a heart that has run low
	_begin(&"stat:leech_low")
	_t(0.0, 0.9, -5.0, 6.0)
	_s(HEART, WHT, [0, 5], NO)
	_s([-22, 13, -10, 10, 3, 13, 22, 11, 13, 23, 0, 36, -14, 23], ACC, [0, 3, 5], NO)
	_l([-22, 13, -10, 10, 3, 13, 22, 11], [], INK, 0.6)
	_s(HEART, NO, [0, 5])
	_t()
	_drop(30, -27, 0.36)

	# 보스 흡혈 — what the big ones lose
	_begin(&"stat:leech_big")
	_t(-6.0, 0.86, -3.0, -11.0)
	_s([-30, 24, -35, -14, -17, 5, 0, -28, 17, 5, 35, -14, 30, 24, 0, 27], WHT, [0, 1, 3, 5, 6])
	_l([-31, 13, 0, 16.5, 31, 13], [], INK, 0.7)
	_oval(-35, -18, 4.6, 4.6, WHT)
	_oval(35, -18, 4.6, 4.6, WHT)
	_oval(0, -33, 5.4, 5.4, WHT)
	_t()
	_drop(0, 28, 0.42)

	# 바짝 붙기 — toe to toe
	_begin(&"stat:near")
	_man(-22, 9, 1.12)
	_foe(20, 18, 1.08)
	_l([-3, -14, 3, -24], [], ACC, 1.15)
	_l([5, -8, 15, -16], [], ACC, 1.15)
	_l([-9, -20, -9, -31], [], ACC, 1.15)

	# 거리 두기 — the gap between them
	_begin(&"stat:far")
	_man(-36, 2, 0.95)
	_foe(35, 14, 0.74)
	_l([-10, 10, 8, 10], [], ACC, 1.2)
	_tip(10, 10, 0.0, 0.8, ACC, ACC)
	_tip(-12, 10, 180.0, 0.8, ACC, ACC)

	# 달리며 치기 — on the move
	_begin(&"stat:run")
	_boot(9, 0, 0.92, 16.0)
	_l([-44, -18, -22, -18], [], ACC, 1.2)
	_l([-38, 0, -18, 0], [], ACC, 1.2)
	_l([-44, 18, -24, 18], [], ACC, 1.2)

	# 제자리 공격 — planted, and swinging faster
	_begin(&"stat:still")
	_man(-19, 5, 1.12)
	_l([-42, 38, -20, 37.5, 4, 38], [], INK, 1.25)
	_cres(-16, 4, 26, -58, 48, 9, WHT)
	_cres(-16, 4, 40, -52, 44, 9, WHT)
	_cres(-16, 4, 54, -46, 40, 10, ACC)

	# 약해진 적 — half its health is gone
	_begin(&"stat:weak")
	_foe(-3, 13, 1.35)
	_s([-36, -33, 0, -34, 28, -33, 28, -18, 0, -17.5, -36, -18], WHT, [0, 2, 3, 5])
	_s([-31.5, -29, -17, -29.4, -7, -29, -7, -22, -17, -21.6, -31.5, -22], ACC, [0, 2, 3, 5], NO)
	_glint(33, 0, 13, ACC)

	# 몰아 잡기 — a crowd
	_begin(&"stat:bunch")
	_foe(-17, -11, 0.72, PAL)
	_foe(17, -11, 0.72, PAL)
	_foe(-1, 9, 0.9)
	_arc(0, 3, 43, 40, 198, 252, ACC, 1.3)
	_arc(0, 3, 43, 40, 288, 342, ACC, 1.3)
	_arc(0, 3, 43, 40, 20, 70, ACC, 1.3)
	_arc(0, 3, 43, 40, 110, 160, ACC, 1.3)

	# 마무리 — the last ones standing
	_begin(&"stat:last")
	_foe(-31, 21, 0.56, PAL, true)
	_foe(31, 21, 0.56, PAL, true)
	_foe(0, 9, 1.15)
	_l([0, -44, 0, -30], [], ACC, 2.0)
	_tip(0, -26, 90.0, 1.05, ACC, ACC)

	# 먼저 때리기 — it is about to strike
	_begin(&"stat:windup")
	_foe(-9, 12, 1.32)
	_s([19, -44, 28, -45, 37, -44, 32.5, -17, 28, -15, 23.5, -17], ACC, [0, 2])
	_oval(28, -4, 5.4, 5.4, ACC)

	# 특성 이어 치기 — hit by the trait, open to the next blow
	_begin(&"stat:mark")
	_foe(-1, 2, 0.98)
	_arc(0, 4, 36, 35, 0, 360, ACC, 1.1)
	_l([0, -44, 0, -25], [], ACC, 1.3)
	_l([0, 33, 0, 47], [], ACC, 1.3)
	_l([-45, 4, -28, 4], [], ACC, 1.3)
	_l([28, 4, 45, 4], [], ACC, 1.3)

	# 숨 고르기 — two seconds of rest, then the blow
	_begin(&"stat:rest")
	_t(0.0, 0.96, -2.0, 0.0)
	_s([-22, -34, 22, -34, 19, -17, 4, 0, 19, 17, 22, 34, -22, 34, -19, 17, -4, 0, -19, -17], WHT, [0, 1, 5, 6])
	_s([-13, -16, 0, -14, 13, -16, 2.5, -3, -2.5, -3], ACC, [0, 2], NO)
	_s([-17, 32, -10, 22, 0, 18, 10, 22, 17, 32], ACC, [0, 4], NO)
	_s([-28, -42, 0, -43, 28, -42, 28, -34, 0, -33, -28, -34], PAL, [0, 2, 3, 5])
	_s([-28, 34, 0, 33, 28, 34, 28, 42, 0, 43, -28, 42], PAL, [0, 2, 3, 5])
	_t()

	# 다섯 번째 평타 — four, and the fifth
	_begin(&"stat:fifth")
	for i in 4:
		var tx := -25.0 + 16.0 * float(i)
		_l([tx + 1.5, -30, tx - 0.5, 0, tx + 0.5, 31], [], INK, 1.7)
	_l([-41, 22, 0, 1, 41, -23], [], ACC, 2.4)

	# 안 맞고 때리기 — hit after hit, higher and higher
	_begin(&"stat:streak")
	_burst(-29, 25, 12, 6, 6, WHT, 4)
	_burst(-5, 7, 16, 8, 6, WHT, 2)
	_burst(24, -18, 22, 11, 7, ACC, 6)

	# 스킬 뒤 평타 — the swing that follows the skill
	_begin(&"stat:after")
	_scroll(-16, -3, 0.72, -9.0, false)
	_cres(-14, 4, 42, -56, 58, 15, ACC)

	# 오래 싸우기 — the round's clock
	_begin(&"stat:long")
	_oval(-2, 5, 33, 33, WHT)
	_s([-2, 5, -2, -23, 13, -18, 23, -6, 26, 8], ACC, [0, 1, 4], NO)
	_l([-2, -23, -2, 5, 26, 8], [1], INK, 0.9)
	_oval(-2, 5, 33, 33, NO)
	_s([-8, -42, 4, -42, 4, -33, -8, -33], PAL, [0, 1, 2, 3])
	_l([27, -26, 33, -32], [], INK, 1.3)

	# 치명타 덤 — the crit, and a little on top
	_begin(&"stat:extra")
	_glint(-9, -2, 39, WHT)
	_burst(24, 23, 18, 9, 6, ACC, 5)

	# 시작 보호막 — covered from the first moment
	_begin(&"stat:shell")
	_oval(0, 0, 40, 40, ACP, NO)
	_man(0, 0, 1.0)
	_arc(0, 0, 40, 40, 0, 360, ACC, 1.3)
	_arc(0, 0, 32, 32, 200, 245, INK, 0.7)

	# 원거리 방어 — it sticks in the shield
	_begin(&"stat:shots")
	_shield(0.92, 9, 2, false)
	_shaft(-13, -4, 14.0, 46, 0.92)

	# 큰 공격 방어 — the heavy blow
	_begin(&"stat:heavy")
	_shield(0.76, 0, 17, false)
	_burst(0, -20, 26, 16, 9, MID, 3)
	_l([-6, -27, -9, -21, -7, -16], [], WHT, 0.7)
	_l([-39, -12, -31, -3], [], ACC, 1.3)
	_l([39, -14, 31, -4], [], ACC, 1.3)
	_l([-42, 8, -32, 10], [], ACC, 1.3)
	_l([42, 6, 32, 9], [], ACC, 1.3)

	# 스킬 방어 — behind the skill
	_begin(&"stat:cover")
	_scroll(-13, -8, 0.8, -9.0, false)
	_shield(0.6, 17, 14)

	# 밀어내기 — further away
	_begin(&"stat:push")
	_foe(22, 4, 1.05)
	_arc(24, 6, 34, 32, 142, 218, INK, 0.9)
	_l([-45, 7, -26, 7], [], ACC, 2.2)
	_tip(-22, 7, 0.0, 1.05, ACC, ACC)

	# 적중 충전 — every hit winds the skill back
	_begin(&"stat:recast")
	_scroll(0, 0, 0.5, -9.0)
	_turn(0, 0, 37, 285, 510, ACC)
	_oval(-27, -29, 4.6, 4.6, INK, NO)
	_oval(-38, -14, 4.6, 4.6, INK, NO)
	_oval(-13, -39, 4.6, 4.6, INK, NO)

	# 잡고 달리기 — one down, and off
	_begin(&"stat:killrun")
	_foe(-21, 15, 0.98, PAL, true)
	_boot(20, -8, 0.68, 14.0)
	_l([-16, -20, -2, -20], [], ACC, 1.2)
	_l([-22, -32, -2, -32], [], ACC, 1.2)

	# 발목 잡기 — slow as a snail
	_begin(&"stat:slow")
	_s([-40, 28, -30, 22, -8, 23, 14, 18, 22, 2, 24, -12, 32, -17, 40, -10, 38, 6, 32, 20, 20, 30, -10, 31], WHT, [0])
	_l([29, -16, 26, -30], [], INK, 0.9)
	_l([36, -15, 39, -28], [], INK, 0.9)
	_oval(26, -31, 2.8, 2.8, INK, NO)
	_oval(39.5, -30, 2.8, 2.8, INK, NO)
	_oval(-7, 1, 24, 23, ACC)
	_l([-6, 12, -16, 6, -16, -6, -5, -11, 6, -4, 4, 6, -5, 4], [], WHT, 1.3)

	# 덜 밀리기 — held by an anchor
	_begin(&"stat:steady")
	_l([0, -20, 0, 34], [], INK, 2.3)
	_l([-17, -12, 17, -12], [], INK, 2.0)
	_l([-31, 8, -26, 25, -12, 35, 0, 38, 12, 35, 26, 25, 31, 8], [], INK, 2.3)
	_tip(-32, 7, -100.0, 0.82, INK)
	_tip(32, 7, -80.0, 0.82, INK)
	_oval(0, -30, 9.5, 9.5, ACC)
	_oval(0, -30, 3.6, 3.6, WHT, INK, 0.7)

	# 외톨이 잡기 — nobody else in the light
	_begin(&"stat:lone")
	_s([-9, -31, 9, -31, 37, 32, 0, 38, -37, 32], ACP, [0, 1, 2, 4], NO)
	_l([-9, -30, -37, 32], [], INK, 0.7)
	_l([9, -30, 37, 32], [], INK, 0.7)
	_s([-13, -43, 13, -43, 12, -30, 0, -28, -12, -30], ACC, [0, 1, 2, 4])
	_foe(-1, 14, 0.98)

	# 원거리 적 잡기 — the sling is cut through
	_begin(&"stat:ranged")
	_t(-7.0, 1.0, -3.0, 2.0)
	_s([-29, -37, -21, -39, -12, -13, 0, -4, 12, -13, 21, -39, 29, -37, 21, -7, 6, 8, 6, 40, -6, 40, -6, 8, -21, -7], PAL, [0, 1, 5, 6, 9, 10])
	_l([-25, -33, -8, -22, 0, -20, 8, -22, 25, -33], [], INK, 0.7)
	_oval(0, -23, 7.5, 7.0, WHT)
	_t()
	_leaf(-43, 28, 43, -10, 13, 5, ACC)

	# 벽에 몰아 치기 — its back to the bricks
	_begin(&"stat:wall")
	_s([20, -42, 42, -42, 42, 40, 20, 40], PAL, [0, 1, 2, 3])
	for i in 4:
		var wy := -26.0 + 16.5 * float(i)
		_l([20, wy, 42, wy], [], INK, 0.65)
		var wx := 34.0 if (i & 1) == 0 else 27.0
		_l([wx, wy - 15.0, wx, wy], [], INK, 0.65)
	_foe(0, 18, 0.98)
	_l([-44, 14, -31, 14], [], ACC, 2.0)
	_tip(-28, 14, 0.0, 0.95, ACC, ACC)

	# 평타 뒤 스킬 — the swing first, then the skill
	_begin(&"stat:combo")
	_cres(-56, 10, 34, -58, 50, 13, ACC)
	_scroll(15, 1, 0.8, 8.0)
	_l([-12, -28, -5, -34], [], INK, 1.0)
	_l([-14, 34, -8, 41], [], INK, 1.0)

	# 스킬 뒤 특성 — what follows from the skill rings louder
	_begin(&"stat:follow")
	_scroll(-21, 7, 0.62, -9.0)
	_arc(-21, 7, 40, 40, -62, 34, INK, 1.0)
	_arc(-21, 7, 52, 52, -58, 30, ACC, 1.5)
	_arc(-21, 7, 64, 64, -54, 26, ACC, 2.0)

	# 새 적에게 특성 — it has only just come out of its egg
	_begin(&"stat:fresh")
	_foe(-4, 0, 1.02)
	_s([-31, 6, -21, 13, -12, 5, -3, 13, 7, 5, 15, 13, 25, 6, 23, 26, 11, 38, -3, 41, -17, 38, -29, 26], WHT, [0, 1, 2, 3, 4, 5, 6])
	_burst(26, -27, 15, 7, 6, ACC, 4)
	_arc(26, -27, 23, 22, 110, 190, INK, 0.9)

	# 피하고 때리기 — out of the marked spot, and at them
	_begin(&"stat:dodge")
	_oval(-18, 31, 25, 10, PAL)
	_l([-20, 28, -27, 6, -21, -18, -4, -28], [], ACC, 1.7)
	_tip(-1, -29, -8.0, 0.9, ACC, ACC)
	_man(15, 9, 0.95)
	_burst(36, -12, 12, 6, 6, ACC, 4)

	# 달리다 멈추기 — stop
	_begin(&"stat:halt")
	_l([13, 14, 13, 43], [], INK, 1.9)
	_s([1.5, -38, 24.5, -38, 41, -21.5, 41, 1.5, 24.5, 18, 1.5, 18, -15, 1.5, -15, -21.5], ACC, [0, 1, 2, 3, 4, 5, 6, 7])
	_s([-5, -15, 31, -15, 31, -5, -5, -5], WHT, [0, 1, 2, 3], INK, 0.7)
	_l([-44, -21, -25, -21], [], INK, 1.2)
	_l([-38, -3, -25, -3], [], INK, 1.2)
	_l([-44, 15, -17, 15], [], INK, 1.2)

	# 스킬 아껴 두기 — rolled up, and kept behind the shield's rim
	_begin(&"stat:hold")
	_shield(1.02, 0, -1, false)
	_t(-12.0, 1.0, 0.0, -2.0)
	_s([-37, -9, 0, -10, 37, -9, 39, 0, 37, 9, 0, 10, -37, 9, -39, 0], WHT, [0, 2, 4, 6])
	_oval(37, 0, 4.6, 9.2, PAL)
	_s([-6.5, -11, 6.5, -11, 6.5, 11, -6.5, 11], ACC, [0, 1, 2, 3])
	_t()

	# 둘러싸여 버티기 — one of him, three of them
	_begin(&"stat:crowd")
	_foe(-29, 7, 0.68)
	_foe(24, 7, 0.68)
	_shield(0.68, -1, -10)
	_foe(-3, 28, 0.72)

	# 맞은 뒤 막기 — a plaster on the shield
	_begin(&"stat:brace")
	_shield(1.0, 0, 0, false)
	_t(-38.0, 1.0, 0.0, -2.0)
	_s([-27, -9, 0, -9.4, 27, -9, 32, 0, 27, 9, 0, 9.4, -27, 9, -32, 0], ACC)
	_s([-9, -9.2, 9, -9.2, 9, 9.2, -9, 9.2], WHT, [0, 1, 2, 3], INK, 0.7)
	for q: Vector2 in [Vector2(-3.5, -3.5), Vector2(3.5, -3.5), Vector2(-3.5, 3.5), Vector2(3.5, 3.5)]:
		_oval(q.x, q.y, 1.3, 1.3, INK, NO)
	_t()

	# 한 대 덜 아프게 — into a cushion
	_begin(&"stat:rare")
	_s([-40, 0, -34, -6, -14, 1, 0, 10, 14, 1, 34, -6, 40, 0, 36, 19, 41, 37, 34, 41, 0, 37, -34, 41, -41, 37, -36, 19], WHT)
	_l([-29, 28, -20, 24, -13, 25], [], INK, 0.6)
	_l([29, 28, 20, 24, 13, 25], [], INK, 0.6)
	_burst(0, -15, 24, 13, 8, ACC, 3)

	# 급히 피하기 — a hare, out of the marked spot in one leap
	_begin(&"stat:escape")
	_oval(-12, 32, 30, 9.5, PAL)
	_t(-20.0, 1.0, 2.0, -4.0)
	_leaf(17, -14, -10, -35, 10, 3, WHT)
	_leaf(20, -14, 1, -42, 10, 3, ACC)
	_s([-31, 6, -23, -9, -4, -13, 12, -8, 15, 4, 4, 13, -16, 15, -29, 14], WHT)
	_l([-26, 13, -39, 23, -45, 22], [], INK, 1.5)
	_l([10, 9, 24, 19, 31, 17], [], INK, 1.5)
	_oval(-33, 3, 5.6, 5.6, WHT)
	_oval(23, -9, 11.5, 9.5, WHT)
	_oval(27, -11, 2.0, 2.3, INK, NO)
	_t()

	# 스킬 바로 쓰기 — a finger on the button
	_begin(&"stat:prompt")
	_s([-31, 25, 0, 21, 31, 25, 34, 40, 0, 42, -34, 40], PAL, [0, 2, 3, 5])
	_s([-20, 25, -17, 13, 0, 9, 17, 13, 20, 25, 0, 29], ACC, [0, 4])
	_s([-13, -39, 14, -43, 27, -33, 28, -19, 19, -11, 6, -11, 4.5, 8, -2, 13, -8.5, 8, -9, -11, -17, -20, -20, -31], WHT, [5, 9])
	_l([6, -11, 5.5, -21], [], INK, 0.65)
	_l([15, -11.5, 14.5, -20], [], INK, 0.65)
	_l([-9, -11, -10, -19, -3, -25], [], INK, 0.65)
	_l([-31, 8, -38, 1], [], ACC, 1.3)
	_l([31, 8, 38, 1], [], ACC, 1.3)


## The playthings (PerksToys): the very drawings one meets in the round.
static func _build_toys() -> void:
	# 바나나 껍질
	_begin(&"stat:slip")
	_l([-40, 34, -12, 39, 18, 38, 42, 33], [], PAL, 1.8)
	_toy(&"peel", 2, 0, 0, 16, 28, 0.0, Brush.PLAIN, false, PerksToys.BANANA)

	# 물풍선
	_begin(&"stat:splash")
	_toy(&"drip", 1, 0, -26, 6, 15, 58)
	_toy(&"bal", 0, 0, 7, -2, 37, -32)

	# 눈덩이
	_begin(&"stat:snow")
	_l([-43, 36, -20, 39, 20, 38, 43, 35], [], PAL, 1.8)
	_l([-44, 6, -34, 5], [], INK, 1.1)
	_l([-47, 20, -33, 19], [], INK, 1.1)
	_toy(&"ball", 0, 0, 6, 2, 35)

	# 동전 줍기
	_begin(&"stat:coins")
	_toy(&"coin", 1, 0, -21, 21, 18, -14, Brush.GOLD)
	_toy(&"coin", 0, 0, 12, -7, 29, 8, Brush.GOLD)

	# 가위바위보
	_begin(&"stat:rps")
	_toy(&"hand", 0, 0, -28, 14, 23, -20)
	_toy(&"hand", 2, 0, 29, 14, 23, 20)
	_toy(&"hand", 1, 0, 0, -2, 28)

	# 허수아비
	_begin(&"stat:scare")
	_l([-26, 43, 0, 46, 26, 43], [], PAL, 1.8)
	_toy(&"crow", 0, 0, 0, 43, 66)

	# 종이비행기
	_begin(&"stat:plane")
	_l([-43, 33, -36, 34], [], INK, 1.1)
	_l([-27, 32, -19, 28], [], INK, 1.1)
	_l([-13, 24, -8, 19], [], INK, 1.1)
	_toy(&"plane", 0, 0, 5, -5, 37, -24)

	# 아슬아슬
	_begin(&"stat:close")
	_toy(&"face", 0, 0, -9, 11, 31)

	# 풍선
	_begin(&"stat:balloon")
	_l([-9, 24, -17, 31, -8, 38, -19, 47], [], INK, 1.4)
	_toy(&"air", 0, 0, 0, -8, 34, 14)

	# 용수철 신발
	_begin(&"stat:spring")
	_l([-34, 43, -12, 46, 14, 46, 36, 43], [], PAL, 1.8)
	_toy(&"tread", 2, 0, -2, 2, 13)
	_toy(&"goods", 0, 0, 2, -15, 29, -8)

	# 별 줍기
	_begin(&"stat:star")
	_l([31, -46, 24, -34], [], INK, 1.2)
	_l([44, -36, 34, -21], [], INK, 1.2)
	_l([18, -47, 14, -39], [], INK, 1.2)
	_toy(&"star", 0, 0, -5, 7, 33, -10, Brush.GOLD)

	# 딱밤
	_begin(&"stat:flick")
	_toy(&"flick", 2, 0, -5, 6, 29, -10)
	_l([32, -10, 39, -18], [], INK, 1.5)
	_l([36, 1, 46, 0], [], INK, 1.5)
	_l([32, 12, 40, 20], [], INK, 1.5)

	# 돌멩이 줍기
	_begin(&"stat:pebble")
	_l([-45, 32, -41, 16], [], INK, 1.3)
	_l([-37, 3, -30, -8], [], INK, 1.3)
	_l([-20, -17, -9, -20], [], INK, 1.3)
	_l([-32, 42, -6, 44, 22, 42], [], PAL, 1.8)
	_toy(&"stone", 0, 0, 16, 5, 27, 12)

	# 깜짝 상자
	_begin(&"stat:giftbox")
	_l([-34, 38, -10, 42, 14, 42, 38, 38], [], PAL, 1.8)
	_toy(&"box", 1, 0, 0, 38, 36, -4)

	# 엄살 — on one leg, his foot in his hands
	_begin(&"stat:ouch")
	_l([-22, 46, 0, 48, 20, 46], [], PAL, 1.8)
	_l([-2, -4, 2, 6, 1, 17], [], INK, 1.5)
	_l([1, 17, -4, 28, -3, 37, -4, 43, 4, 43], [4], INK, 1.5)
	_l([1, 17, 13, 9, 22, 6, 17, 17, 12, 25, 19, 28], [2, 4], INK, 1.5)
	_l([-1, 0, 8, 9, 15, 24], [], INK, 1.3)
	_l([-1, 0, -9, 10, 2, 21, 12, 26], [], INK, 1.3)
	_l([-2, -31, -14, -27, -16, -16, -8, -6, 4, -6, 11, -15, 8, -27, -2, -31], [], INK, 1.5)
	_l([-10, -20, -4, -23], [], INK, 0.9)       # (brows up in the middle: he wails, he is not cross)
	_l([7, -20, 1, -23], [], INK, 0.9)
	_s([-5, -13, -1, -18, 3, -13, -1, -10], INK, [], INK, 0.6)
	_toy(&"tears", 0, 0, -2, -20, 22)

	# 하나 둘 셋
	_begin(&"stat:three")
	_toy(&"tally", 0, 0, -30, 11, 21)
	_toy(&"tally", 1, 0, -14, 10, 23, 4)
	_toy(&"tally", 2, 1, 15, -3, 42, 6)
	_l([33, -30, 41, -39], [], INK, 1.5)
	_l([36, -10, 46, -13], [], INK, 1.5)
	_l([35, 12, 45, 17], [], INK, 1.5)


## A round arrow: part of a ring with a head at its end.
static func _turn(cx: float, cy: float, r: float, a0: float, a1: float, role: int) -> void:
	_arc(cx, cy, r, r * 0.96, a0, a1, role, 1.2)
	var a := deg_to_rad(a1)
	var at := Vector2(cx + cos(a) * r, cy + sin(a) * r * 0.96)
	var d := Vector2(-sin(a), cos(a))
	var nrm := Vector2(cos(a), sin(a))
	var tip := at + d * 13.0
	var b0 := at + nrm * 10.0 - d * 2.0
	var b1 := at - nrm * 10.0 - d * 2.0
	_s([tip.x, tip.y, b0.x, b0.y, b1.x, b1.y], role, [0, 1, 2], role, 0.6)


# --- prisms --------------------------------------------------------------------------------------------

static func _build_prisms() -> void:
	# 쌍격 — the blow lands twice
	_begin(&"prism:twin")
	_t(-18.0)
	_cres(-12, 22, 40, -150, -30, 17, WHT)
	_cres(6, 34, 40, -150, -30, 17, ACC)
	_t()

	# 과부하 — skills come back sooner and hit harder
	_begin(&"prism:overload")
	_oval(-2, 2, 31, 31, PAL)
	_arc(-2, 2, 22, 22, 150, 250, INK, 0.6)
	_bolt(8.0, 0.98, 2.0, 0.0, ACC)

	# 검기 — every third swing throws a wave
	_begin(&"prism:swordwave")
	_cres(-34, 0, 60, -52, 52, 24, WHT)
	_cres(-34, 0, 44, -38, 38, 11, ACC)
	_l([-44, -22, -22, -21], [], INK, 0.9)
	_l([-46, 0, -18, 1], [], INK, 0.9)
	_l([-44, 22, -24, 21], [], INK, 0.9)

	# 뇌정 — lightning on a skill hit
	_begin(&"prism:thunder")
	_bolt(6.0, 0.6, 2.0, 18.0, ACC)
	_s([-34, -8, -31, -24, -15, -27, -7, -39, 13, -37, 20, -25, 34, -21, 37, -6, 22, 0, -20, 1], PAL)
	_l([-18, -14, -12, -19, -4, -19], [], INK, 0.6)

	# 필살 — the fourth blow is the big one
	_begin(&"prism:finisher")
	_burst(0, 28, 23, 11, 7, ACC, 9)
	_sword(180.0, 0.82, 0.0, -9.0)

	# 집중 공격 — one of them is locked on
	_begin(&"prism:focus")
	_foe(-2, 3, 1.05)
	_l([-38, -18, -38, -36, -20, -36], [1], ACC, 1.7)
	_l([20, -36, 38, -36, 38, -18], [1], ACC, 1.7)
	_l([38, 20, 38, 38, 20, 38], [1], ACC, 1.7)
	_l([-20, 38, -38, 38, -38, 20], [1], ACC, 1.7)

	# 섬광 질주 — a streak that cuts
	_begin(&"prism:flash")
	_leaf(-44, 16, 40, -16, 15, -2, WHT)
	_cres(6, 6, 30, -80, 30, 13, ACC)
	_l([-40, -8, -20, -15], [], INK, 0.9)
	_l([-30, 30, -8, 22], [], INK, 0.9)

	# 처형 — the weak fall at once
	_begin(&"prism:execute")
	_t(-28.0, 1.0, 0.0, 0.0)
	_s([-3.4, -36, 3.4, -36, 3.8, 42, -3.8, 42], MID, [0, 1, 2, 3])
	_s([3, -34, 17, -40, 33, -27, 37, -8, 33, 11, 17, 1, 3, -6], WHT, [0, 2, 4, 6])
	_l([27, -21, 30, -8, 27, 5], [], INK, 0.6)
	_t(0.0, 0.3, 30.0, 27.0)
	_s(DROP, ACC, [0])
	_t()

	# 칼날 궤도 — blades circle the hero
	_begin(&"prism:orbit")
	_arc(0, 0, 33, 31, 20, 95, MID, 0.7)
	_arc(0, 0, 33, 31, 140, 215, MID, 0.7)
	_arc(0, 0, 33, 31, 260, 335, MID, 0.7)
	_oval(0, 0, 7.5, 7.5, WHT)
	for i in 3:
		var a := deg_to_rad(-62.0 + 120.0 * float(i))
		_t(rad_to_deg(a) + 96.0, 1.0, cos(a) * 33.0, sin(a) * 31.0)
		_leaf(-15, 0, 15, 0, 10, 2.5, ACC if i == 0 else WHT)
	_t()

	# 다칠수록 세게 — a patched-up heart that hits harder
	_begin(&"prism:laststand")
	_heart(0.0, 0.94, -5.0, 6.0, WHT)
	_t(-34.0, 0.94, -4.0, 6.0)
	_s([-19, -7.5, 0, -8.5, 19, -7.5, 20.5, 0, 19, 7.5, 0, 8.5, -19, 7.5, -20.5, 0], PAL, [0, 2, 4, 6])
	_l([-5, -8, -5, 8], [], INK, 0.55)
	_l([5, -8, 5, 8], [], INK, 0.55)
	_t()
	_burst(29, -27, 19, 9, 7, ACC, 3)

	# 파열 — crits burst outwards
	_begin(&"prism:burst")
	_burst(0, 0, 44, 21, 8, WHT, 2)
	_burst(0, 0, 20, 9, 6, ACC, 5)

	# 광란 — kill after kill, faster and faster
	_begin(&"prism:frenzy")
	_leaf(-32, -32, -12, 38, 13, 6, WHT)
	_leaf(-9, -38, 12, 38, 14, 6, ACC)
	_leaf(14, -32, 34, 34, 13, 6, WHT)

	# 충전 — basic hits charge the skill
	_begin(&"prism:charge")
	_t(-12.0)
	_s([-34, -18, -4, -20, 26, -18, 28, 0, 26, 18, -4, 20, -34, 18, -36, 0], WHT, [0, 2, 4, 6])
	_s([28, -8, 35, -8, 36.5, 0, 35, 8, 28, 8], PAL, [0, 1, 3, 4])
	_s([-29, -13, -8, -14, -6, 0, -8, 14, -29, 13, -30, 0], ACC, [0, 1, 3, 4], NO)
	_t()
	_bolt(-4.0, 0.36, 11.0, -3.0, INK, NO)

	# 결정 방벽 — a crystal shield
	_begin(&"prism:barrier")
	_s([0, -44, 21, -20, 22, 14, 0, 44, -21, 16, -22, -18], WHT, [0, 1, 2, 3, 4, 5], NO)
	_s([0, -44, 21, -20, 22, 14, 0, 44, 2, 10, 1, -20], PAL, [0, 1, 2, 3, 4, 5], NO)
	_s([0, -44, 21, -20, 22, 14, 0, 44, -21, 16, -22, -18], NO, [0, 1, 2, 3, 4, 5])
	_l([0, -44, 1, -20, 2, 10, 0, 44], [1, 2], INK, 0.55)
	_l([-22, -18, 1, -20, 21, -20], [1], INK, 0.55)
	_l([-21, 16, 2, 10, 22, 14], [1], INK, 0.55)
	_arc(0, 0, 40, 44, 150, 210, ACC, 1.3)
	_arc(0, 0, 40, 44, -30, 30, ACC, 1.3)

	# 오뚝이 — the roly-poly toy: knocked over, it stands up again
	_begin(&"prism:undying")
	_t(15.0, 1.0, 1.0, 3.0)
	_s([-28, 14, -23, -3, -12, -11, 12, -11, 23, -3, 28, 14, 18, 32, 0, 37, -18, 32], WHT)
	_s([-27.6, 11, 0, 17, 27.6, 11, 27, 19, 18, 32, 0, 37, -18, 32, -27, 19], ACC, [0, 2])
	_oval(0, -23, 17, 16, WHT)
	_oval(-5, -23, 2.6, 3.2, INK, NO)
	_oval(6, -23, 2.6, 3.2, INK, NO)
	_l([-3.5, -16, 0.5, -14, 4.5, -16], [], INK, 0.7)
	_oval(0, 2, 3.0, 3.0, INK, NO)
	_t()
	_l([-41, 2, -43, 16, -36, 29], [], INK, 1.0)
	_l([-33, 8, -34, 17, -30, 25], [], INK, 1.0)
	_l([39, 14, 38, 24, 31, 34], [], INK, 1.0)

	# 응징 — what hits him is hit back
	_begin(&"prism:retaliate")
	_t(-8.0, 0.78, -12.0, 2.0)
	_s(SHIELD, WHT, [0, 2, 5])
	_l([-16, -14, 0, -17, 16, -14], [], INK, 0.6)
	_t()
	_cres(-12, 2, 40, -38, 38, 10, ACC)
	_cres(-12, 2, 55, -27, 27, 8, ACC)

	# 스킬 한 번 더 — the shadow of the skill casts it again
	_begin(&"prism:encore")
	_t(-9.0, 0.86, 12.0, 8.0)
	_s([-23, -36, 0, -38, 26, -36, 30, -28, 24, 0, 23, 27, 30, 31, 26, 37, 0, 38, -26, 37], ACC, [0, 9])
	_t()
	_scroll(-10, -5, 0.86, -9.0, false)

	# 튕기는 평타 — from one to the next
	_begin(&"prism:bounce")
	_foe(-21, 27, 0.66)
	_foe(23, 27, 0.66)
	_l([-44, -34, -21, 8, 1, -26, 16, -3], [1, 2], ACC, 1.7)
	_tip(18, 0, 57.0, 1.0, ACC, ACC)

	# 작은 새 — it pecks along
	_begin(&"prism:bird")
	_l([-6, 24, -8, 38], [], INK, 0.9)
	_l([7, 24, 7, 38], [], INK, 0.9)
	_s([20, -14, 40, -9, 21, -3], MID, [0, 1, 2])
	_s([-42, 2, -29, 4, -22, -8, -8, -22, 6, -32, 20, -26, 25, -10, 21, 10, 8, 24, -10, 25, -25, 15], WHT, [0])
	_s([-26, 1, -12, -6, 2, -4, 6, 5, -2, 15, -14, 15], ACC, [0])
	_oval(12, -16, 2.9, 3.4, INK, NO)

	# 뿌리내리기 — the longer he stands, the deeper
	_begin(&"prism:roots")
	_man(0, -19, 0.98)
	_l([-34, 10, 0, 9, 34, 10], [], INK, 1.2)
	_l([0, 11, 1, 24, -1, 43], [], ACC, 1.7)
	_l([-1, 15, -12, 21, -17, 35], [], ACC, 1.5)
	_l([1, 15, 13, 21, 17, 35], [], ACC, 1.5)
	_l([-13, 22, -27, 25, -32, 33], [], ACC, 1.2)
	_l([14, 22, 27, 25, 32, 33], [], ACC, 1.2)

	# 볼링 — whoever falls rolls into the rest
	_begin(&"prism:bowling")
	_t(9.0, 1.0, 26.0, -6.0)
	_s([0, -34, 7, -28, 5.5, -16, 11, 2, 9, 24, 0, 26, -9, 24, -11, 2, -5.5, -16, -7, -28], WHT)
	_l([-5.4, -14, 0, -13, 5.4, -14], [], ACC, 1.1)
	_t(-8.0, 1.0, 2.0, -9.0)
	_s([0, -34, 7, -28, 5.5, -16, 11, 2, 9, 24, 0, 26, -9, 24, -11, 2, -5.5, -16, -7, -28], WHT)
	_l([-5.4, -14, 0, -13, 5.4, -14], [], ACC, 1.1)
	_t()
	_oval(-13, 17, 23, 23, ACC)
	_oval(-15, 7, 2.7, 2.7, INK, NO)
	_oval(-6, 9, 2.7, 2.7, INK, NO)
	_oval(-12, 15, 2.7, 2.7, INK, NO)

	# 큰 망치 — it comes down every five seconds
	_begin(&"prism:hammer")
	_t(-38.0, 1.0, 2.0, 2.0)
	_s([-4, -14, 4, -14, 4.6, 44, -4.6, 44], MID, [0, 1, 2, 3])
	_s([-29, -40, 0, -41.5, 29, -40, 30.5, -26, 29, -11, 0, -9.5, -29, -11, -30.5, -26], WHT, [0, 2, 4, 6])
	_s([-29, -40, -18, -40.6, -18, -10.4, -29, -11, -30.5, -26], ACC, [0, 1, 2, 3])
	_t()
	_l([-46, 10, -38, 20], [], ACC, 1.3)
	_l([-31, 22, -31, 34], [], ACC, 1.3)
	_l([-46, 34, -39, 31], [], ACC, 1.3)

	# 시작이 반 — the first seconds off the line
	_begin(&"prism:headstart")
	_l([-18, -42, -18, 40], [], INK, 1.5)
	_s([-16, -40, 0, -43, 16, -36, 38, -39, 36, -22, 38, -5, 18, -2, 0, -9, -16, -6], WHT, [0, 3, 5, 8], NO)
	_s([-16, -40, 0, -43, 11, -38, 11, -5, 0, -9, -16, -6], ACC, [0, 2, 3, 5], NO)
	_s([-16, -40, 0, -43, 16, -36, 38, -39, 36, -22, 38, -5, 18, -2, 0, -9, -16, -6], NO, [0, 3, 5, 8])
	_l([-36, 41, 0, 40.5, 36, 41], [], INK, 1.2)

	# 주먹세례 — out in every direction
	_begin(&"prism:fists")
	_s([-15, 14, 13, 14, 14, 37, -14, 37], PAL, [0, 1, 2, 3])
	_s([-25, -14, 25, -14, 26, 8, 15, 20, -15, 20, -26, 8], WHT)
	for i in 4:
		var fx := -20.0 + 13.2 * float(i)
		_s([fx - 6.4, -18, fx, -25, fx + 6.4, -18, fx + 6.4, -1, fx, 3, fx - 6.4, -1], WHT)
	_s([-27, -1, -14, -4, 4, 0, 12, 6, 7, 13, -8, 12, -23, 13], ACC)
	_l([-36, -22, -45, -28], [], ACC, 1.3)
	_l([-23, -35, -28, -45], [], ACC, 1.3)
	_l([1, -36, 1, -47], [], ACC, 1.3)
	_l([24, -35, 29, -45], [], ACC, 1.3)
	_l([36, -22, 45, -28], [], ACC, 1.3)

	# 도움닫기 — the longer the run, the harder the blow
	_begin(&"prism:runup")
	_s([-46, 36, 38, 12, 40, 37], ACC, [0, 1, 2])
	_l([8, -20, 1, -8, -6, 1], [], INK, 1.15)
	_l([-6, 1, 8, 4, 10, 15], [1], INK, 1.1)
	_l([-6, 1, -12, 11, -26, 9], [1], INK, 1.1)
	_l([5, -15, 16, -8, 25, -14], [1], INK, 1.0)
	_l([5, -15, -9, -18, -15, -8], [1], INK, 1.0)
	_oval(14, -30, 8.6, 8.6, WHT)

	# 별 다섯 개 — five of them bring the skill back
	_begin(&"prism:stars")
	_five(-37, 6, 10.5, -14.0)
	_five(-21, -15, 11.5, -7.0)
	_five(1, -24, 14.0, 0.0)
	_five(23, -15, 11.5, 7.0)
	_five(38, 6, 10.5, 14.0)
	_bolt(6.0, 0.5, 0.0, 18.0, WHT)

	# 고기 한 점 — a bite for every one the skill brings down
	_begin(&"prism:feast")
	_t(-34.0, 1.0, -3.0, 5.0)
	_s([-27, -4, -36, -11, -43, -5, -40, 0, -43, 6, -36, 11, -27, 4, 27, 4, 36, 11, 43, 6, 40, 0, 43, -5, 36, -11, 27, -4], WHT)
	_s([-24, 0, -17, -17, 0, -22, 18, -17, 25, 0, 18, 17, 0, 21, -17, 17], PAL)
	_l([-13, -6, -5, -13, 6, -13], [], INK, 0.7)
	_t()
	_heart(0.0, 0.4, 29.0, 25.0, ACC)

	# 빨대 — what he deals he drinks
	_begin(&"prism:drain")
	_s([-24, -14, 24, -14, 18, 38, 0, 40, -18, 38], WHT, [0, 1, 2, 4], NO)
	_s([-21.8, 4, -8, 1, 6, 6, 21.8, 3, 18, 38, 0, 40, -18, 38], ACC, [0, 3, 4, 6], NO)
	_l([-3, 30, 7, -30, 27, -39], [1], INK, 2.7)
	_l([-3, 30, 7, -30, 27, -39], [1], WHT, 1.0)
	_s([-24, -14, 24, -14, 18, 38, 0, 40, -18, 38], NO, [0, 1, 2, 4])

	# 외상 — half of it is paid later
	_begin(&"prism:tab")
	_t(-5.0, 1.0, -6.0, 0.0)
	_s([-24, -38, 0, -39, 24, -38, 24, 32, 16, 38, 8, 32, 0, 38, -8, 32, -16, 38, -24, 32], WHT, [0, 2, 3, 4, 5, 6, 7, 8, 9])
	_l([-14, -24, 14, -24], [], INK, 0.8)
	_l([-14, -11, 14, -11], [], INK, 0.8)
	_l([-14, 2, 3, 2], [], INK, 0.8)
	_t()
	_oval(23, 21, 17, 17, ACC)
	_l([23, 10, 23, 22, 31, 25], [1], WHT, 1.1)

	# 방패 세 개 — each takes one blow
	_begin(&"prism:guards")
	_shield(0.58, -25, -8, false)
	_shield(0.58, 25, -8, false)
	_shield(0.78, 0, 8)

	# 폭탄 돌리기 — from one hand to the next
	_begin(&"prism:bomb")
	_oval(-7, 12, 27, 27, WHT)
	_arc(-7, 12, 18, 18, 172, 236, INK, 0.7)
	_t(33.0, 1.0, 9.0, -13.0)
	_s([-8, -5, 8, -5, 8, 5, -8, 5], ACC, [0, 1, 2, 3])
	_t()
	_l([12, -18, 17, -32, 29, -29], [], INK, 1.0)
	_burst(34, -28, 13, 5.5, 7, ACC, 4)

	# 부메랑 — it comes back to the hand
	_begin(&"prism:boomerang")
	_t(-14.0, 1.0, 3.0, -1.0)
	_s([-37, 25, -33, 8, -17, -15, 1, -25, 19, -15, 34, 7, 37, 25, 27, 29, 14, 9, 1, -3, -12, 9, -27, 29], WHT)
	_s([-37, 25, -34, 12, -23, 19, -27, 29], ACC, [0, 1, 2, 3])
	_s([37, 25, 34.5, 12, 23, 19, 27, 29], ACC, [0, 1, 2, 3])
	_t()
	_arc(2, 2, 44, 40, 196, 246, ACC, 1.2)
	_arc(2, 2, 44, 40, 16, 66, ACC, 1.2)

	# 주사위 — as many blows as it shows
	_begin(&"prism:dice")
	_s([-32, -17, 1, -33, 34, -18, 1, -3], WHT, [0, 1, 2, 3])
	_s([-32, -17, 1, -3, 1, 38, -30, 21], WHT, [0, 1, 2, 3])
	_s([34, -18, 32, 21, 1, 38, 1, -3], PAL, [0, 1, 2, 3])
	_oval(1, -18, 6.4, 4.0, ACC, NO)
	_oval(-22, 0, 3.4, 4.4, INK, NO)
	_oval(-15.5, 12, 3.4, 4.4, INK, NO)
	_oval(-9, 24, 3.4, 4.4, INK, NO)
	_oval(11, 9, 3.2, 4.4, INK, NO)
	_oval(23, 3, 3.2, 4.4, INK, NO)
	_oval(11, 24, 3.2, 4.4, INK, NO)
	_oval(23, 18, 3.2, 4.4, INK, NO)

	# 돼지 저금통 — fed by every blow, broken by the skill
	_begin(&"prism:piggy")
	_l([-18, 22, -18, 37], [], INK, 1.9)
	_l([13, 22, 13, 37], [], INK, 1.9)
	_l([-34, 6, -43, 0, -40, 10], [], INK, 0.9)
	_s([-35, 5, -29, -10, -11, -17, 9, -17, 24, -11, 33, 3, 34, 14, 22, 25, 1, 30, -21, 27, -33, 17], WHT)
	_s([10, -12, 13, -25, 24, -19, 22, -8], PAL, [1])
	_oval(34, 9, 6.4, 7.6, ACC)
	_oval(19, 3, 2.7, 3.2, INK, NO)
	_l([-13, -10, 0, -11], [], INK, 1.1)
	_oval(-9, -33, 11.5, 11.5, ACC)

	# 그대로 멈춰라 — everybody stands still
	_begin(&"prism:statues")
	_foe(-22, 21, 0.72, PAL)
	_foe(20, 21, 0.72, PAL)
	_s([-16, -42, -5, -42, -5, -9, -16, -9], ACC, [0, 1, 2, 3])
	_s([5, -42, 16, -42, 16, -9, 5, -9], ACC, [0, 1, 2, 3])

	# 박치기 — two heads and a star
	_begin(&"prism:bonk")
	_burst(0, -21, 23, 9, 8, ACC, 6)
	_t(20.0, 1.0, -23.0, 14.0)
	_s([-18, 22, -17, 2, -11, -14, 2, -19, 14, -13, 18, 3, 17, 21, 0, 23], WHT, [0, 6])
	_l([-2, -4, 4, 1, -2, 6], [1], INK, 0.8)
	_l([15, -4, 9, 1, 15, 6], [1], INK, 0.8)
	_t(-20.0, 1.0, 23.0, 14.0)
	_s([-18, 21, -18, 3, -14, -13, -2, -19, 11, -14, 17, 2, 18, 22, 0, 23], WHT, [0, 6])
	_l([-15, -4, -9, 1, -15, 6], [1], INK, 0.8)
	_l([2, -4, -4, 1, 2, 6], [1], INK, 0.8)
	_t()

	# 동그라미 그리기 — a crayon draws a loop round them
	_begin(&"prism:loop")
	_foe(-15, 8, 0.6, WHT)
	_foe(13, 13, 0.6, WHT)
	_foe(1, -12, 0.6, WHT)
	_bl(&"toys", &"chalk", 0, 0, [30, -14, 14, -37, -10, -38, -33, -24], 17.0)
	_bl(&"toys", &"chalk", 0, 1, [-33, -24, -43, -4, -38, 19, -22, 34], 17.0)
	_bl(&"toys", &"chalk", 0, 2, [-22, 34, 0, 40, 22, 36, 37, 20], 17.0)
	_b(&"toys", &"crayon", 0, 0, 33, 19, 24.0, 24.0)

	# 따라쟁이 — a big cheeky face behind him, tongue out
	_begin(&"prism:copycat")
	_s([-33, -6, -29, -30, -9, -41, 14, -39, 32, -24, 36, 1, 28, 25, 8, 37, -14, 35, -29, 19], WHT, [], ACC, 1.5)
	_b(&"toys", &"mock", 0, 0, 0, 0, 38.0)
	_l([-44, -20, -40, -32], [], ACC, 1.0)
	_l([-46, 0, -47, -8], [], ACC, 1.0)

	# 거인 — a foot as big as a house comes down on them
	_begin(&"prism:giant")
	_foe(-29, 24, 0.44, WHT, true)
	_foe(33, 25, 0.40, WHT, true)
	_s([-12, -44, 12, -44, 13, -8, 34, 6, 37, 20, -14, 20, -15, -8], INK, [0, 1, 4, 5])
	_s([-17, -45, 0, -47, 17, -45, 18, -35, 1, -34, -16, -34], WHT, [], INK, 1.2)
	_b(&"toys", &"stomp", 0, 0, 7, 25, 33.0)

	# 오리 가족 — two of them in a line, one still in its egg
	_begin(&"prism:ducks")
	_b(&"toys", &"egg", 2, 0, -31, 33, 27.0)
	_b(&"toys", &"duck", 2, 0, -4, 33, 22.0)
	_b(&"toys", &"duck", 0, 0, 26, 33, 26.0)

	# 우산 — a shot bounces off it
	_begin(&"prism:umbrella")
	_b(&"toys", &"brolly", 0, 0, 19, 24, 38.0, 218.0)
	_b(&"toys", &"wad", 0, 0, -36, 33, 10.0)
	_l([-22, 6, -40, 12, -38, 22], [1], ACC, 1.2)

	# 징검다리 — two on the floor, one lands on a head
	_begin(&"prism:stones")
	_b(&"toys", &"slab", 0, 0, -20, 35, 19.0)
	_b(&"toys", &"notch", 1, 0, -20, 34, 17.0)
	_b(&"toys", &"slab", 1, 1, 24, 30, 19.0)
	_b(&"toys", &"notch", 0, 0, 24, 32, 17.0)
	_foe(4, 6, 0.78, WHT)
	_b(&"toys", &"slab", 1, 0, 4, -20, 27.0, -14.0)
	_b(&"toys", &"notch", 2, 0, 5, -18, 24.0, -14.0)
	_l([-14, -44, -13, -34], [], INK, 1.3)
	_l([2, -47, 2, -38], [], ACC, 1.3)
	_l([18, -47, 17, -40], [], INK, 1.3)

	# 팽이 — it spins, and the whip comes for it
	_begin(&"prism:top")
	_foe(-31, 23, 0.44, WHT, true)
	_l([45, -43, 38, -20, 22, -30, 27, -8, 12, -4], [], ACC, 2.0)
	_b(&"toys", &"top", 0, 0, 5, 40, 31.0, 9.0)
	_l([-14, 41, -24, 39], [], INK, 1.1)
	_l([24, 42, 35, 40], [], INK, 1.1)

	# 피아노 — it comes down on them
	_begin(&"prism:piano")
	_foe(-13, 38, 0.36, WHT, true)
	_foe(15, 38, 0.36, WHT, true)
	_b(&"toys", &"piano", 0, 0, 0, 29, 19.5)
	_l([-31, -45, -31, -36], [], INK, 1.3)
	_l([33, -46, 33, -34], [], INK, 1.3)
	_b(&"toys", &"note", 0, 0, 37, 2, 11.0, 12.0)

	# 불꽃놀이 — up it goes, and it bursts into stars
	_begin(&"prism:rocket")
	_b(&"toys", &"rocket", 2, 0, -21, 43, 19.0, 15.0)
	for q: Vector3 in [Vector3(25, -27, 0), Vector3(37, -4, 1), Vector3(12, -5, 1), Vector3(39, -40, 1), Vector3(9, -41, 0), Vector3(27, 14, 0)]:
		_b(&"toys", &"spark", 1, int(q.z), q.x, q.y, 17.0, q.x * 3.0)

	# 한 줄로 묶기 — two of them on one rope
	_begin(&"prism:rope")
	_foe(-26, 0, 1.0, WHT)
	_foe(26, 4, 1.0, WHT)
	_bl(&"toys", &"rope", 0, 0, [-12, 14, -4, 24, 5, 25, 14, 18], 12.0)
	_b(&"toys", &"wrap", 0, 0, -26, 13, 17.0)
	_b(&"toys", &"wrap", 0, 1, 26, 17, 17.0)
	_l([-4, -14, -2, -26], [], INK, 1.3)
	_l([-14, -20, -18, -30], [], INK, 1.1)
	_l([8, -18, 15, -28], [], INK, 1.1)


# --- inherited traits (sub-job) ---------------------------------------------------------------------------

static func _build_legacies() -> void:
	# (job-only) 회전 방어 — covered while the chain turns
	_begin(&"trait:chain:brace")
	_t(0.0, 0.62, 0.0, 1.0)
	_s(SHIELD, WHT, [0, 2, 5], NO)
	_s([-30, -30, 0, -36, 0, 40, -21, 23, -31, -2], PAL, [0, 1, 2], NO)
	_s(SHIELD, NO, [0, 2, 5])
	_t()
	_turn(0, 0, 37, 200, 318, ACC)
	_turn(0, 0, 37, 20, 138, ACC)

	# 원심력 — the longer it spins, the harder it hits
	_begin(&"legacy:chain:wonsim")
	_cres(-4, 6, 37, 110, 318, 12, ACC)
	for i in 3:
		var a := deg_to_rad(-44.0 + 5.0 * float(i))
		var rr := 9.0 + 10.5 * float(i)
		_link(-4.0 + cos(a) * rr, 6.0 + sin(a) * rr, -44.0 + 5.0 * float(i) + (7.0 if (i & 1) == 0 else -7.0))
	_weight(31.0, -19.0, -34.0, 1.12)
	_oval(-4, 6, 4.2, 4.2, INK, NO)

	# 사슬 휩쓸기 — every fourth blow sweeps all around
	_begin(&"legacy:chain:sweep")
	_cres(0, 2, 35, -52, 236, 13, ACC)
	_oval(0, -4, 6.5, 6.5, WHT)
	_l([0, 3, 0.6, 12, 0, 19], [], INK, 1.0)
	_weight(-19.0, -29.0, -150.0, 1.0)

	# 쇠사슬 폭풍 — pull them in and slam
	_begin(&"legacy:chain:storm")
	_burst(-6, 20, 38, 19, 8, ACC, 6)
	for i in 4:
		_link(9.0 + 7.5 * float(i), -3.0 - 10.5 * float(i), -54.0 + (8.0 if (i & 1) == 0 else -8.0))
	_weight(-5.0, 16.0, 124.0, 1.35)

	# 표식 — three marks, then it bursts
	_begin(&"legacy:ninja:mark")
	_t(22.0, 1.0, -5.0, 5.0)
	_s([0, -36, 8, -8, 36, 0, 8, 8, 0, 36, -8, 8, -36, 0, -8, -8], WHT, [0, 2, 4, 6])
	_oval(0, 0, 5.5, 5.5, PAL)
	_t()
	_oval(22, -37, 4.4, 4.4, ACC)
	_oval(33, -28, 4.4, 4.4, ACC)
	_oval(40, -16, 4.4, 4.4, ACC)

	# 기습 — the first blow out of nowhere
	_begin(&"legacy:ninja:ambush")
	_t(42.0, 1.0, -4.0, 4.0)
	_l([-13, 16, -13, 38], [], ACC, 1.1)
	_l([13, 20, 13, 40], [], ACC, 1.1)
	_s([0, -44, 10.5, -18, 0, -2, -10.5, -18], WHT, [0, 2])
	_l([0, -36, 0.4, -20, 0, -8], [], INK, 0.55)
	_s([-3.2, -2, 3.2, -2, 3.2, 17, -3.2, 17], MID, [0, 1, 2, 3])
	_oval(0, 25, 7.5, 7.5, WHT)
	_oval(0, 25, 3.0, 3.0, PAL, INK, 0.55)
	_t()

	# 그림자 베기 — three cuts in a blink
	_begin(&"legacy:ninja:slash")
	_leaf(-41, -9, 41, 9, 12, 0, WHT)
	_leaf(-25, 34, 25, -34, 12, 0, WHT)
	_leaf(-23, -36, 23, 36, 13, 0, ACC)
	_glint(0, 0, 10, WHT)

	# 유폭 — what he kills blows up
	_begin(&"legacy:pirate:yupok")
	_puff(0, 0, 38, 8, WHT, 3)
	_burst(0, 1, 21, 10, 7, ACC, 8)

	# 화약 묻히기 — powder on every blow
	_begin(&"legacy:pirate:powder")
	_t(-6.0, 1.0, -6.0, 2.0)
	_s([-20, -8, -8, -15, 8, -15, 20, -8, 26, 14, 16, 31, -16, 31, -26, 14], PAL)
	_s([-11, -17, 0, -14.5, 11, -17, 15, -30, 5, -26, -4, -27, -15, -30], WHT, [3, 6])
	_l([-11, -16, 0, -13, 11, -16], [], INK, 1.0)
	_l([-10, 6, -3, 13, 5, 9], [], INK, 0.6)
	_t()
	_oval(27, 30, 3.0, 3.0, INK, NO)
	_oval(36, 23, 2.6, 2.6, INK, NO)
	_oval(40, 33, 2.4, 2.4, INK, NO)
	_burst(32, -22, 13, 6, 6, ACC, 2)

	# 화약통 — throw the keg
	_begin(&"legacy:pirate:keg")
	_t(9.0, 1.0, -3.0, 5.0)
	_s([-20, -26, 0, -29, 20, -26, 27, 0, 20, 28, 0, 31, -20, 28, -27, 0], PAL, [0, 2, 4, 6])
	_l([-24.5, -12, 0, -14.5, 24.5, -12], [], INK, 0.8)
	_l([-24.5, 14, 0, 16.5, 24.5, 14], [], INK, 0.8)
	_l([-9, -27, -10.5, 0, -9, 29], [], INK, 0.5)
	_l([9, -27, 10.5, 0, 9, 29], [], INK, 0.5)
	_l([4, -29, 7, -38, 16, -42, 23, -38], [], INK, 0.9)
	_t()
	_burst(26, -36, 11, 5, 6, ACC, 4)


	# 메아리 — every fifth hit sends a bolt after it
	_begin(&"legacy:mage:echo")
	_oval(24, -18, 15, 15, ACC)
	_oval(19, -23, 3.6, 3.6, WHT, NO)
	_arc(24, -18, 31, 31, 112, 190, INK, 1.0)
	_arc(24, -18, 47, 47, 117, 184, INK, 0.85)
	_arc(24, -18, 63, 63, 123, 176, INK, 0.7)

	# 자리 잡기 — set, and shooting faster
	_begin(&"legacy:archer:still")
	_bow(6, -5, 0.0, 0.92, 15.0)
	_shaft(4, -5, 0.0, 44, 0.8)
	_l([-36, 39, 0, 38.5, 36, 39], [], ACC, 1.3)

	# 화살 한 대 — one arrow among the blows
	_begin(&"legacy:archer:shot")
	_shaft(2, 0, -38.0, 78, 1.15)

	# 꿰뚫는 화살 — through all of them
	_begin(&"legacy:archer:pierce")
	_foe(-20, -1, 0.86)
	_foe(18, -1, 0.86)
	_shaft(0, 10, 0.0, 88, 0.95)
	_l([-34, -24, 6, -24], [], ACC, 1.1)
	_l([-6, 30, 34, 30], [], ACC, 1.1)


# --- job-only augments (Job.traits) ------------------------------------------------------------------------

static func _build_traits() -> void:
	# --- the chain
	# 긴 사슬 — it reaches further
	_begin(&"trait:chain:long")
	for i in 6:
		_link(-34.0 + 10.4 * float(i), 27.0 - 9.6 * float(i), -43.0 + (8.0 if (i & 1) == 0 else -8.0), 1.05)
	_weight(26.0, -28.0, -43.0, 1.1)
	_l([-6, 33, 14, 15], [], ACC, 1.3)
	_tip(19, 10.5, -43.0, 0.85, ACC, ACC)

	# 무거운 추 — a bigger weight
	_begin(&"trait:chain:heavy")
	_link(0, -38, 90.0, 1.25)
	_link(0.6, -26, 84.0, 1.25)
	_weight(0, 8, 90.0, 2.55)
	_l([-38, 14, -42, 27], [], ACC, 1.3)
	_l([38, 14, 42, 27], [], ACC, 1.3)
	_l([-30, 41, 0, 42.5, 30, 41], [], ACC, 1.3)

	# 발 묶기 — a chain round its feet
	_begin(&"trait:chain:bind")
	_foe(0, -9, 1.72)
	for i in 6:
		var bx := -30.0 + 12.0 * float(i)
		_link(bx, 20.0 - 0.012 * bx * bx, (9.0 if (i & 1) == 0 else -9.0), 1.12)
	_arc(0, 24, 42, 14, 25, 155, ACC, 1.3)

	# 끌어모으기 — drawn to one spot
	_begin(&"trait:chain:gather")
	_foe(-1, -1, 0.88)
	for i in 4:
		var ga := deg_to_rad(45.0 + 90.0 * float(i))
		_l([cos(ga) * 48.0, sin(ga) * 46.0, cos(ga) * 34.0, sin(ga) * 33.0], [], ACC, 1.5)
		_tip(cos(ga) * 31.0, sin(ga) * 30.0, 225.0 + 90.0 * float(i), 0.92, ACC, ACC)

	# 추 당겨 오기 — it hits again on its way back
	_begin(&"trait:chain:haul")
	for i in 4:
		_link(-36.0 + 10.6 * float(i), 20.0 + (1.2 if (i & 1) == 0 else -1.2), (8.0 if (i & 1) == 0 else -8.0), 1.1)
	_weight(22.0, 19.0, 0.0, 1.35)
	_l([34, -4, 26, -22, 6, -29, -16, -25], [], ACC, 1.7)
	_tip(-24, -20, 150.0, 1.1, ACC, ACC)

	# 모아 찍기 — the more it caught, the harder it lands
	_begin(&"trait:chain:pile")
	_burst(0, 27, 34, 17, 8, ACC, 6)
	_weight(0, 12, 90.0, 1.75)
	_foe(-27, -34, 0.52)
	_foe(0, -39, 0.52)
	_foe(27, -34, 0.52)

	# 돌면서 달리기 — at full speed while it whirls
	_begin(&"trait:chain:roam")
	_boot(-3, 2, 0.6, 10.0)
	_cres(0, 0, 38, -40, 200, 9, ACC)
	_weight(31.0, -25.0, -130.0, 1.0)

	# --- the ninja
	# 왼손 칼 — a second blade
	_begin(&"trait:ninja:left")
	_blade(3, 1, 38.0, 1.02, WHT)
	_blade(-3, 1, -38.0, 1.02, ACC)

	# 빠른 표식 — two marks are enough
	_begin(&"trait:ninja:quick")
	_star(-6, 6, 33, 22.0, ACC)
	_oval(23, -35, 5.4, 5.4, ACC)
	_oval(37, -23, 5.4, 5.4, ACC)

	# 세 번 더 베기 — more cuts
	_begin(&"trait:ninja:more")
	for i in 3:
		_leaf(-41.0 + 18.0 * float(i), 34, -9.0 + 18.0 * float(i), -38, 12, 3, WHT)
	_l([19, 24, 41, 24], [], ACC, 1.9)
	_l([30, 13, 30, 35], [], ACC, 1.9)

	# 뚫고 또 뚫기 — dash after dash
	_begin(&"trait:ninja:relay")
	_leaf(-42, 34, 14, 16, 11, 0, WHT)
	_leaf(24, 15, -26, -8, 11, 0, WHT)
	_leaf(-32, -12, 42, -36, 13, 0, ACC)

	# 표창 — thrown where the blade does not reach
	_begin(&"trait:ninja:star")
	_star(10, -5, 32, 18.0, ACC)
	_l([-42, 6, -26, 2], [], INK, 0.95)
	_l([-40, 23, -18, 17], [], INK, 0.95)
	_l([-30, 38, -8, 31], [], INK, 0.95)

	# 베고 바로 채우기 — every kill winds it back
	_begin(&"trait:ninja:recharge")
	_leaf(-17, 15, 17, -15, 9, 0, WHT)
	_leaf(-17, -15, 17, 15, 9, 0, ACC)
	_turn(0, 0, 34, 198, 318, INK)
	_turn(0, 0, 34, 18, 138, INK)

	# 연막 — a cloud of smoke
	_begin(&"trait:ninja:smoke")
	_t(0.0, 0.86, 8.0, 6.0)
	_s([-34, -8, -31, -24, -15, -27, -7, -39, 13, -37, 20, -25, 34, -21, 37, -6, 22, 0, -20, 1], PAL)
	_t(0.0, 1.12, -4.0, 38.0)
	_s([-34, -8, -31, -24, -15, -27, -7, -39, 13, -37, 20, -25, 34, -21, 37, -6, 22, 0, -20, 1], WHT)
	_t()
	_star(-2, 16, 15, 22.0, ACC)

	# 표식 회복 — the bursting mark heals
	_begin(&"trait:ninja:mend")
	_star(-10, -7, 32, 22.0, WHT)
	_heart(0.0, 0.52, 23.0, 21.0, ACC)

	# --- the archer
	# 숨 고르기 — steady, and on the point
	_begin(&"trait:archer:calm")
	_shaft(-10, 10, -45.0, 62, 1.05)
	_glint(24, -24, 18, ACC)

	# 멀리 맞히기 — the far target
	_begin(&"trait:archer:far")
	_oval(17, -12, 26, 28, WHT)
	_oval(17, -12, 16, 17.5, PAL)
	_oval(17, -12, 6.5, 7.5, ACC)
	_shaft(-13, 11, -37.0, 54, 0.92)

	# 줄줄이 꿰기 — stronger with every one it goes through
	_begin(&"trait:archer:thread")
	_oval(-20, 0, 7.5, 14, WHT)
	_oval(-1, 0, 9.5, 22, PAL)
	_oval(20, 0, 11.5, 31, ACP)
	_shaft(0, 0, 0.0, 86, 0.95)

	# 한 대 더 — one more on the same line
	_begin(&"trait:archer:twin")
	_shaft(7, -13, -20.0, 68, 1.0, WHT)
	_shaft(-6, 17, -20.0, 48, 0.86)

	# 발목 맞히기 — low, at its feet
	_begin(&"trait:archer:pin")
	_foe(12, 6, 1.5)
	_shaft(-15, 18, 24.0, 48, 0.92)
	_l([-24, 42, 12, 41.5, 44, 42], [], ACC, 1.3)

	# 밀어내는 화살 — it shoves
	_begin(&"trait:archer:push")
	_foe(23, 2, 1.0)
	_shaft(-22, 9, 0.0, 42, 0.95)
	_l([18, -27, 32, -27], [], ACC, 1.4)
	_tip(36, -27, 0.0, 0.85, ACC, ACC)

	# 걸으며 쏘기 — a step does not break the stance
	_begin(&"trait:archer:walk")
	_shaft(2, -20, -14.0, 66, 0.95)
	_t(0.0, 1.0, -19.0, 19.0)
	_s([-15, -3, -5, -7, 6, -8, 13, -3, 12, 4, 3, 7, -7, 4, -14, 4], INK, [], INK, 0.6)
	_t(0.0, 1.0, 20.0, 34.0)
	_s([-15, -3, -5, -7, 6, -8, 13, -3, 12, 4, 3, 7, -7, 4, -14, 4], ACC, [], ACC, 0.6)
	_t()

	# 한 줄에 셋 — three on one arrow
	_begin(&"trait:archer:row")
	_foe(-29, -7, 0.64)
	_foe(-1, -7, 0.64)
	_foe(27, -7, 0.64)
	_shaft(0, 1, 0.0, 90, 0.84)
	for i in 3:
		_oval(-15.0 + 15.0 * float(i), 27, 4.8, 4.8, ACC)


# --- small marks -----------------------------------------------------------------------------------------

static func _build_marks() -> void:
	# anything without a picture of its own
	_begin(&"generic")
	_glint(0, 0, 38, WHT)
	_glint(26, -26, 12, ACC)

	# the rarity marks, one small cut gem: 희귀 (ink), 영웅 (gold — the one gold thing on a card)
	_begin(&"tier1")
	_s(GEM, INK, [0, 1, 2, 3, 4], INK, 0.5)
	_begin(&"tier2")
	_s(GEM, GLD, [0, 1, 2, 3, 4], INK, 1.0)
