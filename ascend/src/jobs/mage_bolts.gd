extends Node2D
## 마법사 — everything of his that FLIES: the bolts on their way to a body. One node for the whole
## job, added with world.add_extra() (the world ticks it and frees it on clear_all(); the job
## re-creates it when it is gone). Records are pooled in packed arrays: nothing is allocated while a
## fight runs, in tick() or in _draw(). Load with preload — no class_name.
##
##   shoot(from, lift, dir, kind, sid, target, speed, reach, r, turn)   launch one bolt
##   on_hit    func(kind: int, e: Enemy, at: Vector2, dir: Vector2, sid: int) -> bool
##             the bolt touched `e` (`at` = the bolt's ground point). true = it is spent; false = it
##             flies on through that body (and never touches it again)
##   on_end    func(kind: int, at: Vector2, dir: Vector2)     it ran out of reach without a body
##   draw_fn   func(ci: CanvasItem, kind: int, at: Vector2, dir: Vector2, age: float, id: int)
##             draw one bolt (`at` is already lifted to its flying height)
##   hit_k     while on_hit runs: the share of its throw's damage this bolt carries (shoot()'s `share`)
##   who       the card a bolt is due to (shoot()'s last): what it hits while it lands is booked there (Tally.scope)
##   hop_r     > 0: a bolt that brings its body down flies on at the nearest one within that many px
##             (on_hop(at, dir) says so), however often; one that was not meant to be spent does it too
##   marks_fn  func(ci: CanvasItem)                           drawn first, every frame: whatever the
##             job keeps ON enemies (a form's flames, frost ...). The node sits above the figures.
##
## A bolt lives on the ground plane like every body (hit tests are circles there); `lift` is only how
## high it is drawn: it leaves at the staff's head and sinks to chest height on the way.

const CAP := 28
const CHEST := 30.0                  # px above the ground a bolt settles at
const SKIPS := 6                     # bodies a bolt remembers having gone through

var dead: bool = false
var on_hit: Callable = Callable()
var on_end: Callable = Callable()
var draw_fn: Callable = Callable()
var marks_fn: Callable = Callable()
var hit_k: float = 1.0
var hop_r: float = 0.0
var on_hop: Callable = Callable()
var marks_on: bool = false           # the job has something on enemies: redraw every tick
var _marked: bool = false            # ... and it was so at the last tick: one more drawing wipes it off

var _n: int = 0
var _serial: int = 0
var _live := PackedByteArray()
var _pos := PackedVector2Array()
var _dir := PackedVector2Array()
var _left := PackedFloat32Array()    # px of travel left
var _speed := PackedFloat32Array()
var _lift := PackedFloat32Array()
var _age := PackedFloat32Array()
var _r := PackedFloat32Array()
var _turn := PackedFloat32Array()    # rad/s it may turn toward its target
var _share := PackedFloat32Array()   # of its throw's damage
var _kind := PackedInt32Array()
var _sid := PackedInt32Array()
var _id := PackedInt32Array()
var _who: Array[StringName] = []
var _tgt := PackedInt64Array()       # instance id of the enemy it was thrown at (0 = none)
var _skip := PackedInt64Array()      # ... of the bodies it has already gone through (SKIPS a bolt)
var _skips := PackedInt32Array()     # how many of them


func _init() -> void:
	_live.resize(CAP)
	_pos.resize(CAP)
	_dir.resize(CAP)
	_left.resize(CAP)
	_speed.resize(CAP)
	_lift.resize(CAP)
	_age.resize(CAP)
	_r.resize(CAP)
	_turn.resize(CAP)
	_share.resize(CAP)
	_who.resize(CAP)
	_kind.resize(CAP)
	_sid.resize(CAP)
	_id.resize(CAP)
	_tgt.resize(CAP)
	_skip.resize(CAP * SKIPS)
	_skips.resize(CAP)
	z_index = 4                      # over the figures, under the effect kit's top layer


func count() -> int:
	return _n


## Launch a bolt from the ground point `from`, drawn `lift` px above it. False when the pool is full.
func shoot(from: Vector2, lift: float, dir: Vector2, kind: int, sid: int, target: Enemy, speed: float, reach: float,
		r: float, turn: float, share: float = 1.0, who: StringName = &"") -> bool:
	for i in CAP:
		if _live[i] != 0:
			continue
		_live[i] = 1
		_pos[i] = from
		_dir[i] = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
		_left[i] = reach
		_speed[i] = speed
		_lift[i] = lift
		_age[i] = 0.0
		_r[i] = r
		_turn[i] = turn
		_share[i] = share
		_who[i] = who
		_kind[i] = kind
		_sid[i] = sid
		_serial += 1
		_id[i] = _serial
		_tgt[i] = target.get_instance_id() if target != null else 0
		_skips[i] = 0
		_n += 1
		return true
	return false


