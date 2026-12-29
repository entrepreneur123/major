class_name FightSave
## The fight in progress, as plain data: what a run that is LEFT in the middle of a round needs to go on
## from that very moment (Director.save_on_leave / resume_run; it is the "fight" entry of Save.run).
## Without it a run comes back at the start of its round and every enemy already beaten stands again.
##
## Kept: every enemy still standing (kind, place, health, what makes it an elite or a champion, whether it
## still waits at its post or is on its way there), what lies on it (stacks, slows, stuns, marks) and whose turn it
## is, which wave is next and when, the round's clocks, the red puddles, the hero's place, shield, cooldowns, buffs
## and counters. What the hero's job and cards have to remember goes with Player.keep, a kind's own with Enemy.keep.
##
## EVERY ATTACK OF THE ENEMY GOES ON WHERE IT WAS, not from its beginning: the warnings on the ground as full as they were, stones
## and potions in the air, rings on their way out, a body in its wind-up, halfway down its lane or getting up again (Enemy.go_on).
## So leaving is no way out of a blow, and coming back no reason to wait for one. What such a thing points at (whose it is, what
## it does when it comes down) is written down by number and by name, never as an object: pack_any / pack_call. A foe whose attack
## could not be kept (an older save, a kind that keeps itself the older way) stands there and asks for its turn before all others.
## For the player: the world eases in over READY seconds, nobody may BEGIN an attack in that time, and nothing hurts him for the first
## SAFE of it. No longer than that: what was about to hit him still does.
##
## NOT kept: his own arrows and half-finished swings. A skill of his that had not struck yet is cast again, and of one that was still in
## the air he gets back the share of the wait that came to nothing (Player.owed). Nor anything that is only seen (Fx).
##
## TIMES are stored as seconds from the moment of leaving, never as moments (take / give): the world's clock
## itself goes on where it was (Save.run "now"), but nothing here depends on it.
##
## Places are stored in authored court coordinates (Cfg.unplace_y), so a run saved on one screen fits
## another. The formation itself is not stored: it is the same for the same stage (Formations.stage), and
## a save whose wave it no longer has is refused — the round then opens from its start.
##
## A real boss (Director.boss_ref) is a foe like the others, marked "boss": it comes back with the health it
## had, from its first stance.
##
##   {"wave", "age" (seconds since it arrived), "squad", "t" (stage_time), "combo", "frenzy", "mid",
##    "hero": {"x", "y", "face", "act" (the skill to cast again), "tgt" (at whom, by number), + pack_hero(): "shield", "cd": [left, total, floor], "cd2": […], "calm",
##             "leech", "self": take(), "mods": [[id, stat, value, left]], "chips": [[id, glyph, left, length, stacks]]},
##    "pools": [take() + "x", "y"], "bite" (seconds until a puddle may bite again), "snags": Snag.pack, "touch" (... until a touch may hurt again),
##    "air": AIR, "warn": [the warnings: take() + "at", "who" (whose, by number), "follow", "then", "on_fire"], "shots": [the enemy's shots:
##              take() + "at", "from", "to", "draw", "hit", "end"], "rings": [take() + "at"], "later": [[seconds, what]] (Enemy.after),
##    "foes": [{"kind", "x", "y", "hp" (0..1), "face", "o": {spawn opts that shape it}, "squad",
##              "px", "py" (its post), "free" (seconds since it left it)  |  "wait" (seconds until it leaves),
##              "how", "delay" (it has not arrived yet), "in" (how far its arrival is), "plate" (강철 plating left),
##              "s" (what lies on it: take() + "stacks", "vuln", "meta"), "asks" (it was in the middle of an attack),
##              "own" (Enemy.keep: what its kind has to remember, and in "on" what it is in the middle of)}]}

const READY := 1.1                      # seconds the world eases in, and nobody may start an attack
const SAFE := 0.05                      # seconds of the WORLD in which nothing hurts him: a third of a second to him, the world has only begun to move
## How the attacks are written down. Another number in a save: they are left out of it, and whoever was at one asks first. RAISE IT when a
## kind's states or the methods its attacks call are renamed: a body in a state nobody knows any more would stand there for good.
const AIR := 1
const WARN: Array[StringName] = [&"shape", &"r", &"hole", &"dir", &"half", &"length", &"width", &"dur", &"t", &"by", &"amount", &"knock", &"heavy",
	&"follow_offset", &"track_until", &"track_mode", &"lead", &"lead_v", &"back", &"boom", &"silent", &"ticked"]
