# second look at the pictures with a person on them: is it a living person (skin) or a tailor's dummy, and is the figure whole (.work/i4/<k>.json: {address: [skin share of the person's box, face found]})
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,re,os,threading,time,io,urllib.request,sys,queue,glob,multiprocessing as M_
from urllib.parse import quote
UA={'User-Agent':'catalog-facts-check/1.0','Accept':'image/webp,image/*;q=0.8','Referer':'https://preview.example/'};NP=4
def R3():
    R={}
    for f in glob.glob('.work/i3/*.json'):R.update({u:v for u,v in json.load(open(f)).items() if v.get('per',0)>=.8 or v.get('per',0)>=.3 and v.get('po',0)>=18})
    return R
def proc(k,U,LIM):
    import numpy as np,mediapipe as mp
    from PIL import Image
    from mediapipe.tasks import python as P
    from mediapipe.tasks.python import vision as V
    fd=V.FaceDetector.create_from_options(V.FaceDetectorOptions(base_options=P.BaseOptions(model_asset_path='.work/models/blaze_face_short_range.tflite'),min_detection_confidence=.5));T0=time.time()
    O={};q=queue.Queue(60);L=threading.Lock();live=[0]
    def get(l):
        for u,box in l:
            if time.time()-T0>LIM:break
            try:q.put((u,box,urllib.request.urlopen(urllib.request.Request(quote(u.replace('{w}','240'),safe=":/?&=%,;+@!$'()*~#"),headers=UA),timeout=20).read(6_000_000)))
            except Exception:pass
            time.sleep(.05 if 'shopify' in u else .25)
        with L:live[0]-=1
    th=[threading.Thread(target=get,args=(U[a::10],),daemon=True) for a in range(10)];live[0]=10;[t.start() for t in th]
    while live[0]>0 or not q.empty():
        try:u,box,b=q.get(timeout=1)
        except queue.Empty:continue
        try:
            im=Image.open(io.BytesIO(b)).convert('RGBA');bg=Image.new('RGBA',im.size,(255,)*4);bg.alpha_composite(im);im=bg.convert('RGB');W,H=im.size
            x,y,w,h=box;c=im.crop((max(0,int(x*W)),max(0,int(y*H)),min(W,int((x+w)*W)+1),min(H,int((y+h)*H)+1)));a=np.asarray(c.convert('YCbCr')).astype(int)
            Y,B,R_=a[...,0],a[...,1],a[...,2];s=(Y>28)&(R_>=137)&(R_<=172)&(B>=85)&(B<=122)
            up=c.crop((0,0,c.width,max(8,int(c.height*.4))));k2=max(1,int(200/max(up.width,up.height)));up=up.resize((up.width*k2,up.height*k2)) if k2>1 else up
            f=fd.detect(mp.Image(image_format=mp.ImageFormat.SRGB,data=np.asarray(up).copy())).detections
            O[u]=[round(float(s.mean()),3),1 if f else 0]
        except Exception:O[u]=[-1,0]
    json.dump(O,open(f'.work/i4/{k}.{os.getpid()}.json','w'))
if __name__=='__main__':
    os.makedirs('.work/i4',exist_ok=True);D={}
    for f in glob.glob('.work/i4/*.json'):D.update(json.load(open(f)))
    U=[(u,v['box']) for u,v in R3().items() if u not in D];print(len(U),flush=True)
    P=[M_.Process(target=proc,args=(k,U[k::NP],float(sys.argv[1]))) for k in range(NP)];[p.start() for p in P];[p.join() for p in P];print('done',flush=True)
