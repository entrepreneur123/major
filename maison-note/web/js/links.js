// Where an item's links lead. The app sells nothing: every link opens an outside page, and each one
// says what it is (the brand's own site, a shop, or a page we only read to check facts).
// AFFILIATE: shops we would earn a commission from. Empty today. A host listed here gets the
// disclosure text next to its link automatically (see linkRows), so a paid link can never go unmarked.
export const AFFILIATE = new Set([]);
export const AFF_TEXT = '광고 · 이 링크로 사면 메종 노트가 수수료를 받습니다'; // shown before the link; "제휴 링크" or "받을 수 있어요" alone is not enough (docs/legal_notes.md 2)

// Shops seen as item sources. Only shops that publish regular list prices for new goods.
const SHOPS = {
  'ssense.com': 'SSENSE', 'lookfantastic.com': '룩판타스틱', 'mytheresa.com': '마이테레사', 'harryrosen.com': '해리로젠', 'bluemercury.com': '블루머큐리',
  'parfumdreams.de': 'parfumdreams', 'nordstrom.com': '노드스트롬', 'mecca.com': 'MECCA', 'braun-hamburg.com': '브라운 함부르크', 'cultbeauty.co.uk': '컬트뷰티',
  'zappos.com': '자포스', 'bucherer.com': '부커러', 'lepage.fr': '르파주', 'scp.co.uk': 'SCP', 'goldsmiths.co.uk': '골드스미스', 'ulta.com': '울타 뷰티', 'modaoperandi.com': '모다 오페란디', 'doverstreetmarket.com': '도버 스트리트 마켓', 'breuninger.com': '브로이닝어', 'net-a-porter.com': '네타포르테',
  'markenkoffer.de': 'Markenkoffer', 'blueingreensoho.com': '블루 인 그린', 'harrods.com': '해러즈', 'farfetch.com': '파페치', 'gearys.com': '기어리스', 'kurly.com': '컬리', 'ssfshop.com': 'SSF샵',
  'levelshoes.com': '레벨 슈즈', 'fredericmalle.co.kr': '프레데릭 말 한국몰', 'lanecrawford.com': '레인 크로퍼드', 'lanecrawford.com.hk': '레인 크로퍼드', 'feuilleshop.com': 'Feuille', 'bloomingdales.com': '블루밍데일스',
  'finnishdesignshop.com': '피니시 디자인 숍', 'watchesofswitzerland.com': '워치스 오브 스위스', 'exquisitetimepieces.com': 'Exquisite Timepieces', 'flannels.com': '플란넬스',
  'fashionclinic.com': '패션 클리닉', '24s.com': '24S', 'shop.simon.com': '사이먼', 'selfridges.com': '셀프리지스', 'thehourglass.com': '더 아워 글라스', 'saksfifthavenue.com': '삭스 피프스 애비뉴',
  'bergdorfgoodman.com': '버그도프 굿맨', 'neimanmarcus.com': '니만 마커스', 'libertylondon.com': '리버티', 'spacenk.com': '스페이스 NK', 'sephora.com': '세포라', 'mrporter.com': '미스터 포터',
  'end.com': 'END.', 'endclothing.com': 'END.', 'ssg.com': 'SSG닷컴', 'lotteon.com': '롯데온', 'thehyundai.com': '더현대닷컴', 'hmall.com': '현대H몰', 'wconcept.co.kr': 'W컨셉', '29cm.co.kr': '29CM',
  'luisaviaroma.com': '루이자비아로마', 'matchesfashion.com': '매치스', 'brownsfashion.com': '브라운스', 'huckberry.com': 'Huckberry', 'galerieslafayette.com': '갤러리 라파예트',
  'harveynichols.com': '하비 니콜스', 'italist.com': 'italist', 'overthemoon.com': 'Over The Moon', 'bonadea.com': 'Bonadea', 'kenroindustries.com': 'Kenro Industries', 'pens.it': 'Pens.it', 'bertramsinkwell.com': "Bertram's Inkwell",
  'sephora.co.uk': '세포라', 'gouletpens.com': 'Goulet Pens', 'penheaven.co.uk': 'Pen Heaven', 'missing-pen.com': 'Missing Pen', 'twentytwentyone.com': 'twentytwentyone',
  'bloomingdales.ae': '블루밍데일스', '2modern.com': '2Modern', 'inspyerlighting.co.uk': 'Inspyer Lighting', 'sideshow.com': 'Sideshow', 'johnlewis.com': '존 루이스', 'zalando.co.uk': '잘란도', 'wardow.com': 'Wardow', 'seikoboutique.co.kr': '세이코 부티크', 'careofcarl.com': 'Care of Carl', 'doublemonk.com': 'Double Monk', 'eurooptica.com': 'EuroOptica', 'fashioneyewear.com': 'Fashion Eyewear', 'josephstores.com': 'josephstores.com',
};
// Pages read to check facts (press, reference works, watch media, auction archives). Not places to buy.
const READS = {
  'allurekorea.com': '얼루어 코리아',
  'zdnet.co.kr': '지디넷코리아', 'news-wa.com': '뉴스와', 'viva100.com': '브릿지경제', 'autoview.co.kr': '오토뷰', 'v.daum.net': '다음 뉴스', 'asiae.co.kr': '아시아경제', 'electrek.co': 'Electrek', 'motor1.com': 'Motor1', 'carandclassic.com': 'Car & Classic', 'autoexpress.co.uk': 'Auto Express', 'jancisrobinson.com': 'JancisRobinson.com', 'decanter.com': '디캔터', 'hifinews.com': 'Hi-Fi News', 'spearswms.com': "Spear's", 'fstoppers.com': 'Fstoppers', 'imaging-resource.com': 'Imaging Resource', 'petapixel.com': 'PetaPixel', 'habitusliving.com': 'Habitus Living', 'whathifi.com': 'What Hi-Fi?',
  'christies.com': '크리스티', 'highsnobiety.com': '하이스노바이어티', 'collections.vam.ac.uk': 'V&A 박물관', 'commons.wikimedia.org': '위키미디어 공용', 'fountainpen.de': 'fountainpen.de', 'thesnifftest.co.uk': 'The Sniff Test', 'wallpaper.com': '월페이퍼',
  'wkorea.com': '더블유 코리아', 'cosmopolitan.co.kr': '코스모폴리탄 코리아', 'khan.co.kr': '경향신문', 'insight.co.kr': '인사이트',
  'wikipedia.org': '위키백과', 'architonic.com': '아키토닉', 'no-ga.com': 'NO GA', 'fratellowatches.com': '프라텔로', 'watchesbysjx.com': 'SJX 워치스', 'santaeulalia.com': '산타 에우랄리아', 'christies.com.cn': '크리스티', 'ginzaxiaoma.com': '긴자 샤오마', 'monochrome-watches.com': '모노크롬 워치스', 'thejewelleryeditor.com': '더 주얼리 에디터', 'pursebop.com': 'PurseBop', 'purseblog.com': 'PurseBlog', 'watchonista.com': '워치오니스타',
  'gphg.org': '제네바 시계 그랑프리(GPHG)', 'newsis.com': '뉴시스', 'gqkorea.co.kr': 'GQ 코리아', 'lvmh.com': 'LVMH 그룹', 'sothebys.com': '소더비', 'biz.sbs.co.kr': 'SBS Biz', 'whowhatwear.com': 'Who What Wear',
  'marieclaire.co.uk': '마리끌레르 영국', 'marieclaire.com': '마리끌레르', 'manofmany.com': 'Man of Many', 'openers.jp': 'OPENERS', 'vogue.com': '보그', 'vogue.co.kr': '보그 코리아', 'wwd.com': 'WWD', 'fashionunited.com': '패션유나이티드',
  'hodinkee.com': '호딩키', 'metmuseum.org': '메트로폴리탄 미술관', 'hypebeast.com': '하입비스트', 'hypebeast.kr': '하입비스트 코리아', 'yna.co.kr': '연합뉴스', 'fnnews.com': '파이낸셜뉴스', 'mk.co.kr': '매일경제', 'chosun.com': '조선일보', 'joongang.co.kr': '중앙일보', 'elle.co.kr': '엘르 코리아', 'harpersbazaar.co.kr': '하퍼스 바자 코리아', 'fortunekorea.co.kr': '포춘코리아', 'biz.heraldcorp.com': '헤럴드경제', 'heraldk.com': '헤럴드경제 미주판', 'dazeddigital.com': '데이즈드', 'marieclairekorea.com': '마리끌레르 코리아', 'mattressclarity.com': 'Mattress Clarity', 'ablogtowatch.com': 'aBlogtoWatch', 'hankyung.com': '한국경제', 'nicekicks.com': 'Nice Kicks', 'inspostyle.com': 'inspostyle.com', 'theglamandglitter.com': 'The Glam and Glitter', 'justfreshkicks.com': 'JustFreshKicks', 'image.ie': 'IMAGE 매거진', 'esquirekorea.co.kr': '에스콰이어 코리아',
};
// Pages used to check facts that we do not link to: resale and rental shops, and sellers we could not identify.
const NOLINK = ['fashionphile.com', 'bagborroworsteal.com', 'hautesecretshoppers.com', 'naiseshopper.com', 'mayfeyr.com', 'chrono24.com', 'ginzaxiaoma.com'];
export const noLink = (p) => NOLINK.some((d) => under(host(p.src || ''), d));
// Official sites whose address does not contain the brand's id.
const OWN = { 'saint-laurent': ['ysl.com', 'yslbeauty.com', 'yslbeautyus.com', 'yslbeautykr.com'], 'pappy-van-winkle': ['buffalotracedistillery.com'], mfk: ['franciskurkdjian.com'], 'emporio-armani': ['armani.com'], 'giorgio-armani': ['armani.com', 'armanibeauty.com', 'giorgioarmanibeauty-usa.com'], 'a-lange-sohne': ['alange-soehne.com'], 'van-cleef': ['vancleefarpels.com'], 'comme-des-garcons': ['comme-des-garcons-parfum.com'] };

