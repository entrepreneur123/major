extends Enemy
## 조마조마 (bomber) — a running bomb, and scared to death of its own fuse. Skill tested: kill priority and kiting; its blast also hurts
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
			world.player.kills += 1          # luring a bomb into a pack is the player's kill, for the cards that count them too
			world.player.emit2(&"kill", h, e)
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
# A bomb who cannot bear being one (tools/fx/foes/f_bomber.py): black iron, two thin legs, eyes like saucers.
#   waiting  bites its nails, knees knocking, and keeps glancing up at its own fuse; it sweats
#   running  arms in the air
#   fuse     hands over its ears, first staring up at the spark, then with its eyes screwed shut; it swells and blinks red, faster
#            and faster
# Struck, the iron rings white for a moment: a black body would swallow the flash of a hit.

static var A_BODY := Brush.art(&"foes", &"bomber")          # 0 iron, 1 in one tone (red while it burns, white when struck)
static var A_LIP := Brush.art(&"foes", &"bomber_lip")
static var A_HAND := Brush.art(&"foes", &"bomber_hand")
static var A_SWEAT := Brush.art(&"foes", &"bomber_sweat")
const EYE_R := 5.6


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
	var run := _moving and live
	var swing := sin(G.t * 22.0 + float(seed_id % 7)) if run else 0.0
	var shiver := sin(Kit.t * 38.0 + Kit.phase)
	var shake := sin(G.t * 70.0) * 1.8 * f if lit else 0.35 * shiver
	var at := Vector2(shake, -absf(swing) * 4.0)
	# two thin legs: they run, or their knees knock
	var knock := 0.0 if run else 1.0 + shiver
	Kit.leg(self, at + Vector2(-7.0, -14.0), Vector2(-8.0 + swing * 7.0, -maxf(0.0, -swing) * 3.0), 4.0, 1.0 + knock)
	Kit.leg(self, at + Vector2(7.0, -14.0), Vector2(8.0 - swing * 7.0, -maxf(0.0, swing) * 3.0), 4.0, 1.0 - knock)
	var act := Kit.breathe(0.03, 4.0) * (1.0 + 0.16 * f)
	if run:
		act *= Kit.stretch(0.08 * absf(swing) - 0.04)
	var lean := Kit.recoil(self, 0.25) + (0.1 if run else 0.0)
	var white := Kit.hurt and not Kit.solid
	if white:
		Kit.pic(self, A_BODY, 1, 0, at, act, lean, 0.0, Pal.LIGHT)
	elif lit and _blink() > 0.5:
		Kit.pic(self, A_BODY, 1, 0, at, act, lean, 0.0, Pal.DANGER)
	else:
		Kit.pic(self, A_BODY, 0, 0, at, act, lean)
	_fuse(lit, f)
	if not Kit.solid:
		_face(lit, f, run, white)
	_arms(lit, run, swing, shiver)
	# sweat: a drop flies off its brow, now and then - all the time once it burns
	if (live or preview) and not Kit.hurt:
		var every := 0.3 if lit else 1.15
		var u := fposmod(Kit.t + Kit.phase, every) / every
		if u < (1.0 if lit else 0.5):
			var v := u if lit else u * 2.0
			var side := -1.0 if lit and int((Kit.t + Kit.phase) / every) % 2 == 0 else 1.0
			Kit.prop(self, A_SWEAT, 0, 0, Kit.on(side * (15.0 + 12.0 * v), -45.0 - 12.0 * v + 20.0 * v * v), Vector2(1.0, side * (0.9 - 0.7 * v)).normalized(), 0.8)


## The fuse burns down to its cap.
func _fuse(lit: bool, f: float) -> void:
	var k := 1.0 - 0.7 * f
	var root := Kit.on(0.0, -53.0)
	var tip := Kit.on(-7.0 * k, -53.0 - 14.0 * k)
	Kit.curve(self, root, Kit.on(4.0 * k, -53.0 - 11.0 * k), tip, 2.8)
	if not lit:
		return
	# the spark: other rays every few frames
	var hot := Kit.line if Kit.solid else Pal.DANGER
	var a := float(int(G.t * 30.0) % 7) * 0.9
	for i in 3:
		var d := Mx.dir(a + float(i) * 1.05) * (6.5 + 2.5 * float((int(G.t * 30.0) + i) % 3))
		Ink.stroke(self, tip - d, tip + d, 2.4, hot)
	Ink.disc(self, tip, 3.4, hot)


