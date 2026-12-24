# items without a picture whose own page we have read: the pictures that page names as the product's -> .work/lux/cand_src.json
import json,re,html,glob,collections
from urllib.parse import unquote as Q,quote
norm=lambda u:Q(u or '').split('?')[0].rstrip('/').lower();R={}
for f in glob.glob('.work/lux/kr/*.jsonl'):
    for l in open(f):x=json.loads(l);R[norm(x['u'])]=x
V3={}
for f in glob.glob('.work/lux/views3/*.jsonl'):
    for l in open(f):
        r=json.loads(l)
        if r['gal']:V3[norm(r['u'])]=r['gal']
O=json.load(open('tools/photos/official.json'));X=json.load(open('.work/lux/cand_src.json')) if glob.glob('.work/lux/cand_src.json') else {};X={i:v for i,v in X.items() if not i.startswith('breguet')};n=collections.Counter()
for p in map(json.loads,open('.work/cur.jsonl')):
    if p['ph'] and len(O.get(p['id'],[]))>1 or p['b'] in('loewe','breguet'):continue
    x=R.get(norm(p.get('src')))
    if not x:continue
    d=(x['ld'] or [{}])[0];v=d.get('hasVariant') or [];v=(v if isinstance(v,list) else [v])[:1]
    I=d.get('image') or (v and v[0].get('image')) or [];I=I if isinstance(I,list) else [I];I=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in I]
    I=[html.unescape(i) for i in I if isinstance(i,str) and i.startswith('http') and not re.search(r'(?i)\.svg|/logos?[/._-]|favicon|/icons?/|[-_]icon[-_.]|placeholder|noimage',i)]
    o=html.unescape(x['og'].get('og:image') or '')
    if not I and o.startswith('http') and not re.search('(?i)logo|default|share|social|open-graph-boxed',o):I=[o]
    I=list(dict.fromkeys(quote(i,safe="%:/?&=,;+@!$'()*~#._-") for i in I))[:5]
    G=x.get('gal') or V3.get(norm(p.get('src')))
    if G:I=G[:7]
    if len(I)>len(O.get(p['id'],[])):X[p['id']]={'im':[[i,''] for i in I],'old':1};n[p['b']]+=1
json.dump(X,open('.work/lux/cand_src.json','w'));print(len(X),n.most_common(20))
