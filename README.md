# ASCEND (작업명)

한 손으로 하는 **세로형 증강 액션 게임**입니다. 이 저장소에는 이 게임만 둡니다.

기본 공격은 가까운 적에게 자동으로 나가고, 플레이어는 화면을 눌러 움직이면서 스킬만 직접 씁니다.
2스테이지마다 직업과 증강을 골라 점점 강해집니다. 현재 프로토타입 단계입니다.

- 엔진: Godot 4.7 (GDScript, Compatibility 렌더러)
- 화면: 세로 720 × 1280
- 직업 18개: 사슬꾼, 닌자, 해적, 마법사(각성 때 불·얼음·번개), 궁수, 기사, 집행자, 메딕, 해커, 드라이버, 야구선수, 요리사, 권투선수, 소방관, 낚시꾼, 목수, 마술사, 조련사
- 증강: 일반 73종, 프리즘 46종, 직업마다 전용 증강 8종, 부직업으로 물려받는 능력 3종
- 랜드 8개(지금은 1, 2를 할 수 있습니다), 랜드마다 스테이지 50개. 스테이지마다 진형이 정해져 있고 제한 시간은 2분
- 적 37종. 랜드마다 나오는 적이 다릅니다
- 꾸미기 74종: 얼굴, 신발, 몸, 잔상. 겉모습만 바뀌고 능력치는 없습니다
- 전투 중에 나가도 이어하기 (저장 칸 3개)
- 코인과 보석, 퀘스트, 시즌, 상점, 계정과 클라우드 저장, 랭킹

## 랜드

| 랜드 | 이름 | 적 |
|---|---|---|
| 1 | 골목 패거리 | 동네 사람들과 골목에 사는 것들 |
| 2 | 동물 대탈출 | 우리에서 나온 동물들 |
| 3 ~ 8 | 준비 중 | |

- 한 랜드에서 **서로 다른 직업 3개**가 스테이지 30에 가면 다음 랜드가 열립니다.
- 스테이지 50을 깨면 그 랜드는 **완료**입니다. 완료한 랜드는 스테이지 13부터 시작할 수 있습니다: 직업과 증강을 이어서 고르고, 각성한 다음 바로 싸웁니다.
- 5의 배수 스테이지에는 두목이 나옵니다.
- 규칙과 난이도 곡선은 `ascend/src/game/land.gd` 한 곳에 있습니다. 새 랜드는 `ascend/src/stages/land3.gd`를 쓰고 그 표의 행을 채우면 생깁니다.

## 증강이 나오는 스테이지

| 스테이지 | 고르는 것 |
|---|---|
| 1 | 직업 |
| 3 | 부직업 능력 |
| 7, 15, 23, 31, 39, 47 | 직업 전용 증강 |
| 13 | 각성 |
| 그 밖의 홀수 스테이지 | 일반 증강. 가끔 무작위로 프리즘 (늦어도 11스테이지에는 첫 프리즘, 연속으로는 안 나옴) |

한 번에 5장이 나오고, 새로고침은 한 판에 한 번입니다. 규칙은 `ascend/src/core/cfg.gd`와 `ascend/src/augments/deck.gd`에 있습니다.

## 스테이지와 적

- 스테이지마다 적의 진형이 정해져 있습니다(`ascend/src/stages/land1.gd`, `land2.gd`. 진형을 적는 말과 지켜야 할 규칙은 `formations.gd`).
- 적의 이름과 체력은 `ascend/src/enemies/db.gd` 한 곳에 있습니다. 처음 나오는 스테이지는 진형 표에서 저절로 정해집니다.
- 2분 안에 다 잡지 못하면 판이 끝납니다(`Director.ROUND_LIMIT`). 피하기만 해서는 이길 수 없게 하려는 규칙입니다.
- 적의 공격은 바닥의 빨간 그림으로 먼저 알리고, 걸어서 빠져나갈 길이 없는 공격은 시작하지 않습니다(`ascend/src/game/escape.gd`).

## 화면을 읽히게 하는 규칙

- 전장에서 **검은 사람은 주인공뿐**입니다. 적과 적이 만드는 것은 한 톤 옅은 먹(`Pal.ENEMY`)으로 그립니다(눈만 검정).
- 주인공은 모든 몸과 효과 위에 그립니다. 그보다 위에 오는 것은 적이 쏘거나 던진 것과 피해 숫자뿐입니다. 흰 테두리와 발밑의 직업 색 고리를 늘 답니다(`player.gd`의 `stand_paint`). 피해 숫자는 주인공을 비켜 갑니다.
- 빨강은 적의 공격에만 씁니다. 빨간 범위 안에는 다른 그림을 넣지 않습니다.
- 되풀이되는 것(기본 공격, 숫자, 흔들림)은 조용하게, 직접 누른 스킬은 크게 보여 줍니다(`feel.gd`).

## 모으는 것과 쓰는 곳

