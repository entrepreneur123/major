# further houses read by kr_op.py -> rows for kr_conv.py: Omega, Boucheron, Messika, Buccellati, Giorgio Armani, Jo Malone, Frederic Malle, Qeelin, Glashütte Original (Korean pages) and four Swiss houses that show the Swiss or US price
import json,re,html,os,collections
from urllib.parse import unquote as Q
from lat import hangul
from ksub import ksub,CATOF
import names,mk
from cls import CAT
D='.work/lux/kr/';why=collections.Counter();NOK=[]
CODE={'omega':r'-([a-z]{0,4}[0-9a-z]{8,14})$','boucheron':r'-(j[a-z]{1,3}\d{4,})\.html$','messika':r'-(\d{4,}-[a-z0-9]+)$','buccellati':r'-([a-z]{3,}\d{6}[a-z0-9]*)\.html$','giorgio-armani':r'-cod-([A-Z0-9-]+)/?$','jo-malone':r'/product/\d+/(\d+)','frederic-malle':r'/product/[^/]+/(\d+)/','qeelin':r'/detail/([A-Z0-9]+)$','glashuette-original':r'(\d-\d\d-\d\d-\d\d-\d\d-\d\d(?:-\d\d)?)$','parmigiani':r'/en/watches/([^/]+)/?$','ulysse-nardin':r'/watches/[^/]+/([0-9][0-9a-z-]+)$','h-moser':r'(\d{4}-\d{4})$','girard-perregaux':r'/watches/[^/]+/([0-9][0-9a-z-]+)$'}
STY={'buccellati':lambda c:re.match(r'[A-Z]+\d{6}',c)[0],'giorgio-armani':lambda c:'-'.join(c.split('-')[:2])}
CHF,USD=1500.0,1333.33
MET=[('화이트 골드','wg','silver'),('핑크 골드','rg','rosegold'),('로즈 골드','rg','rosegold'),('세드나','rg','rosegold'),('레드 골드','rg','rosegold'),('옐로우 골드','yg','gold'),('옐로 골드','yg','gold'),('문샤인','yg','gold'),('카노푸스','wg','silver'),('플래티넘','platinum','silver'),('플래티늄','platinum','silver'),('티타늄','titanium','silver'),('세라믹','ceramic',''),('브론즈','bronze','gold'),('스틸','steel','silver'),('실버','silver','silver')]
STONE=['다이아몬드','사파이어','에메랄드','루비','오닉스','말라카이트','자개','마더 오브 펄','라피스 라줄리','터콰이즈','아쿠아프레이즈','가넷','토파즈','진주','차보라이트','투르말린','커넬리언','오팔','크리스털','아쿠아마린','옥','스피넬','탄자나이트']
MTS={'다이아몬드':'diamond','진주':'pearl','오닉스':'mop','자개':'mop','마더 오브 펄':'mop','크리스털':'crystal'}
WCASE=[('rose gold','로즈 골드','rg','rosegold'),('red gold','레드 골드','rg','rosegold'),('5n','레드 골드','rg','rosegold'),('white gold','화이트 골드','wg','silver'),('yellow gold','옐로 골드','yg','gold'),('platinum','플래티넘','platinum','silver'),('titanium','티타늄','titanium','silver'),('bronze','브론즈','bronze','gold'),('ceramic','세라믹','ceramic','black'),('carbon','카본','carbon','black'),('steel','스테인리스 스틸','steel','silver')]
AS={'Shirts':'셔츠','Knitwear':'니트웨어','T-shirts':'티셔츠','Trousers':'팬츠','Jackets':'재킷','Sunglasses':'선글라스','Sneakers':'스니커즈','Trousers and Skirts':'의류','Slip-ons':'슈즈','Loafers':'로퍼','Polo Shirts':'폴로','Handbags':'가방','Shirt and Tops':'의류','Loafers and Ballerinas':'슈즈','Outerwear':'의류','Ties':'타이','Heels':'펌프스','Suits and Tuxedos':'의류','Intimates':'의류','Shoulder Bags':'가방','Sweatshirts':'의류','Mini Bags and Clutches':'가방','Boots and Ankle Boots':'부츠','Dresses':'드레스','Jeans':'의류','Boots':'부츠','Travel Bags':'가방','Backpacks':'가방','Scarves and Foulards':'스카프','Hats and Gloves':'액세서리','Wallets and Small Leather Goods':'지갑','Lace-ups':'슈즈','Belts':'벨트','Swimwear':'의류','Coats':'코트','Skiwear':'의류','Loungewear':'의류','Sandals':'샌들','Glasses':'안경'}
FAL={'Shirts':'shirt','Knitwear':'knit','T-shirts':'tee','Trousers':'pants','Jackets':'blazer','Slip-ons':'loafer','Loafers':'loafer','Polo Shirts':'polo','Handbags':'tophandle','Heels':'pumps','Suits and Tuxedos':'suit','Shoulder Bags':'shoulder','Sweatshirts':'sweat','Dresses':'onepiece','Jeans':'denim','Boots':'boots','Backpacks':'backpack','Ties':'tie','Lace-ups':'derby','Sneakers':'sneakers','Travel Bags':'duffle'}
norm=lambda k:re.sub(r'(?<!\S)(\S{2,}) \1(?!\S)',r'\1',re.sub(r'\s+',' ',k.replace(' for ',' x ').replace('귀걸이','이어링').replace('귀고리','이어링').replace('목걸이','네크리스').replace('팔찌','브레이슬릿').replace('반지','링').replace('옐로우 골드','옐로 골드').replace('플래티늄','플래티넘').replace('린넨','리넨').replace('자켓','재킷').replace('가디건','카디건').replace('스웻','스웨트').replace('쥬얼리','주얼리'))).strip(' -,.')
WORDS={'laureato':'라우레아토','bridges':'브릿지','tonda':'톤다','toric':'토릭','kalpa':'칼파','sport':'스포츠','micro-rotor':'마이크로 로터','rattrapante':'라트라팡테','annual':'애뉴얼','gmt':'GMT','skeleton':'스켈레톤','hijri':'히즈리','no':'노','date':'데이트','verzasca':'베르자스카','gregorian':'그레고리안','ti49':'Ti49','milano':'밀라노','graphite':'그래파이트','warm':'웜','agave':'아가베','alta':'알타','rosa':'로사','siena':'시에나','cosc':'COSC','pf':'PF','quantieme':'퀀템','quantième':'퀀템','perpetuel':'퍼페추얼','perpétuel':'퍼페추얼','petite':'쁘띠','seconde':'세컨드','split-seconds':'스플릿 세컨즈','endeavour':'엔데버','streamliner':'스트림라이너','pioneer':'파이오니어','heritage':'헤리티지','centre':'센터','seconds':'세컨즈','cylindrical':'실린드리컬','concept':'콘셉트','vantablack':'반타블랙','perpetual':'퍼페추얼','retrograde':'레트로그레이드','flyback':'플라이백','chronograph':'크로노그래프','tourbillon':'투르비용','minute':'미닛','repeater':'리피터','wyoming':'와이오밍','jade':'제이드','sunny-side':'서니사이드','up':'업','swiss':'스위스','mad':'매드','red':'레드','burgundy':'버건디','freak':'프릭','blast':'블라스트','diver':'다이버','marine':'마린','torpilleur':'토르필뢰르','classico':'클라시코','manara':'마나라','manufacture':'매뉴팩처','dual':'듀얼','time':'타임','rat':'랫','ox':'옥스','tiger':'타이거','rabbit':'래빗','dragon':'드래곤','snake':'스네이크','horse':'호스','goat':'고트','rainbow':'레인보우','great':'그레이트','white':'화이트','lady':'레이디','moonphase':'문페이즈','executive':'이그제큐티브','magma':'마그마','enamel':'에나멜','sand':'샌드','gold':'골드','rose':'로즈','steel':'스틸','platinum':'플래티넘','silver':'실버','blue':'블루','green':'그린','grey':'그레이','black':'블랙','golden':'골든','natural':'내추럴','ice':'아이스','aventurine':'어벤추린','edition':'에디션','williams':'윌리엄스','fifty':'피프티','tribute':'트리뷰트','to':'투','the':'','with':'','and':'&','of':'오브','small':'스몰','moon':'문','genesis':'제네시스','one':'원','free':'프리','wheel':'휠','carbon':'카본','titanium':'티타늄','bronze':'브론즈','net':'넷','ops':'옵스','nomad':'노마드','crystalium':'크리스탈리움','jungle':'정글','hourstriker':'아워스트라이커','san':'산','marco':'마르코','cloisonné':'클루아조네','cloisonne':'클루아조네','jade2':'제이드','hammerhead':'해머헤드','shark':'샤크','lemon':'레몬','monaco':'모나코','yacht':'요트','show':'쇼','limited':'리미티드','automatic':'오토매틱','slate':'슬레이트','cobalt':'코발트','london':'런던','sage':'세이지','milgauss':'','stone':'스톤','morning':'모닝','celadon':'셀라돈','two':'투','hands':'핸즈','purple':'퍼플','haze':'헤이즈','salmon':'살몬','midnight':'미드나잇','matrix':'매트릭스','funky':'펑키','fumé':'퓨메','fume':'퓨메','cosmic':'코스믹','lapis':'라피스','lazuli':'라줄리','tantalum':'탄탈럼','genta':'젠타','alpine':'알핀','eagles':'이글스','drivers':'드라이버스','mechanics':'메카닉스','arctic':'아크틱','sun':'선','berry':'베리','burnt':'번트','aqua':'아쿠아','spiced':'스파이스드','fruit':'프루트','salad':'샐러드','diamonds':'다이아몬드','diamond':'다이아몬드','day':'데이','night':'나이트','case':'케이스','bridge':'브릿지','three':'쓰리','flying':'플라잉','infinity':'인피니티','absolute':'앱솔루트','light':'라이트','shade':'쉐이드','ultramarine':'울트라마린','terracotta':'테라코타','copper':'코퍼','meteorite':'메테오라이트','eternity':'이터니티','cat':'캣','eye':'아이',"cat's":'캣츠','earth':'어스','poetic':'포에틱','classic':'클래식','orion':'오리온','triple':'트리플','full':'풀','calendar':'캘린더','skeletonized':'스켈레톤'}
def wname(t):
    o=[]
    for w in re.sub(r'[®™“”"]','',t).replace('–','-').split():
        l=w.lower().strip(',')
        if l in WORDS:z=WORDS[l]
        elif re.fullmatch(r"[\d.]+(mm)?|[A-Z]{1,3}\d*|\d+[A-Z]*|[-&/]|Ti\d+",w):z=w
        elif '-' in l and all(p in WORDS for p in l.split('-')):z=' '.join(WORDS[p] for p in l.split('-'))
        else:
            z=names.word(l);z=z if z and z!='-' and re.search('[가-힣]',z) else hangul(w,'watch')
        if z:o.append(z)
    return re.sub(r'\s+',' ',' '.join(o)).strip()
