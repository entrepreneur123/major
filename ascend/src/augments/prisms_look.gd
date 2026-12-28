class_name PrismLook
## How the prisms look in a fight: every drawing of prisms.gd and prisms_more.gd, and nothing else (no
## damage, no state of the rules).
##
## THE LAW. Ink, white and the job's own colour (Player.job_accent()); gold only for a crit. Never a
## rainbow, never a compass ring: the card tells the grade, the effect tells what happened. Each prism
## has ONE idea that can be named in a word, a clean contour with a flat fill, a few frames, gone:
##   두 번 치기 파리채   스킬 달인 엄지 척   칼바람 회오리   벼락 번개   결정타 큰 붓   집중 공격 빨판 화살
##   달리며 베기 지퍼   마무리 가위        회전 칼날 톱날   다칠수록 세게 뿔            터지는 치명타 팝콘
##   몰아치기 가오리연   스킬 충전 태엽 열쇠   보호막 비눗방울   오뚝이 오뚝이            반격 선인장
##   스킬 한 번 더 낙서하는 그림자   튕기는 평타 공   작은 새 새   뿌리내리기 뿌리   볼링 볼링공   큰 망치 망치
##   시작이 반 머리띠   주먹세례 주먹   도움닫기 바퀴 다리   별 다섯 개 별   고기 한 점 고기   빨대 빨대
##   외상 신발에 붙은 영수증   방패 세 개 방패
## The first half of them (down to 스킬 한 번 더) is drawn by hand, several drawings per play-through, in the book
## "prisms" (tools/fx/prisms_a.py); this file only puts the pages where they belong.
## Shapes are designed once (static var) and placed per frame; nothing here allocates in a draw path.

const BLADE_LIFT := 40.0            # the orbiting blade is drawn this high above its ground point
const BIRD_LIFT := 118.0            # so is the little bird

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
static var A_KITE := Brush.art(&"prisms", &"a_kite")
static var A_KTAIL := Brush.art(&"prisms", &"a_ktail")
static var A_BOW := Brush.art(&"prisms", &"a_bow")
static var A_TWINE := Brush.art(&"prisms", &"a_twine")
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
static var A_SPLAT := Brush.art(&"prisms", &"a_splat")
static var A_THORN := Brush.art(&"prisms", &"a_thorn")
static var A_CONF := Brush.art(&"prisms", &"a_conf")

static var _six := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])      # a line being laid (nothing is made while drawing)
static var _frame: int = -1         # throttle for effects that can fire many times on one frame
static var _frame_n: int = 0

## Uneven lengths / turns for a crown of strokes: the hand, not the compass.
const RAY_K: Array[float] = [1.0, 0.7, 0.9, 0.62, 0.97, 0.74, 0.86, 0.66, 0.94, 0.72, 0.88, 0.6]
const RAY_A: Array[float] = [0.0, 0.07, -0.06, 0.05, -0.03, 0.08, -0.05, 0.02, 0.06, -0.07, 0.04, -0.02]


## True for the first `cap` calls on a frame: keeps mass procs (an AoE that finishes ten enemies) cheap.
static func budget(cap: int) -> bool:
	if _frame != G.frame:
		_frame = G.frame
		_frame_n = 0
	_frame_n += 1
	return _frame_n <= cap


# --- what several of them use ----------------------------------------------------------------------------

## The blow that goes out all round him when a prism hits back, each with what it throws: the burst bubble soapy water that
## slaps on to the floor, the cactuses their thorns, the doll a shove of air. Never an even ring: some fly far, some do not.
static func fx_nova(p: Player, c: Vector2, r: float, tag: StringName = &"") -> void:
	var acc := p.job_accent()
	var turn := G.rng_fx.randf() * TAU
	var what := 1 if tag == &"prism_barrier" else (2 if tag == &"prism_retaliate" else 0)
	var n: int = [7, 8, 10][what]
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var out := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.6))
		for i in n:
			var d := Vector2.from_angle(turn + TAU / n * i + 1.6 * (RAY_K[i] - 0.8))
			var far := r * (0.5 + 0.42 * RAY_K[(i * 5) % 12])
			var left := d.x < 0.0
			var flat := Vector2.LEFT if left else Vector2.RIGHT
			if what == 0:
				Brush.put(ci, A_SHOVE, 0 if u < 0.3 else (1 if u < 0.72 else 2), i, c + d * far * (0.72 + 0.28 * out), d, r * (0.17 + 0.13 * RAY_K[(i * 7) % 12]), acc, Brush.PLAIN, 1.0, i % 2 == 0)
			elif u < 0.42:
				Brush.put(ci, A_SPLAT if what == 1 else A_THORN, 0, i, c + d * far * out + Vector2(0.0, -30.0 * (1.0 - out)), d, 27.0 if what == 1 else 24.0, acc, Brush.PLAIN, 1.0, left)
			else:
				Brush.put(ci, A_SPLAT if what == 1 else A_THORN, 1 if u < 0.8 else 2, i, c + d * far, flat, 25.0 * (0.75 + 0.35 * RAY_K[(i * 7) % 12]) if what == 1 else 24.0, acc, Brush.PLAIN, 1.0, left), 0.2 if what == 0 else 0.3, true)
	G.fx.shake(0.3)


