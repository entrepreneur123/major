extends Node
## Dev tool (--tool=detail_probe): takes a lot of cards, opens a screen that lists them and taps every
## tile of the list, the way a finger does, to check that each one opens its own detail (PickDetail).
##   --detail-host=pause|pick|result|hand   where (default pause; pick and hand need --stage=N on an augment
##                       round, pause and result one that is not). Screen sizes need a rendered run.
##                       hand = the cards that are dealt, before one is taken: 자세히 opens the selected one, ‹ › turn
##                       to the others and select them; with --detail-all every card there is, as an offered one
##   --detail-all        take every card there is: the ordinary cards at each grade, every prism, every
##                       trait of the hero's job and every trait the other jobs hand down, the awakening
##   --detail-cards=ID,ID   … or just these, in this order (as --grant writes them; "awaken" too)
##   --detail-open=I     leave effect I open (for a picture) instead of walking
##   --detail-quit       end with a CHECK_SUM line and quit (check_all.sh)
## Prints one line per run: `DETAIL_WALK … ok`, or every thing that is wrong: a tile that opens another
## effect or none; an effect with nothing to read; a row that was cut, leaves the sheet, runs into its
## neighbour or still holds a {0}; copies without a total; a sheet that does not close by 닫기, by a tap
## beside it or by back.

var _step: int = 0
var _at: float = 0.0
var _bad: PackedStringArray = PackedStringArray()
var items_n: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_dt: float) -> void:
	if G.ui == null or G.player == null or G.dir == null or G.rt < _at:
		return
	var host := String(G.args.get("detail-host", "pause"))
	match _step:
		0:
			if G.rt < 0.6 or G.player.job == null or (G.player.job.id == &"novice" and host != "hand"):
				return
			if host == "hand":
				_step = 3
				_at = G.rt + 1.0
				return
			_take()
			if host == "pause":
				G.ui.open_pause()
			elif host == "result":
				G.cheat_invincible = false
				G.player.hp = 0.0
				G.player.call(&"_die")
			else:
				# the hand is already up: its sheet reads the picks again
				var scr: UiScreen = G.ui.screen
				if scr != null and scr.get(&"_sheet") != null:
					(scr.get(&"_sheet") as StatSheet.Block).read(G.player, G.dir.picks)
					scr.layout()
					scr.queue_redraw()
			_step = 1
			_at = G.rt + (4.0 if host == "result" else 1.2)
		1:
			_step = 2
			var s: UiScreen = G.ui.screen
			if s == null:
				print("DETAIL_WALK FAIL host=%s: no screen is open" % host)
				return
			var want: String = {"pause": "pause_screen", "pick": "augment_screen", "result": "result_screen"}.get(host, "")
			if not String((s.get_script() as Script).resource_path).contains(want):
				print("DETAIL_WALK FAIL host=%s: the open screen is %s" % [host, (s.get_script() as Script).resource_path])
				return
			if _items(s).size() < G.dir.deck.stat_counts.size():
				_bad.append("the list holds %d effects, but %d stat cards alone were taken" % [_items(s).size(), G.dir.deck.stat_counts.size()])
			if G.args.has("detail-open"):
				PickDetail.open(s, _items(s), int(G.args.get("detail-open", "0")))
				return
			_walk(host, s)
			_sum(items_n)
		3:
			_step = 2
			_walk_hand()
			_sum(items_n)


