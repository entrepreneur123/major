class_name TallyRows
## The damage report (Tally) as the player reads it: every source with its name, its picture and its share, the
## biggest first. The strip at a round's end, the page and the cards' page draw the same rows from here.
##
##   TallyRows.of(Tally.of_round()) -> Array[Row]
##   TallyRows.item(key) -> StatSheet.Item      name + picture of any key, also of one he does not own (the tests)
##   TallyRows.draw_pic(ci, rect, row.it)       its tile

class Row:
	var key: StringName = &""
	var it: StatSheet.Item = null
	var dmg: float = 0.0
	var part: float = 0.0                # 0 .. 1 of the whole
	var owned: bool = false              # one of his cards: PickDetail has a sheet for it

	## The colour of its bar.
	func col() -> Color:
		return it.accent


## What his cards do that no number can tell: they strike sooner, wider or more often (see the head of Tally).
const UNTOLD: Array[String] = [
	"awaken",                            # (of the jobs whose awakening makes the blows they have wider or more)
	"stat:aspd", "stat:still", "stat:rps", "stat:recast", "stat:prompt", "stat:close", "stat:chain", "stat:wave",
	"prism:frenzy", "prism:charge",
	"legacy:archer:still", "legacy:boxer:count",
	"trait:archer:row", "trait:archer:walk", "trait:axe:refund", "trait:axe:wide", "trait:batter:streak",
	"trait:boxer:more", "trait:boxer:slow", "trait:boxer:reach", "trait:carp:refund", "trait:carp:stay",
	"trait:chain:long", "trait:chain:gather", "trait:cook:reach", "trait:cook:drag", "trait:cook:quick", "trait:cook:long",
	"trait:driver:refund", "trait:driver:roll", "trait:driver:wide", "trait:driver:start", "trait:driver:keep", "trait:driver:firm",
	"trait:fireman:refund", "trait:fireman:turn", "trait:fireman:far", "trait:fisher:many", "trait:fisher:often",
	"trait:hacker:haste", "trait:hacker:spread", "trait:hacker:double", "trait:knight:refund", "trait:knight:long",
	"trait:mage:echo_cd", "trait:mage:walk_cast", "trait:magic:club", "trait:medic:hurry",
	"trait:ninja:recharge", "trait:ninja:quick", "trait:ninja:relay", "trait:pirate:bait_keg",
	"trait:tamer:refund", "trait:tamer:far",
]
const STRIKE := 0.46                 # the moment of his first basic the picture of 평타 shows (0 .. 1)

## ... and what he takes up in it with his weapon, awakened or not (px of his own size, from his feet; measured).
const BOX := {
	&"chain": Rect2(-29, -115, 63, 133), &"ninja": Rect2(-17, -93, 106, 95), &"pirate": Rect2(-13, -131, 96, 133),
	&"mage": Rect2(-15, -132, 135, 134), &"knight": Rect2(-19, -105, 118, 114), &"archer": Rect2(-55, -123, 95, 125),
	&"axe": Rect2(-19, -91, 164, 112), &"medic": Rect2(-19, -97, 156, 99), &"hacker": Rect2(-20, -101, 87, 103),
	&"driver": Rect2(-18, -93, 118, 95), &"batter": Rect2(-19, -121, 120, 123), &"cook": Rect2(-18, -126, 143, 128),
	&"boxer": Rect2(-23, -96, 94, 100), &"fireman": Rect2(-30, -115, 94, 117), &"fisher": Rect2(-67, -158, 131, 161),
	&"carp": Rect2(-20, -90, 142, 92), &"magic": Rect2(-20, -131, 82, 133), &"tamer": Rect2(-63, -99, 175, 108),
}

static var A_BOOM := Brush.art(&"base", &"boom")
static var _pose := Rig.new_pose()
static var _j := Rig.Joints.new()
static var _clips: Dictionary = {}   # job -> the clip of its first basic


