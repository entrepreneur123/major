extends Node
## Dev tool (--tool=cards_meter): WHAT IS EVERY CARD WORTH IN A REAL FIGHT? It deals one real round after another (the
## stage's own formation, the bot as the player), each time to a hero who has what a run has by then and, on top, the
## cards to be measured, and writes one line per card and round. Same seed = same hero, same formation, same dice.
##   run.sh 3000 --headless -- --tool=cards_meter --play --nosave --bot --botui --fixed --fast=64 --stage=5 --job=chain
##        --cm-list=/path/list.txt --cm-out=/path/out.csv
##   run.sh 400 ... --cm-band=stat   or   --cm-band=prism      = THE CHECK: a short list of its own (see BAND), prints CHECK_SUM
## A line of the list:  <cards> <job> <stage> <seed>   e.g.  stat:near:1+stat:slow:1+prism:twin ninja 9 3
##   `none` = without a card. Several cards are measured in ONE round: the damage of each is booked by itself (Tally), and
##   so is what each takes off a blow. For what cannot be booked (speed, time won) the lists mix the cards at random, and
##   tools/cards_audit.py, which writes the lists, runs them and makes the table, solves for each card's own part.
##   `stat:aspd:1*4` = four copies at once: what a card adds to speed or reach is small against the luck of a fight, four of
##   them are not (the table divides by four again).
##
## A line of the output is key=value, comma separated. The card's own:
##   mine = health the enemies lost booked under it (Tally)     on = his hits that it made harder     struck = its own hits
##   saved = health it took off blows, in shares of his maximum     sat = blows it took something off     fired = prism_count
## and of the whole round:
##   with = everything that was measured in it     t = seconds the fight took     dead = 1: he fell or the time ran out
##   dealt = health the enemies lost     basic skill own cards = ... under the basic attack, the skill, his trait and the rest
##   lost = health blows took from him, shield included, in shares of his maximum      hits = blows that landed
##   healed = health that came back (shares)     shield = what shields swallowed (shares)     asked = his hits
##   casts = skills used     back = seconds of cooldown given back     wait = ... the casts cost
##   foe = enemy-seconds on the field     held = ... of them stunned, staring or fooled     slow = ... slowed
##   safe = seconds nothing could hurt him (the beat after a blow aside)     move = seconds he was running

## THE BAND (--cm-band). The yardstick is 공격력 강화 of the same tier. Over the 36 rounds a card of the long lists an ordinary attack
## card has to add 60 .. 140 % of what the yardstick adds, a prism at least 150 %. The check plays 12 rounds a card, and anything that
## changes in the fights changes those rounds: a card of 5.7 % has come out at 2.6 % in them. So its limits are a little wider than the
## band, and a card that falls out of them plays 24 rounds more before it is judged (_second_look). It finds the card that does
## nothing any more and the one that runs away; the fine tuning is tools/cards_audit.py's.
const BAND_STAT := [0.45, 1.50]
const BAND_PRISM := [1.00, 5.00]
const BAND_HELP := [0.30, 1.50]                         # a card that brings time or room as well (HELPERS): less damage will do
const BAND_SAVE := [0.03, 0.20]                         # share of the blows' damage an ordinary guard card takes off (some 25 blows in all)
const BAND_WALL := 0.30                                 # ... and a guarding prism at least
const BAND_JOBS: Array[StringName] = [&"ninja", &"archer", &"axe", &"tamer"]
const BAND_STAGES: Array[int] = [9, 19, 35]
## Nobody books what these are worth (speed, reach, time, health, somebody who must draw a ring): the table of tools/cards_audit.py says.
const NOT_BOOKED: Array[StringName] = [&"aspd", &"still", &"wave", &"charge", &"frenzy", &"loop"]
const GUARDS: Array[StringName] = [&"cover", &"crowd", &"stand", &"rps", &"balloon"]
const HELPERS: Array[StringName] = [&"chain", &"recast", &"prompt", &"close", &"killrun", &"slow"]
const WALLS: Array[StringName] = [&"barrier", &"guards", &"umbrella", &"tab"]

