class_name PrismsToys
## Ten prisms that put a TOY on the floor: the RULES of 동그라미 그리기 and the rest of its set. Each is something
## one sees and plays with by running about. Their cards stand in Prisms.LIST, the laws they follow in the
## header of prisms.gd, their drawings in prisms_toys_look.gd (brush pages: tools/fx/toys_prisms.py).

const PRISM := &"prism"

# 동그라미 그리기
const LOOP_LIFE := 5.0              # seconds of running the line stays behind him ...
const LOOP_REST := 0.45             # ... and it fades at this pace while he stands and strikes: his drawing waits for him
const LOOP_LEN := 1000.0            # ... and never longer than this
const LOOP_STEP := 13.0             # px between two points of it
const LOOP_MAX := 160               # points at most (a very fast hero loses the oldest ones a little sooner)
const LOOP_JUMP := 330.0            # he was put somewhere else: that is no way he ran
const LOOP_GAP := 76.0              # the ends snap together from this far apart ...
const LOOP_REACH := 150.0           # ... and show from here that they want to
const LOOP_RUN := 210.0             # a loop is at least this long round ...
const LOOP_AREA := 6000.0           # ... and at least this big (px²: a circle of 44) ...
const LOOP_ROUND := 0.042           # ... and no flat one: area / way² (a circle 0.080, a square 0.063, 1 : 4 0.040)
const LOOP_MULT := 5.5
const LOOP_EDGE := 18.0             # who stands on the line is inside as well
const LOOP_PULL := 0.8              # share of the way to the middle they are dragged ...
const LOOP_PULL_MAX := 110.0        # ... at most this far
const LOOP_STOP := 0.09             # the world holds its breath when it shuts
const LOOP_TIGHT := 0.07            # seconds until it is tight: then it strikes
const LOOP_PRICK := 0.25            # who steps on the line is pricked ...
const LOOP_AGAIN := 1.0             # ... and not again sooner than this
const LOOP_TAIL := 27.0             # the crayon runs this far behind him

# 따라쟁이
const COPY_LATE := 1.0              # seconds he runs behind
const COPY_SHARE := 0.35            # what his copy's blows are worth of the hero's own
const COPY_GAP := 78.0              # he never stands inside the hero: this far off at least
const COPY_ARM := 72.0              # his blow reaches this much further than the hero's did (they have moved on)
const COPY_THROW := 135.0           # what was hit from further away is copied with a ball of paper
const COPY_FLY := 900.0             # px/s of it
const COPY_SLOTS := 80              # figures he remembers, one every 1/60 s at most

# 거인
const GIANT_TIME := 4.0
const GIANT_SIZE := 2.0
const GIANT_UP := 0.34              # seconds to puff up ...
const GIANT_DOWN := 0.26            # ... and to shrink
const GIANT_WIDE := 1.4             # his blows reach this much further
const GIANT_STEP := 80.0            # px a step of his takes
const GIANT_R := 64.0               # who is this near to his foot is stepped on
const GIANT_HARD := 1.25            # ... and land harder
const GIANT_MULT := 0.8
const GIANT_KNOCK := 44.0
const GIANT_AGAIN := 0.45           # the same one is not stepped on again sooner
const GIANT_LAND_R := 120.0         # when he comes down full size: one big step
const GIANT_LAND := 1.5
const GIANT_SHAKE_R := 230.0        # they all bounce a little this near

# 오리 가족
const DUCK_KILLS := 4
const DUCK_MAX := 6
const DUCK_FIRST := 46.0            # the first one waddles this far behind him ...
const DUCK_GAP := 30.0              # ... and every other one this far behind the one before
const DUCK_HATCH := 0.8             # seconds an egg takes
const DUCK_REACH := 150.0           # somebody this near to its place in the line is worth the run
const DUCK_RUN := 440.0             # px/s
const DUCK_MULT := 0.5
const DUCK_EVERY := 1.2             # seconds between two pecks of one duckling
const DUCK_FLEE := 1.1              # seconds until the one that ran away is gone
const DUCK_TRAIL := 64              # points of his way they follow, one every 6 px
const DUCK_DROP := 6.0

# 우산
const BROLLY_R := 46.0              # a shot this near to him meets the umbrella
const BROLLY_FRONT := 0.5           # cosine of the half angle he watches himself (60 degrees to either side)
const BROLLY_FAR := 110.0           # a straight blow by somebody further away than this is a shot as well
const BROLLY_MULT := 1.5            # what flies back
const BROLLY_BOING := 0.5           # who strikes it by hand is bounced off and hurt this much ...
const BROLLY_KNOCK := 62.0
const BROLLY_NEAR := 90.0           # ... if he stands this near to where the blow came from
const BROLLY_SPEED := 640.0
const BROLLY_AIM := 0.6             # it bends toward somebody within this angle of its way back
const BROLLY_TURN := 0.45           # seconds it stays turned to where the last shot came from

# 징검다리
const STONE_N := 4
const STONE_WAIT := 5.0             # seconds from the burst to the next four
const STONE_FIRST := 78.0           # the first one lies this far from him, toward the nearest enemy ...
const STONE_GAP := 88.0             # ... and every other one this far from the one before
const STONE_WIDE := 44.0            # he is on it within this ellipse ...
const STONE_DEEP := 35.0
const STONE_RISE := 0.24            # seconds one needs to come out of the floor
const STONE_HOP := 235.0            # px/s: he hops off every stone (14 px high)
const STONE_LOST := 92.0            # one he has not stood on and that he leaves this far behind ...
const STONE_PATIENCE := 0.55        # ... for so long goes under and comes up again on his way ...
const STONE_AHEAD := 92.0           # ... this far in front of him
const STONE_SINK := 0.16
const STONE_FLY := 0.52             # seconds from the floor onto a head
const STONE_NEXT := 0.09            # ... one after the other
const STONE_HIGH := 250.0
const STONE_MULT := 2.2
const STONE_BLAST := 50.0           # x area
const STONE_STUN := 0.5

# 팽이
const TOP_FAST := 470.0             # px/s when it has just been whipped ...
const TOP_SLOW := 150.0             # ... and before it falls over
const TOP_LIFE := 7.0               # seconds after a whip
const TOP_MULT := 0.6
const TOP_MORE := 0.2               # ... and this share more for every whip that kept it alive
const TOP_MAX := 5
const TOP_R := 30.0                 # how near an enemy has to be (+ its own size)
const TOP_GAP := 0.45               # seconds between two blows on the same one
const TOP_WHIP_R := 42.0            # he is this near to it: he whips it
const TOP_WHIP_GAP := 0.55
const TOP_LEAN := 3.0               # rad/s: it leans towards the nearest one
const TOP_NEXT := 280.0             # off an enemy it jumps to another one this near
const TOP_KEPT: Array[StringName] = [&"position", &"vel", &"left", &"level", &"turn", &"t", &"since"]     # (a run taken up again)

# 피아노
const PIANO_EVERY := 3              # every so many skills
const PIANO_WARN := 0.95            # seconds the shadow grows
const PIANO_DROP := 0.42            # ... the last of them one sees it fall
const PIANO_R := 145.0              # x area
const PIANO_MULT := 15.0
const PIANO_KEYS := 6               # so many of its keys fly on to others ...
const PIANO_KEY := 3.0              # ... and what one of them does
const PIANO_KEY_FAR := 360.0
const PIANO_KEY_FLY := 0.42
const PIANO_STUN := 0.8
const PIANO_STOP := 0.09
const PIANO_WALK := 230.0           # px/s: the shadow goes after them until it falls
const PIANO_LIES := 0.7             # seconds what is left of it lies there

# 불꽃놀이
const ROCKET_KILLS := 6             # so many have to fall for one rocket
const ROCKET_MOST := 3              # so many stand at a time
const ROCKET_FUSE := 0.6            # seconds its string burns ...
const ROCKET_NEAR := 430.0          # ... once somebody is this near to it
const ROCKET_UP := 0.5              # seconds up to where it bursts
const ROCKET_HIGH := 200.0          # px over them
const ROCKET_HITS := 5              # lights that come down on them (on one alone all five)
const ROCKET_MULT := 1.7
const ROCKET_RAIN := 0.24           # seconds from the burst down to them

# 한 줄로 묶기
const ROPE_MANY := 4
const ROPE_REACH := 250.0           # from the first one (the nearest to him) to the others
const ROPE_THROW := 0.24            # seconds it flies round them
const ROPE_TIME := 3.5
const ROPE_LEN := 92.0              # px between two of them when it is tight
const ROPE_SHARE := 0.5
const ROPE_TUG := 0.2               # seconds they are dragged together at the end ...
const ROPE_BONK := 5.0              # ... and what it costs them
const ROPE_STUN := 0.6


static func apply(id: StringName, p: Player) -> bool:
	match id:
		&"loop":
			_loop(p)
		&"copycat":
			_copycat(p)
		&"giant":
			_giant(p)
		&"ducks":
			_ducks(p)
		&"umbrella":
			_umbrella(p)
		&"stones":
			_stones(p)
		&"top":
			_top(p)
		&"piano":
			_piano(p)
		&"rocket":
			_rocket(p)
		&"rope":
			_rope(p)
		_:
			return false
	return true


## How many things of one kind are out that `on` holds for: what is on its way when a run is left.
static func _flying(p: Player, kind: Variant, on: Callable) -> int:
	return p.world.extras.filter(func(n: Node2D) -> bool: return is_instance_of(n, kind) and not n.dead and on.call(n)).size()


## Swept away with the round, or done (a node lives on to the end of the frame it was freed in).
static func _gone(n: Variant) -> bool:
	return not is_instance_valid(n) or n.is_queued_for_deletion() or n.dead


# --- 동그라미 그리기: his way is a line of crayon; where it closes, it snaps shut round whoever is inside --------------------

