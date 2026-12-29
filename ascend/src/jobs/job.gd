class_name Job
extends RefCounted
## Base class and CONTRACT for every job. novice.gd is the reference implementation.
##
## ---- ACTION dictionaries (what basic() / skill() / legacy casts return) --------------------------
##   "id": StringName            unique per move, e.g. &"ninja_b1"
##   "kind": StringName          &"basic" | &"skill" | &"sub" | &"other" | &"win" (win_clip() only; there is NO dodge)
##   "dur": float                seconds (at attack speed 1 when "aspd" is true)
##   "aspd": bool                true = duration is divided by attack speed (basics). Skills: false.
##   "clip": Array               Rig.clip(...) sampled over the action's 0..1 time
##   "pose_fn": Callable         alternative to "clip": func(p: Player, t01: float, out: PackedFloat32Array)
##   "move": float               movement multiplier while acting (0 = rooted). Default 0.2.
##                               BASIC attacks run by themselves (auto-attack), so they must not take
##                               the stick away: use 0.75–1.0 for them. Skills may commit (0–0.4).
##   "legs": bool                FREE LEGS. true = the clip only drives the upper body and the legs keep
##                               standing / running under it; false = the clip owns the whole body.
##                               Default: true when "move" >= 0.5, else false.
##   "aim": String               "auto" (nearest enemy within aim_range, else stick, else facing) — default
##                               "stick" (stick direction, else facing) | "keep" (keep the current aim)
##   "aim_range": float          auto-target radius (default: job.aim_range)
##   "aim_pose": float           0..1 how much the vertical aim bends the weapon arm / torso (default 0.75)
##   "lunge": Dictionary         {"from": 0.05, "to": 0.3, "dist": 40.0, "stop": 38.0}  slide along the aim
##                               between two fractions of the action; stops `stop` px short of the aim target.
##                               A BASIC attack's lunge is skipped while the player holds the stick
##                               (an auto-attack never drags the hero against the thumb).
##   "events": Array             [{"t": 0.3, "fn": func(p: Player) -> void}]  fired once when time passes t (0..1), in order of t
##   "strike_t": float           fraction of the first strike (default: first event)
##   "strikes": Array            SKILLS: the fractions of all its blows (default: only "strike_t"). A run that is left before the
##                               first of them casts the skill again when it is taken up; after that the blows that did not
##                               fall are given back as their share of the wait (Player.owed). [] = it never comes to nothing.
##   "share": float              SKILLS: this action is only the end of a cast and this much of it (default 1.0). It is not cast again.
##   "cancel": float             from this fraction on, the next basic / skill may cancel (default 0.7)
##   "dash_cancel": bool         IGNORED (the dash is gone); old action tables may still carry it
##   "iframes": Array            [from, to] fractions: invulnerable (a skill's own cast, never a dodge)
##   "armor": Array              [from, to] fractions: super armor (no flinch / knockback)
##   "hide": Array               [from, to] fractions: the body is not drawn (blinks)
##   "on_start": Callable        func(p: Player)
##   "on_update": Callable       func(p: Player, t01: float, dt: float)
##   "on_end": Callable          func(p: Player, interrupted: bool)
##
## ---- THE WIN GESTURE (win_clip) ---------------------------------------------------------------------
##   Half a second of character when a round is cleared: something only this job's hero would do with what
##   he holds. The Director plays it in the clear beat (Director._tick_win), once the hero's last swing is
##   over and only while he stands still with time to spare. It is a picture and nothing else: it deals
##   nothing, gives nothing, is not saved, and it never delays the next round. The stick, a skill, a hit, the
##   leap home and a skipped clear beat end it on the spot; Player.start_win() sees to all of that.
##   HOW TO GIVE A JOB ONE. A clip like any other and one line:
##     static var C_WIN: Array = Rig.clip(MY_STANCE, [ ...keys... ])
##     func win_clip() -> Dictionary:
##         return win(&"boxer_win", C_WIN, 0.68, [0.34, 0.72], {"events": [{"t": 0.34, "fn": _ev_win}]})
##   the third number is its length (0.6 - 0.8 s), [from, to] the stretch in which THE pose stands.
##   The keys: 0 .. about 0.2 anticipation (small, the other way) · the pose reached by about 0.35, with a
##   little overshoot · held to about 0.72, about 0.25 s, still drifting (a moving hold) · and back to the
##   stance, so that nothing snaps when it ends (the last key is the bare stance: {"t": 1.0, "p": {}}).
##   Rules of the drawing: it must be told from every other job's by its outline alone; both feet stay on
##   the floor (`"plant"` is on: move the hips with rootX and the feet stay put); the weapon stays in the
##   hand unless putting it away is the point; nothing crosses the face; at most ONE small effect of the
##   kit in the job's accent, at most one soft sound.
##   A prop that does something of its own (a lid that shuts, a pan in the air) is drawn from win_frac(ci),
##   never from a variable that somebody has to reset: when the gesture is cut the prop is simply back.
##   A prop that may be out of his hands when the round ends (a tyre that still rolls): win_ready().
##   TIME IS SHORT for a hero who fights up close: he stands high, his last swing takes 0.2 - 0.35 s and his leap
##   home the rest of the 0.9 s, so his gesture is played up to twice as fast or left out. The earlier the pose
##   comes, the more often it is seen (one that comes after 0.5 s is never played before a long leap).
##   A clip whose arm goes round more than half a turn: take the turn out again (batter.gd _move_start/_end).
##   Look at it:   motion_sheet --ms=win (every frame of it) and --ms=winreal (on the real screen);
##                 again with --ms-awake: the awakened weapon is longer, or there are two of it.
##   Check it:     --tool=win_check --play --nosave --fixed --seed=1 --stage=5 --autopick=0.05 --job=<id>
##   (Without one the hero just stands there. Every job of JobDB.PLAYABLE has one.)
##
## ---- HOW HE MOVES -----------------------------------------------------------------------------------
##   Nobody walks like anybody else. idle_pose() and run_pose() are the job's own, and so is everything
##   between them: put your clips into `moves` in _init(). A missing key = the plain clip of player.gd.
##     moves[&"start"]  = [clip, seconds]   ADDITIVE over the run: the first steps from standing (plain: he
##                                          throws himself forward, 0.14 s)
##     moves[&"stop"]   = [clip, seconds]   ADDITIVE over the idle: braking (plain: Player.SKID, 0.34 s)
##     moves[&"turn"]   = [clip, seconds]   ADDITIVE over the run: he has just flipped round (plain: TURN, 0.26 s)
##     moves[&"hurt_b"], moves[&"hurt_f"] = clip     WHOLE BODY over the length of the stun, struck from the
##                                          front / from behind (plain: HURT_B, HURT_F). Give both or none; yours also
##                                          say where the weapon is (the plain ones leave it as in the stance)
##   A weapon held in both hands is posed by the job, so it answers in run_pose() / idle_pose() instead:
##   p.start_frac(), p.stop_frac(), p.turn_frac() say how far he is into it (0 .. 1, -1 = he is not).
##   Additive clips are built on Player.ZERO (offsets in degrees and px; rootX / rootY move the hips over the
##   planted feet), whole-body ones on the job's stance. They are pictures only: a stop clip never slides him.
##   `handling` = how he answers the thumb, small differences around 1: {"kick": share of the full speed on
##   the very first frame (0.6), "accel": x, "stop": x}. (How far he leans into the run is run_style.lean.)
##     A heavy man gathers way and needs a step to stop, a light one is simply there. Player clamps them:
##     nobody is ever slow to obey (full speed within 5 frames, standing within 6).
##   HIS FEET. The floor answers them: a drawing &"start" (3 frames: thrown back when he sets off to +x) and
##   &"stop" (3 frames: ploughed up in front when he digs in, still pushed to +x) in the job's own book
##   (tools/fx/jobs/<job>.py) replace the plain scuff and dust of the shared one; &"miss" the strokes of a near miss.
##   THE OPENING (open_clip): every round begins with him standing on his mark, facing the formation, for more
##   than a second. A gesture of his own goes there: made like a win gesture (open_move(), 0.7 - 1.0 s, ending
##   in the bare stance), played once per round from the first frame of that picture, over at once when the
##   fight begins. The same rules of the drawing; props are drawn from open_frac(ci).
##
## ---- Dealing damage --------------------------------------------------------------------------------
##   Inside an event: build a Hit template and strike a shape.
##     var h := Hit.make(&"basic", 0.8, &"blade")          # src, ×ATK, Feel class
##     p.melee(h, 78.0, 70.0)                               # sector in the aim direction: reach px, half-angle deg
##   or call G.world.strike_circle / strike_sector / strike_capsule directly. Ranges that are AREAS
##   (reach, radius) must be multiplied by p.area(); travel distances must not. p.melee() does that.
##   Basic attacks must call p.begin_swing(tag) once per swing BEFORE striking (p.melee does it when
##   the hit's swing_id is 0): it allocates the swing id and fires the "basic_swing" hook.
##
## ---- Hooks (p.on(event, callable, owner_id)) ---------------------------------------------------------
##   &"pre_hit"      func(h: Hit, e: Enemy)     before the crit roll; may set h.force_crit / h.mult / h.crit_dmg_add
##   &"basic_swing"  func(swing_id: int, tag: StringName)   once per basic swing, hit or miss
##   &"basic_connect" func(h: Hit, e: Enemy)    once per swing: its FIRST hit
##   &"basic_hit"    func(h: Hit, e: Enemy)     every basic hit, after damage (echo hits have h.echo)
##   &"hit"          func(h: Hit, e: Enemy)     every player hit of any src, after damage
##   &"crit"         func(h: Hit, e: Enemy)
##   &"kill"         func(h: Hit, e: Enemy)
##   &"skill"        func(kind: StringName)     a skill (&"skill") or legacy skill (&"sub") was cast
##   &"dash_start" / &"dash" / &"dodge"         NEVER FIRED any more (the dash is gone). Registering one is
##                                              harmless; give the effect another trigger instead.
##   &"pre_hurt"     func(h: Hit)               before the player takes damage; may reduce h.amount
##   &"hurt"         func(h: Hit)               after the player took damage
##   &"fatal"        func(h: Hit) -> bool       return true to survive (the first hook that does consumes it)
##   &"stage_start"  func(stage: int)
##   &"stage_clear"  func(stage: int)
##   &"graze"        func(along: Vector2)       a close shave: he walked out of a red area at the last moment, or a
##                                              shot passed him by a hair (World.graze; at most one per 0.6 s)
##   &"update"       func(dt: float)
##   &"draw_back" / &"draw_front"  func(ci: CanvasItem, j: Rig.Joints)   figure space (already mirrored)
##   &"draw_world"   func(ci: CanvasItem)       player-local space, NOT mirrored (orbiting blades, shields)
##   Damage a hook spawns must be src &"proc" (or &"summon") and listeners must ignore procs unless
##   they are designed to chain — this is what prevents infinite loops.
##
## ---- Drawing -----------------------------------------------------------------------------------------
##   draw_back / draw_front get figure space: origin at the feet, +x = the way the figure faces
##   (the caller mirrors it), y down. Use j.p[Rig.J_*] and j.weapon_dir() / j.tip(). Colours only
##   through Pal.* (Pal.DARK for the figure's gear, the job's accent for its effects; Pal.DANGER is
##   reserved for ENEMY threat).

