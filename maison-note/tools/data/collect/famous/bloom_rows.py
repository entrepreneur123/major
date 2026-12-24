# pages of Bloomingdale's UAE -> the row form of a shop list, one file a house: .work/lux/pgshop/bloom+<house>.jsonl
import sys;sys.path.insert(0,'.work/lux');import notes_ko
import json,re,collections,glob,os,html
AL={'bvlgari':'bulgari','maison-francis-kurkdjian':'mfk','van-cleef':'van-cleef','mcqueen':'alexander-mcqueen'}
KEY=['gucci','saint-laurent','fendi','loewe','celine','dior','chanel','hermes','bvlgari','christian-louboutin','maison-francis-kurkdjian','byredo','penhaligons','acqua-di-parma','le-labo','la-mer','cartier','van-cleef','mcqueen']
NT={};R=collections.defaultdict(list);why=collections.Counter();S=set()
NAMES=[('J’adore','Jadore'),("J'adore",'Jadore'),('J’Adore','Jadore'),('Sac de Jour','SacDeJour'),('Eau Parfumée','EauParfumee'),('Bougie Parfumée','Scented Candle'),('À la rose','AlaRose'),('All-In-One','AllInOne'),('Melt-In','Melting'),('Noir Allure','NoirAllure'),('Rouge Allure','RougeAllure'),('N°5','No5'),('Thé Impérial','TheImperial'),('Cream','Crème'),('Bal D’Afrique','BalDafrique'),("Bal D'Afrique",'BalDafrique'),('Gel Douche','Shower Gel'),('Lait Pour Le Corps ',''),('Sun-Kissed','SunKissed'),('Custom-Designed','CustomDesigned'),('Un Jardin Sous la Mer','JardinSousLaMer'),('Plein Air','PleinAir'),('Van Cleef','VanCleef'),('Fleur D’Oranger','FleurDoranger'),('FLEUR D’ORANGER','FleurDoranger')]
clean=lambda t:re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',t or ''))).strip()
for l in open('.work/lux/level/bloom.jsonl'):
    x=json.loads(l);d=x['ld'];c=x['c'];s=x['u'].split('/')[-1];b=next((b for b in sorted(KEY,key=len,reverse=True) if s.startswith(b+'-')),None)
    if not b or not d.get('name'):why['no name']+=1;continue
    n=clean(d['name']);br=clean((d.get('brand') or {}).get('name'));of=d.get('offers') or {};reg=[float(a) for a,k in x['pb'] if 'Regular' in k];p=reg[0] if reg else 0;cat=c.get('c_wishlistCategoryUrl') or '';g=(c.get('c_gender') or '').lower()
    if re.search('(?i)kid|girl|boy|baby',br+' '+g+' '+cat) or re.search(r'(?i)gift set|advent|\bset\b|sample|limited-edition 20|collection$|refill|box$|gift|calendar|\bkit\b|discovery|ski mask|travel size|miniature|coffret|trio|duo\b',n):why['set or kids']+=1;continue
    if p!=int(p):why['price']+=1;continue
    if not p or of.get('priceCurrency')!='AED':why['price']+=1;continue
    se=re.search(r'(?i)(SS|FW|AW|PF|PS|CR|RE|HO)[ -]*(20\d\d)',c.get('c_seasondesc') or '');yr=int(se[2]) if se else 0
    if yr and yr<2025 or not yr and not re.search('(?i)contin|perman|carry',c.get('c_seasondesc') or ''):why['an older season']+=1;continue # its price may be an old one
    if not yr and 'beauty' not in cat and int(d.get('sku') or 0)<217000000:why['an older season']+=1;continue
    if not (d.get('image') or []):why['picture']+=1;continue
    n=re.sub(r'(?i)^(gucci|saint laurent|dior|fendi|loewe|celine|chanel|herm[eè]s|bvlgari|byredo|cartier|penhaligon\W?s)\s+','',n);n=re.sub(r',? ?\b\d+(?:\.\d+)? ?(ml|g|gr|oz)\b\.?','',n).strip(' ,-');n=re.sub(r'(?i) PA\++','',n);n=re.sub(r'(SPF ?\d+)\+',r'\1',n)
    n0=n;n=re.sub(r'(?<=[a-z])\s*:.*$','',n)
    for a_,b_ in NAMES:n=re.sub(r'(?i)(?<![A-Za-z])'+re.escape(a_)+r'(?![A-Za-z])',b_,n) if a_!='Cream' else re.sub(r'\bCream\b','Crème',n)
    if (b,n.lower()) in S:continue
    S.add((b,n.lower()));col=c.get('c_color') or '';col='' if re.search(r'(?i)no color|multi|\d',col) else {'blk':'black','wht':'white','brn':'brown','neutral':'beige','neutrals':'beige','nude':'beige'}.get(col.lower(),col.replace('_',' '))
    vol=re.search(r'\b(\d{1,3}(?:\.\d)?) ?ml\b',clean(d['name'])+' '+clean(d.get('description')));de=clean(d.get('description'));beauty='beauty' in cat
    # only what names a material or a place in the text is used, never the text itself
    F_=(c.get('longDescription') or '')+' '+(c.get('shortDescription') or '')+' '+(c.get('c_sizeFitText') or '');li=[clean(z) for z in re.split(r'</?li>|<br ?/?>|</?p>|</?ul>',F_)];li=[z for z in li if z];sp={}
    comp=next((re.sub(r'(?i)^(material )?composition ?: ?','',z) for z in li if re.match(r'(?i)(material )?composition ?:',z)),'');comp='' if re.fullmatch(r'(?i)x+|n/?a|-*',comp) else comp;made=next((z for z in li if re.match(r'(?i)made in [a-z ]{4,20}$',z)),'')
    fact='' if beauty else ('Composition: '+comp+' . ' if comp else ' . '.join(re.findall(r'(?i)(?:made|crafted|cut|knitted|woven|rendered|spun|fashioned)[^.,;]{0,12} (?:from|in|with|of)[^.;]{3,90}',de)[:1]))+(' . '+made if made else '')
    cm={}
    for z in li:
        m=re.match(r'(?i)(width|height|depth|length|heel height|diameter|size)\s*:\s*(?:approx\.? ?)?(\d+(?:\.\d+)?)\s*(cm|mm)?\s*(?:x\s*(\d+(?:\.\d+)?)\s*(?:cm|mm)?\s*(?:x\s*(\d+(?:\.\d+)?)\s*)?)?\s*(cm|mm)',z+'cm' if re.search(r'(?i)cm|mm',z) else z)
        if m and (m[3] or m[6]) and not re.search(r'\d ?/ ?\d+(?:\.\d+)? ?cm',z):
            f=.1 if (m[3] or m[6]).lower()=='mm' else 1;cm[m[1].lower()]=[round(float(a)*f,1) for a in(m[2],m[4],m[5]) if a]
    w=lambda v:f'{v:g}'
    if all(k in cm and len(cm[k])==1 for k in('width','height')) and ('bag' not in cat or cm['width'][0]>=8 and cm['width'][0]>=.55*cm['height'][0]):sp['크기']=f"가로 {w(cm['width'][0])} x 높이 {w(cm['height'][0])}"+(f" x 폭 {w(cm['depth'][0])}" if len(cm.get('depth',[]))==1 else '')+'cm'
    elif 'size' in cm and len(cm['size'])>1:sp['크기']=' x '.join(map(w,cm['size']))+'cm'
    if 'heel height' in cm and 'shoe' in cat:sp['굽']=w(cm['heel height'][0])+'cm'
    if yr and not beauty:sp['시즌']=f"{yr}년 "+{'SS':'봄·여름','FW':'가을·겨울','AW':'가을·겨울','PF':'프리폴','PS':'프리 스프링','CR':'크루즈','RE':'리조트','HO':'홀리데이'}[se[1].upper()]
    if beauty and vol:sp['용량']=vol[1]+'ml'
    if beauty:
        nt=[z for z in li if re.match(r'(?i)(top|heart|middle|base|fragrance|key|main)? ?notes? ?:',z)]
        if nt:
            NT[x['u']]=nt;z_=notes_ko.ko(nt)
            if z_:sp['향']=z_
    IM=[re.sub(r'/on/demandware\.static/','/dw/image/v2/BLJM_PRD/on/demandware.static/',z,count=1)+'?sw={w}' for z in d['image'] if 'atgwasl' in z];pk=[z for z in IM if re.search(r'_(PK|IN)\.',z)];IM=pk[:1]+[z for z in IM if z not in pk[:1]]
    AB=AL.get(b,b);R[AB].append(dict(t0=n0,h='bloom+'+AB,pre='',handle=(d.get('sku') or re.search(r'(\d+)\.html',s)[1]),url=x['u'],t=n[:1].upper()+n[1:],ty=cat.replace('-',' '),vendor='',tags=['men' if g.startswith('men') else 'women' if g.startswith('women') else 'unisex'],body=fact,pub='2026-01-01',opt=[('Color',[col])] if col else [],v=[(col or 'Default',str(p),None,'',True)],im=IM[:7],cur='AED',np=0,kd='',sp=sp))
for f in glob.glob('.work/lux/pgshop/bloom+*.jsonl'):os.remove(f)
for b,L in R.items():open(f'.work/lux/pgshop/bloom+{b}.jsonl','w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in L))
json.dump(NT,open('.work/lux/level/notes.json','w'),ensure_ascii=False);print({b:len(L) for b,L in R.items()},dict(why))
