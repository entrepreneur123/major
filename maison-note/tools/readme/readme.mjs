// fills readme.tpl.md with counted numbers and writes README.md; usage: node tools/readme/readme.mjs "<what was verified>" "<results>" [write]
import fs from 'node:fs';
const R=new URL('../../',import.meta.url).pathname;const S=R+'tools/readme/';
const D=await import(R+'web/js/data.js');await D.loadDetails();const T=(await import(R+'web/js/tax.js'));const M=await import(R+'web/js/media.js');const E=await import(R+'web/js/editorial.js');const C=await import(R+'web/js/engine.js');
const n=(x)=>x.toLocaleString('ko-KR');const TAX=T.TAX;
const ids=new Set(D.PRODUCTS.map(p=>p.id));
const per=TAX.cat.map(c=>`${c.label} ${n(D.PRODUCTS.filter(p=>p.c===c.id).length)}`).join(', ');
const used=(dim,get)=>TAX[dim].filter(t=>D.PRODUCTS.some(p=>[].concat(get(p)??[]).includes(t.id))).length;
const pics=Object.keys(M.PHOTOS).filter(i=>ids.has(i));const more=Object.entries(M.MORE).filter(([i])=>ids.has(i)).flatMap(([,l])=>l).length;
const roster=JSON.parse(fs.readFileSync(R+'tools/data/catalog/roster.json','utf8'));
const rl=new Set(Object.values(roster).flatMap(g=>g.brands||[]).map(x=>x.replace(/^\*/,'').split('|')[0])).size;
const OJ=JSON.parse(fs.readFileSync(R+'tools/photos/official.json','utf8'));const wornN=(l)=>l.filter(x=>/착용$/.test(x[2]||'')).length;const lines=fs.readdirSync(R+'web/js/d').filter(f=>/^f\d/.test(f));let sized=0;for(const f of lines){const{F}=await import(R+'web/js/d/'+f);sized+=F.filter(r=>r&&r[9]&&r[9].length).length;}
const IDS=new Set(D.PRODUCTS.map(p=>p.id));const OK=Object.entries(OJ).filter(([k])=>IDS.has(k)).map(x=>x[1]); // of the items in the app
const v={worn:n(OK.reduce((a,l)=>a+wornN(l),0)),wornitems:n(OK.filter(wornN).length),wornpage:n((await import(R+'web/js/worn.js')).WORN.length),shopbrands:n(Object.keys((await import(R+'web/js/shops.js')).SHOPS).length),sized:n(sized),own:n(D.PRODUCTS.filter(p=>!p.fx).length),fx:n(D.PRODUCTS.filter(p=>p.fx).length),date:new Date().toLocaleDateString('ko-KR',{timeZone:'Asia/Seoul',year:'numeric',month:'long',day:'numeric'}),brands:n(D.BRANDS.length),countries:new Set(D.BRANDS.map(b=>b.co)).size,products:n(D.PRODUCTS.length),bycat:per,
subs:TAX.cat.flatMap(c=>c.subs??[]).length||TAX.sub?.length,ages:TAX.age.length,moods:TAX.mood.length,occasions:TAX.occasion.length,materials:used('material',p=>p.mt),patterns:TAX.pattern.length,colors:TAX.color.length,prices:TAX.price.length,themes:D.THEMES.length,trends:E.TREND.trends.length,
checked:n(D.PRODUCTS.filter(p=>p.pAt).length),won:n(D.PRODUCTS.filter(p=>p.pAt&&!p.fp).length),abroad:n(D.PRODUCTS.filter(p=>p.fp).length),pictured:n(D.PRODUCTS.filter(D.hasPhoto).length),unseen:n(D.PRODUCTS.filter(p=>!p.on&&!p.end&&!p.av).length),photos:`${n(pics.length)}개에 ${n(pics.length+more)}장`,logos:D.BRANDS.filter(b=>M.LOGOS[b.id]).length,roster:n(rl),types:Object.keys(E.GUIDES?.types??{}).length,terms:(E.GUIDES?.terms??E.TERMS??[]).length,firsts:(E.GUIDES?.firsts??[]).length,care:(E.GUIDES?.care??[]).length,filters:C.DIMS?.length??Object.keys(C.FILTERS??{}).length,verify:process.argv[2]||'{{verify}}',results:process.argv[3]||''};
const {MARKET:MK}=await import(R+'web/js/market.js');Object.assign(v,{moves:MK.hist.length,world:Object.keys(MK.world).length,worldb:new Set(Object.keys(MK.world).map(i=>D.PRODUCTS.find(p=>p.id===i)?.b)).size,careb:Object.keys(MK.care).filter(b=>b!=='law').length,movedb:new Set(MK.moves.filter(m=>!m[6]&&m[1].length>4&&Number(m[1].slice(0,4))>=2024).map(m=>m[0])).size,measured:n(Object.keys(D.SIZES).length)});
const {RED}=await import(R+'web/js/reduced.js');{const ids2=Object.keys(RED.rows);const of=new Map(D.PRODUCTS.map(p=>[p.id,p.b]));Object.assign(v,{reduced:n(ids2.length),reducedb:new Set(ids2.map(i=>of.get(i))).size,reducedat:RED.at.at(-1)});}
console.log(v, Object.keys(E), Object.keys(E.GUIDES??{}), Object.keys(TAX), Object.keys(C).join(' '));
let t=fs.readFileSync(S+'readme.tpl.md','utf8').replace(/\{\{(\w+)\}\}/g,(m,k)=>v[k]??m);
if(process.argv[4]==='write')fs.writeFileSync(R+'README.md',t);
console.log('left',t.match(/\{\{\w+\}\}/g));
