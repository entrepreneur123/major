# 공식 사이트에서 사실만 모으는 도구 (0.8.0)

브랜드가 직접 운영하는 사이트의 상품 정보를 천천히 읽어 이름, 정가, 소재, 크기, 색 이름만 뽑습니다. 설명 문장은 옮기지 않습니다. 정가를 다시 확인하거나 상품을 늘릴 때 씁니다.

작업 폴더는 `.work/`(커밋 안 됨)입니다. 스크립트는 그 폴더에서 돌리도록 되어 있어서, 새 컴퓨터에서는 먼저 복사합니다.

```bash
mkdir -p .work/dic && cp tools/data/collect/*.py .work/
for i in 1 2 3; do cp tools/data/collect/words$i.tsv .work/dic/out$i.tsv; done
```

| 순서 | 파일 | 하는 일 |
|---|---|---|
| 0 | `fetch.py`, `rob.py` | 페이지를 읽습니다. `robots.txt`를 지키고, 한 사이트에 한 번에 하나씩, 403·429가 나오면 그 사이트를 그만둡니다 |
| 1 | `smap.py` | 사이트가 스스로 알려 준 사이트맵에서 상품 주소를 찾습니다 |
| 2 | `parse2.py` | 저장한 상품 페이지에서 구조화 데이터와 본문을 뽑습니다 |
| 3 | `mk.py`, `pick2.py`, `pick3.py`, `cls.py`, `listp.py` | 브랜드마다 일부(60개 이하, 55% 이하)만 고르고, 종류를 나누고, 할인가 대신 원래 정가를 찾습니다 |
| 4 | `slug.py` | 자동 접속을 막는 하우스는 사이트맵에 적힌 이름과 소재만 씁니다(가격과 사진 없음) |
| 5 | `fin.py`, `final.py`, `names.py` | 소재를 정확한 말로 바꾸고(인조 가죽, 도금, 혼방), 한국어 이름을 만들어 `fx*.products.jsonl`을 씁니다 |
| 6 | `imgs2.py`, `pick4.py` | 미리보기 사진의 크기와 배경을 재고 `tools/photos/official.json`에 넣습니다 |
| 검사 | `aud2.py`, `verb.py`, `prver.py` | 상품의 숫자·소재, 브랜드 소개의 숫자, 정가가 원문 페이지에 정말 있는지 다시 열어 대조합니다 |

그다음 `node tools/data/lang.cjs build`, `node tools/data/catalog.cjs build`, `node tools/photos/official.cjs` 순서로 만듭니다. `price_brief.md`는 정가를 찾는 도우미에게 준 작업 지침입니다.

자동차, 주류, 미식, 카메라, 악기, 주방, 오디오(`car`, `drink`, `taste`)는 공식 페이지와 기사에서 사람이 하듯 하나씩 찾아 적었고, 형식만 `conv4.py`로 바꿨습니다. 지금은 그 `jsonl` 파일이 원본이니 직접 고칩니다.

## 읽기 전에: 약관

`tools/data/info/rights.jsonl`에 브랜드 666곳의 공식 사이트가 무엇을 허락하는지 적혀 있습니다(2026-12-24).

| 칸 | 뜻 |
|---|---|
| `photo` | `ban` 허락 없이 사진을 쓰지 못함, `reserved` 권리 보유라고만 적음, `silent` 사진 이야기 없음, `unknown` 못 읽음 |
| `robot`, `link` | 자동 수집, 상품 페이지 링크에 대한 답 |
| `q`, `qr`, `terms` | 약관 문장 그대로, 그 주소 |
| `ask` | 약관에 적힌 연락처(침해 신고 전용 주소일 수도 있음) |
| `read` | `no`이면 이 폴더의 모든 도구가 찾아가지 않습니다(`closed.py`)(약관이 금지했거나, 403·429·robots.txt로 거절). `unknown`은 약관을 읽고 나서 정합니다 |

