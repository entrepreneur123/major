extends Enemy
## 기차놀이 (train): small children who play trains: up to five bodies that walk as ONE. Skill tested: step off the TRACK.
## Loop: the first (conductor's cap) leads the row in curves round the hero, the others hold on to the shoulders before them and
## walk exactly where he walked → he stops and pulls the whistle twice (0.95 s) while a track of up to 420 x 46 px lies before
## him and the row straightens behind him → the whole train rushes down it, one after the other, each of them hurts → at its
## end they run into each other and lie in a heap for 1.2 s, seeing stars, taking 30 % more damage.
## A hero who runs has the track laid across his way (Enemy.mark), and the row goes round the place he is running to.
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
			if _old.is_empty():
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


## The first one: a snaking walk round the hero, and the whistle when he is within reach.
func _lead(dt: float) -> void:
	var l := _line
	if l.heaped > 0:
		# out of the heap: they peel off it one after the other
		l.heaped = 0
		l.lay(position, Vector2.ZERO)
	intent = &"prowl"
	var at := mark(wind_of(WHISTLE) + dist_to_player() / RUSH) - position
	var d := at.length()
	if G.t >= l.ready_at and G.t >= _ready_at and d >= START_MIN and d <= START_MAX and not world.player.dead and _seen() and not l.rushing():
		l.dir = at / d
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
	_stride(_way * move_speed() * (1.0 - clampf((lag - 24.0) / 70.0, 0.0, 0.75)), dt)
	l.push(position)


## Turns `_way` towards a walk round the hero at `ring` px, with a wave in it, and off the walls.
func _steer(dt: float, ring: float, wave: float) -> void:
	var v := world.hero_at(RING_LEAD * cut()) - position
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


## The one who goes where he likes gets up speed first (the others are drawn along by _to, which eases by itself).
func _stride(want: Vector2, dt: float) -> void:
	var from_at := position
	go(want, dt)
	position = Mx.clamp_to_rect(position, Cfg.ARENA, Cfg.ARENA_PAD)
	_step(position - from_at)


func _step(moved: Vector2) -> void:
	var px := moved.length()
	if px < 0.02:
		return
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


## The whole row is what is announced and what comes: every one of them, not only the one in front.
func warning() -> bool:
	return super() or state == &"brace" or state == &"rush"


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
	G.fx.foe_dust(position - l.dir * 20.0, 6, 150.0, -l.dir)
	G.fx.lane(l.paint, l.length / RUSH + 0.6)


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
				G.fx.star(pl.chest(), 56.0, 8, Pal.ENEMY, 0.13)
	_fx_t -= dt
	if _fx_t <= 0.0:
		_fx_t = 0.07
		G.fx.foe_dust(position - l.dir * 12.0, 1, 70.0, -l.dir)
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
	G.fx.foe_dust(position, 3, 110.0, l.dir)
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
	var at := mark(wind_of(TRIP_TIME)) - position
	var d := at.length()
	if G.t >= _ready_at and d <= (TRIP_FROM if world.heat < SMART_FROM else TRIP_WAY + TRIP_R) and not world.player.dead and _seen():
		var v := at / maxf(d, 1.0)
		_spot = Mx.clamp_to_rect(position + v * minf(d, TRIP_WAY), Cfg.ARENA, Cfg.ARENA_PAD)
		if want_token():
			_spot_from = position
			if absf(v.x) > 0.12:
				facing = 1 if v.x > 0.0 else -1
			warn_circle(_spot, TRIP_R, TRIP_TIME, dmg, {"knock": 40.0, "then": _on_nose})
			set_state(&"trip")
			return
	_steer(dt, 95.0 if G.t >= _ready_at else 170.0, 1.1)
	_stride(_way * move_speed() * 1.25, dt)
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