## true = the hat is drawn over the face, so the job draws the face itself, where its hat leaves it free
## (SkinLook.face in draw_front). See the knight's visor and the ninja's wrap.
var own_face: bool = false
var id: StringName = &"job"
var name: String = "직업"
var title: String = ""
var tags: String = ""            # e.g. "근접 / 암살 / 기동"
var tagline: String = ""         # one-line pitch for the card
var glyph: String = "직"         # one heavy Hangul syllable used as the icon
var base_stats: Dictionary = {}  # overrides on Stats.DEFAULT_BASE
var skill_label: String = ""     # the skill's NAME ("" = no skill, and then no button). Cards use it; the button shows no text
var skill_icon: StringName = &"" # the picture on the SKILL button: an id of src/ui/skill_icons.gd. The awakened
                                 # picture is looked up as "<id>_awake" (&"" or an unknown id draws a plain burst)
var skill_cd: float = 8.0
var combo_len: int = 3
var aim_range: float = 230.0
## AUTO-ATTACK: the basic combo starts by itself while an enemy's edge is within this many px of
## the hero (no attack button). Set it to about the reach of the first swing plus its lunge.
var engage_range: float = 110.0


## How near an enemy has to be for his basic to start (px, before his area). A job whose blows reach further for a while says so here.
func engage() -> float:
	return engage_range

