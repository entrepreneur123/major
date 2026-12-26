extends Node
## Dev tool (--tool=cards_leech): how much health do life-steal cards give back in a round? The bot plays a
## round with N copies of one card. So that the answer does not hang on how badly this bot was hit, the hero
## is held at a given share of his health (what a card gives is counted, then taken away again): this is the
## most the card can give to somebody who needs it.
##   --headless -- --bot --nosave --fixed --fast=8 --stage=9 --stop-stage=9 --job=ninja --seed=3 --autopick=0.5
##                 --bot-skill=0.7 --tool=cards_leech --cl-card=leech --cl-n=2 [--cl-tier=1] [--cl-hold=0.6]
##   --cl-card=ls   the plain card 처치 회복 (its own budget in Growth)      --cl-hold=0: do not hold, just play
## Prints LEECH <job> <stage> <seed> <card> x<n> tier <t>: <% of max health in the round> time <s>

var _given := 0.0
var _hold := 0.6
var _p: Player
var _last := 0.0


func _ready() -> void:
	await get_tree().process_frame
	_p = G.world.player
	_hold = float(G.args.get("cl-hold", "0.6"))
	var card := String(G.args.get("cl-card", "leech"))
	var tier := String(G.args.get("cl-tier", "1"))
	var n := int(G.args.get("cl-n", "1"))
	# only the cards asked for may heal: what the run picked on the way here is taken out
	for i in range(_p.stats.mods.size() - 1, -1, -1):
		if String(_p.stats.mods[i].stat) in ["lifesteal", "kill_heal", "regen", "fx_leech_skill", "fx_leech_low", "fx_leech_big"]:
			_p.stats.mods.remove_at(i)
	_p.stats._dirty = true
	for i in n:
		var c := G.dir.deck.debug_card("stat:%s:%s" % [card, tier], _p)
		(c.apply as Callable).call(_p)
	if _hold > 0.0:
		_p.hp = _p.max_hp * _hold
	_last = _p.hp
	_p.on(&"update", func(_dt: float) -> void: _count(), &"meter")
	_p.on(&"hurt", func(_h: Hit) -> void:
		if _hold > 0.0:
			_p.hp = _p.max_hp * _hold
		_last = _p.hp, &"meter")
	_p.on(&"stage_clear", func(_s: int) -> void:
		_count()
		print("LEECH %s %d %d %s x%d tier %s: %.1f time %.1f" % [_p.job.id, G.dir.stage, G.seed_base, card, n, tier, 100.0 * _given / _p.max_hp,
			G.dir.stage_time]), &"meter")


func _count() -> void:
	if _p.hp > _last:
		_given += _p.hp - _last
	if _hold > 0.0:
		_p.hp = _p.max_hp * _hold
	_last = _p.hp
