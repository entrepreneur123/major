extends Node
## Dev tool (--tool=hand_probe): starts N runs in ONE app session, the way a player presses "again", and
## prints the hand every augment round would deal. Two things it answers: does a new run deal new cards,
## and how often is each card seen. Usage: --headless -- --tool=hand_probe --play --nosave [--hp-runs=8] [--job=chain]

func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var dir: Director = G.dir
	var runs := int(G.args.get("hp-runs", "8"))
	var job := String(G.args.get("job", "chain"))
	var seen := {}
	var hands := {}
	for i in runs:
		dir.start_run()
		var p: Player = dir.world.player
		var jc: Dictionary = dir.deck.debug_card("job:" + job, p)
		jc["apply"].call(p)
		var ids: Array[String] = []
		for c: Dictionary in dir.deck.hand(Cfg.Round.PRISM, 10, p):
			ids.append(String(c.id).trim_prefix("prism:"))
			seen[ids[-1]] = int(seen.get(ids[-1], 0)) + 1
		var key := ", ".join(ids)
		hands[key] = int(hands.get(key, 0)) + 1
		print("HAND run=%d seed=%d %s" % [i + 1, G.seed_base, key])
	print("HAND_SUM runs=%d different_hands=%d cards_seen=%d of %d" % [runs, hands.size(), seen.size(), Prisms.LIST.size()])
	get_tree().quit()
