class_name PlayLook
## How the six prisms of prisms_play.gd look in a fight. The law and the kit are PrismLook's: ink, white and the
## job's own colour, one idea each, a clean contour with a flat fill, a few frames, gone.
##   폭탄 돌리기 폭탄   부메랑 부메랑   주사위 주사위   돼지 저금통 돼지   그대로 멈춰라 쉼표 두 줄   박치기 별

const W := PrismLook.W
const BOOM_LIFT := 44.0             # the boomerang flies this high above its ground point

static var WOOD: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-25, 13), Vector2(-21, 2), Vector2(-9, -11), Vector2(1, -15), Vector2(12, -10), Vector2(22, 3), Vector2(25, 14),
	Vector2(18, 17), Vector2(9, 6), Vector2(1, -1), Vector2(-8, 6), Vector2(-17, 17)]), 3)
static var DIE: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-17, -13), Vector2(-13.5, -17), Vector2(0, -17.6), Vector2(13, -17), Vector2(17, -13), Vector2(17.6, 0), Vector2(17, 13),
	Vector2(13.5, 17), Vector2(0, 17.6), Vector2(-13.5, 17), Vector2(-17.4, 13), Vector2(-17.8, 0)]), 3)
static var PIG: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-24, -4), Vector2(-20, -15), Vector2(-7, -21), Vector2(7, -21), Vector2(17, -17), Vector2(24, -8), Vector2(25, 3),
	Vector2(17, 13), Vector2(2, 17), Vector2(-14, 15), Vector2(-23, 7)]), 3)
static var EAR: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-5, 4), Vector2(-3, -5), Vector2(1, -11), Vector2(5, -3), Vector2(6, 5)]), 3)
static var SHARD: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-15, 7), Vector2(-12, -5), Vector2(-3, -12), Vector2(9, -11), Vector2(16, -3), Vector2(7, 0), Vector2(5, 8), Vector2(-4, 4)]), 3)
## Where the dots of each face sit, in units of a third of the die.
const PIPS: Array = [
	[Vector2(0, 0)], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]]


# --- 폭탄 돌리기: 폭탄 ---

## A round bomb with a burning string, over its bearer's head: bigger with every hand, quicker toward the end.
static func draw_bomb(b: PrismsPlay.Bomb, acc: Color) -> void:
	var late := clampf(1.0 - b.fuse / 1.0, 0.0, 1.0)
	var beat := absf(sin(b.age * (6.0 + 16.0 * late))) * (0.05 + 0.13 * late)
	var k := (0.52 + 0.1 * b.hands) * minf(1.0, 0.5 + b.age / 0.1) * (1.0 + beat)
	var c := Vector2(0.0, -b.lift - 30.0 * k)
	Ink.form(b, PrismLook.BALL, c, Vector2(k, 0.0), Vector2(0.0, k), Pal.DARK, Pal.DARK, 1.0)
	Ink.bow(b, c + Vector2(-17, -8) * k, c + Vector2(-13, -19) * k, c + Vector2(-3, -22) * k, 5.0 * k, Pal.LIGHT, 3.0 * k)
	var neck := c + Vector2(15.0, -25.0) * k
	Ink.stroke(b, c + Vector2(11, -20) * k, neck, 13.0 * k, Pal.DARK)
	# the string burns down
	var left := clampf(b.fuse / PrismsPlay.BOMB_FUSE, 0.0, 1.0)
	var tip := neck + Vector2(8.0 + 9.0 * left, -9.0 - 9.0 * left) * k
	Ink.bow(b, neck, neck + Vector2(1.0, -13.0) * k, tip, 3.0, Pal.DARK, 2.4)
	var turn := floorf(b.age * 14.0) * 0.7
	PrismLook.rays(b, tip, 1.0, 13.0 + 5.0 * late, 6, 5.4, Pal.DARK, turn)
	PrismLook.rays(b, tip, 0.0, 9.0 + 4.0 * late, 6, 3.4, acc, turn)


static func fx_blast(p: Player, at: Vector2, r: float) -> void:
	var c := at + Vector2(0, -24)
	var acc := p.job_accent()
	var sd := G.frame
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if u < 0.16:
			Fx.blob(ci, c, r * 0.6, Pal.DARK, 10, sd, 0.15, 0.92, 0.0)
		elif u < 0.6:
			var k := lerpf(0.86, 1.0, (u - 0.16) / 0.44)
			Fx.blob(ci, c, r * k, Pal.LIGHT, 13, sd, 0.15, 0.92, W + 1.0)
			Fx.blob(ci, c, r * 0.58 * k, acc, 11, sd + 1, 0.15, 0.92, W)
		else:
			PrismLook.rays(ci, c, r * 0.7, r * 1.12, 12, 12.0 * (1.0 - u) * 2.2, Pal.DARK, 0.2, 0.92), 0.24, true)
	G.fx.shake(0.5)
	G.fx.zoom_punch(0.03)


