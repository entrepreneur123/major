class_name Growth
## The growth layer between the stat sheet and the fight.
##
## What it does (all through the player's hooks, owner &"growth"):
##   - applies the stats the hit pipeline does not read itself:
##       proc_dmg   × damage of every &"proc" / &"summon" / &"dot" hit (traits, prisms, blades)
##       big_dmg    × damage dealt to elites and bosses
##       kill_heal  heal that fraction of max HP on every takedown (at most 1 % max HP per second)
##       kill_cdr   give that many seconds of skill / sub-skill cooldown back on every takedown
##   - emits &"takedown"(e: Enemy) on the player: a kill, or a boss losing another 8 % of its max HP.
##     Everything "per kill" in the growth system listens to it, so it keeps working in boss fights.
##   - keeps the run's damage meter (what the build really deals: basic / skill / proc / dash / crit),
##     halved at every stage start so it follows the build as it changes. The Deck reads it through
##     fit() to lean hands toward the build.
##   - shows stat picks: each stat that cards have raised gets a small cue on the action it improves,
##     in four steps (0 none, 1 from the first card, 2 from about two 희귀 cards, 3 from about four:
##     +4 % / +18 % / +38 % of an attack-sized stat, see _rank and _levels). See the LOOK section.
##
## attach(p) is idempotent and cheap; the Deck calls it before every hand and every pick. Job changes
## keep the hooks; the Director's run reset clears them together with p.vars.
##
## Rules it relies on: a Hit passed to World.hit_one() is a fresh object (true for every caller today),
## and a repeat that carries its damage as flat with mult 0 (쌍격) is not scaled for big enemies twice.

const OWNER := &"growth"
const BOSS_STEP := 0.08             # a boss losing this much of its max HP counts as one takedown
const BOSS_STEPS_PER_HIT := 3       # one hit never counts as more than this many
const HEAL_PER_SEC := 0.01          # kill_heal budget: fraction of max HP per second
const DECAY := 0.5                  # the meter keeps this much of itself at every stage start
const METER_MIN := 30.0             # damage (in ATK) the meter needs before it says anything
const KEPT: Array[StringName] = [&"basic", &"skill", &"proc", &"dash", &"crit", &"big", &"total", &"hurt", &"takedowns", &"swings",
	&"heal_sec", &"heal_used"]          # (a run taken up again: Player.keep)
const FIT_UNKNOWN := 0.3
const FIT_MARK := 0.6               # a card whose fit is at least this fits the build

## Build words used by cards ("build") and by fit().
const BUILD_BASIC := "평타"
const BUILD_CRIT := "치명"
const BUILD_SKILL := "스킬"
const BUILD_PROC := "특성"
const BUILD_BIG := "강적"
const BUILD_TANK := "생존"
const BUILD_MOVE := "기동"


class State:
	var basic: float = 0.0
	var skill: float = 0.0
	var proc: float = 0.0
	var dash: float = 0.0
	var crit: float = 0.0
	var big: float = 0.0
	var total: float = 0.0
	var takedowns: int = 0
	var hurt: float = 0.0            # damage taken, in max-HP fractions (decays with the meter)
	var boss_acc: Dictionary = {}    # boss instance id -> damage counted toward its next step
	var heal_sec: int = -1
	var heal_used: float = 0.0
	var mods_n: int = -1             # stats.mods.size() the levels below were computed for
	var lv_atk: int = 0
	var lv_aspd: int = 0
	var lv_crit: int = 0
	var lv_area: int = 0
	var lv_skill: int = 0
	var lv_proc: int = 0
	var lv_big: int = 0
	var lv_def: int = 0
	var lv_move: int = 0
	var lv_heal: int = 0
	var lv_chain: int = 0
	var swings: int = 0
	var cue_at: Dictionary = {}      # cue id -> world time it may show again
	var fx_frame: int = -1
	var fx_n: int = 0


