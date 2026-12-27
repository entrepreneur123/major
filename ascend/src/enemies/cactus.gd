extends Enemy
## 건들지마 (cactus, round 14) — a cactus in a pot, in a bad mood. Skill tested: COUNTING your own blows.
## It never attacks anybody. It hops after the hero in its pot and stands about right next to him, in the way. But
## every blow it takes makes it a little fatter, and the NEEDLES come on the 4th (a leader's and an elite's on the 6th),
## or as soon as it has lost a quarter of its health in one go:
##   it swells up like a ball for SWELL seconds over a full circle of SWELL_R   → stop hitting, walk out
##   the circle bursts, and eight needles fly on a little way, slowly, up to REACH from it. The eight strokes at the rim
##   of the circle show where they will fly   → stand between two of them
##   it is bald, pale and very embarrassed for 1.5 s, and everything hurts it more   → this is the moment
## So the good way is: three blows, look; the fourth from its edge; back; and then all of them.
## A job that hits ten times a second does not turn it into a machine gun: between two bursts lie MIN_GAP seconds at least.
## Nothing of this is an attack it chose, so it takes no turn from the others (no token); it asks the law of the way out
## itself, and waits swollen-cheeked while the answer is no.

const SWELL := 0.7
const SWELL_R := 125.0
const KNOCK := 56.0
const BLOWS := 4
const BLOWS_BIG := 6
const STACK := 0.25              # share of its health: this much since the last burst counts as enough, too
const NEEDLES := 8
const NEEDLE_SPEED := 235.0
const NEEDLE_R := 7.0
const NEEDLE_FROM := 34.0        # they leave its skin
const REACH := 255.0             # ... and drop this far from it
const NEEDLE_DMG := 0.7          # share of `dmg`
const BALD := 1.5
const BALD_VULN := 0.4
const MIN_GAP := 2.6             # the new needles are out → earliest next burst
const RETRY := 0.15
const HOLD_BREATH := 0.6         # full: so long after every further blow it cannot be staggered
const HOP_AIR := 0.34
const HOP_REST := 0.3
const STAND := 84.0              # how close it comes: as near as a bad mood allows

var rest_until: float = 0.0      # bald until then
var _blows: int = 0
var _stack: float = 0.0
var _next_at: float = 0.0        # no burst before
var _ask_at: float = 0.0
var _tele: Telegraph = null
var _hop_from: Vector2
var _hop_to: Vector2
var _hop_why: StringName = &""
var _grown_t: float = 9.0        # seconds since its new needles came out (looks only)


func setup() -> void:
	radius = 22.0
	body_h = 72.0


func think(dt: float) -> void:
	_grown_t += dt
	match state:
		&"idle":
			if G.t < rest_until:
				set_state(&"bald")                # a blow has shaken it, it is as bald as before
				return
			if _full() and G.t >= _next_at:
				_ask()
				if state != &"idle":
					return
			_think_idle(dt)
		&"hop":
			intent = _hop_why
			var u := clampf(st / HOP_AIR, 0.0, 1.0)
			position = _hop_from.lerp(_hop_to, u)
			z = sin(u * PI) * 17.0
			separate(dt)
			if u >= 1.0:
				z = 0.0
				pop_squash(1.13, 0.86)
				set_state(&"idle")
				if world.on_screen(position, -20.0):
					Sfx.play(&"jump_land", 0.12, 1.5)
		&"swell":
			if _tele == null or _tele.cancelled:
				_tele = null                      # the warning was taken away
				armor_until = G.t
				set_state(&"idle")
		&"bald":
			if G.t >= rest_until:
				_grown_t = 0.0
				pop_squash(0.86, 1.2)
				set_state(&"idle")


func _think_idle(_dt: float) -> void:
	face_player()
	if _full():
		intent = &"hold"                          # it cannot burst yet: it holds its breath
		return
	intent = _hop_why
	if st < HOP_REST:
		return
	var v := to_player()
	var d := v.length()
	var step := move_speed() * (HOP_AIR + HOP_REST)
	if d > STAND + 16.0:
		_hop_why = &"close"
		step = minf(step, d - STAND)
	else:
		# as near as it wants to be: it shuffles round him, a small hop at a time, always in the way
		_hop_why = &"flank"
		v = ring_move(STAND)
		if v == Vector2.ZERO:
			v = Vector2(-to_player().y, to_player().x) * (1.0 if seed_id % 2 == 0 else -1.0)
		step *= 0.45
	_hop_from = position
	_hop_to = Mx.clamp_to_rect(position + v.normalized() * step, Cfg.ARENA, Cfg.ARENA_PAD)
	set_state(&"hop")