func _on_nose(_landed: bool) -> void:
	if dead or state != &"trip":
		return
	release_token()
	_down_i = 0
	_down_until = G.t + FLAT_TIME
	_ready_at = _down_until + tempo(TRIP_COOLDOWN)      # (now: a blow may put him on his feet early)
	add_vuln(&"heap", HEAP_VULN, FLAT_TIME)
	pop_squash(1.35, 0.6)
	Sfx.play(&"jump_land", 0.6, 1.25)
	G.fx.foe_dust(position, 5, 130.0)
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
# Small children: a smock, and on it, loose, a head as big as all the rest. So whatever they do, the head comes after it and nods on, and the
# cap comes after the head. Arms and legs are the game's: the hands really lie on the shoulders in front, the feet really stand on the floor.
#   walks    they waddle, each foot in its own time; who falls behind is drawn along by his arms; one who has lost the row reaches for it
#   posted   one goes on tiptoe to see something, one wipes his nose with his sleeve, one twists to and fro until her pigtails fly
#   whistle  up on his toes, and down on the cord with all his weight; again; each toot jolts through the row from front to back;
#            then they all sink back on their heels, one after the other, and tremble
#   rush     legs like wheels, turned by the ground; the rails have joints, and every one of them is thrown up at the same place
#   heap     each comes flying over those who lie there, plop; who lies below is squeezed; they wriggle out again
#   alone    howls with his head thrown back, arms flailing with his steps; trips, rows with his arms, and falls round his feet on his nose;
#            lies still for a moment; then it begins: fists and feet

static var A_SMOCK := Brush.art(&"foes", &"train_smock")
static var A_HEAD := Brush.art(&"foes", &"train_head")
static var A_CAP := Brush.art(&"foes", &"train_cap")

const NECK := Vector2(0.5, -23.0)
# (on the head: its neck is 0, 0)
const HAT: Array[Vector2] = [Vector2(1.0, -25.0), Vector2(1.0, -23.0), Vector2(1.0, -22.5)]
const EYES: Array[Vector2] = [Vector2(4.0, -14.0), Vector2(4.5, -8.5), Vector2(4.5, -10.5)]
const ARM_W := 4.2
const HEM := -4.0               # how high the smock is held up over the floor
const FEET := 10.0
const STRIDE := 19.0            # to the side; towards us or away it is seen shorter
const STRIDE_Y := 11.0
const LIFT := 4.5
const JOINT := 84.0             # px from one joint of the rails to the next
const TOOTS := [0.05, 0.47]     # seconds into the whistle: when his weight comes on the cord
const FALL := 0.2               # seconds until he lies

enum { LEAN, GIVE, HEAD, BOB, CAP, AX, AY, BX, BY, SPRINGS }
var _late := PackedFloat32Array()
var _late_at: float = -9.0
var _late_dt: float = -1.0
var _grip: float = 0.0          # how far his hands are on the shoulders before him
var _back: Vector2 = Vector2(0.0, -24.0)       # where his own shoulders are, for who comes behind (px of the field, from his feet)


