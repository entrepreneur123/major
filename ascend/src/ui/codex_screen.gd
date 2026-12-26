extends UiScreen
## 도감: the enemies the player has met and the jobs of the game, opened from the home screen.
##
##     도감
##     [ 적 9/14 ][ 직업 3/60 ]
##     ╭────╮╭────╮╭────╮╭────╮      a tile per enemy, in the order they first appear: the game's own
##     │ fig ││ fig ││ ?  ││ ?  │      figure and its name — or "?" and the round it is first met in
##     ╰────╯╰────╯╰────╯╰────╯      (an enemy enters the codex when it is met: Save.meet_enemy)
##     (            닫기            )
##
## A tile opens the PAGE of that entry (the list makes way for it; ‹ › step through the entries):
##   an enemy   its figure large, where it stands in a formation, the round it appears from, its
##              health / damage / speed against the rest of the roster, and how to deal with it
##   a job      the hero in that job (idling), its grade, numbers, what its attacks / trait / skill
##              do, what its awakening changes, and what it hands down as a second job
##
## The job tab also says how far the roster is: the jobs that exist, then the next one in line as a
## closed tile, then how many are still to come (JobDB.JOB_GOAL).
## Android back: page → list → home.

const GAP := 10.0
const TAB_H := 68.0
const BTN := 88.0
const E_COLS := 4
const J_COLS := 3
const PAGE_PAD := 24.0
const LINE_H := 31.0               # a line of small print on a page
const ROLE := {&"front": "전열", &"ranged": "원거리", &"special": "특수"}
const ROLE_NOTE := {
	&"front": "진형 앞줄에서 먼저 다가온다",
	&"ranged": "자리를 지키며 멀리서 쏜다",
	&"special": "늦게 움직이고 제 방식으로 덮친다",
}

enum { ENEMY, JOB }

## One line of a page: {"k": "head" | "text" | "gap" | "kv" | "bar" | "icon", ...} placed at "y".
var _tab: int = ENEMY
var _page: int = -1                    # index into the tab's entries; -1 = the list
var _col := Vector2(32.0, 656.0)
var _head_at := Vector2.ZERO
var _grid_top: float = 0.0
var _kinds: Array[StringName] = []
var _seen: Array[bool] = []
var _figs: Array[Enemy] = []           # a preview per kind (null while it is not met)
var _jobs: Array[StringName] = []
var _tiles: Array[Rect2] = []          # the list's tiles (enemy or job tab)
var _tile_name_w: PackedFloat32Array = PackedFloat32Array()
var _extra: Array[Dictionary] = []     # job tab: the closed tiles after the jobs
var _max: Vector3 = Vector3.ONE        # the roster's highest hp / dmg / speed (the bars' scale)
var _rows: Array[Dictionary] = []      # the open page, laid out
var _stage_r := Rect2()                # the page's picture
var _big: Enemy = null                 # the page's enemy figure
var _legend_at := Vector2.ZERO
var _count_seen: int = 0
var _b_tabs: Array[UiKit.Btn] = []
var _b_close: UiKit.Btn
var _b_prev: UiKit.Btn
var _b_next: UiKit.Btn
var _b_list: UiKit.Btn


