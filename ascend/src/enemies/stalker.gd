extends Enemy
## 암살자 (stalker) — "behind you". Low, hunched, twin short blades. Tests: REACTION DODGE.
##
## Loop: prowls round the hero at 260-340 px for 1.2-2.0 s
##   VANISH   0.5 s: the body dissolves and cannot be hit; only a faint mark slides over the ground
##            toward a point 70 px BEHIND the hero (opposite the way the hero faces),
##   APPEAR   a sharp sound + a 0.45 s wind-up: front fan r 95, half-angle 55 deg, aimed at the hero,
##   SLASH,
##   EXPOSED  1.1 s: stunned pose, takes +25 % damage. This is the punish window,
##   then it hops back and prowls again. At least 3 s between two attacks.
## Between vanish and slash it holds a "charge" attack slot (World.charge_limit: one at a time, two late).
## It picks its moment: its turn comes sooner while someone else is winding up (the hero is busy). And it
## never appears where the hero could not walk out any more: it asks the director's law at the moment it
## comes out (World.fair_sector), takes the other side if that one is fair, and else stays its hand.
## It is untargetable ONLY while vanished.

const RING_MIN := 260.0
const RING_MAX := 340.0
const PROWL_MIN := 1.2
const PROWL_MAX := 2.0
const PROWL_SPEED := 0.8         # x speed while circling
const VANISH := 0.5
const SIDE_LOCK := 0.15          # for the last part of the vanish the side it comes out on is fixed
const BEHIND := 70.0
const WINDUP := 0.45
const REACH := 95.0
const HALF_DEG := 55.0
const SLASH_KNOCK := 48.0
const SLASH_T := 0.14            # follow-through before it slumps
const EXPOSED := 1.1
const EXPOSED_MULT := 1.25
const COOLDOWN := 3.0            # x Tune.tempo
const BUSY_BID := 1.5            # seconds of waiting it is worth that somebody else is winding up (x smart())
const HOP_DIST := 150.0
const HOP_TIME := 0.32
const HOP_H := 34.0

var _ring: float = 300.0
var _prowl_t: float = 0.0
var _prowl_need: float = 1.6
var _rolled: bool = false
var _next_at: float = 0.0            # world time: earliest next vanish
var _gone: bool = false              # vanished: untargetable, body not drawn
var _from: Vector2 = Vector2.ZERO
var _side: float = 1.0               # x side of the hero it will come out on
var _aim: Vector2 = Vector2.RIGHT
var _tele: Telegraph = null
var _exposed_from: float = 0.0
var _exposed_until: float = 0.0
var _hop_due: bool = false
var _hop_from: Vector2 = Vector2.ZERO
var _hop_to: Vector2 = Vector2.ZERO
var _step: float = 0.0


func setup() -> void:
	radius = 15.0
	body_h = 58.0
	poise = true


func tick(dt: float) -> void:
	super.tick(dt)
	# a stun (or anything else that resets the state) must never leave it invisible and unhittable
	if _gone and state != &"vanish" and not dead:
		_show()


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_prowl(dt)
		&"vanish":
			_think_vanish()
		&"windup":
			if _tele == null or _tele.cancelled:
				# the hero died / something cancelled the warning under us
				_tele = null
				release_token()
				set_state(&"idle")
		&"slash":
			if st >= SLASH_T:
				set_state(&"exposed")
		&"exposed":
			if G.t >= _exposed_until:
				_start_hop()
		&"hop":
			var u := clampf(st / HOP_TIME, 0.0, 1.0)
			position = _hop_from.lerp(_hop_to, Mx.ease(Mx.E.OUT_QUAD, u))
			z = sin(u * PI) * HOP_H
			face_player()
			if u >= 1.0:
				z = 0.0
				vz = 0.0
				set_state(&"idle")


func _think_prowl(dt: float) -> void:
	if G.t < _exposed_until:
		set_state(&"exposed")        # a flinch must not end the punish window early
		return
	if _hop_due:
		_start_hop()
		return
	if world.player.dead:
		return
	if not _rolled:
		_roll_prowl()
	var before := position
	circle_player(_ring, dt, PROWL_SPEED)
	_step += position.distance_to(before) * 0.09
	intent = &"prowl"
	if dist_to_player() <= RING_MAX + 60.0:
		_prowl_t += dt
	if _prowl_t >= _prowl_need and G.t >= _next_at and want_token(false, true):
		_vanish()


