class_name ToysLook
## How the prisms of prisms_toys.gd look in a round. Everything here is a page of the brush book `toys`
## (tools/fx/toys_prisms.py): ink, the hero's own colour and white, several drawings of every thing.

const TILE := 66.0                  # px of floor one piece of the crayon line covers
const LINE_W := 15.0                # its page is wider than the line: the wax itself is about 8
const SNAP_TIME := 0.34
const SNAP_PTS := 40
const SNAP_OVER := 5                # the two ends run past each other by this many points

static var A_CHALK := Brush.art(&"toys", &"chalk")
static var A_DAB := Brush.art(&"toys", &"dab")
static var A_CRAYON := Brush.art(&"toys", &"crayon")
static var A_SNAP := Brush.art(&"toys", &"snap")

static var A_MOCK := Brush.art(&"toys", &"mock")
static var A_WAD := Brush.art(&"toys", &"wad")
static var A_SWING := Brush.art(&"base", &"swing")
static var A_PUFF := Brush.art(&"base", &"puff")
static var A_STOMP := Brush.art(&"toys", &"stomp")
static var A_DUCK := Brush.art(&"toys", &"duck")
static var A_EGG := Brush.art(&"toys", &"egg")
static var A_FEATHER := Brush.art(&"toys", &"feather")
static var A_BROLLY := Brush.art(&"toys", &"brolly")
static var A_PING := Brush.art(&"toys", &"ping")
static var A_DUST := Brush.art(&"base", &"dust")
static var A_STREAK := Brush.art(&"base", &"streak")
static var A_STONE := Brush.art(&"toys", &"slab")
static var A_TALLY := Brush.art(&"toys", &"notch")
static var A_TOP := Brush.art(&"toys", &"top")
static var A_LASH := Brush.art(&"base", &"lash")
static var A_BOOM := Brush.art(&"base", &"boom")
static var A_PIANO := Brush.art(&"toys", &"piano")
static var A_SHADE := Brush.art(&"toys", &"shade")
static var A_KEY := Brush.art(&"toys", &"key")
static var A_NOTE := Brush.art(&"toys", &"note")
static var A_ROCKET := Brush.art(&"toys", &"rocket")
static var A_SPARK := Brush.art(&"toys", &"spark")
static var A_ROPE := Brush.art(&"toys", &"rope")
static var A_WRAP := Brush.art(&"toys", &"wrap")
static var A_BURST := Brush.art(&"base", &"burst")


# --- 동그라미 그리기 ---

## The line, laid piece by piece. A piece belongs to a stretch of the way he ran, so it lies still on the floor
## while he runs on; as it grows old it wears off: whole, worn, crumbs, gone.
static func draw_chalk(c: PrismsToys.Chalk, acc: Color) -> void:
	if A_CHALK == null or c.n < 2:
		return
	var beat := int(G.t * 5.0)
	var max_n := PrismsToys.LOOP_MAX
	var end := c.first + c.n
	var tile := -1
	var a := c.at[c.first % max_n]
	var s := c.run[c.first % max_n]
	var way := (c.at[(c.first + 1) % max_n] - a).normalized()
	var i := c.first
	while i < end:
		i += 1
		var b: Vector2
		var s2: float
		var left: float
		if i < end and c.run[i % max_n] < c.tip_run:
			b = c.at[i % max_n]
			s2 = c.run[i % max_n]
			left = PrismsToys.LOOP_LIFE - (c.age - c.when[i % max_n])
		else:
			b = c.tip                           # the last bit, up to the crayon
			s2 = c.tip_run
			left = PrismsToys.LOOP_LIFE
			i = end
		if s2 - s < 0.5:
			continue
		var next := b
		if i + 1 < end:
			next = c.at[(i + 1) % max_n]
		var tg := (b - a).normalized() + (next - b).normalized()
		tg = (b - a).normalized() if tg.length_squared() < 0.01 else tg.normalized()
		var w := LINE_W * (0.6 + 0.4 * clampf(left / 0.7, 0.0, 1.0)) * 0.5
		if tile < 0 or int(s / TILE) != tile:
			tile = int(s / TILE)
			Brush._open(A_CHALK, 2 if left < 0.28 else (1 if left < 0.8 else 0), tile * 2 + beat, acc, Brush.PLAIN)
			Brush._to(c, a + Vector2(way.y, -way.x) * w, a - Vector2(way.y, -way.x) * w, fposmod(s, TILE) / TILE, true)
		var nr := Vector2(tg.y, -tg.x) * w
		var cut := (tile + 1) * TILE
		if s2 >= cut:
			var q := a.lerp(b, (cut - s) / (s2 - s))
			Brush._to(c, q + nr, q - nr, 1.0, false)
			tile += 1
			Brush._open(A_CHALK, 2 if left < 0.28 else (1 if left < 0.8 else 0), tile * 2 + beat, acc, Brush.PLAIN)
			Brush._to(c, q + nr, q - nr, 0.0, true)
		Brush._to(c, b + nr, b - nr, (s2 - tile * TILE) / TILE, false)
		a = b
		s = s2
		way = tg
	if c.hint >= 0:
		_draw_hint(c, acc)


static func draw_crayon(c: PrismsToys.Crayon, acc: Color) -> void:
	var f := int(G.t * 11.0) % 3 if c.busy > 0.2 else int(G.t * 3.0) % 3
	Ink.ellipse(c, Vector2(0.0, 0.0), 9.0, 3.0, Pal.a(Pal.DARK, 0.14))
	var shake := sin(G.t * 38.0) * 2.4 * c.busy
	var up := Vector2(shake, -c.z)
	if c.z > 0.0:
		var half := 16.0 * minf(1.0, c.z / 16.0)   # it turns over round its middle, not round its tip
		var d := Vector2.from_angle(c.lean + c.spin)
		Brush.put(c, A_CRAYON, f, 0, up + Vector2(0.0, -half) - d.orthogonal() * half, d, 15.5, acc)
		return
	Brush.put(c, A_CRAYON, f, 0, up, Vector2.from_angle(c.lean), 15.5, acc)


