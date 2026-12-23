# houses that refuse automated reading: names, material and colour as their own site maps give them (no price, no picture)
import json,re,sys,html,collections,random,warnings;warnings.filterwarnings('ignore');sys.path.insert(0,'.work');random.seed(12)
from urllib.parse import unquote
from pick3 import LOOK,koSpec,colk,colours,title,subprocess,TAXM,MW,comp,nrm,EX,SUBS,KC,CAT,spec_of
import pick3
O=[];ex=collections.defaultdict(set)
for p in EX:ex[p['b']]|={nrm(p['n']),re.sub(r'\s','',p['k'])}
SM=lambda b:json.load(open(f'.work/sm/{b}.json'))
def x_(f):
    t=open('.work/sm/'+f).read();return re.findall(r'<url>(.*?)</url>',t,re.S)
def en_sub(t):
    b4=re.split(r'(?i) with | w/ ',t)[0]
    if b4!=t:
        q=en_sub(b4)
        if q:return q
    t=re.sub(r'(?i)\bt shirts?\b','T-shirt',t)
    for q,r in SUBS:
        if r.search(t):return {'cufff':'hoop','_perfume':'perfume','_watch':'dress'}.get(q,q)
def ko_sub(t):
    for q,r in KC:
        if r.search(t+' '):return {'_perfume':'perfume','_watch':'dress'}.get(q,q)
def add(b,ko,en,s,g,col,mat,src,cat='',img=None):
    c=CAT.get(s) if s else None
    if not c:return
    x={'desc':mat,'ldd':'','txt':'','u':src};sp,mt={},[]
    if mat:
        sp,mt=koSpec(x,c,s,ko+' '+mat) if re.search('[가-힣]',mat) else spec_of(dict(b=b,t=en+' in '+mat,body='',c=c,s=s,opt={},items=[{'title':en}],tags=[]))
    else:sp,mt=(koSpec(x,c,s,ko) if ko else ({},[]));
    if not sp.get('소재') and en:
        q,m=spec_of(dict(b=b,t=en,body='',c=c,s=s,opt={},items=[{'title':en}],tags=[]))
        if q.get('소재'):sp['소재']=q['소재'];mt=m
    if re.search(r'(?i)lace[- ]?up|레이스업',en+ko) and 'lace' in mt:mt=[m for m in mt if m!='lace'];sp['소재']=re.sub(r'레이스(, )?','',sp.get('소재','')).strip(', ')
    if not sp.get('소재'):sp.pop('소재',None)
    O.append(dict(b=b,t=en,ko=ko,en='',s=s,c=c,g=g,z=None,spec={k:v for k,v in sp.items() if k in('소재','용량')},mt=mt,cl=col[:4] if c not in('beauty',) else [],cn=[],p=None,cur=None,krp=None,out=False,src=src,img=[img] if img else [],shop=0,h='',cat=cat))

CLEAN=lambda t:re.sub(r'\s+',' ',t.replace('  ',' ')).strip(' -,')
# Louis Vuitton: the picture map of the Korean site gives the Korean name, for whom and the colour
R_=[]
for u in x_('x_kr.louisvuitton.com__louisvuitton_com_content_louisvuitton_sitemap_kor_KR_sitemap_image_xml.xml'):
    l=html.unescape(re.search(r'<loc>(.*?)</loc>',u)[1]);t=re.search(r'<image:title>(.*?)</image:title>',u,re.S)
    if not t or '/products/' not in l:continue
    m=re.match(r'(.*?)\s(Women|Men|Unisex)\s(.*?)\s*Louis Vuitton',html.unescape(t[1]).strip())
    im=re.search(r'<image:loc>\s*(.*?)\s*</image:loc>',u,re.S)
    if m:R_.append((m[1],m[2],m[3],l,html.unescape(im[1]).replace(' ','%20')+'?wid={w}&hei={w}' if im else ''))
prev=collections.defaultdict(set)
for n,_,_,_,_ in R_:
    w=n.split()
    for k in range(1,min(8,len(w))):prev[' '.join(w[-k:])].add(w[-k-1])
