class_name Quests
## WHAT PLAYING EARNS: coins for every stage, the quests of the day and the week, and the feats that are done once.
## (A character's own quest is Chars.QUEST; it counts what is counted here.)
##
## EVENTS (note): the Director says that a stage was won and that a run is over, everything else is worked out from that:
##   stage     a stage was won                         kill    enemies beaten
##   boss      ... and it was a boss stage             fast    ... within FAST seconds
##   clean     ... without a single blow taken         low     ... with less than LOW of his health left
##   prism     a 프리즘 augment was chosen               run     a run is over
##   combo     (best) the longest combo                reach1, reach2 …  (best) the stage got to in that land
##   jobs      (day / week only) different jobs a stage was won with
## clean, fast, run and jobs count from stage FROM on (the quests say so): stage 1 nearly wins itself, and giving a run up to begin anew
## must not be the quickest way to a character.
## They count for good (Acct.stats / best) and for this day and week (Acct.day / week, "c").
##
## Three of DAILY and three of WEEKLY are asked at a time: which, the date decides, the same for everybody. A reward is TAKEN by the
## player (claim), never given in silence; what was not taken when the day is over is gone, so the page says until when.
## A FEAT has steps; each pays once.
## What was taken stands in the wallet under the name of the quest and its day (Acct "w"). That is also what says that it was: a clock
## set ahead opens tomorrow's quests today, and tomorrow finds them taken.

const FAST := 20.0
const LOW := 0.3
const FROM := 5

# --- coins -------------------------------------------------------------------------------------------------
const COIN_BASE := 8                  # a stage pays this and its own number ...
const COIN_LAND := 0.5                # ... half as much again for every land further on
const COIN_NEW := 2                   # and so many times that when it is further than he had ever been there

# --- how much is asked --------------------------------------------------------------------------------------
# Measured (tools/meta_rate.py: eight whole bot runs each in land 1, a weak and a good player; an hour = the fights, the faces before
# them, the cards and the way back to the home page):
#                  stage   kill  boss  clean  fast  low  prism  run     a run
#     skill 0.35     124   2970    18     31    55   16      1    12     5 min, to stage 10
#     skill 0.7       97   3250    19     24    19    8      8     3    19 min, to stage 20 .. 50
# All three of a day count at once while he plays, so each of them is about the same stretch of play: one run to stage 20, some ten minutes
# (who falls at stage 10 needs two or three). The week's are five such days. What a weak and a good player do at very different rates
# (fast, prism) lies between the two: who always falls at stage 10 hardly ever sees a prism, and waits long for that one.
const DAILY: Array[Dictionary] = [
	{"id": "stage", "ev": "stage", "of": 15, "text": "스테이지 15번 깨기"},
	{"id": "kill", "ev": "kill", "of": 400, "text": "적 400마리 잡기"},
	{"id": "boss", "ev": "boss", "of": 3, "text": "보스 스테이지 3번 깨기"},
	{"id": "clean", "ev": "clean", "of": 4, "text": "스테이지 5부터, 한 대도 맞지 않고 4번 깨기"},
	{"id": "fast", "ev": "fast", "of": 3, "text": "스테이지 5부터, 20초 안에 3번 깨기"},
	{"id": "prism", "ev": "prism", "of": 1, "text": "프리즘 증강 1장 고르기"},
	{"id": "run", "ev": "run", "of": 1, "text": "스테이지 5 이상까지 가서 게임 끝내기"},
]
const WEEKLY: Array[Dictionary] = [
	{"id": "stage", "ev": "stage", "of": 75, "text": "스테이지 75번 깨기"},
	{"id": "kill", "ev": "kill", "of": 2500, "text": "적 2,500마리 잡기"},
	{"id": "boss", "ev": "boss", "of": 15, "text": "보스 스테이지 15번 깨기"},
	{"id": "clean", "ev": "clean", "of": 20, "text": "스테이지 5부터, 한 대도 맞지 않고 20번 깨기"},
	{"id": "jobs", "ev": "jobs", "of": 4, "text": "서로 다른 직업 4개로 스테이지 5 이상 깨기"},      # (four are free: nobody has to own more)
	{"id": "prism", "ev": "prism", "of": 5, "text": "프리즘 증강 5장 고르기"},
]
const ASKED := 3
const JOB_MARK := "j_"                # among what the week has "got": a job that has won a stage from FROM on
const DAILY_PAY := {"coin": 150, "gem": 5, "xp": 40}
const WEEKLY_PAY := {"coin": 600, "gem": 20, "xp": 150}
const STAGE_XP := 3                   # what a won stage is worth to the season

