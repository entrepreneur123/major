extends Node
## 궁수: every card and every number in the job's texts, proved against the engine with real enemies and
## real hits. One line per card, then the sum:
##   CHECK ok|FAIL <id> <what> expected .. got ..
##   CHECK_SUM ok=.. fail=..
##
##   run.sh 110 --headless -- --tool=archer_check --play --nosave --stage=5 --job=archer --fixed --seed=1
##
## The stage is emptied and the director is put to sleep; grunts with a huge health bar are held at fixed
## places; the hero (invincible, no cards, no crits unless a card gives them) shoots them by itself. Every
## case is measured WITH the card, WITHOUT it and with its CONDITION OFF. A card is always taken through
## Deck.debug_card(), on a fresh job: the way a resumed run takes it again.

const A := preload("res://src/jobs/archer.gd")
const HOME := Vector2(0.0, 150.0)
# What the job promises (the texts' numbers and the shots' strengths), written again here on purpose.
const B1: float = A.B_MULT[0]
const B2: float = A.B_MULT[1]
const B3: float = A.B_MULT[2]
const SKILL := A.SK_MULT
const AW_EACH := A.AW_ARROW
const AW_SKILL := A.AW_SK_MULT
const FAR_FROM := 200                 # half the reach

var _w: World
var _p: Player
var _held: Array[Enemy] = []
var _at := PackedVector2Array()
var _pin_hero: bool = true
var _hits: Array[Dictionary] = []
var _swings: int = 0
var _ok: int = 0
var _fail: int = 0
var _on: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	_main.call_deferred()


func _process(_dt: float) -> void:
	if not _on:
		return
	_p.input_locked = false
	_w.paused = false                     # a screen of the round's opening may still hold it
	if _pin_hero:
		_p.position = HOME
	for i in _held.size():
		var e := _held[i]
		if is_instance_valid(e) and not e.dead:
			e.position = _at[i]


# ---- staging --------------------------------------------------------------------------------------------

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _sec(s: float) -> void:
	await _frames(int(ceil(s * 60.0)))


## A clean floor, a new job without cards, nothing in the hooks but this tool.
func _fresh(job_id: StringName) -> void:
	_pin_hero = true
	Pad.set_touch_stick(Vector2.ZERO, false)
	Pad.release(&"skill")
	Pad.release(&"sub")
	G.dir.phase = Director.Phase.IDLE
	G.dir._auto_at = -1.0
	_w.clear_all()
	_held.clear()
	_at.clear()
	G.fx.clear()
	_w.paused = false
	_w.hitstop = 0.0
	_w.time_scale = 1.0
	_w._slow.clear()
	_p.cancel_action()
	_p._hooks.clear()
	_p.stats.mods.clear()
	_p.vars.erase(&"archer_legacy")
	_p.sub_skill = {}
	_p.sub_job = null
	_p.awakened = false
	_p.set_job(JobDB.create(job_id))
	_p.stats.base[&"crit"] = 0.0
	_p.stats._dirty = true
	_p.vel = Vector2.ZERO
	_p.position = HOME
	_p.cd_skill.reset()
	_p.cd_sub.reset()
	_p.on(&"hit", _rec, &"check")
	_p.on(&"basic_swing", func(_a: int, _b: StringName) -> void: _swings += 1, &"check")
	_on = true
	await _frames(2)


func _rec(h: Hit, e: Enemy) -> void:
	_hits.append({"tag": h.tag, "src": h.src, "amount": h.amount, "crit": h.crit, "e": e, "t": G.t, "slow": e.speed_mul(), "slow_t": e.slow_until - G.t,
		"push": e.push.length(), "cd": _p.cd_skill.left()})


## `n` grunts in one straight row away from the hero: the first `from` px off, then every `gap` px.
func _row(n: int, from: float, gap: float, dir: Vector2 = Vector2.UP) -> void:
	for i in n:
		var at := HOME + dir.normalized() * (from + gap * float(i))
		var e := _w.spawn_enemy(&"grunt", at, {"stage": 5, "hp_mul": 4000.0})
		_held.append(e)
		_at.append(at)
	await _sec(1.0)
	# he has been shooting for that second: what is measured starts with his first shot, not in the middle of the combo
	_p.cancel_action()
	_p.combo_step = 0
	await _sec(0.1)
	_clear_rec()


func _clear_rec() -> void:
	_hits.clear()
	_swings = 0


