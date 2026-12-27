extends Enemy
## 기차놀이 (train): small children who play trains: up to five bodies that walk as ONE. Skill tested: step off the TRACK.
## Loop: the first (conductor's cap) leads the row in curves round the hero, the others hold on to the shoulders before them and
## walk exactly where he walked → he stops and pulls the whistle twice (0.95 s) while a track of up to 420 x 46 px lies before
## him and the row straightens behind him → the whole train rushes down it, one after the other, each of them hurts → at its
## end they run into each other and lie in a heap for 1.2 s, seeing stars, taking 30 % more damage.
## How to beat it: leave the track sideways and stay off it until the LAST one is through, then strike into the heap. Kill the
## first and the next one puts the cap on; hit him while he whistles and the train does not leave.
## One left alone runs about howling and falls on his nose (0.65 s, a circle of 34 px): he lies there for 0.9 s. Or he finds
## another row that is not full, or another one like him, and holds on.
## The row is a Line, shared by its cars: who is where, the leader's trail, the track. One token for the whole train.

const GAP := 34.0               # px from one to the next, along the trail
const FULL := 5
const RING := 235.0             # they go round him about this far away
const TURN := 2.7               # rad/s the leader turns
const HURRY := 2.0              # x speed for one who has fallen behind
const START_MIN := 110.0
const START_MAX := 365.0
const TRACK := 420.0
const TRACK_MIN := 170.0
const LANE_W := 46.0
const WHISTLE := 0.95
const RUSH := 560.0             # px/s
const NOSE := 20.0
const BESIDE := 26.0            # who stands further off the track than this when it leaves has missed the train
const KNOCK := 60.0
const HEAP_TIME := 1.2
const HEAP_VULN := 0.3
const COOLDOWN := 4.0           # x Tune.tempo
const TRIP_R := 34.0
const TRIP_TIME := 0.65
const TRIP_WAY := 46.0
const TRIP_FROM := 175.0
const FLAT_TIME := 0.9
const TRIP_COOLDOWN := 2.6
const FIND := 280.0             # one alone sees another row from this far


## THE ROW.
class Line extends RefCounted:
	const STEP := 4.25           # px between two marks of the trail
	const N := 64
	static var _ids: int = 0
	var id: int = 0
	var cars: Array[Enemy] = []
	var pts: PackedVector2Array = PackedVector2Array()
	var head: int = 0
	var count: int = 0
	var tele: Telegraph = null           # the track while he whistles
	var from: Vector2
	var dir: Vector2 = Vector2.DOWN
	var length: float = 0.0
	var ready_at: float = 0.0
	var up_at: float = 0.0               # when the heap gets up
	var heaped: int = 0                  # how many lie in it
	var aboard: int = 0

	func _init() -> void:
		_ids += 1
		id = _ids
		pts.resize(N)

	## The trail starts anew at `at` as if they had come from behind (`way` ZERO: they all stand on one spot).
	func lay(at: Vector2, way: Vector2) -> void:
		head = N - 1
		count = N
		var r := Cfg.ARENA.grow(-Cfg.ARENA_PAD)
		for i in N:
			pts[N - 1 - i] = Mx.clamp_to_rect(at - way * STEP * float(i), r, 0.0)

	func push(at: Vector2) -> void:
		var last := pts[head]
		var d := last.distance_to(at)
		if d > STEP * 20.0:
			lay(at, Vector2.ZERO)
			return
		while d >= STEP:
			last += (at - last) * (STEP / d)
			head = (head + 1) % N
			pts[head] = last
			count = mini(count + 1, N)
			d = last.distance_to(at)

	## The place `d` px behind the leader, who stands on `at`.
	func place(at: Vector2, d: float) -> Vector2:
		var rem := pts[head].distance_to(at)
		if d <= rem:
			return at.lerp(pts[head], d / maxf(rem, 0.001))
		var k := (d - rem) / STEP
		var i := mini(int(k), count - 1)
		var j := mini(i + 1, count - 1)
		return pts[posmod(head - i, N)].lerp(pts[posmod(head - j, N)], k - floorf(k))

	func leave(e: Enemy) -> void:
		var i := cars.find(e)
		if i < 0:
			return
		cars.remove_at(i)
		if i == 0:
			tele = null
			if not cars.is_empty():
				# the next one is the first now: the trail begins where he is
				var back := clampi(int(GAP / STEP), 0, maxi(count - 2, 0))
				head = posmod(head - back, N)
				count -= back
				ready_at = maxf(ready_at, G.t + 1.0)

	func rushing() -> bool:
		for c in cars:
			if c.lane_on:
				return true
		return false

	## The track from the last one who is still on it to its end: that is what is not over yet.
	func paint(ci: CanvasItem, _u: float) -> void:
		var back := INF
		for c in cars:
			if c.lane_on:
				back = minf(back, (c.position - from).dot(dir))
		if back < length - LANE_W * 0.5:
			Telegraph.paint_run(ci, from + dir * maxf(back, LANE_W * 0.5), from + dir * (length - LANE_W * 0.5), LANE_W)