func _need() -> int:
	return BLOWS_BIG if big() else BLOWS


func _full() -> bool:
	return _blows >= _need() or _stack >= max_hp * STACK


## Enough! ... if the hero has a way out of it as things lie now. Else it asks again a moment later.
func _ask() -> void:
	if G.t < _ask_at or world.player.dead or not targetable:
		return
	if not world.fair_circle(position, SWELL_R, SWELL * windup_mul(), self):
		_ask_at = G.t + RETRY
		return
	z = 0.0
	_blows = 0
	_stack = 0.0
	_tele = warn_circle(position, SWELL_R, SWELL, dmg, {"heavy": true, "knock": KNOCK, "then": _burst})
	armor_until = maxf(armor_until, _tele_end())  # nobody talks it out of it any more (a stun does)
	set_state(&"swell")
	Sfx.play(&"fuse", 0.4, 1.5)


func _tele_end() -> float:
	return G.t + _tele.dur + 0.03


func apply_hit(h: Hit) -> void:
	super.apply_hit(h)
	if dead or h.src == &"dot" or state == &"swell" or G.t < rest_until:
		return
	_blows += 1
	_stack += h.amount
	if _full() and G.t >= _next_at and stun_t <= 0.0:
		# that was one too many: nothing shakes it any more until it has burst. (Without this a hero who strikes ten
		# times a second would stagger it out of its answer for ever.)
		stagger_t = 0.0
		armor_until = maxf(armor_until, G.t + HOLD_BREATH)


func _burst(_hit: bool) -> void:
	_tele = null
	for i in NEEDLES:
		var dir := _way(i)
		shoot(position + dir * NEEDLE_FROM, dir, NEEDLE_SPEED, NEEDLE_R, dmg * NEEDLE_DMG, REACH - NEEDLE_FROM,
			{"draw_fn": _needle_look, "height": 34.0, "knock": 20.0})
	rest_until = G.t + BALD
	_next_at = rest_until + MIN_GAP
	add_vuln(&"bald", BALD_VULN, BALD)
	armor_until = G.t
	set_state(&"bald")
	pop_squash(0.7, 1.35)
	G.fx.ring(position, 20.0, SWELL_R, 0.18, Pal.DARK, 5.0, 1.0)
	G.fx.shake(0.12)
	Sfx.play(&"shield_break", 0.4, 1.5)


## Where needle `i` flies: along stroke `i` of its warning circle (Telegraph, Mark.TICKS: the same eight angles).
static func _way(i: int) -> Vector2:
	return Mx.dir(TAU * (float(i) + 0.5) / float(NEEDLES) + 0.09 * float(i % 3))


func on_flinch() -> void:
	z = 0.0


func stun(sec: float) -> void:
	super.stun(sec)
	if stun_t > 0.0:
		_let_out()


func stare(sec: float) -> void:
	super.stare(sec)
	if G.t < stare_until:
		_let_out()


## Stunned while it swelled: the air goes out of it, and it starts counting again.
func _let_out() -> void:
	z = 0.0
	if _tele != null:
		_tele = null
		armor_until = G.t
		_next_at = maxf(_next_at, G.t + MIN_GAP * 0.5)


func on_march(_dt: float, px: float) -> void:
	# it hops into the court like everywhere else
	z = absf(sin((post - position).length() / 40.0 * PI)) * 15.0 if px > 0.0 else 0.0


func keep() -> Dictionary:
	return {"blows": _blows, "stack": _stack}


func take_back(d: Dictionary) -> void:
	_blows = int(d.get("blows", 0))
	_stack = float(d.get("stack", 0.0))


# ======== LOOK ========
# The pot is heavy, the plant in it is soft: when the pot hops, the plant comes after it.
#   each blow   a little fatter, a little angrier — whoever looks at it can count
#   swell       a ball with all its needles up, cheeks full, trembling, eyes wide open
#   bald        no needle left but one, all grey gone out of it, hanging over the rim, eyes shut
#   again       pop: the needles are back

