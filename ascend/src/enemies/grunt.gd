extends Enemy
## 졸개 — hollow-headed stick figure with a short blade. The REFERENCE for a rigged enemy.
## Loop: approach to 60 px → windup (front fan) → slash → recover. Circles the player while it
## waits for an attack token.

## ONE-SCREEN COURT: in a formation it holds its post (Enemy base), marches in on its own legs
## (on_march) and, once released, closes in; the ones without an attack token keep a ring just
## outside sword reach, so a rank of them wraps round the hero instead of queueing behind each other.
const REACH := 74.0
const HALF_DEG := 55.0
const WINDUP := 0.55
const RECOVER := 0.8
const BLADE := 30.0
const WAIT_RING := 128.0         # circles the hero at this distance while it waits its turn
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
			elif d <= 76.0 and want_token():
				_aim = to_player().normalized() if d > 2.0 else Vector2(facing, 0)
				face_player()
				warn_sector(position, REACH, _aim, HALF_DEG, WINDUP, dmg, {"then": _slashed})
				set_state(&"windup")
			else:
				if want_token():
					walk_to(world.player.position, dt)
				else:
					circle_player(WAIT_RING + float(seed_id % 5) * 9.0, dt)
				_run_phase += move_speed() * dt * 0.03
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


func draw_body() -> void:
	var c := tint()
	Rig.draw(self, j, c, Ink.PAPER, 2.0, Ink.PAPER)
	Rig.draw_blade(self, j, BLADE, 5.0, c, true, 4.0, 1.5)
