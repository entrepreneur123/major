// Review board for identity v3: the three options at real size (app header on a 390px phone,
// launcher icon at 48dp and 192px, the system splash and the start/about screen with the lockup).
//   node design/identity/v3/board.cjs [out.png]      (after build.py; needs Playwright)
// Writes the PNG (default docs/mockups/identity_v3.png; the HTML page goes to the OS temp folder),
// screenshot at deviceScaleFactor 2, so 1 CSS px = 1 dp on a 2x phone.
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { chromium } = require('playwright');

const HERE = __dirname;
const ROOT = path.resolve(HERE, '..', '..', '..');
const OUT = path.join(HERE, 'out');
const PNG = process.argv[2] || path.join(ROOT, 'docs', 'mockups', 'identity_v3.png');
const meta = JSON.parse(fs.readFileSync(path.join(OUT, 'options.json'), 'utf8'));
const svg = (k, name) => fs.readFileSync(path.join(OUT, k, `${name}.svg`), 'utf8')
  .replace(/<title>[^<]*<\/title>/, '').replace(/ role="img" aria-label="[^"]*"/, ' aria-hidden="true"');
const font = (f) => 'file://' + path.join(ROOT, 'web', 'assets', 'fonts', f);
const ratio = (k, name) => meta[k][name].w / meta[k][name].h;

// Option texts (Korean, plain). Kept here so the board explains itself.
const OPT = {
  A: {
    name: 'A  디도네', pick: true,
    base: 'Bodoni Moda(광학 크기 18, 굵기 440) 외곽선 + 한글 함렛(Hahmlet) 250',
    mood: '패션 하우스·백화점 명품관 정면 간판의 문법. 굵은 세로획과 가는 헤어라인의 대비.',
    custom: [
      'O 두 개를 새로 그림: 보도니의 좁은 타원 대신 거의 정원(폭 = 캡하이트)에 세로 강세. 좁은 글자 사이에서 리듬을 잡음',
      'TE 합자: T의 가로획이 그대로 E의 윗팔이 됨(가는 선 하나가 두 글자를 덮음)',
      '헤어라인 보강: 외곽을 캡의 1.5%만큼 키워 가장 가는 획이 캡의 3.1%',
      '자간: 글자쌍마다 사이 흰 면적이 같도록 맞춤(면적법), 단어 사이도 같은 방식',
      '한글: 함렛 250을 가로로 끌어 세로획만 굵히고 가로획은 가늘게 두어 라틴과 같은 세로 강세. 크기는 라틴 캡의 52%',
      '모노그램: M의 굵은 오른쪽 세로획을 빼고 N의 가는 세로획 하나를 같이 씀(| \\ / | \\ |)',
    ],
  },
  B: {
    name: 'B  글리픽',
    base: 'Marcellus 외곽선(대비 강화) + 한글 Noto Serif KR 450',
    mood: '돌에 새긴 듯 획 끝이 살짝 퍼지는 글리픽 대문자. 주얼리 부티크·호텔의 조용한 고급감.',
    custom: [
      '대비 강화: 모든 획을 캡의 3.4% 깎은 뒤 가로로 같은 만큼 끌어, 세로획 굵기는 그대로 두고 가로획과 곡선의 가는 쪽만 얇게',
      '벌어진 M과 뾰족한 꼭짓점은 살리고, 면적법 자간을 넓게',
      '한글: Noto Serif KR 450, 라틴 캡의 50%, 자간을 넓혀 라틴의 넓은 간격에 맞춤',
      '모노그램: M의 벌어진 오른쪽 다리를 N의 왼쪽 세로획에 바짝 붙임: 바닥에서 거의 닿고(캡의 4%) 위로 V자로 갈라짐',
    ],
  },
  C: {
    name: 'C  톨 디도네',
    base: 'Noto Serif Display(폭 70, 굵기 420) 외곽선 + 한글 함렛 250(가로 86%)',
    mood: '좁고 높은 패션 매거진·쇼윈도 레터링. 같은 폭에서 글자가 가장 커서 상단바에 유리.',
    custom: [
      'M의 꼭짓점을 캡하이트 28% 높이로 들어 올림: 가운데 V를 직선 두 획으로 다시 그림(획 굵기·윗부분 각도는 원래 글자 그대로)',
      '헤어라인 보강(캡의 1.6%), 면적법 자간을 촘촘하게',
      '한글: 함렛을 가로 86%로 좁혀 라틴 비례에 맞추고, 가로로 끌어 세로 강세',
      '모노그램: 들어 올린 M과 N이 세로획 하나를 같이 씀',
    ],
  },
};

