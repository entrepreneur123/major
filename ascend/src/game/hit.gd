class_name Hit
extends RefCounted
## One damage instance. Create a template once per swing / cast, pass it to World.strike_*():
## the world clones it per target, runs hooks, rolls crit, applies damage and feel.
##
## src (who caused it — drives which hooks fire):
##   &"basic"   basic-attack hits        → hooks: pre_hit, basic_hit, hit, crit, kill (+ lifesteal)
##   &"skill"   main-job skill           → pre_hit, hit, crit, kill (+ lifesteal)
##   &"sub"     sub-job legacy skill     → same as skill
##   &"dash"    dash damage              → same as skill
##   &"proc"    damage spawned by a trait / augment (낙인 폭발, 유폭, 벼락 ...) → hit, crit, kill only.
##              Listeners that spawn damage must ignore procs (no chains) unless designed to chain.
##   &"summon"  orbiting blades etc.     → like proc
##   &"dot"     damage over time         → like proc, never flinches, no feel
##   &"enemy"   damage dealt TO the player

var src: StringName = &"basic"
var mult: float = 1.0            # × attacker ATK
var flat: float = 0.0            # + flat damage
var feel: StringName = &"light"  # Feel.TABLE key: the class of the hit (freeze, blink, burst, kick, sound)
var knock: float = -1.0          # knockback slide in px (-1 = take from the feel table)
var launch: float = 0.0          # apex height px for a pop-up (0 = none)
var stun: float = 0.0            # seconds
var dir: Vector2 = Vector2.ZERO  # knockback direction; ZERO = away from `origin`
var origin: Vector2 = Vector2.ZERO
var can_crit: bool = true
var force_crit: bool = false
var crit_dmg_add: float = 0.0
var explosion: bool = false      # 해적 점화 etc. react to this
var echo: bool = false           # a repeat of another hit (잔영, 쌍격): never echoed again
var melee: bool = true
var swing_id: int = 0            # same for every target of one basic swing
var cast_id: int = 0             # same for every hit of one skill cast
var no_flinch: bool = false
var silent: bool = false         # no feel at all (ticks: see quiet())
var settled: bool = false        # a share of a blow this very enemy has just taken: what he takes off a blow is off already
var tag: StringName = &""        # free-form id (which move), for hooks that care
var accent: Color = Color(0, 0, 0, 0)  # colour of the impact drawing (alpha 0 = the default dark)
var extra: Dictionary = {}       # free-form payload for job code
var by: StringName = &""         # the card this blow is due to, where src and tag cannot say it (Tally)

# --- results (filled by the world) ---
var target: Node2D = null
var amount: float = 0.0
var crit: bool = false
var killed: bool = false
var blocked: bool = false        # reduced by a guard


static func make(source: StringName, multiplier: float, feel_id: StringName = &"light") -> Hit:
	var h := Hit.new()
	h.src = source
	h.mult = multiplier
	h.feel = feel_id
	h.by = Tally.scope
	return h


func clone() -> Hit:
	var h := Hit.new()
	h.src = src
	h.mult = mult
	h.flat = flat
	h.feel = feel
	h.knock = knock
	h.launch = launch
	h.stun = stun
	h.dir = dir
	h.origin = origin
	h.can_crit = can_crit
	h.force_crit = force_crit
	h.crit_dmg_add = crit_dmg_add
	h.explosion = explosion
	h.echo = echo
	h.melee = melee
	h.swing_id = swing_id
	h.cast_id = cast_id
	h.no_flinch = no_flinch
	h.silent = silent
	h.settled = settled
	h.tag = tag
	h.accent = accent
	h.extra = extra
	h.by = by
	return h


## A tick of something that goes on by itself (a burn, a poison): the body does not answer it, no guard is spent on it.
func quiet() -> bool:
	return src == &"dot" or silent


## Direct player damage: these lifesteal and trigger "on hit" augments.
func is_direct() -> bool:
	return src == &"basic" or src == &"skill" or src == &"sub" or src == &"dash"


# Fluent setters so templates read as one line.
func with_knock(k: float, launch_h: float = 0.0) -> Hit:
	knock = k
	launch = launch_h
	return self

func with_dir(d: Vector2) -> Hit:
	dir = d
	return self

func with_origin(o: Vector2) -> Hit:
	origin = o
	return self

func as_explosion() -> Hit:
	explosion = true
	melee = false
	return self

func with_tag(t: StringName) -> Hit:
	tag = t
	return self

func with_stun(s: float) -> Hit:
	stun = s
	return self

func with_by(card: StringName) -> Hit:
	by = card
	return self

## Draw this hit's impact in a job accent (Pal.NINJA ...) instead of the default dark.
func with_accent(c: Color) -> Hit:
	accent = c
	return self
