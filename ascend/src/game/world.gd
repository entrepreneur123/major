class_name World
extends Node2D
## The arena and everything in it. Owns the game clock (hitstop / slow-mo / pause), ticks every
## entity in a fixed order, resolves all damage, and exposes the combat API used by jobs, enemies
## and augments.
##
## ---- Combat API (player side) -----------------------------------------------------------------------
##   strike_circle(c, r, hit) / strike_sector(c, r, dir, half_rad, hit) / strike_capsule(a, b, r, hit)
##   strike_list(enemies, hit)         → int hits. `hit` is a TEMPLATE: it is cloned per target.
##   hit_one(enemy, hit)               single target (projectiles, procs). `hit` is used as-is.
##   explode(c, r, hit, fx_scale)      strike_circle + the explosion effect.
##   shoot(spec) → Projectile          see Projectile; spec keys: team, pos, vel, radius, hit, amount,
##                                     range, pierce, style, col, knock, height, draw_fn, on_hit, on_end,
##                                     lob: {"to": Vector2, "dur": float, "h": float}
##   nearest_enemy(p, max_dist) / enemies_in_circle(c, r) / enemies_in_sector(...) / enemies_in_capsule(...)
##   defer(sec, fn)                    run fn later on the WORLD clock (frozen by hitstop / pause).
##   add_extra(node)                   a custom y-sorted entity: Node2D with `var dead: bool` and tick(dt).
## ---- Enemy side --------------------------------------------------------------------------------------
##   spawn_enemy(kind, at, opts) / add_telegraph(t) / hurt_player(amount, origin, knock, heavy)
##   request_token(e, ranged, charge) / release_token(e)

const STOP_POOL := 0.3

var player: Player
var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var telegraphs: Array[Telegraph] = []
var extras: Array[Node2D] = []
var orbs: Array[Dictionary] = []      # {"pos": Vector2, "t": float, "fly": bool}
var rings: Array[Dictionary] = []     # expanding shockwaves, see hazard_ring()
var fx: Fx
var cam: Camera2D
var ents: Node2D
var arena: Node2D
var director: Director

var stage: int = 1
var frenzy: bool = false
var paused: bool = false              # overlays (augment cards, pause menu)
var time_scale: float = 1.0           # external ramp (UI closes → 0..1)
var hitstop: float = 0.0
var cam_pos: Vector2 = Vector2.ZERO
var cam_focus: Variant = null         # Vector2 to override the camera target (cinematics)
var view_half: Vector2 = Vector2(400, 711)

var _stop_pool: float = STOP_POOL
var _slow: Array[Dictionary] = []     # {"scale": float, "until": real time}
var _timers: Array[Dictionary] = []   # {"at": float, "fn": Callable}
var _last_token_at: float = -99.0
var _hit_depth: int = 0
var _marks: PackedVector2Array = PackedVector2Array()


class ArenaFloor extends Node2D:
	var world: World
	func _draw() -> void:
		world._draw_arena(self)


func _ready() -> void:
	G.world = self
	arena = ArenaFloor.new()
	arena.world = self
	arena.z_index = -20
	add_child(arena)
	fx = Fx.new()
	fx.world = self
	add_child(fx)
	G.fx = fx
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	fx.attach_top(self)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 150:
		_marks.append(Vector2(r.randf_range(Cfg.ARENA.position.x + 30, Cfg.ARENA.end.x - 30), r.randf_range(Cfg.ARENA.position.y + 30, Cfg.ARENA.end.y - 30)))
	player = Player.new()
	player.world = self
	player.material = Ink.mat()
	ents.add_child(player)
	G.player = player
	director = Director.new()
	director.world = self
	G.dir = director


# --- clock ---------------------------------------------------------------------------------------------

## The freeze budget: every hit-stop is paid from a pool that holds STOP_BUDGET seconds and refills
## at STOP_REFILL seconds per second, and one request may take at most STOP_SHARE of what is left.
## So a long chain of hits gets shorter and shorter stops instead of locking the game, and in the
## long run the world stands frozen for about an eighth of the time, however fast the hero attacks
## (measure it in a real fight with --tool=feelprobe --probe-watch).
const STOP_BUDGET := 0.24
const STOP_REFILL := 0.13
const STOP_SHARE := 0.62
const STOP_MIN := 0.009            # a stop shorter than half a frame is not worth a hitch
const STOP_FX := 0.4               # a freeze holds the BODIES; effects keep moving at this rate (a held hit is never a dead still)
const FEET_FULL := 0.05             # the hero keeps his full pace through the first three frozen frames ...
const FEET_REST := 0.7              # ... and most of it through the rest of a long freeze

var frozen: bool = false           # this frame is a hit-stop frame (the world did not move)
var _stop_hard: bool = false       # the running freeze is a cinematic one (boss kill, death): nothing moves
var _stop_age: float = 0.0


