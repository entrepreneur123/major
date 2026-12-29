extends UiScreen
## Home. The hero stands in the land he fights in next: the whole place, ink on white (Arena.Scene), he large in the middle of it, in the
## hat and with the weapon of the job that is chosen (HomeHero). Round him lies what a player wants before a run, the small and
## seldom things above, everything else where the thumb rests:
##
##      ( account )            ( coins ) ( gems ) ( ⚙ )     who plays, what he has (a tap: the shop), 설정
##                    A S C E N D                           small, in the sky, and only when there is sky left for it
##
##      ( 기사 )                                            his job: this or a tap on himself opens the jobs
##                    (the hero)
##      랜드 1 · 골목 패거리        최고 스테이지 27          the land one looks at, and how far he got in it
##      [1✓][2][🔒][🔒][🔒][🔒][🔒][🔒]                       the eight lands: a tap, or a swipe over the place itself, goes to another
##      랜드 2 열기 · 스테이지 30에 간 직업 2 / 3            what this one still asks for the next, or what opens the closed one
##      (    이어하기        ) ( 새 게임 )                    a saved run goes on in the middle of the fight it was left in; more
##      -----------------------------------------------     than one: the page of the slots asks which
##       퀘스트  상점  시즌  랭킹  꾸미기  도감               the pages, one picture each
##
## A CLOSED LAND can be looked at too: faint, or the one gate of all the lands that are not made yet. No new run starts there.
## Without a saved run the two buttons are one, 시작, or, in a land that was finished once, the two places it may be started at.
## 설정 is a small sheet over the page (소리, 진동, 번쩍임 줄이기, 절전, the two skill buttons' order, and the way to AppInfo).
## Android back closes a sheet; on the page itself it says so first, and a second one leaves the app.
##
## LAYERS: the place and the hero are two nodes behind this one. The place is drawn when it changes, the hero when he moves, the page
## itself only when something on it does. The world under it is covered whole, so it is not drawn at all meanwhile.

const NAME := "ASCEND"
const NAME_MAX := 190            # the name's size: as much of this as the sky has room for ...
const NAME_MIN := 72             # ... and below this it stays away
const NAME_W := 0.56             # ... and never wider than this part of the column
const NAME_CAP := 0.9            # its letters are this tall (tools/gen_sign.py: TALL), in em
const TRACK := 0.045             # letter spacing of the name, as a part of its size
const SKY := 690.0               # from here up, over the hero's feet, the places leave the sky free (scene px)

const HERO := 3.2                # how large he is
const TALL := 910.0              # with his feet this far below the top the place just reaches it; further down everything grows with it

const GAP := 12.0
const BIG := 96.0                # 이어하기 / 시작 / 새 게임
const TOP_H := 68.0              # the row at the top (its touch areas are UiKit.TOUCH)
const DOOR_H := 116.0            # the row of the pages
const PIC := 58.0                # ... and their pictures
const JOB := Vector2(150.0, 84.0)
const SEG := 60.0                # a land's tile
const SEG_GAP := 10.0
const SWIPE := 64.0              # a finger that goes so far to the side over the place turns to the next land
const ROW_H := UiKit.TOUCH       # a switch's row in 설정 (no lower: the one above would take its touches)
const PAD := 28.0
const MUTED := 0.66              # small print on the ground of the place: ink, but less of it
const LEAVE := "한 번 더 누르면 게임을 끝냅니다"
const LEAVE_T := 2.0             # s: so soon after the first back the second one is meant

## The pages at the bottom: what opens, its word, the book and the drawing of its picture, and the colour in it.
const DOORS: Array[Array] = [
	[&"quests", "퀘스트", &"meta", &"quests", Color("2fa66a")],
	[&"shop", "상점", &"meta", &"shop", Color("ff9d2e")],
	[&"season", "시즌", &"meta", &"season", Color("8f6be8")],
	[&"rank", "랭킹", &"meta", &"rank", Color("ffb400")],
	[&"skins", "꾸미기", &"home", &"skins", Color("3ca0eb")],
	[&"codex", "도감", &"home", &"codex", Color("ff8c3c")],
]


