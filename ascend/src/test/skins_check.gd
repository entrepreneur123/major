extends Node
## Dev tool: the rules of the skins (Skins), on the real hero.
##   run.sh 200 --headless -- --play --nosave --fixed --seed=1 --stage=5 --job=chain --tool=skins_check
##   run.sh 300 --gfx -- --play --nosave --seed=1 --stage=5 --job=chain --tool=skins_check --sc-only=look       (needs the drawn picture)
## Prints CHECK ok|FAIL <row> | <what> expected=.. got=..   and at the end   CHECK_SUM skins ok=.. fail=..
##   list    the catalogue: ids (none is ever renamed), names, places, grades, how each is got, the seasons
##   none    A SKIN CHANGES NO NUMBER: the whole stat sheet of every job is the same with and without, whatever is worn
##   live    ... and his real run and his real swing are the same too
##   door    owns(), take() and wear(): the free ones are everybody's, only what is owned is worn, only in its own place
##   save    what is stored comes back; a damaged file gives a plain hero and never an error
##   page    the wardrobe: what its big button says and does, trying on, the filter, the words in their tiles
##   trail   it runs dry when he stands, never draws a line over a jump, stays small, and touches no dice of the fight
##   draw    every skin in every mood, and outfits on every job, are drawn without an error
##   look    (--gfx) every skin has a picture of its own, at the size of the fight and on its tile; no red in any of them

const TOL := 0.0005

var _w: World
var _p: Player
var _d: Director
var _ok := 0
var _fail := 0


class Easel extends Node2D:
	var what := Callable()
	var drawn := 0
	func _draw() -> void:
		if what.is_valid():
			what.call(self)
			drawn += 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.args["autopick"] = "0.05"
	_main.call_deferred()


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	_w = G.world
	_p = _w.player
	_d = _w.director
	var only := String(G.args.get("sc-only", "")).split(",", false)
	var rows: Array = [["list", _list], ["none", _none], ["live", _live], ["door", _door], ["save", _save], ["page", _page], ["trail", _trail], ["draw", _draw_all], ["look", _look], ["death", _death]]
	for r: Array in rows:
		if r[0] == "look" and DisplayServer.get_name() == "headless":
			continue
		if only.is_empty() or String(r[0]) in only:
			await (r[1] as Callable).call()
	print("CHECK_SUM skins ok=%d fail=%d" % [_ok, _fail])
	get_tree().quit()


func _say(id: String, what: String, want: float, got: float, tol: float = TOL) -> void:
	var good := absf(want - got) <= tol
	_ok += 1 if good else 0
	_fail += 0 if good else 1
	if not good or G.args.has("sc-all"):
		print("CHECK %s %s | %s expected=%s got=%s" % ["ok" if good else "FAIL", id, what, String.num(want, 4), String.num(got, 4)])


func _yes(id: String, what: String, good: bool) -> void:
	_say(id, what, 1.0, 1.0 if good else 0.0)


## An account that owns `ids` and wears the last one of each place (`on` = false: nothing).
func _account(ids: Array, on: bool = true) -> void:
	var own := {}
	var worn := {}
	for id: StringName in ids:
		own[String(id)] = true
		if on:
			worn[Skins.SLOT_ID[int(Skins.row(id).slot)]] = String(id)
	Skins.unpack(own, worn)


func _all_ids() -> Array:
	return Skins.LIST.map(func(r: Dictionary) -> StringName: return r.id)


## What he wears, whatever it is, piece by piece ("" = nothing there).
func _outfit(on: Array[StringName]) -> void:
	for s in Skins.SLOTS:
		Skins.wear(s, on[s])


# --- the catalogue ------------------------------------------------------------------------------------------

## Every id that was ever given out. A player's save names them: one that is missing from LIST takes a skin away from him.
## (A new skin is added here too.)
const FIRST := "face_smile face_sleepy face_angry face_glasses face_shades face_glow shoes_sneaker shoes_rain shoes_slide shoes_bunny shoes_roller shoes_wing body_navy body_green body_sky body_violet body_white body_rainbow trail_shadow trail_paw trail_leaf trail_splash trail_bolt trail_rainbow"
const LATER := "face_mustache face_tear face_tongue face_plaster face_heart face_cat face_patch face_lolly face_groucho face_pixel face_beard face_skull face_screen face_gush shoes_sock shoes_gomusin shoes_heel shoes_flipper shoes_tissue shoes_cleats shoes_spring shoes_shark shoes_ice shoes_monster shoes_rocket shoes_cloud body_dots body_stripe body_jeans body_melon body_zebra body_bamboo body_ink body_volt body_bone body_gold body_galaxy body_flame trail_dust trail_note trail_bubble trail_heart trail_snow trail_petal trail_brush trail_cash trail_plane trail_wisp trail_firework trail_duck"