func _process(delta: float) -> void:
	var rdt := minf(delta, 0.05)
	if G.fixed_dt > 0.0:
		rdt = G.fixed_dt
	for i in G.fast:
		_step(rdt)


func _step(rdt: float) -> void:
	G.rt += rdt
	G.frame += 1
	_stop_pool = minf(STOP_BUDGET, _stop_pool + rdt * STOP_REFILL)
	var dt := 0.0
	var fx_dt := 0.0
	frozen = false
	if paused:
		pass
	elif hitstop > rdt * 0.5:
		# whole frames only: 0.034 s is two frozen frames at 60 fps, never three
		hitstop -= rdt
		fx_dt = rdt * STOP_FX
		frozen = true
	else:
		hitstop = 0.0
		_stop_hard = false
		_stop_age = 0.0
		dt = rdt * time_scale * _slow_scale()
		fx_dt = dt
	G.dt = dt
	director.tick_real(rdt)
	if dt > 0.0:
		G.t += dt
		director.tick(dt)
		_run_timers()
		player.tick(dt)
		_tick_enemies(dt)
		_tick_projectiles(dt)
		_tick_telegraphs(dt)
		_tick_rings(dt)
		_tick_orbs(dt)
		_tick_extras(dt)
	elif not paused:
		if frozen:
			_free_feet(rdt)
			player.blink_step(rdt)
			player.modulate.a = 1.0     # a held frame shows the hero solid, whatever the mercy flicker was doing
		player.queue_redraw()
		for e in enemies:
			if frozen:
				e.blink_step(rdt)
			e.queue_redraw()
	fx.tick(fx_dt, rdt)
	_tick_camera(rdt)


## A freeze stops the WORLD, never the thumb: while the picture holds on a hit the hero still
## answers the stick (full speed for the first two frames, then eased), so auto-attacking while
## running never feels sticky. Not during cinematic freezes or while the hero is stunned.
func _free_feet(rdt: float) -> void:
	_stop_age += rdt
	if _stop_hard or player.dead or player.stun_t > 0.0 or player.input_locked:
		return
	if not player.has_method(&"_tick_move"):
		return
	var k := 1.0 if _stop_age <= FEET_FULL + 0.001 else FEET_REST
	player.call(&"_tick_move", rdt * time_scale * k)
	player.position = Mx.clamp_to_rect(player.position, Cfg.ARENA, Cfg.ARENA_PAD)


func _slow_scale() -> float:
	var s := 1.0
	for i in range(_slow.size() - 1, -1, -1):
		if G.rt >= float(_slow[i].until):
			_slow.remove_at(i)
		else:
			s = minf(s, float(_slow[i].scale))
	return s


## Freeze the world for `sec` (real time). The biggest request of a frame wins (they never add
## up) and it is paid from the freeze budget above; `bypass` is for boss kills / death / cinematics
## and also holds the hero still.
func add_hitstop(sec: float, bypass: bool = false) -> void:
	if sec <= hitstop:
		return
	var extra := sec - maxf(hitstop, 0.0)
	if bypass:
		_stop_hard = true
	else:
		extra = minf(extra, _stop_pool * STOP_SHARE)
		if extra < STOP_MIN:
			return
		_stop_pool -= extra
	hitstop = maxf(hitstop, 0.0) + extra


func add_slowmo(scale: float, real_sec: float) -> void:
	_slow.append({"scale": scale, "until": G.rt + real_sec})


func defer(sec: float, fn: Callable) -> void:
	_timers.append({"at": G.t + maxf(sec, 0.0), "fn": fn})


func _run_timers() -> void:
	if _timers.is_empty():
		return
	var ran := 0
	var i := 0
	while i < _timers.size() and ran < 48:
		if float(_timers[i].at) <= G.t:
			var fn: Callable = _timers[i].fn
			_timers.remove_at(i)
			ran += 1
			if fn.is_valid():
				fn.call()
		else:
			i += 1


func clear_timers() -> void:
	_timers.clear()


# --- entities --------------------------------------------------------------------------------------------