// Header wordmark height (CSS px): each option sized so the mark is ~170px wide in the 206px slot.
const HEAD_W = 170;
const headH = (k) => Math.min(22, Math.round((HEAD_W / ratio(k, 'wordmark')) * 2) / 2);
const LOCK_W = 210; // lockup width on the start screen

const search = '<svg viewBox="0 0 24 24" width="23" height="23" fill="none" stroke="#111" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5l5 5"/></svg>';
const status = '<div class="status"><b>9:41</b><span><i></i><i></i><i class="bat"></i></span></div>';
const fgImg = (k, size) => `<div style="width:${size}px;height:${size}px">${svg(k, 'icon_foreground').replace('<svg', `<svg width="${size}" height="${size}" style="display:block"`)}</div>`;
// launcher: the 108dp canvas is shown through a 72dp window (the mask), like the launcher does
const launcher = (k, size, shape) => `<div class="ic ${shape}" style="width:${size}px;height:${size}px"><div style="position:absolute;left:${-size / 4}px;top:${-size / 4}px">${fgImg(k, size * 1.5)}</div></div>`;

function section(k) {
  const o = OPT[k];
  const hh = headH(k);
  const lockH = LOCK_W / ratio(k, 'lockup');
  return `<section class="opt">
  <div class="col info">
    <h2>${o.name}${o.pick ? '<span class="pick">추천</span>' : ''}</h2>
    <p class="base">${o.base}</p>
    <p class="mood">${o.mood}</p>
    <div class="spec big">${svg(k, 'wordmark').replace('<svg', '<svg style="height:44px;width:auto;display:block"')}</div>
    <div class="row2">
      <div class="spec">${svg(k, 'lockup').replace('<svg', '<svg style="height:64px;width:auto;display:block"')}</div>
      <div class="spec">${svg(k, 'monogram').replace('<svg', '<svg style="height:64px;width:auto;display:block"')}</div>
    </div>
    <ul>${o.custom.map((c) => `<li>${c}</li>`).join('')}</ul>
    <p class="m">상단바 마크 높이 ${hh}px (폭 ${Math.round(hh * ratio(k, 'wordmark'))}px) · 가장 가는 획 = 캡하이트의 ${(meta[k].wordmark.thinnest / 10).toFixed(1)}% → ${(meta[k].wordmark.thinnest / 1000 * hh * 3).toFixed(1)}px(3x 화면)</p>
  </div>
  <div class="col">
    <div class="cap">상단바 · 390px 폰, 실제 크기</div>
    <div class="phone short">${status}
      <header class="topbar"><div></div><div class="wm" style="height:${hh}px">${svg(k, 'wordmark').replace('<svg', `<svg style="height:${hh}px;width:auto;display:block"`)}</div><div class="r">${search}</div></header>
      <div class="content"><div class="hero"></div><div class="h2">이번 주 메종 노트 인덱스</div><div class="meta">판매량이 아닌 에디터 기준 · 12월 4주</div>
      <div class="cards"><div></div><div></div><div></div></div></div>
    </div>
    <div class="cap" style="margin-top:22px">런처 아이콘 · 48dp(실제 크기)와 192px(xxxhdpi 비트맵 크기)</div>
    <div class="home">
      <div class="app">${launcher(k, 48, 'circle')}<span>메종 노트</span></div>
      <div class="app">${launcher(k, 48, 'squircle')}<span>메종 노트</span></div>
      <div class="app">${launcher(k, 48, 'square')}<span>메종 노트</span></div>
      <div class="app big">${launcher(k, 96, 'squircle')}<span>192px</span></div>
    </div>
  </div>
  <div class="col">
    <div class="cap">시작·소개 화면 · 로크업 폭 ${LOCK_W}px</div>
    <div class="phone tall">${status}<div class="center">${svg(k, 'lockup').replace('<svg', `<svg style="width:${LOCK_W}px;height:${lockH}px;display:block"`)}</div></div>
  </div>
  <div class="col">
    <div class="cap">안드로이드 12+ 시스템 스플래시 · 아이콘 288dp</div>
    <div class="phone tall">${status}<div class="center">${fgImg(k, 288)}</div></div>
  </div>
</section>`;
}