func _roll_prowl() -> void:
	_rolled = true
	_ring = G.rng.randf_range(RING_MIN, RING_MAX)
	_prowl_need = G.rng.randf_range(PROWL_MIN, PROWL_MAX)
	_prowl_t = 0.0


func _vanish() -> void:
	_gone = true
	targetable = false
	_from = position
	_side = -float(world.player.facing)
	_next_at = G.t + tempo(COOLDOWN)
	z = 0.0
	vz = 0.0
	push = Vector2.ZERO
	set_state(&"vanish")
	Sfx.play(&"dash", 0.7, 0.6)
	_fx_vanish()


func _think_vanish() -> void:
	var p := world.player
	if p.dead:
		_show()
		release_token()
		set_state(&"idle")
		return
	if st < VANISH - SIDE_LOCK:
		_side = -float(p.facing)
	var dest := _behind(p)
	position = _from.lerp(dest, Mx.ease(Mx.E.IN_OUT_QUAD, clampf(st / VANISH, 0.0, 1.0)))
	if st >= VANISH:
		var aim := p.position - dest
		if world.fair_sector(dest, REACH, aim, HALF_DEG, WINDUP, self):
			_appear(dest)
			return
		_side = -_side
		var other := _behind(p)
		if other.distance_to(dest) > 20.0 and world.fair_sector(other, REACH, p.position - other, HALF_DEG, WINDUP, self):
			_appear(other)
			return
		# no fair place to strike from: it comes out where it is, without the blow, and prowls on
		position = dest
		_show()
		release_token()
		_next_at = G.t + 1.2
		_rolled = false
		set_state(&"idle")
		Sfx.play(&"blink", 0.6, 0.9)
		_fx_appear()


## The point 70 px behind the hero (in front of them when their back is against the wall).
func _behind(p: Player) -> Vector2:
	var at := Mx.clamp_to_rect(p.position + Vector2(_side * BEHIND, 0.0), Cfg.ARENA, Cfg.ARENA_PAD)
	if at.distance_to(p.position) < BEHIND * 0.6:
		at = Mx.clamp_to_rect(p.position + Vector2(-_side * BEHIND, 0.0), Cfg.ARENA, Cfg.ARENA_PAD)
	return at


func _show() -> void:
	_gone = false
	targetable = true


func _appear(at: Vector2) -> void:
	position = at
	_show()
	var v := to_player()
	_aim = v.normalized() if v.length() > 2.0 else Vector2(-_side, 0.0)
	facing = 1 if _aim.x >= 0.0 else -1
	_tele = warn_sector(position, REACH, _aim, HALF_DEG, WINDUP, dmg, {"then": _slashed, "knock": SLASH_KNOCK})
	set_state(&"windup")
	Sfx.play(&"blink", 1.0, 1.15)    # the sharp cue: it is behind you NOW
	_fx_appear()


## The fan fired (it already hurt the hero if they were still inside).
func _slashed(landed: bool) -> void:
	_tele = null
	release_token()
	_next_at = G.t + tempo(COOLDOWN)
	_exposed_from = G.t + SLASH_T
	_exposed_until = _exposed_from + EXPOSED
	_hop_due = true
	set_state(&"slash")
	Sfx.play(&"slash", 0.9, 0.9)
	_fx_slash(landed)


func _start_hop() -> void:
	_hop_due = false
	var v := position - world.player.position
	var dir := v.normalized() if v.length() > 2.0 else Vector2(-facing, 0.0)
	_hop_from = position
	_hop_to = Mx.clamp_to_rect(position + dir * HOP_DIST, Cfg.ARENA, Cfg.ARENA_PAD)
	_roll_prowl()
	set_state(&"hop")
	Sfx.play(&"enemy_leap", 0.5, 1.3)
	_fx_hop()


## The fan it will swing after the vanish, from behind the hero as he stands now.
func plan(c: Telegraph) -> bool:
	var p := world.player
	_side = -float(p.facing)
	var at := _behind(p)
	var v := p.position - at
	c.shape = Telegraph.Shape.SECTOR
	c.pos = at
	c.r = REACH
	c.dir = v.normalized() if v.length() > 2.0 else Vector2(-_side, 0.0)
	c.half = deg_to_rad(HALF_DEG)
	c.dur = VANISH + WINDUP
	return true


func bid_bonus() -> float:
	return BUSY_BID * smart() if world.winding() > 0 else 0.0


func exposed() -> bool:
	return G.t >= _exposed_from and G.t < _exposed_until


