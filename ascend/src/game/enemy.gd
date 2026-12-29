class_name Enemy
extends Actor
## Base class for every enemy. Subclasses (src/enemies/*.gd) override setup(), think() and
## draw_body(); everything else (spawn-in, formation post, flinch, knockback, stacks, HP bar, death)
## is shared.
##
## ---- Writing an enemy -----------------------------------------------------------------------------
##   func setup() -> void          set radius, body_h, any state. hp / dmg / speed are already
##                                 filled from EnemyDB and scaled for the stage.
##   func think(dt) -> void        AI, called every frame while not spawning / holding its post /
##                                 staggered / stunned. Drive it with `state` + `st` (seconds in the
##                                 state) and set_state().
##   func draw_body() -> void      draw in FIGURE space (origin at the feet, +x = facing, y down).
##                                 Use tint() for the body colour so hit flashes work.
##   func on_march(dt, px) -> void optional: animate the walk to its formation post (default: a hop).
##   Attacks MUST be telegraphed: warn_circle / warn_sector / warn_strip draw the true hit area on
##   the ground, damage the player if it is inside when the windup ends, then call `then`.
##   Regular enemies must hold an attack token before starting a windup: if want_token(): ...
##   (the base class releases it on flinch / death; call release_token() when the attack is over).
##   Describe the attack you are about to ask for in plan(): the director only lets it through if the
##   hero can still walk out of it together with everything already on the ground (World: "the law").
##   WAITING IS FIGHTING: an enemy that may not attack yet takes a place (surround), steps off a
##   friend's line of fire (spread_lane), feints (feint_step) — and says so in `intent`.
##   WHOEVER ONLY RUNS MUST BE HIT TOO: aim with mark(wind_of(WINDUP)), not at player.position, and walk to way_in(reach), not at him.
##   A BEGUN ATTACK IS CARRIED THROUGH: that he walks out of its reach is no reason to take it back, and what counts up towards an
##   attack runs back down when he leaves, it does not start again from nothing (runner_check --rn=leave).
##   A RUN CAN BE LEFT AT ANY MOMENT: name what your think() works with in keep() / take_back() (go_on, resume_check --rc=winds).
##   Minimum windup 0.45 s (bosses 0.55 s). Every attack must be escapable by walking.
##   Sequencing: after(sec, func) runs later on the world clock and is skipped if this enemy died.
##   Body colours: Pal.ENEMY body (tint()), Pal.LIGHT details, Pal.DANGER only for the dangerous bit.
##
## ---- FORMATION POST (the Director's designed formations, src/stages/formations.gd) -------------------
##   An enemy spawned with opts "post" HOLDS A POST. It arrives (pops in at the post, DROPS onto it
##   or WALKS to it from outside the court), then stands there: `posted` is true, it can be targeted
##   and hit, it faces the hero — but think() does not run. It is RELEASED (release()) when
##     · its time comes: `release_at` (always finite — nothing waits forever),
##     · it is hit or stunned,
##     · the hero walks within `wake_r` of it,
##     · a member of its `squad` was attacked or approached (World.alert_squad: row-mates first,
##       the rest in a ripple), or the Director says so (World.release_posts).
##   From then on think() runs exactly as for any enemy, so every kind works in a formation without
##   knowing about it. A kind with a `leash` (EnemyDB: the ranged ones) keeps to its post after the
##   release: keep_range() will not take it further away than leashed() allows.
##   Nothing attacks from a post, from the air or from outside the court: tokens are refused there.

const SPAWN_TIME := 0.6
const FLINCH_TIME := 0.25
const POP_TIME := 0.34               # a formation member's pop-in (the tail of the SPAWN_TIME animation)
const DROP_WARN := 0.16              # a DROP arrival: its shadow shows on the post this long before the body ...
const DROP_FALL := 0.26              # ... streaks down in this long (together = Formations.DROP_TIME)
const DROP_ABOVE := 60.0             # its feet start this far above the top edge of the SCREEN: the whole body is out of sight
const HEAD_ROOM_MAX := 232.0         # head room: knockback never carries a body's head over the court's top line
const HEAD_ROOM_PAD := 6.0           # (the tallest bodies are treated as this tall, see head_line())
const MARCH_MUL := 1.4               # a WALK arrival marches this much faster than its normal walk
const MARCH_MIN := 150.0             # ... and never slower than this (px/s, before MARCH_MUL)
const RELEASE_GRACE := 0.35          # no attack token for this long after it leaves its post
const LEASH_HOLD := 6.0              # a leash starts to lengthen this long after the release ...
const LEASH_GROW := 30.0             # ... by this many px per second ...
const LEASH_MAX := 3.0               # ... up to this many times its length: it keeps to its part of the court
const LEASH_HOLD_FAR := 3.0          # ... but as far as it takes for a hero who has been out of its reach for this long
const SAFE_R := 120.0                # nothing arrives closer to the hero than this
const FIRM_FROM := 12                # the STAGE from which nobody who winds up can be pushed any more (the cards' limits name it)
const SMART_FROM := 4                # (these are World.heat, not stages) below it the land teaches: no kind shows any of its cleverness
const SMART_FULL := 14               # ... and all of it from this one (smart() grows evenly in between)
const FLINCH_LOCK := 0.6             # rounds 1-3: a hit buys this many seconds without an attack from that body
const FLINCH_LOCK_LATE := 0.45       # ... SMART_FROM: this, shrinking by 0.02 a round ...
const FLINCH_LOCK_MIN := 0.25        # ... down to the flinch itself
const GRIT_HITS := 3                 # juggled this many times in a row, it grits its teeth: for GRIT_TIME no hit keeps
const GRIT_HITS_LATE := 2            #   it from asking for its turn (2 hits from round 9); from SMART_FROM on that
                                     #   attack cannot be knocked out of its hands either (committed())
const GRIT_WINDOW := 1.6             # hits further apart than this are not "in a row"
const GRIT_TIME := 2.0               # how long the grit lasts if it finds no opening
const BUSY_AFTER := 1.1              # not hit for this long = the hero is busy with someone else (round 4; less later)
const BUSY_AFTER_EARLY := 1.6        # ... the same in rounds 1-3
const RING_EVERY := 4                # ring_move(): steps between two looks at the neighbours
const RING_LEAD := 0.7               # ... and the ring is drawn round the place he comes to in this many seconds: they are in his way
const FEINT_TIME := 0.34             # a feint: a quick half step at the hero and back
const FEINT_REACH := 24.0

var shake_kind: StringName = &""       # how it trembles under the last blow (SHAKES)
var kind: StringName = &""
var title: String = ""
var born: Dictionary = {}           # the opts World.spawn_enemy made it with (FightSave rebuilds it from them)
var dmg: float = 5.0                 # stage-scaled attack damage
var speed: float = 100.0
var h_scale: float = 1.0             # stage HP multiplier (already applied to hp)
var d_scale: float = 1.0             # stage damage multiplier (already applied to dmg)
var is_boss: bool = false
var is_elite: bool = false
var affix: StringName = &""
var affix_name: String = ""
var targetable: bool = false
var armor: bool = false              # true = ignores flinch and knockback
var armor_until: float = 0.0         # timed super armor (elites during their own windups)
var no_flinch: bool = false          # permanent (bosses)
var preview: bool = false            # true = drawn in the HUD / a card, not in the world (no bars, no rings)
var banner_until: float = 0.0        # a bannerman's aura: faster, wind-up armor, takes less damage while G.t < this
var poise: bool = false              # true = its own wind-ups cannot be flinched away (set in setup() by
                                     # every specialist; fodder leaves it false so crowds stay juggle-able)
var state: StringName = &"spawn"
var st: float = 0.0
var token: bool = false
var token_ranged: bool = false
var token_charge: bool = false
var token_spent: bool = false        # its warning has fired: it still holds the turn (its attack is running) but no wind-up slot
var token_at: float = 0.0            # when the turn was given
var last_atk_at: float = 0.0         # when it last started an attack (the director gives the turn to who waited longest)
var no_token_until: float = 0.0
var intent: StringName = &""         # what it is doing while it is NOT attacking: &"close" closing in, &"flank" taking
                                     # its place round the hero, &"feint", &"lane" opening / holding a line of fire,
                                     # &"guard" covering a friend, &"form" back to the line, &"prowl" — or &"" / &"wait":
                                     # nothing on purpose. Reset every tick; think() sets it. Read by test/aiprobe.gd.