## "skin": [a step, the skin it gives besides its gems]. These six are to be had nowhere else (Skins: from &"quest").
const FEATS: Array[Dictionary] = [
	{"id": "reach1", "ev": "reach1", "best": true, "steps": [10, 20, 30, 40, 50], "gem": [20, 30, 50, 80, 150], "skin": [4, &"trail_cash"], "text": "랜드 1 스테이지 %s까지 가기"},
	{"id": "reach2", "ev": "reach2", "best": true, "steps": [10, 20, 30, 40, 50], "gem": [30, 40, 60, 100, 200], "text": "랜드 2 스테이지 %s까지 가기"},
	{"id": "stage", "ev": "stage", "steps": [50, 200, 600, 1500, 4000], "gem": [20, 30, 50, 80, 150], "skin": [2, &"trail_heart"], "text": "스테이지 %s번 깨기"},
	{"id": "kill", "ev": "kill", "steps": [1000, 5000, 20000, 60000, 150000], "gem": [20, 30, 50, 80, 150], "skin": [2, &"shoes_cleats"], "text": "적 %s마리 잡기"},
	{"id": "boss", "ev": "boss", "steps": [10, 50, 150, 400, 1000], "gem": [20, 30, 50, 80, 150], "skin": [2, &"body_zebra"], "text": "보스 스테이지 %s번 깨기"},
	{"id": "clean", "ev": "clean", "steps": [10, 50, 150, 400, 1000], "gem": [20, 30, 50, 80, 150], "skin": [2, &"face_patch"], "text": "스테이지 5부터, 한 대도 맞지 않고 %s번 깨기"},
	{"id": "prism", "ev": "prism", "steps": [5, 20, 60, 150, 400], "gem": [20, 30, 50, 80, 150], "skin": [3, &"shoes_shark"], "text": "프리즘 증강 %s장 고르기"},
	{"id": "chars", "ev": "", "steps": [6, 9, 12, 15, 18], "gem": [20, 40, 60, 100, 200], "text": "직업 %s개 모으기"},
]


# --- what happens ------------------------------------------------------------------------------------------

## The Director: a stage is won. Returns the coins it paid. info: land, stage, job, boss, time, hurt (blows taken), hp (0..1), kills,
## combo, best (how far the land has been got to; past its last stage when that is won), rid (the run's name), prism (the 프리즘 cards he
## chose before this, his first fight).
## A stage of a run pays and counts once: a phone that was cut off right after the win fights it again (Acct "paid").
static func stage_won(info: Dictionary) -> int:
	var rid := String(info.get("rid", ""))
	if rid != "" and int(info.stage) <= int(Acct.run_paid(rid)[0]):
		return 0
	note(&"stage", 1)
	note(&"kill", int(info.kills))
	if bool(info.boss):
		note(&"boss", 1)
	var counts := int(info.stage) >= FROM
	if counts and int(info.hurt) == 0:
		note(&"clean", 1)
	if float(info.hp) < LOW:
		note(&"low", 1)
	if counts and float(info.time) <= FAST:
		note(&"fast", 1)
	if counts and String(info.get("job", "")) != "":
		week().got[JOB_MARK + String(info.job)] = 1          # (each job once: they are counted by their marks, see _count)
	note(&"prism", int(info.get("prism", 0)))
	Acct.raise_best("combo", int(info.combo))
	Acct.raise_best("reach%d" % int(info.land), mini(int(info.stage) + 1, Land.STAGES))
	Season.gain(STAGE_XP)
	var n := coins_for(int(info.land), int(info.stage), int(info.stage) >= maxi(int(info.best), 1))
	Acct.mark_paid(rid, int(info.stage), n)
	Acct.give(Acct.COIN, n, "" if rid == "" else Season.row_of(int(Acct.d.day.n), "r_" + rid))
	return n


