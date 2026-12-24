# the ones the checker cannot settle by itself
import json,re
import sys;sys.path[:0]=['.work/lux','.work']
F='.work/lux/so_kinds.json';D=json.load(open(F));L=[json.loads(l) for l in open('tools/data/catalog/so.products.jsonl') if l.strip()];ok=[];MAN={'fornasetti-vase-collana'}
for p in L:
    n=p['n'];i=p['id']
    if p['b'] in('augarten','waterford','jl-coquet','lobjet','wedgwood','royal-copenhagen','nymphenburg','saint-louis'):
        if re.search(r'(?i)napkin (ring|jewel)|pastry ring',n):D[i]='tableware'
        elif re.search(r'(?i)bottle top|ring holder|jewelry box|ring dish',n):D[i]='vase'
    if i in D and (p['b'] in('augarten','waterford','jl-coquet','lobjet','wedgwood','royal-copenhagen','nymphenburg','saint-louis') and re.search(r'(?i)napkin (ring|jewel)|pastry ring|bottle top|ring holder|jewelry box|ring dish',n)):MAN.add(i)
    if p['b']=='lalique' and p['c']=='jewelry':ok.append(i)
    if p['b']=='kilian':
        k='bodycare' if re.search('(?i)lotion|shower|soap|body cream|hand',n) else 'homescent' if re.search('(?i)home|room|diffuser',n) else 'candle' if 'andle' in n else 'niche'
        if p['c']!='beauty' or i in D:D[i]=k
    if p['b']=='assouline' and p['s'] not in('candle',):D[i]='book'
    if p['b']=='crockett-jones' and 'watch' in n.lower():ok.append(i)
for i_ in [p_['id'] for p_ in L]:
    if i_=='crockett-jones-pump-black-watch-tartan':D[i_]='pumps';MAN.add(i_)
kk_=json.load(open('.work/lux/ko_kinds.json'));kk_['montblanc-travel-box-for-1-watch-and-accessories-in-grain-leathe']='travelacc';json.dump(kk_,open('.work/lux/ko_kinds.json','w'),ensure_ascii=False)
G_=json.load(open('tools/data/kinds_ok.json'));ok.append('montblanc-travel-box-for-1-watch-and-accessories-in-grain-leathe')
json.dump(D,open(F,'w'));json.dump(sorted(MAN),open('.work/lux/kind_manual.json','w'))
G=json.load(open('tools/data/kinds_ok.json'));G['ok']=sorted(set(G['ok'])|set(ok)|{'zegna-travel-accessory-37138229','fornasetti-tema-e-variazioni-serratura-charm','fornasetti-tema-e-variazioni-silenzio-charm','lobjet-deco-twist-napkin-jewels-set-of-4','waterford-celebrations-ring-holder'});json.dump(G,open('tools/data/kinds_ok.json','w'),ensure_ascii=False,indent=0);open('tools/data/kinds_ok.json','a').write('\n')
K=json.load(open('.work/lux/sk_kinds.json'));K['fornasetti-vase-collana']='vase';json.dump(K,open('.work/lux/sk_kinds.json','w'))
from cls import CAT;from ksub import CATOF
for f,D_ in(('so',D),('sk',K)):
    P='tools/data/catalog/%s.products.jsonl'%f;R=[json.loads(l) for l in open(P) if l.strip()]
    for p in R:
        k=D_.get(p['id'])
        if k and (CATOF.get(k) or CAT.get(k)):p['s']=k;p['c']=CATOF.get(k) or CAT[k]
    open(P,'w').write('\n'.join(json.dumps(p,ensure_ascii=False) for p in R)+'\n')
print(len(ok))
