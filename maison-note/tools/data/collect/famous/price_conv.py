# pages read by p2http.py -> list prices for items that had none: tools/data/catalog/zzpv.patches.jsonl
import json,re,collections,sys
from urllib.parse import unquote as Q
FX={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CAD':925.93,'AUD':865.05,'AED':363.11,'CNY':199.96,'JPY':8.25,'CHF':1538.46,'HKD':170.27,'KRW':1,'SGD':0,'INR':0,'DKK':0}
WH={'USD':'미국','EUR':'유럽','GBP':'영국','CHF':'스위스','JPY':'일본','CAD':'캐나다','AUD':'호주','HKD':'홍콩','CNY':'중국'}
C=[json.loads(l) for l in open('.work/cur.jsonl')];ko=[json.loads(l) for f in('ko',) for l in open(f'tools/data/catalog/{f}.products.jsonl')]
seen={p['id'] for p in ko};C=[p for p in C if p['id'] not in seen]+ko
READ={u for f in('p2','p3','p4','p6') for l in json.load(open(f'.work/probe/{f}_in.json')).values() for u in l} # these had no price when the list was made
BY=collections.defaultdict(list)
for p in C:
    if p.get('src') and not p.get('end') and (not p.get('p') or p.get('pAt')=='2026.12.23 확인' and (p['src'] in READ or p['b']=='chopard' and p.get('fp'))):
        BY[p['src']].append(p)
        if p['b']=='chopard':BY[p['src'].replace('/ko-kr/','/en-us/')].append(p)
num=lambda s:float(re.sub(r'[^\d.]','',s.replace(',','') if re.search(r',\d{3}(\D|$)',s) or '.' in s else s.replace(',','.')) or 0)
def amt(s):
    s=re.sub(r"[\s\u202f\xa0']",'',s)
    if re.search(r'^\d{1,3}(\.\d{3})+(,\d\d)?$',s):s=s.replace('.','').replace(',','.')
    elif re.search(r'^\d+,\d\d$',s):s=s.replace(',','.')
    else:s=s.replace(',','')
    try:return float(s)
    except ValueError:return 0
CU={'$':'USD','€':'EUR','£':'GBP','₩':'KRW','CHF':'CHF','USD':'USD','EUR':'EUR','GBP':'GBP','원':'KRW'}
AM=re.compile(r"(US\$|CHF|USD|EUR|GBP|(?<![A-Za-z])[$€£₩])\s?(\d[\d.,' \u202f\xa0]*\d|\d)|(\d[\d.,' \u202f\xa0]*\d|\d)\s?(€|£|CHF|EUR|USD|GBP|원|₩)(?!\s?\d)")
VIS={'www.boucheron.com','www.christofle.com','www.chopard.com','www.czapek.com','www.therow.com','www.montegrappa.com','www.saint-louis.com','www.parmigiani.com','www.nikoskoulis.com','www.baccarat.com','www.tiffany.kr','us.lanvin.com','www.bernardaud.com','laurentferrier.ch','www.laurentferrier.ch','fashion.jeanpaulgaultier.com','www.graf-von-faber-castell.com','www.jaeger-lecoultre.com','www.iwc.com','www.piaget.com'}
STOP=set('the and with for new black white gold rose yellow diamond diamonds ring bag watch men women mens womens leather'.split())
REQ_=re.compile(r'(?i)price (?:up)?on (?:request|demand|application)|on request|가격 문의|요청 시 가격|prix sur demande|prezzo su richiesta')
no=collections.Counter();PT={};SHOW=[]
for f in('p2h','p3h','p6h'):
    for l in open(f'.work/probe/{f}.jsonl'):
        v=json.loads(l);host=v['k'].split('|')[1];it=BY.get(v['u']);
        if not it:continue
        path=lambda u:re.sub(r'\?.*$|\.html?$|/$','',Q(u)).split('/')[-1].lower()
        T=' '.join([v['h'],v['og'].get('og:title') or '',v['ti']]+[str(x['n']) for x in v['ld']]).lower();REQ=re.search(r'(?i)price (?:up)?on (?:request|demand|application)|on request|가격 문의|요청 시 가격|prix sur demande|Цена по запросу|prezzo su richiesta',v['near'][:500]);it0=it[0]
        if path(v['f'])!=path(v['u']):no['moved to another page '+host]+=1;continue
        tk={w for w in re.findall(r'[a-z0-9]{3,}',it0['n'].lower())}-STOP;hit={w for w in tk if w in T or w in v['u'].lower()}
        if tk and len(hit)<max(1,len(tk)*.4):no['another name '+host]+=1;continue
        P=[];cur=None
        a=v['og'].get('og:price:amount') or v['og'].get('product:price:amount');c=v['og'].get('og:price:currency') or v['og'].get('product:price:currency')
        O=[(float(re.sub(r'[^\d.]','',str(q.get('price') or q.get('lowPrice') or 0)) or 0),q.get('priceCurrency')) for x in v['ld'][:1] for q in x['of']];O=[(p,q or c) for p,q in O if p>0]
        if O:cur=O[0][1];P=sorted({p for p,q in O if q==cur})
        elif a and c:cur=c;P=[amt(a)]
        src='data'
        if not P or P==[0]:
            if REQ and not re.search('[А-я]',REQ[0]):
                for p in it:PT[p['id']]={'np':2}
                no['on request']+=1;continue
            if host in VIS:
                m=AM.search(v['near'][len(v['h']):460]);
                if m and not re.search(r'(?i)you may|also like|related|suggest|similar|free (shipping|delivery)|(orders|purchases) over',v['near'][len(v['h']):len(v['h'])+m.start()+30]):
                    s=(m[1] or m[4]).replace('US$','$');cur=CU.get(s);P=[amt(m[2] or m[3])];src='text'
        P=[p for p in P if p>0]
        if not P or cur not in FX or not FX[cur]:no[('no price ' if not P else f'currency {cur} ')+host]+=1;continue
        p0=P[0]
        cp=[float(str(x).strip('"')) for x in v['cp'] if x not in('null','"0"','0','0.0')] if v['cp'] else []
        if cp and v['cp'][0]!='null':
            r=[y for x in cp[:1] for y in(x,x/100) if 1.02<y/p0<6]
            if r:p0=r[0];src+=' before reduction'
            elif cp[0] not in(p0,p0*100) and not any(abs(x/100-p0)<1 or abs(x-p0)<1 for x in cp):no['unclear reduction '+host]+=1;continue
        m=AM.search(v['near'][len(v['h']):len(v['h'])+260]) # the page shows the price before a reduction while its data has the reduced one
        if m and 'reduction' not in src and src=='data':
            q=amt(m[2] or m[3]);cu=CU.get((m[1] or m[4]).replace('US$','$'))
            if cu==cur and p0*1.02<q<p0*6 and q not in P:p0=q;src='data, shown before reduction'
        if 'unavailable' in v['near'][:60].lower():no['page out of order']+=1;continue
        am={amt(a or b) for _,a,b,_ in AM.findall(v['near'][:300])}
        if am!={p0} and re.search(r'(?i)(\d+ ?% off|sale price .{0,30}regular price|save \d)',v['near'][:260]) and 'reduction' not in src:no['on sale, no list price '+host]+=1;continue
        if cur in('GBP','EUR') and host not in VIS and (p0%5 not in(0,) and round(p0)%10 not in(9,8) or p0!=round(p0) and round(p0*100)%100 not in(0,99,95,90,50)):no['odd '+cur+' '+host]+=1;continue
        if cur=='KRW' and p0%5000:no['odd won '+host]+=1;continue
        if it0['c'] in('beauty','drink') and len(set(P))>1:no['several sizes']+=1;continue
        won=round(p0*FX[cur]/1000)*1000 if cur!='KRW' else int(p0)
        if won<5000 or won>6e9:no['size']+=1;continue
        for p in it:
            z=dict(p=won,pAt='2026.12.23 확인',pSrc='브랜드 공식 한국 사이트 가격' if cur=='KRW' else f'브랜드 공식 온라인 스토어의 {WH[cur]} 가격'+(' (부가세 제외)' if cur=='CHF' and re.search(r'(?i)excl\. ?vat|without vat|ex\. vat',v['near'][:600]) else ''),np=None)
            if cur!='KRW':z['fp']=[int(p0) if p0==int(p0) else p0,cur]
            PT[p['id']]=z;SHOW.append((p,z,v,src,P))
# the pages opened in a browser (their price is written by a script)
import os
if os.path.exists('.work/probe/p4_out.jsonl'):
    for l in open('.work/probe/p4_out.jsonl'):
        v=json.loads(l);it=BY.get(v['u'])
        if v.get('st')!=200 or not it or 'near' not in v or it[0]['id'] in PT and PT[it[0]['id']].get('p'):continue
        host=v['k'].split('|')[1];it0=it[0];T=(v['h']+' '+v['t']+' '+v['u']).lower();tk={w for w in re.findall(r'[a-z0-9]{3,}',it0['n'].lower())}-STOP
        if tk and len({w for w in tk if w in T})<max(1,len(tk)*.4):no['b another name '+host]+=1;continue
        n=v['near'][len(v['h']):460];cut=re.search(r'(?i)you may also|related|filters|products 1-|complete the set|discover also|recommend|orders over|purchases over',n);n=n[:cut.start()] if cut else n
        m=AM.search(n)
        if not m:
            if REQ_.search(n):
                for p in it:PT.setdefault(p['id'],{'np':2})
                no['b on request']+=1
            else:no['b no price '+host]+=1
            continue
        cur=CU.get((m[1] or m[4]).replace('US$','$'));p0=amt(m[2] or m[3]);A=[amt(a or b) for _,a,b,_ in AM.findall(n)]
        if not p0 or cur not in FX or not FX[cur] or v['S'] or re.search(r'(?i)deposit',n[:m.start()]):no['b unclear '+host]+=1;continue
        if A[1:2] and A[0]<A[1]<A[0]*3 and re.search(r'%',n[:m.end()+60]):p0=A[1]
        if cur=='KRW' and p0%5000:continue
        won=round(p0*FX[cur]/1000)*1000 if cur!='KRW' else int(p0)
        if won<5000 or won>6e9:continue
        for p in it:
            z=dict(p=won,pAt='2026.12.23 확인',pSrc='브랜드 공식 한국 사이트 가격' if cur=='KRW' else f'브랜드 공식 온라인 스토어의 {WH[cur]} 가격'+(' (부가세 제외)' if cur=='CHF' and re.search(r'(?i)excl\.? ?vat',n) else ''),np=None)
            if cur!='KRW':z['fp']=[int(p0) if p0==int(p0) else p0,cur]
            PT[p['id']]=z;SHOW.append((p,z,dict(near=v['near'],cp=['browser']),'browser',A))
print(len(SHOW),'prices',sum(1 for z in PT.values() if z.get('np')==2),'on request');print(no.most_common(70));print(collections.Counter(s[0]['b'] for s in SHOW).most_common(60))
if '-n' in sys.argv:
    import random;random.seed(int(sys.argv[-1]))
    for p,z,v,src,P in random.sample(SHOW,min(45,len(SHOW))):print(p['b'],'|',p['n'][:44],'|',p['s'],'|',z.get('fp') or z['p'],P[:4],src,v['cp'][:1],'|',v['near'][:110])
else:open('tools/data/catalog/zzpv.patches.jsonl','w').write(''.join(json.dumps(dict(id=i,patch=z),ensure_ascii=False)+'\n' for i,z in PT.items()))
