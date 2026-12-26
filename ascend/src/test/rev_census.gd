extends Node
## Review tool (--tool=rev_census): how many bodies are on the field, per round, per world step.
## Prints  CENSUS {json}  at exit: per round the share of steps with >= 10 bodies, the mean and the max, and
## `hidden`: the share of standing bodies more than 40 % covered by the drawing of ONE other body (what the
## eye sees: a figure is about twice as tall as it is wide, so bodies stacked up the screen hide each other).
var _rows: Dictionary = {}

func _ready() -> void:
	Enemy.sep_y = float(G.args.get("sep", Enemy.sep_y))     # --sep=1: round spacing, as it was before


func _process(_dt: float) -> void:
	var w := G.world
	if w == null or w.director == null or w.paused:
		return
	if w.director.phase != Director.Phase.FIGHT:
		return
	var st: int = w.director.stage
	if not _rows.has(st):
		_rows[st] = [0, 0, 0, 0, 0]  # steps, sum, max, steps with >= 10, covered bodies
	var r: Array = _rows[st]
	var n := w.enemies.size()
	r[0] += 1
	r[1] += n
	r[2] = maxi(r[2], n)
	if n >= 10:
		r[3] += 1
	for a: Enemy in w.enemies:
		if a.dead:
			continue
		var aw := a.body_h * 0.42
		for b: Enemy in w.enemies:
			if b == a or b.dead:
				continue
			var ox := (aw + b.body_h * 0.42) * 0.5 - absf(a.position.x - b.position.x)
			var oy := minf(a.position.y, b.position.y) - maxf(a.position.y - a.body_h, b.position.y - b.body_h)
			if ox > 0.0 and oy > 0.0 and minf(ox, aw) * oy > 0.4 * aw * a.body_h:
				r[4] += 1
				break

func _exit_tree() -> void:
	var out: Dictionary = {}
	for st: int in _rows:
		var r: Array = _rows[st]
		out[st] = {"steps": r[0], "mean": snappedf(float(r[1]) / maxf(float(r[0]), 1.0), 0.01), "max": r[2], "share10": snappedf(float(r[3]) / maxf(float(r[0]), 1.0), 0.001), "hidden": snappedf(float(r[4]) / maxf(float(r[1]), 1.0), 0.001)}
	print("CENSUS ", JSON.stringify(out))
