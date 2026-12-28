class_name StatSheet
## The hero on paper: EVERY number of his, and everything he has picked so far. One component, shown
## wherever the player decides something or stops to look: above the cards of an augment round (with
## the chosen card's effect previewed in the numbers), and on the pause page.
##
##     사슬꾼 [프리즘]                                   랜드 1 · 스테이지 7
##     체력     83 / 105    공격력        11.6    공격 속도    ×1.30
##     공격 범위   ×1.00    치명타 확률    23%     치명타 피해  ×1.75
##     …                                                  (17 numbers, three to a row)
##     획득 효과 6                                       눌러서 자세히
##     [pic] [pic] [pic×2] [pic] …        a tile per effect, in its grade's colour; ×N = taken N times
##                                        (a tap opens it in full: PickDetail). A form without room for
##                                        the tiles puts "획득 효과 6 ›" in the header instead.
##
## A number the chosen card would change is written as it WILL be, on a tint of the card's grade.
## Nothing here is measured or allocated while drawing: read() / preview() / place() prepare it.
##
##   var b := StatSheet.Block.new()
##   b.roomy()                                  a page with room (pause): two columns, larger type
##   b.read(G.player, G.dir.picks)              the hero as he is
##   b.preview(G.player, card)                  … and as he would be with `card` ({} = no preview)
##   b.height(form, rows)                       how tall a form would be (to choose one that fits)
##   var h := b.place(x, y, w, form, rows)      lay it out at (x, y), `w` wide → its height
##   b.draw(self)                               in _draw()
##   b.tap(pos) -> bool                         a touch: true = it turned the list's page (redraw)
##   b.at(pos) -> int                           … else the effect under it (index into b.items), -1 = none

const KEYS: Array[StringName] = [
	&"hp", &"atk", &"aspd", &"area", &"crit", &"crit_dmg", &"move", &"def", &"cd",
	&"skill_dmg", &"proc_dmg", &"big_dmg", &"haste", &"kill_heal", &"kill_cdr", &"lifesteal",
]
## The six a short screen shows (a number the chosen card changes takes a place among them).
const CORE: Array[StringName] = [&"hp", &"atk", &"aspd", &"crit", &"crit_dmg", &"area"]
const LABEL := {
	&"hp": "체력", &"atk": "공격력", &"aspd": "공격 속도", &"area": "공격 범위", &"crit": "치명타 확률",
	&"crit_dmg": "치명타 피해", &"move": "이동 속도", &"def": "피해 감소", &"cd": "스킬 쿨타임",
	&"skill_dmg": "스킬 피해", &"proc_dmg": "특성·프리즘", &"big_dmg": "정예·보스", &"haste": "스킬 가속",
	&"kill_heal": "처치 회복", &"kill_cdr": "처치 충전", &"lifesteal": "흡혈",
}
const PAD := 18.0              # panel edge → content
const HEAD := 40.0             # the header line (name, chip, round)
const TILE := 60.0             # an effect's tile
const TILE_GAP := 10.0
const NAME_H := 26.0           # NAMED form: the effect's name under its tile
const CELL_W := 122.0          # NAMED form: a tile's cell (its name under it, shrunk to fit)
const NAME_FS := 20
const LIST_HEAD := 34.0        # "획득 효과 N"

## Forms: how much of the sheet a place can afford.
enum { FULL, COMPACT }


## One thing the hero owns: a job, an awakening, an inherited trait, a prism, or a stat card (taken
## once or several times).
class Item:
	var key: String = ""
	var art: StringName = &""          # CardArt picture; &"" = a skill picture (`icon`)
	var icon: StringName = &""         # SkillIcons id (a job, an awakening)
	var name: String = ""
	var count: int = 1
	var rarity: int = 0
	var accent: Color = Pal.DARK
	var kind: String = ""              # the card's kind ("job" | "awaken" | "legacy" | "trait" | "prism" | "stat"), or "account"
	var recs: Array[Dictionary] = []   # the picks behind it, as the Director recorded them (a stat card: one per copy)
	var offer: bool = false            # a card of a hand, not taken yet (offered())
	var name_w: float = 0.0
	var name_fs: int = NAME_FS

	## Notes in `into` the books of drawings its picture lies in.
	func books(into: Dictionary) -> void:
		if art != &"":
			CardArt.books(art, into)
		elif icon != &"":
			SkillIcons.books(icon, into)


