extends RefCounted
## What a job can do, in full and in numbers (Job.facts()), laid out for a given width and drawn on whatever sheet asks for it: the
## job page of the codex and the page where a job is looked at before it is got. Only words and their places: no node, no state.
##
##     강점  떼로 몰려온 적에게 가장 세다.
##     약점  칼이 가장 짧다.
##     능력치 ----------------------------
##     체력          150   공격력        10
##     평타  칼 세 번, 총 한 발 -----------
##     맞은 적에게 화약이 하나씩 묻는다.
##     첫째 베기            80%
##     총알과 폭발          90% + 60%
##
##     var page := JobFacts.lay(job, width)          {"rows": [...], "tall": px}
##     JobFacts.draw(ci, page.rows, x, y, width)     (inside the sheet's draw function)
## A row: {"k": "tag" | "head" | "text" | "pair" | "cell", "y": px from the top, ...}

const LINE_H := 31.0
const HEAD_H := 44.0
const PAIR_H := 32.0
const TAG_FS := 20
const TAG_PAD := 11.0
const VALUE_AT := 0.46              # the values stand in a column of their own from here (share of the width)
const FIRST: Array[String] = ["강점", "약점"]      # they open the page: what he is good at, what he is not

const CHARS := "res://src/meta/chars.gd"          # who is owned, and how the others are got (a build without it owns them all)


# --- whose is it ------------------------------------------------------------------------------------------------------

static func owned(id: StringName) -> bool:
	return not ResourceLoader.exists(CHARS) or bool((load(CHARS) as GDScript).call(&"open", id))


## How a job that is not owned is got: its quest, its price ("" = it is owned).
static func how_got(id: StringName) -> String:
	if owned(id):
		return ""
	var chars := load(CHARS) as GDScript
	var ways: Array[String] = []
	for fn: StringName in [&"quest_line", &"price_word"]:
		var said := String(chars.call(fn, id))
		if said != "" and not ways.any(func(w: String) -> bool: return w.contains(said)):      # (shop-only: the first line names the price itself)
			ways.append(said)
	return " 또는 ".join(ways)


# --- laying out -------------------------------------------------------------------------------------------------------

static func lay(job: Job, width: float) -> Dictionary:
	var rows: Array[Dictionary] = []
	var y := 0.0
	var facts := job.facts()
	for f in facts:
		if FIRST.has(String(f.k)):
			rows.append({"k": "tag", "y": y, "s": String(f.k)})
			y = _text(rows, y, String(f.text), width, tag_w(String(f.k)) + 12.0)
			y += 8.0
	for f in facts:
		var k := String(f.k)
		if FIRST.has(k):
			continue
		y += 12.0
		var head := {"k": "head", "y": y, "s": k, "name": "" if k == "능력치" else String(f.name), "w": width}
		if k == "스킬":
			head["icon"] = job.skill_icon
		elif k == "각성" and job.awaken_forms().is_empty():
			head["icon"] = SkillIcons.awake_of(job.skill_icon)
		for form: Dictionary in job.awaken_forms():
			if form.name == f.name:
				head["icon"] = form.icon
				head["accent"] = form.accent
		if head.has("icon") and not head.has("accent"):
			head["accent"] = CardArt.accent_of(job.id)
		rows.append(head)
		y += HEAD_H
		y = _text(rows, y, String(f.text), width, 0.0)
		if k == "능력치":
			for i in (f.nums as Array).size():
				rows.append({"k": "cell", "y": y + PAIR_H * float(i / 2), "s": String(f.nums[i][0]), "v": String(f.nums[i][1]), "x": (width + 28.0) * 0.5 * float(i % 2), "w": (width - 28.0) * 0.5})
			y += PAIR_H * ceilf((f.nums as Array).size() * 0.5)
		else:
			if String(f.text) != "":
				y += 4.0
			for n: Array in f.nums:
				var room := width * (1.0 - VALUE_AT)
				rows.append({"k": "pair", "y": y, "s": String(n[0]), "v": String(n[1]), "x": width * VALUE_AT, "fs": UiKit.fit(String(n[1]), UiKit.T_CAP, room, false, 17), "fs0": UiKit.fit(String(n[0]), UiKit.T_CAP, width * VALUE_AT - 12.0, false, 17)})
				y += PAIR_H
		y += 6.0
	return {"rows": rows, "tall": y}


static func _text(rows: Array[Dictionary], y: float, said: String, width: float, off: float) -> float:
	if said == "":
		return y
	for ln: String in UiKit.lines_of(said, UiKit.T_CAP, width - off, false, 0):
		rows.append({"k": "text", "y": y, "s": ln, "x": off})
		y += LINE_H
	return y


static func tag_w(s: String) -> float:
	return UiKit.tw(s, TAG_FS, true) + TAG_PAD * 2.0


# --- drawing ----------------------------------------------------------------------------------------------------------

static func draw(ci: CanvasItem, rows: Array, x: float, y0: float, width: float) -> void:
	for row: Dictionary in rows:
		var y := y0 + float(row.y)
		match String(row.k):
			"text":
				UiKit.text(ci, x + float(row.x), y, String(row.s), UiKit.T_CAP, UiKit.TEXT2, false)
			"tag":
				tag(ci, x, y, String(row.s))
			"head":
				UiKit.rule(ci, x, x + width, y - 8.0, UiKit.FAINT, 2.0)
				tag(ci, x, y + 4.0, String(row.s))
				UiKit.text(ci, x + tag_w(String(row.s)) + 12.0, y + 3.0, String(row.name), UiKit.T_BODY, UiKit.INK, true)
				if row.has("icon"):
					SkillIcons.draw(ci, StringName(row.icon), Rect2(x + width - 44.0, y - 2.0, 44.0, 44.0), row.accent)
			"pair":
				UiKit.text(ci, x, y, String(row.s), int(row.fs0), UiKit.GREY, false)
				UiKit.text(ci, x + float(row.x), y, String(row.v), int(row.fs), UiKit.INK, false)
			"cell":
				UiKit.text(ci, x + float(row.x), y, String(row.s), UiKit.T_CAP, UiKit.GREY, false)
				UiKit.text(ci, x + float(row.x) + float(row.w), y, String(row.v), UiKit.T_CAP, UiKit.INK, false, UiKit.R)


## The word that says what a row is about, white on ink.
static func tag(ci: CanvasItem, x: float, y: float, s: String) -> void:
	var w := tag_w(s)
	Ink.rrect(ci, Rect2(x, y - 1.0, w, 29.0), 9.0, UiKit.INK)
	UiKit.text(ci, x + w * 0.5, y + 2.0, s, TAG_FS, UiKit.PAPER, true, UiKit.C)
