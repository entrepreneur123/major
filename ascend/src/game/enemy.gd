class_name Enemy
extends Actor
## Base class for every enemy. Subclasses (src/enemies/*.gd) override setup(), think() and
## draw_body(); everything else (spawn-in, flinch, knockback, stacks, HP bar, death) is shared.
##
## ---- Writing an enemy -----------------------------------------------------------------------------
##   func setup() -> void          set radius, body_h, any state. hp / dmg / speed are already
##                                 filled from EnemyDB and scaled for the stage.
##   func think(dt) -> void        AI, called every frame while not spawning / staggered / stunned.
##                                 Drive it with `state` + `st` (seconds in the state) and set_state().
##   func draw_body() -> void      draw in FIGURE space (origin at the feet, +x = facing, y down).
##                                 Use tint() for the body colour so hit flashes work.
##   Attacks MUST be telegraphed: warn_circle / warn_sector / warn_strip draw the true hit area on
##   the ground, damage the player if it is inside when the windup ends, then call `then`.
##   Regular enemies must hold an attack token before starting a windup: if want_token(): ...
##   (the base class releases it on flinch / death; call release_token() when the attack is over).
##   Minimum windup 0.45 s (bosses 0.55 s). Every attack must be escapable by walking.
##   Sequencing: after(sec, func) runs later on the world clock and is skipped if this enemy died.
##   Body colours: Ink.INK_SOFT body (tint()), Ink.PAPER details, Ink.RED only for the dangerous bit.

const SPAWN_TIME := 0.6
const FLINCH_TIME := 0.25

var kind: StringName = &""
var title: String = ""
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
var banner_until: float = 0.0        # a 기수's aura: faster, wind-up armor, takes less damage while G.t < this
var poise: bool = false              # true = its own wind-ups cannot be flinched away (set in setup() by
                                     # every specialist; fodder leaves it false so crowds stay juggle-able)
var state: StringName = &"spawn"
var st: float = 0.0
var token: bool = false
var token_ranged: bool = false
var token_charge: bool = false
var no_token_until: float = 0.0
var stagger_t: float = 0.0
var hp_bar_until: float = 0.0
var dying_t: float = -1.0            # >= 0: dying (swells, then bursts)
var body_col: Color = Ink.INK_SOFT
var draw_scale: float = 1.0
var plating: int = 0                 # 강철 affix: hits left on the plating
var seed_id: int = 0
var last_hit: Hit = null
var telegraphs: Array[Telegraph] = []
var spawn_delay: float = 0.0
var off_screen_t: float = 0.0
var orb_drop: bool = false
var no_orbs: bool = false            # true = never drops a heal orb, not even the random one (분열 조각)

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


## Called before damage is applied: guards may scale h.amount and set h.blocked.
func modify_hit(_h: Hit) -> void:
	pass


func on_flinch() -> void:
	pass


func on_death(_h: Hit) -> void:
	pass


# --- helpers for subclasses ---------------------------------------------------------------------------

func tint() -> Color:
	if dying_t >= 0.0:
		return Ink.INK
	return Ink.RED if flash > 0.0 else body_col


func set_state(s: StringName) -> void:
	state = s
	st = 0.0


func to_player() -> Vector2:
	return world.player.position - position


func dist_to_player() -> float:
	return position.distance_to(world.player.position)


func face_player() -> void:
	var dx := world.player.position.x - position.x
	if absf(dx) > 4.0:
		facing = 1 if dx > 0.0 else -1


func move_speed() -> float:
	var m := speed * speed_mul()
	if affix == &"swift":
		m *= 1.3
	if banner_buffed():
		m *= 1.3
	if off_screen_t > 3.0:
		m *= 1.5
	if world.frenzy:
		m *= 1.4
	return m


## Walk toward a point (with separation from other enemies). Returns the distance left.
func walk_to(target: Vector2, dt: float, speed_mult: float = 1.0) -> float:
	var v := target - position
	var d := v.length()
	if d > 1.0:
		position += v / d * minf(d, move_speed() * speed_mult * dt)
		if absf(v.x) > 6.0:
			facing = 1 if v.x > 0.0 else -1
	separate(dt)
	return d