static func _pct(v: float) -> String:
	return "%d%%" % int(round(v * 100.0))


static func _bonus(v: float) -> String:
	return "+%d%%" % int(round((v - 1.0) * 100.0))


## The hero's numbers as the sheet writes them. `stats` / `job` / `hp` default to the hero's own; the
## preview passes what they would be.
static func snapshot(p: Player, stats: Stats = null, job: Job = null, hp: float = -1.0) -> Dictionary:
	if stats == null:
		stats = p.stats
	if job == null:
		job = p.job
	var mx := stats.get_stat(&"max_hp")
	if hp < 0.0:
		hp = p.hp
	var d := {}
	var top := int(round(mx))
	d[&"hp"] = "%d / %d" % [mini(int(ceil(clampf(hp, 0.0, mx))), top), top]
	d[&"atk"] = "%.1f" % stats.get_stat(&"atk")
	d[&"aspd"] = "×%.2f" % stats.get_stat(&"aspd")
	d[&"area"] = "×%.2f" % stats.get_stat(&"area")
	d[&"crit"] = _pct(stats.get_stat(&"crit"))
	d[&"crit_dmg"] = "×%.2f" % stats.get_stat(&"crit_dmg")
	d[&"move"] = str(int(round(stats.get_stat(&"move"))))
	d[&"def"] = _pct(stats.get_stat(&"def"))
	var base_cd := job.skill_cd if job != null and job.skill_label != "" else 0.0
	if base_cd > 0.0:
		d[&"cd"] = "%.1f초" % (base_cd * stats.get_stat(&"cd_mul") / (1.0 + stats.get_stat(&"haste")))
	else:
		d[&"cd"] = "–"
	d[&"skill_dmg"] = _bonus(stats.get_stat(&"skill_dmg"))
	d[&"proc_dmg"] = _bonus(stats.get_stat(&"proc_dmg"))
	d[&"big_dmg"] = _bonus(stats.get_stat(&"big_dmg"))
	d[&"haste"] = _pct(stats.get_stat(&"haste"))
	d[&"kill_heal"] = "%s%%" % _num(stats.get_stat(&"kill_heal") * 100.0)
	d[&"kill_cdr"] = "%s초" % _num(stats.get_stat(&"kill_cdr"))
	d[&"lifesteal"] = "%s%%" % _num(stats.get_stat(&"lifesteal") * 100.0)
	return d


## The numbers as they would be with `card` taken ({} when the card changes no number that can be
## known beforehand: a prism, an inherited trait). Nothing is changed for good: a stat card's
## modifiers are added under a scratch id and taken off again.
static func snapshot_with(p: Player, card: Dictionary) -> Dictionary:
	var kind := String(card.get("kind", ""))
	if kind == "stat":
		var mods: Array = card.get("mods", [])
		if mods.is_empty():
			return {}
		var before := p.stats.get_stat(&"max_hp")
		for m: Array in mods:
			p.stats.add(&"__preview", m[0], float(m[1]), "card")
		var hp := p.hp + maxf(0.0, p.stats.get_stat(&"max_hp") - before)
		var out := snapshot(p, p.stats, p.job, hp)
		p.stats.remove(&"__preview")
		return out
	if kind == "job":
		var jid: StringName = card.get("job_id", &"")
		if jid == &"" or not JobDB.exists(jid):
			return {}
		var job := JobDB.create(jid)
		if job == null:
			return {}
		var s2 := Stats.new()
		var base: Dictionary = Stats.DEFAULT_BASE.duplicate()
		for k: Variant in job.base_stats:
			base[StringName(k)] = float(job.base_stats[k])
		s2.base = base
		s2.mods = p.stats.mods.duplicate()
		return snapshot(p, s2, job, s2.get_stat(&"max_hp"))
	return {}


## A number in words, one decimal (two under 1), no zeros behind it: 120, 20.8, 6, 0.06.
static func _num(v: float) -> String:
	return (("%.1f" if absf(v) >= 0.995 else "%.2f") % v).rstrip("0").rstrip(".")


