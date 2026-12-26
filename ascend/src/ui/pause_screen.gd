extends UiScreen
## Pause. One plain panel resting at the bottom of the screen, where the thumb is:
##     ╭──────────────────────────────╮
##     │ 일시정지                       │
##     │ 소리                      (●) │
##     │ 진동                      (●) │
##     │ ( 다시 시작 ) ( 타이틀로 )      │
##     │ (          계속           )   │
##     ╰──────────────────────────────╯
## 다시 시작 and 타이틀로 throw the run away, so each asks once before it does.
## Android back / Esc = 계속.

const GAP := 12.0
const PAD := 28.0                  # panel edge → its content
const ROW_H := 76.0                # a setting's row
const BTN := 88.0                  # buttons inside the panel

var _mode: StringName = &"menu"        # &"menu" | &"restart" | &"title"
var _mode_t: float = 0.0
var _head: String = "일시정지"
var _head_at := Vector2.ZERO
var _panel := Rect2()
var _rule_y: float = 0.0
var _b_sound: UiKit.Btn
var _b_haptic: UiKit.Btn
var _b_restart: UiKit.Btn
var _b_title: UiKit.Btn
var _b_resume: UiKit.Btn
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn


func setup() -> void:
	_b_sound = add_button(&"sound", "소리", UiKit.Btn.ROW)
	_b_haptic = add_button(&"haptic", "진동", UiKit.Btn.ROW)
	_b_restart = add_button(&"restart", "다시 시작")
	_b_title = add_button(&"title", "타이틀로")
	_b_resume = add_button(&"resume", "계속", UiKit.Btn.SOLID)
	_b_no = add_button(&"no", "취소")
	_b_yes = add_button(&"yes", "다시 시작", UiKit.Btn.SOLID)
	_sync()


func _sync() -> void:
	_b_sound.set_toggle(Save.sound)
	_b_haptic.set_toggle(Save.haptic)
	var menu := _mode == &"menu"
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_restart, _b_title, _b_resume]:
		b.shown = menu
	_b_no.shown = not menu
	_b_yes.shown = not menu
	if _mode == &"restart":
		_head = "다시 시작할까요?"
		_b_yes.set_label("다시 시작")
	elif _mode == &"title":
		_head = "타이틀로 나갈까요?"
		_b_yes.set_label("나가기")
	else:
		_head = "일시정지"


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := col.x + PAD
	var w := col.y - PAD * 2.0
	var half := (w - GAP) * 0.5
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	var y := bottom - PAD - BTN
	_b_resume.rect = Rect2(x, y, w, BTN)
	_b_no.rect = Rect2(x, y, half, BTN)
	_b_yes.rect = Rect2(x + half + GAP, y, half, BTN)
	_rule_y = -1.0
	if _mode == &"menu":
		y -= BTN + GAP
		_b_restart.rect = Rect2(x, y, half, BTN)
		_b_title.rect = Rect2(x + half + GAP, y, half, BTN)
		y -= ROW_H + 20.0
		_b_haptic.rect = Rect2(x, y, w, ROW_H)
		_rule_y = y
		y -= ROW_H
		_b_sound.rect = Rect2(x, y, w, ROW_H)
	y -= 20.0 + UiKit.T_TITLE
	_head_at = Vector2(x, y)
	_panel = Rect2(col.x, y - PAD - 4.0, col.y, bottom - (y - PAD - 4.0))


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	for b in buttons:
		b.born = 0.0


func pressed_button(id: StringName) -> void:
	match id:
		&"resume":
			ui.resume()
		&"sound":
			Save.set_sound(not Save.sound)
			Sfx.play(&"ui_tap", 0.6)
			_sync()
		&"haptic":
			Save.set_haptic(not Save.haptic)
			G.haptic(2)
			_sync()
		&"restart", &"title":
			_enter(id)
		&"no":
			_enter(&"menu")
		&"yes":
			Sfx.play(&"ui_confirm")
			if _mode == &"restart":
				ui.restart()
			else:
				ui.go_title()
	touch_anim(0.2)


func _enter(mode: StringName) -> void:
	_mode = mode
	_mode_t = t
	_sync()
	layout()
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
	UiKit.panel(self, _panel)
	var e := UiKit.out(UiKit.prog(t, _mode_t, 0.1))
	UiKit.text(self, _head_at.x - 10.0 * (1.0 - e), _head_at.y, _head, UiKit.T_TITLE, UiKit.a(UiKit.INK, e), false)
	if _rule_y > 0.0:
		UiKit.rule(self, _b_sound.rect.position.x, _b_sound.rect.end.x, _rule_y, UiKit.FAINT, 2.0)
	draw_buttons()
