class_name Formations
## DESIGNED ENEMY FORMATIONS — "각 라운드마다 정해진 진형". The same every run: there is no randomness
## anywhere in this file.
##
## COURT COORDINATES. The table is AUTHORED on the designed court: x −300 … 300, y −500 (the top line,
## right under the HUD) … 500, y = 0 the midline, the hero's mark at (0, 270). y < 0 is the formation's
## half. The game has no such box any more — the field is the screen, whatever its shape — so a stage is
## RESOLVED for the screen it is played on: every unit's "x" / "y" are WORLD px (Cfg.place(): the
## picture from the top line down to the hero's mark is kept rigid, so every tuned distance holds on
## every phone; only the strip behind the hero is squeezed on a short screen) and its authored spot
## stays in "ax" / "ay". Rows, the order of arrival and the release timing are worked out on the
## AUTHORED picture, so the design plays the same everywhere; only a walk-in's way is measured on the
## real screen (it starts beyond the SCREEN edge).
##
## ---- THE BOOKS (src/stages/land1.gd, land2.gd ...) -----------------------------------------------------
## Every land has a book of its own: a script that extends this one (so that every
## helper and name below is at hand) and whose stages() returns Land.STAGES S(...) in order.
##   S("the idea in one line", [wave, wave, ...])      every fifth stage (Cfg.is_boss_stage) has one champ() in it
##     the idea  is for whoever works on the book: no page of the game shows it
##   W(arrive, units, {options})                                        one wave
##     arrive    STAND    already standing at its posts when the wave opens (a quick pop-in, then it holds)
##               DROP     drops in from above onto its posts
##               LEFT / RIGHT / TOP / BOTTOM    walks in across that edge of the court to its posts
##               SIDES    each unit walks in across the nearer side edge (x < 0 from the left)
##     options   "left": N   the NEXT wave comes when N or fewer enemies are still alive      (default 0)
##               "time": T   ... or T seconds after this wave opened, whichever is first       (default 14)
##               "beat": B   seconds the wave stands at its posts before its first row moves
##               "wake" / "hold"   defaults for its units, see below
##   units are built with the layout helpers: at · pair · row · col · block · wedge · ring · arc · champ.
##   Every helper takes a last Dictionary of per-unit options:
##               "elite": affix (&"swift" | &"steel" | &"split" | &"volatile")
##               "face": 1 | -1       fixed facing while it holds its post (default: faces the hero)
##               "delay": sec         extra seconds before it arrives
##               "row": int           release order inside the wave (default: by distance to the hero's mark)
##               "hold": sec          it leaves its post this long after it arrived (overrides the role timing)
##               "wake": AUTO         released by its role's timing (EnemyDB role: front rows first, one row
##                                    after another; ranged kinds hold their posts and fire; specials later)
##                       MIDLINE      holds until the hero crosses the midline — or `hold` seconds
##                       NEAR         holds until the hero comes close — or `hold` seconds
##               "hp": / "dmg":       stage-1 base overrides (the warm-up's weak slimes)
##
## ---- API ------------------------------------------------------------------------------------------------
##   Formations.stage(n, land)     the RESOLVED formation of stage n (1 … Land.STAGES): see _resolve()
##   Formations.debuts(land)       {kind: the stage of that land it is met on first}, read off the book
##   (`land` is the land being played when it is left out, here and below)
##   Formations.warmup()           the four blobs of the founder's sketch (before the job pick)
##   Formations.only(kinds, elite, n)   test formation made of just these kinds (--only=...)
##   Formations.entry(post, edge)  where a unit that walks in across `edge` starts: beyond the SCREEN edge
##                                 (`post` in world px)
##   Formations.problems()         design lint: every stage checked against THIS screen (Cfg.ARENA / FIELD)
##                                 and the roster — run it on every aspect that matters
##   Formations.export_data()      everything as plain data (JSON-ready) for tools/formation_sheet.py
##
## A resolved unit: {"kind", "x", "y" (world px), "ax", "ay" (authored), "arrive" (&"stand" | &"drop" | &"left" | &"right" | &"top" | &"bottom"),
##   "delay" (s after the wave opens), "row", "rel" (s after the wave opens at which it leaves its post),
##   "wake", "wake_r", + whatever options the table gave it (elite, champ, title, hp_mul, face, hp, dmg)}.
## A resolved wave: {"arrive", "left", "time", "units": [...]}.   A stage: {"stage", "idea", "boss", "waves"}.

