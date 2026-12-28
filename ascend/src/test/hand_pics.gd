extends Node
## Dev tool (--tool=hand_pics, needs --gfx): deals EVERY card there is in hands of five on the real augment screen and
## looks at the finished picture: does each card have its drawing INSIDE its own tile, and do the held books of drawings
## stay where they are, and are none of its words cut short (Brush holds eight; a page that needs more loads them again in every frame and shows torn pieces).
## Every hand is dealt over a hero who owns one card of every kind, the worst case for the books. Last comes the mage's
## choice of three forms, which brings the most books of its own.
##   tools/run.sh 170 --gfx -- --play --nosave --job=mage --stage=5 --tool=hand_pics
## Prints a line per fault and CHECK_SUM.  --hand-save=DIR keeps a picture of every hand.

const SETTLED := 0.55                 # seconds until a hand has slid in
const LEAST := 0.03                   # share of a tile's middle that is ink or colour in the emptiest true picture, halved

var _ok: int = 0
var _bad: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while G.ui == null or G.player == null or G.player.job == null or G.player.job.id == &"novice" or G.rt < 0.8:
		await get_tree().process_frame
	var deck: Deck = G.dir.deck
	var p: Player = G.player
	var all: Array = []
	for jid: StringName in JobDB.playable():
		var j := JobDB.create(jid)
		for tr: Dictionary in j.traits():
			all.append({"card": _of_job("trait", jid, tr), "book": jid})
		for e: Dictionary in j.legacies():
			all.append({"card": _of_job("legacy", jid, e), "book": jid})
	for c: Dictionary in Deck.cards():
		all.append({"card": deck.debug_card("stat:%s:2" % c.id, p)})      # (the highest grade: the longest numbers)
	for d: Dictionary in Prisms.LIST:
		all.append({"card": deck.debug_card("prism:%s" % d.id, p)})
	# he owns something of everything
	var own: Array = [deck.debug_card("legacy:batter:%s" % JobDB.create(&"batter").legacies()[0].id, p), _of_job("trait", p.job.id, p.job.traits()[0])]
	var books := {}
	for i in range(0, all.size()):
		var b := {}
		CardArt.books(CardArt.id_of(all[i].card), b)
		if books.has(b.keys()) or i < all.size() - Prisms.LIST.size() - Deck.cards().size():
			continue
		books[b.keys()] = true
		own.append(all[i].card)
	G.dir.picks.append_array(own)
	print("HAND_PICS %d cards, he owns %d things" % [all.size(), G.dir.picks.size()])
	var n := 0
	for i in range(0, all.size(), Cfg.CARDS_PER_ROUND):
		var hand: Array = []
		for k in range(i, mini(i + Cfg.CARDS_PER_ROUND, all.size())):
			hand.append(all[k].card)
		await _look(hand, n, true)
		n += 1
	await _look(G.dir.call(&"_form_cards", JobDB.create(&"mage")), n, false)
	print("CHECK_SUM hand_pics hands=%d ok=%d fail=%d" % [n + 1, _ok, _bad])
	get_tree().quit()


func _of_job(kind: String, jid: StringName, e: Dictionary) -> Dictionary:
	return {"kind": kind, "id": "%s:%s:%s" % [kind, jid, e.id], "job_id": jid, "name": String(e.name), "lines": e.get("lines", []), "rarity": 0}


func _yes(what: String, good: bool) -> void:
	_ok += 1 if good else 0
	_bad += 0 if good else 1
	if not good:
		print("FAIL ", what)


func _look(hand: Array, n: int, tiles: bool) -> void:
	G.ui.open_augment({"stage": 7, "round": Cfg.Round.TRAIT, "title": "검사", "cards": hand, "rerolls_left": 1, "can_reroll": true}, func(_c: Dictionary) -> void: pass)
	var s: UiScreen = G.ui.screen
	while s.t < SETTLED:
		await get_tree().process_frame
	s.queue_redraw()
	await RenderingServer.frame_post_draw
	var before := _held()
	await get_tree().process_frame
	s.queue_redraw()
	await RenderingServer.frame_post_draw
	_yes("hand %d: books are thrown out and loaded again in every frame: %s, %s" % [n, before, _held()], before == _held())
	# books that were read ahead and come late (Brush.settle) must not take the place of what the page shows
	var shown: Array = Brush._held.filter(func(b: Brush.Book) -> bool: return b != null and b.used > 0)
	Brush._due.assign(Brush._books.values().filter(func(b: Brush.Book) -> bool: return b != null and b.slot < 0))
	while not Brush._due.is_empty():
		Brush.settle()
	_yes("hand %d: a late book took the place of one that is on the screen" % n, shown.all(func(b: Brush.Book) -> bool: return b.slot >= 0))
	var im := get_viewport().get_texture().get_image()
	if G.args.has("hand-save"):
		im.save_png("%s/hand_%02d.png" % [G.args["hand-save"], n])
	if not tiles:
		return
	var cards: Array = s.get(&"_cards")
	_yes("hand %d: %d cards of %d on the screen" % [n, cards.size(), hand.size()], cards.size() == hand.size())
	var to := Vector2(im.get_size()) / s.canvas()
	for c: Object in cards:
		var r: Rect2 = c.get(&"rect")
		var side: float = c.get(&"side")
		var pad := (r.size.y - side) * 0.5
		var tile := Rect2(r.position + Vector2(pad, pad), Vector2(side, side)).grow(-side * 0.12)
		var hit := 0
		var all := 0
		var x := tile.position.x
		while x < tile.end.x:
			var y := tile.position.y
			while y < tile.end.y:
				var q := im.get_pixelv(Vector2i(Vector2(x, y) * to))
				all += 1
				hit += 1 if q.get_luminance() < 0.6 else 0
				y += 2.0
			x += 2.0
		var share := float(hit) / float(maxi(all, 1))
		_yes("hand %d: the picture of %s is not in its tile (%.3f)" % [n, c.get(&"data").id, share], share >= LEAST)
		var said: PackedStringArray = c.get(&"body")
		_yes("hand %d: the words of %s are cut: %s" % [n, c.get(&"data").id, " / ".join(said)], said.is_empty() or not said[-1].ends_with("…"))
		if G.args.has("hand-all"):
			print("HAND_PIC %.3f %s" % [share, c.get(&"data").id])


func _held() -> Array:
	return Brush._held.map(func(b: Brush.Book) -> String: return String(b.id) if b != null else "")
