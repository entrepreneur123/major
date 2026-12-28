class_name Perks
## RULE CARDS: ordinary augments that say WHEN they help, next to the plain stats of Deck.STAT_CARDS.
## Weak on purpose (only a prism may change a run by itself): each is worth about one plain stat card of
## the same tier IF the player plays to it, less if not. (Measured shares: --tool=cards_meter.)
##
## A card of CARDS has the shape of a STAT_CARDS entry (id, name, group, build, weight, glyph, mods, lines)
## plus:
##   "mods"   [[&"fx_<name>", 일반, 희귀, 영웅], ...]. An "fx_" key is a free number of the stat sheet
##            (Stats: FX KEYS): it starts at 0 and adds up with every copy of the card, up to CAPS. A normal
##            stat may stand here too (흡혈).
##   "units"  one per mod: "" = a percentage (default), "n" = a plain number (seconds, hits, blades),
##            "every" = the key is a RATE and the card says its turn-over ("6초마다" is 1/6): two copies add up right
##   "perk"   the id of the rule in start() that reads those keys ("" / missing = the stat sheet does it all)
##   "needs"  "skill" = only dealt while the hero has a skill button
##            "proc"  = only dealt while his trait / prisms really do damage (Growth's meter)
##            "far"   = only dealt once the land has enemies that attack from a distance (land 2 has none for long)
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
	&"fx_opener": 0.80, &"fx_stand": 0.30, &"fx_revenge": 0.60,
	&"fx_near": 0.40, &"fx_far": 0.40, &"fx_rest": 3.50, &"fx_run": 0.35, &"fx_still": 0.50, &"fx_bunch": 0.60, &"fx_last": 1.20,
	&"fx_streak": 0.45, &"fx_fifth": 2.10, &"fx_after": 0.90, &"fx_long": 0.12, &"fx_weak": 0.60, &"fx_extra": 0.90, &"fx_windup": 1.40,
	&"fx_mark": 1.00,
	&"fx_shell": 0.24, &"fx_shots": 0.60, &"fx_heavy": 0.40, &"fx_push": 2.00, &"fx_cover": 0.45,
	&"fx_recast": 1.00, &"fx_killrun": 0.40, &"fx_slow": 0.50, &"fx_steady": 0.90,
	&"fx_leech_skill": 0.09, &"fx_leech_low": 0.054, &"fx_leech_big": 0.135,
	&"fx_crowd": 0.45, &"fx_brace": 0.50, &"fx_rare": 0.50, &"fx_hold": 0.40, &"fx_escape": 0.90,
	&"fx_dodge": 0.35, &"fx_halt": 0.50, &"fx_combo": 3.20, &"fx_prompt": 5.00, &"fx_follow": 1.30, &"fx_fresh": 1.50,
	&"fx_mercy": 0.90, &"fx_timeout": 3.50, &"fx_hush": 0.80,
	&"fx_lone": 0.40, &"fx_ranged": 1.40, &"fx_wall": 0.60,
	# the playthings (PerksToys)
	&"fx_slip": 0.50, &"fx_splash": 3.80, &"fx_snow": 4.00, &"fx_coins": 0.50, &"fx_rps": 0.50, &"fx_scare": 4.00,
	&"fx_plane": 0.60, &"fx_close": 3.50, &"fx_balloon": 0.90,
	&"fx_spring": 0.70, &"fx_star": 0.60, &"fx_flick": 5.00, &"fx_pebble": 3.00, &"fx_flick_dmg": 12.00, &"fx_giftbox": 0.80, &"fx_ouch": 3.00,
	&"fx_three": 2.50,
}

## The second line of every life-steal card: their shared budget (Player.LS_ROUND; cards_check compares the two).
const LEECH_LINE := "한 스테이지에 체력의 24%까지"

