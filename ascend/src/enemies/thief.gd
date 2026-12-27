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
					_flop_until = G.t + FLOP
					add_vuln(&"flop", FLOP_VULN, FLOP)
					pop_squash(1.25, 0.7)
					G.fx.dust(position, 3, 70.0)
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
	var v := to_player()
	var d := v.length()
	var loaded := G.t >= _next_at and not world.player.dead and (_since_theft() >= APART or not _has_skill())
	intent = &"close" if d > RING + 24.0 else &"flank"
	surround(dt, LURK if loaded else RING, TIPTOE, 1.0)
	face_player()
	if loaded and d <= START_R:
		_dir = v / d if d > 1.0 else Vector2(facing, 0.0)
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
	if G.t < _flop_until:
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


func keep() -> Dictionary:
	if not _loot:
		return {}
	return {"dare": _dare_at - G.t, "since": _since_theft(), "breath": _breath, "pant": maxf(_pant_until - G.t, 0.0)}


func take_back(d: Dictionary) -> void:
	_loot = true
	_due = -1.0                              # (his cooldown is put back by the save itself)
	_dare_at = G.t + float(d.get("dare", 0.0))
	_last_theft = G.t - float(d.get("since", 0.0))
	_breath = float(d.get("breath", RUN))
	_pant_until = G.t + float(d.get("pant", 0.0))
	_head = (position - world.player.position).angle()
	_want = _head


# ======== LOOK ========
# A bean bent over thin legs. The body is a drawing per mood of his (on tiptoe, running, pouncing, out of breath, on his face), the
# legs are drawn by code from the way he really goes, the sack hangs from his shoulder and swings after him. Full of somebody's
# skill it is fat, and the skill twinkles on it.

static var A_SNEAK := Brush.art(&"foes", &"thief")
static var A_RUN := Brush.art(&"foes", &"thief_run")
static var A_GRAB := Brush.art(&"foes", &"thief_grab")
static var A_PANT := Brush.art(&"foes", &"thief_pant")
static var A_FLOP := Brush.art(&"foes", &"thief_flop")
static var A_SACK := Brush.art(&"foes", &"thief_sack")
static var A_STAR := Brush.art(&"foes", &"thief_star")
const PEEK_EVERY := 3.4          # seconds: standing about, he goes right up on his toes and looks what there is to get


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var free := live and stagger_t <= 0.0 and stun_t <= 0.0
	if live and G.t < _flop_until:
		# the sack has flown on ahead of him, he has not let go of it
		var lay := FLOP - (_flop_until - G.t)
		var over := smoothstep(0.0, 0.16, lay)
		_sack(Vector2(lerpf(2.0, 43.0, over), lerpf(-34.0, -18.0 if _loot else -9.0, over)), _hang)
		# he bounces once, lies there, and near the end he gathers himself
		var up := smoothstep(FLOP - 0.22, FLOP, lay)
		Kit.pic(self, A_FLOP, 0, 0, Vector2(4.0, -7.0 * maxf(0.0, sin(clampf(lay / 0.2, 0.0, 1.0) * PI))), Kit.stretch(-0.14 * Kit.spring(lay, 3.6, 6.0) + 0.16 * up), Kit.recoil(self), -0.06 * up)
		return
	if free and state == &"windup" and _tele != null:
		var w := _tele.frac()
		var up := Mx.ease(Mx.E.OUT_BACK, clampf(w / 0.35, 0.0, 1.0))
		# up and back, further and further, the fingers itch; at the very end he sinks into his knees
		var load := smoothstep(0.3, 1.0, w)
		var sink := smoothstep(0.72, 1.0, w)
		var itch := sin(G.t * 74.0) * 1.1 * smoothstep(0.35, 0.7, w)
		_sack(Vector2(-24.0 - 3.0 * load, -36.0 + 4.0 * sink), _hang)
		_legs(-5.0, 9.0, -14.0 + 4.0 * sink, 16.0, 8.0, 0.0)
		Kit.pic(self, A_GRAB, 0, 0, Vector2(itch - 4.0 * up - 2.0 * load, 1.0 + 3.0 * sink), Kit.stretch(0.1 * up - 0.13 * sink), 0.0, -0.46 * up - 0.15 * load)
		_eyes(13.0, -30.0)
		return
	if free and state == &"grab":
		_sack(Vector2(-22.0, -30.0), _hang)
		_leg(Vector2(-10.0, -13.0), Vector2(-25.0, -4.0), 0.5)
		_leg(Vector2(-2.0, -13.0), Vector2(-12.0, 0.0), 0.3)
		Kit.pic(self, A_GRAB, 0, 0, Vector2(6.0, 1.0), Kit.stretch(-0.16 + 0.1 * clampf(st / LUNGE_T, 0.0, 1.0)), 0.0, 0.1)
		_eyes(13.0, -30.0)
		return
	if live and G.t < _pant_until and stagger_t <= 0.0:
		var s := PANT - (_pant_until - G.t)
		# hands on his knees; the gasps get slower and smaller
		var gasp := sin(s * (16.5 - 3.4 * s)) * (1.0 - 0.45 * s / PANT)
		_sack(Vector2(-30.0, -34.0 if _loot else -26.0), _hang)
		_legs(-10.0, 8.0, -14.0, 14.0, 6.0, 0.0, 8.0 * smoothstep(0.0, 0.16, s))
		Kit.pic(self, A_PANT, 0, 0, Vector2.ZERO, Kit.stretch(0.07 * gasp), Kit.recoil(self), -0.05 + 0.05 * gasp)
		_eyes(14.4, -19.0, Kit.SHUT if Kit.mood == Kit.CALM else Kit.AUTO)
		if not Kit.solid:
			for i in 2:
				# sweat, thrown off with every gasp
				var u := fposmod(s * 2.4 + 0.5 * float(i), 1.0)
				var o := Kit.on(4.0, -40.0) + Vector2.from_angle(-1.9 + 0.9 * float(i)) * (6.0 + 15.0 * u)
				Ink.stroke(self, o, o + Vector2.from_angle(-1.9 + 0.9 * float(i)) * 6.0 * (1.0 - u), 3.4 * (1.0 - 0.6 * u), Kit.line)
		return
	if free and state == &"flee":
		_legs(-10.0, 8.0, -19.0, 30.0, 12.0, 0.4)
		var r := Kit.gait(5.0, 0.07)
		_sack(Vector2(-19.0, -39.0 - r.x), _hang)
		Kit.pic(self, A_RUN, 0, Kit.boil(2, 7.0), Vector2(0.0, -5.0 - r.x), Kit.stretch(0.016 * (r.x - 2.0)), Kit.recoil(self), r.y)
		_eyes(10.0, -39.0)
		return
	# on tiptoe: long careful steps, the body dips into every one of them. Standing, he now and then goes up to see over things
	var peek := 0.0
	if free and mo.gait < 0.5:
		var q := fposmod(Kit.t + Kit.phase * 2.0, PEEK_EVERY)
		peek = smoothstep(0.0, 0.22, q) * (1.0 - smoothstep(0.75, 0.95, q)) * (1.0 - mo.gait * 2.0)
	_legs(-5.0, 8.0, -14.0 - 6.0 * peek, 18.0, 9.0, 0.75 + 0.25 * peek)
	var g := Kit.gait(3.4, 0.06)
	_sack(Vector2(-17.0, -35.0 - g.x - 6.0 * peek), _hang)
	Kit.pic(self, A_SNEAK, 0, Kit.boil(2), Vector2(0.0, -g.x - 6.0 * peek), Kit.breathe(0.03, 3.0) * Kit.stretch(0.09 * peek), Kit.recoil(self), g.y + 0.09 * peek)
	_eyes(8.0, -45.0)


