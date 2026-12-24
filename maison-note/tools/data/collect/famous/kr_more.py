# the houses of kr_new.py (Chloé, Alaïa, Max Mara, Acne Studios, Stella McCartney, Golden Goose, Baccarat, A. Lange & Söhne, Roger Dubuis, Loewe) -> rows for kr_conv.py
import json,re,html,os,collections
from urllib.parse import unquote as Q
from lat import hangul
from ksub import ksub,CATOF
import names,mk
from cls import CAT
D='.work/lux/kr/'
why=collections.Counter();NOK=[]
CODE={'alaia':r'-([A-Z0-9]{10,})\.html$','baccarat':r'--([A-Z0-9]+)\.html$','chloe':r'/([A-Z0-9]{10,})\.html$','max-mara':r'/p-(\d{8,})-','acne-studios':r'/([A-Z0-9]{5,}-[A-Z0-9]{3,4})\.html$','stella-mccartney':r'-([0-9A-Z]{12,})\.html$','golden-goose':r'-cod-([A-Z0-9.]+)\.html$','a-lange-soehne':r'-(\d{3}-\d{3})$','roger-dubuis':r'(rddb[a-z0-9]+)$','loewe':r'/([A-Z0-9]{6,}-[A-Z0-9]{4,})\.html$'}
STY={'alaia':lambda c:c[:11],'chloe':lambda c:re.match(r'(CH[A-Z]?\d\d[A-Z]{1,2}[A-Z0-9]{3,5}?)(?=[A-Z]?\d{2,3}[A-Z0-9]{0,3}$)',c)[1] if re.match(r'(CH[A-Z]?\d\d[A-Z]{1,2}[A-Z0-9]{3,5}?)(?=[A-Z]?\d{2,3}[A-Z0-9]{0,3}$)',c) else c[:9],'max-mara':lambda c:c[:10],'acne-studios':lambda c:c.split('-')[0],'stella-mccartney':lambda c:c[:12],'golden-goose':lambda c:c.split('.')[0],'loewe':lambda c:c.split('-')[0]}
SHELF={'chloe':{'bags':'가방','shoes':'슈즈','ready-to-wear':'의류','accessories':'액세서리','fragrances':'향수','fragrance':'향수','swimwear':'의류','jewelry':'주얼리','lingerie':'의류'},'loewe':{'bags':'가방','shoes':'슈즈','accessories':'액세서리','clothing':'의류','ready-to-wear':'의류'}}
CW={'black':'black','white':'white','ivory':'white','cream':'white','ecru':'white','milk':'white','beige':'beige','sand':'beige','camel':'beige','tan':'brown','brown':'brown','chocolate':'brown','tobacco':'brown','hazelnut':'brown','grey':'grey','gray':'grey','navy':'navy','midnightblue':'navy','midnight':'navy','blue':'blue','ultramarine':'blue','aqua':'sky','sky':'sky','red':'red','bordeaux':'burgundy','burgundy':'burgundy','wine':'burgundy','pink':'pink','rose':'pink','purple':'purple','violet':'purple','lilac':'purple','green':'green','khaki':'khaki','kaki':'khaki','olive':'khaki','yellow':'yellow','orange':'orange','rust':'orange','gold':'gold','golden':'gold','silver':'silver','bronze':'brown','nude':'beige','natural':'beige','stone':'beige','clay':'brown','multicolor':'multi','multicolour':'multi','multi':'multi'}
def ecol(t):
    w=re.findall('[a-z]+',t.lower().replace('_',' '));return [CW[z] for z in w[::-1] if z in CW][:1]
