class_name Snag
extends Node2D
## WHAT AN ENEMY PUTS IN THE HERO'S WAY: something that stands or lies on the court for a while and hurts nobody by itself.
##   WALL  he cannot walk through it. He leans against it, and after `hold` seconds of pushing it falls over. Let alone for LET_GO seconds
##         it straightens up again. A blow of his that reaches it, or that reaches somebody behind it (an arrow, a card, a hook), is worth BLOW
##         seconds of pushing and is NOT forgotten, so what holds .55 s falls at his second blow and what holds .8 s at his third, whatever his
##         job (the 도감 says so). One swing is one blow. What carries him over the floor (a leap, a throw, a skill that moves him) carries him over it.
##   WEB   it lets him in, but holds on to him: in it he walks at SLOW of his speed, and after `hold` seconds of walking it is torn.
##   WET   a slippery floor: his feet find only GRIP of the hold they have elsewhere, so he starts, turns and stops late (Player._tick_move).
## Its line is a straight piece a-b, or (r > 0) an arc round c from the angle a0 over `sweep` radians, `half` px thick to each side.
## Enemies step over all of it and their shots fly over it.
##
## The law of the fight knows them: Escape walks the hero up to a wall and no further (never through it, however light it is), and takes
## the time a web costs off his walk. So a wall needs no fairness check of its own: whoever wants to strike while it stands has to ask.
##
## Each piece of it is a child that is drawn ONCE (a log, a cone, a thread) and again only while it is shaken: World.snags holds them,
## `by` = the enemy kind that made it, and that kind's script draws it: static func snag_draw(ci, snag, piece).

enum { WALL, WEB, WET }

const BODY := 9.0                # his body against a wall: how far from its line's edge his feet stay
const BLOW := 0.3                # a blow that a wall takes is worth so many seconds of pushing
const BLOW_GAP := 0.1            # s between two blows of a skill (its arrows, its turns), for a wall
const EVERY := 24.0              # px from one point of a wall that a swing can meet to the next
const LET_GO := 0.9              # so long after his last push or swing it stays as it is ...
const EASE := 1.2                # ... and then what he has pushed is forgotten this fast (per second)
const SLOW := 0.42
const CLING := 0.3               # ... and for so long after he is out of a web
const WEB_COST := 0.35           # seconds a web costs a straight walk through it (for the law)
const GRIP := 0.1
const FALL := 0.3                # seconds it takes to go
const MOST := 8                  # more than this never stand and lie about: the oldest goes. (Only a last stop: each kind has its own limit, and no
                                 # land has all four of them: 4 wet strokes and a ring in the first, 4 threads and 2 dams in the second.)

var kind: int = WALL
var by: StringName = &""
var a: Vector2
var b: Vector2
var c: Vector2
var r: float = 0.0
var a0: float = 0.0
var sweep: float = 0.0
var half: float = 9.0
var hold: float = 0.7
var from: float = 0.0
var until: float = 0.0
var leant: float = 0.0           # seconds of pushing (or of walking in it) so far
var leant_at: float = -9.0       # when last
var beaten: float = 0.0          # how much of `leant` is blows of his: that stays
var way: Vector2 = Vector2.ZERO  # which way it was pushed last: it falls that way
var grow: float = 0.0            # the end of the arc that is still being laid: 1 the far one, -1 the one at a0, 0 it is finished
var seed_id: int = 0
var gone_at: float = -1.0        # it is falling since then
var dead: bool = false           # (World._tick_extras frees it)
var _shake: float = 0.0
var _swings: PackedInt32Array = []      # the swings that have struck it (Hit.swing_id)
var _blow_at: float = -9.0       # ... and when the last blow did


## One of its pieces: a node of its own, so a log in front of him is drawn in front of him.
class Piece extends Node2D:
	var no: int = 0
	var draw_fn: Callable

	func _draw() -> void:
		draw_fn.call(self, get_parent(), no)


## Puts one down: `d` = its values by name (kind, by, a and b, or c, r, a0 and sweep; half, hold), `spots` = where its pieces stand.
static func put(w: World, d: Dictionary, sec: float, spots: PackedVector2Array) -> Snag:
	var s := Snag.new()
	for k: String in d:
		s.set(k, d[k])
	s.from = G.t
	s.until = G.t + sec
	s.seed_id = int(G.t * 61.0) & 1023
	s.y_sort_enabled = s.kind == WALL
	s.z_index = 0 if s.kind == WALL else -6          # (under the warnings: what is red is never covered)
	for at in spots:
		s.add_piece(at)
	w.add_snag(s)
	return s


func add_piece(at: Vector2) -> void:
	var p := Piece.new()
	p.no = get_child_count()
	p.position = at
	p.draw_fn = Callable(EnemyDB._script(by), &"snag_draw")
	p.material = Ink.mat()
	if kind == WET:
		p.z_index = p.no - 2                         # (what lies flat lies in layers: see mop.gd)
	add_child(p)


func up() -> bool:
	return gone_at < 0.0 and not dead


