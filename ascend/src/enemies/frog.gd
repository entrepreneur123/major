extends Enemy
## 메롱개구리 (frog) — wide, flat, never in a hurry, and its tongue is always out a little. Skill tested: leave a NARROW line
## in time, sideways; whoever is caught is not beaten up, he is fetched.
## Loop: long lazy hops to its place round the hero, a blink there (one eye, then the other) → its mouth opens wider than itself
##   and a thin lane of LANE_LEN x LANE_W lies in front of it for WINDUP s → the tongue shoots down it and is at its end exactly
##   when the lane fires (the lane is the hit, once):
##     it HITS   a small wound, and the hero is dragged to within arm's length: an ordinary knock-back, only towards the frog, so
##               walls, armour and shields hold as they always do. It gulps, pleased with itself (GULP s);
##     it MISSES the tongue lies on the floor for STUCK s. The frog holds on to it with all four feet and cannot do anything else:
##               it takes a quarter more damage now, and a blow does not end that moment (the tongue only stretches).
## To beat it: one step out of the lane, then go and hit it while it tugs.
## In a crowd it hangs back behind the others: its lane is longer than their reach.

const LANE_LEN := 280.0
const LANE_W := 34.0
const LANE_END := 12.0           # the lane stops this far inside the court's edge
const START_R := 246.0           # it opens its mouth at a hero this near
const WINDUP := 0.64
const LEAD := 0.5                # share of the wind-up the lane is laid ahead of a walking hero (x smart())
const LEAD_MAX := 60.0
const OUT_T := 0.06              # the tongue is on its way for this long and arrives with the lane's end
const PULL_TO := 66.0            # so near he is fetched (centre to centre) ...
const PULL_MIN := 36.0           # ... a shorter way than this is a plain bump, away from it
const PULL_MAX := 230.0
const REEL := 0.12               # the empty tongue is back in this long
const GULP := 0.75
const STUCK := 0.95
const STUCK_VULN := 0.25
const COOLDOWN := 2.3            # x Tune.tempo, counted from the shot
const HOP_T := 0.6
const HOP_H := 44.0
const HOP_FAR := 150.0
const RING := 168.0              # its place round the hero is this far from him

var _hop_from: Vector2
var _hop_to: Vector2
var _hop_t: float = HOP_T
var _hop_why: StringName = &"close"
var _pause: float = 0.6          # it sits this long between two hops (by seed, and never twice the same)
var _side: float = 1.0           # which way it strolls when it has nowhere to go
var _aim: Vector2 = Vector2.RIGHT
var _len: float = LANE_LEN
var _tele: Telegraph = null
var _next_at: float = 0.0
var _shot_at: float = -9.0       # when the tongue last arrived
var _tip: Vector2                # where its end is, on the floor
var _held_until: float = -9.0    # he hangs on it until then
var _stuck_until: float = -9.0   # it lies on the floor until then
var _back_at: float = -9.0       # it began to come home


func setup() -> void:
	radius = 25.0
	body_h = 38.0
	poise = true
	_side = 1.0 if seed_id % 2 == 0 else -1.0
	_pause = 0.35 + float(seed_id % 11) * 0.05
	_next_at = G.t + spawn_delay + SPAWN_TIME + 0.4 + float(seed_id % 7) * 0.12


func think(dt: float) -> void:
	match state:
		&"idle":
			if G.t < _stuck_until:
				set_state(&"stuck")          # struck while it tugs: it is still stuck
				return
			_think_idle(dt)
		&"hop":
			intent = _hop_why
			var u := clampf(st / _hop_t, 0.0, 1.0)
			position = _hop_from.lerp(_hop_to, u)
			z = sin(u * PI) * HOP_H * clampf(_hop_from.distance_to(_hop_to) / HOP_FAR, 0.4, 1.0)
			vz = 0.0
			if u >= 1.0:
				z = 0.0
				pop_squash(1.24, 0.72)
				_pause = 0.42 + float((seed_id + int(G.t * 13.0)) % 9) * 0.06
				set_state(&"idle")
			separate(dt)
		&"gape":
			if _tele == null or _tele.cancelled:
				# the warning was taken away (the hero fell, the round is over): the mouth closes
				_tele = null
				release_token()
				set_state(&"idle")
		&"stuck":
			if G.t >= _stuck_until:
				_come_home()
				pop_squash(1.3, 0.74)
				set_state(&"idle")
		&"gulp":
			if st >= GULP:
				set_state(&"idle")