var stance: PackedFloat32Array = Rig.STANCE
var run_style: Dictionary = Rig.RUN_DEFAULT
var moves: Dictionary = {}       # HOW HE MOVES (see the header): start, stop, turn, hurt_b, hurt_f
var handling: Dictionary = {}    # ... and how he answers the thumb: kick, accel, stop
var awaken_name: String = ""     # e.g. "기사단장"
var awaken_title: String = ""    # e.g. "닌자 각성"
var awaken_tagline: String = ""
var awakened: bool = false


## Called once when the job becomes the player's main job: register hooks, set up cloth, etc.
func equip(_p: Player) -> void:
	pass


## The basic-attack action for combo step `step` (0-based, < combo_len).
func basic(_p: Player, _step: int) -> Dictionary:
	return {}


## The skill action, or {} when it cannot be cast right now (no cooldown is spent).
func skill(_p: Player) -> Dictionary:
	return {}


## Cooldown to start when the skill returned by skill() is cast (seconds before haste).
func skill_cooldown(_p: Player) -> float:
	return skill_cd


## A blow came while nothing can hurt him (also during the beat after a hit): a job whose own guard is up at that moment shows that
## it holds. Nothing else is told about it: the blow did not happen.
func warded(_p: Player, _h: Hit) -> void:
	pass