def pairs(t):
    """'3% 나일론, 97% 캐시미어' or '울 89%, 캐시미어 10%' -> '캐시미어 97%, 나일론 3%', largest first; '' unless the parts make a whole"""
    a=re.findall(r'(\d{1,3}(?:[.,]\d)?) ?% ?([가-힣][가-힣 ]{0,18}?)(?= ?(?:,|;|/|\.|\(|·|$|\d))',t);b_=re.findall(r'([가-힣][가-힣 ]{0,18}?) ?(\d{1,3}(?:[.,]\d)?) ?%',t)
    for q in ([(float(n.replace(',','.')),w) for n,w in a],[(float(n.replace(',','.')),w) for w,n in b_]):
        o=[];z=0
        for n,w in q:
            o.append((n,w.strip()));z+=n
            if z>=99.4:break
        if o and 98<=z<=101:
            o.sort(key=lambda y:-y[0]);return ', '.join('%s %s%%'%(re.sub(r'^(면|유기농 면)$','코튼',w),('%.1f'%n).rstrip('0').rstrip('.')) for n,w in o[:4])
    return ''
def lines(x):return [z.strip() for z in x['x'].split('·') if z.strip()]
def rows(comp,mats,cols,size,compact,uq):
    O=[]
    for b in CODE:
        f=D+b+'.jsonl'
        if not os.path.exists(f):continue
        for l in open(f):
            x=json.loads(l);u=Q(x['u']);m=re.search(CODE[b],u)
            def no(w):why[b+' '+w]+=1
            if not m:no('code');continue
            code=m[1].upper();t=compact(x['x']);ld=(x['ld'] or [{}])[0];h=re.sub(r'\s+',' ',html.unescape(x['h1'] or '')).strip();og={k:html.unescape(v) for k,v in x['og'].items()}
            if re.search(r'키즈|아동|베이비 의류|4-10세|\bkids\b|퍼킹|fucking|선물 포장|기프트 카드|스트랩$|교체|각인 서비스',h+' '+u) or '키즈 ·' in t[:3000] and b=='golden-goose' and '여성 ·' not in t[:3000] or re.search(r'\((?:4-10|0-3|\d+-\d+)세\)',str(ld.get('category'))):no('not an item');continue
            sp={};col='';mat='';g=['W'];s=None;bc=[];en='';np=1;end=0;extra=''
            V=ld.get('hasVariant') or [];v0=(V if isinstance(V,list) else [V])[0] if V else {};desc=re.sub(r'<[^>]+>',' ',html.unescape(str(ld.get('description') or v0.get('description') or og.get('og:description') or '')))
            i=t.find(h[:18]) if h else -1
            A=[int(z.replace(',','')) for z in re.findall(r'₩ ?(\d{1,3}(?:,\d{3})+)',t)];of=ld.get('offers') or v0.get('offers') or {};of=of[0] if isinstance(of,list) and of else of;lp=0
            try:lp=int(float(of.get('price') or 0)) if of.get('priceCurrency')=='KRW' else 0
            except (ValueError,AttributeError):lp=0
            pr=0
            # the price on the page: the former one where the page shows a reduction
            near=[]
            for mm in re.finditer(re.escape(h[:24]),t) if h else []:
                near=[int(z.replace(',','')) for z in re.findall(r'(?:₩|KRW) ?(\d{1,3}(?:,\d{3})+)',t[mm.end():mm.end()+(150 if b!='acne-studios' else 90)])]
                if near:break
            if near and (not lp or lp in near):
                cand=[z for z in near[:2] if lp and lp<=z<=lp*3.4 or not lp];pr=max(cand) if cand else 0
            elif lp and not near:pr=lp
            if b=='baccarat': # each address is one version: its own offer
                q=[v for v in (V if isinstance(V,list) else [V]) if str(v.get('sku') or '').upper()==code or code in str((v.get('offers') or {}).get('url') if isinstance(v.get('offers'),dict) else '')];o_=(q[0].get('offers') if q else ld.get('offers')) or {};o_=o_[0] if isinstance(o_,list) and o_ else o_
                try:pr=int(float(o_.get('price') or 0)) if isinstance(o_,dict) and o_.get('priceCurrency')=='KRW' else pr
                except ValueError:pass
            if b in('chloe','max-mara','acne-studios') and pr%10000 and pr%5000:pr=0;no('price of a reduction')
            if b=='alaia':
                k=re.sub('^ALAÏA ','',ld.get('name') or h);k=re.sub(r'\bLE (CŒUR|COEUR)\b','르 쾨르',k);mat=(re.search(r'메인 소재: ([^.]+)',str(ld.get('material') or v0.get('material') or '')) or ['',''])[1];col=ld.get('color') or '';bc=[z for z in x['bc'] if 'ALA' not in z and z not in('Home',k)][:2];bc=[z for z in bc if not re.search('레디 투',z)] or (['의류'] if bc else []);bc=[{'AA1':'가방','AA3':'슈즈','AA9':'의류','AAJ':'주얼리'}[code[:3]]] if code[:3] in('AA1','AA3','AA9','AAJ') else bc
            elif b=='chloe':
                k=h;q=re.search(r'/p/([a-z-]+)/([a-z-]+)/',u);bc=[SHELF[b].get(q[1],'의류')] if q else [];col=ecol(str(ld.get('color') or ''));k=k.replace('Chloé','끌로에').replace('CHLOÉ','끌로에')
            elif b=='max-mara':
                k=re.sub(r'^\[([^\]]+)\]\s*',r'\1 ',re.sub(r'\s*-\s*[A-Za-z -]+$','',ld.get('name') or h));bc=[z for z in x['bc'] if z not in('Home',k)];mat=(re.search(r'(?:원단|겉감|소재|외부)?\s*([^;]+)',str(ld.get('material') or '')) or ['',''])[1];mm=re.search(r'-\s*([A-Za-z -]+)$',ld.get('name') or h);col=ecol(mm[1]) if mm else ''
                if re.search(r'· (WEEKEND|SPORTMAX|MARELLA)',t[:i+300] if i>0 else t[:1500]):no('another line');continue
                mm=re.search(r'(?:총장|기장)\s*:\s*(\d{2,3}(?:\.\d)?) ?cm',desc)
                if mm:sp['길이']=mm[1]+'cm'
            elif b=='acne-studios':
                k=h;col=ld.get('color') or '';bc=[z for z in x['bc'] if z!=h] or [str(ld.get('category') or '')];q=re.search(r'\b[A-Z]{2}-(UX|WN|MN|WM)-',t+desc);wo='여성 모델' in t;ma='남성 모델' in t;g=['U'] if q and q[1]=='UX' or wo and ma else ['W'] if q and q[1]=='WN' or wo else ['M'] if q and q[1]=='MN' or ma else ['U']
                mm=re.search(r'겉감: ([^·]+)',t);mat=mm[1].split('안감')[0] if mm else ''
            elif b=='stella-mccartney':
                k=h;q=re.search(r'컬러 · ([가-힣A-Za-z ]{1,16}) ·',t[i:i+400]);col=q[1] if q else '';q=u.split('/kr/ko/')[1].split('/')
                if not og.get('og:title','WOMEN').startswith('WOMEN') and '여성' not in q[0]:no('not for women');continue
                bc=[z.replace('-',' ') for z in q[1:-1]]
            elif b=='golden-goose':
                k=h;g=['W'] if '여성' in h or re.search(r'· 여성 · ',t[:2500]) else ['M'] if '남성' in h or '· 남성 · ' in t[:2500] else ['U'];k=re.sub(r'^(여성|남성)\s*','',k);bc=[str(ld.get('category') or '')];col=''
            elif b=='baccarat':
                k=re.sub(r'\s*\([^()]*[A-Za-z]{3}[^()]*\)\s*',' ',h).strip() or h;mm=re.search(r'\(([^()가-힣]*[A-Za-z]{3}[^()가-힣]*)\)',h);en=mm[1] if mm else '';bc=[z for z in x['bc'] if z!='Home' and z!=h];g=['U'];mat=str(ld.get('material') or v0.get('material') or '')
                z=t[i+len(h):i+len(h)+120];q=re.findall(r'(높이|너비|직경|지름|길이|폭): (\d+(?:[.,]\d+)?) ?cm',z);
                if q:sp['크기']=', '.join(f"{a} {re.sub(r'\.?0+$','',n_.replace(',','.')) if '.' in n_.replace(',','.') else n_}cm" for a,n_ in q[:3])
                q=re.search(r'(?<![\d.,])(\d+(?:[.,]\d+)?) ?(cl|ml)\b',z)
                if q:sp['용량']=q[1].replace(',','.')+q[2]
            elif b in('a-lange-soehne','roger-dubuis'):
                g=['U'];ref=code.replace('-','.') if b[0]=='a' else code
                k=h;mm=re.search(re.escape(h)+r' · ((?:750|950|18K|585) [가-힣 ]{2,12}|[가-힣]*스틸|허니골드®?|HONEYGOLD®?|티타늄) ?소재',t);mat=mm[1].strip() if mm else ''
                if b[0]=='a':
                    k=lange(h)
                    if not k:no('name');continue
                    mat=re.sub(r'^750 ','18K ',mat).replace('950 ','')
                    mm=re.search(r'케이스 직경: (\d+(?:[.,]\d+)?) ?mm',t);extra=mm[1].replace(',','.') if mm else ''
                    mm=re.search(r'파워 리저브 · (\d+) ?시간',t);
                    if mm:sp['파워 리저브']=mm[1]+'시간'
                    mm=re.search(r'(매뉴얼|셀프|오토매틱) ?와인딩|셀프와인딩',t);sp.update({'무브먼트':'수동' if mm and mm[0][0]=='매' else '자동'} if mm else {})
                    end=1 if '현재 판매 중인 컬렉션에 속하지 않습니다' in t else 0
                else:
                    mm=re.search(r'(\d{2}) ?mm, ?(매뉴얼|오토매틱|셀프)',t);extra=mm[1] if mm else (re.search(r'-(\d\d)mm-',u) or ['',''])[1];sp.update({'무브먼트':'수동' if mm[2]=='매뉴얼' else '자동'} if mm else {});mat=next((z for z in('화이트 골드','핑크 골드','옐로 골드','로즈 골드','티타늄','카본','코발트','스테인리스 스틸','스틸','세라믹') if re.search(z.replace(' ',' ?'),h+' '+og.get('og:title','')+' '+(x['bc'][-1] if x['bc'] else '')) or re.search(z+' (?:소재의 )?케이스',t)),'')
                    k=re.sub(r'\s+(에디션)$','',k)
                    if not re.search('[가-힣]',k):no('name');continue
                    col_=next((z for z in x['bc'] if z in('엑스칼리버','벨벳','레전드','퓨전')),'엑스칼리버' if 'excalibur' in u else '');k=(col_+' ' if col_ and col_ not in k else '')+k
                np=2;pr=0;sp['레퍼런스']=ref;s=ksub(k,['시계'],'watch') or 'otherwatch';s=s if CATOF.get(s)=='watch' else 'otherwatch'
            elif b=='loewe':
                q=u.split('/usa/en/')[1].split('/');g=['M'] if q[0]=='men' else ['W'] if q[0]=='women' else ['U'];en=h;s=mk.head(h) or mk.sub(h) or mk.sub(q[-3].replace('-',' '))
                s={'cufff':'hoop','crossbody2':'shoulder','_perfume':'perfume','_watch':None}.get(s,s)
                s='shoulder' if s=='game' else s
                if q[-3] in('pouches-and-clutches','pouches') and s in('wallet',) and 'on chain' in h.lower():s='woc'
                if q[1:2]==['bags'] and CAT.get(s)!='bag' and s not in('wallet','cardholder','pouch','keyring'):s='tote' if 'tote' in h.lower() else 'bucket' if 'bucket' in h.lower() else 'basket' if 'basket' in h.lower() else 'clutch' if 'clutch' in h.lower() else 'shoulder'
                if q[1:2]==['shoes'] and CAT.get(s)!='shoes':s=None
                s='shoulder' if re.search(r'\bbag( in|$)',h) and CAT.get(s)!='bag' and q[1:2]!=['shoes'] else 'shirt' if re.search(r'\bshirt( in|$)',h.lower()) and s in('hoodie','knit') else 'cardigan' if re.search(r'\bcardigan( in|$)',h.lower()) and s=='hoodie' else s
                if not s or q[0]=='perfumes' or CAT.get(s) in('beauty',):no('kind '+q[-3]);continue
                k=names.name(h,'loewe',s,'');k=re.sub(r'\s+',' ',k).strip();mm=re.search(re.escape(h)+r' (.*?) - LOEWE',og.get('og:title',''));col=ecol(mm[1]) if mm else ''
                e=dict(b=b,t=h,s=s,c=CAT[s],g=g,body=og.get('og:description','').replace('*',' . '),opt={},tags=[],items=[dict(title=h)],col=[]);SP,mt_=P2['spec_of'](e);sp={a:z for a,z in SP.items() if a in('소재','굽','크기','여밈','넥라인','앞코','핏')};mat='';pr=0;np=1
            else:continue
            k=hangul(k,b);k=re.sub(r'(\d+) ?(ML|MM|CM)\b',lambda m_:m_[1]+m_[2].lower(),k);k=re.sub(r'\s+',' ',k.replace('스웻','스웨트').replace('바게트 백','바게트 백').replace(' ,',',')).strip(' -,.')
            if not re.search('[가-힣]',k) or len(k)<2:no('name');continue
            if not s:s=ksub(k,bc)
            if b in('alaia','chloe') and s=='bodycare':s='top'
            if b=='baccarat' and not s:
                z=' '.join(bc);s='lighting' if re.search('조명|샹들리에|램프',z) else 'jewelry' if 0 else 'glassware' if re.search('글라스|다이닝|바웨어',z) else 'vase' if re.search('홈데코|파인피스|오브제|조각',z) else None
            if b=='baccarat':
                z=(en+' '+h).lower();s='lighting' if re.search('lamp|chandelier|sconce|램프|샹들리에|월 유닛',z) else 'tray' if re.search('vide-?poche|ashtray|비데포쉬',z) else 'tableware' if 'ice bucket' in z and 'tumbler' not in z else 'lighter' if 'humidor' in z else 'vase' if s in('mini','clutch','travel') else s
            if not s:no('kind');NOK.append((b,k,bc));continue
            c=CATOF.get(s) or CAT.get(s)
            if b=='baccarat' and re.search('조명|샹들리에',' '.join(bc)) and c!='jewelry':s,c='lighting','home'
            if b=='baccarat' and c not in('home','jewelry','beauty','acc'):s,c='vase','home'
            if b!='loewe':
                cp=pairs(mat) if mat and '%' in mat else ''
                if cp and c not in('watch','jewelry'):sp['소재']=re.sub(r'(?<![가-힣])면(?= )','코튼',cp).replace('일스킨 가죽','장어 가죽').replace('캐시미어 울','캐시미어').replace('쿠프로','큐프로').replace('엘라스테인','엘라스탄').replace('송아지 가죽','카프스킨')
                elif mat and '%' not in mat and len(mat)<=40 and not re.search('원단|소재',mat) and re.search('[가-힣]',mat):sp['소재']=mat.strip()
                elif b=='stella-mccartney':
                    dt=t[t.find('제품 세부 정보'):][:2600];z=re.search(r'(?:구성|소재|겉감)\s*[:·]\s*(?:겉감:? ?)?([^·]*?%[^·]{0,90})',dt);cp=pairs(z[1]) if z else ''
                    veg=c in('bag','shoes','acc') and s not in('scarf','muffler','beanie','gloves','socks') and re.search('가죽 ?대체|대체하는|비건',dt[:1600])
                    if veg:sp['소재']='비건 가죽 대체 소재'+(f' ({cp})' if cp else '')
                    elif cp:sp['소재']=cp
                if '소재' not in sp and c in('clothing','bag','shoes','acc'):
                    q=re.findall(r'(비건 레더|인조 가죽|그레인 카프스킨|카프스킨|나파 가죽|나파 레더|나파|램스킨|양가죽|스웨이드|페이턴트 가죽|나일론|캔버스|데님|캐시미어|실크|울|코튼|리넨|린넨|라피아|시어링|벨벳|새틴|가죽|레더)(?![가-힣]*(?: 안감| 라이닝| 트리밍| 디테일))',re.sub(r'(안감|라이닝|트리밍|디테일).*$','',k)) or re.findall(r'(그레인 카프스킨|카프스킨|나파 가죽|램스킨|양가죽|스웨이드|나일론|캔버스|데님|캐시미어|실크|코튼|리넨|라피아|시어링|벨벳|새틴)(?:로| 소재)',desc[:160])
                    if q:sp['소재']=q[0].replace('린넨','리넨')
                if b=='stella-mccartney' and re.search('가죽|레더|스웨이드|나파|카프|시어링|퍼(?![가-힣])',sp.get('소재','')) and not re.search('비건|인조|대체|우레탄|폴리',sp['소재']) and '%' not in sp['소재']:sp['소재']='비건 가죽 대체 소재' # the house uses no animal leather
                if c in('bag','acc','home') and '크기' not in sp:
                    z=size(desc+' · '+t[i:i+2600]) if b!='baccarat' else ''
                    mm=re.search(r'L ?(\d+(?:[.,]\d+)?) ?x ?H ?(\d+(?:[.,]\d+)?)(?: ?x ?D ?(\d+(?:[.,]\d+)?))?',desc)
                    mm=mm or re.search(r'(\d{1,3}(?:[.,]\d+)?) ?(?:cm)? ?x ?(\d{1,3}(?:[.,]\d+)?) ?(?:cm)?(?: ?x ?(\d{1,3}(?:[.,]\d+)?))? ?cm',t[t.find('제품 세부 정보'):][:2600] if b=='stella-mccartney' else desc)
                    if mm:z=' x '.join(y.replace(',','.') for y in mm.groups() if y)+'cm'
                    if z:sp['크기']=z
                if c=='shoes':
                    mm=re.search(r'(?:굽|힐)(?: 높이)?[^\d·.]{0,6}(\d{1,3}(?:[.,]\d)?) ?(mm|cm)|(\d{1,3}(?:[.,]\d)?) ?(mm|cm) (?:높이의 )?(?:굽|힐|플랫폼)',desc+' '+t[i:i+2600])
                    if mm:
                        v=float((mm[1] or mm[3]).replace(',','.'))/(10 if (mm[2] or mm[4])=='mm' else 1)
                        if .5<=v<=17:sp['굽']=('%.1f'%v).rstrip('0').rstrip('.')+'cm'
                mm=re.search(r'(이탈리아|프랑스|스페인|포르투갈|루마니아|튀르키예|중국|인도|불가리아|헝가리|영국|일본|스코틀랜드)(?:에서)? ?(?:제조|제작|생산)|(?:제조국|원산지)\s*[:·]?\s*(이탈리아|프랑스|스페인|포르투갈|루마니아|튀르키예|중국|인도|불가리아|헝가리|영국|일본)',desc+' · '+t[i:i+3500])
                if mm and len(sp)<5 and c!='watch':sp['제조']=mm[1] or mm[2]
            if c=='watch' and extra:sp['케이스']=(sp.pop('소재','')+' '+extra+'mm').strip()
            if b=='baccarat' and '소재' not in sp and c=='home' and '크리스탈' in desc+h:sp['소재']='크리스탈'
            mt=mt_[:5] if b=='loewe' else [z for z in mats(sp.get('소재','')+(', '+sp.get('케이스','') if c=='watch' else '')) if z and not(z=='metal' and c in('jewelry','watch'))]
            if 'silk' in mt and not re.search('실크|견',sp.get('소재','')):mt.remove('silk')
            if b!='loewe' and re.search('비건|인조',sp.get('소재','')):mt=['synthetic']
            if b=='baccarat':mt=[z for z in mt if z!='silk']
            cl=col if isinstance(col,list) else uq([z for z in cols(col) if z])
            if not cl and c in('clothing','bag','shoes','acc'):cl=uq([z for z in cols(k) if z])
            if c=='jewelry':cl=uq([{'yg':'gold','wg':'silver','rg':'rosegold','silver':'silver','gold':'gold'}[z] for z in mt if z in('yg','wg','rg','silver','gold')]) or cl
            if c=='beauty':mt=[];cl=[];sp.pop('소재',None)
            if s in('sunglasses','glasses'):mt=[z for z in mt if z in('resin','titanium','steel','metal')]
            im=pics(b,x,ld,v0,code,og)
            n=(en if en else {'loewe':h}.get(b) or TYE.get(s,'Item'))[:88-len(code)]+' '+code if b not in('a-lange-soehne','roger-dubuis') else re.sub(r'\s+',' ',(h.title() if b[0]=='a' else 'Excalibur' if 'excalibur' in u else 'Watch')+' '+ref)
            mt=['wg'] if 0 else mt
            O.append(dict(b=b,n=n,k=k[:60],c=c,s=s,g=g,p=pr,np=np,end=end,cl=cl[:12],mt=mt,spec={a:z.strip(' .').replace('카우레더','소가죽') if a=='소재' else z for a,z in sp.items() if z and len(z)<=80},src=x['u'],code=code,st=STY[b](code) if b in STY else code,im=im,col=col if isinstance(col,str) else '',sale=0))
    return O
