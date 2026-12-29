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
## The ordinary cards are small scenes by brush instead (see _build_scenes), and so are the cards only one job has
## (see _of_job): one quad each.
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
const SCENE_PRISMS: Array[StringName] = [&"finisher", &"frenzy", &"flash", &"charge", &"ram", &"possum"]      # (all other scenes are stat cards)
const SCENE_R := 44.5                # a scene's radius in the picture's box (its page is 1.15 radii wide each way)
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
static var _jobs: Dictionary = {}          # "trait:ninja:smoke" -> Brush.Art (null = there is none): see _of_job
static var _figs: Dictionary = {}          # "ninja" / "ninja+" -> Fig


# === public ===========================================================================================

## Build every picture now (the app calls it once while it starts, so that the first hand of cards opens
## without a hitch).
static func warm() -> void:
	_ensure()


static func has(id: StringName) -> bool:
	_ensure()
	return _pics.has(id) or _of_job(id) != null


## The scene on a card that only one job has: &"trait:ninja:smoke", &"legacy:ninja:mark" -> "t_smoke", "l_mark" in the
## job's own book (tools/fx/kit/k_ninja.py). null = `id` is no such card.
static func _of_job(id: StringName) -> Brush.Art:
	if not _jobs.has(id):
		var art: Brush.Art = null
		var part := String(id).split(":")
		if part.size() == 3 and (part[0] == "trait" or part[0] == "legacy"):
			art = Brush.art(StringName(part[1]), StringName(part[0].left(1) + "_" + part[2]))
		_jobs[id] = art
	return _jobs[id]


## Notes in `into` the books of drawings the picture `id` lies in, besides the shared one. (A page must never need more
## of them than Brush can hold; whoever deals a hand has them read ahead: Brush.fetch.)
static func books(id: StringName, into: Dictionary) -> void:
	_ensure()
	var scene := _of_job(id)
	if scene != null:
		into[scene.book.id] = true
		return
	var pic: Pic = _pics.get(id)
	if pic == null:
		return
	for row: Array in pic.brush.values() + pic.toys:
		var art: Brush.Art = row[0]
		if art != null and art.book.id != &"base":
			into[art.book.id] = true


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
	if not has(id) and String(card.get("id", "")) != "":
		# picks recorded by the Director keep the card's id ("stat:atk:1"): cut the tier off
		var parts := String(card.get("id", "")).split(":")
		if parts.size() >= 2:
			id = StringName("%s:%s" % [parts[0], parts[1]])
	if has(id):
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
		var s := side / (165.0 if kind == "awaken" else 150.0)       # (an awakened hat is taller)
		figure(ci, job_id, Vector2(r.get_center().x - 4.0 * s, r.end.y - side * 0.12), s, t, kind == "awaken")
		return
	if (kind == "legacy" or kind == "trait") and job_id != &"":
		accent = accent_of(job_id)
	paint(ci, id_of(card), r.get_center(), side * 0.86, accent)


## One picture. `at` = its centre, `size` = the side of its box in canvas px, `lw` = line weight in
## canvas px (default: scaled with the size, 2.5 .. 5).
static func paint(ci: CanvasItem, id: StringName, at: Vector2, size: float, accent: Color = Pal.DARK, rot: float = 0.0, lw: float = -1.0) -> void:
	_ensure()
	var s := size / 100.0
	if s <= 0.001:
		return
	var scene := _of_job(id)
	if scene != null:
		ci.draw_set_transform(at, rot, Vector2(s, s))          # (as below: a card of the hand has set one of its own)
		Brush.stamp(ci, scene, 0, 0, Vector2.ZERO, Vector2(SCENE_R, 0.0), Vector2(0.0, SCENE_R), accent)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var pic: Pic = _pics.get(id)
	if pic == null:
		pic = _pics[&"generic"]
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
static func figure(ci: CanvasItem, job_id: StringName, at: Vector2, s: float, t: float = 0.0, awakened: bool = false, facing: float = 1.0, form: StringName = &"") -> void:
	var f := fig_of(job_id, awakened, form)
	if f == null:
		return
	Rig.idle(f.pose, f.job.stance, t)
	Rig.solve(f.pose, f.j)
	UiKit.figure(ci, f.job, f.j, at, s, facing, null, null, t if t > 0.0 else -1.0)


