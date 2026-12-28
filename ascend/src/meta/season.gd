class_name Season
## THE SEASON (시즌 패스): four weeks (Cal) with LEVELS levels. Playing and quests give points (gain), a level is LEVEL_XP of them.
## Every level has a reward for everybody and another for those who bought this season's pass (Iap "season"). Bought late, the
## pass gives everything up to the level reached at once.
##
## A reward is taken by the player (claim). What he had reached but not taken when the season ends is given to him then (close): nobody
## loses what he played for. Each reward stands in the wallet under its own name ("s3_f7"), so none is paid twice, however often a
## season is closed: by each of his phones, or because the date was wrong once.
##
## The skins are the season's own (Skins.season_skins of Cal.season_set): FREE_SKIN of them on the free side, the others on the
## paid one. When a season's skins come round again and he has one already, he gets SKIN_GEMS in its place.

## HOW LONG IT TAKES (store_check --sc=econ prints and holds it): an ordinary day is 15 won stages and the three quests of the day,
## 15 x 3 + 3 x 40 = 165 points. 30 levels of 100 are 3,000 points = 18.2 of the 28 days (65 %), and 16.1 (58 %) with one quest of the week
## done every week. So whoever misses ten days still gets everything.

const LEVELS := 30
const LEVEL_XP := 100
const SKIN_GEMS := 100
const FREE_SKIN := {15: 0}                            # level -> which of the season's skins
const PAID_SKIN := {1: 1, 8: 2, 15: 3, 22: 4, 30: 5}


static func now() -> Dictionary:
	roll()
	return Acct.d.season


static func number() -> int:
	return int(now().n)


static func gain(xp: int) -> void:
	if xp > 0:
		now().xp = int(now().xp) + xp
		Save.soil()


static func level() -> int:
	return mini(int(now().xp) / LEVEL_XP, LEVELS)


## Points into the next level.
static func into() -> int:
	return LEVEL_XP if level() >= LEVELS else int(now().xp) % LEVEL_XP


static func paid() -> bool:
	return bool(now().paid)


## What a level gives: {"cur", "n"} or {"skin", "cur", "n"} (the gems he gets if he has it).
static func reward(lv: int, on_paid: bool, season: int = 0) -> Dictionary:
	var which := PAID_SKIN if on_paid else FREE_SKIN
	if which.has(lv):
		var skins := Skins.season_skins(Cal.season_set(season if season > 0 else number()))
		var i := int(which[lv])
		if i < skins.size():
			return {"skin": skins[i], "cur": Acct.GEM, "n": SKIN_GEMS}
	if on_paid:
		return {"cur": Acct.GEM, "n": 40} if lv % 3 == 0 else {"cur": Acct.COIN, "n": 500}
	return {"cur": Acct.GEM, "n": 15} if lv % 5 == 0 else {"cur": Acct.COIN, "n": 150}


static func _key(lv: int, on_paid: bool) -> String:
	return ("p%d" if on_paid else "f%d") % lv


## The name in the wallet of what is paid once in the season of that day (Acct "w").
static func row_of(day: int, what: String) -> String:
	return "s%d_%s" % [Cal.season_of(day), what]


static func got(lv: int, on_paid: bool) -> bool:
	return (now().got as Dictionary).has(_key(lv, on_paid))


static func ready(lv: int, on_paid: bool) -> bool:
	return lv >= 1 and lv <= level() and (paid() or not on_paid) and not got(lv, on_paid)


static func claim(lv: int, on_paid: bool) -> bool:
	if not ready(lv, on_paid):
		return false
	_give(Acct.d.season, lv, on_paid)
	Save.write()
	Acct.changed.emit()
	return true


## Everything that is there to be taken, at once. Returns how many.
static func claim_all() -> int:
	var n := _rest(now())
	if n > 0:
		Save.write()
		Acct.changed.emit()
	return n


static func waiting() -> int:
	var n := 0
	for lv in range(1, level() + 1):
		n += (1 if ready(lv, false) else 0) + (1 if ready(lv, true) else 0)
	return n


static func _give(s: Dictionary, lv: int, on_paid: bool) -> void:
	s.got[_key(lv, on_paid)] = 1
	var r := reward(lv, on_paid, int(s.n))
	var what := "s%d_%s" % [int(s.n), _key(lv, on_paid)]
	if r.has("skin") and not Skins.owns(r.skin):
		Skins.take(r.skin, false)
	elif not Acct.paid_for(what):
		Acct.give(r.cur, int(r.n), what)


static func _rest(s: Dictionary) -> int:
	var n := 0
	for lv in range(1, mini(int(s.xp) / LEVEL_XP, LEVELS) + 1):
		for p: bool in [false, true]:
			if (p and not bool(s.paid)) or s.got.has(_key(lv, p)):
				continue
			_give(s, lv, p)
			n += 1
	return n


## A new season has begun: the old one goes to the others he has played in (Acct "past"), and the count starts anew. Or the date was wrong
## and is right again: then the season it is now is found there as he left it. (The day comes from Quests.day(), which writes it down.)
static func roll() -> void:
	var n := Cal.season_of(int(Quests.day().n))
	var s: Dictionary = Acct.d.season
	if int(s.n) == n:
		return
	var past: Dictionary = Acct.d.past
	if int(s.n) > 0:
		past[str(int(s.n))] = s
	Acct.d.season = past.get(str(n), {"n": n, "xp": 0, "paid": false, "got": {}})
	past.erase(str(n))
	Acct.settle(Acct.d)                       # (whether its pass is his follows from what he has bought)
	close()
	Save.soil()


## Everything that was reached in the seasons before this one and not taken.
static func close() -> void:
	var some := 0
	for s: Dictionary in Acct.d.past.values():
		some += _rest(s) if int(s.n) < int(Acct.d.season.n) else 0
	if some > 0:
		Save.news.append("지난 시즌에 받지 않은 보상을 모두 넣어 두었습니다")
