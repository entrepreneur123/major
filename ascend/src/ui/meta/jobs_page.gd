extends UiScreen
## 직업: the characters. Who can be played, how one gets the others, and the one that goes into the next run (Chars).
##
##     직업                      7 / 18      ● 1,240  ◆ 85
##     ╭──────╮╭──────╮╭──────╮      a tile per job in the grade's colour, as in the codex: his figure and his name. One that is his
##     │ fig  ││ fig  ││ fig  │      says how far he got with it, one that is not says what gives it: the quest and how far it is,
##     │ 기사  ││ 타자  ││ 궁수  │      or the price of the shop. A quest that is done has 받기 on it. The list is dragged.
##     ╰──────╯╰──────╯╰──────╯
##     (            닫기            )
##
## A tile opens the PAGE of the job: the hero himself, who stands, strikes his combo and casts his skill in turn; what he is good
## and bad at and everything he can do, in numbers; how far he was got in each land. Under it the ONE thing that can be done with
## him: 이 직업으로 하기 (he is taken, and the home page comes back with him on it) / 받기 / buy him / to the shop.
##
## args: {"id"} opens that job's page at once, {"take": true} takes him if his quest is done (from the page of the quests).
## Android back: page → list → where one came from. A page that was opened by its {"id"} leads back at once, unless {"list": true} says
## that he had come to it from the list.

const GAP := 10.0
const COLS := 3
const BTN := 88.0
const TILE_H := 312.0
const PAGE_PAD := 24.0
const LINE_H := 31.0
const PARTY := 0.7                 # s a new character is greeted
const SHOP := &"shop"
const LEAN := {&"fisher": -30.0, &"medic": -12.0, &"cook": -8.0}      # on his tile: what he holds out needs room in front of him
const LIFT := {&"chain": 12.0}           # on his tile: his ball hangs lower than his feet, and his name stands under it
const SMALLER := {&"fisher": 0.8}        # on the stage: his rod reaches far over his head when he swings it back

## Everything a job can do, in words and numbers: laid out and drawn by the same hand as in the codex (Job.facts).
const FACTS := "res://src/ui/job_facts.gd"
## Two of them ask for an enemy before they give their skill's move away: the move itself.
const SKILL_OF := {&"hacker": &"_act_quit", &"magic": &"_act_hat"}

enum { HIS, WON, QUEST, SHOP_ONLY }


## The live figure's own layer: only it is drawn again every frame.
class Stage extends Control:
	var page: UiScreen

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = Ink.mat()

	func _draw() -> void:
		page.call(&"_paint_stage", self)


var _ids: Array[StringName] = []
var _page := -1                        # index into _ids; -1 = the list
var _col := Vector2(32.0, 656.0)
var _head_at := Vector2.ZERO
var _list: DragSheet
var _sheet: DragSheet
var _touch := 0
var _take := false                     # he was called to be taken: as soon as the page is there
var _alone := false                    # the page was opened by itself, not from the list
var _tile_w := 0.0
var _said: Array[PackedStringArray] = []   # by job: its quest, broken into lines as wide as a tile
var _rows: Array[Dictionary] = []      # the open page's words, laid out
var _stage: Stage
var _stage_r := Rect2()
var _need_y := 0.0                     # the quest's lines over the big button
var _need_h := 0.0
var _b_close: UiKit.Btn
var _b_list: UiKit.Btn
var _b_prev: UiKit.Btn
var _b_next: UiKit.Btn
var _b_act: UiKit.Btn

# the figure
var _hero: Job
var _pose := Rig.new_pose()
var _from := Rig.new_pose()            # where the last move left him: he comes out of it over BLEND
var _j := Rig.Joints.new()
var _moves: Array[Dictionary] = []     # {"clip" | "pose_fn", "dur", "say", "rest" = how long he stands before it}
var _move := 0
var _move_t := 0.0
var _clock := 0.0
var _party_t := 9.0                    # seconds since he was won

const BLEND := 0.14
const REST := 1.1


func setup(args: Dictionary = {}) -> void:
	for grade in Rarity.COUNT:
		_ids.append_array(JobDB.playable().filter(func(id: StringName) -> bool: return JobDB.rarity(id) == grade))
	_list = DragSheet.make(self, _draw_list)
	_stage = Stage.new()
	_stage.page = self
	add_child(_stage)
	_sheet = DragSheet.make(self, _draw_words)
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	_b_prev = add_button(&"prev", "‹")
	_b_list = add_button(&"list", "목록")
	_b_next = add_button(&"next", "›")
	_b_act = add_button(&"act", "", UiKit.Btn.SOLID)
	var id := StringName(String(args.get("id", "")))
	if id in _ids:
		_page = _ids.find(id)
		_meet()
		_take = bool(args.get("take", false))
		_alone = not bool(args.get("list", false))


