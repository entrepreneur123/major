class_name Perks
## RULE CARDS: ordinary augments that say WHEN they help, next to the plain stats of Deck.STAT_CARDS.
## Weak on purpose (only a prism may change a run by itself), but never for nothing.
##
## THE BAND. The yardstick is the plain card that asks for no thought: 공격력 강화 of the same tier (희귀, over 36 real rounds with
## four jobs: +7 % damage). An attack card adds 60 .. 140 % of that, its condition as often as it really comes true; a guard card
## takes 6 .. 15 % off what the blows cost (방어 강화 희귀: 10 %; the ones that do something else as well may take less); a life-steal card gives 3 .. 8 % of the maximum health back in a
## round. A new card is measured before it is dealt (test/cards_meter.gd, tools/cards_audit.py), and `--cm-band=stat` finds
## the one that fell far out of it. Cards for a job that fights differently can be worth more to one job than to another: only one that is
## worth nothing to a job is kept from it ("needs", "within").
##
## A card of CARDS has the shape of a STAT_CARDS entry (id, name, group, build, weight, glyph, mods, lines)
## plus:
##   "mods"   [[&"fx_<name>", 일반, 희귀, 영웅], ...]. An "fx_" key is a free number of the stat sheet
##            (Stats: FX KEYS): it starts at 0 and adds up with every copy of the card, up to CAPS. A normal
##            stat may stand here too (흡혈; the cards that bring the skill back sooner carry some 스킬 피해: a skill that comes
##            more often keeps him from as many basic attacks, and by itself it made no fight shorter).
##   "units"  one per mod: "" = a percentage (default), "n" = a plain number (seconds, hits, blades),
##            "every" = the key is a RATE and the card says its turn-over ("6초마다" is 1/6): two copies add up right
##   "perk"   the id of the rule in start() that reads those keys ("" / missing = the stat sheet does it all)
##   "needs"  "skill" = only dealt while the hero has a skill button
##            "proc"  = only dealt while his trait / prisms really do damage (Growth's meter)
##   "within" px: only dealt to a job that starts its basic attack from no further away than this. The card asks for enemies
##            next to him, or on his heels, and a shooter hardly ever has any (measured: 바짝 붙기 +0.2 % for the archer, +9 % for
##            the ninja; 달리며 베기 3 .. 5 % for the four shooters, 6 .. 15 % for all others; 바나나 껍질 1 .. 3 % and 2 .. 6 %)
##
## HOW A RULE IS WRITTEN. start(id, p) runs once per run, when the first copy is taken. It registers hooks
## with owner &"perk" and reads its strength from the sheet EVERY time (p.stats.get_stat(&"fx_…")): then a
## second copy, a resumed run and the caps need no code of their own. State lives in the closure (an Array)
## or in p.vars; the Director clears hooks and vars on every new run.
##   - Damage a hook spawns goes through world.defer(), is src &"proc", and no rule listens to &"proc" /
##     &"summon" / echo hits to deal damage.
##   - "피해 +x%" goes through _boost(), so a hit that carries flat damage is scaled as well.
##   - Nothing here gives health back except the life-steal cards, and those only through Player.leech(),
##     which holds the one budget they all share.
##   - A rule that is ON shows it with one small quiet cue in the job's colour (_cue), never on every enemy.
##     Most need none: where the blow lands, the HP bar or the button already tells.
##   - What a rule leaves on an enemy is kept as meta (M_*), not as a stack: stacks draw pips over the body.

## The most a rule can add up to, however many copies are taken (about three 영웅 copies).
const CAPS := {
	&"fx_opener": 1.60, &"fx_stand": 0.50, &"fx_revenge": 1.40,
	&"fx_near": 0.80, &"fx_far": 0.85, &"fx_rest": 6.40, &"fx_run": 0.60, &"fx_still": 1.10, &"fx_bunch": 1.30, &"fx_last": 2.00,
	&"fx_streak": 0.70, &"fx_fifth": 3.60, &"fx_after": 1.40, &"fx_long": 0.16, &"fx_weak": 1.00, &"fx_extra": 1.60, &"fx_windup": 2.80,
	&"fx_mark": 1.00,
	&"fx_shell": 0.24, &"fx_cover": 0.45,
	&"fx_recast": 1.80, &"fx_killrun": 0.60, &"fx_killrun_dmg": 0.50, &"fx_slow": 0.60, &"fx_slow_dmg": 0.42,
	&"fx_leech_skill": 0.051, &"fx_leech_low": 0.10,
	&"fx_crowd": 0.60,
	&"fx_dodge": 0.50, &"fx_halt": 0.80, &"fx_prompt": 6.00, &"fx_follow": 1.60,
	&"fx_mercy": 0.90, &"fx_timeout": 3.50, &"fx_hush": 0.80,
	&"fx_lone": 0.90, &"fx_wall": 1.30,
	# the playthings (PerksToys)
	&"fx_slip": 0.80, &"fx_splash": 6.50, &"fx_snow": 5.50, &"fx_coins": 0.50, &"fx_rps": 0.50, &"fx_scare": 4.00,
	&"fx_plane": 0.60, &"fx_close": 4.00, &"fx_balloon": 0.90,
	&"fx_spring": 0.70, &"fx_spring_dmg": 11.00, &"fx_star": 0.60, &"fx_flick": 3.00, &"fx_pebble": 4.20, &"fx_flick_dmg": 18.00, &"fx_giftbox": 1.10, &"fx_ouch": 4.00,
	&"fx_three": 7.90,
}

## The second line of every life-steal card: their shared budget (Player.LS_ROUND; cards_check compares the two).
const LEECH_LINE := "한 스테이지에 체력의 24%까지"

