extends Node
## Dev tool: THE SHOP, THE SEASON, THE ADS, THE PURCHASES AND THE REVIVE KEEP THEIR WORD.
##   XDG_DATA_HOME=<a folder of its own> run.sh 200 --headless -- --play --savetest --fixed --seed=1 --stage=5 --job=knight --tool=store_check --sc=rules
## IT WRITES THE ACCOUNT (--savetest): never without a home folder of its own (tools/check_all.sh gives own_* one).
##   --sc=rules    what is bought is paid once and given once; offers, season, monthly gems, gift, doubled coins; days are turned with Cal
##   --sc=pages    the shop's and the season's pages on several screens: every button in its place, large enough, none over another, no
##                 text wider than its line, nothing drawn again while nobody touches it; what fingers do on them (a tap buys only after
##                 the question, a drag buys nothing)
##   --sc=billing  IapPlay against a store that pays, waits, refuses, is owned, falls silent, loses the net, and is killed in between
##   --sc=ads      AdsMob against ads that come, do not come, are broken off, and the consent form
##   --sc=revive   the revive page in a real fight: he stands up, he does not want to, the ad is broken off
##   --sc=revive2  ... the app is killed while the ad plays, the time was up, no ads, no ad to be had, a bot; the coins twice on the result
##                 (both with --fast=4: four steps of the fight a frame)
##   --sc=econ     THE SUMS: how long a player who comes every day needs for everything, printed as a table, and held to what is wanted
## Prints CHECK FAIL <what> for what is wrong (CHECK ok too with --sc-all), at the end CHECK_SUM store_<part> ok=N fail=N.

const Fakes := preload("res://src/test/store_fakes.gd")
const DAY := 86400.0

var _ok := 0
var _bad := 0
var _part := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main.call_deferred()


func _say(good: bool, what: String) -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	if not good or G.args.has("sc-all"):
		print("CHECK %s %s | %s" % ["ok" if good else "FAIL", _part, what])


func _is(got: Variant, want: Variant, what: String) -> void:
	_say(got == want, "%s: %s, wanted %s" % [what, got, want])


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	var to := G.rt + sec
	while G.rt < to:
		await get_tree().process_frame


func _main() -> void:
	while G.ui == null or G.world == null or G.player == null:
		await get_tree().process_frame
	await _frames()
	for p in String(G.args.get("sc", "rules")).split(","):
		_part = p
		_ok = 0
		_bad = 0
		match p:
			"rules": await _rules()
			"pages": await _pages()
			"billing": await _billing()
			"ads": await _ads()
			"revive": await _revive()
			"revive2": await _revive2()
			"econ": _econ()
		print("CHECK_SUM store_%s ok=%d fail=%d" % [p, _ok, _bad])
	get_tree().quit()


## An account as at the first start.
func _fresh() -> void:
	Acct.d = Acct._clean({})
	Skins.unpack({}, {})
	Shop._own = -1
	Shop._day = -1
	Cal.offset = 0.0
	Cal.sure = true
	Iap.use(null)
	Ads.use(null)
	Ads.showing = false
	Ads.as_sold = false
	Save.news.clear()


## This build may have no skin that is for sale: then a third of the free ones are said to be, so the rules have something to work on.
func _dress() -> void:
	var n := 0
	for r in Skins.LIST:
		n += 1 if Skins.from_of(r.id) == &"shop" else 0
	if n >= 8:
		return
	for i in Skins.LIST.size():
		if i % 2 == 0:
			var r: Dictionary = Skins.LIST[i].duplicate()
			r["from"] = &"shop"
			Skins._row[r.id] = r
			Skins._owned.erase(r.id)
	Shop._own = -1


## What a new start of the app reads back from the disk.
func _read_back() -> Dictionary:
	var cf := ConfigFile.new()
	cf.load(Save.PATH)
	return Acct._clean((cf.get_value("acct", "a", {}) as Dictionary).get("doc", {}))


# --- the rules ------------------------------------------------------------------------------------------------------------

func _rules() -> void:
	_promised()
	for row: Array in [[0, "0"], [999, "999"], [1000, "1,000"], [12500, "12,500"], [1234567, "1,234,567"], [12345678, "1235만"]]:
		_is(MetaArt.num(row[0]), row[1], "a sum in words")
	_fresh()
	_dress()
	# today's offers
	var today: Array[StringName] = Shop.offers().duplicate()
	_is(today.size(), Shop.OFFERS, "offers of the day")
	var other: StringName = &""
	for r in Skins.LIST:
		var p := Shop.skin_price(r.id)
		if Skins.from_of(r.id) != &"shop":
			_say(p.is_empty(), "%s is not for sale and has no price" % r.id)
			continue
		var full: Array = Shop.SKIN[Skins.grade_of(r.id)]
		_say(p.cur == full[0] and int(p.was) == int(full[1]), "%s: the price of its grade" % r.id)
		_is(int(p.n), roundi(float(full[1]) * 0.7) if r.id in today else int(full[1]), "%s: cheaper today or not" % r.id)
		if not r.id in today:
			other = r.id
	var id: StringName = today[0]
	var price := Shop.skin_price(id)
	_say(not Shop.buy_skin(id) and not Skins.owns(id) and Acct.have(price.cur) == 0, "without money nothing is bought")
	Acct.give(price.cur, int(price.n) + 5)
	_say(Shop.buy_skin(id) and Skins.owns(id) and Acct.have(price.cur) == 5, "a skin is bought at the day's price, exactly")
	_say(Skins.worn(int(Skins.row(id).slot)) == id, "it is put on")
	Acct.give(price.cur, int(price.n))
	_say(not Shop.buy_skin(id) and Acct.have(price.cur) == int(price.n) + 5, "it is not sold twice")
	_is(Shop.offers(), today, "the others keep their places when one is bought")
	Acct.give(Acct.GEM, 5000)
	Acct.give(Acct.COIN, 5000)
	_say(Shop.buy_skin(other) and Shop.offers() == today, "one that is not on offer can be bought any day")
	_is(_read_back().hash(), Acct._clean(Acct.d).hash(), "the disk knows all of it")
	Cal.offset += DAY
	_say(Shop.offers() != today and not id in Shop.offers(), "tomorrow there are others, and none he has")
	var seen := {}
	var same := 0
	var last: Array[StringName] = []
	var of := 0
	for r in Skins.LIST:
		of += 1 if Skins.from_of(r.id) == &"shop" and not Skins.owns(r.id) else 0
	for d in 60:
		Cal.offset += DAY
		var now := Shop.offers()
		for x in now:
			seen[x] = true
			same += 1 if x in last else 0
		last = now.duplicate()
	_is(seen.size(), of, "in sixty days every skin that is for sale has been on offer")
	_say(float(same) / 240.0 < 1.6 * float(Shop.OFFERS) / of, "and a day is not like the one before (%d of 240 stayed)" % same)
	for r in Skins.LIST:
		if Skins.from_of(r.id) == &"shop":
			Skins.take(r.id, false)
	Cal.offset += DAY
	_is(Shop.offers().size(), 0, "who has them all is offered nothing")
	# the characters
	_fresh()
	for j in JobDB.playable():
		if JobDB.rarity(j) == Rarity.PRISM:
			_is(Chars.price(j), [Acct.GEM, int(Chars.PRICE[Rarity.PRISM][1])], "%s costs gems" % j)
			_say(not Chars.has_quest(j) and not Chars.open(j) and not Chars.buy(j), "%s only from the shop, not without gems" % j)
			Acct.give(Acct.GEM, int(Chars.PRICE[Rarity.PRISM][1]))
			_say(Chars.buy(j) and Chars.open(j) and Acct.gems() == 0 and not Chars.buy(j), "%s bought once" % j)
			Chars.choose(j)
			_is(Chars.chosen(), j, "and can be played at once")
	_season()
	_moon()
	# the gift and the doubled coins
	_fresh()
	var sum := 0
	for i in Ads.GIFTS + 2:
		sum += Ads.take_gift()
	_is(sum, Ads.GIFTS * Ads.GIFT_COINS, "the gift: %d a day" % Ads.GIFTS)
	_say(not Ads.ready(Ads.GIFT) and Ads.ready(Ads.DOUBLE), "no more gifts today, other ads go on")
	Cal.offset += DAY
	_is(Ads.gifts_left(), Ads.GIFTS, "tomorrow again")
	var had := Acct.coins()
	_is([Ads.take_double("run_a", 412), Ads.take_double("run_a", 412), Ads.take_double("run_b", 10), Ads.take_double("", 10), Ads.take_double("run_c", 0)],
		[412, 0, 10, 0, 0], "the coins of a run are doubled once")
	_is(Acct.coins(), had + 422, "... and that many came in")
	Cal.offset += DAY * 3
	_say(Ads.doubled("run_a") and _read_back().ended.has("x2_run_a"), "remembered over days and on the disk")
	_say(not Acct.run_ended("run_a"), "it does not end a run that goes on elsewhere")
	Acct.d.noads = true
	_say(Ads.ready(Ads.REVIVE) and Ads.none_needed(), "no ads: everything is ready")
	var got := [false]
	var up: UiScreen = G.ui.screen
	Ads.show(Ads.REVIVE, func(ok: bool) -> void: got[0] = ok)
	_say(got[0] and G.ui.screen == up and (up == null or up.over == null), "no ads: at once, and nothing is shown")
	_fresh()
	Ads.use(Silent.new())
	Iap.use(Silent.new())
	_say(not Ads.ready(Ads.DOUBLE) and not Iap.ready() and Iap.price("moon") == "", "offline: nothing is offered, no price is made up")
	Ads.show(Ads.DOUBLE, func(ok: bool) -> void: got[0] = ok)
	_say(not got[0] and not Ads.showing, "an ad that does not come gives nothing")
	_fresh()