## The two ends want to join: dabs of crayon run from him to the line.
static func _draw_hint(c: PrismsToys.Chalk, acc: Color) -> void:
	var from := c.tip
	var to := c.at[c.hint % PrismsToys.LOOP_MAX]
	var d := to - from
	var l := d.length()
	if l < 20.0:
		return
	d /= l
	var x := fposmod(G.t * 90.0, 22.0)
	var i := 0
	while x < l - 6.0:
		var q := from + d * x
		Brush.line(c, A_DAB, 0, i, q, q + d * 13.0, 9.0, acc)
		x += 22.0
		i += 1


## Crumbs of crayon where somebody stepped on the line.
static func fx_prick(p: Player, at: Vector2) -> void:
	G.fx.play(A_PING, at + Vector2(0, -2), Vector2(0.0, -1.0), 15.0, 0.18, {"col": p.job_accent()})


## `m` points at even distances round the closed loop.
static func even(loop: PackedVector2Array, m: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(m)
	var k := loop.size()
	var all := 0.0
	for i in k:
		all += loop[i].distance_to(loop[(i + 1) % k])
	var step := all / m
	var i := 0
	var run := 0.0
	var seg := loop[0].distance_to(loop[1 % k])
	for j in m:
		var want := step * j
		while run + seg < want and i < k - 1:
			run += seg
			i += 1
			seg = loop[i].distance_to(loop[(i + 1) % k])
		out[j] = loop[i].lerp(loop[(i + 1) % k], clampf((want - run) / maxf(seg, 0.001), 0.0, 1.0))
	return out


static var _ring := PackedVector2Array()

## It shuts wet and loaded (the world stands still on that drawing), is yanked tight, and the hair splits.
static func draw_snap(s: PrismsToys.Snap, acc: Color) -> void:
	if A_SNAP == null:
		return
	var f := 0
	var t := s.t
	if t > 0.2:
		f = 3
	elif t > 0.13:
		f = 2
	elif t > 0.04:
		f = 1
	var pull := clampf((t - 0.017) / PrismsToys.LOOP_TIGHT, 0.0, 1.0)
	pull = 1.0 - (1.0 - pull) * (1.0 - pull)
	var k := lerpf(1.0, 0.56, pull)
	if t > 0.1:
		k += 0.16 * (1.0 - pow(1.0 - clampf((t - 0.1) / 0.2, 0.0, 1.0), 2.0))      # and gives again
	var m := s.pts.size()
	if _ring.size() != m + SNAP_OVER:
		_ring.resize(m + SNAP_OVER)
	var mean := 0.0
	for q in s.pts:
		mean += q.distance_to(s.mid)
	mean /= m
	for i in m + SNAP_OVER:
		var v := s.pts[i % m] - s.mid
		# a line that is pulled tight gets rounder
		v = v.lerp(v.normalized() * mean, 0.55 * pull) * k
		if i >= m or i < SNAP_OVER:
			v *= 1.0 + (0.07 if i >= m else -0.05)
		_ring[i] = s.mid + v
	var w := 34.0 * (1.0 if f < 2 else 1.25)
	Brush.lay(s, A_SNAP, f, s.hand, _ring, w, acc)


# --- 따라쟁이 ---

## Where the wide drawing goes under the white one: a new set for each of the three drawings, so the outline is
## never quite the same.
const RIM: Array = [
	[Vector2(-2.3, -1.6), Vector2(2.0, -2.2), Vector2(2.4, 1.7), Vector2(-1.8, 2.3)],
	[Vector2(-1.8, -2.4), Vector2(2.5, -1.5), Vector2(1.7, 2.3), Vector2(-2.4, 1.5)],
	[Vector2(-2.5, -1.9), Vector2(1.7, -1.8), Vector2(2.1, 2.4), Vector2(-2.1, 1.7)]]


## The hero's figure in one flat tone (the node's material sees to that), weapon and hat and all. Both together
## make a man drawn in outline: a child's drawing of the hero.
static func draw_copy(ci: PrismsToys.CopyInk, c: PrismsToys.Copy, edge: bool) -> void:
	var fig := c.figs[c.show_i]
	var up := -c.zs[c.show_i] - 26.0 * sin(PI * c.hop) * (1.0 - c.hop)
	var beat := int(G.t * 8.0) % 3
	var sq := 1.0 + 0.16 * sin(PI * c.hop) * (1.0 if c.hop < 0.5 else -0.6)
	var f := Vector2(float(c.face) * (2.0 - sq), sq)
	var job := c.p.job
	if edge:
		for o: Vector2 in RIM[beat]:
			ci.draw_set_transform(Vector2(o.x, up + o.y), 0.0, f)
			_figure(ci, job, fig)
	else:
		ci.draw_set_transform(Vector2(0.0, up), 0.0, f)
		_figure(ci, job, fig)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _figure(ci: CanvasItem, job: Job, fig: Rig.Joints) -> void:
	if job != null:
		job.draw_back(ci, fig)
	Rig.draw(ci, fig, Pal.DARK, Color(0, 0, 0, 0), 0.0, Pal.DARK, -1.0, Rig.HEAD_RING)
	if job != null:
		job.draw_front(ci, fig)


## Under the two of them: his shadow. Over them comes the face (see draw_copy_face).
static func draw_copy_floor(c: PrismsToys.Copy) -> void:
	if c.show_i >= 0:
		Ink.ellipse(c, Vector2.ZERO, 15.0, 5.0, Pal.a(Pal.DARK, 0.14))


static func draw_copy_face(ci: CanvasItem, c: PrismsToys.Copy) -> void:
	if c.show_i < 0:
		return
	var fig := c.figs[c.show_i]
	var up := -c.zs[c.show_i] - 26.0 * sin(PI * c.hop) * (1.0 - c.hop)
	var ax := fig.head_ax
	var f := float(c.face)
	ci.draw_set_transform(Vector2(0.0, up), 0.0, Vector2(f, 1.0))
	Brush.stamp(ci, A_MOCK, int(G.t * 5.0) % 3, 0, fig.p[Rig.J_HEAD], Vector2(-ax.y, ax.x) * 11.0, ax * -11.0, c.p.job_accent())
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## He comes, he goes: a puff.
static func fx_gone(at: Vector2) -> void:
	G.fx.play(A_PUFF, at + Vector2(0, -44), Vector2.RIGHT, 34.0, 0.22, {"col": Pal.DARK})


## His swing: the smear of the hero's own hand, in one light stroke.
static func fx_copy_swing(p: Player, c: PrismsToys.Copy, way: Vector2, reach: float) -> void:
	var a := way.angle()
	var s := float(c.face)
	G.fx.play_arc(A_SWING, c.position + Vector2(0, -40), maxf(reach * 0.62, 40.0), a - 1.0 * s, a + 0.85 * s, 22.0, 0.14, {"col": p.job_accent()})


## A ball of paper in a low curve.
static func fx_copy_throw(p: Player, c: PrismsToys.Copy, e: Enemy, sec: float) -> void:
	var from := c.position + Vector2(14.0 * c.face, -58.0)
	var key := e.get_instance_id()
	var to: Array[Vector2] = [e.chest()]
	var acc := p.job_accent()
	var up := 10.0 + 50.0 * sec
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var foe := instance_from_id(key) as Enemy
		if foe != null and not foe.dead:
			to[0] = foe.chest()
		var at := from.lerp(to[0], u) + Vector2(0.0, -up * 4.0 * u * (1.0 - u))
		Brush.put(ci, A_WAD, int(u * sec * 22.0) % 3, 0, at, Vector2.from_angle(u * sec * 9.0), 8.5, acc), sec)


