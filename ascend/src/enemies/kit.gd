class_name Kit
## THE ENEMY DRAWING KIT. Every enemy is drawn by the same hand as the hero: a white shape with one
## even line (Rig.LW) in the enemies' slate (Pal.ENEMY; black is the hero's), told apart by its SILHOUETTE, with two dark
## dot eyes for life. ONE idea each and nothing that does not say it: twenty of them stand on the field at once.
##
## ---- An enemy is a PICTURE ---------------------------------------------------------------------------
## Its body is drawn in tools/fx/foes/f_<kind>.py (see foebase.py there) and put on its feet here; the code acts with it:
##   static var A_BODY := Brush.art(&"foes", &"slime")
##   func draw_body() -> void:
##       Kit.begin(self)                                                  # FIRST: squash, hit flash, mood
##       Kit.pic(self, A_BODY, pose, Kit.boil(3), Vector2.ZERO, Kit.breathe(), lean, turn)
##       Kit.eyes_on(self, 7.0, -18.0, 12.0, 5.0)                         # eyes that follow the hero and change with its mood
##   Kit.on(x, y)       a point of the last picture, in the px it was drawn with: where a hand, a fuse, a flag sits
##   Kit.prop(...)      a drawn thing of its own that is held, thrown or worn, turned any way
##   Kit.boil(n)        which of n drawings of the same pose is up, so the line lives
##   Kit.walk(...)      legs whose feet stand on the floor while the body passes; then Kit.gait(...) = what the steps do to the body
##   How it turns round, starts, stops and goes from one pose into the next is NOT the kind's business: Gait does it for all.
##   One picture is one quad, whatever is on it: a body costs a tenth of one built from the shapes below. Those are for what
##   has to bend from frame to frame: thin legs and arms (Kit.leg, Kit.curve, Kit.stroke), a string, a tongue.
##
## ---- A body from the Kit's own shapes -----------------------------------------------------------------
##   static var BODY := Kit.DOME                       # a unit outline, built once (or Kit.round_shape /
##                                                     # Kit.rounded / Kit.drop_shape for your own)
##   func draw_body() -> void:
##       Kit.begin(self)                               # FIRST: line, fill, hit flash, squash, eyes' mood
##       Kit.blob(self, BODY, Vector2.ZERO, 24.0, 30.0, Kit.breathe())      # body: half width, height
##       Kit.eyes(self, 0.34, -0.5)                    # eyes in the body's unit coords: they ride its squash
##
## Figure space: origin at the feet, +x = the way it faces, y down (up is negative).
##
## ---- What begin() decides (read the statics after it, never write them) -----------------------------
##   Kit.sq     this frame's squash / stretch (Actor.squash, the spawn drop …). blob() applies it to
##              the SHAPE, so the outline keeps its weight however flat or tall the body gets.
##   Kit.lw     the line weight (Rig.LW, compensated so an elite's bigger body has the same line)
##   Kit.line / Kit.fill / Kit.mark    outline, body fill, colour of marks ON the body (eyes, dots).
##              The first frames of a wind-up blink solid DANGER, marks flip to white (the tell).
##   Kit.hurt   it was struck a moment ago (Enemy.hurt_until) or is dying: its line is thick and torn, thrown
##              out on the side the blow went (_ragged), its eyes are squeezed shut. (The solid flash of the body
##              that carries the mark is Actor.hit_blink: it paints over everything here.)
##   Kit.mood   CALM · ANGRY (a telegraph of its own is running) · SHUT (stunned) · OUCH (struck, dying)
##   Kit.look   unit-ish vector toward the hero in figure space (the eyes drift that way)
##   Kit.side   which way it is drawn facing (+1 / -1): e.facing, but half a turn later while it turns round (Gait)
##   Kit.t / Kit.phase   the clock to animate with and this enemy's own phase, so a crowd never
##              breathes in step.
##
## ---- Making it ACT (pure helpers, multiply them into blob()'s `sq2`) ----------------------------------
##   Kit.breathe(amp, rate)   idle: never frozen
##   Kit.crouch(u, depth)     anticipation: sink and widen as u goes 0 → 1 (eases in, deepest at the end)
##   Kit.stretch(k)           k > 0 tall and thin, k < 0 flat and wide; keeps the volume
##   Kit.hop(u, power)        the stretch of a jump at phase u (0 take-off … 0.5 apex … 1 landing)
##   Kit.spring(time, hz, damping)   a decaying wobble (+1 → 0) for settles: Kit.stretch(0.2 * Kit.spring(st, 4, 7))
##   Kit.recoil(e)            struck: a `lean` that leaves the top of the body behind the knock-back
## Anticipation → strike → overshoot → settle. Fast things are FAST, then held.
##
## ---- Bodies that are more than one blob ---------------------------------------------------------------
##   Kit.tube(a, b, w0, w1)   an outlined capsule (thick limbs, barrels, a slab seen edge-on)
##   Kit.ball(c, r)           an outlined disc (fists, shells, joints)
##   To weld parts into ONE outline, draw every part's line first and every part's fill after:
##       Kit.tube_line(...) Kit.ball_line(...)   then   Kit.tube_fill(...) Kit.ball_fill(...)
##   Kit.stroke / Kit.curve   plain lines in the body's line (legs, arms, cords)
##   Kit.eye_px(p, r)         one eye at a point (side-view creatures)
##   Kit.paint(fill, mark)    fill the following shapes with a colour (the DANGER blink of a lit
##                            bomb, a hot fist); Kit.paint() puts it back. Ignored on a struck frame.
##
## ---- DRAWN, not assembled ------------------------------------------------------------------------------
## A body is a CONTOUR somebody drew: a little asymmetric, with a bump where the idea is. Never a
## circle, a box or a triangle standing in for one.
##   static var BODY := Kit.drawn(PackedVector2Array([...]))   # an outline through a few hand-placed points
##   Kit.blob(self, BODY, ...)                                 # the white main form
##   Kit.part(self, HELM, ..., Kit.shade)                      # a SECONDARY form in a grey (Kit.shade light,
##                                                             # Kit.dim mid): a helmet, a coat, a barrel
##   Kit.thing(self, SHIELD, at, bx, by, Kit.shade)            # a designed object on a basis of its own
##   Kit.tick(self, a, ctrl, b)                                # 2-3 short curved marks ON the body, no more
##   Kit.leg(self, hip, foot)                                  # a leg with a knee and a foot, not a stick
##   Kit.oval(self, c, ax, ra, rb)                             # a head / a fist that is not a compass circle

