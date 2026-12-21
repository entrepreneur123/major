// Builds design/identity/board.html: the review board rendered to docs/mockups/identity_options.png.
// Serve /home/user/major/maison-note over http so the Pretendard files in web/assets/fonts load.
'use strict';
const fs = require('fs');
const path = require('path');
const { STYLES, WM, MONO, ICON, ICON_DIRS, REACT, bounds, dAll, reactSvg } = require('./build.cjs');

const INK = '#111111';
const r = (v) => Math.round(v * 100) / 100;

// inline mark sized by cap height (font units: cap height = 100)
function mark(cs, cap, fill = INK) {
  const b = bounds(cs), k = cap / 100;
  return `<svg viewBox="${r(b.x0)} ${r(b.y0)} ${r(b.w)} ${r(b.h)}" width="${r(b.w * k)}" height="${r(b.h * k)}" style="display:block;overflow:visible"><path fill="${fill}" d="${dAll(cs)}"/></svg>`;
}
const square = (cs, box, size, fill = INK, view = `0 0 ${box} ${box}`) =>
  `<svg viewBox="${view}" width="${size}" height="${size}" style="display:block"><path fill="${fill}" d="${dAll(cs)}"/></svg>`;
const react = (inner, size, color = INK) => reactSvg(inner, '').replace('width="24" height="24"', `width="${size}" height="${size}" style="display:block;color:${color}"`).replace(/<title><\/title>/, '').replace(' role="img" aria-label=""', '');
const search = `<svg viewBox="0 0 24 24" width="23" height="23" fill="none" stroke="${INK}" stroke-width="1.2" stroke-linecap="round"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5l5 5"/></svg>`;

const DESC = {
  a: ['A 라인', '가는 단선 지오메트릭 대문자. 원형 O, 뾰족한 A, 자간 0.18em.', '가장 조용한 안. 굵기 8%(캡하이트 대비)라 16px 이상에서 써야 함.'],
  b: ['B 톨', '좁고 높은 대문자. O·S를 직선 옆면 + 반타원 머리로 작도, 자간 0.12em.', '백화점 층별 안내판 같은 세로 리듬. 좁은 상단바에 유리.'],
  c: ['C 그로테스크', '중간 굵기(15%) 그로테스크 구조, 자간 0.05em. T의 가로획이 E의 윗팔로 이어지는 합자 1곳.', '작은 크기에서 가장 또렷함. 디테일은 합자 하나뿐.'],
  d: ['D 스택', '레귤러 굵기 지오메트릭, 두 줄 왼쪽 정렬. 첫 획(M·N 세로획)이 한 줄로 맞음.', '스플래시·쇼핑백·SNS 프로필용 보조 로크업. 상단바 주력은 아님.'],
};
const CAP = { a: 54, b: 66, c: 50, d: 44 };
const TOPCAP = { a: 16, b: 18, c: 15, d: 11.5 };
const MONO_NOTE = { a: 'M + 괘선 1줄', b: '좁은 M·N 한 쌍', c: 'M과 N이 가운데 세로획 공유', d: 'M 위에 N' };

const rowsWM = Object.keys(STYLES).map((k) => `
  <div class="wm-row">
    <div class="lab"><b>${DESC[k][0]}</b><p>${DESC[k][1]}</p><p class="m">${DESC[k][2]}</p></div>
    <div class="wm">${mark(WM[k], CAP[k])}</div>
  </div>`).join('');

const rowsMono = Object.keys(STYLES).map((k) => `
  <div class="mono">
    <div class="mono-h"><b>${DESC[k][0]}</b><span>${MONO_NOTE[k]}</span></div>
    <div class="mono-sizes">
      ${[96, 48, 24].map((s) => `<div class="ms"><div class="tile" style="width:${s}px;height:${s}px">${square(MONO[k], 100, s)}</div><i>${s}</i></div>`).join('')}
    </div>
    <div class="mono-sizes dark">
      ${[96, 48, 24].map((s) => `<div class="ms"><div class="tile" style="width:${s}px;height:${s}px">${square(MONO[k], 100, s, '#fff')}</div></div>`).join('')}
    </div>
  </div>`).join('');

