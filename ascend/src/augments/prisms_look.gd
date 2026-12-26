class_name PrismLook
## How the prisms look in a fight: every drawing of prisms.gd and prisms_more.gd, and nothing else (no
## damage, no state of the rules).
##
## THE LAW. Ink, white and the job's own colour (Player.job_accent()); gold only for a crit. Never a
## rainbow, never a compass ring: the card tells the grade, the effect tells what happened. Each prism
## has ONE idea that can be named in a word, a clean contour with a flat fill, a few frames, gone:
##   두 번 치기 초승달   스킬 달인 강조선   칼바람 바람날   벼락 번개   결정타 큰 베기   집중 공격 화살표
##   달리며 베기 한 줄   마무리 가위표      회전 칼날 잎    다칠수록 세게 불꽃           터지는 치명타 펑
##   몰아치기 바람       스킬 충전 똑딱     보호막 비눗방울  오뚝이 흔들림               반격 가시
##   스킬 한 번 더 그림자   튕기는 평타 공   작은 새 새   뿌리내리기 뿌리   볼링 볼링공   큰 망치 망치
##   시작이 반 머리띠   주먹세례 주먹   도움닫기 먼지   별 다섯 개 별   고기 한 점 고기   빨대 빨대
##   외상 작대기   방패 세 개 방패
## Shapes are designed once (static var) and placed per frame; nothing here allocates in a draw path.

const W := 3.2                      # contour of an effect, world px (the figures use Rig.LW = 3.8)
const BLADE_LIFT := 40.0            # the orbiting blade is drawn this high above its ground point
const BIRD_LIFT := 118.0            # so is the little bird
const TAU5 := TAU / 5.0

static var _frame: int = -1         # throttle for effects that can fire many times on one frame
static var _frame_n: int = 0

## Uneven lengths / turns for a crown of strokes: the hand, not the compass.
const RAY_K: Array[float] = [1.0, 0.7, 0.9, 0.62, 0.97, 0.74, 0.86, 0.66, 0.94, 0.72, 0.88, 0.6]
const RAY_A: Array[float] = [0.0, 0.07, -0.06, 0.05, -0.03, 0.08, -0.05, 0.02, 0.06, -0.07, 0.04, -0.02]

static var BUBBLE: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(2, -67), Vector2(30, -55), Vector2(45, -25), Vector2(46, 12), Vector2(34, 44), Vector2(4, 58),
	Vector2(-30, 48), Vector2(-46, 16), Vector2(-44, -24), Vector2(-28, -56)]), 4)
static var BUBBLE_SHINE: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-35, -14), Vector2(-31, -35), Vector2(-19, -49)]), 5)
static var BUBBLE_SHINE2: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(37, 16), Vector2(31, 33), Vector2(21, 43)]), 5)
static var LEAF: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(25, 0), Vector2(13, 6.5), Vector2(-4, 8.5), Vector2(-15, 3), Vector2(-17, -1), Vector2(-9, -5), Vector2(6, -6)]), 4)
static var GUST: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(20, 1), Vector2(15, 21), Vector2(0, 39), Vector2(-14, 46), Vector2(-3, 26), Vector2(1, 2),
	Vector2(-4, -22), Vector2(-15, -45), Vector2(1, -37), Vector2(16, -18)]), 4)
static var POINTER: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.4, 9), Vector2(-3.4, 3.5), Vector2(-9, -5.5), Vector2(-7.8, -8.6), Vector2(0, -8.2), Vector2(7.6, -9),
	Vector2(9.2, -6), Vector2(4, 3)]), 3)
static var FLAME: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-2.5, -23), Vector2(3.5, -13), Vector2(4.6, -7), Vector2(9.5, -13), Vector2(11, -3), Vector2(7, 6), Vector2(-1, 9),
	Vector2(-9, 5.5), Vector2(-11, -3), Vector2(-6, -11)]), 3)
static var STAR: PackedVector2Array = _star_shape()
static var MITT: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-9, -8), Vector2(-1, -11), Vector2(8, -9.5), Vector2(13, -3), Vector2(12.5, 5), Vector2(6, 10), Vector2(-3, 9.6),
	Vector2(-9.5, 6)]), 3)
static var HAMMER: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-45, -22), Vector2(-22, -26.5), Vector2(2, -25), Vector2(26, -27), Vector2(46, -21), Vector2(48.5, 1), Vector2(45, 23),
	Vector2(22, 27), Vector2(-2, 25.4), Vector2(-26, 27), Vector2(-46, 21), Vector2(-48, -2)]), 3)
static var SHIELD: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.5, -13), Vector2(6, -11.8), Vector2(11, -11), Vector2(11, -2), Vector2(7.5, 6.5), Vector2(0, 13.5), Vector2(-7, 7),
	Vector2(-11, -1.5), Vector2(-11, -10.6), Vector2(-5, -11.4)]), 3)
static var BIRD: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-23, -12), Vector2(-14, -7), Vector2(-7, -11), Vector2(2, -15.5), Vector2(11, -13.5), Vector2(15, -6), Vector2(13, 4),
	Vector2(5, 11.5), Vector2(-5, 11), Vector2(-13, 4), Vector2(-20, -3)]), 3)
static var WING: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(5, 1), Vector2(3, -10), Vector2(-4, -21), Vector2(-15, -29), Vector2(-17, -18), Vector2(-13, -6), Vector2(-5, 3)]), 3)
static var MEAT: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-13, -3), Vector2(-9, -10.5), Vector2(1, -12), Vector2(9, -7), Vector2(13, -1), Vector2(9, 5), Vector2(0, 10.5),
	Vector2(-9, 8)]), 3)
static var BALL: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(1, -30), Vector2(22, -21), Vector2(30.5, 1), Vector2(21, 22), Vector2(-1, 30), Vector2(-22, 20), Vector2(-30, -2),
	Vector2(-20, -22)]), 3)
## 뿌리내리기: five roots over the ground from between the feet, in the order they come out.
static var ROOTS: Array[PackedVector2Array] = [
	Ink.open_curve(PackedVector2Array([Vector2(6, 1), Vector2(19, 3), Vector2(29, 10), Vector2(43, 11)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(-6, 1), Vector2(-18, 5), Vector2(-31, 4), Vector2(-45, 9)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(1, 3), Vector2(6, 11), Vector2(3, 18), Vector2(12, 26)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(7, -1), Vector2(22, -5), Vector2(33, -3), Vector2(48, -8)]), 4),
	Ink.open_curve(PackedVector2Array([Vector2(-3, 3), Vector2(-12, 11), Vector2(-22, 15), Vector2(-26, 23)]), 4),
]


