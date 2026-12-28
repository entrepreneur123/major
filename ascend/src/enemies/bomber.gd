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
## (Enemy.surround) instead of orbiting. One who is running it heads off (Enemy.way_in) and lights itself in his way, so that he is
## there when it goes up (Enemy.mark).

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
	if position.distance_to(mark(wind_of(FUSE_TIME))) <= LIGHT_RANGE and not pl.dead and want_token():
		_light()
		return
	_moving = true
	var k := smart()
	if d > LIGHT_RANGE + 20.0:
		var goal := way_in(LIGHT_RANGE * 0.4)
		intent = &"close"
		if k > 0.0 and d > FLANK_FROM and not behind_hero() and not on_the_run():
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
	_fx_blast(c)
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
# A bomb who cannot bear being one (tools/fx/foes/f_bomber.py): dark iron on two thin legs, two wide white eyes. The iron is heavy and
# rolls over whichever leg it stands on; the arms and the fuse are light and come after it (_follow).
#   waiting  bites its nails; then its eyes creep up to its own fuse, the body leans away from it, and a shiver runs down to the knees
#   running  arms going round in the air, the fuse streaming behind
#   fuse     it catches: a jump, everything flung out - down, hands clapped over its ears, squatting, staring up at the spark. It makes
#            itself small, it cannot look any more; and then it swells, blink by blink, up on its toes
#   struck   it reels on one leg, arms like windmills
# Struck, the iron rings white for a moment: a dark body would swallow the flash of a hit.

static var A_BODY := Brush.art(&"foes", &"bomber")          # 0 iron, 1 in one tone (red while it burns, white when struck)
static var A_LIP := Brush.art(&"foes", &"bomber_lip")
static var A_HAND := Brush.art(&"foes", &"bomber_hand")
static var A_SWEAT := Brush.art(&"foes", &"bomber_sweat")
const ROUND := 0.76             # as narrow as it gets when it turns round
const EYE_R := 5.6
const ARM := 30.0                # how long its arms are when they are straight
const RAISED := -1.86            # radians: a hand held up (0 = across, at its teeth)
const JUMP := 0.17               # of the fuse: the fright, before it is down on its feet again

var _seen: float = -1.0
var _hb: Vector2 = Vector2.ZERO  # its hands, in the px of the body ...
var _hf: Vector2 = Vector2.ZERO
var _vb: Vector2 = Vector2.ZERO
var _vf: Vector2 = Vector2.ZERO
var _turn: float = 0.0           # ... how far they are turned up ...
var _fu: float = 0.0             # ... and its fuse: radians it is blown over
var _fv: float = 0.0
var _by: float = 0.0


func _look_init() -> void:
	body_col = Pal.ENEMY


## 0..1 blink of the lit shell; the rate climbs from 5 Hz to 16 Hz over the fuse (integrated).
func _blink() -> float:
	if state != &"fuse" or _tele == null:
		return 0.0
	var u := _tele.t
	var cycles := 5.0 * u + 11.0 * u * u / (2.0 * maxf(_tele.dur, 0.01))
	return 1.0 if fmod(cycles, 1.0) < 0.5 else 0.0


## Hands and fuse go after what they are asked for: `b`, `f` = where the hands want to be, `up` = how they are held, `wind` = where
## the fuse is blown, `y` = how high the body is (each step throws the fuse).
func _follow(dt: float, b: Vector2, f: Vector2, up: float, wind: float, y: float, quick: float) -> void:
	if dt < 0.0:
		_hb = b
		_hf = f
		_vb = Vector2.ZERO
		_vf = Vector2.ZERO
		_turn = up
		_fu = 0.0
		_fv = 0.0
		_by = y
		return
	var h := dt * 0.5
	_fv = clampf(_fv + (y - _by) * 0.8, -14.0, 14.0)
	_by = y
	for i in 2:
		_vb += ((b - _hb) * quick - _vb * sqrt(quick) * 1.15) * h
		_hb += _vb * h
		_vf += ((f - _hf) * quick * 0.86 - _vf * sqrt(quick) * 1.05) * h
		_hf += _vf * h
		_fv += ((wind - _fu) * 260.0 - _fv * 8.0) * h
		_fu = clampf(_fu + _fv * h, -1.3, 1.3)
	_turn = Mx.damp(_turn, up, 18.0, dt)


