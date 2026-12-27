class_name PlayLook
## How the six prisms of prisms_play.gd look in a fight. The law and the kit are PrismLook's: ink, white and the
## job's own colour, one thing each, a few drawings, gone. Every one is a page of the brush book `prisms`
## (tools/fx/prisms_b.py).
##   폭탄 돌리기 폭탄과 불길   부메랑 나무 부메랑   주사위 주사위   돼지 저금통 돼지   그대로 멈춰라 손바닥과 받침돌   박치기 맞닿은 이마

const BOOM_LIFT := 44.0             # the boomerang flies this high above its ground point

static var B_BOMB := Brush.art(&"prisms", &"b_bomb")
static var B_FUSE := Brush.art(&"prisms", &"b_fuse")
static var B_BLAST := Brush.art(&"prisms", &"b_blast")
static var B_WOOD := Brush.art(&"prisms", &"b_wood")
static var B_BACK := Brush.art(&"prisms", &"b_back")
static var B_QUIVER := Brush.art(&"prisms", &"b_quiver")
static var B_DIE := Brush.art(&"prisms", &"b_die")
static var B_PIP := Brush.art(&"prisms", &"b_pip")
static var B_PIG := Brush.art(&"prisms", &"b_pig")
static var B_CROCK := Brush.art(&"prisms", &"b_crock")
static var B_COIN := Brush.art(&"prisms", &"b_coin")
static var B_PALM := Brush.art(&"prisms", &"b_palm")
static var B_PLINTH := Brush.art(&"prisms", &"b_plinth")
static var B_BONK := Brush.art(&"prisms", &"b_bonk")
static var B_ICEBAG := Brush.art(&"prisms", &"b_icebag")

## Where the string of the bomb burns in each of its drawings (radius 1 = 100, y down).
const BOMB_TIP: Array[Vector2] = [Vector2(0.62, -1.5), Vector2(0.5, -1.28), Vector2(0.34, -1.08), Vector2(0.22, -0.94)]
const WALK: Array[int] = [0, 1, 2, 1]


# --- 폭탄 돌리기: 폭탄 ---

## A round bomb with a burning string, over its bearer's head: bigger with every hand, quicker toward the end, when
## its seams burst.
static func draw_bomb(b: PrismsPlay.Bomb, acc: Color) -> void:
	var late := clampf(1.0 - b.fuse / 1.0, 0.0, 1.0)
	var beat := absf(sin(b.age * (6.0 + 16.0 * late))) * (0.05 + 0.13 * late)
	var k := (0.52 + 0.1 * b.hands) * minf(1.0, 0.5 + b.age / 0.1) * (1.0 + beat) * 30.0
	var left := clampf(b.fuse / PrismsPlay.BOMB_FUSE, 0.0, 1.0)
	var no := 0 if left > 0.66 else (1 if left > 0.33 else (2 if left > 0.14 else 3))
	var c := Vector2(0.0, -b.lift - 1.0 * k)
	Brush.stamp(b, B_BOMB, no, 0, c, Vector2(k, 0.0), Vector2(0.0, k), acc)
	var s := (0.55 * k + 9.0) * (1.0 + 0.35 * late)
	Brush.stamp(b, B_FUSE, int(b.age * 14.0) % 2, 0, c + BOMB_TIP[no] * k, Vector2(s, 0.0), Vector2(0.0, s), acc)


## The shell breaks and fire tears out of it.
static func fx_blast(p: Player, at: Vector2, r: float) -> void:
	G.fx.play(B_BLAST, at + Vector2(0, 4), Vector2.RIGHT, r * 0.62, 0.27, {"col": p.job_accent(), "under": true})
	G.fx.shake(0.5)
	G.fx.zoom_punch(0.03)


# --- 부메랑: 부메랑 ---

## The wood whirls as it flies; on the floor the prints of his shoes keep the spot it comes back to.
static func draw_boomerang(b: PrismsPlay.Boomer, acc: Color) -> void:
	var k := (0.92 + 0.06 * b.row) * b.p.area()
	Brush.shade(b, Vector2.ZERO, 20.0 * k, 6.0 * k, Pal.a(Pal.DARK, 0.14))
	var u := b.t / PrismsPlay.BOOM_FLY
	var r := PrismsPlay.BOOM_CATCH * 0.6 * (1.25 - 0.25 * minf(1.0, u * 4.0))
	Brush.stamp(b, B_BACK, int(b.t * 5.0) % 2, 0, b.home - b.position, Vector2(r * 0.72, 0.0), Vector2(0.0, r * 0.72), acc)
	Brush.put(b, B_WOOD, 1 + int(b.t * 16.0) % 2, 0, Vector2(0.0, -BOOM_LIFT), Vector2.from_angle(b.t * 17.0 * b.side), 25.0 * k, acc, Brush.PLAIN, 1.0, b.side < 0.0)


