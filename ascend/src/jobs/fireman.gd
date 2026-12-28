extends Job
## 소방관 — a fire helmet and a thick nozzle held in both hands, its hose looped to his hip. Middle distance.
##
## Basic: a short hard burst into the first two, a sweep from side to side over everybody, and, leaning back
## against it, one thick jet through the whole line.
## Trait 밀어내기: his water pushes. Whoever is pushed into the edge of the court or into another enemy takes
## 60 % (once per push) and, unless it is an elite or a champion, is stunned for half a second. Whoever is hit
## is wet: 15 % slower for 4 seconds.
## Skill 물대포: he braces and holds a long jet for 1.2 seconds. The stick turns it, slowly; with the thumb off
## the stick it drifts after the enemies by itself. Enemy shots that touch it are gone.
## Awakening 소방대장: two nozzles side by side and a tall plate on the helmet, everything he throws is wider,
## and a ring of water bursts out round him when the jet ends.
##
## The drawings of what he wears and holds are in fireman_look.gd. The water is drawn at the bottom of this file.
##
## HOW THE MOVES ARE KEYED. _k() takes the NOZZLE, not the arms: [x, y, angle] = where the leading fist is, px
## from the base of the neck (x forward, y down), and where the mouth points, absolute (0 = down, 90 = forward,
## 180 = up). The other fist sits GRIP px further back. _hands() works both arms out for every key, for the
## idle and the run, and _hold() puts the back fist exactly on the nozzle on the frame that is drawn.
##
## HOW HE MOVES. He is heavy: boots that are lifted and set down flat, the hose over his shoulder tugging behind,
## and he stops with his heels dug in as if the water were already pushing. The hose is never still: it hangs on a
## loose spring (_slack) that every step, start, stop and turn pulls at.

const Look := preload("res://src/jobs/fireman_look.gd")

# --- 밀어내기 (trait) ---
const WET := &"fireman_wet"
const WET_T := 4.0
const WET_SLOW := 0.15
const SLAM_MULT := 0.6
const SLAM_STUN := 0.5
const SLAM_FOR := 0.5             # seconds after a push in which it can end in a wall or in somebody

# --- basics ---
const DUR: Array[float] = [0.46, 0.54, 0.68]
const STRIKE: Array[float] = [0.36, 0.33, 0.42]
const MULT: Array[float] = [1.35, 1.45, 1.8]
const KNOCK: Array[float] = [40.0, 72.0, 135.0]
const HOLD: Array[float] = [0.05, 0.03]      # the freeze when the first two land (the third has the blast's own)
const B1_LEN := 230.0
const B1_R := 15.0
const B1_MANY := 2
const B2_LEN := 214.0             # a little past engage_range: whoever he starts on is in it
const B2_HALF := 75.0             # degrees to each side
const B2_END := 0.60              # the sweep runs from STRIKE[1] to here
const B3_LEN := 290.0
const B3_R := 24.0
const B3_OFF := 0.62
const B3_BACK := 12.0             # px the jet pushes HIM back when he stands
const AWAKE_WIDE := 1.35

# --- skill ---
const SK_CD := 9.0
const SK_DUR := 1.74
const SK_ON := 0.24 / SK_DUR
const SK_OFF := 1.44 / SK_DUR
const WALL: Array = [SK_ON, SK_OFF]   # 물의 벽: nothing hurts him while the jet runs
const SK_TICKS := 9
const SK_MULT := 0.5
const SK_LEN := 400.0
const SK_R := 21.0
const SK_KNOCK := 26.0
const SK_TURN := 60.0             # degrees a second
const SK_DRIFT := 30.0            # ... with the thumb off the stick, after whoever is closest to its line
const RING_R := 170.0
const RING_MULT := 1.5

const CINE_DUR := 1.7
const CINE_T_PLANT := 0.12
const CINE_T_GROW := 0.36
const CINE_T_UP := 0.54
const CINE_T_RING := 0.74

# --- job-only augments ---
const TR_WALL := 1.2
const TR_TURN := 2.0
const TR_FAR := 1.5
const TR_REFUND := 0.5
const TR_REFUND_MAX := 3.0
const TR_SOAK_T := 7.0
const TR_SOAK := 0.35
const TR_WIPE := 0.5                # s off the skill for every shot the second blow washes away
const TR_WETDMG := 0.15

# --- handed down to another job ---
const LEG_SLOW := 0.15
const LEG_EVERY := 4
const LEG_SPURT := 0.7
const LEG_SPURT_LEN := 200.0
const LEG_CD := 12.0
const LEG_DUR := 1.16
const LEG_ON := 0.20 / LEG_DUR
const LEG_OFF := 0.90 / LEG_DUR
const LEG_TICKS := 5
const LEG_MULT := 0.52
const LEG_LEN := 330.0

const GRIP := 13.0                # px between his two hands on the nozzle

## The nozzle of the stance: at the belt, its mouth a little down.
const N0: Array[float] = [19.0, 23.0, 80.0]


## One key (see the header).
static func _k(t: float, noz: Array[float], body: Dictionary, e: String = "linear") -> Dictionary:
	return {"t": t, "p": body, "e": e, "noz": noz}


static var _gj := Rig.Joints.new()


## Both arms onto the nozzle: writes the arm and item channels.
static func _hands(ps: PackedFloat32Array, x: float, y: float, deg: float) -> void:
	var sq := ps[Rig.SQUASH]
	ps[Rig.SQUASH] = 0.0
	Rig.solve(ps, _gj, 1.0, 0.0)
	ps[Rig.SQUASH] = sq
	var fist := _gj.p[Rig.J_SH] + Vector2(x, y)
	_arm(ps, fist - _gj.p[Rig.J_SH_F], Rig.ARM_F, Rig.ELBOW_F, Rig.STR_AF)
	ps[Rig.WEAPON_F] = deg - ps[Rig.ARM_F] - ps[Rig.ELBOW_F]
	var a := deg_to_rad(deg)
	_arm(ps, fist - Vector2(sin(a), cos(a)) * GRIP - _gj.p[Rig.J_SH_B], Rig.ARM_B, Rig.ELBOW_B, Rig.STR_AB)


## One arm from its shoulder to `v`; the elbow bends back, a hand out of reach stretches the arm a little.
static func _arm(ps: PackedFloat32Array, v: Vector2, arm: int, elbow: int, stretch: int) -> void:
	var full := Rig.L_UPPER + Rig.L_FORE
	var dist := maxf(v.length(), 5.0)
	ps[stretch] = clampf(dist / full - 1.0, 0.0, 0.2)
	var al := acos(clampf(dist / full, 0.0, 1.0))
	ps[arm] = rad_to_deg(atan2(v.x, v.y) - al)
	ps[elbow] = rad_to_deg(al) * 2.0


static func _clip(keys: Array, opts: Dictionary = {}) -> Array:
	var c := Rig.clip(STANCE_F, keys, opts)
	for i in c.size():
		var k: Dictionary = c[i]
		var ps: PackedFloat32Array = k.pose
		var noz: Array[float] = keys[i].noz
		_hands(ps, noz[0], noz[1], noz[2])
		k["pose"] = ps
	return c


static func _stance() -> PackedFloat32Array:
	var ps := Rig.pose({"torso": 5, "spine": 4, "head": 1, "legF": 21, "kneeF": 8, "legB": -22, "kneeB": 6, "twist": 1})
	_hands(ps, N0[0], N0[1], N0[2])
	return ps


static var STANCE_F: PackedFloat32Array = _stance()
const RUN_PX := TAU / Player.RUN_PHASE_PER_PX
const BOOT_ON := 0.42                # share of two steps one boot is on the floor
static var RUN_F: Dictionary = Rig.run_style({"lean": 19.0, "cycle_px": RUN_PX})
## The nozzle on the run: hugged to the chest, its mouth down, so that the hose can go up over the shoulder.
const N_RUN: Array[float] = [15.0, 20.0, 62.0]

## Starting: he throws his weight into the hose, it comes tight and jerks him back once, and then it follows.
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 19, "spine": 9, "head": -15, "twist": 5, "rootY": 8, "squash": -0.13, "armF": -10, "elbowF": 6}},
	{"t": 0.38, "p": {"torso": 12, "spine": 4, "head": -10, "twist": 3, "rootY": 5, "squash": -0.06, "armF": -6}, "e": "out_quad"},
	{"t": 0.64, "p": {"torso": -9, "spine": -8, "head": 5, "twist": -4, "rootY": -1, "squash": 0.05, "armF": 12, "elbowF": -6}, "e": "in_quad"},
	{"t": 1.0, "p": {}, "e": "out_quad"},
], {"lag": {"head": 0.07}})
## Stopping: both heels in, all of him leaned back against a push that is not there, the nozzle up in front; it gives,
## he comes down over his front boot, and stands.
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": -24, "spine": -8, "head": 14, "twist": 2, "hips": 3, "rootX": -11, "rootY": 9, "squash": -0.08, "armF": 14, "elbowF": -4, "weaponF": 6}},
	{"t": 0.18, "p": {"torso": -29, "spine": -13, "head": 20, "twist": 3, "hips": 4, "rootX": -14, "rootY": 12, "squash": -0.12, "armF": 22, "elbowF": -8, "weaponF": 10}, "e": "out_quad"},
	{"t": 0.34, "p": {"torso": -25, "spine": -10, "head": 16, "twist": 2, "hips": 4, "rootX": -12, "rootY": 11, "squash": -0.1, "armF": 18, "elbowF": -6, "weaponF": 6}, "e": "in_out_sine"},
	{"t": 0.62, "p": {"torso": 11, "spine": 8, "head": -9, "twist": -2, "rootX": 5, "rootY": 7, "squash": -0.09, "armF": -7, "elbowF": 5, "weaponF": -6}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.06}})
## Turning: the nozzle is swung round low with both arms and the weight of it takes him along; the hose comes after.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 14, "spine": 14, "head": -12, "twist": -10, "hips": -3, "rootY": 9, "squash": -0.13, "armF": -26, "elbowF": 10, "weaponF": -22}},
	{"t": 0.34, "p": {"torso": 17, "spine": 6, "head": -14, "twist": 2, "rootY": 8, "squash": -0.09, "armF": 6, "elbowF": -6, "weaponF": 4}, "e": "in_out_quad"},
	{"t": 0.66, "p": {"torso": -10, "spine": -8, "head": 8, "twist": 7, "hips": 2, "rootY": 1, "squash": 0.05, "armF": 15, "elbowF": -8, "weaponF": 14}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.07}})