static func attach(p: Player) -> State:
	var cur: Variant = p.vars.get(&"growth")
	if cur is State:
		return cur as State
	var st := State.new()
	p.vars[&"growth"] = st
	var on_pre := func(h: Hit, e: Enemy) -> void:
		_scale(p, h, e)
	var on_hit := func(h: Hit, e: Enemy) -> void:
		_on_hit(p, st, h, e)
	var on_kill := func(_h: Hit, e: Enemy) -> void:
		_takedown(p, st, e)
	var on_crit := func(h: Hit, e: Enemy) -> void:
		if st.lv_crit > 0 and h.is_direct() and _budget(st, 2):
			_fx_keen(e, h, st.lv_crit)
	var on_connect := func(h: Hit, e: Enemy) -> void:
		_levels(p, st)
		if st.lv_atk > 0:
			_fx_heavy(e, h, st.lv_atk)
		if st.lv_area > 0 and _cue(st, &"reach", 0.3):
			_fx_reach(p, st.lv_area)
	var on_swing := func(_swing_id: int, _tag: StringName) -> void:
		_levels(p, st)
		st.swings += 1
		if st.lv_aspd >= 2 or (st.lv_aspd == 1 and st.swings % 2 == 0):
			_fx_afterimage(p, st.lv_aspd)
	var on_skill := func(_kind: StringName) -> void:
		_levels(p, st)
		if st.lv_skill > 0:
			_fx_cast(p, st.lv_skill)
	# 질풍 shows where it works (there is no dash): the first strides of a run, and of a reversal,
	# tear a streak. `run` = [was at speed, the direction of that run].
	var run := [false, Vector2.ZERO]
	var on_run := func(_dt: float) -> void:
		if st.lv_move <= 0:
			return
		var v := p.vel
		var top := p.stats.get_stat(&"move")
		var fast := v.length_squared() > top * top * 0.64
		var was: bool = run[0]
		var prev: Vector2 = run[1]
		if fast and (not was or v.dot(prev) < 0.0) and _cue(st, &"gale", 0.6):
			_fx_gale(p, v.normalized(), st.lv_move)
		if fast:
			run[1] = v
		run[0] = fast
	var on_hurt := func(h: Hit) -> void:
		st.hurt += h.amount / maxf(p.max_hp, 1.0)
		_levels(p, st)
		if st.lv_def > 0:
			_fx_deflect(p, h, st.lv_def)
	var on_stage := func(_stage: int) -> void:
		st.basic *= DECAY
		st.skill *= DECAY
		st.proc *= DECAY
		st.dash *= DECAY
		st.crit *= DECAY
		st.big *= DECAY
		st.total *= DECAY
		st.hurt *= DECAY
		st.boss_acc.clear()
		st.cue_at.clear()
	p.on(&"pre_hit", on_pre, OWNER)
	p.on(&"hit", on_hit, OWNER)
	p.on(&"kill", on_kill, OWNER)
	p.on(&"crit", on_crit, OWNER)
	p.on(&"basic_connect", on_connect, OWNER)
	p.on(&"basic_swing", on_swing, OWNER)
	p.on(&"skill", on_skill, OWNER)
	p.on(&"update", on_run, OWNER)
	p.on(&"hurt", on_hurt, OWNER)
	p.on(&"stage_start", on_stage, OWNER)
	p.keep(&"growth", func() -> Dictionary:
		var d := FightSave.take(st, KEPT)
		d["boss"] = FightSave.nums(st.boss_acc)
		return d, func(d: Dictionary) -> void:
		FightSave.give(d, st, KEPT)
		st.boss_acc = FightSave.ids(d.get("boss", {})))
	return st


## How many cards of one stat the player holds (prism riders do not count).
static func card_count(p: Player, stat: StringName) -> int:
	var n := 0
	for m in p.stats.mods:
		if m.stat == stat and m.kind == "card" and String(m.id).begins_with("card_"):
			n += 1
	return n


## The pick itself, at the moment it is applied. kind: "stat" | "prism" | "legacy" | "job".
static func picked(p: Player, kind: String, tier: int) -> void:
	var st := attach(p)
	st.mods_n = -1
	_levels(p, st)
	if G.fx != null and p.world != null:
		_fx_pick(p, kind, tier)


