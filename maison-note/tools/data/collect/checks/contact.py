import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,random,sys,io,urllib.request,urllib.parse,subprocess,re
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont
seed,out=int(sys.argv[1]),sys.argv[2];B=sys.argv[3:] ;random.seed(seed)
O=json.load(open('tools/photos/official.json'));F=[json.loads(l) for l in open('tools/data/catalog/kb.products.jsonl')];F=[x for x in F if x['id'] in O and (not B or x['b'] in B)]
S=random.sample(F,min(40,len(F)))
js="const {slim}=require('./tools/photos/slim.cjs');console.log(JSON.stringify(JSON.parse(process.argv[1]).map(slim)))"
U=json.loads(subprocess.run(['node','-e',js,json.dumps([O[x['id']][0][0] for x in S])],capture_output=True,text=True).stdout)
def g(u):
    try:
        v=urllib.parse.quote(u.replace('vca-w{w}','vca-w350').replace('{w}','300'),safe=":/?&=%,;+@!$'()*~#")
        with urllib.request.urlopen(urllib.request.Request(v,headers={'User-Agent':'catalog-facts-check/1.0','Accept':'image/webp,image/*;q=0.8'}),timeout=20) as f:return Image.open(io.BytesIO(f.read())).convert('RGBA')
    except Exception as e:return None
with ThreadPoolExecutor(6) as ex:I=list(ex.map(g,U))
W,H=195,235;sh=Image.new('RGB',(W*8,H*5),'white');d=ImageDraw.Draw(sh)
import glob
ft=ImageFont.truetype((glob.glob('/usr/share/fonts/**/Noto*CJK*Regular*',recursive=True)+glob.glob('/usr/share/fonts/**/*anum*othic.ttf',recursive=True)+glob.glob('.work/**/*.otf',recursive=True)+glob.glob('.work/**/SUIT*.ttf',recursive=True))[0],11)
for n,(x,im) in enumerate(zip(S,I)):
    a,b=(n%8)*W,(n//8)*H
    if im:im.thumbnail((W-10,H-50));bg=Image.new('RGBA',im.size,'white');bg.alpha_composite(im);sh.paste(bg.convert('RGB'),(a+5,b+2))
    else:d.text((a+5,b+60),'no picture',font=ft,fill='red')
    d.text((a+4,b+H-44),x['k'][:19],font=ft,fill='black');d.text((a+4,b+H-31),x['k'][19:38],font=ft,fill='black');d.text((a+4,b+H-17),f"{x['b'][:10]} {x['s']} {x['p']:,}",font=ft,fill='#666')
sh.save(out)
