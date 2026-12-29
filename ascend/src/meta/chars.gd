class_name Chars
## THE CHARACTERS: which jobs the player has, how he gets the others, and which one stands on the home screen.
##
## The founder's rules (2026-12-28), by grade (JobDB.RARITY):
##   일반    his from the first start
##   희귀, 영웅   each has a quest of its own that gives it (QUEST). Who does not want to wait can have it for coins (PRICE)
##   프리즘   only in the shop, for gems
## The job is chosen before a run (choose). As a SUB-JOB (stage 3) a run may still deal the abilities of any job, his or not: that is
## how one gets to know the others.
##
## A quest counts from the first start, whether its page was ever opened or not. What it counts is in Quests (EVENTS).

## The prices (store_check --sc=econ): one run a day to stage 20 (ten minutes) brings about 1,100 coins and 34 gems a day. A 희귀 one is three
## days of coins (its quest takes five to seven days), an 영웅 one a week (the quests: three to five weeks), the first 프리즘 one three weeks of
## free gems. Who plays three such runs a day has the quests done in a third of that.
const PRICE := {Rarity.RARE: [Acct.COIN, 3000], Rarity.EPIC: [Acct.COIN, 8000], Rarity.PRISM: [Acct.GEM, 900]}
const FIRST := &"knight"

## job -> its quest: what is counted, how many, and the words. "best": it is the highest value, not the sum.
## How long they take follows from what was measured (the table in Quests): a 희귀 one about an hour of play, an 영웅 one 4 to 6; all of
## them count from the first run on, side by side. Each can be done with the four free jobs. Two ask how good he is and not how long
## he plays: carp wants stage 30 of land 1 once, tamer stage 10 of land 2, which three jobs at stage 30 open (Land.GATE).
const QUEST := {
	&"archer": {"ev": "clean", "of": 30, "text": "스테이지 5부터, 한 대도 맞지 않고 30번 깨기"},
	&"pirate": {"ev": "boss", "of": 20, "text": "보스 스테이지 20번 깨기"},
	&"medic": {"ev": "low", "of": 12, "text": "체력이 30%보다 적을 때 스테이지 12번 깨기"},
	&"fireman": {"ev": "fast", "of": 20, "text": "스테이지 5부터, 20초 안에 깬 스테이지 20개"},
	&"fisher": {"ev": "kill", "of": 3500, "text": "적 3,500마리 잡기"},
	&"ninja": {"ev": "clean", "of": 150, "text": "스테이지 5부터, 한 대도 맞지 않고 150번 깨기"},
	&"mage": {"ev": "prism", "of": 30, "text": "프리즘 증강 30장 고르기"},
	&"axe": {"ev": "boss", "of": 90, "text": "보스 스테이지 90번 깨기"},
	&"driver": {"ev": "stage", "of": 600, "text": "스테이지 600번 깨기"},
	&"carp": {"ev": "reach1", "of": 30, "best": true, "text": "랜드 1에서 스테이지 30까지 가기"},
	&"tamer": {"ev": "reach2", "of": 10, "best": true, "text": "랜드 2에서 스테이지 10까지 가기"},
}


static func open(id: StringName) -> bool:
	return JobDB.rarity(id) == Rarity.COMMON or Acct.d.chars.has(String(id))


static func owned() -> int:
	var n := 0
	for id in JobDB.playable():
		n += 1 if open(id) else 0
	return n


## The one he plays with.
static func chosen() -> StringName:
	var id := StringName(Acct.d.job)
	return id if id in JobDB.playable() and open(id) else FIRST


static func choose(id: StringName) -> void:
	if not open(id) or id == chosen() or not id in JobDB.playable():
		return
	Acct.d.job = String(id)
	Acct.d.job_at = maxi(Cal.now(), int(Acct.d.job_at) + 1)      # (a clock that was set back: it is still the later choice)
	Save.write()
	Acct.changed.emit()


## [currency, how many], or [] when it is his from the start.
static func price(id: StringName) -> Array:
	return PRICE.get(JobDB.rarity(id), [])


static func price_word(id: StringName) -> String:
	var p := price(id)
	return "" if p.is_empty() else "%s %s" % [Acct.CUR_NAME[p[0]], TallyRows.num(p[1])]


static func can_buy(id: StringName) -> bool:
	var p := price(id)
	return not open(id) and not p.is_empty() and Acct.have(p[0]) >= int(p[1])


static func buy(id: StringName) -> bool:
	var p := price(id)
	if open(id) or p.is_empty():
		return false
	return Acct.buy(p[0], int(p[1]), func() -> void: Acct.d.chars[String(id)] = 1, "c_" + String(id))


# --- the quests ---------------------------------------------------------------------------------------------

static func has_quest(id: StringName) -> bool:
	return QUEST.has(id)


## [how far, of how many]
static func quest_at(id: StringName) -> Array:
	var q: Dictionary = QUEST.get(id, {})
	if q.is_empty():
		return [0, 0]
	var n := Acct.best(q.ev) if q.get("best", false) else Acct.stat(q.ev)
	return [mini(n, int(q.of)), int(q.of)]


static func quest_text(id: StringName) -> String:
	return String((QUEST.get(id, {}) as Dictionary).get("text", ""))


static func quest_done(id: StringName) -> bool:
	var at := quest_at(id)
	return int(at[1]) > 0 and int(at[0]) >= int(at[1])


## The character is waiting: its quest is done and nobody has taken it yet.
static func waiting(id: StringName) -> bool:
	return not open(id) and quest_done(id)


## Take the character his quest has won.
static func claim(id: StringName) -> bool:
	if not waiting(id):
		return false
	Acct.d.chars[String(id)] = 1
	Save.write()
	Acct.changed.emit()
	return true


## How one gets it, in a line: "퀘스트 · 보스 스테이지 25번 깨기 (3 / 25)", "상점에서만 살 수 있다 · 보석 900".
static func quest_line(id: StringName) -> String:
	if open(id):
		return ""
	if has_quest(id):
		var at := quest_at(id)
		return "%s (%s / %s)" % [quest_text(id), TallyRows.num(at[0]), TallyRows.num(at[1])]
	return "상점에서만 살 수 있다 · %s" % price_word(id)
