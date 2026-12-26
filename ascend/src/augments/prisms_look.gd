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

## The pages of the first half (tools/fx/prisms_a.py).
static var A_THUMB := Brush.art(&"prisms", &"a_thumb")
static var A_TICK := Brush.art(&"prisms", &"a_tick")
static var A_SWAT := Brush.art(&"prisms", &"a_swat")
static var A_GALE := Brush.art(&"prisms", &"a_gale")
static var A_WHIFF := Brush.art(&"prisms", &"a_whiff")
static var A_BOLT := Brush.art(&"prisms", &"a_bolt")
static var A_FORK := Brush.art(&"prisms", &"a_fork")
static var A_BRUSH := Brush.art(&"prisms", &"a_brush")
static var A_SWEEP := Brush.art(&"prisms", &"a_sweep")
static var A_BEAD := Brush.art(&"prisms", &"a_bead")
static var A_DART := Brush.art(&"prisms", &"a_dart")
static var A_SEAM := Brush.art(&"prisms", &"a_seam")
static var A_ZIP := Brush.art(&"prisms", &"a_zip")
static var A_SNIP := Brush.art(&"prisms", &"a_snip")
static var A_SAW := Brush.art(&"prisms", &"a_saw")
static var A_WHIR := Brush.art(&"prisms", &"a_whir")
static var A_HORN := Brush.art(&"prisms", &"a_horn")
static var A_POP := Brush.art(&"prisms", &"a_pop")
static var A_WHEEL := Brush.art(&"prisms", &"a_wheel")
static var A_KEY := Brush.art(&"prisms", &"a_key")
static var A_BUBBLE := Brush.art(&"prisms", &"a_bubble")
static var A_BUBPOP := Brush.art(&"prisms", &"a_bubpop")
static var A_SUDS := Brush.art(&"prisms", &"a_suds")
static var A_DOLL := Brush.art(&"prisms", &"a_doll")
static var A_CACTUS := Brush.art(&"prisms", &"a_cactus")
static var A_EYES := Brush.art(&"prisms", &"a_eyes")
static var A_TAIL := Brush.art(&"prisms", &"a_tail")
static var A_SCRIB := Brush.art(&"prisms", &"a_scrib")
static var A_SHOVE := Brush.art(&"prisms", &"a_shove")
static var A_CONF := Brush.art(&"prisms", &"a_conf")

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


## The blow of a defensive prism leaving the hero, at the moment it hits: a broad brush wipes the floor away from him
## on all sides, as far as the damage goes.
static func fx_nova(p: Player, c: Vector2, r: float) -> void:
	var acc := p.job_accent()
	var turn := G.rng_fx.randf() * TAU
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var f := 0 if u < 0.3 else (1 if u < 0.72 else 2)
		var far := lerpf(0.62, 0.86, Mx.ease(Mx.E.OUT_CUBIC, u))
		for i in 8:
			var d := Vector2.from_angle(turn + TAU / 8.0 * i + 0.5 * (RAY_K[i] - 0.85))
			Brush.put(ci, A_SHOVE, f, i, c + d * (r * far * (0.8 + 0.2 * RAY_K[i])), d, r * 0.27, acc, Brush.PLAIN, 1.0, i % 2 == 0), 0.2, true)
	G.fx.shake(0.3)


## The card itself is taken (Director._pick_beat): cut paper is thrown up round him and comes down.
static func fx_pick(p: Player) -> void:
	var acc := p.job_accent()
	var at := p.position + Vector2(0, -56)
	var sd := G.rng_fx.randf() * TAU
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * 0.6
		for i in 18:
			var a := sd + TAU / 18.0 * i
			var v := Vector2(cos(a) * 330.0, sin(a) * 210.0 - 190.0) * RAY_K[i % 12]
			var q := at + Vector2(cos(a), sin(a)) * 40.0 + v * (1.0 - exp(-5.0 * t)) / 5.0 * 1.9 + Vector2(sin(t * 17.0 + i) * 5.0, 330.0 * t * t)
			var k := minf(1.0, (1.0 - u) * 5.0) * (0.85 + 0.35 * RAY_K[(i * 5) % 12])
			Brush.put(ci, A_CONF, int(t * 15.0 + i) % 2, i, q, Vector2.from_angle(i + t * (7.0 if i % 2 == 0 else -6.0)), 27.0 * k, acc), 0.6)


# --- 두 번 치기: 파리채 ---