TYE=json.load(open('.work/lux/type_en.json'))
P2={'re':re}
def _p2():
    import sys
    s_=open('.work/pick2.py').read();A=sys.argv;sys.argv=A[:1];exec(compile(s_[:s_.index('C=json.load(open(')]+s_[s_.index('def spec_of(e)'):s_.index('def brand(x)')],'pick2','exec'),P2);sys.argv=A
_p2()
LG=[('GRAND LANGE 1 MOON PHASE','그랜드 랑에 1 문페이즈'),('LITTLE LANGE 1 MOON PHASE','리틀 랑에 1 문페이즈'),('LANGE 1','랑에 1'),('GRAND','그랜드'),('LITTLE','리틀'),('TIME ZONE','타임 존'),('MOON PHASE','문페이즈'),('LUNA MUNDI','루나 문디'),('SOUTHERN CROSS','서던 크로스'),('URSA MAJOR','어사 메이저'),('PERPETUAL CALENDAR','퍼페추얼 캘린더'),('ANNUAL CALENDAR','애뉴얼 캘린더'),('OUTSIZE DATE','아웃사이즈 데이트'),('BIG DATE','빅 데이트'),('RATTRAPANTE','라트라팡테'),('CHRONOGRAPH','크로노그래프'),('TOURBOGRAPH','투르보그래프'),('POUR LE MÉRITE','푸르 르 메리트'),('POUR LE MERITE','푸르 르 메리트'),('TOURBILLON','투르비용'),('UP/DOWN','업/다운'),('MINUTE REPEATER','미닛 리피터'),('ZEITWERK','자이트베르크'),('STRIKING TIME','스트라이킹 타임'),('DECIMAL STRIKE','데시멀 스트라이크'),('DATE','데이트'),('SAXONIA','삭소니아'),('THIN','씬'),('AUTOMATIC','오토매틱'),('DATOGRAPH','다토그래프'),('RICHARD LANGE','리차드 랑에'),('JUMPING SECONDS','점핑 세컨즈'),('TERRALUNA','테라루나'),('ODYSSEUS','오디세우스'),('TRIPLE SPLIT','트리플 스플릿'),('DOUBLE SPLIT','더블 스플릿'),('LUMEN','루멘'),('HONEYGOLD','허니골드'),('CABARET','카바레'),('HANDWERKSKUNST','한트베르크스쿤스트'),('ARKADE','아르카데'),('HOMAGE TO','오마주 투'),('F. A. LANGE','F. A. 랑에'),('F.A. LANGE','F. A. 랑에'),('SOIRÉE','수아레'),('SOIREE','수아레'),('LANGEMATIK','랑에마틱'),('PERPETUAL','퍼페추얼'),('ANNIVERSARY','애니버서리'),('25TH','25주년'),('SAX-0-MAT','작소마트'),('LANGE 31','랑에 31'),('HAMPTON','햄프턴'),('EDITION','에디션'),('LANGE','랑에'),('WALTER LANGE','발터 랑에'),('GRANDE','그랑드'),('PLATINUM','플래티넘'),('THE',''),('AND','&'),('WITH',''),('MULTI-YEAR','멀티 이어'),('BLUE',"블루"),('SERIES','시리즈')]
def lange(h):
    t=re.sub(r'[®™“”"]','',h.upper()).replace('‑','-')
    for a,z in LG:t=re.sub(r'(?<![A-ZÀ-Þ])'+re.escape(a)+r'(?![A-ZÀ-Þ])',z,t)
    t=re.sub(r'\s+',' ',t).strip(' -');return t if re.fullmatch(r'[가-힣0-9A-Z./&\- ]+',t) and not re.search('[A-Z]{3}',t) and (re.search('[가-힣]',t) or t=='1815') else ''