# --- 부메랑: 부메랑 ---

## The wood turns as it flies; on the floor four short strokes keep the spot it comes back to.
static func draw_boomerang(b: PrismsPlay.Boomer, acc: Color) -> void:
	var k := (0.92 + 0.06 * b.row) * b.p.area()
	var a := b.t * 17.0 * b.side
	var c := Vector2(0.0, -BOOM_LIFT)
	Ink.ellipse(b, Vector2.ZERO, 20.0 * k, 6.0 * k, Pal.a(Pal.DARK, 0.14))
	var o := b.home - b.position
	var u := b.t / PrismsPlay.BOOM_FLY
	var r := PrismsPlay.BOOM_CATCH * 0.6 * (1.25 - 0.25 * minf(1.0, u * 4.0))
	for i in 4:
		var m := PI * 0.25 + PI * 0.5 * i
		Ink.path(b, _arc(o, r, m - 0.34, m + 0.34), 3.0, acc)
	Ink.crescent(b, c, 27.0 * k, a - 1.5 * b.side, a - 0.2 * b.side, 6.0, acc, 0.9, 10)
	Ink.crescent(b, c, 27.0 * k, a + PI - 1.5 * b.side, a + PI - 0.2 * b.side, 6.0, acc, 0.9, 10)
	var d := Vector2.from_angle(a)
	Ink.form(b, WOOD, c, d * k, d.orthogonal() * -k, Pal.LIGHT, Pal.DARK, W)
	for s: float in [-1.0, 1.0]:
		var q := c + (d * 17.0 * s + d.orthogonal() * -8.0) * k
		Ink.stroke(b, q - d * 2.0 - d.orthogonal() * 4.0 * k, q + d * 1.0 + d.orthogonal() * 4.5 * k, 3.4 * k, acc)


static var _arc_pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

static func _arc(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
	for i in 5:
		_arc_pts[i] = c + Vector2.from_angle(lerpf(a0, a1, i / 4.0)) * r
	return _arc_pts


## Wood on a head.
static func fx_boom_hit(p: Player, e: Enemy, dir: Vector2) -> void:
	G.fx.play(PrismLook.B_TOK, e.chest() + Vector2(0, -8), dir, 25.0, 0.13, {"col": p.job_accent()})


## It smacks into his hand.
static func fx_catch(p: Player) -> void:
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.hand_world(true)
		var k := Mx.ease(Mx.E.OUT_CUBIC, u)
		PrismLook.rays(ci, c, 10.0 + 12.0 * k, 24.0 + 18.0 * k, 7, 7.0 * (1.0 - u * u), acc, 0.3), 0.16)


# --- 주사위: 주사위 ---

## It tumbles over his head, lands on `n` and pops. (The rule waits DICE_ROLL for the landing.)
static func fx_die(p: Player, n: int) -> void:
	var acc := p.job_accent()
	var life := PrismsPlay.DICE_ROLL + 0.5
	var turn := 1.0 if G.rng_fx.randf() < 0.5 else -1.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * life
		var v := minf(1.0, t / PrismsPlay.DICE_ROLL)
		var c := p.position + Vector2(-26.0 * turn * (1.0 - v), -128.0 - p.z - 46.0 * sin(v * PI))
		var k := 1.1 * minf(1.0, 0.4 + t / 0.08)
		var a := turn * (1.0 - v) * 7.0
		var face := n
		if v < 1.0:
			face = 1 + int(t * 22.0 + n) % 6
		else:
			var w := t - PrismsPlay.DICE_ROLL
			k *= 1.0 + 0.34 * maxf(0.0, 1.0 - w / 0.1)
			k *= 1.0 - clampf((w - 0.4) / 0.1, 0.0, 1.0)
		if k > 0.12:
			_die(ci, c, k, a, face, acc)
		if v >= 1.0 and n == PrismsPlay.DICE_TOP and t < PrismsPlay.DICE_ROLL + 0.2:
			var q := (t - PrismsPlay.DICE_ROLL) / 0.2
			PrismLook.rays(ci, c, 28.0 + 12.0 * q, 44.0 + 18.0 * q, 9, 8.0 * (1.0 - q), acc, 0.2), life)


