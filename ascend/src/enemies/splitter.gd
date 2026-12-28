extends Enemy
## 세쌍둥이 (S8) — the biggest common enemy: three brothers grown together, slow and at odds. Kill it and it
## bursts into three 막내 (mite.gd). Tests crowd control: where you kill it matters.
##
## Loop: creeps at the hero → hero within SWELL_RANGE: swells for SWELL_TIME (circle SLAM_R around
## ITSELF, super armor, still oozing forward slowly so a hero who stands still IS inside) → slams
## flat inside the circle → lies flat for FLAT_TIME (the punish window).
## Close and not its turn, it does not stand: it oozes on round the hero to a place of its own (from round
## 4 toward his back), a body in the way of his retreat. One who runs it does not follow, it oozes to where he has to come by
## (Enemy.way_in) and swells up in time for him (Enemy.mark).
## Death: throws up to MITES mites THROW_MIN–THROW_MAX px outward; they are airborne and cannot be
## hit for THROW_TIME. Never more than MITE_CAP mites alive in total (a splitter dying over the cap
## spawns fewer). A splitter removed by the director (die(null): stage skipped, boss killed) does
## not split.

const SWELL_RANGE := 78.0
const SWELL_TIME := 0.7
const SWELL_CREEP := 0.6         # speed multiplier while swelling
const SLAM_R := 70.0
const SLAM_KNOCK := 70.0
const FLAT_TIME := 0.9
const STOP_DIST := 44.0          # does not ooze closer than this
const MITE_KIND := &"mite"
const MITES := 3
const MITE_CAP := 12
const THROW_MIN := 70.0
const THROW_MAX := 110.0
const THROW_TIME := 0.35

var _tele: Telegraph = null
var _wob: float = 0.0


func setup() -> void:
	radius = 30.0
	body_h = 50.0
	poise = true
	body_col = Pal.ENEMY
	_wob = float(seed_id % 628) / 100.0


func think(dt: float) -> void:
	match state:
		&"idle":
			var d := dist_to_player()
			if position.distance_to(mark(wind_of(SWELL_TIME))) <= SWELL_RANGE and want_token():
				_tele = warn_circle(position, SLAM_R, SWELL_TIME, dmg, {"follow": self, "then": _slammed, "knock": SLAM_KNOCK})
				set_state(&"swell")
				_fx_swell()
			elif d > STOP_DIST + 30.0:
				walk_to(way_in(SLAM_R * 0.5), dt)
				intent = &"close"
			elif surround(dt, STOP_DIST + 12.0, 0.7, smart()) > 0.0:
				intent = &"flank"
		&"swell":
			if _tele == null or _tele.cancelled:
				# the warning was taken away (the hero died): stand down
				_tele = null
				release_token()
				set_state(&"idle")
			elif dist_to_player() > STOP_DIST:
				walk_to(world.player.position, dt, SWELL_CREEP)
		&"flat":
			if st >= FLAT_TIME:
				set_state(&"idle")


## The circle fired (hit or miss): the body is now flat on the ground.
func _slammed(landed: bool) -> void:
	_tele = null
	release_token()
	set_state(&"flat")
	Sfx.play(&"jump_land", 0.9, 0.65)
	_fx_slam(landed)


func on_flinch() -> void:
	_tele = null


func creep_speed() -> float:
	return move_speed() * SWELL_CREEP


func plan(c: Telegraph) -> bool:
	c.pos = position
	c.r = SLAM_R
	c.dur = SWELL_TIME * windup_mul()
	c.follow = self
	return true


func stun(sec: float) -> void:
	super.stun(sec)
	if state != &"swell":
		_tele = null


