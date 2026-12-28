extends Enemy
## 냄비머리 (round 2) — a stick man with a dented pot on his head and the big kitchen knife. The REFERENCE for a rigged enemy.
## Loop: approach to 60 px → windup (front fan) → slash → recover.
## Without a turn it does not circle: it takes ITS OWN place in the ring just outside sword reach
## (Enemy.surround), so a rank of them wraps round the hero, and from there it feints (a half step in
## and back) until its turn comes. From round 4 the places are drawn toward the hero's back, and the one
## that stands behind him gets its turn first (bid_bonus): it strikes while he is busy with the others.
## A hero who runs it does not run after: it walks to where it can head him off (Enemy.way_in) and swings so that the knife comes
## down as he comes by (Enemy.mark).

## ONE-SCREEN COURT: in a formation it holds its post (Enemy base), marches in on its own legs
## (on_march) and, once released, closes in; the ones without an attack token keep a ring just
## outside sword reach, so a rank of them wraps round the hero instead of queueing behind each other.
const REACH := 74.0
const HALF_DEG := 55.0
const SWING_R := 68.0            # it swings at a place no further from it than this
const WINDUP := 0.55
const RECOVER := 0.8
const BLADE := 30.0
const WAIT_RING := 80.0          # its place in the ring round the hero (+ up to 12 px by seed): one step outside its reach
const ASK_R := 104.0             # it asks for its turn only from this close: a turn is never spent on walking up (every place in the ring is closer)
const BACK_BID := 1.5            # seconds of waiting a place behind the hero is worth (x smart())
const CLOSE_IN := 150.0          # outside this it walks straight at the hero, turn or not

static var STANCE: PackedFloat32Array = Rig.pose({
	"torso": 10, "head": -4, "armF": 40, "elbowF": 70, "weaponF": -60, "armB": -10, "elbowB": 30, "legF": 16, "kneeF": 14, "legB": -14, "kneeB": 10,
})
static var WIND: PackedFloat32Array = Rig.pose({
	"torso": -8, "armF": 170, "elbowF": 40, "weaponF": -50, "armB": 40, "elbowB": 40, "legF": 20, "kneeF": 20, "legB": -20, "rootX": -4,
}, STANCE)
static var SLASH: PackedFloat32Array = Rig.pose({
	"torso": 30, "head": -10, "armF": 50, "elbowF": 6, "weaponF": 10, "armB": -40, "elbowB": 20, "legF": 34, "kneeF": 30, "legB": -30, "kneeB": 4, "rootX": 10,
}, STANCE)

var _run_phase: float = 0.0
var _aim: Vector2 = Vector2.RIGHT
var _target := Rig.new_pose()


func setup() -> void:
	radius = 17.0
	body_h = Rig.BODY_H
	use_rig = true
	Rig.copy(pose, STANCE)


func think(dt: float) -> void:
	match state:
		&"idle":
			var d := dist_to_player()
			var at := mark(wind_of(WINDUP)) - position
			if at.length() <= SWING_R and want_token():
				_aim = at.normalized() if at.length() > 2.0 else Vector2(facing, 0)
				face_to(at.x)
				warn_sector(position, REACH, _aim, HALF_DEG, WINDUP, dmg, {"then": _slashed})
				set_state(&"windup")
			elif token or d > CLOSE_IN:
				walk_to(way_in(SWING_R * 0.6), dt)
				_run_phase += move_speed() * dt * 0.052
				Rig.run(_target, STANCE, _run_phase)
				intent = &"close"
			else:
				var moved := 0.0
				var from := position
				if d <= ASK_R and want_token():
					walk_to(way_in(SWING_R * 0.6), dt)
					intent = &"close"
				elif d <= ASK_R and feint_step(dt):
					intent = &"feint"
				elif surround(dt, WAIT_RING + float(seed_id % 4) * 4.0, 0.9, smart()) > 0.0:
					intent = &"flank"
				moved = position.distance_to(from)
				_run_phase += moved * 0.05
				Rig.run(_target, STANCE, _run_phase)
			Rig.blend(pose, pose, _target, clampf(dt * 18.0, 0.0, 1.0))
		&"windup":
			Rig.blend(pose, pose, WIND, clampf(dt * 14.0, 0.0, 1.0))
		&"slash":
			Rig.blend(pose, pose, SLASH, clampf(dt * 40.0, 0.0, 1.0))
			if st >= 0.15:
				set_state(&"recover")
		&"recover":
			Rig.blend(pose, pose, STANCE, clampf(dt * 6.0, 0.0, 1.0))
			if st >= RECOVER:
				release_token()
				set_state(&"idle")