새 브랜드를 넣거나 `unknown`인 곳을 읽으려면 약관을 먼저 읽고 한 줄을 적습니다. 약관 문장은 바꾸지 않고 옮깁니다. 여러 AI가 나누어 읽을 때도 한 사이트에는 한 번에 하나씩만 묻고, 옮긴 문장이 원문에 있는지 프로그램으로 대조합니다.

## 0.9.0에서 더한 것

| 파일 | 하는 일 |
|---|---|
| `icons_conv.py`, `icons_merge.py` | 큰 하우스(공식 사이트가 자동 접속을 막는 곳). 도우미가 웹 검색으로 찾은 줄을, **그 도우미가 받은 검색 결과 글과 다시 견줍니다**. 주소가 결과에 없거나, 가격·크기·색·소재가 그 상품 옆에 적혀 있지 않으면 버립니다. 지침은 `docs/briefs/icons.md`, `icons_missing.md` |
| `inch.py` | 인치와 온스를 센티미터와 밀리리터로 |
| `cars.py`, `cars_pages.py`, `cars_pictures.py`, `licences.py` | 자동차: 위키데이터와 위키백과 표의 숫자, 위키미디어 공용 사진과 라이선스 |
| `kindfix.py` | 이름과 다른 종류로 들어간 상품을 고친 기록(`zzkind.patches.jsonl`을 만듦). 이제는 `tools/data/kinds.mjs`가 만들 때마다 검사합니다 |
| `daily.mjs` | 일상어로 검색했을 때 그 종류의 상품이 다 나오는지 |
| `pick5.py` | 상품마다 대표 사진과 착용 사진 고르기 |

## 0.9.1에서 더한 것

검색으로 모은 제품은 사진이 없었습니다. 그래서 그 제품의 **공식 페이지를 직접 한 번씩** 읽었습니다(허용하는 사이트만, `robots.txt` 지킴, 403·429에서 멈춤).

| 파일 | 하는 일 |
|---|---|
| `official_pages.py` | 사진이 없는 제품의 공식 페이지에서 대표 사진 주소와 정가를 읽습니다. 막는 사이트는 `ogic_block.json`에 적고 다시 가지 않습니다 |
| `official_pictures.py` | 로고·공통 배너·다른 제품으로 넘어간 페이지를 빼고 사진 후보를 만듭니다. 페이지 제목이 제품 이름과 겹치지 않으면 쓰지 않습니다 |
| `price_official.py`, `price_pages.py`, `price_visible.py` | 우리 가격과 공식 페이지의 가격을 견줍니다. 할인 중이면 화면에 적힌 **할인 전 정가**를 씁니다. 확실하지 않으면 비워 둡니다. 결과는 `zzpage.patches.jsonl` |
| `thumbs.py`, `tsheet.py` | 고른 사진을 한 장에 모아 눈으로 확인합니다. 틀린 것은 `pic_drop.json`에 적습니다 |
| `newaudit.py`, `nhaudit.py` | 새 제품이 기존 제품과 겹치는지, 이름과 소재·색·성별이 서로 맞는지 |
| `houses/` | 새 하우스의 공식 스토어(`probe`, `pull`)와 제품 페이지(`smap`, `crawl`)를 읽어 `nh*.products.jsonl`을 만듭니다. 런웨이 착장은 `looks*.py`. 손으로 고친 것은 `nhfix.py`에 모았습니다 |

### 큰 하우스의 공식 페이지 (`big/`)

`urls`는 사이트가 스스로 알려 준 사이트맵에서만 얻습니다. 한 하우스에서 일부만 고르고, 페이지마다 이름·정가·소재·크기·무브먼트 같은 사실만 읽습니다.

