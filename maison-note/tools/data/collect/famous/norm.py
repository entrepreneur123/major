# characters our typefaces do not have, in the names and facts of the machine-made files -> the ordinary ones
import json,glob,re
M={'ᵀᴹ':'™','ᴿ':'®','\x92':'’','\u200b':'','\u200c':'','\u200d':'','\ufeff':'','₂':'2','Ⅰ':'I','Ⅱ':'II','Ⅲ':'III','Ⅸ':'IX','【':'[','】':']','스웻셔츠':'스웨트셔츠','\u00ad':'','\u2028':' ','\u00a0':' ','\u202f':' ','\u2009':' ','\u3000':' ','  ':' '}
def f(t):
    for a,b in M.items():t=t.replace(a,b)
    return t
def cut(k): # names that were cut in the middle of a bracket or a word
    k=re.sub(r' \(총 [\d.]+캐럿?\)*$',')',k);k=re.sub(r'다이아몬, (\d{6}-\d{4})\)$',r'다이아몬드 (\1)',k)
    k=re.sub(r"‘([^’']*)'",r'‘\1’',re.sub(r' \($','',re.sub(r' \(핑크 골$',' (핑크 골드)',k)))
    k={'제니스 노마드 램프(제니스 노마드 램프 (02L)':'제니스 노마드 램프 (02L)','챠린 캔들라브라(차린 촛대 (24L)':'차린 촛대 (24L)','‘슬립리스 나이트 패치 스카프':'슬립리스 나이트 패치 스카프'}.get(k,k)
    k=re.sub(r'(\d x \d+(?:\.\d+)?)m\)$',r'\1mm)',k)
    return k.replace('“50주년"','“50주년”').replace("'Día de los Muertos’",'‘Día de los Muertos’')
n=0
for F in ['ko','kb','so','sk']:
    for p in (f'tools/data/catalog/{F}.products.jsonl',f'tools/data/catalog/zzs{F[0] if 0 else F}.patches.jsonl'):
        try:L=open(p).read().split('\n')
        except FileNotFoundError:continue
        O=[]
        for l in L:
            if l and (any(a in l or json.dumps(a)[1:-1] in l for a in M) or '(총 ' in l or '다이아몬, ' in l or '“50주년' in l or 'Muertos' in l or '‘' in l or ' ("' in l or '핑크 골"' in l or 'm)"' in l or ' Copy' in l or 'Copy of' in l or '노마드 램프(' in l or '캔들라브라(' in l):
                x=json.loads(l);t=x.get('patch',x)
                for k in('k','n','d'):
                    if isinstance(t.get(k),str):t[k]=f(t[k])
                if isinstance(t.get('n'),str):t['n']=re.sub(r'\bCopy of (?=[A-Z])| Copy(?= [A-Z0-9]{8,}$)','',t['n'])
                if isinstance(t.get('k'),str):t['k']=cut(t['k'])
                if isinstance(t.get('spec'),dict):t['spec']={f(a):f(b) if isinstance(b,str) else b for a,b in t['spec'].items()}
                m=json.dumps(x,ensure_ascii=False);n+=m!=l;l=m
            O.append(l)
        open(p,'w').write('\n'.join(O))
print(n,'lines')