enum { AUTO = -1, CALM, ANGRY, SHUT, OUCH }

const TELL_T := 0.05               # seconds a body blinks solid DANGER when its warning appears
const TELL_REST := 0.03            # ... = the flash a tell sets (0.08 - 0.1 s) minus this tail
const PTS := 24                    # points of a stock outline: a segment every 5-9 px on bodies up to 80 px
const FILL_SKIP := 2               # the fill fan uses every 2nd outline point (the line hides the chords)

# ---- unit outlines: x in -1..1, y from 0 (the ground) up to -1 (the top). Convex. ----------------
static var DOME: PackedVector2Array = round_shape(0.3, 2.15, 2.7)       # a gumdrop sitting on the ground
static var OVAL: PackedVector2Array = round_shape(0.5, 2.0, 2.0)        # an ellipse
static var EGG: PackedVector2Array = round_shape(0.37, 1.9, 2.4)        # heavier at the bottom
static var BOX: PackedVector2Array = round_shape(0.5, 4.6, 4.6)         # a rounded block
static var DROP: PackedVector2Array = drop_shape()                      # a teardrop, point up
static var TRI: PackedVector2Array = rounded(PackedVector2Array([Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]), 0.24)
static var KITE: PackedVector2Array = rounded(PackedVector2Array([Vector2(0, 0), Vector2(-1, -0.46), Vector2(0, -1), Vector2(1, -0.46)]), 0.22)

# ---- the two greys of the look: secondary forms only (the main form of a body is white) ------------
static var GREY_L: Color = Pal.TRACK.lerp(Pal.COURT_MID, 0.55)
static var GREY_M: Color = Pal.COURT_MID.lerp(Pal.MID, 0.55)

# ---- the body being drawn (set by begin) ----------------------------------------------------------
static var shade: Color = GREY_L       # light grey for a secondary form (the line colour on a struck frame)
static var dim: Color = GREY_M         # mid grey
static var sq: Vector2 = Vector2.ONE
static var lw: float = Rig.LW
static var line: Color = Pal.ENEMY
static var fill: Color = Pal.LIGHT
static var mark: Color = Pal.DARK
static var solid: bool = false
static var hurt: bool = false
static var mood: int = CALM
static var blink: bool = false
static var look: Vector2 = Vector2.ZERO
static var phase: float = 0.0
static var side: float = 1.0
static var who: Enemy = null           # whose body this is ...
static var mo: Gait = null           # ... and what makes it move (null for a picture in a card)
static var tilt: float = 0.0           # the lean its walk gives it, in figure space (pic adds it by itself)
static var free: bool = false          # true = the next pictures are shown exactly as asked: a wheel whose drawings turn it on by themselves
static var t: float = 0.0

static var _buf: PackedVector2Array = PackedVector2Array()
static var _torn: PackedVector2Array = PackedVector2Array()       # the outline of a struck body, thrown out and torn
static var _hdir: Vector2 = Vector2.RIGHT      # the way of the last blow, in figure space
static var _hseed: int = 0                     # its tears: another drawing every 1/16 s
static var _tear: bool = false                 # still to be torn: only the first big form of a body is, never its hat and its arms too
# the last blob's mapping (for at())
static var _mb: Vector2 = Vector2.ZERO
static var _mw: float = 1.0
static var _mh: float = 1.0
static var _my: float = 0.0
static var _mlean: float = 0.0
static var _mbend: float = 0.0
static var _mc: float = 1.0
static var _ms: float = 0.0


# --- per body ------------------------------------------------------------------------------------------