## The fan it would swing from where it stands (or from where it will have stepped in to).
func plan(c: Telegraph) -> bool:
	var v := mark(wind_of(WINDUP)) - position
	var d := v.length()
	var n := v / d if d > 2.0 else Vector2(facing, 0)
	var walk := maxf(d - SWING_R, 0.0)
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position + n * walk
	c.r = REACH
	c.dir = n
	c.half = deg_to_rad(HALF_DEG)
	c.dur = WINDUP * windup_mul() + walk / maxf(move_speed(), 1.0)
	return true


func bid_bonus() -> float:
	return BACK_BID * smart() if behind_hero() else 0.0


## Walking to its formation post: the run cycle instead of the base's hop.
func on_march(_dt: float, px: float) -> void:
	_run_phase += px * 0.052
	Rig.run(_target, STANCE, _run_phase)
	Rig.blend(pose, pose, _target, 0.35)


func _slashed(_hit: bool) -> void:
	set_state(&"slash")
	G.fx.slash(position + Vector2(0, -52), _aim.angle(), REACH * 0.8, HALF_DEG * 2.0, {"thick": 12.0, "col": Pal.ENEMY, "life": 0.13})
	Sfx.play(&"enemy_swing", 0.7)


func on_flinch() -> void:
	Rig.copy(pose, STANCE)
	pose[Rig.TORSO] = -14.0
	pose[Rig.HEAD] = 10.0


# ======== LOOK ========
# A stick man (Man) whose helmet is a saucepan, its handle sticking out behind; his eyes look out from under the rim. The pot sits
# loose: it floats when he drops, tips a moment after his head does, rattles when he is struck and slides over his eyes. The knife is
# far too big for him: he has to heave it up with his whole back, and once it comes down it takes him with it. What is drawn is
# authored here from `state` + `st` (the poses above the banner still drive `pose` for the logic; the look does not read them), so
# every beat is exact under hitstop and slow motion:
#   move     a low hurried walk: he drops into every step, the knife nods in front of him and the pot claps down a moment later
#   stand    the pot creeps down over his eyes until he has had enough and knocks it back up with his free hand
#   feint    half a step in with the knife up: will he?
#   windup   dips under the knife, steps back with it and heaves it over his head; there it is heavy, he leans further and further
#            back under it, until his front foot comes off the floor
#   slash    the foot stamps down, the knife comes over the top (that is seen before the warning is full); the frame the warning fires
#            is already the contact pose with the knife's smear behind it (that is the frame a hitstop freezes), then it is carried
#            down to the floor and he hangs on it
#   recover  THE OPENING: the swing has thrown the pot over his eyes. He pants, gropes for the rim, shoves it back up, and only
#            then puts his feet together again
#   struck   folds around the blow, away from where it came from, blind under the pot, and swings once past upright
#   stunned  his knees go, he goes round and round under the pot

static var A_HEAD := Brush.art(&"foes", &"grunt_head")
static var A_POT := Brush.art(&"foes", &"grunt_pot")
static var A_KNIFE := Brush.art(&"foes", &"grunt_knife")
static var A_SWING := Brush.art(&"base", &"swing")

