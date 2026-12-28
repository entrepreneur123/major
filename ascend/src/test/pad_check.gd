extends Node
## Checks the thumbs (src/ui/touch_pad.gd) with touch events as the phone sends them: who steers when two fingers are down.
##   --tool=pad_check --play --nosave --stage=5 --job=chain --autopick=0.4      prints CHECK lines and CHECK_SUM

const S := Vector2(120, 700)       # where the steering thumb comes down
const C := Vector2(560, 640)       # ... and where another finger lies on the bare floor
var _ok := 0
var _bad := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_tree().root.get_final_transform() * p
	e.pressed = down
	Input.parse_input_event(e)
	await _f(2)


func _slide(i: int, from: Vector2, to: Vector2) -> void:
	for k in 8:
		var e := InputEventScreenDrag.new()
		e.index = i
		e.position = get_tree().root.get_final_transform() * from.lerp(to, float(k + 1) / 8.0)
		Input.parse_input_event(e)
		await _f(1)
	await _f(1)


## As a palm does it: a little at a time.
func _creep(i: int, from: Vector2, to: Vector2, sec: float) -> void:
	var t0 := G.rt
	var k := 0.0
	while k < 1.0:
		await _f(1)
		k = minf((G.rt - t0) / sec, 1.0)
		var e := InputEventScreenDrag.new()
		e.index = i
		e.position = get_tree().root.get_final_transform() * from.lerp(to, k)
		Input.parse_input_event(e)
	await _f(1)


## `who` steers (-1: nobody) and the hero is told to go `way` (ZERO: to stand).
func _is(name: String, who: int, way: Vector2) -> void:
	var v: Vector2 = G.ui.pad._vec
	_say(name, G.ui.pad._stick_id == who and (v == Vector2.ZERO if way == Vector2.ZERO else v.length() > 0.4 and v.normalized().dot(way) > 0.95),
			"finger %d, %s" % [G.ui.pad._stick_id, v])


func _say(name: String, good: bool, info: String) -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print("CHECK %-70s %s" % [name, "ok" if good else "FAIL  " + info])


func _main() -> void:
	while G.dir == null or G.player == null or G.player.job == null or not G.ui.playing():
		await _f(1)
	await _f(30)
	G.cheat_invincible = true
	var c: Vector2 = G.ui.pad.button_rect(&"skill").get_center()
	await _touch(0, S, true)
	_is("a thumb laid down does not move him", 0, Vector2.ZERO)
	await _slide(0, S, S + Vector2(60, 0))
	_is("dragged to the right he goes right", 0, Vector2.RIGHT)
	await _touch(1, c, true)
	await _slide(1, c, c + Vector2(0, -48))
	_is("a skill thumb that slides takes nothing from it", 0, Vector2.RIGHT)
	await _touch(0, S + Vector2(60, 0), false)
	_is("lifted, he stands", -1, Vector2.ZERO)
	await _slide(1, c + Vector2(0, -48), c + Vector2(2, -46))
	_is("a tremble of the skill thumb does not send him off", -1, Vector2.ZERO)
	await _touch(0, S, true)
	await _slide(0, S, S + Vector2(-60, 0))
	_is("set down anew, the first thumb steers again", 0, Vector2.LEFT)
	await _touch(0, S, false)
	await _slide(1, c + Vector2(2, -46), c + Vector2(2, 10))
	_is("alone, the skill thumb steers once it is really dragged", 1, Vector2.DOWN)
	await _touch(1, c, false)
	_is("all lifted, he stands", -1, Vector2.ZERO)
	await _touch(0, S, true)
	await _slide(0, S, S + Vector2(60, 0))
	await _touch(1, C, true)
	await _slide(1, C, C + Vector2(0, -40))
	_is("a second thumb that slides on the floor takes nothing either", 0, Vector2.RIGHT)
	var mid: Vector2 = G.ui.pad._origin        # (the middle of the stick comes along with a thumb that goes far)
	await _slide(0, S + Vector2(60, 0), mid)
	_is("back in the middle he stands", 0, Vector2.ZERO)
	await _slide(1, C + Vector2(0, -40), C + Vector2(2, -38))
	await _slide(0, mid, mid + Vector2(-60, 0))
	_is("... nor when the first one turns round", 0, Vector2.LEFT)
	var rest: Vector2 = G.ui.pad._origin
	await _slide(0, mid + Vector2(-60, 0), rest)
	await _slide(1, C + Vector2(2, -38), C + Vector2(62, -38))
	_is("while the first rests, whoever is dragged steers", 1, Vector2.RIGHT)
	await _touch(0, S, false)
	await _touch(1, C, false)
	_is("... and all are gone again", -1, Vector2.ZERO)
	await _touch(0, c, true)
	await _slide(0, c, c + Vector2(10, 0))
	_is("a thumb that rolls a little on the button does not steer", -1, Vector2.ZERO)
	_say("... it holds the button down", Pad.down(&"skill"), "")
	await _slide(0, c + Vector2(10, 0), c + Vector2(70, 0))
	_is("a swipe that begins on the button steers", 0, Vector2.RIGHT)
	_say("... and lets go of the button", not Pad.down(&"skill"), "")
	await _touch(1, C, true)
	await _slide(1, C, C + Vector2(8, 4))
	_is("a palm that comes down and trembles does not take it", 0, Vector2.RIGHT)
	await _slide(1, C + Vector2(8, 4), C + Vector2(-22, 20))
	_is("... nor when it settles with a jerk", 0, Vector2.RIGHT)
	await _creep(1, C + Vector2(-22, 20), C + Vector2(8, 64), 1.0)
	_is("... nor when it creeps a long way", 0, Vector2.RIGHT)
	await _touch(1, C, false)
	_is("... nor when it leaves", 0, Vector2.RIGHT)
	await _touch(0, c, false)
	_is("... and ends with it", -1, Vector2.ZERO)
	await _touch(0, S, true)
	await _touch(1, c, true)
	await _slide(1, c, c + Vector2(0, -40))
	_is("a thumb that stands still keeps standing when the skill thumb slides", 0, Vector2.ZERO)
	await _touch(0, S, false)
	await _slide(1, c + Vector2(0, -40), c + Vector2(4, -36))
	_is("... also when it is lifted", -1, Vector2.ZERO)
	await _touch(1, c, false)
	print("CHECK_SUM pad ok=%d fail=%d" % [_ok, _bad])
	get_tree().quit()
