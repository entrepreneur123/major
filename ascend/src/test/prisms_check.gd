extends Node
## Dev tool (--tool=prisms_check): EVERY NUMBER ON A PRISM CARD AGAINST THE ENGINE. Takes every one
## of them through Deck.debug_card(), stages the situation its text describes with real enemies and real hits
## (World.strike_*, Player.take_hit, the hero's own swings and skill), and compares what happened with the
## number written on the card: with the card, without it, and with its condition not met.
##   PROJ=<proj> run.sh 100 --headless -- --tool=prisms_check --play --nosave --noui --stage=5 --job=chain
##       [--pc=focus,twin]  only these       [--pc-log]  every hit that is measured
## Prints "CHECK ok|FAIL <id> <what> expected .. got .." and at the end "CHECK_SUM job=.. ok=.. fail=..".
## The world is stepped by hand (1/60 s), so a run is the same every time and takes a few seconds.

const DT := 1.0 / 60.0
const CardsCheck := preload("res://src/test/cards_check.gd")

var w: World
var p: Player
var job: StringName = &"chain"
var ok: int = 0
var bad: int = 0
var log_: Array[Dictionary] = []
var _homes: Dictionary = {}          # Enemy -> where it is held (absent = it may be pushed about)
var _stay := Vector2.INF             # where the hero himself is held (some jobs leap at whom they hit)
var _verbose: bool = false
var _id: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	w = G.world
	p = w.player
	w.set_process(false)
	job = StringName(G.args.get("job", "chain"))
	_verbose = G.args.has("pc-log")
	var only := String(G.args.get("pc", "")).split(",", false)
	var seen: Array[String] = []
	for d in Prisms.LIST:
		var id := String(d.id)
		if not only.is_empty() and not id in only:
			continue
		_id = id
		var before := ok + bad
		if has_method("_t_" + id):
			await call("_t_" + id)
		if ok + bad == before:
			_ck("has a check", 0, 1)
		seen.append(id)
	_id = "alias"
	if only.is_empty():
		_new([])
		_ck("a saved prism:rift deals focus", 1.0 if String(w.director.deck.debug_card("prism:rift", p).get("id", "")) == "prism:focus" else 0.0, 1.0)
		_id = "text"
		_texts()
		_id = "gone"
		for old: StringName in Perks.RENAMED:
			var now := String(w.director.deck.debug_card("stat:%s:1" % old, p).get("id", ""))
			_ck("a saved stat:%s goes on as %s" % [old, Perks.RENAMED[old]], 1.0 if now == "stat:%s:1" % Perks.RENAMED[old] else 0.0, 1.0)
		Save.run = {"land": Land.cur, "stage": 8, "picks": ["job:" + String(job), "stat:push:1", "stat:nobody:1", "prism:nobody", "prism:rift", "stat:atk:2"], "pick_stage": [1, 5, 6, 6, 7, 7]}
		_ck("a run with cards that are gone goes on", 1.0 if w.director.resume_run() else 0.0, 1.0)
		var got := w.director.picks.map(func(c: Dictionary) -> String: return String(c.id))
		_ck("... with what is left of them: %s" % str(got), 1.0 if got == ["job:" + String(job), "stat:wall:1", "prism:focus", "stat:atk:2"] else 0.0, 1.0)
		_new([])
	_id = "sound"
	_ck("one nobody has: %s" % str(Sfx.missing_ids()), Sfx.missing_ids().size(), 0)
	print("CHECK_SUM job=%s cards=%d ok=%d fail=%d" % [job, seen.size(), ok, bad])
	get_tree().quit()


# --- the bench ------------------------------------------------------------------------------------------------------

func _ck(what: String, got: float, want: float, tol: float = -1.0) -> void:
	var t := tol if tol >= 0.0 else maxf(0.011, absf(want) * 0.006)
	var good := absf(got - want) <= t
	if good:
		ok += 1
	else:
		bad += 1
	print("CHECK %s %s %s: expected %.3f got %.3f" % ["ok" if good else "FAIL", _id, what, want, got])


## A fresh hero of the job with these cards, on an empty floor, no round running. His own crit chance
## and his job's own damage reduction are 0.
func _new(cards: Array[String]) -> void:
	var d := w.director
	d._reset()
	d.phase = Director.Phase.IDLE
	Pad.stick = Vector2.ZERO
	d._apply_card(d.deck.debug_card("job:" + String(job), p), 1)
	for c in cards:
		var card := d.deck.debug_card(c, p)
		if card.is_empty():
			push_error("prisms_check: no card " + c)
			continue
		d._apply_card(card, 1)
	p.stats.base[&"crit"] = 0.0
	p.stats.base[&"def"] = 0.0               # (a job may be born with some)
	p.stats._dirty = true
	p.hp = p.max_hp
	p.position = Cfg.ARENA.get_center()
	p.input_locked = true                    # no swings of his own unless a check asks for them
	G.cheat_invincible = false
	_homes.clear()
	_stay = Vector2.INF
	log_.clear()
	CardsCheck.quiet_job(p)
	p.on(&"hit", _note, &"check")
	w.set_stage(5)
	p.emit1(&"stage_start", 5)
	_go(2 * DT)


func _with(id: String = "") -> void:
	_new(["prism:" + (id if id != "" else _id)] as Array[String])


func _note(h: Hit, e: Enemy) -> void:
	log_.append({"t": G.t, "src": h.src, "tag": h.tag, "amt": h.amount, "crit": h.crit, "echo": h.echo, "e": e.get_instance_id(),
		"stun": e.stun_t, "swing": h.swing_id, "cast": h.cast_id if h.cast_id != 0 else p.cast_id, "killed": h.killed})
	if _verbose:
		print("   HIT t=%.3f %s %s amt=%.2f crit=%s echo=%s swing=%d" % [G.t, h.src, h.tag, h.amount, h.crit, h.echo, h.swing_id])


## An enemy held where it is put. `hp` in hero attacks (it does not matter how strong the stage makes it).
func _foe(off: Vector2, hits: float = 4000.0, kind: StringName = &"grunt", opts: Dictionary = {}, boss: bool = false) -> Enemy:
	var o := {"stage": 5, "instant": true}
	o.merge(opts, true)
	var e := w.spawn_enemy(kind, p.position + off, o)
	e.max_hp = p.atk() * hits
	e.hp = e.max_hp
	e.speed = 0.0
	e.position = p.position + off
	_homes[e] = e.position
	e.targetable = true
	e.state = &"idle"
	e.is_boss = boss                         # (the boss bodies are not in the project now: a big one stands in)
	return e


func _go(sec: float) -> void:
	var end := G.t + sec - 0.0001
	var guard := 0
	while G.t < end and guard < 20000:
		guard += 1
		for e: Variant in _homes.keys():
			if not is_instance_valid(e):
				_homes.erase(e)
				continue
			var f := e as Enemy
			f.no_token_until = G.t + 9.0
			f.position = _homes[e]
		if _stay != Vector2.INF:
			p.position = _stay
		w._step(DT)


## One blow of the hero on these enemies, through the same door every job uses.
func _blow(list: Array, mult: float = 1.0, src: StringName = &"basic", crit: bool = false) -> void:
	var h := Hit.make(src, mult)
	h.can_crit = false
	h.force_crit = crit
	h.origin = p.position
	if src == &"basic":
		h.swing_id = p.begin_swing(&"check")
	else:
		h.cast_id = p.cast_id
	var es: Array[Enemy] = []
	es.assign(list)
	w.strike_list(es, h)


func _cast() -> void:
	p.cast_id += 1
	p.emit1(&"skill", &"skill")


func _sum(key: String, val: Variant, e: Enemy = null) -> float:
	var s := 0.0
	for r in log_:
		if r[key] == val and (e == null or r.e == e.get_instance_id()):
			s += float(r.amt)
	return s


func _n(key: String, val: Variant, e: Enemy = null) -> int:
	var s := 0
	for r in log_:
		if r[key] == val and (e == null or r.e == e.get_instance_id()):
			s += 1
	return s


func _last() -> Dictionary:
	return log_.back() if not log_.is_empty() else {"amt": 0.0, "crit": false}


## The last one with this tag (a hero who shoots hits in between).
func _last_of(tag: StringName) -> Dictionary:
	for i in range(log_.size() - 1, -1, -1):
		if log_[i].tag == tag:
			return log_[i]
	return {"amt": 0.0, "crit": false}


## What one blow of `mult` deals to `e` right now.
func _deal(e: Enemy, mult: float = 1.0, src: StringName = &"basic", crit: bool = false) -> float:
	var from := log_.size()
	_blow([e], mult, src, crit)
	return float(log_[from].amt) if log_.size() > from else 0.0


## The same blow on the same hero without the card, for "with / without".
func _plain(mult: float = 1.0, src: StringName = &"basic", crit: bool = false, off: Vector2 = Vector2(0, -90)) -> float:
	_new([])
	var e := _foe(off)
	_go(2 * DT)
	return _deal(e, mult, src, crit)


func _hurt(share: float, at: Vector2 = Vector2(0, -60)) -> float:
	var was := p.hp + p.shield
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	var stood := p.position
	w.hurt_player(p.max_hp * share, p.position + at)
	p.position = stood
	p.push = Vector2.ZERO
	return (was - p.hp - p.shield) / p.max_hp


## The hero himself, on real enemies, for `sec`: his own swings and (skill = true) his own skill.
func _fight(sec: float, n: int, skill: bool, dist: float = 74.0, hits: float = 4000.0) -> Array[Enemy]:
	var list: Array[Enemy] = []
	for i in n:
		list.append(_foe(Vector2.UP.rotated(TAU * i / n * (0.5 if n < 5 else 1.0) - (0.6 if n < 5 else 0.0)) * dist, hits))
	G.cheat_invincible = true
	p.input_locked = false
	var end := G.t + sec
	while G.t < end - 0.0001:
		if skill and p.cd_skill.ready() and not p.acting():
			Pad.press(&"skill")
		_go(DT)
		Pad.release(&"skill")
	p.input_locked = true
	Pad.reset()
	return list


func _walk(dir: Vector2, px: float) -> void:
	var from := p.position
	p.input_locked = false
	G.cheat_invincible = true
	var guard := 0
	while p.position.distance_to(from) < px and guard < 900:
		guard += 1
		Pad.stick = dir
		_go(DT)
	Pad.stick = Vector2.ZERO
	p.vel = Vector2.ZERO
	p.input_locked = true
	G.cheat_invincible = false


func _at_wall(side: float = -1.0) -> void:
	p.position = Vector2(Cfg.ARENA.get_center().x, (Cfg.ARENA.end.y - 60.0) if side < 0.0 else Cfg.ARENA.position.y + 60.0)


## Does a card say what the code does? Every number of the rules that has a constant has to stand in the card's words.
func _texts() -> void:
	var says := {
		&"overload": [-Prisms.OVERLOAD_CD, Prisms.OVERLOAD_DMG], &"swordwave": [Prisms.WAVE_MULT, Prisms.WAVE_SIDE_MULT, Prisms.WAVE_EVERY],
		&"thunder": [Prisms.BOLT_MULT, Prisms.FORK_MULT, Prisms.FORK_COUNT], &"finisher": [Prisms.FIN_MULT], &"focus": [Prisms.FOCUS_VULN, Prisms.FOCUS_CRIT],
		&"flash": [Prisms.FLASH_MULT], &"execute": [Prisms.EXEC_AT, Prisms.EXEC_BIG_AT, Prisms.EXEC_BIG_VULN], &"orbit": [Prisms.ORBIT_MULT, Prisms.ORBIT_BLADES],
		&"laststand": [Prisms.STAND_MAX / 100.0], &"burst": [Prisms.BURST_SHARE, Prisms.BURST_CRIT], &"frenzy": [Prisms.FRENZY_PER, Prisms.FRENZY_MAX],
		&"charge": [Prisms.CHARGE_REFUND], &"encore": [PrismsMore.ENCORE_SHARE], &"bounce": [PrismsMore.BOUNCE_SHARE, PrismsMore.BOUNCE_HOPS],
		&"bird": [PrismsMore.BIRD_MULT], &"roots": [PrismsMore.ROOTS_PER, PrismsMore.ROOTS_PER * PrismsMore.ROOTS_MAX], &"bowling": [PrismsMore.BOWL_MULT],
		&"hammer": [PrismsMore.HAMMER_MULT, int(PrismsMore.HAMMER_EVERY)], &"headstart": [PrismsMore.HEAD_DMG, int(PrismsMore.HEAD_TIME)],
		&"fists": [PrismsMore.FISTS_MULT], &"runup": [1.0 + PrismsMore.RUN_BONUS], &"stars": [PrismsMore.STARS_DMG, PrismsMore.STARS_CRIT, PrismsMore.STARS_NEED],
		&"bomb": [PrismsPlay.BOMB_MULT, PrismsPlay.BOMB_MULT * PrismsPlay.BOMB_GROW], &"boomerang": [PrismsPlay.BOOM_MULT, PrismsPlay.BOOM_GROW],
		&"dice": [PrismsPlay.DICE_SHARE, PrismsPlay.DICE_EVERY], &"piggy": [PrismsPlay.PIGGY_SAVE], &"loop": [PrismsToys.LOOP_MULT, PrismsToys.LOOP_PRICK],
		&"copycat": [PrismsToys.COPY_SHARE], &"giant": [PrismsToys.GIANT_HARD - 1.0, PrismsToys.GIANT_LAND, PrismsToys.GIANT_MULT],
		&"ducks": [PrismsToys.DUCK_MULT, PrismsToys.DUCK_KILLS], &"stones": [PrismsToys.STONE_MULT], &"rope": [PrismsToys.ROPE_SHARE, PrismsToys.ROPE_BONK],
		&"barrier": [int(PrismsSafe.BUBBLE_WAIT), int(PrismsSafe.BUBBLE_SAFE), PrismsSafe.BUBBLE_MULT],
		&"ram": [int(PrismsSafe.RAM_EVERY), int(PrismsSafe.RAM_TIME), PrismsSafe.RAM_RUN, PrismsSafe.RAM_MULT],
		&"possum": [int(PrismsSafe.POSSUM_EVERY), PrismsSafe.POSSUM_MULT, int(PrismsSafe.POSSUM_STUN)], &"undying": [Prisms.UNDYING_HP, Prisms.UNDYING_MULT],
		&"retaliate": [-Prisms.RETAL_TAKEN, Prisms.RETAL_MULT], &"feast": [PrismsMore.MEAT_HEAL], &"drain": [PrismsMore.DRAIN_SHARE],
		&"guards": [PrismsMore.GUARDS], &"statues": [PrismsPlay.STATUES_DMG], &"bonk": [PrismsPlay.BONK_MULT],
	}
	for d in Prisms.LIST:
		var words := String(d.text) + "\n" + String(d.detail)
		for v: Variant in says.get(d.id, []):
			# a share is written in percent (or as "2.5배"), seconds as "1.5초", a count as it is
			var n := String.num(float(v), 1)
			var found := words.contains(str(v)) if v is int else (words.contains("%d%%" % roundi(float(v) * 100.0)) or words.contains(n + "배") or words.contains(n + "초"))
			_ck("%s says %s" % [d.id, v], 1.0 if found else 0.0, 1.0)