func tick(dt: float) -> void:
	if gone_at >= 0.0:
		if G.t - gone_at >= FALL:
			dead = true
		else:
			redraw()
		return
	if G.t >= until:
		go(Vector2.ZERO)
		return
	if leant > beaten and kind != WEB and G.t - leant_at > LET_GO:
		leant = maxf(beaten, leant - EASE * dt)
	if _shake > 0.0:
		_shake -= dt
		redraw()


## It falls over, tears, dries up.
func go(dir: Vector2) -> void:
	if gone_at >= 0.0:
		return
	gone_at = G.t
	if dir != Vector2.ZERO:
		way = dir
	redraw()


func redraw() -> void:
	for p: Node2D in get_children():
		p.queue_redraw()


## 0 it stands … 1 it is gone (for whoever draws it).
func gone() -> float:
	return clampf((G.t - gone_at) / FALL, 0.0, 1.0) if gone_at >= 0.0 else 0.0


## How far it is pushed out of its place, px: it gives a little, and trembles while he leans on it.
func give() -> Vector2:
	if _shake <= 0.0:
		return Vector2.ZERO
	return way * (3.0 + 5.0 * leant / hold) + Vector2(sin(G.t * 71.0) * 1.2, 0.0)


# --- where it is ------------------------------------------------------------------------------------------

## The point of its middle line that is nearest to `p`.
func near(p: Vector2) -> Vector2:
	if r <= 0.0:
		var v := b - a
		return a + v * clampf((p - a).dot(v) / maxf(v.length_squared(), 1.0), 0.0, 1.0)
	var d := p - c
	var turn := fposmod(d.angle() - a0, TAU) if d != Vector2.ZERO else 0.0
	if turn > sweep:                             # past its ends: the nearer one
		turn = sweep if turn - sweep < TAU - turn else 0.0
	return c + Mx.dir(a0 + turn) * r


## The end of an arc that is still being laid.
func tip() -> Vector2:
	return c + Mx.dir(a0 + (sweep if grow > 0.0 else 0.0)) * r


func covers(p: Vector2, more: float = 0.0) -> bool:
	return near(p).distance_to(p) <= half + more


## Seconds until somebody who walks from `p` with the speed `v` runs into it (INF: he does not). Its ends are taken a body wider.
func meets(p: Vector2, v: Vector2) -> float:
	var sp := v.length()
	if sp < 1.0:
		return INF
	var u := v / sp
	var m := half + BODY
	if r <= 0.0:
		var q := near(p) - p
		if q.length() <= m:
			return 0.0 if q.dot(u) > 0.0 else INF
		var along := (b - a).normalized()
		var den := absf(u.cross(along))
		if den < 0.02:
			return INF
		var s := (a - p).cross(along) / u.cross(along)
		var x := (p + u * s - a).dot(along)
		if s < 0.0 or x < -m or x > (b - a).length() + m:
			return INF
		return maxf(0.0, s - m / den) / sp
	var o := p - c
	var inside := o.length() < r
	var rr := r - m if inside else r + m
	var bb := o.dot(u)
	var disc := bb * bb - o.length_squared() + rr * rr
	if disc < 0.0:
		return INF if not inside else 0.0
	var s := -bb + sqrt(disc) if inside else -bb - sqrt(disc)
	if s < 0.0:
		if not inside or bb <= 0.0:
			return INF
		s = 0.0
	var turn := fposmod((o + u * s).angle() - a0, TAU)
	var edge := m / r
	return s / sp if turn <= sweep + edge or turn >= TAU - edge else INF


# --- what it does to him ----------------------------------------------------------------------------------

## After he has moved (Player._tick_move): walls stop him and he leans on them, webs hold him. `want` = where his thumb pushes.
static func meet(p: Player, want: Vector2, dt: float) -> void:
	for s: Snag in p.world.snags:
		if s.gone_at >= 0.0 or s.dead or s.kind == WET:
			continue
		var q := s.near(p.position)
		var off := p.position - q
		var d := off.length()
		if s.kind == WEB:
			if d <= s.half + BODY and p.z <= 1.0:
				p.add_slow(SLOW, CLING)
				s.lean_on(want, dt if want != Vector2.ZERO else 0.0)
			continue
		var lim := s.half + BODY
		if d >= lim:
			continue
		var n := off / d if d > 0.5 else (-p.vel.normalized() if p.vel != Vector2.ZERO else Vector2.DOWN)
		p.position = q + n * lim
		var into := p.vel.dot(n)
		if into < 0.0:
			p.vel -= n * into
		if want.dot(n) < -0.4 * want.length():
			s.lean_on(-n, dt)


## He pushes it for `dt` seconds more.
func lean_on(dir: Vector2, dt: float) -> void:
	if dt <= 0.0:
		return
	leant += dt
	leant_at = G.t
	way = dir.normalized()
	_shake = 0.12
	if leant < hold:
		return
	go(way)
	if kind == WALL:
		Sfx.play(&"shield_break", 0.45, 0.9)
		G.fx.foe_dust(near(G.player.position), 4)
	else:
		Sfx.play(&"ui_flip", 0.4, 0.7)


