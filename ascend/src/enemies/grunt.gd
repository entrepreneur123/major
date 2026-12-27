extends Enemy
## 냄비머리 (round 2) — a stick man with a dented pot on his head and the big kitchen knife. The REFERENCE for a rigged enemy.
## Loop: approach to 60 px → windup (front fan) → slash → recover.
## Without a turn it does not circle: it takes ITS OWN place in the ring just outside sword reach
## (Enemy.surround), so a rank of them wraps round the hero, and from there it feints (a half step in
## and back) until its turn comes. From round 4 the places are drawn toward the hero's back, and the one
## that stands behind him gets its turn first (bid_bonus): it strikes while he is busy with the others.

## ONE-SCREEN COURT: in a formation it holds its post (Enemy base), marches in on its own legs
## (on_march) and, once released, closes in; the ones without an attack token keep a ring just
## outside sword reach, so a rank of them wraps round the hero instead of queueing behind each other.
const REACH := 74.0
const HALF_DEG := 55.0
const WINDUP := 0.55
const RECOVER := 0.8
const BLADE := 30.0
const WAIT_RING := 80.0          # its place in the ring round the hero (+ up to 12 px by seed): one step outside its reach
const ASK_R := 96.0              # it asks for its turn only from this close: a turn is never spent on walking up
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
			if d > 64.0 and (token or d > CLOSE_IN):
				walk_to(world.player.position, dt)
				_run_phase += move_speed() * dt * 0.052
				Rig.run(_target, STANCE, _run_phase)
				intent = &"close"
			elif d <= 76.0 and want_token():
				_aim = to_player().normalized() if d > 2.0 else Vector2(facing, 0)
				face_player()
				warn_sector(position, REACH, _aim, HALF_DEG, WINDUP, dmg, {"then": _slashed})
				set_state(&"windup")
			else:
				var moved := 0.0
				var from := position
				if d <= ASK_R and want_token():
					walk_to(world.player.position, dt)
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
	var v := to_player()
	var d := v.length()
	var n := v / d if d > 2.0 else Vector2(facing, 0)
	var walk := maxf(d - 66.0, 0.0)
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position + n * walk
	c.r = REACH
	c.dir = n
	c.half = deg_to_rad(HALF_DEG)
	c.dur = WINDUP + walk / maxf(move_speed(), 1.0)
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
	G.fx.slash(position + Vector2(0, -52), _aim.angle(), REACH * 0.8, HALF_DEG * 2.0, {"thick": 12.0, "col": Ink.INK_SOFT, "life": 0.13})
	Sfx.play(&"enemy_swing", 0.7)


func on_flinch() -> void:
	Rig.copy(pose, STANCE)
	pose[Rig.TORSO] = -14.0
	pose[Rig.HEAD] = 10.0


# ======== LOOK ========
# A stick man (Man) whose helmet is a saucepan, its handle sticking out behind; his eyes look out from under the rim. The pot sits
# loose: it floats when he drops, tips a moment after his head does, rattles when he is struck and slides over his eyes. What is drawn is
# authored here from `state` + `st` (the poses above the banner still drive `pose` for the logic; the look does not read them), so
# every beat is exact under hitstop and slow motion:
#   move     a low hurried walk, the knife carried in front of him, the pot bobbing
#   feint    half a step in with the knife up: will he?
#   windup   dips, snaps the knife up and back PAST its mark, settles, rises onto his toes while he
#            aims, and pulls back sharply once more just before he goes
#   slash    the frame the warning fires is already the contact pose with the knife's smear behind
#            it (that is the frame a hitstop freezes), then it overshoots and hangs on the follow-through
#   recover  THE OPENING: the swing has thrown the pot over his eyes. He sags, gropes for the rim, shoves it back up
#   struck   folds around the blow, away from where it came from, blind under the pot

static var A_HEAD := Brush.art(&"foes", &"grunt_head")
static var A_POT := Brush.art(&"foes", &"grunt_pot")
static var A_KNIFE := Brush.art(&"foes", &"grunt_knife")
static var A_SWING := Brush.art(&"base", &"swing")

const HIP := 34.0                # px from the floor to his hip: he goes with bent knees
const POT_UP := 7.0              # px over the middle of his head that the rim sits ...
const POT_SLIP := 10.0           # ... and how far it slides down over his eyes
const SMEAR_T := 0.05            # seconds the knife's smear lives (3 frames)
const BLADE_L := 42.0            # from the fist to the point, drawn
const SWING_FROM := 0.93         # share of the wind-up at which the downswing starts (2 frames early)
const SHOVE_AT := 0.62           # seconds into the recovery at which he has his pot back up