## Struck from the front: the nozzle flies up and takes his arms along, one boot leaves the floor; he goes down hard on
## the back leg, the nozzle slams down across his knees, and he gets up behind it.
static var M_HURT_B: Array = _clip([
	_k(0.0, [15, -4, 152], {"torso": -27, "spine": -30, "head": -20, "twist": -6, "legF": 48, "kneeF": 60, "legB": -12, "kneeB": 6, "rootX": -7, "squash": 0.07, "headSq": 0.09}),
	_k(0.2, [13, -9, 164], {"torso": -33, "spine": -34, "head": -28, "twist": -7, "legF": 57, "kneeF": 58, "legB": -10, "kneeB": 12, "rootX": -10, "squash": 0.04, "headSq": 0.04}, "out_quad"),
	_k(0.48, [21, 26, 62], {"torso": 15, "spine": 20, "head": -4, "twist": 4, "legF": 58, "kneeF": 40, "legB": -18, "kneeB": 74, "rootX": -7, "squash": -0.22, "headSq": -0.08}, "in_quad"),
	_k(0.66, [20, 26, 66], {"torso": 13, "spine": 18, "head": -14, "twist": 3, "legF": 54, "kneeF": 38, "legB": -18, "kneeB": 66, "rootX": -6, "squash": -0.16}, "out_quad"),
	_k(0.86, [20, 21, 84], {"torso": 3, "spine": 1, "head": -6, "twist": 1, "legF": 34, "kneeF": 20, "legB": -23, "kneeB": 18, "rootX": 0, "squash": 0.03}, "in_out_quad"),
	_k(1.0, N0, {}, "in_out_sine"),
], {"lag": {"head": 0.05}})
## Struck from behind: he is folded over the nozzle, its mouth hits the floor and holds him up like a crutch; he pushes
## himself off it.
static var M_HURT_F: Array = _clip([
	_k(0.0, [22, 8, 116], {"torso": 22, "spine": -34, "head": -34, "twist": 6, "legF": 26, "kneeF": 20, "legB": -34, "kneeB": 66, "rootX": 6, "squash": 0.07, "headSq": 0.09}),
	_k(0.2, [24, 14, 96], {"torso": 32, "spine": -30, "head": -38, "twist": 6, "legF": 36, "kneeF": 34, "legB": -40, "kneeB": 58, "rootX": 10, "squash": 0.03}, "out_quad"),
	_k(0.46, [20, 27, 18], {"torso": 52, "spine": 24, "head": -16, "twist": 4, "legF": 56, "kneeF": 58, "legB": -44, "kneeB": 6, "rootX": 9, "squash": -0.18, "headSq": -0.07}, "in_quad"),
	_k(0.68, [19, 27, 14], {"torso": 47, "spine": 21, "head": -22, "twist": 4, "legF": 53, "kneeF": 54, "legB": -42, "kneeB": 6, "rootX": 8, "squash": -0.13}, "out_quad"),
	_k(0.86, [20, 23, 62], {"torso": 12, "spine": 7, "head": -10, "twist": 1, "legF": 32, "kneeF": 24, "legB": -26, "kneeB": 8, "rootX": 2, "squash": 0.03}, "in_out_quad"),
	_k(1.0, N0, {}, "in_out_sine"),
], {"lag": {"head": 0.05}})

## The opening: the last heavy step into his place, the hose hauled off the shoulder; he opens it, it coughs once up
## into the air and kicks, he leans on it, and shuts it.
const OP_BOOT := 0.15
const OP_COUGH := 0.52
static var C_OPEN: Array = _clip([
	_k(0.0, [13, 17, 50], {"torso": 12, "spine": 6, "head": -9, "twist": 5, "squash": 0.02, "legF": 62, "kneeF": 62, "legB": -20, "kneeB": 4}),
	_k(OP_BOOT, [15, 23, 44], {"torso": 15, "spine": 13, "head": 4, "twist": 3, "squash": -0.15, "rootX": 2, "legF": 44, "kneeF": 40, "legB": -30, "kneeB": 20}, "in_quad"),
	_k(0.27, [15, 17, 56], {"torso": 3, "spine": 1, "head": -5, "twist": 0, "squash": 0.03, "legF": 31, "kneeF": 14, "legB": -25, "kneeB": 5}, "out_quad"),
	_k(0.42, [6, 26, 74], {"torso": 17, "spine": 13, "head": -7, "twist": 6, "squash": -0.15, "rootX": 3, "legF": 45, "kneeF": 52, "legB": -30, "kneeB": 20}, "in_out_quad"),
	_k(OP_COUGH, [27, 4, 128], {"torso": -11, "spine": -9, "head": 0, "twist": -2, "hips": 3, "squash": 0.03, "rootX": -5, "legF": 43, "kneeF": 8, "legB": -18, "kneeB": 26}, "in_cubic"),
	_k(0.59, [21, 1, 140], {"torso": -20, "spine": -14, "head": 6, "twist": -4, "hips": 4, "squash": -0.05, "rootX": -12, "legF": 45, "kneeF": 2, "legB": -9, "kneeB": 50}, "out_quad"),
	_k(0.74, [25, 14, 104], {"torso": 12, "spine": 7, "head": -8, "twist": 2, "squash": -0.09, "rootX": 3, "legF": 42, "kneeF": 38, "legB": -30, "kneeB": 8}, "in_out_quad"),
	_k(1.0, N0, {}, "in_out_sine"),
], {"lag": {"head": 0.03}})

## The win: the free fist on the hip, the nozzle held out and turned over; he knocks it once, and one last drop falls.
const W_UP := 0.31
const W_KNOCK := 0.45
const W_LAND := 0.68
static var C_WIN: Array = _clip([
	_k(0.0, N0, {}),
	_k(0.15, [7, 28, 96], {"torso": 15, "spine": 13, "head": -5, "twist": 6, "squash": -0.14, "rootX": 1, "legF": 37, "kneeF": 42, "legB": -27, "kneeB": 24}, "out_quad"),
	_k(W_UP, [36, 4, 6], {"torso": -11, "spine": -8, "head": 14, "twist": -4, "hips": 4, "squash": 0.06, "rootX": 3, "legF": 24, "kneeF": 0, "legB": -17, "kneeB": 2}, "in_out_cubic"),
	_k(0.39, [36, -3, -9], {"torso": -14, "spine": -10, "head": 16, "twist": -5, "hips": 4, "squash": 0.08, "rootX": 2, "legF": 24, "kneeF": 0, "legB": -16, "kneeB": 0}, "in_out_sine"),
	_k(W_KNOCK, [36, 9, 9], {"torso": -7, "spine": -5, "head": 15, "twist": -3, "hips": 4, "squash": -0.03, "rootX": 4, "legF": 26, "kneeF": 9, "legB": -18, "kneeB": 8}, "in_cubic"),
	_k(0.55, [36, 4, 4], {"torso": -10, "spine": -8, "head": 19, "twist": -4, "hips": 4, "squash": 0.03, "rootX": 3, "legF": 24, "kneeF": 2, "legB": -17, "kneeB": 2}, "out_back"),
	_k(0.73, [36, 4, 5], {"torso": -11, "spine": -8, "head": 22, "twist": -4, "hips": 4, "squash": 0.04, "rootX": 3, "legF": 24, "kneeF": 1, "legB": -17, "kneeB": 2}, "in_out_sine"),
	_k(0.88, [20, 25, 56], {"torso": 9, "spine": 7, "head": -4, "twist": 2, "squash": -0.07, "rootX": 1, "legF": 31, "kneeF": 26, "legB": -25, "kneeB": 13}, "in_out_quad"),
	_k(1.0, N0, {}, "out_quad"),
], {"lag": {"head": 0.03}})

## 1. The short burst: the nozzle drawn back to the hip, thrown forward with the whole body behind it, and the
## kick of the water lifts its mouth.
static var C_BURST: Array = _clip([
	_k(0.0, [13, 23, 86], {"torso": -3, "spine": -2, "twist": -2, "squash": -0.06, "rootX": -3, "head": 3, "legF": 30, "kneeF": 6, "legB": -20, "kneeB": 22}),
	_k(0.145, [2, 23, 92], {"torso": -9, "spine": -8, "twist": -7, "hips": 3, "squash": -0.13, "rootX": -9, "head": 7, "legF": 40, "kneeF": 4, "legB": -14, "kneeB": 42}, "out_quad"),
	_k(0.29, [0, 22, 94], {"torso": -11, "spine": -9, "twist": -8, "hips": 4, "squash": -0.15, "rootX": -11, "head": 8, "legF": 41, "kneeF": 4, "legB": -14, "kneeB": 45}),
	_k(STRIKE[0], [31, 13, 90], {"torso": 22, "spine": 12, "twist": 8, "hips": -4, "squash": -0.08, "rootX": 12, "head": -10, "legF": 58, "kneeF": 44, "legB": -44, "kneeB": 0}, "in_cubic"),
	_k(0.44, [24, 9, 106], {"torso": 10, "spine": 2, "twist": 4, "squash": 0.02, "rootX": 6, "head": -2, "legF": 54, "kneeF": 40, "legB": -40, "kneeB": 0}, "out_quad"),
	_k(0.58, [27, 14, 93], {"torso": 15, "spine": 7, "twist": 4, "squash": -0.04, "rootX": 7, "head": -5, "legF": 46, "kneeF": 38, "legB": -36, "kneeB": 0}, "in_out_sine"),
	_k(0.80, [22, 20, 84], {"torso": 8, "spine": 5, "twist": 2, "rootX": 3, "head": 0, "legF": 32, "kneeF": 20, "legB": -27, "kneeB": 3}, "in_out_quad"),
	_k(1.0, N0, {}, "settle"),
], {"lag": {"head": 0.03}})

## 2. From side to side: he sinks and turns to the near side, and the mouth goes all the way round to the far one.
static var C_SWEEP: Array = _clip([
	_k(0.0, [16, 25, 66], {"torso": 12, "spine": 7, "twist": 4, "squash": -0.07, "head": -2, "legF": 34, "kneeF": 28, "legB": -28, "kneeB": 8}),
	_k(0.15, [7, 27, 30], {"torso": 20, "spine": 11, "twist": 9, "hips": 4, "squash": -0.16, "rootX": -3, "head": -8, "legF": 50, "kneeF": 58, "legB": -36, "kneeB": 18}, "out_quad"),
	_k(STRIKE[1], [8, 27, 22], {"torso": 22, "spine": 12, "twist": 10, "hips": 4, "squash": -0.18, "rootX": -4, "head": -9, "legF": 52, "kneeF": 62, "legB": -36, "kneeB": 20}),
	_k(0.46, [29, 16, 88], {"torso": 12, "spine": 5, "twist": 0, "squash": -0.10, "rootX": 5, "head": -6, "legF": 50, "kneeF": 46, "legB": -40, "kneeB": 4}, "in_quad"),
	_k(B2_END, [24, -4, 148], {"torso": -7, "spine": -8, "twist": -9, "hips": -4, "squash": 0.04, "rootX": 6, "head": 3, "legF": 42, "kneeF": 26, "legB": -38, "kneeB": 0}, "out_quad"),
	_k(0.72, [24, 0, 140], {"torso": -5, "spine": -6, "twist": -8, "hips": -3, "rootX": 5, "head": 3, "legF": 40, "kneeF": 26, "legB": -36, "kneeB": 0}, "in_out_sine"),
	_k(0.87, [23, 14, 108], {"torso": 2, "spine": 0, "twist": -3, "rootX": 2, "head": 1, "legF": 30, "kneeF": 16, "legB": -28, "kneeB": 3}, "in_out_quad"),
	_k(1.0, N0, {}, "settle"),
], {"lag": {"head": 0.03}})

## 3. The thick jet: he crouches over the nozzle, opens it and hangs back against the push of it with one leg
## stiff in front.
static var C_JET: Array = _clip([
	_k(0.0, [15, 24, 80], {"torso": 12, "spine": 8, "squash": -0.08, "head": -2, "legF": 32, "kneeF": 30, "legB": -26, "kneeB": 20}),
	_k(0.17, [9, 28, 74], {"torso": 28, "spine": 16, "twist": 5, "squash": -0.18, "rootX": 5, "head": -12, "legF": 48, "kneeF": 66, "legB": -41, "kneeB": 6}, "out_quad"),
	_k(0.36, [7, 28, 72], {"torso": 31, "spine": 18, "twist": 6, "squash": -0.21, "rootX": 6, "head": -14, "legF": 50, "kneeF": 72, "legB": -43, "kneeB": 6}),
	_k(STRIKE[2], [27, 18, 90], {"torso": -10, "spine": -8, "twist": 4, "hips": 4, "squash": -0.06, "rootX": -6, "head": 4, "legF": 50, "kneeF": 6, "legB": -18, "kneeB": 40}, "in_cubic"),
	_k(0.48, [25, 18, 97], {"torso": -22, "spine": -16, "twist": 3, "hips": 5, "squash": -0.12, "rootX": -15, "head": 9, "legF": 47, "kneeF": 0, "legB": -9, "kneeB": 58}, "out_quad"),
	_k(0.55, [26, 19, 93], {"torso": -20, "spine": -14, "twist": 3, "hips": 5, "squash": -0.10, "rootX": -13, "head": 8, "legF": 46, "kneeF": 0, "legB": -10, "kneeB": 55}, "in_out_sine"),
	_k(B3_OFF, [25, 18, 96], {"torso": -22, "spine": -15, "twist": 3, "hips": 5, "squash": -0.12, "rootX": -14, "head": 9, "legF": 47, "kneeF": 0, "legB": -9, "kneeB": 57}, "in_out_sine"),
	_k(0.73, [27, 23, 78], {"torso": 8, "spine": 6, "twist": 3, "squash": 0.0, "rootX": -2, "head": -3, "legF": 40, "kneeF": 20, "legB": -24, "kneeB": 22}, "in_out_quad"),
	_k(0.86, [22, 24, 76], {"torso": 9, "spine": 6, "twist": 2, "squash": -0.03, "head": 0, "legF": 30, "kneeF": 20, "legB": -25, "kneeB": 10}, "in_out_sine"),
	_k(1.0, N0, {}, "settle"),
], {"lag": {"head": 0.025}})