## What part of its hold his feet have on the floor at `at`.
static func grip(w: World, at: Vector2) -> float:
	for s: Snag in w.snags:
		if s.kind == WET and s.gone_at < 0.0 and s.covers(at):
			return GRIP
	return 1.0


## A blow of his that covers ground (a swing, a blast): every wall that `reaches` (a point -> bool) touches takes it.
static func struck(w: World, h: Hit, from_at: Vector2, reaches: Callable) -> void:
	if h.src == &"dot":
		return
	for s: Snag in w.snags:
		if s.kind != WALL or s.gone_at >= 0.0:
			continue
		var n := maxi(ceili((s.r * s.sweep if s.r > 0.0 else s.a.distance_to(s.b)) / EVERY), 1)
		for i in n + 1:
			var u := float(i) / float(n)
			var q: Vector2 = s.a.lerp(s.b, u) if s.r <= 0.0 else s.c + Mx.dir(s.a0 + s.sweep * u) * s.r
			if reaches.call(q):
				s.take_blow(h, q - from_at)
				break


## A blow of his has reached somebody (World._resolve): it goes as deep as the body it lands in, and every wall on its way takes it too.
static func pierced(w: World, h: Hit, e: Enemy) -> void:
	if not h.is_direct():
		return
	var from_at := w.player.position
	var v := e.position - from_at
	v += v.normalized() * e.radius
	for s: Snag in w.snags:
		if s.kind == WALL and s.gone_at < 0.0 and s.between(from_at, from_at + v):
			s.take_blow(h, v)


## Does it stand between `p` and `q`?
func between(p: Vector2, q: Vector2) -> bool:
	if r <= 0.0:
		return Geometry2D.segment_intersects_segment(p, q, a, b) != null
	var v := q - p
	var o := p - c
	var l2 := v.length_squared()
	var bb := o.dot(v)
	var disc := bb * bb - l2 * (o.length_squared() - r * r)
	if l2 < 1.0 or disc < 0.0:
		return false
	for side: float in [-1.0, 1.0]:
		var u := (-bb + side * sqrt(disc)) / l2
		if u >= 0.0 and u <= 1.0 and fposmod((o + v * u).angle() - a0, TAU) <= sweep:
			return true
	return false


## One swing is one blow, however many it meets and however often it strikes on its way.
func take_blow(h: Hit, dir: Vector2) -> void:
	if h.swing_id > 0:
		if h.swing_id in _swings:
			return
		_swings.append(h.swing_id)
	elif G.t - _blow_at < BLOW_GAP:
		return
	_blow_at = G.t
	beaten += BLOW
	lean_on(dir, BLOW)


## The place of one in the list that is packed (-1: it is not in it), for an enemy that is still at work on it, and the one at that place
## once the list stands there again.
static func number(w: World, s: Variant) -> int:      # (Variant: it may be freed already)
	return w.snags.filter(func(o: Snag) -> bool: return o.gone_at < 0.0).find(s) if is_instance_valid(s) else -1


static func numbered(w: World, n: int) -> Snag:
	return w.snags[n] if n >= 0 and n < w.snags.size() else null


# --- a run that is left and taken up again (FightSave) ------------------------------------------------------

static func pack(w: World) -> Array:
	var out: Array = []
	for s: Snag in w.snags:
		if s.gone_at < 0.0:
			var spots: Array = []
			for p: Node2D in s.get_children():
				spots.append([p.position.x, Cfg.unplace_y(p.position.y)])
			out.append({"by": String(s.by), "kind": s.kind, "left": s.until - G.t, "leant": s.leant, "beaten": s.beaten, "at": spots,
				"n": [s.a.x, Cfg.unplace_y(s.a.y), s.b.x, Cfg.unplace_y(s.b.y), s.c.x, Cfg.unplace_y(s.c.y), s.r, s.a0, s.sweep, s.half, s.hold]})
	return out


static func unpack(w: World, list: Variant) -> void:
	if not (list is Array):
		return
	for d: Dictionary in list:
		var n: Array = d.n
		if not EnemyDB.exists(StringName(String(d.by))):
			continue
		var spots := PackedVector2Array()
		for q: Array in d.at:
			spots.append(Vector2(float(q[0]), Cfg.place_y(float(q[1]))))
		var s := put(w, {"by": StringName(String(d.by)), "kind": int(d.kind), "a": Vector2(float(n[0]), Cfg.place_y(float(n[1]))),
			"b": Vector2(float(n[2]), Cfg.place_y(float(n[3]))), "c": Vector2(float(n[4]), Cfg.place_y(float(n[5]))), "r": float(n[6]), "a0": float(n[7]), "sweep": float(n[8]), "half": float(n[9]), "hold": float(n[10])},
			float(d.left), spots)
		s.leant = float(d.leant)
		s.beaten = float(d.get("beaten", 0.0))
