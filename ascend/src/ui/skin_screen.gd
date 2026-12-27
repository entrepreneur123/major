extends UiScreen
## 꾸미기: what the hero wears (Skins), and what the account's own spec is. Opened from the home screen.
##
##     꾸미기
##     ╭──────────────────────────────╮    the hero, live, in what is chosen below: he runs on the spot with
##     │              fig             │    his trail behind him and stops every few seconds to be looked at.
##     ╰──────────────────────────────╯    A tap on him makes him stop, or run on
##     내 스펙   가진 스킨이 모두 더해져 …     every skin the account OWNS adds up, worn or not
##      +3%      +2%      +4%      +5%       the stat of a place stands over the tab of that place ...
##     [얼굴 1/6][신발 0/6][몸 색 2/6][잔상 0/6]
##     ╭────╮╭────╮╭────╮╭────╮              ... and a tile says how much of it the skin adds
##     ╰────╯╰────╯╰────╯╰────╯              a tick = he has it on, a lock = not owned
##     토끼 슬리퍼 (희귀)      이동 속도 +2%      the chosen skin, and exactly what it gives
##     (  닫기  ) (      무료로 받기      )      a skin he owns: 사용 중, a button that is off
##
## A tile of a skin he owns puts it on at once. One he does not own is only TRIED: he wears it on this page
## until something else of that place is tapped or the page closes, so a whole outfit can be looked at. The button
## is where buying will go (Skins.FREE: there is no shop yet, it hands the skin out); it goes through Skins.take like
## every other way. The two buttons never move: whoever collects skins taps quickly.
##
## The page itself is drawn only while something on it moves; the figure lives on a layer of its own (Stage)
## which is redrawn every frame. More skins than two rows of tiles: the list is paged (‹ 1 / 2 ›).

const GAP := 10.0
const COLS := 4
const TAB_H := 68.0
const BTN := 88.0
const CLOSE_PART := 0.3            # 닫기's share of the bar
const PAGER_H := 64.0              # the ‹ 1 / 2 › line of a paged list
const TILE_LO := 148.0             # a tile is this tall at least ...
const TILE_HI := 204.0             # ... and at most
const STAGE_LO := 270.0            # the stage gives way to more rows of tiles down to this ...
const STAGE_PART := 0.4            # ... and never below this part of the room the two share
const STAGE_HI := 560.0
const FS_NUM := 34                 # the spec's numbers
const SPEC_H := 134.0              # header 22, numbers 34, their names 22, the line of the other stats 22

const SHOE_UP := 32.0              # px over his ankle nothing of a shoe reaches (the wings: 26)
const RUN_V := 250.0               # px/s he runs at (a jobless hero's own speed)
const BLEND := 0.2                 # seconds from a stand to a full run, and back
const RUN_S: Array[float] = [1.6, 4.0, 4.2, 6.0]     # how long he runs / stands, by the open tab (Skins.FACE ...)
const STAND_S: Array[float] = [5.5, 2.4, 2.2, 1.5]
const GROW := 0.45                 # a number of the spec counts up in this time ...
const GLOW := 1.1                  # ... and is back in ink after this long
const POP := 0.32                  # a new skin: he gives in the knees and springs up

const NOTE := "가진 스킨이 모두 더해져 어떤 직업이든 처음부터 적용"
const NOTE_S := "가진 스킨이 모두 더해져 모든 직업에 적용"

## A padlock, 20 px wide, its own centre at (0, 0): the bow, and the body under it.
static var _LOCK_BOW := Ink.open_curve(PackedVector2Array([
	Vector2(-5.6, 0.0), Vector2(-5.7, -5.4), Vector2(-3.4, -9.6), Vector2(0.4, -10.8), Vector2(4.0, -9.4), Vector2(5.9, -5.2), Vector2(5.6, 0.0)]), 3)
static var _LOCK_BODY := Ink.closed_curve(PackedVector2Array([
	Vector2(-7.8, -1.6), Vector2(0.0, -2.2), Vector2(7.9, -1.5), Vector2(9.4, 0.6), Vector2(8.9, 8.6), Vector2(7.0, 10.6),
	Vector2(0.0, 11.2), Vector2(-7.1, 10.5), Vector2(-9.0, 8.4), Vector2(-9.3, 0.5)]), 3)


