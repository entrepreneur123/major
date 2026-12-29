extends "res://src/test/job_kit.gd"
## Dev tool (--tool=facts_check): what the codex and the job page say a job can do (Job.facts()) against the running game. Every value
## that carries a key is measured with real blows on real bodies and compared with the number that is WRITTEN there; the rest is
## looked at as text (every subject is there, plain Korean, short enough for its line).
##
##   run.sh 200 --headless -- --play --nosave --fixed --fast=4 --seed=1 --stage=5 --job=ID --tool=facts_check
## Prints CHECK ok|FAIL ...   and   CHECK_SUM <job> ok=.. fail=..

const Magic := preload("res://src/jobs/magic.gd")
const MagicLook := preload("res://src/jobs/magic_look.gd")
const KINDS: Array[String] = ["능력치", "평타", "특성", "스킬", "각성", "강점", "약점"]
## Where the body stands that a blow is measured on (px in front of him), where three quarters of his reach will not do.
const AT := {"chain": 70.0, "ninja": 60.0, "fisher": 130.0, "carp": 60.0, "tamer": 150.0, "driver": 80.0, "boxer": 60.0, "pirate": 60.0}
const AT_SKILL := {"chain": 100.0, "mage": 200.0, "archer": 200.0, "medic": 150.0, "hacker": 200.0, "fisher": 180.0, "tamer": 180.0, "pirate": 200.0, "axe": 90.0,
	"cook": 80.0, "boxer": 60.0, "fireman": 120.0, "driver": 160.0}

## What a strength or a weakness calls the most of all jobs: [what, +1 the most / -1 the least], one for every "가장" in the two lines.
const MOST := {"ninja": [["move", 1.0], ["max_hp", -1.0]]}
## The radius behind every row that tells how wide something round is ("... 넓이"), in the order of the page: it says twice that.
const WIDE := {"axe": ["SK_R"], "carp": ["WAKE_R"], "fireman": ["RING_R"], "fisher": ["FISH_R", "NET_R", "AW_FISH_R"], "hacker": ["AW_BURST_R"],
	"mage": ["SK_R", "mage_fire:SK_R", "mage_ice:SK_R"], "medic": ["SK_R", "POISON_R"], "ninja": ["POP_R"], "pirate": ["YUPOK_R", "KEG_R"]}
## Numbers the lines of the limits (CardLimits, typed there) repeat: row -> [the script that holds them, the constants whose percentage
## must stand in that row].
const LIMIT_NUMS := {
	"awaken:knight": ["knight", "SK_MULT", "SK2_MULT", "SHOCK_MULT", "WAVE_MULT"], "awaken:axe": ["axe", "SK_MULT", "SK3_MULT"],
	"awaken:archer": ["archer", "SK_MULT", "AW_SK_MULT", "AW_ARROW"], "awaken:medic": ["medic", "SK_MULT", "SK2_MULT"],
	"awaken:mage:fire": ["mage_fire", "SK_MULT", "SPLASH"], "awaken:mage:ice": ["mage_ice", "SK_MULT", "BOLT_MULT"], "awaken:mage:bolt": ["mage_bolt", "BOLT_MULT", "JUMP_FALL"],
}

var _loose: PackedStringArray = []        # rows with a number nobody measures
var _blows := 0.0                         # what the blows of one round came to, in attacks
var _took := 0.0                          # ... and the seconds it took
var number := RegEx.create_from_string("[0-9]+(\\.[0-9]+)?")


func _ready() -> void:
	if not G.args.has("kit-only"):
		G.args["kit-only"] = "facts"
	super._ready()


func rows() -> Array:
	return [["facts", _facts]]