const CARDS: Array[Dictionary] = [
	# --- 흡혈: the only ordinary cards that give health back (Player.leech holds their shared budget) ---
	{"id": &"leech", "name": "흡혈", "group": "방", "build": "생존", "weight": 8.0, "glyph": "흡",
		"mods": [[&"lifesteal", 0.003, 0.004, 0.006]], "lines": ["준 피해의 {0}%만큼 체력 회복", LEECH_LINE]},
	{"id": &"leech_skill", "name": "스킬 흡혈", "group": "방", "build": "스킬", "weight": 7.0, "glyph": "술", "needs": "skill",
		"mods": [[&"fx_leech_skill", 0.009, 0.012, 0.017]], "lines": ["스킬로 준 피해의 {0}%만큼 체력 회복", LEECH_LINE], "perk": &"leech_skill"},
	{"id": &"leech_low", "name": "위급할 때 흡혈", "group": "방", "build": "생존", "weight": 7.0, "glyph": "위",
		"mods": [[&"fx_leech_low", 0.016, 0.023, 0.034]], "lines": ["체력이 절반 아래면 준 피해의 {0}%만큼 회복", LEECH_LINE], "perk": &"leech_low"},
	# --- where the hero stands ---
	{"id": &"near", "name": "바짝 붙기", "group": "공", "build": "", "weight": 8.0, "glyph": "붙", "within": 150.0,
		"mods": [[&"fx_near", 0.15, 0.22, 0.32]], "lines": ["바로 앞의 적에게 피해 +{0}%"], "perk": &"near"},
	{"id": &"far", "name": "거리 두기", "group": "공", "build": "", "weight": 8.0, "glyph": "멀",
		"mods": [[&"fx_far", 0.16, 0.24, 0.34]], "lines": ["멀리 떨어진 적에게 피해 +{0}%"], "perk": &"far"},
	{"id": &"run", "name": "달리며 치기", "group": "공", "build": "기동", "weight": 8.0, "glyph": "달",
		"mods": [[&"fx_run", 0.12, 0.17, 0.25]], "lines": ["움직이는 동안 주는 피해 +{0}%"], "perk": &"run"},
	{"id": &"still", "name": "제자리 공격", "group": "공", "build": "평타", "weight": 8.0, "glyph": "섬",
		"mods": [[&"fx_still", 0.22, 0.32, 0.46]], "lines": ["멈춰 서 있는 동안 공격 속도 +{0}%"], "perk": &"still"},
	{"id": &"stand", "name": "버티기", "group": "방", "build": "생존", "weight": 8.0, "glyph": "버",
		"mods": [[&"fx_stand", 0.12, 0.18, 0.26]], "lines": ["멈춰 서 있는 동안 받는 피해 -{0}%", "밀리지도 않는다"], "perk": &"stand"},
	# --- whom he hits ---
	{"id": &"opener", "name": "첫 타격", "group": "공", "build": "", "weight": 8.0, "glyph": "첫",
		"mods": [[&"fx_opener", 0.26, 0.38, 0.55]], "lines": ["체력이 가득 찬 적에게 피해 +{0}%"], "perk": &"opener"},
	{"id": &"weak", "name": "약해진 적", "group": "공", "build": "치명", "weight": 8.0, "glyph": "약",
		"mods": [[&"fx_weak", 0.35, 0.50, 0.70]], "lines": ["체력이 절반 아래인 적에게 치명타 확률 +{0}%"], "perk": &"weak"},
	{"id": &"bunch", "name": "몰아 잡기", "group": "공", "build": "", "weight": 8.0, "glyph": "몰",
		"mods": [[&"fx_bunch", 0.25, 0.36, 0.52]], "lines": ["셋 이상 모여 있는 적에게 피해 +{0}%"], "perk": &"bunch"},
	{"id": &"last", "name": "남은 적 잡기", "group": "공", "build": "강적", "weight": 8.0, "glyph": "끝",
		"mods": [[&"fx_last", 0.38, 0.55, 0.80]], "lines": ["적이 셋 이하로 남으면 피해 +{0}%"], "perk": &"last"},
	{"id": &"windup", "name": "먼저 때리기", "group": "공", "build": "", "weight": 8.0, "glyph": "먼",
		"mods": [[&"fx_windup", 0.55, 0.80, 1.15]], "lines": ["공격하려는 적에게 피해 +{0}%"], "perk": &"windup"},
	{"id": &"lone", "name": "외톨이 잡기", "group": "공", "build": "강적", "weight": 5.0, "glyph": "혼",
		"mods": [[&"fx_lone", 0.18, 0.26, 0.37]], "lines": ["옆에 다른 적이 없는 적에게 피해 +{0}%"], "perk": &"lone"},
	{"id": &"wall", "name": "벽에 몰아 치기", "group": "공", "build": "", "weight": 8.0, "glyph": "벽",
		"mods": [[&"fx_wall", 0.25, 0.36, 0.52]], "lines": ["벽 가까이 있는 적에게 피해 +{0}%"], "perk": &"wall"},
	{"id": &"mark", "name": "특성 이어 치기", "group": "공", "build": "특성", "weight": 8.0, "glyph": "이", "needs": "proc",
		"mods": [[&"fx_mark", 0.20, 0.30, 0.42]], "lines": ["특성에 맞은 적에게 3초 동안 피해 +{0}%"], "perk": &"mark"},
	# --- when he hits ---
	{"id": &"rest", "name": "쉬었다 치기", "group": "공", "build": "평타", "weight": 8.0, "glyph": "숨",
		"mods": [[&"fx_rest", 1.2, 1.75, 2.5]], "lines": ["1초 쉰 뒤 첫 평타 피해 +{0}%"], "perk": &"rest"},
	{"id": &"fifth", "name": "다섯 번째 평타", "group": "공", "build": "평타", "weight": 8.0, "glyph": "오",
		"mods": [[&"fx_fifth", 0.70, 1.0, 1.5]], "lines": ["평타 5번째마다 피해 +{0}%"], "perk": &"fifth"},
	{"id": &"streak", "name": "안 맞고 때리기", "group": "공", "build": "평타", "weight": 8.0, "glyph": "연",
		"mods": [[&"fx_streak", 0.14, 0.20, 0.28]], "lines": ["안 맞고 30번 때리면 맞을 때까지 피해 +{0}%"], "perk": &"streak"},
	{"id": &"after", "name": "스킬 뒤 평타", "group": "공", "build": "스킬", "weight": 8.0, "glyph": "뒤", "needs": "skill",
		"mods": [[&"fx_after", 0.28, 0.40, 0.58]], "lines": ["스킬이 끝난 뒤 3초 동안 평타 피해 +{0}%"], "perk": &"after"},
	{"id": &"long", "name": "오래 싸우기", "group": "공", "build": "강적", "weight": 8.0, "glyph": "긴",
		"mods": [[&"fx_long", 0.03, 0.045, 0.065]], "lines": ["싸움 5초마다 피해 +{0}%, 5번까지"], "perk": &"long"},
	{"id": &"extra", "name": "치명타 덤", "group": "공", "build": "치명", "weight": 8.0, "glyph": "덤",
		"mods": [[&"fx_extra", 0.35, 0.50, 0.72]], "lines": ["치명타가 나면 그 피해의 {0}%를 한 번 더 준다"], "perk": &"extra"},
	{"id": &"follow", "name": "스킬 뒤 특성", "group": "공", "build": "특성", "weight": 8.0, "glyph": "따", "needs": "proc",
		"mods": [[&"fx_follow", 0.30, 0.42, 0.60]], "lines": ["스킬을 쓰면 5초 동안 특성·프리즘 피해 +{0}%"], "perk": &"follow"},
	{"id": &"dodge", "name": "피하고 때리기", "group": "공", "build": "기동", "weight": 8.0, "glyph": "피",
		"mods": [[&"fx_dodge", 0.11, 0.16, 0.23]], "lines": ["빨간 자리에서 빠져나오면 3초 동안 피해와 이동 속도 +{0}%"], "perk": &"dodge"},
	{"id": &"halt", "name": "달리다 멈추기", "group": "공", "build": "기동", "weight": 8.0, "glyph": "멈",
		"mods": [[&"fx_halt", 0.17, 0.24, 0.35]], "lines": ["1초 달리다 멈추면 2초 동안 피해 +{0}%"], "perk": &"halt"},
	{"id": &"revenge", "name": "되갚기", "group": "공", "build": "생존", "weight": 8.0, "glyph": "갚",
		"mods": [[&"fx_revenge", 0.28, 0.40, 0.58]], "lines": ["맞은 뒤 6초 동안 피해 +{0}%"], "perk": &"revenge"},
	# --- what hits him ---
	{"id": &"shell", "name": "시작 보호막", "group": "방", "build": "생존", "weight": 8.0, "glyph": "막",
		"mods": [[&"fx_shell", 0.04, 0.06, 0.09]], "lines": ["스테이지 시작 때 체력의 {0}%만큼 보호막"], "perk": &"shell"},
	{"id": &"cover", "name": "스킬 방어", "group": "방", "build": "스킬", "weight": 8.0, "glyph": "덮", "needs": "skill",
		"mods": [[&"fx_cover", 0.10, 0.15, 0.21]], "lines": ["스킬을 쓰면 3초 동안 받는 피해 -{0}%"], "perk": &"cover"},
	{"id": &"crowd", "name": "둘러싸여 버티기", "group": "방", "build": "생존", "weight": 8.0, "glyph": "둘",
		"mods": [[&"fx_crowd", 0.16, 0.23, 0.33]], "lines": ["가까운 적이 셋 이상이면 받는 피해 -{0}%"], "perk": &"crowd"},
	# --- a moment in which nothing hurts him (Untouchable: what it looks like) ---
	{"id": &"mercy", "name": "한 대면 됐지", "group": "방", "build": "생존", "weight": 8.0, "glyph": "됐",
		"mods": [[&"fx_mercy", 0.30, 0.45, 0.70]], "units": ["n"], "lines": ["맞고 나서 무적인 시간이 {0}초 길어진다"], "perk": &"mercy"},
	{"id": &"timeout", "name": "타임!", "group": "방", "build": "생존", "weight": 8.0, "glyph": "타",
		"mods": [[&"fx_timeout", 1.0, 1.5, 2.2]], "units": ["n"], "lines": ["맞고 체력이 30% 아래면 {0}초 무적", "스테이지마다 한 번"], "perk": &"timeout"},
	{"id": &"hush", "name": "방해 금지", "group": "방", "build": "스킬", "weight": 8.0, "glyph": "금", "needs": "skill",
		"mods": [[&"fx_hush", 0.30, 0.40, 0.60]], "units": ["n"], "lines": ["스킬을 쓰면 {0}초 동안 무적, 4초에 한 번"], "perk": &"hush"},
	# --- moving and casting ---
	{"id": &"recast", "name": "적중 충전", "group": "유", "build": "스킬", "weight": 8.0, "glyph": "충", "needs": "skill",
		"mods": [[&"fx_recast", 0.35, 0.50, 0.75], [&"skill_dmg", 0.10, 0.15, 0.22]], "units": ["n", ""], "lines": ["스킬에 맞은 적마다 쿨타임 -{0}초, 5명까지", "스킬 피해 +{1}%"], "perk": &"recast"},
	{"id": &"killrun", "name": "잡고 달리기", "group": "유", "build": "기동", "weight": 8.0, "glyph": "잡",
		"mods": [[&"fx_killrun", 0.15, 0.22, 0.32], [&"fx_killrun_dmg", 0.08, 0.12, 0.17]], "lines": ["처치하면 2초 동안 이동 속도 +{0}%", "그동안 피해 +{1}%"], "perk": &"killrun"},
	{"id": &"slow", "name": "발목 잡기", "group": "유", "build": "기동", "weight": 8.0, "glyph": "발",
		"mods": [[&"fx_slow", 0.20, 0.30, 0.42], [&"fx_slow_dmg", 0.07, 0.10, 0.14]], "lines": ["때린 적이 2초 동안 {0}% 느려진다", "느려진 적에게 피해 +{1}%"], "perk": &"slow"},
	{"id": &"prompt", "name": "스킬 바로 쓰기", "group": "유", "build": "스킬", "weight": 8.0, "glyph": "바", "needs": "skill",
		"mods": [[&"fx_prompt", 2.0, 3.0, 4.0], [&"skill_dmg", 0.14, 0.20, 0.30]], "units": ["n", ""], "lines": ["스킬이 준비되고 1초 안에 쓰면 쿨타임 -{0}초", "스킬 피해 +{1}%"], "perk": &"prompt"},
	# --- playthings: one sees them on the floor (PerksToys) ---
	{"id": &"slip", "name": "바나나 껍질", "group": "유", "build": "기동", "weight": 12.0, "glyph": "바", "within": 240.0,
		"mods": [[&"fx_slip", 0.333333, 0.416667, 0.555556]], "units": ["every"], "lines": ["달리면 {0}초마다 껍질을 흘린다. 밟은 적은 넘어져 피해 600%, 옆 적도 넘어진다"], "perk": &"slip"},
	{"id": &"splash", "name": "물풍선", "group": "공", "build": "스킬", "weight": 12.0, "glyph": "물", "needs": "skill",
		"mods": [[&"fx_splash", 1.3, 1.9, 2.8]], "lines": ["스킬을 쓰면 물풍선도 던져 피해 {0}%", "젖은 적은 2초 느려진다"], "perk": &"splash"},
	{"id": &"snow", "name": "눈덩이", "group": "공", "build": "기동", "weight": 12.0, "glyph": "눈",
		"mods": [[&"fx_snow", 1.1, 1.5, 2.2]], "lines": ["달리면 눈덩이가 커지고, 멈추면 굴러가 피해 {0}%"], "perk": &"snow"},
	{"id": &"coins", "name": "동전 줍기", "group": "공", "build": "치명", "weight": 12.0, "glyph": "동",
		"mods": [[&"fx_coins", 0.166667, 0.20, 0.25]], "units": ["every"], "lines": ["쓰러진 적의 동전을 {0}개 주우면 다음 평타는 피해 3배 치명타"], "perk": &"coins"},
	{"id": &"rps", "name": "가위바위보", "group": "유", "build": "", "weight": 9.0, "glyph": "가",
		"mods": [[&"fx_rps", 0.09, 0.13, 0.19]], "lines": ["스테이지마다 가위는 공격 속도, 바위는 방어, 보는 스킬 충전 +{0}%"], "perk": &"rps"},
	{"id": &"scare", "name": "허수아비", "group": "방", "build": "스킬", "weight": 12.0, "glyph": "허", "needs": "skill",
		"mods": [[&"fx_scare", 1.6, 2.0, 2.5]], "units": ["n"], "lines": ["스킬을 쓴 자리에 {0}초 동안 허수아비가 서서 적을 속인다"], "perk": &"scare"},
	{"id": &"plane", "name": "종이비행기", "group": "공", "build": "특성", "weight": 12.0, "glyph": "종",
		"mods": [[&"fx_plane", 0.142857, 0.166667, 0.20]], "units": ["every"], "lines": ["{0}초마다 종이비행기를 날린다", "가장 먼 적에게 피해 750%"], "perk": &"plane"},
	{"id": &"close", "name": "아슬아슬", "group": "유", "build": "스킬", "weight": 12.0, "glyph": "아", "needs": "skill",
		"mods": [[&"fx_close", 1.0, 1.5, 2.2], [&"skill_dmg", 0.14, 0.20, 0.30]], "units": ["n", ""], "lines": ["아슬아슬하게 피하면 스킬 쿨타임 -{0}초", "스킬 피해 +{1}%"], "perk": &"close"},
	{"id": &"balloon", "name": "풍선", "group": "방", "build": "생존", "weight": 12.0, "glyph": "풍",
		"mods": [[&"fx_balloon", 0.18, 0.25, 0.36]], "lines": ["스테이지마다 처음 맞을 때 피해 -{0}%", "가까운 적은 밀려나고 0.4초 기절한다"], "perk": &"balloon"},
	{"id": &"spring", "name": "용수철 신발", "group": "유", "build": "기동", "weight": 12.0, "glyph": "용",
		"mods": [[&"fx_spring", 0.26, 0.36, 0.50], [&"fx_spring_dmg", 2.5, 3.5, 5.0]],
		"lines": ["벽에 튕기면 1초 동안 이동 속도·방어 +{0}%", "내려서며 밟은 적에게 피해 {1}%"], "perk": &"spring"},
	{"id": &"star", "name": "별 줍기", "group": "공", "build": "", "weight": 12.0, "glyph": "별",
		"mods": [[&"fx_star", 0.09, 0.13, 0.18]], "lines": ["스테이지마다 별이 하나 떨어진다. 8초 안에 주우면 스테이지 끝까지 피해 +{0}%"], "perk": &"star"},
	{"id": &"flick", "name": "딱밤", "group": "방", "build": "생존", "weight": 12.0, "glyph": "딱",
		"mods": [[&"fx_flick", 1.2, 1.5, 2.0], [&"fx_flick_dmg", 4.0, 5.5, 8.0]], "units": ["n", ""],
		"lines": ["8초마다 가장 가까운 적에게 딱밤! {0}초 동안 어질어질, 피해 {1}%"], "perk": &"flick"},
	{"id": &"pebble", "name": "돌멩이 줍기", "group": "공", "build": "평타", "weight": 12.0, "glyph": "돌",
		"mods": [[&"fx_pebble", 0.85, 1.2, 1.7]], "lines": ["평타와 함께 돌멩이를 던져 두 번 맞힌다. 피해 {0}%씩. 주우면 바로 또 던진다"], "perk": &"pebble"},
	{"id": &"giftbox", "name": "깜짝 상자", "group": "유", "build": "", "weight": 12.0, "glyph": "깜",
		"mods": [[&"fx_giftbox", 0.24, 0.34, 0.48]], "lines": ["스테이지마다 깜짝 상자! 10초 동안 이동 속도, 공격 속도, 피해, 방어 중 하나 +{0}%"], "perk": &"giftbox"},
	{"id": &"ouch", "name": "엄살", "group": "방", "build": "생존", "weight": 12.0, "glyph": "엄",
		"mods": [[&"fx_ouch", 1.6, 2.2, 3.0]], "units": ["n"], "lines": ["맞으면 엄살을 부린다. 가까운 적이 {0}초 동안 멍하니 쳐다본다 (5초마다)"], "perk": &"ouch"},
	{"id": &"three", "name": "하나 둘 셋", "group": "공", "build": "스킬", "weight": 6.0, "glyph": "셋", "needs": "skill",
		"mods": [[&"fx_three", 1.6, 2.3, 3.3]], "lines": ["세 번째 스킬마다 피해 +{0}%"], "perk": &"three"},
]