## Spawn an enemy of `kind` at `at` (clamped into the court).
##   opts: stage, hp, dmg (stage-1 base overrides), hp_mul, delay (seconds before it appears),
##         elite (affix), instant (no pop-in), face (±1), title,
##         champ (the big one of a boss-slot formation: no flinch, drops an orb), size (draw scale),
##         post: true = it is a FORMATION member and holds `at` as its post — see Enemy.hold_post for
##         the keys that go with it (arrive, release_in, squad, row, wake, wake_r).
func spawn_enemy(kind: StringName, at: Vector2, opts: Dictionary = {}) -> Enemy:
	var e := EnemyDB.create(kind)
	if e == null:
		return null
	var d: Dictionary = EnemyDB.DATA[kind]
	var s := int(opts.get("stage", stage))
	e.world = self
	e.kind = kind
	e.title = opts.get("title", d.name)
	e.is_boss = d.get("boss", false)
	e.h_scale = EnemyDB.hp_scale(s)
	e.d_scale = EnemyDB.dmg_scale(s)
	e.max_hp = float(opts.get("hp", d.hp)) * e.h_scale * float(opts.get("hp_mul", 1.0))
	e.dmg = float(opts.get("dmg", d.dmg)) * e.d_scale
	e.speed = float(d.speed)
	e.seed_id = G.rng_fx.randi()
	e.position = Mx.clamp_to_rect(at, Cfg.ARENA, Cfg.ARENA_PAD)
	e.spawn_delay = float(opts.get("delay", 0.0))
	e.no_flinch = e.is_boss
	if opts.has("elite"):
		_make_elite(e, opts.elite)
	e.hp = e.max_hp
	e.setup()
	if opts.get("champ", false):
		_make_champ(e, float(opts.get("size", 1.5)))
	e.hp = e.max_hp
	e.face_player()
	e.material = Ink.mat()
	if opts.get("post", false):
		e.hold_post(e.position, opts)
	elif opts.has("face"):
		e.facing = 1 if int(opts.face) >= 0 else -1
	ents.add_child(e)
	enemies.append(e)
	if opts.get("instant", false):
		e.st = Enemy.SPAWN_TIME
	return e


func _make_elite(e: Enemy, affix: StringName) -> void:
	e.is_elite = true
	e.affix = affix
	e.max_hp *= 2.5
	e.dmg *= 1.3
	e.draw_scale = 1.3
	e.orb_drop = true
	match affix:
		&"swift":
			e.affix_name = "신속"
		&"steel":
			e.affix_name = "강철"
			e.plating = 6
		&"split":
			e.affix_name = "분열"
		&"volatile":
			e.affix_name = "폭발"


## The big one of a boss-slot formation (after setup()): drawn larger, a body to match, cannot be
## flinch-locked, always drops an orb.
func _make_champ(e: Enemy, size: float) -> void:
	e.is_champ = true
	e.no_flinch = true
	e.orb_drop = true
	e.draw_scale = maxf(size, 1.0)
	e.radius *= lerpf(1.0, e.draw_scale, 0.6)


## A member of a formation was attacked (or the hero walked up to it): the others wake too — its
## row-mates almost at once, the rest of the wave in a ripple outward from it.
func alert_squad(src: Enemy) -> void:
	for e in enemies:
		if e == src or e.dead or not e.posted or e.squad != src.squad:
			continue
		var wait := 0.12 + e.position.distance_to(src.position) / 500.0 + 0.25 * float(absi(e.row - src.row))
		e.release_at = minf(e.release_at, G.t + wait)


## Release formation posts now, `step` seconds apart, nearest the hero first.
##   wake_on = &"" : every posted enemy. Otherwise only those waiting for that cue (&"midline").
## Returns how many were told.
func release_posts(wake_on: StringName = &"", step: float = 0.15) -> int:
	var list: Array[Enemy] = []
	for e in enemies:
		if not e.dead and e.posted and (wake_on == &"" or e.wake_on == wake_on):
			list.append(e)
	if list.is_empty():
		return 0
	var pp := player.position
	list.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.position.distance_squared_to(pp) < b.position.distance_squared_to(pp))
	for i in list.size():
		list[i].release_at = minf(list[i].release_at, G.t + step * float(i))
	return list.size()


## Enemies still holding a formation post (optionally: only those waiting for a cue).
func posted_count(wake_on: StringName = &"") -> int:
	var n := 0
	for e in enemies:
		if not e.dead and e.posted and (wake_on == &"" or e.wake_on == wake_on):
			n += 1
	return n


func add_extra(n: Node2D) -> void:
	if n is CanvasItem and (n as CanvasItem).material == null:
		(n as CanvasItem).material = Ink.mat()
	ents.add_child(n)
	extras.append(n)


func _tick_enemies(dt: float) -> void:
	for e in enemies:
		e.tick(dt)
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if e.dying_t >= 0.15:
			Feel.enemy_burst(e)
			if e.affix == &"split":
				for k in 3:
					spawn_enemy(&"slime", e.position + Vector2(40, 0).rotated(k * TAU / 3.0), {"instant": true})
			elif e.affix == &"volatile":
				hazard_circle(e.position, 90.0, 0.8, e.dmg, {"heavy": true, "knock": 90.0})
			enemies.remove_at(i)
			e.queue_free()


func _tick_projectiles(dt: float) -> void:
	for p in projectiles:
		p.tick(dt)
	for i in range(projectiles.size() - 1, -1, -1):
		if projectiles[i].dead:
			projectiles[i].queue_free()
			projectiles.remove_at(i)


func _tick_extras(dt: float) -> void:
	for n in extras:
		if not n.dead:
			n.tick(dt)
	for i in range(extras.size() - 1, -1, -1):
		if extras[i].dead:
			extras[i].queue_free()
			extras.remove_at(i)


func alive_count() -> int:
	var n := 0
	for e in enemies:
		if not e.dead:
			n += 1
	return n