## The rows of a report, the biggest first.
static func of(rows: Dictionary) -> Array[Row]:
	var out: Array[Row] = []
	var all := Tally.total(rows)
	if all <= 0.0:
		return out
	var mine := {}
	if G.dir != null and G.player != null:
		for it in StatSheet.owned(G.dir.picks, G.player):
			mine[it.key] = it
	for k: StringName in rows:
		var r := Row.new()
		r.key = k
		r.dmg = float(rows[k])
		r.part = r.dmg / all
		r.owned = mine.has(String(k))
		r.it = mine[String(k)] if r.owned else item(k)
		out.append(r)
	out.sort_custom(func(a: Row, b: Row) -> bool: return a.dmg > b.dmg)
	return out


## The first `n` of them, without those that would be written "0%".
static func most(rows: Array[Row], n: int) -> Array[Row]:
	return rows.slice(0, n).filter(func(r: Row) -> bool: return r.part >= 0.005)


## His cards that no number is given for, by name ([] when he has none).
static func untold(rows: Array[Row]) -> PackedStringArray:
	var out := PackedStringArray()
	if G.dir == null or G.player == null:
		return out
	var told := {}
	for r in rows:
		told[String(r.key)] = true
	for it in StatSheet.owned(G.dir.picks, G.player):
		if it.key in UNTOLD and not told.has(it.key):
			out.append(it.name)
	return out


static func item(key: StringName) -> StatSheet.Item:
	var it := StatSheet.Item.new()
	it.key = String(key)
	it.kind = it.key.get_slice(":", 0)
	var id := StringName(it.key.get_slice(":", it.key.get_slice_count(":") - 1))
	var job: Job = G.player.job if G.player != null else null
	var accent := CardArt.accent_of(job.id) if job != null else Pal.DARK
	match it.kind:
		"basic":
			it.name = "평타"
			it.accent = Pal.DARK
		"skill":
			it.name = job.skill_label if job != null and job.skill_label != "" else "스킬"
			# (as it was before the awakening: the awakened skill is the picture of the awakening's own row)
			it.icon = JobDB.proto(job.id).skill_icon if job != null else &""
			it.accent = accent
		"own":
			it.name = own_name(job)
			it.art = own_art(job)
			it.accent = accent
		"awaken":
			it.name = job.awaken_name if job != null and job.awaken_name != "" else "각성"
			it.icon = SkillIcons.awake_of(JobDB.proto(job.id).skill_icon) if job != null else &""
			it.rarity = JobDB.rarity(job.id) if job != null else 0
			it.accent = accent
		"bomber":
			it.name = "%s 폭발" % String(EnemyDB.DATA[&"bomber"].name)
			it.accent = Pal.DANGER
		"account":
			it.name = "내 스펙"
		"prism":
			for d: Dictionary in Prisms.LIST:
				if StringName(String(d.id)) == id:
					it.name = String(d.name)
			it.art = key
			it.rarity = Rarity.PRISM
			it.accent = Rarity.col(Rarity.PRISM)
		"stat":
			it.name = String(StatSheet._stat_def(String(id)).get("name", ""))
			it.art = key
			it.accent = Pal.MID
		"trait", "legacy":
			var of_job := StringName(it.key.get_slice(":", 1))
			if JobDB.exists(of_job):
				var proto := JobDB.proto(of_job)
				for d: Dictionary in (proto.traits() if it.kind == "trait" else proto.legacies()):
					if StringName(String(d.id)) == id:
						it.name = String(d.name)
						it.rarity = int(d.get("rarity", Rarity.RARE))
				it.art = key
				it.accent = CardArt.accent_of(of_job)
	return it


## The job's own trait is called by its name on the job's card ("특성 · 처형: …"); only there is it written.
static func own_name(job: Job) -> String:
	if job != null:
		for ln in job.card_lines():
			if ln.begins_with("특성 · ") and ln.contains(":"):
				return ln.get_slice(":", 0).trim_prefix("특성 · ")
		if job.id == &"ninja":
			return "표식"
	return "특성"