func modify_hit(h: Hit) -> void:
	if exposed():
		h.amount *= EXPOSED_MULT


func on_death(_h: Hit) -> void:
	_gone = false


# ======== LOOK ========
# Line art from the Kit: a low hunched outlined back, head pushed forward, a scarf tail and two
# short blades (one forward, one back). Vanished: only a thin ring on the ground.

## While it is vanished NOTHING of it is drawn but the ground mark: no health bar, no elite ring or
## name tag floating over an enemy that is not there.
func _draw() -> void:
	if _gone and not preview and dying_t < 0.0:
		_draw_mark()
		return
	super._draw()


## The outline: a high hunched back, a dip at the nape and a hooded head pushed out in front, in
## ONE line (unit coords; +x is the way it faces).
static var HUNCH: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(1.0, -0.66), Vector2(0.9, -0.42), Vector2(0.52, -0.3), Vector2(0.4, -0.06), Vector2(-0.2, 0.0),
	Vector2(-0.8, -0.08), Vector2(-1.0, -0.36), Vector2(-0.78, -0.74), Vector2(-0.3, -1.0), Vector2(0.24, -0.82),
	Vector2(0.68, -0.92),
]))
const BODY_HW := 28.0           # the drawn body: half width and height (the hit radius is not read here)
const BODY_TALL := 40.0
## At rest the front blade is HELD: low, out in front of the chest and pointing up and away — clear of
## the chin, so it cannot be read as a beak.
const REST_HAND_F := Vector2(33.0, -17.0)
const REST_DIR_F := Vector2(0.92, -0.39)


func draw_body() -> void:
	if _gone:
		return
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var dazed := live and exposed() and state != &"hop"
	# pose: [sink, lean, reach, front hand, front blade dir, back hand, back blade dir]
	var sink := 0.0
	var lean := Kit.recoil(self, 0.3)
	var reach := 0.0
	var act := Kit.breathe(0.03, 3.4)
	var hand_f := REST_HAND_F
	var dir_f := REST_DIR_F
	var hand_b := Vector2(-4.0, -36.0)
	var dir_b := Vector2(-0.85, -0.52)
	var eye := Kit.AUTO
	if dazed:
		# slumped over its own knees, the blades on the ground
		sink = 9.0
		lean = 0.14
		act *= Kit.stretch(-0.2)
		hand_f = Vector2(24.0, -5.0)
		dir_f = Vector2(1.0, 0.04)
		hand_b = Vector2(-14.0, -5.0)
		dir_b = Vector2(-1.0, 0.04)
		eye = Kit.OUCH
	elif live:
		match state:
			&"windup":
				# coils: sinks back onto its heels, the front blade goes up and back over the shoulder, and it shivers
				var w := Mx.ease(Mx.E.OUT_CUBIC, clampf(st / WINDUP, 0.0, 1.0))
				var shiver := sin(G.t * 52.0) * 1.2 * w
				sink = 7.0 * w
				lean = -0.14 * w
				act *= Kit.crouch(w, 0.12)
				hand_f = REST_HAND_F.lerp(Vector2(2.0 + shiver, -54.0), w)
				dir_f = REST_DIR_F.lerp(Vector2(-0.62, -0.78), w).normalized()
				hand_b = Vector2(-4.0, -36.0).lerp(Vector2(-13.0 - shiver, -44.0), w)
			&"slash":
				# both blades through and out in front, the body thrown after them, then it settles
				var o := Kit.spring(st, 4.0, 8.0)
				lean = 0.2 + 0.08 * o
				reach = 6.0 + 5.0 * o
				act *= Kit.stretch(-0.06)
				hand_f = Vector2(36.0 + 8.0 * o, -30.0)
				dir_f = Vector2(1.0, 0.1)
				hand_b = Vector2(32.0 + 6.0 * o, -40.0)
				dir_b = Vector2(0.95, -0.3)
	var hip := Vector2(-8.0, -26.0 + sink)
	var sh := Vector2(13.0 + reach, -40.0 + sink)
	var sw := sin(_step) * 8.0
	# bent legs
	var foot_b := Vector2(-9.0 + sw, 0.0)
	var foot_f := Vector2(9.0 - sw, 0.0)
	Ink.bow(self, hip, Vector2(-21.0 + sw * 0.5, -17.0), foot_b, Kit.lw, Kit.line, -1.0, 6)
	Ink.seg(self, foot_b, foot_b + Vector2(4.5, 0.0), Kit.lw, Kit.line)
	Ink.bow(self, hip + Vector2(10.0, 2.0), Vector2(17.0 - sw * 0.5, -20.0), foot_f, Kit.lw, Kit.line, -1.0, 6)
	Ink.seg(self, foot_f, foot_f + Vector2(4.5, 0.0), Kit.lw, Kit.line)
	# scarf tail streaming off the nape: the grey of the look inside the same line
	var tail := sh + Vector2(-34.0, -9.0 + sin(G.t * 7.0) * 4.0)
	var s0 := sh + Vector2(-3.0, -5.0)
	var sc := sh + Vector2(-18.0, -14.0 + sin(G.t * 7.0 + 1.0) * 3.0)
	Ink.bow(self, s0, sc, tail, 8.6, Kit.line, 2.4, 7)
	Ink.bow(self, s0, sc, tail.lerp(sc, 0.12), 3.4, Kit.dim, 0.4, 7)
	# back arm + blade (behind the body)
	Kit.stroke(self, sh, hand_b)
	_draw_dagger(hand_b, dir_b)
	# the body: hunched back, nape, hooded head — one drawn outline
	Kit.blob(self, HUNCH, Vector2(6.0 + reach, -15.0 + sink), BODY_HW, BODY_TALL, act, lean)
	# two marks: the edge of the hood, and a fold on the back
	Kit.tick(self, Kit.at(0.3, -0.8), Kit.at(0.52, -0.6), Kit.at(0.5, -0.34))
	Kit.tick(self, Kit.at(-0.62, -0.66), Kit.at(-0.42, -0.44), Kit.at(-0.52, -0.22))
	Kit.eye_px(self, Kit.at(0.76, -0.66), 2.3, eye)
	# front arm + blade
	Kit.stroke(self, Kit.at(0.26, -0.56), hand_f)
	_draw_dagger(hand_f, dir_f)
	if dazed:
		# three dots circling the head
		var top := Kit.at(0.66, -0.94)
		for i in 3:
			var a := G.t * 7.0 + float(i) * TAU / 3.0
			Ink.disc(self, top + Vector2(cos(a) * 14.0, -9.0 + sin(a) * 4.0), 2.6, Kit.line)


