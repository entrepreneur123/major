# facts collected by the helpers -> only what the search results really said -> ic*.products.jsonl / ic.brands.jsonl
import json,re,glob,sys,unicodedata,collections,os
from urllib.parse import urlparse,unquote,quote
D='.work/icons/';OUT='tools/data/catalog/';T='/tmp/claude-0/-home-user-major/25c46dc9-e284-5bef-97fa-149340197555/tasks/'
RUN=json.load(open(D+'runs.json'))
WON={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1538.46,'CNY':199.96,'CAD':925.93,'JPY':8.25,'HKD':170.27,'KRW':1,'AUD':1431.26/1.6458,'AED':1333.33/3.6725}
WH={'USD':'미국','EUR':'유럽','GBP':'영국','CHF':'스위스','CNY':'중국','CAD':'캐나다','JPY':'일본','HKD':'홍콩','AUD':'호주','AED':'아랍에미리트'}
plain=lambda x:unicodedata.normalize('NFKD',x or '').encode('ascii','ignore').decode().lower()
nrm=lambda x:re.sub(r'[^a-z0-9]+',' ',plain(x)).strip()
slug=lambda x:re.sub(r'-+','-',nrm(x).replace(' ','-')).strip('-')
def blocks(f):
    B=[]
    for l in open(f):
        d=json.loads(l)
        if d.get('type')!='user' or not isinstance(d['message']['content'],list):continue
        for x in d['message']['content']:
            if x.get('type')=='tool_result':
                t=x['content'] if isinstance(x['content'],str) else ' '.join(y.get('text','') for y in x['content'] if y.get('type')=='text')
                if t.startswith('Web search results') or 'Links: [' in t or 'http' in t:B.append(t)
    return B
key=lambda u:re.sub(r'^www\.','',urlparse(u).netloc.lower())+unquote(urlparse(u).path).rstrip('/').lower()
TAX={}
for l in open(D+'ids.txt'):
    m=re.match(r'(\w+) \(.*?\): (.*)',l)
    if m:TAX[m[1]]={x.split('=')[0].strip() for x in m[2].split(', ')}
CL=set(re.search(r'colours \(cl\): (.*)',open(D+'ids.txt').read())[1].split());MT={x.split('=')[0].strip() for x in re.search(r'materials \(mt\): (.*)',open(D+'ids.txt').read())[1].split(', ')}
BR={};P=[]
for f in glob.glob(OUT+'*.brands.jsonl'):
    if os.path.basename(f)=='ic.brands.jsonl':continue
    for l in open(f):
        if l.strip():b=json.loads(l);BR.setdefault(b['id'],{}).update(b)
for f in glob.glob(OUT+'*.products.jsonl'):
    if os.path.basename(f)=='ic.products.jsonl':continue
    for l in open(f):
        if l.strip():P.append(json.loads(l))
base=[l.split('\t') for l in open(D+'brands.tsv').read().split('\n') if l]
newb={json.loads(l)['id'] for f in glob.glob(D+'b*.jsonl') for l in open(f) if l.strip()}-set(BR)
for i,n,k,c in base:
    if i not in newb:BR.setdefault(i,{'id':i,'n':n,'k':k})
have=collections.defaultdict(list);ids={p['id'] for p in P};srcs={key(p['src']):p['id'] for p in P if p.get('src')};NOW=json.load(open(D+'now.json'));PA=[];SP={}
for p in P:have[p['b']].append((nrm(p['n']),re.sub(r'\s','',p['k']),p['s'],p['id']))
KEEPB=set(open('.work/keep.txt').read().split());NB={};why=collections.Counter();O=[];log=open(D+'merge.log','w');lost=collections.Counter()
FIX=json.load(open(D+'fix.json')) if os.path.exists(D+'fix.json') else {}
def say(*a):print(*a,file=log)
for f in sorted(glob.glob(D+'b*.jsonl')):
    for l in open(f):
        if l.strip():
            try:b=json.loads(l)
            except Exception:say('BAD brand',l[:100]);continue
            if b['id'] not in BR:NB.setdefault(b['id'],b)
