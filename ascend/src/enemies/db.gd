class_name EnemyDB
## Enemy registry + the stage scaling curve. One row per enemy; the script implements its AI.
##   hp / dmg / speed   stage-1 values (hp × hp_scale(stage), dmg × dmg_scale(stage))
##   min_stage          99 = never placed by hand. Else only the order they were made in: WHERE a kind stands and when it is
##                      first met is the lands' books' (src/stages/land1.gd ..., read by Formations.debuts)
##   hint               one short line: what it attacks with (shown once, on its debut). NOT how to beat it: the player finds that out
##                      from how it works, which HOW tells on its codex page
##   role               how it behaves in a FORMATION once the wave's opening beat is over:
##                        &"front"    advances row by row, the row nearest the hero first
##                        &"ranged"   holds its post and fires (see `leash`)
##                        &"special"  goes a little later, one after another (chargers, assassins)
##   leash              ranged kinds: px they may stray from their formation post after the release
##                      (Enemy.keep_range honours it; it lengthens slowly, see Enemy.leashed)
##   ranged / charge    which attack-director slot its windups take
##   weight / cap       legacy (the old random wave generator); weight 0 = never placed by hand either
##
## THE ROSTER, land by land, is in the books.
##   (mite and chick are never placed: they come out of a splitter and a hen's eggs)
##   made    what it leaves the picture as (Fx.pop): &"soft" wet · &"hard" it breaks · &"rag" torn strips · &"big" lumps
##   top     the highest authored y it may be posted at, if its drawing stands taller than the others' (Formations.TOP_MIN)
##   tall    how tall its DRAWING stands in body heights when something rises over its head (the codex)
##   reach   px its drawing sticks out in front, if that is well past its body (RoundShow leaves the room when it is new)
## Names: what somebody would shout when they see it. Hints: one short line, how it ATTACKS.