func update(_p: Player, _dt: float) -> void:
	pass


## The WIN GESTURE of this job (see the header), {} = none. Built with win(). Asked for once per cleared round.
func win_clip() -> Dictionary:
	return {}


## false = not yet: what the gesture is made with is not in his hands (a tyre that still rolls). Asked every
## frame of the clear beat until it is true; the gesture is simply left out when it comes too late.
func win_ready() -> bool:
	return true


## A win gesture's action: `clip` over `dur` seconds, its pose standing between the fractions `hold`.
## `more` = any other key of an action ("events", "pose_fn", "on_end" ...).
static func win(aid: StringName, clip: Array, dur: float, hold: Array, more: Dictionary = {}) -> Dictionary:
	var a := {
		"id": aid, "kind": &"win", "dur": dur, "aspd": false, "clip": clip, "hold": hold, "move": 1.0, "legs": true, "plant": true,
		"aim": "keep", "aim_pose": 0.0, "cancel": 0.0, "blend": 0.1, "events": [],
	}
	a.merge(more, true)
	return a


var open_shown: float = -1.0           # (the same for the opening gesture)
var win_shown: float = -1.0            # the motion sheet's: draw the props of the gesture as of this moment

## The OPENING gesture (see the header), {} = he just stands there. Built with open_move().
func open_clip() -> Dictionary:
	return {}


static func open_move(aid: StringName, clip: Array, dur: float, more: Dictionary = {}) -> Dictionary:
	var a := win(aid, clip, dur, [0.0, 1.0], more)
	a["beat"] = &"open"
	return a


