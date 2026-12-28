extends SheetPage
## 상점. Three tabs, each a sheet the finger drags:
##
##     상점                          (A) 12,500  ◆ 340
##     ( 오늘 )( 직업 )( 보석 )
##     오늘의 할인               5시간 남음      오늘: the skins that are cheaper today (Shop.offers), on the hero as the
##     ╭───────────╮╭───────────╮            wardrobe draws them, the old price struck through; a tap asks once.
##     │   fig     ││    fig    │            Under them what is free: the gift for an ad, the day's part of the monthly gems
##     │ 하트 눈 희귀 ││ …         │
##     │ ~~2,500~~ 1,750        │
##     ╰───────────╯╰───────────╯
##     [gift] 무료 선물 · 코인 120     ( 받기 )
##                                           직업: the 프리즘 characters, large: who they are, what they cost. Bought, he is asked at
##                                           once whether he wants to play it
##                                           보석: what is sold for money (Iap), with everything it gives in words, and the small print
##     (             닫기             )
##
## WHAT IS SAID IS WHAT IS SO: every number comes from Shop, Iap, Ads and Chars. The price of what is sold for money is the store's own
## (Iap.price); where the store cannot be reached the page says so and those buttons are off, the rest of the shop goes on.
## Who has not enough coins or gems is told how many are missing and where they come from.
##
## THE SMALL PRINT (PRINT) is written plainly after the Korean rules for shops on the net and Google Play's own. A LAWYER HAS TO READ IT
## BEFORE THE FIRST SALE, and what stands in TO_FILL has to be put in by the founder: the game invents no name and no number. A test build
## shows that it is missing (a real one does not say it: it must not be sold before that is done).

const TABS: Array[StringName] = [&"offers", &"chars", &"gems"]
const TAB_NAME: Array[String] = ["오늘", "직업", "보석"]
const CARD_PIC := 204.0
const CARD_H := CARD_PIC + 112.0
const ROW_H := 124.0
const PACK_H := 262.0
const LINE := 32.0                     # a line of T_CAP
const CHAR_LO := 292.0
const CHAR_HI := 380.0

## What the law and the store ask a shop to say.
const PRINT: Array[String] = [
	"결제는 Google Play로 합니다. 적힌 값에는 부가가치세가 들어 있습니다.",
	"보석은 사자마자 들어옵니다. 이 게임 안에서만 쓰며 돈으로 바꿀 수 없고, 쓰는 기한은 없습니다.",
	"산 날부터 7일 안에는 결제를 취소하고 돈을 돌려받을 수 있습니다. 이미 쓴 보석, 이미 받은 시즌 보상처럼 쓴 것은 취소되지 않습니다.",
	"미성년자가 보호자 동의 없이 결제했다면 본인이나 보호자가 취소할 수 있습니다.",
	"취소와 환불은 Google Play의 주문 내역이나 스토어의 앱 소개에 있는 연락처로 신청합니다.",
]
const TO_FILL := "출시 전에 채울 것: 판매자 이름, 대표자, 주소, 전화, 이메일, 사업자등록번호, 통신판매업 신고번호"

var _tab: StringName = &"offers"
var _tabs: Array[UiKit.Btn] = []
var _cards: Array[Dictionary] = []     # what a tap on the sheet can hit: {"r": Rect2, "id": StringName}
var _words: Array[Dictionary] = []     # texts on the sheet, measured once: {"x", "y", "s", "fs", "col", "heavy", "al"}
var _busy := false                     # the store's own page is up


func setup(args: Dictionary = {}) -> void:
	begin("상점")
	var want: StringName = args.get("tab", &"offers")
	_tab = want if want in TABS else &"offers"
	for i in TABS.size():
		_tabs.append(add_button(TABS[i], TAB_NAME[i]))
	Iap.look()


func opened() -> void:
	lock_until = 0.12
	anim_until = 0.4
	Sfx.play(&"ui_flip", 0.6)