const DATA := {
	# --- the first ones, one idea each ---
	&"slime": {"name": "꿀렁이", "hint": "움츠렸다가 폴짝 뛰어 덮친다", "script": "res://src/enemies/slime.gd", "hp": 16.0, "dmg": 4.0, "speed": 110.0, "min_stage": 1, "weight": 2.0, "cap": 99, "role": &"front", "made": &"soft"},
	&"grunt": {"name": "냄비머리", "hint": "식칼을 치켜들었다 내려친다", "script": "res://src/enemies/grunt.gd", "hp": 28.0, "dmg": 7.0, "speed": 125.0, "min_stage": 2, "weight": 5.0, "cap": 99, "role": &"front", "made": &"hard", "top": -392.0},
	&"gnat": {"name": "앵앵이", "hint": "멈칫하더니 빨대 코로 콕 찌른다", "script": "res://src/enemies/gnat.gd", "hp": 8.0, "dmg": 3.0, "speed": 170.0, "min_stage": 3, "weight": 2.0, "cap": 99, "role": &"front", "made": &"soft"},
	&"slinger": {"name": "돌팔이", "hint": "빨간 줄로 겨누고 돌을 던진다", "script": "res://src/enemies/slinger.gd", "hp": 20.0, "dmg": 6.0, "speed": 100.0, "min_stage": 4, "weight": 3.0, "cap": 3, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 120.0},
	&"charger": {"name": "뿔났소", "hint": "땅을 긁다가 뿔로 들이받는다", "script": "res://src/enemies/charger.gd", "hp": 44.0, "dmg": 12.0, "speed": 95.0, "min_stage": 5, "weight": 2.0, "cap": 2, "role": &"special", "made": &"hard", "charge": true},
	&"pigeon": {"name": "닭둘기", "hint": "날아가며 똥 세 방을 떨군다", "script": "res://src/enemies/pigeon.gd", "hp": 30.0, "dmg": 6.0, "speed": 120.0, "min_stage": 6, "weight": 2.0, "cap": 3, "role": &"special", "made": &"rag"},
	# --- made next ---
	&"bomber": {"name": "조마조마", "hint": "제 심지에 불을 붙이고 터진다", "script": "res://src/enemies/bomber.gd", "hp": 16.0, "dmg": 14.0, "speed": 165.0, "min_stage": 7, "weight": 2.0, "cap": 3, "role": &"front", "made": &"hard"},
	&"sneezer": {"name": "코찔찔이", "hint": "숨을 모아 재채기로 날려 버린다", "script": "res://src/enemies/sneezer.gd", "hp": 38.0, "dmg": 5.0, "speed": 90.0, "min_stage": 7, "weight": 2.0, "cap": 3, "role": &"front", "made": &"soft"},
	&"shield": {"name": "문단속", "hint": "문짝을 방패처럼 들고 와 밀친다", "script": "res://src/enemies/shield.gd", "hp": 56.0, "dmg": 10.0, "speed": 80.0, "min_stage": 8, "weight": 1.5, "cap": 2, "role": &"front", "made": &"hard"},
	&"frog": {"name": "메롱개구리", "hint": "혀로 붙잡아 코앞까지 끌어온다", "script": "res://src/enemies/frog.gd", "hp": 32.0, "dmg": 7.0, "speed": 140.0, "min_stage": 8, "weight": 2.0, "cap": 3, "role": &"front", "made": &"soft"},
	&"roller": {"name": "콩벌레", "hint": "몸을 말고 벽에 튕기며 굴러온다", "script": "res://src/enemies/roller.gd", "hp": 40.0, "dmg": 9.0, "speed": 85.0, "min_stage": 9, "weight": 1.5, "cap": 2, "role": &"special", "made": &"hard", "charge": true},
	&"splitter": {"name": "세쌍둥이", "hint": "몸을 부풀려 덮치고, 죽으면 셋이 된다", "script": "res://src/enemies/splitter.gd", "hp": 50.0, "dmg": 8.0, "speed": 90.0, "min_stage": 10, "weight": 1.5, "cap": 2, "role": &"front", "made": &"soft"},
	&"mite": {"name": "막내", "hint": "쪼르르 와서 앙 물고 물러난다", "script": "res://src/enemies/mite.gd", "hp": 9.0, "dmg": 4.0, "speed": 200.0, "min_stage": 99, "weight": 0.0, "cap": 99, "role": &"front", "made": &"soft"},
	&"hen": {"name": "꼬꼬댁", "hint": "부리로 쪼고 틈틈이 알을 낳는다", "script": "res://src/enemies/hen.gd", "hp": 58.0, "dmg": 7.0, "speed": 85.0, "min_stage": 10, "weight": 1.5, "cap": 2, "role": &"front", "made": &"rag"},
	&"chick": {"name": "삐약이", "hint": "알에서 나와 폴짝 뛰어 쫀다", "script": "res://src/enemies/chick.gd", "hp": 7.0, "dmg": 3.0, "speed": 190.0, "min_stage": 99, "weight": 0.0, "cap": 99, "role": &"front", "made": &"rag"},
	&"shaman": {"name": "중얼중얼", "hint": "주인공이 가는 곳에 벼락을 부른다", "script": "res://src/enemies/shaman.gd", "hp": 32.0, "dmg": 8.0, "speed": 80.0, "min_stage": 11, "weight": 1.5, "cap": 2, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 70.0, "top": -398.0},
	&"crab": {"name": "옆집꽃게", "hint": "양옆으로 집게를 쭉 뻗어 집는다", "script": "res://src/enemies/crab.gd", "hp": 52.0, "dmg": 10.0, "speed": 120.0, "min_stage": 11, "weight": 1.5, "cap": 3, "role": &"front", "made": &"hard", "top": -408.0, "tall": 1.35, "reach": 94.0},
	&"drummer": {"name": "윗집쿵쾅이", "hint": "쿵, 쾅, 두 번 발을 구른다", "script": "res://src/enemies/drummer.gd", "hp": 62.0, "dmg": 9.0, "speed": 75.0, "min_stage": 12, "weight": 1.2, "cap": 2, "role": &"front", "made": &"big"},
	# --- made third ---
	&"sniper": {"name": "꺽다리", "hint": "긴 빨대로 화면 끝까지 쏜다", "script": "res://src/enemies/sniper.gd", "hp": 24.0, "dmg": 15.0, "speed": 95.0, "min_stage": 13, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 90.0, "top": -275.0, "tall": 1.45},
	&"thief": {"name": "좀도둑", "hint": "주인공의 스킬을 훔쳐 달아난다", "script": "res://src/enemies/thief.gd", "hp": 34.0, "dmg": 3.0, "speed": 185.0, "min_stage": 13, "weight": 1.2, "cap": 2, "role": &"special", "made": &"rag"},
	&"stalker": {"name": "뒤통수", "hint": "사라졌다가 등 뒤에서 벤다", "script": "res://src/enemies/stalker.gd", "hp": 36.0, "dmg": 9.0, "speed": 150.0, "min_stage": 14, "weight": 1.2, "cap": 2, "role": &"special", "made": &"rag"},
	&"cactus": {"name": "건들지마", "hint": "맞을수록 부풀다가 가시를 쏜다", "script": "res://src/enemies/cactus.gd", "hp": 60.0, "dmg": 8.0, "speed": 65.0, "min_stage": 14, "weight": 1.2, "cap": 3, "role": &"front", "made": &"hard"},
	&"roly": {"name": "칠전팔기", "hint": "쓰러져도 한 번은 벌떡 일어난다", "script": "res://src/enemies/roly.gd", "hp": 48.0, "dmg": 10.0, "speed": 95.0, "min_stage": 15, "weight": 1.2, "cap": 3, "role": &"front", "made": &"hard", "top": -412.0, "tall": 1.16},
	&"mortar": {"name": "대포거북", "hint": "멀리서 포탄을 연달아 쏘아 올린다", "script": "res://src/enemies/mortar.gd", "hp": 46.0, "dmg": 11.0, "speed": 60.0, "min_stage": 16, "weight": 1.0, "cap": 2, "role": &"ranged", "made": &"hard", "ranged": true, "leash": 50.0, "reach": 68.0},
	&"mole": {"name": "땅굴김씨", "hint": "땅속으로 따라와 발밑에서 솟는다", "script": "res://src/enemies/mole.gd", "hp": 40.0, "dmg": 10.0, "speed": 130.0, "min_stage": 16, "weight": 1.2, "cap": 3, "role": &"special", "made": &"rag"},
	&"bannerman": {"name": "응원단장", "hint": "깃발 곁의 적을 빠르고 튼튼하게 만든다", "script": "res://src/enemies/bannerman.gd", "hp": 58.0, "dmg": 8.0, "speed": 95.0, "min_stage": 17, "weight": 0.8, "cap": 1, "role": &"front", "made": &"rag", "top": -270.0, "tall": 2.20},
	&"cloud": {"name": "심술구름", "hint": "주인공을 따라가며 벼락을 세 번 친다", "script": "res://src/enemies/cloud.gd", "hp": 34.0, "dmg": 8.0, "speed": 70.0, "min_stage": 17, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"soft", "ranged": true, "leash": 160.0},
	&"brute": {"name": "큰형님", "hint": "바닥을 내려찍어 빨간 고리를 퍼뜨린다", "script": "res://src/enemies/brute.gd", "hp": 150.0, "dmg": 16.0, "speed": 70.0, "min_stage": 18, "weight": 0.6, "cap": 1, "role": &"front", "made": &"big", "top": -262.0},
	# --- made last ---
	&"squid": {"name": "먹통문어", "hint": "밟으면 아픈 먹물 웅덩이를 남긴다", "script": "res://src/enemies/squid.gd", "hp": 40.0, "dmg": 8.0, "speed": 75.0, "min_stage": 19, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"soft", "ranged": true, "leash": 110.0},
	&"healer": {"name": "약장수", "hint": "다친 적에게 약을 던져 낫게 한다", "script": "res://src/enemies/healer.gd", "hp": 36.0, "dmg": 5.0, "speed": 120.0, "min_stage": 19, "weight": 1.0, "cap": 1, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 200.0, "top": -402.0, "tall": 1.32},
	&"pinwheel": {"name": "바람개비", "hint": "바람을 십자로 불고 비스듬히 또 분다", "script": "res://src/enemies/pinwheel.gd", "hp": 54.0, "dmg": 10.0, "speed": 80.0, "min_stage": 20, "weight": 1.2, "cap": 2, "role": &"front", "made": &"rag"},
	&"bulb": {"name": "깜빡전구", "hint": "사라졌다가 주인공 옆에서 번쩍인다", "script": "res://src/enemies/bulb.gd", "hp": 36.0, "dmg": 10.0, "speed": 110.0, "min_stage": 20, "weight": 1.2, "cap": 3, "role": &"special", "made": &"hard"},
	&"sumo": {"name": "씨름꾼", "hint": "주인공을 번쩍 들어 멀리 내던진다", "script": "res://src/enemies/sumo.gd", "hp": 135.0, "dmg": 12.0, "speed": 80.0, "min_stage": 21, "weight": 0.8, "cap": 1, "role": &"front", "made": &"big"},
	&"train": {"name": "기차놀이", "hint": "줄지어 달려와 들이받는다", "script": "res://src/enemies/train.gd", "hp": 22.0, "dmg": 8.0, "speed": 115.0, "min_stage": 22, "weight": 1.2, "cap": 5, "role": &"special", "made": &"rag", "charge": true},
	&"eye": {"name": "뭘봐", "hint": "눈을 부릅뜨고 한쪽부터 차례로 훑는다", "script": "res://src/enemies/eye.gd", "hp": 58.0, "dmg": 10.0, "speed": 60.0, "min_stage": 23, "weight": 1.0, "cap": 2, "role": &"ranged", "made": &"soft", "ranged": true, "leash": 150.0},
	&"monkey": {"name": "바나나투수", "hint": "바나나를 부메랑처럼 던졌다 받는다", "script": "res://src/enemies/monkey.gd", "hp": 34.0, "dmg": 9.0, "speed": 120.0, "min_stage": 23, "weight": 1.2, "cap": 2, "role": &"ranged", "made": &"rag", "ranged": true, "leash": 130.0},
	&"band": {"name": "고무줄남매", "hint": "주인공을 사이에 두고 고무줄을 튕긴다", "script": "res://src/enemies/band.gd", "hp": 44.0, "dmg": 11.0, "speed": 125.0, "min_stage": 24, "weight": 1.2, "cap": 4, "role": &"special", "made": &"rag"},
	# --- they hurt by touch, shut the way, change the floor (the alley, then the animals) ---
	&"drum": {"name": "앗뜨거", "hint": "빨갛게 달군 드럼통을 밀고 달려온다", "script": "res://src/enemies/drum.gd", "hp": 52.0, "dmg": 8.0, "speed": 95.0, "min_stage": 25, "weight": 1.2, "cap": 2, "role": &"front", "made": &"hard", "top": -396.0, "reach": 40.0},
	&"mop": {"name": "미끄덩", "hint": "바닥을 물걸레로 적시고 밀대로 민다", "script": "res://src/enemies/mop.gd", "hp": 48.0, "dmg": 5.0, "speed": 105.0, "min_stage": 25, "weight": 1.2, "cap": 2, "role": &"front", "made": &"soft", "tall": 1.2},
	&"copycat": {"name": "쫄쫄이", "hint": "지나간 길을 불꽃막대를 들고 따라 걷는다", "script": "res://src/enemies/copycat.gd", "hp": 30.0, "dmg": 6.0, "speed": 150.0, "min_stage": 26, "weight": 1.2, "cap": 2, "role": &"special", "made": &"rag"},
	&"tape": {"name": "출입금지", "hint": "주인공 둘레에 테이프를 쳐서 가둔다", "script": "res://src/enemies/tape.gd", "hp": 54.0, "dmg": 8.0, "speed": 105.0, "min_stage": 26, "weight": 1.0, "cap": 1, "role": &"special", "made": &"rag", "top": -392.0},
	&"porcupine": {"name": "빠꾸도치", "hint": "가시를 세우고 엉덩이부터 달려든다", "script": "res://src/enemies/porcupine.gd", "hp": 46.0, "dmg": 8.0, "speed": 100.0, "min_stage": 25, "weight": 1.2, "cap": 2, "role": &"front", "made": &"soft"},
	&"beaver": {"name": "뚝딱비버", "hint": "통나무를 던져 가는 길에 둑을 쌓는다", "script": "res://src/enemies/beaver.gd", "hp": 56.0, "dmg": 9.0, "speed": 90.0, "min_stage": 25, "weight": 1.0, "cap": 2, "role": &"special", "made": &"soft", "top": -400.0},
	&"spider": {"name": "으악거미", "hint": "바닥에 털실을 깔고 걸리면 달려온다", "script": "res://src/enemies/spider.gd", "hp": 44.0, "dmg": 7.0, "speed": 115.0, "min_stage": 25, "weight": 1.0, "cap": 2, "role": &"special", "made": &"rag", "reach": 58.0},
	&"fox": {"name": "바꿔치기", "hint": "폭탄 상자를 놓고 주인공과 자리를 바꾼다", "script": "res://src/enemies/fox.gd", "hp": 40.0, "dmg": 11.0, "speed": 120.0, "min_stage": 26, "weight": 1.0, "cap": 1, "role": &"special", "made": &"soft", "top": -396.0},
	# bosses (hp = base × hp_scale; base 320 before stage 13, 385 from 13 — applied by the Director).
	# Their scripts do not exist yet: until they do, a boss stage is a designed elite formation.
	&"boss_ogre":   {"name": "두억시니", "sub": "철퇴 괴수", "script": "res://src/enemies/boss_ogre.gd", "hp": 320.0, "dmg": 12.0, "speed": 85.0, "boss": true, "min_stage": 3, "weight": 0.0, "cap": 1},
	&"boss_yaksha": {"name": "쌍칼 야차", "sub": "쌍검 살수", "script": "res://src/enemies/boss_yaksha.gd", "hp": 320.0, "dmg": 12.0, "speed": 170.0, "boss": true, "min_stage": 6, "weight": 0.0, "cap": 1},
	&"boss_shaman": {"name": "먹구름 무당", "sub": "벼락 술사", "script": "res://src/enemies/boss_shaman.gd", "hp": 320.0, "dmg": 12.0, "speed": 90.0, "boss": true, "min_stage": 9, "weight": 0.0, "cap": 1},
}