func _list() -> void:
	var ids := {}
	var names := {}
	var from := {}
	var latin := RegEx.create_from_string("[A-Za-z]")
	for r in Skins.LIST:
		var id := StringName(r.id)
		var slot := int(r.slot)
		_yes("list", "%s: its own id" % id, not ids.has(id))
		_yes("list", "%s: its own Korean name, 8 letters at most (%s)" % [id, r.name], not names.has(r.name) and String(r.name).length() in range(1, 9) and latin.search(String(r.name)) == null)
		_yes("list", "%s: a known place and grade" % id, slot in range(Skins.SLOTS) and int(r.grade) in range(Rarity.COUNT))
		_yes("list", "%s: the id begins with its place" % id, String(id).begins_with(Skins.SLOT_ID[slot] + "_"))
		_yes("list", "%s: a known way to get it, a season's skin names its season" % id, r.from in Skins.FROM and (int(r.get("season", 0)) in range(1, Skins.SEASONS + 1)) == (r.from == &"season"))
		_yes("list", "%s: it says a look and nothing else" % id, r.keys().all(func(k: String) -> bool: return k in ["id", "slot", "grade", "name", "from", "season"]))
		_yes("list", "%s: where it is got is said in words" % id, Skins.where(id) != "")
		ids[id] = true
		names[r.name] = true
		from[r.from] = int(from.get(r.from, 0)) + 1
	var first := FIRST.split(" ")
	for id in first:
		_yes("list", "%s: is still there, and still free" % id, ids.has(StringName(id)) and Skins.from_of(StringName(id)) == &"free")
	for id in LATER.split(" "):
		_yes("list", "%s: is still there" % id, ids.has(StringName(id)))
	_say("list", "every skin stands in this check's list of ids", float(Skins.LIST.size()), float(first.size() + LATER.split(" ").size()))
	_say("list", "only the first ones are free", float(first.size()), float(from[&"free"]))
	print("LIST %d skins: %s" % [Skins.LIST.size(), from])
	for s in Skins.SLOTS:
		var of := Skins.of(s)
		_yes("list", "%s: plain first" % Skins.SLOT_ID[s], of[0] == &"")
		_yes("list", "%s: sixteen or more (%d)" % [Skins.SLOT_ID[s], of.size() - 1], of.size() > 16)
		for i in range(2, of.size()):
			_yes("list", "%s: grade by grade" % Skins.SLOT_ID[s], Skins.grade_of(of[i]) >= Skins.grade_of(of[i - 1]))
		for g in Rarity.COUNT:
			_yes("list", "%s: three or more of grade %d" % [Skins.SLOT_ID[s], g], of.filter(func(id: StringName) -> bool: return id != &"" and Skins.grade_of(id) == g).size() >= 3)
	for n in range(1, Skins.SEASONS + 1):
		var of := Skins.season_skins(n)
		_say("list", "season %d: six skins" % n, 6.0, float(of.size()))
		for i in of.size():
			_yes("list", "season %d, %d: the 프리즘 is its last, and the only one" % [n, i], (Skins.grade_of(of[i]) == Rarity.PRISM) == (i == of.size() - 1))
			_say("list", "season %d, %d: knows its season" % [n, i], float(n), float(Skins.season_of(of[i])))
	# he is read on any floor: his line stands out from white, or he has an ink edge; and none of him has the enemies' red
	for id in Skins.of(Skins.BODY):
		var d := SkinLook.Dress.new([&"", &"", id, &""] as Array[StringName])
		var cols: Array = Pal.BODY_RAINBOW if d.shift else d.cols
		for c: Color in cols:
			_yes("list", "%s: %s stands out from white, or has an ink edge" % [id, c.to_html(false)], d.line == Pal.DARK or d.line == Pal.BODY_FLAME or _contrast(c) >= 3.0)
			_yes("list", "%s: %s is not the enemies' red" % [id, c.to_html(false)], not _reddish(c))


## Against white, the way the web's rules count it.
func _contrast(c: Color) -> float:
	return 1.05 / (c.srgb_to_linear().get_luminance() + 0.05)


func _reddish(c: Color) -> bool:
	return c.s > 0.45 and c.v > 0.35 and (c.h * 360.0 > 317.0 or c.h * 360.0 < 37.0)


# --- no number ------------------------------------------------------------------------------------------------

