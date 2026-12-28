extends Node
## Dev tool: the WORST CASES of a job's frame cost, staged inside a real round so the numbers repeat.
## Written for the 마법사's forms (a lightning storm over forty bodies, a block of ice that shatters
## in a chain); `skill` and `basic` work for every job, so another job can be measured beside him.
##   run.sh 120 --gfx -- --bot --idle --invincible --fixed --seed=1 --stage=14 --job=mage --form=bolt \
##        --tool=mage_worst [--worst=skill|basic|shatter] [--worst-n=40] [--worst-at=3] [--worst-len=3.2]
##   skill    `n` tough bodies are put round the hero and the skill button is pressed
##   basic    the same bodies, nothing pressed: the auto attack alone (jumps, bursts, frost)
##   shatter  (ice) `n` frozen bodies with almost no health in one tight block; one of them is killed
##   --worst-log   one line per hit the hero lands, to check a form's rules by its numbers:
##       MWHIT t=.. tag=.. src=.. mult=.. amount=.. crit=.. body=.. chill=.. frozen=.. slow=..
##       (chill / frozen / slow = the body's state right after the hit)
## Headless runs draw nothing: use --gfx for a number that includes the drawing.
## Prints one line when its window is over:
##   MAGEWORST what=.. job=.. n=.. frames=.. enemies=.. | frame ms median=.. p95=.. max=.. mean=..
##       | fx_draw ms mean=.. max=.. | shapes peak=.. | objects before=.. after=..
## (frame ms = every script's _process and every _draw of the frame, measured as test/fig_cost.gd does.)

var _what: String = "skill"
var _n: int = 40
var _at: float = 3.0
var _len: float = 3.2
var _stage: int = 0                 # 0 wait, 1 bodies in, 2 measuring, 3 done
var _t_go: float = 0.0
var _t0: int = 0
var _ms := PackedFloat32Array()
var _en: int = 0
var _peak: int = 0
var _fx_sum: int = 0
var _fx_max: int = 0
var _obj0: float = 0.0
var _bodies: Array[Enemy] = []
var _press_f: int = -1
var _log: bool = false
var _hooked: bool = false


class Head extends Node:
	var host: Node

	func _process(_dt: float) -> void:
		host.set("_t0", Time.get_ticks_usec())


class Tail extends Node:
	var host: Node

	func _process(_dt: float) -> void:
		# twice: what he stands on is asked for in the middle of drawing (Player.Stand) and is drawn after the first call
		(func() -> void: host.call_deferred(&"_frame_end")).call_deferred()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_what = String(G.args.get("worst", "skill"))
	_n = int(G.args.get("worst-n", "40"))
	_at = float(G.args.get("worst-at", "3"))
	_len = float(G.args.get("worst-len", "3.2"))
	_log = G.args.has("worst-log")
	Fx.perf_on = true
	var h := Head.new()
	h.host = self
	h.process_priority = -100000
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(h)
	var t := Tail.new()
	t.host = self
	t.process_priority = 100000
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(t)


func _process(_dt: float) -> void:
	var w := G.world
	if w == null or w.player == null or _stage >= 3:
		return
	var p := w.player
	if _log and not _hooked:
		_hooked = true
		p.on(&"hit", _on_hit, &"mage_worst")
	if _stage == 0 and G.rt >= _at and not w.paused:
		_stage = 1
		_t_go = G.rt + 0.9                       # the bodies need their moment to come up out of the floor
		_spawn(w, p)
	elif _stage == 1 and G.rt >= _t_go:
		_stage = 2
		_obj0 = Performance.get_monitor(Performance.OBJECT_COUNT)
		Fx.perf_usec = 0
		_go(w, p)
	if _press_f >= 0 and G.frame >= _press_f + 8:
		_press_f = -1
		Pad.release(&"skill")


func _spawn(w: World, p: Player) -> void:
	var st := maxi(w.stage, 1)
	if _what == "shatter":
		# one tight block ahead of him: every body within a shatter's reach of its neighbours
		var cols := 8
		for i in _n:
			var at := p.position + Vector2(-161.0 + 46.0 * float(i % cols), -330.0 + 44.0 * float(i / cols))
			var e := w.spawn_enemy(&"slime", at, {"stage": st, "hp_mul": 0.02})
			if e != null:
				_bodies.append(e)
		return
	for i in _n:
		var a := TAU * float(i) / float(_n)
		var r := 190.0 + 70.0 * float(i % 3)
		var e := w.spawn_enemy(&"grunt", p.position + Vector2(cos(a), sin(a) * 0.8) * r, {"stage": st, "hp_mul": 40.0})
		if e != null:
			_bodies.append(e)


func _go(w: World, p: Player) -> void:
	match _what:
		"skill":
			p.cd_skill.reset()
			Pad.press(&"skill")
			_press_f = G.frame
		"shatter":
			var form: Object = p.job.get(&"_form")
			if form == null or not form.has_method(&"freeze"):
				print("MAGEWORST shatter needs --job=mage --form=ice")
				_stage = 3
				return
			for e in _bodies:
				if is_instance_valid(e) and not e.dead:
					form.call(&"freeze", e, 6.0)
			for e in _bodies:
				if is_instance_valid(e) and not e.dead:
					var h := Hit.make(&"proc", 60.0, &"proc")
					h.origin = p.position
					w.hit_one(e, h)
					break


func _on_hit(h: Hit, e: Enemy) -> void:
	if _stage < 2:
		return
	var frozen := e.stun_t > 0.0 and G.t < float(e.get_meta(&"mage_frozen", 0.0))
	print("MWHIT t=%.3f tag=%s src=%s mult=%.3f amount=%.2f crit=%d body=%d chill=%d frozen=%d slow=%.2f" % [
		G.t, h.tag, h.src, h.mult, h.amount, int(h.crit), e.seed_id % 100000, e.stack_n(&"mage_chill"), int(frozen), e.speed_mul()])


func _frame_end() -> void:
	if _stage != 2 or _t0 == 0:
		return
	_ms.append(float(Time.get_ticks_usec() - _t0) / 1000.0)
	var w := G.world
	_en += w.enemies.size()
	var shapes: Array = w.fx.get(&"_shapes")
	_peak = maxi(_peak, shapes.size())
	_fx_sum += Fx.perf_usec
	_fx_max = maxi(_fx_max, Fx.perf_usec)
	Fx.perf_usec = 0
	if G.rt < _t_go + _len or _ms.size() < 10:
		return
	_stage = 3
	var s := _ms.duplicate()
	s.sort()
	var sum := 0.0
	for v in s:
		sum += v
	var k := s.size()
	print("MAGEWORST what=%s job=%s form=%s n=%d frames=%d enemies=%.1f | frame ms median=%.3f p95=%.3f max=%.3f mean=%.3f | fx_draw ms mean=%.3f max=%.3f | shapes peak=%d | objects before=%d after=%d" % [
		_what, w.player.job.id, w.player.job.awaken_form, _n, k, float(_en) / float(k), s[k / 2], s[mini(k - 1, int(float(k) * 0.95))], s[k - 1], sum / float(k),
		float(_fx_sum) / 1000.0 / float(k), float(_fx_max) / 1000.0, _peak, int(_obj0), int(Performance.get_monitor(Performance.OBJECT_COUNT))])