# arrival
const STAND := &"stand"
const DROP := &"drop"
const LEFT := &"left"
const RIGHT := &"right"
const TOP := &"top"
const BOTTOM := &"bottom"
const SIDES := &"sides"
# wake rules
const AUTO := &"auto"
const MIDLINE := &"midline"
const NEAR := &"near"
# kinds (short names keep the table readable)
const SLIME := &"slime"
const GRUNT := &"grunt"
const SLINGER := &"slinger"
const CHARGER := &"charger"
const BOMBER := &"bomber"
const SHIELD := &"shield"
const SPLITTER := &"splitter"
const SHAMAN := &"shaman"
const SNIPER := &"sniper"
const STALKER := &"stalker"
const MORTAR := &"mortar"
const BANNER := &"bannerman"
const BRUTE := &"brute"
const GNAT := &"gnat"
const PIGEON := &"pigeon"
const SNEEZER := &"sneezer"
const FROG := &"frog"
const ROLLER := &"roller"
const HEN := &"hen"
const CRAB := &"crab"
const DRUMMER := &"drummer"
const THIEF := &"thief"
const CACTUS := &"cactus"
const ROLY := &"roly"
const MOLE := &"mole"
const CLOUD := &"cloud"
const SQUID := &"squid"
const HEALER := &"healer"
const PINWHEEL := &"pinwheel"
const BULB := &"bulb"
const SUMO := &"sumo"
const TRAIN := &"train"
const EYE := &"eye"
const MONKEY := &"monkey"
const BAND := &"band"
const DRUM := &"drum"
const MOP := &"mop"
const COPYCAT := &"copycat"
const TAPE := &"tape"
const PORCUPINE := &"porcupine"
const BEAVER := &"beaver"
const SPIDER := &"spider"
const FOX := &"fox"
## kinds whose body hurts by touch, and kinds that shut the way with something that stands. Of the first no more than
## World.THORNS_MOST run at a time, two dams or rings are all a street has room for: a third one in the same wave would only
## stand and wait (problems()).
const TOUCHES: Array[StringName] = [DRUM, COPYCAT, PORCUPINE]
const SHUTS: Array[StringName] = [TAPE, BEAVER]

# --- timing of a wave (seconds) --------------------------------------------------------------------------
const POP_TIME := 0.34           # a STAND unit's pop-in (Enemy.POP_TIME)
const POP_SPREAD := 0.36         # a whole STAND wave has popped in within this (+ POP_TIME)
const DROP_TIME := 0.42          # a DROP unit's fall
const DROP_STEP := 0.07          # ... one after another
const DROP_SPREAD := 0.8
const WALK_STEP := 0.14          # walk-ins enter one after another (per edge)
const WALK_OUT := 64.0           # px beyond the screen edge a walk-in starts (its whole body is off screen)
const MARCH_SPEED := 210.0       # nominal march speed (the real one is Enemy.march_speed())
const BEAT := {STAND: 0.85, DROP: 0.3}       # the read beat: the formation stands, then the first row goes
const WALK_BEAT := 0.12
const ROW_GAP := {STAND: 0.7, DROP: 0.35}    # one row after another
const ROW_STEP := 0.09           # inside a row: from the middle outward
const ROW_BAND := 64.0           # units whose distance to the hero's mark differs less than this share a row
const RANGED_AFTER := 0.25       # ranged kinds start to act this long after the beat ...
const RANGED_STEP := 0.55        # ... one after another
const SPECIAL_AFTER := 0.9
const SPECIAL_STEP := 0.8
const HOLD_MIDLINE := 6.0        # default longest wait of a MIDLINE / NEAR unit
const HOLD_NEAR := 8.0
const WAKE_R := 120.0            # the hero this close to a posted enemy wakes it (AUTO, MIDLINE)
const WAKE_R_NEAR := 200.0
const CHAMP_HP := 3.0            # a boss-slot champion's HP multiplier unless its "hp_mul" says another (x 2.5 if it has an affix)
const CHAMP_SIZE := 1.5
const SAFE_FROM_MARK := 230.0    # first-wave posts stay at least this far from the hero's mark
const SAFE_CHAINED := 170.0      # ... and so does whatever drops in while the first wave still stands
## (The highest post — smallest AUTHORED y — at which a kind's whole drawing, head, rifle, flag, still stands under the top
## line: "top" in its row of EnemyDB. problems() checks the same head room on the real screen.)
const TOP_MIN := -440.0