func _think_idle(_dt: float) -> void:
	intent = _hop_why
	var v := to_player()
	var d := v.length()
	if st > 0.12:
		face_player()
	if G.t >= _next_at and d <= START_R and not world.player.dead and st >= 0.2:
		_line_up(v)
		if want_token():
			_open()
			return
		_hop_why = &"lane"
	if st < _pause:
		return
	# not its turn: a hop to its own place in the ring, or a stroll along it. It never sits for long.
	var to := v
	var far := minf(HOP_FAR, d - RING)
	_hop_why = &"close"
	if far < 40.0:
		to = ring_move(RING, 0.4 * smart())
		far = 96.0 * to.length()
		_hop_why = &"flank"
		if far < 30.0:
			to = Vector2(-v.y, v.x) * _side
			far = 58.0
			_hop_why = &"prowl"
	var at := Mx.clamp_to_rect(position + to.normalized() * far, Cfg.ARENA, Cfg.ARENA_PAD)
	if at.distance_to(position) < 20.0:
		_side = -_side                    # the wall: the other way round, next time
		at = Mx.clamp_to_rect(position + (world.player.position - position).normalized() * 60.0, Cfg.ARENA, Cfg.ARENA_PAD)
	_hop_from = position
	_hop_to = at
	_hop_t = HOP_T * clampf(speed / maxf(move_speed(), 1.0), 0.55, 1.6) * clampf(at.distance_to(position) / HOP_FAR, 0.6, 1.0)
	if absf(at.x - position.x) > 8.0:
		face_to(at.x - position.x)
	set_state(&"hop")


## Which way its mouth will point: at the hero, a little ahead of one who walks, and no further than the court goes.
func _line_up(v: Vector2) -> void:
	var a := v + (world.player.vel * (WINDUP * LEAD * smart())).limit_length(LEAD_MAX)
	_aim = a.normalized() if a.length() > 30.0 else (v.normalized() if v.length() > 1.0 else Vector2(facing, 0.0))
	_len = LANE_LEN
	var lo := Cfg.ARENA.position + Vector2(LANE_END, LANE_END)
	var hi := Cfg.ARENA.end - Vector2(LANE_END, LANE_END)
	if absf(_aim.x) > 0.001:
		_len = minf(_len, ((hi.x if _aim.x > 0.0 else lo.x) - position.x) / _aim.x)
	if absf(_aim.y) > 0.001:
		_len = minf(_len, ((hi.y if _aim.y > 0.0 else lo.y) - position.y) / _aim.y)
	_len = maxf(_len, 40.0)


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.STRIP
	c.pos = position
	c.dir = _aim
	c.length = _len
	c.width = LANE_W
	c.dur = WINDUP * windup_mul()
	return true


func _open() -> void:
	_face(_aim)
	_tip = position + _aim * _len
	_tele = warn_strip(position, _aim, _len, LANE_W, WINDUP, dmg, {"on_fire": _lick})
	_next_at = G.t + WINDUP + tempo(COOLDOWN)
	set_state(&"gape")
	Sfx.play(&"enemy_leap", 0.45, 0.55)


func _face(d: Vector2) -> void:
	if absf(d.x) > 0.1:
		face_to(d.x)


