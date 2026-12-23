# both candidate lists in one shape, materials made exact (.work/all.json)
import json,re,collections,sys,warnings;warnings.filterwarnings('ignore');sys.path[:0]=['.work/ow/py','.work'];from mk import colours
A=json.load(open('.work/ow/keep.json'));B=json.load(open('.work/ow/keep3.json')) if __import__('os').path.exists('.work/ow/keep3.json') else [];O=[];st=collections.Counter()
from mk import COL as COLS
def last(v):
    """the colour a name means: in "slate blue" the last word counts, in "black / gold" the first part"""
    v=re.split(r'\s*(?:/|\+|,|&| and )\s*',v)[0];h=[(m.end(),c) for c,r in COLS for m in r.finditer(v)]
    return max(h)[1] if h else ''
GOLD=re.compile(r'(?:18K )?(옐로|로즈|화이트) 골드')
KAR=re.compile(r'(?i)(?<!\d)(9|10|14|18|19|20|22|24)\s?-?\s?(?:k|kt|kts|ct|carats?|karats?|캐럿|캐럿의)\b(?!.{0,6}(diamond|emerald|sapphire|ruby|다이아))|(?<!\d)(750)(?=[ ‰/])')
TONE=re.compile(r'(?i)(gold|silver)[- ]?(tone|toned|plated|finish\w*|colou?red|vermeil|dipped|filled|plating|metal)|(골드|실버)\s?(톤|컬러|도금|플레이트|피니시|메탈)|plaqu[ée]|placcato|vermeil|도금|gilt|gilded')
def mats(e,c,title,body):
    sp=e['spec'];m=sp.get('소재')
    if not m:return
    if c not in('jewelry','watch','acc','home'):return
    P=m.split(', ');me=[x for x in P if GOLD.fullmatch(x) or x in('플래티넘','스털링 실버','스테인리스 스틸','티타늄','브론즈','세라믹')]
    g=[x for x in P if GOLD.fullmatch(x)]
    if not g and not ('스털링 실버' in me and c=='jewelry'):return
    T=title+' . '+body
    if TONE.search(T) and not KAR.search(T):
        drop=set(me)
        if '스털링 실버' in me and re.search(r'(?i)sterling|925|스털링',T):drop.discard('스털링 실버')
        st['tone']+=1
    else:
        drop=set()
        named=bool(re.search(r'(?i)gold|골드|platinum|플래티|silver|실버|steel|스틸|titanium|티타늄|bronze|ceramic|세라믹',title))
        if len(me)>1 and not named and not re.search(r'(?i)(yellow|white|rose|pink) (gold )?and (yellow|white|rose|pink) gold|bi-?colou?r|two-?tone|three golds|투톤|콤비',T):drop=set(me);st['several']+=1
    ks={x[0] or '18' for x in KAR.findall(T)};k=ks.pop()+'K ' if len(ks)==1 else ''
    n=[]
    for x in P:
        if x in drop:continue
        q=GOLD.fullmatch(x);n.append(f'{k}{q[1]} 골드' if q else x)
    ID={'옐로 골드':'yg','로즈 골드':'rg','화이트 골드':'wg','플래티넘':'platinum','스털링 실버':'silver','스테인리스 스틸':'steel','티타늄':'titanium','브론즈':'bronze','세라믹':'ceramic'}
    gone={ID.get(re.sub(r'^18K ','',x)) for x in drop};e['mt']=[x for x in e['mt'] if x not in gone]
    if n:sp['소재']=', '.join(dict.fromkeys(n))
    else:sp.pop('소재')
    if gone and c in('jewelry','watch') and not (set(e['mt'])&set(ID.values())):e['col']=[]
for e in A:
    t=e['t'];e.get('_fix') or mats(e,e['c'],t+' '+e['items'][0]['title'],e['body'])
    it=e['items'];i0=it[0];cn=[]
    ck=next((n for n in e['opt'] if re.search('colou?r|couleur|colore|カラー|shade',n) and 'strap' not in n),None)
    # every colour the shop offers, each under its own name; a name that says no colour ("Leaf") is left out
    vals=[]
    if ck:vals+=[str(x) for x in e['opt'][ck]]
    for i in it[1:]:
        q=i['v'][0][0].split(' / ')[0] if i['v'] and ck else ''
        if q and not re.fullmatch(r'(?i)[\dSMLX./ -]+|default title|one size|os|u|tu',q):vals.append(q)
    for v in dict.fromkeys(vals):
        c=last(v)
        if e['b']=='amina-muaddi':continue
        if c and v.lower() not in {x[0].lower() for x in cn}:cn.append([v[:40],c])
    icol=[(colours(' '.join([i['title'],i['v'][0][0] if i['v'] else '']),1) or [''])[0] for i in it]
    if cn:e['col']=list(dict.fromkeys([c for _,c in cn]+[c for c in icol if c]))[:8]
    kr=i0.get('kr');krp=None
    if kr and kr[0][1]:
        v=float(kr[0][1]);w=float(kr[0][2] or 0);krp=max(v,w)
    O.append(dict(sz=i0.get('sz') or [],b=e['b'],t=t,ko='',en='',s=e['s'],c=e['c'],g=e['g'],z=e.get('z'),spec=e['spec'],mt=e['mt'],cl=e['col'],cn=cn,icol=icol[:5],p=i0['pr'],cur=e['cur'],krp=krp,out=not e['av'],src=i0.get('url') or f"https://{e['h']}/products/{i0['handle']}",img=[x['img'][:6] for x in it[:5]],shop=1,h=e['h']))
for e in B:
    mats(e,e['c'],e['t']+' '+e['en'],e['body'])
    if e['c']=='watch' and '다이아몬드' in e['spec'].get('소재','') and not re.search('(?i)diamond|다이아',e['t']+e['en']):
        q=[x for x in e['spec']['소재'].split(', ') if x!='다이아몬드'];e['mt']=[x for x in e['mt'] if x!='diamond']
        if q:e['spec']['소재']=', '.join(q)
        else:e['spec'].pop('소재')
    z=None
    if '케이스' in e['spec']:v=float(e['spec']['케이스'][:-2]);z='w1' if v<30 else 'w2' if v<36 else 'w3' if v<40 else 'w4' if v<43 else 'w5'
    if '굽' in e['spec'] and e['c']=='shoes':v=float(e['spec']['굽'][:-2]);z='h0' if v<2 else 'h1' if v<=4.4 else 'h2' if v<7.6 else 'h3'
    O.append(dict(b=e['b'],t=e['t'],ko=e['ko'],en=e['en'],s=e['s'],c=e['c'],g=e['g'],z=z,spec=e['spec'],mt=e['mt'],cl=e['col'],cn=[[e['color'],e['col'][0]]] if e['color'] and e['col'] and not re.fullmatch(r'[\d\W]+',e['color']) and e['c'] not in('jewelry','watch','beauty') else [],p=e['p'],cur=e['cur'],krp=None,out=e['out'],src=e['u'],img=[e['img'][:4]],shop=0,h=''))
K={'14K':0}
json.dump(O,open('.work/ow/all2.json','w'),ensure_ascii=False);print(len(O),st,collections.Counter(e['c'] for e in O),collections.Counter(re.match(r'\d+K',m)[0] for e in O for m in e['spec'].get('소재','').split(', ') if re.match(r'\d+K',m)))
print(sum(1 for e in O if not e['spec'] and not e['p']),sum(1 for e in O if e['p']),sum(1 for e in O if e['krp']))