## ... and its picture is the one of the legacy that hands the same trait to other jobs.
static func own_art(job: Job) -> StringName:
	if job != null:
		for d: Dictionary in job.legacies():
			if String(d.get("kind", "")) == "trait":
				return StringName("legacy:%s:%s" % [job.id, d.id])
	return &""


## Can it be drawn (the tests)?
static func has_pic(it: StatSheet.Item) -> bool:
	if it.kind == "basic" or it.kind == "bomber" or it.kind == "account":
		return true
	return CardArt.has(it.art) if it.art != &"" else it.icon != &"" and SkillIcons.has(it.icon)


static func draw_pic(ci: CanvasItem, r: Rect2, it: StatSheet.Item) -> void:
	StatSheet.draw_tile(ci, r, it)
	if it.kind == "basic":
		if G.player != null and G.player.job != null:
			strike(ci, r, G.player.job.id, G.player.awakened)
	elif it.kind == "bomber":
		Brush.put(ci, A_BOOM, 1, 0, r.get_center(), Vector2.RIGHT, r.size.x * 0.2, Pal.DANGER)


const PCT_W := 96.0

## One row of a report, `w` wide from the left edge, its picture `side` big at `y`: picture, name, damage, share, and a bar as
## long as it is big beside the biggest (`most`). `k` = how far the bar has run out (0 .. 1).
static func draw_row(ci: CanvasItem, r: Row, y: float, w: float, side: float, most: float, k: float) -> void:
	var x := side + 20.0
	var room := w - PCT_W - 116.0 - x
	draw_pic(ci, Rect2(0.0, y, side, side), r.it)
	UiKit.text(ci, x, y + side * 0.08, r.it.name, UiKit.fit(r.it.name, UiKit.T_BODY, room, false, 20), UiKit.INK, false)
	UiKit.text(ci, w - PCT_W, y + side * 0.08, num(r.dmg), UiKit.T_BODY, UiKit.INK, true, UiKit.R)
	UiKit.text(ci, w, y + side * 0.08, pct(r.part), UiKit.T_BODY, UiKit.GREY, false, UiKit.R)
	var full := Rect2(x, y + side * 0.72, w - x, 12.0)
	UiKit.mark(ci, full, UiKit.SOFT)
	UiKit.mark(ci, Rect2(full.position, Vector2(maxf(full.size.x * r.dmg / most * k, 12.0), 12.0)), r.col())


## 평타: the hero himself, in the middle of his first basic.
static func strike(ci: CanvasItem, r: Rect2, job_id: StringName, awakened: bool) -> void:
	var f := CardArt.fig_of(job_id, awakened)
	if f == null:
		return
	var id := "%s%s" % [job_id, "+" if awakened else ""]
	if not _clips.has(id):
		_clips[id] = f.job.basic(G.player, 0).get("clip")
	var clip: Variant = _clips[id]
	if clip is Array and not (clip as Array).is_empty():
		Rig.sample(clip, STRIKE, _pose)
	else:
		Rig.copy(_pose, f.job.stance)
	Rig.solve(_pose, _j)
	var box: Rect2 = BOX.get(job_id, Rect2(-30, -120, 60, 122))
	var s := r.size.x * 0.86 / maxf(maxf(box.size.x, box.size.y), 112.0)
	UiKit.figure(ci, f.job, _j, r.get_center() - box.get_center() * s, s)


## 12,345 — and from a hundred thousand on 12.3만.
static func num(x: float) -> String:
	var n := int(round(x))
	if n >= 100000000:
		return "%.1f억" % (x / 100000000.0)
	if n >= 100000:
		return ("%.1f만" if n < 10000000 else "%.0f만") % (x / 10000.0)
	var s := str(n)
	return s if n < 1000 else s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)


## 38%, 3.2% (one decimal under ten), and what is less than a tenth of a percent says so.
static func pct(part: float) -> String:
	var v := part * 100.0
	if v >= 9.95:
		return "%d%%" % int(round(v))
	return "%.1f%%" % v if v >= 0.05 else "<0.1%"
