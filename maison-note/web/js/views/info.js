// Information pages: about, price policy, index policy, review guide, photo/logo credits, open-source licenses.
import { topbar, empty, shots, sa } from '../comp.js';
import { esc } from '../ui.js';
import { OFFICIAL, PRICE_NOTE, INDEX_NOTE, INDEX_HOW, PRODUCTS, BRANDS, TAX } from '../data.js';
import { TREND } from '../editorial.js';
import { brandsOf } from '../engine.js';
import { PHOTOS, LOGOS, LOOKS } from '../media.js';
import { openPopup, adBanner } from '../ads.js';
import { AGE_HOW } from '../age.js';

const ext = (href, text) => (href ? `<a href="${esc(href)}" data-ext>${esc(text)}</a>` : esc(text));
function creditsBody() {
  const BR = new Map(BRANDS.map((b) => [b.id, b]));
  const photos = PRODUCTS.filter((p) => PHOTOS[p.id]).flatMap((p) => shots(p).map((c) => `<li><b>${esc(BR.get(p.b).n)} ${esc(p.k)}${c.v ? ` (${esc(c.v)})` : ''}</b>${c.t ? `“${esc(c.t)}” · ` : ''}${esc(c.a)} · ${ext(c.u, c.l)} · ${ext(c.s, c.met ? '메트로폴리탄 미술관 원본' : '위키미디어 공용 원본')} · ${esc(c.ch)}${sa(c)}</li>`)).join('');
  const looks = LOOKS.map((c) => `<li><b>${esc(c.v)}</b>${c.a ? `${esc(c.a)} · ` : ''}${ext(c.u, c.l)} · ${ext(c.s, '원본')} · ${esc(c.ch)}</li>`).join('');
  const logos = BRANDS.filter((b) => LOGOS[b.id]).map((b) => `<li><b>${esc(b.n)}</b>${ext(LOGOS[b.id].s, '위키미디어 공용 원본')}${LOGOS[b.id].l ? ` · ${esc(LOGOS[b.id].l)}` : ''}</li>`).join('');
  return `
    ${OFFICIAL ? '<p>브랜드 공식 사이트에서 바로 불러오는 사진은 이 목록에 없어요. 상품 화면의 사진 위 버튼이 그 공식 페이지로 연결돼요. 아래는 앱 안에 담은 사진이에요.</p>' : ''}
    <p>앱에 담은 상품 사진은 ${Object.values(PHOTOS).some((c) => c.met) ? '위키미디어 공용과 메트로폴리탄 미술관 오픈 액세스' : '위키미디어 공용'}에서 자유 이용이 허락된 사진(CC0, 퍼블릭 도메인, CC BY, CC BY-SA)만 골라 썼어요. 비영리 전용(NC)이나 변경 금지(ND) 조건의 사진은 쓰지 않아요.</p>
    <ul><li>사진은 같은 모델의 다른 색상·사이즈·연식일 수 있어요. 정확한 사양은 브랜드 공식 채널에서 확인해 주세요.</li>
    <li>배경을 지우거나 잘라서 쓴 사진은 그 사실을 함께 적었어요. CC BY-SA 사진을 고친 이미지는 같은 CC BY-SA 조건으로 제공돼요.</li>
    <li>사진 속 브랜드의 상표권은 각 브랜드에 있어요. 메종 노트는 브랜드와 제휴 관계가 없어요.</li></ul>
    <h3>상품 사진 (${PRODUCTS.filter((p) => PHOTOS[p.id]).length})</h3><ul class="credits">${photos}</ul>
    ${LOOKS.length ? `<h3>착용 사진 (${LOOKS.length})</h3><p>종류별로 입고 드는 모습을 보여 주는 사진이에요. 상업적으로 써도 되는 무료 사진이고, 특정 브랜드의 상품이 아니에요. 얼굴이 나오지 않게 잘라서 써요.</p><ul class="credits">${looks}</ul>` : ''}
    <h3>브랜드 로고 (${BRANDS.filter((b) => LOGOS[b.id]).length})</h3>
    <p>위키미디어 공용에 퍼블릭 도메인(단순한 글자·도형 로고라 저작권 보호 대상이 아님)이나 CC0로 올라온 파일이에요. 상표권은 각 브랜드에 있고, 브랜드를 알아보게 하는 용도로만 써요.</p><ul class="credits">${logos}</ul>
    <h3>메종 노트 워드마크</h3>
    <p>MAISON NOTE 워드마크와 MN 모노그램은 Bodoni Moda와 함렛(Hahmlet) 글꼴(둘 다 SIL Open Font License 1.1)의 글자 윤곽에서 출발해 O 모양, T와 E를 잇는 합자, 획 굵기와 자간을 직접 다시 그린 그림이에요.</p>`;
}