static func _star_shape() -> PackedVector2Array:
	var out := PackedVector2Array()
	var long: Array[float] = [10.4, 9.6, 10.0, 10.6, 9.7]
	for i in 5:
		var a := -PI * 0.5 + TAU5 * i + (0.05 if i % 2 == 0 else -0.04)
		out.append(Vector2(cos(a), sin(a)) * long[i])
		out.append(Vector2(cos(a + TAU5 * 0.5), sin(a + TAU5 * 0.5)) * 4.9)
	return out


## True for the first `cap` calls on a frame: keeps mass procs (an AoE that finishes ten enemies) cheap.
static func budget(cap: int) -> bool:
	if _frame != G.frame:
		_frame = G.frame
		_frame_n = 0
	_frame_n += 1
	return _frame_n <= cap


# --- the kit ---------------------------------------------------------------------------------------------

## A crescent with a flat fill inside an ink contour.
static func moon(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, thick: float, fill: Color, squash: float = 1.0) -> void:
	if absf(a1 - a0) < 0.06 or thick <= 1.0:
		return
	var e := signf(a1 - a0) * 4.0 / maxf(r, 20.0)
	Ink.crescent(ci, c, r + W, a0 - e, a1 + e, thick + W * 2.0, Pal.DARK, 0.58, 14, squash)
	Ink.crescent(ci, c, r, a0, a1, thick, fill, 0.58, 14, squash)


## A crown of `n` pointed strokes between r0 and r1, uneven like a hand leaves them.
static func rays(ci: CanvasItem, c: Vector2, r0: float, r1: float, n: int, w: float, col: Color, turn: float = 0.0, squash: float = 1.0) -> void:
	if w < 0.6 or r1 - r0 < 2.0:
		return
	for i in n:
		var a := turn + TAU * float(i) / float(n) + RAY_A[i % 12]
		var d := Vector2(cos(a), sin(a) * squash)
		Ink.taper(ci, c + d * r0, c + d * lerpf(r0, r1, RAY_K[i % 12]), w, 0.8, col)


## Short strokes fanned round `dir`: "look here".
static func fan(ci: CanvasItem, c: Vector2, dir: Vector2, half: float, r0: float, r1: float, n: int, w: float, col: Color, col2: Color) -> void:
	if w < 0.6:
		return
	for i in n:
		var a := lerpf(-half, half, float(i) / float(maxi(n - 1, 1))) + RAY_A[i % 12]
		var d := dir.rotated(a)
		Ink.taper(ci, c + d * r0, c + d * lerpf(r0, r1, RAY_K[i % 12]), w, 1.0, col if i % 2 == 0 else col2)


## The blow of a defensive prism leaving the hero, at the moment it hits: one hoop that stops where the
## damage stops, and the strokes that pushed it out.
static func fx_nova(p: Player, c: Vector2, r: float) -> void:
	var acc := p.job_accent()
	var sd := G.frame
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.6))
		Fx.hoop(ci, c, lerpf(r * 0.5, r, k), lerpf(7.0, 1.6, u), Pal.DARK, sd)
		rays(ci, c, r * lerpf(0.42, 0.86, k), r * lerpf(0.7, 0.97, k), 12, 8.0 * (1.0 - u), acc, 0.2), 0.2, true)
	G.fx.shake(0.3)


## The card itself is taken (Director._pick_beat): a crown of strokes in ink and the job's colour.
static func fx_pick(p: Player) -> void:
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.position + Vector2(0, -52)
		var k := Mx.ease(Mx.E.OUT_CUBIC, u)
		rays(ci, c, lerpf(46.0, 150.0, k), lerpf(96.0, 196.0, k), 12, 13.0 * (1.0 - u), Pal.DARK, 0.1)
		rays(ci, c, lerpf(40.0, 120.0, k), lerpf(74.0, 150.0, k), 12, 9.0 * (1.0 - u), acc, 0.36), 0.3)


# --- 두 번 치기: 초승달 ---

## The second blow lands on `e` (index = which target of this repeat, 0 first): one crescent the other way.
static func fx_twin(p: Player, e: Enemy, dir: Vector2, index: int) -> void:
	if index >= 4:
		return
	var d := dir.rotated(0.6) if dir != Vector2.ZERO else Vector2.RIGHT
	var c := e.chest() - d * 44.0
	var ang := d.angle()
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.4))
		var tail := Mx.ease(Mx.E.IN_QUAD, u)
		moon(ci, c, 56.0, ang + 1.05 - 2.1 * tail, ang + 1.05 - 2.1 * head, 13.0 * (1.0 - 0.45 * u), acc), 0.13)


# --- 스킬 달인: 강조선 ---

## A skill is cast: five short strokes over the hero.
static func fx_overload_cast(p: Player) -> void:
	var c := p.chest() + Vector2(0, -20)
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.5))
		fan(ci, c, Vector2.UP, 1.15, 40.0 + 14.0 * k, 58.0 + 26.0 * k, 5, 9.0 * (1.0 - u * u), acc, Pal.DARK), 0.17)


## A skill is ready again: three small strokes at the hand that casts it.
static func fx_ready(p: Player) -> void:
	var c := p.hand_world(true)
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		fan(ci, c, Vector2.UP, 0.75, 11.0 + 6.0 * u, 26.0 + 6.0 * u, 3, 6.0 * (1.0 - u * u), acc, acc), 0.15)


# --- 칼바람: 바람날 ---

static func fx_wave_launch(p: Player, pr: Projectile) -> void:
	var acc := p.job_accent()
	pr.draw_fn = func(ci: Projectile) -> void: _draw_wave(ci, acc)
	pr.col = acc


static func fx_wave_hit(p: Player, target: Actor, dir: Vector2) -> void:
	if budget(4):
		G.fx.spark(target.chest(), dir, 20.0, p.job_accent())


static func _draw_wave(pr: Projectile, acc: Color) -> void:
	var d := pr.vel.normalized()
	var n := d.orthogonal()
	var c := Vector2(0.0, -pr.height)
	var k := pr.radius / 44.0 * 1.15 * minf(1.0, 0.45 + pr.age / 0.07)      # as tall as the circle that hits
	var gone := clampf((pr.travelled - pr.max_range + 60.0) / 60.0, 0.0, 1.0)
	k *= 1.0 - gone * 0.7
	var back := minf(pr.travelled, 92.0)
	for i in 3:                                      # the air it leaves behind, well clear of it
		var x := (float(i) - 1.0) * 23.0 * k
		var gap := 30.0 + (0.0 if i == 1 else 14.0) * k
		if back > gap:
			Ink.taper(pr, c - d * gap + n * x, c - d * (gap + (back - gap) * RAY_K[i]) + n * x, 3.6, 0.8, Pal.DARK)
	Ink.form(pr, GUST, c, d * k, n * k, acc, Pal.DARK, W, Vector2(9, 0))


# --- 벼락: 번개 ---

