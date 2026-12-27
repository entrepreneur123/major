extends UiScreen
## Awakening (round 13). The cinematic itself happens in the world (job.awaken_cinematic); this is
## the quiet page before it — ink, white, grey and the job's ONE accent:
##
##            사슬꾼 각성               small, grey
##             [ figure ]              the awakened hero, standing (the game's own figure)
##              유성추                  the awakened name, large
##               ───                   one short stroke in the job's accent
##     반대쪽 끝에도 추가 달린다 …        one sentence
##
##            터치해서 각성             where the thumb is
##
## Tap anywhere: the page clears in a moment and the cinematic plays. No hold, no meter.

const NAME_MAX := 88               # the awakened name
const OPEN_TIME := 0.16            # the page clears
const HINT := "터치해서 각성"

var _job: Job = null
var _job_id: StringName = &""
var _accent: Color = UiKit.INK
var _on_done: Callable = Callable()
var _label: String = "각성"
var _label_w: float = 0.0
var _name: String = ""
var _name_fs: int = NAME_MAX
var _name_w: float = 0.0
var _line := PackedStringArray()
var _line_w := PackedFloat32Array()
var _hint_w: float = 0.0
var _cx: float = 360.0
var _fig_y: float = 600.0          # the figure's feet
var _fig_s: float = 2.4
var _leaving: bool = false
var _leave_t: float = 0.0


func setup(job: Job, on_done: Callable) -> void:
	_job = job
	_on_done = on_done
	live = true                    # the figure breathes
	if job != null:
		_job_id = job.id
		_accent = CardArt.accent_of(job.id)
		_name = job.awaken_name if job.awaken_name != "" else job.name
		if job.awaken_title != "":
			_label = job.awaken_title
		elif job.name != "":
			_label = "%s 각성" % job.name


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	_cx = cv.x * 0.5
	_name_fs = UiKit.fit(_name, NAME_MAX, col.y - 48.0, false, UiKit.T_HEAD)
	_name_w = UiKit.tw(_name, _name_fs, false)
	_label_w = UiKit.tw(_label, UiKit.T_BODY, false)
	_line = UiKit.lines_of(_job.awaken_tagline if _job != null else "", UiKit.T_BODY, col.y - 48.0, false, 2)
	_line_w.resize(_line.size())
	for i in _line.size():
		_line_w[i] = UiKit.tw(_line[i], UiKit.T_BODY, false)
	_hint_w = UiKit.tw(HINT, UiKit.T_BODY, false)
	# the block (label, figure, name, stroke, sentence) sits a little above the middle
	_fig_s = clampf(cv.y / 580.0, 2.0, 2.7)
	_fig_y = roundf(cv.y * 0.44)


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
	if t >= lock_until and not _leaving:
		if G.dir != null and G.dir.before_first_fight():
			ui.save_and_quit()            # (as on the card screens before it: no fight has begun, and the run waits at this page)
		else:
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
		_on_done.call()               # the world starts its cinematic behind the clearing page


func tick(dt: float) -> void:
	super.tick(dt)
	if _leaving:
		_leave_t += dt
		if _leave_t >= OPEN_TIME and ui != null and ui.screen == self:
			ui.close_screen()


func _draw() -> void:
	var cv := canvas()
	var gone := UiKit.leave(UiKit.prog(_leave_t, 0.0, OPEN_TIME)) if _leaving else 0.0
	var alpha := 1.0 - gone
	UiKit.fill(self, Rect2(Vector2.ZERO, cv), UiKit.a(UiKit.PAPER, UiKit.prog(t, 0.0, 0.1) * alpha))
	if _leaving:
		return                        # the words and the figure are gone at once; only the sheet clears
	# whose awakening
	var le := UiKit.out(UiKit.prog(t, 0.06, 0.14))
	# the tallest awakened figure (the head cook under his hat) is about 140 px at scale 1
	var fig_h := 140.0 * _fig_s
	UiKit.text(self, _cx, _fig_y - fig_h - 24.0 - UiKit.T_BODY + 8.0 * (1.0 - le), _label, UiKit.T_BODY, UiKit.a(UiKit.GREY, le), false, UiKit.C, _label_w)
	# the awakened hero
	if t >= 0.08 and _job_id != &"":
		var fe := UiKit.pop(UiKit.prog(t, 0.08, 0.16))
		CardArt.figure(self, _job_id, Vector2(_cx - 6.0 * _fig_s, _fig_y), _fig_s * (0.9 + 0.1 * fe), t, true)
	# the name, large; one short stroke of the job's colour; the sentence
	var y := _fig_y + 30.0 * _fig_s
	if t >= 0.16:
		var ne := UiKit.out(UiKit.prog(t, 0.16, 0.14))
		UiKit.text(self, _cx, y + 10.0 * (1.0 - ne), _name, _name_fs, UiKit.a(UiKit.INK, ne), false, UiKit.C, _name_w)
	y += _name_fs + 22.0
	if t >= 0.24:
		var reach := 36.0 * UiKit.out(UiKit.prog(t, 0.24, 0.16))
		Ink.rrect(self, Rect2(_cx - reach, y, reach * 2.0, 8.0), 4.0, _accent)
	y += 8.0 + 26.0
	if t >= 0.3:
		for i in _line.size():
			UiKit.text(self, _cx, y, _line[i], UiKit.T_BODY, UiKit.TEXT2, false, UiKit.C, _line_w[i])
			y += UiKit.T_BODY * 1.4
	if t >= 0.6:
		var breath := 0.5 + 0.5 * sin((t - 0.6) * 2.6 - PI * 0.5)
		UiKit.text(self, _cx, cv.y - ui.inset_bottom - Cfg.ctrl_zone(ui.ctrl_scale) * 0.5 - UiKit.T_BODY * 0.5, HINT, UiKit.T_BODY,
			UiKit.a(UiKit.GREY, lerpf(1.0, 0.5, breath)), false, UiKit.C, _hint_w)