func draw_body() -> void:
	if state == &"boom":
		return                                    # nothing left: the blast effect is the body now
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var fw := face_w()
	var wide := 1.0
	if live and absf(fw) < ROUND:
		wide = absf(fw) / ROUND
		# a ball is as wide from every side
		draw_set_transform(draw_at, 0.0, Vector2((ROUND if fw > 0.0 else -ROUND) * draw_scale, draw_scale))
	var dt := clampf(G.t - _seen, 0.0, 0.05)
	if not live or G.t - _seen > 0.3 or G.t < _seen:
		dt = -1.0
	_seen = G.t
	var lit := live and state == &"fuse" and _tele != null
	var f := _tele.frac() if lit else 0.0
	var go := mo.gait if live and not lit else 0.0
	var base := Vector2.ZERO
	var act := Vector2.ONE
	var rot := 0.0
	var lean := Kit.recoil(self, 0.2)
	var feet := 0.0                               # how high both feet are off the floor
	var knock := 0.0                              # its knees, together (+) or apart
	var look := Kit.look
	var lids := 0                                 # 2 shut, 3 screwed shut
	var wind := 0.0
	var quick := 620.0
	# where its hands want to be: at its teeth
	var b := Vector2(-2.5, -14.0)
	var h := Vector2(10.5, -14.0)
	var up := 0.0
	if live and stun_t > 0.0 and not lit:
		var a := Kit.t * 4.6 + Kit.phase * 6.0
		rot = 0.13 * sin(a)
		base = Vector2(2.4 * sin(a), 0.0)
		act = Kit.crouch(1.0, 0.08)
		b = Vector2(-25.0 - 4.0 * sin(a), -9.0)
		h = Vector2(26.0 - 4.0 * sin(a), -9.0)
		up = -0.9
		knock = 1.6
		lids = 2
		quick = 160.0
	elif live and stagger_t > 0.0 and not lit:
		# reels: the arms look for something to hold on to
		var back := hurt_dir.x * float(facing)
		var k := clampf(stagger_t / 0.2, 0.0, 1.0)
		rot = 0.34 * back * k
		base = Vector2(-6.0 * back * k, 0.0)
		var a := G.t * 26.0
		b = Vector2(-31.0, -34.0) + Mx.dir(a) * 9.0
		h = Vector2(32.0, -34.0) + Mx.dir(a + 2.2) * 9.0
		up = -1.2
		quick = 1500.0
	elif lit:
		var shut := smoothstep(0.42, 0.56, f)
		var puff := smoothstep(0.55, 1.0, f)
		var beat := _blink() * puff
		if f < JUMP:
			# it has caught!
			var u := f / JUMP
			var j := sin(u * PI)
			feet = 15.0 * j
			base.y = -19.0 * j
			act = Kit.stretch(0.16 * j)
			b = Vector2(-34.0, -40.0)
			h = Vector2(35.0, -40.0)
			up = -1.5
			quick = 1500.0
			wind = 0.7 * (1.0 - u)
		else:
			# down, and hands over its ears
			var t := (f - JUMP) / (1.0 - JUMP)
			act = Kit.stretch(-0.16 * Kit.spring(t, 4.2, 9.0)) * Kit.crouch(1.0 - puff, 0.1)
			act *= lerpf(0.96 - 0.06 * shut, 1.17, puff) + 0.05 * beat
			base.y = 3.0 * (1.0 - puff) - 4.0 * puff
			knock = 2.4 * (1.0 - puff)
			b = Vector2(-20.0, -37.0)
			h = Vector2(22.0, -37.0)
			up = RAISED
			quick = 1300.0
			base.x = sin(G.t * 74.0) * (0.5 + 1.7 * f * f)
			rot = 0.045 * sin(G.t * 74.0 + 1.0) * puff
		look = Vector2(-0.55, -0.85)
		if f > 0.55:
			lids = 3
	else:
		if go > 0.02:
			# arms round and round, as fast as it runs
			var a := mo.px * 0.105 if live else 0.0
			b = b.lerp(Vector2(-27.0, -45.0) + Vector2(cos(a) * 6.0, sin(a) * 9.0), smoothstep(0.15, 0.6, go))
			h = h.lerp(Vector2(28.0, -45.0) + Vector2(-cos(a + 2.4) * 6.0, sin(a + 2.4) * 9.0), smoothstep(0.15, 0.6, go))
			up = RAISED * smoothstep(0.15, 0.6, go)
			wind = clampf(-mo.vel.x * float(facing) * 0.0042, -0.75, 0.75) if live else 0.0
			lean += 0.07 * go
			quick = 900.0
		if go < 0.5:
			# its nerves, each spell of them a little different from its neighbour's
			var c := fposmod(Kit.t + Kit.phase * 5.0, 4.9 + Kit.phase * 0.5)
			var still := 1.0 - go * 2.0
			var bite := smoothstep(0.0, 0.1, c) * (1.0 - smoothstep(0.55, 0.65, c)) + smoothstep(0.95, 1.05, c) * (1.0 - smoothstep(1.6, 1.7, c))
			var afraid := smoothstep(2.35, 2.7, c) * (1.0 - smoothstep(4.1, 4.35, c))      # ... leans away from its own fuse
			var shiver := smoothstep(2.95, 3.05, c) * (1.0 - smoothstep(3.5, 3.75, c)) * sin(Kit.t * 58.0)
			b.y += 1.5 * bite * sin(Kit.t * 36.0) * still
			h.y -= 1.5 * bite * sin(Kit.t * 36.0) * still
			b.y -= 2.0 * afraid * still
			h.y -= 2.0 * afraid * still
			rot += 0.1 * afraid * still
			act *= Kit.crouch(afraid * still, 0.11) * Kit.breathe(0.018, 3.4)
			base.x += (3.0 * afraid + 1.3 * shiver) * still
			knock = (0.6 + 1.6 * afraid + 1.5 * shiver) * still
			if c > 2.1 and c < 4.2:
				look = Vector2(-0.55, -0.85)
			elif c > 1.75 and c < 2.1:
				look = Vector2(-0.95, 0.1)        # (something behind it?)
	# two thin legs, the iron going from one to the other
	if live:
		for i in 2:
			var sd := -1.0 if i == 0 else 1.0
			var foot := Kit.foot(i, 2, 16.0, 31.0 - 13.0 * absf(mo.dir.y), 6.5)
			foot += Vector2(foot.x * (wide - 1.0) - 2.0 + 3.0 * sd * minf(feet, 3.0), -feet)
			var hip := Vector2(7.0 * sd + base.x, -14.0 + base.y)
			foot = hip + (foot - hip).limit_length(21.0)
			Kit.leg(self, hip, foot, 4.0, 1.0 - knock * sd + Kit.knee(hip, foot, 15.0) * 0.6)
		var s := Kit.gait(4.5, 0.1)
		base.y -= s.x
		rot += s.y * (0.4 + 0.6 * go)
	else:
		for sd: float in [-1.0, 1.0]:
			Kit.leg(self, Vector2(7.0 * sd, -14.0), Vector2(8.0 * sd, 0.0), 4.0, 1.0 - sd)
	if rot != 0.0:
		var mid := Vector2(0.0, -14.0)            # (it rolls on its hips)
		base += mid - mid.rotated(rot)
	var white := Kit.hurt and not Kit.solid
	if white:
		Kit.pic(self, A_BODY, 1, 0, base, act, lean, rot, Pal.LIGHT)
	elif lit and _blink() > 0.5:
		Kit.pic(self, A_BODY, 1, 0, base, act, lean, rot, Pal.DANGER)
	else:
		Kit.pic(self, A_BODY, 0, 0, base, act, lean, rot)
	_follow(dt, b, h, up, wind, base.y, quick)
	_fuse(lit, f)
	if not Kit.solid:
		_face(lit, lids, look, white)
	_arm(Vector2(lerpf(-15.0, -19.0, _turn / RAISED), lerpf(-20.0, -25.0, _turn / RAISED)), _hb, -1.0)
	_arm(Vector2(19.5, -25.0), _hf, 1.0)
	# sweat: a drop flies off its brow, now and then - all the time once it burns
	if (live or preview) and not Kit.hurt:
		var every := 0.3 if lit else 1.15
		var u := fposmod(Kit.t + Kit.phase, every) / every
		if u < (1.0 if lit else 0.5):
			var v := u if lit else u * 2.0
			var side := -1.0 if go > 0.5 or lit and int((Kit.t + Kit.phase) / every) % 2 == 0 else 1.0
			Kit.prop(self, A_SWEAT, 0, 0, Kit.on(side * (15.0 + 12.0 * v), -45.0 - 12.0 * v + 20.0 * v * v), Vector2(1.0, side * (0.9 - 0.7 * v)).normalized(), 0.8)


