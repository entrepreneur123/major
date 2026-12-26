extends Enemy
## 자폭병 (bomber) — a running bomb. Skill tested: kill priority and kiting; its blast also hurts
## every other enemy, so a clever player walks it into its friends.
## Loop: run at the hero (180 px/s) → at ≤ 70 px (and with an attack token) plant itself and light
## the fuse: 0.9 s, circle r 85 that follows the bomb, the blink and the beeps accelerate → blast:
## the hero takes its damage, every other enemy inside takes 45 × the stage HP multiplier, and the
## bomber is gone.
## Counter-play: killed during the fuse = dud (no blast at all). A lit fuse cannot be flinched or
## stunned away (`poise`), but hits still SHOVE the bomb — fuse burning, circle and all — so it can
## be knocked out of reach or into a pack. Before it lights it is fragile and flinches like fodder.
## It comes from the side the hero is NOT looking at: it runs a bow round to his back (FLANK px wide,
## x Enemy.smart()) and goes straight in from there; close and not its turn, it keeps to his back
## (Enemy.surround) instead of orbiting.

const LIGHT_RANGE := 70.0
const FUSE_TIME := 0.9
const BLAST_R := 85.0
const ENEMY_DMG := 45.0        # stage-1 damage to other enemies (× h_scale)
const PLAYER_KNOCK := 140.0
const ENEMY_KNOCK := 120.0
const ORBIT := 58.0            # how close it keeps (at his back) while it waits its turn
const FLANK := 120.0           # the bow it runs round to his back is this wide (x smart())
const FLANK_FROM := 130.0      # nearer than this it goes straight in

var _tele: Telegraph = null
var _beep_t: float = 0.0
var _moving: bool = false


func setup() -> void:
	poise = true
	radius = 18.0
	body_h = 48.0
	_look_init()


func think(dt: float) -> void:
	_moving = false
	match state:
		&"idle":
			_think_idle(dt)
		&"fuse":
			if _tele == null or _tele.cancelled:
				# the warning was taken away (hero died, stage ended): the fuse goes out
				_tele = null
				release_token()
				set_state(&"idle")
				return
			_beep_t -= dt
			if _beep_t <= 0.0:
				var f := _tele.frac()
				_beep_t = lerpf(0.22, 0.07, f)
				Sfx.play(&"bomber_beep", 0.6, 1.0 + 0.5 * f)


func _think_idle(dt: float) -> void:
	var pl := world.player
	var d := dist_to_player()
	if d <= LIGHT_RANGE and not pl.dead and want_token():
		_light()
		return
	_moving = true
	var k := smart()
	if d > LIGHT_RANGE + 20.0:
		var goal := pl.position
		intent = &"close"
		if k > 0.0 and d > FLANK_FROM and not behind_hero():
			# in his sight: run the bow round to his back
			var up := signf(position.y - pl.position.y)
			if up == 0.0:
				up = 1.0 if seed_id % 2 == 0 else -1.0
			goal = Mx.clamp_to_rect(pl.position + Vector2(-float(pl.facing) * 70.0, up * FLANK) * k, Cfg.ARENA, Cfg.ARENA_PAD)
			intent = &"flank"
		walk_to(goal, dt)
	else:
		# close enough but not its turn: stay at his back, a step inside lighting range
		_moving = surround(dt, ORBIT, 0.8, 1.0 if k > 0.0 else 0.0) > 0.0
		if _moving:
			intent = &"flank"


func _light() -> void:
	var keep := armor_until
	_tele = warn_circle(position, BLAST_R, FUSE_TIME, dmg, {"follow": self, "heavy": true, "knock": PLAYER_KNOCK, "then": _blast})
	# No super armor for this wind-up: armor would also cancel knockback, and a lit bomb must stay
	# shovable. flinch() / stun() below keep the fuse burning instead.
	armor_until = keep
	_beep_t = 0.0
	set_state(&"fuse")
	Sfx.play(&"fuse", 0.8)
	_fx_light()