## The line itself. A ring of points: where he was, when, how far he had run by then, and the running
## cross sum that gives the area between any two of them without walking the line again.
class Chalk extends Node2D:
	var dead: bool = false
	var p: Player
	var at := PackedVector2Array()
	var when := PackedFloat64Array()
	var run := PackedFloat64Array()
	var sweep := PackedFloat64Array()
	var first: int = 0               # oldest point (counts on, never wraps: index = first % LOOP_MAX)
	var n: int = 0
	var hint: int = -1               # the point the end wants to join (-1 = none near)
	var near: int = -1               # points it does join with (see _find)
	var old: int = -1
	var pen: Crayon = null
	var tip := Vector2.ZERO          # where the crayon draws right now ...
	var tip_run: float = 0.0         # ... and how far along the way that is
	var age: float = 0.0             # the clock of the line (`when` is on it)
	var turn: int = 0                # whose feet are looked at this frame (see _feet)
	var trod: Dictionary = {}        # enemy id -> when the line pricked him

	func _init() -> void:
		at.resize(LOOP_MAX)
		when.resize(LOOP_MAX)
		run.resize(LOOP_MAX)
		sweep.resize(LOOP_MAX)
		z_index = -1                 # on the floor, under every body

	func wipe() -> void:
		first += n
		n = 0
		hint = -1

	## The crayon keeps LOOP_TAIL behind him on the way he ran.
	func _follow() -> void:
		var last := first + n - 1
		tip_run = maxf(run[last % LOOP_MAX] - LOOP_TAIL, run[first % LOOP_MAX])
		var i := last
		while i > first and run[(i - 1) % LOOP_MAX] > tip_run:
			i -= 1
		if i == first:
			tip = at[first % LOOP_MAX]
			return
		var a := (i - 1) % LOOP_MAX
		var b := i % LOOP_MAX
		tip = at[a].lerp(at[b], clampf((tip_run - run[a]) / maxf(run[b] - run[a], 0.001), 0.0, 1.0))

	func tick(dt: float) -> void:
		if p == null or p.dead:
			dead = true
			return
		age += dt * lerpf(LOOP_REST, 1.0, clampf(p.vel.length() / 120.0, 0.0, 1.0))
		while n > 0 and (age - when[first % LOOP_MAX] > LOOP_LIFE or run[(first + n - 1) % LOOP_MAX] - run[first % LOOP_MAX] > LOOP_LEN):
			first += 1
			n -= 1
		if hint < first:
			hint = -1
		var to := p.position
		if n == 0:
			_put(to, 0.0)
		else:
			var from := at[(first + n - 1) % LOOP_MAX]
			var d := from.distance_to(to)
			if d > LOOP_JUMP:
				wipe()
				_put(to, 0.0)
			elif d >= LOOP_STEP:
				# (a leap leaves the same line as a walk)
				var parts := int(d / LOOP_STEP)
				for i in parts:
					_put(from.lerp(to, float(i + 1) / parts), d / parts)
				_find()
				if near >= 0 and (PrismsToys._loop_shut(self, near) or (old != near and PrismsToys._loop_shut(self, old))):
					_put(to, 0.0)
		_follow()
		_feet()
		queue_redraw()

	## Who stands on the line? Each of them is looked at every sixth frame.
	func _feet() -> void:
		turn += 1
		var i := turn
		for e: Enemy in p.world.enemies:
			i += 1
			if i % 6 != 0 or n < 3 or e.dead or not e.targetable:
				continue
			var id := e.get_instance_id()
			if G.t - float(trod.get(id, -9.0)) < PrismsToys.LOOP_AGAIN:
				continue
			var r := e.radius * 0.6 + 9.0
			for k in range(first, first + n):
				if run[k % LOOP_MAX] > tip_run:
					break
				if e.position.distance_squared_to(at[k % LOOP_MAX]) < r * r:
					trod[id] = G.t
					PrismsToys._loop_prick(p, id, at[k % LOOP_MAX])
					break

	func _draw() -> void:
		ToysLook.draw_chalk(self, p.job_accent())

	func _put(q: Vector2, step: float) -> void:
		if n == LOOP_MAX:
			first += 1
			n -= 1
		var i := (first + n) % LOOP_MAX
		at[i] = q
		when[i] = age
		if n == 0:
			run[i] = 0.0
			sweep[i] = 0.0
		else:
			var b := (first + n - 1) % LOOP_MAX
			run[i] = run[b] + step
			sweep[i] = sweep[b] + at[b].cross(q)
		n += 1

	## Which points of the line his end could close with now (`near` the closest, `old` the one that gives the longest
	## loop, -1 = none) and which one it could soon close with (`hint`).
	func _find() -> void:
		var last := (first + n - 1) % LOOP_MAX
		var q := at[last]
		var best := LOOP_GAP * LOOP_GAP
		var wish := LOOP_REACH * LOOP_REACH
		near = -1
		old = -1
		hint = -1
		for i in range(first, first + n):
			var k := i % LOOP_MAX
			var way := run[last] - run[k]
			if way < LOOP_RUN:
				break
			var d2 := q.distance_squared_to(at[k])
			if d2 > wish and d2 > LOOP_GAP * LOOP_GAP:
				continue
			var size := absf(sweep[last] - sweep[k] + q.cross(at[k])) * 0.5
			way += sqrt(d2)
			if size < LOOP_AREA or size < LOOP_ROUND * way * way:
				continue
			if d2 <= LOOP_GAP * LOOP_GAP and old < 0:
				old = i
			if d2 <= best:
				best = d2
				near = i
			if d2 <= wish:
				wish = d2
				hint = i


## The stub of crayon that draws it. It runs after its place on the line, and jumps for joy when a loop shuts.
class Crayon extends Node2D:
	var dead: bool = false
	var line: Chalk
	var lean: float = 0.0
	var z: float = 0.0
	var vz: float = 0.0
	var spin: float = 0.0            # turns left of a jump
	var busy: float = 0.0            # 0..1: how much it is drawing

	func jump() -> void:
		vz = 330.0
		spin = TAU

	func tick(dt: float) -> void:
		if not is_instance_valid(line) or line.dead:
			dead = true
			return
		var way := line.tip - position
		var d := way.length()
		if d > PrismsToys.LOOP_JUMP:
			position = line.tip
		elif d > 0.01:
			position += way * minf(1.0, 24.0 * dt)
		var v := d * 24.0
		busy = move_toward(busy, clampf(v / 160.0, 0.0, 1.0), dt * 6.0)
		lean = lerpf(lean, clampf(way.x * 0.05, -0.42, 0.42), 1.0 - exp(-12.0 * dt))
		if vz != 0.0 or z > 0.0:
			vz -= 1500.0 * dt
			z = maxf(0.0, z + vz * dt)
			spin = maxf(0.0, spin - TAU * dt / 0.42)
			if z <= 0.0:
				vz = 0.0
				spin = 0.0
		queue_redraw()

	func _draw() -> void:
		ToysLook.draw_crayon(self, line.p.job_accent() if is_instance_valid(line) else Pal.DARK)


## The loop that shut: drawn tightening round the ones inside, a third of a second.
class Snap extends Node2D:
	var dead: bool = false
	var p: Player
	var pts := PackedVector2Array()  # the loop, evenly spaced, from where it closed round to there again
	var mid := Vector2.ZERO
	var t: float = 0.0
	var hand: int = 0

	func tick(dt: float) -> void:
		t += dt
		if t >= ToysLook.SNAP_TIME:
			dead = true
		queue_redraw()

	func _draw() -> void:
		ToysLook.draw_snap(self, p.job_accent())


static func _loop(p: Player) -> void:
	var own: Array[Chalk] = [null]
	p.on(&"update", func(_dt: float) -> void:
		if _gone(own[0]):
			var c := Chalk.new()
			c.p = p
			own[0] = c
			c.pen = Crayon.new()
			c.pen.line = c
			c.pen.position = p.position
			p.world.add_extra(c)
			p.world.add_extra(c.pen), PRISM)
	p.on(&"stage_start", func(_stage: int) -> void:
		if is_instance_valid(own[0]):
			own[0].trod.clear()
			own[0].wipe(), PRISM)


static func _loop_prick(p: Player, id: int, at: Vector2) -> void:
	p.world.defer(0.0, func() -> void:
		var e := Prisms._alive(id)
		if e == null or p.dead:
			return
		ToysLook.fx_prick(p, at)
		if not e.is_boss:
			e.pop_squash(0.88, 1.14)
		var h := Hit.make(&"proc", LOOP_PRICK, &"proc").with_knock(0.0).with_tag(&"prism_loop_line")
		h.melee = false
		h.origin = at
		p.world.hit_one(e, h))


## Shut the loop that begins at point `from` of the line. false = nobody is inside: it stays open and the line stays.
static func _loop_shut(c: Chalk, from: int) -> bool:
	var p := c.p
	var m := c.first + c.n - from
	var loop := PackedVector2Array()
	loop.resize(m)
	for i in m:
		loop[i] = c.at[(from + i) % LOOP_MAX]
	var box := Rect2(loop[0], Vector2.ZERO)
	for q in loop:
		box = box.expand(q)
	box = box.grow(60.0)
	var inside: Array[Enemy] = []
	for e in p.world.enemies:
		if e.dead or not e.targetable or not box.has_point(e.position):
			continue
		if Geometry2D.is_point_in_polygon(e.position, loop) or _off_line(e.position, loop) <= e.radius * 0.5 + LOOP_EDGE:
			inside.append(e)
	if inside.is_empty():
		return false
	c.wipe()
	var s := Snap.new()
	s.p = p
	s.pts = ToysLook.even(loop, ToysLook.SNAP_PTS)
	s.mid = _middle(loop)
	s.hand = p.world.enemies.size()
	s.z_index = -1
	p.world.add_extra(s)
	if is_instance_valid(c.pen):
		c.pen.jump()
	p.world.add_hitstop(LOOP_STOP)
	Prisms._sfx(p, &"thrust", 0.9, 0.8, true)
	Prisms._pulse(p, &"loop")
	var mid := s.mid
	p.world.defer(LOOP_TIGHT, func() -> void: _loop_strike(p, inside, mid))
	return true


static func _loop_strike(p: Player, inside: Array[Enemy], mid: Vector2) -> void:
	if p.dead:
		return
	var live: Array[Enemy] = []
	for e: Variant in inside:
		if is_instance_valid(e) and not (e as Enemy).dead and (e as Enemy).targetable:
			live.append(e as Enemy)
	if live.is_empty():
		return
	var h := Hit.make(&"proc", LOOP_MULT, &"heavy").with_knock(0.0).with_tag(&"prism_loop")
	h.melee = false
	h.origin = mid
	G.haptic(2)
	p.world.strike_list(live, h)
	for e in live:
		if e.dead or e.leads() or e.armored():
			continue
		var v := mid - e.position
		var way := minf(v.length() * LOOP_PULL, LOOP_PULL_MAX)
		if way > 6.0:
			e.knockback(v, way, 12.0)