## The card itself is taken (Director._pick_beat): cut paper is thrown up round him and comes down.
static func fx_pick(p: Player) -> void:
	var acc := p.job_accent()
	var at := p.position + Vector2(0, -44)
	var odd := G.rng_fx.randi() % 12
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * 0.6
		for i in 18:
			var side := 1.0 if i % 2 == 0 else -1.0
			var far := RAY_K[(i * 5 + odd) % 12]                                  # some fly far, some hardly at all
			var a := -PI * 0.5 + side * (0.2 + 0.075 * i + RAY_A[(i * 7 + odd) % 12] * 2.0)
			var out := (1.0 - exp(-7.0 * t)) * (60.0 + 330.0 * (far - 0.5))
			var q := at + Vector2(side * 24.0, 0.0) + Vector2(cos(a) * 0.86, sin(a)) * out + Vector2(sin(t * 15.0 + i * 2.0) * 7.0, 300.0 * t * t * (1.6 - far))
			var k := minf(1.0, (1.0 - u) * 5.0) * (0.8 + 0.5 * RAY_K[(i * 5) % 12])
			Brush.put(ci, A_CONF, int(t * 15.0 + i) % 2, i / 2, q, Vector2.from_angle(i + t * (7.0 if i % 4 < 2 else -6.0)), 26.0 * k, acc), 0.6)


# --- 두 번 치기: 파리채 ---

## The second blow lands on `e` (index = which target of this repeat, 0 first): a fly swatter comes down on it,
## its handle on the side the blow came from.
static func fx_twin(p: Player, e: Enemy, dir: Vector2, index: int) -> void:
	if index >= 2:                       # (more of them on one heap and no single blow can be read)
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


## A whirlwind, taller than he is, whose foot stands on the floor whichever way it goes; it leans into it.
static func _draw_wave(pr: Projectile, acc: Color) -> void:
	var d := pr.vel.normalized()
	var k := pr.radius / 30.0 * minf(1.0, 0.45 + pr.age / 0.07)
	var gone := clampf((pr.travelled - pr.max_range + 60.0) / 60.0, 0.0, 1.0)
	k *= 1.0 - gone * 0.7
	Brush.put(pr, A_GALE, int(pr.age * 20.0) % 3, 0, Vector2(d.x * 10.0, -45.0 * k), Vector2.from_angle(d.x * 0.2), 58.0 * k, acc)


# --- 벼락: 번개 ---

## A bolt comes down on ground point `at` (first = the first of the cast).
static func fx_bolt(p: Player, at: Vector2, first: bool) -> void:
	var left := G.rng_fx.randf() < 0.5
	G.fx.play(A_BOLT, at, Vector2.LEFT if left else Vector2.RIGHT, 78.0 if first else 58.0, 0.2, {"col": p.job_accent(), "flip": left})
	G.fx.shake(0.4 if first else 0.2)
	if first:
		Feel.auto_frame(2, at)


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
	var c := at - d * 150.0                              # nearly straight: it does not bend back over him
	var acc := p.job_accent()
	var a0 := ang - 0.5 * s
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.36))
		var a1 := a0 + 1.05 * s * head
		var f := 0 if u < 0.36 else (1 if u < 0.54 else (2 if u < 0.8 else 3))
		Brush.arc(ci, A_SWEEP, f, 0, c, 164.0, a0, a1, 34.0, acc)
		if u < 0.54:                                    # the brush is at the head of it, and is lifted off when it is done
			var off := maxf(0.0, u - 0.36) * 90.0
			var tip := c + Vector2.from_angle(a1) * (164.0 + off)
			Brush.put(ci, A_BRUSH, 2 if u >= 0.36 else int(u / 0.12) % 2, 0, tip, Vector2.from_angle(a1 + PI * 0.5 * s), 36.0, acc, Brush.PLAIN, 1.0, s < 0.0), 0.24)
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
	Brush.shade(b, Vector2.ZERO, 11.0, 4.0, Pal.a(Pal.DARK, 0.14))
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