## Wood on a head.
static func fx_boom_hit(p: Player, e: Enemy, dir: Vector2) -> void:
	G.fx.play(PrismLook.B_TOK, e.chest() + Vector2(0, -8), dir, 25.0, 0.13, {"col": p.job_accent()})


## It smacks into his hand and trembles there.
static func fx_catch(p: Player) -> void:
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.hand_world(true)
		Brush.put(ci, B_WOOD, 0, 0, c, Vector2.from_angle(-0.5 + 0.5 * sin(u * 26.0) * (1.0 - u)), 23.0 * (1.0 - 0.6 * maxf(0.0, (u - 0.75) / 0.25)), acc)
		if u < 0.7:
			Brush.put(ci, B_QUIVER, 0 if u < 0.35 else 1, 0, c, Vector2.from_angle(-0.5), 27.0, acc), 0.16)


# --- 주사위: 주사위 ---

## It tumbles over his head, lands on `n` and pops; the eyes of a six jump off it. (The rule waits DICE_ROLL for the
## landing.)
static func fx_die(p: Player, n: int) -> void:
	var acc := p.job_accent()
	var life := PrismsPlay.DICE_ROLL + 0.5
	var turn := 1.0 if G.rng_fx.randf() < 0.5 else -1.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * life
		var v := minf(1.0, t / PrismsPlay.DICE_ROLL)
		var c := p.position + Vector2(-26.0 * turn * (1.0 - v), -166.0 * p.big - p.z - 40.0 * sin(v * PI))
		var k := 28.0 * minf(1.0, 0.4 + t / 0.08)
		if v < 1.0:
			Brush.put(ci, B_DIE, 6 + int(t * 22.0 + n) % 4, 0, c, Vector2.from_angle(turn * (1.0 - v) * 5.0), k, acc)
			return
		var w := t - PrismsPlay.DICE_ROLL
		var flat := 0.3 * maxf(0.0, 1.0 - w / 0.1)
		k *= 1.0 - clampf((w - 0.4) / 0.1, 0.0, 1.0)
		if n == PrismsPlay.DICE_TOP and w < 0.2:
			for i in 6:
				var d := Vector2.from_angle(-PI * 0.5 + (i - 2.5) * 0.62)
				Brush.put(ci, B_PIP, 0, 0, c + d * (24.0 + 190.0 * w), d, 13.0 * (1.0 - 2.5 * w), acc)
		if k > 3.0:
			Brush.stamp(ci, B_DIE, n - 1, 0, c + Vector2(0.0, 14.0 * flat), Vector2(k * (1.0 + flat), 0.0), Vector2(0.0, k * (1.0 - flat)), acc), life)


## Every eye of the die is a blow: it splashes on him.
static func fx_dice_blow(p: Player, e: Enemy, i: int) -> void:
	var d := Vector2.from_angle(-0.7 + 1.9 * i)
	G.fx.play(B_PIP, e.chest() + d * 9.0, d, 17.0, 0.15, {"col": p.job_accent(), "hand": i % 2})


# --- 돼지 저금통: 돼지 ---

## A small pig with a slot in its back; the more is in it, the rounder it is, and a full one hops with a coin
## sticking out of it.
static func draw_pig(g: PrismsPlay.Pig, share: float, acc: Color) -> void:
	var fed := maxf(0.0, 1.0 - (G.t - g.fed_at) / 0.12)
	var full := share >= 0.999
	var hop := absf(sin(G.t * 8.0)) if full else 0.0
	var no := 6 + (1 if hop > 0.45 else 0)
	if not full:
		no = (0 if share < 0.45 else 3) + (WALK[int(g.step / (PI * 0.5)) % 4] if g.walk > 0.2 else 1)
	var k := lerpf(18.0, 25.0, share)
	Brush.shade(g, Vector2.ZERO, 0.85 * k, 0.22 * k, Pal.a(Pal.DARK, 0.14))
	Brush.stamp(g, B_PIG, no, 0, Vector2(0.0, 1.0 - 6.0 * hop), Vector2(float(g.facing) * k * (1.0 + 0.12 * fed), 0.0), Vector2(0.0, k * (1.0 - 0.13 * fed)), acc)