def nums(s):return re.findall(r'\d+(?:[.,]\d+)?',s)
# words that prove a material or a colour, in the languages of the shops
MW={'leather':'leather|cuir|pelle|가죽|레더','calf':'calf|veau|vitello|카프|송아지|소가죽','lambskin':'lamb|agneau|agnello|nappa|램스킨|양가죽|나파|램','grained':'grain|pebble|togo|clemence|epsom|taiga|그레인|페블|토고|엡솜|끌레망스|타우리옹|taurillon','suede':'suede|velours|daim|nubuck|스웨이드|누벅','patent':'patent|vernis|페이턴트|베르니|에나멜','exotic':'croc|alligator|python|ostrich|lizard|크로커|앨리게이터|악어|파이톤|오스트리치|리자드','shearlingm':'shearling|mouton|fur|시어링|양털|무통|퍼','canvas':'canvas|toile|monogram|damier|캔버스|모노그램|다미에|코팅|수프림|supreme','jacquard':'jacquard|canvas|fabric|cotton|oblique|자카드|캔버스|패브릭|오블리크|텍스타일','nylon':'nylon|나일론','raffia':'raffia|straw|wicker|palm|라피아|스트로|야자|밀짚','tech':'tech|gore|shell|neoprene|기능|테크|고어|셸|knit|니트','rubber':'rubber|러버|고무','mesh':'mesh|메쉬|메시','synthetic':'polyester|polyamide|synthetic|acryl|viscose|폴리|합성|아크릴','cashmere':'cashmere|cachemire|캐시미어','vicuna':'vicu|비쿠','wool':'wool|laine|lana|울|양모','alpaca':'alpaca|mohair|알파카|모헤어','tweedm':'tweed|트위드','cotton':'cotton|coton|linen|lin|gabardine|poplin|denim|코튼|면|리넨|린넨|개버딘|포플린','denimm':'denim|데님','silk':'silk|soie|satin|twill|실크|새틴|트윌|견','velvet':'velvet|velour|벨벳','lace':'lace|dentelle|레이스','jersey':'jersey|viscose|저지|비스코스','downm':'down|duvet|다운|구스','yg':'yellow gold|or jaune|yellow|옐로','wg':'white gold|or gris|or blanc|white|화이트','rg':'rose gold|pink gold|or rose|rose|pink|sedna|everose|로즈|핑크|에버로즈|세드나','gold':'gold|or |골드|18k|750','platinum':'platin|플래티|백금','silver':'silver|argent|palladi|실버|은|팔라듐','steel':'steel|acier|oystersteel|스틸|스테인리스','titanium':'titan|티타|티탄','ceramic':'ceram|céram|세라믹','bronze':'bronze|브론즈|청동','aluminum':'alumin|알루미늄','carbon':'carbon|카본|carbotech|카보','metal':'metal|métal|gold|silver|brass|plated|메탈|브라스|황동|도금|골드|실버','diamond':'diamond|diamant|다이아','pearl':'pearl|perle|진주|펄','gem':'sapphire|ruby|emerald|topaz|amethyst|malachite|turquoise|citrine|garnet|carnelian|lapis|aquamarine|tanzanite|spinel|stone|gem|coral|peridot|tourmaline|opal|quartz|agate|사파이어|루비|에메랄드|토파즈|자수정|아메시스트|말라카이트|터콰이즈|가넷|커넬리언|라피스|탄자나이트|스피넬|스톤|코랄|오팔|쿼츠|아게이트|차보라이트|옥|제이드|카넬리언|시트린','mop':'mother-of-pearl|mother of pearl|nacre|onyx|자개|오닉스|마더','crystal':'crystal|strass|크리스털|크리스탈|스트라스|라인스톤','resin':'resin|acetate|enamel|lacquer|레진|아세테이트|에나멜|래커|라카','porcelain':'porcelain|ceramic|stoneware|bone china|도자|포슬린|포세린|본차이나|세라믹','glass':'glass|verre|glaze|유리|글라스','wood':'wood|oak|walnut|beech|birch|ash|teak|plywood|나무|우드|오크|월넛|비치|자작|티크|애쉬'}
CW={'black':'black|noir|nero|onyx|블랙|누와르|느와르|오닉스|검정','white':'white|blanc|bianco|ivory|cream|chalk|craie|optic|화이트|블랑|아이보리|크림|에크루|ecru|흰','beige':'beige|sand|camel|nude|taupe|trench|étoupe|etoupe|beach|natural|ebony|베이지|샌드|누드|토프|에토프|내추럴|카멜','brown':'brown|cognac|tan|caramel|camel|chocolate|coffee|gold|monogram|ebony|damier|havana|marron|tortoise|cuoio|ebene|브라운|코냑|탄|카멜|캐러멜|초콜릿|모노그램|에보니|하바나|토르토이즈|마롱|골드|에벤|다미에','grey':'gr[ea]y|gris|anthracite|slate|graphite|silver|asphalt|그레이|회색|앤트러사이트|그라파이트|슬레이트','navy':'navy|marine|indigo|dark blue|bleu|blue|네이비|마린|인디고|다크 블루|블루','blue':'blue|bleu|blu|azur|navy|denim|indigo|sapphire|turquoise|블루|청|데님|인디고|사파이어|터콰이즈|라피스|lapis','sky':'sky|light blue|pale blue|celeste|turquoise|aqua|스카이|라이트 블루|터콰이즈|페일 블루|하늘','red':'red|rouge|rosso|ruby|cherry|coral|carnelian|레드|루즈|루비|체리|코랄|빨강|카넬리언|커넬리언','burgundy':'burgundy|bordeaux|wine|cherry|merlot|oxblood|rosso ancora|fondant|버건디|보르도|와인|바르돌리노|앙코라','orange':'orange|terracotta|오렌지|테라코타','yellow':'yellow|jaune|lemon|gold|옐로|레몬|골드','pink':'pink|rose|fuchsia|rosy|blush|핑크|로즈|푸시아|블러쉬|코랄|coral','purple':'purple|violet|lilac|lavender|amethyst|mauve|퍼플|바이올렛|라일락|라벤더|아메시스트|자수정|모브','green':'green|vert|verde|olive|emerald|malachite|khaki|jade|그린|올리브|에메랄드|말라카이트|카키|제이드','khaki':'khaki|olive|army|카키|올리브','gold':'gold|or |dor[ée]|brass|bronze|골드|금','rosegold':'rose gold|pink gold|or rose|everose|sedna|rose|pink|로즈|핑크|에버로즈|세드나','silver':'silver|steel|white gold|platin|palladi|argent|rhodium|titan|metal|실버|스틸|화이트|플래티|팔라|티타|메탈|로듐','clear':'clear|transparent|crystal|투명|클리어|크리스탈|크리스털','multi':'multi|rainbow|print|floral|pattern|멀티|레인보우|프린트|플로럴|패턴'}
GEN=set('years year old the and with for bag small medium large mini in of de la le small leather watch gold steel handbag shoulder tote eau parfum ml size new'.split())
for a,run in RUN.items():
    B=blocks(run if run.startswith('/') else T+run+'.output')
    where=collections.defaultdict(list)
    for i,t in enumerate(B):
        for u in set(re.findall(r'https?://[^\s"\'<>)\]]+',t)):where[key(u)].append(i)
    for l in open(f'{D}{a}.jsonl'):
        if not l.strip():continue
        try:e=json.loads(l)
        except Exception:why['json']+=1;continue
        b=e.get('b');n=re.sub(r'\s+',' ',e.get('n','')).strip();n=re.sub(r'\s*\((?:(?:black|white|pink|red|blue|green|beige|brown|grey|gray|navy|cherry red|burgundy|latte|ivory|multicolou?r|gold|silver)(?:, | and |/)?)+\)$','',n,flags=re.I);k=re.sub(r'\s+',' ',e.get('k','')).strip()
        if n in FIX.get('drop',[]) or e.get('src') in FIX.get('drop',[]):why['drop']+=1;continue
        if b not in BR and b not in NB:why['brand']+=1;say('BRAND?',b,n);continue
        if b not in KEEPB:why['below the level']+=1;continue
        BB=BR.get(b) or NB[b];src=e.get('src','')
        ii=where.get(key(src),[])
        if not ii:why['url not in results']+=1;say('URL?',b,n,src);continue
        host=re.sub(r'^www\.','',urlparse(src).netloc.lower());web=re.sub(r'^www\.','',urlparse(BB.get('web') or '').netloc.lower())
        root=lambda h:'.'.join(h.split('.')[-3:] if re.search(r'\.(co|com)\.\w\w$',h) else h.split('.')[-2:])
        if web and root(host).split('.')[0]!=root(web).split('.')[0] and root(host) not in FIX.get('host',{}).get(b,[]):why['host']+=1;say('HOST?',b,host,web,n);continue
        txt=' \n'.join(B[i] for i in ii);T2=txt.replace(',','')
        if e.get('c') not in TAX or e.get('s') not in TAX[e['c']]:why['category']+=1;say('CAT?',b,n,e.get('c'),e.get('s'));continue
        w=[x for x in nrm(n).split() if len(x)>2 and x not in GEN];hit=sum(1 for x in w if x in nrm(txt+' '+src))
        kw=[x for x in re.split(r'\s+',k) if len(x)>1];kh=sum(1 for x in kw if x in txt)
        if w and hit<len(w)*.6 and kh<len(kw)*.7:why['name']+=1;say('NAME?',b,n,[x for x in w if x not in nrm(txt)]);continue
        if not re.search('[가-힣]',k):k=(BB.get('k','')+' '+k).strip()
        if not re.search('[가-힣]',k):why['korean']+=1;say('KO?',b,n,k);continue
        for p in [BB.get('k',''),*FIX.get('alias',{}).get(b,[])]:
            if p and k.startswith(p+' ') and not k[len(p)+1].isdigit() and re.search('[가-힣]',k[len(p):]) and len(k)>len(p)+3 and re.search('[가-힣]',k[len(p):]):k=k[len(p)+1:];break
        same=FIX.get('same',{}).get(n)
        if same is None:same=next((h[3] for h in have[b] if h[0]==nrm(n) or h[1]==re.sub(r'\s','',k)),None) or (srcs.get(key(src)) if key(src) in srcs else None)
        k=FIX.get('k',{}).get(n,k)
        sp={}
        for q,v in (e.get('spec') or {}).items():
            v=str(v).strip()
            if not v or len(v)>80 or len(q)>12:continue
            inch=[float(z) for z in re.findall(r'\d+(?:\.\d+)?',T2) if len(z)<6] if re.search(r'(?i)inch|\bin\b|\d"|”',txt) and re.search(r'cm|mm',v) else []
            if '18K' in v and '18' not in T2 and '750' not in T2:v=v.replace('18K ','').replace('18K','').strip()
            miss=[x for x in nums(v) if x.replace(',','') not in T2 and x.rstrip('0').rstrip('.') not in T2 and not any(abs(z*2.54*(10 if 'mm' in v else 1)-float(x.replace(',','')))<=.3 for z in inch)]
            if miss:lost['spec '+q]+=1;say('SPEC-',b,n,q,v,miss);continue
            sp[q]=v
        it=dict(id='',b=b,n=n[:90],k=k[:60],c=e['c'],s=e['s'],g=[x for x in (e.get('g') or ['U']) if x in 'WMU'][:2] or ['U'],fx=1,p=0,np=1,cl=[x for x in e.get('cl') or [] if x in CL][:12],mt=[x for x in e.get('mt') or [] if x in MT][:5],spec=dict(list(sp.items())[:9]),src=quote(re.sub(r'^http:','https:',src),safe="%/:?=&#,;+@!$*()'~-._").replace("'",'%27').replace('"','%22'))
        pr=e.get('price')
        if pr and len(pr)==2 and pr[1] in WON and isinstance(pr[0],(int,float)) and pr[0]>0:
            am=pr[0];forms={f'{am:,.0f}',f'{am:.0f}',f'{am:,.2f}',f'{am:.2f}',f'{am:,.0f}'.replace(',','.'),f'{am:,.0f}'.replace(',',' ')} if am==int(am) else {f'{am:,.2f}',f'{am:.2f}',f'{am:.2f}'.replace('.',',')}
            ok=False;L=txt.split('\n')
            for j,x in enumerate(L):
                if x.startswith('Links:'):continue
                if re.search(r'(?i)\bsale\b|discount|% off|할인|세일',x) and not re.search(r'(?i)regular|list price|full price|정가',x):continue
                if re.search(r'(?i)\b(20(1\d|2[0-5]))\b(?!/2[67])|older|outdated|archiv|cached|previous(ly)? listed|snapshot|used to|discontinued',re.sub(r'(?i)(spring|summer|fall|winter|cruise|pre-fall|collection)[\w\s/-]{0,12}20\d\d(/\d\d)?','',x)):continue
                if any(re.search(r'(?<![\d.,])'+re.escape(z)+r'(?![\d])',x) for z in forms):
                    near=nrm(' '.join(L[max(0,j-2):j+1]));about=lambda x,c=e.get('code') or '',kq=[z for z in re.split(r'[\s,()·]+',k) if len(z)>1]:len(c)>5 and re.sub(r'[^a-z0-9]','',c) in re.sub(r'[^a-z0-9]','',x.lower()) or len([z for z in kq if z in x])>=max(1,round(len(kq)*.6));me=[z for z in w if z not in nrm(BB['n']).split()] or w
                    SZ={'mini','small','medium','large','nano','micro','teen','maxi','big','pm','mm','gm','bb'};mine=set(nrm(n).split())&SZ;other=(set(nrm(txt.split('Links:')[-1].split('\n',1)[-1]).split())&SZ)-mine
                    # the price must stand next to this item, and next to its size when the text speaks of several sizes
                    if (not me or any(z in near for z in me) or about(x)) and (not mine or not other or mine<=set(near.split())):ok=True;break
            region=re.search(r'(?i)[/._-](us|gb|uk|kr|fr|it|de|jp|ca|au|hk|ch|es|eu|ae|sg)(?:[/._-]|$)','/'+urlparse(src).netloc.split('.')[0]+'/'+'/'.join(z for z in urlparse(src).path.split('/')[1:3] if len(z)<=7)+'/');rc={'us':'USD','gb':'GBP','uk':'GBP','kr':'KRW','fr':'EUR','it':'EUR','de':'EUR','es':'EUR','eu':'EUR','jp':'JPY','ca':'CAD','au':'AUD','hk':'HKD','ch':'CHF','ae':'AED','sg':'SGD'}.get(region[1].lower()) if region else None
            won=am*WON[pr[1]]
            if not ok:lost['price not found']+=1;say('PRICE-',b,n,pr,(e.get('q') or '')[:160])
            elif rc and rc!=pr[1] and pr[1]!='KRW':lost['price of another country']+=1;say('REGION-',b,n,pr,src)
            elif won<1000 or won>4e9:lost['price odd']+=1
            else:
                it.pop('np')
                if pr[1]=='KRW':it.update(p=int(round(won)),pAt='2026.12 검색',pSrc='브랜드 공식 한국 사이트 가격')
                else:it.update(p=int(round(won/1000)*1000),pAt='2026.12 검색',pSrc=f'브랜드 공식 온라인 스토어의 {WH[pr[1]]} 가격',fp=[int(am) if am==int(am) else round(am,2),pr[1]])
        code=e.get('code') or '';ttl=' '.join(re.findall(r'"title":"([^"]*)","url":"'+re.escape(src)+'"',txt))
        kk=[z for z in re.split(r'[\s,()·]+',k) if len(z)>1 and z not in GEN];own=[]
        L0=[x for x in txt.split('\n') if x.strip() and not x.startswith('Links:') and not x.startswith('Web search results')]
        def about(x):
            if len(code)>5 and re.sub(r'[^a-z0-9]','',code) in re.sub(r'[^a-z0-9]','',x.lower()):return True
            a=[z for z in kk if z in x];q=[z for z in w if z in nrm(x)]
            return bool(kk) and len(a)>=max(1,round(len(kk)*.6)) or bool(w) and len(q)>=max(1,round(len(w)*.6))
        own=[x for x in L0 if about(x)];mine=(ttl+' '+unquote(src)+' '+' '.join(own)).lower()
        # a material or a colour stays only when the title, the address or the line about the item says so
        if it['c']=='beauty' and it['s']!='tool':it['spec'].pop('소재',None);it['mt']=[]
        if it['c']=='watch' and it['spec'].get('케이스') and re.search('[가-힣]',it['spec']['케이스']):it['spec'].pop('소재',None)
        for f,M in(('mt',MW),('cl',CW)):
            keep=[x for x in it[f] if re.search(M.get(x,'$^'),mine)]
            if len(keep)<len(it[f]):lost[f]+=1;say(f.upper()+'-',b,n,[x for x in it[f] if x not in keep],mine[:150])
            it[f]=keep
        if '소재' in it['spec']:
            pt=[z.strip() for z in it['spec']['소재'].split(',')];ok=[]
            for z in pt:
                mm=[m for m,r in MW.items() if re.search(r,z.lower())]
                if any(re.search(MW[m],mine) for m in mm) or z.lower() in mine or any(len(q)>1 and q in mine for q in z.lower().split()):ok.append(z)
            if len(ok)<len(pt):lost['소재']+=1;say('SO-',b,n,[z for z in pt if z not in ok])
            if ok:it['spec']['소재']=', '.join(ok)
            else:it['spec'].pop('소재')
        if e.get('id'):same=e['id']
        if same is not None:
            why['have']+=1;say('HAVE',b,n,k,same)
            mineO=next((x for x in O if x['id']==same),None)
            # a price goes only to the very same thing: same page, or the same name but for the item number
            tk=lambda x:{z for z in nrm(x).split() if z not in('the','in','with','and','of','by') and not (re.search(r'\d',z) and len(z)>=5)}
            on=(mineO or {}).get('n') or (NOW[same][3] if same in NOW else '');a1,a2=tk(n),tk(on)
            sure=bool(e.get('id')) or srcs.get(key(src))==same or a1==a2 or (len(a1&a2)>=.8*len(a1|a2) and not (a1^a2)&{'mini','small','medium','large','nano','micro','xs','xl','extra','diamond','diamonds','pave','paved','white','yellow','rose','pink','gold','steel'})
            if it.get('pAt') and not sure:why['price of a like name']+=1;say('UNSURE',same,on,'<-',n,it.get('fp') or it['p']);it['np']=1;[it.pop(q,None) for q in('pAt','pSrc','fp')];it['p']=0
            if mineO: # an item of this collection seen again: what it lacked is filled in
                if it.get('pAt') and mineO.get('np'):mineO.update({q:it[q] for q in('p','pAt','pSrc','fp') if q in it});mineO.pop('np',0);why['price filled']+=1;say('FILL',same,n,it.get('fp') or it['p'])
                for q,v in (it['spec'] if sure else {}).items():
                    if q not in mineO.setdefault('spec',{}):mineO['spec'][q]=v;why['fact filled']+=1
                if not mineO.get('mt') and it.get('mt'):mineO['mt']=it['mt']
                continue
            if e.get('id') and same in NOW and not NOW[same][1]:
                add={q:v for q,v in it['spec'].items() if q not in NOW[same][5]}
                if add and same not in SP:SP[same]=add
            if it.get('pAt') and same not in FIX.get('nopatch',[]) and same in NOW and NOW[same][0] and not NOW[same][1] and same not in {x['id'] for x in PA}:PA.append({'id':same,'patch':{**{q:it[q] for q in('p','pAt','pSrc','fp') if q in it},'np':None}});say('PATCH',same,NOW[same][3:],'<-',n,it.get('fp') or it['p'])
            continue
        y=e.get('y')
        if isinstance(y,int) and 1700<=y<=2026 and str(y) in txt:it['y']=y
        if e.get('end') and it.get('np'):it['end']=e['end'] if e['end']==1 or str(e['end']) in txt else 1
        for q in ('cl','mt','spec'):
            if not it[q]:it.pop(q)
        m=re.search(r'(오 드 (?:퍼퓸|빠르펭|빠르팡|파르팡|뚜왈렛|뚜알렛|트왈렛|투알렛|투왈렛|투왈레트|코롱|콜로뉴)|엑스트레|퍼퓸|빠르펭|코롱)',k)
        if it['c']=='beauty' and it['s'] in('perfume','niche') and m and not it.get('spec',{}).get('농도'):it.setdefault('spec',{})['농도']=m[1]
        if not any(it.get(q) for q in('cl','mt','spec')) and it.get('np'):why['nothing but a name']+=1;say('EMPTY',b,n);continue
        i=slug(f'{b}-{n}')[:60].strip('-')
        z=2
        while i in ids:i=re.sub(r'-\d$','',i)[:57].rstrip('-')+f'-{z}';z+=1
        it['id']=i;ids.add(i);srcs[key(src)]=i;have[b].append((nrm(n),re.sub(r'\s','',k),e['s'],i));O.append(it)
