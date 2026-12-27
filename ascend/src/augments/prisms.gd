class_name Prisms
## The prism augments: forty-six rule-changing cards, each at most once per run. Each entry of LIST:
##   { "id": StringName, "name": String, "group": "공" | "방", "glyph": String (one Hangul syllable),
##     "build": String (the build it feeds, same words as the stat cards; "" = any),
##     "chip": String (when it triggers, e.g. "평타"),
##     "text": String (card copy: line 1 is the single best line and stands alone, line 2 is optional),
##     "detail": String (the exact rule with its numbers) }
## apply(id, p) registers the prism's hooks on the player with owner id &"prism".
##
## Where things are: this file has LIST, apply() and the rules of the first sixteen; prisms_more.gd the
## rules of the next fourteen, prisms_look.gd the drawings of those thirty; prisms_play.gd the rules of six
## more (폭탄 돌리기, 부메랑, 주사위, 돼지 저금통, 그대로 멈춰라, 박치기), prisms_play_look.gd their drawings;
## prisms_toys.gd the rules of the ones that put a toy on the field (동그라미 그리기, 따라쟁이, 거인, 오리 가족,
## 우산, 징검다리, 팽이, 피아노, 불꽃놀이, 한 줄로 묶기), prisms_toys_look.gd their drawings.
##
## Names say what happens, in words a child uses (두 번 치기, 볼링, 고기 한 점). No coined hanja, no drama.
##
## Rules every prism follows:
##   - Damage spawned from a hook never strikes inside the hook: it goes through world.defer().
##     It is src &"proc", except 회전 칼날, 작은 새 and 오리 가족 (&"summon"), 달리며 베기 (&"dash": the name of that hit
##     class only — there is no dash in the game, the prism cuts the path the hero RAN), the repeat of 두 번
##     치기 (&"basic" + echo) and the repeat of 스킬 한 번 더 (the skill's own src + echo).
##   - Nothing here listens to &"proc" / &"summon" / echo hits in order to deal damage, so no prism
##     can chain into itself or into another prism. 집중 공격 and 마무리 react to ANY damage, but they
##     spawn none (a mark and a kill). 고기 한 점 listens to the repeated skill as well: it only heals.
##     돼지 저금통 saves direct hits only, never what a prism or its own coins deal.
##   - Rolls and counters are evaluated once per swing (Hit.swing_id), never per target.
##   - Per-run state lives in the closures made by apply() and in p.vars; the Director clears both
##     (and the hooks) on every run start. Taking the card again rebuilds all of it: a resumed run is
##     exactly that, and it starts at the top of a round.
##   - No prism takes anything away from the hero.
##
## One band: an offensive prism is worth about a third more damage in the fight it is built for and little
## in the others; none is the answer to everything. Measured with test/prisms_bench.gd (bots of three jobs, a
## crowd and one big enemy, two seeds, one prism on top of four stat cards): +12 .. +24 % over all of it (회전
## 칼날 +7 %), +20 .. +43 % in the job and fight that suit it best. A defensive
## one takes a third to all of the damage out of a round
## that is played well, about 40-60 % of one that is played badly.
## The toys, measured the same way (stage 9, six jobs, two seeds, 60 s): 따라쟁이 +16 %, 거인 +12 %, 오리 가족 +17 %
## (four jobs). 동그라미 그리기 is worth what one draws with it: +6 % to a player who never thinks of it (who steps on
## the line is pricked), +26 % to one who runs rings round them (three jobs; against the same rings without it).
## 우산 takes 45 % off what he loses (a third in a crowd, half against one big enemy; six jobs, four seeds) and adds +2 %.
## (stage 9, six jobs, two or three seeds, 70 s, a player who does nothing special:) 징검다리 +15 %, 팽이 +21 %, 피아노 +16 %,
## 불꽃놀이 +21 %, 한 줄로 묶기 +14 %. Who runs to the stones gets +32 % out of them and who chases the top +33 %
## (against the same running about without them).
## The ones that ADD damage (칼바람, 벼락,
## 회전 칼날, 터지는 치명타, 달리며 베기, 튕기는 평타, 작은 새, 볼링, 큰 망치, 주먹세례, 폭탄 돌리기, 부메랑, 박치기,
## 동그라미 그리기, 오리 가족, 징검다리, 팽이, 피아노, 불꽃놀이) fall
## behind as the hero's own hits grow, unless the build feeds them; the ones that MULTIPLY (두 번 치기, 결정타,
## 집중 공격, 마무리, 스킬 달인, 몰아치기, 스킬 한 번 더, 뿌리내리기, 시작이 반, 도움닫기, 주사위, 돼지 저금통, 따라쟁이,
## 한 줄로 묶기) keep their share.
## A crowd feeds 튕기는 평타, 볼링, 주먹세례, 터지는 치명타, 폭탄 돌리기, 박치기, 한 줄로 묶기; one big enemy 집중 공격, 큰 망치,
## 부메랑, 돼지 저금통; keeping still 뿌리내리기 and 부메랑, running 도움닫기 and 달리며 베기.
## A prism is the centre of a build because the STAT cards feed it:
##   특성 강화 (proc_dmg)  every proc and summon here and 달리며 베기 hit harder; each such card also adds a
##                         blade to 회전 칼날 (2 → 5) and a fork to 벼락 (3 → 6)
##   범위 확대 (area)      wider waves, blows, mallet and balls; from 범위 ×1.25 / ×1.55 칼바람 throws 2 / 3
##   공격 속도 (aspd)      칼바람, 결정타, 두 번 치기, 튕기는 평타, 주사위 and 스킬 충전 come round faster
##   치명타 (crit)         집중 공격 finds its mark, 터지는 치명타 and 별 다섯 개 fire more often
##   스킬 강화             스킬 달인, 벼락, 스킬 한 번 더, 고기 한 점, 돼지 저금통, 그대로 멈춰라, 팽이, 피아노, 한 줄로 묶기 and 스킬 충전 turn
##                         skills into the main weapon
##   이동 속도             달리며 베기 and 도움닫기 are ready sooner
## Healing prisms carry their own limits (they do not touch Player.lifesteal): 빨대 1 % of maximum health a
## second, shield included; 고기 한 점 four pieces of 3 % per cast. (A round costs a player who plays badly about
## 30-50 % of his health and lasts about 25 s: each gives back a good part of that, never all of it.)
## The shockwaves, 폭탄 돌리기 and 터지는 치명타 are explosions (Hit.explosion): a pirate's 화약 ignites on them.
##
## HUD contract (optional; nothing here needs a HUD):
##   p.buffs chips, id &"prism_<id>" (a chip whose dur is HOLD is a state display, not a timer):
##     prism_swordwave  stacks = swings counted toward the next wave (0 .. 2)
##     prism_finisher   stacks = hits counted (0 .. 3); 3 = the next basic is the big one
##     prism_undying    stacks 1 = ready, 0 = spent until the next boss stage is cleared
##     prism_barrier    stacks 1 = shield up; stacks 0 with dur 7 = recharging (timer = time left)
##     prism_laststand  stacks = current damage bonus in percent (0 .. 50)
##     prism_retaliate  dur 1.5 = internal cooldown running
##     prism_frenzy     stacks = 몰아치기 stacks (1 .. 5), dur = time left
##     prism_roots      stacks = roots out (0 .. 5)              prism_hammer    dur 5 = until the next blow
##     prism_headstart  stacks 1: waiting (HOLD) or running (10)  prism_runup     stacks = bonus in percent
##     prism_stars      stacks = stars (0 .. 5)                   prism_guards    stacks = shields left (0 .. 3)
##     prism_tab        dur 5 = something is still owed           prism_bomb      stacks = hands (1 .. 5), there while it burns
##     prism_boomerang  stacks = catches in a row (0 .. 5)        prism_dice      stacks = basics counted (0 .. 4)
##     prism_piggy      stacks = how full it is in percent        prism_bonk      dur 6 = until the next one
##     prism_statues    dur 4 = until the next one                prism_giant     dur 4 = how long he stays big
##     prism_ducks      stacks = ducklings in the line (0 .. 6)
##     prism_piano      stacks = skills counted (0 .. 3)         prism_rocket    stacks = fallen enemies counted (0 .. 5)
##   p.vars[&"prism_pulse"][id] = G.rt of that prism's last trigger (pulse the chip when it changes)
##   p.vars[&"prism_count"][id] = how many times it triggered this run (tests / result screen)

const HOLD := 99999.0
const SFX_GAP := 0.08               # real seconds between two throttled proc sounds