var _line: Line = null
var _i: int = 0                         # his place in it, 0 = the first
var _way: Vector2 = Vector2.DOWN        # where he walks
var _side: float = 1.0
var _walk: float = 0.0                  # px walked: the steps
var _moving: bool = false
var _run: float = 0.0                   # along the track, 0 = where it begins
var _lat: Vector2 = Vector2.ZERO        # how far off its middle he got on
var _hit_done: bool = false
var _down_until: float = -1.0           # he lies in the heap, or on his nose
var _down_i: int = 0                    # ... as the how-manieth
var _cap_t: float = -9.0
var _spot: Vector2
var _spot_from: Vector2
var _ready_at: float = 0.0
var _look_t: float = 0.0
var _old: Dictionary = {}               # what keep() wrote
var _fx_t: float = 0.0


func setup() -> void:
	radius = 14.0
	body_h = 54.0
	_side = 1.0 if seed_id % 2 == 0 else -1.0
	_ready_at = G.t + spawn_delay + SPAWN_TIME + 0.8


func think(dt: float) -> void:
	_moving = false
	if state != &"rush" and state != &"heap":
		armor = false                      # (a look that stopped him in the heap leaves it on)
	if _line == null:
		_get_on(true)
	var i := _line.cars.find(self)
	if i != _i:
		if i == 0 and _i > 0:
			_cap_t = G.t
		_i = i
	match state:
		&"idle":
			if _line.cars.size() == 1:
				_alone(dt)
			elif i == 0:
				_lead(dt)
			else:
				_follow(dt)
		&"whistle":
			if _line.tele == null or _line.tele.cancelled:
				_hush()
		&"brace":
			if _line.tele == null or _line.tele.cancelled:
				set_state(&"idle")
			else:
				_brace(dt)
		&"rush":
			_rush(dt)
		&"heap":
			armor = false
			set_state(&"idle")
		&"trip":
			_fall(dt)
		&"flat":
			if G.t >= _down_until:
				_ready_at = G.t + tempo(TRIP_COOLDOWN)
				set_state(&"idle")


# ======== THE ROW ========

## He holds on to a row of his own squad that is not full (or, `fresh` = false, to any near one), or starts one.
func _get_on(fresh: bool) -> void:
	var best: Line = null
	var best_d := INF if fresh else FIND
	for e: Enemy in world.enemies:
		if e == self or e.dead or e.kind != kind or not is_instance_valid(e):
			continue
		var l: Line = e.get(&"_line")
		if l == null or l == _line or l.cars.size() >= FULL or l.cars[0] != e:
			continue
		if fresh and e.squad != squad:
			continue
		if not fresh and (e.state != &"idle" or e.stun_t > 0.0):
			continue
		if fresh and not _old.is_empty() and int(e.get(&"_old").get("row", -1)) != int(_old.get("row", -2)):
			continue
		var d := e.position.distance_to(position)
		if d < best_d:
			best_d = d
			best = l
	if best == null:
		if _line == null:
			_line = Line.new()
			_line.cars.append(self)
			_way = to_player().normalized()
			_line.lay(position, _way)
			_line.ready_at = _ready_at + float(seed_id % 7) * 0.15
			_i = 0
			_call_kin()
		return
	if _line != null:
		_line.leave(self)
	_line = best
	# (a row that is taken up again stands in its old order; else he goes to the end)
	var at := best.cars.size()
	if fresh and not _old.is_empty():
		at = 0
		while at < best.cars.size() and int(best.cars[at].get(&"_old").get("at", 0)) < int(_old.at):
			at += 1
	best.cars.insert(at, self)
	if at == 0:
		_way = to_player().normalized()
		best.lay(position, _way)
	_i = at