const HIP := 34.0                # px from the floor to his hip: he goes with bent knees
const POT_UP := 7.0              # px over the middle of his head that the rim sits ...
const POT_SLIP := 10.0           # ... and how far it slides down over his eyes
const SMEAR_T := 0.05            # seconds the knife's smear lives (3 frames)
const BLADE_L := 42.0            # from the fist to the point, drawn
const SWING_FROM := 0.79         # share of the wind-up at which the downswing starts (it is over the top when the warning is full)
const SHOVE_AT := 0.70           # seconds into the recovery at which he has his pot back up
const FIDGET := 1.5              # seconds the pot takes to creep down until he knocks it up

static var L_STANCE: PackedFloat32Array = Rig.pose({
	"torso": 13, "head": -9, "armF": 34, "elbowF": 78, "weaponF": 16, "armB": -20, "elbowB": 44, "legF": 22, "kneeF": 24, "legB": -20, "kneeB": 18,
})
static var L_HIT: PackedFloat32Array = Rig.pose({
	"torso": -26, "head": 22, "armF": 118, "elbowF": 30, "weaponF": 46, "armB": 84, "elbowB": 18, "rootX": -7,
}, L_STANCE)
static var L_HIT_BACK: PackedFloat32Array = Rig.pose({       # struck from behind: thrown forward, head and arms left behind
	"torso": 36, "head": -26, "armF": -46, "elbowF": 24, "weaponF": -30, "armB": -72, "elbowB": 12, "rootX": 7,
}, L_STANCE)
# In the two clips below his feet stay the walk's own (_plant): legF / legB = px a foot is AHEAD of where it stood when he stopped,
# kneeF / kneeB = px it is off the floor, rootY = px his hip has sunk.
static var L_FIGHT: PackedFloat32Array = Rig.pose({"legF": 0, "kneeF": 0, "legB": 0, "kneeB": 0}, L_STANCE)
# t = share of WINDUP.
static var L_WIND: Array = Rig.clip(L_FIGHT, [
	{"t": 0.0, "p": {}},
	{"t": 0.15, "e": "in_out_quad", "p": {"torso": 27, "spine": 6, "head": -18, "armF": 22, "elbowF": 52, "weaponF": 26, "armB": -34, "elbowB": 40, "rootX": 3, "rootY": 5}},
	{"t": 0.30, "e": "in_quad", "p": {"torso": 4, "spine": -4, "head": 0, "armF": 92, "elbowF": 54, "weaponF": 6, "armB": 14, "elbowB": 34, "legB": -6, "kneeB": 6, "rootX": -4, "rootY": 0}},
	{"t": 0.48, "e": "out_quad", "p": {"torso": -20, "spine": -10, "head": 13, "armF": 200, "elbowF": 38, "weaponF": -10, "armB": 78, "elbowB": 20, "legB": -11, "rootX": -9, "rootY": -2}},
	{"t": 0.60, "e": "in_out_quad", "p": {"torso": -14, "spine": -8, "head": 9, "armF": 194, "elbowF": 52, "weaponF": -26, "armB": 64, "elbowB": 34, "legB": -11, "rootX": -7, "rootY": 1}},
	{"t": SWING_FROM, "e": "in_out_quad", "p": {"torso": -29, "spine": -17, "head": 21, "armF": 216, "elbowF": 66, "weaponF": -44, "armB": 90, "elbowB": 8, "legF": 3, "kneeF": 8, "legB": -11, "rootX": -14, "rootY": 3}},
	{"t": 0.94, "e": "in_quad", "p": {"torso": 8, "spine": 0, "head": 0, "armF": 128, "elbowF": 22, "weaponF": -16, "armB": 8, "elbowB": 14, "legF": 18, "kneeF": 5, "legB": -10, "rootX": 5, "rootY": 2}},
	{"t": 1.0, "e": "linear", "p": {"torso": 21, "spine": 5, "head": -11, "armF": 98, "elbowF": 10, "weaponF": -4, "armB": -22, "elbowB": 13, "legF": 20, "legB": -10, "rootX": 10, "rootY": 3}},
])
# t = seconds since the warning fired (slash 0.15 s, then the recovery). The first key IS the contact pose; it is carried through to
# the floor, recoils, then he hangs there spent with the pot on his nose, finds its rim with his free hand and shoves it back.
static var L_SLASH: Array = Rig.clip(L_FIGHT, [
	{"t": 0.0, "p": {"torso": 29, "spine": 8, "head": -16, "armF": 88, "elbowF": 6, "weaponF": 0, "armB": -40, "elbowB": 12, "legF": 20, "legB": -10, "rootX": 13, "rootY": 3}},
	{"t": 0.05, "e": "out_quad", "p": {"torso": 48, "spine": 16, "head": -22, "armF": 28, "elbowF": 0, "weaponF": 2, "armB": -62, "elbowB": 6, "legF": 20, "legB": -10, "kneeB": 2, "rootX": 18, "rootY": 6}},
	{"t": 0.15, "e": "in_out_quad", "p": {"torso": 40, "spine": 12, "head": -12, "armF": 42, "elbowF": 8, "weaponF": 6, "armB": -48, "elbowB": 16, "legF": 20, "legB": -10, "rootX": 15, "rootY": 4}},
	{"t": 0.36, "e": "in_out_quad", "p": {"torso": 47, "spine": 22, "head": 6, "armF": 18, "elbowF": 10, "weaponF": 2, "armB": -14, "elbowB": 30, "legF": 20, "legB": -10, "rootX": 12, "rootY": 7}},
	{"t": 0.50, "e": "in_out_quad", "p": {"torso": 40, "spine": 20, "head": 12, "armF": 16, "elbowF": 14, "weaponF": 6, "armB": 124, "elbowB": 40, "legF": 20, "legB": -10, "rootX": 11, "rootY": 6}},
	{"t": 0.58, "e": "in_out_quad", "p": {"torso": 40, "spine": 20, "head": 12, "armF": 16, "elbowF": 14, "weaponF": 6, "armB": 94, "elbowB": 66, "legF": 20, "legB": -10, "rootX": 11, "rootY": 6}},
	{"t": 0.68, "e": "in_out_quad", "p": {"torso": 41, "spine": 20, "head": 16, "armF": 14, "elbowF": 20, "weaponF": 10, "armB": 112, "elbowB": 82, "legF": 20, "legB": -10, "rootX": 11, "rootY": 8}},
	{"t": 0.82, "e": "in_out_quad", "p": {"torso": -6, "spine": -6, "head": -12, "armF": 20, "elbowF": 62, "weaponF": 26, "armB": 150, "elbowB": 58, "legF": 10, "kneeF": 6, "legB": -10, "rootX": -2, "rootY": -3}},
	{"t": 0.88, "e": "linear", "p": {"torso": 1, "spine": -3, "head": -11, "armF": 26, "elbowF": 69, "weaponF": 22, "armB": 74, "elbowB": 52, "legF": 2, "kneeF": 2, "legB": -8, "kneeB": 3, "rootX": -1, "rootY": -1}},
	{"t": 0.96, "e": "out_quad", "p": {}},
])