const iconBlock = (k) => {
  const fg = ICON[k];
  const guide = `<svg viewBox="0 0 108 108" width="216" height="216" style="display:block">
    <rect width="108" height="108" fill="#F4F3F1"/>
    <rect x="18" y="18" width="72" height="72" fill="#fff"/>
    <circle cx="54" cy="54" r="33" fill="none" stroke="#B08D57" stroke-width=".4" stroke-dasharray="1.2 1.2"/>
    <rect x="18" y="18" width="72" height="72" fill="none" stroke="#CCCCCC" stroke-width=".4"/>
    <path fill="${INK}" d="${dAll(fg)}"/></svg>`;
  const masked = (bg, fill, size, radius) => `<div class="ic" style="width:${size}px;height:${size}px;border-radius:${radius};background:${bg}">${square(fg, 108, size, fill, '18 18 72 72')}</div>`;
  return `<div class="icon-set">
    <div class="icon-h"><b>${DESC[k][0]}</b><span>${MONO_NOTE[k]} · 108×108 전경, 마크는 40×40 안</span></div>
    <div class="icon-row">
      <figure>${guide}<figcaption>전경 캔버스 108 · 흰 영역 = 런처가 보여주는 72 · 점선 원 = 마스크 안전영역 66</figcaption></figure>
      <div class="phone">
        <div class="grid">
          ${masked('#fff', INK, 120, '27px')}${masked(INK, '#fff', 120, '27px')}${masked('#fff', INK, 120, '50%')}
        </div>
        <div class="grid small">
          ${masked('#fff', INK, 56, '13px')}${masked(INK, '#fff', 56, '13px')}${masked('#fff', INK, 48, '50%')}${masked(INK, '#fff', 48, '50%')}
          <span class="cap">실제 홈 화면 크기(약 48–56dp)</span>
        </div>
      </div>
    </div>
  </div>`;
};

const topbar = (k) => {
  const inner = k === 'now'
    ? `<div style="font-family:Jost;font-weight:500;font-size:17px;letter-spacing:.26em;margin-right:-.26em;white-space:nowrap">MAISON NOTE</div>`
    : mark(WM[k], TOPCAP[k]);
  const label = k === 'now' ? '현재: Jost 500, 17px, 자간 0.26em (기성 폰트)' : `${DESC[k][0]} · 캡하이트 ${TOPCAP[k]}px`;
  return `<div class="tb-wrap"><div class="tb-label">${label}</div>
    <div class="device"><div class="topbar"><div></div><div class="c">${inner}</div><div class="r">${search}</div></div>
    <div class="below"><div class="img"></div><div class="img"></div></div></div></div>`;
};

const reactCells = REACT.map(([id, label, inner]) => `
  <div class="rc">
    <div class="rc-big">${react(inner, 48)}</div>
    <div class="rc-small">${react(inner, 24)}${react(inner, 20)}</div>
    <div class="rc-l">${label}</div>
  </div>`).join('');
const counts = [12, 8, 5, 3, 7, 4, 2, 6];
const chips = REACT.map(([id, label, inner], i) => `<span class="chip${i === 0 ? ' on' : ''}">${react(inner, 18)}${label}<em>${counts[i]}</em></span>`).join('');

