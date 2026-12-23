import json,re,sys,collections,unicodedata
base={json.loads(l)['id'] for l in open(sys.argv[1])}
A=[json.loads(l) for l in open('.work/cur.jsonl')]
ids={json.loads(l)['id'] for l in open('tools/data/catalog/ic.products.jsonl')}-base
new=[x for x in A if x['id'] in ids]
print('new live',len(new))
def norm(s):
  s=unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower()
  return re.sub(r'[^a-z0-9]+',' ',s)
STOP=set('in with and the a of for by de la le to on women men s bag leather color colour'.split())
def toks(s):return frozenset(w for w in norm(s).split() if w not in STOP)
ref=re.compile(r'\b(?=[A-Za-z0-9.\-/]*\d)[A-Za-z0-9.\-/]{6,}\b')
by=collections.defaultdict(list)
for x in A:by[x['b']].append(x)
n=0
for x in new:
  tx=toks(x['n']);rx={r.lower().replace('.','').replace('-','') for r in ref.findall(x['n']+' '+x['k'])}
  for y in by[x['b']]:
    if y['id']==x['id'] or (y['id'] in ids and y['id']<x['id']):continue
    if y['c']!=x['c']:continue
    ty=toks(y['n']);ry={r.lower().replace('.','').replace('-','') for r in ref.findall(y['n']+' '+y['k'])}
    w=None
    if rx&ry:w='ref'
    elif rx and ry:continue
    elif tx==ty or x['k'].replace(' ','')==y['k'].replace(' ',''):w='same name'
    elif y['s']==x['s'] and min(len(tx),len(ty))>=2 and len(tx&ty)/len(tx|ty)>=.75:w='near'
    if w:
      n+=1;print(w,'|',x['id'],'|',x['n'],'|',x['k'],x['p'],x.get('spec'),x.get('cl'),'\n      =',y['id'],'|',y['n'],'|',y['k'],y['p'],y.get('spec'),y.get('cl'),'fx' if y.get('fx') else '')
print('dupes',n)
G=re.compile(r"\b(women|womens|donna|femme|woman)\b|(?<!wo)\b(men|mens|uomo|homme|man)\b",re.I)
M={'cashmere':r'캐시미어|cashmere','silk':r'실크|새틴|silk|satin','cotton':r'코튼|면|cotton|데님|캔버스|리넨|린넨|canvas|denim|linen','wool':r'울|양모|wool|메리노|플란넬','suede':r'스웨이드|누벅|suede|nubuck','calf':r'카프|소가죽|calf','lambskin':r'램|양가죽|나파|lamb|nappa|sheep','nylon':r'나일론|nylon','velvet':r'벨벳|velvet','lace':r'레이스|lace','exotic':r'악어|파이톤|크로커|alligator|croc|python|리자드|타조|ostrich'}
CO={'black':r'블랙|black|noir|nero','white':r'화이트(?! 골드)|\bwhite\b(?! gold)','red':r'레드(?! 골드)|\bred\b(?! gold)','blue':r'블루|\bblue\b','green':r'그린|\bgreen\b','pink':r'핑크(?! 골드)|\bpink\b(?! gold)','brown':r'브라운|\bbrown\b','beige':r'베이지|\bbeige\b','yellow':r'옐로우?(?! 골드)|\byellow\b(?! gold)','purple':r'퍼플|purple','orange':r'오렌지|\borange\b'}
for x in new:
  t=x['n']+' '+x['k'];sp=(x.get('spec')or{}).get('소재','');u=(x.get('src')or'').lower()
  if x['c'] in('clothing','shoes','acc','bag'):
    w=bool(re.search(r"/(women|womens|woman|donna|femme|for-her|ladies)\b|women-|womens-",u)) ;m=bool(re.search(r"(?<!wo)/?\b(men|mens|uomo|homme|for-him)\b",u))
    if w and not m and 'W' not in x['g'] or m and not w and 'M' not in x['g']:print('GENDER',x['id'],x['g'],u[:120])
  for m,r in M.items():
    if sp and re.search(r,sp,re.I) and m not in(x.get('mt')or[]) and m in('cashmere','silk','wool','cotton','suede','nylon','velvet'):print('MT missing',m,x['id'],sp,x.get('mt'))
    if m in(x.get('mt')or[]) and sp and not re.search(r,sp+' '+t,re.I):print('MT odd',m,x['id'],sp,x.get('mt'))
    if re.search(r,t,re.I) and sp and not re.search(r,sp,re.I) and m in('cashmere','silk','suede','nylon','velvet','lambskin','calf'):print('NAME/SPEC',m,x['id'],x['k'],'|',sp)
  cs={c for c,r in CO.items() if re.search(r,t,re.I)}
  if x.get('cl') and cs and not cs&set(x['cl']):print('COLOUR',x['id'],x['k'],x['cl'],cs)
  if x['c']=='watch' and re.fullmatch(r'(다이아몬드|악어가죽|가죽|DLC 코팅|, )+',sp):print('WATCH MT',x['id'],sp)