## How far `q` is from the closed line.
static func _off_line(q: Vector2, loop: PackedVector2Array) -> float:
	var best := INF
	var a := loop[loop.size() - 1]
	for b in loop:
		best = minf(best, q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
		a = b
	return sqrt(best)


## The middle of the area inside (of the points alone, when the line crosses itself so that nothing is left).
static func _middle(loop: PackedVector2Array) -> Vector2:
	var o := loop[0]
	var s := 0.0
	var c := Vector2.ZERO
	var sum := Vector2.ZERO
	for i in loop.size():
		var a := loop[i] - o
		var b := loop[(i + 1) % loop.size()] - o
		var x := a.cross(b)
		s += x
		c += (a + b) * x
		sum += a
	return o + (c / (3.0 * s) if absf(s) > 400.0 else sum / loop.size())


# --- 따라쟁이: a cheeky one drawn in outline does everything a second later --------------------------------------------------

class CopyState:
	var due: Array[Array] = []       # [when, enemy id, worth, where it stood seen from him, crit, swing]
	var copy: Copy = null


## The one who copies him: the hero's figure of COPY_LATE ago, on the spot where he was then.
class Copy extends Node2D:
	var dead: bool = false
	var p: Player
	var st: CopyState
	var figs: Array[Rig.Joints] = []
	var ats := PackedFloat64Array()
	var spots := PackedVector2Array()
	var zs := PackedFloat32Array()
	var faces := PackedInt32Array()
	var head: int = 0                # figures noted so far (index = head % COPY_SLOTS)
	var used: int = 0
	var show_i: int = -1
	var off := Vector2.ZERO          # how far he steps aside so that both can be seen
	var hop: float = 1.0             # 0..1 of the hop he lands with
	var face: int = 1
	var beat: bool = false
	var inks: Array[CopyInk] = []    # the outline, the white of him, his face: one on top of the other

	func _init() -> void:
		for i in COPY_SLOTS:
			figs.append(Rig.Joints.new())
		ats.resize(COPY_SLOTS)
		spots.resize(COPY_SLOTS)
		zs.resize(COPY_SLOTS)
		faces.resize(COPY_SLOTS)
		for i in 3:
			var k := CopyInk.new()
			k.copy = self
			k.layer = i
			inks.append(k)
			add_child(k)
		visible = false

	func forget() -> void:
		used = 0
		show_i = -1
		visible = false

	func tick(dt: float) -> void:
		if p == null or p.dead:
			dead = true
			if visible:
				ToysLook.fx_gone(position)
			return
		if used == 0 or G.t - ats[(head - 1) % COPY_SLOTS] >= 0.0155:
			var k := head % COPY_SLOTS
			figs[k].copy_from(p.j)
			ats[k] = G.t
			spots[k] = p.position
			zs[k] = p.z
			faces[k] = p.facing
			head += 1
			used = mini(used + 1, COPY_SLOTS)
		var want := G.t - COPY_LATE + 0.004
		var best := -1
		for q in used:
			var i := posmod(head - 1 - q, COPY_SLOTS)
			if ats[i] <= want:
				best = i
				break
		if best < 0:
			return
		var at := spots[best]
		face = faces[best]
		var gap := at - p.position
		var aside := Vector2.ZERO
		if gap.length() < COPY_GAP:
			var d := gap.normalized() if gap.length() > 6.0 else Vector2(-float(p.facing), -0.25).normalized()
			d = Vector2(d.x if absf(d.x) > 0.5 else 0.5 * (signf(d.x) if d.x != 0.0 else -float(p.facing)), -absf(d.y)).normalized()   # (up the page: behind him)
			aside = p.position + d * COPY_GAP - at
		off = off.lerp(aside, 1.0 - exp(-7.0 * dt))
		if show_i < 0:
			off = aside
			hop = 0.0
			ToysLook.fx_gone(at + off)
		show_i = best
		visible = true
		hop = minf(1.0, hop + dt / 0.22)
		position = Mx.clamp_to_rect(at + off, Cfg.ARENA, Cfg.ARENA_PAD)
		queue_redraw()
		beat = not beat
		if beat:                         # (his limbs are drawn on every second frame: a whole figure twice over is not cheap)
			for k in inks:
				k.queue_redraw()

	func _draw() -> void:
		ToysLook.draw_copy_floor(self)


## One layer of the copy. The first two are one flat tone each (their material): the wide drawing in the hero's
## colour under the white one makes the outline.
class CopyInk extends Node2D:
	var copy: Copy
	var layer: int = 0

	func _draw() -> void:
		if copy.show_i < 0 or not is_instance_valid(copy.p):
			return
		if layer == 2:
			ToysLook.draw_copy_face(self, copy)
		else:
			ToysLook.draw_copy(self, copy, layer == 0)


static func _copycat(p: Player) -> void:
	var st := CopyState.new()
	var come := func() -> void:
		st.copy = Copy.new()
		st.copy.p = p
		st.copy.st = st
		st.copy.inks[0].material = Actor.flat_mat(p.job_accent())
		st.copy.inks[1].material = Actor.flat_mat(Pal.LIGHT)
		st.copy.inks[2].material = Ink.mat()
		st.copy.position = p.position
		p.world.add_extra(st.copy)
		st.due.clear()
	# (the blows he still has to copy; he does it from where the hero stands now)
	p.keep(&"copycat", func() -> Array:
		return st.due.map(func(d: Array) -> Array: return [float(d[0]) - G.t, FightSave.foe_num(int(d[1])), d[2], d[3], d[4], d[5]]), func(due: Array) -> void:
		if _gone(st.copy):
			come.call()
		st.due.clear()
		for d: Array in due:
			var e := FightSave.foe(int(d[1]))
			st.due.append([G.t + float(d[0]), e.get_instance_id() if e != null else 0, float(d[2]), d[3], bool(d[4]), int(d[5])]))
	p.on(&"update", func(_dt: float) -> void:
		if _gone(st.copy):
			come.call()
		if not st.due.is_empty() and G.t >= float(st.due[0][0]):
			_copy_blow(p, st), PRISM)
	p.on(&"basic_hit", func(h: Hit, e: Enemy) -> void:
		if h.echo:
			return
		var worth := PrismsMore._worth(p, h)
		if e.big():
			worth /= maxf(p.stats.get_stat(&"big_dmg"), 0.01)      # every blow is weighed again by whom it hits
		st.due.append([G.t + COPY_LATE, e.get_instance_id(), worth * COPY_SHARE, e.position - p.position, h.crit, h.swing_id]), PRISM)
	p.on(&"stage_start", func(_stage: int) -> void:
		st.due.clear()
		if is_instance_valid(st.copy):
			st.copy.forget(), PRISM)


## Everything the hero's swing hit a second ago, from where the copy stands: the same ones while they are still in
## his reach, else the next best, else he beats the air.
static func _copy_blow(p: Player, st: CopyState) -> void:
	var swing: int = st.due[0][5]
	var from := st.copy.position
	var struck: Array[Enemy] = []
	var shown := 0
	while not st.due.is_empty() and G.t >= float(st.due[0][0]) and int(st.due[0][5]) == swing:
		var d: Array = st.due.pop_front()
		var was: Vector2 = d[3]
		var reach := was.length() + COPY_ARM + st.copy.off.length()      # (what he stepped aside costs him nobody)
		var e := Prisms._alive(int(d[1]))
		if e == null or e in struck or e.position.distance_to(from) > reach:
			e = Prisms._nearest(p, from, struck, reach)
		var far := was.length() > COPY_THROW
		if shown == 0 and not far:
			ToysLook.fx_copy_swing(p, st.copy, (e.position - from) if e != null else Vector2(was.x, was.y), minf(reach, 110.0))
		if e == null:
			shown += 1
			continue
		struck.append(e)
		var key := e.get_instance_id()
		var worth: float = d[2]
		var crit: bool = d[4]
		if far:
			var sec := clampf(e.position.distance_to(from) / COPY_FLY, 0.06, 0.5)
			if shown < 3:
				ToysLook.fx_copy_throw(p, st.copy, e, sec)
			p.world.defer(sec, func() -> void: _copy_hit(p, key, worth, crit, from))
		else:
			p.world.defer(0.0, func() -> void: _copy_hit(p, key, worth, crit, from))
		shown += 1
	if not struck.is_empty():
		Prisms._pulse(p, &"copycat")
		Prisms._sfx(p, &"swing_1", 0.35, 1.45)


static func _copy_hit(p: Player, key: int, worth: float, crit: bool, from: Vector2) -> void:
	var e := Prisms._alive(key)
	if e == null or p.dead:
		return
	var h := Hit.make(&"proc", 0.0, &"proc").with_knock(4.0).with_tag(&"prism_copycat")
	h.flat = worth
	h.can_crit = false
	h.force_crit = crit
	h.melee = false
	h.origin = from
	p.world.hit_one(e, h)


# --- 거인: after a skill he puffs up to twice his size, and the floor feels it ----------------------------------------------

class GiantState:
	var from: float = 0.0            # when he began to grow
	var until: float = 0.0
	var on: bool = false
	var landed: bool = false
	var gone: float = 0.0            # px since his last step
	var at := Vector2.ZERO
	var foot: int = 1
	var trod: Dictionary = {}        # enemy id -> when


static func _giant(p: Player) -> void:
	var st := GiantState.new()
	var g := Prisms.glyph_of(&"giant")
	p.keep(&"giant", FightSave.take.bind(st, [&"on", &"landed", &"gone", &"foot"], [&"from", &"until"]), func(d: Dictionary) -> void:
		if p.world.director.phase != Director.Phase.FIGHT:
			return                       # (a round that begins makes him small again anyway)
		FightSave.give(d, st, [&"on", &"landed", &"gone", &"foot"], [&"from", &"until"])
		st.at = p.position
		if st.on:
			p.wide = GIANT_WIDE)
	p.on(&"skill", func(_kind: StringName) -> void:
		if not st.on:
			st.from = G.t
			st.on = true
			st.landed = false
			st.gone = 0.0
			st.at = p.position
			st.trod.clear()
			Prisms._sfx(p, &"enemy_leap", 0.6, 0.6, true)
			ToysLook.fx_giant_up(p)
		st.until = G.t + GIANT_TIME
		p.wide = GIANT_WIDE
		p.set_buff(&"prism_giant", g, GIANT_TIME)
		Prisms._pulse(p, &"giant"), PRISM)
	p.on(&"update", func(_dt: float) -> void:
		if not st.on:
			return
		if G.t >= st.until or p.dead:
			_giant_off(p, st)
			return
		p.big = ToysLook.giant_size(G.t - st.from, st.until - G.t)
		p.body_h = Rig.BODY_H * p.big
		if not st.landed:
			if G.t - st.from >= GIANT_UP:
				st.landed = true
				_giant_step(p, st, GIANT_LAND_R, GIANT_LAND)
			st.at = p.position
			return
		var way := p.position.distance_to(st.at)
		st.at = p.position
		if way > LOOP_JUMP:
			return
		st.gone += way
		if st.gone >= GIANT_STEP and p.z <= 1.0:
			st.gone = fposmod(st.gone, GIANT_STEP)
			_giant_step(p, st, GIANT_R, GIANT_MULT), PRISM)
	p.on(&"stage_start", func(_stage: int) -> void:
		if st.on:
			_giant_off(p, st), PRISM)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if st.on and h.src == &"basic" and not h.echo:          # (the repeat of a blow carries it already)
			h.mult *= GIANT_HARD
			h.flat *= GIANT_HARD
			Tally.more(h, &"prism:giant", GIANT_HARD), PRISM)