# --- the sixteen ---------------------------------------------------------------------------------------------------

func _t_twin() -> void:
	_with()
	_fight(14.0, 1, false)
	var swings := {}
	var order: Array[int] = []
	var again := {}
	for r in log_:
		if r.src != &"basic":
			continue
		var s := int(r.swing)
		if not swings.has(s):
			swings[s] = 0.0
			again[s] = 0.0
			order.append(s)
		if r.echo:
			again[s] += float(r.amt)
		else:
			swings[s] += float(r.amt)
	var k := (order.size() - 1) / 5 * 5
	var twice := 0
	var worst := 1.0
	for i in k:
		if float(again[order[i]]) > 0.0:
			twice += 1
			worst = minf(worst, float(again[order[i]]) / float(swings[order[i]]))
	_ck("swings that hit twice, of %d real ones" % k, twice / maxf(k, 1.0), 0.6, 0.001)
	_ck("the repeat is the whole blow", worst, 1.0)
	_new([])
	_fight(6.0, 1, false)
	_ck("without the card nothing repeats", _n("echo", true), 0)


func _t_overload() -> void:
	var base := _plain(1.0, &"skill")
	var cd := p.skill_cd_for(10.0)
	_with()
	var e := _foe(Vector2(0, -90))
	_ck("skill damage", _deal(e, 1.0, &"skill") / base, 1.60)
	_ck("basic damage is not touched", _deal(e, 1.0) / _plain(1.0), 1.0)
	_with()
	_ck("cooldown", p.skill_cd_for(10.0) / cd, 0.60)
	_with()
	_fight(1.2, 2, true)
	_ck("a real cast: cooldown against the job's own", p.cd_skill.total / p.job.skill_cooldown(p), 0.60)


func _t_swordwave() -> void:
	_with()
	_at_wall()
	var a := _foe(Vector2(0, -90))
	var far := _foe(Vector2(0, -500))
	var out := _foe(Vector2(0, -640))
	p.aim = Vector2.UP
	p.aim_target = a
	for i in 2:
		_blow([a])
		_go(0.3)
	_go(1.0)
	_ck("two swings: no wave", _n("tag", &"prism_swordwave"), 0)
	_blow([a])
	_go(1.2)
	_ck("the third: wave damage in ATK", _sum("tag", &"prism_swordwave", a) / p.atk(), 2.4)
	_ck("it goes through to 500", _sum("tag", &"prism_swordwave", far) / p.atk(), 2.4)
	_ck("and not to 640", _n("tag", &"prism_swordwave", out), 0)
	_new(["prism:swordwave"] as Array[String])
	p.stats.base[&"area"] = 1.3
	p.stats._dirty = true
	_ck("area 1.3: waves", _waves(), 2)
	p.stats.base[&"area"] = 1.6
	p.stats._dirty = true
	_ck("area 1.6: waves", _waves(), 3)


func _waves() -> int:
	for i in 3:
		_blow([])
	_go(0.05)
	var n := w.projectiles.size()
	_go(1.0)
	return n


func _t_thunder() -> void:
	_with()
	var es: Array = []
	for i in 6:
		es.append(_foe(Vector2(-150 + 60 * i, -100)))
	_cast()
	_blow([es[0]], 1.0, &"skill")
	_go(DT)
	_ck("bolt in ATK", _sum("tag", &"prism_thunder", es[0]) / p.atk(), 3.6)
	_ck("stun", (es[0] as Enemy).stun_t, 0.5, 0.05)
	_ck("forks", _n("tag", &"prism_thunder_fork"), 3)
	_ck("a fork in ATK", _sum("tag", &"prism_thunder_fork") / p.atk() / 3.0, 0.90)
	log_.clear()
	_cast()
	_blow(es, 1.0, &"skill")
	_blow(es, 1.0, &"skill")
	_go(0.6)
	_ck("one cast on six: bolts", _n("tag", &"prism_thunder"), 3)
	log_.clear()
	_blow(es)
	_go(0.3)
	_ck("a basic calls none", _n("tag", &"prism_thunder"), 0)
	_new(["prism:thunder", "stat:proc:0"] as Array[String])
	for i in 6:
		_foe(Vector2(-150 + 60 * i, -100))
	_cast()
	_blow([w.enemies[2]], 1.0, &"skill")
	_go(DT)
	_ck("one 특성 강화 card: forks", _n("tag", &"prism_thunder_fork"), 4)


func _t_finisher() -> void:
	var base := _plain()
	var crit := _plain(1.0, &"basic", true)
	_with()
	var e := _foe(Vector2(0, -90))
	for i in 3:
		_ck("basic %d is an ordinary one" % (i + 1), _deal(e) / base, 1.0)
		_go(0.3)
	_ck("the fourth: 2.5 times a crit", _deal(e) / crit, 2.5)
	_ck("and it is a crit", 1.0 if log_.back().crit else 0.0, 1.0)
	_go(0.3)
	_ck("the fifth is ordinary again", _deal(e) / base, 1.0)


func _t_focus() -> void:
	_with()
	_ck("crit chance added", p.stats.get_stat(&"crit"), 0.15)
	var a := _foe(Vector2(-60, -90))
	var b := _foe(Vector2(60, -90))
	var base := _deal(a)
	_deal(a, 1.0, &"basic", true)
	_go(0.1)
	_ck("the one a crit marked", _deal(a) / base, 1.45)
	_ck("the one beside it", _deal(b) / base, 1.0)
	_ck("a skill on the marked one", _deal(a, 1.0, &"skill") / (_plain(1.0, &"skill")), 1.45)
	_with()
	a = _foe(Vector2(-60, -90))
	b = _foe(Vector2(60, -90))
	_deal(a, 1.0, &"basic", true)
	_go(1.0)
	_deal(b, 1.0, &"basic", true)
	_ck("1 s later a crit on another does not move it", _deal(b) / base, 1.0)
	_go(2.1)
	_deal(b, 1.0, &"basic", true)
	_ck("2 s without a blow: the next crit moves it", _deal(b) / base, 1.45)
	_go(0.6)
	_ck("and the first one is free of it", _deal(a) / base, 1.0)
	b.die(null)
	_go(0.1)
	_deal(a, 1.0, &"basic", true)
	_ck("it fell: the next crit marks at once", _deal(a) / base, 1.45)


func _t_flash() -> void:
	_with()
	_at_wall()
	var e := _foe(Vector2(30, -90))
	_walk(Vector2.UP, 105.0)
	_go(0.4)
	_ck("105 px: no cut", _n("tag", &"prism_flash"), 0)
	_with()
	_at_wall()
	e = _foe(Vector2(30, -60))
	_walk(Vector2.UP, 158.0)              # (who starts heavily — the cook, the batter — runs only after the first steps)
	_go(0.4)
	_ck("158 px: the cut in ATK", _sum("tag", &"prism_flash", e) / p.atk(), 4.4)
	# to and fro beside him: the next cuts come as soon as they may
	p.input_locked = false
	G.cheat_invincible = true
	_homes[e] = p.position + Vector2(20, -40)
	var y := p.position.y
	var x := p.position.x
	var up := true
	while _n("tag", &"prism_flash") < 6 and G.t < 20.0:
		p.position.x = x             # the ninja's own third blow carries him through the body to its other side
		if absf(p.position.y - y) > 70.0:
			up = not up
			y = p.position.y
		Pad.stick = Vector2.UP if up else Vector2.DOWN
		_go(DT)
	Pad.stick = Vector2.ZERO
	var at := PackedFloat32Array()
	for r in log_:
		if r.tag == &"prism_flash":
			at.append(r.t)
	var least := INF
	for i in range(1, at.size()):
		least = minf(least, at[i] - at[i - 1])
	_ck("while he runs, one every", least, 1.5, 0.12)
	_with()
	_at_wall()
	_foe(Vector2(200, -90))
	_walk(Vector2.UP, 200.0)
	_go(0.4)
	_ck("nobody on the line: no cut", _n("tag", &"prism_flash"), 0)
	_new([])
	_at_wall()
	_foe(Vector2(30, -90))
	_walk(Vector2.UP, 200.0)
	_go(0.4)
	_ck("without the card", _n("tag", &"prism_flash"), 0)


func _t_execute() -> void:
	var base := _plain()
	_with()
	var a := _foe(Vector2(-60, -90))
	var b := _foe(Vector2(60, -90))
	a.max_hp = 1000.0 * base
	b.max_hp = a.max_hp
	a.hp = a.max_hp * 0.30 + base * 0.5
	b.hp = a.max_hp * 0.30 + base * 1.5
	_blow([a, b])
	_ck("left with 30 % or less: down", 1.0 if a.dead else 0.0, 1.0)
	_ck("left with a little more: still up", 1.0 if b.dead else 0.0, 0.0)
	var boss := _foe(Vector2(0, -160), 4000.0, &"brute", {}, true)
	boss.hp = boss.max_hp * 0.55
	var full := _deal(boss)
	boss.hp = boss.max_hp * 0.495
	_ck("a boss under 50 %", _deal(boss) / full, 1.50)
	boss.hp = boss.max_hp * 0.1
	_blow([boss])
	_ck("it is not struck down", 1.0 if boss.dead else 0.0, 0.0)
	_with()
	var champ := _foe(Vector2(0, -120))
	champ.is_champ = true                    # (the leader of a boss round that is neither a boss body nor an elite)
	champ.is_elite = false
	full = _deal(champ)
	champ.hp = champ.max_hp * 0.1
	_blow([champ])
	_ck("the leader of a boss round is not struck down", 1.0 if champ.dead else 0.0, 0.0)
	_ck("and takes the same as a boss", (_deal(champ) / full) if not champ.dead else 0.0, 1.50)
	_new([])
	a = _foe(Vector2(0, -90))
	a.hp = a.max_hp * 0.2                 # (over the 15 % at which the axe man's own trait fells)
	_blow([a])
	_ck("without the card", 1.0 if a.dead else 0.0, 0.0)


func _t_orbit() -> void:
	_with()
	var e := _foe(Vector2(0, -80))
	var out := _foe(Vector2(0, -180))
	_go(0.2)
	_ck("blades", _extras("OrbitBlade"), 2)
	_go(9.8)
	_ck("one touch in ATK", _sum("tag", &"prism_orbit", e) / maxf(_n("tag", &"prism_orbit", e), 1) / p.atk(), 0.65)
	_ck("at most once in 0.5 s (10 s)", _n("tag", &"prism_orbit", e), 19, 1.6)
	_ck("180 away: none", _n("tag", &"prism_orbit", out), 0)
	_new(["prism:orbit", "stat:proc:0", "stat:proc:0"] as Array[String])
	_go(0.2)
	_ck("two 특성 강화 cards: blades", _extras("OrbitBlade"), 4)


func _extras(what: String) -> int:
	var n := 0
	for x in w.extras:
		if x is Prisms.OrbitBlade and what == "OrbitBlade" or x is PrismsMore.Bird and what == "Bird":
			n += 1
	return n