## A paper kite flies on a string behind him (figure space): one bow more on its tail for each that fell, so the tail
## says how many; the kite goes higher with them. The time runs out: the wind is gone and it comes down.
static func draw_frenzy(ci: CanvasItem, n: int, left: float, acc: Color) -> void:
	var up := clampf(left / 0.45, 0.0, 1.0)
	var hand := Vector2(-9.0, -66.0)
	var at := Vector2(-45.0 + 3.0 * sin(G.t * 2.3), lerpf(-74.0, -112.0 - 2.5 * n, up) + 4.0 * sin(G.t * 3.7))
	Brush.line(ci, A_TWINE, 0, 0, hand, at, 3.4, acc)
	for i in 6:                                         # the tail hangs, and the wind takes it back
		var v := i / 5.0
		_six[i] = at + Vector2(-(3.0 + 15.0 * up) * v * v + 4.0 * v * sin(G.t * 6.0 - v * 4.5), 17.0 + (9.0 + 9.5 * n) * v)
	Brush.lay(ci, A_KTAIL, int(G.t * 7.0) % 2, 0, _six, 5.5, acc)
	for i in n:
		var v := (i + 1.0) / (n + 0.4) * 5.0
		var k := mini(int(v), 4)
		Brush.put(ci, A_BOW, 1 + (i + int(G.t * 7.0)) % 2, 0, _six[k].lerp(_six[k + 1], v - k), Vector2.from_angle(0.35 * sin(G.t * 6.0 - i)), 9.5, acc)
	Brush.put(ci, A_KITE, 0 if up < 1.0 else int(G.t * 5.0) % 3, 0, at, Vector2.from_angle(-0.32 + 0.12 * sin(G.t * 3.1) + 0.5 * (1.0 - up)), 17.0, acc)


# --- 스킬 충전: 태엽 열쇠 ---

## A basic hit wound the skills back: the key in his back is turned once and clicks.
static func fx_charge_tick(p: Player, _n: int) -> void:
	if not budget(1):
		return
	var f := float(p.facing)
	G.fx.play(A_KEY, p.position + Vector2(-9.0 * f, -60.0), Vector2(f, 0.12 * f), 25.0, 0.24, {"col": p.job_accent(), "flip": f < 0.0, "follow": p, "under": true})


# --- 보호막: 비눗방울 (its skin is an outline: ink, whatever his job is; only the rags of the burst have his colour, inside their own ink) ---

## Small bubbles go up behind him while the big one closes round him.
static func fx_barrier_up(p: Player) -> void:
	G.fx.play(A_SUDS, p.position + Vector2(0.0, -56.0) * p.big, Vector2.RIGHT, 52.0 * p.big, 0.3, {"col": Pal.DARK, "follow": p, "under": true})


## The bubble bursts: its skin runs back from the hole and flies off in curled rags (the blow that follows is fx_nova).
static func fx_barrier_break(p: Player) -> void:
	G.fx.play(A_BUBPOP, p.position + Vector2(0.0, -55.0) * p.big, Vector2(p.facing, 0.0), 44.0 * p.big, 0.22, {"col": p.job_accent(), "flip": p.facing < 0, "follow": p})
	G.fx.shake(0.45)


## The bubble round the hero while the shield holds; worn down it trembles and gets smaller. Figure space, which
## turns with his `face`: the light on it stays on its side all the same.
static func draw_barrier(ci: CanvasItem, frac: float, age: float, face: float) -> void:
	var low := 1.0 - clampf(frac * 1.6, 0.0, 1.0)
	var r := 42.5 * (1.0 + 0.28 * maxf(0.0, 1.0 - age / 0.12)) * (1.0 - 0.07 * low)
	var c := Vector2(sin(G.t * 47.0) * 1.4 * low, -53.0 + sin(G.t * 2.6) * 1.2)
	Brush.put(ci, A_BUBBLE, int(G.t * (5.0 + 5.0 * low)) % 3, 0, c, Vector2(face, 0.0), r, Pal.DARK, Brush.PLAIN, 1.0, face < 0.0)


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


# ======== the second half: from here on every prism is a page of the brush book `prisms` (tools/fx/prisms_b.py) ========

