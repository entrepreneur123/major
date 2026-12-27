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
## ---- THE TABLE (_build(), at the bottom of this file) -------------------------------------------------
## One S(...) per stage, in order. Append them three at a time (a boss slot is every third).
##   S("the idea in one line", [wave, wave, ...], {"boss": true})      boss = a boss-slot stage (3, 6, 9 ...)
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
##   Formations.count()            number of designed stages (30)
##   Formations.stage(n)           the RESOLVED formation of stage n: see _resolve(). n > count loops over
##                                 stages LOOP_FROM … count with elites (index_for(n), loop_of(n))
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
const LOOP_FROM := 19            # past the last designed stage the list loops from this stage on (what loops is a multiple of 3 long)

static var _table: Array = []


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

static func table() -> Array:
	if _table.is_empty():
		_table = _build()
	return _table


static func count() -> int:
	return table().size()


## The resolved formation of stage `n` (1-based). Past the last designed stage the list loops over
## its second part (LOOP_FROM … the end: the early teaching stages are not replayed), with more and
## more of the members turned into elites; HP and damage keep scaling through EnemyDB.hp_scale /
## dmg_scale. Boss slots stay on 3, 6, 9 … because the looped part is a multiple of three long.
static func stage(n: int) -> Dictionary:
	var tbl := table()
	return _resolve(tbl[index_for(n) - 1], maxi(n, 1), loop_of(n))


## Which designed stage (1-based) is fought as stage `n`.
static func index_for(n: int) -> int:
	var cnt := count()
	if n <= cnt:
		return maxi(n, 1)
	var from := mini(LOOP_FROM, cnt)
	return from + (n - cnt - 1) % (cnt - from + 1)


## 0 for the designed stages, 1 for the first loop after them, 2 for the second ...
static func loop_of(n: int) -> int:
	var cnt := count()
	if n <= cnt:
		return 0
	return 1 + (n - cnt - 1) / (cnt - mini(LOOP_FROM, cnt) + 1)


## Before the first job pick — the founder's sketch: the bare figure at the bottom, four blobs in the
## top half, one on top and three in a row. Weak on purpose: this is the "you start weak" beat.
static func warmup() -> Dictionary:
	var weak := {"hp": 12.0, "dmg": 3.0}
	return _resolve(S("맨몸 몸풀기 — 위에 하나, 앞줄에 셋", [
		W(STAND, at(SLIME, 0, -360, weak) + row(SLIME, 3, -160, 170, weak), {"beat": 1.1}),
	]), 0, 0)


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
	]), n, 0)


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

static func _resolve(src: Dictionary, n: int, loop: int) -> Dictionary:
	var out := {"stage": n, "idea": src.idea, "boss": bool(src.get("boss", false)), "waves": []}
	var serial := 0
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
			_loop_elite(d, n, loop, serial)
			serial += 1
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