const OWNER := &"perk"
const TAG := &"perk_extra"          # the small extra hit of 치명타 덤
const STAND_SPEED := 20.0           # px/s: slower than this counts as standing
const RUN_SPEED := 60.0             # ... and faster than this as moving
const NEAR := 60.0                  # px from the hero to the enemy's edge that count as "바로 앞"
const FAR_SHARE := 0.7              # "멀리": beyond this share of the reach of his own basic attack
const HALF := 0.5                   # "절반 아래" (his own health, an enemy's health)
const LAST_N := 3                   # "셋 이하로 남으면": bodies on the field, waiting ones included
const BUNCH_N := 3                  # this many bodies ...
const BUNCH_R := 95.0               # ... within this many px of the one that is hit
const REST_TIME := 1.0              # seconds without a swing
const FIFTH := 5
const STREAK_HITS := 30
const AFTER_TIME := 3.0
const COVER_TIME := 3.0
const REVENGE_TIME := 6.0
const MARK_TIME := 3.0
const LONG_STEP := 5.0              # seconds of the round per step
const LONG_MAX := 5
const EXTRA_DELAY := 0.07
const RECAST_MAX := 5               # enemies per cast that count
const KILLRUN_TIME := 2.0
const SLOW_TIME := 2.0
const LONE_R := 130.0               # nobody else within this many px of it (bodies' centres)
const WALL_R := 90.0                # px from an edge of the floor to the enemy's edge
const FOLLOW_TIME := 5.0
const DODGE_TIME := 3.0
const HALT_RUN := 1.0               # seconds of running before the stop
const HALT_TIME := 2.0
const CROWD_N := 3                  # enemies ...
const CROWD_R := 120.0              # ... this close: px from the hero to their edge (as 주먹세례)
const PROMPT_TIME := 1.0
const PROC_SHARE := 0.10            # share of his damage that must come from procs for a "proc" card: +36 % of less is not felt
## ... and the jobs whose own trait deals no damage of that kind at all (measured, cards_meter "own": 0.0 to 0.4 %)
const PROC_NONE: Array[StringName] = [&"archer", &"batter", &"boxer", &"carp", &"medic"]
const TIMEOUT_AT := 0.30             # share of his health: a blow that leaves him less than this
const HUSH_GAP := 4.0               # s from one to the next, however fast his skills come back
const CUE_GAP := 0.6                # seconds between two cues, whichever rules they belong to
const M_MARK := &"perk_mark"        # enemy meta: marked by the trait until this world time