## The cached job instance (and its pose buffers) the figure of `job_id` is drawn with.
static func fig_of(job_id: StringName, awakened: bool = false, form: StringName = &"") -> Fig:
	# A job whose awakening is a choice (Job.awaken_forms) is shown in the form that is asked for (the codex shows them all), else in
	# the one the hero took, and in its first where nobody has chosen.
	if awakened and form == &"" and G.player != null and is_instance_valid(G.player) and G.player.job != null and G.player.job.id == job_id:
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
	_build_scenes()
	_build_toys()
	_build_prisms()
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


## A four-point glint, taller than wide.
static func _glint(cx: float, cy: float, r: float, fill_role: int, line_role: int = INK) -> void:
	var k := r * 0.2
	var rx := r * 0.74
	_s([cx, cy - r, cx + k, cy - k, cx + rx, cy, cx + k, cy + k, cx, cy + r, cx - k, cy + k, cx - rx, cy, cx - k, cy - k],
		fill_role, [0, 2, 4, 6], line_role)


# --- parts used by more than one picture ---------------------------------------------------------------

const BOLT: Array = [10, -44, -18, 2, -3, 3, -12, 44, 19, -9, 4, -9, 20, -42]
const GEM: Array = [-21, -31, 21, -31, 39, -8, 0, 38, -39, -8]


static func _bolt(deg: float, sc: float, ox: float, oy: float, fill_role: int, line_role: int = INK) -> void:
	_t(deg, sc, ox, oy)
	_s(BOLT, fill_role, [0, 1, 2, 3, 4, 5, 6], line_role)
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


# --- the ordinary cards ---------------------------------------------------------------------------------

## Each is a small scene by brush that shows what the card does (book "cards", tools/fx/cards_*.py); a drawing is named
## after its card.
static func _build_scenes() -> void:
	var b := Brush.book(&"cards")
	if b == null:
		return
	for name: StringName in b.arts:
		_begin(StringName(("prism:%s" if name in SCENE_PRISMS else "stat:%s") % name))
		# (coins are gold on a card of any grade)
		_cur.toys.append([b.arts[name], 0, 0, Vector2.ZERO, Vector2(SCENE_R, 0.0), Vector2(0.0, SCENE_R), Brush.PLAIN, Pal.GOLD if name == &"coins" else Color(0, 0, 0, 0)])


## The playthings (PerksToys): the very drawings one meets in the round.
static func _build_toys() -> void:
	# 바나나 껍질
	_begin(&"stat:slip")
	_l([-40, 34, -12, 39, 18, 38, 42, 33], [], PAL, 1.8)
	_toy(&"peel", 2, 0, 0, 16, 28, 0.0, Brush.PLAIN, false, PerksToys.BANANA)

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


# --- prisms --------------------------------------------------------------------------------------------