| 파일 | 하는 일 |
|---|---|
| `big/smap*.py`, `pick.py`, `crawl.py` | 사이트맵 → 고를 주소 → 페이지 읽기(`robots.txt` 지킴, 한 사이트에 한 번에 하나, 403·429에서 멈춤) |
| `big/prep.py` | 하우스마다 다른 표를 같은 칸으로. 할인 중이면 할인 전 정가만 |
| `big/py/` | 종류·착용자·한국어 이름·중복 정리. 손으로 고친 것은 `ohfix.py`에 모았습니다. 순서는 `big/run.sh` |
| `iccand.py`, `tmpl.py` | 사진 후보. **파일 이름에 그 제품 번호가 있으면 그 사진을 먼저** 씁니다(같은 페이지의 다른 색·다른 금속 사진을 막음) |

`big2/`는 같은 순서를 하우스 37곳에 한 번 더 돌린 것입니다(`ow*.products.jsonl`). 하우스마다 표가 달라 `prep.py`만 새로 썼고, 사진과 소재를 눈으로 훑고 고친 것은 `fix.txt`에 적었습니다.

`big3/`는 하우스 45곳을 더 돌린 것입니다(`ox*.products.jsonl`, 1,272개). `prep.py`의 `chrome()`이 그 하우스의 여러 페이지에 똑같이 나오는 사진(메뉴, 광고, 추천 상품)을 후보에서 뺍니다. `py/post.py`는 이 묶음에서만 틀리게 읽힌 소재와 색을 고칩니다.

### 넣은 뒤에 하는 대조 (`checks/`)

| 파일 | 하는 일 |
|---|---|
| `curask.py` → `taxfix.py` → `taxcmp.py` → `pricefix.py` | 상점마다 **기본 통화**를 묻고, 공개 상품 목록의 정가를 받아 우리 값과 견줍니다. 해외 방문자에게 부가세를 빼고 보여 주는 상점(락앤코, 애스프리, 제프리 파커, 개릭, 로렌치 밀라노)과 통화 이름이 틀린 것을 고쳐 `zzzprice.patches.jsonl`에 적습니다 |
| `gcheck.py`, `gpatch.py` | 하우스 페이지에 적힌 "for woman", "men's", 사이즈표, 제품 번호로 착용자를 다시 봅니다(`zzzgender.patches.jsonl`). 회사 소개 글("men and women who shaped history")은 증거로 치지 않습니다 |
| `merge.py`, `shared.py` | 같은 사진·같은 주소를 쓰는 상품 쌍을 찾아 하나로 합칩니다(`zzzmerge.patches.jsonl`). 우리 설명이 있는 쪽, 한국 정가가 있는 쪽을 남깁니다 |
| `pic_item.json`, `pic_move.json` | 다른 물건이 찍힌 사진을 상품별로 빼고, 합친 상품의 사진을 옮깁니다(`pick5.py`가 읽음) |

### 예전 이름과 종류 다시 보기 (`recheck/`)

기계로 만든 한국어 이름 약 18,500개를 영어 이름, 주소, 사진 종류와 다시 견줬습니다. 고친 것은 `zzname2.patches.jsonl`(이름과 종류), 뺀 것(부품·시향지·목록 페이지)은 원본에서 지웠습니다. 지침은 `recheck/brief.md`.

## 0.10.0에서 더한 것: 정가 기록, 나라별 정가, 세일

자료는 `tools/data/info/`에 있습니다. 고친 뒤 `node tools/data/info.mjs build`를 돌리면 `web/js/market.js`가 됩니다.

| 파일 | 내용 | 채우는 법 |
|---|---|---|
| `history.jsonl` | 언론이 보도한 한국 정가 변동. 줄마다 기사, 날짜, **기사 원문 문장(`q`)** | 기사를 열어 이름, 크기, 소재, 금액을 원문과 맞춘 것만 손으로 적습니다 |
| `countries.jsonl` | 같은 제품 번호의 한국·미국·프랑스·일본 정가 | `info.mjs items` → `countries.py` → `countries.py pick`. 세일 중인 페이지와 값이 너무 벌어진 것은 빠집니다 |
| `sales.json` | 브랜드나 백화점이 직접 알린 다음 시즌오프의 시작일, 시즌오프를 하지 않는 하우스 | 공지 원문. 날짜가 적힌 것만. 앱에는 45일 전부터 시작 14일 뒤까지만 나옵니다 |
| `reduced.jsonl` | 지금 할인하는 상품: 정가, 할인가, 통화, 남은 사이즈, 읽은 날 | 아래 0.14.0. **적어도 7일에 한 번** 다시 읽습니다. 안 읽으면 앱에서 저절로 사라집니다 |
| `rates.json` | 유럽중앙은행 기준 환율 | 손으로 바꾸고 날짜를 적습니다 |