## A new row: who still stands on his post in the same formation comes along, the nearest first, until it is full.
func _call_kin() -> void:
	for k in FULL - 1:
		var best: Enemy = null
		var best_d := INF
		for e: Enemy in world.enemies:
			if e == self or e.dead or not e.posted or e.kind != kind or e.squad != squad or e.release_at <= G.t + 0.7:
				continue
			var d := e.position.distance_squared_to(position)
			if d < best_d:
				best_d = d
				best = e
		if best == null:
			return
		best.release_at = G.t + 0.15 * float(k + 1)


func keep() -> Dictionary:
	if _line == null:
		return {}
	return {"row": _line.id, "at": _line.cars.find(self)}


func take_back(d: Dictionary) -> void:
	_old = d


## The first one: a snaking walk round the hero, and the whistle when he is within reach.
func _lead(dt: float) -> void:
	var l := _line
	if l.heaped > 0:
		# out of the heap: they peel off it one after the other
		l.heaped = 0
		l.lay(position, Vector2.ZERO)
	intent = &"prowl"
	var d := dist_to_player()
	if G.t >= l.ready_at and G.t >= _ready_at and d >= START_MIN and d <= START_MAX and not world.player.dead and _seen() and not l.rushing():
		l.dir = to_player() / d
		l.from = position
		l.length = minf(TRACK, _wall(l.dir))
		if l.length >= maxf(TRACK_MIN, d) and want_token(false, true):
			_whistle()
			return
	# he waits for who has fallen behind
	var lag := 0.0
	for i in range(1, l.cars.size()):
		lag = maxf(lag, l.cars[i].position.distance_to(l.place(position, GAP * float(i))))
	_steer(dt, RING, 0.75)
	_go(_way * move_speed() * (1.0 - clampf((lag - 24.0) / 70.0, 0.0, 0.75)), dt)
	l.push(position)


## Turns `_way` towards a walk round the hero at `ring` px, with a wave in it, and off the walls.
func _steer(dt: float, ring: float, wave: float) -> void:
	var v := to_player()
	var d := v.length()
	v = v / d if d > 1.0 else _way
	var want := v.orthogonal() * _side + v * clampf((d - ring) / 90.0, -1.3, 1.3)
	want = want.rotated(sin(G.t * 1.7 + float(seed_id % 63) * 0.1) * wave)
	var r := Cfg.ARENA.grow(-Cfg.ARENA_PAD - 8.0)
	var near := 70.0
	want.x += maxf(0.0, 1.0 - (position.x - r.position.x) / near) * 2.2 - maxf(0.0, 1.0 - (r.end.x - position.x) / near) * 2.2
	want.y += maxf(0.0, 1.0 - (position.y - r.position.y) / near) * 2.2 - maxf(0.0, 1.0 - (r.end.y - position.y) / near) * 2.2
	if G.rng.randf() < dt * 0.16:
		_side = -_side                 # now and then the other way round
	if want.length_squared() > 0.001:
		_way = _way.rotated(clampf(_way.angle_to(want), -TURN * dt, TURN * dt))


func _go(vel_px: Vector2, dt: float) -> void:
	var from_at := position
	position = Mx.clamp_to_rect(position + vel_px * dt, Cfg.ARENA, Cfg.ARENA_PAD)
	_step(position - from_at)