static var B_BALL := Brush.art(&"prisms", &"b_ball")
static var B_HOP := Brush.art(&"prisms", &"b_hop")
static var B_BIRD := Brush.art(&"prisms", &"b_bird")
static var B_PECK := Brush.art(&"prisms", &"b_peck")
static var B_ROOT := Brush.art(&"prisms", &"b_root")
static var B_SPROUT := Brush.art(&"prisms", &"b_sprout")
static var B_TORN := Brush.art(&"prisms", &"b_torn")
static var B_BOWL := Brush.art(&"prisms", &"b_bowl")
static var B_GLOSS := Brush.art(&"prisms", &"b_gloss")
static var B_PIN := Brush.art(&"prisms", &"b_pin")
static var B_TOK := Brush.art(&"prisms", &"b_tok")
static var B_HAMMER := Brush.art(&"prisms", &"b_hammer")
static var B_THUMP := Brush.art(&"prisms", &"b_thump")
static var B_BAND := Brush.art(&"prisms", &"b_band")
static var B_FIST := Brush.art(&"prisms", &"b_fist")
static var B_LEGS := Brush.art(&"prisms", &"b_legs")
static var B_SOLE := Brush.art(&"prisms", &"b_sole")
static var B_STAR := Brush.art(&"prisms", &"b_star")
static var B_COMET := Brush.art(&"prisms", &"b_comet")
static var B_MEAT := Brush.art(&"prisms", &"b_meat")
static var B_STRAW := Brush.art(&"prisms", &"b_straw")
static var B_SIP := Brush.art(&"prisms", &"b_sip")
static var B_BILL := Brush.art(&"prisms", &"b_bill")
static var B_TALLY := Brush.art(&"prisms", &"b_tally")
static var B_PAID := Brush.art(&"prisms", &"b_paid")
static var B_SHIELD := Brush.art(&"prisms", &"b_shield")
static var B_STREAK := Brush.art(&"base", &"streak")


# --- 튕기는 평타: 공 ---

## A small rubber ball hops from `from` to `to` in `sec` seconds: flat when it leaves, long in the air, flat when
## it strikes, and the dashes of its way behind it.
static func fx_bounce(p: Player, from: Vector2, to: Vector2, sec: float) -> void:
	var acc := p.job_accent()
	var ctrl := (from + to) * 0.5 + Vector2(0.0, -34.0 - from.distance_to(to) * 0.14)
	var way := PackedVector2Array()
	way.resize(9)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var h := minf(1.0, u / 0.62)
		var t := clampf((u - 0.34) / 0.66, 0.0, 1.0)
		for i in 9:
			var v := lerpf(t, h, float(i) / 8.0)
			way[i] = from.lerp(ctrl, v).lerp(ctrl.lerp(to, v), v)
		Brush.lay(ci, B_HOP, 0 if u < 0.66 else 1, 0, way, 14.0, acc)
		if u < 0.09:
			Brush.put(ci, B_BALL, 2, 0, from, (ctrl - from).normalized(), 19.0, acc)
		elif h < 1.0:
			Brush.put(ci, B_BALL, int(u * 14.0) % 2, 0, way[8], (ctrl - from).lerp(to - ctrl, h).normalized(), 19.0, acc)
		elif u < 0.84:
			Brush.put(ci, B_BALL, 2, 0, to, (to - ctrl).normalized(), 19.0, acc), sec / 0.62)


# --- 작은 새: 새 ---

static func draw_bird(b: PrismsMore.Bird, acc: Color) -> void:
	Brush.shade(b, Vector2.ZERO, 10.0, 3.4, Pal.a(Pal.DARK, 0.13))
	var f := float(b.facing)
	var no := int(b.wing / (PI * 0.5)) % 4
	if b.diving:
		no = 4 + int(b.wing / (PI * 0.5)) % 2
	Brush.put(b, B_BIRD, no, 0, Vector2(0.0, -b.lift), Vector2(cos(b.tilt) * f, sin(b.tilt)), 25.0, acc, Brush.PLAIN, 1.0, b.facing < 0)


static func fx_peck(p: Player, e: Enemy, dir: Vector2) -> void:
	G.fx.play(B_PECK, e.chest() + Vector2(0, -8), dir, 25.0, 0.2, {"col": p.job_accent()})


# --- 뿌리내리기: 뿌리 ---

## `grown` roots (0 .. 5, the last one partly out) hump up round his feet; all of them out = two shoots (figure space).
static func draw_roots(ci: CanvasItem, grown: float, acc: Color) -> void:
	var n := mini(int(grown + 0.001), 5)
	# (they stay where they are when he turns round)
	var f := float((ci as Player).facing) if ci is Player else 1.0
	var pop := 0.0
	if n < 5:
		pop = maxf(0.0, 1.0 - (grown - n) / 0.22)
	var k := 33.0 * (1.0 if n > 0 else 0.5 + 0.5 * minf(1.0, grown / 0.4))
	Brush.stamp(ci, B_ROOT, n, 0, Vector2(0.0, 1.0), Vector2(k * f * (1.0 + 0.06 * pop), 0.0), Vector2(0.0, k * (1.0 + 0.3 * pop)), acc)
	if n >= 5:
		for i in 2:
			var no := int(G.t * 2.6 + i * 1.7) % 4
			Brush.stamp(ci, B_SPROUT, no if no < 3 else 1, 0, Vector2((49.0 if i == 0 else -51.0) * f, 5.0 + 5.0 * i), Vector2(21.0 if i == 0 else -18.0, 0.0), Vector2(0.0, 21.0 if i == 0 else 18.0), acc)