## The second blow lands on `e` (index = which target of this repeat, 0 first): a fly swatter comes down on it,
## its handle on the side the blow came from.
static func fx_twin(p: Player, e: Enemy, dir: Vector2, index: int) -> void:
	if index >= 4:
		return
	var d := dir if dir != Vector2.ZERO else Vector2.RIGHT
	d = d.rotated((-0.3 if index % 2 == 0 else 0.22) * (1.0 if d.x >= 0.0 else -1.0))
	G.fx.play(A_SWAT, e.chest(), d, 43.0, 0.2, {"col": p.job_accent(), "flip": d.x < 0.0})


# --- 스킬 달인: 엄지 척 ---

## A skill is cast: a thumb goes up behind his shoulder.
static func fx_overload_cast(p: Player) -> void:
	var f := float(p.facing)
	G.fx.play(A_THUMB, p.position + Vector2(-43.0 * f, -86.0), Vector2(f, 0.0), 24.0, 0.32, {"col": p.job_accent(), "flip": f < 0.0, "follow": p})


## A skill is ready again: a tick, drawn quickly at the hand that casts it.
static func fx_ready(p: Player) -> void:
	G.fx.play(A_TICK, p.hand_world(true) + Vector2(0.0, -14.0), Vector2.RIGHT, 17.0, 0.2, {"col": p.job_accent(), "follow": p})


# --- 칼바람: 회오리 ---

static func fx_wave_launch(p: Player, pr: Projectile) -> void:
	var acc := p.job_accent()
	pr.draw_fn = func(ci: Projectile) -> void: _draw_wave(ci, acc)
	pr.col = acc


## One curl of the wind stays on whoever it went through.
static func fx_wave_hit(p: Player, target: Actor, dir: Vector2) -> void:
	if budget(4):
		G.fx.play(A_WHIFF, target.chest(), dir, 27.0, 0.15, {"col": p.job_accent(), "flip": dir.x < 0.0})


## A whirlwind as wide as the circle that hits; it stands upright whichever way it goes, and leans into it.
static func _draw_wave(pr: Projectile, acc: Color) -> void:
	var d := pr.vel.normalized()
	var k := pr.radius / 44.0 * 1.15 * minf(1.0, 0.45 + pr.age / 0.07)
	var gone := clampf((pr.travelled - pr.max_range + 60.0) / 60.0, 0.0, 1.0)
	k *= 1.0 - gone * 0.7
	Brush.put(pr, A_GALE, int(pr.age * 20.0) % 3, 0, Vector2(0.0, -pr.height - 6.0), Vector2.from_angle(d.x * 0.22), 37.0 * k, acc)


# --- 벼락: 번개 ---

## A bolt comes down on ground point `at` (first = the first of the cast).
static func fx_bolt(p: Player, at: Vector2, first: bool) -> void:
	var left := G.rng_fx.randf() < 0.5
	G.fx.play(A_BOLT, at, Vector2.LEFT if left else Vector2.RIGHT, 85.0 if first else 70.0, 0.2, {"col": p.job_accent(), "flip": left})
	G.fx.shake(0.4 if first else 0.2)
	if first:
		G.fx.impact_frame(2)


## The bolt jumps from `at` to enemy `e`.
static func fx_fork(p: Player, at: Vector2, e: Enemy) -> void:
	var from := at + Vector2(0, -40)
	var to := e.chest()
	G.fx.play_line(A_FORK, from, to, clampf(from.distance_to(to) * 0.26, 20.0, 38.0), 0.16, {"col": p.job_accent()})


# --- 결정타: 큰 붓 ---

## The third counted hit landed: the brush is dipped (draw_finisher_glint: the drop that hangs there from now on).
static func fx_finisher_armed(p: Player) -> void:
	fx_ready(p)


## The big one connects with its first target (the hitstop and haptics are in the rule): a paint brush as long as he
## is paints ONE stroke through it.
static func fx_finisher_hit(p: Player, e: Enemy, h: Hit) -> void:
	var at := e.chest()
	var d := h.dir if h.dir != Vector2.ZERO else (e.position - p.position).normalized()
	if d == Vector2.ZERO:
		d = Vector2(p.facing, 0)
	var ang := d.angle()
	var s := 1.0 if d.x >= 0.0 else -1.0
	var c := at - d * 96.0
	var acc := p.job_accent()
	var a0 := ang - 0.95 * s
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.36))
		var a1 := a0 + 2.1 * s * head
		var f := 0 if u < 0.36 else (1 if u < 0.54 else (2 if u < 0.8 else 3))
		Brush.arc(ci, A_SWEEP, f, 0, c, 112.0, a0, a1, 40.0, acc)
		if u < 0.62:                                    # the brush is at the head of it, and is lifted off when it is done
			var off := maxf(0.0, u - 0.36) * 90.0
			var tip := c + Vector2.from_angle(a1) * (112.0 + off)
			Brush.put(ci, A_BRUSH, 2 if u >= 0.36 else int(u / 0.12) % 2, 0, tip, Vector2.from_angle(a1 + PI * 0.5 * s), 54.0, acc, Brush.PLAIN, 1.0, s < 0.0), 0.24)
	G.fx.impact_frame(2)
	G.fx.zoom_punch(0.05)
	G.fx.shake(0.4)


