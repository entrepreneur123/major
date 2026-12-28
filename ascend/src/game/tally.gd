class_name Tally
## WHO DID THE DAMAGE. Every point of health an enemy loses is booked here once, under what brought it: the basic
## attack, the skill, the job's own trait, a card. The sum of a round is the health its enemies lost, never more
## (what goes beyond an enemy's last health point is not damage).
##
## A row is the key StatSheet gives the same thing ("trait:<job>:<id>", "legacy:<job>:<id>", "prism:<id>",
## "stat:<sid>", "awaken"), and four of its own: BASIC, SKILL, OWN (the job's trait), BOMBER.
##
## Two questions per hit:
##   whose blow is it?      _origin(): its src and tag say it. Where they cannot, `Hit.by` does; whoever makes the
##                          hit sets it, or has `scope` set while somebody else makes it.
##   who made it harder?    Everything after `atk x mult + flat` is a product, so what the cards f1 .. fn added is
##                          real x (1 - 1 / (f1 x .. x fn)), and card i has ln f_i / sum(ln f) of that. No order
##                          matters and it always adds up. A rule that works in pre_hit says so with more(), one
##                          that is in the hit from the start with made(); the stats are read here.
## What a card adds by more swings, more reach or a shorter wait is in no number of this file, and must not be.

const BASIC := &"basic"
const SKILL := &"skill"
const OWN := &"own"
const AWAKEN := &"awaken"
const BOMBER := &"bomber"

## The tags whose src does not say whose they are. Anything else: basic = the basic attack, skill = the skill,
## the rest = the job's own trait; a tag of ANOTHER job is the legacy; prism_ / toy_ / perk_ are cards.
const TAGS := {
	&"fisher_fish": OWN, &"medic_poison": BASIC, &"batter_crash": SKILL,
	&"knight_wave": AWAKEN, &"knight_shock": AWAKEN, &"boxer_shock": AWAKEN, &"axe_2b": AWAKEN, &"carp_wake": AWAKEN,
	&"chain_sweep_b": AWAKEN, &"chain_back_b": AWAKEN, &"chain_whirl_b": AWAKEN, &"chain_slam_b": AWAKEN, &"chain_storm_b": AWAKEN,
	&"cook_toss_mid": AWAKEN, &"fireman_ring": AWAKEN, &"hacker_side": AWAKEN, &"hacker_burst": AWAKEN, &"medic_splash": AWAKEN,
	&"pirate_s3_wave": AWAKEN, &"pirate_shell": AWAKEN, &"mage_burn": AWAKEN, &"mage_fire_burst": AWAKEN, &"mage_shatter": AWAKEN,
	&"mage_bolt_jump": AWAKEN,
	&"mage_push": &"trait:mage:push", &"axe_ring": &"trait:axe:ring", &"carp_big": &"trait:carp:big", &"carp_burst": &"trait:carp:burst",
	&"chain_haul": &"trait:chain:haul", &"hacker_bounce": &"trait:hacker:bounce", &"ninja_left": &"trait:ninja:left",
	&"ninja_star": &"trait:ninja:star", &"pirate_keg2": &"trait:pirate:twin_keg", &"tamer_guard": &"trait:tamer:guard",
	&"prism_thunder_fork": &"prism:thunder", &"prism_loop_line": &"prism:loop", &"prism_piano_key": &"prism:piano", &"prism_rope_end": &"prism:rope",
}
## The modifiers of the stats and the marks on an enemy that are not called after their card.
const MODS := {
	&"perk_star": &"stat:star", &"perk_gift": &"stat:giftbox", &"archer_steady": &"trait:archer:calm",
	&"mage_ice": AWAKEN, &"fisher_hook": &"trait:fisher:sharp", &"fisher_net": &"trait:fisher:inside",
}
const MOST := 40                     # boosters on one hit

static var stage: int = 0            # the round `now` belongs to
static var now: Dictionary = {}      # key -> damage of the round that is fought (or was, until the next begins)
static var last: Dictionary = {}     # ... of the round before it
static var last_stage: int = 0
static var past: Dictionary = {}     # ... of every finished round together
static var scope: StringName = &""   # hits made while this is set are this card's (Hit.make)

static var _k: Array[StringName] = []
static var _l := PackedFloat32Array()     # ln of the factor
static var _n: int = 0
static var _of: Hit = null           # the hit the rows above were noted for
static var _crit_by: StringName = &""
static var _seen: Dictionary = {}    # src -> {tag -> key}
static var _parts: Dictionary = {}   # stat -> Part
static var _ids: Dictionary = {}     # what _mod_key found