static func _giant_off(p: Player, st: GiantState) -> void:
	st.on = false
	st.until = 0.0
	p.big = 1.0
	p.wide = 1.0
	p.body_h = Rig.BODY_H
	p.clear_buff(&"prism_giant")
	if not p.dead:
		ToysLook.fx_gone(p.position)


## One foot comes down: whoever is under it is hurt and thrown aside, whoever stands near bounces.
static func _giant_step(p: Player, st: GiantState, r: float, mult: float) -> void:
	st.foot = -st.foot
	var v := p.vel.normalized() if p.vel.length_squared() > 400.0 else Vector2.ZERO
	var at := p.position + v * 14.0 + Vector2(-v.y, v.x) * 12.0 * st.foot
	var big := r > GIANT_R
	ToysLook.fx_stomp(at, r)
	G.fx.shake(0.3 if big else 0.16)
	Prisms._sfx(p, &"jump_land", 0.9 if big else 0.55, 0.6 if big else 0.75)
	var under: Array[Enemy] = []
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var d := e.position.distance_to(at)
		if d <= r + e.radius * 0.5:
			var id := e.get_instance_id()
			if G.t - float(st.trod.get(id, -9.0)) < GIANT_AGAIN:
				continue
			st.trod[id] = G.t
			under.append(e)
		elif d < GIANT_SHAKE_R and not e.is_boss:
			e.pop_squash(1.16, 0.84)
	if under.is_empty():
		return
	p.world.defer(0.0, func() -> void:
		if p.dead:
			return
		var h := Hit.make(&"proc", mult, &"proc").with_knock(GIANT_KNOCK).with_tag(&"prism_giant")
		h.melee = false
		h.origin = at
		for e: Variant in under:
			if is_instance_valid(e):
				p.world.hit_one(e as Enemy, h.clone()))


# --- 오리 가족: one duckling waddles after him; every fourth one who falls leaves an egg, and there is one more -------------------

class DuckState:
	var n: int = 0                   # eggs and ducklings
	var kills: int = 0               # fallen since the last egg
	var line: Array[Duck] = []
	var at := PackedVector2Array()   # his way, the newest point at `head` - 1
	var head: int = 0
	var used: int = 0

	func _init() -> void:
		at.resize(DUCK_TRAIL)

	func reset(p: Player) -> void:
		used = 0
		head = 0
		for i in range(DUCK_TRAIL - 1, -1, -1):
			add(p.position + Vector2(-DUCK_DROP * i * p.facing, DUCK_DROP * i * 0.25))

	func add(q: Vector2) -> void:
		at[head % DUCK_TRAIL] = q
		head += 1
		used = mini(used + 1, DUCK_TRAIL)

	## The spot `far` px behind him on the way he came.
	func spot(p: Player, far: float) -> Vector2:
		var last := at[(head - 1) % DUCK_TRAIL]
		var x := (far - last.distance_to(p.position)) / DUCK_DROP
		if x <= 0.0:
			return p.position.lerp(last, clampf(far / maxf(last.distance_to(p.position), 0.01), 0.0, 1.0))
		var i := mini(int(x), used - 2)
		var a := at[posmod(head - 1 - i, DUCK_TRAIL)]
		var b := at[posmod(head - 2 - i, DUCK_TRAIL)]
		return a.lerp(b, clampf(x - i, 0.0, 1.0))


class Duck extends Node2D:
	enum { EGG, LINE, FLEE }
	var dead: bool = false
	var p: Player
	var st: DuckState
	var mode: int = EGG
	var t: float = 0.0               # seconds in this mode
	var face: int = 1
	var step: float = 0.0
	var pace: float = 0.0            # px/s
	var z: float = 0.0
	var vz: float = 0.0
	var next: float = 0.0            # when it may peck again
	var prey: int = 0                # whom it is running to (0 = nobody)
	var peck: float = 0.0            # > 0: it is pecking
	var way := Vector2.RIGHT
	var size: float = 1.0
	var shed: float = 0.0

	func tick(dt: float) -> void:
		t += dt
		if not is_instance_valid(p) or p.dead:
			dead = true
			ToysLook.fx_duck_gone(position)
			return
		vz -= 900.0 * dt
		z = maxf(0.0, z + vz * dt)
		if z <= 0.0:
			vz = 0.0
		match mode:
			EGG:
				if t >= PrismsToys.DUCK_HATCH:
					mode = LINE
					t = 0.0
					vz = 210.0
					next = G.t + 0.4
					ToysLook.fx_hatch(p, position)
					Prisms._sfx(p, &"mark_pop", 0.5, 1.5)
			LINE:
				_waddle(dt)
			FLEE:
				position += way * 340.0 * dt
				pace = 340.0
				step += dt * 22.0
				face = 1 if way.x >= 0.0 else -1
				shed -= dt
				if shed <= 0.0:
					shed = 0.16
					ToysLook.fx_feather(p, position, 1)
				if t >= PrismsToys.DUCK_FLEE or not Cfg.ARENA.grow(30.0).has_point(position):
					dead = true
					ToysLook.fx_duck_gone(position)
		queue_redraw()

	func _draw() -> void:
		if is_instance_valid(p):
			ToysLook.draw_duck(self, p.job_accent())

	func _waddle(dt: float) -> void:
		var i := st.line.find(self)
		var home := st.spot(p, PrismsToys.DUCK_FIRST + PrismsToys.DUCK_GAP * i)
		if peck > 0.0:
			peck -= dt
			pace = 0.0
			return
		# somebody near its place in the line: off it runs, pecks him, and is back before anyone knows
		var e: Enemy = Prisms._alive(prey) if prey != 0 else null
		if prey == 0 and G.t >= next:
			next = G.t + 0.1
			e = p.world.nearest_enemy(home, PrismsToys.DUCK_REACH)
			if e != null:
				prey = e.get_instance_id()
				vz = maxf(vz, 80.0)
		if prey != 0 and (e == null or e.position.distance_to(home) > PrismsToys.DUCK_REACH * 1.4 + e.radius):
			prey = 0
			e = null
		var to := home
		if e != null:
			var side := position - e.position
			to = e.position + (side.normalized() if side.length() > 1.0 else Vector2.DOWN) * (e.radius + 12.0)
		var v := to - position
		var d := v.length()
		if e != null and d < 8.0:
			next = G.t + PrismsToys.DUCK_EVERY * G.rng.randf_range(0.9, 1.1)
			prey = 0
			peck = 0.17
			pace = 0.0
			vz = maxf(vz, 90.0)
			face = 1 if e.position.x > position.x else -1
			PrismsToys._peck(p, e, position)
			return
		var was := pace
		pace = 0.0
		if d > 5.0 or (was > 0.0 and d > 1.0):
			pace = PrismsToys.DUCK_RUN if e != null else clampf(d * 9.0, 40.0, 560.0)
			position += v / d * minf(d, pace * dt)
			if absf(v.x) > 2.0:
				face = 1 if v.x > 0.0 else -1
		else:
			face = p.facing if absf(p.position.x - position.x) < 8.0 else (1 if p.position.x > position.x else -1)
		step += dt * (0.0 if pace <= 0.0 else clampf(pace * 0.075, 6.0, 20.0))


static func _ducks(p: Player) -> void:
	var st := DuckState.new()
	var g := Prisms.glyph_of(&"ducks")
	st.reset(p)
	st.n = 1
	p.set_buff(&"prism_ducks", g, Prisms.HOLD, st.n)
	p.on(&"stage_start", func(_stage: int) -> void:
		if st.n == 0:                    # they all ran away: the first one is back
			st.n = 1
			p.set_buff(&"prism_ducks", g, Prisms.HOLD, st.n), PRISM)
	p.on(&"update", func(_dt: float) -> void:
		var last := st.at[(st.head - 1) % DUCK_TRAIL]
		var d := last.distance_to(p.position)
		if d > LOOP_JUMP:
			st.reset(p)                  # (he blinked away: the same ones run after him)
		elif d >= DUCK_DROP:
			for i in int(d / DUCK_DROP):
				st.add(last + (p.position - last) / d * DUCK_DROP * (i + 1))
		if st.line.size() == st.n and (st.n == 0 or not _gone(st.line[0])):
			return
		# a new round, or a run that goes on: they all come along again
		for q: Variant in st.line:
			if not _gone(q):
				q.dead = true
		st.line.clear()
		for i in st.n:
			var k := _duckling(p, st, st.spot(p, DUCK_FIRST + DUCK_GAP * i))
			k.mode = Duck.LINE, PRISM)
	p.on(&"kill", func(_h: Hit, e: Enemy) -> void:
		if st.n >= DUCK_MAX:
			return
		st.kills += 1
		if st.kills < DUCK_KILLS:
			return
		st.kills = 0
		st.n += 1
		_duckling(p, st, Mx.clamp_to_rect(e.position, Cfg.ARENA, 20.0)).vz = 170.0
		p.set_buff(&"prism_ducks", g, Prisms.HOLD, st.n)
		Prisms._pulse(p, &"ducks"), PRISM)
	p.on(&"hurt", func(h: Hit) -> void:
		for i in range(st.line.size() - 1, -1, -1):
			var k := st.line[i]
			if _gone(k) or k.mode != Duck.LINE:
				continue
			st.line.remove_at(i)
			st.n -= 1
			k.mode = Duck.FLEE
			k.t = 0.0
			k.vz = 190.0
			var off := k.position - h.origin
			k.way = Vector2(signf(off.x) if off.x != 0.0 else -float(p.facing), clampf(off.y * 0.01, -0.6, 0.6)).normalized()
			ToysLook.fx_feather(p, k.position, 3)
			Prisms._sfx(p, &"ui_deny", 0.4, 1.6)
			break
		if st.n > 0:
			p.set_buff(&"prism_ducks", g, Prisms.HOLD, st.n)
		else:
			p.clear_buff(&"prism_ducks"), PRISM)
	p.keep(&"ducks", func() -> float: return st.n + st.kills * 0.1, func(v: float) -> void:
		st.n = clampi(int(v + 0.01), 0, DUCK_MAX)
		st.kills = clampi(roundi((v - st.n) * 10.0), 0, DUCK_KILLS - 1)
		if st.n > 0:
			p.set_buff(&"prism_ducks", g, Prisms.HOLD, st.n)
		else:
			p.clear_buff(&"prism_ducks"))


