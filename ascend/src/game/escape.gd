class_name Escape
## CAN THE HERO STILL WALK OUT? The fairness law of the fight, as geometry.
##
## There is no dodge: where the hero stands is his only defence. So before the attack director lets
## another enemy wind up, and whenever a tracking aim line locks, the question is asked here: with
## everything that is already on the ground PLUS this one, is there still a way to walk out?
##
## routes(world, cand, speed, delay, pad) tries NDIR straight walks from where the hero stands (he
## starts `delay` seconds from now, at `speed` px/s, the walls stop him) and standing still, against
##   · every warning shape on the ground (World.telegraphs) at the moment it fires — circles, fans,
##     strips; shapes that follow their owner, shapes that still track the hero (they lock onto
##     wherever THIS walk has taken him by then);
##   · what comes AFTER a warning: the body or the stone that travels down a lane (Enemy.lane_speed),
##     the shockwave a slam throws (Enemy.ring_after);
##   · bodies already rushing down their lane (Enemy.lane_on), World.rings, enemy shots in the air;
##   · bodies that hurt by touch (Enemy.thorn_r), where they will be;
##   · and what stands in his way (World.snags): a walk ends at a wall and loses time in a web; on a wet floor he starts late;
##   · `cand`: one more warning that does not exist yet (the wind-up an enemy is asking for), or null.
## It returns how many of the NDIR walks get through unhurt and leaves the detail in open_n /
## open_mask / stay. Nothing is allocated: it may be called many times a second.
##
## Who uses it:  World.request_token (the director: refuses a wind-up that would close the last ways
## out), World.fair_circle / fair_now (late shapes: mortar shells, a lock, an ambush),
## test/aiprobe.gd (measures how often the hero really had no way out, with speed = the base walk,
## no delay and no safety margin).

const NDIR := 16
const STEP := 0.04               # seconds between two samples of something that moves
const BODY := 7.0                # what Telegraph.contains() adds for the hero (Cfg.PLAYER_RADIUS / 2)
const NOSE := 38.0               # half-length of what travels down a lane (a ram's nose, a stone + the hero's body)
const WALK := 250.0              # the hero's BASE walk speed (Stats.DEFAULT_BASE.move): growth is never assumed

static var open_n: int = 0       # result of the last routes(): open walking directions, 0 .. NDIR
static var open_mask: int = 0    # bit i set = direction i (TAU * i / NDIR) is open
static var stay: bool = false    # standing still is safe
static var also: Array[Telegraph] = []   # more warnings that do not exist yet: an attack of several shapes at once

static var _dirs := PackedVector2Array()
static var _p0: Vector2 = Vector2.ZERO
static var _v: Vector2 = Vector2.ZERO
static var _delay: float = 0.0
static var _drift: Vector2 = Vector2.ZERO
static var _drift_t: float = 0.0
static var _inv: float = 0.0
static var _lo: Vector2 = Vector2.ZERO
static var _hi: Vector2 = Vector2.ZERO
static var _pad: float = BODY


## How many of the NDIR straight walks are safe. `pad` = extra px of clearance asked on top of the
## hero's own body (0 = the exact hit test). See the header.
static func routes(w: World, cand: Telegraph = null, speed: float = WALK, delay: float = 0.0, pad: float = 0.0) -> int:
	if _dirs.is_empty():
		for i in NDIR:
			_dirs.append(Vector2.RIGHT.rotated(TAU * float(i) / float(NDIR)))
	var p := w.player
	_p0 = p.position
	_delay = maxf(delay, p.stun_t)
	_inv = maxf(0.0, p.invuln_until - G.t)
	_drift = Vector2.ZERO
	_drift_t = 0.0
	if p.push != Vector2.ZERO:
		# a knockback slide that is already under way carries him first
		var sp := p.push.length()
		_drift = p.push / sp * (sp * sp / (2.0 * Actor.KNOCK_DECEL))
		_drift_t = sp / Actor.KNOCK_DECEL
	if not w.snags.is_empty() and Snag.grip(w, _p0) < 1.0:
		_delay += SLIP
		_drift += p.vel * (SLIP * 0.5)
		_drift_t = maxf(_drift_t, SLIP)
	_lo = Cfg.ARENA.position + Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	_hi = Cfg.ARENA.end - Vector2(Cfg.ARENA_PAD, Cfg.ARENA_PAD)
	_pad = BODY + pad
	open_n = 0
	open_mask = 0
	stay = false
	for i in NDIR + 1:
		_v = _dirs[i] * speed if i < NDIR else Vector2.ZERO
		_meet_snags(w)
		if _clear(w, cand):
			if i < NDIR:
				open_n += 1
				open_mask |= 1 << i
			else:
				stay = true
	return open_n


