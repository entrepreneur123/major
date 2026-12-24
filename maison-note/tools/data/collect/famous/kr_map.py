# product addresses of the houses' Korean sites from their own sitemaps -> .work/lux/map/<brand>.txt
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import re,sys,json,gzip,time,threading,urllib.request;sys.path.insert(0,'.work')
import fetch,rob;fetch.UA='catalog-facts-check/1.0'
H={'tiffany':('www.tiffany.kr',''),'prada':('www.prada.com',r'/kr/ko'),'miu-miu':('www.miumiu.com',r'/kr/ko'),'burberry':('kr.burberry.com',''),'valentino':('www.valentino.com',r'ko-kr|kr/ko|kr-ko|/kr'),'givenchy':('www.givenchy.com',r'ko-kr|/kr|apac'),'moncler':('www.moncler.com',r'ko-kr|en-kr'),'max-mara':('kr.maxmara.com',''),'maison-margiela':('www.maisonmargiela.com','ko-kr'),'chloe':('www.chloe.com','ko-kr|/kr'),'alexander-mcqueen':('www.alexandermcqueen.com','ko-kr'),'ferragamo':('www.ferragamo.com','kr'),'omega':('www.omegawatches.co.kr','kr|ko'),'iwc':('www.iwc.com','kr-ko|/kr|ko'),'panerai':('www.panerai.com','kr/ko'),'jaeger-lecoultre':('www.jaeger-lecoultre.com','kr-ko|kr'),'audemars-piguet':('www.audemarspiguet.com','kr/ko'),'vacheron-constantin':('www.vacheron-constantin.com','kr'),'piaget':('www.piaget.com','kr-ko|kr'),'chopard':('www.chopard.com','ko-kr|ko-intl|kr'),'boucheron':('www.boucheron.com','ko|kr'),'chaumet':('www.chaumet.com','kr_ko|kr'),'harry-winston':('www.harrywinston.com','/ko|kr'),'de-beers':('www.debeers.com','ko-kr|kr'),'zegna':('www.zegna.com','kr-ko'),'tom-ford':('www.tomfordfashion.co.kr',''),'versace':('www.versace.com','kr'),'dolce-gabbana':('www.dolcegabbana.com','ko-kr'),'montblanc':('www.montblanc.com','kr/ko'),'jil-sander':('www.jilsander.com','ko-kr'),'marni':('www.marni.com','ko-kr'),'etro':('www.etro.com','kr-ko'),'delvaux':('kr.delvaux.com',''),'balenciaga':('www.balenciaga.com','ko-kr'),'bottega-veneta':('www.bottegaveneta.com','ko-kr'),'golden-goose':('www.goldengoose.com','ko-kr'),'thom-browne':('www.thombrowne.com','kr'),'berluti':('www.berluti.com','kr'),'loro-piana':('kr.loropiana.com',''),'fred':('www.fred.com','kr')}
H.update({'cartier':('www.cartier.com','ko-kr|kr'),'van-cleef':('www.vancleefarpels.com','kr/ko|kr'),'rolex':('www.rolex.com','ko-kr|/ko|kr'),'tudor':('www.tudorwatch.com','ko|kr'),'hublot':('www.hublot.com','ko-kr|/ko|kr'),'loewe':('www.loewe.com','kor/|/kr|apc|usa'),'brioni':('www.brioni.com','kr')});H.pop('loro-piana');H.pop('berluti') # these refuse
def raw(u,t=40):
    r=urllib.request.Request(u,headers={'User-Agent':fetch.UA,'Accept':'text/html,application/xhtml+xml,application/xml','Accept-Language':'ko-KR,ko;q=0.9,en;q=0.8','Accept-Encoding':'gzip'})
    with urllib.request.urlopen(r,timeout=t) as f:
        b=f.read(60_000_000)
        if b[:2]==b'\x1f\x8b':b=gzip.decompress(b)
        if b[:2]==b'\x1f\x8b':b=gzip.decompress(b)
    return b.decode('utf-8','replace')
R={}
def one(b):
    h,loc=H[b];U=[];log=[]
    try:rb=raw(f'https://{h}/robots.txt',15)
    except Exception as e:rb='';log.append('robots '+str(e)[:30])
    sm=re.findall(r'(?i)sitemap:\s*(\S+)',rb) or [f'https://{h}/sitemap.xml',f'https://{h}/sitemap_index.xml']
    if loc:sm=[x for x in sm if re.search(loc,x)] or sm[:3]
    Q=list(sm[:12]);seen=set(Q);n=0;t0=time.time()
    while Q and n<45 and time.time()-t0<60:
        u=Q.pop(0);n+=1
        try:t=raw(u)
        except Exception as e:log.append(u[-40:]+' '+str(e)[:30]);continue
        L=re.findall(r'<loc>\s*(?:<!\[CDATA\[)?\s*([^<\]\s]+)',t)
        if '<sitemapindex' in t:
            C=[x for x in L if not loc or re.search(loc,x)] or ([] if loc else L)
            if loc and not C and len(L)<=60:C=L
            for x in C:
                if x not in seen:seen.add(x);Q.append(x)
        else:U+=[x.replace('&amp;','&') for x in L if not loc or re.search(loc,x)]
        time.sleep(.5)
    U=list(dict.fromkeys(U));open(f'.work/lux/map/{b}.txt','w').write('\n'.join(U)+'\n');R[b]=(len(U),n,log[:3])
T=[threading.Thread(target=one,args=(b,),daemon=True) for b in (sys.argv[1:] or H)];[t.start() for t in T]
t1=time.time()
for t in T:t.join(max(1,70-(time.time()-t1)))
for b in (sys.argv[1:] or H):print(b,R.get(b,'unfinished'))