func layout() -> void:
	super.layout()
	var y := head_y() + UiKit.T_TITLE + 20.0
	var w := (col.y - GAP * 2.0) / 3.0
	for i in _tabs.size():
		_tabs[i].rect = Rect2(col.x + (w + GAP) * i, y, w, TAB_H)
		_tabs[i].look = UiKit.Btn.SOLID if TABS[i] == _tab else UiKit.Btn.OUTLINE
	frame(y + TAB_H + 18.0)


func _open(tab: StringName) -> void:
	if tab == _tab:
		return
	_tab = tab
	sheet.to_top()
	layout()
	touch_anim(0.2)


# --- what lies on the sheet -------------------------------------------------------------------------------------------

func fill() -> float:
	_cards.clear()
	_words.clear()
	match _tab:
		&"chars":
			return _fill_chars()
		&"gems":
			return _fill_gems()
	return _fill_today()


func _word(x: float, y: float, s: String, fs: int, tone: Color, heavy := false, al := UiKit.L) -> void:
	_words.append({"x": x, "y": y, "s": s, "fs": fs, "col": tone, "heavy": heavy, "al": al})


## Several lines, broken at `w`. Returns the y under them.
func _para(x: float, y: float, s: String, w: float, fs := UiKit.T_CAP, tone := UiKit.GREY, most := 0) -> float:
	for l in UiKit.lines_of(s, fs, w, false, most):
		_word(x, y, l, fs, tone)
		y += fs + 10.0
	return y


func _fill_today() -> float:
	var w := col.y
	var y := 4.0
	var ids := Shop.offers()
	_word(0.0, y, "오늘의 할인", UiKit.T_BTN, UiKit.INK, true)
	if not ids.is_empty():
		_word(w, y + 6.0, "바뀌기까지 " + Cal.left_word(Cal.left_day()), UiKit.T_CAP, UiKit.GREY, false, UiKit.R)
	y += UiKit.T_BTN + 18.0
	var cw := (w - UiKit.GAP) * 0.5
	for i in ids.size():
		var r := Rect2((cw + UiKit.GAP) * (i % 2), y + (CARD_H + UiKit.GAP) * (i / 2), cw, CARD_H)
		_cards.append({"r": r, "id": ids[i]})
		here_pic(ids[i], Rect2(r.position + Vector2(4.0, 4.0), Vector2(cw - 8.0, CARD_PIC)))
	if ids.is_empty():
		y = _para(0.0, y, "파는 꾸미기를 모두 가지고 있습니다. 새 꾸미기가 나오면 여기에 할인으로 나옵니다.", w, UiKit.T_BODY, UiKit.GREY) + 14.0
	else:
		y += (CARD_H + UiKit.GAP) * ceilf(ids.size() / 2.0) + 14.0
	# what costs nothing
	_word(0.0, y, "오늘 받을 것", UiKit.T_BTN, UiKit.INK, true)
	y += UiKit.T_BTN + 18.0
	var left := Ads.gifts_left()
	var can := Ads.ready(Ads.GIFT)
	var how := "오늘 %d번 가운데 %d번 남음" % [Ads.GIFTS, left]
	if left <= 0:
		how = "오늘 %d번을 모두 받았습니다" % Ads.GIFTS
	elif not can:
		how = "지금은 볼 수 있는 광고가 없습니다"
	elif Ads.none_needed():
		how = "광고 없이 바로 받습니다. 오늘 %d번 남음" % left
	y = _row(y, &"gift", "무료 선물 · 코인 %s" % MetaArt.num(Ads.GIFT_COINS), how, &"gift",
		"받음" if left <= 0 else ("받기" if Ads.none_needed() else ""), can)
	if Iap.moon_left() > 0 or Iap.moon_due() > 0:
		var due := Iap.moon_due()
		y = _row(y, &"moon", "월간 보석 · 보석 %s" % MetaArt.num(maxi(due, 1) * Iap.MOON_DAY),
			"%s · %s" % ["오늘 것은 받았습니다" if due == 0 else ("%d일 치가 쌓여 있습니다" % due if due > 1 else "오늘 것"), "%d일 남음" % Iap.moon_left()],
			&"take_moon", "받기" if due > 0 else "받음", due > 0)
	return y


