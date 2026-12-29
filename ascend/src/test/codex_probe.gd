extends Node
## Dev tool (--tool=codex_probe): opens the codex with its lists grown to a size the game does not have
## yet (60 jobs, 300 cards), and checks that the paged lists hold.
##   --codex-tab=0|1|2   직업 | 적 | 증강 (default 2)
##   --codex-n=N         repeat the tab's entries until it has N (default: as the game has them)
##   --codex-met         적: show every enemy as met, whatever the save says
##   --codex-traits      증강: add three job-only cards in the shape a job's traits() is to return
##                       (one with a build and no picture of its own, one with neither, one 프리즘 grade)
##   --codex-page=K      show list page K (0-based)
##   --codex-kind=F      증강: the kind chip to press first (CodexCards.ALL .. TRAIT)
##   --codex-open=I      open entry I's page
##   --codex-walk        (headless is enough) go through every list page and every entry and print
##                       `CODEX_WALK … ok`, or the first thing that is wrong: a tile outside the grid's
##                       room, over the page counter or over another tile; an entry on no list page or
##                       on two; an entry whose page does not come back to the list page that holds it;
##                       ‹ › on a page not visiting every entry once.
##                       Then the finger: a sweep turns the list's page and opens nothing, a tap opens the tile under it when it
##                       leaves, a sideways sweep over a page goes to the next one; the list is where it was left when the codex is
##                       opened again. On a job's page: every limit, augment and handed-down ability of his is told, and a job
##                       whose quest is done says so and names no price. Ends with `CHECK_SUM codex_walk ok=N fail=N` and quits.
## Add --shots=DIR --shot-at=1.5 to look at it (rendered run).

var _frames: int = 0
var _done: bool = false
var _ok: int = 0
var _bad: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _done:
		return
	_frames += 1
	if _frames < 3 or G.ui == null:
		return
	_done = true
	Acct.d = Acct._clean({})                  # (a new account: the starting jobs are his ...)
	var tab := clampi(int(G.args.get("codex-tab", "2")), 0, 2)
	G.ui.open_codex()
	var his := JobDB.playable().filter(func(id: StringName) -> bool: return Chars.open(id)).size()
	_say("opens on the jobs", G.ui.screen != null and int(G.ui.screen.get(&"_tab")) == 0
		and String((G.ui.screen.get(&"_b_tabs") as Array)[0].label) == "직업 %d/%d" % [his, JobDB.playable().size()])
	G.ui.close_screen()
	G.ui.open_codex(tab)
	var s: Node = G.ui.screen
	if s == null:
		print("CODEX_WALK FAIL: the codex did not open")
		return
	s.call(&"fill")
	if G.args.has("codex-met"):
		_meet_all(s)
	if G.args.has("codex-traits"):
		_add_traits(s)
	_grow(s, tab, int(G.args.get("codex-n", "0")))
	if G.args.has("codex-kind") and tab == 2:
		s.set(&"_filter", clampi(int(G.args.get("codex-kind", "0")), 0, CodexCards.FILTERS.size() - 1))
		s.call(&"_refilter")
	s.call(&"layout")
	if G.args.has("codex-walk"):
		var kinds: Array[int] = [0]
		if tab == 2:
			kinds.clear()
			for f in CodexCards.FILTERS.size():
				if (s.get(&"_card_n") as PackedInt32Array)[f] > 0:
					kinds.append(f)
		for f in kinds:
			if tab == 2:
				s.set(&"_filter", f)
				s.call(&"_refilter")
				(s.get(&"_lpage") as Array)[2] = 0
				s.call(&"layout")
			var why := _walk(s, tab)
			print("CODEX_WALK tab=%d kind=%d canvas=%s n=%d open=%d per=%d pages=%d %s" % [
				tab, f, s.call(&"canvas"), int(s.call(&"_list_n")), int(s.call(&"_count")), int(s.get(&"_per")),
				int(s.get(&"_pages")), "ok" if why == "" else "FAIL: " + why])
			_ok += int(why == "")
			_bad += int(why != "")
		_fingers(s, tab)
		if tab == 0:
			_won()
		_again(tab)
		print("CHECK_SUM codex_walk tab=%d ok=%d fail=%d" % [tab, _ok, _bad])
		get_tree().quit()
		return
	if G.args.has("codex-page"):
		(s.get(&"_lpage") as Array)[tab] = int(G.args.get("codex-page", "0"))
		s.call(&"layout")
	if G.args.has("codex-open"):
		s.call(&"_open_page", clampi(int(G.args.get("codex-open", "0")), 0, maxi(int(s.call(&"_count")) - 1, 0)))
	(s as CanvasItem).queue_redraw()