셀린느, 생 로랑, 디올, 구찌, 불가리, 돌체앤가바나 일본은 403으로 막아 나라별 정가를 모으지 않았습니다.

## 0.13.0에서 더한 것 (`famous/`)

| 파일 | 하는 일 |
|---|---|
| `famous/scout4.py`, `map4.py`, `peek4.py`, `ck.py` | 아직 읽지 않은 하우스의 첫 화면과 사이트맵이 평범한 요청에 답하는지 한 번씩 봅니다. `ck.py`는 쿠키를 기억하는 읽기(오메가, 그라프는 쿠키가 없으면 같은 자리로 되돌립니다) |
| `famous/kr_op.py` | 답한 하우스의 상품 화면을 한 번에 한 쪽씩 읽습니다 |
| `famous/kr_open.py` | 그 가운데 한국어 사이트와 스위스 시계 → `kr_conv.py`가 함께 `ko`로 만듭니다 |
| `famous/pages_shop.py` | 영어 사이트의 화면 → 스토어 목록과 같은 모양 |
| `famous/shopus_get.py`, `shopus_kr.py`, `shopus_en.py` | 공식 스토어 90여 곳의 전체 목록, 한국 원화 가격(`?country=KR`), 영어 이름 |
| `famous/shopus_conv.py` | 위의 둘 → `so.products.jsonl`, `zzsso.patches.jsonl`. `shopkr_conv.py`를 불러 다른 점만 바꿉니다 |
| `famous/gal.py`, `views3.py` | 상품 화면의 갤러리 전체와 몽블랑의 가격 |
| `famous/chop_us.py` | 쇼파드 미국 화면의 가격. 화면 속 상품 기록의 품번이 주소의 품번과 같을 때만 |
| `famous/nopic_get.py`, `np_conv.py` | 사진이 없는 상품의 원래 화면을 다시 읽어, 이름이 맞고 그 상품만의 사진일 때 붙입니다 |
| `famous/autokind.py`, `kindman.py` | 만들기 검사가 짚은 "이름과 종류가 다른" 상품을 고칩니다(`so_kinds.json`, `ko_kinds.json`) |
| `famous/level_get.py`, `level_page.py`, `level_rows.py` | 레벨슈즈(정식 취급점)의 목록과 상품 화면 → 스토어 목록과 같은 모양. 목록 주소마다 처음 100개까지만 나오므로 하위 분류로 나눠 읽고, 남은 것은 상품 화면을 읽습니다. 아동·중고·값이 자릿수째 틀린 것은 뺍니다 |
| `famous/bloom_get.py`, `bloom_rows.py`, `notes_ko.py` | 블루밍데일스 UAE의 상품 화면. `UAE-Regular-Prices`만 정가로 씁니다. 향조는 모든 낱말을 우리말로 옮길 수 있을 때만 |
| `famous/zegna_us.py` | 제냐 미국 화면의 가격. 주소의 번호와 사진 이름의 품번이 모두 같을 때만 |
| `famous/samecode.py`, `samepic.py`(`samepic_yes.txt`) | 같은 품번 또는 같은 대표 사진·같은 이름·같은 가격으로 두 번 들어온 상품을 하나로 합침(내보낸 쪽은 `level.json`의 `items`) |
| `famous/fix12.py` | 이름과 분류가 어긋난 상품을 하나씩 보고 적은 수정 목록 → `zzzfix.patches.jsonl` |
| `famous/norm.py`, `prune.py` | 글꼴에 없는 글자, 눈에 안 보이는 띄어쓰기, 중간에서 잘린 이름 고치기. 더는 없는 상품의 수정 지우기 |
| `famous/final.sh` | 변환 → 조립 → 사진 고르기 → 겹친 상품 정리 → 다시 조립까지 한 번에 |
| `famous/kword.py`, `sk_words.tsv` | 이름에 남은 외국어 낱말의 우리말 표기, 롤렉스·튜더 번호의 대문자 |
| `famous/verify_so.py` | `so`의 모든 가격, 통화, 재고, 숫자를 원본과 따로 대조합니다 |