func _take(card_id: String) -> void:
	var c: Dictionary = G.dir.deck.debug_card(card_id, _p)
	if c.is_empty():
		print("CHECK FAIL %s no such card" % card_id)
		_fail += 1
		return
	var fn: Callable = c.apply
	fn.call(_p)


## The hits with this tag, waited for (at most `sec`).
func _wait(tag: StringName, n: int, sec: float) -> Array[Dictionary]:
	var t := 0.0
	while t < sec and _of(tag).size() < n:
		await _frames(1)
		t += 1.0 / 60.0
	return _of(tag)


func _of(tag: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h in _hits:
		if h.tag == tag:
			out.append(h)
	return out


## amount / attack of the first hit with this tag on body `i` of the row (-1 = never hit)
func _mult(tag: StringName, i: int) -> float:
	for h in _hits:
		if h.tag == tag and h.e == _held[i]:
			return float(h.amount) / _p.atk()
	return -1.0


func _press(key: StringName) -> void:
	_clear_rec()
	Pad.press(key)
	await _frames(8)
	Pad.release(key)


func _ck(id: String, what: String, want: float, got: float, tol: float = 0.006) -> void:
	var good := absf(want - got) <= tol * maxf(1.0, absf(want))
	if good:
		_ok += 1
	else:
		_fail += 1
	print("CHECK %s %s | %s | expected %.3f got %.3f" % ["ok  " if good else "FAIL", id, what, want, got])


# ---- the cases ---------------------------------------------------------------------------------------------

func _main() -> void:
	await _frames(4)
	_w = G.world
	_p = _w.player
	G.cheat_invincible = true
	await _sec(3.0)                       # the round's own opening is over: nobody locks the input any more
	await _base()
	await _awake()
	await _calm()
	await _far()
	await _thread()
	await _twin()
	await _pin()
	await _push()
	await _walk()
	await _row3()
	await _leg_still()
	await _leg_shot()
	await _leg_pierce()
	print("CHECK_SUM ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


## The job's own card: 20 % a body, 0.6 s -> +35 %, 420 %, cooldown 9.
func _base() -> void:
	await _fresh(&"archer")
	_ck("archer", "attack speed before standing", 1.0, _p.stats.get_stat(&"aspd"))
	await _row(4, 130.0, 60.0)
	await _wait(&"archer_b3", 4, 6.0)
	for b: Array in [[&"archer_b1", B1], [&"archer_b2", B2], [&"archer_b3", B3]]:
		for i in 4:
			_ck("archer", "%s, body %d behind %d" % [b[0], i + 1, i], float(b[1]) * (1.0 + 0.2 * float(i)), _mult(b[0], i))
	_ck("archer", "standing: attack speed", 1.35, _p.stats.get_stat(&"aspd"))
	# the moment it comes: walk, stop, count
	_pin_hero = false
	Pad.set_touch_stick(Vector2(1.0, 0.0), true)
	await _sec(0.25)
	_ck("archer", "walking: attack speed", 1.0, _p.stats.get_stat(&"aspd"))
	Pad.set_touch_stick(Vector2.ZERO, false)
	_pin_hero = true
	var t := 0.0
	while _p.stats.get_stat(&"aspd") < 1.2 and t < 2.0:
		await _frames(1)
		t += 1.0 / 60.0
	_ck("archer", "seconds of standing until it comes", 0.6, t, 0.12)
	await _press(&"skill")
	_ck("archer", "skill cooldown", 9.0, _p.cd_skill.total)
	await _wait(&"archer_pierce", 4, 2.0)
	for i in 4:
		_ck("archer", "skill, body %d" % (i + 1), SKILL * (1.0 + 0.2 * float(i)), _mult(&"archer_pierce", i))
	# auto-aim: three in a row on the left beat a nearer one on the right
	await _fresh(&"archer")
	await _row(1, 110.0, 60.0, Vector2(1.0, -0.2))
	await _row(3, 170.0, 70.0, Vector2(-1.0, -0.6))
	await _press(&"skill")
	await _wait(&"archer_pierce", 3, 2.0)
	_ck("archer", "skill picks the line with the most (3 left, 1 near right)", 3.0, float(_of(&"archer_pierce").size()))


func _awake() -> void:
	await _fresh(&"archer")
	var atk := _p.atk()
	_p.hp = 10.0
	var gain: Dictionary = _p.job.awake_gain
	var full: float = _p.max_hp + gain.max_hp
	_p.job.awaken(_p)
	_p.awakened = true
	_ck("awaken", "attack", atk * (1.0 + gain.atk), _p.atk())
	_ck("awaken", "part heal", 10.0 + gain.max_hp + full * _p.job.awake_heal, _p.hp, 0.02)
	_p.stats.base[&"crit"] = 0.0
	_p.stats._dirty = true
	await _row(1, 150.0, 60.0)
	await _wait(&"archer_b3", 3, 6.0)
	await _sec(0.1)
	for b: Array in [[&"archer_b1", B1 * AW_EACH], [&"archer_b2", B2 * AW_EACH], [&"archer_b3", B3 * AW_EACH]]:
		_ck("awaken", "%s, each arrow" % b[0], b[1], _mult(b[0], 0))
	_clear_rec()
	_p.combo_step = 0
	_p.cancel_action()
	await _wait(&"archer_b3", 3, 6.0)
	await _sec(0.05)
	_ck("awaken", "arrows of the first shot", 2.0, float(_of(&"archer_b1").size()))
	_ck("awaken", "arrows of the second shot", 2.0, float(_of(&"archer_b2").size()))
	_ck("awaken", "arrows of the third shot", 3.0, float(_of(&"archer_b3").size()))
	_ck("awaken", "standing: attack speed (base 1.1)", 1.1 * 1.35, _p.stats.get_stat(&"aspd"))
	_pin_hero = false
	Pad.set_touch_stick(Vector2(1.0, 0.0), true)
	await _sec(0.25)
	Pad.set_touch_stick(Vector2.ZERO, false)
	_pin_hero = true
	var t := 0.0
	while _p.stats.get_stat(&"aspd") < 1.2 and t < 2.0:
		await _frames(1)
		t += 1.0 / 60.0
	_ck("awaken", "seconds of standing until it comes", 0.3, t, 0.12)
	await _press(&"skill")
	await _wait(&"archer_pierce", 3, 3.0)
	await _sec(0.4)
	_ck("awaken", "great arrows of one cast", 3.0, float(_of(&"archer_pierce").size()))
	_ck("awaken", "each at", AW_SKILL, _mult(&"archer_pierce", 0))


## Crit chance +15 % while standing. The chance is read, and then counted in real hits.
func _calm() -> void:
	const ID := "trait:archer:calm"
	for with: bool in [false, true]:
		await _fresh(&"archer")
		if with:
			_take(ID)
		await _row(5, 120.0, 60.0)
		_ck(ID, "standing, %s card: crit chance" % ("with" if with else "no"), 0.15 if with else 0.0, _p.stats.get_stat(&"crit"))
		if with:
			_clear_rec()
			await _sec(24.0)
			var c := 0
			for h in _hits:
				c += 1 if h.crit else 0
			print("CHECK info %s: %d of %d hits were critical" % [ID, c, _hits.size()])
			_ck(ID, "standing, with card: share of real hits", 0.15, float(c) / float(maxi(_hits.size(), 1)), 0.05)
			_pin_hero = false
			Pad.set_touch_stick(Vector2(1.0, 0.0), true)
			await _sec(0.2)
			_ck(ID, "walking, with card: crit chance", 0.0, _p.stats.get_stat(&"crit"))
	# taken while already standing it counts at once
	await _fresh(&"archer")
	await _row(1, 150.0, 60.0)
	_take(ID)
	_ck(ID, "taken while standing", 0.15, _p.stats.get_stat(&"crit"))


## +20 % beyond half the reach (FAR_FROM), basics and the skill.
func _far() -> void:
	const ID := "trait:archer:far"
	_ck(ID, "half the reach", float(FAR_FROM), JobDB.create(&"archer").engage_range * 0.5)
	for with: bool in [false, true]:
		for far: bool in [false, true]:
			await _fresh(&"archer")
			if with:
				_take(ID)
			await _row(1, 250.0 if far else 190.0, 60.0)
			await _wait(&"archer_b3", 1, 6.0)
			var k := 1.0 + A.TR_FAR if with and far else 1.0
			var what := "%s card, %s" % ["with" if with else "no", "250 px away" if far else "190 px away"]
			_ck(ID, "%s: first shot" % what, B1 * k, _mult(&"archer_b1", 0))
			_ck(ID, "%s: third shot" % what, B3 * k, _mult(&"archer_b3", 0))
			await _press(&"skill")
			await _wait(&"archer_pierce", 1, 2.0)
			_ck(ID, "%s: skill" % what, SKILL * k, _mult(&"archer_pierce", 0))


## 20 % -> 35 % for every body behind it, five times at most.
func _thread() -> void:
	const ID := "trait:archer:thread"
	for with: bool in [false, true]:
		await _fresh(&"archer")
		if with:
			_take(ID)
		await _row(7, 110.0, 50.0)
		await _wait(&"archer_b1", 7, 6.0)
		var up := 0.35 if with else 0.20
		for i in 7:
			_ck(ID, "%s card: body with %d behind the arrow" % ["with" if with else "no", i], B1 * (1.0 + up * float(mini(i, 5))), _mult(&"archer_b1", i))


## The third arrow is followed by another, 0.1 s later, half as hard.
func _twin() -> void:
	const ID := "trait:archer:twin"
	for with: bool in [false, true]:
		await _fresh(&"archer")
		if with:
			_take(ID)
		await _row(1, 150.0, 60.0)
		await _wait(&"archer_b3", 1, 6.0)
		await _sec(0.3)
		var l := _of(&"archer_b3")
		_ck(ID, "%s card: hits of one third shot" % ("with" if with else "no"), 2.0 if with else 1.0, float(l.size()))
		_ck(ID, "%s card: first and second shots stay single" % ("with" if with else "no"), 2.0, float(_first_run(&"archer_b1") + _first_run(&"archer_b2")))
		if with and l.size() >= 2:
			_ck(ID, "the second one's damage", B3 * 0.5, float(l[1].amount) / _p.atk())
			_ck(ID, "seconds behind the first", 0.1, float(l[1].t) - float(l[0].t), 0.025)


## Hits with this tag before the first third shot.
func _first_run(tag: StringName) -> int:
	var n := 0
	for h in _hits:
		if h.tag == &"archer_b3":
			break
		n += 1 if h.tag == tag else 0
	return n


## The third arrow slows by 35 % for 1.5 s; the other two do not.
func _pin() -> void:
	const ID := "trait:archer:pin"
	for with: bool in [false, true]:
		await _fresh(&"archer")
		if with:
			_take(ID)
		await _row(1, 150.0, 60.0)
		_p.combo_step = 0
		await _wait(&"archer_b3", 1, 6.0)
		var h3 := _of(&"archer_b3")[0]
		_ck(ID, "%s card: speed left after the third shot" % ("with" if with else "no"), 0.65 if with else 1.0, h3.slow)
		_ck(ID, "%s card: speed left after the first shot" % ("with" if with else "no"), 1.0, _of(&"archer_b1")[0].slow)
		if with:
			_ck(ID, "seconds", 1.5, h3.slow_t)
			_p.cancel_action()
			_pin_hero = false                        # out of reach: no further arrow renews it
			_p.position = HOME + Vector2(0.0, 1200.0)
			var e := _held[0]
			var t0 := G.t
			while e.speed_mul() < 1.0 and G.t - t0 < 3.0:
				_p.position = HOME + Vector2(0.0, 1200.0)
				await _frames(1)
			_ck(ID, "seconds until it walks normally", 1.5, G.t - t0, 0.08)


## A body within a third of the reach (133 px) is pushed by every basic; one further off is not.
func _push() -> void:
	const ID := "trait:archer:push"
	for with: bool in [false, true]:
		for near: bool in [true, false]:
			await _fresh(&"archer")
			if with:
				_take(ID)
			await _row(1, 110.0 if near else 230.0, 60.0)
			await _wait(&"archer_b1", 1, 6.0)
			var h := _of(&"archer_b1")[0]
			var e := _held[0]
			var px := pow(float(h.push), 2.0) / (2.0 * Actor.KNOCK_DECEL)
			var want := 40.0 * clampf(20.0 / e.radius, 0.6, 1.2) if with and near else 0.0
			_ck(ID, "%s card, %s: px of push" % ["with" if with else "no", "110 px away" if near else "230 px away"], want, px, 0.02)


## The standing bonus stays 1 s after the first step.
func _walk() -> void:
	const ID := "trait:archer:walk"
	for with: bool in [false, true]:
		await _fresh(&"archer")
		if with:
			_take(ID)
		await _row(1, 200.0, 60.0)
		_pin_hero = false
		Pad.set_touch_stick(Vector2(1.0, 0.0), true)
		var t := 0.0
		var from := G.t                      # the game's clock: a hit's short freeze stops it for the card as well
		while _p.stats.get_stat(&"aspd") > 1.2 and t < 3.0:
			await _frames(1)
			t = G.t - from
			if _p.position.x > 150.0:
				Pad.set_touch_stick(Vector2(-1.0, 0.0), true)
		_ck(ID, "%s card: seconds of walking it lasts" % ("with" if with else "no"), 1.0 if with else 0.03, t, 0.05)
		if with:
			await _sec(1.5)
			_ck(ID, "still walking: attack speed", 1.0, _p.stats.get_stat(&"aspd"))


## One arrow of the skill through three bodies gives 3 s back.
func _row3() -> void:
	const ID := "trait:archer:row"
	for with: bool in [false, true]:
		for n: int in [3, 2]:
			await _fresh(&"archer")
			if with:
				_take(ID)
			await _row(n, 140.0, 70.0)
			await _press(&"skill")
			await _wait(&"archer_pierce", n, 2.0)
			await _frames(2)
			var left := _p.cd_skill.ready_at - (_p.cd_skill.min_ready_at - 3.6)
			_ck(ID, "%s card, %d in the row: whole cooldown" % ["with" if with else "no", n], 6.0 if with and n >= 3 else 9.0, left, 0.02)
	# awakened: three arrows into one body are not three bodies
	await _fresh(&"archer")
	_take(ID)
	_p.job.awaken(_p)
	_p.awakened = true
	await _row(1, 150.0, 60.0)
	await _press(&"skill")
	await _wait(&"archer_pierce", 3, 3.0)
	_ck(ID, "awakened, one body hit three times: whole cooldown", 9.0, _p.cd_skill.ready_at - (_p.cd_skill.min_ready_at - 3.6), 0.02)


# ---- the archer as the sub job, on a melee job -----------------------------------------------------------------

func _leg_still() -> void:
	const ID := "legacy:archer:still"
	for with: bool in [false, true]:
		await _fresh(&"chain")
		if with:
			_take(ID)
		var base: float = _p.stats.base[&"aspd"]
		await _row(1, 80.0, 60.0)
		_ck(ID, "%s card, standing: attack speed" % ("with" if with else "no"), base * (1.2 if with else 1.0), _p.stats.get_stat(&"aspd"))
		if not with:
			continue
		_pin_hero = false
		Pad.set_touch_stick(Vector2(1.0, 0.0), true)
		await _sec(0.2)
		_ck(ID, "with card, walking: attack speed", base, _p.stats.get_stat(&"aspd"))
		_held.clear()
		_w.clear_all()                       # nothing to hit: no lunge moves the feet
		await _frames(2)
		Pad.set_touch_stick(Vector2.ZERO, false)
		var t := 0.0
		while _p.stats.get_stat(&"aspd") < base * 1.1 and t < 2.0:
			await _frames(1)
			t += 1.0 / 60.0
		_ck(ID, "seconds of standing until it comes", 0.6, t, 0.14)


func _leg_shot() -> void:
	const ID := "legacy:archer:shot"
	for with: bool in [false, true]:
		await _fresh(&"chain")
		if with:
			_take(ID)
		await _row(3, 70.0, 80.0)
		_clear_rec()
		_p.vars[&"n"] = 0
		var t := 0.0
		while _swings < 12 and t < 20.0:
			await _frames(1)
			t += 1.0 / 60.0
		await _sec(0.6)
		var l := _of(&"archer_leg")
		var on_first := 0
		for h in l:
			on_first += 1 if h.e == _held[0] else 0
		print("CHECK info %s: %d swings, %d arrows" % [ID, _swings, on_first])
		_ck(ID, "%s card: arrows of 12 swings" % ("with" if with else "no"), 3.0 if with else 0.0, float(on_first))
		if with and not l.is_empty():
			_ck(ID, "damage", 0.7, _mult(&"archer_leg", 0))
			_ck(ID, "damage, second in the row", 0.7 * 1.2, _mult(&"archer_leg", 1))
			_ck(ID, "it is a proc (starts no other card)", 1.0, 1.0 if l[0].src == &"proc" else 0.0)


func _leg_pierce() -> void:
	const ID := "legacy:archer:pierce"
	await _fresh(&"chain")
	_ck(ID, "no card: a second skill button", 0.0, 0.0 if _p.sub_skill.is_empty() else 1.0)
	_take(ID)
	await _row(3, 90.0, 80.0)
	await _press(&"sub")
	_ck(ID, "cooldown", 12.0, _p.cd_sub.total)
	await _wait(&"archer_sub", 3, 2.0)
	for i in 3:
		_ck(ID, "damage, body %d" % (i + 1), A.LEG_SUB_MULT * (1.0 + 0.2 * float(i)), _mult(&"archer_sub", i))
	await _fresh(&"chain")
	_take(ID)
	await _press(&"sub")
	await _frames(4)
	_ck(ID, "nobody there: the button is not spent", 0.0, _p.cd_sub.left())