## Cards that are gone, and the one that does their work now: a run that was saved with one goes on with the other.
const RENAMED := {
	&"leech_big": &"leech", &"brace": &"mercy", &"rare": &"def", &"heavy": &"def", &"shots": &"def", &"hold": &"cover", &"steady": &"stand",
	&"escape": &"dodge", &"push": &"wall", &"ranged": &"windup", &"combo": &"skill", &"fresh": &"opener",
}


static func current(id: StringName) -> StringName:
	return RENAMED.get(id, id)


## May this card be dealt to this hero now? (`c`: an ordinary card or a prism)
static func allowed(c: Dictionary, p: Player) -> bool:
	if p.job != null and p.job.engage() > float(c.get("within", INF)):
		return false
	match String(c.get("needs", "")):
		"skill":
			return p.job != null and p.job.skill_label != ""
		"proc":
			var st := Growth.attach(p)
			if st.total <= 0.0:                # (a run that begins further on: all its cards are dealt before the first blow)
				return _some_proc(p)
			return st.proc >= st.total * PROC_SHARE
	return true


## Nothing has been measured yet: does his trait deal damage that could be raised, or a prism he has?
static func _some_proc(p: Player) -> bool:
	if p.job != null and not p.job.id in PROC_NONE:
		return true
	return Prisms.LIST.any(func(d: Dictionary) -> bool: return d.group == "공" and d.build == "특성" and p.vars.has(StringName("prism_on_" + String(d.id))))