# 두 번 치기
const TWIN_BAG := 5                 # shuffle bag: TWIN_WINS winning draws in every TWIN_BAG swings that hit
const TWIN_WINS := 3
const TWIN_DELAY := 0.12
const TWIN_KNOCK := 4.0             # the repeat pins the target instead of pushing it out of reach
const TWIN_REACH := 150.0           # a repeat whose target already died jumps to an enemy this close
# 스킬 달인
const OVERLOAD_CD := -0.40
const OVERLOAD_DMG := 0.60
# 칼바람
const WAVE_EVERY := 3
const WAVE_MULT := 1.3
const WAVE_SIDE_MULT := 0.5         # the extra waves a wide 범위 adds
const WAVE_FAN := 0.26              # radians between the waves of a fan
const WAVE_AREA_2 := 1.25           # 범위 at which a second / third wave appears
const WAVE_AREA_3 := 1.55
const WAVE_RANGE := 520.0
const WAVE_SPEED := 720.0           # (slow enough to be seen as what it is)
const WAVE_RADIUS := 30.0           # × area
# 벼락
const BOLT_MULT := 2.6
const BOLT_STUN := 0.5              # Enemy.stun() gives bosses 30 % of it
const BOLT_PER_CAST := 3
const BOLT_GAP := 0.07
const FORK_COUNT := 3
const FORK_MAX := 6                 # + one fork per 특성 강화 card
const FORK_RANGE := 180.0
const FORK_MULT := 0.6
# 결정타
const FIN_HITS := 3
const FIN_MULT := 2.5
const FIN_STOP := 0.09
# 집중 공격
const FOCUS_CRIT := 0.15
const FOCUS_VULN := 0.35
const FOCUS_HOLD := 2.0             # seconds without a blow of the hero's before a crit may mark somebody else
# 달리며 베기
const FLASH_MULT := 2.2
const FLASH_RADIUS := 34.0          # × area
const FLASH_DELAY := 0.15
const FLASH_RUN := 120.0            # px of running that make one cut; the cut is that long behind him ...
const FLASH_CD := 1.5               # seconds between two cuts
const FLASH_AHEAD := 90.0            # ... and this long in front: whom he runs up to is cut as well
const FLASH_STOP := 0.05
# 마무리
const EXEC_AT := 0.25
const EXEC_BIG_AT := 0.50
const EXEC_BIG_VULN := 0.50
# 회전 칼날
const ORBIT_BLADES := 2
const ORBIT_MAX := 5                # + one blade per 특성 강화 card
const ORBIT_R := 80.0               # × area
const ORBIT_PERIOD := 1.0           # ÷ sqrt(aspd), at most 1.5× faster
const ORBIT_TOUCH := 26.0
const ORBIT_MULT := 0.4
const ORBIT_ICD := 0.5
# 다칠수록 세게
const STAND_PER_PCT := 0.8
const STAND_MAX := 50.0
const STAND_BEAT_BELOW := 0.4
# 터지는 치명타
const BURST_CRIT := 0.15
const BURST_SHARE := 0.6
const BURST_R := 70.0               # × area
const BURST_PER_FRAME := 3
# 몰아치기
const FRENZY_PER := 0.10
const FRENZY_MAX := 5
const FRENZY_TIME := 4.0
# 스킬 충전
const CHARGE_REFUND := 1.0
# 보호막
const BARRIER_WAIT := 7.0
const BARRIER_FRAC := 0.08
const BARRIER_R := 150.0            # × area
const BARRIER_MULT := 2.0
const BARRIER_STUN := 0.5
const BARRIER_ARMOR := 0.3
const BARRIER_KNOCK := 60.0
# 오뚝이
const UNDYING_HP := 0.30
const UNDYING_INVULN := 2.0
const UNDYING_R := 160.0            # × area
const UNDYING_MULT := 3.0
const UNDYING_KNOCK := 200.0
const UNDYING_SLOW := 0.4
# 반격
const RETAL_TAKEN := -0.20
const RETAL_R := 130.0              # × area
const RETAL_MULT := 3.0
const RETAL_STUN := 0.6
const RETAL_ICD := 1.5
const RETAL_KNOCK := 40.0