func draw_body() -> void:
	Kit.begin(self)
	_late_dt = G.t - _late_at if not preview else -1.0
	if _late_dt > 0.25 or _late.is_empty():
		_late.resize(SPRINGS * 2)
		_late_dt = -1.0
	_late_at = G.t
	var who := seed_id % 3
	var live := dying_t < 0.0 and not preview
	var acting := live and stun_t <= 0.0 and stagger_t <= 0.0
	var first := preview or (_line != null and _i == 0)
	if live and G.t < _down_until:
		_draw_down(who, first)
		return
	var alone := live and _line != null and _line.cars.size() == 1
	var stride := lerpf(STRIDE, STRIDE_Y, absf(mo.dir.y))
	var fa := Kit.foot(0, 2, FEET, stride, LIFT)
	var fb := Kit.foot(1, 2, FEET, stride, LIFT)
	if dying_t >= 0.0:
		# (thrown off the floor: they hang from it, and kick)
		var k := sin(G.t * 24.0) * 5.0
		fa = Vector2(-FEET * 0.5 + k, 0.0)
		fb = Vector2(FEET * 0.5 - k, 0.0)
	var step := Kit.gait(3.0, 0.15)
	var walk := mo.gait if live else 0.0
	# what the pose asks for
	var act := Kit.breathe(0.022, 2.6)
	var lean := 0.04
	var give := 0.0
	var roll := step.y
	var up := step.x
	var to_side := 0.0
	var nod := 0.0                             # the head: turned ...
	var chin := 0.0                            # ... and lifted
	var hand_a := Vector2(10.0, -12.0)
	var hand_b := Vector2(-11.0, -12.0)
	var quick := 420.0
	var reach := false
	var dir := _line.dir if _line != null else Vector2.DOWN
	if acting:
		match state:
			&"whistle", &"brace":
				# (the row does what the first one does, each a little later)
				var t := _line.cars[0].st - 0.055 * float(_i)
				var w := t / (WHISTLE * windup_mul())
				var pull := maxf(_bump(t, TOOTS[0], TOOTS[0] + 0.24), _bump(t, TOOTS[1], TOOTS[1] + 0.24))
				var tense := smoothstep(0.62, 0.9, w)
				if first:
					var high := maxf(1.0 - smoothstep(0.04, 0.1, t), _bump(t, 0.24, TOOTS[1] + 0.1))
					give = 0.12 * high - 0.17 * pull
					hand_a = Vector2(26.0, -36.0).lerp(Vector2(23.0, -66.0), high)
					hand_b = Vector2(-13.0, -20.0 + 6.0 * high)
					quick = 2400.0
					nod = -0.12 * high + 0.1 * pull
					if t > TOOTS[1] + 0.26:
						# the rods: they turn back a little before they go
						var a := -1.9 * tense
						hand_a = Vector2(14.0 + cos(a) * 7.0, -19.0 + sin(a) * 7.0)
						hand_b = Vector2(-9.0 - cos(a) * 6.0, -19.0 - sin(a) * 6.0)
						quick = 500.0
				else:
					give = -0.12 * pull
					nod = 0.16 * pull
				give -= 0.13 * tense
				lean -= 0.2 * tense * dir.x * Kit.side
				chin = 3.0 * tense * dir.y
				to_side = sin(Kit.t * 66.0) * 0.8 * smoothstep(0.75, 1.0, w)
			&"rush":
				var rail := _run / JOINT
				up = absf(sin(rail * PI)) * 5.0
				roll = sin(rail * TAU) * 0.05
				give = 0.09 * absf(sin(rail * PI)) - 0.05
				lean = 0.34 * dir.x * Kit.side
				nod = -0.1
				chin = -4.0 * dir.y
				var a := _run * 0.085 + float(_i) * 0.9
				fa = _wheel(a, dir, -1.0)
				fb = _wheel(a + PI, dir, 1.0)
				hand_a = Vector2(14.0 + cos(a) * 7.0, -18.0 + sin(a) * 6.5)
				hand_b = Vector2(-9.0 - cos(a) * 6.0, -18.0 - sin(a) * 6.5)
				quick = 9000.0
			&"trip":
				# his foot has stayed behind; the rest goes on
				var w := clampf(st / (TRIP_TIME * windup_mul()), 0.0, 1.0)
				roll = 0.16 * smoothstep(0.0, 0.2, w) + 0.95 * w * w * w + step.y * (1.0 - w)
				give = 0.1 * w
				nod = -0.35 * smoothstep(0.1, 0.5, w)
				var a := st * 25.0
				hand_a = Vector2(5.0 + cos(a) * 21.0, -23.0 + sin(a) * 21.0)
				hand_b = Vector2(-5.0 - cos(a) * 21.0, -23.0 - sin(a) * 21.0)
				quick = 5000.0
			_:
				if alone:
					# he takes a breath, and another, and out it comes
					var sob := _bump(fposmod(G.t * 1.25 + Kit.phase, 1.0), 0.0, 0.42)
					var swing := clampf(step.y / 0.15, -1.0, 1.0)
					nod = -0.24 + 0.2 * sob
					chin = 2.0 - 3.0 * sob
					give = 0.05 - 0.09 * sob
					hand_a = Vector2(25.0, -46.0 - 13.0 * swing)
					hand_b = Vector2(-23.0, -46.0 + 13.0 * swing)
					quick = 300.0
					lean = 0.06 + 0.06 * walk
				elif first and G.t - _cap_t < 0.5:
					# now it is his: with both hands, down over the ears
					hand_a = Vector2(17.0, -52.0)
					hand_b = Vector2(-15.0, -52.0)
					give = -0.12 * _bump(G.t - _cap_t, 0.2, 0.45)
					quick = 1500.0
				elif walk > 0.3:
					if first:
						var a := mo.px * 0.19
						hand_a = Vector2(13.0 + cos(a) * 6.0, -16.0 + sin(a) * 6.0)
						hand_b = Vector2(-10.0 - cos(a) * 5.0, -16.0 - sin(a) * 5.0)
						quick = 1500.0
					elif _i > 0:
						reach = true
				else:
					# his weight on one foot, then on the other; and what he does when nothing happens
					to_side = clampf(sin(Kit.t * 0.95 + Kit.phase * 2.0) * 2.4, -1.0, 1.0) * 1.8 * (1.0 - walk)
					roll += to_side * 0.022
					var u := fposmod(Kit.t + Kit.phase * 1.7, 4.7 + 0.8 * float(who))
					match who:
						0:
							var q := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(1.0, 1.12, u))
							give = 0.15 * q
							chin = 2.5 * q
							nod = 0.17 * sin(u * 7.0) * q
						1:
							var q := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.75, 0.95, u))
							hand_a = hand_a.lerp(Vector2(15.0, -25.0 - 10.0 * _bump(u, 0.3, 0.8)), q)
							nod = -0.2 * q * smoothstep(0.25, 0.5, u)
						2:
							var q := smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(1.3, 1.7, u))
							var tw := sin(u * 8.4) * q
							lean += 0.2 * tw
							act.x *= 1.0 - 0.1 * absf(tw)
							nod = 0.12 * tw
							hand_a = Vector2(11.0 + 5.0 * q, -12.0 - 5.0 * q - 3.0 * tw)
							hand_b = Vector2(-12.0 - 5.0 * q, -12.0 - 5.0 * q + 3.0 * tw)
	elif stagger_t > 0.0:
		lean = Kit.recoil(self) * 1.2
		nod = lean * 1.1
		give = -0.06
		hand_a = Vector2(21.0, -43.0)
		hand_b = Vector2(-20.0, -41.0)
		quick = 1500.0
	elif live:
		# his head is too heavy: it goes round, and he goes round under it
		var a := Kit.t * 5.2 + Kit.phase
		lean = cos(a) * 0.16
		nod = -cos(a + 0.7) * 0.34
		chin = -1.5 + sin(a) * 1.5
		give = -0.06
	# ---- on to the one before him
	var held := false
	var s := Vector2.ZERO
	if acting and _i > 0 and _line != null and _i < _line.cars.size() and state != &"trip":
		var f: Enemy = _line.cars[_i - 1]
		var v := (f.position - position) / draw_scale
		if v.length_squared() < 60.0 * 60.0:
			held = true
			var at: Vector2 = f.get(&"_back")
			s = (f.position + at - position - draw_at) / draw_scale
			s.x /= face_w()
			if state != &"rush":
				# the arms draw him along, or push him back
				var d := maxf(v.length(), 1.0)
				lean += clampf((d - 32.0) / 30.0, -0.3, 0.5) * 0.4 * v.x * Kit.side / d
	if reach and not held:
		# wait for me!
		hand_a = Vector2(27.0, -27.0 + 4.0 * step.y / 0.15)
		hand_b = Vector2(24.0, -33.0 - 4.0 * step.y / 0.15)
		lean += 0.12
	# ---- what comes late
	give = _hang(GIVE, give, 900.0, 34.0)
	lean = _hang(LEAN, lean, 420.0, 26.0)
	act *= Kit.stretch(give)
	var base := Vector2(0.0, HEM).rotated(roll) + Vector2(to_side, -up)
	var q := Kit.sq * act
	var ln := lean + Kit.tilt
	var map := Transform2D(Vector2(q.x, 0.0).rotated(roll), Vector2(-ln * q.y, q.y).rotated(roll), base)
	var tip := roll + ln * 0.9
	var turn := clampf(_hang(HEAD, tip * 0.4 + nod, 240.0, 12.0), tip - 0.6, tip + 0.6) if live else tip
	var neck := map * NECK
	neck.y += clampf(_hang(BOB, neck.y, 620.0, 22.0) - neck.y, -3.0, 2.0) - chin
	hand_a = map * hand_a
	hand_b = map * hand_b
	if held:
		_grip = minf(_grip + maxf(_late_dt, 0.0) * 8.0, 1.0)
		var g := smoothstep(0.0, 1.0, _grip)
		hand_a = Vector2(_late[AX * 2], _late[AY * 2]).lerp(s + Vector2(-1.0, 2.0), g)
		hand_b = Vector2(_late[BX * 2], _late[BY * 2]).lerp(s + Vector2(-5.0, -1.0), g)
		if _grip >= 1.0:
			_late[AX * 2] = hand_a.x
			_late[AY * 2] = hand_a.y
			_late[BX * 2] = hand_b.x
			_late[BY * 2] = hand_b.y
	else:
		_grip = 0.0
		var c := sqrt(quick) * 1.3
		hand_a = Vector2(_hang(AX, hand_a.x, quick, c), _hang(AY, hand_a.y, quick, c))
		hand_b = Vector2(_hang(BX, hand_b.x, quick, c), _hang(BY, hand_b.y, quick, c))
	var b := map * Vector2(-2.0, -21.0)
	_back = Vector2(b.x * face_w(), b.y) * draw_scale + draw_at
	# ---- and there he is
	var behind := not held or hand_b.y < -23.0
	Kit.stroke(self, map * Vector2(-4.5, -4.0), fa)
	Kit.stroke(self, map * Vector2(4.5, -4.0), fb)
	if behind:
		_arm(map * Vector2(-4.0, -20.0), hand_b, 1.0 if held else -1.0)
	Kit.pic(self, A_SMOCK, who, Kit.boil(2), base, act, lean, roll)
	var over := hand_a.y > -34.0               # (an arm that is up goes past his big head, not across his face)
	if not over:
		_arm(map * Vector2(4.5, -19.5), hand_a, 2.5)
	_draw_head(who, neck, Kit.stretch(give * 0.5), turn, first, alone and stun_t <= 0.0 and state != &"trip")
	if not behind:
		_arm(map * Vector2(-1.0, -20.0), hand_b, 1.0)
	if over:
		_arm(map * Vector2(4.5, -19.5), hand_a, 1.0)
	if acting and state == &"whistle" and not Kit.solid:
		_toots()