## A row with a picture, two lines and a button. Returns the y under it.
func _row(y: float, pic: StringName, head: String, sub: String, id: StringName, word: String, on: bool) -> float:
	var r := Rect2(0.0, y, col.y, ROW_H)
	_cards.append({"r": r, "id": &"", "pic": pic})
	var bw := 184.0
	var room := col.y - bw - 118.0 - 34.0
	_word(118.0, y + 24.0, head, UiKit.fit(head, UiKit.T_BODY, room), UiKit.INK, true)
	var lines := UiKit.lines_of(sub, UiKit.T_CAP, room, false, 2)
	for i in lines.size():
		_word(118.0, y + (68.0 if lines.size() == 1 else 58.0) + 28.0 * i, lines[i], UiKit.T_CAP, UiKit.GREY)
	var b := here_button(id, word, Rect2(col.y - bw - 18.0, y + (ROW_H - 76.0) * 0.5, bw, 76.0), UiKit.Btn.SOLID)
	b.fs = UiKit.T_BODY
	b.enabled = on
	return y + ROW_H + UiKit.GAP


func _fill_chars() -> float:
	var ids: Array[StringName] = []
	for id in JobDB.playable():
		if JobDB.rarity(id) == Rarity.PRISM:
			ids.append(id)
	var h := clampf((sheet.size.y - UiKit.GAP * (ids.size() - 1)) / maxf(ids.size(), 1.0), CHAR_LO, CHAR_HI)
	var y := 0.0
	for id in ids:
		var r := Rect2(0.0, y, col.y, h)
		_cards.append({"r": r, "id": id})
		var x := 262.0
		var room := col.y - x - 24.0
		_word(x, y + 26.0, JobDB.name_of(id), UiKit.T_NAME, UiKit.INK, true)
		_para(x, y + 86.0, CardArt.fig_of(id).job.tagline, room, UiKit.T_BODY, UiKit.TEXT2, 3)
		var b := here_button(StringName("char_" + String(id)), "", Rect2(x, y + h - 24.0 - 80.0, room, 80.0))
		if Chars.open(id):
			var on := Chars.chosen() == id
			b.set_label("이 직업으로 하는 중" if on else "이 직업으로 하기")
			b.enabled = not on
			b.fs = UiKit.T_BODY
		y += h + UiKit.GAP
	return y - UiKit.GAP


func _fill_gems() -> float:
	var w := col.y
	var y := 0.0
	if not Iap.ready():
		y = _para(0.0, 6.0, "지금은 스토어에 연결되지 않습니다. 연결되면 여기서 살 수 있습니다.", w, UiKit.T_BODY, UiKit.INK) + 14.0
	var packs: Array[Dictionary] = []
	for row in Iap.LIST:
		if row.has("gem"):
			packs.append(row)
	for i in packs.size():
		var n := 3 if i < 3 else 2
		var cw := (w - UiKit.GAP * (n - 1)) / n
		var r := Rect2((cw + UiKit.GAP) * (i if i < 3 else i - 3), y + (0.0 if i < 3 else PACK_H + UiKit.GAP), cw, PACK_H)
		_cards.append({"r": r, "id": &"", "pack": i})
		_word(r.get_center().x, r.end.y - 122.0, MetaArt.num(int(packs[i].gem)), UiKit.T_BTN, UiKit.INK, true, UiKit.C)
		_sell(String(packs[i].id), Rect2(r.position.x + 14.0, r.end.y - 82.0, cw - 28.0, 68.0))
	y += (PACK_H + UiKit.GAP) * 2.0
	var all := Iap.MOON_NOW + Iap.MOON_DAY * Iap.MOON_DAYS
	var moon := Iap.moon_left()
	y = _offer(y, &"moon", "월간 보석" + (" · %d일 남음" % moon if moon > 0 else ""),
		"바로 보석 %d개, 그리고 날마다 %d개씩 %d일. 모두 %s개. 못 들어온 날 것도 사라지지 않고 쌓입니다. 저절로 다시 결제되지 않습니다."
		% [Iap.MOON_NOW, Iap.MOON_DAY, Iap.MOON_DAYS, MetaArt.num(all)] + (" 지금 사면 %d일이 늘어납니다." % Iap.MOON_DAYS if moon > 0 else ""), "moon")
	y = _offer(y, &"noads", "광고 제거",
		"광고를 보고 받던 것을 광고 없이 바로 받습니다: 부활 한 판에 한 번, 판이 끝난 뒤 코인 두 배, 하루 %d번 무료 선물. 한 번 사면 계속 갑니다." % Ads.GIFTS, "noads")
	y = _offer(y, &"season", "시즌 패스",
		"시즌 %d의 패스 보상 %d개를 엽니다. 사면 지금까지 오른 단계의 보상도 바로 받습니다. 무엇이 나오는지 먼저 볼 수 있습니다." % [Season.number(), Season.LEVELS], "")
	var b := here_button(&"restore", "구매 복원", Rect2(0.0, y, w, 80.0))
	b.fs = UiKit.T_BODY
	y += 80.0 + 12.0
	y = _para(0.0, y, "휴대폰을 바꿨거나 결제한 것이 들어오지 않았을 때 누릅니다.", w) + 20.0
	for s in PRINT:
		y = _para(0.0, y, s, w) + 8.0
	if Ads.testing():
		y = _para(0.0, y + 6.0, TO_FILL, w, UiKit.T_CAP, UiKit.INK) + 8.0
	return y + 10.0