var grit_until: float = 0.0          # > G.t: it has been juggled enough (see GRIT_HITS)
var _flinches: int = 0
var _flinch_at: float = -99.0
var _feint_t: float = -1.0
var _feint_next: float = 0.0
var _slide: float = 0.0
var _slide_frame: int = -99
var stagger_t: float = 0.0
var hp_bar_until: float = 0.0
var dying_t: float = -1.0            # >= 0: dying (swells, then bursts)
var body_col: Color = Ink.INK_SOFT
var draw_scale: float = 1.0
var plating: int = 0                 # 강철 affix: hits left on the plating
var seed_id: int = 0
var last_hit: Hit = null
var hurt_until: float = -9.0          # looks only: until then it wears its struck face — squeezed eyes, a thick torn line (Kit.begin)
var hurt_dir: Vector2 = Vector2.ZERO  # ... and the way of the last blow: its line is thrown out on the far side
var mo := Gait.new()                # how it moves: turning, weight, steps, no jump between two poses (looks only)
var telegraphs: Array[Telegraph] = []
var spawn_delay: float = 0.0
var off_screen_t: float = 0.0
var orb_drop: bool = false
var no_orbs: bool = false            # true = never drops a heal orb, not even the random one (분열 조각)

# formation post (see the header and "# --- helpers for subclasses ---")
var posted: bool = false             # true = holding its formation post: think() does not run yet
var has_post: bool = false
var post: Vector2 = Vector2.ZERO     # where it stands in the formation
var arrival: StringName = &""        # how it gets there: &"" pop-in | &"drop" | &"walk"; &"" again once it stands
var release_at: float = 0.0          # world time of the time-based release
var squad: int = 0                   # formation wave id: an attack on one member alerts the others
var row: int = 0                     # its row inside the wave (0 = nearest the hero's mark)
var wake_r: float = 0.0              # the hero this close wakes it (0 = off)
var wake_on: StringName = &""        # &"midline": the Director releases it when the hero crosses the midline
var leash: float = 0.0               # > 0: after the release it keeps within this many px of `post`
var is_champ: bool = false           # the big one of a boss-slot formation
var _post_hp: float = 0.0
var _post_face: int = 0              # != 0: fixed facing while it holds the post
var _leash_t0: float = 0.0
var far_t: float = 0.0               # seconds the hero has been further away than it can reach (keep_range)
var _march_from: Vector2 = Vector2.ZERO
var _march_phase: float = 0.0
var _drop_h: float = 0.0             # DROP arrival: the height it falls from, and the seconds since it began
var _drop_t: float = 0.0
var _arrived: bool = false           # the spawn delay is over and the arrival has begun

# What comes AFTER a warning, for whoever has to judge whether the hero can still walk out (Escape,
# the bot, the probes). A kind that has such a thing overrides the three accessors below / sets lane_*.
var lane_on: bool = false            # true while this body itself is rushing down a lane (a charge in flight)
var lane_from: Vector2 = Vector2.ZERO
var lane_dir: Vector2 = Vector2.RIGHT
var lane_len: float = 0.0
var lane_w: float = 0.0
var lane_t0: float = 0.0             # world time it left lane_from

# A BODY THAT HURTS BY TOUCH (World._tick_thorns): a circle of `thorn_r` px round `thorn_at` (from its feet; x forward), while thorn_r > 0.
# Whoever sets it shows it in red, moves it so that it cuts off room, never faster than the hero walks, and says how it goes (thorn_v),
# so that the law can see where it will be (Escape).
var thorn_r: float = 0.0
var thorn_at: Vector2 = Vector2.ZERO
var thorn_v: Vector2 = Vector2.ZERO
var thorn_dmg: float = 0.0           # one touch (0 = its dmg)

var _stacks: Dictionary = {}         # id -> {"n": int, "until": float, "max": int}
var _vuln: Dictionary = {}           # id -> {"add": float, "until": float}

# optional stick-figure rig (set use_rig = true in setup())
var use_rig: bool = false
var rig_scale: float = 1.0
var pose := Rig.new_pose()
var j := Rig.Joints.new()

## How stack pips are drawn above an enemy: id -> {"shape": "tick" | "dot", "col": Color}
static var STACK_STYLE: Dictionary = {}


# --- virtuals ---------------------------------------------------------------------------------------

func setup() -> void:
	pass


func think(_dt: float) -> void:
	pass


func draw_body() -> void:
	Ink.disc(self, Vector2(0, -radius), radius, tint())


## Is a red area of his on the floor right now, or is he rushing down his own? (공격 막고 치기 and whoever else asks; a kind that throws
## what falls on its circle, or shares one warning with its mates, says so itself.)
func warning() -> bool:
	return lane_on or not telegraphs.is_empty()


## Called before damage is applied: guards may scale h.amount and set h.blocked.
func modify_hit(_h: Hit) -> void:
	pass


func on_flinch() -> void:
	pass


func on_death(_h: Hit) -> void:
	pass


## Its body hurts by touch, or is about to (World.room_for_thorn counts them).
func thorny() -> bool:
	return thorn_r > 0.0


## The hero has just touched what hurts on it.
func on_touched() -> void:
	pass


## The middle of what hurts on it, on the court.
func thorn_spot() -> Vector2:
	return position + Vector2(thorn_at.x * float(facing), thorn_at.y) * draw_scale


## Animate the walk to the formation post (arrival &"walk"): called every tick it marches, with
## the px it moved this tick. The base moves the body; this only poses it. Default: a marching hop
## that squashes on every footfall and stretches at the top, which reads on every body shape.
## Rigged kinds override it with their run cycle.
func on_march(_dt: float, px: float) -> void:
	_march_phase += px * 0.05
	var k := absf(sin(_march_phase))
	z = k * 12.0
	vz = 0.0
	squash = Vector2(1.1 - 0.17 * k, 0.9 + 0.21 * k)


## px/s of whatever travels down this kind's STRIP once the warning has fired (its own body, a stone).
## 0 = nothing does: the strip itself is the hit, at the moment it fires.
func lane_speed() -> float:
	return 0.0


## (speed px/s, r_max px) of the shockwave this kind's CIRCLE throws when it fires; ZERO = none.
func ring_after() -> Vector2:
	return Vector2.ZERO


## px/s it keeps closing on the hero while a warning that FOLLOWS it winds up (0 = it stands).
func creep_speed() -> float:
	return 0.0


## The attack this enemy would start if the director gave it the turn NOW: fill `c` (shape, pos, r / dir,
## half / length, width, dur, and track_mode + track_until or follow where the real warning has them) and
## return true. The director asks this inside want_token() and refuses the turn if the hero could not walk
## out of it. false = nothing to describe (then only what is already on the ground is judged).
func plan(_c: Telegraph) -> bool:
	return false


## An attack of SEVERAL shapes at once (a cross of lanes, three circles in a row): plan() describes the first, this adds the
## others to `also` as Telegraph.new() with the same fields. All of them together must leave the hero a way out.
func plan_rest(_also: Array[Telegraph]) -> void:
	pass


## Whose turn is it? The highest bid among those who ask gets the next wind-up: who has waited longest,
## plus bid_bonus() of the kind.
func bid() -> float:
	return minf(G.t - last_atk_at, 6.0) + float(seed_id % 9) * 0.04 + bid_bonus()


func bid_bonus() -> float:
	return 0.0


# --- helpers for subclasses ---------------------------------------------------------------------------

func tint() -> Color:
	if dying_t >= 0.0:
		return Pal.DARK
	return Pal.DANGER if flash > 0.0 else body_col


func set_state(s: StringName) -> void:
	state = s
	st = 0.0


func to_player() -> Vector2:
	return world.player.position - position


## The signed width it is drawn with: its facing, narrow for a few frames while it turns round.
func face_w() -> float:
	return float(facing) if preview else mo.face


func dist_to_player() -> float:
	return position.distance_to(world.player.position)


func face_player() -> void:
	var dx := world.player.position.x - position.x
	if absf(dx) > 4.0:
		face_to(dx)


const FACE_HOLD := 0.24          # seconds it keeps its side when the hero stands (nearly) above or below it
const FACE_WAY := 0.4            # ... and for as long as it only walks about, whatever it looks at
const LIES_IN_WAIT := 70.0       # px: this near the place it walks to it looks at him, not at the place
var _faced_at: float = -9.0


## Look to the side `dx` points to. Close to the middle line it does not flick to and fro.
func face_to(dx: float) -> void:
	var f := 1 if dx > 0.0 else -1
	if f != facing and (absf(dx) > 26.0 or G.t - _faced_at > FACE_HOLD):
		facing = f
		_faced_at = G.t


## The same for one who only walks about: he does not turn round twice in a moment. What he walks to when he heads him off (way_in) may
## lie left of him now and right of him then, and so may the hero while he waits for him there. (An attack that begins looks where it
## goes, at once: face_to.)
func look_to(dx: float) -> void:
	if absf(dx) > 4.0 and G.t - _faced_at > FACE_WAY:
		face_to(dx)


func look_at_him() -> void:
	look_to(world.player.position.x - position.x)