const CARDS: Array[Dictionary] = [
	# --- 흡혈: the only ordinary cards that give health back (Player.leech holds their shared budget) ---
	{"id": &"leech", "name": "흡혈", "group": "방", "build": "생존", "weight": 8.0, "glyph": "흡",
		"mods": [[&"lifesteal", 0.005, 0.007, 0.010]], "lines": ["준 피해의 {0}%만큼 체력 회복", LEECH_LINE]},
	{"id": &"leech_skill", "name": "스킬 흡혈", "group": "방", "build": "스킬", "weight": 7.0, "glyph": "술", "needs": "skill",
		"mods": [[&"fx_leech_skill", 0.014, 0.020, 0.030]], "lines": ["스킬로 준 피해의 {0}%만큼 체력 회복", LEECH_LINE], "perk": &"leech_skill"},
	{"id": &"leech_low", "name": "위급할 때 흡혈", "group": "방", "build": "생존", "weight": 7.0, "glyph": "위",
		"mods": [[&"fx_leech_low", 0.008, 0.012, 0.018]], "lines": ["체력이 절반 아래면 준 피해의 {0}%만큼 회복", LEECH_LINE], "perk": &"leech_low"},
	{"id": &"leech_big", "name": "보스 흡혈", "group": "방", "build": "강적", "weight": 7.0, "glyph": "큰",
		"mods": [[&"fx_leech_big", 0.020, 0.030, 0.045]], "lines": ["정예·보스에게 준 피해의 {0}%만큼 체력 회복", LEECH_LINE], "perk": &"leech_big"},
	# --- where the hero stands ---
	{"id": &"near", "name": "바짝 붙기", "group": "공", "build": "", "weight": 8.0, "glyph": "붙",
		"mods": [[&"fx_near", 0.08, 0.12, 0.17]], "lines": ["바로 앞의 적에게 피해 +{0}%"], "perk": &"near"},
	{"id": &"far", "name": "거리 두기", "group": "공", "build": "", "weight": 8.0, "glyph": "멀",
		"mods": [[&"fx_far", 0.08, 0.12, 0.17]], "lines": ["멀리 떨어진 적에게 피해 +{0}%"], "perk": &"far"},
	{"id": &"run", "name": "달리며 치기", "group": "공", "build": "기동", "weight": 8.0, "glyph": "달",
		"mods": [[&"fx_run", 0.07, 0.10, 0.14]], "lines": ["움직이는 동안 주는 피해 +{0}%"], "perk": &"run"},
	{"id": &"still", "name": "제자리 공격", "group": "공", "build": "평타", "weight": 8.0, "glyph": "섬",
		"mods": [[&"fx_still", 0.11, 0.16, 0.23]], "lines": ["멈춰 서 있는 동안 공격 속도 +{0}%"], "perk": &"still"},
	{"id": &"stand", "name": "버티기", "group": "방", "build": "생존", "weight": 8.0, "glyph": "버",
		"mods": [[&"fx_stand", 0.08, 0.12, 0.17]], "lines": ["멈춰 서 있는 동안 받는 피해 -{0}%"], "perk": &"stand"},
	# --- whom he hits ---
	{"id": &"opener", "name": "첫 타격", "group": "공", "build": "", "weight": 8.0, "glyph": "첫",
		"mods": [[&"fx_opener", 0.14, 0.20, 0.30]], "lines": ["체력이 가득 찬 적에게 피해 +{0}%"], "perk": &"opener"},
	{"id": &"weak", "name": "약해진 적", "group": "공", "build": "치명", "weight": 8.0, "glyph": "약",
		"mods": [[&"fx_weak", 0.17, 0.25, 0.35]], "lines": ["체력이 절반 아래인 적에게 치명타 확률 +{0}%"], "perk": &"weak"},
	{"id": &"bunch", "name": "몰아 잡기", "group": "공", "build": "", "weight": 8.0, "glyph": "몰",
		"mods": [[&"fx_bunch", 0.12, 0.18, 0.26]], "lines": ["셋 이상 모여 있는 적에게 피해 +{0}%"], "perk": &"bunch"},
	{"id": &"last", "name": "남은 적 잡기", "group": "공", "build": "강적", "weight": 8.0, "glyph": "끝",
		"mods": [[&"fx_last", 0.24, 0.35, 0.50]], "lines": ["적이 셋 이하로 남으면 피해 +{0}%"], "perk": &"last"},
	{"id": &"windup", "name": "먼저 때리기", "group": "공", "build": "", "weight": 8.0, "glyph": "먼",
		"mods": [[&"fx_windup", 0.28, 0.40, 0.60]], "lines": ["공격하려는 적에게 피해 +{0}%"], "perk": &"windup"},
	{"id": &"lone", "name": "외톨이 잡기", "group": "공", "build": "강적", "weight": 5.0, "glyph": "혼",
		"mods": [[&"fx_lone", 0.09, 0.13, 0.18]], "lines": ["옆에 다른 적이 없는 적에게 피해 +{0}%"], "perk": &"lone"},
	{"id": &"ranged", "name": "원거리 적 잡기", "group": "공", "build": "", "weight": 4.0, "glyph": "원", "needs": "far",
		"mods": [[&"fx_ranged", 0.28, 0.40, 0.56]], "lines": ["멀리서 공격하는 적에게 피해 +{0}%"], "perk": &"ranged"},
	{"id": &"wall", "name": "벽에 몰아 치기", "group": "공", "build": "", "weight": 8.0, "glyph": "벽",
		"mods": [[&"fx_wall", 0.13, 0.19, 0.27]], "lines": ["벽 가까이 있는 적에게 피해 +{0}%"], "perk": &"wall"},
	{"id": &"mark", "name": "특성 이어 치기", "group": "공", "build": "특성", "weight": 8.0, "glyph": "이", "needs": "proc",
		"mods": [[&"fx_mark", 0.20, 0.30, 0.42]], "lines": ["특성에 맞은 적에게 3초 동안 피해 +{0}%"], "perk": &"mark"},
	# --- when he hits ---
	{"id": &"rest", "name": "쉬었다 치기", "group": "공", "build": "평타", "weight": 8.0, "glyph": "숨",
		"mods": [[&"fx_rest", 0.70, 1.00, 1.50]], "lines": ["1초 쉰 뒤 첫 평타 피해 +{0}%"], "perk": &"rest"},
	{"id": &"fifth", "name": "다섯 번째 평타", "group": "공", "build": "평타", "weight": 8.0, "glyph": "오",
		"mods": [[&"fx_fifth", 0.40, 0.60, 0.90]], "lines": ["평타 5번째마다 피해 +{0}%"], "perk": &"fifth"},
	{"id": &"streak", "name": "안 맞고 때리기", "group": "공", "build": "평타", "weight": 8.0, "glyph": "연",
		"mods": [[&"fx_streak", 0.08, 0.12, 0.18]], "lines": ["안 맞고 30번 때리면 맞을 때까지 피해 +{0}%"], "perk": &"streak"},
	{"id": &"after", "name": "스킬 뒤 평타", "group": "공", "build": "스킬", "weight": 8.0, "glyph": "뒤", "needs": "skill",
		"mods": [[&"fx_after", 0.19, 0.28, 0.40]], "lines": ["스킬이 끝난 뒤 3초 동안 평타 피해 +{0}%"], "perk": &"after"},
	{"id": &"long", "name": "오래 싸우기", "group": "공", "build": "강적", "weight": 8.0, "glyph": "긴",
		"mods": [[&"fx_long", 0.02, 0.03, 0.045]], "lines": ["싸움 5초마다 피해 +{0}%, 5번까지"], "perk": &"long"},
	{"id": &"extra", "name": "치명타 덤", "group": "공", "build": "치명", "weight": 8.0, "glyph": "덤",
		"mods": [[&"fx_extra", 0.20, 0.28, 0.40]], "lines": ["치명타가 나면 그 피해의 {0}%를 한 번 더 준다"], "perk": &"extra"},
	{"id": &"combo", "name": "평타 뒤 스킬", "group": "공", "build": "스킬", "weight": 8.0, "glyph": "콤", "needs": "skill",
		"mods": [[&"fx_combo", 0.55, 0.80, 1.15]], "lines": ["3초 안에 평타로 때린 적에게 스킬 피해 +{0}%"], "perk": &"combo"},
	{"id": &"follow", "name": "스킬 뒤 특성", "group": "공", "build": "특성", "weight": 8.0, "glyph": "따", "needs": "proc",
		"mods": [[&"fx_follow", 0.21, 0.31, 0.44]], "lines": ["스킬을 쓰면 5초 동안 특성·프리즘 피해 +{0}%"], "perk": &"follow"},
	{"id": &"fresh", "name": "새 적에게 특성", "group": "공", "build": "특성", "weight": 8.0, "glyph": "맏", "needs": "proc",
		"mods": [[&"fx_fresh", 0.25, 0.36, 0.54]], "lines": ["적마다 처음 맞는 특성·프리즘 피해 +{0}%"], "perk": &"fresh"},
	{"id": &"dodge", "name": "피하고 때리기", "group": "공", "build": "기동", "weight": 8.0, "glyph": "피",
		"mods": [[&"fx_dodge", 0.07, 0.10, 0.14]], "lines": ["빨간 자리에서 빠져나오면 3초 동안 피해 +{0}%"], "perk": &"dodge"},
	{"id": &"halt", "name": "달리다 멈추기", "group": "공", "build": "기동", "weight": 8.0, "glyph": "멈",
		"mods": [[&"fx_halt", 0.10, 0.15, 0.21]], "lines": ["1초 달리다 멈추면 2초 동안 피해 +{0}%"], "perk": &"halt"},
	{"id": &"revenge", "name": "되갚기", "group": "공", "build": "생존", "weight": 8.0, "glyph": "갚",
		"mods": [[&"fx_revenge", 0.12, 0.18, 0.26]], "lines": ["맞은 뒤 4초 동안 피해 +{0}%"], "perk": &"revenge"},
	# --- what hits him ---
	{"id": &"shell", "name": "시작 보호막", "group": "방", "build": "생존", "weight": 8.0, "glyph": "막",
		"mods": [[&"fx_shell", 0.04, 0.06, 0.09]], "lines": ["스테이지 시작 때 체력의 {0}%만큼 보호막"], "perk": &"shell"},
	{"id": &"shots", "name": "원거리 방어", "group": "방", "build": "생존", "weight": 7.0, "glyph": "화", "needs": "far",
		"mods": [[&"fx_shots", 0.20, 0.30, 0.42]], "lines": ["멀리서 온 공격에 받는 피해 -{0}%"], "perk": &"shots"},
	{"id": &"heavy", "name": "큰 공격 방어", "group": "방", "build": "생존", "weight": 8.0, "glyph": "대",
		"mods": [[&"fx_heavy", 0.08, 0.12, 0.17]], "lines": ["체력을 10% 넘게 깎는 공격의 피해 -{0}%"], "perk": &"heavy"},
	{"id": &"cover", "name": "스킬 방어", "group": "방", "build": "스킬", "weight": 8.0, "glyph": "덮", "needs": "skill",
		"mods": [[&"fx_cover", 0.10, 0.15, 0.21]], "lines": ["스킬을 쓰면 3초 동안 받는 피해 -{0}%"], "perk": &"cover"},
	{"id": &"hold", "name": "스킬 아껴 두기", "group": "방", "build": "스킬", "weight": 5.0, "glyph": "아", "needs": "skill",
		"mods": [[&"fx_hold", 0.09, 0.14, 0.19]], "lines": ["스킬이 준비되어 있으면 받는 피해 -{0}%"], "perk": &"hold"},
	{"id": &"crowd", "name": "둘러싸여 버티기", "group": "방", "build": "생존", "weight": 8.0, "glyph": "둘",
		"mods": [[&"fx_crowd", 0.10, 0.15, 0.21]], "lines": ["가까운 적이 셋 이상이면 받는 피해 -{0}%"], "perk": &"crowd"},
	{"id": &"brace", "name": "맞은 뒤 막기", "group": "방", "build": "생존", "weight": 5.0, "glyph": "또",
		"mods": [[&"fx_brace", 0.11, 0.16, 0.23]], "lines": ["맞은 뒤 3초 동안 받는 피해 -{0}%"], "perk": &"brace"},
	{"id": &"rare", "name": "한 대 덜 아프게", "group": "방", "build": "생존", "weight": 8.0, "glyph": "한",
		"mods": [[&"fx_rare", 0.08, 0.12, 0.17]], "lines": ["10초 동안 안 맞으면 다음에 맞는 피해 -{0}%"], "perk": &"rare"},
	{"id": &"push", "name": "밀어내기", "group": "방", "build": "평타", "weight": 7.0, "glyph": "밀",
		"mods": [[&"fx_push", 0.40, 0.60, 0.90]], "lines": ["평타가 적을 {0}% 더 멀리 밀어낸다"], "perk": &"push"},
	# --- a moment in which nothing hurts him (Untouchable: what it looks like) ---
	{"id": &"mercy", "name": "한 대면 됐지", "group": "방", "build": "생존", "weight": 8.0, "glyph": "됐",
		"mods": [[&"fx_mercy", 0.30, 0.45, 0.70]], "units": ["n"], "lines": ["맞고 나서 무적인 시간이 {0}초 길어진다"], "perk": &"mercy"},
	{"id": &"timeout", "name": "타임!", "group": "방", "build": "생존", "weight": 8.0, "glyph": "타",
		"mods": [[&"fx_timeout", 1.0, 1.5, 2.2]], "units": ["n"], "lines": ["체력 30% 아래에서 맞으면 {0}초 무적, 스테이지마다 한 번"], "perk": &"timeout"},
	{"id": &"hush", "name": "방해 금지", "group": "방", "build": "스킬", "weight": 8.0, "glyph": "금", "needs": "skill",
		"mods": [[&"fx_hush", 0.30, 0.40, 0.60]], "units": ["n"], "lines": ["스킬을 쓰면 {0}초 동안 무적, 4초에 한 번"], "perk": &"hush"},
	# --- moving and casting ---
	{"id": &"recast", "name": "적중 충전", "group": "유", "build": "스킬", "weight": 8.0, "glyph": "충", "needs": "skill",
		"mods": [[&"fx_recast", 0.20, 0.30, 0.45]], "units": ["n"], "lines": ["스킬에 맞은 적마다 쿨타임 -{0}초, 5명까지"], "perk": &"recast"},
	{"id": &"killrun", "name": "잡고 달리기", "group": "유", "build": "기동", "weight": 8.0, "glyph": "잡",
		"mods": [[&"fx_killrun", 0.09, 0.13, 0.18]], "lines": ["처치하면 2초 동안 이동 속도 +{0}%"], "perk": &"killrun"},
	{"id": &"slow", "name": "발목 잡기", "group": "유", "build": "기동", "weight": 8.0, "glyph": "발",
		"mods": [[&"fx_slow", 0.14, 0.20, 0.28]], "lines": ["때린 적이 2초 동안 {0}% 느려진다"], "perk": &"slow"},
	{"id": &"escape", "name": "급히 피하기", "group": "유", "build": "기동", "weight": 8.0, "glyph": "급",
		"mods": [[&"fx_escape", 0.15, 0.22, 0.32]], "lines": ["빨간 자리 안에서는 이동 속도 +{0}%"], "perk": &"escape"},
	{"id": &"prompt", "name": "스킬 바로 쓰기", "group": "유", "build": "스킬", "weight": 8.0, "glyph": "바", "needs": "skill",
		"mods": [[&"fx_prompt", 1.3, 1.8, 2.3]], "units": ["n"], "lines": ["스킬이 준비되고 1초 안에 쓰면 쿨타임 -{0}초"], "perk": &"prompt"},
	{"id": &"steady", "name": "덜 밀리기", "group": "유", "build": "생존", "weight": 7.0, "glyph": "덜",
		"mods": [[&"fx_steady", 0.40, 0.60, 0.80]], "lines": ["맞았을 때 밀리고 멈추는 정도 -{0}%"], "perk": &"steady"},
	# --- playthings: one sees them on the floor (PerksToys) ---
	{"id": &"slip", "name": "바나나 껍질", "group": "유", "build": "기동", "weight": 12.0, "glyph": "바",
		"mods": [[&"fx_slip", 0.16667, 0.20, 0.25]], "units": ["every"], "lines": ["달리면 {0}초마다 껍질을 흘린다. 밟은 적은 옆 적까지 넘어뜨린다"], "perk": &"slip"},
	{"id": &"splash", "name": "물풍선", "group": "공", "build": "스킬", "weight": 12.0, "glyph": "물", "needs": "skill",
		"mods": [[&"fx_splash", 0.90, 1.30, 1.90]], "lines": ["스킬을 쓰면 물풍선도 던진다. 피해 {0}%, 젖은 적은 2초 느려진다"], "perk": &"splash"},
	{"id": &"snow", "name": "눈덩이", "group": "공", "build": "기동", "weight": 12.0, "glyph": "눈",
		"mods": [[&"fx_snow", 0.60, 0.80, 1.15]], "lines": ["달리면 눈덩이가 커지고, 멈추면 굴러가 피해 {0}%"], "perk": &"snow"},
	{"id": &"coins", "name": "동전 줍기", "group": "공", "build": "치명", "weight": 12.0, "glyph": "동",
		"mods": [[&"fx_coins", 0.10, 0.125, 0.166667]], "units": ["every"], "lines": ["쓰러진 적의 동전을 {0}개 주우면 다음 평타는 피해 2배 치명타"], "perk": &"coins"},
	{"id": &"rps", "name": "가위바위보", "group": "유", "build": "", "weight": 9.0, "glyph": "가",
		"mods": [[&"fx_rps", 0.09, 0.13, 0.19]], "lines": ["스테이지마다 가위는 공격 속도, 바위는 방어, 보는 스킬 충전 +{0}%"], "perk": &"rps"},
	{"id": &"scare", "name": "허수아비", "group": "방", "build": "스킬", "weight": 12.0, "glyph": "허", "needs": "skill",
		"mods": [[&"fx_scare", 1.6, 2.0, 2.5]], "units": ["n"], "lines": ["스킬을 쓴 자리에 {0}초 동안 허수아비가 서서 적을 속인다"], "perk": &"scare"},
	{"id": &"plane", "name": "종이비행기", "group": "공", "build": "특성", "weight": 12.0, "glyph": "종",
		"mods": [[&"fx_plane", 0.142857, 0.166667, 0.20]], "units": ["every"], "lines": ["{0}초마다 종이비행기가 가장 먼 적에게 피해 200%"], "perk": &"plane"},
	{"id": &"close", "name": "아슬아슬", "group": "유", "build": "스킬", "weight": 12.0, "glyph": "아", "needs": "skill",
		"mods": [[&"fx_close", 0.70, 1.00, 1.40]], "units": ["n"], "lines": ["공격을 아슬아슬하게 피하면 스킬 쿨타임 -{0}초"], "perk": &"close"},
	{"id": &"balloon", "name": "풍선", "group": "방", "build": "생존", "weight": 12.0, "glyph": "풍",
		"mods": [[&"fx_balloon", 0.25, 0.35, 0.50]], "lines": ["스테이지마다 처음 맞을 때 풍선이 대신 터져 피해 -{0}%, 가까운 적은 밀려난다"], "perk": &"balloon"},
	{"id": &"spring", "name": "용수철 신발", "group": "유", "build": "기동", "weight": 12.0, "glyph": "용",
		"mods": [[&"fx_spring", 0.22, 0.32, 0.45]], "lines": ["벽으로 달려가면 튕겨 난다. 내려선 뒤 1초까지 이동 속도 +{0}%, 받는 피해도 그만큼 감소"], "perk": &"spring"},
	{"id": &"star", "name": "별 줍기", "group": "공", "build": "", "weight": 12.0, "glyph": "별",
		"mods": [[&"fx_star", 0.07, 0.10, 0.15]], "lines": ["스테이지마다 별이 하나 떨어진다. 8초 안에 주우면 스테이지 끝까지 피해 +{0}%"], "perk": &"star"},
	{"id": &"flick", "name": "딱밤", "group": "방", "build": "생존", "weight": 12.0, "glyph": "딱",
		"mods": [[&"fx_flick", 2.0, 2.5, 3.0], [&"fx_flick_dmg", 2.5, 3.5, 5.0]], "units": ["n", ""],
		"lines": ["스테이지가 시작되면 가장 가까운 적에게 딱밤! {0}초 동안 어질어질, 피해 {1}%"], "perk": &"flick"},
	{"id": &"pebble", "name": "돌멩이 줍기", "group": "공", "build": "평타", "weight": 12.0, "glyph": "돌",
		"mods": [[&"fx_pebble", 0.40, 0.55, 0.80]], "lines": ["평타와 함께 돌멩이를 던져 두 번 맞힌다. 피해 {0}%씩. 주우면 바로 또 던진다"], "perk": &"pebble"},
	{"id": &"giftbox", "name": "깜짝 상자", "group": "유", "build": "", "weight": 12.0, "glyph": "깜",
		"mods": [[&"fx_giftbox", 0.16, 0.24, 0.34]], "lines": ["스테이지마다 깜짝 상자! 10초 동안 이동 속도, 공격 속도, 피해, 방어 중 하나 +{0}%"], "perk": &"giftbox"},
	{"id": &"ouch", "name": "엄살", "group": "방", "build": "생존", "weight": 12.0, "glyph": "엄",
		"mods": [[&"fx_ouch", 1.0, 1.4, 1.8]], "units": ["n"], "lines": ["맞으면 엄살을 부린다. 가까운 적이 {0}초 동안 멍하니 쳐다본다 (5초마다)"], "perk": &"ouch"},
	{"id": &"three", "name": "하나 둘 셋", "group": "공", "build": "스킬", "weight": 6.0, "glyph": "셋", "needs": "skill",
		"mods": [[&"fx_three", 0.42, 0.60, 0.90]], "lines": ["세 번째 스킬마다 피해 +{0}%"], "perk": &"three"},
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
const REVENGE_TIME := 4.0
const MARK_TIME := 3.0
const LONG_STEP := 5.0              # seconds of the round per step
const LONG_MAX := 5
const EXTRA_DELAY := 0.07
const HEAVY_FROM := 0.10            # share of max health (after armour) that makes it a big attack
const RECAST_MAX := 5               # enemies per cast that count
const KILLRUN_TIME := 2.0
const SLOW_TIME := 2.0
const LONE_R := 130.0               # nobody else within this many px of it (bodies' centres)
const WALL_R := 90.0                # px from an edge of the floor to the enemy's edge
const TAP_TIME := 3.0
const FOLLOW_TIME := 5.0
const DODGE_TIME := 3.0
const HALT_RUN := 1.0               # seconds of running before the stop
const HALT_TIME := 2.0
const CROWD_N := 3                  # enemies ...
const CROWD_R := 120.0              # ... this close: px from the hero to their edge (as 주먹세례)
const BRACE_TIME := 3.0
const RARE_TIME := 10.0
const PROMPT_TIME := 1.0
const PROC_SHARE := 0.04            # share of his damage that must come from procs for a "proc" card
const TIMEOUT_AT := 0.30             # share of his health: a blow that leaves him less than this
const HUSH_GAP := 4.0               # s from one to the next, however fast his skills come back
const CUE_GAP := 0.6                # seconds between two cues, whichever rules they belong to
const M_MARK := &"perk_mark"        # enemy meta: marked by the trait until this world time
const M_TAP := &"perk_tap"          # ... struck by a basic attack: a skill hits it harder until this world time
const M_FRESH := &"perk_fresh"      # ... the trait has struck it once


## May this card be dealt to this hero now?
static func allowed(c: Dictionary, p: Player) -> bool:
	match String(c.get("needs", "")):
		"skill":
			return p.job != null and p.job.skill_label != ""
		"proc":
			var st := Growth.attach(p)
			return st.total <= 0.0 or st.proc >= st.total * PROC_SHARE
		"far":
			return G.dir == null or G.dir.stage >= Formations.first_far(Land.cur)
	return true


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
		&"leech_big": _leech_big(p)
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
		&"shots": _shots(p)
		&"heavy": _heavy(p)
		&"cover": _cover(p)
		&"push": _push(p)
		&"recast": _recast(p)
		&"killrun": _killrun(p)
		&"slow": _slow(p)
		&"steady": _steady(p)
		&"lone": _lone(p)
		&"ranged": _ranged(p)
		&"wall": _wall(p)
		&"combo": _combo(p)
		&"follow": _follow(p)
		&"fresh": _fresh(p)
		&"dodge": _dodge(p)
		&"halt": _halt(p)
		&"hold": _hold(p)
		&"crowd": _crowd(p)
		&"brace": _brace(p)
		&"rare": _rare(p)
		&"mercy": _mercy(p)
		&"timeout": _timeout(p)
		&"hush": _hush(p)
		&"escape": _escape(p)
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


static func _leech_big(p: Player) -> void:
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if h.is_direct() and e.big():
			p.leech(h.amount * p.stats.get_stat(&"fx_leech_big")), OWNER)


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


