extends Node
## Review tool (--tool=rev_rerun): does anything of one run stay behind in the next?
## In the middle of a loud fight the pause menu is opened and "다시 시작" is pressed (UI.restart), twice,
## and at the end the game goes back to the title. At every step one line is printed:
##   RERUN step=.. t=.. objects=.. nodes=.. bodies=.. shots=.. extras=.. fx_live=.. fx_pooled=..
## Runs 2 and 3 last the same time from the same start, so their two "before restart" lines must
## show the same object count if nothing is left behind. With --shots / --shot-at the frames after
## each step can be held against another build's (a drawing left over from the old run would show).
##   --rerun-at=9     real second of the first pause        --rerun-len=6   seconds each later run plays
##   --rerun-resume   press "계속" instead of "다시 시작": the same run is paused and goes on, twice

var _step: int = 0
var _next: float = 9.0
var _len: float = 6.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -500000
	_next = float(G.args.get("rerun-at", "9"))
	_len = float(G.args.get("rerun-len", "6"))
	Save.sound = false


func _process(_dt: float) -> void:
	if G.world == null or G.ui == null or G.rt < _next:
		return
	match _step:
		0, 2, 4:
			_note("before_pause_%d" % (_step / 2 + 1))
			G.ui.call("open_pause")
			_next = G.rt + 0.5
		1, 3:
			if G.args.has("rerun-resume"):
				G.ui.call("resume")        # "계속": the same run goes on (does the camera wake up again?)
				_note("resumed_%d" % ((_step + 1) / 2))
			else:
				G.ui.call("restart")
				_note("restarted_%d" % ((_step + 1) / 2))
			_next = G.rt + _len
		5:
			G.ui.call("go_title")
			_next = G.rt + 0.6
		6:
			_note("title")
			_next = 1.0e12
	_step += 1


func _note(what: String) -> void:
	var w := G.world
	var fx := w.fx
	var live := 0
	var pooled := 0
	for k: String in ["_parts", "_shapes", "_under_shapes", "_ground_shapes", "_lanes", "_texts", "_ghosts", "_corpses"]:
		var a: Variant = fx.get(k)
		if a is Array:
			live += (a as Array).size()
	for k: String in ["_part_pool", "_shape_pool", "_text_pool", "_ghost_pool", "_corpse_pool"]:
		var a: Variant = fx.get(k)
		if a is Array:
			pooled += (a as Array).size()
	print("RERUN step=%s t=%.2f objects=%d nodes=%d bodies=%d shots=%d extras=%d fx_live=%d fx_pooled=%d" % [what, G.rt,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		w.enemies.size(), w.projectiles.size(), w.extras.size(), live, pooled])
