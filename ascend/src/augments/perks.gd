class_name Perks
## RULE CARDS: ordinary augments that say WHEN they help, next to the plain stats of Deck.STAT_CARDS.
## Weak on purpose (only a prism may change a run by itself): each is worth about one plain stat card of
## the same tier IF the player plays to it, less if not.
##
## A card of CARDS has the shape of a STAT_CARDS entry (id, name, group, build, weight, glyph, mods, lines)
## plus:
##   "mods"   [[&"fx_<name>", 일반, 희귀, 영웅], ...]. An "fx_" key is a free number of the stat sheet
##            (Stats: FX KEYS): it starts at 0 and adds up with every copy of the card, up to CAPS. A normal
##            stat may stand here too (흡혈).
##   "units"  one per mod: "" = a percentage (default), "n" = a plain number (seconds, hits, blades)
##   "perk"   the id of the rule in _start() that reads those keys ("" / missing = the stat sheet does it all)
##   "needs"  "skill" = only dealt while the hero has a skill button
##
## HOW A RULE IS WRITTEN. start(id, p) runs once per run, when the first copy is taken. It registers hooks
## with owner &"perk" and reads its strength from the sheet EVERY time (p.stats.get_stat(&"fx_…")): then a
## second copy, a resumed run and the caps need no code of their own. State lives in the closure (an Array)
## or in p.vars; the Director clears hooks and vars on every new run.
##   - Damage a hook spawns goes through world.defer(), is src &"proc", and no rule listens to &"proc" /
##     &"summon" / echo hits to deal damage.
##   - Nothing here gives health back except the life-steal cards.
##   - A rule that is ON shows it with one small quiet cue in the job's colour, never on every enemy.

const CAPS := {
	&"fx_opener": 0.80, &"fx_stand": 0.30, &"fx_revenge": 0.60,
}

const CARDS: Array[Dictionary] = [
	{"id": &"leech", "name": "흡혈", "group": "방", "build": "생존", "weight": 8.0, "glyph": "흡",
		"mods": [[&"lifesteal", 0.006, 0.009, 0.013]], "lines": ["준 피해의 {0}%만큼 체력 회복"]},
	{"id": &"opener", "name": "첫 타격", "group": "공", "build": "", "weight": 8.0, "glyph": "첫",
		"mods": [[&"fx_opener", 0.14, 0.20, 0.30]], "lines": ["체력이 가득 찬 적에게 피해 +{0}%"], "perk": &"opener"},
	{"id": &"stand", "name": "버티기", "group": "방", "build": "생존", "weight": 8.0, "glyph": "버",
		"mods": [[&"fx_stand", 0.08, 0.12, 0.17]], "lines": ["멈춰 서 있는 동안 받는 피해 -{0}%"], "perk": &"stand"},
	{"id": &"revenge", "name": "되갚기", "group": "공", "build": "생존", "weight": 8.0, "glyph": "갚",
		"mods": [[&"fx_revenge", 0.12, 0.18, 0.26]], "lines": ["맞은 뒤 4초 동안 피해 +{0}%"], "perk": &"revenge"},
]

const OWNER := &"perk"
const REVENGE_TIME := 4.0
const STAND_SPEED := 20.0           # px/s: slower than this counts as standing


## May this card be dealt to this hero now?
static func allowed(c: Dictionary, p: Player) -> bool:
	match String(c.get("needs", "")):
		"skill":
			return p.job != null and p.job.skill_label != ""
	return true


## Switch a rule on (once per run).
static func start(id: StringName, p: Player) -> void:
	var on: Dictionary = p.vars.get_or_add(&"perks", {})
	if on.has(id):
		return
	on[id] = true
	match id:
		&"opener":
			p.on(&"pre_hit", func(h: Hit, e: Enemy) -> void:
				if h.is_direct() and e.hp >= e.max_hp - 0.01:
					h.mult *= 1.0 + p.stats.get_stat(&"fx_opener"), OWNER)
		&"stand":
			p.on(&"pre_hurt", func(h: Hit) -> void:
				if p.vel.length_squared() < STAND_SPEED * STAND_SPEED:
					h.amount *= 1.0 - p.stats.get_stat(&"fx_stand"), OWNER)
		&"revenge":
			var until := [-1.0]
			p.on(&"hurt", func(_h: Hit) -> void: until[0] = G.t + REVENGE_TIME, OWNER)
			p.on(&"pre_hit", func(h: Hit, _e: Enemy) -> void:
				if G.t < until[0]:
					h.mult *= 1.0 + p.stats.get_stat(&"fx_revenge"), OWNER)
		_:
			push_error("Perks: no rule '%s'" % id)
