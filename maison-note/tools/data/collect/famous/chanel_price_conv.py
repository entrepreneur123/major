# what the Korean Chanel page shows beside the name (chanel_price.py) -> zzscp.patches.jsonl: a won price, or np 2 where it says "가격 문의"
import json,collections
F='tools/data/catalog/zzscp.patches.jsonl';P={};n=collections.Counter()
for l in open('.work/lux/chanel_price.jsonl'):
    x=json.loads(l)
    if x.get('gone'):n['no longer on the site']+=1
    elif x.get('p',0)>=50000 and f"{x['p']:,} 원" in x['t'] and x['p']%1000==0:P[x['id']]=dict(p=x['p'],pAt='2026.12.23 확인',pSrc='브랜드 공식 한국 사이트 가격',np=None,fp=None);n['price']+=1
    elif x.get('ask') or '가격 문의' in x.get('t',''):P[x['id']]=dict(np=2);n['on request']+=1
    else:n['unclear']+=1
open(F,'w').write(''.join(json.dumps(dict(id=i,patch=z),ensure_ascii=False)+'\n' for i,z in P.items()));print(dict(n))
