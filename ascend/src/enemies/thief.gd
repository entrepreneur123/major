extends Enemy
## 좀도둑 (thief) — a bent little burglar with a mask, a cap and a sack. He does not want the hero's life, he wants his SKILL.
## Skill tested: keep an eye on the small one, and chase him when it matters.
## Loop: sneaks up on tiptoe, by preference to the hero's back → rears up with both hands (WINDUP s, a short fan in front of him) and
##   pounces:
##     he GETS him   next to no damage, but the main skill is in the sack: its button goes on its full cooldown (one that was already
##                   running gets longer), a star twinkles on the sack, and off he goes round the court. Every RUN s he is out of
##                   breath and stands bent over for PANT s: a sword always catches him. Struck down, he gives it back at once: the
##                   skill is ready that moment. After DARE s with it he fancies himself and comes for more;
##     he MISSES     flat on his face for FLOP s.
## Nobody is robbed twice within APART s, by however many of them; and what is in the sack is worth nothing any more once the
## cooldown has run out by itself: then he sneaks up again.
## A hero who runs is not sneaked up on: he cuts his way off, waits there and snatches at where he will be (Enemy.way_in, mark).
## To beat it: a step back when he rears up, then hit him where he lies. Robbed: run after him, he tires before the hero does.

const R := 92.0
const HALF := 46.0
const START_R := 86.0
const WINDUP := 0.52
const LUNGE := 40.0              # he throws himself this far forward, inside his fan
const LUNGE_T := 0.13
const KNOCK := 16.0
const FLOP := 1.05               # flat on his face after a miss
const FLOP_VULN := 0.2
const COOLDOWN := 2.2            # x Tune.tempo
const LURK := 74.0               # he waits for his moment this near, at the hero's back ...
const RING := 138.0              # ... and out here while he has none
const TIPTOE := 0.8              # speed share while he sneaks
const RUN := 3.0                 # seconds of running in one breath
const PANT := 1.2
const RUN_MUL := 1.35
const RUN_MAX := 285.0           # px/s, whatever makes him faster: the hero walks 250 without any card
const DARE := 10.0
const APART := 8.0
const MORE := 0.5                # a skill that was cooling already gets this share of a full cooldown on top
const LOOK_EVERY := 0.1          # how often he looks where to run
const AHEAD := 110.0             # ... and how far
const FAR := 300.0               # further than this from the hero he does not run: he goes round him

static var _last_theft: float = -99.0     # when any of them last got something (world clock)

var _dir: Vector2 = Vector2.RIGHT
var _tele: Telegraph = null
var _next_at: float = 0.0
var _from: Vector2
var _got: bool = false
var _flop_until: float = -9.0    # he lies there until then (a blow does not end that)
var _loot: bool = false          # he has the skill
var _due: float = -1.0           # when it would have been ready again without him
var _dare_at: float = 0.0        # until then he only runs
var _breath: float = RUN         # seconds of running left in him
var _pant_until: float = -9.0
var _head: float = 0.0           # which way he runs (radians)
var _want: float = 0.0
var _look_at: float = 0.0
var _pace: float = 0.0           # px/s, smoothed: does he stand?
var _hang: float = 0.42          # looks: how far the sack is thrown behind him (radians out of the plumb line) ...
var _hang_v: float = 0.0         # ... and how fast it swings
var _hang_x: float = 0.0         # ... and how fast the hand went that holds it


func setup() -> void:
	radius = 19.0
	body_h = 50.0
	_next_at = G.t + spawn_delay + SPAWN_TIME + 0.7 + float(seed_id % 7) * 0.15


func think(dt: float) -> void:
	var from := position
	match state:
		&"idle":
			_think_idle(dt)
		&"windup":
			if _tele == null or _tele.cancelled:
				_tele = null
				release_token()
				set_state(&"idle")
		&"grab":
			position = Mx.clamp_to_rect(_from + _dir * LUNGE * Mx.ease(Mx.E.OUT_QUAD, clampf(st / LUNGE_T, 0.0, 1.0)), Cfg.ARENA, Cfg.ARENA_PAD)
			if st >= LUNGE_T:
				if _got:
					set_state(&"idle")
				else:
					pop_squash(1.25, 0.7)
					G.fx.foe_dust(position, 3, 70.0)
					Sfx.play(&"jump_land", 0.4, 1.3)
					set_state(&"flop")
		&"flop":
			if G.t >= _flop_until:
				pop_squash(0.85, 1.2)
				set_state(&"idle")
		&"flee":
			_think_flee(dt)
		&"pant":
			if G.t >= _pant_until:
				_breath = RUN
				_look_at = 0.0
				set_state(&"idle")
	var went := position.distance_to(from)
	if state == &"grab":
		went = 0.0
	_pace = Mx.damp(_pace, went / maxf(dt, 0.001), 12.0, dt)