## Switch a rule on (once per run).
static func start(id: StringName, p: Player) -> void:
	var on: Dictionary = p.vars.get_or_add(&"perks", {})
	if on.has(id):
		return
	on[id] = true
	if PerksToys.start(id, p):
		return
	match id:
		&"leech_skill": _leech_skill(p)
		&"leech_low": _leech_low(p)
		&"near": _near(p)
		&"far": _far(p)
		&"run": _run(p)
		&"still": _still(p)
		&"stand": _stand(p)
		&"opener": _opener(p)
		&"weak": _weak(p)
		&"bunch": _bunch(p)
		&"last": _last(p)
		&"windup": _windup(p)
		&"mark": _mark(p)
		&"rest": _rest(p)
		&"fifth": _fifth(p)
		&"streak": _streak(p)
		&"after": _after(p)
		&"long": _long(p)
		&"extra": _extra(p)
		&"revenge": _revenge(p)
		&"shell": _shell(p)
		&"cover": _cover(p)
		&"recast": _recast(p)
		&"killrun": _killrun(p)
		&"slow": _slow(p)
		&"lone": _lone(p)
		&"wall": _wall(p)
		&"follow": _follow(p)
		&"dodge": _dodge(p)
		&"halt": _halt(p)
		&"crowd": _crowd(p)
		&"mercy": _mercy(p)
		&"timeout": _timeout(p)
		&"hush": _hush(p)
		&"prompt": _prompt(p)
		_:
			push_error("Perks: no rule '%s'" % id)


# --- shared ---------------------------------------------------------------------------------------------

## What each cast has used up of a "스킬 한 번에 .." limit. The hits of two skills, or of a skill and the repeat of the
## one before, can land in turns, so the last few casts are kept side by side.
class Casts:
	const KEEP := 4
	var _ids := PackedInt32Array()
	var _used: Array[Dictionary] = []
	var _at := 0

	func _init() -> void:
		_ids.resize(KEEP)
		_ids.fill(-1)
		for i in KEEP:
			_used.append({})

	## The record of the cast this hit belongs to (empty when it is a new cast).
	func of(h: Hit, p: Player) -> Dictionary:
		var id := h.cast_id if h.cast_id != 0 else p.cast_id
		var i := _ids.find(id)
		if i < 0:
			_at = (_at + 1) % KEEP
			i = _at
			_ids[i] = id
			_used[i].clear()
		return _used[i]

## Damage +k. A hit with mult 0 carries what another hit was worth as flat damage (두 번 치기, 스킬 한 번 더,
## 튕기는 평타, 터지는 치명타, 치명타 덤): the bonus is already in it and must not be counted a second time.
static func _boost(h: Hit, k: float, card: StringName) -> void:
	if h.mult == 0.0:
		return
	h.mult *= 1.0 + k
	h.flat *= 1.0 + k
	Tally.more(h, card, 1.0 + k)


## px from the hero to the edge of an enemy's body.
static func gap(p: Player, e: Enemy) -> float:
	return p.position.distance_to(e.position) - e.radius


static func far_from(p: Player) -> float:
	return p.engage_reach() * FAR_SHARE


## Is the hero in a skill's own action right now?
static func _casting(p: Player) -> bool:
	if not p.acting():
		return false
	var k: StringName = p.act.get("kind", &"")
	return k == &"skill" or k == &"sub"


