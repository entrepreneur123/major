import glob,re
W={'diamond':'다이아','ruby|rubies':'루비','emerald(?! cut)':'에메랄드','sapphire':'사파이어','pearl':'펄|진주|자개','topaz':'토파즈','tanzanite':'탄자나이트','aquamarine':'아쿠아마린','tourmaline':'투르말린','amethyst':'자수정|아메시스트','peridot':'페리도트','turquoise':'터콰이즈|터키석','onyx':'오닉스','malachite':'말라카이트','opal(?!e)':'오팔','garnet':'가넷','citrine':'시트린','rose gold|red gold|pink gold':'로즈 골드|로즈골드|레드 골드|핑크 골드|로즈 & |& 로즈','white gold':'화이트 골드|화이트골드|화이트 & |& 화이트','yellow gold':'옐로 골드|옐로우 골드|옐로 & |& 옐로','platinum':'플래티넘','silver':'실버','titanium':'티타늄|티타니움','cashmere':'캐시미어|캐시','silk':'실크','wool':'울','cotton':'코튼','suede':'스웨이드','leather':'레더|가죽','satin':'새틴','velvet':'벨벳','linen':'리넨|린넨','denim':'데님','crystal':'크리스탈|크리스털','black':'블랙|느와르','blue':'블루|블뢰','red':'레드|루즈','green':'그린','white(?! gold)':'화이트|블랑','pink(?! gold)':'핑크','brown':'브라운','grey|gray':'그레이','small':'스몰|S','large':'라지|L','mini':'미니','medium':'미디엄|미듐|M'}
inp={}
for f in sorted(glob.glob('.work/ox/names/in*.tsv')):
    b=''
    for l in open(f):
        l=l.rstrip('\n')
        if l.startswith('##'):b=l[2:].strip()[6:]
        elif l and not l.startswith('#'):
            p=l.split('\t');inp[p[0]]=(b,p)
import json
O={}
for f in sorted(glob.glob('.work/ox/names/out*.tsv')):
    for l in open(f):
        p=l.rstrip('\n').split('\t');O[p[0]]=p
json.dump({k:[inp[k][0]]+inp[k][1][:2]+O[k][1:] for k in inp},open('.work/ox/names/all.json','w'),ensure_ascii=False)
for k,(b,q) in inp.items():
    n=O[k][1]
    if n=='DROP':continue
    m=[w.split('|')[0] for w,r in W.items() if re.search(r'\b(?:'+w+r')s?\b',q[1],re.I) and not re.search(r,n)]
    if m:print(k,b[:9],q[1][:110],'|',n,'|',','.join(m))