## A big button that says a second thing under its word.
class Big extends UiKit.Btn:
	var sub := ""

	func paint(ci: CanvasItem, t: float = 99.0) -> void:
		if sub == "" or not enabled:
			super.paint(ci, t)
			return
		var word := label
		label = ""
		super.paint(ci, t)
		label = word
		if not shown or t < born:
			return
		var col := UiKit.PAPER if look == SOLID else UiKit.INK
		var c := rect.get_center() - Vector2(rect.size.y * 0.12 if look == SOLID else 0.0, 0.0)
		UiKit.text(ci, c.x, rect.position.y + 15.0, word, fs, col, false, UiKit.C)
		UiKit.text(ci, c.x, rect.position.y + 57.0, sub, UiKit.fit(sub, 20, rect.size.x - rect.size.y * 0.7, false, 14), UiKit.a(col, 0.8), false, UiKit.C)


var _scene: Arena.Scene
var _hero: HomeHero
var _name_fs: int = 0                 # 0 = no room for it
var _name_at := Vector2.ZERO          # the middle of the line it stands on
var _feet := Vector2.ZERO
var _land: String = ""               # "랜드 1 · 골목 패거리"
var _best: String = ""               # "최고 스테이지 27", "50스테이지 완료"
var _done: bool = false
var _started: bool = false
var _mode: StringName = &"home"      # &"home" | &"settings" | &"new" (a new run in a finished land: from which stage?)
var _mode_t: float = 0.0
var _col := Vector2(32.0, 656.0)
var _saved: String = ""              # "사슬꾼 · 스테이지 7"
var _note: String = ""               # one line that has to be said (say), until the next tap
var _leave_t: float = -1.0           # until then a second back leaves the app
var _goal: String = ""               # the line under the lands
var _asked: int = 0                  # the closed land one looks at (its condition is shown), 0 = the chosen one
var _land_y: float = 0.0
var _goal_y: float = 0.0
var _door_y: float = 0.0
var _panel := Rect2()
var _rules: PackedFloat32Array = PackedFloat32Array()
var _waits: Array[int] = [0, 0, 0, 0, 0, 0]          # what lies ready behind each door (a number on its picture)
var _new_jobs := 0                                   # characters whose quest is done and who were not taken yet
var _swipe: int = -1                 # the finger that went down on the place itself
var _swipe_at := Vector2.ZERO
var _finger: int = 0                 # whose touch is being looked at
var _b_go: UiKit.Btn                 # 이어하기 (a saved run) or 시작
var _b_new: UiKit.Btn
var _b_skip: UiKit.Btn               # start at Land.SKIP (a finished land)
var _b_lands: Array[UiKit.Btn] = []
var _b_doors: Array[UiKit.Btn] = []
var _b_who: UiKit.Btn
var _b_coins: UiKit.Btn
var _b_gems: UiKit.Btn
var _b_job: UiKit.Btn
var _b_set: UiKit.Btn
var _b_sound: UiKit.Btn
var _b_haptic: UiKit.Btn
var _b_saver: UiKit.Btn
var _b_calm: UiKit.Btn
var _b_swap: UiKit.Btn
var _b_ads: UiKit.Btn
var _b_terms: UiKit.Btn
var _b_close: UiKit.Btn
var _b_no: UiKit.Btn
var _b_yes: UiKit.Btn
var _b_yes_skip: UiKit.Btn