const SHOT: Array[StringName] = [&"vel", &"radius", &"height", &"max_range", &"travelled", &"pierce", &"amount", &"knock", &"style", &"col", &"age",
	&"hit_any", &"_shaved", &"spin", &"lob", &"lob_dur", &"lob_h"]
const RING: Array[String] = ["r", "r_max", "speed", "width", "amount", "knock", "heavy", "done"]
const SHAPE: Array[String] = ["elite", "champ", "title", "hp_mul", "size", "hp", "dmg", "row", "wake", "wake_r"]
const ASKED := 6.0                      # it had its turn when he left: it has waited this long (the most Enemy.bid counts)
const FOE: Array[StringName] = [&"stun_t", &"slow_mul", &"stagger_t", &"push", &"z", &"vz", &"seed_id", &"_flinches",
	&"_launched", &"_kb_throw", &"_kb_skid", &"_kb_hop", &"_grav_k", &"far_t", &"refused"]
const FOE_T: Array[StringName] = [&"slow_until", &"no_token_until", &"last_atk_at", &"grit_until", &"_flinch_at", &"armor_until",
	&"stare_until", &"_feint_next", &"hp_bar_until", &"firm_until"]
const HERO: Array[StringName] = [&"stun_t", &"slow_mul", &"push", &"aim", &"combo_hits", &"combo_step", &"swing_id", &"cast_id",
	&"connected_swing", &"_connected", &"_ls_t", &"_ls_healed", &"_regen_acc"]
const SUMO_FREE := &"sumo_free"         # (씨름꾼 has just thrown him: nobody grabs him again until then)
const HERO_T: Array[StringName] = [&"slow_until", &"armor_until", &"mercy_until", &"invuln_until", &"combo_until", &"combo_reset_at"]

static var now: float = 0.0             # the moment packed times count from (begin)
static var _num: Dictionary = {}        # instance id of a packed foe -> its place in "foes" ...
static var _back: Array[Enemy] = []     # ... and who stands for that place again
static var _tele_num: Dictionary = {}   # the same for the warnings on the ground ...
static var _teles: Array[Telegraph] = []
static var _shot_num: Dictionary = {}   # ... and for the shots in the air
static var _shots: Array[Projectile] = []


# --- plain data -------------------------------------------------------------------------------------------

## Something is about to be packed: its times count from `at`.
static func begin(at: float) -> void:
	now = at
	_num.clear()
	_back.clear()
	_tele_num.clear()
	_teles.clear()
	_shot_num.clear()
	_shots.clear()


## `o`'s variables by name (an object, a dictionary, an array): `as_is` as they are, `clocks` (moments of the world's clock)
## as [seconds from now]. A negative moment stands for "never" and stays what it is.
static func take(o: Variant, as_is: Array, clocks: Array = []) -> Dictionary:
	var d := {}
	for k: Variant in as_is:
		var v: Variant = o[k]
		d[str(k)] = _own(v)
	for k: Variant in clocks:
		var at := float(o[k])
		d[str(k)] = at if at < 0.0 else [at - now]
	return d


## A list or a table is written down as it is NOW, not as the one that goes on changing.
static func _own(v: Variant) -> Variant:
	if v is Array or v is Dictionary:
		return v.duplicate(true)
	return v.duplicate() if typeof(v) > TYPE_ARRAY else v


## ... and back. A name `d` does not have is left as it is (an older save).
static func give(d: Variant, o: Variant, as_is: Array, clocks: Array = []) -> void:
	if not (d is Dictionary):
		return
	for k: Variant in as_is:
		if (d as Dictionary).has(str(k)):
			o[k] = _own(d[str(k)])
	for k: Variant in clocks:
		if (d as Dictionary).has(str(k)):
			var at: Variant = d[str(k)]
			o[k] = G.t + float(at[0]) if at is Array else float(at)


## More of `o`'s variables by name: `places` are points of the court (Vector2, or an array of them), `things` whatever else pack_any knows:
## a warning, a shot, another body, nothing at all, or an array of such.
static func take_more(o: Object, d: Dictionary, places: Array, things: Array = []) -> void:
	for k: StringName in places:
		var v: Variant = o.get(k)
		d[String(k)] = _unplace(v) if v is Vector2 else Array(v).map(_unplace)
	for k: StringName in things:
		d[String(k)] = pack_any(o.get(k))


