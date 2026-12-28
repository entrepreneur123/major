extends UiScreen
## 도감: the enemies the player has met, the jobs of the game and every augment card, opened from the
## home screen.
##
##     도감
##     [ 적 9/14 ][ 직업 4/60 ][ 증강 43 ]
##     ╭────╮╭────╮╭────╮╭────╮      a tile per enemy, in the order they first appear: the game's own
##     │ fig ││ fig ││ ?  ││ ?  │      figure and its name — or "?" and the round it is first met in
##     ╰────╯╰────╯╰────╯╰────╯      (an enemy enters the codex when it is met: Save.meet_enemy)
##     왕관을 쓴 적 · …                 on the last list page, when there is room: what a crown means (EnemyDB.CROWN)
##     (            닫기            )
##
## A tile opens the PAGE of that entry (the list makes way for it; ‹ › step through the entries):
##   an enemy   its figure large, where it stands in a formation, the round it appears from, its
##              health / damage / speed against the rest of the roster, how it attacks and what is peculiar to it (EnemyDB.HOW)
##   a job      the hero in that job (idling), its grade, numbers, what its attacks / trait / skill
##              do, what its awakening changes, and what it hands down as a second job
##
##   a card     its picture, the grades it comes in with each grade's numbers, how it is met, and
##              the long text when it has one. The cards can be narrowed by kind (강화 / 프리즘 /
##              유산 / 전용); a kind with no card yet has no chip.
##
## The job tab also says how far the roster is: the jobs that exist, then the next one in line as a
## closed tile, then how many are still to come (JobDB.JOB_GOAL).
## A list that does not fit one screen is PAGED: ‹ › stand beside 닫기 and "2 / 5" above them. The
## same code holds 3 jobs or 60, 29 cards or 300.
## Android back: page → list → home.

const GAP := 10.0
const TAB_H := 68.0
const BTN := 88.0
const E_COLS := 4
const J_COLS := 3
const A_COLS := 4
const CHIP_H := 56.0               # the kind chips over the cards
const PAGER_H := 42.0              # the "2 / 5" line of a paged list
const PAGE_PAD := 24.0
const LINE_H := 31.0               # a line of small print on a page
## How tall an enemy's DRAWING stands, in body heights, when what it carries rises over its head
## (Enemy.body_h is the body alone: what the fight measures). An enemy script can say its own with
## `var codex_tall: float`, its row in EnemyDB "tall". Without either the figure is fitted by its body, and its tile clips
## whatever stands taller, so it never runs over its neighbours.
const ROLE := {&"front": "전열", &"ranged": "원거리", &"special": "특수"}
const ROLE_NOTE := {
	&"front": "진형 앞줄에서 먼저 다가온다",
	&"ranged": "자리를 지키며 멀리서 쏜다",
	&"special": "늦게 움직이고 제 방식으로 덮친다",
}

enum { ENEMY, JOB, AUG }

## One line of a page: {"k": "head" | "text" | "gap" | "kv" | "bar" | "icon", ...} placed at "y".
var _tab: int = ENEMY
var _page: int = -1                    # index into the tab's entries; -1 = the list
var _col := Vector2(32.0, 656.0)
var _head_at := Vector2.ZERO
var _grid_top: float = 0.0
var _kinds: Array[StringName] = []
var _where: Dictionary = {}            # kind -> Vector2i(land, stage) it is met on first
var _seen: Array[bool] = []
var _figs: Array[Enemy] = []           # a preview per kind (null while it is not met, or not read yet)
var _due: Array[int] = []              # those met whose figure is still to come (indices into _kinds)
var _jobs: Array[StringName] = []
var _tiles: Array[Rect2] = []          # the list's tiles (enemy or job tab)
var _tile_name_w: PackedFloat32Array = PackedFloat32Array()
var _tile_fs := PackedInt32Array()     # card tiles: the size their name fits at
var _tile_names := PackedStringArray() # ... and the name itself (cut with … when no size fits)
var _extra: Array[Dictionary] = []     # job tab: the closed tiles after the jobs
var _max: Vector3 = Vector3.ONE        # the roster's highest hp / dmg / speed (the bars' scale)
var _rows: Array[Dictionary] = []      # the open page, laid out
var _sheet: DragSheet = null           # ... on a sheet the finger drags when it is longer than the room for it
var _touch: int = 0                    # the finger that is touching just now
var _stage_r := Rect2()                # the page's picture
var _big: Enemy = null                 # the page's enemy figure
var _legend_at := Vector2.ZERO
var _count_seen: int = 0
var _cards: Array[Dictionary] = []     # every augment card (CodexCards.all())
var _wait: Array[StringName] = []      # the jobs whose cards are still to come
var _shown: Array[int] = []            # the cards the kind chip lets through (indices into _cards)
var _card_n := PackedInt32Array()      # how many cards each kind has
var _filter: int = CodexCards.ALL
var _lpage: Array[int] = [0, 0, 0]     # the list page each tab is on
var _per: int = 1                      # tiles a list page holds
var _first: int = 0                    # the entry the page's first tile shows
var _pages: int = 1
var _pager_at := Vector2.ZERO
var _b_filters: Array[UiKit.Btn] = []
var _b_tabs: Array[UiKit.Btn] = []
var _b_close: UiKit.Btn
var _b_prev: UiKit.Btn
var _b_next: UiKit.Btn
var _b_list: UiKit.Btn