## A bolt comes down on ground point `at` (first = the first of the cast).
static func fx_bolt(p: Player, at: Vector2, first: bool) -> void:
	var flip := 1.0 if G.rng_fx.randf() < 0.5 else -1.0
	var k := 1.0 if first else 0.82
	var pts := PackedVector2Array([at + Vector2(20.0 * flip, -262.0) * k, at + Vector2(-19.0 * flip, -152.0) * k,
			at + Vector2(12.0 * flip, -140.0) * k, at + Vector2(-10.0 * flip, -58.0) * k, at + Vector2(9.0 * flip, -50.0) * k, at + Vector2(0.0, 2.0)])
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if u < 0.22:                                     # first drawing: solid ink
			Ink.path(ci, pts, 27.0 * k, Pal.DARK, 5.0)
			return
		var th := 1.0 - 0.75 * clampf((u - 0.55) / 0.45, 0.0, 1.0)
		Ink.path(ci, pts, (22.0 * k) * th + W * 2.0, Pal.DARK, 3.0 + W * th)
		Ink.path(ci, pts, (22.0 * k) * th, acc if u < 0.7 else Pal.LIGHT, 1.6), 0.17)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		rays(ci, at, 14.0 + 22.0 * u, 34.0 + 34.0 * u, 7, 7.5 * (1.0 - u), Pal.DARK, 0.3, 0.5), 0.15, true)
	G.fx.shake(0.4 if first else 0.2)
	if first:
		G.fx.impact_frame(2)


## The bolt jumps from `at` to enemy `e`.
static func fx_fork(p: Player, at: Vector2, e: Enemy) -> void:
	var from := at + Vector2(0, -40)
	G.fx.bolt(from, e.chest(), Pal.DARK, 6.5, 0.12)
	G.fx.bolt(from, e.chest(), p.job_accent(), 3.2, 0.13)


# --- 결정타: 큰 베기 ---

## The third counted hit landed: the weapon hand flashes once.
static func fx_finisher_armed(p: Player) -> void:
	fx_ready(p)


## The big one connects with its first target (the hitstop and haptics are in the rule): ONE cut.
static func fx_finisher_hit(p: Player, e: Enemy, h: Hit) -> void:
	var at := e.chest()
	var d := h.dir if h.dir != Vector2.ZERO else (e.position - p.position).normalized()
	if d == Vector2.ZERO:
		d = Vector2(p.facing, 0)
	var ang := d.angle()
	var s := 1.0 if d.x >= 0.0 else -1.0
	var c := at - d * 96.0
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.3))
		var tail := Mx.ease(Mx.E.IN_CUBIC, u)
		var a0 := ang - 1.25 * s
		moon(ci, c, 128.0, a0 + 2.5 * s * tail, a0 + 2.5 * s * head, 34.0 * (1.0 - 0.5 * u), acc)
		if u < 0.3:
			Ink.crescent(ci, c, 121.0, a0 + 0.35 * s, a0 + 2.5 * s * head - 0.3 * s, 9.0, Pal.LIGHT, 0.6, 14), 0.2)
	G.fx.impact_frame(2)
	G.fx.zoom_punch(0.05)
	G.fx.shake(0.4)


## Armed: a small drawn glint sits on the weapon hand (figure space).
static func draw_finisher_glint(ci: CanvasItem, j: Rig.Joints, acc: Color) -> void:
	var c := j.hand(true) + j.weapon_dir(true) * 10.0
	var k := 1.0 if fmod(G.rt, 0.36) < 0.18 else 0.78
	for i in 4:
		var d := Vector2(0.16, -1.0).normalized().rotated(PI * 0.5 * i)
		Ink.taper(ci, c, c + d * ((19.0 if i % 2 == 0 else 13.0) * k + 4.0), 9.5, 2.6, Pal.DARK)
	for i in 4:
		var d2 := Vector2(0.16, -1.0).normalized().rotated(PI * 0.5 * i)
		Ink.taper(ci, c, c + d2 * (19.0 if i % 2 == 0 else 13.0) * k, 5.0, 0.8, acc)


# --- 집중 공격: 화살표 ---

## The one enemy under fire: a small pointer over its head (world space, on the mark's own node).
static func draw_focus(ci: CanvasItem, e: Enemy, age: float, hit_age: float, acc: Color) -> void:
	var top := -e.body_h * e.draw_scale - e.z - 36.0
	var fall := 1.0 - Mx.ease(Mx.E.OUT_BACK, clampf(age / 0.16, 0.0, 1.0))
	var bob := sin(G.t * 5.0) * 2.0
	var k := 1.15 + 0.35 * maxf(0.0, 1.0 - hit_age / 0.12)
	Ink.form(ci, POINTER, Vector2(0.0, top - 30.0 * fall + bob), Vector2(k, 0.0), Vector2(0.0, k), acc, Pal.DARK, 2.6)


# --- 달리며 베기: 한 줄 ---

## The run was long enough: a thin line hangs over the stretch for a moment ...
static func fx_flash_hang(from: Vector2, to: Vector2) -> void:
	var up := Vector2(0, -46)
	var mid := (from + to) * 0.5 + up + (to - from).normalized().orthogonal() * 7.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		Ink.bow(ci, from + up, mid, from.lerp(to, minf(1.0, u / 0.35)) + up, 2.6, Pal.DARK, 2.6), 0.15)


## ... and opens into the cut.
static func fx_flash_cut(p: Player, from: Vector2, to: Vector2, hit_any: bool) -> void:
	var up := Vector2(0, -46)
	var dir := (to - from).normalized()
	var a := from - dir * 14.0 + up
	var b := to + dir * 22.0 + up
	var n := dir.orthogonal() * 7.0
	var acc := p.job_accent()
	var w := 20.0 if hit_any else 12.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := 1.0 - u * u
		var a2 := a.lerp(b, 0.75 * Mx.ease(Mx.E.IN_QUAD, u))
		var m := a2.lerp(b, 0.62) + n
		Ink.taper(ci, a2, m, 1.0, w * k + W * 2.0, Pal.DARK)
		Ink.taper(ci, m, b, w * k + W * 2.0, 1.0, Pal.DARK)
		Ink.taper(ci, a2.lerp(m, 0.12), m, 0.8, w * k, acc)
		Ink.taper(ci, m, b.lerp(m, 0.12), w * k, 0.8, acc), 0.17)


# --- 마무리: 가위표 ---

## A boss or an elite is weak enough: a cross is struck over it, once.
static func fx_execute_mark(p: Player, e: Enemy) -> void:
	_cross(e.chest(), 34.0 * maxf(1.0, e.draw_scale), p.job_accent(), 0.24)


## Enemy `e` is finished off.
static func fx_execute(p: Player, e: Enemy) -> void:
	if budget(4):
		_cross(e.chest(), 32.0, p.job_accent(), 0.17)