# --- 거인 ---

## How large he is `age` seconds after he began to grow and `left` seconds before it is over: he swells past his
## size and settles; at the end he shivers, and is small again with a last wobble.
static func giant_size(age: float, left: float) -> float:
	var more := PrismsToys.GIANT_SIZE - 1.0
	var u := clampf(age / PrismsToys.GIANT_UP, 0.0, 1.0)
	var k := 1.0 - pow(1.0 - u, 3.0) + 0.34 * sin(PI * u) * u
	if left < PrismsToys.GIANT_DOWN:
		var d := clampf(left / PrismsToys.GIANT_DOWN, 0.0, 1.0)
		k *= d * d - 0.16 * sin(PI * d) * (1.0 - d)
	elif left < 0.8:
		k *= 1.0 + 0.05 * sin(left * 42.0)
	return 1.0 + more * k


static func fx_giant_up(p: Player) -> void:
	G.fx.play(A_DUST, p.position, Vector2.RIGHT, 60.0, 0.26, {"col": p.job_accent(), "under": true})


static func fx_stomp(at: Vector2, r: float) -> void:
	G.fx.play(A_STOMP, at, Vector2(1.0 if G.rng_fx.randf() < 0.5 else -1.0, 0.0), r * 0.75, 0.3, {"col": Pal.DARK, "under": true})


# --- 오리 가족 ---

const DUCK_SIZE := 18.0

static func draw_duck(k: PrismsToys.Duck, acc: Color) -> void:
	var r := DUCK_SIZE * k.size
	Ink.ellipse(k, Vector2.ZERO, r * 0.62, r * 0.2, Pal.a(Pal.DARK, 0.14))
	var up := Vector2(0.0, -k.z)
	if k.mode == PrismsToys.Duck.EGG:
		var u := k.t / PrismsToys.DUCK_HATCH
		var f := 0
		if u > 0.72:
			f = 2
		elif u > 0.3:
			f = int(k.t * 14.0) % 2
		Brush.put(k, A_EGG, f, 0, up, Vector2.RIGHT, r * 1.02, acc)
		return
	var f := 1
	if k.mode == PrismsToys.Duck.FLEE:
		f = 5 + int(k.t * 14.0) % 2
	elif k.peck > 0.0:
		f = 4
	elif k.pace > 0.0:
		f = int(k.step) % 4
	else:
		f = 1 if sin(G.t * 2.2 + k.size * 40.0) > -0.4 else 3
	Brush.put(k, A_DUCK, f, 0, up, Vector2(k.face, 0.0), r, acc, Brush.PLAIN, 1.0, k.face < 0)


static func fx_hatch(p: Player, at: Vector2) -> void:
	G.fx.play(A_EGG, at, Vector2.RIGHT, DUCK_SIZE * 1.3, 0.2, {"col": p.job_accent(), "from": 3})


static func fx_duck_gone(at: Vector2) -> void:
	G.fx.play(A_PUFF, at + Vector2(0, -14), Vector2.RIGHT, 16.0, 0.2, {"col": Pal.DARK})


## Feathers that rock down to the floor.
static func fx_feather(p: Player, at: Vector2, n: int) -> void:
	var acc := p.job_accent()
	for i in n:
		var from := at + Vector2(G.rng_fx.randf_range(-10.0, 10.0), -16.0)
		var drift := Vector2(G.rng_fx.randf_range(-34.0, 34.0), G.rng_fx.randf_range(6.0, 18.0))
		var turn := G.rng_fx.randf() * TAU
		var r := G.rng_fx.randf_range(11.0, 15.0)
		G.fx.custom(func(ci: CanvasItem, u: float) -> void:
			var rock := sin(turn + u * 9.0)
			var q := from + drift * u + Vector2(rock * 9.0, -26.0 * sin(minf(u * 2.2, 1.0) * PI * 0.5) * (1.0 - u) + 4.0 * absf(rock))
			Brush.put(ci, A_FEATHER, 1 + int(signf(rock) if absf(rock) > 0.35 else 0.0), 0, q, Vector2.from_angle(rock * 0.5), r * (1.0 if u < 0.85 else 0.7), acc), 0.8)