const BRACE_A := {"torso": -14, "spine": -12, "twist": 4, "hips": 6, "squash": -0.13, "rootX": -10, "head": 6, "legF": 60, "kneeF": 12, "legB": -37, "kneeB": 32}
const BRACE_B := {"torso": -11, "spine": -10, "twist": 4, "hips": 6, "squash": -0.11, "rootX": -8, "head": 5, "legF": 59, "kneeF": 13, "legB": -36, "kneeB": 31}

## 물대포: down over the nozzle, then a wide stance leaning back, shaking against the push until it stops.
static var C_HOLD: Array = _clip([
	_k(0.0, [14, 25, 80], {"torso": 14, "spine": 8, "squash": -0.10, "head": -3, "legF": 38, "kneeF": 40, "legB": -28, "kneeB": 24}),
	_k(0.065, [6, 28, 76], {"torso": 30, "spine": 17, "twist": 6, "squash": -0.21, "rootX": 5, "head": -13, "legF": 54, "kneeF": 76, "legB": -46, "kneeB": 6}, "out_quad"),
	_k(0.115, [5, 28, 75], {"torso": 32, "spine": 18, "twist": 6, "squash": -0.23, "rootX": 6, "head": -14, "legF": 56, "kneeF": 80, "legB": -48, "kneeB": 5}),
	_k(SK_ON, [28, 17, 91], {"torso": -6, "spine": -6, "twist": 5, "hips": 5, "squash": -0.06, "rootX": -3, "head": 2, "legF": 56, "kneeF": 18, "legB": -40, "kneeB": 20}, "in_cubic"),
	_k(0.18, [25, 18, 97], {"torso": -19, "spine": -15, "twist": 4, "hips": 6, "squash": -0.15, "rootX": -13, "head": 8, "legF": 61, "kneeF": 10, "legB": -36, "kneeB": 36}, "out_quad"),
	_k(0.26, [26, 19, 92], BRACE_B, "in_out_sine"),
	_k(0.34, [25, 18, 95], BRACE_A, "in_out_sine"),
	_k(0.42, [26, 19, 92], BRACE_B, "in_out_sine"),
	_k(0.50, [25, 18, 95], BRACE_A, "in_out_sine"),
	_k(0.58, [26, 19, 92], BRACE_B, "in_out_sine"),
	_k(0.66, [25, 18, 95], BRACE_A, "in_out_sine"),
	_k(0.74, [26, 19, 92], BRACE_B, "in_out_sine"),
	_k(SK_OFF, [25, 18, 96], BRACE_A, "in_out_sine"),
	_k(0.875, [29, 23, 78], {"torso": 12, "spine": 9, "twist": 4, "squash": -0.02, "rootX": 1, "head": -5, "legF": 52, "kneeF": 32, "legB": -36, "kneeB": 22}, "in_out_quad"),
	_k(0.93, [23, 25, 73], {"torso": 12, "spine": 8, "twist": 2, "squash": -0.05, "head": -2, "legF": 38, "kneeF": 30, "legB": -30, "kneeB": 14}, "in_out_sine"),
	_k(1.0, N0, {}, "in_out_quad"),
], {"lag": {"head": 0.012}})

## The awakening: the nozzle set toward the ground, head down; the second one snaps on beside it and the plate
## of the helmet grows; then both up at the sky, and what went up comes down round him.
static var C_CINE: Array = _clip([
	_k(0.0, [18, 14, 96], {"torso": -4, "spine": -4, "squash": 0.06, "head": 4, "legF": 26, "kneeF": 10, "legB": -24, "kneeB": 4}),
	_k(0.06, [16, 6, 110], {"torso": -9, "spine": -8, "squash": 0.12, "rootY": -3, "head": 8, "legF": 24, "kneeF": 6, "legB": -22, "kneeB": 4}, "out_quad"),
	_k(CINE_T_PLANT, [18, 27, 40], {"torso": 18, "spine": 12, "squash": -0.14, "rootX": 1, "head": 12, "legF": 44, "kneeF": 46, "legB": -36, "kneeB": 24}, "in_cubic"),
	_k(0.31, [18, 28, 36], {"torso": 21, "spine": 14, "squash": -0.17, "rootX": 1, "head": 18, "legF": 46, "kneeF": 52, "legB": -36, "kneeB": 28}, "in_out_sine"),
	_k(CINE_T_GROW, [20, 21, 78], {"torso": -2, "spine": -2, "squash": 0.05, "head": -8, "legF": 34, "kneeF": 22, "legB": -30, "kneeB": 8}, "out_back"),
	_k(0.46, [12, 27, 86], {"torso": 16, "spine": 10, "squash": -0.18, "head": -4, "legF": 48, "kneeF": 60, "legB": -36, "kneeB": 32}, "in_out_quad"),
	_k(CINE_T_UP, [25, -25, 176], {"torso": -14, "spine": -14, "twist": -3, "squash": 0.15, "rootX": -3, "rootY": -4, "head": -14, "legF": 26, "kneeF": 4, "legB": -22, "kneeB": 4}, "in_cubic"),
	_k(0.60, [24, -18, 178], {"torso": -12, "spine": -10, "twist": -3, "squash": -0.12, "rootX": -3, "head": -12, "legF": 44, "kneeF": 46, "legB": -36, "kneeB": 26}, "out_quad"),
	_k(0.69, [24, -19, 176], {"torso": -13, "spine": -11, "twist": -3, "squash": -0.10, "rootX": -3, "head": -12, "legF": 43, "kneeF": 44, "legB": -36, "kneeB": 24}, "in_out_sine"),
	_k(CINE_T_RING, [24, 10, 112], {"torso": 4, "spine": 2, "squash": -0.20, "rootX": 2, "head": -6, "legF": 56, "kneeF": 66, "legB": -44, "kneeB": 26}, "in_quad"),
	_k(0.88, [23, 14, 104], {"torso": 2, "spine": 1, "squash": -0.10, "rootX": 1, "head": -6, "legF": 48, "kneeF": 48, "legB": -38, "kneeB": 18}, "out_quad"),
	_k(1.0, N0, {}, "in_out_quad"),
])

## The colour of his hits (Player.job_accent).
var accent: Color = Pal.FIREMAN


## Somebody the water has pushed: does it end in a wall, or in somebody else?
class Shove:
	var e: Enemy = null
	var dir := Vector2.ZERO
	var key := 0                      # the swing or the cast that pushed it: one slam each
	var until := 0.0
	var done := false


var _acts: Array[Dictionary] = []
var _act_hold: Dictionary = {}
var _look_awake: bool = false

var _shoves: Array[Shove] = []
var _slammed: Dictionary = {}          # instance id -> the push (Shove.key) that has slammed it: one slam each
# the skill
var _ticks: int = 0
var _saved: float = 0.0           # seconds this use has had back
var _swept: Array[Enemy] = []     # whom the running sweep has hit
var _sweep_id: int = 0
# 0 → 1 while the second nozzle and the plate grow
var _grown: float = 0.0
# the hose hangs on a loose spring behind his steps
var _slack: Vector2 = Vector2.ZERO
var _slack_v: Vector2 = Vector2.ZERO
var _vx: float = 0.0                 # his speed forward and the way he faced on the tick before
var _faced: int = 1
var _haul: float = 0.0               # 1 = the hose lies over his shoulder (the run), 0 = it runs past his hip
var _step: float = 0.0               # the bounce his steps give the hose, px
var _jolt: float = 0.0               # 1 = a bump of water comes through the hose while he stands
# the arm the drawing borrows for a moment (_hold)
var _was_el: Vector2 = Vector2.ZERO
var _was_ha: Vector2 = Vector2.ZERO
var _was_bow: float = 0.0
var _dir: Vector2 = Vector2.RIGHT     # where the nozzle points on the frame being drawn

# as a sub job: one instance keeps every legacy of the run (p.vars), the others only draw
var _leg_n: int = 0
var _leg_clip: Array = []
var _leg_clip_base: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	id = &"fireman"
	name = "소방관"
	title = "물줄기로 밀어내기"
	tags = "중거리 / 밀기 / 여럿"
	tagline = "물줄기로 적을 밀어내고, 벽과 다른 적에 부딪치게 한다."
	glyph = "소"
	base_stats = {"max_hp": 140.0, "atk": 9.5, "aspd": 1.0, "move": 250.0, "def": 0.26, "crit": 0.05, "crit_dmg": 1.6, "area": 1.0}
	skill_label = "물대포"
	skill_icon = &"fireman_jet"
	skill_cd = SK_CD
	combo_len = 3
	aim_range = 300.0
	engage_range = 205.0
	stance = STANCE_F
	run_style = RUN_F
	moves = {&"start": [M_START, 0.27], &"stop": [M_STOP, 0.5], &"turn": [M_TURN, 0.33], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.5, "accel": 0.8, "stop": 1.1}
	awake_gain = {"max_hp": 75.0, "atk": 0.33, "aspd": 0.14}
	awaken_name = "소방대장"
	awaken_title = "소방관 각성"
	awaken_tagline = "두 줄로 쏴서 물줄기가 굵어지고, 물대포 끝에 둘레로 물이 터진다."
	_build_actions()


func _build_actions() -> void:
	_acts = [
		{
			"id": &"fireman_1", "kind": &"basic", "dur": DUR[0], "aspd": true, "clip": C_BURST, "move": 0.85, "cancel": 0.68, "blend": 0.034,
			"aim_pose": 1.0, "aim_back": 0.0, "strike_t": STRIKE[0],
			"events": [{"t": STRIKE[0], "fn": _burst}],
		},
		{
			"id": &"fireman_2", "kind": &"basic", "dur": DUR[1], "aspd": true, "clip": C_SWEEP, "move": 0.85, "cancel": 0.74, "blend": 0.05,
			"aim_pose": 0.8, "aim_back": 0.0, "strike_t": STRIKE[1],
			"events": [{"t": STRIKE[1], "fn": _sweep_on}, {"t": lerpf(STRIKE[1], B2_END, 0.35), "fn": _sweep.bind(-1.0, -0.33)},
				{"t": lerpf(STRIKE[1], B2_END, 0.6), "fn": _sweep.bind(-0.33, 0.33)}, {"t": lerpf(STRIKE[1], B2_END, 0.85), "fn": _sweep.bind(0.33, 1.0)}],
		},
		{
			"id": &"fireman_3", "kind": &"basic", "dur": DUR[2], "aspd": true, "clip": C_JET, "move": 0.75, "cancel": 0.76, "blend": 0.05,
			"aim_pose": 1.0, "aim_back": 0.0, "strike_t": STRIKE[2],
			"events": [{"t": STRIKE[2], "fn": _jet}],
		},
	]
	_act_hold = {
		"id": &"fireman_jet", "kind": &"skill", "dur": SK_DUR, "aspd": false, "clip": C_HOLD, "move": 0.0, "legs": false,
		"aim": "keep", "aim_pose": 1.0, "aim_back": 0.0, "armor": [0.0, SK_OFF], "cancel": 0.90, "blend": 0.05,
		"on_start": _hold_start, "on_update": _hold_update,
		"events": [{"t": SK_ON, "fn": _hold_on}, {"t": SK_OFF, "fn": _hold_off}],
		"strikes": range(SK_TICKS).map(func(i: int) -> float: return SK_ON + (SK_OFF - SK_ON) * (float(i) + 0.3) / float(SK_TICKS)),
	}


# --- contract ------------------------------------------------------------------------------------------------

