class_name SkillIcons
extends RefCounted
## The PICTURES on the skill buttons. A button never carries a word: it shows what the skill does.
##
##   SkillIcons.draw(ci, id, rect, tint, fill_a = 1.0, quiet = false)
##       draws picture `id` inside `rect` (its middle is the picture's middle; the picture keeps inside
##       1.2 times the circle inscribed in `rect`: tools/gen_fx.py sees to it). `tint` is the job's one colour. `fill_a` thins what the lines hold and
##       leaves the lines alone (a body stands under the button). `quiet`: the whole picture in shades of
##       `tint`, which is a grey then (a button that cools down).
##   SkillIcons.has(id) / ids()          what exists. An unknown id draws a plain flash.
##   SkillIcons.awake_of(id)             the awakened picture of a skill, or `id` where there is none.
##   SkillIcons.accent(id)               the job colour that belongs to a picture (ink for unknown ones).
##
## They are brush drawings like every blow, and lie in the job's own book (tools/fx/kit/k_<job>.py, "ic_<id>"): the
## job whose button is on the screen is the job whose book is held anyway.

const JOB_OF: Dictionary = {
	&"chain_storm": &"chain", &"chain_storm_awake": &"chain", &"sub_storm": &"chain",
	&"ninja_flurry": &"ninja", &"ninja_flurry_awake": &"ninja", &"sub_slash": &"ninja",
	&"pirate_keg": &"pirate", &"pirate_broadside": &"pirate", &"sub_keg": &"pirate",
	&"mage_blast": &"mage", &"mage_fire": &"mage", &"mage_ice": &"mage", &"mage_bolt": &"mage", &"sub_mage_blast": &"mage",
	&"knight_cut": &"knight", &"knight_cut_awake": &"knight", &"sub_cut": &"knight",
	&"archer_pierce": &"archer", &"archer_pierce_awake": &"archer", &"sub_pierce": &"archer",
	&"axe_slam": &"axe", &"axe_slam_awake": &"axe", &"sub_axe": &"axe",
	&"medic_bottle": &"medic", &"medic_bottle_awake": &"medic", &"sub_medic_bottle": &"medic",
	&"hacker_quit": &"hacker", &"hacker_quit_awake": &"hacker", &"sub_quit": &"hacker",
	&"driver_car": &"driver", &"driver_car_awake": &"driver", &"sub_car": &"driver",
	&"batter_homer": &"batter", &"batter_homer_awake": &"batter", &"sub_homer": &"batter",
	&"cook_toss": &"cook", &"cook_toss_awake": &"cook", &"sub_toss": &"cook",
	&"boxer_rain": &"boxer", &"boxer_rain_awake": &"boxer", &"sub_rain": &"boxer",
	&"fireman_jet": &"fireman", &"fireman_jet_awake": &"fireman", &"sub_fireman": &"fireman",
	&"fisher_net": &"fisher", &"fisher_net_awake": &"fisher", &"sub_net": &"fisher",
	&"carp_gun": &"carp", &"carp_gun_awake": &"carp", &"sub_carp": &"carp",
	&"magic_hat": &"magic", &"magic_hat_awake": &"magic", &"sub_rabbit": &"magic",
	&"tamer_pack": &"tamer", &"tamer_pack_awake": &"tamer", &"sub_pack": &"tamer",
}
const AWAKE: Dictionary = {&"pirate_keg": &"pirate_broadside"}       # (every other one is called "<id>_awake")
const TINT: Dictionary = {&"mage_fire": Pal.MAGE_FIRE, &"mage_ice": Pal.MAGE_ICE, &"mage_bolt": Pal.MAGE_BOLT}

static var _arts: Dictionary = {}                     # id -> Brush.Art (null = there is none)


static func _art(id: StringName) -> Brush.Art:
	if not _arts.has(id):
		var job: StringName = JOB_OF.get(id, &"")
		_arts[id] = Brush.art(job, StringName("ic_%s" % id)) if job != &"" else null
	return _arts[id]


static func has(id: StringName) -> bool:
	return _art(id) != null


## Notes in `into` the book of drawings the picture `id` lies in (see CardArt.books).
static func books(id: StringName, into: Dictionary) -> void:
	if _art(id) != null:
		into[JOB_OF[id]] = true


static func ids() -> Array:
	return JOB_OF.keys()


static func awake_of(id: StringName) -> StringName:
	var a: StringName = AWAKE.get(id, StringName("%s_awake" % id))
	return a if has(a) else id


static func accent(id: StringName) -> Color:
	if TINT.has(id):
		return TINT[id]
	return CardArt.accent_of(JOB_OF[id]) if JOB_OF.has(id) else Pal.DARK


static func draw(ci: CanvasItem, id: StringName, rect: Rect2, tint: Color, fill_a: float = 1.0, quiet: bool = false) -> void:
	var art := _art(id)
	var r := minf(rect.size.x, rect.size.y) * 0.5
	if art == null:
		art = Brush.art(&"base", &"burst")
	Brush.stamp(ci, art, 0, 0, rect.get_center(), Vector2(r, 0.0), Vector2(0.0, r), Pal.a(tint, fill_a), Brush.OWN if quiet else Brush.THIN)