func setup(tab: int = ENEMY) -> void:
	_tab = clampi(tab, ENEMY, AUG)
	for kind: StringName in EnemyDB.DATA:
		var at0 := EnemyDB.first_met(kind)
		if at0 == Vector2i.ZERO or not EnemyDB.exists(kind):
			continue                    # pieces another enemy leaves behind, and what is not built yet
		_kinds.append(kind)
		_where[kind] = at0
	_kinds.sort_custom(func(a: StringName, b: StringName) -> bool:
		return _where[a] < _where[b])     # (land by land, in the order they come)
	for kind in _kinds:
		var d2: Dictionary = EnemyDB.DATA[kind]
		var met := Save.enemy_seen(kind)
		_seen.append(met)
		_count_seen += 1 if met else 0
		var at := _at_first(kind)
		_max = Vector3(maxf(_max.x, at.x), maxf(_max.y, at.y), maxf(_max.z, float(d2.speed)))
		_figs.append(_make_fig(kind, _figs.size()) if met and EnemyDB.known(kind) else null)
		if met and _figs[-1] == null:
			_due.append(_figs.size() - 1)
	_jobs = JobDB.playable()
	for u: Dictionary in JobDB.UPCOMING:
		_extra.append({"name": String(u.name), "rarity": int(u.rarity), "note": "준비 중"})
	var rest := JobDB.JOB_GOAL - _jobs.size() - _extra.size()
	if rest > 0:
		_extra.append({"name": "+%d" % rest, "rarity": -1, "note": "앞으로 추가"})
	_b_tabs.append(add_button(&"tab0", "적 %d/%d" % [_count_seen, _kinds.size()]))
	_b_tabs.append(add_button(&"tab1", "직업 %d/%d" % [_jobs.size(), JobDB.JOB_GOAL]))
	_cards = CodexCards.common()
	_wait = JobDB.playable()
	_b_tabs.append(add_button(&"tab2", "증강"))
	while not _wait.is_empty() and JobDB.known(_wait[0]):
		_add_job()
	_count_cards()
	for b in _b_tabs:
		b.fs = UiKit.T_BODY
	for f in CodexCards.FILTERS.size():
		var fb := add_button(StringName("kind%d" % f), CodexCards.FILTERS[f])
		fb.fs = UiKit.T_CAP + 2
		_b_filters.append(fb)
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	_b_prev = add_button(&"prev", "‹")
	_b_list = add_button(&"list", "목록")
	_b_next = add_button(&"next", "›")
	_sheet = DragSheet.make(self, _draw_words)
	_sync()


## An enemy's preview figure, inside a holder that clips it to the tile (or the page's picture) it
## is shown in. The holder starts hidden; layout() places it.
func _make_fig(kind: StringName, n: int) -> Enemy:
	var fig: Enemy = EnemyDB.make_preview(kind)
	if fig == null:
		return null
	fig.facing = 1
	fig.seed_id = 17 + n * 31
	var hold := Control.new()
	hold.clip_contents = true
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.visible = false
	add_child(hold)
	hold.add_child(fig)
	return fig


## Put a figure in `r` (canvas px): feet `foot` above the bottom edge, as large as `room` px of
## height allow within `lo` .. `hi`.
func _place_fig(fig: Enemy, kind: StringName, r: Rect2, foot: float, room: float, lo: float, hi: float) -> void:
	var own: Variant = fig.get(&"codex_tall")
	var tall := float(own) if (own is float or own is int) else float((EnemyDB.DATA[kind] as Dictionary).get("tall", 1.0))
	var s := clampf(room / (maxf(fig.body_h, 30.0) * maxf(tall, 1.0)), lo, hi)
	var hold := fig.get_parent() as Control
	var inner := r.grow(-3.0)               # inside the tile's rounded corners
	hold.position = inner.position
	hold.size = inner.size
	fig.scale = Vector2(s, s)
	fig.position = Vector2(inner.size.x * 0.5 - 4.0, inner.size.y + 3.0 - foot)


## The entries a page can be opened for.
func _count() -> int:
	match _tab:
		ENEMY: return _kinds.size()
		JOB: return _jobs.size()
	return _shown.size()


## The tiles of the tab's list (the job tab also shows the closed slots after the jobs).
func _list_n() -> int:
	match _tab:
		ENEMY: return _kinds.size()
		JOB: return _jobs.size() + _extra.size()
	return _shown.size()


## Loading a job takes long enough to be seen, and here all of them are wanted: the page opens without them, and they come in one
## after the other (tick). They stand behind the other cards, so nothing that is on the screen moves.
func _add_job() -> void:
	_cards.append_array(CodexCards.of_job(_wait.pop_front()))


func _count_cards() -> void:
	_card_n = CodexCards.counts(_cards)
	if _wait.is_empty():
		_b_tabs[AUG].set_label("증강 %d" % _cards.size())
	_refilter()


## The same for the enemies' figures; the page he looks at first.
func _add_fig() -> void:
	var n := 0
	for i in _due.size():
		if _due[i] >= _first and _due[i] < _first + _per:
			n = i
			break
	var at: int = _due.pop_at(n)
	_figs[at] = _make_fig(_kinds[at], at)


