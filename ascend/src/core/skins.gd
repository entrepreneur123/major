class_name Skins
## 꾸미기: what the player puts on the hero, and the ACCOUNT SPEC the skins bring.
##
## Four places on him, one skin each: his face, his shoes, the colour of his body, what he leaves behind as he
## walks. The job still brings only its hat and its weapon; everything here goes with every job.
##
## THE ACCOUNT SPEC. The skins he WEARS add their numbers, the others in the wardrobe add nothing. What a skin
## gives hangs on its grade alone (GIVES): two skins of one grade give exactly the same, a face as much as shoes, so
## nobody has to wear a look he does not like to be strong. The sum of the four places is laid on the hero the
## moment a run begins (Director._reset), before he has a job, and stays for the whole run: it is a plus on top of
## whatever job is chosen. No skin heals.
##
## A NEW SKIN: one row in LIST, its drawing in the file of its place (SkinFaces, SkinShoes, SkinLook.BODY,
## WalkTrail). Ids are kept in the player's save: never rename one.
##
## HOW THEY ARE GOT. They will be sold; there is no shop yet. Until there is, FREE lets the wardrobe hand them
## out, and take() is the one door every way of getting one goes through.

enum { FACE, SHOES, BODY, TRAIL }

const SLOTS := 4
const SLOT_ID: Array[String] = ["face", "shoes", "body", "trail"]         # (their names in the save)
const SLOT_NAME: Array[String] = ["얼굴", "신발", "몸 색", "잔상"]
const FREE := true                # no shop yet: the wardrobe gives them away

## The stats the skins bring, in the order they are listed.
const STATS: Array[StringName] = [&"aspd", &"crit", &"crit_dmg", &"move"]
## What ONE worn skin adds, by its grade (일반, 희귀, 영웅, 프리즘). Four 프리즘 skins on him are the most there is.
const GIVES: Array[Dictionary] = [
	{&"aspd": 0.01, &"crit": 0.01, &"crit_dmg": 0.02, &"move": 0.01},
	{&"aspd": 0.02, &"crit": 0.02, &"crit_dmg": 0.04, &"move": 0.02},
	{&"aspd": 0.03, &"crit": 0.03, &"crit_dmg": 0.06, &"move": 0.03},
	{&"aspd": 0.04, &"crit": 0.04, &"crit_dmg": 0.08, &"move": 0.04},
]
const MOD := &"account"           # the id of the spec's modifiers on the hero's stat sheet (their kind is "skin")

const LIST: Array[Dictionary] = [
	{"id": &"face_smile", "slot": FACE, "grade": Rarity.COMMON, "name": "웃는 얼굴"},
	{"id": &"face_sleepy", "slot": FACE, "grade": Rarity.COMMON, "name": "졸린 얼굴"},
	{"id": &"face_angry", "slot": FACE, "grade": Rarity.RARE, "name": "화난 얼굴"},
	{"id": &"face_glasses", "slot": FACE, "grade": Rarity.RARE, "name": "동그란 안경"},
	{"id": &"face_shades", "slot": FACE, "grade": Rarity.EPIC, "name": "선글라스"},
	{"id": &"face_glow", "slot": FACE, "grade": Rarity.PRISM, "name": "빛나는 눈"},
	{"id": &"shoes_sneaker", "slot": SHOES, "grade": Rarity.COMMON, "name": "운동화"},
	{"id": &"shoes_rain", "slot": SHOES, "grade": Rarity.COMMON, "name": "장화"},
	{"id": &"shoes_slide", "slot": SHOES, "grade": Rarity.RARE, "name": "욕실 슬리퍼"},
	{"id": &"shoes_bunny", "slot": SHOES, "grade": Rarity.RARE, "name": "토끼 슬리퍼"},
	{"id": &"shoes_roller", "slot": SHOES, "grade": Rarity.EPIC, "name": "롤러스케이트"},
	{"id": &"shoes_wing", "slot": SHOES, "grade": Rarity.PRISM, "name": "날개 신발"},
	{"id": &"body_navy", "slot": BODY, "grade": Rarity.COMMON, "name": "남색"},
	{"id": &"body_green", "slot": BODY, "grade": Rarity.COMMON, "name": "초록"},
	{"id": &"body_sky", "slot": BODY, "grade": Rarity.RARE, "name": "하늘색"},
	{"id": &"body_violet", "slot": BODY, "grade": Rarity.RARE, "name": "보라"},
	{"id": &"body_white", "slot": BODY, "grade": Rarity.EPIC, "name": "하양"},
	{"id": &"body_rainbow", "slot": BODY, "grade": Rarity.PRISM, "name": "무지개"},
	{"id": &"trail_shadow", "slot": TRAIL, "grade": Rarity.COMMON, "name": "그림자"},
	{"id": &"trail_paw", "slot": TRAIL, "grade": Rarity.COMMON, "name": "고양이 발자국"},
	{"id": &"trail_leaf", "slot": TRAIL, "grade": Rarity.RARE, "name": "나뭇잎"},
	{"id": &"trail_splash", "slot": TRAIL, "grade": Rarity.RARE, "name": "물방울"},
	{"id": &"trail_bolt", "slot": TRAIL, "grade": Rarity.EPIC, "name": "번개"},
	{"id": &"trail_rainbow", "slot": TRAIL, "grade": Rarity.PRISM, "name": "무지개 잔상"},
]

