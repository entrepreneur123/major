extends Node
## Dev tool and BASE of every <job>_check.gd: puts the hero of a job in front of real enemies, takes cards
## the way a saved run replays them, and compares what the engine did with the number in the text.
##
##   run.sh 110 headless --tool=job_kit --play --nosave --fixed --stage=5 --job=<id>
##        the checks EVERY job must pass (texts, pictures, every basic hits, every card can be taken and
##        fought with, awakening, legacies on another main job)
##        [--kit-only=texts,dps]     only these      [--kit-host=chain]   the main job that carries the legacies
##   ... --kit-only=dps     prints  KIT_DPS <job> one=.. five=.. awake_one=.. awake_five=..   (damage per second
##        against one body / five bodies in front of him, skill used whenever it is ready, no cards)
##   run.sh 110 gfx (the same) --kit-strips=basic0,basic1,basic2,skill,a-skill,cine,leg-<id>,<own name> --kit-out=DIR
##        frames of the real screen round the hero, 8 to a row (a-.. = awakened)   [--kit-form=ice] which awakened form
##
## A job's own check:   extends "res://src/test/job_kit.gd"
##                      func job_id() -> StringName: return &"batter"
##                      func rows() -> Array: return [["base", _base], ["ball", _ball], ...]
##                      func begin_strip(what: String) -> void: ...      (its own moments, for --kit-strips)
## Prints CHECK ok|FAIL <card> | <what> expected=.. got=..   and at the end   CHECK_SUM ok=.. fail=..

const FAR := 1.0e9
const HOME := Vector2(0.0, 120.0)

var w: World
var p: Player
var d: Director
var hits: Array[Dictionary] = []     # every hero hit since fresh(): t, tag, src, x (in hero attacks), stun, e, sid
var pins: Dictionary = {}            # Enemy -> where it is held
var hold_hero: bool = false          # keep the hero on HOME
var n_ok: int = 0
var n_fail: int = 0
var host: String = "chain"


# --- a job's own part --------------------------------------------------------------------------------------------

func job_id() -> StringName:
	return StringName(String(G.args.get("job", "knight")))


func rows() -> Array:
	return []


func begin_strip(_what: String) -> void:
	pass


# --- the run ----------------------------------------------------------------------------------------------------------

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	host = String(G.args.get("kit-host", "chain" if job_id() != &"chain" else "knight"))
	_main.call_deferred()


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	w = G.world
	p = w.player
	d = w.director
	if G.args.has("kit-strips"):
		await _strips()
	else:
		var only := String(G.args.get("kit-only", "")).split(",", false)
		var all: Array = [["texts", _texts], ["pictures", _pictures], ["swings", _swings], ["cards", _cards], ["awake", _awake],
			["legacies", _legacies], ["dps", _dps]]
		all.append_array(rows())
		for row: Array in all:
			if only.is_empty() or only.has(String(row[0])):
				await (row[1] as Callable).call()
		print("CHECK_SUM %s ok=%d fail=%d" % [job_id(), n_ok, n_fail])
	get_tree().quit()


# --- the stage ----------------------------------------------------------------------------------------------------------

## A new run standing on HOME with the job, `cards` ("quick" = one of the job's own augments; a full id like
## "stat:atk:1" or "legacy:knight:cut" works too) and no luck: crits are off.
func fresh(cards: Array = [], awake: bool = false, main: StringName = &"") -> void:
	d._reset()
	d.phase = Director.Phase.IDLE
	w.set_stage(5)
	var jid := main if main != &"" else job_id()
	d._apply_card(d.deck.debug_card("job:%s" % jid, p), 1)
	for cid: String in cards:
		var c := d.deck.debug_card(cid if ":" in cid else "trait:%s:%s" % [jid, cid], p)
		if c.is_empty():
			check(cid, "the card exists", 1.0, 0.0)
			continue
		d._apply_card(c, 7)
	if awake:
		var forms := p.job.awaken_forms()
		if not forms.is_empty():
			p.job.set_awaken_form(StringName(String(G.args.get("kit-form", forms[0].id))))
		p.job.awaken(p)
		p.awakened = true
		p.refresh_stats()
	p.stats.add_base(&"crit", -1.0)
	p.hp = p.max_hp
	p.position = HOME
	p.facing = 1
	p.aim = Vector2.RIGHT
	p.job.combo_len = 0                  # he swings when a check says so (auto() gives it back)
	p.cd_skill.reset()
	p.cd_sub.reset()
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	pins.clear()
	hits.clear()
	hold_hero = false
	p.on(&"hit", _on_hit, &"kit")