func _think_idle(dt: float) -> void:
	# whatever threw him out of what he was doing: he goes on with it
	if G.t < _flop_until:
		set_state(&"flop")
		return
	if _loot and _stale():
		_loot = false                        # it came back by itself: he carries nothing any more
	if G.t < _pant_until:
		set_state(&"pant")
		return
	if _loot and G.t < _dare_at:
		set_state(&"flee")
		_think_flee(dt)
		return
	var v := mark(wind_of(WINDUP)) - position
	var near := v.length()
	var d := dist_to_player()
	var loaded := G.t >= _next_at and not world.player.dead and (_since_theft() >= APART or not _has_skill())
	intent = &"close" if d > RING + 24.0 else &"flank"
	if loaded and on_the_run():
		walk_to(way_in(START_R * 0.6), dt)      # (no time for tiptoes: he waits for him round the corner)
	else:
		surround(dt, LURK if loaded else RING, TIPTOE, 1.0)
	face_player()
	if loaded and near <= START_R:
		_dir = v / near if near > 1.0 else Vector2(facing, 0.0)
		if want_token():
			_rear_up()
			return
	# his turn is not come: he does not just stand there, he tries it on
	if position.distance_to(world.player.position) < RING + 30.0 and _pace < 12.0:
		intent = &"prowl"
		feint_step(dt)


## The sack is a weight he drags about: it wants to hang where his pose has it, comes later than he does and swings on when he stops.
func tick(dt: float) -> void:
	super.tick(dt)
	if dt <= 0.0:
		return
	var to := 0.42
	var pull := 120.0
	if _flat():
		to = TAU - 1.42                      # it flies on over his head and comes down in front of him
		pull = 520.0
	else:
		if _hang > PI:
			_hang -= TAU
		match state:
			&"windup": to = 0.2
			&"grab": to = 1.3
			&"flee": to = 0.8
			&"pant": to = 0.1
	var vx := mo.vel.x * float(facing)
	_hang_v += (vx - _hang_x) * 0.012 + ((to - _hang) * pull - _hang_v * (30.0 if pull > 200.0 else 8.5)) * dt
	_hang_x = vx
	_hang += _hang_v * dt


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = R
	c.dir = _dir
	c.half = deg_to_rad(HALF)
	c.dur = WINDUP * windup_mul()
	return true


func _rear_up() -> void:
	_face(_dir)
	_tele = warn_sector(position, R, _dir, HALF, WINDUP, dmg, {"on_fire": _snatch})
	_next_at = G.t + WINDUP + tempo(COOLDOWN)
	set_state(&"windup")


func _face(d: Vector2) -> void:
	if absf(d.x) > 0.12:
		facing = 1 if d.x > 0.0 else -1


## The fan goes off: both hands. What they get hold of is not the hero.
func _snatch(t: Telegraph) -> void:
	_tele = null
	release_token()
	_from = position
	var pl := world.player
	_got = not pl.dead and t.contains(pl.position, Cfg.PLAYER_RADIUS) and world.hurt_player(dmg, position, KNOCK)
	set_state(&"grab")
	Sfx.play(&"swing", 0.5, 1.3)
	if _got:
		_steal()
	else:
		_flop_until = G.t + LUNGE_T + FLOP      # he is going to fall on his face, also if he is struck on the way there
		add_vuln(&"flop", FLOP_VULN, LUNGE_T + FLOP)


## He lies on his face (or a blow has just thrown him there).
func _flat() -> bool:
	return G.t < _flop_until and state != &"grab"


func _has_skill() -> bool:
	var pl := world.player
	return pl.job != null and pl.job.skill_label != ""


## The hero has it again, or has even used it already (its cooldown began anew): what is in the sack is only a star.
func _stale() -> bool:
	var cd := world.player.cd_skill
	if _due < 0.0:
		_due = cd.ready_at
	return cd.ready() or cd.ready_at > _due + 0.05


## Seconds since anybody was robbed (the world clock starts anew with every run).
func _since_theft() -> float:
	return G.t - _last_theft if G.t >= _last_theft else 999.0


func _steal() -> void:
	var pl := world.player
	if not _has_skill() or _since_theft() < APART:
		return
	var cd := pl.job.skill_cooldown(pl)
	var full := pl.skill_cd_for(cd)
	if pl.cd_skill.ready():
		pl.cd_skill.start(full, maxf(cd * 0.4, 1.5))
	else:
		pl.cd_skill.start(minf(pl.cd_skill.left() + full * MORE, full), maxf(cd * 0.4, 1.5))
	_last_theft = G.t
	_loot = true
	_due = pl.cd_skill.ready_at
	_dare_at = G.t + DARE
	_breath = RUN
	_pant_until = -9.0
	_look_at = 0.0
	_head = (position - pl.position).angle()
	_want = _head
	_fly(pl.position + Vector2(0.0, -52.0), self, 0.2)
	Sfx.play(&"orb_pickup", 0.6, 0.6)
	Sfx.play(&"ui_deny", 0.5)


