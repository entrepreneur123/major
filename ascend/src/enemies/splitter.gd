extends Enemy
## 분열체 (S8) — the biggest common enemy: a slow gel that visibly holds three cores. Kill it and it
## bursts into three 분열 조각 (mite.gd). Tests crowd control: where you kill it matters.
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
# Line art from the Kit: a big heap of gel in three lobes — it is already coming apart — with the
# three cores it will burst into drifting inside.

## The outline: three lumps and the two notches between them.
static var BODY: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(1.0, -0.3), Vector2(0.92, -0.06), Vector2(0.5, 0.0), Vector2(-0.5, 0.0), Vector2(-0.94, -0.06),
	Vector2(-1.0, -0.32), Vector2(-0.86, -0.6), Vector2(-0.6, -0.66), Vector2(-0.5, -0.88), Vector2(-0.1, -1.0),
	Vector2(0.3, -0.9), Vector2(0.44, -0.68), Vector2(0.74, -0.66), Vector2(0.96, -0.5),
]), 30)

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
	Kit.begin(self)
	var live := dying_t < 0.0
	var acting := live and not preview
	var hot := acting and state == &"swell"
	var flat := acting and state == &"flat"
	var wob := sin(G.t * 3.1 + _wob) * 2.5 if not flat else 0.0
	var lean := Kit.recoil(self, 0.22)
	# one big outlined heap of gel
	Kit.blob(self, BODY, Vector2.ZERO, 37.0 + wob, 50.0 - wob, Vector2.ONE, lean, lean * 10.0)
	if not live:
		return
	# the seams it will tear along: a short crease running in from each notch
	Kit.tick(self, Kit.at(-0.6, -0.66), Kit.at(-0.56, -0.56), Kit.at(-0.66, -0.46))
	Kit.tick(self, Kit.at(0.44, -0.68), Kit.at(0.46, -0.58), Kit.at(0.6, -0.5))
	# three cores drifting round inside it: the mites it will burst into. They are placed in the
	# dome's own coords, so they squash with it. While it swells they race and turn red (the tell).
	var spin := G.t * 1.1 + _wob + (2.4 * st * st / SWELL_TIME if hot else 0.0)
	var core := 7.5 * minf(1.0, Kit.sq.y * 1.25)
	if hot:
		Kit.paint(Pal.DANGER, Pal.LIGHT)
	for i in 3:
		var a := spin + TAU * float(i) / 3.0
		var p := Kit.at(cos(a) * 0.4, -0.43 + sin(a) * 0.17)
		if flat:
			# knocked flat: three shut eyes until it gathers itself up
			Ink.stroke(self, p + Vector2(-4.0, 0.0), p + Vector2(4.0, 0.0), 2.6, Kit.mark)
		else:
			Ink.disc(self, p, core, Kit.line)
			Ink.disc(self, p, core - 2.6, Kit.fill if hot else Kit.shade)
			Kit.dot(self, p + Kit.look * 1.4 + Vector2(0.6, 0.0), core * 0.3)
	Kit.paint()


func draw_glow(ci: CanvasItem) -> void:
	if state == &"swell" and dying_t < 0.0:
		var f := clampf(st / SWELL_TIME, 0.0, 1.0)
		Ink.glow(ci, Vector2(0.0, -24.0), 60.0, Pal.a(Pal.DANGER, 0.45 * f))