## Where it looks on its way to a place that lies at `v` from here.
func look_ahead(v: Vector2) -> void:
	if v.length_squared() < LIES_IN_WAIT * LIES_IN_WAIT:
		look_at_him()
	elif absf(v.x) > 6.0:
		look_to(v.x)


func move_speed() -> float:
	var m := speed * speed_mul() * Tune.speed
	if affix == &"swift":
		m *= 1.3
	if banner_buffed():
		m *= 1.3
	if off_screen_t > 3.0:
		m *= 1.5
	if world.frenzy:
		m *= 1.4
	return m


const WALK_ACC := 1000.0         # px/s²: how fast a body gets under way and takes a new direction: a walk of 100 px/s is there in .1 s
const WALK_EASE := 11.0          # ... and it slows down over the last tenth of a second before the point it walks to
var _own_v: Vector2 = Vector2.ZERO    # its own pace, eased
var _own_n: int = -9                # the tick it last walked (a body that stood starts from nothing)


## EVERY step a body takes on its own feet: `want` = px/s. It gathers speed and turns in a curve instead of jumping to both.
func go(want: Vector2, dt: float) -> void:
	if G.ticks - _own_n > 1 or G.ticks < _own_n:
		_own_v = Vector2.ZERO
	_own_n = G.ticks
	_own_v += (want - _own_v).limit_length(WALK_ACC * dt)
	position += _own_v * dt


## Walk toward a point (with separation from other enemies). Returns the distance left.
func walk_to(target: Vector2, dt: float, speed_mult: float = 1.0) -> float:
	var v := target - position
	var d := v.length()
	if d > 1.0:
		go(v / d * minf(minf(move_speed() * speed_mult, 16.0 + d * WALK_EASE), d / dt), dt)
	look_ahead(v)
	separate(dt)
	return d


static var sep_y: float = 0.62  # how much an up-and-down distance counts here

## Keep a comfortable distance from other enemies (no stacking on one spot). A figure is about twice as tall
## as it is wide, so the room it needs is an upright oval (SEP_Y): two side by side stand `min_gap` apart, two
## one above the other a good half further — or the lower one would hide the upper one from the chest down.
func separate(dt: float, min_gap: float = 40.0) -> void:
	for o: Enemy in world.enemies:
		if o == self or o.dead:
			continue
		var want := maxf(min_gap, radius + o.radius)
		var dx := position.x - o.position.x
		var dy := (position.y - o.position.y) * sep_y
		var d2 := dx * dx + dy * dy
		if d2 >= want * want:
			continue
		var d := sqrt(d2)
		if d < 0.01:
			dx = cos(float(seed_id % 628) / 100.0)
			dy = sin(float(seed_id % 628) / 100.0)
			d = 1.0
		position += Vector2(dx, dy / sep_y) * ((want - d) / d * minf(1.0, 6.0 * dt))


## Strafe around the player at `ring` px while waiting for an attack token.
func circle_player(ring: float, dt: float, speed_mult: float = 0.6) -> void:
	var v := to_player()
	var d := v.length()
	if d < 1.0:
		return
	var n := v / d
	var side := n.orthogonal() * (1.0 if seed_id % 2 == 0 else -1.0)
	var radial := clampf((d - ring) / 60.0, -1.0, 1.0)
	go((n * radial + side * 0.55).limit_length(1.0) * move_speed() * speed_mult, dt)
	look_at_him()
	separate(dt)


## Ranged spacing for a PORTRAIT view: hold a distance between `d_min` and `d_max` from the hero
## while staying where the player can see the threat. The screen shows only ~400 world px to each
## side but ~600 up and ~500 down, so the goal point is squeezed to |dx| <= `max_dx` and the rest of
## the distance is taken vertically (above the hero by preference when already above, else below).
## Returns true while it is inside the band (a good moment to start aiming).
## A leashed formation member (ranged kinds) takes the nearest point to that goal its leash allows.
func keep_range(dt: float, d_min: float, d_max: float, speed_mult: float = 1.0, max_dx: float = 300.0) -> bool:
	var pp := world.player.position
	var v := position - pp
	var d := v.length()
	if d < 1.0:
		v = Vector2(0.0, -1.0)
		d = 1.0
	var want := clampf(d, d_min, d_max)
	var dir := v / d
	var goal := pp + dir * want
	if absf(goal.x - pp.x) > max_dx:
		var dx := signf(goal.x - pp.x) * max_dx
		var dy := sqrt(maxf(0.0, want * want - max_dx * max_dx))
		goal = pp + Vector2(dx, dy if v.y >= 0.0 else -dy)
	goal = leashed(Mx.clamp_to_rect(goal, Cfg.ARENA, Cfg.ARENA_PAD + 20.0))
	var off := goal - position
	var inside := d >= d_min and d <= d_max and absf(v.x) <= max_dx + 30.0
	if d > d_max:
		far_t += dt
	if off.length() > 8.0:
		var left := off.length()
		go(off / left * minf(move_speed() * speed_mult, 16.0 + left * WALK_EASE), dt)
		separate(dt)
	look_at_him()
	return inside


## WHERE A BLOW GOES. Up to heat SMART_FROM every blow goes where he STANDS when it begins: that is what the first stages teach, walk
## out of the red. From then on more and more of them go where he WILL BE when they come down (World.hero_at): one in three at first,
## AHEAD_MOST of them from heat AHEAD_FULL on. The others still go to where he stands, so neither running on nor stopping is always
## right: he has to look. Which of them go ahead is counted out over a body's turns, not thrown, so no luck makes a run of either.
const AHEAD_FEW := 0.34
const AHEAD_MOST := 0.86
const AHEAD_FULL := 10.0
var turns: int = 0                   # how many turns it has had


func ahead() -> bool:
	if world.heat < SMART_FROM:
		return false
	var share := lerpf(AHEAD_FEW, AHEAD_MOST, clampf((world.heat - SMART_FROM) / (AHEAD_FULL - SMART_FROM), 0.0, 1.0))
	return fposmod((float(seed_id % 97) + float(turns)) * 0.618034, 1.0) < share


## What the blow it would begin now is meant for: when it comes down `sec` seconds from now, or when what sets out from here then, at
## `pace` px/s, gets to him.
func mark(sec: float, pace: float = 0.0) -> Vector2:
	return world.hero_met(position, sec, pace) if ahead() else world.player.position


## He is running, not standing or stepping aside.
func on_the_run() -> bool:
	return world.hero_v.length_squared() > World.RUNNING * World.RUNNING


## HEADING HIM OFF: where it walks to get within `reach` px of him. Not to where he is — whoever is slower than he never arrives there —
## but to the place on his way that it can reach `early` seconds before he does, or to one he came through lately and lies in wait
## there (World.meet). In the first stages only part of the way over to that place.
const CUT_FEW := 0.4
var _cut_at: Vector2 = Vector2.ZERO
var _cut_tick: int = -99

func way_in(reach: float, early: float = 0.5) -> Vector2:
	var pp := world.player.position
	if world.fooled:
		return pp
	if (G.ticks + seed_id) % RING_EVERY == 0 or absi(G.ticks - _cut_tick) > RING_EVERY:      # (looked up like its place in the ring)
		_cut_tick = G.ticks
		_cut_at = world.meet(position, move_speed(), reach, early)
	return pp.lerp(_cut_at, cut())


func cut() -> float:
	return clampf(CUT_FEW + (1.0 - CUT_FEW) * (world.heat - 1.0) / (AHEAD_FULL - 1.0), CUT_FEW, 1.0)


## How much of its cleverness a kind shows: 0 below heat SMART_FROM (the first stages teach), growing to 1 at SMART_FULL.
func smart() -> float:
	return clampf((world.heat - SMART_FROM + 1.0) / float(SMART_FULL - SMART_FROM + 1), 0.0, 1.0)


## One of the kind's own cooldowns, on the difficulty's tempo dial (Tune.tempo; wind-ups never shrink).
func tempo(sec: float) -> float:
	return sec * Tune.tempo


## True when the hero's back is turned to this body (he looks left or right; the back is the other side).
func behind_hero() -> bool:
	return (position.x - world.player.position.x) * float(world.player.facing) < -8.0


