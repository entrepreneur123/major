extends UiScreen
## 꾸미기: what the hero wears (Skins). Opened from the home screen.
##
##     꾸미기                  내 것만 (o )    the switch: only the skins he owns, or all there are
##     ╭──────────────────────────────╮    the hero, live, in what is chosen below: he runs on the spot with
##     │ 토끼 슬리퍼                    │    his trail behind him and stops every few seconds to be looked at.
##     │ (희귀) 상점에서                │    A tap on him makes him stop, or run on.
##     │              fig             │    In its corner: the chosen skin, its grade and how it is got
##     ╰──────────────────────────────╯
##     [얼굴 2/20][신발 5/18][몸 6/18][잔상 6/18]
##     ╭────╮╭────╮╭────╮╭────╮              the skins of that place, plain ones first: a sheet the finger drags.
##     │    ││    ││    ││    │ |            the frame and the gem say the grade, a tick = he has it on,
##     ╰────╯╰────╯╰────╯╰────╯ |            a lock = not his yet, under its name what it costs or where it comes from
##     (  닫기  ) (        입기         )
##
## A tap on a tile only TRIES it: he wears it on this page until something else of that place is tapped or the page
## closes, so a whole outfit can be looked at before anything is bought. The big button does what is left to do: put it
## on, buy it, or it says why there is nothing to press. The two buttons never move.
##
## THE SHOP (src/meta/shop.gd) may be missing: then the button of a shop's skin says 상점에서 and does nothing.
##
## The page itself is drawn only while something on it moves; the figure lives on a layer of its own (Stage) which is
## redrawn every frame, the tiles on another (DragSheet) which is only moved.

const GAP := 10.0
const COLS := 4
const TAB_H := 68.0
const BTN := 88.0
const CLOSE_PART := 0.3            # 닫기's share of the bar
const TILE_H := 158.0
const PIC := 88.0                  # a tile's picture
const STAGE_PART := 0.47           # the stage's share of what is between the title and the bar ...
const STAGE_HI := 640.0            # ... and never taller than this
const PAD := 22.0                  # the words on the stage: from its edge

const SHOE_UP := 32.0              # px over his ankle nothing of a shoe reaches (the wings: 26)
const RUN_V := 250.0               # px/s he runs at (a jobless hero's own speed)
const BLEND := 0.2                 # seconds from a stand to a full run, and back
const RUN_S: Array[float] = [1.6, 4.0, 4.2, 6.0]     # how long he runs / stands, by the open tab (Skins.FACE ...)
const STAND_S: Array[float] = [5.5, 2.4, 2.2, 1.5]
const POP := 0.32                  # a new skin: he gives in the knees and springs up

const SHOP := "res://src/meta/shop.gd"
const PRICE := "res://src/ui/meta/meta_art.gd"       # how a price is drawn on every page of the account


## The live figure's own layer: it clips what leaves the stage, and only it is redrawn every frame.
class Stage extends Control:
	var page: UiScreen

	func _draw() -> void:
		page.call(&"_paint_stage", self)


## One tile of the list: everything about it that is measured once.
class Tile:
	var id: StringName
	var r: Rect2                       # (on the sheet)
	var word := ""
	var fs := UiKit.T_CAP
	var w := 0.0
	var sub := ""                      # under its name: its grade, or where it is to be had
	var sub_w := 0.0
	var price := {}                    # ... or what it costs
	var dress: SkinLook.Dress = null   # 몸: he himself is the picture


var _slot: int = Skins.FACE
var _pick := &""                       # the chosen skin: the one he wears in this place, or one he tries on
var _on: Array[StringName] = []        # ... and those of all four places
var _mine := false                     # only what he owns
var _tiles: Array[Tile] = []

var _col := Vector2(32.0, 656.0)
var _head_at := Vector2.ZERO
var _stage_r := Rect2()
var _name := ""                        # the chosen skin's words
var _where := ""
var _where_fs := UiKit.T_CAP
var _cost := {}                        # what the big button asks for: {"cur", "n"} (empty = nothing to pay)

var _sheet: DragSheet
var _touch := -1
var _stage: Stage
var _hero: Job
var _j := Rig.Joints.new()
var _pose := Rig.new_pose()
var _pose_run := Rig.new_pose()
var _still := Rig.Joints.new()         # the figure on the 몸 tiles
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
var _calm := 0.0                       # until then the big button does not answer (a double tap on a price)

var _b_mine: UiKit.Btn
var _b_tabs: Array[UiKit.Btn] = []
var _b_close: UiKit.Btn
var _b_act: UiKit.Btn


