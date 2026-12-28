extends SheetPage
## 시즌: four weeks with thirty steps, and what each of them gives.
##
##     시즌 1                         (A) 12,500  ◆ 340
##     12단계   ━━━━━━━━━───────  45 / 100    27일 남음      how far he is; it stands still
##     스테이지 3점 · 오늘 퀘스트 40점 · 이번 주 퀘스트 150점
##     ╭────╮╭────╮╭────╮                the six skins of the season, large, on the hero (they come only here)
##     ╰────╯╰────╯╰────╯
##     [ 시즌 패스 …            ₩9,900 ]     what the pass gives; bought late it gives everything up to now at once
##             누구나           시즌 패스
##      1     (A) 150          [skin]      a row per step, dragged with the finger. A tap on a reward that is ready takes it
##      2     (A) 150          (A) 500
##     ( 닫기 ) (       모두 받기 3      )
##
## The numbers are Season's and Quests'; nothing here is counted twice.
## A build that sells nothing (Iap.there) shows only what everybody gets, and speaks of no pass (but to who has it).

const PIC := 176.0                     # a skin's picture at the top ...
const SKIN_H := PIC + 88.0             # ... with its name and where it comes
const ROW := 104.0
const CELL_H := 88.0
const NO_W := 92.0                     # the step's number

var _sides: Array[bool] = [false]      # what each step gives: to everybody, and (true) with the pass
var _skins: Array[Dictionary] = []     # {"r", "id", "lv", "paid"}
var _cells: Array[Dictionary] = []     # {"r", "lv", "paid"}
var _y_pass := Rect2()
var _pass_lines := PackedStringArray()
var _y_head := 0.0
var _y_rows := 0.0
var _busy := false
var _b_all: UiKit.Btn


func setup(_args: Dictionary = {}) -> void:
	begin("시즌 %d" % Season.number())
	_b_all = add_button(&"all", "", UiKit.Btn.SOLID)
	Iap.look()


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	Sfx.play(&"ui_flip", 0.6)


func layout() -> void:
	super.layout()
	_title = "시즌 %d" % Season.number()
	frame(head_y() + UiKit.T_TITLE + 20.0 + UiKit.T_BTN + 16.0 + UiKit.T_CAP + 22.0, floorf(col.y * 0.32))
	var n := Season.waiting()
	_b_all.rect = Rect2(b_close.rect.end.x + UiKit.GAP, b_close.rect.position.y, col.y - b_close.rect.size.x - UiKit.GAP, UiKit.BTN_H)
	_b_all.set_label("모두 받기 (%d)" % n if n > 0 else "받을 것이 없습니다")
	_b_all.enabled = n > 0


func fill() -> float:
	_skins.clear()
	_cells.clear()
	_sides.assign([false, true] if Iap.there() or Season.paid() else [false])
	var w := col.y
	var y := 0.0
	# the season's skins: which step gives which
	var all: Array[Dictionary] = []
	for lv in range(1, Season.LEVELS + 1):
		for paid in _sides:
			var r := Season.reward(lv, paid)
			if r.has("skin"):
				all.append({"id": r.skin, "lv": lv, "paid": paid})
	var cw := (w - UiKit.GAP * 2.0) / 3.0
	for i in all.size():
		var s := all[i]
		s["r"] = Rect2((cw + UiKit.GAP) * (i % 3), y + (SKIN_H + UiKit.GAP) * (i / 3), cw, SKIN_H)
		_skins.append(s)
		here_pic(s.id, Rect2((s.r as Rect2).position + Vector2(4.0, 4.0), Vector2(cw - 8.0, PIC)))
	y += (SKIN_H + UiKit.GAP) * ceilf(all.size() / 3.0)
	if true in _sides:
		y = _fill_pass(y) + 26.0
	_y_head = y
	y += 40.0
	_y_rows = y
	var half := _half()
	for lv in range(1, Season.LEVELS + 1):
		for paid in _sides:
			var c := Rect2(NO_W + (half + UiKit.GAP if paid else 0.0), y, half, CELL_H)
			_cells.append({"r": c, "lv": lv, "paid": paid})
			var r := Season.reward(lv, paid)
			if r.has("skin"):
				here_pic(r.skin, Rect2(c.position + Vector2(8.0, 4.0), Vector2(92.0, CELL_H - 8.0)))
		y += ROW
	return y


## How wide a step's reward is.
func _half() -> float:
	return (col.y - NO_W - UiKit.GAP * float(_sides.size() - 1)) / float(_sides.size())


