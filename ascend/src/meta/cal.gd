class_name Cal
## What day it is: everything that comes round again (daily and weekly quests, the shop's offers, the season, the monthly gems)
## asks here and nowhere else.
##
## A DAY is the player's own (midnight where the phone is), counted from 1970-01-01. A WEEK begins on Monday. A SEASON lasts
## SEASON_WEEKS weeks, the first began on SEASON_ONE; the seasons' numbers are the same for everybody, their skins come round
## (season_set).
##
## THE PHONE'S CLOCK MAY LIE. When the server has said what time it is (Net: heard), its clock is taken: `offset` is the
## difference. Without it a clock that was set back does not open an old day again: whoever keeps a day (Quests, Shop) asks
## `today(last)`, which never goes below the last day it has seen. Only the server's word lets it go back.

const DAY := 86400
const SEASON_WEEKS := 4
const SEASON_ONE := 20815              # 2026-12-28, a Monday
const SEASON_SETS := 3                 # how many seasons have skins of their own before they come round

static var offset: float = 0.0         # server time - phone time (seconds)
static var sure: bool = false          # the server has said so since the start


## Unix time.
static func now() -> int:
	return int(Time.get_unix_time_from_system() + offset)


static func heard(server_now: float) -> void:
	offset = server_now - Time.get_unix_time_from_system()
	sure = true


static func _bias() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


## Today. `last`: the last day the asker has seen.
static func today(last: int = 0) -> int:
	var d := floori(float(now() + _bias()) / float(DAY))
	return d if sure else maxi(d, last)


static func week_of(day: int) -> int:
	return floori(float(day + 3) / 7.0)          # (1970-01-01 was a Thursday)


## 1, 2, 3 … (never below 1: a phone whose clock stands in the past)
static func season_of(day: int) -> int:
	return maxi(1, floori(float(day - SEASON_ONE) / float(SEASON_WEEKS * 7)) + 1)


## Whose skins that season gives: 1 … SEASON_SETS.
static func season_set(season: int) -> int:
	return (season - 1) % SEASON_SETS + 1


## Seconds until the next day, week and season begin.
static func left_day() -> int:
	return DAY - posmod(now() + _bias(), DAY)


static func left_week(day: int) -> int:
	return left_day() + (6 - posmod(day + 3, 7)) * DAY


static func left_season(day: int) -> int:
	return left_day() + (SEASON_ONE + season_of(day) * SEASON_WEEKS * 7 - 1 - day) * DAY


## "12일 남음", "7시간 남음", "25분 남음"
static func left_word(sec: int) -> String:
	if sec >= DAY:
		return "%d일 남음" % (sec / DAY)
	if sec >= 3600:
		return "%d시간 남음" % (sec / 3600)
	return "%d분 남음" % maxi(1, sec / 60)
