// Information pages: about, price policy, index policy, review guide, photo/logo credits, open-source licenses.
import { topbar, empty, shots, sa } from '../comp.js';
import { esc } from '../ui.js';
import { PRICE_NOTE, INDEX_NOTE, PRODUCTS, BRANDS, TAX } from '../data.js';
import { TREND } from '../editorial.js';
import { PHOTOS, LOGOS, LOOKS } from '../media.js';
import { openPopup, adBanner } from '../ads.js';

const ext = (href, text) => (href ? `<a href="${esc(href)}" data-ext>${esc(text)}</a>` : esc(text));
function creditsBody() {
  const BR = new Map(BRANDS.map((b) => [b.id, b]));
  const photos = PRODUCTS.filter((p) => PHOTOS[p.id]).flatMap((p) => shots(p).map((c) => `<li><b>${esc(BR.get(p.b).n)} ${esc(p.k)}${c.v ? ` (${esc(c.v)})` : ''}</b>${c.t ? `“${esc(c.t)}” · ` : ''}${esc(c.a)} · ${ext(c.u, c.l)} · ${ext(c.s, c.met ? '메트로폴리탄 미술관 원본' : '위키미디어 공용 원본')} · ${esc(c.ch)}${sa(c)}</li>`)).join('');
  const looks = LOOKS.map((c) => `<li><b>${esc(c.v)}</b>${c.a ? `${esc(c.a)} · ` : ''}${ext(c.u, c.l)} · ${ext(c.s, '원본')} · ${esc(c.ch)}</li>`).join('');
  const logos = BRANDS.filter((b) => LOGOS[b.id]).map((b) => `<li><b>${esc(b.n)}</b>${ext(LOGOS[b.id].s, '위키미디어 공용 원본')}${LOGOS[b.id].l ? ` · ${esc(LOGOS[b.id].l)}` : ''}</li>`).join('');
  return `
    <p>상품 사진은 ${Object.values(PHOTOS).some((c) => c.met) ? '위키미디어 공용과 메트로폴리탄 미술관 오픈 액세스' : '위키미디어 공용'}에서 자유 이용이 허락된 사진(CC0, 퍼블릭 도메인, CC BY, CC BY-SA)만 골라 썼어요. 비영리 전용(NC)이나 변경 금지(ND) 조건의 사진은 쓰지 않아요.</p>
    <ul><li>사진은 같은 모델의 다른 색상·사이즈·연식일 수 있어요. 정확한 사양은 브랜드 공식 채널에서 확인해 주세요.</li>
    <li>배경을 지우거나 잘라서 쓴 사진은 그 사실을 함께 적었어요. CC BY-SA 사진을 고친 이미지는 같은 CC BY-SA 조건으로 제공돼요.</li>
    <li>사진 속 브랜드의 상표권은 각 브랜드에 있어요. 메종 노트는 브랜드와 제휴 관계가 없어요.</li></ul>
    <h3>상품 사진 (${PRODUCTS.filter((p) => PHOTOS[p.id]).length})</h3><ul class="credits">${photos}</ul>
    ${LOOKS.length ? `<h3>착용 사진 (${LOOKS.length})</h3><p>종류별 입는 모습을 보여 주는 사진이에요. 상업적으로 써도 되는 무료 사진이고, 특정 브랜드의 상품이 아니에요. 얼굴이 나오지 않게 잘라서 써요.</p><ul class="credits">${looks}</ul>` : ''}
    <h3>브랜드 로고 (${BRANDS.filter((b) => LOGOS[b.id]).length})</h3>
    <p>위키미디어 공용에 퍼블릭 도메인(단순한 글자·도형 로고라 저작권 보호 대상이 아님)이나 CC0로 올라온 파일이에요. 상표권은 각 브랜드에 있고, 브랜드를 알아보게 하는 용도로만 써요.</p><ul class="credits">${logos}</ul>
    <h3>메종 노트 워드마크</h3>
    <p>MAISON NOTE 워드마크와 MN 모노그램은 Bodoni Moda와 함렛(Hahmlet) 글꼴(둘 다 SIL Open Font License 1.1)의 글자 윤곽에서 출발해 O 모양, T와 E를 잇는 합자, 획 굵기와 자간을 직접 다시 그린 그림이에요. 글꼴 파일 자체는 앱에 들어 있지 않아요.</p>`;
}