const html = `<!doctype html><html lang="ko"><head><meta charset="utf-8"><style>
@font-face{font-family:P;src:url('${font('Pretendard-Regular.subset.woff2')}');font-weight:400}
@font-face{font-family:P;src:url('${font('Pretendard-SemiBold.subset.woff2')}');font-weight:600}
*{box-sizing:border-box}
body{margin:0;background:#EFEEEB;font-family:P,'Noto Sans KR',sans-serif;color:#111;width:2080px}
.top{padding:36px 40px 8px;display:flex;justify-content:space-between;align-items:baseline}
.top h1{font-size:22px;font-weight:600;margin:0}.top p{margin:0;font-size:14px;color:#555}
.opt{display:flex;gap:28px;margin:22px 40px;padding:28px;background:#F7F6F4;border:1px solid #E2E0DC}
.col{flex:none}.info{width:620px;padding-right:8px}
.info h2{margin:0 0 6px;font-size:20px;font-weight:600;letter-spacing:.02em}
.pick{display:inline-block;margin-left:10px;padding:2px 8px;font-size:12px;font-weight:600;color:#fff;background:#111;vertical-align:3px;letter-spacing:0}
.base{margin:0 0 4px;font-size:13px;color:#555}.mood{margin:0 0 18px;font-size:14px;line-height:1.55}
.spec{background:#fff;padding:22px 24px;border:1px solid #E6E6E6;margin-bottom:12px;display:flex;justify-content:center}
.spec.big{padding:30px 24px}
.row2{display:flex;gap:12px}.row2 .spec{flex:1;align-items:center}
ul{margin:8px 0 10px;padding-left:18px;font-size:13px;line-height:1.6;color:#333}li{margin-bottom:3px}
.m{font-size:12.5px;color:#6B6B6B;margin:0}
.cap{font-size:12.5px;color:#6B6B6B;margin-bottom:8px}
.phone{width:390px;background:#fff;border:1px solid #DDD;border-radius:28px;overflow:hidden;position:relative}
.phone.short{height:410px}.phone.tall{height:760px}
.status{height:44px;display:flex;justify-content:space-between;align-items:center;padding:0 26px 0 30px;font-size:15px}
.status span{display:flex;gap:5px}.status i{display:block;width:16px;height:10px;background:#111;border-radius:2px}.status i.bat{width:24px}
.topbar{height:52px;display:grid;grid-template-columns:88px 1fr 88px;align-items:center;padding:0 4px;border-bottom:1px solid #D9C7A6}
.topbar .wm{display:flex;justify-content:center;align-items:center}.topbar .r{display:flex;justify-content:flex-end;padding-right:10px}
.content{padding:0 16px}.hero{height:170px;background:#F2F2F0;margin:0 -16px 18px}
.h2{font-size:18px;font-weight:600;letter-spacing:-.01em}.meta{font-size:12.5px;color:#6B6B6B;margin-top:4px}
.cards{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin-top:14px}.cards div{height:90px;background:#F2F2F0}
.center{position:absolute;inset:44px 0 0;display:flex;align-items:center;justify-content:center;padding-bottom:44px}
.home{width:390px;height:170px;border-radius:20px;background:linear-gradient(160deg,#C9CDD3,#AEB4BC);display:flex;align-items:center;justify-content:space-around;padding:0 14px}
.app{display:flex;flex-direction:column;align-items:center;gap:7px}.app span{font-size:12px;color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.35)}
.ic{position:relative;overflow:hidden;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.18)}
.ic.circle{border-radius:50%}.ic.squircle{border-radius:30%}.ic.square{border-radius:12%}
</style></head><body>
<div class="top"><h1>MAISON NOTE 아이덴티티 v3 · 3안 비교</h1><p>모든 화면 요소는 실제 크기(1 CSS px = 1dp, 2배 해상도로 캡처). 잉크 #111111, 흰 바탕.</p></div>
${Object.keys(OPT).filter((k) => meta[k]).map(section).join('\n')}
</body></html>`;

const PAGE = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'mn-board-')), 'board.html');
fs.writeFileSync(PAGE, html);
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 2080, height: 1200 }, deviceScaleFactor: 2 });
  await page.goto('file://' + PAGE);
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: PNG, fullPage: true });
  await browser.close();
  console.log('wrote', PNG);
})().catch((e) => { console.error(e); process.exit(1); });
