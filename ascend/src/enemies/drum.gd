extends Enemy
## 앗뜨거 (drum) — a lean old man who sells roast sweet potatoes out of an oil drum on two wheels. The drum is what is dangerous.
##
## Loop: pushes his cold cart about, some way off the hero
##   STOKE   0.9 s: he lets go and fans the fire. The drum goes from grey to red and a circle round it fills; when it is full the drum
##           is red-hot (and burns whoever still stands there),
##   HOT     3.4 s: he runs with it. Whoever touches the drum is burnt, once every World.THORN_GAP seconds. He steers for where the hero
##           will be, but a cart is a cart: it comes round at TURN radians a second, so it sweeps through his way instead of sticking to
##           him. It stands still for a moment after it has burnt him,
##   COOL    1.7 s: the fire is out, the drum is grey, and he throws a sweet potato that is too hot from one hand to the other. The
##           moment to hit him.
## When he dies the drum tips over: a red circle where it stood, and then his coals lie there for SPILL_T seconds.
##
## The body of this enemy is the CART (position, radius, the touch): he himself runs behind it. So when he turns round it is he who
## runs to the other side, and what burns stays where it was.
##
## Tests: src/test/snag_check.gd (what touching costs), motion_check, resume_check.

const RING := 190.0
const START_R := 400.0           # from further off he does not begin
const STOKE := 0.9
const HOT := 3.4
const COOL := 1.7
const COOLDOWN := 2.6            # x Tune.tempo
const DRUM_R := 30.0             # what burns: a circle round the middle of the drum
const WARN_R := 40.0             # ... and the circle in which it is seen coming
const PACE := 1.9                # x his walk while it is hot ...
const PACE_MAX := 215.0          # ... and never as fast as the hero
const TURN := 1.75               # rad/s
const LEAD_MAX := 0.8            # s: so far ahead of the hero he steers at most
const HALT := 0.5                # s the cart stands after it has burnt him
const SPILL_R := 52.0
const SPILL_WARN := 0.75
const SPILL_T := 3.0
const SPILL_BITE := 0.35         # one bite of the coals, as a share of his damage

var _cd_until: float = 0.0
var _way: float = 0.0            # where the cart is heading (radians)
var _halt_until: float = -9.0


func setup() -> void:
	radius = 26.0
	body_h = 90.0
	mo.slow = 1.6
	poise = true
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.5 + float(seed_id % 9) * 0.15


func thorny() -> bool:
	return state == &"stoke" or state == &"hot"


func tick(dt: float) -> void:
	super.tick(dt)
	_heat()


## What burns now.
func _heat() -> void:
	if state == &"hot" and not dead:
		thorn_r = DRUM_R * draw_scale
	else:
		thorn_r = 0.0
		thorn_v = Vector2.ZERO


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			if G.t >= _cd_until and dist_to_player() < START_R and world.room_for_thorn() and want_token():
				face_player()
				warn_again()
				set_state(&"stoke")
				Sfx.play(&"fuse", 0.5, 0.8)
				return
			intent = &"flank" if surround(dt, RING + float(seed_id % 4) * 9.0, 0.9) > 0.0 else &"wait"
		&"hot":
			_run(dt)
			if st >= HOT or world.player.dead:
				_cd_until = G.t + COOL + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
				set_state(&"cool")
				Sfx.play(&"sheathe", 0.35, 0.6)
		&"cool":
			if st >= COOL:
				set_state(&"idle")


func plan(c: Telegraph) -> bool:
	c.pos = position
	c.r = WARN_R * draw_scale
	c.dur = STOKE * windup_mul()
	return true


func warn_again() -> void:
	warn_circle(position, WARN_R * draw_scale, STOKE, dmg, {"knock": World.THORN_KNOCK, "then": _lit})


## Red-hot: off he goes, for where the hero will be.
func _lit(_landed: bool) -> void:
	release_token()
	_way = (_ahead() - position).angle()
	armor_until = maxf(armor_until, G.t + HOT)          # (a loaded cart at a run: no blow of a hand stops it; a stun does)
	set_state(&"hot")
	Sfx.play(&"charger_rush", 0.5, 1.25)
	G.fx.foe_dust(position + Vector2(-30.0 * facing, 0.0), 4)


func _pace() -> float:
	return minf(move_speed() * PACE, PACE_MAX)


func _ahead() -> Vector2:
	return world.hero_soon(clampf(dist_to_player() / _pace(), 0.0, LEAD_MAX))


func _run(dt: float) -> void:
	_way = rotate_toward(_way, (_ahead() - position).angle(), TURN * dt)
	var box := Cfg.ARENA.grow(-Cfg.ARENA_PAD - radius)
	var v := Mx.dir(_way)
	# along a wall, not against it
	if position.x < box.position.x and v.x < 0.0 or position.x > box.end.x and v.x > 0.0:
		v.x *= -0.2
	if position.y < box.position.y and v.y < 0.0 or position.y > box.end.y and v.y > 0.0:
		v.y *= -0.2
	_way = v.angle()
	var pace := _pace() * smoothstep(0.0, 0.25, st) * (0.0 if G.t < _halt_until else smoothstep(0.0, 0.3, G.t - _halt_until))
	thorn_v = v.normalized() * pace
	go(thorn_v, dt)
	face_to(v.x * 100.0)
	separate(dt, 30.0)