func _think_flee(dt: float) -> void:
	intent = &"flee"
	if not _loot or _stale() or G.t >= _dare_at:
		_next_at = maxf(_next_at, G.t + 0.4)
		set_state(&"idle")
		return
	_breath -= dt
	if _breath <= 0.0:
		_pant_until = G.t + PANT
		add_vuln(&"pant", FLOP_VULN, PANT)
		face_player()
		set_state(&"pant")
		return
	if G.t >= _look_at:
		_look_at = G.t + LOOK_EVERY
		_want = _way_out()
	_head = rotate_toward(_head, _want, 8.0 * dt)
	var way := Vector2.from_angle(_head)
	# his legs give out before his breath does; and far enough away he only trots, looking back (he never gets out of reach)
	var k := (1.0 - 0.3 * smoothstep(0.6, 0.0, _breath)) * lerpf(1.0, 0.5, smoothstep(FAR - 40.0, FAR + 40.0, dist_to_player()))
	go(way * minf(move_speed() * RUN_MUL, RUN_MAX) * k, dt)
	position = Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)
	if absf(way.x) > 0.25:
		face_to(way.x * 100.0)
	separate(dt)


## Which way to run: far from the hero, not into the wall, never into a corner, not past his sword, and on the way he is on.
func _way_out() -> float:
	var pp := world.player.position
	var c := Cfg.ARENA.get_center()
	var half := Cfg.ARENA.size * 0.5
	var best := _head
	var top := -99999.0
	for i in 12:
		var turn := TAU * float(i) / 12.0
		var to := position + Vector2.from_angle(_head + turn) * AHEAD
		var at := Mx.clamp_to_rect(to, Cfg.ARENA, Cfg.ARENA_PAD + 14.0)
		var gap := at.distance_to(pp)
		var score := minf(gap, FAR) - maxf(gap - FAR, 0.0) * 1.2 - to.distance_to(at) * 2.4 + cos(turn) * 60.0
		score -= maxf(0.0, absf(at.x - c.x) / half.x + absf(at.y - c.y) / half.y - 1.3) * 190.0
		score -= maxf(0.0, 84.0 - Mx.seg_dist(pp, position, at)) * 2.5
		if score > top:
			top = score
			best = _head + turn
	return best


## The skill as a star: from him to `who` (or to where the hero stands).
func _fly(from: Vector2, who: Node2D, life: float) -> void:
	var to_hero := who == world.player
	var col := world.player.job_accent() if to_hero else Pal.LIGHT
	G.fx.custom(func(ci: CanvasItem, u: float) -> void:
		if not is_instance_valid(who):
			return
		var e := who.position + Vector2(0.0, -52.0 if to_hero else -26.0)
		var p := from.lerp(e, Mx.ease(Mx.E.IN_OUT_CUBIC if to_hero else Mx.E.IN_QUAD, u)) + Vector2(0.0, -sin(u * PI) * (70.0 if to_hero else 26.0))
		Brush.put(ci, A_STAR, int(u * 12.0) % 2, 0, p, Vector2.from_angle(u * TAU), Kit.PIC * (1.3 if to_hero else 0.9), col), life)


func on_flinch() -> void:
	_tele = null


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		_tele = null


## Whatever ends him, the skill goes home, and it is ready.
func on_death(_h: Hit) -> void:
	if not _loot or _stale():
		_loot = false
		return
	_loot = false
	var pl := world.player
	if pl.dead or not _has_skill():
		return
	pl.cd_skill.reset()
	_fly(position + Vector2(0.0, -26.0), pl, 0.34)
	Sfx.play(&"ui_ready", 0.7)


# ======== LOOK ========
# A bean bent over thin legs. Drawn are his body (three faces), his cap, his hands, his sack; legs and arms are lines the game bends,
# and everything he has on him hangs on springs (_ease_in): the body goes first, then the hands, then the sack, and the cap when it likes.
#   sneaks    on bent knees, each foot lifted high and set down on its toes; the paws in front of him tread the air along with them
#   waits     rubs his hands; goes up on his toes and looks from under his hand what there is to get
#   wind-up   down with his hands to his chest, then up and back over his heels, ten fingers over his head; sinks, tips ...
#   pounce    ... and flies at him flat, arms first
#   missed    on his belly: one leg comes down, then the other, and last of all his cap. He looks up: nobody. Up again, seat first
#   runs      with his knees up to his chin, one hand on the sack, which hops after him; out of breath his tongue hangs out
#   spent     brakes on his heels, and doubles up over his knees
# Full of somebody's skill the sack is fat, and the skill twinkles on it.

