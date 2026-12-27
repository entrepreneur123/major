extends RefCounted
## temp

const F := Formations


static func stages() -> Array:
	var t: Array = [
		# 1 — first stage with a job: a bowling-pin wedge of blobs to try the new weapon on, and two
		#     more ranks marching down once the floor is clear.
		F.S("슬라임 쐐기 — 새 무기로 쓸어 버려라", [
			F.W(F.STAND, F.wedge(F.SLIME, 4, 0, -110, 100, 95), {"left": 2, "time": 16.0}),
			F.W(F.SIDES, F.col(F.SLIME, 3, -235, -70, 130) + F.col(F.SLIME, 3, 235, -70, 130), {"left": 2, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 6, 0, -150, 175), {"left": 2, "time": 14.0}),
			F.W(F.TOP, F.row(F.SLIME, 4, -310, 120) + F.row(F.SLIME, 5, -200, 110)),
		]),
		# 2 — 졸개 debut: three blades in front, blobs behind, then a pincer from both sides, a ring of
		#     blobs and a second pincer.
		F.S("졸개 셋이 앞줄 — 칼을 치켜들면 한 걸음 물러나라", [
			F.W(F.STAND, F.row(F.GRUNT, 3, -150, 150) + F.row(F.SLIME, 4, -290, 120), {"left": 2, "time": 16.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -50) + F.pair(F.GRUNT, 235, 130), {"left": 1, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 2, -300, 170) + F.row(F.SLIME, 3, -200, 130), {"left": 2, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 6, 0, -140, 180), {"left": 2, "time": 12.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -180) + F.pair(F.GRUNT, 235, 20)),
		]),
		# 3 — boss slot: the captain behind an arc of four guards; his rear guard comes down last.
		F.S("졸개 대장과 호위 — 큰 칼만 피하면 나머지는 쓸린다", [
			F.W(F.STAND, F.champ(F.GRUNT, 0, -310, &"steel", "졸개 대장") + F.arc(F.GRUNT, 4, 0, -330, 200, 24, 156) + F.row(F.SLIME, 3, -95, 140), {"left": 3, "time": 18.0}),
			F.W(F.DROP, F.ring(F.SLIME, 6, 0, -90, 190), {"left": 3, "time": 12.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -160) + F.pair(F.GRUNT, 235, 40), {"left": 2, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 3, -310, 150) + F.row(F.SLIME, 4, -210, 120), {"left": 2, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 6, 0, -120, 185)),
		]),
		# 4 — 투석꾼 debut: a wall of blades with throwers behind it; a second pair of throwers closes
		#     the round from the corners.
		F.S("졸개 벽 뒤의 투석꾼 — 조준선이 굳으면 옆으로 한 걸음", [
			F.W(F.STAND, F.row(F.GRUNT, 4, -140, 125) + F.pair(F.SLINGER, 130, -300), {"left": 2, "time": 16.0}),
			F.W(F.SIDES, F.pair(F.SLINGER, 235, -230), {"time": 0.6}),
			F.W(F.DROP, F.row(F.SLIME, 5, -70, 115), {"left": 2, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 4, -260, 130), {"left": 2, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.SLINGER, 240, -330) + F.pair(F.GRUNT, 235, -40) + F.pair(F.SLIME, 235, 110), {"left": 2, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 6, 0, -130, 185)),
		]),
		# 5 — 들이받이 debut: a blob block as bait, a ram on each wing. The wings close when the hero
		#     crosses the midline (or after 5 s). A last ram comes with its own escort.
		F.S("양 날개의 들이받이 — 중앙선을 넘으면 양쪽에서 온다", [
			F.W(F.STAND, F.block(F.SLIME, 3, 2, 0, -215, 100, 95) + F.pair(F.CHARGER, 225, -240, {"wake": F.MIDLINE, "hold": 5.0}), {"left": 2, "time": 18.0}),
			F.W(F.TOP, F.row(F.GRUNT, 4, -330, 125), {"time": 0.6}),
			F.W(F.RIGHT, F.at(F.CHARGER, 225, 60), {"left": 2, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 6, 0, -120, 180), {"left": 2, "time": 12.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -200) + F.pair(F.SLINGER, 240, -60) + F.at(F.CHARGER, -225, 120)),
		]),
		# 6 — boss slot: the horned captain inside a horseshoe of blobs, two throwers in the corners.
		F.S("뿔 대장 — 돌진이 벽에 박히면 그때 몰아쳐라", [
			F.W(F.STAND, F.champ(F.CHARGER, 0, -310, &"swift", "뿔 대장") + F.arc(F.SLIME, 6, 0, -320, 195, 18, 162) + F.pair(F.SLINGER, 225, -385), {"left": 3, "time": 20.0}),
			F.W(F.SIDES, F.pair(F.CHARGER, 230, -90) + F.pair(F.GRUNT, 235, 110), {"left": 2, "time": 16.0}),
			F.W(F.TOP, F.row(F.GRUNT, 4, -300, 130) + F.row(F.SLIME, 5, -200, 110)),
		]),
		# 7 — 자폭병 debut: a ring of six bombs around a knot of blades. Lure a bomb into the knot.
		F.S("자폭병 고리 — 심지가 타면 물러나라, 폭발은 적도 삼킨다", [
			F.W(F.STAND, F.ring(F.BOMBER, 6, 0, -250, 165) + F.block(F.GRUNT, 2, 2, 0, -250, 116, 96), {"left": 3, "time": 18.0}),
			F.W(F.SIDES, F.pair(F.BOMBER, 235, -60), {"time": 0.6}),
			F.W(F.TOP, F.pair(F.SLINGER, 130, -330) + F.row(F.SLIME, 4, -240, 120), {"left": 3, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -190) + F.pair(F.GRUNT, 235, 60), {"time": 0.6}),
			F.W(F.DROP, F.row(F.BOMBER, 2, -330, 240), {"left": 3, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 4, -300, 130) + F.row(F.SLIME, 4, -190, 120) + F.at(F.CHARGER, 0, -400), {"left": 3, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -100) + F.pair(F.SLIME, 235, 60)),
		]),
		# 8 — 방패병 debut: a shield wall, throwers behind it, and then blades from BEHIND the hero.
		F.S("방패 벽 뒤의 투석꾼 — 등 뒤로 돌거나 스킬로 깨라", [
			F.W(F.STAND, F.row(F.SHIELD, 3, -130, 170) + F.row(F.SLINGER, 3, -300, 175), {"left": 3, "time": 10.0}),
			F.W(F.BOTTOM, F.row(F.GRUNT, 4, 420, 135), {"left": 3, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.BOMBER, 235, -250) + F.pair(F.SLIME, 235, -60) + F.pair(F.SLIME, 235, 90), {"left": 3, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 4, -300, 130) + F.pair(F.SLINGER, 240, -190)),
		]),
		# 9 — boss slot: the shield captain between two shields; four bombs wait behind them.
		F.S("방패 대장 — 정면은 철벽, 자폭병을 끌어다 터뜨려라", [
			F.W(F.STAND, F.champ(F.SHIELD, 0, -230, &"volatile", "방패 대장", {"hp_mul": 1.5}) + F.pair(F.SHIELD, 150, -280) + F.row(F.BOMBER, 4, -400, 115) + F.pair(F.SLINGER, 240, -170), {"left": 3, "time": 22.0}),
			F.W(F.DROP, F.ring(F.SLIME, 8, 0, -110, 205), {"left": 3, "time": 12.0}),
			F.W(F.SIDES, F.pair(F.CHARGER, 230, 70), {"left": 1, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 4, -310, 130) + F.pair(F.BOMBER, 200, -200)),
		]),
		# 10 — 분열체 debut: three big gels in a triangle; every kill makes three more bodies.
		F.S("분열체 삼각 — 터뜨릴 자리를 골라라", [
			F.W(F.STAND, F.at(F.SPLITTER, 0, -150) + F.pair(F.SPLITTER, 185, -285) + F.row(F.SLIME, 2, -280, 130) + F.row(F.GRUNT, 4, -388, 125), {"left": 4, "time": 22.0}),
			F.W(F.SIDES, F.pair(F.SPLITTER, 228, 30), {"time": 0.6}),
			F.W(F.TOP, F.row(F.BOMBER, 3, -350, 150), {"left": 3, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.SLINGER, 240, -250) + F.pair(F.GRUNT, 235, -60) + F.pair(F.GRUNT, 235, 110), {"left": 3, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 6, 0, -120, 185)),
		]),
		# 11 — 주술사 debut: two casters in the back corners, each behind a shield; a wedge of blades
		#      comes down the middle, and a third caster walks in BEHIND the hero.
		F.S("주술사는 맨 뒤 — 발밑 원이 뜨면 멈추지 말고 먼저 잡아라", [
			F.W(F.STAND, F.pair(F.SHAMAN, 205, -395) + F.pair(F.SHIELD, 205, -275) + F.wedge(F.GRUNT, 3, 0, -125, 124, 88), {"left": 4, "time": 22.0}),
			F.W(F.SIDES, F.pair(F.BOMBER, 235, -70) + F.pair(F.BOMBER, 235, 110), {"time": 0.6}),
			F.W(F.BOTTOM, F.at(F.SHAMAN, 0, 432) + F.pair(F.SLIME, 120, 425), {"left": 3, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 4, -300, 130) + F.pair(F.SLINGER, 240, -180), {"left": 3, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.CHARGER, 230, -20) + F.pair(F.SLIME, 235, 140)),
		]),
		# 12 — boss slot: the great caster at the back, two gels as bodyguards, a wide arc of blobs.
		#      The rams only come from the sides once the floor has thinned.
		F.S("대주술사 — 원이 쉬지 않는다, 호위를 뚫고 끊어라", [
			F.W(F.STAND, F.champ(F.SHAMAN, 0, -305, &"split", "대주술사", {"hp_mul": 1.45}) + F.pair(F.SPLITTER, 125, -210) + F.arc(F.SLIME, 7, 0, -310, 270, 20, 160) + F.pair(F.GRUNT, 240, -388), {"left": 4, "time": 24.0}),
			F.W(F.TOP, F.row(F.SHIELD, 2, -330, 240), {"time": 0.6}),
			F.W(F.SIDES, F.pair(F.CHARGER, 232, -40) + F.pair(F.SLINGER, 238, 140), {"left": 3, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 8, 0, -100, 200), {"left": 3, "time": 12.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -180) + F.pair(F.GRUNT, 235, 0) + F.pair(F.BOMBER, 235, 150)),
		]),
		# 13 — awakening stage, 저격수 debut: a real crowd for the new power, two red lines over it.
		F.S("저격수 둘과 대군 — 붉은 선이 멈추면 옆으로", [
			F.W(F.STAND, F.pair(F.SNIPER, 240, -272) + F.block(F.SLIME, 4, 3, 0, -270, 100, 82) + F.row(F.GRUNT, 5, -85, 112), {"left": 5, "time": 22.0}),
			F.W(F.SIDES, F.col(F.GRUNT, 3, -238, -150, 150) + F.col(F.GRUNT, 3, 238, -150, 150), {"time": 0.6}),
			F.W(F.BOTTOM, F.at(F.SNIPER, 0, 425) + F.pair(F.BOMBER, 160, 420), {"left": 4, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 5, -310, 115) + F.row(F.SHIELD, 2, -200, 240), {"left": 3, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 8, 0, -110, 205)),
		]),
		# 14 — 암살자 debut: two shadows in front of two ranks of blades and a row of throwers. Never
		#      more than two shadows at once — only one of them may be "behind you" at a time.
		F.S("암살자 둘 — 사라지면 등 뒤다, 멈추지 마라", [
			F.W(F.STAND, F.pair(F.STALKER, 220, -150) + F.block(F.GRUNT, 4, 2, 0, -280, 116, 84) + F.row(F.SLINGER, 3, -388, 190), {"left": 4, "time": 24.0}),
			F.W(F.SIDES, F.pair(F.BOMBER, 235, -90) + F.pair(F.SLIME, 235, 60), {"time": 0.6}),
			F.W(F.TOP, F.row(F.SHIELD, 2, -340, 240) + F.at(F.STALKER, 0, -300), {"left": 3, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.CHARGER, 232, -40) + F.pair(F.GRUNT, 235, 120), {"left": 3, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 5, -300, 115) + F.pair(F.SPLITTER, 150, -190)),
		]),
		# 15 — boss slot: the shadow captain alone behind a shield line; the two snipers only come
		#      once the floor has thinned (a 0.45 s blade from behind and two red lines are not one test).
		F.S("그림자 대장 — 등 뒤의 큰 칼, 드러난 틈에 몰아쳐라", [
			F.W(F.STAND, F.champ(F.STALKER, 0, -265, &"steel", "그림자 대장", {"hp_mul": 1.5}) + F.row(F.SHIELD, 3, -125, 170) + F.pair(F.SLINGER, 240, -300) + F.row(F.GRUNT, 4, -388, 120), {"left": 3, "time": 22.0}),
			F.W(F.DROP, F.ring(F.SLIME, 8, 0, -40, 225), {"time": 0.8}),
			F.W(F.SIDES, F.pair(F.SNIPER, 238, -200), {"left": 3, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 5, -310, 115) + F.pair(F.BOMBER, 180, -200), {"left": 3, "time": 14.0}),
			F.W(F.SIDES, F.pair(F.SPLITTER, 228, -60) + F.pair(F.SLIME, 235, 110)),
		]),
		# 16 — 포격수 debut: two tubes in the back corners behind a shield wall and a rank of blades.
		F.S("포대 둘 — 떨어지는 원 밖으로, 벽을 넘어 포대부터", [
			F.W(F.STAND, F.pair(F.MORTAR, 175, -405) + F.row(F.SHIELD, 3, -285, 170) + F.row(F.GRUNT, 6, -185, 96) + F.block(F.SLIME, 4, 1, 0, -95, 120, 0) + F.pair(F.BOMBER, 250, -100), {"left": 5, "time": 24.0}),
			F.W(F.SIDES, F.pair(F.CHARGER, 232, -40) + F.pair(F.SPLITTER, 228, 150), {"time": 0.7}),
			F.W(F.DROP, F.block(F.SLIME, 4, 2, 0, -90, 112, 100), {"left": 4, "time": 14.0}),
			F.W(F.SIDES, F.at(F.STALKER, -235, -100) + F.at(F.GRUNT, 235, -100) + F.pair(F.GRUNT, 235, 80), {"left": 3, "time": 14.0}),
			F.W(F.TOP, F.row(F.GRUNT, 5, -300, 115) + F.pair(F.SLINGER, 240, -190)),
		]),
		# 17 — 기수 debut: the banner in the middle of its army (flag and ring inside the court), two
		#      blocks of blades either side of it; then a second banner comes up from behind.
		F.S("깃발 아래 군세 — 기수부터 베어라", [
			F.W(F.STAND, F.at(F.BANNER, 0, -255) + F.pair(F.SLINGER, 205, -380) + F.block(F.GRUNT, 2, 2, -155, -262, 100, 86) + F.block(F.GRUNT, 2, 2, 155, -262, 100, 86) + F.pair(F.GRUNT, 60, -388)
				+ F.row(F.SHIELD, 3, -120, 170) + F.row(F.SLIME, 4, -35, 140)
				+ F.pair(F.CHARGER, 243, -135, {"wake": F.MIDLINE, "hold": 6.0}), {"left": 6, "time": 24.0}),
			F.W(F.BOTTOM, F.at(F.BANNER, 0, 440) + F.row(F.GRUNT, 4, 405, 130), {"time": 0.7}),
			F.W(F.SIDES, F.pair(F.STALKER, 235, -70) + F.pair(F.BOMBER, 235, 110), {"left": 4, "time": 14.0}),
			F.W(F.DROP, F.ring(F.SLIME, 8, 0, -100, 205), {"left": 4, "time": 12.0}),
			F.W(F.TOP, F.row(F.GRUNT, 5, -300, 115) + F.pair(F.SPLITTER, 150, -190)),
		]),
		# 18 — boss slot, 거한 debut: the wall in the middle of everything the run has shown. The one
		#      mortar and the banner come last, from the top, when there is room to go and get them.
		F.S("거한과 온 군세 — 내려찍기 전에 멀리 달아나라", [
			F.W(F.STAND, F.champ(F.BRUTE, 0, -258, &"", "거한", {"hp_mul": 1.7, "size": 1.12}) + F.pair(F.SLINGER, 105, -388) + F.pair(F.SHIELD, 100, -150)
				+ F.block(F.GRUNT, 2, 3, -215, -270, 90, 84) + F.block(F.GRUNT, 2, 3, 215, -270, 90, 84) + F.row(F.BOMBER, 4, -55, 150) + F.row(F.SLIME, 5, 10, 120), {"left": 7, "time": 26.0}),
			F.W(F.SIDES, F.pair(F.CHARGER, 232, 30) + F.at(F.STALKER, -235, 170) + F.at(F.GRUNT, 235, 170), {"time": 0.8}),
			F.W(F.TOP, F.at(F.MORTAR, 0, -400) + F.at(F.BANNER, 0, -270) + F.pair(F.SPLITTER, 130, -330) + F.row(F.SLIME, 4, -230, 150), {"left": 5, "time": 16.0}),
			F.W(F.SIDES, F.pair(F.GRUNT, 235, -200) + F.pair(F.GRUNT, 235, -40) + F.pair(F.SHIELD, 235, 120)),
		]),
	]
	while t.size() < Land.STAGES:
		t.append(t[t.size() - 12])
	return t