## How each of them fights, on its codex page: what it does to hit the hero, then what else is peculiar to it. Every sentence was
## read off the script of that kind: change them together.
const HOW := {
	&"slime": {
		"attack": "가까워지면 주인공 발치나 달려가는 앞쪽에 빨간 원을 그리며 몸을 잔뜩 움츠린다. 그러다 폴짝 뛰어 그 원 위로 철퍼덕 떨어지고, 잠깐 그대로 퍼져 있다.",
		"trait": "걷지는 못하고 뛰어서만 다닌다. 뛰는 거리와 박자가 저마다 달라 여럿이 모이면 제각각 통통 튀며 온다.",
	},
	&"grunt": {
		"attack": "앞까지 걸어와 빨간 부채꼴을 그리며 식칼을 머리 위로 힘겹게 치켜든다. 그러고는 온몸으로 내려친다.",
		"trait": "한 번 치고 나면 머리에 쓴 냄비가 눈까지 흘러내려, 밀어 올리느라 잠깐 아무것도 못 한다. 칠 틈을 엿볼 때는 반걸음 들어왔다 빠지며 겁을 준다.",
	},
	&"gnat": {
		"attack": "주인공 둘레를 어지럽게 맴돌다 딱 멈춰 짧은 빨간 줄을 긋는다. 그러고는 빨대 코를 앞세워 그 줄을 따라 쏜살같이 날아가 찌른다.",
		"trait": "찌르고 나면 빨대 코가 바닥에 꽂힌다. 쑥 뽑힐 때까지 거꾸로 매달려 버둥거린다.",
	},
	&"slinger": {
		"attack": "굵은 팔을 붕붕 돌리는 동안 빨간 줄이 주인공이나 그 조금 앞을 졸졸 따라다닌다. 줄이 딱 멈추면 곧 그 줄을 따라 돌이 날아온다. 던진 뒤에는 그 자리에서 숨을 고른다.",
		"trait": "멀찍이 떨어져 싸우려 든다. 주인공이 바짝 붙으면 뒷걸음치지만, 오래는 못 가고 멈춰 서서 던진다.",
	},
	&"charger": {
		"attack": "발굽으로 땅을 벅벅 긁으며 주인공 쪽으로 빨간 줄을 긋는다. 그러고는 그 줄을 따라 곧장 내달려 들이받는다. 받히면 멀리 나가떨어진다.",
		"trait": "달리는 동안에는 때려도 밀리지 않는다. 다 달리고 나면 어지러워 주저앉고, 그동안은 더 아프게 맞는다.",
	},
	&"pigeon": {
		"attack": "웅크린 채 빨간 원 세 개를 한 줄로 그리고 푸드덕 날아오른다. 주인공이 있는 곳이나 달려가는 길 위로 날아가며 원마다 똥을 하나씩 차례로 떨군다.",
		"trait": "평소에는 주인공을 본체만체 바닥이나 쪼며 어슬렁거린다. 한 번 날고 나면 숨이 차서 내려앉은 자리에서 헐떡인다.",
	},
	&"bomber": {
		"attack": "주인공 곁으로 달려와 제 심지에 불을 붙인다. 몸을 따라다니는 빨간 원이 다 차면 펑 터져 없어지고, 휘말리면 멀리 날아간다.",
		"trait": "한번 붙은 불은 맞아도 안 꺼지고 죽어야 꺼진다. 몸이 밀리면 원도 같이 밀린다. 터질 때는 곁에 있던 다른 적도 다친다.",
	},
	&"sneezer": {
		"attack": "숨을 세 번 들이마시며 넓은 빨간 부채꼴을 주인공 쪽으로 느릿느릿 돌린다. 에취 하는 순간 그 안에 있던 주인공은 훌쩍 날아간다.",
		"trait": "재채기가 어찌나 센지 제 몸도 뒤로 밀려난다. 그러고는 코를 닦느라 정신이 없고, 이때는 더 아프게 맞는다.",
	},
	&"shield": {
		"attack": "문짝을 앞세우고 다가와 빨간 부채꼴을 그린 뒤 문짝째 밀친다. 맞으면 저만치 밀려난다. 밀친 뒤에는 문짝이 바닥에 엎어져 잠깐 못 막는다.",
		"trait": "앞에서 때리면 문짝에 막혀 조금만 다친다. 잇달아 네 번 막거나 스킬에 맞으면 문짝이 뒤로 젖혀져 한동안 못 막는다.",
	},
	&"frog": {
		"attack": "입을 쩍 벌리고 가늘고 긴 빨간 줄을 긋더니 그 줄로 혀를 쏜다. 멀리서 걸려도 제 코앞까지 단숨에 끌어온다.",
		"trait": "헛치면 혀가 바닥에 철썩 붙어 버린다. 떼어 낼 때까지 낑낑대느라 꼼짝 못 하고, 그동안은 더 아프게 맞는다.",
	},
	&"roller": {
		"attack": "몸을 공처럼 말고 제자리에서 돌며, 굴러갈 길을 빨간 줄로 미리 다 그린다. 그러고는 그 길로 굴러온다. 치이면 길 밖으로 튕겨 나간다.",
		"trait": "벽에 닿으면 튕겨서 많게는 두 번까지 꺾인다. 다 구르면 발랑 뒤집혀 버둥거리고, 이때는 훨씬 더 아프게 맞는다.",
	},
	&"splitter": {
		"attack": "둘레에 빨간 원을 그린 채 몸을 잔뜩 부풀리며 슬금슬금 다가온다. 원이 다 차면 철퍼덕 엎어져 덮치고, 맞으면 밀려난다. 그러고는 잠깐 납작하게 퍼져 있다.",
		"trait": "죽는다고 끝이 아니다. 몸이 갈라지며 막내 셋이 사방으로 튀어나온다.",
	},
	&"mite": {
		"attack": "쪼르르 달려와 제 둘레에 작은 빨간 원을 그리고 앙 문다. 물고 나면 폴짝 물러나 숨을 고르고 또 달려든다.",
		"trait": "세쌍둥이가 죽을 때만 나온다. 튀어나와 바닥에 닿기 전까지는 때려도 안 맞는다.",
	},
	&"hen": {
		"attack": "뒤뚱뒤뚱 다가와 몸을 뒤로 한껏 젖히고, 빨간 부채꼴이 다 차면 부리로 바닥까지 콱 쫀다. 그러고는 부리가 박혀 잠깐 쩔쩔맨다.",
		"trait": "틈틈이 주저앉아 끙끙대며 알을 낳는다. 3초쯤 지나면 알에서 삐약이가 나오는데, 어미가 쓰러진 뒤에도 마찬가지다.",
	},
	&"chick": {
		"attack": "주인공에게 쪼르르 달려와 납작 엎드리면 주인공이 선 자리나 달려가는 앞쪽에 작은 빨간 원이 뜬다. 곧 그 안으로 폴짝 뛰어들며 부리로 쫀다.",
		"trait": "한 번 쪼고 나면 모자처럼 쓴 알껍데기가 눈을 덮어 잠깐 비틀거린다. 알일 때 부서지면 아예 나오지 못한다.",
	},
	&"shaman": {
		"attack": "멀찍이서 중얼거리다가 지팡이를 머리 위로 쳐들면 주인공이 선 자리나 달려가는 앞쪽에 빨간 원이 뜬다. 마구 흔들던 지팡이로 바닥을 쾅 내리치는 순간, 거기에 벼락이 떨어진다.",
		"trait": "주문을 외는 동안에는 웬만큼 맞아도 멈추지 않는다. 쓰러지거나 기절하면 원도 함께 사라진다.",
	},
	&"crab": {
		"attack": "옆걸음으로 왔다 갔다 하다가 주인공과 나란히 서면 두 집게를 치켜든다. 왼쪽과 오른쪽에 빨간 줄이 깔리고, 집게가 양쪽으로 한꺼번에 튀어나가 꽉 집는다.",
		"trait": "위아래로는 집게를 못 뻗는다. 한번 뻗은 집게는 바닥에 박혀서, 맞아도 1초 가까이 빠지지 않는다.",
	},
	&"drummer": {
		"attack": "한 발을 높이 들고 제 둘레에 빨간 원을 그린 뒤 쿵 내리찍는다. 곧이어 가운데가 뻥 뚫린 더 큰 원이 생기고, 반대 발로 쾅 찍는다.",
		"trait": "쿵은 가까운 곳을, 쾅은 그 바깥을 때린다. 다 구르고 나면 배를 벅벅 긁는데, 맞아도 아랑곳없이 마저 긁는다.",
	},
	&"sniper": {
		"attack": "멀리서 쪼그려 앉아 긴 빨대를 물면 빨간 줄이 주인공이나 그 조금 앞을 따라다닌다. 줄이 딱 멈추고 0.65초 뒤에 그 줄을 따라 쏜다. 맞으면 멀리 밀려난다.",
		"trait": "한번 겨누면 웬만큼 맞아도 그만두지 않는다. 겨누기 전에 주인공이 가까이 오면 쏘지 못하고 뒷걸음질만 친다.",
	},
	&"thief": {
		"attack": "살금살금 등 뒤를 노리고, 달리는 주인공은 길목에서 기다린다. 두 손을 번쩍 들고 빨간 부채꼴을 그린 뒤 확 덮친다. 걸리면 스킬을 빼앗겨 한동안 못 쓰고, 빗나가면 저 혼자 엎어진다.",
		"trait": "훔치고 나면 내빼는데, 3초쯤 뛰면 숨이 차 멈춰 서서 헐떡인다. 도둑이 쓰러지면 스킬은 바로 돌아온다.",
	},
	&"stalker": {
		"attack": "주인공 둘레를 살금살금 돌다 바닥으로 쑥 꺼진다. 등 뒤에서 불쑥 솟아나 빨간 부채꼴을 그리고 칼 두 자루로 벤다. 등 뒤가 벽이거나 주인공이 달리고 있으면 앞에서 나오기도 한다.",
		"trait": "숨은 동안에는 맞지 않고 바닥에 희미한 자국만 보인다. 벤 뒤에는 1초 남짓 비틀거리는데, 이때 맞으면 더 크게 다친다.",
	},
	&"cactus": {
		"attack": "화분째 콩콩 뛰어와 곁을 맴돌고, 뛰어다니는 주인공은 지나갈 길목에 서서 기다린다. 몇 대 맞거나 크게 다치면 빨간 원을 그리며 공처럼 부풀어 터지고, 가시 여덟 개가 원 밖까지 날아간다.",
		"trait": "먼저 때리는 법은 없고, 맞을 때마다 조금씩 뚱뚱해진다. 터지면 1.5초 동안 대머리가 되는데, 이때 맞으면 더 크게 다친다.",
	},
	&"roly": {
		"attack": "좌우로 기우뚱거리며 다가와 옆에 서서 몸을 뒤로 한껏 젖힌다. 앞에 빨간 원이 다 차면 온몸으로 쿵 엎어지며 덮친다.",
		"trait": "쓰러질 만큼 맞아도 처음 한 번은 체력을 조금 남긴 채 드러눕기만 한다. 그대로 1.6초가 지나면 체력을 절반 가까이 채우고 일어나 더 빨라진다.",
	},
	&"mortar": {
		"attack": "멀찍이 엎드려 등에 난 대포로 포탄을 세 발까지 잇달아 쏜다. 주인공이 선 자리와 그 둘레나 달려가는 길 위에 떨어지고, 떨어질 곳마다 빨간 원이 먼저 뜬다.",
		"trait": "주인공이 가까이 오면 쏘다가도 대포를 접고 물러나고, 멀어지면 남은 포탄을 마저 쏜다. 쓰러지면 날아가던 포탄도 함께 사라진다.",
	},
	&"mole": {
		"attack": "머리부터 땅으로 파고들면 빨간 원이 주인공을 따라다니거나 조금 앞질러 간다. 원이 멈추고 0.3초쯤 뒤 그 자리에서 솟구쳐 삽 같은 두 손을 쳐올린다. 맞으면 밀려난다.",
		"trait": "땅속에서는 맞지 않고 흙더미만 보인다. 솟고 나면 제 구멍에 끼어 1초 넘게 낑낑대는데, 이때 맞으면 더 크게 다친다.",
	},
	&"bannerman": {
		"attack": "다른 적들 뒤에 서서 커다란 깃발을 흔든다. 주인공이 코앞에 붙으면 빨간 부채꼴을 그리고 깃대 끝으로 쿡 찌른다. 맞으면 뒤로 밀려난다.",
		"trait": "깃발 곁에 있는 적은 걸음이 빨라지고 맞아도 덜 다친다. 단장이 쓰러지면 그 힘도 바로 사라진다.",
	},
	&"cloud": {
		"attack": "몸을 빵빵하게 부풀리며 주인공이 서 있는 자리나 달려가는 앞쪽에 빨간 원을 그리고 벼락을 떨어뜨린다. 자리를 새로 잡아 가며 세 번까지 잇달아 친다. 맞으면 살짝 밀려난다.",
		"trait": "벼락을 다 쏟으면 짜낸 걸레처럼 1초쯤 축 처진다. 구름이 쓰러지면 아직 안 친 벼락도 함께 사라진다.",
	},
	&"brute": {
		"attack": "발밑에 빨간 원을 그리고 두 주먹으로 바닥을 내려찍는다. 거기서 퍼지는 빨간 고리에 닿아도 다친다. 가까이 있으면 빨간 부채꼴을 그리고 팔을 휘둘러 멀리 날리기도 한다.",
		"trait": "맞아도 밀리거나 움찔하지 않고 기절도 짧다. 공격 준비 중에는 6초에 한 번만 기절한다.",
	},
	&"squid": {
		"attack": "머리에 먹물을 가득 채웠다가 주인공 쪽으로 높이 뱉는다. 떨어질 자리에 빨간 원이 뜨고, 맞으면 살짝 밀려난다. 두 번에 한 번은 두 덩이를 한꺼번에 뱉는다.",
		"trait": "떨어진 먹물은 4초 동안 빨간 웅덩이로 남아, 밟고 있으면 조금씩 계속 다친다. 문어가 쓰러지면 웅덩이도 금방 마른다.",
	},
	&"healer": {
		"attack": "다른 적 뒤에 숨어 다니며 다친 적에게 약병을 던져 체력을 채워 준다. 사이사이 주인공에게는 빨간 병을 던진다. 떨어질 자리에 빨간 원이 뜨고, 맞으면 밀려난다.",
		"trait": "약병을 치켜들었을 때 때리면 병이 깨진다. 등에 진 약장이 무거워 몇 초마다 주저앉아 모자로 부채질을 한다.",
	},
	&"pinwheel": {
		"attack": "날개를 세차게 돌리며 제 몸에서 네 쪽으로 빨간 줄을 긋고 바람을 뿜는다. 곧이어 줄을 비스듬히 틀어 한 번 더 뿜는다. 맞으면 줄 옆으로 밀려난다.",
		"trait": "다 불고 나면 날개가 빠져 하늘로 날아간다. 1초쯤 막대만 남아 날개가 내려오기를 기다린다.",
	},
	&"bulb": {
		"attack": "불을 깜빡이다 사라졌다가 주인공 옆에 불쑥 나타난다. 제 둘레에 빨간 원을 그리며 점점 환해지다가 번쩍한다. 맞으면 밀려난다.",
		"trait": "사라진 동안에는 때려도 안 맞는다. 번쩍이고 나면 불이 나가 1.5초 동안 손을 뻗고 더듬더듬 걷는다.",
	},
	&"sumo": {
		"attack": "빨간 부채꼴을 그리고 덥석 잡아, 머리 위로 들었다가 내던진다. 조금 떨어져 있거나 방금 던진 뒤에는 한쪽 다리를 들며 빨간 원을 그리고 쿵 굴러 밀어낸다.",
		"trait": "맞아도 안 밀리지만 헛잡고 1초쯤 헐떡일 때는 밀린다. 기절도 짧고, 공격 준비 중에는 6초에 한 번만 기절한다.",
	},
	&"train": {
		"attack": "맨 앞 아이가 기적을 뿌뿌 울리면 주인공 쪽으로 빨간 줄이 뻗는다. 그 줄을 따라 줄줄이 달려오고, 부딪히면 옆으로 밀려난다.",
		"trait": "다 달리면 한데 엎어져 잠깐 피해를 30% 더 받는다. 맨 앞이 쓰러지면 다음 아이가 이끌고, 혼자 남으면 울며 뛰다 빨간 원 위로 엎어진다.",
	},
	&"eye": {
		"attack": "우뚝 서서 눈을 부릅뜨고 주인공 쪽으로 넓은 빨간 부채꼴을 펼친다. 부채꼴은 네 조각이고, 눈길이 한쪽 끝부터 한 조각씩 훑는다. 걸리면 뒤로 밀려난다.",
		"trait": "훑기 시작하는 쪽이 매번 바뀌는데, 주인공이 달리면 달리는 쪽으로 훑는다. 다 훑으면 눈이 시려 신발로 비비고, 1.2초 동안 피해를 25% 더 받는다.",
	},
	&"monkey": {
		"attack": "한쪽 다리를 들고 빨간 줄을 그은 뒤 바나나를 던진다. 바나나는 줄 끝까지 갔다가 같은 길로 돌아온다. 갈 때도 올 때도 맞으면 옆으로 밀려난다.",
		"trait": "바나나가 돌아올 때까지 빈손으로 서서 기다린다. 그사이 투수가 쓰러지면 바나나도 툭 떨어진다.",
	},
	&"band": {
		"attack": "둘이 주인공을 가운데 두거나 달리는 길을 가로막고 서서 고무줄을 힘껏 당긴다. 둘 사이에 빨간 줄이 생기고, 고무줄이 튕길 때 맞으면 옆으로 멀리 밀려난다.",
		"trait": "튕기고 나면 둘 다 1초쯤 주저앉는다. 하나가 쓰러지면 남은 하나는 고무줄에 얼굴을 맞고, 그 뒤로는 혼자 새총처럼 쏜다.",
	},
	&"drum": {
		"attack": "부채질로 고구마 드럼통에 불을 지핀다. 빨간 원이 다 차면 시뻘건 통을 밀며 3.4초 동안 주인공이 가려는 쪽으로 달린다. 통에 닿으면 데고, 닿아 있으면 0.7초마다 또 덴다.",
		"trait": "수레가 무거워 방향을 휙휙 못 바꾼다. 다 달리면 1.7초 동안 뜨거운 고구마를 이 손 저 손으로 옮긴다. 쓰러지면 그 자리에 숯불이 쏟아져 3초 동안 남는다.",
	},
	&"mop": {
		"attack": "지나갈 길목에 와 있다가, 가까워지면 빨간 줄을 긋고 젖은 밀대로 배를 확 민다. 아프기보다는 멀리 밀려난다.",
		"trait": "주인공이 가려는 길을 가로질러 물걸레질을 한다. 젖은 바닥은 6.5초쯤 가고, 그 위에서는 발이 미끄러져 출발도 방향 바꾸기도 멈추기도 늦다.",
	},
	&"copycat": {
		"attack": "불꽃막대에 불을 붙이고, 주인공이 지나간 길을 5초 동안 그대로 따라 걷는다. 1.5초 뒤에서 시작해 0.7초 뒤까지 붙는다. 같은 길을 빙빙 돌면 앞에 가 있다. 불꽃에 닿으면 덴다.",
		"trait": "한 번 지지고 나면 0.6초 동안 깔깔 웃느라 못 움직인다. 불꽃이 다 타면 1.3초 동안 꺼진 막대를 흔들어 본다. 둘이 있으면 하나는 조금 더 늦게 따라온다.",
	},
	&"tape": {
		"attack": "호루라기를 불고는 주인공을 빙 돌며 출입금지 테이프를 친다. 그러고는 터놓은 틈에 서서, 가까이 온 주인공에게 빨간 부채꼴을 그리고 봉을 휘두른다. 안 나오면 1.2초 뒤에 들어온다.",
		"trait": "테이프는 4.5초 뒤에 저절로 걷힌다. 0.55초쯤 밀거나 두 번 때리면 통째로 넘어간다. 봉을 휘두르고 나면 0.9초 동안 숨을 고른다.",
	},
	&"porcupine": {
		"attack": "등을 돌리고 가시를 빨갛게 세운다. 빨간 원이 다 차면 삑삑 소리를 내며 엉덩이부터 곧장 달려든다. 세 번까지 잇달아 온다. 선 가시에 닿으면 찔리고, 닿아 있으면 0.7초마다 또 찔린다.",
		"trait": "주인공이 멀면 0.8초까지 더 겨누고, 코앞이면 0.5초쯤 멈췄다가 달려든다. 달리는 동안에는 방향을 못 바꾼다. 다 달리면 가시가 눕고, 1.3초 동안 배를 깔고 혀를 내민 채 헐떡인다.",
	},
	&"beaver": {
		"attack": "지나갈 길목에 와 있다가, 가까워지면 등을 돌리고 꼬리를 든다. 빨간 줄이 다 차면 넓적한 꼬리로 바닥을 내리친다.",
		"trait": "통나무 다섯 개를 던져 주인공이 가려는 길을 가로질러 둑을 쌓는다. 통나무에 맞아도 안 다친다. 둑은 6초쯤 서 있고, 0.8초쯤 밀거나 세 번 때리면 무너진다.",
	},
	&"spider": {
		"attack": "주인공이 털실에 걸리면 제일 가까운 거미가 쏜살같이 달려와 빨간 부채꼴을 그리고 문다. 물고 나면 1초 동안 다리를 쭉 뻗고 엎드려 있다.",
		"trait": "엉덩이에서 털실 뭉치를 쏘아 바닥에 길게 깐다. 털실 위에서는 걸음이 절반보다 느려지고, 0.6초쯤 헤치고 걸으면 끊어진다. 놔두면 8초 뒤에 사라진다.",
	},
	&"fox": {
		"attack": "발밑에 폭탄 상자를 놓는다. 주인공 머리에도 나뭇잎이 앉으면 곧 펑 하고 둘의 자리가 바뀐다. 1초쯤 뒤에 상자가 터지고, 도토리 셋이 튀어 주인공이 가는 데로 떨어진다.",
		"trait": "주인공이 너무 멀거나 스킬을 쓰는 중이면 자리를 못 바꾼다. 그러면 제 상자에 제가 당해 체력을 4분의 1 잃고 1.6초 동안 비틀거린다. 먼저 쓰러지면 상자는 터지지 않는다.",
	},
}