static func coins_for(land: int, stage: int, fresh: bool) -> int:
	return roundi(float(COIN_BASE + stage) * (1.0 + COIN_LAND * float(land - 1))) * (COIN_NEW if fresh else 1)


## ... a run is over. res: the Director's result ("stage": the one he fell in, "rest": the enemies beaten in it).
static func run_over(res: Dictionary) -> void:
	if int(res.get("stage", 0)) >= FROM:
		note(&"run", 1)
	note(&"kill", int(res.get("rest", 0)))
	Acct.end_run(String(res.get("rid", "")))
	Acct.touch()


static func note(ev: StringName, n: int) -> void:
	if n <= 0:
		return
	var k := String(ev)
	Acct.add_stat(k, n)
	for span: Dictionary in [day(), week()]:
		span.c[k] = int(span.c.get(k, 0)) + n
	Save.soil()


## This day's and this week's page of the account (a new one when the day is new).
static func day() -> Dictionary:
	return _span("day", Cal.today(int(Acct.d.day.n)))


static func week() -> Dictionary:
	return _span("week", Cal.week_of(Cal.today(int(Acct.d.day.n))))


static func _span(key: String, n: int) -> Dictionary:
	var s: Dictionary = Acct.d[key]
	if int(s.n) != n:
		s = {"n": n, "c": {}, "got": {}}
		Acct.d[key] = s
	return s


# --- the day's and the week's quests -------------------------------------------------------------------------

## How often `ev` has happened in this span.
static func _count(span: Dictionary, ev: String) -> int:
	if ev != "jobs":
		return int(span.c.get(ev, 0))
	var n := 0
	for k: String in span.got:
		n += 1 if k.begins_with(JOB_MARK) else 0
	return n


## The three that are asked now: [{"id", "text", "at", "of", "done", "got", "row", "pay"}]
static func daily() -> Array[Dictionary]:
	var span := day()
	return _asked(DAILY, span, _day_row(int(span.n)), DAILY_PAY)


static func weekly() -> Array[Dictionary]:
	var span := week()
	return _asked(WEEKLY, span, _week_row(int(span.n)), WEEKLY_PAY)


## The names of a day's and a week's rewards in the wallet, without the quest at their end.
static func _day_row(n: int) -> String:
	return Season.row_of(n, "d%d_" % n)


static func _week_row(n: int) -> String:
	return Season.row_of(n * 7 - 3, "w%d_" % n)          # (its Monday; a season begins on one)