## Whoever attacks from a distance ("ranged" in his row of EnemyDB), near or far.
static func _ranged(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if EnemyDB.DATA[e.kind].get("ranged", false):
			_boost(h, p.stats.get_stat(&"fx_ranged"), &"stat:ranged"), OWNER)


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


static func _combo(p: Player) -> void:
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if h.src == &"basic" and not e.dead:
			e.set_meta(M_TAP, G.t + TAP_TIME), OWNER)
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if (h.src == &"skill" or h.src == &"sub") and G.t < float(e.get_meta(M_TAP, -1.0)):
			_boost(h, p.stats.get_stat(&"fx_combo"), &"stat:combo"), OWNER)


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


static func _fresh(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
		if _from_trait(h) and not e.has_meta(M_FRESH):
			e.set_meta(M_FRESH, true)
			_boost_trait(h, p.stats.get_stat(&"fx_fresh"), &"stat:fresh"), OWNER)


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

## What is left of last round's shield is replaced, not added to. One step late on purpose: a prism that
## raises its own shield at the round start does it first, and this one goes on top.
static func _shell(p: Player) -> void:
	var mine := [0.0]
	p.keep_vars(&"perk_shell", mine, [0])
	p.on(&"stage_start", func(_stage: int) -> void:
		p.world.defer(0.0, func() -> void:
			if p.dead:
				return
			var n := p.max_hp * p.stats.get_stat(&"fx_shell")
			# (the prism only filled up to its own mark, last round's rest of this card included: that rest goes, the mark stays)
			p.shield = maxf(p.shield - float(mine[0]), 0.0) + n
			mine[0] = n), OWNER)
	p.on(&"hurt", func(_h: Hit) -> void: mine[0] = minf(float(mine[0]), p.shield), OWNER)