static func _duckling(p: Player, st: DuckState, at: Vector2) -> Duck:
	var k := Duck.new()
	k.p = p
	k.st = st
	k.position = at
	k.size = [1.0, 0.92, 1.06, 0.88, 0.97, 1.03][st.line.size() % 6]
	k.step = st.line.size() * 1.3
	st.line.append(k)
	p.world.add_extra(k)
	return k


static func _peck(p: Player, e: Enemy, from: Vector2) -> void:
	var id := e.get_instance_id()
	p.world.defer(0.05, func() -> void:
		var foe := Prisms._alive(id)
		if foe == null or p.dead:
			return
		var h := Hit.make(&"summon", DUCK_MULT, &"proc").with_knock(3.0).with_tag(&"prism_ducks")
		h.melee = false
		h.origin = from
		p.world.hit_one(foe, h))


# --- 우산: what is shot at his back bounces off and flies home; a blow at it is half a blow -----------------------------------------------------------

class BrollyState:
	var aim := Vector2.ZERO          # where the last shot came from, seen from him
	var at: float = -9.0             # when
	var dir := Vector2.ZERO          # where it points now (figure space: x = the way he looks)


static func _umbrella(p: Player) -> void:
	var st := BrollyState.new()
	st.dir = ToysLook.BROLLY_REST.normalized()
	p.on(&"update", func(dt: float) -> void:
		var want := ToysLook.BROLLY_REST
		if G.t - st.at < BROLLY_TURN:
			want = Vector2(st.aim.x * p.facing, st.aim.y)
		st.dir = Vector2.from_angle(lerp_angle(st.dir.angle(), want.angle(), 1.0 - exp(-(30.0 if G.t - st.at < BROLLY_TURN else 9.0) * dt)))
		for s: Projectile in p.world.projectiles:
			if s.team != 1 or s.dead or s.lob:
				continue
			var v := s.position - p.position
			if v.length_squared() > (BROLLY_R + s.radius) * (BROLLY_R + s.radius) or s.vel.dot(v) >= 0.0 or not _unseen(p, v):
				continue
			s.dead = true
			_brolly_back(p, st, v, -s.vel.normalized()), PRISM)
	p.on_early(&"pre_hurt", func(h: Hit) -> void:
		var v := _brolly_line(p)
		if h.amount <= 0.0:
			return
		if v == Vector2.ZERO:
			# a blow by hand: it lands on the umbrella, and he who struck it bounces off
			v = h.origin - p.position
			if v.length_squared() > 1.0 and _unseen(p, v):
				h.amount = 0.0
				p.mercy_until = G.t + Cfg.MERCY_TIME
				p.invuln_until = maxf(p.invuln_until, p.mercy_until)
				_brolly_boing(p, st, v, h.origin)
			return
		if not _unseen(p, v):
			return
		h.amount = 0.0
		p.mercy_until = G.t + Cfg.MERCY_TIME
		p.invuln_until = maxf(p.invuln_until, p.mercy_until)
		_brolly_back(p, st, v, v.normalized()), PRISM)
	p.on(&"draw_back", func(ci: CanvasItem, fig: Rig.Joints) -> void:
		ToysLook.draw_brolly(ci, fig, st, p.job_accent()), PRISM)


## The long straight shot that is landing on him right now has no body: where it came from (ZERO = none is).
static func _brolly_line(p: Player) -> Vector2:
	for t: Telegraph in p.world.telegraphs:
		if t.fired and t.shape == Telegraph.Shape.STRIP and is_instance_valid(t.owner) and t.contains(p.position, Cfg.PLAYER_RADIUS):
			var v: Vector2 = t.owner.position - p.position
			if v.length() > BROLLY_FAR:
				return v
	return Vector2.ZERO


## Something out there that he is not looking at.
static func _unseen(p: Player, v: Vector2) -> bool:
	return v.x * p.facing < BROLLY_FRONT * v.length()


## Whoever struck the umbrella by hand is thrown off it.
static func _brolly_boing(p: Player, st: BrollyState, v: Vector2, from: Vector2) -> void:
	st.aim = v.normalized()
	st.at = G.t
	ToysLook.fx_brolly(p, p.position + st.aim * 20.0, st.aim)
	Prisms._sfx(p, &"keg_kick", 0.5, 0.9)
	Prisms._pulse(p, &"umbrella")
	var who: Enemy = null
	var best := BROLLY_NEAR
	for e: Enemy in p.world.enemies:
		if not e.dead and e.targetable and e.position.distance_to(from) < best:
			best = e.position.distance_to(from)
			who = e
	if who == null:
		return
	var id := who.get_instance_id()
	p.world.defer(0.0, func() -> void:
		var e := Prisms._alive(id)
		if e == null or p.dead:
			return
		var h := Hit.make(&"proc", BROLLY_BOING, &"proc").with_knock(BROLLY_KNOCK).with_tag(&"prism_umbrella")
		h.melee = false
		h.origin = p.position
		p.world.hit_one(e, h))


## It bounces off and flies back the way it came, a little toward whoever stands there.
static func _brolly_back(p: Player, st: BrollyState, v: Vector2, back: Vector2) -> void:
	st.aim = v.normalized()
	st.at = G.t
	var at := p.position + st.aim * BROLLY_R
	var best := BROLLY_AIM
	var dir := back
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var off := absf(back.angle_to(e.position - at))
		if off < best:
			best = off
			dir = (e.position - at).normalized()
	ToysLook.fx_brolly(p, at, st.aim)
	Prisms._sfx(p, &"keg_kick", 0.6, 1.5)
	Prisms._pulse(p, &"umbrella")
	p.world.defer(0.0, func() -> void:
		if p.dead:
			return
		var h := Hit.make(&"proc", BROLLY_MULT, &"proc").with_knock(26.0).with_tag(&"prism_umbrella")
		h.melee = false
		p.world.shoot({"team": 0, "pos": at, "vel": dir * BROLLY_SPEED, "radius": 11.0, "hit": h, "range": 760.0, "height": 44.0,
			"draw_fn": ToysLook.draw_returned}))


# --- 징검다리: four flat stones come up; when he has stood on all of them they fly up and land on heads -----------------------

class StoneState:
	var next: float = 0.0            # when the next four come up
	var path: Steps = null


## The four stones on the floor.
class Steps extends Node2D:
	var dead: bool = false
	var p: Player
	var st: StoneState
	var at := PackedVector2Array()
	var on := PackedFloat32Array()   # when he stood on it (-1 = not yet)
	var was := PackedVector2Array()  # where it lay before it went under ...
	var up := PackedFloat32Array()   # ... and when it comes up at `at`
	var lost := PackedFloat32Array() # how long he has been running away from it
	var n_on: int = 0
	var t: float = 0.0

	func _init() -> void:
		z_index = -6                    # (under the red warnings)
		on.resize(STONE_N)
		on.fill(-1.0)
		was.resize(STONE_N)
		lost.resize(STONE_N)
		for i in STONE_N:
			up.append(0.07 * i)

	func tick(dt: float) -> void:
		t += dt
		if not is_instance_valid(p) or p.dead:
			dead = true
			return
		queue_redraw()
		for i in STONE_N:
			if on[i] >= 0.0 or t < up[i] + STONE_RISE:
				continue
			var d := p.position - at[i]
			if Vector2(d.x / STONE_WIDE, d.y / STONE_DEEP).length_squared() < 1.0:
				on[i] = t
				n_on += 1
				PrismsToys._stone_step(p, st, self, i)
				if dead:
					return
			elif d.length() > STONE_LOST and p.vel.length() > 60.0 and p.vel.dot(d) > 0.0:
				lost[i] += dt
				if lost[i] > STONE_PATIENCE:
					_follow(i)
			elif p.vel.dot(d) < 0.0:
				lost[i] = 0.0

	## It goes under and comes up again where he is running to, the others leave room.
	func _follow(i: int) -> void:
		lost[i] = 0.0
		was[i] = at[i]
		up[i] = t + STONE_SINK
		var room := Cfg.ARENA.grow(-52.0)
		var way := p.vel.angle()
		for k in 7:
			var q := p.position + Vector2.from_angle(way + ceilf(k * 0.5) * 0.5 * (1.0 if k % 2 == 0 else -1.0)) * STONE_AHEAD
			at[i] = q.clamp(room.position, room.end)
			var free := at[i].distance_to(p.position) > 60.0
			for o in STONE_N:
				free = free and (o == i or at[o].distance_to(at[i]) > 74.0)
			if free:
				return

	func _draw() -> void:
		if is_instance_valid(p):
			ToysLook.draw_steps(self, p.job_accent())


