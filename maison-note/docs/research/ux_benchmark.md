# MAISON NOTE UX 벤치마크: 명품 리테일·브랜드 사이트와 국내 패션 플랫폼

- 작성: 2026-12-21 (UTC) · UX 리서치 데스크
- 범위: Mytheresa · SSENSE · NET-A-PORTER · Farfetch / Hermès · Chanel · Dior · Cartier · Bottega Veneta · The Row / 무신사 · 29CM · W컨셉, 그리고 Baymard Institute · Nielsen Norman Group · Apple HIG · Android · W3C WCAG의 공개 리서치·가이드라인
- 방법: 웹 검색으로 찾은 개별 페이지만 열람했다(대량 크롤링 없음). 스타일 수치(px, 자간, 모션)는 공개된 HTML 1개와 CSS 1~2개를 받아 직접 읽었다. 앱은 설치하지 않았으므로 앱 화면(하단 탭바 등)은 App Store 설명과 기사로만 확인했다. 차단된 사이트는 우회하지 않았다(8장 참고).

## 표기 규칙 (사실과 권고 구분)

| 태그 | 뜻 | 신뢰도 |
|---|---|---|
| **[관찰]** | 2026-12-21 우리가 해당 URL을 직접 열어 확인한 내용. 서버가 보낸 텍스트·CSS 기준이라 JS로 나중에 그려지는 아이콘(하트, 별점 등)은 빠질 수 있다. "텍스트에 없음"이 "화면에 없음"을 뜻하지는 않는다. 단, SSENSE 상품 카드는 원본 HTML 마크업까지 확인했다. | 높음 |
| **[출처]** | 기사, 리서치, 공식 가이드라인 등 제3자 문서에 적힌 내용(문서 날짜 표기) | 높음~중간 |
| **[검색발췌]** | 검색엔진 결과 요약으로만 확인했고 원문 페이지는 차단·삭제되어 직접 열지 못한 내용 | 낮음, 재확인 필요 |
| **[레포]** | 현재 `maison-note/web` 코드에서 읽은 값(수정하지 않음) | 높음 |
| **[권고]** | 우리 제안(사실 아님) | — |

체크리스트 항목에는 **COPY**(그대로 차용), **ADAPT**(우리 맥락에 맞게 변형), **AVOID**(피할 것) 중 하나를 붙였다.

---

## 0. 요약: MAISON NOTE 필수 항목 Top 15 (중요도 순)

| # | 필수 항목 | 근거 | 방식 |
|---|---|---|---|
| 1 | **필터 바텀시트**: 옵션별 상품 수 "(34)" 표시, 결과 0건 옵션 비활성화, 선택할 때마다 숫자가 바뀌는 하단 고정 **"N개 상품 보기"** 버튼과 "초기화" | Baymard는 옵션별 개수를 "one of the single highest-impact improvements"로 꼽았고, 모바일에는 실시간 "Show X Results" 적용 버튼을 권고한다. BV는 모든 옵션에 개수를 붙이고, Cartier는 "Apply" 버튼으로 일괄 적용한다(모두 [관찰]). | ADAPT |
| 2 | 목록 상단 **적용 필터 칩 행**: 칩마다 ×로 개별 해제, 끝에 "전체 해제". "필터(3)"처럼 숫자만 보여 주는 방식은 쓰지 않는다. | Baymard: 사이트의 28%가 적용 필터 요약을 제공하지 않고, 숫자만 표시하는 방식은 테스트 성과가 나빴다. | COPY |
| 3 | **뒤로가기 복원**: PDP에서 돌아오면 목록 스크롤 위치·필터·불러온 개수가 그대로. 상태는 URL에 저장하고, 하단 탭마다 화면 스택을 보존한다. | Baymard: 사이트의 13%는 목록 맨 위로 되돌려 보내고, 이것이 이탈의 직접 원인으로 관찰됐다. Apple HIG도 탭 전환 시 각 섹션의 내비게이션 상태를 보존하라고 한다. | COPY |
| 4 | **필터 14개 차원을 3단계로 나누기**: 상단 퀵칩 4~5개, 시트 안 기본 펼침 그룹, 기본 접힘 그룹. 브랜드처럼 긴 목록에는 검색창을 둔다. | Baymard: 카테고리마다 "the 5–10 attributes most relevant"를 우선하고, 덜 중요한 그룹은 접어 두라. 무신사도 필터 탭이 12개다([관찰]). | ADAPT |
| 5 | **정렬**: 추천순(기본, 에디터 큐레이션) / 신규 등록순 / 리뷰 많은순 / 평점순 / 가격 낮은순·높은순. 평점순은 평균과 리뷰 수를 함께 반영한다. | Baymard: 사이트의 64%가 평점 정렬에서 리뷰 수를 무시한다. 정렬 라벨은 SSENSE·Cartier·BV를 참고했다([관찰]). | ADAPT |
| 6 | **PDP 순서 고정**: 갤러리 → 브랜드·상품명·정가(**기준일과 출처 표기**)·핵심 스펙 → **에디터 노트** → 리뷰 요약과 목록 → 관련 아이템 | NET-A-PORTER의 "EDITORS' NOTES"([검색발췌]). 샤넬은 2026-01-13 클래식 맥시 가격을 1892만원에서 2033만원으로 7.5% 올렸다([출처] 뉴시스). 가격이 자주 바뀌므로 기준일이 필요하다. | ADAPT |
| 7 | **상세 정보 충실도**: 소재 비율, 실측 치수, 원산지, 관리법, 착용 기준(모델·에디터 체형), 브랜드 고유 용어 풀이 | NN/g는 럭셔리일수록 "better product details"가 필요하고 용어를 설명 없이 쓰면 위험하다고 본다. SSENSE·Mytheresa·Farfetch의 사이즈·소재 블록도 같은 방향이다. | COPY |
| 8 | **리뷰 요약 카드**: 평균, 리뷰 수, 5단 분포 막대(막대를 탭하면 해당 별점만 필터). 리뷰가 5개 이하이면 분포는 숨긴다. | Baymard: 분포 요약을 "most utilized feature of the reviews section"으로 꼽았다. 상위 60개 사이트 중 43%는 분포가 없고, 요약이 있는 사이트의 39%는 클릭 필터를 지원하지 않는다. | COPY |
| 9 | **카테고리별 평가 항목과 집계 막대**: 의류·신발은 "작아요 / 잘 맞아요 / 커요", 가방은 수납력·무게감 등. 체형 정보는 선택 입력. | Baymard: 의류 사이트의 33%가 핏을 집계하지 않는다. 29CM 리뷰에 "잘 맞아요/작아요/커요"와 "체형 : 240mm"가 있고([관찰]), 무신사는 카테고리별로 요약 키워드가 다르다([출처]). | ADAPT |
| 10 | **리뷰 목록 조작**: 정렬(추천·최신·별점 높은순·낮은순), 사진만 보기, 체형별 필터, "도움돼요", 사유를 고르는 신고, 운영 정책 링크, 내 리뷰를 맨 위에 고정하고 수정·삭제, 첫 리뷰를 유도하는 빈 상태 | 29CM에는 "운영 정책", "체형별", "추천순", 빈 상태 문구가 있다([관찰]). Baymard는 부정 리뷰를 찾기 어려우면 검열로 의심받는다고 지적한다. | ADAPT |
| 11 | **내비게이션**: 하단 탭 5개 이하(홈·탐색·검색·위시·마이)에서 위시를 1급 메뉴로 두고, 앱 전체에 유지되는 성별 세그먼트와 "공용" 태그, 브랜드 A–Z와 ㄱ–ㅎ 인덱스를 함께 둔다. | W컨셉은 '마이하트'를 하단 탭으로 분리했다([출처]). 29CM 메뉴는 "홈·카테고리·검색·좋아요·마이페이지"다([관찰]). 무신사 카드에는 남성/여성/공용 태그가 있다([관찰]). HIG는 기본 탭 5개 이하를 권한다. | ADAPT |
| 12 | **상품 카드**: 이미지 비율 하나로 통일하고 여백을 채워 하단 정렬. 정보는 3~4줄(영문 대문자 브랜드 / 한글 상품명 / 정가 / 평점·리뷰 수). 판촉 배지는 쓰지 않고, 하트 터치 영역은 44pt. | SSENSE: 2:3 비율에 흰 여백을 채우고 아래 정렬, 11px 3줄([관찰]). 명품 사이트 배지는 New·Sold out 수준이다(BV·The Row [관찰]). | ADAPT |
| 13 | **금색 대비 규칙**: 현재 `--gold #B39462`는 배경 대비 2.72:1이라 텍스트에도, 의미 있는 아이콘·경계선에도 쓸 수 없다. 금색 텍스트는 #836430 이상, 경계·아이콘은 #A38552 이상으로. | WCAG 1.4.3 기준 4.5:1, 1.4.11 기준 3:1. 대비값은 우리가 직접 계산했다([레포]+[권고]). | ADAPT |
| 14 | **가독성과 터치**: 한글 최소 12px, 14px 미만 글자에 Light(300) 금지, 영문 대문자 자간 0.12em 이하, 터치 영역 44×44pt | HIG: iOS 최소 11pt, 가는 웨이트는 피하라, 기본 컨트롤 44×44pt. Cartier 대문자 라벨은 12px에 0.8px(약 0.067em)다([관찰]). 현재 레포에는 9.5~10.5px, 0.14~0.22em, 34px 칩이 있다. | ADAPT |
| 15 | **상태 디자인**: 스켈레톤, 빈 상태, 오류와 재시도, 오프라인. 모션은 150~300ms, "동작 줄이기" 설정을 존중. | HIG Reduce Motion 지침. BV의 "Loading . . ." / "An error has occurred, please try again."([관찰]), Cartier 전환은 0.3s가 최다([관찰]). | COPY |