static func _shots(p: Player) -> void:
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if from_afar(p, h):
			h.amount *= 1.0 - p.stats.get_stat(&"fx_shots"), OWNER)


## Did this blow come from one of the enemies that attack from a distance ("ranged" in their row of EnemyDB)?
## What was thrown brings its own direction (Projectile.tick). The others are warnings going off at this very step.
static func from_afar(p: Player, h: Hit) -> bool:
	if h.dir != Vector2.ZERO:
		return true
	for t: Telegraph in p.world.telegraphs:
		if not t.fired or t.after_t > 0.0 or not t.contains(p.position, Cfg.PLAYER_RADIUS):
			continue
		if t.by != &"" and EnemyDB.DATA[t.by].get("ranged", false):
			return true
	return false


static func _heavy(p: Player) -> void:
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if h.amount > p.max_hp * HEAVY_FROM:
			h.amount *= 1.0 - p.stats.get_stat(&"fx_heavy"), OWNER)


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
	p.on(&"hurt", func(_h: Hit) -> void:
		if spent[0] or p.hp <= 0.0 or p.hp >= p.max_hp * TIMEOUT_AT:
			return
		spent[0] = true
		Untouchable.give(p, p.stats.get_stat(&"fx_timeout"))
		G.fx.text(p.position + Vector2(0.0, -138.0), "타임!", Pal.DARK, 30, 0.7), OWNER)