## Loop 1 (stages 31–42) turns every 4th eligible unit into an elite, loop 2 every 3rd, then every 2nd.
## Which affix is fixed by the unit's place in the stage — still no dice.
static func _loop_elite(d: Dictionary, n: int, loop: int, serial: int) -> void:
	if loop <= 0:
		return
	if d.get("champ", false):
		d["hp_mul"] = float(d.get("hp_mul", 1.0)) * (1.0 + 0.5 * float(loop))
		return
	var every := maxi(2, 5 - loop)
	var kind: StringName = d.kind
	if not d.has("elite") and kind in EnemyDB.ELITE_KINDS and (serial + n) % every == 0:
		d["elite"] = EnemyDB.AFFIXES[(serial + n) % EnemyDB.AFFIXES.size()]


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
## kinds, kinds used before their debut, posts outside the walls, under the HUD strip or the buttons,
## or on top of each other, first waves too close to the hero's mark, ranged kinds on posts they cannot
## fire from, waves that would be skipped at once. Distances are measured where the units really stand
## (world px); a unit is named by its authored spot.
static func problems() -> Array[String]:
	var out: Array[String] = []
	var court := Cfg.ARENA.grow(-Cfg.ARENA_PAD + 0.5)
	var line := Cfg.FIELD.position.y
	var mark := Cfg.PLAYER_START
	var half_w := Cfg.FIELD.size.x * 0.5
	var forms: Array = [warmup()]
	for n in range(1, count() + 1):
		forms.append(stage(n))
	for f: Dictionary in forms:
		var n: int = f.stage
		var tag := "warm-up" if n == 0 else "stage %d" % n
		var waves: Array = f.waves
		if waves.is_empty():
			out.append("%s: no waves" % tag)
		if n > 0 and bool(f.boss) != Cfg.is_boss_stage(n):
			out.append("%s: boss flag does not match Cfg.is_boss_stage" % tag)
		for w0: Dictionary in waves:
			for u0: Dictionary in w0.units:
				if u0.has("elite") and u0.kind == BRUTE:
					out.append("%s: a brute is never an elite (brute.gd takes the mark off again)" % tag)
		if n > 0:
			for k: StringName in EnemyDB.introduced(n):
				var there := false
				for w1: Dictionary in waves:
					for u2: Dictionary in w1.units:
						there = there or u2.kind == k
				if not there:
					out.append("%s: %s has its debut here and is not in it" % [tag, k])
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
				if n > 0 and int(d.min_stage) > n:
					out.append("%s: used before its debut (stage %d)" % [who, int(d.min_stage)])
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
static func export_data() -> Dictionary:
	var kinds := {}
	for k: StringName in EnemyDB.DATA:
		var d: Dictionary = EnemyDB.DATA[k]
		if d.get("boss", false):
			continue
		kinds[String(k)] = {"name": d.name, "hint": d.get("hint", ""), "role": String(EnemyDB.role(k)), "debut": int(d.min_stage), "hp": float(d.hp), "dmg": float(d.dmg), "speed": float(d.speed)}
	var stages: Array = []
	for n in range(0, count() + 1):
		var f := warmup() if n == 0 else stage(n)
		var debut: Array = []
		if n > 0:
			for k: StringName in EnemyDB.introduced(n):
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
				units.append(e)
			waves.append({"arrive": String(w.arrive), "left": int(w.left), "time": float(w.time), "units": units})
		stages.append({
			"stage": n, "idea": f.idea, "boss": bool(f.boss), "round": Cfg.ROUND_LABEL.get(Cfg.round_for(n), "") if n > 0 else "",
			"debut": debut, "total": total(f), "peak": peak(f), "hp_scale": EnemyDB.hp_scale(maxi(n, 1)), "dmg_scale": EnemyDB.dmg_scale(maxi(n, 1)), "waves": waves,
		})
	return {
		# "court" is the whole screen now; "arena" = where feet may stand, "field" = the keep-clear rect
		"court": [Cfg.VIEW.position.x, Cfg.VIEW.position.y, Cfg.VIEW.size.x, Cfg.VIEW.size.y],
		"arena": [Cfg.ARENA.position.x, Cfg.ARENA.position.y, Cfg.ARENA.size.x, Cfg.ARENA.size.y],
		"field": [Cfg.FIELD.position.x, Cfg.FIELD.position.y, Cfg.FIELD.size.x, Cfg.FIELD.size.y],
		"hero": [Cfg.PLAYER_START.x, Cfg.PLAYER_START.y], "kinds": kinds, "stages": stages, "problems": problems(),
	}


# =================================================================================================================
# THE TABLE. Stage 1 is index 0. Boss-slot stages (3, 6, 9 ...) carry {"boss": true}: while the boss
# scripts do not exist they are fought as the elite formation written here (one champion of the newest
# kind + its escort); once EnemyDB.exists(boss) the Director spawns the real boss instead.
#
# Reading aid — the AUTHORED court (Cfg.place() lays it onto the real screen):
#                                     x −300 ........ 0 ........ +300
#     y −500  top line (HUD above)    ┌───────────────────────────┐
#     y −400  back row                │                           │
#     y −300                          │        formation          │
#     y −150  front row               │                           │
#     y    0  midline                 ├───────────────────────────┤
#     y +270  the hero's mark         │            옷             │
#     y +500  the buttons' zone       └───────────────────────────┘
# =================================================================================================================