static var A_BODY := Brush.art(&"foes", &"cactus")
static var A_BALL := Brush.art(&"foes", &"cactus_ball")
static var A_BALD := Brush.art(&"foes", &"cactus_bald")
static var A_NEEDLE := Brush.art(&"foes", &"cactus_needle")
static var _needle_look: Callable = _draw_needle


## A needle in the air: solid danger red, exactly where it points, with its small mark on the ground.
static func _draw_needle(pr: Projectile) -> void:
	Brush.put(pr, Projectile.A_DAB, 0, 2, Vector2.ZERO, Vector2.RIGHT, pr.radius * 1.2, Pal.tint(Pal.DANGER, Projectile.SPOT), Brush.FLAT, 0.42)
	Brush.put(pr, A_NEEDLE, int(G.rt * 12.0) % 2, 0, Vector2(0.0, -pr.height), pr.vel.normalized(), Kit.PIC * 1.15, Pal.DANGER, Brush.FLAT)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0 and stun_t <= 0.0
	var fat := 1.0 + 0.045 * float(mini(_blows, 5)) if not preview else 1.0
	if live and state == &"swell":
		var w := _tele.frac() if _tele != null else 1.0
		# it blows itself up in three breaths, and trembles on the last one
		var k := lerpf(0.72, 1.06, Mx.ease(Mx.E.OUT_QUAD, w)) + 0.05 * sin(w * TAU * 2.5)
		var shake := sin(st * 78.0) * (0.6 + 1.6 * smoothstep(0.5, 1.0, w))
		Kit.pic(self, A_BALL, 0, Kit.boil(2, 9.0), Vector2(shake, 0.0), Vector2(k, k))
		Kit.eyes_on(self, 6.5, -62.0, 15.0, 5.6, Kit.Eye.WIDE, Kit.CALM)
		return
	if not preview and G.t < rest_until:           # (stunned or dying as well: the needles are gone)
		var hang := Kit.recoil(self, 0.25) + sin(G.t * 3.0) * 0.03
		Kit.pic(self, A_BALD, 0, 0, Vector2(sin(G.t * 40.0) * 0.5, 0.0), Kit.breathe(0.03, 5.0), hang, 0.0, Pal.LIGHT)
		Kit.eyes_on(self, 8.5, -47.5, 11.0, 4.4, Kit.Eye.BALL, Kit.SHUT if fposmod(st, 0.9) < 0.55 else Kit.CALM)
		return
	var act := Kit.breathe(0.02, 2.4) * Vector2(fat, 1.0 + (fat - 1.0) * 0.4)
	var lean := 0.0
	var at := Vector2.ZERO
	if live and stagger_t <= 0.0:
		var way := signf(_hop_to.x - _hop_from.x) * float(facing) if _hop_to != _hop_from else 0.0
		match state:
			&"hop":
				var u := clampf(st / HOP_AIR, 0.0, 1.0)
				act *= Kit.hop(u, 0.16)
				lean = -way * 0.16 * cos(u * PI)
			_:
				if posted and arrival == &"walk":
					act *= Kit.hop(clampf(z / 15.0, 0.0, 1.0) * 0.5, 0.12)
				else:
					lean = way * 0.16 * Kit.spring(st, 3.0, 7.0)
					act *= Kit.crouch((st - HOP_REST * 0.6) / (HOP_REST * 0.4), 0.1)
				if _full():
					at.x = sin(G.t * 60.0) * 1.0      # holding its breath
		if _grown_t < 0.4:
			act *= Kit.stretch(0.16 * Kit.spring(_grown_t, 3.5, 8.0))
	else:
		lean = Kit.recoil(self, 0.3)
	Kit.pic(self, A_BODY, 0, Kit.boil(3), at, act, lean)
	Kit.eyes_on(self, 4.6, -55.5, 11.0, 4.6, Kit.Eye.BALL, Kit.AUTO if Kit.mood > Kit.ANGRY else (Kit.ANGRY if _blows > 0 or preview or state != &"idle" or fposmod(G.t + Kit.phase, 5.0) > 1.4 else Kit.CALM))
