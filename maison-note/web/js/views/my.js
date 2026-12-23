// My page: nickname, activity on this device, my reviews, information and data reset.
import { PROD, BRAND } from '../engine.js';
import { topbar, pImg, footer, searchBtn, secHead, rail, fold } from '../comp.js';
import * as store from '../store.js';
import { esc, ymd, stars, toast, haptic, openSheet, closeSheet, confirmSheet } from '../ui.js';
import { icon } from '../icons.js';
import { badNick } from '../rules.js';
import { LANG, NAMES } from '../i18n.js';

export const VERSION = '0.8.0';

function nickSheet(done) {
  const cur = store.nick();
  const s = openSheet({
    title: '닉네임',
    body: `<div class="form-row" style="border:0"><div class="k"><label for="nk">후기에 표시될 이름</label><span class="opt">2–12자</span></div>
      <input id="nk" class="input" maxlength="${store.LIMIT.nickMax}" value="${esc(cur)}" autocomplete="off" placeholder="닉네임">
      <div class="err" data-err role="alert"></div>
      <div class="guide">${icon('info')}<span>이미 쓴 후기의 닉네임은 바뀌지 않아요.</span></div></div>`,
    foot: '<button class="btn ghost" data-cancel>취소</button><button class="btn primary" data-save>저장</button>',
  });
  const inp = s.sheet.querySelector('#nk');
  const save = () => {
    const v = inp.value.trim();
    const err = badNick(v);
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
  const posts = store.myPosts();
  const seen = store.seenIds().map((id) => PROD.get(id)).filter(Boolean).slice(0, 10);
  const link = (h, l) => `<a href="${h}">${l}</a>`;
  return `
<div class="profile"><button class="nm" data-nick${nk ? ' translate="no"' : ''} aria-label="닉네임 ${nk ? '바꾸기' : '정하기'}">${nk ? esc(nk) : '닉네임 정하기'}</button></div>
<div class="lines pad">
  <a href="#/wish">위시리스트<span>${u.wish}개</span></a>
  <a href="#/compare">상품 비교</a>
  <a href="#/terms">용어 사전</a>
  <button data-lang><b>언어</b><span translate="no">${NAMES[LANG]}</span></button>
</div>
${seen.length ? `<section class="section flush"><div class="pad">${secHead('최근 본 상품')}</div>${rail(seen)}</section>` : ''}
${posts.length ? `<section class="section">${secHead('내 글', { more: '#/talk?v=post' })}<div class="lines sm">${posts.slice(0, 5).map((x) => `<a href="#/talk/${x.id}" translate="no">${esc(x.t)}</a>`).join('')}</div></section>` : ''}
<section class="section">${secHead('내 후기')}
  ${mine.length ? `<div class="mylist">${mine.map((c) => {
    const p = PROD.get(c.pid);
    if (!p) return '';
    return `<a class="myrv" href="#/p/${p.id}">${pImg(p, '', { sizes: '64px' })}<div><div class="b">${esc(BRAND.get(p.b).k)}</div><div class="n">${esc(p.k)}</div>${stars(c.r)}<p translate="no">${esc(c.text)}</p><div class="meta">${ymd(c.ts)}</div></div></a>`;
  }).join('')}</div>` : '<p class="rp">아직 쓴 후기가 없어요. 상품 페이지에서 남길 수 있어요.</p>'}
</section>
<div class="folds">
${fold('기준과 원칙', `<nav class="menu">${[['about', '메종 노트는 어떤 서비스인가요'], ['price', '가격 표기'], ['grade', '모델 급'], ['age', '추천 연령'], ['trend', '트렌드 정리'], ['index', '인덱스와 테마'], ['guide', '후기 운영'], ['links', '링크'], ['ads', '광고']].map(([id, l]) => link(`#/info/${id}`, l)).join('')}</nav>`)}
${fold('출처와 라이선스', `<nav class="menu">${link('#/info/credits', '사진·로고 출처')}${link('#/info/licenses', '오픈소스 라이선스')}</nav>`)}
${fold('이 기기의 데이터', `<p class="rp">위시, 후기, 글과 투표는 이 기기에만 저장돼요.</p><button class="link" data-reset>모두 지우기</button><p class="cnote">버전 ${VERSION} (프로토타입)</p>`)}
</div>
${footer()}`;
}

export default function my() {
  const html = `${topbar({ title: '마이', right: searchBtn() })}<div data-my>${view()}</div>`;
  const mount = (root) => {
    const box = root.querySelector('[data-my]');
    const redraw = () => { box.innerHTML = view(); };
    const onClick = async (e) => {
      if (e.target.closest('[data-nick]')) { nickSheet(redraw); return; }
      if (e.target.closest('[data-reset]')) {
        const ok = await confirmSheet({ title: '데이터 지우기', text: '위시리스트, 내 후기, 내 글과 투표, 최근 본 상품, 최근 검색어, 닉네임이 모두 지워져요. 되돌릴 수 없어요.', ok: '모두 지우기', danger: true });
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