## Everything of him that is a number: every stat there is, how many things raise one, his health, the pause page's sheet.
func _numbers() -> Dictionary:
	var out := {"mods": _p.stats.mods.size(), "hp": _p.hp, "max": _p.max_hp, "items": StatSheet.owned([], _p).size()}
	for from: Array in [Stats.DEFAULT_BASE.keys(), Stats.MUL_STATS, Stats.ADD_STATS, Stats.CAPS.keys(), Perks.CAPS.keys()]:
		for k: StringName in from:
			out[k] = _p.stats.get_stat(k)
	out.merge(StatSheet.snapshot(_p))
	return out


func _none() -> void:
	var jobs: Array[StringName] = [&"novice"]
	jobs.append_array(JobDB.playable())
	var most := 0
	var turn := 0
	for id in jobs:
		var bare := {}
		# (the first man wears every skin there is on its own, the others the 프리즘 of each place and four outfits that are never the same)
		var tries: Array = [[&"", &"", &"", &""]]
		for s in Skins.SLOTS:
			if id == &"novice":
				for one in Skins.of(s).slice(1):
					var on: Array = [&"", &"", &"", &""]
					on[s] = one
					tries.append(on)
		tries.append(range(Skins.SLOTS).map(func(s: int) -> StringName: return Skins.of(s)[-1]))
		for i in 4:
			turn += 1
			tries.append(range(Skins.SLOTS).map(func(s: int) -> StringName: return Skins.of(s)[(turn * (s + 1)) % Skins.of(s).size()]))
		_account(_all_ids(), false)
		for on: Array in tries:
			_outfit(Array(on, TYPE_STRING_NAME, &"", null))
			_d._reset()
			_d.phase = Director.Phase.IDLE
			if id != &"novice":
				_p.set_job(JobDB.create(id))
			var got := _numbers()
			if bare.is_empty():
				bare = got
				most = maxi(most, got.size())
				continue
			_yes("none", "%s in %s: every number as without" % [id, on], got == bare)
	print("NONE %d jobs, %d numbers of each compared" % [jobs.size(), most])


# --- on him ------------------------------------------------------------------------------------------------

## px he runs in half a second at full speed, and how long his first basic lasts.
func _measure() -> Vector2:
	_d._reset()
	_d.phase = Director.Phase.IDLE
	_d._apply_card(_d.deck.debug_card("job:chain", _p), 1)
	_p.position = Vector2(-150.0, 200.0)
	_p.start_action(_p.job.basic(_p, 0))
	var dur := _p.act_dur
	_p.cancel_action()
	Pad.set_touch_stick(Vector2.RIGHT, true)
	var to := G.t + 0.4
	while G.t < to:
		await get_tree().process_frame
	var x := _p.position.x
	var t := G.t
	while G.t < t + 0.5:
		await get_tree().process_frame
	var px := (_p.position.x - x) / (G.t - t)
	Pad.set_touch_stick(Vector2.ZERO, false)
	return Vector2(px, dur)


func _live() -> void:
	_account([])
	var a := await _measure()
	_account(_all_ids())
	var b := await _measure()
	_say("live", "he runs no faster and no slower", a.x, b.x, maxf(a.x, 1.0) * 0.005)
	_say("live", "his swing takes as long as ever", a.y, b.y)
	print("LIVE run %.1f / %.1f px/s, swing %.3f / %.3f s (without / with)" % [a.x, b.x, a.y, b.y])


# --- owning and wearing ---------------------------------------------------------------------------------------

func _door() -> void:
	_account([])
	var free := Skins.LIST.filter(func(r: Dictionary) -> bool: return r.from == &"free")
	for r in Skins.LIST:
		_yes("door", "%s: the free ones are owned from the start, no other" % r.id, Skins.owns(r.id) == (r.from == &"free"))
	_say("door", "... and are counted", float(free.size()), float(Skins.count()))
	_yes("door", "... and are not written", Skins.pack().owned.is_empty())
	_yes("door", "a free one is not taken again", not Skins.take(&"face_smile") and Skins.worn(Skins.FACE) == &"")
	Skins.wear(Skins.FACE, &"face_smile")
	_yes("door", "a free one can be worn", Skins.worn(Skins.FACE) == &"face_smile" and Skins.dress().face == &"face_smile")
	Skins.wear(Skins.FACE, &"face_cat")
	_yes("door", "cannot wear what is not owned", Skins.worn(Skins.FACE) == &"face_smile")
	_yes("door", "takes a skin", Skins.take(&"face_cat"))
	_yes("door", "... owns it and has it on", Skins.owns(&"face_cat") and Skins.worn(Skins.FACE) == &"face_cat" and Skins.dress().face == &"face_cat")
	_yes("door", "not a second time", not Skins.take(&"face_cat"))
	_yes("door", "takes one without putting it on", Skins.take(&"face_skull", false) and Skins.owns(&"face_skull") and Skins.worn(Skins.FACE) == &"face_cat")
	_yes("door", "no skin that does not exist", not Skins.take(&"face_nobody") and not Skins.owns(&"face_nobody") and Skins.pack().owned.size() == 2)
	_say("door", "owned: the free ones and these two", float(free.size() + 2), float(Skins.count()))
	Skins.wear(Skins.SHOES, &"face_cat")
	_yes("door", "a face is no shoe", Skins.worn(Skins.SHOES) == &"")
	Skins.wear(Skins.FACE, &"")
	_yes("door", "taken off", Skins.worn(Skins.FACE) == &"" and Skins.dress().plain)