func boss() -> Enemy:
	for e in enemies:
		if e.is_boss and not e.dead:
			return e
	return null


## Remove every enemy / projectile / telegraph (stage transitions, restarts).
func clear_all(with_fx: bool = false) -> void:
	for e in enemies:
		if with_fx and not e.dead:
			G.fx.ink_burst(e.chest(), 6, Pal.MID)
		e.cancel_telegraphs()
		e.queue_free()
	enemies.clear()
	for p in projectiles:
		p.queue_free()
	projectiles.clear()
	for n in extras:
		n.queue_free()
	extras.clear()
	telegraphs.clear()
	rings.clear()
	_timers.clear()
	_last_token_at = -99.0


func clear_enemy_projectiles() -> void:
	for p in projectiles:
		if p.team == 1:
			p.dead = true


# --- queries ---------------------------------------------------------------------------------------------

func enemies_in_circle(c: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		if not e.dead and e.targetable and e.position.distance_to(c) <= r + e.radius:
			out.append(e)
	return out


func enemies_in_sector(c: Vector2, r: float, dir: Vector2, half: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		if not e.dead and e.targetable and Mx.in_sector(e.position, c, r, dir, half, e.radius):
			out.append(e)
	return out


func enemies_in_capsule(a: Vector2, b: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		if not e.dead and e.targetable and Mx.seg_dist(e.position, a, b) <= r + e.radius:
			out.append(e)
	return out


func nearest_enemy(p: Vector2, max_dist: float = INF, skip: Enemy = null) -> Enemy:
	var best: Enemy = null
	var bd := max_dist
	for e in enemies:
		if e.dead or not e.targetable or e == skip:
			continue
		var d := e.position.distance_to(p) - e.radius
		if d < bd:
			bd = d
			best = e
	return best


func on_screen(p: Vector2, margin: float = 0.0) -> bool:
	return absf(p.x - cam_pos.x) <= view_half.x - margin and absf(p.y - cam_pos.y) <= view_half.y - margin


## Inside the court (the playable rectangle, `pad` px in from the border)?
func in_court(p: Vector2, pad: float = 0.0) -> bool:
	return Cfg.ARENA.grow(-pad).has_point(p)


## Nothing may arrive on top of the hero: `at`, pushed straight away from the hero until it is at
## least `min_dist` px from them and still inside the court (toward the court's centre when the wall
## is in the way).
func clear_of_hero(at: Vector2, min_dist: float = 120.0) -> Vector2:
	var pp := player.position
	var v := at - pp
	var d := v.length()
	if d >= min_dist:
		return at
	var dir := v / d if d > 1.0 else Vector2(0.0, -1.0)
	var out := Mx.clamp_to_rect(pp + dir * min_dist, Cfg.ARENA, Cfg.ARENA_PAD)
	if out.distance_to(pp) < min_dist * 0.85:
		var c := Cfg.ARENA.get_center() - pp
		dir = c.normalized() if c.length() > 1.0 else Vector2(0.0, -1.0)
		out = Mx.clamp_to_rect(pp + dir * min_dist, Cfg.ARENA, Cfg.ARENA_PAD)
	return out


## Random point just inside the arena border, on any of the four sides, away from the player.
func edge_point(rng: RandomNumberGenerator, min_dist: float = 320.0, inset_min: float = 34.0, inset_max: float = 120.0) -> Vector2:
	var a := Cfg.ARENA
	var best := Vector2.ZERO
	var best_d := -1.0
	for _try in 10:
		var inset := rng.randf_range(inset_min, inset_max)
		var per := rng.randf() * (a.size.x + a.size.y) * 2.0
		var p: Vector2
		if per < a.size.x:
			p = Vector2(a.position.x + per, a.position.y + inset)
		elif per < a.size.x * 2.0:
			p = Vector2(a.position.x + per - a.size.x, a.end.y - inset)
		elif per < a.size.x * 2.0 + a.size.y:
			p = Vector2(a.position.x + inset, a.position.y + per - a.size.x * 2.0)
		else:
			p = Vector2(a.end.x - inset, a.position.y + per - a.size.x * 2.0 - a.size.y)
		p = Mx.clamp_to_rect(p, a, Cfg.ARENA_PAD)
		var d := p.distance_to(player.position)
		var crowded := false
		for e in enemies:
			if not e.dead and e.position.distance_to(p) < 70.0:
				crowded = true
				break
		if d >= min_dist and not crowded:
			return p
		if d > best_d and not crowded:
			best_d = d
			best = p
	return best if best_d >= 0.0 else Mx.clamp_to_rect(player.position + Vector2(min_dist, 0).rotated(rng.randf() * TAU), a, Cfg.ARENA_PAD)


# --- damage: player → enemies ----------------------------------------------------------------------------

func strike_circle(c: Vector2, r: float, tmpl: Hit) -> int:
	if tmpl.origin == Vector2.ZERO:
		tmpl.origin = c
	return strike_list(enemies_in_circle(c, r), tmpl)


func strike_sector(c: Vector2, r: float, dir: Vector2, half: float, tmpl: Hit) -> int:
	if tmpl.origin == Vector2.ZERO:
		tmpl.origin = c
	return strike_list(enemies_in_sector(c, r, dir, half), tmpl)


func strike_capsule(a: Vector2, b: Vector2, r: float, tmpl: Hit) -> int:
	if tmpl.origin == Vector2.ZERO:
		tmpl.origin = a
	return strike_list(enemies_in_capsule(a, b, r), tmpl)


func strike_list(list: Array[Enemy], tmpl: Hit) -> int:
	var n := 0
	var any_crit := false
	var any_kill := false
	for e in list:
		if e.dead or not e.targetable:
			continue
		var h := tmpl.clone()
		_resolve(e, h, n)
		n += 1
		any_crit = any_crit or h.crit
		any_kill = any_kill or h.killed
	if n > 0:
		Feel.strike(tmpl, n, any_crit, any_kill)
	return n


func hit_one(e: Enemy, h: Hit) -> void:
	if e == null or e.dead or not e.targetable:
		return
	_resolve(e, h, 0)
	Feel.strike(h, 1, h.crit, h.killed)


## Explosion: circle strike + effect. The template is flagged as an explosion.
func explode(c: Vector2, r: float, tmpl: Hit, big: bool = false) -> int:
	tmpl.explosion = true
	tmpl.melee = false
	tmpl.origin = c
	fx.explosion(c, r, big, tmpl.accent if tmpl.accent.a > 0.0 else Pal.DARK)
	return strike_circle(c, r, tmpl)


func _resolve(e: Enemy, h: Hit, index: int) -> void:
	if _hit_depth > 8:
		push_error("World: hit recursion too deep (%s) — a hook is chaining without a defer" % h.tag)
		return
	_hit_depth += 1
	var p := player
	h.target = e
	if h.origin == Vector2.ZERO:
		h.origin = p.position
	p.emit2(&"pre_hit", h, e)
	var amt := p.atk() * h.mult + h.flat
	if h.src == &"skill" or h.src == &"sub":
		amt *= p.stats.get_stat(&"skill_dmg")
	h.crit = h.force_crit or (h.can_crit and G.rng.randf() < p.stats.get_stat(&"crit"))
	if h.crit:
		amt *= minf(p.stats.get_stat(&"crit_dmg") + h.crit_dmg_add, 4.0)
	amt *= p.stats.get_stat(&"dmg_mul") * e.vuln_mul()
	h.amount = amt
	e.modify_hit(h)
	e.apply_hit(h)
	h.killed = e.dead
	Feel.hit(e, h, index)
	if h.is_direct():
		p.lifesteal(h.amount)
		p.note_hit()
	if h.src == &"basic":
		if not h.echo and p.connected_swing != h.swing_id:
			p.connected_swing = h.swing_id
			p.emit2(&"basic_connect", h, e)
		p.emit2(&"basic_hit", h, e)
	p.emit2(&"hit", h, e)
	if h.crit:
		p.emit2(&"crit", h, e)
	if h.killed:
		p.kills += 1
		p.emit2(&"kill", h, e)
	_hit_depth -= 1


func on_enemy_dead(e: Enemy, h: Hit) -> void:
	Feel.kill(e, h)
	var miss := 1.0 - clampf(player.hp / maxf(player.max_hp, 1.0), 0.0, 1.0)
	if not e.no_orbs and (e.orb_drop or (not e.is_boss and G.rng.randf() < 0.04 + 0.08 * miss)):
		drop_orb(e.position)
	director.on_enemy_dead(e)


# --- damage: enemies → player ----------------------------------------------------------------------------

func hurt_player(amount: float, origin: Vector2, knock: float = 36.0, heavy: bool = false) -> bool:
	var h := Hit.make(&"enemy", 0.0, &"heavy" if heavy else &"medium")
	h.amount = amount
	h.origin = origin
	h.knock = knock
	return player.take_hit(h)


func on_player_dead() -> void:
	Feel.player_death(player)
	director.on_player_dead()


func add_telegraph(t: Telegraph) -> void:
	telegraphs.append(t)
	if not t.silent:
		Sfx.play(&"telegraph_tick", 0.5, 0.8)


## A ground hazard that belongs to no enemy (death blasts, falling shells, traps): a warning circle
## that fires after `windup` seconds and hurts the player if they are still inside. By default it
## goes off as an explosion; pass opts.on_fire / opts.then to replace or extend that.
##   opts: knock, heavy, then(landed), on_fire(tele), silent, quiet (true = no default explosion)
func hazard_circle(center: Vector2, r: float, windup: float, amount: float, opts: Dictionary = {}) -> Telegraph:
	var t := Telegraph.new()
	t.shape = Telegraph.Shape.CIRCLE
	t.pos = Mx.clamp_to_rect(center, Cfg.ARENA, 0.0)
	t.r = r
	t.dur = maxf(windup, 0.35)
	t.amount = amount
	t.knock = float(opts.get("knock", 60.0))
	t.heavy = opts.get("heavy", false)
	t.on_fire = opts.get("on_fire", Callable())
	t.silent = opts.get("silent", false)
	var user_then: Callable = opts.get("then", Callable())
	var quiet: bool = opts.get("quiet", false)
	t.then = func(landed: bool) -> void:
		if not quiet:
			fx.explosion(t.pos, r, false, Pal.DANGER)
			Sfx.play(&"explosion_s", 0.8)
		if user_then.is_valid():
			user_then.call(landed)
	add_telegraph(t)
	return t


## An expanding shockwave on the ground: a ring that grows from `r0` to `r_max` at `speed` px/s and
## hurts the hero ONCE, at the moment its leading edge reaches them — unless they are invulnerable
## right then (dash i-frames = "dash THROUGH the wave"). It needs no warning circle of its own: the
## ring is the warning, so only start one from an attack that was itself telegraphed.
##   opts: r0 (start radius, default 0), width (drawn band, default 30), knock, heavy
## Each entry: {"pos", "r", "r_max", "speed", "width", "amount", "knock", "heavy", "done": bool}
func hazard_ring(center: Vector2, speed: float, r_max: float, amount: float, opts: Dictionary = {}) -> Dictionary:
	var ring := {
		"pos": center, "r": float(opts.get("r0", 0.0)), "r_max": r_max, "speed": maxf(speed, 1.0),
		"width": float(opts.get("width", 30.0)), "amount": amount, "knock": float(opts.get("knock", 70.0)),
		"heavy": bool(opts.get("heavy", false)), "done": false,
	}
	rings.append(ring)
	return ring


func _tick_rings(dt: float) -> void:
	for i in range(rings.size() - 1, -1, -1):
		var ring := rings[i]
		var r: float = float(ring.r) + float(ring.speed) * dt
		ring.r = r
		if not ring.done:
			var c: Vector2 = ring.pos
			if c.distance_to(player.position) <= r + player.radius * 0.5:
				ring.done = true
				hurt_player(ring.amount, c, ring.knock, ring.heavy)
		if r >= float(ring.r_max):
			rings.remove_at(i)


func _tick_telegraphs(dt: float) -> void:
	for i in range(telegraphs.size() - 1, -1, -1):
		var t := telegraphs[i]
		if t.cancelled:
			telegraphs.remove_at(i)
			continue
		if t.fired:
			t.after_t += dt
			if t.after_t > 0.07:
				telegraphs.remove_at(i)
			continue
		t.t += dt
		if t.follow != null and is_instance_valid(t.follow):
			t.pos = t.follow.position + t.follow_offset
		if t.track_mode != 0 and t.t < t.track_until:
			if t.track_mode == 1:
				t.pos = player.position
			else:
				var v := player.position - t.pos
				if v.length() > 1.0:
					t.dir = v.normalized()
		if not t.ticked and t.dur - t.t <= 0.08:
			t.ticked = true
			if not t.silent:
				Sfx.play(&"telegraph_tick", 0.8, 1.25)
		if t.t >= t.dur:
			t.fired = true
			if t.owner != null and is_instance_valid(t.owner):
				t.owner.telegraphs.erase(t)
			if t.on_fire.is_valid():
				t.on_fire.call(t)
			else:
				var landed := false
				if t.amount > 0.0 and not player.dead and t.contains(player.position, Cfg.PLAYER_RADIUS):
					var origin := t.pos if t.shape != Telegraph.Shape.STRIP else player.position - t.dir * 30.0
					if t.shape == Telegraph.Shape.CIRCLE and t.owner != null and is_instance_valid(t.owner):
						origin = t.owner.position if t.owner.position.distance_to(player.position) > 6.0 else t.pos
					landed = hurt_player(t.amount, origin, t.knock, t.heavy)
				if t.then.is_valid():
					t.then.call(landed)


# --- attack director (tokens) ------------------------------------------------------------------------------

## How many regular enemies may be in a wind-up at once, and the least time between two wind-ups.
## The court is one screen and the hero cannot run far from a crowd, so the crowd takes turns: even
## with 30 bodies on the floor at most 3 attacks (4 in the loop past stage 18) are in the air, of
## which at most one "ranged" and one "charge", and every one of them is drawn on the ground first.
## A formation is dangerous because of WHO stands in it, not because everybody swings at once.
func token_gap() -> float:
	var g := 1.0 / minf(1.2, 0.30 + 0.03 * (stage - 1))
	return g * 0.67 if frenzy else g


func token_limit() -> int:
	if stage <= 3:
		return 1
	if stage <= 12:
		return 2
	return 3 if stage <= 18 else 4       # past the designed stages the loop turns the screw


func request_token(e: Enemy, ranged: bool, charge: bool) -> bool:
	if e.is_boss:
		e.token = true
		return true
	if e.posted or G.t < e.no_token_until or G.t - _last_token_at < token_gap():
		return false
	if not in_court(e.position, 4.0):
		return false                 # nothing attacks from outside the court
	var out := 0
	for o in enemies:
		if o.token and not o.dead and not o.is_boss:
			out += 1
			if ranged and o.token_ranged:
				return false
			if charge and o.token_charge:
				return false
	if out >= token_limit():
		return false
	e.token = true
	e.token_ranged = ranged
	e.token_charge = charge
	_last_token_at = G.t
	return true


func release_token(e: Enemy) -> void:
	e.token = false
	e.token_ranged = false
	e.token_charge = false


# --- projectiles / orbs ------------------------------------------------------------------------------------

func shoot(spec: Dictionary) -> Projectile:
	var p := Projectile.new()
	p.world = self
	p.team = int(spec.get("team", 0))
	p.position = spec.get("pos", player.position)
	p.vel = spec.get("vel", Vector2.ZERO)
	p.radius = float(spec.get("radius", 8.0))
	p.hit = spec.get("hit", null)
	p.amount = float(spec.get("amount", 0.0))
	p.max_range = float(spec.get("range", 600.0))
	p.pierce = int(spec.get("pierce", 0))
	p.style = spec.get("style", &"bullet")
	p.col = spec.get("col", Pal.DARK)
	p.knock = float(spec.get("knock", 24.0))
	p.height = float(spec.get("height", 46.0))
	p.draw_fn = spec.get("draw_fn", Callable())
	p.on_hit = spec.get("on_hit", Callable())
	p.on_end = spec.get("on_end", Callable())
	if spec.has("lob"):
		var l: Dictionary = spec.lob
		p.lob = true
		p.lob_from = p.position
		p.lob_to = l.to
		p.lob_dur = float(l.get("dur", 0.4))
		p.lob_h = float(l.get("h", 80.0))
	p.material = Ink.mat()
	ents.add_child(p)
	projectiles.append(p)
	return p


func drop_orb(at: Vector2) -> void:
	if orbs.size() >= 4:
		orbs.remove_at(0)
	orbs.append({"pos": Mx.clamp_to_rect(at, Cfg.ARENA, 40.0), "t": 0.0, "fly": false})


func collect_orbs() -> void:
	for o in orbs:
		o.fly = true


func _tick_orbs(dt: float) -> void:
	for i in range(orbs.size() - 1, -1, -1):
		var o := orbs[i]
		o.t = float(o.t) + dt
		var d: float = (o.pos as Vector2).distance_to(player.position)
		if d < 100.0:
			o.fly = true
		if o.fly:
			o.pos = (o.pos as Vector2).move_toward(player.position, 1200.0 * dt)
			if d < 22.0 and not player.dead:
				player.heal(maxf(6.0, player.max_hp * 0.06))
				Sfx.play(&"orb_pickup")
				fx.ring(player.position, 8.0, 34.0, 0.25, Pal.DARK, 4.0)
				orbs.remove_at(i)
		elif float(o.t) > 10.0:
			orbs.remove_at(i)


# --- camera ------------------------------------------------------------------------------------------------

## Zoom at which the whole arena fits between the HUD strip and the control strip.
func fit_zoom() -> float:
	var vs := get_viewport().get_visible_rect().size
	var avail := Vector2(vs.x - Cfg.ARENA_MARGIN * 2.0, vs.y - Cfg.HUD_TOP - Cfg.CTRL_ZONE)
	return maxf(0.2, minf(avail.x / Cfg.ARENA.size.x, avail.y / Cfg.ARENA.size.y))


## Fixed camera: the arena never scrolls. Only hit punches (fx.zoom) and shake move the frame.
func _tick_camera(_rdt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	var fit := fit_zoom()
	var zoom := fit * fx.zoom
	view_half = vs * 0.5 / zoom
	# The arena's centre sits in the middle of the free band between the HUD and the control strip.
	var band_mid := Cfg.HUD_TOP + (vs.y - Cfg.HUD_TOP - Cfg.CTRL_ZONE) * 0.5
	cam_pos = Cfg.ARENA.get_center() + Vector2(0.0, (vs.y * 0.5 - band_mid) / fit)
	cam.position = cam_pos
	cam.offset = fx.shake_offset
	cam.rotation = fx.shake_rot
	cam.zoom = Vector2(zoom, zoom)


func snap_camera() -> void:
	_tick_camera(10.0)


# --- drawing (called by the Fx ground layer) ------------------------------------------------------------------
# The floor is the founder's sketch: a white sheet, the court's outline and one midline. Nothing else
# lives on it — no numeral, grid, marks, texture, shadows or decals. On top of that, only information:
# telegraphs (the true hit areas), shockwave rings, a small flat mark under anything in the air,
# pickups.

const COURT_W := 3.0             # the court's outline, world px
const COURT_MID_W := 2.0         # the midline: thinner and lighter
const COURT_PAD := 420.0         # how far past the court's edge the sheet is kept clean (more than the screen shows)


## The static floor node draws nothing: outside and inside the court is the same white (the clear
## colour). The court's lines are drawn in draw_ground(), on the layer that carries the
## antialiasing material, so they stay crisp at every zoom and under camera shake.
func _draw_arena(_ci: CanvasItem) -> void:
	pass


func set_stage(n: int) -> void:
	stage = n
	arena.queue_redraw()


func draw_ground(ci: CanvasItem) -> void:
	var a := Cfg.ARENA
	# the midline first: everything else sits on top of it
	Ink.seg(ci, Vector2(a.position.x, 0.0), Vector2(a.end.x, 0.0), COURT_MID_W, Pal.COURT_MID)
	for t in telegraphs:
		t.paint(ci)
	for ring in rings:
		_draw_ring(ci, ring)
	# nothing on the ground spills over the court's edge (a long warning, a shockwave): outside
	# is the same white sheet, laid over whatever ran past the line
	Ink.rect(ci, Rect2(a.position.x - COURT_PAD, a.position.y - COURT_PAD, a.size.x + COURT_PAD * 2.0, COURT_PAD), Pal.LIGHT)
	Ink.rect(ci, Rect2(a.position.x - COURT_PAD, a.end.y, a.size.x + COURT_PAD * 2.0, COURT_PAD), Pal.LIGHT)
	Ink.rect(ci, Rect2(a.position.x - COURT_PAD, a.position.y, COURT_PAD, a.size.y), Pal.LIGHT)
	Ink.rect(ci, Rect2(a.end.x, a.position.y, COURT_PAD, a.size.y), Pal.LIGHT)
	# the outline, its outer edge on the true border of the play field
	Ink.rrect_line(ci, a.grow(-COURT_W * 0.5), 0.0, COURT_W, Pal.COURT)
	# a flat mark under whatever is off the ground, so the height reads
	if not player.dead and not player.cloaked:
		_air_mark(ci, player.position, player.radius, player.z)
	for e in enemies:
		if e.dying_t < 0.0:
			_air_mark(ci, e.position, e.radius * e.draw_scale, e.air_h())
			var born := e.spawn_mark()
			if born > 0.0:
				var mr := e.radius * e.draw_scale * 1.15 * born
				Ink.ellipse(ci, e.position, mr, mr * 0.38, Pal.COURT_MID)
	for o in orbs:
		_draw_orb(ci, o)


## Additive light on the floor. The look has none.
func draw_ground_glow(_ci: CanvasItem) -> void:
	pass


## Additive light above the actors (Actor.draw_glow / Projectile.draw_glow). The look has none:
## on a white sheet added light is invisible and only stains the ink it crosses, so nothing is
## drawn here. The hooks stay so content scripts keep loading.
func draw_actor_glows(_ci: CanvasItem) -> void:
	pass


## The flat mark under an airborne body: full size near the ground, smaller the higher it is.
func _air_mark(ci: CanvasItem, at: Vector2, body_r: float, h: float) -> void:
	if h <= 1.0:
		return
	var k := clampf(1.0 - h / 240.0, 0.4, 1.0) * clampf(h / 8.0, 0.0, 1.0)
	var r := body_r * 1.05 * k
	Ink.ellipse(ci, at, r, r * 0.38, Pal.TRACK)


## A shockwave: the leading edge is the line that hurts; the band behind it is where it has been.
func _draw_ring(ci: CanvasItem, ring: Dictionary) -> void:
	var r: float = ring.r
	var fade := clampf((float(ring.r_max) - r) / 70.0, 0.0, 1.0)
	if fade <= 0.0 or r <= 1.0:
		return
	var band := minf(float(ring.width), r) * (0.4 + 0.6 * fade)
	Ink.ring(ci, ring.pos, r - band * 0.5, band, Pal.a(Pal.DANGER, 0.14))
	Ink.ring(ci, ring.pos, r - 2.0, 4.0 * fade, Pal.DANGER)


## Pickups: one small flat dot (heal = Pal.HEAL; an orb tagged "kind": &"gold" = Pal.GOLD with an ink
## edge). It blinks in its last seconds on the ground.
func _draw_orb(ci: CanvasItem, o: Dictionary) -> void:
	var age: float = o.t
	if age > 7.0 and not o.fly and int(age * 8.0) % 2 == 0:
		return
	var p: Vector2 = o.pos
	var pop := Mx.ease(Mx.E.OUT_BACK, age / 0.18)
	var r := (6.0 + sin(age * 5.0) * 0.7) * pop
	if StringName(o.get("kind", &"heal")) == &"gold":
		Ink.disc(ci, p, r + 2.0, Pal.DARK)
		Ink.disc(ci, p, r, Pal.GOLD)
	else:
		Ink.disc(ci, p, r, Pal.HEAL)