func setup() -> void:
	stirs = true
	Brush.fetch([&"cards"])            # (the trails' drawings)
	_hero = JobDB.create(&"novice")
	_b_mine = add_button(&"mine", "내 것만", UiKit.Btn.ROW)
	_b_mine.fs = UiKit.T_BODY
	_b_mine.set_toggle(_mine)
	for s in Skins.SLOTS:
		_on.append(Skins.worn(s))
		var b := add_button(StringName("tab%d" % s), "")
		b.fs = UiKit.T_BODY
		_b_tabs.append(b)
	_b_close = add_button(&"close", "닫기")
	_b_act = add_button(&"act", "", UiKit.Btn.SOLID)
	_hero.idle_pose(null, _pose, 0.0)
	Rig.solve(_pose, _still, 1.0, 0.016)
	_sheet = DragSheet.make(self, _draw_tiles)
	_stage = Stage.new()
	_stage.page = self
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.material = Ink.mat()
	_stage.visible = false
	_sheet.visible = false
	add_child(_stage)
	_open_tab(_slot)


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	_cam = _view()


# --- the shop ---------------------------------------------------------------------------------------------------

static func _script(path: String) -> GDScript:
	return load(path) if ResourceLoader.exists(path) else null


## What a skin costs: {"cur", "n"} (empty = it has no price: his already, a reward, or there is no shop).
func _price(id: StringName) -> Dictionary:
	var shop := _script(SHOP)
	if shop == null or Skins.from_of(id) != &"shop" or Skins.owns(id):
		return {}
	return shop.call(&"skin_price", id)


func _draw_price(ci: CanvasItem, x: float, y: float, p: Dictionary, size: int, col: Color) -> void:
	var art := _script(PRICE)
	if art != null:
		art.call(&"price", ci, x, y, p.cur, int(p.n), size, col, UiKit.C)
	else:
		UiKit.text(ci, x, y, str(int(p.n)), size, col, false, UiKit.C)


# --- what is chosen -----------------------------------------------------------------------------------------------

func _open_tab(slot: int) -> void:
	_slot = slot
	_pick = _on[slot]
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


## The chosen skin's words, and what the big button does. Measured here, not while drawing.
func _say_pick() -> void:
	_name = Skins.name_of(_pick)
	var mine := Skins.owns(_pick)
	_cost = _price(_pick)
	_where = "" if _pick == &"" else Skins.where(_pick)
	if Skins.from_of(_pick) == &"quest":
		_where = "업적: %s" % Quests.skin_feat(_pick)
	if not Save.stored and mine and _pick != &"":
		_where = "저장 실패. 저장 공간을 확인하세요"
	_where_fs = UiKit.fit(_where, UiKit.T_CAP, _stage_r.size.x - PAD * 2.0, false)
	_b_act.enabled = true
	if _pick == Skins.worn(_slot):
		_b_act.set_label("사용 중")
		_b_act.enabled = false
	elif mine:
		_b_act.set_label("입기" if _pick != &"" else "벗기")
	elif not _cost.is_empty():
		_b_act.set_label("")                 # (the price is drawn over it)
	else:
		_b_act.set_label(Skins.where(_pick))
		_b_act.enabled = false


func _choose(id: StringName) -> void:
	var had := _pick
	_pick = id
	_on[_slot] = id
	Sfx.play(&"ui_tap", 0.6)
	_redress()
	if id != had:
		_calm = 0.0                       # (he goes on to the next one: that tap is meant)
		_show_off()
	_say_pick()
	_sheet.again()
	touch_anim(0.1)


## He shows the new thing off: a face is looked at standing, shoes first standing and then running, a trail needs him
## to run.
func _show_off() -> void:
	_pop_t = 0.0
	if _slot == Skins.FACE:
		_running = false
		_left = STAND_S[_slot]
	elif _slot == Skins.SHOES:
		_running = false
		_left = 1.3
	elif _slot == Skins.TRAIL or not _running:
		_running = true
		_left = RUN_S[_slot]


## The big button: buy it (it is on him then), or put on what is his.
func _act() -> void:
	if not _cost.is_empty():
		if not bool(_script(SHOP).call(&"buy_skin", _pick)):
			_b_act.deny()
			Sfx.play(&"ui_deny", 0.6)
			_where = "보석이 모자랍니다" if _cost.cur == &"gem" else "코인이 모자랍니다"
			_where_fs = UiKit.T_CAP
			touch_anim(0.3)
			return
		G.haptic(2)
		_calm = t + 0.4
	else:
		G.haptic(1)
	Skins.wear(_slot, _pick)
	Sfx.play(&"ui_confirm")
	_show_off()
	layout()
	touch_anim(0.1)


# --- layout ------------------------------------------------------------------------------------------------------