## The live figure's own layer: it clips what leaves the stage, and only it is redrawn every frame.
class Stage extends Control:
	var page: UiScreen

	func _draw() -> void:
		page.call(&"_paint_stage", self)


## One stat of the account's spec on the page.
class Num:
	var stat: StringName
	var label := ""
	var lw := 0.0
	var from := 0                      # (all in whole per cent)
	var to := 0
	var at := -9.0                     # when it began to grow (screen time)
	var grade := Rarity.COMMON         # ... for a skin of this grade
	var text := ""
	var vw := 0.0

	func put(v: int, fs: int) -> void:
		var s := "+%d%%" % v
		if s != text:
			text = s
			vw = UiKit.tw(s, fs, false)


var _slot: int = Skins.FACE
var _pick := &""                       # the chosen skin: the one he wears in this place, or one he tries on
var _on: Array[StringName] = []        # ... and those of all four places
var _ids: Array[StringName] = []       # the skins of the tab (&"" = 기본)
var _tiles: Array[Rect2] = []          # the tiles of the list page that is open
var _names := PackedStringArray()      # ... by tile: the name, its size and width
var _name_fs := PackedInt32Array()
var _name_w := PackedFloat32Array()
var _gives := PackedStringArray()      # "+2%"
var _gives_w := PackedFloat32Array()
var _dresses: Array[SkinLook.Dress] = []   # 몸 색: a dress per tile
var _lpage := 0                        # the open page of the list (-1 = the one with the chosen skin, see layout)
var _most := 0                         # the tiles of the place with the most skins: no tab moves the page's parts
var _first := 0                        # the skin the page's first tile shows
var _pages := 1

var _col := Vector2(32.0, 656.0)
var _head_at := Vector2.ZERO
var _stage_r := Rect2()
var _spec_y := 0.0
var _note := ""
var _note_x := 0.0
var _cell_w := 0.0
var _line_y := 0.0                     # the chosen skin's line
var _line_name := ""
var _line_nw := 0.0
var _line_gives := ""
var _line_gfs := UiKit.T_BODY
var _line_gw := 0.0
var _pager_at := Vector2.ZERO
var _pager := ""                       # "1 / 2"

var _main: Array[Num] = []             # the four stats the places stand for, in the order of the tabs
var _more: Array[Num] = []             # what 프리즘 skins add on top (only those above 0 are shown)
var _more_x := PackedFloat32Array()
var _more_k := 0.0                     # 0 = the numbers stand alone .. 1 = they have made room for that line

var _stage: Stage
var _hero: Job
var _j := Rig.Joints.new()
var _pose := Rig.new_pose()
var _pose_run := Rig.new_pose()
var _still := Rig.Joints.new()         # the figure on the 몸 색 tiles
var _dress: SkinLook.Dress = null
var _trail: WalkTrail = null
var _clock := 0.0
var _x := 0.0                          # how far he has run
var _phase := 0.0
var _running := false
var _left := 0.0                       # seconds until he stops / runs on
var _k := 0.0                          # 0 = he stands .. 1 = he runs
var _cam := Vector4(0.5, 0.5, 40.0, 2.5)   # where he is looked at: see _view
var _pop_t := 9.0                      # seconds since something new was put on
var _tile_pop := -9.0
var _calm := 0.0                       # until then the big button does not answer (a double tap on 무료로 받기)

var _b_tabs: Array[UiKit.Btn] = []
var _b_close: UiKit.Btn
var _b_take: UiKit.Btn
var _b_prev: UiKit.Btn
var _b_next: UiKit.Btn


func setup() -> void:
	_hero = JobDB.create(&"novice")
	for s in Skins.SLOTS:
		_on.append(Skins.worn(s))
		var b := add_button(StringName("tab%d" % s), "")
		b.fs = UiKit.T_BODY
		_b_tabs.append(b)
		_most = maxi(_most, Skins.of(s).size())
	_b_close = add_button(&"close", "닫기")
	_b_take = add_button(&"take", "무료로 받기", UiKit.Btn.SOLID)
	_b_prev = add_button(&"prev", "‹")
	_b_next = add_button(&"next", "›")
	for s in Skins.SLOTS:
		_main.append(_num(Skins.SLOT_STAT[s]))
	for stat in Skins.STATS:
		if not Skins.SLOT_STAT.has(stat):
			_more.append(_num(stat))
	_read_spec(Rarity.COMMON, false)
	_more_k = 1.0 if _has_more() else 0.0
	_hero.idle_pose(null, _pose, 0.0)
	Rig.solve(_pose, _still, 1.0, 0.016)
	_stage = Stage.new()
	_stage.page = self
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.material = Ink.mat()
	_stage.visible = false
	add_child(_stage)
	_open_tab(_slot)


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	_cam = _view()