class Silent extends RefCounted:
	var on_it := false                 # it is trying to reach the store
	var asked := 0                     # so often he pressed 다시 시도

	func ready(_kind: StringName = &"") -> bool:
		return false

	func price(_id: String) -> String:
		return ""

	func look(now: bool = false) -> void:
		asked += 1 if now else 0

	func trying() -> bool:
		return on_it


func _season() -> void:
	_fresh()
	_is([Season.level(), Season.into(), Season.waiting()], [0, 0, 0], "season: it begins at nothing")
	Season.gain(Season.LEVEL_XP * 3 + 7)
	_is([Season.level(), Season.into(), Season.waiting()], [3, 7, 3], "season: three steps up")
	_say(not Season.claim(4, false) and not Season.claim(1, true) and not Season.claim(0, false), "season: not what is not reached, not the pass")
	var r := Season.reward(1, false)
	_say(Season.claim(1, false) and Acct.have(r.cur) == int(r.n) and not Season.claim(1, false), "season: a reward once")
	_say(Iap.grant("season", "order_s") and Season.waiting() == 5, "season: the pass opens what was passed already")
	_is(Season.claim_all(), 5, "season: everything at once")
	_is(Season.claim_all(), 0, "season: ... once")
	Season.gain(999999)
	_is([Season.level(), Season.waiting()], [Season.LEVELS, (Season.LEVELS - 3) * 2], "season: it ends at the top")
	Season.claim_all()
	var coins := 0
	var gems := 0
	var skins := 0
	for lv in range(1, Season.LEVELS + 1):
		for p: bool in [false, true]:
			var w := Season.reward(lv, p)
			skins += 1 if w.has("skin") else 0
			coins += int(w.n) if not w.has("skin") and w.cur == Acct.COIN else 0
			gems += int(w.n) if not w.has("skin") and w.cur == Acct.GEM else 0
	_is([Acct.coins(), Acct.gems()], [coins, gems], "season: the sum of everything it gives (%d skins beside)" % skins)
	for s in Season.LEVELS:
		for p: bool in [false, true]:
			_say(Season.got(s + 1, p), "season: step %d is taken" % (s + 1))
	# the next one: what lay there is given out
	_fresh()
	Season.gain(Season.LEVEL_XP * 2)
	var n := Season.number()
	Cal.offset += DAY * 28.0
	Save.news.clear()
	_is([Season.number(), Season.level(), Season.paid()], [n + 1, 0, false], "a new season begins at nothing")
	_is(Acct.coins(), int(Season.reward(1, false).n) * 2, "what was reached and not taken came in")
	_is(Save.news.size(), 1, "... and he is told")
	Save.news.clear()


func _moon() -> void:
	_fresh()
	_is([Iap.moon_left(), Iap.moon_due()], [0, 0], "the monthly gems do not run")
	_say(Iap.grant("moon", "order_m") and Iap.grant("moon", "order_m"), "bought; the same order again is known")
	_is([Acct.gems(), Iap.moon_left(), Iap.moon_due()], [Iap.MOON_NOW, Iap.MOON_DAYS, 1], "gems at once, once")
	_is([Iap.take_moon(), Iap.take_moon()], [Iap.MOON_DAY, 0], "one part a day")
	Cal.offset += DAY * 4.0
	_is([Iap.moon_due(), Iap.take_moon()], [4, Iap.MOON_DAY * 4], "days he did not come lie there")
	Iap.grant("moon", "order_m2")
	_is(Iap.moon_left(), Iap.MOON_DAYS * 2 - 4, "bought again, the days are added")
	Cal.offset += DAY * 90.0
	Iap.take_moon()
	_is(Acct.gems(), 2 * (Iap.MOON_NOW + Iap.MOON_DAY * Iap.MOON_DAYS), "in the end exactly what the page promises, twice")
	_is([Iap.moon_left(), Iap.moon_due(), Iap.take_moon()], [0, 0, 0], "and then it is over")
	_fresh()
	Iap.grant("noads", "order_n")
	_say(Iap.has("noads") and bool(_read_back().noads) and _read_back().orders.has("order_n"), "no ads: his, and on the disk with its order")
	for r in Iap.LIST:
		if r.has("gem"):
			var g := Acct.gems()
			_say(Iap.grant(r.id, "o_" + String(r.id)) and Acct.gems() == g + int(r.gem), "%s gives what its name says" % r.id)
	_say(not Iap.grant("nothing", "x") and not Iap.grant("moon", ""), "what is not in the list is not given")


## What the store page promises is what is in the game (store/ is not in the app: read from the project's folder).
func _promised() -> void:
	var words := FileAccess.get_file_as_string("res://store/listing_ko.md")
	for row: Array in [["직업 (\\d+)가지", JobDB.playable().size()], ["증강 (\\d+)가지", CodexCards.all().size()],
			["랜드 (\\d+)곳", Land.last_made()], ["꾸미기 (\\d+)종", Skins.LIST.size()]]:
		var m := RegEx.create_from_string(row[0]).search(words)
		_is(m.get_string(1).to_int() if m != null else -1, row[1], "store/listing_ko.md: %s" % row[0])


# --- the pages --------------------------------------------------------------------------------------------------------------

