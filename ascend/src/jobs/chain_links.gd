extends RefCounted
## One DRIVEN chain of square links (사슬꾼). Load with preload — no class_name.
##
## The chain lives in screen space and every node IS a link: node 0 is the weight, the last node
## is the link that has just come out of the fist. Links are rigid — one LINK apart, always — so
## the chain gets longer by letting a new link out of the hand (pay) and shorter by taking one
## back in, never by stretching.
##
## While a swing drives it (`drive` = 1) the weight sits exactly on the point the job gives — the
## authored arc that is also the hit area — and every link in between is carried by its own
## inertia: the middle lags behind the arc, bows, and whips through when the weight stops.
## With `drive` = 0 the weight is free: the chain hangs from the fist, swings with the hero's
## steps and comes to rest by itself. Nothing is ever reset between the two, so an action can
## start or end on any frame without a pop.
##
## Use:  advance() once per shown frame, then layout(); the job draws lk / ld with link() / block().
## No allocations after _init.

const MAX_N := 64              # links: 긴 사슬 at the area cap, awakened, still reaches
const LINK := 10.5            # px between link centres
const SIDE := 7.0             # half side of a link square (every second link: the ones seen face on)
const BAR := 3.6              # ink width of the links between them (seen edge on)
const GRAV := 2400.0          # px/s² for a free chain (screen-down)
const SUB_H := 1.0 / 240.0    # longest sub-step
const MAX_SUB := 6
const REEL := 150.0           # px/s: how fast the fist takes a free chain back in (a faster pull throws the weight up)
const TOPPLE := 3000.0        # px/s²: sideways fall of links that stand on end (rigid links cannot fold, so they tip over)
const JUMP := 130.0           # the hand moved further than this in one step: a cut (blink), not motion

var m: int = 0                # nodes in use: pts[0] the weight ... pts[m - 1] the link at the fist
var pts := PackedVector2Array()
var old := PackedVector2Array()
var live: bool = false
var rem: float = LINK         # rest length fist → pts[m - 1]  (0 .. LINK: the link coming out)
var head: float = LINK        # rest length weight → first link
var hand := Vector2.ZERO
var goal := Vector2.ZERO
var pin: float = 0.0          # the drive of the last step

# what layout() produced: link centres and unit tangents in FIGURE space, weight end first
var lk := PackedVector2Array()
var ld := PackedVector2Array()
var lcount: int = 0
var tip_at := Vector2.ZERO    # the weight, figure space
var tip_dir := Vector2.DOWN   # ... and the way it points (away from the chain)
var fist_k: float = 1.0       # size of the link at the fist (it grows as it comes out)


func _init() -> void:
	pts.resize(MAX_N)
	old.resize(MAX_N)
	lk.resize(MAX_N)
	ld.resize(MAX_N)


## Free length right now: fist → weight along the chain (px).
func reach() -> float:
	return rem + head + float(maxi(m - 2, 0)) * LINK


## (Re)build the chain hanging straight down from `anchor`, `now` px long.
func lay(anchor: Vector2, now: float) -> void:
	var want := clampf(now, head + 1.0, head + float(MAX_N - 2) * LINK)
	var whole := maxi(int(ceil((want - head) / LINK)) - 1, 0)
	m = whole + 2
	rem = want - head - float(whole) * LINK
	var y := rem
	for i in range(m - 1, -1, -1):
		pts[i] = anchor + Vector2(0.0, y)
		old[i] = pts[i]
		y += head if i == 1 else LINK
	hand = anchor
	goal = pts[0]
	pin = 0.0
	live = true


func tip() -> Vector2:
	return pts[0] if m > 0 else hand


## Carry the whole chain along (a blink, a leap): nothing swings.
func shift(by: Vector2) -> void:
	for i in m:
		pts[i] += by
		old[i] += by
	hand += by
	goal += by


## Let the chain out, or take it in, until it is `to` px long. New links appear at the fist.
func pay(to: float, anchor: Vector2) -> void:
	rem += clampf(to, head + 1.0, head + float(MAX_N - 2) * LINK) - reach()
	while rem > LINK and m < MAX_N:
		var prev := pts[m - 1]
		var d := anchor - prev
		var l := d.length()
		var at := prev + d * (LINK / l) if l > 0.001 else prev + Vector2(0.0, -LINK)
		pts[m] = at
		old[m] = at - (prev - old[m - 1])
		m += 1
		rem -= LINK
	while rem <= 0.0 and m > 2:
		m -= 1
		rem += LINK
	rem = clampf(rem, 0.02, LINK)


## A HELD frame (hit-stop, pause): nothing swings, but the fist may still move — the hero walks on
## through a freeze, or is thrown into his hurt pose on the very frame the world stops. The chain is
## led along by the hand, link after link, so it never hangs in the air a hand's width from the fist.
func follow(anchor: Vector2) -> void:
	if not live or m < 2:
		return
	var jump := anchor - hand
	if jump.length_squared() < 0.01:
		return
	if jump.length() > JUMP:
		shift(jump)
		return
	hand = anchor
	var was := pts[0]
	var prev := anchor
	for i in range(m - 1, -1, -1):
		var want := rem if i == m - 1 else (head if i == 0 else LINK)
		var d := pts[i] - prev
		var l := d.length()
		var at := prev + d * (want / l) if l > 0.0001 else prev + Vector2(0.0, want)
		old[i] += at - pts[i]
		pts[i] = at
		prev = at
	goal += pts[0] - was