func equip(p: Player) -> void:
	_shoves.clear()
	_slammed.clear()
	Enemy.STACK_STYLE[WET] = {"shape": "dot", "col": Pal.FIREMAN_B}
	p.on(&"pre_hit", _on_pre_hit, &"job")
	p.on(&"hit", _on_hit, &"job")
	p.on(&"stage_start", func(_stage: int) -> void:
		_shoves.clear()
		_slammed.clear(), &"job")


func basic(_p: Player, step: int) -> Dictionary:
	return _acts[clampi(step, 0, 2)]


func skill(_p: Player) -> Dictionary:
	if has_trait(&"guard"):
		_act_hold["iframes"] = WALL
	return _act_hold


func update(p: Player, dt: float) -> void:
	if dt <= 0.0:
		return
	if _awake() and _grown < 1.0:
		_grown = minf(1.0, _grown + dt / 0.26)
	_look_after(p)
	# the hose: every change of speed throws it, and it is dragged along behind
	var vx := p.vel.x * float(p.facing)
	if p.facing != _faced:
		_faced = p.facing
		_slack = Vector2(9.0, -6.0)           # he has turned: it is still on the other side, and swings round
		_vx = vx
	_slack_v += Vector2(clampf(_vx - vx, -260.0, 260.0) * 0.62, 0.0)
	_vx = vx
	var going := p.vel.length() > 90.0 and not p.acting()
	_haul = move_toward(_haul, 1.0 if going else 0.0, dt / (0.16 if going else 0.12))
	var pull := Vector2(-vx, -absf(p.vel.y) * 0.5) * 0.03 + Vector2(-0.4, 1.0) * (_step if going else 0.0) - Vector2(7.0, 3.0) * _jolt
	_slack_v += ((pull - _slack) * 150.0 - _slack_v * 12.0) * dt
	_slack = (_slack + _slack_v * dt).limit_length(19.0)
	_jolt = 0.0


const JOLT := 4.4                     # s between two bumps in the hose


## Wide and heavy on both boots, the weight going slowly from one to the other. Every few seconds a bump of water comes
## through the hose: the nozzle kicks, he is pushed back, leans on it and has it again.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.0)
	var sway := sin(time * 1.15)
	var x := N0[0] + 0.5 * sway
	var y := N0[1] + 0.8 * sin(time * 2.1 + 0.6)
	var deg := N0[2] + 1.8 * sin(time * 2.1)
	var dx := 2.6 * sway
	var dy := 1.8 + 0.8 * sin(time * 2.1 - 0.5)
	out[Rig.TORSO] += 1.6 * sway
	out[Rig.HEAD] -= 1.8 * sin(time * 1.15 - 0.7)
	var u := fposmod(time + 2.4, JOLT) / 0.95
	if u < 1.0 and (p == null or p.stop_frac() < 0.0):
		var hit := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.16, 0.42, u))         # it kicks
		var push := smoothstep(0.22, 0.46, u) * (1.0 - smoothstep(0.58, 1.0, u))        # he leans on it
		var shiver := sin(u * 46.0) * hit
		x += -8.0 * hit + 6.0 * push
		y += -5.0 * hit + 2.0 * push
		deg += 24.0 * hit - 11.0 * push + 5.0 * shiver
		dx += -8.0 * hit + 5.0 * push
		dy += 2.0 * hit + 4.4 * push
		out[Rig.TORSO] += -13.0 * hit + 11.0 * push
		out[Rig.SPINE] += -7.0 * hit + 5.0 * push
		out[Rig.HEAD] += 7.0 * hit - 9.0 * push
		out[Rig.SQUASH] -= 0.05 * push
		_jolt = smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.08, 0.2, u))
	Rig.plant(out, STANCE_F, dx, dy)
	_hands(out, x, y, deg)


## One boot over two steps: 0 it comes down flat, BOOT_ON it leaves the floor. In the air it hangs behind for a moment,
## is lifted high with the knee, goes out too far and is set down hard.
static func _boot(out: PackedFloat32Array, front: bool, u: float, mid: float, hip: float) -> void:
	var way := RUN_PX * BOOT_ON
	var x := 0.5 - u / BOOT_ON
	var up := 0.0
	if u > BOOT_ON:
		var q := (u - BOOT_ON) / (1.0 - BOOT_ON)
		x = -0.5 + smoothstep(0.0, 0.86, q) * 1.13 - 0.13 * smoothstep(0.84, 1.0, q)
		up = 22.0 * sin(pow(q, 1.15) * PI) + 3.0 * sin(q * TAU)
	else:
		up = 2.6 * smoothstep(BOOT_ON * 0.72, BOOT_ON, u) * (1.0 - smoothstep(BOOT_ON * 0.98, BOOT_ON, u))
	Rig.leg_ik(out, front, mid + way * x + (-out[Rig.HIPS] if front else out[Rig.HIPS]), hip - maxf(up, 0.0))


## A heavy trot: he falls from one boot onto the other, the knees take it, the shoulders roll, and the hose over his
## shoulder tugs at him once every step.
func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.copy(out, stance)
	var c := phase / TAU
	var u := c - floorf(c)
	var w := u * 2.0 - floorf(u * 2.0)                            # one step: 0 = a boot comes down
	var high := -cos((w - 0.30) * TAU)                            # -1 the knees take him, +1 he is off the floor
	var roll := sin((u - 0.05) * TAU)                             # over the one side, over the other
	var tug := sin((w - 0.12) * TAU)
	var hip := 34.4 + 5.6 * high
	out[Rig.HIPS] = 4.0 * roll
	_boot(out, true, u, 2.5, hip)
	_boot(out, false, fposmod(c + 0.5, 1.0), 2.5, hip)
	out[Rig.ROOT_Y] = Rig.STAND_H - hip
	out[Rig.AIR] = 1.0
	out[Rig.TORSO] = 27.0 - 7.0 * high + 4.4 * roll
	out[Rig.SPINE] = 11.0 - 6.4 * tug
	out[Rig.HEAD] = -24.0 + 7.0 * sin((w - 0.42) * TAU) - 3.0 * roll
	out[Rig.TWIST] = 8.0 * roll
	out[Rig.SQUASH] = 0.045 * high - 0.025
	_step = 4.5 * high
	_hands(out, N_RUN[0] - 1.6 * tug + 1.6 * roll, N_RUN[1] + 2.4 * sin((w - 0.46) * TAU), N_RUN[2] + 7.0 * sin((w - 0.55) * TAU) + 4.0 * roll)


func open_clip() -> Dictionary:
	return open_move(&"fireman_open", C_OPEN, 0.98, {"events": [{"t": OP_BOOT, "fn": _open_boot}, {"t": OP_COUGH, "fn": _open_cough}]})


func _open_boot(p: Player) -> void:
	Sfx.play(&"jump_land", 0.35, 0.8)
	_fx_feet(p, -12.0, 30.0, true)


func _open_cough(p: Player) -> void:
	Sfx.play(&"thrust", 0.35, 1.2)
	_slack_v += Vector2(-150.0, -90.0)
	_fx_cough(p)


func win_clip() -> Dictionary:
	return win(&"fireman_win", C_WIN, 0.76, [W_UP, 0.74], {"events": [{"t": W_KNOCK, "fn": _win_knock}]})


func _win_knock(_p: Player) -> void:
	Sfx.play(&"hit_light", 0.3, 1.5)
	_slack_v += Vector2(0.0, 120.0)


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("물 뿌리기", "짧게 쏘고, 넓게 뿌리고, 굵은 물줄기로 뚫는다. 맞은 적은 밀려나고 젖는다.",
			[["짧게 쏘기", MULT[0], "b1"], ["넓게 뿌리기", MULT[1], "b2"], ["굵은 물줄기", MULT[2], "b3"]], [["닿는 거리", share(B1_LEN)], ["굵은 물줄기의 거리", share(B3_LEN)], ["젖은 적", "%s 동안 이동 속도 -%s" % [sec(WET_T), pct(WET_SLOW)]]]),
		fact("특성", "밀어내기", "밀려난 적이 화면 끝이나 다른 적에 부딪치면 다치고 기절한다.",
			[["부딪친 피해", pct(SLAM_MULT), "t_slam"], ["기절", sec(SLAM_STUN)]]),
		fact("스킬", skill_label, "굵은 물줄기를 길게 쏘며 천천히 돌린다. 닿은 적을 밀고, 닿은 탄을 지운다.",
			[["계속 맞은 적에게", "%s × %d" % [pct(SK_MULT), SK_TICKS], "skill"], ["쿨타임", sec(skill_cd), "cd"], ["쏘는 시간", sec((SK_OFF - SK_ON) * SK_DUR)], ["닿는 거리", share(SK_LEN)]]),
		fact("각성", awaken_name, "두 줄로 쏴서 물줄기가 굵어지고, 물대포가 끝나면 둘레로 물이 터진다.",
			gain_nums(awake_gain, awake_heal) + [["물줄기의 굵기", num(AWAKE_WIDE) + "배"], ["터지는 물", pct(RING_MULT)], ["터지는 넓이", share(RING_R)]]),
		fact("강점", "", "적이 다가오지 못하게 한다. 밀고 적시고 탄까지 지워서 안전하게 싸운다."),
		fact("약점", "", "물이 닿는 만큼만 아프다. 밀어낸 적이 흩어져서 한꺼번에 끝내기 어렵다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 짧게 쏘고, 넓게 뿌리고, 굵게 뚫는다", "특성 · 밀어내기: 벽·적에 부딪치면 %s, %s 기절" % [pct(SLAM_MULT), sec(SLAM_STUN)], "스킬 · 물대포: %s 돌려 쏴 %s, 적 탄도 지운다" % [sec((SK_OFF - SK_ON) * SK_DUR), pct(SK_MULT * SK_TICKS)]]


func awaken_lines() -> Array[String]:
	return ["두 줄로 쏴서 물줄기가 %s 굵어진다" % [pct(AWAKE_WIDE - 1.0)], "물대포가 끝나면 둘레로 물이 터진다", "그 물은 피해 %s에 멀리 밀어낸다" % pct(RING_MULT)]


# --- 밀어내기 ----------------------------------------------------------------------------------------------------

func _on_pre_hit(h: Hit, e: Enemy) -> void:
	if has_trait(&"wetdmg") and h.is_direct() and not h.echo and e.stack_n(WET) > 0:
		h.mult *= 1.0 + TR_WETDMG
		h.flat *= 1.0 + TR_WETDMG
		Tally.more(h, &"trait:fireman:wetdmg", 1.0 + TR_WETDMG)


func _on_hit(h: Hit, e: Enemy) -> void:
	if h.echo or e.dead or not (h.src == &"basic" or h.src == &"skill"):
		return
	var soak := has_trait(&"soak")
	var sec := TR_SOAK_T if soak else WET_T
	e.add_stack(WET, 1, 1, sec)
	e.add_slow(1.0 - (TR_SOAK if soak else WET_SLOW), sec)
	if h.src == &"skill" or h.tag == &"fireman_3":
		_fx_splash(e, h.dir if h.dir != Vector2.ZERO else e.position - h.origin, 26.0 if h.tag == &"fireman_jet" else 40.0)
	_shoved(e, h.swing_id if h.src == &"basic" else -h.cast_id - 1)


## Remember whom the water has just set sliding, until it has stopped.
func _shoved(e: Enemy, key: int) -> void:
	if e.is_boss or e.armored() or e.push.length_squared() < 100.0 * 100.0:
		return
	var free: Shove = null
	for s in _shoves:
		if s.e == e:
			free = s
			break
		if s.e == null:
			free = s
	if free == null:
		free = Shove.new()
		_shoves.append(free)
	if free.e != e or free.key != key:
		free.done = _slammed.get(e.get_instance_id(), 0) == key
	free.e = e
	free.key = key
	free.dir = e.push.normalized()
	free.until = G.t + SLAM_FOR