## Call first in draw_body(). Takes the node's transform back to a UNIFORM scale (the base class
## had put the squash into it) and works out line, fill, flash, mood for this frame.
## `in_transform` = true leaves the squash in the transform instead: for bodies that are not blobs
## (a Rig figure), which cannot be reshaped point by point.
## Returns this frame's squash (also in Kit.sq).
static func begin(e: Enemy, in_transform: bool = false) -> Vector2:
	# with the squash left in the transform the shapes themselves must not be squashed again
	sq = Vector2.ONE if in_transform else e.draw_sq
	side = 1.0 if e.face_w() >= 0.0 else -1.0
	lw = Rig.LW / maxf(e.draw_scale, 0.01)
	if not in_transform:
		e.draw_set_transform(e.draw_at, 0.0, Vector2(e.face_w() * e.draw_scale, e.draw_scale))
	t = G.t
	phase = float(e.seed_id % 997) * 0.0063
	var dying := e.dying_t >= 0.0
	var winding := not e.telegraphs.is_empty() and not dying
	# `flash` is set by a hit (together with `jitter`) and by tells (a warning appears, an aim
	# locks). A hit shows the body solid; a tell blinks it solid DANGER for about TELL_T and then
	# goes straight back to line art — never through the black "struck" look, nothing hit it.
	var struck := e.flash > 0.0 and e.jitter > 0.0
	var tell := e.flash > TELL_REST and not struck and not dying
	solid = struck or tell
	hurt = dying or G.t < e.hurt_until
	_tear = hurt
	if hurt:
		lw *= 1.25
		_hdir = Vector2(e.hurt_dir.x * side, e.hurt_dir.y).rotated(-e.rotation * side) if e.hurt_dir != Vector2.ZERO else Vector2.RIGHT
		_hseed = (e.seed_id + int(G.rt * 16.0) * 5) & 0xffff
	line = Pal.ENEMY
	fill = Pal.LIGHT
	mark = Pal.DARK
	shade = GREY_L
	dim = GREY_M
	if solid:
		fill = Pal.DANGER if tell else Pal.ENEMY
		line = fill
		mark = Pal.LIGHT
		shade = fill
		dim = fill
	if hurt or e.stagger_t > 0.0 or (solid and not tell):
		mood = OUCH
	elif e.stun_t > 0.0:
		mood = SHUT
	elif winding:
		mood = ANGRY
	else:
		mood = CALM
	blink = fposmod(t + phase * 3.0, 2.7 + float(e.seed_id % 13) * 0.19) < 0.1
	look = Vector2.ZERO
	if not e.preview and e.world != null and e.world.player != null:
		var fool := e.world.lure_for(e)
		var v := (e.world.player.position if fool == null else fool.position) - e.position
		if v.length_squared() > 1.0:
			v = v.normalized()
			look = Vector2(v.x * side, v.y)
	who = e
	free = false
	mo = null
	tilt = 0.0
	if not e.preview:
		mo = e.mo
		tilt = mo.lean * side
		mo.begin(t, 2 if dying or e.just_struck() else (1 if e.pop_frame == G.frame or e.state == &"spawn" else 0))
	return e.draw_sq


# --- bodies ----------------------------------------------------------------------------------------------

## One outlined body. `shape` is a unit outline (Kit.DOME …) standing on `base`; `half_w` x `height`
## is its OUTER size at rest. `sq2` multiplies the frame's squash (the acting helpers return one);
## `lean` shears it (px the top moves forward per px of height), `bend` curls the top over (px at
## the very top), `rot` turns it about `base` (radians).
static func blob(ci: CanvasItem, shape: PackedVector2Array, base: Vector2, half_w: float, height: float,
		sq2: Vector2 = Vector2.ONE, lean: float = 0.0, bend: float = 0.0, rot: float = 0.0) -> void:
	_blob(ci, shape, base, half_w, height, sq2, lean, bend, rot, fill, line)


## The same body filled with the line colour: a solid shape (heads, shells, horns, plates).
static func solid_blob(ci: CanvasItem, shape: PackedVector2Array, base: Vector2, half_w: float, height: float,
		sq2: Vector2 = Vector2.ONE, lean: float = 0.0, bend: float = 0.0, rot: float = 0.0) -> void:
	_blob(ci, shape, base, half_w, height, sq2, lean, bend, rot, line, line)


static func _blob(ci: CanvasItem, shape: PackedVector2Array, base: Vector2, half_w: float, height: float,
		sq2: Vector2, lean: float, bend: float, rot: float, fill_c: Color, line_c: Color) -> void:
	var n := shape.size()
	if n < 3:
		return
	if _buf.size() < n:
		_buf.resize(n)
	var s := sq * sq2
	# the path runs down the MIDDLE of the line, so the outer edge lands on the stated size
	_mb = base
	_mw = maxf(half_w * s.x - lw * 0.5, 1.0)
	_mh = maxf(height * s.y - lw, 1.0)
	_my = -lw * 0.5
	_mlean = lean
	_mbend = bend
	_mc = cos(rot)
	_ms = sin(rot)
	var bx := base.x
	var by := base.y + _my
	var mw := _mw                # locals: the loop below reads them once per point
	var mh := _mh
	if rot == 0.0:
		for i in n:
			var u := shape[i]
			var yy := u.y * mh
			_buf[i] = Vector2(bx + (u.x * mw - lean * yy + bend * u.y * u.y), by + yy)
	else:
		var mc := _mc
		var ms := _ms
		var my := _my
		var b0 := base.y
		for i in n:
			var u := shape[i]
			var yy := u.y * mh
			var x := u.x * mw - lean * yy + bend * u.y * u.y
			var y := my + yy
			_buf[i] = Vector2(bx + x * mc - y * ms, b0 + x * ms + y * mc)
	if _tear and mw * mh > 150.0:
		_tear = false
		_ragged(ci, n, line_c)
	Ink.poly(ci, _buf, at(0.0, -0.5), fill_c, n, FILL_SKIP)
	Ink.loop(ci, _buf, lw, line_c, n)


## The line of a struck body is knocked loose: ink is thrown out of it in uneven tears, all of it on the side
## the blow went. Drawn under the fill, so the body itself stays white and its face readable.
static func _ragged(ci: CanvasItem, n: int, col: Color) -> void:
	if _torn.size() < n:
		_torn.resize(n)
	var c := at(0.0, -0.5)
	var h := _hseed
	var hd := _hdir
	var w := lw
	for i in n:
		h = (h * 1103515245 + 12345) & 0x7fffffff
		var q := _buf[i]
		var v := q - c
		var k := v.dot(hd)
		if k <= 0.0:
			_torn[i] = q             # the near side: its own line covers it
			continue
		var l := v.length_squared()
		var tear := float((h >> 8) % 100) * 0.01
		_torn[i] = q + v * (k * w * (0.9 + 1.7 * tear * tear) / l)
	Ink.poly(ci, _torn, c, col, n)