## Something with a text that says all it does. `article` = "": it has a page of its own.
func _offer(y: float, pic: StringName, head: String, what: String, article: String) -> float:
	var x := 124.0
	var room := col.y - x - 24.0
	_word(x, y + 24.0, head, UiKit.T_BODY + 2, UiKit.INK, true)
	var end := _para(x, y + 68.0, what, room, UiKit.T_CAP, UiKit.TEXT2)
	var r := Rect2(0.0, y, col.y, end - y + 6.0 + 76.0 + 20.0)
	_cards.append({"r": r, "id": &"", "pic": pic, "top": true})
	var b := Rect2(x, end + 6.0, room, 76.0)
	if article == "":
		here_button(&"season", "보러 가기", b).fs = UiKit.T_BODY
	else:
		_sell(article, b)
	return r.end.y + UiKit.GAP


## The button of an article that is sold for money: the store's own price stands on it.
func _sell(article: String, r: Rect2) -> void:
	var price := Iap.price(article)
	var b := here_button(StringName("buy_" + article), price, r)
	b.fs = UiKit.T_BODY + 2
	b.enabled = Iap.ready() and price != "" and not Iap.has(article)
	if Iap.has(article):
		b.set_label("샀습니다")
	elif price == "":
		b.set_label("연결 중")


# --- what is pressed --------------------------------------------------------------------------------------------------------

func pressed_button(id: StringName) -> void:
	var s := String(id)
	if id == &"close":
		ui.open_title()
	elif id in TABS:
		_open(id)
	elif id == &"gift":
		_gift()
	elif id == &"take_moon":
		var n := Iap.take_moon()
		if n > 0:
			_got("보석 %s개를 받았습니다" % MetaArt.num(n))
	elif id == &"season":
		ui.open_page(&"season")
	elif id == &"restore":
		_restore()
	elif s.begins_with("char_"):
		_char(StringName(s.substr(5)))
	elif s.begins_with("buy_"):
		_pay(s.substr(4))


func tapped_here(at: Vector2) -> void:
	for c in _cards:
		var id: StringName = c.id
		if id != &"" and (c.r as Rect2).has_point(at):
			if _tab == &"offers":
				_skin(id)
			elif _tab == &"chars":
				ui.open_page(&"jobs", {"id": id})
			return


func _got(words: String) -> void:
	Sfx.play(&"ui_confirm")
	G.haptic(2)
	say(words)


func _gift() -> void:
	Ads.show(Ads.GIFT, func(ok: bool) -> void:
		var n := Ads.take_gift() if ok else 0
		if n > 0:
			_got("코인 %s개를 받았습니다" % MetaArt.num(n))
		else:
			say("광고를 끝까지 봐야 받을 수 있습니다")
			layout())