## The roots tear: their ends spring up and fall to bits.
static func fx_roots_off(p: Player) -> void:
	G.fx.play(B_TORN, p.position, Vector2.RIGHT, 32.0, 0.28, {"col": p.job_accent(), "under": true})


# --- 볼링: 볼링공 ---

static func draw_bowl(pr: Projectile, acc: Color) -> void:
	var d := pr.vel.normalized()
	var k := pr.radius / 32.0 * minf(1.0, 0.5 + pr.age / 0.08)
	k *= 1.0 - 0.75 * clampf((pr.travelled - pr.max_range + 34.0) / 34.0, 0.0, 1.0)
	var c := Vector2(0.0, -30.0 * k - 3.0 * absf(sin(pr.age * 13.0)))
	var back := minf(pr.travelled, 74.0)
	Brush.shade(pr, Vector2.ZERO, 26.0 * k, 7.0 * k, Pal.a(Pal.DARK, 0.16))
	if back > 8.0:
		Brush.line(pr, B_STREAK, 0, 0, c - d * (34.0 * k + back) + Vector2(0, -12), c - d * 26.0 * k + Vector2(0, -12), 13.0, Pal.DARK)
		Brush.line(pr, B_STREAK, 1, 0, c - d * (34.0 * k + back * 0.7) + Vector2(0, 9), c - d * 26.0 * k + Vector2(0, 9), 11.0, acc)
	# it rolls: every sixth of a turn is a drawing of its own; the light on it stays where the light is
	var turn := int(pr.travelled / (30.0 * k) / (TAU / 6.0)) % 6
	Brush.put(pr, B_BOWL, turn, 0, c, d, 28.5 * k, acc)
	Brush.stamp(pr, B_GLOSS, 0, 0, c + Vector2(-10.0, -12.0) * k, Vector2(27.0 * k, 0.0), Vector2(0.0, 27.0 * k), acc)


## Tock, and three pins fly off behind whom it rolled into.
static func fx_bowl_hit(p: Player, target: Actor, dir: Vector2) -> void:
	if not budget(3):
		return
	var acc := p.job_accent()
	G.fx.play(B_TOK, target.chest(), dir, 36.0, 0.13, {"col": acc})
	var at := target.position + Vector2(0.0, -18.0)
	var side := 1.0 if dir.x >= 0.0 else -1.0
	var lean := G.rng_fx.randf_range(-0.3, 0.3)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var out := Mx.ease(Mx.E.OUT_QUAD, u)
		for i in 3:
			var w := dir.rotated((i - 1) * 0.8 + lean) * (58.0 + 14.0 * ((i + 1) % 2)) * out
			var q := at + w + Vector2(0.0, -(150.0 + 40.0 * i) * u * (1.0 - u))
			var s := Vector2.from_angle((i - 1) * 0.5 + side * u * (5.0 + 1.6 * i)) * 15.5 * (1.0 - smoothstep(0.84, 1.0, u))
			Brush.stamp(ci, B_PIN, 1 if u < 0.7 else 0, 0, q, s, -s.orthogonal(), acc), 0.36)


# --- 큰 망치: 망치 ---

const HAMMER_AT := 0.24             # seconds from its first drawing to the blow (the rule waits as long)

