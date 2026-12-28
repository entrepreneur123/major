extends Node
## Dev tool: what a frame costs on the CPU — every script's _process and every _draw (building the
## draw commands). The render server's own work and the GPU are NOT in it. Run it headless on a
## fixed, seeded fight so two builds play the very same frames:
##   run.sh 120 --headless -- --bot --fixed --seed=1 --invincible --stage=14 --job=ninja \
##        --tool=fig_cost --cost-from=3 --cost-len=8 --quit-after=12
## or on the 14 enemy kinds standing still:  --noui --fixed --tool=enemy_sheet,fig_cost
## Prints one line: FIGCOST frames=.. enemies avg=.. | frame ms median=.. p20=.. mean=.. | draws=..
##
## HOW. A child with the lowest process priority stamps the clock before anything else runs; a
## child with the highest one queues a deferred call, which the engine runs after the redraws that
## were queued during the frame (they are deferred calls too, queued earlier). The time between
## the two is the frame's script + draw cost. (Performance.TIME_PROCESS is no use for this: the
## engine only updates it once a second, with the slowest frame of that second.)
## `draws` counts how often a probe node's _draw ran (0 = this run does not draw at all).
## The machine is shared: compare medians of several runs.

var _from: float = 3.0
var _len: float = 8.0
var _t0: int = 0
var _ms := PackedFloat32Array()
var _en: int = 0
var _done: bool = false
var _probe: Probe


class Probe extends Node2D:
	var n: int = 0

	func _draw() -> void:
		n += 1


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
	_from = float(G.args.get("cost-from", 3.0))
	_len = float(G.args.get("cost-len", 8.0))
	_probe = Probe.new()
	add_child(_probe)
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
	_probe.queue_redraw()


func _frame_end() -> void:
	if _done or _t0 == 0:
		return
	if G.rt >= _from:
		_ms.append(float(Time.get_ticks_usec() - _t0) / 1000.0)
		if G.world != null:
			_en += G.world.enemies.size()
	if G.rt >= _from + _len and _ms.size() > 10:
		_done = true
		var s := _ms.duplicate()
		s.sort()
		var sum := 0.0
		for v in s:
			sum += v
		print("FIGCOST frames=%d enemies avg=%.1f | frame ms median=%.3f p20=%.3f mean=%.3f | draws=%d" % [
			s.size(), float(_en) / float(s.size()), s[s.size() / 2], s[s.size() / 5], sum / float(s.size()), _probe.n])