def label_(n):
    w=n.split();c=[(len(prev[' '.join(w[-k:])]),' '.join(w[-k:])) for k in range(1,min(8,len(w)))]
    m=max(c,default=(0,''));return m[1] if m[0]>=6 else ''
print('lv labels',collections.Counter(label_(x[0]) for x in R_).most_common(45))
for n,g,c,l,im_ in R_:
    lab=label_(n);nm=CLEAN(n[:-len(lab)] if lab else n);en=re.sub(r'\bS00\b','',title(re.sub('-',' ',re.sub(r'-nvprod\w+$','',l.split('/products/')[1].split('/')[0])))).strip();en=re.sub(r'\bLv\b','LV',en)
    if re.search(r'(?i)travel book|city guide|fashion eye|sticker|kids|baby|perfumed soap|refill|strap\b|bandouliere (strap|monogram)|filter|cover$|book|teddy',en+' '+nm):continue
    s=en_sub(en) or ko_sub(nm) or ko_sub(lab);ls=ko_sub(lab)
    if ls and ls!='crossbody2' and s!='crossbody2' and CAT.get(ls)!=CAT.get(s):s=ls
    if '핸드백' in lab and (CAT.get(s)!='bag' or s=='travel'):s='shoulder'
    if s in('crossbody2',None):s=ko_sub(lab) if ko_sub(lab) not in(None,'crossbody2') else ('shoulder' if '핸드백' in lab else None)
    if not s and '핸드백' in lab:s='tophandle' if re.search(r'(?i)speedy|alma|capucines|스피디|알마|카퓌신|onthego|neverfull',nm+en) else 'shoulder'
    ko=nm if re.search('[가-힣]',nm) else ''
    add('louis-vuitton',ko,en,s,['W'] if g=='Women' else ['M'] if g=='Men' else ['U'],colk(c),'',l,img=[im_] if im_ else None)
# Celine: the American map names the same item code in English
CE={}
for u in x_('x_www.celine.com_w_celine_com_en_us_sitemap_1_image_xml.xml'):
    l=html.unescape(re.search(r'<loc>(.*?)</loc>',u)[1]);m=re.search(r'/([^/]+?)-([0-9A-Z]{6,}\.[0-9A-Z]{4})(?:\.[^/]*)?\.html',l)
    if m:CE[m[2]]=title(re.sub('-+',' ',m[1]).strip())
CC2={'38NO':'black','01OP':'white','38SI':'black','04LU':'brown','02VG':'beige','01BC':'white','07MN':'navy'}
for u in SM('celine'):
    u0=unquote(u);m=re.search(r'/ko-kr/(.+)/([^/]+?)-([0-9A-Z]{6,}\.[0-9A-Z]{4})(?:\.[^/]*)?\.html',u0)
    if not m or m[3] not in CE or re.search('세일|키즈|리필|기프트|샘플',m[1]):continue
    q=m[2].split('---');nm=CLEAN(q[0].replace('-',' '));mat=CLEAN(q[1].replace('-and-',', ').replace('-',' ')) if len(q)>1 else '';nm=re.sub(r'^celine ','셀린느 ',nm)
    cr=m[1].split('/');lab=cr[-1].replace('-',' ');en=re.sub(r'\bCeline\b','Celine',CE[m[3]])
    s=ko_sub(nm) or en_sub(en) or ko_sub(lab)
    if cr[0]=='오뜨-퍼퓨머리':s='niche' if not re.search('캔들|솝|비누|크림',nm) else s
    if s in(None,'crossbody2'):s=ko_sub(lab) if ko_sub(lab) not in(None,'crossbody2') else ('shoulder' if cr[1:2]==['핸드백'] else None)
    if cr[0] not in('여성','남성') and s and CAT.get(s) not in('beauty','home'):continue
    if cr[1:2]==['핸드백'] and s and CAT.get(s)!='bag':s='shoulder'
    add('celine',nm,en,s,['W'] if cr[0]=='여성' else ['M'] if cr[0]=='남성' else ['U'],[],mat,u if len(u)<390 else u0,cr[1] if len(cr)>1 else '')
