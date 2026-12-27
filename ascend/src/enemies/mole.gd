extends Enemy
## 땅굴김씨 (mole) — round 16, "he comes up where you stand still". A mole past fifty with a lamp helmet and two shovels for hands.
##
## Loop: on top he waddles to his place round the hero and stays there for a good while (TOP_MIN and more), always in reach
##   DIVE   0.32 s: head first into the floor, his seat and two soles kicking. The red circle (r 58) is on the hero from the
##          first moment and goes with him,
##   UNDER  1.1 s: only a mound of earth is seen, running for the circle. He cannot be hit,
##          LOCK 0.32 s before he comes up the circle stays where it is: whoever keeps walking has left it by then,
##   BURST  both shovels up. Who stands in the circle is thrown out of it,
##   STUCK  1.2 s: up to the hips in his own hole, blinking at the light, + 20 % damage. The moment to hit him,
##   then he climbs out and walks on top again.
## A dive takes a "charge" slot of the director (one mound at a time, two late). Whatever ends it early (a stun, the hero's
## death) brings him up at once where he is: tick() sees to it that he is never left under the floor.

const RING := 128.0              # his place round the hero while he walks on top
const REACH := 360.0             # he dives from this near
const DIVE := 0.32
const UNDER := 1.1
const LOCK := 0.32               # the circle stands still for the last of it: 80 px at the hero's base walk, the circle is 58
const HIT_R := 58.0
const KNOCK := 70.0
const MOUND_SPEED := 470.0
const EARLY := 0.12              # the mound is under the circle this long before he comes out
const BURST := 0.18
const STUCK := 1.2
const STUCK_VULN := 0.2
const CLIMB := 0.3
const TOP_MIN := 2.4             # x Tune.tempo: the least time on top between two dives ...
const TOP_MORE := 1.2            # ... and up to this much more

var _next_at: float = 0.0        # earliest next dive
var _gone: bool = false          # under the floor: cannot be hit, only the mound is drawn
var _tele: Telegraph = null
var _burst_at: float = -9.0
var _stuck_until: float = -9.0   # on the clock, not in the state: a flinch must not free him from his hole
var _due: bool = false           # he still has to climb out of it
var _step: float = 0.0
var _crumb: float = 0.0


func setup() -> void:
	radius = 21.0
	body_h = 70.0
	poise = true
	_next_at = G.t + spawn_delay + SPAWN_TIME + 0.9 + float(seed_id % 11) * 0.13


func tick(dt: float) -> void:
	super.tick(dt)
	if _gone and state != &"under" and not dead:
		_come_up()               # something else took over (a stun, a stare): he is back on top, and can be hit
	if _in_hole():
		push = Vector2.ZERO      # he sits fast


func think(dt: float) -> void:
	match state:
		&"idle":
			_think_top(dt)
		&"dive":
			if _called_off():
				return
			if st >= DIVE:
				_gone = true
				targetable = false
				z = 0.0
				vz = 0.0
				push = Vector2.ZERO
				_crumb = 0.0
				set_state(&"under")
				_fx_floor(3)
		&"under":
			if not _called_off():
				_run_under(dt)
		&"burst":
			if st >= BURST:
				set_state(&"stuck")
		&"stuck":
			if G.t >= _stuck_until:
				_climb()
		&"climb":
			var u := clampf(st / CLIMB, 0.0, 1.0)
			z = sin(u * PI) * 20.0
			if u >= 1.0:
				z = 0.0
				vz = 0.0
				pop_squash(1.24, 0.78)
				set_state(&"idle")


func _think_top(dt: float) -> void:
	if _in_hole():
		set_state(&"stuck")
		return
	if _due:
		_climb()
		return
	if world.player.dead:
		return
	var d := dist_to_player()
	if G.t >= _next_at and d <= REACH and want_token(false, true):
		_dive()
		return
	var px := surround(dt, RING)
	_step += px * 0.16
	if px > 0.3:
		intent = &"close" if d > RING + 60.0 else &"flank"
	elif feint_step(dt):
		intent = &"feint"
		_step += 60.0 * dt * 0.16
	else:
		intent = &"wait"