func _look_after(p: Player) -> void:
	for s in _shoves:
		if s.e == null:
			continue
		if G.t > s.until or not is_instance_valid(s.e) or s.e.dead:
			s.e = null
			continue
		if s.done or s.e.push.length_squared() < 60.0 * 60.0:
			continue
		if _at_wall(s.e, s.dir):
			s.done = true
			_slammed[s.e.get_instance_id()] = s.key
			_slam(p, s.e, s.dir, true)
			continue
		var o := _against(p, s.e, s.dir)
		if o != null:
			s.done = true
			_slammed[s.e.get_instance_id()] = s.key
			_slam(p, s.e, s.dir, false)
			if is_instance_valid(o) and not o.dead and not (o.big() or o.armored()):
				o.knockback(s.dir, 16.0)


## Up against the edge of the court it is being pushed to? (Its top edge is where its head meets the strip above.)
static func _at_wall(e: Enemy, dir: Vector2) -> bool:
	var lo := Cfg.ARENA.position + Vector2.ONE * (Cfg.ARENA_PAD + 1.0)
	var hi := Cfg.ARENA.end - Vector2.ONE * (Cfg.ARENA_PAD + 1.0)
	return (dir.x < -0.25 and e.position.x <= lo.x) or (dir.x > 0.25 and e.position.x >= hi.x) \
		or (dir.y > 0.25 and e.position.y >= hi.y) or (dir.y < -0.25 and e.position.y <= maxf(lo.y, e.head_line() + 1.0))


## Whom it runs into on its way (null = nobody yet).
static func _against(p: Player, e: Enemy, dir: Vector2) -> Enemy:
	for o: Enemy in p.world.enemies:
		if o == e or o.dead or not o.targetable:
			continue
		var v := o.position - e.position
		var near := e.radius + o.radius + 3.0
		var d2 := v.length_squared()
		if d2 < near * near and v.dot(dir) > 0.35 * sqrt(d2):
			return o
	return null


func _slam(p: Player, e: Enemy, dir: Vector2, wall: bool) -> void:
	e.push = Vector2.ZERO
	_fx_slam(e, dir, wall)
	var h := Hit.make(&"proc", TR_WALL if wall and has_trait(&"wall") else SLAM_MULT, &"dot").with_tag(&"fireman_slam")
	h = h.with_knock(0.0).with_dir(dir).with_origin(e.position - dir * 20.0).with_accent(Pal.FIREMAN)
	Tally.made(h, &"trait:fireman:wall", h.mult / SLAM_MULT)
	if not e.big():
		h.stun = SLAM_STUN                  # (every basic slams at a wall: the strong ones would never act again)
	h.melee = false
	p.world.hit_one(e, h)
	p.world.add_hitstop(0.045 if wall else 0.03)
	if not e.dead:
		# flat against what it has run into
		var flat := 0.30 if wall else 0.20
		if absf(dir.x) > absf(dir.y):
			e.pop_squash(1.0 - flat, 1.0 + flat * 0.6)
		else:
			e.pop_squash(1.0 + flat * 0.6, 1.0 - flat)
	if has_trait(&"refund") and _saved < TR_REFUND_MAX:
		_saved += TR_REFUND
		p.cd_skill.refund(TR_REFUND)


# --- basics ---------------------------------------------------------------------------------------------------

func _wide() -> float:
	return AWAKE_WIDE if awakened else 1.0


func _water(src: StringName, mult: float, feel: StringName, tag: StringName, p: Player, knock: float) -> Hit:
	var h := Hit.make(src, mult, feel).with_tag(tag).with_knock(knock).with_dir(p.aim).with_origin(p.position).with_accent(Pal.FIREMAN)
	h.melee = false
	return h


## A short stop when it lands; shorter still for quick hands, so that the combo keeps flowing.
static func _freeze(p: Player, sec: float) -> void:
	p.world.add_hitstop(sec / maxf(1.0, p.stats.get_stat(&"aspd")))


## The first two bodies on the line: the water stops at the second.
func _burst(p: Player) -> void:
	var far := B1_LEN * p.area()
	var r := B1_R * _wide() * p.area()
	var h := _water(&"basic", MULT[0], &"shot", &"fireman_1", p, KNOCK[0])
	h.swing_id = p.begin_swing(h.tag)
	var list := p.world.enemies_in_capsule(p.position, p.position + p.aim * far, r)
	if list.size() > B1_MANY:
		list.sort_custom(func(a: Enemy, b: Enemy) -> bool: return (a.position - p.position).dot(p.aim) < (b.position - p.position).dot(p.aim))
		list.resize(B1_MANY)
	if list.size() == B1_MANY:
		var last := list[0] if (list[0].position - list[1].position).dot(p.aim) > 0.0 else list[1]
		far = minf(far, (last.position - p.position).dot(p.aim) + 14.0)
	_fx_spurt(p, far, r * 2.0, 0.24)
	Sfx.play(&"thrust", 0.75, 1.25)
	if p.world.strike_list(list, h) > 0:
		Sfx.play(&"hit_medium", 0.6, 1.1)
		_freeze(p, HOLD[0])


func _sweep_on(p: Player) -> void:
	_swept.clear()
	_sweep_id = p.begin_swing(&"fireman_2")
	_fx_sweep(p, B2_LEN * p.area())
	Sfx.play(&"swing", 0.8, 0.8)


## The part of the fan between two sides (-1 .. 1): the water gets to them one after the other.
func _sweep(p: Player, from: float, to: float) -> void:
	var half := deg_to_rad(B2_HALF)
	var mid := p.aim.rotated(-(from + to) * 0.5 * half * float(p.facing))
	var list := p.world.enemies_in_sector(p.position, B2_LEN * p.area(), mid, (to - from) * 0.5 * half)
	for i in range(list.size() - 1, -1, -1):
		if list[i] in _swept:
			list.remove_at(i)
		else:
			_swept.append(list[i])
	var h := _water(&"basic", MULT[1], &"shot", &"fireman_2", p, KNOCK[1])
	h.dir = Vector2.ZERO                    # each away from him
	h.swing_id = _sweep_id
	if p.world.strike_list(list, h) > 0:
		_freeze(p, HOLD[1])
	if has_trait(&"wipe"):
		_wipe_fan(p, mid, (to - from) * 0.5 * half)


func _jet(p: Player) -> void:
	var far := B3_LEN * p.area()
	var r := B3_R * _wide() * p.area()
	_fx_spurt(p, far, r * 2.0, 0.30, true)
	Sfx.play(&"thrust", 0.9, 0.7)
	Sfx.play(&"swing_heavy", 0.7, 1.1)
	if not Pad.steering():
		p.knockback(-p.aim, B3_BACK)
	var h := _water(&"basic", MULT[2], &"blast", &"fireman_3", p, KNOCK[2] * (TR_FAR if has_trait(&"far") else 1.0))
	h.swing_id = p.begin_swing(h.tag)
	p.world.strike_capsule(p.position, p.position + p.aim * far, r, h)


# --- shots that meet the water --------------------------------------------------------------------------------------

## A shell that is still high up is out of reach: only its last stretch is not.
static func _can_wipe(pr: Projectile) -> bool:
	return pr.team == 1 and not pr.dead and (not pr.lob or pr.age > pr.lob_dur * 0.6)


func _wipe_fan(p: Player, dir: Vector2, half: float) -> void:
	for pr: Projectile in p.world.projectiles:
		if _can_wipe(pr) and Mx.in_sector(pr.position, p.position, B2_LEN * p.area(), dir, half, pr.radius + 4.0):
			_wipe(pr)
			p.cd_skill.refund(TR_WIPE)


func _wipe_line(p: Player, a: Vector2, b: Vector2, r: float) -> void:
	for pr: Projectile in p.world.projectiles:
		if _can_wipe(pr) and Mx.seg_dist(pr.position, a, b) <= r + pr.radius:
			_wipe(pr)


func _wipe(pr: Projectile) -> void:
	pr.dead = true
	_fx_wipe(pr.position + Vector2(0.0, -minf(pr.height, 80.0)))


# --- 물대포 --------------------------------------------------------------------------------------------------------

func _jet_runs(p: Player) -> bool:
	if not p.acting():
		return false
	var f := p.act_frac()
	match p.act.get("id", &""):
		&"fireman_jet":
			return f >= SK_ON and f < SK_OFF
		&"fireman_sub_jet":
			return f >= LEG_ON and f < LEG_OFF
	return false


## Along the line on which most of them stand, whatever the thumb was doing: it had to leave the stick for the
## button. From then on the stick turns it.
func _hold_start(p: Player) -> void:
	_ticks = 0
	_saved = 0.0
	p.vel = Vector2.ZERO
	p.aim_target = null
	p.aim = _best_line(p, SK_LEN * p.area(), SK_R * _wide() * p.area())
	p.face_dir(p.aim)
	Sfx.play(&"shield_up", 0.5, 0.8)


func _best_line(p: Player, far: float, r: float) -> Vector2:
	var best := p.aim if p.aim.length_squared() > 0.5 else Vector2(float(p.facing), 0.0)
	var most := 0.0
	for e: Enemy in p.world.enemies:
		if e.dead or not e.targetable:
			continue
		var v := e.position - p.position
		var l := v.length()
		if l < 2.0 or l - e.radius > far:
			continue
		var n := -l * 0.0008
		for o: Enemy in p.world.enemies:
			if not o.dead and o.targetable and Mx.seg_dist(o.position, p.position, p.position + v / l * far) <= r + o.radius:
				n += 3.0 if o.leads() else (2.0 if o.is_elite else 1.0)
		if n > most:
			most = n
			best = v / l
	return best


func _hold_on(p: Player) -> void:
	if has_trait(&"guard"):
		_fx_wall(p)
	_fx_hold(p, SK_LEN * p.area(), SK_R * _wide() * p.area() * 2.0)
	Sfx.play(&"dash", 0.9, 0.6)
	Sfx.play(&"swing_heavy", 0.8, 0.8)


func _hold_update(p: Player, f: float, dt: float) -> void:
	if f >= SK_OFF:
		return
	if f >= SK_ON:
		_turn_to(p, dt)
	var far := SK_LEN * p.area()
	var r := SK_R * _wide() * p.area()
	while _ticks < SK_TICKS and f >= SK_ON + (SK_OFF - SK_ON) * (float(_ticks) + 0.3) / float(SK_TICKS):
		_ticks += 1
		_hold_tick(p, &"skill", SK_MULT, far, r, _ticks == SK_TICKS)
	if f >= SK_ON:
		_wipe_line(p, p.position, p.position + p.aim * far, r)


func _hold_tick(p: Player, src: StringName, mult: float, far: float, r: float, last: bool) -> void:
	var h := _water(src, mult, &"dot", &"fireman_jet", p, SK_KNOCK * (3.0 if last else 1.0))
	h.cast_id = p.cast_id
	if p.world.strike_capsule(p.position, p.position + p.aim * far, r, h) > 0:
		Sfx.play(&"hit_light", 0.45, 0.8)
	if _ticks % 3 == 1:
		Sfx.play(&"thrust", 0.4, 0.6)
		_fx_wet(p.position + p.aim * far, 58.0)


## The stick turns the jet. With the thumb off it, it drifts after whoever is closest to its line.
func _turn_to(p: Player, dt: float) -> void:
	var want := p.aim
	var rate := SK_TURN
	if Pad.stick.length() > 0.5:
		want = Pad.stick.normalized()
	else:
		rate = SK_DRIFT
		var best := deg_to_rad(70.0)
		for e: Enemy in p.world.enemies:
			if e.dead or not e.targetable:
				continue
			var v := e.position - p.position
			var l := v.length()
			if l < 10.0 or l > SK_LEN * p.area() + e.radius:
				continue
			var off := absf(p.aim.angle_to(v))
			if off < best:
				best = off
				want = v / l
	if has_trait(&"turn"):
		rate *= TR_TURN
	var most := deg_to_rad(rate) * dt
	p.aim = p.aim.rotated(clampf(p.aim.angle_to(want), -most, most)).normalized()
	p.face_dir(p.aim)


func _hold_off(p: Player) -> void:
	if not awakened:
		return
	var r := RING_R * p.area()
	_fx_ring(p.position, r)
	Sfx.play(&"explosion_s", 0.6, 0.8)
	Sfx.play(&"swing_heavy", 0.8, 0.6)
	var h := _water(&"skill", RING_MULT, &"blast", &"fireman_ring", p, 120.0)
	h.dir = Vector2.ZERO
	h.cast_id = p.cast_id
	p.world.strike_circle(p.position, r, h)