# --- 우산 ---

const BROLLY_REST := Vector2(-0.6, -0.8)
const BROLLY_SIZE := 35.0
const BROLLY_OUT := 19.0            # so far from his chest its hook begins: without a stick in sight it is a parachute

## Over his shoulder, behind him: it bobs as he runs, and turns to where the last shot came from.
static func draw_brolly(ci: CanvasItem, fig: Rig.Joints, st: PrismsToys.BrollyState, acc: Color) -> void:
	var age := G.t - st.at
	var f := int(G.t * 5.0) % 3
	var k := 1.0
	if age < 0.06:
		f = 3
		k = 0.9
	elif age < 0.13:
		f = 4
		k = 1.1
	elif age < 0.26:
		k = 1.0 + 0.1 * sin((age - 0.13) * 48.0) * (1.0 - (age - 0.13) / 0.13)
	Brush.put(ci, A_BROLLY, f, 0, fig.p[Rig.J_HIP].lerp(fig.p[Rig.J_SH], 0.45) + st.dir * BROLLY_OUT, st.dir, BROLLY_SIZE * k, acc)


static func fx_brolly(p: Player, at: Vector2, d: Vector2) -> void:
	G.fx.play(A_PING, at + Vector2(0, -44), d, 26.0, 0.16, {"col": p.job_accent()})


## A shot that flies home: a wad of ink with the hero's colour in it, turning over and over.
static func draw_returned(pr: Projectile) -> void:
	var c := Vector2(0.0, -pr.height)
	var d := pr.vel.normalized()
	var acc := pr.world.player.job_accent()
	Ink.ellipse(pr, Vector2.ZERO, 8.0, 3.0, Pal.a(Pal.DARK, 0.14))
	Brush.line(pr, A_DAB, 0, int(pr.age * 20.0) % 3, c - d * minf(46.0, pr.travelled), c, 15.0, acc)
	Brush.put(pr, A_WAD, int(pr.age * 24.0) % 3, 0, c, Vector2.from_angle(pr.age * 16.0), 10.0, acc)


# --- 징검다리 ---

const STONE_SIZE := 29.0

## How large a thing is `u` (0..1) of the way out of the floor: past its size, and settled.
static func _pop(u: float) -> float:
	return Mx.ease(Mx.E.OUT_BACK, clampf(u, 0.0, 1.0))


static func draw_steps(s: PrismsToys.Steps, acc: Color) -> void:
	for i in PrismsToys.STONE_N:
		var u := (s.t - s.up[i]) / PrismsToys.STONE_RISE
		var at := s.at[i]
		var k := _pop(u)
		if u <= 0.0:
			# it goes under at the old spot
			k = (s.up[i] - s.t) / PrismsToys.STONE_SINK if s.was[i] != Vector2.ZERO else 0.0
			at = s.was[i]
			if k <= 0.0:
				continue
		var down := s.on[i] >= 0.0
		var sq := 1.0
		if down:
			# it gives under his foot, and comes back once
			var v := s.t - s.on[i]
			sq = 1.0 - 0.3 * exp(-v * 9.0) * cos(v * 26.0)
		elif s.n_on == PrismsToys.STONE_N - 1:
			# the last one cannot wait
			var hop := absf(sin(s.t * 6.5))
			at.y -= hop * 7.0
			sq = 1.0 + 0.1 * hop
		var r := STONE_SIZE * k
		_stone(s, i, 1 if down else 0, at, Vector2(r, 0.0), Vector2(0.0, r * sq), acc)


static func _stone(ci: CanvasItem, no: int, f: int, at: Vector2, ax: Vector2, ay: Vector2, acc: Color) -> void:
	Brush.stamp(ci, A_STONE, f, no % 2, at, -ax if no >= 2 else ax, ay, acc)
	Brush.stamp(ci, A_TALLY, no, 0, at + ay * (0.12 if f == 1 else 0.0), ax * 1.0, ay * 0.86, Pal.LIGHT if f == 1 else Pal.DARK, Brush.FLAT)


static func fx_stone_step(p: Player, at: Vector2) -> void:
	G.fx.play(A_DUST, at + Vector2(0, 8), Vector2.RIGHT, 34.0, 0.2, {"col": p.job_accent(), "under": true})


static func draw_rock(k: PrismsToys.Rock, acc: Color) -> void:
	var r := STONE_SIZE
	if k.t <= 0.0:
		_stone(k, k.no, 1, Vector2(sin(G.t * 90.0) * 2.0, 0.0), Vector2(r, 0.0), Vector2(0.0, r), acc)
		return
	var u := minf(k.t / PrismsToys.STONE_FLY, 1.0)
	Ink.ellipse(k, Vector2.ZERO, 26.0 * (0.45 + 0.55 * u), 9.0 * (0.45 + 0.55 * u), Pal.a(Pal.DARK, 0.18))
	var c := Vector2(0.0, -k.z - 8.0)
	# what it leaves in the air: up it goes with a stroke under it, down with one over it
	if u < 0.34:
		Brush.line(k, A_STREAK, 1, k.no, Vector2(0.0, 0.0), c + Vector2(0.0, 6.0), 17.0, Pal.DARK)
	elif u > 0.78:
		Brush.line(k, A_STREAK, 0, k.no, c + Vector2(0.0, -96.0), c, 24.0, acc)
	var turn := (1.0 if k.no % 2 == 0 else -1.0) * (1.0 - smoothstep(0.1, 0.78, u)) * 5.6
	var d := Vector2.from_angle(turn) * r
	_stone(k, k.no, 1, c, d, d.orthogonal() * -1.0 * (1.0 if u < 0.78 else 1.12), acc)