---

## 1. 내비게이션 (하단 탭, 성별 전환, 카테고리 트리, 브랜드 A–Z)

### 1.1 관찰·출처

**국내 플랫폼**
- **29CM** [관찰] https://www.29cm.co.kr/
  - 상단 유틸: "마이페이지", "좋아요", "장바구니", "로그인/회원가입"
  - 메인 섹션: "Special-Order", "Showcase", "PT", "29Magazine"
  - 카테고리: "BEST", "WOMEN", "MEN", "INTERIOR", "KITCHEN" …
  - 성별 전용 토글은 없고 WOMEN/MEN이 카테고리 항목 중 하나다.
  - 메뉴 목록에 **"홈 · 카테고리 · 검색 · 좋아요 · 마이페이지"**가 있다. 모바일 탭바와 같은 구성으로 보이지만 앱으로 확인하지는 못했다.
  - 카드의 브랜드명은 한글("나이키", "아우브아워")이고, 브랜드 콘텐츠에서는 "얼스디아카이브 (EARTH THE ARCHIVE)"처럼 한영을 함께 적는다.
- **무신사** [관찰] https://www.musinsa.com/category/108/goods?gf=A
  - URL에 성별 파라미터 `gf=A`가 있고 헤더 필터 라벨은 "남여"다.
  - 카드마다 "남성"/"여성"/"공용" 태그가 붙는다.
  - 대분류 행: "전체, 의류, 신발, 뷰티, 패션소품, …"
  - 결과 수: "상품11,440", "브랜드296", "스냅1,344"
- **무신사 2024-08 개편** [출처] designcompass, 2024-08-26 https://designcompass.org/2024/08/26/musinsa-ui-update/
  - 홈을 멀티 스토어(뷰티·플레이어·아울렛·부티크·스니커즈·키즈 등)로 나누고, 스토어마다 다른 배색으로 현재 위치를 알린다.
  - 레이아웃·패턴·스타일은 모든 스토어가 같다.
  - 로고를 누르면 스토어가 바뀐다.
  - 퀵링크는 "납작한 칩 스타일"로 바뀌었다. 기사는 칩이 작고 이미지와 이름이 잘 맞지 않는 경우가 있다고 비판한다.
- **무신사 2021 하단 메뉴** [검색발췌] newsroom.musinsa.com/newsroom-menu/2021-0924-02 (현재는 보도자료 목록으로 리다이렉트됨): 하단 메뉴에 메뉴·검색, 브랜드, 좋아요를 배치했고, 좋아요는 고객 의견을 반영해 넣었다고 한다.
- **W컨셉 2024-12 개편** [출처] 비즈워치, 2025-04-23 https://news.bizwatch.co.kr/article/consumer/2025/04/22/0042
  - "'좋아요'를 눌러놨던 상품만 따로 볼 수 있는 '마이하트' 페이지를 앱 하단의 별도 탭으로" 분리했다.
  - 숏폼 중심의 '발견' 탭을 새로 만들었다.
  - 메인 화면을 탐색 이력 기반 개인화로 바꿨다.

**명품 리테일·브랜드**
- **SSENSE** [관찰] https://www.ssense.com/en-us/women/clothing
  - "Designers" 메뉴에 브랜드가 알파벳순으로 나열된다("&Daughter" … "Yves Salomon").
  - 성별은 URL 경로(`/women/`)로 범위를 정한다.
  - App Store 설명 [출처]: "Use our filter options to shop by brand or category" https://apps.apple.com/us/app/-/id1418754101
- **The Row** [관찰] https://www.therow.com/
  - 헤더: "Women, Men, Handbags, Sale, Home, Collections, Special Projects, Galerie, Search, Stores, Saved, Login, Bag (0)"
  - Women 하위: "Ready to Wear, Shoes, Handbags, Eyewear, Accessories, Shop by Look"
  - 페이지 첫머리에 "Skip to content" 링크가 있다.
- **Bottega Veneta** [관찰] https://www.bottegaveneta.com/en-us/women/bags
  - 상단: "Gifts, New, Women, Men, Art of Living, Fragrances, Craft in Motion"
  - Bags 아래 가로 행: "View All, Mini, Crossbody, Shoulder, Top handle, Shopper, Clutch, Travel bags"
  - 유틸: "Wishlist", "Store Locator"
- **Cartier** [관찰] https://www.cartier.com/en-us/jewelry/rings/
  - 성별이 최상위 분할이 아니라 필터 "Selection for (Her, Him)"로 들어가 있다.
  - 브레드크럼: "Home / Jewelry / Rings"
- **Mytheresa** [출처] App Store https://apps.apple.com/us/app/id484615570
  - "Explore womenswear, menswear, kidswear, and lifestyle designs"
  - "Intuitive navigation and filtering options"
  - "WISHLIST ALERTS: Receive back-in-stock notifications, sale news, reminders…"
- **Apple HIG Tab bars** [출처] https://developer.apple.com/design/human-interface-guidelines/tab-bars
  - "Use a tab bar to support navigation, not to provide actions."
  - 탭을 바꿔도 각 섹션의 내비게이션 상태가 보존되어야 한다.
  - 탭바를 숨기면 사용자가 앱 안 위치를 잊는다(모달은 예외).
  - 사용자가 탭을 고를 수 있다면 기본 탭은 "five or fewer".
- **NN/g** [출처] Kate Moran, 2022-06-26 https://www.nngroup.com/articles/luxury-principles-ecommerce-design/
  - 미니멀하고 실험적인 내비게이션의 사례로 Supreme을 들며 "completely failed as navigation"이라고 평가했다.

### 1.2 MAISON NOTE 체크리스트

- [ ] **ADAPT** 하단 탭 5개: **홈 · 탐색 · 검색 · 위시 · 마이**. 29CM 구성에 W컨셉처럼 위시를 1급 탭으로 둔 형태다. 탭바는 탐색용으로만 쓰고 액션 버튼은 넣지 않는다(HIG).
- [ ] **COPY** 탭마다 화면 스택과 스크롤을 보존한다. 이미 선택된 탭을 다시 누르면 맨 위로 올라가거나 그 탭의 루트로 돌아간다. 이 동작은 [권고]이며, iOS 시스템 앱의 관례다.
- [ ] **ADAPT** 성별 전환: 탐색과 목록 상단에 "전체 · 여성 · 남성" 세그먼트를 둔다. 선택값은 앱 전체에 저장하고 URL·딥링크 파라미터로도 넘긴다(무신사 `gf`처럼).
  - 카드와 PDP에 "공용" 태그를 붙인다(무신사).
  - 주얼리·시계처럼 성별 구분이 약한 카테고리는 Cartier처럼 필터("for Her / for Him")로 내린다.
- [ ] **COPY** 목록 상단에 하위 카테고리 가로 칩 행을 두고 첫 칩은 "전체"로 한다(BV "View All").
- [ ] **ADAPT** 브랜드 인덱스: 영문 A–Z와 한글 ㄱ–ㅎ 두 가지 인덱스를 제공한다.
  - 브랜드 목록 안에 검색창을 둔다.
  - 표기는 "셀린느 CELINE"처럼 한영 병기(29CM 방식)하고, 브랜드마다 상품 수를 붙인다.
- [ ] **ADAPT** PDP 상단에 "브랜드 › 카테고리" 한 줄 링크를 둔다(Cartier 브레드크럼의 앱 버전).
- [ ] **AVOID** 섹션마다 배경색을 확 바꾸는 방식(무신사 스토어 배색). 명품관 톤은 하나로 유지하고 위치는 헤더 타이틀로 알린다.
- [ ] **AVOID** 아이콘만 있는 실험적 내비게이션이나 숨겨진 메뉴(NN/g). 탭에는 항상 텍스트 라벨을 함께 둔다.

---

## 2. 목록 그리드 (정보 밀도, 이미지 비율, 위시, 배지)

### 2.1 관찰·출처

- **SSENSE 상품 카드** [관찰] 원본 HTML·CSS 기준 https://www.ssense.com/en-us/women
  - **그리드**: 모바일 2열 → `sm` 3열 → `xl` 4열 → `xxxl` 5열
    - 간격 단위 `--spacing: 5px`. 가로 gap 10px(`gap-x-2`), 세로 gap 20px(`gap-y-4`)
    - 모바일 좌우 패딩 23px. 이미지 `sizes`가 `(max-width: 575px) 44vw`로 2열과 맞는다.
  - **이미지**: 컨테이너 `aspect-[2/3]`(2:3 세로형), `object-contain object-bottom`
    - 이미지 URL 변환이 `ar_2:3, c_lpad, b_white, g_south`다. 상품 사진을 흰 여백으로 2:3에 맞추고 **아래쪽에 붙인다**. 그래서 모든 상품이 같은 바닥선에 서 있게 된다.
    - 이미지와 텍스트 사이 10px
  - **텍스트**: 3줄 모두 `11px / line-height 15px`, weight normal
    1. 브랜드(대문자)
    2. 상품명
    3. 가격(예: "$130")
  - **기타**: 카드 전체가 링크 하나다. 카드 마크업 안에 **위시 버튼이나 배지는 없다.**