## For draw code: how far the hero drawn on `ci` is in his opening gesture (0 .. 1), or -1.
func open_frac(ci: CanvasItem) -> float:
	if open_shown >= 0.0:
		return open_shown
	var p := G.player
	return p.act_frac() if p != null and ci == p and p.job == self and p.opening() else -1.0


## For draw code: how far the hero drawn on `ci` is in his win gesture (0 .. 1), or -1 when he is not making it
## (an afterimage, a picture on a card, any other moment).
func win_frac(ci: CanvasItem) -> float:
	if win_shown >= 0.0:
		return win_shown
	var p := G.player
	return p.act_frac() if p != null and ci == p and p.job == self and p.winning() and not p.opening() else -1.0


func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time)


func run_pose(_p: Player, out: PackedFloat32Array, phase: float) -> void:
	Rig.run(out, stance, phase, run_style)


## Behind / in front of the body, figure space. `ci` is usually the Player, but cards draw jobs on
## a preview node too, so do not assume it.
func draw_back(_ci: CanvasItem, _j: Rig.Joints) -> void:
	pass


func draw_front(_ci: CanvasItem, _j: Rig.Joints) -> void:
	pass


## World-space extras (cloth chains). Called with an un-mirrored transform at the player's origin.
func draw_world(_ci: CanvasItem, _p: Player) -> void:
	pass


## Small costume piece drawn on ANOTHER main job that took one of this job's legacies.
func draw_accessory(_ci: CanvasItem, _j: Rig.Joints) -> void:
	pass


## What the awakening adds to his own stats, and the share of his health it gives back once. "atk" and "move" are shares of what
## he had, the rest is added as it stands. awaken() hands it to gain(); facts() reads it.
var awake_gain: Dictionary = {}
var awake_heal: float = 0.4


## Stage-13 awakening: bump base stats, swap behaviour. The cinematic is played by the Director
## through awaken_cinematic() first.
func awaken(_p: Player) -> void:
	awakened = true


static func gain(p: Player, what: Dictionary, back: float) -> void:
	add_gain(p, what)
	p.refresh_stats()
	p.heal(p.max_hp * back, false)


static func add_gain(p: Player, what: Dictionary) -> void:
	for k: String in what:
		var stat := StringName(k)
		p.stats.add_base(stat, float(what[k]) * (float(p.stats.base[stat]) if k in ["atk", "move"] else 1.0))


## Seconds of bespoke awakening cinematic. Drive it with G.world.defer(); the Director waits this long.
func awaken_cinematic(_p: Player) -> float:
	return 0.0


## Awakening FORMS. A job whose awakening is a choice returns one entry per form ([] = one awakening):
##   {"id": StringName, "name": String, "title": String, "tagline": String, "lines": Array[String],
##    "icon": StringName (SkillIcons id), "accent": Color}
## The Director deals them as cards on the augment screen (no reroll for that hand), calls
## set_awaken_form() with the chosen id and then goes on as with any awakening: awaken_cinematic(),
## awaken(). The pick is recorded and saved as "awaken:<id>". `--form=<id>` chooses it in tests.
func awaken_forms() -> Array[Dictionary]:
	return []


var awaken_form: StringName = &""


## Called BEFORE awaken_cinematic() / awaken() (and before a picture of the awakened hero is drawn).
func set_awaken_form(form: StringName) -> void:
	awaken_form = form
	Brush.warm([StringName("%s_%s" % [id, form])])


## Three short bullets for the job card.
func card_lines() -> Array[String]:
	return []


## Bullets for the awakening panel.
func awaken_lines() -> Array[String]:
	return []


## ---- WORDS MADE OF NUMBERS ------------------------------------------------------------------------------
## No text of a job types a number of a rule in by hand: it is made from the constant the rule itself uses, so whoever changes a
## rule has changed what is written about it.

