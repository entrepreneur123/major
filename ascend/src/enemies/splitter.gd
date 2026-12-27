extends Enemy
## 세쌍둥이 (S8) — the biggest common enemy: three brothers grown together, slow and at odds. Kill it and it
## bursts into three 막내 (mite.gd). Tests crowd control: where you kill it matters.
##
## Loop: creeps at the hero → hero within SWELL_RANGE: swells for SWELL_TIME (circle SLAM_R around
## ITSELF, super armor, still oozing forward slowly so a hero who stands still IS inside) → slams
## flat inside the circle → lies flat for FLAT_TIME (the punish window).
## Close and not its turn, it does not stand: it oozes on round the hero to a place of its own (from round
## 4 toward his back), a body in the way of his retreat.
## Death: throws up to MITES mites THROW_MIN–THROW_MAX px outward; they are airborne and cannot be
## hit for THROW_TIME. Never more than MITE_CAP mites alive in total (a splitter dying over the cap
## spawns fewer). A splitter removed by the director (die(null): stage skipped, boss killed) does
## not split.

const SWELL_RANGE := 90.0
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
			if d <= SWELL_RANGE and want_token():
				_tele = warn_circle(position, SLAM_R, SWELL_TIME, dmg, {"follow": self, "then": _slammed, "knock": SLAM_KNOCK})
				set_state(&"swell")
				_fx_swell()
			elif d > STOP_DIST + 30.0:
				walk_to(world.player.position, dt)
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
	_anim(dt)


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
# Three brothers in one body (tools/fx/foes/f_splitter.py) who have never once looked the same way:
#   creeping   each pulls his own way, so it sways; the tall one looks back and sulks, the little one worries about the sky,
#              the fat one grins at the hero
#   swell      for once they agree: puffed up, three mouths wide open and red, all three glaring at the hero
#   flat       one pancake, three tongues, all eyes shut - until they gather themselves up again

static var A_BODY := Brush.art(&"foes", &"splitter")
static var A_SWELL := Brush.art(&"foes", &"splitter_swell")
static var A_FLAT := Brush.art(&"foes", &"splitter_flat")
const UP_AGAIN := 0.68            # this share of FLAT_TIME it lies there as a pancake; then it gathers itself up
# their eyes (px on the drawing): x, y, gap, radius
static var EYES := PackedFloat32Array([-27.5, -49.0, 9.6, 4.4, 3.6, -26.5, 9.0, 4.0, 31.5, -33.0, 11.4, 5.2])
static var EYES_SWELL := PackedFloat32Array([-28.5, -48.0, 11.0, 5.0, 3.4, -34.0, 9.0, 4.2, 32.0, -38.5, 12.0, 5.4])
static var EYES_FLAT := PackedFloat32Array([-41.4, -16.0, 9.0, 4.0, 0.9, -13.4, 8.4, 3.6, 40.5, -15.2, 9.0, 4.0])

## Per-frame squash & stretch for the attack states (idle wobble is drawn in draw_body so hit pops
## stay visible).
func _anim(_dt: float) -> void:
	match state:
		&"swell":
			var f := clampf(st / SWELL_TIME, 0.0, 1.0)
			var shiver := sin(G.t * (18.0 + 30.0 * f)) * 0.04 * f
			squash = Vector2(1.0 + 0.22 * f + shiver, 1.0 + 0.34 * f - shiver)
		&"flat":
			# splat across the whole circle (the pancake is a drawing), then slowly gather itself up again
			var u := clampf(st / FLAT_TIME, 0.0, 1.0)
			if u < UP_AGAIN:
				squash = Kit.stretch(-0.28 * Kit.spring(st, 4.0, 8.0))
			else:
				var k := Mx.ease(Mx.E.OUT_QUAD, (u - UP_AGAIN) / (1.0 - UP_AGAIN))
				squash = Vector2(lerpf(1.42, 1.02, k), lerpf(0.52, 0.96, k))


