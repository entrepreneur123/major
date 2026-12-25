extends Enemy
## 분열체 (S8) — the biggest common enemy: a slow gel that visibly holds three cores. Kill it and it
## bursts into three 분열 조각 (mite.gd). Tests crowd control: where you kill it matters.
##
## Loop: creeps at the hero → hero within SWELL_RANGE: swells for SWELL_TIME (circle SLAM_R around
## ITSELF, super armor, still oozing forward slowly so a hero who stands still IS inside) → slams
## flat inside the circle → lies flat for FLAT_TIME (the punish window).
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
			elif d > STOP_DIST:
				walk_to(world.player.position, dt)
			else:
				separate(dt)
				face_player()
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

## Per-frame squash & stretch for the attack states (idle wobble is drawn in draw_body so hit pops
## stay visible).
func _anim(_dt: float) -> void:
	match state:
		&"swell":
			var f := clampf(st / SWELL_TIME, 0.0, 1.0)
			var shiver := sin(G.t * (18.0 + 30.0 * f)) * 0.04 * f
			squash = Vector2(1.0 + 0.22 * f + shiver, 1.0 + 0.34 * f - shiver)
		&"flat":
			# splat across the whole circle, then slowly gather itself up again
			var u := Mx.ease(Mx.E.IN_QUAD, clampf(st / FLAT_TIME, 0.0, 1.0))
			squash = Vector2(lerpf(1.95, 1.15, u), lerpf(0.3, 0.85, u))


## The swell starts: the gel pulls its mass in before the slam.
func _fx_swell() -> void:
	G.fx.ring(position, SLAM_R, 26.0, 0.3, Pal.a(Pal.DARK, 0.6), 3.0, 1.0)
	G.fx.dust(position, 3, 60.0)


## The strike frame: the body splats flat across the warned circle.
func _fx_slam(landed: bool) -> void:
	squash = Vector2(1.95, 0.3)       # the impact pose must already show on the (hit-stopped) strike frame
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
	var c := tint()
	var live := dying_t < 0.0
	var wob := sin(G.t * 3.1 + _wob) * 2.5 if state != &"flat" else 0.0
	var w := 37.0 + wob
	var h := 50.0 - wob
	_dome(Vector2.ZERO, w, h, c)
	if not live:
		return
	# translucent-looking inner jelly so the cores read as held INSIDE the body
	_dome(Vector2(0.0, -3.0), w - 7.0, h - 9.0, Pal.ENEMY_B)
	# three cores: the mites it will burst into. They glow hot while it swells.
	var hot := state == &"swell"
	var spin := G.t * (1.1 if not hot else 5.0) + _wob
	for i in 3:
		var a := spin + TAU * float(i) / 3.0
		var p := Vector2(cos(a) * 15.0, -21.0 + sin(a) * 9.0)
		Ink.disc(self, p, 7.5, Pal.DARK)
		Ink.disc(self, p, 5.5, Pal.DANGER if hot else Pal.LIGHT)
		Ink.disc(self, p + Vector2(1.5, 0.5), 2.2, Pal.DARK)


## Half ellipse sitting on y = base.y (triangle fan + antialiased rim).
func _dome(base: Vector2, w: float, h: float, col: Color) -> void:
	var prev := base + Vector2(-w, 0.0)
	for i in range(1, 15):
		var a := PI + PI * float(i) / 14.0
		var q := base + Vector2(cos(a) * w, sin(a) * h)
		Ink.tri(self, base, prev, q, col)
		Ink.seg(self, prev, q, 3.0, col)
		prev = q
	Ink.stroke(self, base + Vector2(-w, 0.0), base + Vector2(w, 0.0), 6.0, col)


func draw_glow(ci: CanvasItem) -> void:
	if state == &"swell" and dying_t < 0.0:
		var f := clampf(st / SWELL_TIME, 0.0, 1.0)
		Ink.glow(ci, Vector2(0.0, -24.0), 60.0, Pal.a(Pal.DANGER, 0.45 * f))
