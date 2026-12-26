extends Node
## Dev tool (--tool=ui_cost): what the UI's own drawing costs on the CPU, per redraw.
## Every frame it forces the open overlay screen (and its children: the job cards' figure cells) and
## the HUD to redraw, and times exactly their _draw calls: a deferred "before" mark, queue_redraw(),
## a deferred "after" mark — the message queue is first in, first out, and this node runs before the
## UI (process_priority), so nothing else lands between the marks. Works headless (the script side of
## a draw — GDScript plus the canvas commands — runs without a renderer) and in a window.
## It prints one line whenever the screen changes and at exit:
##   UI-COST augment_screen n=412 med=310us p95=520us max=1900us
## The numbers are this machine's; a mid-range phone runs GDScript roughly two to three times slower.
##   --ui-cost=kids     force and time only the screen's children (a figure on its own layer)
##   --ui-cost=watch    force nothing: count how often the screen and its children really redraw
##                      ("UI-DRAWS result_screen frames=600 page=41 kids=600")

var _what: String = ""
var _t0: int = 0
var _samples: PackedInt32Array = PackedInt32Array()
var _hud_t0: int = 0
var _hud_samples: PackedInt32Array = PackedInt32Array()
var _mode: String = ""
var _frames: int = 0
var _page_draws: int = 0
var _kid_draws: int = 0
var _hooked: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100000
	_mode = String(G.args.get("ui-cost", ""))


func _process(_delta: float) -> void:
	var ui: Ui = G.ui as Ui
	if ui == null:
		return
	var scr: Control = ui.screen
	var now := "-"
	if scr != null:
		var src: Script = scr.get_script()
		now = src.resource_path.get_file().get_basename()
	if now != _what:
		_report()
		_what = now
		_samples.clear()
		_frames = 0
		_page_draws = 0
		_kid_draws = 0
	if _mode == "watch":
		if scr != null:
			_frames += 1
			if scr != _hooked:
				_hooked = scr
				scr.draw.connect(func() -> void: _page_draws += 1)
			for c in scr.get_children():
				if c is CanvasItem and not c.has_meta(&"ui_cost"):
					c.set_meta(&"ui_cost", true)
					(c as CanvasItem).draw.connect(func() -> void: _kid_draws += 1)
					for g in c.get_children():
						if g is CanvasItem:
							(g as CanvasItem).draw.connect(func() -> void: _kid_draws += 1)
		return
	if scr != null:
		_mark_a.call_deferred()
		if _mode == "kids":
			for c in scr.get_children():
				_redraw_tree(c)
		else:
			_redraw_tree(scr)
		_mark_b.call_deferred()
	if ui.hud != null and ui.hud.visible:
		_mark_c.call_deferred()
		ui.hud.queue_redraw()
		_mark_d.call_deferred()


func _redraw_tree(n: Node) -> void:
	if n is CanvasItem and (n as CanvasItem).visible:
		(n as CanvasItem).queue_redraw()
		for c in n.get_children():
			_redraw_tree(c)


func _mark_a() -> void:
	_t0 = Time.get_ticks_usec()


func _mark_b() -> void:
	_samples.append(Time.get_ticks_usec() - _t0)


func _mark_c() -> void:
	_hud_t0 = Time.get_ticks_usec()


func _mark_d() -> void:
	_hud_samples.append(Time.get_ticks_usec() - _hud_t0)


func _report() -> void:
	if _what == "" or _what == "-":
		return
	if _mode == "watch":
		print("UI-DRAWS %s frames=%d page=%d kids=%d" % [_what, _frames, _page_draws, _kid_draws])
	elif _samples.size() >= 5:
		print("UI-COST %s%s %s" % [_what, " (children only)" if _mode == "kids" else "", _stats(_samples)])


static func _stats(src: PackedInt32Array) -> String:
	var a := src.duplicate()
	a.sort()
	var n := a.size()
	return "n=%d med=%dus p95=%dus max=%dus" % [n, a[n / 2], a[mini(n - 1, int(n * 0.95))], a[n - 1]]


func _exit_tree() -> void:
	_report()
	if _hud_samples.size() >= 5:
		print("UI-COST hud %s" % _stats(_hud_samples))