func place() -> Dictionary:
	return {"id": _ids[_page], "list": not _alone} if _page >= 0 else {}


static func state(id: StringName) -> int:
	if Chars.open(id):
		return HIS
	if Chars.waiting(id):
		return WON
	return QUEST if Chars.has_quest(id) else SHOP_ONLY


# --- where everything is --------------------------------------------------------------------------------------

func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	_head_at = Vector2(x, ui.my + 18.0)
	var top := _head_at.y + UiKit.T_TITLE + 22.0
	var list := _page < 0
	_b_close.rect = Rect2(x, bottom - BTN, w, BTN)
	var side := 110.0
	_b_prev.rect = Rect2(x, bottom - BTN, side, BTN)
	_b_next.rect = Rect2(x + w - side, bottom - BTN, side, BTN)
	_b_list.rect = Rect2(x + side + GAP, bottom - BTN, w - side * 2.0 - GAP * 2.0, BTN)
	_b_close.shown = list
	for b: UiKit.Btn in [_b_prev, _b_list, _b_next, _b_act]:
		b.shown = not list
	_list.visible = list
	_sheet.visible = not list
	_stage.visible = not list
	stirs = not list
	_tile_w = (w - GAP * float(COLS - 1)) / float(COLS)
	_said.clear()
	for id in _ids:
		_said.append(UiKit.lines_of(Chars.quest_text(id), UiKit.T_CAP, _tile_w - 20.0, false, 2))
	var n := ceili(float(_ids.size()) / float(COLS))
	_list.lay(Rect2(x, top, w, bottom - BTN - 20.0 - top), float(n) * (TILE_H + GAP) - GAP)
	if not list:
		_lay_page(x, top, w, bottom - BTN - 14.0)


func _lay_page(x: float, top: float, w: float, bottom: float) -> void:
	var id := _ids[_page]
	var st := state(id)
	_b_act.rect = Rect2(x, bottom - UiKit.BTN_H, w, UiKit.BTN_H)
	_b_act.enabled = true
	_b_act.accent = UiKit.INK
	match st:
		HIS:
			var on := id == Chars.chosen()
			_b_act.set_label("이 직업으로 하는 중" if on else "이 직업으로 하기")
			_b_act.enabled = not on
		WON:
			_b_act.set_label("받기")
			_b_act.accent = UiKit.DONE
		QUEST:
			_b_act.set_label("%s으로 바로 사기" % Chars.price_word(id))
		SHOP_ONLY:
			_b_act.set_label("상점으로 · %s" % Chars.price_word(id))
	_need_h = 78.0 if st == QUEST or st == WON else 0.0
	_need_y = _b_act.rect.position.y - _need_h
	var words := _write(id, w - PAGE_PAD * 2.0) + 12.0
	var room := (_need_y if _need_h > 0.0 else _b_act.rect.position.y) - 14.0 - top
	var pic := clampf(room - 14.0 - words, minf(340.0, room * 0.45), 440.0)
	_stage_r = Rect2(x, top, w, pic)
	_stage.position = _stage_r.position + Vector2(3.0, 3.0)
	_stage.size = _stage_r.size - Vector2(6.0, 6.0)
	var sheet_h := room - pic - 14.0
	_sheet.lay(Rect2(x, top + pic + 14.0, w, sheet_h), words + (24.0 if words > sheet_h else 0.0))


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	for b in buttons:
		b.born = 0.0
	if _take and state(_ids[_page]) == WON:
		_act()


# --- the words of a page -------------------------------------------------------------------------------------------

func _add(kind: String, y: float, data: Dictionary = {}) -> void:
	data["k"] = kind
	data["y"] = y
	_rows.append(data)


func _lines(y: float, s: String, width: float, col: Color, x_off: float = 0.0) -> float:
	for ln: String in UiKit.lines_of(s, UiKit.T_CAP, width - x_off, false, 0):
		_add("text", y, {"s": ln, "col": col, "x": x_off})
		y += LINE_H
	return y


func _head(y: float, s: String, icon: StringName = &"", accent: Color = UiKit.INK) -> float:
	_add("head", y, {"s": s, "icon": icon, "accent": accent})
	return y + LINE_H + 4.0