static func _cross(at: Vector2, r: float, acc: Color, life: float) -> void:
	var a := at + Vector2(-0.95, -0.8) * r
	var b := at + Vector2(1.0, 0.86) * r
	var c := at + Vector2(0.86, -0.95) * r
	var d := at + Vector2(-0.9, 0.98) * r
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := 1.0 - 0.75 * maxf(0.0, (u - 0.55) / 0.45)
		var one := minf(1.0, u / 0.18)
		var two := clampf((u - 0.16) / 0.18, 0.0, 1.0)
		Ink.bow(ci, a, at + Vector2(0, -0.12) * r, a.lerp(b, one), 12.0 * k, Pal.DARK, 8.0 * k)
		if two > 0.0:
			Ink.bow(ci, c, at + Vector2(0.1, 0.06) * r, c.lerp(d, two), 12.0 * k, Pal.DARK, 8.0 * k)
			Ink.bow(ci, c, at + Vector2(0.1, 0.06) * r, c.lerp(d, two), 5.4 * k, acc, 3.0 * k)
		Ink.bow(ci, a, at + Vector2(0, -0.12) * r, a.lerp(b, one), 5.4 * k, acc, 3.0 * k), life)


# --- 회전 칼날: 잎 모양 날 ---

static func fx_orbit_hit(p: Player, e: Enemy, dir: Vector2) -> void:
	if budget(3):
		G.fx.sparks(e.chest(), dir, 4, p.job_accent(), 360.0, 0.6, 0.16, 3.0)


static func draw_blade(b: Prisms.OrbitBlade, acc: Color) -> void:
	var up := Vector2(0.0, -BLADE_LIFT)
	var centre := up - Vector2(cos(b.ang), sin(b.ang)) * b.orbit_r
	Ink.ellipse(b, Vector2.ZERO, 11.0, 4.0, Pal.a(Pal.DARK, 0.14))
	Ink.crescent(b, centre, b.orbit_r + 2.0, b.ang - 0.85, b.ang - 0.12, 4.5, acc, 0.94, 10)
	var d := Vector2(-sin(b.ang), cos(b.ang))
	Ink.form(b, LEAF, up, d, d.orthogonal(), Pal.LIGHT, Pal.DARK, W)
	Ink.taper(b, up - d * 9.0, up + d * 13.0, 2.2, 1.0, acc)


# --- 다칠수록 세게: 불꽃 ---

static func fx_laststand_beat(frac: float, below: float) -> void:
	G.fx.vignette(0.2 + 0.18 * (1.0 - frac / below), 1.3)


## Small flames climb off the hero's back, more and bigger the more he is hurt (figure space, behind him).
static func draw_laststand(ci: CanvasItem, k: float, acc: Color) -> void:
	if k < 0.12:
		return
	var n := 2 + int(k * 4.0)
	for i in n:
		var ph := fmod(G.t * (1.25 + 0.17 * i) + i * 0.41, 1.0)
		var x := lerpf(-27.0, 19.0, float(i) / float(maxi(n - 1, 1))) + sin(G.t * 6.0 + i * 2.0) * 2.0
		var y := -34.0 - 62.0 * ph - 7.0 * (i % 2)
		var s := (0.75 + 0.65 * k) * (1.0 - ph * 0.65) * minf(1.0, ph * 6.0)
		if s > 0.2:
			Ink.form(ci, FLAME, Vector2(x, y), Vector2(s, 0.0), Vector2(0.0, s), acc if i % 2 == 0 else Pal.LIGHT, Pal.DARK, 2.8)


# --- 터지는 치명타: 펑 ---

## A crit bursts at `at` as far as radius `r`.
static func fx_burst(at: Vector2, r: float) -> void:
	if not budget(3):
		return
	var c := at + Vector2(0, -26)
	var sd := G.frame
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if u < 0.2:
			Fx.blob(ci, c, r * 0.62, Pal.DARK, 9, sd, 0.15, 0.9, 0.0)
		elif u < 0.62:
			Fx.blob(ci, c, r, Pal.LIGHT, 11, sd, 0.15, 0.9, W)
			Fx.blob(ci, c, r * 0.52, Pal.CRIT, 9, sd + 1, 0.15, 0.9, 0.0)
		else:
			rays(ci, c, r * 0.72, r * 1.05, 10, 8.0 * (1.0 - u) * 2.2, Pal.DARK, 0.2, 0.9), 0.14, true)


# --- 몰아치기: 바람 ---

## Curled wind behind the hero, one line per stack, shorter as the time runs out (figure space).
static func draw_frenzy(ci: CanvasItem, n: int, left: float, acc: Color) -> void:
	var far := (20.0 + 6.0 * n) * clampf(left * 1.5, 0.3, 1.0)
	for i in n:
		var y := -20.0 - 15.0 * i
		var x0 := -17.0 - 5.0 * (i % 2)
		var l := far * RAY_K[(i * 5) % 12] + 5.0 * sin(G.t * 16.0 + i * 1.9)
		var tip := Vector2(x0 - l, y - 3.0)
		Ink.bow(ci, Vector2(x0, y), Vector2(x0 - l * 0.5, y + 5.0), tip, 4.4, acc if i % 2 == 0 else Pal.DARK, 2.4)
		Ink.bow(ci, tip, tip + Vector2(-7.0, -2.5), tip + Vector2(-2.0, -8.0), 2.4, acc if i % 2 == 0 else Pal.DARK, 1.4, 6)


# --- 스킬 충전: 똑딱 ---

## A basic hit wound the skills back: a small stop-watch ticks on behind his shoulder.
static func fx_charge_tick(p: Player, n: int) -> void:
	if not budget(1):
		return
	var c := p.position + Vector2(-34.0 * p.facing, -112.0)
	var a := -PI * 0.5 + (n % 8) * PI * 0.25
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := 1.0 - 0.85 * maxf(0.0, (u - 0.75) / 0.25)
		var now := a - PI * 0.25 * (1.0 - Mx.ease(Mx.E.OUT_BACK, minf(1.0, u / 0.4)))
		Fx.hoop(ci, c, 15.5 * k, 3.0, Pal.DARK, 5, 1.0, Pal.LIGHT)
		Ink.stroke(ci, c + Vector2(-3.0, -20.0) * k, c + Vector2(3.0, -20.5) * k, 4.0 * k, Pal.DARK)
		Ink.taper(ci, c, c + Vector2(cos(now), sin(now)) * 11.5 * k, 5.0 * k, 2.8 * k, acc)
		Ink.disc(ci, c, 2.6 * k, Pal.DARK), 0.24)


# --- 보호막: 비눗방울 ---

static func fx_barrier_up(p: Player) -> void:
	var c := p.chest() + Vector2(0, -34)
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		fan(ci, c, Vector2.UP, 0.9, 32.0 + 10.0 * u, 50.0 + 12.0 * u, 3, 6.0 * (1.0 - u), acc, acc), 0.14)