# --- the account's spec ------------------------------------------------------------------------------------

func _num(stat: StringName) -> Num:
	var n := Num.new()
	n.stat = stat
	n.label = String(StatSheet.LABEL.get(&"hp" if stat == &"max_hp" else stat, ""))
	n.lw = UiKit.tw(n.label, UiKit.T_CAP, false)
	return n


## Take the spec's numbers over; with `grow` the ones that went up are shown growing, in the grade's colour.
func _read_spec(grade: int, grow: bool) -> void:
	var spec := Skins.spec()
	for list: Array[Num] in [_main, _more]:
		for n in list:
			var v := int(round(float(spec.get(n.stat, 0.0)) * 100.0))
			n.from = n.to if grow else v
			if v != n.to and grow:
				n.at = t
				n.grade = grade
			n.to = v
			n.put(n.from, FS_NUM if list == _main else UiKit.T_CAP)


func _has_more() -> bool:
	for n in _more:
		if n.to > 0:
			return true
	return false


## Where the stats of the second line stand (it is centred; written when one of them changes its width).
func _lay_more() -> void:
	_more_x.resize(_more.size())
	var total := 0.0
	for n in _more:
		if n.to > 0:
			total += n.lw + 8.0 + n.vw + 28.0
	var x := _col.x + (_col.y - total + 28.0) * 0.5
	for i in _more.size():
		_more_x[i] = x
		if _more[i].to > 0:
			x += _more[i].lw + 8.0 + _more[i].vw + 28.0


# --- what is chosen -----------------------------------------------------------------------------------------

func _open_tab(slot: int) -> void:
	_slot = slot
	_ids = Skins.of(slot)
	_pick = _on[slot]
	_lpage = -1
	_dresses.clear()
	if slot == Skins.BODY:
		for id in _ids:
			var only: Array[StringName] = [&"", &"", &"", &""]
			only[Skins.BODY] = id
			_dresses.append(SkinLook.Dress.new(only))
	for s in _b_tabs.size():
		_b_tabs[s].look = UiKit.Btn.SOLID if s == slot else UiKit.Btn.OUTLINE
	_running = slot != Skins.FACE
	_left = RUN_S[slot] if _running else STAND_S[slot]
	_redress()


## Put on him what is chosen in the four places (the dress and the trail are kept until the next change).
func _redress() -> void:
	_dress = SkinLook.Dress.new(_on)
	var tid := _on[Skins.TRAIL]
	if tid == &"":
		_trail = null
	elif _trail == null or _trail.id != tid:
		_trail = WalkTrail.new(tid)


## The line of the chosen skin: its name and what it gives. Measured here, not while drawing.
func _say_pick() -> void:
	_line_name = Skins.name_of(_pick)
	_line_nw = UiKit.tw(_line_name, UiKit.T_BTN, false)
	var parts := PackedStringArray()
	var g := Skins.gives(_pick)
	for k: StringName in g:
		parts.append("%s +%d%%" % [String(StatSheet.LABEL.get(&"hp" if k == &"max_hp" else k, "")), int(round(float(g[k]) * 100.0))])
	_line_gives = " · ".join(parts)
	if not Save.stored and _pick != &"" and Skins.owns(_pick):
		_line_gives = "저장 실패. 저장 공간을 확인하세요"
	elif _pick == &"":
		_line_gives = "벗어도 스펙은 그대로" if Skins.owned_of(_slot) > 0 else ""
	var room := _col.y - _line_nw - 34.0 - (Rarity.chip_w(Skins.grade_of(_pick)) if _pick != &"" else 0.0)
	_line_gfs = UiKit.fit(_line_gives, UiKit.T_BODY, room, false)
	_line_gw = UiKit.tw(_line_gives, _line_gfs, false)