const BOSS_ORDER: Array[StringName] = [&"boss_ogre", &"boss_yaksha", &"boss_shaman"]
const AFFIXES: Array[StringName] = [&"swift", &"steel", &"split", &"volatile"]
## An enemy with a crown over its head (World._make_elite): bigger, tougher, stronger, and one thing more.
const CROWN := {
	&"swift": "더 빨리 걷고 공격 준비도 대체로 짧다",
	&"steel": "처음 여섯 번은 40% 덜 다친다",
	&"split": "쓰러진 자리에서 작은 적 셋이 나온다",
	&"volatile": "쓰러지고 잠시 뒤 그 자리가 터진다",
}

## What a kind leaves behind or hatches (its own script calls it into the world).
const BRINGS: Dictionary = {&"splitter": &"mite", &"hen": &"chick"}

static var _cache: Dictionary = {}


## Stage scaling: the curves of the land being played (Land.LIST), times the global dial.
static func hp_scale(stage: int) -> float:
	return Land.hp_at(stage) * Tune.hp


static func dmg_scale(stage: int) -> float:
	return Land.dmg_at(stage) * Tune.dmg


## Formation role of a kind (see the header): &"front" | &"ranged" | &"special".
static func role(kind: StringName) -> StringName:
	if not DATA.has(kind):
		return &"front"
	return DATA[kind].get("role", &"front")


