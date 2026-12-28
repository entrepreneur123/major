class_name CardNotes
## The detailed texts of the ordinary cards (Deck.STAT_CARDS, Perks.CARDS): what stands under "자세히" when a card is
## opened in full, in a hand, among what he owns and in the codex. (Prisms and the cards of the jobs carry theirs as
## "detail" in their own rows.)
##
## A card's own line stays short; everything it leaves out stands here: what counts and what does not, for how long, how
## near. WHERE A CARD ENDS (how much, how many, how often at most, on whom not) stands apart from it, in CardLimits. Two kinds of numbers are not typed here but filled in, so that they cannot go stale:
##   {ls_sec} {ls_round}   the life-steal budget (Player.LS_SEC, LS_ROUND)
##   caps() most()         what many copies of a card come to at most (Stats.cap_of), written by the page itself

const TEXT := {
	&"atk": "평타, 스킬, 유산 스킬, 특성, 프리즘 피해가 모두 함께 오른다. 여러 장이면 서로 곱해진다.",
	&"aspd": "평타를 휘두르는 속도가 빨라진다. 여러 장이면 서로 곱해진다.",
	&"crit": "치명타는 원래 1.5배 피해다(직업에 따라 1.6배). 치명타 피해 +10%면 여기에 0.1배가 더해진다. 특성·프리즘 피해에도 대부분 치명타가 난다.",
	&"skill": "스킬과 유산 스킬이 직접 맞힌 피해가 오른다. 나중에 들어가는 피해는 특성 피해로 친다. 쿨타임은 그대로다. 여러 장이면 서로 곱해진다.",
	&"proc": "소환물, 화상, 독, 유산으로 얻은 특성, 물풍선이나 눈덩이 같은 증강, 달리며 베기의 피해도 오른다. 여러 장이면 서로 곱해진다.",
	&"hunt": "평타와 스킬은 물론 특성·프리즘 피해도 오른다. 머리에 왕관이 있는 적이 정예, 화면 위에 체력이 나오는 적이 보스다. 여러 장이면 서로 곱해진다.",
	&"wave": "평타가 더 멀리 닿고, 자동 평타도 그만큼 먼 적부터 시작된다. 스킬, 유산 스킬, 특성, 프리즘의 범위도 대부분 함께 커진다. 여러 장이면 서로 곱해진다.",
	&"hp": "최대 체력의 몇 %로 정해지는 회복, 보호막, 흡혈의 한도도 함께 커진다. 여러 장이면 서로 곱해진다.",
	&"def": "바닥의 웅덩이까지 적에게 받는 모든 피해가 줄고, 보호막도 덜 깎인다. 여러 장이면 남은 피해에서 다시 줄인다. 버티기처럼 조건이 붙은 카드는 그 뒤에 또 따로 줄인다.",
	&"ls": "한 명을 쓰러뜨릴 때마다 조금씩 나누어 회복한다. 흡혈의 한도와는 따로 센다. 특성이나 프리즘으로 쓰러뜨려도 된다. 보스는 체력을 8% 깎을 때마다 1명으로 친다.",
	&"move": "걷는 속도가 오른다. 평타를 하면서 움직일 때도 함께 빨라진다. 여러 장이면 서로 곱해진다.",
	&"chain": "스킬과 유산 스킬의 쿨타임이 함께 줄어든다. 특성이나 프리즘으로 쓰러뜨려도 된다. 보스는 체력을 8% 깎을 때마다 처치 1번으로 친다.",
	&"leech": "평타, 스킬, 유산 스킬, '두 번 치기', '스킬 한 번 더', 달리며 베기의 피해를 센다. 한도는 최대 체력으로 따지고, 스테이지마다 새로 센다.",
	&"leech_skill": "스킬과 유산 스킬이 직접 맞힌 피해를 센다. '스킬 한 번 더'의 피해도 센다. 한도는 최대 체력으로 따지고, 스테이지마다 새로 센다.",
	&"leech_low": "때리는 순간의 체력으로 따진다. 평타, 스킬, 유산 스킬, '두 번 치기', '스킬 한 번 더', 달리며 베기의 피해를 센다. 한도는 최대 체력으로 따지고, 스테이지마다 새로 센다.",
	&"leech_big": "평타, 스킬, 유산 스킬, '두 번 치기', '스킬 한 번 더', 달리며 베기의 피해를 센다. 한도는 최대 체력으로 따지고, 스테이지마다 새로 센다.",
	&"near": "피해가 들어가는 순간, 적의 몸까지 화면 폭의 1/10 안이면 된다. 특성·프리즘 피해에도 붙는다.",
	&"far": "피해가 들어가는 순간, 적의 몸까지의 거리가 자동 평타가 시작되는 거리의 70%보다 멀면 된다. 그 거리는 직업마다 다르다. 특성·프리즘 피해에도 붙는다.",
	&"run": "피해가 들어가는 순간에 걷고 있어야 한다. 특성·프리즘 피해에도 붙는다.",
	&"still": "멈추면 바로 켜진다. 평타로 나아가거나 맞아서 밀리는 것은 움직임으로 치지 않는다.",
	&"stand": "맞는 순간에 멈춰 서 있으면 된다. 모든 공격과 바닥의 웅덩이 피해에 통한다. 제자리에 서서 쓰는 스킬 동안도 된다. 평타로 나아가거나 맞아서 밀리는 것은 움직임으로 치지 않는다.",
	&"opener": "평타, 스킬, 유산 스킬, 달리며 베기에 붙는다. 정예와 보스도 되고, 체력이 다시 가득 차면 또 붙는다.",
	&"weak": "원래 치명타 확률에 그대로 더해지고, 치명타 확률의 한도를 넘어서도 더해진다. 맞기 직전의 체력으로 따진다. 정예와 보스도 된다.",
	&"bunch": "맞는 적까지 합쳐 셋이다. 그 적을 중심으로 화면 폭의 1/6쯤 안에 있는 적을 센다. 특성·프리즘 피해에도 붙는다.",
	&"last": "다음 무리가 남아 있어도 지금 셋 이하면 켜진다. 마지막 무리에서 가장 오래 간다. 보스가 혼자 있을 때도 된다. 특성·프리즘 피해에도 붙는다.",
	&"windup": "그 적의 빨간 자리가 바닥에 보이는 동안에 붙는다. 정예와 보스도 된다. 특성·프리즘 피해에도 붙는다.",
	&"lone": "그 적을 중심으로 화면 폭의 1/5쯤 안에 다른 적이 없어야 한다. 마지막 하나 남은 적과 혼자 있는 보스도 된다. 특성·프리즘 피해에도 붙는다.",
	&"ranged": "도감에 원거리로 나오는 적이다. 적의 종류로 따지므로 바로 앞에 있어도 된다. 그 종류면 정예와 보스도 된다. 특성·프리즘 피해에도 붙는다.",
	&"wall": "위, 아래, 양옆 네 벽 모두 된다. 피해가 들어가는 순간, 벽에서 적의 몸까지 화면 폭의 1/7쯤 안이면 된다. 특성·프리즘 피해에도 붙는다.",
	&"mark": "특성뿐 아니라 프리즘, 소환물, 화상, 독에 맞은 적도 된다. 오르는 것은 평타, 스킬, 유산 스킬, 달리며 베기의 피해다.",
	&"rest": "평타를 1초 동안 휘두르지 않으면 준비된다. 그사이 스킬을 써도 된다. 그 한 번에 맞은 적 모두에게 붙는다.",
	&"fifth": "휘두른 횟수로 센다. 빗나가도 세고, 스테이지가 바뀌어도 이어진다. 그 한 번에 맞은 적 모두에게 붙는다.",
	&"streak": "평타, 스킬, 유산 스킬로 적을 맞힐 때마다 한 명에 1번씩 센다. 스테이지가 바뀌어도 이어진다. 켜지면 특성·프리즘 피해에도 붙는다.",
	&"after": "스킬 동작이 끝난 순간부터 센다. 유산 스킬도 된다. 그동안 맞은 평타 모두에 붙는다.",
	&"long": "싸움이 시작된 때부터 센다. 다 오르면 스테이지 끝까지 간다. 특성·프리즘 피해에도 붙는다.",
	&"extra": "평타, 스킬, 유산 스킬, 달리며 베기의 치명타에 맞은 적마다 0.07초 뒤에 나온다.",
	&"combo": "적마다 따로 3초를 센다. 유산 스킬에도 붙는다. 여러 번 때리는 스킬은 그 3초 안의 타격마다 붙는다.",
	&"follow": "쓴 순간부터 센다. 유산 스킬도 된다. 소환물, 화상, 독의 피해와 달리며 베기에도 붙는다.",
	&"fresh": "달리며 베기도 센다. '두 번 치기'처럼 안 붙는 피해는 그 한 번을 쓰지 않는다.",
	&"dodge": "다른 빨간 자리로 옮겨 가도 센다. 특성·프리즘 피해에도 붙는다.",
	&"halt": "방향을 바꾸며 달려도 이어서 센다. 2초 안에 다시 달려도 남은 시간은 이어진다. 특성·프리즘 피해에도 붙는다.",
	&"revenge": "보호막에 막힌 공격이나 웅덩이도 맞은 것으로 친다. 특성·프리즘 피해에도 붙는다.",
	&"shell": "최대 체력으로 계산한다. 시간이 지나도 줄지 않는다. 프리즘 보호막이 있으면 그 위에 더해진다.",
	&"shots": "곧게 날아온 것에 맞으면 누가 던졌든 줄어든다. 빨간 자리를 만든 적이 가까이 있어도 된다.",
	&"heavy": "보호막이 막는 몫도 합쳐서 센다.",
	&"cover": "쓴 순간부터 센다. 유산 스킬도 된다.",
	&"hold": "유산 스킬을 써도 꺼지지 않는다.",
	&"crowd": "적의 몸까지 화면 폭의 1/5 안이면 가까운 적이다. 맞는 순간의 수로 정한다.",
	&"mercy": "원래는 한 대 맞고 나서 0.6초 동안 무적이다. 그 시간 뒤에 이어 붙는다. 무적인 동안에는 몸에 금빛 테두리가 둘러진다.",
	&"timeout": "그 공격에 맞고도 버텨야 한다. 체력이 이미 30% 아래로 시작한 스테이지에서는 처음 맞을 때 켜진다. 스테이지마다 다시 준비된다.",
	&"hush": "쓰는 순간부터 센다. 유산 스킬도 된다. 무적인 동안에는 몸에 금빛 테두리가 둘러진다.",
	&"brace": "보호막에 막힌 공격이나 웅덩이도 맞은 것으로 친다.",
	&"rare": "얻은 뒤 첫 공격에는 바로 붙는다. 세던 시간은 스테이지가 바뀌어도 이어진다.",
	&"push": "공격을 준비하는 정예는 언제나 밀리지 않고, 다른 적도 12스테이지 전부터 그럴 때가 많다.",
	&"recast": "유산 스킬로 맞혀도 된다. 스킬과 유산 스킬의 쿨타임이 함께 줄어든다.",
	&"killrun": "특성·프리즘으로 쓰러뜨려도 된다. 보스는 체력이 8% 깎일 때마다 처치 1번으로 친다.",
	&"slow": "평타, 스킬, 유산 스킬, 달리며 베기로 맞혀야 한다. 정예와 보스에게도 똑같다. 다시 때리면 2초를 새로 센다.",
	&"escape": "발이 살짝 걸쳐도 된다. 자리가 터지거나 사라져도 끝난다.",
	&"prompt": "방금 쓴 스킬의 쿨타임만 줄어든다. 스킬과 유산 스킬을 따로 센다.",
	&"steady": "맞으면 0.2초, 최대 체력의 20% 이상 피해면 0.3초 멈춘다. 이 시간과 밀리는 거리가 함께 줄어든다.",
	&"slip": "달린 시간만 세고, 멈춰도 이어서 센다. 밟으면 1초 넘어져 공격이 끊기지만, 불붙은 조마조마는 그래도 터진다. 피해는 없다. 정예와 보스는 부딪혀도 그대로다. 껍질은 다음 스테이지에도 남는다.",
	&"splash": "유산 스킬도 된다. 가장 몰린 적에게 던져 화면 폭의 1/7쯤(범위에 비례) 안을 모두 맞힌다. 젖은 적은 35% 느려진다. 특성·프리즘 피해로 친다.",
	&"snow": "덜 크면 피해도 적다. 달리던 쪽 적에게(없으면 다른 쪽) 화면 폭의 3/4쯤 굴러간다. 0.9초 넘게 달리다 뒤돌아도 굴러간다. 특성·프리즘 피해로 친다.",
	&"coins": "어떤 피해로 쓰러뜨려도 되고, 가까이 가면 끌려온다. 빗나간 평타에는 안 쓰이고, 한 번에 맞은 적 모두에게 붙는다. 2배에 치명타 피해가 또 곱해진다. 모은 수는 다음 스테이지로 이어진다.",
	&"rps": "셋이 나올 확률은 같다. 바위는 받는 피해를 줄인다. 보가 나오면 그 스테이지에 새로 쓴 스킬과 유산 스킬의 쿨타임이 짧아진다.",
	&"scare": "유산 스킬도 된다. 화면 폭의 절반 안의 적이 속는다. 곧게 날아와 허수아비에 닿은 탄은 사라진다. 맞아도 부서지지 않는다.",
	&"plane": "화면 안의 적만 노린다. 기다리다 적이 나타나면 0.5초 뒤에 던진다. 특성·프리즘 피해로 친다.",
	&"close": "공격 범위가 터지기 전 0.2초 사이에 빠져나오거나, 탄이 몸을 스쳐 지나가면 된다. 유산 스킬의 쿨타임도 줄어든다.",
	&"balloon": "화면 폭의 1/5쯤 안의 적을 밀어내고 0.4초 기절시킨다. 버티는 적도 밀린다. 불붙은 조마조마는 그래도 터진다.",
	&"spring": "위아래와 양옆 끝이 모두 벽이다. 화면 폭의 1/3쯤 날고, 튕기는 순간부터 받는 피해가 줄지만 맞기는 한다. 떨어져도 남은 시간은 이어진다.",
	&"star": "스테이지 시작 3초 뒤, 화면 폭의 1/3에서 절반쯤 떨어진 곳에 온다. 8초는 땅에 닿은 때부터 세고, 2초 남으면 깜빡인다. 가까이 가면 끌려온다. 모든 피해에 붙는다.",
	&"flick": "나와 가장 가까운 적을 친다. 부딪힌 적은 1초 넘어진다. 정예, 보스, 떠 있는 적은 부딪혀도 그대로다. 치기 전에 쓰러지면 다음 적을 친다. 특성·프리즘 피해로 친다.",
	&"pebble": "빗나간 평타에도 던진다. 첫 적에서 화면 폭의 1/3쯤 안의 다른 적에게 튀고, 없으면 같은 적을 또 친다. 그 뒤 내 쪽에 떨어지고, 가까이 가면 줍는다. 특성·프리즘 피해로 친다.",
	&"giftbox": "상자는 바로 옆에 떨어진다. 다가가면 열리고, 안 가도 4초 뒤 열린다. 넷이 나올 확률은 같다. 10초는 열린 때부터 센다. 피해는 모든 피해에 붙고, 방어는 받는 피해를 줄인다.",
	&"ouch": "화면 폭의 1/3쯤 안의 적이 하던 공격을 멈춘다. 때려도 풀리지 않고, 정예도 똑같다. 웅덩이나 보호막이 막은 공격에도 엄살을 부린다.",
	&"three": "스킬과 유산 스킬을 합쳐 센다. 빗나가거나 끊겨도 센다. 세 번째 스킬의 모든 타격에 붙는다. 세던 수는 다음 스테이지로 이어진다.",
}