static var L_STANCE: PackedFloat32Array = Rig.pose({
	"torso": 13, "head": -9, "armF": 34, "elbowF": 78, "weaponF": 16, "armB": -20, "elbowB": 44, "legF": 22, "kneeF": 24, "legB": -20, "kneeB": 18,
})
static var L_HIT: PackedFloat32Array = Rig.pose({
	"torso": -26, "head": 22, "armF": 118, "elbowF": 30, "weaponF": 46, "armB": 84, "elbowB": 18,
	"legF": 36, "kneeF": 6, "legB": -4, "kneeB": 42, "rootX": -6,
}, L_STANCE)
static var L_HIT_BACK: PackedFloat32Array = Rig.pose({       # struck from behind: thrown forward, head and arms left behind
	"torso": 36, "head": -26, "armF": -46, "elbowF": 24, "weaponF": -30, "armB": -72, "elbowB": 12,
	"legF": 34, "kneeF": 34, "legB": -22, "kneeB": 8, "rootX": 7,
}, L_STANCE)
# t = share of WINDUP. Dip, snap the knife up and back PAST its mark, settle, a slow rise onto the
# toes while he aims, and a last sharp pull into the back leg: the "and…" before the strike.
static var L_WIND: Array = Rig.clip(L_STANCE, [
	{"t": 0.0, "p": {}},
	{"t": 0.09, "e": "out_quad", "p": {"torso": 26, "head": -16, "armF": 4, "elbowF": 60, "weaponF": 40, "armB": -30, "kneeF": 36, "kneeB": 30}},
	{"t": 0.27, "e": "in_out_quad", "p": {"torso": -24, "spine": -12, "head": 16, "armF": 212, "elbowF": 40, "weaponF": -20, "armB": 80, "elbowB": 20, "legF": 34, "kneeF": 6, "legB": -30, "kneeB": 34, "rootX": -10, "rootY": -3}},
	{"t": 0.42, "e": "in_out_quad", "p": {"torso": -15, "spine": -8, "head": 10, "armF": 196, "elbowF": 52, "weaponF": -26, "armB": 66, "elbowB": 34, "legF": 28, "kneeF": 12, "legB": -26, "kneeB": 28, "rootX": -7}},
	{"t": 0.80, "e": "in_out_quad", "p": {"torso": -21, "spine": -12, "head": 13, "armF": 204, "elbowF": 60, "weaponF": -34, "armB": 76, "elbowB": 24, "legF": 31, "kneeF": 6, "legB": -28, "kneeB": 30, "rootX": -10, "rootY": -5}},
	{"t": SWING_FROM, "e": "in_quad", "p": {"torso": -28, "spine": -16, "head": 19, "armF": 216, "elbowF": 70, "weaponF": -46, "armB": 86, "elbowB": 12, "legF": 35, "kneeF": 16, "legB": -33, "kneeB": 48, "rootX": -14}},
	# the knife is already coming over the top when the warning runs out: the hit lands on the 3rd frame
	{"t": 1.0, "e": "linear", "p": {"torso": 6, "head": -2, "armF": 152, "elbowF": 18, "weaponF": -8, "armB": 6, "elbowB": 20, "legF": 40, "kneeF": 26, "legB": -34, "kneeB": 16, "rootX": 2}},
])
# t = seconds since the warning fired (slash 0.15 s, then the recovery). The first key IS the contact pose; it drives through, recoils,
# then he hangs there spent with the pot on his nose, finds its rim with his free hand and shoves it back where it belongs.
static var L_SLASH: Array = Rig.clip(L_STANCE, [
	{"t": 0.0, "p": {"torso": 34, "spine": 10, "head": -18, "armF": 62, "elbowF": 4, "weaponF": 14, "armB": -48, "elbowB": 12, "legF": 44, "kneeF": 38, "legB": -36, "kneeB": 4, "rootX": 14}},
	{"t": 0.034, "e": "out_quad", "p": {"torso": 46, "spine": 16, "head": -22, "armF": 34, "elbowF": 0, "weaponF": 6, "armB": -60, "elbowB": 6, "legF": 48, "kneeF": 46, "legB": -40, "kneeB": 2, "rootX": 18}},
	{"t": 0.13, "e": "out_cubic", "p": {"torso": 38, "spine": 12, "head": -12, "armF": 42, "elbowF": 6, "weaponF": 8, "armB": -48, "elbowB": 16, "legF": 44, "kneeF": 40, "legB": -36, "kneeB": 6, "rootX": 14}},
	{"t": 0.40, "e": "in_out_quad", "p": {"torso": 44, "spine": 20, "head": 4, "armF": 18, "elbowF": 10, "weaponF": 2, "armB": -20, "elbowB": 32, "legF": 42, "kneeF": 48, "legB": -32, "kneeB": 14, "rootX": 11}},
	{"t": 0.58, "e": "in_out_quad", "p": {"torso": 30, "spine": 14, "head": 10, "armF": 16, "elbowF": 14, "weaponF": 6, "armB": 118, "elbowB": 74, "legF": 38, "kneeF": 42, "legB": -30, "kneeB": 14, "rootX": 8}},
	{"t": 0.70, "e": "in_quad", "p": {"torso": 33, "spine": 16, "head": 16, "armF": 14, "elbowF": 20, "weaponF": 10, "armB": 110, "elbowB": 84, "legF": 38, "kneeF": 44, "legB": -30, "kneeB": 14, "rootX": 8}},
	{"t": 0.78, "e": "out_quad", "p": {"torso": -9, "spine": -6, "head": -14, "armF": 20, "elbowF": 66, "weaponF": 30, "armB": 148, "elbowB": 60, "legF": 18, "kneeF": 8, "legB": -14, "kneeB": 6, "rootY": -3}},
	{"t": 0.95, "e": "in_out_quad", "p": {}},
])