const html = `<!doctype html><html lang="ko"><head><meta charset="utf-8"><title>MAISON NOTE identity drafts</title>
<style>
@font-face { font-family: 'Pretendard'; src: url('/web/assets/fonts/Pretendard-Regular.subset.woff2') format('woff2'); font-weight: 400; }
@font-face { font-family: 'Pretendard'; src: url('/web/assets/fonts/Pretendard-Medium.subset.woff2') format('woff2'); font-weight: 500; }
@font-face { font-family: 'Pretendard'; src: url('/web/assets/fonts/Pretendard-SemiBold.subset.woff2') format('woff2'); font-weight: 600; }
@font-face { font-family: 'Jost'; src: url('/web/assets/fonts/jost-latin-500-normal.woff2') format('woff2'); font-weight: 500; }
* { box-sizing: border-box; }
body { margin: 0; width: 1200px; background: #fff; color: ${INK}; font-family: 'Pretendard', sans-serif; -webkit-font-smoothing: antialiased; word-break: keep-all; }
.wrap { padding: 56px 64px 64px; }
h1 { font-size: 24px; font-weight: 600; letter-spacing: -.02em; margin: 0; }
.sub { font-size: 13.5px; color: #555; margin: 8px 0 0; line-height: 1.6; }
.sub b { color: #82632F; font-weight: 500; }
section { margin-top: 52px; }
.sh { display: flex; align-items: baseline; gap: 14px; border-top: 1px solid ${INK}; padding-top: 14px; margin-bottom: 8px; }
.sh b { font-size: 16px; font-weight: 600; letter-spacing: -.01em; }
.sh span { font-size: 13px; color: #6B6B6B; }
.wm-row { display: grid; grid-template-columns: 300px 1fr; align-items: center; padding: 34px 0; border-bottom: 1px solid #E6E6E6; }
.lab b { font-size: 15px; font-weight: 600; }
.lab p { font-size: 13px; color: #555; line-height: 1.6; margin: 6px 24px 0 0; }
.lab p.m { color: #6B6B6B; font-size: 12.5px; margin-top: 4px; }
.wm { display: flex; align-items: center; padding-left: 8px; min-height: 80px; }
.monos { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 16px; margin-top: 20px; }
.mono { border: 1px solid #E6E6E6; padding: 18px 16px 16px; }
.mono-h b { font-size: 14px; font-weight: 600; display: block; }
.mono-h span { font-size: 12.5px; color: #6B6B6B; }
.mono-sizes { display: flex; align-items: flex-end; gap: 14px; margin-top: 16px; }
.mono-sizes.dark { background: ${INK}; padding: 12px; margin-top: 12px; gap: 14px; }
.ms { display: flex; flex-direction: column; align-items: center; gap: 6px; }
.ms i { font-style: normal; font-size: 11.5px; color: #6B6B6B; }
.icons { display: grid; grid-template-columns: 1fr; gap: 22px; margin-top: 20px; }
.icon-h b { font-size: 14px; font-weight: 600; margin-right: 10px; }
.icon-h span { font-size: 12.5px; color: #6B6B6B; }
.icon-row { display: flex; gap: 28px; margin-top: 12px; align-items: flex-start; }
figure { margin: 0; width: 216px; }
figcaption { font-size: 11.5px; color: #6B6B6B; line-height: 1.5; margin-top: 8px; }
.phone { flex: 1; background: #E4E2DE; padding: 22px 28px; min-height: 216px; display: flex; flex-direction: column; gap: 18px; }
.grid { display: flex; gap: 28px; align-items: center; }
.grid.small { gap: 22px; }
.ic { overflow: hidden; box-shadow: 0 1px 2px rgba(0,0,0,.08); flex: none; }
.cap { font-size: 12px; color: #555; margin-left: 6px; }
.tbs { display: grid; grid-template-columns: 390px 390px; gap: 28px 40px; margin-top: 20px; }
.tb-label { font-size: 12.5px; color: #555; margin-bottom: 8px; }
.device { width: 390px; border: 1px solid #E6E6E6; background: #fff; }
.topbar { height: 52px; display: grid; grid-template-columns: 88px 1fr 88px; align-items: center; border-bottom: 1px solid #B08D57; padding: 0 4px; }
.topbar .c { display: flex; justify-content: center; }
.topbar .r { display: flex; justify-content: flex-end; padding-right: 10px; }
.below { display: grid; grid-template-columns: 1fr 1fr; gap: 2px; padding: 0; }
.below .img { height: 56px; background: #F4F3F1; }
.reacts { display: grid; grid-template-columns: repeat(8, 1fr); gap: 0; margin-top: 20px; border-top: 1px solid #E6E6E6; border-left: 1px solid #E6E6E6; }
.rc { border-right: 1px solid #E6E6E6; border-bottom: 1px solid #E6E6E6; padding: 20px 8px 16px; display: flex; flex-direction: column; align-items: center; gap: 12px; }
.rc-small { display: flex; gap: 14px; align-items: center; }
.rc-l { font-size: 13px; font-weight: 500; text-align: center; }
.ctx { margin-top: 22px; border: 1px solid #E6E6E6; padding: 18px 20px; max-width: 560px; }
.ctx .who { font-size: 13px; font-weight: 600; }
.ctx .who span { color: #6B6B6B; font-weight: 400; margin-left: 6px; }
.ctx p { font-size: 14px; color: #555; line-height: 1.7; margin: 8px 0 14px; }
.chips { display: flex; flex-wrap: wrap; gap: 6px; }
.chip { display: inline-flex; align-items: center; gap: 6px; height: 34px; padding: 0 12px 0 10px; border: 1px solid #DDDDDD; font-size: 13px; color: ${INK}; }
.chip em { font-style: normal; color: #6B6B6B; font-size: 12.5px; }
.chip.on { border-color: ${INK}; }
.foot { margin-top: 44px; font-size: 12px; color: #6B6B6B; line-height: 1.7; border-top: 1px solid #E6E6E6; padding-top: 14px; }
</style></head><body><div class="wrap">
<h1>MAISON NOTE 아이덴티티 초안</h1>
<p class="sub">워드마크 4안 · 모노그램 · 앱 아이콘 · 리뷰 리액션 마크. 모든 글자는 사각형·평행사변형·타원·타원 펜 획으로 직접 작도했고, 기존 폰트 외곽선은 쓰지 않았습니다.<br><b>이름(MAISON NOTE)과 마크 모두 상표 검색(KIPRIS) 전의 내부 검토용 초안입니다.</b></p>

<section><div class="sh"><b>01 워드마크</b><span>흰 바탕 · 검정 #111 · 장식 없음</span></div>${rowsWM}</section>

<section><div class="sh"><b>02 모노그램</b><span>96 · 48 · 24px, 아래 줄은 검정 바탕</span></div><div class="monos">${rowsMono}</div></section>

<section><div class="sh"><b>03 앱 아이콘</b><span>안드로이드 어댑티브 아이콘 전경 초안 (2안)</span></div><div class="icons">${ICON_DIRS.map(iconBlock).join('')}</div></section>

<section><div class="sh"><b>04 상단바 실제 크기</b><span>390 × 52px, 흰 바탕, 아래 #B08D57 1px 선 · 기기 1배 크기 그대로</span></div>
<div class="tbs">${['now', 'a', 'b', 'c', 'd'].map(topbar).join('')}</div></section>

<section><div class="sh"><b>05 리뷰 리액션 마크</b><span>24 × 24 그리드 · 선 1.5 · 둥근 끝 · currentColor · 48 / 24 / 20px</span></div>
<div class="reacts">${reactCells}</div>
<div class="ctx"><div class="who">j***님 <span>30대 · 실사용 6개월</span></div><p>모서리 마감이 깔끔하고 생각보다 가볍습니다. 매일 들기 좋은 크기예요.</p><div class="chips">${chips}</div></div>
</section>

<p class="foot">리액션 마크는 얼굴·캐릭터 없이 앱 아이콘 세트와 같은 선 규칙으로 그렸습니다. 리뷰 본문·닉네임은 화면 예시용 가상 문구입니다. 생성: design/identity/src/build.cjs</p>
</div></body></html>`;

fs.writeFileSync(path.resolve(__dirname, '..', 'board.html'), html);
console.log('board.html written');