## Armed: a fat drop of paint hangs from what he holds, trembles, and falls now and then (figure space).
static func draw_finisher_glint(ci: CanvasItem, j: Rig.Joints, acc: Color) -> void:
	var t := fmod(G.rt, 0.72)
	var f := 2 if t > 0.6 else int(t / 0.12) % 2
	Brush.put(ci, A_BEAD, f, 0, j.hand(true) + j.weapon_dir(true) * 12.0, Vector2.RIGHT, 13.0, acc)


# --- 집중 공격: 빨판 화살 ---

const DART_STEP: Array[int] = [0, 1, 2, 1]       # to and fro


## The one enemy under fire: a toy dart sticks to the top of its head by a rubber cup and trembles; every hit whips it
## right over (world space, on the mark's own node).
static func draw_focus(ci: CanvasItem, e: Enemy, age: float, hit_age: float, acc: Color) -> void:
	var top := -e.body_h * e.draw_scale - e.z - 2.0
	var fall := 1.0 - Mx.ease(Mx.E.OUT_BACK, clampf(age / 0.16, 0.0, 1.0))
	var f := 3 if hit_age < 0.09 else DART_STEP[int(G.t * (24.0 if hit_age < 0.45 or age < 0.5 else 5.0)) % 4]
	Brush.put(ci, A_DART, f, 0, Vector2(0.0, top - 40.0 * fall), Vector2.RIGHT, 22.0, acc)


# --- 달리며 베기: 지퍼 ---

## The run was long enough: the teeth of a zipper lie over the stretch for a moment, still shut ...
static func fx_flash_hang(from: Vector2, to: Vector2) -> void:
	var up := Vector2(0, -46)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		Brush.line(ci, A_SEAM, 0, 0, from + up, from.lerp(to, minf(1.0, u / 0.35)) + up, 14.0, Pal.DARK), 0.15)


## ... and it is torn open.
static func fx_flash_cut(p: Player, from: Vector2, to: Vector2, hit_any: bool) -> void:
	var up := Vector2(0, -46)
	var dir := (to - from).normalized()
	G.fx.play_line(A_ZIP, from - dir * 14.0 + up, to + dir * 22.0 + up, 50.0 if hit_any else 34.0, 0.22, {"col": p.job_accent(), "under": true})


# --- 마무리: 가위 ---

## A boss or an elite is weak enough: the scissors snap once in front of it.
static func fx_execute_mark(p: Player, e: Enemy) -> void:
	_snip(p, e, 34.0 * maxf(1.0, e.draw_scale), 0.26)


## Enemy `e` is finished off.
static func fx_execute(p: Player, e: Enemy) -> void:
	if budget(4):
		_snip(p, e, 34.0, 0.22)


## They come in from the far side: nothing of them is over the hero.
static func _snip(p: Player, e: Enemy, r: float, life: float) -> void:
	var left := e.position.x >= p.position.x
	G.fx.play(A_SNIP, e.chest(), Vector2(-0.96 if left else 0.96, 0.28), r, life, {"col": p.job_accent(), "flip": left})


# --- 회전 칼날: 톱날 ---

static func fx_orbit_hit(p: Player, e: Enemy, dir: Vector2) -> void:
	if budget(3):
		G.fx.sparks(e.chest(), dir, 4, p.job_accent(), 360.0, 0.6, 0.16, 3.0)


## A saw's disc runs round him, spinning on itself.
static func draw_blade(b: Prisms.OrbitBlade, acc: Color) -> void:
	var up := Vector2(0.0, -BLADE_LIFT)
	Ink.ellipse(b, Vector2.ZERO, 11.0, 4.0, Pal.a(Pal.DARK, 0.14))
	Brush.arc(b, A_WHIR, int(G.t * 14.0) % 2, 0, up - Vector2(cos(b.ang), sin(b.ang)) * b.orbit_r, b.orbit_r + 1.0, b.ang - 0.78, b.ang - 0.14, 20.0, acc)
	Brush.put(b, A_SAW, int(G.t * 24.0) % 3, 0, up, Vector2.from_angle(floorf(G.t * 8.0) * (TAU / 9.0)), 19.0, acc)


