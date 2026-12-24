# the whole public product list of famous houses' own shops without a Korean market -> .work/lux/shopus/<host>.jsonl
import sys,re,json,threading,time,os,queue;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
LIM=float(sys.argv[1]);T0=time.time();os.makedirs('.work/lux/shopus',exist_ok=True)
H='''akris.com schiaparelli.com erdem.com khaite.com kiton.com www.bally.com www.oscardelarenta.com www.theattico.com simonerocha.com fashion.rabanne.com gabrielahearst.com www.proenzaschouler.com www.agnona.com www.serapian.com fashion.mugler.com us.moschino.com georgeshobeika.com emiliawickstead.com theshopyohjiyamamoto.com www.sacai.jp altuzarra.com eliesaab.com www.moorer.clothing malo.it lardini.com isaia.it www.yves-salomon.com www.naeemkhan.com www.moniquelhuillier.com www.lanificiocolombo.com www.johannaortiz.com www.jennypackham.com www.ermannoscervino.com www.davidkoma.com www.edwardsexton.co.uk huntsmansavilerow.com us.isseymiyake.com www.smythson.com www.globe-trotter.com metier.com www.asprey.com www.st-dupont.com www.aminamuaddi.com www.sergiorossi.com malonesouliers.com www.crockettandjones.com www.jmweston.com pierrehardy.com stefanobemer.com andreawazen.com www.garrard.com us.marcobicego.com www.anitako.com www.boodles.com www.mellerio.fr sophiebillebrahe.com www.shihara.com www.stephenwebster.com www.vhernier.com yokolondon.com melissakayejewelry.com www.theofennell.com www.suzannekalan.com www.solange.co.uk www.davidwebb.com www.verdura.com www.ireneneuwirth.com www.jessicamccormack.com www.gurhan.com jennifermeyer.com fernandojorge.co.uk www.marinab.com www.sidneygarber.com www.hoorsenbuhs.com www.pasqualebruni.com www.poiray.com www.marlinewyork.com bellross.com www.cutlerandgross.com www.lindafarrow.com www.oliverpeoples.com jacquesmariemage.com bartonperreira.com www.leisure-society.com www.diptyqueparis.com www.tomfordbeauty.com creedboutique.com www.laprairie.com us.lalique.com www.wedgwood.com www.waterford.com www.royalcopenhagen.com www.l-objet.com www.assouline.com augarten.com nymphenburg.com www.jlcoquet.com www.tanneurkrieger.com'''.split()
q=queue.Queue();[q.put(h) for h in H]
def w():
    while time.time()-T0<LIM:
        try:h=q.get_nowait()
        except queue.Empty:return
        f=f'.work/lux/shopus/{h}.jsonl'
        if os.path.exists(f) and os.path.getsize(f)>100:continue
        try:rb=fetch.get(f'https://{h}/robots.txt',12)[2]
        except Exception:rb=''
        if rb and not rob.allowed(rb,f'https://{h}/products.json','catalog-facts-check')[0]:print(h,'not allowed',flush=True);continue
        o=[];n=1;why=''
        while time.time()-T0<LIM and n<30:
            try:d=json.loads(fetch.get(f'https://{h}/products.json?limit=250&page={n}',30)[2])['products']
            except Exception as e:why=str(e)[:40];break
            if not d:break
            for x in d:
                V=x['variants'];o.append(dict(h=h,pre='',handle=x['handle'],t=x['title'],ty=x.get('product_type'),vendor=x.get('vendor'),tags=x['tags'][:40],body=x.get('body_html') or '',pub=x.get('published_at'),opt=[(z['name'],z['values'][:30]) for z in x.get('options') or []],v=[(z['title'],z['price'],z.get('compare_at_price'),z.get('sku'),z.get('available')) for z in V[:24]],im=[i['src'] for i in x['images'][:8]]))
            n+=1;time.sleep(1.1)
        cur=''
        try:time.sleep(1);cur=json.loads(fetch.get(f'https://{h}/cart.js',12)[2]).get('currency','')
        except Exception:pass
        if o:open(f,'w').write(''.join(json.dumps(dict(x,cur=cur),ensure_ascii=False)+'\n' for x in o))
        print(h,len(o),cur,why,flush=True)
T=[threading.Thread(target=w,daemon=True) for _ in range(20)];[t.start() for t in T];[t.join(max(1,LIM+20-(time.time()-T0))) for t in T];print('END',q.qsize(),flush=True)
