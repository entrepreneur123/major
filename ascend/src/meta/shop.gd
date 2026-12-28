class_name Shop
## WHAT IS SOLD FOR COINS AND GEMS: the skins (their price goes by grade alone), today's offers, and the 프리즘 characters
## (Chars.PRICE). What is sold for money is Iap's.
##
## TODAY'S OFFERS: OFFERS skins he does not have, cheaper by OFF for this day; the same for everybody who has the same skins left.
## Every skin that is for sale can be bought on any day at its price (the wardrobe): an offer is never the only chance.
##
## THE PRICES are worked out with store_check --sc=econ. Who plays one run a day to stage 20 (ten minutes) earns about 1,100 coins and 34
## gems a day: a plain skin is four days of that and a rare one nine (three and six on offer), an epic one a week, a 프리즘 one eighteen days.

const SKIN := {
	Rarity.COMMON: [Acct.COIN, 4000], Rarity.RARE: [Acct.COIN, 10000], Rarity.EPIC: [Acct.GEM, 250], Rarity.PRISM: [Acct.GEM, 600],
}
const OFFERS := 4
const OFF := 0.3


## {"cur", "n", "was"} (was = the price before today's offer, else the same). {} = it is not for sale.
static func skin_price(id: StringName) -> Dictionary:
	if Skins.from_of(id) != &"shop":
		return {}
	var p: Array = SKIN[Skins.grade_of(id)]
	var n := int(p[1])
	return {"cur": p[0], "n": roundi(float(n) * (1.0 - OFF)) if id in offers() else n, "was": n}


## `asked`: the price he has said yes to. The day may have ended while he was reading it: then nothing is taken that he was not told.
static func buy_skin(id: StringName, asked: int = -1) -> bool:
	var p := skin_price(id)
	if p.is_empty() or Skins.owns(id) or (asked >= 0 and int(p.n) != asked):
		return false
	return Acct.buy(p.cur, int(p.n), func() -> void:
		_bought(id)
		Skins.take(id), "k_" + String(id))


## Today's offers. One that was bought as an offer stays in its place until tomorrow. (Every skin has a number of its own for the
## day and the lowest are shown, so buying one does not deal the others anew.)
static func offers() -> Array[StringName]:
	var day := Quests.day()
	if _day == int(day.n) and _own == Skins.turn:
		return _offers
	_day = int(day.n)
	_own = Skins.turn
	var pool: Array[Array] = []
	for r in Skins.LIST:
		if Skins.from_of(r.id) == &"shop" and (not Skins.owns(r.id) or day.got.has("o_" + String(r.id))):
			pool.append([("%s %d" % [r.id, _day]).md5_text(), r.id])     # (hash() of two days in a row puts them in the same order)
	pool.sort()
	_offers = []
	for i in mini(OFFERS, pool.size()):
		_offers.append(pool[i][1])
	return _offers


static var _day: int = -1
static var _own: int = -1
static var _offers: Array[StringName] = []


static func _bought(id: StringName) -> void:
	if id in offers():
		Quests.day().got["o_" + String(id)] = 1