## The step that takes this body to ITS PLACE in the ring round the hero (unit length at most; ZERO = it
## stands on it): `ring` px from him, and along the ring away from the others that crowd it, so a pack
## wraps the hero instead of queueing behind each other. `back` (0..1) draws the place toward his back.
func ring_move(ring: float, back: float = 0.0) -> Vector2:
	var pp := world.hero_at(RING_LEAD * cut())
	var v := position - pp
	var d := v.length()
	if d < 1.0:
		v = Vector2.RIGHT.rotated(float(seed_id % 628) * 0.01)
		d = 1.0
	var n := v / d
	# who stands on its side of the hero is looked up every RING_EVERY-th step only (each body on a step of
	# its own), so a waiting crowd costs a fraction of one separate() pass
	if (G.ticks + seed_id) % RING_EVERY == 0 or G.ticks - _slide_frame > RING_EVERY:
		_slide_frame = G.ticks
		_slide = 0.0
		for o: Enemy in world.enemies:
			if o == self or o.dead or o.posted:
				continue
			var ov := o.position - pp
			var od := ov.length()
			if od > ring + 90.0 or od < 1.0:
				continue
			var along := n.dot(ov) / od
			if along > 0.5:
				var side := n.x * ov.y - n.y * ov.x
				if absf(side) < 0.5:
					side = 1.0 if seed_id < o.seed_id else -1.0
				_slide -= signf(side) * (along - 0.5) * 2.0
	var slide := _slide
	if back > 0.0:
		var bx := -float(world.player.facing)
		slide += back * 0.7 * signf(-n.y * bx) * (1.0 - n.x * bx) * 0.5
	slide = clampf(slide, -1.0, 1.0)
	var radial := clampf((ring - d) / 36.0, -1.0, 1.0)
	if absf(radial) < 0.2 and absf(slide) < 0.22:
		return Vector2.ZERO
	return (n * radial + Vector2(-n.y, n.x) * slide).limit_length(1.0)


## Waiting without a turn, the melee way: walk to its place round the hero (ring_move). Returns the px moved.
func surround(dt: float, ring: float, speed_mult: float = 0.8, back: float = 0.0) -> float:
	var mv := ring_move(ring, back)
	look_at_him()
	if mv == Vector2.ZERO:
		separate(dt)
		return 0.0
	var from := position
	go(mv * move_speed() * speed_mult, dt)
	separate(dt)
	return position.distance_to(from)


## On its place and still no turn: every second or two a quick half step at the hero and back. It hurts
## nobody (no warning = no attack); it keeps the ring alive and the hero honest. true while one runs.
func feint_step(dt: float) -> bool:
	if _feint_t < 0.0:
		if G.t < _feint_next:
			return false
		_feint_t = 0.0
	var v := to_player()
	var d := v.length()
	# (out and back in one swing: slow at both ends)
	var way := sin(_feint_t / FEINT_TIME * TAU)
	if d > 1.0 and (way < 0.0 or d > radius + Cfg.PLAYER_RADIUS + 10.0):
		position += v / d * way * (FEINT_REACH * PI / FEINT_TIME) * dt
	_feint_t += dt
	if _feint_t >= FEINT_TIME:
		_feint_t = -1.0
		_feint_next = G.t + 1.0 + float((seed_id + int(G.t * 7.0)) % 11) * 0.12
	return true


## Waiting without a turn, the ranged way: if a friend that also fights from range stands on nearly the
## same line to the hero, step sideways off it, so two lines of fire never lie on top of each other and
## the hero has to read each. Returns true while it moves.
func spread_lane(dt: float, min_deg: float = 28.0, speed_mult: float = 0.7) -> bool:
	var pp := world.player.position
	var v := position - pp
	var d := v.length()
	if d < 40.0:
		return false
	var n := v / d
	var lim := cos(deg_to_rad(min_deg))
	var slide := 0.0
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.posted or EnemyDB.role(o.kind) != &"ranged":
			continue
		var ov := o.position - pp
		var od := ov.length()
		if od < 40.0:
			continue
		if n.dot(ov) / od > lim:
			var side := n.x * ov.y - n.y * ov.x
			if absf(side) < 0.5:
				side = 1.0 if seed_id < o.seed_id else -1.0
			slide -= signf(side)
	if slide == 0.0:
		return false
	var from := position
	go(Vector2(-n.y, n.x) * signf(slide) * move_speed() * speed_mult, dt)
	position = leashed(Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD + 20.0))
	if position.distance_squared_to(from) < 0.0001:
		return false
	look_at_him()
	return true


## Seconds after a flinch before it may ask for a turn again.
func flinch_lock() -> float:
	if world.heat < SMART_FROM:
		return FLINCH_LOCK
	return maxf(FLINCH_LOCK_MIN, (FLINCH_LOCK_LATE - 0.02 * (world.heat - SMART_FROM)) * Tune.tempo)


## Will the wind-up it starts now be carried through, whatever hits it? In rounds 1-3 never (a hit always
## stops fodder). Later: when it has been juggled enough (grit), or when the hero has not touched it for a
## while — he is busy with someone else, and that is when it commits.
func committed() -> bool:
	if G.t < grit_until:
		return true
	if world.heat < SMART_FROM:
		return G.t - _flinch_at > BUSY_AFTER_EARLY
	return G.t - _flinch_at > maxf(0.35, BUSY_AFTER - 0.08 * (world.heat - SMART_FROM))


## Ask the attack director for a token. Bosses always get one.
func want_token(ranged: bool = false, charge: bool = false) -> bool:
	if token:
		return true
	if posted:
		return false
	return world.request_token(self, ranged, charge)


func release_token() -> void:
	if token:
		world.release_token(self)


## Run `fn` after `sec` seconds of world time, unless this enemy died first.
func after(sec: float, fn: Callable) -> void:
	world.defer(sec, _after.bind(fn))      # (no lambda: one that belongs to a freed enemy passes for valid once its memory is somebody else's)


func _after(fn: Callable) -> void:
	if not dead:
		fn.call()


func armored() -> bool:
	return armor or G.t < armor_until


## Inside a banner's aura (the bannerman refreshes `banner_until` every tick).
func banner_buffed() -> bool:
	return G.t < banner_until


## What this kind has to remember when a run is left in the middle of a round and taken up again (FightSave), as plain data:
## a life already used, what it stole, an egg's age. Empty = nothing. take_back() gets it once the body stands again.
func keep() -> Dictionary:
	return {}


func take_back(_d: Dictionary) -> void:
	pass


## A run left in the middle of an ATTACK goes on in the middle of it: the warning as full as it was, the stone where it was in the air,
## the body as far down its lane. For that a kind names EVERY variable its think() works with, in four lists, and its keep() and
## take_back() are nothing but go_on() and go_back() with them:
##   kept    as they are (numbers, words, directions) · clocks  moments of the world's clock
##   places  points of the court (one, or an array of them) · things  its warnings, its shots and other bodies, also in arrays
## What only draws is not in them. A warning's and a shot's callbacks are methods of the kind by name, with what is bound to them:
## NEVER a lambda (FightSave.pack_call). resume_check --rc=winds looks at every attack of every kind.
const GOES_ON: Array[StringName] = [&"state", &"st", &"token", &"token_ranged", &"token_charge", &"token_spent", &"turns", &"long_wind",
	&"armor", &"no_flinch", &"targetable", &"lane_on", &"lane_dir", &"lane_len", &"lane_w"]
const GOES_ON_T: Array[StringName] = [&"token_at", &"lane_t0"]
const GOES_ON_P: Array[StringName] = [&"lane_from"]


func go_on(kept: Array[StringName], clocks: Array[StringName] = [], places: Array[StringName] = [], things: Array[StringName] = []) -> Dictionary:
	var d := FightSave.take(self, kept, clocks)
	FightSave.take_more(self, d, places, things)
	if state != &"spawn" and not posted:
		var on := FightSave.take(self, GOES_ON, GOES_ON_T)
		FightSave.take_more(self, on, GOES_ON_P)
		d["on"] = on
	elif posted:
		d["st"] = st
	if G.ticks - _own_n <= 1:
		d["pace"] = _own_v                   # (in the middle of a step, also of the way to its post)
	return d


## ... and back, over a body that stands there in &"idle". (A save from before this has no "on": it gives what it has.)
func go_back(d: Dictionary, kept: Array[StringName], clocks: Array[StringName] = [], places: Array[StringName] = [], things: Array[StringName] = []) -> void:
	FightSave.give(d, self, kept, clocks)
	FightSave.give(d, self, [&"st"])
	FightSave.give_more(d, self, places, things)
	if d.get("on") is Dictionary:
		FightSave.give(d["on"], self, GOES_ON, GOES_ON_T)
		FightSave.give_more(d["on"], self, GOES_ON_P)
	else:
		FightSave.give(d, self, [&"armor", &"no_flinch"])
		back_after(d)
	_own_v = d.get("pace", Vector2.ZERO)
	_own_n = G.ticks


## The older way, for a kind that does not name everything: what comes AFTER a blow — a recovery, an open moment — goes on where it was, with the turn it still
## holds; an attack that has not come down is begun anew.
func keep_after(d: Dictionary, states: Array[StringName]) -> void:
	if state in states:
		d["after"] = [state, st, token, token_ranged, token_charge]


func back_after(d: Dictionary) -> void:
	if not (d.get("after") is Array):
		return
	var a: Array = d["after"]
	set_state(StringName(String(a[0])))
	st = float(a[1])
	token = bool(a[2])
	token_ranged = bool(a[3])
	token_charge = bool(a[4])
	token_spent = token