func on_touched() -> void:
	_halt_until = G.t + HALT
	pop_squash(1.12, 0.9)
	G.fx.ink_burst(position + Vector2(0.0, -30.0), 5, Pal.DANGER, 200.0, 5.0, 0.25)


## The drum goes over. (Nothing falls if it would shut the hero in, and nothing when the round is swept clean.)
func on_death(h: Hit) -> void:
	if h == null or not world.fair_circle(position, SPILL_R, SPILL_WARN):
		return
	world.hazard_circle(position, SPILL_R, SPILL_WARN, dmg * 0.6, {"by": kind, "knock": 20.0, "quiet": true, "then": _spill(world, position, dmg * SPILL_BITE)})


## (made in a static function: it outlives him, and a lambda of his own would not)
static func _spill(w: World, at: Vector2, bite: float) -> Callable:
	return func(_landed: bool) -> void:
		w.hazard_pool(at, SPILL_R, SPILL_T, bite)
		G.fx.ink_burst(at + Vector2(0.0, -6.0), 8, Pal.DANGER, 230.0, 6.0, 0.3)
		Sfx.play(&"hit_heavy", 0.4, 0.6)


# ======== LOOK ========
# A man (Man) at the handle of a cart that is one drawing with a wheel that turns; the wind-up, the run and the open moment are three
# people:
#   push    bent over the handle, small steps; the fur flaps swing, the chimney lets a curl of steam go now and then
#   stoke   the handle is let go, he is round the side with his paper fan and beats the air at the fire doors, cheeks full
#   hot     stretched out behind it, arms long, head up: the cart is running away with him. It hops over every stone
#   cool    he takes his hand off the iron and has a potato in it: hot, other hand, hot, other hand
static var A_HEAD := Brush.art(&"foes", &"drum_head")
static var A_FLAP := Brush.art(&"foes", &"drum_flap")
static var A_CART := Brush.art(&"foes", &"drum_cart")
static var A_WHEEL := Brush.art(&"foes", &"drum_wheel")
static var A_FAN := Brush.art(&"foes", &"drum_fan")
static var A_POTATO := Brush.art(&"foes", &"drum_potato")
static var A_STEAM := Brush.art(&"foes", &"drum_steam")

const BACK := 64.0               # px he stands behind the middle of the cart
const GRIP := Vector2(-47.0, -33.0)
const HIP := 35.0
const FAN_HZ := 5.5
const TOSS := 0.36               # s the potato is in the air

static var L_PUSH: PackedFloat32Array = Rig.pose({
	"torso": 24, "head": -14, "armF": 50, "elbowF": 24, "armB": 44, "elbowB": 26, "legF": 16, "kneeF": 20, "legB": -18, "kneeB": 16,
})
static var L_FAN: PackedFloat32Array = Rig.pose({
	"torso": 30, "spine": 8, "head": -6, "armF": 74, "elbowF": 26, "weaponF": -10, "armB": -18, "elbowB": 60,
}, L_PUSH)
static var L_RUN: PackedFloat32Array = Rig.pose({
	"torso": 40, "spine": -6, "head": -34, "armF": 74, "elbowF": 4, "armB": 70, "elbowB": 6,
}, L_PUSH)
static var L_TOSS: PackedFloat32Array = Rig.pose({
	"torso": -4, "head": 6, "armF": 34, "elbowF": 74, "armB": 26, "elbowB": 84,
}, L_PUSH)

var _m := Man.new(0.9, 1.0, 15.0, 36.0, 9.0)
var _flap := Man.Lag.new(3.4, 0.2)
var _tip := Man.Lag.new(4.6, 0.22)
var _l_back := Man.Lag.new(3.4, 0.7)
var _hold: float = 1.0           # how firmly he has the handle