## Unit vector of walking direction `i` (0 .. NDIR - 1).
static func dir_of(i: int) -> Vector2:
	return Vector2.RIGHT.rotated(TAU * float(i) / float(NDIR))


## Where the walk being tested has the hero `t` seconds from now.
static func _at(t: float) -> Vector2:
	var q := _p0
	if _drift_t > 0.0:
		q += _drift * minf(t / _drift_t, 1.0)
	if t > _delay:
		q += _v * (t - _delay if _snag_n == 0 else _walked(t - _delay))
	return Vector2(clampf(q.x, _lo.x, _hi.x), clampf(q.y, _lo.y, _hi.y))


static func _clear(w: World, cand: Telegraph) -> bool:
	for t in w.telegraphs:
		if t.cancelled or t.fired:
			continue
		if _tele_hits(t):
			return false
	if cand != null and _tele_hits(cand):
		return false
	for t in also:
		if _tele_hits(t):
			return false
	for pool in w.pools:
		if _pool_hits(pool):
			return false
	for ring in w.rings:
		if bool(ring.done):
			continue
		var c: Vector2 = ring.pos
		if _ring_hits(c, float(ring.r), float(ring.speed), float(ring.r_max), 0.0):
			return false
	for pr in w.projectiles:
		if pr.team == 1 and not pr.dead and not pr.lob and _shot_hits(pr):
			return false
	for e in w.enemies:
		if e.thorn_r > 0.0 and not e.dead and _thorn_hits(e):
			return false
		if e.lane_on and not e.dead:
			if _lane_hits(e.lane_from, e.lane_dir, e.lane_len, e.lane_w, maxf(e.lane_speed(), 1.0), e.lane_t0 - G.t):
				return false
	return true


static func _tele_hits(t: Telegraph) -> bool:
	var tf := maxf(t.dur - t.t, 0.0)
	var pos := t.pos
	var dir := t.dir
	var own: Enemy = null
	if t.owner != null and is_instance_valid(t.owner):
		own = t.owner
	if t.track_mode != 0 and t.t < t.track_until:
		# still re-aiming at the hero: it locks onto wherever this walk has taken him by then
		var t_lock := minf(t.track_until - t.t, tf)
		var q_lock := _at(t_lock)
		if own != null and t_lock > _delay:
			q_lock += _v * own.aim_lead()        # a smart shooter throws its line ahead of the walk it sees
		if t.track_mode == 1:
			pos = q_lock
		else:
			var av := q_lock - pos
			if av.length() > 1.0:
				dir = av.normalized()
	elif t.follow != null and is_instance_valid(t.follow):
		pos = t.follow.position + t.follow_offset
		if own != null:
			var creep := own.creep_speed()
			if creep > 0.0:
				pos += (_at(tf) - pos).limit_length(creep * tf)      # it keeps coming while it winds up
	match t.shape:
		Telegraph.Shape.CIRCLE:
			if tf >= _inv:
				var dc := _at(tf).distance_to(pos)
				if dc <= t.r + _pad and (t.hole <= 0.0 or dc >= t.hole - _pad):
					return true
			if own != null:
				var ra := own.ring_after()
				if ra.x > 0.0 and _ring_hits(pos, 0.0, ra.x, ra.y, tf):
					return true
		Telegraph.Shape.SECTOR:
			if tf >= _inv and Mx.in_sector(_at(tf), pos, t.r, dir, t.half, _pad):
				return true
		Telegraph.Shape.STRIP:
			var ls := own.lane_speed() if own != null else 0.0
			if ls > 0.0:
				return _lane_hits(pos, dir, t.length, t.width, ls, tf)
			if tf >= _inv and Mx.seg_dist(_at(tf), pos, pos + dir * t.length) <= t.width * 0.5 + _pad:
				return true
	return false


## Something leaves `pos` along `dir` at `ls` px/s, `t0` seconds from now (negative: it already did),
## and runs `length` px: is the walk in its way when it comes by?
static func _lane_hits(pos: Vector2, dir: Vector2, length: float, width: float, ls: float, t0: float) -> bool:
	var hw := width * 0.5 + _pad
	var t_end := t0 + (length + NOSE) / ls
	var ts := maxf(t0, 0.0)
	while ts <= t_end:
		if ts >= _inv:
			var rel := _at(ts) - pos
			var along := rel.dot(dir)
			if along <= length + NOSE * 0.5 and absf(rel.cross(dir)) <= hw:
				var nose := ls * (ts - t0)
				if along >= nose - NOSE and along <= nose + NOSE:
					return true
		ts += STEP
	return false