## Keep a comfortable distance from other enemies (no stacking on one spot).
func separate(dt: float, min_gap: float = 40.0) -> void:
	for o: Enemy in world.enemies:
		if o == self or o.dead:
			continue
		var v := position - o.position
		var want := maxf(min_gap, radius + o.radius)
		var d := v.length()
		if d < want:
			if d < 0.01:
				v = Vector2(1, 0).rotated(float(seed_id % 628) / 100.0)
				d = 1.0
			position += v / d * (want - d) * minf(1.0, 6.0 * dt)


## Strafe around the player at `ring` px while waiting for an attack token.
func circle_player(ring: float, dt: float, speed_mult: float = 0.6) -> void:
	var v := to_player()
	var d := v.length()
	if d < 1.0:
		return
	var n := v / d
	var side := n.orthogonal() * (1.0 if seed_id % 2 == 0 else -1.0)
	var radial := clampf((d - ring) / 60.0, -1.0, 1.0)
	position += (n * radial + side * 0.55).limit_length(1.0) * move_speed() * speed_mult * dt
	face_player()
	separate(dt)


## Ranged spacing for a PORTRAIT view: hold a distance between `d_min` and `d_max` from the hero
## while staying where the player can see the threat. The screen shows only ~400 world px to each
## side but ~600 up and ~500 down, so the goal point is squeezed to |dx| <= `max_dx` and the rest of
## the distance is taken vertically (above the hero by preference when already above, else below).
## Returns true while it is inside the band (a good moment to start aiming).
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
	goal = Mx.clamp_to_rect(goal, Cfg.ARENA, Cfg.ARENA_PAD + 20.0)
	var off := goal - position
	var inside := d >= d_min and d <= d_max and absf(v.x) <= max_dx + 30.0
	if off.length() > 8.0:
		position += off.limit_length(move_speed() * speed_mult * dt)
		separate(dt)
	face_player()
	return inside


## Ask the attack director for a token. Bosses always get one.
func want_token(ranged: bool = false, charge: bool = false) -> bool:
	if token:
		return true
	return world.request_token(self, ranged, charge)


func release_token() -> void:
	if token:
		world.release_token(self)


## Run `fn` after `sec` seconds of world time, unless this enemy died first.
func after(sec: float, fn: Callable) -> void:
	world.defer(sec, func() -> void:
		if is_instance_valid(self) and not dead:
			fn.call())


func armored() -> bool:
	return armor or G.t < armor_until


## Inside a 기수's banner aura (the bannerman refreshes `banner_until` every tick).
func banner_buffed() -> bool:
	return G.t < banner_until


func windup_mul() -> float:
	return 0.85 if affix == &"swift" else 1.0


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
	t.silent = opts.get("silent", false)
	telegraphs.append(t)
	world.add_telegraph(t)
	if is_elite or poise or world.stage >= 12 or banner_buffed():
		armor_until = maxf(armor_until, G.t + t.dur)
	flash = 0.08
	pop_squash(0.9, 1.1)
	return t


## Circle on the ground. opts: knock, heavy, then(landed), on_fire(tele), follow, track (sec, with
## track_mode 1 = follow the player's position), silent.
func warn_circle(center: Vector2, r: float, windup: float, amount: float, opts: Dictionary = {}) -> Telegraph:
	var t := _make_tele(windup, amount, opts)
	t.shape = Telegraph.Shape.CIRCLE
	t.pos = center
	t.r = r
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


## Fire an enemy projectile. opts: style, knock, on_end, col.
func shoot(from: Vector2, dir: Vector2, proj_speed: float, proj_radius: float, amount: float, max_range: float, opts: Dictionary = {}) -> Projectile:
	var spec := {
		"team": 1, "pos": from, "vel": dir.normalized() * proj_speed, "radius": proj_radius, "amount": amount,
		"range": max_range, "style": opts.get("style", &"stone"), "col": opts.get("col", Ink.INK),
		"knock": opts.get("knock", 24.0), "height": opts.get("height", 40.0),
	}
	if opts.has("on_end"):
		spec["on_end"] = opts.on_end
	return world.shoot(spec)


