// one item for every well-known model of .work/famous.txt: with a picture first, then the plainest name
import fs from 'fs';
const L=fs.readFileSync('.work/cur.jsonl','utf8').trim().split('\n').map(JSON.parse);
const nz=t=>String(t).normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[’']/g,"'").replace(/[^a-z0-9가-힣' .+~]/g,' ').replace(/\s+/g,' ');
const M=await import('../../web/js/media.js');const R=[];
for(const l of fs.readFileSync('.work/famous.txt','utf8').split('\n')){const [b,r]=l.split('|');if(!r)continue;const I=L.filter(p=>p.b===b);const o=[];
 for(const n of r.split(';')){const w=nz(n).trim().split(' ').filter(Boolean);const h=I.filter(p=>{const t=' '+nz(p.n)+' ';return w.every(x=>t.includes(' '+x+' '))&&!p.end&&!o.some(q=>q.id===p.id)});
  const pic=p=>M.PHOTOS[p.id]||p.ph?1:0;h.sort((a,b)=>pic(b)-pic(a)||(b.pAt&&b.p?1:0)-(a.pAt&&a.p?1:0)||a.n.length-b.n.length);if(h[0])o.push({n,id:h[0].id,pic:pic(h[0]),k:h[0].k,c:h[0].c})}
 R.push({b,o})}
fs.writeFileSync('.work/lux/icons.json',JSON.stringify(R));let a=0,p=0;for(const x of R){a+=x.o.length;p+=x.o.filter(y=>y.pic).length}console.log(R.length,a,p);
for(const x of R.slice(0,24))console.log(x.b,x.o.map(y=>`${y.n}${y.pic?'':'✗'}→${y.k}`).join(' ; ').slice(0,900))