static var A_BODY := Brush.art(&"foes", &"thief")          # 0 grins, 1 with all his teeth, 2 the tongue out; it stands on his hip
static var A_CAP := Brush.art(&"foes", &"thief_cap")
static var A_HAND := Brush.art(&"foes", &"thief_hand")     # 0 a paw, 1 wants something
static var A_FLOP := Brush.art(&"foes", &"thief_flop")     # 0 flat on his face, 1 looks up
static var A_SACK := Brush.art(&"foes", &"thief_sack")
static var A_STAR := Brush.art(&"foes", &"thief_star")
const HABIT_EVERY := 3.4         # seconds: standing about, he rubs his hands, or goes up on his toes and looks what there is to get
const SHOULDER := Vector2(3.0, -17.0)
const NECK := Vector2(-9.0, -28.0)       # where the sack lies on his back
const CAP_AT := Vector2(2.0, -36.4)
const EYES_AT := Vector2(10.6, -32.0)
const BONE := 13.0               # thigh and shin, each
const CAP_G := 430.0             # px/s²: slow enough to be seen
const RISE_T := 0.17             # the last of lying there: he gets his knees under him

enum { HIP_X, HIP_Y, TURN, GIVE, NEAR_X, NEAR_Y, FAR_X, FAR_Y, SACK_X, SACK_Y, SPRINGS }
static var _pt := PackedVector2Array()
static var _elbow := PackedVector2Array()
var _late := PackedFloat32Array()        # what comes late: where each is, and how fast it goes
var _late_at: float = -9.0
var _late_dt: float = -1.0
var _toe_a: Vector2                      # his two feet for this drawing: the toes, and how far the heel is up
var _toe_b: Vector2
var _heel_a: float = 0.0
var _heel_b: float = 0.0
var _cap_h: float = 0.0                  # how high his cap is over the floor, how fast it rises, and how high his head was under it
var _cap_v: float = 0.0
var _brow: float = 0.0
var _hit_seen: float = -9.0
var _flown: bool = false                 # the cap has left his head for this fall