## All of them now (the test tools).
func fill() -> void:
	while not _due.is_empty():
		_add_fig()
	while not _wait.is_empty():
		_add_job()
	_count_cards()
	layout()


func _refilter() -> void:
	_shown.clear()
	for i in _cards.size():
		if _filter == CodexCards.ALL or int(_cards[i].kind) == _filter:
			_shown.append(i)


## What is on screen follows the tab, the open page and the list page (layout() ends with this).
func _sync() -> void:
	var list := _page < 0
	for i in _b_tabs.size():
		_b_tabs[i].look = UiKit.Btn.SOLID if i == _tab else UiKit.Btn.OUTLINE
		_b_tabs[i].shown = list
	for f in _b_filters.size():
		_b_filters[f].look = UiKit.Btn.SOLID if f == _filter else UiKit.Btn.OUTLINE
		_b_filters[f].shown = list and _tab == AUG and _card_n[f] > 0
	_b_close.shown = list
	_b_list.shown = not list
	_b_prev.shown = not list or _pages > 1
	_b_next.shown = _b_prev.shown
	live = not list and _tab == JOB            # the hero idles on a job's page
	for i in _figs.size():
		if _figs[i] != null:
			(_figs[i].get_parent() as Control).visible = list and _tab == ENEMY and i >= _first and i < _first + _per


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	_head_at = Vector2(x, ui.my + 18.0)
	var y := _head_at.y + UiKit.T_TITLE + 22.0
	var third := (w - GAP * 2.0) / 3.0
	for i in _b_tabs.size():
		_b_tabs[i].rect = Rect2(x + (third + GAP) * float(i), y, third, TAB_H)
	_grid_top = y + TAB_H + 20.0
	var grid_bottom := bottom - BTN - 20.0
	if _big != null:                    # the page's figure leaves with its page
		_big.get_parent().queue_free()
		_big = null
	_tiles.clear()
	_tile_name_w.clear()
	_tile_fs.clear()
	_tile_names.clear()
	_pages = 1
	_sheet.visible = _page >= 0
	if _page >= 0:
		_lay_page(x, _head_at.y + UiKit.T_TITLE + 22.0, w, grid_bottom)
	elif _tab == ENEMY:
		_lay_grid(E_COLS, x, w, _grid_top, grid_bottom, 150.0, 196.0)
		for i in _tiles.size():
			var r := _tiles[i]
			_tile_name_w.append(UiKit.tw(String(EnemyDB.DATA[_kinds[_first + i]].name), UiKit.T_CAP, false))
			var fig := _figs[_first + i]
			if fig != null:
				_place_fig(fig, _kinds[_first + i], r, 56.0, r.size.y - 84.0, 0.35, 1.2)
	elif _tab == JOB:
		_legend_at = Vector2(x, _grid_top)
		_lay_grid(J_COLS, x, w, _grid_top + 44.0, grid_bottom, 200.0, 270.0)
	else:
		# the kinds that have a card, as one row of chips
		var live_f: Array[UiKit.Btn] = []
		for f in _b_filters.size():
			if _card_n[f] > 0:
				live_f.append(_b_filters[f])
		var cw := (w - GAP * float(maxi(live_f.size() - 1, 0))) / float(maxi(live_f.size(), 1))
		for i in live_f.size():
			live_f[i].rect = Rect2(x + (cw + GAP) * float(i), _grid_top, cw, CHIP_H)
		_lay_grid(A_COLS, x, w, _grid_top + CHIP_H + 16.0, grid_bottom, 176.0, 210.0)
		for i in _tiles.size():
			var nm := String(_cards[_shown[_first + i]].name)
			var room_w := _tiles[i].size.x - 24.0
			var fs := UiKit.fit(nm, UiKit.T_CAP, room_w, false, 17)
			if UiKit.tw(nm, fs, false) > room_w:
				nm = UiKit.lines_of(nm, fs, room_w, false, 1)[0]
			_tile_fs.append(fs)
			_tile_names.append(nm)
	# the bottom bar: 닫기 alone, or ‹ 닫기 › when the list has more pages; ‹ 목록 › on a page
	var side := 110.0
	_b_prev.rect = Rect2(x, bottom - BTN, side, BTN)
	_b_next.rect = Rect2(x + w - side, bottom - BTN, side, BTN)
	_b_list.rect = Rect2(x + side + GAP, bottom - BTN, w - side * 2.0 - GAP * 2.0, BTN)
	_b_close.rect = _b_list.rect if _pages > 1 else Rect2(x, bottom - BTN, w, BTN)
	_pager_at = Vector2(x + w * 0.5, grid_bottom - PAGER_H + 14.0)
	_sync()