## 0 .. 1: how much the build named `build` is what this run is doing right now.
static func fit(p: Player, build: String) -> float:
	var st := attach(p)
	if build == "":
		return FIT_UNKNOWN
	if build == BUILD_TANK:
		return clampf((st.hurt - 0.25) / 0.9, 0.0, 1.0)
	if build == BUILD_MOVE:
		return 0.25
	if st.total < METER_MIN * maxf(p.atk(), 1.0):
		return FIT_UNKNOWN
	match build:
		BUILD_BASIC:
			return clampf((st.basic / st.total - 0.3) / 0.4, 0.0, 1.0)
		BUILD_CRIT:
			return clampf((st.crit / st.total - 0.1) / 0.4, 0.0, 1.0)
		BUILD_SKILL:
			return clampf((st.skill / st.total - 0.1) / 0.3, 0.0, 1.0)
		BUILD_PROC:
			return clampf((st.proc / st.total - 0.15) / 0.35, 0.0, 1.0)
		BUILD_BIG:
			return clampf(st.big / st.total / 0.5, 0.2, 1.0)
	return FIT_UNKNOWN


## The meter as plain numbers (tests, the result screen): shares of the damage dealt, 0 .. 1.
static func summary(p: Player) -> Dictionary:
	var st := attach(p)
	var t := maxf(st.total, 0.001)
	return {
		"basic": st.basic / t, "skill": st.skill / t, "proc": st.proc / t, "dash": st.dash / t, "crit": st.crit / t,
		"big": st.big / t, "total": st.total, "takedowns": st.takedowns, "hurt": st.hurt,
	}


# --- rules ----------------------------------------------------------------------------------------------

static func _scale(p: Player, h: Hit, e: Enemy) -> void:
	if h.src == &"proc" or h.src == &"summon" or h.src == &"dot":
		var k := p.stats.get_stat(&"proc_dmg")
		if k != 1.0:
			h.mult *= k
			h.flat *= k
	if e.big() and not (h.echo and h.mult == 0.0):
		var b := p.stats.get_stat(&"big_dmg")
		if b != 1.0:
			h.mult *= b
			h.flat *= b


static func _on_hit(p: Player, st: State, h: Hit, e: Enemy) -> void:
	var a := h.amount
	st.total += a
	match h.src:
		&"basic":
			st.basic += a
		&"skill", &"sub":
			st.skill += a
		&"dash":
			st.dash += a
		_:
			st.proc += a
	if h.crit:
		st.crit += a
	var big := e.big()
	if big:
		st.big += a
		if st.lv_big > 0 and h.is_direct() and _cue(st, &"hunt", 0.14):
			_fx_hunt(p, e, h, st.lv_big)
	elif st.lv_proc > 0 and not h.is_direct() and h.src != &"dot" and _budget(st, 3):
		_fx_after(p, e, st.lv_proc)
	if e.leads() and not e.dead:
		var key := e.get_instance_id()
		var acc: float = float(st.boss_acc.get(key, 0.0)) + a
		var chunk := maxf(e.max_hp * BOSS_STEP, 1.0)
		var n := 0
		while acc >= chunk and n < BOSS_STEPS_PER_HIT:
			acc -= chunk
			n += 1
		st.boss_acc[key] = minf(acc, chunk)
		for i in n:
			_takedown(p, st, e)


static func _takedown(p: Player, st: State, e: Enemy) -> void:
	st.takedowns += 1
	if p.dead:
		return
	var mend := p.stats.get_stat(&"kill_heal")
	if mend > 0.0 and p.hp < p.max_hp:
		var sec := int(G.t)
		if sec != st.heal_sec:
			st.heal_sec = sec
			st.heal_used = 0.0
		var room := p.max_hp * HEAL_PER_SEC - st.heal_used
		if room > 0.0:
			var got := p.heal(minf(p.max_hp * mend, room), false)
			st.heal_used += got
			if got > 0.0 and _cue(st, &"drain", 0.12):
				_fx_drain(p, e, st.lv_heal)
	var back := p.stats.get_stat(&"kill_cdr")
	if back > 0.0:
		var was := p.cd_skill.ready() and (p.sub_skill.is_empty() or p.cd_sub.ready())
		if not was:
			p.cd_skill.refund(back)
			if not p.sub_skill.is_empty():
				p.cd_sub.refund(back)
			if _cue(st, &"chain", 0.12):
				_fx_chain(p, e, st.lv_chain, p.cd_skill.ready())
	p.emit1(&"takedown", e)