## He goes round on his heel: a bean is as deep as it is wide, so it never gets thin as a card.
func face_w() -> float:
	var w := super.face_w()
	return signf(w) * lerpf(0.55, 1.0, absf(w))


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	_late_dt = G.t - _late_at if not preview else -1.0
	if _late_dt > 0.25 or _late.is_empty():
		_late.resize(SPRINGS * 2)
		_late_dt = -1.0
		_cap_h = 0.0
		_cap_v = 0.0
	_late_at = G.t
	if live and hurt_until > _hit_seen + 0.02:
		_hit_seen = hurt_until
		if hurt_until > G.t:
			# a blow goes through him: the bean bends over it, the hands fly up, the cap hops
			_late[TURN * 2 + 1] += 11.0 * hurt_dir.x * Kit.side
			_late[NEAR_Y * 2 + 1] -= 420.0
			_late[FAR_Y * 2 + 1] -= 520.0
			_cap_v = maxf(_cap_v, 105.0)
	if live and _flat():
		_draw_flop(maxf(FLOP - (_flop_until - G.t), 0.0))
		return
	_flown = false
	var hip := Vector2(-3.0, -20.0)
	var turn := 0.16
	var give := 0.0
	var face := 0
	var near := Vector2(16.0, 8.0)           # his hands, from the shoulder
	var far := Vector2(25.0, 0.0)
	var open := false
	var quick := 420.0
	var back := 380.0                        # how fast his back follows
	var blind := false
	if live and stun_t > 0.0:
		# a bean in the wind, and everything that hangs on it hangs
		var w := G.t * 4.4 + Kit.phase
		_stand(9.0, 34.0, 10.0, 0.0)
		hip = Vector2(-3.0 + 2.5 * sin(w), -17.0)
		turn = 0.28 + 0.26 * sin(w)
		near = Vector2(5.0 - 6.0 * sin(w - 0.8), 15.0)
		far = Vector2(12.0 - 6.0 * sin(w - 1.1), 13.0)
		face = 2
	elif live and stagger_t > 0.0:
		_stand(9.0, 34.0, 10.0, 0.4)
		turn = 0.16 + 0.34 * signf(hurt_dir.x * Kit.side)
		near = Vector2(22.0, -13.0)
		far = Vector2(29.0, -20.0)
		open = true
	elif live and state == &"windup" and _tele != null:
		var w := _tele.frac()
		var itch := sin(G.t * 66.0)
		face = 1
		open = w > 0.12
		if w < 0.15:
			# down, and his hands to his chest
			_stand(11.0, 34.0, 8.0, 0.2)
			hip = Vector2(-5.0, -12.0)
			turn = 0.6
			near = Vector2(14.0, 5.0)
			far = Vector2(19.0, 3.0)
			back = 900.0
			quick = 900.0
		elif w < 0.8:
			# up over him, further and further back, the fingers itch
			var u := smoothstep(0.15, 0.8, w)
			_stand(13.0, 34.0, 8.0, 0.55 * u)
			hip = Vector2(-7.0 - 4.0 * u, -21.0 - 2.0 * u)
			turn = -0.3 - 0.24 * u
			near = Vector2(27.0 - 2.0 * u, -7.0 - 7.0 * u - 1.6 * itch * u)
			far = Vector2(29.0 - 4.0 * u, -19.0 - 8.0 * u + 1.6 * itch * u)
			give = 0.05 + 0.04 * u
		else:
			# into his knees; the head tips first
			var u := smoothstep(0.8, 1.0, w)
			_stand(13.0, 34.0, 8.0, 0.8)
			hip = Vector2(-9.0 + 4.0 * u, -12.0)
			turn = -0.34 + 0.75 * u * u
			near = Vector2(23.0 - 5.0 * u, -19.0 - 1.6 * itch)
			far = Vector2(23.0 - 3.0 * u, -31.0 + 1.6 * itch)
			give = -0.12
			back = 1100.0
	elif live and state == &"grab":
		# flat through the air, hands first, the legs did the pushing
		var u := clampf(st / LUNGE_T, 0.0, 1.0)
		hip = Vector2(-9.0, -17.0 - 9.0 * sin(u * PI))
		turn = 1.02 + 0.3 * u
		give = 0.17 - 0.12 * u
		near = Vector2(35.0, 9.0)
		far = Vector2(38.0, 0.0)
		face = 1
		open = true
		quick = 5000.0
		back = 5000.0
		_toe_a = hip + Vector2(-26.0, 4.0 - 8.0 * u)
		_toe_b = hip + Vector2(-20.0, 11.0 - 6.0 * u)
		_heel_a = -0.6
		_heel_b = -0.6
	elif live and G.t < _pant_until:
		var s := PANT - (_pant_until - G.t)
		# the gasps get slower and smaller
		var gasp := sin(s * (16.5 - 3.4 * s)) * (1.0 - 0.45 * s / PANT)
		if s < 0.15:
			# he brakes on his heels
			_stand(12.0, 34.0, 8.0, 0.0, 10.0)
			hip = Vector2(-8.0, -16.0)
			turn = -0.28
			near = Vector2(24.0, -10.0)
			far = Vector2(28.0, -18.0)
			open = true
			back = 900.0
		else:
			# hands on his knees; at the end he straightens up, one vertebra after the other
			var up := smoothstep(PANT - 0.26, PANT, s)
			_stand(13.0, 34.0, 8.0, 0.0, 3.0)
			hip = Vector2(-12.0 + 5.0 * up, -19.0 - 2.0 * gasp - 1.0 * up)
			turn = 0.84 - 0.13 * gasp - 0.36 * up
			give = 0.05 * gasp
			near = Vector2(4.0, -11.0) - (hip + SHOULDER.rotated(turn))
			far = Vector2(11.0, -12.0) - (hip + SHOULDER.rotated(turn))
			face = 2
			blind = gasp > -0.3
	elif live and state == &"flee":
		var tired := smoothstep(0.75, 0.15, _breath)
		_stand(10.0, 50.0, 15.0, 0.5)
		var r := Kit.gait(6.5, 0.05)
		var s := _stride(50.0)
		hip = Vector2(-7.0, -19.0 - r.x + 2.0 * tired)
		turn = 0.46 + r.y + 0.2 * tired
		give = 0.012 * (r.x - 3.0)
		near = Vector2(15.0 * s + 11.0, 11.0 - 9.0 * absf(s)).lerp(Vector2(8.0, 14.0), tired * 0.7)
		far = NECK.rotated(turn) - SHOULDER.rotated(turn)
		quick = 900.0
		face = 2 if tired > 0.3 else 0
	else:
		var g := mo.gait if live else 0.0
		var habit := -1
		var q := 0.0
		if live and g < 0.35 and intent != &"prowl":
			q = Kit.t + Kit.phase * 2.0
			habit = (int(q / HABIT_EVERY) + seed_id) & 1
			q = fposmod(q, HABIT_EVERY)
			if q > 1.05:
				habit = -1
		_stand(9.0, 40.0, 13.0, 0.95 if habit == 0 else 0.3 + 0.5 * g)
		var r := Kit.gait(1.0, 0.05)
		var a := 0.0                      # how far each foot is off the floor
		var b := 0.0
		if live and mo.air.size() == 2:
			a = mo.air[0]
			b = mo.air[1]
		hip = Vector2(-3.0 - 3.0 * g, lerpf(-20.0, -15.5, g) - 5.5 * r.x)
		turn = lerpf(0.16, 0.42, g) - 0.12 * r.x + r.y
		give = 0.035 * (r.x * 2.0 - 1.0) * g + 0.02 * sin(Kit.t * 3.0 + Kit.phase) * (1.0 - g)
		near = Vector2(18.0 + 3.0 * a, 9.0 - 10.0 * b * g + 2.0 * a)
		far = Vector2(27.0 + 3.0 * b, 0.0 - 10.0 * a * g + 2.0 * b)
		quick = 520.0
		if live and intent == &"prowl" and _feint_t >= 0.0:
			near = Vector2(29.0, -2.0)
			far = Vector2(33.0, -11.0)
			open = true
			turn += 0.22
			quick = 1500.0
		elif habit == 0:
			# up on his toes, a hand over his eyes: what have we here?
			if q < 0.85:
				hip.y -= 6.5
				turn = 0.02
				far = Vector2(20.0, -19.0)
				near = Vector2(5.0, 11.0)
				give = 0.06
		elif habit == 1:
			# he rubs his hands
			var w := q * 25.0
			hip.y += 2.5 + 1.2 * sin(w * 0.5)
			turn = 0.32
			near = Vector2(19.0 + 3.2 * sin(w), 5.0 + 1.6 * cos(w))
			far = Vector2(20.0 - 3.2 * sin(w), 1.0 - 1.6 * cos(w))
			quick = 1600.0
		else:
			turn += 0.045 * sin(Kit.t * 1.3 + Kit.phase * 3.0) * (1.0 - g)
	_figure(hip, turn, give, face, near, far, open, quick, back, blind)


