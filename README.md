# ASCEND (작업명)

한 손으로 하는 **세로형 증강 액션 게임**입니다. 이 저장소에는 이 게임만 둡니다.

기본 공격은 가까운 적에게 자동으로 나가고, 플레이어는 화면을 눌러 움직이면서 스킬만 직접 씁니다.
2라운드마다 직업과 증강을 골라 점점 강해집니다. 현재 프로토타입 단계입니다.

- 엔진: Godot 4.7 (GDScript, Compatibility 렌더러)
- 화면: 세로 720 × 1280
- 직업 18개: 사슬꾼, 닌자, 해적, 마법사(각성 때 불·얼음·번개), 궁수, 기사, 집행자, 메딕, 해커, 드라이버, 야구선수, 요리사, 권투선수, 소방관, 낚시꾼, 목수, 마술사, 조련사
- 증강: 일반 73종, 프리즘 46종, 직업마다 전용 증강 8종, 부직업으로 물려받는 능력 3종
- 적 37종, 진형이 정해진 라운드 30개(31라운드부터는 19~30라운드의 진형이 더 세게 되풀이). 한 라운드의 제한 시간은 2분
- 스킨 24종: 얼굴, 신발, 몸 색, 잔상. 입은 스킨은 모든 직업에 적용되는 계정 스펙이 됩니다
- 난이도: 기본, 하드, 챌린지. 전투 중에 나가도 이어하기

## 증강이 나오는 라운드

| 라운드 | 고르는 것 |
|---|---|
| 1 | 직업 |
| 3 | 부직업 능력 |
| 7, 15, 23 | 직업 전용 증강 |
| 13 | 각성 |
| 그 밖의 홀수 라운드 | 일반 증강. 가끔 무작위로 프리즘 (늦어도 11라운드에는 첫 프리즘, 연속으로는 안 나옴) |

한 번에 5장이 나오고, 새로고침은 한 판에 한 번입니다. 규칙은 `ascend/src/core/cfg.gd`와 `ascend/src/augments/deck.gd`에 있습니다.

## 라운드와 적

- 라운드마다 적의 진형이 정해져 있습니다(`ascend/src/stages/formations.gd`). 3의 배수 라운드에는 두목급이 나옵니다.
- 새 적은 1~24라운드에 한두 종씩 처음 나옵니다. 이름, 체력, 처음 나오는 라운드는 `ascend/src/enemies/db.gd` 한 곳에 있습니다.
- 2분 안에 다 잡지 못하면 판이 끝납니다(`Director.ROUND_LIMIT`). 피하기만 해서는 이길 수 없게 하려는 규칙입니다.
- 적의 공격은 바닥의 빨간 그림으로 먼저 알리고, 걸어서 빠져나갈 길이 없는 공격은 시작하지 않습니다(`ascend/src/game/escape.gd`).

## 스킨과 계정 스펙

첫 화면의 **꾸미기**에서 입힙니다. 직업은 모자와 무기만 정하고, 나머지는 스킨으로 꾸밉니다.

**입은 스킨만** 능력치를 줍니다(부위마다 하나씩, 최대 4개). 주는 양은 등급이 정하고, 같은 등급이면 얼굴이든 신발이든 똑같습니다. 이 합계(계정 스펙)는 판을 시작하는 순간부터 어떤 직업이든 똑같이 적용됩니다.

| 등급 | 공격 속도 | 치명타 확률 | 치명타 피해 | 이동 속도 |
|---|---|---|---|---|
| 일반 | +1% | +1% | +2% | +1% |
| 희귀 | +2% | +2% | +4% | +2% |
| 영웅 | +3% | +3% | +6% | +3% |
| 프리즘 | +4% | +4% | +8% | +4% |

체력을 회복시키는 스킨은 없습니다. 목록과 수치는 `ascend/src/core/skins.gd` 한 곳에 있습니다.

아직 상점과 결제가 없어서 지금은 모든 스킨을 무료로 받습니다(`Skins.FREE`). 결제를 붙일 자리는 `Skins.take()`입니다.

## 폴더

| 위치 | 내용 |
|---|---|
| `ascend/project.godot` | Godot 프로젝트 파일 (에디터에서 이 파일을 엽니다) |
| `ascend/src/game`, `src/core` | 전투, 조작, 타격 연출, 그리기 |
| `ascend/src/jobs`, `src/augments` | 직업과 증강 |
| `ascend/src/enemies`, `src/stages` | 적과 스테이지별 진형 |
| `ascend/src/ui` | 화면과 버튼 |
| `ascend/src/test` | 자동 플레이 봇, 스크린샷 등 개발용 도구 |
| `ascend/assets` | 글꼴(Pretendard, SIL OFL), 효과음, 붓으로 그린 그림(`fx`: 전투 효과, 적의 공격 범위, 스킬 버튼, 증강 카드) |
| `ascend/tools` | 빌드, 실행, 점검 스크립트. `gen_fx.py`가 `tools/fx`의 그림 코드로 `assets/fx`를 만듭니다 |
| `ascend/shelf/bosses` | 보관: 보스 3종(두억시니, 야차, 무당)의 동작 코드. 예전 그림체라 아직 게임에 넣지 않았습니다 |

## 실행과 빌드

Godot 4.7이 필요합니다. `godot`이 PATH에 없으면 `GODOT=/경로/godot`을 앞에 붙입니다.

```bash
# 최초 1회: 리소스 가져오기
godot --headless --path ascend --import
```

```bash
# 게임 실행
godot --path ascend
```

```bash
# 안드로이드 APK (Android SDK, JDK, Godot 내보내기 템플릿 필요)
ascend/tools/build_android.sh ascend dist/ascend.apk
```

```bash
# 자동 플레이로 한 판 보기: 사슬꾼으로 8라운드까지
godot --headless --path ascend -- --bot --autopick=0.5 --job=chain --nosave --fast=8 --fixed --stop-stage=8
```

APK는 서명 키가 같아야 이미 설치한 앱 위에 덮어 설치됩니다. 키 파일은 저장소에 두지 않습니다.
빌드하는 컴퓨터의 `~/.local/share/godot/keystores/debug.keystore`에 놓으면 그 키로 서명합니다. 없으면 새 키가 만들어지고,
그 APK는 예전 앱을 지운 뒤에만 설치됩니다.

## 점검

```bash
# 규칙 전체 검사: 카드에 적힌 숫자와 실제 효과, 콤보, 겹침, 카드 뽑기
ascend/tools/check_all.sh
```

```bash
# 난이도 재기: 봇이 처음부터 끝까지 하는 판을 여러 번 돌려 몇 라운드까지 갔는지 봅니다
ascend/tools/soak.py ascend /tmp/soak --jobs chain,archer --skills 0.35,0.7 --seeds 1,2,3 "--extra=--mode=0 --nosave"
```

```bash
# 화면 캡처 (그리기 오류는 --gfx로 돌릴 때만 나타납니다)
RES=720x1600 ascend/tools/run.sh 60 --gfx -- --play --bot --autopick=0.5 --job=knight --stage=8 --fixed --nosave --shots=/tmp/shots --shot-at=2,3 --quit-after=3.3
```

카드 하나만 시험할 때는 `--grant=prism:bird,stat:leech:1,trait:knight:quick`처럼 시작할 때 쥐여 줍니다.