func _t_laststand() -> void:
	var base := _plain()
	_with()
	var e := _foe(Vector2(0, -90))
	_ck("full health", _deal(e) / base, 1.0)
	p.hp = p.max_hp * 0.75
	_go(DT)
	_ck("25 % lost", _deal(e) / base, 1.20)
	p.hp = p.max_hp * 0.30
	_go(DT)
	_ck("70 % lost: the most", _deal(e) / base, 1.50)


func _t_burst() -> void:
	_with()
	_ck("crit chance added", p.stats.get_stat(&"crit"), 0.15)
	var a := _foe(Vector2(0, -90))
	var b := _foe(Vector2(60, -90))
	var c := _foe(Vector2(-150, -90))
	var x := _deal(a, 2.0, &"basic", true)
	_go(0.1)
	_ck("share of the crit on the one beside it", _sum("tag", &"prism_burst", b) / x, 0.60)
	_ck("the crit's own enemy is not struck again", _n("tag", &"prism_burst", a), 0)
	_ck("150 away: none", _n("tag", &"prism_burst", c), 0)
	log_.clear()
	_deal(a, 2.0)
	_go(0.1)
	_ck("no crit, no burst", _n("tag", &"prism_burst"), 0)


func _t_frenzy() -> void:
	_new([])
	var base := p.stats.get_stat(&"aspd")
	_with()
	for i in 6:
		var e := _foe(Vector2(0, -90), 0.5)
		_blow([e])
		_go(0.1)
		_ck("aspd after %d" % (i + 1), p.stats.get_stat(&"aspd") / base, 1.0 + 0.14 * mini(i + 1, 5))
	_go(3.7)
	_ck("3.8 s later", p.stats.get_stat(&"aspd") / base, 1.7)
	_go(0.4)
	_ck("4.2 s later", p.stats.get_stat(&"aspd") / base, 1.0)
	var boss := _foe(Vector2(0, -160), 100.0, &"brute", {}, true)
	_blow([boss], 8.2)
	_ck("8 % of a boss counts as one", p.stats.get_stat(&"aspd") / base, 1.14)


func _t_charge() -> void:
	_with()
	var e := _foe(Vector2(0, -90))
	p.cd_skill.start(10.0, 4.0)
	_blow([e, _foe(Vector2(40, -90))])
	_ck("one basic that hit two", p.cd_skill.left(), 8.5)
	_blow([])
	_ck("a miss", p.cd_skill.left(), 8.5)
	_blow([e], 1.0, &"skill")
	_ck("a skill hit", p.cd_skill.left(), 8.5)
	for i in 8:
		_blow([e])
	_ck("never under its floor (40 %)", p.cd_skill.left(), 4.0)
	_new([])
	e = _foe(Vector2(0, -90))
	p.cd_skill.start(10.0, 4.0)
	_blow([e])
	_ck("without the card", p.cd_skill.left(), 10.0)


## Would a blow of 5 % get through to him right now? (Unlike _hurt this asks everything that may protect him.)
func _open() -> bool:
	var had := p.hp + p.shield
	w.hurt_player(p.max_hp * 0.05, p.position + Vector2(0, 40))
	return p.hp + p.shield < had - 0.001