## His feet, `apart` px, stay on the floor until he has passed over them (Kit.foot); `heel` = how far he is up on his toes, `ahead` = px
## they are in front of the spot he stands on.
func _stand(apart: float, stride: float, lift: float, heel: float, ahead: float = 0.0) -> void:
	for i in 2:
		# (thrown forward faster than he can step, the foot is dragged along: a leg has an end)
		var home := Vector2(apart * (float(i) - 0.5), 0.0)
		var at := home + (Kit.foot(i, 2, apart, stride, lift) - home).limit_length(stride * 0.62) + Vector2(ahead, 0.0)
		var up := maxf(heel, 0.9 * clampf(-at.y / lift, 0.0, 1.0))
		if i == 0:
			_toe_a = at
			_heel_a = up
		else:
			_toe_b = at
			_heel_b = up


## Which foot is ahead, -1 … 1 (the arms go the other way).
func _stride(stride: float) -> float:
	var v := _toe_a - _toe_b
	return clampf(v.dot(Vector2(mo.dir.x * Kit.side, mo.dir.y)) / stride * 1.5, -1.0, 1.0) * mo.gait


## All of him, from the back to the front, on the pose asked for: `hip` and how his back is turned about it, the hands from the shoulder.
func _figure(hip: Vector2, turn: float, give: float, face: int, near: Vector2, far: Vector2, open: bool, quick: float, back: float, blind: bool) -> void:
	hip = Vector2(_ease_in(HIP_X, hip.x, back * 1.6, 1.3), _ease_in(HIP_Y, hip.y, back * 2.0, 1.25))
	turn = _ease_in(TURN, turn, back, 1.15)
	if Kit.mo != null:
		# (going round he straightens up: it is his heel that he turns on)
		var w := absf(mo.face)
		turn *= lerpf(0.15, 1.0, w)
		hip.x *= w
	var act := Kit.stretch(_ease_in(GIVE, give, 900.0, 1.0))
	near = Vector2(_ease_in(NEAR_X, near.x, quick, 1.15), _ease_in(NEAR_Y, near.y, quick, 1.15))
	far = Vector2(_ease_in(FAR_X, far.x, quick * 0.85, 1.1), _ease_in(FAR_Y, far.y, quick * 0.85, 1.1))
	# (where the picture is going to be: the sack hangs on it and is behind it)
	var q := Kit.sq * act
	var map := Transform2D(Vector2(q.x, 0.0).rotated(turn), Vector2(-Kit.tilt * q.y, q.y).rotated(turn), hip)
	_sack(map * NECK)
	_leg(map * Vector2(-2.0, -3.0), _toe_a, _heel_a)
	_leg(map * Vector2(2.0, -3.0), _toe_b, _heel_b)
	Kit.free = _flown and _flop_until - G.t > RISE_T - 0.04      # (getting up he starts from how he lay: nothing to ease)
	Kit.pic(self, A_BODY, face, Kit.boil(2, 4.0), hip, act, 0.0, turn)
	Kit.free = false
	var sh := Kit.on(SHOULDER.x, SHOULDER.y)
	_arm(sh + Vector2(3.0, 0.0), far, open)
	_arm(sh, near, open)
	_eyes(EYES_AT.x, EYES_AT.y, Kit.SHUT if blind and Kit.mood == Kit.CALM else Kit.AUTO)
	_cap(Kit.on(CAP_AT.x, CAP_AT.y), turn)


