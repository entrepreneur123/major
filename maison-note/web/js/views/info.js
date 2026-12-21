// Information pages: about, price policy, index policy, review guide, open-source licenses.
import { topbar, empty } from '../comp.js';
import { esc } from '../ui.js';
import { PRICE_NOTE, INDEX_NOTE } from '../data.js';

const PAGES = {
  about: ['메종 노트 소개', `
    <p>메종 노트는 명품을 처음 알아보는 사람을 위한 큐레이션 앱이에요. 브랜드와 대표 아이템을 카테고리, 성별, 연령대, 용도, 무드, 가격대 같은 기준으로 나눠서 비교하기 쉽게 정리해요.</p>
    <h3>하지 않는 것</h3>
    <ul><li>상품을 직접 판매하지 않아요.</li><li>판매량 순위를 만들지 않아요. 인덱스와 테마는 메종 노트 자체 기준이에요.</li><li>브랜드와 제휴하거나 브랜드를 대리하지 않아요. 각 상표권은 해당 브랜드에 있어요.</li></ul>
    <h3>이미지</h3>
    <p>프로토타입의 상품 이미지는 실제 제품 사진이 아닌 일러스트예요. 정확한 모양과 색은 브랜드 공식 채널에서 확인해 주세요.</p>
    <h3>광고</h3>
    <p>광고가 들어가더라도 인덱스와 테마 선정에는 영향을 주지 않아요. 광고는 '광고' 표시로 구분해요.</p>`],
  price: ['가격 표기 기준', `
    <p>${esc(PRICE_NOTE)}</p>
    <ul><li>가격은 국내 정가(원화) 기준으로 적어요. 할인가나 리셀가는 다루지 않아요.</li>
    <li>확인한 가격에는 확인 날짜와 출처를 함께 적어요. 확인 전 가격은 '예시 정가'로 표시해요.</li>
    <li>명품 정가는 1년에도 여러 번 바뀔 수 있어요. 구매 전에는 매장이나 공식 홈페이지에서 꼭 확인해 주세요.</li></ul>`],
  index: ['인덱스·테마 선정 기준', `
    <p>${esc(INDEX_NOTE)}</p>
    <ul><li><b>에디터 평가</b> 디자인 완성도, 활용도, 소장 가치를 기준으로 점수를 매겨요.</li>
    <li><b>이번 주 반응</b> 품평, 위시 같은 반응을 주 단위로 반영해요. 매주 월요일에 새 주가 시작돼요.</li>
    <li><b>테마</b> 레벨, 용도, 무드, 로고 노출도, 가격대 같은 분류 조건으로 아이템을 묶어요. 테마 화면에서 조건을 확인할 수 있어요.</li>
    <li><b>레벨</b> 입문·스테디·하이엔드는 가격과 하우스 안에서의 위치를 보고 메종 노트가 정한 구분이에요.</li></ul>
    <p class="meta">프로토타입에서는 커뮤니티 반응을 시뮬레이션한 값과 이 기기의 위시·품평만 반영돼요.</p>`],
  guide: ['품평 운영 원칙', `
    <ul><li>직접 보거나 써 본 경험을 바탕으로 적어 주세요. '보유'와 '관심'을 구분해서 표시해요.</li>
    <li>비방, 욕설, 개인정보, 외부 링크, 판매·거래 글은 등록되지 않거나 숨겨져요.</li>
    <li>신고한 품평은 바로 숨겨져요. 숨긴 품평은 다시 볼 수 있어요.</li>
    <li>'예시' 표시가 붙은 품평은 화면 구성을 보여 주기 위한 견본이에요. 실제 사용자의 글이 아니에요.</li>
    <li>프로토타입에서는 품평이 이 기기에만 저장되고 다른 사람에게 보이지 않아요.</li></ul>`],
  licenses: ['오픈소스 라이선스', `
    <p>이 앱은 아래 글꼴을 SIL Open Font License 1.1에 따라 포함하고 있어요.</p>
    <div data-lic></div>`],
};

const LICENSES = [
  ['Pretendard', 'Copyright (c) 2021 Kil Hyung-jin, with Reserved Font Name Pretendard.', 'assets/fonts/OFL-Pretendard.txt'],
  ['Jost', 'Copyright 2020 The Jost Project Authors (https://github.com/indestructible-type/Jost)', 'assets/fonts/OFL-Jost.txt'],
];

export default function info(ctx) {
  const page = Object.hasOwn(PAGES, ctx.params[0]) ? PAGES[ctx.params[0]] : null; // not 'constructor' etc.
  if (!page) return { html: `${topbar({ back: true, title: '안내' })}${empty('찾는 안내 페이지가 없어요.', { action: '<a class="btn sm" href="#/my">마이로 가기</a>' })}`, title: '안내' };
  const [title, body] = page;
  const html = `${topbar({ back: true, title })}<article class="doc">${body}</article>`;
  const mount = ctx.params[0] !== 'licenses' ? null : (root) => {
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