## The lane fires: what stands in it hangs on the tongue.
func _lick(t: Telegraph) -> void:
	_tele = null
	release_token()
	_shot_at = G.t
	_tip = t.tip()
	var pl := world.player
	var caught := false
	if not pl.dead and t.contains(pl.position, Cfg.PLAYER_RADIUS):
		var v := position - pl.position
		var way := minf(v.length() - PULL_TO, PULL_MAX)
		if way >= PULL_MIN:
			# the blow comes from behind him: that is all the pulling there is
			caught = world.hurt_player(dmg, pl.position - v.normalized() * 30.0, way)
		else:
			caught = world.hurt_player(dmg, position, PULL_MIN)
		if caught and pl.push != Vector2.ZERO and way >= PULL_MIN:
			_held_until = G.t + sqrt(2.0 * way / KNOCK_DECEL) + 0.02
	if caught:
		_tip = pl.position
		set_state(&"gulp")
		if _held_until < G.t:
			_come_home()
		Sfx.play(&"keg_kick", 0.5, 1.35)
	else:
		_stuck_until = G.t + STUCK
		add_vuln(&"tongue", STUCK_VULN, STUCK)
		set_state(&"stuck")
		G.fx.dust(_tip, 3, 80.0)
	Sfx.play(&"thrust", 0.7, 0.8)


func tick(dt: float) -> void:
	super.tick(dt)
	if z > 0.0 and state == &"idle" and not posted:
		z = maxf(0.0, z - 420.0 * dt)        # struck, stunned or stared at in the middle of a hop: it comes down
	if _held_until > 0.0 and not dead:
		_tip = world.player.position
		if G.t >= _held_until:
			_held_until = -9.0
			_come_home()


func _come_home() -> void:
	_back_at = G.t
	_stuck_until = -9.0


func on_flinch() -> void:
	_tele = null


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		_tele = null


# ======== LOOK ========
# Seen from the front it is one wide mouth with knees, and the end of its tongue hangs out of the corner and swings with all it does (_loll).
#   hops      three pictures: off, one long line from toe to nose; up there with the legs coming along later; down, both arms out for the floor
#   sits      lands on its hands, the bottom comes after it. Its throat goes, it blinks with one eye after the other, or it licks one of them
#   gapes     with its mouth open the head lies on its own neck; it draws back like a sling
#   caught    leans back and hauls him in; then he ... the tongue goes down in one piece, and it licks its lips
#   missed    hangs there with its mouth open, sees what it has done; a small tug, a tug, and one with all four feet; then it comes, and how
# The tongue is laid from the mouth along the lane point by point (Brush.lay), the club at its end is a drawing of its own; both are
# red only while they fly.

static var A_SIT := Brush.art(&"foes", &"frog")
static var A_LEAP := Brush.art(&"foes", &"frog_leap")      # 0 off, 1 in the air, 2 down again
static var A_MAW := Brush.art(&"foes", &"frog_maw")
static var A_TUG := Brush.art(&"foes", &"frog_tug")
static var A_LICK := Brush.art(&"foes", &"frog_lick")
static var A_TONGUE := Brush.art(&"foes", &"frog_tongue")
static var A_TIP := Brush.art(&"foes", &"frog_tip")
static var _pts := PackedVector2Array()
const PTS := 13
const TONGUE_W := 14.0
const FALL := 0.42               # so long it is on its back when the tongue has come loose
const SMACK := 0.1               # and then it has it in its face
var _loll := Man.Lag.new(3.1, 0.24)      # how the end of the tongue hangs (radians; + = behind it)
var _wob := Man.Lag.new(2.8, 0.24)       # how far a blow or a landing has tipped it
var _late_at: float = -9.0
var _late_dt: float = -1.0
var _hit_seen: float = -9.0
var _flew: float = -9.0                  # when it was last in the air
var _hung: float = -9.0                  # when it last hung on to its tongue, and which way it looked
var _hung_side: float = 1.0