func _walk_hand() -> void:
	var s: UiScreen = G.ui.screen
	if s == null or s.get(&"_btn_info") == null:
		print("DETAIL_WALK FAIL host=hand: no hand is open")
		return
	var cards: Array = s.get(&"_cards")
	var hand: Array = []
	for c: Object in cards:
		hand.append(c.get(&"data"))
	var items := StatSheet.offered(hand)
	var info: UiKit.Btn = s.get(&"_btn_info")
	var others: Array[Rect2] = [(s.get(&"_btn_ok") as UiKit.Btn).rect]
	if (s.get(&"_btn_rr") as UiKit.Btn).shown:
		others.append((s.get(&"_btn_rr") as UiKit.Btn).rect)
	for r in others:
		if r.intersects(info.rect):
			_bad.append("자세히 lies on another button")
	for b: UiKit.Btn in s.buttons:
		if b.shown and b.label != "" and UiKit.tw(b.label, b.fs, false) > b.rect.size.x - 20.0:
			_bad.append("'%s' does not fit its button" % b.label)
	_tap(s, info.rect.get_center())
	var d := s.over as PickDetail
	if d == null:
		_bad.append("자세히 opens nothing")
	else:
		for i in items.size():
			if int(s.get(&"_sel")) != i:
				_bad.append("card %d is read, card %d is selected" % [i, int(s.get(&"_sel"))])
			_check(d, items, i, s)
			_tap(d, d._b_next.rect.get_center())
		if G.args.has("detail-open"):
			for i2 in int(G.args.get("detail-open", "0")):
				_tap(d, d._b_next.rect.get_center())
			return
		_tap(d, d._b_close.rect.get_center())
		if s.over != null:
			_bad.append("자세히 does not close")
		if int(s.get(&"_state")) != 0 or G.ui.screen != s:
			_bad.append("reading a card took it")
	var all := 0
	if G.args.has("detail-all"):
		_check_limits()
		var every: Array = []
		for id in _all_ids(G.player):
			if not id.begins_with("awaken"):
				every.append(G.dir.deck.debug_card(id, G.player))
		all = every.size()
		var many := StatSheet.offered(every)
		PickDetail.open(s, many, 0)
		var d2 := s.over as PickDetail
		for i3 in many.size():
			_check(d2, many, i3, s)
			_tap(d2, d2._b_next.rect.get_center())
		d2.back()
	for b2 in _bad:
		print("DETAIL_WALK FAIL host=hand: %s" % b2)
	items_n = items.size() + all
	print("DETAIL_WALK host=hand job=%s canvas=%s cards=%d all=%d %s" % [G.player.job.id, s.canvas(), items.size(), all,
		"ok" if _bad.is_empty() else "FAIL (%d)" % _bad.size()])


## Every card of the game, of every job, has a row of limits (an empty one = looked at, has none), no row is left of a card
## that is gone, and every line is a finished one.
func _check_limits() -> void:
	var want := {}
	for c: Dictionary in Deck.cards():
		want["stat:%s" % c.id] = true
	for pr: Dictionary in Prisms.LIST:
		want["prism:%s" % pr.id] = true
	for jid: StringName in JobDB.playable():
		var job := JobDB.create(jid)
		want["job:%s" % jid] = true
		for tr: Dictionary in job.traits():
			want["trait:%s:%s" % [jid, tr.id]] = true
		for lg: Dictionary in job.legacies():
			want["legacy:%s:%s" % [jid, lg.id]] = true
		var forms := job.awaken_forms()
		for f: Dictionary in forms:
			want["awaken:%s:%s" % [jid, f.id]] = true
		if forms.is_empty():
			want["awaken:%s" % jid] = true
	for key: String in want:
		if not CardLimits.known(key):
			_bad.append("no row of limits for %s" % key)
		for s: String in CardLimits.of(key):
			if s.strip_edges() == "" or s.contains("{") or s.ends_with("."):
				_bad.append("limit of %s: '%s' is not a finished line" % [key, s])
	for key2: String in CardLimits.TEXT:
		if not want.has(key2):
			_bad.append("limits of a card that does not exist: %s" % key2)
	print("DETAIL_LIMITS cards=%d lines=%d" % [want.size(), CardLimits.TEXT.values().reduce(func(a: int, b: Array) -> int: return a + b.size(), 0)])


## With --detail-quit (check_all.sh): the line every check ends with, and the end.
func _sum(n: int) -> void:
	if G.args.has("detail-quit"):
		if n == 0:
			_bad.append("nothing was read")
		print("CHECK_SUM detail ok=%d fail=%d" % [n, _bad.size()])
		get_tree().quit()


## Every card there is, for a hero of this job, as --grant writes them.
func _all_ids(p: Player) -> PackedStringArray:
	var ids := PackedStringArray()
	for c: Dictionary in Deck.cards():
		for tier in 3:
			ids.append("stat:%s:%d" % [c.id, tier])
	for pr: Dictionary in Prisms.LIST:
		ids.append("prism:%s" % pr.id)
	for tr: Dictionary in p.job.traits():
		ids.append("trait:%s:%s" % [p.job.id, tr.id])
	for jid: StringName in JobDB.playable():
		if jid == p.job.id or jid == &"novice":
			continue
		for lg: Dictionary in JobDB.create(jid).legacies():
			ids.append("legacy:%s:%s" % [jid, lg.id])
	ids.append("awaken")
	return ids


