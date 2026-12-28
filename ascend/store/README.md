# 스토어 등록에 쓰는 것

이 폴더는 앱에 들어가지 않는다(`.gdignore`).

| 파일 | 어디에 쓰나 | 만드는 법 |
|---|---|---|
| `../assets/icon/store_512.png` | 앱 아이콘 512×512 | `tools/run.sh 60 --gfx -- --noui --nosave --fixed --tool=icon_art` |
| `feature_1024x500.png` | 대표 그림 1024×500 | `tools/run.sh 60 --gfx -- --noui --nosave --fixed --tool=store_art` |
| `shots/*.png` | 휴대폰 스크린샷 1080×1920 | 게임 화면을 그대로 찍은 것. `RES=1080x1920 tools/run.sh … --shots=DIR` |
| `listing_ko.md` | 앱 이름, 짧은 설명, 자세한 설명 (초안) | |
| `privacy_ko.md` | 개인정보처리방침 (초안) | 공개된 웹 주소에 올린다 |

## 올릴 파일

`tools/build_aab.sh . ../dist/ascend.aab` 이 스토어용 AAB를 만든다. 업로드 키가 있어야 하고, 키는 저장소에 넣지 않는다.
올릴 때마다 `export_presets.cfg`의 `version/code`를 1씩 올린다.

## 첫 업로드 전에 정할 것 (나중에 못 바꾸거나 바꾸기 어렵다)

- 패키지 이름 `com.ascend.proto`. 한 번 올리면 바꿀 수 없다.
- 게임 이름. ASCEND는 같은 이름의 앱이 여럿 있다. 상표를 확인한다.
- 스킨을 처음부터 공짜로 풀지. `src/core/skins.gd`의 `FREE = true`면 24벌을 모두 공짜로 가진다.

## Play Console에서 소유자가 직접 할 것

- 개인 계정이 2023년 11월 13일 뒤에 만들어졌으면 비공개 테스트: 테스터 12명 이상이 14일 연속 참여해야 정식 출시를 신청할 수 있다.
- 데이터 보안: 수집·공유 없음. 광고: 없음. 앱 액세스: 모두 열려 있음.
- 콘텐츠 등급 설문: 만화풍 폭력. 피, 도박, 대화 기능, 결제 없음.
- 타깃 연령: 13세 이상만 고른다. 13세 미만을 넣으면 가족 정책을 따라야 한다.
- 개인정보처리방침 주소: `privacy_ko.md`의 빈칸을 채워 웹에 올린 주소.
- 게임제작업 등록이 필요한지 관할 구청에 묻는다.