const LIFE: Array[float] = [1.0, 0.75, 0.55]            # the health he comes in with, by seed (nobody is healed between rounds)
const SKILL: Array[float] = [0.7, 0.35, 0.5]            # how good the player is, by seed
const LOW := 0.22                                       # under this he is filled up to FILL: nobody dies in a measurement
const FILL := 0.6
const STAR_WALK := 1.5                                  # the bot does not look for the star of 별 줍기: so long after it fell he has it
## The prisms and plain cards a hero of the later stages already has.
const HAS_PRISM: Array[StringName] = [&"twin", &"thunder", &"headstart", &"orbit", &"focus", &"bird", &"hammer", &"runup", &"rope"]
const HAS_STAT: Array[StringName] = [&"atk", &"aspd", &"crit", &"skill", &"hp", &"proc", &"def", &"atk", &"wave", &"hunt"]

var _list: PackedStringArray
var _out: FileAccess = null
var _w: World
var _p: Player
var _d: Director
var _on := false
var _line := PackedStringArray()
var _cards := PackedStringArray()       # what is measured in this round
var _s := {}
var _hp := 0.0
var _sh := 0.0
var _done := 0
var _next := false
var _band := ""
var _looked := false                    # the cards out of the band had their second look
var _part := {}                         # card -> [sum of its shares of the damage, rounds, health it took off blows, health they still took]


class Tick extends Node2D:
	var dead: bool = false
	var host: Node

	func tick(dt: float) -> void:
		host.call(&"step", dt)


## Counts what a cooldown is given back.
class Spy extends Cooldown:
	var back := 0.0
	var spent := 0.0

	func start(seconds: float, floor_sec: float = 0.0) -> void:
		spent += seconds
		super.start(seconds, floor_sec)

	func refund(seconds: float) -> void:
		var was := maxf(ready_at, G.t)
		super.refund(seconds)
		back += maxf(0.0, was - maxf(ready_at, G.t))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	_band = String(G.args.get("cm-band", ""))
	if _band != "":
		_list = _band_list()
	var f := FileAccess.open(String(G.args.get("cm-list", "")), FileAccess.READ) if _band == "" else null
	if f != null:
		_list = f.get_as_text().split("\n", false)
	elif _band == "":
		push_error("cards_meter: no list")
		get_tree().quit(1)
		return
	var path := String(G.args.get("cm-out", ""))
	if path != "":
		_out = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		_out.seek_end()
	await get_tree().process_frame
	await get_tree().process_frame
	_next = true


func _process(_dt: float) -> void:
	if _next:
		_next = false
		_deal()


## Every card once in every cell (job x stage), eight ordinary ones or four prisms in a round; 공격력 강화 is in it as well.
func _band_list() -> PackedStringArray:
	var ids: Array[String] = []
	if _band == "prism":
		for d in Prisms.LIST:
			ids.append("prism:%s" % d.id)
	else:
		for d in Deck.cards():
			ids.append("stat:%s:1" % d.id)
	var size := 4 if _band == "prism" else 8
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var out := PackedStringArray()
	for job in BAND_JOBS:
		for k in BAND_STAGES.size():
			var heap := ids.duplicate()
			for i in range(heap.size() - 1, 0, -1):
				var j := r.randi() % (i + 1)
				var was: String = heap[i]
				heap[i] = heap[j]
				heap[j] = was
			for i in range(0, heap.size(), size):
				var some := PackedStringArray(heap.slice(i, i + size))
				if i == 0 and _band == "prism":
					some.append("stat:atk:1")
				out.append("%s %s %d %d" % ["+".join(some), job, BAND_STAGES[k], k])
	return out