static var _tables: Dictionary = {}        # land -> its stages
static var _debuts: Dictionary = {}        # land -> {kind: first stage}


# --- layout helpers: each returns an Array of units ----------------------------------------------------------

static func at(kind: StringName, x: float, y: float, o: Dictionary = {}) -> Array:
	var u := {"kind": kind, "x": snappedf(x, 1.0), "y": snappedf(y, 1.0)}
	u.merge(o)
	return [u]


## Two units mirrored about the court's centre line: (−x, y) and (x, y).
static func pair(kind: StringName, x: float, y: float, o: Dictionary = {}) -> Array:
	return at(kind, -absf(x), y, o) + at(kind, absf(x), y, o)


## `n` units side by side at height y, `gap` px apart, centred on x = cx.
static func row(kind: StringName, n: int, y: float, gap: float, o: Dictionary = {}, cx: float = 0.0) -> Array:
	var out: Array = []
	for i in n:
		out += at(kind, cx + (float(i) - float(n - 1) * 0.5) * gap, y, o)
	return out


## `n` units in a file at x, from y0 downward (toward the hero), `gap` px apart.
static func col(kind: StringName, n: int, x: float, y0: float, gap: float, o: Dictionary = {}) -> Array:
	var out: Array = []
	for i in n:
		out += at(kind, x, y0 + float(i) * gap, o)
	return out


## cols × rows units centred on (cx, cy).
static func block(kind: StringName, cols: int, rows: int, cx: float, cy: float, gx: float, gy: float, o: Dictionary = {}) -> Array:
	var out: Array = []
	for r in rows:
		out += row(kind, cols, cy + (float(r) - float(rows - 1) * 0.5) * gy, gx, o, cx)
	return out


## A wedge that points at the hero: 1 unit at the tip (tip_x, tip_y), then 2, 3 ... per row going UP.
static func wedge(kind: StringName, rows: int, tip_x: float, tip_y: float, gx: float, gy: float, o: Dictionary = {}) -> Array:
	var out: Array = []
	for r in rows:
		out += row(kind, r + 1, tip_y - float(r) * gy, gx, o, tip_x)
	return out


## `n` units evenly round a circle. a0_deg: angle of the first one (screen angles: 0 = right, 90 = DOWN).
static func ring(kind: StringName, n: int, cx: float, cy: float, r: float, a0_deg: float = -90.0, o: Dictionary = {}) -> Array:
	var out: Array = []
	for i in n:
		var a := deg_to_rad(a0_deg + 360.0 * float(i) / float(n))
		out += at(kind, cx + cos(a) * r, cy + sin(a) * r, o)
	return out


## `n` units along an arc from a0_deg to a1_deg (screen angles: 0 = right, 90 = DOWN, toward the hero).
static func arc(kind: StringName, n: int, cx: float, cy: float, r: float, a0_deg: float, a1_deg: float, o: Dictionary = {}) -> Array:
	var out: Array = []
	for i in n:
		var u := float(i) / float(maxi(n - 1, 1))
		var a := deg_to_rad(lerpf(a0_deg, a1_deg, u))
		out += at(kind, cx + cos(a) * r, cy + sin(a) * r, o)
	return out


## The big one of a boss-slot stage: an elite with a name, a lot more HP and no flinch.
## affix &"" = not an elite (the big brother (brute) is big enough as it is).
static func champ(kind: StringName, x: float, y: float, affix: StringName, title: String, o: Dictionary = {}) -> Array:
	var c := {"champ": true, "title": title, "hp_mul": CHAMP_HP, "size": CHAMP_SIZE}
	if affix != &"":
		c["elite"] = affix
	c.merge(o, true)
	return at(kind, x, y, c)


static func W(arrive: StringName, units: Array, o: Dictionary = {}) -> Dictionary:
	var w := {"arrive": arrive, "units": units}
	w.merge(o)
	return w


