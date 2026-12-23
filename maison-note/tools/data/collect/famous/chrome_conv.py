# Chrome Hearts: the brand's own web shop (chrome.json) and what magazines and an authorised optician say (icons/g7.txt) -> lxch.products.jsonl
import json,re,collections
from urllib.parse import urlparse
D='.work/lux/';OUT='tools/data/catalog/';O=[];CAND={}
A=json.load(open(D+'chrome.json'));USD=1333.33
S={ # official shop: name -> Korean name, kind, wearer, material, colours, materials, size and other facts read on the page itself
'+22+ Eau de Parfum':('+22+ 오 드 퍼퓸','beauty','perfume','U',{'용량':'50ml','향':'재스민, 베르가못','디테일':'크리스털 병, 로듐 도금 925 실버 뚜껑','생산':'프랑스'},[],[]),
'+22+ Roll-On Perfume':('+22+ 롤온 퍼퓸','beauty','perfume','U',{'용량':'6ml','향':'재스민, 베르가못','디테일':'크리스털 병, 로듐 도금 925 실버 뚜껑','생산':'프랑스'},[],[]),
'+22+ Scented Candle 100g':('+22+ 센티드 캔들 100g','beauty','candle','U',{'용량':'100g','향':'재스민, 베르가못','디테일':'크리스털 홀더','생산':'프랑스'},[],[]),
'+22+ Scented Candle 220g':('+22+ 센티드 캔들 220g','beauty','candle','U',{'용량':'220g','향':'재스민, 베르가못','디테일':'뚜껑이 있는 크리스털 홀더','생산':'프랑스'},[],[]),
'+22+ Scented Candle Refill 200g':('+22+ 캔들 리필 200g','beauty','candle','U',{'용량':'200g','향':'재스민, 베르가못','디테일':'홀더는 따로 사야 해요','생산':'프랑스'},[],[]),
'+22+ Soap on a Rope':('+22+ 로프 비누','beauty','bath','U',{'용량':'200g','향':'재스민, 베르가못'},[],[]),
'+33+ Eau de Parfum':('+33+ 오 드 퍼퓸','beauty','perfume','U',{'용량':'50ml','향':'스파이시 시트러스','디테일':'크리스털 병, 로듐 도금 925 실버 뚜껑','생산':'프랑스'},[],[]),
'+33+ Roll-On Perfume':('+33+ 롤온 퍼퓸','beauty','perfume','U',{'용량':'6ml','향':'스파이시 시트러스','디테일':'크리스털 병, 로듐 도금 925 실버 뚜껑','생산':'프랑스'},[],[]),
'+33+ Scented Candle 100g':('+33+ 센티드 캔들 100g','beauty','candle','U',{'용량':'100g','향':'스파이시 시트러스','디테일':'크리스털 홀더','생산':'프랑스'},[],[]),
'+33+ Scented Candle 220g':('+33+ 센티드 캔들 220g','beauty','candle','U',{'용량':'220g','향':'스파이시 시트러스','디테일':'뚜껑이 있는 크리스털 홀더','생산':'프랑스'},[],[]),
'+33+ Scented Candle Refill 200g':('+33+ 캔들 리필 200g','beauty','candle','U',{'용량':'200g','향':'스파이시 시트러스','디테일':'홀더는 따로 사야 해요','생산':'프랑스'},[],[]),
'+33+ Soap on a Rope':('+33+ 로프 비누','beauty','bath','U',{'용량':'200g','향':'스파이시 시트러스'},[],[]),
}
B={'ASHTRAY':('애시트레이, 피라미드 플러스','tray','피라미드 플러스'),'CHAMPAGNE FLUTE':('샴페인 플루트 2개, 크로스테일','glassware','크로스테일'),'COFFEE SET':('커피 세트, CH 크로스','teaware','CH 크로스'),'DECANTER':('디캔터, 피라미드 플러스','glassware','피라미드 플러스'),'MARTINI':('마티니 글라스 2개, 크로스테일','glassware','크로스테일'),'SHOT GLASS':('샷 글라스 2개, 피라미드 플러스','glassware','피라미드 플러스'),'TRIPLE OLD FASHION':('트리플 올드 패션드 글라스 2개, 피라미드 플러스','glassware','피라미드 플러스'),'TUMBLER':('텀블러 2개, 피라미드 플러스','glassware','피라미드 플러스'),'WATER':('워터 글라스 2개, 크로스테일','glassware','크로스테일'),'WINE':('와인 글라스 2개, 크로스테일','glassware','크로스테일')}
C={'BOXER BRIEF - CLASSIC RIB':('클래식 립 복서 브리프','lounge','U','코튼 100%',['black']),'BOXER BRIEF - LONG':('복서 브리프, 롱','lounge','U','코튼 95%, 폴리우레탄 5%',['black']),'BOXER BRIEF - SHORTS':('복서 브리프, 쇼트','lounge','U','코튼 95%, 폴리우레탄 5%',['black']),'FOTI BOXER BRIEF - LONG':('FOTI 복서 브리프, 롱','lounge','U','코튼 95%, 폴리우레탄 5%',['black']),'LEGGINGS':('호스슈 레깅스','lounge','W','코튼 95%, 폴리우레탄 5%',['black']),'LONG JOHNS':('롱 존스 내의 바지','lounge','U','코튼 95%, 폴리우레탄 5%',['black']),'CH LOGO SOCKS':('CH 로고 삭스 3켤레','socks','U','자카드 니트',[]),'EXECUTIVE SOCKS':('이그제큐티브 삭스 2켤레','socks','U','코튼 66%, 폴리에스테르 27%, 폴리우레탄 4%, 나일론 3%',['grey','yellow']),'FOTI SOCKS':('FOTI 삭스 3켤레','socks','U','폴리에스테르, 코튼, 나일론, 폴리우레탄',['black','white','red']),'SPORT':('스포츠 삭스 3켤레','socks','U','코튼 75%, 폴리에스테르 20%, 폴리우레탄 4%, 나일론 1%',[]),'STENCIL SOCKS':('스텐실 삭스 3켤레','socks','U','코튼 75%, 폴리에스테르 20%, 폴리우레탄 4%, 나일론 1%',['black','white','red']),'WOMENS SPORT':('여성 스포츠 앵클 삭스 3켤레','socks','W','코튼 75%, 폴리에스테르 20%, 폴리우레탄 4%, 나일론 1%',['black','yellow','green']),'CH PLUS TIGHTS':('CH 플러스 타이츠','socks','W','나일론 93%, 엘라스테인 7%',[])}
slug=lambda s:re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',s.lower())).strip('-')
def add(it,im=None):
    it={'id':slug('chrome-hearts-'+it['n'])[:60].strip('-'),'b':'chrome-hearts',**it}
    if it['id'] in {x['id'] for x in O}:it['id']=it['id'][:56]+'-2'
    for q in('cl','mt','spec'):
        if not it.get(q):it.pop(q,None)
    O.append(it)
    if im:CAND[it['id']]={'im':[[u+'?sw=1000',''] for u in im],'new':1}