## ... and back.
static func give_more(d: Dictionary, o: Object, places: Array, things: Array = []) -> void:
	for k: StringName in places:
		if d.has(String(k)):
			var v: Variant = d[String(k)]
			_put(o, k, _place(v) if v is Vector2 else (v as Array).map(_place))
	for k: StringName in things:
		if d.has(String(k)):
			_put(o, k, unpack_any(d[String(k)]))


static func _put(o: Object, k: StringName, v: Variant) -> void:
	if o.get(k) is PackedVector2Array:
		o.set(k, PackedVector2Array(v))
	elif v is Array:
		var list: Array = (o.get(k) as Array).duplicate()      # (it keeps the type of its entries)
		list.assign(v)
		o.set(k, list)
	else:
		o.set(k, v)


static func _unplace(at: Vector2) -> Vector2:
	return Vector2(at.x, Cfg.unplace_y(at.y))


static func _place(at: Vector2) -> Vector2:
	return Vector2(at.x, Cfg.place_y(at.y))


## Anything an attack may hang on, as [what it is, ...]. A Vector2 counts as a place of the court: a direction goes with `kept`.
static func pack_any(v: Variant) -> Array:
	if typeof(v) == TYPE_OBJECT and not is_instance_valid(v):
		return ["is", null]                 # it is gone (or there was nothing)
	if v is Array:
		return ["list", (v as Array).map(pack_any)]
	if v is Vector2:
		return ["place", _unplace(v)]
	if v is Callable:
		return ["call", pack_call(v)]
	if not (v is Object):
		return ["is", v]
	var id := (v as Object).get_instance_id()
	if v is Player:
		return ["hero"]
	if v is Enemy and _num.has(id):
		return ["foe", _num[id]]
	if v is Projectile and _shot_num.has(id):
		return ["shot", _shot_num[id]]
	if v is Telegraph:
		return ["warn", _tele_num[id]] if _tele_num.has(id) else ["over", (v as Telegraph).fired]
	return ["is", null]                     # a dead body, a shot that has landed


static func unpack_any(a: Array) -> Variant:
	match String(a[0]):
		"list":
			return (a[1] as Array).map(unpack_any)
		"place":
			return _place(a[1])
		"call":
			return unpack_call(a[1])
		"hero":
			return G.world.player
		"foe":
			return foe(int(a[1]))
		"warn":
			return _teles[int(a[1])] if int(a[1]) < _teles.size() else _over(false)
		"over":
			return _over(bool(a[1]))
		"shot":
			return _shots[int(a[1])] if int(a[1]) < _shots.size() else null
	return a[1]


## A warning that is not there any more: whoever still looks at it sees that it has gone off, or was taken away.
static func _over(fired: bool) -> Telegraph:
	var t := Telegraph.new()
	t.fired = fired
	t.cancelled = not fired
	t.t = t.dur
	return t


## What a warning or a shot calls: whose method, by name, with what is bound to it ([] = nothing). `whose` is a foe, or the file of a
## method that belongs to nobody (static). A lambda has no name and cannot be written down.
const KINDS := "res://src/enemies/"     # (a save is a file like any other: nothing but the kinds' own scripts is ever loaded for it)

static func pack_call(c: Callable) -> Array:
	if not c.is_valid():
		return []
	var o := c.get_object()
	var whose: Variant = null
	if o is Enemy:
		whose = _num.get(o.get_instance_id())
	elif o is Script:
		whose = (o as Script).resource_path if (o as Script).resource_path.begins_with(KINDS) else null
	if String(c.get_method()).begins_with("<") or (whose == null and not (o is Enemy)):
		push_error("FightSave: an attack calls something that cannot be kept (%s)" % c)
		return []
	return [whose, String(c.get_method()), c.get_bound_arguments().map(pack_any)] if whose != null else []


static func unpack_call(a: Array) -> Callable:
	if a.size() < 3:
		return Callable()
	var o: Object = null
	if not (a[0] is String):
		o = foe(int(a[0]))
	elif String(a[0]).begins_with(KINDS) and not String(a[0]).contains(".."):
		o = load(String(a[0]))
	if o == null or not o.has_method(String(a[1])):
		return Callable()
	var c := Callable(o, StringName(String(a[1])))
	var bound: Array = (a[2] as Array).map(unpack_any)
	return c if bound.is_empty() else c.bindv(bound)