## Everything about `id`; returns how tall it is.
func _write(id: StringName, inner: float) -> float:
	_rows.clear()
	var job := JobDB.proto(id)
	var y := 0.0
	_add("name", y, {"s": job.name, "rarity": JobDB.rarity(id)})
	y += UiKit.T_NAME + 12.0
	y = _lines(y, job.tagline, inner, UiKit.TEXT2) + 12.0
	if ResourceLoader.exists(FACTS):
		var told: Dictionary = (load(FACTS) as GDScript).call(&"lay", job, inner)
		_add("facts", y, {"rows": told.rows})
		y += float(told.tall) + 12.0
	else:
		y = _head(y, "능력", job.skill_icon, CardArt.accent_of(id))
		for s in job.card_lines():
			y = _lines(y, s, inner, UiKit.TEXT2)
		y += 12.0
		if job.awaken_name != "":
			y = _head(y, "각성 · %s" % job.awaken_name, SkillIcons.awake_of(job.skill_icon), CardArt.accent_of(id))
			for s in job.awaken_lines():
				y = _lines(y, s, inner, UiKit.TEXT2)
			y += 12.0
	if not job.traits().is_empty():
		y = _head(y, "이 직업만 고르는 증강")
		for e: Dictionary in job.traits():
			y = _lines(y, "%s: %s" % [e.name, e.desc], inner, UiKit.TEXT2)
		y += 12.0
	# how far he was got
	y = _head(y, "기록")
	var been := false
	for n in range(1, Land.COUNT + 1):
		var far := Save.job_reached(n, id)
		if far > 0:
			been = true
			_add("num", y, {"s": Land.label(n), "v": "%s %d" % [UiKit.ROUND_WORD, far]})
			y += LINE_H
	if not been:
		y = _lines(y, "이 직업의 기록 없음", inner, UiKit.GREY)
	return y


# --- the figure ---------------------------------------------------------------------------------------------------

## The hero of the open page and his moves: each blow of his combo, then his skill.
func _meet() -> void:
	var id := _ids[_page]
	_hero = JobDB.create(id)
	_moves.clear()
	_clock = 0.0
	_move = 0
	_move_t = 0.0
	Rig.copy(_from, _hero.stance)
	if G.player == null:
		return
	for i in clampi(_hero.combo_len, 0, 6):
		_learn(_hero.basic(G.player, i), "기본 공격", REST if i == 0 else 0.04)
	var act: Variant = _hero.get(SKILL_OF[id]) if SKILL_OF.has(id) else _hero.skill(G.player)
	_learn(act if act is Dictionary else {}, "스킬", REST)


func _learn(act: Dictionary, say: String, rest: float) -> void:
	var clip: Variant = act.get("clip")
	var has := clip is Array and not (clip as Array).is_empty()
	if has or act.has("pose_fn"):
		_moves.append({"clip": clip if has else [], "fn": act.get("pose_fn", Callable()), "dur": clampf(float(act.get("dur", 0.4)), 0.15, 2.4), "say": say, "rest": rest})


func _pose_now(dt: float) -> void:
	_clock += dt
	Rig.idle(_pose, _hero.stance, _clock)
	if _moves.is_empty():
		Rig.solve(_pose, _j, 1.0, dt)
		return
	_move_t += dt
	var m := _moves[_move]
	var at := _move_t - float(m.rest)
	if at >= float(m.dur):
		_pose_of(m, 1.0)
		Rig.copy(_from, _pose)
		if m.has("once"):
			_moves.remove_at(_move)
			_move = 0
		else:
			_move = (_move + 1) % _moves.size()
		_move_t = 0.0
	elif at >= 0.0:
		_pose_of(m, at / float(m.dur))
		if float(m.rest) < BLEND:
			_ease_in(_move_t / BLEND)          # (a blow that follows at once comes out of the one before)
	else:
		_ease_in(_move_t / BLEND)
	Rig.solve(_pose, _j, 1.0, dt)


func _pose_of(m: Dictionary, f: float) -> void:
	if (m.clip as Array).is_empty():
		(m.fn as Callable).call(G.player, f, _pose)
	else:
		Rig.sample(m.clip, f, _pose)


func _ease_in(u: float) -> void:
	if u < 1.0:
		Rig.blend(_pose, _from, _pose, smoothstep(0.0, 1.0, u))