func clear() -> void:
	_live.fill(0)
	_n = 0
	queue_redraw()


func tick(dt: float) -> void:
	if _n > 0 or marks_on or _marked:
		queue_redraw()
	_marked = marks_on
	if _n <= 0:
		return
	var enemies := G.world.enemies
	var view := Cfg.VIEW
	for i in CAP:
		if _live[i] == 0:
			continue
		var pos := _pos[i]
		var dir := _dir[i]
		var tid := _tgt[i]
		if tid != 0:
			# it bends toward the body it was thrown at for as long as that body is there
			var te: Enemy = instance_from_id(tid) as Enemy if is_instance_id_valid(tid) else null
			if te != null and not te.dead and te.targetable:
				var want := te.position - pos
				if want.length_squared() > 1.0:
					# (the longer it is out, the sharper: a bolt that leaves sideways must not circle a body next to it)
					var lim := _turn[i] * (1.0 + 4.0 * _age[i]) * dt if _turn[i] >= 9.0 else _turn[i] * dt
					dir = dir.rotated(clampf(dir.angle_to(want), -lim, lim))
			else:
				_tgt[i] = 0
		var step := _speed[i] * dt
		pos += dir * step
		_left[i] -= step
		_age[i] += dt
		_lift[i] += (CHEST - _lift[i]) * minf(1.0, dt * 8.0)
		_pos[i] = pos
		_dir[i] = dir
		# the nearest body it touches
		var hit: Enemy = null
		var best := INF
		var rr := _r[i]
		var nskip := mini(_skips[i], SKIPS)
		for e in enemies:
			if e.dead or not e.targetable:
				continue
			var lim2 := e.radius + rr
			var d := e.position.distance_squared_to(pos)
			if d > lim2 * lim2 or d >= best:
				continue
			if nskip > 0:
				var eid := e.get_instance_id()
				var seen := false
				for k in nskip:
					if _skip[i * SKIPS + k] == eid:
						seen = true
						break
				if seen:
					continue
			best = d
			hit = e
		if hit != null:
			var spent := true
			if on_hit.is_valid():
				hit_k = _share[i]
				Tally.scope = _who[i]
				spent = bool(on_hit.call(_kind[i], hit, pos, dir, _sid[i]))
				Tally.scope = &""
				hit_k = 1.0
			if hop_r > 0.0 and hit.dead and _hop(i, hit):
				continue
			if spent:
				_live[i] = 0
				_n -= 1
			else:
				_skip[i * SKIPS + (_skips[i] % SKIPS)] = hit.get_instance_id()
				_skips[i] += 1
				_tgt[i] = 0
			continue
		if _left[i] <= 0.0 or pos.x < view.position.x - 40.0 or pos.x > view.end.x + 40.0 or pos.y < view.position.y - 40.0 or pos.y > view.end.y + 40.0:
			if on_end.is_valid() and _left[i] <= 0.0:
				on_end.call(_kind[i], pos, dir)
			_live[i] = 0
			_n -= 1


## Bolt `i` has just brought `down` down: turn it at the nearest body within hop_r that it has not gone
## through yet. False = there is none.
func _hop(i: int, down: Enemy) -> bool:
	_skip[i * SKIPS + (_skips[i] % SKIPS)] = down.get_instance_id()
	_skips[i] += 1
	var pos := _pos[i]
	var best: Enemy = null
	var bd := INF
	for e in G.world.enemies:
		if e.dead or not e.targetable:
			continue
		var lim := hop_r + e.radius
		var d := e.position.distance_squared_to(pos)
		if d > lim * lim or d >= bd:
			continue
		var eid := e.get_instance_id()
		var seen := false
		for k in mini(_skips[i], SKIPS):
			if _skip[i * SKIPS + k] == eid:
				seen = true
				break
		if seen:
			continue
		bd = d
		best = e
	if best == null:
		return false
	_dir[i] = (best.position - pos).normalized() if bd > 1.0 else _dir[i]
	_tgt[i] = best.get_instance_id()
	_left[i] = hop_r + 120.0
	_turn[i] = maxf(_turn[i], 9.0)
	_age[i] = 0.0
	_who[i] = &"trait:mage:hop"
	if on_hop.is_valid():
		on_hop.call(pos + Vector2(0.0, -_lift[i]), _dir[i])
	return true


func _draw() -> void:
	if marks_fn.is_valid():
		marks_fn.call(self)
	if _n <= 0 or not draw_fn.is_valid():
		return
	for i in CAP:
		if _live[i] != 0:
			draw_fn.call(self, _kind[i], _pos[i] + Vector2(0.0, -_lift[i]), _dir[i], _age[i], _id[i])