func _choose(id: StringName) -> void:
	var had := _pick
	_pick = id
	_on[_slot] = id
	if Skins.owns(id):
		if id != Skins.worn(_slot):
			Skins.wear(_slot, id)
			G.haptic(1)
		Sfx.play(&"ui_confirm" if id != had else &"ui_tap", 0.6)
	else:
		Sfx.play(&"ui_tap", 0.6)
	_redress()
	if id != had:
		_calm = 0.0                       # (he goes on to the next one: that tap is meant)
		_show_off()
	layout()
	touch_anim(0.35)


## He shows the new thing off: a face is looked at standing, shoes first standing and then running, a trail needs him
## to run.
func _show_off() -> void:
	_pop_t = 0.0
	_tile_pop = t
	if _slot == Skins.FACE:
		_running = false
		_left = STAND_S[_slot]
	elif _slot == Skins.SHOES:
		_running = false
		_left = 1.3
	elif _slot == Skins.TRAIL or not _running:
		_running = true
		_left = RUN_S[_slot]


func _take() -> void:
	var id := _pick
	if not Skins.take(id):
		return
	Sfx.play(&"ui_confirm")
	G.haptic(2)
	_read_spec(Skins.grade_of(id), true)
	_redress()
	_show_off()
	layout()
	_calm = t + 0.4
	touch_anim(GLOW + 0.1)


# --- layout ------------------------------------------------------------------------------------------------

func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	_head_at = Vector2(x, ui.my + 18.0)
	var top := _head_at.y + UiKit.T_TITLE + 18.0
	# from the bottom: the bar, the chosen skin's line; from the top: the stage. Between them the spec, the tabs, the tiles
	var bar_y := bottom - BTN
	_line_y = bar_y - 22.0 - UiKit.T_BTN
	var grid_bottom := _line_y - 18.0
	var room := grid_bottom - top - (20.0 + SPEC_H + 16.0 + TAB_H + 14.0)
	var rows := ceili(float(_most) / float(COLS))
	var tiles := room - maxf(STAGE_LO, room * STAGE_PART) + GAP
	var per := rows * COLS
	var pager := 0.0
	if rows > floori(tiles / (TILE_LO + GAP)):
		pager = PAGER_H
		rows = maxi(1, floori((tiles - pager) / (TILE_LO + GAP)))
		per = rows * COLS
	_pages = maxi(ceili(float(_ids.size()) / float(per)), 1)
	if _lpage < 0:
		_lpage = maxi(_ids.find(_pick), 0) / per
	_lpage = clampi(_lpage, 0, _pages - 1)
	_first = _lpage * per
	var th := clampf(room * 0.44 / float(maxi(rows, 2)), TILE_LO, TILE_HI)
	var grid_h := (th + GAP) * float(rows) - GAP
	var pic := clampf(room - grid_h - pager, 120.0, STAGE_HI)
	# a very tall screen: what is left over goes between the blocks
	var air := maxf(0.0, room - grid_h - pager - pic) / 3.0
	_stage_r = Rect2(x, top, w, pic)
	_stage.position = _stage_r.position + Vector2(3.0, 3.0)        # (inside the tile's rounded corners)
	_stage.size = _stage_r.size - Vector2(6.0, 6.0)
	_spec_y = _stage_r.end.y + 20.0 + air
	var hw := UiKit.tw("내 스펙", UiKit.T_CAP, true)
	_note = NOTE if hw + 14.0 + UiKit.tw(NOTE, UiKit.T_CAP, false) <= w else NOTE_S
	_note_x = x + hw + 14.0
	_cell_w = (w - GAP * float(COLS - 1)) / float(COLS)
	var tab_y := _spec_y + SPEC_H + 16.0 + air
	for s in _b_tabs.size():
		_b_tabs[s].rect = Rect2(x + (_cell_w + GAP) * float(s), tab_y, _cell_w, TAB_H)
		_b_tabs[s].set_label("%s %d/%d" % [Skins.SLOT_NAME[s], Skins.owned_of(s), Skins.of(s).size() - 1])
	_lay_tiles(tab_y + TAB_H + 14.0, th, mini(per, _ids.size() - _first))
	# the bar
	var act := not Skins.owns(_pick)
	var cw := floorf(w * CLOSE_PART)
	_b_close.rect = Rect2(x, bar_y, cw, BTN)
	_b_take.rect = Rect2(x + cw + GAP, bar_y, w - cw - GAP, BTN)
	_b_take.set_label("무료로 받기" if act else "사용 중")
	_b_take.enabled = act
	var py := grid_bottom - pager + 10.0
	_b_prev.rect = Rect2(x + w * 0.5 - 150.0, py, 88.0, PAGER_H - 10.0)
	_b_next.rect = Rect2(x + w * 0.5 + 62.0, py, 88.0, PAGER_H - 10.0)
	_b_prev.shown = _pages > 1
	_b_next.shown = _pages > 1
	_pager = "%d / %d" % [_lpage + 1, _pages]
	_pager_at = Vector2(x + w * 0.5, py + (PAGER_H - 10.0 - UiKit.T_CAP) * 0.5)
	_lay_more()
	_say_pick()


