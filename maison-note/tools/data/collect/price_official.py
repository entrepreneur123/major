# list prices the items' own official pages state (product data for search engines) against ours -> zzpage.patches.jsonl
import json,re,collections,unicodedata,sys
from urllib.parse import urlparse,unquote
O=json.load(open('.work/ogic.json'));A=[json.loads(l) for l in open('.work/cur.jsonl')];F='tools/data/catalog/zzpage.patches.jsonl'
src=open('.work/iccand.py').read();exec(src[src.index('sl=lambda'):src.index('BADI=')]);exec(re.search(r'STOP=.*\ntk=.*\n',src)[0])
WON={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1538.46,'CNY':199.96,'CAD':925.93,'JPY':8.25,'HKD':170.27,'KRW':1,'AUD':869.64,'DKK':191.45,'SEK':127.16}
WH={'USD':'미국','EUR':'유럽','GBP':'영국','JPY':'일본','CHF':'스위스','CNY':'중국','CAD':'캐나다','HKD':'홍콩','AUD':'호주','DKK':'덴마크','SEK':'스웨덴'}
MINP={'bag':150000,'acc':40000,'clothing':100000,'jewelry':60000,'shoes':150000,'home':20000,'beauty':20000,'food':8000,'watch':300000,'car':10000000,'drink':20000}
def f(s):
    if re.fullmatch(r'\d{1,3}(,\d{3})+(\.\d+)?',s):s=s.replace(',','')
    elif re.fullmatch(r'\d{1,3}(\.\d{3})+(,\d+)?',s):s=s.replace('.','').replace(',','.')
    else:s=s.replace(',','.')
    try:return float(s)
    except ValueError:return None
V=json.load(open('.work/icvis.json')) if len(sys.argv)<2 or sys.argv[1]!='first' else None
P=[];st=collections.Counter();log=[];B={x['id']:x['b'] for x in A}
SALE={B[i] for i,v in (V or {}).items() if v[1]=='former'}|{B[l[1]] for l in json.load(open('.work/icprice_log.json')) if l[0]=='far' and l[3]<.9*l[2][0]} if V else set()
FA={'bag','shoes','clothing','acc'}
EXC={'chanel-large-shopping-bag-canvas','churchs-walnut-glace-calf-loafer','maison-margiela-japanese-bag'} # read and found wrong: cents, another figure
for x in A:
    if x['id'] in EXC:continue
    v=O.get(x.get('src') or '')
    if not v or not v.get('p'):continue
    h=sl(urlparse(x['src']).netloc);b=sl(x['b'].replace('-',''));w=W.get(x['b'])
    if not(b in h or b[:6] in h and len(b)>=6 or w and w in h):st['host']+=1;continue
    if v.get('g') and len([q for q in urlparse(v['g']).path.split('/') if q])<len([q for q in urlparse(x['src']).path.split('/') if q])-1:st['moved']+=1;continue
    t=tk(v['t']+' '+unquote(urlparse(v.get('g') or x['src']).path));n=tk(x['n'])
    if n and not n&t:st['title']+=1;continue
    cur=[q for q in v['p'] if q.isalpha()];N={f(q) for q in v['p'] if q[0].isdigit()}-{None,0.0}
    if len(N)!=1 or not cur or cur[0] not in WON:st['unclear']+=1;continue
    q=N.pop();c=cur[0];won=q*WON[c]
    if won<MINP.get(x['c'],20000) or won>5e9:st['odd']+=1;log.append(('odd',x['id'],q,c));continue
    new=dict(p=int(round(q)) if c=='KRW' else int(round(won/1000)*1000),pAt='2026.12 확인',pSrc='브랜드 공식 한국 사이트 가격' if c=='KRW' else f'브랜드 공식 온라인 스토어의 {WH[c]} 가격',fp=None if c=='KRW' else [round(q,2) if q%1 else int(q),c],np=None)
    def seen():
        nonlocal_=V.get(x['id']) if V is not None else [q,'visible',q]
        if not nonlocal_ or nonlocal_[0] is None:return None
        v_,h_,_=nonlocal_
        if h_=='former':return v_
        step=1000 if c=='KRW' else 5
        if x['c'] in FA and v_%step:return None
        if h_=='data only' and (x['b'] in SALE or v_%step):return None
        return v_
    if not x['p']:
        q0=q;q=seen()
        if q is None:st['not sure']+=1;log.append(('new',x['id'],q0,c));continue
        won=q*WON[c];new['p']=int(round(q)) if c=='KRW' else int(round(won/1000)*1000);new['fp']=None if c=='KRW' else [round(q,2) if q%1 else int(q),c]
        if q!=q0:st['list price of a reduced one']+=1
        # a new price: colour or size choices of the page do not matter, one figure for all
        st['new']+=1;P.append({'id':x['id'],'patch':new});log.append(('new',x['id'],q0,c));continue
    our=x['fp'] if x.get('fp') else [x['p'],'KRW']
    if our[1]!=c:st['other currency']+=1;continue
    r=q/our[0]
    if abs(r-1)<=.011:
        st['same']+=1
        if '확인' not in (x.get('pAt') or ''):P.append({'id':x['id'],'patch':{'pAt':'2026.12 확인'}});st['confirmed']+=1
    elif '확인' in (x.get('pAt') or '') and not .9<=r<=1.12:st['ours was read from a page']+=1;log.append(('keep',x['id'],our,q))
    elif .93<=r<=1.35 and V is not None and (seen() is None or abs(seen()-q)>.01*q):st['change not sure']+=1;log.append(('changed',x['id'],our,q))
    elif .93<=r<=1.35:st['changed']+=1;P.append({'id':x['id'],'patch':new});log.append(('changed',x['id'],our,q))
    else:st['far apart']+=1;log.append(('far',x['id'],our,q))
open(F,'w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in P)+'\n');json.dump(log,open('.work/icprice_log.json','w'),ensure_ascii=False);print(st,len(P))
if len(sys.argv)>1:
    import random;random.seed(2)
    for k in('odd','far','keep'):print(k,[l[1:] for l in log if l[0]==k][:70])
    N={x['id']:x for x in A};
    for l in random.sample([l for l in log if l[0]=='new'],70):print(l[1][:60],'|',N[l[1]]['k'][:36],'|',l[2],l[3])