## His two legs, from hips `gap` px apart round `x`, `hip` px up, to feet that stand on the floor until he has passed over them
## (Kit.foot). `heel` = how far he is up on his toes, `back` = px his feet are behind the spot he stands on.
func _legs(x: float, gap: float, hip: float, stride: float, lift: float, heel: float, back: float = 0.0) -> void:
	for i in 2:
		# (thrown forward faster than he can step, the foot is dragged along: a leg has an end)
		var home := Vector2((gap + 3.0) * (float(i) - 0.5), 0.0)
		var at := home + (Kit.foot(i, 2, gap + 3.0, stride, lift) - home).limit_length(stride * 0.62)
		var up := clampf(-at.y / lift, 0.0, 1.0)
		_leg(Vector2(x + gap * (float(i) - 0.5), hip), at - Vector2(back, 0.0), maxf(heel, 0.9 * up), up)


## A thin leg to the toes at `toe`; `heel` 0..1 = how far the heel is off the ground.
func _leg(hip: Vector2, toe: Vector2, heel: float, bent: float = 0.0) -> void:
	var ankle := toe + Vector2(-6.0, -5.5 * heel)
	Kit.leg(self, hip, ankle, 0.0, 2.5 + 3.5 * bent)
	Ink.stroke(self, ankle, toe, Kit.lw, Kit.line)


## The sack on his back, held at its neck `at`, thrown `a` rad behind him.
func _sack(at: Vector2, a: float) -> void:
	var full := _loot and dying_t < 0.0
	var down := Vector2(-sin(a), cos(a))
	Kit.prop(self, A_SACK, 1 if full else 0, 0, at, down.orthogonal(), 0.86 if full else 0.98)
	if full and not Kit.solid:
		var beat := 1.0 + 0.14 * sin(Kit.t * 9.0)
		Brush.put(self, A_STAR, int(Kit.t * 5.0) % 2, 0, at + down * 21.0, Vector2.from_angle(0.25 * sin(Kit.t * 4.0)), Kit.PIC * 0.86 * beat, Pal.LIGHT)


## Eyes in a black mask: open they are two white balls, shut they are two white lines (a black one would not show).
func _eyes(x: float, y: float, m: int = Kit.AUTO) -> void:
	if Kit.solid:
		return
	var mm := Kit.mood if m == Kit.AUTO else m
	if mm != Kit.OUCH and mm != Kit.SHUT and not Kit.blink:
		Kit.eyes_on(self, x, y, 10.6, 4.9, Kit.Eye.BALL, mm)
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