func setup() -> void:
	_scene = Arena.Scene.new()
	_scene.show_behind_parent = true
	add_child(_scene)
	_hero = HomeHero.new()
	_hero.show_behind_parent = true
	add_child(_hero)
	_hero.wear(Chars.chosen())
	_b_sound = add_button(&"sound", "소리", UiKit.Btn.ROW)
	_b_sound.steps = Save.SOUND_WORD
	_b_haptic = add_button(&"haptic", "진동", UiKit.Btn.ROW)
	_b_saver = add_button(&"saver", "절전 (30프레임)", UiKit.Btn.ROW)
	_b_calm = add_button(&"calm", "번쩍임·흔들림 줄이기", UiKit.Btn.ROW)
	_b_swap = add_button(&"swap", "스킬 버튼 좌우 바꾸기", UiKit.Btn.ROW)
	_b_ads = add_button(&"ads", "광고 개인정보 설정", UiKit.Btn.ROW)      # (only where the law gives him that choice: Ads.has_choice)
	_b_ads.set_value("›")
	_b_terms = add_button(&"terms", "앱 정보", UiKit.Btn.ROW)
	_b_terms.set_value("%s ›" % AppInfo.version())
	_b_close = add_button(&"close", "닫기", UiKit.Btn.SOLID)
	_b_no = add_button(&"no", "취소")
	_b_yes = add_button(&"yes", "%s 1" % UiKit.ROUND_WORD)
	_b_yes_skip = add_button(&"yes_skip", "%s %d" % [UiKit.ROUND_WORD, Land.SKIP], UiKit.Btn.SOLID)
	_b_go = _big(&"go", UiKit.Btn.SOLID)
	_b_new = _big(&"new", UiKit.Btn.OUTLINE)
	_b_new.set_label("새 게임")
	_b_skip = _big(&"skip", UiKit.Btn.SOLID)
	_b_skip.set_label("%s %d부터" % [UiKit.ROUND_WORD, Land.SKIP])
	for n in range(1, Land.COUNT + 1):
		var b := add_button(StringName("land%d" % n), str(n))
		b.fs = UiKit.T_BODY + 2
		_b_lands.append(b)
	for d: Array in DOORS:
		var b := add_button(d[0], "")
		b.born = INF                      # (it has no box: _draw_doors draws the row, the button is only touched)
		_b_doors.append(b)
	_b_who = add_button(&"account", _who())
	_b_coins = add_button(&"coins", "")
	_b_gems = add_button(&"gems", "")
	_b_job = add_button(&"jobs", "")
	_b_set = add_button(&"settings", "")
	_b_who.fs = UiKit.T_BODY - 2
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap, _b_ads, _b_terms, _b_new]:
		b.fs = UiKit.T_BODY + 2
	Acct.changed.connect(_money)
	Net.changed.connect(_named)
	_sync()


func _big(id: StringName, look: int) -> UiKit.Btn:
	var b := Big.new(id, "", look)
	buttons.append(b)
	return b


## Who plays: the name the account goes by, once it has one.
static func _who() -> String:
	return Net.nick if Net.nick != "" else Net.login if Net.login != "" else "계정"


func _named() -> void:
	if _b_who.label != _who():
		_b_who.set_label(_who())
		layout()
		touch_anim(0.1)


## Coins, gems, the job or something that is owned changed (a purchase that came late, the cloud).
func _money() -> void:
	_hero.wear(Chars.chosen())
	_sync()
	layout()
	touch_anim(0.1)


## One line over the buttons, in the place of the lands' one.
func say(line: String) -> void:
	_note = line
	queue_redraw()


func _has_run() -> bool:
	return Save.has_run()


