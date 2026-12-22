# MAISON NOTE 아이덴티티 v3

오너 피드백: "우리만의 글자가 아니라 깔끔하긴한데 너무 기본글꼴이고 고급진 느낌이 안난다."
v1·v2(Jost 텍스트, 기하학 초안)를 버리고, OFL 폰트의 글자를 **외곽선으로 바꾼 뒤 직접 고친** 워드마크·국문 락업·MN 모노그램을 3안으로 만들었다.
비교 보드: `docs/mockups/identity_v3.png` (390px 폰 상단바, 런처 아이콘 48dp·192px, 시작 화면 락업, 안드로이드 12+ 스플래시. 모두 실제 크기, 2배 해상도 캡처).

**추천: A 디도네.** 제품 파일(`web/img/mark/`, 안드로이드 런처 아이콘)은 A로 만들었다.

## 3안

| 안 | 라틴 | 한글 | 한 줄 |
|---|---|---|---|
| **A 디도네 (추천)** | Bodoni Moda, 광학 크기 18, 굵기 440 | 함렛(Hahmlet) 250 | 굵은 세로획과 가는 헤어라인. 정원에 가까운 O 두 개와 TE 합자 |
| B 글리픽 | Marcellus | Noto Serif KR 450 | 획 끝이 퍼지는 새김 글자. 대비를 올려 가는 쪽만 얇게 |
| C 톨 디도네 | Noto Serif Display, 폭 70, 굵기 420 | 함렛 250, 가로 86% | 좁고 높은 매거진 레터링. M의 꼭짓점을 들어 올림 |

## 왜 A인가

- 오너가 말한 "고급진 느낌"은 백화점 명품관과 패션 하우스 간판의 말투다. 그 말투가 디도네(굵은 세로획과 머리카락 같은 가로획의 대비)이고, 세 안 중 대비가 가장 크다. 상단바 크기(높이 17px)에서도 "명품" 신호가 가장 먼저 읽힌다.
- "기본 글꼴" 느낌을 없애는 장치가 상단바 크기에서도 보인다. 좁은 글자 사이의 정원 O 두 개가 줄의 리듬을 만들고, 이 리듬은 보도니 원래 글꼴에 없다. TE 합자는 가까이 볼 때 드러나는 두 번째 단서다.
- 헤어라인이 살아남는다. 가장 가는 획이 캡하이트의 3.1%라서, 상단바 17px(3배 화면)에서 약 1.6 기기 픽셀이다. 3배 렌더로 확인했다.
- 모노그램(M과 N이 가는 세로획 하나를 같이 씀)은 48dp에서도 MN으로 읽히고, 192px에서는 헤어라인이 또렷하다. 겹쳐 엮는 모노그램(CC, LV, GG, FF 같은)이 아니라 획 하나를 나눠 쓰는 구조다.
- B를 고르지 않은 이유: 가장 덜 흔해 보이지만 글리픽 대문자는 트라잔 계열(영화 포스터, 스파, 호텔)을 떠올리게 한다. 대비를 올려도 디도네보다 가볍다. 모노그램은 작은 크기에서 뭉친다.
- C를 고르지 않은 이유: 같은 폭에서 글자가 가장 크다는 장점이 있지만, 좁은 디도네는 패션 매거진 마스트헤드에 가깝다. 명품관 간판처럼 읽히지 않는다. 들어 올린 M은 상단바 크기에서 거의 보이지 않는다.

## 파일

```
design/identity/v3/
  build.py          외곽선 생성 스크립트 (3안 모두). --install A 로 web/img/mark/ 에 복사
  board.cjs         비교 보드 렌더 (Playwright, deviceScaleFactor 2) → docs/mockups/identity_v3.png
  fetch_fonts.py    폰트 내려받기 (google/fonts 고정 커밋, SHA-256 확인). 폰트 파일은 저장소 밖에 둔다
  fonts.json        사용 폰트, 고정 커밋, 파일 해시
  requirements.txt  fonttools, skia-pathops, brotli
  licenses/         OFL-BodoniModa.txt, OFL-Hahmlet.txt, OFL-Marcellus.txt, OFL-NotoSerifKR.txt, OFL-NotoSerifDisplay.txt
  out/A|B|C/        wordmark.svg, lockup.svg, monogram.svg, icon_foreground.svg (108dp 캔버스)
  out/options.json  크기와 가장 가는/굵은 획 측정값
  out/install.json  설치된 안과 아이콘 원본 경로 (tools/make_icons.cjs 가 읽음)
web/img/mark/        wordmark.svg, lockup.svg, monogram.svg  (A 안)
tools/make_icons.cjs 모노그램에서 런처 아이콘 생성 (벡터 드로어블 3개 + 레거시 PNG 10개)
```

SVG 규칙: 여백 없는 viewBox, width/height 속성 없음, `<path fill="#111111">` 하나만 쓴다. 접근성 이름으로 `role="img" aria-label="MAISON NOTE"`(모노그램은 "MN")를 단다.