func on_death(h: Hit) -> void:
	if h == null:
		return
	var n := 0
	if EnemyDB.exists(MITE_KIND):
		var alive := 0
		for o: Enemy in world.enemies:
			if o.kind == MITE_KIND and not o.dead:
				alive += 1
		n = clampi(MITE_CAP - alive, 0, MITES)
	var base := G.rng.randf() * TAU
	for i in n:
		var ang := base + TAU * float(i) / float(MITES) + G.rng.randf_range(-0.3, 0.3)
		var to := position + Mx.dir(ang) * G.rng.randf_range(THROW_MIN, THROW_MAX)
		to = Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD + 6.0)
		var m := world.spawn_enemy(MITE_KIND, position)
		if m != null and m.has_method(&"launch"):
			m.call(&"launch", position, to, THROW_TIME)
	Sfx.play(&"enemy_leap", 0.7, 1.3)
	_fx_split(n)


# ======== LOOK ========
# Everything below is presentation. Figure space: origin at the feet, +x = facing, y down.
# Three brothers in one body (tools/fx/foes/f_splitter.py) who have never once wanted the same thing. No legs: what they are on they
# have to pull after them.
#   creeping   the fat one throws himself ahead and lands on his belly, then the other two are dragged up behind him: at every moment
#              one end of them lies still on the floor. One pull for every PULL px of it (up and down the page they heave the lot)
#   standing   one of them has an idea and tugs, the others look at him, he is hauled back; the tall one sulks, the little one jumps up to
#              see something, the fat one wants to get at the hero
#   turning    heads together, up in one heap, and down on the other side
#   swell      for once they agree: heads in, and then a gulp, and another, and another; three mouths wide open and red
#   flat       one pancake, three tongues. The fat one is up first, then the tall one, and the little one pops up last

static var A_BODY := Brush.art(&"foes", &"splitter")
static var A_CREEP := Brush.art(&"foes", &"splitter_creep")      # 0 the fat one has thrown himself ahead, 1 all in a heap
static var A_SWELL := Brush.art(&"foes", &"splitter_swell")
static var A_FLAT := Brush.art(&"foes", &"splitter_flat")
static var A_UP := Brush.art(&"foes", &"splitter_up")
const PULL := 36.0
const LIE := 0.6                 # this share of FLAT_TIME they lie there as a pancake ...
const HALF := 0.79               # ... and until here only the fat one is up
# how far the drawings go to the back and to the front, px: in a heap, as they stand, at full stretch
static var REACH := PackedFloat32Array([-35.0, 42.0, -39.0, 46.0, -42.0, 54.0])
# their eyes (px on the drawing): x, y, gap, radius
static var EYES := PackedFloat32Array([-27.5, -49.0, 9.6, 4.4, 3.6, -26.5, 9.0, 4.0, 31.5, -33.0, 11.4, 5.2])
static var EYES_REACH := PackedFloat32Array([-33.3, -47.2, 9.6, 4.4, 4.5, -22.4, 9.0, 4.0, 37.8, -29.6, 11.4, 5.2])
static var EYES_HEAP := PackedFloat32Array([-20.0, -50.6, 9.6, 4.4, 5.2, -32.6, 8.6, 4.0, 28.8, -34.8, 11.0, 5.2])
static var EYES_SWELL := PackedFloat32Array([-28.5, -48.0, 11.0, 5.0, 3.4, -34.0, 9.0, 4.2, 32.0, -38.5, 12.0, 5.4])
static var EYES_FLAT := PackedFloat32Array([-41.4, -16.0, 9.0, 4.0, 0.9, -13.4, 8.4, 3.6, 40.5, -15.2, 9.0, 4.0])
static var EYES_UP := PackedFloat32Array([-34.2, -17.8, 9.0, 4.0, 0.0, -15.6, 8.4, 3.6, 35.6, -24.0, 11.0, 4.8])
static var HEADS := PackedVector2Array([Vector2(-1.0, -0.35), Vector2(0.0, -0.2), Vector2(1.0, 0.1)])      # roughly where each of them is, for the others

var _seen: float = -1.0
var _ln: float = 0.0             # their heads, blown over by a blow (a lean on a spring)
var _lv: float = 0.0
var _hurt: bool = false


## The swell starts: the gel pulls its mass in before the slam.
func _fx_swell() -> void:
	G.fx.ring(position, SLAM_R, 26.0, 0.3, Pal.MID, 3.0, 1.0)
	G.fx.foe_dust(position, 3, 60.0)