func _sync() -> void:
	var home := _mode == &"home"
	var has := _has_run()
	var done := Save.land_done(Save.land)
	var shut := _asked > 0
	_saved = ""
	_note = ""
	if has:
		var all := Save.saved()
		_saved = "%s · %s %d" % [JobDB.name_of(StringName(String(Save.run.get("job", "")))), UiKit.ROUND_WORD, _saved_stage()]
		if int(Save.run.get("land", 1)) != Save.land or shut:          # (it is not in the land one looks at)
			_saved = "%s · %s" % [Land.label(int(Save.run.get("land", 1))), _saved]
		if all.size() > 1:
			_saved = "저장된 게임 %d개" % all.size()
	_b_go.set_label("이어하기" if has else "%s 1부터" % UiKit.ROUND_WORD if done else "시작")
	(_b_go as Big).sub = _saved
	_b_go.look = UiKit.Btn.OUTLINE if done and not has else UiKit.Btn.SOLID
	_b_go.enabled = has or not shut
	_b_new.enabled = not shut
	_b_skip.enabled = not shut
	_b_go.shown = home
	_b_skip.shown = home and done and not has
	_b_new.shown = home and has
	for i in _b_lands.size():
		var b := _b_lands[i]
		b.shown = home
		b.look = UiKit.Btn.SOLID if i + 1 == _seen() else UiKit.Btn.OUTLINE
		b.set_label(str(i + 1) if Save.land_open(i + 1) else "")
	for b: UiKit.Btn in _b_doors + ([_b_who, _b_coins, _b_gems, _b_job, _b_set] as Array[UiKit.Btn]):
		b.shown = home
	for b: UiKit.Btn in [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap, _b_terms, _b_close]:
		b.shown = _mode == &"settings"
	_b_ads.shown = _mode == &"settings" and Ads.has_choice()
	for b: UiKit.Btn in [_b_no, _b_yes, _b_yes_skip]:
		b.shown = _mode == &"new"
	_b_sound.step = Save.sound_step()
	_b_haptic.set_toggle(Save.haptic)
	_b_saver.set_toggle(Save.saver)
	_b_calm.set_toggle(Save.reduce_fx)
	_b_swap.set_toggle(Save.hint_seen("pad_mirror"))
	var n := _seen()
	_land = "%s · %s" % [Land.label(n), Land.name_of(n)] if Land.made(n) else Land.label(n)
	_done = done and not shut
	var far := Save.reached(n)
	_best = "" if shut else "%s %d 완료" % [UiKit.ROUND_WORD, Land.STAGES] if done else "최고 %s %d" % [UiKit.ROUND_WORD, far] if far > 0 else ""
	_goal = _goal_line()
	_waits[0] = Quests.waiting()
	_new_jobs = Chars.QUEST.keys().filter(func(id: StringName) -> bool: return Chars.waiting(id)).size()
	_waits[1] = mini(Iap.moon_due(), 1)
	_waits[2] = Season.waiting()


## The land one looks at.
func _seen() -> int:
	return _asked if _asked > 0 else Save.land


## The stage the saved run goes on at (a run still at the cards before its first fight: that fight's).
func _saved_stage() -> int:
	return maxi(int(Save.run.get("stage", 1)), int(Save.run.get("from", 1)))


## What the chosen land still asks for the next one, or what opens the closed land one looks at.
func _goal_line() -> String:
	if _asked > 0:
		if not Land.made(_asked):
			return "준비 중"
		return "%s에서 직업 %d개로 %s %d에 가면 열립니다 · %s" % [Land.label(_asked - 1), Land.GATE_JOBS, UiKit.ROUND_WORD, Land.GATE, _gate(_asked - 1)]
	var n := Save.land
	if n == 1 and Save.reached(1) == 0:
		return ""                                 # (he has not fought yet: lands and stages mean nothing to him)
	if Save.gate_jobs(n).size() < Land.GATE_JOBS and Land.made(n + 1):
		return "%s 열기 · %s %d에 간 직업 %s" % [Land.label(n + 1), UiKit.ROUND_WORD, Land.GATE, _gate(n)]
	if not Save.land_done(n):
		return "%s %d까지 깨면 %s %d부터 시작할 수 있습니다" % [UiKit.ROUND_WORD, Land.STAGES, UiKit.ROUND_WORD, Land.SKIP]
	return ""                                     # (nothing left to ask for)


## "2 / 3 (기사, 궁수)": the jobs that count so far in land `n`.
func _gate(n: int) -> String:
	var who := PackedStringArray()
	for id in Save.gate_jobs(n):
		who.append(JobDB.name_of(id))
	return "%d / %d%s" % [who.size(), Land.GATE_JOBS, "" if who.is_empty() else " (%s)" % ", ".join(who)]