## What the modifiers of one stat are worth, kept until the stats change.
class Part:
	var of: Stats = null
	var rev: int = -1
	var keys: Array[StringName] = []
	var w := PackedFloat32Array()        # ln of the factor (a stat that multiplies) or the value (one that adds)
	var sum: float = 0.0


# --- noted by the rules --------------------------------------------------------------------------------------

## A rule has just made this one hit `f` times as strong (called in pre_hit).
static func more(h: Hit, key: StringName, f: float) -> void:
	if _of != h:
		_of = h
		_n = 0
		_crit_by = &""
	_note(key, log(maxf(f, 0.0001)))


## The hit is made `f` times as strong as it would be without `key`: it holds for everybody the blow will strike.
static func made(h: Hit, key: StringName, f: float) -> void:
	if f <= 1.0:
		return
	var up: Dictionary = h.extra.get_or_add(&"up", {})
	up[key] = float(up.get(key, 1.0)) * f


## A rule makes this hit a crit (called in pre_hit).
static func forced(h: Hit, key: StringName) -> void:
	more(h, key, 1.0)
	if _crit_by == &"":
		_crit_by = key


## `key` ends an enemy that still has health left (called just before its die()).
static func finish(key: StringName, e: Enemy) -> void:
	_put(key, maxf(e.hp, 0.0))


# --- booking ------------------------------------------------------------------------------------------------

## `real` health is about to leave `e` through `h` (Enemy.apply_hit).
static func hit(h: Hit, e: Enemy, real: float) -> void:
	if real <= 0.0 or G.player == null:
		return
	if h.tag == &"bomber_blast":
		_put(BOMBER, real)
		return
	var key := _origin(h)
	if _of != h:
		_n = 0
		_crit_by = &""
	_of = null
	_weigh(h, e, key)
	var sum := 0.0
	for i in _n:
		sum += maxf(_l[i], 0.0)
	if sum > 0.0:
		var extra := real * (1.0 - exp(-sum))
		for i in _n:
			if _l[i] > 0.0:
				_put(_k[i], extra * _l[i] / sum)
		real -= extra
	_n = 0
	_put(key, real)


static func _put(key: StringName, x: float) -> void:
	now[key] = float(now.get(key, 0.0)) + x


static func _note(key: StringName, ln: float) -> void:
	if _k.is_empty():
		_k.resize(MOST)
		_l.resize(MOST)
	if _n < MOST:
		_k[_n] = key
		_l[_n] = ln
		_n += 1


## What the world multiplies the hit by after pre_hit (World._resolve) and what Growth put in it there. A repeat
## (mult 0) carries the worth of another blow: only what it went through itself is looked at.
static func _weigh(h: Hit, e: Enemy, key: StringName) -> void:
	var p := G.player
	var s := p.stats
	var again := h.mult == 0.0
	if h.extra.has(&"up") and not again:
		var up: Dictionary = h.extra[&"up"]
		for k: StringName in up:
			_note(k, log(float(up[k])))
	if not again:
		var a := _part(s, &"atk")
		if a.sum > 0.0:
			# the attack stands only in the part of the blow that is counted by it
			var full := p.atk() * h.mult + h.flat
			var bare := p.atk() * exp(-a.sum) * h.mult + h.flat
			if bare > 0.0 and full > bare:
				_spread(a, log(full / bare))
	if h.src == &"skill" or h.src == &"sub":
		_whole(_part(s, &"skill_dmg"))
	elif h.tag == &"prism_flash" or (not h.is_direct() and h.tag != &"perk_extra"):
		_whole(_part(s, &"proc_dmg"))        # (치명타 덤 takes it out again)
	if e.big() and not (h.echo and again):
		_whole(_part(s, &"big_dmg"))
	_whole(_part(s, &"dmg_mul"))
	if h.crit:
		_weigh_crit(h, s, key, again)
	_weigh_vuln(e, key)


## A crit. What crit damage cards add is theirs. The rest goes to the CHANCE of it: to whoever made this hit crit
## for certain, as far as it would not have been one anyway, and to the crit chance cards by their share of the
## chance (over many hits that is what they bring; of a single crit nobody can say whose it was).
static func _weigh_crit(h: Hit, s: Stats, key: StringName, again: bool) -> void:
	var c := minf(s.get_stat(&"crit_dmg") + h.crit_dmg_add, 4.0)
	var d := _part(s, &"crit_dmg")
	var c0 := clampf(float(s.base.get(&"crit_dmg", 1.5)) + h.crit_dmg_add, 1.0, c)
	if d.sum > 0.0:
		_spread(d, log(c / c0))
	if again:
		return
	var ln := log(c0)
	var ch := _part(s, &"crit")
	var luck := 1.0
	if h.force_crit:
		luck = s.get_stat(&"crit")
		_note(_crit_by if _crit_by != &"" else key, ln * (1.0 - luck))
	var all := float(s.base.get(&"crit", 0.0)) + ch.sum
	var cards := ch.sum / all if all > 0.0 else 0.0
	_spread(ch, ln * luck * cards)
	_note(key, ln * luck * (1.0 - cards))