## It is as deep as it is wide: turning round it never gets thin as a card.
func face_w() -> float:
	var w := super.face_w()
	if _hung > _back_at - 0.1 and _hung > 0.0 and state == &"idle" and not preview:
		# (on its back it does not turn round: that comes with sitting up)
		w = lerpf(_hung_side, w, smoothstep(FALL - 0.13, FALL, G.t - _back_at))
	return signf(w) * lerpf(0.55, 1.0, absf(w))


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	_late_dt = G.t - _late_at if not preview else -1.0
	if _late_dt > 0.25:
		_late_dt = -1.0
	_late_at = G.t
	if live and hurt_until > _hit_seen + 0.02:
		_hit_seen = hurt_until
		if hurt_until > G.t:
			_wob.v += 5.0 * hurt_dir.x * Kit.side
			_loll.v -= 20.0 * hurt_dir.x * Kit.side
	var free := live and stagger_t <= 0.0 and stun_t <= 0.0
	if live and G.t < _stuck_until:
		_draw_tug()
	elif free and state == &"gape" and _tele != null:
		_draw_gape()
	elif free and state == &"hop" and st > _hop_t * 0.03 and st < _hop_t * 0.96:
		_draw_leap(clampf(st / _hop_t, 0.0, 1.0))
	elif live and _held_until > 0.0:
		_draw_haul()
	elif free and _hung > _back_at - 0.1 and G.t - _back_at < FALL and state == &"idle":
		_draw_fall(G.t - _back_at)
	else:
		_draw_sit(live, free)


func _draw_sit(live: bool, free: bool) -> void:
	var act := Kit.breathe(0.03, 2.2)
	var at := Vector2(0.0, 0.0)
	var rot := 0.0
	var loll := 0.12 * sin(Kit.t * 1.7 + Kit.phase)
	var long := 1.0
	var mood := Kit.AUTO
	var licks := false
	var home := G.t - _back_at
	if live:
		# (round it goes in one small hop on the spot)
		at.y -= 9.0 * (1.0 - absf(mo.face))
	if live and stun_t > 0.0:
		var w := G.t * 4.4 + Kit.phase
		rot = 0.12 * sin(w)
		at.x = 3.0 * sin(w)
		act = Kit.stretch(-0.07 + 0.04 * cos(w * 2.0))
		loll = -0.5 * sin(w - 0.9)
		long = 1.3
	elif free and state == &"hop":
		# down on its haunches, and off
		act *= Kit.crouch(1.0 - st / _hop_t * 20.0, 0.24)
	elif free and state == &"gulp":
		# it goes down in one piece ...
		var s := home - REEL
		if s < 0.0:
			act *= Kit.stretch(-0.12)
			rot = -0.1
		else:
			act *= Kit.stretch(0.4 * Kit.spring(s, 2.5, 4.8))
			mood = Kit.SHUT
			if s > 0.2:
				# ... and it licks its lips, from one end to the other: that is a long way
				loll = 1.25 * sin((s - 0.2) * 15.0)
				long = 1.15
				at.x = 1.6 * sin((s - 0.2) * 15.0)
	elif free and state == &"idle" and live:
		var s := G.t - _flew
		if s < 0.6:
			# it lands on its hands, the bottom comes after it
			rot = 0.24 * exp(-9.0 * s) * cos(s * 17.0)
			at.y -= 30.0 * absf(rot)
		if not posted:
			act *= Kit.crouch((st - _pause * 0.68) / (_pause * 0.32), 0.24)
		var q := st if st < 1.0 else fposmod(st, 2.6)
		if (int(absf(_hop_to.x) + absf(_hop_to.y)) + seed_id) % 3 == 0 and q > 0.14 and q < 0.46 and (posted or _pause > 0.5):
			# something in its eye? It has a tongue for that
			licks = true
			var out := smoothstep(0.14, 0.24, q) * (1.0 - smoothstep(0.36, 0.46, q))
			loll = -2.85 * minf(out * 2.0, 1.0)
			long = 1.0 + 0.4 * out
			rot -= 0.05
		else:
			# now and then its throat goes: two croaks nobody hears
			var c := fposmod(Kit.t + Kit.phase * 4.0, 3.7)
			if c < 0.5:
				act *= Kit.stretch(0.1 * absf(sin(c * TAU)))
	Kit.pic(self, A_SIT, 0, Kit.boil(2), at, act, Kit.recoil(self), rot + _late(_wob, 0.0))
	_eyes(3.2, -28.6, 30.0, 6.6, mood, licks)
	if live and home < REEL:
		_draw_tongue(Kit.on(15.0, -8.0), _tip, 0.0, home)
		_loll.v = 16.0
	else:
		_hang(Kit.on(15.0, -10.6), loll + rot, long, 7.0 if licks else 3.1)