func plan(c: Telegraph) -> bool:
	c.pos = world.player.position
	c.r = HIT_R
	c.dur = (DIVE + UNDER) * windup_mul()
	c.track_mode = 1
	c.track_until = c.dur - LOCK
	return true


func _dive() -> void:
	var total := DIVE + UNDER
	_tele = warn_circle(world.player.position, HIT_R, total, dmg,
			{"then": _burst, "knock": KNOCK, "track_mode": 1, "track": total * windup_mul() - LOCK})
	face_player()
	set_state(&"dive")
	Sfx.play(&"sheathe", 0.6, 0.7)


## The warning was taken away under him (the hero died): back on top.
func _called_off() -> bool:
	if _tele != null and not _tele.cancelled:
		return false
	_tele = null
	release_token()
	set_state(&"idle")
	return true


## The mound runs for the circle, as fast as it needs to be there a moment before he comes out.
func _run_under(dt: float) -> void:
	var v := _tele.pos - position
	var d := v.length()
	if d > 1.0:
		var left := maxf(_tele.dur - _tele.t - EARLY, dt)
		position += v / d * minf(d, clampf(d / left, 110.0, MOUND_SPEED) * dt)
		if absf(v.x) > 6.0:
			facing = 1 if v.x > 0.0 else -1
	_crumb -= dt
	if _crumb <= 0.0:
		_crumb = 0.17
		G.fx.dust(position, 3, 70.0, -v)


## The circle is full (it has hurt the hero by itself if he stood in it).
func _burst(_landed: bool) -> void:
	if _tele != null:
		position = Mx.clamp_to_rect(_tele.pos, Cfg.ARENA, Cfg.ARENA_PAD)
	_tele = null
	_gone = false
	targetable = true
	release_token()
	_burst_at = G.t
	_stuck_until = G.t + BURST + STUCK
	_due = true
	add_vuln(&"stuck", STUCK_VULN, BURST + STUCK)
	face_player()
	set_state(&"burst")
	pop_squash(0.72, 1.34)
	Sfx.play(&"jump_land", 0.8, 0.7)
	_fx_floor(6)
	G.fx.shake(0.14)


func _climb() -> void:
	_due = false
	_rest()
	set_state(&"climb")
	Sfx.play(&"enemy_leap", 0.3, 0.8)
	G.fx.dust(position, 3)


func _rest() -> void:
	_next_at = G.t + tempo(TOP_MIN + TOP_MORE * G.rng.randf()) * (0.7 if affix == &"swift" else 1.0)


## Up through the floor without a blow.
func _come_up() -> void:
	_gone = false
	targetable = true
	_tele = null
	_rest()
	pop_squash(0.8, 1.22)
	_fx_floor(3)


func _in_hole() -> bool:
	return G.t < _stuck_until and not dead


func on_flinch() -> void:
	if _tele != null:
		_tele = null
		_rest()
	z = 0.0


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle" and _tele != null:
		_tele = null
		_rest()


func on_death(_h: Hit) -> void:
	_gone = false
	_tele = null


func _fx_floor(n: int) -> void:
	G.fx.dust(position, n, 120.0)
	G.fx.shards(position + Vector2(0.0, -8.0), 4, Pal.DARK, 300.0, 6.0)


# ======== LOOK ========
# Five drawings (tools/fx/foes/f_mole.py): on top he waddles on two short legs that are bent here, the belly a beat behind;
# going down, his seat sinks into the hole while the soles kick; under the floor there is the mound and nothing else (no bar, no
# crown over a body that is not there); coming up he shoots out long and thin; stuck, he screws up his eyes and opens them again.