## The swell starts: the gel pulls its mass in before the slam.
func _fx_swell() -> void:
	G.fx.ring(position, SLAM_R, 26.0, 0.3, Pal.MID, 3.0, 1.0)
	G.fx.dust(position, 3, 60.0)


## The strike frame: the body splats flat across the warned circle.
func _fx_slam(landed: bool) -> void:
	squash = Vector2(1.18, 0.72)      # the impact pose must already show on the (hit-stopped) strike frame
	G.fx.ring(position, 24.0, SLAM_R + 6.0, 0.2, Pal.DARK, 7.0, 1.0)
	G.fx.ink_burst(position + Vector2(0.0, -10.0), 8, Pal.ENEMY, 300.0, 6.0, 0.4)
	G.fx.dust(position, 8, 170.0)
	G.fx.splat(position, SLAM_R * 0.7, Pal.a(Pal.MID, 0.3), 2.5)
	if not landed:
		G.fx.shake(0.26)


## Death burst: the gel tears open and `n` mites fly out.
func _fx_split(n: int) -> void:
	G.fx.ink_burst(chest(), 12, Pal.ENEMY, 380.0, 8.0, 0.5)
	G.fx.ring(position, 20.0, 120.0, 0.24, Pal.DARK, 5.0)
	if n > 0:
		G.fx.shake(0.2)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var lean := Kit.recoil(self, 0.22)
	if live and state == &"flat" and st < FLAT_TIME * UP_AGAIN:
		Kit.pic(self, A_FLAT, 0, 0, Vector2.ZERO, Vector2.ONE, lean)
		for i in 3:
			_eyes(EYES_FLAT, i, Kit.Eye.BALL, Vector2.ZERO, Kit.SHUT if Kit.mood != Kit.OUCH else Kit.OUCH)
		return
	if live and state == &"swell":
		Kit.pic(self, A_SWELL, 0, 0, Vector2.ZERO, Vector2.ONE, lean, 0.0, Pal.DANGER)
		for i in 3:
			_eyes(EYES_SWELL, i, Kit.Eye.BALL, Kit.look, Kit.AUTO)
		return
	# each pulls his own way: it sways, and sags towards the one who is winning
	var tug := sin(Kit.t * 2.1 + _wob) + 0.6 * sin(Kit.t * 3.7 + _wob * 2.0)
	var wob := 0.045 * sin(G.t * 3.1 + _wob) if dying_t < 0.0 else 0.0
	Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), Vector2(tug * 1.4, 0.0), Vector2(1.0 + wob, 1.0 - wob), lean + tug * 0.05)
	# the tall one looks back (and only steals a glance), the little one at the sky, the fat one at the hero
	var glance := live and fposmod(Kit.t * 0.31 + Kit.phase, 1.0) > 0.84
	_eyes(EYES, 0, Kit.Eye.SLEEPY, Kit.look if glance else Vector2(-1.0, 0.1), Kit.AUTO)
	_eyes(EYES, 1, Kit.Eye.WIDE, Vector2(0.35, -0.9).rotated(0.5 * sin(Kit.t * 1.3 + _wob)), Kit.AUTO)
	_eyes(EYES, 2, Kit.Eye.BALL, Kit.look, Kit.AUTO)


## The eyes of brother `i`, looking along `dir`. (Kit.eyes_on has one look for a whole body: it is lent out and put back.)
func _eyes(tab: PackedFloat32Array, i: int, kind: int, dir: Vector2, m: int) -> void:
	var was := Kit.look
	Kit.look = dir
	Kit.eyes_on(self, tab[i * 4], tab[i * 4 + 1], tab[i * 4 + 2], tab[i * 4 + 3], kind, m)
	Kit.look = was


func draw_glow(ci: CanvasItem) -> void:
	if state == &"swell" and dying_t < 0.0:
		var f := clampf(st / SWELL_TIME, 0.0, 1.0)
		Ink.glow(ci, Vector2(0.0, -24.0), 60.0, Pal.a(Pal.DANGER, 0.45 * f))
