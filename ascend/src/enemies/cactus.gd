extends Enemy
## 건들지마 (cactus, round 14) — a cactus in a pot, in a bad mood. Skill tested: COUNTING your own blows.
## It never attacks anybody. It hops after the hero in its pot and stands about right next to him, in the way; one who runs it does
## not run after, it plants itself where he will come past (Enemy.way_in). But every blow it takes makes it a little fatter, and
## the NEEDLES come on the 4th (a leader's and an elite's on the 6th), or as soon as it has lost a quarter of its health in one go:
##   it swells up like a ball for SWELL seconds over a full circle of SWELL_R   → stop hitting, walk out
##   the circle bursts, and eight needles fly on a little way, slowly, up to REACH from it. Eight strokes standing
##   out from the rim of the circle show where they will fly   → stand between two of them
##   (one who struck it in passing and ran on: it holds its breath until he is about to come past again, BIDE seconds at most)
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
const BIDE := 4.0                # full, and he is running about somewhere else: so long it waits for him
const HOLD_BREATH := 0.6         # full: so long after every further blow it cannot be staggered
const HOP_AIR := 0.34
const HOP_REST := 0.3
const STAND := 84.0              # how close it comes: as near as a bad mood allows

var rest_until: float = 0.0      # bald until then
var _blows: int = 0
var _stack: float = 0.0
var _next_at: float = 0.0        # no burst before
var _ask_at: float = 0.0
var _bide_t: float = 0.0         # seconds it has been waiting for him, full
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
				_bide_t += dt
				if _bide_t > BIDE or not on_the_run() or position.distance_to(mark(wind_of(SWELL))) <= SWELL_R:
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
	var run := on_the_run()
	var v := way_in(STAND * 0.5) - position if run else to_player()
	var d := v.length()
	var step := move_speed() * (HOP_AIR + HOP_REST)
	if d > STAND + 16.0:
		_hop_why = &"close"
		step = minf(step, d - STAND)
	elif run:
		return                                    # it stands in his way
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
	_bide_t = 0.0
	turns += 1                                    # (no token, so nobody counts it for it: Enemy.ahead)
	_tele = warn_circle(position, SWELL_R, SWELL, dmg, {"heavy": true, "knock": KNOCK, "then": _burst})
	G.fx.lane(_fx_ways, SWELL)
	armor_until = maxf(armor_until, _tele_end())  # nobody talks it out of it any more (a stun does)
	set_state(&"swell")
	Sfx.play(&"fuse", 0.4, 1.5)


func _tele_end() -> float:
	return G.t + _tele.dur + 0.03


func apply_hit(h: Hit) -> void:
	super.apply_hit(h)
	if dead or h.quiet() or state == &"swell" or G.t < rest_until:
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
	G.fx.ring(position, 20.0, SWELL_R, 0.18, Pal.ENEMY, 5.0, 1.0)
	G.fx.shake(0.12)
	Sfx.play(&"shield_break", 0.4, 1.5)


## Where each needle will fly: a short stroke out from the rim. (They hurt beyond the circle: whoever walked out of it has to
## know between which two to stand.)
func _fx_ways(ci: CanvasItem, _u: float) -> void:
	if dead or _tele == null or _tele.cancelled:
		return
	for i in NEEDLES:
		var way := _way(i)
		Brush.line(ci, A_WAY, i % 3, 0, _tele.pos + way * (SWELL_R + 5.0), _tele.pos + way * (SWELL_R + 35.0), 13.0, Pal.DANGER, Brush.FLAT)


## Where needle `i` flies.
static func _way(i: int) -> Vector2:
	return Mx.dir(TAU * (float(i) + 0.5) / float(NEEDLES) + 0.09 * float(i % 3))


func on_flinch() -> void:
	z = 0.0


func stun(sec: float) -> void:
	super.stun(sec)
	if stun_t > 0.0 and telegraphs.is_empty():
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