func _paint_stage(ci: CanvasItem) -> void:
	if _hero == null:
		return
	var sz := _stage.size
	var s := clampf((sz.y - 62.0) / 158.0, 1.3, 2.4) * float(SMALLER.get(_ids[_page], 1.0))      # (a blade held up high reaches about 150 px over his feet at scale 1)
	var feet := Vector2(sz.x * 0.5, sz.y - 50.0)              # (the chain man's ball hangs lower than his feet)
	if _party_t < PARTY:
		_paint_party(ci, feet - Vector2(0.0, 62.0 * s), s)
	UiKit.rule(ci, sz.x * 0.5 - 150.0, sz.x * 0.5 + 150.0, feet.y + 4.0, UiKit.INK, 3.0)
	UiKit.figure(ci, _hero, _j, feet, s, 1.0, null, null, _clock)
	var say := ""
	if not _moves.is_empty():
		var m := _moves[_move]
		say = String(m.say) if _move_t >= float(m.rest) or float(m.rest) < REST else ""
	if say != "":
		UiKit.text(ci, 20.0, 16.0, say, UiKit.T_CAP, UiKit.GREY, false)


## He is his: strokes of the brush fly off round him in the grade's colours, once.
func _paint_party(ci: CanvasItem, mid: Vector2, s: float) -> void:
	var u := _party_t / PARTY
	var grade := JobDB.rarity(_ids[_page])
	var head := UiKit.out(minf(u * 1.5, 1.0))
	var tail := smoothstep(0.15, 1.0, u)
	for i in 14:
		var d := Vector2.from_angle(TAU * (float(i) + 0.35 * float(i % 2)) / 14.0)
		var r0 := (74.0 + 9.0 * float(i % 3)) * s
		var p0 := mid + d * (r0 + 52.0 * s * tail)
		var p1 := mid + d * (r0 + 52.0 * s * head)
		if p0.distance_to(p1) > 10.0:
			Ink.taper(ci, p0, p1, 9.0, 1.0, Rarity.BANDS[i % 3] if grade == Rarity.PRISM else Rarity.col(grade))


# --- what he does -----------------------------------------------------------------------------------------------------

func _open(i: int) -> void:
	_page = i
	_party_t = 9.0
	if i >= 0:
		_meet()
		_sheet.to_top()
	else:
		_hero = null
	layout()
	touch_anim(0.3)


## The new one is greeted, on his page.
func _greet() -> void:
	_party_t = 0.0
	_move = 0
	_move_t = 0.0
	var n := _moves.size()
	_learn(_hero.win_clip(), "이제 내 직업입니다", 0.0)
	if _moves.size() > n:
		_moves.push_front(_moves.pop_back())      # (he is glad, once: then he goes on with his combo)
		_moves[0]["once"] = true
	Sfx.play(&"ui_ready")
	G.haptic(2)
	layout()
	touch_anim(PARTY)


func _act() -> void:
	var id := _ids[_page]
	match state(id):
		HIS:
			Chars.choose(id)
			Sfx.play(&"ui_confirm")
			G.haptic(1)
			ui.open_title()
		WON:
			if Chars.claim(id):
				_greet()
		QUEST:
			var p := Chars.price(id)
			if not Chars.can_buy(id):
				BuySheet.short(ui, p[0], int(p[1]) - Acct.have(p[0]))
				return
			AskSheet.ask(ui, "%s · 바로 사기" % JobDB.name_of(id), ["%s을 씁니다. 남는 코인은 %s입니다." % [Chars.price_word(id), MetaArt.num(Acct.have(p[0]) - int(p[1]))]], "사기", _buy.bind(id))
		SHOP_ONLY:
			if not ui.open_page(SHOP, {"tab": &"chars"}):
				_b_act.deny()
				Sfx.play(&"ui_deny", 0.6)


func _buy(id: StringName) -> void:
	if Chars.buy(id):
		_greet()


# --- input -------------------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	var sheet := _list if _page < 0 else _sheet
	if sheet.holds(index) and not pressed:
		var y := sheet.let_go(pos)
		if y >= 0.0 and _page < 0:
			_tap_tile(Vector2(pos.x - _col.x, y))
		return
	super.touch(index, pos, pressed)


func drag(index: int, pos: Vector2) -> void:
	if (_list if _page < 0 else _sheet).drag(index, pos):
		touch_anim(0.05)
	else:
		super.drag(index, pos)


func release_all() -> void:
	super.release_all()
	_list.drop()
	_sheet.drop()