static func S(idea: String, waves: Array, o: Dictionary = {}) -> Dictionary:
	var s := {"idea": idea, "waves": waves}
	s.merge(o)
	return s


# --- API ---------------------------------------------------------------------------------------------------------

## The stages of a land as its book writes them (src/stages/land1.gd ...), stage 1 first.
static func table(land: int = Land.cur) -> Array:
	if not _tables.has(land):
		var book: GDScript = load(Land.book(land))
		_tables[land] = book.call(&"stages")
	return _tables[land]


## The resolved formation of stage `n` (1 .. Land.STAGES) of a land.
static func stage(n: int, land: int = Land.cur) -> Dictionary:
	var tbl := table(land)
	return _resolve(tbl[clampi(n, 1, tbl.size()) - 1], maxi(n, 1))


## {kind: the stage of `land` it is met on for the first time}, in the order they come. Read off the land's own
## table, so there is no second list to keep in step with it.
static func debuts(land: int = Land.cur) -> Dictionary:
	if not _debuts.has(land):
		var out := {}
		var tbl := table(land)
		for i in tbl.size():
			for w: Dictionary in tbl[i].waves:
				for u: Dictionary in w.units:
					if not out.has(u.kind):
						out[u.kind] = i + 1
		_debuts[land] = out
	return _debuts[land]


## The stage from which a land has an enemy that attacks from a distance ("ranged" in its row of EnemyDB).
static func first_far(land: int = Land.cur) -> int:
	var d := debuts(land)
	for kind: StringName in d:            # (they stand in the order they come)
		if EnemyDB.DATA[kind].get("ranged", false):
			return int(d[kind])
	return Land.STAGES + 1


## Before the first job pick — the founder's sketch: the bare figure at the bottom, four blobs in the
## top half, one on top and three in a row. Weak on purpose: this is the "you start weak" beat.
static func warmup(land: int = Land.cur) -> Dictionary:
	var weak := {"hp": 12.0, "dmg": 3.0}
	var kind: StringName = Land.LIST[Land.clampl(land) - 1].first
	return _resolve(S("맨몸 몸풀기 — 위에 하나, 앞줄에 셋", [
		W(STAND, at(kind, 0, -360, weak) + row(kind, 3, -160, 170, weak), {"beat": 1.1}),
	]), 0)


## Test formation for `--only=kind,kind[,elite]`: three waves made of just these kinds (rows standing
## in the top half, then both sides, then a ring dropping in). Unlock stages are ignored.
static func only(kinds: Array[StringName], want_elite: bool, n: int) -> Dictionary:
	var budget := (520.0 + 38.0 * float(n - 1)) / 3.0
	var lists: Array = []
	for wi in 3:
		var left := budget
		var list: Array[StringName] = []
		while left > 0.0 and list.size() < 12:
			var kind: StringName = kinds[list.size() % kinds.size()]
			list.append(kind)
			left -= float(EnemyDB.DATA[kind].hp)
		lists.append(list)
	var a: Array = []
	var l0: Array[StringName] = lists[0]
	for i in l0.size():
		a += at(l0[i], (float(i % 4) - 1.5) * 130.0, -150.0 - float(i / 4) * 110.0)
	var b: Array = []
	var l1: Array[StringName] = lists[1]
	for i in l1.size():
		b += at(l1[i], -235.0 if i % 2 == 0 else 235.0, -260.0 + float(i / 2) * 110.0)
	var c: Array = []
	var l2: Array[StringName] = lists[2]
	for i in l2.size():
		var ang := -PI * 0.5 + TAU * float(i) / float(l2.size())
		var o := {}
		if want_elite and i == 0:
			o["elite"] = EnemyDB.AFFIXES[n % EnemyDB.AFFIXES.size()]
		c += at(l2[i], cos(ang) * 210.0, -40.0 + sin(ang) * 250.0, o)
	var label := ""
	for k: StringName in kinds:
		label += ("" if label == "" else ", ") + String(k)
	return _resolve(S("시험: %s" % label, [
		W(STAND, a, {"left": 2, "time": 12.0}), W(SIDES, b, {"left": 2, "time": 12.0}), W(DROP, c),
	]), n)