## The pass: what it gives, how long it is good for, its price. Returns the y under it.
func _fill_pass(y: float) -> float:
	var w := col.y
	var inner := w - 122.0 - 24.0
	var gems := 0
	var coins := 0
	for lv in range(1, Season.LEVELS + 1):
		var r := Season.reward(lv, true)
		if not r.has("skin"):
			gems += int(r.n) if r.cur == Acct.GEM else 0
			coins += int(r.n) if r.cur == Acct.COIN else 0
	_pass_lines = UiKit.lines_of("꾸미기 %d벌, 보석 %s, 코인 %s. 받은 것은 시즌이 끝나도 남습니다. 패스는 이번 시즌(%s까지)에만 쓸 수 있고, 저절로 다시 결제되지 않습니다. 사면 지금까지 오른 단계의 보상도 바로 받습니다."
		% [Season.PAID_SKIN.size(), MetaArt.num(gems), MetaArt.num(coins), Cal.season_end(Cal.today(int(Acct.d.day.n)))] if not Season.paid()
		else "샀습니다. 오른쪽 줄의 보상을 단계마다 받습니다.", UiKit.T_CAP, inner, false, 0)
	var h := 70.0 + 32.0 * _pass_lines.size() + (182.0 if not Season.paid() else 14.0)
	_y_pass = Rect2(0.0, y, w, h)
	if not Season.paid():
		var price := Iap.price("season")
		var b := here_button(&"pass", price + " 시즌 패스 사기" if price != "" else "스토어 연결 중" if Iap.trying() else "지금은 살 수 없습니다", Rect2(122.0, y + h - 184.0, inner, 74.0), UiKit.Btn.SOLID)
		b.fs = UiKit.T_BODY
		b.enabled = Iap.ready() and price != ""
		here_button(&"terms", "결제와 환불 안내", Rect2(122.0, y + h - 88.0, inner, 70.0)).fs = UiKit.T_BODY
	return y + h


# --- what is pressed ----------------------------------------------------------------------------------------------

func pressed_button(id: StringName) -> void:
	match id:
		&"close":
			ui.leave_page()
		&"all":
			var n := Season.claim_all()
			if n > 0:
				_got("보상 %d개를 받았습니다" % n)
		&"pass":
			_pay()
		&"terms":
			ui.open_page(&"shop", {"tab": &"gems", "print": true})


func tapped_here(at: Vector2) -> void:
	for c in _cells:
		if (c.r as Rect2).has_point(at):
			_take(int(c.lv), bool(c.paid))
			return
	for s in _skins:
		if (s.r as Rect2).has_point(at):
			# down to the step that gives it
			sheet.at(_y_rows + ROW * float(int(s.lv) - 1) - sheet.size.y * 0.4)
			Sfx.play(&"ui_tap", 0.6)
			touch_anim(0.1)
			return


func _take(lv: int, paid: bool) -> void:
	if Season.got(lv, paid):
		say("받은 보상입니다")
	elif lv > Season.level():
		say("%d단계에 오르면 받습니다" % lv)
	elif paid and not Season.paid():
		say("시즌 패스를 사면 받습니다")
	else:
		var r := Season.reward(lv, paid)
		var new_skin: bool = r.has("skin") and not Skins.owns(r.skin)
		if Season.claim(lv, paid):
			_got("%s: 꾸미기에서 입을 수 있습니다" % Skins.name_of(r.skin) if new_skin
				else "%s %s개를 받았습니다" % [Acct.CUR_NAME[r.cur], MetaArt.num(int(r.n))])


func _got(words: String) -> void:
	Sfx.play(&"ui_confirm")
	G.haptic(2)
	say(words)


func _pay() -> void:
	if _busy:
		return
	_busy = true
	var n := Season.number()
	Iap.buy("season", func(ok: bool) -> void:
		_busy = false
		if not is_inside_tree():
			return
		if ok and Season.number() != n:
			_got("시즌 %d의 패스를 샀습니다. 오른 단계의 보상을 모두 넣어 두었습니다" % n)
		elif ok:
			_got("시즌 패스를 샀습니다. 지금까지의 보상도 받을 수 있습니다" if Season.waiting() > 0 else "시즌 패스를 샀습니다")
		else:
			say(Iap.why)
			layout())


# --- drawing ------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	draw_head()
	var y := head_y() + UiKit.T_TITLE + 20.0
	var lv := Season.level()
	var word := "%d단계" % lv
	UiKit.text(self, col.x, y, word, UiKit.T_BTN, UiKit.INK)
	var left := Cal.left_word(Cal.left_season(Cal.today(int(Acct.d.day.n))))
	UiKit.text(self, col.x + col.y, y + 5.0, left, UiKit.T_CAP, UiKit.GREY, false, UiKit.R)
	var at := "%d / %d점" % [Season.into(), Season.LEVEL_XP] if lv < Season.LEVELS else "끝까지 올랐습니다"
	var x0 := col.x + maxf(UiKit.tw(word, UiKit.T_BTN), 104.0) + 16.0
	var x1 := col.x + col.y - UiKit.tw(left, UiKit.T_CAP, false) - 22.0 - UiKit.tw(at, UiKit.T_CAP, false) - 14.0
	UiKit.bar(self, Rect2(x0, y + 7.0, x1 - x0, 18.0), float(Season.into()) / float(Season.LEVEL_XP), Pal.GOLD)
	UiKit.text(self, x1 + 14.0, y + 5.0, at, UiKit.T_CAP, UiKit.INK, false)
	y += UiKit.T_BTN + 16.0
	UiKit.text(self, col.x, y, "스테이지를 깰 때마다 %d점, 오늘의 퀘스트 %d점, 이번 주 퀘스트 %d점" % [Quests.STAGE_XP, int(Quests.DAILY_PAY.xp), int(Quests.WEEKLY_PAY.xp)],
		UiKit.T_CAP, UiKit.GREY, false)
	draw_buttons()
	sheet.draw_bar(self)


