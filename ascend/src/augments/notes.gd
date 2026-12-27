class_name CardNotes
## The detailed texts of the ordinary cards (Deck.STAT_CARDS, Perks.CARDS): what stands under "자세히" when a card is
## opened in full, in a hand, among what he owns and in the codex. (Prisms and the cards of the jobs carry theirs as
## "detail" in their own rows.)
##
## A card's own line stays short; everything it leaves out stands here: what counts and what does not, for how long, how
## near, how often at most. A LIMIT THE CODE HAS MUST STAND IN A TEXT: a player who runs into an unwritten one takes it
## for a bug. Two kinds of numbers are not typed here but filled in, so that they cannot go stale:
##   {ls_sec} {ls_round}   the life-steal budget (Player.LS_SEC, LS_ROUND)
##   most()                what many copies of a card come to at most (Stats.cap_of), written by the page itself

const TEXT := {
}

## The caps of the plain stats are caps of the hero's final value, whatever it is made of.
const MOST := {
	&"aspd": "공격 속도는 모두 합쳐 ×%s까지", &"move": "이동 속도는 모두 합쳐 %s까지", &"def": "받는 피해는 모두 합쳐 %s%%까지 줄어든다",
	&"crit": "치명타 확률은 모두 합쳐 %s%%까지", &"crit_dmg": "치명타 피해는 모두 합쳐 ×%s까지", &"area": "공격 범위는 모두 합쳐 ×%s까지",
	&"haste": "스킬 가속은 모두 합쳐 %s%%까지", &"lifesteal": "흡혈은 모두 합쳐 %s%%까지", &"kill_cdr": "모두 합쳐 처치마다 %s초까지",
	&"skill_dmg": "스킬 피해는 모두 합쳐 ×%s까지", &"proc_dmg": "특성·프리즘 피해는 모두 합쳐 ×%s까지", &"big_dmg": "정예·보스에게 주는 피해는 모두 합쳐 ×%s까지",
	&"kill_heal": "모두 합쳐 100명마다 %s%%까지",
}
const PLAIN: Array[StringName] = [&"aspd", &"move", &"crit_dmg", &"area", &"kill_cdr", &"skill_dmg", &"proc_dmg", &"big_dmg"]


## The detailed text of card `id` ("" when its own line says it all).
static func of(id: StringName) -> String:
	return fill(String(TEXT.get(id, "")))


static func fill(s: String) -> String:
	return s.replace("{ls_sec}", num(Player.LS_SEC * 100.0)).replace("{ls_round}", num(Player.LS_ROUND * 100.0))


## What any number of copies come to at most, as lines ([] = there is no such cap).
static func most(c: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var mods: Array = c.get("mods", [])
	var units: Array = c.get("units", [])
	var line := ""
	for k in mods.size():
		var stat: StringName = mods[k][0]
		var cap := Stats.cap_of(stat)
		if cap == INF:
			continue
		if not Stats.is_fx(stat):
			var v := cap if stat in PLAIN else cap * (10000.0 if stat == &"kill_heal" else 100.0)
			out.append(String(MOST.get(stat, "모두 합쳐 %s까지")) % num(v))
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
