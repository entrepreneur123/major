extends Node
## Dev tool: does every enemy MOVE smoothly? One after the other, alone on the real floor against a hero who walks round, never struck.
##   run.sh 90 --headless -- --play --nosave --fixed --seed=1 --stage=12 --job=chain --tool=motion_check [--mc=frog,crab] [--mc-sec=9]
## It follows three points of the drawn body (feet, head, front) against the spot it stands on and counts POPS: frames in which one of
## them changes its speed by more than POP px a frame (a landing, a blow and the turn itself are let off). `asked` = what the kind's own poses would do without Gait.
##   MOTION <kind> pops=<n> asked=<n> worst=<px> state=<where the worst was> turns=<n> walked=<px> drawn=<frames>
## Prints CHECK_SUM motion ok=.. fail=.. : a kind fails with more than a pop every 2 s, or one of more than BAD px.

const POP := 9.0
const BAD := 26.0
## A blade that comes down is meant to be faster than the eye: so many frames of it are let off for each time it does.
const CUT := {&"grunt": 5}

var _w: World
var _p: Player
var _ok := 0
var _fail := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	G.cheat_invincible = true
	_main.call_deferred()


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_w.director.phase = Director.Phase.IDLE
	_p.job.combo_len = 0
	_p.input_locked = true
	var kinds := String(G.args.get("mc", "")).split(",", false)
	if kinds.is_empty():
		for k: StringName in EnemyDB.DATA:
			if EnemyDB.exists(k):
				kinds.append(String(k))
	var sec := float(G.args.get("mc-sec", "9"))
	for k in kinds:
		await _one(StringName(k), sec)
	print("CHECK_SUM motion ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _one(kind: StringName, sec: float) -> void:
	_w.clear_all()
	_w.pools.clear()
	_p.position = Vector2(0.0, 260.0)
	await get_tree().process_frame
	_w.spawn_enemy(kind, Vector2(-60.0, -260.0), {"hp": 1.0e7})
	await get_tree().process_frame
	var e: Enemy = null
	for o in _w.enemies:
		if o.kind == kind:
			e = o
	if e == null:
		print("MOTION %s was not made" % kind)
		_fail += 1
		return
	var t0 := G.t
	var last := PackedVector2Array()        # the points one and two frames ago, as shown and as asked
	var before := PackedVector2Array()
	var pops := [0, 0]
	var worst := 0.0
	var where := ""
	var turns := 0
	var face := 0
	var walked := e.mo.px
	var drawn := 0
	var hard := -9
	var turned := -9
	var up := false
	var f := 0
	var cuts := 0
	var was := &""
	while G.t - t0 < sec and is_instance_valid(e) and not e.dead:
		var a := G.t * 0.5
		_p.position = Vector2(cos(a) * 130.0, 170.0 + sin(a) * 120.0)
		_p.vel = Vector2(-sin(a) * 65.0, cos(a) * 60.0)
		await get_tree().process_frame
		if not is_instance_valid(e) or e.dead:
			break
		f += 1
		cuts += 1 if e.state == &"slash" and was != &"slash" else 0
		was = e.state
		if absf(e.mo.face) < 0.99:
			turned = f
		if e.facing != face:
			turns += 1 if face != 0 else 0
			face = e.facing
		if (e.z > 0.5) != up:
			up = not up                      # (leaving the floor and coming down are sudden, as they should be)
			hard = f
		if e.pop_frame >= G.frame - 2 or e.just_struck() or e.state == &"spawn" or e.mo._drawn < 0.0 or not e.targetable:
			hard = f
		var now := PackedVector2Array()
		for shown in 2:
			now.append_array(_points(e, shown == 0))
		if now.size() == 6 and last.size() == 6 and before.size() == 6 and f - hard > 2:
			drawn += 1
			for w in 2:
				var big := 0.0
				for i in (3 if f - turned > 2 else 2):
					var n := i + w * 3
					big = maxf(big, (now[n] - last[n] * 2.0 + before[n]).length())
				if big > POP:
					pops[w] += 1
					if w == 0 and G.args.has("mc-why"):
						print("  POP %s %.2f big=%.0f  %s <- %s" % [e.state, e.st, big, _why(e), _then])
				if w == 0 and big > worst:
					worst = big
					where = "%s %.2f" % [e.state, e.st]
		_then = _why(e)
		before = last
		last = now
	var good: bool = pops[0] <= int(sec * 0.5) + int(CUT.get(kind, 0)) * cuts and worst <= BAD and drawn > 60
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	print("MOTION%s %s pops=%d asked=%d worst=%.0f state=%s turns=%d walked=%.0f drawn=%d" % [
		"" if good else " FAIL", kind, pops[0], pops[1], worst, where, turns, e.mo.px - walked if is_instance_valid(e) else 0.0, drawn])


var _then: String = ""


## What the body is made of just now, in one line (--mc-why).
func _why(e: Enemy) -> String:
	var m: Variant = e.get(&"_m")
	if m is Man:
		return "hip=%.0v head=%.0v hand=%.0v" % [m.j.p[Rig.J_HIP], m.hd, m.j.p[Rig.J_HA_F]]
	var s := _body(e)
	if s != null:
		return "at=%.0f,%.0f lift=%.0f face=%.2f lean=%.2f raw=%s off=%s" % [e.position.x, e.position.y, -e.draw_at.y, e.mo.face, e.mo.lean, _nums(s.raw), _nums(s.off)]
	return "-"


func _nums(a: PackedFloat32Array) -> String:
	var t := PackedStringArray()
	for v in a:
		t.append("%.2f" % v)
	return " ".join(t)


## The picture that is the body: the one that stands on the spot itself (a hammer, a drum, a tuft of dust are elsewhere).
func _body(e: Enemy) -> Gait.Slot:
	var s: Gait.Slot = null
	var best := 1.0e9
	for o in e.mo._slots:
		if o.seen == e.mo._count and o.art is Brush.Art:
			var b := (o.art as Brush.Art).at
			var tall := (b[7] - b[5]) * Kit.PIC
			var far := absf(o.raw[4]) + absf(o.raw[5]) * 0.5 + (0.0 if tall > e.body_h * 0.45 else 1000.0)
			if far < best - 0.5:
				best = far
				s = o
	return s


## Feet, head and front of the body on the screen.
func _points(e: Enemy, shown: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m: Variant = e.get(&"_m")
	if m is Man:                       # a stick man (src/enemies/man.gd): his joints, not a picture
		for v: Vector2 in [m.j.p[Rig.J_HIP], m.hd, m.j.p[Rig.J_HA_F]]:
			out.append(e.draw_at + Vector2(v.x * e.face_w(), v.y) * e.draw_scale)
		return out
	var s := _body(e)
	if s == null:
		return out
	var r := s.raw
	var q := PackedFloat32Array(r)
	var lean := 0.0
	var face := float(e.facing)
	if shown:
		face = e.mo.face
		lean = e.mo.lean * signf(face)
		for i in 6:
			q[i] += s.off[i]
	var h := e.body_h
	for v: Vector2 in [Vector2.ZERO, Vector2(0.0, -h), Vector2(e.radius, -h * 0.5)]:
		var x := Vector2(v.x * q[0] - (q[2] + lean) * v.y * q[1], v.y * q[1]).rotated(q[3]) + Vector2(q[4], q[5])
		out.append(e.draw_at + Vector2(x.x * face, x.y) * e.draw_scale)
	return out