## The place of a foe in the list being packed (-1 = it is not in it), for a card that remembers one ...
static func foe_num(instance_id: int) -> int:
	return int(_num.get(instance_id, -1))


## ... and the foe that stands for it after the run is taken up again (null = none).
static func foe(n: int) -> Enemy:
	return _back[n] if n >= 0 and n < _back.size() and is_instance_valid(_back[n]) else null


## The same for a list a card keeps by enemy (instance id -> what it remembers) ...
static func nums(by_id: Dictionary) -> Dictionary:
	var out := {}
	for id: int in by_id:
		if _num.has(id):
			out[_num[id]] = by_id[id]
	return out


## ... and back.
static func ids(by_num: Dictionary) -> Dictionary:
	var out := {}
	for n: int in by_num:
		var e := foe(n)
		if e != null:
			out[e.get_instance_id()] = by_num[n]
	return out


# --- the fight --------------------------------------------------------------------------------------------


## {} = there is no fight worth keeping (the round has not begun, or is won): resume at the round's start.
static func pack(dir: Director) -> Dictionary:
	if dir.phase != Director.Phase.FIGHT or dir.form.is_empty() or (dir.wave < 1 and not dir._real_boss):
		return {}
	var w := dir.world
	var p := w.player
	begin(G.t)
	for e in w.enemies:                          # (all of them get their number first: an attack may hang on another body)
		if not e.dead and e.hp > 0.0:
			_num[e.get_instance_id()] = _num.size()
	var air := _pack_air(w)
	var foes: Array = []
	for e in w.enemies:
		if _num.has(e.get_instance_id()):
			var d := _pack_foe(e)
			if e == dir.boss_ref:
				d["boss"] = true
			foes.append(d)
	for e in w.enemies:
		if e.dead and e.affix == &"split":
			for at in World.split_places(e):     # it is falling apart right now
				foes.append({"kind": String(Land.LIST[Land.cur - 1].first), "x": at.x, "y": Cfg.unplace_y(at.y), "hp": 1.0, "face": 1, "o": {"instant": true}})
	var pools: Array = []
	for pool in w.pools:
		var q := take(pool, ["r", "amount", "seed"], ["from", "until"])
		q["x"] = pool.pos.x
		q["y"] = Cfg.unplace_y(pool.pos.y)
		pools.append(q)
	var hero := pack_hero(p, _unstruck(p))
	hero.merge({"x": p.position.x, "y": Cfg.unplace_y(p.position.y), "face": p.facing, "act": _unstruck(p),
		"tgt": foe_num(p.aim_target.get_instance_id()) if is_instance_valid(p.aim_target) else -1})
	var out := {
		"wave": dir.wave, "age": G.t - dir._wave_at, "squad": dir._squad, "t": dir.stage_time, "combo": dir._round_combo,
		"frenzy": w.frenzy, "mid": dir._midline_armed, "foes": foes, "hero": hero,
		"pools": pools, "bite": w._pool_next - now, "snags": Snag.pack(w), "touch": w._thorn_next - now,
	}
	out.merge(air)
	return out


## What is under way on the ground and in the air against the hero. The warnings and the shots get their numbers first, then are written
## down: they may hang on each other.
static func _pack_air(w: World) -> Dictionary:
	var warns: Array[Telegraph] = []
	for t in w.telegraphs:
		if not t.fired and not t.cancelled:
			_tele_num[t.get_instance_id()] = warns.size()
			warns.append(t)
	var flying: Array[Projectile] = []
	for s in w.projectiles:
		if s.team == 1 and not s.dead and s.get_script() == Projectile:      # (a shot of its own kind is kept by whoever threw it)
			_shot_num[s.get_instance_id()] = flying.size()
			flying.append(s)
	var warn: Array = []
	for t in warns:
		var d := take(t, WARN, [&"hero_in"])
		d.merge({"at": _unplace(t.pos), "who": pack_any(t.owner), "his": is_instance_valid(t.owner) and t in t.owner.telegraphs, "follow": pack_any(t.follow), "then": pack_call(t.then), "on_fire": pack_call(t.on_fire)})
		if is_instance_valid(t.owner):
			d["of"] = t.owner.dmg              # (what its blows were worth then: see _unpack_air)
		warn.append(d)
	var shots: Array = []
	for s in flying:
		var d := take(s, SHOT)
		d.merge({"at": _unplace(s.position), "from": _unplace(s.lob_from), "to": _unplace(s.lob_to),
			"draw": pack_call(s.draw_fn), "hit": pack_call(s.on_hit), "end": pack_call(s.on_end)})
		shots.append(d)
	var rings: Array = []
	for ring in w.rings:
		var d := take(ring, RING)
		d["at"] = _unplace(ring.pos)
		rings.append(d)
	var later: Array = []
	for job in w._timers:
		var fn: Callable = job.fn
		if fn.is_valid() and fn.get_object() is Enemy and _num.has(fn.get_object().get_instance_id()):
			later.append([float(job.at) - now, pack_call(fn)])
	return {"air": AIR, "warn": warn, "shots": shots, "rings": rings, "later": later}