var _m := Man.new(0.86, 1.0, 17.0, 40.0, 9.0)
var _pot_y := Man.Lag.new(4.4, 0.2)
var _pot_a := Man.Lag.new(3.4, 0.16)
var _slip := Man.Lag.new(5.0, 0.36)
var _dare := Man.Lag.new(3.0, 0.7)


func draw_body() -> void:
	var live := not preview and dying_t < 0.0
	var hit := live and stagger_t > 0.0 and state == &"idle"
	var m := _m
	m.open(self, &"struck" if hit else state)
	var w := m.want
	var hip := HIP
	var fade := 0.07
	var open := false                # his mouth
	var dizzy := live and stun_t > 0.0
	var slip := 1.0 if dizzy or live and stagger_t > 0.0 else 0.0      # how far the pot is over his eyes
	var reel := 0.0                  # (stunned: which way his head is on its round)
	var wind := maxf(WINDUP * windup_mul(), 0.45)
	var eye := Kit.AUTO
	if hit:
		# snaps into the hit pose, eases out of it as the stagger ends, a little past upright (which way it came from is the blow's:
		# the push has run out long before)
		var u := clampf(1.0 - stagger_t / FLINCH_TIME, 0.0, 1.0)
		Rig.blend(w, L_STANCE, L_HIT_BACK if hurt_dir.x * facing > 0.2 else L_HIT, (1.0 - u) * (1.0 + 0.6 * u) - 0.22 * sin(PI * clampf(u * 2.0 - 1.0, 0.0, 1.0)))
		hip -= 5.0 * (1.0 - u)
		fade = 0.02
		open = true
	elif live and state == &"windup":
		var u := st / wind
		Rig.sample(L_WIND, u, w)
		# the last of the hold: it shakes with the strain, arm and all
		var hard := smoothstep(0.55, SWING_FROM, u) * (1.0 - smoothstep(SWING_FROM, SWING_FROM + 0.06, u))
		w[Rig.WEAPON_F] += sin(st * 80.0) * 5.0 * hard
		w[Rig.ELBOW_B] += sin(st * 71.0) * 5.0 * hard
		hip = _plant(m)
	elif live and (state == &"slash" or state == &"recover"):
		var u := st if state == &"slash" else 0.15 + st
		Rig.sample(L_SLASH, u, w)
		# he pants on his knife
		var puff := sin(u * 17.0) * smoothstep(0.14, 0.3, u) * (1.0 - smoothstep(0.56, 0.7, u))
		w[Rig.SPINE] += 5.0 * puff
		w[Rig.TORSO] += 2.5 * puff
		w[Rig.ROOT_Y] += 1.2 * puff
		hip = _plant(m)
		open = u < 0.6
		eye = Kit.ANGRY if state == &"slash" else Kit.AUTO
		slip = 1.0 if u > 0.1 and u < SHOVE_AT + 0.05 else 0.0
		fade = 0.0
	else:
		var g := 0.0 if Kit.mo == null else Kit.mo.gait
		var up := _dare.to(1.0 if live and intent == &"feint" else 0.0, m.dt)
		Rig.idle(w, L_STANCE, m.now * 1.2 + float(seed_id % 7), 1.0 - 0.7 * g)
		# the walk: he drops onto the foot that comes down and pushes himself off it; what he carries comes after
		var drop := (0.5 - Kit.gait(1.0, 0.0).x) * g
		w[Rig.TORSO] += 6.0 * g + 7.0 * drop
		w[Rig.SPINE] += 8.0 * drop
		w[Rig.HEAD] -= 8.0 * drop
		w[Rig.ARM_F] -= m.sw * 12.0 + 6.0 * drop
		w[Rig.ELBOW_F] -= 20.0 * drop
		w[Rig.WEAPON_F] -= 10.0 * drop
		w[Rig.ARM_B] += m.sw * 46.0
		w[Rig.ELBOW_B] += 16.0 * g - m.sw * 18.0
		w[Rig.TWIST] -= m.sw * 3.5
		if dizzy:
			# his knees go, and he goes round over his feet
			var k := minf(stun_t * 5.0, 1.0)
			m.suffer(self)
			reel = sin(m.now * 4.2 + 0.9) * k
			w[Rig.ROOT_X] += 5.0 * sin(m.now * 4.2 - 0.6) * k
			w[Rig.WEAPON_F] -= 20.0 * k
			hip -= (5.0 + 1.5 * cos(m.now * 8.4)) * k
		elif live and up < 0.1:
			# the pot creeps down his forehead; up with it
			var c := fposmod(m.now + Kit.phase * 3.0, 4.6 + float(seed_id % 5) * 0.7)
			if c < FIDGET + 0.4:
				var a := smoothstep(FIDGET - 0.35, FIDGET - 0.05, c) * (1.0 - smoothstep(FIDGET + 0.1, FIDGET + 0.4, c))
				w[Rig.ARM_B] = lerpf(w[Rig.ARM_B], 128.0 + 26.0 * smoothstep(FIDGET - 0.05, FIDGET + 0.05, c), a)
				w[Rig.ELBOW_B] = lerpf(w[Rig.ELBOW_B], 66.0, a)
				w[Rig.HEAD] -= 9.0 * smoothstep(FIDGET - 0.05, FIDGET + 0.05, c) * a
				slip = 0.5 * smoothstep(0.0, FIDGET * 0.7, c) if c < FIDGET else 0.0
		# the feint: up with the knife, as if
		w[Rig.ARM_F] += 66.0 * up
		w[Rig.ELBOW_F] -= 14.0 * up
		w[Rig.TORSO] -= 9.0 * up
		hip -= 3.0 * absf(up)
	m.close(hip, 4.5, fade)
	_smear(m, wind)
	m.draw(self)
	Kit.prop(self, A_KNIFE, 0, 0, m.j.hand(), m.j.weapon_dir())
	m.head(self, A_HEAD, 1 if open or Kit.mood == Kit.OUCH else 0)
	Kit.eyes_on(self, 3.6, 2.8, 9.4, 4.4, Kit.Eye.BALL, eye)
	# the pot, a beat behind the head under it
	var tilt := atan2(m.up.x, -m.up.y)
	var ride := clampf(_pot_y.to(m.hd.y, m.dt) - m.hd.y, -6.0, 1.0)
	var over := clampf(_slip.to(slip, m.dt), -0.25, 1.1)
	var ang := clampf(_pot_a.to(tilt, m.dt), tilt - 0.4, tilt + 0.4) + over * 0.16 + reel * 0.26
	if live and stagger_t > 0.0:
		ang += sin(G.t * 66.0) * 0.2 * stagger_t / FLINCH_TIME
	Kit.prop(self, A_POT, 0, Kit.boil(2, 3.0), m.hd + m.up * (POT_UP - POT_SLIP * over) + Vector2(0.0, ride) + m.fw * over, Vector2.from_angle(ang))