func plan(c: Telegraph) -> bool:
	c.pos = position
	c.r = BLAST_R
	c.dur = FUSE_TIME * windup_mul()
	c.follow = self
	return true


## The fuse ran out (the warning circle already dealt with the hero): everything else inside
## the circle is caught too, and the bomber is spent.
func _blast(landed: bool) -> void:
	_tele = null
	if dead:
		return
	var c := position
	set_state(&"boom")
	var amount := ENEMY_DMG * h_scale
	for e in world.enemies_in_circle(c, BLAST_R):
		if e == self or e.dead:
			continue
		var h := Hit.make(&"proc", 0.0, &"blast")
		h.amount = amount * e.vuln_mul()
		h.origin = c
		h.knock = ENEMY_KNOCK
		h.can_crit = false
		h.explosion = true
		h.melee = false
		h.tag = &"bomber_blast"
		h.target = e
		e.modify_hit(h)
		e.apply_hit(h)
		h.killed = e.dead
		if h.killed:
			world.player.kills += 1          # luring a bomb into a pack is the player's kill
		_fx_blast_hit(e, h)
	Sfx.play(&"explosion_s", 0.9)
	_fx_blast(c, landed)
	release_token()
	die(null)


## A lit fuse cannot be flinched away — but unlike an armored wind-up the hit still moves the bomb.
func flinch(dur: float = FLINCH_TIME) -> void:
	if state == &"fuse":
		return
	super.flinch(dur)


## Stunning the carrier does not put the fuse out: it just stops beeping.
func stun(sec: float) -> void:
	if state == &"fuse":
		if sec > 0.0:
			stun_t = maxf(stun_t, sec)
		return
	super.stun(sec)


func on_flinch() -> void:
	_tele = null
	_moving = false


func on_death(_h: Hit) -> void:
	if state == &"fuse":
		# killed with the fuse burning: a dud
		_tele = null
		_fx_dud()


# ======== LOOK ========
# Line art from the Kit: a heavy round shell on two quick little legs with a fuse on top. Small,
# fast, bouncy. While the fuse burns it swells and blinks solid red, faster and faster.

## The outline: a cast shell — not a compass circle: it sits a little flat and carries its weight low
## at the front.
static var SHELL: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(1.0, -0.46), Vector2(0.9, -0.18), Vector2(0.5, -0.02), Vector2(-0.4, 0.0), Vector2(-0.86, -0.14),
	Vector2(-1.0, -0.48), Vector2(-0.84, -0.8), Vector2(-0.42, -0.98), Vector2(0.1, -1.0), Vector2(0.6, -0.9),
	Vector2(0.9, -0.72),
]))


func _look_init() -> void:
	body_col = Pal.ENEMY


## 0..1 blink of the lit shell; the rate climbs from 5 Hz to 16 Hz over the fuse (integrated).
func _blink() -> float:
	if state != &"fuse" or _tele == null:
		return 0.0
	var u := _tele.t
	var cycles := 5.0 * u + 11.0 * u * u / (2.0 * maxf(_tele.dur, 0.01))
	return 1.0 if fmod(cycles, 1.0) < 0.5 else 0.0