static func _weigh_vuln(e: Enemy, key: StringName) -> void:
	var v := e.vuln_mul()
	if v <= 1.0:
		return
	var ln := log(v)
	var all := 0.0
	for id: StringName in e._vuln:
		if G.t < float(e._vuln[id].until):
			all += float(e._vuln[id].add)
	for id: StringName in e._vuln:
		if G.t < float(e._vuln[id].until):
			_note(_mod_key(id, key), ln * float(e._vuln[id].add) / all)


static func _whole(a: Part) -> void:
	_spread(a, a.sum)


static func _spread(a: Part, ln: float) -> void:
	if a.sum <= 0.0 or ln <= 0.0:
		return
	for i in a.keys.size():
		_note(a.keys[i], ln * a.w[i] / a.sum)


static func _part(s: Stats, stat: StringName) -> Part:
	var a: Part = _parts.get(stat)
	if a == null:
		a = Part.new()
		_parts[stat] = a
	var v := s.get_stat(stat)                # (first: it is what brings `rev` up to date)
	if a.rev == s.rev and a.of == s:
		return a
	a.of = s
	a.rev = s.rev
	a.keys.clear()
	a.w.clear()
	a.sum = 0.0
	var adds := stat == &"crit" or stat == &"crit_dmg"
	var buffs := 0.0                         # the buffs of a base stat add up before they multiply
	if stat == &"atk":
		for m in s.mods:
			if m.stat == stat and m.kind == "buff":
				buffs += maxf(float(m.value), 0.0)
	for m in s.mods:
		var x := float(m.value)
		if m.stat != stat or x <= 0.0:
			continue
		var w := x if adds else (log(1.0 + buffs) * x / buffs if stat == &"atk" and m.kind == "buff" else log(1.0 + x))
		if m.id == &"driver_gear" and _mine(&"driver") and G.player.job.has_trait(&"six"):
			# the sixth gear is the card's, the five before it are the job's
			var g := int(G.player.job.get(&"_gear"))
			var five := log(1.0 + x * 5.0 / float(g)) if g > 5 else w
			_add(a, OWN, five)
			_add(a, &"trait:driver:six", w - five)
			continue
		_add(a, _mod_key(m.id, OWN), w)
	if a.sum > 0.0 and not adds:
		var b := float(s.base.get(stat, 1.0))
		var real := log(v / b) if v > 0.0 and b > 0.0 else 0.0
		if real < a.sum - 0.0001 and real > 0.0 and s.uncapped(stat) > v:
			for i in a.w.size():             # over the cap of the stat: each gives up the same share
				a.w[i] *= real / a.sum
			a.sum = real
	elif adds and s.uncapped(stat) > v and v > float(s.base.get(stat, 0.0)):
		var k := (v - float(s.base.get(stat, 0.0))) / a.sum
		for i in a.w.size():
			a.w[i] *= k
		a.sum *= k
	return a


static func _add(a: Part, key: StringName, w: float) -> void:
	if w <= 0.0:
		return
	a.sum += w
	var i := a.keys.find(key)
	if i >= 0:
		a.w[i] += w
		return
	a.keys.append(key)
	a.w.append(w)


## The row of a modifier or of a mark on an enemy; `none` = nobody's.
static func _mod_key(id: StringName, none: StringName) -> StringName:
	if not _ids.has(id):
		var s := String(id)
		var key := &""
		if MODS.has(id):
			key = MODS[id]
		elif s.begins_with("card_"):
			key = StringName("stat:" + s.substr(5))
		elif s.begins_with("prism_"):
			key = StringName("prism:" + s.substr(6))
		elif id == &"driver_gear":
			key = OWN if _mine(&"driver") else _legacy()
		elif id == &"medic_dose":
			key = SKILL if _mine(&"medic") else _legacy()
		_ids[id] = key
	var got: StringName = _ids[id]
	return got if got != &"" else none


# --- whose blow ---------------------------------------------------------------------------------------------

