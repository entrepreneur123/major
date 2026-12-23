# the same prices for the items we already had -> tools/data/catalog/zzrp.patches.jsonl ; and Chaumet's collections as the house spells them in Korean
import json,re,sys,collections;sys.path[:0]=['.work/probe'];import richmap;R=richmap.rich();nr=richmap.nr
ko={json.loads(l)['id'] for f in('ko','pk') for l in open(f'tools/data/catalog/{f}.products.jsonl')}
C=[json.loads(l) for l in open('.work/cur.jsonl')];C=[p for p in C if p['id'] not in ko and p['b'] in R];PT={};n=collections.Counter()
try:
    for l in open('tools/data/catalog/zzrp.patches.jsonl'):x=json.loads(l);PT[x['id']]=x['patch']
except FileNotFoundError:pass
SP=[('죄 드 리앙','주 드 리앙'),('쥬 드 리앙','주 드 리앙'),('조세핀 에그레트','조세핀 아그레뜨'),('조세핀 에그렛','조세핀 아그레뜨'),('조세핀 아그레트','조세핀 아그레뜨'),('조세핀 앵페리알','조세핀 임페리얼'),('오르텐시아','호텐시아'),('호르텐시아','호텐시아'),('레 제테르넬','레 제떼르넬')]
KU={x['u'].split('-')[-1].upper():x['u'] for x in map(json.loads,open('.work/probe/chaumet_kr.jsonl'))}
for p in C:
    b=p['b'];t=nr(p['n'])+' '+nr((p.get('src') or '').split('/')[-1])+' '+nr(json.dumps(p.get('spec') or {},ensure_ascii=False));z=PT.setdefault(p['id'],{})
    m=[(c,a) for c,a in R[b].items() if len(c)>=5 and re.search(r'(?<![0-9])'+c+r'(?![0-9])',t)]
    if len({a for _,a in m})==1:
        c,a=m[0];old=p.get('p') or 0;won='한국' in (p.get('pSrc') or '')
        if not old or not won or abs(old-a)>1:
            z.update(p=a,pAt='2026.12.23 확인',pSrc='브랜드 공식 한국 사이트 가격',np=None,fp=None);n[b+(' new' if not old else ' changed')]+=1
            if old and won:print('changed',p['id'],old,'->',a)
        if b=='chaumet' and c in KU:z['src']=KU[c]
    if b=='chaumet':
        k=p['k']
        for x,y in SP:k=k.replace(x,y)
        if k!=p['k']:z['k']=k;n['names']+=1
PT={i:z for i,z in PT.items() if z}
open('tools/data/catalog/zzrp.patches.jsonl','w').write(''.join(json.dumps(dict(id=i,patch=z),ensure_ascii=False)+'\n' for i,z in PT.items()));print(len(PT),dict(n))
