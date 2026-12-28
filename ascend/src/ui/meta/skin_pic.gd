class_name SkinPic
extends Control
## A skin as it is sold: ON THE HERO, seen from where it is seen best (his head, his shoes, the whole of him, him running with the trail
## behind him), cut off at the picture's edge. It stands still and is drawn once. Everything else on him is plain.

const STEPS := 60                      # a trail: he has run for this long before he is drawn (at 60 a second)
const RUN_V := 250.0                   # ... this fast [px/s]

var id: StringName = &""
var _j := Rig.Joints.new()
var _dress: SkinLook.Dress
var _trail: WalkTrail = null
var _x := 0.0
var _run := 0.0

static var _hero: Job = null           # (nobody in particular: he has no hat that would hide a face)


static func make(skin: StringName, r: Rect2) -> SkinPic:
	var p := SkinPic.new()
	p.id = skin
	p.position = r.position
	p.size = r.size
	return p


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()


func _ready() -> void:
	if _hero == null:
		_hero = JobDB.create(&"novice")
	var slot := int(Skins.row(id).get("slot", Skins.FACE))
	var only: Array[StringName] = [&"", &"", &"", &""]
	only[slot] = id
	_dress = SkinLook.Dress.new(only)
	var pose := Rig.new_pose()
	if slot != Skins.TRAIL:
		_hero.idle_pose(null, pose, 0.0)
		if slot == Skins.SHOES:                          # (hands on his back: they would hang into the picture of his feet)
			for a: int in [Rig.ARM_F, Rig.ARM_B]:
				pose[a] = 0.0
				pose[a + 1] = 150.0
		Rig.solve(pose, _j, 1.0, 0.016)
		return
	_trail = WalkTrail.new(id)
	_run = 1.0
	var dt := 1.0 / 60.0
	for i in STEPS:
		_x += RUN_V * dt
		_hero.run_pose(null, pose, _x * Player.RUN_PHASE_PER_PX)
		Rig.solve(pose, _j, 1.0, dt)
		_trail.tick(dt, Vector2(_x, 0.0), _j, 0.0, 1.0, 1.0, Vector2(RUN_V, 0.0), true)


func _process(_dt: float) -> void:
	if Brush.missed:                   # (a book of drawings was not read yet when it was drawn)
		queue_redraw()


func _draw() -> void:
	var h := size.y
	var at := Vector2(size.x * 0.5, h * 0.94)
	var s := h * 0.88 / Rig.BODY_H
	match int(Skins.row(id).get("slot", Skins.FACE)):
		Skins.FACE:
			s = h / 66.0
			at.y = h * 0.47 + 84.0 * s
		Skins.SHOES:
			s = minf(h / 43.0, size.x / 58.0)
			at = Vector2(size.x * 0.5 - 2.5 * s, h * 0.83)      # (toes point to the right: the pair stands in the middle, no tip cut off)
		Skins.TRAIL:
			s = h * 0.66 / Rig.BODY_H
			at = Vector2(size.x * 0.76, h * 0.86)
	if _trail != null:
		Rig.fine = s > 1.6
		_trail.paint(self, at - Vector2(_x, 0.0) * s, s)
	UiKit.figure(self, _hero, _j, at, s, 1.0, null, _dress, -1.0, _run)