static func _rank(gain: float) -> int:
	if gain < 0.04:
		return 0
	if gain < 0.18:
		return 1
	return 2 if gain < 0.38 else 3


## Cue levels follow what CARDS have added (not buffs, not the job).
static func _levels(p: Player, st: State) -> void:
	var s := p.stats
	if st.mods_n == s.mods.size():
		return
	st.mods_n = s.mods.size()
	st.lv_atk = _rank(s.card_gain(&"atk"))
	st.lv_aspd = _rank(s.card_gain(&"aspd"))
	st.lv_crit = _rank(s.card_gain(&"crit") * 1.1)
	st.lv_area = _rank(s.card_gain(&"area"))
	st.lv_skill = _rank(s.card_gain(&"skill_dmg") * 0.45)
	st.lv_proc = _rank(s.card_gain(&"proc_dmg") * 0.45)
	st.lv_big = _rank(s.card_gain(&"big_dmg") * 0.45)
	st.lv_def = _rank(s.card_gain(&"def") * 1.1)
	st.lv_move = _rank(s.card_gain(&"move") * 1.3)
	st.lv_heal = _rank(s.card_gain(&"kill_heal") * 75.0)
	st.lv_chain = _rank(s.card_gain(&"kill_cdr") * 0.22)


## True at most once per `gap` world seconds for each cue id.
static func _cue(st: State, id: StringName, gap: float) -> bool:
	if G.t < float(st.cue_at.get(id, -1.0)):
		return false
	st.cue_at[id] = G.t + gap
	return true


## True for the first `cap` budgeted cues of a frame.
static func _budget(st: State, cap: int) -> bool:
	if st.fx_frame != G.frame:
		st.fx_frame = G.frame
		st.fx_n = 0
	st.fx_n += 1
	return st.fx_n <= cap


# ======== LOOK ========
# The visible side of stat picks. Everything below only calls the effects kit (G.fx.*) with Pal colours;
# the art pass may restyle any of it without touching the rules above. Counts are bounded: one cue per
# swing / cast / run start, and the per-hit ones go through _budget() or _cue().

static var B_RISE := Brush.art(&"prisms", &"b_rise")
static var B_HEAVY := Brush.art(&"prisms", &"b_heavy")
static var B_BITE := Brush.art(&"prisms", &"b_bite")
static var B_STREAK := Brush.art(&"base", &"streak")
static var B_CUT := Brush.art(&"base", &"cut")
static var B_CHIP := Brush.art(&"base", &"chip")
static var B_MISS := Brush.art(&"base", &"miss")


static func _job_col(p: Player) -> Color:
	return p.job_accent()


## A card was just taken (tier 0 일반 | 1 희귀 | 2 영웅; prisms / legacies / jobs pass 0): strokes go up round him.
static func _fx_pick(p: Player, kind: String, tier: int) -> void:
	if kind != "stat":
		return
	var col := Pal.MID if tier == 0 else (_job_col(p) if tier == 1 else Pal.GOLD)
	G.fx.play(B_RISE, p.position, Vector2.RIGHT, 36.0 + 8.0 * tier, 0.26, {"col": col, "under": true, "follow": p})
	if tier == 2:
		G.fx.play(B_RISE, p.position, Vector2.RIGHT, 27.0, 0.32, {"col": col, "flip": true, "under": true, "follow": p})
		G.fx.zoom_punch(0.05)


## 강격: the first target of a basic swing takes a visibly heavier blow: the brush is pressed down on it.
static func _fx_heavy(e: Enemy, h: Hit, lv: int) -> void:
	var d := h.dir if h.dir != Vector2.ZERO else (e.position - h.origin).normalized()
	G.fx.play(B_HEAVY, e.chest(), d, 14.0 + 5.0 * lv, 0.11, {"col": G.player.job_accent() if is_instance_valid(G.player) else Pal.MID})
	G.fx.shake(0.04 * lv, 0.6)