func setup(tab: int = ENEMY) -> void:
	_tab = clampi(tab, ENEMY, JOB)
	for kind: StringName in EnemyDB.DATA:
		var d: Dictionary = EnemyDB.DATA[kind]
		if int(d.get("min_stage", 99)) >= 99 or not EnemyDB.exists(kind):
			continue                    # pieces another enemy leaves behind, and what is not built yet
		_kinds.append(kind)
	_kinds.sort_custom(func(a: StringName, b: StringName) -> bool:
		return int(EnemyDB.DATA[a].min_stage) < int(EnemyDB.DATA[b].min_stage))
	for kind in _kinds:
		var d2: Dictionary = EnemyDB.DATA[kind]
		var met := Save.enemy_seen(kind)
		_seen.append(met)
		_count_seen += 1 if met else 0
		var at := _at_first(d2)
		_max = Vector3(maxf(_max.x, at.x), maxf(_max.y, at.y), maxf(_max.z, float(d2.speed)))
		var fig: Enemy = EnemyDB.make_preview(kind) if met else null
		if fig != null:
			fig.facing = 1
			fig.seed_id = 17 + _figs.size() * 31
			fig.visible = false
			add_child(fig)
		_figs.append(fig)
	_jobs = JobDB.playable()
	for u: Dictionary in JobDB.UPCOMING:
		_extra.append({"name": String(u.name), "rarity": int(u.rarity), "note": "준비 중"})
	var rest := JobDB.JOB_GOAL - _jobs.size() - _extra.size()
	if rest > 0:
		_extra.append({"name": "+%d" % rest, "rarity": -1, "note": "앞으로 추가"})
	_b_tabs.append(add_button(&"tab0", "적 %d/%d" % [_count_seen, _kinds.size()]))
	_b_tabs.append(add_button(&"tab1", "직업 %d/%d" % [_jobs.size(), JobDB.JOB_GOAL]))
	for b in _b_tabs:
		b.fs = UiKit.T_BODY + 2
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	_b_prev = add_button(&"prev", "‹")
	_b_list = add_button(&"list", "목록")
	_b_next = add_button(&"next", "›")
	_sync()


func _count() -> int:
	return _kinds.size() if _tab == ENEMY else _jobs.size()


func _sync() -> void:
	for i in _b_tabs.size():
		_b_tabs[i].look = UiKit.Btn.SOLID if i == _tab else UiKit.Btn.OUTLINE
		_b_tabs[i].shown = _page < 0
	_b_close.shown = _page < 0
	for b: UiKit.Btn in [_b_prev, _b_list, _b_next]:
		b.shown = _page >= 0
	live = _page >= 0 and _tab == JOB          # the hero idles on a job's page
	for i in _figs.size():
		if _figs[i] != null:
			_figs[i].visible = _page < 0 and _tab == ENEMY


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	_head_at = Vector2(x, ui.my + 18.0)
	var y := _head_at.y + UiKit.T_TITLE + 22.0
	var half := (w - GAP) * 0.5
	_b_tabs[0].rect = Rect2(x, y, half, TAB_H)
	_b_tabs[1].rect = Rect2(x + half + GAP, y, half, TAB_H)
	_grid_top = y + TAB_H + 20.0
	_b_close.rect = Rect2(x, bottom - BTN, w, BTN)
	_b_prev.rect = Rect2(x, bottom - BTN, 110.0, BTN)
	_b_next.rect = Rect2(x + w - 110.0, bottom - BTN, 110.0, BTN)
	_b_list.rect = Rect2(x + 110.0 + GAP, bottom - BTN, w - 220.0 - GAP * 2.0, BTN)
	var room := bottom - BTN - 20.0 - _grid_top
	if _big != null:                    # the page's figure leaves with its page
		_big.queue_free()
		_big = null
	_tiles.clear()
	_tile_name_w.clear()
	if _page >= 0:
		_lay_page(x, _head_at.y + UiKit.T_TITLE + 22.0, w, bottom - BTN - 20.0)
	elif _tab == ENEMY:
		var rows := int(ceil(float(_kinds.size()) / float(E_COLS)))
		var tw := (w - GAP * (E_COLS - 1)) / float(E_COLS)
		var th := clampf((room - GAP * (rows - 1)) / float(maxi(rows, 1)), 120.0, 196.0)
		for i in _kinds.size():
			var r := Rect2(x + (tw + GAP) * float(i % E_COLS), _grid_top + (th + GAP) * float(i / E_COLS), tw, th)
			_tiles.append(r)
			_tile_name_w.append(UiKit.tw(String(EnemyDB.DATA[_kinds[i]].name), UiKit.T_CAP, false))
			var fig := _figs[i]
			if fig != null:
				var body := maxf(fig.body_h, 30.0)
				var s := clampf((th - 84.0) / body, 0.6, 1.2)
				fig.scale = Vector2(s, s)
				fig.position = Vector2(r.get_center().x - 4.0, r.end.y - 56.0)
	else:
		_legend_at = Vector2(x, _grid_top)
		var top := _grid_top + 44.0
		var n := _jobs.size() + _extra.size()
		var rows2 := int(ceil(float(n) / float(J_COLS)))
		var tw2 := (w - GAP * (J_COLS - 1)) / float(J_COLS)
		var th2 := clampf((bottom - BTN - 20.0 - top - GAP * (rows2 - 1)) / float(maxi(rows2, 1)), 190.0, 270.0)
		for i in n:
			_tiles.append(Rect2(x + (tw2 + GAP) * float(i % J_COLS), top + (th2 + GAP) * float(i / J_COLS), tw2, th2))


