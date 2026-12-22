// Korean words in the program's own source that the dictionary and rules cannot translate
import fs from 'fs'; import path from 'path';
const R=new URL('../../web/js/',import.meta.url).pathname; const L=process.argv[2]||'en';
const {finder}=await import(R+'lang/rules.js').then(m=>m); const d=(await import(R+`lang/${L}.js`)).default;
const {PRODUCTS,BRANDS}=await import(R+'data.js');
const dict=new Map(Object.entries(d)); for(const p of PRODUCTS) if(!dict.has(p.k)) dict.set(p.k,p.n); for(const b of BRANDS) dict.set(b.k,b.n);
const f=finder(dict,L,{krw:s=>s,man:s=>s,range:(a,b)=>a+b});
const files=[...fs.readdirSync(R).filter(x=>x.endsWith('.js')&&!/^(catalog|details|editorial|deep|voices|media|data|tax|rules|i18n|engine)\.js$/.test(x)),...fs.readdirSync(R+'views').map(x=>'views/'+x)];
const out=[];
for(const x of files){ let s=fs.readFileSync(R+x,'utf8').replace(/\/\*[\s\S]*?\*\//g,'').replace(/(^|\s)\/\/.*$/gm,'');
  s=s.replace(/\$\{(?:[^{}]|\{(?:[^{}]|\{[^{}]*\})*\})*\}/g,m=>/[가-힣]/.test(m)?'>'+m.slice(2,-1)+'<':'\u0001');
  for(const t of s.split(/[<>'"`]|\\n/)){ const k=t.replace(/\s+/g,' ').trim(); if(!/[가-힣]/.test(k)||k.includes('=')&&k.length>120) continue;
    const probe=k.replace(/\u0001/g,'12'); const a=f(probe), b=k.includes('\u0001')?f(k.replace(/\u0001/g,'Chanel')):null; if(a===null&&!b) out.push(x+'\t'+k.replace(/\u0001/g,'{}')); } }
console.log([...new Set(out)].join('\n')); console.error(out.length);