## The mallet comes up beside ground point `at`, swings over and lands on it. `side` = the side it swings from.
static func fx_hammer(p: Player, at: Vector2, side: float, r: float) -> void:
	var acc := p.job_accent()
	var k := r / 78.0 * 0.86                            # (not as broad as the blow: he may stand right beside it)
	var life := 0.43
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var t := u * life
		var th: float
		var s := 0.5 * k
		var no := int(t * 14.0) % 2
		if t < 0.17:                                                         # up, and a little further back
			th = lerpf(-0.35, -0.75, Mx.ease(Mx.E.OUT_CUBIC, t / 0.17))
			s *= Mx.ease(Mx.E.OUT_BACK, minf(1.0, 0.3 + t / 0.1))
		elif t < HAMMER_AT:
			th = lerpf(-0.75, PI * 0.5, Mx.ease(Mx.E.IN_QUAD, (t - 0.17) / (HAMMER_AT - 0.17)))
			no = 2
		else:
			th = PI * 0.5 - 0.12 * sin(clampf((t - HAMMER_AT) / 0.1, 0.0, 1.0) * PI)
			no = 3 if t < HAMMER_AT + 0.09 else 0
			s *= 1.0 - 0.9 * Mx.ease(Mx.E.IN_CUBIC, clampf((t - 0.32) / 0.1, 0.0, 1.0))
		if s < 0.08 * k:
			return
		# (its page: the grip at the anchor, the head up, it strikes to +x)
		Brush.stamp(ci, B_HAMMER, no, 0, at + Vector2(side * 104.0 * k, -42.0 * k), Vector2(-side * cos(th), sin(th)) * s * 100.0, Vector2(side * sin(th), cos(th)) * s * 100.0, acc), life)


## The floor under it: swept bare to both sides, and what lay about hops.
static func fx_hammer_land(at: Vector2, r: float) -> void:
	G.fx.play(B_THUMP, at, Vector2.RIGHT, r * 0.94, 0.26, {"col": G.player.job_accent() if is_instance_valid(G.player) else Pal.MID, "ground": true})
	G.fx.shake(0.5)


# --- 시작이 반: 머리띠 ---

## A headband with two tails that fly behind while the time lasts, shorter towards its end (figure space, over the head).
static func draw_headband(ci: CanvasItem, j: Rig.Joints, left: float, speed: float, acc: Color) -> void:
	var up := j.head_ax
	var fwd := Vector2(-up.y, up.x)
	if fwd.x < 0.0:
		fwd = -fwd
	var no := int(G.t * 13.0) % 4
	if speed < 0.3:
		no = 4 + DART_STEP[int(G.t * 4.0) % 4]
	Brush.stamp(ci, B_BAND, no, 0, j.p[Rig.J_HEAD], fwd * j.head_r, -up * j.head_r * (0.8 + 0.2 * clampf(left / 2.0, 0.0, 1.0)), acc)


# --- 주먹세례: 주먹 ---

## Fists fly out all round the hero and are pulled back.
static func fx_fists(p: Player, r: float) -> void:
	var acc := p.job_accent()
	var turn := G.rng_fx.randf() * 0.6
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var c := p.position + Vector2(0, -40)
		for i in 8:
			var v := clampf((u - 0.12 * (i % 3)) / 0.76, 0.0, 1.0)
			if v <= 0.0 or v >= 1.0:
				continue
			var out := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, v / 0.35)) * (1.0 - 0.75 * maxf(0.0, (v - 0.6) / 0.4))
			var ang := turn + TAU * float(i) / 8.0 + 0.13 * sin(i * 2.7)
			var d := Vector2(cos(ang), sin(ang) * 0.9)
			var no := 0 if v < 0.2 else (2 if v < 0.42 else (1 if v < 0.66 else 3))
			Brush.put(ci, B_FIST, no, i % 2, c + d * lerpf(38.0, r - 14.0, out * (0.78 + 0.22 * sin(i * 1.9 + 1.0))), d.normalized(), 23.0 if i % 3 else 27.0, acc, Brush.PLAIN, 1.0, d.x < 0.0), 0.26)


# --- 도움닫기: 다리 ---

## The longer he has run the more legs he has: first three more than his own, then six (figure space, behind him).
static func draw_runup(ci: CanvasItem, k: float, speed: float) -> void:
	if k < 0.15 or speed < 0.3:
		return
	Brush.stamp(ci, B_LEGS, int(G.t * 15.0) % 3, 0 if k < 0.6 else 1, Vector2(-3.0, -44.0), Vector2(36.0 + 5.0 * k, 0.0), Vector2(0.0, 37.0), (ci as Player).job_accent() if ci is Player else Pal.MID)


## The run goes into the blow: the whole sole of his shoe, printed on whom he ran into; its tread flies on.
static func fx_runup_hit(p: Player, e: Enemy, dir: Vector2, k: float) -> void:
	G.fx.play(B_SOLE, e.chest() + dir * (10.0 + 15.0 * k), dir, 23.0 + 9.0 * k, 0.21, {"col": p.job_accent(), "under": k < 0.5})


# --- 별 다섯 개: 별 ---

const STAR_R := 12.0
const STAR_GAP := 23.0