## It lands on a head: the floor jumps, the stone hops off to the side and is dust.
static func fx_stone_land(p: Player, at: Vector2, no: int) -> void:
	var acc := p.job_accent()
	fx_stomp(at, 62.0)
	G.fx.shake(0.2)
	var top := at + Vector2(0.0, -34.0)
	var way := 1.0 if no % 2 == 0 else -1.0
	G.fx.play(A_PING, top, Vector2.UP, 26.0, 0.16, {"col": acc})
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if u >= 0.92:
			return
		var q := top + Vector2(way * 54.0 * u, -52.0 * sin(minf(u * 1.25, 1.0) * PI) + 34.0 * u)
		var d := Vector2.from_angle(way * u * 5.0) * STONE_SIZE * (0.92 - 0.3 * u)
		_stone(ci, no, 1, q, d, d.orthogonal() * -1.0, acc), 0.34)
	p.world.defer(0.32, func() -> void: G.fx.play(A_PUFF, at + Vector2(way * 54.0, -6.0), Vector2.RIGHT, 15.0, 0.18, {"col": Pal.DARK, "from": 1}))


# --- 팽이 ---

static func _top_size(level: int) -> float:
	return 24.0 * (1.0 + 0.13 * level)


static func draw_top(k: PrismsToys.Top, acc: Color) -> void:
	var r := _top_size(k.level)
	if k.fall >= 0.0:
		# it lies on its side, rocks, and is gone
		var u := 1.0 - k.fall / 0.9
		var side := 1.0 if k.vel.x >= 0.0 else -1.0
		var tip := side * (PI * 0.56 + 0.22 * sin(u * 20.0) * (1.0 - u)) * Mx.ease(Mx.E.OUT_BACK, clampf(u * 4.0, 0.0, 1.0))
		var s := r * (1.0 - smoothstep(0.82, 1.0, u))
		Ink.ellipse(k, Vector2(side * r * 0.9, 1.0), s * 1.1, s * 0.32, Pal.a(Pal.DARK, 0.16))
		var lie := Vector2.from_angle(tip) * s
		Brush.stamp(k, A_TOP, 3, 0, Vector2(0.0, -s * 0.45 * absf(sin(tip))), lie, -lie.orthogonal(), acc)
		return
	var slow := 1.0 - clampf(k.left / PrismsToys.TOP_LIFE, 0.0, 1.0)
	var up := 22.0 * sin(k.hop * PI * 0.5)
	# the slower it turns, the wider it staggers
	var a := k.lean + sin(k.t * lerpf(9.0, 6.0, slow)) * lerpf(0.05, 0.52, slow * slow)
	Ink.ellipse(k, Vector2(0.0, 1.0), r * 0.72, r * 0.24, Pal.a(Pal.DARK, 0.18))
	if k.since < 0.5:
		var back := -k.vel.normalized()
		Brush.line(k, A_STREAK, 0, 0, back * (r * (2.6 - k.since * 3.0)) + Vector2(0.0, -r), Vector2(0.0, -r), r * 0.9, Pal.DARK)
	var d := Vector2.from_angle(a) * r
	Brush.stamp(k, A_TOP, int(k.turn) % 3, 0, Vector2(0.0, -up), d, -d.orthogonal() * (1.0 + 0.12 * k.hop), acc)


static func fx_top_whip(p: Player, k: PrismsToys.Top) -> void:
	var acc := p.job_accent()
	var way := k.vel.normalized()
	var hand := p.position + Vector2(8.0 * signf(way.x), -36.0)
	var tip := k.position + Vector2(0.0, -_top_size(k.level))
	# the whip: a cord that lies back behind him, comes over his head in a high bow, cracks on the top and rolls off it
	var reach := tip + way * 34.0
	var from := hand + Vector2(-way.x * 60.0 - 80.0 * signf(way.x), -50.0)
	var cord := PackedVector2Array()
	cord.resize(19)
	var wide := 11.0 + k.level
	const LIFE := 0.34
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var s := smoothstep(0.0, 0.5, u)                              # where its end is on the way over
		var end := from.lerp(reach, s) + Vector2(0.0, -96.0 * sin(s * PI))
		var knee := hand.lerp(end, 0.5) + Vector2(0.0, -70.0 + 34.0 * s)
		var back := smoothstep(0.62, 1.0, u)                          # it runs off after its own end
		# (laid from its thin end to his hand)
		for i in 19:
			var v := lerpf(1.0, back, i / 18.0)
			cord[i] = hand.lerp(knee, v).lerp(knee.lerp(end, v), v) + Vector2(0.0, 13.0 * sin(v * 11.0 - u * 16.0) * v * (1.1 - v) * 4.0 * (1.0 - s * 0.6))
		Brush.lay(ci, A_LASH, 0, 0, cord, wide, acc), LIFE)
	G.fx.play(A_BURST, tip - way * 6.0, -way, 26.0 + 5.0 * k.level, 0.14, {"col": acc})
	G.fx.dust(k.position, 4)


static func fx_top_wall(_p: Player, at: Vector2) -> void:
	G.fx.play(A_DUST, at, Vector2.RIGHT, 24.0, 0.16, {"col": Pal.DARK, "under": true})


static func fx_top_hit(p: Player, k: PrismsToys.Top, e: Enemy, n: Vector2) -> void:
	var at := e.position + n * e.radius + Vector2(0.0, -_top_size(k.level))
	G.fx.play(A_BURST, at, n, 20.0 + 5.0 * k.level, 0.14, {"col": p.job_accent()})


# --- 피아노 ---

const PIANO_SIZE := 60.0
const PIANO_DING := 0.92
const PIANO_KEYS := 9
const PIANO_NOTES := 4