## The bubble bursts: its skin comes off in pieces (the blow that follows is fx_nova).
static func fx_barrier_break(p: Player) -> void:
	var c := p.position + Vector2(0.0, -55.0)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := Mx.ease(Mx.E.OUT_CUBIC, u)
		var n := BUBBLE.size()
		for i in 6:
			var at := (i * n) / 6
			var m := BUBBLE[(at + 2) % n]
			var o := c + m * (1.0 + 0.55 * k)
			var t := (BUBBLE[(at + 4) % n] - BUBBLE[at]) * (0.5 - 0.3 * k)
			Ink.bow(ci, o - t, o + m * 0.12, o + t, 5.0 * (1.0 - u) + 1.0, Pal.DARK), 0.2)
	G.fx.shake(0.45)


## The bubble round the hero while the shield holds; thinner as it is worn down (player-local space).
static func draw_barrier(ci: CanvasItem, frac: float, age: float, acc: Color) -> void:
	var pop := 1.0 + 0.28 * maxf(0.0, 1.0 - age / 0.12)
	var w := sin(G.t * 2.6) * 0.018
	var c := Vector2(0.0, -53.0)
	var bx := Vector2(pop * (1.0 + w), 0.0)
	var by := Vector2(0.0, pop * (1.0 - w))
	Ink.form(ci, BUBBLE, c, bx, by, Color(0, 0, 0, 0), Pal.DARK, lerpf(1.8, 3.4, clampf(frac, 0.0, 1.0)))
	Ink.line_form(ci, BUBBLE_SHINE, c, bx, by, 5.0, acc)
	if frac > 0.5:
		Ink.line_form(ci, BUBBLE_SHINE2, c, bx, by, 4.0, acc)


# --- 오뚝이: 흔들림 ---

## The hero refuses to fall and rocks upright: the bent lines of a tumbler toy on both sides of him.
static func fx_undying(p: Player) -> void:
	G.fx.impact_frame(3)
	G.fx.zoom_punch(0.1)
	G.fx.shake(0.7)
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var o := p.position + Vector2(0.0, -52.0)
		var sway := sin(u * TAU * 2.0) * (1.0 - u)
		var k := 1.0 - maxf(0.0, (u - 0.7) / 0.3)
		for s in 2:
			var x := -1.0 if s == 0 else 1.0
			var near := 40.0 + 13.0 * sway * x
			for q in 2:
				var dx := x * (near + 13.0 * q)
				var hh := 34.0 - 9.0 * q
				Ink.bow(ci, o + Vector2(dx, -hh), o + Vector2(dx + x * 15.0, 0.0), o + Vector2(dx, hh), (6.4 - 1.6 * q) * k, acc if q == 0 else Pal.DARK, 2.4 * k), 0.75)


# --- 반격: 가시 ---

## The hero was hit and answers: thick spikes all round him, out and gone (the blow is fx_nova).
static func fx_retaliate(p: Player, r: float) -> void:
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.position + Vector2(0, -34)
		var k := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.35))
		var r0 := lerpf(34.0, r * 0.62, maxf(0.0, (u - 0.4) / 0.6))
		var r1 := lerpf(40.0, r * 0.98, k)
		var w := 19.0 * (1.0 - 0.8 * maxf(0.0, (u - 0.5) / 0.5))
		rays(ci, c, r0, r1 + 5.0, 9, w + W * 2.0, Pal.DARK, 0.17, 0.86)
		rays(ci, c, r0 + 3.0, r1 - 4.0, 9, w, acc, 0.17, 0.86), 0.19, true)


# --- 스킬 한 번 더: 그림자 ---

## The thin copy of the hero that does the skill again (local space of the shade's node).
static func draw_shade(ci: CanvasItem, j: Rig.Joints, z: float, facing: int, acc: Color) -> void:
	ci.draw_set_transform(Vector2(0.0, -z), 0.0, Vector2(facing, 1.0))
	Rig.draw(ci, j, acc, Pal.LIGHT, 1.6, Pal.LIGHT, 2.7, Rig.HEAD_RING)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func fx_encore_hit(p: Player, e: Enemy, index: int) -> void:
	if index < 4:
		G.fx.spark(e.chest(), (e.position - p.position).normalized(), 24.0, p.job_accent())


# --- 튕기는 평타: 공 ---

## A small ball hops from `from` to `to` in `sec` seconds.
static func fx_bounce(p: Player, from: Vector2, to: Vector2, sec: float) -> void:
	var acc := p.job_accent()
	var ctrl := (from + to) * 0.5 + Vector2(0.0, -34.0 - from.distance_to(to) * 0.14)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var h := minf(1.0, u / 0.62)
		var t := clampf((u - 0.3) / 0.7, 0.0, 1.0)
		var last := Vector2.ZERO
		for i in 9:
			var v := lerpf(t, h, float(i) / 8.0)
			var q := from.lerp(ctrl, v).lerp(ctrl.lerp(to, v), v)
			if i > 0:
				Ink.stroke(ci, last, q, 1.0 + 0.45 * i, Pal.DARK)
			last = q
		if u < 0.72:
			Ink.oval(ci, last, Vector2.RIGHT, 9.4, 8.7, Pal.DARK)
			Ink.oval(ci, last, Vector2.RIGHT, 6.0, 5.4, acc), sec / 0.62)


# --- 작은 새: 새 ---

static func draw_bird(b: PrismsMore.Bird, acc: Color) -> void:
	Ink.ellipse(b, Vector2.ZERO, 10.0, 3.4, Pal.a(Pal.DARK, 0.13))
	var o := Vector2(0.0, -b.lift)
	var f := float(b.facing)
	var ax := Vector2(cos(b.tilt), sin(b.tilt))
	var bx := Vector2(ax.x * f, ax.y)
	var by := Vector2(-ax.y * f, ax.x)
	var flap := sin(b.wing)
	# the far wing, two short legs (tucked in while it dives), the beak, the body, the near wing
	if not b.diving:
		Ink.form(b, WING, o + bx * -3.0 + by * -7.0, bx * 0.85, by * (0.2 + 0.62 * flap), Pal.LIGHT, Pal.DARK, 2.8, Vector2(-7, -10))
		Ink.stroke(b, o + bx * -1.0 + by * 9.0, o + bx * -4.0 + by * 17.0, 2.8, Pal.DARK)
		Ink.stroke(b, o + bx * 4.0 + by * 9.0, o + bx * 2.0 + by * 17.0, 2.8, Pal.DARK)
	Ink.taper(b, o + bx * 12.0 + by * -5.0, o + bx * 23.0 + by * -2.5, 9.5, 2.0, Pal.DARK)
	Ink.form(b, BIRD, o, bx, by, Pal.LIGHT, Pal.DARK, W)
	Ink.disc(b, o + bx * 7.5 + by * -6.5, 2.1, Pal.DARK)
	Ink.form(b, WING, o + bx * -1.5 + by * -3.0, bx, by * ((0.25 + 0.75 * flap) if not b.diving else 0.4), acc, Pal.DARK, 2.8, Vector2(-7, -10))