# --- awakening -------------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	_look_awake = true
	gain(p, awake_gain, awake_heal)
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"fireman_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "clip": C_CINE, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [
			{"t": CINE_T_PLANT, "fn": _cine_plant}, {"t": CINE_T_GROW - 0.02, "fn": _cine_grow}, {"t": CINE_T_UP, "fn": _cine_up},
			{"t": CINE_T_RING, "fn": _cine_ring}, {"t": CINE_T_RING + 0.03, "fn": _cine_title},
		],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_plant(p: Player) -> void:
	Sfx.play(&"hit_heavy", 0.7, 0.9)
	G.haptic(2)
	_fx_cine_plant(p)


func _cine_grow(p: Player) -> void:
	_look_awake = true
	_grown = 0.0
	Sfx.play(&"shield_up", 1.0, 0.9)
	_fx_cine_grow(p)


func _cine_up(p: Player) -> void:
	Sfx.play(&"thrust", 1.0, 0.6)
	Sfx.play(&"swing_heavy", 1.0, 0.7)
	_fx_cine_up(p)


func _cine_ring(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	Sfx.play(&"explosion_s", 0.8, 0.7)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	_fx_cine_ring(p)
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"fireman_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.FIREMAN)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		G.fx.text(p.chest() + Vector2(0.0, -110.0), "각성: 소방대장", Pal.FIREMAN, 40, 0.8)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	G.fx.base_zoom = 1.0
	G.fx.dim(0.0)
	G.fx.letterbox(false)


# --- job-only augments -------------------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"wall", "name": "벽에 밀어붙이기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "벽에 부딪친 적이 피해 %s를 받는다" % pct(TR_WALL),
			"detail": "밀려서 화면의 위아래나 양옆 끝에 부딪친 적은 %s 대신 공격력 %s 피해를 받는다." % [pct(SLAM_MULT), pct(TR_WALL)],
		},
		{
			"id": &"turn", "name": "빠른 물대포", "group": "유", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "물대포를 두 배 빨리 돌린다",
			"detail": "원래는 1초에 %s도까지 돌고, 손을 떼면 스스로 적을 따라 %s도씩 돈다." % [str(int(SK_TURN)), str(int(SK_DRIFT))],
		},
		{
			"id": &"guard", "name": "물의 벽", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "물대포를 쏘는 %s 동안 무적" % sec((SK_OFF - SK_ON) * SK_DUR),
			"detail": "둘레로 물의 벽이 선다. 물줄기가 나오는 %s 동안은 무엇에 맞아도 다치지 않는다. 물은 스킬을 누르고 %s 뒤에 나온다." % [sec((SK_OFF - SK_ON) * SK_DUR), sec(SK_ON * SK_DUR)],
		},
		{
			"id": &"far", "name": "더 센 물줄기", "group": "공", "build": "특성", "rarity": Rarity.RARE,
			"desc": "세 번째 평타가 %s배 멀리 민다" % num(TR_FAR),
			"detail": "굵은 물줄기가 적을 화면 폭의 1/4쯤 대신 1/3쯤 밀어낸다.",
		},
		{
			"id": &"refund", "name": "부딪칠수록 빨리", "group": "공", "build": "스킬", "rarity": Rarity.RARE,
			"desc": "적이 부딪칠 때마다 스킬이 %s 찬다" % sec(TR_REFUND),
			"detail": "평타나 물대포에 밀린 적이 화면 끝이나 다른 적에 부딪치면 물대포의 쿨타임이 준다.",
		},
		{
			"id": &"soak", "name": "흠뻑 젖은 적", "group": "유", "build": "둔화", "rarity": Rarity.RARE,
			"desc": "젖은 적이 %s 동안 %s 느려진다" % [sec(TR_SOAK_T), pct(TR_SOAK)],
			"detail": "평타나 물대포에 맞으면 %s 대신 %s, %s 대신 %s 느려진다. 다시 맞으면 %s가 새로 시작된다. 정예와 보스도 같다." % [sec(WET_T), sec(TR_SOAK_T), pct(WET_SLOW), pct(TR_SOAK), sec(TR_SOAK_T)],
		},
		{
			"id": &"wipe", "name": "물로 씻어내기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "두 번째 평타가 탄을 지우고, 쿨타임 -%s" % sec(TR_WIPE),
			"detail": "넓게 뿌리는 물이 지나가는 곳, 화면 폭의 1/3쯤 안에 있는 적의 탄을 지운다. 하나 지울 때마다 물대포의 쿨타임이 %s 줄어든다." % sec(TR_WIPE),
		},
		{
			"id": &"wetdmg", "name": "젖은 적 노리기", "group": "공", "build": "강적", "rarity": Rarity.RARE,
			"desc": "젖은 적에게 주는 피해 +%s" % pct(TR_WETDMG),
			"detail": "이미 젖어 있는 적에게 평타·스킬·유산 스킬로 주는 피해다. 정예와 보스도 같다. 특성 '흠뻑 젖은 적'이 있으면 %s 동안 젖어 있다." % sec(TR_SOAK_T),
		},
	]


# --- legacies (taken as a sub job) ----------------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"wet", "kind": "trait", "name": "적시기", "desc": "평타에 맞은 적이 %s 느려진다" % pct(LEG_SLOW),
			"detail": "맞은 적은 모두 %s 동안 젖어서 느리게 걷는다. 다시 맞으면 %s가 새로 시작된다. 정예와 보스도 같다." % [sec(WET_T), sec(WET_T)],
			"apply": func(p: Player) -> void: _legacy(p, &"wet"),
		},
		{
			"id": &"spurt", "kind": "basic", "name": "물벼락", "desc": "평타 %s번마다 물을 쏜다. %s, 밀어냄" % [str(LEG_EVERY), pct(LEG_SPURT)],
			"detail": "헛친 평타도 센다. 앞으로 화면 폭의 1/3까지 물줄기를 쏴, 닿은 적을 모두 맞히고 민다.",
			"apply": func(p: Player) -> void: _legacy(p, &"spurt"),
		},
		{
			"id": &"jet", "kind": "skill", "name": "물대포", "desc": "%s 물줄기로 민다. %s, 쿨타임 %s" % [sec((LEG_OFF - LEG_ON) * LEG_DUR), pct(LEG_MULT * LEG_TICKS), sec(LEG_CD)],
			"detail": "화면 폭의 절반 남짓 닿는 물줄기가 공격력 %s 피해를 다섯 번 준다. 닿은 적의 탄은 사라지고, 맞아도 끊기지 않는다." % pct(LEG_MULT),
			"apply": func(p: Player) -> void: _legacy(p, &"jet"),
		},
	]


## Every legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the counter. The
## sub-job instance the player holds only draws.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"fireman_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"fireman_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	match which:
		&"wet":
			Enemy.STACK_STYLE[WET] = {"shape": "dot", "col": Pal.FIREMAN_B}
			p.off_owner(&"legacy_fireman_wet")
			p.on(&"basic_hit", _leg_wet, &"legacy_fireman_wet")
		&"spurt":
			_leg_n = 0
			p.off_owner(&"legacy_fireman_spurt")
			p.on(&"basic_swing", _leg_swing, &"legacy_fireman_spurt")
			p.keep_vars(&"fireman_spurt", self, [&"_leg_n"])
		&"jet":
			p.set_sub_skill("물대포", LEG_CD, _leg_cast, &"sub_fireman")


func _leg_wet(h: Hit, e: Enemy) -> void:
	if h.echo or e.dead:
		return
	e.add_stack(WET, 1, 1, WET_T)
	e.add_slow(1.0 - LEG_SLOW, WET_T)


func _leg_swing(_swing_id: int, _tag: StringName) -> void:
	_leg_n += 1
	if _leg_n < LEG_EVERY:
		return
	_leg_n = 0
	var p := G.player
	if p != null and not p.dead:
		p.world.defer(0.05, _leg_spurt.bind(p))


func _leg_spurt(p: Player) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var far := LEG_SPURT_LEN * p.area()
	var r := B1_R * 1.3 * p.area()
	_fx_spurt(p, far, r * 2.0, 0.24)
	Sfx.play(&"thrust", 0.6, 1.2)
	var h := _water(&"proc", LEG_SPURT, &"light", &"fireman_leg_spurt", p, 70.0)
	p.world.strike_capsule(p.position, p.position + p.aim * far, r, h)


## The jet on another job: his own weapon stays in the front hand, the nozzle comes out in the other one.
func _leg_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, LEG_LEN * p.area() + 30.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		var hold := {"torso": -14, "spine": -12, "twist": -6, "squash": -0.12, "rootX": -10, "head": 6, "legF": 60, "kneeF": 12, "legB": -38, "kneeB": 46, "armB": 74, "elbowB": 16}
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"torso": 12, "spine": 8, "squash": -0.10, "legF": 40, "kneeF": 42, "legB": -28, "kneeB": 26, "armB": 10, "elbowB": 70}},
			{"t": 0.12, "p": {"torso": 26, "spine": 15, "twist": 5, "squash": -0.20, "rootX": 4, "head": -11, "legF": 54, "kneeF": 74, "legB": -36, "kneeB": 38, "armB": -14, "elbowB": 96}, "e": "out_quad"},
			{"t": LEG_ON, "p": {"torso": -6, "spine": -6, "twist": -5, "squash": -0.06, "rootX": -3, "head": 2, "legF": 56, "kneeF": 18, "legB": -38, "kneeB": 36, "armB": 82, "elbowB": 4}, "e": "in_cubic"},
			{"t": 0.24, "p": hold, "e": "out_quad"},
			{"t": 0.36, "hold": true, "p": {"torso": -11, "armB": 77, "rootX": -8}, "e": "in_out_sine"},
			{"t": 0.50, "hold": true, "p": {"torso": -14, "armB": 74, "rootX": -10}, "e": "in_out_sine"},
			{"t": 0.64, "hold": true, "p": {"torso": -11, "armB": 77, "rootX": -8}, "e": "in_out_sine"},
			{"t": LEG_OFF, "hold": true, "p": {"torso": -14, "armB": 74, "rootX": -10}, "e": "in_out_sine"},
			{"t": 0.86, "p": {"torso": 10, "spine": 7, "head": -3, "legF": 46, "kneeF": 30, "legB": -34, "kneeB": 20, "armB": 44, "elbowB": 34}, "e": "in_out_quad"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"fireman_sub_jet", "kind": &"sub", "dur": LEG_DUR, "aspd": false, "clip": _leg_clip, "move": 0.0, "legs": false,
		"aim": "keep", "aim_pose": 1.0, "aim_back": 1.0, "armor": [0.0, LEG_OFF], "cancel": 0.88, "blend": 0.05,
		"on_start": _leg_start, "on_update": _leg_update, "events": [{"t": LEG_ON, "fn": _leg_on}],
		"strikes": range(LEG_TICKS).map(func(i: int) -> float: return LEG_ON + (LEG_OFF - LEG_ON) * (float(i) + 0.3) / float(LEG_TICKS)),
	}


func _leg_start(p: Player) -> void:
	_ticks = 0
	p.vel = Vector2.ZERO
	p.aim_target = null
	p.aim = _best_line(p, LEG_LEN * p.area(), SK_R * p.area())
	p.face_dir(p.aim)


func _leg_on(p: Player) -> void:
	_fx_hold(p, LEG_LEN * p.area(), SK_R * p.area() * 2.0)
	Sfx.play(&"dash", 0.8, 0.7)


func _leg_update(p: Player, f: float, dt: float) -> void:
	if f < LEG_ON or f >= LEG_OFF:
		return
	_turn_to(p, dt)
	var far := LEG_LEN * p.area()
	var r := SK_R * p.area()
	while _ticks < LEG_TICKS and f >= LEG_ON + (LEG_OFF - LEG_ON) * (float(_ticks) + 0.3) / float(LEG_TICKS):
		_ticks += 1
		_hold_tick(p, &"sub", LEG_MULT, far, r, _ticks == LEG_TICKS)
	_wipe_line(p, p.position, p.position + p.aim * far, r)