## Advance by `dt` world seconds.
##   anchor     the hand, screen space
##   tip_goal   where the weight has to be at the END of this step (used as far as `drive` says)
##   drive      0 free .. 1 the weight is on tip_goal
##   want_len   the free length the hand lets out (eased; a driven weight always gets what it needs)
##   floor_y    the ground: no link sinks below this line
func advance(anchor: Vector2, dt: float, tip_goal: Vector2, drive: float, want_len: float, floor_y: float) -> void:
	if not live:
		lay(anchor, want_len)
	var jump := anchor - hand
	if jump.length() > JUMP:
		shift(jump)
	if dt <= 0.0:
		follow(anchor)
		return
	if pin < 0.02:
		goal = tip_goal             # it was free: there is no "previous goal" to come from
	var k := clampi(int(ceil(dt / SUB_H)), 1, MAX_SUB)
	var h := dt / float(k)
	var a0 := hand
	var g0 := goal
	# a weight that flies carries the chain; one that has stopped lets it fall
	var fast := clampf(goal.distance_to(tip_goal) / dt / 700.0, 0.0, 1.0) * drive
	var floor_at := maxf(floor_y, anchor.y + 1.0)       # a fallen hero's fist lies on the ground itself
	if drive > 0.5:
		floor_at = maxf(floor_at, tip_goal.y + 2.0)
	# out at once, in quickly while it is swung (a landed weight must not leave a heap), slowly at rest
	var rate := 26.0
	if want_len < reach():
		rate = 48.0 if drive > 0.5 else 10.0
	var ease_len := 1.0 - exp(-rate * h)
	for s in k:
		var u := float(s + 1) / float(k)
		var a := a0.lerp(anchor, u)
		var now := reach()
		var to := now + (want_len - now) * ease_len
		if drive <= 0.5 and to < now:
			to = maxf(to, now - REEL * h)
		pay(to, a)
		_sub(a, g0.lerp(tip_goal, u), drive, fast, h, floor_at)
	hand = anchor
	goal = tip_goal
	pin = drive


func _sub(a: Vector2, g: Vector2, drive: float, fast: float, h: float, floor_y: float) -> void:
	var keep := exp(-lerpf(3.0, 5.5, drive) * h)        # air drag: more of it while swung, so the middle lags
	var fall := GRAV * lerpf(1.0, 0.08, fast) * h * h
	for i in m:
		var p := pts[i]
		var v := (p - old[i]) * keep
		old[i] = p
		pts[i] = Vector2(p.x + v.x, p.y + v.y + fall)
	var pinned := drive > 0.5
	if not pinned:
		# a free chain never balances on end
		var tip_over := TOPPLE * h * h
		for i in m:
			var up := pts[i] - (pts[i + 1] if i < m - 1 else a)
			if up.y < 0.0:
				var l0 := up.length()
				if l0 > 0.001:
					pts[i] = Vector2(pts[i].x + (tip_over if up.x >= 0.0 else -tip_over) * (-up.y / l0), pts[i].y)
	if drive > 0.0:
		pts[0] = pts[0].lerp(g, drive)
		var need := a.distance_to(pts[0]) * 1.012 + 2.0
		if need > reach():
			pay(need, a)                # the fist lets out what the swing asks for: links never stretch
	var last := m - 1
	# relax: every pair wants to be exactly its length apart (the weight is the heavy end)
	for it in 3:
		var dh := pts[last] - a
		var lh := dh.length()
		if lh > 0.0001:
			pts[last] = a + dh * (rem / lh)
		for i in range(last, 0, -1):
			var d := pts[i - 1] - pts[i]
			var l := d.length()
			if l < 0.0001:
				continue
			var c := d * ((l - (head if i == 1 else LINK)) / l)
			if i == 1:
				if pinned:
					pts[i] += c
				else:
					pts[i] += c * 0.75
					pts[i - 1] -= c * 0.25
			else:
				pts[i] += c * 0.5
				pts[i - 1] -= c * 0.5
	# no kinks: a light pull of every link toward the middle of its neighbours
	for i in range(1, last):
		pts[i] += ((pts[i - 1] + pts[i + 1]) * 0.5 - pts[i]) * 0.2
	# exact lengths: out from the fist, then (swung) back from the weight. What is left over ends
	# up in the link at the fist, inside the hand.
	var d3 := pts[last] - a
	var l3 := d3.length()
	if l3 > 0.0001:
		pts[last] = a + d3 * (rem / l3)
	else:
		pts[last] = a + Vector2(0.0, rem)
	var stop := 1 if pinned else 0
	for i in range(last - 1, stop - 1, -1):
		var d4 := pts[i] - pts[i + 1]
		var l4 := d4.length()
		if l4 > 0.0001:
			pts[i] = pts[i + 1] + d4 * ((head if i == 0 else LINK) / l4)
	if pinned:
		for i in range(1, m):
			var d2 := pts[i] - pts[i - 1]
			var l2 := d2.length()
			if l2 > 0.0001:
				pts[i] = pts[i - 1] + d2 * ((head if i == 1 else LINK) / l2)
	for i in range(stop, m):
		if pts[i].y > floor_y:
			pts[i] = Vector2(pts[i].x, floor_y)
			old[i] = Vector2(old[i].x + (pts[i].x - old[i].x) * 0.35, old[i].y)      # it drags on the floor