static var _row: Dictionary = {}             # id -> its row of LIST
static var _owned: Dictionary = {}           # id -> true
static var _worn: Array[StringName] = [&"", &"", &"", &""]
static var _spec: Dictionary = {}            # stat -> value (see spec)
static var _spec_ok: bool = false
static var _dress: SkinLook.Dress = null     # how he looks now (null = to be put together again)


# --- the list ------------------------------------------------------------------------------------------

static func row(id: StringName) -> Dictionary:
	if _row.is_empty():
		for r in LIST:
			_row[r.id] = r
	return _row.get(id, {})


## The skins of a place, plain first (&"" = nothing on), then in LIST's order (grade by grade).
static func of(slot: int) -> Array[StringName]:
	var out: Array[StringName] = [&""]
	for r in LIST:
		if int(r.slot) == slot:
			out.append(r.id)
	return out


static func name_of(id: StringName) -> String:
	return String(row(id).get("name", "기본"))


static func grade_of(id: StringName) -> int:
	return int(row(id).get("grade", Rarity.COMMON))


## What the skin adds while he wears it: {stat: value}. (Do not write into it.)
static func gives(id: StringName) -> Dictionary:
	return GIVES[grade_of(id)] if not row(id).is_empty() else {}


# --- the account ----------------------------------------------------------------------------------------

static func owns(id: StringName) -> bool:
	return id == &"" or _owned.has(id)


## How a skin is got: &"free", &"shop", &"quest", &"season".
static func from_of(id: StringName) -> StringName:
	return row(id).get("from", &"free")


## The skins of a season (Cal.season_set), the plainest first.
static func season_skins(n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for r in LIST:
		if from_of(r.id) == &"season" and int(r.get("season", 0)) == n:
			out.append(r.id)
	return out


## How many skins the account owns in all.
static func count() -> int:
	return _owned.size()


## How many skins of a place the account owns.
static func owned_of(slot: int) -> int:
	var n := 0
	for id: StringName in _owned:
		n += 1 if int(row(id).slot) == slot else 0
	return n


static func worn(slot: int) -> StringName:
	return _worn[slot]


static func worn_count() -> int:
	return SLOTS - _worn.count(&"")


## The account's spec: the sum of the skins he wears, stat by stat ({} = he wears none). (Do not write into it.)
static func spec() -> Dictionary:
	if not _spec_ok:
		_spec_ok = true
		_spec = {}
		for id in _worn:
			var g := gives(id)
			for k: StringName in g:
				_spec[k] = float(_spec.get(k, 0.0)) + float(g[k])
	return _spec


## Lay the account's spec on a fresh stat sheet.
static func apply(stats: Stats) -> void:
	var s := spec()
	for k: StringName in s:
		stats.add(MOD, k, float(s[k]), "skin")


## The skin becomes the account's (bought, given: every way ends here) and he puts it on. False = there is no
## such skin, or it was owned already. Whether it could also be stored says Save.stored: a purchase must not be
## closed with the store before that is true.
static func take(id: StringName, wear_it: bool = true) -> bool:
	if row(id).is_empty() or _owned.has(id):
		return false
	_owned[id] = true
	if wear_it:
		_put(int(row(id).slot), id)
	Save.write()
	return true


## Put a skin on; &"" bares the place. Only what the account owns.
static func wear(slot: int, id: StringName) -> void:
	if not owns(id) or (id != &"" and int(row(id).slot) != slot) or _worn[slot] == id:
		return
	_put(slot, id)
	Save.write()


static func _put(slot: int, id: StringName) -> void:
	_worn[slot] = id
	_spec_ok = false
	_dress = null


## How he looks with what he has on.
static func dress() -> SkinLook.Dress:
	if _dress == null:
		_dress = SkinLook.Dress.new(_worn)
	return _dress


# --- the save -------------------------------------------------------------------------------------------

## What Save stores. A skin this build does not know (an older app reading a newer save) stays in it.
static func pack() -> Dictionary:
	var own := {}
	for id: StringName in _owned:
		own[String(id)] = true
	for id: String in _foreign:
		own[id] = true
	var on := {}
	for s in SLOTS:
		if _worn[s] != &"":
			on[SLOT_ID[s]] = String(_worn[s])
	return {"owned": own, "worn": on}


static var _foreign: Array[String] = []


## Read back what pack() made. Anything damaged is left out, never trusted.
static func unpack(own: Variant, on: Variant) -> void:
	_owned = {}
	_foreign.clear()
	_worn = [&"", &"", &"", &""]
	if own is Dictionary:
		for k: Variant in own:
			if not (k is String or k is StringName) or not (own[k] is bool) or not own[k]:
				continue
			if row(StringName(k)).is_empty():
				_foreign.append(String(k))
			else:
				_owned[StringName(k)] = true
	if on is Dictionary:
		for s in SLOTS:
			var v: Variant = on.get(SLOT_ID[s], "")
			if (v is String or v is StringName) and String(v) != "":
				var id := StringName(v)
				if _owned.has(id) and int(row(id).slot) == s:
					_worn[s] = id
	_spec_ok = false
	_dress = null


## Dev: --skins=all (owns everything, wears the best of each place) or --skins=face_smile,shoes_wing (owns and wears these).
static func from_args(list: String) -> void:
	var own := {}
	var on := {}
	for r in LIST:
		if list == "all" or String(r.id) in list.split(","):
			own[String(r.id)] = true
			on[SLOT_ID[int(r.slot)]] = String(r.id)
	unpack(own, on)