## The strike frame: the body splats flat across the warned circle.
func _fx_slam(landed: bool) -> void:
	pop_squash(1.18, 0.72)            # the impact pose must already show on the (hit-stopped) strike frame
	G.fx.ring(position, 24.0, SLAM_R + 6.0, 0.2, Pal.ENEMY, 7.0, 1.0)
	G.fx.ink_burst(position + Vector2(0.0, -10.0), 8, Pal.ENEMY, 300.0, 6.0, 0.4)
	G.fx.foe_dust(position, 8, 170.0)
	G.fx.splat(position, SLAM_R * 0.7, Pal.a(Pal.MID, 0.3), 2.5)
	if not landed:
		G.fx.shake(0.26)


## Death burst: the gel tears open and `n` mites fly out.
func _fx_split(n: int) -> void:
	G.fx.ink_burst(chest(), 12, Pal.ENEMY, 380.0, 8.0, 0.5)
	G.fx.ring(position, 20.0, 120.0, 0.24, Pal.ENEMY, 5.0)
	if n > 0:
		G.fx.shake(0.2)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var dt := clampf(G.t - _seen, 0.0, 0.05)
	_seen = G.t
	if Kit.hurt and not _hurt and live:
		_lv += clampf(hurt_dir.x, -1.0, 1.0) * float(facing) * 3.4
	_hurt = Kit.hurt
	for i in 2:
		_lv += (_ln * -240.0 - _lv * 7.5) * dt * 0.5
		_ln = clampf(_ln + _lv * dt * 0.5, -0.3, 0.3)
	if live and stun_t > 0.0 and state != &"swell":
		_dizzy()
	elif live and state == &"swell":
		_swell()
	elif live and state == &"flat":
		_flat()
	else:
		_stand(live)


## 0 … 1 … 0 once in a pull, and how far they are along in it.
func _pull() -> float:
	var p := fposmod(mo.px / PULL, 1.0)
	return p if mo.dir.x * float(facing) >= 0.0 else 1.0 - p


## How far ahead of (+) or behind the spot they stand on they are, in px: they move by heaves, and lie still between two.
func _heave() -> float:
	var p := fposmod(mo.px / PULL, 1.0)
	return PULL * (smoothstep(0.05, 0.6, p) - p)