const LIST: Array[Dictionary] = [
	{"id": &"twin", "name": "두 번 치기", "group": "공", "glyph": "쌍", "build": "평타", "chip": "평타",
		"text": "평타 5번 중 3번은 두 번 친다",
		"detail": "맞힌 평타만 센다. 5번 중 어느 3번인지는 섞여 나온다. 그 평타에 맞은 적 모두가 0.12초 뒤 같은 피해를 한 번 더 받고, 치명타 여부도 같다. 첫 타에 쓰러진 적은 빠진다. 0.12초 사이에 쓰러진 적이 있으면 화면 폭의 1/4 안의 다른 적이 대신 맞는다."},
	{"id": &"overload", "name": "스킬 달인", "group": "공", "glyph": "달", "build": "스킬", "chip": "항상",
		"text": "스킬 쿨타임 -40%\n스킬 피해 +60%",
		"detail": "유산 스킬에도 똑같이 적용된다. 쿨타임을 줄이거나 돌려주는 다른 효과와 합쳐도, 스킬을 쓴 뒤 기본 쿨타임의 40%(최소 1.5초)는 지나야 다시 쓸 수 있다."},
	{"id": &"swordwave", "name": "칼바람", "group": "공", "glyph": "바", "build": "평타", "chip": "평타 3번째",
		"text": "평타 3번마다 칼바람이 날아간다\n범위가 넓으면 여러 갈래로 난다",
		"detail": "빗나간 평타도 센다. 칼바람은 거의 화면 폭만큼 날아가며 닿는 적을 모두 뚫고, 적마다 공격력 130% 피해를 준다. 공격 범위 ×1.25부터 2갈래, ×1.55부터 3갈래가 되고, 더해진 갈래는 공격력 50% 피해다."},
	{"id": &"thunder", "name": "벼락", "group": "공", "glyph": "뇌", "build": "스킬", "chip": "스킬 적중",
		"text": "스킬에 맞은 적에게 벼락이 친다\n주변 적 3명에게 튄다",
		"detail": "유산 스킬에도 친다. 벼락은 공격력 260% 피해와 0.5초 기절(보스 0.15초). 거기서 화면 폭의 3/10 안의 다른 적 3명에게 공격력 60% 피해로 튄다. 스킬 한 번에 벼락 3번, 적마다 1번까지. 특성 강화 카드 1장마다 튀는 수 +1(최대 6)."},
	{"id": &"finisher", "name": "결정타", "group": "공", "glyph": "필", "build": "치명", "chip": "평타 4번째",
		"text": "평타 4번째는 2.5배 치명타",
		"detail": "맞힌 평타만 센다. 3번 맞히면 다음에 맞는 평타가 결정타가 되고, 빗나가도 그대로 남아 있다. 그 평타에 맞은 적 모두에게 피해가 2.5배이고 반드시 치명타다. 치명타 피해는 그 위에 따로 곱해진다."},
	{"id": &"focus", "name": "집중 공격", "group": "공", "glyph": "집", "build": "치명", "chip": "치명타",
		"text": "치명타로 찍은 적 하나에게 피해 +35%\n치명타 확률 +15%",
		"detail": "평타, 스킬, 유산 스킬, 달리며 베기의 치명타만 적을 찍는다. 찍힌 적은 쓰러질 때까지 내가 주는 모든 피해를 35% 더 받는다. 2초 동안 그렇게 못 때리면 다음 치명타가 다른 적을 찍는다. 적이 받는 피해를 늘리는 효과(마무리, 그대로 멈춰라 등)는 모두 합쳐 최대 +50%다."},
	{"id": &"flash", "name": "달리며 베기", "group": "공", "glyph": "베", "build": "기동", "chip": "달리기",
		"text": "달리면 가는 길의 적을 벤다",
		"detail": "화면 폭의 1/5을 달리면 베기가 준비된다(멈춰도 거리는 남는다). 달리는 길에 적이 있으면 지나온 1/5과 앞쪽 1/7쯤의 적을 모두 베어 공격력 220% 피해를 준다. 1.5초에 한 번. 특성 강화 카드가 이 피해도 올린다."},
	{"id": &"execute", "name": "마무리", "group": "공", "glyph": "마", "build": "", "chip": "체력 25% 이하",
		"text": "체력 25% 이하의 적은 바로 쓰러진다\n정예·보스는 50% 이하에서 피해 +50%",
		"detail": "어떤 피해든 맞고 나서 체력이 25% 이하면 바로 쓰러진다. 정예와 보스는 바로 쓰러지지 않고, 체력 50% 이하에서 피해를 50% 더 받는다. 적이 받는 피해를 늘리는 효과(집중 공격, 그대로 멈춰라 등)는 모두 합쳐 최대 +50%다."},
	{"id": &"orbit", "name": "회전 칼날", "group": "공", "glyph": "칼", "build": "특성", "chip": "항상",
		"text": "칼날 2개가 주위를 돌며 벤다\n특성 강화 카드마다 칼날 +1",
		"detail": "화면 폭의 1/7쯤 떨어져 1초에 한 바퀴 돈다. 공격 속도가 빠르면 1.5배쯤까지 빨라진다. 닿은 적은 공격력 40% 피해를 받지만 밀리거나 멈칫하지 않는다. 칼날이 몇 개든 적마다 0.5초에 한 번이다. 칼날은 최대 5개."},
	{"id": &"laststand", "name": "다칠수록 세게", "group": "공", "glyph": "다", "build": "", "chip": "체력 감소",
		"text": "잃은 체력만큼 피해가 오른다\n최대 +50%",
		"detail": "잃은 체력 1%마다 주는 모든 피해 +0.8%. 체력 37% 이하에서 최대 +50%."},
	{"id": &"burst", "name": "터지는 치명타", "group": "공", "glyph": "터", "build": "치명", "chip": "치명타",
		"text": "치명타가 주변 적에게도 터진다\n치명타 확률 +15%",
		"detail": "맞은 적에게서 화면 폭의 1/9쯤 안에 있는 다른 적에게 그 치명타 피해의 60%를 준다. 평타, 스킬, 유산 스킬, 달리며 베기의 치명타만 터지고, 두 번 치기나 스킬 한 번 더의 두 번째 피해는 터지지 않는다. 한 번에 여럿이 치명타여도 3곳까지. 해적의 화약도 함께 터뜨린다."},
	{"id": &"frenzy", "name": "몰아치기", "group": "공", "glyph": "몰", "build": "평타", "chip": "처치",
		"text": "처치할 때마다 공격 속도 +10%\n5번까지 쌓이고 4초 간다",
		"detail": "내가 쓰러뜨린 적은 무엇으로든 센다. 4초 안에 또 쓰러뜨리면 다시 4초가 되고, 4초가 지나면 한꺼번에 사라진다. 보스는 체력 8%를 잃을 때마다 한 번으로 친다(한 번 맞을 때 3번까지). 공격 속도는 모두 합쳐 ×2.2까지다."},
	{"id": &"charge", "name": "스킬 충전", "group": "공", "glyph": "충", "build": "스킬", "chip": "평타 적중",
		"text": "평타가 맞으면 스킬 쿨타임 -1초",
		"detail": "유산 스킬의 쿨타임도 함께 줄어든다. 평타 한 번에 여럿을 맞혀도 1초이고, 두 번 치기의 두 번째는 세지 않는다. 스킬을 쓴 뒤 기본 쿨타임의 40%(최소 1.5초)는 지나야 다시 쓸 수 있다."},
	{"id": &"encore", "name": "스킬 한 번 더", "group": "공", "glyph": "번", "build": "스킬", "chip": "스킬 적중",
		"text": "그림자가 스킬을 한 번 더 쓴다\n두 번째는 피해 150%",
		"detail": "유산 스킬도 된다. 맞은 적은 0.7초 뒤 그 피해의 150%를 한 번 더 받고, 치명타 여부도 같다. 그 적이 이미 쓰러졌으면 화면 폭의 1/4 안의 다른 적이 대신 맞고, 아무도 없으면 사라진다. 두 번째에는 기절이 없고 거의 밀리지 않는다."},
	{"id": &"bounce", "name": "튕기는 평타", "group": "공", "glyph": "튕", "build": "평타", "chip": "평타",
		"text": "평타가 옆의 적 2명에게 튄다\n튄 피해는 50%",
		"detail": "한 번에 여럿을 맞혀도 처음 맞은 적 하나에게서만 튄다. 화면 폭의 2/5쯤 안에서 가장 가까운 적에게, 거기서 또 다른 적에게 이어서 튄다. 다른 적이 없으면 멈춘다. 튄 피해의 치명타 여부는 평타와 같다. 공격 범위가 넓으면 더 멀리 튄다."},
	{"id": &"bird", "name": "작은 새", "group": "공", "glyph": "새", "build": "특성", "chip": "항상",
		"text": "작은 새가 따라다니며 적을 쫀다",
		"detail": "화면 폭의 절반쯤 안에서 가장 가까운 적을 1초에 한 번 쪼아 공격력 100% 피해. 특성 강화 카드가 이 피해도 올린다."},
	{"id": &"roots", "name": "뿌리내리기", "group": "공", "glyph": "뿌", "build": "", "chip": "멈춤",
		"text": "멈춰 서 있으면 피해가 오른다\n2.5초면 +50%",
		"detail": "멈춰 선 0.5초마다 주는 모든 피해 +10%(최대 +50%). 한 걸음 넘게 움직이면 처음부터 다시 쌓인다. 평타로 나아가거나 맞아서 밀리는 것은 괜찮다."},
	{"id": &"bowling", "name": "볼링", "group": "공", "glyph": "볼", "build": "특성", "chip": "처치",
		"text": "쓰러뜨린 적이 공이 되어 굴러간다\n부딪힌 적은 다치고 밀려난다",
		"detail": "평타, 스킬, 유산 스킬, 달리며 베기로 쓰러뜨린 적만 구른다. 가까운 적 쪽으로 화면 폭의 7/10쯤 굴러가며, 부딪힌 적마다 공격력 200% 피해와 0.4초 기절(보스 0.12초). 여럿이 함께 쓰러지면 하나만 구른다. 두 번 치기나 스킬 한 번 더의 두 번째에 쓰러진 적은 구르지 않는다."},
	{"id": &"hammer", "name": "큰 망치", "group": "공", "glyph": "망", "build": "강적", "chip": "5초마다",
		"text": "5초마다 평타에 맞은 적을 큰 망치가 친다",
		"detail": "평타가 맞아야 내려친다(5초에 한 번). 맞은 적이 서 있던 자리에 0.24초 뒤 떨어져, 화면 폭의 1/7쯤 안의 모든 적에게 공격력 700% 피해와 0.6초 기절(보스 0.18초)을 준다."},
	{"id": &"headstart", "name": "시작이 반", "group": "공", "glyph": "반", "build": "", "chip": "라운드 시작",
		"text": "라운드 첫 10초 동안 피해 +60%",
		"detail": "10초는 라운드에서 첫 피해를 준 순간부터 센다. 그 첫 타격에도 붙는다. 특성이나 프리즘이 먼저 때려도 그때부터 센다. 주는 모든 피해에 붙고, 라운드마다 새로 시작한다."},
	{"id": &"fists", "name": "주먹세례", "group": "공", "glyph": "먹", "build": "특성", "chip": "적 3명",
		"text": "적 셋에 둘러싸이면 사방을 친다",
		"detail": "화면 폭의 1/5 안에 적이 3명 이상 있으면(적의 몸까지 잰다) 1초마다, 1/4 안의 모든 적에게 공격력 150% 피해를 주고 밀어낸다."},
	{"id": &"runup", "name": "도움닫기", "group": "공", "glyph": "도", "build": "기동", "chip": "달리기",
		"text": "달린 거리만큼 다음 평타가 세진다\n최대 2.5배",
		"detail": "화면 폭의 2/5를 달리면 +150%로 가득 차고, 덜 달리면 그만큼만 오른다. 멈춰 서도 남아 있다. 다음 평타가 맞을 때 쓰이고, 그 평타에 맞은 적 모두에게 붙는다. 그 뒤 처음부터 다시 쌓인다."},
	{"id": &"stars", "name": "별 다섯 개", "group": "공", "glyph": "별", "build": "치명", "chip": "치명타 5번",
		"text": "치명타 5번이면 스킬이 돌아온다\n치명타 확률 +15%",
		"detail": "평타, 스킬, 유산 스킬, 달리며 베기의 치명타만 센다. 두 번 치기나 스킬 한 번 더의 두 번째는 세지 않는다. 한 번에 여럿을 맞혀도 별 하나, 0.2초에 하나까지. 유산 스킬도 돌아온다. 단, 쓴 뒤 기본 쿨타임의 40%(최소 1.5초)가 지난 스킬만. 아직이면 별 5개가 기다린다."},
	{"id": &"bomb", "name": "폭탄 돌리기", "group": "공", "glyph": "폭", "build": "특성", "chip": "평타",
		"text": "평타에 맞은 적에게 폭탄이 붙는다\n그 적이 쓰러지면 옆으로 옮겨 간다",
		"detail": "폭탄은 3초 뒤 화면 폭의 1/5쯤 안에서 터져 공격력 400% 피해를 준다. 달고 있던 적이 먼저 쓰러지면 화면 폭의 절반 안의 적에게 옮겨 붙고, 옮길 때마다 공격력 200%만큼 세진다(4번까지). 옮겨 갈 적이 없으면 그 자리에서 바로 터진다. 한 번에 하나만 붙고, 터지고 3초 뒤부터 다시 붙는다. 해적의 화약도 함께 터뜨린다."},
	{"id": &"boomerang", "name": "부메랑", "group": "공", "glyph": "부", "build": "특성", "chip": "항상",
		"text": "부메랑이 던진 자리로 돌아온다\n그 자리에서 받으면 점점 세진다",
		"detail": "화면 폭의 2/3 안에 적이 있으면 던진다. 1.1초 동안 갔다 오고, 갈 때와 올 때 닿는 적마다 한 번씩 공격력 100% 피해를 준다. 돌아올 때 던진 자리에서 화면 폭의 1/7쯤 안에 있으면 받아서 바로 다시 던지고 피해 +15%(5번까지). 못 받으면 늘어난 피해가 사라지고 2.5초 뒤 다시 던진다."},
	{"id": &"dice", "name": "주사위", "group": "공", "glyph": "주", "build": "평타", "chip": "평타 5번째",
		"text": "평타 5번마다 주사위를 굴린다\n나온 수만큼 더 때린다",
		"detail": "맞힌 평타 5번째마다 굴린다. 나온 수만큼 더 때리고, 한 대마다 그 평타 피해의 60%다. 치명타 여부도 같다. 그 적이 먼저 쓰러지면 남은 만큼은 화면 폭의 1/3쯤 안의 다른 적이 맞는다. 6이 나오면 스킬과 유산 스킬도 준비된다. 단, 쓴 뒤 기본 쿨타임의 40%(최소 1.5초)는 지나야 다시 쓸 수 있다."},
	{"id": &"piggy", "name": "돼지 저금통", "group": "공", "glyph": "돼", "build": "스킬", "chip": "스킬 사용",
		"text": "준 피해의 25%를 돼지가 모은다\n스킬을 쓰면 깨져서 적에게 쏟아진다",
		"detail": "평타, 스킬, 유산 스킬, 달리며 베기로 준 피해만 모은다(두 번 치기 같은 되풀이는 빼고). 공격력 1000%만큼 모이면 가득 차서 더 모이지 않는다. 스킬이나 유산 스킬을 쓰면 화면 폭의 4/5 안의 가까운 적 5명에게 나눠 준다(적이 적으면 몰아준다). 가득 찼을 때 깨면 2배. 그 안에 적이 없으면 모은 것이 그냥 사라진다."},
	{"id": &"loop", "name": "동그라미 그리기", "group": "공", "glyph": "동", "build": "기동", "chip": "달리기",
		"text": "달린 자리에 밟으면 따가운 선이 남는다\n동그라미로 적을 가두면 확 조여진다",
		"detail": "선은 달리는 동안 5초, 서 있으면 11초쯤 남고 화면 폭의 1.7배까지만 이어진다. 밟은 적은 1초에 한 번 공격력 25% 피해. 앞서 그은 선에 화면 폭의 1/8까지 다가가 적을 가두면 조여지고, 안의 모든 적이 공격력 550% 피해를 받으며 가운데로 끌려간다(보스와 버티는 적은 안 끌려간다). 너무 작거나 납작하면 닫히지 않는다."},
	{"id": &"copycat", "name": "따라쟁이", "group": "공", "glyph": "따", "build": "평타", "chip": "평타",
		"text": "나를 따라 하는 녀석이 1초 뒤에서 달린다\n평타도 그대로 따라 친다",
		"detail": "내가 1초 전에 있던 자리에서 그때 맞힌 평타를 따라 친다. 맞은 적마다 그 평타 피해의 35%이고, 치명타 여부도 같다. 그 적이 쓰러졌거나 멀어졌으면 닿는 곳의 다른 적을 치고, 아무도 없으면 헛친다. 멀리서 맞힌 적에게는 종이 뭉치를 던진다. 스킬은 따라 해도 피해가 없다. 두 번 치기의 두 번째도 따라 하지 않는다."},
	{"id": &"giant", "name": "거인", "group": "공", "glyph": "거", "build": "스킬", "chip": "스킬 사용",
		"text": "스킬을 쓰면 4초 동안 두 배로 커진다\n밟힌 적은 아파하며 밀려난다",
		"detail": "유산 스킬을 써도 커진다. 4초 동안 공격 범위 +40%, 평타 피해 +25%. 다 커질 때 쿵 하고 화면 폭의 1/5 안에 공격력 150%, 걸음마다 발밑에 공격력 80% 피해를 주고 밀어낸다(같은 적은 0.45초에 한 번). 그동안 스킬을 또 쓰면 4초를 새로 센다. 라운드가 바뀌면 끝난다. 내가 맞는 자리는 커지지 않는다."},
	{"id": &"ducks", "name": "오리 가족", "group": "공", "glyph": "리", "build": "처치", "chip": "적 4명 처치",
		"text": "새끼 오리가 졸졸 따라오며 적을 쫀다\n적 4명이 쓰러지면 한 마리 더 태어난다",
		"detail": "처음에는 한 마리다. 적 4명이 쓰러질 때마다 한 마리가 더 깨어난다(최대 6마리). 보스도 쓰러져야 한 명으로 센다. 오리마다 1.2초에 한 번, 줄에서 화면 폭의 1/4 안에 있는 적에게 달려가 공격력 50% 피해를 준다. 내가 맞으면(보호막이 대신 맞아도) 맨 뒤 오리가 도망간다. 다 도망가도 새 라운드에는 한 마리가 돌아온다."},
	{"id": &"stones", "name": "징검다리", "group": "공", "glyph": "징", "build": "기동", "chip": "달리기",
		"text": "바닥에 돌 네 개가 솟는다\n모두 밟으면 적 머리 위로 떨어진다",
		"detail": "내 곁에 납작한 돌 네 개가 솟는다. 순서와 상관없이 네 개를 모두 밟으면 돌이 튀어올라 가까운 적들 머리 위로 하나씩 떨어진다. 돌마다 공격력 220% 피해와 0.5초 기절(보스 0.15초). 적이 적으면 몰아서 떨어진다. 5초 뒤 새 돌이 솟는다. 밟지 않고 멀어진 돌은 내가 달려가는 길 앞에 다시 솟는다."},
	{"id": &"top", "name": "팽이", "group": "공", "glyph": "팽", "build": "스킬", "chip": "스킬 사용",
		"text": "스킬을 쓰면 팽이가 돌며 들이받는다\n쫓아가 채찍질하면 점점 세진다",
		"detail": "유산 스킬로도 팽이를 친다. 7초 동안 돌아다니며 적과 벽에 튕기고, 부딪칠 때마다 공격력 60% 피해(같은 적은 0.45초에 한 번). 내가 팽이에 닿거나 스킬을 다시 쓰면 채찍질해서 다시 7초를 돌고 피해가 20%씩 늘어난다(최대 5번). 팽이는 한 번에 하나이고, 쓰러지면 다음 팽이는 처음 세기로 돈다."},
	{"id": &"piano", "name": "피아노", "group": "공", "glyph": "피", "build": "스킬", "chip": "스킬 3번째",
		"text": "스킬을 세 번 쓸 때마다\n적 머리 위로 피아노가 떨어진다",
		"detail": "유산 스킬도 센다. 처음에는 스킬 한 번에 바로 떨어진다. 적이 가장 많이 모인 곳에 그림자가 커지다가 1초쯤 뒤 떨어져 화면 폭의 1/4 안에 공격력 1500% 피해와 0.8초 기절(보스 0.24초)을 준다. 튀어나온 건반은 화면 폭의 3/5 안의 다른 적 6명까지 맞혀 공격력 300% 피해를 준다. 적이 없으면 나타날 때까지 기다린다."},
	{"id": &"rocket", "name": "불꽃놀이", "group": "공", "glyph": "꽃", "build": "처치", "chip": "적 6명 처치",
		"text": "적이 여섯 쓰러질 때마다\n로켓이 날아올라 적들 위에서 터진다",
		"detail": "정예와 보스는 체력 8%를 잃을 때마다 하나로 친다(한 번 맞을 때 셋까지, 불꽃놀이 피해는 빼고). 로켓은 화면 폭의 7/10 안에 적이 있으면 날아올라 적이 가장 많은 곳에서 터지고, 불꽃 다섯이 하나씩 떨어져 공격력 170% 피해를 준다(적이 적으면 몰아서). 적이 없으면 꽂힌 채 기다린다(최대 셋). 처음 하나는 바로 꽂힌다."},
	{"id": &"rope", "name": "한 줄로 묶기", "group": "공", "glyph": "줄", "build": "스킬", "chip": "스킬 사용",
		"text": "스킬을 쓰면 적 넷을 밧줄로 묶는다\n하나를 때리면 나머지도 아프다",
		"detail": "유산 스킬도 된다. 가장 가까운 적과 둘레 화면 폭의 2/5 안의 적을 3.5초 동안 묶는다. 서로 멀어지지 못하고, 하나가 평타나 스킬에 맞으면 나머지도 그 피해의 50%를 받는다. 하나가 쓰러지거나 시간이 되거나 스킬을 또 쓰면 끌려가 부딪혀 공격력 500% 피해와 0.6초 기절(보스는 0.18초. 보스와 버티는 적은 안 끌려간다)."},
	{"id": &"barrier", "name": "보호막", "group": "방", "glyph": "막", "build": "생존", "chip": "7초간 안 맞음",
		"text": "7초간 안 맞으면 보호막이 생긴다\n깨질 때 주변을 친다",
		"detail": "라운드가 시작될 때, 그리고 7초 동안 맞지 않으면 보호막이 최대 체력 8%까지 찬다. 다른 보호막이 이미 있으면 더해지지 않고 모자란 만큼만 찬다. 깨지면 화면 폭의 1/4 안의 적을 밀어내고 공격력 200% 피해와 0.5초 기절을 준다. 보스는 기절하지 않는다."},
	{"id": &"umbrella", "name": "우산", "group": "방", "glyph": "우", "build": "생존", "chip": "등 뒤 공격",
		"text": "안 보는 쪽에서 온 공격은 우산이 막는다\n날아온 것은 쏜 적에게 되돌아간다",
		"detail": "바라보는 쪽(앞 120도)을 뺀 옆과 뒤에서 온 공격을 모두 막는다. 튕긴 탄은 쏜 쪽으로 되돌아가 공격력 150% 피해를 준다. 직접 때린 적은 공격력 50% 피해를 입고 튕겨 나가고, 나는 0.6초 동안 맞지 않는다. 땅에서 터지는 공격도 같다. 다만 떨어진 포탄이나 마법이 바로 발밑에서 터지면 막지 못한다."},
	{"id": &"undying", "name": "오뚝이", "group": "방", "glyph": "오", "build": "생존", "chip": "쓰러질 때",
		"text": "쓰러질 피해를 한 번 버틴다\n보스를 넘으면 다시 준비된다",
		"detail": "쓰러질 피해를 막고 최대 체력 30%로 버틴다. 2초 동안 맞지 않고, 화면 폭의 1/4쯤 안의 적에게 공격력 300% 피해를 주며 밀어낸다. 한 번 쓰면 보스 라운드(3라운드마다)를 넘겨야 다시 준비된다. 제한 시간 2분이 다 되어 지는 것은 막지 못한다."},
	{"id": &"retaliate", "name": "반격", "group": "방", "glyph": "격", "build": "생존", "chip": "피격",
		"text": "받는 피해 -20%\n맞으면 주변을 되받아친다",
		"detail": "맞으면(보호막이 대신 맞아도) 화면 폭의 1/5쯤 안의 적을 밀어내고 공격력 300% 피해와 0.6초 기절을 준다. 보스는 기절하지 않는다. 1.5초에 한 번. 방패나 우산이 막은 공격에는 되받아치지 않는다."},
	{"id": &"feast", "name": "고기 한 점", "group": "방", "glyph": "고", "build": "생존", "chip": "스킬 처치",
		"text": "스킬로 쓰러뜨리면 고기가 나온다\n하나에 체력 3% 회복",
		"detail": "스킬이나 유산 스킬에 직접 맞아 쓰러진 적마다 고기 한 점이 날아와 최대 체력의 3%를 회복한다. 스킬 한 번에 4점까지. 보스는 스킬로 깎은 체력 8%마다 한 점. 한 라운드 한도는 없고, 흡혈의 한도와는 따로 센다."},
	{"id": &"drain", "name": "빨대", "group": "방", "glyph": "빨", "build": "생존", "chip": "적중",
		"text": "준 피해의 2%만큼 체력을 얻는다\n넘치면 보호막이 된다",
		"detail": "평타, 스킬, 유산 스킬, 달리며 베기로 준 피해만 센다. 체력이 가득하면 넘친 만큼 보호막이 된다(다른 보호막과 합쳐 최대 체력 10%까지). 회복과 보호막을 합쳐 1초에 최대 체력의 1%꼴로만 얻는다. 한 라운드 한도는 없고, 흡혈의 한도와는 따로 센다."},
	{"id": &"tab", "name": "외상", "group": "방", "glyph": "외", "build": "생존", "chip": "피격",
		"text": "받는 피해의 절반은 나중에 낸다\n적을 쓰러뜨리면 빚이 반으로 준다",
		"detail": "받는 피해의 50%를 5초에 걸쳐 나눠 받는다. 그 사이 또 맞으면 남은 몫과 합쳐 5초를 새로 센다. 적을 쓰러뜨릴 때마다 남은 몫이 절반이 된다(보스는 체력 8%를 잃을 때마다). 나눠 받는 피해는 보호막부터 깎고, 그 피해로는 쓰러지지 않는다. 방패가 막은 공격은 달아 두지 않는다."},
	{"id": &"guards", "name": "방패 세 개", "group": "방", "glyph": "패", "build": "생존", "chip": "피격",
		"text": "방패 하나가 공격 한 번을 막는다\n라운드마다 하나씩 다시 생긴다",
		"detail": "방패 3개를 바로 받는다. 맞을 때마다 하나가 부서지며 그 피해를 모두 막고, 0.6초 동안 맞지 않는다. 웅덩이처럼 약한 피해에도 하나가 부서진다. 라운드가 시작될 때마다 하나가 돌아온다(최대 3개)."},
	{"id": &"statues", "name": "그대로 멈춰라", "group": "방", "glyph": "춰", "build": "스킬", "chip": "스킬 사용",
		"text": "스킬을 쓰면 모든 적이 멈춘다\n멈춘 적에게 주는 피해 +30%",
		"detail": "유산 스킬로도 멈춘다. 모든 적이 1.5초 동안 멈추고 하려던 공격도 끊긴다(불붙은 심지는 계속 탄다). 몸집이 아주 큰 적은 그 절반쯤, 보스는 0.45초 이하만 멈춘다. 4초에 한 번. 피해 증가는 멈춘 동안만 붙고, 적이 받는 피해를 늘리는 효과는 모두 합쳐 최대 +50%다."},
	{"id": &"bonk", "name": "박치기", "group": "방", "glyph": "박", "build": "특성", "chip": "6초마다",
		"text": "6초마다 적들을 한데 끌어모은다\n서로 머리를 박고 기절한다",
		"detail": "평타가 맞아야 시작된다(6초에 한 번). 맞은 적에게로 화면 폭의 2/5 안의 적 5명까지 끌려와 머리를 박고, 모두 공격력 200% 피해와 1초 기절(보스 0.3초). 보스는 끌려오지 않지만 피해와 기절은 받는다. 곁에 적이 없으면 맞은 적 혼자 받는다."},
]


