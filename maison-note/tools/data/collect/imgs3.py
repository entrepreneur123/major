# opens every candidate picture once in a small size; keeps its shape, its ground and whether a person is on it (.work/i3/<k>.json)
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,re,os,threading,time,io,urllib.request,collections,sys,queue,multiprocessing as mp_
from urllib.parse import urlparse,quote
UA={'User-Agent':'catalog-facts-check/1.0','Accept':'image/webp,image/*;q=0.8','Referer':'https://preview.example/'}
LIM=float(sys.argv[1]);NP=4
def slim(u): # as tools/photos/slim.cjs, for the heavy ones
    u=re.sub(r'^(https://www\.vancleefarpels\.com/content/dam/rcq/[^?]+\.(png|jpe?g))$',r'\1.transform.vca-w{w}-1x.\2',u);u=re.sub(r'^(https://[a-z-]+\.dam\.kering\.com/asset/[^/]+/)(eCom|Original-Ecom|Large)/',r'\1Medium/',u);u=re.sub(r'\?sw=\d+&sh=\d+&sm=fit',r'?sw=350&sh=350&sm=fit',u);u=re.sub(r'imwidth=\d+','imwidth=300',u)
    return re.sub(r'/c_limit,w_\d+/','/c_limit,w_300/',u) if 'media.rolex' in u or 'media.tudor' in u else u
SL={} # address -> the size a phone gets (tools/photos/slim.cjs)
def small(us):
    import subprocess
    r=subprocess.run(['node','-e',"const {slim}=require('./tools/photos/slim.cjs');const u=JSON.parse(require('fs').readFileSync(0,'utf8'));process.stdout.write(JSON.stringify(u.map((x)=>{try{return slim(x)}catch(e){return x}})))"],input=json.dumps(us),capture_output=True,text=True);SL.update(zip(us,json.loads(r.stdout)))
