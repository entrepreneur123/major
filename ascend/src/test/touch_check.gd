extends Node
## Checks Touch (how each job's own blow lands): the table itself, WHICH hits it answers, and what a
## light, a medium and a heavy blow of every row really does to the freeze, the camera and the body.
##   --tool=touch_check --play --nosave --fixed --job=<any job>      prints CHECK lines and one
##   TOUCH line per row: the freeze in ms, the camera kick in px and its way, the slide in px.

const JOBS := [&"chain", &"ninja", &"pirate", &"mage", &"archer", &"knight", &"axe", &"medic", &"hacker", &"driver",
	&"batter", &"cook", &"boxer", &"fireman", &"fisher", &"carp", &"magic", &"tamer"]
const FORMS := [&"mage_fire", &"mage_ice", &"mage_bolt", &"dog"]
const COLS := ["mark", "under", "size", "plus", "stop", "kick", "knock", "squash", "way", "zoom", "shake", "sfx", "heavy", "buzz"]
const WAYS := [&"along", &"back", &"down", &"side", &"none"]

var _ok: int = 0
var _bad: int = 0
var _wait: int = 0
var _q: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ck(name: String, good: bool, got: Variant = "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print("CHECK %-44s %s%s" % [name, "ok" if good else "FAIL", "" if good else "  got " + str(got)])


func _process(_d: float) -> void:
	_wait += 1
	if _wait == 30:
		# the run starts with the novice: take the job of --job
		var d := G.world.director
		d._reset()
		d.phase = Director.Phase.IDLE
		d._apply_card(d.deck.debug_card("job:%s" % String(G.args.get("job", "chain")), G.world.player), 1)
		_table()
		_which()
		_reduced()
		for id: StringName in Touch.TABLE:
			_q.append(id)
		_q.append(&"")
	elif _wait > 30 and not _q.is_empty():
		var id: StringName = _q.pop_front()
		_blow(id)
		if _q.is_empty():
			print("CHECK_SUM touch ok=%d fail=%d" % [_ok, _bad])
			get_tree().quit()


func _table() -> void:
	var marks := {}
	for id in JOBS + FORMS:
		_ck("row " + String(id), Touch.TABLE.has(id))
	for id: StringName in Touch.TABLE:
		var r: Dictionary = Touch.TABLE[id]
		var good := true
		for c: String in COLS:
			good = good and r.has(c)
		for c: String in ["stop", "kick", "knock", "squash"]:
			good = good and float(r[c]) >= 0.4 and float(r[c]) <= 1.6
		_ck("%s: whole, 0.4 .. 1.6" % id, good, r)
		_ck("%s: way, shake" % id, r.way in WAYS and Enemy.SHAKES.has(r.shake), [r.way, r.shake])
		_ck("%s: its sounds exist" % id, Sfx.has(r.sfx) and Sfx.has(r.heavy), [r.sfx, r.heavy])
		_ck("%s: its own mark" % id, not marks.has(r.mark), marks.get(r.mark))
		marks[r.mark] = id
		_ck("%s: its mark is drawn" % id, Touch.art(r) != null and Touch.art(r).frames >= 5, r.mark)


## Only the main job's own basics and skills are answered by the table.
func _which() -> void:
	var p := G.world.player
	var mine: Dictionary = Touch.TABLE[Touch.key(p)]
	for src: StringName in [&"basic", &"skill"]:
		_ck("%s is mine" % src, Touch.of(Hit.make(src, 1.0, &"medium")) == mine)
	for src: StringName in [&"proc", &"summon", &"sub", &"dot", &"enemy"]:
		_ck("%s is plain" % src, Touch.of(Hit.make(src, 1.0, &"medium")).is_empty())
	var h := Hit.make(&"skill", 1.0, &"blast")
	h.explosion = true
	_ck("an explosion is plain", Touch.of(h).is_empty())
	_ck("the dog bites", Touch.of(Hit.make(&"summon", 1.0, &"light").with_tag(&"tamer_bite")) == Touch.TABLE[&"dog"])
	_ck("no hero: plain", Touch.key(null) == &"")
	var job := p.job
	p.job = null
	_ck("a hero without a job: plain", Touch.of(Hit.make(&"basic", 1.0, &"medium")).is_empty())
	p.job = job
	for id: StringName in [&"novice", &"nobody"]:
		Touch.force = id
		_ck("a job without a row (%s): plain" % id, Touch.of(Hit.make(&"basic", 1.0, &"medium")).is_empty())
	Touch.force = &""


## With reduced effects the kick is 0.4 of itself, nothing zooms and no body shakes long.
func _reduced() -> void:
	var w := G.world
	var was := Save.reduce_fx
	for id: StringName in [&"axe", &"driver", &"cook", &"mage_bolt"]:
		Touch.force = id
		Save.reduce_fx = false
		_one(&"heavy")
		var full := w.fx._cam.length()
		Save.reduce_fx = true
		var e := _one(&"heavy")
		_ck("reduced effects: %s kicks less" % id, w.fx._cam.length() < full * 0.6, [w.fx._cam.length(), full])
		_ck("reduced effects: %s shakes short" % id, e.jitter <= 0.05, e.jitter)
	Save.reduce_fx = was
	Touch.force = &""


## One blow of that class on a fresh body with every budget full.
func _one(feel: StringName) -> Enemy:
	var w := G.world
	var p := w.player
	w.clear_all()
	w.hitstop = 0.0
	w._stop_pool = 1.0
	w.fx._freeze_bank = 0.0
	w.fx._cam = Vector2.ZERO
	w.fx._kick_frame = -1
	w.fx._kick_rt = -9.0
	var e := w.spawn_enemy(&"grunt", p.position + Vector2(80.0, 0.0), {"instant": true, "hp": 99999.0, "stage": 1})
	e.targetable = true
	e.set_state(&"idle")
	e.radius = 20.0
	var h := Hit.make(&"basic", 1.0, feel)
	h.can_crit = false
	h.dir = Vector2.RIGHT
	h.origin = p.position
	w.hit_one(e, h)
	return e


func _blow(id: StringName) -> void:
	var w := G.world
	Touch.force = id if id != &"" else &"none"
	var out := ""
	for feel: StringName in [&"light", &"medium", &"heavy"]:
		var e := _one(feel)
		var cam := w.fx._cam
		out += " | %s %3.0f ms, kick %4.1f (%+.0f,%+.0f), slide %3.0f, squash %.2f" % [feel, w.hitstop * 1000.0, cam.length(), signf(roundf(cam.x)), signf(roundf(cam.y)),
			e.push.length_squared() / (2.0 * Actor.KNOCK_DECEL), 1.0 - e.squash.x]
	Touch.force = &""
	print("TOUCH %-10s%s" % [String(id) if id != &"" else "(plain)", out])