## ... and there again, once every foe stands (and before any of them takes back what it was at).
static func _unpack_air(w: World, f: Dictionary) -> void:
	_teles.clear()
	_shots.clear()
	for d: Dictionary in f.get("warn", []):
		var t := Telegraph.new()
		give(d, t, WARN, [&"hero_in"])
		t.pos = _place(d.at)
		t.owner = unpack_any(d.who)
		t.follow = unpack_any(d.follow)
		t.then = unpack_call(d.then)
		t.on_fire = unpack_call(d.on_fire)
		if t.owner != null and d.his:
			t.owner.telegraphs.append(t)
			# one that had been weakened (medic, hacker, tamer) is as strong as ever until his job weakens it anew, and with it what it is
			# winding up: not twice
			if float(d.get("of", 0.0)) > 0.0:
				t.amount *= t.owner.dmg / float(d.of)
		w.telegraphs.append(t)               # (not World.add_telegraph: its first tick has been heard)
		_teles.append(t)
	for d: Dictionary in f.get("shots", []):
		var spec := {"team": 1, "pos": _place(d.at), "draw_fn": unpack_call(d.draw), "on_hit": unpack_call(d.hit), "on_end": unpack_call(d.end)}
		var s := w.shoot(spec)
		give(d, s, SHOT)
		s.lob_from = _place(d.from)
		s.lob_to = _place(d.to)
		_shots.append(s)
	for d: Dictionary in f.get("rings", []):
		var ring := w.hazard_ring(_place(d.at), float(d.speed), float(d.r_max), float(d.amount))
		give(d, ring, RING)
	for a: Array in f.get("later", []):
		w.defer(float(a[0]), unpack_call(a[1]))


## What the hero has on him, in a fight or between two (a card screen, the face-off, the clear beat): his job's and his cards'
## own things are in Player.pack_keeps. `again`: the skill that is cast again (its wait goes on; any other is worth what it did).
static func pack_hero(p: Player, again: StringName = &"") -> Dictionary:
	var me := take(p, HERO, HERO_T)
	if p.acting() and p.act.get("kind", &"") == &"basic" and p.act_frac() < p._hit_f and p.job != null and p.job.combo_len > 0:
		me["combo_step"] = posmod(p.combo_step - 1, p.job.combo_len)     # this swing never came down: it is still the next one
	if float(p.vars.get(SUMO_FREE, now)) > now:
		me["sumo_free"] = float(p.vars[SUMO_FREE]) - now
	var mods: Array = []
	for m in p.stats.mods:
		if m.kind == "buff" and float(m.until) > now:
			mods.append([String(m.id), String(m.stat), float(m.value), float(m.until) - now])
	var chips: Array = []
	for b in p.buffs:
		if float(b.until) > now:
			chips.append([String(b.id), String(b.glyph), float(b.until) - now, float(b.dur), int(b.stacks)])
	return {
		"shield": p.shield, "cd": _pack_cd(p.cd_skill, 0.0 if again == &"skill" else p.owed(&"skill")),
		"cd2": _pack_cd(p.cd_sub, 0.0 if again == &"sub" else p.owed(&"sub")),
		"calm": Prisms.barrier_calm(p), "leech": p.leeched(), "self": me, "mods": mods, "chips": chips,
	}