## Where a unit that walks in across `edge` starts: straight beyond the SCREEN edge from its post
## (world px), so it is simply off screen until it walks in.
static func entry(post: Vector2, edge: StringName) -> Vector2:
	var a := Cfg.VIEW
	match edge:
		LEFT:
			return Vector2(a.position.x - WALK_OUT, post.y)
		RIGHT:
			return Vector2(a.end.x + WALK_OUT, post.y)
		TOP:
			return Vector2(post.x, a.position.y - WALK_OUT)
		BOTTOM:
			return Vector2(post.x, a.end.y + WALK_OUT)
	return post


static func is_walk(arrive: StringName) -> bool:
	return arrive == LEFT or arrive == RIGHT or arrive == TOP or arrive == BOTTOM


## Most enemies that can be alive at once on a resolved stage, assuming each wave is fought down to
## its "left" before the next one comes (split-offs not counted; a player who is slower than a wave's
## "time" meets more).
static func peak(form: Dictionary) -> int:
	var best := 0
	var carry := 0
	for w: Dictionary in form.waves:
		var n: int = (w.units as Array).size()
		best = maxi(best, carry + n)
		# a chained wave ("time" under a second) comes on top of the one before it
		carry = carry + n if float(w.time) < 1.2 else mini(carry + n, int(w.left))
	return best


static func total(form: Dictionary) -> int:
	var n := 0
	for w: Dictionary in form.waves:
		n += (w.units as Array).size()
	return n


# --- resolving a stage -----------------------------------------------------------------------------------------

static func _resolve(src: Dictionary, n: int) -> Dictionary:
	var out := {"stage": n, "idea": src.idea, "boss": Cfg.is_boss_stage(n), "waves": []}
	var src_waves: Array = src.waves
	for w: Dictionary in src_waves:
		var w_arrive: StringName = w.arrive
		var units: Array = []
		var src_units: Array = w.units
		for u: Dictionary in src_units:
			var d := u.duplicate()
			var a: StringName = u.get("arrive", w_arrive)
			if a == SIDES:
				a = LEFT if float(u.x) < 0.0 else RIGHT
			d["arrive"] = a
			d["wake"] = u.get("wake", w.get("wake", AUTO))
			if u.has("hold") or w.has("hold"):
				d["hold"] = float(u.get("hold", w.get("hold", 0.0)))
			units.append(d)
		_order(units, w)
		for d: Dictionary in units:
			var at_w := Cfg.place(Vector2(float(d.x), float(d.y)))
			d["ax"] = float(d.x)
			d["ay"] = float(d.y)
			d["x"] = snappedf(at_w.x, 0.1)
			d["y"] = snappedf(at_w.y, 0.1)
		out.waves.append({
			"arrive": w_arrive, "left": int(w.get("left", 0)), "time": float(w.get("time", 14.0)), "units": units,
		})
	return out