func _lay_tiles(top: float, th: float, n: int) -> void:
	_tiles.clear()
	_names.clear()
	_name_fs.clear()
	_name_w.clear()
	_gives.clear()
	_gives_w.clear()
	for i in n:
		_tiles.append(Rect2(_col.x + (_cell_w + GAP) * float(i % COLS), top + (th + GAP) * float(i / COLS), _cell_w, th))
		var id := _ids[_first + i]
		var nm := Skins.name_of(id)
		var fs := UiKit.fit(nm, UiKit.T_CAP, _cell_w - 16.0, false, 20)
		if UiKit.tw(nm, fs, false) > _cell_w - 16.0:
			nm = UiKit.lines_of(nm, fs, _cell_w - 16.0, false, 1)[0]
		_names.append(nm)
		_name_fs.append(fs)
		_name_w.append(UiKit.tw(nm, fs, false))
		var g := "" if id == &"" else "+%d%%" % int(round(float(Skins.gives(id)[Skins.SLOT_STAT[_slot]]) * 100.0))
		_gives.append(g)
		_gives_w.append(UiKit.tw(g, UiKit.T_CAP, false))


# --- input -------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed and t < _calm and _b_take.hit(pos):
		return
	super.touch(index, pos, pressed)


func tapped(pos: Vector2) -> void:
	for i in _tiles.size():
		if _tiles[i].has_point(pos):
			_choose(_ids[_first + i])
			return
	if _stage_r.has_point(pos):
		_running = not _running
		_left = RUN_S[_slot] if _running else STAND_S[_slot]


func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.open_title()
			return
		&"take":
			_take()
		&"prev", &"next":
			_lpage = posmod(_lpage + (-1 if id == &"prev" else 1), _pages)
			layout()
		_:
			_open_tab(int(String(id).substr(3)))
			layout()
	touch_anim(0.25)


func back() -> bool:
	ui.open_title()
	return true


# --- every frame ---------------------------------------------------------------------------------------------

## How the open tab looks at him: x, y = where on the stage (parts of its size) the point of him stands that is
## z px over his feet, w = his scale.
func _view() -> Vector4:
	var h := _stage_r.size.y
	match _slot:
		Skins.FACE:
			return Vector4(0.5, 0.45, 90.0, clampf(h / 78.0, 3.6, 6.4))
		Skins.SHOES:
			return Vector4(0.5, 0.86, 0.0, clampf(h * 0.74 / Rig.BODY_H, 2.3, 3.6))
		Skins.TRAIL:
			return Vector4(0.7, 0.82, 0.0, clampf(h * 0.62 / Rig.BODY_H, 1.8, 2.7))
	return Vector4(0.5, 0.82, 0.0, clampf(h * 0.66 / Rig.BODY_H, 2.0, 3.1))


func tick(dt: float) -> void:
	super.tick(dt)
	_clock += dt
	_pop_t += dt
	_stage.visible = t > 0.06
	_left -= dt
	if _left <= 0.0:
		_running = not _running
		_left = RUN_S[_slot] if _running else STAND_S[_slot]
	_k = move_toward(_k, 1.0 if _running else 0.0, dt / BLEND)
	var k := smoothstep(0.0, 1.0, _k)
	var v := RUN_V * k
	_x += v * dt
	_phase += v * dt * Player.RUN_PHASE_PER_PX
	if k <= 0.0:
		_hero.idle_pose(null, _pose, _clock)
	else:
		_hero.run_pose(null, _pose, _phase)
		if k < 1.0:
			Rig.copy(_pose_run, _pose)
			_hero.idle_pose(null, _pose, _clock)
			Rig.blend(_pose, _pose, _pose_run, k)
	if _pop_t < POP:
		var u := _pop_t / POP
		_pose[Rig.SQUASH] += sin(u * TAU) * -0.13 * (1.0 - u)
	Rig.solve(_pose, _j, 1.0, dt)
	if _trail != null:
		_trail.tick(dt, Vector2(_x, 0.0), _j, 0.0, 1.0, 1.0, Vector2(v, 0.0), true)
	if v <= 0.0 and (_trail == null or not _trail.alive()):
		_x = 0.0                       # nothing lies on the way any more: start counting again
	_cam = _cam.lerp(_view(), 1.0 - exp(-dt * 13.0))
	_stage.queue_redraw()
	_tick_spec(dt)