## Px a ranged kind may stray from its formation post (0 = free).
static func leash(kind: StringName) -> float:
	if not DATA.has(kind):
		return 0.0
	return float(DATA[kind].get("leash", 0.0))


## What it leaves the picture as when it dies (Fx.pop).
static func made(kind: StringName) -> StringName:
	return DATA[kind].get("made", &"soft") if DATA.has(kind) else &"soft"


static func exists(kind: StringName) -> bool:
	return DATA.has(kind) and ResourceLoader.exists(DATA[kind].script)


## Instantiate an enemy node of `kind` (null if its script is missing).
static func create(kind: StringName) -> Enemy:
	if not DATA.has(kind):
		push_error("EnemyDB: unknown enemy '%s'" % kind)
		return null
	var scr := _script(kind)
	return scr.new() as Enemy if scr != null else null


static func _script(kind: StringName) -> GDScript:
	var path: String = DATA[kind].script
	if not _cache.has(path):
		var loaded: GDScript = null
		if not ResourceLoader.exists(path):
			push_warning("EnemyDB: script missing for '%s' (%s)" % [kind, path])
		else:
			loaded = load(path) as GDScript
			if loaded == null or not loaded.can_instantiate():
				push_error("EnemyDB: script for '%s' failed to load" % kind)
				loaded = null
		_cache[path] = loaded
	return _cache[path]