static func apply(id: StringName, p: Player) -> void:
	var key := StringName("prism_on_" + String(id))
	if p.vars.has(key):
		return                      # a prism is unique: never register its hooks twice
	p.vars[key] = true
	if not p.vars.has(&"prism_pulse"):
		p.vars[&"prism_pulse"] = {}
		p.vars[&"prism_count"] = {}
	match id:
		&"twin":
			_twin(p)
		&"overload":
			_overload(p)
		&"swordwave":
			_swordwave(p)
		&"thunder":
			_thunder(p)
		&"finisher":
			_finisher(p)
		&"focus":
			_focus(p)
		&"flash":
			_flash(p)
		&"execute":
			_execute(p)
		&"orbit":
			_orbit(p)
		&"laststand":
			_laststand(p)
		&"burst":
			_burst(p)
		&"frenzy":
			_frenzy(p)
		&"charge":
			_charge(p)
		&"barrier":
			_barrier(p)
		&"undying":
			_undying(p)
		&"retaliate":
			_retaliate(p)
		_:
			if not PrismsMore.apply(id, p) and not PrismsPlay.apply(id, p) and not PrismsToys.apply(id, p):
				p.vars.erase(key)
				push_warning("Prisms: unknown prism '%s'" % id)


## Prisms that were replaced: a run saved before the change deals the card that took their place.
const RENAMED := {&"rift": &"focus"}