# one scent in three bottle sizes is one item: the largest with a price stays
G=collections.defaultdict(list)
for x in O:G[x['b'],re.sub(r'\b\d+\s?ml\b|\s+$','',x['n'],flags=re.I).strip(' ,'),x['s']].append(x)
drop=set()
for g,l in G.items():
    if len(l)>1 and l[0]['c']=='beauty':
        ml=lambda x:int((re.search(r'(\d+)\s?ml',x['n']+' '+json.dumps(x.get('spec',{}),ensure_ascii=False),re.I) or [0,0])[1])
        l.sort(key=lambda x:(not x.get('np'),ml(x)),reverse=True);k0=l[0];sz=sorted({ml(x) for x in l}-{0})
        k0['k']=re.sub(r'\s*\d+\s?ml$','',k0['k'],flags=re.I);k0['n']=re.sub(r',?\s*\d+\s?ml$','',k0['n'],flags=re.I)
        if ml(k0) and k0.get('pAt'):k0['pz']=f'{ml(l[0]) or sz[-1]}ml'
        k0.setdefault('spec',{})['용량']=', '.join(f'{z}ml' for z in sz);drop|={x['id'] for x in l[1:]}
O=[x for x in O if x['id'] not in drop]
if '-d' in sys.argv:
    OID={y['id'] for y in O}
    st=lambda k:re.sub(r'(백|핸드백|숄더백|토트백|워치|지갑|스니커즈|로퍼)$','',re.sub(r'\s','',k))
    for x in O:
        a=set(nrm(x['n']).split())
        for hn,hk,hs,hi in have[x['b']]:
            if hi==x['id'] or hi in OID or hs!=x['s'] and st(hk)!=st(x['k']):continue
            q=set(hn.split());j=len(a&q)/max(1,len(a|q))
            if st(hk)==st(x['k']) or j>=.75:print('~',x['b'],'|',x['n'],'|',x['k'],'<>',hn,'|',hk,hi)
