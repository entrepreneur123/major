extends Node
## Dev tool (--tool=hand_probe): starts N runs in ONE app session, the way a player presses "again", and
## deals every augment round of each run up to --hp-to, taking a random card of every hand. It answers:
## does a new run deal new cards, how often is each card seen, when do prism rounds come up, and does a
## saved and rebuilt deck deal the same. It expects FORTY-EIGHT prisms, every one of them dealt sooner or later (in
## a few hundred runs), one or two 방 prisms in every prism hand,
## no card that is no use to the job (Perks.allowed), and card lines a phone can show. Usage:
##   --headless -- --tool=hand_probe --play --nosave [--hp-runs=8] [--hp-to=25] [--job=chain] [--hp-quiet]

const PRISMS := 48
const LINE_MAX := 30                  # letters in one line of a prism's card


## The prism list by itself: how many, no id / name / letter twice, no line too long.
func _check_list() -> int:
	var bad := 0
	var seen := {}
	for d in Prisms.LIST:
		for k: String in ["id", "name", "glyph"]:
			var v := k + ":" + String(d[k])
			if seen.has(v):
				bad += 1
				print("HAND_BAD two prisms share %s" % v)
			seen[v] = true
		for ln in String(d.text).split("\n"):
			if ln.length() > LINE_MAX:
				bad += 1
				print("HAND_BAD prism %s: a line of %d letters" % [d.id, ln.length()])
	if Prisms.LIST.size() != PRISMS:
		bad += 1
		print("HAND_BAD %d prisms, expected %d" % [Prisms.LIST.size(), PRISMS])
	return bad


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var dir: Director = G.dir
	var runs := int(G.args.get("hp-runs", "8"))
	var to := int(G.args.get("hp-to", str(Land.STAGES)))
	var job := String(G.args.get("job", ""))
	var quiet: bool = G.args.has("hp-quiet")
	var seen := {}                    # kind -> {card id without its tier: times dealt}
	var prism_at := {}                # stage -> runs whose round there was a prism round
	var prisms := {}                  # number of prism rounds in a run -> runs
	var hands := {}
	var bad := _check_list()
	var rows := {}                    # card -> its row, which says to whom it is of use
	for d in Prisms.LIST:
		rows["prism:%s" % d.id] = d
	for d in Deck.cards():
		rows["stat:%s" % d.id] = d
	var pick := RandomNumberGenerator.new()
	pick.seed = 7
	for i in runs:
		dir.start_run()
		var p: Player = dir.world.player
		var n_prism := 0
		var procs := false                # he has a prism whose damage 특성 강화 raises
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
			dir.stage = stage             # (some cards are only dealt from a stage on)
			var hand := dir.deck.hand(kind, stage, p)
			var ids: Array[String] = []
			for c: Dictionary in hand:
				var id := String(c.id)
				if id in ids:
					bad += 1
					print("HAND_BAD twice in one hand: %s" % id)
				ids.append(id)
				var row: Dictionary = rows.get(id.get_slice(":", 0) + ":" + id.get_slice(":", 1), {})
				if (row.get("needs", "") == "skill" and p.job.skill_label == "") or p.job.engage() > float(row.get("within", INF)):
					bad += 1
					print("HAND_BAD stage %d: %s is no use to a %s" % [stage, id, p.job.id])
				if row.get("needs", "") == "proc" and p.job.id in Perks.PROC_NONE and not procs:
					bad += 1
					print("HAND_BAD stage %d: %s, and nothing a %s has deals trait damage" % [stage, id, p.job.id])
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
				var guard := 0
				for c3: Dictionary in hand:
					guard += 1 if String(c3.group) == "방" else 0
				if guard < 1 or guard > 2:
					bad += 1
					print("HAND_BAD stage %d: %d 방 prisms in the hand" % [stage, guard])
			line += " %d:%s" % [stage, String(Cfg.ROUND_LABEL[kind])]
			var card: Dictionary = hand[pick.randi() % hand.size()]
			if kind == Cfg.Round.JOB and job != "":
				card = dir.deck.debug_card("job:" + job, p)
			dir.deck.apply(card, p)
			var taken: Dictionary = rows.get(String(card.id), {})
			procs = procs or kind == Cfg.Round.PRISM and taken.group == "공" and taken.build == "특성"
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
	if runs >= 60 and (seen.get("stat", {}) as Dictionary).size() != Deck.cards().size():
		print("HAND_BAD only %d of %d ordinary cards were ever dealt" % [(seen.get("stat", {}) as Dictionary).size(), Deck.cards().size()])
	if runs >= 60 and (seen.get("prism", {}) as Dictionary).size() != PRISMS:
		print("HAND_BAD only %d prisms were ever dealt" % (seen.get("prism", {}) as Dictionary).size())
	print("HAND_SUM pool: ordinary %d, prism %d" % [Deck.cards().size(), Prisms.LIST.size()])
	get_tree().quit()
