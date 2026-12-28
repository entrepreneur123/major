class_name Ads
## REWARDED ADS, and only those: the player presses a button that says so, sees one ad and gets what the button said. Nothing is ever
## shown to him unasked (no banners, no ads between stages).
##
##   REVIVE   stands the fallen hero up, once a run (Director)
##   DOUBLE   the coins of the run that is over once more (the result page)
##   GIFT     the shop's free gift, GIFTS a day
##
## Who bought "광고 제거" (Acct.d.noads) gets all of it at once, without the ad.
##
## WHERE THE AD COMES FROM: `_maker` (AdsMob, when the phone has the plugin), else in a TEST BUILD a page of our own that says it is
## a test and counts down (Ui.open_test_ad), else there is none and ready() says no: then no button offers one.
## A test build is one exported with the feature "testshop" (export_presets.cfg; build_aab.sh takes it out), or the editor.

const REVIVE := &"revive"
const DOUBLE := &"double"
const GIFT := &"gift"
const GIFTS := 3
const GIFT_COINS := 120

static var _maker: Object = null             # has ready(kind) -> bool and show(kind, done: Callable(bool))
static var showing: bool = false             # one is on the screen: the app going to the back is no leaving
static var as_sold: bool = false             # (tests) as if this were the build that lies in the store


static func testing() -> bool:
	return not as_sold and (OS.has_feature("testshop") or OS.has_feature("editor"))


static func use(maker: Object) -> void:
	_maker = maker


## Once, when the app starts: the phone's ads and the phone's shop, where there are such.
static func begin(under: Node) -> void:
	var ads := AdsMob.make()
	if ads != null:
		under.add_child(ads)
		use(ads)
	var shop := IapPlay.make()
	if shop != null:
		under.add_child(shop)
		Iap.use(shop)


## A class that a plugin in res://addons brings along, or null. (Written as a name it would keep the game from compiling without it.)
static func plugin_class(name: String) -> GDScript:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == StringName(name):
			return load(c.path) as GDScript
	return null


## Has he, by the law of his country, the right to change what he allowed the ads? (Then the settings need a row that opens it.)
static func has_choice() -> bool:
	return _maker != null and _maker.has_method("has_choice") and _maker.has_choice()


static func open_choice() -> void:
	if has_choice():
		_maker.open_choice()


## Are they the phone's own, from Google? (Then 앱 정보 has to say what Google does with them.)
static func on_phone() -> bool:
	return _maker != null


## Does this build show ads at all? (Where it does not, no page speaks of them.)
static func there() -> bool:
	return on_phone() or testing()


## Can what `kind` stands for be had right now?
static func ready(kind: StringName) -> bool:
	if kind == GIFT and gifts_left() <= 0:
		return false
	if none_needed():
		return true
	if _maker != null:
		return _maker.ready(kind)
	return testing() and G.ui != null and G.ui.has_method("open_test_ad")


## He has bought the ads away.
static func none_needed() -> bool:
	return bool(Acct.d.noads)


## Show it, then `done.call(true)` when it was seen to its end (false: broken off, or none came).
static func show(kind: StringName, done: Callable) -> void:
	if showing or not ready(kind):
		done.call(false)
		return
	if none_needed():
		done.call(true)
		return
	showing = true
	var over := func(ok: bool) -> void:
		showing = false
		done.call(ok)
	if _maker != null:
		_maker.show(kind, over)
	else:
		G.ui.open_test_ad(kind, over)


## (The coins say how many were taken: they stand in the wallet under their day. A clock set ahead day by day only brings the gifts of
## days to come sooner.)
static func gifts_left() -> int:
	return maxi(0, GIFTS - Acct.came_in(Acct.COIN, _gift_row()) / GIFT_COINS)


## A day's gifts in the wallet, without the phone at its end: what each of two phones has earned with an ad is his.
static func _gift_row() -> String:
	var day := int(Quests.day().n)
	return Season.row_of(day, "g%d_" % day)


## The free gift was earned: its coins.
static func take_gift() -> int:
	if gifts_left() <= 0:
		return 0
	Acct.give(Acct.COIN, GIFT_COINS, _gift_row() + Acct.dev)
	Save.write()
	return GIFT_COINS


## The coins of a run that is over can be had once more, ONCE. What he had doubled stands beside the ended runs in his account
## ("x2_" + the run's name), so neither opening the page again nor a second phone gives them another time.
static func doubled(rid: String) -> bool:
	return Acct.run_ended("x2_" + rid)


## Returns what came in (0 = he had them already).
static func take_double(rid: String, coins: int) -> int:
	if rid == "" or coins <= 0 or doubled(rid):
		return 0
	Acct.end_run("x2_" + rid)
	Acct.give(Acct.COIN, coins, Season.row_of(int(Quests.day().n), "x_" + rid))
	Save.write()
	return coins