func _stand(live: bool) -> void:
	var go := smoothstep(0.1, 0.7, mo.gait) if live else 0.0
	var clock := Kit.t + _wob
	var act := Kit.breathe(0.02, 2.6)
	var base := Vector2.ZERO
	var lean := _ln
	var rot := 0.0
	var pose := 1                     # 0 in a heap, 1 as they stand, 2 stretched
	# an idea: one of them tugs
	var len := 2.5 + 0.9 * fposmod(Kit.phase, 1.0)
	var q := fposmod(clock, len)
	var one := (int(clock / len) * 7 + seed_id) % 3
	var k := 0.0
	if live and go < 1.0 and stagger_t <= 0.0:
		k = Mx.ease(Mx.E.OUT_BACK, (q - 0.4) / 0.2) * (1.0 - smoothstep(1.5, 1.62, q)) * (1.0 - go)
		var back := Kit.spring(q - 1.62, 2.5, 5.5) * (1.0 - go) if q > 1.62 else 0.0      # (and is hauled back)
		match one:
			0:
				lean += -0.12 * k - 0.05 * back
				base.x -= 9.0 * k
				rot -= 0.03 * k
				if k > 0.5:
					pose = 2
			1:
				act *= Kit.stretch(0.07 * k - 0.05 * back)
				if k > 0.5:
					pose = 0
			2:
				lean += 0.07 * k + 0.05 * back
				base.x += 4.0 * k
				if k > 0.5:
					pose = 2
	if go > 0.0:
		var side := go * absf(mo.dir.x)
		var p := _pull()
		var tri := 1.0 - absf(2.0 * p - 1.0)
		if side > 0.35:
			pose = 0 if tri < 0.33 else (1 if tri < 0.67 else 2)
		var s := lerpf(1.0, lerpf(0.94, 1.12, tri), side)
		# the end that lies on the floor stays where it is while the other one goes
		var edge := (-36.0 - 18.0 * tri - REACH[pose * 2] * s) if p < 0.5 else (36.0 + 18.0 * tri - REACH[pose * 2 + 1] * s)
		base.x += edge * side
		act *= Vector2(s, 1.0 + (1.0 - s) * 0.7)
		rot -= 0.05 * sin(p * TAU) * side
		lean += 0.085 * sin(p * TAU - 0.5) * side
		# up and down the page: all of them in one heave, long and then flat
		var tall := go * absf(mo.dir.y)
		base.y += _heave() * mo.dir.y * 0.75 * tall
		act *= Kit.stretch(0.13 * sin((fposmod(mo.px / PULL, 1.0) - 0.04) * TAU) * tall * tall)
	# turning round: heads together, up they rear in one heap, and down on the other side (three heads are never as thin as a sheet)
	var fw := absf(face_w())
	if live and fw < 0.99:
		var up := 1.0 - fw
		pose = 0
		act.x *= maxf(0.7 / fw, 1.0)
		act.y *= 1.0 + 0.16 * up
		base.x *= fw
		lean -= 0.1 * up
		Kit.free = true
	var tab := EYES
	if pose == 1:
		Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), base, act, lean, rot)
	else:
		Kit.pic(self, A_CREEP, 1 if pose == 0 else 0, 0, base, act, lean, rot)
		tab = EYES_HEAP if pose == 0 else EYES_REACH
	Kit.free = false
	var shut := Kit.SHUT if live and fw < 0.6 and Kit.mood != Kit.OUCH else Kit.AUTO      # (they blink on the way round)
	# the tall one looks back (and only steals a glance), the little one at the sky, the fat one at the hero; and when one of them
	# is about to do something, the other two have seen it coming
	var glance := live and fposmod(Kit.t * 0.31 + Kit.phase, 1.0) > 0.84
	var stare := live and go < 0.4 and q > 0.2 and q < 1.75
	_eyes(tab, 0, Kit.Eye.SLEEPY, HEADS[one] - HEADS[0] if stare and one != 0 else (Kit.look if glance else Vector2(-1.0, 0.1)), shut)
	_eyes(tab, 1, Kit.Eye.BALL, HEADS[one] - HEADS[1] if stare and one != 1 else Vector2(0.35, -0.9).rotated(0.5 * sin(Kit.t * 1.3 + _wob)), shut)
	_eyes(tab, 2, Kit.Eye.BALL, (HEADS[one] - HEADS[2]) * 0.8 if stare and one != 2 else Kit.look, shut)


## Heads in; and then they fill up, gulp by gulp, until there is no more room, and rise to come down.
func _swell() -> void:
	var f := clampf(st / wind_of(SWELL_TIME), 0.0, 1.0)
	# (they are still being pulled along while they do it)
	var base := Vector2(mo.dir.x * float(facing), mo.dir.y) * (_heave() * 0.55 * smoothstep(0.1, 0.6, mo.gait))
	var lean := _ln
	if f < 0.2:
		var u := f / 0.2
		Kit.pic(self, A_CREEP, 1, 0, base, Kit.crouch(u, 0.24), lean)
		for i in 3:
			_eyes(EYES_HEAP, i, Kit.Eye.BALL, Kit.look, Kit.AUTO)
		return
	var g := (f - 0.2) / 0.8 * 3.0
	var n := minf(floorf(g), 2.0)
	var k := (n + Mx.ease(Mx.E.OUT_BACK, (g - n) * 1.5)) / 3.0
	var full := smoothstep(0.55, 1.0, f)
	var tremble := sin(st * 78.0) * 0.022 * full
	var rise := smoothstep(0.88, 1.0, f)
	lean += 0.05 * (1.0 - clampf((g - n) * 2.0, 0.0, 1.0)) * (1.0 if int(n) % 2 == 0 else -1.0)
	base.y -= 6.0 * rise
	base.x += tremble * 40.0
	Kit.pic(self, A_SWELL, 0, 0, base, Vector2(0.92 + 0.3 * k + tremble - 0.05 * rise, 0.86 + 0.44 * k - tremble + 0.1 * rise), lean, 0.0, Pal.DANGER)
	for i in 3:
		_eyes(EYES_SWELL, i, Kit.Eye.BALL, Kit.look, Kit.AUTO)