func _take() -> void:
	var p: Player = G.player
	var ids := PackedStringArray()
	if G.args.has("detail-all"):
		ids = _all_ids(p)
	else:
		ids = String(G.args.get("detail-cards", "")).split(",", false)
	var n := 0
	for id in ids:
		n += 1
		if id.begins_with("awaken"):
			if not p.job.awakened:
				G.dir.call(&"_set_form", p, id.get_slice(":", 1) if id.contains(":") else "")
				p.job.awaken(p)
				p.awakened = true
				p.refresh_stats()
				G.dir.picks.append(G.dir.call(&"_awaken_pick", p, 13))
			continue
		var card: Dictionary = G.dir.deck.debug_card(id, p)
		if card.is_empty():
			_bad.append("no card '%s'" % id)
			continue
		G.dir.call(&"_apply_card", card, 5 + (n % 9) * 2)


func _items(s: UiScreen) -> Array[StatSheet.Item]:
	if s.get(&"_sheet") is StatSheet.Block:
		return (s.get(&"_sheet") as StatSheet.Block).items
	var out: Array[StatSheet.Item] = []
	out.assign(s.get(&"_items"))
	return out


func _tiles(s: UiScreen) -> Array:
	if s.get(&"_sheet") is DragSheet:
		return [s.get(&"_tiles"), 0, 0, Rect2()]
	var src: Object = s.get(&"_sheet") if s.get(&"_sheet") != null else s
	return [src.get(&"_tiles"), src.get(&"_first"), src.get(&"_more"), src.get(&"_more_at")]


func _tap(s: UiScreen, at: Vector2) -> void:
	s.t = maxf(s.t, 5.0)
	UiScreen._fired = 0              # (all in one frame: no finger's second tap)
	s.touch(0, at, true)
	s.touch(0, at, false)


func _walk(host: String, s: UiScreen) -> void:
	var items := _items(s)
	var seen: Dictionary = {}
	var pages := 0
	var pill := 0
	while pages < 40:
		var page := _tiles(s)
		var tiles: Array = page[0]
		if tiles.is_empty():
			# a form without room for tiles: one button in the header opens the first effect
			var sheet: StatSheet.Block = s.get(&"_sheet") as StatSheet.Block
			if sheet == null or not bool(s.get(&"_sheet_on")):
				_bad.append("the screen has no room for the list at all")
				break
			var pr: Rect2 = sheet.get(&"_pill")
			var name_end: float = sheet.rect.position.x + StatSheet.PAD + float(sheet.get(&"_title_w"))
			if pr.position.x < name_end + 4.0:
				_bad.append("the header's button runs over the hero's name")
			_tap(s, pr.get_center())
			pill = 1
			if s.over == null:
				_bad.append("the header's button opens nothing")
				break
			for i in items.size():
				_check(s.over as PickDetail, items, i, s)
				seen[i] = true
				_tap(s.over, (s.over as PickDetail)._b_next.rect.get_center())
			s.over.back()
			break
		for k in tiles.size():
			var i := int(page[1]) + k
			var r: Rect2 = tiles[k]
			var drags := s.get(&"_sheet") as DragSheet
			if drags != null:                # (the result: the tiles are on the sheet, which is dragged)
				drags.call(&"_put", clampf(r.position.y - 40.0, 0.0, drags.x_max))
				r.position += drags.position - Vector2(0.0, drags.x)
				if r.end.y > drags.position.y + drags.size.y + 0.5:
					_bad.append("tile %d cannot be dragged into sight" % i)
			if not Rect2(Vector2.ZERO, s.canvas()).encloses(r):
				_bad.append("tile %d leaves the screen" % i)
			_tap(s, r.get_center())
			var d := s.over as PickDetail
			if d == null:
				_bad.append("tile %d (%s) opens nothing" % [i, items[i].name])
				continue
			_check(d, items, i, s)
			seen[i] = true
			match k % 3:
				0: _tap(d, d._b_close.rect.get_center())
				1: _tap(d, Vector2(s.canvas().x * 0.5, maxf(4.0, d._panel.position.y - 20.0)))
				2: G.ui.on_back()
			if s.over != null:
				_bad.append("effect %d does not close (way %d)" % [i, k % 3])
				s.over.back()
			if G.ui.screen != s:
				_bad.append("closing effect %d closed the screen under it" % i)
				break
		pages += 1
		if int(page[2]) <= 0:
			break
		var before := int(page[1])
		_tap(s, (page[3] as Rect2).get_center())
		if int(_tiles(s)[1]) == before:
			_bad.append("+N does not turn the page")
			break
		if int(_tiles(s)[1]) == 0:
			break
	if seen.size() != items.size():
		_bad.append("%d of %d effects can be opened" % [seen.size(), items.size()])
	for b in _bad:
		print("DETAIL_WALK FAIL host=%s: %s" % [host, b])
	items_n = items.size()
	print("DETAIL_WALK host=%s job=%s canvas=%s items=%d pages=%d pill=%d %s" % [host, G.player.job.id, s.canvas(), items.size(), pages, pill,
		"ok" if _bad.is_empty() else "FAIL (%d)" % _bad.size()])