## Reading a kind's script takes long enough to be seen (some 40 ms on a computer), so it is done where nobody sees it:
## one of them while a page stands still (Ui), and all that a stage brings before it begins (read_all).
static func known(kind: StringName) -> bool:
	return DATA.has(kind) and _cache.has(DATA[kind].script)


## Reads one that is not known yet, those of the chosen land first, in the order they come: of its stages up to `upto`, or of
## the whole game. False = there is none left.
static func warm(land: int, upto: int = Land.STAGES) -> bool:
	var first := Formations.debuts(land)
	for list: Dictionary in [first, DATA]:
		for kind: StringName in list:
			if upto < Land.STAGES and int(first.get(kind, Land.STAGES)) > upto:
				continue
			if not known(kind) and exists(kind):
				_script(kind)
				return true
	return false


## Everybody a stage brings, and whom they bring along: nothing is read in the middle of the fight.
static func read_all(form: Dictionary) -> void:
	while read_next(form, Land.cur):
		pass


## Reads one of them that is not known yet. False = there is none left.
static func read_next(form: Dictionary, land: int) -> bool:
	var first: StringName = Land.LIST[land - 1].first    # (what a splitting elite falls apart into)
	if not known(first):
		_script(first)
		return true
	for w: Dictionary in form.get("waves", []):
		for u: Dictionary in w.units:
			for kind: StringName in [u.kind, BRINGS.get(u.kind, &"")]:
				if kind != &"" and not known(kind) and exists(kind):
					_script(kind)
					return true
	return false