use=collections.Counter(x['b'] for x in O);NBO=[]
for i,b in NB.items():
    if not use[i]:continue
    NBO.append({k:v for k,v in dict(id=i,n=b['n'],k=b['k'],co=b['co'],y=b.get('y') if False else None,tier=b.get('tier') if b.get('tier') in('high','core') else 'core',web=b.get('web'),alias=list(dict.fromkeys([b['k'],b['n'].lower()])),line=b['line'],sig=[],src=[b['web']],fx=1).items() if v is not None or k=='y'})
PM={x['id']:x for x in PA}
for i,a in SP.items(): # facts an old item lacked
    q=PM.get(i)
    if q is None:q={'id':i,'patch':{}};PA.append(q)
    q['patch']['spec']={**NOW[i][6],**a}
if '-w' in sys.argv:
    sys.path.insert(0,'.work');import inch
    for x in O:
        for q in ('크기','케이스','용량'):
            if q in x.get('spec',{}):x['spec'][q]=re.sub(r'^케이스 ','',inch.conv(x['spec'][q]))
    open(OUT+'ic.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in O)+'\n')
    open(OUT+'ic.brands.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in NBO)+'\n')
    open(OUT+'zzic.patches.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in PA)+'\n')
    R=json.load(open(OUT+'roster.json'));R['ic']={'target':0,'brands':[f"{x['id']}|{x['n']}" for x in NBO]};json.dump(R,open(OUT+'roster.json','w'),ensure_ascii=False,indent=1)
print(len(PA),'old items get a price');print(len(O),'items',sum(1 for x in O if not x.get('np')),'with price',len(NBO),'new brands',dict(why),dict(lost))
