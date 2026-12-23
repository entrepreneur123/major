# jewellery and hats of the new shops: every metal and stone the shop's own text states for the item, metal first (.work/oh/keep.json in place)
import json,re,collections
F='.work/oh/keep.json';K=json.load(open(F))
CUT=re.compile(r"(?i)(you may also|also available|available (by|in|with|on) |is available|chains? available|available as|other metals|available upon|please (email|contact|note)|email |ships in|\bfaq\b|sku\b|care instructions|free shipping|complete the look|pair (it|with)|shown (with|on)|sold separately|styled with|matching )")
PUR=r'(?:(9|10|14|18|19|20|22|24)\s?-?\s?(?:k|kt|kts|ct|carat|karat|kts?\.)\.?\s*)?'
GO=re.compile(r'(?i)'+PUR+r'(?:(?:solid|recycled|fairmined|responsible|polished|matte|satin|hammered|hand-hammered|warm)\s+)*(?:\b(yellow|white|rose|pink|red|black|blackened|green)\b)?(?:\s*(?:/|&|and|,)\s*(yellow|white|rose|pink))?\s*gold(?![- ]?(tone|toned|plated|plating|finish|coloured|colored|vermeil|filled|leaf|foil|enamel|sheen|pearl|south|lip|akoya|sea))')
C={'yellow':('옐로 골드','yg'),'white':('화이트 골드','wg'),'rose':('로즈 골드','rg'),'pink':('로즈 골드','rg'),'red':('레드 골드','rg'),'black':('블랙 골드','gold'),'blackened':('블랙 골드','gold'),'green':('그린 골드','gold')}
G=[('blue aventurine|green aventurine|aventurine','어벤추린','gem'),('smok[ye]y? quartz','스모키 쿼츠','gem'),('rose quartz','로즈 쿼츠','gem'),('rock crystal|crystal quartz|rock-crystal','록 크리스털','crystal'),('citrine(?: quartz)?','시트린','gem'),('diamonds?','다이아몬드','diamond'),('emeralds?(?![ -](?:cut|green))','에메랄드','gem'),('sapphires?','사파이어','gem'),('rub(?:y|ies)\\b(?! red)','루비','gem'),('paraiba(?: tourmalines?)?','파라이바 투르말린','gem'),('rubellites?','루벨라이트','gem'),('tourmalines?','투르말린','gem'),('tsavorites?','차보라이트','gem'),('rhodolites?|garnets?','가넷','gem'),('aquamarines?','아콰마린','gem'),('morganites?','모거나이트','gem'),('tanzanites?','탄자나이트','gem'),('topaz(?:es)?','토파즈','gem'),('amethysts?|ametiste','자수정','gem'),('peridots?|peridoto','페리도트','gem'),('spinels?','스피넬','gem'),('zircons?(?!ia)','지르콘','gem'),('kunzites?','쿤자이트','gem'),('apatites?','아파타이트','gem'),('iolites?','아이올라이트','gem'),('labradorites?','래브라도라이트','gem'),('moonstones?','문스톤','gem'),('sunstones?','선스톤','gem'),('opals?(?!esc)','오팔','gem'),('turquoises?(?! enamel)','터콰이즈','gem'),('malachites?','말라카이트','gem'),('lapis(?: lazuli)?','라피스 라줄리','gem'),('chrysoprase','크리소프레이즈','gem'),('carnelians?','카넬리안','gem'),('chalcedon(?:y|ies)','칼세도니','gem'),('agates?','아게이트','gem'),('jade(?:ite)?','제이드','gem'),('coral(?! (?:pink|colou?r|enamel))','코럴','gem'),('ambers?\\b(?! )','앰버','gem'),('onyx','오닉스','mop'),('mother[- ]of[- ]pearl|\\bmop\\b','자개','mop'),('pearls?','진주','pearl'),('enamel(?:led|ed)?|enamels','에나멜',''),('venetian glass','베네치안 글라스','glass'),('quartz','쿼츠','gem'),('rubber','러버','rubber'),('ebony|wood\\b','우드','wood'),('jasper','재스퍼','gem'),('tiger.?s eye','타이거아이','gem'),('hematite','헤마타이트','gem'),('shell\\b','셸','mop')]
G=[(re.compile(r'(?i)\b(?:'+p+r')'),k,i) for p,k,i in G]
HATM=[('faux fur','페이크 퍼','synthetic'),('sheepskin|shearling','시어링','shearlingm'),('cashmere|cachemire','캐시미어','cashmere'),('(?:rabbit|fur|beaver|hare)[- ](?:fur[- ])?felt','퍼 펠트','wool'),('wool[- ]felt','울 펠트','wool'),('felt\\b','펠트','wool'),('toquilla|panama straw|panama hat|genuine panama|montecristi|brisa weave','토킬라 스트로','raffia'),('raffia','라피아','raffia'),('straw|abaca|sisal|buntal|parasisal','스트로','raffia'),('tweed','트위드','tweedm'),('corduroy|cord\\b','코듀로이','cotton'),('velvet','벨벳','velvet'),('sinamay','시나메이','raffia'),('silk','실크','silk'),('linen','리넨','cotton'),('seersucker|cotton','코튼','cotton'),('denim','데님','denimm'),('wool|merino','울','wool'),('tulle|veil','튤','lace'),('lace\\b','레이스','lace'),('satin','새틴','silk'),('acetate','아세테이트','resin'),('resin','레진','resin'),('metal|brass','메탈','metal')]
HATM=[(re.compile(r'(?i)\b(?:'+p+r')'),k,i) for p,k,i in HATM]
st=collections.Counter()
FR=[(r"\bor jaune","yellow gold"),(r"\bor rose","rose gold"),(r"\bor (blanc|gris)","white gold"),(r"\ben or\b","in gold"),(r"d['’]or\b(?!eille)","gold"),(r"\bargent\b","silver"),("[ée]meraudes?","emerald"),("saphirs?","sapphire"),("rubis","ruby"),("am[ée]thystes?","amethyst"),("aigues?[- ]marines?","aquamarine"),("p[ée]ridots?","peridot"),("grenats?","garnet"),("pierres? de lune","moonstone"),(r"\bperles?\b(?! de )","pearl"),("nacre","mother-of-pearl"),("topazes?","topaz"),("diamants?","diamond"),("opales?","opal"),("spinelles?","spinel"),("calc[ée]doines?","chalcedony"),("cornalines?","carnelian"),("quartz fum[ée]s?","smoky quartz"),("cristal de roche","rock crystal"),("carats? gold","k gold"),(r"\b(18|22) (?:carats?|k)\b","\\1k")]
for e in K:
    if e['c']=='jewelry':
        b=CUT.split(e['body'])[0][:900];b0=CUT.split(e['body'])[0];T=e['t']+' . '+b;TT=re.sub(r'(?i)(handbag|matte gold and|gold (?:is|has|was) )',' ',T)
        if e['b']=='marie-helene-de-taillac':
            for a,z in FR:TT=re.sub('(?i)'+a,z,TT)
            T=TT
        me=collections.OrderedDict();pur=set()
        plated=re.search(r'(?i)\bvermeil\b|(\d+\s?k[t]?\s+)?(yellow |rose |white )?gold[- ]?plat|plated (in|with) (\d+\s?k[t]?\s+)?(yellow |rose |white )?gold|gold[- ](?:tone|filled)',T)
        if plated:
            me['골드 베르메유' if re.search('(?i)vermeil',T) else '골드 도금']='silver' if re.search('(?i)silver|vermeil',T) else 'metal'
            st['plated']+=1
        for m in GO.finditer(TT):
            if plated:break
            if m[1]:pur.add(m[1])
            for c in(m[2],m[3]):
                if c:me.setdefault(C[c.lower()][0],C[c.lower()][1])
            if not m[2] and not m[3]:me.setdefault('골드','gold')
        if len(me)>1:me.pop('골드',None)
        if '골드' in me and re.search(r'(?i)sterling|925',T) and re.search(r'(?i)\bplat(ed|ing)\b|rhodium',T):me.pop('골드')
        if re.search(r'(?i)sterling|\b925\b|\bsilver\b(?![- ](tone|plated|colou?r|grey|gray|blue))',T):me.setdefault('스털링 실버' if re.search(r'(?i)sterling|925',T) else '실버','silver')
        if re.search(r'(?i)\bplatinum\b',T):me['플래티넘']='platinum'
        if re.search(r'(?i)\btitanium\b',T):me['티타늄']='titanium'
        choice=re.search(r'(?i)(yellow|white|rose|pink)\s*(gold)?\s*,\s*(yellow|white|rose|pink)\s*(gold)?\s*(,|or|and|&)\s*(yellow|white|rose|pink)|gold or platinum|(yellow|white|rose|pink) or (yellow|white|rose|pink)|choose|choice of',T)
        gold=[k for k in me if k.endswith('골드') and '도금' not in k]
        if len(gold)>2 or choice and len(gold)>1:
            for k in gold:me.pop(k)
            st['choice']+=1;gold=[]
        if len(pur)==1:
            p=next(iter(pur));me=collections.OrderedDict(((f'{p}K {k}' if k in gold else k),v) for k,v in me.items())
        gm=[];x=TT
        for r,k,i in G:
            m=r.search(x)
            if m:gm.append((m.start(),k,i));x=r.sub(lambda q:' '*len(q[0]),x)
        gm.sort();gm=[(k,i) for _,k,i in gm][:3]
        if any(k in('시트린','스모키 쿼츠','로즈 쿼츠','록 크리스털') for k,_ in gm):gm=[z for z in gm if z[0]!='쿼츠']
        L=list(me)[:3]+[k for k,_ in gm]
        if L:e['spec']['소재']=', '.join(L);e['spec']={'소재':e['spec'].pop('소재'),**e['spec']};st['ok']+=1
        else:e['spec'].pop('소재',None);st['none']+=1
        e['mt']=[i for i in dict.fromkeys(list(me.values())[:3]+[i for _,i in gm]) if i][:5]
        cm={'yg':'gold','gold':'gold','wg':'silver','platinum':'silver','silver':'silver','rg':'rosegold','titanium':'grey'}
        c=[cm[i] for i in dict.fromkeys(me.values()) if i in cm and not('블랙 골드' in ' '.join(me) and i=='gold')]
        if '골드 베르메유' in me or '골드 도금' in me:c=['gold']
        nc=[q for q in e['col'] if q not in('gold','silver','rosegold','multi','white')] if re.search(r'(?i)black|blue|green|pink|red|yellow|purple|orange|white|brown',re.sub(r'(?i)(yellow|white|rose|pink|black|red) gold','',e['t'])) else []
        e['col']=list(dict.fromkeys(c+nc))[:4] or [];e['_fix']=1
    elif e['b'] in('lock-co','maison-michel') and e['c']=='acc':
        T=e['t']+' . '+CUT.split(e['body'])[0];x=T;h=[]
        for r,k,i in HATM:
            m=r.search(x)
            if m:h.append((m.start(),k,i));x=x[:m.start()]+' '*(m.end()-m.start())+x[m.end():]
        if re.search(r'(?i)leather (cap|hat|beret|trilby|bucket|baker)|in (\w+ ){0,2}leather\b|suede',e['t']+' '+e['body'][:160]):h.insert(0,(-1,'가죽' if not re.search('(?i)suede',T) else '스웨이드','leather' if not re.search('(?i)suede',T) else 'suede'))
        h=[z for z in h if not (z[1]=='펠트' and any(q[1] in('울 펠트','퍼 펠트') for q in h))]
        if any(z[1]=='울 펠트' for z in h):h=[z for z in h if z[1]!='울']
        h=h[:2] if h and h[0][1] not in('퍼 펠트','울 펠트','펠트','토킬라 스트로','스트로','라피아') else h[:1]
        if h:e['spec']['소재']=', '.join(k for _,k,_ in h);e['mt']=[i for _,_,i in h];e['spec']={'소재':e['spec'].pop('소재'),**e['spec']}
        else:e['spec'].pop('소재',None);e['mt']=[]
        e['_fix']=1
json.dump(K,open(F,'w'),ensure_ascii=False);print(st)