## It has begun an attack that has not come down yet: it holds the turn and its warning has not fired, or its body is on the way.
## A run left now and taken up again has it stand there and ask first (FightSave).
func mid_attack() -> bool:
	return lane_on or (token and not token_spent)


## The law of the way out (World._fair) refuses an attack while the hero stands in a corner, where half of his ways out are walls: he
## would be safe there for good. Refused REFUSED_MAX times in a row it takes a longer run at it, so long that he can walk out of it.
const REFUSED_MAX := 10              # (it asks again every World.GATE_RETRY)
const WIND_LONG := 1.45
var refused: int = 0
var long_wind: bool = false          # the attack it is at now is such a one


func windup_mul() -> float:
	return (0.85 if affix == &"swift" else 1.0) * (WIND_LONG if long_wind or refused >= REFUSED_MAX else 1.0)


## How long a warning of `sec` takes this one (as _make_tele counts it).
func wind_of(sec: float) -> float:
	return maxf(sec * windup_mul(), 0.45)


func _make_tele(windup: float, amount: float, opts: Dictionary) -> Telegraph:
	var t := Telegraph.new()
	t.owner = self
	t.dur = maxf(windup * windup_mul(), 0.55 if is_boss else 0.45)
	t.amount = amount
	t.knock = float(opts.get("knock", 36.0))
	t.heavy = opts.get("heavy", false)
	t.then = opts.get("then", Callable())
	t.on_fire = opts.get("on_fire", Callable())
	t.follow = opts.get("follow", null)
	t.follow_offset = opts.get("follow_offset", Vector2.ZERO)
	t.track_until = float(opts.get("track", 0.0))
	t.track_mode = int(opts.get("track_mode", 0))
	t.lead = float(opts.get("lead", 0.0))
	t.lead_v = float(opts.get("lead_v", 0.0))
	t.silent = opts.get("silent", false)
	telegraphs.append(t)
	world.add_telegraph(t)
	last_atk_at = G.t
	if is_elite or poise or world.stage >= FIRM_FROM or banner_buffed() or committed():
		armor_until = maxf(armor_until, G.t + t.dur)
	grit_until = 0.0
	flash = 0.08
	pop_squash(0.9, 1.1)
	return t


## Circle on the ground. opts: knock, heavy, then(landed), on_fire(tele), follow, track (sec, with
## track_mode 1 = follow the player's position; lead = that many seconds ahead of him on his way, lead_v = and the time
## something that fast needs to get there), silent, hole (a safe middle
## of this radius: the way out is into it).
func warn_circle(center: Vector2, r: float, windup: float, amount: float, opts: Dictionary = {}) -> Telegraph:
	var t := _make_tele(windup, amount, opts)
	t.shape = Telegraph.Shape.CIRCLE
	t.pos = center
	t.r = r
	t.hole = float(opts.get("hole", 0.0))
	return t


## Circular sector (fan) from `center` toward `dir`.
func warn_sector(center: Vector2, r: float, dir: Vector2, half_deg: float, windup: float, amount: float, opts: Dictionary = {}) -> Telegraph:
	var t := _make_tele(windup, amount, opts)
	t.shape = Telegraph.Shape.SECTOR
	t.pos = center
	t.r = r
	t.dir = dir.normalized() if dir.length() > 0.01 else Vector2(facing, 0)
	t.half = deg_to_rad(half_deg)
	return t


## Straight strip from `from` along `dir` (charges, beams, dashes).
func warn_strip(from: Vector2, dir: Vector2, length: float, width: float, windup: float, amount: float, opts: Dictionary = {}) -> Telegraph:
	var t := _make_tele(windup, amount, opts)
	t.shape = Telegraph.Shape.STRIP
	t.pos = from
	t.dir = dir.normalized() if dir.length() > 0.01 else Vector2(facing, 0)
	t.length = length
	t.width = width
	return t


func cancel_telegraphs() -> void:
	for t in telegraphs:
		t.cancel()
	telegraphs.clear()


## Fire an enemy projectile. opts: style, knock, on_end(at, hit_something), on_hit(player, at), col, height, draw_fn (its own picture),
## lob ({to, dur, h}: it flies in an arc and collides with nobody; warn the circle where it lands, for as long as it flies).
func shoot(from: Vector2, dir: Vector2, proj_speed: float, proj_radius: float, amount: float, max_range: float, opts: Dictionary = {}) -> Projectile:
	var spec := {
		"team": 1, "pos": from, "vel": dir.normalized() * proj_speed, "radius": proj_radius, "amount": amount,
		"range": max_range, "style": opts.get("style", &"stone"), "col": opts.get("col", Pal.DARK),
		"knock": opts.get("knock", 24.0), "height": opts.get("height", 40.0),
	}
	for key: String in ["on_end", "on_hit", "draw_fn", "lob"]:
		if opts.has(key):
			spec[key] = opts[key]
	return world.shoot(spec)


# formation post ..........................................................................................

## Give this enemy a formation post. Called by World.spawn_enemy when its opts carry "post": true.
##   o: "arrive" &"stand" (default) | &"drop" | &"left" | &"right" | &"top" | &"bottom"
##      "release_in" seconds from now (spawn) until the time-based release
##      "squad", "row", "wake_r", "wake" (&"midline" = the Director releases it), "face" (±1)
func hold_post(at: Vector2, o: Dictionary) -> void:
	has_post = true
	posted = true
	post = at
	var how: StringName = o.get("arrive", &"stand")
	if how == &"drop":
		arrival = &"drop"
	elif Formations.is_walk(how):
		arrival = &"walk"
		_march_from = Formations.entry(at, how)
		position = _march_from
	else:
		arrival = &""
	release_at = G.t + float(o.get("release_in", 3.0))
	squad = int(o.get("squad", 0))
	row = int(o.get("row", 0))
	wake_r = float(o.get("wake_r", 0.0))
	var wk: StringName = o.get("wake", &"")
	wake_on = wk if wk == &"midline" else &""
	leash = EnemyDB.leash(kind)
	_post_face = int(o.get("face", 0))
	if _post_face != 0:
		facing = _post_face
	_post_hp = hp


## Leave the post: from now on think() runs. `alert` = it was attacked or approached, so the rest of
## its formation wakes too (World.alert_squad). Safe to call on an enemy that holds no post.
func release(alert: bool = false) -> void:
	if not posted:
		return
	posted = false
	arrival = &""
	targetable = true
	_leash_t0 = G.t
	no_token_until = maxf(no_token_until, G.t + RELEASE_GRACE)
	st = 0.0
	if stagger_t <= 0.0 and stun_t <= 0.0:
		pop_squash(0.88, 1.16)
	if alert:
		world.alert_squad(self)


## Where a leashed formation member may go when it wants to be at `goal`: no further from its post
## than its leash. LEASH_HOLD seconds after the release the leash starts to lengthen (so a kind whose
## range band does not fit round its post can still find a firing spot), but never past LEASH_MAX
## times its length: a caster holds its part of the court, it does not kite round the whole of it.
## Only a hero who stays out of its reach (far_t: down at the lower wall) draws it on, further and further.
func leashed(goal: Vector2) -> Vector2:
	if leash <= 0.0 or not has_post:
		return goal
	var grown := minf(maxf(0.0, G.t - _leash_t0 - LEASH_HOLD) * LEASH_GROW, leash * (LEASH_MAX - 1.0))
	return post + (goal - post).limit_length(leash + grown + maxf(0.0, far_t - LEASH_HOLD_FAR) * LEASH_GROW)


func march_speed() -> float:
	return maxf(speed, MARCH_MIN) * MARCH_MUL * speed_mul()


## The highest its feet may stand for its whole body to be under the top line (the HUD strip's lower edge).
func head_line() -> float:
	return Cfg.FIELD.position.y + minf(body_h * draw_scale, HEAD_ROOM_MAX) + HEAD_ROOM_PAD


## Damage the player directly (use telegraphs instead whenever possible).
func hurt_player(amount: float, knock: float = 36.0, heavy: bool = false) -> bool:
	return world.hurt_player(amount, position, knock, heavy)


# --- stacks & statuses (표식, 화약, 균열 ...) -------------------------------------------------------------

## Add `n` stacks of a status. Returns the new count (clamped to max_n).
func add_stack(id: StringName, n: int, max_n: int, dur: float) -> int:
	var s: Dictionary = _stacks.get(id, {"n": 0, "until": 0.0, "max": max_n})
	if G.t >= float(s.until):
		s.n = 0
	s.n = mini(max_n, int(s.n) + n)
	s.until = G.t + dur
	s.max = max_n
	_stacks[id] = s
	return s.n


func stack_n(id: StringName) -> int:
	if not _stacks.has(id):
		return 0
	var s: Dictionary = _stacks[id]
	return int(s.n) if G.t < float(s.until) else 0