## The fuse burns down to its cap.
func _fuse(lit: bool, f: float) -> void:
	var k := 1.0 - 0.7 * f
	var root := Kit.on(0.0, -53.0)
	var mid := Vector2(4.0, -11.0).rotated(_fu * 0.5) * k
	var end := Vector2(-7.0, -14.0).rotated(_fu) * k
	var tip := Kit.on(end.x, -53.0 + end.y)
	Kit.curve(self, root, Kit.on(mid.x, -53.0 + mid.y), tip, 2.8)
	if not lit:
		return
	# the spark: other rays every few frames
	var hot := Kit.line if Kit.solid else Pal.DANGER
	var a := float(int(G.t * 30.0) % 7) * 0.9
	for i in 3:
		var d := Mx.dir(a + float(i) * 1.05) * (6.5 + 2.5 * float((int(G.t * 30.0) + i) % 3))
		Ink.stroke(self, tip - d, tip + d, 2.4, hot)
	Ink.disc(self, tip, 3.4, hot)


func _face(lit: bool, lids: int, look: Vector2, white: bool) -> void:
	var pen := Pal.DARK if white else Pal.LIGHT
	var a := Kit.on(-2.5, -32.0)
	var b := Kit.on(10.5, -32.0)
	if Kit.hurt or lids == 3:
		_lids(a, b, 3, pen)
	elif lids == 2 or stun_t > 0.0 or Kit.blink or absf(face_w()) < 0.6 and not preview:      # (it blinks when it turns round)
		_lids(a, b, 2, pen)
	else:
		_eye(a, false, look, white)
		_eye(b, true, look, white)
	# the lip goes as fast as its heart
	var h := int(Kit.t * (18.0 if lit else 7.0) + Kit.phase)
	Kit.prop(self, A_LIP, 0, h, Kit.on(4.5, -21.5), Kit.on(5.5, -21.5) - Kit.on(4.5, -21.5), 1.0)
	if white:
		Brush.put(self, A_LIP, 0, h, Kit.on(4.5, -21.5), Vector2.RIGHT, Kit.PIC, Kit.line, Brush.FLAT)