func _step(moved: Vector2) -> void:
	var px := moved.length()
	if px < 0.02:
		return
	_walk += px
	_moving = true
	if absf(moved.x) > px * 0.25:
		facing = 1 if moved.x > 0.0 else -1


func _follow(dt: float) -> void:
	intent = &"close"
	var l := _line
	var goal := l.place(l.cars[0].position, GAP * float(_i))
	_to(goal, dt, HURRY)


func _to(goal: Vector2, dt: float, mult: float) -> void:
	var v := goal - position
	var d := v.length()
	if d < 0.3:
		return
	_go(v / d * minf(d * 11.0, move_speed() * mult), dt)


# ======== THE TRACK ========

func plan(c: Telegraph) -> bool:
	if _line == null or _line.cars.size() < 2:
		c.shape = Telegraph.Shape.CIRCLE
		c.pos = _spot
		c.r = TRIP_R
		c.dur = TRIP_TIME * windup_mul()
		return true
	c.shape = Telegraph.Shape.STRIP
	c.pos = _line.from
	c.dir = _line.dir
	c.length = _line.length
	c.width = LANE_W
	c.dur = WHISTLE * windup_mul()
	return true


## The last of them comes down the same track a little later.
func plan_rest(also: Array[Telegraph]) -> void:
	if _line == null or _line.cars.size() < 2:
		return
	var c := Telegraph.new()
	c.owner = self
	plan(c)
	c.dur += GAP * float(_line.cars.size() - 1) / RUSH
	also.append(c)


func lane_speed() -> float:
	return RUSH


func _whistle() -> void:
	var l := _line
	if absf(l.dir.x) > 0.12:
		facing = 1 if l.dir.x > 0.0 else -1
	l.tele = warn_strip(l.from, l.dir, l.length, LANE_W, WHISTLE, dmg, {"on_fire": _depart})
	set_state(&"whistle")
	_toot()
	for i in range(1, l.cars.size()):
		var c := l.cars[i]
		if c.state == &"idle" and c.stun_t <= 0.0 and c.stagger_t <= 0.0:
			c.set_state(&"brace")


## The row behind him swings into line with the track.
func _brace(dt: float) -> void:
	var l := _line
	_to(Mx.clamp_to_rect(l.from - l.dir * GAP * float(_i), Cfg.ARENA, Cfg.ARENA_PAD), dt, HURRY * 1.2)
	if not _moving and absf(l.dir.x) > 0.12:
		facing = 1 if l.dir.x > 0.0 else -1


## Nothing leaves: he was struck, or stunned, or the round is over.
func _hush() -> void:
	release_token()
	if _line != null:
		_line.tele = null
		_line.ready_at = maxf(_line.ready_at, G.t + 1.2)
	set_state(&"idle")


func _depart(_t: Telegraph) -> void:
	var l := _line
	l.tele = null
	if dead or state != &"whistle":
		return
	l.heaped = 0
	l.aboard = 0
	l.up_at = 0.0
	for c in l.cars:
		if c.call(&"_board"):
			l.aboard += 1
	Sfx.play(&"charger_rush", 0.6, 1.35)
	G.fx.dust(position - l.dir * 20.0, 6, 150.0, -l.dir)
	G.fx.custom(l.paint, l.length / RUSH + 0.6, true)


func _board() -> bool:
	if dead or (state != &"whistle" and state != &"brace"):
		return false
	var l := _line
	var v := position - l.from
	_run = v.dot(l.dir)
	_lat = v - l.dir * _run
	if _lat.length() > BESIDE or _run > 20.0 or _run < -GAP * float(FULL + 1):
		set_state(&"idle")                  # he has missed it, and runs after it
		return false
	_hit_done = false
	armor = true
	lane_on = true
	lane_from = l.from
	lane_dir = l.dir
	lane_len = l.length
	lane_w = LANE_W
	lane_t0 = G.t - _run / RUSH
	_fx_t = 0.0
	pop_squash(1.25, 0.8)
	set_state(&"rush")
	return true


