extends RefCounted
## One awakened ELEMENT of the 마법사 (불, 얼음, 번개 ...): the base every form script extends.
## mage.gd owns the casting, the bolts in flight, the trait's counting, the costume's bones and the
## awakening's shared part (the heal, the skill swap); a form only ANSWERS THE QUESTIONS BELOW. Every
## answer has a default, so a new element overrides what it changes and nothing else.
## Load with preload / load — no class_name. The whole recipe for a new element is at the top of mage.gd.
##
## Colour rules a form must keep (BRIEF_MAGE §3 and its addendum): its accent is never within 40° of
## Pal.DANGER's hue (nothing between hue 317 and 37) and is measured against DANGER for colour-blind
## sight too (core/pal.gd has the numbers); nothing FILLED waits on the ground (a mark that waits is a
## thin outline in the accent, drawn inside G.fx.custom(fn, life, true)). Only fire may sit at GOLD's
## hue, and it pays for it: its colour is never a number, a text, a pip on an enemy, a disc or a star.
## THE ELEMENTS ARE TOLD APART BY SHAPE (a grey screenshot must be enough): fire = licking tongues,
## ice = hard straight-edged facets, lightning = thin jagged lines that are gone at once.

## What a bolt is (the `kind` of mage_bolts.gd).
const K_SMALL := 0                   # the first two throws of the combo
const K_BIG := 1                     # the third
const K_ECHO := 2                    # 메아리: the trait's extra bolt (its damage is a &"proc")
const STAFF_UP := 40.0                # px of shaft above the hand (the staff's head sits there)

# --- facts: set them in _init() ---------------------------------------------------------------------------
var accent: Color = Pal.MAGE          # the element's ONE colour (thin lines read: contrast >= 2.5 on white)
var accent_b: Color = Pal.MAGE_B      # its pale sibling: flat cores only, never a hairline
var skill_label: String = ""          # the awakened skill's NAME
var skill_icon: StringName = &""      # ... and its picture (src/ui/skill_icons.gd)
var skill_cd: float = 8.0
var gain: Dictionary = {"atk": 0.20, "aspd": 0.10}        # what it adds to his stats (as Job.awake_gain)
var heal: float = 0.35                # share of max health given back once (0.30 - 0.40)
var bolt_speed: float = 1.0           # × the mage's bolt speed
var bolt_turn: float = 1.0            # × how hard a bolt bends toward its target
var basic_tempo: float = 1.0          # × the length of the three throws (< 1 = a faster hand)

# --- state mage.gd keeps for the form ---------------------------------------------------------------------
var stance: PackedFloat32Array = Rig.STANCE   # the mage's stance (given by setup(): build clips on it)
# 전용 증강 that reach into a form (mage.gd sets them; 0 / false without the card):
const AGAIN_WAIT := 0.2               # ... its mark comes this long after the first blow: they are thrown by then
var again: float = 0.0                # 마법 한 번 더: the skill comes a second time with this share of itself
var walk: float = 0.0                 # 걸으면서 스킬: the share of his speed he keeps while he casts
var lit: float = 0.0                  # 0 → 1: the costume has changed (the cinematic sets it at its turn)


## Called once, right after the form is created. Build poses / clips here.
func setup(base_stance: PackedFloat32Array) -> void:
	stance = base_stance


## The element's own base-stat bumps (`gain`). mage.gd then heals `heal`, swaps the skill and resets its cooldown.
func awaken_stats(p: Player) -> void:
	Job.add_gain(p, gain)


## What this element does, as rows [label, value] for the mage's facts() (made of its constants, see job.gd).
func facts() -> Array:
	return []


## Every world step while the form is awake (damage over time, timers). No allocations.
func tick(_p: Player, _dt: float) -> void:
	pass


## What a run that is left and taken up again has to go on with (plain data, FightSave.take / give).
func keep() -> Dictionary:
	return {}


func take_back(_d: Variant) -> void:
	pass


## A bolt of `kind` touched `e` at ground point `at`. Deal its damage (`mult` × ATK; `src` is &"basic"
## for a throw, &"proc" for the echo; `sid` the throw's swing id, 0 for the echo) and whatever the
## element adds. Return 1 when the bolt is spent, 0 to let it fly on through that body, -1 when the
## element leaves this bolt alone (mage.gd then deals the plain one).
func bolt_hit(_p: Player, _kind: int, _e: Enemy, _at: Vector2, _dir: Vector2, _sid: int, _mult: float, _src: StringName) -> int:
	return -1                         # -1 = not handled: mage.gd deals the plain bolt