## 신속: swings leave an afterimage.
static func _fx_afterimage(p: Player, lv: int) -> void:
	G.fx.ghost(p, 0.12 + 0.04 * lv, _job_col(p), 0.16 + 0.05 * lv)


## 예리: a crit leaves a gold cut through the body.
static func _fx_keen(e: Enemy, h: Hit, lv: int) -> void:
	var at := e.chest()
	var d := h.dir if h.dir != Vector2.ZERO else (e.position - h.origin).normalized()
	var n := d.orthogonal().rotated(0.5) * (34.0 + 14.0 * lv)
	G.fx.play_line(B_CUT, at - n, at + n, 5.0 + 1.5 * lv, 0.14, {"col": Pal.CRIT})


## 파동: the brush runs along the floor as far as the blows reach now.
static func _fx_reach(p: Player, lv: int) -> void:
	var r := 64.0 * p.area() * (1.0 + 0.12 * lv)
	var f := float(p.facing)
	G.fx.play_arc(B_STREAK, p.position, r, PI * 0.5 + 1.5 * f, PI * 0.5 - 1.3 * f, 7.0 + 2.0 * lv, 0.2, {"col": _job_col(p), "squash": 0.5, "ground": true})


## 비전: skills are cast with a bigger lift.
static func _fx_cast(p: Player, lv: int) -> void:
	G.fx.play(B_RISE, p.position, Vector2.RIGHT, 30.0 + 7.0 * lv, 0.2, {"col": _job_col(p), "under": true, "follow": p})
	if lv >= 2:
		G.fx.zoom_punch(0.015 * lv)


## 여파: trait and prism hits throw extra chips.
static func _fx_after(p: Player, e: Enemy, lv: int) -> void:
	G.fx.play(B_CHIP, e.chest(), Vector2.from_angle(G.rng_fx.randf() * TAU), 15.0 + 5.0 * lv, 0.18, {"col": _job_col(p)})


## 사냥: direct hits on elites and bosses bite deeper.
static func _fx_hunt(p: Player, e: Enemy, h: Hit, lv: int) -> void:
	var d := h.dir if h.dir != Vector2.ZERO else (e.position - h.origin).normalized()
	G.fx.play(B_BITE, e.chest(), Vector2(1.0, clampf(d.y, -0.6, 0.6)).normalized(), 19.0 + 6.0 * lv, 0.15, {"col": _job_col(p)})


## 철갑: part of a blow glances off.
static func _fx_deflect(p: Player, h: Hit, lv: int) -> void:
	var d := (h.origin - p.position).normalized() if h.origin != Vector2.ZERO else Vector2.UP
	G.fx.play(B_MISS, p.chest() + d * 20.0, d, 17.0 + 5.0 * lv, 0.16, {"col": Pal.MID})


## 흡혈: life runs from the fallen to the hero.
static func _fx_drain(p: Player, e: Enemy, lv: int) -> void:
	G.fx.play_line(B_STREAK, e.chest(), p.chest(), 11.0 + 3.0 * lv, 0.16, {"col": Pal.HEAL})


## 순환: a takedown feeds the skill (ready = that brought it back).
static func _fx_chain(p: Player, e: Enemy, lv: int, ready: bool) -> void:
	G.fx.play_line(B_CUT, e.chest(), p.chest(), 6.0 + 2.0 * lv, 0.12, {"col": _job_col(p)})
	if ready:
		G.fx.play(B_RISE, p.position, Vector2.RIGHT, 24.0, 0.2, {"col": _job_col(p), "under": true, "follow": p})
		Sfx.play(&"ui_ready", 0.5, 1.3)


## 질풍: the first strides of a run tear a streak (longer with every card).
static func _fx_gale(p: Player, dir: Vector2, lv: int) -> void:
	var c := p.chest()
	G.fx.play_line(B_STREAK, c - dir * (70.0 + 30.0 * lv), c + dir * 14.0, 13.0 + 4.0 * lv, 0.16, {"col": _job_col(p), "under": true})
	G.fx.dust(p.position, 2 + 2 * lv)