static func current(id: StringName) -> StringName:
	return RENAMED.get(id, id)


static func glyph_of(id: StringName) -> String:
	for d in LIST:
		if d.id == id:
			return String(d.glyph)
	return "프"


# --- shared helpers ------------------------------------------------------------------------------------

## Mark a trigger: the HUD chip pulses whenever the timestamp changes; the count is for tests.
static func _pulse(p: Player, id: StringName) -> void:
	var at: Dictionary = p.vars.get(&"prism_pulse", {})
	at[id] = G.rt
	var n: Dictionary = p.vars.get(&"prism_count", {})
	n[id] = int(n.get(id, 0)) + 1


## Proc sounds share one 80 ms throttle; `force` is for the rare big ones (shatter, revive, first bolt).
static func _sfx(p: Player, id: StringName, volume: float = 0.8, pitch: float = 1.0, force: bool = false) -> void:
	var last: float = p.vars.get(&"prism_sfx_at", -1.0)
	if not force and G.rt - last < SFX_GAP:
		return
	p.vars[&"prism_sfx_at"] = G.rt
	Sfx.play(id, volume, pitch)


## Shockwave around the player on the NEXT tick, as proc damage. `stun` never applies to bosses.
static func _nova(p: Player, radius: float, mult: float, stun: float, knock: float, tag: StringName) -> void:
	var burst := func() -> void:
		if p.dead:
			return
		var w := p.world
		var c := p.position
		var r := radius * p.area()
		PrismLook.fx_nova(p, c, r, tag)
		var near := w.enemies_in_circle(c, r)
		if near.is_empty():
			return
		var h := Hit.make(&"proc", mult, &"proc").with_knock(knock).with_tag(tag).as_explosion()
		h.origin = c
		if stun <= 0.0:
			w.strike_list(near, h)
			return
		var soft: Array[Enemy] = []
		var hard: Array[Enemy] = []
		for e in near:
			if e.leads():
				hard.append(e)
			else:
				soft.append(e)
		if not hard.is_empty():
			w.strike_list(hard, h)
		if not soft.is_empty():
			var hs := h.clone()
			hs.stun = stun
			w.strike_list(soft, hs)
	p.world.defer(0.0, burst)


## An enemy captured by a deferred call: null when it has been freed, died or left play meanwhile.
static func _alive(enemy_id: int) -> Enemy:
	var e := instance_from_id(enemy_id) as Enemy
	if e == null or e.dead or not e.targetable:
		return null
	return e


# --- 두 번 치기: 3 of every 5 basic swings that hit land a second time ------------------------------------------

class TwinState:
	var left: int = 0            # draws left in the shuffle bag
	var wins: int = 0            # winning draws left in it
	var win_swing: int = -1
	var batch: Array = []        # the winning swing's hits that land on the same tick (Array of Hit)
	var batch_swing: int = -1
	var batch_at: float = -1.0


static func _twin(p: Player) -> void:
	var st := TwinState.new()
	var on_connect := func(h: Hit, _e: Enemy) -> void:
		# one draw per swing, on its first hit
		if st.left <= 0:
			st.left = TWIN_BAG
			st.wins = TWIN_WINS
		var win := int(G.rng.randi() % st.left) < st.wins
		st.left -= 1
		if win:
			st.wins -= 1
			st.win_swing = h.swing_id
	var on_basic := func(h: Hit, e: Enemy) -> void:
		if h.echo or h.swing_id != st.win_swing or e.dead:
			return
		if st.batch_swing != h.swing_id or st.batch_at != G.t:
			var list: Array = []
			st.batch = list
			st.batch_swing = h.swing_id
			st.batch_at = G.t
			p.world.defer(TWIN_DELAY, func() -> void: _twin_echo(p, list))
		st.batch.append(h)
	p.on(&"basic_connect", on_connect, &"prism")
	p.on(&"basic_hit", on_basic, &"prism")


static func _twin_same(a: Hit, b: Hit) -> bool:
	return (a.crit == b.crit and a.mult == b.mult and a.flat == b.flat and a.crit_dmg_add == b.crit_dmg_add
			and a.feel == b.feel and a.stun == b.stun and a.dir == b.dir and a.origin == b.origin and a.tag == b.tag)


## Every target of the winning swing takes the same hit again, as a basic ECHO with the same crit
## result. The repeat carries the first hit's base damage as a flat amount (mult 0), so "pre_hit"
## hooks that scale h.mult cannot apply twice; it fires basic_hit (낙인, 화약) and is never repeated.
static func _twin_echo(p: Player, list: Array) -> void:
	if p.dead:
		return
	var n := list.size()
	var used := PackedByteArray()
	used.resize(n)
	var shown := 0
	for i in n:
		if used[i] == 1:
			continue
		var src: Hit = list[i]
		var targets: Array[Enemy] = []
		for k in range(i, n):
			if used[k] == 1:
				continue
			var other: Hit = list[k]
			if k != i and not _twin_same(src, other):
				continue
			used[k] = 1
			var e: Enemy = null
			var at := p.position
			if is_instance_valid(other.target):
				e = other.target as Enemy
				at = (other.target as Node2D).position
			if e == null or e.dead or not e.targetable or e in targets:
				e = _nearest(p, at, targets, TWIN_REACH)     # its target is gone: the repeat is not wasted
			if e == null:
				continue
			targets.append(e)
			var d := other.dir if other.dir != Vector2.ZERO else (e.position - other.origin).normalized()
			PrismLook.fx_twin(p, e, d, shown)
			shown += 1
		if targets.is_empty():
			continue
		var t := src.clone()
		t.flat = p.atk() * src.mult + src.flat
		t.mult = 0.0
		t.echo = true
		t.can_crit = false
		t.force_crit = src.crit
		t.knock = TWIN_KNOCK
		t.launch = 0.0
		p.world.strike_list(targets, t)
	if shown > 0:
		_sfx(p, &"level_tick", 0.8, 1.6)
		_pulse(p, &"twin")


## The nearest live enemy within `reach` of `at` that is not in `taken` (null = nobody).
static func _nearest(p: Player, at: Vector2, taken: Array[Enemy], reach: float) -> Enemy:
	var best: Enemy = null
	var bd := reach * reach
	for o: Enemy in p.world.enemies:
		if o.dead or not o.targetable or o in taken:
			continue
		var dd := o.position.distance_squared_to(at)
		if dd < bd:
			bd = dd
			best = o
	return best


# --- 스킬 달인: skills come back 30 % sooner and hit 30 % harder ------------------------------------------------

class ReadyState:
	var skill_ready: bool = true
	var sub_ready: bool = true


static func _overload(p: Player) -> void:
	p.stats.add(&"prism_overload", &"cd_mul", OVERLOAD_CD, "card")
	p.stats.add(&"prism_overload", &"skill_dmg", OVERLOAD_DMG, "card")
	var st := ReadyState.new()
	var on_skill := func(kind: StringName) -> void:
		_overload_floor(p, p.cd_skill if kind == &"skill" else p.cd_sub)
		PrismLook.fx_overload_cast(p)
		_pulse(p, &"overload")
	var on_update := func(_dt: float) -> void:
		_watch_ready(p, st)
	p.on(&"skill", on_skill, &"prism")
	p.on(&"update", on_update, &"prism")


## The moment a skill comes back: a tick and a ring (스킬 달인, 스킬 충전).
static func _watch_ready(p: Player, st: ReadyState) -> void:
	var a := p.cd_skill.ready()
	var b := p.cd_sub.ready()
	var has_skill := p.job != null and p.job.skill_label != ""
	if (a and not st.skill_ready and has_skill) or (b and not st.sub_ready and not p.sub_skill.is_empty()):
		_sfx(p, &"ui_ready", 0.5, 1.2)
		PrismLook.fx_ready(p)
	st.skill_ready = a
	st.sub_ready = b


