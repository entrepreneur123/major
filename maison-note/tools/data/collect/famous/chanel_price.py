# Chanel items without a price: what the Korean page shows beside the name - an amount in won, or "가격 문의" -> .work/lux/chanel_price.jsonl
import json,re,sys,time,os,html;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
C=[json.loads(l) for l in open('.work/cur.jsonl')];L=[(p['id'],p['src']) for p in C if p['b']=='chanel' and not p.get('p') and '/kr/' in (p.get('src') or '') and not p.get('end')]
F='.work/lux/chanel_price.jsonl';D={json.loads(l)['id'] for l in open(F)} if os.path.exists(F) else set();o=open(F,'a');bad=0;print(len(L),flush=True)
for i,u in L:
    if i in D:continue
    try:s,go,t=fetch.get(u,20);bad=0
    except Exception as e:
        bad+=1;print(i,str(e)[:40],flush=True)
        if re.search('403|429',str(e)) or bad>5:break
        continue
    ref=u.rstrip('/').split('/')[-2];x=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',re.sub(r'(?s)<(script|style|noscript|svg)[^>]*>.*?</\1>',' ',t))));r={'id':i,'u':u,'go':go}
    if ref not in go and ref not in t:r['gone']=1
    else:
        h=re.search(r'(?s)<h1[^>]*>(.*?)</h1>',t);h=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',h[1]))).strip() if h else '';k=x.find('세부 정보 보기',max(0,x.find(h[:12]) if h else 0));a=x[max(0,k-20):k+260] if k>=0 else '';m=re.search(r'(\d{1,3}(?:,\d{3})+) ?원',a);r.update(h=h,t=a[:280],p=int(m[1].replace(',','')) if m else 0,ask=bool(re.search('가격 문의',a)) and not m)
    o.write(json.dumps(r,ensure_ascii=False)+'\n');o.flush();time.sleep(1.2)
print('END',flush=True)
