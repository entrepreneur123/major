class_name Reach
## THE EDGE OF THE HERO'S REACH, drawn as his job would draw it: a pattern of a few brush strokes that goes
## round him once (Player.reach_paint). One pattern per job, one pale tone of its colour. Never closed, never
## filled: a closed ring or a filled ground belongs to an enemy's warning.
##
## A pattern: how far apart it repeats (px along the ring), then its strokes. A stroke:
##   [drawing of the shared book, where it starts (px along), how long (px along), px outward, lean, width]
## lean 0 = it follows the ring; else it is straight and turned by that angle against the ring.
## `lot` 2 = every other repeat is turned over (outward and lean change sides).

const SWEEP := &"hoop"
const DRY := &"streak"
const SPLIT := &"lash"
const LENS := &"cut"

const ROWS := {
	&"novice": {"gap": 84.0, "marks": [[DRY, 0.0, 52.0, 0.0, 0.0, 7.0]]},
	# a long link, then a short one
	&"chain": {"gap": 66.0, "marks": [[SWEEP, 0.0, 34.0, 0.0, 0.0, 10.0], [DRY, 42.0, 13.0, 0.0, 0.0, 8.0]]},
	# thin cuts across the edge, all leaning the same way
	&"ninja": {"gap": 40.0, "marks": [[LENS, 0.0, 30.0, 0.0, 0.62, 6.0]]},
	# broad stubs, the last bit split
	&"pirate": {"gap": 74.0, "marks": [[SWEEP, 0.0, 44.0, 0.0, 0.0, 15.0]]},
	# feathers: a shaft and two hairs
	&"archer": {"gap": 62.0, "marks": [[LENS, 0.0, 34.0, 0.0, 0.0, 5.0], [DRY, 22.0, 15.0, 5.0, 0.5, 4.0], [DRY, 22.0, 15.0, -5.0, -0.5, 4.0]]},
	# flames lean out of the ring, big and small
	&"mage": {"gap": 58.0, "marks": [[SWEEP, 0.0, 30.0, 0.0, 0.3, 11.0], [SWEEP, 28.0, 17.0, 3.0, 0.42, 7.0]]},
	# long even strokes of a blade
	&"knight": {"gap": 118.0, "marks": [[LENS, 0.0, 92.0, 0.0, 0.0, 9.0]]},
	# deep notches
	&"axe": {"gap": 78.0, "marks": [[SWEEP, 0.0, 34.0, 0.0, -0.5, 16.0], [DRY, 34.0, 22.0, -3.0, 0.0, 6.0]]},
	# two short, one long: a pulse
	&"medic": {"gap": 88.0, "marks": [[DRY, 0.0, 12.0, 0.0, 0.0, 9.0], [DRY, 20.0, 12.0, 0.0, 0.0, 9.0], [DRY, 40.0, 34.0, 0.0, 0.0, 9.0]]},
	# steps: up, along, down
	&"hacker": {"gap": 64.0, "lot": 2, "marks": [[DRY, 0.0, 38.0, 5.0, 0.0, 7.0], [DRY, 41.0, 13.0, 0.0, 1.5, 7.0]]},
	# the tread of a tyre, two rows
	&"driver": {"gap": 26.0, "marks": [[DRY, 0.0, 14.0, 6.0, 0.55, 7.0], [DRY, 0.0, 14.0, -6.0, -0.55, 7.0]]},
	# the seam of a ball
	&"batter": {"gap": 36.0, "marks": [[LENS, 0.0, 15.0, 4.0, 0.8, 5.0], [LENS, 0.0, 15.0, -4.0, -0.8, 5.0]]},
	# a swirl of sauce that runs dry
	&"cook": {"gap": 104.0, "marks": [[SPLIT, 0.0, 78.0, 0.0, 0.0, 17.0]]},
	# one-two
	&"boxer": {"gap": 72.0, "marks": [[SWEEP, 0.0, 21.0, 0.0, 0.0, 14.0], [SWEEP, 26.0, 21.0, 0.0, 0.0, 14.0]]},
	# a jet with a spray beside it
	&"fireman": {"gap": 86.0, "marks": [[SPLIT, 0.0, 60.0, 0.0, 0.0, 13.0], [DRY, 40.0, 22.0, 9.0, 0.14, 5.0]]},
	# a slack line, and its knot
	&"fisher": {"gap": 110.0, "marks": [[LENS, 0.0, 86.0, 0.0, 0.0, 4.5], [SWEEP, 91.0, 11.0, 0.0, 0.0, 9.0]]},
	# the teeth of a saw
	&"carp": {"gap": 30.0, "marks": [[DRY, 0.0, 19.0, 0.0, 0.55, 7.0], [DRY, 17.0, 11.0, 0.0, -1.1, 6.0]]},
	# cards laid in a fan
	&"magic": {"gap": 50.0, "marks": [[DRY, 0.0, 26.0, 0.0, 0.95, 8.0], [DRY, 13.0, 26.0, 0.0, 0.95, 5.0]]},
	# claws, three at a time
	&"tamer": {"gap": 82.0, "marks": [[LENS, 0.0, 26.0, 0.0, 0.45, 6.0], [LENS, 14.0, 30.0, 0.0, 0.45, 7.0], [LENS, 28.0, 26.0, 0.0, 0.45, 6.0]]},
}


## `k` 0..1 = how much of it is out: the strokes are pulled from their tails to their full length.
static func paint(ci: CanvasItem, job: StringName, r: float, k: float, col: Color) -> void:
	var row: Dictionary = ROWS.get(job, ROWS[&"novice"])
	var n := maxi(5, int(round(TAU * r / float(row.gap))))
	if int(row.get("lot", 1)) == 2 and n % 2 == 1:
		n += 1
	var fit := TAU * r / float(n) / float(row.gap)            # so that the last one ends where the first begins
	var marks: Array = row.marks
	for i in n:
		if posmod(i * 5 + 2, 7) < 2:
			continue                                  # uneven holes: it must never read as a ring (rings are enemy warnings)
		var a := TAU * float(i) / float(n)
		var side := -1.0 if i % 2 == 1 and row.has("lot") else 1.0
		for j in marks.size():
			var m: Array = marks[j]
			var art := Brush.art(&"base", m[0])
			if art == null:
				continue
			var h := posmod(i * 7 + j * 3, art.frames)
			var frame := h if m[0] == DRY else 0             # (three dry strokes; the others have their full one first)
			# no two alike: a hand never repeats itself
			var wob := sin(float(i) * 2.4 + float(j) * 1.7)
			var len := float(m[2]) * fit * k * (1.0 + 0.1 * wob)
			var from := a + float(m[1]) * fit / r
			var rr := r + float(m[3]) * side + 1.3 * sin(float(i) * 1.9 + float(j))
			var w := float(m[5]) * (0.75 + 0.25 * k)
			var lean := float(m[4]) * side
			if lean == 0.0:
				Brush.arc(ci, art, frame, 0, Vector2.ZERO, rr, from, from + len / r, w, col, 1.0, Brush.FLAT)
			else:
				var mid := Vector2(cos(from), sin(from)) * rr
				var way := Vector2(cos(from + PI * 0.5 - lean), sin(from + PI * 0.5 - lean)) * len * 0.5
				Brush.line(ci, art, frame, 0, mid - way, mid + way, w, col, Brush.FLAT)