static func _hush(p: Player) -> void:
	var next := [0.0]
	p.keep_vars(&"perk_hush", next, [], [0])
	Untouchable.wear(p)
	p.on(&"skill", func(_kind: StringName) -> void:
		if G.t < float(next[0]):
			return
		next[0] = G.t + HUSH_GAP
		Untouchable.give(p, p.stats.get_stat(&"fx_hush")), OWNER)


static func _hold(p: Player) -> void:
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if p.cd_skill.ready():
			h.amount *= 1.0 - p.stats.get_stat(&"fx_hold"), OWNER)


static func _crowd(p: Player) -> void:
	p.on(&"pre_hurt", func(h: Hit) -> void:
		var n := 0
		for e: Enemy in p.world.enemies:
			if not e.dead and gap(p, e) <= CROWD_R:
				n += 1
		if n >= CROWD_N:
			h.amount *= 1.0 - p.stats.get_stat(&"fx_crowd"), OWNER)


static func _brace(p: Player) -> void:
	var until := [-1.0]
	p.keep_vars(&"perk_brace", until, [], [0])
	p.on(&"hurt", func(_h: Hit) -> void: until[0] = G.t + BRACE_TIME, OWNER)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if G.t < float(until[0]):
			h.amount *= 1.0 - p.stats.get_stat(&"fx_brace"), OWNER)