# ======== LOOK ========

func _awake() -> bool:
	return awakened or _look_awake


func _is_hero(j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and (j == p.j or j == p._dead_j)


## Where the nozzle points on this frame. The pose bends toward the aim by at most 70 degrees; the water does
## not, so the nozzle takes the rest.
func _nozzle_dir(j: Rig.Joints) -> Vector2:
	var a := j.w_f
	if _is_hero(j):
		var p := G.player
		var k := float(p.act.get("aim_pose", 0.0)) if p.acting() else 0.0
		if k > 0.0 and p.job == self:
			var full := rad_to_deg(asin(clampf(-p.aim.y, -1.0, 1.0))) * k
			a += deg_to_rad(full - clampf(full, -70.0, 70.0))
	return Vector2(sin(a), cos(a))


## The back hand on the nozzle, on the very frame that is drawn (unless the skill of a sub job has it). Given
## back in draw_front: the pose itself is not touched. `off` 0..1 = that hand lets go and is put on the hip.
func _hold(j: Rig.Joints, off: float = 0.0) -> void:
	_was_el = j.p[Rig.J_EL_B]
	_was_ha = j.p[Rig.J_HA_B]
	_was_bow = j.bow[1]
	_dir = _nozzle_dir(j)
	if _is_hero(j) and G.player.acting() and G.player.act.get("kind", &"") == &"sub":
		return                                # that hand belongs to the skill of the sub job now
	var sh := j.p[Rig.J_SH_B]
	var h := j.p[Rig.J_HA_F]
	var l := (sh.distance_to(_was_el) + _was_el.distance_to(_was_ha)) * 0.5
	var g := GRIP * j.s
	while g > 5.0 * j.s and (h - _dir * g).distance_squared_to(sh) > l * l * 4.0:
		g -= 2.0 * j.s
	var to := h - _dir * g
	var v := to - sh
	var dist := maxf(v.length(), 1.0)
	l = maxf(l, dist * 0.5)
	var al := acos(clampf(dist / (2.0 * l), -1.0, 1.0))
	var el := sh + (v / dist).rotated(al) * l
	if off > 0.0:
		var hip := j.p[Rig.J_HIP] + Vector2(-5.0, -5.0) * j.s
		var q := hip - sh
		var far := maxf(q.length(), 1.0)
		var l2 := maxf(17.0 * j.s, far * 0.5)
		el = el.lerp(sh + (q / far).rotated(acos(clampf(far / (2.0 * l2), -1.0, 1.0))) * l2, off)
		to = to.lerp(hip, off)
	j.p[Rig.J_EL_B] = el
	j.p[Rig.J_HA_B] = to
	j.bow[1] = 0.0


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	var f := win_frac(ci)
	_hold(j, smoothstep(0.13, W_UP, f) * (1.0 - smoothstep(0.76, 0.93, f)) if f > 0.0 else 0.0)
	var h := j.hand(true)
	var hero := _is_hero(j)
	var haul := smoothstep(0.0, 1.0, _haul) if hero else 0.0
	var o := open_frac(ci)
	if o >= 0.0:
		haul = 1.0 - smoothstep(0.17, 0.36, o)
	Look.hose(ci, h + _dir * Look.REAR * j.s, _dir, j.p[Rig.J_HIP] + Vector2(-3.0, -3.0) * j.s, j.p[Rig.J_SH], _slack if hero else Vector2.ZERO, haul, j.s)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var g := _growth(_is_hero(j))
	Look.nozzle(ci, j.hand(true), _dir, j.s, g)
	j.p[Rig.J_EL_B] = _was_el
	j.p[Rig.J_HA_B] = _was_ha
	j.bow[1] = _was_bow
	Look.helmet(ci, j, g)
	var f := win_frac(ci)
	if f > W_KNOCK:
		_draw_last_drop(ci, j, f)


## The last drop lets go of the mouth, falls and is a tiny crown on the floor.
func _draw_last_drop(ci: CanvasItem, j: Rig.Joints, f: float) -> void:
	if f > W_LAND + 0.12:
		return
	var from := j.hand(true) + _dir * (Look.MOUTH + 3.0) * j.s
	if f < W_LAND:
		var u := (f - W_KNOCK) / (W_LAND - W_KNOCK)
		Brush.put(ci, A_DROP, 0, 0, Vector2(from.x, lerpf(from.y, -6.0 * j.s, u * u)), Vector2.RIGHT, 13.0 * j.s * (0.7 + 0.3 * minf(1.0, u * 4.0)), Pal.FIREMAN)
	else:
		Brush.put(ci, A_DROP, 1, 0, Vector2(from.x, -9.0 * j.s), Vector2.RIGHT, 13.0 * j.s, Pal.FIREMAN)


## 0 = the plain gear, 1 = the chief's; a spring past 1 while it grows.
func _growth(hero: bool) -> float:
	if not _awake():
		return 0.0
	return Mx.ease(Mx.E.OUT_BACK, _grown) if hero and _grown < 1.0 else 1.0


## On another main job: a small nozzle hung at his back; in his free hand while its jet runs.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var p := G.player
	if _is_hero(j) and p.acting() and p.act.get("id", &"") == &"fireman_sub_jet":
		var a := p.aim * Vector2(float(p.facing), 1.0)
		Look.nozzle(ci, j.hand(false), a, 0.86 * j.s, 0.0)
		return
	var up := (j.p[Rig.J_SH] - j.p[Rig.J_HIP]).normalized()
	var c := j.p[Rig.J_HIP].lerp(j.p[Rig.J_SH], 0.12) - Vector2(-up.y, up.x) * 6.0 * j.s
	Look.nozzle(ci, c, -up.rotated(0.35), 0.5 * j.s, 0.0, 4.6)


# --- water (every G.fx call lives here) ---------------------------------------------------------------------------

const FLY := 44.0                 # px above the ground at which water that flies along it is drawn

# the drawings (tools/fx/jobs/fireman.py)
static var A_START := Brush.art(&"fireman", &"start")
static var A_STOP := Brush.art(&"fireman", &"stop")
static var A_JET := Brush.art(&"fireman", &"jet")
static var A_END := Brush.art(&"fireman", &"end")
static var A_SPURT := Brush.art(&"fireman", &"spurt")
static var A_SWEEP := Brush.art(&"fireman", &"sweep")
const WALL_R := 52.0                 # 물의 벽: how far from him it stands
static var A_SLAM := Brush.art(&"fireman", &"slam")
static var A_PART := Brush.art(&"fireman", &"part")
static var A_WAVE := Brush.art(&"fireman", &"wave")
static var A_DROPS := Brush.art(&"fireman", &"drops")
static var A_DROP := Brush.art(&"fireman", &"drop")
static var A_WET := Brush.art(&"fireman", &"wet")

static var _w := PackedVector2Array()
static var _len := PackedFloat32Array()
static var _in := PackedFloat32Array()


## The mouth of the nozzle in the world, as it is drawn on this frame.
func _mouth(p: Player) -> Vector2:
	if p.job == self:
		var d := _nozzle_dir(p.j)
		return p.to_world(p.j.hand(true) + d * (Look.MOUTH - 3.0))
	if p.acting() and p.act.get("id", &"") == &"fireman_sub_jet":
		return p.to_world(p.j.hand(false)) + p.aim * Look.MOUTH * 0.8
	return p.to_world(p.j.p[Rig.J_HIP]) + p.aim * 24.0      # from the belt: a leaning head never gets in its way


## Where a line of water `far` px long ends, seen at the height it flies in.
static func _end_of(p: Player, far: float) -> Vector2:
	return p.position + p.aim * far + Vector2(0.0, -FLY)


## His boots in the wet: it is kicked out behind them, or (`dug`) pushed up in front of them. `ahead` = px in front of him.
func _fx_feet(p: Player, ahead: float, r: float, dug: bool = false) -> void:
	var way := float(p.facing)
	G.fx.play(A_STOP if dug else A_START, p.position + Vector2(way * ahead, 1.0), Vector2(way, 0.0), r, 0.2, {"col": Pal.FIREMAN, "under": true, "flip": way < 0.0})


## One spurt. It is all there on its first drawing (whoever it reaches is hit on that very frame); then its tail leaves
## the nozzle, it breaks up and what is left of it flies on. `thick` = the big one.
func _fx_spurt(p: Player, far: float, w: float, life: float, thick: bool = false) -> void:
	var st := PackedVector2Array([_mouth(p), _end_of(p, far)])
	var aim := p.aim
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if t < 0.4 and is_instance_valid(p) and p.acting():
			st[0] = _mouth(p)
		_draw_spurt(ci, st[0], st[1], w, t, thick), life, true)
	_fx_wet(p.position + aim * far * 0.86, 40.0 if thick else 30.0)
	if thick:
		G.fx.kick(-aim, 5.0)
		_fx_feet(p, -26.0, 32.0)


static func _draw_spurt(ci: CanvasItem, from: Vector2, to: Vector2, w: float, t: float, thick: bool) -> void:
	var d := to - from
	var f := 0 if t < 0.24 else (1 if t < 0.5 else (2 if t < 0.78 else 3))
	var front := minf(1.0, 0.8 + t * 1.6)
	var gone := clampf((t - 0.24) / 0.76, 0.0, 1.0)
	Brush.line(ci, A_SPURT, f, 1 if thick else 0, from + d * 0.16 * gone, from + d * (front + 0.10 * gone), w * (2.15 if thick else 2.35), Pal.FIREMAN)


## The sweep: the stream swings round with the nozzle and the water it has left behind trails after it.
func _fx_sweep(p: Player, far: float) -> void:
	var life := 0.30
	var run := (B2_END - STRIKE[1]) * DUR[1] / maxf(p.stats.get_stat(&"aspd"), 0.2) / life
	var side := -float(p.facing)
	var base := p.aim.angle()
	var wide := _wide()
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if is_instance_valid(p):
			_draw_sweep(ci, p.position + Vector2(0.0, -FLY), _mouth(p), base, side, far, wide, t, minf(run, 0.55)), life, true)


# how long the water of the sweep flies and how long it hangs at the end of its way (shares of the drawing)
const SWEEP_FLY := 0.25
const SWEEP_HANG := 0.26


## Where water is that left the nozzle `age` ago: it flew straight on the way the mouth pointed THEN, and
## slows down toward the end of its reach. Strung together that is the bent stream of a hose that swings.
static func _sweep_at(c: Vector2, mouth: Vector2, base: float, turn: float, far: float, t: float, run: float, age: float) -> Vector2:
	var a := base - turn * cos(PI * clampf((t - age) / run, 0.0, 1.0))
	var x := age / SWEEP_FLY
	var q := 1.0 - (1.0 - x) * (1.0 - x) if x < 1.0 else 1.0 + 0.10 * (x - 1.0)
	return mouth.lerp(c + Vector2(cos(a), sin(a)) * far, q)