func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	_head_at = Vector2(x, ui.my + 18.0)
	_b_mine.rect = Rect2(x + w - 190.0, _head_at.y, 190.0, float(UiKit.T_TITLE))
	var top := _head_at.y + UiKit.T_TITLE + 18.0
	var bar_y := cv.y - ui.inset_bottom - UiKit.MARGIN - BTN
	var pic := minf((bar_y - top) * STAGE_PART, STAGE_HI)
	_stage_r = Rect2(x, top, w, pic)
	_stage.position = _stage_r.position + Vector2(3.0, 3.0)        # (inside the tile's rounded corners)
	_stage.size = _stage_r.size - Vector2(6.0, 6.0)
	var cell := (w - GAP * float(COLS - 1)) / float(COLS)
	var tab_y := _stage_r.end.y + 14.0
	for s in _b_tabs.size():
		_b_tabs[s].rect = Rect2(x + (cell + GAP) * float(s), tab_y, cell, TAB_H)
		_b_tabs[s].set_label("%s %d/%d" % [Skins.SLOT_NAME[s], Skins.owned_of(s), Skins.of(s).size() - 1])
	var y := tab_y + TAB_H + 14.0
	var tall := _lay_tiles(cell)
	_sheet.lay(Rect2(x - 4.0, y, w + 8.0, bar_y - 14.0 - y), tall)
	var cw := floorf(w * CLOSE_PART)
	_b_close.rect = Rect2(x, bar_y, cw, BTN)
	_b_act.rect = Rect2(x + cw + GAP, bar_y, w - cw - GAP, BTN)
	_say_pick()


## The tiles of the open tab. Returns how tall their sheet is. (Its edges lie 4 px outside the tiles: the bold frame of
## the chosen one.)
func _lay_tiles(cell: float) -> float:
	_tiles.clear()
	for id in Skins.of(_slot):
		var mine := Skins.owns(id)
		if _mine and not mine:
			continue
		var n := _tiles.size()
		var ti := Tile.new()
		ti.id = id
		ti.r = Rect2(4.0 + (cell + GAP) * float(n % COLS), 4.0 + (TILE_H + GAP) * float(n / COLS), cell, TILE_H)
		ti.word = Skins.name_of(id)
		ti.fs = UiKit.fit(ti.word, UiKit.T_CAP, cell - 12.0, false, 20)
		ti.w = UiKit.tw(ti.word, ti.fs, false)
		ti.price = _price(id)
		if id != &"" and ti.price.is_empty():
			ti.sub = Rarity.name_of(Skins.grade_of(id)) if mine else Skins.where(id)
			ti.sub_w = UiKit.tw(ti.sub, 20, false)
		if _slot == Skins.BODY:
			var only: Array[StringName] = [&"", &"", &"", &""]
			only[Skins.BODY] = id
			ti.dress = SkinLook.Dress.new(only)
		_tiles.append(ti)
	return 8.0 + (TILE_H + GAP) * float(ceili(float(_tiles.size()) / float(COLS))) - GAP


## The chosen skin's row comes into sight (a tab was opened).
func _seek() -> void:
	_sheet.to_top()
	for ti in _tiles:
		if ti.id == _pick and ti.r.end.y > _sheet.size.y:
			_sheet.at(ti.r.position.y - (_sheet.size.y - TILE_H) * 0.5)


# --- input ------------------------------------------------------------------------------------------------------

func touch(index: int, pos: Vector2, pressed: bool) -> void:
	_touch = index
	if _sheet.holds(index) and not pressed:
		var down := _sheet.let_go(pos)
		if down >= 0.0:
			for ti in _tiles:
				if ti.r.has_point(Vector2(pos.x - _sheet.position.x, down)):
					_choose(ti.id)
					return
		return
	if pressed and t < _calm and _b_act.hit(pos):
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
	if _sheet.grab(_touch, pos):
		return
	if _stage_r.has_point(pos):
		_running = not _running
		_left = RUN_S[_slot] if _running else STAND_S[_slot]


func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.open_title()
			return
		&"act":
			_act()
		&"mine":
			_mine = not _mine
			_b_mine.set_toggle(_mine)
			layout()
			_seek()
		_:
			_open_tab(int(String(id).substr(3)))
			layout()
			_seek()
	touch_anim(0.25)


func back() -> bool:
	ui.open_title()
	return true


# --- every frame --------------------------------------------------------------------------------------------------

## How the open tab looks at him: x, y = where on the stage (parts of its size) the point of him stands that is
## z px over his feet, w = his scale.
func _view() -> Vector4:
	var h := _stage_r.size.y
	match _slot:
		Skins.FACE:
			return Vector4(0.52, 0.58, 86.0, clampf(h / 78.0, 3.4, 7.0))
		Skins.SHOES:
			return Vector4(0.56, 0.9, 0.0, clampf(h * 0.86 / Rig.BODY_H, 2.3, 4.6))
		Skins.TRAIL:
			return Vector4(0.72, 0.86, 0.0, clampf(h * 0.6 / Rig.BODY_H, 1.8, 3.2))
	return Vector4(0.56, 0.88, 0.0, clampf(h * 0.76 / Rig.BODY_H, 2.0, 4.2))