static func fx_peck(p: Player, e: Enemy, dir: Vector2) -> void:
	G.fx.spark(e.chest() + Vector2(0, -8), dir, 20.0, p.job_accent())


# --- 뿌리내리기: 뿌리 ---

## `grown` roots (0 .. 5, the last one partly out) over the ground; all of them out = two leaves (figure space).
static func draw_roots(ci: CanvasItem, grown: float, acc: Color) -> void:
	for i in 5:
		var k := clampf(grown - i, 0.0, 1.0)
		if k <= 0.05:
			break
		k = Mx.ease(Mx.E.OUT_CUBIC, k)
		Ink.line_form(ci, ROOTS[i], Vector2.ZERO, Vector2(1.12 * k, 0.0), Vector2(0.0, k), 7.0, Pal.DARK, 2.4)
	if grown >= 5.0:
		var sway := sin(G.t * 3.0) * 0.12
		_leaf(ci, Vector2(47.0, 10.0), Vector2.UP.rotated(0.55 + sway), acc)
		_leaf(ci, Vector2(-49.0, 8.0), Vector2.UP.rotated(-0.5 + sway), acc)


static func _leaf(ci: CanvasItem, at: Vector2, d: Vector2, acc: Color) -> void:
	Ink.form(ci, LEAF, at + d * 12.0, d * 0.58, d.orthogonal() * 0.8, acc, Pal.DARK, 2.6)


## The roots let go: a few short strokes where they were.
static func fx_roots_off(p: Player) -> void:
	G.fx.dust(p.position, 4, 90.0)


# --- 볼링: 볼링공 ---

static func draw_bowl(pr: Projectile, acc: Color) -> void:
	var d := pr.vel.normalized()
	var k := pr.radius / 32.0 * minf(1.0, 0.5 + pr.age / 0.08)
	k *= 1.0 - 0.75 * clampf((pr.travelled - pr.max_range + 34.0) / 34.0, 0.0, 1.0)
	var c := Vector2(0.0, -30.0 * k - 3.0 * absf(sin(pr.age * 13.0)))
	var back := minf(pr.travelled, 66.0)
	Ink.ellipse(pr, Vector2.ZERO, 26.0 * k, 7.0 * k, Pal.a(Pal.DARK, 0.16))
	Ink.taper(pr, c - d * 34.0 * k + Vector2(0, -13), c - d * (34.0 * k + back * 0.7) + Vector2(0, -12), 4.4, 1.0, Pal.DARK)
	Ink.taper(pr, c - d * 36.0 * k + Vector2(0, 8), c - d * (36.0 * k + back) + Vector2(0, 8), 4.4, 1.0, acc)
	Ink.form(pr, BALL, c, Vector2(k, 0.0), Vector2(0.0, k), Pal.DARK, Pal.DARK, 1.0)
	# the three finger holes come round as it rolls
	var roll := pr.travelled / (30.0 * k)
	var side := d.orthogonal()
	for i in 3:
		var a := roll + (0.0 if i == 0 else 0.62)
		if cos(a) < 0.12:
			continue
		var h := c + d * sin(a) * 22.0 * k + side * (0.0 if i == 0 else (7.5 if i == 1 else -7.5)) * k
		Ink.oval(pr, h, d, 4.4 * k * maxf(cos(a), 0.35), 4.4 * k, Pal.LIGHT)


static func fx_bowl_hit(p: Player, target: Actor, dir: Vector2) -> void:
	if budget(4):
		G.fx.spark(target.chest(), dir, 28.0, p.job_accent())


# --- 큰 망치: 망치 ---

const HAMMER_AT := 0.24             # seconds from its first drawing to the blow (the rule waits as long)

## The mallet comes up beside ground point `at`, swings over and lands on it. `side` = the side it swings from.
static func fx_hammer(p: Player, at: Vector2, side: float, r: float) -> void:
	var acc := p.job_accent()
	var k := r / 78.0
	var life := 0.46
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * life
		var th: float
		var s := k
		if t < 0.17:                                                         # up, and a little further back
			th = lerpf(-0.35, -0.75, Mx.ease(Mx.E.OUT_CUBIC, t / 0.17))
			s *= Mx.ease(Mx.E.OUT_BACK, minf(1.0, 0.3 + t / 0.1))
		elif t < HAMMER_AT:
			th = lerpf(-0.75, PI * 0.5, Mx.ease(Mx.E.IN_QUAD, (t - 0.17) / (HAMMER_AT - 0.17)))
		else:
			th = PI * 0.5 - 0.12 * sin(clampf((t - HAMMER_AT) / 0.1, 0.0, 1.0) * PI)
			s *= 1.0 - 0.9 * Mx.ease(Mx.E.IN_CUBIC, clampf((t - 0.36) / 0.1, 0.0, 1.0))
		if s < 0.15 * k:
			return
		var grip := at + Vector2(side * 104.0 * k, -42.0 * k)
		var up := Vector2(-side * sin(th), -cos(th))
		var face := Vector2(-side * cos(th), sin(th))
		var head := grip + up * 104.0 * s
		if t > 0.19 and t < HAMMER_AT + 0.03:                                 # the sweep of the head
			var a1 := up.angle()
			Ink.crescent(ci, grip, 128.0 * s, a1 + side * 1.35, a1 + side * 0.15, 42.0 * s, acc, 0.85, 12)
		Ink.stroke(ci, grip, head, 11.0 * s + W, Pal.DARK)
		Ink.stroke(ci, grip, head, 11.0 * s - W, Pal.LIGHT)
		Ink.form(ci, HAMMER, head, face * s, up * s, Pal.LIGHT, Pal.DARK, 4.0)
		for q in 2:
			var x := (30.0 if q == 0 else -30.0) * s
			Ink.bow(ci, head + face * x - up * 22.0 * s, head + face * (x + 3.0 * s), head + face * x + up * 22.0 * s, 7.0 * s, acc), life)


static func fx_hammer_land(at: Vector2, r: float) -> void:
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := Mx.ease(Mx.E.OUT_CUBIC, u)
		rays(ci, at, r * lerpf(0.62, 0.86, k), r * lerpf(0.86, 1.16, k), 12, 11.0 * (1.0 - u), Pal.DARK, 0.12, 0.62), 0.19, true)
	G.fx.shake(0.5)


# --- 시작이 반: 머리띠 ---