# --- the file --------------------------------------------------------------------------------------------------

func _save() -> void:
	_account(_all_ids())
	Skins.wear(Skins.FACE, &"face_shades")
	Skins.wear(Skins.SHOES, &"shoes_shark")
	Skins.wear(Skins.TRAIL, &"")
	var n := Skins.count()
	var pack := Skins.pack()
	var cf := ConfigFile.new()
	cf.set_value("skins", "owned", pack.owned)
	cf.set_value("skins", "worn", pack.worn)
	var back := ConfigFile.new()
	_yes("save", "the file reads", back.parse(cf.encode_to_text()) == OK)
	_account([])
	Skins.unpack(back.get_value("skins", "owned", {}), back.get_value("skins", "worn", {}))
	_say("save", "owned comes back", float(n), float(Skins.count()))
	_say("save", "the free ones are not in the file", float(Skins.LIST.size() - FIRST.split(" ").size()), float(pack.owned.size()))
	_yes("save", "worn comes back", Skins.worn(Skins.FACE) == &"face_shades" and Skins.worn(Skins.SHOES) == &"shoes_shark" and Skins.worn(Skins.TRAIL) == &"")
	# a save of before 0.14 names the free ones: read, worn, not written again
	Skins.unpack({"face_smile": true, "body_sky": true}, {"face": "face_smile", "body": "body_sky"})
	_yes("save", "an old save: he still wears them", Skins.worn(Skins.FACE) == &"face_smile" and Skins.worn(Skins.BODY) == &"body_sky" and Skins.pack().owned.is_empty())
	# a skin of a newer version of the game is kept, not worn and not counted
	Skins.unpack({"face_cat": true, "face_future": true}, {"face": "face_future"})
	_yes("save", "an unknown skin stays in the file", Skins.pack().owned.has("face_future") and Skins.pack().owned.size() == 2)
	_yes("save", "... and is not worn and not counted", Skins.worn(Skins.FACE) == &"" and not Skins.owns(&"face_future") and Skins.count() == FIRST.split(" ").size() + 1)
	# damaged files
	var bad: Array = [[null, null], [3, "x"], [[], []], [{1: true, "face_cat": "yes", &"face_skull": 1}, {"face": 7, "shoes": [], "body": null}],
		[{"face_cat": false}, {"face": "face_cat"}], [{"face_cat": true}, {"shoes": "face_cat"}], [{}, {"trail": "trail_duck"}]]
	for i in bad.size():
		Skins.unpack(bad[i][0], bad[i][1])
		var worn := 0
		for s in Skins.SLOTS:
			worn += 1 if Skins.worn(s) != &"" else 0
		_say("save", "damaged file %d: nothing worn" % i, 0.0, float(worn))
		_say("save", "damaged file %d: only what is truly owned" % i, 1.0 if i == 5 else 0.0, float(Skins.pack().owned.size()))
	_file()