const nFx = () => PRODUCTS.filter((p) => p.fx).length; const nOwn = () => PRODUCTS.length - nFx();
let made = null; // the numbers in the texts are those of the whole catalogue: written when a page is first asked for
const pages = () => made ||= ({
  about: ['메종 노트 소개', `
    <p>메종 노트는 명품을 처음 알아보는 사람을 위한 큐레이션 앱이에요. 브랜드 ${BRANDS.length}개와 상품 ${PRODUCTS.length.toLocaleString('ko-KR')}개를 종류, 나이대, 무드, 상황, 가격대, 트렌드 같은 기준으로 나눠서 비교하기 쉽게 정리했어요.</p>
    <h3>정보를 모으는 방법</h3>
    <ul><li>상품과 브랜드 정보는 브랜드 공식 홈페이지와 공개 자료에서 확인하고, 상품 화면 아래에 출처를 적어요.</li><li>상품은 두 가지예요. ${nOwn().toLocaleString('ko-KR')}개에는 메종 노트의 설명과 무드, 상황을 함께 적었고, 나머지 ${nFx().toLocaleString('ko-KR')}개는 브랜드가 밝힌 이름, 소재, 크기, 가격 같은 사실만 적었어요.</li><li>나이대, 무드, 상황, 급 구분은 메종 노트의 의견이에요. 브랜드가 정한 분류가 아니에요. <a href="#/info/age">추천 연령 기준</a></li><li>'에디터 추천순'은 메종 노트가 매긴 추천 점수 순서예요. 사진이 있는 상품에는 15점, 정가를 확인한 상품에는 5점을 더해요. 사실만 적은 상품에는 점수가 없어서, 그 뒤에 브랜드가 번갈아 나오게 놓아요. 광고나 판매량은 넣지 않아요.</li><li>모든 명품 브랜드와 상품을 담은 목록은 아니에요. 브랜드마다 여러 종류가 보이도록 일부만 골랐어요. 전체 상품은 공식 사이트에서 볼 수 있어요.</li></ul>
    <h3>하지 않는 것</h3>
    <ul><li>상품을 직접 판매하지 않아요.</li><li>판매량 순위를 만들지 않아요. 인덱스와 테마는 메종 노트 자체 기준이에요.</li><li>브랜드와 제휴하거나 브랜드를 대리하지 않아요. 각 상표권은 해당 브랜드에 있어요.</li></ul>
    <h3>술과 자동차</h3>
    <p>주류와 자동차는 어떤 물건인지 알려 주려고만 실었어요. 술을 파는 곳이나 중고차를 파는 곳으로 연결하지 않고, 술 광고를 받지 않아요. 술은 19세 이상만 살 수 있어요.</p>
    <h3>사진과 로고</h3>
    <p>자유 이용이 허락된 공개 사진이 있으면 출처와 함께 먼저 써요.${OFFICIAL ? ' 없으면 브랜드 공식 상품 페이지가 공유용으로 내놓은 이미지를 그 사이트에서 바로 불러와 보여 주고, 그 페이지로 연결해요. 이 이미지는 복사하거나 저장하지 않고, 권리는 각 브랜드에 있어요.' : ''} 둘 다 없는 상품에는 브랜드 로고를 보여 줘요. 사진은 같은 모델의 다른 색상·연식일 수 있으니 정확한 모양과 색은 브랜드 공식 채널에서 확인해 주세요. 브랜드 로고는 브랜드를 알아보게 하는 용도로만 쓰고, 상표권은 각 브랜드에 있어요. <a href="#/info/credits">사진·로고 출처 보기</a></p>
    <h3>분류와 순서</h3>
    <ul><li>나이대 구분은 메종 노트의 제안이에요. 출발점으로만 봐 주세요.</li><li>테마는 분류 조건으로 묶었고, 트렌드는 기사와 리포트로 정리했어요. 판매량 순위가 아니에요.</li><li>가격대 그림에는 정가를 확인한 상품만 들어 있어요.</li><li>연대별 목록은 출처에서 등장 연도를 확인한 상품만 세었어요.</li></ul>
    <h3>지금 살 수 있는지</h3>
    <ul><li>'공식 사이트에 있음'은 확인한 날 공식 사이트에 정가와 함께 올라 있었다는 뜻이에요. 재고가 있다는 뜻은 아니에요.</li><li>확인하지 못한 상품은 상품 화면 맨 아래 '출처와 안내'에 그렇게 적어요.</li><li>단종 연도와 한정 수량은 출처에서 확인한 것만 적었어요. 단종과 판매 종료는 새 제품 기준이고, 중고 판매처는 연결하지 않아요.</li></ul>
    <h3>후기</h3>
    <p>'좋다는 점'과 '아쉽다는 점'은 매체의 사용기와 판매처 구매자 후기를 읽고 짧게 정리한 글이에요. 원문은 그 아래 매체 이름을 누르면 열려요. 별점은 확인한 날 판매처에 표시된 구매자 평균이에요.</p>
    <h3>브랜드와의 관계</h3>
    <p>메종 노트는 어느 브랜드의 공식 앱도 아니고, 제휴나 후원 관계가 없어요. 이름과 로고의 권리는 각 권리자에게 있고, 브랜드를 구분해 알리려고만 써요. 매장 가격은 여기 적힌 정가와 다를 수 있어요.</p>
    <h3>링크와 광고</h3>
    <p>공식 홈페이지와 판매처 링크는 정보를 확인하는 길이에요. 자세한 내용은 <a href="#/info/links">링크 안내</a>와 <a href="#/info/ads">광고 원칙</a>에 적었어요.</p>`],
  grade: ['등급 기준', `
    <h3>브랜드 등급</h3>
    <p>브랜드를 가격으로 네 단계로 나눴어요. 브랜드나 협회가 정한 공식 등급이 아니고, 품질이나 가치를 매긴 점수도 아니에요.</p>
    <ul>${TAX.tier.map((t) => `<li><b>${esc(t.label)}</b> ${esc(brandsOf(t.id).slice(0, 6).map((b) => b.k).join(', '))}</li>`).join('')}</ul>
    <ul><li>먼저 메종 노트가 브랜드를 하이엔드, 럭셔리, 프리미엄으로 나눴어요.</li>
    <li>그다음 가장 잘 알려진 분야(샤넬이면 가방)의 상품을 모든 브랜드의 같은 분야 상품과 가격순으로 견줘서, 가운데 값이 위에서 45% 안이면 한 단계 올리고 럭셔리 가운데 아래 15%에 들면 한 단계 내렸어요.</li>
    <li>'가방 가격대 상위 3%' 같은 표시가 그 가운데 값의 위치예요. 정가를 확인한 상품만 계산하고, 그런 상품이 3개보다 적으면 계산하지 않아요.</li></ul>
    <h3>모델 급</h3>
    <p>모델 급은 '이 모델이 가방이면 가방, 시계면 시계 전체에서 어느 정도 가격대인가'를 보여 주는 구분이에요. 브랜드가 정한 공식 등급이 아니고, 품질 점수도 아니에요.</p>
    <ul>${TAX.grade.map((g) => `<li><b>${esc(g.label)}</b> ${esc(g.hint)}</li>`).join('')}</ul>
    <h3>계산하는 방법</h3>
    <ul><li>메종 노트에 있는 모든 브랜드의 상품을 가방, 의류, 신발 같은 카테고리별로 모아 가격 순서로 세워요.</li>
    <li>숄더백이나 로퍼처럼 더 좁은 종류 안에서 몇 번째인지는 상품 화면에 따로 적어요.</li>
    <li>정가를 확인한 상품만 계산해요. 확인하지 못한 상품에는 급을 매기지 않아요.</li></ul>
    <h3>브랜드 안 위치</h3>
    <p>입문, 스테디, 상위 라인은 그 브랜드 안에서 어떤 자리인지를 나타내요. 같은 상위 라인이라도 브랜드에 따라 가격은 크게 달라요.</p>`],
  age: ['추천 연령 기준', `
    <p>추천 연령은 모든 상품에 같은 규칙을 써서 정해요. 브랜드가 정한 나이가 아니고, 다른 나이대가 쓰면 안 된다는 뜻도 아니에요.</p>
    <ul>${AGE_HOW.map(([k, v]) => `<li><b>${esc(k)}</b> ${esc(v)}</li>`).join('')}</ul>
    <h3>브랜드 나이대</h3>
    <p>브랜드 화면의 나이대는 그 브랜드 상품의 가운데 가격과 무드에 같은 규칙을 쓴 결과예요.</p>`],
  links: ['링크 안내', `
    <p>메종 노트는 상품을 팔지 않아요. 사고 싶은 상품은 링크로 이어지는 공식 사이트나 판매처에서 직접 확인하고 구매해 주세요.</p>
    <ul><li><b>공식</b> 브랜드가 운영하는 사이트예요. 정가, 색상, 재고는 여기가 가장 정확해요.</li>
    <li><b>검색</b> 브랜드 공식 사이트 안에서만 상품 이름을 찾는 검색 결과예요.</li>
    <li><b>판매처</b> 상품 정보를 확인한 백화점이나 편집숍의 상품 페이지예요. 해외 판매처는 가격, 배송비, 관세, 반품 조건이 국내와 달라요.</li>
    <li><b>자료</b> 기사, 백과사전, 시계 전문 매체처럼 사실을 확인하려고 읽은 페이지예요. 판매처가 아니에요.</li></ul>
    <h3>공식 사진</h3>
    <p>브랜드가 찍은 공식 사진은 저작권이 브랜드에 있어서, 허락 없이 앱에 옮기지 않아요. ${OFFICIAL ? '메신저의 링크 미리보기처럼, 공식 상품 페이지가 공유용으로 내놓은 이미지를 그 사이트에서 바로 불러와 보여 주고 공식 페이지로 연결해요. 이때 휴대폰은 그 브랜드의 사진 서버에 접속해요. 쿠키는 쓰지 않고, 어느 화면에서 왔는지도 알리지 않아요. 브랜드가 원하지 않으면 바로 내려요.' : '대신 공식 상품 페이지로 바로 가는 링크를 달아서 여러 각도와 색상을 거기서 볼 수 있게 했어요.'}</p>
    <h3>제휴 링크</h3>
    <p>지금은 제휴 링크가 하나도 없어요. 나중에 구매가 이루어지면 메종 노트가 수수료를 받는 링크를 넣게 되면, 그 링크 바로 위에 '광고 · 이 링크로 사면 메종 노트가 수수료를 받습니다'라고 적을게요.</p>
    <h3>바깥 페이지에 대해</h3>
    <p>링크로 열리는 페이지의 내용, 거래, 배송, 환불은 그 사이트의 책임과 약관을 따라요. 개인 간 거래나 정품 확인이 안 되는 판매처는 링크하지 않아요.</p>`],
  ads: ['광고 원칙', `
    <p>메종 노트는 광고로 운영할 계획이에요. 광고는 아래 원칙을 지켜요.</p>
    <ul><li>모든 광고에 '광고'라고 적어요.</li>
    <li>추천 목록, 인덱스, 테마, 급에는 광고를 섞지 않아요. 돈을 받고 순서를 바꾸지 않아요.</li>
    <li>배너는 화면 사이에 한 칸, 넓은 화면에서는 옆에 놓아요. 글과 버튼을 가리지 않아요.</li>
    <li>팝업은 하루에 한 번, 상품을 몇 개 둘러본 뒤 홈에서만 보여요. 닫기 버튼은 팝업과 함께 나오고 한 번 누르면 바로 닫혀요. 7일 동안 보지 않을 수도 있어요.</li>
    <li>지금 버전은 광고를 위해 어떤 정보도 모으거나 보내지 않아요. 인터넷은 브랜드 공식 이미지를 불러올 때만 써요.</li></ul>
    <h3>지금 보이는 광고</h3>
    <p>아직 실제 광고주는 없어요. '광고 예시'라고 적힌 칸은 자리를 보여 주기 위한 견본이에요.</p>
    ${adBanner('home', true)}
    <p><button class="btn ghost block" data-pop>팝업 예시 보기</button></p>`],
  price: ['가격 표기 기준', `
    <p>${esc(PRICE_NOTE)}</p>
    <ul><li>국내 정가(원화)를 먼저 적어요. 찾지 못하면 브랜드 해외 공식 사이트의 정가를 확인한 날 환율로 바꿔 '약 327만원'처럼 적고, 그 나라 돈으로 된 원래 가격을 옆에 적어요. 세금과 배송비는 빠져 있어요.</li>
    <li>'검색 결과 기준'이라고 적힌 가격은 공식 사이트 페이지를 소개한 검색 결과에서 읽은 값이에요. 지금 가격과 다를 수 있어요.</li>
    <li><span>상품 옆에는 정가만 적어요.</span> <span>할인은 세일 화면에 따로 모으고, 리셀가는 다루지 않아요.</span></li>
    <li>상품 화면의 정가 기록은 언론이 보도한 한국 정가예요. 줄마다 날짜와 기사 링크가 있고, 보도되지 않은 변동은 빠져 있을 수 있어요.</li>
    <li>나라별 정가는 브랜드의 나라별 공식 홈페이지에서 같은 제품 번호를 찾아 읽은 값이에요. 세일 중인 페이지는 뺐어요.</li>
    <li>확인한 가격에는 확인 날짜와 출처를 함께 적어요. 확인한 지 90일이 지나면 오래된 가격이라고 알려 드려요. 확인하지 못하면 '가격 미확인'이라고 적어요. 일부 상품에는 메종 노트가 어림한 넓은 참고 범위를 작게 덧붙이고, 순위나 가격 검색에는 쓰지 않아요.</li>
    <li>명품 정가는 1년에도 여러 번 바뀔 수 있어요. 구매 전에는 매장이나 공식 홈페이지에서 꼭 확인해 주세요.</li></ul>`],
  sale: ['세일 정보 기준', `
    <p>세일은 날짜와 출처가 있는 것만 적어요. 다음 세일을 예상해서 적지 않아요.</p>
    <ul><li><b>지금 세일하는 쇼핑몰</b> 쇼핑몰의 세일 화면을 직접 열어 확인한 곳이에요. 확인한 지 7일이 지나면 자동으로 사라져요.</li>
    <li><b>브랜드별 시즌오프</b> 백화점과 언론이 알린 시작일이에요. 2022년부터의 보도를 모았고, 보도가 없었던 해는 비어 있어요. 세일을 하지 않았다는 뜻은 아니에요.</li>
    <li><b>할인율</b> 보도나 세일 화면에 적힌 그대로예요. 상품마다 다르고, 대표 가방처럼 빠지는 상품이 있어요.</li>
    <li>수수료를 받는 링크는 없어요. 생기면 그 링크에 '광고'라고 적을게요.</li></ul>`],
  tax: ['세금 계산 방법', `
    <p>해외에서 산 물건을 한국으로 들여올 때 내는 세금을 일반 세율로 어림해요. 실제 세액은 세관이 정해요.</p>
    <h3>순서</h3>
    <ul><li><b>관세</b> 상품 가격과 배송비를 더한 금액에 매겨요. 가방, 지갑, 시계, 주얼리는 8%, 의류와 신발은 13%로 계산해요.</li>
    <li><b>개별소비세</b> 가방과 시계는 200만원, 주얼리는 500만원을 넘는 부분의 20%예요.</li>
    <li><b>교육세</b> 개별소비세의 30%예요.</li>
    <li><b>부가세</b> 위 금액을 모두 더한 값의 10%예요.</li></ul>
    <h3>세금이 없는 경우</h3>
    <ul><li>직접 쓸 물건은 150달러까지, 미국에서 보낸 것은 200달러까지 세금이 없어요. 넘으면 넘은 만큼이 아니라 전체 금액에 매겨요.</li>
    <li>미국 달러로 적은 가격은 미국에서 보낸 것으로 봐요.</li>
    <li>여행에서 직접 들고 오면 1인당 800달러까지 면세예요. 이 계산에는 넣지 않았어요.</li></ul>
    <h3>달라질 수 있는 것</h3>
    <ul><li>유럽연합, 영국, 미국에서 만든 물건은 원산지를 증명하면 관세가 없어질 수 있어요.</li>
    <li>우편이나 특송으로 들어오면 여러 세금을 하나로 합친 간이세율을 쓰기도 해요.</li>
    <li>세관은 주마다 정하는 환율을 써요. 여기서는 유럽중앙은행의 기준 환율을 써요.</li>
    <li>모피, 자동차, 술, 식품은 세율이 따로 있고 향수와 화장품은 자료마다 세율이 달라 계산하지 않아요.</li></ul>
    <h3>근거</h3>
    <nav class="menu">${[['관세청 해외직구 세액 조회', 'https://www.customs.go.kr/kcs/ad/tax/BuyTaxCalculation.do?mi=2853'], ['관세청 여행자 휴대품 세액 조회', 'https://www.customs.go.kr/kcs/ad/tax/ItemTaxCalculation.do?mi=2854'], ['정책브리핑, 해외직구 면세 한도', 'https://m.korea.kr/news/policyNewsView.do?newsId=148957712'], ['한미 FTA 관세율표(기본세율)', 'https://ustr.gov/sites/default/files/uploads/agreements/fta/korus/asset_upload_file786_12756.pdf'], ['유럽중앙은행 기준 환율', 'https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html']].map(([t, u]) => `<a href="${u}" data-ext>${t}</a>`).join('')}</nav>`],
  index: ['인덱스·테마 선정 기준', `
    <p>${esc(INDEX_NOTE)}</p>
    <ul>${INDEX_HOW.map(([k, t]) => `<li><b>${k}</b> ${t}</li>`).join('')}
    <li><b>테마</b> 브랜드 안 위치, 상황, 무드, 로고 노출도, 가격대 같은 분류 조건으로 상품을 묶어요. 테마 화면에서 조건을 확인할 수 있어요.</li>
    <li><b>브랜드 안 위치</b> 입문·스테디·상위 라인은 가격과 하우스 안에서의 위치를 보고 메종 노트가 정한 구분이에요.</li></ul>`],
  trend: ['트렌드 정리 기준', `
    <p>트렌드와 화제의 제품은 언론 기사, 패션위크 리포트, 검색 플랫폼의 공개 리포트에 나온 내용만 정리해요. 모든 항목에 매체 이름, 날짜, 원문 링크를 달아요.</p>
    <ul><li>마지막으로 확인한 날은 ${esc(String(TREND.checked || '').replace(/-/g, '.'))}이에요.</li>
    <li>메종 노트가 판매량이나 검색량을 직접 집계하지 않아요. 순위가 나오면 원문 리포트의 순위예요.</li>
    <li>트렌드에 붙은 상품 목록은 기사에 나온 상품과, 같은 조건에 맞는 상품을 메종 노트가 함께 묶은 거예요.</li></ul>`],
  guide: ['후기 운영 원칙', `
    <ul><li>직접 보거나 써 본 경험을 바탕으로 적어 주세요. '보유'와 '관심'을 구분해서 표시해요.</li>
    <li>링크, 이메일, 전화번호, 사고파는 글과 흔한 욕설은 등록할 때 걸러요. 모든 표현을 걸러 내지는 못해요.</li>
    <li>보고 싶지 않은 후기는 숨길 수 있어요. 이 기기에서만 숨겨지고, 언제든 다시 볼 수 있어요.</li>
    <li>지금 버전에서는 후기가 이 기기에만 저장되고 다른 사람에게 보이지 않아요.</li></ul>`],
  talk: ['커뮤니티 이용 규칙', `
    <p>명품을 고르고 쓰는 이야기를 편하게 나누는 곳이에요.</p>
    <ul><li>사고파는 글, 연락처, 외부 링크는 올릴 수 없어요.</li>
    <li>가품이나 가품 판매처 이야기는 올릴 수 없어요.</li>
    <li>욕설, 차별, 다른 사람을 깎아내리는 글은 올릴 수 없어요.</li>
    <li>매장 직원이나 다른 손님의 얼굴과 이름을 적지 말아 주세요.</li>
    <li>브랜드에서 돈이나 상품을 받고 쓴 글은 첫 줄에 적어 주세요.</li></ul>
    <h2>지금 버전</h2>
    <p>시험판에는 서버가 없어서 글, 댓글, 투표가 이 기기에만 저장돼요. 투표 결과도 내 선택만 보여요. ‘예시’라고 적힌 글은 화면을 보여 주려고 편집부가 쓴 글이에요.</p>
    <h2>정식판에서 더해질 것</h2>
    <p>로그인 없이 쓰는 방식으로 준비하고 있어요. 신고 접수와 처리, 이용자 차단, 운영자 검토가 갖춰진 뒤에 글을 서로 볼 수 있게 열어요.</p>`],
  credits: ['사진·로고 출처', creditsBody()],
  licenses: ['오픈소스 라이선스', `
    <p>이 앱은 아래 글꼴을 SIL Open Font License 1.1에 따라 포함하고 있어요. 앱에서 쓰는 글자만 남긴 파일이라 이름을 MN으로 바꿔 담았어요.</p>
    <div data-lic></div>`],
});

