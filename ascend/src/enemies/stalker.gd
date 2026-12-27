extends Enemy
## 뒤통수 (stalker) — "behind you". All you ever see of him is the back of his head, until he strikes. Tests: REACTION DODGE.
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
# A small stick man (Man) bent low, who shows you the back of his head: cropped hair with its crown, two ears, the knot of a black scarf
# with its long ends flying. He creeps on tiptoe, both hands up before him like a burglar, and turns round once in his loop: that, and
# the two blades he has then, is the warning:
#   prowl    low long steps on bent knees, the head still while the rest of him moves
#   vanish   nothing of him is drawn but the mark on the ground
#   windup   the head whips round: the eyes. He sinks and both blades go up over it, crossed
#   slash    both come down and apart in the frame the warning fires, he goes after them
#   exposed  THE OPENING: hangs there with his face to you, arms down, the blades on the floor, giddy; then they are gone in his belt
#   hop      the back of the head again, and off, knees drawn up

static var A_HEAD := Brush.art(&"foes", &"stalker_head")
static var A_SCARF := Brush.art(&"foes", &"stalker_scarf")
static var A_DAGGER := Brush.art(&"foes", &"stalker_dagger")

const HIP := 19.0

static var S_PROWL: PackedFloat32Array = Rig.pose({
	"torso": 40, "spine": 16, "head": -44, "armF": 64, "elbowF": 60, "weaponF": -60, "armB": 40, "elbowB": 76, "weaponB": -60,
})
static var S_COIL: PackedFloat32Array = Rig.pose({
	"torso": -10, "spine": -10, "head": 12, "armF": 196, "elbowF": 30, "weaponF": -76, "armB": 150, "elbowB": 36, "weaponB": 30, "rootX": -6,
})
static var S_CUT: PackedFloat32Array = Rig.pose({
	"torso": 40, "spine": 18, "head": -30, "armF": 62, "elbowF": 0, "weaponF": 22, "armB": 34, "elbowB": -4, "weaponB": 6, "rootX": 13,
})
static var S_DOWN: PackedFloat32Array = Rig.pose({
	"torso": 50, "spine": 34, "head": -26, "armF": 14, "elbowF": 6, "weaponF": 62, "armB": -12, "elbowB": -4, "weaponB": -66, "rootX": 1,
})
static var S_HOP: PackedFloat32Array = Rig.pose({
	"torso": 22, "spine": 30, "head": -40, "armF": 70, "elbowF": 20, "weaponF": -60, "armB": 96, "elbowB": 16, "weaponB": -60,
})

var _m := Man.new(0.66, 1.0, 20.0, 46.0, 8.0)
var _tail := Man.Lag.new(2.6, 0.3)       # which way the scarf's ends fly (radians)


## While it is vanished NOTHING of it is drawn but the ground mark: no health bar, no elite ring or
## name tag floating over an enemy that is not there.
func _draw() -> void:
	if _gone and not preview and dying_t < 0.0:
		_draw_mark()
		return
	super._draw()