## Remove up to `n` stacks (-1 = all). Returns how many were removed.
func take_stack(id: StringName, n: int = -1) -> int:
	var have := stack_n(id)
	if have <= 0:
		return 0
	var took := have if n < 0 else mini(n, have)
	_stacks[id].n = have - took
	return took


## "받는 피해 증가" debuff: additive, all sources share one +50% cap.
func add_vuln(id: StringName, add: float, dur: float) -> void:
	_vuln[id] = {"add": add, "until": G.t + dur}


func vuln_mul() -> float:
	var total := 0.0
	for k in _vuln:
		if G.t < float(_vuln[k].until):
			total += float(_vuln[k].add)
	return 1.0 + minf(total, 0.5)


## THE BOSS the player knows: a boss body, or the leader of a boss round's formation (its health stands in
## the bar at the top). Whatever a card or a skill says about "보스" goes by this, never by is_boss alone.
func leads() -> bool:
	return is_boss or is_champ


## "정예와 보스": the ones 보스 사냥 and 보스 흡혈 are about.
func big() -> bool:
	return is_boss or is_champ or is_elite


## THE BIG ONES CANNOT BE HELD BY STUNS ALONE. Some jobs stun with every third plain blow, sooner than a warning fills: a leader
## (큰형님 and 씨름꾼 also when they do not lead) would never finish one. So a stun that has broken one of its warnings makes the next
## ones firm: for FIRM_TIME nothing stuns it out of a warning. Between warnings it is stunned as ever.
const FIRM_TIME := 6.0
var firm_until: float = 0.0


func firm() -> bool:
	return leads()


## What it was at (`was` = its state) has been broken off: by a stun, by a blow, by something it has to stare at. Whoever begins the same
## thing again the moment he can blinks at the player with a warning that never comes to anything: a kind waits until again_at().
func on_break(_was: StringName) -> void:
	pass


## From when it may begin again: `share` of the pause it takes after a whole one, and not before it can move. (1.0 = what it has put in the
## hero's way already stays there: that counts as a whole one.)
const BROKEN := 0.5

func again_at(pause: float, share: float = BROKEN) -> float:
	return maxf(G.t + stun_t, stare_until) + tempo(pause) * share


## A leader is stunned for 0.3 of the time everybody else is.
func stun(sec: float) -> void:
	if leads():
		sec *= 0.3
	if sec <= 0.0:
		return
	if firm() and not is_boss and not telegraphs.is_empty():
		if G.t < firm_until:
			return
		firm_until = G.t + FIRM_TIME
	stun_t = maxf(stun_t, sec)
	if not is_boss:
		_break_off()


func _break_off() -> void:
	var was := state
	cancel_telegraphs()
	release_token()
	set_state(&"idle")
	on_break(was)


## It forgets what it was about to do and stands there looking at him, with open eyes: nobody struck it.
var stare_until: float = -1.0


func stare(sec: float) -> void:
	if lane_on and not is_boss:
		return                           # already rushing: it cannot stop to look
	if leads():
		sec *= 0.3
	stare_until = maxf(stare_until, G.t + sec)
	if not is_boss:
		_break_off()


# --- damage -------------------------------------------------------------------------------------------

func flinch(dur: float = FLINCH_TIME) -> void:
	if armored() or no_flinch or is_boss:
		return
	if token:
		world.token_wasted(self)         # the turn it held came to nothing: the crowd gets (part of) it back
	cancel_telegraphs()
	release_token()
	stagger_t = maxf(stagger_t, dur)
	var lock := flinch_lock()
	_flinches = _flinches + 1 if G.t - _flinch_at <= GRIT_WINDOW else 1
	if _flinches >= (GRIT_HITS if world.heat < 9 else GRIT_HITS_LATE):
		_flinches = 0
		grit_until = G.t + GRIT_TIME
	if G.t < grit_until:
		lock = dur                       # juggled enough: it answers as soon as it has its feet back
	_flinch_at = G.t
	_feint_t = -1.0
	no_token_until = G.t + lock
	var was := state
	set_state(&"idle")
	on_break(was)
	on_flinch()


## Apply a resolved hit (h.amount is final). Called by the world only.
## The body's answer is the same for every enemy: it BLINKS (flat white, then flat ink, no
## fade), it is squashed along the hit and springs back, and it is knocked away with a snap —
## bigger bodies slide less, elites half, bosses and armoured ones not at all.
func apply_hit(h: Hit) -> void:
	if plating > 0 and h.src != &"dot" and not h.settled:
		h.amount *= 0.6
		plating -= 1
		if plating == 0:
			G.fx.shards(chest(), 6, Pal.ENEMY)
	if banner_buffed() and h.src != &"dot" and not h.settled:
		h.amount *= 0.8
	Tally.hit(h, self, minf(h.amount, hp))
	hp -= h.amount
	last_hit = h
	if armor:
		hp_bar_until = G.t + 2.5      # (only a body in armour of its own says how much is left: a bar over everyone is a second crowd)
	if h.src != &"dot":
		var row: Dictionary = Feel.row(h.feel)
		var d := h.dir if h.dir != Vector2.ZERO else (position - h.origin)
		if d.length_squared() < 0.0001:
			d = Vector2(-facing, 0.0)
		var small := h.feel == &"proc"
		# white, then one dark tone all over. The white frame needs a drawing behind the body to stand on
		# (the starburst, a blast); on bare paper it would only make the body vanish, so small hits
		# go straight to the dark one. Never black: in a crowd under fire those are blots that flicker (Pal.STRUCK).
		var style: StringName = row.style
		var pw: float = row.power
		var touch := Touch.of(h)               # whose hand it was: how the body gives, slides and shakes
		if not touch.is_empty():
			pw += float(touch.plus)            # his mark is drawn that much bigger: the body answers the same size
		var full := 1.6 if style == &"cut" and touch.is_empty() else 1.0
		var backed := (pw >= full and style != &"none") or h.crit or h.explosion or hp <= 0.0
		if not touch.is_empty():
			backed = backed and bool(touch.under)
		# the same sum Feel.hit sizes the starburst by: a big burst stays solid for two frames, and
		# the body stays white on it for as long
		var total := pw + Feel.bite(self, h) + (1.0 if h.crit else 0.0) + (1.0 if hp <= 0.0 and h.is_direct() else 0.0)
		hurt_dir = d.normalized()
		hurt_until = G.t + (0.07 if small else HURT_LOOK)
		_solid_until = G.rt + 0.03 if radius * draw_scale >= BIG_BODY else -1.0
		hit_blink(Pal.LIGHT if backed else Pal.STRUCK, Pal.STRUCK, 0.017 if total >= 1.6 else 0.0, 0.017 if small else 0.034)
		var sq: float = float(row.squash) + (0.06 if h.crit else 0.0)
		if touch.is_empty():
			shake_kind = &""
			jitter = 0.05
		else:
			sq *= float(touch.squash)
			# (reduced effects: every job gets the plain short shiver, or none)
			shake_kind = touch.shake if not Save.reduce_fx or touch.shake == &"none" else &""
			jitter = float(SHAKES[shake_kind]) * (0.6 if small or pw < 1.0 else 1.0)
		if is_boss:
			sq *= 0.35
		elif is_elite or armored():
			sq *= 0.6
		if sq > 0.0:
			hit_squash(d, sq)
			# and it leans back from the blow (the pose the freeze holds); small ones lean further
			hit_reel(d, sq * (1.15 if radius <= 22.0 else 0.8))
		if not h.no_flinch:
			flinch()
		var k := h.knock if h.knock >= 0.0 else float(row.knock)
		if not touch.is_empty():
			# (a distance the job has written itself is never made shorter: a card may have promised it)
			k *= float(touch.knock) if h.knock < 0.0 else maxf(1.0, float(touch.knock))
		var lh := h.launch
		if h.crit:
			k *= 1.25
		if hp <= 0.0:
			# a kill throws the body — further the more the blow overkilled it (a grown build sends
			# them flying), and never two bodies of one swing along the same line
			overkill = clampf(-hp / maxf(max_hp, 1.0), 0.0, 2.0)
			k = clampf(k * 1.6, 70.0, 170.0) * (1.0 + 0.25 * minf(overkill, 1.5))
			d = d.rotated((float((seed_id * 37) % 100) / 100.0 - 0.5) * 0.6)
		if is_boss or armored():
			k = 0.0
			lh = 0.0
		else:
			k *= clampf(20.0 / maxf(radius, 1.0), 0.6, 1.2)
			if big():
				k *= 0.5
			if lh <= 0.0 and k >= 30.0 and hp > 0.0:
				lh = minf(k * 0.22, 22.0)     # a real blow takes the feet off the floor for a moment
		knockback(d, k, lh)
		if h.stun > 0.0:
			stun(h.stun)
	if hp <= 0.0 and not dead:
		die(h)