## The skill he is in the middle of and that has not struck yet: &"skill", &"sub" or &"".
static func _unstruck(p: Player) -> StringName:
	var kind: StringName = p.act.get("kind", &"")
	var strikes: Array = p.act.get("strikes", [p._hit_f])
	if (kind != &"skill" and kind != &"sub") or p.act.has("share") or strikes.is_empty() or p.act_frac() >= float(strikes[0]):
		return &""
	return kind


static func _pack_foe(e: Enemy) -> Dictionary:
	var shape := {}
	for k in SHAPE:
		if e.born.has(k):
			shape[k] = e.born[k]
	var d := {
		"kind": String(e.kind), "x": e.position.x, "y": Cfg.unplace_y(e.position.y), "hp": clampf(e.hp / maxf(e.max_hp, 0.01), 0.0, 1.0),
		"face": e.facing, "o": shape, "squad": e.squad,
	}
	if e.plating > 0:
		d["plate"] = e.plating
	var own := e.keep()
	if not own.is_empty():
		d["own"] = own
	d["s"] = _pack_state(e)
	if e.mid_attack():
		d["asks"] = true
	if e.has_post:
		d["px"] = e.post.x
		d["py"] = Cfg.unplace_y(e.post.y)
		if e.posted:
			d["wait"] = maxf(0.0, e.release_at - G.t)
			if e.arrival != &"" or e.state == &"spawn":
				d["how"] = e.born.get("arrive", &"stand")
				d["delay"] = maxf(0.0, e.spawn_delay)
				if e._arrived:
					d["in"] = [e.st, e._drop_t, e.targetable]
		else:
			d["free"] = maxf(0.0, G.t - e._leash_t0)
	return d


## What the hero and his cards have laid on it, and where it stands in the queue for a turn. A mark that is a float is the moment it
## wears off (or was made). The hacker's "weak" is worked out anew from the virus every tick, and it changes the foe's blows: not kept.
static func _pack_state(e: Enemy) -> Dictionary:
	var s := take(e, FOE, FOE_T)
	var stacks := {}
	for id: StringName in e._stacks:
		if e.stack_n(id) > 0:
			stacks[String(id)] = take(e._stacks[id], ["n", "max"], ["until"])
	var vuln := {}
	for id: StringName in e._vuln:
		if float(e._vuln[id].until) > now:
			vuln[String(id)] = take(e._vuln[id], ["add"], ["until"])
	var meta := {}
	for id in e.get_meta_list():
		var v: Variant = e.get_meta(id)
		if id != &"hacker_weak" and (v is float or v is int or v is bool):
			meta[String(id)] = [v - now] if v is float else v
		elif v is StringName:
			meta[String(id)] = String(v)               # whose it is (Tally)
	s["stacks"] = stacks
	s["vuln"] = vuln
	s["meta"] = meta
	return s


static func _unpack_state(e: Enemy, s: Dictionary) -> void:
	give(s, e, FOE, FOE_T)
	for id: String in s.get("stacks", {}):
		var k := {"n": 0, "until": 0.0, "max": 1}
		give(s.stacks[id], k, ["n", "max"], ["until"])
		e._stacks[StringName(id)] = k
	for id: String in s.get("vuln", {}):
		var k := {"add": 0.0, "until": 0.0}
		give(s.vuln[id], k, ["add"], ["until"])
		e._vuln[StringName(id)] = k
	for id: String in s.get("meta", {}):
		var v: Variant = s.meta[id]
		e.set_meta(StringName(id), G.t + float(v[0]) if v is Array else StringName(v) if v is String else v)


## `owed`: the share of the running wait he gets back (Player.owed).
static func _pack_cd(cd: Cooldown, owed: float = 0.0) -> Array:
	var back := cd.total * clampf(owed, 0.0, 1.0)
	return [maxf(0.0, cd.ready_at - now - back), cd.total, maxf(0.0, cd.min_ready_at - now - back)]


