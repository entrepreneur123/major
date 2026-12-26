extends Node
## Dev tool (--tool=prisms_bench): WHAT A PRISM IS WORTH. The bot plays a fight that never ends: whoever falls
## is replaced at the edge of the court, so the same time is fought with and without the card, and the damage
## he deals and the health it costs him can be compared.
##   PROJ=<proj> run.sh 100 --headless -- --tool=prisms_bench --play --nosave --bot --botui --fixed --fast=32 \
##       --stage=9 --job=chain --seed=1 --bot-nopick=9 --autopick=0.3 --grant=stat:atk:1,...[,prism:ID] --pb-mode=crowd --pb-len=70
##   crowd  seven small ones at a time (twice the health of the stage)    swarm  twelve of them
##   one    one big elite, and one small one
## A "round" (what 시작이 반 and 방패 세 개 count) lasts --pb-round seconds. Under 40 % health he is filled up again.
##   --pb-list=mode:job:seed:prism[:thumb],...   many fights in one start of the game (prism `none` = without one), each
##       with the cards of --grant; --pb-mode, --job, --seed and the prism of --grant are then not read
##       thumb = who steers: `bot` (default), or `ring`: a player who runs round and round the ones near him and
##       presses the skill whenever it is ready (what 동그라미 그리기 asks for), or `toy`: the same player, but he runs to
##       the stones and to the top (toys_play.wish)
## Prints  PB mode=.. job=.. seed=.. id=.. dps=.. (damage that found health, per second) kills=.. lost=.. (health
## it cost, in % of the maximum per minute, whatever he got back taken off) hits=.. fired=.. casts=..

const Toys := preload("res://src/test/toys_play.gd")
const RING := 95.0                 # px: how far from their middle that player runs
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
var _cast0: int = 0
var _before: Dictionary = {}
var _slots: Array = []
var _again: PackedFloat32Array = []
var _rng := RandomNumberGenerator.new()
var _list: PackedStringArray
var _cards: String = ""
var _thumb: String = "bot"


class Tick extends Node2D:
	var dead: bool = false
	var host: Node

	func tick(_dt: float) -> void:
		host.call(&"step")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100                 # after the bot
	_mode = String(G.args.get("pb-mode", "crowd"))
	_len = float(G.args.get("pb-len", "70"))
	_round = float(G.args.get("pb-round", "22"))
	_rng.seed = int(G.args.get("seed", "1")) * 77 + 5
	_list = String(G.args.get("pb-list", "")).split(",", false)
	_cards = String(G.args.get("grant", ""))
	if not _list.is_empty():
		_t0 = INF                        # the first fight is dealt by _deal(), not by the start of the game


## The next fight of --pb-list.
func _deal() -> void:
	var q := _list[0].split(":")
	_list.remove_at(0)
	_mode = q[0]
	_thumb = q[4] if q.size() > 4 else "bot"
	G.args["seed"] = q[2]
	G.args["grant"] = _cards if q[3] == "none" else _cards + ",prism:" + q[3]
	_rng.seed = int(q[2]) * 77 + 5
	_dealt = 0.0
	_kills = 0
	_filled = 0.0
	_hits = 0
	_before.clear()
	_slots.clear()
	_again.clear()
	_t0 = -1.0
	G.dir.start_job = StringName(q[1])
	G.dir.start_run()
	if G.bot_node != null:
		G.bot_node.call(&"rewind")


func _process(_dt: float) -> void:
	if _t0 == INF and not _list.is_empty() and G.dir != null:
		_deal()
		return
	if _t0 >= 0.0 and _t0 != INF and G.bot_node != null:
		_steer(G.world.player)
	if _t0 >= 0.0 or G.dir == null or G.dir.phase != Director.Phase.FIGHT:
		return
	var w := G.world
	var p := w.player
	w.clear_all()
	G.dir.form = {}
	G.dir.wave = 0
	G.dir.waves = 1
	_t0 = G.t
	_cast0 = p.cast_id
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


func _steer(p: Player) -> void:
	G.bot_node.process_mode = Node.PROCESS_MODE_INHERIT if _thumb == "bot" else Node.PROCESS_MODE_DISABLED
	G.bot = _thumb == "bot"
	if _thumb == "bot":
		return
	if p.cd_skill.ready() and Engine.get_process_frames() % 8 < 4:
		Pad.press(&"skill")
	else:
		Pad.release(&"skill")
	var want: Vector2 = Toys.wish(p) if _thumb == "toy" else Vector2.INF
	if want != Vector2.INF:
		Pad.set_touch_stick((want - p.position).normalized(), true)
		return
	var c := Vector2.ZERO
	var n := 0
	for e in p.world.enemies:
		if not e.dead and e.targetable and e.position.distance_squared_to(p.position) < 220.0 * 220.0:
			c += e.position
			n += 1
	if n == 0:
		var e := p.world.nearest_enemy(p.position)
		if e == null:
			Pad.set_touch_stick(Vector2.ZERO, true)
			return
		c = e.position
		n = 1
	var out := p.position - c / n
	if out == Vector2.ZERO:
		out = Vector2.DOWN
	var to := -out.orthogonal().normalized() + out.normalized() * clampf((RING - out.length()) / 40.0, -1.0, 1.0)
	Pad.set_touch_stick(to.normalized(), true)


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
		print("PB mode=%s job=%s seed=%s id=%s dps=%.2f kills=%d lost=%.1f hits=%d fired=%d casts=%d thumb=%s" % [_mode, p.job.id, G.args.get("seed", "1"), id,
			_dealt / _len, _kills, _filled / p.max_hp * 100.0 / _len * 60.0, _hits, int(n.get(StringName(id), 0)), p.cast_id - _cast0, _thumb])
		_t0 = INF
		if _list.is_empty():
			get_tree().quit()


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
