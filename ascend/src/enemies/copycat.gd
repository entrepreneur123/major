extends Enemy
## 쫄쫄이 (copycat) — a boy with a paper plate for a face. Whatever the hero does he does too, a little later, with a sparkler in his fist.
##
## Loop: stands about at some distance and faces the way the hero faces
##   LIGHT   0.6 s: he strikes the sparkler, a small circle round him fills; from then on its star burns whoever touches it,
##   COPY    5.0 s: he walks the way the hero has WALKED, step for step, LATE seconds behind him at first and SOON at the end: whoever
##           stops, turns on his heel or runs in a small circle meets him; who runs the same big round again and again has him in front
##           (_go_round). After he has burnt the hero he stands still and laughs,
##   BURNT   1.3 s: the sparkler is out. He looks at it, and shakes it. The moment to hit him.
## Two of them do not walk in one place: the second one is GAP later.
##
## Tests: src/test/snag_check.gd (his way is the hero's way), motion_check, resume_check.

const RING := 200.0
const START_R := 420.0
const LIGHT := 0.6
const COPY := 5.0
const BURNT := 1.3
const COOLDOWN := 2.8            # x Tune.tempo
const LATE := 1.5
const SOON := 0.7
const GAP := 0.45
const PACE_MAX := 240.0          # he never walks faster than this, however far he is behind
const STAR_R := 24.0
const STAR_X := 15.0
const WARN_R := 38.0
const LAUGH := 0.6               # s he stands after he has burnt him
const STEP := 0.1                # his memory of the hero's way: one place every STEP seconds ...
const TRAIL := 100               # ... and so many of them
const LAP := 2.4                 # s: a round takes the hero longer than this
const SAME := 55.0               # px: so near he comes by the same place again
const FRONT := 3.0               # s he is ahead of him on his round at most

var _cd_until: float = 0.0
var _trail := PackedVector2Array()
var _at: int = 0                 # where in it the newest one is
var _next: float = 0.0           # when the next one is taken
var _seen: int = 0               # how many he has taken
var _late: float = LATE          # how late he comes at first ...
var _soon: float = SOON          # ... and at the end
var _laugh_until: float = -9.0


func setup() -> void:
	radius = 17.0
	body_h = 72.0
	poise = true
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.4 + float(seed_id % 9) * 0.15


func thorny() -> bool:
	return state == &"light" or state == &"copy"


func tick(dt: float) -> void:
	if G.t >= _next:
		_next = G.t + STEP
		if _trail.is_empty():
			_trail.resize(TRAIL)
			_trail.fill(world.player.position)
		_at = (_at + 1) % TRAIL
		_trail[_at] = world.player.position
		_seen += 1
	super.tick(dt)
	_heat()


## What of it burns now.
func _heat() -> void:
	if state == &"copy" and not dead:
		thorn_r = STAR_R * draw_scale
		thorn_at = Vector2(STAR_X, 0.0)
	else:
		thorn_r = 0.0
		thorn_at = Vector2.ZERO
		thorn_v = Vector2.ZERO


## Where the hero was `sec` seconds ago.
func was(sec: float) -> Vector2:
	var k := clampf((sec - (G.t - _next + STEP)) / STEP, 0.0, float(TRAIL - 2))
	var i := int(k)
	return _trail[posmod(_at - i, TRAIL)].lerp(_trail[posmod(_at - i - 1, TRAIL)], k - float(i))


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			if G.t >= _cd_until and dist_to_player() < START_R and world.room_for_thorn() and want_token():
				face_player()
				_warn()
				set_state(&"light")
				Sfx.play(&"fuse", 0.45, 1.5)
				return
			intent = &"flank" if surround(dt, RING + float(seed_id % 5) * 8.0, 0.8) > 0.0 else &"wait"
		&"copy":
			if G.t < _laugh_until:
				thorn_v = Vector2.ZERO
				face_player()
			else:
				_walk_his_way(dt)
			if st >= COPY or world.player.dead:
				_cd_until = G.t + BURNT + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
				set_state(&"burnt")
				Sfx.play(&"sheathe", 0.3, 1.4)
		&"burnt":
			if st >= BURNT:
				set_state(&"idle")


func plan(c: Telegraph) -> bool:
	c.pos = position
	c.r = WARN_R * draw_scale
	c.dur = LIGHT * windup_mul()
	return true


func _warn() -> void:
	warn_circle(position, WARN_R * draw_scale, LIGHT, dmg, {"knock": World.THORN_KNOCK, "then": _lit})


func _lit(_landed: bool) -> void:
	release_token()
	_late = LATE
	_soon = SOON
	for o in world.enemies:
		if o != self and o.kind == kind and o.state == &"copy" and not o.dead:
			_late += GAP
			_soon += GAP
	if on_the_run() and ahead():
		_go_round()
	armor_until = maxf(armor_until, G.t + 0.4)
	set_state(&"copy")