func draw_here(ci: CanvasItem) -> void:
	for s in _skins:
		_draw_skin(ci, s)
	if true in _sides:
		UiKit.panel(ci, _y_pass)
		MetaArt.icon(ci, &"season", Vector2(62.0, _y_pass.position.y + 66.0), 84.0)
		UiKit.text(ci, 122.0, _y_pass.position.y + 24.0, "시즌 패스", UiKit.T_BODY + 2, UiKit.INK)
		for i in _pass_lines.size():
			UiKit.text(ci, 122.0, _y_pass.position.y + 66.0 + 32.0 * i, _pass_lines[i], UiKit.T_CAP, UiKit.TEXT2, false)
		if Season.paid():
			UiKit.check(ci, Vector2(col.y - 40.0, _y_pass.position.y + 38.0), 14.0, UiKit.DONE)
		var half := _half()
		UiKit.text(ci, NO_W + half * 0.5, _y_head, "누구나", UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
		UiKit.text(ci, NO_W + half * 1.5 + UiKit.GAP, _y_head, "시즌 패스", UiKit.T_CAP, UiKit.GREY, false, UiKit.C)
	var lv := Season.level()
	for i in range(1, Season.LEVELS + 1):
		var cy := _y_rows + ROW * (i - 1) + CELL_H * 0.5
		if i < Season.LEVELS:
			# the way up: walked as far as he has come
			UiKit.fill(ci, Rect2(37.0, cy + 24.0, 4.0, ROW - 48.0), UiKit.INK if i < lv else UiKit.FAINT)
		UiKit.text(ci, 39.0, cy - UiKit.T_BTN * 0.5, str(i), UiKit.T_BTN, UiKit.INK if i <= lv else UiKit.GREY, i <= lv, UiKit.C)
	for c in _cells:
		_draw_cell(ci, c.r, int(c.lv), bool(c.paid))
	draw_buttons_here(ci)


func _draw_skin(ci: CanvasItem, s: Dictionary) -> void:
	var r: Rect2 = s.r
	var grade := Skins.grade_of(s.id)
	UiKit.tile(ci, r, Rarity.tint(grade, 0.08), UiKit.RADIUS_S)
	Rarity.frame(ci, r, grade, UiKit.LINE, UiKit.RADIUS_S)
	var nm := Skins.name_of(s.id)
	var y := r.position.y + PIC + 14.0
	UiKit.text(ci, r.get_center().x, y, nm, UiKit.fit(nm, UiKit.T_BODY, r.size.x - 20.0), UiKit.INK, true, UiKit.C)
	var from := ("%s %d단계" % ["패스" if s.paid else "누구나", int(s.lv)]) if true in _sides else "%d단계" % int(s.lv)
	if Skins.owns(s.id):
		from = "가지고 있음"
	UiKit.text(ci, r.get_center().x, y + 36.0, from, UiKit.T_CAP, UiKit.GREY, false, UiKit.C)


func _draw_cell(ci: CanvasItem, r: Rect2, lv: int, paid: bool) -> void:
	var got := Season.got(lv, paid)
	var ready := Season.ready(lv, paid)
	var rew := Season.reward(lv, paid)
	UiKit.tile(ci, r, UiKit.SOFT if not ready else Rarity.tint(Rarity.PRISM if paid else Rarity.RARE, 0.1), UiKit.RADIUS_S)
	if ready:
		UiKit.box(ci, r, Color(0, 0, 0, 0), UiKit.INK, UiKit.LINE, UiKit.RADIUS_S)
	var tone := UiKit.GREY if got else UiKit.INK
	var x := r.position.x + 108.0
	var y := r.get_center().y
	if rew.has("skin"):
		var nm := Skins.name_of(rew.skin)
		var fs := UiKit.fit(nm, UiKit.T_BODY, r.size.x - 108.0 - 44.0, true, 18)
		UiKit.text(ci, x, y - fs * 0.5, nm, fs, tone)
	else:
		MetaArt.cur(ci, rew.cur, Vector2(r.position.x + 54.0, y), 48.0)
		UiKit.text(ci, x, y - UiKit.T_BTN * 0.5, MetaArt.num(int(rew.n)), UiKit.T_BTN, tone)
	var mark := Vector2(r.end.x - 28.0, y)
	if got:
		UiKit.check(ci, mark, 13.0, UiKit.DONE)
	elif ready:
		UiKit.text(ci, r.end.x - 16.0, y - UiKit.T_CAP * 0.5, "받기", UiKit.T_CAP, UiKit.INK, true, UiKit.R)
	elif paid and not Season.paid():
		UiKit.lock(ci, mark, 1.0, UiKit.GREY)
