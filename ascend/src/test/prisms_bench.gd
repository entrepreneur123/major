extends Node
## Dev tool (--tool=prisms_bench): WHAT A PRISM IS WORTH. The bot plays a fight that never ends: whoever falls
## is replaced at the edge of the court, so the same time is fought with and without the card, and the damage
## he deals and the health it costs him can be compared.
##   PROJ=<proj> run.sh 100 --headless -- --tool=prisms_bench --play --nosave --bot --botui --fixed --fast=32 \
##       --stage=9 --job=chain --seed=1 --bot-nopick=9 --autopick=0.3 --grant=stat:atk:1,...[,prism:ID] --pb-mode=crowd --pb-len=70
##   crowd  seven small ones at a time (twice the health of the stage)    swarm  twelve of them
##   one    one big elite, and one small one
## A "round" (what 시작이 반 and 방패 세 개 count) lasts --pb-round seconds. Under 40 % health he is filled up again.
## Prints  PB mode=.. job=.. seed=.. id=.. dps=.. (damage that found health, per second) kills=.. lost=.. (health
## it cost, in % of the maximum per minute, whatever he got back taken off) hits=.. fired=.. casts=..

const CROWD: Array[StringName] = [&"grunt", &"grunt", &"grunt", &"slime", &"slime", &"slinger", &"grunt"]

var _mode: String
var _len: float
var _round: float
var _t0: float = -1.0
var _next_round: float = 0.0
var _dealt: float = 0.0
var _kills: int = 0
var _filled: float = 0.0
var _hits: int = 0
var _before: Dictionary = {}
var _slots: Array = []
var _again: PackedFloat32Array = []
var _rng := RandomNumberGenerator.new()


class Tick extends Node2D:
	var dead: bool = false
	var host: Node

	func tick(_dt: float) -> void:
		host.call(&"step")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mode = String(G.args.get("pb-mode", "crowd"))
	_len = float(G.args.get("pb-len", "70"))
	_round = float(G.args.get("pb-round", "22"))
	_rng.seed = int(G.args.get("seed", "1")) * 77 + 5


func _process(_dt: float) -> void:
	if _t0 >= 0.0 or G.dir == null or G.dir.phase != Director.Phase.FIGHT:
		return
	var w := G.world
	var p := w.player
	w.clear_all()
	G.dir.form = {}
	G.dir.wave = 0
	G.dir.waves = 1
	_t0 = G.t
	_next_round = G.t + _round
	p.hp = p.max_hp
	p.on(&"pre_hit", func(_h: Hit, e: Enemy) -> void: _before[e.get_instance_id()] = e.hp, &"bench")
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		var had: float = _before.get(e.get_instance_id(), 0.0)
		_dealt += had if h.killed else minf(h.amount, had)
		if h.killed:
			_kills += 1, &"bench")
	p.on(&"hurt", func(_h: Hit) -> void: _hits += 1, &"bench")
	_slots.resize({"crowd": CROWD.size(), "swarm": 12}.get(_mode, 2))
	_again.resize(_slots.size())
	_again.fill(0.0)
	p.emit1(&"stage_start", G.dir.stage)
	step()


func step() -> void:
	var w := G.world
	var p := w.player
	if w.extras.filter(func(x: Node) -> bool: return x is Tick).is_empty():
		var t := Tick.new()
		t.host = self
		w.add_extra(t)
	G.dir.stage_time = 0.0
	w.frenzy = false
	for i in _slots.size():
		var cur: Variant = _slots[i]
		if is_instance_valid(cur) and not (cur as Enemy).dead:
			continue
		if _again[i] == 0.0:
			_again[i] = G.t + (0.5 if cur != null else 0.02)
			continue
		if G.t < _again[i]:
			continue
		_again[i] = 0.0
		_slots[i] = _spawn(i)
	if p.hp < p.max_hp * 0.4:
		_filled += p.max_hp - p.hp
		p.hp = p.max_hp
	if G.t >= _next_round:
		_next_round += _round
		p.emit1(&"stage_start", G.dir.stage)
	if G.t - _t0 >= _len:
		_filled += p.max_hp - p.hp
		var id := "none"
		for c: String in String(G.args.get("grant", "")).split(",", false):
			if c.begins_with("prism:"):
				id = c.substr(6)
		var n: Dictionary = p.vars.get(&"prism_count", {})
		print("PB mode=%s job=%s seed=%s id=%s dps=%.2f kills=%d lost=%.1f hits=%d fired=%d casts=%d" % [_mode, p.job.id, G.args.get("seed", "1"), id,
			_dealt / _len, _kills, _filled / p.max_hp * 100.0 / _len * 60.0, _hits, int(n.get(StringName(id), 0)), p.cast_id])
		get_tree().quit()
		_t0 = INF


func _spawn(i: int) -> Enemy:
	var w := G.world
	var at := w.edge_point(_rng)
	if _slots.size() > 2:
		return w.spawn_enemy(CROWD[i % CROWD.size()], at, {"hp_mul": 2.0})
	if i == 0:
		var e := w.spawn_enemy(&"brute", at, {"hp_mul": 5.0})
		e.is_elite = true
		return e
	return w.spawn_enemy(&"grunt", at, {})