## A headband with two tails that fly behind while the time lasts (figure space, over the head).
static func draw_headband(ci: CanvasItem, j: Rig.Joints, left: float, speed: float, acc: Color) -> void:
	var c := j.p[Rig.J_HEAD]
	var up := j.head_ax
	var fwd := Vector2(-up.y, up.x)
	if fwd.x < 0.0:
		fwd = -fwd
	var r := j.head_r
	var a := c + fwd * (r * 0.92) + up * (r * 0.34)
	var b := c - fwd * (r * 0.98) + up * (r * 0.2)
	var l := (15.0 + 17.0 * clampf(left / 2.0, 0.0, 1.0)) * (1.0 + 0.25 * speed)
	for i in 2:
		var wv := sin(G.t * 13.0 + i * 1.3) * (4.0 + 3.0 * speed)
		var tip := b - fwd * l * (1.0 if i == 0 else 0.76) + Vector2(0.0, (-2.0 if i == 0 else 9.0) + wv - 6.0 * speed)
		var ctrl := b - fwd * l * 0.5 + Vector2(0.0, 6.0 - wv)
		Ink.bow(ci, b, ctrl, tip, 9.6, Pal.DARK, 7.6)
		Ink.bow(ci, b, ctrl, tip, 4.6, acc, 3.0)
	Ink.bow(ci, a, c + up * (r * 0.62), b, 9.2, Pal.DARK)
	Ink.bow(ci, a, c + up * (r * 0.62), b, 4.4, acc)


# --- 주먹세례: 주먹 ---

## Fists fly out all round the hero and are pulled back.
static func fx_fists(p: Player, r: float) -> void:
	var acc := p.job_accent()
	var turn := G.rng_fx.randf() * 0.6
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.position + Vector2(0, -40)
		for i in 8:
			var lag := 0.12 * (i % 3)
			var v := clampf((u - lag) / (1.0 - 0.24), 0.0, 1.0)
			if v <= 0.0 or v >= 1.0:
				continue
			var out := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, v / 0.35)) * (1.0 - 0.75 * maxf(0.0, (v - 0.6) / 0.4))
			var ang := turn + TAU * float(i) / 8.0 + RAY_A[i]
			var d := Vector2(cos(ang), sin(ang) * 0.9)
			var at := c + d * lerpf(38.0, r - 12.0, out * RAY_K[i] * 0.55 + out * 0.45)
			var up := d.orthogonal() * (1.0 if d.x < 0.0 else -1.0)
			Ink.taper(ci, c + d * 36.0, at - d * 6.0, 3.0, 8.0, Pal.DARK)
			Ink.form(ci, MITT, at, d * 1.15, up * -1.15, Pal.LIGHT, Pal.DARK, W)
			Ink.stroke(ci, at - d * 6.0 - up * 7.0, at - d * 6.0 + up * 7.0, 4.4, acc), 0.26)


# --- 도움닫기: 먼지 ---

## Puffs of dust at the heels, more and bigger the longer he has run (figure space, behind him).
static func draw_runup(ci: CanvasItem, k: float, speed: float) -> void:
	if k < 0.15 or speed < 0.3:
		return
	var n := 1 + int(k * 2.99)
	for i in n:
		var ph := fmod(G.t * 4.2 + i * 0.34, 1.0)
		var r := (5.0 + 6.5 * k) * (1.0 - 0.6 * ph) * minf(1.0, ph * 5.0 + 0.3)
		if r > 3.0:
			Fx.blob(ci, Vector2(-16.0 - 34.0 * ph - 7.0 * i, -5.0 - 8.0 * ph - 5.0 * (i % 2)), r, Pal.LIGHT, 6, 3 + i, 1.0, 0.9, 2.6, Pal.DARK, 0.3)


## The run goes into the blow: a big puff behind the enemy, thrown the way he ran.
static func fx_runup_hit(p: Player, e: Enemy, dir: Vector2, k: float) -> void:
	var c := e.chest()
	var acc := p.job_accent()
	var r := 26.0 + 34.0 * k
	var sd := G.frame
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if u < 0.7:
			Fx.blob(ci, c + dir * 14.0 * u, r * (0.75 + 0.35 * minf(1.0, u / 0.3)), Pal.LIGHT, 9, sd, 1.0, 0.95, W, Pal.DARK, 0.28)
		fan(ci, c, dir, 0.75, r * (0.95 + 0.4 * u), r * (1.35 + 0.6 * u), 5, 9.0 * (1.0 - u), acc, Pal.DARK), 0.17, true)


# --- 별 다섯 개: 별 ---

## The stars collected so far stand in a low arch over the hero's head (player-local space).
static func draw_stars(ci: CanvasItem, n: int, age: float) -> void:
	for i in n:
		var x := (i - 2) * 18.0
		var y := -131.0 + absf(i - 2) * 3.5
		var k := 0.8
		if i == n - 1:
			k *= Mx.ease(Mx.E.OUT_BACK, clampf(age / 0.18, 0.05, 1.0))
		if n >= 5:
			y += sin(G.t * 9.0 + i * 0.9) * 2.5
		Ink.form(ci, STAR, Vector2(x, y), Vector2(k, 0.0), Vector2(0.0, k), Pal.GOLD, Pal.DARK, 2.5)


## Five are together: they run into the hero and the skill is back.
static func fx_stars_spent(p: Player) -> void:
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var o := p.position
		var k := Mx.ease(Mx.E.IN_CUBIC, u)
		for i in 5:
			var from := o + Vector2((i - 2) * 18.0, -131.0 + absf(i - 2) * 3.5)
			var s := 0.85 * (1.0 - 0.5 * k)
			Ink.form(ci, STAR, from.lerp(o + Vector2(0, -56), k), Vector2(s, 0.0).rotated(2.5 * k), Vector2(0.0, s).rotated(2.5 * k), Pal.GOLD, Pal.DARK, 2.5), 0.16)
	fx_overload_cast(p)


# --- 고기 한 점: 고기 ---

## A drumstick pops out of ground point `at` and flies to the hero, there after `sec` seconds.
const MEAT_COL := Color("c3c5cb")        # grey: meat in the job's colour (blue, violet) reads as anything but meat

static func fx_meat(p: Player, at: Vector2, lane: int, sec: float) -> void:
	var from := at + Vector2(0, -34)
	var side := ((lane % 4) - 1.5) * 26.0
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c: Vector2
		var rise := minf(1.0, u / 0.5)
		var hang := from + Vector2(side * rise, -46.0 * sin(rise * PI * 0.62))
		var fly := Mx.ease(Mx.E.IN_QUAD, clampf((u - 0.5) / 0.5, 0.0, 1.0))
		c = hang.lerp(p.position + Vector2(0, -60), fly)
		var s := 1.12 * minf(1.0, 0.4 + u * 6.0) * (1.0 - 0.35 * fly)
		var d := Vector2.RIGHT.rotated(-0.6 + 0.5 * sin(u * 9.0 + lane)) * s
		var n := d.orthogonal()
		Ink.stroke(ci, c + d * 8.0, c + d * 21.0, 7.6 * s + W, Pal.DARK)
		Ink.disc(ci, c + d * 22.0 + n * 3.6, 5.6 * s, Pal.DARK)
		Ink.disc(ci, c + d * 22.0 - n * 3.6, 5.6 * s, Pal.DARK)
		Ink.stroke(ci, c + d * 8.0, c + d * 21.0, 4.4 * s, Pal.LIGHT)
		Ink.disc(ci, c + d * 22.0 + n * 3.6, 3.0 * s, Pal.LIGHT)
		Ink.disc(ci, c + d * 22.0 - n * 3.6, 3.0 * s, Pal.LIGHT)
		Ink.form(ci, MEAT, c, d, n, MEAT_COL, Pal.DARK, W)
		Ink.bow(ci, c - d * 7.0 - n * 3.0, c - d * 4.0 - n * 7.0, c + d * 2.0 - n * 7.0, 2.6 * s, Pal.LIGHT), sec)


