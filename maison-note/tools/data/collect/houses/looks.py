import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,glob,re,collections,html,urllib.request,threading,os,io
raw=lambda b:json.load(open(glob.glob(f'.work/nh/raw/{b}@*')[0]))
def every(l,n):
    if len(l)<=n:return l
    return [l[int(i*len(l)/n)] for i in range(n)]
num=lambda t:int((re.search(r'(\d+)',t)or[0,0])[1])
O=[]
J=raw('reem-acra');S=[('Spring 2027','2027 봄',14),('Resort 2027','2027 리조트',12),('Fall 2026','2026 가을',14),('Pre Fall 2026','2026 프리폴',12),('Bridal Spring 2025','2025 봄 브라이덜',8)]
for t,k,n in S:
    l=sorted([p for p in J['p'] if t in p['tags'] and re.match(r'(?i)look \d+$',p['title'].strip()) and p['images']],key=lambda p:num(p['title']))
    for p in every(l,n):O.append(dict(b='reem-acra',n=f'{t} Look {num(p["title"])}',k=f'{k} 룩 {num(p["title"])}',ty=p['product_type'],h=J['h'],p=p,body=''))
J=raw('georges-hobeika');S=[('HC-FW27','Haute Couture FW27','오트 쿠튀르 FW27',14),('HC-SS26','Haute Couture SS26','오트 쿠튀르 SS26',12),('RTW-SS27','Ready-to-Wear SS27','레디투웨어 SS27',12),('RTW-FW27','Ready-to-Wear FW27','레디투웨어 FW27',12),('B-F27','Bridal F27','브라이덜 F27',10)]
for t,e,k,n in S:
    l=sorted([p for p in J['p'] if t in p['tags'] and re.match(r'(?i)look \d+$',p['title'].strip()) and p['images']],key=lambda p:num(p['title']))
    for p in every(l,n):O.append(dict(b='georges-hobeika',n=f'{e} Look {num(p["title"])}',k=f'{k} 룩 {num(p["title"])}',ty='B' if t[0]=='B' else '',h=J['h'],p=p,body=''))
J=raw('vera-wang')
l=[p for p in J['p'] if p['images'] and not re.match(r'(?i)look',p['title']) and len(re.sub('<[^>]+>','',p['body_html'] or ''))>25]
for p in every(l,40):O.append(dict(b='vera-wang',n=p['title'].strip().title(),k='',ty='B',h=J['h'],p=p,body=re.sub(r'\s+',' ',html.unescape(re.sub('<[^>]+>',' ',p['body_html']))).strip()))
json.dump(O,open('.work/nh/looks.json','w'),ensure_ascii=False);print(len(O),collections.Counter(o['b'] for o in O))
from PIL import Image,ImageDraw
os.makedirs('.work/nh/th',exist_ok=True)
def g(o,i):
    f=f'.work/nh/th/{i}.jpg'
    if os.path.exists(f):return
    u=o['p']['images'][0]['src'];u+=('&' if '?' in u else '?')+'width=240'
    try:
        with urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'catalog-facts-check/1.0'}),timeout=20) as r:Image.open(io.BytesIO(r.read())).convert('RGB').save(f)
    except Exception as e:print(i,str(e)[:60])
def run(k):
    for i in range(k,len(O),8):g(O[i],i)
T=[threading.Thread(target=run,args=(k,)) for k in range(8)];[t.start() for t in T];[t.join() for t in T]
W,H,N=120,185,16
for s in range(0,len(O),80):
    L=O[s:s+80];S=Image.new('RGB',(N*W,((len(L)+N-1)//N)*H),'white');d=ImageDraw.Draw(S)
    for a,o in enumerate(L):
        x,y=a%N*W,a//N*H;f=f'.work/nh/th/{s+a}.jpg'
        if os.path.exists(f):
            im=Image.open(f);im.thumbnail((W-4,H-16));S.paste(im,(x+2,y+2))
        d.text((x+2,y+H-13),f'{s+a} {o["n"][-13:]}',fill='black')
    S.save(f'.work/nh/looks{s//80}.jpg',quality=82)