## What all the copies of one stat card are worth together: the card's own lines with the sums in
## place of its numbers ("공격력 +26%"). Lines that carry no number are left out.
static func _total_lines(c: Dictionary, p: Player) -> Array[String]:
	var out: Array[String] = []
	var mods: Array = c.mods
	var units: Array = c.get("units", [])
	for raw: Variant in c.lines:
		var s := String(raw)
		if not s.contains("{"):
			continue
		for k in mods.size():
			var stat: StringName = mods[k][0]
			var g := p.stats.card_gain(stat)
			if Stats.is_fx(stat):
				g = minf(g, Stats.cap_of(stat))
			if k < units.size() and String(units[k]) == "every":
				s = s.replace("{%d}" % k, _num(1.0 / maxf(g, 0.001)))
				continue
			var plain := stat == &"kill_cdr" or (k < units.size() and String(units[k]) == "n")
			if k < units.size() and String(units[k]) == "hundred":
				g *= 100.0
			s = s.replace("{%d}" % k, _num(g if plain else g * 100.0))
		out.append(s)
	return out


## Has a stat this card raises reached its cap (another copy would add nothing)?
static func _capped(c: Dictionary, p: Player) -> bool:
	for m: Array in c.mods:
		var cap := Stats.cap_of(m[0])
		if cap != INF and p.stats.get_stat(m[0]) >= cap - 0.0001:
			return true
	return false


## The row of CardLimits an effect's limits stand in. A stat card's id carries its grade, a job and an awakening are
## known by the hero (what he owns) or by the card (what is offered).
static func limits_key(it: Item, p: Player) -> String:
	var rec: Dictionary = it.recs[0]
	match it.kind:
		"stat":
			return "stat:%s" % String(rec.get("stat_id", ""))
		"job", "awaken":
			var jid := String(rec.get("job_id", "")) if it.offer else String(p.job.id) if p != null and p.job != null else ""
			var form := "" if it.kind == "job" else String(rec.get("form", "")) if it.offer else String(p.job.awaken_form) if p != null and p.job != null else ""
			return "%s:%s" % [it.kind, jid] if form == "" else "%s:%s:%s" % [it.kind, jid, form]
	return String(rec.get("id", it.key))