def pics(b,x,ld,v0,code,og):
    I=ld.get('image') or v0.get('image') or [];I=I if isinstance(I,list) else [I];I=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in I];im=[i for i in I if isinstance(i,str) and i.startswith('http')]
    c=re.sub('[^A-Z0-9]','',code);A=[html.unescape(i) for i in x['im']]
    key={'max-mara':code[:13],'loewe':code.replace('-','_'),'acne-studios':code,'golden-goose':code.rsplit('.',1)[0],'baccarat':code}.get(b,code)
    more=[i for i in A if key in Q(i) or c in re.sub('[^A-Z0-9]','',Q(i).upper().split('/')[-1])]
    o=html.unescape(og.get('og:image') or '')
    if b in('a-lange-soehne','roger-dubuis'):im=[i for i in im if i]+([o] if o.startswith('http') else [])
    else:im=im+more
    if not im and o.startswith('http') and not re.search('(?i)logo|default|share',o):im=[o]
    r=[];s=set()
    for i in im:
        i=re.sub(r'["<>].*$','',i).strip();i=re.sub(' ','%20',i);q=re.sub(r'\?.*$','',i)
        if q.split('/')[-1].rsplit('.',1)[0] in s or re.search(r'(?i)\.svg|/logos?[/._-]|favicon|/icons?/|[-_]icon[-_.]|placeholder|noimage|_sw\.|swatch|sw=64',i):continue
        s.add(q.split('/')[-1].rsplit('.',1)[0]);r.append(sized(b,i,q))
    return r[:7]