## The links as they are drawn, in figure space (`origin` = the hero's feet on screen, x mirrored
## by `face`, `zoff` = his height off the ground). Each link is turned along its two neighbours.
## A chain in full flight is measured from the weight inward, and what does not come out even used to show
## as a hole between the fist and the first link (up to 20 px, more on a long chain): here it is shared out
## over all the links, about a pixel each. Only the picture moves; the simulation keeps its own points.
func layout(origin: Vector2, face: float, zoff: float) -> void:
	lcount = 0
	if m < 2:
		return
	var tw := pts[0]
	tip_at = Vector2((tw.x - origin.x) * face, tw.y - origin.y + zoff)
	var td := tw - pts[1]
	if td.length_squared() > 0.0001:
		td = td.normalized()
		tip_dir = Vector2(td.x * face, td.y)
	var gap := hand - pts[m - 1]
	var far := gap.length()
	gap = gap * ((far - rem) / far) if far > rem + 0.5 else Vector2.ZERO
	var share := gap / float(m - 1)
	for i in range(1, m):
		var w := pts[i] + share * float(i)
		var t := pts[i - 1] - (pts[i + 1] if i < m - 1 else hand)
		if t.length_squared() < 0.0001:
			t = pts[i - 1] - w
		t = t.normalized() if t.length_squared() > 0.0001 else Vector2.DOWN
		lk[lcount] = Vector2((w.x - origin.x) * face, w.y - origin.y + zoff)
		ld[lcount] = Vector2(t.x * face, t.y)
		lcount += 1
	fist_k = smoothstep(0.0, LINK * 0.6, rem)


# ======== LOOK ========

## One link seen face on: a drawn oval ring (paper inside an ink edge), its long side along the chain.
static func link(ci: CanvasItem, c: Vector2, t: Vector2, half: float, lw: float, ink: Color, paper: Color) -> void:
	var ra := half * 1.1
	var rb := half * 0.8
	Ink.oval(ci, c, t, ra, rb, ink)
	if rb - lw > 0.5:
		Ink.oval(ci, c, t, ra - lw, rb - lw, paper)


## The weight's outline (x = along the chain, away from the fist; y = across): a small iron bell,
## narrow where the chain holds it and round and heavy at the far end.
static var WEIGHT_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-1.22, 0.0), Vector2(-1.02, -0.56), Vector2(-0.1, -0.9), Vector2(0.78, -0.96),
	Vector2(1.24, -0.5), Vector2(1.3, 0.12), Vector2(1.02, 0.84), Vector2(0.2, 0.98),
	Vector2(-0.84, 0.66),
]), 3)
## The one mark on it: a short curved glint.
static var GLINT_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-0.1, -0.46), Vector2(0.42, -0.52), Vector2(0.78, -0.26),
]), 3)


## The weight: solid iron with one paper glint.
static func block(ci: CanvasItem, c: Vector2, t: Vector2, half: float, ink: Color, paper: Color) -> void:
	var u := t * half
	var v := Vector2(-t.y, t.x) * half
	Ink.form(ci, WEIGHT_U, c, u, v, ink, ink, 2.0, Vector2.ZERO, 2)
	Ink.line_form(ci, GLINT_U, c, u, v, 1.9, paper)


## A link seen edge on: one ink stroke that reaches into the rings on either side of it.
static func bar(ci: CanvasItem, c: Vector2, t: Vector2, half: float, ink: Color) -> void:
	Ink.stroke(ci, c - t * (half - BAR * 0.5), c + t * (half - BAR * 0.5), BAR, ink)


## A hanging row from `at` (cards, previews, a coil on a belt): `count` squares with the links
## between them, no simulation.
static func draw_hanging(ci: CanvasItem, at: Vector2, count: int, sway: float, lw: float, ink: Color, paper: Color, weight: float) -> void:
	var c := at
	var t := Vector2(sin(sway), cos(sway))
	var last := c
	for i in count:
		c += t * LINK * (1.0 if i == 0 else 2.0)
		Ink.seg(ci, last, c, BAR, ink)
		link(ci, c, t, SIDE, lw, ink, paper)
		last = c
		t = Vector2(sin(sway * (1.0 + 0.25 * float(i + 1))), cos(sway * (1.0 + 0.25 * float(i + 1))))
	if weight > 0.0:
		var w := c + t * (LINK + weight)
		Ink.seg(ci, c, w, BAR, ink)
		link(ci, c, t, SIDE, lw, ink, paper)
		block(ci, w, t, weight, ink, paper)