## The page is laid along that stream: its smooth edge outward, the torn one toward him. It bends hard in one place
## and hardly at all in another, so a rough walk along it first measures its OUTER edge: the points of the real one lie
## evenly on that (evenly in time they would leave long straight facets just where it bends).
static func _draw_sweep(ci: CanvasItem, c: Vector2, mouth: Vector2, base: float, side: float, far: float, wide: float, t: float, run: float) -> void:
	const N := 40
	const ROUGH := 14
	if Brush.away(A_SWEEP):
		return
	if _w.size() != N:
		_w.resize(N)
	if _len.size() != ROUGH:
		_len.resize(ROUGH)
	var turn := side * deg_to_rad(B2_HALF)
	var now := t + 0.14                       # on its first frame it is out of the nozzle already
	var young := maxf(0.0, now - run)
	var old := minf(now, SWEEP_FLY + SWEEP_HANG)
	if old - young < 0.02:
		return
	var a := Vector2.ZERO
	var way := Vector2.ZERO
	var all := 0.0
	for i in ROUGH:
		var b := _sweep_at(c, mouth, base, turn, far * 0.96, now, run, lerpf(old, young, float(i) / float(ROUGH - 1)))
		if i > 0:
			var d := b - a
			all += d.length() + (absf(way.angle_to(d)) * 60.0 * wide if i > 1 else 0.0)
			way = d
		_len[i] = all
		a = b
	var k := 0
	for i in N:
		var l := all * float(i) / float(N - 1)
		while k < ROUGH - 2 and _len[k + 1] < l:
			k += 1
		var u := (float(k) + clampf((l - _len[k]) / maxf(_len[k + 1] - _len[k], 0.01), 0.0, 1.0)) / float(ROUGH - 1)
		_w[i] = _sweep_at(c, mouth, base, turn, far * 0.96, now, run, lerpf(old, young, u))
	var f := 0 if t < 0.34 else (1 if t < 0.6 else (2 if t < 0.82 else 3))
	# laid by hand: where it bends tighter than it is wide, its inner edge would run backwards and tear into teeth. Water in a
	# bend is thin on the inside: there the inner edge comes in close, and it opens again slowly on both sides of it.
	var half := 43.0 * wide
	if _in.size() != N:
		_in.resize(N)
	for i in N:
		_in[i] = half
		if i > 0 and i < N - 1:
			var d0 := _w[i] - _w[i - 1]
			var d1 := _w[i + 1] - _w[i]
			var bend := d0.angle_to(d1) * side
			if bend > 0.02:
				_in[i] = minf(half, 0.42 * (d0.length() + d1.length()) * 0.5 / bend)
	for i in range(1, N):
		_in[i] = minf(_in[i], _in[i - 1] + 0.42 * _w[i].distance_to(_w[i - 1]))
	for i in range(N - 2, -1, -1):
		_in[i] = minf(_in[i], _in[i + 1] + 0.42 * _w[i].distance_to(_w[i + 1]))
	Brush._open(A_SWEEP, f, 0, Pal.FIREMAN, Brush.PLAIN)
	for i in N:
		var tg := (_w[mini(i + 1, N - 1)] - _w[maxi(i - 1, 0)]).normalized()
		var nr := Vector2(tg.y, -tg.x) * side
		Brush._to(ci, _w[i] + nr * half, _w[i] - nr * _in[i], float(i) / float(N - 1), i == 0)


## The held jet. It asks the hero on every drawing whether it still runs, so it cannot outlive him. Three drawings of the
## same water take turns, its far end lags behind the nozzle when he turns, and where it ends it bursts.
func _fx_hold(p: Player, far: float, w: float) -> void:
	var st := PackedFloat32Array([G.t, -1.0, G.t])      # when it began, when it stopped, when the end of it was last moved
	var at := PackedVector2Array([_mouth(p), _end_of(p, far), _end_of(p, far)])
	G.fx.custom(func(ci: CanvasItem, _t: float) -> void:
		if st[1] < 0.0:
			if is_instance_valid(p) and _jet_runs(p):
				at[0] = _mouth(p)
				at[1] = _end_of(p, far)
				at[2] = at[2].lerp(at[1], 1.0 - exp(-(G.t - st[2]) * 15.0))
				st[2] = G.t
			else:
				st[1] = G.t
		var back := 0.0 if st[1] < 0.0 else (G.t - st[1]) / 0.17
		if back < 1.0:
			_draw_hold(ci, at[0], at[1], at[2], w, minf(1.0, (G.t - st[0] + 0.03) / 0.10), back, G.t), 2.4, true)
	G.fx.kick(-p.aim, 6.0)
	_fx_feet(p, -30.0, 36.0)
	_fx_feet(p, 30.0, 32.0, true)


## `end` is where it is meant to go, `lag` where the far end of it still is.
static func _draw_hold(ci: CanvasItem, from: Vector2, end: Vector2, lag: Vector2, w: float, front: float, back: float, time: float) -> void:
	const N := 9
	if _w.size() != N:
		_w.resize(N)
	var d := end - from
	var n := Vector2(-d.y, d.x).normalized()
	var f := int(time * 12.0)
	if back > 0.0:
		# he has shut it: what is still in the air flies on and breaks up
		Brush.line(ci, A_SPURT, clampi(1 + int(back * 3.0), 1, 3), 1, from + d * 0.25 * back, end + d * 0.08 * back, w * 2.1, Pal.FIREMAN)
		return
	for i in N:
		var u := float(i) / float(N - 1)
		_w[i] = from + d * u * front + (lag - end) * u * u * front + n * 3.2 * u * sin(u * 5.5 - time * 27.0)
	Brush.lay(ci, A_JET, f % 3, 0, _w, w * 1.7, Pal.FIREMAN)
	Brush.put(ci, A_END, (f + 1) % 3, 0, _w[N - 1], (_w[N - 1] - _w[N - 2]).normalized(), w * (1.12 + 0.05 * sin(time * 31.0)), Pal.FIREMAN)


## Where it comes down the floor is wet: an outline, gone again in a moment.
func _fx_wet(at: Vector2, r: float) -> void:
	G.fx.play(A_WET, at, Vector2.RIGHT, r, 0.5, {"col": Pal.FIREMAN, "ground": true})


## 물의 벽: water stands round him for as long as the jet runs, half of it behind him and half before him.
func _fx_wall(p: Player) -> void:
	var sec_ := (SK_OFF - SK_ON) * SK_DUR + 0.12
	for front: bool in [false, true]:
		G.fx.custom(func(ci: CanvasItem, t: float) -> void:
			if not is_instance_valid(p) or (t * sec_ < sec_ - 0.12 and not _jet_runs(p)):
				return
			var k := minf(t * sec_ / 0.12, 1.0) * (1.0 - smoothstep(sec_ - 0.12, sec_, t * sec_))
			var a0 := 0.0 if front else PI
			for i in 2:
				Brush.arc(ci, A_WAVE, int(t * sec_ * 9.0 + float(i)) % 2, 0, p.position + Vector2(0.0, -4.0), WALL_R, a0 + PI * 0.5 * float(i), a0 + PI * 0.5 * float(i + 1), 46.0 * k, Pal.FIREMAN, 0.62), sec_, not front)


## A wall of water thrown out round `at`, along the floor.
func _fx_ring(at: Vector2, r: float, life: float = 0.34) -> void:
	_fx_wave(at, r * 0.35, r * 1.04, life)
	for i in 3:
		_fx_wet(at + Vector2(r * (0.5 + 0.08 * float(i)), 0.0).rotated(0.7 + 2.3 * float(i)) * Vector2(1.0, 0.7), 34.0 + 7.0 * float(i))
	G.fx.shake(0.3)


func _fx_wave(at: Vector2, r0: float, r1: float, life: float) -> void:
	G.fx.custom(func(ci: CanvasItem, t: float) -> void: _draw_ring(ci, at, r0, r1, t), life, true)


static func _draw_ring(ci: CanvasItem, c: Vector2, r0: float, r1: float, t: float) -> void:
	var out := r1 > r0
	var r := lerpf(r0, r1, 1.0 - pow(1.0 - minf(1.0, t / 0.85), 2.2))
	var f := (0 if t < 0.32 else (1 if t < 0.6 else (2 if t < 0.82 else 3))) if out else (3 if t < 0.4 else 2)
	var w := clampf(maxf(r0, r1) * 0.42, 40.0, 104.0) * (0.72 + 0.28 * minf(1.0, r / maxf(r1, 1.0)))
	var n := clampi(roundi(TAU * r * 0.85 / (w * 3.4)), 3, 8)           # as many lengths of it as go round
	for i in n:
		# not all of them alike: their ends do not meet at even steps
		var a0 := TAU * (float(i) + 0.12 * sin(float(i) * 2.9)) / float(n) + 0.5
		var a1 := TAU * (float(i + 1) + (0.12 * sin(float(i + 1) * 2.9) if i + 1 < n else 0.0)) / float(n) + 0.5
		Brush.arc(ci, A_WAVE, f, 0, c, r * (1.0 + 0.035 * sin(float(i) * 4.3)), a0, a1, w, Pal.FIREMAN, 0.7)


## Water breaking on a body: it parts, bends round it on both sides and does not meet again behind it.
func _fx_splash(e: Enemy, dir: Vector2, size: float) -> void:
	var d := dir.normalized()
	G.fx.play(A_PART, e.chest(), d, maxf(size * 1.5, e.radius * 1.7), 0.17, {"col": Pal.FIREMAN, "flip": e.position.x < G.player.position.x})


## Somebody is driven into a wall or into somebody else: the water bursts against it and climbs both ways.
func _fx_slam(e: Enemy, dir: Vector2, wall: bool) -> void:
	var at := e.position + dir * e.radius * 0.9 + Vector2(0.0, -e.body_h * 0.42)
	Sfx.play(&"hit_medium", 0.55, 0.8)
	G.fx.kick(dir, 3.5 if wall else 2.0)
	G.fx.play(A_SLAM, at, dir, 58.0 if wall else 42.0, 0.24, {"col": Pal.FIREMAN, "under": true, "flip": dir.x < 0.0})
	_fx_wet(e.position, 44.0 if wall else 32.0)


func _fx_wipe(at: Vector2) -> void:
	Sfx.play(&"hit_light", 0.4, 1.4)
	G.fx.play(A_DROPS, at, Vector2.RIGHT.rotated(G.rng_fx.randf() * TAU), 25.0, 0.22, {"col": Pal.FIREMAN})


## The opening: it coughs a little water up into the air.
func _fx_cough(p: Player) -> void:
	var a := _mouth(p)
	var d := _nozzle_dir(p.j) * Vector2(float(p.facing), 1.0)
	G.fx.play_line(A_SPURT, a - d * 4.0, a + d * 74.0, 44.0 if p.facing > 0 else -44.0, 0.26, {"col": Pal.FIREMAN, "hand": 0, "under": true})


func _fx_cine_begin(p: Player) -> void:
	G.fx.dim(0.6)
	G.fx.letterbox(true)
	G.fx.base_zoom = 1.25
	_fx_wave(p.position, 176.0, 78.0, 0.28)                    # what there is of it comes running to him


func _fx_cine_plant(p: Player) -> void:
	_fx_feet(p, 24.0, 40.0, true)
	_fx_feet(p, -22.0, 34.0)
	G.fx.shake(0.3)


func _fx_cine_grow(p: Player) -> void:
	var a := _mouth(p)
	var d := Vector2(float(p.facing), 0.0)
	G.fx.play_line(A_SPURT, a - d * 4.0, a + d * 96.0, 46.0 if p.facing > 0 else -46.0, 0.30, {"col": Pal.FIREMAN, "hand": 0, "under": true})
	G.fx.play(A_DROPS, p.to_world(p.j.p[Rig.J_HEAD]) + Vector2(0.0, -46.0), Vector2.UP, 22.0, 0.26, {"col": Pal.FIREMAN, "under": true})


## Both nozzles straight up: a column of water that stands, opens at its top and lets go.
func _fx_cine_up(p: Player) -> void:
	G.fx.custom(func(ci: CanvasItem, t: float) -> void:
		if not is_instance_valid(p):
			return
		var a := _mouth(p)
		var end := a + Vector2(0.0, -330.0)
		var back := clampf((t - 0.72) / 0.28, 0.0, 1.0)
		if back < 1.0:
			_draw_hold(ci, a, end, end + Vector2(9.0 * sin(G.t * 13.0), 0.0), 50.0, minf(1.0, (t + 0.08) / 0.24), back, G.t), 0.44, true)
	G.fx.kick(Vector2.DOWN, 7.0)
	_fx_feet(p, 22.0, 40.0, true)


func _fx_cine_ring(p: Player) -> void:
	G.fx.base_zoom = 1.0
	_fx_ring(p.position, 460.0, 0.5)
	_fx_feet(p, 26.0, 44.0, true)
	_fx_feet(p, -24.0, 40.0)
	G.fx.kick(Vector2.DOWN, 12.0)
	G.fx.shake(0.9)
	G.fx.flash(Pal.LIGHT, 0.4, 0.2)
	G.fx.dim(0.0)
