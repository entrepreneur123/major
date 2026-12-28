class_name Iap
## WHAT IS SOLD FOR MONEY. Nothing is drawn by lot: every article says exactly what it gives.
##
##   gem_*    gems at once
##   moon     월간 보석: MOON_NOW gems at once and MOON_DAY every day for MOON_DAYS days (taken on the shop's page). Bought again before
##            it is over, the days are added
##   season   the paid side of the season that runs (Season)
##   noads    광고 제거: everything an ad gives comes without it, for good
##
## The price shown is the store's own (`_maker.price`), in the buyer's currency; `won` is what the store is to be set to, and what a
## test build shows.
##
## WHERE THE MONEY GOES: `_maker` (IapPlay, when the phone has the plugin), else in a TEST BUILD a page that says it is a test and
## costs nothing (Ui.open_test_buy), else nothing is for sale (there() = false, and no page speaks of money).
##
## BEFORE THE FIRST REAL SALE (store/README.md): this phone believes the store's answer by itself, and a purchase that is given back
## later takes nothing back. The server has to look every purchase up at Google and to hear of the ones that were given back.
##
## A PURCHASE IS HANDED OUT EXACTLY ONCE: grant() writes the order's number down with what it gave, in the same write of the file;
## an order the store reports again (the app was closed in between, 구매 복원) is not paid twice. The store is told that it is done
## only after that write is on the disk (Save.stored).

const MOON_NOW := 300
const MOON_DAY := 50
const MOON_DAYS := 30

const LIST: Array[Dictionary] = [
	{"id": "gem_80", "gem": 80, "won": 1200, "name": "보석 80"},
	{"id": "gem_450", "gem": 450, "won": 5900, "name": "보석 450"},
	{"id": "gem_1000", "gem": 1000, "won": 12000, "name": "보석 1,000"},
	{"id": "gem_2200", "gem": 2200, "won": 25000, "name": "보석 2,200"},
	{"id": "gem_4800", "gem": 4800, "won": 49000, "name": "보석 4,800"},
	{"id": "moon", "won": 5900, "name": "월간 보석"},
	{"id": "season", "won": 9900, "name": "시즌 패스"},
	{"id": "noads", "won": 9900, "name": "광고 제거", "once": true},
]

static var _maker: Object = null             # has ready(), price(id) -> String, buy(id, done), restore(done), look()
static var why: String = ""                  # what to tell him after a purchase that did not come about ("" = he changed his mind)


static func use(maker: Object) -> void:
	_maker = maker


static func row(id: String) -> Dictionary:
	for r in LIST:
		if r.id == id:
			return r
	return {}


## Is it the phone's own shop, Google's?
static func on_phone() -> bool:
	return _maker != null


## Does this build sell anything for money? Not the one for the store without the store's plugin or without all it has to say (Seller).
static func there() -> bool:
	return Ads.testing() or (on_phone() and Seller.known())


static func ready() -> bool:
	if _maker != null:
		return there() and _maker.ready()
	return there() and G.ui != null and G.ui.has_method("open_test_buy")


## The price in words. "" = the store has not told it yet: then the article cannot be bought, and no price is made up for it.
static func price(id: String) -> String:
	if _maker != null:
		return String(_maker.price(id))
	return "₩%s" % TallyRows.num(int(row(id).get("won", 0)))


## Is it his already, or not to be had now? ("noads" and this season's pass are bought once.)
static func has(id: String) -> bool:
	match id:
		"noads":
			return bool(Acct.d.noads)
		"season":
			return Season.paid()
	return false


## Buy it, then done.call(true) when it is his. (false: he changed his mind, or the store said no.)
static func buy(id: String, done: Callable) -> void:
	why = ""
	if row(id).is_empty() or has(id) or not ready():
		done.call(false)
		return
	if _maker != null:
		_maker.buy(id, done)
		return
	G.ui.open_test_buy(id, func(ok: bool) -> void:
		done.call(ok and grant(id, "test_" + Acct.new_id())))


## Look for what was paid for and never handed out (a new phone, a purchase that was cut off). done.call(n): so many were found,
## 0 = nothing was missing, -1 = the store does not answer.
static func restore(done: Callable) -> void:
	if _maker != null:
		_maker.restore(done)
	else:
		done.call(0 if ready() else -1)


## The shop's page opens: prices and unfinished purchases that did not come so far are asked for again.
static func look() -> void:
	if _maker != null:
		_maker.look()


## The store says that `order` of article `id` is paid. Returns whether what it gives is on the disk (now or since before).
static func grant(id: String, order: String) -> bool:
	if row(id).is_empty() or order == "":
		return false
	if not Acct.d.orders.has(order):
		Acct.d.orders[order] = id
		var today := Cal.today(int(Acct.d.day.n))
		match id:
			"noads":
				Acct.d.noads = true
			"season":
				Acct.d.passes[order] = Season.number()
				Acct.settle(Acct.d)                   # (bought twice, on two phones: the second one is gems)
			"moon":
				Acct.d.moon.buys[order] = today
				Acct.settle(Acct.d)
				Acct.give(Acct.GEM, MOON_NOW)
			_:
				Acct.give(Acct.GEM, int(row(id).gem))
		Save.write()
		Acct.changed.emit()
	return Save.stored


# --- the monthly gems -----------------------------------------------------------------------------------------

## Days it still runs, today with it (0 = none is running).
static func moon_left() -> int:
	return maxi(0, int(Acct.d.moon.until) - Cal.today(int(Acct.d.day.n)) + 1)


## Days that are paid for and not yet taken: a day he did not come is not lost, it lies there with the next one.
static func moon_due() -> int:
	var today := Cal.today(int(Acct.d.day.n))
	var n := 0
	for span: Array in Acct.moon_days(Acct.d.moon.buys):
		n += maxi(0, mini(int(span[1]), today) - maxi(int(span[0]), int(Acct.d.moon.last) + 1) + 1)
	return n


## Take them. Returns the gems.
static func take_moon() -> int:
	var days := moon_due()
	if days <= 0:
		return 0
	Acct.d.moon.last = maxi(int(Acct.d.moon.last), Cal.today(int(Acct.d.day.n)))
	Acct.give(Acct.GEM, MOON_DAY * days)
	Save.write()
	return MOON_DAY * days
