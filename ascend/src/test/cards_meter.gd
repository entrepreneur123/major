extends Node
## Dev tool (--tool=cards_meter): what WOULD each rule card have been worth in this fight? The bot plays a
## normal round; every damage / defence rule of Perks is asked about every hit, on the side, and its answer
## is written down instead of applied (so one fight measures them all and no rule changes the fight).
##   --headless -- --bot --nosave --fixed --fast=8 --stage=5 --stop-stage=5 --job=ninja --seed=3 --autopick=0.5
##                 --tool=cards_meter --cm-out=/path/file.csv [--cm-tier=1]
## The file (appended): one line per hit
##   H,job,seed,stage,t,src,amount,dealt,echo,crit,big,standing,wounded,maxhp,cast,enemy,<rule>=<factor> ...
##   U,job,seed,stage,t,amount,maxhp,shot,<rule>=<factor> ...    a hit the hero took
##   K,job,seed,stage,t                                          a kill
##   E,job,seed,stage,time,maxhp,taken,hits                      the round is over
## "dealt" = amount without the part that went past zero health. Only rules that answered are listed.

const HIT_RULES: Array[StringName] = [&"near", &"far", &"run", &"opener", &"bunch", &"last", &"windup", &"mark", &"rest", &"fifth", &"streak",
	&"after", &"long", &"revenge", &"lone", &"ranged", &"wall", &"combo", &"follow", &"fresh", &"dodge", &"halt"]
const HURT_RULES: Array[StringName] = [&"stand", &"shots", &"heavy", &"cover", &"hold", &"crowd", &"brace", &"rare"]

var _pre: Dictionary = {}          # rule -> its pre_hit / pre_hurt closure
var _said: PackedStringArray = PackedStringArray()
var _said_hurt: PackedStringArray = PackedStringArray()
var _wounded := false
var _out: FileAccess = null
var _head := ""
var _taken := 0.0
var _hits := 0


func _ready() -> void:
	await get_tree().process_frame
	var p: Player = G.world.player
	var tier := clampi(int(G.args.get("cm-tier", "1")), 0, 2)
	var path := String(G.args.get("cm-out", ""))
	if path != "":
		_out = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		if _out == null:
			push_error("cards_meter: cannot write %s" % path)
			return
		_out.seek_end()
	Growth.attach(p)
	for id in HIT_RULES + HURT_RULES:
		_take(p, id, tier)
	p.on(&"pre_hit", _on_pre_hit, &"meter")
	p.on(&"hit", _on_hit, &"meter")
	p.on(&"kill", func(_h: Hit, _e: Enemy) -> void: _line("K,%s,%.2f" % [_who(p), G.t]), &"meter")
	p.on(&"pre_hurt", _on_pre_hurt, &"meter")
	p.on(&"hurt", _on_hurt, &"meter")
	p.on(&"stage_clear", func(_s: int) -> void:
		_line("E,%s,%.1f,%.1f,%.1f,%d" % [_who(p), G.dir.stage_time, p.max_hp, _taken, _hits])
		_taken = 0.0
		_hits = 0
		if _out != null:
			_out.flush(), &"meter")
	print("CARDS_METER on: %d rules" % _pre.size())


## Switch the rule on, then take its answering hook out of the player's list: it is only asked from here on.
func _take(p: Player, id: StringName, tier: int) -> void:
	for c in Perks.CARDS:
		if c.get("perk", &"") == id:
			for m: Array in c.mods:
				# (a copy the run really took counts with the same strength, not on top of it)
				for i in range(p.stats.mods.size() - 1, -1, -1):
					if p.stats.mods[i].stat == m[0]:
						p.stats.mods.remove_at(i)
				p.stats.add(&"meter", m[0], float(m[1 + tier]), "card")
	(p.vars.get_or_add(&"perks", {}) as Dictionary).erase(id)
	var ev := &"pre_hurt" if id in HURT_RULES else &"pre_hit"
	Perks.start(id, p)
	var list: Array = p._hooks[ev]
	var last: Array = list.pop_back()
	assert(last[0] == Perks.OWNER)
	_pre[id] = last[1]


func _who(p: Player) -> String:
	return "%s,%d,%d" % [p.job.id, G.seed_base, G.dir.stage]


func _line(s: String) -> void:
	if _out != null:
		_out.store_line(s)


func _on_pre_hit(h: Hit, e: Enemy) -> void:
	_said.clear()
	_wounded = e.hp < e.max_hp * Perks.HALF
	var m := h.mult
	var f := h.flat
	for id in HIT_RULES:
		h.mult = 1.0
		h.flat = 1.0
		var fn: Callable = _pre[id]
		fn.call(h, e)
		if h.mult != 1.0:
			_said.append("%s=%.4f" % [id, h.mult])
	h.mult = m
	h.flat = f


func _on_hit(h: Hit, e: Enemy) -> void:
	var p: Player = G.world.player
	var dealt := h.amount - (e.overkill * e.max_hp if h.killed else 0.0)
	_line("H,%s,%.2f,%s,%.2f,%.2f,%d,%d,%d,%d,%d,%.1f,%d,%d,%s" % [_who(p), G.t, h.src, h.amount, dealt, int(h.echo), int(h.crit),
		int(e.is_boss or e.is_elite), int(p.vel.length_squared() < Perks.STAND_SPEED * Perks.STAND_SPEED), int(_wounded), p.max_hp, h.cast_id,
		e.seed_id, ",".join(_said)])


func _on_pre_hurt(h: Hit) -> void:
	_said_hurt.clear()
	var a := h.amount
	for id in HURT_RULES:
		h.amount = a
		var fn: Callable = _pre[id]
		fn.call(h)
		if h.amount != a:
			_said_hurt.append("%s=%.4f" % [id, h.amount / a])
	h.amount = a


func _on_hurt(h: Hit) -> void:
	var p: Player = G.world.player
	_taken += h.amount
	_hits += 1
	_line("U,%s,%.2f,%.2f,%.1f,%d,%s" % [_who(p), G.t, h.amount, p.max_hp, int(h.dir != Vector2.ZERO), ",".join(_said_hurt)])