## THE cue of this file: one thin ring closing on his feet, in the job's colour. "It is ready."
static func _cue(p: Player) -> void:
	if G.fx == null or G.t < float(p.vars.get(&"perk_cue", -1.0)):
		return
	p.vars[&"perk_cue"] = G.t + CUE_GAP
	G.fx.ring(p.position, 44.0, 17.0, 0.22, p.job_accent(), 3.0, 0.5)


## "빨간 자리": an enemy's warning that is still filling. `out` gets every one the hero stands in.
static func _reds(p: Player, out: Array[Telegraph]) -> void:
	out.clear()
	for t: Telegraph in p.world.telegraphs:
		if not t.fired and not t.cancelled and t.contains(p.position, Cfg.PLAYER_RADIUS):
			out.append(t)


# --- 흡혈 -------------------------------------------------------------------------------------------------

static func _leech_skill(p: Player) -> void:
	p.on(&"hit", func(h: Hit, _e: Enemy) -> void:
		if h.src == &"skill" or h.src == &"sub":
			p.leech(h.amount * p.stats.get_stat(&"fx_leech_skill")), OWNER)


static func _leech_low(p: Player) -> void:
	p.on(&"hit", func(h: Hit, _e: Enemy) -> void:
		if h.is_direct() and p.hp < p.max_hp * HALF:
			p.leech(h.amount * p.stats.get_stat(&"fx_leech_low")), OWNER)


# --- where the hero stands -------------------------------------------------------------------------------

static func _near(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if gap(p, e) <= NEAR:
			_boost(h, p.stats.get_stat(&"fx_near"), &"stat:near"), OWNER)


static func _far(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if gap(p, e) > far_from(p):
			_boost(h, p.stats.get_stat(&"fx_far"), &"stat:far"), OWNER)


static func _run(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if p.vel.length_squared() > RUN_SPEED * RUN_SPEED:
			_boost(h, p.stats.get_stat(&"fx_run"), &"stat:run"), OWNER)


## A buff on the stat sheet, touched only when he stops, starts, or takes another copy.
static func _still(p: Player) -> void:
	var cur := [0.0]
	p.on(&"update", func(_dt: float) -> void:
		var want := p.stats.get_stat(&"fx_still") if p.vel.length_squared() < STAND_SPEED * STAND_SPEED else 0.0
		if want == cur[0]:
			return
		cur[0] = want
		if want > 0.0:
			p.stats.add(&"perk_still", &"aspd", want, "buff")
		else:
			p.stats.remove(&"perk_still"), OWNER)


static func _stand(p: Player) -> void:
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if p.vel.length_squared() < STAND_SPEED * STAND_SPEED:
			h.amount *= 1.0 - p.stats.get_stat(&"fx_stand"), OWNER)
	p.on(&"hurt", func(_h: Hit) -> void:
		if p.vel.length_squared() < STAND_SPEED * STAND_SPEED:
			p.push = Vector2.ZERO, OWNER)


# --- whom he hits ----------------------------------------------------------------------------------------

static func _opener(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if h.is_direct() and e.hp >= e.max_hp - 0.01:
			_boost(h, p.stats.get_stat(&"fx_opener"), &"stat:opener"), OWNER)


## The crit roll itself is the world's: this one comes before it and is sized so that both together give
## exactly his crit chance + x.
static func _weak(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if not h.can_crit or h.force_crit or e.hp >= e.max_hp * HALF:
			return
		var rest := 1.0 - p.stats.get_stat(&"crit")
		if rest <= 0.0 or G.rng.randf() < p.stats.get_stat(&"fx_weak") / rest:
			h.force_crit = true
			Tally.forced(h, &"stat:weak"), OWNER)


static func _bunch(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if bunched(p, e):
			_boost(h, p.stats.get_stat(&"fx_bunch"), &"stat:bunch"), OWNER)


static func bunched(p: Player, e: Enemy) -> bool:
	var n := 0
	for o: Enemy in p.world.enemies:
		if not o.dead and o.position.distance_squared_to(e.position) <= BUNCH_R * BUNCH_R:
			n += 1
			if n >= BUNCH_N:
				return true
	return false


static func _last(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if p.world.alive_count() <= LAST_N:
			_boost(h, p.stats.get_stat(&"fx_last"), &"stat:last"), OWNER)


## "공격하려는 적": its red warning is on the ground right now.
static func _windup(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if e.warning():
			_boost(h, p.stats.get_stat(&"fx_windup"), &"stat:windup"), OWNER)


static func _lone(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if alone(p, e):
			_boost(h, p.stats.get_stat(&"fx_lone"), &"stat:lone"), OWNER)


static func alone(p: Player, e: Enemy) -> bool:
	for o: Enemy in p.world.enemies:
		if o != e and not o.dead and o.position.distance_squared_to(e.position) <= LONE_R * LONE_R:
			return false
	return true


static func _wall(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if at_wall(e):
			_boost(h, p.stats.get_stat(&"fx_wall"), &"stat:wall"), OWNER)


static func at_wall(e: Enemy) -> bool:
	return not Cfg.ARENA.grow(-(WALL_R + e.radius)).has_point(e.position)


static func _mark(p: Player) -> void:
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if not h.is_direct() and h.tag != TAG and not e.dead:
			e.set_meta(M_MARK, G.t + MARK_TIME), OWNER)
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if h.is_direct() and G.t < float(e.get_meta(M_MARK, -1.0)):
			_boost(h, p.stats.get_stat(&"fx_mark"), &"stat:mark"), OWNER)


# --- when he hits ----------------------------------------------------------------------------------------

## The whole swing counts, whoever it hits. The ring shows once that the next swing is the strong one.
static func _rest(p: Player) -> void:
	var st := [-REST_TIME, -1, false]              # last swing at, the charged swing's id, ring shown
	p.keep_vars(&"perk_rest", st, [1, 2], [0])
	p.on(&"basic_swing", func(swing: int, _tag: StringName) -> void:
		if G.t - float(st[0]) >= REST_TIME:
			st[1] = swing
		st[0] = G.t
		st[2] = false, OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if h.src == &"basic" and h.swing_id == st[1]:
			_boost(h, p.stats.get_stat(&"fx_rest"), &"stat:rest"), OWNER)
	p.on(&"update", func(_dt: float) -> void:
		if not st[2] and G.t - float(st[0]) >= REST_TIME and p.world.alive_count() > 0:
			st[2] = true
			_cue(p), OWNER)


