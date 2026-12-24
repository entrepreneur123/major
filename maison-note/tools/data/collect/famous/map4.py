# address lists of further houses from the site maps their robots.txt names -> .work/lux/map/<house>.txt
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import sys,re,threading,time,gzip,urllib.request,html;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
H={'omega':['https://www.omegawatches.co.kr/sitemap/sitemap-kr-summer-blue.xml'],'mulberry':['https://www.mulberry.com/kr/sitemap_index.xml'],'missoni':['https://www.missoni.com/en-kr/sitemap_index.xml'],'messika':['https://www.messika.com/kr_kr/sitemap.xml'],'buccellati':['https://www.buccellati.com/media/sitemap/sitemap_kr_kr.xml'],'jo-malone':['https://www.jomalone.co.kr/sitemap.xml'],
'ferragamo':['https://www.ferragamo.com/sfsm/sitemap_33751.xml.gz'],'lanvin':['https://www.lanvin.com/en-us/sitemap-product_0.xml'],'glashuette-original':['https://www.glashuette-original.com/sitemap.xml'],'cle-de-peau':['https://www.cledepeaubeaute.com/sitemap_index.xml'],'jimmy-choo':['https://us.jimmychoo.com/sitemap_index.xml'],'kilian':['https://www.bykilian.com/sitemap.xml'],'courreges':['https://www.courreges.com/sitemap_index.xml'],
'parmigiani':['https://www.parmigiani.com/sitemap_index.xml'],'franck-muller':['https://www.franckmuller.com/sitemap.xml'],'jacob-co':['https://jacobandco.com/sitemap-products.xml'],'h-moser':['https://h-moser.com/sitemap.xml'],'dinh-van':['https://www.dinhvan.com/pub/sitemap/sitemap_en.xml'],'john-lobb':['https://www.johnlobb.com/sitemap_index.xml'],'zimmermann':['https://www.zimmermann.com/media/sitemap/sitemap_us.xml'],'carolina-herrera':['https://www.carolinaherrera.com/sitemap.xml'],
'off-white':['https://www.off---white.com/en-us/sitemap-product_0.xml'],'christofle':['https://www.christofle.com/sitemap/sitemap-product-en-us.xml'],'saint-louis':['https://www.saint-louis.com/sitemap_us.xml'],'david-yurman':['https://www.davidyurman.com/sitemap_index.xml'],'qeelin':['https://www.qeelin.com/sitemap.xml'],'giorgio-armani':['https://www.armani.com/sitemap.xml'],'ulysse-nardin':['https://www.ulysse-nardin.com/sitemap-images.xml'],'mikimoto':['https://www.mikimoto.com/media/jp/sitemap.xml']}
def raw(u):
    q=urllib.request.Request(u,headers={'User-Agent':fetch.UA,'Accept':'*/*','Accept-Encoding':'gzip'})
    with urllib.request.urlopen(q,timeout=30) as r:b=r.read()
    while b[:2]==b'\x1f\x8b':b=gzip.decompress(b)
    return b.decode('utf8','replace')
def w(b):
    W=list(H[b]);seen=set(W);L=[];n=0
    while W and n<40:
        u=W.pop(0);n+=1
        try:t=raw(u)
        except Exception as e:print(b,'X',u[-60:],str(e)[:50],flush=True);time.sleep(1);continue
        X=[html.unescape(x.strip()) for x in re.findall(r'<loc>\s*(?:<!\[CDATA\[)?(.*?)(?:\]\]>)?\s*</loc>',t)]
        if '<sitemapindex' in t:
            for x in X:
                if x not in seen and not re.search(r'(?i)store|content|blog|image|categor|folder',x.split('/')[-1]):seen.add(x);W.append(x)
        else:L+=X
        time.sleep(1.2)
    L=list(dict.fromkeys(L));open(f'.work/lux/map/{b}.txt','w').write('\n'.join(L)+'\n');print(b,len(L),'maps',n,'|',L[len(L)//2][:150] if L else '',flush=True)
A=[x for x in sys.argv[1:] if x in H] or list(H)
T=[threading.Thread(target=w,args=(b,),daemon=True) for b in A];[t.start() for t in T];t0=time.time();[t.join(max(.1,75-(time.time()-t0))) for t in T];print('END')