func _rush(dt: float) -> void:
	var l := _line
	var end := l.length - 14.0
	var prev := _run
	_run = minf(_run + RUSH * dt, end)
	_lat *= exp(-9.0 * dt)
	var from_at := position
	position = Mx.clamp_to_rect(l.from + l.dir * _run + _lat, Cfg.ARENA, Cfg.ARENA_PAD - 8.0)
	_step(position - from_at)
	var pl := world.player
	if not _hit_done and not pl.dead and _run + NOSE > 0.0:
		# what the track showed (a telegraph pads its shape by half the hero's radius), swept by his front
		var a := l.from + l.dir * maxf(prev - 8.0, 0.0)
		var b := l.from + l.dir * clampf(_run + NOSE, 0.0, l.length - LANE_W * 0.5)
		if Mx.seg_dist(pl.position, a, b) <= LANE_W * 0.5 + Cfg.PLAYER_RADIUS * 0.5:
			_hit_done = true                 # once each: through them with a dash is a clean dodge
			var lat := l.dir.orthogonal()
			if (pl.position - position).dot(lat) < 0.0:
				lat = -lat
			if world.hurt_player(dmg, pl.position - (l.dir * 0.4 + lat).normalized() * 30.0, KNOCK, true):
				G.fx.star(pl.chest(), 56.0, 8, Pal.DARK, 0.13)
	_fx_t -= dt
	if _fx_t <= 0.0:
		_fx_t = 0.07
		G.fx.dust(position - l.dir * 12.0, 1, 70.0, -l.dir)
	if _run >= end:
		_pile()


## The end of the track: he runs into who is there already.
func _pile() -> void:
	var l := _line
	lane_on = false
	if l.up_at <= G.t:
		l.up_at = G.t + HEAP_TIME + GAP / RUSH * float(maxi(l.aboard - 1, 0))
		l.ready_at = l.up_at + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
		Sfx.play(&"jump_land", 0.6, 1.0)
	_down_i = l.heaped
	l.heaped += 1
	position += Vector2(0.0, 0.4 * float(_down_i))      # (who lies on top is drawn on top)
	var sec := l.up_at - G.t
	_down_until = l.up_at
	add_vuln(&"heap", HEAP_VULN, sec)
	stun_t = maxf(stun_t, sec)                          # set directly: stun() would throw the state away
	pop_squash(1.3, 0.72)
	Sfx.play(&"mark_pop", 0.35, 0.8 + 0.12 * float(_down_i))
	G.fx.dust(position, 3, 110.0, l.dir)
	set_state(&"heap")
	if token:
		release_token()


# ======== ALONE ========

## Nobody holds on to him: he runs about and howls, falls on his nose, or finds somebody.
func _alone(dt: float) -> void:
	var l := _line
	l.heaped = 0
	intent = &"prowl"
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = 0.5
		_get_on(false)
		if _line != l:
			return
	var d := dist_to_player()
	if G.t >= _ready_at and d <= TRIP_FROM and not world.player.dead and _seen():
		var v := to_player() / maxf(d, 1.0)
		_spot = Mx.clamp_to_rect(position + v * minf(d, TRIP_WAY), Cfg.ARENA, Cfg.ARENA_PAD)
		if want_token():
			_spot_from = position
			if absf(v.x) > 0.12:
				facing = 1 if v.x > 0.0 else -1
			warn_circle(_spot, TRIP_R, TRIP_TIME, dmg, {"knock": 40.0, "then": _on_nose})
			set_state(&"trip")
			return
	_steer(dt, 95.0 if G.t >= _ready_at else 170.0, 1.1)
	_go(_way * move_speed() * 1.25, dt)
	separate(dt)
	l.push(position)


## Three steps he can no longer stop.
func _fall(_dt: float) -> void:
	if telegraphs.is_empty():
		release_token()
		_ready_at = maxf(_ready_at, G.t + 1.2)
		set_state(&"idle")
		return
	var u := clampf(st / (TRIP_TIME * windup_mul()), 0.0, 1.0)
	var from_at := position
	position = _spot_from.lerp(_spot, u * u * 0.8 + u * 0.2)
	_step(position - from_at)
	_walk += 3.0