const HURT_LOOK := 0.11


## A blow that does not paint it solid (Feel.hit: only the body or two that carry the big mark are solid ink, or a
## crowd struck at once is one black mass): the flat tone goes at once, the struck face stays.
func tone_off() -> void:
	_blink_on = false
	tone_clear()


## A body as big as a door is solid for two frames of real time only, frozen or not: held black through a whole
## freeze it is a hole in the picture and hides the mark that lies on it.
const BIG_BODY := 34.0
var _solid_until: float = -1.0


func blink_step(rdt: float) -> void:
	super(rdt)
	if _blink_on and _solid_until > 0.0 and G.rt >= _solid_until:
		_solid_until = -1.0
		tone_off()
		queue_redraw()


## HOW A STRUCK BODY TREMBLES (Touch.shake says which), and for how many seconds of the moving world.
## A freeze holds it at its widest: the shiver runs on real time.
const SHAKES := {&"": 0.05, &"none": 0.05, &"ring": 0.26, &"steps": 0.17, &"stamp": 0.07, &"twitch": 0.15, &"flop": 0.24}


const SKIPS := [-7.0, 5.0, 0.0, 6.0, -4.0]


static func shiver(kind: StringName, left: float, rt: float) -> Vector2:
	match kind:
		&"":
			return Vector2(sin(rt * 90.0) * 3.0, 0.0)
		&"ring":
			# struck iron: fast, wide, dying away
			return Vector2(sin(rt * 135.0) * 5.0 * minf(1.0, left / 0.2), 0.0)
		&"steps":
			# a bad picture: it stands three frames in one place, then in another
			return Vector2(SKIPS[int(rt * 20.0) % 5], 0.0)
		&"stamp":
			# driven into the floor
			return Vector2(0.0, absf(sin(rt * 70.0)) * 4.0)
		&"twitch":
			return Vector2(sin(rt * 151.0) * 5.0, sin(rt * 97.0) * 2.0)
		&"flop":
			return Vector2(sin(rt * 40.0) * 6.0 * minf(1.0, left / 0.2), 0.0)
	return Vector2.ZERO


## Dead: the body is thrown along the killing blow as a flat silhouette (Fx tumbles it) and World
## pops it a moment later (Feel.enemy_burst). `h` is null when the director clears the floor.
func die(h: Hit) -> void:
	dead = true
	targetable = false
	hp = 0.0
	dying_t = Feel.pop_lead() if h != null else 0.0
	cancel_telegraphs()
	release_token()
	var d := Vector2.ZERO
	if h != null and h.src != &"dot":
		d = h.dir if h.dir != Vector2.ZERO else (position - h.origin)
		d = d.normalized() if d.length_squared() > 0.0001 else Vector2.ZERO
	reel_clear()
	if not is_boss:
		G.fx.corpse(self, d)
	on_death(h)
	world.on_enemy_dead(self, h)


# --- tick -------------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	if dying_t >= 0.0:
		dying_t += dt
		squash = Vector2(1.0 + dying_t * 1.2, 1.0 + dying_t * 1.2)
		var from_y := position.y
		tick_body_light(dt)
		_keep_head_in(from_y)
		queue_redraw()
		return
	st += dt
	var stood := position
	if state == &"spawn":
		if spawn_delay > 0.0:
			spawn_delay -= dt
			st = 0.0
			return
		if not _arrived:
			_arrive_begin()
		if state == &"spawn" and st >= SPAWN_TIME:
			targetable = true
			no_token_until = G.t + 0.8
			set_state(&"idle")
			pop_squash(0.8, 1.2)
			_post_hp = hp
			if not has_post:
				Sfx.play(&"enemy_leap", 0.35, 0.7)
	elif posted:
		_tick_post(dt)
	elif stagger_t > 0.0:
		stagger_t -= dt
	elif stun_t > 0.0:
		pass
	elif G.t < stare_until:
		face_player()
	else:
		var y0 := position.y
		intent = &""
		var fool := world.lure_for(self)
		if fool == null:
			think(dt)
		else:
			world.think_of(self, fool.position, dt)
		_stay_under_top(y0)
	mo.tick(position - stood, facing, z <= 0.5, draw_scale, dt)
	off_screen_t = 0.0 if world.on_screen(position, 20.0) else off_screen_t + dt
	var outside := posted and arrival == &"walk" and not targetable
	var keep := position
	tick_body(dt)
	if outside:
		position = keep              # still walking in from outside the court: not clamped to it yet
	else:
		_keep_head_in(keep.y)
		if posted and arrival == &"" and state != &"spawn" and absf(squash.y - 1.0) < 0.07:
			# standing at the post: breathe, each on its own beat (eased in, so a pop settles into it)
			var b := sin(G.t * (2.3 + float(seed_id % 7) * 0.12) + float(seed_id % 628) * 0.01) * 0.05
			squash = squash.lerp(Vector2(1.0 - b, 1.0 + b), 1.0 - exp(-17.0 * dt))
	if use_rig:
		Rig.solve(pose, j, rig_scale)
	# THE DRAW BUDGET (see the note at draw_reach), written out here: it runs for every body, every tick.
	var at := position
	var reach := DRAW_REACH * maxf(draw_scale, 1.0)
	if at.x < sheet_x0 - reach or at.x > sheet_x1 + reach or at.y < sheet_y0 - reach or at.y > sheet_y1 + reach:
		return
	if on_twos and ((G.frame + seed_id) & 1) == 1 and calm():
		return
	queue_redraw()


## The spawn delay is over: start the arrival. Nothing arrives on top of the hero.
func _arrive_begin() -> void:
	_arrived = true
	if not has_post:
		return
	post = world.clear_of_hero(post, SAFE_R)
	match arrival:
		&"drop":
			position = post
			_drop_h = post.y - Cfg.VIEW.position.y + DROP_ABOVE
			_drop_t = 0.0
			z = _drop_h
			vz = 0.0
			targetable = false
			set_state(&"idle")
			face_player()
		&"walk":
			position = _march_from
			targetable = false
			set_state(&"idle")
		_:
			position = post
			st = SPAWN_TIME - POP_TIME


## Holding a formation post: finish the arrival, then stand, watch the hero and wait for a reason to
## leave (see the header). think() does not run here.
func _tick_post(dt: float) -> void:
	if arrival == &"drop":
		# its shadow stands on the post first; then the body streaks down from above the screen
		_drop_t += dt
		var u := clampf((_drop_t - DROP_WARN) / DROP_FALL, 0.0, 1.0)
		if u < 1.0:
			z = maxf(_drop_h * (1.0 - lerpf(u, u * u, 0.6)), 1.0)
			vz = 0.0
			if u > 0.0:
				squash = Vector2(0.8, 1.28)
			return
		_land()
	elif arrival == &"walk":
		_march(dt)
		if not targetable:
			return                   # still outside the court
	elif _post_face == 0:
		face_player()
	if hp < _post_hp - 0.001 or stun_t > 0.0:
		release(true)
	elif G.t >= release_at:
		release(false)
	elif wake_r > 0.0 and dist_to_player() <= wake_r + radius:
		release(true)


func _land() -> void:
	arrival = &""
	z = 0.0
	vz = 0.0
	targetable = true
	_post_hp = hp
	release_at = maxf(release_at, G.t + 0.2)
	pop_squash(1.42, 0.6)
	_fx_land()


func _floor_dust(n: int, speed: float) -> void:
	G.fx.foe_dust(position, n, speed)


func _fx_land() -> void:
	G.fx.foe_dust(position, 5)
	G.fx.shake(0.1, 0.35)
	Sfx.play(&"jump_land", 0.45, 0.85 + float(seed_id % 5) * 0.06)


func _march(dt: float) -> void:
	var v := post - position
	var d := v.length()
	var px := 0.0
	if d > 0.5:
		var from := position
		go(v / d * minf(minf(march_speed(), 26.0 + d * WALK_EASE), d / dt), dt)
		px = position.distance_to(from)
		if absf(v.x) > 6.0:
			face_to(v.x)
	on_march(dt, px)
	if not targetable and Cfg.ARENA.grow(-Cfg.ARENA_PAD).has_point(position) and position.y >= minf(head_line(), post.y) - 0.5:
		targetable = true            # its whole body has stepped into the court: now it can be fought
		_post_hp = hp
	if d <= 1.0:
		arrival = &""
		z = 0.0
		vz = 0.0
		pop_squash(1.14, 0.88)


## Knockback never carries a body up out of the top of the court: its feet stop where its head would
## cross the top line. (A body that walked higher by itself is only kept from being pushed further.)
func _keep_head_in(y_before: float) -> void:
	if position.y < y_before:
		position.y = maxf(position.y, minf(y_before, head_line()))


