set -e
.work/venv/bin/python .work/pick5.py | cut -c1-500
python3 - <<'P'
import json
ids={json.loads(l)['id'] for l in open('tools/data/catalog/g2car.products.jsonl')};P=json.load(open('.work/g2/car_pics.json'));O=json.load(open('tools/photos/official.json'));CR={}
for i in [i for i,v in O.items() if 'upload.wikimedia.org' in v[0][0]]:O.pop(i)
for i,(u,a,l,lu,pg) in P.items():
    if i in O or i not in ids:continue
    O[i]=[[u,'f4f4f4']];CR[i]=[a,l,lu,pg]
for v_ in O.values():
    for x_ in v_:x_[0]=x_[0].replace('http://','https://',1) if x_[0].startswith('http://') else x_[0]
import re,os # Rolex: the picture of the very number of the page first, no other dial
if os.path.exists('.work/lux/kr/rolex.jsonl') and os.path.exists('.work/cur.jsonl'):
    RX={}
    for l_ in open('.work/lux/kr/rolex.jsonl'):
        for u_ in set(re.findall(r'https://[^"\\\\ ]*upright-c/m\d[a-z0-9-]*',l_)):RX.setdefault(u_.rsplit('/',1)[1],u_)
    for l_ in open('.work/cur.jsonl'):
        if '"b":"rolex"' in l_:
            q_=json.loads(l_);n_=re.search(r'(m\d{4,6}[a-z]*-\d{4})',q_.get('src') or '')
            if n_ and q_['id'] in O and n_[1] in RX and not O[q_['id']][0][0].endswith(n_[1]):
                g_=O[q_['id']][0][1:];O[q_['id']]=[[RX[n_[1]],*g_]]+[x_ for x_ in O[q_['id']] if x_[0].endswith(n_[1]) and x_[0]!=RX[n_[1]]]
open('tools/photos/official.json','w').write('{\n'+',\n'.join(json.dumps(k_)+':'+json.dumps(v_,ensure_ascii=False,separators=(',',':')) for k_,v_ in O.items())+'\n}\n');json.dump(CR,open('tools/photos/commons_remote.json','w'),ensure_ascii=False,indent=0);print('commons',len(CR))
P
node tools/data/catalog.cjs build > .work/build.log
grep "wrote web/js/catalog.js" .work/build.log
node tools/photos/official.cjs | cut -c1-160
