class_name Skins
## 꾸미기: what the player puts on the hero. A LOOK AND NOTHING ELSE: no skin changes a number of the fight, whatever its
## grade (the founder, 2026-12-28; tools: skins_check compares the whole stat sheet with and without).
##
## Four places on him, one skin each: his face, his shoes, his body, what he leaves behind as he walks. The job still
## brings only its hat and its weapon; everything here goes with every job.
##
## A NEW SKIN: one row in LIST, its drawing in the file of its place (SkinFaces, SkinShoes, SkinBody, WalkTrail).
## Ids are kept in the player's save: never rename one.
##
## HOW THEY ARE GOT ("from"):
##   &"free"     everybody has it from the first start: owns() is true, nothing of it stands in the save
##   &"shop"     bought with coins or gems (src/meta/shop.gd knows the price)
##   &"quest"    a reward for a quest
##   &"season"   a reward of a season ("season": 1 .. SEASONS, six skins each; the last of them is the 프리즘 at its end)
## Whoever hands one out calls take(): it is the one door, whatever was paid.

enum { FACE, SHOES, BODY, TRAIL }

const SLOTS := 4
const SLOT_ID: Array[String] = ["face", "shoes", "body", "trail"]         # (their names in the save)
const SLOT_NAME: Array[String] = ["얼굴", "신발", "몸", "잔상"]
const SEASONS := 3
const FROM: Array[StringName] = [&"free", &"shop", &"quest", &"season"]