func _pages() -> void:
	G.ui.go_title()
	await _frames()
	for size: Vector2i in [Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(1000, 1333)]:
		for inset: String in ["0", "60,40,20"]:
			G.args["inset"] = inset
			get_window().size = size
			await _frames(4)
			G.ui.measure()
			for state: String in ["new", "rich", "off", "sold"]:
				_fresh()
				_dress()
				if state == "rich":
					Acct.give(Acct.COIN, 9999999)
					Acct.give(Acct.GEM, 999999)
					Iap.grant("moon", "p")
					Season.gain(Season.LEVEL_XP * 12)
				elif state == "off":
					Ads.use(Silent.new())
					Iap.use(Silent.new())
				elif state == "sold":
					Ads.as_sold = true
				for what: String in ["offers", "chars", "gems", "season"]:
					G.ui.open_page(&"season" if what == "season" else &"shop", {"tab": StringName(what)})
					await _frames(2)
					_fits(G.ui.screen as SheetPage, "%s %s %dx%d+%s" % [what, state, size.x, size.y, inset])
				_fresh()
				await _about("%s %dx%d+%s" % [state, size.x, size.y, inset])
	G.args["inset"] = "0"
	get_window().size = Vector2i(720, 1280)
	await _frames(4)
	G.ui.measure()
	for what: String in ["offers", "chars", "gems", "season"]:
		G.ui.open_page(&"season" if what == "season" else &"shop", {"tab": StringName(what)})
		await _still(what)
	await _unreached()
	await _fingers()
	await _no_shop()


## 앱 정보: what it says about the player stands on its pages whole, down to the last word, whatever this build may sell.
func _about(where: String) -> void:
	if where.begins_with("rich"):          # (the longest it gets: the phone's own ads and shop have to be named too)
		Ads.use(Silent.new())
		Iap.use(Silent.new())
	G.ui.open_title()
	AppInfo.open(G.ui, G.ui.screen)
	await _frames(2)
	var p := G.ui.screen.over as AppInfo
	var told: Array[String] = []
	for page: Array in p._told:
		var y := p._top
		for block: Array in page:
			told.append(String(block[0]))
			_say(block[2] >= y, "앱 정보 %s: \"%s\" stands under the one before" % [where, block[0]])
			y = float(block[2]) + UiKit.T_NAME + 14.0 + AppInfo.TELL_PITCH * (block[1] as PackedStringArray).size()
			_say(y <= p._pager_y, "앱 정보 %s: \"%s\" ends on its page" % [where, block[0]])
			for line: String in block[1]:
				_say(UiKit.tw(line, UiKit.T_BODY, false) <= p._col.y and not line.ends_with("…"), "앱 정보 %s: \"%s\" fits its line" % [where, line])
	_is(told, AppInfo.tells().map(func(t: Array) -> String: return t[0]) as Array[String], "앱 정보 %s: all of it is there" % where)
	_is("광고와 결제" in told, where.begins_with("rich"), "앱 정보 %s: Google's ads and shop are named when they are in the build, only then" % where)
	p.close()
	_fresh()
	await _frames()


## The build for the store, as long as no shop and no ads are in it: no page speaks of money or of ads, and nothing leads to them.
func _no_shop() -> void:
	_fresh()
	_dress()
	_say(Iap.there() and Ads.there(), "a test build has a shop and ads")
	Ads.as_sold = true
	_say(not Iap.there() and not Iap.ready() and not Ads.there() and not Ads.ready(Ads.REVIVE), "the store's build has neither without the plugins")
	Iap.use(Silent.new())
	_is(Iap.there(), Seller.known(), "... and sells nothing as long as it cannot say who sells (Seller)")
	Iap.use(null)
	Acct.give(Acct.COIN, 9000)
	G.ui.open_page(&"shop", {"tab": &"gems"})
	await _wait(0.5)
	var p := G.ui.screen as SheetPage
	var ids := func(of: SheetPage) -> Array: return (of.buttons + of._here).map(func(b: UiKit.Btn) -> String: return b.id)
	_is(p.get("_tab"), &"offers", "asked for the gems it opens on the offers")
	_say(ids.call(p).all(func(id: String) -> bool: return id != "gems" and id != "gift" and id != "restore" and not id.begins_with("buy_")), "no gems for money, no gift for an ad")
	p.pressed_button(&"chars")
	await _frames()
	await _tap(p, _on_sheet(p, p._here[2].rect))
	await _wait(0.4)
	_say(p.over is BuySheet and (p.over as BuySheet)._b_yes.label == "퀘스트 보기", "too few gems: he is shown how to earn them")
	p.over.back()
	await _frames()
	Season.gain(Season.LEVEL_XP * 2)
	G.ui.open_page(&"season", {})
	await _wait(0.5)
	p = G.ui.screen as SheetPage
	_say(not "pass" in ids.call(p) and (p.get("_cells") as Array).all(func(c: Dictionary) -> bool: return not c.paid), "the season shows what everybody gets")
	p.pressed_button(&"all")
	await _frames()
	_is([Season.waiting(), Season.got(2, false)], [0, true], "... and gives it")
	Iap.grant("season", "order_pass")
	G.ui.open_page(&"season", {})
	await _frames()
	_is((G.ui.screen.get("_cells") as Array).size(), Season.LEVELS * 2, "who has the pass keeps his side of it")
	_fresh()
	# where it is sold: what it costs him and how he gets his money back is one press away
	G.ui.open_page(&"season", {})
	await _wait(0.5)
	p = G.ui.screen as SheetPage
	_say(" ".join(p.get("_pass_lines")).contains(Cal.season_end(Cal.today())), "beside the price: the last day it is good for")
	p.pressed_button(&"terms")
	await _wait(0.3)
	p = G.ui.screen as SheetPage
	_say(p.get("_tab") == &"gems" and p.sheet.x > 0.0 and is_equal_approx(p.sheet.x, p.sheet.x_max), "결제와 환불 안내 leads down to the small print")
	G.ui.open_title()
	await _frames()


## Without the store the page says ONE thing, over the goods and on every one of them: it is being tried, or it did not work and he can
## have it tried again.
func _unreached() -> void:
	_fresh()
	var shop := Silent.new()
	Iap.use(shop)
	for on: bool in [true, false]:
		shop.on_it = on
		G.ui.open_page(&"shop", {"tab": &"gems"})
		await _frames(2)
		var p := G.ui.screen as SheetPage
		var goods: Array = p._here.filter(func(b: UiKit.Btn) -> bool: return String(b.id).begins_with("buy_"))
		_say(goods.size() == Iap.LIST.size() - 1 and goods.all(func(b: UiKit.Btn) -> bool: return not b.enabled and b.label == ("연결 중" if on else "살 수 없음")), "no store, %s: every article says it" % ("trying" if on else "given up"))
		var again: Array = p._here.filter(func(b: UiKit.Btn) -> bool: return b.id == &"again")
		_is(again.size(), 0 if on else 1, "... and 다시 시도 is there only when nobody tries")
		if not on:
			p.pressed_button(&"again")
			_is(shop.asked, 1, "... and asks the store")
	Iap.use(null)


## A page nobody touches is drawn once and then rests (the phone must not get warm over a shop).
func _still(where: String) -> void:
	var n := [0]
	var all: Array[Node] = [G.ui.screen]
	all.append_array(G.ui.screen.find_children("*", "CanvasItem", true, false))
	for c: CanvasItem in all:
		c.draw.connect(func() -> void: n[0] += 1)
	await _wait(1.5)
	var opened: int = n[0]
	await _wait(2.0)
	_say(opened > 0 and n[0] == opened, "%s: drawn %d times while it opens, and %d times in the two seconds after" % [where, opened, n[0] - opened])


