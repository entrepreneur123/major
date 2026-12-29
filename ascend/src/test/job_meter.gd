extends "res://src/test/job_kit.gd"
## Dev tool (--tool=job_meter): how strong is a job, and what is one of its own cards worth to it? Two looks at the same hero, who
## carries the same few ordinary cards whatever his job is (LOAD) and is awakened from stage 13 on:
##   dummies   20 s in front of one body and of five that stand still: his damage a second, the skill used whenever it is ready
##   fights    the bot plays the real formation of that stage again and again and cannot die (he is filled up): how long it took, and
##             how many of his lives it cost. This is what carries a run: health comes back only through cards.
##
##   run.sh 900 --headless -- --bot --bot-undying --tool=job_meter --play --nosave --fixed --fast=8 --land=1 --seed=1 --stage=5 --job=ID
##     --jm-stages=5,12,20,35   the stages (default)          --jm-reps=6    fights each (default)       --bot-skill=0.7
##     --jm-each=traits         besides the bare job: every one of its job-only augments alone, all of them ("all") too
##     --jm-each=set            the bare job and all of them together only: "by" says what each of them added to the damage (Tally)
##     --jm-only-v=a,b          of the single ones only these
##     --jm-each=legacies       this job's three legacies, carried by --kit-host (default chain; the knight for the chain)
##     --jm-cards=a,b           these on top of everything (ids as in job_kit.fresh)            --jm-only=dummies | fights
## Prints one line each:  JM {"job","v","stage","one","five","sec","lives","sec_se","lives_se","late","n","hp","by","of"}
## (by: % of all other damage, of: % of all damage)
## tools/jobs_table.py turns them into tables.

const LOAD: Array[String] = ["stat:atk:1", "stat:hp:1", "stat:skill:1", "stat:aspd:1", "stat:def:1", "stat:crit:1"]
const LATE := 119.5

var bot: Node = null


func _ready() -> void:
	super._ready()
	process_priority = 900


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	w = G.world
	p = w.player
	d = w.director
	bot = G.bot_node
	var vs: Array = [["", []]]
	var each := String(G.args.get("jm-each", ""))
	var some: Array = String(G.args.get("jm-only-v", "")).split(",", false)
	var main := job_id()
	if each in ["traits", "set"]:
		var all: Array = []
		for t: Dictionary in JobDB.create(main).traits():
			if each == "traits" and (some.is_empty() or some.has(String(t.id))):
				vs.append([String(t.id), [String(t.id)]])
			all.append(String(t.id))
		if some.is_empty():
			vs.append(["all", all])
	elif each == "legacies":
		main = StringName(host)
		for l: Dictionary in JobDB.create(job_id()).legacies():
			if some.is_empty() or some.has(String(l.id)):
				vs.append([String(l.id), ["legacy:%s:%s" % [job_id(), l.id]]])
	var plus: Array = String(G.args.get("jm-cards", "")).split(",", false)
	var part := String(G.args.get("jm-only", ""))
	for s: String in String(G.args.get("jm-stages", "5,12,20,35")).split(",", false):
		for v: Array in vs:
			var row := {"job": String(job_id()), "v": v[0], "stage": int(s), "one": 0.0, "five": 0.0}
			var cards: Array = load_of(int(s)) + plus + v[1]
			if part != "fights":
				bot.process_mode = Node.PROCESS_MODE_DISABLED
				G.fast = 1                                # (the bodies are held in place once a frame)
				row.one = await _stand(cards, int(s) >= 13, 1, main)
				row.five = await _stand(cards, int(s) >= 13, 5, main)
			if part != "dummies":
				bot.process_mode = Node.PROCESS_MODE_INHERIT
				G.fast = maxi(1, int(G.args.get("fast", "1")))
				row.merge(await _fights(cards, int(s), main), true)
			print("JM ", JSON.stringify(row))
	print("JM_DONE")
	get_tree().quit()


## The ordinary cards a run has by then: one for every ordinary hand up to this stage.
static func load_of(stage: int) -> Array:
	var out: Array = []
	for s in range(1, stage + 1):
		if Cfg.round_for(s) == Cfg.Round.STAT:
			out.append(LOAD[out.size() % LOAD.size()])
	return out


