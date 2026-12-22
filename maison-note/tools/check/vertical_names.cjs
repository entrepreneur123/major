// every product page at 360 px: does the vertical line stay inside the picture height and its column?
const { chromium } = require('playwright');
(async()=>{const b=await chromium.launch();const W=+(process.argv[2]||360);const { PRODUCTS }=await import(require('path').resolve(__dirname,'../../web/js/data.js'));
const q=PRODUCTS.map(p=>p.id);const bad=[];
await Promise.all(Array.from({length:4},async()=>{const c=await b.newContext({locale:'ko-KR',viewport:{width:W,height:760},hasTouch:true,isMobile:true});const p=await c.newPage();await p.goto('http://127.0.0.1:8765/web/index.html#/');await p.waitForTimeout(500);
 while(q.length){const ids=q.splice(0,60);bad.push(...await p.evaluate(async(ids)=>{const o=[];for(const id of ids){location.hash='#/p/'+id;await new Promise(r=>setTimeout(r,25));const v=document.querySelector('.vn'),s=document.querySelector('.stage');if(!v||!s){o.push([id,'none']);continue}const a=v.getBoundingClientRect(),t=s.getBoundingClientRect();
 const r=document.createRange();r.selectNodeContents(v);const x=r.getBoundingClientRect();if(x.bottom>t.bottom+1||x.left<t.right-58-1||document.documentElement.scrollWidth>innerWidth)o.push([id,v.textContent.length,Math.round(x.height),Math.round(t.height),Math.round(x.width),document.documentElement.scrollWidth])}return o},ids))}}));
console.log(bad.length,JSON.stringify(bad.slice(0,15)));await b.close()})()