## An owned thing in full, for PickDetail:
##   "where": String   what kind of card it is ("증강", "프리즘 · 발동: 평타", "사슬꾼 전용")
##   "rows": Array     [{"grade": int, "lines": Array[String], "when": "라운드 5, 9"}] one per grade taken
##   "total": Array[String]  the copies together ([] for a single one; an offered card: those he has already)
##   "note": String    "" or a remark (a stat at its cap; what is left of the life-steal budget)
##   "detail": String  the exact rule ("" when the lines already say it all)
##   "limits": Array[String]  where the card ends, one line each (CardLimits; [] = nowhere)
##   "most": Array[String]   what any number of copies of a rule card come to at most ([] = no such cap)
static func describe(it: Item, p: Player) -> Dictionary:
	var out := {"where": "", "rows": [], "total": [] as Array[String], "note": "", "detail": "", "limits": CardLimits.of(limits_key(it, p)), "most": [] as Array[String]}
	var rec: Dictionary = it.recs[0]
	var job: Job = p.job if p != null else null
	var head := String(rec.get("head", ""))
	if it.offer and (it.kind == "job" or it.kind == "awaken"):
		# a job of the first hand, or one of the forms an awakening offers: not the hero's own yet
		job = JobDB.create(rec.get("job_id", &"")) if JobDB.exists(rec.get("job_id", &"")) else null
		if job == null:
			out.where = head
			out.rows = [{"grade": it.rarity, "lines": rec.get("lines", []), "when": ""}]
			out.detail = String(rec.get("detail", ""))
			return out
		if it.kind == "awaken":
			job.set_awaken_form(StringName(String(rec.get("form", ""))))
	match it.kind:
		"job":
			if job != null:
				out.where = "%s · %s" % [job.title, job.tags]
				out.rows = [{"grade": it.rarity, "lines": [job.tagline], "when": _when(it.recs)}]
				out.detail = "\n".join(PackedStringArray(job.card_lines()))
			return out
		"account":
			out.where = "입은 스킨 %d개" % Skins.worn_count()
			var spec := Skins.spec()
			var two := PackedStringArray()
			for k in Skins.STATS:
				if spec.has(k):
					two.append("%s +%d%%" % [LABEL[k], int(round(float(spec[k]) * 100.0))])
			for i in range(0, two.size(), 2):
				(out.total as Array[String]).append(" · ".join(two.slice(i, i + 2)))
			out.note = "어떤 직업이든 처음부터 적용"
			return out
		"awaken":
			if job != null:
				out.where = "%s의 각성" % job.name
				out.rows = [{"grade": it.rarity, "lines": [job.awaken_tagline], "when": _when(it.recs)}]
				out.detail = "\n".join(PackedStringArray(job.awaken_lines()))
			return out
		"stat":
			var have := 0
			if it.offer and p != null and G.dir != null and G.dir.deck != null:
				have = int(G.dir.deck.stat_counts.get(StringName(String(rec.get("stat_id", ""))), 0))
			out.where = ("증강" if have == 0 else "증강 · 지금까지 %d번 고름" % have) if it.offer else "증강" if it.count <= 1 else "증강 · %d번 고름" % it.count
			for g in Rarity.COUNT:
				var same: Array[Dictionary] = []
				for r in it.recs:
					if Rarity.of_card(r) == g:
						same.append(r)
				if not same.is_empty():
					(out.rows as Array).append({"grade": g, "lines": same[0].get("lines", []), "when": _when(same)})
			var def := _stat_def(String(rec.get("stat_id", "")))
			if not def.is_empty():
				out.detail = CardNotes.of(def.id)
				(out.limits as Array[String]).append_array(CardNotes.caps(def))
				out.most = CardNotes.most(def)
				if p != null:
					if it.count > 1 or have > 0:
						out.total = _total_lines(def, p)
					if _capped(def, p):
						out.note = "이 능력치는 상한에 닿았다. 더 골라도 오르지 않는다"
					elif String(def.id).begins_with("leech") and not it.offer and p.world != null:
						out.note = "이번 스테이지에 흡혈한 양 %s%% / %s%%" % [CardNotes.num(floorf(p.leeched() * 100.0 + 0.001)), CardNotes.num(Player.LS_ROUND * 100.0)]
			return out
		"prism":
			var chip := head.get_slice(" · ", 1) if head.contains(" · ") else ""
			out.where = "프리즘" if chip == "" else "프리즘 · 발동: %s" % chip
		_:
			out.where = head
	var lines: Array = rec.get("lines", [])
	out.rows = [{"grade": it.rarity, "lines": lines, "when": _when(it.recs)}]
	var detail := String(rec.get("detail", ""))
	if lines.is_empty() or detail != " ".join(PackedStringArray(lines)):
		out.detail = detail
	return out


## "라운드 5, 9" (or how many times, when the list would not fit a line).
static func _when(recs: Array[Dictionary]) -> String:
	if recs.size() > 4:
		return "%d번" % recs.size()
	var at := PackedStringArray()
	for r in recs:
		if int(r.get("stage", 0)) > 0:
			at.append(str(int(r.stage)))
	return "" if at.is_empty() else "%s %s" % [UiKit.ROUND_WORD, ", ".join(at)]


## The cards of a hand as things that can be opened in full (PickDetail), in the hand's order.
static func offered(hand: Array) -> Array[Item]:
	var out: Array[Item] = []
	for raw: Variant in hand:
		var d: Dictionary = raw
		var it := Item.new()
		it.offer = true
		it.key = String(d.get("id", d.get("name", "")))
		it.name = String(d.get("name", ""))
		it.kind = String(d.get("kind", ""))
		it.rarity = Rarity.of_card(d)
		it.recs.append(d)
		var jid: StringName = d.get("job_id", &"")
		var known := jid != &"" and JobDB.exists(jid)
		it.accent = d.get("accent", CardArt.accent_of(jid)) if known else Rarity.col(it.rarity) if it.rarity > Rarity.COMMON else Pal.MID
		if it.kind == "job" and known:
			it.icon = JobDB.proto(jid).skill_icon
		elif it.kind == "awaken" and known:
			it.icon = d.get("icon", &"") if d.get("icon", &"") != &"" else SkillIcons.awake_of(JobDB.proto(jid).skill_icon)
		else:
			it.art = CardArt.id_of(d)
		out.append(it)
	return out


