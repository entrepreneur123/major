class_name Touch
## HOW EACH JOB'S OWN BLOW LANDS: one row per job. Feel's table says how heavy a class of hit is; this
## one says whose hand it came from — what is drawn on the struck body, how long it is held, which way
## the picture is knocked, how the body shakes afterwards, what it sounds like. A job script needs
## nothing for it: it picks a Feel class as before and the row of the running main job does the rest.
##
## WHICH HITS. Only the main job's own blows: src &"basic" and &"skill" that are no explosion. Procs,
## summons, sub-job skills, burns, blasts and everything an enemy does keep Feel's plain answer, and so
## do a hero without a job and a job that has no row. (TAGS: the few summons that ARE the job's hand.)
## What stays the game's own in every row: the gold heart and the sound of a crit, the pop of a kill,
## the impact frames, the finisher, a boss's death, and the freeze bank every stop is paid from.
##
##   mark    what replaces the starburst: [book, drawing] of the job's own effect book (Brush, tools/fx/jobs)
##   under   true = it stands BEHIND the struck body, which shows on it; false = it lies on top
##   size    x the size of that drawing (power, bite and heat set the size; this evens the shapes out)
##   plus    added to the power of the hit before its mark is drawn (the axe's blows are of the class
##           blade, for its own hand-made stops, and yet nothing lands heavier)
##   stop kick knock squash   x the numbers of the hit's Feel class (0.4 .. 1.6). A knock the job has
##           written on the hit itself (Hit.with_knock) is only ever made longer: cards promise them
##   way     where the camera is knocked: &"along" the blow · &"back" against it · &"down" · &"side"
##           (left or right only) · &"none" not at all
##   zoom    false = no zoom punch, however heavy
##   shake   how the struck body trembles afterwards (Enemy.SHAKES): &"" the plain short shiver ·
##           &"none" · &"ring" rings on · &"steps" jumps sideways in steps · &"stamp" up and down ·
##           &"twitch" wild and short · &"flop" slow and wide
##   sfx     light and medium hits · heavy: heavy hits and skills, not the many small hits of one (Sfx falls back to Feel's when a file is missing)
##   buzz    the phone on a heavy hit or a crit: milliseconds on, off, on ... ([] = Feel's own)