## One stone in the air, on its way to a head.
class Rock extends Node2D:
	var dead: bool = false
	var p: Player
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var who: int = 0
	var no: int = 0
	var t: float = 0.0               # (starts below zero: one after the other)
	var z: float = 0.0

	func tick(dt: float) -> void:
		t += dt
		if not is_instance_valid(p) or p.dead:
			dead = true
			return
		queue_redraw()
		if t <= 0.0:
			return
		var u := minf(t / STONE_FLY, 1.0)
		if u < 0.8:
			var e := Prisms._alive(who)
			if e == null:
				e = Prisms._nearest(p, to, [], 420.0)
				who = e.get_instance_id() if e != null else 0
			if e != null:
				to = e.position + Vector2(0.0, 3.0)
		position = from.lerp(to, smoothstep(0.05, 0.85, u))
		# up like a cork, it hangs over the head, and down it comes
		z = STONE_HIGH * (1.0 - pow(1.0 - u / 0.55, 2.6) if u < 0.55 else 1.0 - pow((u - 0.55) / 0.45, 2.4))
		if u >= 1.0:
			dead = true
			PrismsToys._stone_land(p, to, no)

	func _draw() -> void:
		if is_instance_valid(p):
			ToysLook.draw_rock(self, p.job_accent())


static func _stones(p: Player) -> void:
	var st := StoneState.new()
	var lay := func(at: PackedVector2Array) -> void:
		var s := Steps.new()
		s.p = p
		s.st = st
		s.at = at
		st.path = s
		p.world.add_extra(s)
	p.keep(&"stones", func() -> Array:
		var on := not _gone(st.path)
		return [maxf(st.next - G.t, 0.0), Array(st.path.at) if on else [], Array(st.path.on) if on else []], func(a: Array) -> void:
		st.next = G.t + float(a[0])
		if not _gone(st.path):
			st.path.dead = true
		if (a[1] as Array).is_empty():
			return
		# the same four, and he has stood on those he has stood on
		lay.call(PackedVector2Array(a[1]))
		for i in STONE_N:
			if float(a[2][i]) >= 0.0:
				st.path.on[i] = 0.0
				st.path.n_on += 1)
	p.on(&"update", func(_dt: float) -> void:
		if not _gone(st.path) or G.t < st.next:
			return
		var e := p.world.nearest_enemy(p.position)
		if e == null:
			return
		lay.call(_stone_path(p.position, e.position)), PRISM)
	p.on(&"stage_start", func(_stage: int) -> void: st.next = G.t + 0.4, PRISM)


## Four spots from him toward the enemy in a zigzag, none at the wall and no two close together.
static func _stone_path(from: Vector2, foe: Vector2) -> PackedVector2Array:
	var room := Cfg.ARENA.grow(-52.0)
	var out := PackedVector2Array()
	var way := (foe - from).angle() if foe != from else -PI * 0.5
	var side := 1.0 if G.rng.randf() < 0.5 else -1.0
	var last := from
	for i in STONE_N:
		var best := last
		var worth := -INF
		for k in 9:
			# (the turn it would like best first; every other one is worse, one out of the field worst of all)
			var turn := side * 0.62 + (0.0 if k == 0 else ceilf(k * 0.5) * 0.7 * (1.0 if k % 2 == 0 else -1.0))
			var q := last + Vector2.from_angle(way + turn) * (STONE_FIRST if i == 0 else STONE_GAP)
			var v := -absf(turn - side * 0.62) - q.distance_to(q.clamp(room.position, room.end)) * 0.2
			for o in out:
				v -= maxf(0.0, 80.0 - q.distance_to(o)) * 0.1
			if v > worth:
				worth = v
				best = q
		best = best.clamp(room.position, room.end)
		if i > 0:
			way = lerp_angle(way, (best - last).angle(), 0.5)
		out.append(best)
		last = best
		side = -side
	return out


static func _stone_step(p: Player, st: StoneState, s: Steps, i: int) -> void:
	p.vz = maxf(p.vz, STONE_HOP)
	p.z = maxf(p.z, 0.6)
	ToysLook.fx_stone_step(p, s.at[i])
	Prisms._sfx(p, &"level_tick", 0.75, [1.0, 1.122, 1.26, 1.498][s.n_on - 1], true)
	if s.n_on < STONE_N:
		return
	s.dead = true
	st.next = G.t + STONE_WAIT
	Prisms._pulse(p, &"stones")
	G.haptic(2)
	G.fx.shake(0.22)
	# each to another one of the nearest; when there are fewer, some get two
	var heads: Array[Enemy] = []
	while heads.size() < STONE_N:
		var e := Prisms._nearest(p, p.position, heads, INF)
		if e == null:
			break
		heads.append(e)
	for k in STONE_N:
		var q := Rock.new()
		q.p = p
		q.no = k
		q.t = -0.03 - STONE_NEXT * k
		q.from = s.at[k]
		q.position = q.from
		q.to = q.from
		if not heads.is_empty():
			q.who = heads[k % heads.size()].get_instance_id()
			q.to = heads[k % heads.size()].position
		p.world.add_extra(q)


static func _stone_land(p: Player, at: Vector2, no: int) -> void:
	ToysLook.fx_stone_land(p, at, no)
	Prisms._sfx(p, &"hit_heavy", 0.5, 1.5 + 0.08 * no, true)
	p.world.defer(0.0, func() -> void:
		if p.dead:
			return
		var h := Hit.make(&"proc", STONE_MULT, &"proc").with_knock(0.0).with_stun(STONE_STUN).with_tag(&"prism_stones")
		h.melee = false
		h.origin = at
		for e in p.world.enemies_in_circle(at, STONE_BLAST * p.area()):
			p.world.hit_one(e, h.clone())
			if not e.dead and not e.is_boss:
				e.pop_squash(1.5, 0.55))


# --- 팽이: a skill throws a spinning top on the floor; it bounces about until it falls over, unless he whips it up again ------

class Top extends Node2D:
	var dead: bool = false
	var p: Player
	var vel := Vector2.ZERO
	var left: float = TOP_LIFE       # seconds it goes on turning
	var level: int = 0
	var turn: float = 0.0            # how far it has turned (its drawings)
	var t: float = 0.0
	var since: float = 0.0           # since the last whip
	var fall: float = -1.0           # > 0: it lies on its side
	var hop: float = 0.0             # it jumps when it strikes
	var lean: float = 0.0
	var hit_at: Dictionary = {}      # enemy id -> when

	func tick(dt: float) -> void:
		t += dt
		since += dt
		if not is_instance_valid(p) or p.dead:
			dead = true
			return
		queue_redraw()
		if fall >= 0.0:
			fall -= dt
			vel = vel.move_toward(Vector2.ZERO, 420.0 * dt)
			position = Mx.clamp_to_rect(position + vel * dt, Cfg.ARENA, 30.0)
			if fall <= 0.0:
				dead = true
			return
		left -= dt
		if left <= 0.0:
			PrismsToys._top_falls(p, self)
			return
		hop = maxf(0.0, hop - dt * 5.0)
		var pace := lerpf(TOP_SLOW, TOP_FAST, clampf(left / TOP_LIFE, 0.0, 1.0))
		turn += dt * lerpf(8.0, 26.0, clampf(left / TOP_LIFE, 0.0, 1.0))
		# it runs in a bow, towards the nearest one
		var e := PrismsToys._top_wants(self, position, 420.0)
		var way := vel.normalized()
		if e != null:
			way = way.rotated(clampf(way.angle_to(e.position - position), -TOP_LEAN * dt, TOP_LEAN * dt))
		vel = way * pace
		lean = lerpf(lean, vel.x / TOP_FAST * 0.3, minf(1.0, dt * 6.0))
		position += vel * dt
		var a := Cfg.ARENA.grow(-30.0)
		if not a.has_point(position):
			if position.x < a.position.x or position.x > a.end.x:
				vel.x = -vel.x
			if position.y < a.position.y or position.y > a.end.y:
				vel.y = -vel.y
			position = position.clamp(a.position, a.end)
			hop = 0.5
			ToysLook.fx_top_wall(p, position)
		for q in p.world.enemies:
			if q.dead or not q.targetable or q.position.distance_to(position) > TOP_R + q.radius:
				continue
			if G.t - float(hit_at.get(q.get_instance_id(), -9.0)) < TOP_GAP:
				continue
			PrismsToys._top_hits(p, self, q)
			break
		if since > TOP_WHIP_GAP and p.position.distance_to(position) < TOP_WHIP_R and not p.input_locked:
			PrismsToys._top_whip(p, self)

	func _draw() -> void:
		if is_instance_valid(p):
			ToysLook.draw_top(self, p.job_accent())


## The nearest one the top has not just struck.
static func _top_wants(k: Top, at: Vector2, reach: float) -> Enemy:
	var best: Enemy = null
	var bd := reach
	for e in k.p.world.enemies:
		if e.dead or not e.targetable or G.t - float(k.hit_at.get(e.get_instance_id(), -9.0)) < TOP_GAP * 1.4:
			continue
		var d := e.position.distance_to(at)
		if d < bd:
			bd = d
			best = e
	return best


static func _top(p: Player) -> void:
	var own: Array = [null]
	p.keep(&"top", func() -> Dictionary:
		return FightSave.take(own[0], TOP_KEPT) if not _gone(own[0]) and (own[0] as Top).fall < 0.0 else {}, func(d: Dictionary) -> void:
		if not _gone(own[0]):
			own[0].dead = true
		if d.is_empty():
			return
		var k := Top.new()
		k.p = p
		FightSave.give(d, k, TOP_KEPT)
		own[0] = k
		p.world.add_extra(k))
	p.on(&"skill", func(_kind: StringName) -> void:
		Prisms._pulse(p, &"top")
		if not _gone(own[0]) and (own[0] as Top).fall < 0.0:
			_top_whip(p, own[0])
			return
		var k := Top.new()
		k.p = p
		k.position = Mx.clamp_to_rect(p.position + Vector2(24.0 * p.facing, 8.0), Cfg.ARENA, 30.0)
		var e := p.world.nearest_enemy(p.position)
		k.vel = ((e.position - k.position).normalized() if e != null else Vector2(p.facing, 0.0)) * TOP_FAST
		own[0] = k
		p.world.add_extra(k)
		ToysLook.fx_top_whip(p, k)
		Prisms._sfx(p, &"swing_3", 0.6, 1.5, true), PRISM)


## He cracks the whip: it is as fast as new, it hits harder, and it goes for the nearest enemy.
static func _top_whip(p: Player, k: Top) -> void:
	k.level = mini(k.level + 1, TOP_MAX)
	k.left = TOP_LIFE
	k.since = 0.0
	k.hop = 1.0
	var e := p.world.nearest_enemy(k.position)
	var way := e.position - k.position if e != null else k.position - p.position
	if way == Vector2.ZERO:
		way = Vector2(p.facing, 0.0)
	k.vel = way.normalized() * TOP_FAST
	ToysLook.fx_top_whip(p, k)
	G.haptic(1)
	Prisms._sfx(p, &"swing_3", 0.6, 1.5 + 0.12 * k.level, true)


