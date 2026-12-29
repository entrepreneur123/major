extends Node
## Dev tool (track knight): proves the cards of the 기사 by their NUMBERS, and saves strips of the moments he
## is drawn in. Every card is taken through Deck.debug_card(), as a saved run replays it; the situation its
## text describes is built from real enemies and real hits; what the engine did is compared with the number
## in the text: with the card, without it, and with its condition off.
##   run.sh 110 --headless -- --tool=knight_check --play --nosave --fixed --stage=5 --job=knight
##        [--kc-only=quick,single]   only these
##        [--kc-host=chain]          the main job that carries the legacies (default chain)
##   run.sh 110 --gfx -- (the same) --kc-strips=block,hot,bash,skill,... --kc-out=DIR
##        frames of the real screen round the hero, 8 to a row (a-… = awakened; leg-… = as a sub job)
## Prints: CHECK ok|FAIL <card> <what> expected=.. got=..   and   CHECK_SUM ok=.. fail=..

const K := preload("res://src/jobs/knight.gd")
const FAR := 1.0e9
const HOME := Vector2(0.0, 120.0)

var w: World
var p: Player
var d: Director
var hits: Array[Dictionary] = []
var pins: Dictionary = {}
var hold_hero: bool = false
var n_ok: int = 0
var n_fail: int = 0
var only: PackedStringArray = []
var host: String = "chain"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	only = String(G.args.get("kc-only", "")).split(",", false)
	host = String(G.args.get("kc-host", "chain"))
	_main.call_deferred()


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	w = G.world
	p = w.player
	d = w.director
	if G.args.has("kc-strips"):
		await _strips()
	else:
		for row: Array in [
			["base", _base], ["awake", _awake], ["quick", _quick], ["counter", _counter], ["push", _push], ["bash", _bash],
			["long", _long], ["ready", _ready_card], ["refund", _refund], ["single", _single],
			["legacy_block", _leg_block], ["legacy_bash", _leg_bash], ["legacy_cut", _leg_cut], ["texts", _texts],
		]:
			if only.is_empty() or only.has(String(row[0])):
				await (row[1] as Callable).call()
		print("CHECK_SUM ok=%d fail=%d" % [n_ok, n_fail])
	get_tree().quit()


# ---- the stage ------------------------------------------------------------------------------------------------

func fresh(cards: Array = [], awake: bool = false, job_id: String = "knight") -> void:
	d._reset()
	d.phase = Director.Phase.IDLE
	w.set_stage(5)
	d._apply_card(d.deck.debug_card("job:%s" % job_id, p), 1)
	for cid: String in cards:
		var c := d.deck.debug_card(cid if ":" in cid else "trait:knight:%s" % cid, p)
		if c.is_empty():
			check(cid, "the card exists", 1.0, 0.0)
			continue
		d._apply_card(c, 7)
	if awake:
		p.job.awaken(p)
		p.awakened = true
		p.refresh_stats()
	p.stats.add_base(&"crit", -1.0)      # the numbers are compared: no dice
	p.hp = p.max_hp
	p.position = HOME
	p.facing = 1
	p.aim = Vector2.RIGHT
	p.job.combo_len = 0                  # he swings when a check says so
	p.cd_skill.reset()
	p.cd_sub.reset()
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	pins.clear()
	hits.clear()
	hold_hero = false
	p.on(&"hit", _on_hit, &"kc")


func _on_hit(h: Hit, e: Enemy) -> void:
	hits.append({"t": G.t, "tag": h.tag, "src": h.src, "x": h.amount / p.atk(), "stun": h.stun, "stunned": e.stun_t, "e": e, "sid": h.swing_id})


## A body that stands where it is put. `still` = 0: it can be stunned and pushed like any other.
func dummy(at: Vector2, kind: StringName = &"grunt", still: float = FAR) -> Enemy:
	var e := w.spawn_enemy(kind, at, {"instant": true, "stage": 1, "hp": FAR})
	e.targetable = true
	e.set_state(&"idle")
	e.stun_t = still
	e.speed = 0.0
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