const TABLE := {
	# an iron link: it bites, holds a moment, and drags the picture along with the swing
	&"chain": {"mark": [&"chain", &"hit"], "under": false, "size": 0.86, "plus": 0.0, "stop": 1.2, "kick": 1.3, "knock": 1.0, "squash": 1.0,
		"way": &"along", "zoom": true, "shake": &"", "sfx": &"hit_chain", "heavy": &"heavy_chain", "buzz": [16]},
	# a razor: over before it is felt; the body only finds out when the two halves slip
	&"ninja": {"mark": [&"ninja", &"hit"], "under": false, "size": 1.0, "plus": 0.0, "stop": 0.45, "kick": 0.5, "knock": 0.85, "squash": 0.6,
		"way": &"along", "zoom": false, "shake": &"none", "sfx": &"hit_ninja", "heavy": &"heavy_ninja", "buzz": [6]},
	# powder: a shove of smoke forward, and the hand is thrown back
	&"pirate": {"mark": [&"pirate", &"hit"], "under": true, "size": 0.88, "plus": 0.0, "stop": 1.0, "kick": 1.35, "knock": 1.1, "squash": 1.1,
		"way": &"back", "zoom": true, "shake": &"", "sfx": &"hit_pirate", "heavy": &"heavy_pirate", "buzz": [20]},
	# plain magic, before he has chosen an element: light, round, turning
	&"mage": {"mark": [&"mage", &"hit"], "under": false, "size": 1.0, "plus": 0.0, "stop": 0.8, "kick": 0.8, "knock": 1.0, "squash": 0.9,
		"way": &"along", "zoom": true, "shake": &"", "sfx": &"hit_mage", "heavy": &"heavy_mage", "buzz": [10]},
	# fire is soft: the body gives, nothing hard about it
	&"mage_fire": {"mark": [&"mage_fire", &"hit"], "under": true, "size": 1.0, "plus": 0.0, "stop": 0.7, "kick": 0.7, "knock": 1.0, "squash": 1.3,
		"way": &"along", "zoom": true, "shake": &"flop", "sfx": &"hit_mage_fire", "heavy": &"heavy_mage_fire", "buzz": [14]},
	# ice is hard and brittle: a short dead stop, the body does not give at all
	&"mage_ice": {"mark": [&"mage_ice", &"hit"], "under": true, "size": 1.0, "plus": 0.0, "stop": 1.35, "kick": 1.1, "knock": 0.8, "squash": 0.4,
		"way": &"along", "zoom": true, "shake": &"none", "sfx": &"hit_mage_ice", "heavy": &"heavy_mage_ice", "buzz": [12]},
	# lightning: nothing moves but the body, and that will not stop twitching
	&"mage_bolt": {"mark": [&"mage_bolt", &"hit"], "under": false, "size": 1.0, "plus": 0.0, "stop": 0.6, "kick": 0.6, "knock": 0.8, "squash": 0.7,
		"way": &"along", "zoom": true, "shake": &"twitch", "sfx": &"hit_mage_bolt", "heavy": &"heavy_mage_bolt", "buzz": [6, 24, 6]},
	# an arrow goes THROUGH: the shortest stop of all, no zoom, the body is hardly moved
	&"archer": {"mark": [&"archer", &"hit"], "under": false, "size": 1.0, "plus": 0.0, "stop": 0.4, "kick": 0.7, "knock": 0.8, "squash": 0.6,
		"way": &"along", "zoom": false, "shake": &"none", "sfx": &"hit_archer", "heavy": &"heavy_archer", "buzz": [7]},
	# a steel plate: solid, wide, the body is pressed flat against it
	&"knight": {"mark": [&"knight", &"hit"], "under": true, "size": 0.8, "plus": 0.0, "stop": 1.15, "kick": 1.15, "knock": 1.0, "squash": 1.55,
		"way": &"along", "zoom": true, "shake": &"", "sfx": &"hit_knight", "heavy": &"heavy_knight", "buzz": [18]},
	# a splitting log: the longest stop, and the whole picture drops with the head of the axe
	&"axe": {"mark": [&"axe", &"hit"], "under": true, "size": 0.85, "plus": 1.0, "stop": 1.6, "kick": 1.6, "knock": 0.9, "squash": 1.35,
		"way": &"down", "zoom": true, "shake": &"stamp", "sfx": &"hit_axe", "heavy": &"heavy_axe", "buzz": [26]},
	# a needle going in: hardly a stop, the body gives deep and soft
	&"medic": {"mark": [&"medic", &"hit"], "under": true, "size": 0.86, "plus": 0.0, "stop": 0.6, "kick": 0.5, "knock": 0.9, "squash": 1.6,
		"way": &"along", "zoom": false, "shake": &"none", "sfx": &"hit_medic", "heavy": &"heavy_medic", "buzz": [8]},
	# a click: the picture does not move, the body skips sideways like a bad video
	&"hacker": {"mark": [&"hacker", &"hit"], "under": false, "size": 1.0, "plus": 0.0, "stop": 0.8, "kick": 0.4, "knock": 0.8, "squash": 0.4,
		"way": &"none", "zoom": false, "shake": &"steps", "sfx": &"hit_hacker", "heavy": &"heavy_hacker", "buzz": [5, 30, 5]},
	# a bumper: a long shove all the way down the road
	&"driver": {"mark": [&"driver", &"hit"], "under": true, "size": 0.78, "plus": 0.0, "stop": 0.85, "kick": 1.6, "knock": 1.2, "squash": 1.2,
		"way": &"along", "zoom": true, "shake": &"", "sfx": &"hit_driver", "heavy": &"heavy_driver", "buzz": [22]},
	# a ball on wood: it is held on the bat ... and then it is gone, the furthest of all
	&"batter": {"mark": [&"batter", &"hit"], "under": true, "size": 1.0, "plus": 0.0, "stop": 1.4, "kick": 1.3, "knock": 1.3, "squash": 1.2,
		"way": &"along", "zoom": true, "shake": &"none", "sfx": &"hit_batter", "heavy": &"heavy_batter", "buzz": [14]},
	# an iron pan: down on the head, and everything rings
	&"cook": {"mark": [&"cook", &"hit"], "under": true, "size": 0.8, "plus": 0.0, "stop": 1.1, "kick": 1.2, "knock": 1.0, "squash": 1.2,
		"way": &"down", "zoom": true, "shake": &"ring", "sfx": &"hit_cook", "heavy": &"heavy_cook", "buzz": [12, 20, 8]},
	# a padded fist: short, soft, and there is already the next one
	&"boxer": {"mark": [&"boxer", &"hit"], "under": true, "size": 0.85, "plus": 0.0, "stop": 0.55, "kick": 0.8, "knock": 0.9, "squash": 1.35,
		"way": &"along", "zoom": true, "shake": &"", "sfx": &"hit_boxer", "heavy": &"heavy_boxer", "buzz": [9, 40, 9]},
	# a slap of water: no stop at all, a steady push
	&"fireman": {"mark": [&"fireman", &"hit"], "under": true, "size": 0.85, "plus": 0.0, "stop": 0.4, "kick": 0.9, "knock": 1.15, "squash": 0.8,
		"way": &"along", "zoom": false, "shake": &"none", "sfx": &"hit_fireman", "heavy": &"heavy_fireman", "buzz": [12]},
	# a wet fish: it slaps sideways and everything wobbles
	&"fisher": {"mark": [&"fisher", &"hit"], "under": true, "size": 0.84, "plus": 0.0, "stop": 1.0, "kick": 1.1, "knock": 1.0, "squash": 1.5,
		"way": &"side", "zoom": true, "shake": &"flop", "sfx": &"hit_fisher", "heavy": &"heavy_fisher", "buzz": [16]},
	# a nail: one short hard knock, straight down
	&"carp": {"mark": [&"carp", &"hit"], "under": true, "size": 0.82, "plus": 0.0, "stop": 1.15, "kick": 1.2, "knock": 0.7, "squash": 0.8,
		"way": &"down", "zoom": true, "shake": &"stamp", "sfx": &"hit_carp", "heavy": &"heavy_carp", "buzz": [9]},
	# a playing card: airy, a flick, nobody is hurt by it (they are)
	&"magic": {"mark": [&"magic", &"hit"], "under": true, "size": 0.86, "plus": 0.0, "stop": 0.45, "kick": 0.45, "knock": 0.9, "squash": 0.7,
		"way": &"along", "zoom": true, "shake": &"", "sfx": &"hit_magic", "heavy": &"heavy_magic", "buzz": [6]},
	# a disc: it springs off again
	&"tamer": {"mark": [&"tamer", &"hit"], "under": false, "size": 0.84, "plus": 0.0, "stop": 0.65, "kick": 0.8, "knock": 1.0, "squash": 1.2,
		"way": &"along", "zoom": true, "shake": &"", "sfx": &"hit_tamer", "heavy": &"heavy_tamer", "buzz": [10]},
	# ... and his dog: snap, and it lets go
	&"dog": {"mark": [&"tamer", &"bite"], "under": false, "size": 0.72, "plus": 0.0, "stop": 0.55, "kick": 0.5, "knock": 0.9, "squash": 0.8,
		"way": &"along", "zoom": false, "shake": &"twitch", "sfx": &"bite_tamer", "heavy": &"bite_tamer", "buzz": [6]},
}