## Rows, the order the wave appears in, and when each unit leaves its post ("rel", seconds after the
## wave opened). Works on the AUTHORED picture (units still carry authored x / y here).
static func _order(units: Array, w: Dictionary) -> void:
	var mark := Cfg.COURT_MARK
	var n := units.size()
	if n == 0:
		return
	# 1) rows: bands of distance to the hero's mark, nearest = row 0
	var by_dist: Array = range(n)
	by_dist.sort_custom(func(a: int, b: int) -> bool:
		return _dist(units[a], mark) < _dist(units[b], mark))
	var r := 0
	var band := _dist(units[by_dist[0]], mark)
	for i: int in by_dist:
		var dd := _dist(units[i], mark)
		if dd - band > ROW_BAND:
			r += 1
			band = dd
		if not (units[i] as Dictionary).has("row"):
			units[i]["row"] = r
	# 2) arrival: the formation is "drawn" from the top row down, left to right; walk-ins enter one
	#    after another per edge, the one with the shortest way first
	var by_pos: Array = range(n)
	by_pos.sort_custom(func(a: int, b: int) -> bool:
		var ua: Dictionary = units[a]
		var ub: Dictionary = units[b]
		if absf(float(ua.y) - float(ub.y)) > 8.0:
			return float(ua.y) < float(ub.y)
		return float(ua.x) < float(ub.x))
	var n_pop := 0
	var n_drop := 0
	for u: Dictionary in units:
		if u.arrive == STAND:
			n_pop += 1
		elif u.arrive == DROP:
			n_drop += 1
	var pop_step := minf(0.04, POP_SPREAD / float(maxi(n_pop, 1)))
	var drop_step := minf(DROP_STEP, DROP_SPREAD / float(maxi(n_drop, 1)))
	var i_pop := 0
	var i_drop := 0
	var per_edge := {}
	var arrived := 0.0
	for i: int in by_pos:
		var u: Dictionary = units[i]
		var extra := float(u.get("delay", 0.0))
		var a: StringName = u.arrive
		var t_arr := 0.0
		if a == STAND:
			u["delay"] = extra + pop_step * float(i_pop)
			i_pop += 1
			t_arr = float(u.delay) + POP_TIME
		elif a == DROP:
			u["delay"] = extra + drop_step * float(i_drop)
			i_drop += 1
			t_arr = float(u.delay) + DROP_TIME
		else:
			var k := int(per_edge.get(a, 0))
			per_edge[a] = k + 1
			u["delay"] = extra + WALK_STEP * float(k)
			var post := Cfg.place(Vector2(float(u.x), float(u.y)))      # the real way, on this screen
			t_arr = float(u.delay) + entry(post, a).distance_to(post) / MARCH_SPEED
		u["_arr"] = t_arr
		arrived = maxf(arrived, t_arr)
	# 3) release: by role
	var w_arrive: StringName = w.arrive
	var standing := w_arrive == STAND or w_arrive == DROP
	var beat := float(w.get("beat", BEAT.get(w_arrive, WALK_BEAT)))
	var gap := float(ROW_GAP.get(w_arrive, 0.3))
	var front_rows: Array[int] = []
	for u: Dictionary in units:
		if EnemyDB.role(u.kind) == &"front" and u.wake == AUTO and not u.has("hold") and not (int(u.row) in front_rows):
			front_rows.append(int(u.row))
	front_rows.sort()
	var in_row := {}
	var n_ranged := 0
	var n_special := 0
	# inside a row the middle goes first
	var by_mid: Array = range(n)
	by_mid.sort_custom(func(a: int, b: int) -> bool:
		return absf(float(units[a].x)) < absf(float(units[b].x)))
	for i: int in by_mid:
		var u: Dictionary = units[i]
		var t_arr := float(u._arr)
		u.erase("_arr")
		var base := arrived if standing else t_arr
		var wake: StringName = u.wake
		u["wake_r"] = WAKE_R_NEAR if wake == NEAR else WAKE_R
		if wake == MIDLINE:
			u["rel"] = base + float(u.get("hold", HOLD_MIDLINE))
		elif wake == NEAR:
			u["rel"] = base + float(u.get("hold", HOLD_NEAR))
		elif u.has("hold"):
			u["rel"] = t_arr + float(u.hold)
		else:
			match EnemyDB.role(u.kind):
				&"ranged":
					u["rel"] = base + beat + RANGED_AFTER + RANGED_STEP * float(n_ranged)
					n_ranged += 1
				&"special":
					u["rel"] = base + beat + (SPECIAL_AFTER if standing else 0.2) + SPECIAL_STEP * float(n_special)
					n_special += 1
				_:
					var rank := front_rows.find(int(u.row))
					var k := int(in_row.get(rank, 0))
					in_row[rank] = k + 1
					u["rel"] = base + beat + gap * float(maxi(rank, 0)) + ROW_STEP * float(k)
		u["rel"] = snappedf(float(u.rel), 0.01)
		u["delay"] = snappedf(float(u.delay), 0.01)


static func _dist(u: Dictionary, to: Vector2) -> float:
	return Vector2(float(u.x), float(u.y)).distance_to(to)


# --- lint + export -----------------------------------------------------------------------------------------------