func tick(dt: float) -> void:
	var miss := Brush.missed           # (the page takes the word from it)
	super.tick(dt)
	_clock += dt
	_pop_t += dt
	_stage.visible = t > 0.06
	_sheet.visible = _stage.visible
	if miss:
		_sheet.again()
	if _sheet.run(dt):
		touch_anim(0.05)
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
	runs = v > 0.0 or _pop_t < POP or (_trail != null and _trail.alive())
	_cam = _cam.lerp(_view(), 1.0 - exp(-dt * 13.0))
	_stage.queue_redraw()


# --- drawing --------------------------------------------------------------------------------------------------------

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
	# the words lie over him: the trail runs past under them
	var p := Vector2(PAD, PAD - 2.0) - Vector2(3.0, 3.0)
	UiKit.text(ci, p.x, p.y, _name, UiKit.T_NAME, UiKit.INK, false)
	p.y += UiKit.T_NAME + 14.0
	if _pick != &"":
		p.x += Rarity.chip(ci, p.x, p.y, Skins.grade_of(_pick)) + 12.0
	UiKit.text(ci, p.x, p.y + 6.0, _where, _where_fs, UiKit.GREY, false)


func _draw() -> void:
	wash()
	UiKit.sign(self, _head_at.x, _head_at.y, "꾸미기", UiKit.T_TITLE, UiKit.INK)
	UiKit.tile(self, _stage_r, UiKit.SOFT, UiKit.RADIUS)
	_sheet.draw_bar(self)
	draw_buttons()
	if not _cost.is_empty():
		var c := _b_act.rect.get_center()
		_draw_price(self, c.x - _b_act.rect.size.y * 0.12, c.y - 18.0, _cost, 36, UiKit.PAPER)


func _draw_tiles(ci: CanvasItem) -> void:
	var worn := Skins.worn(_slot)
	for ti in _tiles:
		var r := ti.r
		var grade := Skins.grade_of(ti.id)
		var mine := Skins.owns(ti.id)
		var chosen := ti.id == _pick
		var mid := r.get_center().x
		UiKit.tile(ci, r, UiKit.SOFT if ti.id == &"" else (Rarity.tint(grade, 0.13) if mine else UiKit.PAPER), UiKit.RADIUS_S)
		if ti.id != &"" or chosen:
			Rarity.frame(ci, r, grade, UiKit.LINE_BOLD if chosen else UiKit.LINE, UiKit.RADIUS_S)
		_picture(ci, ti, Rect2(mid - PIC * 0.5, r.position.y + 12.0, PIC, PIC))
		UiKit.text(ci, mid, r.end.y - 53.0 + float(UiKit.T_CAP - ti.fs) * 0.5, ti.word, ti.fs, UiKit.INK, false, UiKit.C, ti.w)
		if not ti.price.is_empty():
			_draw_price(ci, mid, r.end.y - 28.0, ti.price, 20, UiKit.GREY)
		elif ti.sub != "":
			UiKit.text(ci, mid, r.end.y - 28.0, ti.sub, 20, Rarity.ink(grade) if mine else UiKit.GREY, false, UiKit.C, ti.sub_w)
		if ti.id != &"":
			Rarity.gem(ci, r.position + Vector2(19.0, 19.0), 20.0, grade)
		var mark := Vector2(r.end.x - 21.0, r.position.y + 21.0)
		if ti.id == worn:
			UiKit.check(ci, mark, 13.0, UiKit.INK)
		elif not mine:
			UiKit.lock(ci, mark, 0.9, UiKit.INK)


func _picture(ci: CanvasItem, ti: Tile, r: Rect2) -> void:
	if _slot == Skins.BODY:
		var s := r.size.y / 108.0
		UiKit.figure(ci, _hero, _still, Vector2(r.get_center().x, r.end.y - 2.0), s, 1.0, null, ti.dress)
		return
	if ti.id == &"":
		# nothing on: an empty place
		var c := r.get_center()
		var rr := r.size.y * 0.3
		Ink.ring(ci, c, rr, 3.0, UiKit.INK)
		Ink.stroke(ci, c + Vector2(-0.7, 0.7) * rr, c + Vector2(0.7, -0.7) * rr, 3.0, UiKit.INK)
		return
	match _slot:
		Skins.FACE:
			SkinFaces.icon(ci, ti.id, r, -1.0)
		Skins.SHOES:
			SkinShoes.icon(ci, ti.id, r, -1.0)
		Skins.TRAIL:
			WalkTrail.icon(ci, ti.id, r, -1.0)