var _m := Man.new(0.86, 1.0, 17.0, 44.0, 9.0)
var _pot_y := Man.Lag.new(4.4, 0.2)
var _pot_a := Man.Lag.new(3.4, 0.16)
var _slip := Man.Lag.new(5.0, 0.36)
var _dare := Man.Lag.new(3.0, 0.7)


func draw_body() -> void:
	var live := not preview and dying_t < 0.0
	var hit := live and stagger_t > 0.0 and state == &"idle"
	var m := _m
	m.open(self, &"struck" if hit else state)
	var hip := HIP
	var open := false                # his mouth
	var blind := live and (stun_t > 0.0 or stagger_t > 0.0)      # the pot is over his eyes
	var wind := WINDUP * windup_mul()
	var eye := Kit.AUTO
	if hit:
		# snaps into the hit pose, eases out of it as the stagger ends
		Rig.blend(m.want, L_STANCE, L_HIT_BACK if push.x * facing > 40.0 else L_HIT, Mx.ease(Mx.E.OUT_QUAD, stagger_t / FLINCH_TIME))
		hip = 0.0
		open = true
	elif live and state == &"windup":
		Rig.sample(L_WIND, st / wind, m.want)
		# the last of the hold: the knife shakes with the strain
		m.want[Rig.WEAPON_F] += sin(st * 80.0) * 4.0 * smoothstep(0.55, 1.0, st / wind)
		hip = 0.0
	elif live and (state == &"slash" or state == &"recover"):
		var u := st if state == &"slash" else 0.15 + st
		Rig.sample(L_SLASH, u, m.want)
		hip = 0.0
		open = u < 0.5
		eye = Kit.ANGRY if state == &"slash" else Kit.AUTO
		blind = u > 0.1 and u < SHOVE_AT + 0.15
	else:
		var g := 0.0 if Kit.mo == null else Kit.mo.gait
		Rig.idle(m.want, L_STANCE, m.now * 1.2 + float(seed_id % 7), 1.0 - 0.7 * g)
		m.want[Rig.TORSO] += 6.0 * g
		m.want[Rig.ARM_F] -= m.sw * 11.0
		m.want[Rig.ARM_B] += m.sw * 30.0
		m.want[Rig.ELBOW_B] += 16.0 * g - m.sw * 12.0
		m.want[Rig.TWIST] -= m.sw * 2.5
		# the feint: up with the knife, as if
		var up := _dare.to(1.0 if live and intent == &"feint" else 0.0, m.dt)
		m.want[Rig.ARM_F] += 66.0 * up
		m.want[Rig.ELBOW_F] -= 14.0 * up
		m.want[Rig.TORSO] -= 9.0 * up
		hip -= 3.0 * absf(up)
	m.close(hip, 3.0, 0.0 if state == &"slash" or state == &"recover" else 0.07)
	_smear(m, wind)
	m.draw(self)
	Kit.prop(self, A_KNIFE, 0, 0, m.j.hand(), m.j.weapon_dir())
	m.head(self, A_HEAD, 1 if open or Kit.mood == Kit.OUCH else 0)
	Kit.eyes_on(self, 3.6, 2.8, 9.4, 4.4, Kit.Eye.BALL, eye)
	# the pot, a beat behind the head under it
	var tilt := atan2(m.up.x, -m.up.y)
	var ride := clampf(_pot_y.to(m.hd.y, m.dt) - m.hd.y, -6.0, 1.0)
	var over := clampf(_slip.to(1.0 if blind else 0.0, m.dt), -0.25, 1.1)
	var ang := clampf(_pot_a.to(tilt, m.dt), tilt - 0.4, tilt + 0.4) + over * 0.16
	if live and stagger_t > 0.0:
		ang += sin(G.t * 66.0) * 0.2 * stagger_t / FLINCH_TIME
	Kit.prop(self, A_POT, 0, Kit.boil(2, 3.0), m.hd + m.up * (POT_UP - POT_SLIP * over) + Vector2(0.0, ride) + m.fw * over, Vector2.from_angle(ang))


## The way the knife has come, on the frames of the downswing and just after.
func _smear(m: Man, wind: float) -> void:
	var back := 0.0              # radians of it that are still to be seen
	if preview or dying_t >= 0.0:
		return
	if state == &"slash" and st < SMEAR_T:
		back = 2.7 * (1.0 - st / SMEAR_T)
	elif state == &"windup" and st > wind * SWING_FROM:
		back = 1.5 * (st / wind - SWING_FROM) / (1.0 - SWING_FROM)
	if back <= 0.05:
		return
	var sh := m.j.p[Rig.J_SH]
	var v := m.j.tip(BLADE_L) - sh
	Brush.arc(self, A_SWING, 1 if state == &"slash" and st > 0.02 else 0, seed_id, sh, v.length() - 8.0, v.angle() - back, v.angle(), 26.0, Kit.shade)
