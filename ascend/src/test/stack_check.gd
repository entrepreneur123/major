extends Node
## Dev tool (--tool=stack_check): WHAT CARDS DO TO EACH OTHER. cards_check and prisms_check prove every card by
## itself; this one proves that a card is still worth its printed number with others beside it.
##   --headless -- --tool=stack_check --play --nosave --stage=5 --job=chain [--sc=repeat,casts,...]
## Prints CHECK ok|FAIL <group> <what> expected .. got ..  and CHECK_SUM ok=.. fail=..
## The world is stepped by hand (1/60 s): the same numbers every time, in a few seconds.
##   repeat  a repeat of a blow (두 번 치기, 스킬 한 번 더, 튕기는 평타, 터지는 치명타, 치명타 덤, 한 줄로 묶기) is its printed share of that
##           blow, whatever raised the blow: a bonus is never counted a second time
##   casts   "스킬 한 번에 .." limits hold while two skills land in turns
##   toys    all playthings (PerksToys) at once, with everything that repeats or adds to a blow: each still deals its
##           own number, one per cast, none calls another, and there are never many of them about

const DT := 1.0 / 60.0
const GROUPS: Array[String] = ["repeat", "casts", "toys"]

var _w: World
var _p: Player
var _job: StringName = &"chain"
var _ok := 0
var _bad := 0
var _hits: Array[Dictionary] = []
var _homes: Dictionary = {}          # Enemy -> where it is held


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_w.set_process(false)
	_job = StringName(G.args.get("job", "chain"))
	var only := String(G.args.get("sc", "")).split(",", false)
	for g in GROUPS:
		if only.is_empty() or g in only:
			call("_g_" + g)
	print("CHECK_SUM job=%s ok=%d fail=%d" % [_job, _ok, _bad])
	get_tree().quit(1 if _bad > 0 else 0)


func _ck(what: String, got: float, want: float, tol: float = 0.006) -> void:
	var good := absf(got - want) <= tol
	if good:
		_ok += 1
	else:
		_bad += 1
	print("CHECK %s %s: expected %.3f got %.3f" % ["ok" if good else "FAIL", what, want, got])


## A fresh hero with these cards on an empty floor: no crits and no armour of his own, no swings by himself.
func _new(cards: Array) -> void:
	var d := _w.director
	d._reset()
	d.phase = Director.Phase.IDLE
	Pad.stick = Vector2.ZERO
	d._apply_card(d.deck.debug_card("job:" + String(_job), _p), 1)
	for c: String in cards:
		var card := d.deck.debug_card(c, _p)
		if card.is_empty():
			push_error("stack_check: no card " + c)
			continue
		d._apply_card(card, 1)
	_p.stats.base[&"crit"] = 0.0
	_p.stats.base[&"def"] = 0.0
	_p.stats._dirty = true
	_p.hp = _p.max_hp
	_p.position = Cfg.ARENA.get_center()
	_p.input_locked = true
	G.cheat_invincible = false
	_hits.clear()
	_homes.clear()
	_p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		_hits.append({"src": h.src, "tag": h.tag, "amt": h.amount, "echo": h.echo, "e": e.get_instance_id()}), &"check")
	_w.set_stage(5)
	_p.emit1(&"stage_start", 5)
	_go(2 * DT)


func _foe(off: Vector2, elite: bool = false) -> Enemy:
	var e := _w.spawn_enemy(&"grunt", _p.position + off, {"stage": 5, "instant": true})
	e.max_hp = _p.atk() * 1.0e6
	e.hp = e.max_hp
	e.speed = 0.0
	e.position = _p.position + off
	e.targetable = true
	e.state = &"idle"
	e.stun_t = 9999.0
	e.is_elite = elite
	_homes[e] = e.position
	return e


func _go(sec: float) -> void:
	var end := G.t + sec - 0.0001
	while G.t < end:
		for e: Variant in _homes.keys():
			if is_instance_valid(e):
				(e as Enemy).position = _homes[e]
			else:
				_homes.erase(e)
		_w._step(DT)


## One blow of the hero through the door every job uses.
func _blow(list: Array[Enemy], src: StringName = &"basic", crit: bool = false, cast: int = 0) -> void:
	var h := Hit.make(src, 1.0)
	h.can_crit = false
	h.force_crit = crit
	h.knock = 0.0
	h.origin = _p.position
	if src == &"basic":
		h.swing_id = _p.begin_swing(&"check")
	else:
		h.cast_id = cast if cast != 0 else _p.cast_id
	_w.strike_list(list, h)


# --- repeats ------------------------------------------------------------------------------------------------------