## Damage the player directly (use telegraphs instead whenever possible).
func hurt_player(amount: float, knock: float = 36.0, heavy: bool = false) -> bool:
	return world.hurt_player(amount, position, knock, heavy)


# --- stacks & statuses (낙인, 화약, 균열 ...) -------------------------------------------------------------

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


func stun(sec: float) -> void:
	if is_boss:
		sec *= 0.3
	if sec <= 0.0:
		return
	stun_t = maxf(stun_t, sec)
	if not is_boss:
		cancel_telegraphs()
		release_token()
		set_state(&"idle")


# --- damage -------------------------------------------------------------------------------------------

func flinch(dur: float = FLINCH_TIME) -> void:
	if armored() or no_flinch or is_boss:
		return
	cancel_telegraphs()
	release_token()
	stagger_t = maxf(stagger_t, dur)
	no_token_until = G.t + 0.8
	set_state(&"idle")
	on_flinch()


## Apply a resolved hit (h.amount is final). Called by the world only.
func apply_hit(h: Hit) -> void:
	if plating > 0 and h.src != &"dot":
		h.amount *= 0.6
		plating -= 1
		if plating == 0:
			G.fx.shards(chest(), 6, Ink.PAPER)
			G.fx.text(chest() + Vector2(0, -30), "강철 파괴", Ink.INK, 20)
	if banner_buffed() and h.src != &"dot":
		h.amount *= 0.8
	hp -= h.amount
	last_hit = h
	flash = 0.09
	jitter = 0.12
	hp_bar_until = G.t + 2.5
	if h.src != &"dot":
		pop_squash(0.84, 1.14)
		if not h.no_flinch:
			flinch()
		var k := h.knock if h.knock >= 0.0 else float(Feel.TABLE.get(h.feel, Feel.TABLE[&"light"]).knock)
		var lh := h.launch
		if h.crit:
			k *= 1.25
		if hp <= 0.0:
			k *= 1.6
		if is_boss or armored():
			k = 0.0
			lh = 0.0
		elif is_elite:
			k *= 0.5
		var d := h.dir if h.dir != Vector2.ZERO else (position - h.origin)
		knockback(d, k, lh)
		if h.stun > 0.0:
			stun(h.stun)
	if hp <= 0.0 and not dead:
		die(h)


func die(h: Hit) -> void:
	dead = true
	targetable = false
	hp = 0.0
	dying_t = 0.0
	cancel_telegraphs()
	release_token()
	on_death(h)
	world.on_enemy_dead(self, h)


# --- tick -------------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	if dying_t >= 0.0:
		dying_t += dt
		squash = Vector2(1.0 + dying_t * 1.2, 1.0 + dying_t * 1.2)
		tick_body_light(dt)
		queue_redraw()
		return
	st += dt
	if state == &"spawn":
		if spawn_delay > 0.0:
			spawn_delay -= dt
			st = 0.0
			return
		if st >= SPAWN_TIME:
			targetable = true
			no_token_until = G.t + 0.8
			set_state(&"idle")
			pop_squash(0.8, 1.2)
			Sfx.play(&"enemy_leap", 0.35, 0.7)
	elif stagger_t > 0.0:
		stagger_t -= dt
	elif stun_t > 0.0:
		pass
	else:
		think(dt)
	off_screen_t = 0.0 if world.on_screen(position, 20.0) else off_screen_t + dt
	tick_body(dt)
	if use_rig:
		Rig.solve(pose, j, rig_scale)
	queue_redraw()


func tick_body_light(dt: float) -> void:
	if push != Vector2.ZERO:
		position += push * dt
		push = push.move_toward(Vector2.ZERO, KNOCK_DECEL * dt)
	position = Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)


# --- drawing ------------------------------------------------------------------------------------------
# The base draws what every enemy shares; draw_body() draws the creature.
#   spawn-in   a flat mark where it will stand, then a quick drop with a landing squash that hands
#              over to the pop_squash the tick gives it. No portal, no fade.
#   draw_sq    the squash / stretch for THIS frame (Actor.squash, or the drop's own). The base puts it
#              into the transform, which is right for bodies drawn with plain Ink calls; a body drawn
#              with Kit calls Kit.begin(self) first, which takes the transform back to uniform and
#              deforms the SHAPE instead, so its line keeps one weight.
#   draw_at    where the feet are drawn this frame (hit jitter, height above the ground, the drop)
# Above the head, only when there is something to say: stun, a thin HP bar once it has been hurt,
# the elite mark, status pips. No frames, no labels.

