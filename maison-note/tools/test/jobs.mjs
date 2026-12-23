// Every screen of the app as a list of jobs { h: address, fn: view, params, qs }. Runs in the page (content.cjs, strings.cjs).
export default async function build(at) {
    const load = async (p) => import(at(`js/${p}.js`));
    const [D, E, ED, S] = await Promise.all(['data', 'engine', 'editorial', 'store'].map(load));
    await Promise.all([D.loadDetails(), (await load('prices')).loadMarket()]); await D.loadItems(D.PRODUCTS.map((p) => p.id)); // every item page is looked at
    const V = {};
    for (const n of ['home', 'category', 'type', 'guide', 'shop', 'product', 'brands', 'brand', 'brandstory', 'theme', 'index', 'search', 'saved', 'settings', 'sale', 'info', 'known', 'compare', 'price', 'archive', 'looks', 'find']) V[n] = (await load(`views/${n}`)).default;
    const [K, SIM] = await Promise.all(['links', 'similar'].map(load)); const T = await load('views/trend'); const L = await load('views/lists'); const C = await load('views/talk'); const Q = await load('talkdata'); const DP = await load('views/deep'); const { DEEP } = await load('deep');
    await V.looks.load();
    const ids = (a) => a.map((x) => x.id);
    const KIND = { age: 'age', mood: 'mood', occasion: 'occasion', pattern: 'pattern', material: 'material' };
    const jobs = [];
    const add = (h, fn, params = [], qs = '') => jobs.push({ h, fn, params, qs });
    add('/', V.home); add('/trend', T.trends); add('/themes', L.themes); add('/terms', L.terms); add('/brands', V.brands); add('/brands', V.brands, [], 'w=1'); add('/index', V.index); for (const v of ['', 'v=brand', 'v=seen']) add('/wish', V.saved, [], v); add('/sale', V.sale); for (const v of ['v=move', 'v=move&d=down', 'v=move&all=1', 'v=world', 'v=tax', 'v=tax&k=watch&cur=USD&n=9000&ship=50', 'v=tax&k=shoes&cur=EUR&n=100']) add('/price', V.price, [], v); add('/looks', V.looks); for (const k of ['outer', 'top', 'bottom', 'dress', 'bag', 'shoes', 'jewelry', 'acc']) add('/looks', V.looks, [], `g=W&k=${k}`); add('/settings', V.settings); add('/search', V.search);
    for (const v of ['hot', 'news', 'korea', 'report']) add('/trend', T.trends, [], `v=${v}`);
    for (const v of [...ids(D.TAX.cat), 'age', 'mood', 'occasion', 'price', 'trend', 'theme', 'color', 'material', 'pattern', 'logo', 'decade', 'house']) add('/cat', V.category, [], `v=${v}`);
    for (const c of D.TAX.cat) { add('/shop', V.shop, [], `c=${c.id}`); for (const s of c.subs) add(`/type/${s.id}`, V.type, [s.id]); }
    for (const k of Object.keys(KIND)) for (const x of D.TAX[k]) add(`/g/${k}/${x.id}`, V.guide, [k, x.id]);
    for (const p of D.PRODUCTS) add(`/p/${p.id}`, V.product, [p.id]);
    for (const b of D.BRANDS) { add(`/b/${b.id}`, V.brand, [b.id]); add(`/b/${b.id}/about`, V.brandstory, [b.id]); for (const c of new Set(E.itemsOf(b.id).map((p) => p.c))) add(`/b/${b.id}`, V.brand, [b.id], `c=${c}`); }
    add('/archive', V.archive); for (const k of ['lim', 'end']) add('/archive', V.archive, [], `v=${k}`); add('/deep', DP.default); for (const t of DEEP) add(`/deep/${t.id}`, DP.topic || DP.default, [t.id]);
    add('/price', V.price); for (const c of D.TAX.cat) { add('/price', V.price, [], `c=${c.id}`); for (const s of c.subs) add('/price', V.price, [], `c=${c.id}&s=${s.id}`); }
    for (const v of ['', 'v=vote', 'v=post', 'v=press', 'v=post&b=care', 'v=mine']) add('/talk', C.default, [], v); for (const x of [...Q.TOPICS, ...Q.SAMPLES]) add(`/talk/${x.id}`, C.thread, [x.id]);
    add('/find', V.find); for (const c of D.TAX.cat) for (const n of [1, 2, 3, 4, 5, 6]) add('/find', V.find, [], `c=${c.id}&n=${n}`); for (const q of ['c=bag&g=W&pr=b1,b2,b3,b4,b5,b6&o=office&z=qa4&lg=none&n=6', 'c=bag&g=M&z=q15&n=6', 'c=watch&pr=b1,b2&g=W&n=5']) add('/find', V.find, [], q); add('/price', V.price, [], 'v=move&w=1');
    add('/known', V.known); for (const c of D.TAX.cat) add('/known', V.known, [], `c=${c.id}`);
    add('/compare', V.compare); for (const p of D.PRODUCTS.filter((_, i) => i % 7 === 0)) add('/compare', V.compare, [], `ids=${[p, ...SIM.similar(p, 2)].map((x) => x.id).join(',')}`);
    for (const t of D.THEMES) add(`/t/${t.id}`, V.theme, [t.id]);
    for (const t of ED.TREND.trends) add(`/trend/${t.id}`, T.trend, [t.id]);
    for (const x of [...(ED.GUIDES.firsts || []), ...(ED.GUIDES.care || [])]) add(`/howto/${x.id}`, L.howto, [x.id]);
    for (const x of ['about', 'price', 'index', 'trend', 'guide', 'credits', 'licenses', 'grade', 'age', 'links', 'ads', 'talk', 'sale', 'tax', 'dates', 'care']) add(`/info/${x}`, V.info, [x]);
    return { D, E, ED, S, K, SIM, V, jobs };
}
