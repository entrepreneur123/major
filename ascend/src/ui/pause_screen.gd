extends UiScreen
## Pause: a page of its own. What the player stopped to look at comes first — the hero's sheet
## (StatSheet: every number, every effect picked so far; a tap opens an effect in full) — then the five
## switches, then the ways out, at the bottom where the thumb is:
##
##     일시정지                          ( 딜량 )      what did the damage: TallyPage
##     ╭ 사슬꾼 [프리즘] ────────── 랜드 1 · 스테이지 7 ╮
##     │ 체력 83 / 105   공격력 11.6   공격 속도 ×1.30 │
##     │ …                                          │
##     │ 획득 효과 6                                 │
##     │ [pic] [pic] [pic×2] …                      │
##     ╰────────────────────────────────────────────╯
##     소리  끔 작게 크게   진동               (●)
##     번쩍임·흔들림 줄이기 (○)  절전 (30프레임)     (○)
##     스킬 버튼 좌우 바꾸기                         (○)
##     ( 다시 하기 ) ( 저장하고 나가기 )
##     (            계속             )
##
## 저장하고 나가기 keeps the run (Director.save_on_leave): the home screen offers 이어하기, which goes on in
## the middle of the fight that was left. 다시 하기 throws the run away, so it asks once.
## Android back / Esc = 계속.

const GAP := 12.0
const ROW_H := UiKit.TOUCH         # a switch's row (no lower: the one above would take its touches)
const BTN := 88.0
const PAD := 28.0                  # the confirm panel's inner margin

var _mode: StringName = &"menu"        # &"menu" | &"restart"
var _mode_t: float = 0.0
var _head_at := Vector2.ZERO
var _col := Vector2(32.0, 656.0)
var _sheet: StatSheet.Block = null
var _sheet_on: bool = false
var _rules: PackedFloat32Array = PackedFloat32Array()
var _panel := Rect2()
var _ask_at := Vector2.ZERO
var _can_save: bool = false
var _warn: String = ""                # the run cannot be stored: said here, where he can still make room
var _warn_y: float = 0.0
var _b_sound: UiKit.Btn
var _b_haptic: UiKit.Btn
var _b_saver: UiKit.Btn
var _b_calm: UiKit.Btn
var _b_swap: UiKit.Btn
var _b_restart: UiKit.Btn
var _b_quit: UiKit.Btn
var _b_resume: UiKit.Btn
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn
var _b_tally: UiKit.Btn


func setup() -> void:
	_b_sound = add_button(&"sound", "소리", UiKit.Btn.ROW)
	_b_sound.steps = Save.SOUND_WORD
	_b_haptic = add_button(&"haptic", "진동", UiKit.Btn.ROW)
	_b_saver = add_button(&"saver", "절전 (30프레임)", UiKit.Btn.ROW)
	_b_calm = add_button(&"calm", "번쩍임·흔들림 줄이기", UiKit.Btn.ROW)
	_b_swap = add_button(&"swap", "스킬 버튼 좌우 바꾸기", UiKit.Btn.ROW)
	_can_save = G.dir != null and G.dir.can_save()
	_warn = Ui.NO_ROOM if Save.run_unsaved() else ""
	_b_restart = add_button(&"restart", "다시 하기")
	_b_quit = add_button(&"quit", "저장하고 나가기" if _can_save else "나가기")
	_b_resume = add_button(&"resume", "계속", UiKit.Btn.SOLID)
	_b_no = add_button(&"no", "취소")
	_b_yes = add_button(&"yes", "다시 하기", UiKit.Btn.SOLID)
	_b_tally = add_button(&"tally", "딜량")
	_b_tally.fs = UiKit.T_BODY
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap]:
		b.fs = UiKit.T_BODY
	for b: UiKit.Btn in [_b_restart, _b_quit]:
		b.fs = UiKit.T_BODY + 2
	if G.player != null and G.dir != null:
		_sheet = StatSheet.Block.new()
		_sheet.named = true
		_sheet.roomy()
		_sheet.note = "%s · %s %d" % [Land.label(Land.cur), UiKit.ROUND_WORD, G.dir.shown_stage()]
		_sheet.read(G.player, G.dir.picks)
	_sync()