## The tiles of one list page: the tab's entries in `cols` columns between `top` and `bottom`, each
## `lo` .. `hi` tall. When they do not all fit, the list is cut into pages of whole rows (and the
## bottom of the grid gives a line to the page counter).
func _lay_grid(cols: int, x: float, w: float, top: float, bottom: float, lo: float, hi: float) -> void:
	var n := _list_n()
	var room := bottom - top
	var rows := int(ceil(float(n) / float(cols)))
	var fit := maxi(1, int(floor((room + GAP) / (lo + GAP))))
	_per = maxi(n, 1)
	if rows > fit or _books_at(_per) >= Brush.SLOTS:
		room -= PAGER_H
		rows = mini(rows, maxi(1, int(floor((room + GAP) / (lo + GAP)))))
		var full := rows
		while rows > 1 and _books_at(rows * cols) >= Brush.SLOTS:
			rows -= 1
		hi *= float(full) / float(rows)          # (fewer rows than fit: taller ones, not a hole under them)
		_per = rows * cols
		_pages = int(ceil(float(n) / float(_per)))
	_lpage[_tab] = clampi(_lpage[_tab], 0, _pages - 1)
	_first = _lpage[_tab] * _per
	var tw := (w - GAP * float(cols - 1)) / float(cols)
	var th := clampf((room - GAP * float(rows - 1)) / float(maxi(rows, 1)), lo, hi)
	for i in mini(_per, n - _first):
		_tiles.append(Rect2(x + (tw + GAP) * float(i % cols), top + (th + GAP) * float(i / cols), tw, th))


## The books of drawings the fullest list page of `per` cards needs, besides the shared one: every job has its own,
## the other cards have three. More than Brush can hold at once must never stand on one page (a big tablet).
func _books_at(per: int) -> int:
	var most := 0
	if _tab != AUG:
		return 0
	for from in range(0, _shown.size(), per):
		var seen := {}
		for i in range(from, mini(from + per, _shown.size())):
			var jid: StringName = _cards[_shown[i]].job_id
			seen[jid] = 1 if jid != &"" else 3
		var k := 0
		for v: int in seen.values():
			k += v
		most = maxi(most, k)
	return most


# --- a page ------------------------------------------------------------------------------------------------

func _add(kind: String, y: float, data: Dictionary = {}) -> void:
	data["k"] = kind
	data["y"] = y
	_rows.append(data)


## An enemy's health (x) and damage (y) on the stage it first appears on: what the fight really gives it there
## (its land's curves). The table's raw numbers are not what the player meets: the damage scale alone starts elsewhere.
func _at_first(kind: StringName) -> Vector2:
	var at: Vector2i = _where[kind]
	var d: Dictionary = EnemyDB.DATA[kind]
	return Vector2(float(d.hp) * Land.hp_at(at.y, at.x), float(d.dmg) * Land.dmg_at(at.y, at.x))


func _add_lines(y: float, s: String, width: float, col: Color, x_off: float = 0.0) -> float:
	for ln: String in UiKit.lines_of(s, UiKit.T_CAP, width - x_off, false, 3):
		_add("text", y, {"s": ln, "col": col, "x": x_off})
		y += LINE_H
	return y


## 한도: where a card or a job ends, one line each behind a dot.
func _add_limits(y: float, limits: Array[String], width: float, head: String = "한도") -> float:
	if limits.is_empty():
		return y
	y += 8.0
	_add("head", y, {"s": head})
	y += LINE_H + 2.0
	for s: String in limits:
		_add("dot", y, {})
		y = _add_lines(y, s, width, UiKit.TEXT2, 20.0)
	return y


## How a leader takes a stun (Enemy.stun, FIRM_TIME); 큰형님 and 씨름꾼 say it of themselves.
const AS_BOSS := "보스로 나오면 기절이 짧고, 공격 준비는 6초에 한 번만 끊긴다"
const FIRM: Array[StringName] = [&"brute", &"sumo"]


## A heading and what it says, over as many lines as it takes ("" = neither).
func _add_told(y: float, head: String, said: String, width: float) -> float:
	if said == "":
		return y
	_add("head", y, {"s": head})
	y += LINE_H + 2.0
	for ln: String in UiKit.lines_of(said, UiKit.T_BODY, width, false, 0):
		_add("body", y, {"s": ln})
		y += 36.0
	return y + 12.0