static func _origin(h: Hit) -> StringName:
	if h.echo:
		if h.src == &"basic":
			return &"prism:twin" if h.mult == 0.0 else AWAKEN      # (잔영: the only other repeat of a basic)
		if h.src == &"skill" or h.src == &"sub":
			return &"prism:encore"
	var by_tag: Dictionary = _seen.get_or_add(h.src, {})
	var key: StringName = by_tag.get(h.tag, &"")
	if key == &"":
		key = _origin_of(h.src, h.tag)
		by_tag[h.tag] = key
	if h.by != &"" and not key.begins_with("prism:") and not key.begins_with("stat:"):
		return h.by
	return key


static func _origin_of(src: StringName, tag: StringName) -> StringName:
	var s := String(tag)
	if TAGS.has(tag) and (s.begins_with("prism_") or _mine(StringName(s.get_slice("_", 0)))):
		return TAGS[tag]
	if s.begins_with("prism_"):
		return StringName("prism:" + s.substr(6))
	if s.begins_with("toy_") or s.begins_with("perk_"):
		return StringName("stat:" + s.get_slice("_", 1))
	var job := StringName(s.get_slice("_", 0))
	if src == &"sub" or (JobDB.exists(job) and not _mine(job) and not G.player.legacy.is_empty()):
		return _legacy()
	if s.ends_with("_awaken") or (tag == &"batter_ball" and src == &"skill"):
		return AWAKEN
	match src:
		&"basic": return BASIC
		&"skill": return SKILL
	return OWN


static func _mine(job: StringName) -> bool:
	return G.player != null and G.player.job != null and G.player.job.id == job


static func _legacy() -> StringName:
	var p := G.player
	if p == null or p.sub_job == null or p.legacy.is_empty():
		return OWN
	return StringName("legacy:%s:%s" % [p.sub_job.id, p.legacy.get("id", "")])


# --- rounds -------------------------------------------------------------------------------------------------

## A run begins.
static func clear() -> void:
	stage = 0
	last_stage = 0
	now.clear()
	last = {}
	past.clear()
	forget()


## The hero is another one, or has another legacy: what was known about tags and stats does not hold any more.
static func forget() -> void:
	_seen.clear()
	_parts.clear()
	_ids.clear()
	_of = null
	_n = 0
	scope = &""


## Round `n` begins. (Not when a fight that was left is taken up again: it goes on with what it had.) The
## warm-up counts nowhere, and a round that starts over from its beginning starts over here too.
static func begin(n: int) -> void:
	forget()
	if stage > 0 and stage != n and not now.is_empty():
		for k: StringName in now:
			past[k] = float(past.get(k, 0.0)) + float(now[k])
		last = now
		last_stage = stage
		now = {}
	now.clear()
	stage = n


## The round to show: the one that is fought, or the one before it while nothing has been struck yet.
static func round_now() -> int:
	return stage if stage > 0 and not now.is_empty() else last_stage


static func of_round() -> Dictionary:
	return now if stage > 0 and not now.is_empty() else last


static func of_run() -> Dictionary:
	var out := past.duplicate()
	if stage > 0:
		for k: StringName in now:
			out[k] = float(out.get(k, 0.0)) + float(now[k])
	return out


static func total(rows: Dictionary) -> float:
	var t := 0.0
	for k: StringName in rows:
		t += float(rows[k])
	return t


static func pack() -> Dictionary:
	return {"stage": stage, "now": _plain(now), "last_stage": last_stage, "last": _plain(last), "past": _plain(past)}


static func unpack(d: Dictionary) -> void:
	clear()
	stage = int(d.get("stage", 0))
	last_stage = int(d.get("last_stage", 0))
	now = _named(d.get("now", {}))
	last = _named(d.get("last", {}))
	past = _named(d.get("past", {}))


static func _plain(rows: Dictionary) -> Dictionary:
	var out := {}
	for k: StringName in rows:
		out[String(k)] = snappedf(float(rows[k]), 0.01)
	return out


## (What a card dealt that is gone since stands under the one that took its place, as the card itself does: Deck.debug_card.)
static func _named(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for k: Variant in raw:
			var x := float(raw[k])
			if x > 0.0 and is_finite(x):
				var key := _key_now(String(k))
				out[key] = float(out.get(key, 0.0)) + x
	return out


static func _key_now(key: String) -> StringName:
	if key.begins_with("stat:"):
		return StringName("stat:" + String(Perks.current(StringName(key.trim_prefix("stat:")))))
	if key.begins_with("prism:"):
		return StringName("prism:" + String(Prisms.current(StringName(key.trim_prefix("prism:")))))
	return StringName(key)