## A point of the LAST blob drawn, given in its unit coords (x -1..1, y 0 ground … -1 top), in
## figure space. Use it to place eyes and marks so they squash, lean and bend with the body.
static func at(ux: float, uy: float) -> Vector2:
	var yy := uy * _mh
	var x := ux * _mw - _mlean * yy + _mbend * uy * uy
	var y := _my + yy
	return _mb + Vector2(x * _mc - y * _ms, x * _ms + y * _mc)


## The same kind of body in a grey of the look (Kit.shade / Kit.dim): a SECONDARY form with the
## body's line — a helmet, a coat, a hump. Like every blob it becomes the one at() answers for.
static func part(ci: CanvasItem, shape: PackedVector2Array, base: Vector2, half_w: float, height: float,
		col: Color, sq2: Vector2 = Vector2.ONE, lean: float = 0.0, bend: float = 0.0, rot: float = 0.0) -> void:
	_blob(ci, shape, base, half_w, height, sq2, lean, bend, rot, line if solid else col, line)


## A designed OBJECT (a shield, a hat, a paper charm): an outline built once (Kit.drawn /
## Ink.closed_curve), laid at `o` on the basis (bx, by) — point = o + bx * x + by * y — filled with
## `col` and drawn in the body's line. It must be star-convex around `centre` (its own coords).
static func thing(ci: CanvasItem, pts: PackedVector2Array, o: Vector2, bx: Vector2, by: Vector2,
		col: Color, centre: Vector2 = Vector2.ZERO) -> void:
	Ink.form(ci, pts, o, bx, by, line if solid else col, line, lw, centre, FILL_SKIP)


## A stick body (Rig joints) in the enemy line with a white knock-out edge. `head`: Rig.HEAD_AUTO a
## filled head, Rig.HEAD_NONE no head at all (the enemy draws its own helmet / hood there) — only
## the hero has a bare white head. A struck frame is drawn bold.
static func figure(ci: CanvasItem, j: Rig.Joints, head: int = Rig.HEAD_AUTO) -> void:
	var w := lw * j.s * (1.4 if solid else (1.12 if hurt else 1.0))
	Rig.draw(ci, j, line, Pal.LIGHT, 2.0, Color(0, 0, 0, 0), w, head)


# --- details ---------------------------------------------------------------------------------------------

## Two dot eyes ON THE LAST BLOB, placed in its unit coords: centred on (ux, uy), `ugap` apart
## (as a share of the body's half width), radius `r` px. They squash, lean and bend with the body
## and so never leave it. They blink, drift toward the hero and change with the mood
## (AUTO = Kit.mood): CALM dots · ANGRY slanted slits · SHUT flat lines · OUCH > <.
## Put them forward of the middle (ux > 0): that is what shows which way the body faces.
static func eyes(ci: CanvasItem, ux: float = 0.3, uy: float = -0.5, ugap: float = 0.44, r: float = 2.8,
		m: int = AUTO, col: Color = Color(0, 0, 0, 0)) -> void:
	var a := at(ux - ugap * 0.5, uy)
	var b := at(ux + ugap * 0.5, uy)
	_eyes(ci, a, b, r, m, col)


## The same eyes at a point in figure space, `gap` px apart (heads of Rig figures, anything that
## is not a blob). `col` overrides Kit.mark — pass Pal.LIGHT for eyes on a solid shape.
static func eyes_px(ci: CanvasItem, c: Vector2, gap: float = 10.0, r: float = 2.8, m: int = AUTO,
		col: Color = Color(0, 0, 0, 0)) -> void:
	_eyes(ci, c + Vector2(-gap * 0.5, 0.0), c + Vector2(gap * 0.5, 0.0), r, m, col)


static func _eyes(ci: CanvasItem, a: Vector2, b: Vector2, r: float, m: int, col: Color) -> void:
	var mm := mood if m == AUTO else m
	var k := mark if col.a <= 0.0 else col
	if mm == CALM or mm == ANGRY:
		var drift := look * minf(r * 0.5, 1.6)
		a += drift
		b += drift
	_eye(ci, a, r, mm, -1.0, k)
	_eye(ci, b, r, mm, 1.0, k)


static func _eye(ci: CanvasItem, p: Vector2, r: float, mm: int, side: float, col: Color) -> void:
	match mm:
		ANGRY:
			# narrowed, the inner end lower:  \ /
			Ink.stroke(ci, p + Vector2(-side * r * 0.85, r * 0.55), p + Vector2(side * r * 0.95, -r * 0.6), r * 1.1, col)
		SHUT:
			Ink.stroke(ci, p + Vector2(-r * 1.2, 0.0), p + Vector2(r * 1.2, 0.0), maxf(r * 0.8, 1.6), col)
		OUCH:
			# squeezed shut:  > <
			var w := maxf(r * 0.8, 1.6)
			var tip := p + Vector2(-side * r * 0.9, 0.0)
			Ink.stroke(ci, tip, p + Vector2(side * r * 1.1, -r * 1.1), w, col)
			Ink.stroke(ci, tip, p + Vector2(side * r * 1.1, r * 1.1), w, col)
		_:
			if blink:
				Ink.stroke(ci, p + Vector2(-r, 0.0), p + Vector2(r, 0.0), maxf(r * 0.8, 1.6), col)
			else:
				Ink.disc(ci, p, r, col)


## A stroke in the body's line (legs, arms, antennae, a held stick). `w` < 0 = Kit.lw.
static func stroke(ci: CanvasItem, a: Vector2, b: Vector2, w: float = -1.0) -> void:
	Ink.stroke(ci, a, b, lw if w < 0.0 else w, line)