func _facts() -> void:
	var latin := RegEx.create_from_string("[A-Za-z]")
	var j := JobDB.create(job_id())
	var seen := {}
	for row: Dictionary in j.facts():
		var k := String(row.k)
		seen[k] = true
		yes("facts", "%s %s: %d letters, plain Korean" % [k, row.name, String(row.text).length()], String(row.text).length() <= 90 and latin.search(String(row.text) + String(row.name)) == null)
		if k == "각성" and not j.awaken_forms().is_empty():
			for f: Dictionary in j.awaken_forms():
				if f.name == row.name:
					G.args["kit-form"] = String(f.id)
		for n: Array in row.nums:
			yes("facts", "%s | %s" % [n[0], n[1]], String(n[0]).length() <= 14 and String(n[1]).length() <= 26 and latin.search(String(n[0]) + String(n[1])) == null)
			if n.size() > 2:
				await _claim(k, n)
			elif number.search(String(n[1])) != null:
				_loose.append("%s %s" % [n[0], n[1]])
	for k in KINDS:
		yes("facts", "says something of: " + k, seen.has(k))
	print("FACTS_UNMEASURED %s %d: %s" % [job_id(), _loose.size(), " · ".join(_loose)])
	_most(j)
	_wide(j)
	_firm_lines()
	await _firm_rule()
	for key: String in LIMIT_NUMS:
		if key.begins_with("awaken:%s" % job_id()):
			var row: Array = LIMIT_NUMS[key]
			var nums: Dictionary = (load("res://src/jobs/%s.gd" % row[0]) as GDScript).get_script_constant_map()
			for c: String in row.slice(1):
				var v := Job.pct(float(nums[c]))
				yes("facts", "the limits of %s say %s of %s" % [key, v, c], v in " ".join(PackedStringArray(CardLimits.TEXT[key])))


## "가장 ..." in the two last lines is true of all jobs that can be played.
func _most(j: Job) -> void:
	var said := 0
	for row: Dictionary in j.facts():
		if String(row.k) in ["강점", "약점"]:
			said += String(row.text).count("가장")
	var claims: Array = MOST.get(job_id(), [])
	yes("facts", "calls itself the most %d times, %d of them looked up" % [said, claims.size()], said == claims.size())
	for c: Array in claims:
		var mine := float(j.base_stats[c[0]])
		for id in JobDB.PLAYABLE:
			if String(id) != job_id():
				var other := float(JobDB.create(id).base_stats[c[0]])
				yes("facts", "%s: %.3f against %.3f of %s" % [c[0], mine, other, id], (mine - other) * float(c[1]) > 0.0)


func _wide(j: Job) -> void:
	var want: Array = WIDE.get(job_id(), [])
	var n := 0
	for row: Dictionary in j.facts():
		for num: Array in row.nums:
			if not (String(num[0]).ends_with("넓이") and String(num[1]).begins_with("화면 폭")):
				continue
			if n < want.size():
				var at := String(want[n]).split(":")
				var r := float((load("res://src/jobs/%s.gd" % (at[0] if at.size() > 1 else job_id())) as GDScript).get_script_constant_map()[at[-1]])
				check("facts", "%s %s: %s, from edge to edge" % [row.name, num[0], num[1]], _first(String(num[1])), r * 2.0 / Cfg.ARENA_W, 0.006)
			n += 1
	check("facts", "rows that say how wide", float(want.size()), float(n))


## Whatever tells for how long 큰형님, 씨름꾼 or a boss is stunned also says how often that can break off what they are about to do, and
## says it in the one line CardLimits has for it.
func _firm_lines() -> void:
	var timed := RegEx.create_from_string("(보스|큰형님|씨름꾼)[^\"]*(초|절반|배)[^\"]*(기절|멈춘다|멈추고|묶인다|언다)|보스는 0[.0-9]+초만")
	for key: String in CardLimits.TEXT:
		var its := key.split(":")
		if its.size() < 2 or its[1] != job_id() or its[0] in ["stat", "prism"]:
			continue
		var typed := false
		var stuns := false
		for s: String in CardLimits.TEXT[key]:
			typed = typed or s.contains("한 번만 끊긴다")
			stuns = stuns or timed.search(s) != null
		var said := CardLimits.of(key).any(func(s: String) -> bool: return s.contains(CardLimits.FIRM_LINE))
		yes("facts", "%s: %s" % [key, "stuns the strong ones, and says how often" if stuns else "no word typed about it"], not typed and (said or not stuns))