func _on_nose(_landed: bool) -> void:
	if dead or state != &"trip":
		return
	release_token()
	_down_i = 0
	_down_until = G.t + FLAT_TIME
	add_vuln(&"heap", HEAP_VULN, FLAT_TIME)
	pop_squash(1.35, 0.6)
	Sfx.play(&"jump_land", 0.6, 1.25)
	G.fx.dust(position, 5, 130.0)
	set_state(&"flat")


## His whole body stands where the player can see it.
func _seen() -> bool:
	return position.y - body_h * draw_scale >= Cfg.FIELD.position.y and position.y <= Cfg.FIELD.end.y and absf(position.x) <= Cfg.FIELD.size.x * 0.5


## From where he stands to the wall along `dir`.
func _wall(dir: Vector2) -> float:
	var a := Cfg.ARENA.grow(-Cfg.ARENA_PAD)
	var t := INF
	if absf(dir.x) > 0.0001:
		t = minf(t, ((a.end.x if dir.x > 0.0 else a.position.x) - position.x) / dir.x)
	if absf(dir.y) > 0.0001:
		t = minf(t, ((a.end.y if dir.y > 0.0 else a.position.y) - position.y) / dir.y)
	return maxf(t, 0.0)


func _off() -> void:
	armor = false
	lane_on = false
	_moving = false


## A stun that goes through takes him out of whatever they were doing; the others go on.
func stun(sec: float) -> void:
	var was := state
	super.stun(sec)
	if state != was:
		_off()
		if was == &"whistle" and _line != null:
			_line.tele = null
			_line.ready_at = maxf(_line.ready_at, G.t + 1.5)


func on_flinch() -> void:
	_off()
	if _line != null and _i == 0:
		_line.tele = null
		_line.ready_at = maxf(_line.ready_at, G.t + 1.0)


func on_death(_h: Hit) -> void:
	_off()
	if _line != null:
		_line.leave(self)


## (taken off the field without dying: the row must not hold on to nobody)
func _exit_tree() -> void:
	if _line != null:
		_line.leave(self)


# ======== LOOK ========
# Three children, drawn without arms and legs: those are the game's, so that the hands really lie on the shoulders in front.
# The row bobs one after the other like a caterpillar. The cap sits on whoever is first; he puts it on when it falls to him.

static var A_KID := Brush.art(&"foes", &"train_kid")
static var A_CAP := Brush.art(&"foes", &"train_cap")

const HAT: Array[Vector2] = [Vector2(1.0, -48.0), Vector2(1.0, -46.0), Vector2(1.0, -45.5)]
const EYES: Array[Vector2] = [Vector2(4.0, -37.0), Vector2(4.5, -31.5), Vector2(4.5, -33.5)]
const ARM_W := 4.2
const LEG := 7.0