## "The floor applies": the cut never takes a cooldown under max(40 % of its base, 1.5 s) — and never
## makes it longer than it would be without this prism. Only touches a cooldown that was just started.
static func _overload_floor(p: Player, cd: Cooldown) -> void:
	var cut := p.stats.get_stat(&"cd_mul") / (1.0 + p.stats.get_stat(&"haste"))
	if cut <= 0.0 or absf(cd.ready_at - (G.t + cd.total)) > 0.001:
		return
	var base := cd.total / cut
	var want := minf(maxf(base * 0.4, 1.5), cd.total / (1.0 + OVERLOAD_CD))
	if cd.total < want:
		cd.total = want
		cd.ready_at = G.t + want
		cd.min_ready_at = G.t + want


# --- 칼바람: every 3rd basic swing also throws a piercing wave -------------------------------------------------

class SwingCount:
	var n: int = 0


static func _swordwave(p: Player) -> void:
	var st := SwingCount.new()
	var g := glyph_of(&"swordwave")
	p.set_buff(&"prism_swordwave", g, HOLD, 0)
	var on_swing := func(_swing_id: int, _tag: StringName) -> void:
		st.n += 1
		if st.n < WAVE_EVERY:
			p.set_buff(&"prism_swordwave", g, HOLD, st.n)
			return
		st.n = 0
		p.set_buff(&"prism_swordwave", g, HOLD, 0)
		# at the auto-target, or straight along the aim
		var dir := p.aim
		if is_instance_valid(p.aim_target) and not p.aim_target.dead:
			var v := p.aim_target.position - p.position
			if v.length() > 4.0:
				dir = v.normalized()
		p.world.defer(0.0, func() -> void: _wave_fan(p, dir))
	p.on(&"basic_swing", on_swing, &"prism")


## One wave, or a fan of two / three once 범위 is wide enough (the extra ones are weaker).
static func _wave_fan(p: Player, dir: Vector2) -> void:
	if p.dead:
		return
	var area := p.area()
	var n := 1 + (1 if area >= WAVE_AREA_2 else 0) + (1 if area >= WAVE_AREA_3 else 0)
	match n:
		1:
			_wave_fire(p, dir, WAVE_MULT)
		2:
			_wave_fire(p, dir.rotated(-WAVE_FAN * 0.5), WAVE_MULT)
			_wave_fire(p, dir.rotated(WAVE_FAN * 0.5), WAVE_SIDE_MULT)
		_:
			_wave_fire(p, dir, WAVE_MULT)
			_wave_fire(p, dir.rotated(-WAVE_FAN), WAVE_SIDE_MULT)
			_wave_fire(p, dir.rotated(WAVE_FAN), WAVE_SIDE_MULT)
	Sfx.play(&"slash", 0.7, 1.2)
	_pulse(p, &"swordwave")


static func _wave_fire(p: Player, dir: Vector2, mult: float) -> void:
	var h := Hit.make(&"proc", mult, &"proc").with_knock(20.0, 26.0).with_tag(&"prism_swordwave")      # (it lifts them a little)
	h.melee = false
	var on_cut := func(target: Actor, _at: Vector2) -> void:
		_sfx(p, &"hit_blade", 0.6, 1.25)
		PrismLook.fx_wave_hit(p, target, dir)
	var pr := p.world.shoot({
		"team": 0, "pos": p.position + dir * 24.0, "vel": dir * WAVE_SPEED, "radius": WAVE_RADIUS * p.area(), "hit": h,
		"range": WAVE_RANGE, "pierce": -1, "height": 44.0, "on_hit": on_cut,
	})
	PrismLook.fx_wave_launch(p, pr)


# --- 벼락: skill hits call lightning down --------------------------------------------------------------------

static func _thunder(p: Player) -> void:
	var casts := Perks.Casts.new()               # per cast: enemy instance id -> true
	var on_hit := func(h: Hit, e: Enemy) -> void:
		# a target the skill itself killed still calls its bolt: it lands where the body fell and forks
		if h.echo or (h.src != &"skill" and h.src != &"sub"):
			return
		var seen := casts.of(h, p)
		var key := e.get_instance_id()
		if seen.size() >= BOLT_PER_CAST or seen.has(key):
			return
		seen[key] = true
		var first := seen.size() == 1
		var at := e.position
		p.world.defer(BOLT_GAP * (seen.size() - 1), func() -> void: _bolt(p, key, at, first))
	p.on(&"hit", on_hit, &"prism")


## One bolt: ATK × BOLT_MULT and a 0.5 s stun on the struck enemy, then it forks to the 3 nearest enemies
## within 180 px for ATK × FORK_MULT each (one more fork per 특성 강화 card, at most 6). If the target died meanwhile the bolt
## still lands where it stood and forks.
static func _bolt(p: Player, enemy_id: int, at: Vector2, first: bool) -> void:
	if p.dead:
		return
	var w := p.world
	var main := _alive(enemy_id)
	if main != null:
		at = main.position
	_sfx(p, &"thunder", 0.9 if first else 0.6, 1.0 if first else 1.2, first)
	if first:
		G.haptic(2)
	PrismLook.fx_bolt(p, at, first)
	_pulse(p, &"thunder")
	if main != null:
		var h := Hit.make(&"proc", BOLT_MULT, &"proc").with_knock(0.0).with_stun(BOLT_STUN).with_tag(&"prism_thunder")
		h.melee = false
		h.origin = at
		w.hit_one(main, h)
	var near := w.enemies_in_circle(at, FORK_RANGE)
	for k in mini(FORK_MAX, FORK_COUNT + Growth.card_count(p, &"proc_dmg")):
		var best: Enemy = null
		var bd := INF
		for o in near:
			if o == main or o.dead or not o.targetable:
				continue
			var dd := o.position.distance_squared_to(at)
			if dd < bd:
				bd = dd
				best = o
		if best == null:
			break
		near.erase(best)
		PrismLook.fx_fork(p, at, best)
		var hc := Hit.make(&"proc", FORK_MULT, &"proc").with_knock(0.0).with_tag(&"prism_thunder_fork")
		hc.melee = false
		hc.origin = at
		w.hit_one(best, hc)


# --- 결정타: three basics that hit arm the fourth -------------------------------------------------------------

class FinState:
	var hits: int = 0
	var armed: bool = false
	var arm_swing: int = -1      # the swing whose hit armed it (its other targets are not the finisher)
	var fin_swing: int = -1      # the swing being delivered as the finisher


static func _finisher(p: Player) -> void:
	var st := FinState.new()
	var g := glyph_of(&"finisher")
	p.set_buff(&"prism_finisher", g, HOLD, 0)
	var on_pre := func(h: Hit, e: Enemy) -> void:
		if h.src != &"basic" or h.swing_id <= 0:
			return
		if h.echo:
			# a repeat of a finisher hit (두 번 치기, 잔영) crits too; the doubling is in what it repeats, never added twice
			if h.swing_id == st.fin_swing:
				h.force_crit = true
			return
		if st.armed and h.swing_id != st.arm_swing:
			# the armed swing connects: every hit of this swing id is the finisher
			st.armed = false
			st.hits = 0
			st.fin_swing = h.swing_id
			p.set_buff(&"prism_finisher", g, HOLD, 0)
			p.world.add_hitstop(FIN_STOP)
			G.haptic(3)
			PrismLook.fx_finisher_hit(p, e, h)
			_pulse(p, &"finisher")
		if h.swing_id == st.fin_swing:
			h.force_crit = true
			h.mult *= FIN_MULT
			h.flat *= FIN_MULT
	var on_connect := func(h: Hit, _e: Enemy) -> void:
		# counts swings that hit; the finisher itself is not counted
		if st.armed or h.swing_id == st.fin_swing:
			return
		st.hits += 1
		if st.hits >= FIN_HITS:
			st.hits = FIN_HITS
			st.armed = true
			st.arm_swing = h.swing_id
			_sfx(p, &"ui_ready", 0.5, 1.4)
			PrismLook.fx_finisher_armed(p)
		p.set_buff(&"prism_finisher", g, HOLD, st.hits)
	var on_draw := func(ci: CanvasItem, j: Rig.Joints) -> void:
		if st.armed:
			PrismLook.draw_finisher_glint(ci, j, p.job_accent())
	p.on(&"pre_hit", on_pre, &"prism")
	p.on(&"basic_connect", on_connect, &"prism")
	p.on(&"draw_front", on_draw, &"prism")


# --- 집중 공격: a crit picks one enemy, and that one takes more until it falls ----------------------------------

class FocusState:
	var id: int = 0                  # the marked enemy (instance id; 0 = nobody)
	var hit_at: float = -99.0        # world time it was last struck by the hero himself
	var mark: FocusMark = null


## The pointer over the marked enemy's head: one node for the whole prism (PrismLook.draw_focus).
class FocusMark extends Node2D:
	var dead: bool = false
	var p: Player
	var st: FocusState
	var since: float = 0.0

	func tick(_dt: float) -> void:
		var e := Prisms._alive(st.id)
		visible = e != null and is_instance_valid(p) and not p.dead
		if visible:
			position = e.position
		queue_redraw()

	func _draw() -> void:
		var e := Prisms._alive(st.id)
		if e != null:
			PrismLook.draw_focus(self, e, G.t - since, G.t - st.hit_at, p.job_accent())


static func _focus(p: Player) -> void:
	p.stats.add(&"prism_focus", &"crit", FOCUS_CRIT, "card")
	var st := FocusState.new()
	var on_pre := func(h: Hit, e: Enemy) -> void:
		# whatever the hero deals to the marked one (the shared "받는 피해 증가" bucket, cap +50 %)
		if e.get_instance_id() == st.id:
			e.add_vuln(&"prism_focus", FOCUS_VULN, 0.5)
			if h.is_direct():
				st.hit_at = G.t
	var on_crit := func(h: Hit, e: Enemy) -> void:
		if e.dead or not h.is_direct() or e.get_instance_id() == st.id:
			return
		# it stays where it is while it is being hit: an area skill never makes it jump about
		if _alive(st.id) != null and G.t - st.hit_at < FOCUS_HOLD:
			return
		st.id = e.get_instance_id()
		st.hit_at = G.t
		# the world frees its extras between stages: make the pointer again when it is gone
		if not is_instance_valid(st.mark) or st.mark.dead:
			st.mark = FocusMark.new()
			st.mark.p = p
			st.mark.st = st
			st.mark.z_index = 1
			p.world.add_extra(st.mark)
		st.mark.since = G.t
		st.mark.tick(0.0)
		_sfx(p, &"mark_pop", 0.5, 1.5)
		_pulse(p, &"focus")
	p.on(&"pre_hit", on_pre, &"prism")
	p.on(&"crit", on_crit, &"prism")