func tapped(pos: Vector2) -> void:
	(_list if _page < 0 else _sheet).grab(_touch, pos)


func _tap_tile(at: Vector2) -> void:
	for i in _ids.size():
		if _tile(i).has_point(at) and JobDB.known(_ids[i]):
			Sfx.play(&"ui_tap", 0.6)
			_open(i)
			if state(_ids[i]) == WON:
				_act()                      # (the tile said 받기)
			return


func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.leave_page()
			return
		&"list":
			_alone = false
			_open(-1)
		&"prev", &"next":
			_open(posmod(_page + (-1 if id == &"prev" else 1), _ids.size()))
		&"act":
			_act()
	touch_anim(0.25)


func key(code: int) -> void:
	if _page >= 0 and (code == KEY_LEFT or code == KEY_RIGHT):
		_open(posmod(_page + (-1 if code == KEY_LEFT else 1), _ids.size()))


func back() -> bool:
	if _page >= 0 and not _alone:
		_open(-1)
	else:
		ui.leave_page()
	return true


func tick(dt: float) -> void:
	var miss := Brush.missed
	super.tick(dt)
	if miss:
		_list.again()
		_sheet.again()
	if _page < 0:
		# (a job takes long enough to load to be seen: one after the other, the first ones first)
		if t > UiKit.DUR_IN and Engine.get_process_frames() % 2 == 0:
			for id in _ids:
				if not JobDB.known(id):
					CardArt.fig_of(id)
					JobDB.proto(id)
					_list.again()
					break
	else:
		_party_t += dt
		if over == null:
			_pose_now(dt)
			_stage.queue_redraw()
	if (_list if _page < 0 else _sheet).run(dt):
		touch_anim(0.05)


# --- drawing ------------------------------------------------------------------------------------------------------------

func _tile(i: int) -> Rect2:
	return Rect2((_tile_w + GAP) * float(i % COLS), (TILE_H + GAP) * float(i / COLS), _tile_w, TILE_H)


func _draw() -> void:
	wash()
	UiKit.sign(self, _head_at.x, _head_at.y, "직업", UiKit.T_TITLE, UiKit.INK)
	var right := _col.x + _col.y
	var y := _head_at.y + (float(UiKit.T_TITLE) - UiKit.T_BODY) * 0.5
	for cur: StringName in [Acct.GEM, Acct.COIN]:
		MetaArt.price(self, right, y, cur, Acct.have(cur), UiKit.T_BODY, UiKit.INK, UiKit.R)
		right -= MetaArt.price_w(Acct.have(cur), UiKit.T_BODY) + 22.0
	UiKit.text(self, _head_at.x + UiKit.sign_w("직업", UiKit.T_TITLE) + 18.0, y, "%d / %d" % [Chars.owned(), _ids.size()], UiKit.T_BODY, UiKit.GREY, false)
	if _page >= 0:
		_draw_page()
	else:
		_list.draw_bar(self)
	draw_buttons()


func _draw_page() -> void:
	var id := _ids[_page]
	var grade := JobDB.rarity(id)
	UiKit.tile(self, _stage_r, Rarity.tint(grade, 0.08), UiKit.RADIUS)
	Rarity.frame(self, _stage_r, grade, UiKit.LINE + 0.5, UiKit.RADIUS)
	_sheet.draw_bar(self)
	if _need_h > 0.0:
		var x := _col.x
		var w := _col.y
		var word := Chars.quest_text(id)
		var at := Chars.quest_at(id)
		var count := "%s / %s" % [TallyRows.num(at[0]), TallyRows.num(at[1])]
		var cw := UiKit.tw(count, UiKit.T_BODY, false)
		UiKit.text(self, x, _need_y + 4.0, word, UiKit.fit(word, UiKit.T_BODY, w - cw - 24.0, false, 18), UiKit.INK, false)
		UiKit.text(self, x + w, _need_y + 4.0, count, UiKit.T_BODY, UiKit.INK, false, UiKit.R)
		UiKit.bar(self, Rect2(x, _need_y + 42.0, w, 16.0), float(at[0]) / maxf(float(at[1]), 1.0), UiKit.DONE if Chars.quest_done(id) else UiKit.INK)


func _draw_list(ci: CanvasItem) -> void:
	for i in _ids.size():
		_draw_tile(ci, _tile(i), _ids[i], _said[i])


