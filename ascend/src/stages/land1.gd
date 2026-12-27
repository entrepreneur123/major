extends Formations
## temp


static func stages() -> Array:
	var t: Array = [
		# 1 — first stage with a job: a bowling-pin wedge of blobs to try the new weapon on, and two
		#     more ranks marching down once the floor is clear.
		S("슬라임 쐐기 — 새 무기로 쓸어 버려라", [
			W(STAND, wedge(SLIME, 4, 0, -110, 100, 95), {"left": 2, "time": 16.0}),
			W(SIDES, col(SLIME, 3, -235, -70, 130) + col(SLIME, 3, 235, -70, 130), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -150, 175), {"left": 2, "time": 14.0}),
			W(TOP, row(SLIME, 4, -310, 120) + row(SLIME, 5, -200, 110)),
		]),
		# 2 — 졸개 debut: three blades in front, blobs behind, then a pincer from both sides, a ring of
		#     blobs and a second pincer.
		S("졸개 셋이 앞줄 — 칼을 치켜들면 한 걸음 물러나라", [
			W(STAND, row(GRUNT, 3, -150, 150) + row(SLIME, 4, -290, 120), {"left": 2, "time": 16.0}),
			W(SIDES, pair(GRUNT, 235, -50) + pair(GRUNT, 235, 130), {"left": 1, "time": 14.0}),
			W(TOP, row(GRUNT, 2, -300, 170) + row(SLIME, 3, -200, 130), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -140, 180), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -180) + pair(GRUNT, 235, 20)),
		]),
		# 3 — boss slot: the captain behind an arc of four guards; his rear guard comes down last.
		S("졸개 대장과 호위 — 큰 칼만 피하면 나머지는 쓸린다", [
			W(STAND, champ(GRUNT, 0, -310, &"steel", "졸개 대장") + arc(GRUNT, 4, 0, -330, 200, 24, 156) + row(SLIME, 3, -95, 140), {"left": 3, "time": 18.0}),
			W(DROP, ring(SLIME, 6, 0, -90, 190), {"left": 3, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -160) + pair(GRUNT, 235, 40), {"left": 2, "time": 14.0}),
			W(TOP, row(GRUNT, 3, -310, 150) + row(SLIME, 4, -210, 120), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -120, 185)),
		]),
		# 4 — 투석꾼 debut: a wall of blades with throwers behind it; a second pair of throwers closes
		#     the round from the corners.
		S("졸개 벽 뒤의 투석꾼 — 조준선이 굳으면 옆으로 한 걸음", [
			W(STAND, row(GRUNT, 4, -140, 125) + pair(SLINGER, 130, -300), {"left": 2, "time": 16.0}),
			W(SIDES, pair(SLINGER, 235, -230), {"time": 0.6}),
			W(DROP, row(SLIME, 5, -70, 115), {"left": 2, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -260, 130), {"left": 2, "time": 14.0}),
			W(SIDES, pair(SLINGER, 240, -330) + pair(GRUNT, 235, -40) + pair(SLIME, 235, 110), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -130, 185)),
		]),
		# 5 — 들이받이 debut: a blob block as bait, a ram on each wing. The wings close when the hero
		#     crosses the midline (or after 5 s). A last ram comes with its own escort.
		S("양 날개의 들이받이 — 중앙선을 넘으면 양쪽에서 온다", [
			W(STAND, block(SLIME, 3, 2, 0, -215, 100, 95) + pair(CHARGER, 225, -240, {"wake": MIDLINE, "hold": 5.0}), {"left": 2, "time": 18.0}),
			W(TOP, row(GRUNT, 4, -330, 125), {"time": 0.6}),
			W(RIGHT, at(CHARGER, 225, 60), {"left": 2, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -120, 180), {"left": 2, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -200) + pair(SLINGER, 240, -60) + at(CHARGER, -225, 120)),
		]),
		# 6 — boss slot: the horned captain inside a horseshoe of blobs, two throwers in the corners.
		S("뿔 대장 — 돌진이 벽에 박히면 그때 몰아쳐라", [
			W(STAND, champ(CHARGER, 0, -310, &"swift", "뿔 대장") + arc(SLIME, 6, 0, -320, 195, 18, 162) + pair(SLINGER, 225, -385), {"left": 3, "time": 20.0}),
			W(SIDES, pair(CHARGER, 230, -90) + pair(GRUNT, 235, 110), {"left": 2, "time": 16.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + row(SLIME, 5, -200, 110)),
		]),
		# 7 — 자폭병 debut: a ring of six bombs around a knot of blades. Lure a bomb into the knot.
		S("자폭병 고리 — 심지가 타면 물러나라, 폭발은 적도 삼킨다", [
			W(STAND, ring(BOMBER, 6, 0, -250, 165) + block(GRUNT, 2, 2, 0, -250, 116, 96), {"left": 3, "time": 18.0}),
			W(SIDES, pair(BOMBER, 235, -60), {"time": 0.6}),
			W(TOP, pair(SLINGER, 130, -330) + row(SLIME, 4, -240, 120), {"left": 3, "time": 14.0}),
			W(SIDES, pair(GRUNT, 235, -190) + pair(GRUNT, 235, 60), {"time": 0.6}),
			W(DROP, row(BOMBER, 2, -330, 240), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + row(SLIME, 4, -190, 120) + at(CHARGER, 0, -400), {"left": 3, "time": 14.0}),
			W(SIDES, pair(GRUNT, 235, -100) + pair(SLIME, 235, 60)),
		]),
		# 8 — 방패병 debut: a shield wall, throwers behind it, and then blades from BEHIND the hero.
		S("방패 벽 뒤의 투석꾼 — 등 뒤로 돌거나 스킬로 깨라", [
			W(STAND, row(SHIELD, 3, -130, 170) + row(SLINGER, 3, -300, 175), {"left": 3, "time": 10.0}),
			W(BOTTOM, row(GRUNT, 4, 420, 135), {"left": 3, "time": 14.0}),
			W(SIDES, pair(BOMBER, 235, -250) + pair(SLIME, 235, -60) + pair(SLIME, 235, 90), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + pair(SLINGER, 240, -190)),
		]),
		# 9 — boss slot: the shield captain between two shields; four bombs wait behind them.
		S("방패 대장 — 정면은 철벽, 자폭병을 끌어다 터뜨려라", [
			W(STAND, champ(SHIELD, 0, -230, &"volatile", "방패 대장", {"hp_mul": 1.5}) + pair(SHIELD, 150, -280) + row(BOMBER, 4, -400, 115) + pair(SLINGER, 240, -170), {"left": 3, "time": 22.0}),
			W(DROP, ring(SLIME, 8, 0, -110, 205), {"left": 3, "time": 12.0}),
			W(SIDES, pair(CHARGER, 230, 70), {"left": 1, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -310, 130) + pair(BOMBER, 200, -200)),
		]),
		# 10 — 분열체 debut: three big gels in a triangle; every kill makes three more bodies.
		S("분열체 삼각 — 터뜨릴 자리를 골라라", [
			W(STAND, at(SPLITTER, 0, -150) + pair(SPLITTER, 185, -285) + row(SLIME, 2, -280, 130) + row(GRUNT, 4, -388, 125), {"left": 4, "time": 22.0}),
			W(SIDES, pair(SPLITTER, 228, 30), {"time": 0.6}),
			W(TOP, row(BOMBER, 3, -350, 150), {"left": 3, "time": 14.0}),
			W(SIDES, pair(SLINGER, 240, -250) + pair(GRUNT, 235, -60) + pair(GRUNT, 235, 110), {"left": 3, "time": 14.0}),
			W(DROP, ring(SLIME, 6, 0, -120, 185)),
		]),
		# 11 — 주술사 debut: two casters in the back corners, each behind a shield; a wedge of blades
		#      comes down the middle, and a third caster walks in BEHIND the hero.
		S("주술사는 맨 뒤 — 발밑 원이 뜨면 멈추지 말고 먼저 잡아라", [
			W(STAND, pair(SHAMAN, 205, -395) + pair(SHIELD, 205, -275) + wedge(GRUNT, 3, 0, -125, 124, 88), {"left": 4, "time": 22.0}),
			W(SIDES, pair(BOMBER, 235, -70) + pair(BOMBER, 235, 110), {"time": 0.6}),
			W(BOTTOM, at(SHAMAN, 0, 432) + pair(SLIME, 120, 425), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 4, -300, 130) + pair(SLINGER, 240, -180), {"left": 3, "time": 14.0}),
			W(SIDES, pair(CHARGER, 230, -20) + pair(SLIME, 235, 140)),
		]),
		# 12 — boss slot: the great caster at the back, two gels as bodyguards, a wide arc of blobs.
		#      The rams only come from the sides once the floor has thinned.
		S("대주술사 — 원이 쉬지 않는다, 호위를 뚫고 끊어라", [
			W(STAND, champ(SHAMAN, 0, -305, &"split", "대주술사", {"hp_mul": 1.45}) + pair(SPLITTER, 125, -210) + arc(SLIME, 7, 0, -310, 270, 20, 160) + pair(GRUNT, 240, -388), {"left": 4, "time": 24.0}),
			W(TOP, row(SHIELD, 2, -330, 240), {"time": 0.6}),
			W(SIDES, pair(CHARGER, 232, -40) + pair(SLINGER, 238, 140), {"left": 3, "time": 14.0}),
			W(DROP, ring(SLIME, 8, 0, -100, 200), {"left": 3, "time": 12.0}),
			W(SIDES, pair(GRUNT, 235, -180) + pair(GRUNT, 235, 0) + pair(BOMBER, 235, 150)),
		]),
		# 13 — awakening stage, 저격수 debut: a real crowd for the new power, two red lines over it.
		S("저격수 둘과 대군 — 붉은 선이 멈추면 옆으로", [
			W(STAND, pair(SNIPER, 240, -272) + block(SLIME, 4, 3, 0, -270, 100, 82) + row(GRUNT, 5, -85, 112), {"left": 5, "time": 22.0}),
			W(SIDES, col(GRUNT, 3, -238, -150, 150) + col(GRUNT, 3, 238, -150, 150), {"time": 0.6}),
			W(BOTTOM, at(SNIPER, 0, 425) + pair(BOMBER, 160, 420), {"left": 4, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + row(SHIELD, 2, -200, 240), {"left": 3, "time": 14.0}),
			W(DROP, ring(SLIME, 8, 0, -110, 205)),
		]),
		# 14 — 암살자 debut: two shadows in front of two ranks of blades and a row of throwers. Never
		#      more than two shadows at once — only one of them may be "behind you" at a time.
		S("암살자 둘 — 사라지면 등 뒤다, 멈추지 마라", [
			W(STAND, pair(STALKER, 220, -150) + block(GRUNT, 4, 2, 0, -280, 116, 84) + row(SLINGER, 3, -388, 190), {"left": 4, "time": 24.0}),
			W(SIDES, pair(BOMBER, 235, -90) + pair(SLIME, 235, 60), {"time": 0.6}),
			W(TOP, row(SHIELD, 2, -340, 240) + at(STALKER, 0, -300), {"left": 3, "time": 14.0}),
			W(SIDES, pair(CHARGER, 232, -40) + pair(GRUNT, 235, 120), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -300, 115) + pair(SPLITTER, 150, -190)),
		]),
		# 15 — boss slot: the shadow captain alone behind a shield line; the two snipers only come
		#      once the floor has thinned (a 0.45 s blade from behind and two red lines are not one test).
		S("그림자 대장 — 등 뒤의 큰 칼, 드러난 틈에 몰아쳐라", [
			W(STAND, champ(STALKER, 0, -265, &"steel", "그림자 대장", {"hp_mul": 1.5}) + row(SHIELD, 3, -125, 170) + pair(SLINGER, 240, -300) + row(GRUNT, 4, -388, 120), {"left": 3, "time": 22.0}),
			W(DROP, ring(SLIME, 8, 0, -40, 225), {"time": 0.8}),
			W(SIDES, pair(SNIPER, 238, -200), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -310, 115) + pair(BOMBER, 180, -200), {"left": 3, "time": 14.0}),
			W(SIDES, pair(SPLITTER, 228, -60) + pair(SLIME, 235, 110)),
		]),
		# 16 — 포격수 debut: two tubes in the back corners behind a shield wall and a rank of blades.
		S("포대 둘 — 떨어지는 원 밖으로, 벽을 넘어 포대부터", [
			W(STAND, pair(MORTAR, 175, -405) + row(SHIELD, 3, -285, 170) + row(GRUNT, 6, -185, 96) + block(SLIME, 4, 1, 0, -95, 120, 0) + pair(BOMBER, 250, -100), {"left": 5, "time": 24.0}),
			W(SIDES, pair(CHARGER, 232, -40) + pair(SPLITTER, 228, 150), {"time": 0.7}),
			W(DROP, block(SLIME, 4, 2, 0, -90, 112, 100), {"left": 4, "time": 14.0}),
			W(SIDES, at(STALKER, -235, -100) + at(GRUNT, 235, -100) + pair(GRUNT, 235, 80), {"left": 3, "time": 14.0}),
			W(TOP, row(GRUNT, 5, -300, 115) + pair(SLINGER, 240, -190)),
		]),
		# 17 — 기수 debut: the banner in the middle of its army (flag and ring inside the court), two
		#      blocks of blades either side of it; then a second banner comes up from behind.
		S("깃발 아래 군세 — 기수부터 베어라", [
			W(STAND, at(BANNER, 0, -255) + pair(SLINGER, 205, -380) + block(GRUNT, 2, 2, -155, -262, 100, 86) + block(GRUNT, 2, 2, 155, -262, 100, 86) + pair(GRUNT, 60, -388)
				+ row(SHIELD, 3, -120, 170) + row(SLIME, 4, -35, 140)
				+ pair(CHARGER, 243, -135, {"wake": MIDLINE, "hold": 6.0}), {"left": 6, "time": 24.0}),
			W(BOTTOM, at(BANNER, 0, 440) + row(GRUNT, 4, 405, 130), {"time": 0.7}),
			W(SIDES, pair(STALKER, 235, -70) + pair(BOMBER, 235, 110), {"left": 4, "time": 14.0}),
			W(DROP, ring(SLIME, 8, 0, -100, 205), {"left": 4, "time": 12.0}),
			W(TOP, row(GRUNT, 5, -300, 115) + pair(SPLITTER, 150, -190)),
		]),
		# 18 — boss slot, 거한 debut: the wall in the middle of everything the run has shown. The one
		#      mortar and the banner come last, from the top, when there is room to go and get them.
		S("거한과 온 군세 — 내려찍기 전에 멀리 달아나라", [
			W(STAND, champ(BRUTE, 0, -258, &"", "거한", {"hp_mul": 1.7, "size": 1.12}) + pair(SLINGER, 105, -388) + pair(SHIELD, 100, -150)
				+ block(GRUNT, 2, 3, -215, -270, 90, 84) + block(GRUNT, 2, 3, 215, -270, 90, 84) + row(BOMBER, 4, -55, 150) + row(SLIME, 5, 10, 120), {"left": 7, "time": 26.0}),
			W(SIDES, pair(CHARGER, 232, 30) + at(STALKER, -235, 170) + at(GRUNT, 235, 170), {"time": 0.8}),
			W(TOP, at(MORTAR, 0, -400) + at(BANNER, 0, -270) + pair(SPLITTER, 130, -330) + row(SLIME, 4, -230, 150), {"left": 5, "time": 16.0}),
			W(SIDES, pair(GRUNT, 235, -200) + pair(GRUNT, 235, -40) + pair(SHIELD, 235, 120)),
		]),
	]
	while t.size() < Land.STAGES:
		t.append(t[t.size() - 12])
	return t