## Put the fight back on the floor. The Director has opened the stage (stage, world.set_stage) and the
## hero is rebuilt. False (and nothing on the floor) when the data does not fit this stage any more.
static func unpack(dir: Director, f: Dictionary) -> bool:
	var w := dir.world
	var p := w.player
	var form := dir._load_form()
	var real := dir.is_boss_stage and EnemyDB.exists(EnemyDB.boss_for(dir.stage))
	var waves := 1 if real else (form.get("waves", []) as Array).size()
	var wave := int(f.get("wave", 0))
	if wave < (0 if real else 1) or wave > waves or not (f.get("foes") is Array) or not (f.get("hero") is Dictionary):
		return false
	var bosses := 0
	for raw: Variant in f.foes:
		if not (raw is Dictionary) or not EnemyDB.exists(StringName(String((raw as Dictionary).get("kind", "")))):
			return false
		bosses += 1 if (raw as Dictionary).has("boss") else 0
	if bosses != (1 if real else 0):
		return false
	dir.form = form
	EnemyDB.read_all(form)
	dir.waves = waves
	dir.wave = wave
	dir.phase = Director.Phase.FIGHT
	dir._phase_t = 0.0
	dir._real_boss = real
	dir.boss_ref = null
	dir.champ_ref = null
	dir._fin_stage = -1
	dir._wave_at = G.t - float(f.get("age", 0.0))
	dir._squad = int(f.get("squad", wave))
	# (a round left before there was a limit, 0.9 and older: it knows no puddles either. Its two minutes begin here)
	dir.stage_time = maxf(0.0, float(f.get("t", 0.0))) if f.has("pools") else 0.0
	dir._save_t = dir.stage_time + Director.AUTOSAVE
	dir._round_combo = int(f.get("combo", 0))
	dir._midline_armed = bool(f.get("mid", false))
	w.frenzy = bool(f.get("frenzy", false))
	var hero: Dictionary = f.hero
	p.position = Mx.clamp_to_rect(Vector2(float(hero.get("x", 0.0)), Cfg.place_y(float(hero.get("y", 0.0)))), Cfg.ARENA, Cfg.ARENA_PAD)
	p.facing = 1 if int(hero.get("face", 1)) >= 0 else -1
	w.snap_camera()
	if f.get("pools") is Array:
		for q: Dictionary in f.pools:
			var pool := w.hazard_pool(Vector2(float(q.x), Cfg.place_y(float(q.y))), 0.0, 0.0, 0.0)
			give(q, pool, ["r", "amount", "seed"], ["from", "until"])
	Snag.unpack(w, f.get("snags"))          # (before the foes: whoever has put one up looks for it)
	begin(G.t)
	for d: Dictionary in f.foes:
		_back.append(_unpack_foe(dir, d))
	var goes_on := int(f.get("air", 0)) == AIR
	if goes_on:
		_unpack_air(w, f)
	for i in _back.size():
		if _back[i] != null:
			_unpack_own(_back[i], f.foes[i], goes_on)
	w._pool_next = G.t + float(f.get("bite", 0.0))
	w._thorn_next = G.t + float(f.get("touch", 0.0))
	# what opens with a round (a prism's shield, a build's stacks) opens here too, also what comes a tick later; the shield, the
	# cooldowns and the rest of what he really had are laid over it
	p.emit1(&"stage_start", dir.stage)
	w._run_timers()
	unpack_hero(p, hero)
	p.set_invuln(SAFE)
	p.input_locked = false
	return true


## Over whatever building the hero again (and opening a round) has given him.
static func unpack_hero(p: Player, hero: Dictionary) -> void:
	p.shield = maxf(0.0, float(hero.get("shield", 0.0)))
	_unpack_cd(p.cd_skill, hero.get("cd", []))
	_unpack_cd(p.cd_sub, hero.get("cd2", []))
	Prisms.set_barrier_calm(p, float(hero.get("calm", 0.0)))
	p.set_leeched(float(hero.get("leech", 0.0)))
	give(hero.get("self"), p, HERO, HERO_T)
	var free := float((hero.get("self", {}) as Dictionary).get("sumo_free", 0.0))
	if free > 0.0:
		p.vars[SUMO_FREE] = G.t + free
	if hero.get("mods") is Array:
		p.stats.end_timed()
		for m: Array in hero.mods:
			p.stats.add(StringName(String(m[0])), StringName(String(m[1])), float(m[2]), "buff", G.t + float(m[3]))
	if hero.get("chips") is Array:
		p.buffs.clear()
		for b: Array in hero.chips:
			p.set_buff(StringName(String(b[0])), String(b[1]), float(b[2]), int(b[4]))
			p.buffs[-1].dur = float(b[3])