func _draw_tile(ci: CanvasItem, r: Rect2, id: StringName, said: PackedStringArray) -> void:
	var grade := JobDB.rarity(id)
	var st := state(id)
	var on := id == Chars.chosen()
	var cx := r.get_center().x
	UiKit.tile(ci, r, Rarity.tint(grade, 0.1) if st == HIS else UiKit.SOFT, UiKit.RADIUS_S)
	Rarity.frame(ci, r, grade, UiKit.LINE_BOLD + 1.0 if on else UiKit.LINE + 0.5, UiKit.RADIUS_S)
	Rarity.chip(ci, r.position.x + 12.0, r.position.y + 12.0, grade, 18)
	if on:
		UiKit.check(ci, Vector2(r.end.x - 26.0, r.position.y + 26.0), 13.0, UiKit.INK)
	elif st == QUEST or st == SHOP_ONLY:
		UiKit.lock(ci, Vector2(r.end.x - 26.0, r.position.y + 26.0), 1.0, UiKit.INK)
	if not JobDB.known(id):
		return                              # (on its way: see tick)
	var feet := r.position.y + (204.0 if st == HIS else 170.0)
	CardArt.figure(ci, id, Vector2(cx + float(LEAN.get(id, 0.0)), feet - float(LIFT.get(id, 0.0))), 1.24 if st == HIS else 1.06, 0.0)
	UiKit.text(ci, cx, feet + 20.0, JobDB.name_of(id), UiKit.T_BODY, UiKit.INK, false, UiKit.C)
	var y := feet + 58.0
	match st:
		HIS:
			var land := 0
			for n in range(1, Land.COUNT + 1):
				land = n if Save.job_reached(n, id) > 0 else land
			UiKit.text(ci, cx, y, "%s · %d" % [Land.label(land), Save.job_reached(land, id)] if land > 0 else "기록 없음", UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
		WON:
			var pill := Rect2(r.position.x + 24.0, r.end.y - 72.0, r.size.x - 48.0, 52.0)
			UiKit.slab(ci, pill, UiKit.DONE)
			UiKit.text(ci, cx - 4.0, pill.get_center().y - float(UiKit.T_BODY) * 0.5, "받기", UiKit.T_BODY, UiKit.PAPER, false, UiKit.C)
		QUEST:
			for ln in said:
				UiKit.text(ci, cx, y - 4.0, ln, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
				y += 27.0
			var at := Chars.quest_at(id)
			var count := "%s / %s" % [TallyRows.num(at[0]), TallyRows.num(at[1])]
			var cw := UiKit.tw(count, 18, false)
			var by := r.end.y - 25.0
			UiKit.bar(ci, Rect2(r.position.x + 14.0, by, r.size.x - 38.0 - cw, 11.0), float(at[0]) / maxf(float(at[1]), 1.0), UiKit.INK, 2.0)
			UiKit.text(ci, r.end.x - 14.0, by - 4.0, count, 18, UiKit.INK, false, UiKit.R)
		SHOP_ONLY:
			UiKit.text(ci, cx, y, "상점에서만", UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
			var p := Chars.price(id)
			MetaArt.price(ci, cx, y + 32.0, p[0], int(p[1]), UiKit.T_BODY, UiKit.INK, UiKit.C)


## The words of the open page, on their sheet.
func _draw_words(ci: CanvasItem) -> void:
	if _page < 0:
		return
	var x := PAGE_PAD
	var right := _col.y - PAGE_PAD
	for row in _rows:
		var y := float(row.y) + 6.0
		match String(row.k):
			"name":
				UiKit.text(ci, x, y, String(row.s), UiKit.T_NAME, UiKit.INK, false)
				Rarity.chip(ci, x + UiKit.tw(String(row.s), UiKit.T_NAME, false) + 14.0, y + 6.0, int(row.rarity), 22)
			"text":
				UiKit.text(ci, x + float(row.x), y, String(row.s), UiKit.T_CAP, row.col, false)
			"facts":
				(load(FACTS) as GDScript).call(&"draw", ci, row.rows, x, y, right - x)
			"head":
				UiKit.text(ci, x, y, String(row.s), UiKit.T_CAP, UiKit.INK, true)
				if StringName(row.icon) != &"":
					SkillIcons.draw(ci, StringName(row.icon), Rect2(right - 44.0, y - 10.0, 44.0, 44.0), row.accent)
			"num":
				UiKit.text(ci, x, y, String(row.s), UiKit.T_CAP, UiKit.TEXT2, false)
				UiKit.text(ci, right, y, String(row.v), UiKit.T_CAP, UiKit.INK, false, UiKit.R)