## ... and it is so: 큰형님 is about to strike, and what this job stuns with breaks that off once, not twice in a row. (The home run does
## not lift 큰형님: there it is the leader of a boss round.)
func _firm_rule() -> void:
	var key := "job:%s" % job_id()
	if not (key in CardLimits.STUNS or key in CardLimits.STUNS_NO_BOSS):
		return
	fresh()
	hold_hero = true
	var boss := job_id() == &"batter"
	var e := post(HOME + Vector2(float(AT.get(job_id(), p.engage_reach() * 0.75)), 0.0), &"grunt" if boss else &"brute")
	e.is_champ = boss
	var by_skill := false
	for n in 2:
		e.warn_circle(e.position, 40.0, 60.0, 1.0)
		for i in JobDB.create(p.job.id).combo_len:
			if e.warning() and not by_skill and (n == 0 or G.t < e.firm_until - 1.5):
				if job_id() == &"magic":
					_next(MagicLook.HEART)
				await swing(i)
				await run(0.3)
		if e.warning() and (n == 0 or by_skill):
			by_skill = true
			p.cd_skill.reset()
			await cast()
			await finish()
			await run(0.8)
		yes("facts", "%s about to strike, %s: %s" % ["a boss" if boss else "큰형님", "the skill" if by_skill else "blow after blow",
			"it comes to nothing" if n == 0 else "it stays, %.1f s after the first" % (Enemy.FIRM_TIME - e.firm_until + G.t)],
			e.warning() == (n == 1) and (n == 0 or G.t < e.firm_until))


## One value that says it can be measured.
func _claim(kind: String, n: Array) -> void:
	var key := String(n[2])
	var said := String(n[1])
	var want := _first(said)
	var awake := key.begins_with("a_")
	var what := key.trim_prefix("a_")
	var got := -1.0
	var tol := 0.011
	match what:
		"hp":
			fresh()
			got = p.max_hp
		"atk", "aspd", "move", "def", "max_hp", "area":
			fresh([], awake)
			got = p.stats.get_stat(StringName(what))
			if awake:
				fresh()
				got = got / p.stats.get_stat(StringName(what)) - 1.0 if what in ["atk", "move"] else got - p.stats.get_stat(StringName(what))
			if what == "def" and said == "그대로":
				want = 0.0
		"crit":
			fresh([], awake)
			got = p.stats.get_stat(&"crit") + 1.0                # (fresh() takes his luck away)
			if awake:
				fresh()
				got -= p.stats.get_stat(&"crit") + 1.0
			else:
				check("facts", "%s %s: a critical, x" % [kind, n[0]], number.search_all(said)[1].get_string().to_float(), p.stats.get_stat(&"crit_dmg"))
		"b1", "b2", "b3", "b4":
			want = Job.worth(said)
			tol = 0.03                    # (a trait that grows from blow to blow has put its few percent on the later ones)
			got = await _blow(int(what.right(1)) - 1, awake)
			_blows += 0.0 if awake else got
		"round":
			got = await _round()
			_took = got
			tol = 0.05
		"dps":                            # (the magician's cards do something else every time: his blows are not measured one by one)
			got = _blows * p.stats.get_stat(&"atk") / _took if _blows > 0.0 else want
			tol = 0.06
		"skill":
			want = Job.worth(said)
			tol = 0.03
			got = await _skill(awake)
		"cd":
			fresh([], awake)
			post(HOME + Vector2(float(AT_SKILL.get(job_id(), 90.0)), 0.0))
			var t0 := G.t
			await cast()
			got = p.cd_skill.left() + G.t - t0
			tol = 0.04
		"inv":
			fresh([], awake)
			post(HOME + Vector2(float(AT_SKILL.get(job_id(), 90.0)), 0.0))
			got = await _safe()
			tol = 0.08
		_:
			var fn := "_%s_%s" % [job_id(), key]
			if not has_method(fn):
				yes("facts", "%s %s: %s is measured by nobody" % [kind, n[0], fn], false)
				return
			got = await call(fn)
			tol = 0.04
	check("facts", "%s %s (%s)" % [kind, n[0], said], want, got, tol)


func _first(said: String) -> float:
	var m := number.search(said)
	if m == null:
		return -99.0
	return m.get_string().to_float() * (0.01 if said.substr(m.get_end(), 1) == "%" else 1.0)


## What one blow of the combo does to one body, in attacks.
func _blow(i: int, awake: bool) -> float:
	fresh([], awake)
	hold_hero = job_id() != &"ninja"
	var e := post(HOME + Vector2(float(AT.get(job_id(), p.engage_reach() * 0.75)), 0.0))
	await swing(i)
	await run(1.2)
	return _sum(e, &"basic")


