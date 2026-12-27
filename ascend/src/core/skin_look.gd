class_name SkinLook
## How the hero looks with his skins on (Skins). hero() is the one call every place that draws the HERO goes through:
## the fight (Player._draw) and the pictures of the menus (UiKit.figure). Enemies and effects never come here.
##
##   hero(ci, job, j, dress, …)   the bare figure in his colours and shoes, and his face. The job's back layer goes
##                                under it and the job's hat and weapon over it, as ever (the caller draws those)
##   face(ci, j)                  the face again, for a job whose hat is drawn over it (Job.own_face: the knight's
##                                helmet, the ninja's wrap): called from the job's own draw_front

enum { CALM, HURT, FALLEN }               # what his face shows

const NONE := Color(0, 0, 0, 0)


class Dress extends Rig.Dress:
	var face := &""
	var shoes := &""
	var body := &""
	var trail := &""
	var plain := true                     # nothing of the figure itself is changed (a trail does not count)
	var line := Pal.LIGHT                 # the halo he is cut free with ...
	var ow := 2.0
	var pen := -1.0                       # ... and his own line (-1 = Rig.LW)
	var shift := false                    # his colours run through his body
	var dirty := false                    # `cols` holds a flash: his own colours have to be put back
	# as he is being drawn (hero() sets them)
	var mono := NONE                      # alpha > 0: everything of him in this one colour (the flash of a hit)
	var mood := CALM
	var t := -1.0                         # seconds (< 0: a still picture, nothing blinks or flaps)
	var run := 0.0                        # 0 = he stands .. 1 = he runs at full speed

	func _init(worn: Array[StringName]) -> void:
		face = worn[Skins.FACE]
		shoes = worn[Skins.SHOES]
		body = worn[Skins.BODY]
		trail = worn[Skins.TRAIL]
		plain = face == &"" and shoes == &"" and body == &""
		shod = shoes != &""
		lift = 9.0 if shoes == &"shoes_roller" else 0.0
		SkinLook._colour(self)

	func shoe(ci: CanvasItem, o: Vector2, fw: Vector2, up: Vector2, front: bool) -> void:
		SkinShoes.draw(ci, shoes, o, fw, up, front, t, run, mono)


## The dress he is being drawn in right now. Whoever draws a hero sets it before the job's draw_back (Player._draw,
## UiKit.figure): draw_back and draw_front both read it.
static var now: Dress = null


static func _colour(d: Dress) -> void:
	var c := Pal.DARK
	match d.body:
		&"body_navy": c = Pal.BODY_NAVY
		&"body_green": c = Pal.BODY_GREEN
		&"body_sky": c = Pal.BODY_SKY
		&"body_violet": c = Pal.BODY_VIOLET
		&"body_white":
			# the other way round: a white man in an ink outline
			c = Pal.LIGHT
			d.line = Pal.DARK
			d.ow = 2.7
			d.pen = Rig.LW * 1.12
			d.smear = Pal.DARK
		&"body_rainbow":
			d.shift = true
	d.cols.fill(c)


static func _tone(d: Dress, flash: Color) -> void:
	d.mono = flash
	if flash.a > 0.0:
		d.cols.fill(flash)
		d.dirty = true
	elif d.shift:
		# each part its own colour; they wander on through him, one step every 0.6 s, sliding for the last third of it
		var n := Pal.BODY_RAINBOW.size()
		var u := maxf(d.t, 0.0) / 0.6
		var i := int(u)
		var k := smoothstep(0.66, 1.0, u - float(i))
		for q in 6:
			var a := Pal.BODY_RAINBOW[(i + q) % n]
			var b := Pal.BODY_RAINBOW[(i + q + 1) % n]
			# (round the colour circle, by way of the blues: mixed as red, green and blue the magenta and the green meet in a grey)
			d.cols[q] = a if k <= 0.0 else Color.from_hsv(lerpf(a.h, b.h, k), lerpf(a.s, b.s, k), lerpf(a.v, b.v, k))
	elif d.dirty:
		_colour(d)
		d.dirty = false


## The figure of the hero. `flash` = the one tone he is hit in (alpha 0 = none).
static func hero(ci: CanvasItem, job: Job, j: Rig.Joints, d: Dress, flash: Color = NONE, mood: int = CALM, t: float = -1.0, run: float = 0.0) -> void:
	now = d
	d.mood = mood
	d.t = t
	d.run = run
	if d.plain:
		Rig.draw(ci, j, flash if flash.a > 0.0 else Pal.DARK, Pal.LIGHT, 2.0, Pal.LIGHT, -1.0, Rig.HEAD_RING)
		return
	_tone(d, flash)
	Rig.draw(ci, j, Pal.DARK, d.line, d.ow, Pal.LIGHT, d.pen, Rig.HEAD_RING, d)
	if d.face != &"" and (job == null or not job.own_face):
		face(ci, j)


## Where a low hat sits: with a face on, `lift` px (of a head of radius 11) higher than without, so that it is clear of his eyes.
static func brow(c: Vector2, up: Vector2, lift: float) -> Vector2:
	return c + up * lift if faced() else c


## Has he a face on? (For what a job puts on his head.)
static func faced() -> bool:
	return now != null and now.face != &""


## A fist closed round what it holds, laid over the job's weapon once more: in the colour of that arm, and a white man's
## with his ink edge. `r` = its size. `to` = a stroke from it, `w` wide: the end of his forearm (`arm`: it runs on
## into the arm that is there already), or a thumb.
static func fist(ci: CanvasItem, j: Rig.Joints, front: bool, r: float, to: Vector2 = Vector2.ZERO, w: float = 0.0, arm: bool = false) -> void:
	var h := j.hand(front)
	var col := Pal.DARK
	if now != null and not now.plain:
		col = now.cols[4 if front else 0]
		if now.line != Pal.LIGHT:
			var e := now.ow
			Ink.disc(ci, h, r + e, now.line)
			if arm:
				Ink.seg(ci, h + to, h, w + e * 2.0, now.line)
				to *= 1.4
			elif w > 0.0:
				Ink.stroke(ci, h, h + to, w + e * 2.0, now.line)
	if w > 0.0:
		Ink.stroke(ci, h + to, h, w, col)
	Ink.disc(ci, h, r, col)


## His face, on the head as it stands: x forward, y up from its centre, in px of a head of radius 11.
static func face(ci: CanvasItem, j: Rig.Joints) -> void:
	if now == null or now.face == &"":
		return
	var up := j.head_ax * j.s
	var fw := Vector2(-up.y, up.x)
	var st := sqrt(maxf(j.head_st, 0.2))
	SkinFaces.draw(ci, now.face, j.p[Rig.J_HEAD], fw / st, up * st * st, now.mood, now.t)
