import json,re
O=json.load(open('.work/nh/pg/tony-ward.json'));rows=[];cand={};seen=set()
CO=[('burgundy','burgundy'),('multi-?color','multi'),('rose gold','rosegold'),('black and gold','black,gold'),('white','white'),('ivory','white'),('black','black'),('silver','silver'),('champagne','beige'),('sandstone|camel|sand','beige'),('gold','gold'),('sapphire|royal blue|deep blue','blue'),('midnight blue|navy','navy'),('sky[- ]blue|celestial|ice blue|aqua blue|pale blue|dusty blue','sky'),('blue','blue'),('green','green'),('violet|lilac|mauve|lavender','purple'),('pink|blush|quartz','pink'),('red|cherry|rubin','red'),('grey|gray','grey'),('mango|orange','orange'),('yellow','yellow')]
MA=[('tulle','튤','lace'),('lace\\b','레이스','lace'),('crepe|crêpe','크레이프',''),('georgette','조젯','lace'),('taffeta','타프타',''),('mikado','미카도 실크','silk'),('organza','오간자','lace'),('jersey','저지','jersey'),('satin','새틴','silk'),('mousseline','무슬린','lace'),('silk','실크','silk'),('velvet','벨벳','velvet'),('poplin','포플린','cotton'),('crochet','크로셰',''),('lam[ée]','라메','')]
for u,v in O.items():
    d=v['me'].get('og:description') or '';im=v['me'].get('og:image') or '';n=re.search(r'look-(\d+)',u)[1]
    k=next((z for r,z in [(r'two-?piece|two-set|blouse|ensemble|trousers|top with|bodysuit|abaya|kaftan|shirt|bodice (flow|,)|shawl\.$',None if not re.search('jumpsuit|suit with',d) else 'jumpsuit' if 'jumpsuit' in d else 'suit'),('jumpsuit','jumpsuit'),(r'\bgown|ballgown|train\b','gown'),(r'(mini|short|midi|coat|midi-)[ -]?\w* ?\w* ?dress','onepiece'),(r'dress','onepiece')] if re.search(r,d)),None)
    if not k or 'CLOSEUP' in im:continue
    m=re.search(r'(?i)(spring[- ]summer|fall[- ]winter)\s*(20\d\d)(?:/(\d\d)|-(\d\d))?',d) or re.search(r'(?i)(SS|FW)[-_]?(20\d\d|\d\d)(?:-?(\d\d))?',im)
    if not m:continue
    ss=m[1].lower()[0]=='s';y=m[2] if len(m[2])==4 else '20'+m[2];y2=m[3] or (m[4] if m.lastindex and m.lastindex>3 else None)
    y2=None if ss else y2 or '%02d'%(int(y[2:])+1);cou='/couture/' in u
    se=f'{y}{"/"+y2 if y2 else ""}년 {"봄·여름" if ss else "가을·겨울"}'
    en=f'{"Couture" if cou else "Ready-to-Wear"} {"Spring Summer" if ss else "Fall Winter"} {y}{"/"+y2 if y2 else ""} Look {n}'
    ko=f'{y}{"/"+y2 if y2 else ""} {"봄여름" if ss else "가을겨울"} {"쿠튀르" if cou else "레디투웨어"} 룩 {n} '+{'gown':'이브닝드레스','onepiece':'드레스','jumpsuit':'점프수트','suit':'수트'}[k]
    if 'bridal' in d:ko=ko.replace('이브닝드레스','웨딩드레스')
    cl=[]
    for r,c in CO:
        if re.search(r'(?i)\b(?:'+r+r')\b(?! (thread|embroider|raffia|paint|accents|knit|crystals|velvet|organza|bead|toned))',d):cl=c.split(',');break
    ma=[(re.search('(?i)'+r,d).start(),a,b) for r,a,b in MA if re.search('(?i)'+r,d)];ma.sort();ma=ma[:2]
    sp={'시즌':se+(' 쿠튀르' if cou else ' 레디투웨어')};
    if ma:sp={'소재':', '.join(a for _,a,_ in ma),**sp}
    i=re.sub(r'[^a-z0-9]+','-',('tony-ward-'+en).lower())[:58].strip('-')
    if i in seen:continue
    seen.add(i);rows.append(dict(id=i,b='tony-ward',n=en,k=ko,c='clothing',s=k,g=['W'],fx=1,p=0,np=1,cl=cl,mt=[b for b in dict.fromkeys(b for _,_,b in ma) if b],spec=sp,src=u));cand[i]={'im':[[im,'']]}
open('tools/data/catalog/nltw.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in rows)+'\n');json.dump(cand,open('.work/nh/cand_tw.json','w'),ensure_ascii=False)
B=dict(id='tony-ward',n='Tony Ward',k='토니 워드',co='lb',y=None,tier='high',web='https://www.tonyward.net/',alias=['토니 워드','tony ward'],line='이브닝드레스로 이름난 레바논 쿠튀르 하우스',sig=[],src=['https://www.tonyward.net/'],fx=1)
open('tools/data/catalog/nltw.brands.jsonl','w').write(json.dumps(B,ensure_ascii=False)+'\n')
R=json.load(open('tools/data/catalog/roster.json'));R['nltw']={'target':0,'brands':['tony-ward|Tony Ward']};json.dump(R,open('tools/data/catalog/roster.json','w'),ensure_ascii=False,indent=1)
print(len(rows));[print(x['k'],x['s'],x['cl'],x['spec']) for x in rows[:45]]