## Design lint ON THE CURRENT SCREEN (Cfg.layout). Returns human-readable problems ([] = clean): unknown
## kinds, a boss stage without its champion, posts outside the walls, under the HUD strip or the buttons,
## or on top of each other, first waves too close to the hero's mark, ranged kinds on posts they cannot
## fire from, waves that would be skipped at once. Distances are measured where the units really stand
## (world px); a unit is named by its authored spot.
static func problems(land: int = Land.cur) -> Array[String]:
	var out: Array[String] = []
	var court := Cfg.ARENA.grow(-Cfg.ARENA_PAD + 0.5)
	var line := Cfg.FIELD.position.y
	var mark := Cfg.PLAYER_START
	var half_w := Cfg.FIELD.size.x * 0.5
	var forms: Array = [warmup(land)]
	if table(land).size() != Land.STAGES:
		out.append("the book has %d stages, a land has %d" % [table(land).size(), Land.STAGES])
	for n in range(1, Land.STAGES + 1):
		forms.append(stage(n, land))
	for f: Dictionary in forms:
		var n: int = f.stage
		var tag := "warm-up" if n == 0 else "stage %d" % n
		var waves: Array = f.waves
		if waves.is_empty():
			out.append("%s: no waves" % tag)
		var champs := 0
		for w0: Dictionary in waves:
			for u0: Dictionary in w0.units:
				champs += 1 if u0.get("champ", false) else 0
		if champs != (1 if bool(f.boss) else 0):
			out.append("%s: %d champions (a boss stage has one, no other stage has any)" % [tag, champs])
		for w2: Dictionary in waves:
			for u2: Dictionary in w2.units:
				if u2.has("elite") and u2.kind == BRUTE:
					out.append("%s: a brute is never an elite (brute.gd takes the mark off again)" % tag)
		var group := 0               # head-count of this wave and the waves chained in front of it
		var opening := true          # still part of the stage's opening picture (chained onto wave 1)
		var standing: Array = []     # posts of the waves this one is chained onto
		for wi in waves.size():
			var w: Dictionary = waves[wi]
			var units: Array = w.units
			if units.is_empty():
				out.append("%s wave %d: empty" % [tag, wi + 1])
			group += units.size()
			if wi > 0:
				for u0: Dictionary in units:
					if is_walk(u0.arrive):
						continue
					var p0 := Vector2(float(u0.x), float(u0.y))
					var who0 := "%s wave %d %s (%d, %d)" % [tag, wi + 1, u0.kind, int(u0.ax), int(u0.ay)]
					if opening and p0.distance_to(mark) < SAFE_CHAINED:
						out.append("%s: lands %d px from the hero's mark while the stage is still opening" % [who0, int(p0.distance_to(mark))])
					for sp: Vector2 in standing:
						if p0.distance_to(sp) < 56.0:
							out.append("%s: lands on a post of the wave it is chained onto" % who0)
							break
			if float(w.time) >= 1.2:
				if wi < waves.size() - 1 and int(w.left) >= group:
					out.append("%s wave %d: 'left' %d >= its %d units (the next wave would come at once)" % [tag, wi + 1, int(w.left), group])
				group = 0
				opening = false
				standing = []
			else:
				for u1: Dictionary in units:
					standing.append(Vector2(float(u1.x), float(u1.y)))
			for few: Array[StringName] in [TOUCHES, SHUTS]:
				var many := units.filter(func(u3: Dictionary) -> bool: return u3.kind in few).size()
				if many > World.THORNS_MOST:
					out.append("%s wave %d: %d of %s, more than %d of them cannot act at once" % [tag, wi + 1, many, few, World.THORNS_MOST])
			for ui in units.size():
				var u: Dictionary = units[ui]
				var kind: StringName = u.kind
				var at_p := Vector2(float(u.x), float(u.y))
				var who := "%s wave %d %s (%d, %d)" % [tag, wi + 1, kind, int(u.ax), int(u.ay)]
				if not EnemyDB.DATA.has(kind):
					out.append("%s: unknown kind" % who)
					continue
				var d: Dictionary = EnemyDB.DATA[kind]
				if not EnemyDB.exists(kind):
					out.append("%s: script missing" % who)
				if d.get("boss", false):
					out.append("%s: a boss cannot stand in a formation" % who)
				if not court.has_point(at_p):
					out.append("%s: post outside the walls" % who)
				elif at_p.y > Cfg.FIELD.end.y + 0.5:
					out.append("%s: post under the skill buttons" % who)
				if wi == 0 and at_p.distance_to(mark) < SAFE_FROM_MARK:
					out.append("%s: first wave closer than %d px to the hero's mark (%d)" % [who, int(SAFE_FROM_MARK), int(at_p.distance_to(mark))])
				if wi == 0 and u.arrive != STAND:
					out.append("%s: the first wave must STAND" % who)
				if u.has("elite") and not (u.elite in EnemyDB.AFFIXES):
					out.append("%s: unknown affix '%s'" % [who, u.elite])
				# (the view boxes of slinger.gd / charger.gd: 108 / 84 px under the top line, 52 / 56 px in from the sides)
				if (kind == SLINGER and (at_p.y < line + 107.5 or absf(at_p.x) > half_w - 52.0)) or (kind == CHARGER and (at_p.y < line + 83.5 or absf(at_p.x) > half_w - 56.0)):
					out.append("%s: this kind cannot start its attack from here (outside its view box)" % who)
				var room := float((EnemyDB.DATA[kind] as Dictionary).get("top", TOP_MIN)) - Cfg.COURT_TOP
				if at_p.y < line + room - 0.5:
					out.append("%s: its head is in the HUD strip (%d px under the top line, needs %d)" % [who, int(at_p.y - line), int(room)])
				for uj in range(ui + 1, units.size()):
					var o: Dictionary = units[uj]
					var gap := at_p.distance_to(Vector2(float(o.x), float(o.y)))
					if gap < 56.0:
						out.append("%s: only %d px from %s of the same wave" % [who, int(gap), o.kind])
	return out