## 0.5 -> "0.5", 2.0 -> "2", 0.075 -> "0.08" (two places at most, never a zero at the end)
static func num(x: float) -> String:
	return String.num(snappedf(x, 0.01), 2).trim_suffix(".0")


static func pct(x: float) -> String:
	return String.num(snappedf(x * 100.0, 0.1), 1).trim_suffix(".0") + "%"


static func sec(x: float) -> String:
	return num(x) + "초"


const PARTS: Array[Array] = [[0.067, "1/15"], [0.083, "1/12"], [0.1, "1/10"], [0.111, "1/9"], [0.125, "1/8"], [0.143, "1/7"], [0.167, "1/6"], [0.2, "1/5"],
	[0.25, "1/4"], [0.333, "1/3"], [0.4, "2/5"], [0.5, "절반"], [0.6, "3/5"], [0.667, "2/3"], [0.75, "3/4"], [0.8, "4/5"], [0.9, "9/10"], [1.0, "전체"]]


## A distance, told as everything in the game is: against the width of the screen (Cfg.ARENA_W). In a sentence: "화면 폭의 1/7".
static func wide(px: float) -> String:
	var best := PARTS[0]
	for row in PARTS:
		if absf(px / Cfg.ARENA_W - float(row[0])) < absf(px / Cfg.ARENA_W - float(best[0])):
			best = row
	return ("화면 폭 " if String(best[1]) in ["절반", "전체"] else "화면 폭의 ") + String(best[1])


## ... and in a table, where two of them are compared: "화면 폭의 14%".
static func share(px: float) -> String:
	return "화면 폭의 %d%%" % roundi(px / Cfg.ARENA_W * 100.0)


## How wide a round thing of radius `r` is, from one edge to the other: what everybody takes "넓이" for.
static func span(r: float) -> String:
	return share(r * 2.0)


## Small numbers in words: "세 번", "네 명".
static func cnt(n: int) -> String:
	return ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉", "열"][n] if n <= 10 else str(n)


## ---- FACTS: what this job can do, in numbers ----------------------------------------------------------
## The codex and the job page show these in full (ui/job_facts.gd draws them). One row a subject:
##   {"k": "능력치" | "평타" | "특성" | "스킬" | "각성" | "강점" | "약점", "name": String, "text": String,
##    "nums": [[label, value], [label, value, key], ...]}
## A `key` says what the value claims, and src/test/facts_check.gd measures it in the running game: "hp" "atk" "aspd" "move" "def"
## "crit" (his body) · "b1" .. "b4" (what one blow of the combo does to one body, in attacks) · "round" (seconds for the combo) ·
## "skill" (to one body) "cd" · the same with "a_" in front once he is awakened · "t_<name>": measured by the job's own part there.
func facts() -> Array[Dictionary]:
	return []


static func fact(k: String, title_: String, text: String, nums: Array = []) -> Dictionary:
	return {"k": k, "name": title_, "text": text, "nums": nums}


## The body he has when the run starts.
func body_fact() -> Dictionary:
	var b: Dictionary = Stats.DEFAULT_BASE.duplicate()
	for k: Variant in base_stats:
		b[StringName(k)] = float(base_stats[k])
	return fact("능력치", name, "", [
		["체력", num(b[&"max_hp"]), "hp"], ["공격력", num(b[&"atk"]), "atk"], ["공격 속도", num(b[&"aspd"]), "aspd"], ["이동 속도", num(b[&"move"]), "move"],
		["받는 피해", "-" + pct(b[&"def"]) if b[&"def"] > 0.0 else "그대로", "def"], ["치명타", "%s, 피해 %s배" % [pct(b[&"crit"]), num(b[&"crit_dmg"])], "crit"],
	])