## A foot on the run: they go round like wheels, along the track.
static func _wheel(a: float, dir: Vector2, s: float) -> Vector2:
	return Vector2(s * 4.0 * (1.0 - absf(dir.x)) + cos(a) * 8.5 * dir.x * Kit.side, -4.0 + sin(a) * 4.5 + cos(a) * 3.0 * dir.y)


## Up and down again between a and b (0 outside).
static func _bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / (b - a), 0.0, 1.0) * PI)


## Part `i` of what comes late: pulled to `to` by a spring (`k` stiff, `c` damped). The world's clock.
func _hang(i: int, to: float, k: float, c: float) -> float:
	var a := i * 2
	if _late_dt < 0.0:
		_late[a] = to
		_late[a + 1] = 0.0
		return to
	var x := _late[a]
	var v := _late[a + 1]
	var n := maxi(1, ceili(_late_dt * maxf(55.0, sqrt(k) * 1.1)))
	var h := _late_dt / float(n)
	for q in n:
		v += ((to - x) * k - v * c) * h
		x += v * h
	_late[a] = x
	_late[a + 1] = v
	return x


func _arm(a: Vector2, b: Vector2, bow: float) -> void:
	Kit.curve(self, a, (a + b) * 0.5 + Vector2(1.5 * bow, 5.0), b, ARM_W)
	Kit.ball(self, b, 4.6)