## The skill he had begun when he left, and that had not struck: he casts it now. It is the same cast (its wait is running, and what
## a cast sets off has been set off).
static func cast_again(p: Player, f: Dictionary) -> void:
	var hero: Dictionary = f.get("hero", {})
	var a: Dictionary = {}
	var cd := p.cd_skill
	match StringName(String(hero.get("act", ""))):
		&"skill":
			a = p.job.skill(p)
		&"sub":
			cd = p.cd_sub
			if p.sub_skill.has("cast"):
				a = (p.sub_skill.cast as Callable).call(p)
		_:
			return
	if a.is_empty():
		cd.reset()                       # it finds nothing to do now: the wait is not his to pay
	else:
		var own: Variant = a.get("aim")
		if hero.has("tgt"):              # (it goes where he was aiming it, not at whoever is nearest by now)
			a["aim"] = "keep"
			p.aim_target = foe(int(hero.tgt))
			p.face_dir(p.aim)
		p.start_action(a)
		# (a job has one such table for all its casts: the next one looks for its aim again)
		if own == null:
			a.erase("aim")
		else:
			a["aim"] = own


static func _unpack_foe(dir: Director, d: Dictionary) -> Enemy:
	var w := dir.world
	var opts: Dictionary = (d.get("o", {}) as Dictionary).duplicate()
	var waits := d.has("wait")
	var coming := d.has("how")              # it was still on its way in: it comes in again
	var at := Vector2(float(d.get("x", 0.0)), Cfg.place_y(float(d.get("y", 0.0))))
	var post := Vector2(float(d.get("px", d.get("x", 0.0))), Cfg.place_y(float(d.get("py", d.get("y", 0.0)))))
	if waits:
		opts["post"] = true
		opts["arrive"] = d.get("how", &"stand")
		opts["delay"] = float(d.get("delay", 0.0))
		opts["release_in"] = float(d.wait)
		opts["squad"] = int(d.get("squad", 0))
	var e := w.spawn_enemy(StringName(String(d.kind)), post if waits else at, opts)
	if e == null:
		return null
	e.hp = maxf(0.01, e.max_hp * clampf(float(d.get("hp", 1.0)), 0.0, 1.0))
	e._post_hp = e.hp
	e.plating = int(d.get("plate", 0))
	if d.has("free"):
		e.has_post = true
		e.post = post
		e.squad = int(d.get("squad", 0))
		e.leash = EnemyDB.leash(e.kind)
		e._leash_t0 = G.t - float(d.free)
	if not coming:
		# it stood there already: no arrival, no puddle, no pop
		e.facing = 1 if int(d.get("face", 1)) >= 0 else -1
		e._arrived = true
		e.targetable = true
		e.position = at                     # (others may have shouldered it off its post)
		e.set_state(&"idle")
	elif d.get("in") is Array:
		# it was already coming in: it goes on from there
		var a: Array = d["in"]
		e._arrived = true
		e.position = at
		e.targetable = bool(a[2])
		if e.arrival != &"":
			e.set_state(&"idle")
			e._drop_t = float(a[1])
			if e.arrival == &"drop":
				e._drop_h = e.post.y - Cfg.VIEW.position.y + Enemy.DROP_ABOVE
				e.z = e._drop_h
		e.st = float(a[0])
	if d.get("s") is Dictionary:
		_unpack_state(e, d.s)
	e.no_token_until = maxf(e.no_token_until, G.t + READY)
	if e.is_champ:
		dir.champ_ref = e
	if d.has("boss"):
		dir.boss_ref = e
		e.title = Director._boss_name(e.kind, EnemyDB.boss_cycle(dir.stage))
	return e


## What its kind had to remember, and the attack it was at (`goes_on`: the warnings and the shots are there again).
static func _unpack_own(e: Enemy, d: Dictionary, goes_on: bool) -> void:
	var own: Dictionary = (d.get("own", {}) as Dictionary).duplicate()
	if not goes_on:
		own.erase("on")
	if not own.is_empty():
		e.take_back(own)
	if d.has("asks") and not own.has("on"):
		e.last_atk_at = G.t - ASKED


static func _unpack_cd(cd: Cooldown, a: Array) -> void:
	if a.size() < 3:
		return
	cd.total = maxf(0.01, float(a[1]))
	cd.ready_at = G.t + maxf(0.0, float(a[0]))
	cd.min_ready_at = G.t + maxf(0.0, float(a[2]))