# --- 다칠수록 세게: 뿔 ---

static func fx_laststand_beat(frac: float, below: float) -> void:
	G.fx.vignette(0.2 + 0.18 * (1.0 - frac / below), 1.3)


## Horns grow out of his head, longer the more he is hurt (figure space, behind him).
static func draw_laststand(ci: CanvasItem, k: float, acc: Color) -> void:
	if k < 0.12 or not ci is Player:
		return
	var j := (ci as Player).j
	var f := clampi(int(k * 4.0), 0, 3)
	var up := j.head_ax
	var d := up.orthogonal() * -1.0
	var shake := sin(G.t * 31.0) * 0.5 * k
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var at := j.p[Rig.J_HEAD] + d * (s * 8.5 + shake) + up * 6.5
		Brush.put(ci, A_HORN, f, i, at, d * s, 15.5, acc, Brush.PLAIN, 1.0, s < 0.0)


# --- 터지는 치명타: 팝콘 ---

## A crit bursts at `at` as far as radius `r`: popcorn.
static func fx_burst(at: Vector2, r: float) -> void:
	if budget(3):
		G.fx.play(A_POP, at + Vector2(0, -26), Vector2.from_angle(G.rng_fx.randf_range(-0.6, 0.6)), r * 0.76, 0.2,
			{"col": Pal.LIGHT, "mode": Brush.GOLD, "flip": G.rng_fx.randf() < 0.5, "under": true})


# --- 몰아치기: 바람개비 ---

## A pinwheel stands on his back: bigger with every stack, and slower as the time runs out (figure space, behind him).
static func draw_frenzy(ci: CanvasItem, n: int, left: float, acc: Color) -> void:
	var k := (0.74 + 0.075 * n) * clampf(left * 5.0, 0.3, 1.0)
	var lean := Vector2.from_angle(-0.5 + sin(G.t * 11.0) * 0.04)
	var step := int(G.t * (22.0 if left > 0.3 else 9.0))
	var f := step % 3 if left <= 0.3 or n < 2 or step % 4 < 2 else 3 + step % 2      # too fast to see, every other moment
	Brush.put(ci, A_WHEEL, f, 0, Vector2(-33.0, -80.0 - 3.0 * n), lean, 33.0 * k, acc)


# --- 스킬 충전: 태엽 열쇠 ---

## A basic hit wound the skills back: the key in his back is turned once and clicks.
static func fx_charge_tick(p: Player, _n: int) -> void:
	if not budget(1):
		return
	var f := float(p.facing)
	G.fx.play(A_KEY, p.position + Vector2(-9.0 * f, -60.0), Vector2(f, 0.12 * f), 25.0, 0.24, {"col": p.job_accent(), "flip": f < 0.0, "follow": p, "under": true})


# --- 보호막: 비눗방울 ---

## Small bubbles go up while the big one closes round him.
static func fx_barrier_up(p: Player) -> void:
	G.fx.play(A_SUDS, p.position + Vector2(0.0, -56.0), Vector2.RIGHT, 52.0, 0.3, {"col": p.job_accent(), "follow": p})


## The bubble bursts: its skin runs back from the hole and flies off in curled rags (the blow that follows is fx_nova).
static func fx_barrier_break(p: Player) -> void:
	G.fx.play(A_BUBPOP, p.position + Vector2(0.0, -55.0), Vector2(p.facing, 0.0), 44.0, 0.22, {"col": p.job_accent(), "flip": p.facing < 0, "follow": p})
	G.fx.shake(0.45)


## The bubble round the hero while the shield holds; worn down it trembles and gets smaller (player-local space).
static func draw_barrier(ci: CanvasItem, frac: float, age: float, acc: Color) -> void:
	var low := 1.0 - clampf(frac * 1.6, 0.0, 1.0)
	var r := 42.5 * (1.0 + 0.28 * maxf(0.0, 1.0 - age / 0.12)) * (1.0 - 0.07 * low)
	var c := Vector2(sin(G.t * 47.0) * 1.4 * low, -53.0 + sin(G.t * 2.6) * 1.2)
	Brush.put(ci, A_BUBBLE, int(G.t * (5.0 + 5.0 * low)) % 3, 0, c, Vector2.RIGHT, r, acc)


# --- 오뚝이 ---

## The hero refuses to fall: a tumbler doll, bigger than he is, is knocked over behind him and swings upright again.
static func fx_undying(p: Player) -> void:
	G.fx.impact_frame(3)
	G.fx.zoom_punch(0.1)
	G.fx.shake(0.7)
	G.fx.play(A_DOLL, p.position + Vector2(0.0, 7.0), Vector2(p.facing, 0.0), 50.0, 0.75, {"col": p.job_accent(), "flip": p.facing < 0, "follow": p, "under": true})