## One real swing of the combo, to its end.
func swing(step: int) -> void:
	p.cancel_action()
	p.stun_t = 0.0
	p.aim = Vector2.RIGHT
	p.start_action(p.job.basic(p, step))
	while p.acting():
		await run(0.016)
	await run(0.12)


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
	if good:
		n_ok += 1
	else:
		n_fail += 1
	print("CHECK %s %s | %s expected=%s got=%s" % ["ok" if good else "FAIL", id, what, String.num(want, 3), String.num(got, 3)])


## Seconds from a stopped blow until the shield stops the next one, measured with real blows.
func wait_of_shield() -> float:
	struck()
	var t0 := G.t
	while struck(1.0) > 0.0 and G.t - t0 < 20.0:
		await run(0.016)
	return G.t - t0


# ---- the job itself -------------------------------------------------------------------------------------------------

func _base() -> void:
	fresh()
	var full := 40.0 * (1.0 - 0.2)
	check("base", "a ready shield stops the whole blow (lost hp)", 0.0, struck())
	check("base", "the next blow lands in full", full, struck())
	fresh()
	check("base", "seconds until it stops one again", K.BLOCK_CD, await wait_of_shield(), 0.02)
	fresh()
	pins[dummy(HOME + Vector2(70.0, 0.0))] = HOME + Vector2(70.0, 0.0)
	hold_hero = true
	for i in 3:
		await swing(i)
	check("base", "cut 1", K.MULT[0], dealt(&"knight_1"))
	check("base", "cut 2", K.MULT[1], dealt(&"knight_2"))
	check("base", "shield bash", K.MULT[2], dealt(&"knight_3"))
	struck()
	hits.clear()
	await swing(0)
	await swing(1)
	check("base", "the first blow after a stopped hit +50%", K.MULT[0] * 1.5, dealt(&"knight_1"))
	check("base", "the one after that is plain again", K.MULT[1], dealt(&"knight_2"))
	hits.clear()
	await cast()
	await finish()
	check("base", "the skill", K.SK_MULT, dealt(&"knight_big"))
	p.cd_skill.reset()
	await cast()
	await run(0.2)
	check("base", "behind the raised shield nothing", 0.0, struck())
	await run(0.45)
	check("base", "after the cut the whole blow again", full, struck())


func _awake() -> void:
	fresh([], true)
	check("awake", "seconds until the shield stops one again", K.BLOCK_CD_AWAKE, await wait_of_shield(), 0.02)
	fresh([], true)
	hold_hero = true
	var near := HOME + Vector2(80.0, 0.0)
	pins[dummy(near)] = near
	await swing(2)
	check("awake", "the bash and what runs on from it", K.MULT[2] + K.WAVE_MULT, dealt(&"knight_3") + dealt(&"knight_wave"))
	fresh([], true)
	hold_hero = true
	var far := HOME + Vector2(170.0, 0.0)
	pins[dummy(far)] = far
	await swing(2)
	check("awake", "at 170 px only the running one", K.WAVE_MULT, dealt(&"knight_3") + dealt(&"knight_wave"))
	hits.clear()
	await cast()
	await finish()
	check("awake", "the skill cuts twice", 2.0, float(count(&"knight_big")))
	check("awake", "both cuts of it", K.SK2_MULT * 2.0, dealt(&"knight_big", true))
	fresh([], true)
	var free := dummy(HOME + Vector2(100.0, 0.0), &"grunt", 0.0)
	await cast()
	await finish()
	check("awake", "a body nobody holds is hit by both", 2.0, float(count(&"knight_big")))
	check("awake", "and thrown by the second (1 = more than 60 px)", 1.0, 1.0 if free.position.x - HOME.x > 160.0 else 0.0)
	fresh([], true)
	dummy(HOME + Vector2(90.0, 0.0))
	dummy(HOME + Vector2(-90.0, 0.0))
	dummy(HOME + Vector2(200.0, 0.0))
	struck()
	await run(0.2)
	check("awake", "a stopped hit strikes everyone close (2 of 3)", 2.0, float(count(&"knight_shock")))
	check("awake", "what it does", K.SHOCK_MULT, dealt(&"knight_shock"))