export const host = (u) => { try { return new URL(u).hostname.replace(/^www\d?\./, ''); } catch { return ''; } };
const under = (h, d) => h === d || h.endsWith(`.${d}`);
/** Would we earn from this link? Sub-domains count too, so none can go out unmarked. */
export const isPaid = (url) => [...AFFILIATE].some((d) => under(host(url), d));
const pick = (map, h) => { for (const d of Object.keys(map)) if (under(h, d)) return map[d]; return ''; };
/** The registrable part of a host name ("kr.burberry.com" -> "burberry", "mulberry.co.uk" -> "mulberry"). */
const core = (h) => { const x = h.split('.'); const i = x.length > 2 && /^(co|com|or|ne)$/.test(x[x.length - 2]) ? x.length - 3 : x.length - 2; return (x[i] || '').replace(/-/g, ''); };

/** Is the page on the brand's own site? */
export function isOfficial(url, b) {
  const h = host(url);
  if (!h || pick(SHOPS, h) || pick(READS, h)) return false;
  if ((OWN[b.id] || []).some((d) => under(h, d))) return true;
  const w = host(b.web || '');
  if (w && core(w) === core(h)) return true;
  const slug = b.id.replace(/-/g, '');
  return slug.length > 3 && core(h).includes(slug);
}