## The caps of the plain stats are caps of the hero's final value, whatever it is made of.
const MOST := {
	&"aspd": "공격 속도는 모두 합쳐 ×%s까지", &"move": "이동 속도는 모두 합쳐 %s까지", &"def": "방어로는 모두 합쳐 %s%%까지 줄어든다",
	&"crit": "치명타 확률은 모두 합쳐 %s%%까지", &"crit_dmg": "치명타 피해는 모두 합쳐 ×%s까지", &"area": "공격 범위는 모두 합쳐 ×%s까지",
	&"haste": "스킬 가속은 모두 합쳐 %s%%까지", &"lifesteal": "흡혈량은 모두 합쳐 준 피해의 %s%%까지", &"kill_cdr": "모두 합쳐 처치마다 %s초까지",
	&"skill_dmg": "스킬 피해는 모두 합쳐 ×%s까지", &"proc_dmg": "특성·프리즘 피해는 모두 합쳐 ×%s까지", &"big_dmg": "정예·보스에게 주는 피해는 모두 합쳐 ×%s까지",
	&"kill_heal": "모두 합쳐 100명마다 %s%%까지",
}
const PLAIN: Array[StringName] = [&"aspd", &"move", &"crit_dmg", &"area", &"kill_cdr", &"skill_dmg", &"proc_dmg", &"big_dmg"]