| 이름 | 내용 | 규칙이 있는 곳 (`ascend/src/`) |
|---|---|---|
| 코인, 보석 | 판, 퀘스트, 시즌에서 받습니다 | `meta/acct.gd` |
| 직업 | 일반은 처음부터, 희귀와 영웅은 직업마다 정해진 퀘스트를 끝내거나 사서, 프리즘은 상점에서 사서 엽니다 | `meta/chars.gd` |
| 꾸미기 | 직업은 모자와 무기만 정하고 나머지는 꾸밉니다. **능력치는 어디에도 없습니다.** 처음부터 주는 것, 상점, 퀘스트, 시즌에서 얻는 것으로 나뉩니다 | `core/skins.gd` |
| 퀘스트 | 오늘의 퀘스트와 이번 주 퀘스트 | `meta/quests.gd` |
| 시즌 | 4주마다 바뀌고 30단계입니다. 누구나 받는 보상과 시즌 패스의 보상이 따로 있습니다 | `meta/season.gd` |
| 상점 | 오늘의 할인, 직업, 보석. 확률로 뽑는 상품은 없습니다 | `meta/shop.gd`, `meta/iap.gd` |
| 계정 | 처음 연결되면 저절로 생기고, ID를 만들면 휴대폰을 바꿔도 이어집니다. 서버가 없어도 게임은 모두 됩니다 | `meta/net.gd`, `meta/cloud.gd`, `../server` |
| 랭킹 | 랜드마다 전체와 이번 주. 닉네임을 정한 사람만 올라갑니다 | `../server/src/rank.ts` |

**광고와 결제는 아직 켜지 않았습니다.** 스토어용 앱에는 보석 탭, 시즌 패스, 광고 버튼이 보이지 않습니다. 켜기 전에 할 일은 `ascend/store/README.md`에 있습니다.
에디터와 `TESTSHOP=1`로 만든 APK에서는 돈이 나가지 않는 대역 화면으로 시험할 수 있습니다.

## 폴더

| 위치 | 내용 |
|---|---|
| `ascend/project.godot` | Godot 프로젝트 파일 (에디터에서 이 파일을 엽니다) |
| `ascend/src/game`, `src/core` | 전투, 조작, 타격 연출, 그리기 |
| `ascend/src/jobs`, `src/augments` | 직업과 증강 |
| `ascend/src/enemies`, `src/stages` | 적과 스테이지별 진형 |
| `ascend/src/ui` | 화면과 버튼 |
| `ascend/src/meta` | 계정에 남는 것: 재화, 퀘스트, 시즌, 상점, 광고, 서버와 주고받기 |
| `ascend/server` | 계정, 클라우드 저장, 랭킹 서버 (Cloudflare Worker). 앱에는 들어가지 않습니다 |
| `ascend/src/test` | 자동 플레이 봇, 스크린샷 등 개발용 도구 |
| `ascend/assets` | 글꼴(읽는 글자는 Pretendard, SIL OFL 1.1. 큰 제목의 손글씨는 `tools/gen_sign.py`가 그린다), 효과음, 붓으로 그린 그림(`fx`: 전투 효과, 적의 공격 범위, 스킬 버튼, 증강 카드) |
| `ascend/tools` | 빌드, 실행, 점검 스크립트. `gen_fx.py`가 `tools/fx`의 그림 코드로 `assets/fx`를 만듭니다 |
| `ascend/store` | 스토어 등록 그림과 글 초안, 출시 전에 소유자가 할 일 목록(`README.md`). 앱에는 들어가지 않습니다 |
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

# 상점, 광고, 부활까지 시험해 볼 APK (돈이 나가지 않음. 스토어에 올리지 않습니다)
TESTSHOP=1 ascend/tools/build_android.sh ascend dist/ascend_test.apk

# 구글 플레이에 올리는 AAB (업로드 키와 Gradle 빌드용 템플릿이 필요: 스크립트 첫머리 참고)
ascend/tools/build_aab.sh ascend dist/ascend.aab
```

```bash
# 자동 플레이로 한 판 보기: 사슬꾼으로 8스테이지까지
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
# 난이도 재기: 봇이 처음부터 끝까지 하는 판을 여러 번 돌려 몇 스테이지까지 갔는지 봅니다
ascend/tools/soak.py ascend /tmp/soak --jobs chain,archer --skills 0.35,0.7 --seeds 1,2,3 "--extra=--land=1 --nosave"
```

```bash
# 화면 캡처 (그리기 오류는 --gfx로 돌릴 때만 나타납니다)
RES=720x1600 ascend/tools/run.sh 60 --gfx -- --play --bot --autopick=0.5 --job=knight --stage=8 --fixed --nosave --shots=/tmp/shots --shot-at=2,3 --quit-after=3.3
```

카드 하나만 시험할 때는 `--grant=prism:bird,stat:leech:1,trait:knight:quick`처럼 시작할 때 쥐여 줍니다.