func _eye(p: Vector2, front: bool, look: Vector2, white: bool) -> void:
	var k := Kit.PIC * EYE_R / 9.9
	Brush.stamp(self, Kit.A_EYE if white else Kit.A_EYE_LIGHT, 5, 1 if front else 0, p + look * EYE_R * 0.3, Vector2(-k if front else k, 0.0), Vector2(0.0, k), Kit.mark)


## Shut (2) or screwed shut (3), in white on the iron.
func _lids(a: Vector2, b: Vector2, frame: int, pen: Color) -> void:
	var k := Kit.PIC * EYE_R / 9.9
	Brush.stamp(self, Kit.A_EYE, frame, 0, a, Vector2(k, 0.0), Vector2(0.0, k), pen, Brush.FLAT)
	Brush.stamp(self, Kit.A_EYE, frame, 1, b, Vector2(-k, 0.0), Vector2(0.0, k), pen, Brush.FLAT)


## An arm from the shoulder to where that hand is just now; what is left of its length goes into the elbow. `sd`: -1 the far one.
func _arm(shoulder: Vector2, hand: Vector2, sd: float) -> void:
	var out := 0.5 * sqrt(maxf(0.0, ARM * ARM - shoulder.distance_squared_to(hand)))
	var elbow := (shoulder + hand) * 0.5 + Vector2(sd * out, out * 0.25)
	var at := Kit.on(hand.x, hand.y)
	Kit.curve(self, Kit.on(shoulder.x, shoulder.y), Kit.on(elbow.x, elbow.y), at, 3.2)
	var d := Vector2(cos(_turn), sin(_turn))
	# (one picture for both: the near hand is the far one in the mirror. Not smoothed: it stays on its arm)
	Kit.free = true
	Kit.prop(self, A_HAND, 0, 0, at, d if sd < 0.0 else Vector2(-d.x, d.y), 0.92, sd > 0.0)
	Kit.free = false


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
func _fx_blast(c: Vector2) -> void:
	G.fx.explosion(c, BLAST_R, false, Pal.ENEMY)
	G.fx.ring(c, BLAST_R * 0.5, BLAST_R, 0.16, Pal.DANGER, 7.0, 1.0)
	G.fx.sparks(c + Vector2(0.0, -20.0), Vector2.ZERO, 10, Pal.DANGER, 560.0, 3.2, 0.3, 3.5)
	G.fx.shake(0.2)
	G.fx.zoom_punch(0.03)


## Another enemy was caught in the blast.
func _fx_blast_hit(e: Enemy, h: Hit) -> void:
	var at := e.chest()
	var dir := (e.position - h.origin).normalized()
	G.fx.sparks(at, dir, 6, Pal.ENEMY, 460.0, 0.7, 0.22, 3.0)
	G.fx.number(at + Vector2(0.0, -24.0), h.amount, false, Pal.DARK, 26)


## Killed with the fuse burning: it fizzles out.
func _fx_dud() -> void:
	var top := position + Vector2(0.0, -body_h * draw_scale)
	G.fx.foe_dust(top, 5, 50.0)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_beep_t"]
const KEPT_T: Array[StringName] = []          # moments
const KEPT_P: Array[StringName] = []          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
