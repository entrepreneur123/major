# .work/lux/sib.json (pairs found by name) -> tools/data/catalog/sib.json: only houses and lines where the pair is the same model
import json,re
P={p['id']:p for p in map(json.loads,open('.work/cur.jsonl'))}
OK=set('cartier van-cleef hermes louis-vuitton givenchy balenciaga bottega-veneta tiffany the-row chloe bulgari'.split())
YES=re.compile(r'^(Ivy|Aventure|Vivant|Wander|Prada Galleria|Polaris Chronograph|Master Ultra Thin Moon|Premiere Ribbon Red)')
NO=re.compile(r'(?i)double|cocoon coat|bird on a rock pendant|mini monogram chain|le city mini wallet|initiales')
mot=lambda n:(re.findall(r'(\d+) motifs?',n) or [''])[0]
R={}
for a,b,kinds,h,n,m in json.load(open('.work/lux/sib.json')):
    if not(h in OK or YES.match(n)) or NO.search(n) or mot(n)!=mot(m) or P[a]['c']=='beauty':continue
    k=set(kinds);t=''
    if k&{'metal','stone','material'}:t+='m'
    elif 'colour' in k:t+='c'
    if 'size' in k or h=='hermes' or re.search(r'\d+(\.\d+)? ?(mm|cm|carat)',n+m) and re.findall(r'\d+(?:\.\d+)? ?(?:mm|cm|carat)',n)!=re.findall(r'\d+(?:\.\d+)? ?(?:mm|cm|carat)',m) or h=='the-row':t+='s'
    if not t:continue
    if h=='the-row':t='s'
    dia=lambda n:(re.findall(r'(\d+) diamonds?',n.lower()) or ['']) [0]
    if dia(n)!=dia(m):t='v'
    R[a]=[b,t]
json.dump(R,open('tools/data/catalog/sib.json','w'),ensure_ascii=False,indent=0);print(len(R))
for a,(b,t) in list(R.items())[::9]:print(P[a]['n'],'<=',P[b]['n'],t)