def proc(k,by):
    import numpy as np,mediapipe as mp
    from PIL import Image
    from mediapipe.tasks import python as P
    from mediapipe.tasks.python import vision as V
    M='.work/models/';T0=time.time()
    det=V.ObjectDetector.create_from_options(V.ObjectDetectorOptions(base_options=P.BaseOptions(model_asset_path=M+'efficientdet_lite0.tflite'),score_threshold=.25,category_allowlist=['person'],max_results=4))
    pose=V.PoseLandmarker.create_from_options(V.PoseLandmarkerOptions(base_options=P.BaseOptions(model_asset_path=M+'pose_landmarker_lite.task'),min_pose_detection_confidence=.4))
    R={};q=queue.Queue(60);live=[0];L=threading.Lock()
    def look(b):
        im=Image.open(io.BytesIO(b));im.load();W,H=im.size
        a=im.convert('RGBA');bg=Image.new('RGBA',a.size,(255,255,255,255));bg.alpha_composite(a);im=bg.convert('RGB')
        s=np.asarray(im.resize((60,60))).astype(int);edge=np.concatenate([s[:3].reshape(-1,3),s[-3:].reshape(-1,3),s[:,:3].reshape(-1,3),s[:,-3:].reshape(-1,3)])
        m=np.median(edge,0);d=np.abs(edge-m).max(1)
        e=np.concatenate([s[0],s[-1],s[:,0],s[:,-1]]);h='%02x%02x%02x'%tuple(int(x) for x in np.median(e,0));g=np.asarray(im.convert('L').resize((16,16))).astype(int);sg=''.join('1' if x else '0' for x in (g>g.mean()).ravel())
        r=dict(w=W,h=H,uni=round(float((d<14).mean()),2),lum=round(float(m.mean())),sat=round(float(m.max()-m.min())),ink=round(float((np.abs(s-m).max(2)>20).mean()),3),e=h,sg='%x'%int(sg,2))
        A=mp.Image(image_format=mp.ImageFormat.SRGB,data=np.asarray(im).copy());D=det.detect(A).detections
        if D:
            x=max(D,key=lambda z:z.categories[0].score);bb=x.bounding_box;r['per']=round(x.categories[0].score,2);r['box']=[round(bb.origin_x/W,2),round(bb.origin_y/H,2),round(bb.width/W,2),round(bb.height/H,2)];r['np']=sum(1 for z in D if z.categories[0].score>.5)
            if r['per']<.8:
                z=pose.detect(A).pose_landmarks;r['po']=sum(1 for y in z[0] if y.visibility>.6 and 0<=y.x<=1 and 0<=y.y<=1) if z else 0
        return r
    def get(h,l):
        bad=0
        for u in l:
            if time.time()-T0>LIM:break
            try:
                v=quote(slim(SL.get(u,u)).replace('cq5dam.web.hebebed.{w}.{w}','cq5dam.web.hebebed.600.600').replace('cq5dam.web.white.{w}.{w}','cq5dam.web.white.600.600').replace('cq5dam.web.{w}.{w}','cq5dam.web.600.600').replace('vca-w{w}','vca-w350').replace('{w}','300'),safe=":/?&=%,;+@!$'()*~#")
                with urllib.request.urlopen(urllib.request.Request(v,headers=UA),timeout=20) as f:b=f.read(6_000_000);ty=f.headers.get('Content-Type','')
                q.put((u,b,ty));bad=0
            except Exception as e:
                bad+=1
                with L:R[u]={'err':str(e)[:60]}
                if bad>4:print('stop',h,str(e)[:60],flush=True);break
            time.sleep(.05 if 'shopify' in h else .12)
        with L:live[0]-=1
    th=[]
    for h,l in by.items():
        n=10 if h=='cdn.shopify.com' else 4 if re.search('vancleef|cartier|prada|miumiu|givenchy|kering|chloe|alaia|tiffany|versace|acnestudios|maxmara|moncler|dolcegabbana|valentino|burberry|chopard|goldengoose|audemars|messika|montblanc|armani|omegawatches|buccellati|boucheron|atgwasl|levelshoes|missonistore|aquazzura|stellamccartney|amplience|canalius|zegna|gianvitorossi|renecaovilla|mikimoto|church-foot|miumiu|courreges|lanvin|jimmychoo|graff',h) else 1 # small sizes, as a browser would ask for a page of them
        th+=[threading.Thread(target=get,args=(h,l[a::n]),daemon=True) for a in range(n)]
    live[0]=len(th);[t.start() for t in th];last=time.time()
    while live[0]>0 or not q.empty():
        try:u,b,ty=q.get(timeout=1)
        except queue.Empty:continue
        try:r=look(b);r['kb']=len(b)//1024;r['ty']=ty[:20]
        except Exception as e:r={'err':'look '+str(e)[:50]}
        with L:R[u]=r
        if time.time()-last>20:
            last=time.time()
            with L:json.dump(R,open(f'.work/i3/{k}.{os.getpid()}.json.t','w'));os.replace(f'.work/i3/{k}.{os.getpid()}.json.t',f'.work/i3/{k}.{os.getpid()}.json')
    with L:json.dump(R,open(f'.work/i3/{k}.{os.getpid()}.json','w'))
    print('part',k,len(R),sum('err' in v for v in R.values()),flush=True)
def load():
    R={}
    import glob
    for f in sorted(glob.glob('.work/i3/*.json'),key=os.path.getmtime):
        for u,v in json.load(open(f)).items():
            if 'err' not in v or u not in R:R[u]=v
    return R
if __name__=='__main__':
    os.makedirs('.work/i3',exist_ok=True);C={}
    for f in sys.argv[2:] or ['.work/cand_fx2.json']:
        for i,x in json.load(open(f)).items():C.setdefault(i,{'im':[]})['im']+=x['im']
    R=load();by=collections.defaultdict(list)
    for i,x in C.items():
        for n,(u,l) in enumerate(x['im']):
            if u not in R or R[u].get('err','').startswith(('HTTP Error 429','<urlopen','look','The read','Remote end')):by[urlparse(u).netloc].append((n,u))
    for h in by:by[h]=[u for n,u in sorted(by[h],key=lambda z:z[0])]
    print(sum(map(len,by.values())),len(by),flush=True)
    small([u for l in by.values() for u in l]);print(len(SL),'made small',flush=True)
    parts=[{} for _ in range(NP)]
    for j,(h,l) in enumerate(sorted(by.items(),key=lambda z:-len(z[1]))):
        if h=='cdn.shopify.com':
            for k in range(NP):parts[k][h]=l[k::NP]
        else:parts[j%NP][h]=l
    P=[mp_.Process(target=proc,args=(k,parts[k])) for k in range(NP)];[p.start() for p in P];[p.join() for p in P];print('done',flush=True)