static func _build() -> Array:
	return [
		# 1 — first stage with a job: a bowling-pin wedge of blobs to try the new weapon on, and two
		#     more ranks marching down once the floor is clear.
		S("꿀렁이 쐐기 — 새 무기로 쓸어 버려라", [
			W(STAND, wedge(SLIME, 4, 0, -110, 100, 95), {"left": 2, "time": 16.0}),
			W(SIDES, col(SLIME, 3, -235, -70, 130) + col(SLIME, 3, 235, -70, 130), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -150, 175), {"left": 2, "time": 14.0}),
			W(TOP, row(SLIME, 4, -310, 120) + row(SLIME, 5, -200, 110)),
		]),
		# 2 — 냄비머리 debut: three blades in front, blobs behind, then a pincer from both sides, a ring of
		#     blobs and a second pincer.
		S("냄비머리 셋이 앞줄 — 칼을 치켜들면 한 걸음 물러나라", [
			W(STAND, row(GRUNT, 3, -150, 150) + row(SLIME, 4, -290, 120), {"left": 2, "time": 16.0}),
			W(SIDES, pair(GRUNT, 235, -50) + pair(GRUNT, 235, 130), {"left": 1, "time": 14.0}),
			W(TOP, row(GRUNT, 2, -300, 170) + row(SLIME, 3, -200, 130), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -140, 180), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -180) + pair(GRUNT, 235, 20)),
		]),
		# 3 — boss slot: the class prefect behind an arc of four guards. 앵앵이 debut: four of them come buzzing
		#     in from the sides when the guards have thinned.
		S("반장과 호위, 그리고 앵앵이 — 큰 칼만 피하면 나머지는 쓸린다", [
			W(STAND, champ(GRUNT, 0, -310, &"steel", "냄비머리 반장") + arc(GRUNT, 4, 0, -330, 200, 24, 156) + row(SLIME, 3, -95, 140), {"left": 3, "time": 18.0}),
			W(SIDES, pair(GNAT, 235, -190) + pair(GNAT, 235, 0), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -160) + pair(GRUNT, 235, 40), {"left": 2, "time": 14.0}),
			W(TOP, row(GRUNT, 3, -310, 150) + row(SLIME, 4, -210, 120), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -120, 185)),
		], {"boss": true}),
		# 4 — 돌팔이 debut: a wall of blades with throwers behind it; a second pair of throwers closes
		#     the round from the corners.
		S("냄비머리 벽 뒤의 돌팔이 — 조준선이 굳으면 옆으로 한 걸음", [
			W(STAND, row(GRUNT, 4, -140, 125) + pair(SLINGER, 130, -300), {"left": 2, "time": 16.0}),
			W(SIDES, pair(SLINGER, 235, -230), {"time": 0.6}),
			W(DROP, row(SLIME, 5, -70, 115), {"left": 2, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -260, 130), {"left": 2, "time": 14.0}),
			W(SIDES, pair(SLINGER, 240, -330) + pair(GRUNT, 235, -40) + pair(SLIME, 235, 110), {"left": 2, "time": 14.0}),
			W(DROP, ring(GNAT, 5, 0, -140, 170) + at(SLIME, 0, -140)),
		]),
		# 5 — 뿔났소 debut: a blob block as bait, a bull on each wing. The wings close when the hero
		#     crosses the midline (or after 5 s). A last bull comes with its own escort.
		S("양 날개의 뿔났소 — 중앙선을 넘으면 양쪽에서 온다", [
			W(STAND, block(SLIME, 3, 2, 0, -215, 100, 95) + pair(CHARGER, 225, -240, {"wake": MIDLINE, "hold": 5.0}), {"left": 2, "time": 18.0}),
			W(TOP, row(GRUNT, 4, -330, 125), {"time": 0.6}),
			W(RIGHT, at(CHARGER, 225, 60), {"left": 2, "time": 14.0}),
			W(DROP, ring(GNAT, 6, 0, -120, 180), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -200) + pair(SLINGER, 240, -60) + at(CHARGER, -225, 120)),
		]),
		# 6 — boss slot: the angriest bull inside a horseshoe of blobs, two throwers in the corners.
		#     닭둘기 debut: two of them come over the top line once the horseshoe is broken.
		S("단단히 뿔난 소와 닭둘기 — 돌진이 벽에 박히면 그때 몰아쳐라", [
			W(STAND, champ(CHARGER, 0, -310, &"swift", "단단히 뿔났소") + arc(SLIME, 6, 0, -320, 195, 18, 162) + pair(SLINGER, 225, -385), {"left": 3, "time": 20.0}),
			W(TOP, pair(PIGEON, 130, -300) + pair(GRUNT, 60, -190), {"left": 2, "time": 16.0}),
			W(SIDES, pair(CHARGER, 230, -90) + pair(GRUNT, 235, 110), {"left": 2, "time": 16.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + row(SLIME, 3, -200, 130) + at(PIGEON, 0, -400)),
		], {"boss": true}),
		# 7 — 조마조마 debut: a ring of six bombs around a knot of blades. Lure a bomb into the knot.
		#     코찔찔이 debut: two of them come down behind a rank of blobs, with nothing else to watch.
		S("조마조마 고리 — 심지가 타면 물러나라, 폭발은 적도 삼킨다", [
			W(STAND, ring(BOMBER, 6, 0, -250, 165) + block(GRUNT, 2, 2, 0, -250, 116, 96), {"left": 3, "time": 18.0}),
			W(TOP, pair(SNEEZER, 110, -310) + row(SLIME, 4, -200, 120), {"left": 3, "time": 14.0}),
			W(SIDES, pair(GRUNT, 235, -190) + pair(GRUNT, 235, 60) + pair(BOMBER, 235, -60), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + pair(SLINGER, 130, -390) + at(CHARGER, 0, -400), {"left": 3, "time": 14.0}),
			W(DROP, row(BOMBER, 2, -330, 240), {"time": 0.6}),
			W(SIDES, pair(SNEEZER, 235, -100) + pair(GNAT, 235, 60)),
		]),
		# 8 — 문단속 debut: a wall of doors, throwers behind it, and then blades from BEHIND the hero.
		#     메롱개구리 debut: four frogs hop in from the sides.
		S("문짝 벽 뒤의 돌팔이 — 등 뒤로 돌거나 스킬로 깨라", [
			W(STAND, row(SHIELD, 3, -130, 170) + row(SLINGER, 3, -300, 175), {"left": 3, "time": 10.0}),
			W(BOTTOM, row(GRUNT, 4, 420, 135), {"left": 3, "time": 14.0}),
			W(SIDES, pair(FROG, 235, -230) + pair(FROG, 235, -50) + pair(SLIME, 235, 110), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + pair(SLINGER, 240, -190) + at(FROG, 0, -400)),
		]),
		# 9 — boss slot: the iron door between two doors; four bombs wait behind it. 콩벌레 debut: two roll in when
		#     the ring of blobs is gone (they need the room, and so does the hero).
		S("철문과 콩벌레 — 정면은 철벽, 조마조마를 끌어다 터뜨려라", [
			W(STAND, champ(SHIELD, 0, -230, &"volatile", "철문단속", {"hp_mul": 1.5}) + pair(SHIELD, 150, -280) + row(BOMBER, 4, -400, 115) + pair(SLINGER, 240, -170), {"left": 3, "time": 22.0}),
			W(DROP, ring(SLIME, 8, 0, -110, 205), {"left": 3, "time": 12.0}),
			W(SIDES, pair(ROLLER, 230, 40), {"left": 1, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -310, 130) + pair(FROG, 200, -200)),
		], {"boss": true}),
		# 10 — 세쌍둥이 debut: three big ones in a triangle; every kill makes three more bodies.
		#      꼬꼬댁 debut: two hens come down when the triangle is gone, and start laying.
		S("세쌍둥이 삼각, 꼬꼬댁의 알 — 터뜨릴 자리를 골라라", [
			W(STAND, at(SPLITTER, 0, -150) + pair(SPLITTER, 185, -285) + row(SLIME, 2, -280, 130) + row(GRUNT, 4, -388, 125), {"left": 4, "time": 22.0}),
			W(TOP, pair(HEN, 120, -330) + row(BOMBER, 3, -210, 150), {"left": 3, "time": 16.0}),
			W(SIDES, pair(SLINGER, 240, -250) + pair(GRUNT, 235, -60) + pair(FROG, 235, 110), {"left": 3, "time": 14.0}),
			W(SIDES, pair(SNEEZER, 235, -120), {"time": 0.6}),
			W(DROP, ring(GNAT, 6, 0, -120, 185)),
		]),
		# 11 — 중얼중얼 debut: two of them in the back corners, each behind a door; a wedge of blades
		#      comes down the middle. 옆집꽃게 debut from both sides, and a third mutterer walks in BEHIND the hero.
		S("맨 뒤의 중얼중얼 — 발밑 원이 뜨면 멈추지 말고 먼저 잡아라", [
			W(STAND, pair(SHAMAN, 205, -395) + pair(SHIELD, 205, -275) + wedge(GRUNT, 3, 0, -125, 124, 88), {"left": 4, "time": 22.0}),
			W(SIDES, pair(CRAB, 215, -60), {"left": 1, "time": 14.0}),
			W(BOTTOM, at(SHAMAN, 0, 432) + pair(SLIME, 120, 425), {"left": 2, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + pair(SLINGER, 240, -180), {"left": 3, "time": 14.0}),
			W(SIDES, pair(CRAB, 215, -30) + pair(BOMBER, 235, 140)),
		]),
		# 12 — boss slot, 윗집쿵쾅이 debut: the one who lives above the one above. Two mutterers behind him, a wide arc
		#      of blobs before him. The bulls only come from the sides once the floor has thinned.
		S("윗집의 윗집 — 한 번 울리면 나갔다가, 바로 안으로", [
			W(STAND, champ(DRUMMER, 0, -290, &"steel", "윗집의 윗집", {"hp_mul": 1.1}) + pair(SHAMAN, 200, -395) + pair(SPLITTER, 130, -190) + arc(SLIME, 7, 0, -310, 270, 20, 160), {"left": 4, "time": 24.0}),
			W(TOP, row(SHIELD, 2, -330, 240), {"time": 0.6}),
			W(SIDES, pair(CHARGER, 232, -40) + pair(SLINGER, 238, 140), {"left": 3, "time": 14.0}),
			W(DROP, ring(GNAT, 8, 0, -100, 200), {"left": 3, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -180) + pair(GRUNT, 235, 0) + pair(BOMBER, 235, 150)),
		], {"boss": true}),
		# 13 — awakening stage, 꺽다리 debut: a real crowd for the new power, two red lines over it. 좀도둑 debut: one,
		#      with nobody else who shoots, so that he can be chased.
		S("꺽다리 둘과 대군 — 붉은 선이 멈추면 옆으로", [
			W(STAND, pair(SNIPER, 240, -272) + block(SLIME, 4, 3, 0, -270, 100, 82) + row(GRUNT, 5, -85, 112), {"left": 5, "time": 22.0}),
			W(SIDES, col(GRUNT, 3, -238, -150, 150) + col(GRUNT, 3, 238, -150, 150), {"left": 4, "time": 14.0}),
			W(LEFT, at(THIEF, -235, -60), {"time": 1.0}),
			W(RIGHT, at(CRAB, 215, -100) + at(CRAB, 215, 80), {"left": 2, "time": 14.0}),
			W(BOTTOM, at(SNIPER, 0, 425) + pair(BOMBER, 160, 420), {"left": 2, "time": 12.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + row(SHIELD, 2, -200, 240) + at(THIEF, 0, -400)),
		]),
		# 14 — 뒤통수 debut: two of them in front of two ranks of blades and a row of throwers. Never
		#      more than two at once — only one of them may be "behind you" at a time. 건들지마 debut: three in a row.
		S("뒤통수 둘 — 사라지면 등 뒤다, 멈추지 마라", [
			W(STAND, pair(STALKER, 220, -150) + block(GRUNT, 4, 2, 0, -280, 116, 84) + row(SLINGER, 3, -388, 190), {"left": 4, "time": 24.0}),
			W(TOP, row(CACTUS, 3, -270, 180) + pair(SLIME, 90, -160), {"left": 3, "time": 16.0}),
			W(SIDES, pair(CHARGER, 232, -40) + pair(FROG, 235, 120), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + at(STALKER, 0, -400), {"time": 0.8}),
			W(SIDES, pair(SPLITTER, 228, -60) + pair(BOMBER, 235, 90)),
		]),
		# 15 — boss slot: the expert alone behind a line of doors. 칠전팔기 debut: three in a row. The two long ones only
		#      come once the floor has thinned (a 0.45 s blade from behind and two red lines are not one test).
		S("뒤통수 전문가 — 등 뒤의 큰 칼, 드러난 틈에 몰아쳐라", [
			W(STAND, champ(STALKER, 0, -265, &"steel", "뒤통수 전문가", {"hp_mul": 1.5}) + row(SHIELD, 3, -125, 170) + pair(SLINGER, 240, -300) + row(GRUNT, 4, -388, 120), {"left": 3, "time": 22.0}),
			W(TOP, row(ROLY, 3, -290, 170), {"left": 2, "time": 16.0}),
			W(SIDES, pair(SNIPER, 238, -200) + pair(GNAT, 235, 0), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -310, 130) + pair(BOMBER, 180, -200), {"left": 3, "time": 14.0}),
			W(SIDES, pair(ROLY, 230, -60) + pair(SLIME, 235, 110)),
		], {"boss": true}),
		# 16 — 대포거북 debut: two of them in the back corners behind a line of doors and a rank of blades.
		#      땅굴김씨 debut: two come up when half of that is gone.
		S("대포거북 둘 — 떨어지는 원 밖으로, 벽을 넘어 대포부터", [
			W(STAND, pair(MORTAR, 175, -405) + row(SHIELD, 3, -285, 170) + row(GRUNT, 6, -185, 96) + block(SLIME, 4, 1, 0, -95, 120, 0) + pair(BOMBER, 250, -100), {"left": 5, "time": 24.0}),
			W(SIDES, pair(MOLE, 232, -40), {"left": 1, "time": 12.0}),
			W(DROP, block(SLIME, 4, 2, 0, -90, 112, 100), {"left": 4, "time": 14.0}),
			W(SIDES, at(STALKER, -235, -100) + at(CRAB, 215, -100) + pair(GRUNT, 235, 80), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -300, 115) + pair(SLINGER, 240, -190) + at(MOLE, 0, -400)),
		]),
		# 17 — 응원단장 debut: the flag in the middle of its army (flag and ring inside the court), two
		#      blocks of blades either side of it; then a second one comes up from behind. 심술구름 debut: two drift in.
		S("깃발 아래 군세 — 단장부터 베어라", [
			W(STAND, at(BANNER, 0, -255) + pair(SLINGER, 205, -380) + block(GRUNT, 2, 2, -155, -262, 100, 86) + block(GRUNT, 2, 2, 155, -262, 100, 86) + pair(GRUNT, 60, -388)
				+ row(SHIELD, 3, -120, 170) + row(SLIME, 4, -35, 140)
				+ pair(CHARGER, 243, -135, {"wake": MIDLINE, "hold": 6.0}), {"left": 6, "time": 24.0}),
			W(SIDES, pair(CLOUD, 200, -260) + pair(BOMBER, 235, 110), {"left": 2, "time": 14.0}),
			W(BOTTOM, at(BANNER, 0, 440) + row(GRUNT, 4, 405, 130), {"left": 4, "time": 14.0}),
			W(DROP, ring(SLIME, 8, 0, -100, 205), {"left": 4, "time": 12.0}),
			W(TOP, row(GRUNT, 5, -300, 115) + at(DRUMMER, 0, -400) + pair(STALKER, 200, -200)),
		]),
		# 18 — boss slot, 큰형님 debut: the wall in the middle of everything the run has shown. The one
		#      tortoise and the flag come last, from the top, when there is room to go and get them.
		S("큰형님과 온 식구 — 내려찍기 전에 멀리 달아나라", [
			W(STAND, champ(BRUTE, 0, -258, &"", "큰형님", {"hp_mul": 1.7, "size": 1.12}) + pair(SLINGER, 105, -388) + pair(SHIELD, 100, -150)
				+ block(GRUNT, 2, 3, -215, -270, 90, 84) + block(GRUNT, 2, 3, 215, -270, 90, 84) + row(BOMBER, 4, -55, 150) + row(SLIME, 5, 10, 120), {"left": 7, "time": 26.0}),
			W(SIDES, pair(CHARGER, 232, 30) + at(STALKER, -235, 170) + at(CRAB, 215, 170), {"time": 0.8}),
			W(TOP, at(MORTAR, 0, -400) + at(BANNER, 0, -270) + pair(HEN, 130, -330) + row(SLIME, 4, -230, 150), {"left": 5, "time": 16.0}),
			W(SIDES, pair(GRUNT, 235, -200) + pair(GRUNT, 235, -40) + pair(SHIELD, 235, 120)),
		], {"boss": true}),
		# 19 — 먹통문어 and 약장수 debut: ink from the back corners, and a peddler in the middle of it who mends whatever
		#      the hero has not finished. A line that gets up again before them.
		S("먹통문어와 약장수 — 고인 먹물을 돌아 약장수부터", [
			W(STAND, pair(SQUID, 200, -390) + at(HEALER, 0, -350) + row(GRUNT, 4, -250, 120) + row(ROLY, 3, -145, 160), {"left": 3, "time": 24.0}),
			W(SIDES, pair(FROG, 235, -80) + pair(BOMBER, 235, 80), {"left": 3, "time": 12.0}),
			W(TOP, row(CRAB, 3, -300, 170), {"time": 0.8}),
			W(BOTTOM, row(GRUNT, 4, 420, 135), {"left": 3, "time": 14.0}),
			W(TOP, pair(SQUID, 130, -390) + pair(SHIELD, 130, -240) + at(HEALER, 0, -330), {"left": 3, "time": 14.0}),
			W(SIDES, pair(THIEF, 235, -150) + pair(SNEEZER, 235, 50)),
		]),
		# 20 — 바람개비 debut inside a ring of blobs that shows how far its arms reach. 깜빡전구 debut: four from the sides.
		S("바람개비 하나, 전구 넷 — 빈칸에서 빈칸으로", [
			W(STAND, at(PINWHEEL, 0, -240) + ring(SLIME, 8, 0, -240, 150) + pair(SLINGER, 240, -380), {"left": 3, "time": 20.0}),
			W(SIDES, pair(BULB, 232, -130) + pair(BULB, 232, 60), {"left": 2, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + at(PINWHEEL, 0, -200), {"left": 3, "time": 14.0}),
			W(DROP, row(CACTUS, 3, -150, 190), {"time": 0.8}),
			W(SIDES, pair(ROLLER, 232, 40), {"left": 3, "time": 16.0}),
			W(TOP, row(BULB, 3, -380, 150) + row(SPLITTER, 2, -250, 220)),
		]),
		# 21 — boss slot, 씨름꾼 debut: the strongest man under heaven in his ring of blades. What comes later comes from
		#      far away, so that there is always room to keep out of his arms.
		S("천하장사 — 코앞에 서지 말고 돌면서 쳐라", [
			W(STAND, champ(SUMO, 0, -250, &"", "천하장사") + arc(GRUNT, 6, 0, -290, 210, 15, 165) + pair(SNIPER, 238, -140), {"left": 3, "time": 26.0}),
			W(SIDES, pair(CHARGER, 232, -40) + pair(BOMBER, 235, 120), {"left": 3, "time": 14.0}),
			W(TOP, row(ROLY, 3, -300, 170) + pair(GNAT, 85, -200), {"left": 3, "time": 14.0}),
			W(DROP, ring(SLIME, 8, 0, -100, 205), {"left": 3, "time": 12.0}),
			W(TOP, at(HEALER, 0, -390) + row(GRUNT, 4, -290, 130) + pair(CRAB, 215, -180)),
		], {"boss": true}),
		# 22 — 기차놀이 debut: five who hold on to each other before two ranks of blades, and later a second train.
		S("기차놀이 — 맨 앞이 가는 길에서 비켜서라", [
			W(STAND, row(TRAIN, 5, -130, 84) + block(GRUNT, 4, 2, 0, -290, 116, 84) + pair(SLINGER, 235, -390), {"left": 4, "time": 24.0}),
			W(SIDES, pair(SNEEZER, 235, -60) + pair(GNAT, 235, 90), {"left": 3, "time": 12.0}),
			W(TOP, row(TRAIN, 5, -310, 100) + pair(SHIELD, 120, -190), {"left": 3, "time": 14.0}),
			W(DROP, ring(SLIME, 8, 0, -100, 205), {"left": 3, "time": 12.0}),
			W(SIDES, pair(PINWHEEL, 228, -120) + pair(BOMBER, 235, 80), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + pair(ROLY, 130, -200)),
		]),
		# 23 — 뭘봐 debut: one big eye over a bow of blobs. 바나나투수 debut: two from the sides, alone.
		S("뭘 보는 눈, 바나나 던지는 원숭이 — 지나간 자리로 들어가라", [
			W(STAND, at(EYE, 0, -330) + arc(SLIME, 7, 0, -330, 190, 12, 168) + pair(GRUNT, 235, -390) + pair(SHIELD, 140, -80), {"left": 3, "time": 22.0}),
			W(SIDES, pair(MONKEY, 225, -190), {"left": 1, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -300, 115) + pair(BULB, 150, -190), {"left": 3, "time": 14.0}),
			W(SIDES, pair(CHARGER, 232, -20) + pair(BOMBER, 235, 130), {"left": 3, "time": 12.0}),
			W(TOP, at(EYE, 0, -330) + pair(CACTUS, 140, -210) + pair(MONKEY, 220, -390), {"left": 3, "time": 16.0}),
			W(DROP, row(SPLITTER, 3, -140, 180)),
		]),
		# 24 — boss slot: the eye that will not look away, behind doors and blades. 고무줄남매 debut: a pair from the
		#      sides, and another when the crabs are gone.
		S("자꾸 보는 눈과 고무줄남매 — 둘 사이에 서지 마라", [
			W(STAND, champ(EYE, 0, -300, &"steel", "뭘 자꾸 봐", {"hp_mul": 1.7}) + pair(SHIELD, 150, -190) + row(GRUNT, 4, -90, 125) + pair(SLINGER, 235, -390), {"left": 3, "time": 24.0}),
			W(SIDES, pair(BAND, 235, -60), {"left": 1, "time": 14.0}),
			W(TOP, row(CRAB, 3, -300, 170), {"left": 2, "time": 14.0}),
			W(SIDES, pair(BAND, 235, -150) + pair(SNEEZER, 235, 60), {"left": 3, "time": 14.0}),
			W(TOP, at(HEALER, 0, -390) + row(ROLY, 3, -280, 160)),
		], {"boss": true}),
		# 25 — the farmyard: only animals.
		S("동물농장 — 알부터 깨고, 날아오면 비켜라", [
			W(STAND, at(HEN, 0, -390) + pair(HEN, 140, -290) + row(FROG, 3, -150, 170) + pair(PIGEON, 225, -400), {"left": 3, "time": 22.0}),
			W(SIDES, pair(CRAB, 215, -80) + pair(CRAB, 215, 90), {"left": 3, "time": 14.0}),
			W(TOP, pair(MONKEY, 200, -390) + row(CHARGER, 2, -270, 200), {"left": 2, "time": 14.0}),
			W(DROP, pair(MOLE, 150, -110) + at(MOLE, 0, -220), {"time": 0.8}),
			W(BOTTOM, row(GNAT, 6, 420, 90), {"left": 3, "time": 14.0}),
			W(TOP, pair(MORTAR, 175, -405) + at(PIGEON, 0, -400) + pair(PIGEON, 90, -290), {"left": 3, "time": 14.0}),
			W(SIDES, pair(HEN, 232, -160) + pair(FROG, 235, 40)),
		]),
		# 26 — a house with thin walls: the ones from upstairs, the ones from next door, and whoever locks up.
		S("층간소음 — 위에서 쿵쾅, 옆에서 딱딱", [
			W(STAND, row(DRUMMER, 3, -260, 185) + row(SHIELD, 3, -125, 170) + pair(SHAMAN, 215, -395), {"left": 3, "time": 24.0}),
			W(SIDES, pair(CRAB, 215, -40) + pair(SNEEZER, 235, 110), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + pair(BULB, 150, -200), {"left": 3, "time": 14.0}),
			W(SIDES, pair(THIEF, 235, -140) + pair(BOMBER, 235, 60), {"time": 0.8}),
			W(DROP, block(SLIME, 4, 2, 0, -90, 112, 100), {"left": 4, "time": 14.0}),
			W(TOP, row(DRUMMER, 2, -330, 220) + row(CACTUS, 3, -210, 165)),
		]),
		# 27 — boss slot: the one who has fallen once more than the others, and got up once more.
		S("팔전구기 — 누웠을 때 끝내지 않으면 끝나지 않는다", [
			W(STAND, champ(ROLY, 0, -270, &"swift", "팔전구기", {"hp_mul": 1.6}) + row(ROLY, 3, -130, 150) + pair(MORTAR, 185, -405) + row(GRUNT, 3, -390, 100), {"left": 3, "time": 24.0}),
			W(SIDES, pair(MOLE, 232, -40), {"left": 1, "time": 12.0}),
			W(TOP, row(TRAIN, 5, -310, 100) + pair(SHIELD, 130, -190), {"left": 3, "time": 14.0}),
			W(DROP, ring(SLIME, 8, 0, -100, 205), {"left": 3, "time": 12.0}),
			W(SIDES, pair(ROLLER, 232, 40) + pair(BAND, 235, -150), {"left": 2, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + row(SPLITTER, 2, -200, 220)),
		], {"boss": true}),
		# 28 — foul weather: everything that comes down from above or lies on the floor.
		S("궂은 날 — 서 있지 마라, 고인 데는 밟지 마라", [
			W(STAND, row(CLOUD, 3, -390, 195) + block(SLIME, 4, 2, 0, -260, 110, 84) + row(SHIELD, 3, -125, 170), {"left": 4, "time": 22.0}),
			W(SIDES, pair(CHARGER, 232, -40) + pair(FROG, 235, 110), {"left": 3, "time": 14.0}),
			W(TOP, pair(SQUID, 190, -390) + row(GRUNT, 5, -270, 115), {"left": 3, "time": 14.0}),
			W(TOP, at(BANNER, 0, -270) + row(CACTUS, 3, -150, 170), {"left": 3, "time": 14.0}),
			W(SIDES, pair(MONKEY, 225, -200) + pair(BULB, 232, 30), {"left": 3, "time": 14.0}),
			W(TOP, pair(MORTAR, 180, -405) + row(ROLY, 3, -250, 160)),
		]),
		# 29 — night visitors: whoever comes from behind, from below, or with his hand in your pocket.
		S("밤손님 — 등 뒤와 발밑과 주머니를 조심해라", [
			W(STAND, pair(STALKER, 220, -150) + ring(BULB, 4, 0, -240, 105, -45) + row(GRUNT, 6, -390, 96), {"left": 4, "time": 22.0}),
			W(SIDES, pair(THIEF, 235, -180) + pair(BOMBER, 235, 60), {"left": 3, "time": 12.0}),
			W(TOP, at(DRUMMER, 0, -390) + pair(MOLE, 130, -300) + row(SLIME, 4, -180, 120), {"left": 3, "time": 14.0}),
			W(BOTTOM, at(SNIPER, 0, 425) + pair(GRUNT, 130, 425), {"time": 0.8}),
			W(SIDES, pair(BAND, 235, -60) + pair(PINWHEEL, 228, 110), {"left": 3, "time": 14.0}),
			W(TOP, at(EYE, 0, -340) + pair(STALKER, 150, -390) + row(SHIELD, 3, -210, 170), {"left": 3, "time": 14.0}),
			W(DROP, ring(SPLITTER, 4, 0, -130, 170)),
		]),
		# 30 — boss slot: the big brother's big brother, a wrestler on either hand. The end of what is designed: after this
		#      the rounds from LOOP_FROM on come again, harder.
		S("큰형님의 큰형님 — 한 놈씩, 돌면서, 끝까지", [
			W(STAND, champ(BRUTE, 0, -255, &"", "큰형님의 큰형님", {"hp_mul": 4.4, "size": 1.2}) + pair(SUMO, 180, -290) + pair(SLINGER, 80, -388) + row(SHIELD, 3, -100, 180), {"left": 3, "time": 28.0}),
			W(SIDES, pair(CHARGER, 232, 30) + pair(STALKER, 235, 170), {"left": 3, "time": 14.0}),
			W(TOP, at(HEALER, 0, -400) + at(BANNER, 0, -270) + row(GRUNT, 6, -180, 90), {"left": 4, "time": 16.0}),
			W(SIDES, pair(ROLLER, 232, -60) + pair(CACTUS, 235, 100), {"left": 3, "time": 14.0}),
			W(TOP, row(TRAIN, 5, -340, 100) + pair(ROLY, 130, -220)),
		], {"boss": true}),
	]