func _check(d: PickDetail, items: Array[StatSheet.Item], i: int, s: UiScreen) -> void:
	var it := items[i]
	var who := "effect %d (%s)" % [i, it.name]
	if d._i != i:
		_bad.append("%s opened effect %d" % [who, d._i])
		return
	if d._cut > 0:
		_bad.append("%s: %d rows cut" % [who, d._cut])
	if not Rect2(0.0, s.ui.my, s.canvas().x, s.canvas().y - s.ui.my).encloses(d._panel):
		_bad.append("%s: the sheet leaves the screen (%s)" % [who, d._panel])
	var inner := d._panel.size.x - PickDetail.PAD * 2.0
	var by := d._b_close.rect.position.y - d._panel.position.y
	var words := 0
	var last_y := -100.0
	var when_y := -1.0
	var when_w := 0.0
	for row: Dictionary in d._rows:
		var k := String(row.k)
		var y := float(row.y)
		if k == "grade":
			when_y = y
			when_w = UiKit.tw(String(row.when), UiKit.T_CAP, false)
			continue
		var txt := String(row.s)
		var fs := UiKit.T_BODY if k == "body" else UiKit.T_CAP
		var w := UiKit.tw(txt, fs, k == "head") + float(row.get("x", 0.0))
		if y == when_y and when_w > 0.0:
			w += when_w + 8.0
		if w > inner + 0.5:
			_bad.append("%s: '%s' is wider than the sheet (%.0f > %.0f)" % [who, txt, w, inner])
		if txt.contains("{") or txt.contains("}") or txt.strip_edges() == "":
			_bad.append("%s: '%s' is not a finished line" % [who, txt])
		if y < last_y + float(fs) + 2.0:
			_bad.append("%s: '%s' lies on the row above it" % [who, txt])
		if y + float(fs) > by - 4.0:
			_bad.append("%s: '%s' lies on the buttons" % [who, txt])
		last_y = y
		if k != "head":
			words += 1
	if words == 0:
		_bad.append("%s: nothing to read" % who)
	if d._meta.is_empty():
		_bad.append("%s: no kind" % who)
	for m in d._meta:
		if UiKit.tw(m, UiKit.T_CAP, false) > inner - PickDetail.ART - 20.0 + 0.5:
			_bad.append("%s: '%s' is wider than the head" % [who, m])
	var count_w := UiKit.tw("%d / %d" % [i + 1, items.size()], UiKit.T_CAP, false)
	if UiKit.tw(d._name, d._name_fs, false) > inner - PickDetail.ART - 20.0 - count_w - 6.0:
		_bad.append("%s: the name runs into the counter" % who)
	if it.kind == "stat" and it.name.is_empty():
		_bad.append("%s: no name" % who)
	if it.kind == "stat" and it.count > 1 and (StatSheet.describe(it, G.player).total as Array).is_empty():
		_bad.append("%s: %d copies without a total" % [who, it.count])