const DROP_FROM := 0.55          # share of SPAWN_TIME at which the body appears, already falling
const DROP_LAND := 0.80          # ... touches down (squashed) and springs up until 1.0
const DROP_H := 150.0            # px it falls
const BAR_W := 34.0
const BAR_H := 4.0

var draw_sq: Vector2 = Vector2.ONE
var draw_at: Vector2 = Vector2.ZERO

static var _mark_pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## How high above the ground the body is DRAWN (a launch, a hop, the spawn drop); 0 = standing.
## The world puts a small flat mark under anything that is up.
func air_h() -> float:
	if state == &"spawn":
		if spawn_delay > 0.0:
			return 0.0
		var f := clampf(st / SPAWN_TIME, 0.0, 1.0)
		if f >= DROP_LAND:
			return 0.0
		if f < DROP_FROM:
			return DROP_H
		var u := (f - DROP_FROM) / (DROP_LAND - DROP_FROM)
		return DROP_H * (1.0 - u * u)
	return z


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
		if spawn_delay > 0.0 or f < DROP_FROM:
			return
		if f < DROP_LAND:
			draw_sq = Vector2(0.8, 1.26)                 # falling: long and thin
		else:
			# landing: flat, then springing up into the (0.8, 1.2) pop the tick sets at SPAWN_TIME
			var v := Mx.ease(Mx.E.OUT_QUAD, (f - DROP_LAND) / (1.0 - DROP_LAND))
			draw_sq = Vector2(1.42, 0.58).lerp(Vector2(0.8, 1.2), v)
		draw_at = Vector2(0.0, -air_h())
	else:
		var jx := sin(G.rt * 90.0) * 3.0 if jitter > 0.0 else 0.0
		draw_at = Vector2(jx, -z)
		draw_sq = squash
	draw_set_transform(draw_at, 0.0, Vector2(facing * draw_sq.x * draw_scale, draw_sq.y * draw_scale))
	draw_body()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dying_t >= 0.0 or state == &"spawn":
		return
	var top := -(body_h * draw_scale) - z - 12.0
	if stun_t > 0.0:
		# three small dots circling the head
		for i in 3:
			var a := G.t * 7.0 + i * TAU / 3.0
			Ink.disc(self, Vector2(cos(a) * 12.0, top + 2.0 + sin(a) * 4.0), 2.4, Pal.DARK)
		top -= 10.0
	if not is_boss and (G.t < hp_bar_until or is_elite) and hp < max_hp:
		var w := BAR_W * (1.4 if is_elite else 1.0)
		var x0 := -w * 0.5
		Ink.seg(self, Vector2(x0, top), Vector2(x0 + w, top), BAR_H, Pal.TRACK)
		Ink.seg(self, Vector2(x0, top), Vector2(x0 + w * clampf(hp / max_hp, 0.0, 1.0), top), BAR_H, Pal.DARK)
		top -= 9.0
	if is_elite:
		_elite_mark(Vector2(0.0, top - 4.0))
		top -= 18.0
	_draw_stacks(top)


## The one mark an elite carries: a small diamond over its head, Pal.ELITE with an ink edge.
func _elite_mark(c: Vector2) -> void:
	var r := 6.5
	_mark_pts[0] = c + Vector2(0.0, -r * 1.25)
	_mark_pts[1] = c + Vector2(r, 0.0)
	_mark_pts[2] = c + Vector2(0.0, r * 1.25)
	_mark_pts[3] = c + Vector2(-r, 0.0)
	Ink.poly(self, _mark_pts, c, Pal.ELITE)
	Ink.loop(self, _mark_pts, 2.5, Pal.DARK)


## Status pips (낙인, 화약 …): a short row of dots or ticks in the status's own colour.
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
				Ink.stroke(self, Vector2(x - 2.0, y + 3.5), Vector2(x + 2.0, y - 3.5), 2.6, c)
			else:
				Ink.disc(self, Vector2(x, y), 2.8, c)
		row += 1