## 다시 만드는 법

```
python3 -m venv /tmp/mn-venv && /tmp/mn-venv/bin/pip install -r design/identity/v3/requirements.txt
python3 design/identity/v3/fetch_fonts.py /tmp/mn-fonts          # 저장소 밖 폴더
/tmp/mn-venv/bin/python design/identity/v3/build.py --fonts /tmp/mn-fonts --install A
node tools/make_icons.cjs                                          # install.json 의 아이콘으로
node design/identity/v3/board.cjs                                  # 보드 PNG
```

이 순서를 고정 커밋 폰트로 다시 돌려 봤다. `out/`의 SVG가 바이트 단위로 같게 나왔다.

## 폰트와 라이선스

모두 SIL Open Font License 1.1이다. 받은 곳은 github.com/google/fonts의 `ofl/<family>/`이고, 커밋은 `ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9`에 고정했다. 파일별 SHA-256은 `fonts.json`에 있다.

| 폰트 | 저작권 (OFL.txt 첫 줄) | 쓰인 곳 |
|---|---|---|
| Bodoni Moda | Copyright 2020 The Bodoni Moda Project Authors (github.com/indestructible-type/Bodoni) | A 라틴 |
| Hahmlet | Copyright 2020 The Hahmlet Project Authors (github.com/hyper-type/hahmlet) | A·C 한글 |
| Marcellus | Copyright (c) 2012, Brian J. Bonislawsky DBA Astigmatic, Reserved Font Name "Marcellus" | B 라틴 |
| Noto Serif KR | Copyright 2012 Google Inc. | B 한글 |
| Noto Serif Display | Copyright 2012 Google Inc. | C 라틴 |

- OFL 전문에 "The requirement for fonts to remain under this license does not apply to any document created using the fonts or their derivatives"라는 조항이 있다. 그래서 외곽선으로 만든 로고 그림은 OFL로 배포하지 않아도 된다. 폰트 파일 자체는 저장소에 넣지 않았다.
- Reserved Font Name은 고친 폰트를 같은 이름으로 배포하는 것만 막는다. 로고 그림과는 관계없다. 라이선스 전문 사본은 `licenses/`에 있다.

## 공통 방법

1. 가변 폰트에서 원하는 축 값으로 인스턴스를 만들고(fontTools `instantiateVariableFont`), 글자를 외곽선으로 꺼낸다. 라틴은 캡하이트를 1000, 한글은 "노"의 잉크 높이를 1000으로 맞췄다.
2. 외곽선 편집은 skia-pathops의 불리언 연산(합집합·차집합)으로 한다.
   - **embolden(w)**: 외곽을 사방으로 w/2씩 키운다. 헤어라인 보강에 쓴다.
   - **thin(w)**: 외곽을 사방으로 w/2씩 깎는다.
   - **hsmear(d)**: 납작한 타원 펜으로 외곽을 가로로만 d만큼 끈다. 세로획은 d만큼 굵어지고 가로획은 거의 그대로라서, 넓은 펜을 눕혀 쓴 듯한 세로 강세가 생긴다.
   - **contrast(w)**: thin(w) 다음에 hsmear(w)를 한다. 세로획 굵기는 그대로 두고 가로획과 곡선의 가는 쪽만 w만큼 얇아진다.
3. 자간은 폰트의 기본 자간·커닝을 쓰지 않고 다시 잡았다.
   - 글자쌍마다 두 글자 사이의 흰 면적(캡 높이 안, 안쪽 깊이 200까지)이 같아지도록 간격을 이분 탐색으로 정했다.
   - 단어 사이도 같은 방식으로 면적 목표를 줬다. 안마다 목표값(A 400/720, B 420/780, C 330/620)은 보드를 보며 눈으로 맞췄다.
   - 이렇게 맞춘 뒤에는 글자쌍별 수동 보정이 필요하지 않았다. A의 T와 E는 합자로 따로 배치했다.
4. 한글은 같은 펜 논리로 라틴에 맞췄다. 세로 강세를 hsmear로 주고, 크기는 라틴 캡의 50~52%, 자간은 라틴의 넓은 간격에 맞춰 넓혔다. 라틴 아래 가운데에 놓았다.

## 안별 커스터마이징 (값은 캡하이트 1000 기준)

**A 디도네 (추천)**
- O 두 개 새로 그림: 보도니의 좁은 세로 타원 대신 폭 1000(캡하이트와 같음)의 거의 정원이다. 세로획 150, 헤어라인 18, 위아래 오버슈트 13. 세로 강세.
- TE 합자: T의 오른쪽 세리프와 E의 왼쪽 위 세리프를 지웠다. T의 가로획을 E의 윗팔까지 하나로 이어, 가는 선 하나가 두 글자를 덮는다. E의 세로획은 T의 세로획 오른쪽 560에 둔다.
- 헤어라인 보강: embolden 15. 가장 가는 획이 31.4(3.1%)가 된다.
- 면적법 자간 (목표 400, 단어 사이 720).
- 한글: 함렛 250. 자간 90, 띄어쓰기 380, hsmear 40, 라틴 캡의 52% 크기, 라틴과의 간격 500.
- 모노그램: M의 굵은 오른쪽 세로획을 잘라 냈다. N의 가는 왼쪽 세로획이 M의 가는 오른쪽 사선 끝에 서서 그 자리를 맡는다(`| \ / | \ |`). embolden 15.