## Everything picked so far, in the order it was taken; copies of one stat card are one item. What the skins
## he wears give (Skins.spec) was there before the first pick, so it stands first.
static func owned(picks: Array, p: Player) -> Array[Item]:
	var out: Array[Item] = []
	if not Skins.spec().is_empty():
		var own := Item.new()
		own.key = "account"
		own.kind = "account"
		own.name = "내 스펙"
		own.recs.append({})
		out.append(own)
	var by_key: Dictionary = {}
	var job_accent := CardArt.accent_of(p.job.id) if p != null and p.job != null else Pal.DARK
	for raw: Variant in picks:
		if not (raw is Dictionary):
			continue
		var rec: Dictionary = raw
		var kind := String(rec.get("kind", ""))
		var it := Item.new()
		it.name = String(rec.get("name", ""))
		it.kind = kind
		it.recs.append(rec)
		match kind:
			"job":
				if p == null or p.job == null:
					continue
				it.key = "job"
				it.icon = JobDB.proto(p.job.id).skill_icon      # (three jobs change theirs as they awaken)
				it.name = p.job.name
				it.rarity = JobDB.rarity(p.job.id)
				it.accent = job_accent
			"awaken":
				if p == null or p.job == null:
					continue
				it.key = "awaken"
				it.icon = SkillIcons.awake_of(p.job.skill_icon)
				it.rarity = JobDB.rarity(p.job.id)
				it.accent = job_accent
			"legacy", "trait":
				it.key = String(rec.get("id", it.name))
				it.art = CardArt.id_of(rec)
				it.rarity = Rarity.of_card(rec)
				var src: StringName = rec.get("job_id", &"")
				it.accent = CardArt.accent_of(src) if src != &"" else job_accent
			"prism":
				it.key = String(rec.get("id", it.name))
				it.art = CardArt.id_of(rec)
				it.rarity = Rarity.PRISM
				it.accent = Rarity.col(Rarity.PRISM)
			"stat":
				var sid := String(rec.get("stat_id", ""))
				it.key = "stat:" + sid
				if by_key.has(it.key):
					var had: Item = by_key[it.key]
					had.count += 1
					had.recs.append(rec)
					had.rarity = maxi(had.rarity, Rarity.of_card(rec))
					had.accent = Rarity.col(had.rarity) if had.rarity > Rarity.COMMON else Pal.MID
					continue
				it.art = CardArt.id_of(rec)
				it.rarity = Rarity.of_card(rec)
				it.accent = Rarity.col(it.rarity) if it.rarity > Rarity.COMMON else Pal.MID
			_:
				# a kind of card this panel was never told about is still something the player took:
				# it shows with its own picture (or its build's), its grade and its first line
				it.key = String(rec.get("id", it.name))
				if it.key == "":
					continue
				it.art = CardArt.id_of(rec)
				it.rarity = Rarity.of_card(rec)
				var src2: StringName = rec.get("job_id", &"")
				if src2 != &"":
					it.accent = CardArt.accent_of(src2)
				else:
					it.accent = Rarity.col(it.rarity) if it.rarity > Rarity.COMMON else Pal.MID
		if by_key.has(it.key):
			continue
		by_key[it.key] = it
		out.append(it)
	for it2 in out:
		it2.name_fs = UiKit.fit(it2.name, NAME_FS, CELL_W - 8.0, false, 15)
		it2.name_w = UiKit.tw(it2.name, it2.name_fs, false)
	return out


static func _stat_def(sid: String) -> Dictionary:
	for c: Dictionary in Deck.cards():
		if String(c.id) == sid:
			return c
	return {}


## One effect's tile: its picture on a tint of its grade, framed in the grade's colour; ×N when it
## was taken more than once.
static func draw_tile(ci: CanvasItem, r: Rect2, it: Item) -> void:
	if it.rarity == Rarity.COMMON:
		UiKit.panel(ci, r, UiKit.PAPER, Rarity.col(Rarity.COMMON), UiKit.LINE, UiKit.RADIUS_S)
	else:
		UiKit.tile(ci, r, Rarity.tint(it.rarity, 0.12), UiKit.RADIUS_S)
		Rarity.frame(ci, r, it.rarity, UiKit.LINE, UiKit.RADIUS_S)
	draw_art(ci, r, it)
	if it.count > 1:
		var s := "×%d" % it.count
		var w := UiKit.tw(s, 18, false) + 12.0
		var b := Rect2(r.end.x - w + 4.0, r.end.y - 20.0, w, 24.0)
		Ink.rrect(ci, b, 12.0, Pal.DARK)
		UiKit.text(ci, b.get_center().x, b.position.y + 3.0, s, 18, Pal.LIGHT, false, UiKit.C)


