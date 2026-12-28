class_name HomeHero
extends Control
## The hero as he stands in his land on the home screen: large, in the hat and with the weapon of the job that is chosen, in his
## skins. He breathes and has his habits (Job.idle_pose), takes his place when he comes (Job.open_clip) and now and then makes the
## gesture he makes when a stage is won (Job.win_clip).
## A layer of its own: only it is drawn again when he moves. While scripts are read he rests (Ui.reading): a figure that jerks would
## show every one of them.
##
## HOW OFTEN. Every picture of him is one of the whole screen, for as long as the phone lies there with this page on it. So he is drawn
## as often as he is looked at: 30 times a second (Ui._process) while there was a finger on the page a moment ago and whenever he makes a
## gesture; once he is left alone and only breathes, STEP seconds pass between two pictures (절전: from the start, and then STEP_SAVER);
## not at all when something lies over the page.
##
## The gestures are the game's own, without what they do to a fight: no player is there, so their "events" (sounds, dust, a card
## thrown) and "on_start" are left out. An opening that is nothing without them is not made here (NO_OPEN).

const FIRST := 1.2                   # seconds until he takes his place: by then the page reads what it still has to (Ui: 0.9), ...
const READY := 0.3                   # ... and he does so when that is done, not in the middle of it
const EVERY := Vector2(6.5, 10.5)    # ... and between two gestures
const INTO := 0.12                   # from what he was doing into the gesture and out of it
const STEP := 1.0 / 15.0             # s between two pictures of him when he only breathes and nobody has touched the page for a while ...
const STEP_SAVER := 1.0 / 10.0       # ... in 절전
const ALONE := 6.0                   # s after the last touch: "a while"
const HALO := 5.0                    # the white edge that keeps him off the place he stands in, px at scale 1
const NO_OPEN: Array[StringName] = [&"chain"]     # (his weight goes round his head by itself then, and only a real player has one that does)

const DAB := 17                      # points of his shadow
const SHADE := Color(0.07, 0.07, 0.09, 0.13)

var job: Job = null
var feet := Vector2.ZERO
var s := 3.0
var act: Dictionary = {}
var covered := false                 # a sheet of the page he stands on lies over him

var _j := Rig.Joints.new()
var _pose := Rig.new_pose()
var _from := Rig.new_pose()
var _to := Rig.new_pose()
var _t := 0.0
var _act_t := 0.0
var _blend := INTO                   # how far he is into (or out of) a gesture
var _next := FIRST
var _opened := false
var _due := 0.0                      # s since his last picture
var _rng := RandomNumberGenerator.new()
var _dab := PackedVector2Array()
var _dab_w := PackedFloat32Array()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = Ink.mat()
	_dab.resize(DAB)
	_dab_w.resize(DAB)


## `id` as the one who stands here.
func wear(id: StringName) -> void:
	if job != null and job.id == id:
		return
	job = JobDB.create(id)
	act = {}
	_blend = INTO
	_next = _t + FIRST
	_opened = false
	step(0.0)
	queue_redraw()


func put(at: Vector2, large: float) -> void:
	if at != feet or large != s:
		feet = at
		s = large
		queue_redraw()


## Whether `p` is on him (a tap).
func has(p: Vector2) -> bool:
	return Rect2(feet.x - 62.0 * s, feet.y - 128.0 * s, 124.0 * s, 140.0 * s).has_point(p)


func gesture(a: Dictionary) -> void:
	if a.is_empty():
		return
	act = a
	_act_t = 0.0
	_blend = 0.0
	Rig.copy(_from, _pose)


func _process(delta: float) -> void:
	if job == null:
		return
	if covered or (get_parent() as UiScreen).over != null or G.ui.reading():
		if act.is_empty():
			_next = maxf(_next, _t + READY)
		return
	_due += delta
	if _due < _wait() - 0.01:            # (a frame comes a little early or late)
		return
	step(_due)
	_due = 0.0
	queue_redraw()


## How long the picture of him that is on the screen will do.
func _wait() -> float:
	if not act.is_empty() or _blend < INTO:
		return 0.0
	var alone: bool = G.ui.untouched() > ALONE
	if Save.saver:
		return STEP_SAVER if alone else STEP
	return STEP if alone else 0.0


func step(dt: float) -> void:
	_t += dt
	if act.is_empty() and _t >= _next:
		gesture(job.win_clip() if job.id in NO_OPEN or (_opened and _rng.randf() < 0.7) else job.open_clip())
		_opened = true
		_next = _t + _rng.randf_range(EVERY.x, EVERY.y)
	if act.is_empty():
		job.idle_pose(null, _to, _t)
	else:
		_act_t += dt
		var f := _act_t / float(act.dur)
		if f >= 1.0:
			act = {}
			_blend = 0.0
			Rig.copy(_from, _pose)
			job.idle_pose(null, _to, _t)
		else:
			pose_at(act, f, _to)
	if _blend < INTO:
		_blend = minf(INTO, _blend + dt)
		var u := smoothstep(0.0, 1.0, _blend / INTO)
		for i in _from.size():               # (an angle takes the short way)
			while _from[i] - _to[i] > 180.0:
				_from[i] -= 360.0
			while _from[i] - _to[i] < -180.0:
				_from[i] += 360.0
		Rig.blend(_pose, _from, _to, u)
	else:
		Rig.copy(_pose, _to)
	Rig.solve(_pose, _j, 1.0, dt)


## The gesture `a` at `f` 0 .. 1. His feet stay where they are while his hips go (what Player._plant_feet does over time).
static func pose_at(a: Dictionary, f: float, out: PackedFloat32Array) -> void:
	Rig.sample(a.clip, f, out)
	if out[Rig.AIR] < 0.5 and out[Rig.ROT] == 0.0:
		var dx := out[Rig.ROOT_X]
		out[Rig.ROOT_X] = 0.0
		Rig.plant(out, out, dx, 0.0)


func _draw() -> void:
	if job == null:
		return
	paint(self, feet, s, _t)


func paint(ci: CanvasItem, at: Vector2, k: float, time: float) -> void:
	var f := clampf(_act_t / float(act.dur), 0.0, 1.0) if not act.is_empty() else -1.0
	var opening: bool = act.get("beat", &"") == &"open"
	job.open_shown = f if opening else -1.0
	job.win_shown = -1.0 if opening else f
	# his shadow: one flat dab of the brush, a little away from the light
	for i in DAB:
		var u := float(i) / float(DAB - 1)
		var thick := sqrt(sin(lerpf(0.06, PI - 0.03, pow(u, 0.86))))
		_dab[i] = at + Vector2(lerpf(-40.0, 54.0, u), 2.0 - 3.0 * u * u) * k
		_dab_w[i] = 13.0 * thick * k
	Ink.pressed(ci, _dab, _dab_w, SHADE)
	ci.draw_set_transform(at, 0.0, Vector2(k, k))
	Rig.draw_flat(ci, _j, Pal.LIGHT, Rig.LW + HALO)
	ci.draw_set_transform(Vector2.ZERO)
	UiKit.figure(ci, job, _j, at, k, 1.0, null, null, time)
	job.open_shown = -1.0
	job.win_shown = -1.0