static func draw_piano(k: PrismsToys.Piano, acc: Color) -> void:
	var r := PIANO_SIZE
	if k.down:
		var u := k.t - PrismsToys.PIANO_WARN
		var f := 2 if u < 0.09 else (3 if u < 0.24 else 4)
		var sq := 1.0
		if f == 2:
			sq = 0.86 + u * 2.0
		elif f == 4:
			var v := u - 0.24
			sq = 1.0 + 0.22 * exp(-v * 9.0) * cos(v * 30.0)
		var gone := smoothstep(PrismsToys.PIANO_LIES - 0.12, PrismsToys.PIANO_LIES, u)
		if gone < 1.0:
			var up := -26.0 * sin(clampf((u - 0.09) / 0.15, 0.0, 1.0) * PI) if f == 3 else 0.0
			Brush.stamp(k, A_PIANO, f, 0, Vector2(0.0, 24.0 + up), Vector2(-r if k.flip else r, 0.0), Vector2(0.0, r * sq * (1.0 - 0.7 * gone)), acc)
		return
	# its shadow, the shape of a grand piano: small and pale while it is high, wide and dark the nearer it comes
	var u := clampf(k.t / PrismsToys.PIANO_WARN, 0.0, 1.0)
	var w := lerpf(16.0, PIANO_SIZE * 1.12, u * u * 0.4 + u * 0.6) * (1.0 + 0.03 * sin(k.t * 30.0))
	Brush.stamp(k, A_SHADE, int(k.t * 9.0) % 2, 0, Vector2(0.0, 8.0), Vector2(-w if k.flip else w, 0.0), Vector2(0.0, w), Pal.a(Pal.DARK, 0.2 + 0.35 * u))
	var left := PrismsToys.PIANO_WARN - k.t
	if left < PrismsToys.PIANO_DROP:
		var v := left / PrismsToys.PIANO_DROP
		var z := 860.0 * (1.0 - (1.0 - v) * (1.0 - v))
		var sway := sin(k.t * 22.0) * 0.08
		var d := Vector2.from_angle(sway) * r
		for i in 3:
			var x := (i - 1) * 74.0
			Brush.line(k, A_STREAK, i % 3, i, Vector2(x, -z - 420.0 - 50.0 * (i % 2)), Vector2(x, -z - 170.0), 20.0, acc if i == 1 else Pal.DARK)
		Brush.stamp(k, A_PIANO, int(k.t * 18.0) % 2, 0, Vector2(0.0, 20.0 - z), -d if k.flip else d, -d.orthogonal() * 1.06, acc)


static func fx_piano_lands(p: Player, at: Vector2) -> void:
	var acc := p.job_accent()
	G.fx.shake(0.6)
	G.fx.zoom_punch(0.035)
	G.fx.play(A_BOOM, at + Vector2(0.0, -30.0), Vector2.UP, 150.0, 0.26, {"col": Pal.DARK, "under": true})
	for s: float in [-1.0, 1.0]:
		G.fx.play(A_PUFF, at + Vector2(s * 128.0, 4.0), Vector2(s, 0.0), 40.0, 0.36, {"col": Pal.DARK, "under": true, "flip": s < 0.0})
	# keys and notes fly out of it, turning, and fall about it
	var rr := G.rng_fx
	var go := PackedFloat32Array()       # way x, height, turn, start, which
	for i in PIANO_KEYS:
		var side := -1.0 if i % 2 == 0 else 1.0
		go.append_array([side * rr.randf_range(34.0, 190.0), rr.randf_range(110.0, 260.0), side * rr.randf_range(5.0, 12.0), rr.randf_range(0.0, 0.05), 0.0 if i % 3 != 2 else 1.0])
	# (the one that dings: high, and down beside it)
	go[0] = 96.0
	go[1] = 330.0
	go[4] = 0.0
	var tune := PackedFloat32Array()
	for i in PIANO_NOTES:
		tune.append_array([(i - 1.5) * 54.0 + rr.randf_range(-10.0, 10.0), rr.randf_range(150.0, 230.0), rr.randf() * TAU])
	const LIFE := 1.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * LIFE
		for i in PIANO_KEYS:
			var j := i * 5
			var air := PIANO_DING if i == 0 else 0.62 + 0.02 * (i % 5)
			var v := (t - go[j + 3]) / air
			if v <= 0.0 or v >= 1.0:
				continue
			var q := at + Vector2(go[j] * v, -34.0 - go[j + 1] * 4.0 * v * (1.0 - v) + 40.0 * v)
			var d := Vector2.from_angle(go[j + 2] * v) * 21.0
			Brush.stamp(ci, A_KEY, int(go[j + 4]), 0, q, d, -d.orthogonal(), acc)
		for i in PIANO_NOTES:
			var j := i * 3
			var v := (t - 0.12 - 0.07 * i) / 0.75
			if v <= 0.0 or v >= 1.0:
				continue
			var q := at + Vector2(tune[j] + sin(v * 9.0 + tune[j + 2]) * 12.0, -70.0 - tune[j + 1] * Mx.ease(Mx.E.OUT_CUBIC, v))
			var s := 25.0 * minf(v * 7.0, 1.0) * (1.0 - smoothstep(0.86, 1.0, v))
			Brush.put(ci, A_NOTE, i % 3, 0, q, Vector2.from_angle(sin(v * 9.0 + tune[j + 2]) * 0.25), s, acc), LIFE)


## One key flies at somebody who stood beside it, turning over and over.
static func fx_piano_key(p: Player, at: Vector2, e: Enemy, sec: float, no: int) -> void:
	var acc := p.job_accent()
	var key := e.get_instance_id()
	var last: Array[Vector2] = [e.chest()]
	var from := at + Vector2(0.0, -40.0)
	var turn := (1.0 if last[0].x > from.x else -1.0) * 13.0
	var high := 120.0 + 20.0 * no
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var q := Prisms._alive(key)
		if q != null:
			last[0] = q.chest()
		var c := from.lerp(last[0], u) + Vector2(0.0, -high * 4.0 * u * (1.0 - u))
		var d := Vector2.from_angle(turn * u) * 26.0
		Brush.stamp(ci, A_KEY, no % 2, 0, c, d, -d.orthogonal(), acc), sec)
	p.world.defer(sec, func() -> void: G.fx.play(A_PING, last[0], Vector2.UP, 28.0, 0.16, {"col": acc}))