func _on_hit(h: Hit, e: Enemy) -> void:
	hits.append({"t": G.t, "tag": h.tag, "src": h.src, "sure": h.force_crit, "x": h.amount / p.atk(), "stun": h.stun, "stunned": e.stun_t, "e": e, "sid": h.swing_id})


## The auto-attack runs again, as in a fight.
func auto() -> void:
	p.job.combo_len = JobDB.create(p.job.id).combo_len


## A body that stands where it is put. `still` = 0: it can be stunned and pushed like any other.
func dummy(at: Vector2, kind: StringName = &"grunt", still: float = FAR) -> Enemy:
	var e := w.spawn_enemy(kind, at, {"instant": true, "stage": 1, "hp": FAR})
	e.targetable = true
	e.set_state(&"idle")
	e.stun_t = still
	e.speed = 0.0
	return e


## A dummy held in its place whatever hits it.
func post(at: Vector2, kind: StringName = &"grunt") -> Enemy:
	var e := dummy(at, kind)
	pins[e] = at
	return e


func run(sec: float) -> void:
	var to := G.t + sec
	while G.t < to:
		await get_tree().process_frame
		if hold_hero:
			p.position = HOME
		for e: Variant in pins:
			if is_instance_valid(e) and not e.dead:
				e.position = pins[e]
				e.push = Vector2.ZERO


## An enemy blow of `amount` (before armour) from the right. Returns what it took off him.
func struck(amount: float = 40.0) -> float:
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	var was := p.hp
	w.hurt_player(amount, p.position + Vector2(60.0, 0.0))
	var lost := was - p.hp
	p.hp = p.max_hp
	return lost


## The same without a word about what protects him just now (struck() takes every protection but a move's own off him first).
func struck_now(amount: float = 40.0) -> float:
	var was := p.hp
	w.hurt_player(amount, p.position + Vector2(60.0, 0.0))
	var lost := was - p.hp
	p.hp = was
	return lost


## One real swing of the combo, to its end.
func swing(step: int) -> void:
	p.cancel_action()
	p.stun_t = 0.0
	p.aim = Vector2.RIGHT
	p.start_action(p.job.basic(p, step))
	await finish()


func cast(button: StringName = &"skill") -> void:
	p.stun_t = 0.0
	Pad.press(button)
	await run(0.03)
	Pad.release(button)


func finish() -> void:
	while p.acting():
		await run(0.016)
	await run(0.12)


## Damage of the hits carrying `tag`, in hero attacks (the first one only, unless `all`).
func dealt(tag: StringName, all: bool = false) -> float:
	var sum := 0.0
	for h in hits:
		if h.tag == tag:
			sum += float(h.x)
			if not all:
				return sum
	return sum


func count(tag: StringName) -> int:
	var n := 0
	for h in hits:
		n += 1 if h.tag == tag else 0
	return n


func check(id: String, what: String, want: float, got: float, tol: float = 0.011) -> void:
	var good := absf(want - got) <= tol * maxf(1.0, absf(want))
	n_ok += 1 if good else 0
	n_fail += 0 if good else 1
	print("CHECK %s %s | %s expected=%s got=%s" % ["ok" if good else "FAIL", id, what, String.num(want, 3), String.num(got, 3)])


func yes(id: String, what: String, good: bool) -> void:
	check(id, what, 1.0, 1.0 if good else 0.0)