func _fits(p: SheetPage, where: String) -> void:
	if p == null:
		_say(false, where + ": the page opens")
		return
	var all := Rect2(Vector2.ZERO, p.canvas())
	var low: float = p.canvas().y - G.ui.inset_bottom
	for b in p.buttons:
		_say(all.encloses(b.rect) and b.rect.end.y <= low and b.rect.position.y >= G.ui.inset_top, "%s: %s stands on the page" % [where, b.id])
		_say(b.label == "" or UiKit.tw(b.label, b.fs, false) <= b.rect.size.x - 16.0 or b._lfs < b.fs, "%s: %s has room for its word" % [where, b.id])
		_say(not b.rect.intersects(Rect2(p.sheet.position, p.sheet.size)), "%s: %s does not lie on the sheet" % [where, b.id])
	_say(p.sheet.size.y > 300.0, "%s: the sheet has room (%d)" % [where, int(p.sheet.size.y)])
	for i in p._here.size():
		var b := p._here[i]
		_say(b.rect.position.x >= -0.5 and b.rect.end.x <= p.sheet.size.x + 0.5, "%s: %s stands on the sheet" % [where, b.id])
		_say(b.hit(b.rect.get_center() + Vector2(0.0, 47.0)) and b.hit(b.rect.get_center() - Vector2(0.0, 47.0)), "%s: %s is tall enough for a thumb" % [where, b.id])
		for j in i:
			_say(not b.rect.intersects(p._here[j].rect), "%s: %s and %s do not touch" % [where, b.id, p._here[j].id])
	for w: Dictionary in p.get("_words") if "_words" in p else []:
		var tw := UiKit.tw(w.s, w.fs, w.heavy)
		var x: float = w.x - (tw if w.al == UiKit.R else (tw * 0.5 if w.al == UiKit.C else 0.0))
		_say(x >= -1.0 and x + tw <= p.sheet.size.x + 1.0, "%s: \"%s\" fits its line" % [where, w.s])
	var purse := MetaArt.price_w(Acct.coins(), UiKit.T_BODY) + MetaArt.price_w(Acct.gems(), UiKit.T_BODY) + 44.0
	_say(UiKit.sign_w(p._title, UiKit.T_TITLE) + purse <= p.col.y, "%s: the title and what he has fit beside each other" % where)


## A finger at `at` (the page's own px), down and up, `by` px further when it leaves.
func _tap(p: UiScreen, at: Vector2, by: Vector2 = Vector2.ZERO) -> void:
	p.touch(3, at, true)
	if by != Vector2.ZERO:
		p.drag(3, at + by * 0.5)
		p.drag(3, at + by)
	p.touch(3, at + by, false)
	await _frames(2)


func _on_sheet(p: SheetPage, r: Rect2) -> Vector2:
	return p.sheet.position + r.get_center() - Vector2(0.0, p.sheet.x)


func _fingers() -> void:
	_fresh()
	_dress()
	Acct.give(Acct.COIN, 9000)
	Acct.give(Acct.GEM, 1500)
	G.ui.open_title()
	G.ui.open_page(&"shop", {})
	await _wait(0.5)
	var p := G.ui.screen as SheetPage
	var card: Dictionary = (p.get("_cards") as Array)[0]
	await _tap(p, _on_sheet(p, card.r), Vector2(0.0, -120.0))
	_say(p.over == null and not Skins.owns(card.id), "a drag over a card opens nothing")
	p.sheet.to_top()
	await _tap(p, _on_sheet(p, card.r))
	_say(p.over is BuySheet, "a tap on an offer asks")
	await _wait(0.4)
	var has := [Acct.coins(), Acct.gems()]
	p.over.back()
	await _frames()
	_say(p.over == null and not Skins.owns(card.id) and [Acct.coins(), Acct.gems()] == has, "back says no, nothing is paid")
	await _tap(p, _on_sheet(p, card.r))
	await _wait(0.4)
	await _tap(p.over, (p.over as BuySheet)._b_yes.rect.get_center())
	_say(Skins.owns(card.id) and [Acct.coins(), Acct.gems()] != has, "yes buys it")
	# the gift: an ad broken off, then one seen
	var gift := p._here.filter(func(b: UiKit.Btn) -> bool: return b.id == &"gift")[0] as UiKit.Btn
	p.sheet.to_end()
	var c := Acct.coins()
	await _tap(p, _on_sheet(p, gift.rect))
	await _wait(1.0)
	p.over.back()
	await _frames()
	_say(p.over == null and Acct.coins() == c and not Ads.showing, "an ad broken off gives nothing")
	gift = p._here.filter(func(b: UiKit.Btn) -> bool: return b.id == &"gift")[0] as UiKit.Btn
	await _tap(p, _on_sheet(p, gift.rect))
	await _wait(3.3)
	p.over.pressed_button(&"take")
	await _frames()
	_is(Acct.coins(), c + Ads.GIFT_COINS, "an ad seen gives the gift")
	# a character: asked, bought, chosen
	p.pressed_button(&"chars")
	await _frames()
	var b := p._here[1]
	await _tap(p, _on_sheet(p, b.rect))
	await _wait(0.4)
	p.over.pressed_button(&"yes")
	await _wait(0.4)
	var who := StringName(String(b.id).substr(5))
	_say(Chars.open(who) and p.over is BuySheet, "the character is his, and he is asked whether to play it")
	p.over.pressed_button(&"yes")
	await _frames()
	_is(Chars.chosen(), who, "yes chooses it")
	b = p._here[2]
	await _tap(p, _on_sheet(p, b.rect))
	await _wait(0.4)
	_say(p.over is BuySheet and String((p.over as BuySheet)._a.title).contains("모자랍니다"), "too few gems: he is told how many are missing")
	p.over.pressed_button(&"yes")
	await _frames()
	p = G.ui.screen as SheetPage
	_is(p.get("_tab"), &"gems", "... and led to where they are")
	# for money
	var g := Acct.gems()
	p.pressed_button(&"buy_gem_450")
	await _wait(0.4)
	p.over.back()
	await _frames()
	_is(Acct.gems(), g, "the store's page closed: nothing")
	p.pressed_button(&"buy_gem_450")
	await _wait(0.4)
	p.over.pressed_button(&"yes")
	await _frames()
	_is(Acct.gems(), g + 450, "bought: the gems are there")
	p.pressed_button(&"restore")
	await _frames()
	_is(p._said.words, "빠진 구매가 없습니다", "restore with nothing missing")
	p.back()
	await _frames()
	_say(not (G.ui.screen is SheetPage), "back leads home")
	# the season
	Season.gain(Season.LEVEL_XP * 2)
	G.ui.open_page(&"season", {})
	await _wait(0.5)
	p = G.ui.screen as SheetPage
	c = Acct.coins()
	var cell: Dictionary = (p.get("_cells") as Array)[0]
	p.sheet.at((cell.r as Rect2).position.y - 200.0)
	await _tap(p, _on_sheet(p, cell.r))
	_say(Season.got(1, false) and Acct.coins() == c + int(Season.reward(1, false).n), "a tap takes a reward")
	p.pressed_button(&"all")
	await _frames()
	_is(Season.waiting(), 0, "everything at once")
	p.pressed_button(&"pass")
	await _wait(0.4)
	p.over.pressed_button(&"yes")
	await _frames()
	_say(Season.paid() and Season.waiting() == 2, "the pass opens what he has reached")
	G.ui.open_title()
	await _frames()


# --- the phone's shop ---------------------------------------------------------------------------------------------------------

var _shop: IapPlay
var _store: Node
var _answer: Array = []


## A start of the app: the shop finds the plugin, `store` is what the store knows.
func _start_app(store: Node) -> void:
	if _shop != null:
		_store.deaf = true
		_shop.remove_child(_store)
		_shop.queue_free()
	_store = store
	_store.deaf = false
	_shop = IapPlay.new(_store)
	add_child(_shop)
	Iap.use(_shop)
	await _frames()


## The app is killed and started again: what the store knows stays, the account is what is on the disk.
func _killed() -> void:
	var next := Fakes.Billing.new()
	next.shelf = _store.shelf.duplicate(true)
	next.net = _store.net
	next.tag = _store.tag + "n"
	Acct.d = _read_back()
	await _start_app(next)


func _buy(id: String) -> Array:
	_answer = []
	Iap.buy(id, func(ok: bool) -> void: _answer.append(ok))
	await _frames(4)
	return _answer + [Iap.why]