## A curved stroke from `a` to `b` pulled toward `ctrl` (tails, bent arms, whiskers). `w1` >= 0
## tapers it toward `b`.
static func curve(ci: CanvasItem, a: Vector2, ctrl: Vector2, b: Vector2, w: float = -1.0, w1: float = -1.0) -> void:
	var n := 9
	if _buf.size() < n:
		_buf.resize(n)
	for i in n:
		var u := float(i) / float(n - 1)
		_buf[i] = a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)
	Ink.path(ci, _buf, lw if w < 0.0 else w, line, w1, n)


## A short curved mark ON a body (a fold, a seam, a shine) in the mark colour, a little lighter than
## the contour. Two or three per body, no more.
static func tick(ci: CanvasItem, a: Vector2, ctrl: Vector2, b: Vector2, w: float = -1.0) -> void:
	var n := 4
	if _buf.size() < n:
		_buf.resize(n)
	for i in n:
		var u := float(i) / float(n - 1)
		_buf[i] = a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)
	Ink.path(ci, _buf, lw * 0.74 if w < 0.0 else w, mark, -1.0, n, false)


## A drawn leg in the body's line: from `hip` down to `foot` with a soft knee (it bows `bow` px
## forward) and a small foot that points `toe` px forward.
static func leg(ci: CanvasItem, hip: Vector2, foot: Vector2, toe: float = 4.5, bow: float = 2.5) -> void:
	var n := 4
	if _buf.size() < n:
		_buf.resize(n)
	var ctrl := (hip + foot) * 0.5 + Vector2(bow * 2.0, 0.0)
	for i in n:
		var u := float(i) / float(n - 1)
		_buf[i] = hip.lerp(ctrl, u).lerp(ctrl.lerp(foot, u), u)
	Ink.path(ci, _buf, lw, line, -1.0, n, false)          # the body covers the hip, the ankle is a round joint
	Ink.disc(ci, foot, lw * 0.5, line)
	if toe != 0.0:
		var tip := foot + Vector2(toe, 0.0)
		Ink.seg(ci, foot, tip, lw, line)
		Ink.disc(ci, tip, lw * 0.5, line)


## An outlined oval turned to `ax` (unit): OUTER radii `ra` along it and `rb` across. Heads and
## fists — a compass circle looks machine-made, an oval looks drawn.
static func oval(ci: CanvasItem, c: Vector2, ax: Vector2, ra: float, rb: float) -> void:
	oval_line(ci, c, ax, ra, rb)
	oval_fill(ci, c, ax, ra, rb)


static func oval_line(ci: CanvasItem, c: Vector2, ax: Vector2, ra: float, rb: float) -> void:
	Ink.oval(ci, c, ax, ra, rb, line)


static func oval_fill(ci: CanvasItem, c: Vector2, ax: Vector2, ra: float, rb: float) -> void:
	if rb - lw > 0.4 and ra - lw > 0.4:
		Ink.oval(ci, c, ax, ra - lw, rb - lw, fill)


## A dot ON the body (a nostril, a button, a third eye) in the mark colour.
static func dot(ci: CanvasItem, p: Vector2, r: float) -> void:
	Ink.disc(ci, p, r, mark)


## One eye at a point in figure space (side-view creatures show one). `side` slants the ANGRY slit:
## +1 = the eye nearer the front.
static func eye_px(ci: CanvasItem, p: Vector2, r: float = 2.8, m: int = AUTO, col: Color = Color(0, 0, 0, 0), side: float = 1.0) -> void:
	var mm := mood if m == AUTO else m
	var k := mark if col.a <= 0.0 else col
	if mm == CALM or mm == ANGRY:
		p += look * minf(r * 0.5, 1.6)
	_eye(ci, p, r, mm, side, k)


## Fill the following shapes with `fill_c` and draw the marks on them in `mark_c` — the DANGER blink
## of a lit bomb, a fist heating up. Call with no arguments to put the body's own colours back.
## Does nothing on a struck / dying frame (the solid silhouette wins).
static func paint(fill_c: Color = Pal.LIGHT, mark_c: Color = Pal.DARK) -> void:
	if not solid:
		fill = fill_c
		mark = mark_c


## An outlined capsule from `a` to `b`: OUTER width `w0` at a and `w1` at b (w1 < 0 = the same).
## Thick limbs, barrels, a slab seen edge-on.
static func tube(ci: CanvasItem, a: Vector2, b: Vector2, w0: float, w1: float = -1.0) -> void:
	tube_line(ci, a, b, w0, w1)
	tube_fill(ci, a, b, w0, w1)


## The two halves of tube(), for welding parts into one outline: every part's line first, then
## every part's fill.
static func tube_line(ci: CanvasItem, a: Vector2, b: Vector2, w0: float, w1: float = -1.0) -> void:
	Ink.taper(ci, a, b, w0, w0 if w1 < 0.0 else w1, line)


static func tube_fill(ci: CanvasItem, a: Vector2, b: Vector2, w0: float, w1: float = -1.0) -> void:
	var i0 := w0 - lw * 2.0
	var i1 := (w0 if w1 < 0.0 else w1) - lw * 2.0
	if i0 > 0.8 or i1 > 0.8:
		Ink.taper(ci, a, b, maxf(i0, 0.4), maxf(i1, 0.4), fill)


## An outlined disc of OUTER radius `r` (fists, shells, joints).
static func ball(ci: CanvasItem, c: Vector2, r: float) -> void:
	Ink.disc(ci, c, r, line)
	if r - lw > 0.4:
		Ink.disc(ci, c, r - lw, fill)


static func ball_line(ci: CanvasItem, c: Vector2, r: float) -> void:
	Ink.disc(ci, c, r, line)


static func ball_fill(ci: CanvasItem, c: Vector2, r: float) -> void:
	if r - lw > 0.4:
		Ink.disc(ci, c, r - lw, fill)