func layout() -> void:
	var cv := canvas()
	_col = UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x := _col.x
	var w := _col.y
	# the top row, from the right: 설정, gems, coins; the account takes what it needs of the rest
	var py := ui.my
	_b_set.rect = Rect2(x + w - TOP_H, py, TOP_H, TOP_H)
	var rx := x + w - TOP_H - GAP - (UiKit.TOUCH - TOP_H) * 0.5
	for b: UiKit.Btn in [_b_gems, _b_coins]:
		var bw := maxf(UiKit.TOUCH, MetaArt.price_w(Acct.gems() if b == _b_gems else Acct.coins(), UiKit.T_BODY - 2) + 32.0)
		b.rect = Rect2(rx - bw, py, bw, TOP_H)
		rx -= bw + GAP
	_b_who.fs = UiKit.fit(_b_who.label, UiKit.T_BODY - 2, rx - x - 40.0, false, 14)
	_b_who.rect = Rect2(x, py, clampf(UiKit.tw(_b_who.label, _b_who.fs, false) + 40.0, UiKit.TOUCH, rx - x), TOP_H)
	# the bottom, from below: the pages, the way in, the lands' line, the lands, which one it is
	_door_y = cv.y - ui.inset_bottom - DOOR_H
	var door_w := floorf(w / float(_b_doors.size()))
	var door_x := x + (w - door_w * _b_doors.size()) * 0.5
	for i in _b_doors.size():
		_b_doors[i].rect = Rect2(door_x + door_w * i, _door_y, door_w, DOOR_H)
	var y := _door_y - 14.0 - BIG
	if _has_run():
		var new_w := floorf(w * 0.3)
		_b_go.rect = Rect2(x, y, w - new_w - GAP, BIG)
		_b_new.rect = Rect2(x + w - new_w, y, new_w, BIG)
	elif _b_skip.shown:
		var half := (w - GAP) * 0.5
		_b_go.rect = Rect2(x, y, half, BIG)
		_b_skip.rect = Rect2(x + half + GAP, y, half, BIG)
	else:
		_b_go.rect = Rect2(x, y, w, BIG)
	y -= 10.0 + UiKit.T_CAP
	_goal_y = y
	y -= 10.0 + SEG
	var seg_w := (w - SEG_GAP * (Land.COUNT - 1)) / float(Land.COUNT)
	for i in _b_lands.size():
		_b_lands[i].rect = Rect2(x + (seg_w + SEG_GAP) * i, y, seg_w, SEG)
	y -= 12.0 + UiKit.T_BODY + 2.0
	_land_y = y
	# he stands right over that, and the place round him: on a tall screen both are larger, so that the place reaches the top
	_feet = Vector2(cv.x * 0.5, y - 26.0)
	var k := maxf(1.0, _feet.y / TALL)
	_scene.size = cv
	_scene.put(_feet, k)
	_scene.show_land(_seen(), _asked == 0, true)
	_hero.size = cv
	_hero.put(_feet, HERO * k)
	_b_job.rect = Rect2(Vector2(x, _feet.y - 64.0 * k - JOB.y), JOB)
	# the name, in what is left of the sky
	var sky := py + TOP_H + 14.0
	var room := _feet.y - SKY * k - sky
	var wide := UiKit.tracked_w(NAME, NAME_MAX, NAME_MAX * TRACK) / float(NAME_MAX)
	_name_fs = int(minf(minf(NAME_MAX, w * NAME_W / wide), room / NAME_CAP))
	if _name_fs < NAME_MIN:
		_name_fs = 0
	_name_at = Vector2(cv.x * 0.5, sky + (room + NAME_CAP * float(_name_fs)) * 0.5)
	# sheets (설정, where a new run begins) rest at the bottom
	var bottom := cv.y - ui.inset_bottom - UiKit.MARGIN
	var rows: Array[UiKit.Btn] = [_b_sound, _b_haptic, _b_calm, _b_saver, _b_swap, _b_ads, _b_terms]
	if not _b_ads.shown:
		rows.erase(_b_ads)
	var ph := PAD + UiKit.T_NAME + 18.0 + ROW_H * rows.size() + 18.0 + BIG + PAD
	_panel = Rect2(x, bottom - ph, w, ph)
	_rules.clear()
	var ry := _panel.position.y + PAD + UiKit.T_NAME + 18.0
	for b in rows:
		b.rect = Rect2(x + PAD, ry, w - PAD * 2.0, ROW_H)
		_rules.append(ry + ROW_H)
		ry += ROW_H
	_b_close.rect = Rect2(x + PAD, _panel.end.y - PAD - BIG, w - PAD * 2.0, BIG)
	var row: Array[UiKit.Btn] = [_b_no, _b_yes, _b_yes_skip]
	var each := (w - PAD * 2.0 - GAP * 2.0) / 3.0
	for i in 3:
		row[i].rect = Rect2(x + PAD + (each + GAP) * i, _panel.end.y - PAD - BIG, each, BIG)
		row[i].fs = UiKit.T_BODY + 2


