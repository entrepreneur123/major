# ASCEND (작업명)

한 손으로 하는 **세로형 증강 액션 게임**입니다. 이 저장소에는 이 게임만 둡니다.

기본 공격은 가까운 적에게 자동으로 나가고, 플레이어는 화면을 눌러 움직이면서 스킬만 직접 씁니다.
스테이지를 넘길 때마다 직업과 증강을 골라 점점 강해집니다. 현재 프로토타입 단계입니다.

- 엔진: Godot 4.7 (GDScript, Compatibility 렌더러)
- 화면: 세로 720 × 1280
- 직업: 사슬, 닌자, 해적

## 폴더

| 위치 | 내용 |
|---|---|
| `ascend/project.godot` | Godot 프로젝트 파일 (에디터에서 이 파일을 엽니다) |
| `ascend/src/game`, `src/core` | 전투, 조작, 타격 연출, 그리기 |
| `ascend/src/jobs`, `src/augments` | 직업과 증강 |
| `ascend/src/enemies`, `src/stages` | 적과 스테이지별 진형 |
| `ascend/src/ui` | 화면과 버튼 |
| `ascend/src/test` | 자동 플레이 봇, 스크린샷 등 개발용 도구 |
| `ascend/assets` | 글꼴(Pretendard, SIL OFL)과 효과음 |
| `ascend/tools` | 빌드 스크립트 |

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
# 자동 플레이로 점검: 사슬 직업으로 8스테이지까지
godot --headless --path ascend -- --bot --job=chain --fast=8 --fixed --stop-stage=8
```