func _t_barrier() -> void:
	_with()
	var a := _foe(Vector2(0, -140))
	var b := _foe(Vector2(0, -260))
	_ck("no shield: it is a bubble", p.shield, 0.0)
	_hurt(0.35)
	_ck("it takes the whole blow", p.hp / p.max_hp, 1.0)
	_ck("and he is seen in gold", 1.0 if Untouchable.on(p) else 0.0, 1.0)
	_go(2 * DT)
	_ck("it burst: the blow in ATK", _sum("tag", &"prism_barrier", a) / p.atk(), 2.0)
	_ck("stun", a.stun_t, 0.5, 0.05)
	_ck("260 away: none", _n("tag", &"prism_barrier", b), 0)
	_go(0.93)
	_ck("0.97 s later nothing hurts him", 1.0 if _open() else 0.0, 0.0)
	_go(0.08)
	_ck("1.05 s later he can be struck", 1.0 if _open() else 0.0, 1.0)
	_go(6.8)
	_ck("6.8 s after the last blow there is none", 1.0 if _open() else 0.0, 1.0)
	_go(7.1)
	_ck("after 7.1 quiet s it takes one again", 1.0 if _open() else 0.0, 0.0)
	_with()
	p.emit1(&"stage_start", 6)
	_hurt(0.05)
	_go(1.1)
	_ck("never two of them", 1.0 if _open() else 0.0, 1.0)
	# a blow the bubble or one of the three shields stops is none for the balloon, and one that 방패 막기 stops none for the shields:
	# whichever he took first
	_new(["stat:balloon:1"] as Array[String])
	var less := _hurt(0.2)
	for other: String in ["barrier", "guards"]:
		for cards: Array in [["prism:" + other, "stat:balloon:1"], ["stat:balloon:1", "prism:" + other]]:
			_new(Array(cards, TYPE_STRING, &"", null))
			for i in (PrismsMore.GUARDS if other == "guards" else 1):
				_ck("%s, blow %d: nothing" % [str(cards), i + 1], _hurt(0.2), 0.0)
			_ck("   and the balloon is still there", _hurt(0.2), less)
	if job != &"knight":
		for cards: Array in [["prism:guards", "legacy:knight:block"], ["legacy:knight:block", "prism:guards"]]:
			_new(Array(cards, TYPE_STRING, &"", null))
			_ck("%s: nothing" % str(cards), _hurt(0.2), 0.0)
			_ck("   and no shield is spent on it", int(p.vars.get(&"prism_guards_left", 0)), PrismsMore.GUARDS)
	# he is left while he is in gold, and the next run has no such card: its clock begins anew, and nothing may be left of the old one
	_with()
	G.t = 90.0                              # (the knight's own block sleeps till 99: quiet_job)
	_hurt(0.2)
	await _frames(2)
	_ck("in gold", 1.0 if _coat() else 0.0, 1.0)
	_new([])
	await _frames(2)
	_ck("the next run begins without", 1.0 if _coat() else 0.0, 0.0)
	_with()
	_hurt(0.2)
	await _frames(2)
	_ck("... and one with the card wears it as ever", 1.0 if _coat() else 0.0, 1.0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Does the gold round him hang on the screen?
func _coat() -> bool:
	var c := p.get_node_or_null(^"Untouchable") as Node2D
	return c != null and c.visible


## What a run that is left and taken up again does to him (Save.run "hero" and "keep"), with these cards.
func _leave_and_resume(cards: Array[String]) -> void:
	FightSave.begin(G.t)
	var kept := p.pack_keeps()
	var hero := FightSave.pack_hero(p)
	_new(cards)
	FightSave.begin(G.t)
	FightSave.unpack_hero(p, hero)
	p.unpack_keeps(kept)


func _t_ram() -> void:
	_with()
	p.input_locked = false
	var far := _foe(Vector2(0, -PrismsSafe.RAM_NEAR - 60.0))
	_go(0.2)
	_ck("nobody near: it waits", 1.0 if Untouchable.on(p) else 0.0, 0.0)
	var slow := p.stats.get_stat(&"move")
	_homes[far] = p.position + Vector2(0, -100)
	_go(2 * DT)
	var from := G.t
	_ck("somebody near: it begins", 1.0 if Untouchable.on(p) else 0.0, 1.0)
	_ck("he runs faster", p.stats.get_stat(&"move") / slow - 1.0, minf(PrismsSafe.RAM_RUN, float(Stats.CAPS[&"move"]) / slow - 1.0), 0.002)
	_ck("not touched: not hurt", _n("tag", &"prism_ram"), 0)
	_homes[far] = p.position + Vector2(20, 0)
	_go(0.3)
	_ck("run over: in ATK", _sum("tag", &"prism_ram", far) / p.atk(), 3.0)
	_go(0.3)
	_ck("again after 0.5 s", _n("tag", &"prism_ram", far), 2)
	_homes[far] = p.position + Vector2(0, -100)
	_go(from + 1.9 - G.t)
	_ck("1.9 s: nothing hurts him", 1.0 if _open() else 0.0, 0.0)
	_go(from + 2.1 - G.t)
	_ck("2.1 s: he can be struck", 1.0 if _open() else 0.0, 1.0)
	_go(from + 8.8 - G.t)
	_ck("8.8 s: not yet", 1.0 if Untouchable.on(p) else 0.0, 0.0)
	_go(from + 9.1 - G.t)
	_ck("9.1 s: again", 1.0 if Untouchable.on(p) else 0.0, 1.0)
	p.position = Cfg.ARENA.get_center()
	p.time_up()
	_ck("the end of the round's time asks nothing", 1.0 if p.dead else 0.0, 1.0)


func _t_possum() -> void:
	_with()
	var a := _foe(Vector2(0, -120))
	var b := _foe(Vector2(0, -260))
	var hp := p.hp
	_hurt(0.05)
	_ck("the blow that lays him down: share of it", (hp - p.hp) / p.max_hp / 0.05, PrismsSafe.POSSUM_HALF)
	var from := G.t
	Pad.stick = Vector2.RIGHT
	_go(0.6)
	_ck("he lies whatever the thumb does", 1.0 if p.stun_t > 1.0 else 0.0, 1.0)
	_ck("nothing hurts him there", 1.0 if _open() else 0.0, 0.0)
	_ck("who is near gapes", 1.0 if a.stare_until > G.t else 0.0, 1.0)
	_ck("nobody is struck yet", _n("tag", &"prism_possum"), 0)
	_go(0.2)
	_ck("up again: the blow in ATK", _sum("tag", &"prism_possum", a) / p.atk(), PrismsSafe.POSSUM_MULT)
	_ck("stun", a.stun_t, PrismsSafe.POSSUM_STUN, 0.12)
	_ck("260 away: none", _n("tag", &"prism_possum", b), 0)
	_go(0.6)
	Pad.stick = Vector2.ZERO
	_ck("on his feet he can be struck", 1.0 if _open() else 0.0, 1.0)
	hp = p.hp
	_hurt(0.05)
	_ck("not twice in 8 s", 1.0 if Untouchable.on(p) else 0.0, 0.0)
	_ck("... and that one hurts in full", (hp - p.hp) / p.max_hp / 0.05, 1.0)
	_go(from + 8.1 - G.t)
	_hurt(0.05)
	from = G.t
	log_.clear()
	_go(2.4)
	_ck("he may lie for 2.4 s", _n("tag", &"prism_possum"), 0)
	_ck("... and nothing hurts him", 1.0 if _open() else 0.0, 0.0)
	_go(0.2)
	_ck("then he gets up by himself", _n("tag", &"prism_possum", a), 1)
	# a skill goes on, whether a blow could stop him in it or not; a plain swing no blow could stop is over
	for armor: bool in [false, true]:
		_with()
		var act := {"id": &"check", "kind": &"skill", "dur": 3.0}
		if armor:
			act["armor"] = [0.0, 1.0]
		p.start_action(act)
		_ck("in a skill (armour %s): the blow hurts in full" % armor, _hurt(0.05) / 0.05, 1.0)
		_ck("... and he stands", 1.0 if p.stun_t > 0.5 else 0.0, 0.0)
	_with()
	p.start_action({"id": &"check", "kind": &"basic", "dur": 3.0, "armor": [0.0, 1.0]})
	_hurt(0.05)
	_ck("in a swing no blow stops: he lies", 1.0 if p.stun_t > 2.0 else 0.0, 1.0)
	_ck("... and strikes nobody from there", 1.0 if p.acting() else 0.0, 0.0)
	# left while he lies there: he goes on lying, and gets up as ever
	_with()
	_hurt(0.05)
	_go(0.3)
	_leave_and_resume(["prism:possum"] as Array[String])
	a = _foe(Vector2(0, -120))
	Pad.stick = Vector2.RIGHT
	_go(0.3)
	_ck("taken up again: he lies", 1.0 if p.stun_t > 0.5 else 0.0, 1.0)
	_ck("... nothing hurts him", 1.0 if _open() else 0.0, 0.0)
	_go(0.2)
	Pad.stick = Vector2.ZERO
	_ck("... and up he jumps", _sum("tag", &"prism_possum", a) / p.atk(), PrismsSafe.POSSUM_MULT)
	# what another card has given him goes on when he gets up
	_new(["stat:timeout:2", "prism:possum"] as Array[String])
	p.hp = p.max_hp * 0.3
	_hurt(0.05)
	from = G.t
	Pad.stick = Vector2.RIGHT
	_go(2.1)
	_ck("타임! goes on when he is up: 2.1 s", 1.0 if _open() else 0.0, 0.0)
	_go(from + 2.3 - G.t)
	Pad.stick = Vector2.ZERO
	_ck("... 2.3 s", 1.0 if _open() else 0.0, 1.0)
	# 씨름꾼 leaves him where he lies
	_with()
	var big := _foe(Vector2(-90, 0), 4000.0, &"sumo")
	_homes.erase(big)
	big.call(&"_start_grab")
	_go(big.wind_of(big.GRAB_WIND) - 2.0 * DT)      # (he strikes nobody before the hands are there: 마술사's heart would stop them)
	p.input_locked = false
	_go(0.3)
	p.input_locked = true
	_ck("the wrestler's hands reached him, and he lies", 1.0 if p.stun_t > 1.0 else 0.0, 1.0)
	_ck("... on the floor, not in them", p.z, 0.0)


func _t_undying() -> void:
	_with()
	var a := _foe(Vector2(0, -150))
	_hurt(3.0)
	_ck("health after a blow that kills", p.hp / p.max_hp, 0.30)
	_ck("alive", 1.0 if p.dead else 0.0, 0.0)
	_go(2 * DT)
	_ck("blow in ATK", _sum("tag", &"prism_undying", a) / p.atk(), 3.0)
	var hp := p.hp
	_go(1.0)
	w.hurt_player(p.max_hp * 0.1, p.position + Vector2(0, 40))
	_ck("1 s later he cannot be hit", p.hp, hp)
	_go(1.1)
	w.hurt_player(p.max_hp * 0.1, p.position + Vector2(0, 40))
	_ck("2.1 s later he can", (hp - p.hp) / p.max_hp, 0.1)
	var boss_at := 0
	for s in range(1, 30):
		if Cfg.is_boss_stage(s):
			boss_at = s
			break
	p.emit1(&"stage_start", boss_at)
	_ck("spent until a boss stage is won", 1.0 if p.vars[&"undying_once"].armed else 0.0, 0.0)
	p.emit1(&"stage_start", boss_at + 1)
	_hurt(3.0)
	_ck("after a boss it holds again", p.hp / p.max_hp, 0.30)
	_hurt(3.0)
	_ck("once", 1.0 if p.dead else 0.0, 1.0)


func _t_retaliate() -> void:
	_new([])
	var base := _hurt(0.1)
	_with()
	var a := _foe(Vector2(0, -120))
	var b := _foe(Vector2(0, -260))
	_ck("damage taken", _hurt(0.1) / base, 0.70)
	_go(2 * DT)
	_ck("blow in ATK", _sum("tag", &"prism_retaliate", a) / p.atk(), 8.0)
	_ck("stun", a.stun_t, 0.6, 0.05)
	_ck("260 away: none", _n("tag", &"prism_retaliate", b), 0)
	_go(1.0)
	_hurt(0.1)
	_go(0.1)
	_ck("1 s later: not yet", _n("tag", &"prism_retaliate", a), 1)
	_go(0.5)
	_hurt(0.1)
	_go(0.1)
	_ck("1.6 s later: again", _n("tag", &"prism_retaliate", a), 2)


# --- the fourteen --------------------------------------------------------------------------------------------------

func _t_encore() -> void:
	_with()
	var a := _foe(Vector2(-40, -90))
	var b := _foe(Vector2(40, -90))
	_cast()
	_blow([a, b], 2.0, &"skill", true)
	var one := float(log_[0].amt)
	_go(0.6)
	_ck("0.6 s later: nothing yet", _n("echo", true), 0)
	_go(0.15)
	_ck("each is hit again", _n("echo", true), 2)
	_ck("share", _sum("echo", true, a) / one, 1.50)
	_go(1.5)
	_ck("and not a third time", _n("echo", true), 2)
	log_.clear()
	_blow([a])
	_go(1.0)
	_ck("a basic is not repeated", _n("echo", true), 0)
	_new(["prism:encore"] as Array[String])
	_fight(1.0, 3, true)
	_go(12.0)                          # (a launcher shoots for nine seconds)
	var first := 0.0
	var second := 0.0
	for r in log_:
		if r.src == &"skill":
			if r.echo:
				second += float(r.amt)
			else:
				first += float(r.amt)
	# (the medic's bottle weakens whom it hits: the second one finds them so)
	var soft := 1.0 + preload("res://src/jobs/medic.gd").DOSE_VULN if p.job.id == &"medic" else 1.0
	_ck("the job's own skill, whole cast: share", second / maxf(first, 0.01), 1.50 * soft, 0.03)


func _t_bounce() -> void:
	_with()
	var a := _foe(Vector2(0, -90))
	var b := _foe(Vector2(120, -90))
	var c := _foe(Vector2(240, -90))
	var x := _deal(a, 1.0, &"basic", true)
	_go(0.5)
	_ck("first hop, share of the blow", _sum("tag", &"prism_bounce", b) / x, 0.50)
	_ck("second hop", _sum("tag", &"prism_bounce", c) / x, 0.50)
	_ck("nothing comes back to the first", _n("tag", &"prism_bounce", a), 0)
	log_.clear()
	_blow([a, b, c])
	_go(0.5)
	_ck("a swing that hits three: hops", _n("tag", &"prism_bounce"), 2)
	_blow([a], 1.0, &"skill")
	_go(0.5)
	_ck("a skill does not hop", _n("tag", &"prism_bounce"), 2)
	_with()
	a = _foe(Vector2(0, -90))
	_foe(Vector2(300, -90))
	_blow([a])
	_go(0.5)
	_ck("300 apart: too far", _n("tag", &"prism_bounce"), 0)
	_with()
	_fight(6.0, 5, false)
	_go(0.9)                              # (a disc still in the air comes down and hops)
	var hit := {}
	for r in log_:
		if r.src == &"basic":
			hit[r.swing] = true
	_ck("the job's own swings: hops per swing that hit", _n("tag", &"prism_bounce") / maxf(hit.size(), 1.0), 2.0, 0.05)


func _t_bird() -> void:
	_with()
	_go(0.2)
	_ck("one bird", _extras("Bird"), 1)
	var e := _foe(Vector2(0, -250))
	_go(20.0)
	_ck("a peck in ATK", _sum("tag", &"prism_bird", e) / maxf(_n("tag", &"prism_bird", e), 1) / p.atk(), 1.8)
	_ck("pecks in 20 s", _n("tag", &"prism_bird", e), 20, 1.0)
	_homes[e] = p.position + Vector2(0, -380)
	_go(1.0)
	log_.clear()
	_go(4.0)
	_ck("380 away: none", _n("tag", &"prism_bird", e), 0)
	w.clear_all()
	await get_tree().process_frame           # (what the world frees is gone at the end of the frame)
	_go(0.2)
	_ck("it is back in the next round", _extras("Bird"), 1)


func _t_roots() -> void:
	var base := _plain()
	_with()
	var e := _foe(Vector2(0, -90))
	_ck("at once", _deal(e) / base, 1.0)
	_go(1.0)
	_ck("1 s of standing", _deal(e) / base, 1.28)
	_go(1.55)
	_ck("2.5 s", _deal(e) / base, 1.70)
	_go(3.0)
	_ck("the most", _deal(e) / base, 1.70)
	_hurt(0.05)
	_go(0.3)
	_ck("knocked about: they hold", _deal(e) / base, 1.70)
	_walk(Vector2.DOWN, 25.0)
	_go(0.2)
	_ck("a step of 25", _deal(e) / base, 1.70)
	_walk(Vector2.DOWN, 78.0)
	_ck("a walk of 78 pulls out one of the five", _deal(e) / base, 1.56)
	_walk(Vector2.UP, 160.0)
	_ck("another 160: two more", _deal(e) / base, 1.28)
	_walk(Vector2.DOWN, 210.0)
	_ck("210 more: none is left", _deal(e) / base, 1.0)


func _t_bowling() -> void:
	_with()
	_at_wall()
	var a := _foe(Vector2(0, -90), 0.5)
	var b := _foe(Vector2(0, -230))
	var c := _foe(Vector2(0, -360))
	var far := _foe(Vector2(0, -620))
	_blow([a])
	_go(1.2)
	_ck("the ball in ATK", _sum("tag", &"prism_bowling", b) / p.atk(), 2.0)
	_ck("it rolls on through the next", _sum("tag", &"prism_bowling", c) / p.atk(), 2.0)
	_ck("it stops after 430", _n("tag", &"prism_bowling", far), 0)
	_with()
	_at_wall()
	a = _foe(Vector2(0, -90), 0.5)
	b = _foe(Vector2(0, -150), 1.0)
	c = _foe(Vector2(0, -400))
	_blow([a])
	var t0 := G.t
	while G.t < t0 + 1.5 and _n("tag", &"prism_bowling", c) == 0:
		_go(DT)
	_ck("stun", c.stun_t, 0.4, 0.05)
	_go(1.2)
	_ck("whom a ball kills does not roll", _n("tag", &"prism_bowling", c), 1)
	_with()
	a = _foe(Vector2(0, -90))
	_foe(Vector2(0, -200))
	_blow([a])
	_go(1.0)
	_ck("nobody fell: no ball", _n("tag", &"prism_bowling"), 0)


func _t_hammer() -> void:
	_with()
	var a := _foe(Vector2(0, -90))
	var b := _foe(Vector2(70, -90))
	var c := _foe(Vector2(190, -90))
	_blow([a])
	_go(0.4)
	_ck("the mallet in ATK", _sum("tag", &"prism_hammer", a) / p.atk(), 9.0)
	_ck("and on the one beside him", _sum("tag", &"prism_hammer", b) / p.atk(), 9.0)
	_ck("190 away: none", _n("tag", &"prism_hammer", c), 0)
	_ck("stun", float(log_.back().stun), 0.6, 0.02)
	_go(3.3)
	_blow([a])
	_go(0.4)
	_ck("3.7 s later: not yet", _n("tag", &"prism_hammer", a), 1)
	_blow([a])
	_go(0.4)
	_ck("4.1 s later: again", _n("tag", &"prism_hammer", a), 2)


func _t_headstart() -> void:
	var base := _plain()
	_with()
	var e := _foe(Vector2(0, -90))
	_go(4.0)
	_ck("the first blow, after 4 s of waiting", _deal(e) / base, 1.60)
	_go(9.8)
	_ck("9.8 s later", _deal(e) / base, 1.60)
	_go(0.4)
	_ck("10.2 s later", _deal(e) / base, 1.0)
	p.emit1(&"stage_start", 6)
	_ck("the next round", _deal(e) / base, 1.60)


func _t_fists() -> void:
	_with()
	_stay = p.position
	p.input_locked = false
	G.cheat_invincible = true
	var a := _foe(Vector2(0, -90))
	_foe(Vector2(80, 0))
	_go(1.5)
	_ck("two near: nothing", _n("tag", &"prism_fists"), 0)
	var b := _foe(Vector2(-80, 0))
	var c := _foe(Vector2(0, 145.0 * p.area()))
	var d := _foe(Vector2(0, 240))
	log_.clear()
	_go(5.05)
	_ck("three near: one blow in ATK", _sum("tag", &"prism_fists", a) / maxf(_n("tag", &"prism_fists", a), 1) / p.atk(), 1.90)
	_ck("blows in 5 s", _n("tag", &"prism_fists", b), 5, 1.0)
	_ck("145 away: hit too", 1.0 if _n("tag", &"prism_fists", c) > 0 else 0.0, 1.0)
	_ck("240 away: not", _n("tag", &"prism_fists", d), 0)


func _t_runup() -> void:
	var base := _plain()
	_with()
	_at_wall()
	_walk(Vector2.UP, 80.0)
	_go(0.3)
	var e := _foe(Vector2(0, -90))
	var got := _deal(e) / base
	_ck("80 px of running", got, 1.5, 0.12)
	_ck("the next one is ordinary", _deal(e) / base, 1.0)
	_with()
	_at_wall()
	_walk(Vector2.UP, 420.0)
	e = _foe(Vector2(0, -90))
	_go(0.2)
	_ck("a skill does not use it", _deal(e, 1.0, &"skill") / _ref_skill, 1.0)
	_ck("240 and more: 2.5 times", _deal(e) / base, 2.50)


var _ref_skill: float:
	get:
		return p.atk() * p.stats.get_stat(&"skill_dmg")


func _t_stars() -> void:
	var base := _plain()
	var plain := _plain(1.0, &"skill")
	_with()
	_ck("crit chance added", p.stats.get_stat(&"crit"), 0.15)
	var e := _foe(Vector2(0, -90))
	p.cd_skill.start(12.0, 1.5)
	for i in 4:
		_blow([e], 1.0, &"basic", true)
		_go(0.3)
	_go(0.6)
	_ck("four crits: the cooldown runs on", p.cd_skill.left(), 12.0 - 1.8, 0.1)
	_blow([e], 1.0, &"basic", true)
	_go(0.3)
	_ck("five: it is back", p.cd_skill.left(), 0.0)
	_ck("a basic meanwhile is what it was", _deal(e) / base, 1.0)
	_cast()
	_ck("the skill that came back hits harder", _deal(e, 1.0, &"skill") / plain, 1.80)
	_go(1.5)
	_cast()
	_ck("the next one does not", _deal(e, 1.0, &"skill") / plain, 1.0)
	p.cd_skill.start(12.0, 4.8)
	for i in 5:
		_blow([e], 1.0, &"basic", true)
		_go(0.3)
	_ck("not before its floor (40 %)", 1.0 if p.cd_skill.left() > 9.0 else 0.0, 1.0)
	_go(3.6)
	_ck("then at once", p.cd_skill.left(), 0.0)
	p.cd_skill.start(12.0, 1.5)
	for i in 8:
		_blow([e])
		_go(0.3)
	_ck("no crits, no star", p.cd_skill.left(), 12.0 - 2.4, 0.1)


func _t_feast() -> void:
	_with()
	p.hp = p.max_hp * 0.3
	var es: Array = []
	es.append(_foe(Vector2(0, -100), 0.5))
	_cast()
	_blow(es, 1.0, &"skill")
	_go(0.7)
	_ck("one fell to a skill", p.hp / p.max_hp, 0.33)
	es.clear()
	for i in 5:
		es.append(_foe(Vector2(-150 + 60 * i, -100), 0.5))
	_cast()
	_blow(es, 1.0, &"skill")
	_go(0.7)
	_ck("five at once: four pieces", p.hp / p.max_hp, 0.45)
	_blow([_foe(Vector2(0, -90), 0.5)])
	_go(0.7)
	_ck("a basic kill gives none", p.hp / p.max_hp, 0.45)
	var boss := _foe(Vector2(0, -160), 100.0, &"brute", {}, true)
	_cast()
	_blow([boss], 8.2 / p.stats.get_stat(&"skill_dmg"), &"skill")
	_go(0.7)
	_ck("8 % of a boss", p.hp / p.max_hp, 0.48)
	_new([])
	p.hp = p.max_hp * 0.3
	_cast()
	_blow([_foe(Vector2(0, -90), 0.5)], 1.0, &"skill")
	_go(0.7)
	_ck("without the card", p.hp / p.max_hp, 0.30, 0.006)


func _t_drain() -> void:
	_with()
	p.hp = p.max_hp * 0.5
	var e := _foe(Vector2(0, -90))
	_go(1.1)
	var hp := p.hp
	var x := _deal(e, 1.0)
	_ck("share of a blow", (p.hp - hp) / x, 0.02, 0.0004)
	_go(1.1)
	hp = p.hp
	_blow([e], 400.0)
	_ck("one huge blow: at most, of max health", (p.hp - hp) / p.max_hp, 0.01, 0.0004)
	hp = p.hp
	for i in 60:
		_blow([e], 40.0)
		_go(DT)
	_ck("a second of them", (p.hp - hp) / p.max_hp, 0.01, 0.0005)
	p.hp = p.max_hp
	p.shield = 0.0
	e.hp = 1.0e9
	for i in 60:
		_blow([e], 400.0)
		_go(0.2)
	_ck("full: it becomes a shield, up to", p.shield / p.max_hp, 0.10)
	_new([])
	p.hp = p.max_hp * 0.5
	e = _foe(Vector2(0, -90))
	_blow([e], 400.0)
	_ck("without the card", p.hp / p.max_hp, 0.50, 0.002)


## Time passes, and the medic does not mend himself in it (his own trait would hide what the card takes).
func _uncared(sec: float) -> void:
	for i in int(round(sec / DT)):
		if p.job.id == &"medic":
			p.job.set(&"_lost", 0.0)
		_go(DT)


func _t_tab() -> void:
	_new([])
	var base := _hurt(0.2)
	_with()
	_ck("at once", _hurt(0.2) / base, 0.50)
	_uncared(2.5)
	_ck("2.5 s later", 1.0 - p.hp / p.max_hp, base * 0.75, 0.003)
	_uncared(2.6)
	_ck("5.1 s later: all of it", 1.0 - p.hp / p.max_hp, base, 0.002)
	_with()
	_hurt(0.2)
	_blow([_foe(Vector2(0, -90), 0.5)])
	_uncared(5.2)
	_ck("one fell: half of the rest is struck off", 1.0 - p.hp / p.max_hp, base * 0.75, 0.003)
	_with()
	p.hp = p.max_hp * 0.12
	_hurt(0.2)
	_uncared(5.2)
	_ck("the debt never kills", 1.0 if not p.dead and p.hp > 0.0 else 0.0, 1.0)
	for other: String in ["barrier", "guards"]:
		for cards: Array in [["prism:" + other, "prism:tab"], ["prism:tab", "prism:" + other]]:
			_new(Array(cards, TYPE_STRING, &"", null))
			_hurt(0.2)
			_uncared(5.2)
			_ck("what %s took is not on the slate (%s first)" % [other, cards[0]], p.hp / p.max_hp, 1.0)


func _t_guards() -> void:
	_new([])
	var base := _hurt(0.2)
	_with()
	for i in 3:
		_ck("blow %d" % (i + 1), _hurt(0.2), 0.0)
		w.hurt_player(p.max_hp * 0.2, p.position + Vector2(0, 40))
		_ck("   and the pause after it is the usual one", p.hp / p.max_hp, 1.0)
		_go(0.1)
	_ck("the fourth", _hurt(0.2), base)
	p.emit1(&"stage_start", 6)
	_ck("the next round gives one", _hurt(0.2), 0.0)
	_ck("and only one", _hurt(0.2), base)
	for i in 5:
		p.emit1(&"stage_start", 7 + i)
	p.hp = p.max_hp
	var held := 0
	while held < 9 and _hurt(0.05) == 0.0:
		held += 1
	_ck("five quiet rounds: never more than", held, 3)


# --- the six ------------------------------------------------------------------------------------------------------------

func _count(tag: StringName) -> int:
	var n := 0
	for x in w.extras:
		if not x.dead and (x is PrismsPlay.Bomb and tag == &"bomb" or x is PrismsPlay.Pig and tag == &"pig"
				or x is PrismsPlay.Boomer and tag == &"boomerang" or x is PrismsToys.Chalk and tag == &"chalk"
				or x is PrismsToys.Crayon and tag == &"crayon" or x is PrismsToys.Copy and tag == &"copy"
				or x is PrismsToys.Steps and tag == &"steps" or x is PrismsToys.Rock and tag == &"rock"
				or x is PrismsToys.Top and tag == &"top" or x is PrismsToys.Piano and tag == &"piano"
				or x is PrismsToys.Firework and tag == &"rocket" or x is PrismsToys.Tie and tag == &"rope"):
			n += 1
	return n


func _t_bomb() -> void:
	_with()
	var a := _foe(Vector2(0, -120))
	var b := _foe(Vector2(90, -120))
	var c := _foe(Vector2(240, -120))
	_blow([a, b])
	_go(0.1)
	_ck("a blow: one bomb", _count(&"bomb"), 1)
	_blow([b])
	_go(2.6)
	_ck("2.7 s later: not yet, and still one", _n("tag", &"prism_bomb") + _count(&"bomb"), 1)
	_go(0.6)
	_ck("3 s: the blast in ATK", _sum("tag", &"prism_bomb", a) / p.atk(), 9.0)
	_ck("and on the one beside him", _sum("tag", &"prism_bomb", b) / p.atk(), 9.0)
	_ck("240 away: none", _n("tag", &"prism_bomb", c), 0)
	_go(2.4)
	_blow([a])
	_go(0.1)
	_ck("2.7 s after the blast: no new one", _count(&"bomb"), 0)
	_go(0.5)
	_blow([a])
	_go(0.1)
	_ck("3.3 s after it: a new one", _count(&"bomb"), 1)
	w.clear_all()
	await get_tree().process_frame
	_go(3.2)
	_blow([_foe(Vector2(0, -120))])
	_go(0.1)
	_ck("its bearer went with the round: the next round has one again", _count(&"bomb"), 1)
	# the blow that throws it ends the round
	_with()
	_blow([_foe(Vector2(0, -120))])
	w.clear_all()
	await get_tree().process_frame
	p.emit1(&"stage_start", 6)
	_go(0.2)
	_blow([_foe(Vector2(0, -120))])
	_go(0.1)
	_ck("thrown by the last blow of a round: the next round has one", _count(&"bomb"), 1)
	# it changes hands
	_with()
	a = _foe(Vector2(0, -120), 50.0)
	b = _foe(Vector2(280, -120))
	_blow([a])
	_go(0.5)
	a.hp = 0.01
	_blow([a], 1.0, &"skill")
	_go(0.4)
	_ck("its bearer falls: it goes on", _count(&"bomb"), 1)
	_go(2.6)
	_ck("one hand on: the blast in ATK", _sum("tag", &"prism_bomb", b) / p.atk(), 13.5)
	_with()
	var row: Array[Enemy] = []
	for i in 7:
		row.append(_foe(Vector2(-300 + 100 * i, -120), 50.0))
	_blow([row[0]])
	_go(0.3)
	for i in 6:
		row[i].hp = 0.01
		_blow([row[i]], 1.0, &"skill")
		_go(0.3)
	_go(3.2)
	_ck("six hands on: never more than four count", _sum("tag", &"prism_bomb", row[6]) / p.atk(), 27.0)
	_with()
	a = _foe(Vector2(0, -120), 50.0)
	b = _foe(Vector2(0, 60))
	_blow([a])
	_go(0.5)
	b.position = a.position + Vector2(0, 420)
	_homes[b] = b.position
	a.hp = 0.01
	_blow([a], 1.0, &"skill")
	_go(0.1)
	_ck("nobody within 300: it goes off there and then", _count(&"bomb") + _n("tag", &"prism_bomb", b), 0)
	_ck("   it did", float((p.vars.prism_count as Dictionary).get(&"bomb", 0)), 1)
	# its bearer is only out of reach for a moment
	_with()
	a = _foe(Vector2(0, -120), 4000.0, &"stalker")
	b = _foe(Vector2(90, -120))
	_blow([a])
	_go(2.8)
	a.targetable = false
	_go(0.5)
	_ck("its bearer vanished: it waits, and does not go over", _count(&"bomb") + _n("tag", &"prism_bomb"), 1)
	a.targetable = true
	_go(0.1)
	_ck("he is back: the blast in ATK", _sum("tag", &"prism_bomb", a) / p.atk(), 9.0)
	_ck("   once", _n("tag", &"prism_bomb", b), 1)
	_new([])
	a = _foe(Vector2(0, -120))
	_blow([a])
	_go(3.3)
	_ck("without the card", log_.size(), 1)


func _t_boomerang() -> void:
	_with()
	_stay = p.position
	p.input_locked = false
	G.cheat_invincible = true
	var far := _foe(Vector2(0, -460))
	_go(2.0)
	_ck("460 away: not thrown", _n("tag", &"prism_boomerang"), 0)
	far.position = p.position + Vector2(0, -300)
	_homes[far] = far.position
	while _boom().t < 0.0:
		_go(DT)
	_go(1.0)
	_ck("out and back: it is hit twice", _n("tag", &"prism_boomerang", far), 2)
	_ck("one of them in ATK", _sum("tag", &"prism_boomerang", far) / 2.0 / p.atk(), 1.35)
	for i in 7:
		log_.clear()
		_go(1.25)
		if i in [0, 1, 4, 6]:
			_ck("caught %d times" % (i + 1), float(_last_of(&"prism_boomerang").amt) / p.atk(), 1.35 * (1.0 + 0.15 * mini(i + 1, 5)))
	while _boom().t < 0.5:
		_go(DT)
	_stay = p.position + Vector2(110, 0)
	while _boom().t >= 0.0:
		_go(DT)
	var gone := G.t
	while _boom().t < 0.0 and G.t < gone + 6.0:
		_go(DT)
	_ck("110 px off the spot: seconds until the next", G.t - gone, 2.5, 0.04)
	log_.clear()
	_go(1.0)
	_ck("and it starts over", float(_last_of(&"prism_boomerang").amt) / p.atk(), 1.35)
	w.clear_all()
	await get_tree().process_frame
	_go(0.2)
	_ck("he has it again in the next round", _count(&"boomerang"), 1)


func _boom() -> PrismsPlay.Boomer:
	for x in w.extras:
		if x is PrismsPlay.Boomer and not x.dead:
			return x
	return null


func _t_dice() -> void:
	_with()
	var a := _foe(Vector2(0, -90))
	var seen := {}
	var wrong := 0
	var worst := 0.0
	var back := 0
	for i in 60:
		p.cd_skill.start(60.0, 0.0)
		for k in 3:
			_blow([a])
			_go(0.05)
		if _n("tag", &"prism_dice") > 0:
			wrong += 1
		var one := _deal(a, 1.0, &"basic", i % 2 == 0)
		_go(1.0)
		var n := int(p.vars.get(&"prism_dice_last", 0))
		seen[n] = int(seen.get(n, 0)) + 1
		if _n("tag", &"prism_dice", a) != n:
			wrong += 1
		worst = maxf(worst, absf(_sum("tag", &"prism_dice", a) / maxf(one * n, 0.001) - 1.0))
		if p.cd_skill.ready() != (n == 6):
			back += 1
		log_.clear()
	_ck("60 throws: every face comes up", seen.size(), 6)
	_ck("   as many blows as it shows, only after the fourth", wrong, 0)
	_ck("   each as hard as the fourth (largest error)", worst, 0.0, 0.004)
	_ck("   a six and only a six brings the skill back", back, 0)
	print("   faces %s" % seen)
	for i in 5:
		_blow([a], 1.0, &"skill")
	_go(1.0)
	_ck("skills do not count", _n("tag", &"prism_dice"), 0)
	a.die(Hit.make(&"proc", 0.0))
	var b: Enemy = null
	while int(p.vars.get(&"prism_dice_last", 0)) != 6 or b == null:
		b = _foe(Vector2(0, -90), 50.0)
		var c := _foe(Vector2(120, -90))
		log_.clear()
		p.cd_skill.start(60.0, 20.0)
		for k in 4:
			_blow([b])
			_go(0.05)
		b.hp = 0.01
		_blow([b], 1.0, &"skill")
		_go(1.0)
		_ck("the first one is down: the next one takes them", _n("tag", &"prism_dice", c), int(p.vars[&"prism_dice_last"]))
		c.die(Hit.make(&"proc", 0.0))
	_ck("a six, but not before the floor of the cooldown", p.cd_skill.left(), 20.0 - 1.2, 0.2)


func _t_piggy() -> void:
	_with()
	var a := _foe(Vector2(0, -120))
	_go(0.1)
	_ck("one pig", _count(&"pig"), 1)
	_cast()
	_go(0.8)
	_ck("empty: nothing comes out", _n("tag", &"prism_piggy"), 0)
	var x := _deal(a, 4.0) + _deal(a, 2.0, &"skill")
	_blow([a], 5.0, &"proc")
	_cast()
	_go(0.8)
	_ck("one enemy takes all five coins", _n("tag", &"prism_piggy", a), 5)
	_ck("together, against what he dealt", _sum("tag", &"prism_piggy", a) / x, 0.30)
	log_.clear()
	_cast()
	_go(0.8)
	_ck("it is empty again", _n("tag", &"prism_piggy"), 0)
	var es: Array[Enemy] = []
	for i in 4:
		es.append(_foe(Vector2(-120 + 80 * i, -200)))
	x = _deal(a, 8.0)
	_cast()
	_go(0.8)
	_ck("five enemies: one coin each", _sum("tag", &"prism_piggy", es[2]) / x, 0.06)
	log_.clear()
	_blow([a], 200.0)
	_blow([a], 200.0)
	_cast()
	_go(0.8)
	_ck("full: ten times ATK, twice", _sum("tag", &"prism_piggy") / p.atk(), 20.0, 0.13)
	log_.clear()
	_blow([a], 30.0)
	_cast()
	_go(0.8)
	_ck("nine tenths full: no more than that", _sum("tag", &"prism_piggy") / p.atk(), 9.0, 0.06)
	# what is in it is kept with the run
	_blow([a], 16.66)
	_ck("what is saved with the run", float(p.pack_keeps().get("piggy", -1.0)), 0.5, 0.01)


func _t_statues() -> void:
	var base := _plain()
	_with()
	var a := _foe(Vector2(0, -90))
	var far := _foe(Vector2(250, -400))
	var boss := _foe(Vector2(-160, -160), 4000.0, &"brute", {}, true)
	_ck("before the skill", _deal(a) / base, 1.0)
	var red := far.warn_circle(p.position, 80.0, 1.0, 5.0)
	_cast()
	_go(0.05)
	_ck("everybody stands still", a.stun_t, 1.5, 0.05)
	_ck("the far one too", far.stun_t, 1.5, 0.05)
	_ck("its attack is off", 1.0 if red.cancelled else 0.0, 1.0)
	_ck("a boss: a leader's share alone, never the brute's own on top", boss.stun_t, 0.45 - 0.05, 0.03)
	_ck("a blow on one of them", _deal(a) / base, 1.50)
	_ck("a trait's too", _deal(a, 1.0, &"proc") / base, 1.50)
	_go(0.5)
	_ck("0.55 s: the boss is through", _deal(boss) / base, 1.0)
	_ck("   and his meta says so", 1.0 if float(boss.get_meta(PrismsPlay.M_STATUE, 0.0)) < G.t else 0.0, 1.0)
	_go(0.85)
	_ck("1.4 s: still", _deal(a) / base, 1.50)
	_go(0.2)
	_ck("1.6 s: over", _deal(a) / base, 1.0)
	_go(2.2)
	_cast()
	_go(0.05)
	_ck("3.8 s after the first: not yet", maxf(a.stun_t, 0.0), 0.0)
	_go(0.3)
	p.cast_id += 1
	p.emit1(&"skill", &"sub")
	_go(0.05)
	_ck("4.2 s after it, the inherited skill: again", a.stun_t, 1.5, 0.06)
	_with()
	a = _foe(Vector2(0, -90))
	var lead := _foe(Vector2(-160, -160), 4000.0, &"charger", {"champ": true, "elite": &"swift"})
	_cast()
	_go(0.05)
	_ck("the leader of a boss round counts as a boss", lead.stun_t, 0.45 - 0.05, 0.03)
	_ck("   the crowd round him does not", a.stun_t, 1.5, 0.05)
	_new([])
	a = _foe(Vector2(0, -90))
	_cast()
	_go(0.05)
	_ck("without the card", a.stun_t, 0.0)


func _t_bonk() -> void:
	_with()
	var a := _foe(Vector2(0, -120))
	var es: Array[Enemy] = []
	for i in 6:
		var e := _foe(Vector2(0, -120) + Vector2.from_angle(TAU * i / 6.0) * (150.0 if i < 5 else 200.0))
		_homes.erase(e)
		es.append(e)
	var out := _foe(Vector2(0, -120) + Vector2(300, 0))
	_blow([a])
	_go(0.3)
	_ck("the heads: one in ATK", _sum("tag", &"prism_bonk", a) / p.atk(), 3.0)
	_ck("six of them", _n("tag", &"prism_bonk"), 6)
	_ck("300 away: not", _n("tag", &"prism_bonk", out), 0)
	var near := 0
	for i in 5:
		if es[i].position.distance_to(a.position) < 90.0:
			near += 1
	_ck("they stand round the first", near, 5)
	_ck("stun", es[0].stun_t, 0.9, 0.12)
	_go(5.3)
	_blow([a])
	_go(0.4)
	_ck("5.6 s later: not yet", _n("tag", &"prism_bonk", a), 1)
	_go(0.1)
	_blow([a])
	_go(0.4)
	_ck("6.1 s later: again", _n("tag", &"prism_bonk", a), 2)
	_with()
	a = _foe(Vector2(0, -120))
	var boss := _foe(Vector2(150, -120), 4000.0, &"brute", {}, true)
	_homes.erase(boss)
	var at := boss.position
	_blow([a])
	_go(0.3)
	_ck("a boss is not pulled", boss.position.distance_to(at), 0.0, 14.0)
	_ck("but it is struck", _sum("tag", &"prism_bonk", boss) / p.atk(), 3.0)
	_ck("its stun: a leader's share alone, never the brute's own on top", boss.stun_t, 0.3 - 0.1, 0.03)
	_with()
	a = _foe(Vector2(0, -120))
	var lead := _foe(Vector2(150, -120), 4000.0, &"charger", {"champ": true, "elite": &"swift"})
	_homes.erase(lead)
	at = lead.position
	_blow([a])
	_go(0.25)
	_ck("the leader of a boss round is not pulled either", lead.position.distance_to(at), 0.0, 14.0)
	_ck("   he is struck", _sum("tag", &"prism_bonk", lead) / p.atk(), 3.0)
	_ck("   and stunned as a boss is", lead.stun_t, 0.3 - 0.03, 0.03)
	_ck("   the other one as anybody", a.stun_t, 1.0 - 0.03, 0.03)
	_new([])
	a = _foe(Vector2(0, -120))
	_blow([a])
	_go(0.5)
	_ck("without the card", log_.size(), 1)


# --- the toys (prisms_toys.gd) -----------------------------------------------------------------------------------------

func _pulses(id: StringName = &"") -> int:
	var n: Dictionary = p.vars.get(&"prism_count", {})
	return int(n.get(StringName(_id) if id == &"" else id, 0))


## A scripted thumb runs round a circle of `r` about `mid` (push = how far the stick is pushed; clumsy = only
## in steps of 45 degrees and never quite round) until a loop shuts or `most` seconds are over: seconds it took, -1 = never.
func _circle(mid: Vector2, r: float, push: float = 1.0, most: float = 5.0, clumsy: bool = false) -> float:
	p.position = mid + Vector2(0, r)
	p.vel = Vector2.ZERO
	p.input_locked = false
	G.cheat_invincible = true
	var had := _pulses()
	var from := G.t
	while G.t - from < most and _pulses() == had:
		var out := p.position - mid
		var want := r * (1.0 + (0.22 * sin(out.angle() * 2.0 + 1.0) if clumsy else 0.0))
		var dir := out.orthogonal().normalized() + out.normalized() * clampf((want - out.length()) / 30.0, -1.0, 1.0)
		if clumsy:
			dir = Vector2.from_angle(snappedf(dir.angle(), PI * 0.25))
		Pad.stick = dir.normalized() * push
		_go(DT)
	var took := G.t - from if _pulses() > had else -1.0
	Pad.stick = Vector2.ZERO
	p.vel = Vector2.ZERO
	p.input_locked = true
	_go(0.4)
	G.cheat_invincible = false
	return took


func _t_loop() -> void:
	var mid := Cfg.ARENA.get_center()
	_with()
	_go(0.1)
	_ck("one line", _count(&"chalk"), 1)
	_ck("one crayon", _count(&"crayon"), 1)
	p.position = mid
	var a := _foe(Vector2(0, 0))
	var out := _foe(Vector2(260, -300))
	var took := _circle(mid, 90.0)
	print("LOOP r=90 shut after %.2f s, move %.0f" % [took, p.stats.get_stat(&"move")])
	_ck("a circle of 90 shuts", 1.0 if took > 0.0 else 0.0, 1.0)
	_ck("inside: ATK x", _sum("tag", &"prism_loop", a) / p.atk(), 9.0)
	_ck("outside: nothing", _n("tag", &"prism_loop", out), 0)
	_ck("one blow each", _n("tag", &"prism_loop", a), 1)
	for r: float in [55.0, 70.0, 110.0, 125.0]:
		took = _circle(mid, r)
		print("LOOP r=%.0f shut after %.2f s" % [r, took])
		_ck("a circle of %.0f shuts" % r, 1.0 if took > 0.0 else 0.0, 1.0)
	took = _circle(mid, 85.0, 0.6)
	print("LOOP r=85 stick at 0.6 shut after %.2f s" % took)
	took = _circle(mid, 80.0, 1.0, 5.0, true)
	print("LOOP r=80 clumsy shut after %.2f s" % took)
	_ck("a clumsy circle shuts", 1.0 if took > 0.0 else 0.0, 1.0)
	_ck("a tiny one does not", 1.0 if _circle(mid, 26.0, 1.0, 4.0) > 0.0 else 0.0, 0.0)
	# there and back again: no loop
	var had := _pulses()
	p.position = mid + Vector2(-90, 60)
	_go(0.1)
	_chalk().wipe()
	for i in 4:
		_walk(Vector2(1.0 if i % 2 == 0 else -1.0, 0.12), 170.0)
	_ck("there and back is no loop", _pulses() - had, 0)
	# they are pulled together, a boss is not
	_with()
	var free := _foe(Vector2(60, 0))
	var free2 := _foe(Vector2(-60, 0))
	var boss := _foe(Vector2(0, 40), 4000.0, &"grunt", {}, true)
	_homes.erase(free)
	_homes.erase(free2)
	_homes.erase(boss)
	G.cheat_invincible = true
	p.position = mid + Vector2(0, 95)
	_go(DT)
	var apart := 0.0
	for i in 40:
		if _n("tag", &"prism_loop") > 0:
			break
		apart = free.position.distance_to(free2.position)
		if _pulses() == 0:
			p.position = mid + Vector2(0, 95).rotated(TAU * (i + 1) / 40.0)
		_go(DT)
	_go(0.25)
	G.cheat_invincible = false
	print("LOOP two of them %.0f px apart -> %.0f, the boss went %.0f" % [apart, free.position.distance_to(free2.position), boss.position.distance_to(mid + Vector2(0, 40))])
	_ck("they are dragged together", 1.0 if free.position.distance_to(free2.position) < apart * 0.7 else 0.0, 1.0)
	_ck("a boss: the same blow", _sum("tag", &"prism_loop", boss) / p.atk(), 9.0)
	# who stands on the line is pricked, once a second
	_with()
	_go(0.1)
	_walk(Vector2.RIGHT, 160.0)
	var on_it := _foe(Vector2(-90, 0))
	var off_it := _foe(Vector2(-90, 90))
	log_.clear()
	_go(3.05)
	_ck("on the line: ATK x", _sum("tag", &"prism_loop_line", on_it) / maxf(_n("tag", &"prism_loop_line", on_it), 1) / p.atk(), 0.60)
	_ck("... in 3 s", _n("tag", &"prism_loop_line", on_it), 3)
	_ck("beside the line: nothing", _n("tag", &"prism_loop_line", off_it), 0)
	# nobody inside: it stays open, and shuts the moment somebody is
	_with()
	_foe(Vector2(260, -300))
	_ck("an empty loop stays open", 1.0 if _circle(mid, 90.0, 1.0, 3.0) > 0.0 else 0.0, 0.0)
	_ck("it strikes nobody", _n("tag", &"prism_loop"), 0)
	# it wears off, a new round begins with none, and it comes back after the floor was swept
	_walk(Vector2.LEFT, 120.0)
	_go(PrismsToys.LOOP_LIFE / PrismsToys.LOOP_REST + 0.1)
	_ck("gone after 5 s", _chalk().n, 1 if _chalk().n == 1 else 0)
	_walk(Vector2.RIGHT, 120.0)
	p.emit1(&"stage_start", 6)
	_ck("a new round: no line", _chalk().n, 0)
	w.clear_all()
	_go(0.1)
	_ck("after the sweep: one line", _count(&"chalk"), 1)
	_ck("after the sweep: one crayon", _count(&"crayon"), 1)


func _t_copycat() -> void:
	_with()
	var a := _foe(Vector2(0, -90))
	_go(1.2)
	_ck("one of him", _count(&"copy"), 1)
	var x := _deal(a)
	_go(0.9)
	_ck("0.9 s later: not yet", _n("tag", &"prism_copycat"), 0)
	_go(0.2)
	_ck("1.1 s: the share", _sum("tag", &"prism_copycat", a) / x, 0.55)
	_go(2.5)
	_ck("he does not copy himself", _n("tag", &"prism_copycat"), 1)
	x = _deal(a, 1.0, &"basic", true)
	_go(1.1)
	_ck("a critical one: the same share", _last_of(&"prism_copycat").amt / x, 0.55)
	_blow([a], 1.0, &"skill")
	_go(1.2)
	_ck("a skill is not copied", _n("tag", &"prism_copycat"), 2)
	var b := _foe(Vector2(0, -260))
	x = _deal(b)
	_go(1.5)
	_ck("from afar he throws: the share", _sum("tag", &"prism_copycat", b) / x, 0.55)
	# the one he wants is gone: the next best, and nobody when nobody is there
	_with()
	a = _foe(Vector2(0, -90), 0.5)
	b = _foe(Vector2(50, -90))
	_go(1.2)
	_blow([a])
	_go(1.1)
	_ck("the first fell: he hits the one beside it", _n("tag", &"prism_copycat", b), 1)
	_with()
	a = _foe(Vector2(0, -90))
	_go(1.2)
	_blow([a])
	_homes[a] = p.position + Vector2(0, -420)
	_go(1.6)
	_ck("nobody left in reach: none", _n("tag", &"prism_copycat"), 0)
	_with()
	a = _foe(Vector2(0, -90))
	_go(1.2)
	_blow([a])
	p.emit1(&"stage_start", 6)
	_go(1.6)
	_ck("a new round owes nothing", _n("tag", &"prism_copycat"), 0)
	w.clear_all()
	_go(0.1)
	_ck("after the sweep: one again", _count(&"copy"), 1)
	_with()
	_fight(8.0, 3, false)
	_go(1.5)
	var own := 0.0
	for r in log_:
		if r.src == &"basic":
			own += float(r.amt)
	# (a swing whose enemies are all gone a second later is copied into the air: up to a seventeenth of them, as ever)
	_ck("the job's own swings: of what they are worth", _sum("tag", &"prism_copycat") / maxf(own, 0.01) / PrismsToys.COPY_SHARE, 1.0, 0.057)


func _t_giant() -> void:
	_with()
	var area := p.area()
	var near := _foe(Vector2(0, -90))
	var far := _foe(Vector2(0, -200))
	var plain := _deal(far)
	p.emit1(&"skill", &"skill")
	_go(0.2)
	_ck("still growing: no step yet", _n("tag", &"prism_giant"), 0)
	_go(0.3)
	_ck("he comes down: ATK x", _sum("tag", &"prism_giant", near) / p.atk(), 3.0)
	_ck("200 away: nothing", _n("tag", &"prism_giant", far), 0)
	_ck("twice his size", p.big, 2.0, 0.12)
	_ck("his basics hit harder", _deal(far) / plain, 1.40)
	_ck("his blows reach further", p.area() / area, 1.4)
	_ck("the place he can be hit at", p.radius, Cfg.PLAYER_RADIUS)
	_go(1.0)
	_ck("standing still he steps on nobody", _n("tag", &"prism_giant"), 1)
	_foe(Vector2(90, 6))
	_foe(Vector2(170, 6))
	log_.clear()
	_walk(Vector2.RIGHT, 240.0)
	print("GIANT 240 px: %d steps on somebody" % _n("tag", &"prism_giant"))
	_ck("a step: ATK x", _sum("tag", &"prism_giant") / maxf(_n("tag", &"prism_giant"), 1) / p.atk(), 1.2)
	_ck("both were stepped on", 1.0 if _n("tag", &"prism_giant") >= 2 else 0.0, 1.0)
	_go(2.0)
	_ck("4 s later he is small", p.big, 1.0)
	_ck("and hits as before", _deal(far) / plain, 1.0)
	_ck("and reaches as before", p.area() / area, 1.0)
	log_.clear()
	_walk(Vector2.LEFT, 240.0)
	_ck("small: he steps on nobody", _n("tag", &"prism_giant"), 0)
	p.emit1(&"skill", &"skill")
	_go(1.0)
	p.emit1(&"stage_start", 6)
	_ck("a new round begins small", p.big * p.wide, 1.0)
	p.emit1(&"skill", &"skill")
	_go(1.0)
	_new([])
	_ck("a new run begins small", p.big * p.wide, 1.0)


func _ducks_out() -> int:
	var n := 0
	for x in w.extras:
		if x is PrismsToys.Duck and not x.dead and (x as PrismsToys.Duck).mode != PrismsToys.Duck.FLEE:
			n += 1
	return n


func _duck_at() -> Vector2:
	for x in w.extras:
		if x is PrismsToys.Duck and not x.dead:
			return (x as Node2D).position
	return p.position


func _fell(n: int) -> void:
	for i in n:
		_blow([_foe(Vector2(0, -160), 0.5)])
		_go(DT)


func _t_ducks() -> void:
	_with()
	_go(0.1)
	_ck("one is there at once", _ducks_out(), 1)
	_go(1.0)
	var e := _foe(_duck_at() + Vector2(0, -26) - p.position)
	log_.clear()
	_go(14.0)
	_ck("a peck in ATK", _sum("tag", &"prism_ducks", e) / maxf(_n("tag", &"prism_ducks", e), 1) / p.atk(), 1.1)
	_ck("pecks of one in 14 s", _n("tag", &"prism_ducks", e), 11, 1.5)
	_with()
	_go(0.1)
	_fell(3)
	_ck("three fell: no other", _ducks_out(), 1)
	_fell(1)
	_ck("the fourth: an egg", _ducks_out(), 2)
	_fell(4 * 7)
	_ck("six at most", _ducks_out(), 6)
	var keep := p.pack_keeps()
	_hurt(0.05)
	_ck("he is hit: one runs away", _ducks_out(), 5)
	_go(1.4)
	_ck("and only one", _ducks_out(), 5)
	w.clear_all()
	p.emit1(&"stage_start", 6)
	_go(0.1)
	_ck("the next round has all five", _ducks_out(), 5)
	for i in 4:
		p.position = Cfg.ARENA.get_center() + Vector2(0.0, 240.0 if i % 2 == 0 else -240.0)      # (as the ninja does)
		_go(0.1)
	_ck("he blinks across the court: still five", _ducks_out(), 5)
	_go(1.0)
	_ck("... and they caught up with him", float(_duck_at().distance_to(p.position) < 90.0), 1.0)
	p.position = Cfg.ARENA.get_center()
	_with()
	p.unpack_keeps(keep)
	_go(0.1)
	_ck("a run that goes on has its six", _ducks_out(), 6)
	_with()
	_fell(6)
	keep = p.pack_keeps()
	_with()
	p.unpack_keeps(keep)
	_go(0.1)
	_fell(2)
	_ck("and the two that fell since the last", _ducks_out(), 3)
	_with()
	_go(1.0)
	_hurt(0.05)
	_ck("the only one is gone", _ducks_out(), 0)
	keep = p.pack_keeps()
	_with()
	p.unpack_keeps(keep)
	_go(0.1)
	_ck("also in a run that goes on", _ducks_out(), 0)
	p.emit1(&"stage_start", 6)
	_go(0.1)
	_ck("a new round: it is back", _ducks_out(), 1)


## An enemy's shot from `from` (seen from him) that flies at him.
func _shot(from: Vector2) -> float:
	var was := p.hp
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	p.facing = 1
	w.shoot({"team": 1, "pos": p.position + from, "vel": -from.normalized() * 400.0, "radius": 8.0, "amount": p.max_hp * 0.1, "range": 700.0})
	_go(1.4)
	p.push = Vector2.ZERO
	p.position = Cfg.ARENA.get_center()
	return (was - p.hp) / p.max_hp


func _t_umbrella() -> void:
	var base := _hurt_plain()
	_with()
	var back := _foe(Vector2(-240, 0))
	_ck("from behind: nothing", _shot(Vector2(-200, 0)), 0.0)
	_ck("it flies home: ATK x", _sum("tag", &"prism_umbrella", back) / p.atk(), 1.5)
	_ck("from the side: nothing", _shot(Vector2(0, -200)) + _shot(Vector2(40, 200)), 0.0)
	_ck("from the front: it hits", _shot(Vector2(200, 30)) / base, 1.0)
	p.facing = 1
	_with()
	p.facing = 1
	var hand := _foe(Vector2(-50, 0))
	_ck("a blow by hand from behind: nothing", _hurt(0.1, Vector2(-50, 0)) / base, 0.0)
	_go(0.2)
	_ck("... he bounces off: ATK x", _sum("tag", &"prism_umbrella", hand) / p.atk(), 0.5)
	_ck("what goes off under his feet: all of it", _hurt(0.1, Vector2(0, 0)) / base, 1.0)
	p.facing = 1
	_ck("... from the front: all of it", _hurt(0.1, Vector2(50, 0)) / base, 1.0)
	# the long straight one of a sharpshooter
	# whichever card he took first, what the umbrella stops is no blow for the others
	for first: String in ["guards", "tab"]:
		_new(["prism:" + first, "prism:umbrella"] as Array[String])
		p.facing = 1
		_foe(Vector2(-50, 0))
		_ck("stopped with %s in hand: nothing at once" % first, _hurt(0.1, Vector2(-50, 0)), 0.0)
		if first == "guards":
			_ck("   no shield is spent on it", int(p.vars.get(&"prism_guards_left", 0)), 3)
		else:
			_uncared(5.2)
			_ck("   and nothing on the slate", 1.0 - p.hp / p.max_hp, 0.0)
	for side: float in [-1.0, 1.0]:
		_with()
		p.facing = 1
		var far := _foe(Vector2(300 * side, 0))
		var was := p.hp
		far.warn_strip(far.position, Vector2(-side, 0), 600.0, 26.0, 0.2, p.max_hp * 0.1)
		p.invuln_until = 0.0
		_go(1.2)
		p.position = Cfg.ARENA.get_center()
		_ck("a long straight shot from %s" % ("behind: nothing" if side < 0.0 else "the front: it hits"), (was - p.hp) / p.max_hp / base, 0.0 if side < 0.0 else 1.0)
		_ck("... flies home", _n("tag", &"prism_umbrella", far), 1 if side < 0.0 else 0)


func _steps() -> PrismsToys.Steps:
	for x in w.extras:
		if x is PrismsToys.Steps and not x.dead:
			return x as PrismsToys.Steps
	return null


## He stands on these stones, one after the other.
func _hop(which: Array) -> void:
	for i: int in which:
		var s := _steps()
		if s == null:
			return
		p.position = s.at[i]
		_go(0.05)
	p.position = Cfg.ARENA.get_center()


func _t_stones() -> void:
	_with()
	_go(1.0)
	_ck("nobody to hit: no stones", _count(&"steps"), 0)
	var a := _foe(Vector2(0, -200))
	_go(0.6)
	_ck("four stones come up", _count(&"steps"), 1)
	var s := _steps()
	var near := INF
	for i in 4:
		for o in i:
			near = minf(near, s.at[i].distance_to(s.at[o]))
	_ck("no two on one spot", 1.0 if near >= 60.0 else 0.0, 1.0)
	_hop([2, 0])
	_ck("he hops", 1.0 if p.z > 1.0 else 0.0, 1.0)
	_go(0.5)
	_hop([3, 3, 0])
	_ck("three of them, in any order: nothing yet", _n("tag", &"prism_stones") + _pulses(), 0)
	_hop([1])
	_ck("the fourth: up they go", _pulses(), 1)
	_go(1.2)
	_ck("one enemy: all four on it", _n("tag", &"prism_stones", a), 4)
	_ck("each: ATK x", _sum("tag", &"prism_stones", a) / 4.0 / p.atk(), PrismsToys.STONE_MULT)
	_ck("it is dizzy", 1.0 if a.stun_t > 0.0 else 0.0, 1.0)
	_ck("no new ones yet", _count(&"steps"), 0)
	_go(PrismsToys.STONE_WAIT - 1.2 + 0.1)
	_ck("the next four come up", _count(&"steps"), 1)
	# four enemies: one each, a fifth none
	_with()
	var all: Array[Enemy] = []
	for q: Vector2 in [Vector2(0, -150), Vector2(170, 0), Vector2(-170, 0), Vector2(0, 170), Vector2(0, 330)]:
		all.append(_foe(q))
	_go(0.9)
	_hop([0, 1, 2, 3])
	_go(1.2)
	var got := []
	for e in all:
		got.append(_n("tag", &"prism_stones", e))
	print("STONES five of them got %s" % [got])
	_ck("four enemies: one stone each", 1.0 if got == [1, 1, 1, 1, 0] else 0.0, 1.0)
	# the ones he runs away from follow him
	_with()
	_foe(Vector2(0, -200))
	_go(0.9)
	s = _steps()
	var from := s.at.duplicate()
	_walk(Vector2(0.2, 1.0), 260.0)
	var moved := 0
	for i in 4:
		moved += 1 if s.at[i] != from[i] and s.at[i].distance_to(p.position) < 260.0 else 0
	print("STONES %d of 4 followed him" % moved)
	_ck("the ones he leaves behind follow", 1.0 if moved >= 1 else 0.0, 1.0)
	# a new round, a sweep, his end
	_hop([0, 1])
	w.clear_all()
	p.emit1(&"stage_start", 6)
	_ck("the sweep takes them", _count(&"steps") + _count(&"rock"), 0)
	_foe(Vector2(0, -200))
	_go(0.9)
	_ck("a new round: four new ones", 1.0 if _steps() != null and _steps().n_on == 0 else 0.0, 1.0)


func _the_top() -> PrismsToys.Top:
	for x in w.extras:
		if x is PrismsToys.Top and not x.dead:
			return x as PrismsToys.Top
	return null


func _t_top() -> void:
	_with()
	_go(0.5)
	_ck("no skill: no top", _count(&"top"), 0)
	p.position = Cfg.ARENA.get_center() + Vector2(0, 200)
	var a := _foe(Vector2(0, -150))
	_cast()
	_ck("a skill: one top", _count(&"top"), 1)
	_go(1.0)
	_ck("it runs into them: ATK x", float(log_[0].amt) / p.atk() if not log_.is_empty() else 0.0, PrismsToys.TOP_MULT)
	_go(4.0)
	var gap := INF
	for i in range(1, log_.size()):
		gap = minf(gap, float(log_[i].t) - float(log_[i - 1].t))
	print("TOP one enemy: %d blows in 5 s, at least %.2f s apart" % [_n("tag", &"prism_top", a), gap])
	_ck("the same one at most every 0.45 s", 1.0 if gap >= PrismsToys.TOP_GAP - 0.02 else 0.0, 1.0)
	_go(2.1)
	_ck("7 s: it has fallen over", 1.0 if _the_top() != null and _the_top().fall >= 0.0 else 0.0, 1.0)
	var had := log_.size()
	_go(1.2)
	_ck("... strikes nobody, and is gone", _count(&"top") + log_.size() - had, 0)
	# he runs into it: it hits harder every time, five times at most
	_with()
	p.input_locked = false
	_stay = Cfg.ARENA.get_center()
	_cast()
	for i in 7:
		_go(0.7)
		var k := _the_top()
		k.position = p.position
		k.left = 3.0
		_go(DT)
		_ck("whip %d" % (i + 1), k.level, mini(i + 1, PrismsToys.TOP_MAX))
		_ck("... and it goes on for 7 s", k.left, PrismsToys.TOP_LIFE)
	p.input_locked = true
	_stay = Vector2.INF
	a = _foe(Vector2(0, -150))
	_the_top().position = a.position + Vector2(0, 90)
	_the_top().vel = Vector2.UP
	log_.clear()
	_go(1.0)
	_ck("after five whips: ATK x", float(log_[0].amt) / p.atk() if not log_.is_empty() else 0.0, PrismsToys.TOP_MULT * 2.0)
	var top := _the_top()
	top.level = 2
	_cast()
	_ck("another skill whips it too", top.level, 3)
	_ck("... there is only one", _count(&"top"), 1)
	_go(6.0)
	_ck("it stays on the field", 1.0 if Cfg.ARENA.has_point(top.position) else 0.0, 1.0)
	w.clear_all()
	p.emit1(&"stage_start", 6)
	_go(0.2)
	_ck("the sweep takes it", _count(&"top"), 0)
	_foe(Vector2(0, -150))
	_cast()
	_ck("a new round: a new one, weak again", _the_top().level if _the_top() != null else -1, 0)


func _t_piano() -> void:
	_with()
	_cast()
	_go(1.5)
	_ck("nobody there: it waits", _count(&"piano"), 0)
	var a := _foe(Vector2(0, -200))
	var b := _foe(Vector2(40, -210))
	var far := _foe(Vector2(0, 120))
	_go(0.1)
	_ck("the first skill: one falls", _count(&"piano"), 1)
	_go(0.7)
	_ck("not yet", log_.size(), 0)
	_go(0.4)
	_ck("on the two together: ATK x", _sum("tag", &"prism_piano", a) / p.atk(), PrismsToys.PIANO_MULT)
	_ck("... both", _sum("tag", &"prism_piano", b) / p.atk(), PrismsToys.PIANO_MULT)
	_ck("... not on the one alone", _n("tag", &"prism_piano", far), 0)
	_go(0.3)
	_ck("... a key hits that one: ATK x", _sum("tag", &"prism_piano_key", far) / p.atk(), PrismsToys.PIANO_KEY)
	_ck("... and nobody else", _n("tag", &"prism_piano_key"), 1)
	_ck("they are dizzy", 1.0 if a.stun_t > 0.0 else 0.0, 1.0)
	_go(2.0)
	_ck("it does not lie there for ever", _count(&"piano"), 0)
	_cast()
	_cast()
	_go(1.5)
	_ck("two more skills: nothing", _n("tag", &"prism_piano", a), 1)
	_cast()
	_go(1.5)
	_ck("the third: the next one", _n("tag", &"prism_piano", a), 2)
	_cast()
	var keep := p.pack_keeps()
	_with()
	p.unpack_keeps(keep)
	a = _foe(Vector2(0, -200))
	_cast()
	_go(1.5)
	_ck("a run that goes on: the second skill of three", _n("tag", &"prism_piano", a), 0)
	_cast()
	_go(1.5)
	_ck("... and the third", _n("tag", &"prism_piano", a), 1)
	_cast()
	_cast()
	_cast()
	_go(0.3)
	w.clear_all()
	p.emit1(&"stage_start", 6)
	_go(2.0)
	_ck("the sweep takes the one in the air", _count(&"piano"), 0)


func _t_rocket() -> void:
	_with()
	_go(2.0)
	_ck("one stands there at once", _count(&"rocket"), 1)
	_ck("nobody to hit: it waits", log_.size(), 0)
	var all: Array[Enemy] = []
	for i in 7:
		all.append(_foe(Vector2(-90 + 30 * i, -190)))
	_go(1.8)
	_ck("it is gone", _count(&"rocket"), 0)
	_ck("five of seven are hit", _n("tag", &"prism_rocket"), 5)
	var most := 0
	for e in all:
		most = maxi(most, _n("tag", &"prism_rocket", e))
	_ck("... once each", most, 1)
	_ck("each: ATK x", _sum("tag", &"prism_rocket") / 5.0 / p.atk(), PrismsToys.ROCKET_MULT)
	for e in all:
		_homes.erase(e)
		e.position = Vector2(0, -4000)
		e.targetable = false
	log_.clear()
	_fell(5)
	_ck("five fell: none", _count(&"rocket"), 0)
	_fell(1)
	_go(0.05)
	_ck("the sixth: a rocket", _count(&"rocket"), 1)
	var keep := p.pack_keeps()
	_fell(6 * 6)
	_go(0.05)
	_ck("three at most", _count(&"rocket"), 3)
	w.clear_all()
	p.emit1(&"stage_start", 6)
	_go(0.05)
	_ck("those that waited stand there in the next round", _count(&"rocket"), 3)
	_with()
	p.unpack_keeps(keep)
	_go(0.05)
	_ck("a run that goes on has the one that waits", _count(&"rocket"), 1)
	_with()
	_foe(Vector2(0, -160))
	_go(2.5)
	w.clear_all()
	_fell(4)
	keep = p.pack_keeps()
	_with()
	p.unpack_keeps(keep)
	_go(0.05)
	_ck("... and no other one", _count(&"rocket"), 0)
	_fell(2)
	_go(0.05)
	_ck("... and the four that fell", _count(&"rocket"), 1)
	# a boss: every 8 % of its health is one that fell
	_with()
	var boss := _foe(Vector2(0, -200), 100.0, &"grunt", {}, true)
	_go(2.5)
	_ck("the first one is up", _count(&"rocket"), 0)
	_ck("one alone: all five on it", _n("tag", &"prism_rocket", boss), 5)
	_blow([boss], 24.5, &"skill")
	_blow([boss], 16.5, &"skill")
	_go(0.05)
	_ck("41 % of a boss: not yet", _count(&"rocket"), 0)
	_blow([boss], 9.0, &"skill")
	_go(0.05)
	_ck("50 %: a rocket", _count(&"rocket"), 1)


func _t_rope() -> void:
	_with()
	_cast()
	_ck("nobody there: no rope", _count(&"rope"), 0)
	var es: Array[Enemy] = []
	for q: Vector2 in [Vector2(0, -90), Vector2(60, -120), Vector2(-70, -130), Vector2(0, -190), Vector2(90, -230)]:
		es.append(_foe(q))
	var out := _foe(Vector2(0, 330))
	_cast()
	_ck("a skill: one rope", _count(&"rope"), 1)
	_go(0.3)
	log_.clear()
	var x := _deal(es[0])
	_go(0.1)
	var got := []
	for e in es:
		got.append(snappedf(_sum("tag", &"prism_rope", e) / x, 0.001))
	print("ROPE one hit: the others get %s" % [got])
	_ck("the other three: the share of it", _sum("tag", &"prism_rope") / x, PrismsToys.ROPE_SHARE * 3.0)
	_ck("... not the one that was hit", _n("tag", &"prism_rope", es[0]), 0)
	_ck("... not one that is not on it", _n("tag", &"prism_rope", out), 0)
	_go(1.0)
	_ck("what they get is not passed on", _n("tag", &"prism_rope"), 3)
	log_.clear()
	_go(PrismsToys.ROPE_TIME - 0.6)
	_ck("3.5 s: they bump together, ATK x", _sum("tag", &"prism_rope_end") / 4.0 / p.atk(), PrismsToys.ROPE_BONK)
	_ck("... all four", _n("tag", &"prism_rope_end"), 4)
	_ck("the rope is gone", _count(&"rope"), 0)
	log_.clear()
	_deal(es[0])
	_go(0.2)
	_ck("without it: no share", _n("tag", &"prism_rope"), 0)
	# the first one falls: at once
	_with()
	var weak := _foe(Vector2(0, -90), 0.5)
	var a := _foe(Vector2(120, -150))
	var b := _foe(Vector2(-120, -150))
	_homes.erase(a)
	_homes.erase(b)
	_cast()
	_go(0.3)
	var apart := a.position.distance_to(b.position)
	_blow([weak])
	# (the nearest they come: a pirate's powder blows them apart again right after it)
	var near := apart
	for i in 24:
		_go(DT)
		near = minf(near, a.position.distance_to(b.position))
	print("ROPE the first fell: %.0f px apart -> %.0f, then %.0f" % [apart, near, a.position.distance_to(b.position)])
	_ck("the first falls: the others are dragged together", 1.0 if near < apart * 0.5 else 0.0, 1.0)
	_ck("... and bump", _n("tag", &"prism_rope_end"), 2)
	# one alone, and the length of the rope
	_with()
	a = _foe(Vector2(0, -90))
	_cast()
	_go(4.1)
	_ck("one alone: only the end", _n("tag", &"prism_rope_end", a) + _n("tag", &"prism_rope"), 1)
	_with()
	a = _foe(Vector2(-110, -90))
	b = _foe(Vector2(110, -90))
	_homes.erase(a)
	_homes.erase(b)
	_cast()
	_go(1.4)
	print("ROPE two of them 220 px apart -> %.0f" % a.position.distance_to(b.position))
	_ck("it holds them near each other", 1.0 if a.position.distance_to(b.position) < 150.0 else 0.0, 1.0)
	_cast()
	_ck("another skill: the old one is pulled tight", _count(&"rope"), 2)
	_go(0.3)
	_ck("... and one is left", _count(&"rope"), 1)
	w.clear_all()
	p.emit1(&"stage_start", 6)
	_go(0.5)
	_ck("the sweep takes it", _count(&"rope"), 0)


func _hurt_plain() -> float:
	_new([])
	return _hurt(0.1)


func _chalk() -> PrismsToys.Chalk:
	for x in w.extras:
		if x is PrismsToys.Chalk and not x.dead:
			return x as PrismsToys.Chalk
	return null