## Hits that have a row of their own whatever their src (a companion the job fights with).
const TAGS := {&"tamer_bite": &"dog", &"tamer_guard": &"dog", &"tamer_pack": &"dog"}

const NONE := {}
const NO_BUZZ := []

## Dev tools only: show this row whatever job is running, in this colour (&"" / alpha 0 = off).
static var force: StringName = &""
static var force_col: Color = Color(0, 0, 0, 0)


## The row this hit is answered with; NONE (empty) = Feel's plain answer.
static func of(h: Hit) -> Dictionary:
	if h.explosion:
		return NONE
	if h.src != &"basic" and h.src != &"skill":
		return TABLE[TAGS[h.tag]] if TAGS.has(h.tag) else NONE
	if TAGS.has(h.tag):
		return TABLE[TAGS[h.tag]]
	if force != &"":
		return TABLE.get(force, NONE)
	return TABLE.get(key(G.player), NONE)


## WHAT A HIT LOOKS AND SOUNDS LIKE, which is more than what it weighs: a blast of his own (a keg, a bottle) and the sub
## job's skill get no share of the table's stops and kicks (of() leaves them plain), but they show the mark of the job
## they belong to and sound like it. A hit's tag begins with the id of its job. NONE = a plain burst.
static func look(h: Hit) -> Dictionary:
	var t := of(h)
	if not t.is_empty() or (h.src != &"sub" and not h.explosion):
		return t
	if h.src == &"basic" or h.src == &"skill":
		return TABLE.get(force if force != &"" else key(G.player), NONE)
	var id := owner(h.tag)
	var p := G.player
	if p != null and p.job != null and p.job.id == id:
		id = key(p)
	return TABLE.get(id, NONE)


## The colour of that mark: the accent of the job the hit belongs to.
static func look_colour(h: Hit) -> Color:
	var p := G.player
	if h.src == &"sub" and p != null and p.sub_job != null and p.sub_job.id == owner(h.tag):
		var c: Variant = p.sub_job.get(&"accent")
		if c is Color:
			return c
	return colour()


static var _owners: Dictionary = {}      # tag -> job id


static func owner(tag: StringName) -> StringName:
	if not _owners.has(tag):
		_owners[tag] = StringName(String(tag).get_slice("_", 0))
	return _owners[tag]


## The id of the row of the job this hero runs (&"" = none).
static func key(p: Player) -> StringName:
	if p == null or p.job == null:
		return &""
	if p.job.id == &"mage" and p.job.awakened:
		match p.job.awaken_form:
			&"fire":
				return &"mage_fire"
			&"ice":
				return &"mage_ice"
			&"bolt":
				return &"mage_bolt"
	return p.job.id


## The drawings of a row's mark (null = its book is missing: the plain burst is drawn).
static func art(t: Dictionary) -> Brush.Art:
	var m: Array = t.mark
	return Brush.art(m[0], m[1])


## The one colour inside the mark: the job's accent.
static func colour() -> Color:
	if force != &"":
		return force_col if force_col.a > 0.0 else Pal.DARK
	return G.player.job_accent() if G.player != null else Pal.DARK


## Which way the camera is knocked by a blow going `dir` (ZERO = no direction of its own).
static func kick_dir(t: Dictionary, dir: Vector2) -> Vector2:
	var way: StringName = t.way
	if way == &"down":
		return Vector2.DOWN
	if dir == Vector2.ZERO and G.player != null:
		dir = G.player.aim
	match way:
		&"back":
			return -dir
		&"side":
			return Vector2(signf(dir.x) if absf(dir.x) > 0.05 else 1.0, 0.0)
	return dir
