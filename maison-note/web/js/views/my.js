// My page: nickname, activity on this device, my reviews, information and data reset.
import { PROD, BRAND } from '../engine.js';
import { topbar, pImg, footer, empty, bMark, wishLink } from '../comp.js';
import * as store from '../store.js';
import { esc, ymd, stars, toast, haptic, openSheet, closeSheet, confirmSheet } from '../ui.js';
import { icon } from '../icons.js';

export const VERSION = '0.2.0';

function nickSheet(done) {
  const cur = store.nick();
  const s = openSheet({
    title: '닉네임',
    body: `<div class="form-row" style="border:0"><div class="k"><label for="nk">품평에 표시될 이름</label><span class="opt">2–12자</span></div>
      <input id="nk" class="input" maxlength="${store.LIMIT.nickMax}" value="${esc(cur)}" autocomplete="off" placeholder="닉네임">
      <div class="err" data-err role="alert"></div>
      <div class="guide">${icon('info')}<span>이미 쓴 품평의 닉네임은 바뀌지 않아요.</span></div></div>`,
    foot: '<button class="btn ghost" data-cancel>취소</button><button class="btn primary" data-save>저장</button>',
  });
  const inp = s.sheet.querySelector('#nk');
  const save = () => {
    const v = inp.value.trim();
    const err = [...v].length < 2 ? '2자 이상 적어 주세요.' : /^예시/.test(v) ? "'예시'로 시작하는 닉네임은 쓸 수 없어요." : '';
    if (err) { s.sheet.querySelector('[data-err]').textContent = err; haptic('error'); return; }
    if (!store.setNick(v)) { s.sheet.querySelector('[data-err]').textContent = '저장하지 못했어요. 기기 저장 공간을 확인해 주세요.'; haptic('error'); return; }
    closeSheet(s);
    toast('닉네임을 저장했어요');
    done();
  };
  s.sheet.querySelector('[data-cancel]').addEventListener('click', () => closeSheet(s));
  s.sheet.querySelector('[data-save]').addEventListener('click', save);
  inp.addEventListener('keydown', (e) => { if (e.key === 'Enter') save(); });
  setTimeout(() => inp.focus(), 320);
}

function view() {
  const nk = store.nick();
  const u = store.usage();
  const mine = store.allMyComments().sort((a, b) => b.ts - a.ts);
  return `
<div class="profile"><div><div class="meta">닉네임</div><div class="nm">${nk ? esc(nk) : '아직 정하지 않았어요'}</div></div><button class="btn sm" data-nick>${nk ? '변경' : '정하기'}</button></div>
<dl class="stats my">
  <div><dt>위시</dt><dd><a href="#/wish">${u.wish}</a></dd></div>
  <div><dt>내 품평</dt><dd>${u.comments}</dd></div>
  <div><dt>최근 본</dt><dd>${u.seen}</dd></div>
</dl>
<section class="section"><div class="sec-head"><h2 class="h2">내 품평</h2></div>
  ${mine.length ? `<div class="mylist">${mine.map((c) => {
    const p = PROD.get(c.pid);
    if (!p) return '';
    return `<a class="myrv" href="#/p/${p.id}">${pImg(p, '', { sizes: '64px' })}<div><div class="b">${bMark(BRAND.get(p.b), 'row')}</div><div class="n">${esc(p.k)}</div>${stars(c.r)}<p>${esc(c.text)}</p><div class="meta">${ymd(c.ts)}</div></div></a>`;
  }).join('')}</div>` : empty('아직 쓴 품평이 없어요.<br>상품 페이지 아래에서 품평을 남길 수 있어요.', { glyph: 'edit' })}
</section>
<section class="section"><div class="sec-head"><h2 class="h2">안내</h2></div>
  <nav class="menu">
    <a href="#/terms">명품 용어 사전${icon('right')}</a>
    <a href="#/known">브랜드 주특기${icon('right')}</a>
    <a href="#/compare">상품 비교하기${icon('right')}</a>
    <a href="#/info/trend">트렌드 정리 기준${icon('right')}</a>
    <a href="#/info/about">메종 노트는 어떤 서비스인가요${icon('right')}</a>
    <a href="#/info/price">가격 표기 기준${icon('right')}</a>
    <a href="#/info/grade">모델 급 기준${icon('right')}</a>
    <a href="#/info/links">링크 안내${icon('right')}</a>
    <a href="#/info/ads">광고 원칙${icon('right')}</a>
    <a href="#/info/index">인덱스·테마 선정 기준${icon('right')}</a>
    <a href="#/info/guide">품평 운영 원칙${icon('right')}</a>
    <a href="#/info/credits">사진·로고 출처${icon('right')}</a>
    <a href="#/info/licenses">오픈소스 라이선스${icon('right')}</a>
    <button data-reset>이 기기의 데이터 모두 지우기${icon('right')}</button>
  </nav>
  <p class="meta" style="margin:14px 0 0">버전 ${VERSION} (프로토타입) · 위시와 품평은 이 기기에만 저장돼요.</p>
</section>
${footer()}`;
}

export default function my() {
  const html = `${topbar({ title: '마이', right: wishLink() })}<div data-my>${view()}</div>`;
  const mount = (root) => {
    const box = root.querySelector('[data-my]');
    const redraw = () => { box.innerHTML = view(); };
    const onClick = async (e) => {
      if (e.target.closest('[data-nick]')) { nickSheet(redraw); return; }
      if (e.target.closest('[data-reset]')) {
        const ok = await confirmSheet({ title: '데이터 지우기', text: '위시리스트, 내 품평, 최근 본 상품, 최근 검색어, 닉네임이 모두 지워져요. 되돌릴 수 없어요.', ok: '모두 지우기', danger: true });
        if (!ok) return;
        toast(store.resetAll() ? '이 기기의 데이터를 지웠어요' : '지우지 못했어요. 다시 시도해 주세요.');
        redraw();
      }
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '마이' };
}
