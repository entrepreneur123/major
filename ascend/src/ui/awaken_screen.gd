extends UiScreen
## Awakening title card (stage 13). The cinematic itself happens in the world
## (job.awaken_cinematic); this is its title: one line across the screen — the court's midline —
## the job's "… 각성" above it, the awakened name in the biggest type of the game below it, one
## sentence. Tap anywhere: the card splits along the line like a pair of doors and the cinematic
## plays behind it. No hold, no meter.

const NAME_MAX := 240              # the awakened name is as big as the column allows, up to this
const OPEN_TIME := 0.18            # the doors

var _job: Job = null
var _on_done: Callable = Callable()
var _label: String = "각성"
var _label_w: float = 0.0
var _name: String = ""
var _name_fs: int = NAME_MAX
var _name_w: float = 0.0
var _line := PackedStringArray()
var _line_w := PackedFloat32Array()
var _hint_w: float = 0.0
var _mid_y: float = 560.0
var _cx: float = 360.0
var _leaving: bool = false
var _leave_t: float = 0.0


func setup(job: Job, on_done: Callable) -> void:
	_job = job
	_on_done = on_done
	if job != null:
		_name = job.awaken_name if job.awaken_name != "" else job.name
		if job.awaken_title != "":
			_label = job.awaken_title
		elif job.name != "":
			_label = "%s 각성" % job.name


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_cx = cv.x * 0.5
	_mid_y = roundf(cv.y * 0.42)
	_name_fs = UiKit.fit(_name, NAME_MAX, col.y, true, UiKit.T_HEAD)
	_name_w = UiKit.tw(_name, _name_fs, true)
	_label_w = UiKit.tw(_label, UiKit.T_NAME, true)
	_line = UiKit.lines_of(_job.awaken_tagline if _job != null else "", UiKit.T_BODY, col.y, false, 2)
	_line_w.resize(_line.size())
	for i in _line.size():
		_line_w[i] = UiKit.tw(_line[i], UiKit.T_BODY, false)
	_hint_w = UiKit.tw("화면을 눌러 계속", UiKit.T_CAP, false)


func opened() -> void:
	lock_until = 0.4
	anim_until = 0.9
	Sfx.play(&"ui_ready")
	G.haptic(2)


func tapped(_pos: Vector2) -> void:
	_go()


func key(code: int) -> void:
	if t >= lock_until and (code == KEY_ENTER or code == KEY_SPACE):
		_go()


func back() -> bool:
	if t >= lock_until:
		_go()
	return true


func _go() -> void:
	if _leaving:
		return
	_leaving = true
	lock_until = INF
	Sfx.play(&"ui_confirm")
	G.haptic(3)
	touch_anim(OPEN_TIME + 0.1)
	if _on_done.is_valid():
		_on_done.call()               # the world starts its cinematic behind the opening doors


func tick(dt: float) -> void:
	super.tick(dt)
	if _leaving:
		_leave_t += dt
		if _leave_t >= OPEN_TIME and ui != null and ui.screen == self:
			ui.close_screen()


func _draw() -> void:
	var cv := canvas()
	var sheet := UiKit.a(UiKit.PAPER, UiKit.prog(t, 0.0, 0.1))
	var gap := UiKit.leave(UiKit.prog(_leave_t, 0.0, OPEN_TIME)) * (cv.y * 0.6) if _leaving else 0.0
	# the name lands hard: everything jolts for a few frames
	var jolt := 0.0
	var since := t - 0.2
	if since > 0.0 and since < 0.14:
		jolt = sin(since * 95.0) * 7.0 * (1.0 - since / 0.14)
	var up := _mid_y - gap + jolt
	var dn := _mid_y + gap + jolt
	UiKit.fill(self, Rect2(0.0, -40.0, cv.x, up + 40.0), sheet)
	UiKit.fill(self, Rect2(0.0, dn, cv.x, cv.y - dn + 40.0), sheet)
	# the line: drawn from the centre outwards, one stroke on each door
	var reach := cv.x * 0.5 * UiKit.out(UiKit.prog(t, 0.04, 0.14))
	UiKit.fill(self, Rect2(_cx - reach, up - UiKit.LINE, reach * 2.0, UiKit.LINE), UiKit.INK)
	UiKit.fill(self, Rect2(_cx - reach, dn, reach * 2.0, UiKit.LINE), UiKit.INK)
	# upper door: whose awakening
	if t >= 0.1:
		var le := UiKit.out(UiKit.prog(t, 0.1, 0.1))
		UiKit.text(self, _cx, up - UiKit.LINE - 28.0 - UiKit.T_NAME + 10.0 * (1.0 - le), _label, UiKit.T_NAME, UiKit.INK, true, UiKit.C, _label_w)
	# lower door: the name, stamped
	if t >= 0.12:
		var u := UiKit.prog(t, 0.12, 0.1)
		var s := lerpf(1.7, 1.0, UiKit.leave(u))
		var top := dn + UiKit.LINE + 36.0
		draw_set_transform(Vector2(_cx, top + _name_fs * 0.5), 0.0, Vector2(s, s))
		UiKit.text(self, 0.0, -_name_fs * 0.5, _name, _name_fs, UiKit.INK, true, UiKit.C, _name_w)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if t >= 0.26:
			var y := top + _name_fs + 28.0
			for i in _line.size():
				UiKit.text(self, _cx, y, _line[i], UiKit.T_BODY, UiKit.INK, false, UiKit.C, _line_w[i])
				y += UiKit.T_BODY * 1.35
	if t >= 0.6 and not _leaving:
		UiKit.text(self, _cx, cv.y - ui.inset_bottom - UiKit.MARGIN - UiKit.T_CAP + gap, "화면을 눌러 계속", UiKit.T_CAP, UiKit.GREY, false, UiKit.C, _hint_w)