- 아쿠아주라는 화면 속 자료의 가격이 낡아 있어 화면에 보이는 가격(세일이면 할인 전)을 씁니다. 처치스는 다른 언어 화면이 섞여 유로 금액에 달러 표시가 붙은 것이 있어 통화가 USD로 적힌 것만 씁니다.
- 한 상품에 변형이 24개를 넘으면 뒤의 변형은 받지 않았으므로 사이즈 재고를 적지 않습니다.
- 할인 중이면 할인 전 가격을 씁니다. 랑방은 화면의 가격이 정가이고 자료 속 가격이 할인가입니다.

## 0.12.0에서 더한 것 (`famous/`)

순서는 0.9.3과 같습니다: 읽기 → 바꾸기 → 원본과 대조 → 사진 재기 → 고르기 → 만들기. 만든 뒤에는 `info.mjs build`와 `sizes.mjs build`도 돌립니다.

| 파일 | 하는 일 |
|---|---|
| `famous/shopkr.py`, `shopkr_get.py` | 우리가 다루는 브랜드의 공식 온라인 스토어 가운데 한국 원화 가격을 보여 주는 곳을 찾고, 그 상품 목록을 받습니다(30곳) |
| `famous/shopkr_conv.py`(+`final_part.py`, `lat.py`, `sk_words.tsv`) | 그 목록 → `sk.products.jsonl`, `zzssk.patches.jsonl`. 할인 중이면 할인 전 가격, 할인가만 보이면 가격을 넣지 않습니다. 한 스토어 상품의 62%, 브랜드마다 정한 수를 넘기지 않습니다 |
| `famous/kr_new.py` → `kr_more.py` | 끌로에, 알라이아, 막스마라, 아크네 스튜디오, 스텔라 매카트니, 골든구스, 바카라, 랑에 운트 죄네, 로저드뷔의 한국 사이트와 로에베 → `kr_conv.py`가 함께 `ko`로 만듭니다 |
| `famous/skfix.py`, `sk_kinds.json` | 만들기 검사가 "이름과 종류가 다르다"고 한 것을 고친 기록 |
| `famous/verify_ko.py`, `verify_sk.py` | 바꾸기와 따로, 가격·소재 비율·치수·재고·시즌이 읽어 둔 원본에 정말 있는지 전부 대조합니다. 0건이어야 넣습니다 |
| `famous/srcpics.py` | 공식 페이지를 이미 읽었는데 사진이 없는 상품에 그 페이지의 상품 사진을 붙입니다 |
| `famous/latfix.py` | 한 하우스 안에서 영문과 한글로 섞여 있던 이름을 한글로 통일합니다 → `zzsla.patches.jsonl` |
| `famous/again.sh` | 바꾸기 셋과 검사를 한 번에 |

- 바꾸는 도구는 `.work/cur_base.jsonl`(이번에 더하는 것을 뺀 목록)과 비교합니다. 자기가 넣은 것과 비교하면 가격 수정이 사라집니다.
- 이름 속 외국어는 `sk_words.tsv`(사람이 적은 것)를 먼저 보고, 없으면 `words*.tsv`를 봅니다.
- 로에베는 가격이 페이지에 없고 사진 서버는 403으로 거부합니다. 우회하지 않습니다. 이름만 있는 새 상품은 넣지 않고, 이미 있던 상품의 소재만 채웁니다.