static var A_BODY := Brush.art(&"foes", &"mole")
static var A_DIVE := Brush.art(&"foes", &"mole_dive")
static var A_BURST := Brush.art(&"foes", &"mole_burst")
static var A_STUCK := Brush.art(&"foes", &"mole_stuck")
static var A_HEAP := Brush.art(&"foes", &"mole_heap")
const CROUCH := 0.1              # the first of the dive: he ducks, then he is upside down


func _draw() -> void:
	if not _gone or preview or dying_t >= 0.0:
		super._draw()
		return
	draw_sq = Vector2.ONE
	draw_at = Vector2.ZERO
	Kit.begin(self)
	var up := minf(st / 0.12, 1.0)
	Kit.pic(self, A_HEAP, int(G.t * 13.0) % 3, 0, Vector2(sin(G.t * 40.0) * 1.2, 0.0), Vector2(1.0, up + 0.09 * sin(G.t * 27.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	if live and _in_hole():
		_draw_hole()
		return
	if live and state == &"dive" and st >= CROUCH:
		var u := clampf((st - CROUCH) / (DIVE - CROUCH), 0.0, 1.0)
		var kick := sin(G.t * 44.0)
		Kit.pic(self, A_DIVE, 0, 0, Vector2(kick * 1.5, 0.0), Vector2(1.0 + 0.1 * u, 1.16 - 0.76 * u * u), kick * 0.09)
		return
	var act := Kit.breathe(0.03, 2.6)
	var walk := sin(_step) if live else 0.0
	var lean := Kit.recoil(self, 0.3)
	var rot := 0.0
	var lift := 0.0
	if live:
		match state:
			&"dive":
				var c := clampf(st / CROUCH, 0.0, 1.0)
				act *= Kit.crouch(c, 0.26)
				lean += 0.2 * c
			&"climb":
				act *= Kit.hop(st / CLIMB, 0.24)
				lean -= 0.12
			&"idle":
				# from one foot to the other, the belly swinging after
				rot = cos(_step) * 0.075
				lift = absf(walk) * 1.6
	var hip := -12.0 - lift
	Kit.leg(self, Vector2(-9.0, hip), Vector2(-9.0 + walk * 5.0, -maxf(cos(_step), 0.0) * 3.0 if live else 0.0), 5.0, 1.0)
	Kit.leg(self, Vector2(6.0, hip), Vector2(7.0 - walk * 5.0, -maxf(-cos(_step), 0.0) * 3.0 if live else 0.0), 5.0, 1.0)
	Kit.pic(self, A_BODY, 0, Kit.boil(2, 3.0), Vector2(0.0, -4.5 - lift), act, lean, rot)
	Kit.eyes_on(self, 14.5, -39.5, 8.5, 2.3, Kit.Eye.DOT)


func _draw_hole() -> void:
	var t := G.t - _burst_at
	if t < BURST:
		Kit.pic(self, A_BURST, 0, 0, Vector2.ZERO, Kit.stretch(0.16 * Kit.spring(t, 5.0, 9.0)))
		Kit.eyes_on(self, 15.0, -46.0, 9.0, 2.6, Kit.Eye.DOT)
		return
	# down on his elbows with a bump; then he pants, and pulls once or twice
	t -= BURST
	var pull := maxf(0.0, sin(t * 9.0)) * smoothstep(0.45, 0.8, t)
	var act := Kit.stretch(-0.2 * Kit.spring(t, 3.6, 7.0) + 0.05 * sin(t * 12.0) + 0.1 * pull)
	Kit.pic(self, A_STUCK, 0, Kit.boil(2, 5.0), Vector2(sin(G.t * 38.0) * 1.1 * pull, 0.0), act, Kit.recoil(self, 0.2))
	# the light hurts: shut, half open, shut
	var m := Kit.AUTO
	if Kit.mood == Kit.CALM:
		m = Kit.SHUT if fposmod(t, 0.42) < 0.24 else Kit.CALM
	Kit.eyes_on(self, 14.0, -27.5, 11.0, 4.6, Kit.Eye.SLEEPY, m)
