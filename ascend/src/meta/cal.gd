class_name Cal
## What day it is: everything that comes round again (daily and weekly quests, the shop's offers, the season, the monthly gems)
## asks here and nowhere else.
##
## A DAY is the player's own (midnight where the phone is), counted from 1970-01-01. A WEEK begins on Monday. A SEASON lasts
## SEASON_WEEKS weeks, the first began on SEASON_ONE; the seasons' numbers are the same for everybody, their skins come round
## (season_set).
##
## THE PHONE'S CLOCK MAY LIE. When the server has said what time it is (Net: heard), its clock is taken: `offset` is the
## difference. A clock that was set back does not open an old day again: whoever keeps a day (Quests, Shop) asks `today(last)`,
## which never goes below the last day it has seen: that day goes on until the real one has caught up. Only a day that is far ahead
## (more than AHEAD days: the phone once stood in another year) is given up again, and only on the server's word. A day or two of it
## is a journey through the time zones, or somebody who sets his clock to and fro: neither may open today a second time.

const DAY := 86400
const SEASON_WEEKS := 4
const SEASON_ONE := 20815              # 2026-12-28, a Monday
const SEASON_SETS := 3                 # how many seasons have skins of their own before they come round
const AHEAD := 2                       # no two places on earth are further apart in the calendar

static var offset: float = 0.0         # server time - phone time (seconds)
static var sure: bool = false          # the server has said so since the start
static var fake: Array = []            # (tests) [what the phone's clock says, unix time; its time zone, minutes east]


static func _phone() -> float:
	return Time.get_unix_time_from_system() if fake.is_empty() else float(fake[0])


## Unix time.
static func now() -> int:
	return int(_phone() + offset)


static func heard(server_now: float) -> void:
	offset = server_now - _phone()
	sure = true


static func _bias() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0) if fake.is_empty() else fake[1]) * 60


## Today. `last`: the last day the asker has seen.
static func today(last: int = 0) -> int:
	var d := floori(float(now() + _bias()) / float(DAY))
	return d if sure and last - d > AHEAD else maxi(d, last)


static func week_of(day: int) -> int:
	return floori(float(day + 3) / 7.0)          # (1970-01-01 was a Thursday)


## 1, 2, 3 … (never below 1: a phone whose clock stands in the past)
static func season_of(day: int) -> int:
	return maxi(1, floori(float(day - SEASON_ONE) / float(SEASON_WEEKS * 7)) + 1)


## Whose skins that season gives: 1 … SEASON_SETS.
static func season_set(season: int) -> int:
	return (season - 1) % SEASON_SETS + 1


## Seconds until the day `day` (0: the one the phone says it is), its week and its season are over.
static func left_day(day: int = 0) -> int:
	return ((day if day > 0 else today()) + 1) * DAY - (now() + _bias())


static func left_week(day: int) -> int:
	return left_day(day) + (6 - posmod(day + 3, 7)) * DAY


static func left_season(day: int) -> int:
	return left_day(day) + (SEASON_ONE + season_of(day) * SEASON_WEEKS * 7 - 1 - day) * DAY


## The last day of the season the day `day` belongs to: "1월 24일"
static func season_end(day: int) -> String:
	var d := Time.get_date_dict_from_unix_time((SEASON_ONE + season_of(day) * SEASON_WEEKS * 7 - 1) * DAY)
	return "%d월 %d일" % [d.month, d.day]


## "12일 남음", "7시간 남음", "25분 남음"
static func left_word(sec: int) -> String:
	if sec >= DAY:
		return "%d일 남음" % (sec / DAY)
	if sec >= 3600:
		return "%d시간 남음" % (sec / 3600)
	return "%d분 남음" % maxi(1, sec / 60)


## When something was: "방금", "오늘 14:20", "어제 21:05", "3일 전". (A moment that is still to come: the clock was set back.)
static func ago(at: int) -> String:
	var t := now()
	if at > t - 60:
		return "방금"
	var day := floori(float(at + _bias()) / float(DAY))
	var gone := today() - day
	if gone >= 2:
		return "%d일 전" % gone
	var min_of := posmod(at + _bias(), DAY) / 60
	return "%s %02d:%02d" % ["오늘" if gone <= 0 else "어제", min_of / 60, min_of % 60]