func draw_body() -> void:
	Kit.begin(self)
	var who := seed_id % 3
	var live := dying_t < 0.0 and not preview
	var acting := live and stun_t <= 0.0 and stagger_t <= 0.0
	var first := preview or (_line != null and _i == 0)
	if live and G.t < _down_until:
		_draw_down(who, first)
		return
	var alone := live and _line != null and _line.cars.size() == 1
	var ph := _walk * 0.125 - float(_i) * 0.95
	var bob := absf(sin(ph)) * 5.0 if _moving and acting else 0.0
	var act := Kit.breathe(0.03, 3.6)
	if _moving and acting:
		act *= Kit.stretch(0.1 * (absf(sin(ph)) - 0.5))
	var lean := 0.05
	var hand_a := Vector2(9.0, -14.0)
	var hand_b := Vector2(-11.0, -14.0)
	var pull := 0.0
	if acting:
		match state:
			&"whistle":
				# twice: up with the arm, and down on the cord
				var u := clampf(st / (WHISTLE * windup_mul()), 0.0, 1.0)
				pull = absf(sin(clampf(u * 1.12, 0.0, 1.0) * TAU))
				act *= Kit.stretch(-0.12 + 0.24 * pull)
				hand_a = Vector2(lerpf(25.0, 20.0, pull), lerpf(-37.0, -70.0, pull))
				hand_b = Vector2(-12.0, -18.0)
				lean = 0.02 + 0.14 * smoothstep(0.8, 1.0, u)
			&"rush":
				lean = 0.3
				bob = absf(sin(st * 26.0 - float(_i))) * 4.0
				# the first one's arms are the rods of the wheels
				hand_a = Vector2(15.0 + cos(st * 34.0) * 7.0, -19.0 + sin(st * 34.0) * 6.0)
				hand_b = Vector2(-9.0 + cos(st * 34.0 + PI) * 6.0, -19.0 + sin(st * 34.0 + PI) * 6.0)
			&"brace":
				act *= Kit.crouch(1.0, 0.1)
			&"trip":
				var u := clampf(st / (TRIP_TIME * windup_mul()), 0.0, 1.0)
				lean = 0.15 + 0.75 * u * u
				hand_a = Vector2(27.0, -34.0 + sin(st * 40.0) * 8.0)
				hand_b = Vector2(-25.0, -38.0 - sin(st * 40.0) * 8.0)
			_:
				if alone:
					# both arms in the air
					hand_a = Vector2(27.0 + sin(G.t * 21.0) * 2.0, -52.0 + cos(G.t * 17.0) * 5.0)
					hand_b = Vector2(-25.0 + sin(G.t * 19.0) * 2.0, -52.0 - cos(G.t * 17.0) * 5.0)
					lean = 0.12
				elif first:
					hand_a = Vector2(14.0 + cos(ph * 2.0) * 5.0, -17.0 + sin(ph * 2.0) * 5.0)
					hand_b = Vector2(-10.0 - cos(ph * 2.0) * 4.0, -17.0 - sin(ph * 2.0) * 4.0)
	elif stagger_t > 0.0:
		lean = Kit.recoil(self)
		hand_a = Vector2(18.0, -44.0)
		hand_b = Vector2(-18.0, -42.0)
	elif live:
		lean = sin(G.t * 6.0 + float(_i)) * 0.14
	# on to the one before him
	var held := false
	if acting and _i > 0 and _line != null and _i < _line.cars.size():
		var f := _line.cars[_i - 1]
		var v := (f.position - position) / draw_scale
		if v.length_squared() < 60.0 * 60.0:
			held = true
			var s := Vector2(v.x * float(facing), v.y - 23.0)
			hand_a = s + Vector2(-3.0, 1.0)
			hand_b = s + Vector2(-7.0, -2.0)
	# the legs run under the smock
	var walk := _walk * 0.24 if acting and state != &"rush" else (st * 40.0 if acting else 0.0)
	Kit.legs(self, 5.0, LEG, walk, 6.5 if _moving and acting else 0.0)
	var base := Vector2(0.0, -LEG + 3.0 - bob)
	var q := Kit.sq * act
	var map := Transform2D(Vector2(q.x, 0.0), Vector2(-lean * q.y, q.y), base)
	if not held:
		_arm(map * Vector2(-5.0, -20.0), map * hand_b, -1.0)
	elif hand_b.y < -23.0:
		_arm(map * Vector2(-3.0, -20.0), hand_b, 1.0)
	Kit.pic(self, A_KID, who, Kit.boil(2), base, act, lean)
	_face(who, alone)
	if first:
		_cap(who)
	if held:
		if hand_b.y >= -23.0:
			_arm(map * Vector2(-1.0, -20.0), hand_b, 1.0)
		_arm(map * Vector2(4.0, -19.0), hand_a, 1.0)
	else:
		_arm(map * Vector2(5.0, -20.0), map * hand_a, 1.0)
	if pull > 0.0 and not Kit.solid:
		_toots(pull)