# --- 빨대: 빨대 ---

## A short bendy straw is stuck into the struck enemy, its drink runs up to the bend, and three drops hop over
## to the hero's chest. (It once reached from the enemy to his lips: a long white pipe across his face.)
static func fx_straw(p: Player, from: Vector2, to_shield: bool) -> void:
	var fill := Pal.MID if to_shield else p.job_accent()
	var side := 1.0 if p.position.x >= from.x else -1.0
	var pts := PackedVector2Array()
	pts.resize(7)
	var run := PackedVector2Array()
	run.resize(4)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if u < 0.72:
			# in with a stab, a little too deep, and up again; at the end it is pulled out
			var sink := lerpf(-34.0, 5.0, minf(1.0, u / 0.10)) if u < 0.10 else 5.0 * maxf(0.0, 1.0 - (u - 0.10) / 0.10)
			var away := maxf(0.0, (u - 0.58) / 0.14)
			var foot := from + Vector2(-5.0 * side, -8.0 + sink - 26.0 * away * away)
			var bend := foot + Vector2(-3.0 * side, -34.0)
			var tip := bend + Vector2(19.0 * side, -9.0)
			for i in 5:
				pts[i] = foot.lerp(bend, float(i) / 4.0)
			pts[5] = bend + Vector2(5.0 * side, -6.0)
			pts[6] = tip
			var k := 1.0 - 0.75 * away
			Ink.path(ci, pts, 10.0 * k, Pal.DARK)
			Ink.path(ci, pts, 5.0 * k, Pal.LIGHT)
			var top := clampf((u - 0.12) / 0.26, 0.0, 1.0) * 6.0
			if top > 0.2:
				for i in 4:
					var q := top * float(i) / 3.0
					var lo := mini(int(q), 5)
					run[i] = pts[lo].lerp(pts[lo + 1], q - lo)
				Ink.path(ci, run, 5.0 * k, fill)
		if u > 0.34:
			var a := from + Vector2(13.0 * side, -50.0)
			var to := p.position + Vector2(0.0, -46.0 - p.z)
			for i in 3:
				var v := (u - 0.34 - 0.09 * float(i)) / 0.46
				if v <= 0.0 or v >= 1.0:
					continue
				var at := a.lerp(to, v * v * (3.0 - 2.0 * v)) + Vector2(0.0, -30.0 * sin(v * PI) * (1.0 + 0.25 * float(i % 2)))
				var r := (7.0 - 1.4 * float(i)) * (1.0 - 0.35 * v)
				Ink.disc(ci, at, r + 2.6, Pal.DARK)
				Ink.disc(ci, at, r, fill), 0.46)


# --- 외상: 작대기 ---

## What is still owed, as the tally on a shopkeeper's slate over the hero's head (player-local space).
static func draw_tab(ci: CanvasItem, n: int) -> void:
	var full := (n + 4) / 5
	var w := full * 26.0
	for g in full:
		var x0 := -w * 0.5 + g * 26.0 + 4.0
		var here := mini(5, n - g * 5)
		for i in mini(here, 4):
			var x := x0 + i * 5.2
			Ink.bow(ci, Vector2(x + 0.8, -137.0 + RAY_A[i] * 20.0), Vector2(x - 0.8, -130.0), Vector2(x + 0.3, -122.0), 3.0, Pal.DARK)
		if here >= 5:
			Ink.bow(ci, Vector2(x0 - 4.0, -124.0), Vector2(x0 + 8.0, -131.0), Vector2(x0 + 20.0, -135.0), 3.0, Pal.DARK)


## An enemy falls and part of the debt is struck off.
static func fx_tab_off(p: Player) -> void:
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var o := p.position + Vector2(0, -130)
		Ink.bow(ci, o + Vector2(-22, 6), o + Vector2(0, -1), o + Vector2(-22, 6).lerp(Vector2(23, -7), minf(1.0, u / 0.4)), 6.0 * (1.0 - u * u), acc, 3.0), 0.2)


# --- 방패 세 개: 방패 ---

## The shields that are left, hung on the hero's back (figure space, behind him).
static func draw_guards(ci: CanvasItem, n: int, acc: Color) -> void:
	for i in n:
		var y := -84.0 + 25.0 * i + sin(G.t * 3.0 + i) * 1.2
		var x := -31.0 - (5.0 if i == 1 else 0.0)
		var o := Vector2(x, y)
		Ink.form(ci, SHIELD, o, Vector2(0.98, 0.1), Vector2(-0.1, 0.98), Pal.LIGHT, Pal.DARK, 2.8)
		Ink.taper(ci, o + Vector2(0.6, -8.0), o + Vector2(-0.4, 8.0), 4.4, 2.0, acc)


## One of them takes the blow that came from `from`: it is there, it splits, it is gone.
static func fx_guard(p: Player, from: Vector2) -> void:
	var d := (from - p.position)
	d = d.normalized() if d.length_squared() > 1.0 else Vector2(p.facing, 0.0)
	var acc := p.job_accent()
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.position + Vector2(0, -54) + d * 40.0
		var k := 2.35 * Mx.ease(Mx.E.OUT_BACK, minf(1.0, 0.4 + u / 0.2))
		if u < 0.5:
			Ink.form(ci, SHIELD, c, Vector2(k, 0.0), Vector2(0.0, k), Pal.LIGHT, Pal.DARK, W + 0.6)
			Ink.taper(ci, c + Vector2(1.0, -8.5) * k, c + Vector2(-0.6, 8.5) * k, 4.4 * k, 2.0 * k, acc)
			fan(ci, c, d, 0.9, 40.0 + 20.0 * u, 58.0 + 26.0 * u, 5, 7.0, Pal.DARK, acc)
			return
		var v := (u - 0.5) / 0.5
		for s in 2:
			var x := -1.0 if s == 0 else 1.0
			var o := c + Vector2(x * (9.0 + 22.0 * v), 26.0 * v * v)
			var bx := Vector2(k * 0.56, 0.0).rotated(x * 0.7 * v) * (1.0 - 0.45 * v)
			Ink.form(ci, SHIELD, o, bx, bx.orthogonal() * (1.75 if bx.x > 0.0 else -1.75), Pal.LIGHT, Pal.DARK, W), 0.26)
	G.fx.shake(0.25)