## The stars collected so far are stuck up over the hero's head, cut out of gold paper, no two alike; the last one has just
## been pressed on, all five together laugh (player-local space).
static func draw_stars(ci: CanvasItem, n: int, age: float) -> void:
	for i in n:
		var y := -133.0 + (i - 2) * (i - 2) * 2.6 + (3.0 if i == 1 else 0.0)
		var f := 1
		if n >= 5:
			f = 2
			y += sin(G.t * 9.0 + i * 0.9) * 2.5
		elif i == n - 1 and age < 0.12:
			f = 0
		var lean := Vector2.from_angle((i - 2) * 0.16) * STAR_R
		Brush.stamp(ci, B_STAR, f, i, Vector2((i - 2) * STAR_GAP, y), lean, lean.orthogonal() * -1.0, Pal.GOLD)


## Five are together: they run into the hero, tails behind them, and the skill is back.
static func fx_stars_spent(p: Player) -> void:
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var to := p.position + Vector2(0, -56)
		var k := Mx.ease(Mx.E.IN_CUBIC, u)
		for i in 5:
			var from := p.position + Vector2((i - 2) * STAR_GAP, -133.0 + (i - 2) * (i - 2) * 2.6)
			var flies := k > 0.12
			Brush.put(ci, B_COMET if flies else B_STAR, i % 2 if flies else 2, 0 if flies else i, from.lerp(to, k), (to - from).normalized() if flies else Vector2.from_angle((i - 2) * 0.16), STAR_R * (1.0 - 0.35 * k), Pal.GOLD), 0.16)
	fx_overload_cast(p)


# --- 고기 한 점: 고기 ---

const MEAT_COL := Color("c3c5cb")        # grey: meat in the job's colour (blue, violet) reads as anything but meat
const BONE := 0.12                       # seconds the bone still flies when he has eaten it

## A drumstick jumps out of ground point `at` and flies to the hero, there after `sec` seconds: he takes one bite of
## it as it arrives, and the bone goes over his shoulder.
static func fx_meat(p: Player, at: Vector2, lane: int, sec: float) -> void:
	var from := at + Vector2(0, -34)
	var side := ((lane % 4) - 1.5) * 26.0
	var life := sec + BONE
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		var u := t * life / sec
		var mouth := p.position + Vector2(0, -60)
		if u >= 1.0:
			var v := (u - 1.0) * sec / BONE
			var away := -float(p.facing)
			Brush.put(ci, B_MEAT, 3, 0, mouth + Vector2(away * (14.0 + 44.0 * v), -30.0 * sin(v * 2.4)), Vector2.from_angle(away * v * 5.0), 16.0 * (1.0 - 0.5 * v * v), MEAT_COL)
			return
		var rise := minf(1.0, u / 0.5)
		var fly := Mx.ease(Mx.E.IN_QUAD, clampf((u - 0.5) / 0.5, 0.0, 1.0))
		var c := (from + Vector2(side * rise, -46.0 * sin(rise * PI * 0.62))).lerp(mouth, fly)
		var no := 2 if fly > 0.72 else int(t * life * 12.0) % 2
		Brush.put(ci, B_MEAT, no, 0, c, Vector2.from_angle(-0.6 + 0.5 * sin(u * 9.0 + lane)), 19.0 * minf(1.0, 0.4 + u * 6.0) * (1.0 - 0.35 * fly), MEAT_COL), life)


# --- 빨대: 빨대 ---

## A short bendy straw, striped like at the fair, is stuck into whom he struck; the stripes run up it, and three drops hop
## over to the hero's chest: grey when they fill his shield, his own colour when it is health. (It once reached from the
## enemy to his lips: a long pipe across his face.)
static func fx_straw(p: Player, from: Vector2, to_shield: bool) -> void:
	var fill := Pal.MID if to_shield else p.job_accent()
	var side := 1.0 if p.position.x >= from.x else -1.0
	var pts := PackedVector2Array()
	pts.resize(7)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if u < 0.72:
			# in with a stab, a little too deep, and up again; at the end it is pulled out
			var sink := lerpf(-34.0, 5.0, minf(1.0, u / 0.10)) if u < 0.10 else 5.0 * maxf(0.0, 1.0 - (u - 0.10) / 0.10)
			var away := maxf(0.0, (u - 0.58) / 0.14)
			var foot := from + Vector2(-5.0 * side, -8.0 + sink - 26.0 * away * away)
			var bend := foot + Vector2(-3.0 * side, -34.0)
			pts[0] = bend + Vector2(19.0 * side, -9.0)
			pts[1] = bend + Vector2(5.0 * side, -6.0)
			for i in 5:
				pts[i + 2] = bend.lerp(foot, float(i) / 4.0)
			Brush.lay(ci, B_STRAW, int(u * 11.0) % 3, 0, pts, 15.0 * (1.0 - 0.75 * away), fill)
		if u > 0.34:
			var a := from + Vector2(13.0 * side, -50.0)
			var to := p.position + Vector2(0.0, -46.0 - p.z)
			for i in 3:
				var v := (u - 0.34 - 0.09 * float(i)) / 0.46
				if v <= 0.0 or v >= 1.0:
					continue
				var hop := 30.0 * (1.0 + 0.25 * float(i % 2))
				var at := a.lerp(to, v * v * (3.0 - 2.0 * v)) + Vector2(0.0, -hop * sin(v * PI))
				var way := (to - a) * (6.0 * v * (1.0 - v) + 0.05) + Vector2(0.0, -hop * PI * cos(v * PI))
				Brush.put(ci, B_SIP, 1 if v > 0.86 else 0, i, at, way.normalized(), (15.0 - 2.6 * float(i)) * (1.0 - 0.3 * v), fill), 0.46)