static func fx_piano_gone(_p: Player, at: Vector2) -> void:
	for s: float in [-1.0, 1.0]:
		G.fx.play(A_PUFF, at + Vector2(s * 46.0, -8.0), Vector2(s, 0.0), 30.0, 0.26, {"col": Pal.DARK, "under": true})


# --- 불꽃놀이 ---

const ROCKET_SIZE := 25.0
const FLOWER_N := 26
static var _flowers: Array[PackedVector2Array] = []

static func draw_rocket(k: PrismsToys.Firework, acc: Color) -> void:
	var r := ROCKET_SIZE
	if k.up < 0.0:
		var u := _pop(k.t / 0.16)
		var burn := clampf(k.lit / PrismsToys.ROCKET_FUSE, 0.0, 1.0)
		var shake := sin(G.t * 70.0) * 0.06 * burn
		Ink.ellipse(k, Vector2.ZERO, 11.0, 4.0, Pal.a(Pal.DARK, 0.2))
		var d := Vector2.from_angle(shake) * r
		Brush.stamp(k, A_ROCKET, int(G.t * 14.0) % 2 if burn > 0.0 else 4, 0, Vector2(0.0, 3.0), d, -d.orthogonal() * u, acc)
		return
	var up := Vector2.from_angle(k.way)
	var nose := Vector2(0.0, -k.z)
	Ink.ellipse(k, Vector2.ZERO, 12.0, 4.5, Pal.a(Pal.DARK, 0.18))
	var back := up.orthogonal() * -1.0
	Brush.line(k, A_STREAK, 0, int(G.t * 20.0), nose + back * (40.0 + 110.0 * minf(k.up * 5.0, 1.0)), nose - back * 30.0, 20.0, Pal.DARK)
	Brush.stamp(k, A_ROCKET, 2 + int(G.t * 18.0) % 2, 0, nose, up * r, back * r, acc)


static func fx_rocket_in(_p: Player, at: Vector2) -> void:
	G.fx.dust(at, 3)


static func fx_rocket_off(p: Player, at: Vector2) -> void:
	G.fx.play(A_PUFF, at + Vector2(0.0, -8.0), Vector2.UP, 26.0, 0.3, {"col": Pal.DARK})
	G.fx.play(A_DUST, at, Vector2.RIGHT, 34.0, 0.22, {"col": p.job_accent(), "under": true})


## What a rocket draws in the sky: a flower, a heart, a laughing face, a star. (Places from -1 to 1, 26 of them.)
static func _flower(which: int) -> PackedVector2Array:
	if _flowers.is_empty():
		for f in 4:
			var q := PackedVector2Array()
			for i in FLOWER_N:
				var u := float(i) / FLOWER_N
				match f:
					0:                       # two rings of petals
						q.append(Vector2.from_angle(TAU * i / 16.0) if i < 16 else Vector2.from_angle(TAU * (i - 15.5) / 10.0) * 0.52)
					1:                       # a heart
						var a := TAU * u
						q.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) / 16.0)
					2:                       # a face that laughs
						if i < 15:
							q.append(Vector2.from_angle(TAU * i / 15.0))
						elif i < 19:
							q.append(Vector2(-0.34 if i < 17 else 0.34, -0.42 if i % 2 == 0 else -0.2))
						else:
							q.append(Vector2.from_angle(PI * (0.12 + 0.76 * (i - 19) / 6.0)) * 0.6)
					_:                       # a star
						var s := u * 10.0
						var c := int(s)
						var p0 := Vector2.from_angle(-PI * 0.5 + TAU * c / 10.0) * (1.05 if c % 2 == 0 else 0.44)
						var p1 := Vector2.from_angle(-PI * 0.5 + TAU * (c + 1) / 10.0) * (0.44 if c % 2 == 0 else 1.05)
						q.append(p0.lerp(p1, s - c))
			_flowers.append(q)
	return _flowers[which % 4]


static func fx_rocket_burst(p: Player, sky: Vector2) -> void:
	var acc := p.job_accent()
	var which := G.rng_fx.randi() % 4
	var pts := _flower(which)
	var size := 122.0
	var tilt := G.rng_fx.randf_range(-0.16, 0.16)
	G.fx.shake(0.25)
	G.fx.play(A_BURST, sky, Vector2.UP, 58.0, 0.14, {"col": acc})
	const LIFE := 0.95
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * LIFE
		# out in a rush, it hangs there, it sinks and goes out
		var out := Mx.ease(Mx.E.OUT_QUINT, minf(t / 0.34, 1.0))
		var sink := maxf(0.0, t - 0.5) * 60.0
		for i in FLOWER_N:
			var d := pts[i].rotated(tilt)
			var q := sky + d * size * out + Vector2(0.0, sink)
			var hand := 0 if i % 3 != 1 else 1
			if t < 0.2:
				Brush.put(ci, A_SPARK, 0, hand, q - d * 10.0, d.normalized(), 32.0, acc)
			elif t < 0.74 + 0.02 * (i % 6):
				var tw := 0.84 + 0.2 * sin(t * 24.0 + i * 2.1)
				Brush.put(ci, A_SPARK, 1, hand, q, Vector2.from_angle(i * 1.3), 38.0 * tw, acc)
			else:
				Brush.put(ci, A_SPARK, 2, hand, q, Vector2.from_angle(i * 1.3), 27.0, acc), LIFE)


