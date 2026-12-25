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
## The body's answer is the same for every enemy: it BLINKS (flat white, then flat black, no
## fade), it is squashed along the hit and springs back, and it is knocked away with a snap —
## bigger bodies slide less, elites half, bosses and armoured ones not at all.
func apply_hit(h: Hit) -> void:
	if plating > 0 and h.src != &"dot":
		h.amount *= 0.6
		plating -= 1
		if plating == 0:
			G.fx.shards(chest(), 6, Pal.DARK)
			G.fx.text(chest() + Vector2(0, -30), "강철 파괴", Pal.DARK, 20)
	if banner_buffed() and h.src != &"dot":
		h.amount *= 0.8
	hp -= h.amount
	last_hit = h
	hp_bar_until = G.t + 2.5
	if h.src != &"dot":
		var row: Dictionary = Feel.row(h.feel)
		var d := h.dir if h.dir != Vector2.ZERO else (position - h.origin)
		if d.length_squared() < 0.0001:
			d = Vector2(-facing, 0.0)
		var small := h.feel == &"proc"
		# white, then black. The white frame needs a drawing behind the body to stand on (the
		# starburst, a blast); on bare paper it would only make the body vanish, so small hits
		# go straight to black.
		var style: StringName = row.style
		var pw: float = row.power
		var backed := (style == &"star" and pw >= 1.0) or (style == &"cut" and pw >= 1.6) or h.crit or h.explosion or hp <= 0.0
		# the same sum Feel.hit sizes the starburst by: a big burst stays solid for two frames, and
		# the body stays white on it for as long
		var total := pw + Feel.bite(self, h) + (1.0 if h.crit else 0.0) + (1.0 if hp <= 0.0 and h.is_direct() else 0.0)
		hit_blink(Pal.LIGHT if backed else Pal.DARK, Pal.DARK, 0.017 if total >= 1.6 else 0.0, 0.017 if small else 0.034)
		jitter = 0.05
		var sq: float = float(row.squash) + (0.06 if h.crit else 0.0)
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
			if is_elite:
				k *= 0.5
			if lh <= 0.0 and k >= 30.0 and hp > 0.0:
				lh = minf(k * 0.17, 16.0)     # a real blow takes the feet off the floor for a moment
		knockback(d, k, lh)
		if h.stun > 0.0:
			stun(h.stun)
	if hp <= 0.0 and not dead:
		die(h)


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

func _draw() -> void:
	if preview:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * draw_scale, draw_scale))
		draw_body()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if state == &"spawn":
		if spawn_delay > 0.0:
			return
		var f := clampf(st / SPAWN_TIME, 0.0, 1.0)
		var pr := (radius + 14.0) * Mx.ease(Mx.E.OUT_CUBIC, minf(f * 1.6, 1.0))
		Ink.ellipse(self, Vector2.ZERO, pr + 3.0, (pr + 3.0) * 0.45, Ink.RED)
		Ink.ellipse(self, Vector2.ZERO, pr, pr * 0.45, Ink.INK)
		if f > 0.7:
			var rise := (f - 0.7) / 0.3
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * draw_scale, rise * draw_scale))
			draw_body()
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if is_elite and dying_t < 0.0:
		var pulse := 1.0 + sin(G.t * 5.0) * 0.06
		Ink.ring(self, Vector2.ZERO, (radius + 14.0) * pulse, 3.0, Ink.INK, 0.45)
	var jx := sin(G.rt * 90.0) * 3.0 if jitter > 0.0 else 0.0
	draw_set_transform(Vector2(jx, -z), 0.0, Vector2(facing * squash.x * draw_scale, squash.y * draw_scale))
	draw_body()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dying_t >= 0.0:
		return
	var top := -(body_h * draw_scale) - z - 14.0
	if stun_t > 0.0:
		for i in 3:
			var a := G.t * 7.0 + i * TAU / 3.0
			Ink.disc(self, Vector2(cos(a) * 14.0, top + 4.0 + sin(a) * 4.0), 3.0, Ink.INK)
	if not is_boss and (G.t < hp_bar_until or is_elite) and hp < max_hp:
		var w := 44.0 if not is_elite else 64.0
		var x0 := -w * 0.5
		Ink.rect(self, Rect2(x0 - 2.0, top - 2.0, w + 4.0, 8.0), Ink.INK)
		Ink.rect(self, Rect2(x0, top, w, 4.0), Ink.PAPER)
		Ink.rect(self, Rect2(x0, top, w * clampf(hp / max_hp, 0.0, 1.0), 4.0), Ink.RED)
		top -= 12.0
	if is_elite and affix_name != "":
		var font := G.font_bold
		var label := "[%s] %s" % [affix_name, title]
		var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
		draw_string_outline(font, Vector2(-size.x * 0.5, top), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Ink.PAPER)
		draw_string(font, Vector2(-size.x * 0.5, top), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Ink.INK)
		top -= 20.0
	_draw_stacks(top)


func _draw_stacks(top: float) -> void:
	var row := 0
	for id in _stacks:
		var n := stack_n(id)
		if n <= 0:
			continue
		var style: Dictionary = STACK_STYLE.get(id, {"shape": "dot", "col": Ink.INK})
		var c: Color = style.col
		var x0 := -(n - 1) * 5.0
		var y := top - row * 11.0
		for i in n:
			var x := x0 + i * 10.0
			if style.shape == "tick":
				Ink.stroke(self, Vector2(x - 2.5, y + 4.0), Vector2(x + 2.5, y - 4.0), 6.0, Ink.PAPER)
				Ink.stroke(self, Vector2(x - 2.5, y + 4.0), Vector2(x + 2.5, y - 4.0), 3.0, c)
			else:
				Ink.disc(self, Vector2(x, y), 4.5, Ink.PAPER)
				Ink.disc(self, Vector2(x, y), 3.0, c)
		row += 1
