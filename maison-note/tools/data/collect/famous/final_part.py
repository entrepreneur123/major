# helpers of final.py and fin.py for later converters
import json,re,collections,unicodedata,sys;sys.path.insert(0,'.work')
from mk import colours,COL as COLS
SMALLW={'in','and','with','of','de','la','le','the','for','du','des','et','a','to','on'}
def title(s):return ' '.join(w if (w.lower() in SMALLW and i) else (w[:1].upper()+w[1:] if w.islower() else w) for i,w in enumerate(s.split()))
PT=[('stripe',r'stripe|pinstripe|스트라이프'),('check',r'\b(check|checked|plaid|tartan|houndstooth|gingham)\b|체크|타탄'),('floral',r'floral|flower print|플로럴'),('animal',r'leopard|zebra|dalmatian|animal|레오파드|지브라|동물'),('dot',r'polka|\bdots?\b|도트'),('quilt',r'quilt|matelass|퀼팅'),('woven',r'\bwoven\b|intrecciato|basket ?weave|위빙|우븐'),('emboss',r'croc|emboss|크로커|엠보'),('monogram',r'monogram|모노그램'),('embroidery',r'embroider|자수|beaded'),('studded',r'studded|스터드 장식')]
def slug(x):return re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',unicodedata.normalize('NFKD',x).encode('ascii','ignore').decode().lower())).strip('-')
def cleann(b,t):
    if b=='andersson-bell':t=re.sub(r'(?i)\s*\b[a-z]{3,5}\d{3,}\w{0,2}\s*(\(.*?\))?\s*$','',t)
    t=re.sub(r'\s+',' ',re.sub(r'[®™©“”"„∙♡\ufe0f\u4e00-\u9fff\u3040-\u30ff]',' ',t)).strip(' -–|·,')
    if b=='rado':t=re.sub(r'^(.*?\bR\d{6,}) ([\d.]+) ?mm.*$',r'\1 \2mm',t)
    t=re.sub(r'(?i)\s*-\s*nishane$','',t);t=re.sub(r"(?i)^(wo)?m[ae]n[’']?s\.? ",'',t)
    if t.isupper() or sum(c.isupper() for c in t)>.7*max(1,sum(c.isalpha() for c in t)) and len(t.split())>1:
        t=' '.join(w if re.search(r'\d',w) or re.fullmatch(r"[A-Z](\.[A-Z])+\.?|XL|XXL|XS|II|III|IV|VI|GMT|PM|MM|GG|FF|LV|BB|MA|DNA|USA|NY|UV|SPF|CC",w) else w.lower() if i and w.lower() in('in','and','with','of','de','la','le','the','for','du','des','et','a','to','on','en','à') else '-'.join(q[:1].upper()+q[1:].lower() for q in w.split('-')) for i,w in enumerate(t.split()))
    elif t.islower():t=title(t)
    return t[:90].strip()
st=collections.Counter()
GOLD=re.compile(r'(?:18K )?(옐로|로즈|화이트) 골드')
KAR=re.compile(r'(?i)(?<!\d)(9|10|14|18|20|22|24)\s?-?\s?(?:k|kt|ct|carats?|karats?|캐럿|캐럿의)\b(?!.{0,6}(diamond|emerald|sapphire|ruby|다이아))|(?<!\d)(750)(?=[ ‰/])')
TONE=re.compile(r'(?i)(gold|silver)[- ]?(tone|toned|plated|finish\w*|colou?red|vermeil|dipped|filled|plating|metal)|(골드|실버)\s?(톤|컬러|도금|플레이트|피니시|메탈)|plaqu[ée]|placcato|vermeil|도금|gilt|gilded')
def mats(e,c,title,body):
    sp=e['spec'];m=sp.get('소재')
    if not m:return
    if c not in('jewelry','watch','acc','home'):return
    P=m.split(', ');me=[x for x in P if GOLD.fullmatch(x) or x in('플래티넘','스털링 실버','스테인리스 스틸','티타늄','브론즈','세라믹')]
    g=[x for x in P if GOLD.fullmatch(x)]
    if not g and not ('스털링 실버' in me and c=='jewelry'):return
    T=title+' . '+body
    if TONE.search(T) and not KAR.search(T):
        drop=set(me)
        if '스털링 실버' in me and re.search(r'(?i)sterling|925|스털링',T):drop.discard('스털링 실버')
        st['tone']+=1
    else:
        drop=set()
        named=bool(re.search(r'(?i)gold|골드|platinum|플래티|silver|실버|steel|스틸|titanium|티타늄|bronze|ceramic|세라믹',title))
        if len(me)>1 and not named and not re.search(r'(?i)(yellow|white|rose|pink) (gold )?and (yellow|white|rose|pink) gold|bi-?colou?r|two-?tone|three golds|투톤|콤비',T):drop=set(me);st['several']+=1
    ks={x[0] or '18' for x in KAR.findall(T)};k=ks.pop()+'K ' if len(ks)==1 else ''
    n=[]
    for x in P:
        if x in drop:continue
        q=GOLD.fullmatch(x);n.append(f'{k}{q[1]} 골드' if q else x)
    ID={'옐로 골드':'yg','로즈 골드':'rg','화이트 골드':'wg','플래티넘':'platinum','스털링 실버':'silver','스테인리스 스틸':'steel','티타늄':'titanium','브론즈':'bronze','세라믹':'ceramic'}
    gone={ID.get(re.sub(r'^18K ','',x)) for x in drop};e['mt']=[x for x in e['mt'] if x not in gone]
    if n:sp['소재']=', '.join(dict.fromkeys(n))
    else:sp.pop('소재')
    if gone and c in('jewelry','watch') and not (set(e['mt'])&set(ID.values())):e['col']=[]
def exact(e):
    e.setdefault('col',[]);mats(e,e['c'],e['t']+' '+e['items'][0]['title'],e['body'])