static func _top_hits(p: Player, k: Top, e: Enemy) -> void:
	k.hit_at[e.get_instance_id()] = G.t
	k.hop = 0.7
	var n := (k.position - e.position).normalized()
	if n == Vector2.ZERO:
		n = -k.vel.normalized()
	# off to the next one near, or back the way a ball would go
	var next := _top_wants(k, k.position, TOP_NEXT)
	k.vel = ((next.position - k.position).normalized() if next != null else k.vel.bounce(n).normalized().lerp(n, 0.3).normalized()) * k.vel.length()
	var key := e.get_instance_id()
	var mult := TOP_MULT * (1.0 + TOP_MORE * k.level)
	var from := k.position
	ToysLook.fx_top_hit(p, k, e, n)
	Prisms._sfx(p, &"hit_light_2", 0.4, 1.15 + 0.06 * k.level)
	p.world.defer(0.0, func() -> void:
		var q := Prisms._alive(key)
		if q == null or p.dead:
			return
		var h := Hit.make(&"proc", mult, &"proc").with_knock(60.0).with_tag(&"prism_top")
		h.melee = false
		h.origin = from
		p.world.hit_one(q, h))


static func _top_falls(p: Player, k: Top) -> void:
	k.fall = 0.9
	k.vel = k.vel.normalized() * 110.0
	Prisms._sfx(p, &"keg_kick", 0.35, 1.5)


# --- 피아노: every third skill a shadow grows over the thickest group, and a piano falls on them ---------------------------

class PianoState:
	var n: int = 0


class Piano extends Node2D:
	var dead: bool = false
	var p: Player
	var t: float = 0.0
	var down: bool = false           # it has landed
	var look: float = 0.0            # when it looks for the group again
	var goal := Vector2.ZERO
	var flip: bool = false

	func tick(dt: float) -> void:
		t += dt
		if not is_instance_valid(p) or p.dead:
			dead = true
			return
		queue_redraw()
		if down:
			if t > PIANO_WARN + PIANO_LIES:
				dead = true
				ToysLook.fx_piano_gone(p, position)
			return
		if t < PIANO_WARN - PIANO_DROP * 0.6:
			look -= dt
			if look <= 0.0:
				look = 0.1
				goal = PrismsToys._thickest(p, goal)
			position = position.move_toward(goal, PIANO_WALK * dt)
		if t >= PIANO_WARN:
			down = true
			z_index = -6                             # (it lies under the red warnings)
			PrismsToys._piano_lands(p, position)

	func _draw() -> void:
		if is_instance_valid(p):
			ToysLook.draw_piano(self, p.job_accent())


## The middle of the thickest group (`last` when nobody is there).
static func _thickest(p: Player, last: Vector2) -> Vector2:
	var best := last
	var most := 0.0
	for e in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var mid := Vector2.ZERO
		var n := 0.0
		for o in p.world.enemies:
			if not o.dead and o.targetable and o.position.distance_squared_to(e.position) < 150.0 * 150.0:
				var w := 2.0 if o.big() else 1.0
				mid += o.position * w
				n += w
		# (of two that are alike the nearer one)
		n -= e.position.distance_to(p.position) * 0.0005
		if n > most:
			most = n
			best = mid / roundf(n + 0.4)
	return best


## Its keys fly out and hit those who stood beside it.
static func _piano_keys(p: Player, at: Vector2, under: Array[Enemy]) -> void:
	var hit := under.duplicate()
	for i in PIANO_KEYS:
		var e := Prisms._nearest(p, at, hit, PIANO_KEY_FAR)
		if e == null:
			return
		hit.append(e)
		var key := e.get_instance_id()
		var sec := PIANO_KEY_FLY + 0.04 * i
		ToysLook.fx_piano_key(p, at, e, sec, i)
		p.world.defer(sec, func() -> void:
			var q := Prisms._alive(key)
			if q == null or p.dead:
				return
			var h := Hit.make(&"proc", PIANO_KEY, &"proc").with_knock(50.0).with_tag(&"prism_piano_key")
			h.melee = false
			h.origin = at
			p.world.hit_one(q, h))


## The round has not begun: they stand and look at each other.
static func _face_off(p: Player) -> bool:
	return p.world.director != null and p.world.director._hold


static func _piano(p: Player) -> void:
	var st := PianoState.new()
	var g := Prisms.glyph_of(&"piano")
	st.n = PIANO_EVERY - 1               # the first one falls with the next skill
	p.set_buff(&"prism_piano", g, Prisms.HOLD, st.n)
	p.on(&"skill", func(_kind: StringName) -> void:
		st.n = mini(st.n + 1, PIANO_EVERY)
		p.set_buff(&"prism_piano", g, Prisms.HOLD, st.n), PRISM)
	p.on(&"update", func(_dt: float) -> void:
		# (with nobody there it waits)
		if st.n < PIANO_EVERY or _face_off(p) or p.world.nearest_enemy(p.position) == null:
			return
		st.n = 0
		p.set_buff(&"prism_piano", g, Prisms.HOLD, st.n)
		var k := Piano.new()
		k.p = p
		k.flip = G.rng_fx.randf() < 0.5
		k.goal = _thickest(p, p.position)
		k.position = k.goal
		p.world.add_extra(k)
		Prisms._pulse(p, &"piano"), PRISM)
	# (one that is still falling when the run is left: the next one falls at once)
	p.keep(&"piano", func() -> float: return float(PIANO_EVERY) if _flying(p, Piano, func(k: Piano) -> bool: return not k.down) > 0 else float(st.n), func(v: float) -> void:
		st.n = clampi(roundi(v), 0, PIANO_EVERY)
		p.set_buff(&"prism_piano", g, Prisms.HOLD, st.n))


static func _piano_lands(p: Player, at: Vector2) -> void:
	ToysLook.fx_piano_lands(p, at)
	G.haptic(3)
	Prisms._sfx(p, &"boss_slam", 0.8, 0.85, true)
	p.world.defer(0.0, func() -> void:
		if p.dead:
			return
		p.world.add_hitstop(PIANO_STOP)
		var h := Hit.make(&"proc", PIANO_MULT, &"proc").with_knock(150.0).with_stun(PIANO_STUN).with_tag(&"prism_piano")
		h.melee = false
		h.origin = at
		var under := p.world.enemies_in_circle(at, PIANO_R * p.area())
		for e in under:
			p.world.hit_one(e, h.clone())
			if not e.dead and not e.is_boss:
				e.pop_squash(1.7, 0.4)
		_piano_keys(p, at, under))
	# the last key comes down a good while later: ding
	p.world.defer(ToysLook.PIANO_DING, func() -> void: Prisms._sfx(p, &"level_tick", 0.6, 2.0, true))


# --- 불꽃놀이: every sixth that falls puts a rocket in the ground beside him; it whistles up and bursts over them ----------------

class RocketState:
	var kills: int = 0
	var owed: int = 0                # rockets that have not gone up yet
	var out: Array = []              # those that stand there
	var side: int = 1
	var bite: Dictionary = {}        # boss id -> what it has lost since the last one


class Firework extends Node2D:
	var dead: bool = false
	var p: Player
	var st: RocketState
	var t: float = 0.0
	var lit: float = 0.0             # how long its string has been burning
	var up: float = -1.0             # >= 0: it flies, for so long
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var z: float = 0.0
	var way: float = 0.0             # its nose, 0 = straight up

	func tick(dt: float) -> void:
		t += dt
		if not is_instance_valid(p) or p.dead:
			dead = true
			return
		queue_redraw()
		if up < 0.0:
			# (with nobody there it stands and waits)
			if not PrismsToys._face_off(p) and p.world.nearest_enemy(position, ROCKET_NEAR) != null:
				lit += dt
			if lit >= ROCKET_FUSE:
				up = 0.0
				from = position
				to = PrismsToys._thickest(p, position)
				st.owed -= 1
				st.out.erase(self)
				ToysLook.fx_rocket_off(p, position)
				Prisms._sfx(p, &"enemy_leap", 0.45, 1.9, true)
			return
		up += dt
		var u := minf(up / ROCKET_UP, 1.0)
		if u < 0.6:
			to = to.lerp(PrismsToys._thickest(p, to), 1.0 - exp(-6.3 * dt))
		var at := from.lerp(to, u * u)
		var high := minf(ROCKET_HIGH, to.y - Cfg.VIEW.position.y - 130.0)
		var was := Vector2(position.x, position.y - z)
		position = at
		z = maxf(high, 90.0) * Mx.ease(Mx.E.OUT_QUAD, u)
		var d := Vector2(position.x, position.y - z) - was
		if d.length_squared() > 0.5:
			way = lerp_angle(way, d.angle() + PI * 0.5, 1.0 - exp(-26.0 * dt))
		if u >= 1.0:
			dead = true
			PrismsToys._rocket_bursts(p, position, z)

	func _draw() -> void:
		if is_instance_valid(p):
			ToysLook.draw_rocket(self, p.job_accent())