static func _die(ci: CanvasItem, c: Vector2, k: float, a: float, n: int, acc: Color) -> void:
	var d := Vector2.from_angle(a) * k
	var m := d.orthogonal()
	Ink.form(ci, DIE, c, d, m, Pal.LIGHT, Pal.DARK, W)
	var dots: Array = PIPS[n - 1]
	var r := (4.6 if n == 1 else 3.3) * k
	for q: Vector2 in dots:
		Ink.disc(ci, c + d * q.x * 8.6 + m * q.y * 8.6, r, acc if n == 1 or n == 6 else Pal.DARK)


static func fx_dice_blow(p: Player, e: Enemy, i: int) -> void:
	var d := Vector2.from_angle(-0.7 + 1.9 * i)
	G.fx.spark(e.chest() + d * 9.0, d, 20.0, p.job_accent() if i % 2 == 0 else Pal.DARK)


# --- 돼지 저금통: 돼지 ---

## A small pig with a slot in its back; the more is in it, the rounder it is, and a full one hops.
static func draw_pig(g: PrismsPlay.Pig, share: float, acc: Color) -> void:
	var k := lerpf(0.62, 1.12, share)
	var fed := maxf(0.0, 1.0 - (G.t - g.fed_at) / 0.12)
	var hop := absf(sin(G.t * 8.0)) * 7.0 if share >= 0.999 else absf(sin(g.step)) * 3.0 * g.walk
	var f := float(g.facing)
	var c := Vector2(0.0, -20.0 * k - hop)
	Ink.ellipse(g, Vector2.ZERO, 22.0 * k, 6.0 * k, Pal.a(Pal.DARK, 0.14))
	for i in 4:
		var x := (-13.0 + 8.6 * i) * f * k
		var s := sin(g.step * 1.0 + (0.0 if i % 2 == 0 else PI)) * 4.0 * g.walk
		Ink.stroke(g, c + Vector2(x, 12.0 * k), Vector2(x + s, -1.5 - (hop if share >= 0.999 else 0.0)), 6.4 * k, Pal.DARK)
	Ink.bow(g, c + Vector2(-23.0 * f, -3.0) * k, c + Vector2(-32.0 * f, -12.0) * k, c + Vector2(-30.0 * f, -2.0) * k, 3.0, Pal.DARK, 2.2)
	var bx := Vector2(f * k * (1.0 + 0.07 * fed), 0.0)
	var by := Vector2(0.0, k * (1.0 + 0.1 * share - 0.07 * fed))
	Ink.form(g, PIG, c, bx, by, Pal.LIGHT, Pal.DARK, W)
	Ink.form(g, EAR, c + Vector2(8.0 * f, -17.0) * k, bx * 0.8, by * 0.8, acc, Pal.DARK, 2.6)
	Ink.oval(g, c + Vector2(24.0 * f, -1.0) * k, Vector2(0, 1), 6.6 * k, 4.8 * k, Pal.DARK)
	Ink.oval(g, c + Vector2(24.0 * f, -1.0) * k, Vector2(0, 1), 4.0 * k, 2.4 * k, acc)
	Ink.disc(g, c + Vector2(14.0 * f, -7.0) * k, 2.3 * k, Pal.DARK)
	Ink.stroke(g, c + Vector2(-9.0 * f, -20.5 - 2.0 * share) * k, c + Vector2(1.0 * f, -21.5 - 2.0 * share) * k, 3.4 * k, Pal.DARK)


## It breaks: four pieces and a crown of strokes.
static func fx_pig_break(p: Player, at: Vector2, full: bool) -> void:
	var acc := p.job_accent()
	var k := 1.35 if full else 1.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := at + Vector2(0, -20)
		var v := Mx.ease(Mx.E.OUT_CUBIC, u)
		if u < 0.4:
			PrismLook.rays(ci, c, 18.0 + 18.0 * v, 34.0 + 40.0 * v * k, 9, 9.0 - 14.0 * u, acc if full else Pal.DARK, 0.2)
		for i in 5:
			var d := Vector2.from_angle(-PI * 0.5 + (i - 2) * 0.72)
			var o := c + d * (12.0 + 46.0 * v) * k + Vector2(0.0, 46.0 * u * u)
			var s := k * (1.0 - 0.75 * maxf(0.0, (u - 0.6) / 0.4))
			var x := Vector2(s, 0.0).rotated(i * 1.7 + u * 5.0 * (1.0 if i % 2 == 0 else -1.0))
			Ink.form(ci, SHARD, o, x, x.orthogonal(), acc if i == 3 else Pal.LIGHT, Pal.DARK, 2.8), 0.36)
	G.fx.shake(0.3 if full else 0.15)