static func _fifth(p: Player) -> void:
	var st := [0, -1]                              # swings, the strong swing's id
	p.keep_vars(&"perk_fifth", st, [0, 1])
	p.on(&"basic_swing", func(swing: int, _tag: StringName) -> void:
		st[0] += 1
		if st[0] % FIFTH == 0:
			st[1] = swing, OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if h.src == &"basic" and h.swing_id == st[1]:
			_boost(h, p.stats.get_stat(&"fx_fifth"), &"stat:fifth"), OWNER)


static func _streak(p: Player) -> void:
	var n := [0]
	p.keep_vars(&"perk_streak", n, [0])
	p.on(&"hit", func(h: Hit, _e: Enemy) -> void:
		if h.is_direct():
			n[0] += 1
			if n[0] == STREAK_HITS:
				_cue(p), OWNER)
	p.on(&"hurt", func(_h: Hit) -> void: n[0] = 0, OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if n[0] >= STREAK_HITS:
			_boost(h, p.stats.get_stat(&"fx_streak"), &"stat:streak"), OWNER)


static func _after(p: Player) -> void:
	var st := [-1.0, false]                        # until, was casting
	p.keep_vars(&"perk_after", st, [1], [0])
	p.on(&"update", func(_dt: float) -> void:
		var now := _casting(p)
		if st[1] and not now:
			st[0] = G.t + AFTER_TIME
		st[1] = now, OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if h.src == &"basic" and G.t < float(st[0]):
			_boost(h, p.stats.get_stat(&"fx_after"), &"stat:after"), OWNER)


## What 특성 강화 raises as well: everything that is not his own blow, and 달리며 베기. (치명타 덤 is a share of such a blow.)
static func _from_trait(h: Hit) -> bool:
	return (not h.is_direct() or h.src == &"dash") and h.tag != TAG and (h.mult != 0.0 or h.flat != 0.0)


## Damage +k on such a hit, as 특성 강화 gives it. 주사위, 돼지 저금통, 튕기는 평타 and 터지는 치명타 carry what an own
## blow was worth (mult 0), and no bonus of this kind was ever in an own blow: nothing is counted twice.
static func _boost_trait(h: Hit, k: float, card: StringName) -> void:
	h.mult *= 1.0 + k
	h.flat *= 1.0 + k
	Tally.more(h, card, 1.0 + k)


static func _follow(p: Player) -> void:
	var until := [-1.0]
	p.keep_vars(&"perk_follow", until, [], [0])
	p.on(&"skill", func(_kind: StringName) -> void: until[0] = G.t + FOLLOW_TIME, OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if G.t < float(until[0]) and _from_trait(h):
			_boost_trait(h, p.stats.get_stat(&"fx_follow"), &"stat:follow"), OWNER)


## Out of a warning while it is still filling, on his own feet: one that went off over him, or whose enemy fell,
## does not count.
static func _dodge(p: Player) -> void:
	var until := [-1.0]
	p.keep_vars(&"perk_dodge", until, [], [0])
	var was: Array[Telegraph] = []
	var now: Array[Telegraph] = []
	p.on(&"update", func(_dt: float) -> void:
		_reds(p, now)
		for t in was:
			if not t.fired and not t.cancelled and not now.has(t):
				if G.t >= float(until[0]):
					_cue(p)
				until[0] = G.t + DODGE_TIME
				p.stats.add(&"perk_dodge", &"move", p.stats.get_stat(&"fx_dodge"), "buff", float(until[0]))
		was.assign(now), OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if G.t < float(until[0]):
			_boost(h, p.stats.get_stat(&"fx_dodge"), &"stat:dodge"), OWNER)


static func _halt(p: Player) -> void:
	var st := [0.0, -1.0]                          # seconds he has been running, until
	p.keep_vars(&"perk_halt", st, [0], [1])
	p.on(&"update", func(dt: float) -> void:
		var v := p.vel.length_squared()
		if v > RUN_SPEED * RUN_SPEED:
			st[0] += dt
		elif v < STAND_SPEED * STAND_SPEED:
			if float(st[0]) >= HALT_RUN:
				st[1] = G.t + HALT_TIME
			st[0] = 0.0, OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if G.t < float(st[1]):
			_boost(h, p.stats.get_stat(&"fx_halt"), &"stat:halt"), OWNER)


static func _long(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		var n := mini(int(p.world.director.stage_time / LONG_STEP), LONG_MAX)
		if n > 0:
			_boost(h, p.stats.get_stat(&"fx_long") * n, &"stat:long"), OWNER)


## The share is of the damage that was dealt. The small hit goes through the damage buckets again, so
## they are taken out of it first; it cannot crit and nothing listens to it.
static func _extra(p: Player) -> void:
	p.on(&"crit", func(h: Hit, e: Enemy) -> void:
		if h.echo or not h.is_direct() or e.dead:
			return
		var key := e.get_instance_id()
		var amount := h.amount * p.stats.get_stat(&"fx_extra")
		p.world.defer(EXTRA_DELAY, func() -> void: _extra_hit(p, key, amount)), OWNER)


static func _extra_hit(p: Player, enemy_id: int, amount: float) -> void:
	var e := instance_from_id(enemy_id) as Enemy
	if e == null or e.dead or not e.targetable or p.dead:
		return
	var t := Hit.make(&"proc", 0.0, &"proc").with_knock(0.0).with_tag(TAG).with_accent(p.job_accent())
	t.flat = amount / maxf(p.stats.get_stat(&"dmg_mul") * p.stats.get_stat(&"proc_dmg") * e.vuln_mul(), 0.01)
	t.echo = true
	t.can_crit = false
	t.no_flinch = true
	t.settled = true
	p.world.hit_one(e, t)


static func _revenge(p: Player) -> void:
	var until := [-1.0]
	p.keep_vars(&"perk_revenge", until, [], [0])
	p.on(&"hurt", func(_h: Hit) -> void: until[0] = G.t + REVENGE_TIME, OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if G.t < float(until[0]):
			_boost(h, p.stats.get_stat(&"fx_revenge"), &"stat:revenge"), OWNER)


# --- what hits him ---------------------------------------------------------------------------------------

