extends UiScreen
## Title. The field is already there with the bare stick figure idling on its mark (the world draws
## it); this screen only adds the game's name where the formation will stand, the best record in
## small type, and 시작. One tap anywhere and you are playing — on the same field, with no transition
## in between.

const NAME := "ASCEND"

var _name_fs: int = UiKit.T_HUGE
var _name_w: float = 0.0
var _name_at := Vector2.ZERO
var _best: String = ""
var _best_w: float = 0.0
var _btn: UiKit.Btn
var _started: bool = false


func setup() -> void:
	_btn = add_button(&"start", "시작", UiKit.Btn.SOLID)
	_btn.born = 0.12


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	# the name sits where the enemy formation will stand (authored court point (0, −230), wherever
	# the screen puts it); the bare figure idles on its mark in the bottom half
	_name_fs = UiKit.fit(NAME, UiKit.T_HUGE, col.y - 48.0, true, UiKit.T_HEAD)
	_name_w = UiKit.tw(NAME, _name_fs, true)
	_name_at = Vector2(cv.x * 0.5, Cfg.to_canvas(Cfg.place(Vector2(0.0, -230.0))).y - _name_fs * 0.5)
	_best = ""
	if Save.best_stage > 0:
		_best = "최고 기록  스테이지 %d" % Save.best_stage
	_best_w = UiKit.tw(_best, UiKit.T_CAP, false)
	var bw := minf(320.0, col.y)
	# 시작 sits where the skill buttons will be
	var by := cv.y - ui.inset_bottom - Cfg.ctrl_zone(ui.ctrl_scale) * 0.5 - UiKit.BTN_H * 0.5
	_btn.rect = Rect2(cv.x * 0.5 - bw * 0.5, by, bw, UiKit.BTN_H)


func opened() -> void:
	lock_until = 0.15
	anim_until = 0.4


func tapped(_pos: Vector2) -> void:
	_start()


func pressed_button(_id: StringName) -> void:
	_start()


func key(code: int) -> void:
	if code == KEY_ENTER or code == KEY_SPACE:
		_start()


## Android back on the title leaves the app.
func back() -> bool:
	Save.write()
	get_tree().quit()
	return true


func _start() -> void:
	if _started:
		return
	_started = true
	Sfx.play(&"ui_confirm")
	G.haptic(1)
	ui.start_game()


func _draw() -> void:
	var u := UiKit.prog(t, 0.0, UiKit.DUR_IN)
	var s := lerpf(1.25, 1.0, UiKit.pop(u))
	draw_set_transform(Vector2(_name_at.x, _name_at.y + _name_fs * 0.5), 0.0, Vector2(s, s))
	UiKit.text(self, 0.0, -_name_fs * 0.5, NAME, _name_fs, UiKit.INK, true, UiKit.C, _name_w)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _best != "" and t >= 0.1:
		UiKit.text(self, _name_at.x, _name_at.y + _name_fs + 12.0, _best, UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _best_w)
	draw_buttons()