static func _asked(pool: Array[Dictionary], span: Dictionary, row: String, pay: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _pick(pool.size(), int(span.n)):
		var q := pool[i]
		var at := mini(_count(span, q.ev), int(q.of))
		out.append({"id": q.id, "text": q.text, "at": at, "of": int(q.of), "done": at >= int(q.of), "got": Acct.paid_for(row + String(q.id)), "row": row + String(q.id), "pay": pay})
	return out


## Which ASKED of `n` quests day (week) number `at` asks for: the same for everybody. The pool is shuffled and dealt out until it is
## used up, then shuffled anew, so what was asked yesterday is not asked today.
static func _pick(n: int, at: int) -> Array[int]:
	var turns := n / ASKED
	var deal := floori(float(at) / float(turns))
	var i := (at - deal * turns) * ASKED
	return _deal(n, deal).slice(i, i + ASKED)


## The shuffled pool of deal number `no`. Where two deals meet the same three could follow on themselves: every second deal is
## shuffled again until they do not (the ones between stay as they fell, so nobody has to know more than his neighbours).
static func _deal(n: int, no: int) -> Array[int]:
	var all := _shuffled(n, no, 0)
	if posmod(no, 2) == 1:
		var last := n / ASKED * ASKED - ASKED
		var before := _shuffled(n, no - 1, 0).slice(last, last + ASKED)
		var after := _shuffled(n, no + 1, 0).slice(0, ASKED)
		for turn in range(1, 50):
			if not _same(all.slice(0, ASKED), before) and not _same(all.slice(last, last + ASKED), after):
				break
			all = _shuffled(n, no, turn)
	return all


static func _shuffled(n: int, no: int, turn: int) -> Array[int]:
	var r := RandomNumberGenerator.new()
	r.seed = hash("ascend %d %d %d" % [n, no, turn])
	var all: Array[int] = []
	for i in n:
		all.append(i)
	for i in n - 1:
		var k := r.randi_range(i, n - 1)
		var t := all[i]
		all[i] = all[k]
		all[k] = t
	return all


static func _same(a: Array[int], b: Array[int]) -> bool:
	return a.all(func(x: int) -> bool: return x in b)


## Take a reward: `list` is &"day" or &"week". Returns what it paid ({} = nothing to take).
static func claim(list: StringName, id: String) -> Dictionary:
	for q in daily() if list == &"day" else weekly():
		if q.id == id and q.done and not q.got:
			_pay(q.pay, q.row)
			return q.pay
	return {}


static func _pay(pay: Dictionary, row: String) -> void:
	Acct.give(Acct.COIN, int(pay.get("coin", 0)), row)
	Acct.give(Acct.GEM, int(pay.get("gem", 0)), row)
	Season.gain(int(pay.get("xp", 0)))
	if pay.has("skin"):
		Skins.take(StringName(pay.skin), false)
	Save.write()


# --- feats --------------------------------------------------------------------------------------------------

## Every feat at the step that is open now: {"id", "text", "at", "of", "done", "over" (all steps taken), "pay", "step", "steps"}
static func feats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in FEATS:
		var steps: Array = f.steps
		var s := 0
		while s < steps.size() and Acct.d.done.has("%s_%d" % [f.id, s]):
			s += 1
		var over := s >= steps.size()
		s = mini(s, steps.size() - 1)
		var have := Chars.owned() if f.id == "chars" else (Acct.best(f.ev) if f.get("best", false) else Acct.stat(f.ev))
		var of := int(steps[s])
		var pay := {"gem": int(f.gem[s])}
		if f.has("skin") and int(f.skin[0]) == s:
			pay["skin"] = f.skin[1]
		out.append({"id": f.id, "text": String(f.text) % TallyRows.num(of), "at": mini(have, of), "of": of, "done": have >= of and not over, "over": over,
			"pay": pay, "step": s, "steps": steps.size()})
	return out


## What gives the skin `id`, in words ("" = no feat does).
static func skin_feat(id: StringName) -> String:
	for f in FEATS:
		if f.has("skin") and f.skin[1] == id:
			return String(f.text) % TallyRows.num(int(f.steps[int(f.skin[0])]))
	return ""


static func claim_feat(id: String) -> Dictionary:
	for f in feats():
		if f.id == id and f.done:
			Acct.d.done["%s_%d" % [id, int(f.step)]] = 1
			_pay(f.pay, "f_%s_%d" % [id, int(f.step)])
			return f.pay
	return {}


# --- what waits ----------------------------------------------------------------------------------------------

## How many rewards are there to be taken (the number on the home page's button).
static func waiting() -> int:
	var n := 0
	for q in daily() + weekly():
		n += 1 if q.done and not q.got else 0
	for f in feats():
		n += 1 if f.done else 0
	for id: StringName in Chars.QUEST:
		n += 1 if Chars.waiting(id) else 0
	return n
