class_name Mode
## The three ways to play a run: 기본 < 하드 < 챌린지. ONE table; a mode is a column of numbers and
## nothing else. The fight itself reads its dials from Tune (src/game/tune.gd): Mode.set_cur() writes
## them, and the Director reads the rest (heals, rerolls, the frantic timer) straight from here.
##
##   what                         기본     하드     챌린지   goes to
##   enemy HP                     ×1.00    ×1.45    ×1.85    Tune.hp
##   enemy damage                 ×1.00    ×1.25    ×1.55    Tune.dmg
##   time between two wind-ups    ×1.00    ×0.70    ×0.55    Tune.tempo   (the crowd swings more often)
##   wind-ups in the air at once  +0       +1       +2       Tune.slots
##   enemy walk speed             ×1.00    ×1.10    ×1.18    Tune.speed
##   heal after a round           15 %     9 %      5 %      Director._stage_clear
##   heal after a boss round      30 %     20 %     12 %
##   rerolls per run              1        1        0        Director._reset
##   the round turns frantic at   55 s     45 s     36 s     Director._tick_fight
##
## 기본 is the game as the fight is tuned (every dial at its default): balance the base game there,
## and the two harder modes scale from it.
## All three can be chosen from the first launch (nothing is locked behind a clear), each keeps its own
## best record (Save.best_of), and a saved run remembers the mode it was started in.
## `Mode.cur` is what the run in progress uses: set it (set_cur) BEFORE Director.start_run / resume.

enum { NORMAL, HARD, CHALLENGE }

const COUNT := 3
const NAME: Array[String] = ["기본", "하드", "챌린지"]
const PITCH: Array[String] = [
	"표준 난이도",
	"적이 더 단단하고 더 자주 공격 · 회복 감소",
	"최고 난이도 · 카드 새로고침 없음",
]
## The mode's one colour (a chip, the chosen row): ink, a warm amber, the danger red.
const COL: Array[Color] = [Color("16181d"), Color("e07a00"), Color("e5283a")]

const HP: Array[float] = [1.0, 1.45, 1.85]
const DMG: Array[float] = [1.0, 1.25, 1.55]
const TEMPO: Array[float] = [1.0, 0.7, 0.55]
const TOKENS: Array[int] = [0, 1, 2]
const SPEED: Array[float] = [1.0, 1.1, 1.18]
const CLEAR_HEAL: Array[float] = [0.15, 0.09, 0.05]
const BOSS_HEAL: Array[float] = [0.30, 0.20, 0.12]
const REROLLS: Array[int] = [1, 1, 0]
const FRENZY_AT: Array[float] = [55.0, 45.0, 36.0]

static var cur: int = NORMAL


static func clampm(m: int) -> int:
	return clampi(m, NORMAL, CHALLENGE)


## Choose the mode of the run about to start (or being restored) and set the fight's dials to it.
static func set_cur(m: int) -> void:
	cur = clampm(m)
	Tune.apply(HP[cur], DMG[cur], TEMPO[cur], SPEED[cur], TOKENS[cur])


static func name_of(m: int) -> String:
	return NAME[clampm(m)]


static func col(m: int) -> Color:
	return COL[clampm(m)]


static func clear_heal(boss: bool) -> float:
	return BOSS_HEAL[cur] if boss else CLEAR_HEAL[cur]


static func rerolls() -> int:
	return REROLLS[cur]


static func frenzy_at() -> float:
	return FRENZY_AT[cur]


## What a mode changes, as short lines for the mode picker.
static func facts(m: int) -> PackedStringArray:
	m = clampm(m)
	var out := PackedStringArray()
	if m == NORMAL:
		out.append("적 체력·공격력 기본")
	else:
		out.append("적 체력 +%d%% · 공격력 +%d%%" % [int(round((HP[m] - 1.0) * 100.0)), int(round((DMG[m] - 1.0) * 100.0))])
		out.append("적의 공격 간격 %d%% 단축" % int(round((1.0 - TEMPO[m]) * 100.0)))
	out.append("라운드를 넘기면 체력 %d%% 회복" % int(round(CLEAR_HEAL[m] * 100.0)))
	out.append("새로고침 %d회" % REROLLS[m] if REROLLS[m] > 0 else "새로고침 없음")
	return out