## Two short legs under a body whose underside is `leg` px above the ground: they step with
## `walk` (radians — add distance_moved * ~0.2 per tick; a constant stands still). Draw them BEFORE
## the body and stand the body on Vector2(0, -leg).
static func legs(ci: CanvasItem, spread: float, leg: float, walk: float, reach: float = 6.0) -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var ph := walk + (PI if i == 1 else 0.0)
		var foot := Vector2(s * spread + sin(ph) * reach, -maxf(0.0, cos(ph)) * leg * 0.45)
		Ink.stroke(ci, Vector2(s * spread, -leg - lw), foot, lw, line)


# --- drawn bodies: the pictures of tools/fx/foes ----------------------------------------------------------

const PIC := 50.0                  # a picture's radius (100 px of its page) is this many px of the game

static var A_EYE := Brush.art(&"foes", &"eye")               # a dot of ink
static var A_EYE_LIGHT := Brush.art(&"foes", &"eye_light")   # a white one, for a dark face
static var _po: Vector2 = Vector2.ZERO        # the last picture's mapping (for on())
static var _pax: Vector2 = Vector2.RIGHT
static var _pay: Vector2 = Vector2.DOWN


## A DRAWN BODY standing on `base`: drawing `frame` (its pose) by hand `hand` of the run `a`. sq2, lean and rot act on it as on
## blob(): squash on top of the frame's own, the top moved forward by `lean` px per px of height, turned about its feet.
## The middle tone is Kit.shade (or `col`). Struck, its line is thrown out on the side the blow went; on a solid frame it is one
## flat shape like everything else. on() then answers for this picture.
static func pic(ci: CanvasItem, a: Brush.Art, frame: int = 0, hand: int = 0, base: Vector2 = Vector2.ZERO, sq2: Vector2 = Vector2.ONE,
		lean: float = 0.0, rot: float = 0.0, col: Color = Color(0, 0, 0, 0)) -> void:
	var s := sq * sq2
	if mo != null and ci == who and not free:
		var sl := mo.settle(a, frame, s.x, s.y, lean, rot, base.x, base.y)
		if sl != null and sl.live:
			var o := sl.off
			s += Vector2(o[0], o[1])
			lean += o[2]
			rot += o[3]
			base += Vector2(o[4], o[5])
	if mo != null and ci == who:
		lean += tilt
	var ax := Vector2(PIC * s.x, 0.0)
	var ay := Vector2(-lean * PIC * s.y, PIC * s.y)
	if rot != 0.0:
		ax = ax.rotated(rot)
		ay = ay.rotated(rot)
	_po = base
	_pax = ax / PIC
	_pay = ay / PIC
	if _tear:
		_tear = false
		if not solid:
			Brush.stamp(ci, a, frame, hand, base + _hdir * 2.8 + Vector2(0.0, 0.8), ax * 1.05, ay * 1.04, line, Brush.FLAT)
	if solid:
		Brush.stamp(ci, a, frame, hand, base, ax, ay, line, Brush.FLAT)
	else:
		Brush.stamp(ci, a, frame, hand, base, ax, ay, shade if col.a <= 0.0 else col, Brush.FOE)


## The point (x, y) of the last pic(), given in the px it was drawn with (feet = 0, 0), in figure space.
static func on(x: float, y: float) -> Vector2:
	return _po + _pax * x + _pay * y


## Drawn eyes on the page of the picture that was placed last: they are black like everybody's.
static func pic_eyes(ci: CanvasItem, a: Brush.Art, frame: int) -> void:
	if not solid:
		Brush.stamp(ci, a, frame, 0, _po, _pax * PIC, _pay * PIC, mark)


## A drawn THING of its own (a weapon, a hat, an arm, what it throws): its page's middle on `at`, its right turned to `dir`,
## `k` times its size; `flip` mirrors it across `dir`. Does not change what on() answers for.
static func prop(ci: CanvasItem, a: Brush.Art, frame: int, hand: int, at: Vector2, dir: Vector2 = Vector2.RIGHT, k: float = 1.0,
		flip: bool = false, col: Color = Color(0, 0, 0, 0)) -> void:
	if mo != null and ci == who and not free:
		var sl := mo.settle(a, frame, k, 1.0, 0.0, dir.angle(), at.x, at.y)
		if sl != null and sl.live:
			var o := sl.off
			k += o[0]
			dir = dir.rotated(o[3])
			at += Vector2(o[4], o[5])
	if solid:
		Brush.put(ci, a, frame, hand, at, dir, PIC * k, line, Brush.FLAT, 1.0, flip)
	else:
		Brush.put(ci, a, frame, hand, at, dir, PIC * k, shade if col.a <= 0.0 else col, Brush.FOE, 1.0, flip)


## Which of `n` hands is up: the same pose drawn anew `rate` times a second, so the line lives. Every body on its own beat.
## (Slow: twenty lines that all twitch are the first thing that makes a field restless.)
const BOIL_CALM := 0.6

static func boil(n: int, rate: float = 4.0) -> int:
	return int(t * rate * BOIL_CALM + phase * 5.0) % n


enum Eye { BALL, SLEEPY, WIDE, DOT, LIGHT }