## The file on the disk, under a name of its own: it is whole or it does not count, and the one before it is kept.
func _file() -> void:
	const AT := "user://skins_check.cfg"
	var dir := DirAccess.open("user://")
	var cf := ConfigFile.new()
	for n in [1, 2]:
		cf.set_value("file", "v", 3)
		cf.set_value("skins", "n", n)
		cf.set_value("end", "whole", true)
		_yes("save", "file %d is written" % n, Save._save(cf, AT, n == 2))
	var a := ConfigFile.new()
	var b := ConfigFile.new()
	_yes("save", "the newer file is whole", Save._read(a, AT) and int(a.get_value("skins", "n", 0)) == 2)
	_yes("save", "the one before it is kept", Save._read(b, AT + Save.BAK) and int(b.get_value("skins", "n", 0)) == 1)
	var text := FileAccess.get_file_as_string(AT)
	for cut in text.length() - 1:
		var f := FileAccess.open(AT, FileAccess.WRITE)
		f.store_string(text.left(cut))
		f.close()
		var c := ConfigFile.new()
		_yes("save", "cut off after %d signs it does not count" % cut, not Save._read(c, AT))
	# a block of nothing in the middle of it, as a phone that lost its power leaves it
	var whole := text.to_utf8_buffer()
	for at in whole.size():
		var hurt := whole.duplicate()
		for i in range(at, mini(at + 16, whole.size())):
			hurt[i] = 0
		var f := FileAccess.open(AT, FileAccess.WRITE)
		f.store_buffer(hurt)
		f.close()
		_yes("save", "a hole at %d: it does not count" % at, not Save._read(ConfigFile.new(), AT))
	# one from before the sum was written with it
	var old := FileAccess.open(AT, FileAccess.WRITE)
	old.store_string(text.left(text.find("[sum]")).replace("v=3", "v=2"))
	old.close()
	_yes("save", "an older build's file has no sum and counts", Save._read(a, AT) and int(a.get_value("skins", "n", 0)) == 2)
	# a write that is not possible leaves what is there alone and says so
	cf.set_value("skins", "n", 3)
	_yes("save", "both are whole again", Save._save(cf, AT) and Save._save(cf, AT, true))
	var was := FileAccess.get_file_as_string(AT)
	cf.set_value("skins", "n", 4)
	dir.make_dir_recursive("skins_check.cfg.tmp/in_the_way")
	_yes("save", "a write that cannot be made says so", not Save._save(cf, AT, true))
	_yes("save", "... and the file is as it was", FileAccess.get_file_as_string(AT) == was)
	dir.remove("skins_check.cfg.tmp/in_the_way")
	dir.remove("skins_check.cfg.tmp")
	_yes("save", "... and it can be made later", Save._save(cf, AT, true) and Save._read(a, AT) and int(a.get_value("skins", "n", 0)) == 4)
	if FileAccess.file_exists("/dev/full"):
		_yes("save", "a full disk is noticed", not Save._put(cf, "/dev/full"))
	for f: String in [AT, AT + Save.BAK, AT + ".tmp"]:
		if FileAccess.file_exists(f):
			dir.remove(f.get_file())


# --- the wardrobe ---------------------------------------------------------------------------------------------------------

func _page() -> void:
	if G.ui == null:
		_yes("page", "there is a page", false)
		return
	_account([&"face_cat", &"shoes_shark"], false)
	Skins.wear(Skins.FACE, &"face_smile")
	G.ui.open_skins()
	var page: UiScreen = G.ui.screen
	await get_tree().process_frame
	for s in Skins.SLOTS:
		page.pressed_button(StringName("tab%d" % s))
		var of := Skins.of(s)
		_say("page", "%s: a tile for every skin, and one for nothing" % Skins.SLOT_NAME[s], float(of.size()), float(page._tiles.size()))
		for ti: Object in page._tiles:
			_yes("page", "%s: its words stay in the tile (%.0f and %.0f of %.0f px)" % [ti.id, ti.w, ti.sub_w, ti.r.size.x], ti.w <= ti.r.size.x - 8.0 and ti.sub_w <= ti.r.size.x - 8.0)
		page._sheet.at(1.0e6)
		_yes("page", "%s: the last tile can be drawn into sight" % Skins.SLOT_NAME[s], page._tiles[-1].r.end.y - page._sheet.x <= page._sheet.size.y + 0.5)
		var before := Skins.worn(s)
		for id in of:
			page._choose(id)
			_yes("page", "%s: he tries it on, and it is not his for that" % id, page._dress.get(Skins.SLOT_ID[s]) == id and Skins.worn(s) == before)
			var b: UiKit.Btn = page._b_act
			if id == before:
				_yes("page", "%s: 사용 중, nothing to press" % id, b.label == "사용 중" and not b.enabled)
			elif Skins.owns(id):
				_yes("page", "%s: his: 입기 (or 벗기)" % id, b.label == ("입기" if id != &"" else "벗기") and b.enabled)
			elif Skins.from_of(id) == &"shop":
				var p: Dictionary = page._price(id)
				_yes("page", "%s: its price on the button" % id, b.label == "" and b.enabled and int(p.n) > 0 and page._cost == p)
			else:
				_yes("page", "%s: where it comes from, nothing to press (%s)" % [id, b.label], b.label == Skins.where(id) and not b.enabled)
			if not b.enabled:
				page._act()                    # (even if a press came through)
			_yes("page", "%s: nothing was given" % id, Skins.owns(id) == (Skins.from_of(id) == &"free" or id in [&"face_cat", &"shoes_shark"]))
	# puts on what is his, takes it off again
	page.pressed_button(&"tab0")
	page._choose(&"face_cat")
	page.pressed_button(&"act")
	_yes("page", "입기 puts it on", Skins.worn(Skins.FACE) == &"face_cat" and page._b_act.label == "사용 중")
	page._choose(&"")
	page.pressed_button(&"act")
	_yes("page", "벗기 takes it off", Skins.worn(Skins.FACE) == &"")
	# only what he owns
	page.pressed_button(&"mine")
	_say("page", "내 것만: what he owns, and nothing on", float(Skins.owned_of(Skins.FACE) + 1), float(page._tiles.size()))
	page.pressed_button(&"mine")
	_say("page", "... and all of them again", float(Skins.of(Skins.FACE).size()), float(page._tiles.size()))
	# a tap is a tap and a drag is a drag
	page._sheet.to_top()
	var at: Vector2 = page._sheet.position + page._tiles[2].r.get_center()
	page.lock_until = 0.0
	page.touch(0, at, true)
	page.touch(0, at, false)
	_yes("page", "a tap on a tile chooses it", page._pick == page._tiles[2].id)
	page.touch(0, at, true)
	for i in 8:
		page.drag(0, at - Vector2(0.0, 16.0 * float(i + 1)))
	page.touch(0, at - Vector2(0.0, 128.0), false)
	_yes("page", "a drag moves the sheet and chooses nothing", page._pick == page._tiles[2].id and page._sheet.x > 60.0)
	await _buy(page)
	_yes("page", "what was only tried on is not his when the page closes", not Skins.owns(&"face_gush"))
	G.ui.close_screen()
	G.world.paused = false


