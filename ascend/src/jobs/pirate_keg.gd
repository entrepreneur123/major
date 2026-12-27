extends Node2D
## 화약통 — the pirate's keg while it exists in the world: it sits at the kicker's foot, flies in an
## arc, lands and waits. It only carries position and timing; the job (pirate.gd) decides what the
## landing and the explosion do. Added with world.add_extra(); the world ticks and frees it.
##
##   keg.lob(to, dur, apex)     start the arc (travel is NOT scaled by the area stat)
##   keg.fuse = 0.4             seconds after landing until on_boom fires (< 0 = wait for the job)
##   keg.on_land / keg.on_boom  func(at: Vector2)
##   keg.dead = true            remove it (the job does this when it detonates the keg itself)

static var A_KEG := Brush.art(&"pirate", &"keg")
static var A_SPARK := Brush.art(&"pirate", &"spark")

const REST_LIMIT := 1.5              # a landed keg nobody detonated fizzles out after this long

var dead: bool = false
var height: float = 0.0              # px above the ground point
var start_h: float = 0.0             # height it leaves from (a hand-thrown keg starts at the hand)
var spin: float = 0.0                # radians, while flying: once round on the way, so it comes down on its feet
var fuse: float = -1.0
var fuse_total: float = 0.0
var flying: bool = false
var landed: bool = false
var age: float = 0.0
var big: bool = false                # awakened: a bigger one
var kind: int = 0                    # what it is this time: see COAT
var on_land: Callable = Callable()
var on_boom: Callable = Callable()

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _dur: float = 0.36
var _apex: float = 90.0
var _t: float = 0.0
var _rest: float = 0.0
var _turn: float = 1.0               # which way round it goes
static var _last: int = -1           # what was thrown before this one


## Every throw is something else than the one before it (looks only, so not from the dice of the fight); the first one is the keg.
func _init() -> void:
	_last = 0 if _last < 0 else (_last + 1 + absi(hash(get_instance_id())) % (COAT.size() - 1)) % COAT.size()
	kind = _last


func lob(to: Vector2, dur: float, apex: float) -> void:
	_from = position
	_to = to
	_dur = maxf(dur, 0.05)
	_apex = apex
	_t = 0.0
	flying = true
	landed = false
	height = start_h
	fuse_total = fuse
	_turn = -1.0 if to.x < position.x else 1.0


func tick(dt: float) -> void:
	age += dt
	if flying:
		_t += dt
		var u := clampf(_t / _dur, 0.0, 1.0)
		position = _from.lerp(_to, u)
		height = start_h * (1.0 - u) + 4.0 * _apex * u * (1.0 - u)
		spin = TAU * u * _turn
		if u >= 1.0:
			flying = false
			landed = true
			height = 0.0
			spin = 0.0
			if on_land.is_valid():
				on_land.call(position)
	elif landed:
		_rest += dt
		if fuse >= 0.0:
			fuse -= dt
			if fuse <= 0.0:
				dead = true
				if on_boom.is_valid():
					on_boom.call(position)
		elif _rest >= REST_LIMIT:
			dead = true
	queue_redraw()


# ======== LOOK ========
# Four things full of powder (the pirate's book, "keg"): the keg, the treasure chest, the keg with a skull on it, the big cannonball.
# Every one has seven drawings: four of it tumbling, one of it coming down flat, two of it standing while its fuse hisses.

const COAT: Array[Color] = [Pal.FISHER_B, Pal.PIRATE_B, Pal.MAGIC_B, Pal.KNIGHT]
const FOOT: Array[float] = [14.8, 12.2, 14.8, 14.6]         # px from its middle down to the ground it stands on
const TUMBLE: Array[int] = [0, 1, 2, 3, 2, 1]                 # once round on its way: over, and back up in time for the ground
const SQUASH := 4
const SQUASHED := 0.22               # how flat that drawing is by itself
const STAND := 5
const ROLL := 9.0                    # px it settles over when it has landed
# where its cord ends in each drawing, px from its middle (TIP of tools/fx/jobs/_kegs.py): there it burns
const TIP := [
	[Vector2(3.5, -21.0), Vector2(5.0, -18.0), Vector2(6.5, -7.5), Vector2(4.5, 20.5), Vector2(6.5, -16.0), Vector2(3.25, -21.5), Vector2(5.75, -20.0)],
	[Vector2(3.5, -18.0), Vector2(5.0, -16.5), Vector2(6.5, -8.5), Vector2(4.5, 18.0), Vector2(7.0, -13.0), Vector2(3.25, -18.5), Vector2(5.75, -17.0)],
	[Vector2(3.5, -21.0), Vector2(5.0, -18.0), Vector2(6.5, -7.5), Vector2(4.5, 20.5), Vector2(6.5, -16.0), Vector2(3.25, -21.5), Vector2(5.75, -20.0)],
	[Vector2(4.5, -21.0), Vector2(6.5, -16.5), Vector2(7.0, -8.5), Vector2(5.5, 20.5), Vector2(6.5, -16.5), Vector2(4.25, -21.5), Vector2(6.75, -19.75)]]


func _draw() -> void:
	var s := 1.32 if big else 1.0
	var sh := clampf(1.0 - height / 200.0, 0.4, 1.0) * s
	Ink.ellipse(self, Vector2.ZERO, 14.0 * sh, 5.0 * sh, Pal.COURT_MID)
	# the fuse: it blinks faster as it runs down, and the thing swells and shivers just before it goes
	var rate := 14.0
	var late := 0.0
	if fuse_total > 0.0 and landed:
		late = 1.0 - clampf(fuse / fuse_total, 0.0, 1.0)
		rate = lerpf(14.0, 30.0, late)
	var f := STAND + int(age * rate) % 2
	var ang := spin
	var flat := 0.0                    # how much wider than high
	if flying:
		f = TUMBLE[int(absf(spin) / TAU * 6.0) % 6]
	elif landed:
		# down it comes, flat; up again a little too far; and then it rocks until it stands
		flat = exp(-_rest * 10.0) * cos(_rest * 20.0) * 0.34
		if flat > 0.15:
			f = SQUASH
			flat -= SQUASHED
		ang = exp(-_rest * 9.0) * sin(_rest * 26.0) * 0.17 * _turn
		s *= 1.0 + 0.09 * late * late
	var wide := s * (1.0 + flat)
	var high := s * (1.0 - flat)
	var mid := Vector2(ang * ROLL * s if landed else 0.0, -height - FOOT[kind] * high)
	if landed:
		mid.x += sin(age * 95.0) * 0.8 * late
	var ax := Vector2(cos(ang) * wide, sin(ang) * wide)
	var ay := Vector2(-sin(ang) * high, cos(ang) * high)
	Brush.stamp(self, A_KEG, f, kind, mid, ax, ay, COAT[kind])
	# the flame does not turn with it: it burns upwards, and in the air it is blown back
	var tip: Vector2 = TIP[kind][f]
	Brush.put(self, A_SPARK, int(age * rate) % 3, 0, mid + ax * tip.x + ay * tip.y, Vector2.from_angle(-0.7 * _turn if flying else 0.0), 12.0 * (1.2 if big else 1.0), Pal.PIRATE)


## The look has no glow (nothing soft, nothing see-through): the fuse spark is drawn above. The hook stays so callers keep working.
func draw_glow(_ci: CanvasItem) -> void:
	pass