## The head on its neck, its face, and the cap, which is always a little late.
func _draw_head(who: int, neck: Vector2, act: Vector2, turn: float, first: bool, howl: bool, m: int = Kit.AUTO) -> void:
	Kit.pic(self, A_HEAD, who, Kit.boil(2), neck, act, -Kit.tilt * 0.5, turn)
	var e := EYES[who]
	if howl and not Kit.solid:
		# eyes shut, mouth open as wide as it goes, and it runs down on both sides
		Kit.eyes_on(self, e.x, e.y - 1.0, 11.0, 2.9, Kit.Eye.DOT, Kit.OUCH)
		Kit.dot(self, Kit.on(e.x + 0.5, e.y + 7.5), 4.0 + sin(G.t * 23.0) * 0.6)
		for i in 2:
			var u := fposmod(G.t * 2.3 + float(i) * 0.5, 1.0)
			var s := -1.0 if i == 0 else 1.0
			Kit.ball(self, Kit.on(e.x + s * (9.0 + u * 13.0), e.y - 2.0 - 26.0 * u * (1.0 - u) + 14.0 * u), 3.6 * (1.0 - u * 0.4))
	else:
		Kit.eyes_on(self, e.x, e.y, 9.5, 2.7, Kit.Eye.DOT, m)
	if not first:
		return
	var h := HAT[who]
	var on := Kit.on(h.x, h.y)
	var ax := (Kit.on(h.x + 10.0, h.y) - on).normalized()
	var u := clampf((G.t - _cap_t) / 0.22, 0.0, 1.0)
	var lift := 26.0 * (1.0 - u * u) + clampf(on.y - _hang(CAP, on.y, 330.0, 15.0), 0.0, 9.0)
	Kit.free = true                            # (it has its own way of coming late)
	Kit.prop(self, A_CAP, 0, 0, on + Vector2(ax.y, -ax.x) * lift, ax.rotated(-0.06 + 0.5 * (1.0 - u) - lift * 0.02))
	Kit.free = false