## The end of the tongue that never goes in, from the corner of the mouth: `a` = where it would like to hang, `k` = how much of it
## is out, `hz` = how quickly it gets there.
func _hang(m: Vector2, a: float, k: float = 1.0, hz: float = 3.1) -> void:
	_loll.hz = hz
	Kit.free = true
	Kit.prop(self, A_LICK, 0, 0, m, Vector2.from_angle(_late(_loll, a)), k)
	Kit.free = false


func _late(l: Man.Lag, to: float) -> float:
	if _late_dt < 0.0:
		l.x = to
		l.v = 0.0
		return to
	return l.to(to, _late_dt)


## Up, over and down: at both ends it is long, in between it lies on the air.
func _draw_leap(u: float) -> void:
	_flew = G.t
	var f := 0 if u < 0.34 else (1 if u < 0.64 else 2)
	var rot := lerpf(-0.36, 0.0, smoothstep(0.1, 0.5, u)) + 0.36 * smoothstep(0.5, 0.95, u)
	rot *= lerpf(0.4, 1.0, absf(mo.face))
	var act := Kit.stretch(-0.12 * absf(cos(u * PI)) + 0.06 * sin(u * PI))
	Kit.pic(self, A_LEAP, f, 0, Vector2(0.0, 6.0), act, 0.0, rot + _late(_wob, 0.0))
	if f == 0:
		_eyes(27.0, -36.8, 21.0, 6.2)
	else:
		_eyes(21.5, -40.6, 21.0, 6.2)
	# (it streams: down and back while it rises, up behind it while it falls)
	_hang(Kit.on(29.0, -24.6) if f > 0 else Kit.on(33.0, -21.4), lerpf(0.8, 2.2, smoothstep(0.35, 0.85, u)), 1.0)


## The mouth comes open in two goes; in the last moment the tongue is already on its way.
func _draw_gape() -> void:
	var w := _tele.frac()
	var tilt := clampf(atan2(_aim.y, maxf(absf(_aim.x), 0.3)), -0.7, 0.6)
	var open := smoothstep(0.0, 0.16, w) * (0.86 + 0.14 * smoothstep(0.55, 0.7, w))
	# it draws back like a sling, slowly and then hard, and fills up; with the tongue the whole head goes forward again
	var back := Mx.ease(Mx.E.IN_OUT_QUAD, clampf((w - 0.1) / 0.8, 0.0, 1.0))
	var go_t := clampf(1.0 - (_tele.dur - _tele.t) / OUT_T, 0.0, 1.0)
	back *= 1.0 - go_t
	var act := Vector2(lerpf(1.2, 1.0, open), lerpf(0.62, 1.0, open)) * Kit.stretch(0.13 * back - 0.12 * go_t + 0.02 * sin(G.t * 46.0) * smoothstep(0.75, 1.0, w))
	Kit.pic(self, A_MAW, 0, 0, Vector2(-9.0 * back + 7.0 * go_t, 0.0), act, -0.2 * back + 0.16 * go_t, tilt * 0.42 * open - 0.13 * back + 0.1 * go_t)
	_eyes(-13.0, -50.6, 22.0, 6.6)
	var left := _tele.dur - _tele.t
	if left < OUT_T:
		_draw_tongue(Kit.on(10.0, -14.0), position + _aim * (_len * (1.0 - left / OUT_T)), 1.0)


## He hangs on it: it leans back and takes in the line, hand over hand.
func _draw_haul() -> void:
	var s := G.t - _shot_at
	var pull := smoothstep(0.02, 0.12, s)
	Kit.pic(self, A_TUG, 0, 0, Vector2(-7.0 * pull, 0.0), Kit.stretch(0.1 * pull), 0.12 * (1.0 - pull), -0.3 * pull + 0.05 * sin(s * 40.0) * pull + _late(_wob, 0.0))
	_eyes(-10.5, -39.0, 21.0, 6.4, Kit.ANGRY if Kit.mood == Kit.CALM else Kit.AUTO)
	_draw_tongue(Kit.on(19.0, -24.0), _tip, 0.0)