func _lay_page(x: float, top: float, w: float, bottom: float) -> void:
	_rows.clear()
	var inner := w - PAGE_PAD * 2.0
	var y := 0.0                        # rows are placed from 0 and then shifted under the picture
	if _tab == ENEMY:
		var kind := _kinds[_page]
		var d: Dictionary = EnemyDB.DATA[kind]
		var role: StringName = d.get("role", &"front")
		_add("name", y, {"s": String(d.name), "chip": "보스" if d.get("boss", false) else String(ROLE.get(role, "전열"))})
		y += UiKit.T_NAME + 12.0
		_add("text", y, {"s": "%s · %s %d부터 · %s" % [Land.label(_where[kind].x), UiKit.ROUND_WORD, _where[kind].y, String(ROLE_NOTE.get(role, ""))], "col": UiKit.GREY, "x": 0.0})
		y += LINE_H + 14.0
		var at := _at_first(kind)
		_add("bar", y, {"label": "체력", "v": at.x, "max": _max.x})
		y += 38.0
		_add("bar", y, {"label": "공격력", "v": at.y, "max": _max.y})
		y += 38.0
		_add("bar", y, {"label": "이동 속도", "v": float(d.speed), "max": _max.z})
		y += 38.0 + 6.0
		y = _add_lines(y, "처음 나올 때의 수치. 스테이지가 오르거나 보스로 나오면 더 강하다", inner, UiKit.GREY)
		y += 16.0
		var how: Dictionary = EnemyDB.HOW.get(kind, {})
		y = _add_told(y, "공격 방식", String(how.get("attack", "")), inner)
		y = _add_told(y, "특징", String(how.get("trait", "")), inner)
		if EnemyDB.BRINGS.has(kind):
			var small: StringName = EnemyDB.BRINGS[kind]              # (they have no page of their own)
			y = _add_told(y, String(EnemyDB.DATA[small].name), " ".join([EnemyDB.HOW[small].attack, EnemyDB.HOW[small].trait]), inner)
		if not kind in FIRM:
			y = _add_lines(y, AS_BOSS, inner, UiKit.GREY)
	elif _tab == AUG:
		var e: Dictionary = _cards[_shown[_page]]
		var rows: Array = e.rows
		_add("name", y, {"s": String(e.name), "fs": UiKit.fit(String(e.name), UiKit.T_NAME, inner, false, UiKit.T_BODY)})
		y += UiKit.T_NAME + 12.0
		y = _add_lines(y, String(e.where), inner, UiKit.GREY) + 14.0
		# what it does, grade by grade (a stat card comes in three, the rest in one)
		for row: Dictionary in rows:
			var chip_w := Rarity.chip_w(int(row.grade), 20) + 14.0
			_add("grade", y, {"g": int(row.grade)})
			for ln: String in row.lines:
				for cut: String in UiKit.lines_of(ln, UiKit.T_BODY, inner - chip_w, false, 2):
					_add("body", y, {"s": cut, "x": chip_w})
					y += 36.0
			y += 8.0
		if String(e.detail) != "":
			y += 8.0
			_add("head", y, {"s": "자세히"})
			y += LINE_H + 2.0
			for cut2: String in UiKit.lines_of(String(e.detail), UiKit.T_CAP, inner, false, 8):
				_add("text", y, {"s": cut2, "col": UiKit.TEXT2, "x": 0.0})
				y += LINE_H
		y = _add_limits(y, e.limits, inner)
		var most: Array = e.get("most", [])
		if not most.is_empty():
			y += 8.0
			_add("head", y, {"s": "여러 장을 모아도 여기까지"})
			y += LINE_H + 2.0
			for ln3: String in most:
				y = _add_lines(y, ln3, inner, UiKit.TEXT2)
	else:
		var jid := _jobs[_page]
		var job := JobDB.proto(jid)
		_add("name", y, {"s": job.name, "rarity": JobDB.rarity(jid)})
		y += UiKit.T_NAME + 12.0
		_add("text", y, {"s": "%s · %s" % [job.title, job.tags], "col": UiKit.GREY, "x": 0.0})
		y += LINE_H
		y = _add_lines(y, job.tagline, inner, UiKit.TEXT2) + 12.0
		# its numbers, as it starts
		var base: Dictionary = Stats.DEFAULT_BASE.duplicate()
		for k: Variant in job.base_stats:
			base[StringName(k)] = float(job.base_stats[k])
		_add("kv", y, {"cells": [
			["체력", "%d" % int(base.get(&"max_hp", 0.0))], ["공격력", "%.1f" % float(base.get(&"atk", 0.0))],
			["공격 속도", "×%.2f" % float(base.get(&"aspd", 1.0))], ["이동 속도", "%d" % int(base.get(&"move", 0.0))],
			["치명타 확률", "%d%%" % int(round(float(base.get(&"crit", 0.0)) * 100.0))], ["피해 감소", "%d%%" % int(round(float(base.get(&"def", 0.0)) * 100.0))],
		]})
		y += 34.0 * 2.0 + 14.0
		_add("head", y, {"s": "능력", "icon": job.skill_icon, "accent": CardArt.accent_of(jid)})
		y += LINE_H + 2.0
		for s: String in job.card_lines():
			y = _add_lines(y, s, inner, UiKit.TEXT2)
		y = _add_limits(y, CardLimits.of("job:%s" % jid), inner)
		y += 14.0
		if job.awaken_name != "":
			_add("head", y, {"s": "각성 · %s" % job.awaken_name, "icon": SkillIcons.awake_of(job.skill_icon), "accent": CardArt.accent_of(jid)})
			y += LINE_H + 2.0
			for s2: String in job.awaken_lines():
				y = _add_lines(y, s2, inner, UiKit.TEXT2)
			y = _add_limits(y, CardLimits.of("awaken:%s" % jid), inner)
			for form: Dictionary in job.awaken_forms():
				y = _add_limits(y, CardLimits.of("awaken:%s:%s" % [jid, form.id]), inner, "%s의 한도" % form.title)
			y += 14.0
		var left: Array[Dictionary] = job.legacies()
		if not left.is_empty():
			_add("head", y, {"s": "부 직업으로 물려주는 것"})
			y += LINE_H + 2.0
			for e: Dictionary in left:
				y = _add_lines(y, "%s: %s" % [String(e.get("name", "")), String(e.get("desc", ""))], inner, UiKit.TEXT2)
	# the picture takes what the words leave; words that are too long for that are dragged up under it
	var room := bottom - top - 14.0
	var words := y + 12.0
	var pic := clampf(room - words, 210.0, 300.0 if _tab == AUG else 400.0)
	if room - words < 210.0 and room - words >= 150.0:
		pic = room - words
	_stage_r = Rect2(x, top, w, pic)
	_sheet.to_top()
	_sheet.lay(Rect2(x, top + pic + 14.0, w, room - pic), words + (24.0 if words > room - pic else 0.0))
	if _tab == ENEMY:
		_big = _make_fig(_kinds[_page], _page)
		if _big != null:
			_place_fig(_big, _kinds[_page], _stage_r, 44.0, pic - 80.0, 1.0, 3.2)
			(_big.get_parent() as Control).visible = true


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	for b in buttons:
		b.born = 0.0