## It breaks: the face with an ear, the snout, the rump, a foot, a bit of the slot.
static func fx_pig_break(p: Player, at: Vector2, full: bool) -> void:
	var acc := p.job_accent()
	var k := 1.35 if full else 1.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := at + Vector2(0, -20)
		var v := Mx.ease(Mx.E.OUT_CUBIC, u)
		for i in 5:
			var d := Vector2.from_angle(-PI * 0.5 + (i - 2) * 0.72)
			var s := 23.0 * k * (1.0 - 0.8 * maxf(0.0, (u - 0.65) / 0.35))
			Brush.put(ci, B_CROCK, 0, (i * 2 + 2) % 5, c + d * (10.0 + 48.0 * v) * k + Vector2(0.0, 46.0 * u * u), Vector2.from_angle((-3.4 if i % 2 == 0 else 3.0) * u), s, acc), 0.36)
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
		Brush.put(ci, B_COIN, WALK[(int(u * 16.0) + i) % 4], 0, from.lerp(to[0], u) + Vector2(0.0, -up * sin(u * PI)), Vector2.from_angle(0.5 * sin(u * 7.0 + i)), 24.0, acc), sec)


# --- 그대로 멈춰라: 손바닥 ---

## He throws up his hand, wide open, and everybody stops.
static func fx_statues(p: Player) -> void:
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var no := 0 if u < 0.12 else (1 if u < 0.5 else (2 if u < 0.84 else 3))
		var up := Mx.ease(Mx.E.OUT_BACK, minf(1.0, u / 0.2))
		var k := 30.0 * (1.0 if no < 3 else 0.9)
		Brush.stamp(ci, B_PALM, no, 0, p.position + Vector2(0.0, -104.0 - 24.0 * up - p.z), Vector2(k * float(p.facing), 0.0), Vector2(0.0, k), acc), 0.34)
	G.fx.shake(0.25)


## Whoever stands still stands on a stone, as a statue does; it shakes and crumbles when he is about to move
## (space of the hero's node).
static func draw_statue(ci: CanvasItem, p: Player, e: Enemy, left: float) -> void:
	var o := e.position - p.position
	var k := clampf(e.radius * 1.25, 17.0, 48.0)
	var soon := left < 0.4
	if soon:
		o.x += 1.6 * sin(G.t * 70.0)
	Brush.stamp(ci, B_PLINTH, 1 if soon else 0, 0, o, Vector2(k, 0.0), Vector2(0.0, minf(k, 27.0)), p.job_accent())


# --- 박치기: 이마 ---

## It is yanked along: a stroke behind it.
static func fx_pull(p: Player, e: Enemy, dir: Vector2) -> void:
	if PrismLook.budget(5):
		var c := e.chest() - dir * 10.0
		G.fx.play_line(PrismLook.B_STREAK, c - dir * 62.0, c, 15.0, 0.13, {"col": p.job_accent(), "under": true})


## The heads meet: what was between them is squashed flat and squirts out above and below, a tooth with it.
static func fx_bonk(p: Player, at: Vector2, e: Enemy) -> void:
	var d := e.position - at
	d = Vector2(1.0, clampf(d.y / absf(d.x), -0.5, 0.5)).normalized() if absf(d.x) > 1.0 else Vector2.RIGHT
	var left := e.position.x < at.x
	G.fx.play(B_BONK, at + Vector2(0.0, -e.body_h * 0.85), Vector2(-d.x, d.y) if left else d, 33.0, 0.24, {"col": p.job_accent(), "flip": left})
	G.fx.shake(0.4)


## It wears a bag of ice on its head until it is itself again; the bag wobbles (space of the hero's node).
static func draw_dizzy(ci: CanvasItem, p: Player, e: Enemy) -> void:
	var o := e.position - p.position + Vector2(0.0, -e.body_h * e.draw_scale - e.z - 1.0)
	Brush.put(ci, B_ICEBAG, PrismLook.DART_STEP[int(G.t * 7.0) % 4], 0, o, Vector2.RIGHT, 21.0, p.job_accent())
