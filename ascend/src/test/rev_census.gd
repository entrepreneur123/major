extends Node
## Review tool (--tool=rev_census): how many bodies are on the field, per round, per world step.
## Prints  CENSUS {json}  at exit: per round the share of steps with >= 10 bodies, the mean and the max.
var _rows: Dictionary = {}

func _process(_dt: float) -> void:
	var w := G.world
	if w == null or w.director == null or w.paused:
		return
	if w.director.phase != Director.Phase.FIGHT:
		return
	var st: int = w.director.stage
	if not _rows.has(st):
		_rows[st] = [0, 0, 0, 0]     # steps, sum, max, steps with >= 10
	var r: Array = _rows[st]
	var n := w.enemies.size()
	r[0] += 1
	r[1] += n
	r[2] = maxi(r[2], n)
	if n >= 10:
		r[3] += 1

func _exit_tree() -> void:
	var out: Dictionary = {}
	for st: int in _rows:
		var r: Array = _rows[st]
		out[st] = {"steps": r[0], "mean": snappedf(float(r[1]) / maxf(float(r[0]), 1.0), 0.01), "max": r[2], "share10": snappedf(float(r[3]) / maxf(float(r[0]), 1.0), 0.001)}
	print("CENSUS ", JSON.stringify(out))
