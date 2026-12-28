extends Formations
## LAND 1 — 골목 패거리: the gang of the alley, people and what hangs about with them. 50 stages (Formations has the words they are
## written in, and the rules they keep). A leader on every fifth; stage 30 is the gate to the next land, stage 50 the end of this one.


## `n` units along a spiral that winds outward from r0, `gap` px from one to the next, `turn` px wider every full turn.
static func _spiral(kind: StringName, n: int, cx: float, cy: float, r0: float, turn: float, gap: float, a0_deg: float, o: Dictionary = {}) -> Array:
	var out: Array = []
	var a := deg_to_rad(a0_deg)
	var r := r0
	for i in n:
		out += at(kind, cx + cos(a) * r, cy + sin(a) * r, o)
		var step := gap / r
		a += step
		r += turn * step / TAU
	return out


## `n` units on a slanting line centred on (cx, cy), each (dx, dy) from the one before it.
static func _slant(kind: StringName, n: int, cx: float, cy: float, dx: float, dy: float, o: Dictionary = {}) -> Array:
	var out: Array = []
	for i in n:
		var k := float(i) - float(n - 1) * 0.5
		out += at(kind, cx + k * dx, cy + k * dy, o)
	return out


static func stages() -> Array:
	return [
		# 1 — bowling pins: a wedge of blobs to try the new weapon on, a few from the sides, one more rank. Nothing to
		#     work out yet.
		S("꿀렁이 볼링 핀 — 새 무기로 쓸어 버려라", [
			W(STAND, wedge(SLIME, 4, 0, -90, 96, 88), {"left": 2, "time": 14.0}),
			W(SIDES, pair(SLIME, 235, -90) + pair(SLIME, 235, 50), {"left": 2, "time": 12.0}),
			W(TOP, row(SLIME, 5, -200, 110)),
		]),
		# 2 — 냄비머리 debut on a flight of stairs: the four of them arrive one after another, so each raised blade can be
		#     read on its own. Later two at once, then two behind a rank of blobs.
		S("냄비머리 계단 — 한 놈씩 온다, 칼을 치켜들면 한 걸음 물러나라", [
			W(STAND, at(GRUNT, -210, -40) + at(GRUNT, -70, -145) + at(GRUNT, 70, -250) + at(GRUNT, 210, -355), {"left": 2, "time": 16.0}),
			W(DROP, ring(SLIME, 5, 0, -150, 150), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -40) + pair(SLIME, 235, 80), {"left": 2, "time": 12.0}),
			W(TOP, row(GRUNT, 2, -310, 170) + row(SLIME, 2, -210, 130)),
		]),
		# 3 — 돌팔이 debut: one in each upstairs window and only three blobs in the yard. Which window first? Then one side
		#     at a time, a thrower behind his own little rank.
		S("창문마다 돌팔이 — 조준선이 굳으면 옆으로, 한쪽부터 잡아라", [
			W(STAND, pair(SLINGER, 190, -310) + wedge(SLIME, 2, 0, -90, 110, 90), {"left": 2, "time": 16.0}),
			W(TOP, row(GRUNT, 3, -220, 150), {"left": 2, "time": 14.0}),
			W(LEFT, at(SLINGER, -225, -270) + col(SLIME, 3, -235, -150, 100), {"left": 2, "time": 12.0}),
			W(RIGHT, at(SLINGER, 225, -270) + col(GRUNT, 2, 235, -120, 130), {"left": 2, "time": 14.0}),
			W(DROP, row(SLIME, 5, -130, 110)),
		]),
		# 4 — the narrow alley the land is named after: a wall of blades on either hand and a thrower at the far end. Take
		#     one wall before both have closed.
		S("좁은 골목 — 양쪽 벽이 닫히기 전에 한쪽부터", [
			W(STAND, col(GRUNT, 3, -135, -320, 110) + col(GRUNT, 3, 135, -320, 110) + at(SLINGER, 0, -385), {"left": 3, "time": 18.0}),
			W(LEFT, row(SLIME, 4, -110, 120), {"left": 2, "time": 12.0}),
			W(TOP, pair(SLINGER, 200, -330) + row(GRUNT, 2, -210, 130), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -110, 165), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -120)),
		]),
		# 5 — boss: the pressure cooker leads from the front, his gang behind him like flying geese. He bursts when he falls:
		#     hit him, then step away.
		S("압력밥솥 — 맨 앞이 대장이다, 쓰러지면 터지니 떨어져라", [
			W(STAND, champ(GRUNT, 0, -70, &"volatile", "압력밥솥", {"hp_mul": 3.2}) + pair(GRUNT, 105, -165) + pair(GRUNT, 180, -262) + pair(SLINGER, 240, -365), {"left": 3, "time": 22.0}),
			W(DROP, wedge(SLIME, 2, -150, -80, 96, 84) + wedge(SLIME, 2, 150, -80, 96, 84), {"left": 3, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -120) + pair(SLIME, 235, 40)),
		]),
		# 6 — 조마조마 debut: three fuses in front, the powder store behind them. Then the lesson again with a bigger prize:
		#     three fuses round a knot of blades. Lead one into it.
		S("화약고 앞 조마조마 — 심지가 타면 물러나라, 폭발은 적도 삼킨다", [
			W(STAND, row(BOMBER, 3, -70, 160) + block(SLIME, 3, 2, 0, -290, 84, 78), {"left": 3, "time": 16.0}),
			W(SIDES, pair(GRUNT, 235, -150) + pair(GRUNT, 235, 20), {"left": 2, "time": 14.0}),
			W(TOP, ring(BOMBER, 3, 0, -230, 150, 90) + block(GRUNT, 2, 2, 0, -245, 84, 84), {"left": 2, "time": 16.0}),
			W(SIDES, pair(SLINGER, 238, -280), {"time": 0.8}),
			W(TOP, row(GRUNT, 3, -180, 140) + pair(SLIME, 215, -260)),
		]),
		# 7 — 코찔찔이 debut in the queue outside the chemist's: one single file, he stands at the head of it and again in the
		#     middle. Step round him while he breathes in.
		S("약국 앞 한 줄 — 코찔찔이가 숨을 들이마시면 뒤로 돌아가라", [
			W(STAND, at(SNEEZER, 0, -50) + col(SLIME, 2, 0, -192, 70) + at(SNEEZER, 0, -262) + col(SLIME, 2, 0, -404, 70), {"left": 2, "time": 18.0}),
			W(TOP, _slant(GRUNT, 4, 0, -215, 135, 38), {"left": 2, "time": 14.0}),
			W(TOP, at(SNEEZER, 0, -230) + pair(SLINGER, 190, -340), {"left": 2, "time": 14.0}),
			W(TOP, row(BOMBER, 3, -250, 170), {"left": 2, "time": 10.0}),
			W(LEFT, col(SLIME, 4, -235, -220, 90), {"time": 0.8}),
			W(RIGHT, col(GRUNT, 3, 235, -200, 110), {"left": 2, "time": 14.0}),
			W(TOP, pair(SNEEZER, 110, -240)),
		]),
		# 8 — 문단속 debut: a double gate in a garden wall of blobs, one thrower in the yard. The front is shut; the wall is
		#     not. Bombs come to help with the next door.
		S("대문 — 정면은 막힌다, 담을 넘어 등 뒤로", [
			W(STAND, pair(SHIELD, 60, -130) + pair(SLIME, 155, -130) + pair(SLIME, 232, -130) + at(SLINGER, 0, -330), {"left": 2, "time": 20.0}),
			W(TOP, row(GRUNT, 4, -270, 130), {"left": 2, "time": 14.0}),
			W(SIDES, pair(BOMBER, 235, -60) + pair(SLIME, 235, 40), {"time": 0.8}),
			W(TOP, at(SHIELD, 0, -170) + pair(SLINGER, 170, -340), {"left": 2, "time": 16.0}),
			W(DROP, block(SLIME, 4, 2, 0, -140, 112, 90), {"left": 3, "time": 12.0}),
			W(SIDES, pair(SNEEZER, 235, -60)),
		]),
		# 9 — 앗뜨거 debut: a cold night, a sweet potato man with his drum of embers and six blobs who warm themselves at it. He is
		#     the first whose THING hurts whoever touches it, so he has the street to himself. Then three corners taken by
		#     throwers, the fourth one free, and the first elite, a quick one, in the middle of it: do not fight in the middle.
		S("군고구마 드럼통 — 시뻘게지면 통 앞에서 비키고, 손을 호호 불 때 친다", [
			W(STAND, at(DRUM, 0, -235) + ring(SLIME, 6, 0, -235, 112, -60), {"left": 2, "time": 18.0}),
			W(SIDES, pair(SLINGER, 235, -380) + at(SLINGER, 235, -60) + at(GRUNT, 0, -220, {"elite": &"swift", "arrive": TOP}) + pair(SLIME, 100, -290, {"arrive": TOP}), {"left": 3, "time": 16.0}),
			W(TOP, at(BOMBER, 0, -170) + pair(BOMBER, 150, -250) + pair(SLIME, 75, -330), {"left": 2, "time": 12.0}),
			W(TOP, at(DRUM, 0, -330) + row(GRUNT, 3, -215, 140), {"left": 2, "time": 15.0}),
			W(SIDES, pair(SHIELD, 235, -160) + pair(SNEEZER, 235, 10), {"left": 2, "time": 16.0}),
			W(SIDES, pair(GRUNT, 235, -200) + at(SLINGER, 235, -310)),
		]),
		# 10 — boss: a house. Roof of blobs, a thrower in each window, blades for walls, and the front door that will not open;
		#      when it does at last, the blobs behind it come tumbling out.
		S("절대 안 열어 — 현관은 철벽이다, 집을 빙 돌아 등을 쳐라", [
			W(STAND, champ(SHIELD, 0, -120, &"split", "절대 안 열어", {"hp_mul": 2.2}) + col(GRUNT, 2, -190, -240, 90) + col(GRUNT, 2, 190, -240, 90) + pair(SLINGER, 88, -255)
				+ at(SLIME, 0, -405) + pair(SLIME, 95, -363) + pair(SLIME, 190, -321), {"left": 3, "time": 24.0}),
			W(SIDES, at(BOMBER, -235, -210) + at(BOMBER, 235, -110) + at(BOMBER, -235, -10), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -100) + pair(GRUNT, 130, -200), {"left": 2, "time": 14.0}),
			W(TOP, pair(SNEEZER, 120, -260) + at(SLINGER, 0, -385) + pair(SLIME, 200, -170)),
		]),
		# 11 — 중얼중얼 debut: one in the middle of a circle of blobs sitting round him. Keep walking, break the circle, get him.
		#      Then two in the back corners with one door between them.
		S("둘러앉아 중얼중얼 — 발밑에 원이 뜨면 멈추지 말고 먼저 잡아라", [
			W(STAND, at(SHAMAN, 0, -260) + ring(SLIME, 8, 0, -260, 130), {"left": 3, "time": 16.0}),
			W(RIGHT, row(GRUNT, 4, -110, 125), {"left": 2, "time": 14.0}),
			W(TOP, pair(SHAMAN, 205, -390) + at(SHIELD, 0, -200), {"left": 2, "time": 16.0}),
			W(SIDES, at(SNEEZER, -235, -80) + at(DRUM, 230, -80) + pair(BOMBER, 235, 90), {"left": 2, "time": 14.0}),
			W(TOP, at(GRUNT, 0, -330, {"elite": &"steel"}) + row(GRUNT, 4, -220, 120), {"left": 3, "time": 16.0}),
			W(DROP, pair(SLINGER, 200, -330) + row(SLIME, 4, -130, 120)),
		]),
		# 12 — a breather before the awakening. 좀도둑 debut on market day: two stalls of blobs and him coming down the aisle. Nobody
		#      shoots while he is about, so he can be chased. Later two at once, with bombs in the way.
		S("시장통 좀도둑 — 스킬을 훔쳐 달아난다, 쫓아가 잡아라", [
			W(STAND, at(THIEF, 0, -270) + block(SLIME, 2, 3, -180, -230, 84, 92) + block(SLIME, 2, 3, 180, -230, 84, 92), {"left": 3, "time": 16.0}),
			W(LEFT, _slant(GRUNT, 5, 0, -190, 105, -34), {"left": 2, "time": 14.0}),
			W(SIDES, pair(THIEF, 235, -170) + pair(BOMBER, 235, 20), {"left": 2, "time": 14.0}),
			W(TOP, at(SHAMAN, 0, -385, {"elite": &"steel"}) + pair(SNEEZER, 140, -200)),
		]),
		# 13 — the group photo, taken for the awakening (and the first fight of whoever starts here): the short ones in front, the
		#      tall ones behind, a door at either end, the elite in the middle. Big, but everything in it is known.
		S("골목 단체 사진 — 다 모였으니 각성한 힘을 보여 줘라", [
			W(STAND, row(SLIME, 6, -115, 90) + at(GRUNT, 0, -205, {"elite": &"split"}) + pair(GRUNT, 110, -205) + pair(SHIELD, 225, -205)
				+ row(GRUNT, 6, -298, 92) + pair(SLINGER, 130, -388) + at(SHAMAN, 0, -388), {"left": 4, "time": 22.0}),
			W(RIGHT, row(SLIME, 4, -70, 115) + row(BOMBER, 2, -165, 190), {"left": 3, "time": 12.0}),
			W(TOP, pair(GRUNT, 60, -180) + pair(GRUNT, 175, -290), {"left": 2, "time": 14.0}),
			W(SIDES, pair(SNEEZER, 235, -90) + pair(BOMBER, 85, -270, {"arrive": TOP})),
		]),
		# 14 — 세쌍둥이 debut on a seesaw: a big one on either end, one end down, one end up, small ones along the plank. Each of the
		#      two becomes three: choose where. Bombs next, for whoever kept his triplets together.
		S("세쌍둥이 시소 — 죽으면 셋이 된다, 터뜨릴 자리를 골라라", [
			W(STAND, at(SPLITTER, -210, -148) + _slant(SLIME, 5, 0, -230, 62, -24) + at(SPLITTER, 210, -312) + at(GRUNT, 0, -150), {"left": 3, "time": 20.0}),
			W(SIDES, at(BOMBER, -235, -190) + at(GRUNT, 235, -190) + at(GRUNT, -235, -40) + at(BOMBER, 235, -40), {"left": 3, "time": 12.0}),
			W(TOP, at(SHAMAN, 0, -390) + row(GRUNT, 6, -250, 96), {"left": 3, "time": 16.0}),
			W(LEFT, col(SLIME, 4, -235, -230, 90), {"time": 0.8}),
			W(RIGHT, at(SPLITTER, 228, -100, {"elite": &"swift"}), {"left": 3, "time": 16.0}),
			W(TOP, pair(THIEF, 170, -330) + pair(SHIELD, 90, -200) + row(SLIME, 4, -110, 120)),
		]),
		# 15 — boss: a scolding in the parish hall. The nagger on the stage, two curved rows of listeners before him. He never
		#      stops; the hero must not either. Go round the rows and shut him up.
		S("잔소리 한 바가지 — 듣고 서 있지 마라, 객석을 돌아 무대로", [
			W(STAND, champ(SHAMAN, 0, -335, &"swift", "잔소리 한 바가지", {"hp_mul": 4.7}) + arc(GRUNT, 5, 0, -335, 150, 15, 165) + arc(SLIME, 6, 0, -335, 245, 20, 160), {"left": 3, "time": 24.0}),
			W(SIDES, pair(SHIELD, 235, -170) + pair(BOMBER, 235, 0), {"left": 3, "time": 14.0}),
			W(TOP, pair(SPLITTER, 130, -230) + pair(SLINGER, 235, -330), {"left": 3, "time": 16.0}),
			W(TOP, ring(GRUNT, 4, 0, -210, 115, -90)),
		]),
		# 16 — 꺽다리 debut: one on the roof on either side of the street, blobs coming down the middle of it. The red line is all
		#      there is to watch. Which roof first?
		S("옥상의 꺽다리 둘 — 붉은 선이 멈추면 선 밖으로", [
			W(STAND, pair(SNIPER, 235, -272) + block(SLIME, 2, 4, 0, -235, 92, 84), {"left": 2, "time": 18.0}),
			W(SIDES, pair(GRUNT, 235, -90) + pair(GRUNT, 235, 70) + pair(SLIME, 235, -10) + pair(SLIME, 160, -50), {"left": 3, "time": 14.0}),
			W(TOP, at(SPLITTER, 0, -230) + ring(BOMBER, 3, 0, -230, 150, 90), {"left": 3, "time": 14.0}),
			W(TOP, at(GRUNT, 0, -330, {"elite": &"steel"}) + row(GRUNT, 4, -225, 125) + pair(SLINGER, 235, -330), {"left": 3, "time": 16.0}),
			W(LEFT, at(SHIELD, -235, -140) + at(SNEEZER, -235, 20), {"time": 0.8}),
			W(RIGHT, at(DRUM, 230, -140) + at(SNEEZER, 235, 20), {"left": 2, "time": 16.0}),
			W(TOP, pair(THIEF, 130, -300)),
		]),
		# 17 — 윗집쿵쾅이 debut: a house of three floors, he lives on the top one. The floors below come down first, then he has the
		#      hero to himself: out, and straight back in. Two of them later.
		S("삼층집 맨 위 윗집쿵쾅이 — 울리기 전에 나갔다가, 울리면 바로 안으로", [
			W(STAND, at(DRUMMER, 0, -360) + row(GRUNT, 5, -240, 112) + row(SLIME, 6, -120, 92), {"left": 3, "time": 18.0}),
			W(TOP, row(BOMBER, 3, -270, 150) + row(SLIME, 5, -175, 105), {"left": 3, "time": 12.0}),
			W(TOP, pair(DRUMMER, 140, -280) + row(SLIME, 3, -170, 130), {"left": 2, "time": 18.0}),
			W(TOP, at(SPLITTER, 0, -320, {"elite": &"volatile"}) + arc(GRUNT, 3, 0, -320, 150, 30, 150), {"left": 2, "time": 16.0}),
			W(TOP, pair(SHAMAN, 195, -385) + row(GRUNT, 4, -240, 120)),
		]),
		# 18 — a breather with a pretty picture: blobs in a snail's shell, and at its heart 미끄덩 (debut), who mops up after the
		#      snail. Walk the spiral in, or let it unwind, but look what the floor is like. After it, processions that cross the
		#      whole street from one side, and once a red line that wants the hero to stop and go while the floor is wet.
		S("꿀렁이 달팽이 — 달팽이 지나간 자리는 미끄럽다, 젖은 데서는 미리 꺾어라", [
			W(STAND, at(MOP, 0, -225) + _spiral(SLIME, 20, 0, -225, 74, 88, 63, 60), {"left": 4, "time": 20.0}),
			W(LEFT, row(GRUNT, 5, -130, 110), {"left": 2, "time": 14.0}),
			W(TOP, at(SNIPER, 0, -272) + at(MOP, 0, -160) + pair(SLIME, 130, -190), {"left": 2, "time": 14.0}),
			W(RIGHT, row(SLIME, 5, -110, 110) + at(GRUNT, 0, -220, {"elite": &"swift"}), {"left": 3, "time": 14.0}),
			W(TOP, at(DRUMMER, 0, -270) + pair(BOMBER, 170, -200)),
		]),
		# 19 — 뒤통수 debut in an empty street: one at either kerb, and a gang far away that only watches until the hero crosses the
		#      midline (or gets bored). Deal with the knives before going over there.
		S("텅 빈 길의 뒤통수 둘 — 사라지면 등 뒤다, 멈추지 마라", [
			W(STAND, pair(STALKER, 215, -90, {"hold": 0.7}) + block(GRUNT, 3, 2, 0, -345, 104, 84, {"wake": MIDLINE, "hold": 7.0}), {"left": 3, "time": 20.0}),
			W(TOP, pair(SHIELD, 135, -200) + at(MOP, 0, -215) + row(SLIME, 4, -300, 120), {"left": 3, "time": 16.0}),
			W(SIDES, pair(SLIME, 235, -150) + pair(SLIME, 170, -95) + pair(BOMBER, 235, -40) + pair(SLIME, 235, 70), {"left": 3, "time": 12.0}),
			W(TOP, at(DRUMMER, 0, -260) + at(SHAMAN, -205, -385) + at(SLINGER, 205, -330), {"left": 2, "time": 16.0}),
			W(LEFT, at(STALKER, -235, -120, {"elite": &"steel"}), {"time": 0.8}),
			W(RIGHT, col(GRUNT, 3, 235, -220, 115), {"left": 2, "time": 16.0}),
			W(DROP, ring(SLIME, 8, 0, -130, 185)),
		]),
		# 20 — boss: three in the morning, and he is at it again. Four rooms with the neighbours in them, he in the middle of the
		#      house. Empty a room first: his beat needs ground to walk out on.
		S("새벽 세 시 윗집 — 네 방이 다 깼다, 방 하나를 비우고 박자를 타라", [
			W(STAND, champ(DRUMMER, 0, -205, &"steel", "새벽 세 시 윗집", {"hp_mul": 2.7}) + block(GRUNT, 2, 1, -190, -365, 88, 0) + block(GRUNT, 2, 1, 190, -365, 88, 0)
				+ block(SLIME, 2, 2, -190, -65, 88, 80) + block(SLIME, 2, 2, 190, -65, 88, 80), {"left": 3, "time": 24.0}),
			W(LEFT, col(SHIELD, 2, -115, -190, 130) + col(BOMBER, 2, -232, -190, 130), {"left": 3, "time": 14.0}),
			W(TOP, pair(SPLITTER, 150, -280) + at(SHAMAN, 0, -385), {"left": 2, "time": 16.0}),
			W(TOP, at(GRUNT, 0, -230, {"elite": &"volatile"}) + at(DRUM, 0, -340), {"left": 1, "time": 15.0}),
			W(SIDES, pair(STALKER, 235, -120) + row(SLIME, 4, -120, 90, {"arrive": TOP})),
		]),
		# 21 — 칠전팔기 debut: three of them in a bow that bends round the hero, all equally far, so they arrive together. Knock one
		#      down, finish it while it lies, walk out through the hole.
		S("둘러선 칠전팔기 — 누웠을 때 끝내고 그 틈으로 빠져나가라", [
			W(STAND, arc(ROLY, 3, 0, 270, 400, 242, 298) + arc(SLIME, 6, 0, 270, 530, 243, 297) + pair(SLINGER, 235, -340), {"left": 3, "time": 22.0}),
			W(SIDES, pair(BOMBER, 235, -190) + pair(SLIME, 235, -95) + pair(GRUNT, 235, 0), {"left": 3, "time": 12.0}),
			W(TOP, pair(SNIPER, 200, -272) + row(GRUNT, 4, -170, 120), {"left": 2, "time": 16.0}),
			W(DROP, at(SPLITTER, 0, -170, {"elite": &"split"}) + at(SNEEZER, -170, -130) + at(MOP, 170, -130), {"left": 2, "time": 16.0}),
			W(LEFT, at(ROLY, -230, -120) + at(BOMBER, -235, 20), {"time": 0.8}),
			W(RIGHT, at(ROLY, 230, -120) + at(BOMBER, 235, 20), {"left": 2, "time": 16.0}),
			W(TOP, at(STALKER, 0, -360, {"elite": &"steel"}) + row(SHIELD, 2, -210, 200)),
		]),
		# 22 — 깜빡전구 debut: street lamps left and right of a winding road, and blobs walking home along it. Watch the floor, not the lamp:
		#      out of the light, back when it has burnt out.
		S("가로등 길의 깜빡전구 — 불이 켜지면 떨어지고, 꺼지면 친다", [
			W(STAND, at(BULB, -185, -70) + at(BULB, 185, -210) + at(BULB, -185, -350)
				+ at(SLIME, 59, -50) + at(SLIME, 45, -106) + at(SLIME, -31, -162) + at(SLIME, -64, -218) + at(SLIME, -9, -274) + at(SLIME, 58, -330) + at(SLIME, 45, -387), {"left": 3, "time": 20.0}),
			W(TOP, wedge(GRUNT, 3, 0, -170, 110, 85), {"left": 3, "time": 14.0}),
			W(SIDES, pair(SLINGER, 238, -290) + at(SPLITTER, -228, -80) + at(DRUM, 230, -80), {"left": 3, "time": 16.0}),
			W(TOP, at(SHIELD, 0, -150, {"elite": &"steel"}) + pair(BOMBER, 180, -130) + at(BOMBER, 0, -290), {"left": 2, "time": 16.0}),
			W(TOP, at(DRUMMER, 0, -270) + pair(BULB, 190, -300) + row(SLIME, 4, -160, 115), {"left": 3, "time": 16.0}),
			W(LEFT, col(ROLY, 2, -230, -180, 140), {"time": 0.8}),
			W(RIGHT, at(GRUNT, 235, -200, {"elite": &"volatile"}) + col(GRUNT, 2, 235, -90, 115)),
		]),
		# 23 — 쫄쫄이 debut, a game of shadow tag at dusk: every blade has a blob for a shadow, slantwise behind him, and the one in the
		#      middle has none yet: he wants the hero's. Whoever walks in circles walks into him. Then a phone booth, a door on
		#      either side and a little roof, an elite mutterer inside who will not hang up: circles for whoever stands, sparks
		#      for whoever turns back.
		S("그림자밟기 — 왔던 길로 돌아서면 불꽃이다, 새 길로만 걸어라", [
			W(STAND, at(COPYCAT, 0, -225) + at(GRUNT, -190, -120) + at(SLIME, -146, -168) + at(GRUNT, 146, -120) + at(SLIME, 190, -168)
				+ at(GRUNT, -190, -320) + at(SLIME, -146, -368) + at(GRUNT, 146, -320) + at(SLIME, 190, -368), {"left": 2, "time": 18.0}),
			W(TOP, at(SHAMAN, 0, -265, {"elite": &"steel"}) + pair(SHIELD, 88, -262) + row(SLIME, 3, -345, 86) + at(COPYCAT, 0, -150), {"left": 3, "time": 20.0}),
			W(SIDES, at(GRUNT, -235, -210) + at(BOMBER, 235, -210) + at(BOMBER, -235, -70) + at(GRUNT, 235, -70), {"left": 3, "time": 12.0}),
			W(RIGHT, row(GRUNT, 5, -230, 112) + row(SLIME, 5, -130, 112), {"left": 2, "time": 18.0}),
			W(BOTTOM, row(SLIME, 4, 420, 130), {"left": 2, "time": 10.0}),
			W(SIDES, pair(THIEF, 235, -190) + pair(SNEEZER, 235, -20), {"left": 2, "time": 16.0}),
			W(TOP, at(ROLY, 0, -200, {"elite": &"swift"}) + pair(STALKER, 180, -320)),
		]),
		# 24 — a breather, with music. 응원단장 debut: a parade coming down the street at a slant, two files of blades and the flag
		#      carried between them. Everybody round the flag is quick and tough: cut into its side and take the flag first.
		S("깃발 행진 — 옆구리를 뚫고 응원단장부터", [
			W(STAND, at(BANNER, 0, -210) + _slant(GRUNT, 5, -38, -151, 95, 55) + _slant(GRUNT, 5, 38, -269, 95, 55), {"left": 4, "time": 24.0}),
			W(LEFT, row(SLIME, 4, -60, 105) + row(BOMBER, 2, -150, 190), {"left": 3, "time": 12.0}),
			W(DROP, ring(BULB, 3, 0, -170, 150) + ring(SLIME, 4, 0, -170, 70, -45), {"left": 3, "time": 16.0}),
			W(TOP, at(SNIPER, 0, -275) + at(ROLY, -160, -200) + at(MOP, 160, -200), {"left": 2, "time": 16.0}),
			W(TOP, at(SPLITTER, 0, -190, {"elite": &"split"}) + pair(GRUNT, 120, -290)),
		]),
		# 25 — boss: the axe you trusted. He stands right in front of the hero, alone; his friends and their flag look on from the
		#      far end until the midline is crossed. A duel first, on this side of the line.
		S("믿는 도끼 — 가까이 선 놈이 등을 찍는다, 뒷줄은 깨우지 마라", [
			W(STAND, champ(STALKER, 0, -30, &"steel", "믿는 도끼", {"hp_mul": 4.8, "hold": 0.5}) + at(BANNER, 0, -268, {"wake": MIDLINE, "hold": 9.0}) + pair(SHIELD, 165, -240, {"wake": MIDLINE, "hold": 9.0})
				+ row(GRUNT, 6, -372, 92, {"wake": MIDLINE, "hold": 9.0}), {"left": 3, "time": 26.0}),
			W(SIDES, pair(BULB, 232, -170) + pair(BOMBER, 235, 0), {"left": 3, "time": 14.0}),
			W(TOP, at(SPLITTER, 0, -280, {"elite": &"split"}) + row(SLIME, 4, -180, 115) + at(COPYCAT, 0, -385), {"left": 3, "time": 16.0}),
			W(SIDES, pair(ROLY, 230, -110) + at(GRUNT, 0, -280, {"elite": &"swift", "arrive": TOP})),
		]),
		# 26 — 출입금지 debut: a building site, eight blobs for the cones round it and the man with the tape in the middle; two of his
		#      mates look on. He fences the hero in and guards the gap: over the tape, or past his baton. Then a game of janggi
		#      set up on the board: five soldiers in front, the two cannons behind them, chariots in the corners, the
		#      general in his palace: slip between the soldiers and take the cannons first.
		S("공사장 앞 출입금지 — 갇히면 테이프를 밀어 넘기고 나와라", [
			W(STAND, at(TAPE, 0, -240) + row(SLIME, 3, -340, 130) + row(SLIME, 3, -140, 130) + pair(SLIME, 130, -240) + pair(GRUNT, 225, -300), {"left": 2, "time": 18.0}),
			W(SIDES, pair(STALKER, 235, -140) + pair(SLIME, 235, 0) + pair(SLIME, 235, 100), {"left": 2, "time": 12.0}),
			W(TOP, row(GRUNT, 5, -120, 116) + pair(SLINGER, 174, -215) + at(DRUMMER, 0, -285, {"elite": &"steel"}) + pair(SHIELD, 228, -375), {"left": 3, "time": 22.0}),
			W(DROP, row(BULB, 3, -330, 170) + row(SLIME, 4, -150, 112), {"left": 3, "time": 14.0}),
			W(RIGHT, row(GRUNT, 4, -60, 105, {}, 70) + at(STALKER, 235, -180) + at(TAPE, 0, -330, {"arrive": TOP}) + at(STALKER, -235, -180, {"arrive": LEFT, "elite": &"swift"})),
		]),
		# 27 — 약장수 debut as a shell game: three cups of blades turned upside down in the street, and he sits under one of
		#      them. Asks: leave the other two alone and get him first. He is back in the last wave with patients worth mending.
		S("약장수 야바위 — 엎어 놓은 셋 중에 약장수부터 찾아 잡아라", [
			W(STAND, arc(GRUNT, 3, -190, -245, 72, -170, -10) + arc(GRUNT, 3, 0, -140, 72, -170, -10) + arc(GRUNT, 3, 190, -245, 72, -170, -10) + at(HEALER, 190, -225), {"left": 2, "time": 18.0}),
			W(RIGHT, col(ROLY, 2, 95, -200, 140) + col(GRUNT, 2, 235, -200, 140) + col(BOMBER, 2, 165, -130, 130), {"left": 3, "time": 14.0}),
			W(TOP, pair(SHIELD, 90, -200) + at(DRUM, 0, -330) + pair(SHAMAN, 130, -385) + row(SLIME, 2, -290, 170), {"left": 3, "time": 16.0}),
			W(SIDES, pair(SLINGER, 240, -290) + pair(BULB, 232, -150) + pair(SLIME, 235, -30) + pair(SLIME, 235, 70), {"left": 3, "time": 14.0}),
			W(TOP, at(HEALER, 0, -395) + pair(ROLY, 120, -290, {"elite": &"steel"}) + row(GRUNT, 3, -180, 130)),
		]),
		# 28 — 바람개비 debut: blobs stand on the four arms of its first cross and show how far it reaches, four blades stand in
		#      the gaps, where the second one goes. Asks: step out of the one and not into the other.
		S("바람개비 — 십자에서 비켜서고, 엇십자에서 또 비켜서라", [
			W(STAND, at(PINWHEEL, 0, -215) + col(SLIME, 2, 0, -400, 90) + col(SLIME, 2, 0, -120, 90) + pair(SLIME, 95, -215) + pair(SLIME, 190, -215)
				+ pair(GRUNT, 140, -340) + pair(GRUNT, 140, -90), {"left": 3, "time": 20.0}),
			W(SIDES, pair(SNEEZER, 235, -170) + pair(STALKER, 235, -40) + pair(SLIME, 235, 60), {"left": 2, "time": 12.0}),
			W(TOP, pair(PINWHEEL, 140, -310) + at(MOP, 0, -190) + pair(ROLY, 150, -190), {"left": 3, "time": 18.0}),
			W(LEFT, col(SHIELD, 2, -115, -190, 140) + col(GRUNT, 2, -230, -190, 140, {"elite": &"swift"}), {"left": 3, "time": 14.0}),
			W(TOP, row(SLINGER, 3, -385, 180) + row(GRUNT, 5, -275, 115) + at(DRUMMER, 0, -170) + at(COPYCAT, -180, -180) + at(THIEF, 180, -180)),
		]),
		# 29 — the gate of the big brother's street: two sentry boxes, a long one in each with a door before him and a guard at
		#      his side; the man who shuts the road and a patrol between them. Asks: walk round the door, one box at a time.
		S("골목 어귀 초소 둘 — 문짝은 돌아가고, 한 칸씩 비워라", [
			W(STAND, pair(SNIPER, 215, -270) + pair(SHIELD, 215, -165) + pair(GRUNT, 118, -290) + at(TAPE, 0, -380) + row(GRUNT, 3, -80, 115), {"left": 3, "time": 24.0}),
			W(TOP, pair(BULB, 170, -230) + pair(BOMBER, 65, -310) + pair(SLIME, 65, -150), {"left": 2, "time": 12.0}),
			W(TOP, at(HEALER, 0, -395) + at(DRUMMER, 0, -200, {"elite": &"swift"}) + pair(GRUNT, 115, -290) + pair(GRUNT, 220, -230), {"left": 3, "time": 16.0}),
			W(SIDES, pair(PINWHEEL, 228, -150) + pair(SNEEZER, 235, 40), {"left": 3, "time": 14.0}),
			W(TOP, pair(SLINGER, 235, -385, {"elite": &"swift"}) + pair(SPLITTER, 110, -310) + row(GRUNT, 4, -190, 120)),
		]),
		# 30 — boss stage, 큰형님 debut: his little brothers stand in two lines that open towards the hero, and bow; he comes
		#      down between them. Asks: far away before he slams, back in while he is stuck. Nothing that follows needs watching
		#      for long.
		S("형님 오셨습니까 — 내려찍기 전에 멀리, 박혀 있을 때 쳐라", [
			W(STAND, champ(BRUTE, 0, -214, &"", "큰형님", {"hp_mul": 4.0, "size": 1.2}) + pair(GRUNT, 100, -388) + pair(GRUNT, 135, -308) + pair(GRUNT, 170, -228) + pair(GRUNT, 205, -148) + pair(GRUNT, 240, -68), {"left": 4, "time": 24.0}),
			W(SIDES, pair(SLINGER, 240, -330) + pair(ROLY, 230, -60), {"left": 3, "time": 14.0}),
			W(TOP, at(HEALER, 0, -395) + pair(SHIELD, 110, -220) + pair(SLIME, 215, -300), {"left": 3, "time": 14.0}),
			W(SIDES, at(STALKER, -235, -160) + at(COPYCAT, 235, -160) + pair(BOMBER, 235, 60), {"left": 3, "time": 12.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + at(DRUMMER, 0, -200, {"elite": &"steel"})),
		]),
		# 31 — a breather after the big brother: three families out for a walk, a fat one in front and four small ones in tow, one
		#      from the left, one from the right (they all have the same cold), one from the left. Asks only where to burst them:
		#      never with the back to a wall.
		S("대가족 나들이 — 벽을 등지고 터뜨리지 마라", [
			W(STAND, at(SPLITTER, -205, -115) + row(SLIME, 4, -115, 78, {}, -5) + at(SNEEZER, 205, -230) + row(SLIME, 4, -230, 78, {}, 5)
				+ at(SPLITTER, -205, -345) + row(SLIME, 4, -345, 78, {}, -5), {"left": 3, "time": 18.0}),
			W(LEFT, row(SLIME, 6, -60, 82, {}, 45) + at(THIEF, -235, -130) + at(THIEF, -235, 20), {"left": 3, "time": 12.0}),
			W(TOP, at(PINWHEEL, 0, -320) + row(SLIME, 5, -200, 110) + pair(SLINGER, 215, -385), {"left": 3, "time": 14.0}),
			W(DROP, pair(SPLITTER, 130, -240, {"elite": &"split"}) + row(SLIME, 3, -100, 130), {"left": 3, "time": 16.0}),
			W(RIGHT, row(GRUNT, 5, -140, 110)),
		]),
		# 32 — 기차놀이 debut: the train stands in the station, four wait for it on the platform. Asks: off the track, and into the
		#      heap when it has run out. Then the crossing with its barriers, and more trains, one at a time; at the end the man
		#      with the signal flag.
		S("기차놀이 — 맨 앞이 가는 길에서 비키고, 뒤엉키면 쳐라", [
			W(STAND, row(TRAIN, 5, -170, 86) + row(GRUNT, 4, -340, 130), {"left": 3, "time": 18.0}),
			W(SIDES, pair(SHIELD, 225, -110) + pair(BOMBER, 235, 20) + pair(SLIME, 235, -230), {"left": 2, "time": 14.0}),
			W(TOP, row(TRAIN, 5, -330, 100) + at(DRUMMER, 0, -200, {"elite": &"volatile"}) + pair(SLINGER, 235, -240), {"left": 3, "time": 16.0}),
			W(LEFT, col(GRUNT, 4, -115, -260, 88) + col(ROLY, 2, -228, -215, 170), {"left": 3, "time": 14.0}),
			W(RIGHT, col(TRAIN, 5, 235, -340, 86) + row(SLIME, 4, -160, 105, {"arrive": TOP}, -50), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -325, 115) + at(BANNER, 0, -270) + at(SPLITTER, 0, -170, {"elite": &"swift"})),
		]),
		# 33 — the ladder game drawn on the ground: three lines with a rung here and there, a stamper at the end of two of them and
		#      a blank, somebody with a cold, at the end of the third. Asks: choose a line, go up it, then out on the first stamp
		#      and in on the second. The landlord follows.
		S("사다리 타기 — 줄 하나만 골라라, 둘은 쿵쾅이고 하나는 꽝이다", [
			W(STAND, pair(DRUMMER, 190, -375) + at(SNEEZER, 0, -375) + row(GRUNT, 3, -285, 190) + row(SLIME, 3, -195, 190) + row(SLIME, 3, -105, 190) + at(SLIME, -95, -240) + at(SLIME, 95, -150), {"left": 3, "time": 22.0}),
			W(TOP, pair(SHAMAN, 120, -385) + at(MOP, 0, -240) + pair(SLIME, 165, -240) + pair(STALKER, 235, -90, {"arrive": SIDES}), {"left": 2, "time": 14.0}),
			W(TOP, at(BRUTE, 0, -262) + row(SLIME, 6, -150, 95), {"left": 3, "time": 20.0}),
			W(SIDES, pair(GRUNT, 235, -60, {"elite": &"volatile"}) + pair(BOMBER, 235, -190) + pair(GRUNT, 235, 70), {"left": 3, "time": 14.0}),
			W(TOP, at(HEALER, 0, -395) + pair(ROLY, 140, -290) + at(DRUMMER, 0, -190, {"elite": &"steel"})),
		]),
		# 34 — 뭘봐 debut: the whole crowd is one big eye, lids of blobs and three lashes, with the real one for a pupil. Asks:
		#      into the slice its look has just left. Another one later, on the left this time, with throwers on the right.
		S("뭘 그렇게 봐 — 눈길이 지나간 자리로 들어가라", [
			W(STAND, at(EYE, 0, -235) + arc(SLIME, 6, 0, -65, 270, -141, -39) + arc(SLIME, 4, 0, -405, 270, 59, 121) + pair(GRUNT, 112, -392) + at(GRUNT, 0, -392), {"left": 3, "time": 20.0}),
			W(LEFT, col(SHIELD, 2, -90, -180, 135) + col(GRUNT, 2, -172, -180, 135) + col(SLIME, 2, -245, -180, 135), {"left": 2, "time": 14.0}),
			W(TOP, row(TRAIN, 5, -330, 100) + at(ROLY, 0, -210, {"elite": &"steel"}) + pair(BULB, 180, -210), {"left": 3, "time": 16.0}),
			W(TOP, at(EYE, -170, -340) + col(SLINGER, 2, 200, -380, 100) + row(GRUNT, 5, -200, 112), {"left": 3, "time": 18.0}),
			W(SIDES, at(STALKER, -235, -40, {"elite": &"swift"}) + at(COPYCAT, 235, -40) + pair(SPLITTER, 228, -170) + pair(BOMBER, 235, 80), {"left": 3, "time": 14.0}),
			W(TOP, row(SLINGER, 3, -385, 180) + row(GRUNT, 5, -280, 115)),
		]),
		# 35 — boss stage, 씨름꾼 debut: the village sits two deep on three sides of the ring, the side towards the hero is open and he
		#      waits inside. Asks: never right in front of him, round and round. Whatever comes later comes from far away and leaves
		#      him his room.
		S("천하장사의 씨름판 — 코앞에 서지 말고 돌면서 쳐라", [
			W(STAND, champ(SUMO, 0, -150, &"", "천하장사", {"hp_mul": 4.2}) + arc(SLIME, 5, 0, -150, 165, -180, 0) + arc(GRUNT, 5, 0, -150, 238, -165, -15), {"left": 3, "time": 26.0}),
			W(TOP, at(BANNER, 0, -270) + row(GRUNT, 4, -180, 120), {"left": 3, "time": 14.0}),
			W(SIDES, pair(SNIPER, 238, -190) + pair(BOMBER, 235, 40) + pair(SLIME, 235, -70), {"left": 3, "time": 14.0}),
			W(TOP, at(EYE, 0, -340) + pair(SHIELD, 110, -220) + pair(SLIME, 215, -330), {"left": 3, "time": 14.0}),
			W(SIDES, pair(ROLY, 232, -150, {"elite": &"swift"}) + pair(GRUNT, 235, 20)),
		]),
		# 36 — a barricade of doors and barrels thrown slantwise across the street, everybody who throws, aims or mutters behind it. One end is
		#      open and three blades stand there. Asks: not over the doors; round by the open end, into the back of them all, before
		#      the next ones come in by it.
		S("비스듬한 바리케이드 — 문짝은 두고, 열린 쪽으로 돌아 들어가라", [
			W(STAND, at(SHIELD, -215, -85) + at(ROLY, -105, -140) + at(SHIELD, 5, -195) + at(ROLY, 115, -250) + pair(SLINGER, 45, -385) + at(SLINGER, -145, -385) + at(SHAMAN, 145, -390)
				+ at(SNIPER, -235, -272) + at(SNIPER, -115, -272) + at(GRUNT, 235, -270) + at(GRUNT, 235, -170) + at(GRUNT, 165, -100), {"left": 3, "time": 24.0}),
			W(RIGHT, col(SLIME, 4, 125, -190, 82) + col(SPLITTER, 2, 228, -150, 130), {"left": 3, "time": 14.0}),
			W(TOP, at(SUMO, 0, -340) + row(GRUNT, 4, -210, 130), {"left": 3, "time": 20.0}),
			W(SIDES, pair(SLINGER, 240, -340, {"elite": &"steel"}) + at(TAPE, 0, -330, {"arrive": TOP}) + pair(ROLY, 232, -80), {"left": 3, "time": 14.0}),
			W(DROP, block(SLIME, 4, 2, 0, -150, 112, 95), {"time": 0.8}),
			W(SIDES, pair(PINWHEEL, 228, -200) + at(DRUMMER, 0, -340, {"arrive": TOP, "elite": &"steel"})),
		]),
		# 37 — 고무줄남매 debut: brother and sister hold the elastic, four blobs jump over it, two up, two down, three look on. Asks: never between
		#      the two; one down and the band is cut. A pair comes again with lamps, and again at the very end.
		S("고무줄남매 — 둘 사이에서 나와라, 하나만 잡으면 끊어진다", [
			W(STAND, pair(BAND, 232, -180) + at(SLIME, -132, -135) + at(SLIME, -44, -225) + at(SLIME, 44, -135) + at(SLIME, 132, -225) + pair(GRUNT, 70, -350) + at(GRUNT, 0, -310), {"left": 2, "time": 18.0}),
			W(TOP, pair(SHIELD, 115, -210) + at(SNEEZER, 0, -230) + pair(SHAMAN, 215, -390), {"left": 3, "time": 16.0}),
			W(SIDES, pair(BAND, 235, -60) + pair(BULB, 232, -230), {"left": 2, "time": 16.0}),
			W(TOP, at(EYE, 0, -345) + row(GRUNT, 5, -240, 115) + pair(DRUM, 110, -130), {"left": 3, "time": 16.0}),
			W(SIDES, pair(STALKER, 235, -120, {"elite": &"swift"}) + pair(BOMBER, 235, 50) + pair(SLIME, 235, -10), {"left": 2, "time": 12.0}),
			W(TOP, at(SPLITTER, 0, -330, {"elite": &"steel"}) + pair(BAND, 200, -330) + row(GRUNT, 4, -200, 130)),
		]),
		# 38 — a breather: fireworks. A rocket of blobs with a tail of bombs, two crackers of blades with a bomb in each, and a volley
		#      at the end; two who have sparklers run after the hero with them. Asks: let them light the fuse next to their friends, and step away.
		S("불꽃놀이 — 심지에 불을 붙여 무리 속에서 터뜨려라", [
			W(STAND, at(SPLITTER, 0, -300) + ring(SLIME, 8, 0, -300, 108) + col(BOMBER, 3, 0, -130, 62) + pair(GRUNT, 205, -300), {"left": 3, "time": 16.0}),
			W(RIGHT, row(GRUNT, 4, -150, 120) + row(COPYCAT, 2, -60, 120), {"left": 3, "time": 12.0}),
			W(TOP, ring(GRUNT, 5, -150, -250, 90) + at(BOMBER, -150, -250) + ring(GRUNT, 5, 150, -250, 90) + at(BOMBER, 150, -250), {"left": 3, "time": 16.0}),
			W(SIDES, pair(BAND, 235, -150) + at(DRUMMER, 0, -330, {"arrive": TOP}), {"left": 2, "time": 14.0}),
			W(TOP, row(BOMBER, 3, -330, 170) + pair(GRUNT, 85, -330, {"elite": &"volatile"}) + row(SLIME, 5, -210, 110)),
		]),
		# 39 — moving day: one column down the middle, two carry the doors, the big one carries the rest, the noisy ones behind,
		#      the old man last; boxes lie at the roadside. Asks: not from the front. Go round and strike the column's side.
		S("이삿날 — 문짝 든 앞줄 말고 옆구리부터 쳐라", [
			W(STAND, pair(SHIELD, 52, -80) + at(BRUTE, 0, -190) + pair(DRUMMER, 58, -295) + at(HEALER, 0, -395) + pair(SLIME, 215, -350) + pair(SLIME, 170, -240) + pair(SLIME, 215, -130), {"left": 3, "time": 24.0}),
			W(SIDES, pair(SLINGER, 240, -290) + pair(GRUNT, 235, -160) + pair(SNEEZER, 235, -40), {"left": 3, "time": 14.0}),
			W(TOP, pair(PINWHEEL, 150, -320) + row(BULB, 3, -200, 160), {"left": 3, "time": 18.0}),
			W(RIGHT, at(SHIELD, 110, -170, {"elite": &"steel"}) + at(SHIELD, 110, -40) + col(BOMBER, 2, 230, -170, 130), {"left": 3, "time": 14.0}),
			W(TOP, at(DRUMMER, 0, -330, {"elite": &"swift"}) + row(GRUNT, 5, -210, 112), {"left": 3, "time": 14.0}),
			W(SIDES, pair(BAND, 235, -180) + at(MOP, -232, -20) + at(ROLY, 232, -20) + pair(SLIME, 235, 90)),
		]),
		# 40 — boss stage: somebody peeps through the gap of a door left ajar, and does not stop. Asks: through the gap while
		#      it rubs itself, out of its look before the slices go off.
		S("문틈으로 보는 눈 — 눈물 닦을 때 틈으로 들어가라", [
			W(STAND, champ(EYE, 0, -325, &"steel", "뭘 자꾸 봐", {"hp_mul": 4.8}) + pair(SHIELD, 100, -190) + pair(GRUNT, 195, -190) + pair(GRUNT, 195, -290) + pair(SLINGER, 235, -385), {"left": 4, "time": 24.0}),
			W(SIDES, pair(BAND, 235, -60) + pair(SLIME, 235, 60) + pair(SLIME, 235, -170), {"left": 3, "time": 16.0}),
			W(TOP, at(DRUM, 0, -290) + pair(ROLY, 160, -290) + pair(BOMBER, 210, -190), {"left": 3, "time": 14.0}),
			W(SIDES, at(STALKER, -235, -150, {"elite": &"swift"}) + at(STALKER, 235, -150) + pair(GRUNT, 235, 20), {"left": 3, "time": 14.0}),
			W(TOP, at(HEALER, 0, -395) + pair(SPLITTER, 130, -290, {"elite": &"split"}) + row(SLIME, 4, -170, 120)),
		]),
		# 41 — the interchange: a platform with people on it and a train on either side, short ones, pointing opposite ways, a
		#      station master at the end of each. Asks: read which way each one goes and let the last car pass. A long one leaves last.
		S("갈아타는 곳 — 기차가 위아래로 온다, 맨 뒤 칸까지 지나가면 쳐라", [
			W(STAND, row(TRAIN, 3, -350, 86, {}, -115) + at(DRUMMER, 85, -350, {"elite": &"steel"}) + row(GRUNT, 4, -258, 135), {"time": 0.8}),
			W(DROP, row(TRAIN, 2, -165, 86, {}, 125) + at(DRUMMER, -40, -165), {"left": 4, "time": 22.0}),
			W(SIDES, pair(SLINGER, 240, -300) + pair(SHIELD, 225, -140) + pair(GRUNT, 235, -10) + pair(GRUNT, 235, 80), {"left": 4, "time": 14.0}),
			W(TOP, pair(SNIPER, 215, -272) + at(COPYCAT, 0, -190) + pair(ROLY, 140, -170) + row(GRUNT, 3, -330, 120), {"left": 4, "time": 16.0}),
			W(LEFT, at(GRUNT, -115, -190, {"elite": &"volatile"}) + at(GRUNT, -115, -60) + col(BOMBER, 2, -230, -190, 130) + col(BULB, 2, 232, -190, 130, {"arrive": RIGHT}), {"left": 4, "time": 14.0}),
			W(TOP, row(TRAIN, 5, -335, 100) + pair(SPLITTER, 130, -210, {"elite": &"steel"})),
		]),
		# 42 — a match of teams, one bout after the other: the first wrestler faces the triplets, a bench on either hand, a mutterer
		#      for a referee; the squad cheers, and when he is down the next one comes on with his seconds. Asks: draw him out to
		#      the side, away from the benches, and keep some breath for the second bout.
		S("씨름 단체전 — 하나 눕히면 다음 장사가 나온다, 기운을 아껴라", [
			W(STAND, at(SUMO, -80, -225) + at(SPLITTER, 85, -225) + at(SHAMAN, 0, -385) + pair(GRUNT, 240, -330) + pair(GRUNT, 240, -230) + pair(GRUNT, 215, -125, {"elite": &"swift"}), {"left": 2, "time": 26.0}),
			W(TOP, at(BANNER, 0, -270) + pair(GRUNT, 130, -320) + row(SLIME, 5, -180, 110), {"left": 3, "time": 14.0}),
			W(SIDES, pair(SLINGER, 240, -340) + at(SPLITTER, -228, -150) + at(TAPE, 228, -150) + pair(BOMBER, 235, 20), {"left": 3, "time": 14.0}),
			W(TOP, at(SUMO, 0, -340) + at(ROLY, -130, -240, {"elite": &"steel"}) + at(ROLY, 130, -240) + pair(SLIME, 215, -170), {"left": 2, "time": 22.0}),
			W(RIGHT, at(SPLITTER, 30, -130) + at(GRUNT, 110, -200, {"elite": &"swift"}) + at(GRUNT, 110, -60) + at(GRUNT, 190, -270) + at(GRUNT, 190, 10) + at(PINWHEEL, 215, -130), {"left": 3, "time": 14.0}),
			W(TOP, at(HEALER, 0, -395) + pair(GRUNT, 110, -230) + pair(STALKER, 220, -330) + pair(SLIME, 220, -200)),
		]),
		# 43 — red light, green light: the one who is "it" looks over a yard of children frozen in mid-run, each on a spot of its
		#      own; the two quick ones are in front. Asks: move with the look, not away from it.
		S("무궁화 꽃이 피었습니다 — 가만히 있으면 걸린다, 눈길이 지나간 자리로", [
			W(STAND, at(EYE, 25, -400) + at(GRUNT, -205, -345) + at(GRUNT, -95, -290) + at(GRUNT, 115, -320) + at(GRUNT, 225, -260) + at(GRUNT, 15, -230) + at(GRUNT, -190, -200)
				+ at(GRUNT, 135, -170) + at(GRUNT, -45, -140) + at(GRUNT, -160, -65, {"elite": &"swift"}) + at(GRUNT, 85, -60, {"elite": &"swift"}), {"left": 4, "time": 22.0}),
			W(SIDES, at(STALKER, -235, -160) + at(STALKER, 235, -160, {"elite": &"swift"}) + pair(THIEF, 235, -30) + pair(GRUNT, 235, 70), {"left": 4, "time": 14.0}),
			W(TOP, at(EYE, 0, -345) + at(COPYCAT, 0, -220, {"elite": &"steel"}) + pair(ROLY, 160, -220) + pair(GRUNT, 215, -330), {"left": 4, "time": 16.0}),
			W(DROP, block(GRUNT, 4, 2, 0, -190, 116, 95), {"time": 0.8}),
			W(SIDES, pair(BOMBER, 235, -60) + at(DRUM, -230, 60) + at(SNEEZER, 235, 60), {"left": 4, "time": 16.0}),
			W(TOP, pair(SHIELD, 130, -210, {"elite": &"steel"}) + pair(SHAMAN, 215, -390) + row(GRUNT, 5, -315, 112)),
		]),
		# 44 — a stall at the night market: a pyramid of pots with three roly-polies on top, a table of blobs before it, a post at either side.
		#      Asks: a can that lies is not a can that is gone. Then the peddler comes to set them up again.
		S("야시장 오뚝이 탑 — 넘어뜨렸으면 일어나기 전에 끝내라", [
			W(STAND, row(SLIME, 6, -50, 82) + row(GRUNT, 3, -145, 124) + row(ROLY, 2, -240, 124) + at(ROLY, 0, -335, {"elite": &"steel"}) + col(GRUNT, 2, -242, -340, 104) + col(GRUNT, 2, 242, -340, 104), {"left": 4, "time": 24.0}),
			W(LEFT, col(SLINGER, 2, -240, -320, 110) + col(GRUNT, 2, -150, -170, 120) + col(BOMBER, 2, -235, -110, 110), {"left": 2, "time": 12.0}),
			W(TOP, at(HEALER, 0, -395) + pair(ROLY, 130, -300, {"elite": &"swift"}) + row(SLIME, 5, -190, 110), {"left": 4, "time": 18.0}),
			W(SIDES, pair(BAND, 235, -130) + pair(BULB, 232, 60) + pair(GRUNT, 235, -230), {"left": 2, "time": 16.0}),
			W(TOP, pair(SPLITTER, 160, -320) + at(DRUM, 0, -330) + row(GRUNT, 4, -205, 125), {"left": 4, "time": 16.0}),
			W(RIGHT, col(GRUNT, 2, 115, -200, 130, {"elite": &"volatile"}) + col(ROLY, 2, 228, -200, 130)),
		]),
		# 45 — boss stage: a standing fan, drawn with bodies: the wheel in its cage of blobs, a neck, a foot of two doors with a cold in between, and it runs
		#      on the highest step. Asks: gap to gap, faster than ever. Lamps, because it is a summer night.
		S("선풍기 3단 — 십자, 엇십자, 날개가 빠지면 몰아쳐라", [
			W(STAND, champ(PINWHEEL, 0, -285, &"swift", "선풍기 3단", {"hp_mul": 5.0}) + ring(SLIME, 8, 0, -285, 114) + at(GRUNT, 0, -108) + pair(SHIELD, 112, -36) + at(SNEEZER, 0, -36), {"left": 4, "time": 24.0}),
			W(SIDES, pair(BULB, 232, -160) + row(GRUNT, 4, -20, 105, {"arrive": LEFT}, -75), {"left": 3, "time": 14.0}),
			W(TOP, pair(SLINGER, 215, -385) + at(SPLITTER, 0, -300) + row(SLIME, 4, -180, 120), {"left": 3, "time": 14.0}),
			W(SIDES, pair(ROLY, 232, -120, {"elite": &"steel"}) + at(MOP, -235, 10) + at(GRUNT, 235, 10), {"left": 2, "time": 14.0}),
			W(TOP, row(TRAIN, 5, -335, 100) + at(DRUMMER, 0, -210, {"elite": &"swift"})),
		]),
		# 46 — a breather: the pipe has burst. Three long ripples of blobs, more from the sides, and one small wave that comes up
		#      from behind when nothing else is there. Asks: keep the widest blow for the thickest water.
		S("물난리 — 넘치는 꿀렁이, 한곳에 모아서 쓸어라", [
			W(STAND, pair(SLIME, 50, -85) + pair(SLIME, 150, -135) + pair(SLIME, 250, -85) + pair(SLIME, 50, -200) + pair(SLIME, 150, -250) + pair(SLIME, 250, -200)
				+ pair(SLIME, 50, -315) + pair(SLIME, 150, -365) + pair(SLIME, 250, -315), {"left": 4, "time": 16.0}),
			W(SIDES, pair(SLIME, 235, -230) + pair(SLIME, 235, -140) + pair(SLIME, 235, 40) + pair(GRUNT, 235, -50, {"elite": &"split"}), {"left": 4, "time": 12.0}),
			W(TOP, pair(SPLITTER, 150, -320) + at(SNEEZER, 0, -320) + row(SLIME, 6, -200, 95), {"left": 3, "time": 14.0}),
			W(BOTTOM, row(SLIME, 5, 420, 105), {"left": 3, "time": 10.0}),
			W(DROP, ring(SLIME, 10, 0, -170, 205) + pair(SPLITTER, 70, -170, {"elite": &"split"})),
		]),
		# 47 — the cheering contest: a flag made of bodies, a pole and a cloth, and the real one carried in the middle of the cloth. Then
		#      one that leads its people in from the right, then one from the left. Asks the same three times, from three sides: how
		#      do you get to the flag?
		S("응원전 — 깃발은 셋, 올 때마다 단장부터 찾아라", [
			W(STAND, col(GRUNT, 4, -150, -385, 95) + at(GRUNT, -150, -5, {"elite": &"steel"}) + row(GRUNT, 3, -385, 95, {}, 40) + at(GRUNT, -55, -270) + at(BANNER, 40, -270) + at(GRUNT, 135, -270)
				+ row(GRUNT, 3, -170, 95, {}, 40), {"left": 3, "time": 22.0}),
			W(SIDES, pair(SNIPER, 238, -210) + pair(BOMBER, 235, 20) + at(COPYCAT, -235, 110) + at(GRUNT, 235, 110), {"left": 2, "time": 12.0}),
			W(RIGHT, at(BANNER, 225, -200) + at(DRUMMER, 120, -270, {"elite": &"swift"}) + at(DRUMMER, 120, -130) + col(GRUNT, 3, 20, -310, 110), {"left": 4, "time": 18.0}),
			W(SIDES, pair(BAND, 235, -60) + pair(GRUNT, 235, -190) + pair(SNEEZER, 235, 60), {"left": 2, "time": 14.0}),
			W(LEFT, at(BANNER, -225, -200) + col(SHIELD, 2, -120, -270, 140, {"elite": &"steel"}) + col(GRUNT, 3, -20, -310, 110), {"left": 4, "time": 20.0}),
			W(TOP, row(GRUNT, 5, -320, 112) + at(DRUMMER, 0, -200, {"elite": &"volatile"}) + pair(SPLITTER, 180, -200)),
		]),
		# 48 — a face drawn on the alley wall: hair of blobs, two real eyes, a nose, red cheeks that go off, a wide grin with a quick
		#      one at each corner. Asks: come in under one eye, so that the other has to look over the nose. Then two elastic
		#      bands at once.
		S("벽에 그린 얼굴 — 두 눈 앞에 서지 말고 한쪽 눈 밑으로 파고들어라", [
			W(STAND, row(SLIME, 5, -415, 95) + pair(EYE, 108, -320) + at(ROLY, 0, -245) + pair(BOMBER, 215, -245) + arc(GRUNT, 5, 0, -255, 170, 50, 130) + pair(GRUNT, 172, -165, {"elite": &"swift"}), {"left": 2, "time": 26.0}),
			W(SIDES, pair(BAND, 235, -210) + pair(BAND, 235, 20) + pair(GRUNT, 235, -95), {"left": 2, "time": 16.0}),
			W(TOP, pair(PINWHEEL, 150, -300) + at(SPLITTER, 0, -330, {"elite": &"swift"}) + row(GRUNT, 4, -190, 120), {"left": 4, "time": 18.0}),
			W(SIDES, pair(STALKER, 235, -130, {"elite": &"swift"}) + pair(BOMBER, 235, 0) + at(TAPE, 0, -330, {"arrive": TOP}), {"left": 2, "time": 14.0}),
			W(DROP, block(SLIME, 4, 2, 0, -190, 112, 95), {"time": 0.8}),
			W(TOP, at(BRUTE, 0, -262) + at(SHAMAN, -215, -390) + at(SHAMAN, 215, -390, {"elite": &"swift"}) + pair(GRUNT, 120, -350) + pair(GRUNT, 235, -270)),
		]),
		# 49 — the last game before his door: a yut board, blobs on the points of its edge, blades on the short cuts, another piece on
		#      every corner and the wrestler in the middle. Asks: which corner first, and by which way round.
		S("윷놀이판 — 네 귀에 하나씩, 어느 길로 돌지 네가 정해라", [
			W(STAND, at(SHAMAN, -220, -385) + at(DRUMMER, 220, -375, {"elite": &"steel"}) + at(SHIELD, -220, -70) + at(ROLY, 220, -70, {"elite": &"swift"}) + at(SUMO, 0, -225)
				+ row(SLIME, 2, -385, 146) + row(SLIME, 2, -70, 146) + pair(SLIME, 220, -278) + pair(SLIME, 220, -170) + pair(GRUNT, 110, -305) + pair(GRUNT, 110, -145), {"left": 4, "time": 26.0}),
			W(SIDES, pair(SLINGER, 240, -340) + pair(BOMBER, 235, -70) + pair(BULB, 232, 30) + pair(GRUNT, 235, -200), {"left": 4, "time": 14.0}),
			W(TOP, row(TRAIN, 5, -335, 100) + pair(SLIME, 170, -210) + at(DRUMMER, 0, -210), {"left": 4, "time": 18.0}),
			W(SIDES, pair(SNIPER, 238, -240) + pair(MOP, 235, -90) + pair(THIEF, 235, 50), {"left": 4, "time": 14.0}),
			W(TOP, at(HEALER, 0, -395) + at(SHIELD, 0, -190, {"elite": &"steel"}) + pair(SPLITTER, 130, -290), {"left": 2, "time": 16.0}),
			W(SIDES, pair(BAND, 235, -160) + pair(GRUNT, 235, 20, {"elite": &"swift"})),
		]),
		# 50 — boss stage, the end of the alley: a crown of bodies with three points, two stones, a band of blobs along the bottom, and
		#      under it the big brother's big brother. Then the whole street in its turn, a wrestler and a train among
		#      them, and at the very end three of the first blades he ever met, grown up.
		S("큰형님의 큰형님 — 온 골목이 모였다, 한 놈씩 끝까지", [
			W(STAND, champ(BRUTE, 0, -195, &"", "큰형님의 큰형님", {"hp_mul": 4.8, "size": 1.3}) + pair(GRUNT, 235, -385) + at(ROLY, 0, -410) + pair(GRUNT, 118, -305) + pair(SLIME, 60, -358) + pair(DRUMMER, 225, -195) + row(SLIME, 5, -75, 105), {"left": 4, "time": 26.0}),
			W(SIDES, pair(BAND, 235, -60) + pair(SLINGER, 240, -340), {"left": 3, "time": 16.0}),
			W(TOP, at(HEALER, 0, -395) + at(BANNER, 0, -270) + at(DRUM, 0, -170, {"elite": &"steel"}) + pair(GRUNT, 130, -180), {"left": 3, "time": 16.0}),
			W(SIDES, at(STALKER, -235, -150, {"elite": &"swift"}) + at(TAPE, 235, -150) + pair(BOMBER, 235, 30), {"left": 3, "time": 14.0}),
			W(TOP, at(SUMO, 0, -340) + row(TRAIN, 4, -210, 92), {"left": 3, "time": 20.0}),
			W(TOP, at(GRUNT, 0, -230, {"elite": &"steel"}) + at(GRUNT, -120, -310, {"elite": &"swift"}) + at(GRUNT, 120, -310, {"elite": &"volatile"})),
		]),
	]