func _tick_spec(dt: float) -> void:
	var want := 1.0 if _has_more() else 0.0
	if _more_k != want:
		_more_k = move_toward(_more_k, want, dt / 0.16)
		queue_redraw()
	if t > anim_until:
		return
	for n in _main:
		n.put(_shown(n), FS_NUM)
	for n in _more:
		n.put(_shown(n), UiKit.T_CAP)
	_lay_more()


func _shown(n: Num) -> int:
	return n.to if n.from == n.to else int(round(lerpf(float(n.from), float(n.to), UiKit.prog(t, n.at, GROW))))


# --- drawing -----------------------------------------------------------------------------------------------

func _paint_stage(ci: CanvasItem) -> void:
	var sz := _stage_r.size
	var s := _cam.w
	var at := Vector2(sz.x * _cam.x, sz.y * _cam.y + _cam.z * s) - Vector2(3.0, 3.0)
	if _trail != null:
		Rig.fine = s > 1.6             # (figure() sets it for him: the men in his trail are drawn as large)
		_trail.paint(ci, at - Vector2(_x, 0.0) * s, s)
	var shod := _dress.shod
	# a face is looked at so closely that his feet are below the picture: what is not seen is not drawn
	_dress.shod = shod and at.y + (minf(_j.p[Rig.J_FT_F].y, _j.p[Rig.J_FT_B].y) - SHOE_UP) * s < sz.y
	UiKit.figure(ci, _hero, _j, at, s, 1.0, null, _dress, _clock, _k)
	_dress.shod = shod