func opened() -> void:
	lock_until = 0.15
	anim_until = 0.5
	G.world.visible = false
	for b: UiKit.Btn in [_b_go, _b_new, _b_skip]:
		b.born = 0.08
	for i in _b_lands.size():
		_b_lands[i].born = 0.1 + 0.012 * i


func _exit_tree() -> void:
	if ui.screen == self or ui.screen == null or ui.screen.get_script() != get_script():      # (else: this page anew, and it is there already)
		G.world.visible = true


## 닫기 of the pages this one comes back from lies where the doors and the lands are: the second tap of a double tap on it must
## neither open the next page nor change the land. A finger on the place itself may be a swipe, or a tap on him.
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed and t < 0.45:
		for b in _b_lands + _b_doors:
			if b.hit(pos):
				return
	if not pressed and index == _swipe:
		_swipe = -1
		var by := pos - _swipe_at
		if absf(by.x) >= SWIPE and absf(by.x) > absf(by.y) * 1.3:
			var n := clampi(_seen() - int(signf(by.x)), 1, Land.COUNT)
			if n != _seen():
				Sfx.play(&"ui_flip", 0.5)
				_choose(n)
				touch_anim(0.25)
		elif by.length() < 24.0 and _hero.has(pos):
			pressed_button(&"jobs")
		return
	_finger = index
	super.touch(index, pos, pressed)


## (a touch-down that hit no button)
func tapped(pos: Vector2) -> void:
	if _mode == &"home" and _swipe < 0 and not _started and pos.y < _land_y:
		_swipe = _finger
		_swipe_at = pos


func release_all() -> void:
	super.release_all()
	_swipe = -1


func pressed_button(id: StringName) -> void:
	match id:
		&"go":
			if _has_run() and Save.saved().size() > 1 and _open_page(&"slots"):
				return
			_start(_b_go, _has_run())
		&"skip":
			_start(_b_skip, false, Land.SKIP)
		&"yes_skip":
			_start(_b_yes_skip, false, Land.SKIP)
		&"new":
			if Save.land_done(Save.land):
				_enter(&"new")
			else:
				_start(_b_new, false)
		&"yes":
			_start(_b_yes, false)
		&"no", &"close":
			_enter(&"home")
		&"codex":
			Sfx.play(&"ui_confirm", 0.7)
			ui.open_codex()
			return
		&"skins":
			Sfx.play(&"ui_confirm", 0.7)
			ui.open_skins()
			return
		&"quests", &"shop", &"season", &"rank", &"account", &"jobs":
			if _open_page(id):
				return
		&"coins":
			if _open_page(&"shop", {"tab": &"offers"}):
				return
		&"gems":
			if _open_page(&"shop", {"tab": &"gems"}):
				return
		&"settings":
			_enter(&"settings")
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
		&"ads":
			Ads.open_choice()
		&"terms":
			AppInfo.open(ui, self)
			return
		_:
			var s := String(id)
			if s.begins_with("land"):
				_choose(int(s.substr(4)))
	touch_anim(0.25)


func _open_page(page: StringName, args: Dictionary = {}) -> bool:
	if _started or not ui.open_page(page, args):
		return false
	Sfx.play(&"ui_confirm", 0.7)
	return true


func _choose(n: int) -> void:
	G.haptic(1)
	_asked = 0 if Save.land_open(n) else n
	Save.set_land(n)
	if _asked == 0:
		# its book is opened now, once the tile has answered the finger, not when the run starts (a tenth of a second or more on a phone)
		get_tree().create_timer(0.15).timeout.connect(Formations.table.bind(n))
	_scene.show_land(n, _asked == 0)
	_sync()
	layout()                              # (a finished land has two ways in)


