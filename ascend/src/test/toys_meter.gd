extends Node
## Dev tool (--tool=toys_meter): what the playthings (PerksToys) are worth in real bot fights. Grant some of
## them, let the bot play a few rounds, and it adds up what each of them did:
##   --headless -- --bot --bot-undying --play --nosave --fixed --fast=8 --stage=5 --stop-stage=8 --job=ninja --seed=3
##        --autopick=0.3 --tool=toys_meter --grant=stat:slip:1,stat:snow:1,...   [--tm-tag=text]
## Prints one line per round and one for all of them:
##   TOYS <job> <stage|all> t=seconds  dealt=damage  taken=share of max health  hits=blows taken
##        <card>=share of all damage (splash, snow, plane, coins: what the sure crits added)
##        slips= peels stepped on   down=seconds enemies lay  peels=dropped
##        pebble= star= gift= three= (shares of all damage; the last three: what the card added)   bounces= springs
##        air= bursts   stars= picked/fallen   boxes=   ouch= enemy seconds of staring   dizzy= enemy seconds
##        saved= share of max health the balloon, the springs and the parcel kept off him
##        fooled=enemy seconds spent on the scarecrow / all enemy seconds   grazes=near misses  casts=

var _w: World
var _p: Player
var _sum := {}
var _all := {}
var _seen := {}
var _last_t := 0.0
var _raw := -1.0
var _was := {}


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_p.on(&"hit", _on_hit, &"meter")
	_p.on(&"hurt", func(h: Hit) -> void:
		_add("taken", h.amount / _p.max_hp)
		_add("hits", 1.0), &"meter")
	_p.on(&"graze", func(_a: Vector2) -> void: _add("grazes", 1.0), &"meter")
	_p.on(&"skill", func(_k: StringName) -> void: _add("casts", 1.0), &"meter")
	_p.on(&"stage_clear", _on_clear, &"meter")
	# (before every card, and after all of them: the hooks run in the order they were hung up)
	if _p._hooks.has(&"pre_hurt"):
		(_p._hooks[&"pre_hurt"] as Array).push_front([&"meter", func(h: Hit) -> void: _raw = h.amount])
	_p.on(&"pre_hurt", func(h: Hit) -> void: _add("saved", (_raw - h.amount) / _p.max_hp if _raw >= 0.0 else 0.0), &"meter")
	print("TOYS_METER on")


func _add(k: String, v: float) -> void:
	_sum[k] = float(_sum.get(k, 0.0)) + v


func _on_hit(h: Hit, _e: Enemy) -> void:
	_add("dealt", h.amount)
	var tag := String(h.tag)
	for k: String in ["star", "gift"]:
		if _p.stats.has(StringName("perk_" + k)) and (k == "star" or PerksToysMore.gift_of(G.dir.stage) == 2):
			var v := _p.stats.get_stat(&"fx_star" if k == "star" else &"fx_giftbox")
			_add(k, h.amount * v / (1.0 + v))
	if h.extra.has(&"three"):
		_add("three", h.amount * float(h.extra[&"three"]) / (1.0 + float(h.extra[&"three"])))
	if tag.begins_with("toy_"):
		_add(tag.trim_prefix("toy_"), h.amount)
	elif h.extra.has(&"coin") and h.crit:
		var cd := _p.stats.get_stat(&"crit_dmg")
		_add("coins", h.amount * (1.0 - (1.0 + _p.stats.get_stat(&"crit") * (cd - 1.0)) / (cd * (1.0 + PerksToys.COIN_MORE))))
		_add("spent", float(h.extra[&"coin"]))


func _process(_d: float) -> void:
	if _w == null or G.dir.phase != Director.Phase.FIGHT:
		_last_t = G.t
		return
	var dt := G.t - _last_t
	_last_t = G.t
	_add("t", maxf(dt, 0.0))
	for n in _w.extras:
		if n.dead or _seen.has(n.get_instance_id()):
			continue
		if n is PerksToys.Fall:
			_seen[n.get_instance_id()] = true
			_add("slips", 1.0)
			_add("down", (n as PerksToys.Fall).dur)
		elif n is PerksToys.Peel:
			_seen[n.get_instance_id()] = true
			_add("peels", 1.0)
		elif n is PerksToys.Coin:
			_seen[n.get_instance_id()] = true
			_add("coins_out", 1.0)
		elif n is PerksToysMore.Fallen:
			_seen[n.get_instance_id()] = true
			_add("stars_out", 1.0)
		elif n is PerksToysMore.Finger:
			_seen[n.get_instance_id()] = true
			_add("flicks", 1.0)
		elif n is PerksToysMore.Stone:
			_seen[n.get_instance_id()] = true
			_add("throws", 1.0)
	for k: StringName in [&"perk_spring", &"perk_star", &"perk_gift"]:
		var on := _p.stats.has(k)
		if on and not _was.get(k, false):
			_add(String(k), 1.0)
		_was[k] = on
	for e in _w.enemies:
		if not e.dead and e.targetable:
			_add("foe_sec", dt)
			if _w.lure_for(e) != null:
				_add("fool_sec", dt)
			if G.t < e.stare_until:
				_add("stare", dt)
	for n in _w.extras:
		if n is PerksToysMore.Dizzy and not n.dead:
			_add("dizzy", dt)


func _on_clear(stage: int) -> void:
	_say(str(stage), _sum)
	for k: String in _sum:
		_all[k] = float(_all.get(k, 0.0)) + float(_sum[k])
	_sum.clear()
	_say("all", _all)


func _say(what: String, s: Dictionary) -> void:
	var g := func(k: String) -> float: return float(s.get(k, 0.0))
	var d: float = maxf(g.call("dealt"), 1.0)
	print("TOYS %s %s%s t=%.1f dealt=%.0f taken=%.3f hits=%d | splash=%.2f%% snow=%.2f%% plane=%.2f%% coins=%.2f%% (%d out, %d spent) | slips=%d down=%.1f peels=%d | fooled=%.1f%% | grazes=%d casts=%d" % [
		_p.job.id, what, " " + String(G.args.get("tm-tag", "")), g.call("t"), g.call("dealt"), g.call("taken"), g.call("hits"),
		100.0 * g.call("splash") / d, 100.0 * g.call("snow") / d, 100.0 * g.call("plane") / d, 100.0 * g.call("coins") / d, g.call("coins_out"), g.call("spent"),
		g.call("slips"), g.call("down"), g.call("peels"), 100.0 * g.call("fool_sec") / maxf(g.call("foe_sec"), 0.1), g.call("grazes"), g.call("casts")])
	print("TOYS2 %s %s%s t=%.1f taken=%.3f saved=%.3f | pebble=%.2f%% (%d throws) star=%.2f%% (%d of %d) gift=%.2f%% three=%.2f%% | springs=%d flicks=%d (%.2f%%) dizzy=%.1f stare=%.1f of %.1f foe seconds | hits=%d" % [
		_p.job.id, what, " " + String(G.args.get("tm-tag", "")), g.call("t"), g.call("taken"), g.call("saved"),
		100.0 * g.call("pebble") / d, g.call("throws"), 100.0 * g.call("star") / d, g.call("perk_star"), g.call("stars_out"), 100.0 * g.call("gift") / d, 100.0 * g.call("three") / d,
		g.call("perk_spring"), g.call("flicks"), 100.0 * g.call("flick") / d, g.call("dizzy"), g.call("stare"), g.call("foe_sec"), g.call("hits")])
