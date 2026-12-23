import json,re
O=json.load(open('.work/nh/looks.json'))
DROP={14,16,19,26,27,28,32,38,40,43,60,90,94,95,99,101,102,103,105,137,146,147}
ONE={61,87,89,91,98,104,122,152}
CL='0 yellow;1 green;2 orange;3 red;4 blue;5 sky;6 white;7 green;8 green;9 yellow;10 pink;11 sky;12 beige;13 beige;15 pink;17 green;18 green;20 blue;21 pink;22 pink;23 beige;24 pink;25 green;29 blue;30 navy;31 brown;33 blue;34 rosegold;35 grey;36 gold;37 black;39 gold;41 green;42 navy;44 grey;45 pink;46 green;47 yellow;48 gold;49 gold;50 beige;51 black,white;61 black;62 gold;63 silver;64 gold;65 sky;66 beige;67 gold;68 beige;69 blue;70 sky;71 green;72 navy;73 gold;74 pink;75 pink;76 beige;77 pink;78 beige;79 purple;80 white;81 pink;82 burgundy;83 burgundy;84 pink;85 black,gold;86 navy;87 black;88 white;89 gold;91 black;92 black;93 silver;96 white;97 sky;98 beige;100 grey;104 pink;106 white;107 pink;108 pink;109 black;121 white,black;122 beige;124 beige;138 white,black;140 white,black;144 pink;149 beige'
CL={int(a.split(' ')[0]):a.split(' ')[1].split(',') for a in CL.split(';')}
KO={'Velvet':'벨벳 로즈','Jewel':'주얼 스트랩 플래티넘','Margret':'마그렛','Nellie':'넬리','Tina':'티나','Sage':'세이지','Rosaline':'로잘린','Phillipa':'필리파','Octavia':'옥타비아','Mia':'미아','Marthe':'마르트','Leda':'레다','Jean':'진','Hazel':'헤이즐','Gemma':'젬마','Esther':'에스더','Georgia':'조지아','Sarah':'사라','Maude':'모드','Joan':'조앤','Eleanor':'엘리너','Audriana':'오드리아나','Anne':'앤','Alice':'앨리스','Zoe':'조이','Vera':'베라','Jocelyn':'조슬린','Janice':'재니스','Jane':'제인','Carmen':'카르멘','Henrietta':'헨리에타','Flore':'플로르','Dagmar':'다그마','Carol':'캐롤','Ava':'에이바','Ariel':'에어리얼','Alexa':'알렉사'}
M=[('chantilly','샹티이 레이스','lace'),('macram','마크라메 레이스','lace'),(r'\blace','레이스','lace'),('faille','실크 파유','silk'),('satin','새틴','silk'),('crepe|crêpe','크레이프',''),('organza','오간자','lace'),('gazar','가자르',''),('mikado','미카도 실크','silk'),('tulle','튤','lace'),(r'\bsilk\b','실크','silk'),('crystal','크리스털','crystal'),('pearl','진주','pearl')]
rows=[];cand={}
for a,o in enumerate(O):
    if a in DROP:continue
    b,p=o['b'],o['p'];n,k=o['n'],o['k'];s='onepiece' if a in ONE else 'suit' if a==86 else 'gown';sp={};mt=[]
    if b=='vera-wang':
        w=re.split(r'[ -]+',n)[0]
        if w not in KO:print('?',a,n,'|',o['body'][:120]);continue
        k=KO[w]+(' 비즈' if 'Beaded' in n else '')+(' 미니 드레스' if s=='onepiece' else ' 웨딩드레스');n=n.replace(' - Lx',' LX')
        if ' LX' in n:k=k.replace(' 웨딩',' LX 웨딩')
        g=[]
        for r,ko,i in M:
            m=re.search('(?i)'+r,o['body'])
            if m and not any(ko in q[1] or q[1] in ko for q in g) and not(ko=='레이스' and any('레이스' in q[1] for q in g)) and not(ko=='실크' and any('실크' in q[1] for q in g)):g.append((m.start(),ko,i))
        g=sorted(g)[:3]
        if g:sp['소재']=', '.join(q[1] for q in g);mt=[i for i in dict.fromkeys(q[2] for q in g) if i]
        if re.search('(?i)mini',o['body']) and s=='gown':print('mini?',n,o['body'][:80])
    elif '브라이덜' in k:k+=' 웨딩드레스'
    else:k+={'gown':' 이브닝드레스','onepiece':' 드레스','suit':' 수트'}[s]
    i=re.sub(r'[^a-z0-9]+','-',(b+'-'+n).lower()).strip('-')[:58]
    x=dict(id=i,b=b,n=n,k=k,c='clothing',s=s,g=['W'],fx=1,p=0,np=1,cl=CL.get(a,['white']),mt=mt,spec=sp,src=f"https://{o['h']}/products/{p['handle']}")
    if b!='vera-wang':x['spec']={'시즌':re.sub(r' 룩 .*','',o['k'])}
    rows.append(x);cand[i]={'im':[[q['src'].split('?')[0]+'?width={w}',''] for q in p['images'][:5]]}
open('tools/data/catalog/nlook.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in rows)+'\n')
json.dump(cand,open('.work/nh/cand_looks.json','w'),ensure_ascii=False);print(len(rows),len({x['id'] for x in rows}),sum(len(c['im']) for c in cand.values()))
for x in rows[::9]:print(x['id'],x['k'],x['cl'],x['spec'])

B=[('georges-hobeika','Georges Hobeika','조르주 호베이카','lb','high','https://georgeshobeika.com/','이브닝드레스로 이름난 레바논 쿠튀르 하우스'),('reem-acra','Reem Acra','림 아크라','us','high','https://reemacra.com/','이브닝드레스와 웨딩드레스로 이름난 뉴욕 디자이너'),('vera-wang','Vera Wang','베라 왕','us','high','https://www.verawang.com/','웨딩드레스로 이름난 뉴욕 디자이너')]
open('tools/data/catalog/nlook.brands.jsonl','w').write('\n'.join(json.dumps(dict(id=i,n=n,k=k,co=c,y=None,tier=t,web=w,alias=[k,n.lower()],line=l,sig=[],src=[w],fx=1),ensure_ascii=False) for i,n,k,c,t,w,l in B)+'\n')
R=json.load(open('tools/data/catalog/roster.json'));R['nlook']={'target':0,'brands':[f'{i}|{n}' for i,n,*_ in B]};json.dump(R,open('tools/data/catalog/roster.json','w'),ensure_ascii=False,indent=1)