func _billing() -> void:
	_say(IapPlay.make() == null and AdsMob.make() == null, "without the plugins there is no adapter")
	_fresh()
	Save.write()
	await _start_app(Fakes.Billing.new())
	_say(Iap.ready() and Iap.price("moon") == "₩1,234", "connected: the store's own prices")
	_is(await _buy("gem_80"), [true, ""], "a purchase")
	_is([Acct.gems(), _store.shelf.size()], [80, 0], "... is handed out and closed")
	_is(await _buy("gem_80"), [true, ""], "the same article again")
	_is(Acct.gems(), 160, "... is another purchase")
	_store.how = "cancel"
	_is(await _buy("gem_80"), [false, ""], "he changed his mind: nothing is said")
	_store.how = "broken"
	_is(await _buy("gem_80"), [false, IapPlay.FAILED], "the store refuses")
	# a purchase that waits
	_store.how = "pending"
	_is(await _buy("gem_1000"), [false, IapPlay.WAITS], "a payment that waits")
	_is([Acct.gems(), _store.shelf.size()], [160, 1], "... gives nothing yet and stays open")
	_shop.look()
	await _frames(4)
	_is(Acct.gems(), 160, "... also when it is asked for")
	_store.shelf[0].purchase_state = 1
	_shop.notification(NOTIFICATION_APPLICATION_RESUMED)
	await _frames(4)
	_is([Acct.gems(), _store.shelf.size()], [1160, 0], "... and comes by itself when it is paid")
	_is(Save.news, ["산 상품이 들어왔습니다: 보석 1,000"] as Array[String], "... and he is told, nobody was waiting for it any more")
	Save.news.clear()
	# owned: paid once, never finished
	_store.how = "owned"
	_store.put("gem_450", 1)
	_is(await _buy("gem_450"), [true, ""], "owned already: it is handed out now")
	_is([Acct.gems(), _store.shelf.size()], [1610, 0], "... once")
	_store.how = "owned"
	_is(await _buy("gem_450"), [false, IapPlay.FAILED], "owned, but the store shows nothing")
	# owned, and he has it: the store had not heard that it was handed out
	var held: Dictionary = _store.put("gem_450", 1)
	Iap.grant("gem_450", "play_" + String(held.purchase_token).sha256_text().substr(0, 32))
	_is(await _buy("gem_450"), [false, IapPlay.FAILED], "owned, and handed out before: he is not told that he has bought it now")
	_is([Acct.gems(), _store.shelf.size()], [2060, 0], "... it is closed at last, and pays nothing twice")
	# no ads: acknowledged, not consumed
	_store.how = "pay"
	_is(await _buy("noads"), [true, ""], "no ads")
	_say(Acct.d.noads and _store.shelf.size() == 1 and _store.shelf[0].is_acknowledged, "... is acknowledged and stays his")
	var calls: int = _store.calls.size()
	_shop.look()
	await _frames(4)
	_say(not _store.calls.slice(calls).any(func(c: String) -> bool: return c.begins_with("acknowledge") or c.begins_with("consume")), "... and that once")
	_fresh()
	Save.write()
	await _killed()
	_is([Acct.d.noads, _store.shelf.size()], [true, 1], "a new phone: no ads comes back by itself")
	# the app is killed between the payment and the grant
	_store.deaf = true
	_store.how = "pay"
	_answer = []
	Iap.buy("gem_2200", func(ok: bool) -> void: _answer.append(ok))
	await _frames(4)
	_is([_answer, Acct.gems(), _store.shelf.size()], [[], 0, 2], "killed right after paying: nothing came")
	await _killed()
	_is([Acct.gems(), _store.shelf.size()], [2200, 1], "the next start hands it out")
	await _killed()
	_is(Acct.gems(), 2200, "... and the one after that not again")
	# ... and between the grant and the store's hearing of it
	_store.net = true
	var p: Dictionary = _store.put("gem_80", 1)
	var order := "play_" + String(p.purchase_token).sha256_text().substr(0, 32)
	Iap.grant("gem_80", order)
	await _killed()
	_is([Acct.gems(), _store.shelf.size()], [2280, 1], "handed out, but the store did not hear: it is closed, not paid twice")
	# handed out, the store did not hear, and another account comes onto this phone
	_store.net = false
	p = _store.put("gem_80", 1)
	_shop._take(p)
	await _frames(4)
	_is([Acct.gems(), _store.shelf.size()], [2360, 2], "handed out, and the store did not hear it")
	var first: Dictionary = Acct.d
	_fresh()
	Iap.use(_shop)
	_store.net = true
	_shop.look()
	await _frames(4)
	_is([Acct.gems(), _store.shelf.size()], [0, 1], "another account on the same phone: it is closed, not paid a second time")
	_say(Acct.d.noads, "... but no ads belongs to whoever uses this Google account")
	Acct.d = first
	Save.write()
	# two of one article in one purchase
	_store.put("gem_80", 1, 3)
	_shop.look()
	await _frames(4)
	_is(Acct.gems(), 2360 + 240, "three at once are three")
	# no net
	_store.net = false
	_is(await _buy("gem_80"), [false, IapPlay.OFFLINE], "no net")
	var n := [-5]
	Iap.restore(func(k: int) -> void: n[0] = k)
	await _frames(4)
	_is(n[0], -1, "restore without a net says so")
	_store.net = true
	_store.put("gem_80", 1)
	Iap.restore(func(k: int) -> void: n[0] = k)
	await _frames(4)
	_is([n[0], Acct.gems()], [1, 2680], "restore finds what is missing")
	Iap.restore(func(k: int) -> void: n[0] = k)
	await _frames(4)
	_is(n[0], 0, "... and nothing when nothing is")
	# a start without a net, then with one
	var off := Fakes.Billing.new()
	off.net = false
	await _start_app(off)
	_say(not Iap.ready() and Iap.price("gem_80") == "", "a start without a net: nothing is for sale, no price is made up")
	_say(not Iap.trying() and Iap.can_try(), "... and the shop says so, it does not go on 연결 중")
	_is(await _buy("gem_80"), [false, ""], "... nothing happens")
	off.net = true
	await _wait(IapPlay.AGAIN + 0.5)
	Iap.look()
	await _frames(6)
	_say(Iap.ready(), "the net is back: the shop opens again")
	off = Fakes.Billing.new()
	off.net = false
	await _start_app(off)
	off.net = true
	Iap.look()
	await _frames(6)
	_say(not Iap.ready(), "the net is back soon after: opened anew the shop does not ask so soon")
	Iap.look(true)
	await _frames(6)
	_say(Iap.ready() and Iap.price("gem_80") != "" and not Iap.can_try(), "... but it does when he presses 다시 시도")
	# a store that falls silent, a purchase that comes hours later
	off.how = "silent"
	_answer = []
	Iap.buy("gem_80", func(ok: bool) -> void: _answer.append(ok))
	await _frames(4)
	_is(await _second("gem_450"), [false, IapPlay.BUSY], "another one while the store's page is up")
	_is(_answer, [], "the first still waits")
	_shop.notification(NOTIFICATION_APPLICATION_RESUMED)
	await _wait(IapPlay.BACK + 0.5)
	_is(_answer, [false], "back in the game and the store says nothing: the shop goes on")
	var g := Acct.gems()
	off._say(off.on_purchase_updated, {"response_code": 0, "debug_message": "", "purchases": [off.put("gem_80", 1).duplicate(true)]})
	await _frames(4)
	_is([Acct.gems(), _answer], [g + 80, [false]], "it comes after all: handed out")
	_is(_store.closed_unsaved, 0, "nothing was ever closed that was not on the disk")
	Iap.use(null)
	_shop.queue_free()
	_shop = null
	_fresh()
	Save.write()


func _second(id: String) -> Array:
	var got: Array = []
	Iap.buy(id, func(ok: bool) -> void: got.append(ok))
	await _frames(2)
	return got + [Iap.why]


# --- the phone's ads ------------------------------------------------------------------------------------------------------------

var _mob: AdsMob


func _ad_app() -> void:
	if _mob != null:
		_mob.queue_free()
	_mob = AdsMob.new(Fakes.Phone.named)
	add_child(_mob)
	Ads.use(_mob)
	await _frames(6)