func _enter(mode: StringName) -> void:
	_mode = mode
	_mode_t = t
	_hero.covered = mode != &"home"
	if mode == &"settings":
		AppInfo.ahead()
	_sync()
	layout()
	touch_anim(0.3)


func key(code: int) -> void:
	if _mode != &"home" or _started:
		return
	if (code == KEY_ENTER or code == KEY_SPACE) and _b_go.enabled:
		pressed_button(&"go")
	elif code == KEY_LEFT or code == KEY_RIGHT:
		pressed_button(StringName("land%d" % clampi(_seen() + (1 if code == KEY_RIGHT else -1), 1, Land.COUNT)))


func tick(dt: float) -> void:
	super.tick(dt)
	if _leave_t >= 0.0 and t > _leave_t:
		_leave_t = -1.0
		if _note == LEAVE:
			say("")


## Android back: a sheet closes; on the page itself the second one within LEAVE_T leaves the app (who comes from a page with one back
## too many is still here).
func back() -> bool:
	if _started:
		return true                       # (it reads "불러오는 중", and the run comes in a moment: a page that went back would look like a no)
	if _mode != &"home":
		_enter(&"home")
		return true
	if _leave_t < 0.0:
		_leave_t = t + LEAVE_T
		say(LEAVE)
		return true
	Save.write()
	get_tree().quit()
	return true


## (a tap in the first second or two finds the jobs still being read: the button says so, and the run starts by itself)
func _start(b: UiKit.Btn, resume: bool, from: int = 1) -> void:
	if _started or not b.enabled:
		return
	_started = true
	Sfx.play(&"ui_confirm")
	G.haptic(1)
	if not ui.when_read(ui.resume_game if resume else ui.start_game.bind(from)):
		lock_until = INF
		if b is Big:
			(b as Big).sub = ""
		b.set_label("불러오는 중")
		queue_redraw()


# --- drawing ----------------------------------------------------------------------------------------------------

func _draw() -> void:
	var cv := canvas()
	if _name_fs > 0:
		# the name settles into place: its letters close up the last little bit
		var e := UiKit.out(UiKit.prog(t, 0.0, 0.22))
		UiKit.text_tracked(self, _name_at.x, _name_at.y, NAME, _name_fs, UiKit.a(UiKit.INK, e), _name_fs * (TRACK + 0.05 * (1.0 - e)))
	if _mode == &"home":
		_draw_doors(cv)
	UiKit.text(self, _col.x, _land_y, _land, UiKit.T_BODY + 2, UiKit.INK, true)
	if _best != "":
		UiKit.text(self, _col.x + _col.y, _land_y + 4.0, _best, UiKit.T_CAP, UiKit.a(UiKit.INK, MUTED), false, UiKit.R)
		if _done:
			UiKit.check(self, Vector2(_col.x + _col.y - UiKit.tw(_best, UiKit.T_CAP, false) - 18.0, _land_y + 4.0 + UiKit.T_CAP * 0.5), 11.0, UiKit.DONE)
	if _mode == &"home":
		var line := _note if _note != "" else _goal
		UiKit.text(self, _col.x, _goal_y, line, UiKit.fit(line, UiKit.T_CAP, _col.y, false, 14), UiKit.a(UiKit.INK, 1.0 if _note != "" or _asked > 0 else MUTED), false)
		draw_buttons()
		_draw_marks()
		_draw_top()
		_draw_job()
		return
	# a sheet over the page
	var k := UiKit.out(UiKit.prog(t, _mode_t, 0.12))
	UiKit.fill(self, Rect2(Vector2.ZERO, cv), UiKit.a(UiKit.PAPER, 0.8 * k))
	var dy := 18.0 * (1.0 - k)
	var r := _panel
	if _mode == &"new":
		var h := PAD + UiKit.T_NAME + 26.0 + BIG + PAD
		r = Rect2(_panel.position.x, _panel.end.y - h, _panel.size.x, h)
	UiKit.panel(self, Rect2(r.position + Vector2(0.0, dy), r.size))
	var hx := r.position.x + PAD
	var hy := r.position.y + PAD + dy
	if _mode == &"settings":
		UiKit.sign(self, hx, hy - 8.0, "설정", UiKit.T_NAME + 14, UiKit.INK)
		for i in _rules.size() - 1:
			UiKit.rule(self, hx, r.end.x - PAD, _rules[i], UiKit.FAINT, 2.0)
	else:
		UiKit.text(self, hx, hy, "%s, 어디서 시작할까요?" % Land.label(Save.land), UiKit.T_NAME, UiKit.INK, false)
	draw_buttons()