## Flat on his face. `t` = seconds since he hit the floor.
func _draw_flop(t: float) -> void:
	if not _flown:
		_flown = true
		_cap_v = 128.0
	if t > FLOP - RISE_T:
		# seat first: the knees come under him, the hands push
		var u := (t - FLOP + RISE_T) / RISE_T
		var hip := Vector2(-15.0 + 6.0 * u, -16.0 - 3.0 * u)
		var turn := 1.22 - 0.1 * u
		_toe_a = Vector2(-17.0 + 6.0 * u, -1.0)
		_toe_b = Vector2(-8.0 + 6.0 * u, 0.0)
		_heel_a = 0.9
		_heel_b = 0.9
		var sh := hip + SHOULDER.rotated(turn)
		_figure(hip, turn, 0.04, 0, Vector2(17.0, -2.0) - sh, Vector2(24.0, -3.0) - sh, false, 2600.0, 2600.0, false)
		return
	# he bounces once, and gives a little when his cap comes down on him
	var up := -7.0 * maxf(0.0, sin(clampf(t / 0.2, 0.0, 1.0) * PI)) - 1.6 * maxf(0.0, sin(clampf((t - 0.2) / 0.12, 0.0, 1.0) * PI))
	var act := Kit.stretch(-0.16 * Kit.spring(t, 3.6, 6.0) + _ease_in(GIVE, 0.0, 900.0, 0.7))
	var looks := t > 0.68
	_sack(Vector2(43.0 if t > 0.03 else 8.0, -18.0 if _loot else -9.0))
	for i in 2:
		# his legs have not noticed yet: one comes down, then the other
		var s := t - 0.2 - 0.17 * float(i)
		var down := clampf(s / 0.1, 0.0, 1.0)
		down = down * down - (0.16 * maxf(0.0, sin(clampf((s - 0.1) / 0.12, 0.0, 1.0) * PI)))
		var way := lerpf(-2.0 - 0.25 * float(i), -PI - 0.06, down) + (0.12 * sin(t * 34.0 + 2.0 * float(i)) * (1.0 - down) if t < 0.4 else 0.0)
		var root := Vector2(-19.0 + 3.0 * float(i), -8.0 + 3.0 * float(i) + up)
		var knee := root + Vector2(-11.0, -1.0 + 2.0 * down)
		var foot := knee + Vector2.from_angle(way) * 13.0
		foot.y = minf(foot.y, -1.0)
		var toe := foot + Vector2.from_angle(way + 1.3 - 0.9 * down) * 5.5
		if down < 1.0 or s < 0.22:
			_line(root, knee, foot, toe)
		else:
			Ink.seg(self, root, toe, Kit.lw, Kit.line)
		Ink.disc(self, toe, Kit.lw * 0.5, Kit.line)
	Kit.free = t < 0.06                      # (from the air to the floor: at once)
	Kit.pic(self, A_FLOP, 1 if looks else 0, 0, Vector2(4.0, up), act, Kit.recoil(self), -0.05 * smoothstep(0.66, 0.74, t))
	Kit.free = false
	if looks:
		if Kit.mood == Kit.CALM and t < 0.78:
			Kit.look = Vector2(-0.9, -0.2)       # not here ...
		_eyes(26.0, -28.0)
	var seat := Kit.on(18.0, -34.0) if looks else Kit.on(18.0, -23.0)
	_cap(seat, 0.1 if looks else 0.42)
	# (where he gets up from)
	_put(HIP_X, -16.0)
	_put(HIP_Y, -14.0)
	_put(TURN, 1.24)
	_put(NEAR_X, 12.0)
	_put(NEAR_Y, 4.0)
	_put(FAR_X, 16.0)
	_put(FAR_Y, 4.0)


## A leg from `hip` to the toes at `toe`, its knee forward; `heel` 0..1 = how far the heel is off the ground (< 0: the foot is stretched out).
func _leg(hip: Vector2, toe: Vector2, heel: float) -> void:
	var foot := Vector2(-5.6, -5.4 * heel)
	var v := toe + foot - hip
	var l := maxf(v.length(), 0.1)
	var d := minf(l, BONE * 2.0 - 0.3)
	v /= l
	var ankle := hip + v * d
	var out := sqrt(BONE * BONE - d * d * 0.25)
	var knee := hip + v * d * 0.5 + Vector2(v.y, -v.x) * out
	_line(hip, knee, ankle, ankle - foot)
	Ink.disc(self, ankle - foot, Kit.lw * 0.5, Kit.line)