/**
 * Links of an item, best first: [{ kind: 'official'|'home'|'find'|'shop'|'read', t, d, url, aff }].
 * official = this very item on the brand's site, home = the brand's site, find = a search limited to
 * that site, shop = a retailer's page, read = a page we only used to check facts.
 */
export function itemLinks(p, b) {
  const out = [];
  const h = host(p.src || '');
  const own = p.src && isOfficial(p.src, b) && p.src !== b.web && new URL(p.src).pathname.length > 1; // the home page is not an item page
  if (own) out.push({ kind: 'official', t: '공식 상품 페이지', d: `${b.k} 공식 사이트에서 사진, 색상, 재고 보기`, url: p.src });
  if (b.web) out.push({ kind: 'home', t: `${b.k} 공식 홈페이지`, d: own ? '매장 찾기와 다른 상품' : '정가와 재고는 여기서 확인해 주세요', url: /^https:\/\/[^/]+$/.test(b.web) ? `${b.web}/` : b.web });
  if (!own && b.web) out.push({ kind: 'find', t: '공식 사이트에서 이 상품 찾기', d: `구글에서 ${host(b.web)} 안만 검색해요`, url: `https://www.google.com/search?q=${encodeURIComponent(`site:${host(b.web)} ${p.n}`)}` });
  if (p.src && !own && !noLink(p)) {
    const shop = pick(SHOPS, h);
    if (isOfficial(p.src, b)) return out.length ? out : [{ kind: 'home', t: `${b.k} 공식 홈페이지`, d: '정가와 재고는 여기서 확인해 주세요', url: p.src }];
    if (shop) out.push({ kind: 'shop', t: `${shop}에서 보기`, d: `판매처 페이지 · ${h}`, url: p.src });
    else out.push({ kind: 'read', t: `${pick(READS, h) || h} 자료`, d: '상품 정보를 확인한 곳이에요. 판매처가 아니에요', url: p.src });
  }
  return out.map((x) => ({ ...x, aff: isPaid(x.url) }));
}
// Sites that refuse automated reading: we link to the page but could not open it ourselves, and the item page says so.
const UNREAD = ['gucci.com', 'bulgari.com', 'tagheuer.com', 'jomalone.co.kr', 'perfumesloewe.com', 'louisvuitton.com', 'dior.com', 'chanel.com', 'celine.com', 'ysl.com', 'hermes.com', 'christianlouboutin.com', 'jimmychoo.com', 'rogervivier.com', 'johnlobb.com', 'purseblog.com', '24s.com', 'net-a-porter.com', 'harrods.com', 'selfridges.com', 'bloomingdales.com'];
/** Could the source page not be opened when the item was written? (A checked price means it was.) */
export const unread = (p) => !p.pAt && UNREAD.some((d) => under(host(p.src || ''), d));
/** Hosts of item sources that are in none of the lists (used by the tests to keep the lists complete). */
export const unknownHost = (p, b) => { const h = host(p.src || ''); return h && !noLink(p) && !isOfficial(p.src, b) && !pick(SHOPS, h) && !pick(READS, h) ? h : ''; };
