# the shelves of Level Shoes -> the row form of a shop list, one file a house: .work/lux/pgshop/level+<house>.jsonl
import json,re,collections,glob,os
AL={'tod-s':'tods','salvatore-ferragamo':'ferragamo','mcqueen':'alexander-mcqueen','al-a':'alaia'}
BN={'Gucci':'gucci','Saint Laurent':'saint-laurent','FENDI':'fendi','Fendi':'fendi','Celine':'celine','CELINE':'celine','Loewe':'loewe','LOEWE':'loewe','Dior':'dior','DIOR':'dior','Christian Louboutin':'christian-louboutin',"Tod's":'tods','Berluti':'berluti','Brunello Cucinelli':'brunello-cucinelli','Santoni':'santoni','Roger Vivier':'roger-vivier','Ferragamo':'ferragamo','Salvatore Ferragamo':'ferragamo','FERRAGAMO':'ferragamo','Zegna':'zegna','ZEGNA':'zegna','Alaïa':'alaia','ALAÏA':'alaia','Mulberry':'mulberry','McQueen':'alexander-mcqueen','Alexander McQueen':'alexander-mcqueen'}
an=lambda t:re.sub('[^A-Z0-9]','',(t or '').upper())
CUT={'alaia':3,'alexander-mcqueen':4,'zegna':3} # the last characters say the colour
OFFI={b:set() for b in CUT} # styles read on the house's own pages: not a second time from the shop
from urllib.parse import unquote
for b,f in(('alaia','alaia'),('alexander-mcqueen','alexander-mcqueen')):
    for l in open(f'.work/lux/kr/{f}.jsonl'):
        m=re.search(r'([A-Z0-9]{12,})(?:\.html)?/?$',unquote(json.loads(l)['u']).split('?')[0].upper().replace('.HTML',''))
        if m:OFFI[b].add(m[1][:-CUT[b]])
for l in open('.work/lux/kr/zegna.jsonl'):
    m=re.search(r'/zegna/([A-Z0-9-]+?)-+[A-Z]\?',str((json.loads(l)['ld'] or [{}])[0].get('image') or ''))
    if m:OFFI['zegna'].add(an(m[1])[:-3])
DONE={'rene-caovilla','giuseppe-zanotti','the-row'} # their own shops are read
R=collections.defaultdict(list);why=collections.Counter();S=set()
TT=lambda b,t:re.sub('[™®]','',re.sub("(?i)Viv' in The City",'VivInTheCity',t.replace('Cœeur','Cœur'))) if b in('roger-vivier','zegna','alaia') else re.sub(r'^X (?=Paula)','',re.sub(r'(?i)\bLe 5 [ÀA] 7\b','Le Cinq A Sept',t))
sl=lambda t:re.sub('-+','-',re.sub('[^a-z0-9]+','-',(t or '').lower())).strip('-')
import statistics
MED=collections.defaultdict(list)
for l in open('.work/lux/level/list.jsonl'):
    r=json.loads(l)
    if r['op']:MED[r['brand'],r['c2']].append(r['op'])
for l in open('.work/lux/level/list.jsonl'):
    r=json.loads(l);b=BN.get(r.get('brand') or '')
    if not b:why['another house']+=1;continue
    if b in DONE or not r['vpn'] or r['vpn'] in S:continue
    if re.search('(?i)pre-?loved|kid|girl|boy|baby',(r.get('brand') or '')+' '+(r.get('g') or '')+' '+(r.get('age') or '')+' '+(r['u'] or '')+' '.join(z or '' for z in r['bd'])):why['kids or worn before']+=1;continue
    if r['ty']!='normal-sku' or not r['op'] or not r['im'][0]:why['kind '+str(r['ty'])]+=1;continue
    med=statistics.median(MED[r['brand'],r['c2']])
    if len(MED[r['brand'],r['c2']])>4 and (r['op']>(3.2 if r['c1']=='Shoes' else 5)*med and not re.search('exotic|crystal|python|croc',r['u']) or r['op']<.15*med):why['a slip in the price']+=1;continue
    if b in CUT and an(r['vpn'])[:-CUT[b]] in OFFI[b]:why['on the own site of '+b]+=1;continue
    S.add(r['vpn']);u=r['u'].split('/')[-1];m=re.search(r'^(.*)-(women|men|unisex)-(.+)-[a-z0-9]{5,7}\.html$',u);mat=''
    if m:
        h=m[1];c=sl(r['col']);i=h.rfind('-'+c+'-') if c else -1
        if i>=0:mat=h[i+len(c)+2:].replace('-',' ')
    n=re.sub('(?i)sac de jour','SacDeJour',TT(b,re.sub(r'\s+',' ',r['n']).strip()));kd=' '.join(z for z in(r['c1'],r['c2'],r['c3']) if z)
    if re.search(r'(?i)lace[s]?$|insole|shoe care|cleaner|keyring kit',n) and not re.search('(?i)lace-?ups?',n):continue
    col='' if re.search('(?i)^(printed|multi.*|other)$',r['col'] or '') else r['col'] or ''
    im=[re.sub(r'width=\d+,height=\d+','width=720,height=1008',z) for z in r['im']]
    kd2='sunglasses' if r['c2']=='Sunglasses' else 'cardholder' if r['c3']=='Cardholders' else ''
    R[b].append(dict(h='level+'+b,pre='',handle=re.sub('[^a-z0-9]','',r['vpn'].lower()),url=r['u'],t=n[:1].upper()+n[1:],ty=kd,vendor='',tags=[(r['g'] or '').lower()],body=mat,pub='2026-01-01',opt=[('Color',[col])] if col else [],v=[(col or 'Default',str(r['op']),None,r['vpn'],True)],im=im[:7],cur='AED',np=0,kd=kd2,sp={}))
for f in glob.glob('.work/lux/pgshop/level+*.jsonl'):os.remove(f)
for b,L in R.items():open(f'.work/lux/pgshop/level+{b}.jsonl','w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in L))
print({b:len(L) for b,L in R.items()},dict(why))
