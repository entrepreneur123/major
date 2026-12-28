extends UiScreen
## 이어하기: the runs that were left, one in each of the Save.SLOTS places.
##
##     이어하기
##     ╭───────────────────────────────────╮
##     │  fig   기사                 ( 지우기 ) │   a touch anywhere on it goes on where it was left
##     │  ure   랜드 1 · 스테이지 14            │
##     │        ▬▬▬▬▬▬▬──── 체력 62%           │
##     │        12:40 플레이 · 오늘 14:20       │   how long he has played it, and when he left it
##     │        ✦ ✦ ✦                         │   the prisms he chose
##     ╰───────────────────────────────────╯
##     ╭ - - - - - - - - - - - - - - - - - ╮
##     │             빈 자리               │   a touch starts a new run here
##     (              닫기               )
##
## 지우기 asks once. Opened by a new run that finds every place taken ({"from", "land"}: Ui.start_game), it says so, and a touch on a
## run asks whether THAT one is to make room; what is lost is written there. Nothing is thrown away before the answer.

const GAP := 14.0
const BTN := 88.0
const ROW_MAX := 330.0
const PAD := 22.0
const FIG_W := 176.0
const PRISM := 46.0
const DEL := Vector2(118.0, 60.0)
const LEAN := {&"fisher": -34.0, &"medic": -18.0, &"cook": -10.0, &"axe": 14.0}      # what he holds out needs room in his picture

var _col := Vector2(32.0, 656.0)
var _head_at := Vector2.ZERO
var _row_h := ROW_MAX
var _top := 0.0
var _full := false                     # a new run looks for a place
var _from := 1
var _land := 0
var _say := PackedStringArray()
var _down := 0                         # the place under the finger (1 …)
var _b_close: UiKit.Btn
var _b_del: Array[UiKit.Btn] = []


func setup(args: Dictionary = {}) -> void:
	_full = args.has("from")
	_from = int(args.get("from", 1))
	_land = int(args.get("land", 0))
	for n in range(1, Save.SLOTS + 1):
		var b := add_button(StringName("del%d" % n), "지우기")
		b.fs = UiKit.T_CAP
		_b_del.append(b)
	_b_close = add_button(&"close", "취소" if _full else "닫기", UiKit.Btn.OUTLINE if _full else UiKit.Btn.SOLID)


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	_head_at = Vector2(_col.x, ui.my + 18.0)
	_b_close.rect = Rect2(_col.x, bottom - BTN, _col.y, BTN)
	_top = _head_at.y + UiKit.T_TITLE + 22.0
	_say.clear()
	if _full:
		for line: String in ["저장할 자리 %d곳이 모두 찼습니다." % Save.SLOTS, "새로 시작하려면 지울 게임을 고르세요."]:
			_say.append_array(UiKit.lines_of(line, UiKit.T_BODY, _col.y - 8.0, false, 0))
		_top += 36.0 * float(_say.size()) + 14.0
	var room := _b_close.rect.position.y - 20.0 - _top
	_row_h = minf((room - GAP * float(Save.SLOTS - 1)) / float(Save.SLOTS), ROW_MAX)
	for i in Save.SLOTS:
		var r := _row(i + 1)
		_b_del[i].shown = not _full and not Save.slot_run(i + 1).is_empty()
		_b_del[i].rect = Rect2(r.end.x - 16.0 - DEL.x, r.position.y + 16.0, DEL.x, DEL.y)


func _row(n: int) -> Rect2:
	return Rect2(_col.x, _top + (_row_h + GAP) * float(n - 1), _col.y, _row_h)


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	for b in buttons:
		b.born = 0.0


# --- what a run is, in words -----------------------------------------------------------------------------------------

static func who(d: Dictionary) -> String:
	return JobDB.name_of(StringName(String(d.get("job", ""))))


## "랜드 1 · 스테이지 14" (a run still at the cards before its first fight: that fight's).
static func where(d: Dictionary) -> String:
	return "%s · %s %d" % [Land.label(int(d.get("land", 1))), UiKit.ROUND_WORD, maxi(int(d.get("stage", 1)), int(d.get("from", 1)))]