## The hero is on a round that he has run before. Then nobody follows him: whoever walks where he was nearly a whole lap ago walks in FRONT
## of him, and lets him come. (He falls back a lap in all: at the end he is where the hero is.)
func _go_round() -> void:
	var n := mini(_seen, TRAIL - 2)
	var here := world.player.position
	var lap := 0
	var near := SAME * SAME
	for i in range(int(LAP / STEP), n):
		var q := _trail[posmod(_at - i, TRAIL)]
		var d := q.distance_squared_to(here)
		if d < near and (_trail[posmod(_at - i + 1, TRAIL)] - q).dot(world.hero_v) > 0.0:
			near = d
			lap = i
		elif lap > 0:
			break
	if lap == 0:
		return
	var best := INF
	for i in range(6, mini(int(FRONT / STEP), lap - 6)):
		var d := _trail[posmod(_at - lap + i, TRAIL)].distance_squared_to(position)
		if d < best:
			best = d
			_late = float(lap - i) * STEP
	_soon = float(lap) * STEP + 0.2


func _walk_his_way(dt: float) -> void:
	var to := was(lerpf(_late, _soon, clampf(st / COPY, 0.0, 1.0))) - position
	var d := to.length()
	var v := to / d * minf(d * 9.0, minf(move_speed() * 1.6, PACE_MAX)) if d > 2.0 else Vector2.ZERO
	thorn_v = v
	go(v, dt)
	if absf(v.x) > 20.0:
		face_to(v.x)


func on_break(was: StringName) -> void:
	if was == &"light" or was == &"copy":
		_cd_until = maxf(_cd_until, again_at(COOLDOWN))


func on_touched() -> void:
	_laugh_until = G.t + LAUGH
	pop_squash(0.9, 1.12)
	Sfx.play(&"card_in", 0.5, 1.7)


# ======== LOOK ========
# A small stick boy (Man) under a paper plate that is bigger than his head and tied on with a string, his mother's wrapping cloth for a
# cape. He plays the hero, and he plays it big: chest out, knees up.
#   stand   he sways, the plate slips round a little and he looks past it
#   light   crouches over the stick, strikes, throws it up
#   copy    the star held out before him at arm's length, the cape flat behind him, steps too long for his legs
#   laugh   he has got you: bent backwards, a hand on his belly
#   burnt   holds the bent wire up to his plate, turns it round, shakes it

static var A_PLATE := Brush.art(&"foes", &"copycat_plate")
static var A_CAPE := Brush.art(&"foes", &"copycat_cape")
static var A_STAR := Brush.art(&"foes", &"copycat_star")
static var A_STICK := Brush.art(&"foes", &"copycat_stick")
const HIP := 27.0
const TIP := 23.0                # from his fist to the star

static var L_STAND: PackedFloat32Array = Rig.pose({
	"torso": -4, "head": 0, "armF": 26, "elbowF": 58, "weaponF": -20, "armB": -34, "elbowB": 88, "legF": 14, "kneeF": 12, "legB": -14, "kneeB": 8,
})
static var L_LIGHT: PackedFloat32Array = Rig.pose({
	"torso": 26, "spine": 14, "head": 12, "armF": 58, "elbowF": 60, "weaponF": 20, "armB": 66, "elbowB": 48,
}, L_STAND)
static var L_COPY: PackedFloat32Array = Rig.pose({
	"torso": 16, "head": -8, "armF": 92, "elbowF": 8, "weaponF": -8, "armB": -52, "elbowB": 40,
}, L_STAND)
static var L_LAUGH: PackedFloat32Array = Rig.pose({
	"torso": -26, "spine": -10, "head": -16, "armF": 72, "elbowF": 30, "weaponF": -30, "armB": 26, "elbowB": 100,
}, L_STAND)
static var L_BURNT: PackedFloat32Array = Rig.pose({
	"torso": 8, "head": 14, "armF": 66, "elbowF": 82, "weaponF": -10, "armB": 0, "elbowB": 20,
}, L_STAND)

var _m := Man.new(0.74, 0.92, 13.0, 40.0, 11.0)
var _cape := Man.Lag.new(2.8, 0.3)
var _slip := Man.Lag.new(2.2, 0.3)