FE={};FK_=[]
for u in SM('fendi'):
    u0=unquote(u);m=re.match(r'https://www.fendi.com/(kr-ko|us-en|gb-en)/(.+)/([^/]+)-([0-9a-z]{13,17})$',u0)
    if not m or re.search('kids|키즈|아동|baby|유아|junior|신생',m[2]):continue
    if m[1]=='kr-ko':FK_.append((m[2],m[3],m[4],u))
    else:FE.setdefault(m[4],(m[2],m[3]))
COLW=r'(?:다크|라이트|딥|브라이트|파스텔|메탈릭|멜란지|도브|로즈|스카이|애쉬|차콜|누드|아이스|샌드|버터|오프)?-?(?:블랙|화이트|아이보리|크림|베이지|브라운|그레이|네이비|블루|레드|버건디|핑크|옐로우?|그린|오렌지|퍼플|라일락|골드|실버|멀티-?컬러|멀티컬러|카키|토바코|담배|초콜릿|샌드|머스타드|시나몬|라벤더|코랄|푸시아|체리|에크루|탄|카멜|콘플라워|덴버|후추|민트|그라파이트|미모사|아몬드)'
for a,b_,code,u in FK_:
    if code not in FE:continue
    en=FE[code][1];m=re.search(r'-('+COLW+r')(?=-|$|과-|와-|와$|과$)',b_);nm=b_[:m.start()] if m else b_;rest=b_[m.start()+1:] if m else ''
    nm=CLEAN(nm.replace('-',' '));mat=CLEAN(rest.replace('-',' '));e=re.split(r'-(?:dark|light|pale|deep|bright|dove|two-tone|multicolou?r|black|white|ivory|cream|beige|brown|grey|gray|navy|blue|red|burgundy|pink|yellow|green|orange|purple|gold|silver|rose|pastel|metallic|denim|tobacco|khaki|camel|sand|optical|ff|tortoiseshell|havana)(?=-|$)',en)[0]
    if len(nm)<2 or re.search(r'스트랩 유|숄더 스트랩|strap you',nm+en):continue
    et=title(re.sub('-',' ',e));s=ko_sub(nm+' '+mat) or en_sub(re.sub('-',' ',en))
    if '/가방' in a:
        s=s if s and CAT.get(s)=='bag' and s!='crossbody2' else 'shoulder' if s in(None,'crossbody2') or CAT.get(s)!='bag' else s
        if re.search('바게트',nm):s='baguette'
        if re.search('피카부|셀러리아',nm):s='tophandle'
    if s=='crossbody2':continue
    if '금속' in mat or re.search(r'(골드|실버)[ -]컬러',mat):mat=re.sub(r'(로즈 )?(골드|실버) 컬러 메탈','메탈',mat)
    add('fendi',nm,et,s,['W'] if a.startswith('여성') else ['M'] if a.startswith('남성') else ['U'],colk(m[1].replace('-',' ')) if m else [],mat,u)
for u in SM('gucci'):
    m=re.match(r'https://www.gucci.com/kr/ko/pr/(.+)/([^/]+)-p-(\w+)$',unquote(u))
    if not m or re.search('kids|children|baby|boys|girls|personal|gift|pet-coll',m[1]):continue
    en=title(re.sub('-',' ',re.sub(r'^(womens|mens|womens-gucci|mens-gucci)-(?=\w+-\w)','',m[2])));cr=m[1].split('/');s=en_sub(en) or en_sub(re.sub('-',' ',cr[-1]))
    if s=='crossbody2' or (cr[1:2]==['handbags'] or 'bags-for-men' in m[1]) and CAT.get(s)!='bag':s='shoulder' if 'shoulder' in m[1] else 'tote' if 'tote' in m[1] else 'crossbody' if 'cross' in m[1] or 'messenger' in m[1] else 'tophandle' if 'top-handle' in m[1] else None
    add('gucci','',en,s,['W'] if cr[0]=='women' else ['M'] if cr[0]=='men' else ['U'],colours(en),'',u)