# --- what every job must pass --------------------------------------------------------------------------------------------

func _texts() -> void:
	var j := JobDB.create(job_id())
	yes("texts", "name, title, tags, tagline, one-letter mark", j.name != "" and j.title != "" and j.tags != "" and j.tagline != "" and j.glyph.length() == 1)
	yes("texts", "skill and awakening are named", j.skill_label != "" and j.awaken_name != "" and j.awaken_title != "" and j.awaken_tagline != "")
	check("texts", "lines on the job card", 3.0, float(j.card_lines().size()))
	if j.awaken_forms().is_empty():
		check("texts", "lines of the awakening", 3.0, float(j.awaken_lines().size()))
	check("texts", "job-only augments", 8.0, float(j.traits().size()))
	check("texts", "legacies", 3.0, float(j.legacies().size()))
	var seen := {}
	var latin := RegEx.create_from_string("[A-Za-z]")
	var own_augs := j.traits().size()
	var nth := 0
	for t: Dictionary in j.traits() + j.legacies():
		# (an augment and a legacy may share a word: everywhere else they are told apart as "trait:<job>:" / "legacy:<job>:")
		var own := ("trait:" if nth < own_augs else "legacy:") + String(t.id)
		nth += 1
		var a := String(t.desc).length()
		var b := String(t.detail).length()
		yes("texts", "%s: line %d of 30, detail %d of 170 letters" % [t.name, a, b], a <= 30 and b <= 170 and String(t.name).length() <= 9)
		yes("texts", "%s: own id, plain Korean" % t.name, not seen.has(own) and latin.search(String(t.name) + String(t.desc) + String(t.detail)) == null)
		seen[own] = true
	for l: String in j.card_lines() + j.awaken_lines():
		yes("texts", "line of %d letters: %s" % [l.length(), l], l.length() <= 34 and latin.search(l) == null)
	yes("texts", "says its colour", CardArt.accent_of(job_id()) != Pal.DARK)


func _pictures() -> void:
	var j := JobDB.create(job_id())
	yes("pictures", "skill button %s" % j.skill_icon, SkillIcons.has(j.skill_icon))
	yes("pictures", "its awakened picture", SkillIcons.awake_of(j.skill_icon) != j.skill_icon or not j.awaken_forms().is_empty())
	for t: Dictionary in j.traits():
		yes("pictures", "trait %s" % t.name, CardArt.has(StringName("trait:%s:%s" % [job_id(), t.id])))
	for l: Dictionary in j.legacies():
		yes("pictures", "legacy %s" % l.name, CardArt.has(StringName("legacy:%s:%s" % [job_id(), l.id])))


## Every basic of the combo hits a body at three quarters of the distance he starts to swing from.
func _swings() -> void:
	for awake: bool in [false, true]:
		var n := JobDB.create(job_id()).combo_len
		for i in n:
			fresh([], awake)
			var e := post(HOME + Vector2(p.engage_reach() * 0.75 + 14.0, 0.0))
			await swing(i)
			await run(0.6)
			var got := 0
			for h in hits:
				got += 1 if h.e == e and h.src == &"basic" else 0
			yes("swings", "basic %d%s reaches a body well inside his reach" % [i + 1, " awakened" if awake else ""], got > 0)


## Every card alone and all together, before and after the awakening: taken, fought with, no error.
func _cards() -> void:
	var ids: Array = []
	for t: Dictionary in JobDB.create(job_id()).traits():
		ids.append(String(t.id))
	for cid: String in ids:
		await _brawl([cid], false, 1.6)
		yes("cards", "%s is on" % cid, p.job.has_trait(StringName(cid)))
	await _brawl(ids, false, 4.0)
	await _brawl(ids, true, 4.0)
	yes("cards", "all together, awakened: he still hits", not hits.is_empty())