func draw_body() -> void:
	if state == &"boom":
		return                                    # nothing left: the blast effect is the body now
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var lit := live and state == &"fuse" and _tele != null
	var f := _tele.frac() if lit else 0.0
	var swing := sin(G.t * 22.0 + float(seed_id % 7)) if _moving and live else 0.0
	var hop := absf(swing) * 4.0
	var r := 20.0 * (1.0 + 0.16 * f)
	var shake := sin(G.t * 70.0) * 1.5 * f
	var under := 7.0 + hop
	# stub legs
	Kit.leg(self, Vector2(-8.0 + shake, -under - 5.0), Vector2(-9.0 + swing * 6.0, 0.0), 4.0, 1.0)
	Kit.leg(self, Vector2(8.0 + shake, -under - 5.0), Vector2(9.0 - swing * 6.0, 0.0), 4.0, 1.0)
	# the shell: a round outline that swells and blinks solid red, faster and faster, while the fuse burns
	if lit and _blink() > 0.5:
		Kit.paint(Pal.DANGER, Pal.LIGHT)
	var act := Kit.breathe(0.03, 4.0)
	if _moving and live:
		act *= Kit.stretch(0.08 * absf(swing) - 0.04)
	Kit.blob(self, SHELL, Vector2(shake, -under), r, r * 2.0, act, Kit.recoil(self, 0.25) + (0.08 if _moving and live else 0.0))
	# the shine of cast iron on its back
	Kit.tick(self, Kit.at(-0.36, -0.84), Kit.at(-0.66, -0.72), Kit.at(-0.72, -0.5))
	Kit.eyes(self, 0.36, -0.54, 0.42, 2.8)
	Kit.paint()
	# cap + fuse (it burns down); the spark is the only other red on it
	var cap := Kit.at(-0.12, -1.0) + Vector2(0.0, 1.0)
	Kit.stroke(self, cap + Vector2(-4.5, 0.4), cap + Vector2(4.5, -0.4), 6.4)
	var tip := cap + Vector2(-5.0, -15.0 * (1.0 - 0.7 * f))
	Kit.curve(self, cap, cap + Vector2(3.0, -9.0 * (1.0 - 0.7 * f)), tip, 3.0)
	if lit:
		Ink.disc(self, tip, 3.6 + 2.4 * absf(sin(G.t * 40.0)), Kit.line if Kit.solid else Pal.DANGER)


func draw_glow(ci: CanvasItem) -> void:
	if state != &"fuse" or _tele == null or dying_t >= 0.0:
		return
	var f := _tele.frac()
	Ink.glow(ci, Vector2(0.0, -(27.0 + z) * draw_scale), (34.0 + 30.0 * f) * draw_scale, Pal.a(Pal.DANGER, 0.25 + 0.5 * _blink()))


## The fuse catches.
func _fx_light() -> void:
	pop_squash(1.25, 0.8)
	G.fx.sparks(position + Vector2(0.0, -body_h * draw_scale), Vector2.UP, 5, Pal.DANGER, 260.0, 0.9, 0.22, 3.0)
	G.fx.ring(position, 10.0, 44.0, 0.16, Pal.DANGER, 3.0)


## The blast itself (the hero's own hurt feel comes from the hit).
func _fx_blast(c: Vector2, landed: bool) -> void:
	G.fx.explosion(c, BLAST_R, false)
	G.fx.ring(c, BLAST_R * 0.5, BLAST_R, 0.16, Pal.DANGER, 7.0, 1.0)
	G.fx.sparks(c + Vector2(0.0, -20.0), Vector2.ZERO, 10, Pal.DANGER, 560.0, 3.2, 0.3, 3.5)
	G.fx.shake(0.2)
	G.fx.zoom_punch(0.03)
	if landed:
		G.fx.flash(Pal.LIGHT, 0.3, 0.08)


## Another enemy was caught in the blast.
func _fx_blast_hit(e: Enemy, h: Hit) -> void:
	var at := e.chest()
	var dir := (e.position - h.origin).normalized()
	G.fx.sparks(at, dir, 6, Pal.DARK, 460.0, 0.7, 0.22, 3.0)
	G.fx.number(at + Vector2(0.0, -24.0), h.amount, false, Pal.DARK, 26)


## Killed with the fuse burning: it fizzles out.
func _fx_dud() -> void:
	var top := position + Vector2(0.0, -body_h * draw_scale)
	G.fx.text(top + Vector2(0.0, -16.0), "불발", Pal.DARK, 22)
	G.fx.dust(top, 5, 50.0)
