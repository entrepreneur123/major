extends UiScreen
## Title. The field is already there with the bare figure standing on its mark (the world draws him);
## this screen only sets the game's name above him — large, calm, widely spaced — the best record in
## small type under it, and "터치해서 시작" where the thumb rests. Nothing else. One tap anywhere and
## you are playing, on the same field, with no transition in between.

const NAME := "ASCEND"
const HINT := "터치해서 시작"
const NAME_MAX := 104            # the name's size on a phone (it is fitted to the column)
const TRACK := 0.16              # letter spacing of the name, as a part of its size

var _name_fs: int = NAME_MAX
var _name_at := Vector2.ZERO
var _best: String = ""
var _best_w: float = 0.0
var _hint_w: float = 0.0
var _hint_y: float = 0.0
var _started: bool = false


func setup() -> void:
	live = true                   # the hint breathes


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	# the name sits where the enemy formation will stand (authored court point (0, −230), wherever
	# the screen puts it); the bare figure stands on his mark in the bottom half
	_name_fs = NAME_MAX
	while _name_fs > UiKit.T_HEAD and UiKit.tracked_w(NAME, _name_fs, _name_fs * TRACK, false) > col.y - 72.0:
		_name_fs -= 2
	_name_at = Vector2(cv.x * 0.5, Cfg.to_canvas(Cfg.place(Vector2(0.0, -230.0))).y - _name_fs * 0.5)
	_best = ""
	if Save.best_stage > 0:
		# Save.best_stage counts CLEARED rounds; the result page shows the round the hero REACHED
		# (one more), and the record under the name says the same number as that page did
		_best = "최고 기록  %s %d" % [UiKit.ROUND_WORD, Save.best_stage + 1]
	_best_w = UiKit.tw(_best, UiKit.T_CAP, false)
	_hint_w = UiKit.tw(HINT, UiKit.T_BODY, false)
	# the hint rests where the skill buttons will be
	_hint_y = cv.y - ui.inset_bottom - Cfg.ctrl_zone(ui.ctrl_scale) * 0.5 - UiKit.T_BODY * 0.5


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
	var e := UiKit.out(UiKit.prog(t, 0.0, 0.22))
	# the name settles into place: its letters close up the last little bit
	var track := _name_fs * (TRACK + 0.05 * (1.0 - e))
	UiKit.text_tracked(self, _name_at.x, _name_at.y, NAME, _name_fs, UiKit.a(UiKit.INK, e), track, false)
	if _best != "" and t >= 0.12:
		UiKit.text(self, _name_at.x, _name_at.y + _name_fs + 20.0, _best, UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _best_w)
	if t >= 0.3:
		var breath := 0.5 + 0.5 * sin((t - 0.3) * 2.6 - PI * 0.5)
		UiKit.text(self, _name_at.x, _hint_y, HINT, UiKit.T_BODY, UiKit.a(UiKit.GREY, lerpf(1.0, 0.5, breath) * UiKit.prog(t, 0.3, 0.2)), false, UiKit.C, _hint_w)