## The detailed text of card `id` ("" when its own line says it all).
static func of(id: StringName) -> String:
	return fill(String(TEXT.get(id, "")))


static func fill(s: String) -> String:
	return s.replace("{ls_sec}", num(Player.LS_SEC * 100.0)).replace("{ls_round}", num(Player.LS_ROUND * 100.0))


## The caps of the plain stats a card raises, as lines: they stand among its limits ([] = none is capped).
static func caps(c: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Array in c.get("mods", []):
		var stat: StringName = m[0]
		var cap := Stats.cap_of(stat)
		if cap != INF and not Stats.is_fx(stat):
			var v := cap if stat in PLAIN else cap * (10000.0 if stat == &"kill_heal" else 100.0)
			out.append(String(MOST.get(stat, "모두 합쳐 %s까지")) % num(v))
	return out


## What any number of copies of a RULE card come to at most, as lines ([] = there is no such cap).
static func most(c: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var mods: Array = c.get("mods", [])
	var units: Array = c.get("units", [])
	var line := ""
	for k in mods.size():
		var stat: StringName = mods[k][0]
		var cap := Stats.cap_of(stat)
		if cap == INF or not Stats.is_fx(stat):
			continue
		# a rule's number: the card's own line with the cap in it
		var unit := String(units[k]) if k < units.size() else ""
		var said := num(1.0 / maxf(cap, 0.001) if unit == "every" else cap if unit == "n" else cap * 100.0)
		if line == "":
			for raw: Variant in c.get("lines", []):
				if String(raw).contains("{%d}" % k):
					line = String(raw)
		line = line.replace("{%d}" % k, said)
	if line != "":
		out.append(line)
	return out


## One decimal (two under 1), no zeros behind it.
static func num(v: float) -> String:
	return (("%.1f" if absf(v) >= 0.995 else "%.2f") % v).rstrip("0").rstrip(".") if absf(v - roundf(v)) > 0.0005 else "%d" % int(roundf(v))