func _skin(id: StringName) -> void:
	if Skins.owns(id):
		say("이미 가지고 있습니다. 꾸미기에서 입을 수 있습니다")
		return
	var p := Shop.skin_price(id)
	if Acct.have(p.cur) < int(p.n):
		_short(p.cur, int(p.n) - Acct.have(p.cur))
		return
	BuySheet.open(ui, {"skin": id, "title": Skins.name_of(id), "chip": Skins.grade_of(id), "cur": p.cur, "n": p.n,
		"lines": ["%s 꾸미기입니다. 겉모습만 바뀌고 능력은 그대로입니다." % Skins.SLOT_NAME[int(Skins.row(id).slot)], "사면 바로 입습니다."]}, func(yes: bool) -> void:
			if yes and Shop.buy_skin(id, int(p.n)):
				_got("%s: 입었습니다" % Skins.name_of(id))
			elif yes:
				say("날이 바뀌어 값이 달라졌습니다. 다시 확인해 주세요"))


func _char(id: StringName) -> void:
	if Chars.open(id):
		Chars.choose(id)
		_got("%s: 다음 판부터 이 직업으로 시작합니다" % JobDB.name_of(id))
		return
	var p := Chars.price(id)
	if not Chars.can_buy(id):
		_short(p[0], int(p[1]) - Acct.have(p[0]))
		return
	BuySheet.open(ui, {"job": id, "title": JobDB.name_of(id), "chip": Rarity.PRISM, "cur": p[0], "n": p[1],
		"lines": ["%s에 %s %s개를 씁니다." % [JobDB.name_of(id), Acct.CUR_NAME[p[0]], MetaArt.num(int(p[1]))], "한 번 사면 계속 쓸 수 있습니다."]},
		func(yes: bool) -> void:
			if yes and Chars.buy(id):
				_welcome(id))


## He is his: does he want to play him right away?
func _welcome(id: StringName) -> void:
	Sfx.play(&"ui_confirm")
	G.haptic(2)
	BuySheet.open(ui, {"job": id, "title": "%s: 이제 내 직업입니다" % JobDB.name_of(id), "yes": "이 직업으로 하기", "no": "나중에",
		"lines": ["다음 판부터 이 직업으로 시작할 수 있습니다."]}, func(yes: bool) -> void:
			if yes:
				_char(id))


## Not enough: how many are missing, and how one comes by them.
func _short(cur: StringName, n: int) -> void:
	Sfx.play(&"ui_deny", 0.6)
	var coin := cur == Acct.COIN
	BuySheet.open(ui, {"icon": &"coins" if coin else 2, "title": "%s %s개가 모자랍니다" % [Acct.CUR_NAME[cur], MetaArt.num(n)],
		"yes": "퀘스트 보기" if coin or _tab == &"gems" else "보석 사기", "no": "닫기",
		"lines": ["코인은 스테이지를 깰 때마다 나옵니다.", "퀘스트를 하면 더 많이 받습니다."] if coin
		else ["보석은 퀘스트와 시즌 보상으로 모을 수 있습니다.", "바로 필요하면 살 수도 있습니다."]}, func(yes: bool) -> void:
			if yes and coin:
				if not ui.open_page(&"quests"):
					say("퀘스트 화면을 열지 못했습니다")
			elif yes:
				_open(&"gems"))


func _pay(article: String) -> void:
	if _busy:
		return
	_busy = true
	Iap.buy(article, func(ok: bool) -> void:
		_busy = false
		if not is_inside_tree():
			return                     # (he has left the page; what he paid for is his all the same)
		if ok:
			var row := Iap.row(article)
			_got("보석 %s개를 넣었습니다" % MetaArt.num(int(row.gem)) if row.has("gem") else "%s: 고맙습니다. 바로 쓸 수 있습니다" % row.name)
		else:
			say(Iap.why)
			layout())