func _sync() -> void:
	_b_sound.step = Save.sound_step()
	_b_haptic.set_toggle(Save.haptic)
	_b_saver.set_toggle(Save.saver)
	_b_calm.set_toggle(Save.reduce_fx)
	_b_swap.set_toggle(Save.hint_seen("pad_mirror"))
	var menu := _mode == &"menu"
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap, _b_restart, _b_quit, _b_resume]:
		b.shown = menu                # the question takes their place
	_b_tally.shown = menu and TallyPage.has_any()
	_b_no.shown = not menu
	_b_yes.shown = not menu


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	var half := (w - GAP) * 0.5
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	var y := bottom - BTN
	_b_resume.rect = Rect2(x, y, w, BTN)
	y -= BTN + GAP
	_b_restart.rect = Rect2(x, y, half, BTN)
	_b_quit.rect = Rect2(x + half + GAP, y, half, BTN)
	y -= 20.0
	if _warn != "":
		y -= UiKit.T_CAP + 6.0
		_warn_y = y + 6.0
	_rules.clear()
	y -= ROW_H
	_b_swap.rect = Rect2(x + 6.0, y, w - 12.0, ROW_H)
	_rules.append(y)
	for pair: Array in [[_b_calm, _b_saver], [_b_sound, _b_haptic]]:
		y -= ROW_H
		(pair[0] as UiKit.Btn).rect = Rect2(x + 6.0, y, half - 18.0, ROW_H)
		(pair[1] as UiKit.Btn).rect = Rect2(x + half + GAP + 12.0, y, half - 18.0, ROW_H)
		_rules.append(y)
	var top := ui.my + 18.0
	_head_at = Vector2(x, top)
	_b_tally.rect = Rect2(x + w - 124.0, top - 7.0, 124.0, 60.0)
	var sheet_y := top + UiKit.T_TITLE + 22.0
	var room := y - 16.0 - sheet_y
	_sheet_on = false
	if _sheet != null:
		# every number and every effect, in the roomiest form that holds them all; on a short screen
		# the numbers go three to a row before a row of effects is given up (the last cell of a list
		# that is cut turns its page)
		var want := mini(_sheet.rows_needed(w), 3)
		for rows: int in [3, 2, 1, 0]:
			if rows > want or _sheet_on:
				continue
			for roomy: bool in [true, false]:
				if _sheet_on:
					continue
				if roomy:
					_sheet.roomy()
				else:
					_sheet.tight()
				if _sheet.height(StatSheet.FULL, rows) <= room:
					_sheet.place(x, sheet_y, w, StatSheet.FULL, rows)
					_sheet_on = true
	# the confirm panel rests where the buttons are
	var ph := PAD + UiKit.T_NAME + 14.0 + UiKit.T_BODY + 26.0 + BTN + PAD
	_panel = Rect2(x, bottom - ph, w, ph)
	_ask_at = _panel.position + Vector2(PAD, PAD)
	_b_no.rect = Rect2(x + PAD, _panel.end.y - PAD - BTN, (w - PAD * 2.0 - GAP) * 0.5, BTN)
	_b_yes.rect = Rect2(_b_no.rect.end.x + GAP, _b_no.rect.position.y, _b_no.rect.size.x, BTN)


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	for b in buttons:
		b.born = 0.0


func tapped(pos: Vector2) -> void:
	if _mode != &"menu" or not _sheet_on:
		return
	if _sheet.tap(pos):
		Sfx.play(&"ui_tap", 0.5)
		touch_anim(0.15)
	elif _sheet.at(pos) >= 0:
		PickDetail.open(self, _sheet.items, _sheet.at(pos))


func pressed_button(id: StringName) -> void:
	match id:
		&"resume":
			ui.resume()
		&"tally":
			TallyPage.open(ui, self)
		&"sound":
			Save.set_sound_step(posmod(Save.sound_step() - 1, 3))
			Sfx.play(&"ui_tap", 0.6)
			_sync()
		&"haptic":
			Save.set_haptic(not Save.haptic)
			G.haptic(2)
			_sync()
		&"saver":
			Save.set_saver(not Save.saver)
			_sync()
		&"calm":
			Save.set_calm(not Save.reduce_fx)
			_sync()
		&"swap":
			ui.pad.call("set_mirrored", not Save.hint_seen("pad_mirror"))
			_sync()
		&"restart":
			_enter(&"restart")
		&"quit":
			Sfx.play(&"ui_confirm")
			ui.save_and_quit()
		&"no":
			_enter(&"menu")
		&"yes":
			Sfx.play(&"ui_confirm")
			ui.restart()
	touch_anim(0.2)


func _enter(mode: StringName) -> void:
	_mode = mode
	_mode_t = t
	_sync()
	touch_anim(0.3)


func key(code: int) -> void:
	if code == KEY_ENTER or code == KEY_SPACE:
		if _mode == &"menu":
			ui.resume()


func back() -> bool:
	if _mode == &"menu":
		ui.resume()
	else:
		_enter(&"menu")
	return true


func _draw() -> void:
	wash()
	UiKit.sign(self, _head_at.x, _head_at.y, "일시정지", UiKit.T_TITLE, UiKit.INK)
	if _sheet_on:
		_sheet.draw(self)
	if _mode == &"menu":
		for i in _rules.size():
			if i < _rules.size() - 1:
				UiKit.rule(self, _col.x + 6.0, _col.x + _col.y - 6.0, _rules[i], UiKit.FAINT, 2.0)
		if _warn != "":
			UiKit.text(self, _col.x + _col.y * 0.5, _warn_y, _warn, UiKit.T_CAP, UiKit.INK, false, UiKit.C)
		draw_buttons()
	else:
		# the question, where the buttons were
		var e := UiKit.out(UiKit.prog(t, _mode_t, 0.12))
		var r := Rect2(_panel.position + Vector2(0.0, 18.0 * (1.0 - e)), _panel.size)
		UiKit.panel(self, r)
		UiKit.text(self, _ask_at.x, _ask_at.y + 18.0 * (1.0 - e), "처음부터 다시 할까요?", UiKit.T_NAME, UiKit.INK, false)
		UiKit.text(self, _ask_at.x, _ask_at.y + UiKit.T_NAME + 14.0 + 18.0 * (1.0 - e), "지금까지의 진행은 사라집니다", UiKit.T_BODY, UiKit.GREY, false)
		_b_no.paint(self, t)
		_b_yes.paint(self, t)