## Nobody there. It hangs over with its mouth open, looks at the thing out there; then it is a small tug, a tug, and all four feet.
func _draw_tug() -> void:
	var s := STUCK - (_stuck_until - G.t)
	_hung = G.t
	_hung_side = float(facing)
	if s < 0.09:
		var u := s / 0.09
		var tilt := clampf(atan2(_aim.y, maxf(absf(_aim.x), 0.3)), -0.7, 0.6)
		Kit.free = true
		Kit.pic(self, A_MAW, 0, 0, Vector2(8.0, 0.0), Kit.stretch(-0.14 + 0.06 * u), 0.2, tilt * 0.42 + 0.14 - 0.06 * u)
		Kit.free = false
		_eyes(-13.0, -50.6, 22.0, 6.6)
		_draw_tongue(Kit.on(10.0, -14.0), _tip, 1.0 if s < 0.05 else 0.0, -1.0, u * 0.6)
		return
	# each tug: quickly taut, a little longer than it is good for it, and it gives in
	var pull := 0.45 * _heave(s, 0.27, 0.4) + 0.75 * _heave(s, 0.44, 0.6) + _heave(s, 0.63, STUCK + 0.2)
	var last := smoothstep(0.66, STUCK, s)
	var shake := sin(G.t * 74.0) * (0.4 * pull + 1.5 * last)
	# (the feet slip a bit towards the tongue, and dig in again further back)
	Kit.pic(self, A_TUG, 0, 0, Vector2(5.0 - 9.0 * pull - 5.0 * last + shake, 0.0), Kit.stretch(-0.08 + 0.15 * pull + 0.08 * last), Kit.recoil(self),
			0.14 - 0.42 * pull - 0.16 * last + _late(_wob, 0.0))
	var sees := s < 0.27 and Kit.mood == Kit.CALM
	if sees:
		Kit.eyes_on(self, -10.5, -39.0, 21.0, 6.8, Kit.Eye.WIDE)
	else:
		_eyes(-10.5, -39.0, 21.0, 6.4, Kit.OUCH if pull > 0.3 or Kit.mood == Kit.OUCH else Kit.AUTO)
	_draw_tongue(Kit.on(19.0, -24.0), _tip, 0.0, -1.0, 1.0 - minf(pull, 1.0))


static func _heave(s: float, a: float, b: float) -> float:
	return smoothstep(a, a + 0.07, s) * (1.0 - smoothstep(b - 0.06, b, s))


## It came, all at once: over backwards it goes, and there is the tongue.
func _draw_fall(b: float) -> void:
	var over := lerpf(0.5, 1.0, smoothstep(0.0, 0.13, b)) * (1.0 - smoothstep(0.18, FALL - 0.08, b))
	var hit := b - SMACK
	if hit < 0.0:
		_loll.x = -2.6
		_loll.v = 0.0
	Kit.pic(self, A_TUG, 0, 0, Vector2(-14.0 * minf(over * 1.3, 1.0), -4.0 * over), Kit.stretch((-0.2 * Kit.spring(hit, 4.0, 9.0) if hit > 0.0 else 0.12)), 0.0,
			-0.9 * over - (0.12 * Kit.spring(hit, 3.0, 8.0) if hit > 0.0 else 0.0))
	_eyes(-10.5, -39.0, 21.0, 6.6, Kit.OUCH if hit > 0.0 else Kit.AUTO)
	if b < REEL:
		_draw_tongue(Kit.on(19.0, -24.0), _tip, 0.0, b)
	else:
		_hang(Kit.on(15.0, -23.0), 0.1, 1.5 - 0.5 * smoothstep(0.0, FALL, b))