func _see(how: String) -> Array:
	var got: Array = []
	Ads.show(Ads.DOUBLE, func(ok: bool) -> void: got.append(ok))
	if how == "no":
		return got
	var ad: Object = Fakes.Phone.ads.back()
	match how:
		"seen":
			ad.earn()
			await _frames()
			if not got.is_empty():
				got.append("before it closed")
			ad.close()
		"late":                           # (the reward comes a moment after the closing)
			ad.close()
			await _frames()
			ad.earn()
		"broken":
			ad.close()
		"fail":
			ad.fail()
	await _wait(1.0)
	return got


func _ads() -> void:
	var ph := Fakes.Phone
	_fresh()
	ph.fresh()
	await _ad_app()
	_is(ph.log, ["config PG", "consent", "init", "load"] as Array[String], "the order at the start (no form where none is asked for)")
	_say(Ads.ready(Ads.DOUBLE), "one ad is ready")
	_is(await _see("seen"), [true], "seen to its end")
	_say(ph.ads[0].dead and ph.ads.size() == 2 and Ads.ready(Ads.DOUBLE), "it is thrown away and the next one is loaded")
	_is(await _see("late"), [true], "the reward that comes after the closing counts")
	_mob.notification(NOTIFICATION_APPLICATION_PAUSED)
	_is(await _see("seen"), [], "closed, but the game is not in front yet: it waits")
	_mob.notification(NOTIFICATION_APPLICATION_RESUMED)
	await _frames(2)
	_say(not Ads.showing and Ads.ready(Ads.DOUBLE), "... until it is")
	_is(await _see("broken"), [false], "broken off")
	_is(await _see("fail"), [false], "it could not be shown")
	_say(Ads.ready(Ads.DOUBLE) and not Ads.showing, "and it goes on")
	# one that never says how it ended
	var got: Array = []
	var say := func(ok: bool) -> void: got.append(ok)
	Ads.show(Ads.DOUBLE, say)
	var mute: Object = ph.ads.back()
	_mob.notification(NOTIFICATION_APPLICATION_PAUSED)
	await _wait(AdsMob.NEVER + 5.0)
	_is(got, [], "it plays for %.0f s: nobody cuts it off" % (AdsMob.NEVER + 5.0))
	_mob.notification(NOTIFICATION_APPLICATION_RESUMED)
	await _wait(AdsMob.BACK - 1.0)
	_is(got, [], "back in the game: a moment for its answer")
	await _wait(1.5)
	_is([got, Ads.showing], [[false], false], "... and it says nothing: the page goes on")
	got.clear()
	Ads.show(Ads.DOUBLE, say)
	mute.earn()
	mute.close()
	mute.fail()
	await _wait(1.0)
	_is(got, [], "what it says after that does not end the next one")
	ph.ads.back().earn()
	_mob.notification(NOTIFICATION_APPLICATION_PAUSED)
	_mob.notification(NOTIFICATION_APPLICATION_RESUMED)
	await _wait(AdsMob.BACK + 0.5)
	_is(got, [true], "earned, and its closing is never said: he gets it")
	got.clear()
	Ads.show(Ads.DOUBLE, say)
	await _wait(AdsMob.NEVER + 0.5)
	_is(got, [false], "called, and nothing ever comes up: not for ever")
	# no ad comes
	ph.fill = false
	_is(await _see("seen"), [true], "the last one")
	_say(not Ads.ready(Ads.DOUBLE), "none came: nothing is offered")
	_is(await _see("no"), [false], "asked for all the same: nothing, at once")
	var n: int = ph.log.count("load")
	await _wait(AdsMob.RETRY - 5.0)
	_is(ph.log.count("load"), n, "it is not asked for again at once")
	await _wait(6.0)
	_is(ph.log.count("load"), n + 1, "but after RETRY")
	ph.fill = true
	await _wait(AdsMob.RETRY * 2.0 + 1.0)
	_say(Ads.ready(Ads.DOUBLE), "it comes again, later")
	# the form
	ph.fresh()
	ph.status = 2
	ph.choice = 2
	await _ad_app()
	_is(ph.log, ["config PG", "consent", "form", "init", "load"] as Array[String], "where the law wants it the form comes before the first ad")
	_say(Ads.has_choice(), "and he can change his mind later")
	await _choice_row(true)
	ph.fresh()
	ph.status = 2
	ph.agrees = false
	await _ad_app()
	_say(not "init" in ph.log and not Ads.ready(Ads.DOUBLE), "without leave no ad is asked for")
	ph.fresh()
	ph.net = false
	ph.status = 0
	await _ad_app()
	_say(not "init" in ph.log and not Ads.ready(Ads.DOUBLE), "no net and never asked: no ad")
	ph.net = true
	ph.status = 1
	await _wait(AdsMob.RETRY + 1.0)
	_say(Ads.ready(Ads.DOUBLE), "the net is back: the consent, then the ads")
	await _choice_row(false)
	Ads.use(null)
	_mob.queue_free()
	_mob = null


## 설정 has a row that opens the form again, where he may; elsewhere there is none.
func _choice_row(there: bool) -> void:
	G.ui.go_title()
	await _frames()
	var home: UiScreen = G.ui.screen
	home.pressed_button(&"settings")
	await _wait(0.5)
	var rows: Array = home.buttons.filter(func(b: UiKit.Btn) -> bool: return b.shown and b.look == UiKit.Btn.ROW)
	rows.sort_custom(func(a: UiKit.Btn, b: UiKit.Btn) -> bool: return a.rect.position.y < b.rect.position.y)
	_is(rows.any(func(b: UiKit.Btn) -> bool: return b.id == &"ads"), there, "설정 has its row for the ads")
	for i in rows.size():
		_say((home.get("_panel") as Rect2).encloses(rows[i].rect) and (i == 0 or is_equal_approx(rows[i].rect.position.y, rows[i - 1].rect.end.y)), "설정: %s stands in the sheet, under the one before" % rows[i].id)
	if there:
		await _tap(home, rows.filter(func(b: UiKit.Btn) -> bool: return b.id == &"ads")[0].rect.get_center())
		_is(Fakes.Phone.log.back(), "choice", "... and it opens the form")


# --- the revive --------------------------------------------------------------------------------------------------------------------

## A fight at stage 5, with everything that is waiting on its way.
func _fight(to: int = Director.Phase.FIGHT) -> void:
	G.args["autopick"] = "0.05"
	G.cheat_invincible = true
	G.ui.close_screen()
	G.world.paused = false
	G.dir.start_stage = 5
	G.dir.start_job = &"knight"
	G.dir.start_run()
	await _until_phase(to)
	if to == Director.Phase.FIGHT:
		await _wait(2.0)
	G.cheat_invincible = false


func _until_phase(to: int) -> void:
	var end := G.rt + 40.0
	while G.dir.phase != to and G.rt < end:
		await get_tree().process_frame
	if G.dir.phase != to:
		_say(false, "the fight comes to phase %d (it stays in %d, page %s)" % [to, G.dir.phase, G.ui.screen])


## A blow he cannot live through, as an enemy gives it. (Again, if a card or a straw man stood in between.)
func _kill() -> void:
	for i in 60:
		if G.player.dead:
			return
		G.player.invuln_until = 0.0
		G.world.hurt_player(99999.0, G.player.position + Vector2(20.0, 0.0))
		if not G.player.dead:
			await get_tree().process_frame
	_say(false, "he can be killed")


## Waits for the question (or the result). Returns which page is up.
func _page_up() -> String:
	var to := G.rt + 8.0
	while G.ui.screen == null and G.rt < to:
		await get_tree().process_frame
	await _wait(0.7)
	return "" if G.ui.screen == null else (G.ui.screen.get_script() as Script).resource_path.get_file().get_basename()


func _runs() -> int:
	return Acct.stat("run")