func draw_body() -> void:
	var live := not preview and dying_t < 0.0
	var m := _m
	var act := state if live else &"idle"
	m.chin = 14.0
	m.open(self, act)
	var w := m.want
	var back := BACK
	var heat := 0.0
	var hip := HIP
	var hold := true
	var u := 0.0
	match act:
		&"stoke":
			u = clampf(st / (STOKE * windup_mul()), 0.0, 1.0)
			Rig.copy(w, L_FAN)
			var beat := sin(st * TAU * FAN_HZ)
			w[Rig.ARM_F] += 20.0 * beat
			w[Rig.WEAPON_F] += 24.0 * sin(st * TAU * FAN_HZ - 0.9)
			w[Rig.TORSO] += 3.0 * beat
			hip -= 5.0
			back = BACK - 12.0
			heat = smoothstep(0.1, 0.85, u)
			hold = false
		&"hot":
			Rig.copy(w, L_RUN)
			w[Rig.SPINE] += 4.0 * m.sw
			back = BACK + 3.0
			hip -= 3.0
			heat = 1.0
		&"cool":
			Rig.copy(w, L_TOSS)
			heat = 1.0 - smoothstep(0.0, 0.22, st)
			back = BACK + 6.0
			hold = st < 0.2 or st > COOL - 0.2
			w[Rig.TORSO] += 5.0 * sin(st * TAU * 0.5 / TOSS)
		_:
			Rig.copy(w, L_PUSH)
			w[Rig.TORSO] += 5.0 * absf(m.sw)
	w[Rig.HEAD] += 3.0 * sin(m.now * 2.1 + Kit.phase)
	back = _l_back.to(back, m.dt)
	if Kit.mo != null:                   # (he stands far behind: when it turns he goes round his cart, he is not on its other side at once)
		var wide := absf(Kit.mo.face)
		back *= clampf((wide - Gait.TURN_THIN) / (1.0 - Gait.TURN_THIN), 0.0, 1.0) / wide
	w[Rig.ROOT_X] = -back / m.size
	m.foot_f = Vector2(-back, 0.0)
	m.foot_b = m.foot_f
	m.suffer(self)
	m.jolt(self)
	m.close(hip, 3.5, 0.12, 0.4)      # (how he leans is in the poses: he has a cart before him)
	# the cart: it hops over the stones of the alley, and nods when it is stopped
	var run := 0.0 if Kit.mo == null else Kit.mo.gait
	var px := 0.0 if Kit.mo == null else Kit.mo.px
	var hop := absf(sin(px * 0.075)) * (4.0 if act == &"hot" else 1.6) * run
	var tip := _tip.to((0.045 if act == &"hot" else 0.0) + 0.05 * sin(px * 0.075) * run, m.dt)
	var shake := Vector2(sin(m.now * 74.0) * 1.3 * smoothstep(0.6, 1.0, heat) * (1.0 if act == &"stoke" else 0.35), -hop)
	var grip := shake + GRIP.rotated(tip)
	_hold = 1.0 if preview else move_toward(_hold, 1.0 if hold else 0.0, m.dt / 0.18)
	if _hold > 0.0:                      # (the hands go to the handle and leave it, they are not suddenly there)
		var k := smoothstep(0.0, 1.0, _hold)
		m.reach(true, (m.j.p[Rig.J_HA_F] as Vector2).lerp(grip, k))
		m.reach(false, (m.j.p[Rig.J_HA_B] as Vector2).lerp(grip + Vector2(4.0, 1.0), k))
	m.draw(self)
	m.head(self, A_HEAD, 1 if act == &"stoke" else 0)
	Kit.eyes_on(self, 5.4, 1.4, 8.4, 3.6, Kit.Eye.BALL, Kit.OUCH if act == &"cool" and hold == false else Kit.AUTO)
	var swing := _flap.to(-m.fw.y * 0.3 - (0.5 * run if act == &"hot" else 0.16 * run), m.dt)
	Kit.prop(self, A_FLAP, 0, 0, m.hd + m.up * 3.0 - m.fw * 7.0, Vector2.from_angle(atan2(m.up.x, -m.up.y) - swing))
	if act == &"stoke":
		Kit.prop(self, A_FAN, 0, 0, m.j.hand(), m.j.weapon_dir())
	Kit.prop(self, A_CART, 0, Kit.boil(2, 3.0), shake, Vector2.from_angle(tip), 1.0, false, Kit.shade.lerp(Pal.DANGER, heat))
	Kit.prop(self, A_WHEEL, 0, 0, Vector2(6.0, -10.6 - hop * 0.3), Vector2.from_angle(px / 11.0), 1.12)
	_steam(shake, heat)
	if act == &"cool" and not hold:
		var f := fposmod(st, TOSS * 2.0) / TOSS
		var to_back := f >= 1.0
		var g := f - 1.0 if to_back else f
		var from := m.j.p[Rig.J_HA_F if not to_back else Rig.J_HA_B]
		var to := m.j.p[Rig.J_HA_B if not to_back else Rig.J_HA_F]
		Kit.prop(self, A_POTATO, 0, 0, from.lerp(to, g) + Vector2(0.0, -26.0 * 4.0 * g * (1.0 - g) - 5.0), Vector2.from_angle(st * 9.0), 0.62)


## Out of the chimney: a curl now and then, one after the other when there is fire under it.
func _steam(at: Vector2, heat: float) -> void:
	var gap := lerpf(1.7, 0.42, heat)
	var life := 0.5
	var c := fposmod((G.rt if preview else G.t) + Kit.phase, gap)
	if c > life or Kit.solid:
		return
	var u := c / life
	Kit.prop(self, A_STEAM, mini(int(u * 3.0), 2), 0, at + Vector2(19.0 - 7.0 * u, -76.0 - 18.0 * u), Vector2.from_angle(-0.25 * u), 0.8 + 0.3 * u)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_way"]
const KEPT_T: Array[StringName] = [&"_cd_until", &"_halt_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_wind(d, [&"stoke"])
	keep_after(d, [&"hot", &"cool"])
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	wind_back(d)
	back_after(d)
	if state == &"hot":
		armor_until = maxf(armor_until, G.t + HOT - st)
		_heat()