## On the floor, or on whoever lies there already.
func _draw_down(who: int, first: bool) -> void:
	var flat := state == &"flat"
	var under := 0.0
	var on_me := 9.0
	if _line != null:
		for c in _line.cars:
			if c != self and G.t < float(c.get(&"_down_until")) and c.position.distance_squared_to(position) < 500.0:
				if int(c.get(&"_down_i")) < _down_i:
					under += 16.0
				else:
					on_me = minf(on_me, c.st - FALL)
	# the first falls on his nose, the next one on his back, and so on
	var s := 1.0 if flat or _down_i % 2 == 0 else -1.0
	var left := _down_until - G.t
	var u := clampf(st / (0.07 if flat else FALL), 0.0, 1.0)
	var after_ := st - (0.07 if flat else FALL)
	var rise := smoothstep(0.27 + 0.04 * float(_down_i), 0.0, left)
	var rot := s * PI * 0.5 * (lerpf(0.68, 1.0, u) if flat else u * u)
	var lie := Vector2(-20.0 * s, -13.0 - under)
	var base := Vector2(0.0, HEM).lerp(lie, u) + Vector2(0.0, -(under * 0.6 + 20.0) * _bump(u, 0.0, 1.0) * (0.0 if flat else 1.0))
	var thin := 0.0                            # pressed flat on the floor
	var kick := 0.0
	var fists := 0.0
	var nod := 0.0
	if after_ > 0.0:
		var ring := exp(-7.0 * after_)
		thin = (0.2 if flat else 0.42) * ring * sin(after_ * 34.0) + 0.24 * _bump(on_me, 0.0, 0.24)
		base.y -= 7.0 * _bump(after_, 0.03, 0.17)
		rot += s * 0.12 * _bump(after_, 0.03, 0.2)
		kick = 6.0 * exp(-5.0 * after_) * sin(after_ * 27.0)
		if flat:
			# nothing at all ... and then it begins
			fists = smoothstep(0.24, 0.3, after_)
			kick += 6.0 * sin(after_ * 25.0) * fists
			nod = -0.3 * fists + 0.06 * sin(after_ * 25.0) * fists
		else:
			var w := fposmod(st + float(_down_i) * 0.29, 0.7)
			kick += 4.0 * sin(w * 45.0) * _bump(w, 0.0, 0.2)
			thin += 0.05 * sin(st * 6.0 - float(_down_i) * 0.9) * smoothstep(0.1, 0.4, after_)      # (they pant)
			nod = 0.05 * sin(G.t * 5.0 + float(_down_i) * 1.7)
	# up again, over his knees
	rot *= 1.0 - rise
	base = base.lerp(Vector2(0.0, HEM), rise) - Vector2(0.0, 6.0 * _bump(rise, 0.0, 1.0))
	kick *= 1.0 - rise
	thin *= 1.0 - rise
	thin += 0.14 * _bump(rise, 0.0, 0.7)
	var act := Vector2(1.0 - thin, 1.0 + thin * 0.45)
	var q := Transform2D(Vector2(act.x, 0.0).rotated(rot), Vector2(0.0, act.y).rotated(rot), base)
	for i in 2:
		var x := -4.5 + 9.0 * float(i)
		var foot := q * Vector2(x * 1.1 + kick * (1.0 - 2.0 * float(i)), 5.0)
		Kit.stroke(self, q * Vector2(x, -5.0), foot.lerp(Vector2(x * 1.1, 0.0), rise * rise))
	if flat:
		_arm(q * Vector2(-4.0, -20.0), (q * Vector2(-9.0, -46.0)).lerp(Vector2(17.0, -22.0 - 13.0 * maxf(sin(after_ * 25.0), 0.0)), fists).lerp(q * Vector2(-11.0, -12.0), rise), -1.0)
	Kit.pic(self, A_SMOCK, who, Kit.boil(2), base, act, 0.0, rot)
	var turn := clampf(_hang(HEAD, rot + nod * s, 420.0, 30.0), rot - 0.6, rot + 0.6)
	_draw_head(who, q * NECK, act, turn, first, flat and fists > 0.5 and rise < 0.4, Kit.SHUT if not flat else Kit.OUCH)
	if flat:
		_arm(q * Vector2(4.5, -19.5), (q * Vector2(15.0, -44.0)).lerp(Vector2(24.0, -4.0 - 15.0 * maxf(-sin(after_ * 25.0), 0.0)), fists).lerp(q * Vector2(10.0, -12.0), rise), 1.0)
	# (he gets up out of this, not out of what he did before)
	_late[BOB * 2] = (q * NECK).y
	_late[LEAN * 2] = 0.0
	_late[GIVE * 2] = 0.0
	_late[AX * 2] = 10.0
	_late[AY * 2] = -16.0
	_late[BX * 2] = -11.0
	_late[BY * 2] = -16.0
	_grip = 0.0
	_back = Vector2((q * Vector2(-2.0, -21.0)).x * face_w(), (q * Vector2(-2.0, -21.0)).y) * draw_scale + draw_at