## One light comes down on a head.
static func fx_rocket_light(p: Player, sky: Vector2, e: Enemy, sec: float) -> void:
	var acc := p.job_accent()
	var key := e.get_instance_id()
	var last: Array[Vector2] = [e.chest()]
	var a := (last[0] - sky).orthogonal().normalized() * G.rng_fx.randf_range(-60.0, 60.0)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var q := Prisms._alive(key)
		if q != null:
			last[0] = q.chest()
		var k := u * u
		var at := sky.lerp(last[0], k) + a * sin(k * PI)
		var k2 := maxf(0.0, u - 0.16) * maxf(0.0, u - 0.16)
		var tail := sky.lerp(last[0], k2) + a * sin(k2 * PI)
		Brush.line(ci, A_SPARK, 0, 0, tail, at + (at - tail).limit_length(12.0), 24.0, acc), sec)
	p.world.defer(sec, func() -> void: G.fx.play(A_PING, last[0], Vector2.UP, 26.0, 0.16, {"col": acc}))


# --- 한 줄로 묶기 ---

const ROPE_W := 15.0

## A length of rope from a to b that hangs through by `sag` and shakes by `wave`.
static func _rope_line(ci: CanvasItem, a: Vector2, b: Vector2, sag: float, wave: float, w: float, acc: Color) -> void:
	var l := a.distance_to(b)
	if l < 4.0:
		return
	var n := clampi(int(l / 14.0), 3, 22)
	var tile := w * 4.0
	var run := 0.0
	var no := 0
	var last := a
	Brush._open(A_ROPE, 0, 0, acc, Brush.PLAIN)
	for i in n + 1:
		var u := float(i) / n
		var q := a.lerp(b, u) + Vector2(0.0, sag * 4.0 * u * (1.0 - u) + wave * sin(u * PI) * sin(u * 9.0 - G.t * 60.0))
		var tg := (q - last) if i > 0 else (b - a)
		tg = tg.normalized()
		var nr := Vector2(tg.y, -tg.x) * w * 0.5
		if i == 0:
			Brush._to(ci, q + nr, q - nr, 0.0, true)
			continue
		var s2 := run + last.distance_to(q)
		var cut := (no + 1) * tile
		if s2 >= cut and s2 > run:
			var c := last.lerp(q, (cut - run) / (s2 - run))
			Brush._to(ci, c + nr, c - nr, 1.0, false)
			no += 1
			Brush._open(A_ROPE, 0, no, acc, Brush.PLAIN)
			Brush._to(ci, c + nr, c - nr, 0.0, true)
		Brush._to(ci, q + nr, q - nr, (s2 - no * tile) / tile, false)
		run = s2
		last = q


## Where the rope goes round a body: its waist.
static func _waist(k: PrismsToys.Tie, i: int) -> Vector2:
	return k.at[i] + Vector2(0.0, -k.high[i])


static func draw_rope(k: PrismsToys.Tie, acc: Color) -> void:
	var n := k.ids.size()
	var thrown := clampf(k.t / PrismsToys.ROPE_THROW, 0.0, 1.0)
	var hand := k.p.position + Vector2(10.0 * k.p.facing, -34.0)
	# it runs out of his hand and round one after the other
	var out := thrown * (n + 0.35)
	if thrown < 1.0:
		_rope_line(k, hand, hand.lerp(_waist(k, 0), minf(out, 1.0)), -16.0 * (1.0 - thrown), 5.0, ROPE_W, acc)
	var tight := clampf(k.tug / PrismsToys.ROPE_TUG, 0.0, 1.0)
	for i in n - 1:
		var u := clampf(out - 1.0 - i, 0.0, 1.0)
		if u <= 0.0:
			break
		var a := _waist(k, i)
		var b := _waist(k, i + 1)
		var slack := maxf(0.0, PrismsToys.ROPE_LEN + (k.wide[i] + k.wide[i + 1]) * 0.5 - a.distance_to(b))
		var sag := (3.0 + slack * 0.32) * (1.0 - tight)
		if thrown < 1.0:
			sag = -14.0
		_rope_line(k, a, a.lerp(b, u), sag, 7.0 * k.jolt + (4.0 if thrown < 1.0 else 0.0), ROPE_W, acc)
	for i in n:
		var u := clampf((out - 1.0 - i) * 4.0, 0.0, 1.0) if thrown < 1.0 else 1.0
		if u <= 0.0:
			break
		var e := Prisms._alive(k.ids[i])
		if e == null:
			continue
		var sq := e.squash
		var r := k.wide[i] * 1.02 * lerpf(1.5, 1.0, u) * (1.0 - 0.12 * tight)
		var f := int(k.t * 5.0 + i) % 2
		Brush.stamp(k, A_WRAP, f, 1 if i == n - 1 else 0, _waist(k, i), Vector2(r * sq.x, 0.0), Vector2(0.0, r * sq.y), acc)


static func fx_rope_bonk(p: Player, k: PrismsToys.Tie) -> void:
	var acc := p.job_accent()
	var at := k.goal + Vector2(0.0, -30.0)
	G.fx.shake(0.28)
	G.fx.play(A_BURST, at, Vector2.UP, 62.0, 0.16, {"col": acc})
	G.fx.dust(k.goal, 5, 160.0)
	# bits of the rope and stars fly off
	var a0 := G.rng_fx.randf() * TAU
	const BITS := 9
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		for i in BITS:
			var way := Vector2.from_angle(a0 + TAU * i / BITS)
			var q := at + way * (28.0 + 78.0 * Mx.ease(Mx.E.OUT_CUBIC, u)) * Vector2(1.0, 0.8) + Vector2(0.0, 90.0 * u * u - 20.0 * u)
			if i % 3 == 0:
				var d := Vector2.from_angle(a0 + i + u * 9.0) * 17.0
				_rope_line(ci, q - d, q + d, 4.0, 0.0, 12.0 * (1.0 - 0.6 * u * u), acc)
			else:
				Brush.put(ci, A_SPARK, 1, i % 3, q, Vector2.from_angle(i + u * 3.0), 26.0 * (1.0 - u * u), acc), 0.5)