## A detached enemy node for UI previews ("새로운 적" banner, bestiary): it draws its body in an
## idle state and is never ticked or registered in the world. The caller adds it as a child,
## positions / scales it and calls queue_redraw() each frame. Free it when done.
static func make_preview(kind: StringName) -> Enemy:
	var e := create(kind)
	if e == null:
		return null
	var d: Dictionary = DATA[kind]
	e.kind = kind
	e.title = d.name
	e.world = G.world
	e.preview = true
	e.max_hp = float(d.hp)
	e.hp = e.max_hp
	e.dmg = float(d.dmg)
	e.speed = float(d.speed)
	e.is_boss = d.get("boss", false)
	e.setup()
	e.state = &"idle"
	e.material = Ink.mat()
	return e


## Boss for a boss stage (Cfg.is_boss_stage) and its cycle (1 = the first time round).
static func boss_for(stage: int) -> StringName:
	return BOSS_ORDER[maxi(stage / Cfg.BOSS_EVERY - 1, 0) % BOSS_ORDER.size()]


static func boss_cycle(stage: int) -> int:
	return maxi(stage / Cfg.BOSS_EVERY - 1, 0) / BOSS_ORDER.size() + 1


## Where a kind is met first: Vector2i(land, stage). (0, 0) = in no land that is made (what another enemy leaves behind).
static func first_met(kind: StringName) -> Vector2i:
	for land in range(1, Land.last_made() + 1):
		var at: int = Formations.debuts(land).get(kind, 0)
		if at > 0:
			return Vector2i(land, at)
	return Vector2i.ZERO


## Kinds that are met for the first time in this land on exactly this stage (its opening shows them by name).
static func introduced(stage: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var first := Formations.debuts()
	for k: StringName in first:
		if int(first[k]) == stage:
			out.append(k)
	return out