func draw_body() -> void:
	var live := not preview and dying_t < 0.0
	var m := _m
	var act := state if live else &"idle"
	var laugh := live and act == &"copy" and G.t < _laugh_until
	m.chin = 14.0
	m.open(self, &"laugh" if laugh else act)
	var w := m.want
	var hip := HIP
	var star := 0.0
	var turn := 0.0                  # how far the plate has slipped round
	match act:
		&"light":
			var u := clampf(st / (LIGHT * windup_mul()), 0.0, 1.0)
			Rig.copy(w, L_LIGHT)
			# strikes, strikes again, and up with it
			w[Rig.ARM_B] += 26.0 * sin(u * TAU * 2.0) * (1.0 - smoothstep(0.6, 0.75, u))
			Rig.blend(w, w, L_COPY, smoothstep(0.7, 1.0, u))
			w[Rig.ARM_F] += 50.0 * sin(PI * smoothstep(0.7, 1.0, u))
			hip -= 7.0 * (1.0 - smoothstep(0.65, 0.95, u))
			star = smoothstep(0.35, 0.95, u)
		&"copy":
			Rig.copy(w, L_LAUGH if laugh else L_COPY)
			if laugh:
				w[Rig.TORSO] += 5.0 * sin(G.t * 34.0)
				w[Rig.HEAD] += 6.0 * sin(G.t * 34.0 - 0.8)
			else:
				w[Rig.ARM_F] += 6.0 * sin(m.now * 9.0)
				w[Rig.TORSO] += 5.0 * absf(m.sw)
			star = 1.0
		&"burnt":
			Rig.copy(w, L_BURNT)
			var c := fposmod(st, 0.65)
			w[Rig.WEAPON_F] += 40.0 * sin(c * 46.0) * exp(-c * 6.0)
			w[Rig.HEAD] += 10.0 * sin(st * 5.0)
			turn = 0.12
		_:
			Rig.copy(w, L_STAND)
			w[Rig.TORSO] += 4.0 * sin(m.now * 2.6 + Kit.phase)
			w[Rig.ARM_B] += 22.0 * m.sw
			w[Rig.ARM_F] -= 22.0 * m.sw
			turn = 0.1 * sin(m.now * 1.3 + Kit.phase * 2.0)
	m.suffer(self)
	m.jolt(self)
	m.close(hip, 4.0, 0.1)
	var run := 0.0 if Kit.mo == null else Kit.mo.gait
	var fly := _cape.to(-0.55 + (0.62 if act == &"copy" else 0.4) * run + 0.05 * sin(m.now * 7.0) * run, m.dt)
	var neck: Vector2 = m.j.p[Rig.J_NECK]
	Kit.prop(self, A_CAPE, int(m.now * 7.0) % 3 if run > 0.4 else 0, 0, neck + Vector2(-1.0, 2.0), Vector2.from_angle(fly), 0.92)
	m.draw(self)
	var fist := m.j.hand()
	var dir := m.j.weapon_dir()
	Kit.prop(self, A_STICK, 1 if act == &"burnt" else 0, 0, fist, dir)
	if star > 0.02:
		Kit.prop(self, A_STAR, 0, int(m.now * 14.0) % 3, fist + dir * TIP, Vector2.from_angle(m.now * 2.0), (0.86 + 0.1 * sin(m.now * 40.0)) * star, false, Pal.DANGER)
	var tilt := atan2(m.up.x, -m.up.y) + _slip.to(turn, m.dt)
	Kit.prop(self, A_PLATE, 1 if act == &"burnt" or laugh or Kit.mood == Kit.OUCH else 0, 0, m.hd, Vector2.from_angle(tilt))
	if not Kit.solid:
		# (drawn on the plate with a crayon: two dabs that look at nobody)
		var ax := Vector2.from_angle(tilt)
		for x: float in [-3.4, 8.2]:
			var at := m.hd + ax * x + ax.orthogonal() * 3.6
			if Kit.mood == Kit.OUCH or Kit.mood == Kit.SHUT:
				Kit.eye_px(self, at, 2.8, Kit.mood, Color(0, 0, 0, 0), signf(x))
			else:
				Ink.stroke(self, at - ax.orthogonal() * 2.6, at + ax.orthogonal() * 2.6, 3.4, Kit.mark)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_late", &"_soon"]
const KEPT_T: Array[StringName] = [&"_cd_until", &"_laugh_until", &"armor_until"]            # (moments)


## (The hero's way of the last seconds goes along: without it he would stand where the hero stands now.)
func keep() -> Dictionary:
	var d := go_on(KEPT, KEPT_T)
	if state == &"copy" or state == &"light":
		var way: Array = []
		for i in TRAIL:
			var q := _trail[posmod(_at - i, TRAIL)]
			way.append([snappedf(q.x, 0.1), snappedf(Cfg.unplace_y(q.y), 0.1)])
		d["trail"] = way
	return d


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T)
	if d.get("trail") is Array and (d["trail"] as Array).size() == TRAIL:
		_seen = TRAIL
		_trail.resize(TRAIL)
		_at = TRAIL - 1
		_next = G.t + STEP
		for i in TRAIL:
			var q: Array = d["trail"][i]
			_trail[TRAIL - 1 - i] = Vector2(float(q[0]), Cfg.place_y(float(q[1])))
	_heat()