## Its two EYES on the last pic(), centred on its point (x, y), `gap` px apart, `r` px in radius. BALL = a dot of ink that drifts
## to where the hero is, SLEEPY = the same under a heavy lid, WIDE = startled: a bigger one, LIGHT = white, for a face that is
## dark, DOT = two dabs that stay where they are. The mood does the rest: cross when it
## is about to strike, shut when stunned, squeezed when hurt; they blink. `gap` 0 = one eye.
static func eyes_on(ci: CanvasItem, x: float, y: float, gap: float = 11.0, r: float = 5.0, kind: int = Eye.BALL, m: int = AUTO) -> void:
	if solid:
		return
	var mm := mood if m == AUTO else m
	if kind == Eye.DOT:
		if gap <= 0.0:
			_eye(ci, on(x, y) + (look * minf(r * 0.5, 1.6) if mm <= ANGRY else Vector2.ZERO), r, mm, 1.0, mark)
		else:
			_eyes(ci, on(x - gap * 0.5, y), on(x + gap * 0.5, y), r, mm, mark)
		return
	if gap > 0.0:
		_ball(ci, on(x - gap * 0.5, y), r, kind, mm, false)
	_ball(ci, on(x + gap * 0.5, y), r, kind, mm, gap > 0.0)


static func _ball(ci: CanvasItem, p: Vector2, r: float, kind: int, mm: int, front: bool) -> void:
	var f := 0
	match mm:
		ANGRY: f = 1
		SHUT: f = 2
		OUCH: f = 3
		_: f = 2 if blink else (4 if kind == Eye.SLEEPY else (5 if kind == Eye.WIDE else 0))
	# (a drawn eye is 9.9 px in radius) the front one of two is mirrored: brows meet, squeezed lids point at each other
	var k := PIC * r / 9.9
	if f == 0 or f == 1 or f == 4 or f == 5:
		# the whole dot goes where it looks
		p += Vector2(look.x * r * 0.32, (look.y if f == 0 or f == 5 else maxf(look.y, 0.0) * 0.5) * r * 0.26)
	Brush.stamp(ci, A_EYE_LIGHT if kind == Eye.LIGHT else A_EYE, f, 1 if front else 0, p, Vector2(-k if front else k, 0.0), Vector2(0.0, k), mark)


# --- acting ----------------------------------------------------------------------------------------------

## Idle breathing for the body begin() was called for.
static func breathe(amp: float = 0.035, rate: float = 3.1) -> Vector2:
	var s := sin(t * rate + phase)
	return Vector2(1.0 - s * amp * 0.7, 1.0 + s * amp)


## Anticipation: sink and widen as u goes 0 → 1.
static func crouch(u: float, depth: float = 0.22) -> Vector2:
	var k := Mx.ease(Mx.E.OUT_QUAD, clampf(u, 0.0, 1.0)) * depth
	return Vector2(1.0 + k * 0.85, 1.0 - k)


## Volume-keeping stretch: k > 0 tall and thin, k < 0 flat and wide.
static func stretch(k: float) -> Vector2:
	var y := maxf(1.0 + k, 0.2)
	return Vector2(1.0 / sqrt(y), y)


## The stretch of a jump at phase u: long at take-off and just before landing, round at the apex.
static func hop(u: float, power: float = 0.3) -> Vector2:
	return stretch(absf(cos(clampf(u, 0.0, 1.0) * PI)) * power - power * 0.12)


## Struck: how far the top of the body is left behind by the knock-back — a `lean` for blob()
## (0 while it is not staggered). Hit from the front it rocks back, from behind it pitches forward.
static func recoil(e: Enemy, most: float = 0.4) -> float:
	if e.stagger_t <= 0.0 or e.dying_t >= 0.0 or e.preview:
		return 0.0
	return clampf(-e.push.x * e.facing / 1100.0, -most, most)


## A decaying wobble: 1 at time 0, swinging through 0 and dying away.
static func spring(time: float, hz: float = 4.0, damping: float = 7.0) -> float:
	return exp(-damping * maxf(time, 0.0)) * cos(TAU * hz * maxf(time, 0.0))


# --- walking -----------------------------------------------------------------------------------------------

## `n` legs that WALK: a foot stands still on the floor while the body passes over it and is then lifted and set down ahead, any way
## it goes (Gait.walk). The legs come out of the body `hip` px above the floor, the feet stand `spread` px apart from the first to the
## last, a step is `stride` px long (about 0.8 x hip for short legs) and `lift` px high. `toe` = length of the shoe, `bow` = how far the knee
## is out even when the leg is straight (- = backwards, a bird's). Before the body, in its line; every frame, also while it stands.
static func walk(ci: CanvasItem, n: int, hip: float, spread: float, stride: float, lift: float, toe: float = 4.5, bow: float = 1.5) -> void:
	for i in n:
		var at := foot(i, n, spread, stride, lift)
		var top := Vector2((float(i) / float(n - 1) - 0.5) * spread * 0.75 if n > 1 else 0.0, -hip)
		leg(ci, top, at, toe, bow + knee(top, at, hip) * (1.0 if bow >= 0.0 else -1.0))


## How far a knee sticks out for a leg from `top` to `at` that is `long` px when straight.
static func knee(top: Vector2, at: Vector2, long: float) -> float:
	return 0.32 * sqrt(maxf(0.0, long * long - top.distance_squared_to(at)))


## Where foot `i` of `n` is, in figure space (for legs, claws or boots of another make: Kit.leg, Kit.prop …).
static func foot(i: int, n: int, spread: float, stride: float, lift: float) -> Vector2:
	if mo == null:
		return Vector2(((float(i) / float(n - 1) - 0.5) if n > 1 else 0.0) * spread, 0.0)
	var k := who.draw_scale
	mo.walk(who.position, n, spread, stride, k, who.z > 1.0)
	var v := mo._feet[i] - who.position
	var w := mo.face
	return Vector2(v.x / (w * k), v.y / k - mo.air[i] * lift)