## Splat. Then up again, one brother after the other.
func _flat() -> void:
	var u := clampf(st / FLAT_TIME, 0.0, 1.0)
	var shut := Kit.SHUT if Kit.mood != Kit.OUCH else Kit.OUCH
	if u < LIE:
		# (wider than it can be, back, and once more; somebody tries whether it still hurts)
		var twitch := maxf(0.0, sin(clampf((u - 0.4) / 0.16, 0.0, 1.0) * PI))
		Kit.pic(self, A_FLAT, 0, 0, Vector2.ZERO, Kit.stretch(-0.09 * Kit.spring(st, 3.4, 6.0) + 0.1 * twitch), _ln)
		for i in 3:
			_eyes(EYES_FLAT, i, Kit.Eye.BALL, Vector2.ZERO, shut)
	elif u < HALF:
		var t := st - LIE * FLAT_TIME
		Kit.pic(self, A_UP, 0, 0, Vector2.ZERO, Kit.stretch(-0.2 * Kit.spring(t, 3.6, 9.0)), _ln - 0.06 * Kit.spring(t, 3.0, 8.0))
		_eyes(EYES_UP, 0, Kit.Eye.BALL, Vector2.ZERO, shut)
		_eyes(EYES_UP, 1, Kit.Eye.BALL, Vector2.ZERO, shut)
		_eyes(EYES_UP, 2, Kit.Eye.SLEEPY, Kit.look, Kit.AUTO)
	else:
		var t := st - HALF * FLAT_TIME
		var last := u > 0.9
		Kit.pic(self, A_CREEP if last else A_BODY, 1 if last else 0, 0, Vector2.ZERO, Kit.stretch(-0.2 * Kit.spring(t, 3.2, 8.0)), _ln + 0.07 * Kit.spring(t, 2.6, 7.0))
		var tab := EYES_HEAP if last else EYES
		_eyes(tab, 0, Kit.Eye.SLEEPY, Vector2(-1.0, 0.1), Kit.AUTO)
		_eyes(tab, 1, Kit.Eye.BALL, Vector2(0.3, -0.9), Kit.AUTO if last else shut)
		_eyes(tab, 2, Kit.Eye.BALL, Kit.look, Kit.AUTO)


## Stunned: each of them sinks a different way, and there is only one body to do it with.
func _dizzy() -> void:
	var a := Kit.t * 3.4 + _wob
	Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), Vector2(3.0 * sin(a), 0.0), Kit.crouch(1.0, 0.17) * Kit.stretch(0.03 * sin(a * 2.0)), _ln + 0.13 * sin(a), 0.03 * cos(a))
	for i in 3:
		_eyes(EYES, i, Kit.Eye.BALL, Vector2.ZERO, Kit.AUTO)


## The eyes of brother `i`, looking along `dir`. (Kit.eyes_on has one look for a whole body: it is lent out and put back.)
func _eyes(tab: PackedFloat32Array, i: int, kind: int, dir: Vector2, m: int) -> void:
	var was := Kit.look
	Kit.look = dir
	Kit.eyes_on(self, tab[i * 4], tab[i * 4 + 1], tab[i * 4 + 2], tab[i * 4 + 3], kind, m)
	Kit.look = was


func draw_glow(ci: CanvasItem) -> void:
	if state == &"swell" and dying_t < 0.0:
		var f := clampf(st / wind_of(SWELL_TIME), 0.0, 1.0)
		Ink.glow(ci, Vector2(0.0, -24.0), 60.0, Pal.a(Pal.DANGER, 0.45 * f))


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = []
const KEPT_T: Array[StringName] = []          # moments
const KEPT_P: Array[StringName] = []          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