# --- 외상: 영수증 ---

## What is still owed: a till receipt has stuck to his heel and is dragged along the floor behind him, longer for every five
## strokes on it (player-local space).
static func draw_tab(ci: CanvasItem, n: int) -> void:
	var p := ci as Player
	var full := mini((n + 4) / 5, 3)
	if full < 1 or p == null:
		return
	var acc := p.job_accent()
	var s := -float(p.facing)
	var run := clampf(p.vel.length() / 260.0, 0.0, 1.0)
	var l := 17.0 + 21.0 * full
	for i in 6:                                         # it flutters when he runs, and lies when he stands
		var v := i / 5.0
		_six[i] = Vector2(s * (7.0 + l * v), 1.0 - 9.0 * run * v + (2.5 + 4.5 * run) * v * sin(G.t * (3.0 + 15.0 * run) - v * 5.0))
	Brush.lay(ci, B_BILL, int(G.t * 10.0) % 2 if run > 0.2 else 0, 0, _six, 24.0, acc)
	for g in full:
		var v := (15.0 + 21.0 * g + 9.0) / l * 5.0
		var k := mini(int(v), 4)
		Brush.put(ci, B_TALLY, clampi(n - g * 5, 1, 5) - 1, g % 2, _six[k].lerp(_six[k + 1], minf(1.0, v - k)), Vector2.RIGHT, 25.0, acc)


## An enemy falls and part of the debt is paid: that piece is torn off with a tick on it and jumps away behind him.
static func fx_tab_off(p: Player) -> void:
	G.fx.play(B_PAID, p.position + Vector2(-46.0 * p.facing, -22.0), Vector2(p.facing, 0.0), 23.0, 0.26, {"col": p.job_accent(), "flip": p.facing < 0})


# --- 방패 세 개: 방패 ---

## The shields that are left, no two alike, hung on the hero's back (figure space, behind him).
static func draw_guards(ci: CanvasItem, n: int, acc: Color) -> void:
	for i in mini(n, 3):
		var o := Vector2(-31.0 - (5.0 if i == 1 else 0.0), -84.0 + 25.0 * i + sin(G.t * 3.0 + i) * 1.2)
		Brush.stamp(ci, B_SHIELD, 0, i, o, Vector2(13.6, 1.4), Vector2(-1.4, 13.6), acc)


## One of them takes the blow that came from `from`: it jumps in between, it is bent, it is in halves, it is gone.
static func fx_guard(p: Player, from: Vector2) -> void:
	var d := (from - p.position)
	d = d.normalized() if d.length_squared() > 1.0 else Vector2(p.facing, 0.0)
	var acc := p.job_accent()
	var which := clampi(int(p.vars.get(&"prism_guards_left", 0)), 0, 2)
	var f := 1.0 if d.x >= 0.0 else -1.0
	var ax := Vector2.from_angle(clampf(atan2(d.y, absf(d.x)), -0.9, 0.9) * 0.7)
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		var k := 29.0 * Mx.ease(Mx.E.OUT_BACK, minf(1.0, 0.5 + u / 0.16))
		var no := 0 if u < 0.1 else (1 if u < 0.5 else (2 if u < 0.78 else 3))
		var c := p.position + Vector2(0, -54) + d * (40.0 - (5.0 if no == 1 else 0.0)) + Vector2(0.0, 20.0 * maxf(0.0, u - 0.5))
		Brush.stamp(ci, B_SHIELD, no, which, c, Vector2(ax.x * f, ax.y) * k, Vector2(-ax.y * f, ax.x) * k, acc), 0.26)
	G.fx.shake(0.25)
