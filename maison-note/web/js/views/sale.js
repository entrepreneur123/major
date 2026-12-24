// Sale: the items that cost less than their list price in the brands' own shops right now, as one list with the filters and
// orders of the shop screen. Everything about how it was read waits behind "세일 안내"; what is older than a week is gone.
import { SORTS } from '../data.js';
import { topbar, searchBtn, homeNav, empty } from '../comp.js';
import { offers } from '../engine.js';
import { readOn, saleNotes } from '../sales.js';
import { openSheet } from '../ui.js';
import { listing } from './shop.js';

const PICK = [['editor', '추천순'], ['off'], ['priceAsc'], ['priceDesc'], ['name']].map(([id, label]) => ({ id, label: label || SORTS.find((s) => s.id === id).label }));
const day = () => readOn().slice(5).replace('-', '.').replace(/^0/, '');
const notes = () => openSheet({ title: '세일 안내', body: `<ul class="notes">${saleNotes().map((x) => `<li>${x}</li>`).join('')}</ul>` });

export default function sale(ctx) {
  const any = offers().size > 0;
  return listing(ctx, {
    top: `${topbar({ home: true, right: searchBtn() })}${homeNav('sale')}<h2 class="sr-only">세일</h2>`,
    base: { sl: ['on'] }, order: 'mix', sorts: PICK, title: '세일',
    meta: () => `<button class="tx" data-notes>${day()} 확인 · 안내</button>`,
    none: any ? null : () => empty('최근 7일 안에 확인한 세일 상품이 없어요.<br>지난 세일은 보여 드리지 않아요.', { action: '<a class="btn sm" href="#/shop">상품 보러 가기</a>' }),
    click: (e) => { if (!e.target.closest('[data-notes]')) return false; notes(); return true; },
  });
}