static func _rocket(p: Player) -> void:
	var st := RocketState.new()
	var g := Prisms.glyph_of(&"rocket")
	var add := func(n: int) -> void:
		st.kills += n
		while st.kills >= ROCKET_KILLS:
			st.kills -= ROCKET_KILLS
			st.owed = mini(st.owed + 1, ROCKET_MOST)
		p.set_buff(&"prism_rocket", g, Prisms.HOLD, st.kills)
	p.set_buff(&"prism_rocket", g, Prisms.HOLD, 0)
	st.owed = 1                          # the first one stands there from the beginning
	p.on(&"kill", func(_h: Hit, _e: Enemy) -> void: add.call(1), PRISM)
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if not e.big() or h.killed or h.tag == &"prism_rocket":
			return
		# the big ones do not fall that fast: every 8 % of their health counts as one
		var key := e.get_instance_id()
		var acc: float = float(st.bite.get(key, 0.0)) + h.amount
		var step := maxf(e.max_hp * Growth.BOSS_STEP, 1.0)
		var n := int(acc / step)
		st.bite[key] = acc - n * step
		if n > 0:
			add.call(mini(n, 3)), PRISM)
	p.on(&"stage_start", func(_stage: int) -> void: st.bite.clear(), PRISM)
	p.keep(&"rocket_bite", func() -> Dictionary: return FightSave.nums(st.bite), func(d: Dictionary) -> void: st.bite = FightSave.ids(d))
	p.on(&"update", func(_dt: float) -> void:
		for i in range(st.out.size() - 1, -1, -1):
			if _gone(st.out[i]):
				st.out.remove_at(i)
		while st.out.size() < st.owed:
			var k := Firework.new()
			k.p = p
			k.st = st
			st.side = -st.side
			k.position = Mx.clamp_to_rect(p.position + Vector2(st.side * (38.0 + 26.0 * st.out.size()), 10.0), Cfg.ARENA, 24.0)
			st.out.append(k)
			p.world.add_extra(k)
			ToysLook.fx_rocket_in(p, k.position)
			Prisms._sfx(p, &"fuse", 0.4, 1.3), PRISM)
	# (one that is in the air when the run is left stands there again)
	p.keep(&"rocket", func() -> float: return (st.owed + _flying(p, Firework, func(k: Firework) -> bool: return k.up >= 0.0)) * 100.0 + st.kills, func(v: float) -> void:
		for q: Variant in st.out:
			if not _gone(q):
				q.dead = true
		st.out.clear()
		st.owed = clampi(int(v / 100.0), 0, ROCKET_MOST)
		st.kills = clampi(roundi(v) % 100, 0, ROCKET_KILLS - 1)
		p.set_buff(&"prism_rocket", g, Prisms.HOLD, st.kills))


## The nearest five of those under it get one light each; when there are fewer, some get more.
static func _rocket_bursts(p: Player, at: Vector2, z: float) -> void:
	var sky := at + Vector2(0.0, -z)
	Prisms._pulse(p, &"rocket")
	ToysLook.fx_rocket_burst(p, sky)
	Prisms._sfx(p, &"explosion_s", 0.6, 1.25, true)
	var hit: Array[Enemy] = []
	while hit.size() < ROCKET_HITS:
		var e := Prisms._nearest(p, at, hit, 330.0)
		if e == null:
			break
		hit.append(e)
	if hit.is_empty():
		return
	for i in ROCKET_HITS:
		var key := hit[i % hit.size()].get_instance_id()
		var sec := ROCKET_RAIN + 0.05 * i
		ToysLook.fx_rocket_light(p, sky, hit[i % hit.size()], sec)
		p.world.defer(sec, func() -> void:
			var e := Prisms._alive(key)
			if e == null or p.dead:
				return
			var h := Hit.make(&"proc", ROCKET_MULT, &"proc").with_knock(40.0).with_tag(&"prism_rocket")
			h.melee = false
			h.origin = sky
			p.world.hit_one(e, h))


# --- 한 줄로 묶기: a skill throws a rope round up to four of them; they stumble about, share what they take, and bump together ---

class Tie extends Node2D:
	var dead: bool = false
	var p: Player
	var ids: Array[int] = []         # in the order they hang on the rope
	var at := PackedVector2Array()   # where each of them is (was, when it is gone)
	var wide := PackedFloat32Array() # half the size of its body
	var high := PackedFloat32Array() # how high its waist is
	var trip := PackedFloat32Array() # when it stumbles next
	var t: float = 0.0
	var tug: float = -1.0            # >= 0: they are being dragged together
	var goal := Vector2.ZERO
	var jolt: float = 0.0            # one of them was hit: it runs through the rope

	func _init() -> void:
		z_index = 1

	func holds(e: Enemy) -> bool:
		return not dead and t >= ROPE_THROW and tug < 0.0 and e.get_instance_id() in ids

	func tick(dt: float) -> void:
		t += dt
		if not is_instance_valid(p) or p.dead:
			dead = true
			return
		queue_redraw()
		jolt = maxf(0.0, jolt - dt * 4.0)
		var live := 0
		var mid := Vector2.ZERO
		for i in ids.size():
			var e := Prisms._alive(ids[i])
			if e != null:
				at[i] = e.position + Vector2(0.0, -e.z)
				live += 1
				mid += e.position
		if tug >= 0.0:
			tug += dt
			for i in ids.size():
				var e := Prisms._alive(ids[i])
				if e != null and not e.leads() and not e.armored():
					e.position = e.position.move_toward(goal, 900.0 * dt * smoothstep(0.0, 0.5, tug / ROPE_TUG)) if e.position.distance_to(goal) > e.radius + 8.0 else e.position
			if tug >= ROPE_TUG:
				dead = true
				PrismsToys._rope_bonk(p, self)
			return
		if live == 0:
			dead = true
			return
		if t < ROPE_THROW:
			return
		if live < ids.size() or t >= ROPE_THROW + ROPE_TIME:
			pull(mid / live)
			return
		# it lets nobody go further than its length: they pull at each other and stumble
		for i in ids.size() - 1:
			var a := Prisms._alive(ids[i])
			var b := Prisms._alive(ids[i + 1])
			var d := b.position - a.position
			var over := d.length() - ROPE_LEN - (a.radius + b.radius) * 0.5
			if over <= 0.0:
				continue
			var step := d.normalized() * minf(over, 260.0 * dt)
			var fa := not a.leads() and not a.armored()
			var fb := not b.leads() and not b.armored()
			if fa:
				a.position += step * (0.5 if fb else 1.0)
			if fb:
				b.position -= step * (0.5 if fa else 1.0)
			if t > trip[i] and over > 4.0:
				trip[i] = t + 0.75
				PrismsToys._rope_trips(a if (int(t * 1.4) + i) % 2 == 0 else b, d)

	## The rope is pulled tight.
	func pull(to: Vector2) -> void:
		if tug >= 0.0:
			return
		tug = 0.0
		goal = to
		for id in ids:
			var e := Prisms._alive(id)
			if e != null and (e.leads() or e.armored()):
				goal = e.position        # (that one does not move: the others go to it)

	func _draw() -> void:
		if is_instance_valid(p):
			ToysLook.draw_rope(self, p.job_accent())


static func _rope_trips(e: Enemy, d: Vector2) -> void:
	if e.leads() or e.armored():
		return
	e.add_slow(0.45, 0.5)
	e.pop_squash(1.3, 0.72)
	e.hit_reel(d, 0.9)
	G.fx.dust(e.position, 3)


static func _rope(p: Player) -> void:
	var own: Array = [null]
	p.keep(&"rope", func() -> Array:
		if _gone(own[0]):
			return []
		var k: Tie = own[0]
		return [k.ids.map(func(id: int) -> int: return FightSave.foe_num(id)).filter(func(n: int) -> bool: return n >= 0), k.t, k.tug, k.goal], func(a: Array) -> void:
		var on: Array[Enemy] = []
		for n: int in (a[0] if a.size() == 4 else []):
			if FightSave.foe(n) != null:
				on.append(FightSave.foe(n))
		if on.is_empty():
			return
		var k := _tie(p, on)
		k.t = float(a[1])
		k.tug = float(a[2])
		k.goal = a[3]
		for i in on.size():
			k.trip[i] = maxf(k.trip[i], k.t + 0.15)
		own[0] = k)
	p.on(&"skill", func(_kind: StringName) -> void:
		if not _gone(own[0]):
			# the old one is pulled tight first
			var old: Tie = own[0]
			var mid := Vector2.ZERO
			for q in old.at:
				mid += q
			old.pull(mid / maxi(old.at.size(), 1))
		var first := p.world.nearest_enemy(p.position)
		if first == null:
			return
		var got: Array[Enemy] = [first]
		while got.size() < ROPE_MANY:
			# always the one nearest to the last, but none far from the first
			var e := Prisms._nearest(p, got[-1].position, got, ROPE_REACH)
			if e == null or e.position.distance_to(first.position) > ROPE_REACH:
				break
			got.append(e)
		own[0] = _tie(p, got)
		Prisms._pulse(p, &"rope")
		Prisms._sfx(p, &"swing_2", 0.6, 1.3, true), PRISM)
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if _gone(own[0]) or not h.is_direct() or not (own[0] as Tie).holds(e):
			return
		var k: Tie = own[0]
		# (the share is of what was dealt; it goes through the damage multiplier again, and one of the big ones
		# through 보스 사냥 again: take both out)
		var worth := h.amount * ROPE_SHARE / maxf(p.stats.get_stat(&"dmg_mul"), 0.01)
		if e.big():
			worth /= maxf(p.stats.get_stat(&"big_dmg"), 0.01)
		if worth <= 0.0:
			return
		k.jolt = 1.0
		var from := e.position
		for id in k.ids:
			if id == e.get_instance_id():
				continue
			p.world.defer(0.05, func() -> void:
				var q := Prisms._alive(id)
				if q == null or p.dead:
					return
				var s := Hit.make(&"proc", 0.0, &"proc").with_knock(0.0).with_tag(&"prism_rope")
				s.flat = worth
				s.can_crit = false
				s.melee = false
				s.origin = from
				p.world.hit_one(q, s)), PRISM)


## The rope round these, thrown just now.
static func _tie(p: Player, got: Array[Enemy]) -> Tie:
	var k := Tie.new()
	k.p = p
	for i in got.size():
		k.ids.append(got[i].get_instance_id())
		k.at.append(got[i].position)
		k.wide.append(got[i].radius)
		k.high.append(got[i].body_h * 0.46)
		k.trip.append(ROPE_THROW + 0.15 + 0.2 * i)
	p.world.add_extra(k)
	return k


static func _rope_bonk(p: Player, k: Tie) -> void:
	var at := k.goal
	ToysLook.fx_rope_bonk(p, k)
	G.haptic(2)
	Prisms._sfx(p, &"hit_heavy", 0.7, 1.2, true)
	var ids := k.ids.duplicate()
	p.world.defer(0.0, func() -> void:
		if p.dead:
			return
		for id: int in ids:
			var e := Prisms._alive(id)
			if e == null:
				continue
			var h := Hit.make(&"proc", ROPE_BONK, &"proc").with_knock(0.0).with_stun(ROPE_STUN).with_tag(&"prism_rope_end")
			h.melee = false
			h.origin = at
			p.world.hit_one(e, h)
			if not e.dead and not e.is_boss:
				e.pop_squash(0.62, 1.4))