# --- 반격: 선인장 ---

## The hero was hit and answers: cactuses shoot out of the floor all round him, behind every figure (the blow is fx_nova).
static func fx_retaliate(p: Player, r: float) -> void:
	var acc := p.job_accent()
	var c := p.position
	var turn := G.rng_fx.randf() * TAU
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		for i in 8:
			var a := turn + TAU / 8.0 * i
			var t := u * 1.18 - 0.18 * RAY_K[(i * 7) % 12] + 0.1
			if t < 0.0 or t >= 1.0:
				continue
			var f := 0 if t < 0.12 else (1 if t < 0.4 else (2 if t < 0.82 else 3))
			var at := c + Vector2(cos(a), sin(a) * 0.86) * (r * (0.6 + 0.12 * (i % 2)))
			Brush.put(ci, A_CACTUS, f, i, at, Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT, 27.0 * RAY_K[(i * 5) % 12] * 1.1, acc, Brush.PLAIN, 1.0, i % 2 == 0), 0.28, true)


# --- 스킬 한 번 더: 낙서하는 그림자 ---

## His shadow has stood up and does the skill again: all one colour, with eyes of its own, still scribbled on to the
## floor behind its feet (local space of the shade's node).
static func draw_shade(ci: CanvasItem, j: Rig.Joints, z: float, facing: int, acc: Color) -> void:
	ci.draw_set_transform(Vector2(0.0, -z), 0.0, Vector2(facing, 1.0))
	var foot := (j.p[Rig.J_FT_F] + j.p[Rig.J_FT_B]) * 0.5
	Brush.line(ci, A_TAIL, int(G.t * 12.0) % 2, 0, foot + Vector2(-46.0, 5.0), foot + Vector2(4.0, 0.0), 13.0, acc)
	Rig.draw(ci, j, acc, Pal.LIGHT, 2.0, Color(0, 0, 0, 0), Rig.LW * 1.55, Rig.HEAD_FILL)
	Brush.put(ci, A_EYES, 1 if fmod(G.t, 0.5) < 0.12 else 0, 0, j.p[Rig.J_HEAD] + Vector2(2.5, -0.5), j.head_ax.orthogonal() * -1.0, 19.0, acc)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## What it strikes is crossed out with a pencil.
static func fx_encore_hit(p: Player, e: Enemy, index: int) -> void:
	if index < 4:
		G.fx.play(A_SCRIB, e.chest(), Vector2.RIGHT, 31.0, 0.19, {"col": p.job_accent(), "flip": e.position.x < p.position.x})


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

## A bendy straw stands between the struck enemy and the hero's mouth for a moment, and it runs up through
## it: the job's colour = health, grey = it goes into the shield.
static func fx_straw(p: Player, from: Vector2, to_shield: bool) -> void:
	var fill := Pal.MID if to_shield else p.job_accent()
	var pts := PackedVector2Array()
	pts.resize(13)
	var run := PackedVector2Array()
	run.resize(5)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var mouth := p.position + Vector2(7.0 * p.facing, -88.0 - p.z)
		var d := from - mouth
		var knee := mouth + Vector2(24.0 * (1.0 if d.x >= 0.0 else -1.0), -7.0)          # the bend, just off his lips
		var out := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.22))
		var end := knee.lerp(from, out)
		for i in 13:
			var v := float(i) / 12.0
			if v < 0.25:
				pts[i] = mouth.lerp(knee, v * 4.0)
			else:
				pts[i] = knee.lerp(end, (v - 0.25) / 0.75) + Vector2(0.0, -7.0 * sin((v - 0.25) / 0.75 * PI))
		var k := 1.0 - 0.8 * maxf(0.0, (u - 0.85) / 0.15)
		Ink.path(ci, pts, 11.0 * k, Pal.DARK)
		Ink.path(ci, pts, 5.4 * k, Pal.LIGHT)
		var top := clampf(1.25 - 1.5 * maxf(0.0, u - 0.16) / 0.7, -0.4, 1.0)              # the drink comes up it
		if u > 0.16 and top < 1.0:
			for i in 5:
				var q := clampf(top + 0.4 * float(i) / 4.0, 0.0, 1.0) * 12.0
				var lo := mini(int(q), 11)
				run[i] = pts[lo].lerp(pts[lo + 1], q - lo)
			if top > -0.38:
				Ink.path(ci, run, 5.4 * k, fill), 0.34)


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