## Everything as plain data (for tools/formation_sheet.py and for anyone who wants to read the run).
static func export_data(land: int = Land.cur) -> Dictionary:
	var kinds := {}
	for k: StringName in EnemyDB.DATA:
		var d: Dictionary = EnemyDB.DATA[k]
		if d.get("boss", false):
			continue
		kinds[String(k)] = {"name": d.name, "hint": d.get("hint", ""), "role": String(EnemyDB.role(k)), "debut": int(debuts(land).get(k, 0)), "hp": float(d.hp), "dmg": float(d.dmg), "speed": float(d.speed)}
	var stages: Array = []
	for n in range(0, Land.STAGES + 1):
		var f := warmup(land) if n == 0 else stage(n, land)
		var debut: Array = []
		if n > 0:
			for k: StringName in debuts(land):
				if int(debuts(land)[k]) == n:
					debut.append(String(k))
		var waves: Array = []
		var f_waves: Array = f.waves
		for w: Dictionary in f_waves:
			var units: Array = []
			var w_units: Array = w.units
			for u: Dictionary in w_units:
				var e := {"kind": String(u.kind), "x": float(u.x), "y": float(u.y), "arrive": String(u.arrive), "row": int(u.row), "delay": float(u.delay), "rel": float(u.rel), "wake": String(u.wake)}
				if u.has("elite"):
					e["elite"] = String(u.elite)
				if u.get("champ", false):
					e["champ"] = true
					e["title"] = String(u.get("title", ""))
				if u.has("hp_mul"):
					e["hp_mul"] = float(u.hp_mul)
				units.append(e)
			waves.append({"arrive": String(w.arrive), "left": int(w.left), "time": float(w.time), "units": units})
		stages.append({
			"stage": n, "idea": f.idea, "boss": bool(f.boss), "round": Cfg.ROUND_LABEL.get(Cfg.round_for(n), "") if n > 0 else "",
			"debut": debut, "total": total(f), "peak": peak(f), "hp_scale": Land.hp_at(maxi(n, 1), land) * Tune.hp, "dmg_scale": Land.dmg_at(maxi(n, 1), land) * Tune.dmg, "waves": waves,
		})
	return {
		# "court" is the whole screen now; "arena" = where feet may stand, "field" = the keep-clear rect
		"court": [Cfg.VIEW.position.x, Cfg.VIEW.position.y, Cfg.VIEW.size.x, Cfg.VIEW.size.y],
		"arena": [Cfg.ARENA.position.x, Cfg.ARENA.position.y, Cfg.ARENA.size.x, Cfg.ARENA.size.y],
		"field": [Cfg.FIELD.position.x, Cfg.FIELD.position.y, Cfg.FIELD.size.x, Cfg.FIELD.size.y],
		"hero": [Cfg.PLAYER_START.x, Cfg.PLAYER_START.y], "kinds": kinds, "stages": stages, "problems": problems(land),
	}