- **Bottega Veneta** [관찰] https://www.bottegaveneta.com/en-us/women/bags
  - 카드: 라인명("Baby Campana"), 상품명+컬러("Radar Baby Campana"), 가격("$ 3,800")
  - 일부 배지: "New", "Gifting Capsule", "Sold out online", "Coming soon"
  - "+9" 표기는 추가 컬러 수로 보이지만 확인하지 못했다.
  - 카드별 위시 버튼은 텍스트에 없다.
  - 총 수 "431 products". 하단에 "16 of 431 products"와 "Load more Products", "BACK TO TOP"
  - "Load products automatically" 토글(Manual / Automatic)
- **The Row** [관찰] https://www.therow.com/collections/women-handbags
  - 카드: 이름, 가격, 색상 수("3 colors"), 스와치 이름("Walnut Shadow"), 카드당 이미지 2장
  - 배지: "Sold out", "Pre-order"
  - 카드 저장 버튼은 없고 헤더에 "Saved"만 있다. 총 개수 표기도 없다.
- **Cartier** [관찰] https://www.cartier.com/en-us/jewelry/rings/
  - "343 Models"
  - 카드: 이름, 소재, 가격, 사이즈 선택, "Add to Bag", "NEW" 라벨, "Unavailable online", "NOTIFY ME WHEN AVAILABLE"
  - 그리드 중간에 **에디토리얼 카드 "LOVE COLLECTION"**이 끼어 있다.
- **무신사** [관찰] https://www.musinsa.com/category/108/goods?gf=A
  - 카드: 브랜드, 상품명, 할인율("36%"), 가격("242,560원"), 평점과 후기 수("4.8(16)"), "옵션" 버튼, 성별 태그
  - 상단 혜택 칩: "단독", "스페셜", "4.7 이상", "쿠폰", "타임특가", "최저가 도전" …
- **29CM** [관찰] https://www.29cm.co.kr/
  - 카드: 브랜드, 상품명, 가격, 할인율
  - 배지: "클리어런스", "신상품", "쿠폰", "무료배송", "조건부 무료배송", "단독", "일시품절"
  - 라벨 없는 숫자("695", "3.6천")가 붙는데 좋아요 수로 보인다.
- **Baymard** [검색발췌] https://baymard.com/blog/combine-variations-one-list-item, https://baymard.com/blog/mobile-interactive-color-swatches
  - 색상 변형은 리스트 아이템 하나로 묶고 스와치로 표시하라.
  - 모바일 스와치는 가로 스크롤로 보여 주고 카드 높이를 늘리지 말라.
- **Baymard** [출처] https://baymard.com/blog/return-same-place
  - Load More 방식이면 한 번에 불러오는 개수를 제한하고, 클릭할 때마다 URL을 갱신하라(`history.pushState`).

### 2.2 MAISON NOTE 체크리스트

- [ ] **COPY** **이미지 비율을 하나로 통일하고, 여백을 채운 뒤 하단 정렬한다**(SSENSE 방식). 가방·주얼리·의류가 섞여도 "진열대 바닥선"이 맞아 명품관 진열 느낌이 난다.
  - 현재 비율 5:6은 [레포] 그대로 써도 된다. 핵심은 모든 이미지에 같은 패딩과 같은 하단 정렬을 적용하는 것이다.
  - 배경은 `--paper`와 `--cream` 중 하나로만 정한다.
- [ ] **ADAPT** 카드 정보는 4줄 이내로 한다.
  1. 브랜드: 영문 대문자, Jost
  2. 상품명: 한글, 최대 2줄
  3. 정가: "4,350,000원"
  4. 보조 메타 1줄: "★4.7 (23)" 또는 레벨 텍스트("스테디")
  - 4번은 명품 사이트에는 없고 무신사 관례에 가깝다. 우리 앱은 리뷰가 핵심 기능이라 노출하되 작고 차분하게 둔다.
- [ ] **ADAPT** 위시 하트는 카드 오른쪽 위에 둔다.
  - 아이콘은 20~22px로 보이되 터치 영역은 44×44pt로 잡는다.
  - 누르는 즉시 채워지게(낙관적 업데이트) 하고, 토스트 "위시에 담았어요 · 보기"를 띄운다.
  - 명품 사이트는 카드에 하트가 없는 경우가 많지만(SSENSE·The Row [관찰]), 국내 사용자에게는 좋아요·찜이 핵심 행동이다(W컨셉·29CM).
- [ ] **AVOID** 할인율·쿠폰·타임특가 같은 판촉 배지(무신사·29CM 방식). 우리는 판매를 하지 않고, 명품 사이트의 배지는 New / Sold out / Pre-order 수준이다.
  - 허용 배지 [권고]: "NEW"(신규 등록), "단종"이나 "국내 미판매" 같은 상태 정보만. 텍스트 배지로 표시하고 색 채움은 쓰지 않는다.
- [ ] **COPY** 목록 상단에 총 개수 "N개"를 표시한다(BV·Cartier·무신사 공통).
- [ ] **ADAPT** 목록 8~12개마다 에디토리얼 카드를 최대 1개 넣는다(Cartier "LOVE COLLECTION"). 에디터 노트 티저나 "이 무드의 아이템" 묶음으로 쓰고, 광고처럼 보이지 않게 같은 그리드 셀 크기를 지킨다.
- [ ] **ADAPT** 페이지 넘김은 "더 보기" 버튼과 "24 / 431" 진행 표시로 한다(BV). 일정 위치를 넘으면 "맨 위로" 버튼을 띄운다. 클릭할 때마다 URL·상태를 갱신해 뒤로가기 복원을 보장한다(Baymard).
- [ ] **ADAPT** 같은 모델의 색상 변형은 카드 하나로 묶고 "+3 colors"를 표시한다(The Row "3 colors"). 데이터 모델에 변형 그룹 키가 필요하다.
- [ ] **ADAPT** 모바일은 2열, 가로 gap 10~12px, 세로 gap 24px, 화면 좌우 패딩 16~20px로 한다. SSENSE의 10/20/23px을 참고한 [권고]다.

---

## 3. 필터와 정렬

### 3.1 관찰·출처

- **Bottega Veneta** [관찰] https://www.bottegaveneta.com/en-us/women/bags
  - 진입점은 "Filter and sort" 하나이고 기본 정렬은 "(Manual Ranking)"이다. 정렬 옵션은 "Price Low to High", "Price High to Low".
  - 그룹: Category / Colour / Material / Hardware / Lines / Personalizable
  - **옵션마다 개수가 붙는다**: "Mini bags (150)", "Brown (102)", "Leather (323)", "Gold (320)"
  - "Clear All"
- **Cartier** [관찰] https://www.cartier.com/en-us/jewelry/rings/
  - 정렬: "Recommended", "Price Low To High", "Price High to Low"
  - 필터: "Available Online", "NEW", "Selection for"(Her, Him), "Collection"(약 28개와 "More"), "Metal", "Paving", "Stone Shape", "Engraving"
  - **"Apply" 버튼으로 일괄 적용**한다. 결과 수 "343 Models"
- **The Row** [관찰] https://www.therow.com/collections/women-handbags
  - "Filter By": Color / Sub Category / Availability("Hide Sold Out") / Pick up in store
  - 옵션 개수 없음, 정렬 없음
- **SSENSE** [관찰] https://www.ssense.com/en-us/women/clothing
  - 진입 버튼은 "Refine (01)"이다. 괄호 숫자는 적용된 필터 개수로 보이지만 확인하지 못했다.
  - 정렬: "Latest arrivals"(기본), "Trending", "Price: Low to high", "Price: High to low", "Discount: High to low"
  - 패싯 이름은 서버 텍스트에 없었다(JS 렌더링으로 보임).
- **무신사** [관찰] https://www.musinsa.com/category/108/goods?gf=A
  - 필터 탭 12개: "추천, 컬러, 패턴, 소재, 후기/좋아요, 가격, 사이즈, 핏, 혜택, 라인업, 상세옵션, 상품유형"
  - 브랜드 목록 끝에 "더보기", 컬러 스와치 끝에 "기타색상"
  - 옵션별 개수는 텍스트에 없다. 기본 정렬은 "무신사 추천순"
- **Baymard: Applied filters** [출처] 2020-10-06, 2026-05-13 갱신 https://baymard.com/blog/how-to-design-applied-filters
  - 사이트의 28%가 적용 필터 요약을 제공하지 않는다.
  - 모바일에서는 가로 스크롤 칩 목록을 쓰고, 잘린 칩을 절반 이상 보이게 하거나 가장자리를 페이드 처리하라.
  - 칩마다 바로 해제할 수 있어야 하고 "Clear All"을 제공하라.
  - "Filter (3)"처럼 숫자만 보여 주는 방식은 테스트 성과가 나빴다.
  - 의류처럼 시각적인 카테고리는 옵션 이름만("Blue") 보여 줘도 된다. 스펙 중심 카테고리는 필터 종류("Width")를 함께 표기한다.