static func _build_prisms() -> void:
	# 쌍격 — the blow lands twice
	_begin(&"prism:twin")
	_foe(8, 28, 0.62)
	_b(&"prisms", &"a_swat", 1, 0, 4, -8, 34, -34.0)

	# 스킬 달인 — skills come back sooner and hit harder: a thumb up
	_begin(&"prism:overload")
	_b(&"prisms", &"a_thumb", 1, 0, 0, 38, 31, 8.0)

	# 칼바람 — every third swing lets a whirlwind go
	_begin(&"prism:swordwave")
	_b(&"prisms", &"a_gale", 0, 0, 0, 0, 33)

	# 벼락 — lightning on a skill hit
	_begin(&"prism:thunder")
	_b(&"prisms", &"a_bolt", 1, 0, 0, 43, 30)

	# 집중 공격 — a toy dart sticks to the head of the one under fire
	_begin(&"prism:focus")
	_foe(-8, 28, 0.86)
	_b(&"prisms", &"a_dart", 2, 0, -8, 10, 29)

	# 마무리 — snip
	_begin(&"prism:execute")
	_b(&"prisms", &"a_snip", 0, 0, 14, 0, 26, -24.0)

	# 회전 칼날 — the discs of a saw circle the hero
	_begin(&"prism:orbit")
	_b(&"prisms", &"a_saw", 0, 0, -17, -15, 31, 0.0)
	_b(&"prisms", &"a_saw", 1, 0, 25, 24, 20, 20.0)

	# 다칠수록 세게 — horns grow out of his head
	_begin(&"prism:laststand")
	_oval(0, 22, 21, 20, WHT)
	_b(&"prisms", &"a_horn", 3, 0, 15, 8, 27)
	_b(&"prisms", &"a_horn", 3, 1, -15, 8, 27, 0.0, true)
	_l([-13, 15, -4, 20], [], INK, 1.0)
	_l([13, 15, 4, 20], [], INK, 1.0)

	# 터지는 치명타 — popcorn
	_begin(&"prism:burst")
	_b(&"prisms", &"a_pop", 1, 0, -1, 3, 35)

	# 비눗방울
	_begin(&"prism:barrier")
	_man(0, 1, 0.80)
	_b(&"prisms", &"a_bubble", 0, 0, 0, 0, 31)

	# 오뚝이 — the roly-poly toy: knocked over, it stands up again
	_begin(&"prism:undying")
	_b(&"prisms", &"a_doll", 1, 0, -6, 41, 27)

	# 반격 — cactuses
	_begin(&"prism:retaliate")
	_b(&"prisms", &"a_cactus", 2, 2, -22, 40, 26)
	_b(&"prisms", &"a_cactus", 2, 0, 10, 42, 36)

	# 스킬 한 번 더 — his shadow does it again
	_begin(&"prism:encore")
	_l([6, -13, 6, 4, 7, 12], [], ACC, 2.7)
	_l([-10, 12, -3, -2, 6, -11, 17, -14, 30, -27], [], ACC, 2.3)
	_l([-7, 40, 1, 27, 7, 12, 14, 27, 19, 41], [2], ACC, 2.4)
	_oval(6, -26, 12.5, 12.5, ACC, NO)
	_b(&"prisms", &"a_eyes", 0, 0, 9, -26, 21)
	_man(-25, 13, 0.80)

	# 튕기는 평타 — a rubber ball hops from one to the next
	_begin(&"prism:bounce")
	_foe(-25, 28, 0.62)
	_foe(25, 28, 0.62)
	_bl(&"prisms", &"b_hop", 0, 0, [-27, -4, -20, -24, -4, -34, 12, -26], 15.0)
	_b(&"prisms", &"b_ball", 0, 0, 14, -22, 15.0, 42.0)

	# 작은 새 — it pecks along
	_begin(&"prism:bird")
	_b(&"prisms", &"b_bird", 0, 0, 2, 14, 32.0)

	# 뿌리내리기 — the longer he stands, the deeper
	_begin(&"prism:roots")
	_b(&"prisms", &"b_root", 5, 0, 0, 16, 25.0, 0.0, false, 1.25)
	_man(0, -17, 0.98)

	# 볼링 — whoever falls rolls into the rest
	_begin(&"prism:bowling")
	_b(&"prisms", &"b_pin", 1, 0, 27, -4, 24.0, 30.0)
	_b(&"prisms", &"b_pin", 0, 0, 4, -14, 24.0, -8.0)
	_b(&"prisms", &"b_bowl", 0, 0, -14, 18, 23.0)

	# 큰 망치 — it comes down every five seconds
	_begin(&"prism:hammer")
	_foe(-14, 32, 0.5)
	_b(&"prisms", &"b_hammer", 0, 0, 34, 12, 25.0, -66.0)

	# 시작이 반 — the first seconds off the line: he has tied his headband
	_begin(&"prism:headstart")
	_oval(18, 4, 23, 26, WHT)
	_b(&"prisms", &"b_band", 2, 0, 18, 9, 23.5, 0.0, false, 0.72)
	_l([24, 9, 24, 17], [], INK, 1.5)
	_l([34, 9, 34, 17], [], INK, 1.5)

	# 주먹세례 — one after the other
	_begin(&"prism:fists")
	_b(&"prisms", &"b_fist", 0, 1, 10, -27, 17.0, -30.0)
	_b(&"prisms", &"b_fist", 0, 0, 26, 2, 19.0, 2.0)
	_b(&"prisms", &"b_fist", 0, 1, 8, 30, 17.0, 32.0)

	# 도움닫기 — the longer the run, the harder the blow: he has more legs than two
	_begin(&"prism:runup")
	_b(&"prisms", &"b_legs", 1, 1, -5, 2, 31.0)
	_l([9, -21, 2, -9, -5, 3], [], INK, 1.15)
	_l([6, -16, 17, -9, 26, -15], [1], INK, 1.0)
	_l([6, -16, -8, -19, -15, -9], [1], INK, 1.0)
	_oval(14, -31, 8.6, 8.6, WHT)

	# 별 다섯 개 — five of them bring the skill back
	_begin(&"prism:stars")
	_b(&"prisms", &"b_star", 1, 0, -36, 6, 12.0, -14.0)
	_b(&"prisms", &"b_star", 1, 1, -20, -16, 13.0, -7.0)
	_b(&"prisms", &"b_star", 2, 2, 1, -26, 16.0)
	_b(&"prisms", &"b_star", 1, 3, 22, -16, 13.0, 7.0)
	_b(&"prisms", &"b_star", 1, 4, 37, 6, 12.0, 14.0)
	_bolt(6.0, 0.5, 0.0, 18.0, WHT)

	# 고기 한 점 — a bite for every one the skill brings down
	_begin(&"prism:feast")
	_b(&"prisms", &"b_meat", 0, 0, 0, 1, 28.0, -32.0)

	# 빨대 — what he deals he drinks
	_begin(&"prism:drain")
	_s([-24, -14, 24, -14, 18, 38, 0, 40, -18, 38], WHT, [0, 1, 2, 4], NO)
	_s([-21.8, 4, -8, 1, 6, 6, 21.8, 3, 18, 38, 0, 40, -18, 38], ACC, [0, 3, 4, 6], NO)
	_bl(&"prisms", &"b_straw", 0, 0, [31, -41, 18, -37, 9, -29, 4, -6, -3, 30], 11)
	_s([-24, -14, 24, -14, 18, 38, 0, 40, -18, 38], NO, [0, 1, 2, 4])

	# 외상 — half of it is paid later: a long till receipt
	_begin(&"prism:tab")
	_bl(&"prisms", &"b_bill", 0, 0, [5, -48, -2, -22, 0, 6, 6, 28, -1, 48], 66)
	_b(&"prisms", &"b_tally", 4, 0, -1, -9, 45.0, -4.0)
	_b(&"prisms", &"b_tally", 2, 1, 4, 19, 45.0, -4.0)

	# 방패 세 개 — each takes one blow
	_begin(&"prism:guards")
	_b(&"prisms", &"b_shield", 0, 1, -26, -11, 18.0)
	_b(&"prisms", &"b_shield", 0, 2, 26, -11, 18.0)
	_b(&"prisms", &"b_shield", 0, 0, 0, 10, 26.0)

	# 폭탄 돌리기 — from one hand to the next
	_begin(&"prism:bomb")
	_b(&"prisms", &"b_bomb", 0, 0, -6, 12, 28.0)
	_b(&"prisms", &"b_fuse", 0, 0, 13, -31, 36.0, 20.0)

	# 부메랑 — it comes back to the hand
	_begin(&"prism:boomerang")
	_b(&"prisms", &"b_wood", 1, 0, 1, 3, 32.0, -14.0)

	# 주사위 — as many blows as it shows
	_begin(&"prism:dice")
	_b(&"prisms", &"b_die", 4, 0, 0, 1, 38.0, -5.0)

	# 돼지 저금통 — fed by every blow, broken by the skill
	_begin(&"prism:piggy")
	_b(&"prisms", &"b_pig", 6, 0, -1, 40, 31.0)

	# 그대로 멈춰라 — a hand goes up, everybody stands still on a stone
	_begin(&"prism:statues")
	_b(&"prisms", &"b_palm", 1, 0, -21, 34, 22.0)
	_b(&"prisms", &"b_plinth", 0, 0, 24, 30, 17.0)
	_foe(24, 18, 0.62, WHT)

	# 박치기 — two heads, and a tooth
	_begin(&"prism:bonk")
	_t(20.0, 1.0, -23.0, 14.0)
	_s([-18, 22, -17, 2, -11, -14, 2, -19, 14, -13, 18, 3, 17, 21, 0, 23], WHT, [0, 6])
	_l([-2, -4, 4, 1, -2, 6], [1], INK, 0.8)
	_l([15, -4, 9, 1, 15, 6], [1], INK, 0.8)
	_t(-20.0, 1.0, 23.0, 14.0)
	_s([-18, 21, -18, 3, -14, -13, -2, -19, 11, -14, 17, 2, 18, 22, 0, 23], WHT, [0, 6])
	_l([-15, -4, -9, 1, -15, 6], [1], INK, 0.8)
	_l([2, -4, -4, 1, 2, 6], [1], INK, 0.8)
	_t()
	_b(&"prisms", &"b_bonk", 0, 0, 0, 14, 20.0)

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
	_s([-33, -6, -29, -30, -9, -41, 14, -39, 32, -24, 36, 1, 28, 25, 8, 37, -14, 35, -29, 19], WHT, [], INK, 1.5)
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
