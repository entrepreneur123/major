import json,sys,os
from PIL import Image,ImageDraw,ImageFont
A={x['id']:x for x in map(json.loads,open('.work/cur.jsonl'))};O=json.load(open('tools/photos/official.json'))
ids=[];[ids.extend(json.load(open(f))) for f in sys.argv[2].split(',')]
ids=[i for i in ids if i in O and i in A and os.path.exists(f'.work/tn/{i}.jpg')];ids.sort(key=lambda i:(A[i]['c'],A[i]['s'],A[i]['b']))
N,R=16,8;W,H=118,140;F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',9);json.dump(ids,open(sys.argv[1]+'.json','w'))
for s in range(0,len(ids),N*R):
    S=Image.new('RGB',(N*W,R*H),'white');d=ImageDraw.Draw(S)
    for a,i in enumerate(ids[s:s+N*R]):
        x,y=a%N*W,a//N*H;im=Image.open(f'.work/tn/{i}.jpg');im.thumbnail((W-4,H-26));S.paste(im,(x+2,y+2))
        d.text((x+2,y+H-23),f'{s+a} {A[i]["s"][:11]}',fill='black',font=F);d.text((x+2,y+H-12),A[i]['n'][:22].encode('latin-1','replace').decode('latin-1'),fill='#555',font=F)
    S.save(f'{sys.argv[1]}{s//(N*R)}.jpg',quality=78)
print(len(ids),(len(ids)-1)//(N*R)+1)