const LICENSES = [
  ['SUIT', 'Copyright (c) 2022, SUNN (http://sun.fo/suit), with Reserved Font Name SUIT.', 'assets/fonts/OFL-SUIT.txt'],
  ['Pretendard', 'Copyright (c) 2021 Kil Hyung-jin, with Reserved Font Name Pretendard.', 'assets/fonts/OFL-Pretendard.txt'],
  ['브랜드 이름 글꼴 10종', 'Bodoni Moda, Cinzel, Cormorant Garamond, Inter Tight, Jost, Libre Baskerville, Libre Caslon Text, Pinyon Script, Tenor Sans, UnifrakturCook. Copyright The Project Authors.', 'assets/fonts/OFL-names.txt'],
];

export default function info(ctx) {
  const page = Object.prototype.hasOwnProperty.call(pages(), ctx.params[0]) ? pages()[ctx.params[0]] : null; // not 'constructor' etc.
  if (!page) return { html: `${topbar({ back: true, title: '안내' })}${empty('찾는 안내 페이지가 없어요.', { action: '<a class="btn sm" href="#/settings">설정으로 가기</a>' })}`, title: '안내' };
  const [title, body] = page;
  const html = `${topbar({ back: true, title })}<article class="doc">${body}</article>`;
  const mount = ctx.params[0] === 'ads' ? (root) => { root.querySelector('[data-pop]')?.addEventListener('click', () => openPopup()); }
    : ctx.params[0] !== 'licenses' ? null : (root) => {
    const box = root.querySelector('[data-lic]');
    box.innerHTML = LICENSES.map(([n, c], i) => `<details class="lic" data-i="${i}"><summary><b>${esc(n)}</b><span class="meta">${esc(c)}</span></summary><pre>불러오는 중…</pre></details>`).join('');
    box.addEventListener('toggle', async (e) => {
      const d = e.target;
      if (!d.open || d.dataset.loaded) return;
      d.dataset.loaded = '1';
      const pre = d.querySelector('pre');
      try {
        const r = await fetch(LICENSES[+d.dataset.i][2]);
        pre.textContent = r.ok ? await r.text() : '라이선스 파일을 불러오지 못했어요.';
      } catch { pre.textContent = '라이선스 파일을 불러오지 못했어요.'; }
    }, true);
  };
  return { html, mount, title };
}