## A shockwave from `c`: radius r0 at `t0` seconds from now, growing at `sp` px/s until r_max. It
## hurts whoever its edge has reached (it is faster than the hero: the only way out is beyond r_max).
static func _ring_hits(c: Vector2, r0: float, sp: float, r_max: float, t0: float) -> bool:
	var ts := maxf(t0, 0.0)
	var t_end := t0 + maxf(r_max - r0, 0.0) / maxf(sp, 1.0) + STEP
	while ts <= t_end:
		if ts >= _inv and _at(ts).distance_to(c) <= minf(r0 + sp * (ts - t0), r_max + sp * 0.02) + _pad:
			return true
		ts += STEP
	return false


## A red puddle that lies there (World.pools): wading through it for a moment is allowed, standing in it is not.
const WADE := 0.3
const WADE_STEP := 0.1

static func _pool_hits(pool: Dictionary) -> bool:
	var c: Vector2 = pool.pos
	var rr := float(pool.r) + _pad
	var left := float(pool.until) - G.t
	if _p0.distance_squared_to(c) > (rr + 330.0) * (rr + 330.0):
		return false
	var ts := 0.0
	var wet := 0.0
	while ts <= minf(left, 1.1):
		if ts >= _inv and _at(ts).distance_squared_to(c) <= rr * rr:
			wet += WADE_STEP
			if wet > WADE + _delay:
				return true
		ts += WADE_STEP
	return false


static func _shot_hits(pr: Projectile) -> bool:
	var sp := pr.vel.length()
	if sp < 1.0:
		return false
	var left := (pr.max_range - pr.travelled) / sp
	var rad := pr.radius + Cfg.PLAYER_RADIUS + (_pad - BODY)
	var prev := _at(0.0) - pr.position
	var ts := STEP
	while ts <= left + STEP:
		var rel := _at(ts) - (pr.position + pr.vel * ts)
		if ts >= _inv and Mx.seg_dist(Vector2.ZERO, prev, rel) <= rad:
			return true
		prev = rel
		ts += STEP
	return false


# --- what stands in his way (World.snags) ---------------------------------------------------------------------

const SNAGS := 4                 # so many on one walk are counted
const SLIP := 0.3                # seconds longer he takes to get going on a wet floor, and he slides on for as long

static var _snag_n: int = 0
static var _snag_t := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])        # seconds of walking until he runs into it, the nearest first ...
static var _snag_cost := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])     # ... and how long it holds him (INF: a wall)


## What the walk _v runs into. (It is asked from where he will be when he starts.)
static func _meet_snags(w: World) -> void:
	_snag_n = 0
	if w.snags.is_empty() or _v == Vector2.ZERO:
		return
	var at := _p0 + _drift
	for s in w.snags:
		if s.kind == Snag.WET or not s.up():
			continue
		var t := s.meets(at, _v)
		if t > 2.0 or _snag_n == SNAGS and t >= _snag_t[SNAGS - 1]:
			continue
		var i := mini(_snag_n, SNAGS - 1)
		while i > 0 and _snag_t[i - 1] > t:
			_snag_t[i] = _snag_t[i - 1]
			_snag_cost[i] = _snag_cost[i - 1]
			i -= 1
		_snag_t[i] = t
		_snag_cost[i] = INF if s.kind == Snag.WALL else Snag.WEB_COST
		_snag_n = mini(_snag_n + 1, SNAGS)


## Of `sec` seconds of walking, how many take him forward.
static func _walked(sec: float) -> float:
	for i in _snag_n:
		var over := sec - _snag_t[i]
		if over <= 0.0:
			break
		sec -= minf(over, _snag_cost[i])
	return sec


## A body that hurts by touch goes on as it goes now (Enemy.thorn_v), for as long as anybody can foresee it.
const THORN_LOOK := 0.8

static func _thorn_hits(e: Enemy) -> bool:
	var c := e.thorn_spot()
	var rr := e.thorn_r + _pad
	if _p0.distance_squared_to(c) > (rr + 420.0) * (rr + 420.0):
		return false
	var ts := 0.0
	while ts <= THORN_LOOK:
		if ts >= _inv and _at(ts).distance_squared_to(c + e.thorn_v * ts) <= rr * rr:
			return true
		ts += STEP * 2.0
	return false