## The pages' row: white, cut off from the place by one long stroke, a picture and a word for each.
func _draw_doors(cv: Vector2) -> void:
	UiKit.fill(self, Rect2(0.0, _door_y, cv.x, cv.y - _door_y), UiKit.PAPER)
	UiKit.rule(self, -8.0, cv.x + 8.0, _door_y, UiKit.INK, 5.0)
	for i in DOORS.size():
		var d := DOORS[i]
		var b := _b_doors[i]
		var c := Vector2(b.rect.get_center().x, _door_y + 14.0 + PIC * 0.5)
		_pic(d[2], d[3], c, PIC * (0.93 if b.down else 1.0), d[4])
		UiKit.text(self, c.x, _door_y + 14.0 + PIC + 9.0, d[1], UiKit.T_CAP - 1, UiKit.INK, false, UiKit.C)
		_count(c + Vector2(PIC * 0.5, -PIC * 0.36), _waits[i])


func _pic(book: StringName, what: StringName, c: Vector2, size_px: float, col: Color) -> void:
	var art := Brush.art(book, what)
	if art != null:
		Brush.stamp(self, art, 0, 0, c, Vector2(size_px * 0.5, 0.0), Vector2(0.0, size_px * 0.5), col)


## So many things lie ready there.
func _count(c: Vector2, n: int) -> void:
	if n <= 0:
		return
	Ink.disc(self, c, 14.0, UiKit.PAPER)
	Ink.disc(self, c, 12.0, UiKit.INK)
	UiKit.text(self, c.x, c.y - 8.0, str(n) if n < 10 else "9+", 16, UiKit.PAPER, true, UiKit.C)


func _draw_top() -> void:
	var fs := UiKit.T_BODY - 2
	for b: UiKit.Btn in [_b_coins, _b_gems]:
		MetaArt.price(self, b.rect.get_center().x, b.rect.get_center().y - float(fs) * 0.5, Acct.COIN if b == _b_coins else Acct.GEM,
			Acct.coins() if b == _b_coins else Acct.gems(), fs, UiKit.INK, UiKit.C)
	_pic(&"home", &"gear", _b_set.rect.get_center(), 42.0, Color("bec4ce"))


func _draw_job() -> void:
	var r := _b_job.rect
	UiKit.text(self, r.get_center().x, r.position.y + 14.0, JobDB.name_of(_hero.job.id), UiKit.T_BODY, UiKit.INK, true, UiKit.C)
	UiKit.text(self, r.get_center().x, r.position.y + 48.0, "직업 바꾸기", UiKit.T_CAP, UiKit.a(UiKit.INK, MUTED), false, UiKit.C)
	_count(Vector2(r.end.x - 10.0, r.position.y + 8.0), _new_jobs)


## What a land's tile says besides its number: a tick on a finished one, a lock on a closed one.
func _draw_marks() -> void:
	for i in _b_lands.size():
		var b := _b_lands[i]
		if t < b.born + UiKit.DUR_IN:
			continue
		if not Save.land_open(i + 1):
			UiKit.lock(self, b.rect.get_center(), 1.0, UiKit.PAPER if b.look == UiKit.Btn.SOLID else UiKit.INK)
		elif Save.land_done(i + 1):
			UiKit.check(self, Vector2(b.rect.end.x - 6.0, b.rect.position.y + 6.0), 13.0, UiKit.DONE)
