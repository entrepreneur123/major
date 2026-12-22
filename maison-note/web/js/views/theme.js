// One curated theme: the rule behind it, and its items.
import { THEMES } from '../data.js';
import { themeProducts, themeOfWeek, filterFrom, serializeFilter, KEYS, optLabel } from '../engine.js';
import { topbar, searchBtn, pImg, heroPicks, grid, empty, footer } from '../comp.js';
import { esc } from '../ui.js';

export default function theme(ctx) {
  const t = THEMES.find((x) => x.id === ctx.params[0]);
  if (!t) return notFoundTheme();
  const items = themeProducts(t);
  const f = filterFrom(t.f);
  const ruleText = KEYS.flatMap((k) => f[k].map((v) => optLabel(k, v))).filter(Boolean).join(' · ');
  const isWeek = themeOfWeek().id === t.id;
  const html = `
${topbar({ back: true, title: '테마', right: searchBtn() })}
<header class="thead">
  ${items.length >= 3 ? `<div class="hero-img">${heroPicks(items).map((p) => pImg(p)).join('')}</div>` : items.length ? `<div class="pdp-stage">${pImg(items[0])}</div>` : ''}
  <div class="hero-txt">
    ${isWeek ? '<div class="kicker">이번 주 테마</div>' : ''}
    <h2 class="h1">${esc(t.ko)}</h2><p>${esc(t.desc)}</p>
    <p class="meta" style="margin-top:8px">선정 기준: ${esc(ruleText || '에디터 선정')} · 메종 노트 자체 기준</p>
  </div>
</header>
${items.length ? `<div class="result-meta" style="margin-top:14px"><span><b>${items.length}</b>개 아이템</span><a class="link" href="#/shop?${serializeFilter(f)}">필터로 더 좁혀보기</a></div>` : ''}
${items.length ? grid(items) : empty('이 테마에 해당하는 아이템이 아직 없어요.')}
${footer()}`;
  return { html, title: t.ko };
}

function notFoundTheme() {
  return { html: `${topbar({ back: true, title: '테마' })}${empty('찾는 테마가 없어요.', { action: '<a class="btn sm" href="#/">홈으로</a>' })}`, title: '테마' };
}
