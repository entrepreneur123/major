# lines of the wide run -> the json form of merge.py: the address is looked up by its code in the helper's own search results
import json,re,collections
from urllib.parse import unquote,urlparse
D='.work/icons/';T='/tmp/claude-0/-home-user-major/25c46dc9-e284-5bef-97fa-149340197555/tasks/';RUN=json.load(open(D+'runs.json'))
why=collections.Counter();NP={l.split('\t')[0]:l.rstrip('\n').split('\t') for l in open(D+'np.tsv')}
for i in [f'h{k}' for k in range(1,9)]+[f'w{k}' for k in range(1,9)]+[k for k in ('v1','v2','v3','v4','z1','z2','z3','z4','q1','q2','q3','p1','p2','p3') if 'a'+k in RUN]:
    U=collections.OrderedDict()
    for l in open(T+RUN['a'+i]+'.output'):
        d=json.loads(l)
        if d.get('type')!='user' or not isinstance(d['message']['content'],list):continue
        for x in d['message']['content']:
            if x.get('type')=='tool_result':
                t=x['content'] if isinstance(x['content'],str) else ' '.join(y.get('text','') for y in x['content'] if y.get('type')=='text')
                for u in re.findall(r'"url":"(https?://[^"]+)"',t):U[u]=unquote(u).lower()
    O=[]
    for l in open(f'{D}{i}.txt'):
        p=[x.strip() for x in l.rstrip('\n').split(' | ')];pid=''
        if len(p)==6 and p[0] in NP: # price of an item we have: id | size | material | price | currency | code
            z=NP[p[0]];pid=p[0];p=[z[1],z[5],'U',z[2],z[3],p[2],p[1],'-','-',p[3],p[4],p[5]]
        if len(p)!=12:
            if l.strip():why['fields']+=1
            continue
        b,cs,g,k,n,so,sz,cl,mt,pr,cur,code=p;code=code.lower()
        if '/' not in cs:why['category']+=1;continue
        m=[u for u,v in U.items() if code in v] or [u for u,v in U.items() if re.sub(r'[^a-z0-9가-힣]','',code) in re.sub(r'[^a-z0-9가-힣]','',v)] if len(code)>=5 else []
        if not m:why['code not found']+=1;continue
        rank=lambda u:(0 if re.search(r'(?i)//kr\.|[/._-](kr|ko)[/._-]|\.kr/',u) else 1 if re.search(r'(?i)//us\.|[/._-]us[/._-]|usa',u) else 2)
        if cur=='USD':rank=lambda u:(0 if re.search(r'(?i)//us\.|[/._-]us[/._-]|usa',u) else 1)
        paths={re.sub(r'^.*?/(?=[^/]*$)','',unquote(urlparse(u).path).rstrip('/')).lower() for u in m}
        if len(paths)>6:why['code not unique']+=1;continue
        c,s=cs.split('/',1);v=lambda x:'' if x in('-','') else x
        e=dict(b=b,n=v(n) or k,k=k,c=c.strip(),s=s.strip(),g=[g] if g in('W','M','U') else ['U'],mt=[x.strip() for x in v(mt).split(',') if x.strip()],cl=[x.strip() for x in v(cl).split(',') if x.strip()],spec={},src=sorted(m,key=rank)[0],code=code)
        if v(so):e['spec']['소재']=so
        if v(sz):e['spec'][{'watch':'케이스','beauty':'용량','drink':'용량','food':'용량'}.get(e['c'],'크기')]=sz
        try:
            if v(pr) and v(cur):e['price']=[float(pr.replace(',','')) if '.' in pr else int(pr.replace(',','')),cur]
        except ValueError:why['price form']+=1
        if pid:e['id']=pid
        O.append(e)
    open(f'{D}a{i}.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in O)+'\n');why[i]=len(O)
print(dict(why))
