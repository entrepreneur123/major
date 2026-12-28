extends Formations
## LAND 2 — 동물 대탈출: animals that got out, and a few odd things that came along. 50 stages (Formations has the words they are
## written in, and the rules they keep). A leader on every fifth; stage 30 is the gate to the next land, stage 50 the end of this one.


static func stages() -> Array:
	return [
		# 1 — the swarm drawn as a mosquito coil. Nothing but small fry: learn the pause before the sting, then slap.
		S("모기향처럼 빙빙 앵앵이 — 멈칫하면 옆으로 한 걸음", [
			W(STAND, arc(GNAT, 5, 0, -230, 165, 180, 360) + arc(GNAT, 3, 41, -230, 124, 45, 135) + arc(GNAT, 3, 0, -230, 82, 180, 360), {"left": 2, "time": 14.0}),
			W(SIDES, col(GNAT, 3, -235, -220, 130) + col(GNAT, 3, 235, -150, 130), {"left": 2, "time": 12.0}),
			W(DROP, ring(GNAT, 8, 0, -120, 185), {"left": 2, "time": 12.0}),
			W(TOP, wedge(GNAT, 4, 0, -140, 95, 85)),
		]),
		# 2 — 메롱개구리 debut: three frogs round a pond with their dinner buzzing over the water. Get out of the tongue's line.
		#     At the end one more, who wears his dinner as a collar.
		S("연못가 메롱개구리 — 혀가 뻗는 줄에서 비켜라", [
			W(STAND, at(FROG, 0, -355) + pair(FROG, 165, -190) + ring(GNAT, 3, 0, -240, 58, 90), {"left": 2, "time": 16.0}),
			W(LEFT, at(GNAT, -60, -150) + at(GNAT, -130, -205) + at(GNAT, -130, -95) + at(GNAT, -200, -260) + at(GNAT, -200, -150) + at(GNAT, -200, -40), {"left": 2, "time": 12.0}),
			W(DROP, at(FROG, -150, -70) + at(FROG, 115, -215) + row(GNAT, 3, -330, 130), {"left": 2, "time": 14.0}),
			W(TOP, at(FROG, 0, -330) + arc(GNAT, 6, 0, -330, 150, 20, 160)),
		]),
		# 3 — two clouds of gnats with a gap between them, and a frog looking through the gap. Then stairs, down from the left
		#     and down from the right, and at last the whole lot grins: two frogs for eyes, gnats for the teeth.
		S("앵앵이 구름 둘 — 그 사이로 혀가 나온다", [
			W(STAND, ring(GNAT, 5, -150, -200, 74, -90) + ring(GNAT, 5, 150, -200, 74, -90) + at(FROG, 0, -370), {"left": 3, "time": 15.0}),
			W(LEFT, at(FROG, -232, -300) + at(GNAT, -172, -225) + at(FROG, -112, -150) + at(GNAT, -52, -75), {"left": 2, "time": 14.0}),
			W(RIGHT, at(GNAT, 235, -310) + at(GNAT, 185, -250) + at(FROG, 130, -185) + at(GNAT, 80, -120) + at(GNAT, 30, -60), {"left": 2, "time": 14.0}),
			W(TOP, pair(FROG, 80, -330) + arc(GNAT, 8, 0, -270, 185, 15, 165)),
		]),
		# 4 — 닭둘기 debut: birds on a wire, two who are friends, one who is not, and small ones in between. Step out of the row,
		#     hit where they land.
		S("전깃줄의 닭둘기 — 비켜섰다가 내려앉으면 친다", [
			W(STAND, at(PIGEON, -218, -365) + at(PIGEON, -126, -365) + at(GNAT, -30, -365) + at(GNAT, 34, -365) + at(PIGEON, 215, -365), {"left": 2, "time": 16.0}),
			W(SIDES, pair(FROG, 235, -160) + at(FROG, -235, 20) + at(GNAT, 235, 20) + at(GNAT, 235, 90), {"left": 2, "time": 14.0}),
			W(TOP, pair(PIGEON, 150, -330) + row(GNAT, 5, -200, 95), {"left": 2, "time": 14.0}),
			W(DROP, at(PIGEON, 0, -330) + pair(FROG, 115, -225) + row(GNAT, 6, -120, 88)),
		]),
		# 5 — boss: the great drooler at the top and a file of gnats flying straight into his mouth. Stand beside that file,
		#     never in it. Two pigeons and his little ones see to it that nobody stays in one place.
		S("침 질질 메롱개구리 — 혀만 비키면 반은 이겼다", [
			W(STAND, champ(FROG, 0, -330, &"steel", "침 좀 닦아") + col(GNAT, 5, 0, -235, 60) + pair(FROG, 185, -245), {"left": 3, "time": 20.0}),
			W(SIDES, pair(PIGEON, 232, -130) + pair(GNAT, 235, 60), {"left": 2, "time": 14.0}),
			W(TOP, pair(FROG, 165, -300) + row(GNAT, 4, -210, 110), {"left": 2, "time": 14.0}),
			W(DROP, pair(PIGEON, 150, -330) + arc(GNAT, 5, 0, -260, 200, 20, 160)),
		]),
		# 6 — 뿔났소 debut: one bull, driven mad by the gnats round him. Two from opposite corners later on, when his lane is known.
		S("앵앵이 꼬인 뿔났소 — 미끄러질 때가 칠 때다", [
			W(STAND, at(CHARGER, 0, -275) + ring(GNAT, 6, 0, -275, 105, -90), {"left": 2, "time": 15.0}),
			W(SIDES, pair(FROG, 235, -200) + pair(GNAT, 235, -90) + pair(GNAT, 235, -20) + at(FROG, 0, -330, {"arrive": TOP}), {"left": 2, "time": 14.0}),
			W(SIDES, at(CHARGER, -225, -270) + at(CHARGER, 225, -40) + at(GNAT, -235, -40) + at(GNAT, 235, -270), {"left": 2, "time": 16.0}),
			W(TOP, wedge(PIGEON, 2, 0, -270, 210, 100) + row(GNAT, 4, -170, 110), {"left": 2, "time": 14.0}),
			W(TOP, at(CHARGER, 0, -360) + pair(FROG, 150, -270) + row(GNAT, 3, -170, 120)),
		]),
		# 7 — 빠꾸도치 debut: his own spines drawn over him in gnats, seven of them, spread like a fan. He comes backwards, three times:
		#     step off his line, get him when he pants. Then small ones from the left and tongues from the right at once, a
		#     flight in a V, and at the end a bull and a porcupine side by side, two straight lines that are not the same.
		S("빠꾸도치 — 가시가 서면 줄에서 비키고, 배 깔고 헐떡일 때 친다", [
			W(STAND, at(PORCUPINE, 0, -240) + arc(GNAT, 7, 0, -240, 130, 195, 345), {"left": 2, "time": 16.0}),
			W(LEFT, col(GNAT, 5, -235, -280, 80), {"time": 0.8}),
			W(RIGHT, col(FROG, 3, 235, -240, 150), {"left": 2, "time": 14.0}),
			W(TOP, at(PIGEON, 0, -150) + pair(PIGEON, 92, -225) + pair(GNAT, 162, -282) + pair(GNAT, 226, -334), {"left": 2, "time": 15.0}),
			W(TOP, at(CHARGER, -160, -330) + at(PORCUPINE, 160, -330) + row(GNAT, 4, -220, 90), {"left": 2, "time": 15.0}),
			W(TOP, at(PIGEON, 0, -380) + pair(FROG, 200, -180) + row(GNAT, 4, -130, 88)),
		]),
		# 8 — 콩벌레 debut: two marbles in opposite corners and four gnats between them. Read the whole way
		#     on the floor, not only its first piece.
		S("콩벌레 구슬치기 — 튕겨 돌아오는 길까지 봐라", [
			W(STAND, at(ROLLER, -195, -340) + at(ROLLER, 195, -160) + at(GNAT, 0, -340) + at(GNAT, 0, -160) + pair(GNAT, 90, -250), {"left": 2, "time": 17.0}),
			W(SIDES, pair(FROG, 235, -200) + at(FROG, 235, -10) + col(GNAT, 3, -235, -60, 70), {"left": 2, "time": 14.0}),
			W(TOP, at(ROLLER, -130, -370) + at(ROLLER, 160, -270) + at(PIGEON, 20, -300) + row(GNAT, 3, -170, 130), {"left": 2, "time": 15.0}),
			W(SIDES, pair(PIGEON, 232, -240) + at(CHARGER, -225, 30) + at(CHARGER, 225, -90), {"left": 2, "time": 16.0}),
			W(TOP, at(ROLLER, 0, -390) + row(FROG, 3, -250, 165)),
		]),
		# 9 — the choir in a bow: three frogs who can sing, gnats for the high voices, the conductor (a pigeon) before them and the
		#     one with the big voice in the middle: the first elite of the run, and the farthest away.
		S("개구리 합창단 — 가운데 목청 큰 놈을 조심해라", [
			W(STAND, at(FROG, 0, -365, {"elite": &"steel"}) + pair(GNAT, 74, -350) + pair(FROG, 142, -312) + pair(GNAT, 198, -258) + at(PIGEON, 0, -180), {"left": 3, "time": 20.0}),
			W(SIDES, pair(ROLLER, 230, -60) + pair(GNAT, 235, -200) + pair(GNAT, 235, 80), {"left": 2, "time": 14.0}),
			W(TOP, row(PIGEON, 3, -340, 170) + row(GNAT, 6, -220, 85), {"left": 3, "time": 15.0}),
			W(LEFT, at(CHARGER, -225, -170) + at(CHARGER, -225, 50), {"time": 0.8}),
			W(RIGHT, at(FROG, 235, -230) + at(FROG, 235, -60), {"left": 2, "time": 15.0}),
			W(TOP, block(GNAT, 4, 2, 0, -170, 110, 80) + at(FROG, 0, -310)),
		]),
		# 10 — boss: the bull in his barn, a rail of gnats before him and a pill bug asleep in the straw on either side. They wake
		#      when the hero crosses the midline, or when he waits too long. Then a calf comes looking for him.
		S("쇠뿔도 단김에 — 미끄러지는 놈을 바로 몰아쳐라", [
			W(STAND, champ(CHARGER, 0, -300, &"swift", "쇠뿔도 단김에") + pair(ROLLER, 205, -370, {"wake": MIDLINE, "hold": 8.0}) + row(GNAT, 6, -165, 88), {"left": 3, "time": 24.0}),
			W(SIDES, pair(PIGEON, 232, -190) + at(FROG, -235, 0) + at(FROG, 235, 0, {"elite": &"swift"}), {"left": 2, "time": 14.0}),
			W(TOP, at(CHARGER, -120, -340) + at(PORCUPINE, 120, -340) + row(GNAT, 4, -210, 110), {"left": 2, "time": 15.0}),
			W(DROP, ring(FROG, 3, 0, -190, 135, 90) + ring(GNAT, 3, 0, -190, 135, -90)),
		]),
		# 11 — 꼬꼬댁 debut: a hen house with a roof of gnats, two hens at home. Hit her while she sits, or break the egg.
		S("꼬꼬댁네 닭장 — 앉으면 때리고, 낳은 알은 바로 깨라", [
			W(STAND, at(GNAT, 0, -412) + pair(GNAT, 90, -365) + pair(GNAT, 180, -315) + pair(HEN, 85, -235), {"left": 2, "time": 18.0}),
			W(SIDES, pair(ROLLER, 230, -180) + at(FROG, -235, 10) + col(GNAT, 3, 235, -50, 75), {"left": 2, "time": 15.0}),
			W(TOP, at(HEN, 0, -290) + ring(GNAT, 4, 0, -290, 84, 45) + pair(PIGEON, 185, -340), {"left": 3, "time": 15.0}),
			W(SIDES, at(CHARGER, -225, -110) + at(PORCUPINE, 225, -110) + pair(GNAT, 235, 30) + pair(GNAT, 235, 110), {"left": 2, "time": 15.0}),
			W(TOP, at(HEN, 0, -385) + pair(FROG, 160, -290) + at(FROG, 0, -250, {"elite": &"swift"}) + pair(PIGEON, 225, -390)),
		]),
		# 12 — 으악거미 debut: a cobweb, two rings of gnats that have flown into it, and she sits in the middle. Her threads do not hurt,
		#      they keep a leg until she is there: look where the wool lies before running. Then the bowling alley: ten pins in
		#      the middle, and it is the other side that has the balls, some of them with a thread across the lane.
		S("거미줄에 앵앵이 열셋 — 바닥의 털실부터 보고 뛰어라", [
			W(STAND, at(SPIDER, 0, -240) + ring(GNAT, 5, 0, -240, 86, -90) + ring(GNAT, 8, 0, -240, 165, -67.5), {"left": 3, "time": 17.0}),
			W(TOP, wedge(GNAT, 4, 0, -170, 84, 74) + pair(ROLLER, 215, -150), {"left": 3, "time": 16.0}),
			W(SIDES, at(FROG, -235, -150, {"elite": &"steel"}) + at(FROG, 235, -110) + at(GNAT, -235, 20), {"left": 2, "time": 15.0}),
			W(TOP, at(HEN, 0, -350) + arc(GNAT, 5, 0, -360, 205, 30, 150), {"left": 3, "time": 15.0}),
			W(RIGHT, at(ROLLER, 230, -240) + at(SPIDER, 230, -40), {"time": 0.8}),
			W(LEFT, at(PIGEON, -232, -300) + at(PIGEON, -232, -140), {"left": 2, "time": 15.0}),
			W(TOP, pair(CHARGER, 190, -350) + pair(FROG, 70, -270) + row(GNAT, 3, -170, 130)),
		]),
		# 13 — awakening (and the start of a player who has finished a land): the zoo gate is open and everything pours out of it,
		#      the wider the nearer: two bulls for gate posts, a hen, two frogs, and a front of gnats. A crowd for the new power,
		#      and at the end once more a crowd, with the bulls behind it.
		S("동물원 문이 열렸다 — 새 힘으로 몽땅 쓸어라", [
			W(STAND, pair(CHARGER, 80, -405) + at(HEN, 0, -320) + pair(FROG, 120, -305) + pair(GNAT, 62, -215) + pair(GNAT, 150, -215) + row(GNAT, 7, -125, 86), {"left": 4, "time": 20.0}),
			W(SIDES, pair(PIGEON, 232, -240) + at(PIGEON, -232, -50) + col(GNAT, 3, 235, -120, 75), {"left": 2, "time": 14.0}),
			W(TOP, at(HEN, 0, -370) + wedge(GNAT, 3, 0, -130, 100, 80), {"left": 2, "time": 15.0}),
			W(SIDES, pair(ROLLER, 230, -170) + at(FROG, -235, 30, {"elite": &"swift"}) + at(FROG, 235, 30), {"left": 2, "time": 16.0}),
			W(TOP, pair(CHARGER, 175, -350) + block(GNAT, 5, 2, 0, -190, 95, 80)),
		]),
		# 14 — 옆집꽃게 debut: the beach, two rows of little waves and two crabs behind them. A step up or down, never along.
		S("바닷가 옆집꽃게 — 양옆 말고 위아래에서 쳐라", [
			W(STAND, pair(CRAB, 125, -310) + row(GNAT, 3, -205, 168) + row(GNAT, 4, -135, 168), {"left": 2, "time": 17.0}),
			W(TOP, row(PIGEON, 3, -350, 165) + pair(FROG, 85, -220), {"left": 2, "time": 16.0}),
			W(LEFT, at(CRAB, -215, -200) + at(GNAT, -235, -90) + at(GNAT, -235, -20), {"time": 0.8}),
			W(RIGHT, at(CRAB, 215, -40) + at(GNAT, 235, -220) + at(GNAT, 235, -150), {"left": 2, "time": 16.0}),
			W(SIDES, at(ROLLER, -230, -230) + at(PORCUPINE, 230, -230) + at(FROG, -235, 0) + at(FROG, 235, 0, {"elite": &"volatile"}) + pair(GNAT, 235, -150) + pair(GNAT, 235, -75), {"left": 2, "time": 16.0}),
			W(TOP, pair(CRAB, 150, -270) + at(PIGEON, 0, -360) + row(GNAT, 4, -160, 130)),
		]),
		# 15 — boss: the chairwoman of the house meeting in a nest of gnats. She will not be hurried off an egg, so the eggs are
		#      the clock: break them, then her.
		S("반상회장 꼬꼬댁 — 알부터 깨고 틈틈이 쳐라", [
			W(STAND, champ(HEN, 0, -320, &"", "반상회장", {"hp_mul": 6.6}) + arc(GNAT, 7, 0, -315, 145, 8, 172) + pair(PIGEON, 220, -390), {"left": 3, "time": 24.0}),
			W(SIDES, pair(CRAB, 215, -100) + pair(GNAT, 235, 60), {"left": 2, "time": 16.0}),
			W(TOP, at(HEN, 0, -350) + at(SPIDER, -110, -260) + at(FROG, 110, -260, {"elite": &"steel"}) + pair(GNAT, 90, -345) + pair(GNAT, 45, -170), {"left": 2, "time": 16.0}),
			W(SIDES, at(CHARGER, -225, -210) + at(CHARGER, 225, 0) + at(PIGEON, -232, 0) + at(PIGEON, 232, -210)),
		]),
		# 16 — a breather: one biscuit, and eight mouths in a ring round it who look at nothing else: every second one is a pigeon,
		#      and a frog already has it in his mouth.
		S("과자 하나에 입이 여덟 — 한쪽부터 입을 줄여라", [
			W(STAND, ring(PIGEON, 4, 0, -255, 125, -90) + ring(GNAT, 4, 0, -255, 125, -45) + at(FROG, 0, -255, {"elite": &"steel"}), {"left": 3, "time": 20.0}),
			W(RIGHT, at(HEN, 225, -230) + at(HEN, 110, -50) + at(GNAT, 130, -170) + at(GNAT, 215, -130) + at(GNAT, 215, -30), {"left": 2, "time": 16.0}),
			W(SIDES, col(GNAT, 3, -235, 60, 80) + col(GNAT, 3, 235, 100, 80), {"left": 2, "time": 11.0}),
			W(TOP, at(ROLLER, 0, -390) + at(ROLLER, 0, -180) + ring(GNAT, 3, -150, -270, 60, 90) + ring(GNAT, 3, 150, -270, 60, 90), {"left": 2, "time": 15.0}),
			W(TOP, pair(CHARGER, 160, -360) + pair(PIGEON, 85, -270) + pair(GNAT, 170, -220)),
		]),
		# 17 — 땅굴김씨 debut: whack-a-mole. A board of nine holes: one mole in the middle, six gnats, two that are empty.
		#      Keep walking until he is out, then hit him. At the end he is back and has brought his brother.
		S("두더지 잡기 — 땅속으로 오면 계속 걷고, 나오면 친다", [
			W(STAND, at(MOLE, 0, -260) + row(GNAT, 3, -370, 150) + row(GNAT, 3, -150, 150), {"left": 2, "time": 18.0}),
			W(TOP, row(FROG, 3, -270, 165) + pair(GNAT, 82, -350) + pair(GNAT, 165, -365), {"left": 2, "time": 15.0}),
			W(SIDES, pair(PIGEON, 232, -230) + at(PIGEON, 232, 0) + pair(GNAT, 235, -120) + at(GNAT, -235, -40) + at(GNAT, -235, 40), {"left": 2, "time": 16.0}),
			W(TOP, pair(HEN, 130, -330) + row(GNAT, 6, -200, 90), {"left": 2, "time": 16.0}),
			W(SIDES, at(ROLLER, -230, -190) + at(PORCUPINE, 230, -190) + col(GNAT, 3, -235, -80, 75) + col(GNAT, 3, 235, -80, 75), {"left": 2, "time": 16.0}),
			W(TOP, pair(MOLE, 110, -340) + at(FROG, 0, -240, {"elite": &"swift"}) + pair(GNAT, 75, -170) + pair(GNAT, 190, -230)),
		]),
		# 18 — 뚝딱비버 debut: his lodge, a dome of gnats, with the dam before it, six more in a row right across the street. He puts such a
		#      row in front of whoever runs: break it, push it over or walk round. And then the stampede, which does not wait: one
		#      long slant, the strongest in front, a second one on his heels, and the dust they raise.
		S("뚝딱비버네 둑 — 막히면 부수거나 돌아라, 소 떼는 안 기다려 준다", [
			W(STAND, at(BEAVER, 0, -310) + arc(GNAT, 5, 0, -300, 112, 198, 342) + row(GNAT, 6, -185, 92), {"left": 2, "time": 18.0}),
			W(RIGHT, col(PIGEON, 3, 232, -240, 150) + col(GNAT, 3, 165, -165, 75), {"left": 2, "time": 15.0}),
			W(RIGHT, at(CHARGER, 215, -140, {"elite": &"steel"}) + at(CHARGER, 105, -205) + at(GNAT, 15, -225) + at(GNAT, 30, -290) + at(GNAT, -50, -280) + at(GNAT, -45, -345), {"left": 2, "time": 20.0}),
			W(TOP, at(BEAVER, 0, -350) + pair(CRAB, 185, -250) + row(GNAT, 4, -170, 95), {"left": 2, "time": 17.0}),
			W(RIGHT, col(CHARGER, 2, 225, -250, 190), {"time": 0.8}),
			W(LEFT, at(PIGEON, -232, -330) + at(PIGEON, -232, -170), {"left": 2, "time": 16.0}),
			W(TOP, pair(ROLLER, 105, -330) + arc(GNAT, 7, 0, -330, 200, 10, 170)),
		]),
		# 19 — 건들지마 debut: a balcony with three flower pots and two pigeons on the rail behind them. The pots stand in the way
		#      and hit back only when they are hit: count the blows.
		S("베란다 화분 셋 — 때리다가 부풀면 물러나라", [
			W(STAND, row(CACTUS, 3, -205, 185) + pair(PIGEON, 92, -330), {"left": 3, "time": 22.0}),
			W(SIDES, col(FROG, 2, -235, -120, 150) + at(FROG, 235, -230) + col(GNAT, 2, 235, -110, 75), {"left": 2, "time": 15.0}),
			W(TOP, at(HEN, -90, -270) + at(SPIDER, 90, -270) + arc(GNAT, 7, 0, -170, 215, 195, 345), {"left": 2, "time": 16.0}),
			W(LEFT, at(CACTUS, -230, -80) + at(GNAT, -235, -220) + at(GNAT, -235, 40), {"time": 0.8}),
			W(RIGHT, at(ROLLER, 230, -220) + at(ROLLER, 230, 20), {"left": 2, "time": 17.0}),
			W(TOP, at(HEN, 0, -385) + pair(CHARGER, 185, -330) + at(FROG, 0, -245, {"elite": &"volatile"})),
		]),
		# 20 — boss: the crab everybody has eaten two bowls of rice with. The gnats are his claws, open upwards: the way in is
		#      the way his real ones do not go.
		S("밥도둑 — 집게가 땅에 박히면 그때가 밥때다", [
			W(STAND, champ(CRAB, 0, -240, &"steel", "밥도둑", {"hp_mul": 3.3}) + arc(GNAT, 5, -190, -335, 76, -25, 205) + arc(GNAT, 5, 190, -335, 76, -25, 205), {"left": 3, "time": 24.0}),
			W(SIDES, pair(CRAB, 215, -130) + at(HEN, -225, 40) + at(GNAT, 235, -20) + at(GNAT, 235, 60), {"left": 2, "time": 17.0}),
			W(TOP, row(PIGEON, 3, -365, 165) + at(CHARGER, 0, -250, {"elite": &"swift"}) + pair(GNAT, 85, -215) + pair(GNAT, 165, -180), {"left": 2, "time": 17.0}),
			W(LEFT, at(CACTUS, -230, -110) + at(GNAT, -235, -260) + at(GNAT, -235, -185) + at(GNAT, -235, -30) + at(GNAT, -235, 45), {"time": 0.8}),
			W(RIGHT, at(ROLLER, 230, -230) + at(PORCUPINE, 230, 0), {"left": 2, "time": 16.0}),
			W(TOP, at(MOLE, -95, -340) + at(BEAVER, 105, -340) + row(GNAT, 5, -210, 100)),
		]),
		# 21 — the parade: one of everybody in a long S, the hen leads, the last gnat is late. Every head of the file fights in a
		#      different way, so take it from the front, one after the other. Then two pots stand in the way while the late
		#      gnats come up from behind.
		S("동물 행진 — 새치기 말고 맨 앞부터 차례대로", [
			W(STAND, at(HEN, 40, -50) + at(FROG, -75, -70) + at(CRAB, -190, -120) + at(PORCUPINE, -160, -215) + at(ROLLER, -45, -240) + at(GNAT, 32, -248) + at(GNAT, 98, -264)
				+ at(PIGEON, 180, -285) + at(SPIDER, 190, -380) + at(CHARGER, 80, -405) + at(GNAT, -35, -410), {"left": 3, "time": 24.0}),
			W(TOP, pair(CACTUS, 110, -230), {"time": 0.8}),
			W(BOTTOM, row(GNAT, 6, 420, 90), {"left": 2, "time": 16.0}),
			W(LEFT, col(CHARGER, 2, -225, -240, 200), {"time": 0.8}),
			W(RIGHT, at(FROG, 235, -200, {"elite": &"steel"}) + at(FROG, 235, -30), {"left": 2, "time": 17.0}),
			W(DROP, at(PIGEON, -150, -80) + at(PIGEON, 150, -300) + at(ROLLER, -150, -300) + at(ROLLER, 150, -80) + pair(GNAT, 45, -190), {"left": 2, "time": 16.0}),
			W(TOP, at(CRAB, 0, -230, {"elite": &"swift"}) + at(HEN, 0, -385) + pair(GNAT, 100, -310)),
		]),
		# 22 — 대포거북 debut: one tortoise on its island, surf in front of it and a crab on either shore. It cannot fight at close
		#      quarters: go through the surf, out of the circles, and get it. A second one comes when this one is history.
		S("대포거북 섬 — 떨어지는 원을 비키며 파고들어라", [
			W(STAND, at(MORTAR, 0, -400) + arc(GNAT, 7, 0, -390, 150, 15, 165) + pair(CRAB, 180, -190), {"left": 3, "time": 22.0}),
			W(SIDES, at(FROG, -235, -230, {"elite": &"volatile"}) + at(FROG, 235, -230) + pair(PIGEON, 232, -40) + pair(GNAT, 235, -150) + pair(GNAT, 235, 50), {"left": 2, "time": 16.0}),
			W(LEFT, at(CHARGER, -225, -210) + at(CHARGER, -225, 20), {"time": 0.8}),
			W(RIGHT, col(GNAT, 5, 235, -300, 80), {"left": 2, "time": 16.0}),
			W(TOP, at(MORTAR, -180, -405) + at(HEN, 150, -330) + at(HEN, 0, -270) + row(GNAT, 6, -170, 90), {"left": 2, "time": 18.0}),
			W(SIDES, pair(CACTUS, 230, -130) + pair(GNAT, 235, 50), {"left": 2, "time": 17.0}),
			W(TOP, at(CRAB, 0, -330, {"elite": &"steel"}) + pair(FROG, 170, -240)),
		]),
		# 23 — a breather: a garden path that goes zig and zag, three pots at its corners, gnats for the pebbles, and two moles under
		#      it who make the hero walk it. The pots say do not touch, the moles say do not stop.
		S("꼬부랑 화분길 — 요리조리 걸어라, 두더지가 먼저 지친다", [
			W(STAND, at(CACTUS, -210, -270) + at(GNAT, -143, -210) + at(CACTUS, -75, -150) + at(GNAT, -2, -220) + at(CACTUS, 70, -290) + at(GNAT, 137, -225) + at(GNAT, 205, -160) + pair(MOLE, 140, -405), {"left": 3, "time": 23.0}),
			W(SIDES, at(FROG, -235, -180, {"elite": &"swift"}) + at(FROG, 235, -180) + pair(GNAT, 235, -60) + pair(GNAT, 235, 20), {"left": 2, "time": 15.0}),
			W(TOP, at(PIGEON, 0, -250) + pair(PIGEON, 85, -350) + pair(GNAT, 50, -150) + pair(GNAT, 110, -205) + pair(GNAT, 170, -260) + pair(GNAT, 230, -315), {"left": 2, "time": 16.0}),
			W(LEFT, at(CRAB, -215, -200, {"elite": &"steel"}) + at(GNAT, -235, -40) + at(GNAT, -235, 40), {"time": 0.8}),
			W(RIGHT, at(CRAB, 215, -20) + at(GNAT, 235, -240) + at(GNAT, 235, -160), {"left": 2, "time": 17.0}),
			W(TOP, at(MORTAR, 0, -405) + row(GNAT, 6, -200, 88)),
		]),
		# 24 — 바꿔치기 debut: a parcel tied up in gnats, with a bow on top, and who sits in it is the fox. He puts one like it down and
		#      changes places with the hero: walk away from the box, not towards the fox. Then a street with somebody at both
		#      kerbs: marbles on the left, tongues on the right; a hen with her gnats walks down the middle of the road, and the
		#      traffic crosses.
		S("보낸 사람 여우 — 상자 옆에 있지 마라, 자리가 바뀐다", [
			W(STAND, at(FOX, 0, -255) + row(GNAT, 3, -355, 100) + row(GNAT, 3, -155, 100) + pair(GNAT, 100, -255) + pair(GNAT, 42, -414), {"left": 2, "time": 17.0}),
			W(SIDES, at(ROLLER, -225, -370) + at(GNAT, -225, -290) + at(ROLLER, -225, -210) + at(GNAT, -225, -130)
				+ at(FROG, 230, -390) + at(GNAT, 230, -310) + at(FROG, 230, -230) + at(GNAT, 230, -150) + at(FROG, 230, -65, {"elite": &"steel"}), {"left": 3, "time": 20.0}),
			W(TOP, at(HEN, 0, -190) + block(GNAT, 2, 3, 0, -345, 84, 68), {"left": 2, "time": 15.0}),
			W(LEFT, col(PIGEON, 3, -232, -320, 130), {"time": 0.8}),
			W(RIGHT, col(CHARGER, 2, 225, -200, 190), {"left": 2, "time": 17.0}),
			W(TOP, at(MORTAR, 175, -405) + at(CACTUS, 0, -290, {"elite": &"volatile"}), {"left": 1, "time": 18.0}),
			W(SIDES, at(HEN, -225, -190) + at(FOX, 225, -190) + pair(GNAT, 235, -70) + pair(GNAT, 235, 10), {"left": 2, "time": 16.0}),
			W(TOP, wedge(FROG, 2, 0, -220, 220, 90) + pair(GNAT, 45, -340) + pair(GNAT, 90, -170) + pair(GNAT, 185, -170)),
		]),
		# 25 — boss: the fattest pigeon of the square on the ridge of a roof, his friends down the slates, the crumbs below. Out of
		#      the row sideways, then run to where he comes down: he is out of breath longer than he is dangerous.
		S("과자 내놔 — 옆으로 비키고 내려앉은 데로 뛰어라", [
			W(STAND, champ(PIGEON, 0, -375, &"swift", "과자 내놔", {"hp_mul": 6.8}) + pair(PIGEON, 115, -310) + pair(GNAT, 185, -272) + pair(GNAT, 245, -238)
				+ at(GNAT, -135, -165) + at(GNAT, -50, -215) + at(GNAT, 15, -120) + at(GNAT, 95, -190) + at(GNAT, 160, -105) + at(GNAT, -200, -80), {"left": 3, "time": 26.0}),
			W(SIDES, at(CRAB, -215, -130) + at(CRAB, 215, -130, {"elite": &"steel"}) + pair(GNAT, 235, 50), {"left": 2, "time": 17.0}),
			W(TOP, at(MORTAR, 0, -405) + at(CHARGER, -220, -280) + at(PORCUPINE, 220, -280) + arc(GNAT, 5, 0, -400, 170, 25, 155), {"left": 2, "time": 17.0}),
			W(LEFT, at(ROLLER, -230, -250) + at(ROLLER, -230, -50), {"time": 0.8}),
			W(RIGHT, at(CACTUS, 225, -130, {"elite": &"steel"}) + at(GNAT, 235, -250) + at(GNAT, 235, -30) + at(GNAT, 235, 40), {"left": 2, "time": 18.0}),
			W(TOP, pair(CACTUS, 150, -280) + at(HEN, 0, -370)),
		]),
		# 26 — 바나나투수 debut: a bunch of bananas (a bow of gnats) with a thrower at either tip, and nothing else to watch.
		#      Then one thrower at a time comes back behind bodies that want the hero's eyes for themselves.
		S("바나나 한 송이 — 던진 건 돌아온다, 둘까지 세고 들어가라", [
			W(STAND, arc(GNAT, 7, 0, -345, 200, 18, 162) + pair(MONKEY, 222, -352), {"left": 2, "time": 16.0}),
			W(SIDES, pair(CRAB, 215, -90) + pair(FROG, 235, 80), {"left": 2, "time": 16.0}),
			W(TOP, at(MONKEY, 0, -400) + pair(CACTUS, 130, -290) + row(GNAT, 4, -190, 110), {"left": 2, "time": 18.0}),
			W(RIGHT, at(CHARGER, 232, -170, {"elite": &"swift"}) + at(CHARGER, 232, -20) + at(FROG, 235, 80) + at(GNAT, 150, -95), {"left": 2, "time": 16.0}),
			W(LEFT, at(MONKEY, -225, -330) + at(CRAB, -215, -180) + at(CRAB, -215, 0) + at(FROG, -235, 90), {"left": 2, "time": 17.0}),
			W(TOP, at(MONKEY, 0, -405) + at(SPIDER, -150, -340) + at(HEN, 150, -340) + at(CACTUS, 0, -260, {"elite": &"steel"}) + row(GNAT, 4, -160, 110)),
		]),
		# 27 — a billiard table: the rack points at the hero, who is the cue ball; two of the balls are alive. Gnats sit in the six
		#      pockets, and later something comes out of the pockets. Reads whole ways off the walls, two at a time.
		S("당구대 — 벽에 맞고 어디로 오는지 끝까지 봐라", [
			W(STAND, wedge(GNAT, 2, 0, -135, 100, 88) + at(GNAT, 0, -311) + pair(ROLLER, 100, -311) + pair(GNAT, 262, -412) + pair(GNAT, 262, -212) + pair(GNAT, 262, 0), {"left": 3, "time": 20.0}),
			W(SIDES, pair(MOLE, 235, -330) + at(PIGEON, -235, 0) + at(PORCUPINE, 230, 0), {"left": 2, "time": 16.0}),
			W(TOP, row(CACTUS, 3, -270, 180) + pair(MONKEY, 90, -395), {"left": 2, "time": 19.0}),
			W(SIDES, at(ROLLER, -232, -200) + at(CRAB, 215, -170) + at(CRAB, -215, 0, {"elite": &"steel"}) + at(ROLLER, 232, 40), {"left": 2, "time": 17.0}),
			W(TOP, at(CACTUS, 0, -370, {"elite": &"volatile"}) + pair(MONKEY, 95, -395) + pair(CHARGER, 185, -330) + pair(GNAT, 90, -170) + pair(GNAT, 170, -200)),
		]),
		# 28 — as a bull looks at a hen: two bulls and two hens stand with their backs to each other round a flower pot and will
		#      have nothing to do with one another. Fast lanes on the left, slow eggs on the right: the eggs cannot wait, the
		#      bulls will not.
		S("소 닭 보듯 — 저희끼린 모른 척, 둘 다 너만 본다", [
			W(STAND, at(CHARGER, -95, -190, {"face": -1}) + at(CHARGER, -195, -330, {"face": -1}) + at(HEN, 95, -190, {"face": 1}) + at(HEN, 195, -330, {"face": 1})
				+ at(CACTUS, 0, -285, {"wake": NEAR, "hold": 9.0}) + at(GNAT, 0, -385) + pair(GNAT, 75, -375) + row(GNAT, 4, -90, 120), {"left": 3, "time": 22.0}),
			W(SIDES, pair(FROG, 235, 60) + at(PIGEON, -235, -200) + at(PIGEON, 235, -60) + at(PIGEON, 235, -260), {"left": 2, "time": 16.0}),
			W(TOP, at(HEN, 140, -340) + at(CHARGER, -140, -340, {"elite": &"steel"}) + row(GNAT, 5, -200, 100), {"left": 2, "time": 17.0}),
			W(DROP, block(GNAT, 4, 2, 0, -140, 110, 90), {"time": 0.8}),
			W(SIDES, at(HEN, 225, 10) + at(CHARGER, -232, 60), {"left": 3, "time": 17.0}),
			W(TOP, at(CACTUS, 0, -220, {"elite": &"volatile"}) + pair(GNAT, 180, -240) + at(ROLLER, -90, -310) + at(BEAVER, 90, -310) + pair(PIGEON, 110, -395)),
		]),
		# 29 — 먹통문어 debut: a line of drops runs slantwise from one ink bottle to the other. The floor gets smaller: keep to
		#      the dry side. Later the ink comes with something that rushes across what is left of it.
		S("엎질러진 먹물 — 고인 데는 밟지 말고 마른 데로 돌아라", [
			W(STAND, at(SQUID, 190, -385) + at(GNAT, 105, -345) + at(GNAT, 40, -300) + at(GNAT, -25, -255) + at(GNAT, -90, -210) + at(SQUID, -180, -165), {"left": 2, "time": 18.0}),
			W(SIDES, pair(CRAB, 215, -150) + at(CRAB, -215, 40) + col(GNAT, 3, 235, -50, 70), {"left": 2, "time": 17.0}),
			W(TOP, at(SQUID, 0, -395) + pair(CHARGER, 160, -340) + row(GNAT, 6, -210, 90), {"left": 2, "time": 17.0}),
			W(LEFT, at(FROG, -235, -230) + at(SPIDER, -230, -90) + at(FROG, -235, 50) + at(CRAB, -110, -90, {"elite": &"steel"}), {"left": 2, "time": 17.0}),
			W(RIGHT, at(SQUID, 215, -350) + at(HEN, 225, -220) + at(HEN, 225, -60) + at(GNAT, 140, -290) + at(GNAT, 140, -140), {"left": 2, "time": 17.0}),
			W(TOP, at(SQUID, 0, -400) + at(CHARGER, -160, -350, {"elite": &"swift"}) + at(CHARGER, 160, -350) + pair(CRAB, 125, -230) + pair(GNAT, 50, -300)),
		]),
		# 30 — boss slot, the gate to the next land: a ball park. The hero stands at home plate, the old ace on the mound, three
		#      pots for bases, three pigeons in the outfield. Then the balls roll, the bench comes in, and at the end the crowd.
		S("왕년의 에이스 — 던진 공이 돌아올 때까지가 네 차례다", [
			W(STAND, champ(MONKEY, 0, -172, &"swift", "왕년의 에이스", {"hp_mul": 5.4}) + pair(CACTUS, 205, -190, {"wake": NEAR, "hold": 10.0}) + at(CACTUS, 0, -325, {"wake": NEAR, "hold": 10.0})
				+ pair(PIGEON, 190, -370) + at(PIGEON, 0, -414), {"left": 3, "time": 24.0}),
			W(SIDES, at(ROLLER, -232, -120) + at(ROLLER, 232, 60) + at(GNAT, -235, -30) + at(GNAT, 235, -120) + at(GNAT, 235, -40), {"left": 2, "time": 16.0}),
			W(TOP, at(MONKEY, 0, -395) + at(CRAB, 0, -280) + row(GNAT, 4, -190, 100), {"left": 2, "time": 18.0}),
			W(LEFT, at(CHARGER, -232, -150, {"elite": &"swift"}) + at(CHARGER, -232, 20) + at(GNAT, -235, 100) + at(GNAT, -235, -250), {"left": 2, "time": 16.0}),
			W(TOP, at(ROLLER, -120, -340) + at(PORCUPINE, 120, -340) + row(GNAT, 3, -235, 90) + arc(GNAT, 7, 0, -330, 215, 10, 170)),
		]),
		# 31 — a breather after the gate: half a water melon on a summer night, and what has settled on it. Rind and pips are gnats, but
		#      the one in the very middle is no pip: eat from the rind inwards and leave him for the end.
		S("한여름 수박 — 껍질부터 털고, 한가운데 하나는 건들지 마라", [
			W(STAND, at(CACTUS, 0, -260, {"wake": NEAR, "hold": 8.0}) + ring(GNAT, 5, 0, -260, 82, -90) + ring(GNAT, 10, 0, -260, 160, -72), {"left": 4, "time": 17.0}),
			W(SIDES, pair(FROG, 235, -180) + at(FROG, 235, 20, {"elite": &"split"}) + at(GNAT, -235, -60) + at(GNAT, -235, 20), {"left": 2, "time": 15.0}),
			W(TOP, row(PIGEON, 3, -350, 170) + row(GNAT, 5, -220, 100), {"left": 2, "time": 15.0}),
			W(BOTTOM, row(GNAT, 5, 420, 105), {"left": 2, "time": 10.0}),
			W(TOP, at(CRAB, 0, -220, {"elite": &"swift"}) + pair(CRAB, 150, -290) + pair(GNAT, 70, -350) + pair(GNAT, 220, -360) + pair(GNAT, 75, -160), {"left": 2, "time": 18.0}),
			W(SIDES, at(ROLLER, -232, -150) + at(ROLLER, 232, 60) + at(FROG, -235, 60) + at(FROG, 235, -150) + pair(PIGEON, 235, -260)),
		]),
		# 32 — a bridge with pots and gnats for a railing and a single file on it: bull, frog, bull, frog. Whoever keeps his distance
		#      gets them one after another, straight down the middle: wait beside the end of the bridge, not on it. Then what
		#      lives under a bridge; the last time two bulls come over it at once.
		S("외나무다리 — 다리 끝에 서 있지 말고 옆에서 기다려라", [
			W(STAND, at(CACTUS, -112, -370, {"wake": NEAR, "hold": 12.0}) + at(CACTUS, 112, -240, {"wake": NEAR, "hold": 12.0}) + at(CACTUS, -112, -110, {"wake": NEAR, "hold": 12.0})
				+ at(GNAT, 112, -370) + at(GNAT, -112, -240) + at(GNAT, 112, -110)
				+ at(CHARGER, 0, -110, {"hold": 0.6}) + at(FROG, 0, -207, {"hold": 2.4}) + at(CHARGER, 0, -304, {"hold": 4.2}) + at(FROG, 0, -400, {"hold": 6.0}), {"left": 4, "time": 24.0}),
			W(DROP, ring(PIGEON, 3, 0, -170, 150, 90) + ring(GNAT, 6, 0, -170, 210, -90), {"left": 2, "time": 16.0}),
			W(RIGHT, at(BEAVER, 225, -230) + at(HEN, 225, -50) + col(GNAT, 4, 145, -260, 80), {"left": 2, "time": 18.0}),
			W(LEFT, col(FROG, 3, -235, -240, 140) + at(SQUID, -120, -350) + at(SQUID, -120, -170), {"left": 2, "time": 17.0}),
			W(TOP, at(CHARGER, -130, -270, {"elite": &"steel"}) + at(CHARGER, 130, -270, {"elite": &"swift"}) + col(CACTUS, 2, 0, -350, 130) + pair(HEN, 130, -385) + row(GNAT, 4, -140, 110)),
		]),
		# 33 — 심술구름 debut: two clouds, and the drops of gnats that fall out of them. Walk one way and keep walking. Then the
		#      clouds come back over a crowd that would like the hero to turn round.
		S("심술구름 — 가던 길로 쭉 걸어라, 돌아서면 맞는다", [
			W(STAND, pair(CLOUD, 105, -390) + row(GNAT, 4, -285, 100) + row(GNAT, 3, -210, 100) + row(GNAT, 2, -135, 100), {"left": 2, "time": 18.0}),
			W(LEFT, col(HEN, 2, -225, -190, 170) + at(CACTUS, -115, -105) + at(GNAT, -235, 70) + at(GNAT, -130, -200), {"left": 2, "time": 18.0}),
			W(RIGHT, at(CHARGER, 232, -200, {"elite": &"swift"}) + at(PORCUPINE, 230, -40) + at(PIGEON, 235, 70) + at(PIGEON, 140, -120), {"left": 2, "time": 17.0}),
			W(TOP, at(CLOUD, 0, -400) + at(CRAB, 0, -250, {"elite": &"steel"}) + pair(CRAB, 180, -300), {"left": 2, "time": 18.0}),
			W(DROP, row(GNAT, 5, -140, 105), {"time": 0.8}),
			W(SIDES, at(ROLLER, -232, -230) + at(ROLLER, 232, 50) + at(PIGEON, -235, 50) + at(PIGEON, 235, -230), {"left": 2, "time": 18.0}),
			W(TOP, pair(CLOUD, 190, -390) + pair(CHARGER, 70, -380) + at(HEN, -130, -270) + at(BEAVER, 130, -270) + row(GNAT, 6, -180, 90)),
		]),
		# 34 — the underground: the loop line has nine stations, and at every third one of them somebody gets on from below; a train
		#      of gnats runs through the middle. Whoever stands still becomes a stop. Up on the street the tortoises have parked.
		S("지하철 2호선 — 멈춰 서면 네 발밑이 다음 역이다", [
			W(STAND, ring(MOLE, 3, 0, -235, 170, -90) + ring(GNAT, 3, 0, -235, 170, -50) + ring(GNAT, 3, 0, -235, 170, -10) + row(GNAT, 4, -235, 78), {"left": 3, "time": 20.0}),
			W(TOP, pair(MORTAR, 185, -405) + row(CRAB, 3, -260, 170), {"left": 2, "time": 19.0}),
			W(RIGHT, at(CHARGER, 232, -200, {"elite": &"steel"}) + at(CHARGER, 232, -30) + at(HEN, 225, -310) + col(GNAT, 3, 150, -200, 80), {"left": 2, "time": 17.0}),
			W(TOP, pair(MONKEY, 215, -395) + at(CRAB, 0, -230, {"elite": &"swift"}) + pair(CACTUS, 125, -310) + pair(GNAT, 85, -170) + pair(GNAT, 170, -190), {"left": 2, "time": 19.0}),
			W(LEFT, at(PIGEON, -235, -250) + at(ROLLER, -232, -120) + at(PIGEON, -235, 10) + at(FOX, -120, -185) + at(PIGEON, -120, -55), {"left": 2, "time": 17.0}),
			W(TOP, at(MOLE, 0, -310) + pair(CRAB, 100, -260) + pair(CHARGER, 180, -375) + row(GNAT, 4, -160, 110)),
		]),
		# 35 — boss slot: "told you it would rain". An open umbrella under the sulkiest cloud of all: crabs and frogs are the
		#      cloth, gnats the stick. Get out from under it sideways and never turn round.
		S("비 온댔지 — 우산은 접히고, 벼락은 네 뒤를 따라온다", [
			W(STAND, champ(CLOUD, 0, -385, &"volatile", "비 온댔지", {"hp_mul": 6.8}) + arc(CRAB, 3, 0, -95, 190, 210, 330) + arc(FROG, 2, 0, -95, 190, 240, 300) + pair(GNAT, 190, -95)
				+ col(GNAT, 3, 0, -200, 68) + at(GNAT, 55, -25), {"left": 3, "time": 24.0}),
			W(SIDES, at(ROLLER, -232, -180) + at(ROLLER, 232, 40) + at(FROG, 235, -120) + col(GNAT, 3, -235, -60, 75), {"left": 2, "time": 17.0}),
			W(TOP, at(HEN, -120, -310) + at(BEAVER, 120, -310) + pair(PIGEON, 215, -370) + row(GNAT, 4, -200, 110), {"left": 2, "time": 18.0}),
			W(RIGHT, at(CRAB, 215, -230) + at(CHARGER, 232, -90, {"elite": &"swift"}) + at(CHARGER, 232, 60) + at(GNAT, 140, -160), {"left": 2, "time": 17.0}),
			W(TOP, at(CLOUD, 0, -400) + pair(CACTUS, 150, -260) + pair(FROG, 60, -190)),
		]),
		# 36 — the rain is over and the ark lets them out, two by two. A queue: the front pair first, the bulls at the very back.
		#      All the stage comes in twos, so there is always a second one behind the first.
		S("방주에서 내리는 줄 — 둘씩 온다, 하나를 피하면 짝이 온다", [
			W(STAND, pair(GNAT, 50, -30) + pair(PIGEON, 50, -100) + pair(FROG, 50, -175) + pair(CRAB, 60, -255) + pair(CHARGER, 50, -338, {"wake": MIDLINE, "hold": 7.0}) + pair(GNAT, 45, -412), {"left": 4, "time": 24.0}),
			W(SIDES, pair(HEN, 225, -170) + pair(GNAT, 235, 0) + pair(GNAT, 235, 80) + pair(CLOUD, 170, -395, {"arrive": TOP}), {"left": 2, "time": 18.0}),
			W(DROP, pair(GNAT, 150, -110) + pair(PORCUPINE, 60, -230) + pair(PIGEON, 170, -330), {"left": 2, "time": 16.0}),
			W(TOP, pair(MONKEY, 60, -400) + pair(MORTAR, 190, -405) + pair(CACTUS, 60, -270, {"elite": &"steel"}), {"left": 2, "time": 20.0}),
			W(TOP, pair(CHARGER, 70, -380) + pair(BEAVER, 185, -330) + pair(CRAB, 75, -260) + pair(GNAT, 60, -170)),
		]),
		# 37 — the tide: a flight of crabs from one corner of the beach down to the other, foam before them and ink behind. Everybody
		#      strikes sideways here: go up and down, never along. It goes out to the right, it comes in from the left, and the
		#      gulls look what it has left.
		S("밀물과 썰물 — 옆으로 도망치지 말고 위아래로 비켜라", [
			W(STAND, at(CRAB, -205, -375) + at(CRAB, -65, -265, {"elite": &"steel"}) + at(CRAB, 75, -155)
				+ at(GNAT, -225, -285) + at(GNAT, -155, -230) + at(GNAT, -85, -175) + at(GNAT, -15, -120) + at(SQUID, 90, -385) + at(SQUID, 215, -285), {"left": 3, "time": 22.0}),
			W(RIGHT, at(FROG, 235, -240) + at(SPIDER, 230, -100) + at(FROG, 235, 40) + at(ROLLER, 130, -170) + at(ROLLER, 130, -30), {"left": 2, "time": 17.0}),
			W(LEFT, col(CRAB, 3, -215, -240, 135) + at(GNAT, -120, -172) + at(GNAT, -120, -37), {"left": 2, "time": 18.0}),
			W(TOP, at(PIGEON, 0, -390) + pair(PIGEON, 165, -340) + row(GNAT, 6, -210, 90), {"left": 2, "time": 16.0}),
			W(LEFT, at(CRAB, -215, -220, {"elite": &"swift"}) + at(CRAB, -215, -70) + at(FROG, -235, 60) + at(ROLLER, -110, -10), {"left": 2, "time": 18.0}),
			W(TOP, at(CRAB, 0, -220, {"elite": &"volatile"}) + pair(HEN, 95, -320) + pair(SQUID, 205, -390) + pair(PIGEON, 190, -230)),
		]),
		# 38 — a breather: never park under a tree. Three trees with a pigeon in every crown; what falls out of them falls in a row.
		#      Out of the row sideways, then to where the bird comes down. The hens pass on foot, a flight crosses after them.
		S("가로수 밑 주차 — 위에서 떨어진다, 얼른 차 빼라", [
			W(STAND, at(PIGEON, -180, -375) + at(PIGEON, 0, -400) + at(PIGEON, 180, -375) + pair(GNAT, 222, -310) + pair(GNAT, 138, -310) + pair(GNAT, 42, -335)
				+ pair(GNAT, 180, -240) + at(GNAT, 0, -265) + pair(GNAT, 180, -170) + at(GNAT, 0, -195), {"left": 3, "time": 18.0}),
			W(RIGHT, at(HEN, 225, -280) + at(HEN, 225, -90) + at(GNAT, 145, -185) + at(GNAT, 140, -300) + at(GNAT, 140, -70) + at(GNAT, 60, -230) + at(GNAT, 60, -140), {"left": 2, "time": 17.0}),
			W(LEFT, at(PIGEON, -70, -190) + at(PIGEON, -150, -275) + at(PIGEON, -150, -105) + at(GNAT, -225, -345) + at(GNAT, -225, -35), {"left": 2, "time": 16.0}),
			W(TOP, pair(CLOUD, 170, -395) + pair(CHARGER, 90, -320, {"elite": &"swift"}) + row(GNAT, 5, -210, 100), {"left": 2, "time": 18.0}),
			W(SIDES, pair(CRAB, 215, -190) + at(CRAB, -215, -30) + at(ROLLER, 232, -30) + at(HEN, 225, 80) + pair(PIGEON, 235, -300)),
		]),
		# 39 — hide and seek: three bushes in a row and behind every one of them somebody who counts to a different number; two more
		#      have only found a gnat to hide behind. From afar they spring up one after another; walk right up to a bush and
		#      all of them are out at once. Leave the bushes themselves alone.
		S("숨바꼭질 — 덤불 뒤에 하나씩, 튀어나오기 전에 찾아라", [
			W(STAND, row(CACTUS, 3, -95, 200, {"wake": NEAR, "hold": 14.0}) + pair(GNAT, 100, -258)
				+ at(MOLE, 0, -180, {"wake": NEAR, "hold": 0.8}) + at(FROG, -200, -180, {"wake": NEAR, "hold": 2.6}) + at(FROG, 200, -180, {"wake": NEAR, "hold": 4.4})
				+ at(CHARGER, 100, -335, {"wake": NEAR, "hold": 6.2, "elite": &"swift"}) + at(HEN, -100, -335, {"wake": NEAR, "hold": 8.0}), {"left": 4, "time": 24.0}),
			W(BOTTOM, row(GNAT, 6, 420, 90), {"left": 3, "time": 12.0}),
			W(TOP, pair(MONKEY, 215, -395) + row(CRAB, 3, -290, 170) + row(GNAT, 4, -190, 110), {"left": 2, "time": 18.0}),
			W(SIDES, at(PIGEON, -235, -240) + at(HEN, 225, -200) + at(PIGEON, -235, -100) + at(FOX, 232, -60) + at(FROG, -235, 60, {"elite": &"steel"}) + at(PIGEON, 235, 70), {"left": 2, "time": 18.0}),
			W(TOP, at(CACTUS, 0, -190, {"elite": &"volatile"}) + pair(CACTUS, 180, -230) + at(HEN, 0, -300) + pair(CHARGER, 180, -335) + pair(MONKEY, 70, -395)),
		]),
		# 40 — boss slot: the one who spills his ink and runs. He is the head, frogs and gnats are his eight arms. An arm that is cut
		#      off is a way in; dry floor is worth more than one blow more.
		S("먹튀 문어 — 다리부터 자르고, 마른 바닥을 아껴라", [
			W(STAND, champ(SQUID, 0, -245, &"swift", "먹튀 문어", {"hp_mul": 5.2}) + ring(GNAT, 8, 0, -245, 98, 22.5) + pair(FROG, 166, -245) + at(FROG, 0, -79) + at(GNAT, 0, -411)
				+ ring(GNAT, 4, 0, -245, 166, 45), {"left": 4, "time": 24.0}),
			W(SIDES, at(CRAB, -215, -190, {"elite": &"steel"}) + at(GNAT, 235, -200) + at(GNAT, 235, -120) + at(GNAT, 235, -40) + at(SPIDER, -230, 0), {"left": 2, "time": 17.0}),
			W(TOP, row(PIGEON, 3, -360, 180) + row(GNAT, 5, -220, 100), {"left": 2, "time": 17.0}),
			W(DROP, at(CLOUD, 0, -340) + pair(FROG, 160, -300, {"elite": &"swift"}) + ring(GNAT, 3, 0, -190, 80, 90), {"left": 2, "time": 17.0}),
			W(TOP, at(CACTUS, 0, -220, {"elite": &"volatile"}) + pair(PIGEON, 180, -290) + pair(GNAT, 80, -340) + pair(GNAT, 90, -160)),
		]),
		# 41 — the bullring: a round of spectators with four gates in it, two for the bulls and two for what rolls, and in the
		#      middle, instead of a red cloth, somebody who must not be touched. Stand so that two gates look at each other
		#      through the hero, then step aside. The stands throw what they have.
		S("투우장 — 문은 넷, 소는 둘. 가운데 놈은 건들지 마라", [
			W(STAND, at(CACTUS, 0, -215, {"elite": &"volatile"}) + pair(ROLLER, 215, -90) + pair(CHARGER, 205, -290, {"elite": &"swift"})
				+ arc(GNAT, 7, 0, 60, 470, 245, 295) + pair(GNAT, 268, -220) + pair(GNAT, 268, -160), {"left": 4, "time": 24.0}),
			W(TOP, pair(MONKEY, 190, -395) + at(HEN, -95, -290) + at(FOX, 95, -290) + row(GNAT, 5, -190, 100), {"left": 2, "time": 19.0}),
			W(DROP, ring(PIGEON, 3, 0, -150, 180, -90) + ring(GNAT, 3, 0, -150, 180, -30) + at(CACTUS, 0, -150), {"left": 2, "time": 17.0}),
			W(SIDES, at(CHARGER, 232, -160, {"elite": &"steel"}) + at(CHARGER, -232, 20) + at(PORCUPINE, -230, -190) + at(CRAB, 215, 0), {"left": 2, "time": 18.0}),
			W(TOP, pair(MORTAR, 190, -405) + at(CACTUS, 0, -300, {"elite": &"steel"}) + pair(CACTUS, 160, -270) + row(GNAT, 6, -180, 90)),
		]),
		# 42 — playing catch across the corners: two throwers one way, two tongues the other, and the balls in a big X between them.
		#      The middle is where every lane crosses: take one corner, and its neighbour next.
		S("캐치볼 — 한가운데는 네 번 맞는 자리, 구석부터 잡아라", [
			W(STAND, at(MONKEY, -230, -390) + at(MONKEY, 230, -70) + at(FROG, 230, -390) + at(FROG, -230, -70) + pair(GNAT, 165, -335) + pair(GNAT, 165, -125) + pair(GNAT, 100, -285) + pair(GNAT, 100, -175)
				+ pair(ROLLER, 48, -230), {"left": 3, "time": 20.0}),
			W(SIDES, at(CRAB, -215, -190, {"elite": &"swift"}) + at(CRAB, 215, -190) + at(FROG, 235, 20) + at(CRAB, 0, -330, {"arrive": TOP}) + at(GNAT, -235, 20), {"left": 2, "time": 18.0}),
			W(TOP, pair(CACTUS, 100, -240, {"elite": &"steel"}) + pair(BEAVER, 190, -350) + pair(GNAT, 60, -340), {"left": 2, "time": 20.0}),
			W(LEFT, at(MONKEY, -230, -330) + at(FROG, -235, -190) + at(FROG, -235, -60) + at(FROG, -235, 70), {"left": 2, "time": 16.0}),
			W(RIGHT, at(CHARGER, 232, -220, {"elite": &"swift"}) + at(CHARGER, 232, -70) + at(PIGEON, 235, 70) + at(PIGEON, 140, -145), {"left": 2, "time": 17.0}),
			W(TOP, pair(MONKEY, 215, -395) + at(CRAB, 0, -260, {"elite": &"volatile"}) + pair(CRAB, 170, -260) + row(GNAT, 6, -170, 85)),
		]),
		# 43 — the frogs in the well: three long tongues inside a round wall of gnats, and two of its stones are loose. They roll away
		#      over the hero, the frogs come after them and have never seen anything but the sky. Then the bank of the pond:
		#      claws, hens, ink.
		S("우물 안 개구리 — 굴러 나오는 돌부터 비키고, 혀는 그다음", [
			W(STAND, at(GNAT, 0, -407) + pair(GNAT, 101, -374) + pair(GNAT, 164, -288) + pair(ROLLER, 164, -182) + pair(GNAT, 101, -96) + at(GNAT, 0, -63)
				+ at(FROG, 0, -300) + pair(FROG, 62, -200, {"elite": &"swift"}), {"left": 3, "time": 24.0}),
			W(SIDES, at(CRAB, -215, -200) + at(CRAB, 215, -200, {"elite": &"steel"}) + at(CRAB, 215, 20) + at(GNAT, -235, -60) + at(GNAT, -235, 20), {"left": 2, "time": 18.0}),
			W(TOP, at(SPIDER, -110, -340) + at(HEN, 110, -340) + pair(CHARGER, 215, -370) + arc(GNAT, 5, 0, -330, 160, 25, 155), {"left": 2, "time": 18.0}),
			W(TOP, at(CLOUD, -180, -395) + at(SQUID, 180, -385) + at(CACTUS, 0, -240, {"elite": &"volatile"}) + pair(CACTUS, 150, -240), {"left": 2, "time": 20.0}),
			W(LEFT, at(FROG, -235, -230) + at(ROLLER, -232, -100) + at(FROG, -235, 30, {"elite": &"split"}) + at(FROG, -120, -160), {"left": 2, "time": 17.0}),
			W(TOP, row(CRAB, 3, -290, 170) + at(ROLLER, 0, -390) + pair(HEN, 105, -385) + row(GNAT, 6, -180, 90)),
		]),
		# 44 — a breather: a tray of eggs. Fifteen gnats lie in it in rows and two hens stand behind it and lay more. Sweep the
		#      tray, but do not let the hens sit. Then the egg thieves, from below and from the sides.
		S("달걀 한 판 — 쓸어 담되, 뒤에서 더 낳기 전에", [
			W(STAND, block(GNAT, 5, 3, 0, -190, 96, 76) + pair(HEN, 100, -375), {"left": 4, "time": 20.0}),
			W(SIDES, pair(ROLLER, 232, -240) + at(CRAB, -215, -40, {"elite": &"swift"}) + at(GNAT, 235, -120) + at(GNAT, 235, -40), {"left": 2, "time": 16.0}),
			W(BOTTOM, row(GNAT, 5, 420, 110), {"left": 2, "time": 10.0}),
			W(TOP, pair(CRAB, 105, -340, {"elite": &"steel"}) + row(PIGEON, 3, -230, 170), {"left": 2, "time": 18.0}),
			W(RIGHT, at(CHARGER, 232, -190, {"elite": &"steel"}) + at(CHARGER, 232, -20) + at(CACTUS, 130, -105) + at(GNAT, 235, 60) + at(GNAT, 235, -290), {"left": 2, "time": 18.0}),
			W(TOP, at(HEN, 0, -390) + pair(CRAB, 105, -320) + arc(GNAT, 7, 0, -360, 190, 20, 160)),
		]),
		# 45 — boss slot: the man who owns every hole in the ground. His plot is staked out with two pots and a fence of gnats, and
		#      nobody else may dig there: between two of his dives there is always time to hit him. He is under the hero's feet or he is stuck in his own hole: walk, turn, strike.
		S("땅부자 김씨 — 서 있으면 자릿세 받는다, 계속 걸어라", [
			W(STAND, champ(MOLE, 0, -240, &"steel", "땅부자 김씨", {"hp_mul": 6.7}) + pair(CACTUS, 185, -85, {"wake": NEAR, "hold": 12.0}) + pair(GNAT, 185, -395)
				+ row(GNAT, 3, -395, 90) + row(GNAT, 3, -85, 90) + pair(GNAT, 185, -290) + pair(GNAT, 185, -190), {"left": 4, "time": 26.0}),
			W(RIGHT, at(CHARGER, 232, -200, {"elite": &"steel"}) + at(CHARGER, 232, -50, {"elite": &"swift"}) + col(GNAT, 5, 155, -280, 80), {"left": 2, "time": 17.0}),
			W(TOP, at(MORTAR, 0, -410) + at(CACTUS, 0, -270, {"elite": &"steel"}) + pair(GNAT, 90, -230) + pair(GNAT, 175, -270), {"left": 2, "time": 18.0}),
			W(LEFT, at(HEN, -225, -220) + at(ROLLER, -232, -110) + at(BEAVER, -225, 0) + at(ROLLER, -115, -165) + at(GNAT, -120, -55), {"left": 2, "time": 18.0}),
			W(TOP, at(CACTUS, 0, -230, {"elite": &"volatile"}) + pair(CHARGER, 180, -310) + row(GNAT, 6, -150, 90)),
		]),
		# 46 — the turtle ship: a bull for a figurehead, oars of crabs and gnats, spikes on the deck and two cannons at the stern.
		#      The oars leave first, the spikes stay on deck until somebody comes near: go round them to the guns. Gulls and
		#      what lives in the sea in between; the second ship is smaller.
		S("거북선 — 노를 피해 옆으로 돌아 대포부터", [
			W(STAND, at(CHARGER, 0, -85, {"elite": &"steel"}) + pair(CACTUS, 50, -190, {"wake": NEAR, "hold": 10.0}) + at(CACTUS, 0, -290, {"wake": NEAR, "hold": 10.0}) + pair(MORTAR, 62, -395)
				+ pair(CRAB, 185, -265) + pair(GNAT, 185, -345) + pair(GNAT, 185, -185) + pair(GNAT, 130, -110), {"left": 4, "time": 26.0}),
			W(SIDES, at(PIGEON, -235, -220) + at(PIGEON, 235, -120) + at(PIGEON, -235, 0) + at(GNAT, 235, -20) + at(GNAT, 235, 60) + at(GNAT, -235, -110), {"left": 2, "time": 15.0}),
			W(LEFT, at(CHARGER, -232, -190, {"elite": &"swift"}) + at(CRAB, -215, -30) + at(PORCUPINE, -120, -110) + at(PIGEON, -235, 80), {"left": 2, "time": 17.0}),
			W(TOP, pair(SQUID, 190, -390) + at(CRAB, 0, -280, {"elite": &"steel"}) + pair(GNAT, 95, -330) + row(GNAT, 6, -180, 90), {"left": 2, "time": 20.0}),
			W(RIGHT, at(ROLLER, 232, -290) + at(PIGEON, 235, -200) + at(ROLLER, 232, -110) + at(PIGEON, 235, -20) + at(PIGEON, 130, -155), {"left": 2, "time": 17.0}),
			W(TOP, at(MORTAR, 0, -405) + pair(CACTUS, 60, -300, {"elite": &"volatile"}) + pair(CRAB, 190, -280) + row(GNAT, 5, -180, 100)),
		]),
		# 47 — the crossing: four lanes, one behind the other, each with a traffic of its own and each shifted against the next. Up
		#      to the bulls lane by lane; then the traffic comes from the left, and then from the right, and then from both.
		S("횡단보도 — 왼쪽 보고 오른쪽 보고, 한 줄씩 건너라", [
			W(STAND, row(CRAB, 3, -75, 160, {}, -70) + at(ROLLER, -50, -180) + at(ROLLER, 170, -180) + at(GNAT, -150, -180) + at(GNAT, 60, -180)
				+ at(HEN, -170, -285) + at(HEN, 50, -285) + at(GNAT, -60, -285) + at(GNAT, 150, -285)
				+ row(CHARGER, 2, -395, 220, {"wake": MIDLINE, "hold": 7.0}, 70) + at(GNAT, -140, -395) + at(GNAT, 70, -395), {"left": 4, "time": 26.0}),
			W(LEFT, at(FROG, -120, -230) + at(FROG, -235, -230) + at(PIGEON, -120, -90) + at(PIGEON, -235, -90) + at(FROG, -235, 30, {"elite": &"swift"}), {"left": 2, "time": 17.0}),
			W(RIGHT, at(CRAB, 215, -290, {"elite": &"steel"}) + at(CRAB, 90, -290) + at(CHARGER, 232, -130, {"elite": &"swift"}) + at(GNAT, 130, -200) + at(GNAT, 235, -30) + at(GNAT, 235, 40), {"left": 2, "time": 18.0}),
			W(TOP, pair(MONKEY, 200, -395) + at(CRAB, 0, -250, {"elite": &"swift"}) + pair(CACTUS, 110, -310) + pair(GNAT, 90, -180) + pair(GNAT, 170, -200), {"left": 2, "time": 19.0}),
			W(SIDES, at(CHARGER, -232, -240) + at(CHARGER, 232, -130, {"elite": &"steel"}) + at(ROLLER, -232, 0) + at(PORCUPINE, 230, 60, {"elite": &"swift"}), {"left": 2, "time": 17.0}),
			W(TOP, row(PIGEON, 3, -380, 170) + at(HEN, 0, -280) + row(GNAT, 7, -170, 80)),
		]),
		# 48 — thunder has got into the herd: a bolt of lightning between two clouds, a bull at either end of it, sparks of gnats along
		#      its kinks. Walk one way because of the clouds, step out of the lanes because of the bulls: slantwise does both.
		#      The hens have heard it too.
		S("천둥에 놀란 소 떼 — 비스듬히 걸으면 둘 다 비켜 간다", [
			W(STAND, pair(CLOUD, 200, -395) + at(CHARGER, 80, -400, {"elite": &"swift"}) + at(GNAT, 48, -332) + at(GNAT, 12, -278) + at(GNAT, -30, -228) + at(GNAT, 32, -216) + at(GNAT, 90, -205)
				+ at(GNAT, 55, -150) + at(CHARGER, 10, -80, {"elite": &"swift"}) + pair(FROG, 200, -210), {"left": 3, "time": 24.0}),
			W(SIDES, at(HEN, -225, -160) + at(FOX, 230, -30) + at(PIGEON, 235, -200) + at(PIGEON, -235, 60) + pair(GNAT, 235, -290), {"left": 2, "time": 18.0}),
			W(TOP, at(CRAB, 0, -260, {"elite": &"swift"}) + pair(CRAB, 170, -260) + pair(GNAT, 85, -330) + row(GNAT, 4, -160, 110), {"left": 2, "time": 19.0}),
			W(LEFT, at(CHARGER, -232, -230) + at(CACTUS, -130, -110) + at(CHARGER, -232, 30, {"elite": &"steel"}) + at(GNAT, -130, -230) + at(GNAT, -130, 10), {"left": 2, "time": 18.0}),
			W(DROP, pair(ROLLER, 120, -290) + at(FROG, 0, -190, {"elite": &"steel"}) + pair(GNAT, 120, -110) + pair(GNAT, 60, -290), {"left": 2, "time": 18.0}),
			W(TOP, pair(CLOUD, 90, -395) + at(CHARGER, -200, -340) + at(CHARGER, 200, -340, {"elite": &"volatile"}) + pair(HEN, 85, -285) + pair(CRAB, 190, -240) + row(GNAT, 5, -170, 100)),
		]),
		# 49 — the whirl: small ones at its heart, bigger and bigger ones on the way out, round and round. It unwinds from the inside:
		#      go with it, along its outer arm. Every corner of the zoo sends somebody once more.
		S("회오리 — 도는 쪽으로 같이 돌면서 바깥부터 벗겨라", [
			W(STAND, at(GNAT, -11, -171) + at(GNAT, -68, -191) + at(GNAT, -86, -252) + at(GNAT, -43, -312) + at(GNAT, 42, -326) + at(FROG, 116, -267) + at(FROG, 119, -169) + at(PIGEON, 36, -95)
				+ at(PIGEON, -89, -105) + at(MOLE, -170, -206) + at(CRAB, -150, -325, {"elite": &"swift"}) + at(HEN, -25, -410) + at(HEN, 145, -372) + at(CHARGER, 224, -225, {"elite": &"steel"}), {"left": 4, "time": 26.0}),
			W(RIGHT, at(PIGEON, 235, -340) + at(ROLLER, 232, -210) + at(SPIDER, 230, -60) + at(CRAB, 110, -130) + at(FROG, 235, 80, {"elite": &"split"}), {"left": 2, "time": 18.0}),
			W(TOP, pair(SQUID, 195, -390) + pair(CACTUS, 90, -280) + row(GNAT, 6, -180, 90), {"left": 2, "time": 19.0}),
			W(LEFT, at(MONKEY, -230, -340) + at(CHARGER, -232, -220) + at(CHARGER, -232, -70, {"elite": &"swift"}) + at(PIGEON, -235, 60) + at(PIGEON, -125, -145), {"left": 2, "time": 17.0}),
			W(TOP, pair(MORTAR, 185, -405) + at(CRAB, 0, -260, {"elite": &"volatile"}) + at(CRAB, -170, -270) + at(BEAVER, 170, -270) + pair(GNAT, 60, -370), {"left": 2, "time": 20.0}),
			W(DROP, at(CACTUS, 0, -150, {"elite": &"steel"}) + ring(GNAT, 8, 0, -150, 115, 0) + ring(PIGEON, 3, 0, -150, 200, -90)),
		]),
		# 50 — the last boss slot of the land: the head of the herd, and the formation is his head. Two horns, pill bugs at the root and
		#      gnats up to the sting, a gnat for either ear, crabs for nostrils. Then everybody who got out comes by once more, and the
		#      end is a stampede behind a cloud of gnats.
		S("우두머리 — 뿔 사이로 들어가지 말고, 벽에 박히면 몰아쳐라", [
			W(STAND, champ(CHARGER, 0, -265, &"steel", "우두머리", {"hp_mul": 5.9}) + pair(ROLLER, 106, -325) + pair(GNAT, 164, -350) + pair(GNAT, 213, -380) + pair(GNAT, 262, -410)
				+ pair(GNAT, 160, -245) + pair(CRAB, 62, -115) + row(GNAT, 3, -35, 70), {"left": 4, "time": 26.0}),
			W(TOP, at(SQUID, 0, -390) + at(FOX, -120, -310) + at(MONKEY, 120, -330) + row(GNAT, 5, -190, 100), {"left": 2, "time": 20.0}),
			W(SIDES, at(CRAB, -215, -160, {"elite": &"steel"}) + at(PORCUPINE, 230, -60, {"elite": &"steel"}) + at(GNAT, 235, -200) + at(GNAT, 235, 20) + at(GNAT, -235, 0), {"left": 2, "time": 18.0}),
			W(TOP, at(CLOUD, 0, -395) + at(CACTUS, 0, -230, {"elite": &"volatile"}) + pair(PIGEON, 150, -300) + pair(GNAT, 90, -170), {"left": 2, "time": 18.0}),
			W(TOP, at(MORTAR, 0, -410) + at(CHARGER, -140, -340, {"elite": &"swift"}) + at(CHARGER, 140, -340, {"elite": &"swift"}) + row(GNAT, 6, -200, 90)),
		]),
	]
