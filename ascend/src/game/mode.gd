class_name Mode
## The three ways to play a run: 기본 < 하드 < 챌린지. ONE table; everything that differs between the
## modes reads it from here, so a mode is a column of numbers and nothing else.
##
##   what                         기본     하드     챌린지   read by
##   enemy HP                     ×1.00    ×1.30    ×1.60    EnemyDB.hp_scale
##   enemy damage                 ×1.00    ×1.35    ×1.75    EnemyDB.dmg_scale
##   time between two wind-ups    ×1.00    ×0.78    ×0.62    World.token_gap     (the crowd swings more often)
##   wind-ups in the air at once  +0       +1       +2       World.token_limit
##   enemy walk speed             ×1.00    ×1.08    ×1.16    Enemy.move_speed
##   time a unit holds its post   ×1.00    ×0.80    ×0.60    Enemy.hold_post     (the formation moves sooner)
##   heal after a round           15 %     10 %     6 %      Director._stage_clear
##   heal after a boss round      30 %     22 %     15 %
##   rerolls per run              1        1        0        Director._reset
##   the round turns frantic at   55 s     45 s     36 s     Director._tick_fight
##
## All three can be chosen from the first launch (nothing is locked behind a clear), each keeps its own
## best record (Save.best_of), and a saved run remembers the mode it was started in.
## `Mode.cur` is what the run in progress uses: set it BEFORE Director.start_run / resume.

enum { NORMAL, HARD, CHALLENGE }

const COUNT := 3
const NAME: Array[String] = ["기본", "하드", "챌린지"]
const PITCH: Array[String] = [
	"처음이라면 여기서. 적의 수를 읽을 시간이 있다",
	"적이 더 자주, 더 아프게 친다. 회복도 줄어든다",
	"쉴 틈이 없다. 새로고침 없이 끝까지",
]
## The mode's one colour (a chip, the chosen row): ink, a warm amber, the danger red.
const COL: Array[Color] = [Color("16181d"), Color("e07a00"), Color("e5283a")]

const HP: Array[float] = [1.35, 2.0, 2.5]
const DMG: Array[float] = [1.3, 1.9, 2.3]
const TEMPO: Array[float] = [0.75, 0.52, 0.42]
const TOKENS: Array[int] = [0, 1, 2]
const SPEED: Array[float] = [1.0, 1.1, 1.18]
const HOLD: Array[float] = [0.8, 0.55, 0.4]
const CLEAR_HEAL: Array[float] = [0.12, 0.07, 0.04]
const BOSS_HEAL: Array[float] = [0.25, 0.16, 0.10]
const REROLLS: Array[int] = [1, 1, 0]
const FRENZY_AT: Array[float] = [55.0, 45.0, 36.0]

static var cur: int = NORMAL


static func clampm(m: int) -> int:
	return clampi(m, NORMAL, CHALLENGE)


static func set_cur(m: int) -> void:
	cur = clampm(m)


static func name_of(m: int) -> String:
	return NAME[clampm(m)]


static func col(m: int) -> Color:
	return COL[clampm(m)]


static func hp() -> float:
	return HP[cur]


static func dmg() -> float:
	return DMG[cur]


static func tempo() -> float:
	return TEMPO[cur]


static func tokens() -> int:
	return TOKENS[cur]


static func speed() -> float:
	return SPEED[cur]


static func hold() -> float:
	return HOLD[cur]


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
