# kinds and names put right by hand after looking at every name that disagrees with its kind (24 December 2026) -> zzzfix.patches.jsonl, kinds_ok.json, level.json
import json,re
P=[json.loads(l) for l in open('.work/cur.jsonl')]
R=[ # house, what the English name says, kind, change of the Korean name, more
('marla-aaron',r'String Project Bracelet','bracelet',(' 라운지웨어',''),{'mt':['silk']} if 0 else {}),('marla-aaron',r'String Project','necklace',(' 라운지웨어',''),{}),
('marla-aaron',r'(?i)^(?!.*(necklace|bracelet|earring|ring\b)).*(lock)\b','charm',(' Starlock',' 스타락'),{}),
('suzanne-kalan','Ring Jackets','band',None,{}),('garrard','Ice Bucket','glassware',None,{}),('wedgwood','Ice [Bb]ucket','glassware',None,{}),('lobjet','Ice Bucket','glassware',None,{}),('thom-browne','(?i)(ice|champagne) ?bucket','glassware',('버킷',' 버킷'),{}),
('stephen-webster','Rabbit Knife','cutlery',None,{}),('stephen-webster','Salt Shaker','tableware',None,{}),
('gianvito-rossi','Rania Thong','sandals',('라운지웨어','샌들'),{}),('amina-muaddi','Thong','sandals',('라운지웨어','샌들'),{}),('the-attico','(?i)flat thong','sandals',('라운지웨어','샌들'),{}),
('waterford','Picture Frame','vase',None,{}),('waterford','Perfume Bottle','vase',None,{}),('waterford','Stocking','vase',None,{}),('waterford','Flute|Wine|Glass|Goblet|Old Fashioned','glassware',None,{}),
('smythson','Jewellery Roll','travelacc',None,{}),('smythson','Travel Tag','travelacc',(' 캐리어',''),{}),('sease','(?i)hour ?glass','vase',None,{'z':None}),
('ermanno-scervino','(?i)waistcoat with brogue','shearling',None,{}),('ann-demeulemeester','(?i)Shawl Collar Waistcoat','vest',None,{}),('sacai','Watch Belt Trifold','tote',None,{}),
('valextra','Braided Shoulder Strap','keyring',(' 백',''),{}),('valextra','Soft Bucket Jacquard Strap','keyring',None,{}),('akris','^Shoulder Strap$','keyring',(' 백',''),{}),('valextra','Laptop Holder','briefcase',None,{}),
('faure-le-page','^Organizer$','pouch',None,{}),('assouline','(?i)canvas tote','tote',None,{}),('vhernier','(?i)tourbillon ring','ring',None,{}),('montblanc','(?i)solitaire','writing',None,{}),
('chloe','CH26AJE14CB79DC','earring',None,{}),('acne-studios','A50035-AAE','ring',None,{}),('prada','UP0419_1XV2','pants',None,{}),('prada','1TT330_K0Q','keyring',None,{}),
('lobjet','Desk Set','book',None,{}),('lobjet','Cake Set','tableware',None,{}),('lobjet','Cozy Set','blanket',None,{}),('lobjet','Embrace Set','vase',None,{}),
('moorer','^Marsala$','track',('라운지웨어','조거 팬츠'),{}),('moorer','^Shilly$','blazer',('라운지웨어','더블 브레스티드 재킷'),{}),('malo','^Culotte$','pants',(' 라운지웨어',''),{}),
('saint-laurent','Lino 20 Derbies','derby',('리넨 20','리노 20'),{'spec':{'제조':'이탈리아','시즌':'2026년 봄·여름'},'mt':[]}),
('loewe','Tomato Leaves Liquid Soap','bath',None,{}),('acqua-di-parma','C\\.L\\.U\\.B','niche',('C U B','C.L.U.B.'),{}),('sturia','isotherme','kitchen',None,{}),('judith-leiber','Corset Cherie','clutch',None,{}),
]
NAME={'jacques-marie-mage-newton':'뉴턴 선글라스','jacques-marie-mage-nova':'노바 선글라스','cartier-earrings-crh8000629':'리플렉션 드 까르띠에 이어링, 다이아몬드 (화이트 골드, 0.93캐럿)','cartier-earrings-crh8001142':'리플렉션 드 까르띠에 이어링, 다이아몬드 (화이트 골드, 1.12캐럿)','baccarat-lighting-2815594':'차린 촛대 (24L, 2815594)','baccarat-lighting-2815591':'차린 촛대 (24L, 2815591)','alaia-cat-eye-sunglasses':'캣 아이 선글라스 (블랙)','marla-aaron-knot-the-string-project-in-48':'노트 스트링 프로젝트 네크리스 48인치','marla-aaron-knot-the-string-project-in-28':'노트 스트링 프로젝트 네크리스 28인치','marla-aaron-pave-knot-the-string-project-in-48':'파베 노트 스트링 프로젝트 네크리스 48인치','marla-aaron-pave-knot-the-string-project-in-28':'파베 노트 스트링 프로젝트 네크리스 28인치', # names of scents that had lost their articles
'lalique-le-parfum-eau-de-parfum':'르 퍼퓸 오 드 퍼퓸','lalique-perles-de-eau-de-parfum':'페를 드 랄리크 오 드 퍼퓸','lalique-l-insoumis-ma-force-eau-de-toilette':'랭수미 마 포스 오 드 투알레트','lalique-pour-homme-lion-eau-de-parfum':'푸르 옴므 라이언 오 드 퍼퓸','lalique-encre-noire-eau-de-toilette':'앙크르 누아 오 드 투알레트','lalique-encre-noire-sport-eau-de-toilette':'앙크르 누아 스포츠 오 드 투알레트','lalique-encre-indigo-eau-de-parfum':'앙크르 인디고 오 드 퍼퓸','lalique-l-amour-eau-de-parfum':'라무르 오 드 퍼퓸'}
GONE={'golden-goose-white-yatay-model-1b-sneakers-with-tone-on-to':'another house (Yatay)','estoublon-roseblood-sparkling':'a wine: no addresses of shops that sell alcohol'}
import sys;sys.path.insert(0,'.work');from cls import CAT;sys.path.insert(0,'.work/lux');from ksub import CATOF
cat=lambda k:CATOF.get(k) or CAT.get(k) or {'kitchen':'home'}.get(k)
Z={};OK=set()
for p in P:
    for b,r,k,nm,more in R:
        if p['b']==b and re.search(r,p['n']):
            z={}
            if 'hong' in r and p['c']=='shoes':break
            if (p['s'],p['c'])!=(k,cat(k)):z.update(s=k,c=cat(k))
            if nm and nm[0] in p['k'] and (not nm[1] or nm[1] not in p['k'].split('(')[0].replace(nm[0],'',1)+' '):z['k']=re.sub(' +',' ',p['k'].replace(nm[0],nm[1])).strip()
            for a,v in more.items():
                if p.get(a)!=v:z[a]=v
            if b=='marla-aaron' and 'denimm' in p.get('mt',[]):z.update(mt=[],spec=None)
            OK.add(p['id'])
            if z:Z[p['id']]=z
            break
    if p['b']=='lalique' and '컴포지션 센티드' in p['k']:Z[p['id']]={'k':p['k'].replace('컴포지션 센티드','레 콩포지시옹 파르퓌메')}
    if p['id'] in NAME:Z.setdefault(p['id'],{})['k']=NAME[p['id']]
F='tools/data/catalog/zzzfix.patches.jsonl';L=[l for l in open(F) if l.strip()]
M=[]
for l in L: # what this script wrote before is renewed
    x=json.loads(l);z=Z.get(x['id'])
    if z and set(x['patch'])<=set(z)|{'s','c'}:x['patch']={**x['patch'],**z};Z.pop(x['id']);l=json.dumps(x,ensure_ascii=False)+'\n'
    M.append(l if l.endswith('\n') else l+'\n')
open(F,'w').write(''.join(M)+''.join(json.dumps({'id':i,'patch':z},ensure_ascii=False)+'\n' for i,z in Z.items()))
G=json.load(open('tools/data/kinds_ok.json'));G['ok']=sorted(set(G['ok'])|OK);json.dump(G,open('tools/data/kinds_ok.json','w'),ensure_ascii=False,indent=0);open('tools/data/kinds_ok.json','a').write('\n')
F='tools/data/catalog/level.json';D=json.load(open(F));D['items'].update({i:w for i,w in GONE.items()});json.dump(D,open(F,'w'),ensure_ascii=False,indent=0);open(F,'a').write('\n')
print(len(Z),'put right');[print(i,z) for i,z in Z.items()]