## His basic attack: `told` = [what the blow is, its damage to one body: a number or a sum in words, the key], ... · `plus` = what
## else there is to say. What a "%" is a part of stands first: every blow, skill and trait of the page is told in it. The pace and the
## damage a second follow from the combo itself, at the attack speed he starts with.
func blows_fact(title_: String, text: String, told: Array, plus: Array = []) -> Dictionary:
	var nums: Array = []
	var sum := 0.0
	for row: Array in told:
		nums.append([row[0], pct(row[1]) if row[1] is float else String(row[1])] + row.slice(2))
		sum += row[1] if row[1] is float else worth(row[1])
	var atk := float(base_stats.get("atk", 10.0))
	var t := round_time() / float(base_stats.get("aspd", 1.0))
	nums.push_front(["피해 100%", "공격력만큼, %s" % num(atk)])
	nums.append(["모두 치는 데", sec(t), "round"])
	nums.append(["1초 동안 주는 피해", "한 적에게 %d" % roundi(sum * atk / t), "dps"])
	return fact("평타", title_, text, nums + plus)


## Seconds one round of the basics takes at attack speed 1: each blow gives way to the next one at its "cancel" point. (A job whose
## hand is empty until the thing it threw is back says its own: ROUND_T, held against the running game by facts_check.)
func round_time() -> float:
	var t := 0.0
	for i in combo_len:
		var a := basic(null, i)
		t += float(a.dur) * float(a.get("cancel", 0.7))
	return t


## What a sum in words comes to: "28% × 7 + 320%" -> 5.16.
static func worth(said: String) -> float:
	var sum := 0.0
	for part: String in said.split("+", false):
		var k := 1.0
		for f: String in part.split("×", false):
			var f1 := f.strip_edges()
			k *= f1.to_float() * (0.01 if f1.ends_with("%") else 1.0)
		sum += k
	return sum


## The rows of what the awakening adds to his body (`what`: awake_gain, or a form's own).
static func gain_nums(what: Dictionary, back: float) -> Array:
	var out: Array = []
	const WORDS := {"max_hp": "체력", "atk": "공격력", "aspd": "공격 속도", "crit": "치명타 확률", "move": "이동 속도", "area": "닿는 넓이", "def": "받는 피해"}
	for k: String in WORDS:
		if what.has(k):
			var x := float(what[k])
			out.append([WORDS[k], ("-" if k == "def" else "+") + (num(x) if k in ["max_hp", "aspd"] else pct(x)), "a_" + k])
	out.append(["깨어날 때 회복", "최대 체력의 " + pct(back)])
	return out


## JOB-ONLY AUGMENTS (전용 증강), dealt in the TRAIT rounds (Cfg.round_for) while this is the MAIN job.
## Each one changes how THIS job's own trait, basic or skill works. Each entry:
##   { "id": StringName, "name": String (plain words), "desc": String (≤ 30자, one complete line),
##     "detail": String (≤ 60자, the exact rule with its numbers), "rarity": int (Rarity.RARE default),
##     "build": String (a Growth build word, "" = none), "group": "공" | "방" | "유" }
## Taking one calls take_trait(). The job reads has_trait(&"id") where the rule applies, or registers
## hooks in on_trait() (owner id &"trait"). It must keep working after the awakening. Taken once per run.
func traits() -> Array[Dictionary]:
	return []


var traits_on: Array[StringName] = []


func has_trait(trait_id: StringName) -> bool:
	return trait_id in traits_on


func take_trait(p: Player, trait_id: StringName) -> void:
	if trait_id in traits_on:
		return
	traits_on.append(trait_id)
	on_trait(p, trait_id)


## Called once when a job-only augment is taken: hooks, base stats, state.
func on_trait(_p: Player, _trait_id: StringName) -> void:
	pass


## What another main job can inherit from this job as its sub-job. Each entry:
##   { "id": StringName, "kind": "trait" | "basic" | "skill", "name": String, "desc": String (≤ 30자),
##     "detail": String (≤ 60자), "apply": func(p: Player) -> void }
## A "skill" legacy calls p.set_sub_skill(label, cd, func(p) -> Dictionary action) inside apply.
func legacies() -> Array[Dictionary]:
	return []