# ======== LOOK ========
# Two things that could not be less alike: a pot, heavy and hard, which only tips over on its rim and rocks until it stands; and a plant, soft and
# heavy at the top, which swings in it. The pot has no legs: the PLANT does the hopping. It leans away, makes itself short, throws itself forward
# and pulls the pot after it; the pot comes down on its edge, and the plant goes on over the rim and back.
#   each blow   the plant is knocked over the rim, the pot rocks, and it is a gulp fatter — whoever looks at it can count
#   full        it holds its breath, the pot rattles
#   swell       it sucks itself thin, and then in three gulps it is a ball with all its needles up, eyes wide open
#   bald        no needle left but one, all grey gone out of it: it flops over the rim, shivers, looks who has seen it
#   again       it squeezes ... pop: the needles are back
#   alone       now and then it bristles, for no reason

static var A_WAY := Brush.art(&"base", &"streak")
static var A_BODY := Brush.art(&"foes", &"cactus")
static var A_POT := Brush.art(&"foes", &"cactus_pot")
static var A_BALL := Brush.art(&"foes", &"cactus_ball")
static var A_BALD := Brush.art(&"foes", &"cactus_bald")
static var A_NEEDLE := Brush.art(&"foes", &"cactus_needle")
static var _needle_look: Callable = _draw_needle


## A needle in the air: solid danger red, exactly where it points.
static func _draw_needle(pr: Projectile) -> void:
	Brush.put(pr, A_NEEDLE, int(G.rt * 12.0) % 2, 0, Vector2(0.0, -pr.height), pr.vel.normalized(), Kit.PIC * 1.15, Pal.DANGER, Brush.FLAT)


const ROOT := 22.0               # px over the floor: where the plant sits in the pot
const RIM := 9.5                 # half of the pot's foot: the corner it tips over

# (each: x = where it is, y = how fast it goes; _swing)
var _lean := Vector2.ZERO        # the plant's top over its root, px per px
var _tall := Vector2.ZERO        # how much longer than itself it is
var _tip := Vector2.ZERO         # the pot, radians
var _fat := Vector2.ZERO         # what the blows have done to it
var _hurt_seen: float = -9.0
var _was: StringName = &""       # the state it was drawn in last


## A thing that hangs on something and comes after it. s.x = where it is, s.y = its speed; k = how hard it is pulled to `to`, c = how soon it is still.
static func _swing(s: Vector2, to: float, k: float, c: float, dt: float) -> Vector2:
	var n := 1 if dt <= 0.017 else ceili(dt / 0.017)
	var h := dt / float(n)
	for i in n:
		s.y += ((to - s.x) * k - s.y * c) * h
		s.x += s.y * h
	return s