## [what the card is worth, the least and the most it may be worth], or [] when nobody books it.
func _worth(card: String) -> Array:
	var id := StringName(card.get_slice(":", 1))
	var sum: Array = _part[card]
	if id in GUARDS or id in WALLS:
		var v := float(sum[2]) / maxf(float(sum[2]) + float(sum[3]), 0.001)
		return [v, BAND_WALL, 1.0] if id in WALLS else [v, BAND_SAVE[0], BAND_SAVE[1]]
	if id in NOT_BOOKED or not id in HELPERS and String(G.dir.deck.debug_card(card, _p).group) != "공":
		return []
	var band: Array = BAND_PRISM if card.begins_with("prism:") else (BAND_HELP if id in HELPERS else BAND_STAT)
	return [_adds(card) / _adds("stat:atk:1"), band[0], band[1]]


func _adds(card: String) -> float:
	var a := float(_part[card][0]) / float(_part[card][1])
	return a / maxf(1.0 - a, 0.01)


## Cards that fell out of the band in their 12 rounds play 24 more, on other seeds, beside the yardstick.
func _second_look() -> void:
	_looked = true
	var out := PackedStringArray()
	for card: String in _part:
		var w := _worth(card)
		if not w.is_empty() and (w[0] < w[1] or w[0] > w[2]):
			print("CARDS_METER %s: %.3f after %d rounds, looked at again" % [card, w[0], int(_part[card][1])])
			out.append(card)
	for i in range(0, out.size(), 4):
		var some := out.slice(i, i + 4)
		some.append("stat:atk:1")
		for job in BAND_JOBS:
			for k in BAND_STAGES.size():
				for more in [3, 6]:
					_list.append("%s %s %d %d" % ["+".join(some), job, BAND_STAGES[k], k + more])


func _judge() -> void:
	var good := 0
	var bad := 0
	var left := 0
	for card: String in _part:
		var w := _worth(card)
		if w.is_empty():
			left += 1
		elif w[0] >= w[1] and w[0] <= w[2]:
			good += 1
		else:
			bad += 1
			print("CHECK FAIL %s: %.3f, allowed %.3f .. %.3f" % [card, w[0], w[1], w[2]])
	print("CHECK_SUM band=%s yardstick=+%.1f%% judged=%d by_table=%d ok=%d fail=%d" % [_band, _adds("stat:atk:1") * 100.0, good + bad, left, good, bad])


func _deal() -> void:
	if _done >= _list.size() and _band != "" and not _looked:
		_second_look()
	if _done >= _list.size():
		if _out != null:
			_out.close()
		print("CARDS_METER %d rounds" % _done)
		if _band != "":
			_judge()
		get_tree().quit()
		return
	_line = _list[_done].split(" ", false)
	_done += 1
	_cards = PackedStringArray() if _line[0] == "none" else _line[0].split("+")
	var stage := int(_line[2])
	var sd := int(_line[3])
	_w = G.world
	_d = G.dir
	_p = _w.player
	_s = {}
	G.args["seed"] = str(sd)
	G.seed_base = sd * 7919 + stage * 131 + hash(_line[1]) % 1000
	G.rng.seed = G.seed_base + 7
	_d._reset()
	_p.cd_skill = Spy.new()
	_p.cd_sub = Spy.new()
	_build(StringName(_line[1]), stage)
	for card in _cards:
		var was := {}
		for ev: StringName in _p._hooks:
			was[ev] = (_p._hooks[ev] as Array).duplicate()
		for i in maxi(1, int(card.get_slice("*", 1)) if card.contains("*") else 1):
			_give(card.get_slice("*", 0), stage)
		_listen(was, card)
	_p.on(&"pre_hit", func(_h: Hit, _e: Enemy) -> void: _add("asked", 1.0), &"meter")
	_p.on(&"hit", func(h: Hit, _e: Enemy) -> void: _add("struck:" + String(h.tag), 1.0), &"meter")
	_p.hp = _p.max_hp * LIFE[sd % LIFE.size()]
	_hp = _p.hp
	_sh = _p.shield
	G.args["bot-skill"] = str(SKILL[sd % SKILL.size()])
	G.bot_node.call(&"_init_skill")
	G.bot_node.call(&"rewind")
	_p.on(&"hurt", _on_hurt, &"meter")
	_p.on(&"skill", func(_k: StringName) -> void: _add("casts", 1.0), &"meter")
	_p.on(&"stage_clear", func(_n: int) -> void: _finish(false), &"meter")
	_p.on(&"fatal", func(_h: Hit) -> bool: return true, &"meter")       # (step() fills him up again)
	_on = true
	_d._resume = {"picked": true}
	_d._begin_stage(stage)
	var t := Tick.new()
	t.host = self
	_w.add_extra(t)