# --- a page ------------------------------------------------------------------------------------------------

func _add(kind: String, y: float, data: Dictionary = {}) -> void:
	data["k"] = kind
	data["y"] = y
	_rows.append(data)


## An enemy's health (x) and damage (y) on the round it first appears, in 기본: what the fight really
## gives it there (EnemyDB's per-round scale), with the mode's dials taken back out. The table's raw
## numbers are not what the player meets: the damage scale alone starts above 1.
static func _at_first(d: Dictionary) -> Vector2:
	var st := int(d.min_stage)
	return Vector2(
		float(d.hp) * EnemyDB.hp_scale(st) / maxf(Tune.hp, 0.001),
		float(d.dmg) * EnemyDB.dmg_scale(st) / maxf(Tune.dmg, 0.001))


func _add_lines(y: float, s: String, width: float, col: Color, x_off: float = 0.0) -> float:
	for ln: String in UiKit.lines_of(s, UiKit.T_CAP, width - x_off, false, 3):
		_add("text", y, {"s": ln, "col": col, "x": x_off})
		y += LINE_H
	return y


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
		_add("text", y, {"s": "%s %d부터 등장 · %s" % [UiKit.ROUND_WORD, int(d.min_stage), String(ROLE_NOTE.get(role, ""))], "col": UiKit.GREY, "x": 0.0})
		y += LINE_H + 14.0
		var at := _at_first(d)
		_add("bar", y, {"label": "체력", "v": at.x, "max": _max.x})
		y += 38.0
		_add("bar", y, {"label": "공격력", "v": at.y, "max": _max.y})
		y += 38.0
		_add("bar", y, {"label": "이동 속도", "v": float(d.speed), "max": _max.z})
		y += 38.0 + 6.0
		y = _add_lines(y, "기본 모드, 처음 등장하는 라운드의 수치 · 라운드가 오를수록 오른다", inner, UiKit.GREY)
		y += 16.0
		_add("head", y, {"s": "상대하는 법"})
		y += LINE_H + 2.0
		for ln: String in UiKit.lines_of(String(d.get("hint", "")), UiKit.T_BODY, inner, false, 3):
			_add("body", y, {"s": ln})
			y += 36.0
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
		y += 14.0
		if job.awaken_name != "":
			_add("head", y, {"s": "각성 · %s" % job.awaken_name, "icon": SkillIcons.awake_of(job.skill_icon), "accent": CardArt.accent_of(jid)})
			y += LINE_H + 2.0
			for s2: String in job.awaken_lines():
				y = _add_lines(y, s2, inner, UiKit.TEXT2)
			y += 14.0
		var left: Array[Dictionary] = job.legacies()
		if not left.is_empty():
			_add("head", y, {"s": "부 직업으로 물려주는 것"})
			y += LINE_H + 2.0
			for e: Dictionary in left:
				y = _add_lines(y, "%s: %s" % [String(e.get("name", "")), String(e.get("desc", ""))], inner, UiKit.TEXT2)
	# the picture takes what the words leave (and the words lose their last blocks on a short screen)
	var words := y
	var pic := clampf(bottom - top - words - 26.0, 150.0, 400.0)
	while not _rows.is_empty() and top + pic + 26.0 + float(_rows[_rows.size() - 1].y) + LINE_H > bottom:
		_rows.pop_back()
	_stage_r = Rect2(x, top, w, pic)
	for row in _rows:
		row.y = float(row.y) + top + pic + 26.0
	if _tab == ENEMY:
		_big = EnemyDB.make_preview(_kinds[_page])
		if _big != null:
			var body := maxf(_big.body_h, 30.0)
			var s3 := clampf((pic - 80.0) / body, 1.0, 3.2)
			_big.facing = 1
			_big.seed_id = 17 + _page * 31
			_big.scale = Vector2(s3, s3)
			_big.position = Vector2(_stage_r.get_center().x - 8.0, _stage_r.end.y - 44.0)
			add_child(_big)


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	for b in buttons:
		b.born = 0.0