## 메아리 is due on `tgt` (`mult` × ATK, a &"proc"). True = the element delivered it its own way (it
## dealt the hit itself); false = mage.gd throws the echo bolt, which then comes to bolt_hit as K_ECHO.
func echo(_p: Player, _tgt: Enemy, _mult: float) -> bool:
	return false


## 전용 증강 가까운 적 밀치기: `list` was just thrown back from him; what the element leaves on them.
func shove(_p: Player, _list: Array[Enemy]) -> void:
	pass


## The opening: the staff's foot has come down on the floor at `at`. True = the element has answered.
func fx_open(_p: Player, _at: Vector2) -> bool:
	return false


## ... and what that looks like (`r` = how far it reached). False = mage.gd's own.
func fx_shove(_p: Player, _r: float) -> bool:
	return false


## A bolt ran out of reach at `at` without touching anybody (a puff, nothing else).
func bolt_end(_kind: int, _at: Vector2, _dir: Vector2) -> void:
	pass


## Draw one flying bolt (already lifted to its height). False = mage.gd draws the plain one.
func draw_bolt(_ci: CanvasItem, _kind: int, _at: Vector2, _dir: Vector2, _age: float, _id: int) -> bool:
	return false


## True while the element keeps something on enemies that draw_marks() must show.
func has_marks() -> bool:
	return false


## Drawn every frame by the bolt node, above the figures: what the element leaves ON enemies. Loop
## G.world.enemies and read the status from the enemy itself (Enemy.stack_n ...): never keep a list.
func draw_marks(_ci: CanvasItem) -> void:
	pass


## The flash at the staff's head as a bolt of `kind` leaves it.
func fx_cast(_p: Player, _kind: int, _at: Vector2, _dir: Vector2) -> bool:
	return false


## The awakened skill's action ({} = mage.gd's own skill stays).
func skill(_p: Player) -> Dictionary:
	return {}


## The way a drawing that STANDS is turned: to face left it needs this AND "flip" ("flip" alone puts it on its head).
static func _way(left: bool) -> Vector2:
	return Vector2.LEFT if left else Vector2.RIGHT


## The awakening's cinematic: start it (p.start_action) and return its length in seconds. Set `lit`
## to 1 at the beat where the costume changes. Give the camera back in its on_end.
func cinematic(_p: Player) -> float:
	lit = 1.0
	return 0.0


## COSTUME. mage.gd draws the hat and the staff; a form recolours the hat's band (`accent`), replaces
## the staff's head and may add ONE more cue on the hat.
##   draw_staff_head: `at` = the top of the shaft, `d` = unit vector along the staff, `s` = figure scale,
##                    `charge` 0..1 = the big throw gathering. False = the plain orb.
func draw_staff_head(_ci: CanvasItem, _at: Vector2, _d: Vector2, _s: float, _charge: float) -> bool:
	return false


##   draw_hat_cue: `tip` = the hat's tip, `back` = unit vector the tip points along, `s` = figure scale.
func draw_hat_cue(_ci: CanvasItem, _tip: Vector2, _back: Vector2, _s: float) -> void:
	pass


## The win gesture: what the element puts over his open palm, `at` = where it floats, `k` = its size (0..1, it
## overshoots a little). False = the plain mage's light.
func draw_palm(_ci: CanvasItem, _at: Vector2, _k: float) -> bool:
	return false


# --- shared tools ---------------------------------------------------------------------------------------------

## World position of the top of the staff's shaft (where its head sits) as the hero stands right now.
static func staff_top(p: Player) -> Vector2:
	return p.to_world(p.j.hand(true) + p.j.weapon_dir(true) * (STAFF_UP * p.j.s))


## Where a blast should land: among the enemies within `reach` px of the hero, the one with the most
## enemies within `cluster` px of it (tie: the nearest); nobody → `ahead` px the way he faces.
static func thickest(p: Player, reach: float, cluster: float, ahead: float) -> Vector2:
	var best: Enemy = null
	var best_n := -1
	var best_d := INF
	var list := G.world.enemies
	for e in list:
		if e.dead or not e.targetable:
			continue
		var d := e.position.distance_to(p.position)
		if d - e.radius > reach:
			continue
		var n := 0
		for o in list:
			if not o.dead and o.targetable and o.position.distance_to(e.position) <= cluster:
				n += 1
		if n > best_n or (n == best_n and d < best_d):
			best = e
			best_n = n
			best_d = d
	if best != null:
		return best.position
	var dir := Pad.stick.normalized() if Pad.stick.length() > 0.5 else Vector2(p.facing, 0.0)
	return Mx.clamp_to_rect(p.position + dir * ahead, Cfg.ARENA, Cfg.ARENA_PAD)