## Too little money buys nothing and says so, enough is asked first, buys it once and puts it on.
func _buy(page: UiScreen) -> void:
	for id: StringName in [&"face_mustache", &"face_pixel"]:
		page._choose(id)
		var p: Dictionary = page._price(id)
		Acct.give(p.cur, -Acct.have(p.cur))
		page._act()
		_yes("page", "%s: without money he is told so" % id, not Skins.owns(id) and page.over is BuySheet and String((page.over as BuySheet)._a.title).ends_with("모자랍니다"))
		page.over.pressed_button(&"no")
		Acct.give(p.cur, int(p.n) + 5)
		page._act()
		_yes("page", "%s: it asks" % id, not Skins.owns(id) and page.over is BuySheet and (page.over as BuySheet)._a.get("skin") == id)
		page.over.pressed_button(&"no")
		_yes("page", "%s: no: nothing is spent" % id, not Skins.owns(id) and Acct.have(p.cur) == int(p.n) + 5 and page.over == null)
		page._act()
		page.over.pressed_button(&"yes")
		_yes("page", "%s: bought, and on him" % id, Skins.owns(id) and Skins.worn(Skins.FACE) == id and page._b_act.label == "사용 중")
		_say("page", "%s: paid once" % id, 5.0, float(Acct.have(p.cur)))
		await get_tree().process_frame


# --- the trail ------------------------------------------------------------------------------------------------------

func _trail() -> void:
	var dt := 1.0 / 60.0
	var j := Rig.Joints.new()
	var pose := Rig.new_pose()
	var job := JobDB.create(&"novice")
	for id in Skins.of(Skins.TRAIL):
		if id == &"":
			continue
		var tr := WalkTrail.new(id)
		var dice := G.rng.state
		var x := 0.0
		var seen := false
		for i in 240:
			x += 250.0 * dt
			job.run_pose(null, pose, x * Player.RUN_PHASE_PER_PX)
			Rig.solve(pose, j)
			tr.tick(dt, Vector2(x, 0.0), j, 0.0, 1.0, 1.0, Vector2(250.0, 0.0), true)
			seen = seen or tr.alive()
		_yes("trail", "%s: something is left behind him" % id, seen)
		_yes("trail", "%s: the dice of the fight are not touched" % id, G.rng.state == dice)
		for i in 180:
			tr.tick(dt, Vector2(x, 0.0), j, 0.0, 1.0, 1.0, Vector2.ZERO, true)
		_yes("trail", "%s: three seconds after he stopped nothing is left" % id, not tr.alive())
		for i in 240:
			tr.tick(dt, Vector2(x + float(i) * 4.0, 0.0), j, 0.0, 1.0, 1.0, Vector2(250.0, 0.0), false)
		_yes("trail", "%s: nothing while he is not to be seen" % id, not tr.alive())
		for i in 60:
			x += 250.0 * dt
			job.run_pose(null, pose, x * Player.RUN_PHASE_PER_PX)
			Rig.solve(pose, j)
			tr.tick(dt, Vector2(x, 0.0), j, 0.0, 1.0, 1.0, Vector2(250.0, 0.0), true)
		tr.clear()
		_yes("trail", "%s: cleared" % id, not tr.alive())