## What the steps do to the body over those feet (call it after walk() / foot()): x = px it rises in the middle of a step, y = radians
## it rolls over the foot that stands. Give them to pic(): base.y - x, rot + y.
static func gait(rise: float = 2.5, roll: float = 0.05) -> Vector2:
	if mo == null or mo.air.is_empty():
		return Vector2.ZERO
	var a := mo.air
	var n := a.size()
	var up := 0.0
	var over := 0.0
	for i in n:
		up += a[i]
		over += a[i] if i % 2 == 0 else -a[i]
	var few := 1.0 if n < 3 else 2.0 / float(n)
	return Vector2(up * few * rise, over * few * roll)


## How far the step that is being taken is, 0 … 1; 1 while all feet stand (a pigeon's head goes forward with the step and then waits).
static func beat() -> float:
	if mo != null:
		for s in mo._step:
			if s >= 0.0:
				return s
	return 1.0


# --- building outlines (call ONCE, keep the result in a static var) -----------------------------------------

## An outline of your own, DRAWN through a few hand-placed points (unit coords like the stock ones:
## x -1..1, y 0 on the ground up to -1; +x is the way the body faces). The curve passes through every
## point and stays soft between them, so a bump, a sag or a heavier side is one number. Keep it
## star-convex around (0, -0.5) — every point must be visible from the middle of the body.
static func drawn(ctrl: PackedVector2Array, n: int = PTS) -> PackedVector2Array:
	return resample(Ink.closed_curve(ctrl, 16), n, 9.0)


## A rounded body: widest at `belly` (0 = on the ground, 0.5 = the middle) of its height.
## `top_pow` / `bot_pow` shape the two halves: 2 = round, higher = boxier (flat top / flat bottom).
static func round_shape(belly: float, top_pow: float, bot_pow: float, n: int = PTS) -> PackedVector2Array:
	var dense := PackedVector2Array()
	var m := 720
	for i in m:
		var a := TAU * float(i) / float(m)
		var c := cos(a)
		var s := sin(a)
		var p := top_pow if s < 0.0 else bot_pow
		var x := signf(c) * pow(absf(c), 2.0 / p)
		var y := signf(s) * pow(absf(s), 2.0 / p)
		dense.append(Vector2(x, -belly + y * ((1.0 - belly) if s < 0.0 else belly)))
	return resample(dense, n)


## A teardrop: round below, a soft point on top (a real spike would poke out of the even line).
static func drop_shape(n: int = PTS) -> PackedVector2Array:
	var dense := PackedVector2Array()
	var m := 720
	var widest := 0.0
	for i in m:
		var a := TAU * float(i) / float(m)
		var x := sin(a) * pow(absf(sin(a * 0.5)), 0.8)
		widest = maxf(widest, absf(x))
		dense.append(Vector2(x, -0.5 - 0.5 * cos(a)))
	for i in m:
		dense[i].x /= widest
	return resample(dense, n)


## A polygon with rounded corners (`rad` = share of the shorter neighbouring edge each corner eats,
## 0..0.5). Corners in unit coords, in order around the shape.
static func rounded(corners: PackedVector2Array, rad: float = 0.2, n: int = PTS) -> PackedVector2Array:
	var dense := PackedVector2Array()
	var cn := corners.size()
	var k := clampf(rad, 0.0, 0.5)
	for i in cn:
		var p := corners[i]
		var a := corners[(i - 1 + cn) % cn]
		var b := corners[(i + 1) % cn]
		var r := minf(p.distance_to(a), p.distance_to(b)) * k
		var p0 := p + (a - p).normalized() * r
		var p1 := p + (b - p).normalized() * r
		for q in 33:
			var u := float(q) / 32.0
			dense.append(p0.lerp(p, u).lerp(p.lerp(p1, u), u))
		# the straight run to the next corner, densely, so the resampler can place points on it
		var rb := minf(b.distance_to(p), b.distance_to(corners[(i + 2) % cn])) * k
		var nxt := b + (p - b).normalized() * rb
		for q in range(1, 24):
			dense.append(p1.lerp(nxt, float(q) / 24.0))
	return resample(dense, n)


## About `n` points along a closed outline, placed where the line TURNS (so curves stay round at
## any size) with a share spread along its length (so straight runs can still bend). A vertex
## that turns more than `sharp` radians is a real corner and is kept exactly.
static func resample(pts: PackedVector2Array, n: int, sharp: float = 0.6) -> PackedVector2Array:
	var m := pts.size()
	var cost := PackedFloat32Array()
	cost.resize(m)
	var hard := PackedByteArray()
	hard.resize(m)
	var total := 0.0
	for i in m:
		var a := pts[(i - 1 + m) % m]
		var b := pts[i]
		var turn := absf((b - a).angle_to(pts[(i + 1) % m] - b))
		hard[i] = 1 if turn > sharp else 0
		# the cost of arriving at point i: the turn made there + the length walked to it
		cost[i] = (0.0 if turn > sharp else turn * 1.6) + a.distance_to(b) * 0.55
		total += cost[i]
	var out := PackedVector2Array()
	var gap := total / float(n)
	var want := 0.0
	var run := 0.0
	for i in m:
		var a := pts[(i - 1 + m) % m]
		var b := pts[i]
		var c := cost[i]
		while want <= run + c and out.size() < n + 8:
			out.append(a.lerp(b, (want - run) / maxf(c, 0.000001)))
			want += gap
		run += c
		if hard[i] == 1:
			if out.size() > 0 and want - run > gap * 0.7:
				out[out.size() - 1] = b          # the point just placed is nearly on the corner: move it there
			else:
				out.append(b)
			want = run + gap
	# no doubled points (the walk can land on the start again, or twice on a corner)
	var clean := PackedVector2Array()
	for q in out:
		if clean.is_empty() or q.distance_squared_to(clean[clean.size() - 1]) > 0.000004:
			clean.append(q)
	if clean.size() > 3 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.000004:
		clean.remove_at(clean.size() - 1)
	return clean