**B 글리픽**
- contrast 34: 모든 획을 34 깎고 가로로 34 끌었다. 세로획(약 127)은 그대로이고 가로획은 약 30 얇아진다.
- 면적법 자간 (목표 420, 단어 사이 780). 넓은 자간이다.
- 한글: Noto Serif KR 450. 자간 110, 띄어쓰기 400, 라틴 캡의 50%.
- 모노그램: M의 벌어진 오른쪽 다리를 N의 왼쪽 세로획에 바짝 붙였다. 두 발은 40(캡의 4%) 떨어져 거의 닿고, 위로 V자로 갈라진다. contrast 34. 발을 완전히 합친 판은 작은 크기에서 뭉쳐 보여서 버렸다.

**C 톨 디도네**
- M의 꼭짓점을 바닥에서 280(28%) 높이로 들어 올렸다. 가운데 V를 직선 두 획으로 다시 그렸고, 획 굵기와 윗부분 각도, 발 세리프는 원래 글자 그대로다.
- 헤어라인 보강: embolden 16. 가장 가는 획은 3.0%다.
- 면적법 자간 (목표 330, 단어 사이 620). 촘촘한 자간이다.
- 한글: 함렛 250을 가로 86%로 좁혔다. 자간 70, 띄어쓰기 330, hsmear 36, 라틴 캡의 50%.
- 모노그램: 들어 올린 M과 N이 세로획 하나를 같이 쓴다. A와 같은 구조다. embolden 16.

## 쓰는 법 메모 (A)

- 상단바: 워드마크 높이 17~18 CSS px(폭 171~181px). 상단바 가운데 칸(214px) 안에 들어간다. 보드는 17px로 그렸다.
- 시작·소개 화면 락업: 폭 200px 이상을 권한다. 이때 한글 '노'의 높이가 약 10px이다(락업 폭의 4.9%). 보드는 210px이다.
- 색은 잉크 #111111 하나다. 골드 #B08D57은 마크 안에 쓰지 않았다. 필요하면 마크 밖의 가는 선(예: 상단바 아래선)에만 쓴다.
- 안드로이드 아이콘:
  - 108dp 캔버스에 마크를 50×28dp 상자에 맞춰 넣었다(A는 44.7×28dp). 66dp 안전 원 안이다.
  - 흰 바탕을 쓴다. 테마 아이콘(monochrome)은 같은 경로를 흰색으로 둔다.
  - 스플래시(`windowSplashScreenAnimatedIcon`)도 같은 foreground를 쓴다. 288dp에서 마크는 약 119×75dp이고, 192dp 원 안에 들어간다.

## 확인한 것 / 확인하지 못한 것

확인함:
- 보드를 2배 해상도로 직접 보고 판단했다. 상단바 워드마크는 3배 해상도로 따로 렌더해 헤어라인이 남는지 확인했다.
- `web/img/mark/*.svg`를 XML로 파싱해 확인했다. svg와 path만 있고, fill은 #111111, width/height 속성은 없다.
- 벡터 드로어블 3개를 확인했다. `make_icons.cjs`가 브라우저 XML 파서로, 따로 Python minidom으로 파싱했다. `aapt2 compile`(build-tools 37.0.0)도 통과했다. 주석 안에 `--`가 없는 것도 스크립트가 검사한다.
- 고정 커밋에서 폰트를 다시 받아 빌드했고 SVG가 같게 나왔다.

확인하지 못함:
- **상표 검색은 하지 않았다.** "MAISON NOTE"라는 이름과 MN 모노그램이 등록 상표와 겹치는지는 출시 전에 따로 확인해야 한다(KIPRIS 등). 실제 명품 브랜드 로고를 따라 그리지는 않았다. A는 디도네라는 장르를 많은 패션 브랜드와 매거진과 공유한다.
- 실제 기기에서 보지 않았다. 아이콘 마스크(원·스퀴클·사각), 테마 아이콘 색, 스플래시는 보드의 시뮬레이션과 aapt2 컴파일까지만 확인했다. APK를 빌드하지 않았다.
- mdpi(48px) 레거시 PNG에서 헤어라인은 약 0.6px이라 흐리다. API 24~25 기기에만 쓰이는 파일이다.
- 오너가 이 안을 좋아할지는 모른다. 보드를 오너에게 보여 주고 고르게 하는 것을 권한다.