## 0.9.3에서 더한 것 (`famous/`, `shops/`, `big4/`)

유명한 하우스를 하우스의 한국 공식 사이트에서 직접 읽습니다. 순서는 읽기 → 바꾸기 → 사진 재기(`imgs3.py`) → 고르기(`pick5.py`) → 만들기입니다.

| 파일 | 하는 일 |
|---|---|
| `famous/kr_map.py` | 하우스가 공개한 사이트맵에서 한국어 상품 주소를 모읍니다 |
| `famous/kr_get.py` → `kr_conv.py`(+`kr_en.py`, `ksub.py`, `tb_names.tsv`) | 티파니, 버버리, 발렌티노, IWC 등 21곳 → `ko.products.jsonl`, `zzsko.patches.jsonl` |
| `famous/kr_big.py` → `big_conv.py` | 까르띠에, 반클리프, 롤렉스, 튜더, 프라다, 미우미우, 보테가, 발렌시아가, 맥퀸, 브리오니 등. 사이트맵이 없으면 분류 화면을 따라가며 주소를 모읍니다 → `kb.products.jsonl`, `zzskb.patches.jsonl` |
| `famous/kr_second.py`, `kr_again.py` | 우리가 이미 갖고 있던 상품의 공식 페이지, 그리고 처음에 메뉴 사진에 밀려 빠졌던 다른 각도 사진 |
| `famous/giv_ko.py` | 지방시(영어 페이지)의 이름을 "이름 + 소재 + 종류 + 디테일"로 나눠 한국어로 옮깁니다. 모르는 말이 하나라도 있으면 넣지 않습니다 |
| `famous/verify_kb.py` | 바꾸기와 따로, 새 상품의 가격과 숫자가 읽어 둔 페이지에 정말 적혀 있는지 전부 대조합니다. 0건이 나와야 넣습니다 |
| `famous/chanel_*.py`, `chl.py` | 샤넬 한국 공식 사이트 → `lx.products.jsonl`, `zzslx.patches.jsonl` |
| `famous/chrome_*.py` | 크롬하츠 공식몰과 잡지 기사 → `lxch.products.jsonl` |
| `famous/patek_*.py` | 파텍 필립 전체 제원과 한국 가격 → `pk.products.jsonl`, `zzpk.patches.jsonl` |
| `famous/rich.py`, `richmap.py`, `rich_conv.py`, `chaumet_js.py` | 페이지가 따로 불러오는 한국 가격 → `zzrp.patches.jsonl` |
| `famous/p2http.py`, `p2.cjs`, `price_conv.py` | 가격이 비어 있는 상품의 공식 페이지를 다시 읽어 정가를 채움 → `zzpv.patches.jsonl` |
| `shops/picks.py`, `famous/shops.py`, `best.py`, `icons.mjs` | '신상'과 'BEST'에 쓸 자료 → `picks.json` |
| `shops/sib_pick.py`, `famous/sib.py` | 사진이 없는 상품에 같은 모델의 다른 소재 사진 짝짓기 → `sib.json` |
| `big4/` | 12월 신상(`oy*`). `big3/`와 같은 순서 |
| `checks/wornfix.py`, `tagsex.py`, `kindfix27.py` | 착용 사진, 성별, 종류를 고친 기록 |

- `big_conv.py`는 `.work/cur0.jsonl`(kb와 zzskb를 뺀 목록)과 비교합니다. 자기가 넣은 것과 비교하면 수정이 사라집니다.
- 수정 파일은 이름 순서로 덮어씁니다. 한국 공식 가격(`zzs*`)이 해외 가격(`zzpv`, `zzpage`)보다 나중에 와야 합니다.
- 사진 주소는 `tools/photos/slim.cjs`가 화면 크기에 맞는 주소로 바꿉니다(샤넬 671KB → 10KB, 보테가 1MB → 24KB).