for u in SM('loro-piana'):
    m=re.match(r'https://us.loropiana.com/en/(woman|man|shoes/woman|shoes/man)/([^/]+/)?([^/]+?)-(F\w{6,}(?:_\w+)?)\.html',u)
    if not m:continue
    en=title(re.sub('-',' ',m[3]));g='W' if 'woman' in m[1] else 'M';s=en_sub(en) or en_sub((m[2] or '').replace('-',' ').strip('/'))
    if s=='crossbody2':s='shoulder' if g=='W' else None
    add('loro-piana','',en,s,[g],[],'',u)
for u in SM('rimowa'):
    m=re.match(r'https://www.rimowa.com/us/en/(luggage|bags|accessories)/(.+)/([^/]+)/(\d{8})\.html',u)
    if not m or re.search('sticker|handle|wheel|hanger|kids|packing-cube-set',u) or m[1]=='luggage' and not re.search('collection|/(original|essential|classic|hybrid|original-)',u):continue
    cr=m[2].split('/');en=title(re.sub('-',' ',m[3]));line=cr[1] if m[1]=='luggage' and len(cr)>1 and cr[0]=='collection' else ''
    if m[1]=='luggage' and not line:line=''
    s='travel' if m[1]=='luggage' else en_sub(en)
    if s=='crossbody2':s='crossbody'
    c_=colours(cr[1]) if m[1]=='luggage' and cr[0]=='colour' and len(cr)>1 else []
    add('rimowa','',(title(line.replace('-',' '))+' '+en).strip(),s,['U'],c_,'',u)
for u in SM('bulgari'):
    m=re.match(r'https://www.bulgari.com/en-us/(jewelry|watches|bags-and-accessories|fragrances)/(?:.+/)?([^/]+)-(\d{6})$',u)
    if not m:continue
    en=title(re.sub('-',' ',m[2]));s=en_sub(en) if m[1]!='watches' else 'dress'
    if s=='crossbody2':s='shoulder'
    add('bulgari','',en,s,['U'] if m[1] in('watches','fragrances') else ['W'],colours(en),'',u)
json.dump([(n,l,im) for n,g,c,l,im in R_ if im],open('.work/lvimg.json','w'),ensure_ascii=False)
CAP={'louis-vuitton':170,'gucci':90,'celine':90,'fendi':90,'loro-piana':60,'bulgari':60,'rimowa':30};F=[]
for b,n in CAP.items():
    L=[e for e in O if e['b']==b];seen=set();G=collections.defaultdict(list);random.shuffle(L)
    L.sort(key=lambda e:-(bool(e['spec'].get('소재'))+bool(e['cl'])+(1 if e['ko'] else 0)))
    fam={p['c'] for p in EX if p['b']==b}
    for e in L:
        k=nrm(e['t'])
        if e['c'] not in fam and e['c'] not in('acc','jewelry') or k in seen or k in ex[b] or re.sub(r'\s','',e['ko'] or '-') in ex[b] or re.sub(r'\s','',e['ko'] or k)+e['s'] in seen or len(e['t'])<4:continue
        if not (e['spec'].get('소재') or e['cl'] or e['mt']) and b!='louis-vuitton':continue
        seen|={k,re.sub(r'\s','',e['ko'] or k)+e['s']};G[e['s']].append(e)
    out=[]
    while len(out)<n and any(G.values()):
        for s in sorted(G,key=lambda s:-len(G[s])):
            for _ in range(max(1,round(len(G[s])/60))):
                if G[s] and len(out)<n:out.append(G[s].pop(0))
    F+=out;print(b,len(L),'->',len(out),collections.Counter(e['c'] for e in out))
json.dump(F,open('.work/slugs.json','w'),ensure_ascii=False)
for e in random.sample(F,50):print(e['b'],'|',e['ko'],'|',e['t'],'|',e['s'],e['g'],'|',e['spec'],e['mt'],e['cl'])