- **Baymard: Filter UI best practices** [출처] 2026-04-17 https://baymard.com/learn/ecommerce-filter-ui
  - **개수**: 옵션마다 일치 개수 표시("Blue (34)")는 "one of the single highest-impact improvements"다. Macy's 앱은 옵션과 적용 버튼 모두에 개수를 보여 준다.
  - **모바일 시트**: 전체 화면이나 바텀시트로 열고, "Filter & Sort" 트리거는 스크롤해도 보이게 한다. 적용은 숫자가 실시간으로 바뀌는 "Show X Results" 버튼으로 명시적으로 한다. 탭 타깃은 "minimum 44×44 pt".
  - **선택 논리**: 다중 선택은 라디오가 아니라 체크박스로 한다. 같은 그룹 안은 OR, 그룹 사이는 AND.
  - **상태 유지**: 필터 상태를 URL 쿼리에 저장해 Back에서도 유지한다. "Clear All"과 그룹별 초기화를 둔다.
  - **긴 목록**: 목록 안 검색을 제공한다(Lowe's 'Brand'). 덜 중요한 그룹(Material 등)은 기본으로 접는다.
  - **우선순위**: 카테고리마다 "the 5–10 attributes"를 우선한다. 결과 0건 필터는 막거나 복구 경로를 제시한다.
  - **입력 방식**: 가격 슬라이더에는 텍스트 입력을 함께 둔다. 색 스와치에는 라벨을 붙인다(접근성). 이진 필터는 토글로 만든다.
  - **수치**: 사이트의 14%가 다중 선택을 지원하지 않고, 20%가 적용 필터를 계속 보여 주지 않는다.
- **Baymard: 평점 정렬** [출처] 2024-04-30 https://baymard.com/blog/sort-by-customer-ratings
  - 사이트의 64%가 정렬에 리뷰 수를 반영하지 않는다.
  - 평균과 리뷰 수를 가중 결합하거나, 최소 리뷰 수를 정해 그 아래는 평점 정렬에서 제외하라.
- **Baymard: 목록 복귀** [출처] 2020-11-17 https://baymard.com/blog/return-same-place
  - 87%의 사이트는 같은 위치로 돌려보내고 13%는 목록 맨 위로 보낸다. 맨 위로 보내는 것은 이탈의 직접 원인으로 관찰됐고, 모바일에서 더 심하다.
  - Load More 방식이면 `history.pushState`로 URL을 갱신하라.

### 3.2 MAISON NOTE 체크리스트

**필터 차원 배치안** [권고] (14개 차원을 한 시트에 평평하게 늘어놓지 않는다)

| 계층 | 위치 | 차원 | 컨트롤 |
|---|---|---|---|
| 0 | 전역 세그먼트(1장) | 성별 | 세그먼트 "전체·여성·남성" |
| 1 | 목록 상단 퀵칩(한 번 탭하면 해당 그룹 시트가 열림) | 카테고리·하위 카테고리, 브랜드, 가격대, 레벨(입문/스테디/하이엔드) | 칩 → 그룹 시트 |
| 2 | 필터 시트, 기본 펼침 | TPO, 무드, 컬러, 소재 | 체크박스 칩. 컬러는 스와치와 텍스트를 함께 |
| 3 | 필터 시트, 기본 접힘 | 연령대, 로고 노출, 시즌, 브랜드 국가, 브랜드 시대 | 체크박스, 로고 노출은 3단계 세그먼트 |

- [ ] **COPY** 옵션 옆에 개수 "(34)"를 붙이고, 0건 옵션은 비활성 처리하며 개수 0을 보여 준다(Baymard, BV).
- [ ] **COPY** 시트 하단에 고정 바를 둔다: 왼쪽 "초기화", 오른쪽 **"N개 상품 보기"**. N은 선택할 때마다 바뀐다(Baymard, Macy's). 숫자가 바뀔 때 레이아웃이 흔들리지 않도록 `tabular-nums`를 쓴다.
- [ ] **ADAPT** 시트를 적용하지 않고 닫으면(드래그 다운, 뒤로가기, ×) 변경 내용은 원래대로 돌아간다. 변경이 3개 이상이면 "변경사항을 적용할까요?" 확인을 띄운다.
- [ ] **COPY** 목록 상단에 적용 칩 행을 둔다. 칩마다 ×가 있고, 끝에 "전체 해제", 가장자리는 페이드 처리한다(Baymard).
  - 무드·TPO처럼 추상적인 차원은 "무드 · 미니멀"처럼 그룹명을 앞에 붙인다. 브랜드·컬러는 값만 적는다.
- [ ] **AVOID** "필터 (3)"처럼 숫자만 보여 주는 표시(Baymard). SSENSE의 "Refine (01)" 방식은 차용하지 않는다.
- [ ] **COPY** 같은 그룹 안은 OR, 그룹 사이는 AND로 결합한다. 다중 선택은 체크박스로 한다.
- [ ] **ADAPT** 가격대 그룹: 구간 칩(~300만원 / 300~500만 / 500~1,000만 / 1,000만~) 아래에 최소·최대 직접 입력을 둔다(Baymard 슬라이더+텍스트 권고를 모바일용으로 변형).
- [ ] **COPY** 브랜드 그룹 안에 검색창과 A–Z·ㄱ–ㅎ 점프를 둔다(Baymard Lowe's 사례).
- [ ] **ADAPT** 정렬은 필터와 분리한 한 번짜리 바텀시트(라디오)로 만든다.
  - 옵션: 추천순(기본) / 신규 등록순 / 리뷰 많은순 / 평점순 / 가격 낮은순 / 가격 높은순
  - 평점순은 리뷰 5개 미만 상품을 뒤로 보내거나 평균과 리뷰 수를 가중한다(Baymard).
  - **AVOID** "할인율순"(SSENSE에는 있지만 우리는 판매하지 않는다).
- [ ] **COPY** 필터·정렬 상태를 URL과 앱 라우트 상태에 넣는다. 뒤로가기나 탭 복귀 시 필터, 스크롤 위치, 불러온 개수를 그대로 복원한다(Baymard).
- [ ] **ADAPT** 결과가 0건이면 "마지막 필터 되돌리기" 버튼을 두고, 결과를 가장 많이 줄인 필터를 해제하자고 제안한다(Baymard 0건 복구 권고).
- [ ] **ADAPT** 퀵칩 행과 "필터·정렬" 버튼은 스크롤해도 상단에 붙어 있게 한다(Baymard: 트리거는 스크롤 중에도 보여야 함).

---

## 4. 상품 상세(PDP) 구조와 순서, 가격 표시, 아코디언, 관련 아이템

### 4.1 관찰·출처

아래 순서는 페이지 텍스트(DOM) 순서다. 화면에서의 시각적 배치와 다를 수 있다.

- **Cartier** [관찰] https://www.cartier.com/en-us/jewelry/rings/love/love-unlimited-ring-6-diamonds-CRB4250100.html
  1. 브레드크럼 "Home / Jewelry / Rings / LOVE"
  2. 이미지 8장과 "CLICK HERE TO TRY ON"
  3. 상품명
  4. 브랜드 스토리 문단과 "Product description:" 불릿(18K 화이트 골드, 다이아몬드 6개 총 0.50ct, 폭 6.5mm)
  5. "Complimentary shipping", "Complimentary returns and exchanges"
  6. "Select Size"와 "Size Guide", "Add Engraving"
  7. 가격 "$8,700"
  8. 버튼: "Add to Bag", "Contact an ambassador", "Add to Wish List", "Order by Phone", "Find in Boutique"
  9. 금속 변형("Pink gold", "Yellow gold", "NEW")
  10. 공유와 "Ref. B4250100"
  11. 브랜드 스토리 블록, 선물 포장("Read more")
  12. 배송·반품
  13. **"Related Creations"**
  - **아코디언 없음, 리뷰 없음.**
- **Bottega Veneta** [관찰] https://www.bottegaveneta.com/en-us/baby-campana-radar-A005PEV0HW06306.html
  1. 이미지 5장과 썸네일
  2. "New"
  3. "Baby Campana"
  4. "$ 3,800"
  5. "Colors" 스와치 10개
  6. "Select size"와 "Size guide"
  7. "Add to cart"와 간편결제
  8. 한 문장 설명
  9. 배송 예상("Receive as soon as …")
  10. **아코디언**: "Product details"(Material / Size & fit / Product care), "Delivery & returns", "Gift packaging", "Certificate of Craft", "Discover in store"
  11. **"Style with"**(참·액세서리)
  - **리뷰 없음.**
- **SSENSE** [관찰] https://www.ssense.com/en-us/women/product/abra/brown-mini-aviator-leather-jacket/321560364
  1. 브랜드(링크)와 상품명
  2. 이미지 4장
  3. "SELECT A SIZE": 사이즈마다 "Sold Out", "Only 1 remaining"
  4. "ADD TO BAG", "Add to Wishlist"
  5. "Model is 5ft 8" and wears size S."와 "SIZE GUIDE"
  6. 배송·반품 한 줄
  7. "Item info": "·"로 구분한 특징 나열, "100% leather.", "Made in Italy."
  8. "Supplier color", SKU
  - 본문 텍스트에 가격은 없고 구조화 데이터에만 있다(JS 렌더링으로 보임). 관련 상품 섹션도 서버 텍스트에 없다. **리뷰 없음.**
- **SSENSE 사이즈 정보** [출처] https://www.ssense.com/en-sg/customer-service/product-info
  - 모든 PDP 사이즈 정보에 "A size conversion chart", "Product-specific measurements (i.e sleeve length, pant leg width etc.)", "Sizes of the garments worn by the models, as well as their specific measurements"가 들어간다.
- **NET-A-PORTER** [검색발췌] 예: https://www.net-a-porter.com/en-us/shop/product/violante-nessi/clothing/blouses/vittoria-cropped-silk-tweed-top/46376663162891211
  - **"EDITORS' NOTES"**: 핏 코멘트(예: "Large to size")
  - **"SIZE & FIT"**: 핏, 원단 무게, 모델 키·치수
  - **"DETAILS & CARE"**: 소재, 여밈, 세탁
- **Mytheresa** [출처] https://www.mytheresa.com/sg/en/customer-care/sizes
  - "Details on the general fit can be found in the "size & fit" section of the product page."
  - "we measure each piece individually"
  - PDP에 "product details" 블록(소재, 관리, item number)이 있다는 내용은 [검색발췌]로만 확인했다.
- **Farfetch** [검색발췌] 예: https://www.farfetch.com/uk/shopping/men/patagonia-straight-hem-fleece-gilet-item-22948584.aspx
  - "Highlights"(색, 소재, 여밈 등 불릿)
  - "Composition"(겉감과 안감 비율을 따로 표기)
  - "Wearing"(모델 키와 착용 사이즈), 세탁 정보, 상품 ID
- **29CM** [관찰] https://www.29cm.co.kr/product/catalog/4390145, https://www.29cm.co.kr/product/catalog/4401961
  1. 이미지 카운터 "1 / 6"
  2. 브랜드 링크, 상품명
  3. 배지와 "6개 리뷰 보기"
  4. 좋아요 수와 "찜하기"
  5. 가격: "138,000원", "24%", "105,570원", "무이자 할부" (138,000원에 취소선이 있는지는 텍스트로 확인하지 못함)
  6. 배송정보, 옵션(컬러 스와치), "상품번호"
  7. "상품설명"
  8. 상품정보 고시 표("제품 주소재, 색상, 치수, 제조자, 제조국, 취급시 주의사항, 품질보증기준, A/S 책임자와 전화번호")
  9. 판매자정보, 브랜드 블록("Brand Home"), 배송·교환·환불
  10. "리뷰(131)"
  - 서버 텍스트 기준으로는 탭 UI 없이 세로로 이어진다.
- **NN/g** [출처] 2022-06-26 https://www.nngroup.com/articles/luxury-principles-ecommerce-design/
  - 럭셔리일수록 "they must provide better product details"
  - "Display plenty of product photos, including the interior of items and photos of products being worn or used."
  - "At the very least, provide critical product details such as material, size, and heel height."
  - "Presenting jargon without explanation is risky"
  - 스타일링 제안을 보여 주고, 정보를 hover 뒤에 숨기지 말라.
  - "Invest in professional copyediting and quality assurance."
- **NN/g** [출처] 2022-05-29 https://www.nngroup.com/articles/luxury-terrible-ecommerce/
  - 럭셔리 온라인 매장의 문제: "Typos, errors, and incomplete product information", "Poor or no product recommendations"
- **가격 변동** [출처] 뉴시스, 2026-01-13 https://www.newsis.com/view/NISX20260113_0003474757
  - 샤넬 클래식 맥시: 1892만원 → 2033만원(7.5%)
  - 미니 클래식백: 768만원 → 825만원(7.4%)
  - 에르메스 피코탄: 517만원 → 545만원(5.4%)

### 4.2 MAISON NOTE 체크리스트

**권장 PDP 순서** [권고] (클라이언트가 정한 순서 "이미지 → 정보+정가 → 에디터 노트 → 리뷰"를 유지)

1. **갤러리**: 스와이프, "1 / 6" 카운터(29CM), 핀치 줌, 전체 화면 보기. 착용컷, 내부컷, 디테일컷을 포함한다(NN/g). 이미지 비율은 목록과 같게 한다.
2. **기본 정보**
   - 브랜드(영문 대문자, 브랜드 페이지로 링크)
   - 상품명(한글과 원어명 병기)
   - **정가 "6,150,000원"**과 그 아래 작은 메타 "2026.12 기준 · 브랜드 공식 판매가"
   - 모델 번호 "Ref."(Cartier). 매장 문의용이다.
3. **핵심 스펙 3줄**: 소재 / 치수 / 원산지. 이어서 "상세 정보" 아코디언(소재 구성, 실측 치수, 관리 방법, 브랜드 정보). 기본은 모두 접어 둔다. BV 아코디언 구성과 NAP의 "DETAILS & CARE"를 변형했다.
4. **속성 칩 1줄**: 레벨 · 시즌 · 로고 노출 · TPO. 필터와 같은 어휘를 쓰고, 탭하면 해당 필터가 적용된 목록으로 이동한다.
5. **액션 행**: 위시(하트와 수) · 공유 · **"공식 사이트에서 보기"**(외부 이동 아이콘으로 앱 밖으로 나간다는 것을 표시)
6. **에디터 노트: "이 아이템이 추구하는 것"**(NAP "EDITORS' NOTES" 방식). 3~5문장에 에디터 이름과 작성일을 붙이고, 편집 의견임을 밝힌다. 착용 기준도 여기에 쓴다(예: "에디터 착용: 165cm, 36 사이즈", SSENSE의 "Model is … wears size S."를 변형).
7. **리뷰 요약 카드와 상위 리뷰 3개**, 이어서 "리뷰 N개 전체 보기"(5장 참조)
8. **관련 아이템**: "같은 브랜드", "비슷한 무드", "함께 매치하기"(BV "Style with", Cartier "Related Creations"), "최근 본 아이템"

- [ ] **ADAPT** 갤러리를 지나 스크롤하면 상단에 앵커 바 "정보 · 에디터 노트 · 리뷰 N"이 붙는다. 긴 PDP에서 리뷰로 바로 갈 수 있게 하려는 [권고]다.
- [ ] **COPY** 가격은 "원" 단위에 천 단위 쉼표, 할인율 표시는 없다. "가격은 시점·매장에 따라 다를 수 있습니다" 안내를 둔다.
  - 가격 변동 이력("최근 인상 2026.01 +7.5%")은 데이터를 확보할 수 있을 때만 넣는다.
- [ ] **AVOID** 판매형 버튼("구매하기", "장바구니"). 대신 "공식 사이트에서 보기", "매장 찾기"를 쓴다(Cartier "Find in Boutique", BV "Discover in store"). 외부 링크에 제휴 관계가 있으면 표시한다.
- [ ] **COPY** 정보 충실도(NN/g):
  - 소재 비율(Farfetch처럼 겉감과 안감을 나눠서)
  - 실측 치수(가방은 가로×세로×폭과 스트랩 길이)
  - 원산지(SSENSE "Made in Italy.")
  - 관리법
- [ ] **ADAPT** 브랜드 고유 용어("인트레치아토", "캐비어 레더", "팔라디움 하드웨어")에는 탭하면 열리는 짧은 풀이를 단다(NN/g "jargon").
- [ ] **AVOID** 정보를 길게 누르기나 숨김 제스처 뒤에 두는 것(NN/g의 hover 비판), 오탈자와 번역투(NN/g). 출시 전에 교정·QA 패스를 거친다.

---

## 5. 리뷰·코멘트 UX

### 5.1 관찰·출처

**명품 리테일·브랜드 사이트에는 사용자 리뷰가 거의 없다**
- Cartier, Bottega Veneta, SSENSE PDP에는 리뷰도 평점도 없다([관찰]).
- NAP, Mytheresa, Farfetch는 차단되어 확인하지 못했다.
- **Baymard DTC 리뷰 연구** [출처] 2022-01-04 https://baymard.com/blog/user-reviews-dtc
  - 브랜드 자사몰 리뷰는 사용자가 "inherently biased"하다고 의심한다.
  - 62%가 외부 리뷰를 찾아보겠다고 답했다.
  - 권고: 부정 리뷰를 쉽게 찾을 수 있게 하라(찾을 수 없으면 검열로 의심받는다). 사용자 사진과 부정 리뷰 필터가 진정성 신호가 된다.
  - 시사점 [권고]: MAISON NOTE는 판매자가 아닌 제3자 큐레이터이므로, 운영 기준을 투명하게 공개하면 이 불신을 줄일 수 있다.

**Baymard 리뷰 설계 연구**
- **평점 분포** [출처] 2017-08-08, 2025 데이터 갱신 https://baymard.com/blog/user-ratings-distribution-summary
  - 분포는 그래프(가로 막대)로 보여 주고, 막대를 클릭하면 해당 별점으로 필터된다. 요약이 있는 사이트의 39%는 이 필터를 지원하지 않는다.
  - 기본 펼침 상태로 두고, 상호 배타 필터(라디오 방식)를 쓴다.
  - **리뷰 5개 이하이면 분포를 생략**하는 것을 고려하라.
  - 상위 60개 사이트의 43%는 분포가 없다.
- **핏 집계 점수** [출처] 2024-09-24 https://baymard.com/blog/apparel-provide-aggregate-fit-subscore-in-reviews
  - 의류 사이트의 33%가 핏을 집계하지 않는다.
  - "too small ↔ too large" 막대 척도로 집계를 보여 주고, 개별 리뷰에도 구조화된 핏 값을 표시하라.
- **평점 정렬** [출처] https://baymard.com/blog/sort-by-customer-ratings
  - 평균과 리뷰 수를 함께 반영하라.

**국내 플랫폼**
- **29CM** [관찰] https://www.29cm.co.kr/product/catalog/3584109, https://www.29cm.co.kr/product/catalog/4401961
  - 상단: "리뷰(131)", **"운영 정책"** 링크, 필터 **"체형별"**, 정렬 **"추천순"**
  - 리뷰 한 건의 구성:
    - 아이디 일부를 "*"로 가림
    - 날짜 "2026. 11. 26"
    - 옵션 "[color:size](35)BEIGE:240"
    - **"체형 : 240mm"**
    - 사이즈 평가 **"잘 맞아요" / "작아요" / "커요"**
    - 본문, 첨부 이미지
  - 페이지 번호 1~7로 넘긴다.
  - **빈 상태**: "이 상품의 첫번째 리뷰를 작성해보세요.", "리뷰 작성시 적립금 최대 1,500원을 드립니다."
  - 별점, 도움돼요, 신고는 서버 텍스트에 없었다. 아이콘으로 그려졌을 가능성이 있다.
- **무신사 후기 체계 개편** [출처] 데일리안, 2024-07-22 https://www.dailian.co.kr/news/view/1385775
  - 2024-08-12부터 후기 유형을 "후기·한달 후기·리뷰 스냅"으로 바꿨다.
  - 한달 후기: 구매 확정 후 31~90일에 작성
  - 리뷰 스냅: 90일 안에 전신 사진 포함
  - 적립금: 텍스트 500원, 사진 포함 1,000원, 스냅 1,500원
- **무신사 AI 후기 요약** [출처] 한국경제, 2026-02-12 https://www.hankyung.com/article/202602120608g
  - PDP 후기 영역 맨 위에 배치했다. 최근 2년간 약 2,100만 건을 분석한다.
  - 장단점을 요약하며 "단점 요소까지 투명하게 공개"한다.
  - 카테고리별 키워드가 다르다: 바지는 "사이즈, 핏, 신축성", 아우터는 "디자인, 보온성, 소재".
  - 요약에 '도움돼요'/'별로에요' 피드백을 받는다. 출시 후 5일간 약 80%가 '도움돼요'를 눌렀고, 현재 베타다.
- **무신사 2021 후기 필터** [검색발췌] newsroom.musinsa.com/newsroom-menu/2021-0823-02 (현재 리다이렉트됨)
  - 성별·키·몸무게·허리 또는 신발 사이즈를 고르면 비슷한 체형의 후기만 보여 준다.
  - 사이즈 추천 후기를 뺀 후기는 평점과 사이즈·밝기·색감·두께 체크 항목이 있다.
- **무신사 목록 카드** [관찰]: "4.8(16)" 형식으로 평점과 후기 수를 함께 보여 준다.
- **W컨셉** [검색발췌] FAQ https://www.wconcept.co.kr/CustomerCenter/Faq/3 (직접 열면 403)
  - 일반 리뷰 500P, 사진·동영상 리뷰 1,000P. 처음 등록한 리뷰 기준으로 적립한다.
  - 부적절한 게시물은 비노출하거나 알리지 않고 삭제할 수 있다.
- **2021 업계 비교** [출처] 데일리안, 2021-05-24 https://www.dailian.co.kr/news/view/993513/
  - W컨셉: 베스트·첫 상품평 3,000원, 800자 이상에 사진 2장 이상인 "프리미엄 상품평"에 2만 포인트
  - 지그재그: 리뷰검수팀을 새로 두고 리뷰 점수제와 정렬을 도입
- **표시광고 규제** [출처] 아주경제, 2025-12-02 https://www.ajunews.com/view/20251202085042877
  - 공정위는 "현금·무료 제공·할인 등 대가"를 경제적 이해관계로 본다.
  - "우수 후기 작성자로 선정되기 위해" 쓰는 후기처럼 미래·조건부 대가도 이해관계를 밝혀야 한다.

### 5.2 MAISON NOTE 체크리스트

**작성 폼** [권고]
- [ ] **ADAPT** 필수 항목: 전체 별점(1~5)과 본문(최소 20자, 실시간 글자 수).
- [ ] **ADAPT** **카테고리별 3단계 항목 칩**. 무신사의 카테고리별 키워드와 29CM의 사이즈 3단계를 우리 품목에 맞게 바꾼 것이다.

| 카테고리 | 항목 (3단계) |
|---|---|
| 의류 | 사이즈(작아요/잘 맞아요/커요), 두께감, 소재감 |
| 신발 | 사이즈(작아요/잘 맞아요/커요), 착화감(불편/보통/편함) |
| 가방 | 수납력(작음/적당/넉넉), 무게감(가벼움/적당/무거움), 관리 난이도(스크래치·형태 변형) |
| 주얼리·시계 | 착용감, 데일리 활용도 |
| 공통 | 값어치(가격 대비 만족), 보유 기간(1개월 미만 / 6개월 / 1년 / 1년 이상) |

- [ ] **ADAPT** 선택 항목: 사진(최대 5장), 체형 정보(키 구간, 평소 사이즈). 체형은 프로필에 저장해 다시 쓰고, 공개 여부를 토글로 정한다.
- [ ] **ADAPT** 구매 인증 대체: 우리는 판매하지 않아 구매 여부를 확인할 수 없다.
  - 선택 기능으로 "보유 인증"(개런티 카드나 영수증 사진, 운영자만 열람)을 두고, 통과하면 배지를 단다.
  - 개인정보는 마스킹 안내를 필수로 한다.
- [ ] **COPY** 작성 중 이탈하면 자동 임시저장하고, 다시 들어오면 "작성 중인 리뷰가 있어요"로 이어 쓰기를 제안한다.

**요약 영역**
- [ ] **COPY** 평균(소수 첫째 자리), 리뷰 수, 5단 분포 막대. 막대를 탭하면 필터가 걸리고 다시 탭하면 해제된다. 리뷰가 5개 이하이면 분포를 숨긴다(Baymard).
- [ ] **COPY** 항목별 집계 막대(예: 사이즈 "잘 맞아요 68% · 커요 22% · 작아요 10%"). 막대 척도로 보여 준다(Baymard 핏 집계).
- [ ] **ADAPT** 사진 리뷰를 가로 스트립으로 모아 보여 준다. 탭하면 사진 뷰어가 열리고 해당 리뷰로 이동할 수 있다.
- [ ] **ADAPT** AI 요약(무신사)은 리뷰가 충분히 쌓인 뒤에 도입한다. 지금은 항목별 집계가 그 역할을 한다.

**목록 영역**
- [ ] **ADAPT** 정렬: 추천순(도움돼요와 최신성 가중, 기본) / 최신순 / 별점 높은순 / **별점 낮은순**(Baymard: 사용자는 부정 리뷰를 찾는다).
- [ ] **ADAPT** 필터: 사진 리뷰만 / 별점 / **내 체형과 비슷한**(29CM "체형별", 무신사 키·몸무게 필터를 변형) / 컬러·사이즈 옵션.
- [ ] **COPY** 리뷰 한 건의 구성: 닉네임(아이디는 마스킹, 29CM) · 날짜 "2026.11.26" · 별점 · 항목 칩 · 본문(4줄까지 보이고 "더보기") · 사진 썸네일 · **"도움돼요 N"** · "⋯" 메뉴(신고, 이 사용자 숨기기).
- [ ] **ADAPT** 신고 흐름:
  - 사유를 하나 고른다: 스팸·홍보 / 상품과 무관 / 욕설·비방 / 개인정보 노출 / 허위 정보 / 기타(입력)
  - 접수되면 토스트를 띄우고, 신고자 화면에서는 그 리뷰를 바로 접는다.
  - 리뷰 영역 위에 "운영 정책" 링크를 둔다(29CM).
- [ ] **COPY** 내 리뷰:
  - 목록 맨 위에 "내 리뷰"로 고정한다.
  - "⋯ → 수정 / 삭제". 수정한 리뷰에는 "수정됨" 표시를 붙이고, 삭제 전에는 확인 다이얼로그를 띄운다.
  - 마이 탭에 "내 리뷰" 모아보기를 둔다.
- [ ] **ADAPT** 빈 상태 문구: "아직 리뷰가 없어요. 이 아이템을 가지고 계신가요?"와 [첫 리뷰 남기기] 버튼(29CM 문구를 변형).
- [ ] **AVOID** 부정 리뷰를 숨기거나 뒤로 미는 것(Baymard DTC). 비노출 기준은 운영 정책에 공개된 사유로만 한정한다.
- [ ] **COPY** 리뷰에 포인트나 이벤트 같은 보상을 주게 되면, 보상 리뷰라는 사실을 리뷰 단위로 표시한다(공정위 지침 보도).

---

## 6. 비주얼 언어 (타이포 조합, 대문자 자간, 선 두께, 간격 리듬, 모션)

### 6.1 관찰·출처

- **SSENSE** [관찰] CSS https://www.ssense.com/_next/static/immutable/chunks/2y77odl0ye_7w.css, HTML https://www.ssense.com/en-us/women
  - **서체**: 전용 서체 Favorit(`FavoritSSENSE_Regular`, `FavoritSSENSE_Inter`)를 **weight 400 하나만** 불러온다. 굵기 대신 크기와 대소문자로 위계를 만든다.
    - 출처: Dinamo가 2017년에 의뢰받아 만든 "a font in two weights with corresponding Italics" https://www.abcdinamo.com/projects/ssense
  - **한글 폴백**: `"Apple SD Gothic Neo", "Malgun Gothic", "Noto Sans KR", "Noto Sans CJK KR", "Nanum Gothic"`
  - **크기**: 목록 카드 11px/15px(브랜드는 대문자, 자간 0). 15px/20px 구간이 있고, 스타일시트 전체로는 9·11·13·15·16px를 쓴다. 자간(letter-spacing) 유틸리티는 쓰지 않는다.
  - **간격·선·모션**: 간격 단위 5px, 테두리 1px, 전환 0.1~0.5s. `prefers-reduced-motion`은 찾지 못했다.
- **Cartier** [관찰] https://www.cartier.com/on/demandware.static/Sites-CartierUS-Site/-/en_US/v1797829488105/css/global.css
  - **서체 조합**: 세리프 **"Fancy Cut"**(`Fancy Cut, Almarai, Times, serif`, 22개 규칙)과 산세리프 **"Brilliant Cut"**(`Brilliant Cut, Almarai, Helvetica, Arial, sans-serif`, 8개 규칙). 우리와 같은 세리프 디스플레이 + 산세리프 조합이다.
  - **크기**: 0.75rem / 0.875rem / 1rem(12 / 14 / 16px)이 대부분이고, 헤드라인은 1.125~2.5rem이다.
  - **자간**: 대부분 0 또는 0.5px(0.025rem)다. 대문자 탭 버튼은 **12px / line-height 18px / 자간 0.8px(약 0.067em) / weight 400**이고, 탭 내비 항목은 14px 대문자다.
  - **모션**: 전환 시간은 **0.3s가 가장 많고**(129회), 그다음이 1s(72회), 0.2s(38회)다. 탭에는 `cubic-bezier(.4,.9,.3,1.25)`를 쓴다.
  - **선**: 테두리는 `1px solid`. `prefers-reduced-motion`은 이 파일에서 찾지 못했다.
- **NN/g** [출처] 2022-06-26
  - "the entire site used light gray all-caps text"를 사용성 문제로 지적했다.
  - 시각적 실험은 런웨이 페이지 같은 장식 영역에서 하라고 권한다.
  - "Don't forget about loading performance"
- **Apple HIG Typography** [출처] https://developer.apple.com/design/human-interface-guidelines/typography
  - iOS 기본 17pt, **최소 11pt**
  - "If you use a custom font with a thin weight, aim for larger than the recommended sizes"
  - "In general, avoid light font weights" (Ultralight, Thin, Light를 피하라)
- **현재 코드** [레포] `web/css/app.css`
  - 서체: Cormorant Garamond 400/500/600과 italic, Jost 300/400/500, Pretendard 300/400/500/600
  - font-size: 9.5px(2회), 10px(5회), 10.5px(11회), 11px(5회), 11.5px(12회), 12px(10회) …
  - letter-spacing .14~.22em(.16em 7회, .2em 3회). 버튼 라벨은 11.5px, .2em, 대문자.
  - 아이콘 stroke-width 1.2, 카드 이미지 5:6
  - `color: var(--gold)` 7회, `prefers-reduced-motion` 규칙 1개

### 6.2 MAISON NOTE 체크리스트

**타이포 역할 분리** [권고]

| 역할 | 서체·굵기 | 크기/행간 | 자간 | 비고 |
|---|---|---|---|---|
| Display (영문 섹션 타이틀, 에디터 노트 인용, 브랜드 페이지 헤더) | Cormorant Garamond 500~600 | 24~34px / 1.15 | 0 ~ -0.01em | **영문 전용**. 한글 헤드라인은 Pretendard 600으로 |
| Label (영문 대문자 라벨, 카드 브랜드명, 버튼) | Jost 400~500 | 11~12px / 1.35 | **0.06~0.12em** | Cartier 관찰값 약 0.067em. 현재 .2em은 짧은 히어로 라벨에만 |
| Body (한글 본문) | Pretendard 400 | 14~15px / 1.6 | 0 | 보조 텍스트 13px, **최소 12px** |
| Price·Number | Pretendard 500, `tabular-nums` | 14~16px | 0 | 숫자 폭을 고정해 흔들림 방지 |

- [ ] **ADAPT** 14px 미만 글자에는 Pretendard 300과 Jost 300을 쓰지 않는다(HIG: light weight 회피, 얇은 서체는 더 크게).
- [ ] **AVOID** 9.5~10.5px 텍스트([레포]). HIG 최소치 11pt보다 작고, 한글은 획이 많아 12px 이상을 권고한다. 배지 숫자(9px)도 11px 이상으로 올린다.
- [ ] **AVOID** 한글에 넓은 자간을 주는 것. 트래킹은 영문 대문자 라벨에만 준다.
- [ ] **ADAPT** 선: 구분선은 1px `--line`, 강조선은 1px `--gold-line`. 0.5px 헤어라인은 장식용으로만 쓴다. 아이콘 stroke는 22~24px 크기에서 1.25~1.5px로 한다(현재 1.2는 작은 크기에서 흐려질 수 있다는 [권고]).
- [ ] **ADAPT** 간격: 4px 기반 스케일(4/8/12/16/24/32/48)을 쓴다. 그리드 gap은 가로 10~12px, 세로 24px. 섹션 사이는 48px로 띄워 리듬을 만든다(SSENSE 5px 단위를 참고).
- [ ] **ADAPT** 모션:
  - 마이크로 인터랙션(하트, 칩, 토글)은 150~200ms, 시트·페이지 전환은 250~300ms(Cartier 최다값 0.3s). ease-out 계열을 쓴다.
  - **오버슈트(바운스)는 지양한다**. Cartier 탭의 `1.25` 오버슈트 커브는 차용하지 않는다. 명품관 톤에는 절제된 움직임이 맞다는 [권고]다.
  - "동작 줄이기"가 켜져 있으면 페이드만 남긴다.
- [ ] **ADAPT** **금색 사용 규칙**. 아래 대비값은 우리가 WCAG 공식으로 직접 계산했다.

| 토큰 | 값 | bg #FBF9F4 | paper #FFF | cream #F5F1E8 | gold-wash #F6F0E3 | 판정 |
|---|---|---|---|---|---|---|
| `--gold` | #B39462 | 2.72 | 2.87 | 2.54 | 2.52 | 텍스트(4.5:1)와 의미 있는 아이콘·경계(3:1) 모두 **불가**. 장식선과 배경 워시에만 |
| `--gold-deep` | #8A6A35 | 4.76 | 5.01 | **4.44** | **4.41** | bg와 paper 위 본문은 통과. cream과 gold-wash 위 작은 글자는 미달 |
| `--ink-3` | #776E62 | 4.76 | 5.01 | **4.45** | **4.41** | 같음 |
| 제안 텍스트 금색 | **#836430** | 5.21 | 5.48 | 4.86 | 4.83 | 네 배경 모두에서 4.5:1 통과 |
| 제안 UI 금색 | **#A38552** | 3.31 | 3.48 | 3.09 | 3.06 | 아이콘·선택 테두리 3:1 통과(텍스트에는 불가) |

---

## 7. 접근성과 편의 기본기 (대기업 앱이 놓치지 않는 것)

### 7.1 관찰·출처

- **WCAG 2.2 SC 2.5.8 Target Size (Minimum), AA** [출처] https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html
  - "at least 24 by 24 CSS pixels". 예외: 간격, 동등 기능, 인라인, 브라우저 기본 컨트롤, 필수
- **WCAG 2.2 SC 1.4.11 Non-text Contrast, AA** [출처] https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html
  - UI 구성요소 경계(다른 시각 단서가 없을 때), 포커스 표시, 의미 있는 아이콘은 3:1 이상. 비활성 컨트롤은 예외.
- **Apple HIG Accessibility** [출처] https://developer.apple.com/design/human-interface-guidelines/accessibility (Apple 문서의 JSON 데이터로 열람)
  - iOS·iPadOS 컨트롤 기본 **44×44pt**, 최소 **28×28pt**
  - 명도 대비: 17pt 이하 **4.5:1**, 18pt 이상 **3:1**
  - "give people the option to enlarge text by at least 200 percent"(Dynamic Type)
  - Reduce Motion이 켜져 있으면 자동·반복 애니메이션과 줌 등을 줄여야 한다.
- **Android** [출처] https://developer.android.com/guide/topics/ui/accessibility/apps
  - 터치 타깃 "at least 48dpx48dp"
  - 18sp 미만 텍스트(굵은 글씨는 14sp 미만) 4.5:1, 그 외 3:1
  - 모든 UI 요소에 목적을 설명하는 contentDescription을 달고, 장식 요소는 접근성 트리에서 숨긴다.
- **Baymard** [출처]
  - 필터 탭 타깃은 44×44pt(Apple HIG 인용).
  - 목록 복귀 위치와 필터 상태를 유지하라(3장).
  - [검색발췌] https://baymard.com/blog/mobile-desktop-quick-views: 사용자는 오버레이·퀵뷰가 Back으로 닫힐 거라고 기대한다.
- **상태 문구 사례** [관찰]
  - BV: "Loading . . .", "An error has occurred, please try again.", "BACK TO TOP"
  - The Row: "Skip to content"
  - SSENSE: 사이즈별 재고 "Sold Out", "Only 1 remaining"
  - Cartier: "Unavailable online", "NOTIFY ME WHEN AVAILABLE"
  - 29CM: 빈 리뷰 상태 문구
- **한국 표준** [검색발췌] KWCAG 2.2(KS X OT0003:2022)는 4원칙, 14지침, 33개 검사항목으로 구성된다. 원문은 확인하지 못했다.
- **현재 코드** [레포]
  - 44pt 통과: `.icon-btn` 44×44px, `.btn` 최소 높이 48px
  - 44pt 미달: `.chip` 높이 34px, `.btn.sm` 36px, `.wish` 40×40px

### 7.2 MAISON NOTE 체크리스트

- [ ] **COPY** 모든 탭 가능한 요소의 히트 영역을 44×44pt 이상으로 한다. 칩(34px)과 하트(40px)는 보이는 크기는 그대로 두고 패딩이나 의사 요소로 터치 영역만 넓힌다. 인접 타깃 사이는 최소 8px 띄운다.
- [ ] **COPY** 대비: 본문 4.5:1 이상. 아이콘, 입력 테두리, 선택 상태처럼 경계 외 단서가 없는 경우는 3:1 이상(6장 금색 규칙).
  - 선택된 칩은 색만으로 구분하지 않는다. 채움, 체크 아이콘, 굵기 중 두 가지 이상을 함께 바꾼다.
- [ ] **COPY** 글자 확대: rem 단위와 Dynamic Type·시스템 글꼴 크기에 대응한다. 200%에서는 카드 2열을 1열로 바꾸고, 가격·버튼 라벨은 말줄임 대신 줄바꿈한다.
- [ ] **COPY** 뒤로가기:
  - 시트, 모달, 전체 화면 갤러리는 Back(Android 하드웨어·제스처, iOS 엣지 스와이프)으로 닫힌다.
  - 목록 복귀 시 위치와 필터를 유지한다.
  - 딥링크로 들어온 PDP에서 Back을 누르면 앱이 꺼지지 않고 홈으로 간다.
- [ ] **COPY** 로딩:
  - 카드 비율과 같은 스켈레톤을 써서 레이아웃이 튀지 않게 한다.
  - 300ms 안에 끝나는 요청은 스피너를 생략한다.
  - 이미지는 배경색 플레이스홀더를 먼저 보인 뒤 페이드인한다.
- [ ] **COPY** 빈 상태(화면마다 문구와 다음 행동을 함께):
  - 위시: "마음에 드는 아이템에 ♡를 눌러 모아보세요"와 추천 목록
  - 검색 0건: 철자 제안, 필터 해제, 인기 브랜드
  - 리뷰 0건: 5장 참조
- [ ] **COPY** 오류: 인라인으로 원인(네트워크 / 서버)과 [다시 시도]를 보여 준다. 오프라인이면 상단 배너를 띄우고, 작성 중인 리뷰는 보존한다.
- [ ] **COPY** 스크린리더:
  - 이미지 대체텍스트: "브랜드 상품명, 컬러"
  - 하트: 눌림 상태와 "위시에 추가 / 위시에서 제거"
  - 별점: "5점 만점에 4.5점, 리뷰 23개"
  - 시트 하단 버튼: "N개 상품 보기"를 읽어 준다.
  - 장식선과 장식 아이콘은 숨긴다.
- [ ] **COPY** 키보드·포커스(웹 프로토타입): 포커스 링은 3:1 이상으로 하고, 첫머리에 "본문 바로가기" 링크를 둔다(The Row "Skip to content").
- [ ] **COPY** 모션 감소 설정을 존중하고, 자동 재생 영상이나 자동 슬라이드에는 일시정지 수단을 둔다.
- [ ] **ADAPT** 국내 출시를 생각하면 KWCAG 2.2 검사항목으로 자체 점검한다(원문 확인 필요).

---

## 8. 접근하지 못한 것과 한계

| 대상 | 상태 | 대응 |
|---|---|---|
| NET-A-PORTER (목록, 도움말), MR PORTER | HTTP 403 | 검색엔진에 노출된 PDP 텍스트로 섹션명만 확인([검색발췌]). App Store와 기사 일부 |
| Farfetch (목록) | HTTP 403 | PDP 섹션명은 [검색발췌]로만 |
| Mytheresa (목록, PDP) | 봇 확인 페이지("Reference CPR") | 사이즈 가이드 페이지는 열람 성공([출처]), App Store 설명 |
| Hermès, Chanel, Dior | HTTP 403 | 대체 출처 없음. 세 브랜드는 본 문서에서 관찰 근거 없음 |
| W컨셉 (PDP, FAQ) | HTTP 403 | 기사([출처])와 FAQ 검색 발췌 |
| 무신사 (PDP) | HTTP 403. 리뷰 페이지는 제목만 렌더링 | 카테고리 목록은 열람 성공, 리뷰는 기사·뉴스룸 발췌 |
| 29CM (카테고리 목록) | JS 렌더링으로 필터·카드 미노출 | 홈과 PDP 3개는 열람 성공 |
| SSENSE | 필터 패싯명, PDP 가격, 관련 상품은 JS 렌더링 | 정렬 라벨과 카드 HTML·CSS는 확인 |
| Bottega Veneta, 29CM의 CSS | HTML 직접 다운로드 시 403 | 타이포·간격 수치 미수집(SSENSE와 Cartier만 수치 확보) |
| 무신사 뉴스룸 2021 기사 | 보도자료 목록으로 리다이렉트(삭제) | 검색 발췌로만 인용 |
| web.archive.org, 요즘IT(yozm.wishket.com) | 도구 접근 불가 / 405 | 미사용 |
| 모든 앱(하단 탭바, 제스처, 모션) | 앱 미설치, 스크린샷 미검토 | App Store 설명과 기사 기반. **앱 탭바 구성은 직접 확인하지 못했다** |
| Baymard 상세 가이드라인 | 유료(Premium) | 공개 기사만 사용 |

- 차단된 사이트를 User-Agent 위장이나 우회 경로로 다시 시도하지 않았다.
- 서버 텍스트에 아이콘이 나오지 않는 한계 때문에 "별점·하트·신고 버튼 없음"류의 관찰은 SSENSE 카드를 빼면 확정이 아니다.
- 모든 관찰은 2026-12-21 시점이며, 사이트는 수시로 바뀐다.

---

## 9. 출처 목록

**직접 관찰 (2026-12-21)**
- SSENSE 목록: https://www.ssense.com/en-us/women/clothing
- SSENSE HTML·CSS: https://www.ssense.com/en-us/women, https://www.ssense.com/_next/static/immutable/chunks/2y77odl0ye_7w.css
- SSENSE PDP: https://www.ssense.com/en-us/women/product/abra/brown-mini-aviator-leather-jacket/321560364, https://www.ssense.com/en-us/women/product/mfpen/black-conventional-coat/19471161
- SSENSE 상품 정보 안내: https://www.ssense.com/en-sg/customer-service/product-info
- Bottega Veneta 목록·PDP: https://www.bottegaveneta.com/en-us/women/bags, https://www.bottegaveneta.com/en-us/baby-campana-radar-A005PEV0HW06306.html
- Cartier 목록·PDP·CSS: https://www.cartier.com/en-us/jewelry/rings/, https://www.cartier.com/en-us/jewelry/rings/love/love-unlimited-ring-6-diamonds-CRB4250100.html, https://www.cartier.com/on/demandware.static/Sites-CartierUS-Site/-/en_US/v1797829488105/css/global.css
- The Row: https://www.therow.com/, https://www.therow.com/collections/women-handbags
- Mytheresa 사이즈 가이드: https://www.mytheresa.com/sg/en/customer-care/sizes
- 29CM: https://www.29cm.co.kr/, https://www.29cm.co.kr/product/catalog/4390145, https://www.29cm.co.kr/product/catalog/3584109, https://www.29cm.co.kr/product/catalog/4401961
- 무신사 카테고리: https://www.musinsa.com/category/108/goods?gf=A
- App Store:
  - 무신사 https://apps.apple.com/kr/app/id1003139529
  - Mytheresa https://apps.apple.com/us/app/id484615570
  - SSENSE https://apps.apple.com/us/app/-/id1418754101

**리서치·가이드라인**
- Baymard:
  - https://baymard.com/blog/how-to-design-applied-filters
  - https://baymard.com/learn/ecommerce-filter-ui
  - https://baymard.com/blog/return-same-place
  - https://baymard.com/blog/sort-by-customer-ratings
  - https://baymard.com/blog/user-ratings-distribution-summary
  - https://baymard.com/blog/apparel-provide-aggregate-fit-subscore-in-reviews
  - https://baymard.com/blog/user-reviews-dtc
- Nielsen Norman Group:
  - https://www.nngroup.com/articles/luxury-principles-ecommerce-design/
  - https://www.nngroup.com/articles/luxury-terrible-ecommerce/
- Apple HIG:
  - https://developer.apple.com/design/human-interface-guidelines/accessibility
  - https://developer.apple.com/design/human-interface-guidelines/typography
  - https://developer.apple.com/design/human-interface-guidelines/tab-bars
- Android: https://developer.android.com/guide/topics/ui/accessibility/apps
- W3C:
  - https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html
  - https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html
- Dinamo (SSENSE 서체): https://www.abcdinamo.com/projects/ssense

**기사**
- 무신사 UI 개편 (designcompass, 2024-08-26): https://designcompass.org/2024/08/26/musinsa-ui-update/
- 무신사 후기 개편 (데일리안, 2024-07-22): https://www.dailian.co.kr/news/view/1385775
- 패션 플랫폼 후기 비교 (데일리안, 2021-05-24): https://www.dailian.co.kr/news/view/993513/
- 무신사 AI 후기 요약 (한국경제, 2026-02-12): https://www.hankyung.com/article/202602120608g
- W컨셉 앱 개편 (비즈워치, 2025-04-23): https://news.bizwatch.co.kr/article/consumer/2025/04/22/0042
- 명품 가격 인상 (뉴시스, 2026-01-13): https://www.newsis.com/view/NISX20260113_0003474757
- 공정위 추천·보증 안내 (아주경제, 2025-12-02): https://www.ajunews.com/view/20251202085042877

**검색 발췌만 확인 (원문 미열람)**
- NET-A-PORTER PDP 섹션명: https://www.net-a-porter.com/en-us/shop/product/violante-nessi/clothing/blouses/vittoria-cropped-silk-tweed-top/46376663162891211
- Farfetch PDP 섹션명: https://www.farfetch.com/uk/shopping/men/patagonia-straight-hem-fleece-gilet-item-22948584.aspx
- W컨셉 리뷰 FAQ: https://www.wconcept.co.kr/CustomerCenter/Faq/3
- 무신사 뉴스룸 2021: newsroom.musinsa.com/newsroom-menu/2021-0823-02, 2021-0924-02 (현재 리다이렉트)
- Baymard 변형 묶기·스와치: https://baymard.com/blog/combine-variations-one-list-item, https://baymard.com/blog/mobile-interactive-color-swatches
- Baymard 퀵뷰와 Back: https://baymard.com/blog/mobile-desktop-quick-views
- KWCAG 2.2 구조