읽는 규칙은 같습니다: `robots.txt`를 지키고, 한 사이트에 한 번에 한 쪽, 403·429에서 멈추고, 설명 문장은 옮기지 않습니다.

## 0.14.0에서 더한 것: 지금 할인하는 상품

브랜드가 직접 운영하는 공식 온라인몰만 읽습니다. 한 곳에 한 번에 하나씩 묻고, robots.txt를 지키고, 403이나 429가 오면 멈춥니다. 초대 손님용 세일 페이지는 열지 않습니다. 시간 제한(초)을 주면 그만큼만 읽고 다음에 이어서 읽습니다.

| 순서 | 도구 | 하는 일 |
|---|---|---|
| 1 | `node tools/data/info.mjs items .work/items.json` | 우리 상품의 주소와 정가를 꺼냅니다 |
| 2 | `sale_items.py` | 공식 스토어의 공개 상품 자료에서 할인 중인 것을 찾습니다 |
| 3 | `sale_check.py` | 찾은 상품을 한 번 더 읽어 통화와 가격을 확인합니다 |
| 4 | `sale_houses.py` | 하우스 한국 사이트의 세일 목록(마르니, 질 샌더, 베르사체, 끌로에, 발렌티노, 막스마라, 스텔라 매카트니, 아크네 스튜디오) |
| 4-2 | `sale_houses.py` 한 번 더 | `.work/sale/house`를 다른 이름으로 옮기고 다시 읽어 값이 같은지 견줍니다. 시간 제한은 400초쯤(막스마라가 가장 깁니다). 돌릴 때마다 처음부터 읽습니다 |
| 5 | `kr_price.py`, `kr_price.py parse` | 해외 가격만 알던 상품의 한국 페이지를 읽습니다. 해외 사이트의 할인가가 정가로 적힌 것을 여기서 잡습니다 |
| 6 | `sale_pick.py --fix` | 규칙에 맞는 것만 `reduced.jsonl`에 쓰고, 틀린 정가는 `zzzsale.patches.jsonl`로 고칩니다 |
| 7 | `sale_new.py`, `sale_pics.py`, `sale_pics.py --write` | 우리 목록에 없던 세일 상품을 새로 넣고 사진 주소를 확인합니다 |
| 8 | `catalog.cjs build` → `photos/official.cjs` → `info.mjs build` → `sizes.mjs build` | 만든 뒤 1번부터 6번을 한 번 더 돌리면 바뀌는 것이 없어야 합니다 |
| 가끔 | `pics_again.py <브랜드>` | 가게가 사진을 새로 올려 주소가 바뀌었을 때, 상품 자료에서 지금 주소를 다시 읽어 같은 이름의 사진만 바꿉니다(2026-12-24 톰 포드 147장). 그 뒤 `catalog.cjs build`, `official.cjs`, `info.mjs build`, `sizes.mjs build` |

- 상품은 주소나 제품 번호로만 맞춥니다. 이름이 비슷한 것은 맞추지 않습니다.
- **종료일**은 `tools/data/info/ends.jsonl`에 따로 적습니다(`sale_pick.py`가 `reduced.jsonl`을 새로 쓰기 때문). 판매처 문장에 날짜가 분명하고, 그 문장이 어느 상품에 해당하는지도 분명할 때만 적습니다. 2026-12-24에 세일 상품이 있는 공식 온라인몰 74곳의 335쪽을 읽었고, 조건에 맞는 곳은 KEF와 오모로비차 두 곳이었습니다. 날짜가 지나면 앱에서 저절로 사라집니다.
- 들어가는 조건: 두 번 읽어 같고, 정가가 우리 기록과 같고, 재고가 있고, 할인율이 9.5–95%.
- 정가를 손대는 파일은 이름순으로 뒤에 오는 것이 이깁니다. 그래서 `zzzsale`이 `zzssk`보다 뒤에 있어야 합니다.