func _restore() -> void:
	Iap.restore(func(n: int) -> void:
		if is_inside_tree():
			say("찾은 구매를 모두 넣었습니다" if n > 0 else ("빠진 구매가 없습니다" if n == 0 else IapPlay.OFFLINE)))


# --- drawing -------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	draw_head()
	draw_buttons()
	sheet.draw_bar(self)


func draw_here(ci: CanvasItem) -> void:
	for c in _cards:
		if c.has("pack"):
			UiKit.panel(ci, c.r)
			MetaArt.pack(ci, c.pack, Vector2((c.r as Rect2).get_center().x, (c.r as Rect2).position.y + 74.0), 126.0)
		elif c.has("pic"):
			UiKit.panel(ci, c.r)
			MetaArt.icon(ci, c.pic, Vector2(62.0, (c.r as Rect2).position.y + (70.0 if c.has("top") else ROW_H * 0.5)), 84.0)
		elif _tab == &"offers":
			_draw_offer(ci, c.r, c.id)
		else:
			_draw_char(ci, c.r, c.id)
	for w in _words:
		UiKit.text(ci, w.x, w.y, w.s, w.fs, w.col, w.heavy, w.al)
	draw_buttons_here(ci)
	for b in _here:
		if b.id == &"gift" and b.label == "":
			SheetPage.ad_word(ci, b, "광고 보기", UiKit.T_BODY)
	if _tab == &"chars":
		for b in _here:
			var id := StringName(String(b.id).substr(5))
			if not Chars.open(id):
				var p := Chars.price(id)
				SheetPage.price_word(ci, b, p[0], int(p[1]), "사기")


func _draw_offer(ci: CanvasItem, r: Rect2, id: StringName) -> void:
	var grade := Skins.grade_of(id)
	UiKit.tile(ci, r, Rarity.tint(grade, 0.08), UiKit.RADIUS_S)
	Rarity.frame(ci, r, grade, UiKit.LINE, UiKit.RADIUS_S)
	var x := r.position.x + 18.0
	var y := r.position.y + CARD_PIC + 18.0
	var cw := Rarity.chip_w(grade)
	var nm := Skins.name_of(id)
	UiKit.text(ci, x, y + 3.0, nm, UiKit.fit(nm, UiKit.T_BODY, r.size.x - 46.0 - cw), UiKit.INK)
	Rarity.chip(ci, r.end.x - 16.0 - cw, y, grade)
	y += 46.0
	if Skins.owns(id):
		UiKit.check(ci, Vector2(x + 13.0, y + 13.0), 13.0, UiKit.DONE)
		UiKit.text(ci, x + 38.0, y, "샀습니다", UiKit.T_BODY, UiKit.GREY, false)
		return
	var p := Shop.skin_price(id)
	MetaArt.price(ci, x, y - 3.0, p.cur, int(p.n), UiKit.T_BTN)
	if int(p.was) > int(p.n):
		var ox := x + MetaArt.price_w(int(p.n), UiKit.T_BTN) + 16.0
		var old := MetaArt.num(int(p.was))
		var ow := UiKit.tw(old, UiKit.T_CAP, false)
		UiKit.text(ci, ox, y + 3.0, old, UiKit.T_CAP, UiKit.GREY, false)
		UiKit.rule(ci, ox - 4.0, ox + ow + 4.0, y + 14.0, UiKit.GREY, UiKit.LINE)


func _draw_char(ci: CanvasItem, r: Rect2, id: StringName) -> void:
	UiKit.tile(ci, r, Rarity.tint(Rarity.PRISM, 0.07), UiKit.RADIUS)
	Rarity.frame(ci, r, Rarity.PRISM, UiKit.LINE, UiKit.RADIUS)
	var s := minf((r.size.y - 66.0) / (Rig.BODY_H * 1.38), 2.2)
	CardArt.figure(ci, id, Vector2(134.0, r.end.y - 20.0 - 18.0 * s), s)       # (the 사슬꾼's ball hangs so far below his feet)
	Rarity.chip(ci, r.end.x - 22.0 - Rarity.chip_w(Rarity.PRISM), r.position.y + 28.0, Rarity.PRISM)