func _arm(a: Vector2, b: Vector2, bow: float) -> void:
	Kit.curve(self, a, (a + b) * 0.5 + Vector2(1.5 * bow, 5.0), b, ARM_W)
	Kit.ball(self, b, 4.6)


func _face(who: int, howl: bool) -> void:
	var e := EYES[who]
	if howl and stun_t <= 0.0 and not Kit.solid:
		# eyes shut, mouth open as wide as it goes, and it runs down on both sides
		Kit.eyes_on(self, e.x, e.y - 1.0, 11.0, 2.9, Kit.Eye.DOT, Kit.OUCH)
		Kit.dot(self, Kit.on(e.x + 0.5, e.y + 7.5), 4.2 + sin(G.t * 23.0) * 0.7)
		for i in 2:
			var u := fposmod(G.t * 2.3 + float(i) * 0.5, 1.0)
			var s := -1.0 if i == 0 else 1.0
			Kit.ball(self, Kit.on(e.x + s * (9.0 + u * 13.0), e.y - 2.0 - 26.0 * u * (1.0 - u) + 14.0 * u), 3.6 * (1.0 - u * 0.4))
		return
	Kit.eyes_on(self, e.x, e.y, 9.5, 2.7, Kit.Eye.DOT)


func _cap(who: int) -> void:
	var u := clampf((G.t - _cap_t) / 0.22, 0.0, 1.0)
	var at := HAT[who] + Vector2(0.0, -26.0 * (1.0 - u) * (1.0 - u))
	Kit.prop(self, A_CAP, 0, 0, Kit.on(at.x, at.y), (Kit.on(at.x + 10.0, at.y) - Kit.on(at.x, at.y)).normalized().rotated(-0.06 + 0.5 * (1.0 - u)))


## Flat on the floor, or on whoever lies there already, feet in the air.
func _draw_down(who: int, first: bool) -> void:
	var up := 0.0
	if _line != null:
		for c in _line.cars:
			if c != self and G.t < float(c.get(&"_down_until")) and int(c.get(&"_down_i")) < _down_i and c.position.distance_squared_to(position) < 500.0:
				up += 17.0
	var s := 1.0 if (_down_i + (seed_id if state == &"flat" else 0)) % 2 == 0 else -1.0
	var left := _down_until - G.t
	var wob := sin(G.t * 8.0 + float(_down_i) * 1.7) * 0.05
	# they roll off it at the end
	var rise := smoothstep(0.2, 0.0, left)
	var rot := (PI * 0.5 + wob) * s * (1.0 - rise * 0.5)
	var base := Vector2(-20.0 * s, -14.0 - up) * (1.0 - rise * 0.6)
	var kick := sin(G.t * 13.0 + float(_down_i) * 2.0) * 3.0
	var q := Transform2D(rot, base)
	for i in 2:
		var x := -5.0 + 10.0 * float(i)
		Kit.stroke(self, q * Vector2(x, -7.0), q * Vector2(x + kick * (1.0 - 2.0 * float(i)), 5.0))
	Kit.pic(self, A_KID, who, Kit.boil(2), base, Vector2.ONE, 0.0, rot)
	var e := EYES[who]
	Kit.eyes_on(self, e.x, e.y, 9.5, 3.0, Kit.Eye.DOT, Kit.SHUT if state != &"flat" else Kit.OUCH)
	if first:
		_cap(who)


## What comes out of the chimney he has not got.
func _toots(pull: float) -> void:
	for i in 2:
		var u := fposmod(st * 2.1 + float(i) * 0.5, 1.0)
		var r := (3.0 + 5.0 * u) * pull
		if r > 1.5:
			Kit.ball(self, Vector2(-8.0 - 14.0 * u - 5.0 * float(i), -66.0 - 16.0 * u), r)


func _toot() -> void:
	Sfx.play(&"bomber_beep", 0.35, 1.5)
	after(0.45, _toot_again)


func _toot_again() -> void:
	if state == &"whistle":
		Sfx.play(&"bomber_beep", 0.35, 1.5)
