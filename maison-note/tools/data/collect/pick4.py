# measured pictures of the new items -> tools/photos/official.json (kept: what loads elsewhere; first: the plainest view of the item)
import json,re,collections
C=json.load(open('.work/cand_fx.json'));R=json.load(open('.work/imgs_fx.json'));F='tools/photos/official.json';O=json.load(open(F))
import subprocess
B=json.loads(subprocess.check_output(['git','show','HEAD:maison-note/tools/photos/official.json']))
KO={'black':'블랙','white':'화이트','ivory':'아이보리','cream':'크림','navy':'네이비','blue':'블루','red':'레드','pink':'핑크','green':'그린','brown':'브라운','beige':'베이지','grey':'그레이','gray':'그레이','burgundy':'버건디','yellow':'옐로','orange':'오렌지','purple':'퍼플','camel':'카멜','tan':'탄','khaki':'카키','olive':'올리브','gold':'골드','silver':'실버','charcoal':'차콜','taupe':'토프','cognac':'코냑','chocolate':'초콜릿','sand':'샌드','ecru':'에크루','nude':'누드','natural':'내추럴','bordeaux':'보르도','lilac':'라일락','mint':'민트','rose gold':'로즈 골드','yellow gold':'옐로 골드','white gold':'화이트 골드','tortoise':'토터스'}
good=lambda v:v and 'err' not in v and .4<=v['w']/v['h']<=2.5 and v['ink']>.004 and v['kb']<=1200 and not v.get('ty','').startswith('image/svg')
def fit(v):
    ar=v['w']/v['h'];e=v['e'];mn=min(int(e[k:k+2],16) for k in(0,2,4))
    if v['uni']>=.72 and v['lum']>=252 and v['sat']<=6:return 1
    if .65<=ar<=.93:return 0
    if v['uni']>=.55:return 1 if mn>=250 else e
    return 0
seen=collections.Counter((i.split('-')[0],R[x['im'][0][0]]['sg'],R[x['im'][0][0]]['lum']) for i,x in C.items() if x['im'][0][0] in R and 'sg' in R[x['im'][0][0]])
out=dict(B);why=collections.Counter()
DROP=set(json.load(open('.work/drop4.json')))
for i,x in C.items():
    if i in DROP:continue
    L=[(n,u,l,R.get(u)) for n,(u,l) in enumerate(x['im']) if not re.search(r'(?i)logo-og|og-logo|/logo[-_.]|[-_]logo\.(png|jpe?g)|og_default|ogimage|default-og|placeholder',u)];L=[z for z in L if good(z[3])]
    if not L:why['none']+=1;continue
    if seen[(i.split('-')[0],L[0][3]['sg'],L[0][3]['lum'])]>3:why['shared']+=1;L=L[1:]
    if not L:continue
    # a plain view of the thing on an even ground comes first; people wearing it later
    plain=[z for z in L[:3] if z[3]['uni']>=.8 and .03<=z[3]['ink']<=.75]
    if plain and L[0][3]['uni']<.8:L.remove(plain[0]);L.insert(0,plain[0])
    res=[];us=set()
    for n,u,l,v in L:
        k=(v['sg'],v['lum'])
        if k in us:continue
        us.add(k);c=KO.get(l.lower().strip(),'');res.append([u,fit(v),c] if c else [u,fit(v)])
    out[i]=res[:5]
json.dump(out,open(F,'w'),ensure_ascii=False,indent=0);print(len(out)-len(B),why,collections.Counter(str(v[0][1]) if v[0][1] in(0,1) else 'colour' for k,v in out.items() if k not in B))