## What raises a blow. "" = nothing; the conditions of all of them hold in _repeat() at once.
const RAISES: Array[String] = ["stat:atk:2", "stat:near:2", "stat:run:2", "stat:opener:2", "stat:bunch:2", "stat:last:2", "stat:windup:2",
	"stat:streak:2", "stat:long:2", "stat:revenge:2", "stat:fifth:2", "stat:after:2", "stat:rest:2", "stat:hunt:2", "stat:skill:2",
	"stat:combo:2", "stat:dodge:2", "stat:halt:2",
	"prism:headstart", "prism:roots", "prism:laststand", "prism:focus", "prism:runup", "prism:finisher", "legacy:chain:wonsim"]


func _g_repeat() -> void:
	for r: Array in [["prism:twin", 1.0, false], ["prism:encore", PrismsMore.ENCORE_SHARE, false], ["prism:bounce", PrismsMore.BOUNCE_SHARE, false],
			["prism:burst", Prisms.BURST_SHARE, true], ["stat:extra:2", 0.40, true],
			["prism:rope", PrismsToys.ROPE_SHARE, false]]:
		for up in RAISES:
			if String(r[0]) == "prism:encore" and up in ["stat:fifth:2", "stat:after:2", "stat:rest:2", "prism:runup", "prism:finisher"]:
				continue                                         # (those raise the basic attack only)
			if up == "stat:combo:2" and String(r[0]) != "prism:encore":
				continue                                         # (that one raises the skill only)
			if _w.director.deck.debug_card(up, _p).is_empty():
				continue                                         # (his own legacy)
			_ck("%s with %s: the repeat is its share of the blow" % [r[0], up], _repeat(r[0], up, r[2]), r[1])


## The share of one blow that its repeat deals.
func _repeat(id: String, up: String, crit: bool) -> float:
	_new([id, up])
	var a := _foe(Vector2(0, -60), true)
	var b := _foe(Vector2(44, -60), true)
	var c := _foe(Vector2(-44, -60), true)
	for e: Enemy in [a, b, c]:
		e.warn_circle(_p.position + Vector2(400, 0), 40.0, 1.0, 60.0)      # (먼저 때리기: they are about to strike)
	_w.hurt_player(_p.max_hp * 0.3, _p.position)                            # (되갚기, 다칠수록 세게)
	_p.stun_t = 0.0
	_go(0.1)
	if up == "prism:roots":
		_go(3.0)
	_w.director.stage_time = 30.0
	var src: StringName = &"skill" if id == "prism:encore" else &"basic"
	var list: Array[Enemy] = [a]
	var share := -1.0
	for i in 40:                                  # (as many blows as it takes: a 5th swing, 30 blows, a draw won)
		if id == "prism:rope":                    # (they have to hang on it: a skill ties them)
			_p.emit1(&"skill", &"skill")
			_go(0.35)
		_ready_up(up, [a, b, c])
		_hits.clear()
		_blow(list, src, crit)
		if up == "stat:run:2":
			for k in 60:
				_p.vel = Vector2(300, 0)
				_p.position = Cfg.ARENA.get_center()
				_go(DT)
		else:
			_go(1.0 if id == "prism:encore" else 0.4)
		if i < {"stat:streak:2": 31, "legacy:chain:wonsim": 12, "stat:fifth:2": 4, "prism:finisher": 3, "prism:focus": 1}.get(up, 0):
			continue
		if (up == "stat:fifth:2" and i % 5 != 4) or (up == "prism:finisher" and i % 4 != 3):
			continue
		var again := 0.0
		for r in _hits.slice(1):
			if r.echo or r.tag in [&"prism_bounce", &"prism_burst", &"prism_rope"]:
				again = float(r.amt)
				break
		if again > 0.0:
			share = again / float(_hits[0].amt)
			break
	return share


## Make the condition of `up` true for the next blow.
func _ready_up(up: String, list: Array) -> void:
	match up:
		"stat:opener:2":
			for e: Enemy in list:
				e.hp = e.max_hp
		"stat:after:2":
			_p.act = {"kind": &"skill"}
			_p.emit1(&"update", DT)
			_p.act = {}
			_p.emit1(&"update", DT)
		"prism:runup":
			_p.vel = Vector2(300, 0)
			for k in 60:
				_p.emit1(&"update", DT)
			_p.vel = Vector2.ZERO
		"stat:run:2":
			_p.vel = Vector2(300, 0)
		"stat:rest:2":
			_go(2.1)
		"stat:combo:2":
			for e: Enemy in list:
				e.set_meta(Perks.M_TAP, G.t + 1.0)
		"stat:dodge:2":
			var red := (list[0] as Enemy).warn_circle(_p.position, 30.0, 9.0, 1.0)
			_p.emit1(&"update", DT)
			_p.position += Vector2(90, 0)
			_p.emit1(&"update", DT)
			red.cancel()
			_p.position -= Vector2(90, 0)
		"stat:halt:2":
			_p.vel = Vector2(300, 0)
			for k in 62:
				_p.emit1(&"update", DT)
			_p.vel = Vector2.ZERO
			_p.emit1(&"update", DT)


# --- two skills in turns ------------------------------------------------------------------------------------------