# ---- the eight job-only augments --------------------------------------------------------------------------------------

func _quick() -> void:
	fresh(["quick"])
	check("quick", "with it", K.BLOCK_CD - K.TR_QUICK, await wait_of_shield(), 0.02)
	fresh()
	check("quick", "without it", K.BLOCK_CD, await wait_of_shield(), 0.02)
	fresh(["quick"], true)
	check("quick", "with it, awakened", K.BLOCK_CD_AWAKE - K.TR_QUICK, await wait_of_shield(), 0.02)


func _counter() -> void:
	for row: Array in [[["counter"], 1.0 + K.TR_BONUS, "with it"], [[], 1.5, "without it"]]:
		fresh(row[0])
		hold_hero = true
		var at := HOME + Vector2(70.0, 0.0)
		pins[dummy(at)] = at
		struck()
		await swing(0)
		await swing(1)
		check("counter", "%s: first cut after a block" % row[2], K.MULT[0] * float(row[1]), dealt(&"knight_1"))
		check("counter", "%s: second cut" % row[2], K.MULT[1], dealt(&"knight_2"))
	fresh(["counter"])
	hold_hero = true
	var at2 := HOME + Vector2(70.0, 0.0)
	pins[dummy(at2)] = at2
	await swing(0)
	check("counter", "nothing blocked: plain", K.MULT[0], dealt(&"knight_1"))
	struck()
	await run(4.1)
	hits.clear()
	await swing(0)
	check("counter", "later than 4 s: plain", K.MULT[0], dealt(&"knight_1"))
	fresh(["counter"])
	hold_hero = true
	pins[dummy(at2)] = at2
	struck()
	await cast()
	await finish()
	check("counter", "the skill as the first blow", K.SK_MULT * (1.0 + K.TR_BONUS), dealt(&"knight_big"))


func _push() -> void:
	for on: bool in [true, false]:
		fresh(["push"] if on else [])
		var a := dummy(HOME + Vector2(80.0, 0.0), &"grunt", 0.0)
		var b := dummy(HOME + Vector2(-90.0, 0.0), &"grunt", 0.0)
		var c := dummy(HOME + Vector2(220.0, 0.0), &"grunt", 0.0)
		var boss := dummy(HOME + Vector2(0.0, -110.0), &"grunt", 0.0)
		boss.is_boss = true
		await run(0.02)
		struck()
		var word := "with it" if on else "without it"
		check("push", "%s: stun of the near ones (s)" % word, 1.0 if on else 0.0, minf(a.stun_t, b.stun_t))
		check("push", "%s: stun of the far one" % word, 0.0, c.stun_t)
		check("push", "%s: stun of a boss" % word, 0.3 if on else 0.0, boss.stun_t)
		await run(0.4)
		check("push", "%s: pushed away more than 40 px (1 = yes)" % word, 1.0 if on else 0.0, 1.0 if a.position.x - HOME.x > 120.0 and HOME.x - b.position.x > 130.0 else 0.0)
	fresh(["push"])
	struck()
	var e := dummy(HOME + Vector2(80.0, 0.0), &"grunt", 0.0)
	struck()
	check("push", "the shield is used up: nobody is stunned", 0.0, e.stun_t)


func _bash() -> void:
	for on: bool in [true, false]:
		fresh(["bash"] if on else [])
		hold_hero = true
		var at := HOME + Vector2(66.0, 0.0)
		var e := dummy(at, &"grunt", 0.0)
		pins[e] = at
		var word := "with it" if on else "without it"
		await swing(2)
		check("bash", "%s: damage of the bash" % word, K.MULT[2] * (1.0 + K.TR_BASH if on else 1.0), dealt(&"knight_3"))
		check("bash", "%s: stun (s)" % word, 1.0 if on else 0.5, float(hits[0].stunned) if not hits.is_empty() else -1.0)
		hits.clear()
		await swing(0)
		check("bash", "%s: the cuts stay as they are" % word, K.MULT[0], dealt(&"knight_1"))


