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
static var A_STONE := Brush.art(&"toys", &"stone")
static var A_TALLY := Brush.art(&"toys", &"tally")
static var A_TOP := Brush.art(&"toys", &"top")
static var A_LASH := Brush.art(&"base", &"lash")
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

const BROLLY_REST := Vector2(-0.72, -0.69)
const BROLLY_SIZE := 34.0

## On his back, behind him: it bobs as he runs, and turns to where the last shot came from.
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
	Brush.put(ci, A_BROLLY, f, 0, fig.p[Rig.J_HIP].lerp(fig.p[Rig.J_SH], 0.2), st.dir, BROLLY_SIZE * k, acc)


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
	# the whip: a long stroke that runs from his hand to the top and rolls off it
	G.fx.play_line(A_LASH, hand, tip + way * 26.0, 26.0 + 4.0 * k.level, 0.17, {"col": acc})
	G.fx.play(A_BURST, tip - way * 6.0, -way, 26.0 + 5.0 * k.level, 0.14, {"col": acc})
	G.fx.dust(k.position, 4)


static func fx_top_wall(_p: Player, at: Vector2) -> void:
	G.fx.play(A_DUST, at, Vector2.RIGHT, 24.0, 0.16, {"col": Pal.DARK, "under": true})


static func fx_top_hit(p: Player, k: PrismsToys.Top, e: Enemy, n: Vector2) -> void:
	var at := e.position + n * e.radius + Vector2(0.0, -_top_size(k.level))
	G.fx.play(A_BURST, at, n, 20.0 + 5.0 * k.level, 0.14, {"col": p.job_accent()})