## ... nor does it walk up there by itself — unless the hero stands that high too, so that no spot
## of the court is ever out of an enemy's reach.
func _stay_under_top(y_before: float) -> void:
	if position.y < y_before:
		var line := head_line()
		if position.y < line and world.player.position.y > line:
			position.y = minf(y_before, line)


func tick_body_light(dt: float) -> void:
	if push != Vector2.ZERO:
		position += push * dt
		push = push.move_toward(Vector2.ZERO, KNOCK_DECEL * dt)
	position = Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)


# --- drawing ------------------------------------------------------------------------------------------
# The base draws what every enemy shares; draw_body() draws the creature.
#   spawn-in   a flat mark grows on the spot (drawn by the world, see spawn_mark()), then the body
#              SPROUTS out of it: a flat line that shoots up tall and hands over to the pop_squash
#              the tick gives it. In place — nothing is ever drawn outside the court. No portal, no fade.
#   draw_sq    the squash / stretch for THIS frame (Actor.squash, or the sprout's own). The base puts it
#              into the transform, which is right for bodies drawn with plain Ink calls; a body drawn
#              with Kit calls Kit.begin(self) first, which takes the transform back to uniform and
#              deforms the SHAPE instead, so its line keeps one weight.
#   draw_at    where the feet are drawn this frame (hit jitter, height above the ground)
# Above the head, only when there is something to say: stun, a small HP bar on elites and armoured bodies (FoeBars),
# the elite mark, status pips. No frames, no labels.

const POP_FROM := 0.7            # share of SPAWN_TIME at which the body sprouts (the last 0.18 s)

var draw_sq: Vector2 = Vector2.ONE
var draw_at: Vector2 = Vector2.ZERO

# ---- THE DRAW BUDGET -----------------------------------------------------------------------------
# A body's _draw is the most expensive thing an enemy does (0.03 - 0.16 ms of script each), and a
# canvas item KEEPS its last drawing: when _draw is not run again the engine shows that drawing at
# the node's new position for free. So tick() ends by asking whether a new drawing is due:
#   off the sheet   a body further than DRAW_REACH outside the view (plus the bleed a camera kick can
#                   show) is not drawn at all; it is drawn again a long way before it can be seen
#   on twos         OFF as shipped (twos_from = 9999). When on: from `twos_from` bodies on the sheet, a
#                   body that only walks or stands (calm()) gets a new drawing every SECOND frame;
#                   its position still moves every frame. Anything that is a reaction or an action
#                   is drawn at once and every frame: struck, shaking, flashing, squashed, staggered,
#                   stunned, in the air, knocked back, warning, attacking, arriving, dying, bosses,
#                   and the first 0.12 s of idle.
#                   Why off: it SHOWS. Held against the every-frame drawing, frame by frame, a late
#                   round differs in up to 1.8 % of its pixels (a walking body's drawing lags the
#                   ground it slides over; a standing one eases its pose at half the rate), and it
#                   halves whatever a new enemy does in its idle state. It buys 10 to 16 % of the
#                   script time in a crowd of 13+ and nothing below 10 bodies. `twos_from = 10`
#                   turns it on (numbers and pictures: OUT/final/PICTURES.md, REVIEW.md).
# (A hit-stop frame redraws only the bodies that shiver: see World._step.)
# World.draw_budget() fills the statics below once a frame, before the bodies tick.
const DRAW_REACH := 200.0
const TWOS_MAX_STEP := 0.0225    # on twos only when the frame's real step is shorter than this (45 frames a second or more)
static var twos_from: int = 9999 # 9999 = never (as shipped); 10 = the crowd rule described above
static var hold_frozen: bool = true      # false = every body is drawn again on a hit-stop frame (the probe's A/B switch)
static var on_twos: bool = false
static var sheet_x0: float = -1.0e9
static var sheet_x1: float = 1.0e9
static var sheet_y0: float = -1.0e9
static var sheet_y1: float = 1.0e9

# the small marks over a head, drawn (tools/fx/base.py)
static var A_DAZE := Brush.art(&"base", &"daze")
static var A_RANK := Brush.art(&"base", &"rank")
static var A_DAB := Brush.art(&"base", &"dab")


## Only walking or standing: nothing about it is an answer to a blow or the start of one.
func calm() -> bool:
	return state == &"idle" and st > 0.12 and not is_boss and not preview and telegraphs.is_empty() \
		and stagger_t <= 0.0 and stun_t <= 0.0 and flash <= 0.0 and jitter <= 0.0 and G.t >= hurt_until \
		and z <= 0.0 and push == Vector2.ZERO \
		and absf(squash.x - 1.0) < 0.02 and absf(squash.y - 1.0) < 0.02


## How high above the ground the body is DRAWN (a launch, a hop); 0 = standing.
## The world puts a small flat mark under anything that is up.
func air_h() -> float:
	return z


## 0..1 while the spot where this body is about to appear is marked on the ground (it grows);
## 0 = no mark (not spawning, or already sprouting).
func spawn_mark() -> float:
	if state != &"spawn" or spawn_delay > 0.0:
		return 0.0
	var f := st / (SPAWN_TIME * POP_FROM)
	return Mx.ease(Mx.E.OUT_CUBIC, clampf(f, 0.0, 1.0)) if f < 1.15 else 0.0


func _draw() -> void:
	draw_sq = Vector2.ONE
	draw_at = Vector2.ZERO
	if preview:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * draw_scale, draw_scale))
		draw_body()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if state == &"spawn":
		var f := clampf(st / SPAWN_TIME, 0.0, 1.0)
		if spawn_delay > 0.0 or f < POP_FROM:
			return
		# a flat line on the ground that shoots up into the (0.8, 1.2) pop the tick sets at SPAWN_TIME
		var v := Mx.ease(Mx.E.OUT_CUBIC, (f - POP_FROM) / (1.0 - POP_FROM))
		draw_sq = Vector2(1.35, 0.06).lerp(Vector2(0.8, 1.2), v)
	else:
		draw_at = Vector2(0.0, -z)
		if jitter > 0.0:
			draw_at += shiver(shake_kind, jitter, G.rt)
		draw_sq = squash
	draw_set_transform(draw_at, 0.0, Vector2(face_w() * draw_sq.x * draw_scale, draw_sq.y * draw_scale))
	draw_body()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dying_t >= 0.0 or state == &"spawn":
		return
	var top := head_y()
	if stun_t > 0.0:
		# a dry scrawl going round the head, another drawing twelve times a second (it stays under the bar)
		Brush.put(self, A_DAZE, int(G.t * 12.0 + float(seed_id)) % 3, 0, Vector2(0.0, top + 5.0), Vector2.RIGHT, 17.0, Pal.ENEMY, Brush.FLAT)
	if bar_y() < INF:
		top -= BAR_ROOM                    # (the bar itself: FoeBars, over the whole crowd)
	elif stun_t > 0.0:
		top -= 8.0
	if is_elite:
		_elite_mark(Vector2(0.0, top - 4.0))
		top -= 18.0
	_draw_stacks(top)


## Where the marks over his head begin, from his feet (a node's y: up is less).
func head_y() -> float:
	return -(body_h * draw_scale) - z - 12.0


const BAR_ROOM := 14.0           # from the middle of the bar to the first mark over it: nothing touches the bar


## The middle of his health bar from his feet; INF = he shows none (whole, a boss, an ordinary body, coming or falling).
func bar_y() -> float:
	if is_boss or hp >= max_hp or dying_t >= 0.0 or state == &"spawn" or not (is_elite or G.t < hp_bar_until) or not visible:
		return INF
	return head_y() - 2.0


## The one mark an elite carries: a small crown slapped down over its head, Pal.ELITE with an ink edge. It boils.
func _elite_mark(c: Vector2) -> void:
	Brush.put(self, A_RANK, int(G.t * 6.0 + float(seed_id)) % 3, 0, c, Vector2.RIGHT, 9.6, Pal.ELITE)


## Status pips (표식, 화약 …): a short row of dots or ticks in the status's own colour.
func _draw_stacks(top: float) -> void:
	var row := 0
	for id in _stacks:
		var n := stack_n(id)
		if n <= 0:
			continue
		var style: Dictionary = STACK_STYLE.get(id, {"shape": "dot", "col": Pal.DARK})
		var c: Color = style.col
		var x0 := -(n - 1) * 4.0
		var y := top - row * 9.0
		for i in n:
			var x := x0 + i * 8.0
			if style.shape == "tick":
				Brush.put(self, A_DAB, 1, i + seed_id, Vector2(x, y), Vector2.RIGHT, 3.5, c, Brush.FLAT)
			else:
				Brush.put(self, A_DAB, 0, i + seed_id, Vector2(x, y), Vector2.RIGHT, 3.7, c, Brush.FLAT)
		row += 1