func _long() -> void:
	for on: bool in [true, false]:
		fresh(["long"] if on else [])
		hold_hero = true
		var e := dummy(HOME + Vector2(70.0, 0.0))
		var word := "with it" if on else "without it"
		for step in 3:
			# the furthest edge that is still hit, to the pixel
			var far := 0.0
			for gap in range(60, 130, 2):
				var at := HOME + Vector2(e.radius + float(gap), 0.0)
				e.position = at
				pins[e] = at
				hits.clear()
				p.aim = Vector2.RIGHT
				[p.job._cut_hit, p.job._rip_hit, p.job._bash_hit][step].call(p)
				if not hits.is_empty():
					far = float(gap)
			var want: float = K.REACH[step] * (1.0 + K.TR_LONG if on and step < 2 else 1.0)
			check("long", "%s: reach of blow %d (px, 2 px steps)" % [word, step + 1], want, far, 0.021)
		await run(0.1)


func _ready_card() -> void:
	for on: bool in [true, false]:
		fresh(["ready"] if on else [])
		var word := "with it" if on else "without it"
		struck()
		check("ready", "%s: the shield is used up" % word, 1.0, 1.0 if struck() > 0.0 else 0.0)
		dummy(HOME + Vector2(90.0, 0.0))
		await cast()
		await finish()
		check("ready", "%s: a blow after the big cut (lost hp)" % word, 0.0 if on else 40.0 * 0.8, struck())
		check("ready", "%s: only one blow is stopped (1 = the next one hurts)" % word, 1.0, 1.0 if struck() > 0.0 else 0.0)


func _refund() -> void:
	for on: bool in [true, false]:
		fresh(["refund"] if on else [])
		var word := "with it" if on else "without it"
		dummy(HOME + Vector2(90.0, 0.0))
		await cast()
		await finish()
		var was := p.cd_skill.left()
		struck()
		check("refund", "%s: seconds off the skill for a stopped hit" % word, K.TR_REFUND if on else 0.0, was - p.cd_skill.left())
		was = p.cd_skill.left()
		struck()
		check("refund", "%s: a hit that lands gives nothing" % word, 0.0, was - p.cd_skill.left())


func _single() -> void:
	for on: bool in [true, false]:
		var word := "with it" if on else "without it"
		for n: int in [1, 2]:
			fresh(["single"] if on else [])
			hold_hero = true
			for i in n:
				var at := HOME + Vector2(90.0, -30.0 + 60.0 * float(i))
				pins[dummy(at)] = at
			await cast()
			await finish()
			check("single", "%s: %d enemy in the cut" % [word, n], K.SK_MULT * (1.0 + K.TR_SINGLE if on and n == 1 else 1.0), dealt(&"knight_big"))


# ---- the legacies ------------------------------------------------------------------------------------------------------

func _leg_block() -> void:
	fresh(["legacy:knight:block"], false, host)
	check("legacy:block", "with it: the blow is stopped", 0.0, struck())
	fresh(["legacy:knight:block"], false, host)
	check("legacy:block", "seconds until it stops one again", 10.0, await wait_of_shield(), 0.02)
	fresh([], false, host)
	check("legacy:block", "without it the blow lands (1 = yes)", 1.0, 1.0 if struck() > 0.0 else 0.0)