func _see_ad(take: bool) -> void:
	G.ui.screen.pressed_button(&"up")
	await _wait(3.3)
	if take:
		G.ui.screen.over.pressed_button(&"take")
	else:
		G.ui.screen.over.back()
	await _frames(1)


## What must be so in the moment he stands again, and for the three seconds after it.
func _stands(where: String) -> void:
	var p := G.player
	_say(G.ui.screen == null and not p.dead and G.dir.phase == Director.Phase.FIGHT and not G.world.paused, where + ": he fights again")
	_say(G.dir.round_show.ground() == Pal.LIGHT, where + ": on white (it was grey while he lay there)")
	_say(absf(p.hp / p.max_hp - Director.REVIVE_HP) < 0.01, "%s: with half his health (%.2f)" % [where, p.hp / p.max_hp])
	_say(not p.input_locked, where + ": the thumb has him again")
	_say(G.dir.stage_time <= Director.ROUND_LIMIT - Director.REVIVE_TIME + 0.1, where + ": the clock leaves him his time")
	var held := 0
	var all := 0
	for e in G.world.enemies:
		if not e.dead:
			all += 1
			held += 1 if e.stun_t > 0.0 else 0
	_say(held == all and all > 0, "%s: who stands around him is stunned (%d of %d)" % [where, held, all])
	var hp := p.hp
	var from := G.t
	var tried := 0
	while G.t < from + Director.REVIVE_SAFE - 0.1:
		await get_tree().process_frame
		tried += 1
		for e in G.world.enemies:
			if not e.dead:
				e.hurt_player(50.0)
	_say(p.hp >= hp - 0.01 and tried > 5, "%s: nobody hurts him for %.0f s (%d tries)" % [where, Director.REVIVE_SAFE, tried])
	await _wait(0.4)
	G.world.hurt_player(1.0, p.position + Vector2(20.0, 0.0))
	_say(p.hp < hp, where + ": and then they can again")


func _revive() -> void:
	_fresh()
	# in the fight, and at the face-off before it
	for ph: int in [Director.Phase.FIGHT, Director.Phase.INTRO]:
		var where := "fight" if ph == Director.Phase.FIGHT else "face-off"
		await _fight(ph)
		if ph == Director.Phase.FIGHT:
			G.dir.stage_time = Director.ROUND_LIMIT - 5.0
		var runs := _runs()
		await _kill()
		_is(await _page_up(), "revive_screen", where + ": he is asked")
		_say(not Save.has_run(), where + ": while he is asked nothing is saved")
		_say(G.dir.round_show.ground() != Pal.LIGHT, where + ": he lies on grey")
		var before := G.t
		await _wait(5.0)
		_say(G.ui.screen != null and is_equal_approx(before, G.t), where + ": it waits as long as he likes, and the fight stands still")
		await _see_ad(true)
		await _stands(where)
		_is(_runs(), runs, where + ": the run is not over")
		# the second time there is no question
		await _kill()
		_is(await _page_up(), "result_screen", where + ": no second time")
		_is(_runs(), runs + 1, where + ": the result comes once")
		_say(bool(G.last_result.revived) and not Save.has_run(), where + ": the run is over for good")
	# declined
	await _fight()
	var runs2 := _runs()
	await _kill()
	await _page_up()
	var asked: UiScreen = G.ui.screen
	asked.pressed_button(&"end")
	asked.pressed_button(&"end")
	asked.pressed_button(&"up")
	_is(await _page_up(), "result_screen", "declined: the result")
	_is([_runs(), Save.has_run(), FileAccess.file_exists(Save.run_path(Save.slot))], [runs2 + 1, false, false], "declined: once, and no run is left")
	# broken off, then seen
	await _fight()
	await _kill()
	await _page_up()
	await _see_ad(false)
	_say(G.ui.screen != null and G.player.dead and not Save.has_run() and String(G.ui.screen.get("_note")) != "", "broken off: he lies there, nothing is saved, he is told")
	await _see_ad(true)
	await _stands("tried again")


func _revive2() -> void:
	_fresh()
	# killed while the ad plays
	await _fight()
	await _kill()
	await _page_up()
	G.ui.screen.pressed_button(&"up")
	await _wait(1.0)
	get_parent().notification(NOTIFICATION_APPLICATION_PAUSED)      # (a real ad sends the game to the back)
	Save._wait_run()
	var file := FileAccess.get_file_as_string(Save.run_path(Save.slot))
	_say(file.length() > 100, "the ad plays: the run is on the disk")
	get_parent().notification(NOTIFICATION_APPLICATION_RESUMED)
	G.ui.screen.over.back()
	await _frames(2)
	_say(not Save.has_run(), "(this one was broken off)")
	G.ui.screen.pressed_button(&"end")
	await _page_up()
	G.ui.go_title()
	await _frames(3)
	var f := FileAccess.open(Save.run_path(Save.slot), FileAccess.WRITE)
	f.store_string(file)
	f.close()
	Save._load_runs()
	_say(Save.has_run() and bool(Save.run.revived), "killed: the next start finds the run, already revived")
	G.ui.resume_game()
	await _frames(3)
	_say(not G.player.dead and absf(G.player.hp / G.player.max_hp - Director.REVIVE_HP) < 0.01 and G.dir.stage == 5,
		"이어하기: he stands in stage %d with %.2f of his health" % [G.dir.stage, G.player.hp / G.player.max_hp])
	await _until_phase(Director.Phase.FIGHT)
	await _wait(1.5)
	await _kill()
	_is(await _page_up(), "result_screen", "이어하기: no second revive")
	# the time is up
	await _fight()
	G.dir.stage_time = Director.ROUND_LIMIT - 0.2
	_is(await _page_up(), "result_screen", "the time is up: nothing is asked")
	_say(bool(G.last_result.late), "... and the result says why")
	# no ads
	await _fight()
	Acct.d.noads = true
	await _kill()
	await _page_up()
	_is((G.ui.screen.get("_b_up") as UiKit.Btn).label, "부활", "who bought the ads away reads just that")
	G.ui.screen.pressed_button(&"up")
	await _frames(1)
	await _stands("no ads")
	Acct.d.noads = false
	# nobody to ask, nothing to offer
	await _fight()
	G.bot = true
	_say(not G.dir.can_revive(), "a bot is not asked")
	G.bot = false
	_say(G.dir.can_revive(), "(a person is)")
	Ads.use(Silent.new())
	await _kill()
	_is(await _page_up(), "result_screen", "no ad to be had: the result, no promise")
	Ads.use(null)
	# the coins once more, on the result page
	G.last_result["coins"] = 300
	G.ui.open_result(G.last_result)
	await _wait(0.6)
	var c := Acct.coins()
	var r: UiScreen = G.ui.screen
	_say((r.get("_b_double") as UiKit.Btn).shown, "the result offers the coins twice")
	r.pressed_button(&"double")
	await _wait(3.3)
	r.over.pressed_button(&"take")
	await _wait(0.5)
	_say(Acct.coins() == c + 300 and not (r.get("_b_double") as UiKit.Btn).shown, "once")
	G.ui.open_result(G.last_result)
	await _wait(0.6)
	_say(not (G.ui.screen.get("_b_double") as UiKit.Btn).shown and bool(G.ui.screen.get("_twice")), "opened again it remembers")


# --- the sums -------------------------------------------------------------------------------------------------------------------------

## WHAT A RUN HOLDS, by how far it gets: measured with the bot at --bot-skill=0.7 and never dying (knight and archer, stages 1 to 30,
## seeds 1 and 2, 2026-12-28): [minutes, kills, without a blow, within FAST seconds, 프리즘 augments]. "Low" (under 30 % of his health) the
## bot cannot say, it was filled up again: one in ten stages is assumed.
const RUN := {12: [5.4, 285, 6, 3, 1], 20: [10.1, 565, 8, 3, 1], 30: [18.5, 925, 10, 3, 2]}
const DAYS := 168                      # six seasons