## Ready when the card is taken. The ring shows once that the next blow is the soft one.
static func _rare(p: Player) -> void:
	var st := [-RARE_TIME, true]                   # last blow at, ring shown
	p.keep_vars(&"perk_rare", st, [1], [0])
	p.on(&"hurt", func(_h: Hit) -> void:
		st[0] = G.t
		st[1] = false, OWNER)
	p.on(&"pre_hurt", func(h: Hit) -> void:
		if G.t - float(st[0]) >= RARE_TIME:
			h.amount *= 1.0 - p.stats.get_stat(&"fx_rare"), OWNER)
	p.on(&"update", func(_dt: float) -> void:
		if not st[1] and G.t - float(st[0]) >= RARE_TIME and p.world.alive_count() > 0:
			st[1] = true
			_cue(p), OWNER)


static func _push(p: Player) -> void:
	p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
		if h.src == &"basic":
			var k := h.knock
			if k < 0.0:
				# the blow left it to the table: a job whose hand pushes LESS keeps that share (Enemy.apply_hit
				# only lengthens a distance that is written down, so it has to be in it already)
				k = float(Feel.row(h.feel).knock)
				var touch := Touch.of(h)
				if not touch.is_empty():
					k *= minf(1.0, float(touch.knock))
			h.knock = k * (1.0 + p.stats.get_stat(&"fx_push")), OWNER)


