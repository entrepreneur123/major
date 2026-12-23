# makes the new shops' product files readable for mk.py: a kind in plain words where the shop only gives a pet name; English titles where the shop has them
import json,glob,re,html,os
RAW='.work/nh/raw/';SP='.work/nh/sp/';os.makedirs(RAW,exist_ok=True)
for f in glob.glob(SP+'*@*.json'):
    r=RAW+os.path.basename(f)
    if not os.path.exists(r):os.rename(f,r)
SKIP={'apparatus','brent-neale','david-webb','emily-p-wheeler','harwell-godfrey','irene-neuwirth','noor-fares','oscar-heyman','paspaley','retrouvai','yoko-london','anita-ko'}
for f in glob.glob(SP+'*@*.json'):os.remove(f)
txt=lambda p:re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',html.unescape(p['body_html'] or '')))
def kind(L,x):return next((k for r,k in L if re.search(r'(?i)'+r,x)),None)
HAT=[('headband|serre-t[eê]te|hair ?band|bandeau','headband'),('hair ?(clip|claw)|barrette|pince','hair clip'),('scrunchie|chouchou','scrunchie'),('hair ?pin|pin set|pique','hair pin'),('beanie|bonnet\\b','beanie'),('baseball|\\bcap\\b|casquette','cap'),('beret|béret','beret hat'),('veil|voilette','hair veil'),('hat|chapeau|capeline|fedora|trilby|panama|cloche|canotier|bucket|bob|boater','hat'),('scarf|foulard','scarf'),('bag|sac|tote|panier','bag'),('comb|peigne','hair comb')]
for r in sorted(glob.glob(RAW+'*@*.json')):
    b=os.path.basename(r).split('@')[0]
    if b in SKIP:continue
    J=json.load(open(r));P=J['p'];E={}
    if os.path.exists(f'.work/nh/en_{b}.json'):E={p['id']:p for p in json.load(open(f'.work/nh/en_{b}.json'))}
    O=[];seen=set()
    for p in P:
        e=E.get(p['id'])
        if e:p={**p,'title':e['title'],'body_html':e['body_html'],'product_type':e['product_type'],'handle':p['handle']}
        t=html.unescape(p['title']).strip();x=txt(p);ty=p['product_type'] or '';tg=p['tags']
        if b=='maison-michel':
            k=kind(HAT,x[:420]) or kind(HAT,ty)
            if not k or re.search(r"(?i)\bkids?\b|enfant|brush|brosse|hat ?box|carton",t+' '+x[:300]):continue
            t=t.title() if t.isupper() else t
            if k.split()[-1] not in t.lower():t=f'{t} {k}'
            ty=''
        elif b=='lock-co':
            if not p['images']:continue
            if not re.search(r'(?i)square|scarf|scarves|tie|glove|sock|umbrella|brush|box|book|card|bag|mug|print|band\b|feather|pin\b|cane|spray|cleaner|stretcher|kit|service',t) and not re.search(r'(?i)\b(hat|cap|beanie|beret|fedora|trilby|panama|bowler|homburg|boater|fascinator|headband|cloche|deerstalker)\b',t):t+=' hat'
            if re.search(r'(?i)spray|brush|cleaner|stretcher|hat box|service|feather|kit$|steamer|gift set|voucher|sizer|tape',t):continue
        elif b=='olympia-le-tan':
            if re.search(r'(?i)custom|bespoke|personal|gift|initial|deposit|repair',t) or re.search(r'(?i)vintage',ty):continue
            t=re.sub(r'\s*\([^)]*\)','',t).strip()
            if 'Book Clutch' in tg or re.search('(?i)book.?clutch',x+t):t=t if re.search('(?i)clutch',t) else f'"{t}" Book Clutch'
        elif b=='orto-parisi':t=t.title()+' Parfum';ty='Parfum'
        elif b=='marc-antoine-barrois':
            if re.search(r'(?i)set|card|book|shirt|tokyo|soap|savon|kit|coffret|imaginarium|story|sample|travel',t+' '+ty):continue
        elif b=='mbr':
            if re.search(r'(?i)set\b|sample|gift|kit|travel',t):continue
            ty=ty+' skincare' if not any('haar' in q for q in tg) else 'hair care'
        elif b=='perris-monte-carlo':
            if re.search(r'(?i)packag|gift|sample|kit|set\b',ty+' '+t):continue
            if not ty and float(p['variants'][0]['price'] or 0)>=100:
                m=re.search(r'(?i)extrait de parfum|eau de parfum|eau de toilette',x);ty=m[0] if m else ''
        elif b=='marla-aaron':
            if re.search(r'(?i)hidden|gift|cpb|options',ty) or re.search(r'(?i)gift|repair|engrav',t):continue
            ty={'Lock':'charm pendant','Strand':'necklace','Cuffling':'bracelet','Disc':'charm pendant','Lozenge':'charm pendant'}.get(ty,ty)
            if ty=='Object' or not ty:
                if not re.search(r'(?i)ring|chain|necklace|earring|bracelet|lock|charm',t):continue
                if re.search(r'(?i)lock',t) and not ty:ty='charm pendant'
        elif b=='jacquie-aiche':
            if re.search(r'(?i)crystal|gift|card|book|body chain|robe|bra\b|bras|hidden',ty) or re.search(r'(?i)crystal$|cluster$|tower$|gift|finger|body chain',t):continue
            ty=re.sub(r'(?i)double piercing studs|studs','stud earrings',ty)
        elif b=='seaman-schepps':
            if ty in('Box','Clock','Salt Cellar','Tray','Letter Opener','Bowl','Flower Pot','Pen Cup'):continue
        elif b=='elizabeth-locke':
            ty={'Cigar Band':'Ring','Clips':'Earrings','Wires':'Earrings','Hinged Bale':'Pendant','Detachable Fold-down Bale':'Pendant','Intaglio Ring':'Ring','Bead':'x','Jump Ring':'x','Charm':'Charm pendant'}.get(ty,ty)
            if ty=='x':continue
        elif b=='cutler-gross':
            t=re.sub(r'\bOpticals?\b','Glasses',t)
            if re.search(r'(?i)case|cloth|chain|cord|clean|lens',t+' '+ty):continue
        elif b=='dedon':
            if not p['images']:continue
        elif b=='georges-hobeika':
            if not float(p['variants'][0]['price'] or 0):continue
        elif b in('reem-acra','vera-wang'):
            continue # runway looks: looks.py
        k=(t.lower(),ty)
        if k in seen and b in('olympia-le-tan',):continue
        seen.add(k);O.append({**p,'title':t,'product_type':ty})
    if O:json.dump({**J,'p':O},open(SP+os.path.basename(r),'w'),ensure_ascii=False);print(b,len(P),'->',len(O))

import subprocess;subprocess.run(['python3','.work/nh/pg2sp.py'])