def sized(b,i,q):
    PX={'chloe':'https://www.chloe.com/dw/image/v2/BLMX_PRD','alaia':'https://www.maison-alaia.com/dw/image/v2/BKHJ_PRD'}.get(b)
    if PX and '/images/all-images/' in q:return PX+re.sub(r'^https://[^/]+(/dw/image/v2/[A-Z_]+)?','',q).rsplit('.',1)[0]+'.jpeg?sw={w}&sfrm=png&q=90' # as the site itself asks for them
    if 'demandware.static' in i or 'mobify-storefront' in i:
        if '/dw/image/v2/' in i:return q+'?sw={w}' if b!='loewe' else q+'?sw={w}'
        return i
    return i
if __name__=='__main__':
    import sys,random
    K={};s_=open('.work/lux/kr_conv.py').read();exec(compile(s_[:s_.index("CODE={")],'k','exec'),K)
    O=rows(K['comp'],K['mats'],K['cols'],K['size'],K['compact'],K['uq'])
    print(len(O),collections.Counter(o['b'] for o in O),'priced',collections.Counter(o['b'] for o in O if o['p']),dict(why));print(len(NOK),NOK[:40])
    from lat import MISS;print(MISS.most_common(60));random.seed(int(sys.argv[1]));bs=sys.argv[2:]
    for o in random.sample([o for o in O if not bs or o['b'] in bs],min(60,len(O))):print(o['b'][:8],'|',o['k'],'|',o['n'][:44],'|',o['s'],o['g'][0],o['p'] or ('np%d'%o['np']),'END' if o['end'] else '',o['cl'],o['mt'],o['spec'],o['st'],len(o['im']))
