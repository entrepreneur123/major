const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const Z=+process.argv[2]||1.3;
const p=await (await b.newContext({locale:'ko-KR',viewport:{width:360,height:780},deviceScaleFactor:1})).newPage();
for(const [n,u] of Object.entries({home:'#/',x:'#/info/index'})){
await p.goto('about:blank');await p.goto('http://127.0.0.1:8765/web/index.html'+u);await p.waitForTimeout(1500);
const r=await p.evaluate(async(Z)=>{const all=[...document.querySelectorAll('body *')];const fs=all.map(e=>parseFloat(getComputedStyle(e).fontSize));const base=parseFloat(getComputedStyle(document.body).fontSize);document.body.style.fontSize=base*Z+'px';all.forEach((e,i)=>{e.style.fontSize=fs[i]*Z+'px'});await new Promise(r=>setTimeout(r,200));
const bad=[];for(const e of all){if(!e.offsetParent||e.closest('.sr-only'))continue;const own=[...e.childNodes].some(n=>n.nodeType===3&&n.textContent.trim());if(!own)continue;const c=getComputedStyle(e);const rg=document.createRange();rg.selectNodeContents(e);const t=rg.getBoundingClientRect();const pr=e.parentElement.getBoundingClientRect();if((t.width>pr.width+2&&c.overflowX==='visible')||(e.scrollWidth>e.clientWidth+2&&c.overflow!=='visible'&&c.textOverflow!=='ellipsis'&&c.webkitLineClamp==='none'))bad.push((e.className||e.tagName)+':'+e.textContent.trim().slice(0,14)+` ${Math.round(t.width)}>${Math.round(pr.width)}`);}
return {side:document.documentElement.scrollWidth-innerWidth,bad:[...new Set(bad)].slice(0,9),n:bad.length}},Z);
console.log(n,JSON.stringify(r));await p.screenshot({path:require('path').resolve(__dirname,`../../.work/z_${n}.png`)});}
await b.close()})()