## The run ends: nothing he left behind stands beside the fallen man. (Last of all: he is dead after it.)
func _death() -> void:
	_account(_all_ids())
	Skins.wear(Skins.TRAIL, &"trail_duck")
	G.args["skins"] = "trail_duck"            # (a run without a screen leaves no trail unless it is asked to)
	_d.phase = Director.Phase.IDLE
	_p.input_locked = true
	for i in 60:
		_p.position.x += 4.0
		_p.vel = Vector2(250.0, 0.0)
		_p.job.run_pose(_p, _p.pose, _p.position.x * Player.RUN_PHASE_PER_PX)
		Rig.solve(_p.pose, _p.j)
		_p._trail_tick(1.0 / 60.0, 250.0)
	_yes("death", "a trail lies behind him", _p._trail != null and _p._trail.trail.alive())
	_p.invuln_until = 0.0
	_p.mercy_until = 0.0
	_w.hurt_player(1.0e6, _p.position + Vector2(60.0, 0.0))
	_yes("death", "he is dead", _p.dead)
	_yes("death", "and the floor is clean", not _p._trail.trail.alive())


# --- the pictures ------------------------------------------------------------------------------------------------------

func _draw_all() -> void:
	G.world.paused = true                    # (alone, this row runs over a living fight: its dice roll)
	var easel := Easel.new()
	easel.material = Ink.mat()
	add_child(easel)
	var jobs: Array[StringName] = [&"novice"]
	jobs.append_array(JobDB.playable())
	var dice := G.rng.state
	var n := 0
	var turn := 0
	for id in jobs:
		var job := JobDB.create(id)
		for awake: bool in [false, true]:
			if awake:
				if id == &"novice":
					continue
				CardArt.wake(job)
			# (the first man wears every skin there is; the others go on through the same row, four outfits each)
			for k in 20 if id == &"novice" else 4:
				var worn: Array[StringName] = [&"", &"", &"", &""]
				for s in Skins.SLOTS:
					worn[s] = Skins.of(s)[1 + turn % (Skins.of(s).size() - 1)]
				turn += 1
				var d := SkinLook.Dress.new(worn)
				for mood: int in [SkinLook.CALM, SkinLook.HURT, SkinLook.FALLEN]:
					var j := Rig.Joints.new()
					var pose := Rig.new_pose()
					if mood == SkinLook.FALLEN:
						Rig.sample(Player.DEATH, 1.0, pose)
					elif mood == SkinLook.HURT:
						job.run_pose(null, pose, 1.1 * float(k))
					else:
						job.idle_pose(null, pose, 0.7 * float(k))
					Rig.solve(pose, j)
					var t := -1.0 if k == 0 else 1.37 * float(k)
					easel.what = func(ci: CanvasItem) -> void:
						job.draw_back(ci, j)
						SkinLook.hero(ci, job, j, d, Pal.MID if mood == SkinLook.HURT else SkinLook.NONE, mood, t, 1.0)
						job.draw_front(ci, j)
					easel.queue_redraw()
					await get_tree().process_frame
					n += 1
	easel.what = func(ci: CanvasItem) -> void:
		for r in Skins.LIST:
			var box := Rect2(20.0, 20.0, 120.0, 120.0)
			match int(r.slot):
				Skins.FACE: SkinFaces.icon(ci, r.id, box, 1.0)
				Skins.SHOES: SkinShoes.icon(ci, r.id, box, 1.0)
				Skins.TRAIL: WalkTrail.icon(ci, r.id, box, 1.0)
	easel.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_yes("draw", "everything was drawn (%d of %d)" % [easel.drawn, n + 1], easel.drawn >= n + 1)
	_yes("draw", "the dice of the fight are not touched", G.rng.state == dice)
	easel.queue_free()
	G.world.paused = false


# --- the finished pictures (--gfx) ------------------------------------------------------------------------------------------

const SHOT := Vector2i(330, 330)           # a man at the size he has on a phone 1080 px wide, with room for a trail
const APART := 24                          # px two pictures must differ in, at least (a face is about 700 px in all)