func draw_body() -> void:
	if _gone:
		return
	var live := dying_t < 0.0 and not preview
	var dazed := live and exposed() and state != &"hop"
	var m := _m
	m.chin = 13.5
	m.open(self, &"exposed" if dazed else state)
	var hip := HIP
	var face := 0
	var eye := Kit.AUTO
	var fly := 0.0
	var armed := live and (state == &"windup" or state == &"slash")
	if dazed:
		# slumped over his knees; the last quarter of a second he gathers himself
		var up := smoothstep(0.0, 0.22, 0.24 - (_exposed_until - G.t))
		Rig.blend(m.want, S_DOWN, S_PROWL, up)
		var sway := sin(G.t * 5.0) * (1.0 - up)
		m.want[Rig.TORSO] += 5.0 * sway
		m.want[Rig.HEAD] += 12.0 * cos(G.t * 5.0) * (1.0 - up)
		hip = lerpf(15.0, HIP, up)
		face = 2 if up < 0.4 else 1
		armed = up < 0.4
		eye = Kit.SHUT
	elif live and state == &"windup":
		var w := clampf(st / WINDUP, 0.0, 1.0)
		Rig.blend(m.want, S_PROWL, S_COIL, Mx.ease(Mx.E.OUT_BACK, clampf(st / 0.16, 0.0, 1.0)))
		m.want[Rig.TORSO] -= 8.0 * smoothstep(0.3, 0.9, w)
		m.want[Rig.ARM_F] += sin(G.t * 52.0) * 3.0 * w
		m.want[Rig.ARM_B] -= sin(G.t * 52.0) * 3.0 * w
		hip = HIP - 4.0 * w
		face = 1 if st < 0.05 else 2
	elif live and state == &"slash":
		Rig.blend(m.want, S_CUT, S_DOWN, 0.4 * smoothstep(0.06, SLASH_T, st))
		m.want[Rig.ARM_F] -= 22.0 * (1.0 - Kit.spring(st, 4.0, 8.0))
		hip = 16.0
		face = 2
		eye = Kit.ANGRY
	elif live and state == &"hop":
		var u := clampf(st / HOP_TIME, 0.0, 1.0)
		Rig.blend(m.want, S_HOP, S_PROWL, smoothstep(0.7, 1.0, u))
		hip = HIP - 5.0 * sin(u * PI)
		face = 1 if st < 0.06 else 0
		fly = -0.7 * cos(u * PI)
	else:
		var g := 0.0 if Kit.mo == null else Kit.mo.gait
		Rig.copy(m.want, S_PROWL)
		m.want[Rig.TORSO] += 2.5 * sin(m.now * 2.9 + Kit.phase) * (1.0 - g) + 4.0 * g
		m.want[Rig.HEAD] -= 2.5 * sin(m.now * 2.9 + Kit.phase - 0.7) * (1.0 - g) + 4.0 * g
		m.want[Rig.ARM_F] -= m.sw * 26.0
		m.want[Rig.ARM_B] += m.sw * 26.0
		if live and (stagger_t > 0.0 or stun_t > 0.0):
			face = 2                         # (struck, he forgets himself)
	m.suffer(self)
	m.close(hip, 2.0, 0.0 if state == &"slash" else 0.08)
	var j2 := m.j
	if armed:
		Kit.prop(self, A_DAGGER, 0, 0, j2.hand(false), j2.weapon_dir(false))
	m.draw(self)
	# the scarf's ends stream away from where he goes, and beat the faster the faster he is
	var v := Vector2.ZERO if Kit.mo == null else Vector2(Kit.mo.dir.x * Kit.side, Kit.mo.dir.y) * Kit.mo.gait
	var to := clampf(0.42 * v.y + fly, -1.0, 1.0) + 0.14
	var a := _tail.to(to, m.dt) + 0.09 * sin(m.now * 7.0 + Kit.phase)
	Kit.prop(self, A_SCARF, int(m.now * (6.0 + 5.0 * v.length()) + Kit.phase) % 3, 0, m.hd - m.up * 11.0 - m.fw * 7.0, Vector2.from_angle(a), 0.95)
	m.head(self, A_HEAD, face)
	if face == 2:
		Kit.eyes_on(self, 0.4, -.6, 10.6, 5.2, Kit.Eye.WIDE, eye)
	if armed:
		Kit.prop(self, A_DAGGER, 0, 0, j2.hand(), j2.weapon_dir())
	if dazed:
		Brush.put(self, A_DAZE, int(G.t * 12.0) % 3, 0, m.hd + Vector2(0.0, -24.0), Vector2.RIGHT, 18.0, Kit.line)


## What is left of it while vanished: one thin ring on the ground, breathing.
func _draw_mark() -> void:
	Brush.put(self, A_DAZE, int(G.t * 11.0) % 3, 0, Vector2.ZERO, Vector2.RIGHT, 24.0, Pal.COURT_MID, Brush.FLAT)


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
		G.fx.dust(position + _aim * 40.0, 3, 90.0, _aim)


func _fx_hop() -> void:
	G.fx.dust(position, 4)
	pop_squash(0.8, 1.2)