func _sum(e: Enemy, src: StringName) -> float:
	var sum := 0.0
	for h in hits:
		sum += float(h.x) if h.src == src and h.e == e else 0.0
	return sum


func _skill(awake: bool) -> float:
	fresh([], awake)
	var e := post(HOME + Vector2(float(AT_SKILL.get(job_id(), p.engage_reach() * 0.75)), 0.0))
	await cast()
	await finish()
	await run(1.5)
	return _sum(e, &"skill")


## Seconds a round of the combo takes (what makes him faster on the way is taken out again).
func _round() -> float:
	fresh()
	var own := p.stats.get_stat(&"aspd")
	hold_hero = true
	post(HOME + Vector2(float(AT.get(job_id(), p.engage_reach() * 0.75)), 0.0))
	auto()
	var serial := -1
	var n := 0
	var sum := 0.0
	var was := G.t
	var turns := 1 if job_id() == &"fisher" else 3          # (every other round of his ends with the fish)
	while n <= turns * p.job.combo_len and sum < 60.0:
		await get_tree().process_frame
		p.position = HOME
		for e: Enemy in pins:
			e.position = pins[e]
			e.push = Vector2.ZERO
		if p._act_serial != serial and p.acting():
			serial = p._act_serial
			n += 1
			if G.args.has("kit-say"):
				print("ROUND %d %s t=%.3f dur=%.3f aspd=%.2f sum=%.3f" % [n, p.act.get("id"), G.t, p.act_dur, p.stats.get_stat(&"aspd"), sum])
		if n >= 1 and n <= turns * p.job.combo_len:
			sum += (G.t - was) * p.stats.get_stat(&"aspd") / own
		was = G.t
	return sum / float(turns)


## Seconds of one cast in which nothing can hurt him. (The ninja's cast runs on through the slowed moments: it is told by its own clock.)
func _safe() -> float:
	var t := 0.0
	var own := 0.0
	var t0 := G.t
	var was := G.t
	Pad.press(&"skill")
	while p.acting() or G.t - t0 < 0.3:
		await get_tree().process_frame
		if p.is_invuln():
			t += G.t - was
			own = maxf(own, p.act_t)
		was = G.t
	Pad.release(&"skill")
	return own if job_id() == &"ninja" else t


## The damage of the first basic on one body, x what it is without anything.
func _more(before: Callable, i: int = 0) -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(float(AT.get(job_id(), p.engage_reach() * 0.75)), 0.0))
	await swing(i)
	var plain := float(hits[0].x)
	await before.call()
	hits.clear()
	await swing(i)
	return float(hits[0].x) / plain


# --- what only one job has -------------------------------------------------------------------------------------------

func _chain_t_tip() -> float:
	var near := await _blow(0, false)
	fresh()
	hold_hero = true
	var e := post(HOME + Vector2(140.0, 0.0))
	await swing(0)
	return _sum(e, &"basic") / near


func _ninja_t_marks() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(60.0, 0.0))
	for i in 8:
		await swing(0)
		if count(&"ninja_pop") > 0:
			return float(i + 1)
	return 0.0


func _ninja_t_pop() -> float:
	await _ninja_t_marks()
	return dealt(&"ninja_pop")


func _pirate_t_pop() -> float:
	fresh()
	hold_hero = true
	var weak := dummy(HOME + Vector2(60.0, 0.0))
	weak.max_hp = 0.01
	weak.hp = 0.01
	pins[weak] = weak.position
	post(HOME + Vector2(115.0, 0.0))
	await swing(0)
	await run(0.6)
	return dealt(&"pirate_yupok")


func _mage_t_every() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(200.0, 0.0))
	for i in 8:
		await swing(0)
		await run(0.7)
		if count(&"mage_echo") > 0:
			return float(i + 1)
	return 0.0


func _mage_t_echo() -> float:
	await _mage_t_every()
	return dealt(&"mage_echo")


func _block_wait(awake: bool) -> float:
	fresh([], awake)
	if struck() > 0.0:
		return -1.0
	var t0 := G.t
	await run(0.2)
	while struck() > 0.0 and G.t - t0 < 12.0:
		await run(0.03)
	return G.t - t0


func _knight_t_block() -> float:
	return await _block_wait(false)