const LIST: Array[Dictionary] = [
	{"id": &"face_smile", "slot": FACE, "grade": Rarity.COMMON, "name": "웃는 얼굴", "from": &"free"},
	{"id": &"face_sleepy", "slot": FACE, "grade": Rarity.COMMON, "name": "졸린 얼굴", "from": &"free"},
	{"id": &"face_mustache", "slot": FACE, "grade": Rarity.COMMON, "name": "콧수염", "from": &"shop"},
	{"id": &"face_tear", "slot": FACE, "grade": Rarity.COMMON, "name": "우는 얼굴", "from": &"season", "season": 3},
	{"id": &"face_tongue", "slot": FACE, "grade": Rarity.COMMON, "name": "메롱", "from": &"shop"},
	{"id": &"face_plaster", "slot": FACE, "grade": Rarity.COMMON, "name": "반창고", "from": &"shop"},
	{"id": &"face_angry", "slot": FACE, "grade": Rarity.RARE, "name": "화난 얼굴", "from": &"free"},
	{"id": &"face_glasses", "slot": FACE, "grade": Rarity.RARE, "name": "동그란 안경", "from": &"free"},
	{"id": &"face_heart", "slot": FACE, "grade": Rarity.RARE, "name": "하트 눈", "from": &"shop"},
	{"id": &"face_cat", "slot": FACE, "grade": Rarity.RARE, "name": "고양이 얼굴", "from": &"shop"},
	{"id": &"face_patch", "slot": FACE, "grade": Rarity.RARE, "name": "안대", "from": &"quest"},
	{"id": &"face_lolly", "slot": FACE, "grade": Rarity.RARE, "name": "막대 사탕", "from": &"season", "season": 2},
	{"id": &"face_shades", "slot": FACE, "grade": Rarity.EPIC, "name": "선글라스", "from": &"free"},
	{"id": &"face_groucho", "slot": FACE, "grade": Rarity.EPIC, "name": "코주부 안경", "from": &"shop"},
	{"id": &"face_pixel", "slot": FACE, "grade": Rarity.EPIC, "name": "네모 선글라스", "from": &"shop"},
	{"id": &"face_beard", "slot": FACE, "grade": Rarity.EPIC, "name": "흰 수염", "from": &"season", "season": 1},
	{"id": &"face_skull", "slot": FACE, "grade": Rarity.EPIC, "name": "해골 얼굴", "from": &"season", "season": 3},
	{"id": &"face_glow", "slot": FACE, "grade": Rarity.PRISM, "name": "빛나는 눈", "from": &"free"},
	{"id": &"face_screen", "slot": FACE, "grade": Rarity.PRISM, "name": "전광판 얼굴", "from": &"shop"},
	{"id": &"face_gush", "slot": FACE, "grade": Rarity.PRISM, "name": "무지개 뿜기", "from": &"shop"},
	{"id": &"shoes_sneaker", "slot": SHOES, "grade": Rarity.COMMON, "name": "운동화", "from": &"free"},
	{"id": &"shoes_rain", "slot": SHOES, "grade": Rarity.COMMON, "name": "장화", "from": &"free"},
	{"id": &"shoes_sock", "slot": SHOES, "grade": Rarity.COMMON, "name": "구멍 난 양말", "from": &"shop"},
	{"id": &"shoes_gomusin", "slot": SHOES, "grade": Rarity.COMMON, "name": "고무신", "from": &"season", "season": 2},
	{"id": &"shoes_slide", "slot": SHOES, "grade": Rarity.RARE, "name": "욕실 슬리퍼", "from": &"free"},
	{"id": &"shoes_bunny", "slot": SHOES, "grade": Rarity.RARE, "name": "토끼 슬리퍼", "from": &"free"},
	{"id": &"shoes_heel", "slot": SHOES, "grade": Rarity.RARE, "name": "하이힐", "from": &"shop"},
	{"id": &"shoes_flipper", "slot": SHOES, "grade": Rarity.RARE, "name": "오리발", "from": &"shop"},
	{"id": &"shoes_tissue", "slot": SHOES, "grade": Rarity.RARE, "name": "휴지 상자", "from": &"shop"},
	{"id": &"shoes_cleats", "slot": SHOES, "grade": Rarity.RARE, "name": "축구화", "from": &"quest"},
	{"id": &"shoes_roller", "slot": SHOES, "grade": Rarity.EPIC, "name": "롤러스케이트", "from": &"free"},
	{"id": &"shoes_spring", "slot": SHOES, "grade": Rarity.EPIC, "name": "용수철 신발", "from": &"shop"},
	{"id": &"shoes_shark", "slot": SHOES, "grade": Rarity.EPIC, "name": "상어 슬리퍼", "from": &"quest"},
	{"id": &"shoes_ice", "slot": SHOES, "grade": Rarity.EPIC, "name": "스케이트", "from": &"season", "season": 1},
	{"id": &"shoes_monster", "slot": SHOES, "grade": Rarity.EPIC, "name": "괴물 발", "from": &"season", "season": 3},
	{"id": &"shoes_wing", "slot": SHOES, "grade": Rarity.PRISM, "name": "날개 신발", "from": &"free"},
	{"id": &"shoes_rocket", "slot": SHOES, "grade": Rarity.PRISM, "name": "로켓 신발", "from": &"shop"},
	{"id": &"shoes_cloud", "slot": SHOES, "grade": Rarity.PRISM, "name": "구름 신발", "from": &"shop"},
	{"id": &"body_navy", "slot": BODY, "grade": Rarity.COMMON, "name": "남색", "from": &"free"},
	{"id": &"body_green", "slot": BODY, "grade": Rarity.COMMON, "name": "초록", "from": &"free"},
	{"id": &"body_dots", "slot": BODY, "grade": Rarity.COMMON, "name": "물방울무늬", "from": &"shop"},
	{"id": &"body_stripe", "slot": BODY, "grade": Rarity.COMMON, "name": "줄무늬 내복", "from": &"season", "season": 1},
	{"id": &"body_sky", "slot": BODY, "grade": Rarity.RARE, "name": "하늘색", "from": &"free"},
	{"id": &"body_violet", "slot": BODY, "grade": Rarity.RARE, "name": "보라", "from": &"free"},
	{"id": &"body_jeans", "slot": BODY, "grade": Rarity.RARE, "name": "흰 티 청바지", "from": &"shop"},
	{"id": &"body_melon", "slot": BODY, "grade": Rarity.RARE, "name": "수박", "from": &"shop"},
	{"id": &"body_zebra", "slot": BODY, "grade": Rarity.RARE, "name": "얼룩말", "from": &"quest"},
	{"id": &"body_bamboo", "slot": BODY, "grade": Rarity.RARE, "name": "대나무", "from": &"season", "season": 2},
	{"id": &"body_white", "slot": BODY, "grade": Rarity.EPIC, "name": "하양", "from": &"free"},
	{"id": &"body_ink", "slot": BODY, "grade": Rarity.EPIC, "name": "뚝뚝 먹물", "from": &"shop"},
	{"id": &"body_volt", "slot": BODY, "grade": Rarity.EPIC, "name": "흐르는 빛", "from": &"shop"},
	{"id": &"body_bone", "slot": BODY, "grade": Rarity.EPIC, "name": "뼈다귀", "from": &"season", "season": 3},
	{"id": &"body_gold", "slot": BODY, "grade": Rarity.EPIC, "name": "황금", "from": &"season", "season": 1},
	{"id": &"body_rainbow", "slot": BODY, "grade": Rarity.PRISM, "name": "무지개", "from": &"free"},
	{"id": &"body_galaxy", "slot": BODY, "grade": Rarity.PRISM, "name": "밤하늘", "from": &"shop"},
	{"id": &"body_flame", "slot": BODY, "grade": Rarity.PRISM, "name": "푸른 불꽃", "from": &"season", "season": 3},
	{"id": &"trail_shadow", "slot": TRAIL, "grade": Rarity.COMMON, "name": "그림자", "from": &"free"},
	{"id": &"trail_paw", "slot": TRAIL, "grade": Rarity.COMMON, "name": "고양이 발자국", "from": &"free"},
	{"id": &"trail_dust", "slot": TRAIL, "grade": Rarity.COMMON, "name": "흙먼지", "from": &"shop"},
	{"id": &"trail_note", "slot": TRAIL, "grade": Rarity.COMMON, "name": "음표", "from": &"shop"},
	{"id": &"trail_leaf", "slot": TRAIL, "grade": Rarity.RARE, "name": "나뭇잎", "from": &"free"},
	{"id": &"trail_splash", "slot": TRAIL, "grade": Rarity.RARE, "name": "물방울", "from": &"free"},
	{"id": &"trail_bubble", "slot": TRAIL, "grade": Rarity.RARE, "name": "비눗방울", "from": &"shop"},
	{"id": &"trail_heart", "slot": TRAIL, "grade": Rarity.RARE, "name": "하트", "from": &"quest"},
	{"id": &"trail_snow", "slot": TRAIL, "grade": Rarity.RARE, "name": "눈송이", "from": &"season", "season": 1},
	{"id": &"trail_petal", "slot": TRAIL, "grade": Rarity.RARE, "name": "꽃잎", "from": &"season", "season": 2},
	{"id": &"trail_bolt", "slot": TRAIL, "grade": Rarity.EPIC, "name": "번개", "from": &"free"},
	{"id": &"trail_brush", "slot": TRAIL, "grade": Rarity.EPIC, "name": "붓자국", "from": &"shop"},
	{"id": &"trail_cash", "slot": TRAIL, "grade": Rarity.EPIC, "name": "지폐", "from": &"quest"},
	{"id": &"trail_plane", "slot": TRAIL, "grade": Rarity.EPIC, "name": "종이비행기", "from": &"season", "season": 2},
	{"id": &"trail_wisp", "slot": TRAIL, "grade": Rarity.EPIC, "name": "도깨비불", "from": &"season", "season": 3},
	{"id": &"trail_rainbow", "slot": TRAIL, "grade": Rarity.PRISM, "name": "무지개 잔상", "from": &"free"},
	{"id": &"trail_firework", "slot": TRAIL, "grade": Rarity.PRISM, "name": "폭죽", "from": &"season", "season": 1},
	{"id": &"trail_duck", "slot": TRAIL, "grade": Rarity.PRISM, "name": "새끼 오리", "from": &"season", "season": 2},
]