func _face(lit: bool, f: float, run: bool, white: bool) -> void:
	var pen := Pal.DARK if white else Pal.LIGHT
	var a := Kit.on(-2.5, -32.0)
	var b := Kit.on(10.5, -32.0)
	if Kit.hurt or (lit and f > 0.62):
		_lids(a, b, 3, pen)
	elif stun_t > 0.0 or Kit.blink:
		_lids(a, b, 2, pen)
	else:
		# it looks at the hero, but it cannot help looking up at its fuse
		var up := lit or (not run and fposmod(Kit.t * 0.55 + Kit.phase, 1.0) > 0.62)
		var look := Vector2(-0.55, -0.85) if up else Kit.look
		_eye(a, false, look)
		_eye(b, true, look)
	# the lip goes as fast as its heart
	var h := int(Kit.t * (18.0 if lit else 7.0) + Kit.phase)
	Kit.prop(self, A_LIP, 0, h, Kit.on(4.5, -21.5), Kit.on(5.5, -21.5) - Kit.on(4.5, -21.5), 1.0)
	if white:
		Brush.put(self, A_LIP, 0, h, Kit.on(4.5, -21.5), Vector2.RIGHT, Kit.PIC, pen, Brush.FLAT)


func _eye(p: Vector2, front: bool, look: Vector2) -> void:
	var k := Kit.PIC * EYE_R / 9.9
	Brush.stamp(self, Kit.A_EYE, 5, 1 if front else 0, p, Vector2(-k if front else k, 0.0), Vector2(0.0, k), Kit.mark)
	Ink.disc(self, p + look * EYE_R * 0.42, EYE_R * 0.27, Pal.DARK)


## Shut (2) or screwed shut (3), in white on the iron.
func _lids(a: Vector2, b: Vector2, frame: int, pen: Color) -> void:
	var k := Kit.PIC * EYE_R / 9.9
	Brush.stamp(self, Kit.A_EYE, frame, 0, a, Vector2(k, 0.0), Vector2(0.0, k), pen, Brush.FLAT)
	Brush.stamp(self, Kit.A_EYE, frame, 1, b, Vector2(-k, 0.0), Vector2(0.0, k), pen, Brush.FLAT)


func _arms(lit: bool, run: bool, swing: float, shiver: float) -> void:
	var sh_b := Kit.on(-19.0, -25.0)
	var sh_f := Kit.on(19.5, -25.0)
	var ha_b: Vector2
	var ha_f: Vector2
	var el_b: Vector2
	var el_f: Vector2
	if lit:
		# over its ears
		ha_b = Kit.on(-20.0, -37.0)
		ha_f = Kit.on(22.0, -37.0)
		el_b = Kit.on(-32.0, -26.0)
		el_f = Kit.on(34.0, -26.0)
	elif run:
		# up in the air
		ha_b = Kit.on(-27.0 + swing * 3.0, -48.0 - swing * 5.0)
		ha_f = Kit.on(27.0 + swing * 3.0, -48.0 + swing * 5.0)
		el_b = Kit.on(-30.0, -30.0)
		el_f = Kit.on(31.0, -30.0)
	else:
		# at its teeth
		ha_b = Kit.on(-2.5, -14.0 + 0.8 * shiver)
		ha_f = Kit.on(10.5, -14.0 - 0.8 * shiver)
		el_b = Kit.on(-22.0, -12.0)
		el_f = Kit.on(25.0, -12.0)
		sh_b = Kit.on(-15.0, -20.0)
	Kit.curve(self, sh_b, el_b, ha_b, 3.2)
	Kit.curve(self, sh_f, el_f, ha_f, 3.2)
	Kit.prop(self, A_HAND, 0, 0, ha_b, Vector2(-0.3, -1.0).normalized() if lit or run else Vector2.RIGHT, 0.92)
	Kit.prop(self, A_HAND, 0, 0, ha_f, Vector2(0.3, -1.0).normalized() if lit or run else Vector2.LEFT, 0.92, not (lit or run))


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