## A leg in one line: hip, knee, heel, toes.
func _line(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	var u := (b - a).normalized()
	var v := (c - b).normalized()
	if u.dot(v) < -0.35 or v.dot((d - c).normalized()) < -0.35:
		# (folded together: with a round joint, a mitre would be a thorn)
		Ink.seg(self, a, b, Kit.lw, Kit.line)
		Ink.disc(self, b, Kit.lw * 0.5, Kit.line)
		Ink.seg(self, b, c, Kit.lw, Kit.line)
		Ink.disc(self, c, Kit.lw * 0.5, Kit.line)
		Ink.seg(self, c, d, Kit.lw, Kit.line)
		return
	if _pt.size() != 4:
		_pt.resize(4)
	_pt[0] = a
	_pt[1] = b
	_pt[2] = c
	_pt[3] = d
	Ink.path(self, _pt, Kit.lw, Kit.line, -1.0, 4, false)


## An arm from the shoulder `a` to its hand `v` px away: the elbow hangs.
func _arm(a: Vector2, v: Vector2, open: bool) -> void:
	v = v.limit_length(38.0)
	var l := v.length()
	var sag := sqrt(maxf(0.0, 1000.0 - l * l)) * 0.36
	var b := a + v
	var c := a + v * 0.45 + Vector2(-0.35 * sag, sag)
	if _elbow.size() != 3:
		_elbow.resize(3)
	_elbow[0] = a
	_elbow[1] = a.lerp(b, 0.5).lerp(c, 0.6)
	_elbow[2] = b
	Ink.path(self, _elbow, Kit.lw, Kit.line, -1.0, 3, false)
	Kit.free = true
	Kit.prop(self, A_HAND, 1 if open else 0, 0, b, (b - c).normalized())
	Kit.free = false


## The sack, held at its neck: it comes after him, and hangs the way tick() swings it.
func _sack(at: Vector2) -> void:
	at = Vector2(_ease_in(SACK_X, at.x, 420.0, 1.0), _ease_in(SACK_Y, at.y, 330.0, 0.75))
	var full := _loot and dying_t < 0.0
	var down := Vector2(-sin(_hang), cos(_hang))
	Kit.free = true
	Kit.prop(self, A_SACK, 1 if full else 0, 0, at, down.orthogonal(), 0.86 if full else 0.98)
	Kit.free = false
	if full and not Kit.solid:
		var beat := 1.0 + 0.14 * sin(Kit.t * 9.0)
		Brush.put(self, A_STAR, int(Kit.t * 5.0) % 2, 0, at + down * 21.0, Vector2.from_angle(0.25 * sin(Kit.t * 4.0)), Kit.PIC * 0.86 * beat, Pal.LIGHT, Brush.FOE)


## His cap over the place where it belongs. It is lifted with his head, goes on when the head stops, and comes down when it is ready.
func _cap(seat: Vector2, turn: float) -> void:
	var brow := -seat.y + z / draw_scale
	if _late_dt > 0.0:
		_cap_v -= CAP_G * _late_dt
		_cap_h += _cap_v * _late_dt
	if _late_dt < 0.0 or _cap_h <= brow:
		if _cap_v < -70.0 and _late_dt > 0.0:
			_late[GIVE * 2 + 1] -= 3.0           # (it lands on him: he feels it)
		_cap_v = clampf((brow - _brow) / _late_dt, 0.0, 46.0) if _late_dt > 0.0 else 0.0
		_cap_h = brow
	_brow = brow
	var gap := _cap_h - brow
	Kit.free = true
	Kit.prop(self, A_CAP, 0, 0, seat - Vector2(gap * 0.1, gap), Vector2.from_angle(turn - minf(gap * 0.03, 0.7)))
	Kit.free = false


## Part `i` of what comes late, pulled to `to` by a spring: `k` stiff, `damp` (2 = it just gets there, 1 = it swings on once). The world's clock.
func _ease_in(i: int, to: float, k: float, damp: float) -> float:
	var a := i * 2
	if _late_dt < 0.0:
		_late[a] = to
		_late[a + 1] = 0.0
		return to
	var x := _late[a]
	var v := _late[a + 1]
	var w := sqrt(k)
	var n := maxi(1, ceili(_late_dt * maxf(55.0, w * 1.6)))
	var h := _late_dt / float(n)
	for q in n:
		v += ((to - x) * k - v * w * damp) * h
		x += v * h
	_late[a] = x
	_late[a + 1] = v
	return x


func _put(i: int, x: float) -> void:
	_late[i * 2] = x
	_late[i * 2 + 1] = 0.0


## Eyes in a dark mask: open they are two white dabs, shut they are two white lines.
func _eyes(x: float, y: float, m: int = Kit.AUTO) -> void:
	if Kit.solid:
		return
	var mm := Kit.mood if m == Kit.AUTO else m
	if mm != Kit.OUCH and mm != Kit.SHUT and not Kit.blink:
		Kit.eyes_on(self, x, y, 10.6, 4.9, Kit.Eye.LIGHT, mm)
		return
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var ex := x + 5.3 * s
		if mm == Kit.OUCH:
			Ink.stroke(self, Kit.on(ex + 3.0 * s, y - 2.8), Kit.on(ex - 2.0 * s, y), 2.0, Pal.LIGHT)
			Ink.stroke(self, Kit.on(ex - 2.0 * s, y), Kit.on(ex + 3.0 * s, y + 2.8), 2.0, Pal.LIGHT)
		else:
			Ink.stroke(self, Kit.on(ex - 3.6, y - 0.8), Kit.on(ex, y + 1.4), 2.0, Pal.LIGHT)
			Ink.stroke(self, Kit.on(ex, y + 1.4), Kit.on(ex + 3.6, y - 0.8), 2.0, Pal.LIGHT)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_dir", &"_got", &"_loot", &"_breath", &"_head", &"_want", &"_pace"]
const KEPT_T: Array[StringName] = [&"_next_at", &"_flop_until", &"_dare_at", &"_pant_until", &"_look_at"]          # moments
const KEPT_P: Array[StringName] = [&"_from"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	var d := go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)
	if _loot:
		d["since"] = _since_theft()
	return d


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
	if _loot:
		_due = -1.0                          # (his cooldown is put back by the save itself)
		_last_theft = G.t - float(d.get("since", 0.0))