# --- 달리며 베기: the path the hero RAN is cut ---------------------------------------------------------------------
# There is no dash in the game: this is about running. Every FLASH_RUN px he runs (stops in between do not
# matter) make a cut ready; it strikes along the line he is running as soon as somebody stands on it, at most
# once every FLASH_CD seconds.

## Is anybody on that line? (what World.strike_capsule would hit, without making a list every tick)
static func _on_line(w: World, a: Vector2, b: Vector2, r: float) -> bool:
	for e: Enemy in w.enemies:
		if not e.dead and e.targetable and Mx.seg_dist(e.position, a, b) <= r + e.radius:
			return true
	return false


static func _flash(p: Player) -> void:
	var st := {"px": 0.0, "ready_at": 0.0}
	var on_update := func(dt: float) -> void:
		if p.dead:
			return
		var top := p.stats.get_stat(&"move")
		var v := p.vel.length()
		if v < top * 0.3:
			return                                    # standing, or only shuffling
		st.px = minf(FLASH_RUN, float(st.px) + v * dt)
		if G.t < float(st.ready_at) or float(st.px) < FLASH_RUN:
			return
		var dir := p.vel / v
		var from := p.position - dir * FLASH_RUN
		var to := p.position + dir * FLASH_AHEAD
		if not _on_line(p.world, from, to, FLASH_RADIUS * p.area()):
			return
		st.px = 0.0
		st.ready_at = G.t + FLASH_CD
		PrismLook.fx_flash_hang(from, to)                      # the cut hangs in the air first ...
		var land := func() -> void:                   # ... and lands 0.15 s later
			if p.dead:
				return
			# a prism's damage: 특성 강화 raises it although it is a direct hit (hit class &"dash")
			var h := Hit.make(&"dash", FLASH_MULT * p.stats.get_stat(&"proc_dmg"), &"blade").with_dir(dir).with_tag(&"prism_flash")
			var n := p.world.strike_capsule(from, to, FLASH_RADIUS * p.area(), h)
			Sfx.play(&"slash", 0.8, 1.2)
			PrismLook.fx_flash_cut(p, from, to, n > 0)
			if n <= 0:
				return
			p.world.add_hitstop(FLASH_STOP)
			_pulse(p, &"flash")
		p.world.defer(FLASH_DELAY, land)
	p.on(&"update", on_update, &"prism")


# --- 마무리: the last quarter of an enemy's health does not exist ---------------------------------------------------

static func _execute(p: Player) -> void:
	Enemy.STACK_STYLE[&"prism_execute"] = {"shape": "dot", "col": p.job_accent()}
	var on_pre := func(_h: Hit, e: Enemy) -> void:
		# bosses, elites and the leader of a boss round at 50 % HP or less take +50 % (the shared "받는 피해 증가" bucket, cap +50 %)
		if not e.big() or e.hp > e.max_hp * EXEC_BIG_AT:
			return
		e.add_vuln(&"prism_execute", EXEC_BIG_VULN, 2.0)
		if e.stack_n(&"prism_execute") == 0:
			_sfx(p, &"sheathe", 0.7, 0.9)
			PrismLook.fx_execute_mark(p, e)
			_pulse(p, &"execute")
		e.add_stack(&"prism_execute", 1, 1, 4.0)
	var on_hit := func(h: Hit, e: Enemy) -> void:
		if e.dead or e.big() or e.hp > e.max_hp * EXEC_AT:
			return
		# the kill is credited to this hit: the world counts it and fires the kill hooks right after
		e.die(h)
		h.killed = true
		_sfx(p, &"sheathe", 0.8, 1.1)
		PrismLook.fx_execute(p, e)
		_pulse(p, &"execute")
	p.on(&"pre_hit", on_pre, &"prism")
	p.on(&"hit", on_hit, &"prism")


# --- 회전 칼날: blades circle the hero ------------------------------------------------------------------------

class OrbitSpin:
	var ang: float = 0.0             # the shared angle of the ring of blades
	var mods_n: int = -1
	var want: int = 2


## One orbiting blade. Its node sits on the blade's GROUND point, so the y-sort puts it behind or in
## front of the hero and the enemies correctly. Ticked by the world as an extra (after the enemies).
class OrbitBlade extends Node2D:
	var dead: bool = false
	var p: Player
	var spin: OrbitSpin
	var phase: float = 0.0
	var index: int = 0
	var cds: Dictionary              # enemy instance id -> world time of its next allowed hit (shared by all)
	var ang: float = 0.0
	var orbit_r: float = 80.0

	func tick(_dt: float) -> void:
		if not is_instance_valid(p):
			dead = true
			return
		orbit_r = Prisms.ORBIT_R * p.area()
		ang = spin.ang + phase
		position = p.position + Vector2(cos(ang), sin(ang)) * orbit_r
		visible = not (p.dead or p.cloaked)
		if not p.dead:
			Prisms._orbit_touch(self)
		queue_redraw()

	func _draw() -> void:
		if is_instance_valid(p):
			PrismLook.draw_blade(self, p.job_accent())


## Two blades, one more for every 특성 강화 card (at most ORBIT_MAX); they spin faster with 공격 속도.
static func _orbit(p: Player) -> void:
	var blades: Array = []
	var cds: Dictionary = {}
	var spin := OrbitSpin.new()
	var on_update := func(dt: float) -> void:
		var fast := clampf(sqrt(p.stats.get_stat(&"aspd")), 1.0, 1.5)
		spin.ang = fmod(spin.ang + dt * TAU / ORBIT_PERIOD * fast, TAU)
		if spin.mods_n != p.stats.mods.size():
			spin.mods_n = p.stats.mods.size()
			spin.want = clampi(ORBIT_BLADES + Growth.card_count(p, &"proc_dmg"), ORBIT_BLADES, ORBIT_MAX)
		var want := spin.want
		while blades.size() > want:
			var gone: Variant = blades.pop_back()
			if is_instance_valid(gone):
				(gone as OrbitBlade).dead = true
		while blades.size() < want:
			blades.append(null)
		# the world frees extras on clear_all(): bring the blades back whenever they are gone
		for i in want:
			var cur: Variant = blades[i]
			if is_instance_valid(cur) and not (cur as OrbitBlade).dead:
				(cur as OrbitBlade).phase = TAU * float(i) / float(want)
				continue
			var b := OrbitBlade.new()
			b.p = p
			b.spin = spin
			b.cds = cds
			b.phase = TAU * float(i) / float(want)
			b.index = i
			b.z_index = 0
			p.world.add_extra(b)
			b.tick(0.0)
			blades[i] = b
	p.on(&"update", on_update, &"prism")


## Everything inside the blade's touch radius is cut, each enemy at most once per ORBIT_ICD.
static func _orbit_touch(b: OrbitBlade) -> void:
	var p := b.p
	var list := p.world.enemies
	var i := 0
	while i < list.size():
		var e := list[i]
		i += 1
		if e.dead or not e.targetable:
			continue
		var reach := ORBIT_TOUCH + e.radius
		if e.position.distance_squared_to(b.position) > reach * reach:
			continue
		var key := e.get_instance_id()
		if G.t < float(b.cds.get(key, 0.0)):
			continue
		b.cds[key] = G.t + ORBIT_ICD
		var dir := Vector2(-sin(b.ang), cos(b.ang))        # the way the blade travels
		var h := Hit.make(&"summon", ORBIT_MULT, &"proc").with_knock(0.0).with_dir(dir).with_tag(&"prism_orbit")
		h.melee = false
		h.no_flinch = true            # the blades are damage, not a stun lock
		p.world.hit_one(e, h)
		_sfx(p, &"hit_blade", 0.3, 1.7)
		PrismLook.fx_orbit_hit(p, e, dir)
		_pulse(p, &"orbit")
	if b.cds.size() > 40:
		for key2: int in b.cds.keys():
			if G.t >= float(b.cds[key2]):
				b.cds.erase(key2)


# --- 다칠수록 세게: missing health is damage ------------------------------------------------------------------------

class StandState:
	var pct: int = -1
	var beat: float = 0.0


static func _laststand(p: Player) -> void:
	var st := StandState.new()
	var g := glyph_of(&"laststand")
	var on_update := func(dt: float) -> void:
		var frac := clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0)
		# +0.8 % per 1 % missing HP: +50 % at 37.5 % HP or less
		var pct := int(round(minf(STAND_MAX, (1.0 - frac) * 100.0 * STAND_PER_PCT)))
		if pct != st.pct:
			st.pct = pct
			p.stats.add(&"prism_laststand", &"dmg_mul", pct * 0.01, "buff")     # same id: replaces the old value
			p.set_buff(&"prism_laststand", g, HOLD, pct)
		if frac < STAND_BEAT_BELOW and not p.dead:
			st.beat -= dt
			if st.beat <= 0.0:
				st.beat = lerpf(0.55, 0.95, frac / STAND_BEAT_BELOW)
				Sfx.play(&"heartbeat", 0.8)
				PrismLook.fx_laststand_beat(frac, STAND_BEAT_BELOW)
				_pulse(p, &"laststand")
		else:
			st.beat = 0.0
	var on_draw := func(ci: CanvasItem, _j: Rig.Joints) -> void:
		if not p.dead:
			PrismLook.draw_laststand(ci, st.pct / STAND_MAX, p.job_accent())
	p.on(&"update", on_update, &"prism")
	p.on(&"draw_back", on_draw, &"prism")
	on_update.call(0.0)


# --- 터지는 치명타: a crit bursts over everything around its target --------------------------------------------------

class FrameCount:
	var frame: int = -1
	var n: int = 0