## One coin flies from the broken pig to `e`, there after `sec` seconds.
static func fx_coin(p: Player, at: Vector2, e: Enemy, sec: float, i: int) -> void:
	var from := at + Vector2(0, -24)
	var acc := p.job_accent()
	var key := e.get_instance_id()
	var to: Array[Vector2] = [e.chest()]
	var up := 60.0 + 22.0 * (i % 3)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var now := Prisms._alive(key)
		if now != null:
			to[0] = now.chest()
		var c := from.lerp(to[0], u) + Vector2(0.0, -up * sin(u * PI))
		var flat := maxf(absf(cos(u * 11.0 + i)), 0.22)
		Ink.oval(ci, c, Vector2(1, 0), 11.5 * flat + 1.0, 12.5, Pal.DARK)
		Ink.oval(ci, c, Vector2(1, 0), maxf(11.5 * flat - 2.0, 0.8), 9.5, Pal.LIGHT)
		if flat > 0.45:
			Ink.stroke(ci, c + Vector2(0, -4.5), c + Vector2(0, 4.5), 3.6 * flat, acc), sec)


# --- 그대로 멈춰라: 쉼표 두 줄 ---

## A wide ring, nearly round, by hand (built once, 96 points: it is drawn 330 px wide).
static var RING: PackedVector2Array = _ring()

static func _ring() -> PackedVector2Array:
	var c := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		c.append(Vector2.from_angle(a) * (1.0 + 0.012 * sin(a * 2.0 + 0.7) + 0.009 * sin(a * 3.0 + 2.1)))
	return Ink.closed_curve(c, 6)


## A hand's clap that everybody hears: two rings leave him at once.
static func fx_statues(p: Player) -> void:
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.position
		var k := Mx.ease(Mx.E.OUT_CUBIC, u)
		var r := lerpf(40.0, 330.0, k)
		Ink.form(ci, RING, c, Vector2(r, 0.0), Vector2(0.0, r), Pal.a(Pal.LIGHT, 0.0), Pal.DARK, 6.4 * (1.0 - u))
		r = lerpf(24.0, 285.0, k)
		Ink.form(ci, RING, c, Vector2(r, 0.0), Vector2(0.0, r), Pal.a(Pal.LIGHT, 0.0), acc, 4.8 * (1.0 - u)), 0.3, true)
	G.fx.shake(0.25)


## Two upright strokes over its head (and over the bar of its health), as on the button that stops a film (space of the hero's node).
static func draw_statue(ci: CanvasItem, p: Player, e: Enemy, left: float) -> void:
	var o := e.position - p.position + Vector2(0.0, -e.body_h * e.draw_scale - e.z - 42.0)
	var k := minf(1.0, left / 0.12)
	for s: float in [-6.0, 6.0]:
		Ink.stroke(ci, o + Vector2(s, -9.0 * k), o + Vector2(s, 8.0 * k), 7.6, Pal.DARK)
		Ink.stroke(ci, o + Vector2(s, -9.0 * k), o + Vector2(s, 8.0 * k), 3.2, p.job_accent())


# --- 박치기: 별 ---

## It is yanked along: two strokes behind it.
static func fx_pull(p: Player, e: Enemy, dir: Vector2) -> void:
	if PrismLook.budget(5):
		G.fx.sparks(e.chest() - dir * 14.0, -dir, 4, p.job_accent(), 420.0, 0.35, 0.18, 3.4)


## The heads meet: one hard star with a white heart.
static func fx_bonk(p: Player, at: Vector2, e: Enemy) -> void:
	var c := at + Vector2(0.0, -e.body_h * 0.8)
	var acc := p.job_accent()
	var sd := G.frame
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := Mx.ease(Mx.E.OUT_BACK, minf(1.0, u / 0.3))
		if u < 0.62:
			Fx.blob(ci, c, 50.0 * k, Pal.LIGHT, 9, sd, 0.0, 0.92, W + 0.6, Pal.DARK, 0.62)
			Fx.blob(ci, c, 25.0 * k, acc, 9, sd, 0.0, 0.92, 0.0, Pal.DARK, 0.62)
		PrismLook.rays(ci, c, 46.0 + 22.0 * u, 66.0 + 34.0 * u, 8, 9.0 * (1.0 - u), Pal.DARK, 0.25), 0.24)
	G.fx.shake(0.4)


## Three little stars go round its head (space of the hero's node).
static func draw_dizzy(ci: CanvasItem, p: Player, e: Enemy) -> void:
	var o := e.position - p.position + Vector2(0.0, -e.body_h * e.draw_scale - e.z - 12.0)
	for i in 3:
		var a := G.t * 6.5 + TAU * i / 3.0
		var k := 0.62 + 0.14 * sin(a)
		Ink.form(ci, PrismLook.STAR, o + Vector2(cos(a) * 21.0, sin(a) * 6.5), Vector2(k, 0.0), Vector2(0.0, k), Pal.LIGHT, Pal.DARK, 2.4)