## What is left of it while vanished: one thin ring on the ground, breathing.
## A dagger from the fist along `d`: a paper-white edge inside one ink contour.
func _draw_dagger(h: Vector2, d: Vector2) -> void:
	Ink.taper(self, h, h + d * 26.0, 8.4, 2.6, Kit.line)
	if not Kit.solid:
		Ink.taper(self, h + d * 5.0, h + d * 21.5, 3.6, 0.6, Kit.fill)


func _draw_mark() -> void:
	var k := 1.0 + 0.2 * sin(G.t * 22.0)
	Ink.ring(self, Vector2.ZERO, 20.0 * k, 2.5, Pal.COURT_MID, 0.42)


## The body breaks into a few drifting shards.
func _fx_vanish() -> void:
	G.fx.shards(chest(), 7, Pal.MID, 170.0, 8.0)
	G.fx.ring(position, 34.0, 8.0, 0.2, Pal.DARK, 3.0)
	G.fx.dust(position, 3)


## It is behind you: a hard pop at the spot it comes out of.
func _fx_appear() -> void:
	flash = 0.1
	pop_squash(0.7, 1.3)
	G.fx.ring(position, 8.0, 44.0, 0.18, Pal.DANGER, 4.0)
	G.fx.star(chest(), 34.0, 6, Pal.DANGER, 0.12)
	G.fx.shards(chest(), 4, Pal.MID, 240.0, 7.0)
	G.fx.text(chest() + Vector2(0.0, -34.0), "!", Pal.DANGER, 30, 0.4)


## The twin slash across the fan.
func _fx_slash(landed: bool) -> void:
	var at := position + Vector2(0.0, -30.0)
	G.fx.slash(at, _aim.angle(), REACH * 0.86, HALF_DEG * 2.0, {"thick": 15.0, "col": Pal.DARK, "life": 0.14, "sweep": 1.0})
	G.fx.slash(at, _aim.angle(), REACH * 0.62, HALF_DEG * 2.0, {"thick": 10.0, "col": Pal.DANGER, "life": 0.12, "sweep": -1.0, "core": false})
	pop_squash(1.25, 0.8)
	if not landed:
		G.fx.dust(position + _aim * 40.0, 3)


func _fx_hop() -> void:
	G.fx.dust(position, 4)
	pop_squash(0.8, 1.2)
