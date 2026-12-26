extends Node
## --tool=drawn: once a second, how many frames were processed and how many of them were drawn.
## A screen that stands still should draw (almost) none: Ui._process turns the engine's
## low-processor mode on while a screen is up. Prints `DRAWN t=… processed=… drawn=… screen=…`.

var _t: float = 0.0
var _p: int = 0
var _d: int = 0


func _process(delta: float) -> void:
	_t += delta
	if _t < 1.0:
		return
	_t -= 1.0
	var p := Engine.get_process_frames()
	var d := Engine.get_frames_drawn()
	var up: bool = G.ui != null and G.ui.screen != null
	print("DRAWN t=%.1f processed=%d drawn=%d screen=%s lazy=%s" % [G.rt, p - _p, d - _d, up, OS.low_processor_usage_mode])
	_p = p
	_d = d