## Damage a second on `n` bodies that stand in front of him.
func _stand(cards: Array, awake: bool, n: int, main: StringName) -> float:
	fresh(cards, awake, main)
	var r := _near()
	for i in n:
		post(HOME + Vector2(r, 0.0).rotated((float(i) - float(n - 1) * 0.5) * 0.42))
	hold_hero = true
	auto()
	var t0 := G.t
	while G.t - t0 < 20.0:
		if p.cd_skill.left() <= 0.0 and p.act.get("kind", &"") != &"skill":
			await cast()
		if not p.sub_skill.is_empty() and p.cd_sub.left() <= 0.0 and p.act.get("kind", &"") not in [&"skill", &"sub"]:
			await cast(&"sub")
		await run(0.05)
	var sum := 0.0
	for h in hits:
		sum += float(h.x)
	return snappedf(sum * p.atk() / (G.t - t0), 0.1)


## How far off the bodies stand: near enough for the shortest of his blows (he is held in place here and cannot step in), as far as a
## job that throws or swings a chain stands anyway.
func _near() -> float:
	var c: Dictionary = p.job.get_script().get_script_constant_map()
	var blows: Array = c.get("REACH", c.get("S_REACH", []))
	return float(blows.min()) * 0.8 if not blows.is_empty() else minf(p.engage_reach() * 0.8, 150.0)


func _fights(cards: Array, stage: int, main: StringName) -> Dictionary:
	var ts: Array[float] = []
	var ls: Array[float] = []
	var late := 0
	var by := {}                                       # what each job-only augment did of the damage, over all fights
	var of := {}                                       # ... and what every kind of blow did (its tag; what a dying body had not left counts too)
	for rep in int(G.args.get("jm-reps", 6)):
		G.seed_base = int(G.args.get("seed", "1")) * 1000 + rep
		fresh(cards, stage >= 13, main)
		auto()
		p.stats.add_base(&"crit", 1.0)                 # (fresh() took the luck out: a fight has it)
		p.refresh_stats()
		p.hp = p.max_hp
		p.on(&"fatal", func(_h: Hit) -> bool:
			p.hp = p.max_hp
			bot.set(&"_last_hp", p.max_hp)
			return true, &"jm")
		bot.rewind()                                   # (fresh() set the world clock back: else his thumb stays off the skill until the old time)
		bot.set(&"_esc_t", -9.0)
		bot.set(&"_hooked", false)
		bot.set(&"_last_hp", p.max_hp)
		bot.set(&"_last_max", p.max_hp)
		(bot.get(&"_rng") as RandomNumberGenerator).seed = G.seed_base * 2 + 31337
		var was := float(bot.get(&"_dmg_taken")) - float(bot.get(&"_healed"))
		d._resume = {"picked": true}
		d._begin_stage(stage)
		while d.phase != Director.Phase.CLEAR and not p.dead and d.phase != Director.Phase.DEAD:
			await get_tree().process_frame
		late += 1 if p.dead or d.stage_time >= LATE else 0
		ts.append(d.stage_time)
		ls.append((float(bot.get(&"_dmg_taken")) - float(bot.get(&"_healed")) - was) / p.max_hp)      # (what he healed himself is taken off)
		p.dead = false
		for h in hits:
			of[String(h.tag)] = float(of.get(String(h.tag), 0.0)) + float(h.x)
		for k: StringName in Tally.now:
			by[String(k)] = float(by.get(String(k), 0.0)) + float(Tally.now[k])
	var own := {}
	var rest := 0.0
	for k: String in by:
		if k.begins_with("trait:"):
			own[k.get_slice(":", 2)] = by[k]
		else:
			rest += float(by[k])
	for k: String in own:
		own[k] = snappedf(100.0 * float(own[k]) / maxf(rest, 1.0), 0.1)
	var all := 0.0
	for k: String in of:
		all += float(of[k])
	for k: String in of:
		of[k] = snappedf(100.0 * float(of[k]) / maxf(all, 0.01), 0.1)
	return {"by": own, "of": of, "sec": snappedf(_mean(ts), 0.1), "lives": snappedf(_mean(ls), 0.0001), "sec_se": snappedf(_err(ts), 0.1), "lives_se": snappedf(_err(ls), 0.0001),
		"late": late, "n": ts.size(), "hp": int(p.max_hp)}


static func _mean(a: Array[float]) -> float:
	var s := 0.0
	for x in a:
		s += x
	return s / float(maxi(a.size(), 1))


static func _err(a: Array[float]) -> float:
	var m := _mean(a)
	var s := 0.0
	for x in a:
		s += (x - m) * (x - m)
	return sqrt(s / float(maxi(a.size() - 1, 1)) / float(maxi(a.size(), 1)))