func _open_page(i: int) -> void:
	var from := _page
	_page = i
	layout()
	if i < 0 and from >= 0 and _lpage[_tab] != from / maxi(_per, 1):       # back on the list page that holds what was just read
		_lpage[_tab] = from / maxi(_per, 1)
		layout()
	touch_anim(0.3)


func tick(dt: float) -> void:
	var miss := Brush.missed
	super.tick(dt)
	if not _due.is_empty() and t > 0.05 and Engine.get_process_frames() % 2 == 0 and (_tab == ENEMY or _wait.is_empty()):
		_add_fig()
		if _page < 0 and _tab == ENEMY:
			layout()
		touch_anim(0.05)
	elif not _wait.is_empty() and t > UiKit.DUR_IN + 0.1 and Engine.get_process_frames() % 2 == 0:
		_add_job()
		_count_cards()
		if _page < 0 and _tab != ENEMY:
			layout()
		touch_anim(0.05)
	if miss:
		_sheet.again()
	if _sheet.run(dt):
		touch_anim(0.05)


func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	if _sheet.holds(index) and not pressed:
		_sheet.let_go(pos)
		return
	super.touch(index, pos, pressed)


func drag(index: int, pos: Vector2) -> void:
	if _sheet.drag(index, pos):
		touch_anim(0.05)
	else:
		super.drag(index, pos)


func release_all() -> void:
	super.release_all()
	_sheet.drop()


func tapped(pos: Vector2) -> void:
	if _page >= 0:
		_sheet.grab(_touch, pos)
		return
	for i in _tiles.size():
		if not _tiles[i].has_point(pos):
			continue
		var at := _first + i
		if (_tab == ENEMY and _seen[at]) or (_tab == JOB and at < _jobs.size()) or _tab == AUG:
			Sfx.play(&"ui_tap", 0.6)
			_open_page(at)
		else:
			Sfx.play(&"ui_deny", 0.5)
		return


func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.open_title()
			return
		&"tab0", &"tab1", &"tab2":
			_tab = int(String(id).substr(3))
			layout()
		&"list":
			_open_page(-1)
		&"prev", &"next":
			_step(-1 if id == &"prev" else 1)
		_:
			if String(id).begins_with("kind"):
				_filter = int(String(id).substr(4))
				_refilter()
				_lpage[AUG] = 0
				layout()
	touch_anim(0.25)


## ‹ › : on a page, the next entry that can be opened (an enemy not met yet is stepped over); on a
## list, its next page (round and round).
func _step(dir: int) -> void:
	if _page < 0:
		_lpage[_tab] = posmod(_lpage[_tab] + dir, maxi(_pages, 1))
		layout()
		return
	var n := _count()
	if n <= 0:
		return
	var i := _page
	for _k in n:
		i = posmod(i + dir, n)
		if _tab != ENEMY or _seen[i]:
			break
	_open_page(i)


func key(code: int) -> void:
	if (code == KEY_LEFT or code == KEY_RIGHT) and (_page >= 0 or _pages > 1):
		_step(-1 if code == KEY_LEFT else 1)
		touch_anim(0.25)


func back() -> bool:
	if _page >= 0:
		_open_page(-1)
	else:
		ui.open_title()
	return true


# --- drawing -----------------------------------------------------------------------------------------------