func _open_page(i: int) -> void:
	_page = i
	_sync()
	layout()
	touch_anim(0.3)


func tapped(pos: Vector2) -> void:
	if _page >= 0:
		return
	for i in _tiles.size():
		if not _tiles[i].has_point(pos):
			continue
		if (_tab == ENEMY and _seen[i]) or (_tab == JOB and i < _jobs.size()):
			Sfx.play(&"ui_tap", 0.6)
			_open_page(i)
		else:
			Sfx.play(&"ui_deny", 0.5)
		return


func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.open_title()
			return
		&"tab0", &"tab1":
			_tab = ENEMY if id == &"tab0" else JOB
			_sync()
			layout()
		&"list":
			_open_page(-1)
		&"prev", &"next":
			_step(-1 if id == &"prev" else 1)
	touch_anim(0.25)


## The next entry that can be opened (an enemy not met yet is stepped over).
func _step(dir: int) -> void:
	var n := _count()
	var i := _page
	for _k in n:
		i = posmod(i + dir, n)
		if _tab == JOB or _seen[i]:
			break
	_open_page(i)


func key(code: int) -> void:
	if _page >= 0 and (code == KEY_LEFT or code == KEY_RIGHT):
		_step(-1 if code == KEY_LEFT else 1)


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
			var d: Dictionary = EnemyDB.DATA[_kinds[i]]
			Ink.rrect(self, r, UiKit.RADIUS_S, UiKit.SOFT)
			if _seen[i]:
				UiKit.text(self, r.get_center().x, r.end.y - 34.0, String(d.name), UiKit.T_CAP, UiKit.INK, false, UiKit.C, _tile_name_w[i])
			else:
				UiKit.text(self, r.get_center().x, r.get_center().y - 44.0, "?", 56, UiKit.FAINT, false, UiKit.C)
				UiKit.text(self, r.get_center().x, r.end.y - 34.0, "%s %d" % [UiKit.ROUND_WORD, int(d.min_stage)], UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
	else:
		_draw_jobs()
	draw_buttons()


func _draw_jobs() -> void:
	# the four grades, in order
	var lx := _legend_at.x
	for g in Rarity.COUNT:
		lx += Rarity.chip_w(g, 20) + 10.0
		Rarity.chip(self, lx - 10.0, _legend_at.y, g, 20, true)
	for i in _tiles.size():
		var r := _tiles[i]
		if i < _jobs.size():
			var jid := _jobs[i]
			var grade := JobDB.rarity(jid)
			Ink.rrect(self, r, UiKit.RADIUS_S, Rarity.tint(grade, 0.08))
			Rarity.frame(self, r, grade, UiKit.LINE + 0.5, UiKit.RADIUS_S)
			CardArt.figure(self, jid, Vector2(r.get_center().x, r.end.y - 106.0), clampf((r.size.y - 160.0) / 78.0, 0.85, 1.35), 0.0)
			UiKit.text(self, r.get_center().x, r.end.y - 72.0, JobDB.name_of(jid), UiKit.T_BODY, UiKit.INK, false, UiKit.C)
			var cw := Rarity.chip_w(grade, 18)
			Rarity.chip(self, r.get_center().x + cw * 0.5, r.end.y - 38.0, grade, 18, true)
			if Save.job_seen(jid):
				UiKit.check(self, Vector2(r.end.x - 24.0, r.position.y + 24.0), 11.0, UiKit.INK)
		else:
			var e: Dictionary = _extra[i - _jobs.size()]
			Ink.rrect(self, r, UiKit.RADIUS_S, UiKit.SOFT)
			var closed := int(e.rarity) >= 0
			UiKit.text(self, r.get_center().x, r.get_center().y - 62.0, "?" if closed else String(e.name), 56 if closed else UiKit.T_NAME, UiKit.FAINT if closed else UiKit.GREY, false, UiKit.C)
			if closed:
				UiKit.text(self, r.get_center().x, r.end.y - 104.0, String(e.name), UiKit.T_BODY, UiKit.TEXT2, false, UiKit.C)
				var cw2 := Rarity.chip_w(int(e.rarity), 18)
				Rarity.chip(self, r.get_center().x + cw2 * 0.5, r.end.y - 70.0, int(e.rarity), 18, true)
			UiKit.text(self, r.get_center().x, r.end.y - 36.0, String(e.note), UiKit.T_CAP, UiKit.GREY, false, UiKit.C)


func _draw_page() -> void:
	var x := _col.x + PAGE_PAD
	var right := _col.x + _col.y - PAGE_PAD
	var grade := JobDB.rarity(_jobs[_page]) if _tab == JOB else Rarity.COMMON
	Ink.rrect(self, _stage_r, UiKit.RADIUS, UiKit.SOFT if _tab == ENEMY else Rarity.tint(grade, 0.08))
	if _tab == JOB:
		Rarity.frame(self, _stage_r, grade, UiKit.LINE + 0.5, UiKit.RADIUS)
		var jid := _jobs[_page]
		var s := clampf((_stage_r.size.y - 130.0) / 78.0, 1.1, 2.4)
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
	for row in _rows:
		var y := float(row.y)
		match String(row.k):
			"name":
				var s2 := String(row.s)
				UiKit.text(self, x, y, s2, UiKit.T_NAME, UiKit.INK, false)
				var nx := x + UiKit.tw(s2, UiKit.T_NAME, false) + 14.0
				if row.has("rarity"):
					Rarity.chip(self, nx, y + 6.0, int(row.rarity), 22)
				else:
					var cs := String(row.chip)
					var cw := UiKit.tw(cs, 22, false) + 24.0
					Ink.rrect(self, Rect2(nx, y + 6.0, cw, 34.0), 17.0, UiKit.FAINT)
					UiKit.text(self, nx + cw * 0.5, y + 11.0, cs, 22, UiKit.TEXT2, false, UiKit.C)
			"text":
				UiKit.text(self, x + float(row.x), y, String(row.s), UiKit.T_CAP, row.col, false)
			"body":
				UiKit.text(self, x, y, String(row.s), UiKit.T_BODY, UiKit.INK, false)
			"head":
				UiKit.text(self, x, y, String(row.s), UiKit.T_CAP, UiKit.INK, true)
				if row.has("icon") and StringName(row.icon) != &"":
					SkillIcons.draw(self, StringName(row.icon), Rect2(right - 44.0, y - 12.0, 44.0, 44.0), Pal.DARK, row.accent)
			"bar":
				UiKit.text(self, x, y + 2.0, String(row.label), UiKit.T_CAP, UiKit.GREY, false)
				var bx := x + 130.0
				var bw := right - bx - 76.0
				Ink.rrect(self, Rect2(bx, y + 8.0, bw, 12.0), 6.0, UiKit.FAINT)
				Ink.rrect(self, Rect2(bx, y + 8.0, maxf(12.0, bw * clampf(float(row.v) / maxf(float(row.max), 1.0), 0.0, 1.0)), 12.0), 6.0, UiKit.INK)
				UiKit.text(self, right, y + 2.0, str(int(round(float(row.v)))), UiKit.T_CAP, UiKit.INK, false, UiKit.R)
			"kv":
				var cells: Array = row.cells
				var cw2 := (right - x) / 3.0
				for i in cells.size():
					var cx := x + cw2 * float(i % 3)
					var cy := y + 34.0 * float(i / 3)
					var cr := cx + cw2 - (0.0 if i % 3 == 2 else 22.0)
					UiKit.text(self, cx, cy, String(cells[i][0]), UiKit.T_CAP, UiKit.GREY, false)
					UiKit.text(self, cr, cy, String(cells[i][1]), UiKit.T_CAP, UiKit.INK, false, UiKit.R)
