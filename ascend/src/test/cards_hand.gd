extends Node
## Dev tool (--tool=cards_hand): puts a hand of the ordinary cards (or, written prism:<id>, of the prisms) you name on
## the real card screen.
##   --gfx -- --tool=cards_hand --play --nosave --stage=5 --job=chain --ch-ids=streak:1,weak:2,leech_low:0 --shots=DIR --shot-at=2


func _ready() -> void:
	for i in 3:
		await get_tree().process_frame
	var dir := G.dir
	var hand: Array = []
	for id in String(G.args.get("ch-ids", "leech:1,near:1,recast:1")).split(",", false):
		var c := dir.deck.debug_card(id if id.begins_with("prism:") else "stat:%s" % id, G.player)
		if c.is_empty():
			push_error("cards_hand: unknown card %s" % id)
		else:
			hand.append(c)
	dir._hand = hand
	dir.world.paused = true
	dir.phase = Director.Phase.AUGMENT
	var kind := Cfg.Round.PRISM if String(G.args.get("ch-ids", "")).begins_with("prism:") else Cfg.Round.STAT
	G.ui.open_augment({"stage": dir.stage, "round": kind, "title": Cfg.ROUND_LABEL[kind], "sub": Cfg.ROUND_SUB[kind],
		"cards": hand, "rerolls_left": 1, "can_reroll": false, "on_reroll": func() -> Array: return []}, dir._on_pick)