## What a run has by this stage: the job, a legacy, an own augment every 8 stages, the awakening, plain cards, prisms. The choice
## hangs on the seed alone, never on the card that is measured.
func _build(job: StringName, stage: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = G.seed_base + 11
	_give("job:%s" % job, 1)
	var jobs := JobDB.playable().filter(func(j: StringName) -> bool: return j != job)
	var from: StringName = jobs[r.randi() % jobs.size()]
	var legs := _d.deck._legacies_of(from, _p)
	_give(String(legs[r.randi() % legs.size()].id), 3)
	var n_trait := (stage + 1) / 8
	for i in n_trait:
		var own := _d.deck._trait_cards(_p)
		if not own.is_empty():
			_give(String(own[r.randi() % own.size()].id), 7 + i * 8)
	if stage >= 13:
		_d._set_form(_p, "")
		_p.job.awaken(_p)
		_p.awakened = true
		_p.refresh_stats()
	var n_stat := {8: 1, 9: 1, 10: 2}.get(stage, 2 if stage < 17 else 3 if stage < 21 else 8) as int
	for i in n_stat:
		var k := i + int(r.randi() % 2)
		while _measured("stat:%s:1" % HAS_STAT[k % HAS_STAT.size()]):       # (his copies would be booked as the measured one)
			k += 1
		_give("stat:%s:%d" % [HAS_STAT[k % HAS_STAT.size()], 1 if stage < 30 else 2 - i % 2], 5)
	var at := r.randi() % HAS_PRISM.size()
	var n_prism := 0 if stage < 11 else 1 if stage < 25 else 3
	for card in _cards:
		n_prism -= int(card.begins_with("prism:"))      # (what is measured takes the place of what he would have)
	for i in HAS_PRISM.size():
		var id := "prism:%s" % HAS_PRISM[(at + i * 2) % HAS_PRISM.size()]
		if n_prism > 0 and not id in _cards:
			n_prism -= 1
			_give(id, 11)


func _measured(id: String) -> bool:
	for card in _cards:
		if card.get_slice("*", 0) == id:
			return true
	return false


func _give(id: String, at: int) -> void:
	var c := _d.deck.debug_card(id, _p)
	if c.is_empty():
		push_error("cards_meter: unknown card '%s'" % id)
		return
	_d._apply_card(c, at)


## Puts an ear on every hook the card has just hung up: how often it changes a hit, and by how much it softens a blow.
func _listen(was: Dictionary, card: String) -> void:
	for ev: StringName in [&"pre_hit", &"pre_hurt"]:
		var old: Array = was.get(ev, [])
		for row: Array in _p._hooks.get(ev, []):
			if row in old:
				continue
			var fn: Callable = row[1]
			if ev == &"pre_hit":
				row[1] = func(h: Hit, e: Enemy) -> void:
					var m := h.mult
					var f := h.flat
					var c := h.force_crit
					fn.call(h, e)
					_add("on:" + card, 1.0 if h.mult != m or h.flat != f or h.force_crit != c else 0.0)
			else:
				row[1] = func(h: Hit) -> void:
					var a := h.amount
					fn.call(h)
					_add("saved:" + card, (a - h.amount) / _p.max_hp)
					_add("sat:" + card, 1.0 if h.amount < a else 0.0)


func _add(k: String, v: float) -> void:
	_s[k] = float(_s.get(k, 0.0)) + v


func _on_hurt(h: Hit) -> void:
	_add("lost", h.amount / _p.max_hp)
	_add("hits", 1.0)


func step(dt: float) -> void:
	if not _on:
		return
	if _p.hp > _hp + 0.001:
		_add("healed", (_p.hp - _hp) / _p.max_hp)
	if _p.shield < _sh:
		_add("shield", (_sh - _p.shield) / _p.max_hp)
	_sh = _p.shield
	if _d.phase == Director.Phase.FIGHT:
		if _p.is_invuln() and G.t > _p.mercy_until:
			_add("safe", dt)
		if _p.vel.length_squared() > Perks.RUN_SPEED * Perks.RUN_SPEED:
			_add("move", dt)
		for e in _w.enemies:
			if e.dead or not e.targetable:
				continue
			_add("foe", dt)
			if e.stun_t > 0.0 or G.t < e.stare_until or _w.lure_for(e) != null:
				_add("held", dt)
			elif G.t < e.slow_until:
				_add("slow", dt)
	for x: Node2D in _w.extras:
		if x is PerksToysMore.Fallen and x.age >= STAR_WALK:
			x.position = _p.position
	if not _p.dead and _p.hp < _p.max_hp * LOW:
		_p.hp = _p.max_hp * FILL
	_hp = _p.hp
	if _p.dead or _d.stage_time > Director.ROUND_LIMIT - 1.0:
		_finish(true)


func _finish(dead: bool) -> void:
	if not _on:
		return
	_on = false
	var g := func(k: String) -> float: return float(_s.get(k, 0.0))
	var now := Tally.now
	var all := Tally.total(now)
	var t := maxf(_d.stage_time, 0.1)
	var rest := all
	for k: StringName in [Tally.BASIC, Tally.SKILL, Tally.OWN]:
		rest -= float(now.get(k, 0.0))
	var cd := _p.cd_skill as Spy
	var cs := _p.cd_sub as Spy
	var row := "with=%s,job=%s,stage=%s,seed=%s,t=%.2f,dead=%d,dealt=%.1f,basic=%.1f,skill=%.1f,own=%.1f,cards=%.1f" % [
		_line[0], _line[1], _line[2], _line[3], t, int(dead), all,
		float(now.get(Tally.BASIC, 0.0)), float(now.get(Tally.SKILL, 0.0)), float(now.get(Tally.OWN, 0.0)), rest]
	for k: String in ["lost", "hits", "healed", "shield", "asked", "casts", "foe", "held", "slow", "safe", "move"]:
		row += ",%s=%.3f" % [k, g.call(k)]
	row += ",back=%.2f,wait=%.2f" % [cd.back + cs.back, cd.spent + cs.spent]
	var many: Dictionary = _p.vars.get(&"prism_count", {})
	for card in (_cards if not _cards.is_empty() else PackedStringArray(["none"])):
		var id := card.get_slice(":", 1)
		var struck := 0.0
		for from: String in ["toy_", "perk_", "prism_"]:
			struck += float(g.call("struck:" + from + id))
		var line := "card=%s,mine=%.1f,struck=%d,fired=%d" % [card, float(now.get(StringName(card.get_slice(":", 0) + ":" + id), 0.0)), int(struck), int(many.get(StringName(id), 0))]
		for k: String in ["on", "saved", "sat"]:
			line += ",%s=%.3f" % [k, g.call(k + ":" + card)]
		line += "," + row
		if _band != "" and card != "none":
			var sum: Array = _part.get_or_add(card, [0.0, 0, 0.0, 0.0])
			sum[0] += float(now.get(StringName(card.get_slice(":", 0) + ":" + id), 0.0)) / maxf(all, 1.0)
			sum[1] += 1
			sum[2] += float(g.call("saved:" + card))
			sum[3] += float(g.call("lost"))
			continue
		if _out != null:
			_out.store_line(line)
		else:
			print(line)
	if _out != null and _done % 10 == 0:
		_out.flush()
	_next = true