## The picture of an owned thing, centred in `r`.
static func draw_art(ci: CanvasItem, r: Rect2, it: Item) -> void:
	if it.kind == "account":
		SkinFaces.icon(ci, Skins.worn(Skins.FACE), r.grow(-r.size.x * 0.12), -1.0)      # his own head
	elif it.art != &"":
		CardArt.paint(ci, it.art, r.get_center(), r.size.x * 0.8, it.accent)
	elif it.icon != &"":
		SkillIcons.draw(ci, it.icon, r.grow(-r.size.x * 0.08), it.accent)


class Block:
	var cur: Dictionary = {}
	var nxt: Dictionary = {}
	var hi: Color = Pal.DARK             # the colour a previewed number is written in
	var items: Array[Item] = []
	var title: String = ""
	var title_rarity: int = -1
	var note: String = ""                # right end of the header ("랜드 1 · 스테이지 7")
	var named: bool = false              # effects carry their names
	var cols: int = 3                    # numbers to a row
	var fs: int = UiKit.T_CAP            # their size
	var row: float = 34.0                # a row of numbers
	var rect := Rect2()

	var _form: int = FULL
	var _keys: Array[StringName] = []
	var _grid := Rect2()
	var _cw: float = 200.0
	var _val_w: Dictionary = {}          # key -> width of the number shown
	var _lab_fs: Dictionary = {}         # key -> size its name is written at (smaller where a long number needs the room)
	var _tiles: Array[Rect2] = []
	var _more: int = 0                   # effects that are on another page of the list
	var _more_at := Rect2()              # the tile that turns the page
	var _first: int = 0                  # the first effect of the page shown
	var _list_y: float = 0.0
	var _pill := Rect2()                 # "획득 효과 6 ›" in the header, when the form has no tiles
	var _pill_s: String = ""
	var _note_w: float = 0.0
	var _title_w: float = 0.0
	var _rows_owned: int = 1

	## The form for a page with room to spare: two numbers to a row, in body type.
	func roomy() -> void:
		cols = 2
		fs = UiKit.T_BODY
		row = 42.0

	## The form the card rounds use: three numbers to a row, in caption type.
	func tight() -> void:
		cols = 3
		fs = UiKit.T_CAP
		row = 34.0

	## The hero as he is now.
	func read(p: Player, picks: Array) -> void:
		cur = StatSheet.snapshot(p)
		nxt = {}
		items = StatSheet.owned(picks, p)
		if p.job != null:
			title = p.job.name
			if p.awakened and p.job.awaken_name != "":
				title = "%s · %s" % [p.job.name, p.job.awaken_name]
			title_rarity = JobDB.rarity(p.job.id) if p.job.id != &"novice" else -1
		_measure()

	## … and as he would be with `card` ({} clears the preview).
	func preview(p: Player, card: Dictionary, col: Color = Pal.DARK) -> void:
		nxt = StatSheet.snapshot_with(p, card) if not card.is_empty() else {}
		hi = col
		if _form == COMPACT:
			_pick_keys()
		_measure()

	func changed(k: StringName) -> bool:
		return nxt.has(k) and nxt[k] != cur.get(k, "")

	func _pick_keys() -> void:
		_keys.clear()
		if _form == FULL:
			_keys.assign(KEYS)
			return
		for k in KEYS:
			if changed(k) and _keys.size() < CORE.size():
				_keys.append(k)
		for k in CORE:
			if _keys.size() < CORE.size() and not (k in _keys):
				_keys.append(k)

	## What a column keeps free on its right (the last one stands on the edge of the grid).
	func _gap() -> float:
		return 18.0 if cols >= 3 else 30.0

	func _measure() -> void:
		_val_w.clear()
		for k in KEYS:
			var s: String = nxt[k] if changed(k) else cur.get(k, "")
			_val_w[k] = UiKit.tw(s, fs, false)
			var free := 0.0 if _keys.find(k) % cols == cols - 1 else _gap()
			_lab_fs[k] = UiKit.fit(LABEL[k], fs, _cw - free - float(_val_w[k]) - (18.0 if changed(k) else 10.0), false, 15) if _cw > 0.0 else fs
		_note_w = UiKit.tw(note, UiKit.T_CAP, false)
		_title_w = UiKit.tw(title, UiKit.T_BODY, false)
		_pill = Rect2()
		if _rows_owned <= 0 and not items.is_empty() and rect.size.x > 0.0:
			# between the hero's name and the round, in whichever wording fits there
			var from := rect.position.x + PAD + _title_w + 12.0
			if title_rarity >= 0:
				from += Rarity.chip_w(title_rarity, 18) + 12.0
			var to := rect.end.x - PAD - (_note_w + 14.0 if note != "" else 0.0)
			for s2: String in ["획득 효과 %d ›" % items.size(), "효과 %d ›" % items.size(), "%d ›" % items.size()]:
				var pw := UiKit.tw(s2, 20, false) + 26.0
				_pill_s = s2
				_pill = Rect2(to - pw, rect.position.y + PAD - 5.0, pw, 36.0)
				if _pill.position.x >= from:
					break

	## Effects to a row, and the rows all of them need, in a block `w` wide.
	func per_row(w: float) -> int:
		var step_x := CELL_W if named else TILE + TILE_GAP
		return maxi(1, int(floorf((w - PAD * 2.0 + (0.0 if named else TILE_GAP)) / step_x)))

	func rows_needed(w: float) -> int:
		return maxi(1, int(ceil(float(items.size()) / float(per_row(w)))))

	## How tall the block is in a form with `rows` rows of effects (0 = no list).
	func height(form: int, rows: int) -> float:
		var n := KEYS.size() if form == FULL else CORE.size()
		var h := PAD + HEAD + row * ceilf(float(n) / float(cols)) + PAD
		if rows > 0:
			h += LIST_HEAD + rows * (TILE + (NAME_H if named else 0.0)) + (rows - 1) * TILE_GAP
		return h

	## Lay the block out at (x, y). Returns its height.
	func place(x: float, y: float, w: float, form: int = FULL, rows: int = 1) -> float:
		_form = form
		_rows_owned = rows
		_pick_keys()
		var grid_rows := int(ceil(float(_keys.size()) / float(cols)))
		_cw = floorf((w - PAD * 2.0) / float(cols))
		_grid = Rect2(x + PAD, y + PAD + HEAD, _cw * cols, row * grid_rows)
		var bottom := _grid.end.y + PAD
		_tiles.clear()
		_more = 0
		if rows > 0:
			_list_y = _grid.end.y + 6.0
			var ty := _list_y + LIST_HEAD
			var step_x := CELL_W if named else TILE + TILE_GAP
			var per := per_row(w)
			var step_y := TILE + (NAME_H if named else 0.0) + TILE_GAP
			var room := per * rows
			var show := items.size()
			if show > room:
				# more than fits: pages of (room - 1), the last cell turns the page
				var page := maxi(room - 1, 1)
				if _first >= items.size():
					_first = 0
				_first -= _first % page
				show = mini(page, items.size() - _first)
				_more = items.size() - show
			else:
				_first = 0
			for i in show:
				var cx := x + PAD + step_x * float(i % per) + ((CELL_W - TILE) * 0.5 if named else 0.0)
				_tiles.append(Rect2(cx, ty + step_y * float(i / per), TILE, TILE))
			if _more > 0:
				var j := room - 1
				var mx := x + PAD + step_x * float(j % per) + ((CELL_W - TILE) * 0.5 if named else 0.0)
				_more_at = Rect2(mx, ty + step_y * float(j / per), TILE, TILE)
			bottom = ty + rows * step_y - TILE_GAP + PAD
		rect = Rect2(x, y, w, bottom - y)
		_measure()
		return rect.size.y

	func draw(ci: CanvasItem) -> void:
		UiKit.tile(ci, rect, UiKit.SOFT, UiKit.RADIUS)
		# header: who he is, his grade, where the run stands
		var hx := rect.position.x + PAD
		var hy := rect.position.y + PAD
		UiKit.text(ci, hx, hy, title, UiKit.T_BODY, UiKit.INK, false)
		if title_rarity >= 0:
			Rarity.chip(ci, hx + _title_w + 12.0, hy - 2.0, title_rarity, 18)
		if note != "":
			UiKit.text(ci, rect.end.x - PAD, hy + 2.0, note, UiKit.T_CAP, UiKit.GREY, false, UiKit.R, _note_w)
		# the numbers
		for i in _keys.size():
			var k := _keys[i]
			var cx := _grid.position.x + _cw * float(i % cols)
			var cy := _grid.position.y + row * float(i / cols)
			var right := cx + _cw - (0.0 if (i % cols) == cols - 1 else _gap())
			var ty := cy + (row - float(fs)) * 0.5 - 1.0
			var vw: float = _val_w.get(k, 0.0)
			var lfs: int = _lab_fs.get(k, fs)
			UiKit.text(ci, cx, ty + float(fs - lfs) * 0.5, LABEL[k], lfs, UiKit.GREY, false)
			if changed(k):
				Ink.rrect(ci, Rect2(right - vw - 9.0, cy + 2.0, vw + 18.0, row - 4.0), (row - 4.0) * 0.5, Pal.tint(hi, 0.16))
				UiKit.text(ci, right, ty, nxt[k], fs, hi.lerp(Pal.DARK, 0.3), false, UiKit.R, vw)
			else:
				UiKit.text(ci, right, ty, cur.get(k, ""), fs, UiKit.INK, false, UiKit.R, vw)
		if _rows_owned <= 0:
			if _pill.size.x > 0.0:
				UiKit.panel(ci, _pill, UiKit.PAPER, UiKit.INK, UiKit.LINE, 18.0)
				UiKit.text(ci, _pill.get_center().x, _pill.position.y + 7.0, _pill_s, 20, UiKit.INK, false, UiKit.C)
			return
		# what he has picked
		UiKit.text(ci, hx, _list_y + 6.0, "획득 효과 %d" % items.size() if not items.is_empty() else "획득 효과 없음", UiKit.T_CAP, UiKit.GREY, false)
		if not items.is_empty():
			UiKit.text(ci, rect.end.x - PAD, _list_y + 6.0, "눌러서 자세히", UiKit.T_CAP, UiKit.GREY, false, UiKit.R)
		for i in _tiles.size():
			var n := _first + i
			var it := items[n]
			var r := _tiles[i]
			StatSheet.draw_tile(ci, r, it)
			if named:
				UiKit.text(ci, r.get_center().x, r.end.y + 5.0 + float(NAME_FS - it.name_fs) * 0.5, it.name, it.name_fs, UiKit.TEXT2, false, UiKit.C, it.name_w)
		if _more > 0:
			UiKit.panel(ci, _more_at, UiKit.PAPER, UiKit.INK, UiKit.LINE, UiKit.RADIUS_S)
			UiKit.text(ci, _more_at.get_center().x, _more_at.get_center().y - 13.0, "+%d" % _more, UiKit.T_CAP, UiKit.INK, true, UiKit.C)

	## A touch-down on the tile that turns the list's page.
	func tap(pos: Vector2) -> bool:
		if _rows_owned <= 0 or _more <= 0 or not _more_at.grow(TILE_GAP * 0.5 + 8.0).has_point(pos):
			return false
		_first += _tiles.size()
		if _first >= items.size():
			_first = 0
		place(rect.position.x, rect.position.y, rect.size.x, _form, _rows_owned)
		return true

	## The effect a touch-down is on: an index into `items`, -1 = none. A tile is caught by the whole
	## cell it stands in (its name too), so small tiles are still easy to hit.
	func at(pos: Vector2) -> int:
		if _rows_owned <= 0:
			return 0 if _pill.size.x > 0.0 and _pill.grow(16.0).has_point(pos) else -1
		for i in _tiles.size():
			var r := _tiles[i].grow_individual(TILE_GAP * 0.5, 14.0, TILE_GAP * 0.5, 14.0)
			if named:
				r = Rect2(r.get_center().x - CELL_W * 0.5, r.position.y, CELL_W, r.size.y + NAME_H)
			if r.has_point(pos):
				return _first + i
		return -1