func _say(what: String, ok: bool, got: String = "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	if not ok:
		print("CODEX_WALK FAIL: %s%s" % [what, "" if got == "" else " (%s)" % got])


## A finger that comes down at `from`, goes to `to` in eight steps and leaves.
func _sweep(s: Node, from: Vector2, to: Vector2) -> void:
	s.set(&"lock_until", 0.0)
	s.call(&"touch", 2, from, true)
	for i in 8:
		s.call(&"drag", 2, from.lerp(to, float(i + 1) / 8.0))
	s.call(&"touch", 2, to, false)


func _fingers(s: Node, tab: int) -> void:
	s.call(&"_open_page", -1)                 # (the walk may have stopped on one)
	if tab == 2:
		s.set(&"_filter", CodexCards.ALL)
		s.call(&"_refilter")
	var lpage: Array = s.get(&"_lpage")
	lpage[tab] = 0
	s.call(&"layout")
	var pages := int(s.get(&"_pages"))
	var tile: Rect2 = (s.get(&"_tiles") as Array)[1]
	var c := tile.get_center()
	var at := func() -> String: return "list page %d, entry %d" % [int(lpage[tab]), int(s.get(&"_page"))]
	if pages > 1:
		for to: Vector2 in [Vector2(-220.0, 10.0), Vector2(10.0, -220.0)]:
			_sweep(s, c, c + to)
			_say("a sweep on turns the list", int(lpage[tab]) == 1 and int(s.get(&"_page")) == -1, at.call())
			_sweep(s, c, c - to)
			_say("a sweep back turns it back", int(lpage[tab]) == 0 and int(s.get(&"_page")) == -1, at.call())
		_sweep(s, c, c + Vector2(220.0, 0.0))
		_say("before the first list page there is none", int(lpage[tab]) == 0 and int(s.get(&"_page")) == -1, at.call())
	_sweep(s, c, c + Vector2(50.0, 0.0))
	_say("half a sweep does nothing", int(lpage[tab]) == 0 and int(s.get(&"_page")) == -1, at.call())
	s.call(&"touch", 2, c, true)
	_say("a tile waits for the finger to leave", int(s.get(&"_page")) == -1, at.call())
	s.call(&"drag", 2, c + Vector2(8.0, 6.0))
	s.call(&"touch", 2, c + Vector2(8.0, 6.0), false)
	_say("a tap opens the tile under it", int(s.get(&"_page")) == 1, at.call())
	var sheet: DragSheet = s.get(&"_sheet")
	var m := sheet.position + sheet.size * 0.5
	_sweep(s, m, m + Vector2(-240.0, 20.0))
	_say("a sweep over a page goes to the next one", int(s.get(&"_page")) == 2, at.call())
	_sweep(s, m, m + Vector2(240.0, 20.0))
	_say("... and back", int(s.get(&"_page")) == 1, at.call())
	_sweep(s, m, m + Vector2(30.0, -240.0))
	_say("a finger that drags the words up stays on the page", int(s.get(&"_page")) == 1, at.call())
	s.call(&"_open_page", -1)


## A job whose quest is done: no lock, no price, a way to him. One that is his has no such button, a locked one has.
func _won() -> void:
	Acct.add_stat("kill", 1000000)
	Acct.add_stat("boss", 0)
	G.ui.close_screen()
	G.ui.open_codex()
	var s: Node = G.ui.screen
	s.call(&"fill")
	var jobs: Array = s.get(&"_jobs")
	var n := 0
	for i in jobs.size():
		s.call(&"_open_page", i)
		var kinds := ""
		var said := ""
		for row: Dictionary in s.get(&"_rows"):
			kinds += String(row.k) + " "
			said += String(row.get("s", "")) + " "
		var id: StringName = jobs[i]
		var get_b: UiKit.Btn = s.get(&"_b_get")
		n += int(Chars.waiting(id))
		_say("%s: a lock, a mark or neither" % id, kinds.contains("lock ") == (not Chars.open(id) and not Chars.waiting(id))
			and kinds.contains("ready ") == Chars.waiting(id) and get_b.shown == not Chars.open(id), kinds)
		if Chars.waiting(id):
			_say("%s is won: no price" % id, not said.contains(Chars.price_word(id)), said)
	_say("somebody's quest is done", n > 0)
	# to where he is got, and back to his page
	var shut: int = jobs.find_custom(func(id: StringName) -> bool: return not Chars.open(id) and not Chars.waiting(id))
	s.call(&"_open_page", shut)
	s.call(&"pressed_button", &"get")
	_say("a locked job's page leads to the jobs", String(G.ui.get(&"_page")) == "jobs")
	G.ui.leave_page()
	_say("... and from there back to it", String(G.ui.get(&"_page")) == "codex" and int(G.ui.screen.get(&"_page")) == shut, str(G.ui.get(&"_page")))
	G.ui.screen.call(&"back")
	_say("... to the list", int(G.ui.screen.get(&"_page")) == -1)
	G.ui.screen.call(&"back")
	_say("... and home", G.ui.get(&"_page") == &"" and G.ui.get(&"_at_home"))
	G.ui.open_codex()


## Closed and opened again: the list stands where it was left, and without a wish for a tab it is the jobs'.
func _again(tab: int) -> void:
	var s: Node = G.ui.screen
	(s.get(&"_lpage") as Array)[tab] = 1
	s.call(&"_open_page", -1)
	s.call(&"layout")
	var was: Array = (s.get(&"_lpage") as Array).duplicate()
	s.call(&"back")
	G.ui.open_codex()
	_say("opened again: the jobs, and every list where it was", int(G.ui.screen.get(&"_tab")) == 0 and G.ui.screen.get(&"_lpage") == was, str(G.ui.screen.get(&"_lpage"), was))


## What is not told of job `id` on his page ("" = everything is).
func _untold(id: StringName, rows: Array) -> String:
	var said := ""
	for row: Dictionary in rows:
		if String(row.k) in ["text", "head", "pair"]:
			said += String(row.s)
	said = said.replace(" ", "")
	var job := JobDB.proto(id)
	var due: Array[String] = CardLimits.of("job:%s" % id) + CardLimits.of("awaken:%s" % id)
	for form: Dictionary in job.awaken_forms():
		due += CardLimits.of("awaken:%s:%s" % [id, form.id])
	for c: Dictionary in job.traits() + job.legacies():
		due.append("%s: %s" % [c.name, c.desc])
	for d in due:
		if not said.contains(d.replace(" ", "")):
			return d
	return ""


func _add_traits(s: Node) -> void:
	var cards: Array = s.get(&"_cards")
	var made: Array[Dictionary] = [
		{"id": &"brace", "name": "버티며 모으기", "desc": "스킬을 모으는 동안 받는 피해 -40%", "build": "생존",
			"detail": "스킬 시전 준비 동작이 시작될 때부터 끝날 때까지 받는 피해가 40% 줄어든다. 방어 강화 카드와 곱으로 겹친다."},
		{"id": &"plain", "name": "이름이 아주 긴 직업 전용 증강 카드", "desc": "그림도 빌드도 없는 카드"},
		{"id": &"top", "name": "끝없는 사슬", "lines": ["사슬이 닿는 거리 +25%", "끝에 맞은 적은 1초 묶인다"], "rarity": Rarity.PRISM, "build": "평타"},
	]
	for i in made.size():
		var jid: StringName = [&"chain", &"ninja", &"chain"][i]
		var e: Dictionary = CodexCards._trait(jid, JobDB.proto(jid), made[i])
		print("CODEX_ART %s -> %s" % [e.id, CardArt.id_of(e.card)])
		cards.append(e)
	var typed: Array[Dictionary] = []
	typed.assign(cards)
	s.set(&"_card_n", CodexCards.counts(typed))
	s.call(&"_refilter")
	(s.get(&"_b_tabs") as Array)[2].label = "증강 %d" % cards.size()


func _meet_all(s: Node) -> void:
	var kinds: Array = s.get(&"_kinds")
	var seen: Array = s.get(&"_seen")
	var figs: Array = s.get(&"_figs")
	for i in kinds.size():
		if seen[i]:
			continue
		seen[i] = true
		figs[i] = s.call(&"_make_fig", kinds[i], i)


## Repeat the tab's entries until it has `n`.
func _grow(s: Node, tab: int, n: int) -> void:
	match tab:
		1:
			var kinds: Array = s.get(&"_kinds")
			var seen: Array = s.get(&"_seen")
			var figs: Array = s.get(&"_figs")
			var base := kinds.size()
			while base > 0 and kinds.size() < n:
				var k: StringName = kinds[kinds.size() % base]
				var met := kinds.size() % 5 != 4         # every fifth one not met yet
				kinds.append(k)
				seen.append(met)
				figs.append(s.call(&"_make_fig", k, figs.size()) if met else null)
		0:
			var jobs: Array = s.get(&"_jobs")
			var owned: Array = s.get(&"_owned")
			var base2 := jobs.size()
			while base2 > 0 and jobs.size() < n:
				jobs.append(jobs[jobs.size() % base2])
				owned.append(jobs.size() % 3 != 0)          # every third one still locked
		2:
			var cards: Array = s.get(&"_cards")
			var base3 := cards.size()
			while base3 > 0 and cards.size() < n:
				var e: Dictionary = (cards[cards.size() % base3] as Dictionary).duplicate()
				e["name"] = "%s %d" % [String(e.name), cards.size() / base3 + 1]
				cards.append(e)
			var typed: Array[Dictionary] = []
			typed.assign(cards)
			s.set(&"_card_n", CodexCards.counts(typed))
			s.call(&"_refilter")


## "" when the tab's list and pages hold together, else the first thing that is wrong.
func _walk(s: Node, tab: int) -> String:
	var lpage: Array = s.get(&"_lpage")
	lpage[tab] = 0
	s.call(&"layout")
	var n := int(s.call(&"_list_n"))
	var pages := int(s.get(&"_pages"))
	var cv: Vector2 = s.call(&"canvas")
	var on := PackedInt32Array()
	on.resize(n)
	for p in pages:
		lpage[tab] = p
		s.call(&"layout")
		if int(s.get(&"_pages")) != pages:
			return "the number of pages changed on page %d" % p
		var tiles: Array = s.get(&"_tiles")
		var first := int(s.get(&"_first"))
		var bar: Rect2 = (s.get(&"_b_close") as UiKit.Btn).rect
		var pager: Vector2 = s.get(&"_pager_at")
		if tiles.is_empty():
			return "list page %d is empty" % p
		for i in tiles.size():
			var r: Rect2 = tiles[i]
			if first + i >= n:
				return "list page %d has a tile past the last entry" % p
			on[first + i] += 1
			if r.position.x < -0.5 or r.end.x > cv.x + 0.5 or r.position.y < float(s.get(&"_grid_top")) - 0.5:
				return "list page %d tile %d is outside the screen: %s" % [p, i, r]
			if r.end.y > bar.position.y - 0.5:
				return "list page %d tile %d runs into the bottom bar: %s / %s" % [p, i, r, bar]
			if pages > 1 and r.end.y > pager.y - 1.0:
				return "list page %d tile %d runs into the page counter: %s / %.0f" % [p, i, r, pager.y]
			for j in i:
				if r.grow(-0.5).intersects(tiles[j]):
					return "list page %d tiles %d and %d overlap" % [p, j, i]
		# the bar of a paged list: ‹ 닫기 › side by side
		if pages > 1:
			var bp: Rect2 = (s.get(&"_b_prev") as UiKit.Btn).rect
			var bn: Rect2 = (s.get(&"_b_next") as UiKit.Btn).rect
			if bp.intersects(bar) or bn.intersects(bar) or not (s.get(&"_b_prev") as UiKit.Btn).shown:
				return "the bottom bar's buttons overlap or ‹ is hidden"
	for at in n:
		if on[at] != 1:
			return "entry %d is on %d list pages" % [at, on[at]]
	# every entry that opens comes back to the list page that holds it
	var count := int(s.call(&"_count"))
	var opens: Array[int] = []
	for at in count:
		if tab == 1 and not bool((s.get(&"_seen") as Array)[at]):
			continue
		opens.append(at)
		s.call(&"_open_page", at)
		if int(s.get(&"_page")) != at or (s.get(&"_b_close") as UiKit.Btn).shown or not (s.get(&"_b_list") as UiKit.Btn).shown:
			return "entry %d did not open as a page" % at
		if (s.get(&"_rows") as Array).is_empty():
			return "entry %d opened an empty page" % at
		if tab == 0:
			var told := 0
			for row0: Dictionary in s.get(&"_rows"):
				if row0.k == "facts":
					told = (row0.rows as Array).size()
					var gap := _untold((s.get(&"_jobs") as Array)[at], row0.rows)
					if gap != "":
						return "entry %d's page does not tell: %s" % [at, gap]
			if told < 30:
				return "entry %d's page tells %d facts" % [at, told]
		var bad := _drags(s)
		if bad != "":
			return "entry %d's page %s" % [at, bad]
		for row: Dictionary in s.get(&"_rows"):
			if String(row.get("s", "")).ends_with("…"):
				return "entry %d's page cuts a line short: %s" % [at, String(row.s)]
			if tab != 0 and String(row.get("s", "")).trim_suffix(".").ends_with("니다"):
				return "entry %d's page changes its tone: %s" % [at, String(row.s)]
		s.call(&"_open_page", -1)
		var first2 := int(s.get(&"_first"))
		if at < first2 or at >= first2 + (s.get(&"_tiles") as Array).size():
			return "entry %d came back to list page %d, which does not hold it" % [at, int(lpage[tab])]
	# ‹ › on a page: every entry that opens, once, and round to the start
	if not opens.is_empty():
		s.call(&"_open_page", opens[0])
		var visited: Array[int] = []
		for _k in opens.size():
			visited.append(int(s.get(&"_page")))
			s.call(&"_step", 1)
		if int(s.get(&"_page")) != opens[0]:
			return "› did not come round to the first entry"
		if visited != opens:
			return "› visited %d entries in an order that is not the list's" % visited.size()
		s.call(&"_step", -1)
		if int(s.get(&"_page")) != opens[opens.size() - 1]:
			return "‹ from the first entry did not reach the last"
		s.call(&"_open_page", -1)
	lpage[tab] = 0
	s.call(&"layout")
	return ""


## The words of the open page can all be read: a finger pulls the sheet up as far as its last row, and down again.
func _drags(s: Node) -> String:
	var sheet: DragSheet = s.get(&"_sheet")
	var rows: Array = s.get(&"_rows")
	var last := float(rows[rows.size() - 1].y) + 12.0 + 31.0
	if not sheet.visible or sheet.size.y < 200.0:
		return "has only %d px for its words" % int(sheet.size.y)
	if last > sheet.x_max + sheet.size.y + 0.5:
		return "ends %d px below what the finger can reach" % int(last - sheet.x_max - sheet.size.y)
	if sheet.x_max <= 0.0:
		return ""
	s.set(&"lock_until", 0.0)                # (a screen that has just opened takes no touch yet)
	var c := sheet.position + sheet.size * 0.5
	for up: bool in [true, false]:
		s.call(&"touch", 3, c, true)
		for i in 120:
			s.call(&"drag", 3, c + Vector2(0.0, (-40.0 if up else 40.0) * float(i + 1)))
		s.call(&"touch", 3, c, false)
		if absf(sheet.x - (sheet.x_max if up else 0.0)) > 0.5:
			return "stops at %d of %d px when it is dragged %s" % [int(sheet.x), int(sheet.x_max), "up" if up else "down"]
	return ""