const PAGES = {
  about: ['메종 노트 소개', `
    <p>메종 노트는 명품을 처음 알아보는 사람을 위한 큐레이션 앱이에요. 브랜드 ${BRANDS.length}개와 상품 ${PRODUCTS.length.toLocaleString('ko-KR')}개를 종류, 나이대, 무드, 상황, 가격대, 트렌드 같은 기준으로 나눠서 비교하기 쉽게 정리했어요.</p>
    <h3>정보를 모으는 방법</h3>
    <ul><li>상품과 브랜드 정보는 브랜드 공식 홈페이지와 공개 자료에서 확인하고, 상품 화면 아래에 출처를 적어요.</li><li>나이대, 무드, 상황, 급 구분은 메종 노트의 의견이에요. 브랜드가 정한 분류가 아니에요.</li><li>모든 명품 브랜드와 상품을 담은 목록은 아니에요. 계속 늘려 가고 있어요.</li></ul>
    <h3>하지 않는 것</h3>
    <ul><li>상품을 직접 판매하지 않아요.</li><li>판매량 순위를 만들지 않아요. 인덱스와 테마는 메종 노트 자체 기준이에요.</li><li>브랜드와 제휴하거나 브랜드를 대리하지 않아요. 각 상표권은 해당 브랜드에 있어요.</li></ul>
    <h3>사진과 로고</h3>
    <p>상품 사진은 자유 이용이 허락된 공개 사진만 출처와 함께 써요. 그런 사진을 찾지 못한 상품은 브랜드 로고로 대신하고 공식 홈페이지 링크를 달아요. 사진은 같은 모델의 다른 색상·연식일 수 있으니 정확한 모양과 색은 브랜드 공식 채널에서 확인해 주세요. 브랜드 로고는 브랜드를 알아보게 하는 용도로만 쓰고, 상표권은 각 브랜드에 있어요. <a href="#/info/credits">사진·로고 출처 보기</a></p>
    <h3>링크와 광고</h3>
    <p>공식 홈페이지와 판매처 링크는 정보를 확인하는 길이에요. 자세한 내용은 <a href="#/info/links">링크 안내</a>와 <a href="#/info/ads">광고 원칙</a>에 적었어요.</p>`],
  grade: ['모델 급 기준', `
    <p>모델 급은 '이 모델이 가방이면 가방, 시계면 시계 전체에서 어느 정도 가격대인가'를 보여 주는 구분이에요. 브랜드가 정한 공식 등급이 아니고, 품질 점수도 아니에요.</p>
    <ul>${TAX.grade.map((g) => `<li><b>${esc(g.label)}</b> ${esc(g.hint)}</li>`).join('')}</ul>
    <h3>계산하는 방법</h3>
    <ul><li>메종 노트에 있는 모든 브랜드의 상품을 가방, 의류, 신발 같은 카테고리별로 모아 가격 순서로 세워요.</li>
    <li>숄더백이나 로퍼처럼 더 좁은 종류 안에서 몇 번째인지는 상품 화면에 따로 적어요.</li>
    <li>확인한 정가와 추정 가격을 함께 써요. 추정 가격으로 계산한 상품에는 '추정'이라고 적어요.</li>
    <li>가격을 찾지 못한 상품에는 급을 매기지 않아요.</li></ul>
    <h3>브랜드 안 위치</h3>
    <p>입문, 스테디, 하이엔드는 그 브랜드 안에서 어떤 자리인지를 나타내요. 같은 하이엔드라도 브랜드에 따라 가격은 크게 달라요.</p>`],
  links: ['링크 안내', `
    <p>메종 노트는 상품을 팔지 않아요. 사고 싶은 상품은 링크로 이어지는 공식 사이트나 판매처에서 직접 확인하고 구매해 주세요.</p>
    <ul><li><b>공식</b> 브랜드가 운영하는 사이트예요. 정가, 색상, 재고는 여기가 가장 정확해요.</li>
    <li><b>검색</b> 브랜드 공식 사이트 안에서만 상품 이름을 찾는 검색 결과예요.</li>
    <li><b>판매처</b> 상품 정보를 확인한 백화점이나 편집숍의 상품 페이지예요. 해외 판매처는 가격, 배송비, 관세, 반품 조건이 국내와 달라요.</li>
    <li><b>자료</b> 기사, 백과사전, 시계 전문 매체처럼 사실을 확인하려고 읽은 페이지예요. 판매처가 아니에요.</li></ul>
    <h3>공식 사진</h3>
    <p>브랜드가 찍은 공식 사진은 저작권이 브랜드에 있어서, 허락 없이 앱에 옮기지 않아요. 대신 공식 상품 페이지로 바로 가는 링크를 달아서 여러 각도와 색상을 거기서 볼 수 있게 했어요.</p>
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
    <li>지금 버전은 광고를 위해 어떤 정보도 모으거나 보내지 않아요. 앱에 인터넷 권한이 없어요.</li></ul>
    <h3>지금 보이는 광고</h3>
    <p>아직 실제 광고주는 없어요. '광고 예시'라고 적힌 칸은 자리를 보여 주기 위한 견본이에요.</p>
    ${adBanner('item')}
    <p><button class="btn ghost block" data-pop>팝업 예시 보기</button></p>`],
  price: ['가격 표기 기준', `
    <p>${esc(PRICE_NOTE)}</p>
    <ul><li>가격은 국내 정가(원화) 기준으로 적어요. 할인가나 리셀가는 다루지 않아요.</li>
    <li>확인한 가격에는 확인 날짜와 출처를 함께 적어요. 확인한 지 90일이 지나면 오래된 가격이라고 알려 드려요. 확인하지 못한 가격은 정확한 숫자 대신 '300–500만원대 추정'처럼 가격대로만 보여줘요.</li>
    <li>명품 정가는 1년에도 여러 번 바뀔 수 있어요. 구매 전에는 매장이나 공식 홈페이지에서 꼭 확인해 주세요.</li></ul>`],
  index: ['인덱스·테마 선정 기준', `
    <p>${esc(INDEX_NOTE)}</p>
    <ul><li><b>에디터 평가</b> 디자인 완성도, 활용도, 소장 가치를 기준으로 점수를 매겨요.</li>
    <li><b>이번 주 반응</b> 품평, 위시 같은 반응을 주 단위로 반영해요. 매주 월요일에 새 주가 시작돼요.</li>
    <li><b>테마</b> 브랜드 안 위치, 상황, 무드, 로고 노출도, 가격대 같은 분류 조건으로 상품을 묶어요. 테마 화면에서 조건을 확인할 수 있어요.</li>
    <li><b>브랜드 안 위치</b> 입문·스테디·하이엔드는 가격과 하우스 안에서의 위치를 보고 메종 노트가 정한 구분이에요.</li></ul>
    <p class="meta">프로토타입에서는 커뮤니티 반응을 시뮬레이션한 값과 이 기기의 위시·품평만 반영돼요.</p>`],
  trend: ['트렌드 정리 기준', `
    <p>트렌드와 화제의 제품은 언론 기사, 패션위크 리포트, 검색 플랫폼의 공개 리포트에 나온 내용만 정리해요. 모든 항목에 매체 이름, 날짜, 원문 링크를 달아요.</p>
    <ul><li>마지막으로 확인한 날은 ${esc(String(TREND.checked || '').replace(/-/g, '.'))}이에요.</li>
    <li>메종 노트가 판매량이나 검색량을 직접 집계하지 않아요. 순위가 나오면 원문 리포트의 순위예요.</li>
    <li>트렌드에 붙은 상품 목록은 기사에 나온 상품과, 같은 조건에 맞는 상품을 메종 노트가 함께 묶은 거예요.</li></ul>`],
  guide: ['품평 운영 원칙', `
    <ul><li>직접 보거나 써 본 경험을 바탕으로 적어 주세요. '보유'와 '관심'을 구분해서 표시해요.</li>
    <li>비방, 욕설, 개인정보, 외부 링크, 판매·거래 글은 등록되지 않거나 숨겨져요.</li>
    <li>신고한 품평은 바로 숨겨져요. 숨긴 품평은 다시 볼 수 있어요.</li>
    <li>'예시' 표시가 붙은 품평은 화면 구성을 보여 주기 위한 견본이에요. 실제 사용자의 글이 아니에요.</li>
    <li>프로토타입에서는 품평이 이 기기에만 저장되고 다른 사람에게 보이지 않아요.</li></ul>`],
  credits: ['사진·로고 출처', creditsBody()],
  licenses: ['오픈소스 라이선스', `
    <p>이 앱은 아래 글꼴을 SIL Open Font License 1.1에 따라 포함하고 있어요.</p>
    <div data-lic></div>`],
};

const LICENSES = [
  ['Pretendard', 'Copyright (c) 2021 Kil Hyung-jin, with Reserved Font Name Pretendard.', 'assets/fonts/OFL-Pretendard.txt'],
  ['Hahmlet', 'Copyright 2020 The Hahmlet Project Authors (https://github.com/hyper-type/hahmlet)', 'assets/fonts/OFL-Hahmlet.txt'],
  ['Bodoni Moda', 'Copyright 2020 The Bodoni Moda Project Authors (https://github.com/indestructible-type/Bodoni)', 'assets/fonts/OFL-BodoniModa.txt'],
];

export default function info(ctx) {
  const page = Object.hasOwn(PAGES, ctx.params[0]) ? PAGES[ctx.params[0]] : null; // not 'constructor' etc.
  if (!page) return { html: `${topbar({ back: true, title: '안내' })}${empty('찾는 안내 페이지가 없어요.', { action: '<a class="btn sm" href="#/my">마이로 가기</a>' })}`, title: '안내' };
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
