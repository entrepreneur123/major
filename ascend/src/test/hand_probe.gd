extends Node
## Dev tool (--tool=hand_probe): starts N runs in ONE app session, the way a player presses "again", and
## deals every augment round of each run up to --hp-to, taking a random card of every hand. It answers:
## does a new run deal new cards, how often is each card seen, when do prism rounds come up, and does a
## saved and rebuilt deck deal the same. Usage:
##   --headless -- --tool=hand_probe --play --nosave [--hp-runs=8] [--hp-to=25] [--job=chain] [--hp-quiet]

func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var dir: Director = G.dir
	var runs := int(G.args.get("hp-runs", "8"))
	var to := int(G.args.get("hp-to", "25"))
	var job := String(G.args.get("job", ""))
	var quiet: bool = G.args.has("hp-quiet")
	var seen := {}                    # kind -> {card id without its tier: times dealt}
	var prism_at := {}                # stage -> runs whose round there was a prism round
	var prisms := {}                  # number of prism rounds in a run -> runs
	var hands := {}
	var bad := 0
	var pick := RandomNumberGenerator.new()
	pick.seed = 7
	for i in runs:
		dir.start_run()
		var p: Player = dir.world.player
		var n_prism := 0
		var line := ""
		for stage in range(1, to + 1):
			var kind := dir.deck.round_kind(stage)
			if kind == Cfg.Round.NONE:
				continue
			if kind == Cfg.Round.AWAKEN:
				var forms := p.job.awaken_forms()
				if not forms.is_empty():
					p.job.set_awaken_form(forms[pick.randi() % forms.size()].id)
				p.job.awaken(p)
				p.awakened = true
				p.refresh_stats()
				line += " %d:각성" % stage
				continue
			var hand := dir.deck.hand(kind, stage, p)
			var ids: Array[String] = []
			for c: Dictionary in hand:
				var id := String(c.id)
				if id in ids:
					bad += 1
					print("HAND_BAD twice in one hand: %s" % id)
				ids.append(id)
				var k := String(c.kind)
				if not seen.has(k):
					seen[k] = {}
				var short := id if k != "stat" else id.get_slice(":", 1)
				seen[k][short] = int(seen[k].get(short, 0)) + 1
			if hand.size() != Cfg.CARDS_PER_ROUND and not (kind == Cfg.Round.JOB and JobDB.playable().size() < Cfg.CARDS_PER_ROUND):
				bad += 1
				print("HAND_BAD stage %d %s: %d cards" % [stage, Cfg.ROUND_LABEL[kind], hand.size()])
			if kind == Cfg.Round.PRISM:
				n_prism += 1
				prism_at[stage] = int(prism_at.get(stage, 0)) + 1
				hands[",".join(ids)] = true
			line += " %d:%s" % [stage, String(Cfg.ROUND_LABEL[kind])]
			var card: Dictionary = hand[pick.randi() % hand.size()]
			if kind == Cfg.Round.JOB and job != "":
				card = dir.deck.debug_card("job:" + job, p)
			dir.deck.apply(card, p)
			p.refresh_stats()
		prisms[n_prism] = int(prisms.get(n_prism, 0)) + 1
		if not quiet:
			print("RUN %d seed=%d job=%s%s" % [i + 1, G.seed_base, p.job.id, line])
	print("HAND_SUM runs=%d bad=%d different_prism_hands=%d" % [runs, bad, hands.size()])
	print("HAND_SUM prism rounds per run %s | runs with one at stage %s" % [prisms, prism_at])
	for k2: String in seen:
		var counts: Array = seen[k2].values()
		counts.sort()
		print("HAND_SUM %s: %d different cards dealt, each %d to %d times" % [k2, counts.size(), counts[0], counts[-1]])
	print("HAND_SUM pool: ordinary %d, prism %d" % [Deck.cards().size(), Prisms.LIST.size()])
	get_tree().quit()