static func _burst(p: Player) -> void:
	# its own crit chance, so the prism is worth taking before any 치명타 card
	p.stats.add(&"prism_burst", &"crit", BURST_CRIT, "card")
	var st := FrameCount.new()
	var on_crit := func(h: Hit, e: Enemy) -> void:
		# direct crits only: a burst never bursts again, and repeats (두 번 치기, 잔영) do not add more
		if h.echo or not h.is_direct():
			return
		if st.frame != G.frame:
			st.frame = G.frame
			st.n = 0
		if st.n >= BURST_PER_FRAME:
			return
		st.n += 1
		var at := e.position
		var key := e.get_instance_id()
		# the share is of what was dealt; the burst goes through the damage multiplier again, and an elite
		# caught in it through 보스 사냥 again, so take both out
		var amount := h.amount * BURST_SHARE / maxf(p.stats.get_stat(&"dmg_mul"), 0.01)
		if e.big():
			amount /= maxf(p.stats.get_stat(&"big_dmg"), 0.01)
		p.world.defer(0.0, func() -> void: _burst_fire(p, key, at, amount))
	p.on(&"crit", on_crit, &"prism")


static func _burst_fire(p: Player, enemy_id: int, at: Vector2, amount: float) -> void:
	if p.dead:
		return
	var r := BURST_R * p.area()
	var main := instance_from_id(enemy_id) as Enemy
	var list: Array[Enemy] = []
	for o in p.world.enemies_in_circle(at, r):
		if o != main:
			list.append(o)
	PrismLook.fx_burst(at, r)
	if list.is_empty():
		return
	var h := Hit.make(&"proc", 0.0, &"proc").with_knock(18.0).with_tag(&"prism_burst").as_explosion()
	h.flat = amount
	h.origin = at
	h.can_crit = false
	p.world.strike_list(list, h)
	_sfx(p, &"mark_pop", 0.5, 1.3)
	_pulse(p, &"burst")


# --- 몰아치기: every takedown speeds the hero up -----------------------------------------------------------------

class StackState:
	var n: int = 0
	var until: float = -1.0


static func _frenzy(p: Player) -> void:
	Growth.attach(p)                 # &"takedown" comes from there: kills, and bosses by HP steps
	var st := StackState.new()
	var g := glyph_of(&"frenzy")
	var on_take := func(_e: Enemy) -> void:
		var had := st.n if G.t < st.until else 0
		st.n = mini(FRENZY_MAX, had + 1)
		st.until = G.t + FRENZY_TIME
		p.stats.add(&"prism_frenzy", &"aspd", FRENZY_PER * st.n, "buff", st.until)      # same id: replaces the old value
		p.set_buff(&"prism_frenzy", g, FRENZY_TIME, st.n)
		if st.n > had:
			_sfx(p, &"level_tick", 0.5, 1.0 + 0.12 * st.n)
			_pulse(p, &"frenzy")
	var on_draw := func(ci: CanvasItem, _j: Rig.Joints) -> void:
		if G.t < st.until and not p.dead:
			PrismLook.draw_frenzy(ci, st.n, (st.until - G.t) / FRENZY_TIME, p.job_accent())
	p.on(&"takedown", on_take, &"prism")
	p.on(&"draw_back", on_draw, &"prism")


# --- 스킬 충전: basic hits wind the skills back up ----------------------------------------------------------------

static func _charge(p: Player) -> void:
	var st := ReadyState.new()
	var beat: Array[int] = [0]       # which way the little hand points next
	var on_connect := func(_h: Hit, _e: Enemy) -> void:
		# once per swing that hits
		var has_sub := not p.sub_skill.is_empty()
		if p.cd_skill.ready() and (not has_sub or p.cd_sub.ready()):
			return
		p.cd_skill.refund(CHARGE_REFUND)
		if has_sub:
			p.cd_sub.refund(CHARGE_REFUND)
		beat[0] += 1
		PrismLook.fx_charge_tick(p, beat[0])
		_pulse(p, &"charge")
	var on_update := func(_dt: float) -> void:
		_watch_ready(p, st)
	p.on(&"basic_connect", on_connect, &"prism")
	p.on(&"update", on_update, &"prism")


# --- 보호막: a shield that returns after 7 quiet seconds and bursts when it breaks ---------------------------

class BarrierState:
	var last_hurt: float = -99.0
	var mine: bool = false           # the shield now on the player was raised by this prism
	var up_at: float = -9.0


## Quiet seconds the 결정 방벽 has counted so far (FightSave: a broken shield must not come back because the
## run was left and resumed).
static func barrier_calm(p: Player) -> float:
	var st: Variant = p.vars.get(&"barrier_state")
	return clampf(G.t - (st as BarrierState).last_hurt, 0.0, BARRIER_WAIT) if st is BarrierState else 0.0


## What this prism's shield is worth while it stands (0 = he has none up): 시작 보호막 goes on top of it.
static func barrier_up(p: Player) -> float:
	var st: Variant = p.vars.get(&"barrier_state")
	return p.max_hp * BARRIER_FRAC if st is BarrierState and (st as BarrierState).mine else 0.0


static func set_barrier_calm(p: Player, calm: float) -> void:
	var st: Variant = p.vars.get(&"barrier_state")
	if not (st is BarrierState):
		return
	(st as BarrierState).last_hurt = G.t - calm
	if p.shield <= 0.0:
		(st as BarrierState).mine = false
		p.set_buff(&"prism_barrier", glyph_of(&"barrier"), maxf(BARRIER_WAIT - calm, 0.0), 0)


static func _barrier(p: Player) -> void:
	var st := BarrierState.new()
	p.vars[&"barrier_state"] = st
	var g := glyph_of(&"barrier")
	var raise_it := func() -> void:
		if p.dead:
			return
		var had := p.shield
		p.add_shield(p.max_hp * BARRIER_FRAC)
		st.mine = true
		p.set_buff(&"prism_barrier", g, HOLD, 1)
		if p.shield > had + 0.5:
			st.up_at = G.t
			_sfx(p, &"shield_up", 0.8, 1.0, true)
			PrismLook.fx_barrier_up(p)
			_pulse(p, &"barrier")
	var on_stage := func(_stage: int) -> void:
		raise_it.call()
	var on_update := func(_dt: float) -> void:
		if G.t - st.last_hurt >= BARRIER_WAIT and p.shield < p.max_hp * BARRIER_FRAC - 0.5:
			raise_it.call()
	var on_hurt := func(_h: Hit) -> void:
		st.last_hurt = G.t
		if p.shield <= 0.0:
			p.set_buff(&"prism_barrier", g, BARRIER_WAIT, 0)      # recharge timer
	var on_break := func(_h: Hit) -> void:
		if not st.mine:
			return
		st.mine = false
		p.set_buff(&"prism_barrier", g, maxf(BARRIER_WAIT - (G.t - st.last_hurt), 0.0), 0)
		p.armor_until = maxf(p.armor_until, G.t + BARRIER_ARMOR)  # super armor, the breaking hit included
		G.haptic(2)
		_sfx(p, &"shield_break", 0.9, 1.0, true)
		PrismLook.fx_barrier_break(p)
		_pulse(p, &"barrier")
		_nova(p, BARRIER_R, BARRIER_MULT, BARRIER_STUN, BARRIER_KNOCK, &"prism_barrier")
	var on_draw := func(ci: CanvasItem, _fig: Rig.Joints) -> void:       # behind him: his hands and his weapon stay in sight
		if st.mine and p.shield > 0.0 and not p.cloaked and not p.dead:
			PrismLook.draw_barrier(ci, p.shield / maxf(p.max_hp * BARRIER_FRAC, 1.0), G.t - st.up_at, p.job_accent(), p.draw_face())
	p.on(&"stage_start", on_stage, &"prism")
	p.on(&"update", on_update, &"prism")
	p.on(&"hurt", on_hurt, &"prism")
	p.on(&"shield_break", on_break, &"prism")
	p.on(&"draw_back", on_draw, &"prism")


# --- 오뚝이: death is refused once; beating a boss readies it again -------------------------------------------------------------------

class OnceState:
	var armed: bool = true


static func _undying(p: Player) -> void:
	var st := OnceState.new()
	p.vars[&"undying_once"] = st         # the Director stores whether it is spent (a resumed run must not get it back)
	var g := glyph_of(&"undying")
	p.set_buff(&"prism_undying", g, HOLD, 1)
	var on_stage := func(stage: int) -> void:
		# ready again on the stage after every boss
		if stage <= 1 or not Cfg.is_boss_stage(stage - 1):
			return
		st.armed = true
		p.set_buff(&"prism_undying", g, HOLD, 1)
	var on_fatal := func(_h: Hit) -> bool:
		if not st.armed:
			return false
		st.armed = false
		p.hp = p.max_hp * UNDYING_HP
		p.set_invuln(UNDYING_INVULN)
		p.set_buff(&"prism_undying", g, HOLD, 0)
		p.world.add_slowmo(0.25, UNDYING_SLOW)
		G.haptic(3)
		_sfx(p, &"revive", 1.0, 1.0, true)
		PrismLook.fx_undying(p)
		_pulse(p, &"undying")
		_nova(p, UNDYING_R, UNDYING_MULT, 0.0, UNDYING_KNOCK, &"prism_undying")
		return true
	p.on(&"stage_start", on_stage, &"prism")
	p.on(&"fatal", on_fatal, &"prism")


# --- 반격: every hit taken is answered ------------------------------------------------------------------------

class IcdState:
	var ready_at: float = -99.0


static func _retaliate(p: Player) -> void:
	p.stats.add(&"prism_retaliate", &"taken_mul", RETAL_TAKEN, "card")
	var st := IcdState.new()
	var g := glyph_of(&"retaliate")
	var on_hurt := func(_h: Hit) -> void:
		if G.t < st.ready_at:
			return
		st.ready_at = G.t + RETAL_ICD
		p.set_buff(&"prism_retaliate", g, RETAL_ICD, 1)
		G.haptic(2)
		_sfx(p, &"flurry_end", 0.7, 1.25, true)
		PrismLook.fx_retaliate(p, RETAL_R * p.area())
		_pulse(p, &"retaliate")
		_nova(p, RETAL_R, RETAL_MULT, RETAL_STUN, RETAL_KNOCK, &"prism_retaliate")
	p.on(&"hurt", on_hurt, &"prism")