def rows(comp,mats,cols,size,compact,uq):
    O=[]
    for b in CODE:
        f=D+b+'.jsonl'
        if not os.path.exists(f):continue
        seen=set();nn=collections.Counter()
        for l in open(f):
            x=json.loads(l);u=Q(x['u']).rstrip('/') if b!='x' else x['u'];m=re.search(CODE[b],u)
            def no(w):why[b+' '+w]+=1
            if not m:no('code');continue
            code=m[1].upper()
            if code in seen:continue
            seen.add(code);t=re.sub(r'(\s*·\s*)+',' · ',x['x']);d=(x['ld'] or [{}])[0];h=re.sub(r'\s+',' ',html.unescape(x['h1'] or '')).strip();og={k:html.unescape(v) for k,v in x['og'].items()};of=d.get('offers') or {};of=of if isinstance(of,list) else [of]
            V=d.get('hasVariant') or [];V=V if isinstance(V,list) else [V]
            for v in V:
                q=v.get('offers') or [];of=of+(q if isinstance(q,list) else [q])
            P=[]
            for o in of:
                try:
                    if isinstance(o,dict) and float(o.get('price') or o.get('lowPrice') or 0)>0:P.append((float(o.get('price') or o.get('lowPrice')),o.get('priceCurrency')))
                except ValueError:pass
            sp={};mt=[];cl=[];g=['W'];col='';np=1;end=0;n='';fp=None;s=None;pr=0;won=[int(p) for p,c in P if c=='KRW'];desc=re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',html.unescape(str(d.get('description') or ''))))
            I=d.get('image') or [];I=I if isinstance(I,list) else [I];I=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in I];IM=[i for i in I if isinstance(i,str) and i.startswith('http')];A=[html.unescape(i) for i in x['im']]
            def metals(w,more=True):
                a=[z for z in MET if z[0] in w];o=[]
                for z in a:
                    if z[0]=='실버' and any(y[0].endswith('골드') for y in a) or z[0]=='스틸' and 'x' in o:continue
                    q=z[0].replace('옐로우','옐로').replace('플래티늄','플래티넘').replace('세드나','세드나 골드').replace('문샤인','문샤인 골드').replace('카노푸스','카노푸스 골드')
                    if q not in o:o.append(q);mt.append(z[1]);cl.append(z[2])
                st=[z for z in STONE if z in w and not(z=='옥' and not re.search(r'(?<![가-힣])옥(?![가-힣])',w))] if more else []
                for z in st:mt.append(MTS.get(z,'gem'))
                return ', '.join(uq(o+st)[:4])
            if b=='omega':
                k=re.sub(r'\s*\|\s*OMEGA.*$','',og.get('og:title') or d.get('name') or '');k=re.sub(r'\s*-\s*[A-Z]{0,4}[\d.A-Z]{8,}$','',k).strip();won=won[:1] or won
                if 'watch-omega' in u:
                    ref=re.search(r'(\d{3}\.\d\d\.\d\d\.\d\d\.\d\d\.\d{3})',og.get('og:title','')+' '+t);q=k.split(',',1);k=re.sub(r'(\d) ?mm',r'\1mm',q[0]).strip();w=q[1] if len(q)>1 else '';case=re.split(r' 및 ',w)[0];z=re.search(r'(\d\d(?:\.\d)?)mm',k);sm=metals(case,False);sp['케이스']=((sm or case.strip())+' '+(z[1]+'mm' if z else '')).strip();sp['레퍼런스']=ref[1] if ref else code
                    if ' 및 ' in w:sp['스트랩']=re.split(r' 및 ',w)[1].strip().replace('레더','가죽')
                    s=ksub(k+(' 크로노그래프' if '스피드마스터' in k and '문페이즈' not in k else ''),['시계'],'watch') or 'otherwatch';s=s if CATOF.get(s)=='watch' else 'otherwatch';en=re.sub(r'-\d{14}$','',u.split('/')[-1]).replace('watch-omega-','').replace('-',' ').title();en=re.sub(r'(\d) Mm',r'\1 mm',en).replace('Co Axial','Co-Axial').replace('150M','150M');n=f"{en} {sp['레퍼런스']}";z=int(float(z[1])) if z else 40;g=['W'] if z<=34 or '트레저' in k else ['M'] if z>=41 else ['U']
                else:
                    if re.search('시계 상자|스트랩|버클|시계 케이스|와치 박스|워치 박스|워치 롤|향수 샘플',k):no('watch box');continue
                    q=k.split(',',1);w=q[1] if len(q)>1 else '';jew=re.search('ring|bracelet|necklace|pendant|earring|stud|cufflinks|brooch|charm',u.split('/')[-1]);s=ksub(q[0],['주얼리'] if jew else ['액세서리']);sm=metals(w if jew else '');k=norm(q[0]+(' ('+w.strip()+')' if w.strip() and len(w)<24 else ''));sp={'소재':sm} if sm else {};g=['U'] if not jew else ['W'];n=re.sub(r'-[a-z0-9]+$','',u.split('/')[-1]).replace('omega-','',1).replace('-',' ').title()+' '+code
                    if not jew and not sm and w:cl=[z for z in cols(w) if z]
                k='오메가 '+k if k in('링','브레이슬릿') else k
            elif b=='boucheron':
                k=norm(h);z=re.search(re.escape(h[:20])+r'.{0,60}?₩ ?([\d,]+)',t);won=[int(z[1].replace(',',''))] if z else [];z=re.search(r'· 소재 · (.{5,260}?) · 제품 ·',t);w=re.sub(r'\*[^·]*','',z[1]) if z else '';sm=metals(w.replace('및',' '));sp={'소재':sm} if sm else {};q=re.search(r'다이아몬드 (\d+(?:\.\d+)?)캐럿',w)
                if q:sp['캐럿']='다이아몬드 '+q[1]+'캐럿'
                bc=['시계'] if re.search('워치|시계',k) else ['주얼리'];s=ksub(k,bc) if bc[0]=='주얼리' else 'jewelwatch';n=re.sub(r'-j[a-z]+\d+\.html$','',u.split('/')[-1]).replace('-',' ').title()+' '+code;IM=[re.sub(r'\?.*$','?width=1000',i) for i in A if '/'+code in i.upper()]
                if '향수' in k or '퍼퓸' in k:no('perfume');continue
            elif b=='messika':
                k=norm(h.split('|')[0]);sm=metals(k+' '+(re.search(r'메탈: ([^·]+)',t) or ['',''])[1]);sp={'소재':sm} if sm else {};q=re.search(r'(?:총 )?캐럿[^·\d]{0,14}(\d+(?:[.,]\d+)?)',t)
                if q:sp['캐럿']=q[1].replace(',','.')+'캐럿'
                s=ksub(k,['주얼리']);n=re.sub(r'-\d{4,}-\w+$','',u.split('/')[-1]).replace('-',' ').title()+' '+code
                if '타투' in k:no('tattoo');continue
            elif b=='buccellati':
                k=norm(h);sm=metals(k+' '+str(d.get('material') or '')+' '+desc[:240]);sp={'소재':sm} if sm else {};z=re.search(r'크기: ([\d., x×]+) ?(mm|cm)',t)
                if z and len(z[1])<24:sp['크기']=z[1].strip().replace(',','.')+z[2]
                sv=u.split('/')[-1];jw=re.search(r'-ja[a-z]+\d',sv);s=ksub(k,['주얼리'] if jw else ['홈']);n=re.sub(r'-[a-z]{3,}\d{6}[a-z0-9]*\.html$','',sv).replace('-',' ').title()+' '+code
                if jw and not s:s=next((v for a,v in(('ring','ring'),('bracelet','bracelet'),('earring','earring'),('necklace','necklace'),('pendant','necklace'),('eternelle','band'),('brooch','brooch'),('watch','jewelwatch')) if a in sv),None)
                if not jw and not s:s=next((v for a,v in(('plate','tableware'),('bowl','tableware'),('vase','vase'),('frame','vase'),('candle','tableware'),('tray','tray'),('spoon','cutlery'),('fork','cutlery'),('knife','cutlery'),('flute','glassware'),('cup','teaware'),('box','vase')) if a in sv),None)
                if not jw:g=['U'];cl=[];mt=[z for z in mt if z in('silver',)];sp['소재']=', '.join(z for z in sp.get('소재','').split(', ') if z in('실버','포슬린','크리스털')) or ('포슬린' if re.search('포슬린|도자기',desc+k) else '');sp={a:z for a,z in sp.items() if z}
                if CAT.get(s)=='jewelry' and not jw:s='tableware' if '냅킨' in k else None
            elif b=='giorgio-armani':
                q=t.split(' · ');ty=next((z for z in q[1:6] if z in AS),'');bc=[AS.get(ty,'의류')];col=''
                z=re.search(re.escape(h)+r' · ([가-힣A-Za-z /-]{2,24}) · \|',t);col=z[1] if z else ''
                if re.search('[가-힣]',h):k=norm(h);s=ksub(k,bc)
                else:
                    h_=re.sub(r'(?i)\s+(with|in)\b.*$','',h);s=mk.head(h_) or mk.sub(h_) or mk.head(h) or mk.sub(h);s={'cufff':'hoop','crossbody2':'shoulder'}.get(s,s)
                    if not s or CAT.get(s) in('beauty','home'):s=FAL.get(ty)
                    if not s:no('kind');NOK.append((b,h,ty));continue
                    k=norm(names.name(h,b,s,''))
                if not s or bc[0]=='선글라스' and s!='sunglasses':s={'선글라스':'sunglasses'}.get(bc[0]) or FAL.get(ty)
                if bc==['의류'] and CATOF.get(s) in('bag','jewelry'):s=FAL.get(ty)
                g=['W'] if "'Woman'" in str(x['bc']) or 'Woman' in x['bc'] else ['M'] if 'Man' in x['bc'] else ['M'] if re.match('GM|X2|8N1|8W1|2S|100|110|J',code) else ['W'];z=re.search(r'소재 및 관리 방법 · ([^·]*%[^·]*)',t);w=desc+' '+k;sm=''
                if z:sm=', '.join(uq([q_ for q_ in re.findall(r'[가-힣]+ ?\d+%|\d+% ?[가-힣]+',z[1])])[:4])
                if not sm:
                    q_=re.findall(r'(버진 울|캐시미어|실크|리넨|코튼|나파 가죽|나파 레더|스웨이드|램스킨|디어스킨|카프스킨|비스코스|울|벨벳|새틴|데님|레더|가죽|그레인 가죽)(?![가-힣]*(?: 안감| 라이닝| 트리밍| 디테일))',k) or re.findall(r'(버진 울|캐시미어|실크|리넨|코튼|나파 가죽|스웨이드|램스킨|디어스킨|카프스킨|비스코스|울|벨벳|데님)(?:로| 소재| 원단)',desc[:200]);sm=', '.join(uq(q_)[:2]).replace('레더','가죽') if q_ else ''
                if s=='sunglasses':sm=next((z for z in('아세테이트','티타늄','메탈') if z in desc),'')
                sp={'소재':sm} if sm else {};z=re.search(r'(이탈리아|프랑스|일본|중국|스페인|포르투갈|루마니아) ?제조',t)
                if z:sp['제조']=z[1]
                mt=[z for z in mats(sm) if z];cl=uq([z for z in cols(col) if z]);en=u.split('/')[-1].split('-cod-')[0].replace('-',' ').title();n=en[:88-len(code)]+' '+code;IM=['https://images.armani.com/image/upload/w_1000,q_auto,f_auto/'+i.split('/')[-1] for i in IM if 'images.armani.com' in i]
            elif b=='jo-malone':
                k=hangul(re.sub(r'\s+',' ',h.replace('&','앤')),'');g=['U'];z=re.search(r'₩([\d,]+) · (\d+(?:\.\d+)? ?(?:ml|g|kg))',t)
                if z:won=[int(z[1].replace(',',''))];sp['용량']=z[2]
                s='bodycare' if re.search(r'(?i)wash|lotion|cr[eè]me|shower|oil|hand|soap|balm|scrub|bath',h) else 'candle' if 'candle' in h.lower() else 'homescent' if re.search('(?i)diffuser|room spray|home spray|pillow',h) else 'perfume' if re.search('(?i)cologne|intense|spray|parfum',h) else None;n=h;cl=[]
                if re.search(r'(?i)collection|set\b|trio|duo|gift|세트|리필|refill',h):no('set');continue
            elif b=='frederic-malle':
                if re.search(r'(?i)sample|샘플|gift|set\b|리필|refill',h) and not re.search('(?i)perfume|퍼퓸',h):no('set');continue
                g=['U'];h2=re.sub(r'^\[([^\]]+)\]\s*',r'\1 ',h);k=hangul(h2,'');won=[int(float(og['product:price:amount']))] if og.get('product:price:currency')=='KRW' else won;s='vase' if re.search('화병|베이스',k) else 'bodycare' if re.search('핸드|바디|헤어|크림|샤워|비누|솝',k) else 'candle' if re.search('캔들$|캔들 ',k) and '텀블러' not in k else 'homescent' if re.search('인센스|룸|디퓨저|러버',k) else 'teaware' if re.search('머그|컵|소서|티팟',k) else 'vase' if '화병' in k or '베이스' in k else 'tableware' if re.search('디쉬|디시|플레이트|트레이|볼$|텀블러',k) else 'niche' if re.search(r'ml|퍼퓸|오 드',k) else None;z=re.search(r'(\d+) ?(ml|g)\b',h);sp={'용량':z[1]+z[2]} if z else {};n=h2
            elif b=='qeelin':
                a=re.sub(r'\s*\|.*$','',og.get('og:title',''));m2=re.match(r'^(.*?)의 ([^의]+)$',a);k=norm(m2[2] if m2 else h);z=re.search(r'소재：(.*?)(?: 다이아몬드 수| 원석| 사이즈| \*|$)',desc);sm=metals((z[1] if z else a).replace('화이트골드','화이트 골드').replace('로즈골드','로즈 골드').replace('옐로우골드','옐로 골드').replace('비취','옥'));sp={'소재':sm} if sm else {};s=ksub(k,['주얼리']);n='Qeelin '+code;won=[]
            elif b=='glashuette-original':
                k=wname(h);n=h+' '+code;s=ksub(k,['시계'],'watch') or 'otherwatch';s=s if CATOF.get(s)=='watch' else 'otherwatch';z=re.search(r'선택한 버전: · ([^·]+)',t);w=z[1].split(',') if z else [''];sm=metals(w[0].replace('/',' '),False);z=re.search(r'(\d\d(?:[.,]\d)?) ?mm',t);sp={'케이스':(sm+' '+(z[1].replace(',','.')+'mm' if z and 30<=float(z[1].replace(',','.'))<=47 else '')).strip(),'레퍼런스':code};g=['W'] if re.search('Serenade|Pavonina|Lady',h) else ['M'];IM=[og['og:image'].replace('width:1200,height:1200','width:1000')] if og.get('og:image','').startswith('http') else IM
                if len(w)>1:cl=uq([z for z in cols(w[1]) if z]) or cl
                sp={a:z for a,z in sp.items() if z};won=[]
            else: # Swiss houses in English
                ti=re.sub(r'\s+',' ',html.unescape(d.get('name') or h).replace('\u200b','')).strip();ref=(d.get('model') or d.get('sku') or '') if b in('h-moser','parmigiani') else '';i=t.find(ti[:12]);q=re.search(re.escape(code.replace('-','.')).replace(r'\.','[-/ .]'),h.upper()+' '+og.get('og:title','').upper());ref=ref or (q[0] if q else code);ti=re.sub(r'\s*'+re.escape(ref)+r'.*$','',ti).strip()
                k=wname(ti);z=re.search(r'Ø ?(\d\d(?:[.,]\d+)?) ?mm|(?:Diameter|Case size)[^0-9]{0,20}(\d\d(?:[.,]\d+)?) ?mm|(\d\d(?:\.\d)?) ?mm',t[max(0,i):][:4500]);mm=next((y for y in z.groups() if y),'') if z else '';w=(ti+' '+desc+' '+t[max(0,i):][:4500]).lower();c=next((y for y in WCASE if re.search(r'\b'+y[0]+r'\b',ti.lower())),None) or next((y for y in WCASE if re.search(y[0]+r'(?: ø| case|[^·.]{0,24}\bcase)|(?:case|material)[^·.]{0,24}'+y[0],w)),None)
                if mm and 24<=float(mm.replace(',','.'))<=50:sp['케이스']=((c[1]+' ') if c else '')+mm.replace(',','.')+'mm'
                elif c:sp['케이스']=c[1]
                if c:mt=[c[2]];cl=[c[3]]
                if re.search('self-?winding|automatic',w):sp['무브먼트']='자동'
                elif re.search('hand-?w(?:ou|i)nd|manual',w):sp['무브먼트']='수동'
                z=re.search(r'power reserve[^0-9]{0,24}(\d{2,3}) ?(hours|h\b)',w)
                if z:sp['파워 리저브']=z[1]+'시간'
                sp['레퍼런스']=ref;s=ksub(k,['시계'],'watch') or 'otherwatch';s=s if CATOF.get(s)=='watch' else 'otherwatch';n=ti+' '+ref;g=['W'] if re.search(r'(?i)\blady|cat.s eye|28mm|ladies',ti) else ['M'] if mm and float(mm.replace(',','.'))>=40 else ['U'];end=1 if 'no longer available' in t[:3500] or 'discontinued-models' in u else 0
                a=[(p,c_) for p,c_ in P if c_ in('CHF','USD')]
                if not a and b in('parmigiani','h-moser'):
                    z=re.search(r"CHF(?: ·)? ?(\d[\d,'’]{2,})",t);a=[(float(re.sub("[,'’]",'',z[1])),'CHF')] if z else []
                if a:
                    p,c_=a[0];pr=int(round(p*(CHF if c_=='CHF' else USD)/1000)*1000);fp=[int(p),c_];np=0;src='브랜드 공식 온라인 스토어의 '+('스위스 가격 (부가세 제외)' if b=='h-moser' else '스위스 가격' if c_=='CHF' else '미국 가격')
                k=k if re.search('[가-힣]',k) else ''
            if won and b not in('parmigiani','ulysse-nardin','h-moser','girard-perregaux'):
                pr=min(won);np=0
                if pr<10000:pr=0;np=1
            if not k or not re.search('[가-힣]',k) or len(k)<2:no('name');continue
            if not s:no('kind');NOK.append((b,k));continue
            c=CATOF.get(s) or CAT.get(s)
            if b in('boucheron','messika','buccellati','qeelin') and c not in('jewelry','watch','home'):no('kind '+s);continue
            if c in('jewelry','watch') and b not in('omega',) and np and b not in('qeelin','glashuette-original','buccellati','boucheron','ulysse-nardin','parmigiani','h-moser','girard-perregaux'):no('no price');continue
            if np and b in('qeelin','glashuette-original','buccellati','boucheron','messika','omega','giorgio-armani','jo-malone','frederic-malle'):
                nn[b]+=1
            key=re.sub('[^A-Z0-9]','',code)[:12]
            L=IM+[i for i in A if len(key)>=5 and key in re.sub('[^A-Z0-9]','',Q(i).split('?')[0].upper().rsplit('/',1)[-1]) and '/cache/' not in i]
            im=[];sn=set()
            for i in L:
                i=i.replace(' ','%20');fn=re.sub(r'(_\d+)?x?\d*\.(jpe?g|png|webp|avif)$','',re.sub(r'\?.*$','',i).rsplit('/',1)[-1].lower())
                if (fn in sn and b not in('boucheron',)) or re.search(r'(?i)\.svg|logo|favicon|icon|swatch|caliber|calibre|noimage|placeholder|w_\d\d,|-night-',i):continue
                sn.add(fn);im.append(i)
            if b in('omega','buccellati','ulysse-nardin','girard-perregaux','messika','boucheron','qeelin','parmigiani','h-moser'):pass
            r=dict(b=b,n=re.sub(r'\s+',' ',n)[:90],k=re.sub(r'(\d) ?mm\b',r'\1mm',k)[:60],c=c,s=s,g=g,p=pr,np=np,end=end if not pr else 0,cl=uq([z for z in cl if z])[:12],mt=uq(mt)[:5],spec={a:z for a,z in sp.items() if z and len(z)<=80},src=x['u'],code=code,st=STY[b](code) if b in STY else code,im=im[:7],col=col,sale=0)
            if c=='beauty':r['mt'],r['cl']=[],[]
            if fp:r['fp']=fp;r['ps']=src
            if end and pr:r['av']=1
            O.append(r)
    return O