## Draws `what` once and reads it back.
func _shoot(vp: SubViewport, easel: Easel, what: Callable) -> Image:
	easel.what = what
	for i in 40:                           # (a book of drawings that is still being read leaves its drawing out)
		Brush.missed = false
		easel.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not Brush.missed:
			break
	return vp.get_texture().get_image()


## In how many px two pictures are clearly not the same. (120 of 765: two plain colours that nobody mixes up, the navy and the
## sky blue, are 147 apart.)
func _apart(a: Image, b: Image) -> int:
	var x := a.get_data()
	var y := b.get_data()
	var n := 0
	for i in range(0, x.size(), 4):
		if absi(x[i] - y[i]) + absi(x[i + 1] - y[i + 1]) + absi(x[i + 2] - y[i + 2]) > 120:
			n += 1
	return n


func _red_px(a: Image) -> int:
	var x := a.get_data()
	var n := 0
	for i in range(0, x.size(), 4):
		if x[i] > 90 and x[i] - mini(x[i + 1], x[i + 2]) > 60 and _reddish(Color8(x[i], x[i + 1], x[i + 2])):
			n += 1
	return n


func _look() -> void:
	var vp := SubViewport.new()
	vp.size = SHOT
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var bg := ColorRect.new()
	bg.size = Vector2(SHOT)
	bg.color = Color.WHITE
	vp.add_child(bg)
	var easel := Easel.new()
	easel.material = Ink.mat()
	vp.add_child(easel)
	var job := JobDB.create(&"novice")
	var dt := 1.0 / 60.0
	var nearest := {}
	for s in Skins.SLOTS:
		var men: Array[Image] = []
		var tiles: Array[Image] = []
		var of := Skins.of(s)
		for id in of:
			var on: Array[StringName] = [&"", &"", &"", &""]
			on[s] = id
			var d := SkinLook.Dress.new(on)
			var j := Rig.Joints.new()
			var pose := Rig.new_pose()
			var x := 0.0
			var tr := WalkTrail.new(id) if s == Skins.TRAIL and id != &"" else null
			seed(1)
			G.rng_fx.seed = 1
			for i in 100:
				x += 250.0 * dt
				job.run_pose(null, pose, x * Player.RUN_PHASE_PER_PX)
				Rig.solve(pose, j)
				if tr != null:
					tr.tick(dt, Vector2(x, 0.0), j, 0.0, 1.0, 1.0, Vector2(250.0, 0.0), true)
			var man := func(ci: CanvasItem) -> void:
				var at := Vector2(230.0, 250.0)
				if tr != null:
					tr.paint(ci, at - Vector2(x, 0.0) * 1.5, 1.5)
				ci.draw_set_transform(at, 0.0, Vector2(1.5, 1.5))
				SkinLook.hero(ci, job, j, d, SkinLook.NONE, SkinLook.CALM, 1.0, 1.0)
			men.append(await _shoot(vp, easel, man))
			var tile := func(ci: CanvasItem) -> void:
				ci.draw_set_transform(Vector2.ZERO)
				var box := Rect2(80.0, 80.0, 132.0, 132.0)
				match s:
					Skins.FACE: SkinFaces.icon(ci, id, box, -1.0)
					Skins.SHOES: if id != &"": SkinShoes.icon(ci, id, box, -1.0)
					Skins.TRAIL: if id != &"": WalkTrail.icon(ci, id, box, -1.0)
			tiles.append(await _shoot(vp, easel, tile))
			_say("look", "%s: none of the enemies' red on him" % id, 0.0, float(_red_px(men[-1])), 3.0)
			_say("look", "%s: none on its tile" % id, 0.0, float(_red_px(tiles[-1])), 3.0)
		for how: Array in [["on him", men], ["on its tile", tiles]]:
			if s == Skins.BODY and how[0] == "on its tile":
				continue                   # (there he himself is the picture)
			var pics: Array[Image] = how[1]
			var least := [1 << 30, ""]
			for a in pics.size():
				for b in a:
					var n := _apart(pics[a], pics[b])
					if n < int(least[0]):
						least = [n, "%s / %s" % [of[b] if of[b] != &"" else &"(nothing)", of[a]]]
					_yes("look", "%s and %s %s: two pictures (%d px apart)" % [of[b], of[a], how[0], n], n >= APART)
			nearest["%s %s" % [Skins.SLOT_ID[s], how[0]]] = least
	for k: String in nearest:
		print("LOOK %s: the two most alike are %s, %d px apart" % [k, nearest[k][1], nearest[k][0]])
	vp.queue_free()
