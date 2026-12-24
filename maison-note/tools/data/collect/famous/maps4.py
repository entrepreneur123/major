import sys,re,threading,time;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
H='www.omegawatches.com www.omegawatches.co.kr www.ferragamo.com www.lanvin.com www.glashuette-original.com www.mulberry.com www.manoloblahnik.com www.jomalone.co.kr www.cledepeaubeaute.com www.missoni.com www.messika.com us.jimmychoo.com row.jimmychoo.com www.bykilian.com www.courreges.com www.boucheron.com www.mikimoto.com www.buccellati.com www.ulysse-nardin.com www.girard-perregaux.com www.armani.com www.parmigiani.com www.franckmuller.com www.jacobandco.com h-moser.com www.dinhvan.com www.johnlobb.com www.zimmermann.com www.carolinaherrera.com www.off---white.com www.christofle.com www.saint-louis.com www.davidyurman.com www.harrywinston.com www.fredericmalle.co.kr www.qeelin.com www.grand-seiko.com'.split()
R={}
def w(h):
    try:
        rb=fetch.get(f'https://{h}/robots.txt',15)[2];sm=re.findall(r'(?im)^\s*sitemap:\s*(\S+)',rb);cd=re.findall(r'(?i)crawl-delay:\s*(\S+)',rb)
        k=[s for s in sm if re.search(r'(?i)[-_/](kr|ko|kor)[-_/.]|_kr|kr_|korea',s)] ;e=[s for s in sm if re.search(r'(?i)en[-_](us|int|gb|intl|kr)|/us/|/en/|_us|_en',s)]
        R[h]=(len(sm),'KR',k[:4],'EN',e[:5],'ALL',sm[:3],'delay',cd)
    except Exception as x:R[h]=('X',str(x)[:50])
T=[threading.Thread(target=w,args=(h,),daemon=True) for h in H];[t.start() for t in T];t0=time.time();[t.join(max(.1,40-(time.time()-t0))) for t in T]
for h in H:print(h,R.get(h,'slow'))