func _draw() -> void:
	wash()
	UiKit.text(self, _head_at.x, _head_at.y, "도감", UiKit.T_TITLE, UiKit.INK, false)
	if _page >= 0:
		_draw_page()
	elif _tab == ENEMY:
		for i in _tiles.size():
			var r := _tiles[i]
			var d: Dictionary = EnemyDB.DATA[_kinds[_first + i]]
			UiKit.tile(self, r, UiKit.SOFT, UiKit.RADIUS_S)
			if _seen[_first + i]:
				UiKit.text(self, r.get_center().x, r.end.y - 34.0, String(d.name), UiKit.T_CAP, UiKit.INK, false, UiKit.C, _tile_name_w[i])
			else:
				UiKit.text(self, r.get_center().x, r.get_center().y - 44.0, "?", 56, UiKit.FAINT, false, UiKit.C)
				UiKit.text(self, r.get_center().x, r.end.y - 34.0, "%s · %d" % [Land.label(_where[_kinds[_first + i]].x), _where[_kinds[_first + i]].y], UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
		_draw_crowns()
	elif _tab == JOB:
		_draw_jobs()
	else:
		_draw_cards()
	if _page < 0 and _pages > 1:
		UiKit.text(self, _pager_at.x, _pager_at.y, "%d / %d" % [_lpage[_tab] + 1, _pages], UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
	draw_buttons()


## Under the last enemies: the crown some of them wear.
func _draw_crowns() -> void:
	if _first + _tiles.size() < _kinds.size() or _tiles.is_empty():
		return
	var y := _tiles[-1].end.y + 34.0
	var room := (_pager_at.y if _pages > 1 else _b_close.rect.position.y) - 20.0 - y
	if room < UiKit.T_BODY + 14.0 + LINE_H * 3.0:
		return
	Brush.put(self, Enemy.A_RANK, 0, 0, Vector2(_col.x + 20.0, y + 13.0), Vector2.RIGHT, 13.0, Pal.ELITE)
	UiKit.text(self, _col.x + 48.0, y, "왕관을 쓴 적", UiKit.T_BODY, UiKit.INK, true)
	y += UiKit.T_BODY + 14.0
	UiKit.text(self, _col.x + 4.0, y, "더 크고 단단하고 세다. 그리고 넷 중 하나를 더 한다.", UiKit.T_CAP, UiKit.TEXT2, false)
	var fs := UiKit.T_CAP                  # one size for the four of them: the one the longest fits at
	for id: StringName in EnemyDB.CROWN:
		fs = UiKit.fit("· " + String(EnemyDB.CROWN[id]), fs, _col.y * 0.5 - 12.0, false, 17)
	for i in EnemyDB.AFFIXES.size():
		UiKit.text(self, _col.x + 4.0 + _col.y * 0.5 * float(i % 2), y + LINE_H * float(1 + i / 2), "· " + String(EnemyDB.CROWN[EnemyDB.AFFIXES[i]]), fs, UiKit.TEXT2, false)


## A card's tile: its picture, its name, and its grade — the grade's frame when it has one grade, three
## small marks when it comes in three.
func _draw_cards() -> void:
	for i in _tiles.size():
		var r := _tiles[i]
		var e: Dictionary = _cards[_shown[_first + i]]
		var rows: Array = e.rows
		var one := rows.size() == 1
		var grade := int(rows[rows.size() - 1].grade)
		UiKit.tile(self, r, Rarity.tint(grade, 0.08) if one else UiKit.SOFT, UiKit.RADIUS_S)
		if one:
			Rarity.frame(self, r, grade, UiKit.LINE + 0.5, UiKit.RADIUS_S)
		var side := minf(r.size.x - 20.0, r.size.y - 78.0)
		CardArt.draw(self, Rect2(r.get_center().x - side * 0.5, r.position.y + 12.0 + (r.size.y - 78.0 - side) * 0.5, side, side), e.card)
		var fs := _tile_fs[i]
		UiKit.text(self, r.get_center().x, r.end.y - 58.0 + float(UiKit.T_CAP - fs) * 0.5, _tile_names[i], fs, UiKit.INK, false, UiKit.C)
		# the grades it comes in
		var gx := r.get_center().x - 9.0 * float(rows.size() - 1)
		for k in rows.size():
			draw_circle(Vector2(gx + 18.0 * float(k), r.end.y - 18.0), 5.0, Rarity.col(int(rows[k].grade)))


func _draw_jobs() -> void:
	# the four grades, in order
	var lx := _legend_at.x
	for g in Rarity.COUNT:
		lx += Rarity.chip_w(g, 20) + 10.0
		Rarity.chip(self, lx - 10.0, _legend_at.y, g, 20, true)
	for i in _tiles.size():
		var r := _tiles[i]
		var at := _first + i
		if at < _jobs.size():
			var jid := _jobs[at]
			var grade := JobDB.rarity(jid)
			UiKit.tile(self, r, Rarity.tint(grade, 0.08), UiKit.RADIUS_S)
			Rarity.frame(self, r, grade, UiKit.LINE + 0.5, UiKit.RADIUS_S)
			if not JobDB.known(jid):
				continue                    # (on its way: see _add_job)
			# the tallest figure (the cook in his hat) is about 126 px at scale 1; the feet stand 100 px above
			# the tile's edge
			CardArt.figure(self, jid, Vector2(r.get_center().x, r.end.y - 100.0), clampf((r.size.y - 108.0) / 126.0, 0.7, 1.35), 0.0)
			UiKit.text(self, r.get_center().x, r.end.y - 72.0, JobDB.name_of(jid), UiKit.T_BODY, UiKit.INK, false, UiKit.C)
			var cw := Rarity.chip_w(grade, 18)
			Rarity.chip(self, r.get_center().x + cw * 0.5, r.end.y - 38.0, grade, 18, true)
			if Save.job_seen(jid):
				UiKit.check(self, Vector2(r.end.x - 24.0, r.position.y + 24.0), 11.0, UiKit.INK)
		else:
			var e: Dictionary = _extra[at - _jobs.size()]
			UiKit.tile(self, r, UiKit.SOFT, UiKit.RADIUS_S)
			var closed := int(e.rarity) >= 0
			UiKit.text(self, r.get_center().x, r.get_center().y - 62.0, "?" if closed else String(e.name), 56 if closed else UiKit.T_NAME, UiKit.FAINT if closed else UiKit.GREY, false, UiKit.C)
			if closed:
				UiKit.text(self, r.get_center().x, r.end.y - 104.0, String(e.name), UiKit.T_BODY, UiKit.TEXT2, false, UiKit.C)
				var cw2 := Rarity.chip_w(int(e.rarity), 18)
				Rarity.chip(self, r.get_center().x + cw2 * 0.5, r.end.y - 70.0, int(e.rarity), 18, true)
			UiKit.text(self, r.get_center().x, r.end.y - 36.0, String(e.note), UiKit.T_CAP, UiKit.GREY, false, UiKit.C)


func _draw_page() -> void:
	var grade := Rarity.COMMON
	var card: Dictionary = {}
	if _tab == JOB:
		grade = JobDB.rarity(_jobs[_page])
	elif _tab == AUG:
		card = _cards[_shown[_page]]
		var crow: Array = card.rows
		grade = int(crow[crow.size() - 1].grade)
	var framed := _tab == JOB or (_tab == AUG and (card.rows as Array).size() == 1)
	UiKit.tile(self, _stage_r, Rarity.tint(grade, 0.08) if framed else UiKit.SOFT, UiKit.RADIUS)
	if _tab == AUG:
		if framed:
			Rarity.frame(self, _stage_r, grade, UiKit.LINE + 0.5, UiKit.RADIUS)
		var cs := minf(_stage_r.size.y - 36.0, 240.0)
		CardArt.draw(self, Rect2(_stage_r.get_center() - Vector2(cs, cs) * 0.5, Vector2(cs, cs)), card.card)
	if _tab == JOB:
		Rarity.frame(self, _stage_r, grade, UiKit.LINE + 0.5, UiKit.RADIUS)
		var jid := _jobs[_page]
		# awakened, with what it wears on its head, a figure is about 140 px at scale 1
		var s := clampf((_stage_r.size.y - 84.0) / 140.0, 0.8, 2.4)
		var feet := Vector2(_stage_r.get_center().x, _stage_r.end.y - 72.0)
		var job := JobDB.proto(jid)
		if job != null and job.awaken_name != "":
			# as he starts, and as he is once awakened
			var dx := minf(_stage_r.size.x * 0.24, 170.0)
			CardArt.figure(self, jid, feet - Vector2(dx, 0.0), s, t)
			CardArt.figure(self, jid, feet + Vector2(dx, 0.0), s, t + 0.4, true)
			UiKit.text(self, feet.x - dx, _stage_r.end.y - 32.0, "기본", UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
			UiKit.text(self, feet.x + dx, _stage_r.end.y - 32.0, "각성", UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
		else:
			CardArt.figure(self, jid, feet, s, t)
	_sheet.draw_bar(self)


## The words of the open page, on their sheet.
func _draw_words(ci: CanvasItem) -> void:
	if _page < 0:
		return
	var x := PAGE_PAD
	var right := _col.y - PAGE_PAD
	for row in _rows:
		var y := float(row.y) + 12.0
		match String(row.k):
			"name":
				var s2 := String(row.s)
				var nfs := int(row.get("fs", UiKit.T_NAME))
				UiKit.text(ci, x, y, s2, nfs, UiKit.INK, false)
				var nx := x + UiKit.tw(s2, nfs, false) + 14.0
				if row.has("rarity"):
					Rarity.chip(ci, nx, y + 6.0, int(row.rarity), 22)
				elif row.has("chip"):
					var cs := String(row.chip)
					var cw := UiKit.tw(cs, 22, false) + 24.0
					Ink.rrect(ci, Rect2(nx, y + 6.0, cw, 34.0), 17.0, UiKit.FAINT)
					UiKit.text(ci, nx + cw * 0.5, y + 11.0, cs, 22, UiKit.TEXT2, false, UiKit.C)
			"text":
				UiKit.text(ci, x + float(row.x), y, String(row.s), UiKit.T_CAP, row.col, false)
			"dot":
				Ink.disc(ci, Vector2(x + 6.0, y + float(UiKit.T_CAP) * 0.62), 3.5, UiKit.INK)
			"body":
				UiKit.text(ci, x + float(row.get("x", 0.0)), y, String(row.s), UiKit.T_BODY, UiKit.INK, false)
			"grade":
				Rarity.chip(ci, x, y + 3.0, int(row.g), 20)
			"head":
				UiKit.text(ci, x, y, String(row.s), UiKit.T_CAP, UiKit.INK, true)
				if row.has("icon") and StringName(row.icon) != &"":
					SkillIcons.draw(ci, StringName(row.icon), Rect2(right - 44.0, y - 12.0, 44.0, 44.0), row.accent)
			"bar":
				UiKit.text(ci, x, y + 2.0, String(row.label), UiKit.T_CAP, UiKit.GREY, false)
				var bx := x + 130.0
				var bw := right - bx - 76.0
				UiKit.mark(ci, Rect2(bx, y + 8.0, bw, 12.0), UiKit.FAINT)
				UiKit.mark(ci, Rect2(bx, y + 8.0, maxf(12.0, bw * clampf(float(row.v) / maxf(float(row.max), 1.0), 0.0, 1.0)), 12.0), UiKit.INK)
				UiKit.text(ci, right, y + 2.0, str(int(round(float(row.v)))), UiKit.T_CAP, UiKit.INK, false, UiKit.R)
			"kv":
				var cells: Array = row.cells
				var cw2 := (right - x) / 3.0
				for i in cells.size():
					var cx := x + cw2 * float(i % 3)
					var cy := y + 34.0 * float(i / 3)
					var cr := cx + cw2 - (0.0 if i % 3 == 2 else 22.0)
					UiKit.text(ci, cx, cy, String(cells[i][0]), UiKit.T_CAP, UiKit.GREY, false)
					UiKit.text(ci, cr, cy, String(cells[i][1]), UiKit.T_CAP, UiKit.INK, false, UiKit.R)