func _leg_bash() -> void:
	for on: bool in [true, false]:
		fresh(["legacy:knight:bash"] if on else [], false, host)
		var e := dummy(HOME + Vector2(66.0, 0.0), &"grunt", 0.0)
		pins[e] = e.position
		hold_hero = true
		var swings := [0]
		p.on(&"basic_swing", func(_id: int, _tag: StringName) -> void: swings[0] += 1, &"kc")
		p.job.combo_len = JobDB.create(StringName(host)).combo_len
		var guard := 0
		while swings[0] < 8 and guard < 1500:
			guard += 1
			await run(0.016)
		p.job.combo_len = 0
		await finish()
		await run(0.2)
		var word := "with it" if on else "without it"
		check("legacy:bash", "%s: shield blows in %d basics" % [word, swings[0]], float(swings[0] / 4) if on else 0.0, float(count(&"knight_leg_bash")))
		if on:
			check("legacy:bash", "damage", 0.8, dealt(&"knight_leg_bash"))
			for h in hits:
				if h.tag == &"knight_leg_bash":
					check("legacy:bash", "stun (s)", 0.5, float(h.stun))
					break


func _leg_cut() -> void:
	fresh(["legacy:knight:cut"], false, host)
	var e := dummy(HOME + Vector2(90.0, 0.0))
	pins[e] = e.position
	await cast(&"sub")
	check("legacy:cut", "its wait (s)", 12.0, p.cd_sub.total)
	await finish()
	check("legacy:cut", "damage", K.LEG_CUT_MULT, dealt(&"knight_sub_cut"))


# ---- the texts --------------------------------------------------------------------------------------------------------------

func _texts() -> void:
	var j := JobDB.create(&"knight")
	var rows: Array[Dictionary] = []
	rows.append_array(j.traits())
	rows.append_array(j.legacies())
	check("texts", "eight job-only augments", 8.0, float(j.traits().size()))
	for t in rows:
		var a := String(t.desc).length()
		var b := String(t.detail).length()
		check("texts", "%s: line %d of 30, detail %d of 170 letters" % [t.name, a, b], 1.0, 1.0 if a <= 30 and b <= 170 else 0.0)


# ---- strips of the real screen ------------------------------------------------------------------------------------------------

func _strips() -> void:
	var out := String(G.args.get("kc-out", "user://knight"))
	DirAccess.make_dir_recursive_absolute(out)
	for name: String in String(G.args["kc-strips"]).split(",", false):
		var awake := name.begins_with("a-")
		var what := name.trim_prefix("a-")
		var leg := what.begins_with("leg-")
		if leg:
			fresh(["legacy:knight:%s" % what.trim_prefix("leg-")], false, host)
		else:
			fresh(["push"] if what == "push" else [], awake)
		if what == "used":               # the shield filling again (3 s of 6 have gone by)
			struck()
			await run(2.5)
		if what == "cine":
			fresh()
		else:
			for i in 5:
				dummy(HOME + Vector2([84.0, 118.0, 104.0, -96.0, 168.0][i], [8.0, -52.0, 62.0, 30.0, 4.0][i]), &"grunt", FAR)
		w.snap_camera()
		await run(0.5)
		if what == "hot":
			struck()
			await run(0.45)
		await _strip(name, int(G.args.get("kc-frames", 48)), int(G.args.get("kc-box", 380)), what)
	print("STRIPS done")


func _begin(what: String) -> void:
	match what:
		"block", "leg-block", "push":
			struck()
		"hot", "cut":
			p.start_action(p.job.basic(p, 0))
		"rip":
			p.start_action(p.job.basic(p, 1))
		"bash":
			p.start_action(p.job.basic(p, 2))
		"skill":
			Pad.press(&"skill")
		"leg-cut":
			Pad.press(&"sub")
		"leg-bash":
			p.job.combo_len = JobDB.create(StringName(host)).combo_len
		"cine":
			p.job.awaken_cinematic(p)


func _strip(name: String, frames: int, box: int, what: String) -> void:
	var skip := maxi(1, int(G.args.get("kc-skip", 1)))
	var cols := 8
	var rows := int(ceil(float(frames) / float(cols)))
	var sheet := Image.create((box + 2) * cols + 2, (box + 2) * rows + 2, false, Image.FORMAT_RGB8)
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
	var err := sheet.save_png("%s/%s.png" % [String(G.args.get("kc-out", "user://knight")), name])
	print("STRIP %s frames=%d err=%d" % [name, frames, err])