for x in A:
    n=x['name'];pr=float(re.sub(r'[^\d.]','',x['price']));pr=int(pr) if pr==int(pr) else pr
    base=dict(fx=1,p=int(round(pr*USD/1000)*1000),pAt='2026.12.23 확인',pSrc='브랜드 공식 온라인 스토어의 미국 가격',fp=[pr,'USD'],src=x['u'])
    if x['av']=='OutOfStock':base['av']={'s':'out','at':'2026.12'}
    if n in S:k,c,s,g,sp,cl,mt=S[n];nn=n
    elif n in B:
        k,s,d=B[n];c,g,cl,mt='home','U',['clear'],['crystal'];sp={'소재':'크리스털','디자인':d,'만든 곳':'바카라, 프랑스'};nn='Baccarat for Chrome Hearts '+n.title();k='바카라 '+k
        if 'SET OF TWO' in x['d']:sp['구성']='2개 한 세트'
        if n=='ASHTRAY':cl=[]
    elif n in C:
        k,s,g,m,cl=C[n];c='clothing' if s=='lounge' else 'acc';sp={'소재':m,'생산':'이탈리아' if 'ITALY' in x['d'] else '일본'};nn=n.title().replace('Ch ','CH ').replace('Foti','FOTI')
        mt=[z for z,w in(('cotton','코튼'),('nylon','나일론'),('synthetic','폴리')) if w in m] or []
    else:continue
    im=[u for u in x['im']]
    add(dict(n=nn,k=k,c=c,s=s,g=[g],**base,cl=cl,mt=mt,spec=sp),im)
print(len(O),'from the shop')
KO={'플레어 니':'플뢰르 니'}
OLD=re.compile('openers.jp')
for l in open('.work/icons/g7.txt'):
    p=[z.strip() for z in l.rstrip('\n').split(' | ')]
    if len(p)!=13:continue
    if 'Fucking' in p[4]:continue
    b,cs,g,k,n,so,sz,cl,mt,pr,cur,u,yr=p;c,s=cs.split('/');v=lambda z:'' if z=='-' else z
    if n in('Mapplethorpe Cross Small, Silver 22K Gold Glory Rays',):pass
    for a,b2 in KO.items():k=k.replace(a,b2)
    sp={}
    if v(so):sp['소재']=so
    if v(sz) and re.search(r'\d',sz):sp['크기']=sz
    it=dict(n=n,k=k,c=c,s=s,g=[g],fx=1,p=0,np=1,cl=[z for z in v(cl).split(',') if z],mt=[z for z in v(mt).split(',') if z],spec=sp,src=u.replace('http://','https://'))
    m=re.match(r'(20\d\d)(?:-(\d\d))?',yr);when=f'{m[1]}년'+(f' {int(m[2])}월' if m[2] else '') if m else ''
    if v(pr):
        a=int(pr);t={'JPY':f'{a:,}엔','USD':f'{a:,}달러','KRW':f'{a:,}원'}[cur]
        if 'fashioneyewear' in u:it.pop('np');it.update(p=int(round(a*USD/1000)*1000),pAt='2026.12 검색',pSrc='공식 취급 안경점(Fashion Eyewear)의 미국 가격',fp=[a,'USD'])
        # an article gives the price of its day: it is a fact about the past, not what the piece costs now
        else:sp['기사에 실린 가격']=t+(' (일본, 옛 기사)' if OLD.search(u) else f' ({when})' if when else '')
    if m:it['y']=int(m[1])
    if OLD.search(u):it.pop('y',None) # the summaries date these articles differently
    if not sp and it.get('np'):continue
    add(it)
open(OUT+'lxch.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in O)+'\n');json.dump(CAND,open(D+'cand_chrome.json','w'),ensure_ascii=False)
print(len(O),len(CAND));[print(x['k'],'|',x['n'],'|',x.get('spec'),x.get('fp'),x.get('y')) for x in O[33:]]