func _brawl(cards: Array, awake: bool, sec: float, main: StringName = &"") -> void:
	fresh(cards, awake, main)
	for i in 5:
		dummy(HOME + Vector2([70.0, 104.0, 92.0, -80.0, 150.0][i], [6.0, -44.0, 52.0, 24.0, 0.0][i]), &"grunt", 0.0)
	auto()
	var to := G.t + sec
	while G.t < to:
		if p.cd_skill.left() <= 0.0 and not p.acting():
			await cast()
		if p.cd_sub.left() <= 0.0 and not p.acting() and not p.sub_skill.is_empty():
			await cast(&"sub")
		if int(G.t * 60.0) % 50 == 0:
			struck(12.0)
		await run(0.05)
	for e: Enemy in w.enemies.duplicate():
		if not e.dead:
			w.hit_one(e, Hit.make(&"basic", 1.0e12, &"heavy").with_origin(p.position))     # and they die by his hand
	await run(0.4)


func _awake() -> void:
	fresh()
	var was := Vector3(p.max_hp, p.atk(), p.stats.get_stat(&"aspd"))
	var sec := p.job.awaken_cinematic(p)
	yes("awake", "a cinematic of %.2f s (1 .. 2.4)" % sec, sec >= 1.0 and sec <= 2.4)
	await run(sec + 0.05)
	p.job.awaken(p)
	p.awakened = true
	p.refresh_stats()
	yes("awake", "life %d -> %d, attack %.1f -> %.1f" % [int(was.x), int(p.max_hp), was.y, p.atk()], p.max_hp > was.x and p.atk() > was.y)
	yes("awake", "he can act again", not p.acting() and G.fx.base_zoom == 1.0)


func _legacies() -> void:
	for l: Dictionary in JobDB.create(job_id()).legacies():
		var card := "legacy:%s:%s" % [job_id(), l.id]
		await _brawl([card], false, 1.5, StringName(host))
		fresh([card], false, StringName(host))
		for i in 3:
			post(HOME + Vector2(78.0, 0.0).rotated(float(i - 1) * 0.5))
		hold_hero = true
		auto()
		if not p.sub_skill.is_empty():
			await cast(&"sub")
		await run(6.0)
		var mine := 0                     # (a sure critical is his too: 기습 sharpens the hero's own basics)
		for h in hits:
			mine += 1 if h.src in [&"sub", &"proc", &"summon"] or String(h.tag).begins_with(String(job_id())) or h.sure else 0
		print("KIT legacy %s:%s on %s: %d hits beside his own basics and skill" % [job_id(), l.id, host, mine])
		if String(l.kind) == "skill":
			yes("legacies", "%s: a second skill with its own picture" % l.name, not p.sub_skill.is_empty() and SkillIcons.has(StringName(p.sub_skill.get("icon", &""))))
		if String(l.kind) != "trait":
			yes("legacies", "%s strikes" % l.name, mine > 0)


func _dps() -> void:
	var got: Array[float] = []
	for awake: bool in [false, true]:
		for n: int in [1, 5]:
			fresh([], awake)
			var r := minf(p.engage_reach() * 0.8, 150.0)
			for i in n:
				post(HOME + Vector2(r, 0.0).rotated((float(i) - float(n - 1) * 0.5) * 0.42))
			hold_hero = true
			auto()
			var t0 := G.t
			while G.t - t0 < 20.0:
				if p.cd_skill.left() <= 0.0 and p.act.get("kind", &"") != &"skill":
					Pad.press(&"skill")
					await run(0.03)
					Pad.release(&"skill")
				await run(0.05)
			var sum := 0.0
			var by := {}
			for h in hits:
				sum += float(h.x)
				by[h.tag] = float(by.get(h.tag, 0.0)) + float(h.x)
			got.append(sum * p.atk() / (G.t - t0))
			if G.args.has("kit-tags"):
				for tag: StringName in by:
					print("KIT_TAG %s awake=%d bodies=%d %-18s %5.1f a second  %2d %%" % [job_id(), int(awake), n, tag, float(by[tag]) * p.atk() / (G.t - t0), roundi(float(by[tag]) / maxf(sum, 0.001) * 100.0)])
	fresh()
	print("KIT_DPS %-8s one=%.1f five=%.1f awake_one=%.1f awake_five=%.1f  hp=%d takes=%.2f move=%d reach=%d" % [job_id(), got[0], got[1], got[2], got[3],
		int(p.max_hp), struck(20.0) / 20.0, int(p.stats.get_stat(&"move")), int(p.engage_reach())])


