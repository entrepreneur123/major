# do the facts of the new shops' items agree with each other?
import json,re,collections,statistics as S
A={x['id']:x for x in map(json.loads,open('.work/cur.jsonl'))};T=[]
for f in('nhacc','nhbag','nhbeauty','nhclothing','nhhome','nhjewelry','nhshoes','nlook','nltw'):T+=[json.loads(l) for l in open(f'tools/data/catalog/{f}.products.jsonl')]
W={'cashmere':r'캐시미어','silk':r'실크|새틴','cotton':r'코튼|데님|리넨','wool':r'울','suede':r'스웨이드','lace':r'레이스|튤'}
for x in T:
    if x['id'] not in A:print('gone',x['id']);continue
    sp=x['spec'].get('소재','');n=x['n'].lower();k=x['k']
    for m,e in(('cashmere','cashmere'),('silk','silk|satin'),('wool','wool'),('suede','suede'),('velvet','velvet')):
        if re.search(rf'\b({e})\b',n) and x['c'] in('clothing','acc','shoes','bag') and sp and not re.search(W.get(m,'벨벳'),sp):print('name/spec',m,x['id'],k,'|',sp)
    if x['c']=='jewelry':
        for e,ko in(('yellow gold','옐로 골드'),('white gold','화이트 골드'),('rose gold','로즈 골드'),('ruby','루비'),('emerald(?!.cut)','에메랄드'),('sapphire','사파이어'),('platinum','플래티넘'),('silver','실버')):
            if re.search(rf'\b{e}\b',n) and ko not in sp:print('jewel',e,x['id'],k,'|',sp)
    g=x['g']
    if re.search(r'\bmen',x['src']) and g==['W'] and 'women' not in x['src']:print('gender',x['id'],g,x['src'][-60:])
    if not x['p'] and x['b'] not in('dedon','barovier-toso','picchiotti','leo-pizzo','hastens','reem-acra','vera-wang','tony-ward','georges-hobeika'):print('no price',x['id'])
    if re.search(r'[A-Za-z]{4,}',k):print('latin',x['id'],k)
print(len(T),collections.Counter(tuple(x['g']) for x in T))