## Both halves of a blow: the stun and the slide (its length goes with the square of the push).
static func _steady(p: Player) -> void:
	p.on(&"hurt", func(_h: Hit) -> void:
		var keep := 1.0 - p.stats.get_stat(&"fx_steady")
		p.stun_t *= keep
		p.push *= sqrt(keep), OWNER)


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
	p.on(&"takedown", func(_e: Enemy) -> void:
		p.stats.add(&"perk_killrun", &"move", p.stats.get_stat(&"fx_killrun"), "buff", G.t + KILLRUN_TIME), OWNER)


static func _slow(p: Player) -> void:
	p.on(&"hit", func(h: Hit, e: Enemy) -> void:
		if h.is_direct() and not e.dead:
			e.add_slow(1.0 - p.stats.get_stat(&"fx_slow"), SLOW_TIME), OWNER)


## A buff on the stat sheet, touched only when he steps in, steps out, or takes another copy.
static func _escape(p: Player) -> void:
	var cur := [0.0]
	var reds: Array[Telegraph] = []
	p.on(&"update", func(_dt: float) -> void:
		_reds(p, reds)
		var want := 0.0 if reds.is_empty() else p.stats.get_stat(&"fx_escape")
		if want == cur[0]:
			return
		cur[0] = want
		if want > 0.0:
			p.stats.add(&"perk_escape", &"move", want, "buff")
		else:
			p.stats.remove(&"perk_escape"), OWNER)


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