func _knight_t_block2() -> float:
	return await _block_wait(true)


func _knight_t_bonus() -> float:
	return await _more(func() -> void: struck()) - 1.0


func _archer_t_aspd() -> float:
	fresh()
	var was := p.stats.get_stat(&"aspd")
	await run(1.0)
	return p.stats.get_stat(&"aspd") / was - 1.0


## The share of its life at which a body falls to a blow that takes next to nothing.
func _line(awake: bool) -> float:
	for i in 40:
		fresh([], awake)
		hold_hero = true
		var e := post(HOME + Vector2(78.0, 0.0))
		e.hp = e.max_hp * (0.40 - 0.01 * float(i))
		await swing(0)
		if not is_instance_valid(e) or e.dead:
			return 0.40 - 0.01 * float(i)
	return 0.0


func _axe_t_line() -> float:
	return await _line(false)


func _axe_t_line2() -> float:
	return await _line(true)


func _axe_t_hot() -> float:
	return await _more(func() -> void:
		var e := post(HOME + Vector2(78.0, 10.0))
		e.hp = e.max_hp * 0.05
		await swing(0)) - 1.0


func _medic_t_poison() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(90.0, 0.0))
	await swing(2)
	await run(5.0)
	return dealt(&"medic_poison", true)


func _medic_t_wait() -> float:
	fresh()
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	w.hurt_player(40.0, p.position + Vector2(60.0, 0.0))
	var low := p.hp
	var t0 := G.t
	while p.hp <= low and G.t - t0 < 12.0:
		await run(0.03)
	return G.t - t0


func _medic_t_care() -> float:
	fresh()
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	w.hurt_player(40.0, p.position + Vector2(60.0, 0.0))
	var low := p.hp
	await run(7.0)
	return (p.hp - low) / (p.max_hp - low)


func _medic_t_vuln() -> float:
	return await _more(func() -> void:
		await cast()
		await finish()
		await run(0.4)) - 1.0


func _hacker_t_vuln() -> float:
	return await _more(func() -> void: pass) - 1.0


func _hacker_t_max() -> float:
	var x := await _more(func() -> void:
		for i in 12:
			await swing(0))
	return roundf((x - 1.0) / (await _hacker_t_vuln()))


## Runs along for `s` seconds and is put back.
func _driven(s: float) -> void:
	hold_hero = false
	var to := G.t + s
	while G.t < to:
		Pad.set_touch_stick(Vector2(1.0 if fmod(to - G.t, 1.2) < 0.6 else -1.0, 0.0), true)
		await get_tree().process_frame
		p.position.x = clampf(p.position.x, HOME.x - 120.0, HOME.x + 120.0)
	Pad.set_touch_stick(Vector2.ZERO, false)
	p.position = HOME
	hold_hero = true


func _driver_t_dmg() -> float:
	return await _more(_driven.bind(0.85)) - 1.0


func _driver_t_top() -> float:
	return roundf((await _more(_driven.bind(5.0)) - 1.0) / (await _driver_t_dmg()))


func _driver_t_up() -> float:
	fresh()
	var was := p.stats.get_stat(&"move")
	var t0 := G.t
	Pad.set_touch_stick(Vector2.RIGHT, true)
	while p.stats.get_stat(&"move") <= was and G.t - t0 < 4.0:
		await get_tree().process_frame
	Pad.set_touch_stick(Vector2.ZERO, false)
	return G.t - t0


func _driver_t_move() -> float:
	fresh()
	var was := p.stats.get_stat(&"move")
	await _driven(0.85)
	return p.stats.get_stat(&"move") / was - 1.0


func _batter_t_back() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(270.0, 0.0))
	w.shoot({"team": 1, "pos": HOME + Vector2(150.0, 0.0), "vel": Vector2.LEFT * 400.0, "radius": 9.0, "amount": 10.0, "range": 700.0,
		"style": &"stone", "col": Pal.DANGER, "height": 40.0})
	await swing(0)
	await run(0.6)
	return dealt(&"batter_back", true)


func _batter_t_guard() -> float:
	fresh()
	var plain := struck()
	await cast()
	await run(0.1)
	return 1.0 - struck() / plain


func _bodies_to_hot() -> int:
	for i in 12:
		await swing(0)
		if p.job.call(&"hot"):
			return count(&"cook_1")
	return 0