## Frog's eyes: the pupil is a bar that lies on its side, and it blinks with one eye after the other. `wet` = the front one is being licked.
func _eyes(x: float, y: float, gap: float, r: float, m: int = Kit.AUTO, wet: bool = false) -> void:
	var a := m
	var b := m
	if m == Kit.AUTO and Kit.mood == Kit.CALM:
		var s := fposmod(Kit.t + Kit.phase * 5.0, 2.3)
		a = Kit.SHUT if s < 0.13 else Kit.CALM
		b = Kit.SHUT if wet or (s > 0.17 and s < 0.3) else Kit.CALM
		Kit.blink = false                 # (that is its own blink: not both at once like the others)
	Kit.eyes_on(self, x - gap * 0.5, y, 0.0, r, Kit.Eye.BALL, a)
	Kit.eyes_on(self, x + gap * 0.5, y, 0.0, r, Kit.Eye.BALL, b)
	if Kit.solid or m != Kit.AUTO or Kit.mood != Kit.CALM:
		return
	var d := Kit.look * r * 0.3
	for i in 2:
		if (a if i == 0 else b) == Kit.CALM:
			var p := Kit.on(x + gap * (float(i) - 0.5), y) + d
			Ink.stroke(self, p - Vector2(r * 0.32, 0.0), p + Vector2(r * 0.32, 0.0), r * 0.52, Kit.mark)


## The tongue from the mouth `m` (figure space) to `to` (a spot on the floor of the court). `hot` = it is flying (red).
## `home` >= 0: seconds since it began to come back. `slack` 0..1 = how loosely it lies.
func _draw_tongue(m: Vector2, to: Vector2, hot: float, home: float = -1.0, slack: float = 0.0) -> void:
	var v := to - position
	var k := 1.0 / maxf(draw_scale, 0.01)
	var e := Vector2(v.x / face_w() * k, v.y * k + z * k)
	var lift := 9.0                                  # the club flies this high; let go, it lies on the floor
	if G.t < _stuck_until:
		lift = 2.0
	e.y -= lift
	if home >= 0.0:
		e = e.lerp(m, clampf(home / REEL, 0.0, 1.0))
	var run := e - m
	var l := run.length()
	if l < 14.0:
		return
	if _pts.size() != PTS:
		_pts.resize(PTS)
	var side := Vector2(-run.y, run.x) / l
	var sag := maxf(0.0, -m.y) * (1.0 if lift < 5.0 else 0.25) * minf(1.0, l / 90.0)
	for i in PTS:
		var u := float(i) / float(PTS - 1)
		var q := m + run * u
		# it leaves the mouth and drops to the floor; there it lies in a lazy S that a tug pulls straight
		q.y += sag * sin(minf(u * 2.6, 1.0) * PI) * 0.34
		q += side * (sin(u * TAU * 1.5 + 0.7) * 17.0 * slack * u * (1.0 - u) * 3.0 + sin(u * PI) * sin(G.t * 60.0) * 2.4 * (1.0 - slack) * (1.0 - hot))
		_pts[i] = q
	var col := Pal.DANGER if hot > 0.5 and not Kit.solid else Kit.shade
	var thin := TONGUE_W * lerpf(1.0, 0.82, clampf(l / 280.0, 0.0, 1.0)) * k
	var d := (_pts[PTS - 1] - _pts[PTS - 2]).normalized()
	Brush.lay(self, A_TONGUE, 0, 0, _pts, thin, Kit.line if Kit.solid else col, Brush.FLAT if Kit.solid else Brush.PLAIN)
	Brush.put(self, A_TIP, 1 if lift < 5.0 else 0, 0, _pts[PTS - 1] + d * 6.0 * k, d, Kit.PIC * (1.0 if lift < 5.0 else 0.92) * k,
			Kit.line if Kit.solid else col, Brush.FLAT if Kit.solid else Brush.PLAIN)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_side", &"_pause"]
const KEPT_T: Array[StringName] = [&"_next_at", &"_stuck_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	if mid_attack():
		d["_next_at"] = 0.0               # (its wait began with the warning that is gone: it asks at once)
	d["tip"] = _tip - position
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	_tip = position + (d.get("tip", Vector2.ZERO) as Vector2)