func _draw() -> void:
	wash()
	UiKit.text(self, _head_at.x, _head_at.y, "꾸미기", UiKit.T_TITLE, UiKit.INK, false)
	Ink.rrect(self, _stage_r, UiKit.RADIUS, UiKit.SOFT)
	_draw_spec()
	for i in _tiles.size():
		_draw_tile(i)
	if _pages > 1:
		UiKit.text(self, _pager_at.x, _pager_at.y, _pager, UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
	# the chosen skin
	UiKit.text(self, _col.x, _line_y, _line_name, UiKit.T_BTN, UiKit.INK, false)
	if _pick != &"":
		Rarity.chip(self, _col.x + _line_nw + 14.0, _line_y - 2.0, Skins.grade_of(_pick))
	UiKit.text(self, _col.x + _col.y, _line_y + float(UiKit.T_BTN - _line_gfs) * 0.5, _line_gives, _line_gfs,
		UiKit.INK if _pick != &"" else UiKit.GREY, false, UiKit.R, _line_gw)
	draw_buttons()


func _draw_spec() -> void:
	var y := _spec_y
	UiKit.text(self, _col.x, y, "내 스펙", UiKit.T_CAP, UiKit.INK, true)
	UiKit.text(self, _note_x, y, _note, UiKit.T_CAP, UiKit.GREY, false)
	# without the second line the numbers stand in the middle of the room it would take
	y += 22.0 + lerpf(30.0, 15.0, UiKit.out(_more_k))
	for i in _main.size():
		var n := _main[i]
		var cx := _col.x + (_cell_w + GAP) * float(i) + _cell_w * 0.5
		_draw_num(n, cx - n.vw * 0.5, y, FS_NUM)
		UiKit.text(self, cx, y + FS_NUM + 4.0, n.label, UiKit.T_CAP, UiKit.INK if i == _slot else UiKit.GREY, false, UiKit.C, n.lw)
	if _more_k < 1.0:
		return
	y += FS_NUM + 4.0 + 22.0 + 13.0
	for i in _more.size():
		var n := _more[i]
		if n.to > 0:
			UiKit.text(self, _more_x[i], y, n.label, UiKit.T_CAP, UiKit.GREY, false)
			_draw_num(n, _more_x[i] + n.lw + 8.0, y, UiKit.T_CAP)


## A number of the spec: `x` = its left edge. While it grows it is bigger and in the grade's colour.
func _draw_num(n: Num, x: float, y: float, fs: int) -> void:
	var u := UiKit.prog(t, n.at, GLOW)
	if u >= 1.0:
		UiKit.text(self, x, y, n.text, fs, UiKit.INK if n.to > 0 else UiKit.GREY, false)
		return
	var s := 1.0 + 0.32 * sin(minf(u * 2.6, 1.0) * PI)
	var px := n.vw * 0.5 if fs == FS_NUM else 0.0     # (a small one grows away from the name on its left)
	draw_set_transform(Vector2(x + px, y + float(fs) * 0.5), 0.0, Vector2(s, s))
	UiKit.text(self, -px, -float(fs) * 0.5, n.text, fs, Rarity.ink(n.grade).lerp(UiKit.INK, smoothstep(0.7, 1.0, u)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_tile(i: int) -> void:
	var r := _tiles[i]
	var id := _ids[_first + i]
	var grade := Skins.grade_of(id)
	var mine := Skins.owns(id)
	var chosen := id == _pick
	var bg := UiKit.SOFT if id == &"" else (Rarity.tint(grade, 0.1) if mine else UiKit.PAPER)
	Ink.rrect(self, r, UiKit.RADIUS_S, bg)
	if id != &"" or chosen:
		Rarity.frame(self, r, grade, UiKit.LINE_BOLD if chosen else UiKit.LINE, UiKit.RADIUS_S)
	# its picture: it hops when it is chosen
	var side := minf(r.size.x - 40.0, r.size.y - 78.0)
	var pop := UiKit.prog(t, _tile_pop, 0.22) if chosen else 1.0
	var ps := side * (1.0 + 0.14 * sin(pop * PI))
	var pc := Vector2(r.get_center().x, r.position.y + 14.0 + side * 0.5)
	_picture(i, id, Rect2(pc - Vector2(ps, ps) * 0.5, Vector2(ps, ps)))
	UiKit.text(self, r.get_center().x, r.end.y - 58.0 + float(UiKit.T_CAP - _name_fs[i]) * 0.5, _names[i], _name_fs[i], UiKit.INK, false, UiKit.C, _name_w[i])
	UiKit.text(self, r.get_center().x, r.end.y - 31.0, _gives[i], UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _gives_w[i])
	var mark := Vector2(r.end.x - 24.0, r.position.y + 24.0)
	if id == Skins.worn(_slot):
		UiKit.check(self, mark, 13.0, UiKit.INK)
	elif not mine:
		_lock(mark)


func _lock(c: Vector2) -> void:
	Ink.line_form(self, _LOCK_BOW, c, Vector2.RIGHT, Vector2.DOWN, 2.6, UiKit.TEXT2)
	Ink.form(self, _LOCK_BODY, c, Vector2.RIGHT, Vector2.DOWN, UiKit.PAPER, UiKit.TEXT2, 2.4, Vector2(0.0, 4.5), 1)
	Ink.stroke(self, c + Vector2(0.0, 3.2), c + Vector2(0.0, 6.2), 2.8, UiKit.TEXT2)


func _picture(i: int, id: StringName, r: Rect2) -> void:
	if _slot == Skins.BODY:
		var s := r.size.y / 108.0
		UiKit.figure(self, _hero, _still, Vector2(r.get_center().x, r.end.y - 2.0), s, 1.0, null, _dresses[_first + i])
		return
	if id == &"":
		# nothing on: an empty place
		var c := r.get_center()
		var rr := r.size.y * 0.3
		Ink.ring(self, c, rr, 3.0, UiKit.GREY)
		Ink.stroke(self, c + Vector2(-0.7, 0.7) * rr, c + Vector2(0.7, -0.7) * rr, 3.0, UiKit.GREY)
		return
	match _slot:
		Skins.FACE:
			SkinFaces.icon(self, id, r, -1.0)
		Skins.SHOES:
			SkinShoes.icon(self, id, r, -1.0)
		Skins.TRAIL:
			WalkTrail.icon(self, id, r, -1.0)