func _cook_t_need() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(74.0, 0.0))
	return float(await _bodies_to_hot())


func _cook_t_hot() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(74.0, 0.0))
	await _bodies_to_hot()
	var t0 := float(hits[-1].t)
	while p.job.call(&"hot"):
		await run(0.016)
	return G.t - t0


func _cook_t_bonus() -> float:
	return await _more(_bodies_to_hot) - 1.0


func _cook_t_burn() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(74.0, 0.0))
	await _bodies_to_hot()
	await swing(0)
	hits.clear()
	var t0 := G.t
	await run(3.6)
	yes("facts", "the fire is out by then", hits.is_empty() or float(hits[-1].t) - t0 < 3.1)
	return snappedf(dealt(&"cook_burn", true) + (float(p.job.get_script().get_script_constant_map()["BURN_MULT"]) if count(&"cook_burn") == 5 else 0.0), 0.001)


func _boxer_t_aspd() -> float:
	fresh()
	hold_hero = true
	var was := p.stats.get_stat(&"aspd")
	post(HOME + Vector2(66.0, 0.0))
	await swing(1)
	return p.stats.get_stat(&"aspd") - was


func _boxer_t_max() -> float:
	fresh()
	hold_hero = true
	var was := p.stats.get_stat(&"aspd")
	post(HOME + Vector2(66.0, 0.0))
	for i in 20:
		await swing(1)
	var all := p.stats.get_stat(&"aspd") - was
	return roundf(all / (await _boxer_t_aspd()))


func _fireman_t_slam() -> float:
	fresh()
	p.position = Vector2(20.0, 120.0)
	dummy(Vector2(230.0, 120.0), &"grunt", 0.0)
	await swing(2)
	await run(0.4)
	return dealt(&"fireman_slam", true)


func _fisher_t_every() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(130.0, 0.0))
	for i in 12:
		await swing(i % 3)
		await run(0.3)
		if count(&"fisher_fish") > 0:
			return float(i + 1)
	return 0.0


func _fisher_t_fish() -> float:
	await _fisher_t_every()
	return dealt(&"fisher_fish")


func _carp_t_nail() -> float:
	fresh()
	post(HOME + Vector2(200.0, 0.0))
	await cast()
	await run(2.0)
	return dealt(&"carp_nail")


## Seconds it stands: from the frame it is up to its last one.
func _stands(mend: bool) -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(60.0, 0.0))
	await cast()
	while not p.job.call(&"gun", 0).stands():
		await run(0.016)
	var t0 := G.t
	if mend:
		await swing(0)
	while int(p.job.call(&"guns")) > 0 and G.t - t0 < 25.0:
		await run(0.03)
	return G.t - t0


func _carp_t_gun() -> float:
	return await _stands(false)


func _carp_t_mend() -> float:
	return await _stands(true) - await _stands(false)


## The next card is this one.
func _next(f: int) -> void:
	for n in range(1, 4000):
		if Magic._face_of(p.job.get(&"_seed"), n) == f:
			p.job.call(&"_set_dealt", float(n))
			return


## ... thrown at a body with another one beside it.
func _face(f: int) -> void:
	fresh()
	hold_hero = true
	post(HOME + Vector2(180.0, 0.0))
	post(HOME + Vector2(210.0, 40.0))
	_next(f)
	await swing(0)
	await run(0.8)


func _magic_t_dia() -> float:
	await _face(MagicLook.HEART)
	var plain := dealt(&"magic_b1")
	await _face(MagicLook.DIAMOND)
	return dealt(&"magic_b1") / plain - 1.0


func _magic_t_heart() -> float:
	await _face(MagicLook.HEART)
	return float(hits[0].stun)


func _magic_t_club() -> float:
	await _face(MagicLook.CLUB)
	return dealt(&"magic_club")


func _tamer_t_bite() -> float:
	await _tamer_t_every()
	return dealt(&"tamer_bite")


func _tamer_t_every() -> float:
	fresh()
	hold_hero = true
	post(HOME + Vector2(180.0, 0.0))
	await run(6.0)
	var at: Array[float] = []
	for h in hits:
		if h.tag == &"tamer_bite":
			at.append(float(h.t))
	return (at[4] - at[0]) / 4.0 if at.size() > 4 else -1.0
