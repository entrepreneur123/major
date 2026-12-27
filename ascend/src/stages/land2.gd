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
		S("연못가 메롱개구리 — 혀가 뻗는 줄에서 비켜라", [
			W(STAND, at(FROG, 0, -355) + pair(FROG, 165, -190) + ring(GNAT, 3, 0, -240, 58, 90), {"left": 2, "time": 16.0}),
			W(SIDES, col(GNAT, 3, -235, -200, 120) + col(GNAT, 3, 235, -140, 120), {"left": 2, "time": 12.0}),
			W(DROP, at(FROG, -150, -70) + at(FROG, 115, -215) + row(GNAT, 3, -330, 130), {"left": 2, "time": 14.0}),
			W(TOP, row(FROG, 3, -270, 170) + row(GNAT, 2, -170, 170)),
		]),
		# 3 — two clouds of gnats with a gap between them, and a frog looking through the gap. Then frogs come down like
		#     stairs, first from one side, then from the other.
		S("앵앵이 구름 둘 — 그 사이로 혀가 나온다", [
			W(STAND, ring(GNAT, 5, -150, -200, 74, -90) + ring(GNAT, 5, 150, -200, 74, -90) + at(FROG, 0, -370), {"left": 3, "time": 15.0}),
			W(LEFT, at(FROG, -232, -290) + at(FROG, -150, -180) + at(FROG, -68, -70), {"left": 2, "time": 14.0}),
			W(RIGHT, at(FROG, 232, -240) + at(FROG, 150, -130) + col(GNAT, 4, 235, -100, 70), {"left": 3, "time": 14.0}),
			W(DROP, ring(GNAT, 8, 0, -110, 185) + at(FROG, 0, -150)),
		]),
		# 4 — 닭둘기 debut: birds on a wire, three who are friends and one who is not. Step out of the row, hit where they land.
		S("전깃줄의 닭둘기 — 비켜섰다가 내려앉으면 친다", [
			W(STAND, row(PIGEON, 3, -365, 92, {}, -135) + at(PIGEON, 215, -365), {"left": 2, "time": 16.0}),
			W(SIDES, pair(FROG, 235, -160) + pair(FROG, 235, 20), {"left": 3, "time": 14.0}),
			W(TOP, pair(PIGEON, 150, -330) + row(GNAT, 5, -200, 95), {"left": 2, "time": 14.0}),
			W(DROP, ring(GNAT, 6, 0, -120, 175) + pair(FROG, 60, -120)),
		]),
		# 5 — boss: the great drooler at the top and a file of gnats flying straight into his mouth. Stand beside that file,
		#     never in it. Two pigeons and three little frogs see to it that nobody stays in one place.
		S("침 질질 메롱개구리 — 혀만 비키면 반은 이겼다", [
			W(STAND, champ(FROG, 0, -330, &"steel", "침 좀 닦아") + col(GNAT, 5, 0, -235, 60) + pair(FROG, 185, -245), {"left": 3, "time": 20.0}),
			W(SIDES, pair(PIGEON, 232, -130) + pair(GNAT, 235, 60), {"left": 3, "time": 14.0}),
			W(TOP, row(FROG, 3, -290, 165), {"left": 2, "time": 14.0}),
			W(DROP, pair(PIGEON, 150, -330) + arc(GNAT, 5, 0, -260, 200, 20, 160)),
		]),
		# 6 — 뿔났소 debut: one bull, driven mad by the gnats round him. Then two from opposite corners, one lane after the other.
		S("앵앵이 꼬인 뿔났소 — 미끄러질 때가 칠 때다", [
			W(STAND, at(CHARGER, 0, -275) + ring(GNAT, 6, 0, -275, 105, -90), {"left": 2, "time": 15.0}),
			W(SIDES, at(CHARGER, -225, -270) + at(CHARGER, 225, -40) + at(GNAT, -235, -40) + at(GNAT, 235, -270), {"left": 2, "time": 16.0}),
			W(TOP, row(FROG, 3, -260, 165) + at(PIGEON, 0, -390), {"left": 2, "time": 14.0}),
			W(SIDES, at(CHARGER, 225, -210) + pair(FROG, 235, 50), {"left": 2, "time": 14.0}),
			W(TOP, wedge(PIGEON, 2, 0, -270, 210, 100) + row(GNAT, 4, -170, 110)),
		]),
		# 7 — a flight of pigeons in a V, then what lives on the ground crosses from both sides at once.
		S("닭둘기 편대 — 한 마리 비키고 한 마리 잡아라", [
			W(STAND, at(PIGEON, 0, -150) + pair(PIGEON, 105, -245) + pair(PIGEON, 210, -340), {"left": 2, "time": 18.0}),
			W(LEFT, col(GNAT, 5, -235, -280, 80), {"time": 0.8}),
			W(RIGHT, col(FROG, 3, 235, -240, 150), {"left": 3, "time": 14.0}),
			W(TOP, pair(CHARGER, 160, -330) + row(GNAT, 4, -220, 90), {"left": 2, "time": 15.0}),
			W(TOP, at(PIGEON, 0, -380) + pair(PIGEON, 110, -290) + pair(FROG, 200, -180)),
		]),
		# 8 — 콩벌레 debut: two marbles in opposite corners and four gnats between them. Read the whole way
		#     on the floor, not only its first piece.
		S("콩벌레 구슬치기 — 튕겨 돌아오는 길까지 봐라", [
			W(STAND, at(ROLLER, -195, -340) + at(ROLLER, 195, -160) + at(GNAT, 0, -340) + at(GNAT, 0, -160) + pair(GNAT, 90, -250), {"left": 2, "time": 17.0}),
			W(SIDES, pair(FROG, 235, -200) + pair(FROG, 235, -10), {"left": 3, "time": 14.0}),
			W(TOP, at(ROLLER, -130, -370) + at(ROLLER, 160, -270) + at(PIGEON, 20, -300) + row(GNAT, 3, -170, 130), {"left": 3, "time": 15.0}),
			W(SIDES, pair(PIGEON, 232, -240) + at(CHARGER, -225, 30) + at(CHARGER, 225, -90), {"left": 2, "time": 15.0}),
			W(TOP, at(ROLLER, 0, -390) + row(FROG, 3, -250, 165)),
		]),
		# 9 — the frogs' choir in a bow, their conductor (a pigeon) before them, the one with the big voice in the middle: the
		#     first elite of the run, and the farthest away.
		S("개구리 합창단 — 가운데 목청 큰 놈을 조심해라", [
			W(STAND, at(FROG, 0, -365, {"elite": &"steel"}) + pair(FROG, 120, -325) + pair(FROG, 200, -225) + at(PIGEON, 0, -180), {"left": 3, "time": 20.0}),
			W(SIDES, pair(ROLLER, 230, -60) + pair(GNAT, 235, 80), {"left": 2, "time": 14.0}),
			W(TOP, row(PIGEON, 3, -340, 170) + row(GNAT, 6, -220, 85), {"left": 3, "time": 14.0}),
			W(LEFT, at(CHARGER, -225, -170) + at(CHARGER, -225, 50), {"time": 0.8}),
			W(RIGHT, at(FROG, 235, -230) + at(FROG, 235, -60), {"left": 2, "time": 15.0}),
			W(DROP, ring(GNAT, 8, 0, -110, 190) + at(FROG, 0, -130)),
		]),
		# 10 — boss: the bull in his barn, a rail of gnats before him and a calf in the stall on either side. The stalls open
		#      when the hero crosses the midline, or when he waits too long: go in late and there is one lane to read, go in early and there are more.
		S("쇠뿔도 단김에 — 미끄러지는 놈을 바로 몰아쳐라", [
			W(STAND, champ(CHARGER, 0, -300, &"swift", "쇠뿔도 단김에") + pair(CHARGER, 205, -370, {"wake": MIDLINE, "hold": 8.0}) + row(GNAT, 6, -165, 88), {"left": 3, "time": 24.0}),
			W(SIDES, pair(PIGEON, 232, -190) + pair(FROG, 235, 0), {"left": 3, "time": 14.0}),
			W(TOP, pair(ROLLER, 140, -330) + row(GNAT, 4, -210, 110), {"left": 3, "time": 14.0}),
			W(SIDES, col(FROG, 2, -235, -230, 160) + col(FROG, 2, 235, -120, 160)),
		]),
		# 11 — 꼬꼬댁 debut: a hen house with a roof of gnats, two hens at home. Hit her while she sits, or break the egg.
		S("꼬꼬댁네 닭장 — 앉으면 때리고, 낳은 알은 바로 깨라", [
			W(STAND, at(GNAT, 0, -412) + pair(GNAT, 90, -365) + pair(GNAT, 180, -315) + pair(HEN, 85, -235), {"left": 2, "time": 18.0}),
			W(SIDES, pair(FROG, 235, -180) + pair(FROG, 235, 10), {"left": 3, "time": 14.0}),
			W(TOP, at(HEN, 0, -290) + ring(GNAT, 4, 0, -290, 84, 45) + pair(PIGEON, 185, -340), {"left": 3, "time": 15.0}),
			W(SIDES, pair(CHARGER, 225, -110) + pair(GNAT, 235, 30) + pair(GNAT, 235, 110), {"left": 2, "time": 15.0}),
			W(TOP, at(HEN, 0, -385) + pair(FROG, 160, -290) + at(FROG, 0, -250, {"elite": &"swift"}) + pair(PIGEON, 225, -390)),
		]),
		# 12 — the bowling alley: ten pins in the middle, and it is the other side that has the balls.
		S("볼링장 — 핀은 쓸고, 굴러오는 공은 비켜라", [
			W(STAND, wedge(GNAT, 4, 0, -190, 84, 74) + pair(ROLLER, 215, -150), {"left": 3, "time": 17.0}),
			W(SIDES, at(FROG, -235, -150, {"elite": &"steel"}) + col(FROG, 2, 235, -210, 190) + at(GNAT, -235, 20), {"left": 2, "time": 15.0}),
			W(TOP, pair(HEN, 130, -350) + arc(GNAT, 5, 0, -360, 205, 30, 150), {"left": 3, "time": 15.0}),
			W(RIGHT, at(ROLLER, 230, -240) + at(ROLLER, 230, -40), {"time": 0.8}),
			W(LEFT, at(PIGEON, -232, -300) + at(PIGEON, -232, -140), {"left": 2, "time": 15.0}),
			W(TOP, pair(CHARGER, 190, -350) + pair(FROG, 70, -270) + row(GNAT, 3, -170, 130)),
		]),
		# 13 — awakening (and the start of a player who has finished a land): the zoo gate is open and everything pours out of it,
		#      the wider the nearer: two bulls for gate posts, a hen, frogs, and a front of gnats. A crowd for the new power.
		S("동물원 문이 열렸다 — 새 힘으로 몽땅 쓸어라", [
			W(STAND, pair(CHARGER, 80, -405) + at(HEN, 0, -320) + pair(FROG, 120, -305) + pair(FROG, 62, -215) + pair(GNAT, 180, -215) + row(GNAT, 7, -125, 86), {"left": 4, "time": 20.0}),
			W(SIDES, pair(PIGEON, 232, -240) + pair(PIGEON, 232, -50), {"left": 2, "time": 14.0}),
			W(TOP, at(HEN, 0, -370) + wedge(GNAT, 3, 0, -130, 100, 80), {"left": 3, "time": 15.0}),
			W(SIDES, pair(ROLLER, 230, -170) + at(FROG, -235, 30, {"elite": &"swift"}) + at(FROG, 235, 30), {"left": 3, "time": 15.0}),
			W(DROP, ring(GNAT, 10, 0, -110, 200) + pair(CHARGER, 80, -150)),
		]),
		# 14 — 옆집꽃게 debut: the beach, two rows of little waves and two crabs behind them. A step up or down, never along.
		S("바닷가 옆집꽃게 — 양옆 말고 위아래에서 쳐라", [
			W(STAND, pair(CRAB, 125, -310) + row(GNAT, 3, -205, 168) + row(GNAT, 4, -135, 168), {"left": 2, "time": 17.0}),
			W(TOP, row(PIGEON, 3, -350, 165) + pair(FROG, 85, -220), {"left": 3, "time": 15.0}),
			W(LEFT, at(CRAB, -215, -200) + at(GNAT, -235, -90) + at(GNAT, -235, -20), {"time": 0.8}),
			W(RIGHT, at(CRAB, 215, -40) + at(GNAT, 235, -220) + at(GNAT, 235, -150), {"left": 2, "time": 15.0}),
			W(SIDES, pair(ROLLER, 230, -230) + at(FROG, -235, 0) + at(FROG, 235, 0, {"elite": &"volatile"}) + pair(GNAT, 235, -150) + pair(GNAT, 235, -75), {"left": 3, "time": 15.0}),
			W(TOP, at(CRAB, 0, -345) + pair(CRAB, 175, -235) + row(GNAT, 4, -150, 130)),
		]),
		# 15 — boss: the chairwoman of the house meeting in a nest of gnats. She will not be hurried off an egg, so the eggs are
		#      the clock: break them, then her.
		S("반상회장 꼬꼬댁 — 알부터 깨고 틈틈이 쳐라", [
			W(STAND, champ(HEN, 0, -320, &"", "반상회장", {"hp_mul": 6.6}) + arc(GNAT, 7, 0, -315, 145, 8, 172) + pair(PIGEON, 220, -390), {"left": 3, "time": 24.0}),
			W(SIDES, pair(CRAB, 215, -100) + pair(GNAT, 235, 60), {"left": 3, "time": 15.0}),
			W(TOP, pair(HEN, 150, -330) + pair(FROG, 90, -220), {"left": 3, "time": 15.0}),
			W(SIDES, at(CHARGER, -225, -210) + at(CHARGER, 225, 0) + col(GNAT, 2, -235, -20, 80) + col(GNAT, 2, 235, -220, 80)),
		]),
		# 16 — a breather: one biscuit, six pigeons in a ring who look at nothing else, and a frog that already has it in its mouth.
		S("과자 하나에 닭둘기 여섯 — 한 놈씩 떼어 내라", [
			W(STAND, at(PIGEON, 0, -385) + pair(PIGEON, 115, -320) + pair(PIGEON, 115, -190) + at(PIGEON, 0, -125) + at(FROG, 0, -255, {"elite": &"steel"}), {"left": 3, "time": 22.0}),
			W(SIDES, at(CRAB, -215, -190) + at(CRAB, 215, -10) + pair(GNAT, 235, 90), {"left": 2, "time": 15.0}),
			W(SIDES, col(GNAT, 3, -235, 60, 80) + col(GNAT, 3, 235, 120, 80), {"left": 3, "time": 11.0}),
			W(TOP, at(ROLLER, 0, -390) + at(ROLLER, 0, -180) + ring(GNAT, 3, -150, -270, 60, 90) + ring(GNAT, 3, 150, -270, 60, 90), {"left": 3, "time": 15.0}),
			W(SIDES, pair(PIGEON, 232, -200) + pair(CHARGER, 225, 10)),
		]),
		# 17 — 땅굴김씨 debut: whack-a-mole. A board of nine holes: three moles, four gnats, two that are empty. Keep walking
		#      until he is out, then hit him.
		S("두더지 잡기 — 땅속으로 오면 계속 걷고, 나오면 친다", [
			W(STAND, at(MOLE, -150, -370) + at(MOLE, 150, -260) + at(MOLE, 0, -150) + at(GNAT, 0, -370) + at(GNAT, -150, -260) + at(GNAT, 0, -260) + at(GNAT, 150, -150), {"left": 2, "time": 18.0}),
			W(TOP, row(FROG, 4, -270, 135) + pair(GNAT, 130, -370), {"left": 3, "time": 14.0}),
			W(SIDES, pair(CRAB, 215, -170) + at(MOLE, -232, 50), {"left": 2, "time": 15.0}),
			W(TOP, pair(HEN, 130, -330) + row(GNAT, 6, -200, 90), {"left": 3, "time": 15.0}),
			W(SIDES, pair(ROLLER, 230, -190) + pair(PIGEON, 232, 0), {"left": 2, "time": 15.0}),
			W(DROP, at(MOLE, 0, -110) + at(FROG, -160, -250) + at(FROG, 160, -250, {"elite": &"swift"})),
		]),
		# 18 — the stampede: a herd in one long slant, the strongest in front. Let them past, hit them in the back;
		#      the second herd comes from the left, the last things to dodge come from the right.
		S("소 떼가 온다 — 하나씩 흘려보내고 뒤를 쳐라", [
			W(STAND, at(CHARGER, -225, -400) + at(CHARGER, -115, -340) + at(CHARGER, -5, -275) + at(CHARGER, 105, -210) + at(CHARGER, 215, -140, {"elite": &"steel"}), {"left": 2, "time": 24.0}),
			W(RIGHT, col(FROG, 3, 235, -240, 150) + col(GNAT, 3, 175, -165, 75), {"left": 3, "time": 14.0}),
			W(LEFT, col(CHARGER, 3, -225, -260, 150) + col(GNAT, 3, -165, -185, 75), {"left": 3, "time": 16.0}),
			W(TOP, pair(MOLE, 110, -370) + pair(CRAB, 185, -230) + row(GNAT, 3, -160, 95), {"left": 3, "time": 15.0}),
			W(RIGHT, at(ROLLER, 230, -250) + at(ROLLER, 230, -60), {"time": 0.8}),
			W(LEFT, at(PIGEON, -232, -330) + at(PIGEON, -232, -170), {"left": 2, "time": 15.0}),
			W(TOP, at(HEN, 0, -360) + wedge(GNAT, 3, 0, -130, 100, 75)),
		]),
		# 19 — 건들지마 debut: a balcony with three flower pots and two pigeons on the rail behind them. The pots stand in the way
		#      and hit back only when they are hit: count the blows.
		S("베란다 화분 셋 — 때리다가 부풀면 물러나라", [
			W(STAND, row(CACTUS, 3, -205, 185) + pair(PIGEON, 92, -330), {"left": 3, "time": 22.0}),
			W(SIDES, col(FROG, 2, -235, -120, 150) + col(FROG, 2, 235, -230, 150), {"left": 3, "time": 14.0}),
			W(TOP, pair(CRAB, 90, -270) + arc(GNAT, 7, 0, -170, 215, 195, 345), {"left": 3, "time": 15.0}),
			W(LEFT, at(CACTUS, -230, -80) + at(GNAT, -235, -220) + at(GNAT, -235, 40), {"time": 0.8}),
			W(RIGHT, at(MOLE, 232, -220) + at(MOLE, 232, 20), {"left": 2, "time": 15.0}),
			W(TOP, at(HEN, 0, -385) + pair(CHARGER, 185, -330) + at(FROG, 0, -245, {"elite": &"volatile"}), {"left": 2, "time": 16.0}),
			W(SIDES, pair(ROLLER, 230, -200) + pair(PIGEON, 232, 10)),
		]),
		# 20 — boss: the crab everybody has eaten two bowls of rice with. The gnats are his claws, open upwards: the way in is
		#      the way his real ones do not go.
		S("밥도둑 — 집게가 땅에 박히면 위아래에서 쳐라", [
			W(STAND, champ(CRAB, 0, -240, &"steel", "밥도둑", {"hp_mul": 3.3}) + arc(GNAT, 5, -190, -335, 76, -25, 205) + arc(GNAT, 5, 190, -335, 76, -25, 205), {"left": 3, "time": 24.0}),
			W(SIDES, pair(CRAB, 215, -130) + pair(MOLE, 232, 60), {"left": 3, "time": 16.0}),
			W(TOP, row(PIGEON, 3, -365, 165) + at(FROG, -95, -240) + at(FROG, 95, -240, {"elite": &"swift"}), {"left": 3, "time": 15.0}),
			W(LEFT, at(CACTUS, -230, -110) + at(GNAT, -235, -260) + at(GNAT, -235, -185) + at(GNAT, -235, -30) + at(GNAT, -235, 45), {"time": 0.8}),
			W(RIGHT, at(ROLLER, 230, -230) + at(ROLLER, 230, 0), {"left": 2, "time": 15.0}),
			W(DROP, ring(GNAT, 8, 0, -110, 190) + at(FROG, 0, -110)),
		]),
		# 21 — the parade: one of everybody in a long S, the hen leads, the last gnat is late. Every head of the file fights in a
		#      different way, so take it from the front, one after the other. Later two pots stand
		#      in the way while the late gnats come up from behind.
		S("동물 행진 — 앞에서부터 한 놈씩 끊어라", [
			W(STAND, at(HEN, 40, -50) + at(FROG, -75, -70) + at(CRAB, -190, -120) + at(FROG, -160, -215) + at(ROLLER, -45, -240) + at(MOLE, 70, -255) + at(PIGEON, 180, -285) + at(PIGEON, 190, -380) + at(CHARGER, 80, -405) + at(GNAT, -35, -410), {"left": 3, "time": 24.0}),
			W(LEFT, at(MOLE, -232, -250) + at(MOLE, -232, -20), {"time": 0.8}),
			W(RIGHT, at(FROG, 235, -200, {"elite": &"steel"}) + at(FROG, 235, -30), {"left": 2, "time": 15.0}),
			W(TOP, pair(CACTUS, 110, -230), {"time": 0.8}),
			W(BOTTOM, row(GNAT, 6, 420, 90), {"left": 3, "time": 14.0}),
			W(SIDES, at(PIGEON, -232, -90) + at(PIGEON, 232, -270) + at(CHARGER, -225, -260) + at(CHARGER, 225, 0), {"left": 3, "time": 15.0}),
			W(TOP, at(CRAB, 0, -230, {"elite": &"swift"}) + pair(ROLLER, 160, -310) + at(HEN, 0, -385)),
		]),
		# 22 — 대포거북 debut: one tortoise on its island, surf in front of it and a crab on either shore. It cannot fight at close
		#      quarters: go through the surf, out of the circles, and get it. A second one comes when this one is history.
		S("대포거북 섬 — 떨어지는 원을 비키며 파고들어라", [
			W(STAND, at(MORTAR, 0, -400) + arc(GNAT, 7, 0, -390, 150, 15, 165) + pair(CRAB, 180, -190), {"left": 3, "time": 22.0}),
			W(SIDES, at(FROG, -235, -230, {"elite": &"volatile"}) + at(FROG, 235, -230) + pair(PIGEON, 232, -40) + pair(GNAT, 235, -150) + pair(GNAT, 235, 50), {"left": 3, "time": 15.0}),
			W(LEFT, at(CHARGER, -225, -210) + at(CHARGER, -225, 20), {"time": 0.8}),
			W(RIGHT, at(ROLLER, 230, -110) + at(ROLLER, 230, -300), {"left": 2, "time": 16.0}),
			W(TOP, at(MORTAR, -180, -405) + at(HEN, 150, -330) + at(HEN, 0, -270) + row(GNAT, 6, -170, 90), {"left": 3, "time": 16.0}),
			W(SIDES, pair(CACTUS, 230, -130) + pair(MOLE, 232, 50), {"left": 3, "time": 16.0}),
			W(TOP, at(CRAB, 0, -330, {"elite": &"steel"}) + pair(FROG, 170, -240)),
		]),
		# 23 — a path of cactus that goes zig and zag, and two moles under it who make him walk it: the one says do not
		#      stop, the other says do not hit without counting.
		S("선인장 길 — 계속 걷고, 부풀면 물러나라", [
			W(STAND, at(CACTUS, -210, -270) + at(CACTUS, -75, -150) + at(CACTUS, 70, -290) + at(CACTUS, 205, -160) + pair(MOLE, 140, -405), {"left": 4, "time": 23.0}),
			W(SIDES, at(FROG, -235, -180, {"elite": &"swift"}) + at(FROG, 235, -180) + pair(GNAT, 235, -60) + pair(GNAT, 235, 20), {"left": 3, "time": 14.0}),
			W(TOP, at(PIGEON, 0, -250) + pair(PIGEON, 85, -350) + pair(GNAT, 50, -150) + pair(GNAT, 110, -205) + pair(GNAT, 170, -260) + pair(GNAT, 230, -315), {"left": 3, "time": 15.0}),
			W(LEFT, at(CRAB, -215, -200, {"elite": &"steel"}) + at(GNAT, -235, -40) + at(GNAT, -235, 40), {"time": 0.8}),
			W(RIGHT, at(CRAB, 215, -20) + at(MOLE, 232, -240), {"left": 2, "time": 16.0}),
			W(TOP, at(MORTAR, 0, -405) + pair(CHARGER, 190, -330) + row(GNAT, 6, -200, 88), {"left": 3, "time": 16.0}),
			W(SIDES, pair(ROLLER, 230, -220) + pair(HEN, 225, 0)),
		]),
		# 24 — a street with somebody at both kerbs: marbles on the left, tongues on the right. Clear one side first; then a hen
		#      with her gnats walks down the middle of the road, and the traffic crosses.
		S("양쪽 길가 — 가운데 서지 말고 한쪽부터 치워라", [
			W(STAND, col(ROLLER, 3, -225, -390, 145) + col(FROG, 3, 230, -400, 115) + at(FROG, 230, -55, {"elite": &"steel"}), {"left": 3, "time": 22.0}),
			W(TOP, at(HEN, 0, -190) + block(GNAT, 2, 3, 0, -345, 84, 68), {"left": 3, "time": 14.0}),
			W(LEFT, col(PIGEON, 3, -232, -320, 130), {"time": 0.8}),
			W(RIGHT, col(CHARGER, 2, 225, -200, 190), {"left": 2, "time": 16.0}),
			W(TOP, at(MORTAR, 175, -405) + at(CACTUS, 0, -290, {"elite": &"volatile"}) + pair(CACTUS, 185, -210), {"left": 3, "time": 17.0}),
			W(SIDES, pair(CRAB, 215, -190) + pair(MOLE, 232, 20), {"left": 3, "time": 16.0}),
			W(TOP, wedge(FROG, 2, 0, -220, 220, 90) + pair(GNAT, 45, -340) + pair(GNAT, 90, -170) + pair(GNAT, 185, -170)),
		]),
		# 25 — boss: the fattest pigeon of the square on the ridge of a roof, four more down the slates, the crumbs below. Out of
		#      the row sideways, then run to where he comes down: he is out of breath longer than he is dangerous.
		S("과자 내놔 — 옆으로 비키고 내려앉은 데로 뛰어라", [
			W(STAND, champ(PIGEON, 0, -375, &"swift", "과자 내놔", {"hp_mul": 6.8}) + pair(PIGEON, 115, -310) + pair(PIGEON, 225, -245) + at(GNAT, -135, -165) + at(GNAT, -50, -215) + at(GNAT, 15, -120) + at(GNAT, 95, -190) + at(GNAT, 160, -105) + at(GNAT, -200, -80), {"left": 3, "time": 26.0}),
			W(SIDES, at(CRAB, -215, -130) + at(CRAB, 215, -130, {"elite": &"steel"}) + pair(GNAT, 235, 50), {"left": 3, "time": 16.0}),
			W(TOP, at(MORTAR, 0, -405) + pair(CHARGER, 220, -280) + arc(GNAT, 5, 0, -400, 170, 25, 155), {"left": 3, "time": 16.0}),
			W(LEFT, at(ROLLER, -230, -250) + at(ROLLER, -230, -50), {"time": 0.8}),
			W(RIGHT, at(FROG, 235, -200, {"elite": &"swift"}) + at(FROG, 235, -20), {"left": 2, "time": 16.0}),
			W(TOP, pair(CACTUS, 150, -280) + at(HEN, 0, -370)),
		]),
		# 26 — 바나나투수 debut: a bunch of bananas (a bow of gnats) with a thrower at either tip, and nothing else to watch.
		#      Then the throwers come back behind bodies that want the hero's eyes for themselves.
		S("바나나 한 송이 — 던진 건 돌아온다, 둘까지 세고 들어가라", [
			W(STAND, arc(GNAT, 7, 0, -345, 200, 18, 162) + pair(MONKEY, 222, -352), {"left": 2, "time": 16.0}),
			W(SIDES, pair(CRAB, 215, -90) + pair(FROG, 235, 90), {"left": 2, "time": 14.0}),
			W(TOP, at(MONKEY, 0, -400) + pair(CACTUS, 130, -290) + row(GNAT, 4, -190, 110), {"left": 3, "time": 16.0}),
			W(RIGHT, at(CHARGER, 232, -170, {"elite": &"swift"}) + at(CHARGER, 232, -20) + at(FROG, 235, 110), {"left": 2, "time": 14.0}),
			W(LEFT, at(MONKEY, -225, -330) + at(CRAB, -215, -180) + at(CRAB, -215, 0) + at(FROG, -235, 120), {"left": 2, "time": 14.0}),
			W(TOP, pair(MONKEY, 195, -395) + pair(CHARGER, 90, -350) + at(CACTUS, 0, -240, {"elite": &"steel"}) + row(GNAT, 4, -160, 110)),
		]),
		# 27 — a billiard table: the rack points at the hero, who is the cue ball; gnats sit in the six pockets, and later
		#      something comes out of the pockets. Reads whole ways off the walls, two at a time.
		S("당구대 — 벽에 맞고 어디로 오는지 끝까지 봐라", [
			W(STAND, wedge(ROLLER, 3, 0, -135, 100, 88) + pair(GNAT, 262, -412) + pair(GNAT, 262, -212) + pair(GNAT, 262, 0), {"left": 3, "time": 20.0}),
			W(SIDES, pair(MOLE, 235, -330) + pair(MOLE, 235, 40), {"left": 2, "time": 14.0}),
			W(TOP, row(CACTUS, 3, -270, 180) + pair(MONKEY, 90, -395), {"left": 3, "time": 16.0}),
			W(SIDES, at(ROLLER, -232, -200) + at(CRAB, 215, -170) + at(CRAB, -215, 40, {"elite": &"steel"}) + at(ROLLER, 232, 80), {"left": 2, "time": 15.0}),
			W(TOP, wedge(ROLLER, 2, 0, -190, 110, 90) + at(CACTUS, 0, -375, {"elite": &"volatile"}) + pair(CRAB, 185, -300) + pair(GNAT, 90, -170) + pair(GNAT, 170, -200)),
		]),
		# 28 — as a bull looks at a hen: three bulls and three hens stand with their backs to each other round a flower pot and will
		#      have nothing to do with one another. Fast lanes on the left, slow eggs on the right: the eggs cannot wait, the
		#      bulls will not.
		S("소 닭 보듯 — 저희끼린 모른 척, 둘 다 너만 본다", [
			W(STAND, at(CHARGER, -95, -170, {"face": -1}) + at(CHARGER, -200, -275, {"face": -1}) + at(CHARGER, -95, -380, {"face": -1})
				+ at(HEN, 95, -170, {"face": 1}) + at(HEN, 200, -275, {"face": 1}) + at(HEN, 95, -380, {"face": 1})
				+ at(CACTUS, 0, -275, {"wake": NEAR, "hold": 9.0}) + row(GNAT, 4, -80, 120), {"left": 4, "time": 24.0}),
			W(SIDES, at(PIGEON, -235, -200) + at(PIGEON, 235, -60) + at(MOLE, -235, 40) + at(MOLE, 235, 100), {"left": 2, "time": 14.0}),
			W(TOP, at(HEN, 0, -330) + at(CHARGER, -160, -340, {"elite": &"steel"}) + at(CHARGER, 160, -340) + row(GNAT, 5, -200, 100), {"left": 3, "time": 16.0}),
			W(DROP, block(GNAT, 4, 2, 0, -110, 112, 90), {"time": 0.8}),
			W(SIDES, at(HEN, 225, -40) + at(CHARGER, -232, 60), {"left": 3, "time": 15.0}),
			W(TOP, at(CACTUS, 0, -220, {"elite": &"volatile"}) + pair(CACTUS, 175, -250) + pair(PIGEON, 95, -380) + pair(MOLE, 210, -360)),
		]),
		# 29 — 먹통문어 debut: a line of drops runs slantwise from one ink bottle to the other. The floor gets smaller: keep to
		#      the dry side. Later the ink comes with something that rushes across what is left of it.
		S("엎질러진 먹물 — 고인 데는 밟지 말고 마른 데로 돌아라", [
			W(STAND, at(SQUID, 190, -385) + at(GNAT, 105, -345) + at(GNAT, 40, -300) + at(GNAT, -25, -255) + at(GNAT, -90, -210) + at(SQUID, -180, -165), {"left": 2, "time": 18.0}),
			W(SIDES, pair(CRAB, 215, -150) + pair(CRAB, 215, 40), {"left": 2, "time": 14.0}),
			W(TOP, at(SQUID, 0, -395) + pair(CHARGER, 160, -340) + row(GNAT, 6, -210, 90), {"left": 3, "time": 14.0}),
			W(LEFT, col(MOLE, 3, -235, -230, 140) + at(CRAB, -110, -90, {"elite": &"steel"}), {"left": 2, "time": 15.0}),
			W(RIGHT, at(SQUID, 215, -350) + col(FROG, 3, 235, -230, 140), {"left": 2, "time": 14.0}),
			W(TOP, pair(SQUID, 195, -390) + at(CHARGER, 0, -300, {"elite": &"swift"}) + pair(CHARGER, 90, -390) + pair(CRAB, 125, -220)),
		]),
		# 30 — boss slot, the gate to the next land: a ball park. The hero stands at home plate, the old ace on the mound, three
		#      pots for bases, three pigeons in the outfield. Then the balls roll, the bench comes in, and at the end the crowd.
		S("왕년의 에이스 — 공이 돌아가 잡힐 때까지가 네 차례다", [
			W(STAND, champ(MONKEY, 0, -200, &"swift", "왕년의 에이스", {"hp_mul": 6.4}) + pair(CACTUS, 205, -190, {"wake": NEAR, "hold": 10.0}) + at(CACTUS, 0, -325, {"wake": NEAR, "hold": 10.0})
				+ pair(PIGEON, 190, -370) + at(PIGEON, 0, -414), {"left": 3, "time": 22.0}),
			W(SIDES, at(ROLLER, -232, -120) + at(ROLLER, 232, 60) + pair(GNAT, 235, -30) + pair(GNAT, 235, 140), {"left": 3, "time": 14.0}),
			W(TOP, pair(CRAB, 150, -290) + pair(MONKEY, 100, -395), {"left": 3, "time": 16.0}),
			W(LEFT, at(CHARGER, -232, -150, {"elite": &"swift"}) + at(CHARGER, -232, 20) + at(PIGEON, -235, 150), {"left": 2, "time": 14.0}),
			W(TOP, at(CACTUS, 0, -245) + pair(ROLLER, 120, -340) + arc(GNAT, 9, 0, -330, 215, 10, 170)),
		]),
		# 31 — a breather after the gate: half a water melon on a summer night, and what has settled on it. Rind and pips are gnats, but
		#      the one in the very middle is no pip: eat from the rind inwards and leave him for the end.
		S("한여름 수박 — 껍질부터 털고, 한가운데 하나는 건들지 마라", [
			W(STAND, at(CACTUS, 0, -260, {"wake": NEAR, "hold": 8.0}) + ring(GNAT, 5, 0, -260, 82, -90) + ring(GNAT, 10, 0, -260, 160, -72), {"left": 4, "time": 16.0}),
			W(SIDES, pair(FROG, 235, -180) + at(FROG, -235, 20) + at(FROG, 235, 20, {"elite": &"steel"}), {"left": 2, "time": 14.0}),
			W(TOP, row(PIGEON, 4, -350, 140) + row(GNAT, 5, -220, 100), {"left": 3, "time": 14.0}),
			W(BOTTOM, row(GNAT, 5, 420, 105), {"left": 2, "time": 10.0}),
			W(TOP, at(CRAB, 0, -220, {"elite": &"swift"}) + pair(CRAB, 150, -290) + pair(GNAT, 70, -350) + pair(GNAT, 220, -360) + pair(GNAT, 75, -160), {"left": 2, "time": 16.0}),
			W(SIDES, at(ROLLER, -232, -150) + at(ROLLER, 232, 60) + at(FROG, -235, 60) + at(FROG, 235, -150)),
		]),
		# 32 — a bridge with pots for a railing and four bulls in single file on it. Whoever keeps his distance gets them one after
		#      another, straight down the middle: wait beside the end of the bridge, not on it. Whoever walks up to it gets
		#      them all. Then what lives under a bridge; the second time there are two of them.
		S("외나무다리 — 다리 끝에 서 있지 말고 옆에서 기다려라", [
			W(STAND, col(CACTUS, 3, -112, -370, 130, {"wake": NEAR, "hold": 12.0}) + col(CACTUS, 3, 112, -370, 130, {"wake": NEAR, "hold": 12.0})
				+ at(CHARGER, 0, -110, {"hold": 0.6}) + at(CHARGER, 0, -210, {"hold": 2.4}) + at(CHARGER, 0, -310, {"hold": 4.2}) + at(CHARGER, 0, -410, {"hold": 6.0}), {"left": 4, "time": 24.0}),
			W(DROP, ring(PIGEON, 3, 0, -170, 150, 90) + ring(GNAT, 6, 0, -170, 210, -90), {"left": 3, "time": 14.0}),
			W(RIGHT, col(CRAB, 3, 215, -270, 150) + at(FROG, 235, 120), {"left": 2, "time": 15.0}),
			W(LEFT, col(FROG, 3, -235, -240, 140) + at(SQUID, -120, -350) + at(SQUID, -120, -170), {"left": 2, "time": 15.0}),
			W(TOP, at(CHARGER, -130, -280, {"elite": &"steel"}) + at(CHARGER, 130, -280, {"elite": &"swift"}) + pair(CHARGER, 130, -400) + col(CACTUS, 2, 0, -350, 130)),
		]),
		# 33 — 심술구름 debut: two clouds, and the drops of gnats that fall out of them. Walk one way and keep walking. Then the
		#      clouds come back over a crowd that would like the hero to turn round.
		S("심술구름 — 가던 길로 쭉 걸어라, 돌아서면 맞는다", [
			W(STAND, pair(CLOUD, 105, -390) + row(GNAT, 4, -285, 100) + row(GNAT, 3, -210, 100) + row(GNAT, 2, -135, 100), {"left": 2, "time": 18.0}),
			W(LEFT, col(HEN, 2, -225, -190, 170) + at(FROG, -235, 120), {"left": 2, "time": 14.0}),
			W(RIGHT, at(CHARGER, 232, -200, {"elite": &"swift"}) + at(CHARGER, 232, -40) + at(FROG, 235, 110), {"left": 2, "time": 14.0}),
			W(TOP, at(CLOUD, 0, -400) + at(CRAB, 0, -250, {"elite": &"steel"}) + pair(CRAB, 180, -300), {"left": 3, "time": 16.0}),
			W(DROP, row(GNAT, 5, -140, 105), {"time": 0.8}),
			W(SIDES, at(ROLLER, -232, -230) + at(ROLLER, 232, 50) + at(FROG, -235, 50) + at(FROG, 235, -230), {"left": 3, "time": 16.0}),
			W(TOP, pair(CLOUD, 190, -390) + pair(CHARGER, 70, -380) + pair(HEN, 130, -270) + row(GNAT, 6, -180, 90)),
		]),
		# 34 — the underground: six tunnellers are the stations of the loop line, the gnats a train through the middle of it. Whoever
		#      stands still becomes a stop. Up on the street the tortoises have parked.
		S("지하철 2호선 — 멈춰 서면 네 발밑이 다음 역이다", [
			W(STAND, ring(MOLE, 6, 0, -235, 170, -90) + row(GNAT, 4, -235, 78), {"left": 3, "time": 22.0}),
			W(TOP, pair(MORTAR, 185, -405) + row(CRAB, 3, -260, 170), {"left": 3, "time": 18.0}),
			W(RIGHT, at(CHARGER, 232, -200, {"elite": &"steel"}) + at(CHARGER, 232, -30) + at(ROLLER, 232, 130), {"left": 2, "time": 14.0}),
			W(TOP, pair(MONKEY, 215, -395) + at(CRAB, 0, -230, {"elite": &"swift"}) + pair(ROLLER, 125, -310) + pair(GNAT, 85, -190) + pair(GNAT, 170, -190), {"left": 3, "time": 16.0}),
			W(LEFT, col(MOLE, 3, -235, -210, 150) + at(GNAT, -165, -135) + at(GNAT, -165, 15), {"left": 2, "time": 14.0}),
			W(TOP, pair(CHARGER, 60, -385) + pair(MOLE, 170, -350) + pair(CRAB, 100, -240) + row(GNAT, 4, -160, 110)),
		]),
		# 35 — boss slot: "told you it would rain". An open umbrella under the sulkiest cloud of all: crabs and frogs are the
		#      cloth, gnats the stick. Get out from under it sideways and never turn round.
		S("비 온댔지 — 우산은 접히고, 벼락은 네 뒤를 따라온다", [
			W(STAND, champ(CLOUD, 0, -385, &"volatile", "비 온댔지", {"hp_mul": 6.8}) + arc(CRAB, 3, 0, -95, 190, 210, 330) + arc(FROG, 4, 0, -95, 190, 180, 360)
				+ col(GNAT, 3, 0, -200, 68) + at(GNAT, 55, -25), {"left": 3, "time": 22.0}),
			W(SIDES, at(ROLLER, -232, -180) + at(FROG, 235, -120) + at(ROLLER, 232, 40) + at(FROG, -235, 100), {"left": 3, "time": 15.0}),
			W(TOP, pair(HEN, 120, -310) + row(GNAT, 4, -200, 110), {"left": 3, "time": 15.0}),
			W(RIGHT, at(CRAB, 215, -230) + at(CHARGER, 232, -80, {"elite": &"swift"}) + at(CHARGER, 232, 70), {"left": 2, "time": 15.0}),
			W(TOP, at(CLOUD, 0, -400) + pair(CACTUS, 150, -260) + pair(FROG, 60, -190)),
		]),
		# 36 — the rain is over and the ark lets them out, two by two. A queue: the front pair first, the bulls at the very back.
		#      All the stage comes in twos, so there is always a second one behind the first.
		S("방주에서 내리는 줄 — 둘씩 온다, 하나를 피하면 짝이 온다", [
			W(STAND, pair(GNAT, 50, -30) + pair(PIGEON, 50, -100) + pair(FROG, 50, -175) + pair(CRAB, 60, -255) + pair(CHARGER, 50, -338, {"wake": MIDLINE, "hold": 7.0}) + pair(GNAT, 45, -412), {"left": 4, "time": 24.0}),
			W(SIDES, pair(HEN, 225, -170) + pair(GNAT, 235, 0) + pair(GNAT, 235, 80), {"left": 3, "time": 14.0}),
			W(TOP, pair(MONKEY, 60, -400) + pair(SQUID, 190, -380) + pair(CACTUS, 60, -270, {"elite": &"steel"}), {"left": 3, "time": 18.0}),
			W(DROP, pair(MOLE, 150, -110) + pair(ROLLER, 60, -230) + pair(PIGEON, 170, -330), {"left": 2, "time": 15.0}),
			W(TOP, pair(MORTAR, 190, -405) + pair(CHARGER, 70, -380) + pair(CRAB, 75, -260) + pair(GNAT, 60, -170)),
		]),
		# 37 — the tide: a flight of crabs from one corner of the beach to the other, foam before them and ink behind. Everybody
		#      strikes sideways here: go up and down, never along. It comes in from the left and goes out to the right, and the
		#      gulls look what it has left.
		S("밀물과 썰물 — 옆으로 도망치지 말고 위아래로 비켜라", [
			W(STAND, at(CRAB, -205, -375) + at(CRAB, -95, -290) + at(CRAB, 15, -205, {"elite": &"steel"}) + at(CRAB, 130, -120)
				+ at(GNAT, -215, -270) + at(GNAT, -110, -185) + at(GNAT, 0, -100) + at(SQUID, 90, -385) + at(SQUID, 215, -285), {"left": 3, "time": 22.0}),
			W(LEFT, col(CRAB, 3, -215, -240, 140) + at(GNAT, -120, -170) + at(GNAT, -120, -30), {"left": 2, "time": 15.0}),
			W(RIGHT, col(FROG, 3, 235, -240, 140) + at(ROLLER, 130, -170) + at(ROLLER, 130, -30), {"left": 3, "time": 15.0}),
			W(TOP, at(PIGEON, -220, -330) + at(PIGEON, -110, -385) + at(PIGEON, 0, -330) + at(PIGEON, 110, -385) + at(PIGEON, 220, -330) + row(GNAT, 4, -210, 120), {"left": 3, "time": 16.0}),
			W(LEFT, at(CRAB, -215, -220, {"elite": &"swift"}) + at(FROG, -235, -80) + at(FROG, -235, 60) + at(ROLLER, -110, -10), {"left": 2, "time": 15.0}),
			W(TOP, at(CRAB, 195, -340, {"elite": &"volatile"}) + at(CRAB, 80, -255) + at(CRAB, -35, -170) + at(SQUID, -215, -285) + at(SQUID, -90, -385) + pair(PIGEON, 175, -190)),
		]),
		# 38 — a breather: never park under a tree. Three trees with a pigeon in every crown; what falls out of them falls in a row.
		#      Out of the row sideways, then to where the bird comes down. A flight crosses from the left, and the hens follow it
		#      from the right, on foot.
		S("가로수 밑 주차 — 위에서 떨어진다, 얼른 차 빼라", [
			W(STAND, at(PIGEON, -180, -375) + at(PIGEON, 0, -400) + at(PIGEON, 180, -375) + pair(GNAT, 222, -310) + pair(GNAT, 138, -310) + pair(GNAT, 42, -335)
				+ pair(GNAT, 180, -240) + at(GNAT, 0, -265) + pair(GNAT, 180, -170) + at(GNAT, 0, -195), {"left": 3, "time": 18.0}),
			W(LEFT, at(PIGEON, -70, -190) + at(PIGEON, -150, -275) + at(PIGEON, -150, -105) + at(PIGEON, -235, -360) + at(PIGEON, -235, -20), {"left": 2, "time": 16.0}),
			W(RIGHT, at(HEN, 130, -190) + at(HEN, 225, -290) + at(HEN, 225, -90) + at(GNAT, 60, -190) + at(GNAT, 155, -270) + at(GNAT, 155, -110), {"left": 3, "time": 16.0}),
			W(TOP, pair(CLOUD, 170, -395) + pair(CHARGER, 90, -320, {"elite": &"swift"}) + row(GNAT, 5, -210, 100), {"left": 3, "time": 16.0}),
			W(SIDES, pair(CHARGER, 232, -190) + pair(CRAB, 215, -30) + pair(PIGEON, 235, 130)),
		]),
		# 39 — hide and seek: five bushes in a chequer, and behind every one of them somebody who counts to a different number.
		#      From afar they spring up one after another; walk right up to a bush and all of them are out at once. Leave the
		#      bushes themselves alone.
		S("숨바꼭질 — 덤불 뒤에 하나씩, 튀어나오기 전에 찾아라", [
			W(STAND, row(CACTUS, 3, -95, 200, {"wake": NEAR, "hold": 14.0}) + pair(CACTUS, 100, -265, {"wake": NEAR, "hold": 14.0})
				+ at(MOLE, 0, -180, {"wake": NEAR, "hold": 0.8}) + at(FROG, -200, -180, {"wake": NEAR, "hold": 2.6}) + at(FROG, 200, -180, {"wake": NEAR, "hold": 4.4})
				+ at(CHARGER, 100, -360, {"wake": NEAR, "hold": 6.2, "elite": &"swift"}) + at(ROLLER, -100, -360, {"wake": NEAR, "hold": 8.0}), {"left": 4, "time": 24.0}),
			W(BOTTOM, row(GNAT, 6, 420, 90), {"left": 4, "time": 10.0}),
			W(TOP, pair(MONKEY, 215, -395) + row(CRAB, 3, -290, 170) + row(GNAT, 4, -190, 110), {"left": 3, "time": 16.0}),
			W(SIDES, at(MOLE, -235, -200) + at(ROLLER, 232, -200) + at(ROLLER, -232, -40) + at(MOLE, 235, -40) + at(FROG, -235, 110, {"elite": &"steel"}), {"left": 3, "time": 15.0}),
			W(TOP, at(CACTUS, 0, -190, {"elite": &"volatile"}) + pair(CACTUS, 180, -230) + at(MOLE, 0, -290) + pair(CHARGER, 180, -335) + pair(MONKEY, 70, -395)),
		]),
		# 40 — boss slot: the one who spills his ink and runs. He is the head, frogs and gnats are his eight arms. An arm that is cut
		#      off is a way in; dry floor is worth more than one blow more.
		S("먹튀 문어 — 다리부터 자르고, 마른 바닥을 아껴라", [
			W(STAND, champ(SQUID, 0, -245, &"swift", "먹튀 문어", {"hp_mul": 6.5}) + ring(GNAT, 8, 0, -245, 98, 22.5) + ring(FROG, 4, 0, -245, 166, 0) + ring(GNAT, 4, 0, -245, 166, 45), {"left": 4, "time": 24.0}),
			W(SIDES, at(CRAB, -215, -190, {"elite": &"steel"}) + at(CRAB, 215, -60) + at(CRAB, -215, 70), {"left": 2, "time": 16.0}),
			W(TOP, row(PIGEON, 3, -360, 180) + row(GNAT, 5, -220, 100), {"left": 3, "time": 15.0}),
			W(TOP, at(CLOUD, 0, -400) + at(CACTUS, 0, -270) + pair(FROG, 170, -320), {"left": 3, "time": 16.0}),
			W(LEFT, at(ROLLER, -232, -210) + at(FROG, -235, -70) + at(ROLLER, -232, 80), {"left": 2, "time": 14.0}),
			W(TOP, at(CACTUS, 0, -220, {"elite": &"volatile"}) + pair(CRAB, 180, -290) + pair(GNAT, 80, -340) + pair(GNAT, 90, -160)),
		]),
		# 41 — the bullring: four bulls at the gates of a round of spectators, and in the middle, instead of a red cloth, somebody
		#      who must not be touched. Stand so that two gates look at each other through the hero, then step aside. The stands
		#      throw what they have.
		S("투우장 — 네 문에서 뿔이 온다, 가운데 놈은 건들지 마라", [
			W(STAND, at(CACTUS, 0, -215, {"elite": &"volatile"}) + pair(CHARGER, 215, -90) + pair(CHARGER, 205, -290, {"elite": &"swift"})
				+ arc(GNAT, 7, 0, 60, 470, 245, 295) + pair(GNAT, 268, -220) + pair(GNAT, 268, -160), {"left": 4, "time": 24.0}),
			W(TOP, row(MONKEY, 3, -395, 190) + pair(ROLLER, 95, -290) + row(GNAT, 5, -190, 100), {"left": 3, "time": 18.0}),
			W(DROP, ring(PIGEON, 6, 0, -140, 190, -90) + at(CACTUS, 0, -140), {"left": 3, "time": 15.0}),
			W(SIDES, at(CHARGER, 232, -160, {"elite": &"steel"}) + at(PIGEON, -235, -160) + at(CHARGER, -232, 50) + at(PIGEON, 235, 50), {"left": 3, "time": 15.0}),
			W(TOP, pair(MORTAR, 190, -405) + at(CACTUS, 0, -300, {"elite": &"steel"}) + pair(CACTUS, 160, -270) + row(GNAT, 6, -180, 90)),
		]),
		# 42 — playing catch: four throwers in the corners, the balls and their flight in a big X between them. The middle is where
		#      every lane crosses, twice: take one corner, and its neighbour next.
		S("캐치볼 — 한가운데는 네 번 맞는 자리, 구석부터 잡아라", [
			W(STAND, pair(MONKEY, 230, -390) + pair(MONKEY, 230, -70) + pair(GNAT, 165, -335) + pair(GNAT, 165, -125) + pair(GNAT, 100, -285) + pair(GNAT, 100, -175) + pair(ROLLER, 48, -230), {"left": 3, "time": 22.0}),
			W(SIDES, at(CRAB, -215, -190, {"elite": &"swift"}) + at(CRAB, 215, -190) + pair(FROG, 235, 20) + at(CRAB, 0, -330, {"arrive": TOP}), {"left": 3, "time": 16.0}),
			W(TOP, row(ROLLER, 3, -360, 190) + pair(CACTUS, 100, -240, {"elite": &"steel"}), {"left": 3, "time": 18.0}),
			W(LEFT, at(MONKEY, -230, -330) + at(FROG, -235, -190) + at(FROG, -235, -60) + at(FROG, -235, 70), {"left": 3, "time": 14.0}),
			W(RIGHT, at(CHARGER, 232, -220, {"elite": &"swift"}) + at(CHARGER, 232, -70) + at(CHARGER, 232, 80), {"left": 2, "time": 15.0}),
			W(TOP, pair(MONKEY, 215, -395) + at(CRAB, 0, -260, {"elite": &"volatile"}) + pair(CRAB, 170, -260) + row(GNAT, 6, -170, 85)),
		]),
		# 43 — a breather: a tray of eggs. Fifteen gnats lie in it in rows and three hens stand behind it and lay more. Sweep the
		#      tray, but do not let the hens sit. Then the egg thieves, from below and from the sides.
		S("달걀 한 판 — 쓸어 담되, 뒤에서 더 낳기 전에", [
			W(STAND, block(GNAT, 5, 3, 0, -190, 96, 76) + row(HEN, 3, -375, 170), {"left": 4, "time": 20.0}),
			W(SIDES, pair(MOLE, 235, -260) + at(CRAB, -215, -40, {"elite": &"swift"}) + at(MOLE, 235, 20), {"left": 2, "time": 15.0}),
			W(BOTTOM, row(GNAT, 6, 420, 90), {"left": 2, "time": 10.0}),
			W(TOP, at(HEN, 0, -385) + pair(FROG, 130, -330, {"elite": &"steel"}) + row(PIGEON, 3, -230, 170), {"left": 3, "time": 16.0}),
			W(RIGHT, at(CHARGER, 232, -190, {"elite": &"steel"}) + at(CHARGER, 232, -20) + at(MOLE, 235, 120), {"left": 2, "time": 14.0}),
			W(TOP, pair(CRAB, 95, -330) + arc(GNAT, 7, 0, -360, 190, 20, 160)),
		]),
		# 44 — the frogs in the well: four long tongues inside a round wall of pill bugs and gnats. The wall rolls away over the hero, the
		#      frogs come after it and have never seen anything but the sky. Then the bank of the pond: claws, hens, ink.
		S("우물 안 개구리 — 굴러 나오는 돌부터 비키고, 혀는 그다음", [
			W(STAND, ring(ROLLER, 5, 0, -235, 172, -90) + ring(GNAT, 5, 0, -235, 172, -54) + pair(FROG, 60, -280) + pair(FROG, 60, -190, {"elite": &"swift"}), {"left": 4, "time": 24.0}),
			W(SIDES, at(CRAB, -215, -200) + at(CRAB, 215, -200, {"elite": &"steel"}) + at(CRAB, 215, 40) + at(FROG, -235, 60), {"left": 3, "time": 16.0}),
			W(TOP, row(HEN, 3, -340, 170) + arc(GNAT, 5, 0, -330, 160, 25, 155), {"left": 3, "time": 16.0}),
			W(TOP, at(CLOUD, 0, -400) + pair(SQUID, 195, -385) + at(CACTUS, 0, -240, {"elite": &"volatile"}) + pair(CACTUS, 150, -240), {"left": 3, "time": 18.0}),
			W(LEFT, at(FROG, -235, -230) + at(ROLLER, -232, -100) + at(FROG, -235, 30, {"elite": &"steel"}) + at(FROG, -120, -160), {"left": 2, "time": 15.0}),
			W(TOP, row(CRAB, 3, -300, 170) + pair(ROLLER, 85, -390) + row(GNAT, 6, -180, 90)),
		]),
		# 45 — boss slot: the man who owns every hole in the ground. His plot is staked out with pots and gnats for a fence, two
		#      tenants live on it. He is under the hero's feet or he is stuck in his own hole: walk, turn, strike.
		S("땅부자 김씨 — 여기도 저기도 다 내 땅이다, 계속 걸어라", [
			W(STAND, champ(MOLE, 0, -240, &"steel", "땅부자 김씨", {"hp_mul": 6.7}) + pair(CACTUS, 185, -395, {"wake": NEAR, "hold": 12.0}) + pair(CACTUS, 185, -85, {"wake": NEAR, "hold": 12.0})
				+ row(GNAT, 3, -395, 90) + row(GNAT, 3, -85, 90) + pair(GNAT, 185, -290) + pair(GNAT, 185, -190) + pair(MOLE, 95, -310), {"left": 4, "time": 24.0}),
			W(RIGHT, at(CHARGER, 232, -200) + at(CHARGER, 232, -50, {"elite": &"swift"}) + at(PIGEON, 235, 90), {"left": 2, "time": 16.0}),
			W(TOP, at(MORTAR, 0, -410) + at(CRAB, 0, -270, {"elite": &"steel"}) + pair(GNAT, 90, -230) + pair(GNAT, 175, -270), {"left": 3, "time": 18.0}),
			W(LEFT, at(FROG, -235, -200) + at(FROG, -235, -60, {"elite": &"swift"}) + at(FROG, -235, 80), {"left": 2, "time": 15.0}),
			W(TOP, at(CACTUS, 0, -230, {"elite": &"volatile"}) + pair(CHARGER, 180, -310) + row(GNAT, 6, -160, 90)),
		]),
		# 46 — the turtle ship: a bull for a figurehead, four crabs for oars, spikes all over the deck and two cannons at the stern.
		#      The oars leave first, the spikes stay on deck until somebody comes near: go round them to the guns. Gulls and
		#      what lives in the sea in between; the second ship is smaller.
		S("거북선 — 노를 피해 옆으로 돌아 대포부터", [
			W(STAND, at(CHARGER, 0, -85, {"elite": &"steel"}) + block(CACTUS, 2, 2, 0, -240, 100, 96, {"wake": NEAR, "hold": 10.0}) + pair(MORTAR, 62, -395)
				+ pair(CRAB, 190, -330) + pair(CRAB, 190, -200) + pair(GNAT, 130, -110), {"left": 4, "time": 26.0}),
			W(SIDES, at(PIGEON, -235, -220) + at(PIGEON, 235, -120) + at(PIGEON, -235, 0) + at(GNAT, 235, -20) + at(GNAT, 235, 60) + at(GNAT, -235, -110), {"left": 3, "time": 14.0}),
			W(LEFT, at(CHARGER, -232, -190, {"elite": &"swift"}) + at(CRAB, -215, -30) + at(PIGEON, -235, 110), {"left": 2, "time": 15.0}),
			W(TOP, pair(SQUID, 190, -390) + at(CRAB, 0, -280, {"elite": &"steel"}) + pair(CRAB, 170, -280) + row(GNAT, 6, -180, 90), {"left": 3, "time": 18.0}),
			W(RIGHT, at(FROG, 235, -280) + at(FROG, 235, -140, {"elite": &"swift"}) + at(FROG, 235, 0) + at(PIGEON, 130, -210), {"left": 3, "time": 15.0}),
			W(TOP, at(MORTAR, 0, -405) + pair(CACTUS, 60, -300, {"elite": &"volatile"}) + pair(CRAB, 190, -280)),
		]),
		# 47 — the crossing: four lanes, one behind the other, each with a traffic of its own and each shifted against the next. Up
		#      to the bulls lane by lane; then the traffic comes from the left, and then from the right, and then from both.
		S("횡단보도 — 왼쪽 보고 오른쪽 보고, 한 줄씩 건너라", [
			W(STAND, row(CRAB, 3, -75, 160, {}, -70) + row(ROLLER, 3, -180, 150, {}, 80) + row(HEN, 3, -285, 150, {}, -80) + row(CHARGER, 3, -395, 140, {"wake": MIDLINE, "hold": 7.0}, 90), {"left": 4, "time": 26.0}),
			W(LEFT, at(FROG, -120, -230) + at(FROG, -235, -230) + at(PIGEON, -120, -90) + at(PIGEON, -235, -90) + at(FROG, -235, 50, {"elite": &"swift"}) + at(ROLLER, -232, 170), {"left": 3, "time": 15.0}),
			W(RIGHT, at(CRAB, 215, -290, {"elite": &"steel"}) + at(CRAB, 90, -290) + at(CHARGER, 232, -130, {"elite": &"swift"}) + at(FROG, 235, 30), {"left": 3, "time": 16.0}),
			W(TOP, row(MONKEY, 3, -395, 200) + at(CRAB, 0, -250, {"elite": &"swift"}) + pair(GNAT, 90, -200) + pair(GNAT, 170, -200), {"left": 3, "time": 17.0}),
			W(SIDES, at(CHARGER, -232, -240) + at(CHARGER, 232, -110, {"elite": &"steel"}) + at(CHARGER, -232, 20) + at(ROLLER, 232, 140), {"left": 3, "time": 16.0}),
			W(TOP, row(PIGEON, 3, -380, 170) + pair(HEN, 85, -280) + row(GNAT, 7, -170, 80)),
		]),
		# 48 — thunder has got into the herd: a bolt of lightning out of bulls, forked, between two clouds. Walk one way because of the
		#      clouds, step out of the lanes because of the bulls: slantwise does both. The hens have heard it too.
		S("천둥에 놀란 소 떼 — 비스듬히 걸으면 둘 다 비켜 간다", [
			W(STAND, pair(CLOUD, 200, -395) + at(CHARGER, 70, -400) + at(CHARGER, -20, -320, {"elite": &"swift"}) + at(CHARGER, 75, -240) + at(CHARGER, -30, -160, {"elite": &"swift"}) + at(CHARGER, 40, -70)
				+ at(GNAT, 25, -360) + at(GNAT, 28, -280) + at(GNAT, 22, -200) + at(GNAT, 5, -115) + pair(FROG, 200, -210), {"left": 4, "time": 26.0}),
			W(SIDES, at(HEN, -225, -160) + at(HEN, 225, -30) + at(HEN, -225, 90) + pair(GNAT, 235, -290) + pair(GNAT, 235, 170), {"left": 3, "time": 16.0}),
			W(TOP, at(CRAB, 0, -260, {"elite": &"swift"}) + pair(CRAB, 170, -260) + pair(FROG, 90, -350) + row(GNAT, 4, -160, 110), {"left": 3, "time": 17.0}),
			W(DROP, ring(ROLLER, 4, 0, -170, 170, 45) + at(FROG, 0, -170, {"elite": &"steel"}), {"left": 3, "time": 16.0}),
			W(LEFT, at(CHARGER, -232, -230) + at(FROG, -235, -80) + at(CHARGER, -232, 50, {"elite": &"steel"}) + at(ROLLER, -120, -150), {"left": 3, "time": 15.0}),
			W(TOP, pair(CLOUD, 90, -395) + at(CHARGER, -200, -330) + at(CHARGER, 200, -330, {"elite": &"volatile"}) + pair(HEN, 85, -285) + pair(CRAB, 190, -240) + row(GNAT, 5, -170, 100)),
		]),
		# 49 — the whirl: small ones at its heart, bigger and bigger ones on the way out, round and round. It unwinds from the inside:
		#      go with it, along its outer arm. Every corner of the zoo sends somebody once more.
		S("회오리 — 도는 쪽으로 같이 돌면서 바깥부터 벗겨라", [
			W(STAND, at(GNAT, -11, -171) + at(GNAT, -68, -191) + at(GNAT, -86, -252) + at(GNAT, -43, -312) + at(GNAT, 42, -326) + at(FROG, 116, -267) + at(FROG, 119, -169) + at(PIGEON, 36, -95)
				+ at(PIGEON, -89, -105) + at(MOLE, -170, -206) + at(CRAB, -150, -325, {"elite": &"swift"}) + at(HEN, -25, -410) + at(HEN, 145, -372) + at(CHARGER, 224, -225, {"elite": &"steel"}), {"left": 4, "time": 26.0}),
			W(RIGHT, at(PIGEON, 235, -340) + at(ROLLER, 232, -210) + at(ROLLER, 232, -60) + at(CRAB, 110, -130) + at(FROG, 235, 90, {"elite": &"steel"}), {"left": 3, "time": 15.0}),
			W(TOP, pair(SQUID, 195, -390) + row(CACTUS, 3, -270, 180) + row(GNAT, 6, -180, 90), {"left": 3, "time": 18.0}),
			W(LEFT, at(MONKEY, -230, -340) + at(CHARGER, -232, -220) + at(CHARGER, -232, -70, {"elite": &"swift"}) + at(MOLE, -235, 80), {"left": 3, "time": 16.0}),
			W(TOP, pair(MORTAR, 185, -405) + at(CRAB, 0, -260, {"elite": &"volatile"}) + pair(CRAB, 170, -270) + at(HEN, 0, -390), {"left": 3, "time": 18.0}),
			W(DROP, at(CACTUS, 0, -140, {"elite": &"steel"}) + ring(GNAT, 8, 0, -140, 115, 0) + ring(PIGEON, 4, 0, -140, 195, -45)),
		]),
		# 50 — the last boss slot of the land: the head of the herd, and the formation is his head. Two horns of pill bugs with a sting at
		#      either tip, frogs for ears, crabs for nostrils. Then everybody who got out comes by once more, and the end is
		#      a stampede behind a cloud of gnats.
		S("우두머리 — 뿔 사이로 들어가지 말고, 벽에 박히면 몰아쳐라", [
			W(STAND, champ(CHARGER, 0, -265, &"steel", "우두머리", {"hp_mul": 7.4}) + pair(ROLLER, 108, -335) + pair(ROLLER, 192, -352) + pair(GNAT, 250, -405)
				+ pair(FROG, 165, -245) + pair(CRAB, 62, -115) + row(GNAT, 3, -40, 70), {"left": 4, "time": 26.0}),
			W(TOP, at(SQUID, 0, -390) + at(HEN, 0, -290) + pair(MONKEY, 215, -395) + row(GNAT, 5, -190, 100), {"left": 4, "time": 18.0}),
			W(SIDES, at(CRAB, -215, -160, {"elite": &"steel"}) + at(MOLE, 235, -190) + at(MOLE, -235, 20) + at(FROG, 235, 120), {"left": 3, "time": 16.0}),
			W(TOP, at(CLOUD, 0, -395) + at(CACTUS, 0, -230, {"elite": &"volatile"}) + pair(GNAT, 110, -280) + pair(GNAT, 190, -310), {"left": 3, "time": 18.0}),
			W(DROP, row(PIGEON, 4, -170, 140), {"left": 2, "time": 12.0}),
			W(TOP, at(MORTAR, 0, -410) + at(CHARGER, -140, -340, {"elite": &"swift"}) + at(CHARGER, 140, -340, {"elite": &"swift"}) + row(GNAT, 8, -200, 72)),
		]),
	]