## One player, every day the same. He takes every reward, and saves his coins for the characters until he has them all and only then buys skins
## (`skins_first`: he buys every skin on offer he can pay, characters only from what is left), his gems into the 프리즘 characters. `with_ads`: he sees every ad there is (coins twice, the gifts). Returns {"quest": {job: day}, "coin": {job: day}, "prism": [days], "skins": n, …}.
func _live(runs: int, stage: int, skins_first: bool, with_ads: bool = false) -> Dictionary:
	_fresh()
	_dress()
	Cal.offset = (Cal.SEASON_ONE - Cal.today()) * DAY              # (the first day of a season)
	var r: Array = RUN[stage]
	var out := {"quest": {}, "coin": {}, "prism": [], "skins": [], "coins": 0, "gems": 0, "top": 0, "early": 0, "level": 0}
	var owned := Skins._owned.size()
	var best := 0
	for day in range(1, DAYS + 1):
		var had := [Acct.coins(), Acct.gems()]
		if with_ads:
			for i in Ads.GIFTS:
				Ads.take_gift()
		for n in runs:
			var paid := 0
			for st in range(1, stage):
				var share := func(all: int) -> int: return all * st / (stage - 1) - all * (st - 1) / (stage - 1)
				paid += Quests.stage_won({"land": 1, "stage": st, "job": [&"knight", &"batter", &"cook"][(day + n) % 3], "boss": st % 5 == 0, "time": 10.0 if share.call(int(r[3])) > 0 else 40.0,
					"hurt": 0 if share.call(int(r[2])) > 0 else 3, "hp": 0.2 if st % 10 == 4 else 0.7, "kills": share.call(int(r[1])), "combo": 30, "best": best})
				if share.call(int(r[4])) > 0:
					Quests.note(&"prism", 1)
			best = maxi(best, stage)
			if with_ads:
				Acct.give(Acct.COIN, paid)
			Quests.run_over({"stage": stage, "rid": ""})
		for q in Quests.daily():
			Quests.claim(&"day", q.id)
		for q in Quests.weekly():
			Quests.claim(&"week", q.id)
		for f in Quests.feats():
			while not Quests.claim_feat(f.id).is_empty():
				pass
		Season.claim_all()
		if Season.level() == Season.LEVELS and out.top == 0:
			out.top = day
		out.coins += Acct.coins() - had[0]
		out.gems += Acct.gems() - had[1]
		if day == 28:
			out.early = out.gems
			out.level = Season.level()
		# the quests alone (as if he never bought anything)
		for id: StringName in Chars.QUEST:
			if not out.quest.has(id) and Chars.quest_done(id):
				out.quest[id] = day
		# what he buys
		for turn in 2:
			if (turn == 0) == skins_first:
				var sold := skins_first or _cheapest() == &""         # (who saves for a character buys nothing else)
				while sold:
					sold = false
					for id in Shop.offers():
						if not Skins.owns(id) and Shop.skin_price(id).cur == Acct.COIN and Shop.buy_skin(id):
							sold = true
			else:
				var next := _cheapest()
				while next != &"" and Chars.buy(next):
					out.coin[next] = day
					next = _cheapest()
		for id in JobDB.playable():
			if JobDB.rarity(id) == Rarity.PRISM and Chars.buy(id):
				out.prism.append(day)
		if day % 28 == 0:
			out.skins.append(Skins._owned.size() - owned)
			owned = Skins._owned.size()
		Cal.offset += DAY
	return out


## The character he saves his coins for: the cheapest one whose quest he has not done, and of two at the same price the one whose quest
## is further from done (both stand on its page).
func _cheapest() -> StringName:
	var got: StringName = &""
	var least := INF
	for id: StringName in Chars.QUEST:
		if Chars.open(id) or Chars.quest_done(id):
			continue
		var at := Chars.quest_at(id)
		var much := float(Chars.price(id)[1]) + float(at[0]) / float(at[1])
		if much < least:
			least = much
			got = id
	return got


func _when(d: Dictionary, id: StringName) -> String:
	return "%4d" % int(d[id]) if d.has(id) else "   -"


func _econ() -> void:
	var ids: Array[StringName] = []
	for grade: int in [Rarity.RARE, Rarity.EPIC]:
		for id: StringName in Chars.QUEST:
			if JobDB.rarity(id) == grade:
				ids.append(id)
	var all := {}
	for many: int in [1, 3]:
		for far: int in RUN:
			all["%d x %d" % [many, far]] = _live(many, far, false)
	print("ECON the day on which each character is his by its QUEST (runs a day x stage reached; - = not in %d days)" % DAYS)
	print("ECON %-9s %s" % ["", "  ".join(all.keys())])
	for id in ids:
		print("ECON %-9s %s" % [id, "   ".join(all.values().map(func(o: Dictionary) -> String: return _when(o.quest, id)))])
	print("ECON the day on which he has saved the COINS for it, when he buys the cheapest one whose quest is furthest from done")
	for id in ids:
		print("ECON %-9s %s" % [id, "   ".join(all.values().map(func(o: Dictionary) -> String: return _when(o.coin, id)))])
	for k: String in all:
		var o: Dictionary = all[k]
		var runs := int(k.get_slice(" x ", 0))
		var stage := int(k.get_slice(" x ", 1))
		var other := _live(runs, stage, true)
		print("ECON %s, %d minutes a day" % [k, roundi(float(RUN[stage][0]) * runs)])
		print("ECON     coins %d a day (%d with every ad), gems %.1f a day, %d in the first four weeks" % [o.coins / DAYS, _live(runs, stage, false, true).coins / DAYS,
			float(o.gems) / DAYS, o.early])
		print("ECON     a 프리즘 character from free gems on day %s; the first season ends on level %d, one is full for the first time on day %s" % [o.prism, o.level, o.top if o.top > 0 else "-"])
		print("ECON     new skins every four weeks (free side of the season, and coins): %s; when he buys skins before characters %s" % [o.skins, other.skins])
	# what is wanted of it: whoever plays every day gets on without paying, and money is a short cut
	for row: Array in [["1 x 20", 7, 35, 21, 45], ["1 x 12", 14, 60, 35, 63], ["3 x 20", 5, 21, 10, 28]]:
		var o: Dictionary = all[row[0]]
		for id in ids:
			var day: int = mini(o.quest.get(id, 999), o.coin.get(id, 999))
			_say(day <= int(row[1 if JobDB.rarity(id) == Rarity.RARE else 2]), "%s: %s is his after %d days" % [row[0], id, day])
		_say(o.prism.size() > 0 and o.prism[0] >= int(row[3]) and o.prism[0] <= int(row[4]), "%s: the first 프리즘 character from free gems on day %s" % [row[0], o.prism])
	# the season, for the ordinary player the founder named: 15 stages and the three quests of the day
	var plain := float(Season.LEVELS * Season.LEVEL_XP) / float(15 * Quests.STAGE_XP + Quests.ASKED * int(Quests.DAILY_PAY.xp))
	print("ECON season: %d points; 15 stages and %d quests a day are %d: full after %.1f of 28 days (%.0f %%), with one weekly quest a week after %.1f"
		% [Season.LEVELS * Season.LEVEL_XP, Quests.ASKED, 15 * Quests.STAGE_XP + Quests.ASKED * int(Quests.DAILY_PAY.xp), plain, plain / 28.0 * 100.0,
		float(Season.LEVELS * Season.LEVEL_XP) / (float(15 * Quests.STAGE_XP + Quests.ASKED * int(Quests.DAILY_PAY.xp)) + float(Quests.WEEKLY_PAY.xp) / 7.0)])
	_say(plain / 28.0 > 0.55 and plain / 28.0 < 0.68, "the season is full after about 60 %% of its days (%.2f)" % (plain / 28.0))
	_fresh()