func _g_casts() -> void:
	_new(["prism:thunder"])
	var es: Array[Enemy] = []
	for i in 6:
		es.append(_foe(Vector2(-250 + 100 * i, -200)))
	_hits.clear()
	for k in 5:
		for e in es:
			_blow([e] as Array[Enemy], &"skill", false, 71)
			_blow([e] as Array[Enemy], &"sub", false, 72)
		_go(0.3)
	_go(0.5)
	var n := 0
	for r in _hits:
		if r.tag == &"prism_thunder":
			n += 1
	_ck("벼락: bolts of two casts that land in turns", n, 2 * Prisms.BOLT_PER_CAST)
	_new(["stat:recast:2"])
	es.clear()
	for i in 6:
		es.append(_foe(Vector2(-250 + 100 * i, -200)))
	_p.cd_skill.start(60.0, 0.0)
	var had := _p.cd_skill.left()
	var t0 := G.t
	for k in 5:
		for e in es:
			_blow([e] as Array[Enemy], &"skill", false, 81)
			_blow([e] as Array[Enemy], &"skill", false, 82)       # (a repeat of the cast before: 스킬 한 번 더)
		_go(0.3)
	_ck("적중 충전: seconds back for two casts in turns", had - _p.cd_skill.left() - (G.t - t0), 2 * Perks.RECAST_MAX * 0.45, 0.01)
	_new(["prism:feast"])
	_p.hp = _p.max_hp * 0.05
	var pieces := 0
	for k in 8:
		var one := _foe(Vector2(-60, -200))
		var two := _foe(Vector2(60, -200))
		one.hp = 0.01
		two.hp = 0.01
		_blow([one] as Array[Enemy], &"skill", false, 91)
		_blow([two] as Array[Enemy], &"sub", false, 92)
		_go(0.1)
	_go(1.0)
	pieces = int(round((_p.hp / _p.max_hp - 0.05) / PrismsMore.MEAT_HEAL))
	_ck("고기 한 점: pieces of two casts that kill in turns", pieces, 2 * PrismsMore.MEAT_PER_CAST)


# --- the playthings -----------------------------------------------------------------------------------------------

func _g_toys() -> void:
	var all: Array = []
	for id: StringName in PerksToys.IDS:
		all.append("stat:%s:1" % id)
	for more: String in ["prism:twin", "prism:encore", "prism:bounce", "prism:burst", "stat:extra:2", "stat:follow:2", "stat:fresh:2"]:
		all.append(more)
	_new(all)
	_p.stats.base[&"crit"] = 0.0
	_p.stats._dirty = true
	for k in 5:
		_foe(Vector2(-80 + 40 * k, -190))
	_foe(Vector2(310, 0))
	_foe(Vector2(-310, 0))
	var weak: Array[Enemy] = []
	_go(0.4)
	var most := {}
	var casts := 0
	var thrown := {}
	_hits.clear()
	_p.emit1(&"stage_start", 5)              # (the finger, the star, the parcel and the balloon come with a round)
	for i in int(40.0 / DT):
		# he runs up and down, stops now and then, presses the skill, and somebody falls every second
		_p.input_locked = false
		Pad.stick = Vector2(1.0 if (i / 50) % 2 == 0 else -1.0, 0.0) if (i / 150) % 3 != 2 else Vector2.ZERO
		_p.position.y = Cfg.ARENA.get_center().y
		if i % 60 == 0:
			var e := _w.spawn_enemy(&"grunt", _p.position + Vector2(60, -30), {"stage": 5, "instant": true, "hp": 0.1})
			e.no_orbs = true
			weak.append(e)
		if i % 60 == 20 and is_instance_valid(weak[-1]) and not weak[-1].dead:
			var one: Array[Enemy] = [weak[-1]]
			_blow(one)
		if i % 400 == 100:
			casts += 1
			_p.emit1(&"skill", &"skill")
		_go(DT)
		var now := {}
		for n in _w.extras:
			if n.dead or not n is PerksToys.Toy:
				continue
			var kind := "%s" % (n.get_script() as GDScript).get_instance_id()
			now[kind] = int(now.get(kind, 0)) + 1
			if n is PerksToys.Balloon:
				thrown[n.get_instance_id()] = true
		for k: String in now:
			most[k] = maxi(int(most.get(k, 0)), int(now[k]))
	Pad.stick = Vector2.ZERO
	_ck("toys: one balloon per cast", thrown.size(), casts)
	var top := 0
	for k: String in most:
		top = maxi(top, int(most[k]))
	_ck("toys: never more than 6 of a kind at once (the most seen: %d)" % top, float(top <= 6), 1.0)
	var echoes := 0
	var seen := {}
	for r in _hits:
		var tag := String(r.tag)
		if tag.begins_with("toy_"):
			seen[tag] = int(seen.get(tag, 0)) + 1
			echoes += int(r.echo)
	_ck("toys: all five that hit did (%s)" % str(seen), seen.size(), 5.0)
	_ck("toys: no plaything is repeated", echoes, 0.0)