# --- strips of the real screen --------------------------------------------------------------------------------------------

func _strips() -> void:
	var out := String(G.args.get("kit-out", "user://strips"))
	DirAccess.make_dir_recursive_absolute(out)
	for name: String in String(G.args["kit-strips"]).split(",", false):
		var awake := name.begins_with("a-")
		var what := name.trim_prefix("a-")
		if what.begins_with("leg-"):
			fresh(["legacy:%s:%s" % [job_id(), what.trim_prefix("leg-")]], false, StringName(host))
		else:
			fresh(String(G.args.get("kit-cards", "")).split(",", false), awake)
		if what != "cine":
			for i in 5:
				dummy(HOME + Vector2([84.0, 118.0, 104.0, -96.0, 168.0][i], [8.0, -52.0, 62.0, 30.0, 4.0][i]))
		w.snap_camera()
		await run(0.5)
		await _strip(name, what, out)
	print("STRIPS done")


func _begin(what: String) -> void:
	if what.begins_with("basic"):
		p.start_action(p.job.basic(p, int(what.trim_prefix("basic"))))
	elif what == "skill":
		Pad.press(&"skill")
	elif what == "cine":
		p.job.awaken_cinematic(p)
	elif what.begins_with("leg-"):
		auto()
		if not p.sub_skill.is_empty():
			Pad.press(&"sub")
	elif what == "crowd":
		# ten of them in a half circle round him, and he fights by himself: is the picture still readable?
		for i in 10:
			var e := w.spawn_enemy(&"grunt", p.position + Vector2(120.0 + 40.0 * float(i % 3), 0.0).rotated(float(i) * 0.33 - 1.5), {"instant": true, "stage": 5})
			e.targetable = true
		auto()
	elif what == "guard":
		# he casts and is struck all the while: what stands round him when nothing can hurt him?
		if String(G.args.get("kit-cards", "")).contains("guard") and job_id() == &"boxer":
			p.hp = p.max_hp * 0.36
		else:
			Pad.press(&"skill")
		for i in 12:
			get_tree().create_timer(0.06 + 0.15 * float(i)).timeout.connect(func() -> void:
				if not p.dead:
					w.hurt_player(12.0, p.position + Vector2(70.0, 0.0).rotated(float(i))))
	else:
		begin_strip(what)


func _strip(name: String, what: String, out: String) -> void:
	var frames := int(G.args.get("kit-frames", 48))
	var box := int(G.args.get("kit-box", 380))
	var skip := maxi(1, int(G.args.get("kit-skip", 1)))
	var cols := 8
	var sheet := Image.create((box + 2) * cols + 2, (box + 2) * ceili(float(frames) / float(cols)) + 2, false, Image.FORMAT_RGB8)
	sheet.fill(Pal.MID)
	for i in frames:
		if i == 2:
			_begin(what)
		if i == 8:
			Pad.release(&"skill")
			Pad.release(&"sub")
		for k in skip:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var xf := p.get_global_transform_with_canvas()
		var at := xf.origin - Vector2(0.0, 48.0 * xf.get_scale().y)
		var x0 := clampi(int(at.x) - box / 2, 0, maxi(img.get_width() - box, 0))
		var y0 := clampi(int(at.y) - box / 2, 0, maxi(img.get_height() - box, 0))
		sheet.blit_rect(img, Rect2i(x0, y0, box, box), Vector2i(2 + (box + 2) * (i % cols), 2 + (box + 2) * (i / cols)))
	print("STRIP %s frames=%d err=%d" % [name, frames, sheet.save_png("%s/%s.png" % [out, name])])
