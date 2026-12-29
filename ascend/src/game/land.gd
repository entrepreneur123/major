class_name Land
## THE LANDS: what a run is played for. Eight in all, each STAGES (50) stages long and each with enemies of
## its own; the ground of a fight stays the same white, the home screen shows the place (src/game/arena.gd). The founder's rules (2026-12-27):
##   · land 1 is open from the first launch;
##   · GATE_JOBS (3) different jobs that got to stage GATE (30) in a land open the next one;
##   · a land that was once finished (stage 50 won) may be started at stage SKIP (13): the job, every augment
##     before 13 and then the awakening, one card screen after the other, without a fight in between.
## They took the place of the three difficulty modes (기본 / 하드 / 챌린지).
##
## ONE table: LIST has a row for every land. A row without a "book" is a land that is not made yet: it is shown,
## closed, and cannot be played. To make one: write src/stages/land3.gd (see land1.gd) and fill its row in.
##
## A row:
##   first       the kind of the warm-up before the first job card (four weak ones)
##   hp, dmg     [[stage, factor], ...]  the enemies' health / damage against their stage-1 values (EnemyDB.DATA);
##               between two points health grows by the same FACTOR every stage, damage by the same AMOUNT
##   heat        [[stage, heat], ...]    how clever and how eager the crowd is: World.heat, what the enemies' tricks and
##               the attack director (how many wind-ups at once, how soon after another) go by
##   tempo, speed, slots                 the land's own share of the fight's dials (Tune)
##
## `Land.cur` is the land of the run in progress: set it (set_cur) BEFORE Director.start_run / resume.
## What the player has done in each land is the Save's (Save.reached, land_open, land_done ...).

const COUNT := 8
const STAGES := 50                  # every land's length: winning this stage finishes the land
const GATE := 30                    # a job that got this far counts for the next land ...
const GATE_JOBS := 3                # ... and this many of them open it
const SKIP := 13                    # where a finished land may be started: the awakening
const FRENZY_AT := 75.0             # seconds into a fight after which the crowd turns frantic

const LIST: Array[Dictionary] = [
	{
		"name": "골목 패거리", "book": "res://src/stages/land1.gd", "first": &"slime",
		"hp": [[1, 1.0], [18, 3.0], [30, 5.5], [40, 9.0], [50, 13.5]],
		"dmg": [[1, 0.70], [18, 1.65], [30, 2.8], [40, 5.4], [50, 10.0]],
		"heat": [[1, 1], [14, 14], [30, 20], [50, 26]],
		"tempo": 1.0, "speed": 1.0, "slots": 0,
	},
	{
		"name": "동물 대탈출", "book": "res://src/stages/land2.gd", "first": &"gnat",
		"hp": [[1, 1.25], [18, 3.9], [30, 7.0], [40, 10.5], [50, 15.0]],
		"dmg": [[1, 0.85], [10, 1.5], [18, 2.7], [30, 5.0], [40, 8.5], [50, 14.0]],
		"heat": [[1, 3], [12, 14], [30, 22], [50, 28]],
		"tempo": 1.0, "speed": 1.0, "slots": 0,
	},
	{}, {}, {}, {}, {}, {},
]

static var cur: int = 1
static var _curves: Dictionary = {}       # "land:key" -> PackedFloat32Array, one number per stage (0 = the warm-up)


## Does this land exist yet?
static func made(n: int) -> bool:
	return n >= 1 and n <= COUNT and LIST[n - 1].has("book")


## The highest land there is to play.
static func last_made() -> int:
	var n := 0
	while made(n + 1):
		n += 1
	return n


static func clampl(n: int) -> int:
	return clampi(n, 1, last_made())


## Choose the land of the run about to start (or being restored) and set the fight's dials to it.
static func set_cur(n: int) -> void:
	cur = clampl(n)
	var row := LIST[cur - 1]
	Tune.apply(1.0, 1.0, float(row.tempo), float(row.speed), int(row.slots))


## "랜드 1"
static func label(n: int) -> String:
	return "랜드 %d" % n


## What a run did for land `n`, now that `jobs` jobs count for it: "랜드 2 열림", "랜드 2까지 직업 2 / 3".
static func gate_line(n: int, jobs: int) -> String:
	return "%s%s %s" % [label(n), "" if jobs >= GATE_JOBS else "까지", gate_word(jobs)]


static func gate_word(jobs: int) -> String:
	return "열림" if jobs >= GATE_JOBS else "직업 %d / %d" % [jobs, GATE_JOBS]


static func name_of(n: int) -> String:
	return String(LIST[n - 1].get("name", "")) if n >= 1 and n <= COUNT else ""


static func book(n: int) -> String:
	return String(LIST[n - 1].get("book", "")) if n >= 1 and n <= COUNT else ""


## What a stage of a land multiplies the enemies' stage-1 health / damage by, and how hot it is.
static func hp_at(stage: int, land: int = cur) -> float:
	return _at(land, "hp", stage)


static func dmg_at(stage: int, land: int = cur) -> float:
	return _at(land, "dmg", stage)


static func heat_at(stage: int, land: int = cur) -> float:
	return _at(land, "heat", stage)


static func _at(land: int, key: String, stage: int) -> float:
	var id := "%d:%s" % [land, key]
	var line: PackedFloat32Array = _curves.get(id, PackedFloat32Array())
	if line.is_empty():
		line = curve(LIST[clampl(land) - 1][key], key == "hp")
		_curves[id] = line
	return line[clampi(stage, 0, STAGES)]


## The points of a row as one number per stage. `by_factor`: equal steps are equal factors, else equal amounts.
static func curve(points: Array, by_factor: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(STAGES + 1)
	for s in STAGES + 1:
		var i := 0
		while i < points.size() - 2 and s > int(points[i + 1][0]):
			i += 1
		var a: Array = points[i]
		var b: Array = points[i + 1]
		var u := clampf(float(s - int(a[0])) / float(int(b[0]) - int(a[0])), 0.0, 1.0)
		out[s] = float(a[1]) * pow(float(b[1]) / float(a[1]), u) if by_factor else lerpf(float(a[1]), float(b[1]), u)
	return out