## A pose of the clips on the feet he stands on: takes legF … kneeB as the way of his feet and turns them into legs. Returns the hip
## close() wants: none, the legs are in the pose now.
func _plant(m: Man) -> float:
	var w := m.want
	var h := (HIP - w[Rig.ROOT_Y]) / m.size
	for i in 2:
		var f := (Kit.foot(1 - i, 2, m.spread, m.stride, m.lift) + Vector2(w[Rig.LEG_F + i * 2], -w[Rig.KNEE_F + i * 2])) / m.size
		var hx := w[Rig.ROOT_X] + (w[Rig.HIPS] if i == 0 else -w[Rig.HIPS])
		Rig.leg_ik(w, i == 0, f.x - hx, h + f.y, 0.2)
	w[Rig.AIR] = 1.0
	w[Rig.ROOT_Y] = Rig.STAND_H - h
	return 0.0


## The way the knife has come, on the frames of the downswing and just after.
func _smear(m: Man, wind: float) -> void:
	var back := 0.0              # radians of it that are still to be seen
	if preview or dying_t >= 0.0:
		return
	if state == &"slash" and st < SMEAR_T:
		back = 2.7 * (1.0 - st / SMEAR_T)
	elif state == &"windup" and st > wind * SWING_FROM:
		back = 1.3 * smoothstep(SWING_FROM + 0.05, 1.0, st / wind)
	if back <= 0.05:
		return
	var sh := m.j.p[Rig.J_SH]
	var v := m.j.tip(BLADE_L) - sh
	Brush.arc(self, A_SWING, 1 if state == &"slash" and st > 0.02 else 0, seed_id, sh, v.length() - 8.0, v.angle() - back, v.angle(), 26.0, Kit.shade, 1.0, Brush.FOE)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = []
const KEPT_T: Array[StringName] = []            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"recover"])
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