func draw_body() -> void:
	Kit.begin(self)
	var dt := Kit.mo._dt if Kit.mo != null else 0.0
	var alive := not preview and dying_t < 0.0
	var live := alive and stun_t <= 0.0 and stagger_t <= 0.0
	var bare := not preview and G.t < rest_until           # (stunned or dying as well: the needles are gone)
	var ball := false
	var lean := 0.0                  # what the plant and the pot want to do
	var tall := 0.0
	var tip := 0.0
	var k_l := 170.0                 # the plant: how stiff it is, and how soon it is still
	var c_l := 8.0
	var k_t := 420.0
	var at := Vector2.ZERO
	var act := Kit.breathe(0.022, 2.2)
	var eye := Kit.AUTO
	var way := 0.0
	if _hop_to != _hop_from:
		way = (_hop_to.x - _hop_from.x) / _hop_from.distance_to(_hop_to) * Kit.side
	var up := z > 1.0
	if bare:
		var t := BALD - (rest_until - G.t)
		var left := rest_until - G.t
		# it hangs over its rim, and once in a while a shiver runs through it
		lean = 0.13
		k_l = 95.0
		c_l = 4.6
		var cold := fposmod(t - 0.5, 0.62)
		if t > 0.5 and cold < 0.24:
			at.x = sin(t * 55.0) * 0.9
		act = Kit.breathe(0.03, 5.0)
		eye = Kit.CALM if (t > 0.62 and t < 0.86) or (t > 1.06 and t < 1.2) else Kit.SHUT
		if left < 0.2 and live:
			var q := 1.0 - left / 0.2
			tall = -0.2 * q
			lean = 0.02
			k_l = 260.0
			at.x = sin(t * 80.0) * 1.3 * q
			eye = Kit.SHUT
	elif live and state == &"swell":
		var w := _tele.frac() if _tele != null else 1.0
		c_l = 14.0
		if w < 0.13:
			tall = 0.16                                    # in goes the air ...
			act *= Vector2(1.0 - 0.9 * w, 1.0)
		else:
			ball = true
			# ... three gulps, each one a jump and a wobble
			var g := (w - 0.13) / 0.24
			var n := minf(floorf(g), 2.0)
			var k := 0.5 + 0.18 * n + 0.18 * (1.0 - Kit.spring((g - n) * 0.24 * SWELL, 7.0, 17.0))
			k *= 1.0 - 0.07 * smoothstep(0.93, 1.0, w)
			var full := smoothstep(0.45, 1.0, w)
			at.x = sin(st * 78.0) * (0.4 + 1.8 * full)
			tip = 0.055 * sin(st * 41.0) * (0.3 + full)
			act = Vector2(k * (1.0 + 0.03 * sin(st * 47.0) * full), k * 1.0)
	elif live and (state == &"hop" or (posted and arrival == &"walk")):
		var u := clampf(st / HOP_AIR, 0.0, 1.0)
		if state != &"hop":
			u = 1.0 - fposmod((post - position).length() / 40.0, 1.0)
			way = Kit.mo.dir.x * Kit.side
		# the plant first, the pot after it; then the pot swings through under it and comes down first
		lean = way * lerpf(0.42, -0.24, smoothstep(0.16, 0.7, u))
		tall = 0.2 * (1.0 - smoothstep(0.1, 0.5, u)) + 0.07 * smoothstep(0.55, 0.9, u)
		tip = way * 0.3 * cos(minf(u * 1.15, 1.0) * PI)
		k_l = 420.0
		c_l = 22.0
	elif live:
		if _full():
			# holding its breath
			at.x = sin(G.t * 60.0) * 1.0
			tip = 0.03 * sin(G.t * 37.0)
			tall = 0.05
		elif posted:
			# it sulks: a look, a sway; every so often it turns up its nose at him, stays like that, and comes swinging back
			lean = 0.06 * sin(G.t * 1.5 + Kit.phase * 2.0)
			var pout := fposmod(G.t + Kit.phase * 3.1, 3.6 + float(seed_id % 5) * 0.5)
			if pout > 0.6 and pout < 1.5:
				lean = -0.2 * (Kit.look.x if absf(Kit.look.x) > 0.2 else 1.0)
				tall = 0.06
				k_l = 90.0
			var c := fposmod(G.t + Kit.phase * 2.3, 4.4 + float(seed_id % 7) * 0.4)
			if c < 0.3:
				at.x = sin(c * 74.0) * 1.2                 # it bristles
				tall = 0.07
		else:
			# away from where it is going to hop, and down
			if _hop_why != &"flank":
				way = Kit.look.x
			var q := smoothstep(HOP_REST * 0.42, HOP_REST, st)
			lean = -way * 0.3 * q
			tall = -0.17 * q
			if q > 0.0:
				k_l = 330.0
				c_l = 20.0
	elif alive and stun_t > 0.0:
		# round and round, the pot from one edge of its foot to the other
		var a := G.t * 3.6 + Kit.phase
		lean = 0.34 * sin(a - 0.7)
		tip = 0.1 * sin(a)
		tall = -0.05
	elif alive:
		lean = Kit.recoil(self, 0.2)
	if dt > 0.0:
		if state != _was:
			if _was == &"hop" and not up:
				# down: the pot stops dead, the plant does not
				_lean.y += way * 3.4
				_tall.y -= 2.2
				_tip.y += way * 2.0
			elif state == &"bald" and _was == &"swell":
				_lean = Vector2(-0.1, 6.5)
				_tip.y -= 3.6
			_was = state
		if G.t < hurt_until and hurt_until != _hurt_seen and dying_t < 0.0:
			_hurt_seen = hurt_until
			var d := clampf(hurt_dir.x * Kit.side * 1.4, -1.0, 1.0)
			_lean.y += 5.5 * d
			_tip.y += 3.4 * d
			_tall.y -= 1.6
		_lean = _swing(_lean, lean, k_l, c_l, dt)
		_tall = _swing(_tall, tall, k_t, 17.0, dt)
		_tip = _swing(_tip, tip, 520.0, 13.0 if not up else 24.0, dt)
		_fat = _swing(_fat, 0.05 * float(mini(_blows, 5)) if not bare else 0.0, 260.0, 10.0, dt)
		_lean.x = clampf(_lean.x, -0.6, 0.6)
		_tip.x = clampf(_tip.x, -0.34, 0.34)
	if not ball:
		act *= Kit.stretch(_tall.x) * Vector2(1.0 + _fat.x, 1.0 + _fat.x * 0.4)
		if _grown_t < 0.5 and not bare:
			act *= Kit.stretch(0.2 * Kit.spring(_grown_t, 4.0, 8.0))
	# the pot stands on its foot, or tips over the corner of it; turning round it gives a little jump
	var r := _tip.x
	if not up:
		var corner := Vector2(RIM if r > 0.0 else -RIM, 0.0)
		at += corner - corner.rotated(r)
		if Kit.mo != null and Kit.mo._turn < Kit.mo._turn_t:
			at.y -= 5.0 * sin(Kit.mo._turn / Kit.mo._turn_t * PI)
	var root := at + Vector2(0.0, -ROOT).rotated(r)
	if ball:
		Kit.pic(self, A_BALL, 0, Kit.boil(2, 9.0), root, act, _lean.x * 0.5, r * 0.5)
		Kit.eyes_on(self, 6.5, -40.0, 15.0, 5.6, Kit.Eye.WIDE, Kit.CALM)
	elif bare:
		Kit.pic(self, A_BALD, 0, 0, root, act, _lean.x, r * 0.6, Pal.LIGHT)
		Kit.eyes_on(self, 8.5, -25.5, 11.0, 4.4, Kit.Eye.BALL, eye if Kit.mood < Kit.SHUT else Kit.mood)
	else:
		Kit.pic(self, A_BODY, 0, Kit.boil(3), root, act, _lean.x, r * 0.6)
		var cross := _blows > 0 or preview or state != &"idle" or fposmod(G.t + Kit.phase, 5.0) > 1.4
		Kit.eyes_on(self, 4.6, -33.5, 11.0, 4.6, Kit.Eye.WIDE if state == &"swell" else Kit.Eye.BALL, Kit.AUTO if Kit.mood > Kit.ANGRY else (Kit.ANGRY if cross and state != &"swell" else Kit.CALM))
	Kit.free = true
	Kit.prop(self, A_POT, 0, 0, at, Vector2.RIGHT.rotated(r))
	Kit.free = false


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_blows", &"_stack", &"_hop_why", &"_bide_t"]
const KEPT_T: Array[StringName] = [&"rest_until", &"_next_at", &"_ask_at"]          # moments
const KEPT_P: Array[StringName] = [&"_hop_from", &"_hop_to"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
	if state == &"swell" and _tele != null:
		G.fx.lane(_fx_ways, _tele.dur - _tele.t)