static func prisms(d: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Variant in d.get("picks", []):
		if String(p).begins_with("prism:"):
			out.append(StringName(String(p)))
	return out


# --- what he does ----------------------------------------------------------------------------------------------------

func _tap_place(n: int) -> void:
	var d := Save.slot_run(n)
	if d.is_empty():
		_begin(n)
	elif _full:
		AskSheet.ask(ui, "%s · %s" % [who(d), where(d)], ["이 게임을 지우고 새로 시작합니다. 지운 게임은 되돌릴 수 없습니다.", "이미 받은 코인과 기록은 그대로 남습니다."], "지우고 시작", _begin.bind(n))
	else:
		Sfx.play(&"ui_confirm")
		G.haptic(1)
		ui.resume_game(n)


func _begin(n: int) -> void:
	Sfx.play(&"ui_confirm")
	G.haptic(1)
	ui.start_game(_from, _land, n)


func _drop(n: int) -> void:
	Save.drop_slot(n)
	layout()
	touch_anim(0.3)


# --- input -----------------------------------------------------------------------------------------------------------

func _place_at(pos: Vector2) -> int:
	for n in range(1, Save.SLOTS + 1):
		if _row(n).has_point(pos):
			return n
	return 0


## (it answers when the finger is lifted where it was put down: a run is not gone on with, or lost, by a slip)
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if not pressed and _down > 0:
		var n := _down
		_down = 0
		touch_anim(0.15)
		if _place_at(pos) == n:
			_tap_place(n)
		return
	super.touch(index, pos, pressed)


func tapped(pos: Vector2) -> void:
	_down = _place_at(pos)
	touch_anim(0.1)


func release_all() -> void:
	super.release_all()
	_down = 0


func pressed_button(id: StringName) -> void:
	if id == &"close":
		ui.leave_page()
		return
	var n := int(String(id).substr(3))
	var d := Save.slot_run(n)
	AskSheet.ask(ui, "%s · %s" % [who(d), where(d)], ["이 게임을 지웁니다. 되돌릴 수 없습니다.", "이미 받은 코인과 기록은 그대로 남습니다."], "지우기", _drop.bind(n))


func back() -> bool:
	ui.leave_page()
	return true


func tick(dt: float) -> void:
	super.tick(dt)
	if t > UiKit.DUR_IN and Engine.get_process_frames() % 2 == 0:
		for n in range(1, Save.SLOTS + 1):                      # (a job takes long enough to load to be seen: one a frame)
			var id := StringName(String(Save.slot_run(n).get("job", "")))
			if id != &"" and not JobDB.known(id):
				CardArt.fig_of(id)
				JobDB.proto(id)
				touch_anim(0.1)
				return


# --- drawing -----------------------------------------------------------------------------------------------------------

func _draw() -> void:
	wash()
	UiKit.sign(self, _head_at.x, _head_at.y, "새 게임" if _full else "이어하기", UiKit.T_TITLE, UiKit.INK)
	var y := _head_at.y + UiKit.T_TITLE + 22.0
	for ln in _say:
		UiKit.text(self, _col.x + 4.0, y, ln, UiKit.T_BODY, UiKit.TEXT2, false)
		y += 36.0
	for n in range(1, Save.SLOTS + 1):
		_draw_place(_row(n), Save.slot_run(n), _down == n)
	draw_buttons()


func _draw_place(r: Rect2, d: Dictionary, held: bool) -> void:
	if held:
		r = r.grow(-4.0)
	if d.is_empty():
		UiKit.panel(self, r.grow(-2.0), UiKit.SOFT, UiKit.FAINT)
		UiKit.text(self, r.get_center().x, r.get_center().y - 34.0, "빈 자리", UiKit.T_BTN, UiKit.GREY, false, UiKit.C)
		UiKit.text(self, r.get_center().x, r.get_center().y + 10.0, "눌러서 새로 시작", UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
		return
	var id := StringName(String(d.get("job", "")))
	var grade := JobDB.rarity(id)
	UiKit.panel(self, r.grow(-2.0))
	var fig := Rect2(r.position.x + 14.0, r.position.y + 14.0, FIG_W, r.size.y - 28.0)
	UiKit.tile(self, fig, Rarity.tint(grade, 0.1), UiKit.RADIUS_S)
	if JobDB.known(id):
		var s := clampf((fig.size.y - 70.0) / 130.0, 0.9, 1.45)
		CardArt.figure(self, id, Vector2(fig.get_center().x + float(LEAN.get(id, 0.0)), fig.end.y - 26.0 - 16.0 * s), s, 0.0)
	var x := fig.end.x + PAD
	var right := r.end.x - PAD
	# five lines, spread over the height there is
	var pic := prisms(d)
	var step := minf((r.size.y - 36.0) / 5.0, 58.0)
	var y := r.get_center().y - step * 2.5 + (step - 30.0) * 0.5
	UiKit.text(self, x, y - 4.0, who(d), UiKit.T_BTN, UiKit.INK, false)
	y += step
	UiKit.text(self, x, y, where(d), UiKit.T_BODY, UiKit.INK, false)
	y += step
	var hp := clampf(float(d.get("hp", 1.0)), 0.0, 1.0)
	var word := "체력 %d%%" % ceili(hp * 100.0)
	var ww := UiKit.tw("체력 100%", UiKit.T_CAP, false)
	UiKit.bar(self, Rect2(x, y + 7.0, right - x - ww - 16.0, 16.0), hp, UiKit.INK)
	UiKit.text(self, right, y + 3.0, word, UiKit.T_CAP, UiKit.TEXT2, false, UiKit.R)
	y += step
	UiKit.text(self, x, y + 2.0, "플레이 %s · %s" % [Mx.fmt_time(float(d.get("time", 0.0))), Cal.ago(int(d.get("at", 0)))], UiKit.T_CAP, UiKit.TEXT2, false)
	y += step
	if pic.is_empty():
		UiKit.text(self, x, y + 2.0, "프리즘 증강 없음", UiKit.T_CAP, UiKit.GREY, false)
		return
	var px := x + PRISM * 0.5
	var fit := maxi(1, floori((right - x + 8.0) / (PRISM + 8.0)))
	for i in mini(pic.size(), fit):
		if i == fit - 1 and pic.size() > fit:
			UiKit.text(self, px, y + 2.0, "+%d" % (pic.size() - i), UiKit.T_CAP, UiKit.TEXT2, false, UiKit.C)
			break
		CardArt.paint(self, pic[i], Vector2(px, y + 14.0), PRISM, Rarity.col(Rarity.PRISM))
		px += PRISM + 8.0