## What is left of last round's shield is replaced, not added to. One step late on purpose: a shield another card
## brings at the start of the round comes first, and this one goes on top.
static func _shell(p: Player) -> void:
	var mine := [0.0]
	p.keep_vars(&"perk_shell", mine, [0])
	p.on(&"stage_start", func(_stage: int) -> void:
		p.world.defer(0.0, func() -> void:
			if p.dead:
				return
			var n := p.max_hp * p.stats.get_stat(&"fx_shell")
			p.shield = maxf(p.shield - float(mine[0]), 0.0) + n
			mine[0] = n), OWNER)
	p.on(&"hurt", func(_h: Hit) -> void: mine[0] = minf(float(mine[0]), p.shield), OWNER)


static func _cover(p: Player) -> void:
	var until := [-1.0]
	p.keep_vars(&"perk_cover", until, [], [0])
	p.on(&"skill", func(_kind: StringName) -> void: until[0] = G.t + COVER_TIME, OWNER)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if G.t < float(until[0]):
			h.amount *= 1.0 - p.stats.get_stat(&"fx_cover"), OWNER)


# --- a moment in which nothing hurts him --------------------------------------------------------------------

## Everybody is left alone for Cfg.MERCY_TIME after a blow: he for longer. (A puddle that only stings gives none of it.)
static func _mercy(p: Player) -> void:
	Untouchable.wear(p)
	p.on(&"hurt", func(h: Hit) -> void:
		if h.tag != Player.STING and p.hp > 0.0:
			Untouchable.give(p, Cfg.MERCY_TIME + p.stats.get_stat(&"fx_mercy")), OWNER)


static func _timeout(p: Player) -> void:
	var spent := [false]
	p.keep_vars(&"perk_timeout", spent, [0])
	Untouchable.wear(p)
	p.on(&"stage_start", func(_stage: int) -> void: spent[0] = false, OWNER)
	p.on(&"hurt", func(h: Hit) -> void:
		if spent[0] or h.tag == Player.STING or p.hp <= 0.0 or p.hp >= p.max_hp * TIMEOUT_AT:
			return
		spent[0] = true
		Untouchable.give(p, p.stats.get_stat(&"fx_timeout"))
		G.fx.text(p.position + Vector2(0.0, -138.0), "타임!", Pal.DARK, 30, 0.7), OWNER)


## A skill during which nothing hurts him anyway ("iframes": 요리사, 드라이버, 닌자) comes first and the card goes on where that ends:
## it gives every job what it says.
static func _hush(p: Player) -> void:
	var st := [0.0, false]                         # not again before, the skill's own safety is still running
	p.keep_vars(&"perk_hush", st, [1], [0])
	Untouchable.wear(p)
	var begin := func() -> void:
		st[1] = false
		Untouchable.give(p, p.stats.get_stat(&"fx_hush"))
	p.on(&"skill", func(_kind: StringName) -> void:
		if G.t < float(st[0]):
			return
		st[0] = G.t + HUSH_GAP
		if not p.act.has("iframes"):
			begin.call()
			return
		st[1] = true
		p.set_invuln(float(p.act.iframes[0]) * p.act_dur), OWNER)      # (until his own begins: the car has to come first)
	p.on(&"update", func(_dt: float) -> void:
		if st[1] and (not p.act.has("iframes") or p.act_frac() > float(p.act.iframes[1])):
			begin.call(), OWNER)


static func _crowd(p: Player) -> void:
	p.on(&"pre_hurt", func(h: Hit) -> void:
		var n := 0
		for e: Enemy in p.world.enemies:
			if not e.dead and gap(p, e) <= CROWD_R:
				n += 1
		if n >= CROWD_N:
			h.amount *= 1.0 - p.stats.get_stat(&"fx_crowd"), OWNER)


# --- moving and casting ----------------------------------------------------------------------------------

## Each enemy pays once per cast, however often the skill hits it.
static func _recast(p: Player) -> void:
	var casts := Casts.new()
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if h.src != &"skill" and h.src != &"sub":
			return
		var seen := casts.of(h, p)
		var key := e.get_instance_id()
		if seen.size() >= RECAST_MAX or seen.has(key):
			return
		seen[key] = true
		var back := p.stats.get_stat(&"fx_recast")
		p.cd_skill.refund(back)
		if not p.sub_skill.is_empty():
			p.cd_sub.refund(back), OWNER)


## &"takedown" is Growth's: a kill, or a boss losing another step of its health.
static func _killrun(p: Player) -> void:
	Growth.attach(p)
	var until := [-1.0]
	p.keep_vars(&"perk_killrun", until, [], [0])
	p.on(&"takedown", func(_e: Enemy) -> void:
		until[0] = G.t + KILLRUN_TIME
		p.stats.add(&"perk_killrun", &"move", p.stats.get_stat(&"fx_killrun"), "buff", until[0]), OWNER)
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if h.is_direct() and G.t < float(until[0]):
			_boost(h, p.stats.get_stat(&"fx_killrun_dmg"), &"stat:killrun"), OWNER)


## Whoever made him slow: 바나나 껍질, 물풍선 and ice count as well.
static func _slow(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if h.is_direct() and G.t < e.slow_until:
			_boost(h, p.stats.get_stat(&"fx_slow_dmg"), &"stat:slow"), OWNER)
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if h.is_direct() and not e.dead:
			e.add_slow(1.0 - p.stats.get_stat(&"fx_slow"), SLOW_TIME), OWNER)


## Each button by itself. A press that was waiting for the very step it came back is the quickest there is.
static func _prompt(p: Player) -> void:
	var since := {&"skill": -1.0, &"sub": -1.0}    # when it came back; -1 = it is still running
	p.keep_vars(&"perk_prompt", since, [], [&"skill", &"sub"])
	p.on(&"update", func(_dt: float) -> void:
		since[&"skill"] = _since(p.cd_skill, since[&"skill"])
		since[&"sub"] = _since(p.cd_sub, since[&"sub"]), OWNER)
	p.on(&"skill", func(kind: StringName) -> void:
		var at := float(since.get(kind, -INF))
		if at < 0.0 or G.t - at <= PROMPT_TIME:
			(p.cd_sub if kind == &"sub" else p.cd_skill).refund(p.stats.get_stat(&"fx_prompt"))
		since[kind] = -1.0, OWNER)


static func _since(cd: Cooldown, at: float) -> float:
	if not cd.ready():
		return -1.0
	return G.t if at < 0.0 else at