## What comes out of the chimney he has not got: a puff for each pull.
func _toots() -> void:
	for at: float in TOOTS:
		var u := (st - at - 0.02) / 0.4
		if u <= 0.0 or u >= 1.0:
			continue
		var r := 14.0 * sqrt(u) * (1.0 - u * u)
		var out := 1.0 - (1.0 - u) * (1.0 - u)
		if r > 1.5:
			Kit.ball(self, Vector2(-7.0 - 17.0 * out, -64.0 - 20.0 * out), r)
			Kit.ball(self, Vector2(-14.0 - 22.0 * out, -58.0 - 13.0 * out), r * 0.7)


func _toot() -> void:
	Sfx.play(&"bomber_beep", 0.35, 1.5)
	after(0.45, _toot_again)


func _toot_again() -> void:
	if state == &"whistle":
		Sfx.play(&"bomber_beep", 0.35, 1.5)


# ---- a run left and taken up again (Enemy.keep) ----

const KEPT: Array[StringName] = [&"_side"]
const KEPT_T: Array[StringName] = [&"_ready_at", &"_down_until"]            # (moments)


func keep() -> Dictionary:
	var d := FightSave.take(self, KEPT, KEPT_T)
	keep_after(d, [&"flat"])
	if _line != null:
		d.merge({"row": _line.id, "at": _line.cars.find(self)})
		if _i == 0 and _line.ready_at > _ready_at:
			d["_ready_at"] = [_line.ready_at - FightSave.now]
	if state == &"heap":
		d["_ready_at"] = [maxf(_ready_at, _down_until) - FightSave.now]
	return d


func take_back(d: Dictionary) -> void:
	FightSave.give(d, self, KEPT, KEPT_T)
	back_after(d)
	if d.has("row"):
		_old = d
		_look_t = 0.5                        # the others of his row stand here too: he waits for them before he looks for a new one