static var _row: Dictionary = {}             # id -> its row of LIST
static var _owned: Dictionary = {}           # id -> true (the free ones do not stand in it)
static var turn: int = 0                     # goes up whenever that changes: who works something out from it knows when it is stale
static var _worn: Array[StringName] = [&"", &"", &"", &""]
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


## How it is got (see FROM). Nothing on = free.
static func from_of(id: StringName) -> StringName:
	return row(id).get("from", &"free")


## Which season gives it (0 = none).
static func season_of(id: StringName) -> int:
	return int(row(id).get("season", 0))


## What season `n` gives, in the order it gives them: the plain ones first, its 프리즘 last.
static func season_skins(n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for g in Rarity.COUNT:
		for r in LIST:
			if r.from == &"season" and int(r.season) == n and int(r.grade) == g:
				out.append(r.id)
	return out


## Where he gets it, in words.
static func where(id: StringName) -> String:
	match from_of(id):
		&"shop": return "상점에서"
		&"quest": return "업적 보상"
		&"season": return "시즌 %d 보상" % season_of(id)
	return "처음부터 있음"


# --- the account ----------------------------------------------------------------------------------------

static func owns(id: StringName) -> bool:
	return from_of(id) == &"free" and (id == &"" or not row(id).is_empty()) or _owned.has(id)


## How many skins the account owns in all, the free ones too.
static func count() -> int:
	var n := 0
	for s in SLOTS:
		n += owned_of(s)
	return n


## ... and of one place.
static func owned_of(slot: int) -> int:
	var n := 0
	for r in LIST:
		n += 1 if int(r.slot) == slot and owns(r.id) else 0
	return n


static func worn(slot: int) -> StringName:
	return _worn[slot]


## The skin becomes the account's (bought, earned, given: every way ends here), and he puts it on unless `put_on` is false.
## False = there is no such skin, or it was owned already. It is kept with the next write: whoever sells or gives it writes once,
## when all that belongs to it is done (a file written in between would hold the one half of it only).
static func take(id: StringName, put_on: bool = true) -> bool:
	if row(id).is_empty() or owns(id):
		return false
	_owned[id] = true
	turn += 1
	if put_on:
		_put(int(row(id).slot), id)
	Save.soil()
	return true


## Put a skin on; &"" bares the place. Only what the account owns.
static func wear(slot: int, id: StringName) -> void:
	if not owns(id) or (id != &"" and int(row(id).slot) != slot) or _worn[slot] == id:
		return
	_put(slot, id)
	Save.write()


static func _put(slot: int, id: StringName) -> void:
	_worn[slot] = id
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


## Read back what pack() made. Anything damaged is left out, never trusted. (A save of before 0.14 names the free ones as
## owned: they are everybody's now and are not written again.)
static func unpack(own: Variant, on: Variant) -> void:
	_owned = {}
	turn += 1
	_foreign.clear()
	_worn = [&"", &"", &"", &""]
	if own is Dictionary:
		for k: Variant in own:
			if not (k is String or k is StringName) or not (own[k] is bool) or not own[k]:
				continue
			if row(StringName(k)).is_empty():
				_foreign.append(String(k))
			elif not owns(StringName(k)):
				_owned[StringName(k)] = true
	if on is Dictionary:
		for s in SLOTS:
			var v: Variant = on.get(SLOT_ID[s], "")
			if (v is String or v is StringName) and String(v) != "":
				var id := StringName(v)
				if not row(id).is_empty() and owns(id) and int(row(id).slot) == s:
					_worn[s] = id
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
