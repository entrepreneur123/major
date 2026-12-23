// Settings: language, the name under one's own posts, how this service works, and what is kept on this device.
import { topbar, footer, fold } from '../comp.js';
import * as store from '../store.js';
import { esc, toast, haptic, openSheet, closeSheet, confirmSheet, keepFocus } from '../ui.js';
import { icon } from '../icons.js';
import { badNick } from '../rules.js';
import { LANG, NAMES } from '../i18n.js';

export const VERSION = '0.12.0';

function nickSheet(done) {
  const cur = store.nick();
  const s = openSheet({
    title: '닉네임',
    body: `<div class="form-row" style="border:0"><div class="k"><label for="nk">글과 후기에 표시될 이름</label><span class="opt">2–12자</span></div>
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

/** What changes on this screen: the rows at the top. */
function rows() {
  const nk = store.nick(); const u = store.usage(); const mine = u.posts + u.comments;
  return `<button data-lang><b>언어</b><span translate="no">${NAMES[LANG]}</span></button>
  <button data-nick aria-label="닉네임 ${nk ? '바꾸기' : '정하기'}"><b>닉네임</b><span${nk ? ' translate="no"' : ''}>${nk ? esc(nk) : '정하기'}</span></button>
  ${mine ? `<a href="#/talk?v=mine">내 글과 후기<span>${mine}개</span></a>` : ''}`;
}
function rest() {
  const link = (h, l) => `<a href="${h}">${l}</a>`;
  return `<div class="folds">
${fold('기준과 원칙', `<nav class="menu">${[['about', '메종 노트는 어떤 서비스인가요'], ['dates', '정보 기준일'], ['price', '가격 표기'], ['sale', '세일 정보'], ['tax', '세금 계산'], ['grade', '모델 급'], ['age', '추천 연령'], ['trend', '트렌드 정리'], ['index', '인덱스와 테마'], ['talk', '커뮤니티'], ['guide', '후기 운영'], ['links', '링크'], ['ads', '광고']].map(([id, l]) => link(`#/info/${id}`, l)).join('')}</nav>`)}
${fold('출처와 라이선스', `<nav class="menu">${link('#/info/credits', '사진·로고 출처')}${link('#/info/licenses', '오픈소스 라이선스')}</nav>`)}
${fold('이 기기의 데이터', `<p class="rp">로그인이 없는 서비스예요. 찜, 후기, 글과 투표는 이 기기에만 저장돼요.</p><button class="link rst" data-reset>모두 지우기</button>`)}
</div>
<p class="cnote pad">버전 ${VERSION} (프로토타입)</p>`;
}

export default function settings() {
  const html = `${topbar({ back: true, title: '설정' })}<div class="lines pad" data-set>${rows()}</div>${rest()}${footer()}`;
  const mount = (root) => {
    const box = root.querySelector('[data-set]');
    const redraw = () => keepFocus(box, () => { box.innerHTML = rows(); });
    const onClick = async (e) => {
      if (e.target.closest('[data-nick]')) { nickSheet(redraw); return; }
      if (e.target.closest('[data-reset]')) {
        const ok = await confirmSheet({ title: '데이터 지우기', text: '찜한 상품과 브랜드, 내 후기, 내 글과 투표, 최근 본 상품, 최근 검색어, 닉네임이 모두 지워져요. 되돌릴 수 없어요.', ok: '모두 지우기', danger: true });
        if (!ok) return;
        toast(store.resetAll() ? '이 기기의 데이터를 지웠어요' : '지우지 못했어요. 다시 시도해 주세요.');
        redraw();
      }
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '설정' };
}
